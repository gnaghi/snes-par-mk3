; ui_trainer.s — region, slow motion, trainer results, code list
; Part of the ca65 source of the Datel Pro Action Replay MK3 BIOS (v1.0U/v1.0G).
; Originally generated from the ROM dumps by tools/emit.py; now maintained by hand.

.include "common.inc"

.import char_under_pointer, cheat_list_find, cheat_list_find_free, cheat_list_load, cheat_list_store, clear_bg1_buffer
.import clear_bg2_buffer, clear_text_rect, menu_run, mh_main_menu, mi_C4FB, mi_C587
.import mi_C634, mi_C6B8, mi_C73F, print_cart_title, print_cheat_desc, print_hex_byte
.import print_string, print_text_at, read_joypads, set_text_pos, trainer_count, trainer_get_entry
.import txt_0_1_2_3_2, txt_active_method, txt_current_code, txt_current_description, txt_main_menu, txt_no_possibilities_in_trainer
.import txt_return_to_main_screen, upload_text_buffers, wait_vblank
.export mh_code_edit, mh_code_list, mh_code_list_line_down, mh_code_list_line_up, mh_code_list_page_down, mh_code_list_page_up
.export mh_cycle_activation, mh_cycle_slowmo, mh_expert_menu, mh_param_accept, mh_param_desc_key, mh_param_value_key
.export mh_toggle_region, mh_trainer_line_down, mh_trainer_line_up, mh_trainer_page_down, mh_trainer_page_up, mh_trainer_results
.export mh_trainer_toggle

.segment "UI_TRAINER"


; -----------------------------------------------------------------------------
; mh_expert_menu ($8B27) — Menu $C4FB (START, listed ENTER CHEATS, PAL, slow motion, trainer, QUICK MENU) -- unreachable from the boot menu
; -----------------------------------------------------------------------------
mh_expert_menu:
	.a8
	.i16
	jsr clear_bg1_buffer
	jsr clear_bg2_buffer
	sep #$20
	rep #$20
	.a16
	lda #mi_C4FB
	sta z:menu_item_ptr
	lda #$0000
	sta z:menu_item_ptr+2
	jmp menu_run

; -----------------------------------------------------------------------------
; mh_toggle_region ($8B3E) — Toggles $44 (USA/JAP <-> UK/EUR) and redisplays the current menu
; -----------------------------------------------------------------------------
mh_toggle_region:
	.a8
	sep #$20
	lda z:region_pal
	eor #$01	; toggle NTSC <-> PAL
	sta z:region_pal
	rep #$20
	.a16
	lda z:menu_head_ptr
	sta z:menu_item_ptr
	lda z:menu_head_ptr+2
	sta z:menu_item_ptr+2
	jmp menu_run

; -----------------------------------------------------------------------------
; mh_cycle_slowmo ($8B53) — Slow motion speed $46: 0..3
; -----------------------------------------------------------------------------
mh_cycle_slowmo:
	.a8
	sep #$20
	lda z:slowmo_speed
	inc a
	cmp #$04	; speeds 0..3
	bne slowmo_speed_store
	lda #$00
slowmo_speed_store:	; $8B5E
	sta z:slowmo_speed
	rep #$20
	.a16
	lda z:menu_head_ptr
	sta z:menu_item_ptr
	lda z:menu_head_ptr+2
	sta z:menu_item_ptr+2
	jmp menu_run

; -----------------------------------------------------------------------------
; dead_game_select_menu ($8B6D) — Dead code: menu $C73F (UPDATE CURRENT GAME CODE)
; -----------------------------------------------------------------------------
dead_game_select_menu:
	.a8
	jsr clear_bg1_buffer
	jsr clear_bg2_buffer
	sep #$20
	rep #$20
	.a16
	lda #mi_C73F
	sta z:menu_item_ptr
	lda #$0000
	sta z:menu_item_ptr+2
	jmp menu_run

; -----------------------------------------------------------------------------
; mh_trainer_results ($8B84) — POSSIBILITIES: counts valid entries; none -> message
; -----------------------------------------------------------------------------
mh_trainer_results:
	.a8
	; Trainer results: the list only appears if candidate
	; addresses remain.
	jsr clear_bg1_buffer
	jsr clear_bg2_buffer
	jsr trainer_count
	rep #$20
	.a16
	lda #$0000
	sta z:trainer_scroll
	lda z:trainer_valid_count
	beq trainer_results_none
	jmp trainer_list_redraw
trainer_results_none:	; $8B9B
	; No candidate: message and a single button back to the menu.
	sep #$20
	.a8
	lda #$05
	sta z:text_color
	jsr clear_bg1_buffer
	jsr clear_bg2_buffer
	rep #$20
	.a16
	php
	rep #$20
	lda #txt_no_possibilities_in_trainer
	sta z:text_ptr
	lda #$0000
	sta z:text_ptr+2
	lda #$0306
	jsr print_text_at
	plp
	sep #$20
	.a8
	lda #$00
	sta z:text_color
	jsr wait_vblank
	jsr upload_text_buffers
	sep #$20
	rep #$20
	.a16
	lda #mi_8BDA
	sta z:menu_item_ptr
	lda #$0000
	sta z:menu_item_ptr+2
	jmp menu_run
; menu embedded in the code
mi_8BDA:
	MENU_ITEM mi_end_8BED, 11, 9, 13, 5, MENU_BUTTON, mh_main_menu, txt_return_to_main_screen, txt_main_menu
mi_end_8BED:
	MENU_END

; -----------------------------------------------------------------------------
; dead_wait_x_press ($8BEF) — Dead code: waits for X pressed then released
; -----------------------------------------------------------------------------
dead_wait_x_press:
	.a8
	jsr wait_vblank
	jsr read_joypads
	sep #$20
	lda z:joy_lo
	and #JOY_A|JOY_X
	bit #JOY_X
	beq dead_wait_x_press
dead_wait_x_release:	; $8BFF
	jsr wait_vblank
	jsr read_joypads
	sep #$20
	lda z:joy_lo
	and #JOY_A|JOY_X
	bit #JOY_X
	bne dead_wait_x_release
	rts

; -----------------------------------------------------------------------------
; trainer_list_redraw ($8C10) — Displays 15 trainer entries from $8C (highlighted if already in list)
; -----------------------------------------------------------------------------
trainer_list_redraw:
	.a16
	; tmp_pos = displayed entry number, tmp2 = written line (0..14),
	; tmp1 = text position (column $12, row 6 and following).
	rep #$20
	lda z:trainer_scroll
	sta z:tmp_pos
	lda #$0000
	sta z:tmp2
	lda #$1206	; column $12, row 6
	sta z:tmp1

; -----------------------------------------------------------------------------
; trainer_list_line ($8C20) — Displays one trainer entry [bank,hi,lo,val]
; -----------------------------------------------------------------------------
trainer_list_line:
	; Address of entry #tmp_pos: the table is split into 4 areas
	; $00:7800 ($1FC entries) then $02/$04/$06:6000 ($7FC entries each).
	rep #$30
	lda #trainer_table
	sta z:ptr_c2
	lda #$0000
	sta z:ptr_c2+2
	lda z:tmp_pos
	sta z:tmp0
	cmp #TRN_BANK0_ENTRIES	; area $00:7800?
	bcc tlist_in_bank0
	cmp #TRN_BANK0_ENTRIES+TRN_PAGE_ENTRIES	; page $02:6000?
	bcc tlist_in_page2
	cmp #TRN_BANK0_ENTRIES+2*TRN_PAGE_ENTRIES	; page $04:6000?
	bcc tlist_in_page4
	cmp #TRN_BANK0_ENTRIES+3*TRN_PAGE_ENTRIES	; (no upper bound: everything else is in page $06)
	bcc tlist_in_page6
tlist_in_page6:	; $8C44
	lda #TRN_SRAM_PAGE
	sta z:ptr_c2
	lda z:ptr_c2+2
	clc
	adc #$0006	; bank $06
	sta z:ptr_c2+2
	lda z:tmp0
	sec
	sbc #TRN_BANK0_ENTRIES+2*TRN_PAGE_ENTRIES
	sta z:tmp0
	bra tlist_entry_addr
tlist_in_page4:	; $8C5B
	lda #TRN_SRAM_PAGE
	sta z:ptr_c2
	lda z:ptr_c2+2
	clc
	adc #$0004	; bank $04
	sta z:ptr_c2+2
	lda z:tmp0
	sec
	sbc #TRN_BANK0_ENTRIES+TRN_PAGE_ENTRIES
	sta z:tmp0
	bra tlist_entry_addr
tlist_in_page2:	; $8C72
	lda #TRN_SRAM_PAGE
	sta z:ptr_c2
	lda z:ptr_c2+2
	clc
	adc #$0002	; bank $02
	sta z:ptr_c2+2
	lda z:tmp0
	sec
	sbc #TRN_BANK0_ENTRIES
	sta z:tmp0
tlist_in_bank0:	; $8C87
	bra tlist_entry_addr
tlist_entry_addr:	; $8C89
	; ptr_c2 += 4 * local index; write the entry on the next line.
	lda z:tmp0
	asl a
	asl a
	sta z:tmp0
	clc
	adc z:ptr_c2
	sta z:ptr_c2
	lda z:tmp1
	jsr set_text_pos
	lda z:tmp1
	clc
	adc #$0001
	sta z:tmp1
	; Code [bank,hi,lo,val] already in the cheat list -> color 6.
	rep #$20
	lda [ptr_c2]
	sta z:code_buf
	ldy #$0002
	lda [ptr_c2],y
	sta z:code_buf+2
	jsr cheat_list_find
	sep #$20
	.a8
	lda z:result
	cmp #$FF	; $FF = not in the list
	beq tlist_print_hex
	lda #$06	; color 6 = already in list
	sta z:text_color
tlist_print_hex:	; $8CBD
	; Display "BBHHLLVV": WRAM address and last value read.
	rep #$20
	.a16
	lda [ptr_c2]
	jsr print_hex_byte
	ldy #$0001
	lda [ptr_c2],y
	jsr print_hex_byte
	iny
	lda [ptr_c2],y
	jsr print_hex_byte
	iny
	lda [ptr_c2],y
	jsr print_hex_byte
	; End after 15 lines or at the last valid entry.
	lda z:tmp_pos
	clc
	adc #$0001
	sta z:tmp_pos
	lda z:tmp2
	inc a
	sta z:tmp2
	cmp #TRN_LIST_LINES
	beq tlist_footer
	cmp z:trainer_valid_count
	beq tlist_footer
	sep #$20
	.a8
	lda #$00
	sta z:text_color
	jmp trainer_list_line
tlist_footer:	; $8CF7
	.a16
	; Game title at the top, then navigation menu $C6B8.
	sep #$20
	.a8
	lda #$00
	sta z:text_color
	sep #$20
	lda #$05
	sta z:text_color
	rep #$20
	.a16
	pha
	php
	rep #$20
	lda #$0802	; column 8, row 2
	jsr set_text_pos
	plp
	pla
	jsr print_cart_title
	sep #$20
	.a8
	lda #$00
	sta z:text_color
	rep #$20
	.a16
	sep #$20
	.a8
	rep #$20
	.a16
	lda #mi_C6B8
	sta z:menu_item_ptr
	lda #$0000
	sta z:menu_item_ptr+2
	jmp menu_run

; -----------------------------------------------------------------------------
; mh_trainer_toggle ($8D2D) — Adds the clicked entry to the cheat list (ON group, desc 0002) or removes it
; -----------------------------------------------------------------------------
mh_trainer_toggle:
	.a8
	; Click on a line: toggle the address in the cheat list.
	rep #$20
	.a16
	lda #$020D	; no effect: nothing is printed before trainer_list_redraw sets its own position
	jsr set_text_pos
	lda z:menu_click_row
	and #$00FF
	clc
	adc z:trainer_scroll
	jsr trainer_get_entry
	jsr cheat_list_find
	sep #$20
	.a8
	lda z:result
	cmp #$FF
	beq ttoggle_add
	; Already present: the entry is cleared (code 7E000000, desc 0, group OFF).
	rep #$20
	.a16
	lda #$007E	; empty code 7E000000
	sta z:code_buf
	stz z:code_buf+2
	lda z:result
	sta z:tmp0
	stz z:tmp1
	stz z:tmp2
	jsr cheat_list_store
	bra ttoggle_done
ttoggle_add:	; $8D61
	.a8
	; Not present: added in the first free entry, description #2, group ON.
	rep #$20
	.a16
	jsr cheat_list_find_free
	rep #$20
	lda z:result
	sta z:tmp0
	lda #$0002	; description #2
	sta z:tmp1
	lda #GROUP_ON
	sta z:tmp2
	jsr cheat_list_store
ttoggle_done:	; $8D79
	jmp trainer_list_redraw

; -----------------------------------------------------------------------------
; mh_trainer_page_up ($8D7C) — Trainer: previous page
; -----------------------------------------------------------------------------
mh_trainer_page_up:
	.a8
	rep #$20
	.a16
	lda z:trainer_scroll
	sec
	sbc #TRN_LIST_LINES
	bmi tpage_up_clamp
	sta z:trainer_scroll
	jmp trainer_list_redraw
tpage_up_clamp:	; $8D8B
	lda #$0000
	sta z:trainer_scroll
	jmp trainer_list_redraw

; -----------------------------------------------------------------------------
; mh_trainer_line_up ($8D93) — Trainer: previous line
; -----------------------------------------------------------------------------
mh_trainer_line_up:
	.a8
	rep #$20
	.a16
	lda z:trainer_scroll
	beq tline_up_done
	dec a
	sta z:trainer_scroll
tline_up_done:	; $8D9C
	jmp trainer_list_redraw

; -----------------------------------------------------------------------------
; mh_trainer_line_down ($8D9F) — Trainer: next line
; -----------------------------------------------------------------------------
mh_trainer_line_down:
	.a8
	rep #$20
	.a16
	lda z:trainer_scroll
	clc
	adc #TRN_LIST_LINES
	cmp z:trainer_valid_count
	bcs tline_down_done
	rep #$20
	lda z:trainer_scroll
	inc a
	sta z:trainer_scroll
tline_down_done:	; $8DB2
	jmp trainer_list_redraw

; -----------------------------------------------------------------------------
; mh_trainer_page_down ($8DB5) — Trainer: next page
; -----------------------------------------------------------------------------
mh_trainer_page_down:
	.a8
	rep #$20
	.a16
	lda z:trainer_scroll
	clc
	adc #TRN_LIST_LINES
	sta z:trainer_scroll
	cmp z:trainer_valid_count
	bcs tpage_down_clamp
	lda z:trainer_scroll
	clc
	adc #TRN_LIST_LINES
	cmp z:trainer_valid_count
	bcs tpage_down_clamp
	jmp trainer_list_redraw
tpage_down_clamp:	; $8DD0
	lda z:trainer_valid_count
	sec
	sbc #TRN_LIST_LINES
	sta z:trainer_scroll
	jmp trainer_list_redraw

; -----------------------------------------------------------------------------
; mh_code_list ($8DDB) — List of the 100 codes with descriptions (scroll $3E) -- orphan branch
; -----------------------------------------------------------------------------
mh_code_list:
	.a8
	; List of the 100 codes (orphan menu branch $C4FB).
	jsr clear_bg1_buffer
	jsr clear_bg2_buffer
	sep #$20
	lda #$00
	sta z:code_list_scroll
	rep #$10

; -----------------------------------------------------------------------------
; code_list_redraw ($8DE9) — Redraws 15 codes from $3E then menu $C587
; -----------------------------------------------------------------------------
code_list_redraw:
	; Clear the 24x15 area from column 3 row 3, then display the
	; description of 15 codes starting at code_list_scroll.
	rep #$20
	.a16
	rep #$20
	lda #$0303	; column 3, row 3
	ldx #$0018	; width 24
	ldy #TRN_LIST_LINES
	jsr clear_text_rect
	rep #$20
	lda #$0303
	sta z:tmp_pos
	jsr set_text_pos
	ldy #$0000
clist_line_loop:	; $8E06
	sep #$20
	.a8
	tya
	clc
	adc z:code_list_scroll
	sta z:cheat_index
	jsr cheat_list_load
	jsr print_cheat_desc
	rep #$20
	.a16
	lda z:tmp_pos
	clc
	adc #$0001
	sta z:tmp_pos
	jsr set_text_pos
	iny
	cpy #TRN_LIST_LINES
	bne clist_line_loop
	; No selection bar, then menu $C587.
	lda #$0000
	sta z:highlight_pos
	sta z:highlight_len
	sep #$20
	.a8
	rep #$20
	.a16
	lda #mi_C587
	sta z:menu_item_ptr
	lda #$0000
	sta z:menu_item_ptr+2
	jmp menu_run

; -----------------------------------------------------------------------------
; mh_cycle_activation ($8E3F) — Activation method $45: OFF/ON/A/B
; -----------------------------------------------------------------------------
mh_cycle_activation:
	.a8
	sep #$20
	lda z:activation_method
	inc a
	cmp #GROUP_B+1
	bne activation_store
	lda #$00
activation_store:	; $8E4A
	sta z:activation_method
	rep #$20
	.a16
	lda z:menu_head_ptr
	sta z:menu_item_ptr
	lda z:menu_head_ptr+2
	sta z:menu_item_ptr+2
	jmp menu_run

; -----------------------------------------------------------------------------
; mh_code_list_page_up ($8E59) — Code list: previous page
; -----------------------------------------------------------------------------
mh_code_list_page_up:
	.a8
	sep #$20
	lda z:code_list_scroll
	sec
	sbc #TRN_LIST_LINES
	bmi clist_page_up_clamp
	sta z:code_list_scroll
	jmp code_list_redraw
clist_page_up_clamp:	; $8E67
	lda #$00
	sta z:code_list_scroll
	jmp code_list_redraw

; -----------------------------------------------------------------------------
; mh_code_list_line_up ($8E6E) — Code list: previous line
; -----------------------------------------------------------------------------
mh_code_list_line_up:
	sep #$20
	lda z:code_list_scroll
	beq clist_line_up_done
	dec a
	sta z:code_list_scroll
clist_line_up_done:	; $8E77
	jmp code_list_redraw

; -----------------------------------------------------------------------------
; mh_code_list_page_down ($8E7A) — Code list: next page (max 85)
; -----------------------------------------------------------------------------
mh_code_list_page_down:
	sep #$20
	lda z:code_list_scroll
	clc
	adc #TRN_LIST_LINES
	cmp #CHEAT_COUNT-TRN_LIST_LINES	; last page: codes 85..99
	bcs clist_page_down_clamp
	sta z:code_list_scroll
	jmp code_list_redraw
clist_page_down_clamp:	; $8E8A
	lda #CHEAT_COUNT-TRN_LIST_LINES
	sta z:code_list_scroll
	jmp code_list_redraw

; -----------------------------------------------------------------------------
; mh_code_list_line_down ($8E91) — Code list: next line
; -----------------------------------------------------------------------------
mh_code_list_line_down:
	sep #$20
	lda z:code_list_scroll
	cmp #CHEAT_COUNT-TRN_LIST_LINES
	beq clist_line_down_done
	inc a
	sta z:code_list_scroll
clist_line_down_done:	; $8E9C
	jmp code_list_redraw

; -----------------------------------------------------------------------------
; mh_code_edit ($8E9F) — Code edit: loads entry $3E+$64 into $37-$3D
; -----------------------------------------------------------------------------
mh_code_edit:
	; Copy the clicked entry into edit_code; its group becomes the
	; displayed activation method.
	jsr clear_bg1_buffer
	jsr clear_bg2_buffer
	sep #$20
	lda z:code_list_scroll
	clc
	adc z:menu_click_row
	sta z:cheat_index
	jsr cheat_list_load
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
	sep #$20
	lda z:edit_code+6
	sta z:activation_method

; -----------------------------------------------------------------------------
; code_edit_redraw ($8ED3) — CURRENT CODE / DESCRIPTION / ACTIVE METHOD screen then menu $C634
; -----------------------------------------------------------------------------
code_edit_redraw:
	rep #$20
	.a16
	lda #$0202
	jsr set_text_pos
	lda #txt_current_code
	sta z:text_ptr
	lda #$0000
	sta z:text_ptr+2
	jsr print_string
	lda #$0206
	jsr set_text_pos
	lda #txt_current_description
	sta z:text_ptr
	lda #$0000
	sta z:text_ptr+2
	jsr print_string
	lda #$1202
	jsr set_text_pos
	lda #txt_active_method
	sta z:text_ptr
	lda #$0000
	sta z:text_ptr+2
	jsr print_string
	php
	rep #$20
	lda #txt_0_1_2_3_2
	sta z:text_ptr
	lda #$0000
	sta z:text_ptr+2
	lda #$070C
	jsr print_text_at
	plp
	pha
	php
	rep #$20
	lda #$0304
	jsr set_text_pos
	plp
	pla
	lda z:edit_code
	jsr print_hex_byte
	lda z:edit_code+1
	jsr print_hex_byte
	lda z:edit_code+2
	jsr print_hex_byte
	lda z:edit_code+3
	jsr print_hex_byte
	pha
	php
	rep #$20
	lda #$0308
	jsr set_text_pos
	plp
	pla
	jsr print_cheat_desc
	jsr copy_desc_line
	rep #$20
	pha
	php
	rep #$20
	lda #$0501	; column 5, row 1
	jsr set_text_pos
	plp
	pla
	sep #$20
	.a8
	; Debug display of a stale value: none of the routines called above sets
	; result, so (5,1) shows whatever result held on entry: the key code from
	; mh_param_desc_key / mh_param_value_key, or a leftover value when coming
	; from mh_code_edit (checked in the emulator: a preset result of $A5 is
	; shown as "A5").
	lda z:result
	jsr print_hex_byte
	sep #$20
	rep #$20
	.a16
	lda #mi_C634
	sta z:menu_item_ptr
	lda #$0000
	sta z:menu_item_ptr+2
	jmp menu_run

; -----------------------------------------------------------------------------
; copy_desc_line ($8F7A) — Copies 26 bytes of row 8 of the BG1 buffer to $7E:007E; nothing reads them (no visible effect)
; -----------------------------------------------------------------------------
copy_desc_line:
	; Source: BG1 buffer row 8, column 3 (offset row*32+column).
	; Bug: the same A = $007E is used as the low pointer and the bank of
	; ptr_c6, hence a destination $7E:007E instead of a BIOS buffer.
	; The 16-bit copy (26 words at byte steps) writes $7E:007E-$7E:0098; no BIOS
	; code reads that WRAM area, so the copy has no visible effect. The intended
	; destination is unknown.
	rep #$20
	lda #$0308
	sta z:tmp1
	lda #.loword(bg1_tiles)
	sta z:ptr_c2
	lda #^bg1_tiles	; bank $7E... and also low address of ptr_c6 (bug)
	sta z:ptr_c2+2
	sta z:ptr_c6
	sta z:ptr_c6+2
	lda #$0000
	sta z:tmp2
	sep #$20
	.a8
	lda z:tmp1
	rep #$20
	.a16
	asl a
	asl a
	asl a
	asl a
	asl a
	sta z:tmp0
	lda #$0000
	sep #$20
	.a8
	lda z:tmp1+1
	rep #$20
	.a16
	clc
	adc z:tmp0
copy_desc_loop:	; $8FAD
	sta z:tmp0
	tay
	lda [ptr_c2],y
	ldy z:tmp2
	sta [ptr_c6],y
	rep #$20
	lda z:tmp0
	inc a
	sta z:tmp0
	lda z:tmp2
	inc a
	sta z:tmp2
	cmp #$001A	; 26 characters
	bne copy_desc_loop
	rts

; -----------------------------------------------------------------------------
; mh_param_desc_key ($8FC8) — Description / keyboard click: only shows the pointed key code in hex at (1,1)
; -----------------------------------------------------------------------------
mh_param_desc_key:
	.a8
	; Handler of the description row (mi_C67D) and of the keyboard (mi_C690).
	; Displays at (1,1) the character code of the pointed tile, then
	; code_edit_redraw shows it again at (5,1). Nothing else: edit_code is
	; never modified, description editing is not implemented.
	; Tile -> character code conversion: tiles 0-$25 +$41, $26-$3F unchanged,
	; $40+ -$18. It gives the right ASCII code for A-Z and 0-9 only (e.g. the
	; keyboard's "-" tile $52 gives $3A, space $59 gives $41).
	rep #$20
	.a16
	lda #$0101
	jsr set_text_pos
	jsr char_under_pointer
	sep #$20
	.a8
	lda z:result
	cmp #$26	; tiles 0-$25: letters and symbols
	bcc desc_key_letter
	cmp #$40
	bcs desc_key_above_40
	bra desc_key_show
desc_key_above_40:	; $8FE1
	sec
	sbc #$18
	sta z:result
	bra desc_key_show
desc_key_letter:	; $8FE8
	clc
	adc #$41
	sta z:result
desc_key_show:	; $8FED
	lda z:result
	jsr print_hex_byte
	jsr wait_vblank
	jsr upload_text_buffers
	jmp code_edit_redraw

; -----------------------------------------------------------------------------
; mh_param_value_key ($8FFB) — Code digits click: only shows the pointed tile number in hex at (1,1)
; -----------------------------------------------------------------------------
mh_param_value_key:
	; Handler of the code row (mi_C66A). Same as above without conversion: the
	; raw tile number is displayed (and again at (5,1) by code_edit_redraw);
	; edit_code is never modified, value editing is not implemented.
	; No effect: the $FF test never succeeds. mh_code_edit clears BG1, which then
	; only holds text tiles (char_to_tile yields at most $B2) and cleared cells.
	rep #$20
	.a16
	lda #$0101
	jsr set_text_pos
	jsr char_under_pointer
	sep #$20
	.a8
	lda z:result
	cmp #$FF
	beq value_key_done
	lda z:result
	jsr print_hex_byte
	jsr wait_vblank
	jsr upload_text_buffers
value_key_done:	; $9019
	jmp code_edit_redraw

; -----------------------------------------------------------------------------
; mh_param_accept ($901C) — ACCEPT: rewrites entry $76 (code $37.., desc $7B, group $45)
; -----------------------------------------------------------------------------
mh_param_accept:
	; Copy edit_code back into entry cheat_index: cheat_list_store
	; expects the description in native order (hence xba) and the group.
	sep #$20
	lda z:edit_code
	sta z:code_buf
	lda z:edit_code+1
	sta z:code_buf+1
	lda z:edit_code+2
	sta z:code_buf+2
	lda z:edit_code+3
	sta z:code_buf+3
	lda z:edit_code+4
	sta z:code_buf+4
	lda z:edit_code+5
	sta z:code_buf+5
	lda z:edit_code+6
	sta z:code_buf+6
	rep #$20
	.a16
	stz z:tmp0
	stz z:tmp1
	stz z:tmp2
	sep #$20
	.a8
	lda z:cheat_index
	sta z:tmp0
	rep #$20
	.a16
	lda z:code_buf+4
	xba
	sta z:tmp1
	sep #$20
	.a8
	lda z:activation_method
	sta z:tmp2
	jsr cheat_list_store
	jmp mh_code_list
