"""Full validation chain of the project.

  1. assemble the hand-maintained source with ca65/ld65 (build.py):
     U and G must match the MD5 of the original ROMs;
  2. assemble the test cartridge;
  3. run the BIOS built from our source (U and G) in the emulator with the Python model
     of the board, record the bus trace, and check documented BIOS behaviours;
  4. simulate the VHDL with GHDL: directed testbench, then replay of the U and G traces.

Usage: python validate.py
"""
import os, sys, shutil, subprocess

HERE = os.path.dirname(os.path.abspath(__file__))
WORK = os.path.normpath(os.path.join(HERE, '..'))
sys.path.insert(0, WORK)
from build import tool  # noqa: E402  (tools/cc65/bin, then the PATH)

GHDL = next((p for p in (os.path.join(HERE, 'ghdl', 'bin', n) for n in ('ghdl.exe', 'ghdl')) if os.path.isfile(p)),
            None) or shutil.which('ghdl') or sys.exit('ghdl not found: install GHDL (see README.md)')
HDL = os.path.join(WORK, 'hdl')
ok = True


def step(title, cmd, cwd, expect):
    global ok
    r = subprocess.run(cmd, cwd=cwd, capture_output=True, text=True, encoding='utf-8', errors='replace',
                       env=dict(os.environ, PYTHONIOENCODING='utf-8'))
    out = r.stdout + r.stderr
    good = r.returncode == 0 and expect in out
    ok &= good
    print(f'[{"OK" if good else "FAIL"}] {title}')
    if not good:
        print(out[-2000:])


py = sys.executable
step('ca65 build, U/G = original ROMs', [py, 'build.py'], WORK, 'IDENTICAL to the original ROM')
os.makedirs(os.path.join(WORK, 'build'), exist_ok=True)
step('test cartridge (ca65)', [tool('ca65', None), '--cpu', '65816', '-o', '../build/testcart.o', 'testcart.s'],
     os.path.join(WORK, 'test'), '')
step('test cartridge (ld65)', [tool('ld65', None), '-C', 'testcart.cfg', '-Ln', '../build/testcart.lbl',
     '-o', '../build/testcart.sfc', '../build/testcart.o'], os.path.join(WORK, 'test'), '')
for v in 'ug':
    step(f'BIOS v1.0{v.upper()} in the emulator', [py, 'run_bios.py', v], os.path.join(HERE, 'emu'), 'RESULT: SUCCESS')
    step(f'BIOS v1.0{v.upper()} behaviour checks (ZOOL, trainer, editor)', [py, 'check_bios.py', v],
         os.path.join(HERE, 'emu'), 'RESULT: SUCCESS')

srcs = ['lz95g72.vhd', 'ref1080_parts.vhd', 'ref1080_board.vhd', 'tb_ref1080.vhd', 'tb_trace.vhd']
os.makedirs(os.path.join(HDL, 'sim'), exist_ok=True)
step('GHDL: analysis', [GHDL, '-a', '--std=08', '--workdir=sim'] + srcs, HDL, '')
step('GHDL: elaboration (directed testbench)', [GHDL, '-e', '--std=08', '--workdir=sim', 'tb_ref1080'], HDL, '')
step('GHDL: directed testbench', [GHDL, '-r', '--std=08', '--workdir=sim', 'tb_ref1080'], HDL, 'TESTBENCH: SUCCESS')
step('GHDL: elaboration (trace replay)', [GHDL, '-e', '--std=08', '--workdir=sim', 'tb_trace'], HDL, '')
for v in 'ug':
    bios = f'../build/par_mk3_{v}.sfc'                    # EPROM image = ROM built from our source
    step(f'GHDL: replay of the {v.upper()} bus trace', [GHDL, '-r', '--std=08', '--workdir=sim', 'tb_trace',
         f'-gBIOS_FILE={bios}', f'-gSRAM_FILE=../build/sram_{v}.bin', f'-gTRACE_FILE=../build/bus_trace_{v}.txt'],
         HDL, 'REPLAY: SUCCESS')

print('\nVALIDATION:', 'SUCCESS' if ok else 'FAILURE')
sys.exit(0 if ok else 1)
