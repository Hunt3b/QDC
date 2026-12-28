"""The title screen's map (qdc_title.map): Old Charcoal Joss's porch, over the
black water behind Marrowby. Nobody walks here. The camera stands out over the
water and looks north; src/csqc/title.qc does the rest.
"""
from qmap import Level, box, prism, roof

NIGHT = dict(minlight=5, world=dict(_sunlight=70, _sun_mangle="-128 -34 0", _sunlight_color="0.55 0.72 1", _sunlight2=26, _sunlight2_color="0.35 0.48 0.8"))
TITLE = 90                       # PLACE_TITLE in src/shared/qdc_shared.qh
DECK = 48


def wedge(x1, x2, y1, z1, y2, z2, thick, tex):
    """A board lying on a slope: from (y1, z1), low, up to (y2, z2)."""
    f = lambda a, b, c: "( %g %g %g ) ( %g %g %g ) ( %g %g %g ) %s 0 0 0 1 1" % (*a, *b, *c, tex)
    return [f((x1, y1, z1), (x1, y1 + 1, z1), (x1, y1, z1 + 1)), f((x2, y1, z1), (x2, y1, z1 + 1), (x2, y1 + 1, z1)),
            f((x1, y1, z1), (x1, y1, z1 + 1), (x1 + 1, y1, z1)), f((x1, y2, z1), (x1 + 1, y2, z1), (x1, y2, z1 + 1)),
            f((x1, y1, z1), (x1 + 1, y1, z1), (x1, y2, z2)), f((x1, y1, z1 + thick), (x1, y2, z2 + thick), (x1 + 1, y1, z1 + thick))]


def porch():
    m = Level("qdc_title", TITLE, "QDC", 48, 48, NIGHT, 36)
    r, D, W = m.rng, m.detail, m.world
    # a box of night with water in the bottom of it
    a, b, c, d, lo, hi = -1500, -900, 1500, 1500, -90, 900
    W += [box(a - 16, b - 16, lo - 16, c + 16, d + 16, lo, "wod_mud"), box(a - 16, b - 16, hi, c + 16, d + 16, hi + 16, "skyqdc"),
          box(a - 16, b, lo, a, d, hi, "skyqdc"), box(c, b, lo, c + 16, d, hi, "skyqdc"), box(a, b - 16, lo, c, b, hi, "skyqdc"), box(a, d, lo, c, d + 16, hi, "skyqdc"),
          box(a, b, lo, c, d, 0, "*tit_water")]
    # --- the deck: every board its own length and none of them quite level
    x = -236
    while x < 118:
        w = r.choice((11, 13, 14, 16))
        k = r.uniform(-.7, .5)
        D.append(box(x, r.uniform(-7, -1), DECK - 4 + k, min(118, x + w) - .6, 112, DECK + k, "mar_plank", scale=.5, ofs=(r.randrange(64), r.randrange(64))))
        x += w
    D += [box(-234, 2, DECK - 14, 116, 9, DECK - 4, "vil_beam", scale=.6), box(-234, 98, DECK - 14, 116, 106, DECK - 4, "vil_beam", scale=.6)]
    for x in (-226, -146, -66, 14, 106):                                 # what holds it up
        for y in (5, 102):
            D.append(box(x - 5, y - 5, -88, x + 5, y + 5, DECK - 14, "vil_beam", scale=.5))
    for x1, x2 in ((-221, -151), (-141, -71)):
        for s in (0, 1):
            y = 5 + s * 3
            q = [(x1, y - 1.5), (x2, y - 1.5), (x2, y + 1.5), (x1, y + 1.5)]
            za, zb = (6, 32) if s else (32, 6)
            D.append(slat(x1, za, x2, zb, y - 1.4, y + 1.4, 5, "mar_plank"))
    # --- the house behind it
    wall = 112
    D += [box(-250, wall, DECK - 6, 74, wall + 190, DECK, "vil_beam"), box(-246, wall + 6, DECK, -168, wall + 12, 166, "mar_board", scale=.7), box(-168, wall + 6, DECK, -112, wall + 12, DECK + 34, "mar_board", scale=.7),
          box(-168, wall + 6, DECK + 78, -112, wall + 12, 166, "mar_board", scale=.7), box(-112, wall + 6, DECK, -22, wall + 12, 166, "mar_board", scale=.7), box(-22, wall + 6, DECK + 84, 26, wall + 12, 166, "mar_board", scale=.7),
          box(26, wall + 6, DECK, 70, wall + 12, 166, "mar_board", scale=.7), box(-246, wall + 12, DECK, -240, wall + 186, 166, "mar_board", scale=.7), box(64, wall + 12, DECK, 70, wall + 186, 166, "mar_board", scale=.7),
          box(-240, wall + 180, DECK, 64, wall + 186, 166, "mar_board", scale=.7), box(-240, wall + 12, DECK, 64, wall + 180, DECK + 1, "mar_plank")]
    for x in (-246, -170, -110, -26, 26, 64):                            # corner posts, door and window frames
        D.append(box(x - 2, wall, DECK, x + 6, wall + 7, 166, "vil_beam", scale=.5))
    D += [box(-172, wall - 1, DECK + 30, -106, wall + 7, DECK + 36, "vil_beam", scale=.5), box(-168, wall + 2, DECK + 76, -110, wall + 7, DECK + 81, "vil_beam", scale=.5),
          box(-168, wall + 8, DECK + 36, -112, wall + 9, DECK + 76, "vil_window", scale=1.25), box(-142, wall + 5, DECK + 36, -138, wall + 8, DECK + 76, "vil_beam", scale=.5), box(-168, wall + 5, DECK + 55, -112, wall + 8, DECK + 58, "vil_beam", scale=.5),
          box(-20, wall + 7, DECK, 26, wall + 10, DECK + 84, "mar_plank", scale=.6),
          box(-18, wall + 5, DECK + 14, 24, wall + 7, DECK + 20, "vil_beam", scale=.5), box(-18, wall + 5, DECK + 62, 24, wall + 7, DECK + 68, "vil_beam", scale=.5), box(16, wall + 4, DECK + 38, 19, wall + 7, DECK + 45, "qdc_metal", scale=.3)]
    # the big roof, and the lean-to over the porch
    D.append(roof(-268, wall - 8, 92, wall + 204, 166, 96, "mar_shingle", "mar_board"))
    x = -250
    while x < 126:
        w = r.choice((22, 26, 30))
        D.append(wedge(x, min(126, x + w) - .5, -18 - r.uniform(0, 5), 139 + r.uniform(-.8, .8), wall + 4, 168, 3.4, "mar_shingle"))
        x += w
    for x in (-240, -170, -100, -30, 40, 110):
        D.append(wedge(x - 2.5, x + 2.5, -15, 133.6, wall + 4, 162.6, 5, "vil_beam"))
    D.append(box(-240, -1, 128, 118, 7, 136, "vil_beam", scale=.6))
    for x in (-230, -112, 108):
        D += [box(x - 4, -1, DECK, x + 4, 7, 128, "vil_beam", scale=.5), box(x - 6, -3, DECK, x + 6, 9, DECK + 5, "vil_beam", scale=.5)]
        for s in (-1, 1):
            if -236 < x + s * 16 < 118:
                D.append(slat(x + s * 4, 108, x + s * 22, 128, 1, 5, 5, "vil_beam"))
    # a rail along the half of it that has one
    D += [box(-226, 0, DECK + 26, -116, 5, DECK + 30, "vil_beam", scale=.5), box(-226, 1, DECK + 7, -116, 4, DECK + 10, "vil_beam", scale=.5)]
    for i in range(9):
        if i != 5:
            D.append(box(-216 + i * 12, 1.5, DECK + 10, -213 + i * 12, 3.5, DECK + 26, "mar_plank", scale=.5))
    # --- steps down to the boat
    for k, z in enumerate((DECK - 14, DECK - 28, DECK - 41)):
        y = -7 - k * 17
        D.append(box(32, y - 18, z - 4, 92, y + 2, z, "mar_plank", scale=.5, ofs=(k * 20, 9)))
    for x in (30, 91):
        for k in range(3):
            D.append(box(x, -24 - k * 17, DECK - 23 - k * 13.5, x + 3, -5 - k * 17, DECK - 13 - k * 13.5, "vil_beam", scale=.5))
    for x in (28, 94):
        D.append(box(x - 3, -62, -88, x + 3, -56, 24 if x < 50 else 40, "vil_beam", scale=.5))
    # an upturned tub between the two of them, with the lantern on it
    D.append(prism([(4 + 9.5 * q[0], 34 + 9.5 * q[1]) for q in ((1, 0), (.707, .707), (0, 1), (-.707, .707), (-1, 0), (-.707, -.707), (0, -1), (.707, -.707))], DECK, DECK + 17, "mar_plank", top="mar_plank", scale=.4))
    for z in (DECK + 3, DECK + 12):
        D.append(prism([(4 + 10 * q[0], 34 + 10 * q[1]) for q in ((1, 0), (.707, .707), (0, 1), (-.707, .707), (-1, 0), (-.707, -.707), (0, -1), (.707, -.707))], z, z + 2, "qdc_metal", scale=.5))
    # firewood by the door, and a barrel under the window
    for row, n in enumerate((6, 5, 3)):
        for i in range(n):
            x, z = 74 + i * 6.6 + row * 3.3, DECK + row * 5.6
            D.append(prism([(x, 74), (x + 6, 74), (x + 6, 104 - r.uniform(0, 5)), (x, 104)], z, z + 5.4, "vil_beam", scale=.4))
    D.append(prism([(-196 + 12 * q[0], 88 + 12 * q[1]) for q in ((1, 0), (.707, .707), (0, 1), (-.707, .707), (-1, 0), (-.707, -.707), (0, -1), (.707, -.707))], DECK, DECK + 32, "mar_plank", scale=.4))
    # --- the landing at the foot of the steps, where your heroes stand (src/csqc/select.qc)
    L = 8
    y = -64
    while y > -128:                                                      # out from the steps
        w = r.choice((11, 12, 14))
        k = r.uniform(-.5, .3)
        D.append(box(34 + r.uniform(-3, 2), max(-128, y - w) + .6, L - 4 + k, 92 + r.uniform(-2, 3), y, L + k, "mar_plank", scale=.5, ofs=(r.randrange(64), r.randrange(64))))
        y -= w
    x = -150
    while x < 262:                                                       # and along the water
        w = r.choice((11, 13, 14, 16))
        k = r.uniform(-.6, .4)
        D.append(box(x, -196 + r.uniform(-4, 3), L - 4 + k, min(262, x + w) - .6, -128 + r.uniform(-1, 3), L + k, "mar_plank", scale=.5, ofs=(r.randrange(64), r.randrange(64))))
        x += w
    D += [box(-148, -190, L - 12, 260, -184, L - 4, "vil_beam", scale=.6), box(-148, -140, L - 12, 260, -134, L - 4, "vil_beam", scale=.6)]
    for x, tall in ((-146, 60), (-40, 14), (66, 13), (166, 15), (252, 60)):
        D.append(box(x - 4, -200, -88, x + 4, -192, 15 if tall > 50 else tall, "vil_beam", scale=.5))
        D.append(box(x - 4, -132, -88, x + 4, -124, tall, "vil_beam", scale=.5))
        D.append(box(x - 5, -133, tall - 5, x + 5, -123, tall - 3, "qdc_metal", scale=.4))
    # --- light: the window, and a little of the moon
    m.ents += [("info_player_start", (-20, -300, 40), dict(angle=90)),
               ("light", (-140, wall - 10, DECK + 50), dict(light=150, _color="1 0.62 0.26")),
               ("light", (-140, wall - 50, DECK + 30), dict(light=70, _color="1 0.55 0.2")),
               ("light", (330, -260, 210), dict(light=230, _color="0.45 0.62 1", wait=.6)),
               ("light", (-380, -300, 170), dict(light=130, _color="0.35 0.5 0.9", wait=.6))]
    return m


def slat(x1, z1, x2, z2, y1, y2, thick, tex):
    """A board on its edge, leaning along x."""
    f = lambda a, b, c: "( %g %g %g ) ( %g %g %g ) ( %g %g %g ) %s 0 0 0 0.5 0.5" % (*a, *b, *c, tex)
    if x1 > x2:
        x1, z1, x2, z2 = x2, z2, x1, z1
    return [f((x1, y1, z1), (x1, y1 + 1, z1), (x1, y1, z1 + 1)), f((x2, y1, z1), (x2, y1, z1 + 1), (x2, y1 + 1, z1)),
            f((x1, y1, z1), (x1, y1, z1 + 1), (x1 + 1, y1, z1)), f((x1, y2, z1), (x1 + 1, y2, z1), (x1, y2, z1 + 1)),
            f((x1, y1, z1), (x2, y1, z2), (x1, y1 + 1, z1)), f((x1, y1, z1 + thick), (x1, y1 + 1, z1 + thick), (x2, y1, z2 + thick))]
