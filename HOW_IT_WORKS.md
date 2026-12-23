# How the Datel Pro Action Replay MK3 works

*2026-10-02*

The Pro Action Replay MK3 (Datel, 1995) is a pass-through SNES cartridge. A custom gate array watches the CPU bus, swaps bytes on the fly and hooks the game's NMI. A 128 KB BIOS, running on the SNES's own 65816, provides the menus, the cheat engine and the trainer.

This document explains both halves. It is based on the reverse-engineered board netlist and on a byte-identical, commented rebuild of the BIOS.

## At a glance

![Functional block diagram of the REF1080 board](schematic/block_diagram.svg)

The console's CPU runs everything. The gate array decides, read by read, who answers on the shared bus: the EPROM, the SRAM, a patched byte or the game.

## The board

The board (silkscreen "DATEL FAMI5.1 REF1080 1/95", 4 layers, 1.0 mm) has one custom chip and a handful of glue parts. There is no microcontroller and no programmable logic (PAL/GAL).

| Ref | Part | Role |
| --- | --- | --- |
| U5 | LZ95G72 "DATEL TURBO REPLAY" (Sharp gate array, QFP64) | Address decoding, 7 byte comparators, control registers, bus gating |
| U6 | AT27C010 (128 KB EPROM) | BIOS |
| U2 | HY62256A (32 KB SRAM, no battery) | BIOS work RAM, cheat list, NMI engine, trainer table |
| U1 | 74HCT4066 (quad analog switch) | Routes the console's lockout (CIC) lines to the game or to a donor cartridge |
| U3 + U4 | 74HC74 + 74HC32 | Latch driving the two front LEDs |
| Q1 / Q2 | BCX19 NPN / ZVP2106A PMOS | Force data bit D4 low / high |
| SW1 | 3-position switch | Codes on / off / BIOS |
| J1, J2, J3 | Top slot, rear slot, edge connector | Game, CIC donor, console |

Key wiring facts, read from the netlist:

- **The gate array has no clock, no /RESET, no /ROMSEL and no /WRAM input.** Its logic is asynchronous. It is keyed on the CPU address bus (A0-A15, BA0-BA7) and on the /RD and /WR strobes.
- **Only /RD is gated.** The game slot shares the address bus, the data bus and /WR with the console. The game's /RD comes from the gate array, which raises it whenever the board itself answers a read.
- **EPROM.** /CE is the console's /CART (ROMSEL) line directly; /OE comes from the gate array. CPU A15 is not wired. BA0 and BA1 drive EPROM A15/A16, giving four 32 KB LoROM banks.
- **SRAM.** /OE is the console /RD; /CE and /WE come from the gate array. BA1 and BA2 drive SRAM A13/A14, so the 32 KB appear as four distinct 8 KB pages.
- **Reset sources.**
  - An RC network (R4/C5) gives a power-on signal.
  - A diode charge pump on the CPU clock (C1, D1, D2, C2, R3) gives a "clock present" signal, which also clears the LED latch.

## The LZ95G72 gate array

The gate array is a bus snooper with write-only registers. The BIOS programs it by writing to otherwise unused addresses, and never reads anything back.

| Address | Register | Effect |
| --- | --- | --- |
| $10:0000-001B | Slots 0-6, 4 bytes each [value, low, mid, bank] | Byte substitution: a read of the exact 24-bit address returns the slot's value |
| $10:001C | Control A | Bit 4: show the game ROM instead of the BIOS (used to read the game header). Bits 7:6: 01 = force NTSC, 10 = force PAL |
| $10:003C | Control B | Writing 1 switches to game mode: the BIOS disappears from the bus |
| $20:6000 | Control C | Bit 0: 0 while the BIOS or its NMI engine runs, 1 while the game runs (modelled as an SRAM write protect) |
| $08:6000 | LEDs | Bits 0/1 latched by the external 74HC74 |

**Two modes.**
- After power-on, the board is in BIOS mode: every cartridge-ROM read is answered by the EPROM, and the game is masked.
- Writing Control B = 1 enters game mode. The game's ROM becomes visible again, and the comparators come alive if the switch is on "codes".

**Byte substitution.**
- Each slot compares the full 24-bit address, with no mirroring: patching $00:8123 leaves the mirror $80:8123 untouched.
- On a match during a read, the gate array raises the game's /RD and drives the slot's byte on D0-D7. The CPU sees the patched value with no bus conflict.
- Substitution only happens in cartridge space, never on WRAM or I/O registers. This is why an unused slot left at address $000000 is harmless.

**The NMI hook.** Slots 5 and 6 are always loaded with $00:FFEA = $00 and $00:FFEB = $70. Whenever the game takes an NMI, the CPU fetches the vector $7000. That address is in the board's SRAM, where the BIOS has copied its in-game engine. Five slots remain for user ROM patches.

**Returning to the BIOS.** The chip never sees /RESET.
- With the switch in the bottom position, a read of the RESET vector ($00:FFFC/FFFD) brings the BIOS back, so pressing RESET re-enters the menus.
- In the other positions, RESET restarts the game with its codes.

## Memory map

The BIOS is a 128 KB LoROM program that runs in bank $00 at SlowROM speed. Its working memory is the board's SRAM, not the console's WRAM.

| CPU range | BIOS mode | Game mode, codes on |
| --- | --- | --- |
| $00-$03:8000-FFFF (and all of cartridge ROM space) | BIOS EPROM | Game ROM, with up to 7 substituted bytes |
| $00/$02/$04/$06:6000-7FFF | Board SRAM (4 × 8 KB) | Board SRAM (NMI engine, DEADC0DE code) |
| $10:0000-003F, $20:6000, $08:6000 | Write-only registers | Write-only registers |
| WRAM, I/O | Console | Console (never substituted) |

Inside the SRAM, bank $00:

| Range | Use |
| --- | --- |
| $6000-60FF | BIOS stack |
| $6100-61FF | BIOS direct page (all its variables) |
| $6300-65BB | Cheat list: 100 entries of 7 bytes [bank, mid, low, value, description (2), group] |
| $6600+ | WRAM-cheat stubs generated at launch |
| $6A00-6A3F | Copy of the game's header |
| $6A80+ | DEADC0DE code (up to 392 bytes) |
| $7000-75E4 | In-game NMI engine |
| $7800-7FFF + banks $02/$04/$06 | Trainer candidate table |

## The switch and the region adapter

The gate array reads the three-position switch live, so moving it during play takes effect immediately.

| Position | Line pulled low | Effect |
| --- | --- | --- |
| Top | Switch.Codes.On | Game mode with byte substitution, the NMI hook and the SRAM active: cheats, trainer, slow motion |
| Middle | none | Pure pass-through: no substitution, no NMI hook, board SRAM hidden |
| Bottom | Switch.Trainer | Pressing RESET returns to the BIOS (menus, trainer results); codes and trainer results survive because the SRAM keeps them |

**Lockout chip (CIC).**
- The console only runs if its CIC talks to a matching cartridge CIC.
- The 74HCT4066 connects the console's two CIC data lines either to the game in the top slot or to a cartridge plugged into the rear slot.
- Inserting a rear "donor" cartridge grounds a sense line, because the slot's pin 5 is tied to it. The gate array then switches the CIC over to the donor.
- An import game therefore boots with a local cartridge behind it.

**50/60 Hz check.**
- Games read bit 4 of the PPU register $213F to tell PAL from NTSC.
- When Control A bits 7:6 are set, bit 4 of every $213F read is overridden: forced to 1 (PAL) by Q2, or to 0 (NTSC) by Q1.
- Strong transistors are needed because the PPU itself drives the bus during that read. The gate array's own data drivers only act in cartridge space.
- At launch, the BIOS writes NTSC or PAL into Control A. The choice comes from the region detected at boot or from the USA/JAP ↔ U.K./EUR menu toggle.

## The BIOS

There are two versions: v1.0U (English) and v1.0G (German). Both are dated 19/7/95 and titled "DAMON BARWIN 95".

The BIOS is plain 65816 code executed by the SNES CPU. It runs entirely from the board: code in the EPROM, and variables, stack and work buffers in the SRAM.

**Boot.**

1. The RESET vector ($8000) initialises the CPU and the PPU. It puts the stack at $60FF and the direct page at $6100, both in board SRAM, and writes Control C = 0.
2. A warm boot is recognised by the word $ABCD at $6194, which is written only when a game is launched. A warm boot keeps the cheat list and the trainer results, and goes straight to the menu.
3. On a cold boot, the BIOS:
   - shows the Datel and Action Replay logos;
   - sets the defaults;
   - detects the console region from $213F;
   - clears the cheat list and the trainer table.
4. The BIOS reads the game's header through a small routine copied to WRAM $7E:8000. The routine has to run from WRAM because the EPROM disappears while Control A bit 4 shows the game ROM.
   - The header is copied to SRAM $6A00, and the game's NMI vector is kept at $6180.
   - A RESET vector of $0000 means there is no cartridge: "NO CARTRIDGE FOUND".
5. Holding A at power-on starts a factory self-test path. With A+Y, it shows "INTERNAL TEST SCREEN FOR USE BY RAPID HANDS TREV".

**Menus.** A data-driven menu engine, driven by a mouse or joypad pointer, walks linked lists of menu items.
- Each item holds its position, size and type (button, list, cycling option, hex keypad), plus a handler address, a help line and a label.
- The engine dispatches to the handler with an indirect long jump.

**Code entry.**
- The editor keeps 100 code lines of the form AAAAAADD.
- Each line has a description number and a group: off, always on, group A or group B.
- Game Genie codes are converted to PAR codes, at most 5 at a time, using the alphabet DF4709156BC8A23E and the documented bit shuffle.

**Built-in database.** Bank 2 holds the cheat database: 211 games and 946 codes in v1.0U, 206 games and 908 codes in v1.0G.
- Each game record is [size, name, count, codes].
- Each code is 6 bytes: address, value and a 16-bit description number.
- Descriptions are compressed as masks. Bytes ≥ $80 stand for words from a 65-entry dictionary ("PL.", "UNL.", "LIVES"...).

## Launching a game

"START GAME" ($965B) programs the gate array and plants the in-game engine in SRAM. It then makes the CPU jump through the game's own RESET vector, so the game boots as if the console had just been switched on.

1. Clear slots 0-7. Slot "7" is Control A, which is reset too.
2. Copy the NMI engine ($5E5 bytes from ROM $AE12) to SRAM $7000.
3. If the pseudo-code 00600000 is in the list, patch an RTI over the engine's final jump. The game's own NMI handler is then never called.
4. If the TRAINER-START option is set, add 4 to the joypad combination constants, so that Start replaces Select as the modifier.
5. Load each active code whose bank is not $7E/$7F into a hardware slot.
6. If the list contains a DEADC0DE:
   - load slots 1-4 with the 4-byte instruction `JML $006A80` at the hook address;
   - copy the following list entries to SRAM $6A80.
7. Generate the WRAM-cheat stubs (see the next section).
8. Write $ABCD at $6194 (warm-boot marker), then hook the NMI vector with slots 5/6 ($FFEA/$FFEB → $7000).
9. Write Control C = 0, and Control A = NTSC ($40) or PAL ($80).
10. Copy a trampoline to WRAM $1000 and jump to it. Running from WRAM, the trampoline:
    - writes Control B = 1, which removes the BIOS from the bus;
    - switches the CPU to emulation mode;
    - executes `jmp ($FFFC)`, which now reads the game's RESET vector.

## During gameplay: the NMI engine

Once per frame, the game's vertical-blank NMI lands in the board's SRAM at $7000. The engine there does the PAR's work, then chains to the game's real NMI handler. The BIOS EPROM is never visible during play.

1. **Entry.** Save the registers, set the direct page to $6100 and write Control C = 0. Store an RTI at $7000 as a re-entrancy guard.
2. **Joypad.** Every other frame, read both pads by hand through the serial port ($4016/$4017) and XOR them into one word. On the next frame, decode the combinations made with Select (or Start, if TRAINER-START is on):
   - **X / Y / A / B:** trainer "same / less / more / different" pass.
   - **Start:** clear the trainer.
   - **L:** slow motion on/off.
   - **R:** freeze the found value.
   - **Up / Down:** toggle cheat groups A / B.
3. **WRAM cheats.** Call ONE generated stub, of the form `lda #value / sta $7Exxxx / inc index / rts`.
   - The stubs form a ring: the always-on cheats, a gate for group A, the group A cheats, a gate for group B, the group B cheats, then a reset to the start.
   - Each cheat is therefore rewritten in turn, one per frame.
4. **Slow motion.** Wait for 1 to 3 extra vertical blanks. Before each wait, check that $00:FFEA still reads $7000; if the hook has gone (for instance because the switch was moved), stop waiting.
5. **LEDs.** Drive the two LEDs through $08:6000.
   - LED 1 shows which cheat groups are active.
   - LED 2 shows the trainer state: steady, fast blink or slow blink, depending on how many candidates are left.
6. **Exit.** Restore the $7000 guard to NOP and write Control C = 1. Then restore the registers and `jmp ($6180)` into the game's own NMI handler.

## Code types

A PAR code is AAAAAADD: a 24-bit address and a data byte. Where the address points decides how the code is applied.

| Code | Mechanism | Limit |
| --- | --- | --- |
| Address in $7E/$7F (WRAM) | Software patch: the NMI engine rewrites the byte, one cheat per frame in round robin | 100 lines in the list |
| Any other address (ROM, cartridge SRAM) | Hardware patch: a comparator slot substitutes the byte on every read | 5 slots (only 1 when a DEADC0DE is used) |
| 7E000000 | Empty line | — |
| 00600000 | Pseudo-code: the game's NMI handler is not chained | — |
| DEADC0DE + AAAAAANN + code lines | Code injection: a JML at address AAAAAA, built from 4 hardware slots, jumps to 65816 code copied to $00:6A80 | 1 per list, 392 bytes |

**How a DEADC0DE works.**
- Slots 1-4 make the four bytes at the hook address read as `5C 80 6A 00`, that is `JML $006A80`.
- When the game reaches that point, it runs the custom code in the board's SRAM.
- The code saves the registers, does its writes and restores them. It then replays the game instructions that the 4-byte jump overwrote, and jumps back with its own JML.
- Because the comparison is on the full 24-bit address, the code can return through a mirror bank of the same ROM without re-triggering the patch. Wolfenstein's code, for example, hooks $00:FD15 and returns to $C0:FD15.

## The trainer

The trainer finds a game variable, such as a lives counter, through repeated comparisons. These run inside the NMI engine while the game plays, with no help from the gate array.

- **Table.**
  - Each candidate is 4 bytes: [bank, high, low, last value].
  - The table starts at $00:7800 and continues in SRAM pages $02, $04 and $06, for about 6,600 candidates in total.
  - Since 32 KB cannot hold all 128 KB of WRAM, the search slides a window over WRAM: empty slots are refilled with the next untested addresses.
- **Passes.**
  - Select+Start clears the table.
  - Select+X, Y, A and B keep the candidates whose value, compared with the last pass, is respectively the same, smaller, greater or equal, or different. Each pass then stores the new value.
- **After each pass.** The survivors are compacted to the start of each page and counted. LED 2 then reports how narrow the search is.
- **Results.**
  - Switch to the bottom position and press RESET: the POSSIBILITIES screen lists the candidates as ready-made codes.
  - In game, Select+R freezes the first candidate by rewriting a poke instruction inside the NMI engine.

## The LEDs

The two front LEDs are driven by plain bits that the 65816 writes to $08:6000. In game, LED 1 shows the cheat groups and LED 2 shows how far the trainer search has gone. Both blink according to a frame counter in the NMI engine.

**Hardware.**
- A write to $08:6000 makes the gate array assert LED_EN together with its internal write strobe.
- The 74HC32 ORs the two signals, and its rising edge, at the end of the write cycle, clocks the 74HC74.
- Data bit 0 is latched into U3A, which drives LED D4 ("LED 1" in the BIOS). Bit 1 is latched into U3B, which drives LED D3 ("LED 2"). A 1 lights the LED. On the PCB the two LEDs sit side by side, 10 mm apart; LED 2 (D3) is the one nearer the mode switch.
- The latch holds its state until the next write. Its reset input is the clock-present signal, so both LEDs go out when the console stops.
- The gate array itself never changes the LEDs. Everything they show is decided by software, so with the switch in the middle (no NMI hook) they keep whatever was last written: off, since the BIOS clears them before launching.

**Blink timing.**
- The NMI engine keeps a frame counter, `led_timer`, that runs from 0 to 32 and wraps every 33 frames.
- A **fast** blink toggles the LED at counts 16 and 32, so the LED changes state about every 16 frames: one blink every 33 frames, about 1.8 per second at 60 Hz.
- A **slow** blink toggles it at count 32 only: one blink every 66 frames, about 0.9 per second at 60 Hz.
- On a PAL console (50 frames per second) both rates are about 17% slower.
- The new LED state is written to $08:6000 just before the engine returns to the game, once per frame.

**LED 1: cheat groups.** Its mode is group A + 2 × group B, recomputed whenever Select+Up or Select+Down toggles a group. The LED is switched off at that moment so the blinking restarts from a known state.

| Groups active | LED 1 |
| --- | --- |
| None | Off (the LED keeps the off state set by the combination) |
| A only | Fast blink |
| B only | Slow blink |
| A and B | Steady on |

**LED 2: trainer.** After each trainer combination, the engine counts the candidates left in the compacted table and picks a mode.

| Candidates left | LED 2 | Meaning |
| --- | --- | --- |
| 0 | Steady on | Table empty: freshly cleared (Select+Start), or nothing matched |
| 1 | Fast blink | Found: Select+R freezes this value |
| 2 to 499, unchanged over 4 passes in a row | Slow blink | The search has converged on a few candidates; check them in the POSSIBILITIES screen |
| 500 or more, or a count that is still changing | Off | Keep searching |

LED 2 stays off until the first trainer combination of the session.

**Outside the game.** The BIOS also uses the LEDs directly:
- **Cold boot:** LED 1 lights during the Datel logo and LED 2 during the Action Replay logo, as progress indicators. Both go out at the main menu.
- **Programming screen** (A held at the end of the logos): the LEDs alternate every 3 frames until X is pressed.
- **Factory test** (A+Y at power-on): a short chase (both, LED 2, LED 1, off, one frame each) before the test game starts.

## Known BIOS bugs and quirks

Three bugs were reproduced by running the real BIOS in an emulator; the others follow from reading the code.

| Behaviour | Status |
| --- | --- |
| The game list shows one extra game, "ZOOL" (212 in v1.0U, 207 in v1.0G): a length-less record after the database's end marker is read because the index is not bounded | Confirmed in the emulator |
| Trainer list: once more than 508 candidates remain, toggling a line with index ≥ 508 acts on a different code (wrong page threshold, 700 instead of 508; index 600 reads EPROM bytes) | Confirmed in the emulator |
| Code editor: re-entering the editor on line k displays line (7k/8 + 7k) instead of k (line 1 shows line 7); saving still writes the right line | Confirmed in the emulator |
| Adding a built-in cheat never uses the 100th list line | From the code |
| Cheats transferred from the database are always put in the "always on" group | From the code |
| The mouse sensitivity routine reads the wrong variables and has no effect | From the code |
| Text wraps after 33 columns instead of 32 (only visible with over-long lines) | From the code |

The source also contains unreachable leftovers:
- an orphan menu branch;
- a "game details" screen;
- a PC-transfer routine that talks to Datel's development hardware through EPROM addresses;
- a raster-colour routine that is never called.

## Proven vs. hypothesis

The software side is settled. The inside of the gate array is inferred, and still needs a logic analyser on a real cartridge.

**Established:**

- **The BIOS source.** It reassembles with ca65/ld65, byte for byte, into both original ROMs.
- **The board wiring.** It comes from the KiCad netlist of the real PCB.
- **The register map.** It is the set of every address the BIOS writes. Datel's "Programmable Universal Adapter" firmware programs the same registers, which confirms the map independently.
- **End-to-end behaviour.** In the emulator, the real BIOS:
  - boots and launches a test game;
  - applies a WRAM cheat, a ROM patch and a DEADC0DE;
  - chains the game's NMI;
  - turns transparent in the middle position;
  - returns to the BIOS on RESET.
- **The VHDL model.** It answers that run's bus trace with no mismatch, over about 300,000 accesses per version.

**Hypotheses about the LZ95G72:**

| Id | Hypothesis |
| --- | --- |
| H-CC | Control C = 1 write-protects the board SRAM |
| H-RST | In the bottom position, reading the RESET vector switches back to the BIOS |
| H-QUAL | Substitution only happens in cartridge address space |
| H-SRAM | The board SRAM is hidden when the switch is in the middle |
| H-VID | The D4 override acts on reads of $213F only |
| — | Exact address decoding: probably one bank bit per function (BA3 LEDs, BA4 registers, BA5 Control C) |

## Sources

- [RWeick, REF1080 SNES Pro Action Replay Mk3](https://github.com/RWeick/REF1080-SNES-Pro-Action-Replay-Mk3): KiCad schematic and PCB, BIOS dumps v1.0U/v1.0G, Programmable Universal Adapter dump (GPLv3).
- [Tim Böttiger, action-replay-mk-iii](https://github.com/timboettiger/action-replay-mk-iii): manuals, UI screenshots, cheat database, DEADC0DE analysis (CC BY-NC-SA 4.0). Several of its hardware claims are wrong; the main differences are explained in [hdl/README.md](hdl/README.md).
- Fullsnes (nocash): the Pro Action Replay pages on I/O ports and code formats.
- Project files in this directory:
  - [src/](src/) and [assets/](assets/): the ca65 source;
  - [hdl/](hdl/): the VHDL model;
  - [tools/emu/](tools/emu/): the emulator and its checks;
  - [schematic/](schematic/): the annotated schematic and the block diagram.
