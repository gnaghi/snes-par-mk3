"""Build the Programmable Universal Adapter v1.0 firmware with ca65/ld65.

    python pua/build.py              build build/pua.sfc and check its MD5
    python pua/build.py --src DIR    build another source tree (e.g. a pua_emit.py output)
    python pua/build.py --cc65 DIR   use ca65/ld65 from DIR (default: tools/cc65/bin, then the PATH)
    python pua/build.py --no-verify  report the MD5 but do not fail when it differs

Sources: pua/src/*.s, pua/src/pua.inc and pua/src/pua.cfg. The SNES and LZ95G72 register
files (snes_regs.inc, par_regs.inc) are shared with the MK3 BIOS: src/include is on the
include path. Outputs: build/pua.sfc (+ .map, .lbl), objects in build/obj/pua/.
No original dump is needed: the result is checked by MD5.
"""
import os, sys, glob, shutil, hashlib, subprocess

HERE = os.path.dirname(os.path.abspath(__file__))
WORK = os.path.normpath(os.path.join(HERE, '..'))
EXPECTED = '2a24a263e6057e35901ad2458e1b3230'   # Programmable Universal Adapter v1.0.bin


def tool(name, cc65_dir):
    for d in ([cc65_dir] if cc65_dir else []) + [os.path.join(WORK, 'tools', 'cc65', 'bin')]:
        for ext in ('.exe', ''):
            p = os.path.join(d, name + ext)
            if os.path.isfile(p):
                return p
    p = shutil.which(name)
    if not p:
        sys.exit(f'{name} not found: install cc65 or pass --cc65 DIR')
    return p


def run(cmd):
    r = subprocess.run(cmd, capture_output=True, text=True)
    if r.returncode:
        sys.exit(f'failed: {" ".join(cmd)}\n{r.stdout}{r.stderr}')


def build(src, cc65_dir=None):
    ca65, ld65 = tool('ca65', cc65_dir), tool('ld65', cc65_dir)
    obj_dir = os.path.join(WORK, 'build', 'obj', 'pua')
    os.makedirs(obj_dir, exist_ok=True)
    flags = ['--cpu', '65816', '-g', '-I', src, '-I', os.path.join(WORK, 'src', 'include')]
    objs = []
    for s in sorted(glob.glob(os.path.join(src, '*.s'))):
        o = os.path.join(obj_dir, os.path.basename(s)[:-2] + '.o')
        run([ca65, *flags, '-l', o[:-2] + '.lst', '-o', o, s])
        objs.append(o)
    out = os.path.join(WORK, 'build', 'pua.sfc')
    cfg = os.path.join(src, 'pua.cfg')
    if not os.path.isfile(cfg):
        cfg = os.path.join(HERE, 'src', 'pua.cfg')
    run([ld65, '-C', cfg, '-m', out[:-4] + '.map', '-Ln', out[:-4] + '.lbl', '-o', out, *objs])
    md5 = hashlib.md5(open(out, 'rb').read()).hexdigest()
    ok = md5 == EXPECTED
    verdict = 'IDENTICAL to the original ROM' if ok else 'DIFFERENT from the original ROM'
    print(f'PUA v1.0: {os.path.relpath(out, WORK)}  md5 {md5}  {verdict}')
    return ok


if __name__ == '__main__':
    args = sys.argv[1:]
    src, cc = os.path.join(HERE, 'src'), None
    if '--src' in args:
        i = args.index('--src')
        src = os.path.abspath(args[i + 1])
        del args[i:i + 2]
    if '--cc65' in args:
        i = args.index('--cc65')
        cc = args[i + 1]
        del args[i:i + 2]
    ok = build(src, cc)
    sys.exit(0 if ok or '--no-verify' in args else 1)
