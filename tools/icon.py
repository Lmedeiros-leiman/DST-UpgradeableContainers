#!/usr/bin/env python3
"""Build modicon.tex and modicon.xml from the game's own inventory images.

The icon is a 3x3 of inventory slots: boards in the 8 border slots, a chest in
the center, the gesture that grows a chest. 128x128, DXT5 with mipmaps,
premultiplied alpha, like other DST mod icons.

Needs Pillow and ImageMagick (`magick`). Usage, from the mod root:
    tools/icon.py "<DST install>/data/databundles/images.zip"
"""
import io
import os
import re
import struct
import subprocess
import sys
import tempfile
import zipfile

from PIL import Image, ImageDraw, ImageFilter

SIZE = 128
FOURCC = {0: b"DXT1", 1: b"DXT3", 2: b"DXT5"}
CODE = {v: k for k, v in FOURCC.items()}


# KTEX ------------------------------------------------------------------------

def dds_header(w, h, fourcc, size, mips=1):
    hdr = struct.pack("<4sIIIIIII", b"DDS ", 124, 0x21007 if mips > 1 else 0x1007, h, w, size, 0, mips)
    hdr += b"\0" * 44
    hdr += struct.pack("<II4sIIIII", 32, 0x4, fourcc, 0, 0, 0, 0, 0)
    return hdr + struct.pack("<IIIII", 0x401008 if mips > 1 else 0x1000, 0, 0, 0, 0)


def read_ktex(data):
    """Top mip of a KTEX as an RGBA image, right way up."""
    assert data[:4] == b"KTEX"
    (bits,) = struct.unpack("<I", data[4:8])
    fmt, mips = (bits >> 4) & 0x1F, (bits >> 13) & 0x1F
    w, h, _, size = struct.unpack("<HHHI", data[8:18])
    blob = data[8 + 10 * mips:8 + 10 * mips + size]
    img = Image.open(io.BytesIO(dds_header(w, h, FOURCC[fmt], size) + blob)).convert("RGBA")
    return img.transpose(Image.FLIP_TOP_BOTTOM)


def write_ktex(img, path):
    """DXT5 KTEX with a full mip chain, stored bottom-up as the game expects."""
    img = img.transpose(Image.FLIP_TOP_BOTTOM)
    with tempfile.TemporaryDirectory() as tmp:
        png, dds = os.path.join(tmp, "in.png"), os.path.join(tmp, "out.dds")
        img.save(png)
        subprocess.run(["magick", png, "-define", "dds:compression=dxt5", "-define", "dds:mipmaps=8",
                        "-define", "dds:cluster-fit=true", dds], check=True)
        data = open(dds, "rb").read()
    h, w = struct.unpack("<II", data[12:20])
    mips = struct.unpack("<I", data[28:32])[0] or 1
    assert data[84:88] == b"DXT5", data[84:88]
    blob = data[128:]
    headers, payload, off = b"", b"", 0
    for level in range(mips):
        mw, mh = max(1, w >> level), max(1, h >> level)
        size = max(1, (mw + 3) // 4) * max(1, (mh + 3) // 4) * 16
        headers += struct.pack("<HHHI", mw, mh, 0, size)
        payload += blob[off:off + size]
        off += size
    bits = 0 | (CODE[b"DXT5"] << 4) | (1 << 9) | (mips << 13) | (0 << 18) | (0xFFF << 20)
    with open(path, "wb") as f:
        f.write(b"KTEX" + struct.pack("<I", bits) + headers + payload)


# Game images ---------------------------------------------------------------

class Atlases:
    def __init__(self, zip_path):
        self.zip = zipfile.ZipFile(zip_path)
        self.textures = {}

    def element(self, atlas, name):
        xml = self.zip.read("images/%s.xml" % atlas).decode("utf-8")
        tex = re.search(r'Texture filename="([^"]+)"', xml).group(1)
        u1, u2, v1, v2 = map(float, re.search(
            r'name="%s"\s+u1="([\d.]+)"\s+u2="([\d.]+)"\s+v1="([\d.]+)"\s+v2="([\d.]+)"' % re.escape(name), xml).groups())
        if tex not in self.textures:
            self.textures[tex] = read_ktex(self.zip.read("images/" + tex))
        img = self.textures[tex]
        w, h = img.size
        return img.crop((round(u1 * w), round((1 - v2) * h), round(u2 * w), round((1 - v1) * h)))

    def find(self, name):
        for entry in self.zip.namelist():
            if re.fullmatch(r"images/inventoryimages\d*\.xml", entry) and ('name="%s"' % name) in self.zip.read(entry).decode("utf-8"):
                return self.element(entry[7:-4], name)
        raise KeyError(name)


# Icon ------------------------------------------------------------------------

def put(canvas, img, size, cx, cy):
    im = img.resize((size, size), Image.LANCZOS)
    canvas.alpha_composite(im, (round(cx - size / 2), round(cy - size / 2)))


def outline(img, rgb, width):
    o = Image.new("RGBA", img.size, rgb + (255,))
    o.putalpha(img.getchannel("A").filter(ImageFilter.MaxFilter(width * 2 + 1)))
    o.alpha_composite(img)
    return o


def build(atlases):
    chest, boards = atlases.find("treasurechest.tex"), atlases.find("boards.tex")
    slot = atlases.element("hud", "inv_slot.tex")
    # Panel drawn at 4x and scaled down, so its rounded corners are smooth.
    k = 4
    big = Image.new("RGBA", (SIZE * k, SIZE * k), (0, 0, 0, 0))
    d = ImageDraw.Draw(big)
    d.rounded_rectangle((2 * k, 2 * k, (SIZE - 2) * k - 1, (SIZE - 2) * k - 1), 14 * k, fill=(46, 36, 28, 255), outline=(20, 14, 10, 255), width=3 * k)
    d.rounded_rectangle((6 * k, 6 * k, (SIZE - 6) * k - 1, (SIZE - 6) * k - 1), 11 * k, outline=(122, 92, 60, 255), width=2 * k)
    icon = big.resize((SIZE, SIZE), Image.LANCZOS)
    step = 37
    for i in range(3):
        for j in range(3):
            x, y = SIZE // 2 + (i - 1) * step, SIZE // 2 + (j - 1) * step
            put(icon, slot, 36, x, y)
            if (i, j) != (1, 1):
                put(icon, boards, 30, x, y)
    # The chest is the subject: larger than a cell, on a pale halo so it
    # reads at list size against the cream slots around it.
    size = 60
    chest = outline(chest.resize((size, size), Image.LANCZOS), (20, 14, 10), 1)
    pad = 8
    alpha = Image.new("L", (size + 2 * pad, size + 2 * pad), 0)
    alpha.paste(chest.getchannel("A"), (pad, pad))
    rim = alpha.filter(ImageFilter.GaussianBlur(3)).point(lambda v: 255 if v > 40 else 0)
    halo = Image.new("RGBA", alpha.size, (238, 212, 170, 255))
    halo.putalpha(rim.filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(3)).point(lambda v: v * 4 // 5))
    corner = (SIZE // 2 - size // 2, SIZE // 2 - size // 2)
    icon.alpha_composite(halo, (corner[0] - pad, corner[1] - pad))
    icon.alpha_composite(chest, corner)
    return icon


def premultiply(img):
    out = Image.new("RGBA", img.size)
    px, src = out.load(), img.load()
    for y in range(img.height):
        for x in range(img.width):
            pr, pg, pb, pa = src[x, y]
            px[x, y] = (pr * pa // 255, pg * pa // 255, pb * pa // 255, pa)
    return out


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    icon = build(Atlases(sys.argv[1]))
    icon.save(os.path.join(root, "modicon.png"))
    write_ktex(premultiply(icon), os.path.join(root, "modicon.tex"))
    with open(os.path.join(root, "modicon.xml"), "w") as f:
        f.write('<Atlas><Texture filename="modicon.tex" />\n'
                '    <Elements><Element name="modicon.tex" u1="0" u2="1" v1="0" v2="1" />\n'
                '</Elements></Atlas>\n')
    print("wrote modicon.tex, modicon.xml, modicon.png")


if __name__ == "__main__":
    main()
