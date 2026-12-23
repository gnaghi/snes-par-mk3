"""Standard names of the SNES I/O registers (A bus, banks $00-$3F) and of the LZ95G72."""

REGS = {
    0x2100: 'INIDISP', 0x2101: 'OBSEL', 0x2102: 'OAMADDL', 0x2103: 'OAMADDH', 0x2104: 'OAMDATA',
    0x2105: 'BGMODE', 0x2106: 'MOSAIC', 0x2107: 'BG1SC', 0x2108: 'BG2SC', 0x2109: 'BG3SC',
    0x210A: 'BG4SC', 0x210B: 'BG12NBA', 0x210C: 'BG34NBA', 0x210D: 'BG1HOFS', 0x210E: 'BG1VOFS',
    0x210F: 'BG2HOFS', 0x2110: 'BG2VOFS', 0x2111: 'BG3HOFS', 0x2112: 'BG3VOFS', 0x2113: 'BG4HOFS',
    0x2114: 'BG4VOFS', 0x2115: 'VMAIN', 0x2116: 'VMADDL', 0x2117: 'VMADDH', 0x2118: 'VMDATAL',
    0x2119: 'VMDATAH', 0x211A: 'M7SEL', 0x211B: 'M7A', 0x211C: 'M7B', 0x211D: 'M7C', 0x211E: 'M7D',
    0x211F: 'M7X', 0x2120: 'M7Y', 0x2121: 'CGADD', 0x2122: 'CGDATA', 0x2123: 'W12SEL',
    0x2124: 'W34SEL', 0x2125: 'WOBJSEL', 0x2126: 'WH0', 0x2127: 'WH1', 0x2128: 'WH2', 0x2129: 'WH3',
    0x212A: 'WBGLOG', 0x212B: 'WOBJLOG', 0x212C: 'TM', 0x212D: 'TS', 0x212E: 'TMW', 0x212F: 'TSW',
    0x2130: 'CGWSEL', 0x2131: 'CGADSUB', 0x2132: 'COLDATA', 0x2133: 'SETINI', 0x2134: 'MPYL',
    0x2135: 'MPYM', 0x2136: 'MPYH', 0x2137: 'SLHV', 0x2138: 'RDOAM', 0x2139: 'RDVRAML',
    0x213A: 'RDVRAMH', 0x213B: 'RDCGRAM', 0x213C: 'OPHCT', 0x213D: 'OPVCT', 0x213E: 'STAT77',
    0x213F: 'STAT78', 0x2140: 'APUIO0', 0x2141: 'APUIO1', 0x2142: 'APUIO2', 0x2143: 'APUIO3',
    0x2180: 'WMDATA', 0x2181: 'WMADDL', 0x2182: 'WMADDM', 0x2183: 'WMADDH',
    0x4016: 'JOYSER0', 0x4017: 'JOYSER1',
    0x4200: 'NMITIMEN', 0x4201: 'WRIO', 0x4202: 'WRMPYA', 0x4203: 'WRMPYB', 0x4204: 'WRDIVL',
    0x4205: 'WRDIVH', 0x4206: 'WRDIVB', 0x4207: 'HTIMEL', 0x4208: 'HTIMEH', 0x4209: 'VTIMEL',
    0x420A: 'VTIMEH', 0x420B: 'MDMAEN', 0x420C: 'HDMAEN', 0x420D: 'MEMSEL', 0x4210: 'RDNMI',
    0x4211: 'TIMEUP', 0x4212: 'HVBJOY', 0x4213: 'RDIO', 0x4214: 'RDDIVL', 0x4215: 'RDDIVH',
    0x4216: 'RDMPYL', 0x4217: 'RDMPYH', 0x4218: 'JOY1L', 0x4219: 'JOY1H', 0x421A: 'JOY2L',
    0x421B: 'JOY2H', 0x421C: 'JOY3L', 0x421D: 'JOY3H', 0x421E: 'JOY4L', 0x421F: 'JOY4H',
}
for ch in range(8):
    for off, n in ((0, 'DMAP'), (1, 'BBAD'), (2, 'A1TL'), (3, 'A1TH'), (4, 'A1B'), (5, 'DASL'),
                   (6, 'DASH'), (7, 'DASB'), (8, 'A2AL'), (9, 'A2AH'), (0xA, 'NLTR')):
        REGS[0x4300 | ch << 4 | off] = f'{n}{ch}'

# LZ95G72 registers (write-only) — 24-bit addresses
PAR = {0x100000 + 4 * i + k: f'PAR_SLOT{i}_{("DTA", "LO", "MID", "HI")[k]}' for i in range(7) for k in range(4)}
PAR.update({
    0x10001C: 'PAR_CTRL_A',      # bit4: game visible; bits7:6: forced video (01 NTSC, 10 PAL)
    0x10001D: 'PAR_CTRL_A_1D',   # written as 0 (partial "code 7")
    0x10001E: 'PAR_CTRL_A_1E',
    0x10001F: 'PAR_CTRL_A_1F',
    0x10003C: 'PAR_CTRL_B',      # <- 1: switch to game mode
    0x206000: 'PAR_CTRL_C',      # bit0: 1 = SRAM write-protected (hypothesis H-CC)
    0x086000: 'PAR_LEDS',        # bits 0/1: LEDs
})
