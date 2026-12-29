#!/usr/bin/env python3
"""Packs the finished maps, as the last step before a round is published.

    python3 installer/pack_maps.py [folder of QDC]          pack what isn't packed yet
    python3 installer/pack_maps.py --check [folder of QDC]  only say whether all are packed

qdc/maps/*.bsp and *.lit keep their names, but hold an .xz stream inside. FTEQW looks
at the first bytes of these files, not at their names, and unpacks them by itself.
GitHub sends them as they are, so an update is about a sixth of the size.
The same map always gives the same packed file, so an unchanged map is never sent again.
Other files must stay as they are: the engine doesn't unpack pictures, for one.
"""
import glob
import lzma
import os
import sys
from concurrent.futures import ProcessPoolExecutor

MAGIC = b"\xfd7zXZ\0"
STARTS = {".bsp": (b"BSP2", b"\x1d\0\0\0", b"2PSB"), ".lit": (b"QLIT",)}


def pack(path):
    with open(path, "rb") as f:
        raw = f.read()
    if raw.startswith(MAGIC):
        lzma.decompress(raw)        # complains when it is damaged
        return path, len(raw), len(raw)
    if not raw.startswith(STARTS[os.path.splitext(path)[1]]):
        raise SystemExit(path + " doesn't look like a finished map")
    # CRC32, because the engine's small unpacker doesn't know the usual CRC64.
    small = lzma.compress(raw, check=lzma.CHECK_CRC32, preset=9 | lzma.PRESET_EXTREME)
    if lzma.decompress(small) != raw:
        raise SystemExit(path + " didn't survive packing")
    with open(path + ".new", "wb") as f:
        f.write(small)
    os.replace(path + ".new", path)
    return path, len(raw), len(small)


def main():
    args = sys.argv[1:]
    check = "--check" in args
    args = [a for a in args if a != "--check"]
    root = args[0] if args else os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
    files = sorted(sum((glob.glob(os.path.join(root, "qdc", "maps", "*" + e)) for e in STARTS), []))
    if not files:
        raise SystemExit("no maps in " + root)
    if check:
        plain = [f for f in files if open(f, "rb").read(6) != MAGIC]
        print("\n".join(plain) or "all %d are packed" % len(files))
        raise SystemExit(1 if plain else 0)
    before = after = 0
    with ProcessPoolExecutor() as ex:
        for path, a, b in ex.map(pack, files):
            before += a
            after += b
            if a != b:
                print("%-24s %6.1f MB -> %5.1f MB" % (os.path.basename(path), a / 1e6, b / 1e6))
    print("%d files, %.1f MB -> %.1f MB" % (len(files), before / 1e6, after / 1e6))


if __name__ == "__main__":
    main()
