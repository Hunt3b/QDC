"""The outer country, further east than it used to go.

Each map outside Hallowmere has more of itself on its east side: ground to walk
on, tracks to it, and places on the way with a reason to go there. carve(m) is
called before the thicket is thinned, furnish(m) before the packs that lie in
wait (see the maps themselves: wood.py, far.py, fell.py, rime.py, ash.py).
"""
import math

from qmap import ALT, FLOOR, HAZARD, HOUSE, METAL, SOLID, TILE, WATER, box, prism

HUSK, CRAB, TREANT, FLOATER, MARINE, LAMB, HANGER, WOSE, HAND, LURE, PLUMB = 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23
HOOD, WHELP, YETI, BLOODMANE, RIMED, MACER, BULWARK, CENSER, WYRMLING, DELVER, POWDER = 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35
PANS, MINE = 23, 22

# more: tiles added in the east. trails: (points...) from somewhere old to somewhere new. Clearings: x, y, how wide.
# places: what, x, y. packs: x, y, how far apart, then who.
WIDER = dict(
    qdc_woods=dict(
        more=30, road="y", rock="wod_rock",
        trails=(((94, 72), (104, 74), (114, 70)), ((90, 119), (102, 121), (114, 116)), ((114, 70), (120, 84), (116, 100), (114, 116)), ((114, 70), (118, 56), (110, 46)), ((84, 89), (98, 93), (116, 100))),
        clear=((114, 70, 7), (114, 116, 7.4), (110, 46, 5.4), (118, 98, 6), (104, 93, 4), (104, 121, 4)),
        places=(("chapel", 114, 71), ("orchard", 114, 117), ("den", 110, 47), ("ring", 119, 98), ("cart", 104, 93.4), ("camp", 104, 122)),
        packs=((112, 66, 5, (LAMB, 4, 1), (HANGER, 1, 0)), (117, 112, 5, (HUSK, 5, 1), (LAMB, 2, 1)), (111, 44, 4, (WOSE, 1, 0), (LAMB, 3, 1)), (116, 100, 5, (HANGER, 3, 0), (HUSK, 3, 1)), (103, 95, 4, (LAMB, 4, 1)))),
    qdc_far=dict(
        more=26, road="y", rock="far_rock",
        trails=(((88, 28), (104, 26), (116, 32)), ((88, 82), (102, 86), (116, 82)), ((116, 32), (120, 46), (112, 58), (116, 70), (116, 82))),
        clear=((116, 32, 6.6), (116, 82, 7), (112, 57, 6), (103, 26, 4), (103, 86, 4)),
        places=(("ring", 116, 33), ("ribs", 116, 83), ("den", 112, 58), ("cart", 103, 27), ("camp", 103, 87)),
        packs=((114, 29, 5, (HAND, 3, 0), (HUSK, 3, 1)), (113, 80, 5, (LURE, 2, 0), (CRAB, 3, 1)), (110, 55, 4, (HAND, 4, 0)), (104, 84, 4, (CRAB, 4, 1), (LURE, 1, 0)))),
    qdc_fell=dict(
        more=28, road="y", rock="fel_rock",
        trails=(((94, 32), (106, 34), (118, 28)), ((91, 84), (104, 82), (118, 86)), ((118, 28), (122, 42), (114, 56), (120, 72), (118, 86)), ((82, 100), (98, 106), (112, 104), (118, 86))),
        clear=((118, 28, 7), (118, 86, 7), (114, 56, 7), (98, 106, 4.6), (106, 34, 4)),
        places=(("farm", 118, 29), ("tower", 118, 88), ("ring", 114, 57), ("cart", 98, 107), ("gallows", 106, 35), ("camp", 121, 73)),
        packs=((115, 26, 5, (HOOD, 3, 1), (HOOD, 1, 0)), (115, 83, 5, (HOOD, 4, 1), (MARINE, 2, 0)), (112, 53, 5, (HUSK, 5, 1), (HANGER, 1, 0)), (98, 104, 4, (HOOD, 3, 0)), (120, 71, 3, (MARINE, 3, 0)))),
    qdc_rime=dict(
        more=30, road="y", rock="rim_rock",
        trails=(((80, 82), (94, 86), (106, 82)), ((78, 136), (92, 138), (108, 134)), ((106, 82), (114, 98), (106, 112), (112, 124), (108, 134)), ((83, 97), (96, 104), (106, 112)), ((68, 52), (84, 48), (102, 52), (108, 66), (106, 82))),
        clear=((106, 82, 7.4), (108, 135, 6.6), (106, 111, 5.6), (102, 52, 6.4), (94, 86, 4)),
        places=(("mine", 106, 86), ("den", 108, 137), ("ring", 106, 111), ("lodge", 102, 53), ("camp", 94, 87), ("cairn", 113, 99)),
        packs=((104, 78, 5, (DELVER, 5, 1), (DELVER, 1, 0)), (106, 132, 5, (WHELP, 4, 1), (YETI, 1, 0)), (104, 109, 5, (RIMED, 5, 1)), (100, 50, 5, (WHELP, 6, 1)), (113, 97, 4, (DELVER, 3, 1), (POWDER, 1, 0)))),
    qdc_ash=dict(
        more=28, road="y", rock="rim_rock",
        trails=(((84, 18), (98, 16), (112, 22)), ((88, 50), (102, 52), (114, 48), (124, 48)), ((84, 66), (100, 72), (114, 74)), ((112, 22), (118, 34), (114, 48)), ((114, 48), (118, 62), (114, 74)), ((82, 83), (98, 88), (112, 92), (114, 74))),
        clear=((112, 22, 7), (114, 48, 6), (114, 74, 7.4), (110, 93, 5.6), (99, 16, 4), (100, 72, 4)),
        places=(("farm", 112, 23), ("shore", 121, 48), ("tower", 114, 76), ("den", 110, 94), ("gallows", 99, 17), ("camp", 100, 73)),
        packs=((109, 20, 5, (HUSK, 5, 1), (WYRMLING, 2, 1)), (113, 45, 5, (MACER, 4, 1), (CENSER, 1, 0)), (111, 72, 5, (MACER, 3, 1), (BULWARK, 2, 0)), (109, 91, 4, (WYRMLING, 4, 1), (WYRMLING, 1, 0)), (99, 74, 4, (HUSK, 5, 1)))))


def more(name):
    return WIDER[name]["more"]


def carve(m):
    s = WIDER[m.name]
    for p in s["trails"]:
        m.trail(*p, r=1.9, sway=1.8)
    for x, y, k in s["clear"]:
        m.cut_disc(FLOOR, x, y, k, .7)
    for p in s["trails"]:
        m.trail(*p, r=.8, sway=1.8, ch=s["road"], only=(FLOOR,))


def ring(px, py, r, n, turn=0.0):
    return [(round(px + r * math.cos(a * math.tau / n + turn)), round(py + r * math.sin(a * math.tau / n + turn))) for a in range(n)]


def furnish(m):
    s = WIDER[m.name]
    r, D, W, rock = m.rng, m.detail, m.world, s["rock"]

    def bits(x, y, k, *what):
        """Lying about: k tiles out, wherever there is room."""
        for w in what:
            for _ in range(12):
                a = r.uniform(0, math.tau)
                i, j = x + k * math.cos(a), y + k * math.sin(a)
                if m.free(int(round(i)), int(round(j))) and not m.solid(int(round(i)), int(round(j))):
                    m.scenery(w, i, j, round(r.uniform(.9, 1.2), 2), None, 12)
                    break

    for what, x, y in s["places"]:
        px, py, _ = m.pos(x, y)
        if what == "chapel":                                      # four walls of one, and what they kept in it
            for dx, dy, w, d, h in ((-3, -2, 1, 6, 96), (3, -2, 1, 6, 78), (-3, 3, 7, 1, 118), (-3, -2, 2, 1, 52), (2, -2, 2, 1, 40)):
                m.rect(HOUSE, int(x + dx), int(y + dy), w, d)
                a, b, _ = m.pos(int(x + dx) - .5, int(y + dy) - .5)
                W.append(box(a + 12, b + 12, 0, a + w * TILE - 12, b + d * TILE - 12, h, rock))
                D.append(box(a + 6, b + 6, 0, a + w * TILE - 6, b + d * TILE - 6, 12, rock))
            m.scenery("altar", x, y + 1.6, 1, 270, 24)
            m.scenery("candles", x - 1.4, y + 1.6, 1, 270)
            m.light_at(x, y + 1, 60, 300, "1 0.7 0.35", 1)
            m.treasure(x + 1.4, y + .6, 3, 110)
            m.checkpoint(int(x), int(y) - 4)
        elif what == "orchard":                                   # rows of something, and not one of them grew
            for i in range(-2, 3):
                for j in range(-2, 3):
                    if (i, j) not in ((0, 0), (0, -2)) and r.random() < .8:
                        m.tall("burnttree" if m.name == "qdc_ash" else r.choice(("tree1", "tree2")), x + i * 2.4, y + j * 2.2, r.uniform(.7, .9), 9)
            m.scenery("wicker", x, y, 1.3, 270, 18)
            m.treasure(x, y + 5, 2, 90)
        elif what == "den":
            bits(x, y, 2.8, "bones", "skulls", "ribs", "bones", "pile")
            m.scenery("ribs", x - 1.6, y + 1.4, 1.6, 230, 18)
            m.treasure(x + .6, y + 2.4, 3, 130)
            m.light_at(x, y, 40, 220, "1 0.35 0.2", 1)
        elif what == "ring":
            m.stones(x, y, 3.6, 9, rock, 96)
            m.scenery("runestone" if m.name in ("qdc_rime", "qdc_fell") else "obelisk", x, y, 1.1, 270, 18)
            m.light_at(x, y - 1, 60, 300, "0.6 0.8 1", 1)
            m.treasure(x, y + 1.7, 2, 80)
        elif what == "cart":
            m.scenery("wheel", x - 1.2, y, .9, 300, 14)
            m.crate((int(x) + 1, int(y)), (int(x) + 2, int(y)))
            m.barrel((int(x) - 1, int(y) + 1))
            m.scenery("fallen", x + .4, y - 1.4, 1, 40)
            m.ent("qdc_note", x + 1.4, y - 1.6, 2, count=8, angle=30)
        elif what == "camp":
            m.tent(x - 1.6, y + 1.2)
            m.tent(x + 1.8, y + 1.2, torn=True)
            m.scenery("campfire", x, y - .4, 1, None, 14)
            m.light_at(x, y - .8, 50, 320, "1 0.58 0.24", 1)
            m.checkpoint(int(x) + 1, int(y) - 2)
        elif what == "farm":
            m.ruin(int(x) - 2, int(y) + 1, 5, 4)
            m.scenery("wheel", x + 3.4, y - 1, 1, 280, 14)
            m.barrel((int(x) - 3, int(y) - 1), (int(x) - 3, int(y)))
            m.treasure(x - .4, y - 2.6, 2, 90)
        elif what == "tower":                                     # somebody watched something from up there
            for yy in range(-1, 2):
                for xx in range(-1, 2):
                    m.g[int(y) + yy][int(x) + xx] = HOUSE
            W.append(prism(ring(px, py, 92, 10, .2), 0, 150, rock))
            D += [prism(ring(px, py, 100, 10, .2), 0, 14, rock), prism(ring(px, py, 100, 10, .2), 118, 130, rock), box(px - 22, py - 96, 0, px + 22, py - 80, 78, "qdc_black")]
            for a in range(0, 10, 2):
                q = a * math.tau / 10
                D.append(box(px + 80 * math.cos(q) - 12, py + 80 * math.sin(q) - 12, 150, px + 80 * math.cos(q) + 12, py + 80 * math.sin(q) + 12, 150 + r.choice((14, 30, 44)), rock))
            m.light_at(x, y - 2.2, 70, 300, "1 0.6 0.25", 1)
            m.treasure(x + 2.6, y - 1.6, 3, 120)
        elif what == "gallows":
            m.gibbet(x - 1.4, y); m.gibbet(x + 1.5, y + .6, "hung")
            m.lantern(x + .2, y - 1.6, 230)
        elif what == "ribs":
            for i in range(5):
                m.scenery("ribs", x - 4 + i * 2, y + math.sin(i) * .6, 2.6 - abs(i - 2) * .3, 0)
            m.treasure(x, y - 2.4, 3, 130)
            m.light_at(x, y, 60, 280, "0.35 1 0.8", 1)
        elif what == "lodge":
            m.hall(int(x) - 2, int(y) + 1, 6, 4, 72)
            m.scenery("firebowl", x - 1.6, y - 1, 1, None, 12)
            m.light_at(x - 1.6, y - 1.4, 70, 280, "1 0.6 0.26", 1)
            m.scenery("skin", x + 2.8, y - 1, 1.1, 280, 12)
            m.treasure(x + .6, y - 2.4, 2, 80)
        elif what == "cairn":
            m.boulder(x, y, 46)
            bits(x, y, 1.8, "bones", "skulls")
            m.treasure(x, y - 1.8, 2, 90)
        elif what == "mine":                                      # a door in the side of the mountain, and rails coming out of it
            m.mouth(int(x), int(y), MINE, "the Long Want", rock, "vil_beam", "1 0.68 0.3")
            m.scenery("orecart", x - 2.8, y - 2.4, 1, 60, 22)
            m.scenery("pitprop", x + 3, y - 1.4, 1, 270, 14)
            m.scenery("orecart", x + 3.4, y - 5, 1, 200, 22)
            a, b, _ = m.pos(x, y)
            for s_ in (-1, 1):
                D.append(box(a + s_ * 17 - 2, b - 5 * TILE, 0, a + s_ * 17 + 2, b + 24, 3, "qdc_metal", scale=.5))
            for i in range(10):
                D.append(box(a - 28, b - 5 * TILE + i * 36, 0, a + 28, b - 5 * TILE + 12 + i * 36, 1.5, "vil_beam", scale=.5))
            m.lantern(x - 1.9, y - 1.2, 260)
            m.board(x + 2, y - 3.4, "THE LONG WANT\nAll debts payable below.")
            m.checkpoint(int(x) - 2, int(y) - 5)
        elif what == "shore":                                     # where the land stops, as it used to for a better reason
            m.way(125, y, PANS, "down, on to the Pans", 58)
            m.arrive(120, int(y), PANS, 180)
            for q in (-1, 1):
                a, b, _ = m.pos(123.4, y + q * 2.1)
                D += [box(a - 8, b - 8, 0, a + 8, b + 8, 84, "vil_beam"), box(a - 11, b - 11, 80, a + 11, b + 11, 88, "vil_beam")]
            m.scenery("anchor", 119.6, y + 3, 1.3, 30, 20)
            m.board(119, y - 2.4, "HARBOUR DUES\nto be paid before landing.")
            m.lantern(121.6, y + 2, 240)
            m.checkpoint(118, int(y) + 1)
    for p in s["packs"]:
        m.pack(*p)
