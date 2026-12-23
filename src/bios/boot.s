; boot.s — reset, initialization, main menu
; Part of the ca65 source of the Datel Pro Action Replay MK3 BIOS (v1.0U/v1.0G).
; Originally generated from the ROM dumps by tools/emit.py; now maintained by hand.

.include "common.inc"

.import clear_bg1_buffer, clear_bg2_buffer, clear_cheat_list, clear_wram_high, draw_menu_background, init_oam
.import load_font_tiles, load_palette, ppu_setup_bgs, print_string, programming_screen, quick_test_boot
.import read_cart_header, read_joypads, read_mice, set_text_pos, show_ar_logo, show_datel_logo
.import trainer_clear, txt_no_cartridge_found, upload_text_buffers, wait_vblank
.export reset

.segment "BOOT"


; -----------------------------------------------------------------------------
; reset ($8000) — RESET vector: CPU/PPU init, D=$6100, S=$60FF, Control C=0; if cold boot and A held -> quick_test_boot
; -----------------------------------------------------------------------------
reset:
	.a8
	.i8
	; Reset sequence, step 1: in emulation mode (8-bit), disable all
	; interrupt and DMA sources, clear the multiplier/divider, H/V timers
	; and APU ports, then blank the screen.
	sei
	sep #$20
	sep #$10
	stz a:NMITIMEN
	stz a:WRIO
	stz a:WRMPYA
	stz a:WRMPYB
	stz a:WRDIVL
	stz a:WRDIVH
	stz a:WRDIVB
	stz a:HTIMEL
	stz a:HTIMEH
	stz a:VTIMEL
	stz a:VTIMEH
	stz a:HDMAEN
	stz a:MDMAEN
	stz a:APUIO0
	stz a:APUIO1
	stz a:APUIO2
	stz a:APUIO3
	lda #BOOT_INIDISP_BLANK
	sta a:INIDISP
	; Step 2: switch to 65816 native mode, 16-bit registers, decimal off.
	; DB = 0; the direct page is placed in the cartridge SRAM ($6100), the stack
	; right below ($6000-$60FF): the BIOS does not depend on WRAM.
	clc
	xce
	rep #$38
	.a16
	.i16
	rep #$20
	rep #$10
	lda #$0000	; DB = 0 (16-bit pha / 8-bit plb: 1 byte stays on the stack, harmless)
	pha
	plb
	lda #sram_dp
	tcd
	lda #sram_stack+$FF	; S = $60FF: top of stack in SRAM
	tcs
	sep #$20
	.a8
	sep #$10
	.i8
	; Step 3: clear all PPU registers (OAM, mosaic, scroll registers
	; written twice = low then high byte, mode 7 matrix = identity
	; thanks to X = 1, windows, main/sub screens).
	lda #$00
	ldx #$01	; X = 1: high byte of M7A/M7D (identity matrix)
	sta a:OBSEL
	sta a:OAMADDL
	sta a:OAMADDH
	sta a:MOSAIC
	sta a:BG12NBA
	sta a:BG34NBA
	sta a:BG1HOFS
	sta a:BG1HOFS
	sta a:BG1VOFS
	sta a:BG1VOFS
	sta a:BG2HOFS
	sta a:BG2HOFS
	sta a:BG2VOFS
	sta a:BG2VOFS
	sta a:BG3HOFS
	sta a:BG3HOFS
	sta a:BG3VOFS
	sta a:BG3VOFS
	sta a:BG4HOFS
	sta a:BG4HOFS
	sta a:BG4VOFS
	sta a:BG4VOFS
	sta a:VMADDL
	sta a:VMADDH
	sta a:M7SEL
	sta a:M7A
	stx a:M7A
	sta a:M7B
	sta a:M7B
	sta a:M7C
	sta a:M7C
	sta a:M7D
	stx a:M7D
	sta a:M7X
	sta a:M7X
	sta a:M7Y
	sta a:M7Y
	sta a:CGADD
	sta a:W12SEL
	sta a:W34SEL
	sta a:WOBJSEL
	sta a:WH0
	sta a:WH1
	sta a:WH2
	sta a:WH3
	sta a:WBGLOG
	sta a:WOBJLOG
	sta a:TS
	sta a:TMW
	sta a:TSW
	sta a:CGADSUB
	sta a:SETINI
	lda #BOOT_VMAIN_INC_HIGH
	sta a:VMAIN
	lda #$00
	sta a:CGWSEL
	lda #BOOT_COLDATA_BLACK
	sta a:COLDATA
	; Step 4: Control C = 0 (cartridge SRAM writable, see H-CC),
	; then clear the in-game options (groups A/B, slow motion, LEDs).
	lda #$00
	sta f:PAR_CTRL_C
	lda #$00
	sta z:dp_unused_00
	sta z:dp_unused_01
	sta z:group_a_enabled
	sta z:group_b_enabled
	sta z:slowmo_enabled
	sta z:led1_mode
	sta z:led2_mode
	sta z:led_latch
	sta z:led_timer
	; Step 5: joypad auto-read without NMI, long enough to test
	; buttons held at reset.
	lda #BOOT_NMITIMEN_JOY
	sta a:NMITIMEN
	; Warm boot (BOOT_MAGIC set when launching a game): no button
	; test. Cold boot with A held at reset -> test boot
	; (quick_test_boot, "RAPID HANDS TREV" screen if A+Y).
	rep #$20
	.a16
	lda z:warm_magic
	cmp #BOOT_MAGIC
	beq boot_cold_logos
	jsr wait_vblank
	jsr read_joypads
	lda z:joy_lo
	and #JOY_A|JOY_X
	bit #JOY_A
	beq boot_cold_logos
	jmp quick_test_boot

; -----------------------------------------------------------------------------
; boot_cold_logos ($8140) — If cold ($94!=$ABCD): LED1, Datel logo, LED2, Action Replay logo
; -----------------------------------------------------------------------------
boot_cold_logos:
	; Logos are shown only on cold boot; the LEDs act as
	; progress indicators (LED1 = Datel logo, LED2 = AR logo).
	lda z:warm_magic
	cmp #BOOT_MAGIC
	beq boot_video_init
	jsr ppu_setup_bgs
	php
	sep #$20
	.a8
	lda #BOOT_LED1
	sta f:PAR_LEDS
	plp
	.a16
	jsr show_datel_logo
	php
	sep #$20
	.a8
	lda #BOOT_LED2
	sta f:PAR_LEDS
	plp
	.a16
	jsr show_ar_logo

; -----------------------------------------------------------------------------
; boot_video_init ($8164) — Common video init: background pattern, font, OAM, palette; NMI+autoread ($4200=$81)
; -----------------------------------------------------------------------------
boot_video_init:
	; Common cold/warm: background, font, sprites, palette, then
	; reset of the counters and the text state.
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
	sep #$10
	lda #$00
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
	lda #$00
	sta z:text_color
	; BIOS NMI + joypad read; first mouse detection.
	sep #$20
	lda #BOOT_NMITIMEN_NMI_JOY
	sta a:NMITIMEN
	jsr wait_vblank
	jsr read_mice
	rep #$20
	.a16
	rep #$10
	.i16
	; On warm boot, settings and the code list in SRAM are kept:
	; jump straight to the main menu.
	lda z:warm_magic
	cmp #BOOT_MAGIC
	bne boot_cold_init
	jmp main_init

; -----------------------------------------------------------------------------
; boot_cold_init ($81BE) — Cold init: clear high WRAM, A held -> "programming" screen, default variables, PAL detection
; -----------------------------------------------------------------------------
boot_cold_init:
	jsr clear_wram_high
	rep #$20
	rep #$10
	; Black backdrop during initialization.
	lda #$0000
	sta z:backdrop_init
	sta z:backdrop_color
	; A held at the end of the logos -> "ACTION REPLAY III PROGRAMMING" screen
	; (EPROM checksum, used in production). If A was already
	; held at reset, quick_test_boot was taken instead.
	jsr wait_vblank
	jsr read_joypads
	lda z:joy_lo
	and #JOY_A|JOY_X
	bit #JOY_A
	beq boot_set_defaults
	jsr programming_screen

; -----------------------------------------------------------------------------
; boot_set_defaults ($81DF) — Default option values (slow motion=1, box 0, cursors, edited code...)
; -----------------------------------------------------------------------------
boot_set_defaults:
	; Default values of the BIOS options.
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
	lda #$01	; slow motion: 1 wait frame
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
	; Screen cleared and turned on.
	sep #$20
	.a8
	jsr clear_bg1_buffer
	jsr clear_bg2_buffer
	jsr wait_vblank
	jsr upload_text_buffers
	lda #BOOT_INIDISP_FULL
	sta a:INIDISP
	; Region detection: bit 4 of $213F (1 = PAL PPU). Control A is 0
	; after power-up, so the LZ95G72 does not force D4 yet:
	; the real console region is read. region_pal selects the video
	; forcing ($40 NTSC / $80 PAL) written to Control A at game launch.
	lda a:STAT78
	and #BOOT_STAT78_PAL
	sta z:ppu_pal_flag
	beq boot_region_ntsc
	lda #$01	; PAL console
	sta z:region_pal
	jmp boot_region_done
boot_region_ntsc:	; $8236
	lda #$00
	sta z:region_pal
boot_region_done:	; $823A
	stz a:MOSAIC
	; Groups A and B start disabled.
	sep #$20
	lda #$00
	sta z:group_a_enabled
	sta z:group_b_enabled
	; No effect: always-false test. A warm boot has already left for
	; main_init after boot_video_init, and nothing on the cold path
	; (only mh_start_game writes warm_magic) changes warm_magic.
	rep #$20
	.a16
	lda z:warm_magic
	cmp #BOOT_MAGIC
	beq main_init
	; Cold initialization of the cheat list and the trainer.
	sep #$20
	.a8
	lda #$00
	sta z:box_type
	sta z:trainer_key_start	; trainer triggered by SELECT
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
	; Cartridge detection: read_cart_header reads the game header
	; through Control A = $10 and returns result = 1 if the game's RESET
	; vector is 0 (no cartridge in the top slot).
	jsr read_cart_header
	sep #$20
	.a8
	lda z:result
	beq main_init
	; No cartridge: message then permanent halt (power off required).
	rep #$20
	.a16
	jsr clear_bg1_buffer
	jsr clear_bg2_buffer
	lda #$070A	; column 7, row $0A
	jsr set_text_pos
	lda #txt_no_cartridge_found
	sta z:text_ptr
	lda #$0000
	sta z:text_ptr+2
	jsr print_string
	jsr wait_vblank
	jsr upload_text_buffers

; -----------------------------------------------------------------------------
; hang_no_cartridge ($8296) — Infinite loop after "NO CARTRIDGE FOUND"
; -----------------------------------------------------------------------------
hang_no_cartridge:
	nop
	jmp hang_no_cartridge

; -----------------------------------------------------------------------------
; main_init ($829A) — Common cold/warm init: backdrop color, LEDs off, pointer centered, mouse vars, then main menu
; -----------------------------------------------------------------------------
main_init:
	; Common cold/warm init before the main menu.
	rep #$20
	lda #BOOT_BACKDROP_COLOR
	sta z:backdrop_init
	sta z:backdrop_color
	sep #$30
	.a8
	.i8
	lda #BOOT_LEDS_OFF
	sta f:PAR_LEDS
	lda #$00
	sta z:slowmo_enabled
	; Pointer at the screen center; mouse state reset.
	lda #BOOT_POINTER_START
	sta z:pointer_x
	sta z:pointer_y
	stz z:mouse_tmp_status
	stz z:mouse_retry
	stz z:mouse_flag_05
	stz z:mouse_present
	lda #$04	; port 1 marked "already seen" (any nonzero value; only tested for zero):
	; a mouse already on port 1 is not reported as new again, so
	; mouse_set_speed is not called for it (it was handled by the first
	; read_mice in boot_video_init). Without a mouse, the next read_mice
	; clears it. Port 2 (mouse_present+1) is not reset here.
	sta z:mouse_present
	stz z:mouse_speed_target
	stz z:mouse_speed_target+1
	stz z:mouse_speed
	stz z:mouse_speed+1
	stz z:mouse_dy
	stz z:mouse_dy+1
	stz z:mouse_dx
	stz z:mouse_dx+1
	stz z:mouse_buttons
	stz z:mouse_buttons+1
	stz z:mouse_btn_edge
	stz z:mouse_btn_edge+1
	stz z:mouse_btn_prev
	stz z:dp_unused_16
	stz z:mouse_new
	stz z:mouse_new+1
	stz z:pointer_tile
	stz z:joy_lo
	stz z:joy_hi
	lda #BOOT_POINTER_TILE
	sta z:pointer_tile
	lda #$00
	sta z:text_color
	; Empty display, screen on, then fall through into mh_main_menu (next module).
	rep #$30
	.a16
	.i16
	lda z:backdrop_init
	sta z:backdrop_color
	jsr clear_bg1_buffer
	jsr clear_bg2_buffer
	jsr wait_vblank
	jsr upload_text_buffers
	sep #$20
	.a8
	lda #BOOT_INIDISP_FULL
	sta a:INIDISP
