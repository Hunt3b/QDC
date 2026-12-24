#!/usr/bin/env python3
"""What crossbows and guns throw: qdc_bolt, the Stalker's iron quarrel, and
qdc_slug, a lump of iron out of a monster's gun, still hot from it.

    python3 tools/make_bolt.py              both, into qdc/progs
    python3 tools/make_bolt.py -p out.png   and a picture

They fly along +x. Their smoke and sparks are in qdc/particles/qdc.cfg.
"""
import math

import make_models as mm
from make_models import model

mm.MODELS.clear()
IRON = ["#0c0b0b", "#2a2827", "#54504c", "#8a857e"]
HOT = ["#5a1204", "#c0440c", "#f0902c"]


@model
def qdc_bolt(m):
    m.mat("shaft", "bark", ["#120b06", "#36241a", "#5e442e", "#806344"], 1); m.mat("iron", "worn", IRON, 2)
    m.mat("hot", "plain", HOT, 3, glow=("#e87020", .3)); m.mat("vane", "bark", ["#1a1410", "#4c4032", "#857560"], 4)
    m.tube([(-17, 0, 0, .85), (6, 0, 0, .95), (10, 0, 0, 1.5)], "root", "shaft", 6)
    m.tube([(6, 0, 0, 1.5), (11, 0, 0, 1.7)], "root", "iron", 6)
    for a in (0, math.pi / 2, math.pi, -math.pi / 2):       # four edges and four barbs, the point still warm from the forge
        c, s = math.cos(a), math.sin(a)
        m.tube([(9.6, c * 1.2, s * 1.2, 1.0), (6.4, c * 4.2, s * 4.2, .1)], "root", "iron", 4)
    m.tube([(9.6, 0, 0, 2.7), (14, 0, 0, 2.2), (19, 0, 0, 1.1)], "root", "iron", 4, smooth=False)
    m.tube([(18.4, 0, 0, 1.3), (23.6, 0, 0, .1)], "root", "hot", 4, smooth=False)
    for a in (.5, .5 + math.tau / 3, .5 + 2 * math.tau / 3):
        c, s = math.cos(a), math.sin(a)
        v = [(-17.5, c * 3.6, s * 3.6), (-9, c * .8, s * .8), (-16, c * .8, s * .8), (-12.4, c * 3.0, s * 3.0)]
        m.add(v, [(0, 3, 1), (0, 1, 2), (0, 1, 3), (0, 2, 1)], [(0, 0), (1, 1), (0, 1), (.6, 0)], "root", "vane")
    m.show = [0]


@model
def qdc_slug(m):
    m.mat("iron", "worn", IRON, 5); m.mat("hot", "plain", ["#3a0c04", "#8c2c0a", "#c8641c"], 6, glow=("#d86818", .16))
    m.tube([(-9, 0, 0, .3), (-5, .3, .2, 1.7), (1, -.2, 0, 2.5), (6, 0, .2, 2.1), (9, 0, 0, .7)], "root", "hot", 7)
    for i, a in enumerate((0, 1.7, 3.3, 4.8)):              # scale that has not come off yet
        c, s = math.cos(a), math.sin(a)
        m.tube([(-7 + i, c * 1.3, s * 1.3, .5), (-1 + i, c * 2.2, s * 2.2, 1.15), (5 + i * .8, c * 1.6, s * 1.6, .7)], "root", "iron", 5)
    m.show = [0]


if __name__ == "__main__":
    mm.main()
