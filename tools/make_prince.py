#!/usr/bin/env python3
"""The song of the Brave Prince of Mirkwood, sung by himself: qdc/sound/qdc/prince.ogg

Only needed to change the song: the finished one is in qdc/sound/qdc.

The words are QDC's own. The singer and the band are ACE-Step 1.5's (an open source music
model by ACE Studio and StepFun, MIT licence), and he is nobody's real voice.
1. The words and the style go in, and a take comes out. We used the C++ port, with the models
   from huggingface.co/Serveurperso/ACE-Step-1.5-GGUF (github.com/ServeurpersoCom/acestep.cpp):
       python3 tools/make_prince.py --request > him.json
       ace-lm    --models <folder> --request him.json       (writes him0.json)
       ace-synth --models <folder> --request him0.json      (writes the take)
   Every seed is another performance. Some skip a line, so listen to all of it.
2. The take becomes the game's file: the voice is lifted off the band (HT-Demucs, MIT licence,
   as ONNX from huggingface.co/StemSplitio/htdemucs-ft-vocals-onnx), evened out and put in
   front; and it all goes up a semitone, faster too, for more of a jig.
       python3 tools/make_prince.py <take> <htdemucs_ft_vocals.onnx> [an .mp3 to listen to]
   It prints the length, which goes into BARD_SONG (src/shared/qdc_shared.qh).
FINISH below mends the take we used, which ran out of time in its last chorus: set it to
None for another one.

Needs: pip install onnxruntime numpy scipy, and ffmpeg.
"""
import json
import os
import subprocess
import sys

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "qdc", "sound", "qdc", "prince.ogg")
SR = 44100

STYLE = """Medieval fantasy tavern bard song, an energetic catchy folk jig in 6/8. Charismatic theatrical male tenor lead vocal, loud, clear and far forward in the mix, crisp diction, boastful, playful and witty storytelling. Acoustic lute, lively fiddle, wooden flute, hurdy-gurdy, bodhran hand drum, foot stomps and hand claps. Big sing-along chorus hook. Acoustic, warm, dry vocal, no electric instruments, no synths"""

WORDS = """[Intro - instrumental]

[Verse 1]
When a dragon came down upon Mirkwood one night
With its teeth like a row of old graves,
I sat on its treasure and sang till the light,
And it begged to go back to its caves!
Then a giant as tall as a castle and half
Came to grind all our bones into bread.
I showed him my profile, I gave him a laugh,
And he married a windmill instead!

[Chorus]
The brave, brave Prince of Mirkwood,
With a song on his lips and a sword!
The brave, brave Prince of Mirkwood,
He is humble, and rightly adored!

[Verse 2]
There were ninety-nine spiders, each big as a cow,
And they had me tied up by the heel.
I winked at the biggest, I gave her a bow,
And she knitted me stockings of teal!
Then the Lord of the Dead with his legions of bone
Came to challenge me, one against ten.
I charged, very bravely, the other way home,
And I'd bravely do so once again!

[Chorus]
The brave, brave Prince of Mirkwood,
With a song on his lips and a sword!
The brave, brave Prince of Mirkwood,
He is humble, and rightly adored!

[Bridge - quiet, tender, solo lute]
Now they say that a hero must one day grow old,
But they've never had hair such as mine.
So carve me in marble, and trim me in gold,
And begin with the chin. It's divine!

[Final Chorus - whole tavern singing along]
The brave, brave Prince of Mirkwood,
With a song on his lips and a sword!
The brave, brave Prince of Mirkwood,
He is humble, and rightly adored!
Hey!

[Outro - jig ends with a flourish]"""

REQUEST = dict(caption=STYLE, lyrics=WORDS, duration=135, bpm=112, vocal_language="en", keyscale="D minor", timesignature="6",
               seed=33, lm_seed=33, inference_steps=8, shift=3.0, use_cot_caption=False, output_format="wav16")

# The last chorus is cut off at 131 s: from CUT on, take the second chorus, which began BACK seconds before
# it and is over at CHORUS_END; then the band's last two hits, from HITS, without him.
FINISH = dict(CUT=128.05, BACK=34.285, CHORUS_END=110.97, HITS=131.27)
LEAD = 4.5              # how far he stands in front of the band, in dB
UP = 2 ** (1 / 12)      # a semitone


def split(take, model):
    """The voice and the band, each (2, samples)."""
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


def finish(x, silent_end):
    import numpy as np
    f = FINISH
    cut = lambda a, b: x[:, int(a * SR):int(b * SR)].copy()

    def join(p, q, secs):
        n = int(secs * SR); t = np.linspace(0, np.pi / 2, n)
        return np.concatenate([p[:, :-n], p[:, -n:] * np.cos(t) + q[:, :n] * np.sin(t), q[:, n:]], 1)
    hits = cut(f["HITS"], f["HITS"] + 2.13)
    if silent_end:
        hits *= 0
    return join(join(cut(0, f["CUT"] + .03), cut(f["CUT"] - f["BACK"], f["CHORUS_END"]), .03), hits, .02)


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
    # The band knows whose song it is: it drops when he opens his mouth
    band = band * rms(him) / 10 ** (LEAD / 20) / rms(band) * (1.35 - .35 * here)
    return him + band


def main():
    if sys.argv[1:] == ["--request"]:
        print(json.dumps(REQUEST, indent=1))
        return
    import numpy as np
    him, band = split(sys.argv[1], sys.argv[2])
    if FINISH:
        him, band = finish(him, True), finish(band, False)
    out = balance(him, band)
    heard = np.where(np.abs(out).max(0) > .004 * np.abs(out).max())[0]
    out = out[:, max(0, heard[0] - 1000):heard[-1] + int(.15 * SR)]
    n = int(.4 * SR); out[:, -n:] *= np.linspace(1, 0, n)

    def write(path, *how):
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f64le", "-ar", str(SR), "-ac", "2", "-i", "-",
                        "-af", f"loudnorm=I=-15:TP=-1.2:LRA=9,aresample={SR},asetrate={SR * UP:.0f},aresample=32000,volume=-3dB" if path.endswith("ogg") else
                        f"loudnorm=I=-15:TP=-1.2:LRA=9,aresample={SR},asetrate={SR * UP:.0f},aresample={SR}", *how, path], input=out.T.tobytes(), check=True)
        secs = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", path], capture_output=True, text=True).stdout
        print(f"{path}: {float(secs):.2f} s, {os.path.getsize(path) // 1024} KB")
    write(os.environ.get("PRINCE_OUT", OUT), "-ac", "1", "-c:a", "libvorbis", "-q:a", "3")
    if len(sys.argv) > 3:
        write(sys.argv[3], "-b:a", "192k")


if __name__ == "__main__":
    main()
