"""Annotations for module src/bios/video.s (logos, font, text, PPU, palettes,
fades, mosaic, joypads, mouse, sprites).

Useful reminders for the whole module:
- Map buffers in WRAM (32x32 entries, one byte per entry and per half):
    bg1_tiles $7E:6200 (tile number, low byte)  bg1_attrs $7E:6600 (high byte)
    bg2_tiles $7E:6A00                           bg2_attrs $7E:6E00
  The attribute byte is the high byte of the SNES map entry:
  vhopppcc (bits 0-1 = bits 8-9 of the tile number, ppp = palette, o = priority).
  Maps are sent by DMA in two passes (high bytes via $2119 with
  VMAIN = $80, low bytes via $2118 with VMAIN = $00).
- VRAM (word addresses): BG/sprite tiles from $0000, maps BG1 $2000,
  BG2 $2800, BG3 $2C00 (see ppu_setup_bgs).
"""

LABELS = {
    # show_datel_logo
    0x00B423: 'datel_pal_loop',
    0x00B432: 'datel_wait_autojoy',
    0x00B450: 'datel_font_tile_loop',
    0x00B454: 'datel_font_plane01_loop',
    0x00B468: 'datel_font_plane23_loop',
    0x00B496: 'datel_logo_copy_loop',
    0x00B4E1: 'datel_map_row_loop',
    0x00B4F1: 'datel_map_col_loop',
    0x00B55C: 'datel_hold_loop',
    # show_ar_logo
    0x00B590: 'arlogo_pal_loop',
    0x00B5BA: 'arlogo_copy_loop',
    0x00B60C: 'arlogo_map_row_loop',
    0x00B61C: 'arlogo_map_col_loop',
    0x00B669: 'arlogo_hold_loop',
    # draw_menu_background / draw_bg_block
    0x00B68F: 'menubg_col0_loop',
    0x00B6AD: 'menubg_col8_loop',
    0x00B6CB: 'menubg_col16_loop',
    0x00B6E9: 'menubg_col24_loop',
    0x00B739: 'bgblock_row_loop',
    0x00B749: 'bgblock_col_loop',
    # mh_trainer_controls
    0x00B7A6: 'trainer_help_start_first',
    0x00B7BC: 'trainer_help_show',
    # dead_hex_dump
    0x00B840: 'hexdump_byte_loop',
    0x00B851: 'hexdump_hang',
    # move_pointer
    0x00B939: 'movptr_wait_autojoy',
    0x00B950: 'movptr_right_1px',
    0x00B952: 'movptr_test_left',
    0x00B95E: 'movptr_left_1px',
    0x00B960: 'movptr_test_down',
    0x00B96C: 'movptr_down_1px',
    0x00B96E: 'movptr_test_up',
    0x00B97A: 'movptr_up_1px',
    0x00B97C: 'movptr_mouse_x',
    0x00B9A5: 'movptr_mouse_right',
    0x00B9AF: 'movptr_mouse_y',
    0x00B9D2: 'movptr_mouse_down',
    0x00B9D8: 'movptr_done',
    # clear_bg1_buffer / clear_bg2_buffer
    0x00B9ED: 'clrbg1_loop',
    0x00BA04: 'clrbg1_done',
    0x00BA19: 'clrbg2_loop',
    0x00BA30: 'clrbg2_done',
    # read_joypads / read_mice / read_mouse_port / mouse_set_speed
    0x00BA67: 'joy_wait_autoread',
    0x00BA8D: 'joy_done',
    0x00BA9A: 'mice_wait_autoread',
    0x00BAB7: 'mice_port1',
    0x00BAC7: 'mice_done',
    0x00BAE1: 'mouse_port_present',
    0x00BAEC: 'mouse_port_read',
    0x00BAEE: 'mouse_port_bit_loop',
    0x00BB0C: 'mouse_port_btn_changed',
    0x00BB20: 'mspeed_try',
    0x00BB3C: 'mspeed_skip_bits',
    0x00BB5C: 'mspeed_failed',
    0x00BB60: 'mspeed_done',
    # mosaic, VBlank
    0x00BB7B: 'mosout_step',
    0x00BB98: 'mosout_done',
    0x00BBA6: 'mosin_step',
    0x00BBC0: 'mosin_done',
    0x00BBE3: 'vbl_wait_end',
    0x00BBE8: 'vbl_wait_start',
    # print_string / print_text_at
    0x00BC11: 'prstr_loop',
    0x00BC1D: 'prstr_done',
    0x00BC33: 'prtxt_loop',
    0x00BC4D: 'prtxt_newline',
    0x00BC5F: 'prtxt_char',
    0x00BC65: 'prtxt_done',
    # put_char
    0x00BC79: 'putc_test_cr',
    0x00BC91: 'putc_test_lf',
    0x00BCA1: 'putc_lf_setpos',
    0x00BCB1: 'putc_test_up',
    0x00BCC1: 'putc_up_setpos',
    0x00BCD1: 'putc_glyph',
    0x00BCE3: 'putc_wram_table',
    0x00BCEA: 'putc_store',
    0x00BCFB: 'putc_bg2',
    0x00BD00: 'putc_addr',
    0x00BD12: 'putc_bank_bg2',
    0x00BD14: 'putc_bank_set',
    0x00BD2D: 'putc_col_ok',
    0x00BD2F: 'putc_done',
    # hex, OAM
    0x00BE69: 'hexnib_put',
    0x00BE86: 'oam_low_loop',
    0x00BEA5: 'oam_high_loop',
    0x00BEC5: 'ptrspr_write',
    0x00BF3E: 'ptrspr_done',
    # clear_wram_high / clear_text_rect
    0x00BF50: 'clrwram_loop',
    0x00BF79: 'clrrect_row',
    0x00BF82: 'clrrect_col',
    # load_palette / load_font_tiles
    0x00BFC4: 'loadpal_pass1',
    0x00BFD2: 'loadpal_pass2',
    0x00BFE0: 'loadpal_pass3',
    0x00BFF7: 'font_wait_autojoy',
    0x00C015: 'font_tile_loop',
    0x00C019: 'font_plane01_loop',
    0x00C02D: 'font_plane23_loop',
    0x00C051: 'font_pad_symbols_loop',
    0x00C06A: 'font_pointer_loop',
    0x00C08F: 'font_menu_boxes_loop',
    0x00C0B6: 'font_bg_pattern_loop',
    # fades
    0x00C0D3: 'fadein_step',
    0x00C0F9: 'fadeout_step',
}

COMMENTS = {
    # ------------------------------------------------------------ show_datel_logo
    0x00B3F7: "Screen forced black (forced blank) and no layer displayed during setup.\n"
              "Buffers will be filled with tile $59 (font space) and text\n"
              "written with palette 0.",
    0x00B40B: "Datel screen palette: 32 colours (64 bytes) into CGRAM 0-31.\n"
              "Sub-palette 0 = logo, sub-palette 1 = text.",
    0x00B42E: "? Waits for the end of joypad auto-read (copied from\n"
              "load_font_tiles; no real use here, the screen is off).",
    0x00B439: "1 bpp font -> VRAM $0000 as 4 bpp (same loop as load_font_tiles).\n"
              "For each 8-byte tile:\n"
              "  - 8 words (byte, $00) = planes 0 and 1 of rows 0-7;\n"
              "  - the same 8 bytes are re-read (phy/ply) to advance, but\n"
              "    8 words ($00, $00) are written = planes 2 and 3.\n"
              "Set pixels therefore take colour index 1 of the palette.\n"
              "90 tiles ($2D0 bytes) -> tiles $00-$59.",
    0x00B47D: "Datel logo (186 4 bpp tiles, $1740 bytes) copied word by word right after\n"
              "the font: VRAM $05A0, tiles $5A-$113.",
    0x00B4A4: "Builds the logo map in the BG1 buffer (no map in ROM):\n"
              "6 rows of 30 consecutive tiles starting at $5A, placed from\n"
              "row 3, column 1. ptr_c2 walks bg1_tiles and ptr_ba bg1_attrs; the\n"
              "16-bit counter tmp1 gives the tile number: its low byte goes to\n"
              "bg1_tiles, its high byte (bit 8 of the tile number) to bg1_attrs.",
    0x00B4E1: "One row: the row start is saved (ptr_c6 / freeze_src_ptr,\n"
              "reused as temporaries) to then move to the next row (+32).",
    0x00B525: "Screen on (brightness 0) with BG1 only; text in palette 1 on BG1.",
    0x00B54F: "Buffers sent to VRAM during VBlank, fade in, 60 frames\n"
              "displayed, fade out, then no layer displayed any more.",
    # ------------------------------------------------------------ show_ar_logo
    0x00B56D: "Screen forced black; buffers filled with tile 0 (empty in the logo,\n"
              "which overwrites the font at VRAM $0000).",
    0x00B578: "Logo palette: 16 colours (32 bytes) into CGRAM 0-15.",
    0x00B59B: "Logo image at VRAM $0000: $4B20 bytes = \"ACTION REPLAY\" logo (360\n"
              "tiles) followed by \"III\" (241 tiles, never displayed). The copy overflows\n"
              "up to VRAM $258F, onto the BG1 map ($2000), rewritten later by\n"
              "upload_text_buffers. The font must be reloaded (load_font_tiles).",
    0x00B5C8: "? Turns the screen back on at full brightness while the maps are built\n"
              "(no layer displayed: TM = 0 since show_datel_logo).",
    0x00B5D5: "Logo map in the BG1 buffer: 12 rows of 30 consecutive tiles\n"
              "from tile 0, placed at row 7, column 1 (same algorithm as\n"
              "show_datel_logo).",
    0x00B650: "BG1 only displayed, buffers sent, fade in, 60 frames,\n"
              "fade out, then buffers cleared for what follows.",
    # ------------------------------------------------------------ draw_menu_background
    0x00B679: "Menu background on BG3: the small 8x3-tile logo (BG3 tiles $150-$167,\n"
              "2 bpp) is tiled. 4 columns of blocks (columns 0, 8, 16,\n"
              "24) x 8 rows (rows 0, 4, ... 28); each row leaves an empty line\n"
              "(tile $59). highlight_pos is used here as the block offset in the buffer\n"
              "(row*32 + column). The BG1 buffer is used as work buffer, then sent\n"
              "to the BG3 map by upload_bg3_buffer.",
    0x00B6A3: "Block column no. 2 (column 8).",
    0x00B6C1: "Block column no. 3 (column 16).",
    0x00B6DF: "Block column no. 4 (column 24).",
    0x00B6FD: "Buffer sent to the BG3 map during VBlank.",
    0x00B704: "ptr_c2 / ptr_ba = bg1_tiles / bg1_attrs + highlight_pos (block corner).",
    0x00B72A: "3 rows of 8 consecutive tiles from $150; the counter's high byte\n"
              "($01 = bit 8 of the tile number) goes into the attributes, palette 0.",
    # ------------------------------------------------------------ mh_trainer_controls
    0x00B77E: "Trainer help: the text depends on the chosen Start/Select order\n"
              "(trainer_key_start), written in colour 5 at row 8, column 1.",
    0x00B7BC: "Displays, then runs the small embedded menu below (a single button\n"
              "that returns to the options menu).",
    # ------------------------------------------------------------ dead_hex_dump
    0x00B7FD: "? The string pointer targets $B855 = upload_text_buffers code:\n"
              "leftover from a development version where a title was located there.",
    0x00B80A: "Address $00:0000, displayed at row 4 column 2, followed by 8 bytes.",
    # ------------------------------------------------------------ upload_text_buffers
    0x00B855: "Four DMAs (channel 2, mode 0: 1 byte to a single register), $400 bytes\n"
              "each (the caller has placed itself at the start of VBlank):\n"
              "  1. bg1_attrs -> high bytes of the BG1 map ($2119, VMAIN = $80);\n"
              "  2. bg1_tiles -> low bytes of the BG1 map ($2118, VMAIN = $00);\n"
              "  3. and 4. same for BG2 (bg2_attrs, bg2_tiles -> VRAM $2800).\n"
              "VMAIN selects after which byte the VRAM address advances: thus each\n"
              "pass touches only one half of the map words.",
    0x00B909: "Turns the screen back on at full brightness.",
    # ------------------------------------------------------------ set_text_pos
    0x00B913: "Low byte of A = row, high byte = column (stored together in\n"
              "text_row/text_col); text_offset = row*32 + column.",
    # ------------------------------------------------------------ move_pointer
    0x00B933: "Waits for the end of joypad auto-read (joy_hi up to date).",
    0x00B940: "D-pad (joy_hi = $4219: Up=8, Down=4, Left=2,\n"
              "Right=1): 2 pixels per frame, only 1 on a keyboard item\n"
              "(keyboard_mode) to aim at keys more precisely.",
    0x00B97C: "Mouse: the motion of both ports (mouse_dx port 1 in low byte,\n"
              "port 2 in high byte) is added. Sign + magnitude format:\n"
              "bit 7 = direction (1 = left/up), bits 0-6 = magnitude.\n"
              "X: the motion is rejected if it leaves $08-$F9.",
    0x00B9AF: "Y: same computation, without any bound.",
    # ------------------------------------------------------------ clear_bg*_buffer
    0x00B9DD: "A single loop of $800 bytes: the first $400 (tiles) receive\n"
              "clear_tile, then A becomes 0 for the $400 attribute bytes\n"
              "(palette 0, tile < $100).",
    0x00BA09: "Same algorithm as clear_bg1_buffer, on bg2_tiles/bg2_attrs.",
    # ------------------------------------------------------------ ppu_setup_bgs
    0x00BA35: "TM = BG1+BG2+BG3+sprites. 32x32 maps: BG1 $2000, BG2 $2800,\n"
              "BG3 $2C00 (BGnSC = address >> 8, size 0). Mode 1 (BG1/BG2 4 bpp,\n"
              "BG3 2 bpp).",
    # ------------------------------------------------------------ read_joypads
    0x00BA61: "Auto-read ($4200 bit 0 enabled by boot): wait until it is\n"
              "finished, then read joypad 1. Joypad 2 is ORed in if\n"
              "it is plugged in ($4218/$421A = $FF: nothing plugged in, or mouse?).",
    # ------------------------------------------------------------ read_mice
    0x00BA92: "Port 2 first (X = 1), then port 1 (X = 0). The low byte of the\n"
              "auto-read ($421A / $4218) contains, for a mouse:\n"
              "  bit 7 = right button, bit 6 = left button, bits 5-4 = sensitivity,\n"
              "  bits 3-0 = signature %0001.\n"
              "A newly appeared mouse goes through mouse_set_speed.\n"
              "If port 2 has a new mouse, port 1 is not read this frame.",
    # ------------------------------------------------------------ read_mouse_port
    0x00BACC: "A = low byte of the port's auto-read (status), kept to\n"
              "extract the buttons from it.",
    0x00BAD4: "No mouse signature: the whole port state is forgotten.",
    0x00BAE1: "First frame the mouse is seen: mark it present and\n"
              "new, without reading motion.",
    0x00BAEC: "Auto-read already consumed the first 16 bits; bits 17-32 are\n"
              "read serially on $4016/$4017 (bit 0). Chained rotates\n"
              "shift the bits through mouse_dx then mouse_dy: after 16 bits,\n"
              "mouse_dy = 1st byte (vertical motion) and mouse_dx = 2nd byte\n"
              "(horizontal), each as sign + magnitude.",
    0x00BAF9: "Buttons: bit 7 then bit 6 of the status byte -> mouse_buttons =\n"
              "%000000RL (R = right, L = left).",
    0x00BB03: "mouse_btn_edge = new button state if it changed since the previous\n"
              "frame, 0 otherwise.",
    # ------------------------------------------------------------ mouse_set_speed
    0x00BB13: "? Mouse sensitivity setting. Nintendo protocol: a\n"
              "clock pulse (read of $4016/$4017) while latch is\n"
              "1 moves the mouse to the next sensitivity (0 -> 1 -> 2 -> 0).\n"
              "The report is then re-read (latch 1 then 0, 10 bits skipped, then\n"
              "bits 11-12 = sensitivity) and this is repeated until the target value\n"
              "is reached, at most 16 times. Failure -> mouse_speed = $80.\n"
              "Bugs: the flag is read at $05,x (instead of mouse_present?) and\n"
              "target/result at absolute $0008,x/$000A,x (WRAM) instead of DP.",
    0x00BB2D: "New latch to re-read the full report; A = 0 also serves to\n"
              "clear the read sensitivity byte.",
    # ------------------------------------------------------------ mosaic_*
    0x00BB71: "MOSAIC = size<<4 | BG1+BG2; size goes down from 15 to 0, two frames\n"
              "per step (the image \"reforms\").",
    0x00BB9C: "Size goes up from 0 to 15, one frame per step (the image \"dissolves\").",
    # ------------------------------------------------------------ dead_bcd_to_bin
    0x00BBC4: "Tens*10 = (tens<<4)>>1 + (tens<<4)>>3 = tens*8 + tens*2.",
    # ------------------------------------------------------------ wait_vblank
    0x00BBE3: "If already in VBlank, wait for its end to be sure to have\n"
              "a full VBlank ahead.",
    # ------------------------------------------------------------ print_string
    0x00BC1D: "? ldy has no effect (Y is immediately restored by ply): leftover code.",
    # ------------------------------------------------------------ print_text_at
    0x00BC33: "Control codes: $0A = next line (at the start column), $0D =\n"
              "back to the start position; other characters go to put_char.",
    # ------------------------------------------------------------ put_char
    0x00BC6A: "Codes 0-8: change the text colour (sub-palette).",
    0x00BC79: "$0D: back to column 0 on the same row.",
    0x00BC91: "$0A: next row (same column), wrapping to row 0 after 31.",
    0x00BCB1: "$0B: previous row (same column), wrapping to row 31.",
    0x00BCD1: "Printable character: ASCII -> tile number via char_to_tile (ROM), or\n"
              "via a WRAM copy if font_select = $35 (never the case in practice).",
    0x00BCEA: "screen_ptr = buffer of the selected layer (text_layer: 0 = BG1, else\n"
              "BG2) + text_offset; the cursor advances one cell.",
    0x00BD07: "? Both branches load the same bank $7E (leftover from a version where\n"
              "the buffers were in different banks?).",
    0x00BD16: "Tile into the buffer, attribute ($400 bytes further) = text_color<<2\n"
              "(palette ppp bits).",
    0x00BD22: "? Next column; line wrap after column 32 (33 cells,\n"
              "one too many), without recomputing text_offset which keeps going linearly.",
    # ------------------------------------------------------------ print_hex_nibble
    0x00BE5E: "'0'-'9', then +7 (adc #6 with the carry set by cmp) for 'A'-'F'.",
    # ------------------------------------------------------------ init_oam
    0x00BE6E: "OBSEL = 0: 8x8/16x16 sprites, tiles at VRAM $0000.\n"
              "Low table: each sprite at X = $70, Y = $E5 (below the visible screen),\n"
              "tile $89, attribute 0. The loop runs 129 times instead of 128: the\n"
              "last one overflows into the first 4 bytes of the high table.",
    0x00BEA0: "High table (32 bytes): X bit 8 = 0, small size. With the extra\n"
              "iteration, the last 4 bytes land in the OAM mirror area.",
    # ------------------------------------------------------------ draw_pointer_sprite
    0x00BEB3: "Only during VBlank (OAM is not accessible otherwise): else\n"
              "the pointer keeps its position from the previous frame.",
    0x00BEC5: "16x16 pointer = sprites 0-3 as 8x8: (x,y) tile t, (x+8,y) t+1,\n"
              "(x,y+8) t+2, (x+8,y+8) t+3. Attribute $32 = priority 3, sprite\n"
              "palette 1 (CGRAM 144-159), no flip.",
    # ------------------------------------------------------------ clear_wram_high
    0x00BF4A: "X goes from $8000 to $FFFE (exit when X wraps to 0): both upper\n"
              "halves of banks $7E and $7F are cleared one word at a time.",
    # ------------------------------------------------------------ clear_text_rect
    0x00BF60: "A = position (row in low byte, column in high byte), X = width, Y = height.\n"
              "tmp0/tmp1/tmp2 are saved then restored.",
    0x00BF79: "One row of spaces, then next row (+1 on the low byte = row).",
    # ------------------------------------------------------------ load_palette
    0x00BFA9: "The menu palette (128 colours, $100 bytes) is written three times:\n"
              "CGRAM 0-127 (BG), 128-255 (sprites), then the CGRAM address wraps and\n"
              "the 3rd pass rewrites 0-127 identically (useless).",
    # ------------------------------------------------------------ load_font_tiles
    0x00BFEF: "Loads all menu tiles into VRAM, contiguously from $0000:\n"
              "  font        1 bpp -> 4 bpp  tiles $00-$59  VRAM $0000\n"
              "  pad_symbols 11 x 4 bpp      tiles $5A-$64  VRAM $05A0 (chars $A0-$AA)\n"
              "  pointer      4 x 4 bpp      tiles $65-$68  VRAM $0650 (sprite)\n"
              "  boxes       63 x 4 bpp      tiles $69-$A7  VRAM $0690 (chars $B0-$EE)\n"
              "  BG3 pattern 24 x 2 bpp      BG3 tiles $150-$167, VRAM $0A80\n"
              "First waits for the end of joypad auto-read.",
    0x00BFFE: "1 bpp font expanded to 4 bpp: for each tile, 8 words (byte, $00)\n"
              "= planes 0/1, then 8 words ($00, $00) = planes 2/3 (the same 8 bytes are\n"
              "re-read via phy/ply, only the advance of Y matters). Set pixels\n"
              "therefore have colour 1 of the sub-palette given by the attribute.",
    0x00C042: "Joypad symbols, then pointer tiles (16-bit A: word-by-word copy).",
    0x00C076: "Menu item boxes (7 styles of 9 tiles).",
    0x00C09D: "BG3 background pattern (2 bpp): at VRAM address $0A80, i.e.\n"
              "BG3 tiles $150-$167 (8 words per tile in 2 bpp).",
    # ------------------------------------------------------------ fades
    0x00C0C9: "INIDISP brightness from 0 to 15, three frames per step (~0.8 s).",
    0x00C0EF: "Brightness from 15 to 0 (exit when the counter becomes $FF).",
    # ------------------------------------------------------------ upload_bg3_buffer
    0x00C115: "Like upload_text_buffers, but the BG1 buffer (bg1_attrs then bg1_tiles)\n"
              "is sent to the BG3 map ($2C00).",
}

EOL = {
    0x00B3FB: 'bit 7 = forced blank',
    0x00B400: 'no layer displayed',
    0x00B420: 'CGRAM 0',
    0x00B440: 'VRAM $0000: font',
    0x00B458: 'plane 0 = character pixels',
    0x00B45D: 'plane 1 = 0',
    0x00B46C: 'plane 2 = 0',
    0x00B471: 'plane 3 = 0',
    0x00B481: '+1 word after writing $2119',
    0x00B498: 'continues at VRAM $05A0 (tile $5A)',
    0x00B4C8: 'column 1',
    0x00B4F5: 'tile number, bits 0-7',
    0x00B4F9: 'attribute = bit 8 of tile number, palette 0',
    0x00B529: 'screen on, brightness 0',
    0x00B533: 'palette 1 (colours 16-31)',
    0x00B537: 'text into the BG1 buffer',
    0x00B548: 'row 14, column 3',
    0x00B569: 'no layer displayed any more',
    0x00B5A7: 'VRAM $0000 (overwrites the font)',
    0x00B5F3: 'column 1',
    0x00B786: 'text in palette 5',
    0x00B79D: 'row 8, column 1',
    0x00B7B5: 'row 8, column 1',
    0x00B7F7: 'row 1, column 6',
    0x00B811: 'row 4, column 2',
    0x00B82F: 'space',
    0x00B864: 'DMA mode 0, A -> B, incrementing address',
    0x00B88A: '+1 word after writing $2118',
    0x00BA56: 'BG4 unused in mode 1',
    0x00BA6E: '? clears latch (no effect after auto-read)',
    0x00BA7E: 'nothing on port 2?',
    0x00BAA1: 'X = 1: port 2',
    0x00BAB7: 'X = 0: port 1',
    0x00BAF1: 'data bit -> carry',
    0x00BB22: 'latch = 1',
    0x00BB25: 'clock pulse with latch high: next sensitivity',
    0x00BB3A: '10 bits skipped',
    0x00BB42: 'bit 11',
    0x00BB49: 'bit 12',
    0x00BB53: 'target sensitivity',
    0x00BB8E: 'size | BG1+BG2',
    0x00BBB6: 'size | BG1+BG2',
    0x00BBE3: 'bit 7 = VBlank in progress',
    0x00BBF7: 'colour 0 = background',
    0x00BCDB: 'ASCII -> tile number',
    0x00BD1E: 'text_color<<2 = ppp bits',
    0x00BE78: '8x8/16x16 sprites, tiles at VRAM $0000',
    0x00BE86: 'X',
    0x00BE90: 'tile',
    0x00BE95: 'attribute',
    0x00BEC7: '8x8/16x16 sprites, tiles at VRAM $0000',
    0x00BECD: 'OAM: sprite 0',
    0x00BF50: 'f:$7E0000,x: upper WRAM bank $7E',
    0x00BF54: 'upper WRAM bank $7F',
    0x00BFC1: 'CGRAM 0',
    0x00C005: 'VRAM $0000',
    0x00C07A: 'already the current value (no effect)',
    0x00C0A1: 'already the current value (no effect)',
}

OPERANDS = {
    # show_datel_logo
    0x00B3F9: '#VID_FORCE_BLANK',
    0x00B403: '#VID_TILE_SPACE',
    0x00B429: '#VID_DATEL_PAL_BYTES',
    0x00B435: '#VID_HVBJOY_AUTOJOY',
    0x00B43D: '#VRAM_CHR',
    0x00B478: '#VID_FONT_BYTES',
    0x00B47F: '#VID_VMAIN_INC_HI',
    0x00B49F: '#VID_DATEL_LOGO_BYTES',
    0x00B4AC: '#.loword(bg1_tiles)',
    0x00B4B1: '#.loword(bg1_attrs)',
    0x00B4B8: '#^bg1_tiles',
    0x00B4C5: '#VID_DATEL_LOGO_ROW*VID_MAP_COLS',
    0x00B4CE: '#VID_DATEL_LOGO_ROW*VID_MAP_COLS',
    0x00B4D4: '#VID_LOGO_COLS',
    0x00B4D7: '#VID_DATEL_LOGO_TILE',
    0x00B4E3: '#VID_LOGO_COLS',
    0x00B50E: '#VID_MAP_COLS',
    0x00B516: '#VID_MAP_COLS',
    0x00B520: '#VID_DATEL_LOGO_ROWS',
    0x00B52C: '#VID_TM_BG1',
    0x00B543: '#^txt_datel_electronics_c_1995',
    0x00B548: '#(3 << 8) | 14',
    0x00B55A: '#VID_LOGO_FRAMES',
    # show_ar_logo
    0x00B56F: '#VID_FORCE_BLANK',
    0x00B596: '#VID_AR_PAL_BYTES',
    0x00B59D: '#VID_VMAIN_INC_HI',
    0x00B5A4: '#VRAM_CHR',
    0x00B5C3: '#VID_AR_LOGO_BYTES',
    0x00B5CA: '#VID_BRIGHT_MAX',
    0x00B5D7: '#.loword(bg1_tiles)',
    0x00B5DC: '#.loword(bg1_attrs)',
    0x00B5E3: '#^bg1_tiles',
    0x00B5F0: '#VID_AR_LOGO_ROW*VID_MAP_COLS',
    0x00B5F9: '#VID_AR_LOGO_ROW*VID_MAP_COLS',
    0x00B5FF: '#VID_LOGO_COLS',
    0x00B60E: '#VID_LOGO_COLS',
    0x00B639: '#VID_MAP_COLS',
    0x00B641: '#VID_MAP_COLS',
    0x00B64B: '#VID_AR_LOGO_ROWS',
    0x00B657: '#VID_TM_BG1',
    0x00B667: '#VID_LOGO_FRAMES',
    # draw_menu_background
    0x00B67B: '#VID_TILE_SPACE',
    0x00B694: '#VID_BG_BLOCK_PITCH*VID_MAP_COLS',
    0x00B69E: '#28*VID_MAP_COLS',
    0x00B6A5: '#VID_BG_BLOCK_W',
    0x00B6B2: '#VID_BG_BLOCK_PITCH*VID_MAP_COLS',
    0x00B6BC: '#28*VID_MAP_COLS+VID_BG_BLOCK_W',
    0x00B6C3: '#2*VID_BG_BLOCK_W',
    0x00B6D0: '#VID_BG_BLOCK_PITCH*VID_MAP_COLS',
    0x00B6DA: '#28*VID_MAP_COLS+2*VID_BG_BLOCK_W',
    0x00B6E1: '#3*VID_BG_BLOCK_W',
    0x00B6EE: '#VID_BG_BLOCK_PITCH*VID_MAP_COLS',
    0x00B6F8: '#28*VID_MAP_COLS+3*VID_BG_BLOCK_W',
    # draw_bg_block
    0x00B706: '#.loword(bg1_tiles)',
    0x00B70B: '#.loword(bg1_attrs)',
    0x00B712: '#^bg1_tiles',
    0x00B72C: '#VID_BG_BLOCK_W',
    0x00B72F: '#VID_BG3_PATTERN_TILE',
    0x00B73B: '#VID_BG_BLOCK_W',
    0x00B766: '#VID_MAP_COLS',
    0x00B76E: '#VID_MAP_COLS',
    0x00B778: '#VID_BG_BLOCK_H',
    # mh_trainer_controls
    0x00B798: '#^txt_select_start_clear_trainer',
    0x00B79D: '#(1 << 8) | 8',
    0x00B7B0: '#^txt_start_select_clear_trainer',
    0x00B7B5: '#(1 << 8) | 8',
    0x00B7C6: '#mi_B7D3',
    0x00B7CB: '#^mi_B7D3',
    # upload_text_buffers
    0x00B85D: '#VID_VMAIN_INC_HI',
    0x00B867: '#VRAM_BG1_MAP',
    0x00B86D: '#<VMDATAH',
    0x00B872: '#.loword(bg1_attrs)',
    0x00B878: '#^bg1_attrs',
    0x00B87D: '#VID_MAP_BYTES',
    0x00B883: '#VID_DMA_CH2',
    0x00B888: '#VID_VMAIN_INC_LO',
    0x00B892: '#VRAM_BG1_MAP',
    0x00B898: '#<VMDATAL',
    0x00B89D: '#.loword(bg1_tiles)',
    0x00B8A3: '#^bg1_tiles',
    0x00B8A8: '#VID_MAP_BYTES',
    0x00B8AE: '#VID_DMA_CH2',
    0x00B8B3: '#VID_VMAIN_INC_HI',
    0x00B8BD: '#VRAM_BG2_MAP',
    0x00B8C3: '#<VMDATAH',
    0x00B8C8: '#.loword(bg2_attrs)',
    0x00B8CE: '#^bg2_attrs',
    0x00B8D3: '#VID_MAP_BYTES',
    0x00B8D9: '#VID_DMA_CH2',
    0x00B8DE: '#VID_VMAIN_INC_LO',
    0x00B8E8: '#VRAM_BG2_MAP',
    0x00B8EE: '#<VMDATAL',
    0x00B8F3: '#.loword(bg2_tiles)',
    0x00B8F9: '#^bg2_tiles',
    0x00B8FE: '#VID_MAP_BYTES',
    0x00B904: '#VID_DMA_CH2',
    0x00B909: '#VID_BRIGHT_MAX',
    # move_pointer
    0x00B93C: '#VID_HVBJOY_AUTOJOY',
    0x00B942: '#>(JOY_UP|JOY_DOWN|JOY_LEFT|JOY_RIGHT)',
    0x00B946: '#>JOY_RIGHT',
    0x00B954: '#>JOY_LEFT',
    0x00B962: '#>JOY_DOWN',
    0x00B970: '#>JOY_UP',
    0x00B98E: '#VID_MOUSE_SIGN',
    0x00B994: '#VID_MOUSE_SIGN',
    0x00B99C: '#VID_POINTER_MIN_X',
    0x00B9A9: '#VID_POINTER_MAX_X',
    0x00B9BF: '#VID_MOUSE_SIGN',
    0x00B9C5: '#VID_MOUSE_SIGN',
    # clear_bg*_buffer
    0x00B9F3: '#2*VID_MAP_BYTES',
    0x00B9F8: '#VID_MAP_BYTES',
    0x00BA1F: '#2*VID_MAP_BYTES',
    0x00BA24: '#VID_MAP_BYTES',
    # ppu_setup_bgs
    0x00BA3B: '#VID_TM_MENU',
    0x00BA40: '#VID_VMAIN_INC_HI',
    0x00BA45: '#>VRAM_BG1_MAP',
    0x00BA4A: '#>VRAM_BG2_MAP',
    0x00BA4F: '#>VRAM_BG3_MAP',
    0x00BA59: '#VID_BGMODE_1',
    # joypads / mouse
    0x00BA6A: '#VID_HVBJOY_AUTOJOY',
    0x00BA9D: '#VID_HVBJOY_AUTOJOY',
    0x00BAD0: '#VID_MOUSE_SIGNATURE',
    0x00BAEC: '#VID_MOUSE_MOTION_BITS',
    0x00BB1C: '#VID_MOUSE_RETRIES',
    0x00BB5C: '#VID_MOUSE_SPEED_FAIL',
    0x00BB6B: '#JOY_B',
    # mosaic
    0x00BB78: '#VID_MOSAIC_MAX',
    0x00BB8C: '#VID_MOSAIC_BG12',
    0x00BBAA: '#VID_MOSAIC_MAX+1',
    0x00BBB4: '#VID_MOSAIC_BG12',
    # text
    0x00BC39: '#VID_CHR_LF',
    0x00BC3D: '#VID_CHR_CR',
    0x00BC70: '#VID_CHR_COLOR_LIMIT',
    0x00BC79: '#VID_CHR_CR',
    0x00BC91: '#VID_CHR_LF',
    0x00BC99: '#VID_MAP_ROWS',
    0x00BCB1: '#VID_CHR_UP',
    0x00BCBD: '#VID_MAP_ROWS-1',
    0x00BCD5: '#VID_FONT_WRAM_MAGIC',
    0x00BCDB: 'f:char_to_tile,x',
    0x00BCF5: '#.loword(bg1_tiles)',
    0x00BCFD: '#.loword(bg2_tiles)',
    0x00BD0D: '#^bg1_tiles',
    0x00BD12: '#^bg2_tiles',
    0x00BD19: '#VID_MAP_BYTES',
    0x00BD25: '#VID_MAP_COLS+1',
    0x00BE61: "#'0'",
    0x00BE63: "#'9'+1",
    0x00BE67: "#'A'-'9'-2",
    # OAM
    0x00BE8B: '#VID_OAM_HIDDEN_Y',
    0x00BE9B: '#VID_OAM_SPRITES+1',
    0x00BEA9: '#VID_OAM_HI_BYTES',
    0x00BEBE: '#VID_HVBJOY_VBLANK',
    0x00BEE2: '#VID_POINTER_ATTR',
    0x00BEFD: '#VID_POINTER_ATTR',
    0x00BF19: '#VID_POINTER_ATTR',
    0x00BF39: '#VID_POINTER_ATTR',
    # clear_text_rect
    0x00BF84: "#' '",
    # load_palette
    0x00BFCA: '#VID_MENU_PAL_BYTES',
    0x00BFD8: '#VID_MENU_PAL_BYTES',
    0x00BFE6: '#VID_MENU_PAL_BYTES',
    # load_font_tiles
    0x00BFFA: '#VID_HVBJOY_AUTOJOY',
    0x00C002: '#VRAM_CHR',
    0x00C03D: '#VID_FONT_BYTES',
    0x00C058: '#VID_PAD_SYMBOLS_BYTES',
    0x00C071: '#VID_POINTER_BYTES',
    0x00C078: '#VID_VMAIN_INC_HI',
    0x00C098: '#VID_MENU_BOXES_BYTES',
    0x00C09F: '#VID_VMAIN_INC_HI',
    0x00C0BF: '#VID_BG_PATTERN_BYTES',
    # fades
    0x00C0E6: '#VID_BRIGHT_MAX+1',
    0x00C0F5: '#VID_BRIGHT_MAX',
    # upload_bg3_buffer
    0x00C11D: '#VID_VMAIN_INC_HI',
    0x00C127: '#VRAM_BG3_MAP',
    0x00C12D: '#<VMDATAH',
    0x00C132: '#.loword(bg1_attrs)',
    0x00C138: '#^bg1_attrs',
    0x00C13D: '#VID_MAP_BYTES',
    0x00C143: '#VID_DMA_CH2',
    0x00C148: '#VID_VMAIN_INC_LO',
    0x00C152: '#VRAM_BG3_MAP',
    0x00C158: '#<VMDATAL',
    0x00C15D: '#.loword(bg1_tiles)',
    0x00C163: '#^bg1_tiles',
    0x00C168: '#VID_MAP_BYTES',
    0x00C16E: '#VID_DMA_CH2',
    0x00C173: '#VID_BRIGHT_MAX',
}

# Pointers to bank 1 resources: to be merged into OPERANDS once resource
# extraction (labels font, datel_logo...) is integrated.
OPERANDS_BANK1 = {
    0x00B40D: '#.loword(datel_palette)', 0x00B412: '#^datel_palette',
    0x00B446: '#.loword(font)', 0x00B44B: '#^font',
    0x00B486: '#.loword(datel_logo)', 0x00B48B: '#^datel_logo',
    0x00B57A: '#.loword(ar_logo_palette)', 0x00B57F: '#^ar_logo_palette',
    0x00B5AA: '#.loword(ar_logo)', 0x00B5AF: '#^ar_logo',
    0x00BFAE: '#.loword(menu_palette)', 0x00BFB3: '#^menu_palette',
    0x00C00B: '#.loword(font)', 0x00C010: '#^font',
    0x00C044: '#.loword(pad_symbols)', 0x00C049: '#^pad_symbols',
    0x00C05D: '#.loword(pointer_sprite)', 0x00C062: '#^pointer_sprite',
    0x00C07F: '#.loword(menu_boxes)', 0x00C084: '#^menu_boxes',
    0x00C0A6: '#.loword(bg_ar_pattern)', 0x00C0AB: '#^bg_ar_pattern',
}

CONSTS = {
    # ---- PPU / CPU registers
    'VID_FORCE_BLANK': (0x80, 'INIDISP: screen forced black (forced blank)'),
    'VID_BRIGHT_MAX': (0x0F, 'INIDISP: screen on, maximum brightness'),
    'VID_TM_BG1': (0x01, 'TM: BG1 only'),
    'VID_TM_MENU': (0x17, 'TM: BG1 + BG2 + BG3 + sprites'),
    'VID_BGMODE_1': (0x01, 'BGMODE: mode 1 (BG1/BG2 4 bpp, BG3 2 bpp)'),
    'VID_VMAIN_INC_HI': (0x80, 'VMAIN: VRAM address +1 after writing $2119 (high byte)'),
    'VID_VMAIN_INC_LO': (0x00, 'VMAIN: VRAM address +1 after writing $2118 (low byte)'),
    'VID_DMA_CH2': (0x04, 'MDMAEN: DMA channel 2'),
    'VID_HVBJOY_AUTOJOY': (0x01, 'HVBJOY: joypad auto-read in progress'),
    'VID_HVBJOY_VBLANK': (0x80, 'HVBJOY: VBlank in progress'),
    'VID_MOSAIC_BG12': (0x03, 'MOSAIC: effect applied to BG1 and BG2'),
    'VID_MOSAIC_MAX': (0x0F, 'MOSAIC: largest block size (16x16)'),
    # ---- VRAM (word addresses)
    'VRAM_CHR': (0x0000, 'VRAM: BG1/BG2/BG3 and sprite tiles (font, logos)'),
    'VRAM_BG1_MAP': (0x2000, 'VRAM: BG1 32x32 map (text)'),
    'VRAM_BG2_MAP': (0x2800, 'VRAM: BG2 32x32 map (boxes, bars)'),
    'VRAM_BG3_MAP': (0x2C00, 'VRAM: BG3 32x32 map (background pattern)'),
    # ---- maps and buffers
    'VID_MAP_COLS': (32, 'columns of a 32x32 BG map'),
    'VID_MAP_ROWS': (32, 'rows of a 32x32 BG map'),
    'VID_MAP_BYTES': (0x400, 'bytes of a map buffer (32x32); tiles -> attributes offset'),
    'VID_TILE_SPACE': (0x59, 'font "space" tile (buffer fill)'),
    # ---- bank 1 resource sizes
    'VID_MENU_PAL_BYTES': (0x100, 'menu_palette: 128 colours'),
    'VID_DATEL_PAL_BYTES': (0x40, 'datel_palette: 32 colours'),
    'VID_AR_PAL_BYTES': (0x20, 'ar_logo_palette: 16 colours'),
    'VID_FONT_BYTES': (0x2D0, 'font: 90 1 bpp tiles of 8 bytes'),
    'VID_PAD_SYMBOLS_BYTES': (0x160, 'pad_symbols: 11 4 bpp tiles'),
    'VID_POINTER_BYTES': (0x80, 'pointer_sprite: 4 4 bpp tiles'),
    'VID_MENU_BOXES_BYTES': (0x7E0, 'menu_boxes: 63 4 bpp tiles'),
    'VID_BG_PATTERN_BYTES': (0x180, 'bg_ar_pattern: 24 2 bpp tiles'),
    'VID_DATEL_LOGO_BYTES': (0x1740, 'datel_logo: 186 4 bpp tiles'),
    'VID_AR_LOGO_BYTES': (0x4B20, 'ar_logo + ar_logo_iii: 601 4 bpp tiles copied in one block'),
    # ---- logo screens
    'VID_LOGO_COLS': (30, 'logo width in tiles'),
    'VID_DATEL_LOGO_ROW': (3, 'top row of the Datel logo'),
    'VID_DATEL_LOGO_ROWS': (6, 'Datel logo height in tiles'),
    'VID_DATEL_LOGO_TILE': (0x5A, 'first tile of the Datel logo (after the font)'),
    'VID_AR_LOGO_ROW': (7, 'top row of the Action Replay logo'),
    'VID_AR_LOGO_ROWS': (12, 'Action Replay logo height in tiles'),
    'VID_LOGO_FRAMES': (60, 'logo display time (frames)'),
    # ---- menu BG3 background
    'VID_BG3_PATTERN_TILE': (0x150, 'first BG3 tile of the background pattern (bg_ar_pattern)'),
    'VID_BG_BLOCK_W': (8, 'background pattern block width (tiles)'),
    'VID_BG_BLOCK_H': (3, 'background pattern block height (tiles)'),
    'VID_BG_BLOCK_PITCH': (4, 'vertical pitch of background pattern blocks (rows)'),
    # ---- text
    'VID_CHR_COLOR_LIMIT': (0x09, 'put_char: codes 0-8 = colour change'),
    'VID_CHR_LF': (0x0A, 'text code: next line'),
    'VID_CHR_UP': (0x0B, 'text code: previous line (put_char)'),
    'VID_CHR_CR': (0x0D, 'text code: back to start of line'),
    'VID_FONT_WRAM_MAGIC': (0x35, 'font_select: ASCII->tile table in WRAM'),
    # ---- mouse and pointer
    'VID_MOUSE_SIGNATURE': (0x01, 'mouse signature (bits 3-0 of $4218/$421A)'),
    'VID_MOUSE_SIGN': (0x80, 'mouse: direction bit of a motion (sign + magnitude)'),
    'VID_MOUSE_MOTION_BITS': (16, 'mouse: motion bits read after auto-read'),
    'VID_MOUSE_RETRIES': (16, 'mouse_set_speed: number of attempts'),
    'VID_MOUSE_SPEED_FAIL': (0x80, 'mouse_speed: sensitivity not reached'),
    'VID_POINTER_MIN_X': (0x08, 'minimum pointer X (mouse)'),
    'VID_POINTER_MAX_X': (0xFA, 'pointer X limit (exclusive) (mouse)'),
    'VID_POINTER_ATTR': (0x32, 'pointer OAM attribute: priority 3, sprite palette 1'),
    # ---- OAM
    'VID_OAM_SPRITES': (128, 'number of OAM sprites'),
    'VID_OAM_HI_BYTES': (32, 'size of the OAM high table'),
    'VID_OAM_HIDDEN_Y': (0xE5, 'Y of a hidden sprite (below the screen)'),
}
