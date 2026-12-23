"""Generator of the first ca65 version of the Programmable Universal Adapter v1.0 firmware.

The PUA (Datel, 1994, D.P. Barwin) runs on the same LZ95G72 registers as the PAR MK3.
This script traces the 65C816 code (tools/op65816.py), names labels, DP variables and
operands from the tables below, and writes a complete ca65 tree:

    database.s, boot.s, menu.s, launch.s, menu_engine.s, slots.s, video.s, data.s
(pua.inc, header.s and pua.cfg were written by hand)

The source in pua/src is maintained by hand: this script refuses to write there and
needs --out DIR (e.g. to compare a fresh regeneration with the hand-edited tree).

Usage: python pua_emit.py --out DIR [--bin PUA.bin]
"""
import os, re, sys, collections
from op65816 import OPS, size, ENDS, BRANCHES

HERE = os.path.dirname(os.path.abspath(__file__))
WORK = os.path.normpath(os.path.join(HERE, '..'))
DEFAULT_BIN = os.path.join(WORK, '..', 'REF1080-SNES-Pro-Action-Replay-Mk3',
                           'Programmable Universal Adapter v1.0.bin')

# ============================================================== trace
# (address, m8, x8): RESET, the menu handler table, the trampoline and the dead code.
SEEDS = [(0xE000, 1, 1)] + [(a, 0, 0) for a in (
    0xE449, 0xEA6A, 0xE46F, 0xE48D, 0xE4AB, 0xE4C9, 0xE4E7, 0xE505, 0xE523, 0xEAB4,
    0xEE51, 0xEE78, 0xE669, 0xE853)] + [(a, 1, 1) for a in (
    0xEAC1, 0xEAC3, 0xEAC5, 0xEAD0, 0xEADC, 0xEB09, 0xECBD, 0xEDD5, 0xEDF4, 0xEE13, 0xEE32,
    0xEFAF, 0xEFD4, 0xE2C8)]


def off(pc):
    """CPU address -> file offset (bank 0 EPROM, or its copy at $7E:E000-FFFF)."""
    a = pc & 0xFFFF
    if a >= 0x8000 and (pc >> 16) in (0x00, 0x7E):
        return a - 0x8000
    return None


class Trace:
    def __init__(self, rom):
        self.rom = rom
        self.K = bytearray(0x8000)
        self.ST = {}          # offset -> [size, {(m, x)}, pc]
        for e, m, x in SEEDS:
            self.trace(e, bool(m), bool(x))

    def trace(self, entry, m, x):
        rom, K = self.rom, self.K
        work = [(entry, m, x, ())]
        while work:
            pc, m, x, stack = work.pop()
            while True:
                o = off(pc)
                if o is None:
                    break                       # jml $000164: trampoline (seeded separately)
                if K[o] == 1:
                    if (m, x) in self.ST[o][1]:
                        break
                    self.ST[o][1].add((m, x))
                    assert self.ST[o][0] == size(rom[o], m, x), f'size conflict at ${pc:06X}'
                elif K[o]:
                    raise SystemExit(f'${pc:06X} falls inside an instruction')
                op = rom[o]
                mn, mode = OPS[op]
                n = size(op, m, x)
                if K[o] != 1:
                    K[o] = 1
                    K[o + 1:o + n] = bytes([2]) * (n - 1)
                    self.ST[o] = [n, {(m, x)}, pc]
                arg = int.from_bytes(rom[o + 1:o + n], 'little')
                nxt = pc + n
                if mn == 'rep':
                    m, x = m and not arg & 0x20, x and not arg & 0x10
                elif mn == 'sep':
                    m, x = m or bool(arg & 0x20), x or bool(arg & 0x10)
                elif mn == 'php':
                    stack = stack + ((m, x),)
                elif mn == 'plp' and stack:
                    (m, x), stack = stack[-1], stack[:-1]
                tgt = None
                if mn in BRANCHES:
                    rel = arg - (0x100 if arg & 0x80 else 0)
                    tgt = (pc & 0xFF0000) | ((nxt + rel) & 0xFFFF)
                elif mn in ('jsr', 'jmp') and mode == 'abs':
                    tgt = (pc & 0xFF0000) | arg
                elif mn in ('jsl', 'jml') and mode == 'long':
                    tgt = arg
                if tgt is not None:
                    work.append((tgt, m, x, () if mn in ('jsr', 'jsl') else stack))
                if mn in ENDS:
                    break
                pc = nxt


# ============================================================== names
LABELS = {
    0xE000: 'reset', 0xE032: 'reset_copy_loop', 0xE046: 'boot_wram', 0xE058: 'boot_header_loop',
    0xE075: 'boot_checksum_loop', 0xE08B: 'boot_rom', 0xE146: 'boot_clear_slots_loop',
    0xE18E: 'boot_ntsc_console', 0xE192: 'boot_region_done', 0xE1B1: 'boot_not_r',
    0xE1B9: 'boot_auto', 0xE1BC: 'credits_screen', 0xE21D: 'credits_sum1_loop',
    0xE248: 'credits_sum2_loop', 0xE268: 'credits_wait_b', 0xE279: 'auto_launch',
    0xE27C: 'manual_menu', 0xE292: 'menu_redraw', 0xE2AC: 'menu_title_pal',
    0xE2B4: 'menu_title_done', 0xE2C8: 'dead_menu_hang', 0xE2CA: 'init_bg_mode',
    0xE2F0: 'txt_use_jap_usa', 0xE306: 'txt_use_uk_euro', 0xE31C: 'main_menu',
    0xE449: 'mh_cartridge_type', 0xE459: 'mh_cart_toggle', 0xE468: 'mh_cart_set_ntsc',
    0xE46F: 'mh_access_code_1', 0xE48D: 'mh_access_code_2', 0xE4AB: 'mh_access_code_3',
    0xE4C9: 'mh_access_code_4', 0xE4E7: 'mh_access_code_5', 0xE505: 'mh_access_code_6',
    0xE523: 'mh_access_code_7', 0xE541: 'code_editor', 0xE544: 'code_editor_release',
    0xE55A: 'edit_code', 0xE59D: 'edit_code_redraw', 0xE607: 'edit_code_wait_key',
    0xE619: 'edit_code_not_x', 0xE62D: 'edit_code_left_store', 0xE634: 'edit_code_not_y',
    0xE648: 'edit_code_right_store', 0xE64F: 'edit_code_not_a', 0xE669: 'dead_edit_code_close',
    0xE66C: 'edit_code_next_store', 0xE673: 'edit_code_not_b', 0xE693: 'edit_code_not_up',
    0xE6B3: 'edit_code_not_down', 0xE6D3: 'edit_code_not_left', 0xE6F3: 'edit_code_delay',
    0xE6F7: 'edit_code_delay_loop', 0xE702: 'code_editor_close', 0xE771: 'enter_digit',
    0xE792: 'enter_digit_row0', 0xE793: 'enter_digit_value', 0xE7B5: 'enter_digit_low',
    0xE7C2: 'enter_digit_done', 0xE7C3: 'txt_keypad_rule', 0xE7D7: 'txt_keypad_row0',
    0xE7E7: 'txt_keypad_row1', 0xE7F7: 'show_header_info', 0xE80F: 'show_header_title_loop',
    0xE827: 'show_header_hex_loop', 0xE853: 'dead_show_header_tail', 0xE856: 'wait_b_button',
    0xE866: 'db_lookup', 0xE870: 'db_record', 0xE878: 'db_compare_title', 0xE897: 'db_next_record',
    0xE8B4: 'db_check_end', 0xE8C7: 'db_continue', 0xE8CA: 'apply_record',
    0xE8DB: 'apply_entry', 0xE90F: 'apply_rom_patch', 0xE92A: 'apply_force_ntsc',
    0xE931: 'apply_force_pal', 0xE938: 'apply_unused', 0xE939: 'apply_skip_entry',
    0xE93D: 'apply_next_entry', 0xE946: 'apply_fill_loop', 0xE94F: 'apply_injection',
    0xE9BF: 'inject_copy_loop', 0xE9E5: 'inject_skip_loop', 0xE9FC: 'inject_more_entries',
    0xEA06: 'toggle_video_mode', 0xEA15: 'toggle_set_ntsc', 0xEA19: 'toggle_done',
    0xEA1B: 'mosaic_fade_in', 0xEA23: 'mosaic_in_loop', 0xEA40: 'mosaic_in_done',
    0xEA44: 'mosaic_fade_out', 0xEA4C: 'mosaic_out_loop', 0xEA66: 'mosaic_out_done',
    0xEA6A: 'launch_game', 0xEAB4: 'launch_tramp', 0xEABE: 'launch_tramp_jmp_reset',
    0xEAC1: 'launch_tramp_retry', 0xEAC3: 'launch_tramp_hang', 0xEAC5: 'dead_backdrop_hang',
    0xEACE: 'dead_hang', 0xEAD0: 'dead_flash_screen', 0xEADC: 'dead_bcd_neighbours',
    0xEB09: 'bcd_to_binary', 0xEB21: 'copy_launch_tramp', 0xEB33: 'copy_tramp_loop',
    0xEB3D: 'menu_run', 0xEBA3: 'menu_wait_release', 0xEBB9: 'menu_loop', 0xEBD7: 'menu_delay_loop',
    0xEBDE: 'menu_read_pad', 0xEBFD: 'menu_up_store', 0xEC04: 'menu_not_up',
    0xEC18: 'menu_down_store', 0xEC1E: 'menu_not_down', 0xEC5E: 'menu_no_key',
    0xEC61: 'menu_moved', 0xEC8B: 'txt_menu_bar', 0xECA4: 'txt_blank_line',
    0xECBD: 'dead_copy_bank0', 0xECC3: 'dead_copy_bank0_loop', 0xECD1: 'clear_launch_flag',
    0xECDA: 'program_slots', 0xECEF: 'prog_check_slot', 0xED02: 'prog_check_zero',
    0xED0D: 'prog_disable_slot', 0xED11: 'prog_disable_loop', 0xED1A: 'prog_next_slot',
    0xEDD5: 'dead_bg1_vofs_add8', 0xEDF4: 'dead_bg1_vofs_sub8', 0xEE13: 'dead_bg2_vofs_add8',
    0xEE32: 'dead_bg2_vofs_sub8', 0xEE51: 'dead_get_code_digit', 0xEE62: 'dead_get_digit_loop',
    0xEE75: 'dead_get_digit_done', 0xEE78: 'dead_set_code_digit', 0xEE8F: 'dead_set_digit_loop',
    0xEEB2: 'dead_set_digit_merge', 0xEEC9: 'wait_vblank', 0xEECC: 'wait_vblank_end',
    0xEED1: 'wait_vblank_start', 0xEED8: 'read_joypad', 0xEEDD: 'read_joypad_delay',
    0xEEFD: 'read_joypad_done', 0xEEFF: 'load_palette', 0xEF0E: 'load_palette_loop',
    0xEF1C: 'clear_bg1', 0xEF4A: 'clear_bg1_loop1', 0xEF59: 'clear_bg1_loop2',
    0xEF61: 'reset_bg2_scroll', 0xEF7E: 'clear_bg2', 0xEF98: 'clear_bg2_loop1',
    0xEFA7: 'clear_bg2_loop2', 0xEFAF: 'dead_tile_test', 0xEFC4: 'dead_tile_test_loop',
    0xEFD2: 'dead_tile_test_hang', 0xEFD4: 'dead_tile_test_tail', 0xEFD6: 'upload_font',
    0xEFDC: 'upload_font_glyph', 0xEFDF: 'upload_font_planes01', 0xEFF6: 'upload_font_planes23',
    0xF003: 'print_string', 0xF011: 'print_string_loop', 0xF021: 'print_string_char',
    0xF027: 'print_string_done', 0xF02C: 'set_text_pos', 0xF04C: 'set_text_pos_add',
    0xF051: 'set_text_pos_wait', 0xF05B: 'put_char', 0xF06E: 'put_char_not_wait',
    0xF07E: 'put_char_not_white', 0xF08E: 'put_char_not_red', 0xF09E: 'put_char_not_green',
    0xF0AE: 'put_char_not_violet', 0xF0BE: 'put_char_not_dkgreen', 0xF0D2: 'put_char_not_cr',
    0xF0E2: 'put_char_lf_set', 0xF0EE: 'put_char_not_lf', 0xF0FE: 'put_char_up_set',
    0xF10A: 'put_char_glyph', 0xF11C: 'put_char_wram_map', 0xF123: 'put_char_write',
    0xF13B: 'put_char_store_col', 0xF13D: 'put_char_done', 0xF13F: 'char_map',
    0xF23F: 'print_hex16', 0xF24D: 'print_hex8', 0xF25E: 'print_hex_digit',
    0xF26C: 'print_hex_digit_put', 0xF271: 'txt_credits1', 0xF330: 'txt_credits2',
    0xF392: 'txt_credits3', 0xF3EA: 'txt_copyright', 0xF41F: 'font', 0xF6EF: 'palette',
    0xF7F1: 'txt_end_marker',
}

# DP variables (D = $0100): name, address, comment
DPVARS = [
    ('unused_00', 0x00, '[2] Cleared at boot, never read'),
    ('str_ptr', 0x02, '[2] print_string: string pointer (bank 0)'),
    ('joy', 0x06, '[2] Joypad 1 OR joypad 2 ($4218 format)'),
    ('tmp_col', 0x0C, '[2] set_text_pos: column'),
    ('text_attr', 0x14, '[2] Tilemap attribute of the next characters (high byte at $15 = palette)'),
    ('backdrop_color', 0x16, '[2] BGR555 colour written to CGRAM 0 by clear_bg1'),
    ('dead_code_lo', 0x18, '[2] Dead code: 32-bit code edited digit by digit (low word)'),
    ('dead_code_hi', 0x1A, '[2] Dead code: 32-bit code (high word)'),
    ('dead_mask_lo', 0x1C, '[2] Dead code: digit mask (low word)'),
    ('dead_mask_hi', 0x1E, '[2] Dead code: digit mask (high word)'),
    ('dead_digit', 0x22, '[2] Dead code: digit number 0..7'),
    ('text_layout', 0x28, '[2] $7777 = 128-cell rows (never set: always 32-cell rows)'),
    ('menu_draw_mode', 0x2A, '[2] MENU_NO_REDRAW ("BD") = menu_run does not redraw the menu'),
    ('saved_rec_ptr', 0x2C, '[2] apply_injection: saved record pointer'),
    ('slot_shadow', 0x2E, '[28] 7 x [bank, mid, lo, value]: comparator image'),
    ('tmp_lo', 0x50, '[2] Temporary (also menu_handler, keypad_pos)'),
    ('text_row', 0x52, 'Text cursor row (0..31)'),
    ('text_col', 0x53, 'Text cursor column'),
    ('tmp_hi', 0x54, '[2] Temporary (also keypad_prev)'),
    ('code_text_pos', 0x56, '[2] Text position of the code being edited'),
    ('bg1_vofs', 0x58, '[2] BG1 vertical scroll (only moved by dead code)'),
    ('bg1_scroll_flag', 0x5A, '[2] Set to $FF by the dead BG1 scroll routines, never read'),
    ('tramp_ptr', 0x60, '[3] Long pointer to tramp_buf (copy of the launch trampoline)'),
    ('tramp_buf', 0x64, '[17] Launch trampoline, run at $00:0164'),
    ('launch_flag', 0x92, 'Cleared at launch, never read'),
    ('font_select', 0x93, 'FONT_IN_WRAM = ASCII->glyph table read from the WRAM copy (never set)'),
    ('warm_magic', 0x94, '[2] LAUNCH_MAGIC ("BW") written at launch, never read'),
    ('unused_9e', 0x9E, '[2] Cleared at launch, never read'),
    ('menu_first', 0xA0, '[2] Text position of the first menu item (also cleared at launch)'),
    ('menu_cursor', 0xA2, '[2] Text position of the selected item'),
    ('menu_bar_pos', 0xA4, '[2] Text position of the drawn selection bar'),
    ('menu_count', 0xA6, '[2] Number of menu items'),
    ('menu_ptr', 0xA8, '[2] Pointer to the menu structure (bank 0)'),
    ('menu_last', 0xAA, '[2] Text position of the last menu item'),
    ('menu_delay', 0xAC, '[2] Frames to wait before reading the joypad again'),
    ('entry_count', 0xAE, '[2] apply_record: entries left (also the credits checksum)'),
    ('game_checksum', 0xB0, '[2] Checksum of the game ROM ($8000-$FFFD of bank 0)'),
    ('digit_value', 0xB4, '[2] Code editor: value of the digit entered'),
    ('digit_index', 0xB6, '[2] Code editor: digit under the cursor (0..7)'),
    ('sum_ptr', 0xB8, '[3] Long pointer: checksum source, injection destination'),
    ('db_ptr', 0xBC, '[3] Long pointer: database record, or slot_shadow entry being edited'),
    ('dead_bin', 0xCC, 'Dead code: dead_bcd_neighbours results ($CC-$D3)'),
    ('dead_bin_m1', 0xCD, ''), ('dead_bin_m2', 0xCE, ''), ('dead_bin_p1', 0xCF, ''),
    ('dead_bcd', 0xD0, ''), ('dead_bcd_m1', 0xD1, ''), ('dead_bcd_m2', 0xD2, ''), ('dead_bcd_p1', 0xD3, ''),
    ('code_bar_pos', 0xD6, '[2] Text position of the selection bar of the edited code'),
    ('hook_addr', 0xE8, '[2] apply_injection: hook address (byte order mid, lo)'),
    ('unused_f4', 0xF4, '[2] Cleared at boot, never read'),
    ('video_mode', 0xF6, 'Control A value at launch: CTRL_A_NTSC or CTRL_A_PAL'),
    ('bg2_vofs', 0xFC, '[2] BG2 vertical scroll'),
    ('bg2_scroll_flag', 0xFD, 'Set to $FF by the dead BG2 scroll routines, never read'),
    ('tilemap_base', 0xFE, '[2] VRAM address of the tilemap written by set_text_pos'),
]
DPNAME = {a: n for n, a, _ in DPVARS}
# context-dependent names of shared DP bytes: (first, last, dp, name)
DPALIAS = [
    (0xE55A, 0xE7C2, 0x50, 'keypad_pos'), (0xE55A, 0xE7C2, 0x54, 'keypad_prev'),
    (0xEC1E, 0xEC5B, 0x50, 'menu_handler'), (0xE20D, 0xE260, 0x50, 'tmp_lo'),
    (0xE20D, 0xE260, 0xAE, 'entry_count'), (0xE94F, 0xE9C8, 0xB8, 'sum_ptr'),
]

ALIASES = '''
; Shared DP bytes: second names used where the meaning differs
menu_handler = tmp_lo\t; [2] menu_run: handler of the chosen item (jmp (DP_BASE+menu_handler))
keypad_pos = tmp_lo\t; [2] Code editor: text position of the keypad cursor
keypad_prev = tmp_hi\t; [2] Code editor: previous keypad cursor position
'''

REGS = {}
for f in ('snes_regs.inc', 'par_regs.inc'):
    for line in open(os.path.join(WORK, 'src', 'include', f)):
        m = re.match(r'(\w+) = \$([0-9A-F]+)', line)
        if m:
            REGS.setdefault(int(m.group(2), 16), m.group(1))
REGS[0x306000] = 'PAR_CTRL_C_MIRROR'
REGS.update({0x7E8000: 'hdr_buf', 0x00FFC0: 'GAME_HEADER'})

# Operand overrides: address -> operand text
OPND = {
    0xE032: 'f:reset,x', 0xE036: 'f:reset + WRAM_MIRROR,x', 0xE03C: '#PUA_CODE_SIZE',
    0xE042: 'f:boot_wram', 0xE048: '#CTRL_A_GAME_ROM', 0xE062: '#GAME_HEADER_SIZE',
    0xE069: '#LOROM_START', 0xE081: '#CTRL_A_BIOS', 0xE087: 'f:boot_rom',
    0xE130: '#COLDATA_BGR', 0xE138: '#NMITIMEN_AUTOJOY',
    0xE14C: '#SLOT_COUNT * SLOT_SIZE + 4', 0xE165: '#BACKDROP_BLACK', 0xE16A: '#VRAM_BG1_MAP',
    0xE175: '#ATTR_WHITE', 0xE184: '#STAT78_PAL', 0xE188: '#CTRL_A_PAL', 0xE18E: '#CTRL_A_NTSC',
    0xE1A0: '#INIDISP_FULL', 0xE1A9: '#JOY_R', 0xE1B1: '#JOY_SELECT', 0xE1BF: '#INIDISP_DARK',
    0xE1C6: '#BACKDROP_BLUE', 0xE1D4: '#TEXT_POS(0, 0)', 0xE1DA: '#txt_credits1',
    0xE1E3: '#txt_credits2', 0xE1EC: '#txt_credits3', 0xE1F5: '#TEXT_POS(19, 17)',
    0xE1FB: '#rom_date', 0xE203: '#INIDISP_FULL', 0xE211: '#LOROM_START',
    0xE228: '#ATTR_GREEN', 0xE22D: '#TEXT_POS(19, 19)', 0xE23C: '#reset',
    0xE253: '#ATTR_GREEN', 0xE258: '#TEXT_POS(24, 19)', 0xE263: '#ATTR_WHITE',
    0xE270: '#JOY_B', 0xE27E: '#INIDISP_DARK', 0xE285: '#BACKDROP_BLUE',
    0xE28D: '#MENU_REDRAW', 0xE294: '#TEXT_POS(6, 6)', 0xE29E: '#CTRL_A_PAL',
    0xE2A4: '#txt_use_jap_usa', 0xE2AE: '#txt_use_uk_euro', 0xE2B6: '#TEXT_POS(0, 24)',
    0xE2BC: '#txt_copyright', 0xE2C2: '#main_menu',
    0xE2CC: '#TM_BG1 | TM_BG2', 0xE2D1: '#VMAIN_INC_HIGH', 0xE2D6: '#>VRAM_BG1_MAP',
    0xE2DB: '#>VRAM_BG2_MAP', 0xE2E0: '#>VRAM_BG2_MAP', 0xE2E5: '#>VRAM_BG2_MAP',
    0xE2EA: '#BGMODE_1',
    0xE44E: '#JOY_A | JOY_X | JOY_L | JOY_R', 0xE451: '#JOY_A | JOY_X | JOY_L | JOY_R',
    0xE45D: '#CTRL_A_PAL', 0xE461: '#CTRL_A_PAL', 0xE468: '#CTRL_A_NTSC',
    0xE54E: '#txt_blank_line',
    0xE563: '#TEXT_POS(KEYPAD_COL, KEYPAD_ROW0)', 0xE569: '#txt_keypad_row0',
    0xE56F: '#TEXT_POS(KEYPAD_COL, KEYPAD_ROW1)', 0xE575: '#txt_keypad_row1',
    0xE57B: '#TEXT_POS(KEYPAD_COL - 1, KEYPAD_ROW0 - 1)', 0xE581: '#txt_keypad_rule',
    0xE587: '#TEXT_POS(KEYPAD_COL - 1, KEYPAD_ROW1 + 1)', 0xE58D: '#txt_keypad_rule',
    0xE593: '#TEXT_POS(KEYPAD_COL, KEYPAD_ROW0)', 0xE5C0: '#VRAM_BG2_MAP', 0xE5C5: '#ATTR_RED',
    0xE5CF: '#txt_blank_line', 0xE5DF: "#'~'", 0xE5EA: "#'~'", 0xE5F5: "#' '",
    0xE5FB: '#VRAM_BG1_MAP', 0xE600: '#ATTR_WHITE', 0xE613: '#JOY_X', 0xE61B: '#JOY_Y',
    0xE62B: '#CODE_DIGITS - 1', 0xE636: '#JOY_A', 0xE642: '#CODE_DIGITS', 0xE651: '#JOY_B',
    0xE660: '#CODE_DIGITS', 0xE675: '#JOY_UP', 0xE67E: '#TEXT_POS(0, 2)',
    0xE685: '#KEYPAD_ROW0', 0xE695: '#JOY_DOWN', 0xE69E: '#TEXT_POS(0, 2)',
    0xE6A5: '#KEYPAD_ROW1 + 1', 0xE6B5: '#JOY_LEFT', 0xE6BE: '#TEXT_POS(2, 0)',
    0xE6C2: '#TEXT_POS($FF, 0)', 0xE6C5: '#TEXT_POS(KEYPAD_COL, 0)', 0xE6D5: '#JOY_RIGHT',
    0xE6DE: '#TEXT_POS(2, 0)', 0xE6E2: '#TEXT_POS($FF, 0)', 0xE6E5: '#TEXT_POS(KEYPAD_COL + 16, 0)',
    0xE6FB: '#KEY_REPEAT_FRAMES',
    0xE707: '#VRAM_BG2_MAP', 0xE70C: '#ATTR_RED', 0xE711: '#TEXT_POS(KEYPAD_COL, KEYPAD_ROW0)',
    0xE717: '#txt_blank_line', 0xE71D: '#TEXT_POS(KEYPAD_COL, KEYPAD_ROW1)', 0xE723: '#txt_blank_line',
    0xE72E: '#txt_blank_line', 0xE734: '#VRAM_BG1_MAP', 0xE739: '#ATTR_WHITE',
    0xE73E: '#TEXT_POS(KEYPAD_COL, KEYPAD_ROW0)', 0xE744: '#txt_blank_line',
    0xE74A: '#TEXT_POS(KEYPAD_COL, KEYPAD_ROW1)', 0xE750: '#txt_blank_line',
    0xE756: '#TEXT_POS(KEYPAD_COL - 1, KEYPAD_ROW0 - 1)', 0xE75C: '#txt_blank_line',
    0xE762: '#TEXT_POS(KEYPAD_COL - 1, KEYPAD_ROW1 + 1)', 0xE768: '#txt_blank_line',
    0xE773: '#TEXT_POS(3, 8)', 0xE77E: '#TEXT_POS(KEYPAD_COL, KEYPAD_ROW0)',
    0xE786: '#$0000', 0xE78D: '#TEXT_POS(8, 0)',
    0xE7FD: '#ATTR_WHITE', 0xE802: '#TEXT_POS(8, 8)', 0xE80F: 'f:hdr_buf,x', 0xE817: '#16',
    0xE81E: '#TEXT_POS(2, 10)', 0xE827: 'f:hdr_buf,x', 0xE82E: "#' '", 0xE835: '#GAME_TITLE_LEN',
    0xE83A: '#TEXT_POS(10, 12)', 0xE860: '#JOY_B',
    0xE86B: '#.loword(game_database)', 0xE878: 'f:hdr_buf,x', 0xE882: '#GAME_TITLE_LEN - 1',
    0xE887: '#REC_CHECKSUM', 0xE89B: '#REC_COUNT', 0xE8A0: '#REC_COUNT_MASK',
    0xE8A6: '#REC_ENTRIES', 0xE8BC: '#GAME_TITLE_LEN - 1',
    0xE8CC: '#REC_COUNT', 0xE8D3: '#REC_ENTRIES', 0xE8DE: '#WRAM_BANK_LO', 0xE8E4: '#WRAM_BANK_HI',
    0xE8EA: '#$FF', 0xE8F1: '#$FF', 0xE8F8: '#$FF', 0xE8FF: '#<PSEUDO_UNUSED',
    0xE905: '#<PSEUDO_PAL', 0xE90B: '#<PSEUDO_NTSC', 0xE92B: '#CTRL_A_NTSC',
    0xE932: '#CTRL_A_PAL', 0xE944: '#$FF', 0xE949: '#SLOT_COUNT * SLOT_SIZE',
    0xE955: '#INJ_HOOK_MID', 0xE962: '#$0001', 0xE96A: '#$0001', 0xE972: '#$0001',
    0xE97A: '#INJ_HOOK_BANK', 0xE987: '#OP_JML', 0xE98B: '#INJ_DEST_BANK',
    0xE99C: '#INJ_DEST_BANK', 0xE9B8: '#INJ_CODE', 0xE9C5: '#INJ_COPY_SIZE',
    0xE9D4: '#REC_COUNT', 0xE9DB: '#INJ_GROUPS', 0xE9E0: '#REC_ENTRIES',
    0xE9FE: '#4 * SLOT_SIZE',
    0xEA0B: '#CTRL_A_PAL', 0xEA0F: '#CTRL_A_PAL', 0xEA15: '#CTRL_A_NTSC',
    0xEA20: '#$0F', 0xEA34: '#MOSAIC_BG1 | MOSAIC_BG2', 0xEA5A: '#MOSAIC_BG1 | MOSAIC_BG2',
    0xEA50: '#$10',
    0xEA9C: '#LAUNCH_MAGIC', 0xEAA9: '#INIDISP_BLANK', 0xEAB0: 'f:launch_tramp',
    0xEAB6: '#CTRL_B_GAME', 0xEABE: '($FFFC)',
    0xEAC8: '#$000F',
    0xEB2B: '#tramp_buf', 0xEB30: '#LAUNCH_TRAMP_SIZE - 2', 0xEB33: 'a:launch_tramp_src,y',
    0xEB42: '#VRAM_BG1_MAP', 0xEB47: '#ATTR_WHITE', 0xEB50: '#MENU_NO_REDRAW',
    0xEB55: '#MENU_TITLE_POS', 0xEB60: '#MENU_FIRST', 0xEB67: '#MENU_COUNT',
    0xEB78: '#MENU_HANDLERS', 0xEB87: '#TEXT_POS(0, 9)', 0xEB93: '#MENU_TITLE_SIZE',
    0xEBAB: '#JOY_B | JOY_Y | JOY_SELECT | JOY_START', 0xEBBC: '#ATTR_RED', 0xEBC1: '#VRAM_BG2_MAP',
    0xEBCD: '#txt_menu_bar', 0xEBDE: '#ATTR_WHITE', 0xEBE3: '#VRAM_BG1_MAP', 0xEBED: '#JOY_UP',
    0xEC06: '#JOY_DOWN', 0xEC20: '#JOY_B | JOY_SELECT | JOY_START', 0xEC2C: '#MENU_HANDLERS',
    0xEC3C: '#ATTR_RED', 0xEC41: '#VRAM_BG2_MAP', 0xEC4B: '#txt_blank_line',
    0xEC51: '#ATTR_WHITE', 0xEC56: '#VRAM_BG1_MAP', 0xEC5B: '(DP_BASE + menu_handler)',
    0xEC64: '#ATTR_RED', 0xEC69: '#VRAM_BG2_MAP', 0xEC73: '#txt_blank_line',
    0xEC79: '#ATTR_WHITE', 0xEC7E: '#VRAM_BG1_MAP', 0xEC83: '#MENU_REPEAT_DELAY',
    0xECC0: '#LOROM_START', 0xECC3: 'f:$000000,x', 0xECC7: 'f:WRAM_MIRROR,x',
    0xECE3: '#DP_BASE + slot_shadow', 0xECF3: '#WRAM_BANK_LO', 0xECF7: '#WRAM_BANK_HI',
    0xED09: '#SLOT_SIZE', 0xED0F: '#$FF', 0xED14: '#SLOT_SIZE', 0xED1F: '#SLOT_SIZE',
    0xED27: '#SLOT_COUNT',
    0xEEDB: '#$FF', 0xEEEE: '#$FF',
    0xEF09: '#$00', 0xEF0E: 'a:palette,x', 0xEF15: '#PALETTE_SIZE',
    0xEF34: '#>VRAM_BG1_MAP', 0xEF44: '#TILEMAP_WORDS / 2', 0xEF47: '#BLANK_TILE',
    0xEF53: '#TILEMAP_WORDS / 2', 0xEF56: '#BLANK_TILE',
    0xEF8B: '#>VRAM_BG2_MAP', 0xEF92: '#TILEMAP_WORDS / 2', 0xEF95: '#BLANK_TILE',
    0xEFA1: '#TILEMAP_WORDS / 2', 0xEFA4: '#BLANK_TILE',
    0xEFB7: '#>VRAM_BG1_MAP', 0xEFBE: '#TILEMAP_WORDS', 0xEFCD: '#INIDISP_FULL',
    0xEFDC: '#8', 0xEFE1: 'a:font,x', 0xEFF0: '#8', 0xEFFC: '#FONT_SIZE',
    0xF016: '#CHARS_PER_FRAME', 0xF045: '#TEXT_LAYOUT_WIDE', 0xF05E: '#TXT_WAIT',
    0xF06E: '#TXT_WHITE', 0xF074: '#ATTR_WHITE', 0xF07E: '#TXT_RED', 0xF084: '#ATTR_RED',
    0xF08E: '#TXT_GREEN', 0xF094: '#ATTR_GREEN', 0xF09E: '#TXT_VIOLET', 0xF0A4: '#ATTR_VIOLET',
    0xF0AE: '#TXT_DKGREEN', 0xF0B4: '#ATTR_DKGREEN', 0xF0BE: '#TXT_CR', 0xF0D2: '#TXT_LF',
    0xF0DA: '#TEXT_ROWS', 0xF0EE: '#TXT_UP', 0xF0FA: '#TEXT_ROWS - 1', 0xF10E: '#FONT_IN_WRAM',
    0xF114: 'f:char_map,x', 0xF11E: 'f:char_map + WRAM_MIRROR,x', 0xF133: '#TEXT_COLUMNS + 1',
    0xF264: "#'0'", 0xF266: "#'9' + 1", 0xF26A: "#'A' - '9' - 2",
    0xEFC1: '#$00ED',
}

for _n in range(7):
    _b = 0xE46F + 0x1E * _n
    OPND.update({_b + 2: '#MENU_NO_REDRAW', _b + 7: f'#DP_BASE + slot_shadow + {_n} * SLOT_SIZE',
                 _b + 0xC: '#$0000', _b + 0x11: f'#TEXT_POS(12, {11 + _n})',
                 _b + 0x16: f'#TEXT_POS(3, {11 + _n})'})

OPND.update({0xE016: '#INIDISP_BLANK', 0xE024: '#DP_BASE', 0xE028: '#STACK_TOP',
             0xEB9D: '#INIDISP_FULL'})

# routine headers: address -> description
HEADERS = {
    0xE000: 'RESET (emulation mode): NMI, DMA and APU ports silenced, screen off, native mode, '
            'D = $0100, S = $00FF; copies $E000-$FFFF to $7E:E000 and continues there',
    0xE046: 'Runs from the WRAM copy: Control A = $10 (game ROM visible), game header copied to '
            'hdr_buf, game ROM summed into game_checksum, then Control A = 0 and back to the EPROM',
    0xE08B: 'PPU registers cleared, BG mode 1, joypad auto-read, slot_shadow cleared, font, palette, '
            'region from $213F bit 4 (video_mode), then dispatch on the buttons held: '
            'R = credits, Select = manual menu, otherwise automatic launch',
    0xE1BC: 'R held at power-on: credits, ROM date and two sums of the PUA EPROM '
            '($8000-$DFFD and $E000-$FDFD); B goes on with the automatic launch',
    0xE279: 'Automatic launch: database lookup, then launch (never returns)',
    0xE27C: 'Select held at power-on: manual menu (cartridge type, exit to game, 7 access codes)',
    0xE292: 'Draws the manual menu: cartridge type line, copyright, then menu_run (never returns)',
    0xE2C8: 'Unreachable: bra to itself after jmp menu_run',
    0xE2CA: 'BG1 + BG2 on the main screen, VRAM increment after $2119, maps at $4000 (BG1) '
            'and $4400 (BG2-BG4), mode 1',
    0xE449: 'CARTRIDGE TYPE: toggles video_mode NTSC <-> PAL. With A+X+L+R held, first shows '
            'the game header and checksum (show_header_info)',
    0xE46F: 'ACCESS CODE 01: edits slot 0 of slot_shadow (the handlers 02-07 are identical, '
            'for slots 1-6 and rows 12-17)',
    0xE48D: 'ACCESS CODE 02: slot 1', 0xE4AB: 'ACCESS CODE 03: slot 2', 0xE4C9: 'ACCESS CODE 04: slot 3',
    0xE4E7: 'ACCESS CODE 05: slot 4', 0xE505: 'ACCESS CODE 06: slot 5', 0xE523: 'ACCESS CODE 07: slot 6',
    0xE541: 'Common part of the ACCESS CODE handlers (A = code_bar_pos): erases the item text, '
            'edit_code, then code_editor_close',
    0xE55A: 'Code editor: keypad 0-7 / 8-F, the 8 digits of the slot at db_ptr and a cursor under '
            'digit index digit_index. D-pad moves on the keypad, B enters the digit and moves right, '
            'Y/A move the digit cursor, X returns',
    0xE669: 'Unreachable: jmp after the jmp above',
    0xE702: 'Erases the keypad and the bar of the edited code, then redraws the menu',
    0xE771: 'Stores the keypad digit under keypad_pos into nibble digit_index of the slot at db_ptr',
    0xE7F7: 'Hidden screen (A+X+L+R on CARTRIDGE TYPE): game title, its first 10 bytes in hexadecimal '
            'and the checksum, until B. These are the keys of a database record',
    0xE853: 'Unreachable: jmp after the rts above',
    0xE856: 'Waits until B is pressed',
    0xE866: 'Searches the database for the game (title $FFC0-$FFC9 and checksum). Found: the record '
            'is applied. Not found: video_mode is inverted (the game is taken for an import). '
            'Then launch_game',
    0xE8CA: 'Fills slot_shadow from the record at db_ptr: ROM patches, pseudo-addresses '
            '(NTSC, PAL, unused), code injection; the remaining slots get $FFFFFF/$FF',
    0xE94F: 'Code injection: slots 0-3 = JML dest over hook..hook+3, INJ_COPY_SIZE bytes of the '
            'record copied to dest (WRAM), then the entries after the injection go on in slot 4',
    0xEA06: 'video_mode: NTSC <-> PAL',
    0xEA1B: 'Mosaic on BG1+BG2 from size 15 down to 0, two frames per step (fade in)',
    0xEA44: 'Mosaic on BG1+BG2 from size 0 up to 15, one frame per step (fade out)',
    0xEA6A: 'Launch: trampoline copied to $0164, comparators programmed, Control A = video_mode, '
            'Control C and its mirror = 0, screen cleared, D = 0, B = 0, screen off, jml to the '
            'trampoline',
    0xEAB4: 'Trampoline run at $00:0164 (WRAM): Control B = 1 (the EPROM disappears, the game ROM '
            'appears), emulation mode, jmp ($FFFC) = game RESET',
    0xEAC5: 'Dead code: backdrop colour $000F (red), then hangs',
    0xEAD0: 'Dead code: flashes the screen forever',
    0xEADC: 'Dead code: from the BCD value A, stores A-1, A-2 and A+1 in binary (dead_bin...) '
            'and in BCD (dead_bcd...)',
    0xEB09: 'A (BCD) -> binary (only called by dead code)',
    0xEB21: 'Copies the LAUNCH_TRAMP_SIZE-byte trampoline to tramp_buf ($00:0164) through '
            'the long pointer tramp_ptr',
    0xEB3D: 'Menu engine, X = menu structure: draws it (unless menu_draw_mode = MENU_NO_REDRAW), '
            'moves the red bar with Up/Down (wrapping), jumps to the handler of the item chosen '
            'with B, Select or Start',
    0xECBD: 'Dead code: copies $00:8000-FFFF to $7E:8000-FFFF',
    0xECD1: 'launch_flag = 0',
    0xECDA: 'Disables the slots that must not be used (bank 7E/7F, or 00000000) by setting them to '
            '$FFFFFF/$FF, then writes the 7 comparators, each in the order MSB, MID, LSB, DTA',
    0xEDD5: 'Dead code: BG1 vertical scroll + 8', 0xEDF4: 'Dead code: BG1 vertical scroll - 8',
    0xEE13: 'Dead code: BG2 vertical scroll + 8', 0xEE32: 'Dead code: BG2 vertical scroll - 8',
    0xEE51: 'Dead code: A = digit dead_digit (0 = most significant) of the code dead_code_hi:lo',
    0xEE78: 'Dead code: digit dead_digit of the code dead_code_hi:lo = A',
    0xEEC9: 'Waits for the start of the next VBlank',
    0xEED8: 'joy = joypad 1 OR joypad 2 (pad 2 ignored when $421A reads $FF), after a short delay',
    0xEEFF: 'Loads PALETTE_SIZE bytes into CGRAM from colour 0',
    0xEF1C: 'Backdrop colour = backdrop_color, BG1 map filled with blank tiles (half per VBlank), '
            'scroll and cursor variables cleared',
    0xEF61: 'BG2 vertical scroll = 0',
    0xEF7E: 'BG2 map filled with blank tiles (half per VBlank)',
    0xEFAF: 'Dead code: BG1 map filled with consecutive tiles from $ED, screen on, hangs',
    0xEFD4: 'Unreachable: end of dead_tile_test',
    0xEFD6: 'Font to VRAM (address left at 0 by boot_rom): 90 glyphs, 1 bpp expanded to 4 bpp '
            '(plane 0 = glyph, planes 1-3 = 0)',
    0xF003: 'Prints the TXT_END-terminated string at Y (bank 0), waiting for VBlank every '
            'CHARS_PER_FRAME characters',
    0xF02C: 'A = TEXT_POS(column, row): text cursor and VRAM address '
            'tilemap_base + row * 32 + column (written during VBlank)',
    0xF05B: 'Writes character A at the text cursor, or runs a control character '
            '(colour, CR, LF, up, wait)',
    0xF23F: 'Prints A (16 bits) as 4 hexadecimal digits',
    0xF24D: 'Prints A (8 bits) as 2 hexadecimal digits',
    0xF25E: 'Prints the low nibble of A as a hexadecimal digit',
}

# end-of-line comments: address -> text
COMMENTS = {
    0xE001: 'no NMI, no joypad auto-read', 0xE00A: 'APU ports cleared',
    0xE01C: 'native mode', 0xE01D: 'decimal mode off', 0xE023: 'B = 0', 0xE027: 'D = $0100',
    0xE02B: 'S = $00FF', 0xE042: 'go on in the WRAM copy: the EPROM is about to be hidden',
    0xE04A: 'the game ROM answers instead of the EPROM', 0xE050: 'font_select = 0',
    0xE058: 'game header ($FFC0-$FFFF) -> hdr_buf', 0xE067: 'sum_ptr = $00:8000',
    0xE06E: 'only one clc: each carry is added into the next word',
    0xE06F: '$3FFF words: $8000-$FFFD', 0xE083: 'the EPROM answers again',
    0xE087: 'back to the EPROM', 0xE08B: 'A = 0 for every register, X = 1 for M7A/M7D',
    0xE0DD: 'mode 7 matrix = identity', 0xE138: 'joypad auto-read only (no NMI)',
    0xE149: 'clears 32 bytes: slot_shadow and the 4 bytes after it',
    0xE159: 'unused word, never read', 0xE172: 'BG2 map cleared',
    0xE181: '$213F bit 4: 1 = 50 Hz console', 0xE188: 'PAL console: video_mode = PAL',
    0xE18E: 'NTSC console: video_mode = NTSC', 0xE1A2: 'screen on',
    0xE1A7: 'buttons held at power-on', 0xE1AE: 'R: credits screen',
    0xE1B6: 'Select: manual menu', 0xE1CE: 'pixelate out',
    0xE1FE: 'ROM date ($FFB0)', 0xE208: 'pixelate in',
    0xE20F: 'sum_ptr = $00:8000 (the PUA EPROM is visible again)',
    0xE217: '$2FFF words: $8000-$DFFD', 0xE235: 'first sum', 0xE23C: 'sum_ptr = $00:E000',
    0xE242: '$0F00 words: $E000-$FDFD', 0xE260: 'second sum',
    0xE28D: 'full redraw by menu_run', 0xE29E: 'console or forced region',
    0xE2C5: 'never returns',
    0xE456: 'A+X+L+R held: hidden header screen', 0xE465: 'redraw with the new cartridge type',
    0xE476: 'db_ptr = slot 0 of slot_shadow (as a WRAM address)',
    0xE480: 'code shown over the item text', 0xE485: 'selection bar of the item',
    0xE54A: 'wait until every button is released', 0xE551: 'erase the item text (columns 3-26)',
    0xE5A9: 'bank', 0xE5AF: 'mid', 0xE5B5: 'lo', 0xE5BB: 'value',
    0xE5D9: 'column of the digit under the cursor', 0xE5E2: 'bar under that digit',
    0xE5ED: 'bar on the keypad key', 0xE5F8: 'erase the bar of the previous key',
    0xE613: 'X: done', 0xE61B: 'Y: cursor one digit left', 0xE636: 'A: cursor one digit right',
    0xE651: 'B: store the key, cursor right', 0xE666: 'last digit: the cursor stays',
    0xE675: 'Up: keypad row 0', 0xE695: 'Down: keypad row 1', 0xE6B5: 'Left: previous key',
    0xE6D5: 'Right: next key', 0xE773: 'no effect: nothing is printed before the next set_text_pos',
    0xE781: '(column offset / 2) in the high byte, row offset / 2 in the low byte',
    0xE789: 'row 0: digits 0-7', 0xE78D: 'row 1: digits 8-F', 0xE794: 'digit_value = digit',
    0xE79C: 'odd index = low nibble', 0xE7AA: 'even index: high nibble',
    0xE80F: '16 title characters', 0xE827: 'first 10 header bytes in hexadecimal',
    0xE840: 'checksum, low byte first (database byte order)',
    0xE86B: 'db_ptr = first record ($00:8000)',
    0xE878: '10 title bytes, compared with overlapping 16-bit reads at offsets 0..8',
    0xE88A: 'then the checksum', 0xE890: 'game found: fill slot_shadow',
    0xE894: 'never returns', 0xE89E: 'count, of which only bits 2:0 are used here',
    0xE8B4: 'end marker: a title of $FF bytes', 0xE8C1: 'unknown game: the other region',
    0xE8D1: 'entry_count = count (low byte used)', 0xE8DB: 'Y = offset of the entry',
    0xE8E0: 'bank 7E/7F: code injection', 0xE8EC: 'not a pseudo-address',
    0xE901: '$FFFFFFFF: unused entry', 0xE907: '$FFFFFFFE: PAL', 0xE90D: '$FFFFFFFD: NTSC',
    0xE912: 'bank', 0xE918: 'mid', 0xE91E: 'lo', 0xE924: 'value',
    0xE944: 'remaining slots: $FFFFFF <- $FF', 0xE94E: 'returns with A 8-bit',
    0xE953: 'saved_rec_ptr = record', 0xE95A: 'hook_addr = hook mid, lo',
    0xE95E: 'slot 0 address = hook (mid, lo)', 0xE966: 'slot 1 = hook + 1',
    0xE96E: 'slot 2 = hook + 2', 0xE976: 'slot 3 = hook + 3',
    0xE97F: 'bank of slots 0-3 = hook bank', 0xE989: 'slot 0 value = JML',
    0xE990: 'slot 3 value = dest bank', 0xE995: 'slot 2 value = dest hi',
    0xE99A: 'slot 1 value = dest lo', 0xE9A1: 'sum_ptr = dest',
    0xE9BB: 'db_ptr = first code byte', 0xE9C1: 'copy INJ_COPY_SIZE bytes, whatever the code length',
    0xE9CA: 'Y of apply_entry', 0xE9DE: 'A = number of entries used by the injection',
    0xE9E5: 'skip one entry', 0xE9FE: 'next free slot: 4', 0xEA36: 'mosaic size X',
    0xEA77: 'Control A = video_mode (bit 4 = 0: the EPROM answers until Control B)',
    0xEA7D: 'Control C = 0', 0xEA81: 'and its mirror',
    0xEA9F: 'warm_magic = "BW" (the MK3 writes $ABCD here)', 0xEAA4: 'D = 0',
    0xEAA6: 'B = 0', 0xEAAB: 'screen off', 0xEAB0: 'to $00:0164',
    0xEAB8: 'game mode: the EPROM disappears', 0xEABD: 'emulation mode, as after a RESET',
    0xEABE: 'game RESET', 0xEAC1: 'never reached', 0xEAC3: 'never reached',
    0xEAF1: 'decimal mode (plp restores the caller\'s flag)',
    0xEB2E: 'tramp_ptr = $00:0164', 0xEB33: 'copies offsets 15..0 by words: 17 bytes',
    0xEB4C: 'menu_ptr = X', 0xEB5A: '(screen updates during VBlank)',
    0xEB72: 'menu_last = first + count - 1', 0xEB7D: 'Y = title text',
    0xEB93: 'item lines, MENU_TITLE_SIZE bytes after the title',
    0xEBA9: 'wait until B, Y, Select and Start are released',
    0xEBCD: 'red bar on BG2', 0xEBF7: 'Up: previous item, wraps to the last',
    0xEC10: 'Down: next item, wraps to the first', 0xEC23: 'B, Select or Start: choose',
    0xEC36: 'menu_handler = handler of the item', 0xEC4E: 'erase the bar',
    0xEC5B: 'to the handler, with A and X/Y 16-bit', 0xEC76: 'erase the old bar',
    0xEC83: 'wait 6 frames before the next move',
    0xECF5: 'WRAM: cannot be patched', 0xED07: 'non-zero byte: keep the slot', 0xED09: 'tested after the read: bytes 1-4, byte 4 being the next slot bank (off by one)',
    0xED0D: '00000000 or bank 7E/7F: slot = $FFFFFF <- $FF',
    0xED2D: 'slot 0: MSB (bank) first ...', 0xED3F: '... DTA (value) last',
    0xEDDC: 'never read', 0xEE1A: 'never read (also clears tilemap_base low byte)',
    0xEECC: 'end of the current VBlank', 0xEED1: 'start of the next one',
    0xEEDD: 'lets the joypad auto-read finish', 0xEEEE: '$FF: no joypad 2',
    0xEF24: 'VRAM address $xx00 (high byte set below), CGRAM colour 0',
    0xEF47: 'blank tile, palette 0', 0xEF68: 'also clears tilemap_base low byte',
    0xEFE7: 'bitplane 1 = 0', 0xEFF6: 'bitplanes 2 and 3 = 0',
    0xF019: 'VBlank every CHARS_PER_FRAME characters',
    0xF031: 'text_row = row, text_col = column', 0xF043: 'row * 32 (or * 128)',
    0xF04F: '+ tilemap_base', 0xF051: 'during VBlank',
    0xF0C4: 'CR: column 0', 0xF0D6: 'LF: next row, wraps after 31',
    0xF0F2: 'up: previous row, wraps to 31', 0xF10E: 'never true: font_select is always 0',
    0xF128: 'tile = glyph', 0xF12D: 'attribute (palette)',
    0xF133: 'wraps after 33 cells while the tilemap row has 32 (same bug as the MK3 put_char)',
    0xF139: 'next row', 0xF26A: 'carry set: + 7 for A-F',
}

# comment lines before an instruction: address -> [lines]
BLOCKS = {
    0xE069: ['Checksum: 16-bit sum of the words of $00:8000-FFFD in the game ROM.'],
    0xE211: ['Two sums of the PUA EPROM itself, printed after "checksum ...."'],
    0xE8DB: ['Each entry: bank 7E/7F = code injection, FFFFFFFF/FE/FD = pseudo-address,',
             'anything else = ROM patch copied to the next slot.'],
    0xED2B: ['slot_shadow -> comparators. Each slot is written from its MSB ($10:0003+4n)',
             'down to its DTA byte ($10:0000+4n); the MK3 BIOS uses the opposite order.'],
    0xEA87: ['Interrupts were never enabled: sei is only a precaution.'],
}

# Database: game names (decoded from the 10-byte title; "?" = uncertain identification)
GAME_NAMES = [
    'Street Fighter II Turbo (?)', 'Striker', 'Nigel Mansell F-1 Challenge (Japan)',
    'World Soccer (?)', 'Plok', 'Top Gear 2', 'Mega Man X', 'Secret of Mana',
    'Aero the Acro-Bat', 'Clay Fighter', 'ActRaiser 2', 'World Soccer (other version) (?)',
    'J.League Soccer (Japan)', 'Jurassic Park', 'Boxing Legends of the Ring',
    "Rock n' Roll Racing", "Pop'n TwinBee", 'Ganbare Goemon', 'Metal Marines', "NHL '94",
    'Wolfenstein 3D', "Nigel Mansell's World Championship", 'Top Gear 2 (other version)',
    'R-Type III', 'Lethal Enforcers', 'Super Metroid', 'Seiken Densetsu 2 (Japan)',
    'Soukou Kihei Votoms (Japan)', 'Top Racer (Top Gear, Japan)',
    'Star Trek: The Next Generation (?)', 'Goof Troop', 'Mega Man Soccer', 'World Cup USA 94 (?)',
    'Art of Fighting', 'Knights of the Round', 'Claymates', 'The Pirates of Dark Water',
    'Super Game Boy', "Nigel Mansell's World Championship (other version)",
]
# Meaning of a patched byte when it is an opcode (the game ROMs were not available to check)
PATCH_VALUES = {0x80: 'BRA opcode? (branch made unconditional)', 0x60: 'RTS opcode? (routine skipped)',
                0x6B: 'RTL opcode? (routine skipped)', 0xF0: 'BEQ opcode? (condition inverted)',
                0x00: 'operand byte (zero branch displacement?)'}
# Injected code, by record number
INJECTIONS = {15: [
    '\t; Injected code ($7F:F9A0, 16-bit A): clamps the index to $25, then replays the',
    '\t; presumably overwritten instructions (tay / lda $DECB,y) and returns after the hook.',
    '\t.a16',
    '\tcmp #$0025',
    '\tbcc boxing_legends_index_ok',
    '\tlda #$0025',
    'boxing_legends_index_ok:',
    '\ttay',
    '\tlda a:$DECB,y',
    '\tjml f:$80DBC0',
]}

# ============================================================== units
# (first address, file, segment, description)
UNITS = [
    (0xE000, 'boot.s', 'BOOT', 'reset, copy to WRAM, game header and checksum, boot dispatch, credits'),
    (0xE2F0, 'menu.s', 'MENU', 'manual menu: cartridge type, access codes (code editor), header info'),
    (0xE866, 'launch.s', 'LAUNCH', 'database lookup, record application, mosaic, game launch'),
    (0xEB3D, 'menu_engine.s', 'MENU_ENGINE', 'menu engine (cursor bar, joypad, handler dispatch)'),
    (0xECD1, 'slots.s', 'SLOTS', 'comparator programming'),
    (0xEDD5, 'video.s', 'VIDEO', 'VBlank, joypad, palette, tilemaps, font, text output'),
    (0xF271, 'data.s', 'DATA', 'credits texts, font, palette'),
]
CODE_END = 0xF80E

# Data regions: (start, end, kind)
DATA = [
    (0xE2F0, 0xE31C, 'text'), (0xE31C, 0xE449, 'menu'), (0xE7C3, 0xE7F7, 'text'),
    (0xEC8B, 0xECBD, 'text'), (0xF13F, 0xF23F, 'charmap'), (0xF271, 0xF41F, 'text'),
    (0xF41F, 0xF6EF, 'font'), (0xF6EF, 0xF7F1, 'palette'), (0xF7F1, 0xF80E, 'text'),
]
TXT_CODES = {0x00: 'TXT_END', 0x01: 'TXT_WHITE', 0x02: 'TXT_RED', 0x03: 'TXT_GREEN',
             0x04: 'TXT_VIOLET', 0x05: 'TXT_DKGREEN', 0x09: 'TXT_WAIT', 0x0A: 'TXT_LF',
             0x0B: 'TXT_UP', 0x0D: 'TXT_CR'}
ORG_BLOCKS = [(0xE046, 0xE08B, '$7EE046', None),
              (0xEAB4, 0xEAC5, 'DP_BASE + tramp_buf', 'launch_tramp_src')]


def hx(v, n):
    return f'${v:0{n}X}'


class Emitter:
    def __init__(self, rom):
        self.rom = rom
        self.t = Trace(rom)
        pcs = {st[2] & 0xFFFF for st in self.t.ST.values()}
        bad = [hex(a) for d in (OPND, COMMENTS, HEADERS, BLOCKS) for a in d if a not in pcs]
        if bad:
            raise SystemExit(f'OPND keys that are not instructions: {bad}')

    def dp(self, arg, pc):
        for a, b, d, name in DPALIAS:
            if a <= pc <= b and d == arg:
                return name
        if arg in DPNAME:
            return DPNAME[arg]
        for name, base, cmt in DPVARS:
            m = re.match(r'\[(\d+)\]', cmt)
            if base < arg < base + (int(m.group(1)) if m else 1):
                return f'{name}+{arg - base}'
        raise SystemExit(f'no DP name for ${arg:02X} at ${pc:04X}')

    def label(self, a):
        a &= 0xFFFF
        if a not in LABELS:
            raise SystemExit(f'no label for ${a:04X}')
        return LABELS[a]

    def operand(self, o):
        rom = self.rom
        n, _, pc = self.t.ST[o]
        a16 = pc & 0xFFFF
        mn, mode = OPS[rom[o]]
        arg = int.from_bytes(rom[o + 1:o + n], 'little')
        if a16 in OPND and OPND[a16]:
            return OPND[a16]
        if mode == 'imp':
            return ''
        if mode == 'acc':
            return 'a'
        if mode in ('immm', 'immx', 'imm8', 'imm16'):
            return '#' + hx(arg, 2 * (n - 1))
        if mode == 'rel8':
            rel = arg - (0x100 if arg & 0x80 else 0)
            return self.label(pc + n + rel)
        if mode.startswith('dp'):
            v = self.dp(arg, a16)
            return {'dp': f'z:{v}', 'dpx': f'z:{v},x', 'dpy': f'z:{v},y', 'dpi': f'({v})',
                    'dpil': f'[{v}]', 'dpix': f'({v},x)', 'dpiy': f'({v}),y',
                    'dpily': f'[{v}],y'}[mode]
        if mn in ('jsr', 'jmp') and mode == 'abs':
            return self.label(arg)
        if mn in ('jsl', 'jml') and mode == 'long':
            return 'f:' + self.label(arg)
        if mode in ('abs', 'absx', 'absy'):
            v = REGS.get(arg) or self.label(arg)
            return {'abs': f'a:{v}', 'absx': f'a:{v},x', 'absy': f'a:{v},y'}[mode]
        if mode in ('long', 'longx'):
            v = REGS.get(arg)
            if not v:
                raise SystemExit(f'no name for long ${arg:06X} at ${a16:04X}')
            return f'f:{v}' + (',x' if mode == 'longx' else '')
        raise SystemExit(f'unhandled mode {mode} at ${a16:04X}')

    # ---------------------------------------------------------- data
    def text_lines(self, s, e):
        rom, L, toks = self.rom, [], []

        def flush():
            if toks:
                L.append('\t.byte ' + ', '.join(toks))
                toks.clear()
        a = s
        while a < e:
            if a in LABELS and a != s or (a == s):
                flush()
                L.append(f'{LABELS[a]}:')
            b = rom[a - 0x8000]
            if 0x20 <= b < 0x7F and b != 0x22:
                j = a
                while j < e and 0x20 <= rom[j - 0x8000] < 0x7F and rom[j - 0x8000] != 0x22 \
                        and (j == a or j not in LABELS):
                    j += 1
                toks.append('"' + rom[a - 0x8000:j - 0x8000].decode() + '"')
                a = j
                continue
            toks.append(TXT_CODES.get(b, hx(b, 2)))
            a += 1
            if b in (0x00, 0x0A):
                flush()
        flush()
        return L

    def data_lines(self, s, e, kind):
        rom = self.rom
        d = rom[s - 0x8000:e - 0x8000]
        if kind == 'text':
            return self.text_lines(s, e)
        if kind == 'menu':
            w = lambda i: d[i] | d[i + 1] << 8
            cnt = w(2)
            L = [f'{LABELS[s]}:',
                 f'\t.word TEXT_POS({w(0) >> 8}, {w(0) & 0xFF})\t; MENU_TITLE_POS',
                 f'\t.word {cnt}\t; MENU_COUNT',
                 f'\t.word TEXT_POS({w(4) >> 8}, {w(4) & 0xFF})\t; MENU_FIRST: column and row of the first item']
            L += [f'\t.addr {self.label(w(6 + 2 * i))}' for i in range(cnt)]
            t0 = s + 6 + 2 * cnt
            LABELS.setdefault(t0, 'main_menu_title')
            LABELS.setdefault(t0 + 0x22, 'main_menu_items')
            return L + self.text_lines(t0, e)
        if kind == 'charmap':
            L = [f'{LABELS[s]}:']
            for i in range(0, 256, 16):
                asc = ''.join(chr(c) if 32 <= c < 127 else '.' for c in range(i, i + 16))
                L.append('\t.byte ' + ', '.join(hx(b, 2) for b in d[i:i + 16]) + f'\t; ${i:02X}-${i + 15:02X} {asc}')
            return L
        if kind == 'font':
            d_map = rom[0xF13F - 0x8000:0xF13F - 0x8000 + 256]
            L = [f'{LABELS[s]}:']
            for g in range(len(d) // 8):
                ch = [c for c in range(32, 127) if d_map[c] == g]
                L.append(f'\t; glyph ${g:02X}' + (' = ' + ' '.join(repr(chr(c)) for c in ch) if ch else ''))
                L += [f'\t.byte %{b:08b}' for b in d[8 * g:8 * g + 8]]
            return L
        if kind == 'palette':
            L = [f'{LABELS[s]}:']
            for p in range(0, len(d), 32):
                ws = [d[i] | d[i + 1] << 8 for i in range(p, min(p + 32, len(d)), 2)]
                L.append('\t.word ' + ', '.join(hx(v, 4) for v in ws) + (f'\t; palette {p // 32}' if len(ws) == 16 else '\t; CGRAM colour 128 (sprite palette 0)'))
            return L
        raise SystemExit(kind)

    # ---------------------------------------------------------- units
    def unit_lines(self, start, end):
        rom, t = self.rom, self.t
        L = []
        asm_m = asm_x = None
        a = start
        data = {s: (e, k) for s, e, k in DATA}
        orgs = {s: (e, org, src) for s, e, org, src in ORG_BLOCKS}
        org_end = None
        while a < end:
            if a == org_end:
                L += ['.reloc', '']
                org_end = None
            if a in orgs:
                e, org, src = orgs[a]
                L += [''] + ([f'{src}:\t; EPROM address of the block'] if src else []) + [f'.org {org}']
                org_end = e
            if a in data:
                e, k = data[a]
                L.append('')
                L += self.data_lines(a, e, k)
                a = e
                asm_m = asm_x = None
                continue
            o = a - 0x8000
            if t.K[o] != 1:
                raise SystemExit(f'untraced byte at ${a:04X}')
            if a in HEADERS:
                L += ['', '; ' + '-' * 77, f'; {LABELS[a]} (${a:04X}) — {HEADERS[a]}', '; ' + '-' * 77]
            if a in LABELS:
                if a not in HEADERS:
                    L.append('')
                L.append(f'{LABELS[a]}:')
            n, states, pc = t.ST[o]
            st = sorted(states)
            m, x = (asm_m, asm_x) if (asm_m, asm_x) in states else st[-1]
            if m != asm_m:
                L.append('\t.a8' if m else '\t.a16')
                asm_m = m
            if x != asm_x:
                L.append('\t.i8' if x else '\t.i16')
                asm_x = x
            L += ['\t; ' + c for c in BLOCKS.get(a, [])]
            mn = OPS[rom[o]][0]
            opnd = self.operand(o)
            line = f'\t{mn} {opnd}'.rstrip()
            if a in COMMENTS:
                line += '\t; ' + COMMENTS[a]
            L.append(line)
            a += n
        if org_end:
            L += ['.reloc']
        return L

    def database_lines(self):
        rom, L, o, n = self.rom, [], 0, 0
        while rom[o:o + 10] != b'\xff' * 10:
            title = rom[o:o + 10]
            ck = int.from_bytes(rom[o + 10:o + 12], 'little')
            cnt = rom[o + 12]
            ents = [rom[o + 13 + 4 * i:o + 17 + 4 * i] for i in range(cnt & 7)]
            n += 1
            if all(0x20 <= b < 0x7F for b in title):
                ttxt = '"' + title.decode() + '"'
            else:
                ttxt = '{' + ', '.join(hx(b, 2) for b in title) + '}'
            L += ['', f'\t; {n}. "{title.decode("cp932")}" = {GAME_NAMES[n - 1]}',
                  f'\tGAME {ttxt}, {hx(ck, 4)}, {cnt}']
            i = 0
            while i < len(ents):
                e = ents[i]
                addr = e[0] << 16 | e[1] << 8 | e[2]
                if e[0] in (0x7E, 0x7F):
                    hook = ents[i + 1]
                    hook = hook[0] << 16 | hook[1] << 8 | hook[2]
                    L.append(f'\tINJECT ${addr:06X}, {e[3]}, ${hook:06X}\t; JML ${addr:06X} '
                             f'written over ${hook:06X}-${hook + 3:06X} (slots 0-3)')
                    L += INJECTIONS[n]
                    i += e[3]
                    continue
                if e == b'\xff\xff\xff\xfd':
                    L.append('\tFORCE_NTSC\t; $213F reports a 60 Hz console')
                elif e == b'\xff\xff\xff\xfe':
                    L.append('\tFORCE_PAL\t; $213F reports a 50 Hz console')
                else:
                    L.append(f'\tPATCH ${addr:06X}, ${e[3]:02X}\t; {PATCH_VALUES.get(e[3], "operand byte")}')
                i += 1
            o += 13 + 4 * (cnt & 7)
        return L, n


def idents(lines):
    """Lower-case identifiers used in source lines, comments excluded."""
    code = '\n'.join(re.sub(r'"[^"]*"', '', l.split(';')[0]) for l in lines)
    return set(re.findall(r'\b([a-z_][a-z0-9_]*)\b', code))


def write_tree(out, rom):
    E = Emitter(rom)
    os.makedirs(out, exist_ok=True)
    gen = '; Generated by tools/pua_emit.py, then maintained by hand.'
    files = {}
    bounds = [u[0] for u in UNITS] + [CODE_END]
    defined = {}
    for i, (s, fn, seg, desc) in enumerate(UNITS):
        body = E.unit_lines(s, bounds[i + 1])
        files[fn] = (seg, desc, body)
        for line in body:
            m = re.match(r'(\w+):', line)
            if m:
                defined[m.group(1)] = fn
    defined['rom_date'] = 'header.s'
    defined['game_database'] = 'database.s'
    for fn, (seg, desc, body) in files.items():
        refs = idents(body)
        imports = sorted(r for r in refs if defined.get(r) not in (None, fn))
        exports = sorted(l for l, f in defined.items() if f == fn and (l == 'reset' or any(
            l in idents(b[2]) for g, b in files.items() if g != fn)))
        hdr = [f'; {fn} — {desc}',
               '; Part of the ca65 source of the Datel Programmable Universal Adapter v1.0 firmware (1994).',
               gen, '', '.include "pua.inc"', '']
        if imports:
            hdr.append('.import ' + ', '.join(imports))
        if exports:
            hdr.append('.export ' + ', '.join(exports))
        hdr += ['', f'.segment "{seg}"']
        open(os.path.join(out, fn), 'w', encoding='utf-8', newline='\n').write('\n'.join(hdr + body) + '\n')
    db, n = E.database_lines()
    open(os.path.join(out, 'database.s'), 'w', encoding='utf-8', newline='\n').write('\n'.join(
        ['; database.s — game patch database (39 records)', gen, '', '.include "pua.inc"', '',
         '.export game_database', '', '.segment "DATABASE"', '', 'game_database:'] + db +
        ['', '\tDB_END']) + '\n')
    print(f'{out}: {len(files) + 1} units, {n} games')


if __name__ == '__main__':
    args = sys.argv[1:]
    if '--out' not in args:
        sys.exit('pua_emit.py: --out DIR is required (pua/src is maintained by hand)')
    out = os.path.abspath(args[args.index('--out') + 1])
    if os.path.normcase(out).startswith(os.path.normcase(os.path.join(WORK, 'pua'))):
        sys.exit('pua_emit.py: refusing to overwrite the hand-maintained pua tree')
    binp = args[args.index('--bin') + 1] if '--bin' in args else DEFAULT_BIN
    write_tree(out, open(binp, 'rb').read())
