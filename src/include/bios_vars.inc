; BIOS direct-page variables (D = $6100, in the cartridge SRAM)
dp_unused_00 = $00	; Zeroed on reset, never read
dp_unused_01 = $01	; Zeroed on reset, never read
mouse_tmp_status = $03	; $4218/$421A byte being parsed (mouse signature/buttons)
mouse_retry = $04	; mouse_set_speed retry counter
mouse_flag_05 = $05	; Read as $05,x by mouse_set_speed instead of mouse_present,x (bug); only ever written with 0 (main_init)
mouse_present = $06	; [2] Mouse present, port 1 ($06) / port 2 ($07)
mouse_speed_target = $08	; [2] Target sensitivity per port: zeroed by main_init, never read (mouse_set_speed reads WRAM $0008,x instead, bug)
mouse_speed = $0A	; [2] Sensitivity status per port: $80 = failure (mouse_set_speed), else 0; never read
mouse_dy = $0C	; [2] Mouse vertical movement (sign+magnitude), per port
mouse_dx = $0E	; [2] Mouse horizontal movement (sign+magnitude), per port
mouse_buttons = $10	; [2] Mouse buttons (2 bits) per port
mouse_btn_edge = $12	; [2] Newly changed buttons per port (never read elsewhere)
mouse_btn_prev = $14	; [2] Previous buttons per port
dp_unused_16 = $16	; Zeroed, never read
mouse_new = $18	; [2] Newly detected mouse per port (triggers mouse_set_speed)
pointer_tile = $1A	; First tile of the pointer sprite ($65)
joy_lo = $1B	; Joypad: $4218 (A=$80, X=$40, L=$20, R=$10); in the PAR NMI, full 16-bit serial word
joy_hi = $1C	; Joypad: $4219 (B=$80, Y=$40, Select, Start, Up=8, Down=4, Left=2, Right=1)
dp_unused_1d = $1D	; Read by ldy at the end of print_string, no effect
text_offset = $1F	; [2] Text cursor offset in the buffer (row*32+column)
text_color = $21	; Text color/palette (attribute = $21<<2)
backdrop_color = $23	; [2] Backdrop color (CGRAM 0) written by bios_nmi
text_start_pos = $2E	; [2] Starting position of print_text_at (for $0A/$0D)
seconds = $30	; Seconds counter (bios_nmi)
frames = $31	; Frame counter 0..59 (0..49 on PAL)
ppu_pal_flag = $34	; $213F & $10 read at boot (!=0 = PAL console)
pointer_x = $35	; Pointer X coordinate (pixels)
pointer_y = $36	; Pointer Y coordinate (pixels)
edit_code = $37	; [7] Code being edited [bank,mid,lo,val,desc_hi,desc_lo,group]
code_list_scroll = $3E	; First code shown in the code list (0..85)
backdrop_init = $40	; [2] Initial backdrop color ($2000), copied into $23
dp_unused_41 = $41	; Zeroed, never read
text_layer = $42	; put_char target buffer: 0 = BG1 ($7E:6200), 1 = BG2 ($7E:6A00)
menu_hover = $43	; An item is hovered by the pointer
region_pal = $44	; Video forced at launch: 0 = NTSC (Control A $40), 1 = PAL ($80); init = PPU detection
activation_method = $45	; Group of the edited code: 0 OFF, 1 ON, 2 A, 3 B
slowmo_speed = $46	; Slow motion: number of extra wait frames (0..3)
menu_item_ptr = $47	; [3] Long pointer to the current menu item
editor_list_scroll = $4B	; [2] Offset (x7) of the first entry shown in the editor
tmp0 = $4D	; [2] Temporary (also the jmp ($614D) vector)
tmp1 = $4F	; [2] Temporary
tmp2 = $51	; [2] Temporary
text_row = $53	; Text cursor row
text_col = $54	; Text cursor column
editor_nibble = $5C	; Cursor position within the 8 code digits (0..7)
editor_entry_ofs = $5D	; [2] Offset (index x7) of the edited entry in $6300
menu_click_row = $64	; Pointed row relative to the list/keypad item
menu_click_col = $65	; Pointed column relative to the item
games_scroll = $66	; [2] First game shown in the game list
games_flag_68 = $68	; Only ever written with 0 (boot_video_init, quick_test_boot): its test at end of database in games_list_redraw always scrolls back
screen_ptr = $69	; [3] Long pointer into the screen buffer (put_char)
dp_unused_73 = $73	; Zeroed, never read
db_game_index = $74	; [2] Game index in the database
cheat_index = $76	; Cheat index (within the game or within list $6300)
code_buf = $77	; [7] Working code [bank,mid,lo,val,desc_hi,desc_lo,group]; also return pointers
result = $7E	; Routine return value (index, status, FF = not found)
game_cheat_scroll = $7F	; First cheat shown for the selected game
game_nmi_vector = $80	; [2] Game native NMI vector ($FFEA), target of jmp ($6180)
trainer_scan_ptr = $82	; [3] Next WRAM address to add to the trainer ($7E:0000-$7F:FFFF)
trainer_scroll = $8C	; [2] First trainer entry shown
trainer_valid_count = $90	; [2] Number of valid trainer entries
font_select = $93	; If $35: ASCII->tile table read from $7E:BD32 instead of ROM. Only ever written with 0, so that path is dead
warm_magic = $94	; [2] $ABCD set at launch = warm boot on next reset
stub_index = $96	; [2] Index of the WRAM stub to run from the NMI ($6600+9n)
count_group_on = $98	; Number of ON group codes
count_group_a = $99	; Number of group A codes
count_group_b = $9A	; Number of group B codes
group_a_enabled = $9B	; Group A active (Select+Up)
group_b_enabled = $9C	; Group B active (Select+Down)
trace_id = $9F	; [2] Current routine ID (1..$15), written everywhere but never read (debugging)
slot_index = $A1	; Next comparator to load at launch
menu_head_ptr = $A6	; [3] Long pointer to the first item of the displayed menu
tmp_pos = $AE	; [2] Temporary (text position, trainer mode, index...)
centered_pos = $B0	; [2] Position computed to center a text
highlight_pos = $B2	; [2] Selection bar position (also draw_bg_block offset)
highlight_len = $B4	; [2] Selection bar width
trainer_mode_vec = $B6	; [2] jmp ($61B6) vector to the comparison mode
ptr_ba = $BA	; [3] Working long pointer
freeze_src_ptr = $BE	; [3] Long pointer to the frozen address (nmi_freeze_first)
ptr_c2 = $C2	; [3] Working long pointer; also handler for jml [$61C2]
ptr_c6 = $C6	; [3] Working long pointer
trainer_nmi_count = $CA	; [2] Trainer entries counted by the NMI
trainer_stable_cnt = $CC	; Number of passes with an unchanged count
trainer_prev_count = $CD	; [2] Count from the previous pass
dc0de_seen = $D0	; [2] $BEEF: no more duplicate check (transfer after a DEADC0DE)
text_ptr = $EA	; [3] Long pointer to the string to print
box_tile_base = $EE	; First tile of the box style ($B0 + 9*$F1)
clear_tile = $F0	; Buffer fill tile ($59 = space)
box_type = $F1	; Selected box style (0..6)
trainer_key_start = $F2	; Trainer key: 0 = SELECT, 1 = START
slowmo_enabled = $F3	; Slow motion active in game (Select+L), 0 at boot
bg_scroll = $F4	; [2] Moving background scroll
moving_bg = $F6	; Moving background enabled
keyboard_mode = $F7	; Keypad item hovered: step-by-step pointer
led_timer = $FB	; Frame counter 0..$20 for blinking
led1_mode = $FC	; LED1 mode = $9B + 2*$9C
led2_mode = $FD	; LED2 mode (trainer state)
led_latch = $FE	; Copy of the value written to $08:6000

; Named RAM (cartridge SRAM / WRAM)
wram_mouse_cmp = $0008	; Read as absolute by mouse_set_speed ($0008,x, DBR = 0 -> WRAM $7E:0008) instead of DP mouse_speed_target (bug); never written by the BIOS
wram_mouse_tmp = $000A	; Written then read as absolute by mouse_set_speed ($000A,x -> WRAM $7E:000A), presumably meant as DP $0A,x (mouse_speed); works as a scratch byte but clobbers WRAM
sram_stack = $6000	; BIOS stack $6000-$60FF (S=$60FF)
sram_dp = $6100	; BIOS direct page (DP_VARS)
cheat_list = $6300	; 100 entries x 7 bytes [bank,mid,lo,val,desc_hi,desc_lo,group]; group 0 OFF, 1 ON, 2 A, 3 B
cheat_list_end = $65BC	; End of the cheat list
cheat_stubs = $6600	; 9-byte stubs generated by build_cheat_stubs, one executed per frame
cart_header = $6A00	; Copy of the game $00:FFC0-FFFE (title, $6A2A = NMI, $6A3C = RESET)
dc0de_code = $6A80	; DEADC0DE body (4 bytes per list entry, up to entry 99)
nmi_guard_op = $7000	; Byte $EA/$40: armed NOP / RTI during the NMI
nmi_freeze_value = $7024	; Freeze poke immediate
nmi_freeze_addr = $7026	; Freeze poke 24-bit address (initially $00:8000)
nmi_combo_consts = $708E	; Operands of the 8 combo cmp instructions (+4 if TRAINER-START)
nmi_chain_op = $728B	; jmp ($6180); replaced by RTI if pseudo-code 00600000
trainer_table = $7800	; Trainer table [bank,hi,lo,val] $7800-$7FEF then $02/$04/$06:6000-$7FEF
trainer_page2 = $026000	; Trainer table continued (SRAM page 2)
trainer_page3 = $046000	; Trainer table continued (SRAM page 3)
trainer_page4 = $066000	; Trainer table continued (SRAM page 4)
wram_desc_copy = $7E007E	; Destination of copy_desc_line ($7E:007E-$0098: 26 overlapping 16-bit stores), a bug (see copy_desc_line); not referenced by the code
bg1_tiles = $7E6200	; BG1 map buffer (text), 32x32 tile bytes
bg1_attrs = $7E6600	; BG1 attributes (color<<2)
bg2_tiles = $7E6A00	; BG2 map buffer (boxes, bars)
bg2_attrs = $7E6E00	; BG2 attributes
wram_stub_area = $7E8000	; Execution area for the cart_peek / pc_dump_peek stubs
wram_char_table = $7EBD32	; Alternative ASCII->tile table (font_select=$35): the ROM address of char_to_tile ($00:BD32) in bank $7E. Never written by the BIOS (zeroed by clear_wram_high); ? purpose unknown, probably a development leftover
pc_dump_buffer = $7F8000	; 32 KB buffer for the PC transfer
