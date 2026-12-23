# Remaining work

Status on 2026-10-04 (work paused here): the three deliverables exist and are validated as far as possible without the real cartridge.
- The ca65 BIOS source rebuilds both ROMs byte for byte.
- The VHDL model matches the emulator on the real BIOS's bus traffic.
- The schematic is annotated and complemented by a block diagram.
- The Programmable Universal Adapter firmware has its own ca65 source in `pua/`, also byte-identical.

What is left falls into three groups:
1. **Hardware validation.** It needs a real PAR MK3 and a logic analyser; this is the only thing between us and "done".
2. **PUA game patches.** They need the game ROMs. See section 1b.
3. **Optional software work.** It can be done at any time.

**Resuming.** Read `HOW_IT_WORKS.md` and `hdl/README.md`, run `python tools/validate.py` (it must end with `VALIDATION: SUCCESS`), then pick an item below.

## 1. Hardware validation (real cartridge + logic analyser)

### Equipment and setup

- A Pro Action Replay MK3 (board REF1080 / FAMI5.1), a SNES (NTSC and, if possible, PAL), and a game cartridge. Have both a LoROM and a HiROM game; a DSP-1 HiROM game is a bonus for the SRAM conflict test.
- A logic analyser with at least 32 channels, able to sample at 50 MHz or more. The bus is asynchronous to the gate array, and a SlowROM cycle lasts 8 master clocks, about 372 ns.
- Probe on U5 (LZ95G72, QFP64), the edge connector J3 and the top slot J1. The netlist gives every pin: see `schematic/README.md`.

| Group | Signals (U5 pin) |
| --- | --- |
| CPU bus | A0-A15 (10-20, 32-36), BA0-BA7 (37-44), D0-D7 (22-25, 27-30), /RD sys (7), /WR (45) |
| U5 outputs | /Read.Top (49), EPROM /OE (50), SRAM /CE (48), WE.Internal (53), LED_EN (52), D4 pull-down (56), D4 pull-up (60), Middle.Cart.Select (2) |
| U5 inputs | Top.Cart.Select (1), Switch.Codes.On (4), FF.Reset (5), Switch.Trainer (6), PwrGood (8), pin 46 (tied to GND, unknown) |
| Reference | /CART (J3.49), /RESET (J3.26), CPU clock (J3.57) |

If 32 channels are not enough, trigger on a bank value and capture A0-A15 + BA0-BA7 + D0-D7 in one run, then the control lines in a second run.

### Tests, one per open hypothesis

Each hypothesis is described in `hdl/README.md` and implemented in `hdl/lz95g72.vhd`. Record the outcome and update the model; then run `python tools/validate.py`.

| Id | Test | Expected if the model is right | If not |
|---|---|---|---|
| H-CC | In game (switch top), write to `$00:6xxx` from a DEADC0DE or a test ROM, while Control C = 1 and while Control C = 0; watch WE.Internal and SRAM /CE, then read the byte back | WE.Internal stays high while Control C = 1 (write blocked) and pulses while Control C = 0 | Control C means something else: look for a change in /Read.Top, SRAM /CE or comparator activity when it toggles |
| H-RST | Switch to the bottom position during play, press RESET; capture the vector fetch `$00:FFFC/FFFD` | EPROM /OE goes low and /Read.Top high from the very first vector read | Check whether FF.Reset (pin 5) or PwrGood (pin 8) moves at RESET; the mechanism may use them |
| H-QUAL | Load a code at `$00:0000` (WRAM) and one at `$00:2100` (I/O), then read those addresses in game | U5 never drives D0-D7 there (no contention) | Note which areas are substituted; the comparator qualification must change |
| H-SRAM | Switch in the middle during play; read `$00:6000-7FFF` with a test ROM, and boot a HiROM game with SRAM | SRAM /CE stays high in the middle position; the game's SRAM works | Note SRAM /CE behaviour per switch position |
| SRAM conflict | Boot a DSP-1 HiROM game (DSP registers at `00-1F:6000-7FFF`) with codes on | Expected conflict on banks 00/02/04/06 (SRAM /CE low, /Read.Top high) | If no conflict, find the extra qualification |
| H-VID | On an NTSC console, set the region to PAL in the menu, start a game, read `$213F`; repeat in the middle position | Pin 60 pulses low only during `$213F` reads, in every switch position (model) | Note whether forcing stops in the middle position, and whether other addresses are affected |
| Decoding | Write the same values to `$08:6000`, `$28:6000`, `$09:7FFF`, `$10:0040`, `$30:6000`, `$20:6001` from a test ROM; watch LED_EN, the LEDs and the comparator behaviour | Only the documented addresses act (exact decode in the model) | A mirror reveals partial decoding: one bank bit per function (BA3 LEDs, BA4 registers, BA5 Control C) is the guess. The PUA firmware already shows that `$30:6000` must not reach the slot registers (see `pua/README.md`) |
| H-CIC | Insert or remove a donor cartridge; watch pins 1 and 2 | Pin 2 = NOT pin 1; pin 1 low when a donor is present | Check whether U5 also drives pin 1 (open drain?) |
| H-POR | Power-cycle; watch PwrGood, FF.Reset and the first bus cycles | Registers cleared (BIOS mode) on power-up | Find which of pins 5/8 resets the registers |
| Pin 46 | Lift pin 46 from GND (only if the board can be reworked safely) | Unknown: test or mode pin | Document |

Also confirm on hardware:
- **LEDs.** Which LED (D3 or D4) is "left" when looking at the front sticker. D3 is "LED 2", the LED nearer the switch.
- **BIOS bugs.** The game list shows 212/207 games ("ZOOL"), and the code editor shows line 7 when re-entering on line 1.

### Writing results back

- Update `hdl/lz95g72.vhd` and `tools/emu/snes.py` together: the two models must stay identical, as the trace replay checks.
- Turn confirmed hypotheses into facts in `hdl/README.md` and `HOW_IT_WORKS.md`.
- Re-run `python tools/validate.py`.

## 1b. PUA game patches (game ROMs needed)

The PUA patches 18 games: 17 with ROM byte patches and one with a code injection. The meaning of each patch was inferred from the byte value alone.
- `pua/GAMES_TO_VERIFY.md` lists them, with the header title and the checksum that identify the exact ROM revision, and the procedure.
- When the ROMs are available, for each game:
  1. check the checksum;
  2. disassemble around each patched address;
  3. replace the "?" interpretation in `pua/src/database.s` and in the table of `pua/README.md`;
  4. rebuild with `python pua/build.py` (it must stay IDENTICAL);
  5. mark the game as done in `GAMES_TO_VERIFY.md`.
- Also confirm the games whose identity is marked "(?)": Street Fighter, World Soccer, World Cup and "stng".
- For Boxing Legends, confirm the instructions replayed by the injected code (`tay / lda $DECB,y`).

## 2. Optional software work

1. **VHDL synthesis.** The model has only been simulated. Run a synthesis (GHDL synth + Yosys, or a vendor tool) to check that the asynchronous style is accepted: registers clocked by the /WR edge, and Control B built from two toggle flip-flops.
2. **Synchronous variant** for modern FPGAs: one system clock, with /RD and /WR edges detected and synchronised. Optionally target a 5 V-tolerant CPLD (e.g. ATF1508) for a drop-in replacement of the LZ95G72.
3. **More emulator scenarios** in `tools/emu/run_bios.py`:
   - trainer combinations (Select + X/Y/A/B, Select+R freeze);
   - slow motion;
   - the `00600000` pseudo-code;
   - groups A/B;
   - a donor cartridge (CIC routing).
4. **KiCad ERC** on `schematic/REF1080_annotated.kicad_sch`, and review of the remaining symbol oddities (U5 pin 46, the N/C pins).
5. ~~Programmable Universal Adapter.~~ Done on 2026-10-04. Its ca65 source is in `pua/` and rebuilds the firmware byte for byte; it runs in the emulator (`pua/check_pua.py`). Findings are in `pua/README.md`, section "What it tells us about the LZ95G72". Still open there: the identity of a few games marked "(?)", and the meaning of each patched byte, which needs the game ROMs.
