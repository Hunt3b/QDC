#!/usr/bin/env python3
"""Build the game's own models into qdc/progs.

    python3 tools/make_models.py              all of them
    python3 tools/make_models.py qdc_sword    just these
    python3 tools/make_models.py -p out.png [names]   and draw a picture of them
"""
import math
import os
import sys

from mdl import Model, hexc

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "qdc", "progs")
MODELS = {}


def model(fn):
    MODELS[fn.__name__] = fn
    return fn


STEEL = ["#23262e", "#4b5260", "#7f8894", "#b9c2c8", "#e8eef0"]
WOOD = ["#1f120a", "#402612", "#5f3d1e", "#7f5630", "#9a7044"]
GOLD = ["#3a2008", "#7a4a10", "#b57f22", "#e2b548", "#fbe8a0"]


def metals(m):
    m.mat("steel", "metal", STEEL, 3)
    m.mat("wood", "bark", WOOD, 4)
    m.mat("gold", "metal", GOLD, 5)
    m.mat("dark", "metal", ["#0c0c10", "#1f2129", "#353843", "#555a68"], 6)


# ---------------------------------------------------------------------------
# Weapons for the other hand. The grip is at the origin, pointing forward.
# ---------------------------------------------------------------------------
@model
def qdc_cleaver(m):
    metals(m)
    m.tube([(-6, 0, 0, 1.2), (8, 0, 0, 1.2)], "root", "wood", 6)
    m.tube([(7, 0, 0, 2.2), (9, 0, 0, 2.2)], "root", "dark", 6)
    m.blade([(9, -2.4), (28, -2.8), (31, 1), (27, 6.5), (10, 5.5)], 1.0, "root", "steel")


@model
def qdc_sword(m):
    metals(m)
    m.tube([(-6, 0, 0, 1.0), (4, 0, 0, 1.0)], "root", "wood", 6)
    m.ball((-7, 0, 0), 1.8, "root", "gold", 4, 6)
    m.tube([(4, -6, 0, 1.0), (4.5, 0, 0, 1.5), (4, 6, 0, 1.0)], "root", "gold", 6)
    m.blade([(5, -2.3), (33, -1.9), (40, 0), (33, 1.9), (5, 2.3)], 0.9, "root", "steel")


@model
def qdc_mace(m):
    metals(m)
    m.tube([(-6, 0, 0, 1.2), (20, 0, 0, 1.2)], "root", "wood", 6)
    m.ball((24, 0, 0), 4.6, "root", "dark", 5, 8)
    for k in range(10):
        a = k * 2.4
        z = 1 - 2 * (k + 0.5) / 10
        r = math.sqrt(1 - z * z)
        d = (r * math.cos(a), r * math.sin(a), z)
        m.tube([(24 + d[0] * 4, d[1] * 4, d[2] * 4, 1.5), (24 + d[0] * 8.5, d[1] * 8.5, d[2] * 8.5, 0.05)], "root", "steel", 5)


@model
def qdc_axe(m):
    metals(m)
    m.tube([(-10, 0, 0, 1.3), (30, 0, 0, 1.3)], "root", "wood", 6)
    m.blade([(20, 1), (17, 9), (22, 13), (29, 13), (33, 8), (28, 1)], 1.3, "root", "steel")
    m.blade([(20, -1), (28, -1), (33, -8), (29, -13), (22, -13), (17, -9)], 1.3, "root", "steel")


@model
def qdc_ring(m):
    """A flat ring that abilities send rolling outwards (white: the game tints it)."""
    m.mat("glow", "plain", ["#d8d8d8", "#ffffff"], 1)
    n = 40
    rows = [[(r * math.cos(i * math.tau / n), r * math.sin(i * math.tau / n), z) for i in range(n)] for r, z in ((13.5, 0), (15, 1.6), (16, 0))]
    m._grid(rows, "root", "glow", cap=(False, False))
    m._grid(rows[::-1], "root", "glow", cap=(False, False))


# ---------------------------------------------------------------------------
def main():
    args = sys.argv[1:]
    pic = None
    if args[:1] == ["-p"]:
        pic, args = args[1], args[2:]
    shots = []
    for name in args or MODELS:
        m = Model(name)
        MODELS[name](m)
        v, t, f, size = m.write(os.path.join(OUT, name + ".mdl"))
        print(f"{name}: {v} points, {t} triangles, {f} frames, {size // 1024} KB")
        if pic:
            for fr in getattr(m, "show", [0]):
                shots.append((name, m.preview(fr)))
    if pic:
        from PIL import Image, ImageDraw
        cols = min(6, len(shots))
        im = Image.new("RGB", (cols * 224, ((len(shots) + cols - 1) // cols) * 224))
        for i, (n, s) in enumerate(shots):
            im.paste(s, (i % cols * 224, i // cols * 224))
            ImageDraw.Draw(im).text((i % cols * 224 + 4, i // cols * 224 + 4), n, fill=(255, 255, 255))
        im.save(pic)


if __name__ == "__main__":
    main()
