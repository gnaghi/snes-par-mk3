; gfx.s — graphics (bank 1)
; Part of the ca65 source of the Datel Pro Action Replay MK3 BIOS (v1.0U/v1.0G).
; Originally generated from the ROM dumps by tools/emit.py; now maintained by hand.

.include "common.inc"

.export ar_logo, ar_logo_palette, bg_ar_pattern, datel_logo, datel_palette, font
.export hdma_cgadd, hdma_cgdata, menu_boxes, menu_palette, pad_symbols, pointer_sprite

.segment "BANK1"


; ---- menu_palette: $018000, 256 bytes, format pal
; Menu palette: load_palette ($00:BFA9) writes it 3 times in a row via $2122 (CGRAM 0-127,
; 128-255 = sprite palettes, then 0-127 again). Sub-palettes: 0 = BG3 background (2 bpp),
; 1-5 = text colors (color 1), 2 = normal boxes, 7 = hovered box; sprite palette 1 (CGRAM
; 144) = pointer.
menu_palette:
	.incbin "menu_palette.pal"

; ---- datel_palette: $018100, 64 bytes, format pal
; Datel screen palette (show_datel_logo $00:B3F7, CGRAM 0-31): 0-15 logo, 16-31 text "DATEL
; ELECTRONICS (C) 1995" (color 17 only).
datel_palette:
	.incbin "datel_palette.pal"

; ---- ar_logo_palette: $018140, 32 bytes, format pal
; Action Replay logo palette (show_ar_logo $00:B56D, CGRAM 0-15).
ar_logo_palette:
	.incbin "ar_logo_palette.pal"

; ---- font: $018160, 720 bytes, format chr1
; 8x8 1 bpp font, 90 tiles ($00-$59: A-Z, symbols, a-z, digits...), expanded to 4 bpp at
; VRAM $0000 (load_font_tiles and show_datel_logo). ASCII -> tile mapping: char_to_tile
; table ($00:BD32). Color = index 1 of the text_color palette.
font:
	.incbin "font.chr"

; ---- pad_symbols: $018430, 352 bytes, format chr4
; 11 4 bpp tiles (BG tiles $5A-$64 = characters $A0-$AA): arrows, joypad symbols; only use
; indices 0-2. Copied word by word to VRAM $05A0 by load_font_tiles. Actual sub-palette =
; caller's text_color (1 assumed).
pad_symbols:
	.incbin "pad_symbols.chr"

; ---- pointer_sprite: $018590, 128 bytes, format chr4
; 16x16 pointer (arrow) as 4 8x8 sprites, tiles $65-$68 (pointer_tile=$65, order TL, TR, BL,
; BR), attribute $32 = sprite palette 1 priority 3 -> CGRAM 144-159 (= menu_palette 16-31).
; VRAM $0650.
pointer_sprite:
	.incbin "pointer_sprite.chr"

; ---- menu_boxes: $018610, 2016 bytes, format chr4
; Menu item boxes: 7 styles ("BOX TYPE 01-07") x 9 4 bpp tiles (TL, T, TR, L, center, R, BL,
; B, BR), tiles $69-$A7 = characters $B0-$EE; box_tile_base = $B0 + 9*box_type, drawn by
; menu_draw_box ($00:9E29) on BG2 with sub-palette 2 (normal) or 7 (hovered). VRAM $0690.
menu_boxes:
	.incbin "menu_boxes.chr"

; ---- bg_ar_pattern: $018DF0, 384 bytes, format chr2
; Small "ACTION REPLAY" logo 64x24 (8x3 tiles) in 2 bpp for BG3: BG3 tiles $150-$167 (VRAM
; $0A80, loaded at the end of load_font_tiles), tiled repeatedly by draw_menu_background
; ($00:B679), BG3 sub-palette 0 (CGRAM 0-3, blues).
bg_ar_pattern:
	.incbin "bg_ar_pattern.chr"

; ---- hdma_cgadd: $018F70, 243 bytes, format raw
; Channel 6 HDMA table (dead code dead_hdma_gradient $00:A99C): mode 0 -> $2121 (CGADD).
; Entries [count][data]: $F8 + 120 bytes $00, $F8 + 120 bytes $00 (repeat mode, 240 lines:
; CGADD = 0 on every line), then $00 = end.
hdma_cgadd:
	.incbin "hdma_cgadd.bin"

; ---- hdma_cgdata: $019063, 88 bytes, format raw
; Channel 7 HDMA table (dead code): mode 2 (2 bytes to $2122 CGDATA) -> color 0 (backdrop).
; 29 entries "$08, BGR555 LE color" (8 lines each): blue $0400,$0800...$2400, $2C00 x11,
; then $2400...$0400 (blue gradient), $00 = end.
hdma_cgdata:
	.incbin "hdma_cgdata.bin"

; ---- fill: $0190BB, 2 bytes, format fill
; 2 unreferenced $00 bytes (padding before the Datel logo).
	.res 2, $00

; ---- datel_logo: $0190BD, 5952 bytes, format chr4
; "DATEL ELECTRONICS LIMITED" logo, 4 bpp, 186 tiles copied to VRAM $05A0 (after the font)
; by show_datel_logo. No tilemap in ROM: the BG1 map is generated (30x6 consecutive tiles
; $5A-$10D, attribute 0, row 3 column 1); only the first 180 tiles are displayed, the last 6
; are unused leftovers.
datel_logo:
	.incbin "datel_logo.chr"

; ---- ar_logo: $01A7FD, 11520 bytes, format chr4
; "ACTION REPLAY" logo 240x96 4 bpp, 360 tiles at VRAM $0000 (show_ar_logo). Generated BG1
; map: 30x12 consecutive tiles 0-359, attribute 0, row 7 column 1.
ar_logo:
	.incbin "ar_logo.chr"

; ---- ar_logo_iii: $01D4FD, 7712 bytes, format chr4
; Continuation of the logo image: the Roman numeral "III" (tiles 360-600). Copied by the
; same show_ar_logo loop ($4B20 bytes in total) to VRAM $1680-$258F, but never displayed
; (map limited to 12 rows) and partly overwritten by the BG1/BG2 maps ($2000+). Effectively
; dead data.
ar_logo_iii:
	.incbin "ar_logo_iii.chr"

; ---- fill: $01F31D, 3299 bytes, format fill
; $FF padding up to the end of the bank.
	.res 3299, $FF
