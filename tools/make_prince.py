#!/usr/bin/env python3
"""The song of the Brave Prince of Mirkwood, sung by himself: qdc/sound/qdc/prince.ogg

Only needed to change the song: the finished one is in qdc/sound/qdc.

The words are QDC's own. The singer and his lute are ACE-Step 1.5's (an open source music
model by ACE Studio and StepFun, MIT licence), and he is nobody's real voice.
1. The words and the style go in, and a take comes out. We used the C++ port, with the models
   from huggingface.co/Serveurperso/ACE-Step-1.5-GGUF (github.com/ServeurpersoCom/acestep.cpp):
       python3 tools/make_prince.py --request > him.json
       ace-lm    --models <folder> --request him.json       (writes him0.json)
       ace-synth --models <folder> --request him0.json      (writes the take)
   Every seed is another performance. Some skip a line, so listen to all of it.
2. The take becomes the game's file. The voice is lifted off the lute (HT-Demucs, MIT licence, as
   ONNX from huggingface.co/StemSplitio/htdemucs-ft-vocals-onnx), the singers who join him in
   the choruses are sent home (UVR's MDX-Net "KARA 2", UVR_MDXNET_KARA_2.onnx), and he is evened
   out and put in front.
       python3 tools/make_prince.py <take> <htdemucs_ft_vocals.onnx> <UVR_MDXNET_KARA_2.onnx> [an .mp3 to listen to]
   It prints the length, which goes into BARD_SONG (src/shared/qdc_shared.qh).
FROM and TO are where the take we used begins and ends: another one needs its own.

Needs: pip install onnxruntime numpy scipy, and ffmpeg.
"""
import json
import os
import subprocess
import sys

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "qdc", "sound", "qdc", "prince.ogg")
SR = 44100

STYLE = """Solo wandering minstrel, one man singing alone and accompanying himself on a single plucked lute. Intimate unaccompanied-style medieval troubadour jig in 6/8, bouncy, playful and catchy. Single charismatic theatrical male tenor voice, loud, close, dry and upfront, crisp diction, cheeky boastful storytelling. Sparse fingerpicked lute only, minimal acoustic duo of voice and lute, raw live recording outdoors, monophonic vocal line"""

WORDS = """[Intro - solo lute]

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
A giant came stomping, as tall as a tower,
To grind all our bones into bread.
I showed him my profile for nearly an hour,
And he married a windmill instead!

[Verse 3]
Then ninety-nine spiders, each big as a cow,
Had me hung by my heels from a tree.
I winked at the biggest, I gave her a bow,
And she knitted these stockings for me!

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

[Outro - solo lute]"""

REQUEST = dict(caption=STYLE, lyrics=WORDS, duration=140, bpm=116, vocal_language="en", keyscale="D major", timesignature="6",
               seed=101, lm_seed=101, inference_steps=8, shift=3.0, use_cot_caption=False, output_format="wav16")

FROM, TO = 16.49, 132.8 # the part of the take we use, in seconds: he first opens his mouth at SINGS
SINGS = 23.3
LEAD = 6.               # how far he stands in front of the lute, in dB


def split(take, model):
    """The voices and the lute, each (2, samples)."""
    import numpy as np
    import onnxruntime
    raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", take, "-ar", str(SR), "-ac", "2", "-f", "f32le", "-"], capture_output=True, check=True).stdout
    mix = np.frombuffer(raw, np.float32).reshape(-1, 2).T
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
    if sys.argv[1:] == ["--request"]:
        print(json.dumps(REQUEST, indent=1))
        return
    import numpy as np
    voices, lute = split(sys.argv[1], sys.argv[2])
    him = alone(voices, sys.argv[3])
    him[:, :int(SINGS * SR)] = 0
    out = balance(*(x[:, int(FROM * SR):int(TO * SR)] for x in (him, lute)))
    n = int(.008 * SR); out[:, :n] *= np.linspace(0, 1, n)
    n = int(.8 * SR); out[:, -n:] *= np.linspace(1, 0, n) ** 2

    def write(path, *how):
        how = ["-af", f"loudnorm=I=-15:TP=-1.2:LRA=9,aresample={SR}" + (",aresample=32000,volume=-3dB" if path.endswith("ogg") else ""), *how]
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f64le", "-ar", str(SR), "-ac", "2", "-i", "-", *how, path], input=out.T.tobytes(), check=True)
        secs = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", path], capture_output=True, text=True).stdout
        print(f"{path}: {float(secs):.2f} s, {os.path.getsize(path) // 1024} KB")
    write(os.environ.get("PRINCE_OUT", OUT), "-ac", "1", "-c:a", "libvorbis", "-q:a", "3")
    if len(sys.argv) > 4:
        write(sys.argv[4], "-b:a", "192k")


if __name__ == "__main__":
    main()
