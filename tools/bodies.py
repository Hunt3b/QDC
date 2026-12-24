"""Bones and bodies for tools/make_props.py: skulls, skeletons and people
without their skin, close enough to real anatomy to be unpleasant.

flayed() and skeleton() have the same joints as make_models.body(), so the
same poses work for all three. They stand with their feet at z = -24.
"""
import math

import numpy as np

from mdl import Model, hexc, rot

RAW = ["#0c0202", "#2c0807", "#571410", "#87352a", "#c8987c"]     # no skin on it
BONE = ["#1c140c", "#54432c", "#8f7a58", "#b9a47e", "#d6c6a0"]
OLD_BONE = ["#120d08", "#3a2d1e", "#6a583e", "#93805e", "#b4a27c"]


# ---------------------------------------------------------------------------
# Skulls
# ---------------------------------------------------------------------------
def near(d, c, r):
    """1 at direction c, falling to 0 about r away. d: an array of directions."""
    c = np.array(c, float) / np.linalg.norm(c)
    return np.exp(-((d - c) ** 2).sum(-1) / (r * r))


def skull_shape(d):
    """How far out the bone is in each direction, before it is stretched."""
    x, y, z = d[..., 0], d[..., 1], d[..., 2]
    k = np.ones(x.shape)
    for s in (1, -1):
        k -= .36 * near(d, (.88, s * .36, -.06), .23)      # sockets
        k += .09 * near(d, (.86, s * .34, .24), .2)        # brow
        k += .13 * near(d, (.72, s * .60, -.30), .2)       # cheekbones
        k -= .24 * near(d, (.52, s * .66, -.62), .27)      # the hollow under them
        k -= .10 * near(d, (.35, s * .92, .02), .3)        # temples
    k -= .22 * near(d, (.95, 0, -.27), .12)                # nose
    k += .13 * near(d, (.80, 0, -.60), .24)                # upper jaw
    k += .10 * near(d, (-.9, 0, .25), .7)                  # back of the head
    k -= .42 * near(d, (-.45, 0, -.95), .55)               # where the neck went
    k -= .16 * near(d, (.1, 0, -1), .4)
    return k


def skull_paint(cracked=True):
    def paint(rgb, g):
        n = rgb.shape[0]
        v, u = (np.mgrid[0:n, 0:n] + .5) / n
        a, b = math.pi * np.clip((v - .02) / .96, 0, 1), math.pi - math.tau * np.clip((u - .02) / .96, 0, 1)
        d = np.stack([np.sin(a) * np.cos(b), np.sin(a) * np.sin(b), np.cos(a)], -1)
        dark = np.zeros((n, n))
        for s in (1, -1):
            dark = np.maximum(dark, np.clip(1.7 * near(d, (.88, s * .36, -.07), .2), 0, 1))
            dark = np.maximum(dark, .75 * near(d, (.52, s * .68, -.62), .22))
            dark = np.maximum(dark, .45 * near(d, (.3, s * .95, -.05), .22))
        dark = np.maximum(dark, np.clip(1.8 * near(d, (.95, 0, -.29), .095), 0, 1))
        dark = np.maximum(dark, .8 * np.clip((-d[..., 2] - .74) / .12, 0, 1))
        teeth = (d[..., 2] < -.60) & (d[..., 2] > -.76) & (d[..., 0] > .22)
        gap = np.abs(np.mod(b * 11, 1) - .5) > .36
        rgb[teeth] = rgb[teeth] * .8 + hexc("#b8a070") * .3
        rgb[teeth & gap] *= .16
        rgb[(d[..., 2] < -.57) & (d[..., 2] > -.61) & (d[..., 0] > .22)] *= .45
        if cracked:                                         # the seams, and a crack
            for k, (z0, w) in enumerate(((.55, 9), (.25, 6))):
                seam = np.abs(d[..., k] * .6 + d[..., 2] * .2 - z0 * .4 - .03 * np.sin(b * w + 3 * np.sin(b * 17))) < .010
                rgb[seam & (d[..., 2] > .05)] *= .4
        rgb *= (1 - .97 * dark)[..., None]
        rgb *= np.clip(.62 + .55 * (d[..., 2] + .6), .5, 1)[..., None]          # dirt from below
    return paint


def skull(m, at=(0, 0, 0), turn=(0, 0, 0), size=1.0, bone="root", mat="skull", bones="bone", jaw=8, eyes=None, lat=11, lon=16):
    """Looking along +x, its middle at `at`. jaw: how far it hangs open, or None for no jaw."""
    R = rot(*turn)
    at = np.array(at, float)
    S = np.array((4.5, 3.75, 4.6)) * size
    rows = []
    for j in range(lat + 1):
        a = math.pi * j / lat
        b = math.pi - math.tau * np.arange(lon) / lon
        d = np.stack([math.sin(a) * np.cos(b), math.sin(a) * np.sin(b), np.full(lon, math.cos(a))], -1)
        p = d * skull_shape(d)[:, None] * S
        p[:, 1] *= 1 - .22 * np.clip(-d[:, 2] - .1, 0, 1)                      # the face is narrower than the brain
        rows.append([at + R @ q for q in p])
    m._grid(rows, bone, mat, cap=(False, False))
    if eyes:
        for s in (1, -1):
            m.ball(at + R @ (np.array((3.05, s * 1.32, -.25)) * size), .92 * size, bone, eyes, 5, 7)
    if jaw is None:
        return
    J, hinge = rot(0, jaw, 0), np.array((-.2, 0, -1.6)) * size

    def put(p):
        return at + R @ (hinge + J @ (np.array(p, float) * size - hinge))
    arc = [(-.3, 2.7, -1.6, .5), (.0, 2.75, -3.6, .62), (1.7, 2.1, -5.0, .75), (3.5, 1.0, -5.5, .85)]
    arc += [(x, -y, z, r) for x, y, z, r in arc[::-1]]
    m.tube([(*put(p[:3]), p[3] * size) for p in arc], bone, bones, 6)
    for i in range(9):                                      # lower teeth
        t = (i - 4) / 4
        x, y = 3.75 - 1.9 * t * t, 1.9 * t
        m.tube([(*put((x, y, -5.0)), .3 * size), (*put((x + .1, y * .97, -4.0)), .2 * size)], bone, bones, 4)


def long_bone(m, a, b, r, bone, mat="bone", sides=6, knob=1.75):
    """A shaft with a knuckle at each end."""
    a, b = np.array(a, float), np.array(b, float)
    P = lambda t, k: (*(a + (b - a) * t), r * k)
    m.tube([P(0, .5), P(.03, knob * .9), P(.09, knob), P(.2, 1.05), P(.5, .85), P(.8, 1.0), P(.91, knob), P(.97, knob * .85), P(1, .5)], bone, mat, sides, smooth=False)


def ribcage(m, bone, mat="bone", r=1.0, n=9, lost=(), thick=.42):
    """Behind the breastbone, z 7 to 19."""
    for k in range(n):
        z = 18.4 - k * 1.42
        w = (3.3, 4.5, 5.2, 5.7, 5.9, 5.9, 5.7, 5.2, 4.5)[k] * r
        out = (2.6, 3.4, 4.0, 4.4, 4.6, 4.6, 4.2, 3.2, 1.8)[k]
        for y in (1, -1):
            if (k, y) in lost:
                continue
            p = [(-2.0, y * .7, z + .5, thick), (-2.6, y * w * .55, z + .6, thick), (-1.5, y * w * .95, z - .1, thick), (.8, y * w, z - 1.2, thick), (out * .8, y * w * .66, z - 2.2, thick)]
            if k < 7:
                p.append((out, y * .9, z - 2.2 + k * .25, thick * .9))
            m.tube(p, bone, mat, 4)
    m.tube([(2.7, 0, 17.6, .8), (3.9, 0, 14, .95), (4.3, 0, 10.4, .7), (4.0, 0, 9, .2)], bone, mat, 5, flat=.45, up=(1, 0, 0))


def spine(m, bone, mat="bone", z0=0, z1=21, x=-1.9):
    n = int((z1 - z0) / 1.7)
    for i in range(n):
        z = z0 + (z1 - z0) * (i + .5) / n
        c = x + .7 * math.sin((z - z0) / (z1 - z0) * math.tau)
        m.tube([(c, 0, z - .55, .8), (c, 0, z, 1.05), (c, 0, z + .55, .8)], bone, mat, 5, smooth=False)
        m.tube([(c - .5, 0, z, .45), (c - 2.0, 0, z - .7, .12)], bone, mat, 4)
        m.tube([(c - .4, -1.5, z, .12), (c - .4, 0, z, .42), (c - .4, 1.5, z, .12)], bone, mat, 4, smooth=False)


def joints(m, arm=6.4):
    m.bone("hips", "root", (0, 0, -1)); m.bone("chest", "hips", (0, 0, 4)); m.bone("head", "chest", (0, 0, 21))
    for s, y in (("l", 1), ("r", -1)):
        m.bone("arm" + s, "chest", (0, y * arm, 18)); m.bone("fore" + s, "arm" + s, (0, y * arm * 1.17, 9))
        m.bone("leg" + s, "hips", (0, y * 3.4, -1)); m.bone("shin" + s, "leg" + s, (0, y * 3.6, -12))


def hand(m, at, bone, mat, y, r=.34, curl=1.0):
    x, yy, z = at
    m.ball((x, yy, z), (.65, 1.35, 1.2), bone, mat, 4, 6)
    for k in range(4):
        q = yy + (k - 1.5) * .8
        o = (k - 1.5) * .28
        m.tube([(x + .1, q, z - .8, r), (x + .9 * curl, q + o, z - 2.6, r * 1.1), (x + 2.2 * curl, q + o * 1.6, z - 3.6, r * .95), (x + 3.0 * curl, q + o * 1.8, z - 4.5, r * .4)], bone, mat, 4, smooth=False)
    m.tube([(x + .3, yy - y * 1.2, z + .4, r), (x + 1.4, yy - y * 2.0, z - .8, r), (x + 2.4, yy - y * 1.9, z - 1.9, r * .4)], bone, mat, 4, smooth=False)


def skeleton(m, bulk=.8, rags=True):
    m.mat("bone", "bone", OLD_BONE, 12)
    m.mat("skull", "bone", OLD_BONE, 31, fine_paint=skull_paint())
    m.mat("sinew", "muscle", ["#0a0504", "#23110c", "#46281c", "#6c4632"], 35)
    m.mat("rag", "cloth", ["#0a0807", "#1c1712", "#322a20", "#4a4032"], 36)
    joints(m)
    # pelvis: two wings and the ring between them
    for y in (1, -1):
        m.ball((-.9, y * 2.7, 1.0), (.75, 2.5, 2.6), "hips", "bone", 6, 9, turn=(y * 24, 0, y * 34), lumps=.05)
        m.tube([(-.6, y * 3.4, -.8, .9), (1.2, y * 2.2, -2.2, .65), (2.0, 0, -2.0, .6)], "hips", "bone", 5)
        m.tube([(-.6, y * 3.2, -1.2, .8), (-.8, y * 2.3, -3.2, .75), (1.0, y * 1.5, -2.8, .5)], "hips", "bone", 5)
    m.tube([(-1.8, 0, 2.6, 1.5), (-2.2, 0, 0, 1.2), (-1.4, 0, -2.4, .3)], "hips", "bone", 6)
    spine(m, "chest")
    ribcage(m, "chest", lost=((5, 1), (6, -1)))
    skull(m, (.6, 0, 26.2), (0, 0, 0), .98, "head", jaw=20)
    for s, y in (("l", 1), ("r", -1)):
        m.tube([(2.2, y * .8, 18.4, .5), (1.6, y * 3.4, 19.2, .42), (-.2, y * 6.2, 19.0, .55)], "chest", "bone", 5)                    # collarbone
        m.ball((-2.8, y * 4.0, 15.4), (.5, 2.0, 3.1), "chest", "bone", 6, 8, turn=(y * -16, 0, y * 16))                               # shoulder blade
        m.ball((0, y * 6.4, 18.0), 1.25, "arm" + s, "bone", 5, 7)
        long_bone(m, (0, y * 6.5, 18), (0, y * 7.5, 9.2), .62, "arm" + s)
        long_bone(m, (.1, y * 7.2, 9), (.8, y * 7.0, .4), .42, "fore" + s)
        long_bone(m, (-.3, y * 7.9, 9), (.7, y * 8.0, .4), .4, "fore" + s)
        hand(m, (.9, y * 7.5, -.6), "fore" + s, "bone", y)
        long_bone(m, (0, y * 3.7, -.6), (0, y * 3.6, -12), .8, "leg" + s)
        m.ball((1.2, y * 3.6, -12), (.6, 1.0, 1.1), "shin" + s, "bone", 4, 6)
        long_bone(m, (.1, y * 3.4, -12.2), (0, y * 3.5, -22.4), .68, "shin" + s)
        long_bone(m, (-.4, y * 4.5, -13), (-.2, y * 4.3, -22.4), .32, "shin" + s, sides=4)
        m.ball((-1.0, y * 3.7, -23.0), (1.5, .9, .8), "shin" + s, "bone", 4, 6)
        for k in range(4):
            q = y * 3.7 + (k - 1.5) * .62
            m.tube([(.2, q, -22.6, .36), (2.6, q * 1.0 + (k - 1.5) * .2, -23.3, .36), (4.6, q + (k - 1.5) * .3, -23.7, .22)], "shin" + s, "bone", 4)
        # dried cords that still hold it together
        m.tube([(.5, y * 6.8, 17, .3), (.9, y * 7.5, 12, .4), (.6, y * 7.3, 8.6, .2)], "arm" + s, "sinew", 4)
        m.tube([(1.0, y * 3.8, -1, .4), (1.3, y * 3.8, -7, .5), (1.1, y * 3.6, -11.6, .3)], "leg" + s, "sinew", 4)
    for y in (.9, -.9):
        m.tube([(-.8, y, 19, .4), (-.6, y * 1.4, 22.5, .4)], "head", "sinew", 4)
    if rags:
        cloth(m, [(2.6, -4.2, 1.4), (3.0, 0, 1.0), (2.6, 4.2, 1.4)], 9, "hips", "rag", 5)
        cloth(m, [(-2.9, 4.0, 1.4), (-3.2, 0, 1.0), (-2.9, -4.0, 1.4)], 11, "hips", "rag", 6)
        cloth(m, [(2.4, 5.4, 17.8), (4.4, 2.0, 14), (4.8, -2.4, 11)], 6, "chest", "rag", 7)


def cloth(m, top, long, bone, mat, seed=1, across=9, down=5):
    """Hanging from a line of points and torn along the bottom. Seen from both sides."""
    rng = np.random.default_rng(seed)
    top = np.array(top, float)
    t = np.linspace(0, len(top) - 1, across)
    i = np.minimum(t.astype(int), len(top) - 2)
    edge = top[i] + (top[i + 1] - top[i]) * (t - i)[:, None]
    cut = long * rng.uniform(.35, 1.1, across)
    v, uv, tr = [], [], []
    for k in range(down + 1):
        f = k / down
        for j in range(across):
            fold = .55 * f * math.sin(j * 2.1 + seed)
            v.append(edge[j] + (np.sign(edge[j][0]) * fold, 0, -cut[j] * f))
            uv.append((.05 + .9 * j / (across - 1), .05 + .9 * f))
    for k in range(down):
        for j in range(across - 1):
            q = k * across + j
            a = [(q, q + 1, q + across), (q + 1, q + across + 1, q + across)]
            tr += a + [(x, z, y) for x, y, z in a]
    m.add(v, tr, uv, bone, mat)


# ---------------------------------------------------------------------------
# Without the skin
# ---------------------------------------------------------------------------
def flayed(m, bulk=.95, spill=-1, scalp=True):
    """Opened from the breastbone down. spill: which way what was inside hangs
    out of them, -1 toward the feet, 1 toward the head."""
    m.mat("raw", "muscle", RAW, 11)
    m.mat("bone", "bone", ["#260806", "#6b3a28", "#a4835e", "#cbb48c"], 12)
    m.mat("gore", "flesh", ["#0a0101", "#260303", "#4a0706", "#6e130e"], 16)
    m.mat("gut", "flesh", ["#180505", "#4c1713", "#84392e", "#b47862"], 18)
    m.mat("black", "plain", ["#020102", "#0a0405"], 17)
    m.mat("face", "muscle", ["#120303", "#451009", "#7c2c20", "#b07c5c", "#ceb08a"], 30, fine_paint=skull_paint(False))
    m.mat("scalp", "bark", ["#050302", "#100b08", "#1e1610"], 36)
    m.mat("eyeball", "plain", ["#8a7a66", "#c8bca4", "#e4dcc8"], 37, fine_paint=staring)
    b = bulk
    joints(m, 7.5 * b)
    for s, y in (("l", 1), ("r", -1)):
        A, F, L, S = "arm" + s, "fore" + s, "leg" + s, "shin" + s
        # shoulder cap in three heads, the two sides of the upper arm, elbow
        for k in (-1, 0, 1):
            m.tube([(k * 1.5, y * 5.8 * b, 19.4, .8), (k * 1.9, y * 8.3 * b, 17.6, 1.5), (k * .7, y * 8.9 * b, 13.6, .5)], A, "raw", 7)
        m.tube([(.9, y * 7.4 * b, 17, .7), (1.5, y * 8.3 * b, 13.4, 1.5), (.9, y * 8.8 * b, 9.4, .6)], A, "raw", 8)
        m.tube([(-.9, y * 7.6 * b, 17, .8), (-1.3, y * 8.7 * b, 13, 1.5), (-.5, y * 9.1 * b, 8.8, .7)], A, "raw", 8)
        m.ball((-.5, y * 9.1 * b, 8.9), (1.0, 1.1, 1.2), F, "bone", 5, 7)
        # forearm: a bundle on each side with the bone showing between them
        m.tube([(.3, y * 8.4 * b, 10, .7), (1.0, y * 8.3 * b, 7, 1.25), (1.4, y * 8.7 * b, 2.4, .5), (1.5, y * 9.0 * b, 0, .5)], F, "raw", 7)
        m.tube([(-.2, y * 9.8 * b, 9.6, .7), (.4, y * 10.1 * b, 7, 1.2), (1.1, y * 9.8 * b, 2.4, .5), (1.4, y * 9.5 * b, 0, .5)], F, "raw", 7)
        long_bone(m, (-.2, y * 9.2 * b, 8.8), (1.2, y * 9.2 * b, .2), .5, F, "bone")
        hand(m, (1.6, y * 9.2 * b, -1.0), F, "raw", y, .4)
        # thigh in three long muscles, kneecap, shin and calf
        m.tube([(1.0, y * 3.2, 1.2, 1.4), (1.7, y * 3.9, -4, 2.0), (1.2, y * 3.7, -9.4, 1.1), (1.3, y * 3.6, -12, .5)], L, "raw", 9)
        m.tube([(-.6, y * 4.4, 1.4, 1.5), (-.2, y * 5.1, -4, 1.9), (.1, y * 4.5, -9.4, 1.1), (.2, y * 4.3, -12.2, .5)], L, "raw", 8)
        m.tube([(-1.0, y * 2.4, .6, 1.8), (-.8, y * 2.6, -4, 2.0), (-.7, y * 3.0, -9.6, 1.2), (-.6, y * 3.2, -13, .5)], L, "raw", 8)
        m.ball((1.5, y * 3.6, -11.9), (.8, 1.15, 1.35), L, "bone", 5, 8)
        long_bone(m, (.8, y * 3.5, -12.6), (.6, y * 3.6, -22.2), .72, S, "bone")
        m.tube([(-.8, y * 2.9, -11.4, .8), (-1.6, y * 2.9, -15, 1.7), (-.8, y * 3.4, -19.4, .7), (-1.3, y * 3.6, -23, .5)], S, "raw", 8)
        m.tube([(-.6, y * 4.3, -11.4, .8), (-1.3, y * 4.5, -14.6, 1.6), (-.7, y * 4.1, -19, .7), (-1.3, y * 3.8, -23, .5)], S, "raw", 8)
        m.tube([(-1.4, y * 3.7, -22.9, 1.0), (1.4, y * 3.8, -22.5, 1.15), (3.4, y * 4.0, -23.3, .9)], S, "raw", 7, flat=.75)
        for k in range(4):
            q = y * 4.0 + (k - 1.5) * .72
            m.tube([(3.0, q, -23.2, .45), (4.9, q + (k - 1.5) * .15, -23.7, .3)], S, "raw", 4)
    # pelvis, the back wall of the belly with the spine through it
    m.ball((-.6, 0, -.4), (2.9, 4.8, 3.0), "hips", "raw", 8, 12, lumps=.05)
    for y in (1, -1):
        m.tube([(.2, y * 4.4, 2.6, .5), (1.5, y * 4.1, 1.8, .7), (2.3, y * 2.4, -.6, .5)], "hips", "bone", 5)
    m.tube([(-2.2, 0, 0, 2.6 * b), (-2.4, 0, 6, 2.8 * b), (-2.0, 0, 10, 3.6 * b)], "chest", "gore", 11, flat=.7, up=(1, 0, 0))
    spine(m, "chest", z0=1, z1=10, x=-1.0)
    # the barrel of the chest, dark inside, and what lies over it
    m.tube([(-.8, 0, 9.5, 4.2 * b), (-.4, 0, 12, 5.4 * b), (-.3, 0, 16, 6.0 * b), (-.3, 0, 19, 4.6 * b), (0, 0, 21, 1.7)], "chest", "raw", 14, flat=.62, up=(1, 0, 0))
    m.ball((.9, 0, 9.7), (3.1, 4.1, 1.8), "chest", "black", 5, 10)
    m.tube([(3.2, 0, 18.4, .6), (3.75, 0, 15, .75), (3.7, 0, 11.6, .5)], "chest", "bone", 6)
    for y in (1, -1):
        for k in range(4):                                  # each chest muscle is a fan
            m.tube([(3.3, y * .7, 18.0 - k * 1.6, .7), (3.5, y * 3.0, 17.6 - k * 1.1, 1.15), (1.5, y * 6.2 * b, 17.6 - k * .35, .6)], "chest", "raw", 6)
        m.tube([(-1.8, y * 1.2, 20.6, .8), (-1.6, y * 3.6, 19.8, 1.2), (-.6, y * 6.4 * b, 18.8, .7)], "chest", "raw", 7)           # to the neck
        m.tube([(-2.8, y * 4.9 * b, 17, 1.1), (-2.2, y * 5.0 * b, 12, 1.4), (-1.6, y * 3.6 * b, 5, .7)], "chest", "raw", 7)        # down the back
        m.tube([(2.3, y * 1.2, 18.6, .45), (1.7, y * 3.8, 19.5, .42), (.4, y * 6.6 * b, 18.9, .5)], "chest", "bone", 5)
        m.tube([(-1.7, y * 1.6, 1, .9), (-.7, y * 4.1 * b, 4.5, 1.0), (-.5, y * 4.5 * b, 9.5, 1.1)], "chest", "raw", 7)
        for k in range(5):                                  # ribs, prised outward
            z, r = 7.6 + k * 1.5, 4.5 + k * .28
            m.tube([(-1.2, y * r, z + 1.2, .42), (1.6, y * (r + .5), z + .5, .46), (3.9 - k * .1, y * (r * .92 - k * .25), z - .5, .4), (4.9 - k * .25, y * (r * .66 - k * .4), z - 1.0, .22)], "chest", "bone", 5)
        # skin of the belly, folded back
        cloth(m, [(.8, y * 4.6 * b, 9.0), (1.4, y * 4.9 * b, 5.4), (1.4, y * 4.4 * b, 1.6)], 3.2, "chest", "gore", 3 + y, 6, 3)
    d = spill
    m.ball((1.0, 0, 4.4), (2.4, 3.3, 3.0), "chest", "gut", 7, 11, lumps=.12, seed=2)
    for i, (y, l, out) in enumerate(((-1.7, 11, 3.0), (.2, 17, 3.8), (1.9, 8, 2.9), (1.0, 13, 4.5))):
        z0 = 4.5 if d < 0 else 6
        m.tube([(1.8, y * .6, z0, .8), (out + 1, y, z0 + d * 1.2, .95), (out + 1.3, y + 1.1, z0 + d * l * .3, .8), (out + .7, y - .9, z0 + d * l * .55, .9), (out + 1.0, y + .8, z0 + d * l * .8, .75), (out + .6, y, z0 + d * l, .4)], "chest", "gut", 7)
    # the cords of the neck, and a head thrown open
    m.tube([(-1.0, 0, 19.5, 1.5), (-.7, 0, 23.6, 1.4)], "head", "raw", 8)
    m.tube([(.8, 0, 19.6, .8), (.9, 0, 23, .7)], "head", "gut", 6)
    for y in (1, -1):
        m.tube([(1.9, y * .7, 19.4, .4), (.8, y * 1.7, 22, .6), (-.8, y * 2.5, 24.6, .45)], "head", "raw", 5)
    skull(m, (.3, 0, 27.4), (0, 0, 0), .93, "head", "face", "bone", jaw=30, eyes="eyeball")
    m.ball((1.9, 0, 23.2), (1.3, 1.3, 1.4), "head", "black", 5, 8)
    m.tube([(.9, 0, 22.8, .5), (2.3, 0, 22.5, .6), (3.2, .3, 22.0, .3)], "head", "gut", 5, flat=.5)
    if scalp:                                               # a strip they missed
        m.ball((-1.4, .9, 28.8), (3.1, 2.7, 3.1), "head", "scalp", 6, 9, lumps=.07)
        cloth(m, [(-3.9, -1.2, 28.6), (-4.6, 1.0, 28.4), (-2.6, 3.2, 28.2)], 7, "head", "scalp", 9, 7, 4)


def staring(rgb, g):
    """An eyeball: the front is the middle of the picture."""
    n = rgb.shape[0]
    y, x = np.mgrid[0:n, 0:n] / n - .5
    d = np.hypot(x * 2, y)
    rgb[d < .30] = hexc("#54422c")
    rgb[d < .15] = hexc("#060404")
    red = np.clip((d - .34) * 3, 0, .8)[..., None]
    rgb[:] = rgb * (1 - red) + hexc("#5a100c") * red


# ---------------------------------------------------------------------------
def lay(m, build, pose, at=(0, 0, 0), turn=0, keep=None, fine=1.0):
    """Put a posed body into a model that has other things in it already. keep(bone name): which parts."""
    b = Model("body")
    b.res, b.fine = m.res, fine
    build(b)
    P, R, base = b.pose(pose), rot(0, 0, turn), 0
    for bones, v, t, uv, mat in b.parts:
        p = P[base:base + len(v)]
        base += len(v)
        if keep and not keep(bones[0]):
            continue
        if mat not in m.mats:
            m.mats[mat] = b.mats[mat]
            m.order.append(mat)
        m.parts.append((["root"] * len(v), p @ R.T + at, t, uv, mat))


def catmull(p, parts):
    """A smooth curve through the rows of p, `parts` steps between each two."""
    q = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    out = []
    for i in range(1, len(q) - 2):
        a, b, c, d = q[i - 1:i + 3]
        for t in np.arange(parts) / parts:
            out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    out.append(p[-1])
    return np.array(out)
