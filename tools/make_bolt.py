#!/usr/bin/env python3
"""Write qdc/progs/qdc_bolt.mdl: the Stalker's blue laser bolt.

Quake's own laser model has a red skin, and tinting red never gives blue, so
this builds a small spindle in the same shape with a glowing blue one.
"""
import math
import os
import struct

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "qdc", "progs", "qdc_bolt.mdl")
SIDES = 6
GLOW = [209, 208, 208, 244]      # Quake palette blues, with a self-lit tip

rings = [(-22, 0.4), (-10, 2.6), (6, 3.4), (18, 1.6), (24, 0.3)]     # x, radius
verts, tris = [], []
for x, r in rings:
    for i in range(SIDES):
        a = i * math.tau / SIDES
        verts.append((x, r * math.cos(a), r * math.sin(a)))
for k in range(len(rings) - 1):
    for i in range(SIDES):
        a, b = k * SIDES + i, k * SIDES + (i + 1) % SIDES
        c, d = a + SIDES, b + SIDES
        tris += [(a, c, b), (b, c, d)]

lo = [min(v[i] for v in verts) for i in range(3)]
hi = [max(v[i] for v in verts) for i in range(3)]
scale = [(hi[i] - lo[i]) / 255 for i in range(3)]
pack = [tuple(round((v[i] - lo[i]) / scale[i]) for i in range(3)) for v in verts]

W = H = 16
skin = bytes(GLOW[min(3, x // 4)] for _ in range(H) for x in range(W))    # tail to tip
out = struct.pack("<4si3f3ff3f", b"IDPO", 6, *scale, *lo, 26.0, 0.0, 0.0, 0.0)
out += struct.pack("<8if", 1, W, H, len(verts), len(tris), 1, 0, 0, 8.0)
out += struct.pack("<i", 0) + skin
for x, y, z in verts:
    out += struct.pack("<3i", 0, int((x - lo[0]) / (hi[0] - lo[0]) * (W - 1)), 8)
for t in tris:
    out += struct.pack("<4i", 1, *t)
out += struct.pack("<i", 0) + bytes((0, 0, 0, 0)) + bytes((255, 255, 255, 0)) + b"bolt".ljust(16, b"\0")
for p in pack:
    out += bytes((*p, 0))
os.makedirs(os.path.dirname(OUT), exist_ok=True)
open(OUT, "wb").write(out)
print("wrote", os.path.normpath(OUT), len(out), "bytes")
