"""Produce an annotated copy of RWeick's REF1080 KiCad schematic.

    python tools/schematic_annotate.py

Input : ../REF1080-SNES-Pro-Action-Replay-Mk3/REF1080.kicad_sch (left untouched)
Output: schematic/REF1080_annotated.kicad_sch, plus PDF and SVG exports (kicad-cli)

Changes compared with the original drawing:
  * LZ95G72 symbol: pin 2 (Middle_Cart_Select) is an output, not an input (nothing
    else drives that net); pin 1 (Top_Cart_Select) is a sensed input with the R2
    pull-up, pulled low by a rear (donor) cartridge;
  * filled title block;
  * functional notes (blocks, switch, registers, memory map) next to the drawing.
The wiring itself is not modified.
"""
import os, re, uuid, shutil, subprocess

HERE = os.path.dirname(os.path.abspath(__file__))
WORK = os.path.normpath(os.path.join(HERE, '..'))
SRC = os.path.join(WORK, '..', 'REF1080-SNES-Pro-Action-Replay-Mk3', 'REF1080.kicad_sch')
OUT = os.path.join(WORK, 'schematic')
KICAD = os.environ.get('KICAD_CLI') or shutil.which('kicad-cli') or 'kicad-cli'

NOTES = [
    ((22, 247), [
        'BOARD FUNCTIONS (see hdl/README.md for the modelled behaviour)',
        'U5 LZ95G72 : asynchronous custom gate array (no clock, no /RESET, no /ROMSEL input).',
        '  - 7 address comparators (24-bit exact): substitutes a byte on game reads by',
        '    forcing /Read.Top high and driving D0-D7 (slots 5/6 hook the NMI vector).',
        '  - selects the BIOS EPROM (/OE) or the 32 KB SRAM (/CE) and blocks the game /RD.',
        '  - Q2/Q1 override D4 on reads of $213F (PPU2 50/60 Hz flag): region forcing.',
        '  - U1 74HCT4066 routes the console CIC to the game (J1) or to the donor (J2).',
        'U3/U4 : LED latch, clocked by LED_EN OR WE.Internal (write to $08:6000, D0/D1).',
        'C1/D1/D2/C2/R3 : clock-present detector (FF.Reset). R4/C5 : power-on reset (PwrGood).',
    ]),
    ((152, 247), [
        'MEMORY MAP (CPU side)',
        'EPROM AT27C010 : banks $00-$03:8000-FFFF (A15<-BA0, A16<-BA1), /CE = /CART.',
        'SRAM HY62256A  : $00/$02/$04/$06:6000-7FFF (A13<-BA1, A14<-BA2).',
        'LZ95G72 write-only registers:',
        '  $10:0000-001B slots 0-6 [DTA,LSB,MID,MSB]   $10:001C Control A',
        '  $10:003C Control B (game mode)   $20:6000 Control C   $08:6000 LEDs',
        'SWITCH SW1 : top = codes on (Switch.Codes.On low)',
        '             middle = off (pass-through)',
        '             bottom = BIOS / trainer menu on reset (Switch.Trainer low)',
    ]),
]

TITLE = ('Datel Pro Action Replay MK3 (SNES) - REF1080 / FAMI5.1',
         'annotated', 'Drawing: RWeick (GPLv3); annotations: this project',
         ['Board marking: DATEL FAMI5.1 REF1080 1/95',
          'U5 pins 1/2 corrected (Top_Cart_Select = sensed input, Middle_Cart_Select = output)',
          'Behavioural model of U5: hdl/lz95g72.vhd'])


def text_item(x, y, lines, size=1.27):
    body = '\\n'.join(l.replace('"', "'") for l in lines)
    return (f'\t(text "{body}"\n\t\t(exclude_from_sim no)\n\t\t(at {x} {y} 0)\n'
            f'\t\t(effects\n\t\t\t(font\n\t\t\t\t(size {size} {size})\n\t\t\t)\n\t\t\t(justify left top)\n\t\t)\n'
            f'\t\t(uuid "{uuid.uuid4()}")\n\t)\n')


def main():
    s = open(SRC, encoding='utf-8').read()
    # ---- LZ95G72 symbol: fix pin types inside its library definition only
    i = s.index('(symbol "!REF1080:LZ95G72"')
    j = s.index('\n\t\t(symbol "', i + 10) if '\n\t\t(symbol "' in s[i + 10:] else len(s)
    blk = s[i:j]
    blk, n1 = re.subn(r'\(pin output line(\s*\(at [^)]*\)\s*\(length [^)]*\)\s*\(name "Top_Cart_Select")',
                      r'(pin input line\1', blk)
    blk, n2 = re.subn(r'\(pin input line(\s*\(at [^)]*\)\s*\(length [^)]*\)\s*\(name "Middle_Cart_Select")',
                      r'(pin output line\1', blk)
    assert n1 == 1 and n2 == 1, (n1, n2)
    s = s[:i] + blk + s[j:]
    # ---- title block
    title, rev, company, comments = TITLE
    tb = (f'\t(title_block\n\t\t(title "{title}")\n\t\t(date "2026-10-02")\n\t\t(rev "{rev}")\n'
          f'\t\t(company "{company}")\n'
          + ''.join(f'\t\t(comment {k + 1} "{c}")\n' for k, c in enumerate(comments)) + '\t)\n')
    s = re.sub(r'\t\(title_block[\s\S]*?\n\t\)\n', '', s)
    s = s.replace('\t(paper "A3")\n', '\t(paper "A3")\n' + tb, 1)
    # ---- notes, inserted before the sheet instances
    notes = ''.join(text_item(x, y, lines) for (x, y), lines in NOTES)
    k = s.rindex('\t(sheet_instances')
    s = s[:k] + notes + s[k:]
    os.makedirs(OUT, exist_ok=True)
    dst = os.path.join(OUT, 'REF1080_annotated.kicad_sch')
    open(dst, 'w', encoding='utf-8', newline='\n').write(s)
    pro = os.path.join(WORK, '..', 'REF1080-SNES-Pro-Action-Replay-Mk3', 'REF1080.kicad_pro')
    shutil.copy(pro, os.path.join(OUT, 'REF1080_annotated.kicad_pro'))
    for kind, arg in (('pdf', os.path.join(OUT, 'REF1080_annotated.pdf')), ('svg', OUT)):
        r = subprocess.run([KICAD, 'sch', 'export', kind, '-o', arg, dst], capture_output=True, text=True)
        if r.returncode:
            raise SystemExit(r.stdout + r.stderr)
    print('written:', dst)


if __name__ == '__main__':
    main()
