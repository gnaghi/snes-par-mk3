"""Runs the real PAR MK3 BIOS on the emulator, with the test cartridge.

Scenario:
  1. power-on (switch in the middle) -> the BIOS boots up to the menu;
  2. the cheat list in SRAM is filled as the editor would do it:
     WRAM cheat, ROM patch, DEADC0DE;
  3. switch up, "START GAME" ($965B) is triggered;
  4. the game runs: check the chained NMI, the cheats, and the absence of bus conflicts;
  5. switch to middle then down + RESET -> back to the BIOS.

Usage: python run_bios.py [u|g]
"""
import os, sys
from snes import SNES

HERE = os.path.dirname(os.path.abspath(__file__))
WORK = os.path.normpath(os.path.join(HERE, '..', '..'))
v = sys.argv[1] if len(sys.argv) > 1 else 'u'
bios = open(os.path.join(WORK, 'build', f'par_mk3_{v}.sfc'), 'rb').read()   # ROM built from our source
cart = open(os.path.join(WORK, 'build', 'testcart.sfc'), 'rb').read()
labels = {l.split()[2][1:]: int(l.split()[1], 16) for l in open(os.path.join(WORK, 'build', 'testcart.lbl'))}

fails = []


def check(cond, msg):
    print(('ok    ' if cond else 'FAIL  ') + msg)
    if not cond:
        fails.append(msg)


s = SNES(bios, cart)
cpu = s.cpu

# ------------------------------------------------------------------ 1. boot
s.run(frames=400)
print(f'after 400 frames: PC=${cpu.pb:02X}:{cpu.pc:04X} instr={cpu.icount}  conflicts={len(s.conflicts)}')
check(0x8000 <= cpu.pc < 0xD500 and cpu.pb == 0, 'the BIOS is running (PC in bank 0)')
check(s.board.sram[0x0A00:0x0A0D] == b'PAR TEST CART', "game header copied to SRAM $6A00 (Control A bit 4)")
check(s.board.sram[0x0180:0x0182] == cart[0x7FEA:0x7FEC], 'game NMI vector saved at $6180')

# ------------------------------------------------------------------ 2. cheat list
def entry(i, bank, hi, lo, val, group=1, desc=0):
    o = 0x0300 + 7 * i
    s.board.sram[o:o + 7] = bytes([bank, hi, lo, val, desc >> 8, desc & 0xFF, group])

patch = labels['patch_site'] + 1
hook = labels['hook_site']
entry(0, 0x7E, 0x00, 0x30, 0x55)                           # WRAM cheat
entry(1, 0x00, patch >> 8, patch & 0xFF, 0x99)             # ROM patch (slot 0)
entry(2, 0xDE, 0xAD, 0xC0, 0xDE)                           # DEADC0DE
entry(3, 0x00, hook >> 8, hook & 0xFF, 0x05)               # hook, 5 words
body = bytes([0x08, 0xE2, 0x20, 0xA9, 0x77, 0x8F, 0x32, 0x00, 0x7E, 0x28,   # php sep lda sta plp
              0xA5, 0x14, 0x1A, 0xEA,                                         # overwritten instructions
              0x5C, (hook + 4) & 0xFF, (hook + 4) >> 8, 0x00,                 # jml back
              0xEA, 0xEA])
for k in range(5):
    entry(4 + k, *body[4 * k:4 * k + 4])

# ------------------------------------------------------------------ trace for the VHDL
# From here on, every access is recorded together with the expected board response;
# hdl/tb_trace.vhd replays the trace on the VHDL model (SRAM initialized from the snapshot).
TRACE = os.path.join(WORK, 'build', f'bus_trace_{v}.txt')
b = s.board
assert b.cb == 0 and b.ctrl_a == 0 and b.ctrl_c == 0 and all(sl == [0, 0] for sl in b.slots), \
    'board register state differs from power-on state'
open(os.path.join(WORK, 'build', f'sram_{v}.bin'), 'wb').write(bytes(b.sram))
trace = []


def watch(addr, val, kind, exp, cart_ok):
    if kind == 'w':
        trace.append(f'W {addr:06X} {val:02X} {b.switch}')
    else:
        trace.append(f'R {addr:06X} {"--" if exp is None else f"{exp:02X}"} {0 if cart_ok else 1} {b.switch}')


s.watch = watch

# ------------------------------------------------------------------ 3. launch
s.board.switch = 0                     # up position: codes active
cpu.e = 0
cpu.setp(0x20)                         # m8, x16 like the menu engine
cpu.d, cpu.db, cpu.pb, cpu.pc = 0x6100, 0, 0, 0x965B
s.run(frames=20, until=lambda m: 'control_b' in m.board.log)
check('control_b' in s.board.log, 'Control B written: switch to game mode')
check(s.board.slots[5] == [0x00FFEA, 0x00] and s.board.slots[6] == [0x00FFEB, 0x70], 'slots 5/6 = NMI vector -> $7000')
check(s.board.slots[0] == [patch, 0x99], 'slot 0 = ROM patch')
check([sl[0] for sl in s.board.slots[1:5]] == [hook, hook + 1, hook + 2, hook + 3]
      and bytes(sl[1] for sl in s.board.slots[1:5]) == bytes([0x5C, 0x80, 0x6A, 0x00]), 'slots 1-4 = JML $006A80 (DEADC0DE)')
check(s.board.ctrl_a >> 6 == 1, 'Control A = NTSC (NTSC console)')

# ------------------------------------------------------------------ 4. game
s.run(frames=60)
w = s.wram
nmi_count = w[0x20] | w[0x21] << 8
main_count = w[0x10] | w[0x11] << 8
print(f'game: loop={main_count} game NMI={nmi_count} PC=${cpu.pb:02X}:{cpu.pc:04X} conflicts={len(s.conflicts)}')
check(cpu.pb == 0 and cpu.pc < 0x8040 + 0x40 or cpu.waiting, 'the CPU is running the game')
check(nmi_count >= 50, 'game NMI called every frame (chained via jmp ($6180))')
check(w[0x30] == 0x55, 'WRAM cheat 7E0030:55 applied by the PAR NMI')
check(w[0x12] == 0x99, 'ROM patch: the game reads $99 instead of $11')
check(w[0x32] == 0x77, 'DEADC0DE executed (writes $77 to 7E0032)')
check(w[0x14] >= 50, 'overwritten instructions replayed (hook counter)')
check(not s.conflicts, 'no bus conflict')
for c in s.conflicts[:5]:
    print('   conflict', c)

# ------------------------------------------------------------------ 5. middle position, then down + RESET
s.board.switch = 1
w[0x30] = 0
s.run(frames=10)
check(w[0x30] == 0 and w[0x12] == 0x11, 'middle position: cheats inactive')
n0 = w[0x20]
s.run(frames=5)
check(w[0x20] != n0, 'middle position: the game keeps running')
s.board.switch = 2
cpu.reset()
s.run(frames=3)
s.watch = None
open(TRACE, 'w').write('\n'.join(trace) + '\n')
print(f'trace: {len(trace)} accesses -> {TRACE}')
s.run(frames=197)
check('BIOS return' in s.board.log and 0x8000 <= cpu.pc < 0xD500, 'down position + RESET: back to the BIOS')
check(s.board.sram[0x0194:0x0196] == b'\xcd\xab', 'warm boot (magic word $ABCD preserved)')

print('\nRESULT:', 'SUCCESS' if not fails else f'{len(fails)} FAILURE(S)')
sys.exit(1 if fails else 0)
