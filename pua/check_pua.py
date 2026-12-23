"""Runs the PUA firmware built from pua/src in the project emulator (tools/emu) with the test cartridge.

The firmware takes the place of the MK3 BIOS on the same board model (LZ95G72 + EPROM),
switch in the UP position (comparators active). Scenarios:
  1. unknown game, NTSC console: header read, checksum, all slots disabled, inverted region;
  2. unknown game, PAL console: inverted region the other way;
  3. game in the database (a record for the test cartridge is appended to a copy of the
     firmware): code injection in slots 0-3, ROM patch in slot 4, forced NTSC on a PAL console;
  4. manual menu (Select at power-on), slot_shadow filled as the code editor would,
     EXIT TO GAME: bank 7E and zero slots are disabled, except a zero slot followed by a
     slot with a non-zero bank (off-by-one in program_slots); the other slots are programmed.
Every write to the LZ95G72 registers is recorded to check the order of the slot bytes.

Needs build/pua.sfc (python pua/build.py) and build/testcart.sfc (python tools/validate.py).
Usage: python pua/check_pua.py
"""
import os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
WORK = os.path.normpath(os.path.join(HERE, '..'))
sys.path.insert(0, os.path.join(WORK, 'tools', 'emu'))
from snes import SNES  # noqa: E402

PUA = open(os.path.join(WORK, 'build', 'pua.sfc'), 'rb').read()
CART = open(os.path.join(WORK, 'build', 'testcart.sfc'), 'rb').read()
LABELS = {l.split()[2][1:]: int(l.split()[1], 16) for l in open(os.path.join(WORK, 'build', 'testcart.lbl'))}
PUA_LABELS = {l.split()[2][1:]: int(l.split()[1], 16) for l in open(os.path.join(WORK, 'build', 'pua.lbl'))}
PATCH = LABELS['patch_site'] + 1          # immediate of "lda #$11"
HOOK = LABELS['hook_site']                # lda $14 / inc a / nop (4 bytes)
DB_END = 0x02C3                           # file offset of the database end marker
DP = 0x0100
fails = []


def check(cond, msg):
    print(('ok    ' if cond else 'FAIL  ') + msg)
    if not cond:
        fails.append(msg)


def game_checksum(rom):
    """The firmware's sum: words of $00:8000-FFFD, one clc only (carries propagate)."""
    acc = c = 0
    for a in range(0x0000, 0x7FFE, 2):
        t = acc + (rom[a] | rom[a + 1] << 8) + c
        acc, c = t & 0xFFFF, t >> 16
    return acc


class Run:
    """Power-on with the given firmware, records the LZ95G72 register writes."""

    def __init__(self, firmware, pal=False, joy=0):
        self.s = s = SNES(firmware, CART, pal_console=pal)
        s.board.switch = 0                        # UP: comparators active in game mode
        s.joy = joy
        self.regs = []                            # (address, value) of register writes
        self.at_launch = None

        def watch(addr, v, kind, exp, cart_ok):
            if kind == 'w' and (addr >> 16 == 0x10 and addr & 0xFFFF < 0x40
                                or addr >> 16 in (0x20, 0x30) and addr & 0xE000 == 0x6000):
                self.regs.append((addr, v))
                if addr == 0x10003C and self.at_launch is None:
                    self.at_launch = bytes(s.wram[:0x200])      # WRAM $0000-01FF (DP, stack)
        s.watch = watch

    def until_launch(self, frames=600):
        s = self.s
        s.run(frames=frames, until=lambda m: 'control_b' in m.board.log)
        return 'control_b' in s.board.log

    def slot_order_ok(self):
        """Every slot written MSB, MID, LSB, DTA (= $10:0003+4n down to $10:0000+4n)."""
        w = [a & 0xFF for a, _ in self.regs if a >> 16 == 0x10 and a & 0xFFFF < 0x1C]
        return w == [4 * n + k for n in range(7) for k in (3, 2, 1, 0)]

    def ctrl_a_writes(self):
        return [v for a, v in self.regs if a == 0x10001C]


# ------------------------------------------------------------------ 1. unknown game, NTSC console
print('== 1. unknown game, NTSC console')
r = Run(PUA)
check(r.until_launch(), 'Control B written: game launched')
s, b = r.s, r.s.board
ck = game_checksum(CART)
check(s.wram[0x8000:0x8040] == CART[0x7FC0:0x8000], 'game header copied to $7E:8000 with Control A = $10')
dp = r.at_launch
check(dp[DP + 0xB0] | dp[DP + 0xB1] << 8 == ck, f'game_checksum = ${ck:04X} (sum of $8000-$FFFD)')
check(r.ctrl_a_writes() == [0x10, 0x00, 0x80], 'Control A: $10 (header), $00 (EPROM back), $80 at launch')
check(b.ctrl_a == 0x80, 'not in the database: region inverted (PAL forced on an NTSC console)')
check(all(sl == [0xFFFFFF, 0xFF] for sl in b.slots), 'all 7 slots disabled: $FFFFFF <- $FF')
check(r.slot_order_ok(), 'slot bytes written MSB, MID, LSB, DTA for each slot')
check((0x206000, 0) in r.regs and (0x306000, 0) in r.regs, 'Control C ($20:6000) and $30:6000 written with 0')
check([a for a, _ in r.regs][-1] == 0x10003C, 'Control B is the last register write')
check(dp[DP + 0x94] | dp[DP + 0x95] << 8 == 0x5742, 'warm_magic = "BW" at $0194')
s.run(frames=60)
w = s.wram
check(s.cpu.pb == 0 and s.cpu.pc < 0x8040 or s.cpu.waiting, 'the CPU runs the game')
check(w[0x20] | w[0x21] << 8 >= 50, 'game NMI called every frame')
check(w[0x12] == 0x11, 'no ROM patch: the game reads $11')
check(s.read(0x00213F) & 0x10 == 0x10, '$213F bit 4 reads 1 (50 Hz) on the NTSC console [H-VID]')
check(not s.conflicts, 'no bus conflict')

# ------------------------------------------------------------------ 2. unknown game, PAL console
print('== 2. unknown game, PAL console')
r = Run(PUA, pal=True)
check(r.until_launch(), 'Control B written: game launched')
check(r.s.board.ctrl_a == 0x40, 'region inverted: NTSC forced on a PAL console')
r.s.run(frames=10)
check(r.s.read(0x00213F) & 0x10 == 0, '$213F bit 4 reads 0 (60 Hz) on the PAL console')
check(not r.s.conflicts, 'no bus conflict')

# ------------------------------------------------------------------ 3. game in the database
print('== 3. test cartridge added to the database')
DEST = 0x7FF000
code = bytes([0xE6, 0x32,                                   # inc $32 (marker, 8-bit A in the game)
              0xA5, 0x14, 0x1A, 0xEA,                       # replayed: lda $14 / inc a / nop
              0xEA, 0xEA,                                   # padding
              0x5C, (HOOK + 4) & 0xFF, (HOOK + 4) >> 8, 0x00])   # jml back after the hook
groups = 2 + len(code) // 4
entries = bytes([DEST >> 16, DEST >> 8 & 0xFF, DEST & 0xFF, groups, 0x00, HOOK >> 8, HOOK & 0xFF, 0x00]) + code
entries += bytes([0x00, PATCH >> 8, PATCH & 0xFF, 0x99])    # ROM patch
entries += b'\xff\xff\xff\xfd'                               # FORCE_NTSC
count = len(entries) // 4
record = CART[0x7FC0:0x7FCA] + bytes([ck & 0xFF, ck >> 8, count]) + entries
fw = bytearray(PUA)
assert fw[DB_END:DB_END + len(record) + 10] == b'\xff' * (len(record) + 10) and count <= 7
fw[DB_END:DB_END + len(record)] = record
r = Run(bytes(fw), pal=True)
check(r.until_launch(), 'Control B written: game launched')
b = r.s.board
jml = [0x5C, DEST & 0xFF, DEST >> 8 & 0xFF, DEST >> 16]
check(b.slots[:4] == [[HOOK + i, jml[i]] for i in range(4)], f'slots 0-3 = JML ${DEST:06X} at ${HOOK:06X}-${HOOK + 3:06X}')
check(b.slots[4] == [PATCH, 0x99], 'slot 4 = ROM patch after the injection')
check(b.slots[5:] == [[0xFFFFFF, 0xFF]] * 2, 'slots 5-6 disabled')
check(bytes(r.s.wram[0x1F000:0x1F000 + len(code)]) == code, f'code copied to ${DEST:06X}')
check(b.ctrl_a == 0x40, 'FORCE_NTSC: Control A = $40 on a PAL console')
check(r.slot_order_ok(), 'slot bytes written MSB, MID, LSB, DTA for each slot')
r.s.run(frames=60)
w = r.s.wram
check(w[0x12] == 0x99, 'ROM patch: the game reads $99 instead of $11')
check(w[0x32] >= 50, 'injected code runs on every pass through the hook')
check(w[0x14] >= 50, 'overwritten instructions replayed by the injected code')
check(r.s.read(0x00213F) & 0x10 == 0, '$213F bit 4 reads 0 (60 Hz) on the PAL console')
check(not r.s.conflicts, 'no bus conflict')

# ------------------------------------------------------------------ 4. manual menu
print('== 4. manual menu (Select at power-on), EXIT TO GAME')
r = Run(PUA, joy=0x2000)                     # Select held
s = r.s
s.run(frames=40)
s.joy = 0
menu = PUA_LABELS['menu_loop']
check(s.run(frames=200, until=lambda m: m.cpu.pc == menu), 'menu engine reached (menu_loop)')
# slot_shadow as the code editor would leave it: slot 0 = ROM patch, slot 1 = WRAM code,
# slot 2 = 00000000 followed by slot 3 = the same patch through the $80 mirror, slots 4-6 = 0
shadow = DP + 0x2E
s.wram[shadow:shadow + 16] = bytes([0x00, PATCH >> 8, PATCH & 0xFF, 0x99, 0x7E, 0x00, 0x30, 0x55,
                                    0, 0, 0, 0, 0x80, PATCH >> 8, PATCH & 0xFF, 0x99])
s.run(frames=2)
s.joy = 0x0400                               # Down: EXIT TO GAME
s.run(frames=3)
s.joy = 0
s.run(frames=10)
s.joy = 0x8000                               # B: choose
check(r.until_launch(200), 'EXIT TO GAME: game launched')
b = s.board
check(b.slots[0] == [PATCH, 0x99], 'slot 0 = the code entered')
check(b.slots[1] == [0xFFFFFF, 0xFF], 'slot 1 (bank 7E) disabled by program_slots')
check(b.slots[2] == [0x000000, 0x00], 'slot 2 (00000000) NOT disabled: the zero test reads byte 4 = '
      'the bank of slot 3 ($80), off by one')
check(b.slots[3] == [0x800000 | PATCH, 0x99], 'slot 3 = the code entered (through the $80 mirror)')
check(all(sl == [0xFFFFFF, 0xFF] for sl in b.slots[4:]), 'slots 4-6 (00000000) disabled by program_slots')
check(b.ctrl_a == 0x40, 'manual mode: Control A = console region (NTSC), not inverted')
s.joy = 0
s.run(frames=30)
check(s.wram[0x12] == 0x99, 'the game reads the patched byte')
check(not s.conflicts, 'no bus conflict (the zero slot 2 never matches: $00:0000 is WRAM) [H-QUAL]')

print('\nRESULT:', 'SUCCESS' if not fails else f'{len(fails)} FAILURE(S)')
sys.exit(1 if fails else 0)
