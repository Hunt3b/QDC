#!/usr/bin/env python3
"""The whispers of the last level, written to qdc/sound/qdc/whisper1-4.ogg.

Breath with no voice in it: three layers of nonsense syllables, one of them
close to the ear, and somewhere inside it one line from tools/voices, slowed
down and pushed back. The game plays one when the madness takes hold.
"""
import os
import subprocess

import numpy as np

from make_music import SR, band, said, whisper

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "qdc", "sound", "qdc")


def main():
    os.makedirs(OUT, exist_ok=True)
    for i, (line, slower) in enumerate((("w_help", 1.5), ("m_letdie", 1.7), ("w_skin", 1.6), ("m_killme", 1.8))):
        rng = np.random.default_rng(900 + i)
        n = int(5.5 * SR)
        x = np.zeros(n)
        for k, (at, dur, gain) in enumerate(((0.0, 2.6, 0.5), (1.1, 3.2, 1.0), (2.6, 2.6, 0.6))):
            w = whisper(rng, dur)
            a = int(at * SR)
            x[a:a + len(w)] += w[:n - a] * gain
        v = band(said(line, slower), 250, 2400)
        v = v / np.abs(v).max() * 0.35
        a = int(1.4 * SR)
        v = v[:n - a]
        x[a:a + len(v)] += v
        t = np.arange(int(2.2 * SR)) / SR                       # a long stone room
        ir = band(rng.normal(0, 1, len(t)) * np.exp(-3.2 * t), 200, 4200)
        ir /= np.sqrt((ir ** 2).sum())
        m = n + len(t)
        x = np.fft.irfft(np.fft.rfft(x, m) * (1 + 0.8 * np.fft.rfft(ir, m)), m)
        x *= np.minimum(1, (m - np.arange(m)) / SR)
        x = x / np.abs(x).max() * 0.8
        path = os.path.join(OUT, f"whisper{i + 1}.ogg")
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", "1", "-i", "-",
                        "-c:a", "libvorbis", "-q:a", "2", path], input=(x * 32000).astype("<i2").tobytes(), check=True)
        print("wrote", path)


if __name__ == "__main__":
    main()
