; ui_menus.s — menus: options, game list, built-in cheats
; Part of the ca65 source of the Datel Pro Action Replay MK3 BIOS (v1.0U/v1.0G).
; Originally generated from the ROM dumps by tools/emit.py; now maintained by hand.

.include "common.inc"

.import cheat_in_list, clear_bg1_buffer, clear_bg2_buffer, clear_text_rect, db_get_cheat_count, db_get_game_cheat
.import db_get_game_name, editor_redraw, menu_run, mi_C17D, mi_C209, mi_C3DA
.import mi_C44E, print_cheat_desc, print_string, set_text_pos
.export mh_cycle_box_type, mh_games_line_down, mh_games_line_up, mh_games_list, mh_games_page_down, mh_games_page_up
.export mh_gcheats_line_down, mh_gcheats_line_up, mh_gcheats_page_down, mh_gcheats_page_up, mh_main_menu, mh_options_menu
.export mh_remove_all_cheats, mh_select_game, mh_toggle_game_cheat, mh_toggle_moving_bg, mh_toggle_trainer_key, mh_transfer_all_cheats

.segment "UI_MENUS"


; -----------------------------------------------------------------------------
; mh_main_menu ($8308) — Displays the main menu ($C17D)
; -----------------------------------------------------------------------------
mh_main_menu:
	.a8
	.i16
	jsr clear_bg1_buffer
	jsr clear_bg2_buffer
	sep #$20
	rep #$20
	.a16
	lda #mi_C17D
	sta z:menu_item_ptr
	lda #^mi_C17D
	sta z:menu_item_ptr+2
	jmp menu_run

; -----------------------------------------------------------------------------
; mh_options_menu ($831F) — Displays the OPTIONS menu ($C209); $EE = $B0 + 9*box type
; -----------------------------------------------------------------------------
mh_options_menu:
	.a8
	; The box style is applied here: box_tile_base = $B0 + 9*box_type.
	jsr clear_bg1_buffer
	jsr clear_bg2_buffer
	rep #$20
	.a16
	lda #$0000	; high byte of A = 0 for the 16-bit addition
	sep #$20
	.a8
	lda z:box_type
	asl a
	asl a
	asl a
	clc
	adc z:box_type	; 9 * box_type
	rep #$20
	.a16
	clc
	adc #MENU_BOX_TILES
	sta z:box_tile_base
	sep #$20
	.a8
	rep #$20
	.a16
	lda #mi_C209
	sta z:menu_item_ptr
	lda #^mi_C209
	sta z:menu_item_ptr+2
	jmp menu_run

; -----------------------------------------------------------------------------
; mh_cycle_box_type ($834D) — Box type $F1: 0..6 cycling
; -----------------------------------------------------------------------------
mh_cycle_box_type:
	.a8
	sep #$20
	lda z:box_type
	cmp #MENU_BOX_TYPES-1
	beq box_type_wrap
	inc a
	sta z:box_type
	jmp mh_options_menu
box_type_wrap:	; $835B
	lda #$00
	sta z:box_type
	jmp mh_options_menu

; -----------------------------------------------------------------------------
; mh_toggle_trainer_key ($8362) — Toggles $F2: trainer key SELECT / START
; -----------------------------------------------------------------------------
mh_toggle_trainer_key:
	sep #$20
	lda z:trainer_key_start
	eor #$01
	sta z:trainer_key_start
	jmp mh_options_menu

; -----------------------------------------------------------------------------
; mh_toggle_moving_bg ($836D) — Toggles $F6: moving background
; -----------------------------------------------------------------------------
mh_toggle_moving_bg:
	sep #$20
	lda z:moving_bg
	eor #$01
	sta z:moving_bg
	jmp mh_options_menu

; -----------------------------------------------------------------------------
; mh_games_list ($8378) — Database game list (15 rows from $66)
; -----------------------------------------------------------------------------
mh_games_list:
	jsr clear_bg1_buffer
	jsr clear_bg2_buffer

; -----------------------------------------------------------------------------
; games_list_redraw ($837E) — Redraws the game list; moves $66 back if end of database reached
; -----------------------------------------------------------------------------
games_list_redraw:
	; Display 15 game names starting at games_scroll (column 3, rows 3..17).
	; If the database ends before the 15th row, move games_scroll back one step and
	; start over: the list always stays full at the end of the database.
	rep #$20
	.a16
	lda #$0303	; column 3, row 3
	ldx #$0018	; width
	ldy #MENU_LIST_ROWS	; height
	jsr clear_text_rect
	rep #$20
	lda #$0303
	sta z:tmp_pos
	jsr set_text_pos
	ldy #$0000
games_row_loop:	; $8399
	rep #$20
	tya
	clc
	adc z:games_scroll
	sta z:db_game_index
	jsr db_get_game_name
	sep #$20
	.a8
	lda z:result
	bne games_end_reached
	rep #$20
	.a16
	lda z:code_buf	; long pointer to the name (bank 2)
	sta z:text_ptr
	lda z:code_buf+2
	sta z:text_ptr+2
	jsr print_string
	lda z:tmp_pos
	clc
	adc #$0001	; next row
	sta z:tmp_pos
	jsr set_text_pos
	iny
	cpy #MENU_LIST_ROWS
	bne games_row_loop
	bra games_list_menu
games_end_reached:	; $83CA
	.a8
	; games_flag_68 is always 0 (only ever written with 0, in boot.s and
	; test_screen.s): the branch always scrolls back one game and redraws.
	sep #$20
	lda z:games_flag_68
	cmp #$00
	beq games_scroll_back
	bra games_list_menu
games_scroll_back:	; $83D4
	rep #$20
	.a16
	lda z:games_scroll
	dec a
	sta z:games_scroll
	jmp games_list_redraw
games_list_menu:	; $83DE
	sep #$20
	.a8
	rep #$20
	.a16
	lda #mi_C3DA
	sta z:menu_item_ptr
	lda #^mi_C3DA
	sta z:menu_item_ptr+2
	jmp menu_run

; -----------------------------------------------------------------------------
; mh_games_page_up ($83EF) — Game list: previous page
; -----------------------------------------------------------------------------
mh_games_page_up:
	.a8
	rep #$20
	.a16
	lda z:games_scroll
	sec
	sbc #MENU_LIST_ROWS
	sta z:games_scroll
	cmp #$0000
	bmi games_page_up_clamp	; negative scroll -> 0
	jmp games_list_redraw
games_page_up_clamp:	; $8401
	lda #$0000
	sta z:games_scroll
	jmp games_list_redraw

; -----------------------------------------------------------------------------
; mh_games_line_up ($8409) — Game list: previous line
; -----------------------------------------------------------------------------
mh_games_line_up:
	.a8
	rep #$20
	.a16
	lda z:games_scroll
	cmp #$0000
	beq games_line_up_done
	dec a
	sta z:games_scroll
games_line_up_done:	; $8415
	jmp games_list_redraw

; -----------------------------------------------------------------------------
; mh_games_line_down ($8418) — Game list: next line
; -----------------------------------------------------------------------------
mh_games_line_down:
	.a8
	rep #$20
	.a16
	lda z:games_scroll
	inc a
	sta z:games_scroll
	jmp games_list_redraw

; -----------------------------------------------------------------------------
; mh_games_page_down ($8422) — Game list: next page (bounded by end of database)
; -----------------------------------------------------------------------------
mh_games_page_down:
	.a8
	; Advance by at most 30 games (2 pages) while the database has them, then back 15:
	; moves forward one page without going past the last full page.
	ldy #$0000
games_page_down_loop:	; $8425
	rep #$20
	.a16
	lda z:games_scroll
	sta z:db_game_index
	jsr db_get_game_name
	sep #$20
	.a8
	lda z:result
	bne games_page_down_back
	rep #$20
	.a16
	lda z:games_scroll
	inc a
	sta z:games_scroll
	iny
	cpy #2*MENU_LIST_ROWS	; at most 2 pages
	bne games_page_down_loop
games_page_down_back:	; $8441
	rep #$20
	lda z:games_scroll
	sec
	sbc #MENU_LIST_ROWS
	sta z:games_scroll
	jmp games_list_redraw

; -----------------------------------------------------------------------------
; mh_select_game ($844E) — Game selected ($74 = $66 + row $64): displays its cheats
; -----------------------------------------------------------------------------
mh_select_game:
	.a8
	; Selected game = first displayed game + clicked row; tmp1 keeps its index because
	; the database routines modify db_game_index.
	rep #$20
	.a16
	jsr clear_bg1_buffer
	jsr clear_bg2_buffer
	rep #$20
	lda z:menu_click_row	; clicked row in the list
	and #$00FF
	clc
	adc z:games_scroll
	sta z:db_game_index
	sta z:tmp1
	sep #$20
	.a8
	lda #$00
	sta z:game_cheat_scroll

; -----------------------------------------------------------------------------
; game_cheats_redraw ($846A) — Displays game name + 15 cheats from $7F (highlighted if already in the list)
; -----------------------------------------------------------------------------
game_cheats_redraw:
	; Header: game name (column 3, row 1) in color 5; then 15 cheats starting at
	; game_cheat_scroll, in color 6 if the code is already in the $6300 list.
	rep #$20
	.a16
	rep #$20
	lda #$0303
	ldx #$0018	; width
	ldy #MENU_LIST_ROWS	; height
	jsr clear_text_rect
	rep #$20
	jsr db_get_game_name
	pha	; no effect: set_text_pos already preserves A and P
	php
	rep #$20
	lda #$0301	; column 3, row 1
	jsr set_text_pos
	plp
	pla
	sep #$20
	.a8
	lda #MENU_COLOR_HILITE
	sta z:text_color
	rep #$20
	.a16
	lda z:code_buf
	sta z:text_ptr
	lda z:code_buf+2
	sta z:text_ptr+2
	jsr print_string
	sep #$20
	.a8
	lda #MENU_COLOR_TEXT
	sta z:text_color
	rep #$20
	.a16
	lda #$0303	; column 3, row 3
	sta z:tmp_pos
	sep #$20
	.a8
	lda #$00
	sta z:tmp0
gcheats_row_loop:	; $84B1
	sep #$20
	lda z:tmp0
	clc
	adc z:game_cheat_scroll
	sta z:cheat_index
	jsr db_get_game_cheat
	lda z:result
	cmp #$00
	bne gcheats_list_menu
	jsr cheat_in_list	; code already in the $6300 list?
	sep #$20
	lda z:result
	cmp #$00
	beq gcheats_print_row
	lda #MENU_COLOR_SELECTED
	sta z:text_color
	rep #$20
gcheats_print_row:	; $84D4
	rep #$20
	.a16
	lda z:tmp_pos
	jsr set_text_pos
	jsr print_cheat_desc
	sep #$20
	.a8
	lda #MENU_COLOR_TEXT
	sta z:text_color
	rep #$20
	.a16
	lda z:tmp_pos
	clc
	adc #$0001	; next row
	sta z:tmp_pos
	sep #$20
	.a8
	lda z:tmp0
	inc a
	sta z:tmp0
	lda z:tmp0
	cmp #MENU_LIST_ROWS
	bne gcheats_row_loop
gcheats_list_menu:	; $84FB
	sep #$20
	lda #MENU_COLOR_TEXT
	sta z:text_color
	rep #$20
	.a16
	lda z:tmp1	; game index (overwritten by the database)
	sta z:db_game_index
	sep #$20
	.a8
	rep #$20
	.a16
	lda #mi_C44E
	sta z:menu_item_ptr
	lda #^mi_C44E
	sta z:menu_item_ptr+2
	jmp menu_run

; -----------------------------------------------------------------------------
; mh_gcheats_line_up ($8518) — Game cheats: previous line
; -----------------------------------------------------------------------------
mh_gcheats_line_up:
	.a8
	sep #$20
	lda z:game_cheat_scroll
	beq gcheats_line_up_done
	dec a
	sta z:game_cheat_scroll
gcheats_line_up_done:	; $8521
	jmp game_cheats_redraw

; -----------------------------------------------------------------------------
; mh_gcheats_page_up ($8524) — Game cheats: previous page
; -----------------------------------------------------------------------------
mh_gcheats_page_up:
	; Previous page, clamped to 0.
	sep #$20
	lda z:game_cheat_scroll
	cmp #MENU_LIST_ROWS
	bcc gcheats_page_up_clamp
	sec
	sbc #MENU_LIST_ROWS
	sta z:game_cheat_scroll
	jmp game_cheats_redraw
gcheats_page_up_clamp:	; $8534
	lda #$00
	sta z:game_cheat_scroll
	jmp game_cheats_redraw

; -----------------------------------------------------------------------------
; mh_gcheats_line_down ($853B) — Game cheats: next line
; -----------------------------------------------------------------------------
mh_gcheats_line_down:
	; Next line only if more than 15 cheats remain after scrolling.
	sep #$20
	jsr db_get_cheat_count
	lda z:code_buf	; number of cheats in the game
	cmp #MENU_LIST_ROWS
	bcc gcheats_line_down_done
	sec
	sbc z:game_cheat_scroll
	cmp #MENU_LIST_ROWS+1	; more than 15 cheats left after scrolling?
	bcc gcheats_line_down_done
	lda z:game_cheat_scroll
	inc a
	sta z:game_cheat_scroll
gcheats_line_down_done:	; $8552
	jmp game_cheats_redraw

; -----------------------------------------------------------------------------
; mh_gcheats_page_down ($8555) — Game cheats: next page
; -----------------------------------------------------------------------------
mh_gcheats_page_down:
	; Next page; if it would be incomplete, the scroll is snapped to the last page
	; (count - 15). Fewer than 15 cheats: no scrolling.
	sep #$20
	jsr db_get_cheat_count
	lda z:code_buf
	cmp #MENU_LIST_ROWS
	bcc gcheats_page_down_short
	sec
	sbc z:game_cheat_scroll
	cmp #2*MENU_LIST_ROWS	; at least 2 pages left?
	bcc gcheats_page_down_last
	lda z:game_cheat_scroll
	clc
	adc #MENU_LIST_ROWS
	sta z:game_cheat_scroll
	jmp game_cheats_redraw
gcheats_page_down_short:	; $8571
	jmp game_cheats_redraw
gcheats_page_down_last:	; $8574
	lda z:code_buf
	sec
	sbc #MENU_LIST_ROWS
	sta z:game_cheat_scroll
	jmp game_cheats_redraw

; -----------------------------------------------------------------------------
; mh_toggle_game_cheat ($857E) — Adds the clicked cheat to list $6300 (first free entry, ON group) or removes it
; -----------------------------------------------------------------------------
mh_toggle_game_cheat:
	; Toggle the clicked cheat in the $6300 list:
	;   1. look for an entry with the same address and value (4 bytes) -> clear it;
	;   2. otherwise look for the first free entry (7E000000) -> copy the code there
	;      (address, value, description) with group ON.
	rep #$20
	.a16
	lda z:db_game_index
	sta z:tmp1	; game index, to be restored
	lda z:menu_click_row
	and #$00FF
	sep #$20
	.a8
	clc
	adc z:game_cheat_scroll
	sta z:cheat_index
	jsr db_get_game_cheat
	lda z:result
	beq toggle_search_list
	jmp toggle_done
toggle_search_list:	; $859A
	rep #$20
	.a16
	lda #cheat_list
	sta z:ptr_ba
	lda #^cheat_list
	sta z:ptr_ba+2
	ldy #$0000
toggle_find_loop:	; $85A9
	; 16-bit comparison: [bank,mid] then [lo,value].
	lda [ptr_ba],y
	cmp z:code_buf	; bank, middle byte
	bne toggle_find_skip
	iny
	iny
	lda [ptr_ba],y
	cmp z:code_buf+2	; low byte, value
	beq toggle_remove_entry
	bra toggle_find_next
toggle_find_skip:	; $85B9
	iny
	iny
toggle_find_next:	; $85BB
	iny
	iny
	iny
	iny
	iny
	cpy #CHEAT_COUNT*CHEAT_SIZE	; 100 entries
	bne toggle_find_loop
	bra toggle_add_entry
toggle_remove_entry:	; $85C7
	; Found: the entry becomes 7E000000 again, description 0, group OFF.
	dey
	dey
	lda #EDIT_EMPTY_BANK	; bank 7E, middle byte 0
	sta [ptr_ba],y
	iny
	iny
	lda #$0000	; low byte 0, value 0
	sta [ptr_ba],y
	iny
	iny
	lda #$0000	; description 0
	sta [ptr_ba],y
	sep #$20
	.a8
	iny
	iny
	lda #GROUP_OFF	; group OFF
	sta [ptr_ba],y
	rep #$20
	.a16
	lda z:tmp1
	sta z:db_game_index
	jmp game_cheats_redraw
toggle_add_entry:	; $85ED
	; Not found: search for a free entry (word 0 = $007E, word 2 = 0).
	rep #$20
	ldy #$0000
toggle_free_loop:	; $85F2
	lda [ptr_ba],y
	cmp #EDIT_EMPTY_BANK	; bank 7E, middle byte 0?
	bne toggle_free_next
	iny
	iny
	lda [ptr_ba],y
	dey
	dey
	cmp #$0000	; low byte and value zero?
	beq toggle_store_entry
toggle_free_next:	; $8604
	iny
	iny
	iny
	iny
	iny
	iny
	iny
	; BUG (off by one): the free-entry search stops at entry 98, unlike the
	; search above and mh_transfer_all_cheats (100 entries): entry 99 is never
	; used here, and if it is the only free one the click does nothing.
	cpy #(CHEAT_COUNT-1)*CHEAT_SIZE
	bne toggle_free_loop
	bra toggle_done
toggle_store_entry:	; $8612
	; Copy the 6 bytes of the code from the database, then group = ON.
	lda z:code_buf
	sta [ptr_ba],y
	iny
	iny
	inc z:ptr_c6	; no effect: ptr_c6 is not used here nor by game_cheats_redraw (every user reloads it)
	inc z:ptr_c6
	lda z:code_buf+2
	sta [ptr_ba],y
	iny
	iny
	lda z:code_buf+4	; description
	sta [ptr_ba],y
	sep #$20
	.a8
	iny
	iny
	lda #GROUP_ON	; group ON
	sta [ptr_ba],y
toggle_done:	; $862E
	rep #$20
	.a16
	lda z:tmp1
	sta z:db_game_index
	jmp game_cheats_redraw

; -----------------------------------------------------------------------------
; mh_transfer_all_cheats ($8637) — Copies all game cheats into the list (no duplicates; stops at a second DEADC0DE)
; -----------------------------------------------------------------------------
mh_transfer_all_cheats:
	.a8
	; Transfer all of the game's cheats into the list (x = cheat number within the game):
	;   - code already present (address + value): skipped;
	;   - otherwise copied into the first free entry, group = code_buf+6 or ON if zero;
	;   - list full: stop.
	; DEADC0DE case: if the first list entry is already DEADC0DE, abort (only one
	; DEADC0DE block possible); otherwise dc0de_seen = $BEEF and this code and all
	; following codes of the game (address and body lines) are added without a
	; duplicate check, to keep the block contiguous.
	rep #$20
	.a16
	lda #cheat_list
	sta z:ptr_c6
	lda #^cheat_list
	sta z:ptr_c6+2
	lda #$0000
	sta z:dc0de_seen	; no DEADC0DE yet
	ldx #$0000
xfer_next_cheat:	; $864B
	rep #$20
	lda z:db_game_index	; no effect: overwritten by txa (db_get_game_cheat reloads db_game_index)
	sep #$20
	.a8
	txa
	sta z:cheat_index
	jsr db_get_game_cheat	; cheat x -> code_buf
	lda z:result
	beq xfer_scan_list
	jmp game_cheats_redraw
xfer_scan_list:	; $865E
	ldy #$0000
xfer_scan_loop:	; $8661
	; Scan the list for a duplicate (y = entry offset).
	rep #$20
	.a16
	lda z:dc0de_seen
	cmp #MENU_DC0DE_FLAG	; DEADC0DE in progress: add without check
	beq xfer_no_check
	lda z:code_buf
	cmp #MENU_DEADC0DE_LO
	bne xfer_compare_entry
	lda z:code_buf+2
	cmp #MENU_DEADC0DE_HI
	bne xfer_compare_entry
	; This point is only reached with y = 0 (code_buf does not change inside the
	; scan, so the decision is taken on the first pass): DEADC0DE is compared
	; with the first list entry only, and both branches leave the search. A
	; DEADC0DE stored in any other entry is not detected.
	lda [ptr_c6],y
	cmp #MENU_DEADC0DE_LO
	bne xfer_dc0de_first
	iny
	iny
	lda [ptr_c6],y
	cmp #MENU_DEADC0DE_HI
	bne xfer_dc0de_rewind
	jmp xfer_done	; already a DEADC0DE at the head of the list: abort
xfer_dc0de_rewind:	; $868B
	dey
	dey
xfer_dc0de_first:	; $868D
	jmp xfer_set_dc0de_flag
xfer_compare_entry:	; $8690
	lda [ptr_c6],y
	cmp z:code_buf
	bne xfer_skip
	iny
	iny
	lda [ptr_c6],y
	cmp z:code_buf+2
	bne xfer_scan_next
	bra xfer_duplicate
xfer_set_dc0de_flag:	; $86A0
	lda #MENU_DC0DE_FLAG
	sta z:dc0de_seen
xfer_skip:	; $86A5
	iny
	iny
xfer_scan_next:	; $86A7
	iny
	iny
	iny
	iny
	iny
	cpy #CHEAT_COUNT*CHEAT_SIZE	; end of list, no duplicate
	beq xfer_add
	bra xfer_scan_loop
xfer_duplicate:	; $86B3
	inx	; duplicate: next cheat
	bra xfer_next_cheat
xfer_no_check:	; $86B6
	inx	; DEADC0DE mode: next cheat after adding
xfer_add:	; $86B7
	; Add: first free entry (7E000000). On the normal path, x has not been
	; incremented: on the next iteration the same cheat is found as a duplicate and skipped.
	ldy #$0000
xfer_free_loop:	; $86BA
	lda [ptr_c6],y
	cmp #EDIT_EMPTY_BANK
	bne xfer_free_skip
	iny
	iny
	lda [ptr_c6],y
	cmp #$0000
	bne xfer_free_next
	dey
	dey
	lda z:code_buf
	sta [ptr_c6],y
	iny
	iny
	lda z:code_buf+2
	sta [ptr_c6],y
	iny
	iny
	lda z:code_buf+4
	sta [ptr_c6],y
	iny
	iny
	; db_get_game_cheat always sets code_buf+6 = 0 (group OFF), so the test
	; always takes the inc: transferred cheats always get group ON.
	sep #$20
	.a8
	lda z:code_buf+6
	cmp #$00
	bne xfer_store_group
	inc a	; group 0 -> ON
xfer_store_group:	; $86E7
	sta [ptr_c6],y
	jmp xfer_next_cheat
xfer_free_skip:	; $86EC
	.a16
	iny
	iny
xfer_free_next:	; $86EE
	iny
	iny
	iny
	iny
	iny
	cpy #CHEAT_COUNT*CHEAT_SIZE	; list full
	beq xfer_done
	bra xfer_free_loop
xfer_done:	; $86FA
	jmp game_cheats_redraw

; -----------------------------------------------------------------------------
; mh_remove_all_cheats ($86FD) — Removes all game cheats from the list
; -----------------------------------------------------------------------------
mh_remove_all_cheats:
	.a8
	; Remove each of the game's cheats from the list: first entry with the same address and value is cleared.
	rep #$20
	.a16
	lda #cheat_list
	sta z:ptr_c6
	lda #^cheat_list
	sta z:ptr_c6+2
	ldx #$0000
rmall_next_cheat:	; $870C
	ldy #$0000
	rep #$20
	lda z:db_game_index	; no effect: overwritten by txa (db_get_game_cheat reloads db_game_index)
	sep #$20
	.a8
	txa
	sta z:cheat_index
	jsr db_get_game_cheat
	lda z:result
	bne rmall_done
rmall_scan_loop:	; $871F
	rep #$20
	.a16
	lda [ptr_c6],y
	cmp z:code_buf
	bne rmall_skip
	iny
	iny
	lda [ptr_c6],y
	cmp z:code_buf+2
	bne rmall_scan_next
	dey
	dey
	bra rmall_clear_entry
rmall_skip:	; $8733
	iny
	iny
rmall_scan_next:	; $8735
	iny
	iny
	iny
	iny
	iny
	cpy #CHEAT_COUNT*CHEAT_SIZE
	bne rmall_scan_loop
	bra rmall_advance
rmall_clear_entry:	; $8741
	rep #$20
	lda #EDIT_EMPTY_BANK
	sta [ptr_c6],y
	iny
	iny
	lda #$0000
	sta [ptr_c6],y
	iny
	iny
	sta [ptr_c6],y
	sep #$20
	.a8
	iny
	iny
	sta [ptr_c6],y
	iny	; no effect: y is reset to 0 at rmall_next_cheat
rmall_advance:	; $875A
	inx
	bra rmall_next_cheat
rmall_done:	; $875D
	jmp game_cheats_redraw

; -----------------------------------------------------------------------------
; dead_game_cheats_menu ($8760) — Dead code: displays menu $C3DA
; -----------------------------------------------------------------------------
dead_game_cheats_menu:
	jsr clear_bg1_buffer
	jsr clear_bg2_buffer
	sep #$20
	rep #$20
	.a16
	lda #mi_C3DA
	sta z:menu_item_ptr
	lda #^mi_C3DA
	sta z:menu_item_ptr+2
	jmp menu_run

; -----------------------------------------------------------------------------
; dead_editor_redraw ($8777) — Dead code: jmp editor_redraw
; -----------------------------------------------------------------------------
dead_editor_redraw:
	.a8
	jmp editor_redraw
