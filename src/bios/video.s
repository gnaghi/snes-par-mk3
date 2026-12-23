; video.s — logos, text, PPU, joypad, mouse
; Part of the ca65 source of the Datel Pro Action Replay MK3 BIOS (v1.0U/v1.0G).
; Originally generated from the ROM dumps by tools/emit.py; now maintained by hand.

.include "common.inc"

.import ar_logo, ar_logo_palette, bg_ar_pattern, datel_logo, datel_palette, font
.import menu_boxes, menu_palette, menu_run, mh_options_menu, pad_symbols, pointer_sprite
.import txt_datel_electronics_c_1995, txt_options, txt_select_start_clear_trainer, txt_special_functions, txt_start_select_clear_trainer
.export clear_bg1_buffer, clear_bg2_buffer, clear_text_rect, clear_wram_high, draw_menu_background, draw_pointer_sprite
.export init_oam, load_font_tiles, load_palette, mh_trainer_controls, mosaic_in, mosaic_out
.export move_pointer, ppu_setup_bgs, print_hex_byte, print_hex_nibble, print_hex_word, print_string
.export print_text_at, put_char, read_joypads, read_mice, set_backdrop_color, set_text_pos
.export show_ar_logo, show_datel_logo, upload_text_buffers, wait_vblank

.segment "VIDEO"


; -----------------------------------------------------------------------------
; show_datel_logo ($B3F7) — Datel logo + "DATEL ELECTRONICS (C) 1995", fade, 60 frames
; -----------------------------------------------------------------------------
show_datel_logo:
	.a16
	.i8
	; Screen forced black (forced blank) and no layer displayed during setup.
	; Buffers will be filled with tile $59 (font space) and text
	; written with palette 0.
	sep #$20
	.a8
	lda #VID_FORCE_BLANK
	sta a:INIDISP	; bit 7 = forced blank
	lda #$00
	sta a:TM	; no layer displayed
	lda #VID_TILE_SPACE
	sta z:clear_tile
	lda #$00
	sta z:text_color
	; Datel screen palette: 32 colours (64 bytes) into CGRAM 0-31.
	; Sub-palette 0 = logo, sub-palette 1 = text.
	rep #$20
	.a16
	lda #.loword(datel_palette)
	sta z:ptr_c2
	lda #^datel_palette
	sta z:ptr_c2+2
	sep #$20
	.a8
	rep #$10
	.i16
	ldy #$0000
	lda #$00
	sta a:CGADD	; CGRAM 0
datel_pal_loop:	; $B423
	lda [ptr_c2],y
	sta a:CGDATA
	iny
	cpy #VID_DATEL_PAL_BYTES
	bne datel_pal_loop
	; Waits for the end of joypad auto-read (same sequence as
	; load_font_tiles). No effect on the result: auto-read does not
	; interfere with VRAM/CGRAM writes, and the screen is in forced blank;
	; it only delays the copy by at most the ~3 lines of an auto-read.
	sep #$20
	sep #$10
datel_wait_autojoy:	; $B432
	.i8
	lda a:HVBJOY
	and #VID_HVBJOY_AUTOJOY
	bne datel_wait_autojoy
	; 1 bpp font -> VRAM $0000 as 4 bpp (same loop as load_font_tiles).
	; For each 8-byte tile:
	;   - 8 words (byte, $00) = planes 0 and 1 of rows 0-7;
	;   - the same 8 bytes are re-read (phy/ply) to advance, but
	;     8 words ($00, $00) are written = planes 2 and 3.
	; Set pixels therefore take colour index 1 of the palette.
	; 90 tiles ($2D0 bytes) -> tiles $00-$59.
	rep #$20
	.a16
	rep #$10
	.i16
	lda #VRAM_CHR
	sta a:VMADDL	; VRAM $0000: font
	ldy #$0000
	lda #.loword(font)
	sta z:ptr_c2
	lda #^font
	sta z:ptr_c2+2
datel_font_tile_loop:	; $B450
	ldx #$0008
	phy
datel_font_plane01_loop:	; $B454
	sep #$20
	.a8
	lda [ptr_c2],y
	sta a:VMDATAL	; plane 0 = character pixels
	and #$00
	sta a:VMDATAH	; plane 1 = 0
	iny
	dex
	bne datel_font_plane01_loop
	ply
	ldx #$0008
datel_font_plane23_loop:	; $B468
	lda [ptr_c2],y
	and #$00
	sta a:VMDATAL	; plane 2 = 0
	and #$00
	sta a:VMDATAH	; plane 3 = 0
	iny
	dex
	bne datel_font_plane23_loop
	cpy #VID_FONT_BYTES
	bcc datel_font_tile_loop
	; Datel logo (186 4 bpp tiles, $1740 bytes) copied word by word right after
	; the font: VRAM $05A0, tiles $5A-$113.
	sep #$20
	lda #VID_VMAIN_INC_HI
	sta a:VMAIN	; +1 word after writing $2119
	rep #$30
	.a16
	lda #.loword(datel_logo)
	sta z:ptr_c2
	lda #^datel_logo
	sta z:ptr_c2+2
	ldx #$0000
	ldy #$0000
datel_logo_copy_loop:	; $B496
	lda [ptr_c2],y
	sta a:VMDATAL	; continues at VRAM $05A0 (tile $5A)
	iny
	iny
	inx
	inx
	cpx #VID_DATEL_LOGO_BYTES
	bcc datel_logo_copy_loop
	; Builds the logo map in the BG1 buffer (no map in ROM):
	; 6 rows of 30 consecutive tiles starting at $5A, placed from
	; row 3, column 1. ptr_c2 walks bg1_tiles and ptr_ba bg1_attrs; the
	; 16-bit counter tmp1 gives the tile number: its low byte goes to
	; bg1_tiles, its high byte (bit 8 of the tile number) to bg1_attrs.
	jsr clear_bg1_buffer
	jsr clear_bg2_buffer
	rep #$20
	lda #.loword(bg1_tiles)
	sta z:ptr_c2
	lda #.loword(bg1_attrs)
	sta z:ptr_ba
	sep #$20
	.a8
	lda #^bg1_tiles
	sta z:ptr_ba+2
	sta z:ptr_c2+2
	lda #$00
	rep #$30
	.a16
	lda z:ptr_c2
	clc
	adc #VID_DATEL_LOGO_ROW*VID_MAP_COLS
	inc a	; column 1
	sta z:ptr_c2
	lda z:ptr_ba
	clc
	adc #VID_DATEL_LOGO_ROW*VID_MAP_COLS
	inc a
	sta z:ptr_ba
	ldx #VID_LOGO_COLS
	lda #VID_DATEL_LOGO_TILE
	sta z:tmp1
	lda #$0000
	sta z:tmp0
datel_map_row_loop:	; $B4E1
	; One row: the row start is saved (ptr_c6 / freeze_src_ptr,
	; reused as temporaries) to then move to the next row (+32).
	rep #$20
	ldx #VID_LOGO_COLS
	lda z:ptr_c2
	sta z:ptr_c6
	lda z:ptr_ba
	sta z:freeze_src_ptr
	ldy #$0000
datel_map_col_loop:	; $B4F1
	sep #$20
	.a8
	lda z:tmp1
	sta [ptr_c2],y	; tile number, bits 0-7
	lda z:tmp1+1
	sta [ptr_ba],y	; attribute = bit 8 of tile number, palette 0
	rep #$20
	.a16
	lda z:tmp1
	inc a
	sta z:tmp1
	iny
	dex
	cpx #$0000
	bne datel_map_col_loop
	rep #$20
	lda z:ptr_c6
	clc
	adc #VID_MAP_COLS
	sta z:ptr_c2
	lda z:freeze_src_ptr
	clc
	adc #VID_MAP_COLS
	sta z:ptr_ba
	lda z:tmp0
	inc a
	sta z:tmp0
	cmp #VID_DATEL_LOGO_ROWS
	bne datel_map_row_loop
	; Screen on (brightness 0) with BG1 only; text in palette 1 on BG1.
	sep #$20
	.a8
	lda #$00
	sta a:INIDISP	; screen on, brightness 0
	lda #VID_TM_BG1
	sta a:TM
	lda #$01
	sta z:text_color	; palette 1 (colours 16-31)
	lda #$00
	sta z:text_layer	; text into the BG1 buffer
	rep #$20
	.a16
	php
	rep #$20
	lda #txt_datel_electronics_c_1995
	sta z:text_ptr
	lda #^txt_datel_electronics_c_1995
	sta z:text_ptr+2
	lda #(3 << 8) | 14	; row 14, column 3
	jsr print_text_at
	plp
	; Buffers sent to VRAM during VBlank, fade in, 60 frames
	; displayed, fade out, then no layer displayed any more.
	jsr wait_vblank
	jsr upload_text_buffers
	jsr fade_in
	sep #$20
	.a8
	lda #VID_LOGO_FRAMES
datel_hold_loop:	; $B55C
	jsr wait_vblank
	dec a
	bne datel_hold_loop
	jsr fade_out
	sep #$20
	lda #$00
	sta a:TM	; no layer displayed any more
	rts

; -----------------------------------------------------------------------------
; show_ar_logo ($B56D) — Action Replay logo (palette $01:8140, image $01:A7FD), fade, 60 frames
; -----------------------------------------------------------------------------
show_ar_logo:
	.a16
	.i8
	; Screen forced black; buffers filled with tile 0 (empty in the logo,
	; which overwrites the font at VRAM $0000).
	sep #$20
	.a8
	lda #VID_FORCE_BLANK
	sta a:INIDISP
	lda #$00
	sta z:clear_tile
	; Logo palette: 16 colours (32 bytes) into CGRAM 0-15.
	rep #$20
	.a16
	lda #.loword(ar_logo_palette)
	sta z:ptr_c2
	lda #^ar_logo_palette
	sta z:ptr_c2+2
	sep #$20
	.a8
	rep #$10
	.i16
	ldy #$0000
	lda #$00
	sta a:CGADD
arlogo_pal_loop:	; $B590
	lda [ptr_c2],y
	sta a:CGDATA
	iny
	cpy #VID_AR_PAL_BYTES
	bne arlogo_pal_loop
	; Logo image at VRAM $0000: $4B20 bytes = "ACTION REPLAY" logo (360
	; tiles) followed by "III" (241 tiles, never displayed). The copy overflows
	; up to VRAM $258F, onto the BG1 map ($2000), rewritten later by
	; upload_text_buffers. The font must be reloaded (load_font_tiles).
	sep #$20
	lda #VID_VMAIN_INC_HI
	sta a:VMAIN
	rep #$30
	.a16
	lda #VRAM_CHR
	sta a:VMADDL	; VRAM $0000 (overwrites the font)
	lda #.loword(ar_logo)
	sta z:ptr_c2
	lda #^ar_logo
	sta z:ptr_c2+2
	ldx #$0000
	ldy #$0000
arlogo_copy_loop:	; $B5BA
	lda [ptr_c2],y
	sta a:VMDATAL
	iny
	iny
	inx
	inx
	cpx #VID_AR_LOGO_BYTES
	bcc arlogo_copy_loop
	; Turns the screen back on at full brightness while the maps are built
	; in WRAM. No visible effect: TM = 0 since the end of show_datel_logo,
	; and the backdrop (colour 0 of ar_logo_palette) is $0000 = black, so
	; the screen stays black. No VRAM write happens before the next
	; upload_text_buffers (in VBlank), and INIDISP = 0 is set before fade_in.
	sep #$20
	.a8
	lda #VID_BRIGHT_MAX
	sta a:INIDISP
	jsr clear_bg1_buffer
	jsr clear_bg2_buffer
	; Logo map in the BG1 buffer: 12 rows of 30 consecutive tiles
	; from tile 0, placed at row 7, column 1 (same algorithm as
	; show_datel_logo).
	rep #$20
	.a16
	lda #.loword(bg1_tiles)
	sta z:ptr_c2
	lda #.loword(bg1_attrs)
	sta z:ptr_ba
	sep #$20
	.a8
	lda #^bg1_tiles
	sta z:ptr_ba+2
	sta z:ptr_c2+2
	lda #$00
	rep #$30
	.a16
	lda z:ptr_c2
	clc
	adc #VID_AR_LOGO_ROW*VID_MAP_COLS
	inc a	; column 1
	sta z:ptr_c2
	lda z:ptr_ba
	clc
	adc #VID_AR_LOGO_ROW*VID_MAP_COLS
	inc a
	sta z:ptr_ba
	ldx #VID_LOGO_COLS
	lda #$0000
	sta z:tmp1
	lda #$0000
	sta z:tmp0
arlogo_map_row_loop:	; $B60C
	rep #$20
	ldx #VID_LOGO_COLS
	lda z:ptr_c2
	sta z:ptr_c6
	lda z:ptr_ba
	sta z:freeze_src_ptr
	ldy #$0000
arlogo_map_col_loop:	; $B61C
	sep #$20
	.a8
	lda z:tmp1
	sta [ptr_c2],y
	lda z:tmp1+1
	sta [ptr_ba],y
	rep #$20
	.a16
	lda z:tmp1
	inc a
	sta z:tmp1
	iny
	dex
	cpx #$0000
	bne arlogo_map_col_loop
	rep #$20
	lda z:ptr_c6
	clc
	adc #VID_MAP_COLS
	sta z:ptr_c2
	lda z:freeze_src_ptr
	clc
	adc #VID_MAP_COLS
	sta z:ptr_ba
	lda z:tmp0
	inc a
	sta z:tmp0
	cmp #VID_AR_LOGO_ROWS
	bne arlogo_map_row_loop
	; BG1 only displayed, buffers sent, fade in, 60 frames,
	; fade out, then buffers cleared for what follows.
	sep #$20
	.a8
	lda #$00
	sta a:INIDISP
	lda #VID_TM_BG1
	sta a:TM
	jsr wait_vblank
	jsr upload_text_buffers
	jsr fade_in
	sep #$20
	lda #VID_LOGO_FRAMES
arlogo_hold_loop:	; $B669
	jsr wait_vblank
	dec a
	bne arlogo_hold_loop
	jsr fade_out
	jsr clear_bg1_buffer
	jsr clear_bg2_buffer
	rts

; -----------------------------------------------------------------------------
; draw_menu_background ($B679) — Builds the background pattern (8x3 tile blocks $150+) and sends it to BG3
; -----------------------------------------------------------------------------
draw_menu_background:
	.i8
	; Menu background on BG3: the small 8x3-tile logo (BG3 tiles $150-$167,
	; 2 bpp) is tiled. 4 columns of blocks (columns 0, 8, 16,
	; 24) x 8 rows (rows 0, 4, ... 28); each row leaves an empty line
	; (tile $59). highlight_pos is used here as the block offset in the buffer
	; (row*32 + column). The BG1 buffer is used as work buffer, then sent
	; to the BG3 map by upload_bg3_buffer.
	sep #$20
	lda #VID_TILE_SPACE
	sta z:clear_tile
	jsr clear_bg1_buffer
	jsr clear_bg2_buffer
	rep #$20
	.a16
	lda #$0000
	sta z:highlight_pos
	jsr draw_bg_block
menubg_col0_loop:	; $B68F
	rep #$20
	lda z:highlight_pos
	clc
	adc #VID_BG_BLOCK_PITCH*VID_MAP_COLS
	sta z:highlight_pos
	jsr draw_bg_block
	lda z:highlight_pos
	cmp #28*VID_MAP_COLS
	bne menubg_col0_loop
	; Block column no. 2 (column 8).
	rep #$20
	lda #VID_BG_BLOCK_W
	sta z:highlight_pos
	jsr draw_bg_block
menubg_col8_loop:	; $B6AD
	rep #$20
	lda z:highlight_pos
	clc
	adc #VID_BG_BLOCK_PITCH*VID_MAP_COLS
	sta z:highlight_pos
	jsr draw_bg_block
	lda z:highlight_pos
	cmp #28*VID_MAP_COLS+VID_BG_BLOCK_W
	bne menubg_col8_loop
	; Block column no. 3 (column 16).
	rep #$20
	lda #2*VID_BG_BLOCK_W
	sta z:highlight_pos
	jsr draw_bg_block
menubg_col16_loop:	; $B6CB
	rep #$20
	lda z:highlight_pos
	clc
	adc #VID_BG_BLOCK_PITCH*VID_MAP_COLS
	sta z:highlight_pos
	jsr draw_bg_block
	lda z:highlight_pos
	cmp #28*VID_MAP_COLS+2*VID_BG_BLOCK_W
	bne menubg_col16_loop
	; Block column no. 4 (column 24).
	rep #$20
	lda #3*VID_BG_BLOCK_W
	sta z:highlight_pos
	jsr draw_bg_block
menubg_col24_loop:	; $B6E9
	rep #$20
	lda z:highlight_pos
	clc
	adc #VID_BG_BLOCK_PITCH*VID_MAP_COLS
	sta z:highlight_pos
	jsr draw_bg_block
	lda z:highlight_pos
	cmp #28*VID_MAP_COLS+3*VID_BG_BLOCK_W
	bne menubg_col24_loop
	; Buffer sent to the BG3 map during VBlank.
	jsr wait_vblank
	jsr upload_bg3_buffer
	rts

; -----------------------------------------------------------------------------
; draw_bg_block ($B704) — Block of 8x3 tiles at buffer offset $B2
; -----------------------------------------------------------------------------
draw_bg_block:
	; ptr_c2 / ptr_ba = bg1_tiles / bg1_attrs + highlight_pos (block corner).
	rep #$20
	lda #.loword(bg1_tiles)
	sta z:ptr_c2
	lda #.loword(bg1_attrs)
	sta z:ptr_ba
	sep #$20
	.a8
	lda #^bg1_tiles
	sta z:ptr_ba+2
	sta z:ptr_c2+2
	lda #$00
	rep #$30
	.a16
	.i16
	lda z:ptr_c2
	clc
	adc z:highlight_pos
	sta z:ptr_c2
	lda z:ptr_ba
	clc
	adc z:highlight_pos
	sta z:ptr_ba
	; 3 rows of 8 consecutive tiles from $150; the counter's high byte
	; ($01 = bit 8 of the tile number) goes into the attributes, palette 0.
	rep #$20
	ldx #VID_BG_BLOCK_W
	lda #VID_BG3_PATTERN_TILE
	sta z:tmp1
	lda #$0000
	sta z:tmp0
bgblock_row_loop:	; $B739
	rep #$20
	ldx #VID_BG_BLOCK_W
	lda z:ptr_c2
	sta z:ptr_c6
	lda z:ptr_ba
	sta z:freeze_src_ptr
	ldy #$0000
bgblock_col_loop:	; $B749
	sep #$20
	.a8
	lda z:tmp1
	sta [ptr_c2],y
	lda z:tmp1+1
	sta [ptr_ba],y
	rep #$20
	.a16
	lda z:tmp1
	inc a
	sta z:tmp1
	iny
	dex
	cpx #$0000
	bne bgblock_col_loop
	rep #$20
	lda z:ptr_c6
	clc
	adc #VID_MAP_COLS
	sta z:ptr_c2
	lda z:freeze_src_ptr
	clc
	adc #VID_MAP_COLS
	sta z:ptr_ba
	lda z:tmp0
	inc a
	sta z:tmp0
	cmp #VID_BG_BLOCK_H
	bne bgblock_row_loop
	rts

; -----------------------------------------------------------------------------
; mh_trainer_controls ($B77E) — Help screen for trainer button combos (text depends on $F2)
; -----------------------------------------------------------------------------
mh_trainer_controls:
	.a8
	; Trainer help: the text depends on the chosen Start/Select order
	; (trainer_key_start), written in colour 5 at row 8, column 1.
	jsr clear_bg1_buffer
	jsr clear_bg2_buffer
	sep #$20
	lda #$05	; text in palette 5
	sta z:text_color
	lda z:trainer_key_start
	bne trainer_help_start_first
	rep #$20
	.a16
	php
	rep #$20
	lda #txt_select_start_clear_trainer
	sta z:text_ptr
	lda #^txt_select_start_clear_trainer
	sta z:text_ptr+2
	lda #(1 << 8) | 8	; row 8, column 1
	jsr print_text_at
	plp
	bra trainer_help_show
trainer_help_start_first:	; $B7A6
	.a8
	rep #$20
	.a16
	php
	rep #$20
	lda #txt_start_select_clear_trainer
	sta z:text_ptr
	lda #^txt_start_select_clear_trainer
	sta z:text_ptr+2
	lda #(1 << 8) | 8	; row 8, column 1
	jsr print_text_at
	plp
trainer_help_show:	; $B7BC
	; Displays, then runs the small embedded menu below (a single button
	; that returns to the options menu).
	jsr wait_vblank
	jsr upload_text_buffers
	sep #$20
	.a8
	rep #$20
	.a16
	lda #mi_B7D3
	sta z:menu_item_ptr
	lda #^mi_B7D3
	sta z:menu_item_ptr+2
	jmp menu_run
; menu embedded in the code
mi_B7D3:
	MENU_ITEM mi_end_B7E6, 3, 8, 14, 1, MENU_BUTTON, mh_options_menu, txt_special_functions, txt_options
mi_end_B7E6:
	MENU_END

; -----------------------------------------------------------------------------
; dead_hex_dump ($B7E8) — Dead code: hex memory dump then infinite loop
; -----------------------------------------------------------------------------
dead_hex_dump:
	.a8
	pha
	phx
	phy
	php
	rep #$30
	.a16
	jsr clear_bg1_buffer
	jsr clear_bg2_buffer
	jsr upload_text_buffers
	lda #$0601	; row 1, column 6
	jsr set_text_pos
	; The string pointer targets $00:B855 = start of upload_text_buffers
	; (code, not text): print_string would output the opcode bytes
	; 48 DA 5A 08 E2 20 C2 10 A9 80 8D 15 21 A9 up to the $00 of "lda #$00"
	; ($08 acting as a colour change). ? Probably a stale address from an
	; earlier build where a title string was there; dead code, so unverifiable.
	lda #$B855
	sta z:text_ptr
	lda #$0000
	sta z:text_ptr+2
	jsr print_string
	; Address $00:0000, displayed at row 4 column 2, followed by 8 bytes.
	lda #$0000
	sta z:ptr_c6
	sta z:ptr_c6+2
	lda #$0204	; row 4, column 2
	sta z:tmp1
	ldy #$0000
	sty z:tmp0
	sty z:tmp2
	lda z:tmp1
	clc
	adc z:tmp0
	jsr set_text_pos
	lda z:ptr_c6+2
	jsr print_hex_byte
	lda z:ptr_c6
	jsr print_hex_word
	lda #$2020	; space
	jsr put_char
	phy
	lda z:tmp0
	asl a
	asl a
	asl a
	sta z:tmp2
	tay
	sep #$20
hexdump_byte_loop:	; $B840
	.a8
	lda [ptr_c6],y
	jsr print_hex_byte
	iny
	cpy #$0008
	bne hexdump_byte_loop
	jsr wait_vblank
	jsr upload_text_buffers
hexdump_hang:	; $B851
	nop
	jmp hexdump_hang

; -----------------------------------------------------------------------------
; upload_text_buffers ($B855) — DMA ch2: buffers $7E:6200/6600 -> VRAM $2000 (BG1), $7E:6A00/6E00 -> $2800 (BG2), screen on
; -----------------------------------------------------------------------------
upload_text_buffers:
	; Four DMAs (channel 2, mode 0: 1 byte to a single register), $400 bytes
	; each (the caller has placed itself at the start of VBlank):
	;   1. bg1_attrs -> high bytes of the BG1 map ($2119, VMAIN = $80);
	;   2. bg1_tiles -> low bytes of the BG1 map ($2118, VMAIN = $00);
	;   3. and 4. same for BG2 (bg2_attrs, bg2_tiles -> VRAM $2800).
	; VMAIN selects after which byte the VRAM address advances: thus each
	; pass touches only one half of the map words.
	pha
	phx
	phy
	php
	sep #$20
	rep #$10
	lda #VID_VMAIN_INC_HI
	sta a:VMAIN
	lda #$00
	sta a:DMAP2	; DMA mode 0, A -> B, incrementing address
	ldy #VRAM_BG1_MAP
	sty a:VMADDL
	lda #<VMDATAH
	sta a:BBAD2
	ldy #.loword(bg1_attrs)
	sty a:A1TL2
	lda #^bg1_attrs
	sta a:A1B2
	ldy #VID_MAP_BYTES
	sty a:DASL2
	lda #VID_DMA_CH2
	sta a:MDMAEN
	lda #VID_VMAIN_INC_LO
	sta a:VMAIN	; +1 word after writing $2118
	lda #$00
	sta a:DMAP2
	ldy #VRAM_BG1_MAP
	sty a:VMADDL
	lda #<VMDATAL
	sta a:BBAD2
	ldy #.loword(bg1_tiles)
	sty a:A1TL2
	lda #^bg1_tiles
	sta a:A1B2
	ldy #VID_MAP_BYTES
	sty a:DASL2
	lda #VID_DMA_CH2
	sta a:MDMAEN
	lda #VID_VMAIN_INC_HI
	sta a:VMAIN
	lda #$00
	sta a:DMAP2
	ldy #VRAM_BG2_MAP
	sty a:VMADDL
	lda #<VMDATAH
	sta a:BBAD2
	ldy #.loword(bg2_attrs)
	sty a:A1TL2
	lda #^bg2_attrs
	sta a:A1B2
	ldy #VID_MAP_BYTES
	sty a:DASL2
	lda #VID_DMA_CH2
	sta a:MDMAEN
	lda #VID_VMAIN_INC_LO
	sta a:VMAIN
	lda #$00
	sta a:DMAP2
	ldy #VRAM_BG2_MAP
	sty a:VMADDL
	lda #<VMDATAL
	sta a:BBAD2
	ldy #.loword(bg2_tiles)
	sty a:A1TL2
	lda #^bg2_tiles
	sta a:A1B2
	ldy #VID_MAP_BYTES
	sty a:DASL2
	lda #VID_DMA_CH2
	sta a:MDMAEN
	; Turns the screen back on at full brightness.
	lda #VID_BRIGHT_MAX
	sta a:INIDISP
	plp
	.a16
	ply
	plx
	pla
	rts

; -----------------------------------------------------------------------------
; set_text_pos ($B913) — A = (column<<8)|row -> $53/$54 and buffer offset $1F = row*32+column
; -----------------------------------------------------------------------------
set_text_pos:
	; Low byte of A = row, high byte = column (stored together in
	; text_row/text_col); text_offset = row*32 + column.
	pha
	php
	rep #$20
	rep #$10
	sta z:text_row
	pha
	xba
	and #$00FF
	sta z:text_offset
	pla
	and #$00FF
	asl a
	asl a
	asl a
	asl a
	asl a
	clc
	adc z:text_offset
	sta z:text_offset
	plp
	pla
	rts

; -----------------------------------------------------------------------------
; move_pointer ($B933) — Moves the pointer ($35,$36) with the pad (x2 except keyboard mode $F7) and the mouse, bounds $08-$FA
; -----------------------------------------------------------------------------
move_pointer:
	.a8
	; Waits for the end of joypad auto-read (joy_hi up to date).
	phy
	phx
	pha
	php
	sep #$20
movptr_wait_autojoy:	; $B939
	lda a:HVBJOY
	and #VID_HVBJOY_AUTOJOY
	bne movptr_wait_autojoy
	; D-pad (joy_hi = $4219: Up=8, Down=4, Left=2,
	; Right=1): 2 pixels per frame, only 1 on a keyboard item
	; (keyboard_mode) to aim at keys more precisely.
	lda z:joy_hi
	and #>(JOY_UP|JOY_DOWN|JOY_LEFT|JOY_RIGHT)
	beq movptr_mouse_x
	bit #>JOY_RIGHT
	beq movptr_test_left
	lda z:keyboard_mode
	bne movptr_right_1px
	inc z:pointer_x
movptr_right_1px:	; $B950
	inc z:pointer_x
movptr_test_left:	; $B952
	lda z:joy_hi
	bit #>JOY_LEFT
	beq movptr_test_down
	lda z:keyboard_mode
	bne movptr_left_1px
	dec z:pointer_x
movptr_left_1px:	; $B95E
	dec z:pointer_x
movptr_test_down:	; $B960
	lda z:joy_hi
	bit #>JOY_DOWN
	beq movptr_test_up
	lda z:keyboard_mode
	bne movptr_down_1px
	inc z:pointer_y
movptr_down_1px:	; $B96C
	inc z:pointer_y
movptr_test_up:	; $B96E
	lda z:joy_hi
	bit #>JOY_UP
	beq movptr_mouse_x
	lda z:keyboard_mode
	bne movptr_up_1px
	dec z:pointer_y
movptr_up_1px:	; $B97A
	dec z:pointer_y
movptr_mouse_x:	; $B97C
	; Mouse: the motion of both ports (mouse_dx port 1 in low byte,
	; port 2 in high byte) is added. Sign + magnitude format:
	; bit 7 = direction (1 = left/up), bits 0-6 = magnitude.
	; X: the motion is rejected if it leaves $08-$F9.
	rep #$30
	.a16
	rep #$30
	lda z:mouse_dx
	xba
	sta z:tmp0
	xba
	clc
	adc z:tmp0
	sep #$20
	.a8
	sep #$20
	pha
	and #VID_MOUSE_SIGN
	beq movptr_mouse_right
	pla
	sec
	sbc #VID_MOUSE_SIGN
	sta z:tmp0
	lda z:pointer_x
	sbc z:tmp0
	cmp #VID_POINTER_MIN_X
	bcc movptr_mouse_y
	sta z:pointer_x
	jmp movptr_mouse_y
movptr_mouse_right:	; $B9A5
	pla
	clc
	adc z:pointer_x
	cmp #VID_POINTER_MAX_X
	bcs movptr_mouse_y
	sta z:pointer_x
movptr_mouse_y:	; $B9AF
	; Y: same computation, without any bound.
	rep #$30
	.a16
	lda z:mouse_dy
	xba
	sta z:tmp0
	xba
	clc
	adc z:tmp0
	sep #$20
	.a8
	sep #$20
	pha
	and #VID_MOUSE_SIGN
	beq movptr_mouse_down
	pla
	sec
	sbc #VID_MOUSE_SIGN
	sta z:tmp0
	lda z:pointer_y
	sbc z:tmp0
	sta z:pointer_y
	jmp movptr_done
movptr_mouse_down:	; $B9D2
	pla
	clc
	adc z:pointer_y
	sta z:pointer_y
movptr_done:	; $B9D8
	plp
	pla
	plx
	ply
	rts

; -----------------------------------------------------------------------------
; clear_bg1_buffer ($B9DD) — Fills BG1 buffer $7E:6200 (tile $F0) and its attributes $7E:6600 (0)
; -----------------------------------------------------------------------------
clear_bg1_buffer:
	; A single loop of $800 bytes: the first $400 (tiles) receive
	; clear_tile, then A becomes 0 for the $400 attribute bytes
	; (palette 0, tile < $100).
	pha
	phx
	phy
	php
	sep #$20
	rep #$10
	lda z:clear_tile
	ldy #$0000
	ldx #$0000
clrbg1_loop:	; $B9ED
	sta f:bg1_tiles,x
	inx
	iny
	cpx #2*VID_MAP_BYTES
	beq clrbg1_done
	cpy #VID_MAP_BYTES
	bne clrbg1_loop
	lda #$00
	ldy #$0000
	bra clrbg1_loop
clrbg1_done:	; $BA04
	plp
	.a16
	ply
	plx
	pla
	rts

; -----------------------------------------------------------------------------
; clear_bg2_buffer ($BA09) — Fills BG2 buffer $7E:6A00 (tile $F0) and its attributes $7E:6E00 (0)
; -----------------------------------------------------------------------------
clear_bg2_buffer:
	; Same algorithm as clear_bg1_buffer, on bg2_tiles/bg2_attrs.
	pha
	phx
	phy
	php
	sep #$20
	rep #$10
	.a8
	lda z:clear_tile
	ldy #$0000
	ldx #$0000
clrbg2_loop:	; $BA19
	sta f:bg2_tiles,x
	inx
	iny
	cpx #2*VID_MAP_BYTES
	beq clrbg2_done
	cpy #VID_MAP_BYTES
	bne clrbg2_loop
	lda #$00
	ldy #$0000
	bra clrbg2_loop
clrbg2_done:	; $BA30
	plp
	.a16
	ply
	plx
	pla
	rts

; -----------------------------------------------------------------------------
; ppu_setup_bgs ($BA35) — Mode 1, BG1/2/3 + sprites, BG maps at $2000/$2800/$2C00
; -----------------------------------------------------------------------------
ppu_setup_bgs:
	; TM = BG1+BG2+BG3+sprites. 32x32 maps: BG1 $2000, BG2 $2800,
	; BG3 $2C00 (BGnSC = address >> 8, size 0). Mode 1 (BG1/BG2 4 bpp,
	; BG3 2 bpp).
	pha
	php
	sep #$20
	.a8
	.i8
	sep #$10
	lda #VID_TM_MENU
	sta a:TM
	lda #VID_VMAIN_INC_HI
	sta a:VMAIN
	lda #>VRAM_BG1_MAP
	sta a:BG1SC
	lda #>VRAM_BG2_MAP
	sta a:BG2SC
	lda #>VRAM_BG3_MAP
	sta a:BG3SC
	lda #$00
	sta a:BG4SC	; BG4 unused in mode 1
	lda #VID_BGMODE_1
	sta a:BGMODE
	plp
	pla
	rts

; -----------------------------------------------------------------------------
; read_joypads ($BA61) — Auto-read: $1B=$4218, $1C=$4219, OR joypad 2 if present
; -----------------------------------------------------------------------------
read_joypads:
	; Auto-read ($4200 bit 0 enabled by boot): wait until it is
	; finished, then read joypad 1. Joypad 2 is ORed in if
	; it is plugged in ($4218/$421A = $FF: nothing plugged in, or mouse?).
	phx
	phy
	pha
	php
	sep #$30
joy_wait_autoread:	; $BA67
	lda a:HVBJOY
	and #VID_HVBJOY_AUTOJOY
	bne joy_wait_autoread
	stz a:JOYSER0	; No effect: latch already 0 (auto-read and mouse_set_speed leave it low)
	lda a:JOY1L
	sta z:joy_lo
	lda a:JOY1H
	sta z:joy_hi
	lda a:JOY2L
	cmp #$FF	; nothing on port 2?
	beq joy_done
	ora z:joy_lo
	sta z:joy_lo
	lda a:JOY2H
	ora z:joy_hi
	sta z:joy_hi
joy_done:	; $BA8D
	plp
	.a16
	.i16
	pla
	ply
	plx
	rts

; -----------------------------------------------------------------------------
; read_mice ($BA92) — Reads the mouse on port 2 then port 1; new mouse -> mouse_set_speed
; -----------------------------------------------------------------------------
read_mice:
	; Port 2 first (X = 1), then port 1 (X = 0). The low byte of the
	; auto-read ($421A / $4218) contains, for a mouse:
	;   bit 7 = right button, bit 6 = left button, bits 5-4 = sensitivity,
	;   bits 3-0 = signature %0001.
	; A newly appeared mouse goes through mouse_set_speed.
	; If port 2 has a new mouse, port 1 is not read this frame.
	phx
	phy
	pha
	php
	sep #$20
	sep #$10
mice_wait_autoread:	; $BA9A
	.a8
	.i8
	lda a:HVBJOY
	and #VID_HVBJOY_AUTOJOY
	bne mice_wait_autoread
	ldx #$01	; X = 1: port 2
	lda a:JOY2L
	jsr read_mouse_port
	lda z:mouse_new+1
	beq mice_port1
	jsr mouse_set_speed
	stz z:mouse_new+1
	plp
	.i16
	pla
	ply
	plx
	rts
mice_port1:	; $BAB7
	.i8
	dex	; X = 0: port 1
	lda a:JOY1L
	jsr read_mouse_port
	lda z:mouse_new
	beq mice_done
	jsr mouse_set_speed
	stz z:mouse_new
mice_done:	; $BAC7
	plp
	.i16
	pla
	ply
	plx
	rts

; -----------------------------------------------------------------------------
; read_mouse_port ($BACC) — Port X: mouse signature -> 16 bits of movement $0C,x (Y)/$0E,x (X), buttons $10,x
; -----------------------------------------------------------------------------
read_mouse_port:
	.i8
	; A = low byte of the port's auto-read (status), kept to
	; extract the buttons from it.
	sta z:mouse_tmp_status
	and #$0F
	cmp #VID_MOUSE_SIGNATURE
	beq mouse_port_present
	; No mouse signature: the whole port state is forgotten.
	stz z:mouse_present,x
	stz z:mouse_dx,x
	stz z:mouse_dy,x
	stz z:mouse_buttons,x
	stz z:mouse_btn_edge,x
	stz z:mouse_btn_prev,x
	rts
mouse_port_present:	; $BAE1
	; First frame the mouse is seen: mark it present and
	; new, without reading motion.
	lda z:mouse_present,x
	bne mouse_port_read
	lda #$01
	sta z:mouse_present,x
	sta z:mouse_new,x
	rts
mouse_port_read:	; $BAEC
	; Auto-read already consumed the first 16 bits; bits 17-32 are
	; read serially on $4016/$4017 (bit 0). Chained rotates
	; shift the bits through mouse_dx then mouse_dy: after 16 bits,
	; mouse_dy = 1st byte (vertical motion) and mouse_dx = 2nd byte
	; (horizontal), each as sign + magnitude.
	ldy #VID_MOUSE_MOTION_BITS
mouse_port_bit_loop:	; $BAEE
	lda a:JOYSER0,x
	lsr a	; data bit -> carry
	rol z:mouse_dx,x
	rol z:mouse_dy,x
	dey
	bne mouse_port_bit_loop
	; Buttons: bit 7 then bit 6 of the status byte -> mouse_buttons =
	; %000000RL (R = right, L = left).
	stz z:mouse_buttons,x
	rol z:mouse_tmp_status
	rol z:mouse_buttons,x
	rol z:mouse_tmp_status
	rol z:mouse_buttons,x
	; mouse_btn_edge = new button state if it changed since the previous
	; frame, 0 otherwise.
	lda z:mouse_buttons,x
	eor z:mouse_btn_prev,x
	bne mouse_port_btn_changed
	stz z:mouse_btn_edge,x
	rts
mouse_port_btn_changed:	; $BB0C
	lda z:mouse_buttons,x
	sta z:mouse_btn_edge,x
	sta z:mouse_btn_prev,x
	rts

; -----------------------------------------------------------------------------
; mouse_set_speed ($BB13) — Cycles the mouse sensitivity until the target (buggy: $05,x flag, absolute $0008,x/$000A,x = WRAM)
; -----------------------------------------------------------------------------
mouse_set_speed:
	; Mouse sensitivity setting (Nintendo mouse protocol): a
	; clock pulse (read of $4016/$4017) while latch is
	; 1 moves the mouse to the next sensitivity (0 -> 1 -> 2 -> 0).
	; The report is then re-read (latch 1 then 0, 10 bits skipped, then
	; bits 11-12 = sensitivity) and this is repeated until the target value
	; is reached, at most 16 times. Failure -> mouse_speed = $80.
	; BUG: the enable flag is read at $05,x instead of mouse_present,x.
	; $05 is only ever written with 0 (main_init), so for port 1 (X = 0)
	; the routine fails at once without touching the mouse (checked in the
	; emulator with a mouse signature on port 1: one call, $0A = $80, no
	; clock pulse). The only exception is the very first read_mice of a
	; power-on, before main_init has run, when $05 is uninitialized SRAM.
	; For port 2 (X = 1) it reads $06 = port 1 presence instead.
	; BUG: the target and the read value use absolute $0008,x/$000A,x.
	; With DBR = 0 these are WRAM $7E:0008-$000B, not the DP variables
	; mouse_speed_target/mouse_speed. The BIOS never writes the target, so
	; it is whatever WRAM holds (power-on content or game data); a value
	; above 3 can never match and gives 16 sensitivity steps. The value
	; read is not kept on success, and mouse_speed is never read anywhere:
	; the routine has no effect on the BIOS itself, only on the mouse.
	php
	sep #$30
	sep #$30
	lda z:mouse_flag_05,x
	beq mspeed_failed
	lda #VID_MOUSE_RETRIES
	sta z:mouse_retry
mspeed_try:	; $BB20
	lda #$01
	sta a:JOYSER0	; latch = 1
	lda a:JOYSER0,x	; clock pulse with latch high: next sensitivity
	lda #$00
	sta a:JOYSER0
	; New latch to re-read the full report; A = 0 also serves to
	; clear the read sensitivity byte.
	lda #$01
	sta a:JOYSER0
	lda #$00
	sta a:JOYSER0
	sta a:wram_mouse_tmp,x
	ldy #$0A	; 10 bits skipped
mspeed_skip_bits:	; $BB3C
	lda a:JOYSER0,x
	dey
	bne mspeed_skip_bits
	lda a:JOYSER0,x	; bit 11
	lsr a
	rol a:wram_mouse_tmp,x
	lda a:JOYSER0,x	; bit 12
	lsr a
	rol a:wram_mouse_tmp,x
	lda a:wram_mouse_tmp,x
	cmp a:wram_mouse_cmp,x	; target sensitivity
	beq mspeed_done
	dec z:mouse_retry
	bne mspeed_try
mspeed_failed:	; $BB5C
	lda #VID_MOUSE_SPEED_FAIL
	sta z:mouse_speed,x
mspeed_done:	; $BB60
	plp
	rts

; -----------------------------------------------------------------------------
; dead_wait_b_press ($BB62) — Dead code: waits for B
; -----------------------------------------------------------------------------
dead_wait_b_press:
	jsr wait_vblank
	rep #$30
	.a16
	.i16
	rep #$30
	lda z:joy_lo
	and #JOY_B
	beq dead_wait_b_press
	rts

; -----------------------------------------------------------------------------
; mosaic_out ($BB71) — Mosaic from 15 to 0 (2 frames per step)
; -----------------------------------------------------------------------------
mosaic_out:
	.a8
	; MOSAIC = size<<4 | BG1+BG2; size goes down from 15 to 0, two frames
	; per step (the image "reforms").
	phx
	pha
	php
	sep #$30
	.i8
	sep #$30
	lda #VID_MOSAIC_MAX
	tax
mosout_step:	; $BB7B
	jsr wait_vblank
	jsr wait_vblank
	txa
	cmp #$00
	bmi mosout_done
	tax
	asl a
	asl a
	asl a
	asl a
	clc
	adc #VID_MOSAIC_BG12
	sta a:MOSAIC	; size | BG1+BG2
	txa
	sec
	sbc #$01
	tax
	bra mosout_step
mosout_done:	; $BB98
	plp
	.i16
	pla
	plx
	rts

; -----------------------------------------------------------------------------
; mosaic_in ($BB9C) — Mosaic from 0 to 15
; -----------------------------------------------------------------------------
mosaic_in:
	.a16
	; Size goes up from 0 to 15, one frame per step (the image "dissolves").
	phx
	pha
	php
	sep #$30
	.a8
	.i8
	sep #$30
	lda #$00
	tax
mosin_step:	; $BBA6
	jsr wait_vblank
	txa
	cmp #VID_MOSAIC_MAX+1
	bpl mosin_done
	tax
	asl a
	asl a
	asl a
	asl a
	clc
	adc #VID_MOSAIC_BG12
	sta a:MOSAIC	; size | BG1+BG2
	txa
	clc
	adc #$01
	tax
	bra mosin_step
mosin_done:	; $BBC0
	plp
	.a16
	.i16
	pla
	plx
	rts

; -----------------------------------------------------------------------------
; dead_bcd_to_bin ($BBC4) — Dead code: converts BCD byte A to binary
; -----------------------------------------------------------------------------
dead_bcd_to_bin:
	.a8
	; Tens*10 = (tens<<4)>>1 + (tens<<4)>>3 = tens*8 + tens*2.
	php
	sep #$30
	.i8
	sep #$30
	tay
	and #$F0
	lsr a
	sta z:tmp1
	lsr a
	lsr a
	clc
	adc z:tmp1
	sta z:tmp1
	tya
	and #$0F
	clc
	adc z:tmp1
	plp
	.i16
	rts

; -----------------------------------------------------------------------------
; wait_vblank ($BBDE) — Waits for the end then the start of VBlank
; -----------------------------------------------------------------------------
wait_vblank:
	php
	sep #$20
	sep #$10
vbl_wait_end:	; $BBE3
	.i8
	; If already in VBlank, wait for its end to be sure to have
	; a full VBlank ahead.
	bit a:HVBJOY	; bit 7 = VBlank in progress
	bmi vbl_wait_end
vbl_wait_start:	; $BBE8
	bit a:HVBJOY
	bpl vbl_wait_start
	plp
	.a16
	.i16
	rts

; -----------------------------------------------------------------------------
; set_backdrop_color ($BBEF) — Palette color 0 = $23/$24 (called by bios_nmi)
; -----------------------------------------------------------------------------
set_backdrop_color:
	.a8
	.i8
	pha
	php
	sep #$30
	sep #$30
	lda #$00
	sta a:CGADD	; colour 0 = background
	lda z:backdrop_color
	sta a:CGDATA
	lda z:backdrop_color+1
	sta a:CGDATA
	plp
	pla
	rts

; -----------------------------------------------------------------------------
; print_string ($BC07) — Prints string [$EA] (zero-terminated) at the current position
; -----------------------------------------------------------------------------
print_string:
	pha
	phy
	php
	sep #$20
	rep #$10
	.i16
	ldy #$0000
prstr_loop:	; $BC11
	lda [text_ptr],y
	cmp #$00
	beq prstr_done
	jsr put_char
	iny
	bra prstr_loop
prstr_done:	; $BC1D
	; No effect: this ldy is undone by the ply below (plp first restores
	; the index size, so ply pulls exactly what phy pushed).
	ldy z:dp_unused_1d
	plp
	.a16
	ply
	pla
	rts

; -----------------------------------------------------------------------------
; print_text_at ($BC23) — Prints [$EA] at position A; $0A = next line, $0D = back to starting column
; -----------------------------------------------------------------------------
print_text_at:
	pha
	phx
	phy
	php
	sta z:text_start_pos
	jsr set_text_pos
	sep #$20
	rep #$10
	.a8
	ldy #$0000
prtxt_loop:	; $BC33
	; Control codes: $0A = next line (at the start column), $0D =
	; back to the start position; other characters go to put_char.
	lda [text_ptr],y
	cmp #$00
	beq prtxt_done
	cmp #VID_CHR_LF
	beq prtxt_newline
	cmp #VID_CHR_CR
	bne prtxt_char
	rep #$20
	.a16
	lda z:text_start_pos
	jsr set_text_pos
	sep #$20
	.a8
	iny
	bra prtxt_loop
prtxt_newline:	; $BC4D
	rep #$20
	.a16
	lda z:text_start_pos
	clc
	adc #$0001
	sta z:text_start_pos
	jsr set_text_pos
	sep #$20
	.a8
	iny
	bra prtxt_loop
prtxt_char:	; $BC5F
	jsr put_char
	iny
	bra prtxt_loop
prtxt_done:	; $BC65
	plp
	.a16
	ply
	plx
	pla
	rts

; -----------------------------------------------------------------------------
; put_char ($BC6A) — Character A: <9 = color $21, $0D/$0A/$0B = cursor; else ASCII->tile ($BD32) into BG1 or BG2 ($42)
; -----------------------------------------------------------------------------
put_char:
	; Codes 0-8: change the text colour (sub-palette).
	phy
	php
	sep #$20
	sep #$10
	.a8
	.i8
	cmp #VID_CHR_COLOR_LIMIT
	bcs putc_test_cr
	sta z:text_color
	jmp putc_done
putc_test_cr:	; $BC79
	; $0D: back to column 0 on the same row.
	cmp #VID_CHR_CR
	bne putc_test_lf
	lda #$00
	sta z:text_col
	rep #$20
	.a16
	rep #$10
	.i16
	lda z:text_row
	jsr set_text_pos
	sep #$20
	.a8
	sep #$10
	.i8
	jmp putc_done
putc_test_lf:	; $BC91
	; $0A: next row (same column), wrapping to row 0 after 31.
	cmp #VID_CHR_LF
	bne putc_test_up
	inc z:text_row
	lda z:text_row
	cmp #VID_MAP_ROWS
	bcc putc_lf_setpos
	lda #$00
	sta z:text_row
putc_lf_setpos:	; $BCA1
	rep #$20
	.a16
	rep #$10
	.i16
	lda z:text_row
	jsr set_text_pos
	sep #$20
	.a8
	sep #$10
	.i8
	jmp putc_done
putc_test_up:	; $BCB1
	; $0B: previous row (same column), wrapping to row 31.
	cmp #VID_CHR_UP
	bne putc_glyph
	dec z:text_row
	lda z:text_row
	cmp #$00
	bpl putc_up_setpos
	lda #VID_MAP_ROWS-1
	sta z:text_row
putc_up_setpos:	; $BCC1
	rep #$20
	.a16
	rep #$10
	.i16
	lda z:text_row
	jsr set_text_pos
	sep #$20
	.a8
	sep #$10
	.i8
	jmp putc_done
putc_glyph:	; $BCD1
	; Printable character: ASCII -> tile number via char_to_tile (ROM), or
	; via a WRAM copy if font_select = $35 (never the case in practice).
	phx
	pha
	lda z:font_select
	cmp #VID_FONT_WRAM_MAGIC
	beq putc_wram_table
	pla
	tax
	lda f:char_to_tile,x	; ASCII -> tile number
	plx
	jmp putc_store
putc_wram_table:	; $BCE3
	pla
	tax
	lda f:wram_char_table,x
	plx
putc_store:	; $BCEA
	; screen_ptr = buffer of the selected layer (text_layer: 0 = BG1, else
	; BG2) + text_offset; the cursor advances one cell.
	pha
	sep #$20
	rep #$10
	.i16
	lda z:text_layer
	bne putc_bg2
	rep #$20
	.a16
	lda #.loword(bg1_tiles)
	jmp putc_addr
putc_bg2:	; $BCFB
	.a8
	rep #$20
	.a16
	lda #.loword(bg2_tiles)
putc_addr:	; $BD00
	clc
	adc z:text_offset
	sta z:screen_ptr
	inc z:text_offset
	; No effect: both branches load the same bank $7E (bg1_tiles and
	; bg2_tiles share a bank), so the test on text_layer is redundant.
	sep #$20
	.a8
	lda z:text_layer
	bne putc_bank_bg2
	lda #^bg1_tiles
	jmp putc_bank_set
putc_bank_bg2:	; $BD12
	lda #^bg2_tiles
putc_bank_set:	; $BD14
	sta z:screen_ptr+2
	; Tile into the buffer, attribute ($400 bytes further) = text_color<<2
	; (palette ppp bits).
	pla
	sta [screen_ptr]
	ldy #VID_MAP_BYTES
	lda z:text_color
	asl a	; text_color<<2 = ppp bits
	asl a
	sta [screen_ptr],y
	; Next column. BUG: text_col wraps after column 32 (33 cells,
	; one too many) and text_offset is not recomputed: it keeps going
	; linearly, so it wraps to the next row after 32 cells. Past column
	; 31, text_col/text_row no longer match text_offset. Latent: this only
	; matters if a line longer than 32 characters is followed by a
	; $0A/$0B/$0D handled by put_char, which use text_row/text_col.
	lda z:text_col
	inc a
	cmp #VID_MAP_COLS+1
	bcc putc_col_ok
	lda #$00
	inc z:text_row
putc_col_ok:	; $BD2D
	sta z:text_col
putc_done:	; $BD2F
	plp
	ply
	rts
char_to_tile:
	.byte $44,$44,$44,$44,$44,$44,$44,$44,$44,$44,$44,$44,$44,$44,$44,$44
	.byte $44,$44,$44,$44,$44,$44,$44,$44,$44,$44,$44,$44,$44,$44,$44,$44
	.byte $59,$44,$44,$44,$44,$3E,$44,$44,$22,$23,$44,$46,$42,$52,$43,$45
	.byte $48,$49,$4A,$4B,$4C,$4D,$4E,$4F,$50,$51,$57,$44,$40,$47,$41,$44
	.byte $44,$00,$01,$02,$03,$04,$05,$06,$07,$08,$09,$0A,$0B,$0C,$0D,$0E
	.byte $0F,$10,$11,$12,$13,$14,$15,$16,$17,$18,$19,$54,$44,$55,$1F,$3F
	.byte $56,$24,$25,$26,$27,$28,$29,$2A,$2B,$2C,$2D,$2E,$2F,$30,$31,$32
	.byte $33,$34,$35,$36,$37,$38,$39,$3A,$3B,$3C,$3D,$44,$47,$44,$1C,$44
	.byte $44,$44,$44,$44,$44,$44,$44,$44,$44,$44,$44,$44,$44,$44,$44,$44
	.byte $1C,$44,$44,$44,$44,$44,$44,$44,$44,$44,$44,$44,$44,$44,$44,$44
	.byte $5A,$5B,$5C,$5D,$5E,$5F,$60,$61,$62,$63,$64,$44,$44,$44,$44,$44
	.byte $69,$6A,$6B,$6C,$6D,$6E,$6F,$70,$71,$72,$73,$74,$75,$76,$77,$78
	.byte $79,$7A,$7B,$7C,$7D,$7E,$7F,$80,$81,$82,$83,$84,$85,$86,$87,$88
	.byte $89,$8A,$8B,$8C,$8D,$8E,$8F,$90,$91,$92,$93,$94,$95,$96,$97,$98
	.byte $99,$9A,$9B,$9C,$9D,$9E,$9F,$A0,$A1,$A2,$A3,$A4,$A5,$A6,$A7,$A8
	.byte $A9,$AA,$AB,$AC,$AD,$AE,$AF,$B0,$B1,$B2,$44,$44,$44,$44,$44,$44

; -----------------------------------------------------------------------------
; print_hex_word ($BE32) — Prints A (16 bits) in hex
; -----------------------------------------------------------------------------
print_hex_word:
	.a16
	php
	rep #$20
	rep #$10
	pha
	xba
	jsr print_hex_byte
	pla
	jsr print_hex_byte
	plp
	rts

; -----------------------------------------------------------------------------
; print_hex_byte ($BE42) — Prints A (8 bits) in hex
; -----------------------------------------------------------------------------
print_hex_byte:
	phx
	phy
	pha
	php
	sep #$20
	.a8
	sep #$10
	.i8
	pha
	lsr a
	lsr a
	lsr a
	lsr a
	jsr print_hex_nibble
	pla
	jsr print_hex_nibble
	plp
	.a16
	.i16
	pla
	ply
	plx
	rts

; -----------------------------------------------------------------------------
; print_hex_nibble ($BE5B) — Prints the low nibble of A in hex
; -----------------------------------------------------------------------------
print_hex_nibble:
	php
	sep #$30
	.a8
	.i8
	; '0'-'9', then +7 (adc #6 with the carry set by cmp) for 'A'-'F'.
	and #$0F
	clc
	adc #'0'
	cmp #'9'+1
	bcc hexnib_put
	adc #'A'-'9'-2
hexnib_put:	; $BE69
	jsr put_char
	plp
	rts

; -----------------------------------------------------------------------------
; init_oam ($BE6E) — Initializes OAM (128 sprites off-screen)
; -----------------------------------------------------------------------------
init_oam:
	; OBSEL = 0: 8x8/16x16 sprites, tiles at VRAM $0000.
	; Low table: each sprite at X = $70, Y = $E5 (below the visible screen),
	; tile $89, attribute 0. The loop runs 129 times instead of 128: the
	; last one overflows into the first 4 bytes of the high table.
	pha
	phx
	phy
	php
	sep #$20
	rep #$10
	.i16
	lda #$00
	sta a:OBSEL	; 8x8/16x16 sprites, tiles at VRAM $0000
	ldx #$0000
	stx a:OAMADDL
	lda #$00
	ldx #$0000
oam_low_loop:	; $BE86
	lda #$70	; X
	sta a:OAMDATA
	lda #VID_OAM_HIDDEN_Y
	sta a:OAMDATA
	lda #$89	; tile
	sta a:OAMDATA
	lda #$00	; attribute
	sta a:OAMDATA
	inx
	cpx #VID_OAM_SPRITES+1
	bne oam_low_loop
	; High table (32 bytes): X bit 8 = 0, small size. With the extra
	; iteration, the last 4 bytes land in the OAM mirror area.
	lda #$00
	ldx #$0000
oam_high_loop:	; $BEA5
	sta a:OAMDATA
	inx
	cpx #VID_OAM_HI_BYTES
	bne oam_high_loop
	plp
	.i8
	ply
	plx
	pla
	rts

; -----------------------------------------------------------------------------
; draw_pointer_sprite ($BEB3) — During VBlank: 4 pointer sprites (tiles $1A..$1A+3) at ($35,$36)
; -----------------------------------------------------------------------------
draw_pointer_sprite:
	.i16
	; Only during VBlank (OAM is not accessible otherwise): else
	; the pointer keeps its position from the previous frame.
	pha
	phx
	phy
	php
	sep #$20
	rep #$10
	lda a:HVBJOY
	and #VID_HVBJOY_VBLANK
	bne ptrspr_write
	jmp ptrspr_done
ptrspr_write:	; $BEC5
	; 16x16 pointer = sprites 0-3 as 8x8: (x,y) tile t, (x+8,y) t+1,
	; (x,y+8) t+2, (x+8,y+8) t+3. Attribute $32 = priority 3, sprite
	; palette 1 (CGRAM 144-159), no flip.
	lda #$00
	sta a:OBSEL	; 8x8/16x16 sprites, tiles at VRAM $0000
	ldx #$0000
	stx a:OAMADDL	; OAM: sprite 0
	ldx #$0000
	lda z:pointer_x
	sta a:OAMDATA
	lda z:pointer_y
	sta a:OAMDATA
	lda z:pointer_tile
	sta a:OAMDATA
	lda #VID_POINTER_ATTR
	sta a:OAMDATA
	ldx #$0000
	lda z:pointer_x
	clc
	adc #$08
	sta a:OAMDATA
	lda z:pointer_y
	sta a:OAMDATA
	lda z:pointer_tile
	inc a
	sta a:OAMDATA
	lda #VID_POINTER_ATTR
	sta a:OAMDATA
	ldx #$0000
	lda z:pointer_x
	sta a:OAMDATA
	lda z:pointer_y
	clc
	adc #$08
	sta a:OAMDATA
	lda z:pointer_tile
	inc a
	inc a
	sta a:OAMDATA
	lda #VID_POINTER_ATTR
	sta a:OAMDATA
	ldx #$0000
	lda z:pointer_x
	clc
	adc #$08
	sta a:OAMDATA
	lda z:pointer_y
	clc
	adc #$08
	sta a:OAMDATA
	lda z:pointer_tile
	inc a
	inc a
	inc a
	sta a:OAMDATA
	lda #VID_POINTER_ATTR
	sta a:OAMDATA
ptrspr_done:	; $BF3E
	plp
	ply
	plx
	pla
	rts

; -----------------------------------------------------------------------------
; clear_wram_high ($BF43) — Clears $7E:8000-FFFF and $7F:8000-FFFF
; -----------------------------------------------------------------------------
clear_wram_high:
	pha
	phx
	php
	rep #$20
	rep #$10
	.a16
	; X goes from $8000 to $FFFE (exit when X wraps to 0): both upper
	; halves of banks $7E and $7F are cleared one word at a time.
	ldx #$8000
	lda #$0000
clrwram_loop:	; $BF50
	sta f:$7E0000,x	; f:$7E0000,x: upper WRAM bank $7E
	sta f:$7F0000,x	; upper WRAM bank $7F
	inx
	inx
	bne clrwram_loop
	plp
	.a8
	.i8
	plx
	pla
	rts

; -----------------------------------------------------------------------------
; clear_text_rect ($BF60) — Clears a rectangle (A=position, X=width, Y=height) with spaces
; -----------------------------------------------------------------------------
clear_text_rect:
	.a16
	.i16
	; A = position (row in low byte, column in high byte), X = width, Y = height.
	; tmp0/tmp1/tmp2 are saved then restored.
	sta z:tmp0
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
	rep #$20
	stx z:tmp1
	sty z:tmp2
	ldx z:tmp2
clrrect_row:	; $BF79
	; One row of spaces, then next row (+1 on the low byte = row).
	rep #$20
	ldy z:tmp1
	lda z:tmp0
	jsr set_text_pos
clrrect_col:	; $BF82
	sep #$20
	.a8
	lda #' '
	jsr put_char
	dey
	bne clrrect_col
	rep #$20
	.a16
	lda z:tmp0
	clc
	adc #$0001
	sta z:tmp0
	dex
	bne clrrect_row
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
	rts

; -----------------------------------------------------------------------------
; load_palette ($BFA9) — Palette from $01:8000
; -----------------------------------------------------------------------------
load_palette:
	.a8
	.i8
	; The menu palette (128 colours, $100 bytes) is written three times:
	; CGRAM 0-127 (BG), 128-255 (sprites), then the CGRAM address wraps and
	; the 3rd pass rewrites 0-127 identically (useless).
	pha
	phx
	php
	rep #$20
	.a16
	lda #.loword(menu_palette)
	sta z:ptr_c2
	lda #^menu_palette
	sta z:ptr_c2+2
	sep #$20
	.a8
	rep #$10
	.i16
	ldy #$0000
	lda #$00
	sta a:CGADD	; CGRAM 0
loadpal_pass1:	; $BFC4
	lda [ptr_c2],y
	sta a:CGDATA
	iny
	cpy #VID_MENU_PAL_BYTES
	bne loadpal_pass1
	ldy #$0000
loadpal_pass2:	; $BFD2
	lda [ptr_c2],y
	sta a:CGDATA
	iny
	cpy #VID_MENU_PAL_BYTES
	bne loadpal_pass2
	ldy #$0000
loadpal_pass3:	; $BFE0
	lda [ptr_c2],y
	sta a:CGDATA
	iny
	cpy #VID_MENU_PAL_BYTES
	bne loadpal_pass3
	plp
	.i8
	ply
	pla
	rts

; -----------------------------------------------------------------------------
; load_font_tiles ($BFEF) — 2bpp font ($01:8160) expanded to 4bpp + tiles $01:8430/8590/8610/8DF0 into VRAM
; -----------------------------------------------------------------------------
load_font_tiles:
	; Loads all menu tiles into VRAM, contiguously from $0000:
	;   font        1 bpp -> 4 bpp  tiles $00-$59  VRAM $0000
	;   pad_symbols 11 x 4 bpp      tiles $5A-$64  VRAM $05A0 (chars $A0-$AA)
	;   pointer      4 x 4 bpp      tiles $65-$68  VRAM $0650 (sprite)
	;   boxes       63 x 4 bpp      tiles $69-$A7  VRAM $0690 (chars $B0-$EE)
	;   BG3 pattern 24 x 2 bpp      BG3 tiles $150-$167, VRAM $0A80
	; First waits for the end of joypad auto-read.
	pha
	phx
	phy
	php
	sep #$20
	sep #$10
font_wait_autojoy:	; $BFF7
	lda a:HVBJOY
	and #VID_HVBJOY_AUTOJOY
	bne font_wait_autojoy
	; 1 bpp font expanded to 4 bpp: for each tile, 8 words (byte, $00)
	; = planes 0/1, then 8 words ($00, $00) = planes 2/3 (the same 8 bytes are
	; re-read via phy/ply, only the advance of Y matters). Set pixels
	; therefore have colour 1 of the sub-palette given by the attribute.
	rep #$20
	.a16
	rep #$10
	.i16
	lda #VRAM_CHR
	sta a:VMADDL	; VRAM $0000
	ldy #$0000
	lda #.loword(font)
	sta z:ptr_c2
	lda #^font
	sta z:ptr_c2+2
font_tile_loop:	; $C015
	ldx #$0008
	phy
font_plane01_loop:	; $C019
	sep #$20
	.a8
	lda [ptr_c2],y
	sta a:VMDATAL
	and #$00
	sta a:VMDATAH
	iny
	dex
	bne font_plane01_loop
	ply
	ldx #$0008
font_plane23_loop:	; $C02D
	lda [ptr_c2],y
	and #$00
	sta a:VMDATAL
	and #$00
	sta a:VMDATAH
	iny
	dex
	bne font_plane23_loop
	cpy #VID_FONT_BYTES
	bcc font_tile_loop
	; Joypad symbols, then pointer tiles (16-bit A: word-by-word copy).
	rep #$20
	.a16
	lda #.loword(pad_symbols)
	sta z:ptr_c2
	lda #^pad_symbols
	sta z:ptr_c2+2
	ldy #$0000
font_pad_symbols_loop:	; $C051
	lda [ptr_c2],y
	sta a:VMDATAL
	iny
	iny
	cpy #VID_PAD_SYMBOLS_BYTES
	bne font_pad_symbols_loop
	lda #.loword(pointer_sprite)
	sta z:ptr_c2
	lda #^pointer_sprite
	sta z:ptr_c2+2
	ldy #$0000
font_pointer_loop:	; $C06A
	lda [ptr_c2],y
	sta a:VMDATAL
	iny
	iny
	cpy #VID_POINTER_BYTES
	bne font_pointer_loop
	; Menu item boxes (7 styles of 9 tiles).
	sep #$20
	.a8
	lda #VID_VMAIN_INC_HI
	sta a:VMAIN	; already the current value (no effect)
	rep #$30
	.a16
	lda #.loword(menu_boxes)
	sta z:ptr_c2
	lda #^menu_boxes
	sta z:ptr_c2+2
	ldx #$0000
	ldy #$0000
font_menu_boxes_loop:	; $C08F
	lda [ptr_c2],y
	sta a:VMDATAL
	iny
	iny
	inx
	inx
	cpx #VID_MENU_BOXES_BYTES
	bcc font_menu_boxes_loop
	; BG3 background pattern (2 bpp): at VRAM address $0A80, i.e.
	; BG3 tiles $150-$167 (8 words per tile in 2 bpp).
	sep #$20
	.a8
	lda #VID_VMAIN_INC_HI
	sta a:VMAIN	; already the current value (no effect)
	rep #$30
	.a16
	lda #.loword(bg_ar_pattern)
	sta z:ptr_c2
	lda #^bg_ar_pattern
	sta z:ptr_c2+2
	ldx #$0000
	ldy #$0000
font_bg_pattern_loop:	; $C0B6
	lda [ptr_c2],y
	sta a:VMDATAL
	iny
	iny
	inx
	inx
	cpx #VID_BG_PATTERN_BYTES
	bcc font_bg_pattern_loop
	plp
	.a8
	.i8
	ply
	plx
	pla
	rts

; -----------------------------------------------------------------------------
; fade_in ($C0C9) — Fade: brightness 0 -> 15 (3 frames per step)
; -----------------------------------------------------------------------------
fade_in:
	; INIDISP brightness from 0 to 15, three frames per step (~0.8 s).
	php
	rep #$20
	.a16
	.i16
	pha
	sep #$20
	.a8
	lda #$00
	sta z:tmp0
fadein_step:	; $C0D3
	lda z:tmp0
	sta a:INIDISP
	jsr wait_vblank
	jsr wait_vblank
	jsr wait_vblank
	lda z:tmp0
	inc a
	sta z:tmp0
	cmp #VID_BRIGHT_MAX+1
	bne fadein_step
	rep #$20
	.a16
	pla
	plp
	.a8
	rts

; -----------------------------------------------------------------------------
; fade_out ($C0EF) — Fade: brightness 15 -> 0
; -----------------------------------------------------------------------------
fade_out:
	; Brightness from 15 to 0 (exit when the counter becomes $FF).
	php
	rep #$20
	.a16
	pha
	sep #$20
	.a8
	lda #VID_BRIGHT_MAX
	sta z:tmp0
fadeout_step:	; $C0F9
	lda z:tmp0
	sta a:INIDISP
	jsr wait_vblank
	jsr wait_vblank
	jsr wait_vblank
	lda z:tmp0
	dec a
	sta z:tmp0
	cmp #$FF
	bne fadeout_step
	rep #$20
	.a16
	pla
	plp
	.a8
	rts

; -----------------------------------------------------------------------------
; upload_bg3_buffer ($C115) — DMA ch2: buffer $7E:6200/6600 -> VRAM $2C00 (BG3 background)
; -----------------------------------------------------------------------------
upload_bg3_buffer:
	.a16
	.i8
	; Like upload_text_buffers, but the BG1 buffer (bg1_attrs then bg1_tiles)
	; is sent to the BG3 map ($2C00).
	pha
	phx
	phy
	php
	sep #$20
	.a8
	rep #$10
	.i16
	lda #VID_VMAIN_INC_HI
	sta a:VMAIN
	lda #$00
	sta a:DMAP2
	ldy #VRAM_BG3_MAP
	sty a:VMADDL
	lda #<VMDATAH
	sta a:BBAD2
	ldy #.loword(bg1_attrs)
	sty a:A1TL2
	lda #^bg1_attrs
	sta a:A1B2
	ldy #VID_MAP_BYTES
	sty a:DASL2
	lda #VID_DMA_CH2
	sta a:MDMAEN
	lda #VID_VMAIN_INC_LO
	sta a:VMAIN
	lda #$00
	sta a:DMAP2
	ldy #VRAM_BG3_MAP
	sty a:VMADDL
	lda #<VMDATAL
	sta a:BBAD2
	ldy #.loword(bg1_tiles)
	sty a:A1TL2
	lda #^bg1_tiles
	sta a:A1B2
	ldy #VID_MAP_BYTES
	sty a:DASL2
	lda #VID_DMA_CH2
	sta a:MDMAEN
	lda #VID_BRIGHT_MAX
	sta a:INIDISP
	plp
	.a16
	.i8
	ply
	plx
	pla
	rts
