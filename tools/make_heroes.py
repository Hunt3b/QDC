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
    pole = C @ np.array([-.55, y * .75, -.75])          # elbows go out, down and back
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


# ---------------------------------------------------------------------------
# The heroes themselves
# ---------------------------------------------------------------------------
def person(m, bulk):
    m.hands = {}
    for s, y in (("l", 1), ("r", -1)):
        m.hands[s] = np.array((2, y * 9.2 * bulk, -1.6))


# They are marines who came through the portals and can't get home. Under
# everything is the same issue suit: ribbed undersuit, plate, helmet, power
# pack. On top is what each has had to pick up here to stay alive.
def suit(m, b, plate, seed, under=("#0c0d0f", "#1e2024", "#33363c", "#4d5158"), lamp=("#ffb040", 9), visor=("#a84808", "#ff9a28", "#ffe09a"), heavy=1.0, stripe="#c8b890"):
    """The issue suit. plate: five colours, dark to light."""
    def hazard(rgb, g):                                      # a painted band, chipped by now
        n = rgb.shape[0]
        rng = np.random.default_rng(seed)
        chip = rng.random((n, n)) < .8
        band = np.zeros((n, n), bool); band[int(n * .40):int(n * .56), :] = True
        rgb[band & chip] = hexc(stripe) * .85
    m.mat("plate", "metal", list(plate), seed)
    m.mat("mark", "metal", list(plate), seed + 1, paint=hazard)
    m.mat("under", "scales", list(under), seed + 2)
    m.mat("glove", "cloth", ["#0c0a08", "#221d18", "#3b332a", "#564b3e"], seed + 3)
    m.mat("boot", "metal", ["#0b0b0c", "#1f1f22", "#38383d", "#56565e"], seed + 4)
    m.mat("belt", "cloth", ["#161009", "#382816", "#5a4326", "#7c6038"], seed + 5)
    m.mat("steel", "metal", ["#101114", "#2b2d33", "#4c4f58", "#777b86", "#b4b8c2"], seed + 6)
    m.mat("rubber", "plain", ["#060607", "#131316", "#25252a"], seed + 7)
    m.mat("lamp", "plain", [visor[0], visor[1], visor[2]], seed + 8, glow=lamp)
    m.mat("visor", "plain", [visor[0], visor[1], visor[2]], seed + 9, glow=(visor[1], 9))
    body(m, "under", "under", head="under", hands="glove", bulk=b)
    person(m, b)
    k = b * heavy
    # chest: breastplate in two halves, stomach plates, a collar the helmet sits in
    m.tube([(0, 0, 8.5, 5.9 * b), (0, 0, 12, 7.3 * k), (0, 0, 18, 7.6 * k), (0, 0, 20.4, 6.0 * b)], "chest", "plate", 8, flat=.82, up=(1, 0, 0))
    for y in (1, -1):
        m.box((4.6 * k, y * .5 if y > 0 else -5.4 * k, 11.5), (7.4 * k, 5.4 * k if y > 0 else -.5, 18.5), "chest", "plate", taper=.8)
    m.box((3.2 * b, -3.0 * b, 6.2), (5.2 * b, 3.0 * b, 8.8), "chest", "steel", taper=.9)
    m.box((3.4 * b, -2.5 * b, 3.0), (5.0 * b, 2.5 * b, 5.7), "chest", "steel", taper=.9)
    m.tube([(.2, 0, 19.6, 5.4), (.2, 0, 22.4, 4.9)], "chest", "steel", 10, cap=(False, False))
    # power pack
    m.box((-10.4 * k, -5.2 * k, 8.5), (-4.8 * k, 5.2 * k, 20.5), "chest", "steel", taper=.85)
    for z in (11.0, 13.4, 15.8):
        m.box((-11.0 * k, -2.6 * k, z), (-10.0 * k, 2.6 * k, z + 1.1), "chest", "lamp")
    for y in (1, -1):
        m.tube([(-7.6 * k, y * 4.0 * k, 19, 1.7), (-8.4 * k, y * 4.0 * k, 23.6, 1.7)], "chest", "rubber", 7)
        m.tube([(-7 * k, y * 4.6 * k, 9, .8), (-3, y * 7.4 * b, 5.5, .8), (3, y * 5.4 * b, 6.5, .8)], "chest", "rubber", 5)
    # belt and pouches
    m.tube([(0, 0, -.6, 5.5 * b), (0, 0, 1.9, 5.5 * b)], "hips", "belt", 10, flat=.78, up=(1, 0, 0), cap=(False, False))
    for y in (-3.6, 3.6):
        m.box((3.0 * b, y - 1.5, -2.6), (5.6 * b, y + 1.5, 1.4), "hips", "belt", taper=.9)
    m.box((3.8 * b, -1.2, -.4), (5.0 * b, 1.2, 2.0), "hips", "steel")
    for s, y in (("l", 1), ("r", -1)):
        m.tube([(.4, y * 9.1 * b, 8, 3.1 * heavy), (1.4, y * 9.2 * b, 1.4, 2.6 * heavy)], "fore" + s, "plate", 7)
        m.tube([(.2, y * 3.3, -1, 3.9 * heavy), (.3, y * 3.6, -8, 3.4 * heavy)], "leg" + s, "plate", 7)
        m.box((1.6, y * 3.6 - 2.1, -14.4), (4.9, y * 3.6 + 2.1, -9.8), "shin" + s, "steel", taper=.8)
        m.tube([(.6, y * 3.6, -13.6, 3.5 * heavy), (.6, y * 3.7, -21, 3.1 * heavy)], "shin" + s, "plate", 7)
        m.box((-3.0, y * 3.7 - 2.6, -24), (6.0, y * 3.7 + 2.6, -20.8), "shin" + s, "boot", taper=.78)


def pad(m, b, side, mat="mark", size=1.0, rim="steel"):
    """A shoulder plate."""
    y = 1 if side == "l" else -1
    m.ball((0, y * 9.9 * b, 19.0), (5.4 * size, 4.7 * size, 4.6 * size), "chest", mat, 5, 9)
    m.tube([(0, y * 10.6 * b, 15.6, 4.9 * size), (0, y * 10.9 * b, 14.6, 5.1 * size)], "chest", rim, 9, cap=(False, False))


def helmet(m, shape="round", mat="plate"):
    """slit, wide, goggles or dome: what the visor looks like."""
    m.ball((.2, 0, 27.4), (5.5, 4.9, 5.7), "head", mat, 8, 12)
    m.tube([(.4, 0, 21.8, 4.2), (.4, 0, 25, 5.2)], "head", "steel", 10)
    if shape == "wide":
        m.box((3.6, -3.9, 25.6), (6.2, 3.9, 28.8), "head", "visor", taper=.86)
        m.box((3.2, -4.6, 28.6), (6.8, 4.6, 30.0), "head", mat, taper=.9)
    if shape == "slit":
        m.box((4.2, -3.9, 27.2), (5.9, 3.9, 28.3), "head", "visor")
        m.box((4.2, -.6, 24.6), (5.9, .6, 27.4), "head", "visor")
    if shape in ("wide", "slit", "goggles"):                 # respirator
        m.box((3.8, -2.0, 21.6), (6.9, 2.0, 25.0), "head", "steel", taper=.75)
        for y in (1, -1):
            m.tube([(5.4, y * 1.9, 23, 1.3), (6.0, y * 4.4, 22.4, 1.3)], "head", "rubber", 7)
    for y in (1, -1):                                        # ears
        m.tube([(0, y * 4.4, 27, 2.0), (0, y * 5.8, 27, 1.7)], "head", "steel", 7)


def h_warden(m):
    """Heavy trooper. The left shoulder plate was lost; a shield does the job now."""
    b = 1.18
    suit(m, b, ["#12151b", "#2c343f", "#4a5768", "#717f92", "#b2bcc8"], 201, heavy=1.12)
    m.mat("fur", "bark", ["#241d16", "#4e4336", "#7d6d58", "#a8967a"], 212)
    m.mat("wood", "bark", ["#20140a", "#4a3018", "#74502c", "#94703f"], 213)
    m.mat("iron", "metal", ["#141210", "#3a342e", "#635a4e", "#8f8473"], 214)
    m.mat("bone", "plain", ["#4a3c28", "#8c7750", "#cdb88a", "#efe4c4"], 215)
    m.mat("cape", "cloth", ["#0c1228", "#1a274c", "#2c4074", "#4c6296"], 216)
    helmet(m, "wide")
    m.box((-4, -1.0, 31.4), (4.4, 1.0, 33.6), "head", "mark", taper=.8)                        # a ridge along the crown
    pad(m, b, "r", size=1.3)
    # the shield: planks and an iron rim, bolted where the plate was
    m.tube([(0, 12.0, 19.0, 8.4), (0, 14.2, 20.2, 8.0)], "chest", "wood", 12)
    m.tube([(0, 11.6, 18.8, 8.9), (0, 14.4, 20.3, 8.6)], "chest", "iron", 12, cap=(False, False))
    m.ball((0, 14.4, 20.3), (2.6, 1.9, 2.6), "chest", "iron", 5, 8)
    # what was the back of something that lived here
    m.ball((-2.6, -.6, 20.6), (6.4, 9.0, 2.7), "chest", "fur", 5, 11, lumps=.16)
    for y in (-4.5, -2.8, -1.2):                             # teeth off the same thing, on a cord
        m.tube([(7.8, y, 13.6 - abs(y + 3) * .3, .75), (8.8, y, 10.4, .05)], "chest", "bone", 5)
    m.box((4.8, -3.0, -13), (5.5, 3.0, 1), "hips", "cape", taper=1.0)                          # colours, cut from a banner
    m.box((-7.0, -4.5, -15), (-6.2, 4.5, 1), "hips", "cape", taper=1.0)
    for s in "lr":
        y = 1 if s == "l" else -1
        m.tube([(.3, y * 9.1 * b, 6.8, 4.0), (.7, y * 9.1 * b, 5.2, 4.0)], "fore" + s, "iron", 7, cap=(False, False))
        m.tube([(.9, y * 9.1 * b, 3.6, 3.8), (1.2, y * 9.1 * b, 2.2, 3.7)], "fore" + s, "iron", 7, cap=(False, False))
    return False


def cape(m, mat, wide, low, back=-6.0):
    rows = []
    for k in range(6):
        t = k / 5
        z = 20 + (low - 20) * t
        r = []
        n = 8
        for i in range(n):
            y = (i / (n - 1) * 2 - 1) * wide * (.8 + .45 * t)
            r.append((back - 4.5 * t - 1.2 * math.cos(i * 2.2) * t + abs(y / wide) * 2.4, y, z))
        rows.append(r)
    verts, uv, tris = [], [], []
    for side in (0, 1):
        for k, r in enumerate(rows):
            for i, p in enumerate(r):
                verts.append((p[0] - side * .4, p[1], p[2]))
                uv.append((i / 7, k / 5))
    for side in (0, 1):
        o = side * 48
        for k in range(5):
            for i in range(7):
                a, b, c, d = o + k * 8 + i, o + k * 8 + i + 1, o + k * 8 + i + 8, o + k * 8 + i + 9
                t = [(a, c, b), (b, c, d)]
                tris += t if side == 0 else [(x, z, y) for x, y, z in t]
    m.add(verts, tris, uv, "chest", mat)


def h_hexblade(m):
    """Assault marine. The right arm has been touched by something, and is growing."""
    b = 1.05
    suit(m, b, ["#1c0608", "#4a1012", "#7c2220", "#a84434", "#d88a6c"], 221, visor=("#a01804", "#ff5a18", "#ffd080"), lamp=("#ff6a20", 9), stripe="#1c1012")

    def scored(rgb, g):                                      # words, cut in with a knife, that glow
        rng = np.random.default_rng(7)
        n = rgb.shape[0]
        for cx in range(6, n - 6, 9):
            for _ in range(3):
                x, y0 = cx + int(rng.integers(-2, 3)), int(rng.integers(int(n * .3), int(n * .55)))
                L = int(rng.integers(3, 9))
                for q in range(L):
                    xx = x + (q if rng.random() < .5 else 0) // 2
                    rgb[y0 + q, xx:xx + 1] = hexc("#ff9040"); g[y0 + q, xx:xx + 1] = True
    m.mat("runes", "metal", ["#1c0608", "#4a1012", "#7c2220", "#a84434"], 232, paint=scored)
    m.mat("bone", "plain", ["#3c3024", "#84725a", "#c8b48e", "#eee2c2"], 233)
    m.mat("flesh", "scales", ["#1c0a0c", "#4c1c1e", "#7e3a34", "#aa6250"], 234)
    m.mat("rag", "cloth", ["#160608", "#3c0c0e", "#661614", "#8c2a22"], 235)
    m.mat("chain", "metal", ["#141416", "#38383e", "#66666e", "#9a9aa4"], 236)
    helmet(m, "slit")
    m.tube([(-4.4, 0, 27.5, 1.0), (-3.2, 0, 32.4, 1.3), (1.6, 0, 33.6, 1.1), (4.6, 0, 31.6, .5)], "head", "rag", 6)       # a strip of red for a crest
    pad(m, b, "l", mat="runes", size=1.08)
    # the other shoulder has burst its plate
    m.ball((0, -10.6, 19.4), (5.0, 4.6, 4.4), "chest", "flesh", 6, 9, lumps=.12)
    for dx, l, o in ((-3, 7, 0), (0, 10, 1.5), (3, 6.5, 0)):
        m.tube([(dx, -11.6, 21.6, 1.35), (dx * 1.8, -14.5 - o, 23 + l * .6, .8), (dx * 2.0, -15 - o, 21 + l, .05)], "chest", "bone", 6)
    m.tube([(.4, -9.1 * b, 8.4, 3.5), (1.4, -9.2 * b, 1.2, 2.9)], "forer", "flesh", 7)
    for z in (6.5, 3.6):
        m.tube([(-1, -11.4 * b, z, .9), (-4.4, -13.2 * b, z + 2.6, .05)], "forer", "bone", 5)
    m.tube([(5.8, 5.4, 18.5, .8), (7.6, 0, 13, .8), (5.4, -5.2, 7, .8)], "chest", "chain", 5)
    for y in (-3, 3):                                        # a torn half-skirt over the thigh plates
        m.tube([(-3.4, y, 1, 3.4), (-5.4, y * 1.3, -8, 3.4), (-6.4, y * 1.4, -14, 2.2)], "hips", "rag", 6, flat=.35, up=(1, 0, 0))
    m.ball((5.4, 5.0, -2.8), (2.0, 1.8, 2.3), "hips", "bone", 5, 7)                              # somebody's skull on the belt
    return False


def h_voidcaller(m):
    """Signals officer. The set on their back picks up something that isn't a radio station."""
    b = .97
    suit(m, b, ["#141020", "#312748", "#524274", "#7a68a0", "#b0a2cc"], 241, visor=("#7a30e0", "#b070ff", "#f0d8ff"), lamp=("#c890ff", 9), stripe="#c8b470")
    m.mat("robe", "cloth", ["#0e0a1a", "#22183a", "#3a2b5e", "#5a4884", "#8a78b0"], 252)
    m.mat("trim", "metal", GOLD, 253)
    m.mat("coil", "metal", ["#1c1008", "#4a2c18", "#7a5030", "#a87c54"], 254)
    m.mat("rune", "plain", ["#7a30e0", "#b070ff", "#f0d8ff"], 255, glow=("#d0a0ff", 9))
    m.mat("paper", "plain", ["#6a5838", "#a8925e", "#d8c890", "#f0e6bc"], 256)
    # a sealed dome, with light in it, and a hood over that
    m.ball((1.0, 0, 27.0), (5.2, 4.7, 5.0), "head", "visor", 7, 11)
    m.tube([(.4, 0, 21.8, 4.4), (.4, 0, 24.2, 5.3)], "head", "steel", 10)
    m.tube([(5.9, 0, 23.6, .5), (6.3, 0, 27, .55), (5.0, 0, 31, .5)], "head", "steel", 5)                   # bars over the glass
    for y in (1, -1):
        m.tube([(4.6, y * 3.0, 23.4, .5), (5.2, y * 3.0, 27, .55), (3.8, y * 2.6, 31, .5)], "head", "steel", 5)
    m.ball((-1.4, 0, 27.6), (6.0, 5.8, 6.6), "head", "robe", 7, 11)
    bn, v, t, u, mt = m.parts[-1]
    keep = [k for k in t if v[k].mean(0)[0] < 1.4 or v[k].mean(0)[2] > 32]
    m.parts[-1] = (bn, v, np.array(keep), u, mt)
    # the set: three coils standing up out of the pack
    for y, h in ((-4.2, 31), (0, 35), (4.2, 31)):
        m.tube([(-8.6, y, 19, 1.1), (-10.4, y * 1.5, h, .8)], "chest", "steel", 6)
        for q in (.35, .55, .75):
            z = 19 + (h - 19) * q
            m.tube([(-8.6 - 1.8 * q, y * (1 + .5 * q), z, 2.0), (-8.6 - 1.8 * q, y * (1 + .5 * q), z + 1.1, 2.0)], "chest", "coil", 8)
        m.ball((-10.5, y * 1.52, h + 1), 1.7, "chest", "rune", 5, 7)
    for s, y in (("l", 1), ("r", -1)):
        pad(m, b, s, mat="mark", size=.86, rim="trim")
        m.tube([(-7, y * 4.6, 12, .7), (-4, y * 10.4, 10, .7), (-1, y * 10.6, 5, .7)], "chest", "coil", 5)     # leads down to the hands
        m.tube([(.8, y * 9.2 * b, 5.0, 3.7), (1.0, y * 9.2 * b, 3.6, 3.7)], "fore" + s, "rune", 8, cap=(False, False))
    # the greatcoat: their own, with the hem let down in the local cloth
    m.tube([(0, 0, 3, 5.7), (0, 0, -6, 6.9), (0, 0, -14.5, 8.2), (0, 0, -19, 8.8)], "hips", "robe", 12, flat=.85, up=(1, 0, 0), cap=(False, False))
    m.tube([(0, 0, -19.4, 9.0), (0, 0, -17.8, 8.8)], "hips", "trim", 12, flat=.85, up=(1, 0, 0), cap=(False, False))
    m.box((5.3, -2.0, -15), (7.4, 2.0, 1), "hips", "under")
    m.tube([(.6, 0, 18.4, 7.7), (.4, 0, 20.8, 6.2)], "chest", "robe", 11, flat=.86, up=(1, 0, 0), cap=(False, False))
    m.box((-3, 5.4, -6), (2.4, 8.0, 1), "hips", "belt")                                         # a book that was not issued
    m.box((-2.7, 5.9, -5.8), (2.7, 7.6, .8), "hips", "paper")
    m.box((6.6, 1.6, 12), (7.8, 3.2, 16.4), "chest", "paper")                                    # and pages of it, pinned on
    m.box((6.6, -4.2, 10.6), (7.7, -2.4, 15), "chest", "paper")
    return True


def h_stalker(m):
    """Recon. The hood and the netting are home-made, out of whatever grows here."""
    b = .95
    suit(m, b, ["#14130a", "#34321e", "#565332", "#7c784e", "#aaa47c"], 261, visor=("#18a050", "#50ff90", "#d0ffe0"), lamp=("#70ffa0", 9), stripe="#20240f", heavy=.94)
    m.mat("green", "cloth", ["#0c1008", "#242c14", "#404c22", "#626e36", "#8c9456"], 272)
    m.mat("leaf", "bark", ["#14160a", "#383a1a", "#5e5c2c", "#8a8248"], 273)
    m.mat("net", "bark", ["#0c0e06", "#242812", "#3e4420", "#5a6030", "#7c804a"], 276)
    m.mat("glow", "plain", ["#30c0ff", "#b0f0ff"], 274, glow=("#90d8ff", 9))
    m.mat("hide", "bark", ["#1a1008", "#402914", "#684828", "#8c6a42"], 275)
    helmet(m, "goggles")
    for y, r, l in ((1.9, 1.5, 6.6), (-2.0, 2.0, 8.0)):      # one ordinary lens and one very good one
        m.tube([(3.6, y, 27.6, r), (l - .4, y, 27.6, r)], "head", "rubber", 8)
        m.tube([(l - .5, y, 27.6, r * .8), (l, y, 27.6, r * .8)], "head", "visor", 8)
    m.ball((-1.0, 0, 27.8), (6.2, 5.7, 6.3), "head", "net", 7, 11, lumps=.07)
    bn, v, t, u, mt = m.parts[-1]
    keep = [k for k in t if v[k].mean(0)[0] < 1.8 or v[k].mean(0)[2] > 32]
    m.parts[-1] = (bn, v, np.array(keep), u, mt)
    m.tube([(0, 0, 15.2, 8.8), (0, 0, 21.8, 5.4)], "chest", "green", 11, flat=.84, up=(1, 0, 0), cap=(False, False))
    rng = np.random.default_rng(9)
    m.tube([(-5, 0, 31.5, 3.6), (-9.5, 0, 31.5, 2.0), (-12.5, 0, 28.5, .3)], "head", "net", 7)
    for i in range(12):                                      # leaves tied into the hood
        a, z = rng.uniform(.9, math.tau - .9), rng.uniform(28.5, 32)
        k = math.sqrt(max(.1, 1 - ((z - 27.8) / 6.6) ** 2))
        x, y = math.cos(a) * 6.3 * k - 1, math.sin(a) * 5.9 * k
        m.tube([(x * .9, y * .9, z + .8, 1.0), (x * 1.12, y * 1.12, z - .6, 1.2), (x * 1.3 - .8, y * 1.35, z - rng.uniform(3, 5), .15)], "head", "leaf" if i % 2 else "green", 4)
    for i in range(22):                                      # strips of it hanging all round
        a = rng.uniform(.7, math.tau - .7)
        x, y, z = math.cos(a) * 7.2, math.sin(a) * 9.0, rng.uniform(13, 20.5)
        k = 1.0 + (21 - z) * .03
        m.tube([(x * .8, y * .8, z + 1, 1.0), (x * k, y * k, z - 1.5, 1.1), (x * k * 1.12, y * k * 1.12, z - rng.uniform(5, 9), .2)], "chest", "leaf" if i % 3 else "green", 4)
    pad(m, b, "r", size=.92)
    m.tube([(-9, -3.6, 18, .5), (-10.5, -4.6, 33, .3), (-13, -4.9, 43, .15)], "chest", "steel", 5)              # aerial
    m.tube([(6.6, 5.4, 18.5, 1.0), (7.9, 0, 12.5, 1.0), (5.2, -5.2, 6, 1.0)], "chest", "belt", 5)
    for k in range(5):                                       # bolts across the chest
        t = (k + .5) / 5
        x, y, z = 7.4 + 1.0 * math.sin(t * math.pi), 5.0 - 9.6 * t, 17.8 - 11.4 * t
        m.tube([(x, y, z - 1.5, .55), (x + .3, y, z + 1.6, .55)], "chest", "steel", 5)
        m.ball((x + .3, y, z + 2.0), .7, "chest", "glow", 4, 5)
    m.box((-2, -7.4, -9), (2.4, -4.8, -1), "legr", "belt")
    m.tube([(.4, 8.7, 7.4, 3.3), (.9, 8.7, 3, 3.1)], "forel", "hide", 7, cap=(False, False))
    m.tube([(.6, 3.6, -14.5, 3.7), (.6, 3.7, -18.5, 3.5)], "shinl", "hide", 7, cap=(False, False))
    return False


def h_wanderer(m):
    """Before the shrines: a marine with no orders, no helmet and half a suit."""
    b = 1.0
    suit(m, b, ["#17130d", "#3a3122", "#5d5038", "#857452", "#b4a27a"], 281, stripe="#8a3020")
    m.mat("skin", "plain", mm.SKIN, 292)
    m.mat("face", "plain", mm.SKIN, 293, paint=lambda rgb, g: (face(rgb, g), rgb.__setitem__((slice(38, 60), slice(20, 45)), rgb[38:60, 20:45] * .72)))
    m.mat("hair", "bark", ["#140d08", "#2e2016", "#483424"], 294)
    m.mat("hood", "cloth", ["#1c1812", "#3c3428", "#5e5442", "#82765e"], 295)
    m.ball((.9, 0, 26.6), (4.3, 3.8, 5.0), "head", "face", 8, 12)
    m.tube([(5.0, 0, 27, .9), (5.9, 0, 25.4, .9)], "head", "skin", 5)
    m.ball((-.4, 0, 28.2), (4.5, 4.1, 4.3), "head", "hair", 6, 10)
    pad(m, b, "l", size=.95)
    m.tube([(0, 0, 17.6, 7.0), (0, 0, 22.6, 4.8)], "chest", "hood", 10, flat=.86, up=(1, 0, 0), cap=(False, False))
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
          "// Hips come down this much in the wide stances (right foot forward, left foot forward, low), robed or not", ]
    L.append("float ha_drop[8] = {" + ", ".join(num(x) for x in drops) + "};")
    for nm, arr in (("ha_org", org), ("ha_fwd", fwd), ("ha_left", left)):
        L.append(f"vector {nm}[{len(arr)}] = {{")
        for i in range(0, len(arr), 6):
            L.append("\t" + ", ".join("'" + " ".join(num(x) for x in p) + "'" for p in arr[i:i + 6]) + ("," if i + 6 < len(arr) else ""))
        L.append("};")
    open(TABLE, "w").write("\n".join(L) + "\n")


def main():
    pic = sys.argv[2] if sys.argv[1:2] == ["-p"] else None
    frames = all_frames()
    drops, shots = [0] * 8, []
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
