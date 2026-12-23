#!/usr/bin/env python3
"""Build the heroes: their bodies, and every way they move.

    python3 tools/make_heroes.py              models + src/csqc/heroanims.qc
    python3 tools/make_heroes.py -p out.png   a picture of the poses as well

A hero is drawn in two halves, so they can run one way and swing another:

    qdc_<class>.mdl     head, chest and arms
    qdc_<class>_l.mdl   legs (and robe)

An attack is written as what the WEAPONS do: where each hand is and where the
weapon in it points, at a handful of moments. The arms are then worked out to
fit. The same numbers go into heroanims.qc, so the game can put any weapon
into the hands at any moment, whatever the body.

There is a set of moves for each way of fighting:
    one    a single one-handed weapon
    dual   a weapon in each hand: left and right follow each other round
    two    both hands on one great weapon
    staff  casting
    gun    crossbows and repeaters
"""
import math
import os
import sys

import numpy as np

import mdl
import make_models as mm
from make_models import CELL, GOLD, STEEL, WOOD, body, face, metals
from mdl import Model, hexc, rot

HERE = os.path.dirname(os.path.abspath(__file__))
TABLE = os.path.join(HERE, "..", "src", "csqc", "heroanims.qc")
STAND, RUN, QUICK, HEAVY = 8, 8, 16, 18

# ---------------------------------------------------------------------------
# Poses. K(...) is one moment:
#   R, L   (x, y, z, yaw, pitch, roll) of the right and left hand's weapon.
#          x forward, y left, z up from the waist; yaw + is left; pitch + is up.
#   LS     left hand on the right hand's weapon this far along it (None: free)
#   c      chest: (sideways lean, forward lean, twist); h: head, same order
# ---------------------------------------------------------------------------
def K(t, R, L=None, c=(0, 0, 0), h=(0, 0, 0)):
    return (t, np.array(list(R) + list(L or (4, 10, 4, 0, 0, 0)) + list(c) + list(h), float))


def between(keys, t):
    """A smooth curve through the moments (never overshooting much)."""
    if t <= keys[0][0]:
        return keys[0][1]
    for i in range(len(keys) - 1):
        t0, a = keys[i]
        t1, b = keys[i + 1]
        if t <= t1:
            p = keys[i - 1] if i else keys[i]
            n = keys[i + 2] if i + 2 < len(keys) else keys[i + 1]
            h = t1 - t0
            ma = (b - p[1]) / max(t1 - p[0], 1e-6) * 0.7
            mb = (n[1] - a) / max(n[0] - t0, 1e-6) * 0.7
            ma = np.where((b - a) * (a - p[1]) <= 0, 0, ma)
            mb = np.where((b - a) * (n[1] - b) <= 0, 0, mb)
            u = (t - t0) / h
            return (2 * u**3 - 3 * u**2 + 1) * a + (u**3 - 2 * u**2 + u) * h * ma + (3 * u**2 - 2 * u**3) * b + (u**3 - u**2) * h * mb
    return keys[-1][1]


w = lambda t, k=1, p=0: math.sin((t * k + p) * math.tau)


def cycle(base, move, n):
    """A looping animation: a base moment plus small waves."""
    out = []
    for i in range(n):
        v = base[1].copy()
        for k, d in move(i / n).items():
            v[k] += d
        out.append(v)
    return out


def strike(keys, n):
    keys = [(0, keys[0][1])] + list(keys[1:])           # often the end of the move before
    return [between(keys, i / (n - 1)) for i in range(n)]


RX, RY, RZ, RW, RP, RR, LX, LY, LZ, LW, LP, LR, CX, CY, CZ, HX, HY, HZ = range(18)


def breathe(t):
    return {RZ: .5 * w(t), LZ: .5 * w(t, 1, .1), RP: 2 * w(t), LP: 2 * w(t, 1, .1), CY: 1 * w(t), HZ: 5 * w(t, 1, .2)}


def jog(t, arm=1.0, twist=7):
    return {RX: 2.6 * arm * w(t, 1, .5), LX: 2.6 * arm * w(t), RZ: 1.0 * w(t, 2), LZ: 1.0 * w(t, 2), RP: 5 * w(t, 2), LP: 5 * w(t, 2),
            CY: 7, CZ: -twist * w(t), HY: -4, HZ: twist * .8 * w(t)}


def moves():
    """name -> (keys for both hands of 5 animations, left hand on the shaft at)"""
    S = {}
    # --- one weapon ---------------------------------------------------------
    g = K(0, (10, -11, 5, 22, 38, 0), (8, 9, 7, 0, 0, 0), (0, 5, -12), (0, 0, 12))
    a1end = K(1, (7, 6, 6, 118, 8, 0), (-3, 12, 6, 0, 0, 0), (0, 8, 34), (0, 0, -28))
    S["one"] = (None, g, g, [
        g, K(.20, (-4, -17, 17, -125, 28, 0), (12, 7, 9, 0, 0, 0), (0, -2, -42), (0, 0, 36)),
        K(.37, (16, -5, 10, 0, 4, 0), (3, 11, 6, 0, 0, 0), (0, 12, 10), (0, 0, -8)),
        K(.52, (8, 9, 6, 112, -6, 0), (-4, 12, 5, 0, 0, 0), (0, 12, 42), (0, 0, -34)), a1end], [
        a1end, K(.20, (4, 11, 13, 150, 22, 180), (-5, 12, 6, 0, 0, 0), (0, 2, 46), (0, 0, -40)),
        K(.37, (16, -5, 11, 5, 4, 180), (5, 11, 7, 0, 0, 0), (0, 10, 0), (0, 0, 0)),
        K(.52, (4, -18, 9, -108, -4, 180), (11, 8, 9, 0, 0, 0), (0, 8, -38), (0, 0, 32)),
        K(1, (0, -16, 12, -80, 30, 90), (10, 8, 9, 0, 0, 0), (0, 4, -26), (0, 0, 22))], [
        K(0, (0, -16, 12, -80, 30, 90), (10, 8, 9, 0, 0, 0), (0, 4, -26), (0, 0, 22)),
        K(.24, (-3, -8, 31, -6, 142, 90), (11, 8, 12, 0, 0, 0), (0, -16, -22), (0, 10, 18)),
        K(.37, (17, -5, 10, 0, 4, 90), (-2, 13, 8, 0, 0, 0), (0, 22, 8), (0, -12, -6)),
        K(.46, (14, -3, -2, 3, -26, 90), (-6, 13, 10, 0, 0, 0), (0, 34, 14), (0, -20, -10)),
        K(.66, (14, -3, -2, 4, -24, 90), (-5, 13, 10, 0, 0, 0), (0, 32, 13), (0, -20, -10)), K(1, *split(g))])
    # --- one in each hand -----------------------------------------------------
    # The left is already drawn back while the right goes through, so the two
    # follow each other round in one figure of eight.
    g = K(0, (11, -10, 6, 24, 32, 0), (8, 11, 4, -22, 26, 180), (0, 8, -8), (0, -4, 8))
    e1 = K(1, (3, 7, 8, 142, 12, 0), (-7, 15, 15, 138, 24, 180), (0, 6, 44), (0, 0, -38))
    e2 = K(1, (-7, -15, 16, -138, 26, 0), (3, -7, 8, -142, 12, 180), (0, 6, -44), (0, 0, 38))
    S["dual"] = (None, g, g, [
        K(0, (-3, -16, 12, -90, 26, 0), (9, 11, 5, -12, 24, 180), (0, 2, -30), (0, 0, 26)),
        K(.16, (-6, -16, 17, -140, 26, 0), (12, 8, 7, -20, 16, 180), (0, -2, -46), (0, 0, 40)),
        K(.37, (17, -4, 10, 0, 2, 0), (2, 14, 7, 60, 10, 180), (0, 13, 8), (0, -4, -6)),
        K(.54, (7, 8, 7, 118, -6, 0), (-6, 15, 11, 120, 16, 180), (0, 13, 46), (0, -4, -38)), e1], [
        e1, K(.12, (4, 7, 6, 128, 0, 0), (-7, 16, 17, 146, 26, 180), (0, 0, 50), (0, 0, -42)),
        K(.37, (2, -13, 6, -50, 6, 0), (17, 4, 10, 0, 2, 180), (0, 13, -8), (0, -4, 6)),
        K(.54, (-6, -15, 11, -120, 16, 0), (7, -8, 7, -118, -6, 180), (0, 13, -46), (0, -4, 38)), e2], [
        e2, K(.14, (-2, -16, 22, -60, 80, 40), (-2, 16, 22, 60, 80, 140), (0, -8, 0), (0, 4, 0)),
        K(.26, (-1, -10, 31, -24, 128, 60), (-1, 10, 31, 24, 128, 120), (0, -20, 0), (0, 12, 0)),
        K(.37, (17, -3, 13, 14, 8, 60), (17, 3, 11, -14, 8, 120), (0, 20, 0), (0, -10, 0)),       # both, crossing
        K(.47, (11, 6, 1, 62, -26, 30), (11, -6, -1, -62, -26, 150), (0, 36, 0), (0, -24, 0)),
        K(.62, (12, 5, 1, 58, -24, 30), (12, -5, -1, -58, -24, 150), (0, 34, 0), (0, -22, 0)),
        K(.80, (13, -8, 4, 10, 0, 10), (12, 9, 3, -10, 0, 170), (0, 18, -2), (0, -10, 2)), K(1, *split(g))])
    # --- both hands on one ------------------------------------------------------
    g = K(0, (9, -7, 9, -42, 48, 0), None, (0, 8, -14), (0, -4, 14))
    e1 = K(1, (4, 10, 13, 148, 14, 0), None, (0, 6, 48), (0, 0, -40))
    e2 = K(1, (0, -15, 13, -128, 34, 60), None, (0, 2, -44), (0, 0, 38))
    S["two"] = (-9, g, g, [
        g, K(.22, (0, -15, 16, -148, 24, 0), None, (0, -2, -56), (0, 0, 46)),
        K(.37, (17, -3, 11, 0, 0, 0), None, (0, 14, 6), (0, -4, -4)),
        K(.52, (7, 11, 9, 122, -6, 0), None, (0, 14, 52), (0, -4, -42)), e1], [
        K(0, *split(e1)), K(.20, (3, 9, 16, 158, 22, 180), None, (0, 0, 60), (0, 0, -46)),
        K(.37, (16, -5, 10, 0, 0, 180), None, (0, 14, 2), (0, -4, 0)),
        K(.52, (4, -15, 9, -112, -4, 180), None, (0, 12, -48), (0, -4, 40)), e2], [
        K(0, *split(e2)), K(.26, (0, -3, 32, 0, 146, 90), None, (0, -20, -4), (0, 14, 4)),
        K(.37, (17, -2, 14, 0, 10, 90), None, (0, 22, 0), (0, -10, 0)),
        K(.45, (15, -2, -1, 0, -26, 90), None, (0, 40, 0), (0, -26, 0)),
        K(.70, (15, -2, -1, 0, -25, 90), None, (0, 38, 0), (0, -26, 0)), K(1, *split(g))])
    # --- casting ------------------------------------------------------------------
    g = K(0, (9, -12, 7, 0, 84, 0), (10, 9, 8, 0, 0, 0), (0, 4, -6), (0, 0, 6))
    e1 = K(1, (13, -8, 11, -6, 26, 0), (8, 11, 10, 0, 0, 0), (0, 8, 10), (0, 0, -8))
    S["staff"] = (None, g, K(0, (8, -12, 6, 14, 58, 0), (7, 11, 6, 0, 0, 0), (0, 5, -8), (0, 0, 8)), [
        g, K(.22, (-2, -13, 15, -30, 70, 0), (13, 8, 13, 0, 0, 0), (0, -6, -34), (0, 0, 28)),
        K(.37, (17, -6, 13, 0, 12, 0), (2, 14, 12, 0, 0, 0), (0, 14, 22), (0, -6, -18)),
        K(.55, (17, -6, 13, 0, 14, 0), (1, 14, 12, 0, 0, 0), (0, 13, 20), (0, -6, -16)), e1], [
        e1, K(.20, (9, -9, 18, 60, 80, 0), (2, 14, 8, 0, 0, 0), (0, -2, 20), (0, 0, -16)),
        K(.37, (12, -14, 13, -14, 24, 0), (18, 4, 15, 0, 0, 0), (0, 12, -26), (0, -4, 22)),
        K(.55, (11, -15, 12, -20, 26, 0), (18, 4, 15, 0, 0, 0), (0, 12, -24), (0, -4, 20)),
        K(1, (9, -13, 9, -4, 66, 0), (14, 6, 14, 0, 0, 0), (0, 5, -10), (0, 0, 8))], [
        K(0, (9, -13, 9, -4, 66, 0), (14, 6, 14, 0, 0, 0), (0, 5, -10), (0, 0, 8)),
        K(.26, (3, -8, 31, 0, 78, 0), (3, 10, 31, 0, 0, 0), (0, -18, 0), (0, 14, 0)),
        K(.37, (17, -5, 15, 0, 20, 0), (17, 7, 15, 0, 0, 0), (0, 20, 0), (0, -10, 0)),
        K(.48, (15, -5, 8, 0, 4, 0), (17, 8, 9, 0, 0, 0), (0, 28, 0), (0, -18, 0)),
        K(.68, (15, -5, 9, 0, 6, 0), (17, 8, 10, 0, 0, 0), (0, 26, 0), (0, -17, 0)), K(1, *split(g))])
    # --- shooting -------------------------------------------------------------------
    g = K(0, (6, -7, 7, 28, -14, 0), None, (0, 6, -18), (0, 0, 16))
    a = K(.2, (9, -5, 14, 0, 0, 0), None, (0, 6, -20), (0, 4, 18))
    S["gun"] = (12, g, K(0, (5, -7, 8, 40, 14, 0), None, (0, 6, -16), (0, 0, 14)), [
        K(0, *split(a)), K(.36, *split(a)), K(.42, (4, -6, 15, -3, 13, 0), None, (0, -6, -26), (0, 4, 22)), K(.7, *split(a)), K(1, *split(a))], [
        K(0, *split(a)), K(.36, *split(a)), K(.42, (4, -6, 15, 4, 12, 0), None, (0, -6, -16), (0, 4, 12)), K(.7, *split(a)), K(1, *split(a))], [
        K(0, *split(a)), K(.24, (6, -5, 11, 0, -8, 0), None, (0, 16, -22), (0, -4, 20)), K(.36, (9, -5, 13, 0, 0, 0), None, (0, 12, -20), (0, 0, 18)),
        K(.44, (0, -7, 17, -4, 34, 0), None, (0, -18, -30), (0, 6, 24)), K(.62, (3, -6, 15, -2, 18, 0), None, (0, -8, -24), (0, 4, 20)), K(1, *split(g))])
    return S


def split(k):
    v = k[1]
    return tuple(v[0:6]), tuple(v[6:12]), tuple(v[12:15]), tuple(v[15:18])


def common():
    """Moves that don't depend on the weapon. Frames 0 up, in this order."""
    out = {}
    hurt = [K(0, (8, -11, 7, 10, 30, 0), (8, 11, 7, -10, 30, 180)), K(.3, (1, -15, 12, -40, 50, 0), (3, 15, 12, 40, 50, 180), (-14, -16, -18), (0, 14, 10)),
            K(1, (8, -11, 6, 10, 30, 0), (8, 11, 6, -10, 30, 180), (0, 6, 0))]
    out["pain"] = strike(hurt, 5)
    # The body falls backwards as one (see fall()); the arms fly out.
    die = [K(0, (6, -13, 10, 0, 30, 0), (6, 13, 10, 0, 30, 180)), K(.35, (4, -17, 21, -60, 40, 0), (4, 17, 21, 60, 40, 180), (0, -22, 10), (0, -10, 0)),
           K(.7, (-1, -18, 24, -80, 4, 0), (-1, 18, 22, 80, 4, 180), (0, -6, 4), (0, 0, 20)), K(1, (-2, -18, 24, -95, 0, 0), (-2, 19, 16, 88, 0, 180), (0, -2, 3), (0, 0, 38))]
    out["die"] = strike(die, 12)
    # A launcher from the back: brought up, and it kicks.
    aim = K(0, (7, -7, 13, 0, 2, 0), None, (0, 6, -20), (0, 2, 18))
    out["launch"] = strike([aim, K(.25, (0, -8, 17, -3, 24, 0), None, (0, -12, -28), (0, 6, 24)), K(1, *split(aim))], 6)
    # A power: hands thrown up, then out.
    out["cast"] = strike([K(0, (8, -12, 8, 10, 50, 0), (8, 12, 8, -10, 50, 180)), K(.3, (3, -12, 31, -10, 88, 0), (3, 12, 31, 10, 88, 180), (0, -16, 0), (0, 14, 0)),
                          K(.5, (9, -18, 14, -50, 22, 0), (9, 18, 14, 50, 22, 180), (0, 14, 0), (0, -6, 0)), K(1, (9, -12, 8, 0, 40, 0), (9, 12, 8, 0, 30, 180), (0, 6, 0))], 10)
    out["spin"] = [K(0, (3, -19, 12, -88, 2, 0), (3, 19, 12, 88, 2, 180), (0, 10, 0), (0, -6, 0))[1]]
    out["dash"] = [K(0, (-8, -15, 9, -165, 8, 0), (-8, 15, 9, 165, 8, 180), (0, 34, 0), (0, -28, 0))[1]]
    return out


COMMON = [("pain", 5), ("die", 12), ("launch", 6), ("cast", 10), ("spin", 1), ("dash", 1)]
SETS = ["one", "dual", "two", "staff", "gun"]
PER_SET = STAND + RUN + QUICK * 2 + HEAVY
FIRST = sum(n for _, n in COMMON)


def all_frames():
    """Every moment in table order: (18 numbers, left hand's place on the shaft or None, how far fallen)."""
    out = []
    c = common()
    for name, n in COMMON:
        assert len(c[name]) == n
        for i, v in enumerate(c[name]):
            out.append((v, 11 if name == "launch" else None, i / (n - 1) if name == "die" else 0))
    S = moves()
    for name in SETS:
        shaft, g, r, a1, a2, a3 = S[name]
        small = shaft is not None
        fr = cycle(g, breathe, STAND) + cycle(r, lambda t: jog(t, .35 if small else 1, 5 if small else 8), RUN)
        fr += strike(a1, QUICK) + strike(a2, QUICK) + strike(a3, HEAVY)
        out += [(v, shaft, 0) for v in fr]
    return out


def fall(t):
    """Over backwards, about the heels: for both halves."""
    k = min(1, t * 1.35)
    k = k * k * (3 - 2 * k)
    bounce = 3 * math.sin(max(0, t - .74) / .26 * math.pi) if t > .74 else 0
    return rot(0, -86 * k + bounce, 0), np.array([-6 * k, 0, 0]) + np.array([0, 0, 3.0 * k])


def weapon(v):
    """Hand position and direction matrix of a weapon."""
    return np.array(v[:3]), rot(v[5], -v[4], v[3])


def along(d, n):
    d = d / np.linalg.norm(d)
    n = n - d * (n @ d)
    n = n / (np.linalg.norm(n) + 1e-9)
    return np.stack([d, n, np.cross(d, n)], 1)


worst = {}
NATURAL, LOWERED = (-.55, .75, -.75), (-.75, .12, -1.0)      # which way elbows go: out, down and back
POLE = list(NATURAL)


def arm(m, f, s, target, C, Ct, tag):
    """Bend one arm so that its hand is at the target."""
    y = 1 if s == "l" else -1
    piv, elb = m.bones["arm" + s][1], m.bones["fore" + s][1]
    hand0 = m.hands[s]
    u0, v0 = elb - piv, hand0 - elb
    a, b = np.linalg.norm(u0), np.linalg.norm(v0)
    S0 = C @ piv + Ct
    d = target - S0
    far = np.linalg.norm(d)
    if far > a + b - .2:
        worst[tag] = max(worst.get(tag, 0), far - (a + b - .2))
        d = d * (a + b - .2) / far
        far = a + b - .2
    pole = C @ np.array([POLE[0], y * POLE[1], POLE[2]])
    e = d / far
    p = pole - e * (pole @ e)
    p /= np.linalg.norm(p) + 1e-9
    x = np.clip((a * a - b * b + far * far) / (2 * far), -a, a)
    E = S0 + e * x + p * math.sqrt(max(0, a * a - x * x))
    H = S0 + d
    n = np.cross(E - S0, H - E)
    if np.linalg.norm(n) < 1e-3:
        n = C @ np.array([0, -1.0, 0])
    n0 = np.array([0, -1.0, 0])
    Ra = along(E - S0, n) @ along(u0, n0).T
    Rf = along(H - E, n) @ along(v0, n0).T
    f["arm" + s] = C.T @ Ra
    f["fore" + s] = Ra.T @ Rf
    return H


def torso(m, v, shaft, fallen, tag):
    f = {}
    cr = rot(*v[CX:CX + 3])
    piv = m.bones["chest"][1]
    C, Ct = cr, piv - cr @ piv
    f["chest"] = cr
    f["head"] = rot(*v[HX:HX + 3])
    rp, rm = weapon(v[:6])
    arm(m, f, "r", rp, C, Ct, tag + " r")
    lp = rp + rm[:, 0] * shaft if shaft is not None else np.array(v[LX:LX + 3])
    arm(m, f, "l", lp, C, Ct, tag + " l")
    if fallen:
        R, T = fall(fallen)
        heel = np.array([-2, 0, -23.0])
        f["root"] = (0, math.degrees(math.atan2(R[0, 2], R[0, 0])), 0, *(heel - R @ heel + T))
    return f


# ---------------------------------------------------------------------------
# Legs: 0 standing, 1-12 running, 13 in the air, 14 right foot forward,
# 15 left foot forward, 16 wide and low, 17 sprinting, 18-29 falling.
# ---------------------------------------------------------------------------
LEGS = 30


def legs(i, robe):
    a = .55 if robe else 1
    g = lambda l, r, kl, kr, out=0: dict(legl=(out, l * a, 0), legr=(-out, r * a, 0), shinl=(0, kl * a, 0), shinr=(0, kr * a, 0))
    if i == 0:
        return g(-10, 7, 9, 6, 6)
    if i <= 12:
        t = (i - 1) / 12
        f = g(-38 * w(t) - 6, 38 * w(t) - 6, max(4, 62 * w(t, 1, .27)), max(4, 62 * w(t, 1, .77)))
        f["hips"] = (0, 0, 7 * w(t))
        return f
    if i == 13:
        return g(-48, -8, 66, 58, 4)
    if i == 14:
        return dict(g(30, -44, 14, 38, 7), hips=(0, 0, 12))
    if i == 15:
        return dict(g(-44, 30, 38, 14, 7), hips=(0, 0, -12))
    if i == 16:
        return dict(g(-40, 34, 50, 22, 14), hips=(0, 0, 0))
    if i == 17:
        return g(-58, 40, 30, 40, 0)
    t = (i - 18) / 11
    f = g(-10 - 18 * t, 7 - 10 * t, 9 + 40 * math.sin(t * math.pi) + 10 * t, 6 + 22 * math.sin(t * math.pi) + 26 * t, 6 + 6 * t)
    R, T = fall(t)
    heel = np.array([-2, 0, -23.0])
    f["root"] = (0, math.degrees(math.atan2(R[0, 2], R[0, 0])), 0, *(heel - R @ heel + T))
    return f


def stance_drop(m, i, robe):
    """How far the hips come down so that the feet stay on the floor."""
    q = m.pose(legs(i, robe))
    base = 0
    low = 1e9
    for bones, verts, *_ in m.parts:
        if bones[0].startswith("shin"):
            low = min(low, q[base:base + len(verts), 2].min())
        base += len(verts)
    return low + 24


def ranger_drop(m, i, robe):
    """The same for the original ranger's legs, going by the soles of his boots."""
    import ranger
    f, lowest = legs(i, robe), 1e9
    hips = rot(*f.get("hips", (0, 0, 0)))
    for x, y, z in ranger.RIG["soles"]:
        s = "l" if y > 0 else "r"
        hp, kn = m.bones["leg" + s][1], m.bones["shin" + s][1]
        p = rot(*f["shin" + s]) @ (np.array([x, y, z]) - kn) + kn
        p = hips @ (rot(*f["leg" + s]) @ (p - hp) + hp)
        lowest = min(lowest, p[2])
    return lowest + 24


# ---------------------------------------------------------------------------
# The heroes themselves
# ---------------------------------------------------------------------------
def person(m, bulk):
    m.hands = {}
    for s, y in (("l", 1), ("r", -1)):
        m.hands[s] = np.array((2, y * 9.2 * bulk, -1.6))


# They are soldiers who came through the portals and can't get home. Under
# everything are the same fatigues, a dented vest, straps, wraps and boots,
# none of it cleaned in months. On top is what each has had to cut off the
# things that live here to stay alive, and what has started growing on them.
RUST = ["#1c0f08", "#3a1f10", "#5a3218"]
BLOOD = ["#1a0404", "#340807", "#4c0f0b"]
BONE = ["#2c2418", "#5e5038", "#8f7d5a", "#b8a67e"]
HORROR = ["#120e10", "#2c2224", "#4a3a38", "#6c584e", "#8a7664"]       # the colour of their hides
SKIN = ["#2c1a12", "#5a3a28", "#855a40", "#a8785a", "#c0937a"]


def grime(seed, rust=.0, blood=.0, low=.45):
    """Dirt that gathers towards the bottom, with rust and dried blood in patches."""
    def paint(rgb, g):
        rng = np.random.default_rng(seed)
        n = rgb.shape[0]
        y = np.mgrid[0:n, 0:n][0] / n
        v = mdl.noise(rng, octaves=(3, 6, 12))
        rgb *= (1 - low * np.clip(y - .45 + .4 * v, 0, .6))[..., None]
        for amount, cols, sd in ((rust, RUST, 1), (blood, BLOOD, 2)):
            if amount:
                w = mdl.noise(np.random.default_rng(seed + sd), octaves=(3, 5, 11))
                hit = w > np.quantile(w, 1 - amount)
                pick = rng.integers(0, len(cols), (n, n))
                rgb[hit] = np.array([hexc(c) for c in cols])[pick][hit] * .8 + rgb[hit] * .2
    return paint


def suit(m, b, plate, seed, cloth=("#0e0c09", "#25211a", "#3e382c", "#575040"), bare=False, pack=True, rust=.2, **_):
    """The issue kit. plate: the colours of the vest, dark to light. bare: no sleeves left."""
    def lived_in(rgb, g):
        grime(seed + 11, blood=.05)(rgb, g)
        n = np.random.default_rng(seed).random(rgb.shape[:2])
        rgb[34:52, 20:44] *= np.where(n[34:52, 20:44] < .6, .62, .82)[..., None]     # stubble
        rgb[26:32, 22:42] *= .8                                                       # no sleep
    m.mat("plate", "worn", list(plate), seed, paint=grime(seed, rust, .06))
    m.mat("mark", "worn", list(plate), seed + 1, paint=grime(seed + 1, rust * 1.5, .12))
    m.mat("under", "cloth", list(cloth), seed + 2, paint=grime(seed + 2, 0, .08))
    m.mat("skin", "plain", SKIN, seed + 10, paint=grime(seed + 10, 0, .06, .7))
    m.mat("face", "plain", SKIN, seed + 11, paint=lambda rgb, g: (face(rgb, g, white="#9a8c74"), lived_in(rgb, g)))
    m.mat("glove", "cloth", ["#0c0a08", "#201a14", "#352b20", "#4a3d2e"], seed + 3)
    m.mat("boot", "worn", ["#0a0806", "#1e1711", "#33281d", "#483a2a"], seed + 4, paint=grime(seed + 4))
    m.mat("belt", "cloth", ["#120c07", "#2c1f12", "#46321d", "#5e4629"], seed + 5)
    m.mat("steel", "worn", ["#0e0d0c", "#262420", "#403d36", "#5c574c", "#787264"], seed + 6, paint=grime(seed + 6, .3))
    m.mat("wrap", "cloth", ["#1e1810", "#463a28", "#6a5a40", "#887656"], seed + 7, paint=grime(seed + 7, 0, .25))
    m.mat("bone", "plain", BONE, seed + 8, paint=grime(seed + 8, 0, .08))
    arms = "skin" if bare else "under"
    body(m, "under", "under", head="skin", hands="glove", bulk=b, sleeves=arms, nosed=False)
    person(m, b)
    # a vest: one dented plate in front, one behind, held by straps over the shoulders
    m.tube([(0, 0, 4.5, 5.3 * b), (0, 0, 9, 6.1 * b), (0, 0, 14.5, 7.2 * b), (0, 0, 17.6, 6.9 * b)], "chest", "plate", 10, flat=.78, up=(1, 0, 0))
    m.box((3.6 * b, -4.4 * b, 10.4), (6.5 * b, 4.4 * b, 17.2), "chest", "mark", taper=.82)
    for z in (5.4, 7.9):                                     # two lames over the stomach
        m.box((3.0 * b, -3.6 * b, z), (5.4 * b, 3.6 * b, z + 2.0), "chest", "plate", taper=.92)
    for y in (1, -1):
        m.tube([(5.6 * b, y * 3.6 * b, 16, 1.0), (3, y * 4.4 * b, 19.6, 1.1), (-3, y * 4.4 * b, 19.6, 1.1), (-5.6 * b, y * 3.6 * b, 15, 1.0)], "chest", "belt", 5)
    m.tube([(0, 0, 18.4, 5.0), (.2, 0, 21.6, 3.7)], "chest", "wrap", 9, cap=(False, False))      # a scarf, stiff with something
    if pack:                                                 # bedroll and satchel
        m.tube([(-7.4 * b, -5.6 * b, 16.4, 2.3), (-7.4 * b, 5.6 * b, 16.4, 2.3)], "chest", "wrap", 8)
        for y in (-3, 3):
            m.tube([(-7.4 * b, y - .5, 16.4, 2.6), (-7.4 * b, y + .5, 16.4, 2.6)], "chest", "belt", 8)
        m.box((-9.0 * b, -3.9 * b, 6.5), (-4.4 * b, 3.9 * b, 14), "chest", "belt", taper=.88)
        m.box((-9.5 * b, -1.0, 8.0), (-8.6 * b, 1.0, 11), "chest", "steel")
    # belt, pouches, a shell bag
    m.tube([(0, 0, -.6, 5.5 * b), (0, 0, 1.7, 5.5 * b)], "hips", "belt", 10, flat=.78, up=(1, 0, 0), cap=(False, False))
    for y in (-3.7, 3.4):
        m.box((3.0 * b, y - 1.4, -2.8), (5.3 * b, y + 1.4, 1.2), "hips", "belt", taper=.88)
    m.box((3.8 * b, -1.1, -.4), (4.9 * b, 1.1, 1.8), "hips", "steel")
    for s, y in (("l", 1), ("r", -1)):
        m.tube([(.8, y * 9.1 * b, 5.6, 2.75), (1.5, y * 9.2 * b, .6, 2.2)], "fore" + s, "wrap", 7)     # bandaged wrists
        m.tube([(.6, y * 3.6, -15.5, 3.0), (.6, y * 3.7, -21, 2.8)], "shin" + s, "boot", 7)
        m.box((-2.8, y * 3.7 - 2.4, -24), (5.8, y * 3.7 + 2.4, -20.8), "shin" + s, "boot", taper=.74)
    m.box((1.4, 3.6 - 2.0, -14.6), (4.2, 3.6 + 2.0, -10.2), "shinl", "steel", taper=.74)              # only one knee pad left
    m.tube([(.2, 3.5, -4.5, 3.6), (.2, 3.6, -7.0, 3.4)], "legl", "wrap", 7, cap=(False, False))


def pad(m, b, side, mat="mark", size=1.0, rim="belt"):
    """A shoulder guard: bent plates laid over each other, on a strap."""
    y = 1 if side == "l" else -1
    for k, (up, out, r) in enumerate(((19.6, 7.6, 3.7), (17.6, 9.3, 3.8), (15.4, 10.3, 3.5))):
        m.tube([(-3.1 * size, y * out * b, up - .5, r * size * .8), (0, y * (out + .4) * b, up, r * size), (3.1 * size, y * out * b, up - .5, r * size * .8)],
               "chest", mat, 7, flat=.55, up=(0, y * .55, 1))
    m.tube([(2.6, y * 6.0 * b, 20.4, .8), (0, y * 7.4 * b, 22.0 * 1.0, .8), (-2.6, y * 6.0 * b, 20.4, .8)], "chest", rim, 5)


def head(m):
    """Somebody who has seen too much of it."""
    m.ball((.9, 0, 26.6), (4.7, 4.1, 5.2), "head", "face", 8, 12)
    mm.nose(m, 5.5, 25.5, "skin")


def cut(m, keep):
    """Throw away the triangles of the last part whose middle fails keep(x, y, z)."""
    bn, v, t, u, mt = m.parts[-1]
    m.parts[-1] = (bn, v, np.array([k for k in t if keep(*v[k].mean(0))]), u, mt)


def arc(m, mat, c, rx, ry, a0, a1, r, bone="head", n=8, dip=0):
    """A thick line bent round a head. Angles from the front, in degrees."""
    pts = []
    for i in range(n + 1):
        a = math.radians(a0 + (a1 - a0) * i / n)
        pts.append((c[0] + rx * math.cos(a), c[1] + ry * math.sin(a), c[2] - dip * (1 - math.cos(a)), r))
    m.tube(pts, bone, mat, 5)


def helmet(m, shape="open", mat="plate"):
    """An open-faced helmet with a battered brow. closed: a riot mask is still down over the face."""
    head(m)
    m.ball((.1, 0, 27.6), (5.7, 5.2, 5.6), "head", mat, 8, 12)
    cut(m, lambda x, y, z: x < 1.6 or z > 29.4)
    arc(m, "steel", (.2, 0, 29.2), 5.9, 5.3, -80, 80, .75, dip=.6)
    for y in (1, -1):                                        # cheek pieces
        m.tube([(1.4, y * 4.9, 28.4, 1.5), (2.4, y * 4.5, 24.6, 1.5), (3.4, y * 3.4, 22.2, .8)], "head", mat, 6, flat=.5, up=(0, 1, 0))
    if shape in ("closed", "wide"):
        m.box((3.8, -3.4, 21.8), (6.4, 3.4, 26.0), "head", "steel", taper=.8)


def feeler(m, pts, r, bone, mat="feeler", n=6):
    """A limb with no bones in it, thinning to nothing."""
    k = len(pts) - 1
    m.tube([(*p, max(.12, r * (1 - i / k) ** .8)) for i, p in enumerate(pts)], bone, mat, n)


def eye(m, c, r, to, bone, lid=None):
    """An eye that looks along `to`. m needs the materials eye and pupil."""
    c, d = np.array(c, float), np.array(to, float)
    d /= np.linalg.norm(d)
    if lid:
        m.ball(tuple(c - d * r * .35), (r * 1.3,) * 3, bone, lid, 5, 8, lumps=.08)
    m.ball(tuple(c), (r,) * 3, bone, "eye", 5, 8)
    m.ball(tuple(c + d * r * .62), (r * .52,) * 3, bone, "pupil", 4, 6)


def eyes(m, seed, cols=("#4a2a10", "#8a6420", "#b89438"), pupil=("#040202", "#120806"), glow=None):
    m.mat("eye", "plain", list(cols), seed, glow=glow)
    m.mat("pupil", "plain", list(pupil), seed + 1)


def h_warden(m):
    """Heavy trooper. Carries the back plate of something enormous. It isn't quite dead."""
    b = 1.16
    suit(m, b, ["#0e1012", "#23282c", "#3a4248", "#525c62", "#6c767a"], 201, cloth=["#0d0c0b", "#23211e", "#3a3732", "#524d46"], rust=.3)
    m.mat("shell", "bark", ["#100c0a", "#2c231d", "#4a3d31", "#6c5b48", "#8a785e"], 212, paint=grime(212, 0, .10))
    m.mat("meat", "muscle", ["#180606", "#3c1210", "#5e211a", "#7c3a2a"], 213)
    m.mat("banner", "cloth", ["#0b0d12", "#1b212c", "#2c3542", "#434e5c"], 216, paint=grime(216, 0, .12))
    eyes(m, 217)
    helmet(m, "closed")
    m.tube([(5.0, 0, 30.2, .9), (.6, 0, 33.4, 1.2), (-4.4, 0, 30.8, .9)], "head", "steel", 5)                # a welded ridge
    m.tube([(-4.6, 0, 29, 4.0), (-5.8, 0, 24, 5.0), (-5.0, 0, 20.4, 5.4)], "head", "wrap", 8, flat=.35, up=(1, 0, 0))
    pad(m, b, "r", size=1.25)
    # the shield: shell, ribs and all, strapped where the shoulder plate was
    m.ball((0, 13.0, 18.4), (8.4, 3.2, 9.6), "chest", "shell", 8, 12, lumps=.10)
    for k in range(5):                                       # ridges across it
        z = 11.6 + k * 3.4
        w = 8.0 * math.sqrt(max(.08, 1 - ((z - 18.4) / 9.4) ** 2))
        m.tube([(-w, 13.6, z, .5), (-w * .4, 16.0, z + .8, 1.0), (w * .4, 16.0, z + .8, 1.0), (w, 13.6, z, .5)], "chest", "shell", 5)
    for x, z, l in ((-6.4, 25.0, 4.4), (-1.4, 28.0, 5.4), (4.4, 26.4, 4.6), (7.6, 20.8, 3.6), (-8.0, 18.6, 3.4)):
        m.tube([(x * .85, 13.4, z - 1.4, 1.3), (x * 1.15, 14.6, z + l * .55, .8), (x * 1.2, 16.4, z + l, .08)], "chest", "bone", 5)
    m.ball((.4, 15.8, 19.4), (3.6, 1.6, 2.6), "chest", "meat", 5, 9)
    eye(m, (.4, 16.6, 19.4), 1.9, (.25, 1, .55), "chest")
    m.tube([(5.2, 12, 14, .9), (6.6, 5, 11.5, .9), (4.8, -5.6, 8, .9)], "chest", "belt", 5)
    for y, z in ((3.4, 10.8), (1.2, 10.2), (-1.0, 9.6)):     # teeth off the same thing, on the strap
        m.tube([(7.2, y, z, .8), (8.0, y, z - 3.6, .05)], "chest", "bone", 5)
    m.box((4.7, -2.6, -12), (5.3, 2.8, 1), "hips", "banner", taper=1.0)
    m.box((-6.6, -4.2, -14), (-6.0, 4.0, 1), "hips", "banner", taper=1.0)
    m.tube([(.4, -9.1 * b, 8.4, 3.2), (1.2, -9.2 * b, 3.0, 2.9)], "forer", "plate", 7)
    m.tube([(.4, 9.1 * b, 8.4, 3.0), (1.2, 9.2 * b, 3.0, 2.8)], "forel", "shell", 7)
    m.tube([(.4, -3.4, -2.4, 3.8), (.4, -3.6, -8, 3.5)], "legr", "mark", 7)
    return False


def h_hexblade(m):
    """Shock trooper. The right arm has been touched by something, and it is spreading."""
    b = 1.04
    suit(m, b, ["#120806", "#2c1510", "#48241a", "#643628", "#7e4c3a"], 221, cloth=["#0d0807", "#241512", "#3a221c", "#50342b"], bare=True, rust=.15)
    m.mat("meat", "muscle", ["#160606", "#38120e", "#58241a", "#7a4030"], 234)
    m.mat("hide", "flesh", ["#1a0a0a", "#40201c", "#643a30", "#80564a"], 235, paint=grime(235, 0, .2))
    m.mat("rag", "cloth", ["#120706", "#281210", "#3e1e18", "#543026"], 236, paint=grime(236))
    m.mat("chain", "worn", ["#0e0d0c", "#2a2825", "#48443e", "#66605a"], 237)
    m.mat("scar", "plain", ["#7a1804", "#c03c0c", "#ff8030"], 238, glow=("#ff7020", 9))
    eyes(m, 239, ("#6a2008", "#b8480c", "#f08020"))
    # bald, a strip of rag for a gag, and it has reached the scalp
    head(m)
    m.tube([(.9, 0, 22.6, 3.9), (1.0, 0, 25.0, 4.8)], "head", "rag", 10, flat=.92, up=(0, 1, 0))
    m.tube([(-3.6, .6, 24.4, 1.4), (-6.6, 1.6, 21.6, 1.2), (-8.0, 1.0, 16.8, .3)], "head", "rag", 5, flat=.4, up=(1, 0, 0))
    m.ball((-1.2, -1.6, 28.2), (3.9, 3.3, 3.9), "head", "hide", 6, 9, lumps=.14)
    for p, q in (((-.4, -2.6, 31.2), (-1.8, -5.0, 35.4)), ((-3.0, -1.6, 30.6), (-6.4, -3.4, 33.6))):
        m.tube([(*p, 1.1), ((p[0] + q[0]) / 2, (p[1] + q[1]) / 2 - .6, (p[2] + q[2]) / 2, .7), (*q, .05)], "head", "bone", 5)
    pad(m, b, "l", size=1.0)
    # the arm: skin gone, half again as big, with a row of spines and an eye that opened in it
    m.ball((-.2, -9.2, 18.4), (4.8, 4.6, 4.6), "chest", "meat", 7, 10, lumps=.12)
    m.tube([(0, -8.2 * b, 17, 3.5), (0, -9.0 * b, 9, 3.3)], "armr", "meat", 8)
    m.tube([(.2, -9.1 * b, 9.6, 3.7), (.8, -9.3 * b, 5.6, 4.0), (1.6, -9.2 * b, .4, 2.8)], "forer", "meat", 8)
    for z, l in ((8.6, 4.6), (5.8, 5.2), (3.0, 3.8)):
        m.tube([(-1.8, -11.2 * b, z, 1.1), (-4.6, -13.4 * b, z + l * .4, .6), (-5.6, -13.8 * b, z + l, .05)], "forer", "bone", 5)
    for x, y, z, l in ((-3.0, -11.4, 21.0, 4.6), (.4, -12.4, 21.8, 6.4), (3.2, -11.4, 20.8, 4.0)):
        m.tube([(x, y, z, 1.2), (x * 1.5, y - 2.8, z + l * .55, .8), (x * 1.7, y - 2.6, z + l, .05)], "chest", "bone", 5)
    eye(m, (2.8, -10.8, 19.2), 1.6, (1, -.5, .5), "chest", "hide")
    for pts in (((1, -5.0, 19.8), (4.4, -3.6, 17.4), (6.6, -1.0, 15.0), (7.0, 2.0, 11.6)), ((3, -6.6, 16), (6.4, -4.6, 12.6), (6.6, -2.6, 8.4)),
                ((-3, -5.6, 19.2), (-6.2, -3.2, 17), (-7.0, .8, 13.6))):
        feeler(m, pts, 1.1, "chest", "meat", 5)              # roots of it, across the vest
    for z in (7.4, 4.4):                                     # it is hot in there
        m.tube([(3.4, -10.2 * b, z + 1, .35), (4.2, -9.4 * b, z - .4, .45), (3.8, -8.2 * b, z - 1.6, .3)], "forer", "scar", 4)
    m.tube([(5.2, 5.4, 17.5, .75), (7.4, 1, 11, .75), (5.0, -4.6, 5, .75)], "chest", "chain", 5)
    m.tube([(.4, 9.1 * b, 7.0, 2.7), (.6, 9.1 * b, 5.8, 2.7)], "forel", "chain", 7)
    for y in (-3, 3):                                        # what is left of a coat
        m.tube([(-3.4, y, 1, 3.2), (-5.4, y * 1.3, -7, 3.2), (-6.0, y * 1.4, -12.5, 1.8)], "hips", "rag", 6, flat=.3, up=(1, 0, 0))
    m.ball((5.0, 5.0, -3.4), (1.9, 1.7, 2.2), "hips", "bone", 5, 7)                              # somebody's skull on the belt
    return False


def h_voidcaller(m):
    """Signals officer. Answered something on the set. The set is gone; the answer stayed."""
    b = .95
    suit(m, b, ["#0e0b12", "#221c2a", "#383042", "#50465a", "#685e70"], 241, cloth=["#0b090e", "#1c1824", "#302a3a", "#443c50"], pack=False)
    m.mat("robe", "cloth", ["#08060c", "#181222", "#2a2038", "#40324f", "#584868"], 252, paint=grime(252, 0, .05))
    m.mat("feeler", "flesh", ["#120c16", "#2e2234", "#4c3a50", "#6a566a", "#86727e"], 253)
    m.mat("rune", "plain", ["#4a1c80", "#7a40c0", "#b080f0"], 255, glow=("#a060f0", 9))
    m.mat("paper", "plain", ["#3e341f", "#6c5c3a", "#94825a", "#b0a078"], 256, paint=grime(256, 0, .12))
    m.mat("dark", "plain", ["#020203", "#08060a"], 257)
    eyes(m, 258, ("#5a2a90", "#9050d8", "#d0a0ff"), glow=("#b070ff", 9))
    # a deep cowl. What hangs out of it isn't a beard
    m.ball((.6, 0, 26.6), (4.4, 3.9, 5.0), "head", "dark", 7, 10)
    for y, z, r in ((1.7, 27.6, .75), (-1.7, 27.6, .75), (.5, 29.5, .5), (-2.4, 29.2, .4)):
        m.ball((4.6 - abs(y) * .3, y, z), (r * .7, r, r * .8), "head", "rune", 4, 6)
    for i, (y, l) in enumerate(((-2.6, 6), (-1.3, 9), (0, 7.5), (1.3, 10), (2.6, 6.5))):
        feeler(m, [(3.6, y * .8, 25.0), (6.0, y, 23.4), (6.6 + .5 * (i % 2), y * 1.3, 23 - l * .5), (6.2 + 1.2 * (i % 2), y * 1.6, 23 - l)], 1.15, "head")
    m.ball((-1.2, 0, 27.4), (6.1, 5.6, 6.5), "head", "robe", 8, 12)
    cut(m, lambda x, y, z: x < 2.4 or z > 30.8)
    m.tube([(-5.0, 0, 30.2, 3.4), (-8.6, 0, 28.4, 1.9), (-10.8, 0, 24.6, .3)], "head", "robe", 7)               # the hood's tail
    # it came up through the back: arms with no bones, one of them with an eye
    m.ball((-6.0, 0, 15.6), (3.8, 5.0, 5.0), "chest", "feeler", 6, 10, lumps=.16)
    for y, h, s in ((-4.4, 30, -1), (3.2, 35, 1), (5.6, 26, 1), (-1.6, 25, -1)):
        feeler(m, [(-6.4, y * .7, 16), (-10.4, y * 1.3, 18.6), (-12.0, y * 1.9, h * .5 + 11), (-10.6, y * 2.5, h - 1.5), (-7.8, y * 2.7, h + .6), (-6.4, y * 2.3 - s, h - 1.4)], 1.9, "chest", n=7)
    eye(m, (-9.4, -1.6, 17.0), 1.8, (-1, -.3, .7), "chest", "feeler")
    for s, y in (("l", 1), ("r", -1)):                       # a mantle in layers, and wide sleeves
        m.tube([(0, y * 5.6, 20.0, 3.4), (0, y * 8.8, 17.4, 4.1), (.2, y * 10.6, 12.6, 3.7)], "chest", "robe", 8, flat=.9, up=(1, 0, 0))
        m.tube([(.2, y * 9.1 * b, 8.0, 2.9), (1.0, y * 9.2 * b, 3.4, 3.9), (.6, y * 9.2 * b, 1.4, 4.1)], "fore" + s, "robe", 8)
    feeler(m, [(1.6, 9.2 * b, 4), (3.8, 10.6 * b, 1.0), (1.4, 11.6 * b, -2.6), (3.2, 10.8 * b, -6)], 1.0, "forel")     # it goes all the way down
    m.tube([(0, 0, 3, 5.6), (0, 0, -6, 6.8), (0, 0, -14.5, 8.0), (0, 0, -19, 8.7)], "hips", "robe", 12, flat=.85, up=(1, 0, 0), cap=(False, False))
    m.box((5.0, -1.8, -14), (7.0, 1.8, 1), "hips", "under")
    m.tube([(.4, 0, 18.0, 7.0), (.4, 0, 21.0, 5.6)], "chest", "robe", 11, flat=.86, up=(1, 0, 0), cap=(False, False))
    m.box((-3, 5.2, -6), (2.4, 7.6, 1), "hips", "belt")                                          # a book that was not issued
    m.box((-2.7, 5.7, -5.8), (2.7, 7.2, .8), "hips", "paper")
    m.box((5.4, 1.4, 11), (6.8, 3.0, 15.4), "chest", "paper")                                     # and pages of it, pinned on
    return True


def h_stalker(m):
    """Recon. Wears the head of the last thing that hunted them."""
    b = .95
    suit(m, b, ["#100f08", "#262416", "#3e3b26", "#575236", "#6e684a"], 261, cloth=["#0d0c07", "#232114", "#3a3722", "#524e32"], pack=False)
    m.mat("pelt", "bark", ["#0e0d08", "#262416", "#403e26", "#5c5838", "#746e4c"], 272, paint=grime(272, 0, .06))
    m.mat("hide", "flesh", ["#0e0c08", "#231f15", "#3a3426", "#504836", "#665c44"], 273, paint=grime(273, 0, .08))
    m.mat("green", "cloth", ["#0a0d07", "#1e2613", "#343f20", "#4c5a30"], 274, paint=grime(274))
    m.mat("glow", "plain", ["#2c8098", "#70c0d0"], 275, glow=("#70b8d0", 9))
    eyes(m, 276, ("#1c5030", "#3c9858", "#90e0a0"), glow=("#60d080", 9))
    head(m)
    m.tube([(.9, 0, 22.0, 3.8), (1.0, 0, 25.4, 4.9)], "head", "green", 10, flat=.92, up=(0, 1, 0))                # a scarf over the mouth
    m.tube([(4.2, -1.9, 27.9, 1.5), (6.6, -1.9, 27.9, 1.4)], "head", "steel", 7)                               # one good lens
    m.tube([(6.4, -1.9, 27.9, 1.0), (6.9, -1.9, 27.9, .9)], "head", "eye", 7)
    m.tube([(4.4, -2, 28.0, .5), (1.0, -4.6, 28.0, .5), (1.0, 4.4, 28.6, .4), (5.0, 1, 28.6, .4)], "head", "belt", 4)
    # the hood: a skull and hide, upper jaw over the brow, teeth still in
    m.ball((-1.0, 0, 28.4), (6.2, 5.6, 5.8), "head", "hide", 8, 12, lumps=.05)
    cut(m, lambda x, y, z: x < 1.4 or z > 30.4)
    m.tube([(1.0, 0, 32.4, 4.2), (5.0, 0, 32.4, 3.6), (8.6, 0, 31.6, 2.4)], "head", "hide", 8, flat=.55, up=(0, 0, 1))
    for i in range(9):
        a = math.radians(-72 + 18 * i)
        x, y = 2.2 + 6.0 * math.cos(a), 4.0 * math.sin(a)
        m.tube([(x, y, 31.4, .7), (x + .4, y * 1.05, 28.6 + .6 * (i % 2), .05)], "head", "bone", 4)
    for y in (1, -1):                                        # its own eyes have gone; its horns haven't
        m.ball((4.2, y * 2.9, 33.6), (1.0, 1.0, .9), "head", "pupil", 4, 6)
        m.tube([(-1.6, y * 4.0, 32.0, 1.5), (-5.0, y * 6.8, 34.4, 1.1), (-9.0, y * 7.0, 34.0, .6), (-11.6, y * 5.6, 32.4, .05)], "head", "bone", 6)
    m.tube([(-4.4, 0, 28.6, 4.4), (-6.0, 0, 23.6, 4.6), (-6.8, 0, 15, 4.6), (-7.4, 0, 6.6, 1.2)], "chest", "hide", 9, flat=.36, up=(1, 0, 0))
    for k in range(6):                                       # the spine runs down the back
        z = 27 - k * 3.4
        m.tube([(-6.8 - k * .3, 0, z, 1.0), (-10.2 - k * .1, 0, z + 1.2 - k * .3, .06)], "chest", "bone", 5)
    m.tube([(0, 0, 14.6, 8.2), (0, 0, 21.4, 5.2)], "chest", "pelt", 11, flat=.84, up=(1, 0, 0), cap=(False, False))
    rng = np.random.default_rng(9)
    for i in range(18):                                      # strips of cloth and hair hanging all round
        a = rng.uniform(.7, math.tau - .7)
        x, y, z = math.cos(a) * 6.8, math.sin(a) * 8.6, rng.uniform(13, 18.5)
        k = 1.0 + (19 - z) * .03
        m.tube([(x * .8, y * .8, z + 1, 1.0), (x * k, y * k, z - 1.5, 1.0), (x * k * 1.06, y * k * 1.06, z - rng.uniform(4, 8), .2)], "chest", ("pelt", "green", "hide")[i % 3], 4)
    pad(m, b, "r", size=.85)
    m.tube([(6.4, 5.2, 17.5, .95), (7.4, 0, 12, .95), (5.0, -4.8, 5.5, .95)], "chest", "belt", 5)
    for k in range(5):                                       # bolts across the chest
        t = (k + .5) / 5
        x, y, z = 7.0 + 1.0 * math.sin(t * math.pi), 4.8 - 9.2 * t, 17.0 - 11.0 * t
        m.tube([(x, y, z - 1.5, .5), (x + .3, y, z + 1.6, .5)], "chest", "steel", 5)
        m.ball((x + .3, y, z + 1.9), .55, "chest", "glow", 4, 5)
    m.box((-2, -7.2, -9), (2.4, -4.8, -1), "legr", "belt")
    m.tube([(.4, 8.7, 7.6, 3.0), (.9, 8.7, 3.6, 2.8)], "forel", "hide", 7)
    for z in (6.4, 4.2):
        m.tube([(-.8, 11.0, z, .8), (-3.4, 12.6, z + 1.6, .05)], "forel", "bone", 5)
    m.tube([(.6, -3.6, -13.5, 3.2), (.6, -3.7, -18.0, 3.0)], "shinr", "hide", 7)
    return False


def h_wanderer(m):
    """Before the shrines: a soldier with no orders and half a kit."""
    b = 1.0
    suit(m, b, ["#130e08", "#2c2216", "#473824", "#625036", "#7c6a4c"], 281, bare=True)
    m.mat("hair", "bark", ["#140d08", "#2e2016", "#483424"], 294)
    head(m)
    m.ball((-.4, 0, 28.3), (4.9, 4.5, 4.6), "head", "hair", 6, 10)
    pad(m, b, "l", size=.95)
    return False


HEROES = {"warden": (h_warden, ["one", "dual", "two"]), "hexblade": (h_hexblade, ["one", "dual", "two"]),
          "voidcaller": (h_voidcaller, ["staff"]), "stalker": (h_stalker, ["gun"]), "wanderer": (h_wanderer, ["one"])}
LOWER = ("hips", "legl", "legr", "shinl", "shinr")


def half(m, lower):
    keep = [p for p in m.parts if (p[0][0] in LOWER) == lower]
    h = Model(m.name)
    h.__dict__.update({k: v for k, v in m.__dict__.items() if k not in ("parts", "frames", "order")})
    h.parts, h.frames = keep, []
    h.order = [n for n in m.order if any(p[4] == n for p in keep)]
    return h


def forearms(up):
    """What you see of yourself in first person."""
    a = Model(up.name)
    a.__dict__.update({k: v for k, v in up.__dict__.items() if k not in ("parts", "order")})
    a.parts = [p for p in up.parts if set(p[0]) <= {"forer", "forel"}]
    a.order = [n for n in up.order if any(p[4] == n for p in a.parts)]
    return a


def num(v):
    s = f"{v:.2f}".rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


def write_table(frames, drops):
    org, fwd, left = [], [], []
    for v, shaft, fallen in frames:
        for k in (0, 6):
            p, R = weapon(v[k:k + 6])
            if fallen:
                Q, T = fall(fallen)
                heel = np.array([-2, 0, -23.0])
                p, R = Q @ p + heel - Q @ heel + T, Q @ R
            org.append(p); fwd.append(R[:, 0]); left.append(R[:, 1])
    L = ["// heroanims.qc", "// Written by tools/make_heroes.py: don't edit by hand.",
         "// Where each hand's weapon is in every frame of the heroes' moves: [frame * 2 + hand].", ""]
    at = 0
    for name, n in COMMON:
        L.append(f"#define HA_{name.upper()} {at}"); L.append(f"#define HA_{name.upper()}N {n}")
        at += n
    for i, name in enumerate(SETS):
        L.append(f"#define HA_{name.upper()} {FIRST + i * PER_SET}")
    L += [f"#define HA_SET {PER_SET}    // frames in a set: stand, run, quick, quick, heavy", f"#define HA_STANDN {STAND}", f"#define HA_RUNN {RUN}", f"#define HA_QUICKN {QUICK}", f"#define HA_HEAVYN {HEAVY}",
          f"#define HA_LEGRUNN 12", f"#define HA_FRAMES {len(frames)}", "",
          "// Hips come down this much in the wide stances (right foot forward, left foot forward, low), robed or not; then the same for the ranger", ]
    L.append("float ha_drop[16] = {" + ", ".join(num(x) for x in drops) + "};")
    for nm, arr in (("ha_org", org), ("ha_fwd", fwd), ("ha_left", left)):
        L.append(f"vector {nm}[{len(arr)}] = {{")
        for i in range(0, len(arr), 6):
            L.append("\t" + ", ".join("'" + " ".join(num(x) for x in p) + "'" for p in arr[i:i + 6]) + ("," if i + 6 < len(arr) else ""))
        L.append("};")
    open(TABLE, "w").write("\n".join(L) + "\n")


def main():
    pic = sys.argv[2] if sys.argv[1:2] == ["-p"] else None
    frames = all_frames()
    drops, shots = [0] * 16, []
    for name, (fn, sets) in HEROES.items():
        m = Model("qdc_" + name)
        robe = fn(m)
        up, low = half(m, False), half(m, True)
        use = list(range(FIRST))
        for s in sets:
            a = FIRST + SETS.index(s) * PER_SET
            use += range(a, a + PER_SET)
        for i in use:
            v, shaft, fallen = frames[i]
            up.frames.append((f"f{i}", torso(m, v, shaft, fallen, f"{name} {i}")))
        for i in range(LEGS):
            low.frames.append((f"l{i}", legs(i, robe)))
        if name in ("warden", "voidcaller"):
            for i in range(4):
                drops[i + 4 * robe] = stance_drop(low, 14 + i if i < 3 else 0, robe)
        for h, tail in ((up, ""), (low, "_l"), (forearms(up), "_a")):
            v, t, f, size = h.write(os.path.join(mm.OUT, f"qdc_{name}{tail}.mdl"))
            print(f"qdc_{name}{tail}: {v} points, {t} triangles, {f} frames, {size // 1024} KB")
        if pic:
            shots.append((name, m, up, low, sets, use))
    # The same heroes with the original ranger inside, for anyone with the original game.
    import ranger
    os.makedirs(ranger.OUT, exist_ok=True)
    for name, (fn, sets) in HEROES.items():
        m = Model("qdc_" + name)
        ranger.skeleton(m)
        ranger.GEAR[name](m)
        size = ranger.atlas(m, name)
        robe = name == "voidcaller"
        use = list(range(FIRST))
        for s in sets:
            a = FIRST + SETS.index(s) * PER_SET
            use += range(a, a + PER_SET)
        up = [torso(m, frames[i][0], frames[i][1], frames[i][2], f"ranger {i}") for i in use]
        POLE[:] = LOWERED                                    # first person: elbows down, out of sight
        eyes = [torso(m, frames[i][0], frames[i][1], frames[i][2], "eyes") for i in use]
        POLE[:] = NATURAL
        low = [legs(i, robe) for i in range(LEGS)]
        for mm2, tail, fr in ((half(m, False), "", up), (half(m, True), "_l", low), (forearms(half(m, False)), "_a", eyes)):
            mm2.order = m.order
            print(f"qdc_{name}{tail}.rig:", "%d points, %d triangles, %d bytes" % ranger.write(name, tail, mm2, fr, size))
        ranger.tint(name).tofile(os.path.join(ranger.OUT, f"{name}.tint"))
        if name in ("warden", "voidcaller"):
            for i in range(4):
                drops[8 + i + 4 * robe] = ranger_drop(m, 14 + i if i < 3 else 0, robe)
    ranger.write_qc(os.path.join(os.path.dirname(TABLE), "rangerfit.qc"))
    write_table(frames, drops)
    # The server's stand-in for a hero: a speck, with a frame for each state.
    m = Model("qdc_hero")
    m.mat("dark", "plain", ["#000000", "#101010"], 1)
    m.ball((0, 0, 0), .15, "root", "dark", 2, 3)
    m.anim("state", 8, lambda t: {})
    m.write(os.path.join(mm.OUT, "qdc_hero.mdl"))
    # What a Voidcaller leaves behind when they blink.
    m = Model("qdc_shade")
    robe = h_voidcaller(m)
    m.frames = [("still", {**legs(0, robe), **torso(m, *frames[FIRST + SETS.index("staff") * PER_SET], "shade")})]
    m.write(os.path.join(mm.OUT, "qdc_shade.mdl"))
    if worst:
        big = sorted(worst.items(), key=lambda x: -x[1])
        print(f"out of reach: {len(big)}, worst", ", ".join(f"{k} {v:.1f}" for k, v in big[:8]))
    if pic:
        picture(pic, shots, frames)


WEAPON_OF = {"one": "qdc_mace", "dual": "qdc_sword", "two": "qdc_axe", "staff": "qdc_staff", "gun": "qdc_caster"}


def together(m, frame, legframe, fr, wname, both):
    """One still model of a hero holding something, for a picture."""
    out = Model("x")
    out.mats, out.order = dict(m.mats), list(m.order)
    pose = dict(legs(legframe, False)); pose.update(frame)
    q, base = m.pose(pose), 0
    for bones, verts, tr, u, mat in m.parts:
        out.add(q[base:base + len(verts)], tr, u, "root", mat); base += len(verts)
    wm = Model("w"); mm.MODELS[wname](wm)
    v, shaft, fallen = fr
    for k in ((0, 6) if both else (0,)):
        p, R = weapon(v[k:k + 6])
        if fallen:
            Q, T = fall(fallen); heel = np.array([-2, 0, -23.0])
            p, R = Q @ p + heel - Q @ heel + T, Q @ R
        for bones, verts, tr, u, mat in wm.parts:
            out.mats["w" + mat] = wm.mats[mat]
            out.add(verts @ R.T + p, tr, u, "root", "w" + mat)
    return out


def picture(path, shots, frames):
    from PIL import Image
    only = os.environ.get("SETS", "").split(",") if os.environ.get("SETS") else None
    size, rows = 200, []
    for name, m, up, low, sets, use in shots:
        if os.environ.get("HERO") and name not in os.environ["HERO"].split(","):
            continue
        for s in sets:
            if only and s not in only:
                continue
            a = FIRST + SETS.index(s) * PER_SET
            q1, q2, hv = a + STAND + RUN, a + STAND + RUN + QUICK, a + STAND + RUN + QUICK * 2
            for pick in ([a, a + 10] + [q1 + i for i in (2, 3, 5, 6, 8, 15)] + [None], [q2 + i for i in (0, 3, 5, 6, 8, 15)] + [None] * 3, [hv + i for i in (0, 4, 6, 7, 8, 11, 14, 17)] + [None]):
                rows.append([(m, i, frames, WEAPON_OF[s], s == "dual") if i is not None else None for i in pick])
        if os.environ.get("ALSO"):
            rows.append([(m, i, frames, WEAPON_OF[sets[0]], False) for i in (1, 5, 8, 11, 16, 17, 23, 25, 33)])
    im = Image.new("RGB", (9 * size, len(rows) * size))
    for y, row in enumerate(rows):
        for x, c in enumerate(row):
            if c:
                mdl, i, fr, wn, both = c
                lg = 18 + i - 5 if 5 <= i < 17 else (3 if (i - FIRST) % PER_SET == 10 else 0)
                t = together(mdl, torso(mdl, *fr[i], "pic"), lg, fr[i], wn, both)
                im.paste(shot(t, size), (x * size, y * size))
    im.save(path)


def shot(t, size):
    """At a fixed scale, roughly from the game's camera."""
    q = t.pose({})
    keep = Model.preview
    t.add(np.array([(-32, -32, -14), (-32, -32, -14.01), (-32, -32.01, -14), (32, 32, 26), (32, 32, 26.01), (32, 32.01, 26)]), np.array([(0, 1, 2), (3, 4, 5)]), np.zeros((6, 2)), "root", t.order[0])
    return keep(t, 0, size, (48, float(os.environ.get("VIEW", 30))))


if __name__ == "__main__":
    main()
