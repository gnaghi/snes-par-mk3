"""Shared constants (BIOS structures). Common file: the other annotation files
do not touch it and prefix their own constants with their module name."""

CONSTS = {
    # ---- cheat list in SRAM ($6300): 100 entries of 7 bytes
    'CHEAT_COUNT': (100, 'number of entries in the cheat list'),
    'CHEAT_SIZE': (7, 'entry size [bank,mid,lo,value,desc_hi,desc_lo,group]'),
    'CHEAT_BANK': (0, 'field: address bank'),
    'CHEAT_MID': (1, 'field: address middle byte'),
    'CHEAT_LO': (2, 'field: address low byte'),
    'CHEAT_VALUE': (3, 'field: value'),
    'CHEAT_DESC': (4, 'field: description number (16-bit, big-endian)'),
    'CHEAT_GROUP': (6, 'field: activation group'),
    'GROUP_OFF': (0, 'group: inactive entry'),
    'GROUP_ON': (1, 'group: always active'),
    'GROUP_A': (2, 'group A (Select+Up)'),
    'GROUP_B': (3, 'group B (Select+Down)'),
    # ---- built-in cheat database (bank 2): 6-byte code
    'DB_CODE_SIZE': (6, 'size of a database code [bank,mid,lo,value,desc_hi,desc_lo]'),
    # ---- menu items (see macros.inc)
    'MI_NEXT': (0, 'menu item: pointer to next item'),
    'MI_ROW': (2, 'menu item: row'),
    'MI_COL': (3, 'menu item: column'),
    'MI_WIDTH': (4, 'menu item: width'),
    'MI_HEIGHT': (5, 'menu item: height'),
    'MI_TYPE': (6, 'menu item: type (MENU_BUTTON...)'),
    'MI_HANDLER': (7, 'menu item: handler (long pointer)'),
    'MI_TEXT1': (11, "menu item: help text shown at the bottom of the screen (long pointer)"),
    'MI_TEXT2': (15, 'menu item: label inside the box (long pointer), types 0/1/3'),
    'MI_VAR': (15, 'menu item: DP variable (MENU_OPTION type)'),
    'MI_CHOICES': (17, 'menu item: first choice label (MENU_OPTION type)'),
    # ---- trainer
    'TRAINER_ENTRY_SIZE': (4, 'trainer entry [bank,hi,lo,last value]'),
    # ---- WRAM cheat stubs generated at $6600
    'STUB_SIZE': (9, 'size of a poke stub (lda #v / sta long / inc / rts)'),
    # ---- buttons ($4218/$4219 read as 16 bits)
    'JOY_B': (0x8000, 'B button'), 'JOY_Y': (0x4000, 'Y button'),
    'JOY_SELECT': (0x2000, 'Select button'), 'JOY_START': (0x1000, 'Start button'),
    'JOY_UP': (0x0800, 'up'), 'JOY_DOWN': (0x0400, 'down'),
    'JOY_LEFT': (0x0200, 'left'), 'JOY_RIGHT': (0x0100, 'right'),
    'JOY_A': (0x0080, 'A button'), 'JOY_X': (0x0040, 'X button'),
    'JOY_L': (0x0020, 'L button'), 'JOY_R': (0x0010, 'R button'),
    # ---- values written to the LZ95G72 registers
    'CTRL_A_GAME_ROM': (0x10, 'PAR_CTRL_A: game ROM visible (header read)'),
    'CTRL_A_NTSC': (0x40, 'PAR_CTRL_A: forced NTSC video'),
    'CTRL_A_PAL': (0x80, 'PAR_CTRL_A: forced PAL video'),
    'BOOT_MAGIC': (0xABCD, 'word at $6194: a game has been launched (warm boot)'),
}
