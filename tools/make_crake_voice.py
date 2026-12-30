#!/usr/bin/env python3
"""Doctor Crake's voice: qdc/sound/qdc/crake_*.ogg

    python3 tools/make_crake_voice.py <folder with kokoro-v1.0.onnx and voices-v1.0.bin> [name ...]

Only needed to change what he says. No real person is in it: a speech synthesiser (Kokoro,
Apache licence, github.com/thewh1teagle/kokoro-onnx) reads the line, and while he is mad the
WORLD vocoder makes the voice higher, wilder and thinner. The words are also in
src/ssqc/crake.qc and src/csqc/crake.qc: keep them the same.

Needs: pip install kokoro-onnx pyworld numpy scipy, and ffmpeg.
"""
import os
import subprocess
import sys

import numpy as np
import pyworld as pw

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "qdc", "sound", "qdc")
# name: line, how mad (0 = himself again), speed
LINES = {
    "s1": ("Eleven years! Eleven years, they wrote to me, about the smell!", .8, 1.12),
    "s2": ("Well, now look at him! Come on! Come down! One more! Just one!", 1, 1.12),
    "s3": ("It's alive.", .3, .8),
    "s4": ("It's alive! It's alive!", 1.25, .85),
    "r0": ("It's alive! Did I say? It's alive!", 1.1, 1.1),
    "r1": ("They laughed at me in Emberley! They'll laugh differently now!", 1, 1.15),
    "r2": ("Careful, he's delicate! He's mostly thread!", .9, 1.15),
    "r3": ("Do you know how long it takes, to match a pair of knees?", .9, 1.15),
    "r4": ("Hit them with the other one! The other one!", 1.1, 1.15),
    "r5": ("The stitching holds! I said it would hold!", 1, 1.15),
    "r6": ("I haven't slept since the harvest! I don't know which harvest!", 1, 1.2),
    "r7": ("Somebody write this down! Somebody write this down!", 1.1, 1.15),
    "r8": ("Oh, he's cross! Look at him! He's got my temper!", 1, 1.12),
    "l1": ("The arm! That was the good arm!", 1.1, 1.1),
    "l2": ("Mind the brain! I only had the one!", 1.1, 1.1),
    "l3": ("It doesn't need arms! Arms are a fashion!", 1, 1.1),
    "l4": ("Hop, my darling! Hop!", 1.2, 1),
    "h0": ("Ow! Not the head! I'm still using it!", .9, 1.1),
    "h1": ("Oh, look. Birds.", .4, .85),
    "h2": ("You have struck a doctor!", 1, 1),
    "h3": ("Nurse! Nurse! I sacked the nurse.", .8, 1),
    "h4": ("Seven. The answer is seven.", .4, .85),
    "c1": ("More! He wants more!", 1.2, 1),
    "c2": ("Yes! Look at his little face!", 1.2, 1.05),
    "b1": ("Back again? He's kept you a place!", .9, 1.1),
    "e0": ("Ow. Where am I? Why is it raining? Why am I holding a spanner?", 0, .95),
    "e1": ("There was a letter. A black seal, and no name on it. I opened it, and after that, there was only the sewing.", 0, 1.03),
    "e2": ("That was a curse, that was. Eleven years of it! I'm a tooth doctor!", 0, 1.03),
    "e3": ("Here. All of this was for him. Take it, please. I don't want to know what it does.", 0, 1.02),
    "e4": ("I'm going to go downstairs, and be sorry for a while.", 0, .95),
    "d0": ("If you have any trouble with your teeth, I'm very good. I was very good.", 0, 1),
    "d1": ("Is that ear one of mine? No. No, don't tell me.", 0, 1),
}


def rave(x, sr, mad):
    x = x.astype(np.float64)
    f0, t = pw.harvest(x, sr, f0_floor=60, f0_ceil=500)
    sp, ap = pw.cheaptrick(x, f0, t, sr), pw.d4c(x, f0, t, sr)
    on = f0 > 0
    mid = np.exp(np.log(f0[on]).mean())
    # Up, and further up and down than anybody sane would go, with a shake in it
    rng = np.random.default_rng(5)
    shake = 1 + .03 * mad * np.sin(np.arange(len(f0)) * .005 * 2 * np.pi * 7.5) + .02 * mad * rng.normal(size=len(f0))
    f1 = np.where(on, mid * (1 + .55 * mad) * (np.maximum(f0, 1) / mid) ** (1 + .7 * mad) * shake, 0)
    f1 = np.where(on, np.clip(f1, 70, 620), 0)
    k = 1 + .09 * mad                                      # a smaller throat
    src = np.arange(sp.shape[1]) / k
    sp = np.exp(np.array([np.interp(src, np.arange(sp.shape[1]), np.log(r + 1e-16)) for r in sp]))
    y = pw.synthesize(f1, sp.copy(order="C"), np.clip(ap + .06 * mad, 0, 1), sr)
    return np.tanh(y / np.abs(y).max() * (1.2 + mad))


def main():
    from kokoro_onnx import Kokoro
    d = sys.argv[1]
    k = Kokoro(os.path.join(d, "kokoro-v1.0.onnx"), os.path.join(d, "voices-v1.0.bin"))
    for name, (line, mad, speed) in LINES.items():
        if len(sys.argv) > 2 and name not in sys.argv[2:]:
            continue
        x, sr = k.create(line, voice="bm_george", speed=speed, lang="en-gb")
        y = rave(x, sr, mad) if mad else x
        y = np.concatenate([y / np.abs(y).max() * .92, np.zeros(sr // 20)])
        out = os.path.join(OUT, f"crake_{name}.ogg")
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(sr), "-ac", "1", "-i", "-", "-af", "highpass=f=90,acompressor=threshold=0.2:ratio=3:makeup=1.6,alimiter=limit=0.95", "-c:a", "libvorbis", "-q:a", "3", out], input=y.astype(np.float32).tobytes(), check=True)
        print(f"  crake_{name}: {len(y) / sr:.1f} s")


if __name__ == "__main__":
    main()
