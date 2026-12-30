#!/usr/bin/env python3
"""The songs of the Brave Prince of Mirkwood, sung by himself: qdc/sound/qdc/prince*.ogg

Only needed to change a song: the finished ones are in qdc/sound/qdc.

The words are QDC's own. The singer and his lute are ACE-Step 1.5's (an open source music
model by ACE Studio and StepFun, MIT licence), and he is nobody's real voice. <song> is one
of the names in SONGS.
1. The words and the style go in, and a take comes out. We used the C++ port, with the models
   from huggingface.co/Serveurperso/ACE-Step-1.5-GGUF (github.com/ServeurpersoCom/acestep.cpp):
       python3 tools/make_prince.py <song> --request > him.json
       ace-lm    --models <folder> --request him.json       (writes him0.json)
       ace-synth --models <folder> --request him0.json      (writes the take)
   Every seed is another performance. Some skip a line, so listen to all of it.
2. The take becomes the game's file. The voice is lifted off the lute (HT-Demucs, MIT licence, as
   ONNX from huggingface.co/StemSplitio/htdemucs-ft-vocals-onnx), the singers who join him in
   the choruses are sent home (UVR's MDX-Net "KARA 2", UVR_MDXNET_KARA_2.onnx), and he is evened
   out and put in front.
       python3 tools/make_prince.py <song> <htdemucs_ft_vocals.onnx> <UVR_MDXNET_KARA_2.onnx> <take> [<second take>]
   It prints the length, which goes into src/shared/songs.qc.
"use" is the part of the take that we keep, and "sings" is where he first opens his mouth, in
seconds: another take needs its own.

The first song has two takes. We kept the first one's lute, from "use" on, and he sang two new
verses over it: SECOND, a "cover" of the finished first take, which keeps to its time exactly
(ace-synth --src-audio <the first> --ref-audio <24 s of it>). The third song has two as well: in
the second he sings alone what a whole choir had helped him with. OUTRO is what the lute plays when
he is done, all of it cut from the same take.

Needs: pip install onnxruntime numpy scipy, and ffmpeg.
"""
import json
import os
import subprocess
import sys

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "qdc", "sound", "qdc")
SR = 44100

COMMON = dict(vocal_language="en", inference_steps=8, shift=3.0, use_cot_caption=False, output_format="wav16")
SONGS = {
    "prince": dict(        # The Brave Prince of Mirkwood
        use=(0, 111.2), sings=6.6, start=16.49,
        request=dict(duration=140, bpm=116, keyscale="D major", timesignature="6", seed=101, lm_seed=101,
                     caption="""Solo wandering minstrel, one man singing alone and accompanying himself on a single plucked lute. Intimate unaccompanied-style medieval troubadour jig in 6/8, bouncy, playful and catchy. Single charismatic theatrical male tenor voice, loud, close, dry and upfront, crisp diction, cheeky boastful storytelling. Sparse fingerpicked lute only, minimal acoustic duo of voice and lute, raw live recording outdoors, monophonic vocal line""",
                     lyrics="""[Intro - solo lute]

[Verse 1]
A dragon came roaring to Mirkwood one night,
And the soldiers all hid in the hay.
I sang it my ballad from twilight till light,
And it wept, and it flew far away!

[Chorus]
Oh, the brave Prince of Mirkwood, the brave Prince of Mirkwood,
The brave Prince of Mirkwood am I!
The trolls run away and the milkmaids all sigh
When the brave Prince of Mirkwood goes by!

[Verse 2]
The baker's fair daughter was feeding me pie
When her father came home with the bread.
I kissed her, I bowed, and I wished him goodbye,
With the pie balanced safe on my head!

[Verse 3]
Then a lady in velvet poured barrels of wine,
And she swore that her husband had died.
He came up the stairs at a quarter to nine,
And I sat in the soup pot to hide!

[Chorus]
Oh, the brave Prince of Mirkwood, the brave Prince of Mirkwood,
The brave Prince of Mirkwood am I!
The trolls run away and the milkmaids all sigh
When the brave Prince of Mirkwood goes by!

[Verse 4]
The Lord of the Dead came with legions of bone,
And he challenged me, one against ten.
I charged, very bravely, the other way home,
And I'd bravely do so once again!

[Bridge - slow and tender]
So carve me in marble, and trim me in gold,
With my hair blowing free in the breeze.
And tell all your children the tales I have told,
And start with the chin, if you please!

[Chorus]
Oh, the brave Prince of Mirkwood, the brave Prince of Mirkwood,
The brave Prince of Mirkwood am I!
The trolls run away and the milkmaids all sigh
When the brave Prince of Mirkwood goes by!

[Outro - solo lute]""")),
    "prince2": dict(        # Make Way
        use=(0, 106.5), sings=1.7, start=0,
        request=dict(duration=110, bpm=120, keyscale="D minor", timesignature="6", seed=701, lm_seed=701,
                     caption="""Solo wandering minstrel, one man singing alone and accompanying himself on a single plucked lute. Intimate unaccompanied-style medieval troubadour folk stomp, driving minor-key tavern tune with a huge simple chorus hook, bouncy, playful and catchy. Single charismatic theatrical male tenor voice, loud, close, dry and upfront, crisp diction, cheeky boastful storytelling. Sparse fingerpicked lute only, minimal acoustic duo of voice and lute, raw live recording outdoors, monophonic vocal line. Natural warm wooden gut-string lute, simple plain chords, strummed rhythm""",
                     lyrics="""[Intro - short solo lute]

[Verse 1]
In Hallowmere town there's no statue of me,
And I'll never forgive them for that.
So I stand on the spot where my statue should be,
With a pigeon asleep on my hat!

[Chorus]
Make way, make way for the Prince of Mirkwood!
Throw flowers, but mind the hair!
Make way, make way for the Prince of Mirkwood!
He's coming! He's practically there!

[Verse 2]
In Marrowby village I wrestled a pike
For the whole of a long afternoon.
It's true it was cooked. You can laugh if you like,
But it came at me off of the spoon!

[Chorus]
Make way, make way for the Prince of Mirkwood!
Throw flowers, but mind the hair!
Make way, make way for the Prince of Mirkwood!
He's coming! He's practically there!

[Verse 3]
They say that poor Emberley burned in a night,
And I'd like it made perfectly plain:
I sang them a ballad, I asked for a light,
And I won't be invited again!

[Verse 4]
In Skarhold they told me that nothing would rhyme
With the name of their town, and they're right.
They asked me to leave, and I left, at the time,
Through a window, at speed, in the night!

[Chorus]
Make way, make way for the Prince of Mirkwood!
Throw flowers, but mind the hair!
Make way, make way for the Prince of Mirkwood!
He's coming! He's practically there!

[End]""")),
    "prince3": dict(        # Not the Prince of Mirkwood
        use=(0, 108.9), sings=4.6, start=0,
        request=dict(duration=135, bpm=120, keyscale="G major", timesignature="6", seed=801, lm_seed=801,
                     caption="""Solo wandering minstrel, one man singing alone and accompanying himself on a single plucked lute. Intimate unaccompanied-style medieval troubadour jig in 6/8, bouncy, playful and catchy. Single charismatic theatrical male tenor voice, loud, close, dry and upfront, crisp diction, cheeky boastful storytelling. Sparse fingerpicked lute only, minimal acoustic duo of voice and lute, raw live recording outdoors, monophonic vocal line. Question and answer refrain, a simple shouted hook. Natural warm wooden gut-string lute, simple plain chords""",
                     lyrics="""[Intro - short solo lute]

[Verse 1]
A goblin had stolen the Marrowby cheese,
And the village was deep in despair.
I followed the crumbs on my hands and my knees
To a cave, and the cave had a bear!

[Chorus]
Who's that on the hill with the wind in his hair?
The Prince of Mirkwood!
Who's bold as a lion and twice as fair?
The Prince of Mirkwood!
Who never was beaten by goblin or bear?
The Prince of Mirkwood!
And who ran away with his bottom all bare?
Not the Prince of Mirkwood!

[Verse 2]
I said to the bear, do you know who I am?
And the bear gave a terrible roar.
I offered him slices of Hallowmere ham,
And he looked at my leg, and said more!

[Verse 3]
I ran through the Tithewood and over the hill,
With the bear and the cheese close behind.
They say I was screaming. They're saying it still.
It was more of a war cry, refined!

[Chorus]
Who's that on the hill with the wind in his hair?
The Prince of Mirkwood!
Who's bold as a lion and twice as fair?
The Prince of Mirkwood!
Who never was beaten by goblin or bear?
The Prince of Mirkwood!
And who ran away with his bottom all bare?
Not the Prince of Mirkwood!

[Verse 4]
They gave me a feast, and I gave them a song,
And I gave it with all of my might.
It's only eleven and three quarter hours long,
And the cheese stayed to listen all night!

[Chorus]
Who's that on the hill with the wind in his hair?
The Prince of Mirkwood!
Who's bold as a lion and twice as fair?
The Prince of Mirkwood!
Who never was beaten by goblin or bear?
The Prince of Mirkwood!
And who ran away with his bottom all bare?
Not the Prince of Mirkwood!

[End]""")),
}
SECOND = dict(task_type="cover", duration=106.8, inference_steps=16, cover_noise_strength=.3, audio_cover_strength=1.0, seed=111)
FIRST_VERSES = """A giant came stomping, as tall as a tower,
To grind all our bones into bread.
I showed him my profile for nearly an hour,
And he married a windmill instead!

Then ninety-nine spiders, each big as a cow,
Had me hung by my heels from a tree.
I winked at the biggest, I gave her a bow,
And she knitted these stockings for me!"""    # (what the first take sang for verses 2 and 3)
# In seconds of the first take: he is done at AT; the opening's second half; a low chord; the last ringing one
OUTRO = dict(AT=121.655, TUNE=(18.232, 22.6), LOW=(120.915, 121.58), RING=(131.625, 133.3))
LEAD = 6.               # how far he stands in front of the lute, in dB


def read(path):
    import numpy as np
    raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", path, "-ar", str(SR), "-ac", "2", "-f", "f32le", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).reshape(-1, 2).T


def outro(him, lute, start):
    """The first take's lute from start on, and his voice from the second, which begins there."""
    import numpy as np
    cut = lambda a, b: lute[:, int(a * SR):int(b * SR)].copy()
    rms = lambda x: np.sqrt((x ** 2).mean())
    low, ring = cut(*OUTRO["LOW"]), cut(*OUTRO["RING"]) * 10 ** (8 / 20)
    t = np.arange(low.shape[1]) / SR
    low *= .8 * np.exp(-2.2 * t) * np.clip((.665 - t) / .25, 0, 1)
    w = int(.004 * SR)
    for x in (low, ring):
        x[:, :w] *= np.linspace(0, 1, w)
    ring[:, :low.shape[1]] += low

    def join(p, q):
        n = int(.012 * SR); k = np.linspace(0, np.pi / 2, n)
        return np.concatenate([p[:, :-n], p[:, -n:] * np.cos(k) + q[:, :n] * np.sin(k), q[:, n:]], 1)
    tune = cut(OUTRO["TUNE"][0], OUTRO["TUNE"][1] + .012)
    tune *= min(rms(cut(110, 121)) / rms(tune), 1.3)
    out = join(join(cut(start, OUTRO["AT"] + .012), tune), ring)
    n = min(int((OUTRO["AT"] - start) * SR), him.shape[1]); w = int(.05 * SR)
    voice = np.zeros_like(out); voice[:, :n] = him[:, :n]; voice[:, n - w:n] *= np.linspace(1, 0, w)
    return voice, out


def split(take, model):
    """The voices and the lute, each (2, samples)."""
    import numpy as np
    import onnxruntime
    mix = read(take)
    net = onnxruntime.InferenceSession(model, providers=["CPUExecutionProvider"])
    n = int(7.8 * SR); lap = n // 4                    # the length the network was made for
    fade = np.ones(n, np.float32); fade[:lap] = np.linspace(.001, 1, lap); fade[-lap:] = fade[:lap][::-1]
    voice = np.zeros_like(mix); weight = np.zeros(mix.shape[1], np.float32)
    for at in range(0, mix.shape[1], n - lap):
        part = mix[:, at:at + n]; m = part.shape[1]
        got = net.run(["stems"], {"mix": np.pad(part, ((0, 0), (0, n - m)))[None]})[0][0][3]
        voice[:, at:at + m] += got[:, :m] * fade[:m]; weight[at:at + m] += fade[:m]
    voice = (voice / weight).astype(np.float64)
    return voice, mix - voice


def alone(voices, model):
    """The lead singer without the others, (2, samples)."""
    import numpy as np
    import onnxruntime
    net = onnxruntime.InferenceSession(model, providers=["CPUExecutionProvider"])
    size, hop, bins, frames = 5120, 1024, 2048, 256    # what the network was made for
    win = np.hanning(size + 1)[:-1]; edge = size // 2
    long = hop * (frames - 1); step = long - 2 * edge
    n = voices.shape[1]
    x = np.pad(voices, ((0, 0), (edge, edge + 2 * step)))
    others = np.zeros((2, n + step))
    for at in range(0, n, step):
        part = np.pad(x[:, at:at + long], ((0, 0), (edge, edge)), mode="reflect")
        spec = np.fft.rfft(np.stack([part[:, k * hop:k * hop + size] * win for k in range(frames)], 2), axis=1)[:, :bins]
        ask = np.stack([spec[0].real, spec[0].imag, spec[1].real, spec[1].imag]).astype(np.float32)[None]
        ask[:, :, :3] = 0
        got = .5 * (net.run(None, {"input": ask})[0][0] - net.run(None, {"input": -ask})[0][0])
        full = np.zeros((2, size // 2 + 1, frames), complex)
        full[0, :bins] = got[0] + 1j * got[1]; full[1, :bins] = got[2] + 1j * got[3]
        wave = np.fft.irfft(full, size, axis=1) * win[None, :, None]
        out = np.zeros((2, long + size)); weight = np.zeros(long + size)
        for k in range(frames):
            out[:, k * hop:k * hop + size] += wave[:, :, k]; weight[k * hop:k * hop + size] += win ** 2
        piece = (out / np.maximum(weight, 1e-8))[:, 2 * edge:2 * edge + step]
        room = min(step, n + step - at)
        others[:, at:at + room] = piece[:, :room]
    return voices - others[:, :n]


def balance(him, band):
    import numpy as np
    from scipy.ndimage import uniform_filter1d
    from scipy.signal import butter, sosfiltfilt
    smooth = lambda x, secs: uniform_filter1d(x, int(secs * SR))
    level = lambda x, secs: np.sqrt(np.maximum(smooth((x ** 2).mean(0), secs), 0) + 1e-9)
    him = sosfiltfilt(butter(2, 90, "high", fs=SR, output="sos"), him)
    him = him + .25 * sosfiltfilt(butter(1, [2000, 5000], "band", fs=SR, output="sos"), him)     # the edge of the words
    now = level(him, 1.2); sung = now > 10 ** (-34 / 20)
    rms = lambda x: np.sqrt((x[:, sung] ** 2).mean())
    him = him * smooth(np.where(sung, np.clip((rms(him) / now) ** .6, .5, 2), 1.), .3)
    band = band * np.clip((rms(band) / level(band, 1.2)) ** .25, .7, 1.4)
    here = smooth((level(him, .25) > 10 ** (-36 / 20)).astype(float), .4)
    # The lute knows whose song it is: it drops when he opens his mouth
    band = band * rms(him) / 10 ** (LEAD / 20) / rms(band) * (1.35 - .35 * here)
    return him + band


def main():
    song = SONGS[sys.argv[1]]
    if sys.argv[2] == "--request":
        return print(json.dumps(dict(COMMON, **song["request"]), indent=1))
    import numpy as np
    _, _, model, choir, take, *second = sys.argv
    voices, lute = split(take, model)
    if second:
        voices, _ = split(second[0], model)
    him = alone(voices, choir)
    him[:, :int(song["sings"] * SR)] = 0
    if song["start"]:
        him, lute = outro(him, lute, song["start"])
    n = min(him.shape[1], lute.shape[1]); him, lute = him[:, :n], lute[:, :n]
    a, b = (int(t * SR) for t in song["use"])
    out = balance(him[:, a:b], lute[:, a:b])
    n = int(.008 * SR); out[:, :n] *= np.linspace(0, 1, n)
    n = int((.25 if song["start"] else .4) * SR); out[:, -n:] *= np.linspace(1, 0, n) ** 2
    path = os.path.join(OUT, sys.argv[1] + ".ogg")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f64le", "-ar", str(SR), "-ac", "2", "-i", "-", "-af", f"loudnorm=I=-16:TP=-1.2:LRA=9,aresample={SR},aresample=32000,volume=-2dB,"
                    # and closer to the listener than a record would have him: he is out of doors, and so is the wind
                    "acompressor=threshold=-20dB:ratio=2.5:attack=8:release=160:knee=6,volume=11dB,alimiter=limit=0.89:attack=3:release=60:level=0",
                    "-ac", "1", "-c:a", "libvorbis", "-q:a", "3", path], input=out.T.tobytes(), check=True)
    secs = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", path], capture_output=True, text=True).stdout
    print(f"{path}: {float(secs):.2f} s, {os.path.getsize(path) // 1024} KB")


if __name__ == "__main__":
    main()
