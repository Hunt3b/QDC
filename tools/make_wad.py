#!/usr/bin/env python3
"""Build maps/qdc.wad, the texture file the test map is compiled with.

The textures come from LibreQuake (BSD licence), so nothing from id's Quake
data ends up in this repository. They are converted to the Quake palette.

Usage:
    python tools/make_wad.py <LibreQuake folder> <output.wad>

You only need this if you change which textures the map uses. The ready-made
map in qdc/maps already has its textures inside it.
"""
import struct
import sys
from pathlib import Path

import numpy as np
from PIL import Image

# name in the wad -> file inside LibreQuake/texture-wads
TEXTURES = {
    "qdc_floor": "lq_medieval/med_csl_flr4_4.png",
    "qdc_wall": "lq_medieval/med_csl_brk14.png",
    "qdc_wall2": "lq_medieval/med_csl_brk17.png",
    "qdc_ceil": "lq_medieval/med_brk9_ceil1a.png",
    "qdc_trim": "lq_medieval/med_trim3_1.png",
    "qdc_dais": "lq_medieval/med_csl_flr5_1.png",
    "qdc_cobble": "lq_terra/med_cobstn1_1.png",
    "qdc_rock": "lq_terra/med_rock2.png",
    "qdc_wood": "lq_wood/med_wood2_plk1.png",
    "qdc_roof": "lq_medieval/med_roof1.png",
    "qdc_grate": "lq_medieval/med_rmet_slat.png",
    "qdc_metal": "lq_medieval/med_rmet.png",
    "qdc_portal": "lq_flesh/flesh_rot1_1.png",
}


def load_palette(lq_root: Path) -> np.ndarray:
    pal = (lq_root / "lq1" / "gfx" / "palette.lmp").read_bytes()
    return np.frombuffer(pal, dtype=np.uint8).reshape(256, 3).astype(np.int32)


def quantize(rgb: np.ndarray, pal: np.ndarray) -> np.ndarray:
    # Only use the first 224 colours: the rest glow in the dark in Quake.
    usable = pal[:224]
    flat = rgb.reshape(-1, 3).astype(np.int32)
    out = np.empty(len(flat), dtype=np.uint8)
    step = 4096
    for i in range(0, len(flat), step):
        chunk = flat[i:i + step]
        d = ((chunk[:, None, :] - usable[None, :, :]) ** 2).sum(axis=2)
        out[i:i + step] = d.argmin(axis=1)
    return out.reshape(rgb.shape[:2])


def miptex(name: str, img: Image.Image, pal: np.ndarray) -> bytes:
    img = img.convert("RGB")
    w, h = img.size
    levels = []
    for lvl in range(4):
        scaled = img.resize((w >> lvl, h >> lvl), Image.BOX) if lvl else img
        levels.append(quantize(np.asarray(scaled), pal).tobytes())
    header_size = 16 + 4 + 4 + 16
    offsets = []
    pos = header_size
    for data in levels:
        offsets.append(pos)
        pos += len(data)
    out = struct.pack("<16sII4I", name.encode()[:15].ljust(16, b"\0"), w, h, *offsets)
    return out + b"".join(levels)


def main():
    lq_root = Path(sys.argv[1])
    out_path = Path(sys.argv[2])
    pal = load_palette(lq_root)
    lumps = []
    for name, rel in TEXTURES.items():
        img = Image.open(lq_root / "texture-wads" / rel)
        lumps.append((name, miptex(name, img, pal)))

    body = b""
    directory = b""
    offset = 12
    for name, data in lumps:
        directory += struct.pack("<IIIBBH16s", offset, len(data), len(data), 0x44, 0, 0,
                                 name.encode().ljust(16, b"\0"))
        body += data
        offset += len(data)
    header = struct.pack("<4sII", b"WAD2", len(lumps), offset)
    out_path.write_bytes(header + body + directory)
    print(f"wrote {out_path} with {len(lumps)} textures")


if __name__ == "__main__":
    main()
