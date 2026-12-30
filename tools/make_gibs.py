#!/usr/bin/env python3
"""Build what each kind of monster comes apart into.

    python3 tools/make_gibs.py                  all of them, into qdc/progs
    python3 tools/make_gibs.py -p out.png       and a picture

One model for each kind. Every frame of it is a different piece, so the game
picks a piece by picking a frame (ThrowGib in src/ssqc/gore.qc, which also says
what colour each kind bleeds). Pieces are about 7 units across, and flat enough
underneath to lie still.
"""
import math
import os
import sys

import numpy as np

import make_models as mm
from mdl import Model, rot

RED = ["#120202", "#380807", "#661612", "#9c4a38"]
DARK = ["#120303", "#360808", "#5c1410", "#8c4438"]
GREEN = ["#060d03", "#152608", "#2b440f", "#586c2a"]
VIOLET = ["#0b040e", "#200d28", "#3c2044", "#664a68"]
BONE = ["#2a1e12", "#66523a", "#a08a66", "#cdbc94"]
SKIN = ["#2c140e", "#6c3c28", "#a06848", "#c89870"]


class Bits(Model):
    """A model whose frames each show one piece and hide the rest."""

    def __init__(self, name):
        super().__init__(name)
        self.res, self.fine = 128, 1.4
        self.n = 0

    def piece(self):
        self.n += 1
        b = self.bone(f"p{self.n}", "root", (0, 0, 0))
        self.frames.append((f"piece{self.n}", b))
        return b

    def pose(self, shown):
        return np.vstack([v if b[0] == shown else np.zeros_like(v) for b, v, *_ in self.parts])

    # shapes that turn up everywhere
    def lump(self, mat, r=3, seed=1, bone=None):
        """A lump of meat, with the end of a bone in it if you like."""
        p = self.piece()
        self.ball((0, 0, 0), (r * 1.25, r, r * .7), p, mat, 5, 7, lumps=.2, seed=seed)
        if bone:
            self.tube([(-r * .4, 0, 0, .7), (r * 1.7, r * .3, r * .3, .6), (r * 2, r * .35, r * .35, .95)], p, bone, 5)
        return p

    def limb(self, meat, cover, end, bone="bone", l=9, r=1.8):
        """Forearm and fist, or shin and foot: torn at one end."""
        p = self.piece()
        self.tube([(-l * .5, 0, 0, r * .8), (-l * .3, 0, 0, r * 1.15), (l * .25, .3, 0, r * .85)], p, cover, 7)
        self.ball((-l * .5, 0, 0), (r * .8, r * .95, r * .9), p, meat, 4, 6, lumps=.2, seed=3)
        self.tube([(-l * .45, 0, 0, .5), (-l * .75, .4, .2, .55)], p, bone, 5)
        self.ball((l * .42, .4, -.1), (r * 1.15, r * 1.05, r * .85), p, end, 4, 6, lumps=.1, seed=4)
        return p

    def hook(self, mat, pts, sides=6, meat=None):
        """Claws, horns, legs: a tapering curve, bloody at the thick end."""
        p = self.piece()
        self.tube(pts, p, mat, sides)
        if meat:
            x, y, z, r = pts[0]
            self.ball((x, y, z), r * 1.5, p, meat, 4, 6, lumps=.22, seed=5)
        return p

    def plate(self, mat, meat, w=4.2, h=3.4, bend=1.6):
        """A piece of armour, buckled, with something stuck to the inside."""
        p = self.piece()
        n = 5
        v, uv, t = [], [], []
        for side in (0, .5):
            for i in range(n):
                a = (i / (n - 1) - .5) * bend
                for k in (-1, 1):
                    v.append((math.sin(a) * w * 1.3, k * h * (1 - .16 * (i in (0, n - 1))), math.cos(a) * w - w * .8 - side))
                    uv.append((i / (n - 1) * .9 + .05, .5 + k * .45))
        for i in range(n - 1):
            a = i * 2
            t += [(a, a + 2, a + 1), (a + 1, a + 2, a + 3)]
            a += n * 2
            t += [(a, a + 1, a + 2), (a + 1, a + 3, a + 2)]
        self.add(v, [(a, c, b) for a, b, c in t], uv, p, mat)
        self.ball((.4, .5, -.6), (2.2, 1.8, 1.0), p, meat, 4, 6, lumps=.25, seed=6)
        return p


KINDS = {}


def kind(fn):
    KINDS["qdc_gib_" + fn.__name__] = fn
    return fn


def base(m, meat=RED):
    m.mat("meat", "flesh", meat, 11)
    m.mat("bone", "plain", BONE, 12)


@kind
def knight(m):
    base(m)
    m.mat("steel", "worn", ["#141416", "#34343a", "#5c5c66", "#8c8c98"], 2)
    m.mat("mail", "scales", ["#101012", "#2c2c30", "#50505a"], 3)
    m.plate("steel", "meat")
    m.limb("meat", "mail", "steel")
    m.lump("meat", 2.6, 2, "bone")
    p = m.piece()                                    # what is left of the sword
    m.blade([(-3, -.9), (4, -.9), (6.2, .4), (3.6, .9), (-3, .9)], .35, p, "steel")
    m.box((-3.8, -2.6, -.5), (-3, 2.6, .5), p, "mail")
    m.tube([(-3.8, 0, 0, .55), (-6.4, 0, 0, .55)], p, "bone", 5)


@kind
def hellknight(m):
    base(m, DARK)
    m.mat("steel", "worn", ["#1a0c08", "#402014", "#6c3c24", "#a06a40"], 4)
    m.mat("hot", "plain", ["#8c2008", "#e87018"], 5, glow=("#ff8020", .3))
    m.plate("steel", "meat", 4.8, 3.6)
    m.limb("meat", "steel", "steel", l=10, r=2)
    m.hook("bone", [(-3, 0, 0, 1.3), (0, .4, .6, 1.1), (3, .2, 2.0, .7), (5, -.4, 4, .1)], meat="meat")
    m.lump("hot", 2.2, 7)


@kind
def soldier(m):
    base(m)
    m.mat("skin", "flesh", SKIN, 6)
    m.mat("drab", "cloth", ["#1c140a", "#44341c", "#6c5432", "#8c7450"], 7)
    m.mat("boot", "cloth", ["#0c0a08", "#241c14", "#3c3024"], 8)
    m.limb("meat", "drab", "boot", l=10, r=1.9)
    m.limb("meat", "drab", "skin", l=9, r=1.5)
    m.plate("drab", "meat", 3.8, 3)
    m.lump("meat", 2.6, 3, "bone")


@kind
def enforcer(m):
    base(m)
    m.mat("suit", "worn", ["#1a1008", "#4c2c10", "#86541c", "#bc8430"], 9)
    m.mat("black", "cloth", ["#08080a", "#1c1c20", "#34343a"], 10)
    m.mat("wire", "plain", ["#1050a0", "#40a0ff"], 13, glow=("#50b0ff", .4))
    m.plate("suit", "meat", 4.6, 3.4)
    m.limb("meat", "suit", "black", l=10, r=2)
    m.lump("meat", 2.5, 4, "bone")
    p = m.piece()                                    # the works behind the visor
    m.box((-2.2, -1.8, -1), (2.2, 1.8, 1), p, "black")
    m.tube([(1.8, .8, 0, .4), (4, 1.6, .8, .35), (5.4, .6, .2, .2)], p, "wire", 5)
    m.tube([(1.8, -.8, 0, .35), (3.6, -1.8, .2, .35), (4.4, -2.8, .6, .15)], p, "meat", 5)


@kind
def dog(m):
    base(m)
    m.mat("fur", "bark", ["#140a06", "#3a2010", "#64401e", "#86603a"], 14)
    p = m.piece()                                    # a hind leg
    m.tube([(-4, 0, 0, 1.7), (-1, 0, 1, 1.4), (1.6, 0, -.6, .8), (4.6, 0, .8, .6), (6, 0, .4, .8)], p, "fur", 6)
    m.ball((-4.2, 0, 0), 1.6, p, "meat", 4, 6, lumps=.2, seed=2)
    p = m.piece()                                    # the lower jaw
    for y in (-1.3, 1.3):
        m.tube([(-3, y * 1.3, 0, .7), (1, y, 0, .7), (3.6, y * .3, .3, .6)], p, "bone", 5)
        for x in (-.6, 1, 2.4):
            m.tube([(x, y * .95, .3, .35), (x + .2, y * .95, 1.8, .05)], p, "bone", 4)
    m.ball((-1.6, 0, 0), (2, 1.5, .7), p, "meat", 4, 6)
    m.lump("fur", 2.4, 5, "bone")
    m.hook("fur", [(-4, 0, 0, 1.0), (-1, .6, 0, .9), (2, .2, .2, .6), (5, -.8, .3, .1)], meat="meat")


@kind
def zombie(m):
    base(m, ["#160806", "#3c1a10", "#6a3c24", "#987050"])
    m.mat("rot", "flesh", ["#241810", "#54402a", "#80684a", "#a8946c"], 15)
    m.limb("meat", "rot", "rot", l=11, r=1.4)
    p = m.piece()                                    # a side of ribs
    m.tube([(-4, 0, 0, .8), (4, 0, 0, .8)], p, "bone", 5)
    for i in range(4):
        x = -3 + i * 2
        m.tube([(x, 0, .2, .45), (x + .3, 2.2, 1.6, .45), (x + .5, 4.2, .6, .25)], p, "bone", 4)
    m.ball((-1, 1, .2), (3, 1.6, .7), p, "meat", 4, 6, lumps=.2, seed=3)
    m.lump("rot", 2.7, 8)
    m.limb("meat", "rot", "meat", l=8, r=1.7)


@kind
def ogre(m):
    base(m)
    m.mat("hide", "flesh", ["#24160a", "#584020", "#8c6c3c", "#b89860"], 16)
    m.mat("iron", "metal", ["#0e0d0d", "#2a2725", "#4a4541", "#746c64"], 17)
    p = m.piece()                                    # belly
    m.ball((0, 0, 0), (4.4, 3.6, 1.8), p, "hide", 5, 8, lumps=.1, seed=2)
    m.ball((0, 0, -.8), (4.0, 3.3, 1.7), p, "meat", 5, 8, lumps=.2, seed=3)
    m.limb("meat", "hide", "hide", l=11, r=2.4)
    p = m.piece()                                    # a length of the saw's chain
    for i in range(6):
        a = i * .5
        x, y = -5 + i * 2, 1.4 * math.sin(a * 2)
        m.box((x - .9, y - .7, -.35), (x + .9, y + .7, .35), p, "iron", turn=(0, 0, 25 * math.cos(a * 2)))
        m.tube([(x, y + .6, 0, .4), (x + .3, y + 1.7, 0, .05)], p, "iron", 4)
    m.lump("meat", 3.2, 9, "bone")


@kind
def scrag(m):
    base(m, ["#120405", "#380d12", "#5e2028", "#8a4a48"])
    m.mat("pale", "flesh", ["#201c14", "#544a38", "#8c8066", "#bcb498"], 18)
    m.hook("pale", [(-4, 0, 0, 1.6), (-1, 1, .2, 1.3), (2, .4, .2, .9), (4.4, -1.4, .3, .5), (4.6, -3.6, .3, .08)], meat="meat")
    m.hook("pale", [(-3, 0, 0, 1.0), (0, -.6, .8, .8), (3, -.2, 1.0, .6), (5.2, .8, .1, .08)], meat="meat")
    p = m.piece()                                    # jaws
    for z in (-1, 1):
        m.tube([(-2.6, 0, z * .5, 1.4), (1.2, 0, z * 1.4, 1.1), (3.4, 0, z * 1.6, .4)], p, "pale", 6, flat=.6)
        for y in (-.7, 0, .7):
            m.tube([(2.2, y, z * 1.3, .3), (2.5, y, z * .1, .04)], p, "bone", 4)
    m.lump("meat", 2.4, 11)


@kind
def fiend(m):
    base(m)
    m.mat("hide", "flesh", ["#1c0a06", "#4c2414", "#7c4828", "#a87850"], 19)
    m.hook("bone", [(-5, 0, 0, 1.2), (-2, 0, 1.2, 1.1), (2, 0, 1.4, .8), (5.4, 0, -.6, .1)], meat="hide")          # the blade off an arm
    m.hook("bone", [(-3, 0, 0, 1.5), (0, 1.0, .6, 1.2), (2.4, 3.0, .8, .8), (2.8, 5.4, .8, .1)], meat="meat")          # a horn
    p = m.limb("meat", "hide", "hide", l=11, r=2.3)
    for y in (-1.4, 0, 1.4):
        m.tube([(5, y, 0, .6), (7.4, y * 1.5, -.6, .06)], p, "bone", 4)
    m.lump("hide", 3.0, 12, "bone")


@kind
def spawn(m):
    base(m, ["#0a0610", "#241430", "#40284c", "#6c5078"])
    m.mat("gel", "plain", ["#0c0710", "#22142c", "#3c2648", "#604470"], 20)
    for i, r in enumerate((3.4, 2.4, 1.6)):
        p = m.piece()
        m.ball((0, 0, 0), (r * 1.2, r, r * .62), p, "gel", 6, 8, lumps=.08, seed=20 + i)
        for a in (0.4, 2.6, 4.4):
            m.ball((math.cos(a) * r * 1.35, math.sin(a) * r * 1.3, -r * .3), r * .32, p, "gel", 4, 5)
    m.hook("gel", [(-4, 0, 0, 1.2), (0, 1.2, 0, .7), (3, 0, 0, .9), (5, -1, 0, .2)])


@kind
def vore(m):
    base(m)
    m.mat("shell", "bark", ["#0c0a08", "#2c241c", "#50463a", "#84785f"], 21)
    m.hook("shell", [(-6, 0, 0, 1.2), (-2, 0, 2.6, 1.0), (1, 0, 3.0, 1.1), (3, 0, 1, .7), (6.6, 0, -1.6, .06)], meat="meat")
    m.hook("shell", [(-3, 0, 0, 1.4), (0, 0, 1.0, 1.0), (4.4, 0, .2, .06)], meat="meat")
    p = m.piece()                                    # a pod that never got thrown
    m.mat("pod", "flesh", ["#1c0608", "#481016", "#7a2a28"], 22, glow=("#e05838", .03))
    m.ball((0, 0, 0), 2.6, p, "pod", 6, 8)
    for a in range(5):
        c, s = math.cos(a * 1.257), math.sin(a * 1.257)
        m.tube([(c * 2, s * 2, 0, .5), (c * 4.2, s * 4.2, .4, .05)], p, "bone", 4)
    m.lump("meat", 3.0, 13, "bone")


@kind
def shambler(m):
    base(m)
    m.mat("fur", "bark", ["#3a342c", "#746a5c", "#aca08c", "#dcd2bc"], 23)
    m.lump("fur", 3.6, 14)
    p = m.limb("meat", "fur", "fur", l=12, r=2.6)
    for y in (-1.8, 0, 1.8):
        m.tube([(5.6, y, 0, .8), (8, y * 1.4, .4, .6), (10.4, y * 1.5, -.8, .06)], p, "bone", 5)
    m.hook("bone", [(-3, 0, 0, 1.0), (0, 0, 1, .9), (3, 0, 1, .6), (5.6, 0, -.6, .06)], meat="fur")
    m.lump("meat", 3.4, 15, "bone")


# --- what the crash brought with it: none of these bleed red -------------------
@kind
def husk(m):
    base(m, ["#0e1206", "#30380e", "#606c20", "#a4ac50"])
    m.mat("cloth", "cloth", ["#0c0906", "#241b11", "#40311f", "#5c4830"], 24)
    m.mat("skin", "flesh", ["#100e0a", "#33301f", "#5d573d", "#857c5a"], 25)
    m.limb("meat", "cloth", "skin", l=10, r=1.7)
    m.lump("meat", 2.7, 16, "bone")
    p = m.piece()                                    # half a face with things growing out of it
    m.ball((0, 0, 0), (3, 2.7, 1.5), p, "skin", 5, 8, lumps=.06, seed=4)
    for i in range(5):
        a = i * 1.3
        m.tube([(math.cos(a), math.sin(a), .8, .6), (math.cos(a) * 2.2, math.sin(a) * 2, 2.8, .5), (math.cos(a) * 2.6, math.sin(a) * 2.8, 3.8 + i % 2, .7)], p, "meat", 5)


@kind
def crab(m):
    base(m, GREEN)
    m.mat("shell", "stone", ["#050506", "#17151a", "#302b30", "#50463f"], 26)
    m.hook("shell", [(-5, 0, 0, .9), (-2, 0, 3.0, .8), (1.4, 0, 2.6, .8), (5, 0, -1.2, .05)], meat="meat")
    p = m.piece()                                    # a claw
    m.ball((-1.6, 0, 0), (2.6, 2.0, 1.3), p, "shell", 5, 7)
    for y in (-1, 1):
        m.tube([(0, y * 1.1, 0, 1.0), (2.8, y * 2.0, 0, .8), (5, y * .5, 0, .06)], p, "shell", 5)
    m.ball((-3.8, 0, 0), 1.1, p, "meat", 4, 6, lumps=.2)
    m.plate("shell", "meat", 4.6, 3.2, 2.0)
    m.lump("meat", 2.4, 17)


@kind
def treant(m):
    base(m, ["#0e0702", "#2e1a06", "#573710", "#86682c"])
    m.mat("bark", "bark", ["#0c0906", "#2c2016", "#50402c", "#7c6a4c"], 27)
    m.mat("leaf", "leaf", ["#0a0807", "#1c1712", "#322a20"], 28)
    p = m.piece()                                    # splinters
    for i, (y, z) in enumerate(((0, 0), (1, .5), (-.9, .4))):
        m.tube([(-5 + i, y, z, .9), (0, y * 1.2, z, 1.1), (5 - i * .8, y * 1.8, z + .3, .08)], p, "bark", 4)
    p = m.piece()                                    # a branch
    m.tube([(-5, 0, 0, 1.2), (0, .5, .2, .9), (5, -.4, .4, .3)], p, "bark", 5)
    m.tube([(0, .5, .2, .7), (2.6, 2.8, 1.0, .2)], p, "bark", 4)
    m.ball((3.2, 2.8, 1.2), (2, 1.6, 1), p, "leaf", 4, 6, lumps=.3, seed=2)
    m.lump("meat", 2.4, 18)
    m.lump("bark", 2.8, 19)


@kind
def floater(m):
    base(m, VIOLET)
    m.mat("skin", "flesh", ["#0b0d0c", "#262b27", "#4a4f43", "#747460"], 29)
    m.hook("skin", [(-5, 0, 0, 1.2), (-2, 1.4, 0, 1.0), (1, 0, .2, .8), (3.4, -1.4, .2, .6), (6, 0, .3, .08)], meat="meat")
    m.plate("skin", "meat", 4.4, 3.4, 2.2)
    p = m.piece()                                    # one of its eyes
    m.mat("white", "flesh", ["#4a3a2c", "#8e7e62", "#b8a988"], 30)
    m.mat("iris", "plain", ["#0c0604", "#6a4a14", "#a87824"], 31)
    m.ball((0, 0, 0), 2.4, p, "white", 6, 9)
    m.ball((1.7, 0, .4), (.9, 1.1, 1.1), p, "iris", 4, 7)
    m.tube([(-2, 0, 0, .6), (-4, .8, -.4, .5), (-6, .2, -.6, .15)], p, "meat", 5)
    m.lump("meat", 2.3, 20)


@kind
def marine(m):
    base(m, ["#060c05", "#15220c", "#293e15", "#4c5e2c"])
    m.mat("suit", "worn", ["#080906", "#1d2016", "#353828", "#525340"], 32)
    m.mat("glow", "plain", ["#803008", "#f08028"], 33, glow=("#f08028", 9))
    m.plate("suit", "meat", 4.8, 3.6)
    m.limb("meat", "suit", "suit", l=10, r=2.1)
    p = m.piece()                                    # helmet, still lit
    m.ball((0, 0, .4), (2.9, 2.6, 2.4), p, "suit", 6, 9)
    m.box((2.0, -1.6, .2), (3.0, 1.6, .7), p, "glow")
    m.ball((-.4, 0, -1.6), (1.8, 1.7, .9), p, "meat", 4, 6, lumps=.2)
    m.lump("meat", 2.6, 21, "bone")


@kind
def horror(m):
    """The bosses, and anything else that was never a person."""
    base(m, GREEN)
    m.mat("hide", "flesh", ["#080606", "#241817", "#483230", "#735646"], 34)
    m.mat("white", "flesh", ["#4a3a2c", "#8e7e62", "#b8a988"], 30)
    m.mat("iris", "plain", ["#0c0604", "#6a3a0c", "#a86018"], 31)
    m.hook("hide", [(-7, 0, 0, 1.9), (-3, 2, .4, 1.6), (1, 0, .4, 1.2), (5, -2, .4, .8), (8, 0, .4, .1)], 7, "meat")
    p = m.piece()
    m.ball((0, 0, 0), 3.2, p, "white", 6, 9)
    m.ball((2.3, 0, .5), (1.2, 1.5, 1.5), p, "iris", 4, 7)
    m.tube([(-2.6, 0, 0, .8), (-5, 1, -.4, .7), (-7.6, .2, -.8, .15)], p, "meat", 5)
    m.lump("hide", 3.8, 22, "bone")
    m.lump("meat", 3.2, 23)


@kind
def stone(m):
    """A Grey Wether. There is no meat in it: it was a rock, and then it is several."""
    from make_clints import rock, wether_mats
    wether_mats(m)
    p = m.piece()                                    # a slab, split off
    rock(m, (0, 0, 0), (7.4, 4.6, 2.6), p, "rock", 31, rows=6, cols=9)
    m.ball((-.6, .4, 2.0), (3.6, 2.8, .7), p, "moss", 4, 7)
    rock(m, (0, 0, 0), (4.8, 4.2, 3.8), m.piece(), "rock", 35, rows=6, cols=9)
    p = m.piece()                                    # some that hung together
    rock(m, (-2.2, 0, 0), (4, 3.6, 3), p, "rock", 38, rows=5, cols=8); rock(m, (3, 1.6, -.6), (3, 2.8, 2.2), p, "rock", 41, rows=5, cols=8)
    p = m.piece()                                    # and what it had for a head
    rock(m, (0, 0, 0), (5.4, 5.8, 5), p, "rock", 7, rows=7, cols=10)
    for y in (2.2, -2.2):
        m.ball((4.3, y, .9), (1.4, 1.6, 1.2), p, "dark", 4, 7); m.ball((5.2, y, .9), .8, p, "eye", 4, 6)
    m.ball((.6, 0, 4.4), (3.4, 3.4, .9), p, "moss", 4, 7)


@kind
def splat(m):
    """What is left on the floor: one for each colour of blood, in the order of
    the BLOOD_ numbers in gore.qc."""
    import make_props as mp
    for i, ramp in enumerate((["#0e0101", "#260303", "#420705", "#5e110b"], ["#060d02", "#102006", "#1e380a", "#355214"],
                              ["#0a0210", "#1a0826", "#2e123e", "#482658"], ["#140a02", "#301b04", "#4e300a", "#6c4a18"],
                              ["#0e0e04", "#222209", "#3a3a10", "#545420"])):
        m.mat(f"b{i}", "flesh", ramp, 60 + i)
        p = m.piece()
        put = m.add
        m.add = lambda v, t, uv, bone, mat, p=p, put=put: put(v, t, uv, p, mat)
        mp.puddle(m, 17, f"b{i}", seed=4 + i, spots=14)
        del m.add


def main():
    pic = sys.argv[2] if sys.argv[1:2] == ["-p"] else None
    shots = []
    for name, fn in KINDS.items():
        m = Bits(name)
        fn(m)
        v, t, f, size = m.write(os.path.join(mm.OUT, name + ".mdl"))
        print(f"{name}: {f} pieces, {t} triangles, {size // 1024} KB")
        if pic:
            shots += [(name, m.preview(i, size=150, view=(42, 150))) for i in range(f)] + [None] * (4 - f)
    if pic:
        from PIL import Image, ImageDraw
        im = Image.new("RGB", (12 * 152, (len(shots) + 11) // 12 * 152))
        for i, s in enumerate(shots):
            if s:
                im.paste(s[1], (i % 12 * 152, i // 12 * 152))
                ImageDraw.Draw(im).text((i % 12 * 152 + 3, i // 12 * 152 + 3), s[0][8:], fill=(255, 255, 255))
        im.save(pic)


if __name__ == "__main__":
    main()
