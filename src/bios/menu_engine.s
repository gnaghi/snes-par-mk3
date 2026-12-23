; menu_engine.s — menu engine (mouse/joypad, items, drawing)
; Part of the ca65 source of the Datel Pro Action Replay MK3 BIOS (v1.0U/v1.0G).
; Originally generated from the ROM dumps by tools/emit.py; now maintained by hand.

.include "common.inc"

.import draw_pointer_sprite, keyboard_snap_pointer, move_pointer, print_string, put_char, read_joypads
.import read_mice, set_text_pos, txt_x, upload_text_buffers, wait_vblank
.export menu_run

.segment "MENU_ENGINE"


; -----------------------------------------------------------------------------
; menu_run ($9CA1) — Menu engine: $47/$49 = item list, draws all items then loops on pointer/selection
; -----------------------------------------------------------------------------
menu_run:
	.a16
	.i16
	; Common entry point for all screens: the caller puts in $47 (menu_item_ptr)
	; the address of the first item of a linked list (data/menus.s). menu_run never
	; returns: it exits through jml [$61C2] to the clicked item's handler, which
	; itself ends by calling menu_run again (stack and tmp0-2 restored before the jump).
	; Flow:
	;   1. draw all items (box on BG2 + content according to the type);
	;   2. loop: for each item, test whether the pointer is inside its rectangle;
	;   3. hovered item: content (selection bar for lists/keypad) + help;
	;      if A/X/B/Y is pressed: box in color 7, wait for release,
	;      then jump to the handler;
	;   4. nothing hovered (or no button): menu_idle reads mouse/pad, moves the
	;      pointer, sends the text buffers, clears the help, and starts over.
	pha
	phx
	phy
	php
	rep #$20
	lda z:tmp0
	pha
	lda z:tmp1
	pha
	lda z:tmp2
	pha
	lda #$000E	; debug identifier (never read back)
	sta z:trace_id
	sep #$20
	.a8
	lda #$00
	sta z:keyboard_mode
	rep #$10
	stz z:menu_hover
	stz z:joy_lo
	rep #$20
	.a16
	; Remember the list head: menu_item_ptr is then used as the traversal cursor.
	lda z:menu_item_ptr
	sta z:menu_head_ptr
	lda z:menu_item_ptr+2
	sta z:menu_head_ptr+2

; -----------------------------------------------------------------------------
; menu_draw_loop ($9CCB) — Draws each item (box + content) of the list
; -----------------------------------------------------------------------------
menu_draw_loop:
	sep #$20
	.a8
	lda #MENU_COLOR_BOX
	sta z:text_color
	lda #MENU_LAYER_BG2
	sta z:text_layer
	jsr menu_draw_box
	jsr menu_draw_content
	; Next item = MI_NEXT field. The list ends with a MENU_END "item"
	; reduced to a null word: stop when the pointed word is 0.
	rep #$20
	.a16
	rep #$10
	ldy #MI_NEXT
	lda [menu_item_ptr],y
	sta z:menu_item_ptr
	lda [menu_item_ptr],y	; word 0 of the next item: 0 = MENU_END
	beq menu_draw_done
	jmp menu_draw_loop
menu_draw_done:	; $9CED
	jsr wait_vblank
	jsr upload_text_buffers

; -----------------------------------------------------------------------------
; menu_input_loop ($9CF3) — Main loop: tests pointer hover over items ($35,$36)
; -----------------------------------------------------------------------------
menu_input_loop:
	; Each loop iteration restarts from the first item.
	rep #$20
	rep #$10
	lda z:menu_head_ptr
	sta z:menu_item_ptr
	lda z:menu_head_ptr+2
	sta z:menu_item_ptr+2

; -----------------------------------------------------------------------------
; menu_hit_test ($9CFF) — Tests whether the pointer is inside the current item rectangle
; -----------------------------------------------------------------------------
menu_hit_test:
	sep #$20
	.a8
	lda #$00
	sta z:keyboard_mode
	; Hit rectangle in pixels (the box covers width+2 x height+2 cells):
	;   column*8+3 < X <= (column+width+2)*8-5
	;   row*8+1    < Y <= (row+height+2)*8-6
	ldy #MI_COL
	lda [menu_item_ptr],y
	asl a
	asl a
	asl a
	clc
	adc #$03
	cmp z:pointer_x
	bcs menu_hit_next
	ldy #MI_COL
	lda [menu_item_ptr],y
	sta z:tmp0
	ldy #MI_WIDTH
	lda [menu_item_ptr],y
	inc a	; +2: both box edges
	inc a
	clc
	adc z:tmp0
	asl a
	asl a
	asl a
	sec
	sbc #$05
	cmp z:pointer_x
	bcc menu_hit_next
	ldy #MI_ROW
	lda [menu_item_ptr],y
	asl a
	asl a
	asl a
	clc
	adc #$01
	cmp z:pointer_y
	bcs menu_hit_next
	ldy #MI_ROW
	lda [menu_item_ptr],y
	sta z:tmp0
	ldy #MI_HEIGHT
	lda [menu_item_ptr],y
	inc a	; +2: both box edges
	inc a
	clc
	adc z:tmp0
	asl a
	asl a
	asl a
	sec
	sbc #$06
	cmp z:pointer_y
	bcc menu_hit_next
	jmp menu_item_hovered
menu_hit_next:	; $9D5C
	; Pointer outside this item: go to the next one; end of list -> menu_idle.
	rep #$20
	.a16
	rep #$10
	ldy #MI_NEXT
	lda [menu_item_ptr],y
	sta z:menu_item_ptr
	lda [menu_item_ptr],y
	beq menu_hit_none
	jmp menu_hit_test
menu_hit_none:	; $9D6E
	jmp menu_idle

; -----------------------------------------------------------------------------
; menu_item_hovered ($9D71) — Item hovered: content + help; if A/X/B/Y pressed, flash, wait for release then jml [$61C2] to the handler
; -----------------------------------------------------------------------------
menu_item_hovered:
	.a8
	; Content is redrawn on every pass: for lists and keypads,
	; menu_draw_list_cursor moves the bar and computes the pointed
	; row/column ($64/$65) for the handler.
	sep #$20
	lda #$01	; "an item is hovered" flag
	sta z:menu_hover
	jsr menu_draw_content
	jsr menu_draw_help
	rep #$20
	.a16
	rep #$10
	; Item handler -> $C2 (vector of the final jml).
	ldy #MI_HANDLER
	lda [menu_item_ptr],y
	sta z:ptr_c2
	ldy #MI_HANDLER+2
	lda [menu_item_ptr],y
	sta z:ptr_c2+2
	sep #$20
	.a8
	sep #$20
	; Click = A or X ($4218) or B or Y ($4219).
	lda z:joy_lo
	and #JOY_A|JOY_X
	bne menu_activate
	lda z:joy_hi
	and #>(JOY_B|JOY_Y)
	bne menu_activate
	bra menu_idle
menu_activate:	; $9DA1
	; Click: box redrawn in the "pressed" color, displayed immediately.
	sep #$20
	lda #MENU_COLOR_PRESSED
	sta z:text_color
	lda #MENU_LAYER_BG2
	sta z:text_layer
	jsr menu_draw_box
	lda #MENU_COLOR_TEXT
	sta z:text_color
	jsr wait_vblank
	jsr upload_text_buffers
menu_wait_release:	; $9DB8
	; Wait for all 4 buttons to be released so that a single press does not
	; also trigger the item at the same place on the next screen.
	rep #$20
	.a16
	lda #$0000
	sta z:joy_lo
	jsr wait_vblank
	jsr read_joypads
	sep #$20
	.a8
	lda z:joy_hi
	and #>(JOY_B|JOY_Y)
	bne menu_wait_release
	lda z:joy_lo
	and #JOY_A|JOY_X
	bne menu_wait_release
	; Forget the selection bar (the next screen is blank), restore the
	; registers and temporaries saved on entry, then jump to the handler.
	rep #$20
	.a16
	lda #$0000
	sta z:joy_lo
	lda #$0000
	sta z:highlight_len
	rep #$20
	pla
	sta z:tmp2
	pla
	sta z:tmp1
	pla
	sta z:tmp0
	plp
	ply
	plx
	pla
	jml [sram_dp+ptr_c2]

; -----------------------------------------------------------------------------
; menu_idle ($9DF1) — Nothing hovered: mouse, pointer sprite, pad, pointer movement, screen DMA, clears help line
; -----------------------------------------------------------------------------
menu_idle:
	sep #$20
	.a8
	lda #$00
	sta z:menu_hover
	; No effect: leftover A button test; both outcomes of the beq lead to the
	; next instruction (menu_idle_poll).
	lda z:joy_lo
	and #JOY_A|JOY_X
	bit #JOY_A	; no effect (see above)
	beq menu_idle_poll
menu_idle_poll:	; $9DFF
	jsr wait_vblank
	jsr read_mice
	jsr draw_pointer_sprite
	jsr read_joypads
	jsr move_pointer
	jsr upload_text_buffers
	; Clear the help row (31 spaces): it is rewritten if an item is hovered.
	rep #$20
	.a16
	lda #MENU_HELP_ROW
	jsr set_text_pos
	lda #txt_x
	sta z:text_ptr
	lda #^txt_x
	sta z:text_ptr+2
	jsr print_string
	jmp menu_input_loop

; -----------------------------------------------------------------------------
; menu_draw_box ($9E29) — Draws an item box (tiles $EE+0..8) on BG2
; -----------------------------------------------------------------------------
menu_draw_box:
	.a8
	; Box of (width+2) x (height+2) tiles starting at (row, column),
	; with the 9 tiles of the current style: box_tile_base + MENU_BOX_*.
	; Top row: corner, width x edge, corner.
	rep #$20
	.a16
	rep #$10
	ldy #MI_ROW
	lda [menu_item_ptr],y
	jsr set_text_pos
	sep #$20
	.a8
	lda z:box_tile_base	; top-left corner
	jsr put_char
	ldy #MI_WIDTH
	lda [menu_item_ptr],y
	; No effect: ldx #$0000 is overwritten by tax. With X 16-bit, tax copies
	; B:A, and B is NOT 0 here: put_char leaves the high byte of its screen
	; address ($6A-$6C) in B, so X = $6Axx-$6Cxx. Harmless: the first put_char
	; of the loop executes sep #$10, which clears the high byte of X before the
	; first dex, so the loop still runs exactly MI_WIDTH times (checked in the
	; emulator on the main menu boxes).
	ldx #$0000
	tax
box_top_loop:	; $9E45
	lda z:box_tile_base
	inc a	; top edge
	jsr put_char
	dex
	bne box_top_loop
	lda z:box_tile_base
	inc a	; top-right corner
	inc a
	jsr put_char
	; Middle rows: tmp1 = relative row number (1..height), tmp0 = countdown.
	ldx #$0001
	stx z:tmp1
	ldx #$0000
	stx z:tmp0
	ldy #MI_HEIGHT
	lda [menu_item_ptr],y
	sta z:tmp0
box_side_row:	; $9E66
	rep #$20
	.a16
	ldy #MI_ROW
	lda z:tmp1
	clc
	adc [menu_item_ptr],y	; row + tmp1, column unchanged (high byte)
	jsr set_text_pos
	sep #$20
	.a8
	lda z:box_tile_base
	clc
	adc #MENU_BOX_LEFT
	jsr put_char
	rep #$20
	.a16
	ldy #MI_WIDTH
	lda [menu_item_ptr],y
	and #$00FF
	ldx #$0000
	tax
box_fill_loop:	; $9E8B
	lda z:box_tile_base
	clc
	adc #MENU_BOX_FILL
	jsr put_char
	dex
	bne box_fill_loop
	sep #$20
	.a8
	lda z:box_tile_base
	clc
	adc #MENU_BOX_RIGHT
	jsr put_char
	lda z:tmp1
	clc
	adc #$01
	sta z:tmp1
	lda z:tmp0
	sec
	sbc #$01
	sta z:tmp0
	cmp #$00
	bne box_side_row
	; Bottom row (row + height + 1).
	rep #$20
	.a16
	ldy #MI_ROW
	lda [menu_item_ptr],y
	clc
	adc z:tmp1	; row + height + 1
	jsr set_text_pos
	sep #$20
	.a8
	lda z:box_tile_base
	clc
	adc #MENU_BOX_BL
	jsr put_char
	ldy #MI_WIDTH
	lda [menu_item_ptr],y
	ldx #$0000
	tax
box_bottom_loop:	; $9ED3
	lda z:box_tile_base
	clc
	adc #MENU_BOX_BOTTOM
	jsr put_char
	dex
	bne box_bottom_loop
	lda z:box_tile_base
	clc
	adc #MENU_BOX_BR
	jsr put_char
	sep #$20
	lda #MENU_COLOR_TEXT
	sta z:text_color
	lda #MENU_LAYER_BG1
	sta z:text_layer
	rts

; -----------------------------------------------------------------------------
; menu_draw_content ($9EF1) — Dispatch by item type (type*3 + $9F19) via jmp ($614D)
; -----------------------------------------------------------------------------
menu_draw_content:
	; Draw the content according to the type: indirect jump through menu_type_table
	; (3 bytes per entry -> address = table + 3*type).
	rep #$20
	.a16
	lda #$000F
	sta z:trace_id
	rep #$20
	stz z:tmp0
	sep #$20
	.a8
	ldy #MI_TYPE
	lda [menu_item_ptr],y
	asl a	; tmp0 = 3 * type
	sta z:tmp0
	lda [menu_item_ptr],y
	clc
	adc z:tmp0
	sta z:tmp0
	rep #$20
	.a16
	lda #menu_type_table
	adc z:tmp0	; carry clear (clc + small sum)
	sta z:tmp0
	jmp (sram_dp+tmp0)	; to menu_type_table + 3*type

; -----------------------------------------------------------------------------
; menu_type_table ($9F19) — Table of 4 jmp: type 0 button, 1 list, 2 cycling option, 3 keyboard
; -----------------------------------------------------------------------------
menu_type_table:
	jmp menu_draw_button
menu_type_1_list:	; $9F1C
	jmp menu_draw_list_cursor
menu_type_2_option:	; $9F1F
	jmp menu_draw_option
menu_type_3_keypad:	; $9F22
	jmp menu_draw_list_cursor

; -----------------------------------------------------------------------------
; menu_draw_option ($9F25) — Type 2: displays the text selected by the item DP variable, centered
; -----------------------------------------------------------------------------
menu_draw_option:
	; Cyclic option: the item's DP variable (MI_VAR) gives the choice number;
	; its label is long pointer #i starting at MI_CHOICES (4 bytes each).
	rep #$20
	lda #$0010
	sta z:trace_id
	rep #$20
	lda #$0000
	ldy #MI_VAR
	lda [menu_item_ptr],y
	sta z:tmp0
	lda #$0000
	sep #$20
	.a8
	lda (tmp0)	; current choice number (item's DP variable)
	asl a	; 4 bytes per label
	asl a
	clc
	adc #MI_CHOICES
	tay
	rep #$20
	.a16
	lda [menu_item_ptr],y
	sta z:ptr_c2
	iny
	iny
	lda [menu_item_ptr],y
	sta z:ptr_c2+2
	sep #$20
	.a8
	; Centering: printable length (codes >= $0E), then
	;   column = (width - length)/2 + 1, row = height/2 + 1
	; relative to the box corner.
	rep #$10
	ldy #$0000
	ldx #$0000
	stx z:tmp_pos
	stx z:centered_pos
option_len_loop:	; $9F5F
	lda [ptr_c2],y
	cmp #MENU_PRINTABLE
	bcc option_len_next
	inx	; count printable characters
option_len_next:	; $9F66
	iny
	cmp #$00
	bne option_len_loop
	stx z:tmp_pos
	ldy #MI_WIDTH
	lda [menu_item_ptr],y
	sec
	sbc z:tmp_pos
	lsr a
	inc a
	sta z:centered_pos	; column offset
	ldy #MI_HEIGHT
	lda [menu_item_ptr],y
	lsr a
	inc a
	sta z:centered_pos+1	; row offset
	rep #$20
	.a16
	lda z:centered_pos
	xba	; position = (column << 8) | row
	sta z:centered_pos
	ldy #MI_ROW
	lda [menu_item_ptr],y
	clc
	adc z:centered_pos
	jsr set_text_pos
	lda z:ptr_c2
	sta z:text_ptr
	lda z:ptr_c2+2
	sta z:text_ptr+2
	jsr print_string
	sep #$20
	.a8
	lda #MENU_COLOR_TEXT
	sta z:text_color
	rts

; -----------------------------------------------------------------------------
; menu_draw_button ($9FA6) — Type 0: displays item text 2, centered
; -----------------------------------------------------------------------------
menu_draw_button:
	.a16
	; Button: MI_TEXT2 label centered in the box (same computation as menu_draw_option).
	rep #$20
	lda #$0011
	sta z:trace_id
	rep #$20
	rep #$10
	ldx #$0000
	stx z:tmp_pos
	stx z:centered_pos
	ldy #MI_TEXT2
	lda [menu_item_ptr],y
	sta z:ptr_c2
	iny
	iny
	lda [menu_item_ptr],y
	sta z:ptr_c2+2
	ldy #$0000
	sep #$20
button_len_loop:	; $9FCA
	.a8
	lda [ptr_c2],y
	cmp #MENU_PRINTABLE
	bcc button_len_next
	inx
button_len_next:	; $9FD1
	iny
	cmp #$00
	bne button_len_loop
	stx z:tmp_pos
	ldy #MI_WIDTH
	lda [menu_item_ptr],y
	sec
	sbc z:tmp_pos
	lsr a
	inc a
	sta z:centered_pos
	ldy #MI_HEIGHT
	lda [menu_item_ptr],y
	lsr a
	inc a
	sta z:centered_pos+1
	rep #$20
	.a16
	lda z:centered_pos
	xba
	sta z:centered_pos
	ldy #MI_ROW
	lda [menu_item_ptr],y
	clc
	adc z:centered_pos
	jsr set_text_pos
	; No effect: the two reads of MI_TEXT2 and MI_TEXT2+2 are immediately
	; overwritten by ptr_c2, which already holds the same pointer (loaded from
	; MI_TEXT2 at the start of the routine).
	ldy #MI_TEXT2
	lda [menu_item_ptr],y
	lda z:ptr_c2
	sta z:text_ptr
	ldy #MI_TEXT2+2
	lda [menu_item_ptr],y
	lda z:ptr_c2+2
	sta z:text_ptr+2
	jsr print_string
	sep #$20
	.a8
	lda #MENU_COLOR_TEXT
	sta z:text_color
	lda z:menu_hover	; no effect: both callers ignore A (menu_draw_help reloads it)
	rts

; -----------------------------------------------------------------------------
; menu_draw_help ($A01D) — Displays item text 1 (help) centered on row $1A
; -----------------------------------------------------------------------------
menu_draw_help:
	; Help of the hovered item (MI_TEXT1) centered on row 26:
	; column = (33 - length)/2. The whole row is cleared first.
	sep #$20
	lda #MENU_COLOR_HILITE
	sta z:text_color
	rep #$20
	.a16
	rep #$10
	ldx #$0000
	stz z:tmp_pos
	stz z:centered_pos
	ldy #MI_TEXT1
	lda [menu_item_ptr],y
	sta z:ptr_c2
	ldy #MI_TEXT1+2
	lda [menu_item_ptr],y
	sta z:ptr_c2+2
	sep #$20
	.a8
	ldy #$0000
help_len_loop:	; $A041
	lda [ptr_c2],y
	cmp #MENU_PRINTABLE
	bcc help_len_next
	inx
help_len_next:	; $A048
	iny
	cmp #$00
	bne help_len_loop
	txa	; printable length
	sta z:tmp_pos
	lda #MENU_HELP_WIDTH
	sec
	sbc z:tmp_pos
	lsr a
	sta z:centered_pos
	lda #MENU_HELP_ROW
	sta z:centered_pos+1
	rep #$20
	.a16
	lda z:centered_pos
	xba
	sta z:centered_pos
	and #$00FF
	jsr set_text_pos
	lda #txt_x
	sta z:text_ptr
	lda #^txt_x
	sta z:text_ptr+2
	jsr print_string
	rep #$20
	lda z:centered_pos
	jsr set_text_pos
	ldy #MI_TEXT1
	lda [menu_item_ptr],y
	sta z:text_ptr
	ldy #MI_TEXT1+2
	lda [menu_item_ptr],y
	sta z:text_ptr+2
	jsr print_string
	sep #$20
	.a8
	lda #MENU_COLOR_TEXT
	sta z:text_color
	rts

; -----------------------------------------------------------------------------
; menu_draw_list_cursor ($A095) — Types 1/3: erases the old bar, computes pointed row/column ($64/$65), draws the selection bar
; -----------------------------------------------------------------------------
menu_draw_list_cursor:
	.a16
	; Lists (type 1) and keypads (type 3), hovered item only:
	;   1. keypad: the pointer moves with the pad from key to key (keyboard_mode);
	;   2. erase the old bar (box interior tiles, BG2);
	;   3. if the pointer is inside the box interior: new bar with tile $90
	;      (full width for a list, one cell for a keypad);
	;   4. pointed row/column relative to the interior -> $64/$65.
	sep #$20
	.a8
	rep #$10
	lda #$00
	sta z:keyboard_mode
	ldy #MI_TYPE
	lda [menu_item_ptr],y
	cmp #MENU_KEYPAD
	bne listcur_erase_old
	jsr keyboard_snap_pointer	; pointer snapped to keys
	lda #$01
	sta z:keyboard_mode
listcur_erase_old:	; $A0AD
	rep #$20
	.a16
	lda #$0012
	sta z:trace_id
	lda z:highlight_pos	; previous bar (0 = none)
	beq listcur_test_top
	jsr set_text_pos
	ldy z:highlight_len
	cpy #$0000
	beq listcur_test_top
	sep #$20
	.a8
	lda #MENU_LAYER_BG2
	sta z:text_layer
	lda #MENU_COLOR_BOX
	sta z:text_color
listcur_erase_loop:	; $A0CC
	lda z:box_tile_base
	clc
	adc #MENU_BOX_FILL
	jsr put_char
	dey
	bne listcur_erase_loop
listcur_test_top:	; $A0D7
	; Box interior in pixels: (row+1)*8 <= Y, (column+1)*8 <= X, right/bottom
	; bounds = start + size*8 - 1. Outside the interior: nothing else.
	sep #$20
	lda #MENU_LAYER_BG1
	sta z:text_layer
	rep #$20
	.a16
	lda #$0000
	ldy #$0000
	sty z:tmp0
	sep #$20
	.a8
	ldy #MI_ROW
	lda [menu_item_ptr],y
	inc a
	asl a
	asl a
	asl a
	dec a	; (row+1)*8 - 1
	sta z:tmp0
	cmp z:pointer_y
	bcc listcur_test_bottom
	rts
listcur_test_bottom:	; $A0FA
	ldy #MI_HEIGHT
	lda [menu_item_ptr],y
	asl a
	asl a
	asl a
	clc
	adc z:tmp0
	sec
	sbc #$01
	cmp z:pointer_y
	bcs listcur_test_left
	rts
listcur_test_left:	; $A10D
	lda #$00
	ldy #$0000
	sty z:tmp0
	sep #$20
	ldy #MI_COL
	lda [menu_item_ptr],y
	inc a
	asl a
	asl a
	asl a
	dec a	; (column+1)*8 - 1
	sta z:tmp0
	cmp z:pointer_x
	bcc listcur_test_right
	rts
listcur_test_right:	; $A127
	ldy #MI_WIDTH
	lda [menu_item_ptr],y
	asl a
	asl a
	asl a
	clc
	adc z:tmp0
	sec
	sbc #$01
	cmp z:pointer_x
	bcs listcur_inside
	rts
listcur_inside:	; $A13A
	; tmp0 = pointed row (Y/8); keypad: tmp0+1 = pointed column (X/8),
	; otherwise tmp0+1 stays 0.
	sep #$20
	lda #MENU_LAYER_BG2
	sta z:text_layer
	lda z:pointer_y
	lsr a
	lsr a
	lsr a
	sta z:tmp0
	ldy #MI_TYPE
	lda [menu_item_ptr],y
	cmp #MENU_KEYPAD
	bne listcur_bar_col
	lda z:pointer_x
	lsr a
	lsr a
	lsr a
	sta z:tmp0+1	; pointed column (keypad only)
listcur_bar_col:	; $A157
	; Start column of the bar (high byte of the position):
	;   list  : column+1 (box interior) + 0;
	;   keypad: column-2 + X/8. Only correct for an item at column 2; all
	;           five MENU_KEYPAD items (mi_C2A9, mi_C308, mi_C66A, mi_C67D,
	;           mi_C690 in data/menus.s) are at column 2, so it always works.
	ldy #MI_TYPE
	lda [menu_item_ptr],y
	cmp #MENU_KEYPAD
	bne listcur_bar_col_list
	ldy #MI_COL
	lda [menu_item_ptr],y
	dec a
	dec a
	jmp listcur_bar_pos
listcur_bar_col_list:	; $A16A
	ldy #MI_COL
	lda [menu_item_ptr],y
	inc a
listcur_bar_pos:	; $A170
	rep #$20
	.a16
	xba	; start column in the high byte
	clc
	adc z:tmp0
	sta z:tmp0
	sta z:highlight_pos	; remembered to erase it on the next pass
	jsr set_text_pos
	; Bar width: MI_WIDTH (list) or 1 (keypad).
	lda #$0000
	sep #$20
	.a8
	ldy #MI_WIDTH
	lda [menu_item_ptr],y
	tay
	sty z:highlight_len
	ldy #MI_TYPE
	lda [menu_item_ptr],y
	cmp #MENU_KEYPAD
	bne listcur_bar_draw
	ldy #$0001
	sty z:highlight_len
listcur_bar_draw:	; $A198
	ldy z:highlight_len
	lda z:text_color
	pha	; save current color
	lda #MENU_COLOR_HILITE
	sta z:text_color
listcur_bar_loop:	; $A1A1
	lda #MENU_BAR_TILE
	jsr put_char
	dey
	bne listcur_bar_loop
	pla
	sta z:text_color
	; Pointed row and column, relative to the box interior (0 = first cell):
	; read by the handlers (mh_select_game, mh_editor_pick_entry, mh_editor_set_cursor...).
	php
	sep #$10	; 8-bit index during the computation
	.i8
	ldx #MENU_LAYER_BG1
	stx z:text_layer
	sep #$20
	ldy #MI_ROW
	lda [menu_item_ptr],y
	sta z:tmp0
	lda z:pointer_y
	lsr a
	lsr a
	lsr a
	sec
	sbc z:tmp0
	dec a
	sta z:menu_click_row
	ldy #MI_COL
	lda [menu_item_ptr],y
	sta z:tmp0
	lda z:pointer_x
	lsr a
	lsr a
	lsr a
	sec
	sbc z:tmp0
	dec a
	sta z:menu_click_col
	plp
	.i16
	jmp menu_list_cursor_done

; -----------------------------------------------------------------------------
; menu_list_cursor_done ($A1DB) — rts of menu_draw_list_cursor
; -----------------------------------------------------------------------------
menu_list_cursor_done:
	rts
