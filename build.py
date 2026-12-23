"""Build the Pro Action Replay MK3 BIOS with ca65/ld65.

    python build.py            build v1.0U and v1.0G and check their MD5
    python build.py u          English version only (v1.0U)
    python build.py g          German version only (v1.0G)
    python build.py --cc65 DIR use ca65/ld65 from DIR (default: tools/cc65/bin, then the PATH)
    python build.py --root DIR build another tree with the same layout (e.g. a working copy)
    python build.py --no-verify  report the MD5 but do not fail when it differs (deliberate changes)

Layout:
    src/bios/*.s          code (one compilation unit and one segment per module)
    src/data/*.s          menus, header and vectors
    src/include/*.inc     registers, variables, constants, macros
    src/par_mk3.cfg       ld65 memory map (segment order = ROM order)
    assets/gfx/           graphics (bank 1): binary files + gfx.s
    assets/text/<v>/      user interface texts, per language
    assets/cheats/<v>/    built-in cheat database (banks 2-3), per language
Outputs: build/par_mk3_<v>.sfc (+ .map, .lbl), objects in build/obj/<v>/.
No original ROM dump is needed: the result is checked by MD5.
"""
import os, sys, glob, shutil, hashlib, subprocess

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = HERE
EXPECTED = {'u': 'e04ac2e71b840f0e1a35c9afde75e5ce', 'g': '4968ecd7a755f8ca7949902512ebdbc9'}
LANG_DIRS = ('assets/text', 'assets/cheats')


def tool(name, cc65_dir):
    for d in ([cc65_dir] if cc65_dir else []) + [os.path.join(HERE, 'tools', 'cc65', 'bin')]:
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


def sources(v):
    srcs = sorted(glob.glob(os.path.join(ROOT, 'src', '**', '*.s'), recursive=True))
    srcs += sorted(glob.glob(os.path.join(ROOT, 'assets', 'gfx', '*.s')))
    for d in LANG_DIRS:
        srcs += sorted(glob.glob(os.path.join(ROOT, d, v, '*.s')))
    return srcs


def build(v, cc65_dir=None):
    ca65, ld65 = tool('ca65', cc65_dir), tool('ld65', cc65_dir)
    obj_dir = os.path.join(ROOT, 'build', 'obj', v)
    os.makedirs(obj_dir, exist_ok=True)
    flags = ['--cpu', '65816', '-I', os.path.join(ROOT, 'src', 'include'),
             '--bin-include-dir', os.path.join(ROOT, 'assets', 'gfx')]
    if v == 'g':
        flags += ['-D', 'LANG_G=1']
    objs = []
    for s in sources(v):
        rel = os.path.relpath(s, ROOT).replace(os.sep, '_').replace('/', '_')[:-2]
        o = os.path.join(obj_dir, rel + '.o')
        run([ca65, *flags, '-l', o[:-2] + '.lst', '-o', o, s])
        objs.append(o)
    out = os.path.join(ROOT, 'build', f'par_mk3_{v}.sfc')
    run([ld65, '-C', os.path.join(ROOT, 'src', 'par_mk3.cfg'), '-m', out[:-4] + '.map',
         '-Ln', out[:-4] + '.lbl', '-o', out, *objs])
    md5 = hashlib.md5(open(out, 'rb').read()).hexdigest()
    ok = md5 == EXPECTED[v]
    verdict = 'IDENTICAL to the original ROM' if ok else 'DIFFERENT from the original ROM'
    print(f'v1.0{v.upper()}: {os.path.relpath(out, ROOT)}  md5 {md5}  {verdict}')
    return ok


if __name__ == '__main__':
    args = sys.argv[1:]
    cc = None
    if '--root' in args:
        i = args.index('--root')
        ROOT = os.path.abspath(args[i + 1])
        del args[i:i + 2]
    if '--cc65' in args:
        i = args.index('--cc65')
        cc = args[i + 1]
        del args[i:i + 2]
    verify = '--no-verify' not in args
    args = [a for a in args if a != '--no-verify']
    vs = args or ['u', 'g']
    ok = all([build(v, cc) for v in vs])
    sys.exit(0 if ok or not verify else 1)
