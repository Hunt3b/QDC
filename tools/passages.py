"""Corridors and odd-shaped rooms for the random levels.

The rooms in rooms.py fill their whole square. These don't: only the floor
and the walls around it are built, and the rest of the square is left as
black nothing, so passages wind through the dark between the rooms.

Every drawing is a 16 x 16 grid, g[y][x] with y = 0 at the south. A way out is
always two tiles wide, in the middle of its side. SIDES says which sides a
drawing can connect to; an unused one is plugged with a bit of wall.
"""
import random

E, N, W, S = 1, 2, 4, 8
OPEN = ".,=~w123Pn"


def blank():
    return [["#"] * 16 for _ in range(16)]


def carve(g, x, y, w=2, h=2, c="."):
    for j in range(y, y + h):
        for i in range(x, x + w):
            if 0 <= i < 16 and 0 <= j < 16:
                g[j][i] = c


def path(g, *pts, w=2, c="."):
    """A passage w tiles wide through these corners (its south-west tile)."""
    for (x1, y1), (x2, y2) in zip(pts, pts[1:]):
        assert x1 == x2 or y1 == y2
        carve(g, min(x1, x2), min(y1, y2), abs(x2 - x1) + w, abs(y2 - y1) + w, c)


def disc(g, cx, cy, r, c="."):
    for j in range(1, 15):
        for i in range(1, 15):
            if (i - cx) ** 2 + (j - cy) ** 2 <= r * r:
                g[j][i] = c


def put(g, c, *tiles):
    for x, y in tiles:
        g[y][x] = c


NN, SS, EE, WW = (7, 14), (7, 0), (14, 7), (0, 7)


# --- corridors ---------------------------------------------------------------
def zigzag():
    g = blank()
    path(g, SS, (7, 2), (2, 2), (2, 6), (11, 6), (11, 11), (7, 11), NN)
    put(g, "P", (6, 6))
    return g, N | S


def gallery():
    """A long hall with pillars and alcoves."""
    g = blank()
    path(g, SS, NN)
    carve(g, 5, 2, 6, 12)
    for y in (3, 7, 11):
        carve(g, 3, y, 2, 2, ","); carve(g, 11, y, 2, 2, ",")
    put(g, "O", (6, 5), (9, 5), (6, 9), (9, 9))
    carve(g, 7, 2, 2, 12, "=")
    put(g, "P", (7, 7))
    return g, N | S


def bridge():
    """A narrow way across a drop."""
    g = blank()
    path(g, SS, NN)
    carve(g, 2, 4, 12, 8, "~")
    path(g, (7, 3), (7, 5), (4, 5), (4, 9), (7, 9), (7, 12), c="=")
    for j in range(4, 12):
        for i in range(2, 14):
            if g[j][i] == "=":
                g[j][i] = "n"
    put(g, "P", (4, 7))
    return g, N | S


def loop():
    """Two ways round a block."""
    g = blank()
    path(g, SS, (7, 2), (2, 2), (2, 11), (7, 11), NN)
    path(g, (7, 2), (12, 2), (12, 11), (7, 11))
    put(g, "P", (12, 6))
    return g, N | S


def elbow():
    g = blank()
    path(g, NN, (7, 11), (3, 11), (3, 4), (8, 4), (8, 7), EE)
    carve(g, 1, 8, 2, 2, ",")
    put(g, "P", (3, 5))
    return g, N | E


def stairs():
    """Round the corner over some steps."""
    g = blank()
    path(g, NN, (7, 7), EE)
    carve(g, 5, 5, 6, 6)
    carve(g, 5, 5, 3, 3, "1"); carve(g, 5, 5, 2, 2, "2")
    path(g, (3, 5), (3, 12)); path(g, (3, 12), (7, 12)); path(g, (3, 5), (5, 5))
    put(g, "P", (3, 9))
    return g, N | E


def long_elbow():
    g = blank()
    path(g, NN, (7, 12), (12, 12), (12, 2), (3, 2), (3, 7), (8, 7), EE)
    put(g, "P", (7, 2))
    # the last stretch would run into the first: a gap in the wall between them
    return g, N | E


def tee():
    g = blank()
    path(g, WW, (4, 7), (4, 4), (10, 4), (10, 7), EE)
    path(g, (7, 4), (7, 9), (5, 9), (5, 12), (7, 12), NN)
    put(g, "P", (7, 7))
    return g, N | E | W


def tee_chamber():
    g = blank()
    path(g, WW, EE)
    path(g, (7, 7), NN)
    disc(g, 7.5, 7.5, 4.1)
    put(g, "~", (7, 7), (8, 7), (7, 8), (8, 8))
    put(g, "O", (5, 5), (10, 5), (5, 10), (10, 10))
    put(g, "P", (7, 5))
    return g, N | E | W


def crossing():
    g = blank()
    path(g, SS, NN); path(g, WW, EE)
    disc(g, 7.5, 7.5, 4.6)
    for x, y in ((5, 5), (10, 5), (5, 10), (10, 10)):
        put(g, "O", (x, y))
    carve(g, 7, 1, 2, 14, "="); carve(g, 1, 7, 14, 2, "=")
    put(g, "P", (7, 9))
    return g, 15


def pinwheel():
    """Four ways that each miss the middle."""
    g = blank()
    path(g, SS, (7, 3), (4, 3), (4, 10)); path(g, WW, (4, 7))
    path(g, NN, (7, 11), (10, 11), (10, 4)); path(g, EE, (10, 7))
    path(g, (4, 10), (7, 10), (7, 11)); path(g, (7, 3), (7, 4), (10, 4))
    put(g, "P", (4, 5))
    return g, 15


def undercroft():
    """Low vaults, all pillars."""
    g = blank()
    carve(g, 2, 2, 12, 12)
    for a in (4, 7, 8, 11):
        for b in (4, 11):
            put(g, "O", (a, b)) if a not in (7, 8) else None
    for a, b in ((2, 2), (2, 13), (13, 2), (13, 13), (4, 7), (4, 8), (11, 7), (11, 8), (6, 6), (9, 6), (6, 9), (9, 9)):
        put(g, "#", (a, b))
    path(g, SS, (7, 2)); path(g, (7, 13), NN); path(g, WW, (2, 7)); path(g, (13, 7), EE)
    put(g, ".", (4, 7), (4, 8), (11, 7), (11, 8))
    put(g, "P", (7, 7))
    return g, 15


# --- odd rooms ---------------------------------------------------------------
def rotunda():
    g = blank()
    disc(g, 7.5, 7.5, 6.6)
    disc(g, 7.5, 7.5, 3.3, "~"); disc(g, 7.5, 7.5, 2.3, ",")
    carve(g, 7, 4, 2, 2, "=")
    for a in (SS, NN, WW, EE):
        path(g, a, a)
    put(g, "O", (3, 3), (12, 3), (3, 12), (12, 12))
    put(g, "P", (7, 7))
    return g, 15


def bent_hall():
    g = blank()
    carve(g, 1, 1, 8, 13); carve(g, 1, 6, 14, 8)
    put(g, "O", (3, 3), (6, 3), (3, 11), (6, 11), (10, 11), (12, 11), (10, 8))
    carve(g, 11, 6, 2, 2, "~")
    path(g, SS, (7, 2)); path(g, NN, (7, 12)); path(g, WW, (2, 7)); path(g, (12, 8), (13, 8)); path(g, EE, (13, 7))
    put(g, "P", (4, 6))
    return g, 15


def chapel():
    """A cross with an altar in one arm."""
    g = blank()
    carve(g, 5, 1, 6, 14); carve(g, 1, 5, 14, 6)
    carve(g, 6, 11, 4, 3, "1"); carve(g, 6, 13, 4, 1, "1")
    put(g, "O", (5, 3), (10, 3), (3, 10), (12, 10), (3, 5), (12, 5))
    for a in (SS, NN, WW, EE):
        path(g, a, a)
    put(g, "P", (6, 12))
    return g, 15


def lobes():
    """Three round chambers run together."""
    g = blank()
    disc(g, 4.6, 10.4, 3.9); disc(g, 10.6, 10.4, 3.9); disc(g, 7.5, 4.6, 3.9)
    disc(g, 4.6, 11, 1.2, "w"); disc(g, 10.6, 11, 1.2, "w")
    path(g, WW, (4, 7)); path(g, (10, 7), EE); path(g, (7, 7), NN); path(g, SS, (7, 3))
    put(g, "P", (7, 4))
    return g, 15


def diamond():
    g = blank()
    for j in range(1, 15):
        for i in range(1, 15):
            if abs(i - 7.5) + abs(j - 7.5) <= 7.2:
                g[j][i] = "."
    for i, j in ((7, 11), (8, 11), (7, 4), (8, 4), (4, 7), (4, 8), (11, 7), (11, 8)):
        g[j][i] = ","
    put(g, "O", (5, 5), (10, 5), (5, 10), (10, 10))
    for a in (SS, NN, WW, EE):
        path(g, a, a)
    put(g, "P", (7, 7))
    return g, 15


def cave(seed, wet=None):
    """Hollowed out by the usual trick: random holes, then rub the edges smooth."""
    r = random.Random(seed)
    while True:
        g = [[1 if x in (0, 15) or y in (0, 15) or r.random() < 0.43 else 0 for x in range(16)] for y in range(16)]
        for _ in range(4):
            n = [[sum(g[(y + b) % 16][(x + a) % 16] for a in (-1, 0, 1) for b in (-1, 0, 1)) for x in range(16)] for y in range(16)]
            g = [[1 if x in (0, 15) or y in (0, 15) or n[y][x] >= 5 else 0 for x in range(16)] for y in range(16)]
        out = blank()
        for y in range(16):
            for x in range(16):
                if not g[y][x]:
                    out[y][x] = "."
        disc(out, 7.5, 7.5, 2.3)
        for a in ((SS, (7, 6)), (NN, (7, 8)), (WW, (6, 7)), (EE, (8, 7))):
            path(out, *a)
        # keep only what hangs together
        seen, q = {(7, 7)}, [(7, 7)]
        while q:
            x, y = q.pop()
            for a, b in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if 0 <= a < 16 and 0 <= b < 16 and (a, b) not in seen and out[b][a] != "#":
                    seen.add((a, b)); q.append((a, b))
        for y in range(16):
            for x in range(16):
                if (x, y) not in seen:
                    out[y][x] = "#"
        if 85 <= len(seen) <= 135:
            break
    if wet:
        spots = [p for p in seen if 2 <= p[0] <= 13 and 2 <= p[1] <= 13 and not (p[0] in (6, 7, 8, 9) or p[1] in (6, 7, 8, 9))]
        r.shuffle(spots)
        for x, y in spots[:14]:
            out[y][x] = wet
    out[7][7] = "P"
    return out, 15


CORRIDORS = [zigzag, gallery, bridge, loop, elbow, stairs, long_elbow, tee, tee_chamber, crossing, pinwheel, undercroft]
ROOMS = [rotunda, bent_hall, chapel, lobes, diamond]


def turned(g, mask, how):
    """Turn a drawing a quarter `how` times anticlockwise."""
    for _ in range(how):
        g = [[g[15 - x][y] for x in range(16)] for y in range(16)]
        mask = ((mask << 1) | (mask >> 3)) & 15
    return g, mask


def everything(seed):
    """(name, rows from the south, sides) for one kit."""
    out = []
    # straight ones two ways, bends and tees all four: each needs every direction
    turns = {"zigzag": (0, 1), "gallery": (0, 1), "bridge": (seed % 2,), "loop": ((seed + 1) % 2,), "elbow": (0, 1, 2, 3),
             "stairs": (seed % 4,), "long_elbow": ((seed + 2) % 4,), "tee": (0, 1, 2, 3), "tee_chamber": (seed % 4,)}
    for f in CORRIDORS:
        for how in turns.get(f.__name__, (seed % 4,)):
            g, m = turned(*f(), how)
            out.append(("-c" + f.__name__, g, m))
    for f in ROOMS:
        g, m = turned(*f(), (seed + 1) % 4)
        out.append(("-r" + f.__name__, g, m))
    out.append(("-rcave", *cave(seed * 7 + 1)))
    out.append(("-rcave", *cave(seed * 7 + 2, "w" if seed == 2 else "~")))
    return [(n, ["".join(r) for r in g], m) for n, g, m in out]


if __name__ == "__main__":
    for n, g, m in everything(2):
        print(n, m)
        print("\n".join(g[::-1]).replace("#", " "))
