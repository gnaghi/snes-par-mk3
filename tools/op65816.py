"""65C816 opcode table: mnemonic + addressing mode.

Modes (total instruction size):
  imp 1, acc 1, imm8 2, immm 2/3 (depends on M), immx 2/3 (depends on X), imm16 3,
  dp 2, dpx 2, dpy 2, dpi 2, dpil 2, dpix 2, dpiy 2, dpily 2, sr 2, sriy 2,
  abs 3, absx 3, absy 3, absi 3, absil 3, absix 3,
  long 4, longx 4, rel8 2, rel16 3, bm 3
"""

_T = """
00 brk imm8   01 ora dpix   02 cop imm8   03 ora sr     04 tsb dp     05 ora dp     06 asl dp     07 ora dpil
08 php imp    09 ora immm   0A asl acc    0B phd imp    0C tsb abs    0D ora abs    0E asl abs    0F ora long
10 bpl rel8   11 ora dpiy   12 ora dpi    13 ora sriy   14 trb dp     15 ora dpx    16 asl dpx    17 ora dpily
18 clc imp    19 ora absy   1A inc acc    1B tcs imp    1C trb abs    1D ora absx   1E asl absx   1F ora longx
20 jsr abs    21 and dpix   22 jsl long   23 and sr     24 bit dp     25 and dp     26 rol dp     27 and dpil
28 plp imp    29 and immm   2A rol acc    2B pld imp    2C bit abs    2D and abs    2E rol abs    2F and long
30 bmi rel8   31 and dpiy   32 and dpi    33 and sriy   34 bit dpx    35 and dpx    36 rol dpx    37 and dpily
38 sec imp    39 and absy   3A dec acc    3B tsc imp    3C bit absx   3D and absx   3E rol absx   3F and longx
40 rti imp    41 eor dpix   42 wdm imm8   43 eor sr     44 mvp bm     45 eor dp     46 lsr dp     47 eor dpil
48 pha imp    49 eor immm   4A lsr acc    4B phk imp    4C jmp abs    4D eor abs    4E lsr abs    4F eor long
50 bvc rel8   51 eor dpiy   52 eor dpi    53 eor sriy   54 mvn bm     55 eor dpx    56 lsr dpx    57 eor dpily
58 cli imp    59 eor absy   5A phy imp    5B tcd imp    5C jml long   5D eor absx   5E lsr absx   5F eor longx
60 rts imp    61 adc dpix   62 per rel16  63 adc sr     64 stz dp     65 adc dp     66 ror dp     67 adc dpil
68 pla imp    69 adc immm   6A ror acc    6B rtl imp    6C jmp absi   6D adc abs    6E ror abs    6F adc long
70 bvs rel8   71 adc dpiy   72 adc dpi    73 adc sriy   74 stz dpx    75 adc dpx    76 ror dpx    77 adc dpily
78 sei imp    79 adc absy   7A ply imp    7B tdc imp    7C jmp absix  7D adc absx   7E ror absx   7F adc longx
80 bra rel8   81 sta dpix   82 brl rel16  83 sta sr     84 sty dp     85 sta dp     86 stx dp     87 sta dpil
88 dey imp    89 bit immm   8A txa imp    8B phb imp    8C sty abs    8D sta abs    8E stx abs    8F sta long
90 bcc rel8   91 sta dpiy   92 sta dpi    93 sta sriy   94 sty dpx    95 sta dpx    96 stx dpy    97 sta dpily
98 tya imp    99 sta absy   9A txs imp    9B txy imp    9C stz abs    9D sta absx   9E stz absx   9F sta longx
A0 ldy immx   A1 lda dpix   A2 ldx immx   A3 lda sr     A4 ldy dp     A5 lda dp     A6 ldx dp     A7 lda dpil
A8 tay imp    A9 lda immm   AA tax imp    AB plb imp    AC ldy abs    AD lda abs    AE ldx abs    AF lda long
B0 bcs rel8   B1 lda dpiy   B2 lda dpi    B3 lda sriy   B4 ldy dpx    B5 lda dpx    B6 ldx dpy    B7 lda dpily
B8 clv imp    B9 lda absy   BA tsx imp    BB tyx imp    BC ldy absx   BD lda absx   BE ldx absy   BF lda longx
C0 cpy immx   C1 cmp dpix   C2 rep imm8   C3 cmp sr     C4 cpy dp     C5 cmp dp     C6 dec dp     C7 cmp dpil
C8 iny imp    C9 cmp immm   CA dex imp    CB wai imp    CC cpy abs    CD cmp abs    CE dec abs    CF cmp long
D0 bne rel8   D1 cmp dpiy   D2 cmp dpi    D3 cmp sriy   D4 pei dpi    D5 cmp dpx    D6 dec dpx    D7 cmp dpily
D8 cld imp    D9 cmp absy   DA phx imp    DB stp imp    DC jml absil  DD cmp absx   DE dec absx   DF cmp longx
E0 cpx immx   E1 sbc dpix   E2 sep imm8   E3 sbc sr     E4 cpx dp     E5 sbc dp     E6 inc dp     E7 sbc dpil
E8 inx imp    E9 sbc immm   EA nop imp    EB xba imp    EC cpx abs    ED sbc abs    EE inc abs    EF sbc long
F0 beq rel8   F1 sbc dpiy   F2 sbc dpi    F3 sbc sriy   F4 pea imm16  F5 sbc dpx    F6 inc dpx    F7 sbc dpil
F8 sed imp    F9 sbc absy   FA plx imp    FB xce imp    FC jsr absix  FD sbc absx   FE inc absx   FF sbc longx
"""

OPS = {}
_tok = _T.split()
for _i in range(0, len(_tok), 3):
    OPS[int(_tok[_i], 16)] = (_tok[_i + 1], _tok[_i + 2])
assert len(OPS) == 256

SIZE = {'imp': 1, 'acc': 1, 'imm8': 2, 'imm16': 3, 'dp': 2, 'dpx': 2, 'dpy': 2, 'dpi': 2,
        'dpil': 2, 'dpix': 2, 'dpiy': 2, 'dpily': 2, 'sr': 2, 'sriy': 2, 'abs': 3, 'absx': 3,
        'absy': 3, 'absi': 3, 'absil': 3, 'absix': 3, 'long': 4, 'longx': 4, 'rel8': 2,
        'rel16': 3, 'bm': 3}


def size(op, m, x):
    """Instruction size; m/x = True for 8-bit registers."""
    mode = OPS[op][1]
    if mode == 'immm':
        return 2 if m else 3
    if mode == 'immx':
        return 2 if x else 3
    return SIZE[mode]


# Instructions that end a sequential flow
ENDS = {'rts', 'rtl', 'rti', 'jmp', 'jml', 'bra', 'brl', 'stp', 'brk', 'cop'}
BRANCHES = {'bpl', 'bmi', 'bvc', 'bvs', 'bcc', 'bcs', 'bne', 'beq', 'bra', 'brl'}
