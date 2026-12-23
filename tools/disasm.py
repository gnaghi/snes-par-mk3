"""One-off linear disassembly of a BIOS range (run-time address, relocated blocks included).

Usage: python disasm.py ADDR LEN [m] [x] [u|g]     (m/x = 1 for 8-bit; default 1 1 u)
"""
import sys, os
from op65816 import OPS, size
from trace import resolve, DEFAULT_ROM

v = sys.argv[5] if len(sys.argv) > 5 else 'u'
rom = open(DEFAULT_ROM.replace('v1.0u', f'v1.0{v}'), 'rb').read()
a, n = int(sys.argv[1], 16), int(sys.argv[2], 16)
m = sys.argv[3:4] != ['0']
x = sys.argv[4:5] != ['0']
end = a + n
while a < end:
    o, _ = resolve(a)
    if not isinstance(o, int):
        sys.exit(f'${a:06X}: out of ROM')
    op = rom[o]
    mn, mode = OPS[op]
    s = size(op, m, x)
    b = rom[o:o + s]
    arg = int.from_bytes(b[1:], 'little')
    if mn == 'rep':
        m, x = m and not arg & 0x20, x and not arg & 0x10
    if mn == 'sep':
        m, x = m or bool(arg & 0x20), x or bool(arg & 0x10)
    tgt = f'   ; ${(a + s + (arg - 256 if arg > 127 else arg)) & 0xFFFF:04X}' if mode == 'rel8' else ''
    print(f'{a:06X}  {b.hex(" "):12s} {mn} {mode} ${arg:0{2 * (s - 1)}X}{tgt}')
    a += s
