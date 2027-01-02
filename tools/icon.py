#!/usr/bin/env python3
"""Build the mod icon and the Workshop preview from the game's own art.

The vanilla wooden chest frame surrounds a 3x3 grid of HUD slots, with boards
around a chest in the center. The center chest is rendered in its "closed"
pose from the game's animation files.

Writes, in the mod root:
    modicon.tex, modicon.xml   128x128 DXT5 with mipmaps, premultiplied alpha
    modicon.png                512x512 Workshop preview (not shipped in the mod)

Needs Pillow and ImageMagick (`magick`). Usage, from the mod root:
    tools/icon.py "<DST install>/data"
"""
import io
import os
import struct
import subprocess
import sys
import tempfile
import xml.etree.ElementTree as ET
import zipfile

from PIL import Image

ICON, PREVIEW = 128, 512
FOURCC = {0: b"DXT1", 1: b"DXT3", 2: b"DXT5"}
CODE = {v: k for k, v in FOURCC.items()}


# KTEX ------------------------------------------------------------------------

def dds_header(w, h, fourcc, size):
    hdr = struct.pack("<4sIIIIIII", b"DDS ", 124, 0x1007, h, w, size, 0, 1) + b"\0" * 44
    hdr += struct.pack("<II4sIIIII", 32, 0x4, fourcc, 0, 0, 0, 0, 0)
    return hdr + struct.pack("<IIIII", 0x1000, 0, 0, 0, 0)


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
    bits = (CODE[b"DXT5"] << 4) | (1 << 9) | (mips << 13) | (0xFFF << 20)
    with open(path, "wb") as f:
        f.write(b"KTEX" + struct.pack("<I", bits) + headers + payload)


# Anim ------------------------------------------------------------------------

class Reader:
    def __init__(self, data):
        self.d, self.o = data, 0

    def u8(self):
        self.o += 1
        return self.d[self.o - 1]

    def u32(self):
        self.o += 4
        return struct.unpack_from("<I", self.d, self.o - 4)[0]

    def f32(self, n):
        self.o += 4 * n
        return struct.unpack_from("<%df" % n, self.d, self.o - 4 * n)

    def string(self):
        n = self.u32()
        self.o += n
        return self.d[self.o - n:self.o].decode("latin1")


def read_build(data):
    """Symbol hash -> [(frame number, first vertex, vertex count)], vertices, names."""
    r = Reader(data)
    assert data[:4] == b"BILD"
    r.o = 8
    nsym = r.u32()
    r.u32()
    r.string()
    for _ in range(r.u32()):
        r.string()
    syms = {}
    for _ in range(nsym):
        h, frames = r.u32(), []
        for _ in range(r.u32()):
            num = r.u32()
            r.u32()
            r.f32(4)
            frames.append((num, r.u32(), r.u32()))
        syms[h] = frames
    verts = [r.f32(6) for _ in range(r.u32())]
    names = {}
    for _ in range(r.u32()):
        h = r.u32()
        names[h] = r.string()
    return syms, verts, names


def read_anim(data, name):
    """Elements of frame 0 of the named animation: (symbol, frame, matrix)."""
    r = Reader(data)
    assert data[:4] == b"ANIM"
    r.o = 20
    found = None
    for _ in range(r.u32()):
        anim = r.string()
        r.u8()
        r.u32()
        r.f32(1)
        frames = []
        for _ in range(r.u32()):
            r.f32(4)
            for _ in range(r.u32()):
                r.u32()
            elements = []
            for _ in range(r.u32()):
                sym, num = r.u32(), r.u32()
                r.u32()
                elements.append((sym, num, r.f32(7)[:6]))
            frames.append(elements)
        if anim == name and found is None:
            found = frames[0]
    return found


def render(anim_zip, anim_name, scale, hide=()):
    """One frame, composed like the game: each symbol piece cut from the atlas
    by its UVs, placed by its vertices, then moved by the element's matrix."""
    z = zipfile.ZipFile(anim_zip)
    atlas = read_ktex(z.read("atlas-0.tex"))
    syms, verts, names = read_build(z.read("build.bin"))
    side = 2048
    out = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    W, H = atlas.size
    for sym, num, (a, b, c, d, tx, ty) in reversed(read_anim(z.read("anim.bin"), anim_name)):
        if sym not in syms or names.get(sym) in hide:
            continue
        frame = max((f for f in syms[sym] if f[0] <= num), key=lambda f: f[0], default=syms[sym][0])
        vs = verts[frame[1]:frame[1] + frame[2]]
        xs, ys, us, vv = [v[0] for v in vs], [v[1] for v in vs], [v[3] for v in vs], [v[4] for v in vs]
        piece = atlas.crop((round(min(us) * W), round((1 - max(vv)) * H), round(max(us) * W), round((1 - min(vv)) * H)))
        w, h = max(1, round((max(xs) - min(xs)) * scale)), max(1, round((max(ys) - min(ys)) * scale))
        piece = piece.resize((w, h), Image.LANCZOS)
        det = a * d - b * c
        if abs(det) < 1e-9:
            continue
        ia, ib, ic, id_ = d / det, -b / det, -c / det, a / det
        ox, oy = side / 2 + tx * scale, side / 2 + ty * scale
        x0, y0 = min(xs) * scale, min(ys) * scale
        coeffs = (ia, ic, -(ia * ox + ic * oy) - x0, ib, id_, -(ib * ox + id_ * oy) - y0)
        out.alpha_composite(piece.transform(out.size, Image.AFFINE, coeffs, Image.BICUBIC))
    return out.crop(out.getbbox())


# Icon ------------------------------------------------------------------------

def atlas_element(archive, atlas_name, element_name):
    atlas = ET.fromstring(archive.read(f"images/{atlas_name}.xml"))
    texture = atlas.find("Texture").attrib["filename"]
    img = read_ktex(archive.read(f"images/{texture}"))
    element = atlas.find(f"Elements/Element[@name='{element_name}']")
    u1, u2, v1, v2 = (float(element.attrib[key]) for key in ("u1", "u2", "v1", "v2"))
    return img.crop((round(u1 * img.width), round((1 - v2) * img.height),
                     round(u2 * img.width), round((1 - v1) * img.height)))


def put(canvas, img, width, cx, cy):
    img = img.resize((width, round(img.height * width / img.width)), Image.LANCZOS)
    canvas.alpha_composite(img, (round(cx - img.width / 2), round(cy - img.height / 2)))


def build(data_dir):
    anim = os.path.join(data_dir, "anim")
    chest = render(os.path.join(anim, "treasure_chest.zip"), "closed", 2, hide=("sparkle", "chest_shadow"))
    with zipfile.ZipFile(os.path.join(anim, "ui_chest_3x3.zip")) as archive:
        frame = read_ktex(archive.read("atlas-0.tex"))
    frame = frame.crop(frame.getbbox())
    with zipfile.ZipFile(os.path.join(data_dir, "databundles", "images.zip")) as archive:
        slot = atlas_element(archive, "hud", "inv_slot.tex")
        boards = atlas_element(archive, "inventoryimages1", "boards.tex")

    img = Image.new("RGBA", (PREVIEW, PREVIEW))
    # The slot grid spans (26, 42) to (284, 290) within the 309x336 frame art.
    scale = PREVIEW / frame.height
    frame_width = round(frame.width * scale)
    put(img, frame, frame_width, PREVIEW / 2, PREVIEW / 2)
    left = (PREVIEW - frame_width) / 2 + 26 * scale
    top = 42 * scale
    step_x, step_y = (284 - 26) * scale / 3, (290 - 42) * scale / 3
    for row in range(3):
        for col in range(3):
            x = left + (col + 0.5) * step_x
            y = top + (row + 0.5) * step_y
            put(img, slot, round(step_x - PREVIEW / ICON), x, y)
            if (row, col) != (1, 1):
                put(img, boards, round(step_x * 0.74), x, y)
    # Bigger than its slot and drawn last, so it stands out at mod list size.
    put(img, chest, round(step_x * 1.22), left + 1.5 * step_x, top + 1.5 * step_y)
    return img


def premultiply(img):
    out = Image.new("RGBA", img.size)
    px, src = out.load(), img.load()
    for y in range(img.height):
        for x in range(img.width):
            r, g, b, a = src[x, y]
            px[x, y] = (r * a // 255, g * a // 255, b * a // 255, a)
    return out


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    preview = build(sys.argv[1])
    preview.save(os.path.join(root, "modicon.png"))
    write_ktex(premultiply(preview.resize((ICON, ICON), Image.LANCZOS)), os.path.join(root, "modicon.tex"))
    with open(os.path.join(root, "modicon.xml"), "w") as f:
        f.write('<Atlas><Texture filename="modicon.tex" />\n'
                '    <Elements><Element name="modicon.tex" u1="0" u2="1" v1="0" v2="1" />\n'
                '</Elements></Atlas>\n')
    print("wrote modicon.tex, modicon.xml (128) and modicon.png (512 Workshop preview)")


if __name__ == "__main__":
    main()
