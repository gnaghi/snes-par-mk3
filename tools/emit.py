"""Generate the ca65 source tree of the PAR MK3 BIOS (v1.0U + v1.0G) from the ROM dumps.

Both versions contain exactly the same code (instructions paired one to one);
only the texts, the cheat database and the pointers to them differ.

Steps:
  1. trace U and G (trace.py), pair the instructions, name everything from U
     (names.py, annot/*.py, snesregs.py);
  2. symbolize pointers (texts, menus, bank 2, PC link);
  3. split into compilation units (one ld65 segment each, computed
     .import/.export); resources go to assets/;
  4. merge U and G (remaining differences under .ifdef LANG_G);
  5. also write the ld65 configuration.

Usage: python emit.py --out DIR [--annot group1,group2]

The source tree in src/ and assets/ is now maintained by hand (frozen on
2026-10-02). This generator is kept for provenance: it only writes to an explicit
--out directory, e.g. to compare a fresh regeneration with the hand-edited tree.
"""
import os, re, sys, glob, difflib, textwrap, collections, importlib.util
from op65816 import OPS
import hints
import names
from snesregs import REGS, PAR
from trace import Tracer, RELOC, rom_off, resolve, norm

HERE = os.path.dirname(os.path.abspath(__file__))
DUMPS = os.path.join(HERE, '..', '..', 'REF1080-SNES-Pro-Action-Replay-Mk3')
ROMS = {'u': 'Pro Action Replay Mk3 BIOS (v1.0u).bin', 'g': 'Pro Action Replay Mk3 BIOS (v1.0g).bin'}
RAW = {'mvn', 'mvp', 'brk', 'cop', 'wdm'}
IMM = ('immm', 'immx', 'imm16')
IDENT = re.compile(r'[A-Za-z_][A-Za-z0-9_]*')


def hx(v, w):
    return f'${v:0{w}X}'


def slug(b, maxw=4):
    words = re.findall(r'[A-Z0-9]+', b.decode('latin-1').upper())
    return '_'.join(words[:maxw]).lower() or 'x'


# ============================================================== annotations
def load_annotations():
    """Merge tools/annot/*.py: LABELS, COMMENTS, EOL, OPERANDS, CONSTS."""
    A = {'LABELS': {}, 'COMMENTS': {}, 'EOL': {}, 'OPERANDS': {}, 'CONSTS': {}}
    files = sorted(glob.glob(os.path.join(HERE, 'annot', '*.py')))
    if '--annot' in sys.argv:          # restrict to the given files (+ shared structs.py)
        keep = {'structs'} | set(sys.argv[sys.argv.index('--annot') + 1].split(','))
        files = [p for p in files if os.path.basename(p)[:-3] in keep]
    for p in files:
        spec = importlib.util.spec_from_file_location('annot_' + os.path.basename(p)[:-3], p)
        m = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(m)
        if hasattr(m, 'OPERANDS_BANK1'):           # pointers to the bank 1 resources
            m.OPERANDS = {**getattr(m, 'OPERANDS', {}), **m.OPERANDS_BANK1}
        for k in A:
            for key, val in getattr(m, k, {}).items():
                if key in A[k] and A[k][key] != val:
                    print(f'  ! duplicate annotation {k} for {key!r} ({os.path.basename(p)})')
                A[k][key] = val
    return A


ANN = load_annotations()

# DP variables: offset -> (name, displacement)
DP = {}
for _off, (_n, _sz, _c) in names.DP_VARS.items():
    for _k in range(_sz):
        DP.setdefault(_off + _k, (_n, _k))
# Named RAM (excluding ROM and LZ95G72 registers)
RAMN = {a: n for a, (n, c) in names.RAM.items()
        if a not in PAR and not (rom_off(a) is not None and (a & 0xFFFF) >= 0x8000) and a >> 16 != 0x10}
# Named ROM data of bank 0 (same addresses in U and G)
ROMN = {a: n for a, (n, c) in names.RAM.items()
        if rom_off(a) is not None and (a & 0xFFFF) >= 0x8000 and a >> 16 == 0}
# 16-bit immediates symbolized automatically: only unambiguous SRAM addresses
# ($6000/$6A00 are also plain constants: left to the annotations)
IMMN = {a: n for a, n in RAMN.items() if 0x6000 <= a <= 0x7FFF and a not in (0x6000, 0x6A00)}


def sym_dp(v, blk):
    """Direct-page operand -> name (D = $6100 everywhere except the WRAM trampoline)."""
    if blk is not None and RELOC[blk][3] == 'launch_wram':
        return None
    if v in DP:
        n, k = DP[v]
        return n + (f'+{k}' if k else '')
    return None


def sym_abs(v, blk):
    if v in REGS:
        return REGS[v]
    if v in RAMN:
        return RAMN[v]
    if 0x6100 <= v <= 0x61FF and sym_dp(v - 0x6100, blk):
        return 'sram_dp+' + sym_dp(v - 0x6100, blk)
    return None


def sym_long(v):
    if v in PAR:
        return PAR[v]
    if v >> 16 in (0x00, 0x80) and (v & 0xFFFF) in REGS:
        return REGS[v & 0xFFFF] + ('' if v >> 16 == 0 else '|$800000')
    return RAMN.get(v)


# ============================================================== versions
class Version:
    def __init__(self, v):
        self.v = v
        self.rom = open(os.path.join(DUMPS, ROMS[v]), 'rb').read()
        self.t = Tracer(self.rom).run()
        self.K = self.t.KIND
        self.ins = sorted(self.t.SIZES)
        self.code_lab, self.data_lab = {}, {}
        self.comment, self.block, self.eol, self.opnd = {}, {}, {}, {}
        self.text = (rom_off(hints.MENU_END), rom_off(self.t.pclink))


SHARED = [(rom_off(src), rom_off(src) + ln) for src, (_, _, ln) in names.RELOC_SHARED.items()]


def u_offset(V, key):
    """Annotation key (run-time address, or ROM address for the $7E8000 blocks) -> U file offset."""
    o = rom_off(key) if key <= 0xFFFF and any(a <= (rom_off(key) or -1) < b for a, b in SHARED) else None
    if o is None:
        o, _ = resolve(key)
    return o if isinstance(o, int) and V.K[o] == 1 else None


def code_labels_u(V):
    t, K = V.t, V.K
    for tgt in t.XREF:
        for blk in [None] + list(range(len(RELOC))):
            o, b = resolve(tgt, blk)
            if isinstance(o, int) and K[o] == 1 and t.RUNTIME[o] == norm(tgt):
                rt = t.RUNTIME[o]
                tag = RELOC[b][3] + '_' if b is not None else ''
                pre = 'sub' if tgt in t.CALLS else 'L'
                V.code_lab.setdefault(o, f'{pre}_{tag}{rt:06X}' if rt > 0xFFFF else f'{pre}_{tag}{rt:04X}')
    for e in t.entries:
        blk = next((i for i, r in enumerate(RELOC) if len(e) > 3 and r[3] == e[3]), None)
        o, b = resolve(e[0], blk)
        if isinstance(o, int):
            tag = RELOC[b][3] + '_' if b is not None else ''
            V.code_lab.setdefault(o, f'entry_{tag}{e[0] & 0xFFFF:04X}')
    for o in list(V.code_lab):
        if t.RUNTIME[o] in hints.NAMES:
            V.code_lab[o] = hints.NAMES[t.RUNTIME[o]]
    for key, (nm, com) in names.ROUTINES.items():
        o = u_offset(V, key)
        if o is None:
            print(f'  ! routine name not placed: ${key:06X} {nm}')
            continue
        V.code_lab[o], V.comment[o] = nm, com
    for key, nm in ANN['LABELS'].items():
        o = u_offset(V, key)
        if o is None:
            print(f'  ! label not placed: ${key:06X} {nm}')
            continue
        V.code_lab[o] = nm
    for src, dst in (('COMMENTS', V.block), ('EOL', V.eol), ('OPERANDS', V.opnd)):
        for key, val in ANN[src].items():
            o = u_offset(V, key)
            if o is None:
                print(f'  ! annotation {src} not placed: ${key:06X}')
                continue
            dst[o] = val


class Namer:
    def __init__(self):
        self.used = set()

    def get(self, base):
        n, i = base, 2
        while n in self.used:
            n, i = f'{base}_{i}', i + 1
        self.used.add(n)
        return n


def data_labels(U, G):
    """Data pointers: pairing of the U/G operands."""
    namer = Namer()
    by_u = {}

    def name_for(ou, base):
        if ou not in by_u:
            by_u[ou] = namer.get(base)
        return by_u[ou]

    def classify(V, val, bank_hint=None):
        if bank_hint is not None:
            return rom_off((bank_hint << 16) | val)
        o = rom_off(val & 0xFFFF if val <= 0xFFFF else val)
        if o is None or o >= 0x8000 or V.K[o] in (1, 2):
            return None
        return o

    def base_name(ou, U):
        a = 0x8000 | (ou & 0x7FFF) | ((ou >> 15) << 16)
        if a in hints.NAMES:
            return hints.NAMES[a]
        if U.text[0] <= ou < U.text[1]:
            return 'txt_' + slug(U.rom[ou:U.rom.index(0, ou)])
        if rom_off(hints.MENU_START) <= ou < rom_off(hints.MENU_END):
            return f'mi_{a & 0xFFFF:04X}'
        return f'dat_{a:06X}' if a > 0xFFFF else f'dat_{a:04X}'

    refs = {}
    for ou, og in zip(U.ins, G.ins):
        n = U.t.SIZES[ou]
        mn, mode = OPS[U.rom[ou]]
        if n < 3 or mode.startswith('rel') or (mn in ('jsr', 'jmp', 'jsl', 'jml') and mode in ('abs', 'long')):
            continue
        vu = int.from_bytes(U.rom[ou + 1:ou + n], 'little')
        vg = int.from_bytes(G.rom[og + 1:og + n], 'little')
        bank = hints.PTR_BANK.get(U.t.RUNTIME[ou])
        tu, tg = classify(U, vu, bank), classify(G, vg, bank)
        in_text = tu is not None and rom_off(hints.MENU_START) <= tu < U.text[1]
        # string embedded in the code (hints.TEXT_DATA), pointed to by a 16-bit immediate
        in_block = (tu is not None and n == 3 and mode in ('immm', 'immx', 'imm16') and mn in ('lda', 'ldx', 'ldy', 'pea')
                    and any(rom_off(a) <= tu < rom_off(a) + ln and (tu == rom_off(a) or U.rom[tu - 1] == 0)
                            for a, ln in hints.TEXT_DATA))
        if in_block:
            nm = name_for(tu, 'txt_' + slug(U.rom[tu:U.rom.index(0, tu)]))
            U.data_lab[tu] = G.data_lab[tg] = nm
            refs[('u', ou)] = refs[('g', og)] = nm
            continue
        if tu is None or tg is None or not (vu != vg or in_text or bank is not None):
            if vu != vg:
                print(f'  ! differing operand not symbolized at ${U.t.RUNTIME[ou]:06X}')
            continue
        nm = name_for(tu, base_name(tu, U))
        U.data_lab[tu] = G.data_lab[tg] = nm
        refs[('u', ou)] = refs[('g', og)] = nm
    return refs, name_for, base_name


# ============================================================== menus
def parse_menu(rom, rec):
    o = rom_off(rec)
    rd = lambda i, n: int.from_bytes(rom[o + i:o + i + n], 'little')
    f = {'next': rd(0, 2), 'geom': list(rom[o + 2:o + 6]), 'type': rom[o + 6],
         'handler': rd(7, 3), 'pad': rom[o + 10], 't1': rd(11, 3), 'p1': rom[o + 14]}
    if f['type'] == 2:
        f['var'] = rd(15, 2)
        lst, i = [], 17
        while rd(i, 2):
            lst.append((rd(i, 3), rom[o + i + 3]))
            i += 4
        f['list'], size = lst, i + 2
    else:
        f['t2'], f['p2'], size = rd(15, 3), rom[o + 18], 19
    return f, size


def menu_lists(rom):
    out = []
    for start, end in [(hints.MENU_START, hints.MENU_END)] + hints.MENU_EXTRA:
        rec = start
        while rec < end:
            nx = int.from_bytes(rom[rom_off(rec):rom_off(rec) + 2], 'little')
            if nx == 0:
                out.append((rec, None))
                rec += 2
                continue
            f, size = parse_menu(rom, rec)
            assert rec + size == nx, f'menu ${rec:04X}: inconsistent size {size}'
            out.append((rec, f))
            rec = nx
    return out


MENU_TYPES = {0: 'MENU_BUTTON', 1: 'MENU_LIST', 2: 'MENU_OPTION', 3: 'MENU_KEYPAD'}


def menu_block(V, items, label_for, dlab_for):
    """Enregistrements de menus en macros MENU_ITEM / MENU_OPTION (include/macros.inc)."""
    L = []
    for rec, f in items:
        lab = V.data_lab.get(rom_off(rec))
        if lab:
            L.append(f'{lab}:')
        if f is None:
            L.append('\tMENU_END')
            continue
        nxt = dlab_for(f['next']) or hx(f['next'], 4)
        row, col, w, h = f['geom']
        handler = label_for(f['handler'], None) or hx(f['handler'], 6)
        t1 = dlab_for(f['t1']) or hx(f['t1'], 6)
        assert f['pad'] == 0 and f['p1'] == 0
        if f['type'] != 2:
            assert f['p2'] == 0
            t2 = dlab_for(f['t2']) or hx(f['t2'], 6)
            L.append(f'\tMENU_ITEM {nxt}, {row}, {col}, {w}, {h}, {MENU_TYPES[f["type"]]}, {handler}, {t1}, {t2}')
        else:
            var = sym_dp(f['var'] - 0x6100, None) if 0x6100 <= f['var'] < 0x6200 else None
            L.append(f'\tMENU_OPTION {nxt}, {row}, {col}, {w}, {h}, {handler}, {t1}, '
                     + (f'sram_dp+{var}' if var else hx(f['var'], 4)))
            for v, p in f['list']:
                assert p == 0
                L.append(f'\tMENU_CHOICE {dlab_for(v) or hx(v, 6)}')
            L.append('\tMENU_END')
    return L


# ============================================================== data
def text_lines(rom, a, b, labels):
    L, cur, o = [], [], a

    def flush():
        if cur:
            L.append('\t.byte ' + ','.join(cur))
            cur.clear()
    while o < b:
        if o in labels:
            flush()
            L.append(f'{labels[o]}:')
        c = rom[o]
        if 0x20 <= c < 0x7F and c != 0x22:
            s = o
            while o < b and 0x20 <= rom[o] < 0x7F and rom[o] != 0x22 and (o == s or o not in labels):
                o += 1
            cur.append('"' + rom[s:o].decode('ascii') + '"')
            continue
        cur.append(hx(c, 2))
        o += 1
        if c == 0:
            flush()
    flush()
    return L


def data_lines(rom, a, b, labels):
    """Bytes [a, b) as .byte; a long trailing run of identical bytes becomes .res."""
    end = b
    while end > a and rom[end - 1] == rom[b - 1] and (end - 1) not in labels:
        end -= 1
    if b - end < 32:
        end = b
    L, cur = [], []
    for o in range(a, end):
        if o in labels:
            if cur:
                L.append('\t.byte ' + ','.join(cur))
                cur = []
            L.append(f'{labels[o]}:')
        cur.append(hx(rom[o], 2))
        if len(cur) == 16:
            L.append('\t.byte ' + ','.join(cur))
            cur = []
    if cur:
        L.append('\t.byte ' + ','.join(cur))
    if end < b:
        L.append(f'\t.res ${b - end:X}, ${rom[b - 1]:02X}\t; padding')
    return L


VECTORS = {0x7FE4: 'COP', 0x7FE6: 'BRK', 0x7FE8: 'ABORT', 0x7FEA: 'NMI', 0x7FEE: 'IRQ',
           0x7FF4: 'COP (emulation)', 0x7FF8: 'ABORT (emulation)', 0x7FFA: 'NMI (emulation)',
           0x7FFC: 'RESET', 0x7FFE: 'IRQ/BRK (emulation)'}


def header_lines(V, rom):
    L = ['; ROM date and title (no standard SNES header: no checksum)']
    L += text_lines(rom, 0x7FB0, 0x7FD0, {})
    L += data_lines(rom, 0x7FD0, 0x7FE4, {})
    L.append('; interrupt vectors')
    for o in range(0x7FE4, 0x8000, 2):
        v = rom[o] | rom[o + 1] << 8
        lab = V.code_lab.get(rom_off(v)) if v != 0xFFFF else None
        L.append(f'\t.addr {lab or hx(v, 4)}' + (f'\t; {VECTORS[o]}' if o in VECTORS else ''))
    return L


def cheats_lines(V, rom):
    """Bank 2: game/cheat database, description masks and words; bank 3."""
    inv = {n: o for o, n in V.data_lab.items()}
    om, ow = inv['cheat_desc_masks'], inv['cheat_desc_words']
    masks = rom[om:ow].split(b'\x00')
    end = 0x18000
    while rom[end - 1] == rom[0x17FFF]:
        end -= 1
    words = rom[ow:end].split(b'\x00')

    def desc(i):
        if i >= len(masks):
            return '?'
        return ''.join(words[c - 128].decode('latin-1') + ' ' if c >= 128 else chr(c)
                       for c in masks[i]).strip()

    L = ['.segment "BANK2"', '',
         '; ---- game database: [length:2][name\\0][count][codes x 6 bytes: bank,high,low,value,desc(16-bit BE)]',
         'cheat_db:']
    o, k = 0x10000, 0
    while True:
        ln = rom[o] | rom[o + 1] << 8
        if ln == 0:
            break
        e_ = rom.index(0, o + 2)
        name = rom[o + 2:e_].decode('latin-1')
        cnt = rom[e_ + 1]
        ncode = (o + ln - e_ - 2) // 6
        L.append('')
        L.append(f'db_game_{k:03d}:')
        L.append(f'\tGAME db_game_{k + 1:03d}, "{name}", {cnt}' +
                 ('' if cnt == ncode else f'\t; ! {ncode} codes present (original count kept)'))
        for i in range(ncode):
            c = rom[e_ + 2 + 6 * i:e_ + 8 + 6 * i]
            d = c[4] << 8 | c[5]
            L.append(f'\tCHEAT ${c[0]:02X}{c[1]:02X}{c[2]:02X}, ${c[3]:02X}, {d}\t; {desc(d)}')
        o += ln
        k += 1
    L += ['', f'db_game_{k:03d}:\t; end of the database', '\t.word $0000',
          "; length-less \"ZOOL\" record after the end marker: reached when the",
          "; index = number of games (the db_get_* routines do not bound the index)"]
    L += data_lines(rom, o + 2, om, {})
    L += ['', '; ---- description masks (index 0..): byte >= $80 = word number (byte - 128) followed by a space',
          'cheat_desc_masks:']
    p = om
    for i, m in enumerate(masks[:-1]):
        L += [x for x in text_lines(rom, p, p + len(m) + 1, {}) if x.strip()]
        L[-1] += f'\t; [{i}] {desc(i)}'
        p += len(m) + 1
    L += ['', '; ---- word dictionary (index 128..)', 'cheat_desc_words:']
    p = ow
    for i, wd in enumerate(words[:-1]):
        L += text_lines(rom, p, p + len(wd) + 1, {})
        L[-1] += f'\t; [{128 + i}]'
        p += len(wd) + 1
    L += data_lines(rom, p, 0x18000, {})
    L += ['', '.segment "BANK3"\t; bank 3 unused'] + data_lines(rom, 0x18000, 0x20000, {})
    return L


# ============================================================== operands
def operand(V, o, refs, label_for):
    t, rom = V.t, V.rom
    if o in V.opnd:
        return V.opnd[o]
    n = t.SIZES[o]
    mn, mode = OPS[rom[o]]
    arg = int.from_bytes(rom[o + 1:o + n], 'little')
    pc, blk = t.RUNTIME[o], V.blk_of.get(o)
    sym = refs.get((V.v, o))
    if mode == 'imp':
        return ''
    if mode == 'acc':
        return 'a'
    if mode in IMM or mode == 'imm8':
        if sym:
            return f'#.loword({sym})' if sym.startswith('cheat_') else '#' + sym
        if n == 3 and mode != 'imm8' and arg in IMMN and mn in ('lda', 'ldx', 'ldy', 'pea', 'cmp', 'cpx', 'cpy', 'adc'):
            return '#' + IMMN[arg]
        return '#' + hx(arg, 2 * (n - 1))
    if mode in ('rel8', 'rel16'):
        rel = arg - ((0x100 if arg & 0x80 else 0) if mode == 'rel8' else (0x10000 if arg & 0x8000 else 0))
        tgt = (pc & 0xFF0000) | ((pc + n + rel) & 0xFFFF)
        return label_for(tgt, blk) or hx(tgt & 0xFFFF, 4)
    if not sym and mode.startswith('dp'):
        sym = sym_dp(arg, blk)
    elif not sym and mode in ('abs', 'absx', 'absy', 'absi', 'absil', 'absix') and \
            not (mn in ('jsr', 'jmp') and mode == 'abs'):
        sym = sym_abs(arg, blk)
    elif not sym and mode in ('long', 'longx') and mn not in ('jsl', 'jml'):
        sym = sym_long(arg)
    v = sym or hx(arg, 2 * (n - 1))
    if mn in ('jsr', 'jmp') and mode == 'abs':
        lab = label_for((pc & 0xFF0000) | arg, blk)
        return lab if lab else 'a:' + v
    if mn in ('jsl', 'jml') and mode == 'long':
        return 'f:' + (label_for(arg, blk) or v)
    return {'dp': 'z:' + v, 'abs': 'a:' + v, 'long': 'f:' + v,
            'dpx': f'z:{v},x', 'absx': f'a:{v},x', 'longx': f'f:{v},x',
            'dpy': f'z:{v},y', 'absy': f'a:{v},y',
            'dpi': f'({v})', 'absi': f'({v})', 'dpil': f'[{v}]', 'absil': f'[{v}]',
            'dpix': f'({v},x)', 'absix': f'({v},x)', 'dpiy': f'({v}),y', 'dpily': f'[{v}],y',
            'sr': f'{v},s', 'sriy': f'({v},s),y'}[mode]


# ============================================================== split
# (start label, unit, segment, description). Order = address order.
UNITS = [
    ('reset', 'src/bios/boot.s', 'BOOT', 'reset, initialization, main menu'),
    ('mh_main_menu', 'src/bios/ui_menus.s', 'UI_MENUS', 'menus: options, game list, built-in cheats'),
    ('mh_cheat_editor', 'src/bios/ui_editor.s', 'UI_EDITOR', 'code editor (hex keypad, list)'),
    ('mh_expert_menu', 'src/bios/ui_trainer.s', 'UI_TRAINER', 'region, slow motion, trainer results, code list'),
    ('bios_nmi', 'src/bios/launch.s', 'LAUNCH', 'BIOS NMI, game launch setup, comparators'),
    ('quick_test_boot', 'src/bios/test_screen.s', 'TEST_SCREEN', 'factory test screen ("RAPID HANDS TREV")'),
    ('launch_auto_region', 'src/bios/game_start.s', 'GAME_START', 'game launch and WRAM trampoline at $1000'),
    ('cheat_list_store', 'src/bios/cheat_list.s', 'CHEAT_LIST', 'SRAM cheat list, cheat database access'),
    ('menu_run', 'src/bios/menu_engine.s', 'MENU_ENGINE', 'menu engine (mouse/joypad, items, drawing)'),
    ('count_cheat_groups', 'src/bios/cheat_engine.s', 'CHEAT_ENGINE', 'WRAM cheat stubs, trainer, game header'),
    ('mh_gg_convert', 'src/bios/game_genie.s', 'GAME_GENIE', 'Game Genie -> PAR conversion'),
    ('dead_hdma_gradient', 'src/bios/misc.s', 'MISC', 'programming screen, BRK, PC transfer, keyboard'),
    ('nmi_entry', 'src/bios/par_nmi.s', 'PAR_NMI', 'NMI engine copied to SRAM $7000 (cheats, trainer, slow motion, LEDs)'),
    ('show_datel_logo', 'src/bios/video.s', 'VIDEO', 'logos, text, PPU, joypad, mouse'),
    ('#menus', 'src/data/menus.s', 'MENUS', 'menu structures'),
    ('#texts', 'assets/text/{v}/texts.s', 'TEXTS', 'user interface texts'),
    ('dead_pclink_read_ctrl', 'src/bios/pclink.s', 'PCLINK', 'PC link (Datel development tool)'),
    ('#header', 'src/data/header.s', 'HEADER', 'date, title and vectors ($00:FFB0)'),
    ('#gfx', 'assets/gfx/gfx.s', 'BANK1', 'graphics (bank 1)'),
    ('#cheats', 'assets/cheats/{v}/cheats.s', 'BANK2', 'built-in cheat database (banks 2-3)'),
]
LANG_UNITS = {'#texts', '#cheats'}


def generate(V, refs, menus_by_rec):
    """-> {unit key: lines} for one version."""
    t, rom, K = V.t, V.rom, V.K
    labels_all = {**V.data_lab, **V.code_lab}

    def label_for(addr, blk):
        o, b = resolve(norm(addr), blk)
        if isinstance(o, int) and o in V.code_lab and t.RUNTIME.get(o) == norm(addr):
            return V.code_lab[o]
        return None

    def dlab_for(addr):
        o = rom_off(addr) if addr >= 0x8000 else None
        return V.data_lab.get(o) if o is not None else None

    V.blk_of = {}
    for i, (rt, src, ln, name) in enumerate(RELOC):
        s = rom_off(src)
        for o in range(s, s + ln):
            if K[o] == 1 and rt <= t.RUNTIME[o] < rt + ln:
                V.blk_of[o] = i
    reloc_start = {rom_off(src): i for i, (rt, src, ln, name) in enumerate(RELOC)}
    reloc_end = collections.defaultdict(list)
    for i, (rt, src, ln, name) in enumerate(RELOC):
        reloc_end[rom_off(src) + ln].append(i)
    textblocks = {rom_off(a): rom_off(a) + n for a, n in hints.TEXT_DATA}
    extra_menus = {rom_off(a): b for a, b in hints.MENU_EXTRA}
    inv = {n: o for o, n in V.code_lab.items()}
    starts = {inv[lab]: key for key, (lab, *_r) in enumerate(UNITS) if not lab.startswith('#')}
    starts[rom_off(hints.MENU_START)] = '#menus'
    starts[V.text[0]] = '#texts'
    fill0 = 0x7FB0
    while rom[fill0 - 1] == 0xFF:
        fill0 -= 1

    units = {}
    L = None
    reg = {'a': None, 'i': None}
    cur_blk, data, o = None, [], 0

    def w(s):
        L.append(s)

    def flush():
        while data:
            chunk = data[:16]
            del data[:16]
            w('\t.byte ' + ','.join(hx(b, 2) for b in chunk))

    def set_size(kind, bits):
        if reg[kind] != bits:
            reg[kind] = bits
            w(f'\t.{kind}{bits}')

    while o < fill0:
        if o in reloc_end and cur_blk in reloc_end[o]:
            flush()
            w('.reloc')
            cur_blk = None
        if o in starts:
            flush()
            key = starts[o]
            L = units[key if isinstance(key, str) else UNITS[key][0]] = []
            reg = {'a': None, 'i': None}
            if key == '#menus':
                items = [(a, f) for a, f in menus_by_rec[V.v] if rom_off(hints.MENU_START) <= rom_off(a) < rom_off(hints.MENU_END)]
                L.extend(menu_block(V, items, label_for, dlab_for))
                o = rom_off(hints.MENU_END)
                continue
            if key == '#texts':
                L.extend(text_lines(rom, V.text[0], V.text[1], V.data_lab))
                o = V.text[1]
                continue
        if o in reloc_start and cur_blk is None:
            i = reloc_start[o]
            flush()
            rt, src, ln, name = RELOC[i]
            w('')
            w(f'; ==== relocated block "{name}": copied from ${src:04X} (${ln:X} bytes), executed at ${rt:06X}')
            w(f'{name}_src:\t; ROM address of the block (copy source)')
            w(f'.org ${rt:06X}')
            cur_blk = i
        if o in extra_menus:
            flush()
            end = rom_off(extra_menus[o])
            items = [(a, f) for a, f in menus_by_rec[V.v] if o <= rom_off(a) < end]
            w('; menu embedded in the code')
            L.extend(menu_block(V, items, label_for, dlab_for))
            o = end
            continue
        if o in labels_all:
            flush()
            lab = labels_all[o]
            if o in V.comment:
                pc = t.RUNTIME[o]
                w('')
                w('; ' + '-' * 77)
                w(f'; {lab} (${pc:04X}) — {V.comment[o]}')
                w('; ' + '-' * 77)
                w(f'{lab}:')
            elif o in V.code_lab:
                w(f'{lab}:\t; ${t.RUNTIME[o]:04X}')
            else:
                w(f'{lab}:')
        if K[o] == 1:
            flush()
            n = t.SIZES[o]
            mn, mode = OPS[rom[o]]
            st = t.STATES[o]
            if len(st) == 1:                      # register size known: declare it
                (m8, x8), = st
                set_size('a', 8 if m8 else 16)
                set_size('i', 8 if x8 else 16)
            if mode == 'immm':
                set_size('a', 8 * (n - 1))
            if mode == 'immx':
                set_size('i', 8 * (n - 1))
            if o in V.block:
                for c in V.block[o].split('\n'):
                    w('\t; ' + c)
            if mn in RAW:
                line = '\t.byte ' + ','.join(hx(b, 2) for b in rom[o:o + n]) + f'\t; {mn}'
            else:
                line = f'\t{mn} {operand(V, o, refs, label_for)}'.rstrip()
            if o in V.eol:
                line += '\t; ' + V.eol[o]
            w(line)
            o += n
        elif o in textblocks:
            flush()
            end = textblocks[o]
            L.extend(text_lines(rom, o, end, {k: v for k, v in V.data_lab.items() if k != o}))
            o = end
        else:
            data.append(rom[o])
            o += 1
    flush()
    units['#header'] = header_lines(V, rom)
    units['#gfx'] = gfx_lines(V, rom)
    units['#cheats'] = cheats_lines(V, rom)
    return units


def gfx_lines(V, rom):
    """Bank 1: graphics resources extracted to binary files (assets_spec.py)."""
    try:
        import assets_tool
        import assets_spec
    except ImportError:
        return data_lines(rom, 0x8000, 0x10000, V.data_lab)
    L = []
    for addr, ln, fn, fmt, params, com in assets_spec.ASSETS:
        o = rom_off(addr)
        L.append('')
        L.append(f'; ---- {fn}: ${addr:06X}, {ln} bytes, format {fmt}')
        L += ['; ' + x for x in textwrap.wrap(com, 90)]
        if fmt == 'fill':
            L.append(f'\t.res {ln}, ${params["value"]:02X}')
            continue
        L.append(f'{fn}:')
        L.append(f'\t.incbin "{fn}.{assets_tool.EXT[fmt]}"')
    return L




# ============================================================== fusion U/G
def strip_addr(s):
    return re.sub(r'\t; \$[0-9A-F]{4,6}$', '', s)


def merge(lu, lg):
    su, sg = [strip_addr(x) for x in lu], [strip_addr(x) for x in lg]
    out = []
    for op, i1, i2, j1, j2 in difflib.SequenceMatcher(None, su, sg, autojunk=False).get_opcodes():
        if op == 'equal':
            out.extend(lu[i1:i2])
        else:
            out.append('.ifdef LANG_G')
            out.extend(lg[j1:j2])
            out.append('.else')
            out.extend(lu[i1:i2])
            out.append('.endif')
    return out


# ============================================================== fichiers
def defined(lines):
    return {m.group(1) for l in lines for m in [re.match(r'^([A-Za-z_][A-Za-z0-9_]*):', l)] if m}


def referenced(lines, universe):
    refs = set()
    for l in lines:
        if not l.startswith('\t') or l.lstrip().startswith(';'):
            continue
        code = re.sub(r'"[^"]*"', '', l.split(';', 1)[0])
        refs |= {x for x in IDENT.findall(code) if x in universe}
    return refs


def unit_file(path, desc, segment, body, imports, exports, lang=False):
    head = [f'; {os.path.basename(path)} — {desc}',
            '; Generated by tools/emit.py from the ROM dumps: edit the annotations',
            '; (tools/names.py, tools/annot/*.py) and regenerate, rather than this file.',
            '', '.include "common.inc"', '']
    if imports:
        head += _wrap('.import', sorted(imports))
    if exports:
        head += _wrap('.export', sorted(exports))
    if segment and not body[0].startswith('.segment'):
        head += ['', f'.segment "{segment}"']
    return head + [''] + body


def _wrap(kw, names_):
    out, cur = [], []
    for n in names_:
        cur.append(n)
        if len(cur) == 6:
            out.append(f'{kw} ' + ', '.join(cur))
            cur = []
    if cur:
        out.append(f'{kw} ' + ', '.join(cur))
    return out


def write(path, lines):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    open(path, 'w', encoding='utf-8', newline='\n').write('\n'.join(lines).rstrip('\n') + '\n')


def includes(out):
    inc = os.path.join(out, 'src', 'include')
    write(os.path.join(inc, 'snes_regs.inc'),
          ["; SNES I/O registers (A bus)"] + [f'{n} = ${a:04X}' for a, n in sorted(REGS.items())])
    write(os.path.join(inc, 'par_regs.inc'),
          ['; LZ95G72 registers (write-only) - see hdl/lz95g72.vhd',
           '; PAR_CTRL_A: bit4 = game ROM visible; bits 7:6 = forced video (01 NTSC, 10 PAL)',
           '; PAR_CTRL_B: 1 = switch to game mode; PAR_CTRL_C: bit0 = 1 SRAM write-protected (hypothesis)']
          + [f'{n} = ${a:06X}' for a, n in sorted(PAR.items())])
    var = ['; BIOS direct-page variables (D = $6100, in the cartridge SRAM)']
    for off, (n, sz, c) in sorted(names.DP_VARS.items()):
        var.append(f'{n} = ${off:02X}' + (f'\t; [{sz}] ' if sz > 1 else '\t; ') + c)
    var += ['', '; Named RAM (cartridge SRAM / WRAM)']
    for a, n in sorted(RAMN.items()):
        var.append((f'{n} = ${a:06X}' if a > 0xFFFF else f'{n} = ${a:04X}') + '\t; ' + names.RAM[a][1])
    write(os.path.join(inc, 'bios_vars.inc'), var)
    consts = ['; Constants: sizes and fields of the BIOS data structures']
    for n, (v, c) in sorted(ANN['CONSTS'].items(), key=lambda kv: kv[0]):
        consts.append(f'{n} = {v if isinstance(v, str) else hx(v, 2 if v < 256 else 4)}\t; {c}')
    write(os.path.join(inc, 'consts.inc'), consts)
    write(os.path.join(inc, 'macros.inc'), MACROS.splitlines())
    write(os.path.join(inc, 'common.inc'), COMMON.splitlines())


COMMON = """; Included by every compilation unit.
.p816
.smart -

.include "snes_regs.inc"
.include "par_regs.inc"
.include "bios_vars.inc"
.include "consts.inc"
.include "macros.inc"
"""

MACROS = """; BIOS data macros

; ---- cheat database (bank 2)
; Game: [length:2][name\\0][code count]; the length runs up to the next game's label.
.macro GAME next, name, count
	.local start
start:
	.word next - start
	.asciiz name
	.byte count
.endmacro

; Code: 24-bit address, value, description number (16-bit big-endian)
.macro CHEAT addr, val, desc
	.byte ^(addr), >(addr), <(addr), val, >(desc), <(desc)
.endmacro

; ---- menus (see menu_engine.s)
; [suivant:2][ligne][colonne][largeur][hauteur][type][handler:3][0][texte1:3][0]...
MENU_BUTTON = 0
MENU_LIST   = 1
MENU_OPTION = 2
MENU_KEYPAD = 3

; Item with 2 texts (button, list, keypad): help (bottom line) then label (inside the box)
.macro MENU_ITEM next, row, col, width, height, type, handler, help, label
	.word next
	.byte row, col, width, height, type
	.faraddr handler
	.byte 0
	.faraddr help
	.byte 0
	.faraddr label
	.byte 0
.endmacro

; Cycling option: help, DP variable + list of choice labels (MENU_CHOICE ...) ended by MENU_END
.macro MENU_OPTION next, row, col, width, height, handler, help, var
	.word next
	.byte row, col, width, height, MENU_OPTION
	.faraddr handler
	.byte 0
	.faraddr help
	.byte 0
	.word var
.endmacro

.macro MENU_CHOICE text
	.faraddr text
	.byte 0
.endmacro

; End of list (of items or of choices)
.macro MENU_END
	.word 0
.endmacro
"""


def linker_cfg(out):
    seg0 = [seg for lab, f, seg, d in UNITS if seg not in ('HEADER', 'BANK1', 'BANK2')]
    L = ['# ld65 — Pro Action Replay MK3 : EPROM AT27C010 (128 Ko), LoROM, banques $00-$03',
         '# Generated by tools/emit.py. Bank 0 segments are placed in the order below.',
         'MEMORY {',
         '    ROM0: start = $008000, size = $7FB0, fill = yes, fillval = $FF;',
         '    HDR:  start = $00FFB0, size = $0050, fill = yes, fillval = $FF;',
         '    ROM1: start = $018000, size = $8000, fill = yes, fillval = $FF;',
         '    ROM2: start = $028000, size = $8000, fill = yes, fillval = $FF;',
         '    ROM3: start = $038000, size = $8000, fill = yes, fillval = $FF;',
         '}', 'SEGMENTS {']
    L += [f'    {s + ":":14s} load = ROM0, type = ro;' for s in seg0]
    L += ['    HEADER:        load = HDR,  type = ro;',
          '    BANK1:         load = ROM1, type = ro;',
          '    BANK2:         load = ROM2, type = ro;',
          '    BANK3:         load = ROM3, type = ro;', '}']
    write(os.path.join(out, 'src', 'par_mk3.cfg'), L)


def main():
    if '--out' not in sys.argv:
        sys.exit('emit.py: --out DIR is required (src/ is maintained by hand since the freeze)')
    out = os.path.normpath(sys.argv[sys.argv.index('--out') + 1])
    if os.path.normpath(out) == os.path.normpath(os.path.join(HERE, '..')):
        sys.exit('emit.py: refusing to overwrite the hand-maintained tree')
    U, G = Version('u'), Version('g')
    code_labels_u(U)
    pair = dict(zip(U.ins, G.ins))
    for attr in ('code_lab', 'comment', 'block', 'eol', 'opnd'):
        setattr(G, attr, {pair[o]: x for o, x in getattr(U, attr).items() if o in pair})
    refs, name_for, base_name = data_labels(U, G)
    for a, nm in ROMN.items():
        o = rom_off(a)
        if o not in U.data_lab and all(V.K[o] in (0, 3) and not V.text[0] <= o < V.text[1] for V in (U, G)):
            U.data_lab[o] = G.data_lab[o] = nm
    menus = {'u': menu_lists(U.rom), 'g': menu_lists(G.rom)}
    assert [a for a, _ in menus['u']] == [a for a, _ in menus['g']], 'menus not aligned'
    heads = {c[0] for c in U.t.MENU_LISTS.values()}
    for (a, fu), (_, fg) in zip(menus['u'], menus['g']):
        o = rom_off(a)
        nm = name_for(o, f'menu_{a:04X}' if a in heads else (f'mi_{a:04X}' if fu else f'mi_end_{a:04X}'))
        U.data_lab[o] = G.data_lab[o] = nm
        if fu is None:
            continue
        pairs = [(fu['t1'], fg['t1']), (fu.get('t2', 0), fg.get('t2', 0))] + \
                [(x[0], y[0]) for x, y in zip(fu.get('list', []), fg.get('list', []))]
        for pu, pg in pairs:
            if pu and pg:
                ou, og = rom_off(pu), rom_off(pg)
                nm = name_for(ou, base_name(ou, U))
                U.data_lab[ou], G.data_lab[og] = nm, nm

    gu, gg = generate(U, refs, menus), generate(G, refs, menus)
    universe = set(U.code_lab.values()) | set(U.data_lab.values()) | set(G.data_lab.values()) \
        | defined(sum(gu.values(), [])) | defined(sum(gg.values(), []))
    # definitions per unit (language units define the same names in U and G)
    bodies, defs = {}, collections.defaultdict(set)
    for key, path, seg, desc in UNITS:
        if key in LANG_UNITS:
            bodies[key] = {'u': gu[key], 'g': gg[key]}
            defs[key] = defined(gu[key]) | defined(gg[key])
        else:
            bodies[key] = merge(gu[key], gg[key])
            defs[key] = defined(bodies[key])
    owner = {}
    for key in defs:
        for n in defs[key]:
            owner.setdefault(n, key)
    n_if = 0
    allrefs = {k: referenced(bodies[k] if k not in LANG_UNITS else bodies[k]['u'] + bodies[k]['g'], universe)
               for k in defs}
    for key, path, seg, desc in UNITS:
        others = set().union(*(allrefs[k] for k in defs if k != key))
        for v in ('ug' if key in LANG_UNITS else 'x'):
            body = bodies[key][v] if key in LANG_UNITS else bodies[key]
            imports = {r for r in referenced(body, universe) - defined(body) if r in owner}
            exports = defined(body) & others
            n_if += sum(1 for x in body if x == '.ifdef LANG_G')
            write(os.path.join(out, path.format(v=v)), unit_file(path, desc, seg, body, imports, exports))
    includes(out)
    linker_cfg(out)
    if 'assets_tool' in sys.modules:
        import assets_tool
        assets_tool.extract(U.rom, os.path.join(out, 'assets', 'gfx'))
    print(f'{len(UNITS)} units written to {out}, {n_if} .ifdef LANG_G blocks')


if __name__ == '__main__':
    main()
