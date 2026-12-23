"""65C816 flow tracer for the PAR MK3 BIOS (128 KB LoROM, executed from bank $00).

Walks the code from the vectors, the menus and the seeds in hints.py while
tracking the M/X flags, and produces a byte-by-byte map: instruction start,
instruction continuation, data, unknown.

Relocated blocks (copied to SRAM/WRAM and executed elsewhere) are traced at
their run-time address. Since several blocks may share the same run-time
address ($7E8000), each work item carries its current block.

Usage: python trace.py [rom.bin]  -> trace_report.txt + trace.pickle
"""
import sys, os, pickle, collections
from op65816 import OPS, size, ENDS, BRANCHES
import hints

HERE = os.path.dirname(os.path.abspath(__file__))
DEFAULT_ROM = os.path.join(HERE, '..', '..', 'REF1080-SNES-Pro-Action-Replay-Mk3',
                           'Pro Action Replay Mk3 BIOS (v1.0u).bin')
RELOC = hints.RELOC  # [(run-time address, source ROM address, length, name)]


def rom_off(addr):
    """CPU ROM address (banks 00-03 and mirrors) -> file offset, or None."""
    bank, a = addr >> 16, addr & 0xFFFF
    if a >= 0x8000 and bank & 0x7F < 0x40:
        return ((bank & 3) << 15) | (a & 0x7FFF)
    return None


def resolve(addr, blk=None):
    """-> (offset, block). The current block takes priority; otherwise a unique block covering addr."""
    if blk is not None:
        rt, src, ln, _ = RELOC[blk]
        if rt <= addr < rt + ln:
            return rom_off(src + addr - rt), blk
    hits = [i for i, (rt, src, ln, _) in enumerate(RELOC) if rt <= addr < rt + ln]
    if len(hits) == 1:
        rt, src, ln, _ = RELOC[hits[0]]
        return rom_off(src + addr - rt), hits[0]
    if len(hits) > 1:
        return 'ambiguous', None
    return rom_off(addr), None


def norm(addr):
    """Folds the FastROM mirrors $80-$83:8000+ back to $00-$03."""
    if addr & 0x800000 and (addr & 0xFFFF) >= 0x8000:
        return addr & 0x7FFFFF
    return addr


class Tracer:
    def __init__(self, rom):
        self.rom = rom
        self.version, xdata, xentries, self.pclink = hints.adapt(rom)
        self.data = hints.DATA + [(hints.MENU_START, hints.MENU_END - hints.MENU_START)] + xdata
        self.entries = hints.ENTRIES + xentries
        self.KIND = bytearray(len(rom))   # 0 unknown, 1 instr start, 2 continuation, 3 data
        self.STATES = collections.defaultdict(set)
        self.SIZES = {}
        self.RUNTIME = {}                 # offset -> run-time address
        self.XREF = collections.defaultdict(set)
        self.ISSUES, self.INDIRECT = [], []
        self.CALLS = set()
        for a, n in self.data:
            o = rom_off(a)
            self.KIND[o:o + n] = bytes([3]) * n

    def rd(self, off, n):
        return int.from_bytes(self.rom[off:off + n], 'little')

    def trace(self, entry, m, x, why, blk=None):
        rom, K = self.rom, self.KIND
        work = [(norm(entry), m, x, why, (), blk)]
        while work:
            pc, m, x, why, stack, blk = work.pop()
            while True:
                off, blk = resolve(pc, blk)
                if off is None or off == 'ambiguous':
                    self.ISSUES.append(f'{why}: {"ambiguous" if off else "out-of-ROM"} target ${pc:06X}')
                    break
                revisit = K[off] == 1
                if revisit:
                    if (m, x) in self.STATES[off]:
                        break
                    if size(rom[off], m, x) != self.SIZES[off]:
                        self.ISSUES.append(f'M/X size conflict at ${pc:06X}: '
                                           f'{sorted(self.STATES[off])} vs {(m, x)} ({why})')
                        break
                elif K[off] in (2, 3):
                    self.ISSUES.append(f'{why}: ${pc:06X} falls inside '
                                       f'{"an instruction" if K[off] == 2 else "data"}')
                    break
                op = rom[off]
                mn, mode = OPS[op]
                n = size(op, m, x)
                if not revisit:
                    if any(K[off + i] for i in range(1, n)):
                        self.ISSUES.append(f'{why}: instr ${pc:06X} overlaps code/data')
                        break
                    K[off] = 1
                    K[off + 1:off + n] = bytes([2]) * (n - 1)
                    self.SIZES[off] = n
                    self.RUNTIME[off] = pc
                self.STATES[off].add((m, x))
                arg = self.rd(off + 1, n - 1)
                nxt = pc + n
                # --- flags
                if mn == 'rep':
                    m, x = m and not arg & 0x20, x and not arg & 0x10
                elif mn == 'sep':
                    m, x = m or bool(arg & 0x20), x or bool(arg & 0x10)
                elif mn == 'php':
                    stack = stack + ((m, x),)
                elif mn == 'plp':
                    if stack:
                        (m, x), stack = stack[-1], stack[:-1]
                    else:
                        self.ISSUES.append(f'plp without known php at ${pc:06X} ({why})')
                elif mn == 'xce':
                    m, x = True, True
                # --- flow
                tgt = None
                if mn in BRANCHES:
                    rel = arg - (0x100 if arg & 0x80 else 0) if mode == 'rel8' else \
                          arg - (0x10000 if arg & 0x8000 else 0)
                    tgt = (pc & 0xFF0000) | ((nxt + rel) & 0xFFFF)
                elif mn in ('jsr', 'jmp') and mode == 'abs':
                    tgt = (pc & 0xFF0000) | arg
                elif mn in ('jsl', 'jml') and mode == 'long':
                    tgt = arg
                elif mode in ('absi', 'absil', 'absix'):
                    if pc in hints.INDIRECT:
                        for t in hints.INDIRECT[pc]:
                            self.XREF[t].add(pc)
                            work.append((norm(t), m, x, f'table ${pc:06X}', (), blk))
                    else:
                        self.INDIRECT.append((pc, mn, mode, arg))
                if tgt is not None:
                    self.XREF[tgt].add(pc)
                    if tgt in hints.EXTERNAL:
                        pass
                    elif mn in ('jsr', 'jsl'):
                        self.CALLS.add(tgt)
                        st = hints.CALLSTATE.get(tgt, (m, x))
                        work.append((norm(tgt), st[0], st[1], f'call ${pc:06X}', (), blk))
                        if tgt in hints.NORETURN:
                            break
                        m, x = hints.RETSTATE.get(tgt, (m, x))
                    else:
                        work.append((norm(tgt), m, x, f'jump ${pc:06X}', stack, blk))
                if mn in ENDS:
                    break
                pc = nxt

    def menus(self):
        """Contiguous linked lists at $MENU_START: [next:2][x][y][w][h][type][handler:4]..."""
        self.MENU_LISTS = {}
        rec, cur = hints.MENU_START, []
        while rec < hints.MENU_END:
            nx = self.rd(rom_off(rec), 2)
            if nx == 0:
                if cur:
                    self.MENU_LISTS[cur[0]] = cur
                cur, rec = [], rec + 2
                continue
            assert rec < nx < rec + 0x80, f'invalid menu record ${rec:04X}'
            cur.append(rec)
            rec = nx
        for chain in self.MENU_LISTS.values():
            for r in chain:
                h = self.rd(rom_off(r) + 7, 3)
                self.XREF[h].add(r)
                self.trace(h, True, False, f'menu handler ${r:04X}')

    def run(self):
        for name, vec in (('RESET', 0xFFFC), ('NMI', 0xFFEA), ('BRK', 0xFFE6)):
            self.trace(self.rd(rom_off(vec), 2), True, True, f'{name} vector')
        for e in self.entries:
            addr, m, x = e[:3]
            blk = next((i for i, r in enumerate(RELOC) if r[3] == e[3]), None) if len(e) > 3 else None
            self.trace(addr, m, x, f'seed ${addr:06X}', blk)
        self.menus()
        return self


def report(t, path):
    rom, K = t.rom, t.KIND
    with open(path, 'w', encoding='utf-8') as f:
        f.write(f'code bytes: {sum(1 for k in K if k in (1, 2))}  declared data: {K.count(3)}'
                f'  instructions: {K.count(1)}\n\n== Unresolved indirect jumps\n')
        for pc, mn, mode, arg in sorted(set(t.INDIRECT)):
            f.write(f'  ${pc:06X} {mn} {mode} ${arg:04X}\n')
        f.write('\n== Issues\n')
        for s in sorted(set(t.ISSUES)):
            f.write('  ' + s + '\n')
        f.write('\n== Uncovered bank $00 areas (excluding $FF/$00 fill)\n')
        o = 0
        while o < 0x8000:
            if K[o] == 0:
                s = o
                while o < 0x8000 and K[o] == 0:
                    o += 1
                blk = rom[s:o]
                if blk.count(0xFF) + blk.count(0x00) < len(blk):
                    f.write(f'  ${0x8000 + s:04X}-${0x8000 + o - 1:04X} ({o - s} bytes)\n')
            else:
                o += 1


if __name__ == '__main__':
    rom = open(sys.argv[1] if len(sys.argv) > 1 else DEFAULT_ROM, 'rb').read()
    t = Tracer(rom).run()
    report(t, os.path.join(HERE, 'trace_report.txt'))
    pickle.dump({k: getattr(t, k) for k in ('KIND', 'SIZES', 'RUNTIME')} |
                {'STATES': dict(t.STATES), 'XREF': dict(t.XREF)},
                open(os.path.join(HERE, 'trace.pickle'), 'wb'))
    sys.stdout.reconfigure(encoding='utf-8')
    print(open(os.path.join(HERE, 'trace_report.txt'), encoding='utf-8').read())
