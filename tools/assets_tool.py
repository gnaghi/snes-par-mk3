"""Bank 1 graphics assets: extraction, PNG previews, back-conversion.

    python tools/assets_tool.py extract [rom]   extracts assets/gfx/*.pal|chr|bin + *.png from the dump
    python tools/assets_tool.py png2bin         regenerates the .pal/.chr files from edited .png files

The binary files (.pal, .chr, .bin) are the ones build.py assembles (.incbin).
The PNGs are editable indexed images:
  * tiles: each pixel's index IS the tile color value (0..2^bpp-1);
    the PNG palette is for display only; tiles are laid out in rows of "cols";
  * palettes: strips of 16 colors (one row per sub-palette), 8x8 pixels per color;
    lossless BGR555 <-> RGB888 conversion (v8 = v5<<3 | v5>>2, v5 = v8>>3).
Each asset's description (address, size, format) is in tools/assets_spec.py.
"""
import os, sys
from PIL import Image
import assets_spec

HERE = os.path.dirname(os.path.abspath(__file__))
GFX = os.path.normpath(os.path.join(HERE, '..', 'assets', 'gfx'))
EXT = {'pal': 'pal', 'chr1': 'chr', 'chr2': 'chr', 'chr4': 'chr', 'chr8': 'chr', 'raw': 'bin'}
BPP = {'chr1': 1, 'chr2': 2, 'chr4': 4, 'chr8': 8}


# ------------------------------------------------------------------ colors
def bgr555_to_rgb(w):
    r, g, b = w & 31, (w >> 5) & 31, (w >> 10) & 31
    return tuple((c << 3) | (c >> 2) for c in (r, g, b))


def rgb_to_bgr555(rgb):
    r, g, b = (c >> 3 for c in rgb[:3])
    return r | g << 5 | b << 10


def pal_png(data):
    n = len(data) // 2
    rows = (n + 15) // 16
    img = Image.new('RGB', (16 * 8, rows * 8))
    for i in range(n):
        w = data[2 * i] | data[2 * i + 1] << 8
        assert not w & 0x8000, 'color bit 15 set: not representable in PNG'
        img.paste(bgr555_to_rgb(w), ((i % 16) * 8, (i // 16) * 8, (i % 16) * 8 + 8, (i // 16) * 8 + 8))
    return img


def png_pal(img, n):
    img = img.convert('RGB')
    out = bytearray()
    for i in range(n):
        w = rgb_to_bgr555(img.getpixel(((i % 16) * 8 + 4, (i // 16) * 8 + 4)))
        out += bytes([w & 0xFF, w >> 8])
    return bytes(out)


# ------------------------------------------------------------------ tiles
def decode_tile(data, bpp):
    """-> 64 color indices (row by row)."""
    px = [0] * 64
    if bpp == 1:
        for y in range(8):
            for x in range(8):
                px[y * 8 + x] = (data[y] >> (7 - x)) & 1
        return px
    for y in range(8):
        for p in range(bpp):
            byte = data[(p // 2) * 16 + y * 2 + (p & 1)]
            for x in range(8):
                px[y * 8 + x] |= ((byte >> (7 - x)) & 1) << p
    return px


def encode_tile(px, bpp):
    if bpp == 1:
        return bytes(sum(((px[y * 8 + x] & 1) << (7 - x)) for x in range(8)) for y in range(8))
    out = bytearray(8 * bpp)
    for y in range(8):
        for p in range(bpp):
            out[(p // 2) * 16 + y * 2 + (p & 1)] = sum((((px[y * 8 + x] >> p) & 1) << (7 - x)) for x in range(8))
    return bytes(out)


def chr_png(data, bpp, cols, palette_rgb):
    size = 8 * bpp
    n = len(data) // size
    rows = (n + cols - 1) // cols
    img = Image.new('P', (cols * 8, rows * 8), 0)
    flat = []
    for c in palette_rgb[:256]:
        flat += c
    img.putpalette(flat + [0] * (768 - len(flat)))
    for t in range(n):
        px = decode_tile(data[t * size:(t + 1) * size], bpp)
        tx, ty = (t % cols) * 8, (t // cols) * 8
        for i, v in enumerate(px):
            img.putpixel((tx + i % 8, ty + i // 8), v)
    return img


def png_chr(img, bpp, cols, tiles):
    assert img.mode == 'P', 'the tile PNG must stay in indexed-color mode'
    out = bytearray()
    for t in range(tiles):
        tx, ty = (t % cols) * 8, (t // cols) * 8
        px = [img.getpixel((tx + i % 8, ty + i // 8)) for i in range(64)]
        assert max(px) < (1 << bpp), f'color index > {(1 << bpp) - 1} in tile {t}'
        out += encode_tile(px, bpp)
    return bytes(out)


# ------------------------------------------------------------------ assets
def entries():
    return [e for e in assets_spec.ASSETS if e[3] != 'fill']


def palette_for(params, bank1):
    """Preview RGB colors for a tile asset."""
    name = params.get('palette')
    pal = next((e for e in assets_spec.ASSETS if e[2] == name), None)
    if pal is None:
        return [(i * 85 % 256,) * 3 for i in range(256)]
    o = pal[0] - 0x018000
    data = bank1[o:o + pal[1]]
    cols = [bgr555_to_rgb(data[2 * i] | data[2 * i + 1] << 8) for i in range(len(data) // 2)]
    off = params.get('pal_offset', 0)
    cols = cols[off:] + cols[:off]
    return (cols + [(255, 0, 255)] * 256)[:256]


def to_png(fmt, data, params, bank1):
    if fmt == 'pal':
        return pal_png(data)
    if fmt in BPP:
        return chr_png(data, BPP[fmt], params.get('cols', 16), palette_for(params, bank1))
    return None


def from_png(fmt, img, length, params):
    if fmt == 'pal':
        return png_pal(img, length // 2)
    return png_chr(img, BPP[fmt], params.get('cols', 16), length // (8 * BPP[fmt]))


def extract(rom, outdir=GFX):
    """Writes the bank 1 assets and checks the PNG -> binary round trip."""
    os.makedirs(outdir, exist_ok=True)
    bank1 = rom[0x8000:0x10000]
    for addr, ln, fn, fmt, params, com in entries():
        data = bank1[addr - 0x018000:addr - 0x018000 + ln]
        open(os.path.join(outdir, f'{fn}.{EXT[fmt]}'), 'wb').write(data)
        img = to_png(fmt, data, params, bank1)
        if img is not None:
            img.save(os.path.join(outdir, f'{fn}.png'))
            back = from_png(fmt, Image.open(os.path.join(outdir, f'{fn}.png')), ln, params)
            assert back == data, f'inexact PNG round trip for {fn}'


def png2bin(outdir=GFX):
    changed = 0
    for addr, ln, fn, fmt, params, com in entries():
        png = os.path.join(outdir, f'{fn}.png')
        if not os.path.exists(png):
            continue
        data = from_png(fmt, Image.open(png), ln, params)
        path = os.path.join(outdir, f'{fn}.{EXT[fmt]}')
        if open(path, 'rb').read() != data:
            open(path, 'wb').write(data)
            changed += 1
            print('updated:', os.path.basename(path))
    print(f'{changed} file(s) regenerated from the PNGs')


if __name__ == '__main__':
    cmd = sys.argv[1] if len(sys.argv) > 1 else 'extract'
    if cmd == 'extract':
        rom_path = sys.argv[2] if len(sys.argv) > 2 else os.path.join(
            HERE, '..', '..', 'REF1080-SNES-Pro-Action-Replay-Mk3', 'Pro Action Replay Mk3 BIOS (v1.0u).bin')
        extract(open(rom_path, 'rb').read())
        print('assets extracted to', GFX)
    elif cmd == 'png2bin':
        png2bin()
    else:
        sys.exit(__doc__)
