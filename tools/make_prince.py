#!/usr/bin/env python3
"""The song of the Brave Prince of Mirkwood, sung by himself: qdc/sound/qdc/prince.ogg

    python3 tools/make_prince.py <folder with model.onnx, tok.json and the voices> [voice]

Only needed to change the song: the finished one is in qdc/sound/qdc.

The words and the tune are QDC's own. Nobody real is singing. A speech synthesiser
(Kokoro, Apache licence; the "timestamped" export from huggingface.co/onnx-community,
its tokenizer.json saved as tok.json) says each line and tells us when it says each
sound. The voice is taken apart into pitch, throat and breath (the WORLD vocoder) and
put back together on the notes: every vowel begins on its beat and lasts until the next
one is due, and the consonants keep their own length. The band is make_music.py's.

Needs: pip install onnxruntime pyworld numpy scipy, and ffmpeg.
"""
import json
import multiprocessing
import os
import subprocess
import sys

import numpy as np
import onnxruntime
import pyworld as pw
from scipy.signal import fftconvolve, resample_poly

import make_music as mm

SR = mm.SR
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "qdc", "sound", "qdc", "prince.ogg")
E8 = 0.232                 # seconds to an eighth: a jig, at a walk
VOWELS = set("AIOQWYaeiouæɑɒɔəɛɜɪʊʌᵻ") | {"ː"}
VOICED = VOWELS | set("bdɡvðzʒʤmnŋlɹjw")
MS = 5.0
HIM = "bm_fable"

# Each line: where its first syllable falls (in eighths; the beats are 0, 3, 6 and 9), what he
# sings, how it sounds (a dot between syllables of one word), and the notes.
# The comment says what the words are. Two bars of 6/8 to a line, and the band answers every second one.
A = "57 57 62 62 60 59 57 55 57 57 59 57"
B = "57 57 62 62 60 59 57 55 53 55 52 50"
C = "50 52 53 53 55 57 57 59 60 60 59 57"
D = "57 59 60 59 57 55 57 55 53 52 52 50"
CH1 = "57 62 60 62 64 60 62 60 59 57"
CH2 = "60 60 59 57 57 55 57 55 53 52"
CH3 = "57 62 60 62 64 64 60 62 60 59 57"
VERSES = [
    # I'm the brave Prince of Mirkwood, you've heard of my name,
    # And if nobody's told you, then that is a shame!
    # I have wrestled a dragon, I've beaten a bear,
    # And I never once ruffled my beautiful hair!
    [(-2, "Im ðə bɹˈAv pɹˈɪns ɒv mˈɜːk.wʊd, juːv hˈɜːd ɒv mI nˈAm.", A),
     (-2, "and ɪf nˈQ.bə.diz tˈQld juː, ðɛn ðˈat ɪz ə ʃˈAm!", B),
     (-2, "I hav ɹˈɛ.səld ə dɹˈa.ɡən, Iv bˈiː.tən ə bˈeə.", C),
     (-2, "and I nˈɛ.və wʌns ɹˈʌ.fəld mI bjˈuː.tɪ.fəl hˈeə!", D)],
    # There were ninety-nine spiders, as big as a cow,
    # And they fainted with love when I gave them a bow.
    # I would tell you I fought them, but why should I lie?
    # They just looked at my cheekbones and started to cry.
    [(-2, "ðeə wɜː nˈIn.ti nIn spˈI.dəz, az bˈɪɡ az ə kˈW.", A),
     (-2, "and ðA fˈAn.tɪd wɪð lˈʌv wɛn I ɡˈAv ðɛm ə bˈW.", B),
     (-2, "I wʊd tˈɛl juː I fˈɔːt ðɛm, bʌt wˈI ʃʊd I lˈI?", C),
     (-2, "ðA ʤʌst lˈʊkt at mI ʧˈiːk.bQnz and stˈɑː.tɪd tə kɹˈI.", D)],
    # Now the trolls in the mountains all tremble with fear,
    # When they hear my sweet voice coming merrily near.
    # If I run, it's not fleeing, I'll have you all know:
    # It's a very brave charge where the monsters don't go!
    [(-2, "nW ðə tɹˈQlz ɪn ðə mˈWn.tɪnz ɔːl tɹˈɛm.bəl wɪð fˈiə.", A),
     (-2, "wɛn ðA hˈiə mI swiːt vˈYs kʌ.mɪŋ mˈɛ.ɹɪ.li nˈiə.", B),
     (-2, "ɪf I ɹˈʌn, ɪts nɒt flˈiː.ɪŋ, Il hˈav juː ɔːl nˈQ:", C),
     (-2, "ɪts ə vˈɛ.ɹi bɹAv ʧˈɑːʤ weə ðə mˈɒn.stəz dQnt ɡˈQ!", D)],
]
HEY = [  # Sing hey for the Prince! Sing ho for the Prince!  /  Nobody braver before him or since!
    (-1, "sɪŋ hˈA fɔː ðə pɹˈɪns! _ sɪŋ hˈQ fɔː ðə pɹˈɪns!", CH1),
    (0, "nˈQ.bə.di bɹˈA.və bɪ.fˈɔː hɪm ɔː sˈɪns!", CH2)]
CHORUS = HEY + [
    # His chin is like marble, his teeth are like pearls,
    # And he's worshipped by pheasants and hedgehogs and squirrels!
    (-1, "hɪz ʧˈɪn ɪz lIk mˈɑː.bəl, hɪz tˈiːθ ɑː lIk pˈɜːlz.", CH3),
    (-2, "and hiːz wˈɜː.ʃɪpt bI fˈɛ.zənts and hˈɛʤ.hɒɡz and skwˈɜːlz!", D)]
LAST = HEY + [
    # His sword's never been out, it is stuck in the sheath,
    # But just look at his boots, and his hair, and his teeth!
    (-2, "hɪz sɔːdz nˈɛ.və biːn ˈWt, ɪt ɪz stˈʌk ɪn ðə ʃˈiːθ.", "57 57 62 60 62 64 64 60 62 60 59 57"),
    (-2, "bʌt ʤʌst lˈʊk at hɪz bˈuːts, and hɪz hˈeə, and hɪz tˈiːθ!", D)]
CHORDS = {"Dm": (38, 45, 50, 53, 57), "G": (43, 50, 55, 59, 62), "C": (36, 48, 52, 55, 60), "F": (41, 48, 53, 57, 60), "Am": (45, 52, 57, 60, 64)}
VERSE_CH = ["Dm G Dm Am", "Dm G Dm Dm", "Dm F C Am", "C G Dm Dm"]
CHOR_CH = ["Dm C G Dm", "F F Dm Am", "Dm C G Dm", "C G Dm Dm"]


class Voice:
    def __init__(self, folder, name):
        so = onnxruntime.SessionOptions(); so.intra_op_num_threads = 1
        self.net = onnxruntime.InferenceSession(os.path.join(folder, "model.onnx"), so)
        self.ids = json.load(open(os.path.join(folder, "tok.json")))["model"]["vocab"]
        self.style = np.fromfile(os.path.join(folder, name + ".bin"), np.float32).reshape(-1, 1, 256)

    def say(self, line, speed=.82):
        """The line said, taken apart, and (first frame, last frame) of every syllable's vowel."""
        text, nuclei = "", []
        for word in line.replace("_ ", "").split(" "):
            for syl in word.split("."):
                if syl in ("", ","):
                    text += syl
                    continue
                k = [i for i, c in enumerate(syl) if c in VOWELS]
                if k:
                    nuclei.append((len(text) + k[0], len(text) + k[-1]))
                text += syl
            text += " "
        text = text.rstrip()
        if line.rstrip()[-1] == "." and text[-1] != ".":
            text += "."
        toks = [self.ids[c] for c in text]
        wav, dur = self.net.run(None, dict(input_ids=np.array([[0] + toks + [0]], np.int64),
                                           style=self.style[min(len(toks), len(self.style) - 1)], speed=np.array([speed], np.float32)))
        x, dur = wav[0].astype(np.float64), dur[0]
        edge = np.concatenate([[0], np.cumsum(dur)]) * (len(x) / dur.sum()) / 24000 * 1000 / MS
        f0, t = pw.harvest(x, 24000, f0_floor=60, f0_ceil=400, frame_period=MS)
        f0 = pw.stonemask(x, f0, t, 24000)
        sp, ap = pw.cheaptrick(x, f0, t, 24000), pw.d4c(x, f0, t, 24000)
        kind = np.zeros(len(f0))                                          # 1 where the sound has a voice in it
        for i, c in enumerate(text):
            kind[int(edge[i + 1]):int(edge[i + 2])] = c in VOICED
        return text, sp, ap, f0, kind, [(edge[a + 1], edge[b + 2]) for a, b in nuclei], edge


def sing(voice, line, first, notes, rng, shift=0, shake=1.0, free=False):
    """The line on its notes. Returns the sound and how long before beat 0 it begins."""
    notes = [int(n) + shift for n in notes.split()]
    text, sp, ap, f0, kind, nuc, edge = voice.say(line)
    # Which eighth each syllable falls on
    at, p = [], first
    for tok in line.replace(".", " ").split():
        if tok == "_":
            p += 1                                # hold the one before
        elif any(c in VOWELS for c in tok):
            at.append(p); p += 1
    assert len(at) == len(notes) == len(nuc), (text, len(at), len(notes), len(nuc))
    lead = .35 - first * E8                       # seconds before beat 0
    total = lead + (at[-1] + 4.4) * E8 + .5
    n = int(total * 1000 / MS)
    fr = lambda eighth: (lead + eighth * E8) * 1000 / MS
    # Where in the speech each moment of the song is found
    here, there = [], []
    start = nuc[0][0] - edge[1]
    here += [fr(at[0]) - min(start, 50)]; there += [nuc[0][0] - min(start, 50)]
    ends = []
    for i, (a, b) in enumerate(nuc):
        t0 = fr(at[i])
        if i + 1 < len(nuc):
            t1 = fr(at[i + 1])
            gap = nuc[i + 1][0] - b               # the consonants after it
            gap_t = min(gap, .46 * (t1 - t0), 34)
            end = t1 - gap_t
        else:
            end = t0 + (3.1 if line[-1] in "!?:" else 2.4) * E8 * 1000 / MS if free else t0 + .82 * E8 * 1000 / MS
        ends.append(end)
        here += [t0, t0 + .72 * (end - t0), end]; there += [a, a + .45 * (b - a), b]   # a glide waits until the end
    tail = min(len(f0) - 1 - nuc[-1][1], 40)
    here += [end + tail]; there += [nuc[-1][1] + tail]
    idx = np.interp(np.arange(n), here, there, left=there[0], right=there[-1])
    i0 = np.clip(idx.astype(int), 0, len(f0) - 2); w = (idx - i0)[:, None]
    s = np.exp(np.log(sp[i0] + 1e-16) * (1 - w) + np.log(sp[i0 + 1] + 1e-16) * w)
    a = ap[i0] * (1 - w) + ap[i0 + 1] * w
    v = np.maximum(kind[i0], 0) > 0
    # The tune: he slides into the high ones, and shakes on anything he can hold on to
    m = np.zeros(n) + notes[0]
    for i, note in enumerate(notes):
        m[int(fr(at[i])) - 8:] = note
    k = np.hanning(17); m = np.convolve(np.pad(m, 8, mode="edge"), k / k.sum(), "valid")
    for i, note in enumerate(notes):
        t0, t1 = int(fr(at[i])), int(ends[i])
        s_ = np.arange(t1 - t0) * MS / 1000
        if at[i] % 3 == 0:
            m[t0:t1] -= .55 * np.exp(-s_ / .035)
        if (t1 - t0) * MS > 170:
            m[t0:t1] += shake * .38 * np.sin(mm.TAU * 5.6 * s_) * np.clip((s_ - .12) / .18, 0, 1)
    m += np.interp(np.arange(n), np.linspace(0, n, 12), rng.normal(0, .05, 12))
    pitch = np.where(v, 440 * 2 ** ((m - 69) / 12), 0.0)
    a = np.where(v[:, None], np.minimum(a, .55 + .45 * np.linspace(0, 1, a.shape[1]) ** 2), a)
    # A singer's ring, about 2.8 kHz, and a bigger chest than he has
    hz = np.linspace(0, 12000, s.shape[1])
    s = s * (10 ** ((5 * np.exp(-((hz - 2800) / 600) ** 2) + 2 * np.exp(-((hz - 500) / 300) ** 2)) / 10) * np.where(v[:, None], 1, .7))
    # Every vowel is about as loud as the others, and a little louder on the beat
    power = np.sqrt(s.sum(1))
    gain = np.ones(n)
    want = np.median([power[int(fr(p)):int(e)].mean() for p, e in zip(at, ends)])
    pts, gs = [], []
    for p, e in zip(at, ends):
        t0, t1 = int(fr(p)), int(e)
        g = want / max(power[t0:t1].mean(), 1e-9) * (1.18 if p % 3 == 0 else .9)
        pts += [t0, t1]; gs += [np.clip(g, .4, 2.6)] * 2
    gain = np.interp(np.arange(n), pts, gs)
    gain[:max(0, int(here[0]))] = 0
    e0 = int(ends[-1]); gain[e0 - 12:] *= np.interp(np.arange(n - e0 + 12), [0, 12, tail + 12, tail + 13], [1, .75, .45, 0])
    s = np.maximum(s * gain[:, None] ** 2, 1e-13)                       # (WORLD can't take the logarithm of nothing)
    y = pw.synthesize(pitch, np.ascontiguousarray(s), np.ascontiguousarray(a), 24000, MS)
    y = resample_poly(y, 4, 3)
    return y / want, lead


_his = []


def part(job):
    if not _his:
        _his.append(Voice(*sys.argv[1:3]))
    words, first, notes, shift, shake, free = job
    return job, sing(_his[0], words, first, notes, np.random.default_rng(len(words) + shift), shift, shake, free)


def main():
    if len(sys.argv) < 3:
        sys.argv.append(HIM)
    sections = [(VERSES[0], VERSE_CH, 0), (CHORUS, CHOR_CH, 1), (VERSES[1], VERSE_CH, 0), (CHORUS, CHOR_CH, 1), (VERSES[2], VERSE_CH, 0), (LAST, CHOR_CH, 2)]
    # Everything he sings, a line to a processor (he does his own harmonies in the choruses)
    lines = [(i % 2 == 1, level, *x) for ls, _, level in sections for i, x in enumerate(ls)]
    jobs = list({(w, f, n, sh, sk, free) for free, level, f, w, n in lines for sh, sk in (((0, 1.0), (-12, .6)) if level else ((0, 1.0),))})
    with multiprocessing.Pool() as pool:
        sung = dict(pool.imap_unordered(part, jobs))
    bars = 4 + 10 * len(sections) + 4
    tr = mm.Track(bars * 6 * E8, 909)
    r = tr.rng
    voice = mm.Track(bars * 6 * E8, 910)

    def strum(chord, t0, busy, gain=1.0):
        """Half a bar of lute"""
        c = CHORDS[chord]
        tr.add(mm.pluck(c[0], r, .9), t0 + r.normal(0, .005), .42 * gain, 0, .2)
        for p, s in ((1, 2), (2, 3)) if not busy else ((0, 3), (1, 2), (2, 4)):
            tr.add(mm.pluck(c[s], r, 1.0), t0 + p * E8 + r.normal(0, .006), .26 * gain, 0, .25)
        if busy > 1:
            for k, m in enumerate(c[1:]):
                tr.add(mm.pluck(m, r, 1.1), t0 + k * .011, .15 * gain, 0, .25)

    def drum(t0, loud):
        tr.add(mm.skin(r, 78, .6, .12), t0, .34 * loud, 0, .25)
        tr.add(mm.skin(r, 110, .3, .3), t0 + 2 * E8, .13 * loud, 0, .25)
        tr.add(mm.skin(r, 92, .4, .2), t0 + 3 * E8, .22 * loud, 0, .25)
        tr.add(mm.skin(r, 110, .3, .3), t0 + 5 * E8, .15 * loud, 0, .25)

    def pipe(tune, t0, gain, fiddle=False):
        """A tune in eighths; -- holds the note before"""
        tune = tune.split()
        for p, x in enumerate(tune):
            if x == "--":
                continue
            held = 1
            while p + held < len(tune) and tune[p + held] == "--":
                held += 1
            tr.add(mm.flute(int(x) + 12, E8 * held * 1.05, r), t0 + p * E8 + r.normal(0, .006), gain, 0, .4)
            tr.add(mm.pluck(int(x), r, 1.2), t0 + p * E8, gain * 1.3, 0, .3)
            if fiddle:
                tr.add(mm.reed(int(x), E8 * held, r, 1.0, -.3 if p % 3 == 0 else 0), t0 + p * E8, gain * .8, 0, .3)

    mm.gurdy_drone(tr, 6, .022)
    INTRO = "62 60 62 64 -- 60 62 60 59 57 -- 57 60 59 57 55 57 55 53 52 52 50 -- --"
    for b, ch in enumerate("Dm C G Dm C G Dm Dm".split()):
        strum(ch, b * 3 * E8, 1)
    pipe(INTRO, 0, .30)
    for b in range(2, 4):
        drum(b * 6 * E8, .8)
    bar = 4
    for lines, chords, level in sections:
        for i, (first, words, notes) in enumerate(lines):
            t0 = bar * 6 * E8
            y, lead = sung[words, first, notes, 0, 1.0, i % 2 == 1]
            voice.add(y, t0 - lead, 1, 0, .16)
            if level and i < 2 or level == 2:                            # he does his own harmonies
                y, lead = sung[words, first, notes, -12, .6, i % 2 == 1]
                voice.add(y, t0 - lead + .008, .13, 0, .3)
            for h, ch in enumerate(chords[i].split()):
                strum(ch, t0 + h * 3 * E8, 1 + (level > 0) if level else (h + i) % 2, 1 if level else .85)
            for h in (0, 1):
                drum(t0 + h * 6 * E8, 1.1 if level else .75)
            if level:                                                    # the pipe goes along with him
                tune, p = ["--"] * 12, first
                for tok in notes.split():
                    if 0 <= p < 12:
                        tune[p] = tok
                    p += 1
                pipe(" ".join(tune), t0, .05)
            bar += 2
            if i % 2:                                                    # the band answers
                t0 = bar * 6 * E8
                end = chords[i].split()[-1]
                strum("Am" if end == "Am" else "Dm", t0, 1); strum("C" if i == 1 else "G", t0 + 3 * E8, 1)
                drum(t0, .9)
                pipe("60 59 57 55 57 59" if i == 1 else "62 64 62 60 59 57", t0, .24)
                bar += 1
    pipe(INTRO, bar * 6 * E8, .30, True)
    for b, ch in enumerate("Dm C G Dm C G Dm Dm".split()):
        strum(ch, (bar * 2 + b) * 3 * E8, 2)
    for b in range(4):
        drum((bar + b) * 6 * E8, 1.1)
    # Put together: mono, because it comes from where he is
    def mono(t, reverb):
        m = int(reverb * 2 * SR); s = np.arange(m) / SR
        ir = mm.band(t.rng.normal(0, 1, m) * np.exp(-6.9 * s / reverb), 150, 5000)
        ir /= np.sqrt((ir ** 2).sum())
        full = np.zeros(t.n); full[:m] = ir
        wet = t.wet.mean(0)
        return t.dry.mean(0) + np.fft.irfft(np.fft.rfft(wet) * np.fft.rfft(full), t.n) * .8
    band = mm.band(mono(tr, 1.1), 60, 11000)
    him = mm.band(mono(voice, .9), 110, 11500)
    loud = np.abs(him) > .15 * np.abs(him).max()
    him = him + mm.band(him, 1800, 7000) * .9                             # the edge of the words
    him *= .20 / np.sqrt((him[loud] ** 2).mean())
    him = np.tanh(him * 2.2) / 2.2
    band *= .062 / np.sqrt((band ** 2).mean())
    # The band knows whose song it is: it drops when he opens his mouth, and stays out of the way of the words
    here = fftconvolve(np.abs(him), np.ones(3200) / 3200, "same")
    here = np.clip(here / .07, 0, 1)
    here = fftconvolve(here, np.hanning(4801) / np.hanning(4801).sum(), "same")
    band = band * (1 - here) + (mm.band(band, 0, 700) * .42 + mm.band(band, 700, 11000) * .13) * here
    out = him + band
    out = np.tanh(out * 1.3) / 1.3
    out *= .92 / np.abs(out).max()
    write = lambda x, path: subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "3", path],
                                           input=(np.clip(x, -1, 1) * 32000).astype("<i2").tobytes(), check=True)
    path = os.environ.get("PRINCE_OUT", OUT)
    write(out, path)
    if os.environ.get("PRINCE_ALONE"):
        write(him / np.abs(him).max() * .9, os.environ["PRINCE_ALONE"])
    print(f"{tr.len:.2f} s, {os.path.getsize(path) // 1024} KB")


if __name__ == "__main__":
    main()
