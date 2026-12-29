"""A small library for building Quake models (.mdl) out of simple shapes.

A Model is a set of bones with shapes stuck to them. An animation is a
function that says how each bone is turned at each moment. write() turns the
lot into a file Quake can load. tools/make_models.py uses it for everything
in qdc/progs that isn't Quake's own.

Directions are Quake's: x forward, y left, z up. Feet stand at z = -24.
"""
import math
import os
import struct

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
PAL = np.frombuffer(open(os.path.join(HERE, "palette.lmp"), "rb").read(), np.uint8).reshape(256, 3).astype(float)
ANORMS = np.array([[float(v) for v in line.split()] for line in open(os.path.join(HERE, "anorms.txt")) if line.strip()])
CELL = 64


def rot(rx=0, ry=0, rz=0):
    """Rotation: roll about x, then pitch about y (positive = nose down), then yaw about z."""
    a, b, c = (math.radians(v) for v in (rx, ry, rz))
    X = np.array([[1, 0, 0], [0, math.cos(a), -math.sin(a)], [0, math.sin(a), math.cos(a)]])
    Y = np.array([[math.cos(b), 0, math.sin(b)], [0, 1, 0], [-math.sin(b), 0, math.cos(b)]])
    Z = np.array([[math.cos(c), -math.sin(c), 0], [math.sin(c), math.cos(c), 0], [0, 0, 1]])
    return Z @ Y @ X


# ---------------------------------------------------------------------------
# Skins: each material is a 64 x 64 picture
# ---------------------------------------------------------------------------
def noise(rng, n=CELL, octaves=(4, 8, 16, 32)):
    """Soft noise that wraps round, roughly -1 to 1."""
    out = np.zeros((n, n))
    for k, o in enumerate(octaves):
        g = rng.normal(0, 1, (o, o))
        t = np.arange(n) * o / n
        i, f = t.astype(int), t - t.astype(int)
        f = f * f * (3 - 2 * f)
        j = (i + 1) % o
        a = g[np.ix_(i, i)] * (1 - f)[:, None] + g[np.ix_(j, i)] * f[:, None]
        b = g[np.ix_(i, j)] * (1 - f)[:, None] + g[np.ix_(j, j)] * f[:, None]
        out += (a * (1 - f)[None, :] + b * f[None, :]) / (1.5 ** k)
    return out / 1.6


def hexc(s):
    return np.array([int(s[i:i + 2], 16) for i in (1, 3, 5)], float)


def ramp(cols, t):
    """Colours along a ramp; t from 0 to 1."""
    c = np.array([hexc(x) for x in cols])
    t = np.clip(t, 0, 1) * (len(c) - 1)
    i = np.minimum(t.astype(int), len(c) - 2)
    f = (t - i)[..., None]
    return c[i] * (1 - f) + c[i + 1] * f


def skin(kind, cols, seed=1, glow=None):
    """A material. kind picks the pattern; cols go from dark to light."""
    rng = np.random.default_rng(seed)
    y, x = np.mgrid[0:CELL, 0:CELL] / CELL
    n = noise(rng)
    fine = rng.normal(0, 0.06, n.shape)
    if kind == "cloth":
        t = 0.5 + 0.13 * np.sin(x * math.tau * 9 + n * 0.8) + 0.14 * n - 0.25 * (y - 0.4)
    elif kind == "bark":
        t = 0.45 + 0.3 * np.sin(x * math.tau * 7 + noise(rng, octaves=(2, 4, 8)) * 3) * np.abs(np.cos(y * math.tau * 2 + n)) + 0.2 * n
    elif kind == "scales":
        s = np.abs(np.sin(x * math.tau * 5)) * np.abs(np.sin(y * math.tau * 5 + np.floor(x * 10) * math.pi / 2))
        t = 0.2 + 0.55 * s + 0.15 * n
    elif kind == "metal":
        t = 0.5 + 0.12 * n + 0.18 * np.cos(x * math.tau * 2) + np.where((y * 16) % 8 < 0.7, -0.3, 0)
        for _ in range(9):          # scratches
            a, b = rng.integers(0, CELL, 2)
            for k in range(rng.integers(4, 12)):
                t[(a + k) % CELL, (b + k // 2) % CELL] += 0.22
    elif kind == "worn":            # dull plate that has been through it: dents, pitting, no shine at all
        t = 0.44 + 0.20 * n + 0.08 * noise(rng, octaves=(8, 16)) - np.where(np.abs(noise(rng, octaves=(3, 6))) < 0.045, 0.22, 0)
        for _ in range(12):         # gouges, bright on one lip and dark on the other
            a, b = rng.integers(0, CELL, 2)
            for k in range(rng.integers(3, 9)):
                t[(a + k) % CELL, (b + k // 2) % CELL] += 0.16
                t[(a + k + 1) % CELL, (b + k // 2) % CELL] -= 0.16
    elif kind == "stone":
        t = 0.5 + 0.28 * n - np.where(np.abs(noise(rng)) < 0.06, 0.3, 0)
    elif kind == "leaf":
        t = 0.42 + 0.35 * n + 0.25 * (rng.random(n.shape) - 0.5) + 0.25 * (0.5 - y)
    elif kind == "flesh":
        v = np.abs(noise(rng, octaves=(4, 8, 16)))
        t = 0.52 + 0.22 * n - np.where(v < 0.07, 0.22, 0) + 0.1 * np.cos(x * math.tau)
    elif kind == "muscle":          # fibres running down a limb, bloody hollows, sinew at both ends
        fib = np.sin(x * math.tau * 9 + 1.6 * n + 3 * np.sin(y * math.pi)) * 0.5 + np.sin(x * math.tau * 23 + 2 * n) * 0.25
        t = 0.40 + 0.20 * fib + 0.20 * n - np.where(np.abs(noise(rng, octaves=(3, 6, 12))) < 0.10, 0.25, 0)
        t += 0.55 * np.clip((np.abs(y - 0.5) - 0.40) / 0.1, 0, 1) * (fib > -0.1)
    else:                           # plain
        t = 0.5 + 0.16 * n
    if kind == "bone":              # stained at the ends, where things were attached
        t = t - 0.34 * np.clip((np.abs(y - 0.5) - 0.30) / 0.2, 0, 1) - np.where(np.abs(noise(rng, octaves=(3, 6, 12))) < 0.06, 0.18, 0)
    rgb = ramp(cols, t + fine)
    g = np.zeros(n.shape, bool)
    if glow:
        c, amount = glow
        v = noise(rng, octaves=(4, 8, 16))
        g = np.abs(v) < amount
        rgb[g] = hexc(c)
    return rgb, g


def relief(rgb, g, kind, seed, n):
    """The same skin at n x n: the grain, pits and stains that only show at that size."""
    f = np.clip((np.arange(n) + .5) * CELL / n - .5, 0, CELL - 1)
    i = np.minimum(f.astype(int), CELL - 2)
    f = f - i
    big = rgb[i] * (1 - f)[:, None, None] + rgb[i + 1] * f[:, None, None]
    big = big[:, i] * (1 - f)[None, :, None] + big[:, i + 1] * f[None, :, None]
    at = np.arange(n) * CELL // n
    glow = g[np.ix_(at, at)]
    if g.any():
        big[glow] = rgb[np.ix_(at, at)][glow]
    rng = np.random.default_rng(seed + 900)
    y, x = np.mgrid[0:n, 0:n] / n
    rough, soft = noise(rng, n, (16, 32, 64)), noise(rng, n, (3, 6, 12))
    h = rough.copy()
    if kind == "muscle":
        h = 1.2 * np.sin(x * math.tau * 26 + 2.2 * soft + 5 * np.sin(y * math.pi)) + .7 * rough
    elif kind in ("bone", "plain"):
        h = .8 * rough - 2.0 * (np.abs(noise(rng, n, (6, 12, 24))) < .035) - 1.2 * (rough < -1.0)
    elif kind in ("bark", "cloth"):
        h = np.sin(x * math.tau * 34 + 3 * soft) + .8 * rough
    elif kind in ("stone", "metal", "worn"):
        h = 1.1 * rough - 2.4 * (np.abs(noise(rng, n, (4, 8, 16))) < .03)
    light = (np.roll(h, 1, 0) - np.roll(h, -1, 0)) * .5 + (np.roll(h, 1, 1) - np.roll(h, -1, 1)) * .3       # lit from the top left
    k = 1 + np.clip(light * .30, -.4, .45) + np.clip(h * .07, -.2, .1)
    k *= np.clip(1.02 + .22 * soft, .55, 1.15)                    # stains
    big[~glow] *= k[~glow][:, None]
    return np.clip(big, 0, 255), glow


def quant(rgb, glow):
    flat = rgb.reshape(-1, 3)
    out = np.zeros(len(flat), np.uint8)
    gl = glow.reshape(-1)
    w = np.array([0.9, 1.2, 0.8])
    d = (((flat[:, None] - PAL[None, :224]) * w) ** 2).sum(2)
    out[:] = d.argmin(1)
    if gl.any():
        d = (((flat[gl][:, None] - PAL[None, 224:255]) * w) ** 2).sum(2)
        out[gl] = 224 + d.argmin(1)
    return out.reshape(rgb.shape[:2])


class Model:
    def __init__(self, name):
        self.name = name
        self.bones = {}             # name -> (parent, pivot)
        self.mats = {}
        self.order = []
        self.parts = []             # (bone per vertex, verts, tris, uv, material)
        self.frames = []            # (name, {bone: (rx, ry, rz, tx, ty, tz)})
        self.loop = 0               # seconds a frame: the engine plays all the frames over and over by itself
        self.res = CELL             # skins this many pixels across each material
        self.fine = 1               # more than 1: rounder tubes and balls, and bends without corners
        self.bone("root", None, (0, 0, 0))

    def bone(self, name, parent, pivot):
        self.bones[name] = (parent, np.array(pivot, float))
        return name

    def mat(self, name, kind, cols, seed=1, glow=None, paint=None, fine_paint=None):
        """paint(rgb, glow) draws on the 64 x 64 skin, fine_paint on the finished one."""
        rgb, g = skin(kind, cols, seed, glow)
        if paint:
            paint(rgb, g)
        if self.res != CELL:
            rgb, g = relief(rgb, g, kind, seed, self.res)
        if fine_paint:
            fine_paint(rgb, g)
        self.mats[name] = (rgb, g)
        if name not in self.order:
            self.order.append(name)
        return name

    # shapes ---------------------------------------------------------------
    def _grid(self, rows, bone, mat, vspan=(0.02, 0.98), uspan=(0.02, 0.98), cap=(True, True)):
        """rows: rings of points, each ring the same length and closed."""
        n = len(rows[0])
        verts, uv, tris = [], [], []
        for k, ring in enumerate(rows):
            v = vspan[0] + (vspan[1] - vspan[0]) * k / max(1, len(rows) - 1)
            for i in range(n + 1):
                verts.append(ring[i % n])
                uv.append((uspan[0] + (uspan[1] - uspan[0]) * i / n, v))
        for k in range(len(rows) - 1):
            for i in range(n):
                a = k * (n + 1) + i
                b, c, d = a + 1, a + n + 1, a + n + 2
                tris += [(a, c, b), (b, c, d)]
        for end, k in ((0, 0), (1, len(rows) - 1)):
            if not cap[end]:
                continue
            mid = np.mean(rows[k], axis=0)
            if max(np.linalg.norm(np.array(p) - mid) for p in rows[k]) < 0.05:
                continue
            c = len(verts)
            verts.append(mid)
            uv.append((0.5, vspan[0] if end == 0 else vspan[1]))
            for i in range(n):
                a = k * (n + 1) + i
                tris.append((a, a + 1, c) if end == 0 else (a + 1, a, c))
        self.add(verts, tris, uv, bone, mat)

    def add(self, verts, tris, uv, bone, mat):
        assert mat in self.mats, mat
        self.parts.append(([bone] * len(verts) if isinstance(bone, str) else bone, np.array(verts, float), np.array(tris, int), np.array(uv, float), mat))

    def tube(self, pts, bone, mat, sides=8, flat=1.0, up=(0, 0, 1), cap=(True, True), smooth=True, **k):
        """Through points (x, y, z, radius). flat squashes it along `up`."""
        if self.fine > 1:
            if max(q[3] for q in pts) > .6 and sides > 4:
                sides = round(sides * self.fine)
            if smooth and len(pts) > 2:
                import bodies
                q = bodies.catmull(np.array(pts, float), 2 if self.fine < 1.6 else 3)
                least, most = min(q[3] for q in pts), max(q[3] for q in pts)
                q[:, 3] = np.clip(q[:, 3], least, most)
                pts = [tuple(v) for v in q]
        p = np.array([q[:3] for q in pts], float)
        r = [q[3] for q in pts]
        rows = []
        up = np.array(up, float)
        for i in range(len(p)):
            d = p[min(i + 1, len(p) - 1)] - p[max(i - 1, 0)]
            d /= np.linalg.norm(d) + 1e-9
            u = up if abs(d @ up) < 0.93 else np.array([1.0, 0, 0])
            s = np.cross(d, u); s /= np.linalg.norm(s)
            t = np.cross(s, d)
            rows.append([p[i] + (s * math.cos(a) + t * math.sin(a) * flat) * r[i] for a in -np.arange(sides) * math.tau / sides])
        self._grid(rows, bone, mat, cap=cap, **k)

    def ball(self, c, r, bone, mat, lat=6, lon=8, lumps=0.0, seed=1, turn=(0, 0, 0), **k):
        r = (r, r, r) if not hasattr(r, "__len__") else r
        if self.fine > 1 and max(r) > 1:
            lat, lon = round(lat * self.fine), round(lon * self.fine)
        rng = np.random.default_rng(seed)
        R = rot(*turn)
        rows = []
        for j in range(lat + 1):
            a = math.pi * j / lat
            ring = []
            for i in range(lon):
                b = math.pi + math.tau * i / lon          # the seam is at the back
                k2 = 1 + (rng.normal(0, lumps) if 0 < j < lat else 0)
                v = np.array([math.sin(a) * math.cos(b) * r[0], math.sin(a) * math.sin(b) * r[1], math.cos(a) * r[2]]) * k2
                ring.append(np.array(c) + R @ v)
            rows.append(ring[:1] + ring[:0:-1])       # the other way round, and still starting at the back
        self._grid(rows, bone, mat, cap=(False, False), **k)

    def box(self, lo, hi, bone, mat, turn=(0, 0, 0), taper=1.0):
        lo, hi = np.array(lo, float), np.array(hi, float)
        mid, h = (lo + hi) / 2, (hi - lo) / 2
        R = rot(*turn)
        verts, tris, uv = [], [], []
        for ax in range(3):
            for s in (-1, 1):
                u, v = (ax + 1) % 3, (ax + 2) % 3
                base = len(verts)
                for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                    q = np.zeros(3)
                    q[ax], q[u], q[v] = s, a, b
                    if q[2] > 0:
                        q[0] *= taper; q[1] *= taper
                    verts.append(mid + R @ (q * h))
                    uv.append((0.5 + 0.47 * a, 0.5 - 0.47 * b))
                t = [(base, base + 1, base + 2), (base, base + 2, base + 3)]
                tris += [(a, c, b) for a, b, c in t] if s > 0 else t
        self.add(verts, tris, uv, bone, mat)

    def blade(self, outline, thick, bone, mat, axis=2):
        """A flat shape: outline points (x, y), with sharp edges."""
        pts = np.array(outline, float)
        n = len(pts)
        mid = pts.mean(0)
        span = pts.max(0) - pts.min(0) + 1e-6
        verts, uv, tris = [], [], []
        for s in (1, -1):
            for x, y in pts:
                verts.append((x, y, 0) if axis == 2 else (x, 0, y))
                uv.append(tuple(0.05 + 0.9 * (np.array([x, y]) - pts.min(0)) / span))
            verts.append((mid[0], mid[1], s * thick) if axis == 2 else (mid[0], s * thick, mid[1]))
            uv.append((0.5, 0.5))
        for i in range(n):
            j = (i + 1) % n
            f = axis == 2
            tris.append((i, n, j) if f else (i, j, n))
            tris.append((n + 1 + j, 2 * n + 1, n + 1 + i) if f else (n + 1 + j, n + 1 + i, 2 * n + 1))
        a = sum(pts[i][0] * pts[(i + 1) % n][1] - pts[(i + 1) % n][0] * pts[i][1] for i in range(n))
        if a < 0:
            tris = [(x, z, y) for x, y, z in tris]
        self.add(verts, tris, uv, bone, mat)

    # animation ------------------------------------------------------------
    def anim(self, name, count, fn):
        """fn(t) for t = 0..1 returns {bone: (rx, ry, rz[, tx, ty, tz])}."""
        first = len(self.frames)
        for i in range(count):
            self.frames.append((f"{name}{i + 1}", fn(i / count)))
        return first

    def pose(self, frame):
        mats = {}

        def get(b):
            if b in mats:
                return mats[b]
            parent, piv = self.bones[b]
            v = frame.get(b, (0, 0, 0))
            if isinstance(v, np.ndarray):           # a finished rotation, rather than three angles
                R, T = v, np.zeros(3)
            else:
                v = tuple(v) + (0, 0, 0)
                R, T = rot(*v[:3]), np.array(v[3:6], float)
            pr, pt = get(parent) if parent else (np.eye(3), np.zeros(3))
            t = piv + T - R @ piv
            mats[b] = (pr @ R, pr @ t + pt)
            return mats[b]
        out = []
        for bones, verts, *_ in self.parts:
            if len(set(bones)) == 1:
                R, t = get(bones[0])
                out.append(verts @ R.T + t)
            else:
                out.append(np.array([get(b)[0] @ v + get(b)[1] for b, v in zip(bones, verts)]))
        return np.vstack(out)

    def write(self, path, flags=0):
        if not self.frames:
            self.frames = [("still1", {})]
        cols = 4
        rowsn = (len(self.order) + cols - 1) // cols
        CELL = self.res
        W, H = CELL * cols, CELL * rowsn
        img, full = np.zeros((H, W), np.uint8), np.zeros((H, W, 3), np.uint8)
        for i, m in enumerate(self.order):
            r, c = divmod(i, cols)
            img[r * CELL:(r + 1) * CELL, c * CELL:(c + 1) * CELL] = quant(*self.mats[m])
            full[r * CELL:(r + 1) * CELL, c * CELL:(c + 1) * CELL] = np.clip(self.mats[m][0], 0, 255)
        if getattr(self, "bright", False):          # Quake's 256 colours have next to no green in them: the engine takes this picture instead
            with open(path + "_0.tga", "wb") as f:
                f.write(struct.pack("<3B5x4H2B", 0, 0, 2, 0, 0, W, H, 24, 0x20) + full[..., ::-1].tobytes())
        uv, tris, base = [], [], 0
        for bones, verts, tr, u, mat in self.parts:
            r, c = divmod(self.order.index(mat), cols)
            uv.append(np.stack([c * CELL + 0.5 + np.clip(u[:, 0], 0, 1) * (CELL - 2), r * CELL + 0.5 + np.clip(u[:, 1], 0, 1) * (CELL - 2)], 1))
            tris.append(tr + base)
            base += len(verts)
        uv, tris = np.vstack(uv).astype(int), np.vstack(tris)
        poses = [self.pose(f) for _, f in self.frames]
        every = np.vstack(poses)
        lo, hi = every.min(0) - 0.01, every.max(0) + 0.01
        scale = (hi - lo) / 255
        rad = float(np.linalg.norm(every, axis=1).max())
        out = [struct.pack("<4si3f3ff3f", b"IDPO", 6, *scale, *lo, rad, 0, 0, 0),
               struct.pack("<8if", 1, W, H, base, len(tris), 1 if self.loop else len(poses), 1 if self.loop else 0, flags, 8.0),
               struct.pack("<i", 0), img.tobytes()]
        for x, y in uv:
            out.append(struct.pack("<3i", 0, x, y))
        for t in tris:
            out.append(struct.pack("<4i", 1, *t))
        if self.loop:
            q = np.clip(np.round((every - lo) / scale), 0, 255).astype(int)
            out.append(struct.pack("<2i4B4B", 1, len(poses), *q.min(0), 0, *q.max(0), 0))
            out.append(struct.pack(f"<{len(poses)}f", *[self.loop * (i + 1) for i in range(len(poses))]))
        for (nm, _), p in zip(self.frames, poses):
            q = np.clip(np.round((p - lo) / scale), 0, 255).astype(int)
            e1, e2 = p[tris[:, 1]] - p[tris[:, 0]], p[tris[:, 2]] - p[tris[:, 0]]
            fn = np.cross(e2, e1)                     # Quake's triangles wind the other way
            vn = np.zeros_like(p)
            for k in range(3):
                np.add.at(vn, tris[:, k], fn)
            vn /= np.linalg.norm(vn, axis=1, keepdims=True) + 1e-9
            ni = (vn @ ANORMS.T).argmax(1)
            lo8, hi8 = q.min(0), q.max(0)
            out.append((b"" if self.loop else struct.pack("<i", 0)) + struct.pack("<4B4B", *lo8, 0, *hi8, 0) + nm.encode()[:15].ljust(16, b"\0"))
            out.append(np.hstack([q, ni[:, None]]).astype(np.uint8).tobytes())
        data = b"".join(out)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        open(path, "wb").write(data)
        return base, len(tris), len(poses), len(data)

    def preview(self, frame=0, size=220, view=(55, 30)):
        """A quick picture, for looking at a model without starting the game."""
        from PIL import Image
        p = self.pose(self.frames[frame][1]) if self.frames else self.pose({})
        R = rot(0, 0, 90 + view[1])
        q = p @ R.T
        a = math.radians(view[0])
        sx, sy = q[:, 0], q[:, 2] * math.cos(a) + q[:, 1] * math.sin(a)
        dz = q[:, 2] * math.sin(a) - q[:, 1] * math.cos(a)
        k = size * 0.86 / max(np.ptp(sx), np.ptp(sy))
        X, Y = (sx - (sx.max() + sx.min()) / 2) * k + size / 2, size / 2 - (sy - (sy.max() + sy.min()) / 2) * k
        img, zb = np.full((size, size, 3), 40.0), np.full((size, size), -1e9)
        base = 0
        L = np.array([-0.4, -0.3, 0.86])
        for bones, verts, tr, u, mat in self.parts:
            rgb, glow = self.mats[mat]
            for t in tr:
                i = t + base
                x, y, z = X[i], Y[i], dz[i]
                n = np.cross(p[i[2]] - p[i[0]], p[i[1]] - p[i[0]])
                n = n / (np.linalg.norm(n) + 1e-9)
                area = (x[1] - x[0]) * (y[2] - y[0]) - (x[2] - x[0]) * (y[1] - y[0])
                if area <= 1e-6:
                    continue
                x0, x1 = int(max(0, x.min())), int(min(size - 1, x.max() + 1))
                y0, y1 = int(max(0, y.min())), int(min(size - 1, y.max() + 1))
                if x0 > x1 or y0 > y1:
                    continue
                gy, gx = np.mgrid[y0:y1 + 1, x0:x1 + 1]
                w1 = ((gx - x[0]) * (y[2] - y[0]) - (x[2] - x[0]) * (gy - y[0])) / area
                w2 = ((x[1] - x[0]) * (gy - y[0]) - (gx - x[0]) * (y[1] - y[0])) / area
                w0 = 1 - w1 - w2
                zz = w0 * z[0] + w1 * z[1] + w2 * z[2]
                m = (w0 >= -.001) & (w1 >= -.001) & (w2 >= -.001) & (zz > zb[y0:y1 + 1, x0:x1 + 1])
                if not m.any():
                    continue
                uu = w0 * u[t[0]][0] + w1 * u[t[1]][0] + w2 * u[t[2]][0]
                vv = w0 * u[t[0]][1] + w1 * u[t[1]][1] + w2 * u[t[2]][1]
                iu, iv = np.clip((uu * (len(rgb) - 1)).astype(int), 0, len(rgb) - 1), np.clip((vv * (len(rgb) - 1)).astype(int), 0, len(rgb) - 1)
                col = rgb[iv, iu] * np.where(glow[iv, iu], 1.3, 0.45 + 0.75 * max(0, n @ L))[..., None]
                img[y0:y1 + 1, x0:x1 + 1][m] = col[m]
                zb[y0:y1 + 1, x0:x1 + 1][m] = zz[m]
            base += len(verts)
        return Image.fromarray(np.clip(img, 0, 255).astype(np.uint8))
