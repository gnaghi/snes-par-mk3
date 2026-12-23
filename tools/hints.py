"""Manual knowledge for the tracer (to be extended as analysis progresses)."""

# Blocks copied then executed elsewhere: (execution address, source ROM address, length, name)
RELOC = [
    (0x007000, 0x00AE12, 0x05E5, 'par_nmi'),      # $90F1: PAR NMI engine copied to SRAM $7000
    (0x001000, 0x0096D4, 0x0079, 'launch_wram'),  # $9655: copies $1000 bytes to WRAM $1000; only $96D4-$974C is executed there
    (0x7E8000, 0x00A577, 0x002A, 'cart_peek'),    # $A4E1: reads the game header (Control A bit 4)
    (0x7E8000, 0x00ACAB, 0x0024, 'pc_dump_peek'), # $AC1B: same, for the PC transfer
]

# Seeds: (address, m8, x8[, relocated block name])
ENTRIES = [
    (0x007000, True, True, 'par_nmi'),        # game NMI vector hooked (slots 5/6) to $7000
    (0x7E8000, True, False, 'cart_peek'),
    (0x7E8000, True, False, 'pc_dump_peek'),
    # routines with no reference found (probably dead code)
    (0x008760, True, False), (0x008B6D, True, False), (0x009980, True, False),
    (0x009B01, True, False), (0x00BB62, True, False), (0x00BBC4, True, False),
    (0x00A5D5, True, False), (0x00A99C, True, False), (0x00ABED, True, False),
    (0x00AD07, True, False), (0x00AD76, True, False),
    (0x00101A, True, False, 'launch_wram'),
    (0x00101C, True, False, 'launch_wram'),   # routine $96F0 (H/V timer $4207) copied along with the trampoline
    (0x008777, True, False), (0x00B7E8, True, False), (0x008BEF, True, False),
    (0x0072EB, True, False, 'par_nmi'),
    # WRAM cheat stub templates copied by $A23C (code, never executed in place)
    (0x00A467, True, False), (0x00A472, True, False), (0x00A484, True, False),
]

# Resolved indirect jumps: instruction address -> [targets]
INDIRECT = {
    0x009F16: [0x9F19, 0x9F1C, 0x9F1F, 0x9F22],   # jmp ($614D): action by item type (type*3)
    0x0072A4: [],                                 # jmp ($614D) in the NMI: to be resolved
    0x007313: [0x7316, 0x7319, 0x731C, 0x731F],   # jmp ($61B6): trainer mode (=, <, >=, !=)
    0x001017: [],                                 # jmp ($FFFC): game RESET (BIOS exit)
    0x00728B: [],                                 # jmp ($6180): game's original NMI
    0x009DEE: [],                                 # jml [$61C2]: menu item handler (see menus)
}

# Targets outside the BIOS (do not follow)
EXTERNAL = set()

# M/X state on routine entry (if different from the caller) / on return
CALLSTATE = {}
RETSTATE = {}
NORETURN = set()

# Known data: (CPU address, length)
DATA = [
    (0x009729, 0x24),    # table used by routine $96F0 (lda $009729,x)
    (0x009588, 0xCD),    # test screen texts "RAPID HANDS TREV"
    (0x00A566, 0x11),    # string
    (0x00A7F6, 0x74),    # labels "CUSTOM CHIP / COUNTRY / VERSION NO ..."
    (0x00A98C, 0x10),    # 16-byte table (permutation of 0-F)
    (0x00AB55, 0x98),    # FATAL ERROR / CLEAN THE EDGE CONNECTOR texts
    (0x00BD32, 0x100),   # character conversion table
]

# Menu record area (contiguous linked lists)
MENU_START, MENU_END = 0xC17D, 0xC77C
# Menu lists embedded in the code: (start, end)
MENU_EXTRA = [(0x8BDA, 0x8BEF), (0xB7D3, 0xB7E8)]
DATA += [(a, b - a) for a, b in MENU_EXTRA]

# Code data blocks to emit as strings (subset of DATA)
TEXT_DATA = [(0x009588, 0xCD), (0x00A566, 0x11), (0x00A7F6, 0x74), (0x00AB55, 0x98)]

# 16-bit pointers into another bank: instruction address (U) -> bank
PTR_BANK = {
    0x009A06: 0x02,   # lda #cheat description masks ($02:A46A in U)
    0x009A4D: 0x02,   # lda #description word table ($02:B137 in U)
}

# Manual names: address (U) -> name
NAMES = {
    0x02A46A: 'cheat_desc_masks',
    0x02B137: 'cheat_desc_words',
    0x00D500: 'pclink_ctrl',
    0x00D501: 'pclink_status',
    0x00D509: 'pclink_strobe',
}


def adapt(rom):
    """Version-dependent adjustments (U/G), without modifying the global lists.
    The menus+texts area ends at the PC link code, whose position varies
    (U: $D4B4, G: $D4C5). -> (version, extra data, extra seeds, PC link start)"""
    sig = bytes.fromhex('08e220a900eb20')
    i = rom.find(sig, 0x4000, 0x8000)
    assert i > 0, 'PC link code not found'
    pclink = 0x8000 + i
    return ('G' if b'V1.0G' in rom else 'U',
            [(MENU_END, pclink - MENU_END)],     # texts (zero-terminated strings)
            [(pclink, True, True)],              # PC link routines
            pclink)
