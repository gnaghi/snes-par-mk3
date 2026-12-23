; misc.s — programming screen, BRK, PC transfer, keyboard
; Part of the ca65 source of the Datel Pro Action Replay MK3 BIOS (v1.0U/v1.0G).
; Originally generated from the ROM dumps by tools/emit.py; now maintained by hand.

.include "common.inc"

.import clear_bg1_buffer, clear_bg2_buffer, hdma_cgadd, hdma_cgdata, mosaic_in, mosaic_out
.import pclink_send_byte, print_hex_byte, print_hex_word, print_string, print_text_at, read_joypads
.import set_text_pos, txt_action_replay_iii_programming, upload_text_buffers, wait_vblank
.export brk_handler, char_under_pointer, keyboard_snap_pointer, programming_screen

.segment "MISC"


; -----------------------------------------------------------------------------
; dead_hdma_gradient ($A99C) — Dead code: HDMA ch6/7 to $2121/$2122 (color gradient)
; -----------------------------------------------------------------------------
dead_hdma_gradient:
	.a8
	.i16
	; Dead code: HDMA backdrop color gradient. Channel 6 resets CGADD to 0
	; on each line, channel 7 writes color 0 (tables in bank 1).
	php
	sep #$20
	rep #$10
	stz a:DASH6
	stz a:DASB6
	stz a:A2AL6
	stz a:A2AH6
	stz a:NLTR6
	stz a:HDMAEN
	lda #$00	; mode 0: one byte per line
	sta a:DMAP6
	lda #<CGADD
	sta a:BBAD6
	ldy #.loword(hdma_cgadd)
	sty a:A1TL6
	ldy #^hdma_cgadd
	sty a:A1B6
	stz a:DASH7
	stz a:DASB7
	stz a:A2AL7
	stz a:A2AH7
	stz a:NLTR7
	lda #$02	; mode 2: two bytes to the same register
	sta a:DMAP7
	lda #<CGDATA
	sta a:BBAD7
	ldy #.loword(hdma_cgdata)
	sty a:A1TL7
	ldy #^hdma_cgdata
	sty a:A1B7
	lda #$C0	; channels 6 and 7
	sta a:HDMAEN
	plp
	rts

; -----------------------------------------------------------------------------
; programming_screen ($A9F5) — "ACTION REPLAY III PROGRAMMING" screen: bank 0 checksum, date, alternating LEDs until X
; -----------------------------------------------------------------------------
programming_screen:
	.a16
	; Programming screen (A held at the end of the logos): used in
	; production to verify the freshly programmed EPROM.
	sep #$20
	.a8
	lda #BOOT_NMITIMEN_JOY
	sta a:NMITIMEN
	rep #$20
	.a16
	jsr mosaic_in
	jsr clear_bg1_buffer
	jsr clear_bg2_buffer
	lda #$0002	; column 0, row 2
	jsr set_text_pos
	lda #txt_action_replay_iii_programming
	sta z:text_ptr
	lda #$0000
	sta z:text_ptr+2
	jsr print_string
	; 16-bit sum of $00:8000-$FEFF, same method (and same flaws: Y not
	; initialized, carry not cleared) as the test screen.
	rep #$20
	rep #$10
	lda #$8000	; start of EPROM, bank 0
	sta z:ptr_c2
	lda #$0000
	sta z:ptr_c2+2
	lda #$0000
	sta z:tmp0
	sta z:tmp2
prog_checksum_loop:	; $AA2F
	rep #$20
	lda [ptr_c2],y
	adc z:tmp0
	sta z:tmp0
	iny
	iny
	cpy #$7F00
	bcc prog_checksum_loop
	lda z:tmp0
	sta z:tmp2
	; Sum at column $13 row $15, ROM date at column $13 row $13.
	rep #$20
	pha
	php
	rep #$20
	lda #$1315
	jsr set_text_pos
	plp
	pla
	lda z:tmp2
	jsr print_hex_word
	pha
	php
	rep #$20
	lda #$1313
	jsr set_text_pos
	plp
	pla
	lda #BOOT_ROM_DATE
	sta z:text_ptr
	lda #$0000
	sta z:text_ptr+2
	jsr print_string
	jsr wait_vblank
	jsr upload_text_buffers
	sep #$20
	.a8
	lda #BOOT_NMITIMEN_NMI_JOY
	sta a:NMITIMEN
	jsr mosaic_out
prog_led_loop:	; $AA7E
	; LEDs blink alternately (3 frames each) until X.
	sep #$20
	lda #BOOT_LED2
	sta f:PAR_LEDS
	jsr wait_vblank
	jsr wait_vblank
	jsr wait_vblank
	sep #$20
	lda #BOOT_LED1
	sta f:PAR_LEDS
	jsr wait_vblank
	jsr wait_vblank
	jsr wait_vblank
	rep #$20
	.a16
	jsr read_joypads
	lda z:joy_lo
	and #JOY_A|JOY_X
	bit #JOY_X
	beq prog_led_loop
	jsr clear_bg1_buffer
	jsr clear_bg2_buffer
	rts

; -----------------------------------------------------------------------------
; char_under_pointer ($AAB6) — BG1 buffer tile under the pointer ($35,$36) -> $7E
; -----------------------------------------------------------------------------
char_under_pointer:
	; Index into the 32x32 map: (y / 8) * 32 + x / 8.
	php
	rep #$20
	pha
	phy
	lda z:tmp0
	pha
	rep #$20
	lda #$0000
	stz z:tmp0
	sep #$20
	.a8
	lda z:pointer_y
	and #$F8	; 8-pixel row -> *32 after the two asl
	rep #$20
	.a16
	asl a
	asl a
	sta z:tmp0
	lda #$0000
	sep #$20
	.a8
	lda z:pointer_x
	lsr a
	lsr a
	lsr a
	rep #$20
	.a16
	clc
	adc z:tmp0
	sta z:tmp0
	lda #.loword(bg1_tiles)
	sta z:ptr_c6
	lda #^bg1_tiles
	sta z:ptr_c6+2
	sep #$20
	.a8
	ldy z:tmp0
	lda [ptr_c6],y
	sta z:result
	rep #$20
	.a16
	pla
	sta z:tmp0
	ply
	pla
	plp
	.a8
	rts

; -----------------------------------------------------------------------------
; brk_handler ($AAFD) — BRK vector: FATAL ERROR / "CLEAN THE EDGE CONNECTOR" screen, infinite loop
; -----------------------------------------------------------------------------
brk_handler:
	.i8
	; BRK vector: a BRK only happens if the CPU executes an unexpected
	; $00 byte, typically read through a dirty connector. The registers
	; are pushed but never displayed ("A REG"... remain unused).
	php
	rep #$20
	.a16
	pha
	phx
	phy
	jsr clear_bg1_buffer
	jsr clear_bg2_buffer
	sep #$20
	.a8
	; "FATAL ERROR" (column $0A, row 2), "PRESS RESET TO CONTINUE"
	; (column 6, row $15), "ITS TIME TO CLEAN THE EDGE CONNECTOR ON
	; ACTION REPLAY" (column 3, row $0A).
	lda #$01	; color 1
	sta z:text_color
	rep #$20
	.a16
	lda #$0A02
	jsr set_text_pos
	lda #txt_fatal_error
	sta z:text_ptr
	lda #$0000
	sta z:text_ptr+2
	jsr print_string
	lda #$0615
	jsr set_text_pos
	lda #txt_press_reset_to_continue
	sta z:text_ptr
	lda #$0000
	sta z:text_ptr+2
	jsr print_string
	php
	rep #$20
	lda #txt_its_time_to_clean
	sta z:text_ptr
	lda #$0000
	sta z:text_ptr+2
	lda #$030A
	jsr print_text_at
	plp
	jsr wait_vblank
	jsr upload_text_buffers

; -----------------------------------------------------------------------------
; brk_hang ($AB51) — Infinite loop of the error screen
; -----------------------------------------------------------------------------
brk_hang:
	; Strings of the error screen and the PC transfer ("A REG"..."P REG" and
	; "ERROR" are referenced nowhere).
	nop
	jmp brk_hang
	.byte "A REG",$00
	.byte "X REG",$00
	.byte "Y REG",$00
	.byte "P REG",$00
txt_fatal_error:
	.byte "FATAL ERROR",$00
txt_press_reset_to_continue:
	.byte "PRESS RESET TO CONTINUE",$00
	.byte "ERROR",$00
txt_its_time_to_clean:
	.byte "ITS TIME TO CLEAN THE EDGE",$0A,$0D,"CONNECTOR ON ACTION REPLAY",$00
txt_transfering_data_to_pc:
	.byte "TRANSFERING DATA TO PC",$00
txt_bank_no:
	.byte "BANK NO",$00

; -----------------------------------------------------------------------------
; dead_pc_dump ($ABED) — Dead code: sends game banks 0-3 (4x32 KB) to the PC via the EPROM link
; -----------------------------------------------------------------------------
dead_pc_dump:
	.a8
	.i16
	; Development tool: dumps the first 4 LoROM banks of the game
	; (4 x 32 KB) to the PC over the EPROM link. Never called.
	sep #$20
	lda #$01
	sta z:text_color
	rep #$20
	.a16
	lda #$0202
	jsr set_text_pos
	lda #dead_pc_dump-$1F	; "TRANSFERING DATA TO PC"
	sta z:text_ptr
	lda #$0000
	sta z:text_ptr+2
	jsr print_string
	lda #$0204
	jsr set_text_pos
	lda #dead_pc_dump-8	; "BANK NO"
	sta z:text_ptr
	lda #$0000
	sta z:text_ptr+2
	jsr print_string
	; Copy the pc_dump_peek block to $7E:8000 (the code that reads the game must
	; run from WRAM, since the EPROM disappears when Control A = $10).
	rep #$20
	rep #$10
	ldy #$0000
	ldx #MISC_PC_PEEK_SIZE	; block length
	lda #.loword(pc_dump_peek)
	sta z:ptr_c2
	lda #^pc_dump_peek
	sta z:ptr_c2+2
	lda #pc_dump_peek_src	; block source in ROM ($ACAB)
	sta z:ptr_c6
	lda #$0000
	sta z:ptr_c6+2
	sep #$20
pcdump_copy_peek:	; $AC3B
	.a8
	lda [ptr_c6],y
	sta [ptr_c2],y
	iny
	dex
	bne pcdump_copy_peek
	; NMI disabled during the whole transfer.
	sep #$20
	lda #$00	; no more NMI during the transfer
	sta a:NMITIMEN
	rep #$20
	.a16
	lda #$8000
	sta z:ptr_c2
	lda #$0000
	sta z:ptr_c2+2
	lda #$0000
	sta z:tmp0
pcdump_bank_loop:	; $AC5B
	; For each bank 0..3: number displayed, copy of bank:8000-FFFF to
	; pc_dump_buffer, then sent byte by byte to the PC.
	rep #$20
	pha
	php
	rep #$20
	lda #$0A04
	jsr set_text_pos
	plp
	pla
	sep #$20
	.a8
	lda z:tmp0
	jsr print_hex_byte
	jsr wait_vblank
	jsr upload_text_buffers
	rep #$20
	.a16
	jsl f:pc_dump_peek	; copy 32 KB of the current game bank
	rep #$20
	ldx #$0000
pcdump_send_loop:	; $AC81
	sep #$20
	.a8
	phx
	lda f:pc_dump_buffer,x
	jsr pclink_send_byte
	plx
	inx
	cpx #$8000	; 32 KB per bank
	bne pcdump_send_loop
	rep #$20
	.a16
	lda z:ptr_c2+2
	inc a
	sta z:ptr_c2+2
	lda z:tmp0
	inc a
	sta z:tmp0
	cmp #$0004	; 4 banks
	bne pcdump_bank_loop
	sep #$20
	.a8
	lda #BOOT_NMITIMEN_NMI_JOY
	sta a:NMITIMEN
	rts

; ==== relocated block "pc_dump_peek": copied from $ACAB ($24 bytes), executed at $7E8000
pc_dump_peek_src:	; ROM address of the block (copy source)
.org $7E8000

; -----------------------------------------------------------------------------
; pc_dump_peek ($7E8000) — Relocated to $7E8000: Control A=$10, copies 32 KB from [$C2] to $7F:8000, Control A=0
; -----------------------------------------------------------------------------
pc_dump_peek:
	; Executed at $7E:8000: the game ROM replaces the EPROM during the copy.
	sep #$20
	rep #$10
	lda #CTRL_A_GAME_ROM
	sta f:PAR_CTRL_A	; game ROM visible, BIOS EPROM hidden
	ldy #$0000
	ldx #$0000
pc_dump_peek_loop:	; $7E8010
	lda [ptr_c2],y
	sta f:pc_dump_buffer,x
	inx
pc_dump_peek_next:	; $7E8017
	iny
	cpy #$8000
	bne pc_dump_peek_loop
	lda #$00	; back to the BIOS EPROM
	sta f:PAR_CTRL_A
	rtl
.reloc

; -----------------------------------------------------------------------------
; keyboard_snap_pointer ($ACCF) — Type 3 item: moves the pointer key by key with the pad (skips empty tile $59)
; -----------------------------------------------------------------------------
keyboard_snap_pointer:
	; Pad-driven virtual keyboard: when the pointer lands on an empty cell,
	; it is pushed in the pressed direction up to the next key
	; (14 pixels at most), otherwise it is put back.
	sep #$20
	lda z:tmp_pos
	pha
	lda #$00
	sta z:result
	lda z:pointer_x
	sta z:tmp1
	lda #$01
	sta z:tmp2
	lda z:pointer_y
	sta z:tmp_pos
	lda z:joy_hi
	and #>(JOY_UP|JOY_DOWN|JOY_LEFT|JOY_RIGHT)
	bit #>JOY_RIGHT
	beq kbd_right_restore
kbd_right_scan:	; $ACEC
	jsr char_under_pointer
	sep #$20
	lda z:result
	cmp #BOOT_TILE_BLANK
	bne kbd_check_left
	lda z:pointer_x	; empty cell: one pixel right
	inc a
	sta z:pointer_x
	lda z:tmp1
	clc
	adc #MISC_KBD_SCAN_RANGE
	cmp z:pointer_x
	beq kbd_right_restore
	bra kbd_right_scan

; -----------------------------------------------------------------------------
; dead_kbd_snap_right_b ($AD07) — ? Unreferenced entry in the middle of keyboard_snap_pointer
; -----------------------------------------------------------------------------
dead_kbd_snap_right_b:
	; Dead code (after a bra): tries 5 pixels lower then higher.
	lda z:tmp_pos
	sta z:pointer_y
	lda z:tmp2
	cmp #$02
	beq kbd_right_try_up
	lda z:tmp1
	sta z:pointer_x
	lda z:pointer_y
	clc
	adc #$05
	sta z:pointer_y
	lda #$02
	sta z:tmp2
	bra kbd_right_scan
kbd_right_try_up:	; $AD22
	lda z:tmp_pos
	sta z:pointer_y
	lda z:tmp2
	cmp #$03
	beq kbd_right_restore
	lda z:tmp1
	sta z:pointer_x
	lda z:pointer_y
	sec
	sbc #$05
	sta z:pointer_y
	lda #$03
	sta z:tmp2
	bra kbd_right_scan
kbd_right_restore:	; $AD3D
	lda z:tmp_pos
	sta z:pointer_y
	lda z:tmp1
	sta z:pointer_x
kbd_check_left:	; $AD45
	; Left.
	sep #$20
	lda z:pointer_x
	sta z:tmp1
	lda #$01
	sta z:tmp2
	lda z:pointer_y
	sta z:tmp_pos
	lda z:joy_hi
	and #>(JOY_UP|JOY_DOWN|JOY_LEFT|JOY_RIGHT)
	bit #>JOY_LEFT
	beq kbd_check_up
kbd_left_scan:	; $AD5B
	jsr char_under_pointer
	sep #$20
	lda z:result
	cmp #BOOT_TILE_BLANK
	bne kbd_check_up
	lda z:pointer_x	; empty cell: one pixel left
	dec a
	sta z:pointer_x
	lda z:tmp1
	sec
	sbc #MISC_KBD_SCAN_RANGE
	cmp z:pointer_x
	beq kbd_left_restore
	bra kbd_left_scan

; -----------------------------------------------------------------------------
; dead_kbd_snap_left_b ($AD76) — ? Unreferenced entry in the middle of keyboard_snap_pointer
; -----------------------------------------------------------------------------
dead_kbd_snap_left_b:
	; Dead code (after a bra): same logic for left.
	lda z:tmp_pos
	sta z:pointer_y
	lda z:tmp2
	cmp #$02
	beq kbd_left_try_up
	lda z:tmp1
	sta z:pointer_x
	lda z:pointer_y
	clc
	adc #$05
	sta z:pointer_y
	lda #$02
	sta z:tmp2
	bra kbd_left_scan
kbd_left_try_up:	; $AD91
	lda z:tmp_pos
	sta z:pointer_y
	lda z:tmp2
	cmp #$03
	beq kbd_left_restore
	lda z:tmp1
	sta z:pointer_x
	lda z:pointer_y
	sec
	sbc #$05
	sta z:pointer_y
	lda #$03
	sta z:tmp2
	bra kbd_left_scan
kbd_left_restore:	; $ADAC
	lda z:tmp_pos
	sta z:pointer_y
	lda z:tmp1
	sta z:pointer_x
kbd_check_up:	; $ADB4
	; Up.
	sep #$20
	lda z:joy_hi
	and #>(JOY_UP|JOY_DOWN|JOY_LEFT|JOY_RIGHT)
	bit #>JOY_UP
	beq kbd_check_down
	lda z:pointer_y
	sta z:tmp1
kbd_up_scan:	; $ADC2
	jsr char_under_pointer
	sep #$20
	lda z:result
	cmp #BOOT_TILE_BLANK
	bne kbd_check_down
	lda z:pointer_y	; empty cell: one pixel up
	dec a
	sta z:pointer_y
	lda z:tmp1
	sec
	sbc #MISC_KBD_SCAN_RANGE
	cmp z:pointer_y
	beq kbd_up_restore
	bra kbd_up_scan
kbd_up_restore:	; $ADDD
	lda z:tmp1
	sta z:pointer_y
kbd_check_down:	; $ADE1
	; Down.
	sep #$20
	lda z:joy_hi
	and #>(JOY_UP|JOY_DOWN|JOY_LEFT|JOY_RIGHT)
	bit #>JOY_DOWN
	beq kbd_snap_done
	lda z:pointer_y
	sta z:tmp1
kbd_down_scan:	; $ADEF
	jsr char_under_pointer
	sep #$20
	lda z:result
	cmp #BOOT_TILE_BLANK
	bne kbd_snap_done
	lda z:pointer_y	; empty cell: one pixel down
	inc a
	sta z:pointer_y
	lda z:tmp1
	clc
	adc #MISC_KBD_SCAN_RANGE
	cmp z:pointer_y
	beq kbd_down_restore
	bra kbd_down_scan
kbd_down_restore:	; $AE0A
	lda z:tmp1
	sta z:pointer_y
kbd_snap_done:	; $AE0E
	pla
	sta z:tmp_pos
	rts
