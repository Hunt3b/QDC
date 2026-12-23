#!/usr/bin/env python3
"""Make the voices of the Flesh Temple: tools/voices/*.ogg

    python3 tools/make_voices.py <folder with kokoro-v1.0.onnx and voices-v1.0.bin> [name ...]

You only need this to change what they say: the finished clips are in
tools/voices, and make_music.py mixes them into the level's track.

No real person is in these. A speech synthesiser (Kokoro, Apache licence, from
github.com/thewh1teagle/kokoro-onnx) reads each line calmly. The voice is then
taken apart into pitch, throat and breath (the WORLD vocoder) and put back
together screaming: pitch forced up and cracking, vowels dragged out, the
throat pushed open, breath and a torn sub-octave added.

Needs: pip install kokoro-onnx pyworld numpy scipy, and ffmpeg.
"""
import os
import subprocess
import sys

import numpy as np
import pyworld as pw
from scipy.signal import butter, resample_poly, sosfilt

SR = 32000
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "voices")
STEP = 5.0        # milliseconds per frame

# name: voice, line, pitch (x), how long the vowel after the last | is dragged (x), strain 0-1, throat size (x)
# Write "No", not "Nooo": the dragging does the rest.
LINES = {
    "m_ohgod": ("am_michael", "Oh God!|No!", 2.5, 24, .85, .97),
    "m_ohgod2": ("am_fenrir", "Oh God. Oh God,|no!", 2.7, 11, 1.0, .94),
    "m_killme": ("am_onyx", "Kill me. Please.|Just kill me!", 2.0, 4, .7, .96),
    "m_stop": ("bm_george", "Make it stop!|Make it stop!", 2.4, 5, .9, .95),
    "m_no": ("am_adam", "No! No!|No!|No!", 2.7, 14, 1.0, .95),
    "m_hurts": ("am_puck", "It hurts!|God, it hurts!", 2.4, 4, .85, .96),
    "m_letdie": ("am_michael", "Let me die.|Let me die.", 1.3, 3, .45, .95),
    "w_ohgod": ("af_heart", "Oh my God!|No!", 2.1, 18, .8, 1.0),
    "w_please": ("af_sarah", "Please! Please,|no more!", 2.0, 5, .75, 1.0),
    "w_help": ("bf_emma", "Help me!|Somebody help me!", 2.1, 5, .8, 1.0),
    "w_skin": ("af_nicole", "My skin.|Where is my skin?", 1.1, 2, .3, 1.0),
    "w_no": ("af_kore", "No! Don't!|No!", 2.3, 11, .9, 1.0),
    "w_kill": ("bf_isabella", "Kill me!|Please, kill me!", 1.9, 4, .75, 1.0),
}


def smooth(x, k):
    return np.convolve(np.pad(x, k, mode="edge"), np.ones(2 * k + 1) / (2 * k + 1), "valid")


def torture(x, sr, pitch, drag, strain, throat, rng):
    x = x.astype(np.float64)
    f0, t = pw.harvest(x, sr, f0_floor=60, f0_ceil=500, frame_period=STEP)
    sp, ap = pw.cheaptrick(x, f0, t, sr), pw.d4c(x, f0, t, sr)
    power = np.sqrt(sp.sum(1)); power /= power.max()
    voiced = f0 > 0
    n = len(f0)

    # Every vowel is dragged a little and the last one a lot: walk through the
    # frames slowly where the voice is loud and steady.
    runs, i = [], 0
    while i < n:
        if voiced[i]:
            j = i
            while j < n and voiced[j]:
                j += 1
            if j - i > 12:
                runs.append((i, j))
            i = j
        else:
            i += 1
    slow = np.ones(n)
    for k, (a, b) in enumerate(runs):
        at = a + np.argmax(smooth(power[a:b], 4) * np.linspace(.6, 1.1, b - a))       # its loudest moment
        m, w = at, min(14, (b - a) * .22)
        amount = drag if k == len(runs) - 1 else 1 + (drag - 1) * .1
        slow[a:b] += (amount - 1) * np.exp(-((np.arange(a, b) - m) / w) ** 2)
    pos = np.interp(np.arange(0, slow.sum()), np.cumsum(slow), np.arange(n))
    N = len(pos)
    # Held notes are never still: wander about in the sound.
    pos = np.clip(pos + smooth(rng.normal(0, 5, N), 6) * np.interp(pos, np.arange(n), (slow > 1.5) * 1.0), 0, n - 1)
    lo = pos.astype(int); hi = np.minimum(lo + 1, n - 1); fr = (pos - lo)[:, None]
    v = voiced[np.round(pos).astype(int)]
    base = np.median(f0[voiced])
    f = np.where(v, np.interp(pos, np.arange(n)[voiced], f0[voiced]), 0)
    S = np.exp(np.log(sp[lo] + 1e-16) * (1 - fr) + np.log(sp[hi] + 1e-16) * fr)
    A = ap[lo] * (1 - fr) + ap[hi] * fr

    # Pitch: forced up, higher where it is loudest, falling apart at the end
    u = np.linspace(0, 1, N)
    loud = smooth(np.interp(pos, np.arange(n), power), 8); loud /= loud.max()
    lift = pitch * (.82 + .34 * loud) * np.interp(u, [0, .1, .8, 1], [.9, 1, 1.02, .72])
    f = (base + (f - base) * 1.3) * lift * (f > 0)
    f *= 1 + .028 * np.sin(2 * np.pi * np.cumsum(rng.uniform(5, 7.5, N)) * STEP / 1000) * loud
    f *= 1 + smooth(rng.normal(0, .05 * strain + .01, N), 2)
    crack = np.clip(smooth((rng.random(N) < .010 * strain) * 1.0, 9) * 24, 0, 1)    # the voice breaking
    f *= 1 + rng.choice([-.35, .3, .4]) * smooth(crack, 2)
    f = np.where(v, np.clip(f, 55, 1000), 0)

    # Throat: wider open, and shouting puts the energy up at 1 to 4 kHz
    bins = np.arange(S.shape[1]); hz = bins * sr / 2 / (S.shape[1] - 1)
    S = np.array([np.interp(bins / throat, bins, s) for s in S])
    shout = 10 ** ((strain * 13 * np.exp(-((np.log2(hz + 1) - np.log2(2300)) / 1.0) ** 2) - strain * 5 * (hz < 350)) / 10)
    S = S * (1 + (shout - 1) * loud[:, None])
    A = np.clip(A + strain * .42 * loud[:, None] * np.clip(hz / 3500, 0, 1), 1e-3, 1 - 1e-3)
    y = pw.synthesize(f, S.copy(order="C"), A.copy(order="C"), sr, STEP)

    # A second voice an octave down, torn in and out: the rattle in the throat
    y2 = pw.synthesize(f / 2, S.copy(order="C"), A.copy(order="C"), sr, STEP)
    k = min(len(y), len(y2))
    rip = np.interp(np.arange(k), np.linspace(0, k, N // 14 + 2), rng.uniform(0, 1, N // 14 + 2)) ** 1.5
    y = y[:k] + strain * .75 * rip * y2[:k]
    e = np.sqrt(np.interp(np.arange(k), np.linspace(0, k, N), smooth(np.interp(np.arange(N), np.arange(N), np.sqrt((S.sum(1)))), 5)) + 1e-9)
    y = y / (e / e.max()) ** .7                                                    # nobody in agony trails off quietly
    y = y / np.abs(y).max()
    y = np.tanh(y * (1.5 + 3.5 * strain)) / np.tanh(1.5 + 3.5 * strain)
    y = sosfilt(butter(2, [150, 9000], "band", fs=sr, output="sos"), y)
    edge = int(.03 * sr); tail = int(.25 * sr)
    y[:edge] *= np.linspace(0, 1, edge); y[-tail:] *= np.linspace(1, 0, tail) ** 1.5
    return y / np.abs(y).max() * .9


def main():
    from kokoro_onnx import Kokoro
    src, only = sys.argv[1], sys.argv[2:]
    os.makedirs(OUT, exist_ok=True)
    k = Kokoro(os.path.join(src, "kokoro-v1.0.onnx"), os.path.join(src, "voices-v1.0.bin"))
    for i, (name, (voice, line, *how)) in enumerate(LINES.items()):
        if only and name not in only:
            continue
        rng = np.random.default_rng(100 + i)
        parts = line.split("|")
        y = np.zeros(0)
        for j, part in enumerate(parts):
            x, sr = k.create(part, voice=voice, speed=.92, lang="en-gb" if voice[0] == "b" else "en-us")
            pitch, drag, strain, throat = how
            last = j == len(parts) - 1
            z = torture(x, sr, pitch * (1.08 if last else .92 + .08 * j), drag if last else 1.6, strain, throat, rng)
            y = np.concatenate([y, z * (1 if last else .8), np.zeros(0 if last else int(sr * rng.uniform(.03, .22)))])
        y = resample_poly(y, SR // 1000, sr // 1000)
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "5",
                        os.path.join(OUT, name + ".ogg")], input=y.astype("<f4").tobytes(), check=True)
        print(f"  {name}: {len(y) / SR:.1f} s   {line}")


if __name__ == "__main__":
    main()
