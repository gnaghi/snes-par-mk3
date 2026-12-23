"""Check suspected BIOS behaviours by calling the real BIOS routines in the emulator.

Each check boots the BIOS to its main menu, prepares SRAM/DP state, calls a routine
(or enters a menu handler) and inspects the result:
  1. game list length: db_get_game_name answers for index = number of games
     (the length-less "ZOOL" record after the end marker) -> 212 (U) / 207 (G) entries;
  2. trainer_get_entry: indexes 509..699 read the EPROM ($00:8160+) instead of the
     trainer table page 2;
  3. mh_cheat_editor: when re-entering the editor on entry k, the code loaded is
     entry (k*7)/8 + k*7, not entry k;
  4. with no cartridge the BIOS stops on "NO CARTRIDGE FOUND" (open-bus header read).

Usage: python check_bios.py [u|g]     -> prints one line per check, then RESULT
"""
import os, sys
from snes import SNES

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..'))
import names  # noqa: E402

WORK = os.path.normpath(os.path.join(HERE, '..', '..'))
v = sys.argv[1] if len(sys.argv) > 1 else 'u'
ROM = os.path.join(WORK, 'build', f'par_mk3_{v}.sfc')        # the ROM built from our source
if not os.path.exists(ROM):
    sys.exit('build the ROM first: python build.py')
bios = open(ROM, 'rb').read()
cart = open(os.path.join(WORK, 'build', 'testcart.sfc'), 'rb').read()
ROUT = {n: a for a, (n, c) in names.ROUTINES.items()}
DPV = {n: off for off, (n, sz, c) in names.DP_VARS.items()}
SENTINEL = 0x1F00                       # WRAM address holding STP: routines return here
fails = []


def check(cond, msg):
    print(('ok    ' if cond else 'FAIL  ') + msg)
    if not cond:
        fails.append(msg)


def boot():
    s = SNES(bios, cart)
    s.run(frames=400)
    return s


def dp_get(s, name, size=2):
    o = 0x100 + DPV[name]
    return int.from_bytes(s.board.sram[o:o + size], 'little')


def dp_set(s, name, value, size=2):
    o = 0x100 + DPV[name]
    s.board.sram[o:o + size] = value.to_bytes(size, 'little')


def call(s, routine, a=0, x=0, y=0, m8=False, x8=False, limit=2_000_000):
    """Run a BIOS subroutine (jsr convention) until it returns; -> CPU."""
    cpu = s.cpu
    s.wram[SENTINEL] = 0xDB                              # stp
    cpu.e, cpu.stopped, cpu.waiting = 0, False, False
    cpu.setp((0x20 if m8 else 0) | (0x10 if x8 else 0) | 0x04)
    cpu.a, cpu.x, cpu.y = a, x, y
    cpu.d, cpu.db, cpu.pb, cpu.s = 0x6100, 0, 0, 0x60FF
    cpu.push16(SENTINEL - 1)
    cpu.pc = ROUT[routine] & 0xFFFF
    s.nmitimen = 0                                      # no NMI during the call
    for _ in range(limit):
        cpu.step()
        if cpu.stopped:
            return cpu
    raise RuntimeError(f'{routine} did not return')


# ------------------------------------------------------------------ 1. game list length
s = boot()
rom = bios
n_games, o = 0, 0x10000
while rom[o] | rom[o + 1] << 8:
    o += rom[o] | rom[o + 1] << 8
    n_games += 1
shown = 0
while True:
    dp_set(s, 'db_game_index', shown)
    call(s, 'db_get_game_name')
    if dp_get(s, 'result', 1):
        break
    shown += 1
ptr = dp_get(s, 'code_buf', 3)
dp_set(s, 'db_game_index', n_games)
call(s, 'db_get_game_name')
p = dp_get(s, 'code_buf', 3)
name = bytes(rom[((p >> 16) & 3) * 0x8000 + (p & 0x7FFF) + i] for i in range(4))
print(f'      database: {n_games} games; the game list accepts {shown} indexes; '
      f'index {n_games} -> name {name!r}')
check(shown == n_games + 1 and name == b'ZOOL',
      f'game list shows {n_games + 1} entries, the last one being the stray "ZOOL" record')

# ------------------------------------------------------------------ 2. trainer_get_entry
s = boot()
for page, base in ((0, 0x7800), (1, 0x6000), (2, 0x6000), (3, 0x6000)):
    off = page * 0x2000 + (base - 0x6000)
    for k in range(0, 0x2000 - (base - 0x6000), 4):      # fill entries with recognisable bytes
        s.board.sram[off + k:off + k + 4] = bytes([0x7E, page, (k >> 2) & 0xFF, 0xA5])
results = {}
for idx in (0, 508, 509, 600, 699, 700):
    call(s, 'trainer_get_entry', a=idx)
    results[idx] = dp_get(s, 'code_buf', 4)
rom_bytes = int.from_bytes(rom[(0x7800 + 600 * 4) - 0x8000 + 0:(0x7800 + 600 * 4) - 0x8000 + 4], 'little')
print('      entries read: ' + ', '.join(f'{i}:{results[i]:08X}' for i in results))
check(results[600] == rom_bytes,
      'trainer_get_entry(600) returns EPROM bytes at $00:8160 instead of a table entry (bug confirmed)')
check(results[700] & 0xFFFF == 0x017E,
      'index 700 starts page 2 ($02:6000): indexes 509-699 are lost and later pages are shifted')

# ------------------------------------------------------------------ 3. mh_cheat_editor index
s = boot()
for k in range(100):                                     # entry k = 7E 00 kk 55
    s.board.sram[0x300 + 7 * k:0x300 + 7 * k + 7] = bytes([0x7E, 0x00, k, 0x55, 0, 1, 1])
loaded = {}
for k in (0, 1, 2, 5):
    dp_set(s, 'editor_entry_ofs', 7 * k)
    cpu = s.cpu
    cpu.e, cpu.stopped = 0, False
    cpu.setp(0x20)
    cpu.d, cpu.db, cpu.pb, cpu.s = 0x6100, 0, 0, 0x60FF
    cpu.pc = ROUT['mh_cheat_editor'] & 0xFFFF
    for _ in range(300_000):                             # the handler ends in the menu loop
        cpu.step()
    loaded[k] = s.board.sram[0x100 + DPV['edit_code'] + 2]
print('      entry edited -> entry loaded: ' + ', '.join(f'{k}->{loaded[k]}' for k in loaded))
expected = {k: ((7 * k) // 8 + 7 * k) & 0xFF for k in loaded}
check(loaded == expected and loaded[0] == 0 and loaded[1] != 1,
      'mh_cheat_editor loads entry (7k/8 + 7k) instead of entry k (bug confirmed)')

# ------------------------------------------------------------------ 4. no cartridge
# With no game, nothing drives the bus while cart_peek reads the header: the reads
# return the last byte seen on the bus (open bus), the RESET vector reads $0000 and
# the BIOS must stop on "NO CARTRIDGE FOUND".
s = SNES(bios, None)
s.run(frames=400)
hang = ROUT['hang_no_cartridge'] & 0xFFFF
print(f'      no cartridge: PC=${s.cpu.pb:02X}:{s.cpu.pc:04X} (hang_no_cartridge = ${hang:04X})')
check(s.cpu.pb == 0 and hang <= s.cpu.pc < hang + 4,
      'without a cartridge the BIOS stops in hang_no_cartridge ("NO CARTRIDGE FOUND")')

print('\nRESULT:', 'SUCCESS' if not fails else f'{len(fails)} FAILURE(S)')
sys.exit(1 if fails else 0)
