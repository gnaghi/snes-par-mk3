# HDL reconstruction of the Pro Action Replay MK3 (REF1080 board)

| File | Contents |
|---|---|
| `lz95g72.vhd` | LZ95G72 "DATEL TURBO REPLAY" gate array: synthesizable behavioural model, in VHDL-2008. |
| `ref1080_parts.vhd` | Simulation models of the AT27C010 EPROM (loaded from the built ROM), the HY62256A SRAM and one 74HC74 flip-flop. |
| `ref1080_board.vhd` | Complete board, wired from the KiCad netlist: U5, U6, U2, U3, U4 (OR), Q1/Q2, SW1 and the CIC 4066. |
| `tb_ref1080.vhd` | Testbench at the SNES bus cycle level (36 checks). |
| `tb_trace.vhd` | Replays a bus trace recorded while running the **real BIOS** in the emulator (`tools/emu/run_bios.py`). |

## Validation on the real BIOS

`tools/emu/` contains a 65C816 interpreter, a minimal SNES console and a Python model of the board, identical to this VHDL. `run_bios.py` runs the following scenario with the test cartridge `test/testcart.s`:

1. Power-up: the BIOS boots, detects the cartridge and copies its header.
2. A cheat list is placed in SRAM: one WRAM cheat, one ROM patch and one DEADC0DE.
3. "START GAME" in UP position.
4. The game runs. The scenario checks:
   - the game NMI chained on every frame;
   - the WRAM cheat applied;
   - the substituted ROM byte;
   - the DEADC0DE executed, with the overwritten instructions replayed;
   - the absence of any bus conflict.
5. Middle position: the cartridge is transparent.
6. DOWN position + RESET: back to the BIOS, warm boot.

The bus trace of this scenario (≈ 300,000 accesses) is then replayed on the VHDL by `tb_trace.vhd`. The result is **0 mismatches** for both v1.0U and v1.0G.

`python tools/validate.py` chains all these steps. This validation has already fixed a model bug: the rebuilt /ROMSEL wrongly included `$7E-$7F:8000-FFFF`.

What the validation proves, and what it does not:
- It establishes that **the BIOS works end to end with this model**.
- It does not prove that the real LZ95G72 behaves this way: the hypotheses below remain to be confirmed on hardware.

## Simulation

```
python build.py u            # the testbench loads build/par_mk3_u.sfc
cd hdl
mkdir -p sim
ghdl -a --std=08 --workdir=sim lz95g72.vhd ref1080_parts.vhd ref1080_board.vhd tb_ref1080.vhd
ghdl -e --std=08 --workdir=sim tb_ref1080
ghdl -r --std=08 --workdir=sim tb_ref1080
```

The testbench must end with "TESTBENCH: SUCCESS". `python tools/validate.py` looks for GHDL in `tools/ghdl/bin`, then in the PATH.

## What the netlist establishes (certain)

- **LZ95G72 inputs:** A0-A15, BA0-BA7, D0-D7, /RD, /WR, PwrGood (RC), FF.Reset (clock present), the two switch positions, and Top.Cart.Select (rear cartridge detection).
  - There is **no clock, no /RESET, no /ROMSEL, no /WRAM**: the logic is asynchronous.
- **LZ95G72 outputs:**
  - game cartridge /RD;
  - EPROM /OE (its /CE is /ROMSEL directly);
  - SRAM /CE (its /OE is the console /RD);
  - internal /WE (to the SRAM and the LED latch);
  - LED latch select;
  - D4 transistor controls;
  - rear CIC select.
- **Memory wiring:**
  - EPROM: A15 comes from BA0 and A16 from BA1, giving 4 × 32 KB in LoROM.
  - SRAM: A13 comes from BA1 and A14 from BA2, hence banks `00/02/04/06:6000-7FFF`.
- **LEDs:** they are latched by the 74HC74 on the rising edge of (LED_EN OR WE_int). A bit set to 1 lights the LED. They are cleared when the CPU clock disappears.
- **Writes to the game:** they are never filtered (/WR goes directly to the slot).

## Model hypotheses (to be confirmed on hardware)

| Id | Hypothesis | Arguments |
|---|---|---|
| H-QUAL | Substitution only happens in cartridge space (rebuilt /ROMSEL, plus `00-3F:6000-7FFF`). It never affects WRAM or registers. | The BIOS leaves unused slots at `00000000` (= WRAM `$00:0000`, read constantly by games). The LZ95G72 cannot silence WRAM; it can only cut the game /RD. |
| H-VID | Control A bits 7:6 = 01 forces D4 = 0 (NTSC) and 10 forces D4 = 1 (PAL), when `$213F` is read. Forcing goes through Q1/Q2 because PPU2 is already driving the bus. | The BIOS and the PUA write `$40`/`$80` depending on region. `$213F` bit 4 is the 50/60 Hz flag. The transistors are connected to D4 only. |
| H-RST | With the switch in DOWN position, reading the RESET vector (`$00:FFFC/D`) clears Control B, and the BIOS responds from that read on. The system then returns to the BIOS without any /RESET signal. | The manual says: "DOWN position + RESET = menu". With the switch in the middle or UP, RESET restarts the game, and codes survive RESET. |
| H-CC | Control C (`$20:6000` bit 0) **write-protects the SRAM** when set to 1. | It is cleared at boot, at launch and on NMI entry, then set just before `jmp ($6180)`. After that point, the NMI no longer writes to SRAM. The game must be able to **read** SRAM with C = 1 (DEADC0DE at `$6A80`), which rules out read masking. |
| H-30 | `$30:6000` is a mirror of Control C (partial decoding on BA5). | Only the PUA firmware writes there, together with `$20:6000`. The MK3 BIOS does not use it: the occurrence reported at offset 0x8277 falls within bank 1 data. |
| H-SRAM | The PAR SRAM is visible in BIOS mode, and in game mode only when the switch is UP. In the middle, the cartridge is transparent. | The docs state that the middle position is used for some games, which implies no conflict at `6000-7FFF`. |
| H-POR | PwrGood clears all registers. FF.Reset is not used by the model. | Exact role of pin 5 unknown. |
| H-CIC | Mid_sel = NOT Top_sel. The rear cartridge, detected by its pin 5 tied to ground, takes over the CIC handshake. | Wiring of the 4066 and J2.5. |
| Decoding | The model decodes addresses exactly (`$10:0000-003F`, `$08:6000-7FFF`, even banks 00-06). The real chip probably uses fewer bits (one bank bit per function: BA3 = LED, BA4 = registers, BA5 = Control C). | Gate savings, and the hint given by H-30. Constraint from the PUA firmware (`pua/README.md`): it writes `$30:6000` = 0 right after programming the slots. If the registers were decoded on BA4 and the low address lines alone, that write would hit slot 0's DTA and break the Boxing Legends injection (JML $5C -> BRK). So the register decode must also check BA5 = 0, or reject the `$6000` range (A13/A14). |

## Differences from timboettiger's FPGA cores

**BIOS window during NMI.** No `$AE12-$B3F6` BIOS window is opened during NMI. The BIOS copies this block to SRAM `$7000`, and slots 5/6 redirect the vector to `$7000`. The BIOS is therefore **never** visible in game mode.

**Non-existent registers.** "Control D" (`$00:8000`) and the `$7000` "latch" are not registers: they are self-modified bytes in SRAM.

**Zero slot.** It is not "disabled": it simply points outside cartridge space.

## Next steps

1. ~~Run the real BIOS and replay its bus trace.~~ Done: see the "Validation on the real BIOS" section.
2. Extend the scenarios: trainer (Select+X/Y/A/B combinations), slow-motion, pseudo-code `00600000`, rear cartridge.
3. Write a synchronous variant for modern FPGAs (system clock, /RD and /WR edge detection).
4. If a real cartridge is available, measure with a logic analyser (see the test plan in `../TODO.md`).
