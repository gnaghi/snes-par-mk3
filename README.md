# Pro Action Replay MK3 (SNES) — reconstructed source and hardware

A reverse-engineering of the Datel Pro Action Replay MK3 (1995), the cheat cartridge for the Super Nintendo. This repository contains:
- the **ca65** source of its BIOS, versions **v1.0U** (English) and **v1.0G** (German), with the extracted **assets**;
- a **VHDL** model of the LZ95G72 gate array and of the board (REF1080);
- an annotated **schematic** and a block diagram;
- the ca65 source of the **Programmable Universal Adapter v1.0**, a Datel region adapter built on the same gate array;
- a small 65C816 **emulator** used to check all of this.

The sources reassemble byte for byte into ROMs identical to the originals. The VHDL model agrees with the emulator on the bus traffic of the real BIOS, but **it has not been checked against a real cartridge yet**: its hypotheses are listed in `hdl/README.md`, and the test plan is in `TODO.md`.

To learn how the cartridge works, start with [HOW_IT_WORKS.md](HOW_IT_WORKS.md).

> **Copyright.** The BIOS, the firmware, their graphics, texts and cheat databases are © Datel. This project is not affiliated with Datel. Read [NOTICE.md](NOTICE.md) before reusing anything.

## Building

You need **cc65** (ca65 + ld65) and **Python 3** (type `python3` instead of `python` below if your system requires it).

`build.py` and the Makefile look for ca65/ld65 in `tools/cc65/bin` first, then in the PATH; `python build.py --cc65 DIR` selects another location. The external tools are not part of the repository:

| Tool | Needed for | How to get it |
|---|---|---|
| cc65 | building the BIOS | `git clone https://github.com/cc65/cc65 tools/cc65` then `make bin` (on Windows: `mingw32-make bin`), or a packaged cc65 in the PATH (Debian/Ubuntu: `apt install cc65`) |
| GHDL ≥ 4 | VHDL simulation (`tools/validate.py`) | `apt install ghdl`, or a release archive from https://github.com/ghdl/ghdl/releases unpacked into `tools/ghdl` |
| Pillow | graphics conversion (`tools/assets_tool.py`) | `pip install pillow` |
| KiCad 8+ | schematic exports (`tools/schematic_*.py`) | https://www.kicad.org; set `KICAD_CLI` if `kicad-cli` is not in the PATH |
| RWeick's [REF1080 repository](https://github.com/RWeick/REF1080-SNES-Pro-Action-Replay-Mk3) | only the tools that read the original dumps or schematic: `emit.py`, `pua_emit.py`, `trace.py`, `disasm.py`, `assets_tool.py extract`, `schematic_annotate.py` | clone it next to this repository |

The remaining work, including the plan for testing the hypotheses on real hardware, is listed in `TODO.md`.

```
python build.py              # both versions, with MD5 check
python build.py u            # v1.0U only
make                         # same thing via the Makefile, parallel build possible (-j8)
```

Output: `build/par_mk3_u.sfc` and `build/par_mk3_g.sfc`, with the matching `.map` and `.lbl` files. No original dump is required. On success, `build.py` prints "IDENTICAL to the original ROM" for each version.

## Layout

```
./
├── build.py, Makefile        build
├── src/
│   ├── par_mk3.cfg           ld65 memory map: one segment per module, in ROM order
│   ├── include/              common.inc (included everywhere), SNES and LZ95G72 registers,
│   │                         BIOS variables, structure constants, macros (GAME, CHEAT, MENU_*)
│   ├── bios/                 code, one compilation unit per module:
│   │   boot.s          startup, init, warm boot
│   │   ui_menus.s      options, game list, built-in cheats
│   │   ui_editor.s     code editor
│   │   ui_trainer.s    region, slow motion, trainer, lists
│   │   launch.s        BIOS NMI, comparator programming
│   │   test_screen.s   factory test screen
│   │   game_start.s    game launch (WRAM trampoline)
│   │   cheat_list.s    cheat list in SRAM, database access
│   │   menu_engine.s   menu engine (mouse/joypad)
│   │   cheat_engine.s  cheat stubs, trainer, game header
│   │   game_genie.s    Game Genie conversion
│   │   misc.s          BRK, programming, PC transfer, keyboard
│   │   par_nmi.s       NMI engine run from SRAM $7000 during the game
│   │   video.s         logos, font, text, PPU, joypads, mouse
│   │   pclink.s        PC link (Datel development tool)
│   └── data/                 menus.s (menu structures), header.s (date, title, vectors)
├── assets/
│   ├── gfx/                  bank 1: palettes (.pal), tiles (.chr), HDMA tables (.bin),
│   │                         previews/editables (.png), gfx.s (binary includes)
│   ├── text/u|g/texts.s      user interface texts, per language
│   └── cheats/u|g/cheats.s   built-in cheat database (GAME/CHEAT, decoded description as comment)
├── hdl/                      VHDL of the LZ95G72 gate array and of the board, testbenches (see hdl/README.md)
├── schematic/                block diagram, annotated KiCad schematic, LZ95G72 pin table (see schematic/README.md)
├── HOW_IT_WORKS.md           how the PAR MK3 works, hardware and software (technical overview)
├── pua/                      ca65 source of Datel's Programmable Universal Adapter v1.0 firmware, same gate array (see pua/README.md)
├── test/                     test cartridge (ca65) for the emulator
└── tools/                    generator, emulator, validation (see below)
```

Language-dependent content lives in the `u/` and `g/` folders, plus a few `.ifdef LANG_G` blocks in the code. v1.0G is built with `-D LANG_G=1`.

## Editing the graphics

The `.png` files in `assets/gfx/` are indexed images: a pixel's index is the tile color value. After editing a PNG, `python tools/assets_tool.py png2bin` (or `make gfx`) regenerates the `.chr`/`.pal` files.

## How the source was produced, and how to edit it

**Since 2026-10-02 the source in `src/` and `assets/` is maintained by hand.** Edit the `.s`/`.inc` files directly. `python build.py` still checks that both ROMs are byte-identical to the originals. For a deliberate change to the BIOS, use `python build.py --no-verify`.

The tree was originally generated by `tools/emit.py` from the two dumps:
1. execution flow trace, tracking register sizes;
2. matching of the U and G versions;
3. symbolization;
4. splitting into units.

The knowledge used by the generator is kept for provenance:
- `tools/hints.py` (structure);
- `tools/names.py` (routine and variable names, also used by the emulator checks);
- `tools/annot/*.py` (labels, comments, operands).

The generator now refuses to write into this tree and only runs with `--out DIR`, e.g. to compare a fresh regeneration with the hand-edited tree.

`python tools/disasm.py ADDR LEN [m] [x] [u|g]` gives a quick linear disassembly of a BIOS range.

## Full validation

```
python tools/validate.py
```

This script runs the following steps:
1. assembly, checking that both ROMs are identical to the originals;
2. execution of the BIOS built from this source in the `tools/emu` emulator: test game launch, cheats, DEADC0DE, return to the BIOS (`run_bios.py`), and checks of documented BIOS behaviours, namely the stray "ZOOL" game and the trainer and editor bugs (`check_bios.py`);
3. VHDL simulation with GHDL (`TESTBENCH: SUCCESS`), and replay of the emulator bus trace against the same ROM (0 mismatches expected, `REPLAY: SUCCESS`).

## Licence

The original work of this project (VHDL, emulator, tools, documentation) is under the [MIT licence](LICENSE). This licence does **not** cover the material © Datel, nor the KiCad schematic derived from RWeick's work, which is under GPLv3 ([schematic/LICENSE](schematic/LICENSE)). Details per folder are in [NOTICE.md](NOTICE.md).
