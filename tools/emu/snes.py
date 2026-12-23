"""Minimal SNES console + PAR MK3 board (model identical to hdl/lz95g72.vhd).

This is not a full emulator: no real PPU/APU. It is enough to run the BIOS
(menus, game launch, NMI) and a test game, while checking for bus conflicts
and the hardware hypotheses.
"""
from cpu65816 import CPU


def cart_rom_area(addr):
    """Reconstructed /ROMSEL."""
    bank, a = addr >> 16, addr & 0xFFFF
    return bank >> 1 != 0x3F and bool(a & 0x8000 or bank & 0x40)


class Board:
    """Behavioral model of the LZ95G72 + REF1080 board memories."""

    def __init__(self, bios):
        self.bios = bios
        self.sram = bytearray(0x8000)
        self.switch = 1          # 0 up (codes), 1 middle (off), 2 down (BIOS)
        self.donor = False
        self.leds = 0
        self.power_on()

    def power_on(self):
        self.slots = [[0, 0] for _ in range(7)]      # [24-bit address, data]
        self.ctrl_a = 0
        self.ctrl_c = 0
        self.cb = 0
        self.log = []

    # ---------------------------------------------------------------- decoding
    @staticmethod
    def sram_area(addr):
        bank, a = addr >> 16, addr & 0xFFFF
        return bank & 0xF9 == 0 and (a & 0xE000) == 0x6000

    @staticmethod
    def cart_space(addr):
        bank, a = addr >> 16, addr & 0xFFFF
        return cart_rom_area(addr) or (not bank & 0x40 and (a & 0xE000) == 0x6000)

    def bios_mode(self, addr, reading):
        vec = reading and addr in (0x00FFFC, 0x00FFFD)
        return self.cb == 0 or (self.switch == 2 and vec)

    def codes_on(self):
        return self.switch == 0

    # ---------------------------------------------------------------- cycles
    def read(self, addr):
        """-> (value or None if the board does not drive the bus, game /RD allowed, D4 override)"""
        r = self._read(addr)
        if self.switch == 2 and addr in (0x00FFFC, 0x00FFFD) and self.cb:
            self.cb = 0                                   # [H-RST] end of vector read
            self.log.append('BIOS return')
        return r

    def _read(self, addr):
        bios = self.bios_mode(addr, True)
        force = None
        if not addr >> 16 & 0x40 and addr & 0xFFFF == 0x213F and self.ctrl_a >> 6 in (1, 2):
            force = 1 if self.ctrl_a >> 6 == 2 else 0     # [H-VID]
        if bios and not self.ctrl_a & 0x10 and cart_rom_area(addr):
            bank = addr >> 16
            return self.bios[((bank & 3) << 15) | (addr & 0x7FFF)], False, force
        if not bios and self.codes_on() and self.cart_space(addr):
            for sa, sd in self.slots:
                if sa == addr:
                    return sd, False, force
        if self.sram_area(addr) and (bios or self.codes_on()):
            return self.sram[((addr >> 17 & 3) << 13) | (addr & 0x1FFF)], False, force
        return None, True, force

    def write(self, addr, v):
        bank, a = addr >> 16, addr & 0xFFFF
        if bank == 0x10 and a < 0x40:
            idx, k = a >> 2, a & 3
            if idx <= 6:
                sa, sd = self.slots[idx]
                if k == 0:
                    sd = v
                else:
                    sh = 8 * (k - 1)
                    sa = (sa & ~(0xFF << sh)) | (v << sh)
                self.slots[idx] = [sa, sd]
            elif idx == 7 and k == 0:
                self.ctrl_a = v
            elif idx == 15 and k == 0 and v & 1:
                if not self.cb:
                    self.log.append('control_b')
                self.cb = 1
        if bank & 0xE0 == 0x20 and (a & 0xE000) == 0x6000:
            self.ctrl_c = v & 1                                    # [H-CC] / [H-30]
        if bank == 0x08 and (a & 0xE000) == 0x6000:
            self.leds = v & 3
        bios = self.cb == 0
        if self.sram_area(addr) and (bios or self.codes_on()) and not self.ctrl_c:
            self.sram[((bank >> 1 & 3) << 13) | (a & 0x1FFF)] = v
            return True
        return self.sram_area(addr) and (bios or self.codes_on())


class Cart:
    """Read-only LoROM cartridge (no SRAM)."""

    def __init__(self, rom):
        self.rom = rom

    def read(self, addr):
        bank, a = addr >> 16, addr & 0xFFFF
        if a & 0x8000 and (bank & 0x7F) < 0x7E:
            return self.rom[(((bank & 0x7F) << 15) | (a & 0x7FFF)) % len(self.rom)]
        return None


class SNES:
    LINES, VBL, IPL = 262, 225, 45        # lines, VBlank start, instructions per line

    def __init__(self, bios, cart_rom, pal_console=False):
        self.board = Board(bios)
        self.cart = Cart(cart_rom) if cart_rom else None
        self.wram = bytearray(0x20000)
        self.pal = pal_console
        self.regs = {}
        self.apu = [0xAA, 0xBB, 0, 0]
        self.joy = 0                 # button state ($4218/4219 format)
        self.joy_latch = 0
        self.joy_shift = 0
        self.mul_a = self.div = 0
        self.res = [0, 0, 0, 0]
        self.dma = [[0] * 16 for _ in range(8)]
        self.wm = 0                  # $2181-$2183 address
        self.line = 0
        self.frame = 0
        self.nmi_flag = 0
        self.nmitimen = 0
        self.conflicts = []
        self.mdr = 0                 # data bus latch (open-bus value)
        self.watch = None            # optional function(addr, val, 'r'/'w', ...)
        self.cpu = CPU(self)

    # ---------------------------------------------------------------- bus
    def read(self, addr):
        bank, a = addr >> 16, addr & 0xFFFF
        sources = []
        val, cart_ok, force = self.board.read(addr)
        if val is not None:
            sources.append(('PAR board', val))
        if (bank & 0x7E) == 0x7E:
            sources.append(('WRAM', self.wram[((bank & 1) << 16) | a]))
        elif not bank & 0x40:
            if a < 0x2000:
                sources.append(('WRAM', self.wram[a]))
            elif a < 0x6000:
                v = self.io_read(a)
                if v is not None:
                    sources.append(('I/O', v))
        if cart_ok and self.cart:
            v = self.cart.read(addr)
            if v is not None:
                sources.append(('game', v))
        if len(sources) > 1:
            self.conflicts.append((self.frame, addr, sources, self.cpu.last_pc))
        v = sources[0][1] if sources else self.mdr     # open bus: last value seen on the data bus
        if force is not None:
            v = (v & ~0x10) | (0x10 if force else 0)
        self.mdr = v
        if self.watch:
            self.watch(addr, v, 'r', val, cart_ok)
        return v

    def write(self, addr, v):
        bank, a = addr >> 16, addr & 0xFFFF
        self.mdr = v
        if self.watch:
            self.watch(addr, v, 'w', None, None)
        self.board.write(addr, v)
        if (bank & 0x7E) == 0x7E:
            self.wram[((bank & 1) << 16) | a] = v
        elif not bank & 0x40:
            if a < 0x2000:
                self.wram[a] = v
            elif a < 0x6000:
                self.io_write(a, v)

    # ---------------------------------------------------------------- I/O
    def io_read(self, a):
        if a == 0x213F:
            return 0x03 | (0x10 if self.pal else 0)
        if a == 0x213E:
            return 0x01
        if 0x2140 <= a <= 0x217F:
            return self.apu[a & 3]
        if a == 0x2180:
            v = self.wram[self.wm]
            self.wm = (self.wm + 1) & 0x1FFFF
            return v
        if a == 0x4016:
            v = (self.joy_shift >> 15) & 1
            self.joy_shift = (self.joy_shift << 1) & 0xFFFF | 1
            return v
        if a == 0x4017:
            return 0x1C
        if a == 0x4210:
            v = self.nmi_flag | 0x02
            self.nmi_flag = 0
            return v
        if a == 0x4211:
            return 0
        if a == 0x4212:
            vb = 0x80 if self.line >= self.VBL else 0
            busy = 1 if self.VBL <= self.line < self.VBL + 3 else 0
            return vb | busy
        if 0x4214 <= a <= 0x4217:
            return self.res[a - 0x4214]
        if a == 0x4218:
            return self.joy & 0xFF
        if a == 0x4219:
            return self.joy >> 8
        if 0x421A <= a <= 0x421F:
            return 0
        if 0x4300 <= a <= 0x437F:
            return self.dma[(a >> 4) & 7][a & 0xF]
        if 0x2100 <= a <= 0x213D:
            return 0
        return None

    def io_write(self, a, v):
        self.regs[a] = v
        if 0x2140 <= a <= 0x217F:
            self.apu[a & 3] = v            # echo: lets the APU handshakes pass
        elif a == 0x2180:
            self.wram[self.wm] = v
            self.wm = (self.wm + 1) & 0x1FFFF
        elif a == 0x2181:
            self.wm = (self.wm & 0x1FF00) | v
        elif a == 0x2182:
            self.wm = (self.wm & 0x100FF) | v << 8
        elif a == 0x2183:
            self.wm = (self.wm & 0x0FFFF) | (v & 1) << 16
        elif a == 0x4016:
            if v & 1:
                self.joy_shift = self.joy
        elif a == 0x4200:
            self.nmitimen = v
        elif a == 0x4202:
            self.mul_a = v
        elif a == 0x4203:
            r = self.mul_a * v
            self.res[2], self.res[3] = r & 0xFF, r >> 8
        elif a == 0x4204:
            self.div = (self.div & 0xFF00) | v
        elif a == 0x4205:
            self.div = (self.div & 0xFF) | v << 8
        elif a == 0x4206:
            q, r = (self.div // v, self.div % v) if v else (0xFFFF, self.div)
            self.res = [q & 0xFF, q >> 8, r & 0xFF, r >> 8]
        elif a == 0x420B:
            for ch in range(8):
                if v >> ch & 1:
                    self.do_dma(ch)
        elif 0x4300 <= a <= 0x437F:
            self.dma[(a >> 4) & 7][a & 0xF] = v

    def do_dma(self, ch):
        r = self.dma[ch]
        mode, bb = r[0], r[1]
        src = r[2] | r[3] << 8 | r[4] << 16
        n = r[5] | r[6] << 8 or 0x10000
        pattern = [[0], [0, 1], [0, 0], [0, 0, 1, 1], [0, 1, 2, 3], [0, 1, 0, 1], [0, 0], [0, 0, 1, 1]][mode & 7]
        step = 0 if mode & 0x08 else (-1 if mode & 0x10 else 1)
        for i in range(n):
            b = 0x2100 | ((bb + pattern[i % len(pattern)]) & 0xFF)
            if mode & 0x80:
                self.write(src, self.io_read(b) or 0)
            else:
                self.io_write(b, self.read(src))
            src = (src & 0xFF0000) | ((src + step) & 0xFFFF)
        r[5] = r[6] = 0

    # ---------------------------------------------------------------- timing
    def run(self, frames=1, until=None):
        cpu = self.cpu
        for _ in range(frames):
            for self.line in range(self.LINES):
                if self.line == self.VBL:
                    self.nmi_flag = 0x80
                    if self.nmitimen & 0x80:
                        cpu.nmi_pending = True
                for _ in range(self.IPL):
                    cpu.step()
                    if until and until(self):
                        return True
                if cpu.waiting and not (self.nmitimen & 0x80):
                    pass
            self.frame += 1
        return False
