; pua.inc — constants, DP variables and macros of the Programmable Universal Adapter firmware
; Included by every compilation unit. The SNES and LZ95G72 register names come from the
; MK3 source (src/include, on the include path; see pua/build.py).
.p816
.smart -

.include "snes_regs.inc"
.include "par_regs.inc"

; ---- LZ95G72 (see hdl/README.md) ---------------------------------------------
PAR_CTRL_C_MIRROR = $306000	; Written with 0 next to PAR_CTRL_C at launch [H-30]; the MK3 BIOS never writes it
CTRL_A_BIOS = $00	; PAR_CTRL_A: EPROM visible, no video forcing
CTRL_A_GAME_ROM = $10	; PAR_CTRL_A bit 4: game ROM visible (header read from WRAM)
CTRL_A_NTSC = $40	; PAR_CTRL_A bits 7:6 = 01: $213F bit 4 reads 0 (60 Hz console) [H-VID]
CTRL_A_PAL = $80	; PAR_CTRL_A bits 7:6 = 10: $213F bit 4 reads 1 (50 Hz console) [H-VID]
CTRL_B_GAME = $01	; PAR_CTRL_B: game mode, the EPROM disappears
SLOT_COUNT = 7	; comparators $10:0000-$10:001B
SLOT_SIZE = 4	; [DTA, LSB, MID, MSB] in the chip, [bank, mid, lo, value] in slot_shadow

; ---- memory ---------------------------------------------------------------------
DP_BASE = $0100	; direct page (WRAM $00:0100-01FF)
STACK_TOP = $00FF	; stack (WRAM $00:0000-00FF)
WRAM_MIRROR = $7E0000	; offset of the WRAM copy of the code: $00:E000-FFFF -> $7E:E000-FFFF
PUA_CODE_SIZE = $2000	; bytes copied to WRAM at reset ($E000-$FFFF)
hdr_buf = $7E8000	; copy of the game header ($FFC0-$FFFF)
GAME_HEADER = $00FFC0	; game header in the cartridge ROM
GAME_HEADER_SIZE = $40
LOROM_START = $8000	; start of the ROM area of bank 0
WRAM_BANK_LO = $7E	; banks of the WRAM: never patched by a comparator
WRAM_BANK_HI = $7F

; ---- game database (database.s) -------------------------------------------------
; Record: title[10] (= game header $FFC0-$FFC9), checksum[2], count[1], count x entry[4].
; Entry: [bank, mid, lo, value] = comparator image, or a pseudo-address below.
GAME_TITLE_LEN = 10
REC_CHECKSUM = 10	; offset of the checksum word
REC_COUNT = 12	; offset of the entry count
REC_COUNT_MASK = $07	; only bits 2:0 are used to skip a record
REC_ENTRIES = 13	; offset of the first entry
PSEUDO_NTSC = $FFFFFFFD	; entry: video_mode = CTRL_A_NTSC
PSEUDO_PAL = $FFFFFFFE	; entry: video_mode = CTRL_A_PAL
PSEUDO_UNUSED = $FFFFFFFF	; entry: skipped
; Code injection (first entry with a bank 7E/7F address):
;   entry 0 = [dest bank, dest hi, dest lo, number of entries of the injection]
;   entry 1 = [hook bank, hook hi, hook lo, unused]
;   entries 2.. = code bytes, copied to the WRAM destination
; Slots 0-3 receive "JML dest" at hook..hook+3.
INJ_DEST_BANK = REC_ENTRIES	; destination (WRAM) bank, high and low bytes
INJ_GROUPS = REC_ENTRIES + 3	; number of 4-byte entries used by the injection (header included)
INJ_HOOK_BANK = REC_ENTRIES + 4	; hook address: bank, then mid at +1 and lo at +2
INJ_HOOK_MID = REC_ENTRIES + 5
INJ_CODE = REC_ENTRIES + 8	; first code byte
INJ_COPY_SIZE = $0300	; bytes always copied, whatever the code length
OP_JML = $5C	; JML long opcode

; One game record: title (10 characters or a {byte list}), checksum, entry count
.macro GAME title, checksum, count
	.local start
start:
	.byte title
	.assert * - start = GAME_TITLE_LEN, error, "a game title must be 10 bytes"
	.word checksum
	.byte count
.endmacro

; ROM patch: the game reads value at addr (24-bit)
.macro PATCH addr, value
	.byte ^(addr), >(addr), <(addr), value
.endmacro

; $213F bit 4 forced to the given region (pseudo-addresses $FFFFFFFD/$FFFFFFFE)
.macro FORCE_NTSC
	.byte $FF, $FF, $FF, <PSEUDO_NTSC
.endmacro

.macro FORCE_PAL
	.byte $FF, $FF, $FF, <PSEUDO_PAL
.endmacro

; Code injection header: code copied to dest (WRAM), JML dest written over hook..hook+3.
; groups = number of 4-byte entries of the injection, the 2 header entries included.
.macro INJECT dest, groups, hook
	.byte ^(dest), >(dest), <(dest), groups
	.byte ^(hook), >(hook), <(hook), $00
.endmacro

; End of the database: a title of ten $FF bytes (the rest of the area is $FF fill)
.macro DB_END
	.res GAME_TITLE_LEN, $FF
.endmacro

; ---- launch -------------------------------------------------------------------------
LAUNCH_MAGIC = $5742	; "BW" written to warm_magic (MK3: $ABCD at the same DP offset)

; ---- joypad ($4218/$4219 word) ------------------------------------------------------
JOY_B = $8000
JOY_Y = $4000
JOY_SELECT = $2000
JOY_START = $1000
JOY_UP = $0800
JOY_DOWN = $0400
JOY_LEFT = $0200
JOY_RIGHT = $0100
JOY_A = $0080
JOY_X = $0040
JOY_L = $0020
JOY_R = $0010

; ---- PPU ------------------------------------------------------------------------------
INIDISP_BLANK = $80	; forced blank
INIDISP_DARK = $00	; display on, brightness 0
INIDISP_FULL = $0F	; display on, full brightness
NMITIMEN_AUTOJOY = $01	; joypad auto-read only (no NMI: the firmware polls $4212)
BGMODE_1 = $01
TM_BG1 = $01
TM_BG2 = $02
VMAIN_INC_HIGH = $80	; VRAM address incremented after a write to $2119
COLDATA_BGR = $E0	; COLDATA: all three planes, intensity in bits 4:0
MOSAIC_BG1 = $01
MOSAIC_BG2 = $02
STAT78_PAL = $10	; STAT78 ($213F) bit 4: 50 Hz console
VRAM_BG1_MAP = $4000	; text layer (BG1SC = $40)
VRAM_BG2_MAP = $4400	; selection bar layer (BG2SC = $44)
TILEMAP_WORDS = $0400	; 32 x 32 entries
BLANK_TILE = $0059	; glyph $59 = space
BACKDROP_BLACK = $0000
BACKDROP_BLUE = $1C00	; BGR555: blue 7
PALETTE_SIZE = $0102	; bytes loaded into CGRAM (8 palettes of 16 colours + 1 word)
FONT_SIZE = 90 * 8	; 90 glyphs, 1 bit per pixel (bitplane 0 only)

; ---- text -------------------------------------------------------------------------------
; Text position word: column in the high byte, row in the low byte
.define TEXT_POS(col, row) (((col) << 8) | (row))
TEXT_ROWS = 32
TEXT_COLUMNS = 32
TEXT_LAYOUT_WIDE = $7777	; text_layout value for 128-cell rows (never used)
CHARS_PER_FRAME = 25	; print_string waits for VBlank every 25 characters
FONT_IN_WRAM = $35	; font_select value: glyph table read from the WRAM copy (never used)
; Tilemap attributes (high byte = palette number x 4): colour 1 of the palette
ATTR_WHITE = $0400	; palette 1: $7FFF
ATTR_DKGREEN = $0800	; palette 2: $01E0
ATTR_RED = $1400	; palette 5: $001C
ATTR_GREEN = $1800	; palette 6: $0380
ATTR_VIOLET = $1C00	; palette 7: $7C7B
; Control characters of put_char
TXT_END = $00	; end of string (print_string)
TXT_WHITE = $01	; text_attr = ATTR_WHITE
TXT_RED = $02	; text_attr = ATTR_RED
TXT_GREEN = $03	; text_attr = ATTR_GREEN
TXT_VIOLET = $04	; text_attr = ATTR_VIOLET
TXT_DKGREEN = $05	; text_attr = ATTR_DKGREEN
TXT_WAIT = $09	; wait for one VBlank
TXT_LF = $0A	; next row (wraps from 31 to 0)
TXT_UP = $0B	; previous row (wraps from 0 to 31)
TXT_CR = $0D	; column 0 of the current row

; ---- menus ---------------------------------------------------------------------------------
; Menu structure: [title pos:2][count:2][first item pos:2][count x handler:2]
;                 [title: MENU_TITLE_SIZE bytes][item lines, ended by TXT_END]
MENU_TITLE_POS = 0
MENU_COUNT = 2
MENU_FIRST = 4
MENU_HANDLERS = 6
MENU_TITLE_SIZE = 34	; the item text is always read 34 bytes after the title
MENU_REDRAW = $2020	; menu_draw_mode: draw the whole menu ("  ")
MENU_NO_REDRAW = $4442	; menu_draw_mode: only move the bar ("BD")
MENU_REPEAT_DELAY = 6	; frames between two cursor moves
CODE_DIGITS = 8	; hexadecimal digits of an access code
KEYPAD_COL = 9	; hexadecimal keypad: first column ...
KEYPAD_ROW0 = 19	; ... row of 0-7 ...
KEYPAD_ROW1 = 21	; ... row of 8-F
KEY_REPEAT_FRAMES = 8	; code editor: frames between two keys

; ---- direct page (D = DP_BASE) ----------------------------------------------------------------
unused_00 = $00	; [2] Cleared at boot, never read
str_ptr = $02	; [2] print_string: string pointer (bank 0)
joy = $06	; [2] Joypad 1 OR joypad 2 ($4218 format)
tmp_col = $0C	; [2] set_text_pos: column
text_attr = $14	; [2] Tilemap attribute of the next characters (high byte at $15)
backdrop_color = $16	; [2] BGR555 colour written to CGRAM 0 by clear_bg1
dead_code_lo = $18	; [2] Dead code: 32-bit code edited digit by digit (low word)
dead_code_hi = $1A	; [2] Dead code: 32-bit code (high word)
dead_mask_lo = $1C	; [2] Dead code: digit mask (low word)
dead_mask_hi = $1E	; [2] Dead code: digit mask (high word)
dead_digit = $22	; [2] Dead code: digit number 0..7 (0 = most significant)
text_layout = $28	; [2] TEXT_LAYOUT_WIDE = 128-cell rows (never set: 32-cell rows)
menu_draw_mode = $2A	; [2] MENU_NO_REDRAW = menu_run only moves the bar
saved_rec_ptr = $2C	; [2] apply_injection: saved record pointer
slot_shadow = $2E	; [28] 7 x [bank, mid, lo, value]: comparator image
tmp_lo = $50	; [2] Temporary
text_row = $52	; Text cursor row (0..31)
text_col = $53	; Text cursor column
tmp_hi = $54	; [2] Temporary
code_text_pos = $56	; [2] Text position of the code being edited
bg1_vofs = $58	; [2] BG1 vertical scroll (only moved by dead code)
bg1_scroll_flag = $5A	; [2] Set to $00FF by the dead BG1 scroll routines, never read
tramp_ptr = $60	; [3] Long pointer to tramp_buf
tramp_buf = $64	; [17] Launch trampoline, run at $00:0164
launch_flag = $92	; Cleared at launch, never read
font_select = $93	; FONT_IN_WRAM = glyph table read from the WRAM copy (never set; same as MK3)
warm_magic = $94	; [2] LAUNCH_MAGIC written at launch, never read (MK3: warm boot magic)
unused_9e = $9E	; [2] Cleared at launch, never read
menu_first = $A0	; [2] Text position of the first menu item (also cleared at launch)
menu_cursor = $A2	; [2] Text position of the selected item
menu_bar_pos = $A4	; [2] Text position of the drawn selection bar
menu_count = $A6	; [2] Number of menu items
menu_ptr = $A8	; [2] Pointer to the menu structure (bank 0)
menu_last = $AA	; [2] Text position of the last menu item
menu_delay = $AC	; [2] Frames to wait before reading the joypad again
entry_count = $AE	; [2] apply_record: entries left (also the credits checksums)
game_checksum = $B0	; [2] Checksum of the game ROM ($00:8000-FFFD)
digit_value = $B4	; [2] Code editor: value of the digit entered
digit_index = $B6	; [2] Code editor: digit under the cursor (0..7)
sum_ptr = $B8	; [3] Long pointer: checksum source, injection destination
db_ptr = $BC	; [3] Long pointer: database record, or slot_shadow entry being edited
dead_bin = $CC	; Dead code (dead_bcd_neighbours): binary value ...
dead_bin_m1 = $CD	; ... minus 1
dead_bin_m2 = $CE	; ... minus 2
dead_bin_p1 = $CF	; ... plus 1
dead_bcd = $D0	; BCD value ...
dead_bcd_m1 = $D1	; ... minus 1
dead_bcd_m2 = $D2	; ... minus 2
dead_bcd_p1 = $D3	; ... plus 1
code_bar_pos = $D6	; [2] Text position of the selection bar of the edited code
hook_addr = $E8	; [2] apply_injection: hook address (byte order mid, lo)
unused_f4 = $F4	; [2] Cleared at boot, never read
video_mode = $F6	; Control A value at launch: CTRL_A_NTSC or CTRL_A_PAL
bg2_vofs = $FC	; [2] BG2 vertical scroll
bg2_scroll_flag = $FD	; Set to $FF by the dead BG2 scroll routines, never read
tilemap_base = $FE	; [2] VRAM address of the tilemap written by set_text_pos

; Shared DP bytes: second names used where the meaning differs
menu_handler = tmp_lo	; [2] menu_run: handler of the chosen item, jmp (DP_BASE + menu_handler)
keypad_pos = tmp_lo	; [2] Code editor: text position of the keypad cursor
keypad_prev = tmp_hi	; [2] Code editor: previous keypad cursor position
