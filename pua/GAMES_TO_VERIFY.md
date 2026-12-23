# PUA patch database: games to verify with their ROMs

The Programmable Universal Adapter v1.0 firmware patches 18 of the 39 games in its database. For 17 of them it changes ROM bytes; for one (Boxing Legends) it injects code.
The meaning of each patched byte was inferred from its value alone, so each patch has to be checked against the game's ROM; see `src/database.s` for the source.

## How to check a game

1. **Find the right revision.** The firmware identifies a game by:
   - its title: the first 10 bytes of the header at `$FFC0`;
   - its checksum: the 16-bit sum of all words in `$00:8000-FFFD`, as the CPU reads them in bank $00, carries propagated.
   A ROM is the right revision only if both match the values below. `pua/check_pua.py` can compute the checksum the same way.
2. **Disassemble around each patched address**, read in the bank given, and note what the original byte was.
3. **Explain why the new value bypasses the check.** It is usually a region (50/60 Hz or `$213F`) or lockout check, and `$80` usually turns a conditional branch into `BRA`.
4. **Update the comment of the record** in `src/database.s`, and the table in `README.md`.

## Games with ROM patches or code injection

| # | Header title | Game (identification) | Checksum | Patches (address <- value: current interpretation) | Status |
| --- | --- | --- | --- | --- | --- |
| 2 | `STRIKER   ` | Striker | `$AF41` | `00B518` <- `$80`: BRA opcode? (branch made unconditional)<br>`00BB6E` <- `$00`: operand byte (zero branch displacement?) | to verify |
| 3 | `ﾅｲｼﾞｪﾙ ﾏﾝｾ` | Nigel Mansell F-1 Challenge (Japan) | `$74D3` | `1FA1C1` <- `$80`: BRA opcode? (branch made unconditional) | to verify |
| 4 | `WORLD SOCC` | World Soccer (?) | `$241B` | `009AB1` <- `$00`: operand byte (zero branch displacement?)<br>`00B5C9` <- `$80`: BRA opcode? (branch made unconditional) | to verify |
| 6 | `TOP GEAR 2` | Top Gear 2 | `$3188` | `008A3D` <- `$01`: operand byte<br>`01F805` <- `$80`: BRA opcode? (branch made unconditional) | to verify |
| 7 | `MEGAMAN X ` | Mega Man X | `$292D` | `80855B` <- `$80`: BRA opcode? (branch made unconditional)<br>`809B96` <- `$80`: BRA opcode? (branch made unconditional) | to verify |
| 9 | `Aero the A` | Aero the Acro-Bat | `$D456` | `84A3AC` <- `$01`: operand byte | to verify |
| 11 | `ActRaiser-` | ActRaiser 2 | `$2923` | `82B0A7` <- `$80`: BRA opcode? (branch made unconditional) | to verify |
| 15 | `BOXING LEG` | Boxing Legends of the Ring | `$6179` | code injection: JML `$7FF9A0` over `80DBBC`-`+3` | to verify |
| 22 | `MANSELL   ` | Nigel Mansell's World Championship | `$7EB3` | `1FA1F3` <- `$60`: RTS opcode? (routine skipped) | to verify |
| 23 | `TOP GEAR 2` | Top Gear 2 (other version) | `$63F6` | `81F840` <- `$60`: RTS opcode? (routine skipped) | to verify |
| 29 | `TOP RACER ` | Top Racer (Top Gear, Japan) | `$773D` | `81F838` <- `$80`: BRA opcode? (branch made unconditional) | to verify |
| 33 | `WORLD CUP ` | World Cup USA 94 (?) | `$F410` | `82B702` <- `$80`: BRA opcode? (branch made unconditional)<br>`809B83` <- `$00`: operand byte (zero branch displacement?) | to verify |
| 34 | `ART OF FIG` | Art of Fighting | `$846F` | `C01599` <- `$F0`: BEQ opcode? (condition inverted) | to verify |
| 35 | `KNIGHTS OF` | Knights of the Round | `$586E` | `809280` <- `$80`: BRA opcode? (branch made unconditional) | to verify |
| 36 | `CLAYMATES ` | Claymates | `$FFAE` | `CC8353` <- `$80`: BRA opcode? (branch made unconditional) | to verify |
| 37 | `DARK WATER` | The Pirates of Dark Water | `$2D6E` | `83C7A3` <- `$6B`: RTL opcode? (routine skipped) | to verify |
| 38 | `Super GAME` | Super Game Boy | `$1294` | `0082A3` <- `$19`: operand byte<br>also forces NTSC | to verify |
| 39 | `MANSELL   ` | Nigel Mansell's World Championship (other version) | `$169C` | `1FA338` <- `$80`: BRA opcode? (branch made unconditional) | to verify |

## Games that are only region-forced (no ROM needed)

These records do not change any ROM byte. Their effect is fully known, so they need no ROM.

| # | Header title | Game | Checksum | Forced video |
| --- | --- | --- | --- | --- |
| 1 | `Street Fig` | Street Fighter II Turbo (?) | `$88CB` | NTSC |
| 5 | `PLOK      ` | Plok | `$A495` | NTSC |
| 8 | `Secret of ` | Secret of Mana | `$03F6` | NTSC |
| 10 | `CLAY FIGHT` | Clay Fighter | `$6CED` | NTSC |
| 12 | `WORLD SOCC` | World Soccer (other version) (?) | `$226A` | NTSC |
| 13 | `Jﾘｰｸﾞｻｯｶｰ ` | J.League Soccer (Japan) | `$1139` | NTSC |
| 14 | `JURASSIC P` | Jurassic Park | `$403F` | NTSC |
| 16 | `ROCK N' RO` | Rock n' Roll Racing | `$2C11` | NTSC |
| 17 | `twinbee   ` | Pop'n TwinBee | `$9887` | NTSC |
| 18 | `GANBARE GO` | Ganbare Goemon | `$71F5` | NTSC |
| 19 | `METAL MARI` | Metal Marines | `$EC2B` | NTSC |
| 20 | `NHL '94   ` | NHL '94 | `$3118` | PAL |
| 21 | `WOLFENSTEI` | Wolfenstein 3D | `$6776` | PAL |
| 24 | `R-TYPE 3  ` | R-Type III | `$CBBD` | NTSC |
| 25 | `LETHAL ENF` | Lethal Enforcers | `$DCED` | NTSC |
| 26 | `Super Metr` | Super Metroid | `$B09F` | NTSC |
| 27 | `SeikenDens` | Seiken Densetsu 2 (Japan) | `$B866` | NTSC |
| 28 | `ｿｳｺｳｷﾍｲ ﾎﾞ` | Soukou Kihei Votoms (Japan) | `$8626` | NTSC |
| 30 | `stng      ` | Star Trek: The Next Generation (?) | `$39AB` | NTSC |
| 31 | `GOOF TROOP` | Goof Troop | `$2E6D` | NTSC |
| 32 | `MEGAMAN SO` | Mega Man Soccer | `$BE98` | NTSC |
