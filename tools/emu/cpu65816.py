"""65C816 interpreter (instruction-level accuracy, no cycle timing).

The bus is provided by the `bus` object: bus.read(addr24) -> int, bus.write(addr24, v).
"""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from op65816 import OPS  # noqa: E402

C, Z, I, Dm, X, M, V, N = 0x01, 0x02, 0x04, 0x08, 0x10, 0x20, 0x40, 0x80


class CPU:
    def __init__(self, bus):
        self.bus = bus
        self.reset()

    def reset(self):
        self.a = self.x = self.y = 0
        self.s = 0x01FF
        self.d = 0
        self.db = self.pb = 0
        self.p = M | X | I
        self.e = 1
        self.waiting = False
        self.stopped = False
        self.nmi_pending = False
        self.irq_line = False
        self.pc = self.r16(0xFFFC)
        self.icount = 0

    # ------------------------------------------------------------ memory
    def r8(self, a):
        return self.bus.read(a & 0xFFFFFF)

    def w8(self, a, v):
        self.bus.write(a & 0xFFFFFF, v & 0xFF)

    def r16(self, a):
        return self.r8(a) | self.r8(a + 1) << 8

    def r16b0(self, a):          # 16-bit read in bank 0 with 16-bit wrap-around
        return self.r8(a & 0xFFFF) | self.r8((a + 1) & 0xFFFF) << 8

    def r24b0(self, a):
        return self.r16b0(a) | self.r8((a + 2) & 0xFFFF) << 16

    def fetch(self):
        v = self.r8(self.pb << 16 | self.pc)
        self.pc = (self.pc + 1) & 0xFFFF
        return v

    def fetch16(self):
        return self.fetch() | self.fetch() << 8

    def fetch24(self):
        return self.fetch16() | self.fetch() << 16

    # ------------------------------------------------------------ stack
    def push8(self, v):
        self.w8(self.s, v)
        self.s = (self.s - 1) & 0xFFFF
        if self.e:
            self.s = 0x0100 | (self.s & 0xFF)

    def pull8(self):
        self.s = (self.s + 1) & 0xFFFF
        if self.e:
            self.s = 0x0100 | (self.s & 0xFF)
        return self.r8(self.s)

    def push16(self, v):
        self.push8(v >> 8)
        self.push8(v)

    def pull16(self):
        lo = self.pull8()
        return lo | self.pull8() << 8

    # ------------------------------------------------------------ flags
    @property
    def m8(self):
        return bool(self.p & M)

    @property
    def x8(self):
        return bool(self.p & X)

    def setp(self, v):
        self.p = v & 0xFF
        if self.e:
            self.p |= M | X
        if self.p & X:
            self.x &= 0xFF
            self.y &= 0xFF

    def nz(self, v, w8):
        if w8:
            v &= 0xFF
            self.p = (self.p & ~(N | Z)) | (v & 0x80) | (0 if v else Z)
        else:
            v &= 0xFFFF
            self.p = (self.p & ~(N | Z)) | ((v >> 8) & 0x80) | (0 if v else Z)

    # ------------------------------------------------------------ addressing
    def ea(self, mode):
        """24-bit effective address for memory modes."""
        if mode == 'dp':
            return (self.d + self.fetch()) & 0xFFFF
        if mode == 'dpx':
            return (self.d + self.fetch() + self.x) & 0xFFFF
        if mode == 'dpy':
            return (self.d + self.fetch() + self.y) & 0xFFFF
        if mode == 'dpi':
            return self.db << 16 | self.r16b0(self.d + self.fetch())
        if mode == 'dpil':
            return self.r24b0(self.d + self.fetch())
        if mode == 'dpix':
            return self.db << 16 | self.r16b0(self.d + self.fetch() + self.x)
        if mode == 'dpiy':
            return ((self.db << 16 | self.r16b0(self.d + self.fetch())) + self.y) & 0xFFFFFF
        if mode == 'dpily':
            return (self.r24b0(self.d + self.fetch()) + self.y) & 0xFFFFFF
        if mode == 'sr':
            return (self.s + self.fetch()) & 0xFFFF
        if mode == 'sriy':
            return ((self.db << 16 | self.r16b0(self.s + self.fetch())) + self.y) & 0xFFFFFF
        if mode == 'abs':
            return self.db << 16 | self.fetch16()
        if mode == 'absx':
            return ((self.db << 16 | self.fetch16()) + self.x) & 0xFFFFFF
        if mode == 'absy':
            return ((self.db << 16 | self.fetch16()) + self.y) & 0xFFFFFF
        if mode == 'long':
            return self.fetch24()
        if mode == 'longx':
            return (self.fetch24() + self.x) & 0xFFFFFF
        raise ValueError(mode)

    def rd(self, a, w8):
        return self.r8(a) if w8 else self.r8(a) | self.r8(a + 1) << 8

    def wr(self, a, v, w8):
        self.w8(a, v)
        if not w8:
            self.w8(a + 1, v >> 8)

    def operand(self, mode, w8):
        """Operand value (read) -> (value, address or None)."""
        if mode in ('immm', 'immx', 'imm8'):
            return (self.fetch() if w8 else self.fetch16()), None
        a = self.ea(mode)
        return self.rd(a, w8), a

    # ------------------------------------------------------------ arithmetic
    def adc(self, v, w8):
        a = self.a & (0xFF if w8 else 0xFFFF)
        c = self.p & C
        if self.p & Dm:
            res, cin = 0, c
            for sh in range(0, 8 if w8 else 16, 4):
                dsum = ((a >> sh) & 0xF) + ((v >> sh) & 0xF) + cin
                cin = 1 if dsum > 9 else 0
                if cin:
                    dsum += 6
                res |= (dsum & 0xF) << sh
            r, carry = res, cin
        else:
            r = a + v + c
            carry = r >> (8 if w8 else 16)
        top = 0x80 if w8 else 0x8000
        mask = 0xFF if w8 else 0xFFFF
        ov = (~(a ^ v) & (a ^ r) & top) != 0
        self.p = (self.p & ~(C | V)) | (C if carry else 0) | (V if ov else 0)
        r &= mask
        self.nz(r, w8)
        self.a = (self.a & 0xFF00) | r if w8 else r

    def sbc(self, v, w8):
        mask = 0xFF if w8 else 0xFFFF
        if self.p & Dm:
            a = self.a & mask
            borrow = 0 if self.p & C else 1
            res = 0
            for sh in range(0, 8 if w8 else 16, 4):
                dd = ((a >> sh) & 0xF) - ((v >> sh) & 0xF) - borrow
                borrow = 1 if dd < 0 else 0
                if borrow:
                    dd += 10
                res |= (dd & 0xF) << sh
            top = 0x80 if w8 else 0x8000
            rb = a + (v ^ mask) + (self.p & C)
            ov = (~(a ^ (v ^ mask)) & (a ^ rb) & top) != 0
            self.p = (self.p & ~(C | V)) | (0 if borrow else C) | (V if ov else 0)
            self.nz(res, w8)
            self.a = (self.a & 0xFF00) | res if w8 else res
        else:
            self.adc(v ^ mask, w8)

    def cmp(self, r, v, w8):
        mask = 0xFF if w8 else 0xFFFF
        t = (r & mask) - v
        self.p = (self.p & ~C) | (C if t >= 0 else 0)
        self.nz(t & mask, w8)

    # ------------------------------------------------------------ interrupts
    def interrupt(self, vec_native, vec_emul, brk=False):
        if self.e:
            self.push16(self.pc)
            self.push8(self.p | (0x10 if brk else 0))
            self.pc = self.r16(vec_emul)
        else:
            self.push8(self.pb)
            self.push16(self.pc)
            self.push8(self.p)
            self.pc = self.r16(vec_native)
        self.p = (self.p | I) & ~Dm
        self.pb = 0

    # ------------------------------------------------------------ execution
    def step(self):
        if self.nmi_pending:
            self.nmi_pending = False
            self.waiting = False
            self.interrupt(0xFFEA, 0xFFFA)
        elif self.irq_line and not self.p & I:
            self.waiting = False
            self.interrupt(0xFFEE, 0xFFFE)
        if self.waiting or self.stopped:
            return
        self.icount += 1
        self.last_pc = self.pb << 16 | self.pc
        op = self.fetch()
        mn, mode = OPS[op]
        getattr(self, 'op_' + mn)(mode)

    # --- loads / stores
    def _ld(self, reg, mode, w8):
        v, _ = self.operand(mode, w8)
        self.nz(v, w8)
        return v

    def op_lda(self, mode):
        v = self._ld('a', mode, self.m8)
        self.a = (self.a & 0xFF00) | v if self.m8 else v

    def op_ldx(self, mode):
        self.x = self._ld('x', mode, self.x8)

    def op_ldy(self, mode):
        self.y = self._ld('y', mode, self.x8)

    def op_sta(self, mode):
        self.wr(self.ea(mode), self.a, self.m8)

    def op_stx(self, mode):
        self.wr(self.ea(mode), self.x, self.x8)

    def op_sty(self, mode):
        self.wr(self.ea(mode), self.y, self.x8)

    def op_stz(self, mode):
        self.wr(self.ea(mode), 0, self.m8)

    # --- logic / arithmetic on A
    def _alu(self, mode):
        v, _ = self.operand(mode, self.m8)
        return v

    def _seta(self, v):
        if self.m8:
            self.a = (self.a & 0xFF00) | (v & 0xFF)
        else:
            self.a = v & 0xFFFF
        self.nz(v, self.m8)

    def op_ora(self, mode):
        self._seta((self.a | self._alu(mode)))

    def op_and(self, mode):
        self._seta(self.a & self._alu(mode))

    def op_eor(self, mode):
        self._seta((self.a ^ self._alu(mode)))

    def op_adc(self, mode):
        self.adc(self._alu(mode), self.m8)

    def op_sbc(self, mode):
        self.sbc(self._alu(mode), self.m8)

    def op_cmp(self, mode):
        self.cmp(self.a, self._alu(mode), self.m8)

    def op_cpx(self, mode):
        v, _ = self.operand(mode, self.x8)
        self.cmp(self.x, v, self.x8)

    def op_cpy(self, mode):
        v, _ = self.operand(mode, self.x8)
        self.cmp(self.y, v, self.x8)

    def op_bit(self, mode):
        w8 = self.m8
        v, _ = self.operand(mode, w8)
        a = self.a & (0xFF if w8 else 0xFFFF)
        self.p = (self.p & ~Z) | (0 if a & v else Z)
        if mode != 'immm':
            top = 0x80 if w8 else 0x8000
            self.p = (self.p & ~(N | V)) | (N if v & top else 0) | (V if v & (top >> 1) else 0)

    def op_tsb(self, mode):
        w8 = self.m8
        a_ = self.ea(mode)
        v = self.rd(a_, w8)
        acc = self.a & (0xFF if w8 else 0xFFFF)
        self.p = (self.p & ~Z) | (0 if acc & v else Z)
        self.wr(a_, v | acc, w8)

    def op_trb(self, mode):
        w8 = self.m8
        a_ = self.ea(mode)
        v = self.rd(a_, w8)
        acc = self.a & (0xFF if w8 else 0xFFFF)
        self.p = (self.p & ~Z) | (0 if acc & v else Z)
        self.wr(a_, v & ~acc, w8)

    # --- shifts / inc / dec (accumulator or memory)
    def _rmw(self, mode, fn):
        w8 = self.m8
        if mode == 'acc':
            v = self.a & (0xFF if w8 else 0xFFFF)
            r = fn(v, w8)
            self._seta(r)
            return
        a_ = self.ea(mode)
        r = fn(self.rd(a_, w8), w8)
        self.wr(a_, r, w8)
        self.nz(r, w8)

    def _shift(self, v, w8, left, rot):
        top = 0x80 if w8 else 0x8000
        mask = 0xFF if w8 else 0xFFFF
        cin = self.p & C
        if left:
            cout = v & top
            r = ((v << 1) | (cin if rot else 0)) & mask
        else:
            cout = v & 1
            r = (v >> 1) | ((top if cin else 0) if rot else 0)
        self.p = (self.p & ~C) | (C if cout else 0)
        return r

    def op_asl(self, mode):
        self._rmw(mode, lambda v, w: self._shift(v, w, True, False))

    def op_lsr(self, mode):
        self._rmw(mode, lambda v, w: self._shift(v, w, False, False))

    def op_rol(self, mode):
        self._rmw(mode, lambda v, w: self._shift(v, w, True, True))

    def op_ror(self, mode):
        self._rmw(mode, lambda v, w: self._shift(v, w, False, True))

    def op_inc(self, mode):
        self._rmw(mode, lambda v, w: (v + 1) & (0xFF if w else 0xFFFF))

    def op_dec(self, mode):
        self._rmw(mode, lambda v, w: (v - 1) & (0xFF if w else 0xFFFF))

    def _ix(self, v):
        v &= 0xFF if self.x8 else 0xFFFF
        self.nz(v, self.x8)
        return v

    def op_inx(self, mode): self.x = self._ix(self.x + 1)
    def op_iny(self, mode): self.y = self._ix(self.y + 1)
    def op_dex(self, mode): self.x = self._ix(self.x - 1)
    def op_dey(self, mode): self.y = self._ix(self.y - 1)

    # --- transfers
    def op_tax(self, mode): self.x = self._ix(self.a)
    def op_tay(self, mode): self.y = self._ix(self.a)
    def op_txy(self, mode): self.y = self._ix(self.x)
    def op_tyx(self, mode): self.x = self._ix(self.y)

    def op_tsx(self, mode): self.x = self._ix(self.s)
    def op_txa(self, mode): self._seta(self.x if not self.m8 else (self.x & 0xFF))
    def op_tya(self, mode): self._seta(self.y if not self.m8 else (self.y & 0xFF))

    def op_txs(self, mode):
        self.s = (0x0100 | (self.x & 0xFF)) if self.e else self.x

    def op_tcs(self, mode):
        self.s = (0x0100 | (self.a & 0xFF)) if self.e else self.a

    def op_tsc(self, mode):
        self.a = self.s
        self.nz(self.a, False)

    def op_tcd(self, mode):
        self.d = self.a
        self.nz(self.d, False)

    def op_tdc(self, mode):
        self.a = self.d
        self.nz(self.a, False)

    def op_xba(self, mode):
        self.a = ((self.a >> 8) | (self.a << 8)) & 0xFFFF
        self.nz(self.a & 0xFF, True)

    # --- stack
    def op_pha(self, mode):
        if self.m8: self.push8(self.a)
        else: self.push16(self.a)

    def op_phx(self, mode):
        if self.x8: self.push8(self.x)
        else: self.push16(self.x)

    def op_phy(self, mode):
        if self.x8: self.push8(self.y)
        else: self.push16(self.y)

    def op_pla(self, mode):
        v = self.pull8() if self.m8 else self.pull16()
        self._seta(v)

    def op_plx(self, mode):
        self.x = self._ix(self.pull8() if self.x8 else self.pull16())

    def op_ply(self, mode):
        self.y = self._ix(self.pull8() if self.x8 else self.pull16())

    def op_php(self, mode): self.push8(self.p | (0x30 if self.e else 0))
    def op_plp(self, mode): self.setp(self.pull8())
    def op_phb(self, mode): self.push8(self.db)
    def op_phk(self, mode): self.push8(self.pb)
    def op_phd(self, mode): self.push16(self.d)

    def op_plb(self, mode):
        self.db = self.pull8()
        self.nz(self.db, True)

    def op_pld(self, mode):
        self.d = self.pull16()
        self.nz(self.d, False)

    def op_pea(self, mode): self.push16(self.fetch16())

    def op_pei(self, mode): self.push16(self.r16b0(self.d + self.fetch()))

    def op_per(self, mode):
        rel = self.fetch16()
        self.push16((self.pc + rel) & 0xFFFF)

    # --- flags
    def op_clc(self, mode): self.p &= ~C
    def op_sec(self, mode): self.p |= C
    def op_cli(self, mode): self.p &= ~I
    def op_sei(self, mode): self.p |= I
    def op_cld(self, mode): self.p &= ~Dm
    def op_sed(self, mode): self.p |= Dm
    def op_clv(self, mode): self.p &= ~V

    def op_rep(self, mode): self.setp(self.p & ~self.fetch())
    def op_sep(self, mode): self.setp(self.p | self.fetch())

    def op_xce(self, mode):
        c = self.p & C
        self.p = (self.p & ~C) | (C if self.e else 0)
        self.e = 1 if c else 0
        if self.e:
            self.setp(self.p | M | X)
            self.s = 0x0100 | (self.s & 0xFF)

    # --- branches / jumps
    def _branch(self, cond):
        rel = self.fetch()
        if cond:
            self.pc = (self.pc + (rel - 256 if rel & 0x80 else rel)) & 0xFFFF

    def op_bpl(self, mode): self._branch(not self.p & N)
    def op_bmi(self, mode): self._branch(self.p & N)
    def op_bvc(self, mode): self._branch(not self.p & V)
    def op_bvs(self, mode): self._branch(self.p & V)
    def op_bcc(self, mode): self._branch(not self.p & C)
    def op_bcs(self, mode): self._branch(self.p & C)
    def op_bne(self, mode): self._branch(not self.p & Z)
    def op_beq(self, mode): self._branch(self.p & Z)
    def op_bra(self, mode): self._branch(True)

    def op_brl(self, mode):
        rel = self.fetch16()
        self.pc = (self.pc + rel) & 0xFFFF

    def op_jmp(self, mode):
        if mode == 'abs':
            self.pc = self.fetch16()
        elif mode == 'absi':
            self.pc = self.r16b0(self.fetch16())
        else:  # absix
            a = self.fetch16()
            self.pc = self.r16(self.pb << 16 | ((a + self.x) & 0xFFFF))

    def op_jml(self, mode):
        if mode == 'long':
            t = self.fetch24()
        else:  # absil
            t = self.r24b0(self.fetch16())
        self.pb, self.pc = t >> 16, t & 0xFFFF

    def op_jsr(self, mode):
        if mode == 'abs':
            t = self.fetch16()
            self.push16((self.pc - 1) & 0xFFFF)
            self.pc = t
        else:  # absix
            a = self.fetch16()
            self.push16((self.pc - 1) & 0xFFFF)
            self.pc = self.r16(self.pb << 16 | ((a + self.x) & 0xFFFF))

    def op_jsl(self, mode):
        t = self.fetch24()
        self.push8(self.pb)
        self.push16((self.pc - 1) & 0xFFFF)
        self.pb, self.pc = t >> 16, t & 0xFFFF

    def op_rts(self, mode):
        self.pc = (self.pull16() + 1) & 0xFFFF

    def op_rtl(self, mode):
        self.pc = (self.pull16() + 1) & 0xFFFF
        self.pb = self.pull8()

    def op_rti(self, mode):
        self.setp(self.pull8())
        self.pc = self.pull16()
        if not self.e:
            self.pb = self.pull8()

    def op_brk(self, mode):
        self.fetch()
        self.interrupt(0xFFE6, 0xFFFE, brk=True)

    def op_cop(self, mode):
        self.fetch()
        self.interrupt(0xFFE4, 0xFFF4)

    def op_wdm(self, mode): self.fetch()
    def op_nop(self, mode): pass
    def op_wai(self, mode): self.waiting = True
    def op_stp(self, mode): self.stopped = True

    def _move(self, step):
        dst, src = self.fetch(), self.fetch()
        self.db = dst
        while True:
            self.w8(dst << 16 | self.y, self.r8(src << 16 | self.x))
            self.x = (self.x + step) & (0xFF if self.x8 else 0xFFFF)
            self.y = (self.y + step) & (0xFF if self.x8 else 0xFFFF)
            self.a = (self.a - 1) & 0xFFFF
            if self.a == 0xFFFF:
                break

    def op_mvn(self, mode): self._move(1)
    def op_mvp(self, mode): self._move(-1)
