# Programmable Universal Adapter v1.0 — firmware source

The **Programmable Universal Adapter** (PUA) is a Datel region adapter for the SNES. Its firmware
(`Programmable Universal Adapter v1.0.bin` in RWeick's REF1080 repository, 128 KB, MD5
`2a24a263e6057e35901ad2458e1b3230`) is dated **6 July 1994** and signed D.P. Barwin. It drives
the **same LZ95G72 registers** as the Pro Action Replay MK3, a year before the MK3 BIOS
(19 July 1995).

Its job: start an imported game on any console. It reads the game header, looks the game up
in a small database of 39 games, and programs the comparators with the patches of that game
(region-check removal, forced 50/60 Hz flag, or a small code injection). A game that is not in
the database is started with the **other** region reported in `$213F`. A manual menu lets the
user choose the region and type up to 7 raw comparator codes ("ACCESS CODE 01-07").

This folder holds a ca65 source that rebuilds the EPROM byte for byte.

## Files

| File | Contents |
|---|---|
| `build.py` | Assembles `src/` with ca65 + ld65 into `build/pua.sfc` and checks the MD5. |
| `GAMES_TO_VERIFY.md` | The 18 patched games to check against their ROMs (title, checksum, patches, procedure). |
| `check_pua.py` | Runs the firmware in the project emulator (`tools/emu`) with the test cartridge, 4 scenarios (see below). |
| `src/pua.inc` | Constants, DP variables, database macros. Includes `snes_regs.inc` and `par_regs.inc` from `src/include` (MK3 source, on the include path). |
| `src/database.s` | Game database ($00:8000-82C2), one `GAME` record per game with its patches. |
| `src/boot.s` | Reset, copy to WRAM, header read and checksum, video init, boot dispatch, credits screen. |
| `src/menu.s` | Manual menu: cartridge type, access codes (hexadecimal keypad editor), hidden header screen. |
| `src/launch.s` | Database lookup, record application, code injection, mosaic effects, launch and trampoline. |
| `src/menu_engine.s` | Menu engine (selection bar, joypad, dispatch to the item handlers). |
| `src/slots.s` | Comparator programming. |
| `src/video.s` | VBlank, joypad, palette, tilemaps, font upload, text output, ASCII-to-glyph table. |
| `src/data.s` | Credits texts, font (1 bpp, shown as binary), palette. |
| `src/header.s` | ROM date, "DAMON BARWIN" title, vectors ($FFB0-$FFFF). |
| `src/pua.cfg` | ld65 memory map. |
| `../tools/pua_emit.py` | Generator of the first version of the source (flow trace + naming tables). Kept for provenance; it refuses to write into `pua/`. |

```
python pua/build.py          # -> "PUA v1.0: build/pua.sfc  md5 2a24a263...  IDENTICAL to the original ROM"
python pua/check_pua.py      # emulator scenarios (needs build/testcart.sfc: python tools/validate.py)
```

The source follows the conventions of the MK3 source: `.p816`, `.smart -`, explicit `z:`/`a:`/`f:`
operand sizes, `.a8/.a16/.i8/.i16` where the register sizes change, `.org` for the code that runs
from WRAM, named labels only, routine headers, constants instead of magic numbers.
Unreachable code keeps the prefix `dead_`.

## ROM layout

| CPU address | File offset | Contents |
|---|---|---|
| `$00:8000-82C2` | `0x0000-0x02C2` | Game database (39 records), then `$FF` |
| `$00:82C3-DFFF` | | `$FF` fill |
| `$00:E000-F80D` | `0x6000-0x780D` | Code and data, copied to `$7E:E000` at reset |
| `$00:FFB0` | `0x7FB0` | `"06/07/94"`, 0 (printed on the credits screen) |
| `$00:FFC0` | `0x7FC0` | `"DAMON BARWIN    "` (no real SNES header, no checksum) |
| `$00:FFFC` | `0x7FFC` | RESET = `$E000`; `$FFFE` (IRQ/BRK) = `$0000`; every other vector `$FFFF` |
| banks 1-3 | `0x8000-0x1FFFF` | `$FF` (unused) |

LoROM, only bank 0 is used (32 KB of the 128 KB EPROM). The last string of the code area,
`"THIS IS THE START OF THE END"`, is never referenced.

## How it works

### 1. Boot (`boot.s`)

1. **Reset** in emulation mode: NMI and DMA off, APU ports cleared, screen off; native mode,
   D = `$0100` (DP in WRAM `$0100-01FF`), S = `$00FF`, B = 0.
   The firmware never enables NMI or IRQ.
2. **Copy to WRAM.** `$E000-$FFFF` is copied to `$7E:E000` and execution continues at
   `$7E:E046` (`jml`). This is needed because the next step hides the EPROM.
3. **Header and checksum, Control A bit 4** (from WRAM):
   - `Control A ($10:001C) = $10`: the game ROM answers instead of the EPROM;
   - the 64-byte game header `$00:FFC0-FFFF` is copied to `$7E:8000`;
   - `game_checksum` = 16-bit sum of the words of `$00:8000-FFFD` of the game, with a single
     `clc` (each carry is added into the next word);
   - `Control A = $00`: the EPROM answers again, and the code jumps back to `$00:E08B`.
4. **Video init**: PPU registers cleared, mode 1, BG1 = text (map `$4000`), BG2 = selection bar
   (map `$4400`), 90-glyph 1 bpp font expanded to 4 bpp at VRAM `$0000`, palette, joypad auto-read.
   The comparator image `slot_shadow` (DP `$2E`, 7 x 4 bytes) is cleared.
5. **Region detection**: `$213F` bit 4 (1 = 50 Hz console) is read with Control A = 0, i.e.
   without forcing. `video_mode` = `$80` (PAL) on a 50 Hz console, `$40` (NTSC) on a 60 Hz one.
6. **Dispatch on the buttons held at power-on**:
   - **R**: credits screen (programming D.P. Barwin, hardware C.R. Harding, design W.H. Beckett,
     D.P. Barwin, M.J. Connors, C.R. Harding, support M. Wallace, T.A. Foster), ROM date, and two
     sums of the PUA EPROM itself (`$8000-$DFFD` and `$E000-$FDFD`); B goes on with step 7;
   - **Select**: manual menu (see below);
   - otherwise: automatic launch.

### 2. Database lookup (`launch.s`, `db_lookup`)

For each record from `$00:8000`, the 10 title bytes are compared with `$FFC0-$FFC9` of the game
(the copy at `$7E:8000`), then the checksum word with `game_checksum`. The search stops at a
record whose title is all `$FF` (the fill after the last record).

- **Found**: `apply_record` fills `slot_shadow` from the entries, `video_mode` is left at the console
  region unless an entry forces it.
- **Not found**: `video_mode` is **inverted** (NTSC <-> PAL), since the game is assumed to be an
  import; `slot_shadow` stays at zero.

`apply_record` walks the entries:

| Entry | Effect |
|---|---|
| `FF FF FF FD` | `video_mode = $40`: `$213F` bit 4 will read 0 (60 Hz) |
| `FF FF FF FE` | `video_mode = $80`: `$213F` bit 4 will read 1 (50 Hz) |
| `FF FF FF FF` | ignored |
| bank `7E`/`7F` | code injection (below) |
| anything else | `[bank, mid, lo, value]` copied to the next slot |

The slots left over are filled with `$FF` (address `$FF:FFFF`, value `$FF`).

**Code injection.** The first entry is `[dest bank, dest hi, dest lo, n]` with a WRAM destination,
the second `[hook bank, hook hi, hook lo, unused]`, then the code bytes, `n` being the number of
4-byte entries of the injection (header included). Slots 0-3 receive the 4 bytes of
`JML dest` at `hook..hook+3`; `$300` bytes from the first code byte are copied to `dest`
(whatever the code length); the remaining entries go on in slot 4. Slots 0-3 are written
directly, so the injection only works as the first entry of a record. Only *Boxing Legends of
the Ring* uses it: the code at `$7F:F9A0` clamps an index to `$25` before
`tay / lda $DECB,y` (the 4 bytes presumably overwritten at `$80:DBBC`), then returns with
`jml $80DBC0`.

### 3. Comparator programming (`slots.s`, `program_slots`)

Before writing, each slot whose bank is `$7E`/`$7F`, or whose 4 bytes are `00000000`, is set to
`$FFFFFF`/`$FF`. The zero test has an off-by-one error: it reads bytes 1 to 4 of the slot, byte 4
being the bank of the next slot (or `$4A`, cleared at boot, after slot 6), so a zero slot followed
by a slot with a non-zero bank is kept at `00000000`. In the automatic mode this never happens
(unused slots are already `$FF`); it can happen with codes typed in the manual menu.

The 7 slots are then written **from the MSB down to the DTA byte**: `$10:0003, 0002, 0001, 0000`,
then `$10:0007 ... 0004`, and so on up to slot 6. The MK3 BIOS writes them in the opposite order.

### 4. Launch (`launch.s`, `launch_game`)

1. The 17-byte trampoline is copied to `$00:0164` (`tramp_buf`, through a long pointer).
2. `program_slots`.
3. `Control A = video_mode` (`$40` or `$80`, bit 4 = 0: the EPROM still answers).
4. `$20:6000 = 0` (Control C) and `$30:6000 = 0`.
5. `sei`, screen cleared, `$0194 = $5742` ("BW", never read; the MK3 writes its warm-boot magic
   `$ABCD` at the same DP offset), D = 0, B = 0, screen off.
6. `jml $000164`: the trampoline writes **Control B (`$10:003C`) = 1**, switches to emulation mode
   and does `jmp ($FFFC)`, which now reads the game's RESET vector.

### 5. Manual menu (`menu.s`, `menu_engine.s`)

Title, "USE JAP/USA CARTRIDGE" or "USE UK/EURO CARTRIDGE" (from `video_mode`), copyright, and
9 items selected with Up/Down and B, Select or Start:

- **CARTRIDGE TYPE** toggles `video_mode`. Holding **A+X+L+R** on it first shows a hidden screen
  with the game title, its 10 first header bytes in hexadecimal and the checksum (low byte first):
  exactly the key of a database record. This is how the database entries were made.
- **EXIT TO GAME** launches with the codes of `slot_shadow` (no database lookup, no region inversion).
- **ACCESS CODE 01-07** edit slots 0-6 as 8 hexadecimal digits `BBMMLLVV` with an on-screen
  keypad: D-pad on the keypad, B enters a digit, Y/A move the digit cursor, X returns.

The codes are lost at power-off: the firmware never uses the board SRAM.

### Shared code with the MK3 BIOS

The PUA is clearly the code base of the MK3 BIOS. Same DP layout and names (`font_select` at
`$93` with the `$35` "glyph table in WRAM" path that is never taken, the launch magic at `$94`),
same blank tile `$59`, same text control characters (`$0D` CR, `$0A` LF, `$0B` up), same
`put_char` bug (the column wraps after 33 cells on a 32-cell row), same header read from WRAM
with Control A = `$10`, same WRAM trampoline (Control B, `sec/xce`, `jmp ($FFFC)`). The MK3
copies a small trampoline to `$7E:8000`, where the PUA puts its header copy.

### Quirks and dead code

- Dead routines kept in the source: screen flash, BCD helpers, a copy of `$00:8000-FFFF` to
  WRAM, BG1/BG2 scroll by 8 lines, get/set a digit of a 32-bit code (an earlier code editor),
  a tile test pattern, and a few unreachable `jmp`/`bra`.
- `boot_rom` clears 32 bytes from `slot_shadow` (4 more than the 28 needed).
- `enter_digit` sets a text position that is never used.
- `set_text_pos` supports 128-cell rows (`text_layout = $7777`), never enabled.

## Game database

Record: `title[10]` (= `$FFC0-$FFC9`), `checksum[2]` (little endian), `count[1]`,
`count` x `[bank, mid, lo, value]`. Only bits 2:0 of `count` are used to skip a record.
In `database.s`: `GAME title, checksum, count` then `PATCH addr, value`, `FORCE_NTSC`, `FORCE_PAL`,
`INJECT dest, n, hook` (+ code), and `DB_END`.

The interpretation of each patched byte is still a guess based on its value. The 18 patched games and the procedure to check them against their ROMs are in `GAMES_TO_VERIFY.md`.

The game ROMs were not available, so the meaning of each patched byte is only inferred from
its value: `$80` is the BRA opcode (most likely a conditional branch after a region test made
unconditional), `$60`/`$6B` are RTS/RTL (a routine skipped), `$F0` is BEQ, `$00`/`$01`/`$19`
are probably operands (for instance a branch displacement set to 0). Names marked "(?)" are
uncertain identifications.

Summary: 19 games are only forced to NTSC (60 Hz), 2 to PAL (*NHL '94*, *Wolfenstein 3D*),
17 are patched in ROM (one of them, *Super Game Boy*, also forced to NTSC) and 1 uses a code
injection.

| # | Title ($FFC0) | Game | Checksum | Entries |
|---|---|---|---|---|
| 1 | `Street Fig` | Street Fighter II Turbo (?) | $88CB | force NTSC |
| 2 | `STRIKER   ` | Striker | $AF41 | $00B518 ← $80; $00BB6E ← $00 |
| 3 | `ﾅｲｼﾞｪﾙ ﾏﾝｾ` | Nigel Mansell F-1 Challenge (Japan) | $74D3 | $1FA1C1 ← $80 |
| 4 | `WORLD SOCC` | World Soccer (?) | $241B | $009AB1 ← $00; $00B5C9 ← $80 |
| 5 | `PLOK      ` | Plok | $A495 | force NTSC |
| 6 | `TOP GEAR 2` | Top Gear 2 | $3188 | $008A3D ← $01; $01F805 ← $80 |
| 7 | `MEGAMAN X ` | Mega Man X | $292D | $80855B ← $80; $809B96 ← $80 |
| 8 | `Secret of ` | Secret of Mana | $03F6 | force NTSC |
| 9 | `Aero the A` | Aero the Acro-Bat | $D456 | $84A3AC ← $01 |
| 10 | `CLAY FIGHT` | Clay Fighter | $6CED | force NTSC |
| 11 | `ActRaiser-` | ActRaiser 2 | $2923 | $82B0A7 ← $80 |
| 12 | `WORLD SOCC` | World Soccer (other version) (?) | $226A | force NTSC |
| 13 | `Jﾘｰｸﾞｻｯｶｰ ` | J.League Soccer (Japan) | $1139 | force NTSC |
| 14 | `JURASSIC P` | Jurassic Park | $403F | force NTSC |
| 15 | `BOXING LEG` | Boxing Legends of the Ring | $6179 | code injection: JML $7FF9A0 at $80DBBC (16 bytes of code) |
| 16 | `ROCK N' RO` | Rock n' Roll Racing | $2C11 | force NTSC |
| 17 | `twinbee   ` | Pop'n TwinBee | $9887 | force NTSC |
| 18 | `GANBARE GO` | Ganbare Goemon | $71F5 | force NTSC |
| 19 | `METAL MARI` | Metal Marines | $EC2B | force NTSC |
| 20 | `NHL '94   ` | NHL '94 | $3118 | force PAL |
| 21 | `WOLFENSTEI` | Wolfenstein 3D | $6776 | force PAL |
| 22 | `MANSELL   ` | Nigel Mansell's World Championship | $7EB3 | $1FA1F3 ← $60 |
| 23 | `TOP GEAR 2` | Top Gear 2 (other version) | $63F6 | $81F840 ← $60 |
| 24 | `R-TYPE 3  ` | R-Type III | $CBBD | force NTSC |
| 25 | `LETHAL ENF` | Lethal Enforcers | $DCED | force NTSC |
| 26 | `Super Metr` | Super Metroid | $B09F | force NTSC |
| 27 | `SeikenDens` | Seiken Densetsu 2 (Japan) | $B866 | force NTSC |
| 28 | `ｿｳｺｳｷﾍｲ ﾎﾞ` | Soukou Kihei Votoms (Japan) | $8626 | force NTSC |
| 29 | `TOP RACER ` | Top Racer (Top Gear, Japan) | $773D | $81F838 ← $80 |
| 30 | `stng      ` | Star Trek: The Next Generation (?) | $39AB | force NTSC |
| 31 | `GOOF TROOP` | Goof Troop | $2E6D | force NTSC |
| 32 | `MEGAMAN SO` | Mega Man Soccer | $BE98 | force NTSC |
| 33 | `WORLD CUP ` | World Cup USA 94 (?) | $F410 | $82B702 ← $80; $809B83 ← $00 |
| 34 | `ART OF FIG` | Art of Fighting | $846F | $C01599 ← $F0 |
| 35 | `KNIGHTS OF` | Knights of the Round | $586E | $809280 ← $80 |
| 36 | `CLAYMATES ` | Claymates | $FFAE | $CC8353 ← $80 |
| 37 | `DARK WATER` | The Pirates of Dark Water | $2D6E | $83C7A3 ← $6B |
| 38 | `Super GAME` | Super Game Boy | $1294 | $0082A3 ← $19; force NTSC |
| 39 | `MANSELL   ` | Nigel Mansell's World Championship (other version) | $169C | $1FA338 ← $80 |

## What it tells us about the LZ95G72

The PUA is a second, independent firmware for the same chip. Its register usage, compared with
the model in `hdl/README.md`:

| Register | PUA usage | Consequence for the model |
|---|---|---|
| Slots `$10:0000-001B` | All 7 slots written, MSB first, DTA last; unused slots parked at `$FF:FFFF` ← `$FF`. | Slots 5 and 6 are ordinary comparators: the MK3 reserves them for its NMI hook by convention only. See the notes on the write order and on zero slots below. |
| Control A `$10:001C` | `$10` (header read, from WRAM), `$00`, then `$40` or `$80` at launch. Never another value, never `$10:001D-1F`. | Only bits 4, 6 and 7 are used, as in the MK3. Confirms bit 4 = whole game ROM visible: the PUA reads not only the header but the whole `$00:8000-FFFD` with bit 4 set. |
| Control B `$10:003C` | `$01` once, from the WRAM trampoline, just before `jmp ($FFFC)`. | Same as the MK3. |
| `$20:6000` | `$00` once at launch. | Same as the MK3 (Control C = 0). The PUA never writes 1: [H-CC] is not tested. |
| `$30:6000` | `$00` once at launch, right after `$20:6000`. | See below. |
| LEDs `$08:6000`, SRAM | Never accessed. | The PUA needs neither (no NMI engine, no cheat list). |

**`$30:6000` [H-30].** The PUA writes 0 to `$20:6000` and to `$30:6000` together. This fits [H-30]
(Control C decoded on BA5 only, so `$30:6000` is a mirror), and suggests that the 1994 firmware
did not rely on a single decoding of Control C (two board or chip revisions, or plain caution).
It also gives a constraint on the partial decoding suggested in `hdl/README.md`
(BA3 = LEDs, BA4 = registers, BA5 = Control C): `$30:6000` has BA4 = 1. If the register block
were decoded on BA4 and the low address lines only, this write would land on **slot 0's DTA
byte** (`$10:0000`), after `program_slots`. For *Boxing Legends* slot 0 holds the `JML` opcode
`$5C` of the code injection, which would become `$00` (BRK). So the register block must also
decode BA5 = 0 or the `$6000` address range (A13/A14), and only Control C should respond to
`$30:6000`.

**Order of the slot bytes.** The PUA writes MSB, MID, LSB, DTA; the MK3 writes DTA, LSB, MID, MSB.
Both work on the same chip, so the slot bytes are independent latches: there is no commit on
a particular byte, no shift register. All writes happen in BIOS mode (Control B = 0), when the
comparators are inactive, so the transient half-written states do not matter. This agrees
with the model.

**Zero slots [H-QUAL].** The PUA does not leave unused slots at `00000000` as the MK3 does: it
fills them with `$FF:FFFF` ← `$FF`, and `program_slots` also turns any `00000000` slot into
that value. It equally disables slots whose bank is `$7E`/`$7F`, which shows that Datel knew
that a comparator cannot patch WRAM, as [H-QUAL] says. The 1994 firmware therefore did not
rely on a zero slot being harmless, whereas the 1995 MK3 does. This neither confirms nor
contradicts [H-QUAL]: it may be caution, or a difference between chip revisions. Note that the
off-by-one error described above can still leave a zero slot active, and that `$FF:FFFF` is in
cartridge space, so a game reading it would get `$FF` (normally harmless: it is usually a padding
byte or part of the last vector).

**[H-VID].** The whole purpose of the PUA relies on Control A bits 7:6 forcing bit 4 of `$213F`
for the game: a game not in the database gets the opposite region, a database entry can force
either one. The PUA reads the real console region at boot with Control A = 0, so 00 means
"no forcing", as modelled. Note that `$213F` bit 4 is only the 50/60 Hz flag read by software:
the video timing of the console does not change.

**Other hypotheses.** The PUA has no warm-boot path (it always reads the header again), no NMI
and no switch handling, so it says nothing about [H-RST], [H-CC], [H-SRAM] or [H-CIC].

### Emulator check (`check_pua.py`)

The firmware runs unchanged on the board model of `tools/emu/snes.py` (switch UP), with the
test cartridge:

1. **Unknown game, NTSC console**: header copied with Control A = `$10`, checksum correct,
   Control A written `$10`, `$00`, `$80`; 7 slots `$FFFFFF`/`$FF`, written MSB first; `$20:6000` and
   `$30:6000` = 0; Control B last; the game runs, its NMI is called, `$213F` bit 4 reads 1.
2. **Unknown game, PAL console**: Control A = `$40`, `$213F` bit 4 reads 0.
3. **Test cartridge added to a copy of the database** (injection + ROM patch + `FORCE_NTSC`):
   slots 0-3 = `JML $7FF000` over the hook, slot 4 = the patch, code copied to `$7F:F000`;
   in the game the patched byte is read, the injected code runs and replays the overwritten
   instructions, `$213F` reads 60 Hz on the PAL console.
4. **Manual menu** (Select held), codes placed in `slot_shadow`, EXIT TO GAME: the bank 7E slot is
   disabled, the zero slot followed by a non-zero bank is kept (off-by-one), the code is applied.

All checks pass with no bus conflict: the board model behaves consistently with this second
firmware. Scenario 4 also shows that the zero slot left by the off-by-one error is harmless
under [H-QUAL].
