"""The houses in Hallowmere you can walk into. From outside each is what Town.house() has
always drawn; the roof, the upper floor and what the front wall has above the height of a
table are a brush model of their own (qdc_openroof), which each player's game opens while
their hero is inside (Roof_Predraw in src/csqc/ents.qc). Who lives in them, and what they
think of people who break their pots, is src/ssqc/homes.qc: ROOMS is in the same order as
the numbers there. The houses in the other towns are numbered from 100, and get a room out
of common(). And Joss's shack: the title screen's porch (porch.py), by the water at Marrowby.
"""
import random
import re

from qmap import ALT, SOLID, TILE, WATER, box, octagon, prism, roof
from tavern import stool

# Whose doors have to be opened (src/ssqc/homes.qc). In Hallowmere the inn and the potter keep open house;
# elsewhere every fifth does, and the hall in Skarhold.
OPEN = 0, 5
DOORS = {1: "Old Garrick's Door", 2: "An Old Man's Door", 3: "Goodwife Ansel's Door", 4: "The Baker's Door", 6: "Sergeant Hale's Door",
         7: "A Quiet House", 8: "Long Marget's Door", 113: "The Counting House"}
T, LOW, TOP, GAP = 10, 46, 80, 34          # walls: how thick, how high the front one stays, how high the rest; half a doorway


def shut(m, who):
    return who not in OPEN if who < 100 else who % 5 != 1


def door(m, hx, hy, y, side, wide, z1, z2, lock=0, who=0, name="A Front Door"):
    """A door that is shut. (hx, hy): its hinge, on the side it opens to (1 = east); it swings out and lies flat
    against the front. y: where its face is. lock: 1 = nobody gets in, but there is a light on, 2 = and there isn't."""
    p, q = sorted((hx, hx - side * wide))
    m.brush_ents.append(("qdc_housedoor", dict(qdc_kind=who, netname=name, count=side, qdc_wide=wide, qdc_lock=lock), [
        box(p, y, z1, q, y + 4, z2, "vil_door", scale=.5, ofs=(64, 0)), box(hx - 4, hy - 4, 29, hx + 4, hy + 4, 37, "origin")]))


def open_house(m, x, y, w, d, floors, roof_tex, wall, sign, mid, who, room=None):
    """What there is of a house that opens. mid: where its door is. who: its number (FOLK_HOME + who).
    room: what furnishes it, if not ROOMS"""
    a, b, _ = m.pos(x - 0.5, y - 0.5)
    x1, y1, x2, y2 = a + 8, b + 12, a + w * TILE - 8, b + d * TILE - 8
    mid = min(max(mid, x1 + 60), x2 - 60)
    D, up, r = m.detail, [], random.Random(900 + who)
    m.rect("k", x, y, w, d)
    D.append(box(x1 - 4, y1 - 4, 0, x2 + 4, y2 + 4, 10, "vil_castle", top="mar_plank"))
    D.append(box(mid - GAP - 4, y1 - 26, 0, mid + GAP + 4, y1 - 4, 5, "vil_block"))
    D.extend([box(x1, y2 - T, 10, x2, y2, TOP, wall, scale=.625), box(x1, y1, 10, x1 + T, y2 - T, TOP, wall, scale=.625), box(x2 - T, y1, 10, x2, y2 - T, TOP, wall, scale=.625)])
    for p, q in ((x1 + T, mid - GAP), (mid + GAP, x2 - T)):
        D.append(box(p, y1, 10, q, y1 + T, LOW, wall, top="vil_beam", scale=.625))
        up.append(box(p, y1 + .5, LOW, q, y1 + T - .5, TOP, wall, scale=.625))
    for s in (-1, 1):
        D.append(box(mid + s * GAP - 4, y1 - 3, 10, mid + s * GAP + 4, y1 + T + 1, LOW + 2, "vil_beam"))
        up.append(box(mid + s * GAP - 4, y1 - 3, LOW + 2, mid + s * GAP + 4, y1 + T + 1, TOP, "vil_beam"))
    s = -1 if mid - x1 > x2 - mid else 1
    if shut(m, who):
        door(m, mid + s * (GAP - 4), y1 - 3, y1 - 1, s, 60, 10.5, 76, who=who, name=DOORS.get(who, "A Front Door"))
    else:                                                # it stands open
        p, q = sorted((mid + s * (GAP + 5), mid + s * (GAP + 47)))
        up.append(box(p, y1 - 4, 8, q, y1 - .5, 74, "vil_door", scale=.5, ofs=(64, 0)))
    up.append(box(x1 + 1, y1 + 1, TOP - 3, x2 - 1, y2 - 1, TOP + 2, "vil_beam"))        # the ceiling
    z = TOP + 2
    if floors > 1:
        up.extend([box(x1 - 9, y1 - 11, z - 4, x2 + 9, y1 + 1, z + 4, "vil_beam"), box(x1 - 7, y1 - 9, z + 4, x2 + 7, y2 + 4, 148, wall, scale=.5)])
        z = 148
    n = 0
    for fl in range(floors):                             # windows, and the light in them
        wx = x1 + 34
        while wx < x2 - 24:
            if fl or abs(wx - mid) > 96:
                zz, yy = (50, y1) if not fl else (104, y1 - 9)
                on = not fl or r.random() < .65
                up.append(box(wx - 13, yy - 3, zz, wx + 13, yy, zz + (24 if not fl else 26), "vil_window" if on else "vil_glass", scale=.81 if on else .5, ofs=(16, 0)))
                if on:
                    m.ents.append(("light", (wx, yy - 26, zz + 8), dict(light=140, _color="1 0.7 0.3")))
            wx += 62
    rise = (y2 - y1) * .46
    up.append(roof(x1 - 16, y1 - 20, x2 + 16, y2 + 14, z, rise, roof_tex, wall))
    up.append(box(x2 - 53, (y1 + y2) / 2 + 6, z, x2 - 27, (y1 + y2) / 2 + 32, z + rise + 26, "vil_castle"))
    if sign:
        k = -s
        p, q = sorted((mid + k * 42, mid + k * 46))
        up.append(box(p, y1 - 40, 66, q, y1, 70, "vil_beam"))
        up.append(box(p + 1, y1 - 38, 40, q - 1, y1 - 14, 64, sign, scale=.4))
    m.brush_ents.append(("qdc_openroof", dict(qdc_in1=f"{x1:g} {y1 + 4:g} 0", qdc_in2=f"{x2:g} {y2:g} 0"), up))
    m.ents.append(("light", (mid, y1 - 30, 40), dict(light=130, _color="1 0.6 0.25")))
    Room(m, who, x1 + T, y1 + T, x2 - T, y2 - T, mid).furnish(room)


def shifted(brush, dx, dy, dz):
    return [re.sub(r"\( (\S+) (\S+) (\S+) \)", lambda q: f"( {float(q[1]) + dx:g} {float(q[2]) + dy:g} {float(q[3]) + dz:g} )", f) for f in brush]


def open_hall(m, x, y, w, d, high, who, room=None):
    """The same for a northern one (Hoar.hall)."""
    a, b, _ = m.pos(x - .5, y - .5)
    x1, y1, x2, y2 = a + 10, b + 14, a + w * TILE - 10, b + d * TILE - 10
    D, up, mid, t = m.detail, [], (x1 + x2) / 2, 14
    m.rect("k", x, y, w, d)
    D.append(box(x1 - 6, y1 - 6, 0, x2 + 6, y2 + 6, 10, "rim_rock", top="mar_plank"))
    D.append(box(mid - 40, y1 - 34, 0, mid + 40, y1 - 6, 5, "vil_beam"))
    D.extend([box(x1, y2 - t, 10, x2, y2, high, "rim_log"), box(x1, y1, 10, x1 + t, y2 - t, high, "rim_log"), box(x2 - t, y1, 10, x2, y2 - t, high, "rim_log")])
    for p, q in ((x1 + t, mid - GAP), (mid + GAP, x2 - t)):
        D.append(box(p, y1, 10, q, y1 + t, LOW, "rim_log"))
        up.append(box(p, y1 + .5, LOW, q, y1 + t - .5, high, "rim_log"))
    q = x1 + 30
    while q < x2 - 20:
        if abs(q - mid) > 56:
            D.append(box(q - 7, y1 - 9, 0, q + 7, y1, LOW, "rim_carve", scale=.5))
            up.append(box(q - 7, y1 - 9, LOW, q + 7, y1, high + 8, "rim_carve", scale=.5))
        q += 96
    for s in (-1, 1):
        D.append(box(mid + s * (GAP + 5) - 5, y1 - 12, 0, mid + s * (GAP + 5) + 5, y1 + t, LOW + 4, "rim_carve", scale=.5))
        up.append(box(mid + s * (GAP + 5) - 5, y1 - 12, LOW + 4, mid + s * (GAP + 5) + 5, y1 + t, 88, "rim_carve", scale=.5))
    up.append(box(mid - 48, y1 - 13, 80, mid + 48, y1, 94, "rim_carve", scale=.5))
    if shut(m, who):
        door(m, mid + GAP, y1 - 14, y1 - 11, 1, 68, 10.5, 79, who=who)
    up.append(box(x1 + 1, y1 + 1, max(high, 82) - 2, x2 - 1, y2 - 1, max(high, 82) + 2, "vil_beam"))
    rise = (y2 - y1) * .62
    up.append(roof(x1 - 20, y1 - 26, x2 + 20, y2 + 18, high, rise, "rim_roof", "rim_log"))
    cy = (y1 + y2) / 2 - 4
    for s, e in ((-1, x1 - 20), (1, x2 + 20)):
        up += [box(min(e, e + s * 10), cy - 6, high + rise - 10, max(e, e + s * 10), cy + 6, high + rise + 34, "rim_carve", scale=.5), box(min(e, e + s * 26), cy - 5, high + rise + 22, max(e, e + s * 26), cy + 5, high + rise + 34, "rim_carve", scale=.5)]
    m.ents += [("light", (mid, y1 - 40, 70), dict(light=300, _color="1 0.62 0.28", style=1)), ("qdc_smoke", (mid + 60, cy, high + rise + 10), {})]
    m.brush_ents.append(("qdc_openroof", dict(qdc_in1=f"{x1:g} {y1 + 4:g} 0", qdc_in2=f"{x2:g} {y2:g} 0"), up))
    Room(m, who, x1 + t, y1 + t, x2 - t, y2 - t, mid).furnish(room)


def shack(m, tx, ty):
    """Old Charcoal Joss's, with the porch you know from the title screen, and him on it.
    The mere is in front of it. A gangway goes from the landing to the shore, on the east side."""
    from porch import DECK, porch
    ox, oy, _ = m.pos(tx, ty)
    dice = m.rng.getstate()
    m.rng.seed(1984)                                 # (so that the rest of the country stays as it was)
    for y in range(int(ty) - 6, int(ty) + 7):
        for x in range(int(tx) - 7, int(tx) + 8):
            px, py, _ = m.pos(x, y)
            px, py = px - ox, py - oy
            land = -330 < px < 380 and py > 90 or 190 < px < 380 and py > -40
            wet = -400 < px < 440 and py < (90 if px < 190 else -40)
            if land and m.at(x, y) in (WATER, SOLID):
                m.g[y][x] = ALT
            elif wet:
                m.g[y][x] = WATER
    m.trail((tx + 4.6, ty + .4), (tx + 6, ty + 5), (tx + 7, ty + 9), (tx + 7, ty + 15), r=1.5, sway=.3, ch=ALT, only=(SOLID, WATER))
    a, b = int(tx) - 4, int(ty) - 3
    m.use(a, b, 10, 10)
    D, up = [], []
    for q in porch().detail:
        pts = [[float(v) for v in re.match(r"\( (\S+) (\S+) (\S+) \)", f).groups()] for f in q]
        x1, y1, z1, x2, y2, z2 = *(min(p[i] for p in pts) for i in range(3)), *(max(p[i] for p in pts) for i in range(3))
        if x1 > 240 and x2 < 262 and y1 > -140 and y2 < -120 and x2 - x1 < 12:
            continue                                  # a mooring post, where the gangway comes in
        if z1 >= 100 or (z2 > 120 and y2 < 20):      # the roofs, and what holds up the one over the porch
            up.append(q)
        elif y2 > 116 and z2 > DECK + .6 or y1 > 108 and y2 < 125 and z1 >= DECK:      # the house: below
            pass
        else:
            D.append(q)
    # The house, with its front low enough to see over, and its door gone
    x1, y1, x2, y2, mid, low, top = -246, 112, 70, 298, 4, DECK + 36, 166
    back = DECK + 72
    W = dict(scale=.7)
    D.append(box(x1 - 2, y1 + 4, 0, x2 + 2, y2 + 2, DECK - 6, "vil_castle"))
    D.append(box(x1, y1, DECK - 1, x2, y2, DECK + 1, "mar_plank"))
    for x, y, u, v in ((x1, y2 - 6, x2, y2), (x1, y1 + 12, x1 + 6, y2 - 6), (x2 - 6, y1 + 12, x2, y2 - 6)):
        D.append(box(x, y, DECK, u, v, back, "mar_board", **W))
        up.append(box(x + .5, y + .5, back, u - .5, v - .5, top, "mar_board", **W))
    for x, u in ((x1, mid - GAP), (mid + GAP, x2)):
        D.append(box(x, y1 + 6, DECK, u, y1 + 12, low, "mar_board", top="vil_beam", **W))
    for x, u, z, v in ((x1, -168, low, top), (-168, -112, DECK + 78, top), (-112, mid - GAP, low, top), (mid + GAP, x2, low, top), (mid - GAP, mid + GAP, DECK + 84, top)):
        up.append(box(x, y1 + 6, z, u, y1 + 12, v, "mar_board", **W))
    up += [box(-172, y1 - 1, DECK + 36, -108, y1 + 7, DECK + 41, "vil_beam", scale=.5), box(-168, y1 + 8, DECK + 41, -112, y1 + 9, DECK + 78, "vil_window", scale=1.25), box(-142, y1 + 5, DECK + 41, -138, y1 + 8, DECK + 78, "vil_beam", scale=.5)]
    for x in (x1, -170, -110, mid - GAP - 8, mid + GAP, x2 - 8):
        D.append(box(x, y1, DECK, x + 8, y1 + 7, low + 2, "vil_beam", scale=.5))
        up.append(box(x, y1, low + 2, x + 8, y1 + 7, top, "vil_beam", scale=.5))
    # Off the landing and up the shore
    y = -126
    while y < 26:
        D.append(box(204 + m.rng.uniform(-3, 2), y, 4, 260 + m.rng.uniform(-2, 3), y + 11.4, 8 + m.rng.uniform(-.4, .4), "mar_plank", scale=.5, ofs=(m.rng.randrange(64), m.rng.randrange(64))))
        y += 12
    for x in (208, 256):
        for y in (-70, -10):
            D.append(box(x - 4, y - 4, -88, x + 4, y + 4, 12, "vil_beam", scale=.5))
    m.detail += [shifted(q, ox, oy, 0) for q in D]
    m.brush_ents.append(("qdc_openroof", dict(qdc_in1=f"{ox + x1:g} {oy - 126:g} 0", qdc_in2=f"{ox + 126:g} {oy + y2:g} 0"), [shifted(q, ox, oy, 0) for q in up]))

    def ent(what, x, y, z, **k):
        m.ents.append((what, (ox + x, oy + y, z), k))
    ent("qdc_townsfolk", -44, 46, DECK + 25, qdc_kind=7, height=0)
    ent("qdc_scenery", 4, 34, DECK + 17, netname="title/lantern.iqm", height=1, angle=20)
    ent("qdc_scenery", 146, -40, -6, netname="title/skiff.iqm", height=1, angle=230)
    ent("qdc_scenery", -400, -70, -16, netname="title/cypress1.iqm", height=1, angle=40)
    ent("qdc_scenery", -350, -250, -16, netname="title/cypress2.iqm", height=.85, angle=200)
    ent("qdc_scenery", 400, -230, -16, netname="title/cypress2.iqm", height=.95, angle=120)
    ent("light", 4, 20, DECK + 40, light=230, _color="1 0.6 0.25", style=1)
    ent("light", -60, 0, DECK + 60, light=170, _color="1 0.62 0.3")
    ent("light", 62, -90, 60, light=170, _color="0.55 0.7 1")
    ent("light", 230, -150, 60, light=190, _color="0.55 0.7 1")
    ent("qdc_smoke", 20, 220, 268)
    m.board(tx + 4.2, ty + 4.6, "JOSS\nIf the chair's going, I'm in. Mind the third step.")
    Room(m, 199, ox + x1 + 6, oy + y1 + 12, ox + x2 - 6, oy + y2 - 6, ox + mid, DECK + 1).furnish(burner)
    m.rng.setstate(dice)


class Room:
    """x and y here are counted from the inside of the south-west corner; from the far side if negative.
    Heights are given for a floor at 10, and moved to where the floor is (z)."""

    def __init__(self, m, who, x1, y1, x2, y2, door, z=10):
        self.z = z - 10
        self.m, self.who, self.x1, self.y1, self.w, self.d = m, who, x1, y1, x2 - x1, y2 - y1
        self.door, self.r = door - x1, random.Random(700 + who)

    def at(self, x, y):
        return self.x1 + (x if x >= 0 else self.w + x), self.y1 + (y if y >= 0 else self.d + y)

    def box(self, x, y, z1, w, d, z2, tex, **k):
        px, py = self.at(x, y)
        self.m.detail.append(box(px, py, z1, px + w, py + d, z2, tex, **k))

    def ent(self, what, x, y, z=10, **k):
        self.m.ents.append((what, (*self.at(x, y), z), k))

    def light(self, x, y, z=66, k=200, colour="1 0.62 0.28", style=1):
        self.ent("light", x, y, z, light=k, _color=colour, style=style)

    def thing(self, what, x, y, size=1.0, angle=0, z=10):
        self.ent("qdc_scenery", x, y, z, netname=what, height=size, angle=angle)

    def pots(self, *at, **k):
        for x, y in at:
            self.ent("qdc_pot", x, y, 10, home=self.who, angle=self.r.randrange(360), height=round(self.r.uniform(.85, 1.2), 2), **k)

    def person(self, x, y, angle=270):
        self.ent("qdc_homefolk", x, y, 35, qdc_kind=self.who, angle=angle)

    # --- furniture ---
    def bed(self, x, y, cloth="vil_banner"):
        self.box(x, y, 10, 40, 82, 20, "vil_beam")
        self.box(x + 2, y + 2, 20, 36, 56, 25, cloth, scale=.5)
        self.box(x + 5, y + 62, 20, 30, 15, 25, "vil_wheat", scale=.3)

    def table(self, x, y, w=70, d=38, candles=True):
        self.box(x, y, 34, w, d, 39, "vil_beam")
        for i in (4, w - 10):
            self.box(x + i, y + d / 2 - 4, 10, 6, 8, 34, "vil_beam")
        self.box(x + 12, y + 8, 39, 8, 8, 46, "qdc_metal", scale=.3)
        if candles:
            self.thing("candles", x + w * .66, y + d / 2, .35, z=39)
            self.light(x + w * .66, y + d / 2 - 8, 74, 230)

    def stool(self, x, y):
        px, py = self.at(x, y)
        got = []
        stool(got, px, py)
        self.m.detail.extend(got)

    def shelf(self, x, w):
        """Along the back wall, with whatever they keep."""
        for z in (34, 58):
            self.box(x, -14, z, w, 14, z + 3, "vil_beam")
            for i in range(int(w // 15)):
                h = 7 + (i * 5 + z + self.who * 3) % 9
                self.box(x + 4 + i * 15, -11, z + 3, 8, 8, z + 3 + h, ("vil_glass", "qdc_urn", "crate_c", "bar_wall", "vil_moss")[(i * 3 + z + self.who) % 5], scale=.3)

    def rug(self, x, y, w, d, tex="kep_carpet"):
        self.box(x, y, 10, w, d, 11, tex, scale=.6)

    def hearth(self, y, cook=None):
        """In the east wall. cook: "spit" or "stew", over a low fire that you can see into."""
        if cook:
            self.box(-46, y, 10, 46, 8, 20, "vil_castle")
            self.box(-46, y + 68, 10, 46, 8, 20, "vil_castle")
            self.box(-46, y + 8, 10, 7, 60, 18, "vil_castle")
            self.box(-8, y - 2, 10, 8, 80, 74, "vil_castle")
            self.box(-39, y + 8, 10, 31, 60, 12, "qdc_black")
            self.ent("qdc_bigflame", -23, y + 38, 13)
            self.thing(cook, -23, y + 38, 1, 90, z=12)
            self.light(-74, y + 38, 60, 230, "1 0.5 0.2")
            return
        self.box(-34, y, 10, 34, 14, 66, "vil_castle")
        self.box(-34, y + 62, 10, 34, 14, 66, "vil_castle")
        self.box(-38, y - 3, 66, 38, 82, 76, "vil_beam")
        self.box(-5, y + 14, 10, 5, 48, 66, "qdc_black")
        self.box(-28, y + 22, 10, 16, 32, 17, "vil_beam")
        self.ent("qdc_bigflame", -19, y + 38, 20)
        self.light(-70, y + 38, 60, 230, "1 0.5 0.2")

    def crate(self, x, y, s=30):
        self.box(x, y, 10, s, s, 10 + s, "crate_a", scale=s / 64)

    def barrel(self, x, y):
        px, py = self.at(x, y)
        self.m.detail += [prism(octagon(px, py, 13), 10, 42, "crate_b", scale=.4), prism(octagon(px, py, 14), 16, 19, "qdc_metal"), prism(octagon(px, py, 14), 33, 36, "qdc_metal")]

    def folk(self, kind, x, y):
        self.ent("qdc_townsfolk", x, y, 35, qdc_kind=kind, height=0)

    def beside(self, w):
        """Where to put something that wide in the front of the room, so that it isn't in the doorway."""
        return self.door + 50 if self.door + 50 + w < self.w - 44 else max(8, self.door - 50 - w)

    def furnish(self, room=None):
        had = len(self.m.detail), len(self.m.ents)
        (room or ROOMS[self.who])(self)
        self.light(self.w / 2, self.d / 2, 70, 150, style=0)
        if self.z:
            self.m.detail[had[0]:] = [shifted(b, 0, 0, self.z) for b in self.m.detail[had[0]:]]
            self.m.ents[had[1]:] = [(c, (o[0], o[1], o[2] + self.z), k) for c, o, k in self.m.ents[had[1]:]]


# Everything stands clear of the doorway (R.door), wherever that has ended up.
def inn(R):
    for i, c in enumerate(("vil_banner", "vil_moss", "vil_roof2", "vil_banner")):
        R.bed(12 + i * 68, -94, c)
    R.hearth(90, "spit")
    R.table(44, 60)
    R.stool(104, 48), R.stool(96, 112)
    R.rug(R.door - 40, 20, 80, 60)
    R.person(-66, 60, 200)
    R.pots((16, 20), (16, 46), (-96, -20), (-124, -18), (-22, 22), (-50, 20))
    R.pots((-22, -22), netname="heart")


def widow(R):                      # her husband is at the lamp
    R.bed(12, -94), R.bed(54, -94, "vil_moss")
    R.hearth(70, "stew")
    R.table(110, 96)
    R.stool(126, 82), R.stool(166, 148)
    R.shelf(120, 90)
    R.person(-70, -50, 230)
    R.pots((14, 18), (14, 44), (40, 18), (-18, -18), (-18, 20), (-44, 18))


def mother(R):                     # not the blue one
    R.bed(12, -94, "vil_roof2")
    x = R.beside(60)
    R.table(x, 60, 60, 34)
    R.stool(x + 16, 48), R.stool(x + 44, 106)
    R.hearth(80, "stew")
    R.shelf(70, 120)
    R.person(-80, -46, 235)
    R.pots((14, 18), (14, 44), (14, 70), (-18, -18))
    R.pots((-20, 30), netname="heart", colormod=".55 .75 2.2")


def hermit(R):                     # two fires and an old man between them
    for x in (R.w / 2 - 74, R.w / 2 + 74):
        px, py = R.at(x, 132)
        R.m.detail.extend([prism(octagon(px, py, 11), 10, 26, "vil_block"), prism(octagon(px, py, 15), 26, 32, "qdc_metal")])
        R.ent("qdc_bigflame", x, 132, 36)
        R.light(x, 118, 70, 220, "1 0.5 0.2")
    R.person(R.w / 2, 134, 270)
    R.pots((16, 18), (16, -18), (-18, -18), (-18, 18))


def miser(R):                      # there is nothing in those
    R.bed(12, -94, "bar_wall")
    R.table(-120, 100, 60, 36)
    R.stool(-100, 88)
    R.crate(-36, 12), R.crate(-34, 44, 24), R.crate(-70, 10, 26)
    R.shelf(90, 60)
    R.person(-60, -42, 220)
    R.pots((66, -20), (92, -34), (14, 18), (14, 44), (40, 18), amount=5)


def potter(R):
    for y in (72, 128):            # racks of them, with room to walk between
        R.rug(20, y - 13, 128, 26, "crate_a")
        R.pots(*[(34 + i * 33, y) for i in range(4)])
    R.pots(*[(18 + i * 30, -18) for i in range(6)])
    R.pots((14, 18), (-18, 18), (-18, 46))
    R.pots((-18, -18), netname="heart")
    px, py = R.at(-84, 104)         # his wheel
    R.m.detail.extend([prism(octagon(px, py, 20), 26, 31, "vil_beam"), prism(octagon(px, py, 8), 10, 26, "vil_block"), prism(octagon(px, py, 8), 31, 42, "qdc_urn", scale=.4)])
    R.stool(-84, 76)
    R.light(-84, 90, 74, 230)
    R.light(84, 100, 74, 190)
    R.person(-70, -52, 230)


def soldier(R):
    R.bed(12, -94, "vil_moss")
    R.hearth(74, "spit")
    x = R.beside(74)
    R.table(x, 72, 74, 40)
    R.stool(x + 18, 58), R.stool(x + 56, 126)
    R.thing("rack", 84, -16, .8, 270)
    R.rug(R.door - 32, 16, 64, 44, "vil_banner")
    R.person(-74, -46, 225)
    R.pots((14, 18), (14, 44), (-18, -18), (-18, 18))


def nobody(R):                     # they said they'd be back by harvest
    R.bed(12, -94, "bar_wall")
    x = R.beside(70)
    R.table(x, 64, 70, 38, candles=False)
    R.stool(x + 16, 50), R.stool(x + 50, 116)
    R.shelf(80, 90)
    R.box(x + 30, 74, 39, 16, 12, 40, "bar_wall", scale=.3)
    R.ent("qdc_sign", x + 38, 80, 28, message="A NOTE ON THE TABLE\nBack by harvest. Bread is in the crock.")
    R.light(x + 38, 80, 74, 170, "0.6 0.75 1", 0)
    R.crate(-34, 14)
    R.pots((14, 18), (14, 44), (-18, -18), (-44, -18), (-18, 66))
    R.pots((66, -20), netname="heart")


def baker(R):
    R.hearth(72)
    R.box(84, 100, 10, 110, 34, 44, "vil_block", top="vil_beam")
    for i in range(5):
        R.box(90 + i * 20, 108 + i % 2 * 8, 44, 13, 10, 51, "vil_thatch", scale=.3)
    R.light(140, 86, 78, 230)
    R.shelf(20, 150)
    for i in range(3):
        R.box(10 + i * 26, 10, 10, 22, 26, 34 - i * 5, "bar_wall", scale=.4)      # flour
    R.person(130, 156, 270)
    R.pots((14, 60), (14, 86), (-18, -18), (-46, -18), (-18, 18))


# --- the other towns ---
FARMER, MAID, MONK = 1, 2, 3
HEARTS = (1, 3, 5, 6)              # which houses of a town have a quarter of a heart in them


def common(R):
    """One of four sorts of room, in whatever space there is."""
    n, sort = R.who % 100, R.who % 4
    wide, deep = R.w > 230, R.d > 180
    side = R.door - 50, R.door + 50                    # clear of the way in
    corner = [(16, 18), (-18, 18)] + ([(16, 46), (-18, 46)] if deep else [])
    if sort == 0:                                      # a family
        R.bed(10, -92, ("vil_moss", "bar_wall", "vil_roof2")[n % 3])
        if wide:
            R.bed(56, -92)
        if deep:
            R.hearth(70, "spit" if n % 8 else "stew")
        if wide and deep:
            x = R.beside(62)
            R.table(x, 74, 62, 36)
            R.stool(x + 16, 60)
        R.shelf(110 if wide else 62, 76)
        R.pots(*corner, (-18, -18))
        R.folk(MAID if n % 8 else FARMER, -72 if R.m.name == "qdc_rime" else -62 if wide else -34, -44)
    elif sort == 1:                                    # somebody who makes things
        R.box(8, 66, 10, 30, min(90, R.d - 84), 44, "vil_beam")
        R.box(12, 80, 44, 16, 22, 50, "bar_wall", scale=.3)
        R.thing("candles", 22, 118 if deep else 104, .35, z=44)
        R.light(50, 96, 72, 220)
        R.shelf(56, 76 if not wide else 136)
        R.crate(-36, -38), R.crate(-66, -34, 26)
        R.pots((16, 18), (-18, 18), (-18, 46), (54, -18))
        R.folk(FARMER, R.w / 2 + 6, -40)
    elif sort == 2:                                    # a store
        for i in range(3 if wide else 2):
            R.barrel(20 + i * 32, -20)
        R.crate(-38, -40, 32), R.crate(-38, -74, 28), R.crate(-70, -36, 26)
        R.light(R.w / 2, -50, 72, 210)
        R.pots(*corner, *[(20 + i * 30, -52) for i in range(3 if wide else 2)])
    else:                                              # and one with nobody in it
        R.bed(10, -92, "bar_wall")
        R.box(-60, -40, 10, 44, 26, 26, "crate_a", scale=.5)
        R.thing("candles", -38, -27, .5, z=26)
        R.light(-44, -50, 60, 220, "1 0.5 0.25")
        R.rug(R.door - 30, 30, 60, 44, "vil_banner")
        R.pots(*corner, (68, -18))
    if n in HEARTS[:2 if R.m.name == "qdc_marrow" else 4]:          # (there the other two are in the counting house, and at Joss's)
        R.pots((R.w / 2 + 14, -18) if sort == 2 else (-20, 76 if not deep else -52), netname="heart")


def counting(R):                   # the book is in here
    R.rug(R.door - 34, 14, 68, 130)
    R.box(R.door - 50, 150, 10, 100, 34, 46, "vil_beam")
    R.box(R.door - 18, 156, 46, 36, 22, 50, "bar_wall", scale=.3)
    for s in (-1, 1):
        R.thing("candles", R.door + s * 38, 166, .5, z=46)
        R.light(R.door + s * 60, 140, 76, 220)
        R.thing("candles", R.door + s * 130, 30, .9)
        R.light(R.door + s * 130, 44, 60, 200)
    R.ent("qdc_sign", R.door, 128, 35, message="THE BOOK\\nFour hundred and six names, in a very neat hand.\\nOne is ruled out for every autumn. The last line is still wet.")
    R.shelf(12, 100), R.shelf(int(R.w) - 112, 100)
    R.box(8, 60, 10, 26, 90, 40, "crate_a", scale=.5)
    R.box(-34, 60, 10, 26, 90, 40, "crate_a", scale=.5)
    R.pots((16, 18), (-18, 18), (16, 44), (-18, 44))
    R.pots((-20, 172), netname="heart")


def feast(R):                      # Skarhold's hall. Everybody sleeps in it
    mid = R.w / 2
    for i in range(5):             # the fire, down the middle, with stones round it
        x = mid - 120 + i * 60
        R.box(x - 26, 150, 10, 52, 40, 15, "vil_castle")
        if i % 2 == 0:
            R.ent("qdc_bigflame", x, 170, 18)
            R.thing("stew" if i == 2 else "spit", x, 170, 1.15, 90, z=14)
            R.light(x, 130, 70, 300, "1 0.55 0.22")
    for s in (-1, 1):
        x = mid + s * 270
        R.box(x - 90, 150, 34, 180, 40, 39, "vil_beam")
        for q in (-80, 0, 74):
            R.box(x + q, 164, 10, 7, 12, 34, "vil_beam")
        for y in (124, 206):
            R.box(x - 84, y, 22, 168, 12, 26, "vil_beam")
            for q in (-76, 70):
                R.box(x + q, y + 1, 10, 6, 10, 22, "vil_beam")
        for q in (-60, -10, 44):
            R.box(x + q, 158 + q % 7, 39, 8, 8, 47, "qdc_metal", scale=.3)
        R.thing("candles", x + 20, 172, .45, z=39)
        R.light(x + 20, 146, 78, 240)
        for i in range(4):
            R.bed(mid + s * 130 + (i * 56 if s > 0 else -i * 56 - 40), -94, ("bar_wall", "vil_moss", "vil_roof2", "vil_banner")[i])
    R.thing("throne", mid, -34, .9, 270)
    R.rug(mid - 50, -110, 100, 60, "rim_red")
    R.light(mid, -80, 80, 240)
    R.folk(MAID, mid - 230, 90), R.folk(FARMER, mid + 200, 90), R.folk(FARMER, mid + 330, 100)
    R.pots((20, 20), (20, 48), (48, 20), (-20, 20), (-20, 48), (-48, 20), (20, 200), (-20, 200), (mid - 100, 22), (mid + 100, 22))
    R.pots((mid + 70, -20), netname="heart")


def burner(R):                     # Old Charcoal Joss's own
    R.bed(8, -90, "vil_roof2")
    R.hearth(60)
    R.table(84, 80, 66, 36)
    R.stool(100, 66)
    R.shelf(70, 106)
    for i in range(4):             # charcoal, in sacks
        R.box(8 + (i % 2) * 28, 10 + (i // 2) * 24, 10, 24, 20, 30 - i * 3, "qdc_black", scale=.4)
    R.pots((-18, -18), (-46, -18), (-50, 20))
    R.pots((-20, 22), netname="heart")


#        0    1       2       3       4      5       6        7       8
ROOMS = (inn, miser, hermit, mother, baker, potter, soldier, nobody, widow)
