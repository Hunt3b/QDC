"""Makes the rooms of rooms.py less square.

The drawings there are boxes. Before a room is built, some of its floor along
the outside is filled in again, in one of the shapes below: eight-sided, round,
a coffin, a cave and so on. qmap.py and rooms.py then cut every corner of a wall
at an angle, so a flight of small steps comes out as one slanting wall.

Only plain floor is ever filled in, and never in front of a doorway. A shape
that would cut something off is thrown away and the next one tried.
"""
import math
import random

PLAIN = ".,=O"
MID = 6.5              # the middle of a 14 x 14 drawing


def octagon(r):
    n = r.choice((3, 4, 4, 5))
    return lambda x, y: min(x, 13 - x) + min(y, 13 - y) < n


def rounded(r):
    size = r.uniform(7.7, 8.4)
    return lambda x, y: math.hypot(x - MID, y - MID) > size


def coffin(r):
    """Wide at the shoulders, narrow at the feet."""
    foot, head, up = r.choice((2.6, 3.2)), r.choice((1.6, 2.4)), r.random() < .5

    def f(x, y):
        y = 13 - y if up else y
        edge = min(x, 13 - x)
        return edge < (foot * (1 - y / 9) if y < 9 else head * (y - 9) / 3)
    return f


def apse(r):
    """One end round, the other nearly square."""
    up, size = r.random() < .5, r.uniform(6.9, 7.4)

    def f(x, y):
        y = 13 - y if up else y
        return (y > 7 and math.hypot(x - MID, y - 6.6) > size) or min(x, 13 - x) + y < 2
    return f


def skew(r):
    """Two far corners gone, the other two hardly touched."""
    n, m, turn = r.choice((5, 6)), r.choice((1, 2)), r.random() < .5

    def f(x, y):
        x = 13 - x if turn else x
        return x + y < n or 26 - x - y < n or (13 - x) + y < m or x + 13 - y < m
    return f


def bays(r):
    """The walls come in on both sides of each doorway, and leave a bay in every corner."""
    deep = r.choice((1, 2))

    def f(x, y):
        a, b = min(x, 13 - x), min(y, 13 - y)
        return (a < deep and 3 <= b <= 4) or (b < deep and 3 <= a <= 4) or a + b < 2
    return f


def arrow(r):
    """All the walls lean one way."""
    n, turn = r.choice((4, 5)), r.randrange(4)

    def f(x, y):
        for _ in range(turn):
            x, y = 13 - y, x
        return x + y < n or x + (13 - y) < n or (13 - x) + y < 2 or 26 - x - y < 2
    return f


def cave(r):
    """No two sides alike."""
    bumps = [(r.uniform(.5, 1.25) / k, k, r.uniform(0, 7)) for k in (2, 3, 5, 7)]
    size = r.uniform(7.0, 7.5)

    def f(x, y):
        a = math.atan2(y - MID, x - MID)
        d = max(abs(x - MID), abs(y - MID)) * .45 + math.hypot(x - MID, y - MID) * .6
        return d > size + sum(h * math.sin(k * a + p) for h, k, p in bumps)
    return f


SHAPES = (octagon, rounded, coffin, apse, skew, bays, arrow)


def carve(rows, seed, check, caves=0.0):
    """rows: 16 strings with their outer wall. check(rows) raises if a room can't be walked."""
    r = random.Random(seed)
    order = list(SHAPES)
    r.shuffle(order)
    order.insert(0, cave) if r.random() < caves else order.append(cave)
    order += [octagon, bays]
    for make in order:
        f = make(r)
        g = [list(row) for row in rows]
        n = 0
        for y in range(14):
            for x in range(14):
                if not f(x, y) or (5 <= x <= 8 and not 2 < y < 11) or (5 <= y <= 8 and not 2 < x < 11):
                    continue
                if g[y + 1][x + 1] not in PLAIN:
                    continue
                g[y + 1][x + 1] = "#"
                n += 1
        # no slots one tile wide between a wall and what stands in the room
        for y in range(1, 15):
            for x in range(1, 15):
                if g[y][x] in ".,=" and rows[y][x] in ".,=" and not (6 <= x <= 9 or 6 <= y <= 9):
                    if (g[y][x - 1] == "#" and g[y][x + 1] in "#O") or (g[y - 1][x] == "#" and g[y + 1][x] in "#O"):
                        if rows[y][x - 1] != "#" or rows[y][x + 1] != "#":
                            g[y][x] = "#"
        out = ["".join(row) for row in g]
        if n < 6:
            continue
        try:
            check(out)
        except (AssertionError, StopIteration):
            continue
        return out, make.__name__
    return rows, "square"
