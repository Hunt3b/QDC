#!/usr/bin/env python3
"""Puts a copy of qdc/csprogs.dat where the engine keeps what it got from a host.

    python3 tools/keep_csprogs.py            after every build of src/csqc

Somebody who joins a game asks for the host's csprogs.dat by its checksum, and looks for
it in qdc/csprogsvers only. Without this file they download a copy of what they already
have, a megabyte in small pieces, and at the title screen that can take minutes.
The name is the engine's own checksum: MD4, with its four words folded into one."""
import glob
import os
import struct

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "qdc")


def md4(data):
    f = lambda x, y, z: (x & y) | (~x & z)
    g = lambda x, y, z: (x & y) | (x & z) | (y & z)
    h = lambda x, y, z: x ^ y ^ z
    rol = lambda v, n: ((v & 0xffffffff) << n | (v & 0xffffffff) >> (32 - n)) & 0xffffffff
    steps = ((f, 0, range(16), (3, 7, 11, 19)),
             (g, 0x5a827999, [i % 4 * 4 + i // 4 for i in range(16)], (3, 5, 9, 13)),
             (h, 0x6ed9eba1, (0, 8, 4, 12, 2, 10, 6, 14, 1, 9, 5, 13, 3, 11, 7, 15), (3, 9, 11, 15)))
    s = [0x67452301, 0xefcdab89, 0x98badcfe, 0x10325476]
    full = data + b"\x80" + b"\0" * ((55 - len(data)) % 64) + struct.pack("<Q", len(data) * 8)
    for at in range(0, len(full), 64):
        x = struct.unpack_from("<16I", full, at)
        a, b, c, d = s
        for fn, k, order, turns in steps:
            for i, j in enumerate(order):
                a, b, c, d = d, rol(a + fn(b, c, d) + x[j] + k, turns[i % 4]), b, c
        s = [(p + q) & 0xffffffff for p, q in zip(s, (a, b, c, d))]
    return s


def main():
    data = open(os.path.join(ROOT, "csprogs.dat"), "rb").read()
    w = md4(data)
    name = "%x.dat" % (w[0] ^ w[1] ^ w[2] ^ w[3])
    os.makedirs(os.path.join(ROOT, "csprogsvers"), exist_ok=True)
    for old in glob.glob(os.path.join(ROOT, "csprogsvers", "*.dat")):
        os.remove(old)
    open(os.path.join(ROOT, "csprogsvers", name), "wb").write(data)
    print("csprogsvers/" + name)


if __name__ == "__main__":
    main()
