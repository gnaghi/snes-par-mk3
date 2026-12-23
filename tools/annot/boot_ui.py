# -*- coding: utf-8 -*-
"""Annotations for the "boot_ui" group: src/bios/boot.s, ui_trainer.s, test_screen.s, misc.s.

Keys = v1.0U execution address (the relocated pc_dump_peek block is given at its
source ROM address $ACAB..$ACCE, see README).
"""

# =============================================================================
# Group-specific constants
# =============================================================================
CONSTS = {
    # ---- PPU / CPU registers
    'BOOT_INIDISP_BLANK': (0x80, 'INIDISP: forced blank'),
    'BOOT_INIDISP_FULL': (0x0F, 'INIDISP: display on, full brightness'),
    'BOOT_NMITIMEN_JOY': (0x01, 'NMITIMEN: joypad auto-read only, no NMI'),
    'BOOT_NMITIMEN_NMI_JOY': (0x81, 'NMITIMEN: NMI + joypad auto-read'),
    'BOOT_VMAIN_INC_HIGH': (0x80, 'VMAIN: increment VRAM address after the high byte, step 1'),
    'BOOT_COLDATA_BLACK': (0xE0, 'COLDATA: R, G and B planes at intensity 0'),
    'BOOT_STAT78_PAL': (0x10, 'STAT78 ($213F) bit 4: PAL console (50 Hz)'),
    # ---- board LEDs (PAR_LEDS, bit 0 = LED1, bit 1 = LED2)
    'BOOT_LEDS_OFF': (0x00, 'PAR_LEDS: both LEDs off'),
    'BOOT_LED1': (0x01, 'PAR_LEDS: LED1 only'),
    'BOOT_LED2': (0x02, 'PAR_LEDS: LED2 only'),
    'BOOT_LEDS_BOTH': (0x03, 'PAR_LEDS: both LEDs'),
    # ---- BIOS screen
    'BOOT_TILE_BLANK': (0x59, 'blank tile (space) of the text buffers'),
    'BOOT_BOX_TILE_FIRST': (0xB0, 'character of the first tile of box style 0 (box_tile_base)'),
    'BOOT_BACKDROP_COLOR': (0x2000, 'menu backdrop color (BGR555: blue 8/31)'),
    'BOOT_POINTER_START': (0x90, 'initial pointer position (x = y = 144 pixels)'),
    'BOOT_POINTER_TILE': (0x65, 'first tile of the pointer sprite (pointer_sprite)'),
    'BOOT_ROM_DATE': (0xFFB0, 'ROM date string in the header ("19/7/95")'),
    # ---- trainer: sliding window [bank,hi,lo,val] over 4 SRAM areas
    'TRN_BANK0_ENTRIES': (0x01FC, 'trainer entries at $00:7800-7FEF ($7F0 bytes / 4)'),
    'TRN_PAGE_ENTRIES': (0x07FC, 'trainer entries per page $02/$04/$06:6000-7FEF ($1FF0 bytes / 4)'),
    'TRN_SRAM_PAGE': (0x6000, 'start of an SRAM page $02/$04/$06:6000 (continuation of the trainer table)'),
    'TRN_LIST_LINES': (0x0F, 'lines displayed per page (trainer and code list)'),
    # ---- misc
    'MISC_PC_PEEK_SIZE': (0x24, 'size of the pc_dump_peek block copied to $7E:8000'),
    'MISC_KBD_SCAN_RANGE': (0x0E, 'maximum distance (pixels) scanned to find the neighboring keyboard key'),
}

# =============================================================================
# Labels
# =============================================================================
LABELS = {
    # ---- boot.s
    0x008236: 'boot_region_ntsc',
    0x00823A: 'boot_region_done',
    # ---- test_screen.s
    0x009414: 'qtest_region_ntsc',
    0x009418: 'qtest_region_done',
    0x00946F: 'qtest_cart_ok',
    0x0094C7: 'test_checksum_loop',
    0x009514: 'test_wait_b',
    # ---- ui_trainer.s
    0x008B5E: 'slowmo_speed_store',
    0x008B9B: 'trainer_results_none',
    0x008BFF: 'dead_wait_x_release',
    0x008C44: 'tlist_in_page6',
    0x008C5B: 'tlist_in_page4',
    0x008C72: 'tlist_in_page2',
    0x008C87: 'tlist_in_bank0',
    0x008C89: 'tlist_entry_addr',
    0x008CBD: 'tlist_print_hex',
    0x008CF7: 'tlist_footer',
    0x008D61: 'ttoggle_add',
    0x008D79: 'ttoggle_done',
    0x008D8B: 'tpage_up_clamp',
    0x008D9C: 'tline_up_done',
    0x008DB2: 'tline_down_done',
    0x008DD0: 'tpage_down_clamp',
    0x008E06: 'clist_line_loop',
    0x008E4A: 'activation_store',
    0x008E67: 'clist_page_up_clamp',
    0x008E77: 'clist_line_up_done',
    0x008E8A: 'clist_page_down_clamp',
    0x008E9C: 'clist_line_down_done',
    0x008FAD: 'copy_desc_loop',
    0x008FE1: 'desc_key_above_40',
    0x008FE8: 'desc_key_letter',
    0x008FED: 'desc_key_show',
    0x009019: 'value_key_done',
    # ---- misc.s
    0x00AA2F: 'prog_checksum_loop',
    0x00AA7E: 'prog_led_loop',
    0x00AC3B: 'pcdump_copy_peek',
    0x00AC5B: 'pcdump_bank_loop',
    0x00AC81: 'pcdump_send_loop',
    0x00ACBB: 'pc_dump_peek_loop',      # $7E8010 (relocated block)
    0x00ACC2: 'pc_dump_peek_next',      # $7E8017 (also a jump target from cart_peek)
    0x00ACEC: 'kbd_right_scan',
    0x00AD22: 'kbd_right_try_up',
    0x00AD3D: 'kbd_right_restore',
    0x00AD45: 'kbd_check_left',
    0x00AD5B: 'kbd_left_scan',
    0x00AD91: 'kbd_left_try_up',
    0x00ADAC: 'kbd_left_restore',
    0x00ADB4: 'kbd_check_up',
    0x00ADC2: 'kbd_up_scan',
    0x00ADDD: 'kbd_up_restore',
    0x00ADE1: 'kbd_check_down',
    0x00ADEF: 'kbd_down_scan',
    0x00AE0A: 'kbd_down_restore',
    0x00AE0E: 'kbd_snap_done',
}

# =============================================================================
# Block comments
# =============================================================================
COMMENTS = {
    # ------------------------------------------------------------------ boot.s
    0x008000: 'Reset sequence, step 1: in emulation mode (8-bit), disable all\n'
              'interrupt and DMA sources, clear the multiplier/divider, H/V timers\n'
              'and APU ports, then blank the screen.',
    0x00803D: 'Step 2: switch to 65816 native mode, 16-bit registers, decimal off.\n'
              'DB = 0; the direct page is placed in the cartridge SRAM ($6100), the stack\n'
              'right below ($6000-$60FF): the BIOS does not depend on WRAM.',
    0x008056: 'Step 3: clear all PPU registers (OAM, mosaic, scroll registers\n'
              'written twice = low then high byte, mode 7 matrix = identity\n'
              'thanks to X = 1, windows, main/sub screens).',
    0x008105: 'Step 4: Control C = 0 (cartridge SRAM writable, see H-CC),\n'
              'then clear the in-game options (groups A/B, slow motion, LEDs).',
    0x00811F: 'Step 5: joypad auto-read without NMI, long enough to test\n'
              'buttons held at reset.',
    0x008124: 'Warm boot (BOOT_MAGIC set when launching a game): no button\n'
              'test. Cold boot with A held at reset -> test boot\n'
              '(quick_test_boot, "RAPID HANDS TREV" screen if A+Y).',
    0x008140: 'Logos are shown only on cold boot; the LEDs act as\n'
              'progress indicators (LED1 = Datel logo, LED2 = AR logo).',
    0x008164: 'Common cold/warm: background, font, sprites, palette, then\n'
              'reset of the counters and the text state.',
    0x0081A3: 'BIOS NMI + joypad read; first mouse detection.',
    0x0081B4: 'On warm boot, settings and the code list in SRAM are kept:\n'
              'jump straight to the main menu.',
    0x0081C5: 'Black backdrop during initialization.',
    0x0081CC: 'A held at the end of the logos -> "ACTION REPLAY III PROGRAMMING" screen\n'
              '(EPROM checksum, used in production). If A was already\n'
              'held at reset, quick_test_boot was taken instead.',
    0x0081DF: 'Default values of the BIOS options.',
    0x008213: 'Screen cleared and turned on.',
    0x008226: 'Region detection: bit 4 of $213F (1 = PAL PPU). Control A is 0\n'
              'after power-up, so the LZ95G72 does not force D4 yet:\n'
              'the real console region is read. region_pal selects the video\n'
              'forcing ($40 NTSC / $80 PAL) written to Control A at game launch.',
    0x00823D: 'Groups A and B start disabled.',
    0x008245: '? Always-false test: this point is only reached on cold boot.',
    0x00824E: 'Cold initialization of the cheat list and the trainer.',
    0x00826C: 'Cartridge detection: read_cart_header reads the game header\n'
              'through Control A = $10 and returns result = 1 if the game\'s RESET\n'
              'vector is 0 (no cartridge in the top slot).',
    0x008275: 'No cartridge: message then permanent halt (power off required).',
    0x00829A: 'Common cold/warm init before the main menu.',
    0x0082AF: 'Pointer at the screen center; mouse state reset.',
    0x0082EF: 'Empty display, screen on, then fall through into mh_main_menu (next module).',

    # ----------------------------------------------------------- test_screen.s
    0x009370: 'Factory test path (A held at cold reset). Near-identical copy\n'
              'of boot_video_init + boot_cold_init + boot_set_defaults,\n'
              'without logos or mouse, text in color 3.',
    0x009404: 'Region detection, as in the normal boot.',
    0x00941B: 'Cheat list and trainer cleared, game header read.',
    0x00944A: 'No cartridge: same message as the normal boot, then halt.',
    0x00946F: 'Slow motion forced to maximum (3 wait frames) and already active in game.\n'
              'NMI off: only the joypads are auto-read.',
    0x00948B: 'A+Y held -> test screen; A alone -> immediate launch.',
    0x00949E: 'Test screen: text "INTERNAL TEST SCREEN ... RAPID HANDS TREV"\n'
              '(? Trev = the test operator at Datel), EPROM checksum\n'
              'and ROM date.',
    0x0094B2: '16-bit sum of the words from $00:8000 to $00:FEFF (header excluded).\n'
              '? Y is not initialized (value left by print_text_at) and the\n'
              'carry is not cleared: the sum depends on the entry state.',
    0x0094DA: 'Sum in hex at column $13 row $15, date at column 8 row $15.',
    0x009514: 'Wait for B alone (no other button).',
    0x009523: 'Automatic launch: LED chaser (visual test of both LEDs),\n'
              'then a single code in the list: 7E:0019 = 02, group ON.\n'
              '? Code intended for the production line test game.',
    0x009552: 'Entry 0 of cheat_list = [7E, 00, 19, 02, desc 0001, group ON].',

    # ------------------------------------------------------------ ui_trainer.s
    0x008B84: 'Trainer results: the list only appears if candidate\n'
              'addresses remain.',
    0x008B9B: 'No candidate: message and a single button back to the menu.',
    0x008C10: 'tmp_pos = displayed entry number, tmp2 = written line (0..14),\n'
              'tmp1 = text position (column $12, row 6 and following).',
    0x008C20: 'Address of entry #tmp_pos: the table is split into 4 areas\n'
              '$00:7800 ($1FC entries) then $02/$04/$06:6000 ($7FC entries each).',
    0x008C89: 'ptr_c2 += 4 * local index; write the entry on the next line.',
    0x008CA1: 'Code [bank,hi,lo,val] already in the cheat list -> color 6.',
    0x008CBD: 'Display "BBHHLLVV": WRAM address and last value read.',
    0x008CD8: 'End after 15 lines or at the last valid entry.',
    0x008CF7: 'Game title at the top, then navigation menu $C6B8.',
    0x008D2D: 'Click on a line: toggle the address in the cheat list.',
    0x008D4B: 'Already present: the entry is cleared (code 7E000000, desc 0, group OFF).',
    0x008D61: 'Not present: added in the first free entry, description #2, group ON.',
    0x008DDB: 'List of the 100 codes (orphan menu branch $C4FB).',
    0x008DE9: 'Clear the 24x15 area from column 3 row 3, then display the\n'
              'description of 15 codes starting at code_list_scroll.',
    0x008E27: 'No selection bar, then menu $C587.',
    0x008E9F: 'Copy the clicked entry into edit_code; its group becomes the\n'
              'displayed activation method.',
    0x008F7A: 'Source: BG1 buffer row 8, column 3 (offset row*32+column).\n'
              'Bug: the same A = $007E is used as the low pointer and the bank of\n'
              'ptr_c6, hence a destination $7E:007E instead of a BIOS buffer.',
    0x008FC8: '? Displays at (1,1) the code of the pointed virtual keyboard key.\n'
              'Tile -> character code conversion: tiles 0-$25 +$41 (A-Z...),\n'
              '$26-$3F unchanged, $40+ -$18. Debug aid, no effect\n'
              'on the edited code.',
    0x008FFB: '? Same as above without conversion; $FF = outside the keyboard.',
    0x00901C: 'Copy edit_code back into entry cheat_index: cheat_list_store\n'
              'expects the description in native order (hence xba) and the group.',

    # ------------------------------------------------------------------ misc.s
    0x00A99C: 'Dead code: HDMA backdrop color gradient. Channel 6 resets CGADD to 0\n'
              'on each line, channel 7 writes color 0 (tables in bank 1).',
    0x00A9F5: 'Programming screen (A held at the end of the logos): used in\n'
              'production to verify the freshly programmed EPROM.',
    0x00AA1A: '16-bit sum of $00:8000-$FEFF, same method (and same flaws: Y not\n'
              'initialized, carry not cleared) as the test screen.',
    0x00AA42: 'Sum at column $13 row $15, ROM date at column $13 row $13.',
    0x00AA7E: 'LEDs blink alternately (3 frames each) until X.',
    0x00AAB6: 'Index into the 32x32 map: (y / 8) * 32 + x / 8.',
    0x00AAFD: 'BRK vector: a BRK only happens if the CPU executes an unexpected\n'
              '$00 byte, typically read through a dirty connector. The registers\n'
              'are pushed but never displayed ("A REG"... remain unused).',
    0x00AB0B: '"FATAL ERROR" (column $0A, row 2), "PRESS RESET TO CONTINUE"\n'
              '(column 6, row $15), "ITS TIME TO CLEAN THE EDGE CONNECTOR ON\n'
              'ACTION REPLAY" (column 3, row $0A).',
    0x00AB51: 'Strings of the error screen and the PC transfer ("A REG"..."P REG" and\n'
              '"ERROR" are referenced nowhere).',
    0x00ABED: 'Development tool: dumps the first 4 LoROM banks of the game\n'
              '(4 x 32 KB) to the PC over the EPROM link. Never called.',
    0x00AC1B: 'Copy the pc_dump_peek block to $7E:8000 (the code that reads the game must\n'
              'run from WRAM, since the EPROM disappears when Control A = $10).',
    0x00AC43: 'NMI disabled during the whole transfer.',
    0x00AC5B: 'For each bank 0..3: number displayed, copy of bank:8000-FFFF to\n'
              'pc_dump_buffer, then sent byte by byte to the PC.',
    0x00ACAB: 'Executed at $7E:8000: the game ROM replaces the EPROM during the copy.',
    0x00ACCF: 'Pad-driven virtual keyboard: when the pointer lands on an empty cell,\n'
              'it is pushed in the pressed direction up to the next key\n'
              '(14 pixels at most), otherwise it is put back.',
    0x00AD07: 'Dead code (after a bra): tries 5 pixels lower then higher.',
    0x00AD45: 'Left.',
    0x00AD76: 'Dead code (after a bra): same logic for left.',
    0x00ADB4: 'Up.',
    0x00ADE1: 'Down.',
}

# =============================================================================
# End-of-line comments
# =============================================================================
EOL = {
    # boot.s
    0x008045: 'DB = 0 (16-bit pha / 8-bit plb: 1 byte stays on the stack, harmless)',
    0x00804E: 'S = $60FF: top of stack in SRAM',
    0x008058: 'X = 1: high byte of M7A/M7D (identity matrix)',
    0x0081F6: 'slow motion: 1 wait frame',
    0x00822F: 'PAL console',
    0x008254: 'trainer triggered by SELECT',
    0x00827D: 'column 7, row $0A',
    0x0082BD: '? port 1 marked "already seen": no initial sensitivity setting',
    # test_screen.s
    0x0093AB: 'text in color 3',
    0x009471: 'maximum slow motion',
    0x0094AB: 'column 3, row 6',
    0x0094B6: 'start of EPROM, bank 0',
    0x0094D1: 'up to $FEFF ($FFxx header excluded)',
    0x009563: 'bank',
    0x009568: 'middle address',
    0x00956D: 'low address',
    0x009572: 'value',
    0x009577: 'description (high byte)',
    0x00957C: 'description (low byte)',
    0x009581: 'group',
    0x009585: 'video not forced',
    # ui_trainer.s
    0x008B42: 'toggle NTSC <-> PAL',
    0x008B58: 'speeds 0..3',
    0x008C1B: 'column $12, row 6',
    0x008C30: 'area $00:7800?',
    0x008C35: 'page $02:6000?',
    0x008C3A: 'page $04:6000?',
    0x008C3F: '(no upper bound: everything else is in page $06)',
    0x008C4C: 'bank $06',
    0x008C63: 'bank $04',
    0x008C7A: 'bank $02',
    0x008CB5: '$FF = not in the list',
    0x008CB9: 'color 6 = already in list',
    0x008D09: 'column 8, row 2',
    0x008D2F: '? position with no associated display',
    0x008D4D: 'empty code 7E000000',
    0x008D6C: 'description #2',
    0x008DED: 'column 3, row 3',
    0x008DF0: 'width 24',
    0x008E81: 'last page: codes 85..99',
    0x008F5A: 'column 5, row 1',
    0x008F64: '? result of print_cheat_desc',
    0x008F86: 'bank $7E... and also low address of ptr_c6 (bug)',
    0x008FC2: '26 characters',
    0x008FD7: 'tiles 0-$25: letters and symbols',
    # misc.s
    0x00ABFB: '"TRANSFERING DATA TO PC"',
    0x00AC0E: '"BANK NO"',
    0x00AC2F: 'block source in ROM ($ACAB)',
    0x00A9B3: 'mode 0: one byte per line',
    0x00A9D8: 'mode 2: two bytes to the same register',
    0x00A9EE: 'channels 6 and 7',
    0x00AA07: 'column 0, row 2',
    0x00AA1E: 'start of EPROM, bank 0',
    0x00AAC9: '8-pixel row -> *32 after the two asl',
    0x00AB0B: 'color 1',
    0x00AC22: 'block length',
    0x00AC45: 'no more NMI during the transfer',
    0x00AC78: 'copy 32 KB of the current game bank',
    0x00AC8D: '32 KB per bank',
    0x00AC9E: '4 banks',
    0x00ACB1: 'game ROM visible, BIOS EPROM hidden',
    0x00ACC8: 'back to the BIOS EPROM',
    0x00ACF7: 'empty cell: one pixel right',
    0x00AD66: 'empty cell: one pixel left',
    0x00ADCD: 'empty cell: one pixel up',
    0x00ADFA: 'empty cell: one pixel down',
}

# =============================================================================
# Symbolic operands (same bytes)
# =============================================================================
_DIRS = '#>(JOY_UP|JOY_DOWN|JOY_LEFT|JOY_RIGHT)'

OPERANDS = {
    # ---- boot.s
    0x008038: '#BOOT_INIDISP_BLANK',
    0x00804E: '#sram_stack+$FF',
    0x0080F6: '#BOOT_VMAIN_INC_HIGH',
    0x008100: '#BOOT_COLDATA_BLACK',
    0x00811F: '#BOOT_NMITIMEN_JOY',
    0x008128: '#BOOT_MAGIC',
    0x008135: '#JOY_A|JOY_X',
    0x008138: '#JOY_A',
    0x008142: '#BOOT_MAGIC',
    0x00814D: '#BOOT_LED1',
    0x00815A: '#BOOT_LED2',
    0x008166: '#BOOT_TILE_BLANK',
    0x00816A: '#BOOT_INIDISP_BLANK',
    0x008174: '#BOOT_INIDISP_BLANK',
    0x0081A5: '#BOOT_NMITIMEN_NMI_JOY',
    0x0081B6: '#BOOT_MAGIC',
    0x0081D4: '#JOY_A|JOY_X',
    0x0081D7: '#JOY_A',
    0x008221: '#BOOT_INIDISP_FULL',
    0x008229: '#BOOT_STAT78_PAL',
    0x008249: '#BOOT_MAGIC',
    0x008256: '#BOOT_BOX_TILE_FIRST',
    0x00829C: '#BOOT_BACKDROP_COLOR',
    0x0082A5: '#BOOT_LEDS_OFF',
    0x0082AF: '#BOOT_POINTER_START',
    0x0082E7: '#BOOT_POINTER_TILE',
    0x008303: '#BOOT_INIDISP_FULL',
    # ---- test_screen.s
    0x009372: '#BOOT_TILE_BLANK',
    0x009376: '#BOOT_INIDISP_BLANK',
    0x009380: '#BOOT_INIDISP_BLANK',
    0x0093FF: '#BOOT_INIDISP_FULL',
    0x009407: '#BOOT_STAT78_PAL',
    0x00942B: '#BOOT_BOX_TILE_FIRST',
    0x00947E: '#BOOT_NMITIMEN_JOY',
    0x009493: '#JOY_Y|JOY_A',
    0x009496: '#JOY_Y|JOY_A',
    0x0094F9: '#BOOT_ROM_DATE',
    0x00951E: '#JOY_B',
    0x009531: '#BOOT_LEDS_BOTH',
    0x00953A: '#BOOT_LED2',
    0x009543: '#BOOT_LED1',
    0x00954C: '#BOOT_LEDS_OFF',
    0x009581: '#GROUP_ON',
    # ---- ui_trainer.s
    0x008BCD: '#mi_8BDA',
    0x008BF9: '#JOY_A|JOY_X',
    0x008BFB: '#JOY_X',
    0x008C09: '#JOY_A|JOY_X',
    0x008C0B: '#JOY_X',
    0x008C30: '#TRN_BANK0_ENTRIES',
    0x008C35: '#TRN_BANK0_ENTRIES+TRN_PAGE_ENTRIES',
    0x008C3A: '#TRN_BANK0_ENTRIES+2*TRN_PAGE_ENTRIES',
    0x008C3F: '#TRN_BANK0_ENTRIES+3*TRN_PAGE_ENTRIES',
    0x008C44: '#TRN_SRAM_PAGE',
    0x008C54: '#TRN_BANK0_ENTRIES+2*TRN_PAGE_ENTRIES',
    0x008C5B: '#TRN_SRAM_PAGE',
    0x008C6B: '#TRN_BANK0_ENTRIES+TRN_PAGE_ENTRIES',
    0x008C72: '#TRN_SRAM_PAGE',
    0x008C82: '#TRN_BANK0_ENTRIES',
    0x008CE5: '#TRN_LIST_LINES',
    0x008D71: '#GROUP_ON',
    0x008D81: '#TRN_LIST_LINES',
    0x008DA4: '#TRN_LIST_LINES',
    0x008DBA: '#TRN_LIST_LINES',
    0x008DC6: '#TRN_LIST_LINES',
    0x008DD3: '#TRN_LIST_LINES',
    0x008DF3: '#TRN_LIST_LINES',
    0x008E22: '#TRN_LIST_LINES',
    0x008E44: '#GROUP_B+1',
    0x008E5E: '#TRN_LIST_LINES',
    0x008E7F: '#TRN_LIST_LINES',
    0x008E81: '#CHEAT_COUNT-TRN_LIST_LINES',
    0x008E8A: '#CHEAT_COUNT-TRN_LIST_LINES',
    0x008E95: '#CHEAT_COUNT-TRN_LIST_LINES',
    0x008F81: '#.loword(bg1_tiles)',
    0x008F86: '#^bg1_tiles',
    # ---- misc.s
    0x00A9B8: '#<CGADD',
    0x00A9BD: '#.loword(hdma_cgadd)',
    0x00A9C3: '#^hdma_cgadd',
    0x00A9DD: '#<CGDATA',
    0x00A9E2: '#.loword(hdma_cgdata)',
    0x00A9E8: '#^hdma_cgdata',
    0x00A9F7: '#BOOT_NMITIMEN_JOY',
    0x00AA61: '#BOOT_ROM_DATE',
    0x00AA76: '#BOOT_NMITIMEN_NMI_JOY',
    0x00AA80: '#BOOT_LED2',
    0x00AA91: '#BOOT_LED1',
    0x00AAA7: '#JOY_A|JOY_X',
    0x00AAAA: '#JOY_X',
    0x00AAE2: '#.loword(bg1_tiles)',
    0x00AAE7: '#^bg1_tiles',
    0x00ABFB: '#dead_pc_dump-$1F',     # "TRANSFERING DATA TO PC"
    0x00AC0E: '#dead_pc_dump-8',       # "BANK NO"
    0x00AC22: '#MISC_PC_PEEK_SIZE',
    0x00AC25: '#.loword(pc_dump_peek)',
    0x00AC2A: '#^pc_dump_peek',
    0x00AC2F: '#pc_dump_peek_src',
    0x00AC78: 'f:pc_dump_peek',
    0x00ACA5: '#BOOT_NMITIMEN_NMI_JOY',
    0x00ACAF: '#CTRL_A_GAME_ROM',
    0x00ACE6: _DIRS,
    0x00ACE8: '#>JOY_RIGHT',
    0x00ACF3: '#BOOT_TILE_BLANK',
    0x00ACFF: '#MISC_KBD_SCAN_RANGE',
    0x00AD55: _DIRS,
    0x00AD57: '#>JOY_LEFT',
    0x00AD62: '#BOOT_TILE_BLANK',
    0x00AD6E: '#MISC_KBD_SCAN_RANGE',
    0x00ADB8: _DIRS,
    0x00ADBA: '#>JOY_UP',
    0x00ADC9: '#BOOT_TILE_BLANK',
    0x00ADD5: '#MISC_KBD_SCAN_RANGE',
    0x00ADE5: _DIRS,
    0x00ADE7: '#>JOY_DOWN',
    0x00ADF6: '#BOOT_TILE_BLANK',
    0x00AE02: '#MISC_KBD_SCAN_RANGE',
}
