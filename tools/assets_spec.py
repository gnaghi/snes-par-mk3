"""Specification of the resources in bank 1 of the PAR MK3 BIOS ($01:8000-$01:FFFF).

Bank 1 = file offset 0x8000-0xFFFF (LoROM), identical in v1.0U and v1.0G.
No compressed data: everything is uploaded as-is by CPU loops
(lda [ptr_c2],y / sta $2118 or $2122) -- no general-purpose DMA reads bank 1.
Only the dead code dead_hdma_gradient ($00:A99C) points into it via HDMA (channels 6/7).

PPU context (boot.s, ppu_setup_bgs): mode 1, BG12NBA = BG34NBA = 0 (BG1/BG2/BG3
tiles at VRAM $0000), OBSEL = 0 (8x8/16x16 sprites, tiles at VRAM $0000),
BG1 map $2000, BG2 $2800, BG3 $2C00 (32x32). VRAM addresses are word addresses.

Formats
-------
'pal'  : BGR555 CGRAM colors, 2 bytes little-endian per color
         (bits 0-4 red, 5-9 green, 10-14 blue, bit 15 = 0).
'chr1' : 1 bpp tiles, 8 bytes per tile (one row per byte, bit 7 = leftmost
         pixel). Not a native SNES format: load_font_tiles ($00:BFEF) and
         show_datel_logo ($00:B3F7) expand it to 4 bpp on the fly, with
         VMAIN = $80: for each tile, 8 words (byte, $00) then 8 words
         ($00, $00) -> plane 0 = data, planes 1-3 = 0, hence color index 1
         for set pixels (the color comes from the attribute's palette).
'chr2' / 'chr4' : standard SNES planar tiles (16 / 32 bytes per tile).
'raw'  : other; here HDMA tables (format described in the comment).
'fill' : padding (params['value']).

Additional parameters (documentation / previews):
  'palette'  : name of the associated palette entry, 'pal_offset': index of the
               first color of the sub-palette used;
  'cols'     : number of tiles per row to rebuild the image;
  'vram'     : destination VRAM (word) address; 'cgram': CGRAM index.
"""

ASSETS = [
    # (start_address, length, file_name_without_extension, format, params_dict, comment)
    (0x018000, 0x100, 'menu_palette', 'pal',
     {'colors': 128, 'cgram': 0},
     "Menu palette: load_palette ($00:BFA9) writes it 3 times in a row via $2122 "
     "(CGRAM 0-127, 128-255 = sprite palettes, then 0-127 again). Sub-palettes: "
     "0 = BG3 background (2 bpp), 1-5 = text colors (color 1), 2 = normal boxes, "
     "7 = hovered box; sprite palette 1 (CGRAM 144) = pointer."),
    (0x018100, 0x40, 'datel_palette', 'pal',
     {'colors': 32, 'cgram': 0},
     "Datel screen palette (show_datel_logo $00:B3F7, CGRAM 0-31): 0-15 logo, "
     "16-31 text \"DATEL ELECTRONICS (C) 1995\" (color 17 only)."),
    (0x018140, 0x20, 'ar_logo_palette', 'pal',
     {'colors': 16, 'cgram': 0},
     "Action Replay logo palette (show_ar_logo $00:B56D, CGRAM 0-15)."),
    (0x018160, 0x2D0, 'font', 'chr1',
     {'tiles': 90, 'cols': 16, 'vram': 0x0000, 'palette': 'menu_palette', 'pal_offset': 16},
     "8x8 1 bpp font, 90 tiles ($00-$59: A-Z, symbols, a-z, digits...), expanded to "
     "4 bpp at VRAM $0000 (load_font_tiles and show_datel_logo). ASCII -> tile mapping: "
     "char_to_tile table ($00:BD32). Color = index 1 of the text_color palette."),
    (0x018430, 0x160, 'pad_symbols', 'chr4',
     {'tiles': 11, 'cols': 11, 'vram': 0x05A0, 'palette': 'menu_palette', 'pal_offset': 16},
     "11 4 bpp tiles (BG tiles $5A-$64 = characters $A0-$AA): arrows, joypad "
     "symbols; only use indices 0-2. Copied word by word to VRAM $05A0 by "
     "load_font_tiles. Actual sub-palette = caller's text_color (1 assumed)."),
    (0x018590, 0x80, 'pointer_sprite', 'chr4',
     {'tiles': 4, 'cols': 2, 'vram': 0x0650, 'palette': 'menu_palette', 'pal_offset': 16},
     "16x16 pointer (arrow) as 4 8x8 sprites, tiles $65-$68 (pointer_tile=$65, order "
     "TL, TR, BL, BR), attribute $32 = sprite palette 1 priority 3 -> CGRAM 144-159 "
     "(= menu_palette 16-31). VRAM $0650."),
    (0x018610, 0x7E0, 'menu_boxes', 'chr4',
     {'tiles': 63, 'cols': 9, 'vram': 0x0690, 'palette': 'menu_palette', 'pal_offset': 32},
     "Menu item boxes: 7 styles (\"BOX TYPE 01-07\") x 9 4 bpp tiles "
     "(TL, T, TR, L, center, R, BL, B, BR), tiles $69-$A7 = characters $B0-$EE; "
     "box_tile_base = $B0 + 9*box_type, drawn by menu_draw_box ($00:9E29) on BG2 "
     "with sub-palette 2 (normal) or 7 (hovered). VRAM $0690."),
    (0x018DF0, 0x180, 'bg_ar_pattern', 'chr2',
     {'tiles': 24, 'cols': 8, 'vram': 0x0A80, 'palette': 'menu_palette', 'pal_offset': 0},
     "Small \"ACTION REPLAY\" logo 64x24 (8x3 tiles) in 2 bpp for BG3: BG3 tiles "
     "$150-$167 (VRAM $0A80, loaded at the end of load_font_tiles), tiled repeatedly by "
     "draw_menu_background ($00:B679), BG3 sub-palette 0 (CGRAM 0-3, blues)."),
    (0x018F70, 0xF3, 'hdma_cgadd', 'raw',
     {'hdma_mode': 0, 'bbad': 0x21},
     "Channel 6 HDMA table (dead code dead_hdma_gradient $00:A99C): mode 0 -> $2121 "
     "(CGADD). Entries [count][data]: $F8 + 120 bytes $00, $F8 + 120 bytes $00 "
     "(repeat mode, 240 lines: CGADD = 0 on every line), then $00 = end."),
    (0x019063, 0x58, 'hdma_cgdata', 'raw',
     {'hdma_mode': 2, 'bbad': 0x22},
     "Channel 7 HDMA table (dead code): mode 2 (2 bytes to $2122 CGDATA) -> "
     "color 0 (backdrop). 29 entries \"$08, BGR555 LE color\" (8 lines each): "
     "blue $0400,$0800...$2400, $2C00 x11, then $2400...$0400 (blue gradient), $00 = end."),
    (0x0190BB, 0x2, 'fill', 'fill', {'value': 0x00},
     "2 unreferenced $00 bytes (padding before the Datel logo)."),
    (0x0190BD, 0x1740, 'datel_logo', 'chr4',
     {'tiles': 186, 'cols': 30, 'vram': 0x05A0, 'palette': 'datel_palette', 'pal_offset': 0},
     "\"DATEL ELECTRONICS LIMITED\" logo, 4 bpp, 186 tiles copied to VRAM $05A0 (after "
     "the font) by show_datel_logo. No tilemap in ROM: the BG1 map is generated "
     "(30x6 consecutive tiles $5A-$10D, attribute 0, row 3 column 1); only the "
     "first 180 tiles are displayed, the last 6 are unused leftovers."),
    (0x01A7FD, 0x2D00, 'ar_logo', 'chr4',
     {'tiles': 360, 'cols': 30, 'vram': 0x0000, 'palette': 'ar_logo_palette', 'pal_offset': 0},
     "\"ACTION REPLAY\" logo 240x96 4 bpp, 360 tiles at VRAM $0000 (show_ar_logo). "
     "Generated BG1 map: 30x12 consecutive tiles 0-359, attribute 0, row 7 column 1."),
    (0x01D4FD, 0x1E20, 'ar_logo_iii', 'chr4',
     {'tiles': 241, 'cols': 30, 'vram': 0x1680, 'palette': 'ar_logo_palette', 'pal_offset': 0},
     "Continuation of the logo image: the Roman numeral \"III\" (tiles 360-600). Copied by the "
     "same show_ar_logo loop ($4B20 bytes in total) to VRAM $1680-$258F, but "
     "never displayed (map limited to 12 rows) and partly overwritten by the BG1/BG2 maps "
     "($2000+). Effectively dead data."),
    (0x01F31D, 0xCE3, 'fill', 'fill', {'value': 0xFF},
     "$FF padding up to the end of the bank."),
]


def _check():
    pos = 0x018000
    for start, length, *_ in ASSETS:
        assert start == pos, hex(start)
        pos += length
    assert pos == 0x020000, hex(pos)


if __name__ == '__main__':
    _check()
    print('OK: %d entries, $01:8000-$01:FFFF covered' % len(ASSETS))
