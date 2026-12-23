; ui_editor.s — code editor (hex keypad, list)
; Part of the ca65 source of the Datel Pro Action Replay MK3 BIOS (v1.0U/v1.0G).
; Originally generated from the ROM dumps by tools/emit.py; now maintained by hand.

.include "common.inc"

.import char_under_pointer, cheat_list_load, clear_bg1_buffer, clear_bg2_buffer, clear_cheat_list, menu_run
.import mh_code_list, mi_C296, mi_C3B2, mi_C754, print_cart_title, print_hex_byte
.import print_hex_nibble, print_string, print_text_at, set_text_pos, txt_0_1_2_3, txt_are_you_sure_you
.import txt_current_code, txt_keyboard
.export editor_redraw, mh_cancel_clear_cheats, mh_cancel_reset_list, mh_cheat_editor, mh_clear_cheats, mh_confirm_clear_cheats
.export mh_confirm_reset_list, mh_editor_accept_code, mh_editor_keypad, mh_editor_line_down, mh_editor_line_up, mh_editor_page_down
.export mh_editor_page_up, mh_editor_pick_entry, mh_editor_reset_all, mh_editor_reset_code, mh_editor_set_cursor

.segment "UI_EDITOR"


; -----------------------------------------------------------------------------
; mh_cheat_editor ($877A) — ENTER CHEATS screen: keypad, game title, loads the current entry (BUG: index computed $5D/8+$5D)
; -----------------------------------------------------------------------------
mh_cheat_editor:
	.a8
	.i16
	; ENTER CHEATS screen: hex keypad (column 4, row 10), titles, game name;
	; loads the current entry (editor_entry_ofs) into edit_code.
	; The cursor starts on the 3rd digit (after the bank, usually 7E).
	jsr clear_bg1_buffer
	jsr clear_bg2_buffer
	sep #$20
	lda #$02	; 3rd digit: first address digit after the bank
	sta z:editor_nibble
	lda #MENU_COLOR_TEXT
	sta z:text_color
	rep #$20
	.a16
	php
	rep #$20
	lda #txt_0_1_2_3
	sta z:text_ptr
	lda #^txt_0_1_2_3
	sta z:text_ptr+2
	lda #$040A	; column 4, row 10 (inside box mi_C308)
	jsr print_text_at
	plp
	sep #$20
	.a8
	lda #MENU_COLOR_HILITE
	sta z:text_color
	rep #$20
	.a16
	rep #$20
	lda #$0203	; column 2, row 3
	jsr set_text_pos
	lda #txt_current_code
	sta z:text_ptr
	lda #^txt_current_code
	sta z:text_ptr+2
	jsr print_string
	lda #$0207	; column 2, row 7
	jsr set_text_pos
	lda #txt_keyboard
	sta z:text_ptr
	lda #^txt_keyboard
	sta z:text_ptr+2
	jsr print_string
	pha
	php
	rep #$20
	lda #$0802	; column 8, row 2
	jsr set_text_pos
	plp
	pla
	sep #$20
	.a8
	lda #MENU_COLOR_SELECTED
	sta z:text_color
	rep #$20
	.a16
	jsr print_cart_title
	sep #$20
	.a8
	lda #MENU_COLOR_TEXT
	sta z:text_color
	; BUG: the index should be editor_entry_ofs / 7 (offset -> entry number);
	; the code computes ofs/8 + ofs, then cheat_list_load multiplies by 7 again. Correct
	; for entry 0 only: when returning to the editor on entry k, the displayed code comes
	; from entry (7k/8 + 7k) & $FF (the O.K. validation still writes at the right offset).
	; Confirmed in the emulator, see tools/emu/check_bios.py.
	rep #$20
	.a16
	lda z:editor_entry_ofs
	lsr a
	lsr a
	lsr a
	clc
	adc z:editor_entry_ofs
	sta z:cheat_index	; BUG: should be editor_entry_ofs / 7 (see above)
	jsr cheat_list_load
	sep #$20
	.a8
	lda z:code_buf
	sta z:edit_code
	lda z:code_buf+1
	sta z:edit_code+1
	lda z:code_buf+2
	sta z:edit_code+2
	lda z:code_buf+3
	sta z:edit_code+3
	lda z:code_buf+4
	sta z:edit_code+4
	lda z:code_buf+5
	sta z:edit_code+5
	lda z:code_buf+6
	sta z:edit_code+6
	rep #$20

; -----------------------------------------------------------------------------
; editor_redraw ($881C) — Redraws edited code + list then menu $C296
; -----------------------------------------------------------------------------
editor_redraw:
	; Return point of all editor handlers.
	jsr editor_draw_code
	jsr editor_draw_list
	rep #$20
	.a16
	sep #$20
	.a8
	rep #$20
	.a16
	lda #mi_C296
	sta z:menu_item_ptr
	lda #^mi_C296
	sta z:menu_item_ptr+2
	jmp menu_run

; -----------------------------------------------------------------------------
; mh_editor_reset_all ($8835) — ALL: "ARE YOU SURE" then confirmation menu $C3B2
; -----------------------------------------------------------------------------
mh_editor_reset_all:
	.a8
	jsr clear_bg1_buffer
	jsr clear_bg2_buffer
	sep #$20
	lda #MENU_COLOR_HILITE
	sta z:text_color
	rep #$20
	.a16
	php
	rep #$20
	lda #txt_are_you_sure_you
	sta z:text_ptr
	lda #^txt_are_you_sure_you
	sta z:text_ptr+2
	lda #$0106	; column 1, row 6
	jsr print_text_at
	plp
	sep #$20
	.a8
	rep #$20
	.a16
	lda #mi_C3B2
	sta z:menu_item_ptr
	lda #^mi_C3B2
	sta z:menu_item_ptr+2
	jmp menu_run

; -----------------------------------------------------------------------------
; mh_confirm_reset_list ($8868) — Confirm: clears the list then back to editor
; -----------------------------------------------------------------------------
mh_confirm_reset_list:
	.a8
	jsr clear_cheat_list
	jmp mh_cheat_editor

; -----------------------------------------------------------------------------
; mh_cancel_reset_list ($886E) — Cancel: back to editor
; -----------------------------------------------------------------------------
mh_cancel_reset_list:
	jmp mh_cheat_editor

; -----------------------------------------------------------------------------
; mh_clear_cheats ($8871) — CLEAR CHEATS: confirmation $C754 (orphan branch)
; -----------------------------------------------------------------------------
mh_clear_cheats:
	jsr clear_bg1_buffer
	jsr clear_bg2_buffer
	rep #$20
	.a16
	php
	rep #$20
	lda #txt_are_you_sure_you
	sta z:text_ptr
	lda #^txt_are_you_sure_you
	sta z:text_ptr+2
	lda #$0106	; column 1, row 6
	jsr print_text_at
	plp
	sep #$20
	.a8
	rep #$20
	.a16
	lda #mi_C754
	sta z:menu_item_ptr
	lda #^mi_C754
	sta z:menu_item_ptr+2
	jmp menu_run

; -----------------------------------------------------------------------------
; mh_confirm_clear_cheats ($889E) — Confirm: clears the list, back to code list
; -----------------------------------------------------------------------------
mh_confirm_clear_cheats:
	.a8
	jsr clear_cheat_list

; -----------------------------------------------------------------------------
; mh_cancel_clear_cheats ($88A1) — Cancel: back to code list
; -----------------------------------------------------------------------------
mh_cancel_clear_cheats:
	jmp mh_code_list

; -----------------------------------------------------------------------------
; mh_editor_reset_code ($88A4) — RST: edited code = 7E000000, group 0
; -----------------------------------------------------------------------------
mh_editor_reset_code:
	sep #$20
	lda #EDIT_EMPTY_BANK
	sta z:edit_code
	lda #$00
	sta z:edit_code+1
	sta z:edit_code+2
	sta z:edit_code+3
	sta z:edit_code+4
	sta z:edit_code+5
	sta z:edit_code+6
	jmp editor_redraw

; -----------------------------------------------------------------------------
; mh_editor_accept_code ($88BB) — O.K.: writes $37-$3A at offset $5D; desc 00 01; group = $45 or toggle
; -----------------------------------------------------------------------------
mh_editor_accept_code:
	; O.K.: write the edited code (4 bytes) into entry editor_entry_ofs.
	;   - code 7E000000: entry cleared (description 0, group OFF);
	;   - otherwise description = 1 by default if zero, and group:
	;       activation option != OFF: that value;
	;       option OFF: ON if the code was OFF (a new code becomes active on
	;       validation), OFF otherwise (the user chose OFF).
	rep #$20
	.a16
	lda #cheat_list
	sta z:ptr_c6
	lda #^cheat_list
	sta z:ptr_c6+2
	sep #$20
	.a8
	ldy z:editor_entry_ofs	; offset of the edited entry
	ldx #$0000
	lda z:edit_code,x
	sta [ptr_c6],y
	inx
	iny
	lda z:edit_code,x
	sta [ptr_c6],y
	inx
	iny
	lda z:edit_code,x
	sta [ptr_c6],y
	inx
	iny
	lda z:edit_code,x
	sta [ptr_c6],y
	rep #$20
	.a16
	lda z:edit_code	; bank 7E, middle byte 0?
	cmp #EDIT_EMPTY_BANK
	bne accept_store_desc
	lda z:edit_code+2	; low byte and value zero?
	cmp #$0000
	bne accept_store_desc
	sep #$20
	.a8
	iny
	lda #$00	; desc_hi
	sta [ptr_c6],y
	iny
	lda #$00	; desc_lo
	sta [ptr_c6],y
	iny
	lda #GROUP_OFF	; group OFF
	sta [ptr_c6],y
	bra accept_done
accept_store_desc:	; $8907
	.a16
	; desc_hi byte = 0; desc_lo forced to 1 if zero.
	sep #$20
	.a8
	iny
	lda #$00
	sta [ptr_c6],y
	iny
	lda [ptr_c6],y	; existing desc_lo
	bne accept_set_group
	lda #$01	; description #1 by default
	sta [ptr_c6],y
accept_set_group:	; $8917
	iny
	lda z:activation_method	; chosen activation option
	bne accept_store_group
	lda z:edit_code+6	; group the code had
	bne accept_group_off
	lda #GROUP_ON
	bra accept_store_group
accept_group_off:	; $8924
	lda #GROUP_OFF
accept_store_group:	; $8926
	sta [ptr_c6],y
	sta z:edit_code+6	; reflected in the edited code
accept_done:	; $892A
	rep #$20
	.a16
	jmp editor_redraw

; -----------------------------------------------------------------------------
; mh_editor_keypad ($892F) — Keypad: clicked hex digit -> nibble $5C of $37..; arrows = cursor
; -----------------------------------------------------------------------------
mh_editor_keypad:
	.a8
	; Hex keypad: the tile under the pointer gives the key.
	;   tiles 0..5 = A..F (value 10..15), $48..$51 = 0..9,
	;   $63/$64 = arrows (cursor), others (>= $58, including space $59) ignored.
	; The digit replaces nibble editor_nibble of edit_code (even = high nibble),
	; then the cursor advances.
	jsr char_under_pointer
	sep #$20
	lda z:result
	sta z:tmp0
	; Signed comparisons (bpl): a tile >= $80 would pass as a letter. Harmless:
	; inside the keypad item BG1 only holds tiles 0-5, $48-$51, $59 (space and
	; cleared cells) and $63/$64 (arrows).
	cmp #$06
	bpl keypad_not_letter
	clc
	adc #$0A	; A..F -> 10..15
	bra keypad_insert_digit
keypad_not_letter:	; $8941
	cmp #EDIT_TILE_RIGHT
	beq keypad_cursor_right
	cmp #EDIT_TILE_LEFT
	beq keypad_cursor_left
	cmp #$58
	bpl keypad_done
	sec
	sbc #EDIT_TILE_0	; 0..9
keypad_insert_digit:	; $8950
	sta z:tmp0
	sep #$30	; A and index 8 bits
	.i8
	sta z:tmp0
	ldx #$00
	; Byte = edit_code[editor_nibble / 2].
	lda z:editor_nibble
	bit #$01	; odd nibble = low nibble
	bne keypad_low_nibble
	lda z:tmp0
	asl a	; digit in high nibble
	asl a
	asl a
	asl a
	and #$F0
	sta z:tmp0
	lda z:editor_nibble
	lsr a
	tax
	lda z:edit_code,x
	and #$0F	; keep low nibble
	clc
	adc z:tmp0
	sta z:edit_code,x
	bra keypad_cursor_right
keypad_low_nibble:	; $8977
	; No effect: the "and #$0F" result is discarded, A is reloaded right away
	; (and tmp0 < 16 anyway).
	lda z:tmp0
	and #$0F
	lda z:editor_nibble
	lsr a
	tax
	lda z:edit_code,x
	and #$F0	; keep high nibble
	clc
	adc z:tmp0
	sta z:edit_code,x
keypad_cursor_right:	; $8988
	lda z:editor_nibble
	cmp #EDIT_NIBBLES-1
	beq keypad_done
	inc z:editor_nibble	; cursor right
	bra keypad_done
keypad_cursor_left:	; $8992
	.i16
	lda z:editor_nibble
	cmp #$00
	beq keypad_done
	dec z:editor_nibble	; cursor left
	bra keypad_done
keypad_done:	; $899C
	rep #$10
	jmp editor_redraw

; -----------------------------------------------------------------------------
; mh_editor_pick_entry ($89A1) — Selects the clicked entry ($5D = $4B + 7*row) and loads it into $37-$3D
; -----------------------------------------------------------------------------
mh_editor_pick_entry:
	; Clicked entry: offset = editor_list_scroll + 7*row (x8 - x1), copied into edit_code.
	rep #$20
	.a16
	lda #$0000
	sta z:tmp0
	lda z:menu_click_row	; clicked row
	and #$00FF
	sta z:tmp0
	asl a
	asl a
	asl a
	sec	; 8*row - row = 7*row
	sbc z:tmp0
	clc
	adc z:editor_list_scroll
	sta z:tmp0
	sta z:editor_entry_ofs
	rep #$20
	lda #cheat_list
	sta z:ptr_c6
	lda #^cheat_list
	sta z:ptr_c6+2
	sep #$20
	.a8
	ldy z:tmp0
	lda [ptr_c6],y
	sta z:edit_code
	iny
	lda [ptr_c6],y
	sta z:edit_code+1
	iny
	lda [ptr_c6],y
	sta z:edit_code+2
	iny
	lda [ptr_c6],y
	sta z:edit_code+3
	iny
	lda [ptr_c6],y
	sta z:edit_code+4
	iny
	lda [ptr_c6],y
	sta z:edit_code+5
	iny
	lda [ptr_c6],y
	sta z:edit_code+6
	lda #$02	; cursor on the 3rd digit
	sta z:editor_nibble
	jmp editor_redraw

; -----------------------------------------------------------------------------
; editor_draw_code ($89F5) — Displays the 8 digits of $37-$3A (cursor $5C highlighted), copies to $77-$7A, $45=$3D
; -----------------------------------------------------------------------------
editor_draw_code:
	; Display the 8 digits of the code (column 3, row 5), the one under the cursor in color 6.
	; y = digit number (0..7), x = byte number (0..3).
	rep #$20
	.a16
	lda #$0305	; column 3, row 5
	jsr set_text_pos
	sep #$20
	.a8
	ldx #$0000
	ldy #$0000
code_digit_loop:	; $8A05
	tya
	cmp z:editor_nibble
	bne code_hi_normal
	lda #MENU_COLOR_SELECTED
	bra code_hi_print
code_hi_normal:	; $8A0E
	lda #MENU_COLOR_TEXT
code_hi_print:	; $8A10
	sta z:text_color
	lda z:edit_code,x
	lsr a	; high nibble
	lsr a
	lsr a
	lsr a
	jsr print_hex_nibble
	iny
	tya
	cmp z:editor_nibble
	bne code_lo_normal
	lda #MENU_COLOR_SELECTED
	bra code_lo_print
code_lo_normal:	; $8A25
	lda #MENU_COLOR_TEXT
code_lo_print:	; $8A27
	sta z:text_color
	lda z:edit_code,x
	jsr print_hex_nibble
	iny
	inx
	cpx #$0004
	bne code_digit_loop
	; Update the displayed activation option and code_buf (used by CONV, Game Genie).
	lda z:edit_code+6
	sta z:activation_method	; for the ON/OFF/A/B option
	lda z:edit_code
	sta z:code_buf
	lda z:edit_code+1
	sta z:code_buf+1
	lda z:edit_code+2
	sta z:code_buf+2
	lda z:edit_code+3
	sta z:code_buf+3
	rts

; -----------------------------------------------------------------------------
; mh_editor_page_up ($8A4A) — List: previous page (19x7 bytes)
; -----------------------------------------------------------------------------
mh_editor_page_up:
	; List scrolling by offset (x7): page = 19 entries, bounds 0..81*7
	; (81 + 19 = 100 entries).
	rep #$20
	.a16
	lda z:editor_list_scroll
	sec
	sbc #EDIT_LIST_ROWS*CHEAT_SIZE
	sta z:editor_list_scroll
	lda z:editor_list_scroll
	cmp #$0000
	bmi edit_page_up_clamp	; negative scroll -> 0
	jmp editor_redraw
edit_page_up_clamp:	; $8A5E
	lda #$0000
	sta z:editor_list_scroll
	jmp editor_redraw

; -----------------------------------------------------------------------------
; mh_editor_line_up ($8A66) — List: previous entry
; -----------------------------------------------------------------------------
mh_editor_line_up:
	.a8
	rep #$20
	.a16
	lda z:editor_list_scroll
	cmp #$0000
	beq edit_scroll_done
	sec
	sbc #CHEAT_SIZE
	sta z:editor_list_scroll
edit_scroll_done:	; $8A75
	jmp editor_redraw

; -----------------------------------------------------------------------------
; mh_editor_page_down ($8A78) — List: next page (max $237)
; -----------------------------------------------------------------------------
mh_editor_page_down:
	.a8
	rep #$20
	.a16
	lda z:editor_list_scroll
	clc
	adc #EDIT_LIST_ROWS*CHEAT_SIZE
	sta z:editor_list_scroll
	lda z:editor_list_scroll
	cmp #(CHEAT_COUNT-EDIT_LIST_ROWS)*CHEAT_SIZE
	bpl edit_page_down_clamp
	jmp editor_redraw
edit_page_down_clamp:	; $8A8C
	lda #(CHEAT_COUNT-EDIT_LIST_ROWS)*CHEAT_SIZE
	sta z:editor_list_scroll
	jmp editor_redraw

; -----------------------------------------------------------------------------
; mh_editor_line_down ($8A94) — List: next entry
; -----------------------------------------------------------------------------
mh_editor_line_down:
	.a8
	rep #$20
	.a16
	lda z:editor_list_scroll
	cmp #(CHEAT_COUNT-EDIT_LIST_ROWS)*CHEAT_SIZE
	beq edit_scroll_done
	clc
	adc #CHEAT_SIZE
	sta z:editor_list_scroll
	jmp editor_redraw

; -----------------------------------------------------------------------------
; mh_editor_set_cursor ($8AA6) — Moves nibble cursor $5C to the clicked column $65
; -----------------------------------------------------------------------------
mh_editor_set_cursor:
	.a8
	sep #$20
	lda z:menu_click_col
	sta z:editor_nibble	; column relative to the interior = digit number
	jmp editor_redraw

; -----------------------------------------------------------------------------
; editor_draw_list ($8AAF) — Displays 19 list entries from offset $4B (active ones highlighted)
; -----------------------------------------------------------------------------
editor_draw_list:
	; Editor list: 19 entries starting at editor_list_scroll (column 19, rows 5..23),
	; 4 bytes in hex (address + value). Color:
	;   active entry: group + 2 (ON 3, A 4, B 5);
	;   OFF entry   : 6 if it is the entry being edited, 0 otherwise.
	rep #$20
	.a16
	rep #$10
	lda #cheat_list
	sta z:ptr_c6
	lda #^cheat_list
	sta z:ptr_c6+2
	lda #$1305	; column 19, row 5
	sta z:tmp_pos
	jsr set_text_pos
	ldy #$0000
	lda z:editor_list_scroll
	tay
	sep #$20
	.a8
	ldx #EDIT_LIST_ROWS
elist_row_loop:	; $8AD0
	phy
	rep #$20
	.a16
	tya
	clc
	adc #CHEAT_GROUP
	tay
	sep #$20
	.a8
	lda [ptr_c6],y	; entry group
	ply
	inc a	; group + 2 (0 -> 2)
	inc a
	cmp #$02
	bne elist_print_row
	phy
	cpy z:editor_entry_ofs	; entry being edited?
	beq elist_current
	bra elist_inactive
elist_current:	; $8AEB
	lda #MENU_COLOR_SELECTED
	ply
	bra elist_print_row
elist_inactive:	; $8AF0
	lda #MENU_COLOR_TEXT
	ply
elist_print_row:	; $8AF3
	sta z:text_color
	lda [ptr_c6],y
	jsr print_hex_byte
	iny
	lda [ptr_c6],y
	jsr print_hex_byte
	iny
	lda [ptr_c6],y
	jsr print_hex_byte
	iny
	lda [ptr_c6],y
	jsr print_hex_byte
	iny	; skip description and group
	iny
	iny
	iny
	lda #MENU_COLOR_TEXT
	sta z:text_color
	rep #$20
	.a16
	lda z:tmp_pos
	clc
	adc #$0001
	sta z:tmp_pos
	jsr set_text_pos
	sep #$20
	.a8
	dex
	bne elist_row_loop
	rts
