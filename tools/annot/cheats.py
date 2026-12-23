"""Annotations for the "cheats" group: cheat_engine.s, cheat_list.s, game_genie.s.

Keys = v1.0U run-time addresses; for the cart_peek block (run at $7E8000),
the source ROM address ($A577..$A5A0)."""

# =============================================================================
# Group-specific constants
# =============================================================================
CONSTS = {
    # ---- WRAM stubs generated at $6600 (stub_tpl_poke_body template: A9 vv 8F ll mm bb E6 96 60)
    'CHEATS_STUB_VAL': (1, 'poke stub: lda #value operand'),
    'CHEATS_STUB_LO': (3, 'poke stub: low byte of the long sta address'),
    'CHEATS_STUB_MID': (4, 'poke stub: middle byte of the long sta address'),
    'CHEATS_STUB_BANK': (5, 'poke stub: bank of the long sta address'),
    'CHEATS_GATE_SIZE': (18, 'group A/B gate: 2 stub slots (2 x STUB_SIZE)'),
    'CHEATS_GATE_SKIP': (5, 'gate A: lda #n operand (index of the stub following group A)'),
    'CHEATS_OP_STZ_DP': (0x64, 'stz dp opcode (final stub: stz stub_index / rts)'),
    'CHEATS_OP_RTS': (0x60, 'rts opcode'),
    # ---- trainer table
    'CHEATS_TRN_CLR_LIMIT': (0x7FFE, 'trainer_clear: clears while the pointer is < $7FFE'),
    'CHEATS_TRN_LAST': (0x7FF0, 'last trainer entry of an SRAM page ($7800/$6000..$7FF0)'),
    'CHEATS_TRN_FIRST_P2': (0x2BC, 'trainer_get_entry: 1st index at $02:6000 (? 700, see comment)'),
    'CHEATS_TRN_FIRST_P3': (0xAB8, 'trainer_get_entry: 1st index at $04:6000 (+$7FC)'),
    'CHEATS_TRN_FIRST_P4': (0x12B4, 'trainer_get_entry: 1st index at $06:6000 (+$7FC)'),
    'CHEATS_TRN_INDEX_END': (0x1AB0, 'trainer_get_entry: index past the table (+$7FC)'),
    # ---- game header ($00:FFC0, copied to cart_header = $6A00)
    'CHEATS_GAME_HEADER': (0x00FFC0, 'game internal header (LoROM), read with Control A bit 4'),
    'CHEATS_HDR_COPY_LEN': (0x3F, 'bytes copied from $FFC0 to $FFFE'),
    'CHEATS_TITLE_LEN': (16, 'title characters displayed/checked (the SNES title has 21)'),
    'CHEATS_UNPRINTABLE_LEN': (17, 'length of the replacement text "UNPRINTABLE TEXT"'),
    'CHEATS_PEEK_SIZE': (0x2A, 'size of the relocated cart_peek block'),
    'CHEATS_HDR_CHIPSET': (0x16, 'header: cartridge type / coprocessor ($FFD6)'),
    'CHEATS_HDR_COUNTRY': (0x19, 'header: country ($FFD9)'),
    'CHEATS_HDR_VERSION': (0x1B, 'header: version ($FFDB)'),
    'CHEATS_HDR_COP': (0x24, 'header: native COP vector ($FFE4)'),
    'CHEATS_HDR_BRK': (0x26, 'header: native BRK vector ($FFE6)'),
    'CHEATS_HDR_ABORT': (0x28, 'header: native ABORT vector ($FFE8)'),
    'CHEATS_HDR_NMI': (0x2A, 'header: native NMI vector ($FFEA)'),
    'CHEATS_HDR_RESET': (0x2C, 'header: native "RESET" vector ($FFEC, unused by the 65816)'),
    'CHEATS_HDR_IRQ': (0x2E, 'header: native IRQ vector ($FFEE)'),
    'CHEATS_HDR_EMU': (0x10, 'offset native table ($FFE4) -> emulation table ($FFF4)'),
}

# =============================================================================
# Labels
# =============================================================================
LABELS = {
    # ---- count_cheat_groups
    0x00A203: 'ccg_loop',
    0x00A212: 'ccg_not_on',
    0x00A21A: 'ccg_not_a',
    0x00A220: 'ccg_next',
    # ---- build_cheat_stubs
    0x00A265: 'bcs_on_scan',
    0x00A281: 'bcs_on_emit',
    0x00A295: 'bcs_on_copy_tpl',
    0x00A2DF: 'bcs_gate_a',
    0x00A2F1: 'bcs_gate_a_copy',
    0x00A326: 'bcs_a_scan',
    0x00A342: 'bcs_a_emit',
    0x00A356: 'bcs_a_copy_tpl',
    0x00A3A0: 'bcs_gate_b',
    0x00A3B2: 'bcs_gate_b_copy',
    0x00A3D9: 'bcs_b_scan',
    0x00A3F5: 'bcs_b_emit',
    0x00A409: 'bcs_b_copy_tpl',
    0x00A453: 'bcs_final_stub',
    # ---- templates
    0x00A469: 'stub_tpl_poke_body',
    0x00A47B: 'stub_tpl_gate_a_pass',
    0x00A48D: 'stub_tpl_gate_b_pass',
    # ---- trainer_clear
    0x00A4B1: 'tclr_loop',
    0x00A4BA: 'tclr_next_page',
    0x00A4CC: 'tclr_clear_entry',
    0x00A4E0: 'tclr_done',
    # ---- read_cart_header & co
    0x00A506: 'rch_copy_peek',
    0x00A524: 'rch_check_title',
    0x00A550: 'crv_done',
    0x00A556: 'ctu_copy',
    0x00A58E: 'cart_peek_copy',
    0x00A5BF: 'pct_loop',
    0x00A61A: 'dcis_title_loop',
    # ---- trainer_get_entry
    0x0097E3: 'tge_in_page4',
    0x0097FA: 'tge_in_page3',
    0x009811: 'tge_in_page2',
    0x009826: 'tge_in_main',
    0x009828: 'tge_read',
    0x00983E: 'tge_exit',
    # ---- trainer_count
    0x009870: 'tcnt_loop',
    0x00987C: 'tcnt_valid',
    0x009886: 'tcnt_next',
    0x009897: 'tcnt_next_page',
    0x0098AB: 'tcnt_done',
    0x0098B9: 'tcnt_empty',
    0x0098BF: 'tcnt_exit',
    # ---- cheat_list_find
    0x009947: 'clf_loop',
    0x009958: 'clf_next',
    0x00996E: 'clf_found',
    0x009973: 'clf_exit',
    # ---- cheat_list_find_free
    0x0099A8: 'clff_loop',
    0x0099C0: 'clff_next',
    0x0099D6: 'clff_exit',
    # ---- print_cheat_desc
    0x009A15: 'pcd_skip_mask',
    0x009A23: 'pcd_mask_end',
    0x009A2C: 'pcd_mask_found',
    0x009A2F: 'pcd_char_loop',
    0x009A44: 'pcd_word',
    0x009A61: 'pcd_skip_word',
    0x009A6D: 'pcd_word_end',
    0x009A74: 'pcd_print_word',
    0x009A8F: 'pcd_exit',
    # ---- cheat_in_list
    0x009AC6: 'cil_loop',
    0x009AD8: 'cil_skip_lo',
    0x009ADA: 'cil_next',
    0x009AE6: 'cil_found',
    0x009AEE: 'cil_absent',
    0x009AF4: 'cil_exit',
    # ---- db_get_game_cheat
    0x009B31: 'dgc_walk',
    0x009B42: 'dgc_no_game',
    0x009B45: 'dgc_game_found',
    0x009B51: 'dgc_skip_name',
    0x009B5F: 'dgc_name_end',
    0x009B9B: 'dgc_copy',
    0x009BB2: 'dgc_err_no_game',
    0x009BBA: 'dgc_err_range',
    0x009BC2: 'dgc_exit',
    # ---- db_get_cheat_count
    0x009BFA: 'dcc_walk',
    0x009C0B: 'dcc_no_game',
    0x009C0E: 'dcc_game_found',
    0x009C1A: 'dcc_skip_name',
    0x009C28: 'dcc_name_end',
    0x009C36: 'dcc_exit',
    # ---- db_get_game_name
    0x009C6D: 'dgn_walk',
    0x009C7E: 'dgn_end_of_db',
    0x009C86: 'dgn_found',
    0x009C94: 'dgn_exit',
}

# =============================================================================
# Block comments
# =============================================================================
COMMENTS = {
    # ------------------------------------------------------------ count_cheat_groups
    0x00A1ED: 'Resets the three counters then walks the 100 entries at $6300\n'
              'reading the group field: 1 = ON, 2 = A, 3 = B (0 = OFF, ignored).\n'
              'build_cheat_stubs uses the counters to compute the gate jumps.',
    # ------------------------------------------------------------ build_cheat_stubs
    0x00A23C: 'Layout of the stubs generated at $6600 (one slot = STUB_SIZE = 9 bytes;\n'
              'the PAR NMI runs ONE slot per frame, the one at index stub_index):\n'
              '  [0 .. on-1]            one poke stub per group ON entry\n'
              '  [on, on+1]             gate A (18 b): group A inactive -> stub_index = on+a+2\n'
              '  [on+2 .. on+a+1]       one poke stub per group A entry\n'
              '  [on+a+2, on+a+3]       gate B (18 b): group B inactive -> stub_index = 0\n'
              '  [on+a+4 .. ]           one poke stub per group B entry\n'
              '  [last]                 stz stub_index / rts: back to the start of the chain\n'
              'Each poke stub does "lda #val / sta $bbmmll / inc stub_index / rts".\n'
              'An active gate does inc stub_index and falls into its 2nd half (inc / rts):\n'
              'it thus takes two frames. The WRAM patch is replayed in a loop, one entry per frame.',
    0x00A250: 'Pass 1: group ON. Walks the whole $6300 list (ptr_c2).',
    0x00A25A: '? tmp0 = number of entries in the group: written here but never read back.',
    0x00A281: 'Entry selected: copies the 9-byte template to $6600+9n (ptr_c6)...',
    0x00A29D: '... then stores the value and the 24-bit address of the entry in it\n'
              '(the template\'s long sta is in lo, mid, bank order).',
    0x00A2C5: 'Next stub, next entry.',
    0x00A2DF: 'Gate A: copies the 18-byte template and writes the index of the stub\n'
              'to run if group A is inactive (on + a + 2, the gate itself\n'
              'taking 2 slots).',
    0x00A311: 'Pass 2: group A (same code as pass 1).',
    0x00A342: 'Poke stub for a group A entry.',
    0x00A3A0: 'Gate B: 18-byte template, no patching (if B inactive, back to 0).',
    0x00A3C4: 'Pass 3: group B.',
    0x00A3F5: 'Poke stub for a group B entry.',
    0x00A453: 'Final stub "stz stub_index / rts": the chain restarts at stub 0.',
    # ------------------------------------------------------------ templates
    0x00A469: 'Poke template body (copied as 9 bytes, without the preceding sep #$20);\n'
              'build_cheat_stubs replaces the value (+1) and the address (+3..+5).',
    0x00A472: 'Group A inactive: jump straight to gate B. The lda operand\n'
              '(byte +5) is patched at generation time.',
    0x00A47B: '2nd half of the gate (next slot): simply moves on to the next stub.',
    0x00A484: 'Group B inactive: back to the start of the stub chain.',
    # ------------------------------------------------------------ trainer_clear
    0x00A49D: 'The incremental trainer scan will restart at the start of WRAM ($7E:0000).',
    0x00A4A7: 'Zeroes all [bank,hi,lo,val] entries: $00:7800-7FFF, then\n'
              '$02:6000-7FFF, $04:6000-7FFF, $06:6000-7FFF (SRAM pages, bank += 2).',
    0x00A4BA: 'End of page: moves to the next SRAM page at $6000; stops after bank $06.',
    # ------------------------------------------------------------ read_cart_header
    0x00A4EA: 'Copies the cart_peek block (ROM $A577, right after the replacement text)\n'
              'to WRAM $7E:8000: the BIOS must run outside the EPROM while\n'
              'Control A bit 4 makes the game ROM visible in its place.',
    0x00A50E: 'Copies the game header $00:FFC0-FFFE into cart_header ($6A00).',
    0x00A512: 'Saves the game\'s native NMI vector: the PAR NMI chains to it via jmp ($6180).',
    0x00A51F: 'Checks that the first 16 title characters are within $20..$7A;\n'
              'otherwise the title is replaced by "UNPRINTABLE TEXT".',
    0x00A536: 'No cartridge if the emulation RESET vector ($FFFC) reads 0\n'
              '(? bus reads 0 with no cartridge) -> "NO CARTRIDGE FOUND" in the caller.',
    0x00A551: 'Copies the 17 bytes of replacement text over the title, then\n'
              'joins the RESET vector test.',
    # ------------------------------------------------------------ cart_peek (relocated block)
    0x00A577: 'Runs from WRAM $7E:8000: while Control A = $10, the BIOS EPROM\n'
              'is replaced by the game ROM over the whole /ROMSEL range.',
    0x00A581: 'trace_id = 2 (written as absolute $619F, equivalent here to z:trace_id)',
    0x00A59A: 'Restores the BIOS EPROM before returning (rtl to the code in ROM).',
    # ------------------------------------------------------------ print_cart_title
    0x00A5AD: 'Prints the 16 title characters copied to $6A00 (put_char keeps only the low byte).',
    # ------------------------------------------------------------ dead_cart_info_screen
    0x00A5D7: 'Dead code: cartridge details screen. Each line prints the native\n'
              'and emulation words of a vector (column 6), then its label\n'
              '(column $10). set_text_pos takes A = column<<8 | row.\n'
              'The labels are the strings following the rts (no label possible).',
    0x00A62D: 'COP vectors ($FFE4 / $FFF4), label "CO-PROCESSOR" (sic).',
    0x00A662: 'BRK vectors ($FFE6 / $FFF6).',
    0x00A697: 'ABORT vectors ($FFE8 / $FFF8).',
    0x00A6CC: 'NMI vectors ($FFEA / $FFFA).',
    0x00A701: '"RESET" vectors ($FFEC unused / $FFFC).',
    0x00A736: 'IRQ vectors ($FFEE / $FFFE).',
    0x00A76B: 'Byte $FFD6: cartridge type / special chip.',
    0x00A798: 'Byte $FFD9: country.',
    0x00A7C5: 'Byte $FFDB: version (displayed + 1).',
    # ------------------------------------------------------------ cheat_list_store
    0x00975E: 'Address of entry number tmp0: $6300 + 7 x n (7n computed as 8n - n).',
    0x009780: 'Writes the code [bank,mid,lo,val] from code_buf, the description tmp1\n'
              '(stored big-endian, hence the xba) and the group tmp2.',
    # ------------------------------------------------------------ trainer_get_entry
    0x0097BF: 'Selects the trainer table page from the index (in 4-byte entries):\n'
              '  [0, $2BC)        $00:7800\n'
              '  [$2BC, $AB8)     $02:6000\n'
              '  [$AB8, $12B4)    $04:6000\n'
              '  [$12B4, $1AB0)   $06:6000\n'
              '  beyond           nothing (code_buf unchanged)\n'
              '? Inconsistency: the NMI and trainer_count store $1FD entries in $7800-$7FF0\n'
              '(and $7FD per $6000 page), but the 1st page threshold is 700 = CHEAT_COUNT\n'
              'x CHEAT_SIZE (copy-paste?): indexes 509..699 would land in $00:8000-82EF\n'
              '(EPROM) and the following pages are shifted. Harmless as long as the trainer\n'
              'screen does not show indexes >= 509 (the table is compacted at the start by\n'
              'nmi_trainer_compact).',
    0x009828: 'Reads the [bank,hi,lo,val] entry into code_buf (PAR code format).',
    # ------------------------------------------------------------ trainer_count
    0x00985F: 'Counts entries whose bank is $7E/$7F (the others are free),\n'
              'walking $00:7800-7FF0 then $02/$04/$06:6000-7FF0, like the NMI.',
    0x0098AB: 'result = 1 if no valid entry, 0 otherwise.',
    # ------------------------------------------------------------ cheat_list_load
    0x0098EA: 'Address of entry number cheat_index: $6300 + 7 x n, then copies the\n'
              '7 bytes [bank,mid,lo,val,desc_hi,desc_lo,group] into code_buf.',
    # ------------------------------------------------------------ cheat_list_find
    0x009944: 'Compares the first 4 bytes [bank,mid,lo,val] of each entry with\n'
              'code_buf (two 16-bit words); result = index, or $FF if absent.\n'
              'The value is part of the key: same address + other value = other code.',
    # ------------------------------------------------------------ cheat_list_find_free
    0x0099A5: 'An empty entry holds the pseudo-code 7E000000 (bank $7E, mid/lo/val zero).',
    # ------------------------------------------------------------ print_cheat_desc
    0x009A00: 'The description number is stored big-endian at code_buf+4: xba.\n'
              'Skips n zero-terminated strings in the mask table (bank 2).',
    0x009A2C: 'Prints the mask: byte < $80 = character, 0 = end,\n'
              'byte >= $80 = dictionary word number (byte & $7F), followed by a space.',
    0x009A44: 'Dictionary word: skips (byte & $7F) strings in cheat_desc_words.',
    0x009A74: 'Prints the word, a space, and resumes the mask.',
    # ------------------------------------------------------------ cheat_in_list
    0x009AC3: 'Same comparison as cheat_list_find (4 bytes, value included), but\n'
              'with Y as offset into the list; result = 1 if present, 0 otherwise.',
    # ------------------------------------------------------------ db_get_game_cheat
    0x009B1D: 'Database walk (bank 2): each game starts with its 16-bit size\n'
              '(skip to the next one). Advances db_game_index games; a zero size\n'
              '(end of database) met along the way gives result = 1.\n'
              'NB: the size of the game reached is not tested. An index = number of games\n'
              'thus lands on the end marker, whose remainder ("ZOOL", 2 codes)\n'
              'is read as one more game.',
    0x009B45: 'Skips the size (2 b) and the 1st character of the name, then the rest of the name\n'
              'up to the terminating 0.',
    0x009B5F: 'Next byte = number of codes for the game: cheat_index must be < nb (otherwise result = 2).',
    0x009B70: 'Skips nb, then cheat_index x DB_CODE_SIZE (6n = 4n + 2n) bytes.',
    0x009B95: 'Copies [bank,mid,lo,val,desc_hi,desc_lo] into code_buf, group = 0 (OFF).',
    # ------------------------------------------------------------ db_get_cheat_count
    0x009BE6: 'Same walk as db_get_game_cheat; returns the game\'s number of codes\n'
              'in code_buf (word). If the end of database is reached, neither code_buf nor result\n'
              'is modified.',
    # ------------------------------------------------------------ db_get_game_name
    0x009C57: 'Same walk; code_buf = long pointer to the name (size + 2).\n'
              'result = 1 if the end of database is passed. Since the game reached is not\n'
              'checked, the game list also shows the leftover "ZOOL" placed after\n'
              'the end marker (U: index 211, G: index 206).',
    # ------------------------------------------------------------ game genie
    0x00A870: 'Game Genie code entered in code_buf: 8 hex digits n0..n7\n'
              '(n0 = high nibble of code_buf). Each digit is first translated by\n'
              'gg_digit_table (GG alphabet DF4709156BC8A23E). After translation:\n'
              '  n2 n3 n4 n5 n6 n7 = ijkl qrst opab cduv wxef ghmn\n'
              'the PAR address is abcdefgh ijklmnop qrstuvwx and the value n0n1.\n'
              'B (high byte of C) is set to 0: gg_*_nibble index via tax with 16-bit X.',
    0x00A877: 'Bank = abcd efgh: abcd taken from n4/n5, efgh from n6/n7.',
    0x00A89A: 'Middle byte = ijkl (n2) mn (n7 bits 1-0) op (n4 bits 3-2).',
    0x00A8DA: 'Low byte = qrst (n3) uv (n5 bits 1-0) wx (n6 bits 3-2).',
    0x00A91A: 'Value = n0 n1 (not scrambled, only translated).',
    0x00A93E: 'result = (high GG digit of code_buf[tmp0] & 3) << 2\n'
              '       | (low GG digit of code_buf[tmp1] >> 2) & 3',
}

# =============================================================================
# End-of-line comments
# =============================================================================
EOL = {
    # count_cheat_groups
    0x00A1E8: 'debug trace',
    # build_cheat_stubs
    0x00A2F1: 'A in 16 bits: copy by overlapping words (1 extra byte, overwritten later)',
    0x00A2F9: 'gate A lda # operand',
    0x00A303: '+2: the two slots',
    0x00A304: 'of gate A itself',
    0x00A3B2: 'same as gate A: copy by overlapping words',
    0x00A458: 'stz',
    0x00A45D: 'stub_index',
    0x00A462: 'rts',
    # templates
    0x00A469: 'value (byte +1)',
    0x00A46B: 'address lo/mid/bank (bytes +3..+5)',
    0x00A46F: 'move to the next stub on the next frame',
    0x00A476: 'index of the 1st stub after group A (patched)',
    # trainer_clear
    0x00A4A2: 'bank $7E',
    0x00A4C2: 'next SRAM bank (02, 04, 06)',
    0x00A4C7: 'after page $06',
    # read_cart_header
    0x00A4FA: 'cart_peek ROM source (follows the text)',
    0x00A514: 'native NMI vector ($FFEA)',
    0x00A528: 'character < space',
    0x00A52C: 'character > "z"',
    0x00A53E: 'emulation RESET vector ($FFFC)',
    0x00A579: 'game ROM visible in place of the EPROM',
    0x00A59A: 'BIOS EPROM visible again',
    # dead_cart_info_screen
    0x00A5E9: '"GAME DETAILS"',
    0x00A651: '"CO-PROCESSOR"',
    0x00A686: '"BRK VECTOR"',
    0x00A6BB: '"ABORT VECTOR"',
    0x00A6F0: '"NMI VECTOR"',
    0x00A725: '"RESET VECTOR"',
    0x00A75A: '"IRQ VECTOR"',
    0x00A787: '"CUSTOM CHIP"',
    0x00A7B4: '"COUNTRY"',
    0x00A7E2: '"VERSION NO"',
    0x00A7D2: 'version + 1',
    # cheat_list_store
    0x009790: 'description stored big-endian',
    # trainer_get_entry
    0x009826: 'empty branch (leftover of a removed case?)',
    0x00982A: 'x TRAINER_ENTRY_SIZE',
    # trainer_count
    0x009874: 'WRAM bank $7F',
    0x009878: 'WRAM bank $7E',
    0x00989A: 'next SRAM bank (02, 04, 06)',
    0x00989F: 'after page $06',
    # cheat_list_find / find_free
    0x009968: 'absent',
    0x0099AD: 'bank $7E, mid $00',
    0x0099B4: 'lo $00, value $00',
    0x0099D2: 'list full',
    # print_cheat_desc
    0x009A04: 'description number (big-endian -> little-endian)',
    0x009A33: 'byte >= $80: dictionary word',
    0x009A57: 'useless (overwritten immediately)',
    # cheat_in_list
    0x009ADF: 'end of list',
    # db_get_game_cheat
    0x009B45: 'useless',
    0x009B65: 'useless',
    0x009B88: 'duplicate',
    0x009C0E: 'useless',
    0x009B49: 'skip the size...',
    0x009B4D: '... and the 1st character of the name',
    0x009B69: 'nb - 1 < cheat_index: out of range',
    0x009BA8: 'group OFF',
    0x009BAC: 'ok',
    0x009BB4: 'no game (end of database)',
    0x009BBC: 'code index out of range',
    # db_get_game_name
    0x009C63: 'name pointer bank',
    0x009C8A: 'skip the size: start of name',
    # game genie
    0x00A872: 'B = 0: tax in gg_*_nibble will give a clean index',
    0x00A88D: 'useless (reloaded immediately)',
    0x00A96A: 'useless: tax overwrites X (B:A in 16 bits)',
    0x00A979: 'useless: tax overwrites X (B:A in 16 bits)',
    0x00A962: 'tmp1 overwritten (harmless)',
    0x00A324: '? unused (cf. pass 1)',
    0x00A3D7: '? unused (cf. pass 1)',
}

# =============================================================================
# Symbolic operands
# =============================================================================
OPERANDS = {
    # ---- count_cheat_groups
    0x00A1FE: '#^cheat_list',
    0x00A205: '#CHEAT_GROUP',
    0x00A20A: '#GROUP_ON',
    0x00A212: '#GROUP_A',
    0x00A21A: '#GROUP_B',
    0x00A225: '#CHEAT_SIZE',
    # ---- build_cheat_stubs
    0x00A24B: '#^cheat_stubs',
    0x00A255: '#^cheat_list',
    0x00A2E1: '#stub_tpl_gate_a',
    0x00A2E6: '#^stub_tpl_gate_a',
    0x00A2EB: '#CHEATS_GATE_SIZE',
    0x00A2F9: '#CHEATS_GATE_SKIP',
    0x00A30C: '#CHEATS_GATE_SIZE',
    0x00A316: '#^cheat_list',
    0x00A3A2: '#stub_tpl_gate_b',
    0x00A3A7: '#^stub_tpl_gate_b',
    0x00A3AC: '#CHEATS_GATE_SIZE',
    0x00A3BF: '#CHEATS_GATE_SIZE',
    0x00A3C9: '#^cheat_list',
    0x00A458: '#CHEATS_OP_STZ_DP',
    0x00A45D: '#stub_index',
    0x00A462: '#CHEATS_OP_RTS',
    # ---- trainer_clear
    0x00A4AC: '#^trainer_table',
    0x00A4B3: '#CHEATS_TRN_CLR_LIMIT',
    0x00A4BA: '#.loword(trainer_page2)',
    0x00A4C7: '#^trainer_page4+2',
    0x00A4D9: '#TRAINER_ENTRY_SIZE',
    # ---- read_cart_header
    0x00A4ED: '#CHEATS_PEEK_SIZE',
    0x00A4F0: '#.loword(cart_peek)',
    0x00A4F5: '#^cart_peek',
    0x00A4FA: '#cart_peek_src',
    0x00A4FF: '#^txt_unprintable',
    0x00A50E: 'f:cart_peek',
    0x00A514: '#CHEATS_HDR_NMI',
    0x00A528: "#' '",
    0x00A52C: "#'z'+1",
    0x00A531: '#CHEATS_TITLE_LEN',
    0x00A53E: '#CHEATS_HDR_RESET+CHEATS_HDR_EMU',
    0x00A556: 'f:txt_unprintable,x',
    0x00A55F: '#CHEATS_UNPRINTABLE_LEN',
    # ---- cart_peek
    0x00A579: '#CTRL_A_GAME_ROM',
    0x00A589: '#CHEATS_HDR_COPY_LEN',
    0x00A58E: 'f:CHEATS_GAME_HEADER,x',
    # ---- print_cart_title
    0x00A5B2: '#CHEATS_TITLE_LEN',
    0x00A5B5: '#cart_header',
    0x00A5BA: '#^cart_header',
    0x00A5F8: '#cart_header',
    # ---- dead_cart_info_screen
    0x00A5FD: '#^cart_header',
    0x00A617: '#CHEATS_TITLE_LEN',
    0x00A635: '#CHEATS_HDR_COP',
    0x00A643: '#CHEATS_HDR_COP+CHEATS_HDR_EMU',
    0x00A66A: '#CHEATS_HDR_BRK',
    0x00A678: '#CHEATS_HDR_BRK+CHEATS_HDR_EMU',
    0x00A69F: '#CHEATS_HDR_ABORT',
    0x00A6AD: '#CHEATS_HDR_ABORT+CHEATS_HDR_EMU',
    0x00A6D4: '#CHEATS_HDR_NMI',
    0x00A6E2: '#CHEATS_HDR_NMI+CHEATS_HDR_EMU',
    0x00A709: '#CHEATS_HDR_RESET',
    0x00A717: '#CHEATS_HDR_RESET+CHEATS_HDR_EMU',
    0x00A73E: '#CHEATS_HDR_IRQ',
    0x00A74C: '#CHEATS_HDR_IRQ+CHEATS_HDR_EMU',
    0x00A773: '#CHEATS_HDR_CHIPSET',
    0x00A7A0: '#CHEATS_HDR_COUNTRY',
    0x00A7CD: '#CHEATS_HDR_VERSION',
    # ---- cheat_list_store
    0x009774: '#^cheat_list',
    0x009784: '#CHEAT_LO',
    0x00978B: '#CHEAT_DESC',
    0x009795: '#CHEAT_GROUP',
    # ---- trainer_get_entry
    0x0097C6: '#^trainer_table',
    0x0097CD: '#CHEATS_TRN_FIRST_P2',
    0x0097D2: '#CHEATS_TRN_FIRST_P3',
    0x0097D7: '#CHEATS_TRN_FIRST_P4',
    0x0097DC: '#CHEATS_TRN_INDEX_END',
    0x0097E3: '#.loword(trainer_page4)',
    0x0097EB: '#^trainer_page4',
    0x0097F3: '#CHEATS_TRN_FIRST_P4',
    0x0097FA: '#.loword(trainer_page3)',
    0x009802: '#^trainer_page3',
    0x00980A: '#CHEATS_TRN_FIRST_P3',
    0x009811: '#.loword(trainer_page2)',
    0x009819: '#^trainer_page2',
    0x009821: '#CHEATS_TRN_FIRST_P2',
    # ---- trainer_count
    0x009866: '#^trainer_table',
    0x00988A: '#CHEATS_TRN_LAST',
    0x009890: '#TRAINER_ENTRY_SIZE',
    0x00989F: '#^trainer_page4+2',
    0x0098A4: '#.loword(trainer_page2)',
    # ---- cheat_list_load
    0x0098E5: '#^cheat_list',
    0x009902: '#CHEAT_LO',
    0x009909: '#CHEAT_DESC',
    0x009910: '#CHEAT_GROUP',
    # ---- cheat_list_find
    0x00993F: '#^cheat_list',
    0x009947: '#CHEAT_LO',
    0x00995B: '#CHEAT_SIZE',
    0x009961: '#CHEAT_COUNT',
    # ---- cheat_list_find_free
    0x0099A0: '#^cheat_list',
    0x0099A8: '#CHEAT_LO',
    0x0099C5: '#CHEAT_SIZE',
    0x0099CB: '#CHEAT_COUNT',
    # ---- print_cheat_desc
    0x009A0B: '#^cheat_desc_masks',
    0x009A52: '#^cheat_desc_words',
    0x009A81: "#' '",
    # ---- cheat_in_list
    0x009ABE: '#^cheat_list',
    0x009ADF: '#CHEAT_COUNT*CHEAT_SIZE',
    # ---- db_get_game_cheat / db_get_cheat_count / db_get_game_name
    0x009B1F: '#.loword(cheat_db)',
    0x009B24: '#^cheat_db',
    0x009BA1: '#DB_CODE_SIZE',
    0x009BE8: '#.loword(cheat_db)',
    0x009BED: '#^cheat_db',
    0x009C59: '#.loword(cheat_db)',
    0x009C5E: '#^cheat_db',
    # ---- game genie
    0x00A985: 'f:gg_digit_table,x',
}

# build_cheat_stubs: the three passes (ON, A, B) share the same code, offset by $C1 and $174.
for _d in (0x000, 0x0C1, 0x174):
    OPERANDS.update({
        0x00A267 + _d: '#CHEAT_GROUP',
        0x00A275 + _d: '#CHEAT_SIZE',
        0x00A283 + _d: '#stub_tpl_poke_body',
        0x00A288 + _d: '#^stub_tpl_poke_body',
        0x00A28D + _d: '#STUB_SIZE',
        0x00A29D + _d: '#CHEAT_VALUE',
        0x00A2A2 + _d: '#CHEATS_STUB_VAL',
        0x00A2A7 + _d: '#CHEAT_BANK',
        0x00A2AC + _d: '#CHEATS_STUB_BANK',
        0x00A2B1 + _d: '#CHEAT_MID',
        0x00A2B6 + _d: '#CHEATS_STUB_MID',
        0x00A2BB + _d: '#CHEAT_LO',
        0x00A2C0 + _d: '#CHEATS_STUB_LO',
        0x00A2CA + _d: '#STUB_SIZE',
        0x00A2D2 + _d: '#CHEAT_SIZE',
    })
OPERANDS[0x00A26C] = '#GROUP_ON'
OPERANDS[0x00A32D] = '#GROUP_A'
OPERANDS[0x00A3E0] = '#GROUP_B'
