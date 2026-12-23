; test_screen.s — factory test screen ("RAPID HANDS TREV")
; Part of the ca65 source of the Datel Pro Action Replay MK3 BIOS (v1.0U/v1.0G).
; Originally generated from the ROM dumps by tools/emit.py; now maintained by hand.

.include "common.inc"

.import clear_bg1_buffer, clear_bg2_buffer, clear_cheat_list, clear_wram_high, draw_menu_background, init_oam
.import launch_auto_region, load_font_tiles, load_palette, ppu_setup_bgs, print_hex_word, print_string
.import print_text_at, read_cart_header, read_joypads, set_text_pos, trainer_clear, txt_no_cartridge_found
.import upload_text_buffers, wait_vblank
.export quick_test_boot

.segment "TEST_SCREEN"


; -----------------------------------------------------------------------------
; quick_test_boot ($9370) — Test boot (A held on cold boot): slow motion speed 3 enabled, A+Y -> test screen; launches the game with code 7E001902
; -----------------------------------------------------------------------------
quick_test_boot:
	.a16
	.i8
	; Factory test path (A held at cold reset). Near-identical copy
	; of boot_video_init + boot_cold_init + boot_set_defaults,
	; without logos or mouse, text in color 3.
	sep #$20
	.a8
	lda #BOOT_TILE_BLANK
	sta z:clear_tile
	lda #BOOT_INIDISP_BLANK
	sta a:INIDISP
	jsr draw_menu_background
	sep #$20
	lda #BOOT_INIDISP_BLANK
	sta a:INIDISP
	jsr ppu_setup_bgs
	jsr load_font_tiles
	jsr init_oam
	jsr load_palette
	sep #$20
	lda #$00
	sta z:text_layer
	sta z:frames
	sta z:seconds
	sta z:text_color
	sta z:font_select
	sta z:backdrop_init
	sta z:backdrop_init+1
	sta z:dp_unused_73
	sta z:games_flag_68
	lda #$00
	sta z:text_layer
	lda #$03	; text in color 3
	sta z:text_color
	jsr clear_wram_high
	rep #$20
	.a16
	rep #$10
	.i16
	lda #$0000
	sta z:backdrop_init
	sta z:backdrop_color
	sep #$20
	.a8
	lda #$01
	sta z:text_layer
	rep #$20
	.a16
	lda #$0000
	sta z:editor_list_scroll
	sta z:games_scroll
	sep #$20
	.a8
	lda #$00
	sta z:text_layer
	sep #$20
	lda #$01
	sta z:slowmo_speed
	lda #$00
	sta z:box_type
	sta z:moving_bg
	sta z:activation_method
	sta z:edit_code
	sta z:edit_code+1
	sta z:edit_code+2
	sta z:edit_code+3
	sta z:editor_nibble
	rep #$20
	.a16
	lda #$0000
	sta z:editor_entry_ofs
	sep #$20
	.a8
	jsr clear_bg1_buffer
	jsr clear_bg2_buffer
	jsr wait_vblank
	jsr upload_text_buffers
	lda #BOOT_INIDISP_FULL
	sta a:INIDISP
	; Region detection, as in the normal boot.
	lda a:STAT78
	and #BOOT_STAT78_PAL
	sta z:ppu_pal_flag
	beq qtest_region_ntsc
	lda #$01
	sta z:region_pal
	jmp qtest_region_done
qtest_region_ntsc:	; $9414
	lda #$00
	sta z:region_pal
qtest_region_done:	; $9418
	stz a:MOSAIC
	; Cheat list and trainer cleared, game header read.
	sep #$20
	lda #$00
	sta z:group_a_enabled
	sta z:group_b_enabled
	sep #$20
	lda #$00
	sta z:box_type
	sta z:trainer_key_start
	lda #BOOT_BOX_TILE_FIRST
	sta z:box_tile_base
	rep #$20
	.a16
	lda #$0000
	sta z:trainer_scroll
	lda #$0000
	sta z:trainer_valid_count
	jsr trainer_clear
	jsr clear_cheat_list
	jsr read_cart_header
	sep #$20
	.a8
	lda z:result
	beq qtest_cart_ok
	; No cartridge: same message as the normal boot, then halt.
	rep #$20
	.a16
	jsr clear_bg1_buffer
	jsr clear_bg2_buffer
	lda #$070A
	jsr set_text_pos
	lda #txt_no_cartridge_found
	sta z:text_ptr
	lda #$0000
	sta z:text_ptr+2
	jsr print_string
	jsr wait_vblank
	jsr upload_text_buffers

; -----------------------------------------------------------------------------
; hang_no_cartridge_test ($946B) — Infinite loop "NO CARTRIDGE FOUND" (test path)
; -----------------------------------------------------------------------------
hang_no_cartridge_test:
	nop
	jmp hang_no_cartridge_test
qtest_cart_ok:	; $946F
	.a8
	; Slow motion forced to maximum (3 wait frames) and already active in game.
	; NMI off: only the joypads are auto-read.
	sep #$20
	lda #$03	; maximum slow motion
	sta z:slowmo_speed
	lda #$01
	sta z:slowmo_enabled
	jsr wait_vblank
	sep #$20
	lda #BOOT_NMITIMEN_JOY
	sta a:NMITIMEN
	rep #$20
	.a16
	jsr clear_bg1_buffer
	jsr clear_bg2_buffer
	; A+Y held -> test screen; A alone -> immediate launch.
	jsr wait_vblank
	jsr read_joypads
	lda z:joy_lo
	and #JOY_Y|JOY_A
	cmp #JOY_Y|JOY_A
	beq test_screen
	jmp test_autolaunch

; -----------------------------------------------------------------------------
; test_screen ($949E) — "INTERNAL TEST SCREEN / RAPID HANDS TREV" screen: bank 0 ROM checksum, date $FFB0, waits for B
; -----------------------------------------------------------------------------
test_screen:
	; Test screen: text "INTERNAL TEST SCREEN ... RAPID HANDS TREV"
	; ("Trev" is presumably a Datel staff member; unverifiable), EPROM checksum
	; and ROM date.
	php
	rep #$20
	lda #txt_internal_test_screen_for
	sta z:text_ptr
	lda #$0000
	sta z:text_ptr+2
	lda #$0306	; column 3, row 6
	jsr print_text_at
	plp
	; 16-bit sum of the words from $00:8000 to $00:FEFF (header excluded).
	; Y is not initialized, but is always 0 here: left by the countdown
	; loop of cart_peek (read_cart_header), and every routine called since
	; then (print_text_at included) preserves Y. The carry is not cleared
	; before the first adc: it is 1, from the "cmp #JOY_Y|JOY_A" that
	; branched here (kept by php/plp). Later adc start with C = 0, because
	; cpy #$7F00 clears it whenever the loop continues. The displayed
	; value is therefore the 16-bit word sum + 1 (U $A600, G $9D27,
	; checked in the emulator).
	rep #$20
	rep #$10
	lda #$8000	; start of EPROM, bank 0
	sta z:ptr_c2
	lda #$0000
	sta z:ptr_c2+2
	lda #$0000
	sta z:tmp0
	sta z:tmp2
test_checksum_loop:	; $94C7
	rep #$20
	lda [ptr_c2],y
	adc z:tmp0
	sta z:tmp0
	iny
	iny
	cpy #$7F00	; up to $FEFF ($FFxx header excluded)
	bcc test_checksum_loop
	lda z:tmp0
	sta z:tmp2
	; Sum in hex at column $13 row $15, date at column 8 row $15.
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
	lda #$0815
	jsr set_text_pos
	plp
	pla
	lda #BOOT_ROM_DATE
	sta z:text_ptr
	lda #$0000
	sta z:text_ptr+2
	jsr print_string
	sep #$20
	.a8
	lda #$00
	sta z:text_color
	jsr wait_vblank
	jsr upload_text_buffers
	rep #$20
test_wait_b:	; $9514
	.a16
	; Wait for B alone (no other button).
	jsr wait_vblank
	rep #$20
	jsr read_joypads
	lda z:joy_lo
	cmp #JOY_B
	bne test_wait_b

; -----------------------------------------------------------------------------
; test_autolaunch ($9523) — Test: LED chaser 3/2/1/0, code 0 = 7E:0019=02 (ON group), auto-region launch
; -----------------------------------------------------------------------------
test_autolaunch:
	; Automatic launch: LED chaser (visual test of both LEDs),
	; then a single code in the list: 7E:0019 = 02, group ON.
	; ? The target of 7E:0019 = 02 is unknown: the BIOS itself never uses
	; WRAM $0019 and no code of the cheat database targets it (U or G).
	; It is probably a variable of the game used for the
	; factory test (to make the cheat visible), but that game is not known.
	sep #$20
	.a8
	lda #$00
	sta z:text_color
	jsr wait_vblank
	jsr upload_text_buffers
	sep #$20
	lda #BOOT_LEDS_BOTH
	sta f:PAR_LEDS
	jsr wait_vblank
	lda #BOOT_LED2
	sta f:PAR_LEDS
	jsr wait_vblank
	lda #BOOT_LED1
	sta f:PAR_LEDS
	jsr wait_vblank
	lda #BOOT_LEDS_OFF
	sta f:PAR_LEDS
	; Entry 0 of cheat_list = [7E, 00, 19, 02, desc 0001, group ON].
	rep #$30
	.a16
	lda #cheat_list
	sta z:ptr_c6
	lda #$0000
	sta z:ptr_c6+2
	ldy #$0000
	sep #$20
	.a8
	lda #$7E	; bank
	sta [ptr_c6],y
	iny
	lda #$00	; middle address
	sta [ptr_c6],y
	iny
	lda #$19	; low address
	sta [ptr_c6],y
	iny
	lda #$02	; value
	sta [ptr_c6],y
	iny
	lda #$00	; description (high byte)
	sta [ptr_c6],y
	iny
	lda #$01	; description (low byte)
	sta [ptr_c6],y
	iny
	lda #GROUP_ON	; group
	sta [ptr_c6],y
	jmp launch_auto_region	; video not forced
txt_internal_test_screen_for:
	.byte "INTERNAL TEST SCREEN ",$0A,$0D,"FOR USE BY RAPID HANDS TREV",$0A,$0A,$0D,"THIS SCREEN IS USED FOR ",$0A,$0D,"TESTING THE ACTION REPLAY",$0A,$0D,"BEFORE IT IS SHIPPED.",$0A,$0A,$0A,$0A,$0D,"THANKS FOR BUYING AR III",$0A,$0A,$0A,$0D,"ACTION REPLAY BY",$0A,$0D,"              DAMON BARWIN",$00
