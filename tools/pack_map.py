#!/usr/bin/env python3
"""Puts a map's coloured light (.lit) inside its .bsp and packs the two into one small file.

    python3 tools/pack_map.py qdc_marrow ...      after tools/build_map.sh

The engine unpacks it by itself. A map that is packed already is left alone."""
import lzma
import os
import struct
import sys

MAPS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "qdc", "maps")
for name in sys.argv[1:]:
    bsp, lit = (os.path.join(MAPS, name + e) for e in (".bsp", ".lit"))
    data = open(bsp, "rb").read()
    if data[:1] == b"\xfd":
        print(name, "is packed already")
        continue
    was = len(data)
    if os.path.exists(lit):
        light = open(lit, "rb").read()
        assert light[:4] == b"QLIT"
        end = max(sum(struct.unpack_from("<ii", data, 4 + 8 * i)) for i in range(15))
        end = (end + 3) & ~3
        data = data[:end].ljust(end, b"\0") + b"BSPX" + struct.pack("<i24sii", 1, b"RGBLIGHTING", end + 40, len(light) - 8) + light[8:]
    small = lzma.compress(data, format=lzma.FORMAT_XZ, check=lzma.CHECK_CRC32, filters=[dict(id=lzma.FILTER_LZMA2, preset=9 | lzma.PRESET_EXTREME, dict_size=64 << 20)])
    open(bsp, "wb").write(small)
    if os.path.exists(lit):
        os.remove(lit)
    print(f"{name}: {was} -> {len(small)}")
