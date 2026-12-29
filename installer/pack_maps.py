#!/usr/bin/env python3
"""Packs the finished maps, as the last step before a round is published.

    python3 installer/pack_maps.py [folder of QDC]          pack what isn't packed yet
    python3 installer/pack_maps.py --since round-37         leave maps alone that are as in round 37
    python3 installer/pack_maps.py --check [folder of QDC]  only say whether all are packed

Publish with --since round-37. Packing a map that nobody has to download anyway would only
make everybody download it once more. Those maps get packed when they next change.

qdc/maps/*.bsp keep their names, but hold an .xz stream inside. FTEQW looks at the first
bytes of a map, not at its name, and unpacks it by itself. It doesn't do that for .lit
files, so the coloured light goes into the map (as the BSPX lump RGBLIGHTING) and the
.lit file goes away. GitHub sends files as they are, so an update is about a sixth of
the size. The same map always gives the same packed file, so an unchanged map is never
sent again. Pictures must stay as they are: the engine doesn't unpack those either.
"""
import glob
import hashlib
import lzma
import os
import struct
import subprocess
import sys
from concurrent.futures import ProcessPoolExecutor

MAGIC = b"\xfd7zXZ\0"
LUMPS, LIGHTING = 15, 8


def with_light(bsp, lit, name):
    """The map with its .lit inside. See BSPX_Setup in the engine."""
    table = [struct.unpack_from("<ii", bsp, 4 + 8 * i) for i in range(LUMPS)]
    end = (max(o + n for o, n in table) + 3) & ~3
    if bsp[end:end + 4] == b"BSPX":
        raise SystemExit(name + " has extra lumps already, and this script can't add to them")
    if lit[:4] != b"QLIT" or struct.unpack_from("<i", lit, 4)[0] != 1:
        raise SystemExit(name + ": the .lit isn't one")
    colours = lit[8:]
    if len(colours) != 3 * table[LIGHTING][1]:
        raise SystemExit(name + ": the .lit belongs to another build of the map")
    bsp = bsp[:end].ljust(end, b"\0")
    head = b"BSPX" + struct.pack("<i", 1) + struct.pack("<24sii", b"RGBLIGHTING", end + 8 + 32, len(colours))
    return bsp + head + colours


def pack(path):
    lit_path = path[:-4] + ".lit"
    with open(path, "rb") as f:
        raw = f.read()
    if raw.startswith(MAGIC):
        lzma.decompress(raw)        # complains when it is damaged
        if os.path.exists(lit_path):
            raise SystemExit(path + " is packed already, but there is a .lit beside it. Copy both from the same build.")
        return path, len(raw), len(raw)
    if raw[:4] not in (b"BSP2", b"2PSB", b"\x1d\0\0\0"):
        raise SystemExit(path + " doesn't look like a finished map")
    before = len(raw)
    if os.path.exists(lit_path):
        with open(lit_path, "rb") as f:
            lit = f.read()
        before += len(lit)
        raw = with_light(raw, lit, path)
    # CRC32, because the engine's small unpacker doesn't know the usual CRC64.
    small = lzma.compress(raw, check=lzma.CHECK_CRC32, preset=9 | lzma.PRESET_EXTREME)
    if lzma.decompress(small) != raw:
        raise SystemExit(path + " didn't survive packing")
    with open(path + ".new", "wb") as f:
        f.write(small)
    os.replace(path + ".new", path)
    if os.path.exists(lit_path):
        os.remove(lit_path)
    return path, before, len(small)


def unchanged_since(root, ref):
    """The maps that are exactly as they were in that round, light and all."""
    names = {}
    for r in (ref, "refs/remotes/origin/" + ref):
        out = subprocess.run(["git", "-C", root, "ls-tree", r, "qdc/maps/"], capture_output=True, text=True)
        if out.returncode == 0:
            names = {line.split("\t")[1]: line.split()[2] for line in out.stdout.splitlines()}
            break
    if not names:
        raise SystemExit("git doesn't know %s here. Try: git fetch origin %s:refs/remotes/origin/%s" % (ref, ref, ref))

    def same(path):
        name = "qdc/maps/" + os.path.basename(path)
        if not os.path.exists(path) or name not in names:
            return not os.path.exists(path) and name not in names
        with open(path, "rb") as f:
            data = f.read()
        return hashlib.sha1(b"blob %d\0" % len(data) + data).hexdigest() == names[name]
    return lambda bsp: same(bsp) and same(bsp[:-4] + ".lit")


def main():
    args = sys.argv[1:]
    since = None
    if "--since" in args:
        i = args.index("--since")
        since = args[i + 1]
        del args[i:i + 2]
    check = "--check" in args
    args = [a for a in args if a != "--check"]
    root = args[0] if args else os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
    files = sorted(glob.glob(os.path.join(root, "qdc", "maps", "*.bsp")))
    if not files:
        raise SystemExit("no maps in " + root)
    if since:
        old = unchanged_since(root, since)
        left = [f for f in files if old(f)]
        files = [f for f in files if f not in left]
        print("%d maps are as in %s and stay as they are" % (len(left), since))
    if check:
        plain = [f for f in files if open(f, "rb").read(6) != MAGIC or os.path.exists(f[:-4] + ".lit")]
        print("\n".join(plain) or "%d are packed" % len(files))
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
