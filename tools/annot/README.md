# Source annotations (historical)

> Since 2026-10-02 the source is maintained by hand in `src/` and `assets/`: edit those files directly. These annotation files are what the generator used to produce the current tree; they are kept for provenance and are no longer the place to make changes.

The source in `src/` and `assets/` is **generated** by `tools/emit.py` from the dumps. To make it readable, the `.s` files are not edited: annotations are added in `tools/annot/<group>.py`. Each file may define the following dictionaries.

```python
# Keys = run-time address (v1.0U), the one shown in the "; $XXXX" column of labels.
# For relocated blocks: $7000+ (NMI engine), $1000+ (trampoline), but the source ROM
# address for the two blocks executed at $7E8000 ($A577.. cart_peek, $ACAB.. pc_dump_peek).

LABELS = {0x00A265: 'bcs_scan_next'}                 # renames an L_xxxx label or creates one on an instruction
COMMENTS = {0x00A265: 'Find the next active entry (group ON)'}   # block comment before the instruction ('\n' = several lines)
EOL = {0x00A267: 'group field'}                      # end-of-line comment
OPERANDS = {0x00A267: '#CHEAT_GROUP'}                # replaces the operand text (must produce the SAME bytes)
CONSTS = {'BCS_xxx': (3, 'comment')}                 # constants of this group -> src/include/consts.inc
```

## Rules

- **Names.** They must be valid ca65: `[a-z][a-z0-9_]*` for labels, UPPERCASE for constants. They are unique across the whole project; prefix them with the module if needed. No collision with `names.py`, `structs.py` or the registers (`snesregs.py`).
- **Shared constants.** Reuse those from `structs.py` (`CHEAT_SIZE`, `CHEAT_GROUP`, `JOY_*`, `MI_*`…) without redefining them.
- **Operands.**
  - Keep the size prefix: `z:` (direct page), `a:` (16-bit absolute), `f:` (long).
  - An immediate keeps its `#`.
  - For a 16-bit pointer to a label, write `#label`; for the bank part, `#^label`; for a label outside bank 0, `#.loword(label)`.
  - The result must be **byte-for-byte identical**: the validation proves it.
- **Comments.** They are written in English and explain the intent ("why"), not a paraphrase of the instruction.
- **Rigor.** An uncertain interpretation starts with "?". Only name what you understood by reading the code.

## Validation (mandatory, in a separate folder so as not to disturb anyone)

```
python tools/emit.py --out <FOLDER> --annot <group>
python build.py --root <FOLDER>
```

The build must print "IDENTICAL to the original ROM" twice. An "annotation … not placed" warning means an address that is not an instruction start.
