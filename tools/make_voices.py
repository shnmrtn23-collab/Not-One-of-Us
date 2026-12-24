"""Voice every line of dialogue in Not One of Us with Kokoro TTS (or Piper).

Collects lines from the reel scenes (SAY events) and from say()/bark() calls
in the scripts, synthesizes each with its character's voice, bakes a radio
filter into radio lines, and packs them all into one bank:
  audio/voice/voices.ogg   (22.05 kHz mono Ogg Vorbis, 0.3 s of silence between clips;
                            ffmpeg converts it, so keep ffmpeg on the PATH)
  audio/voice/voices.json  { "<key>": [start_seconds, length_seconds], ... }
key = md5("SPEAKER|text")[:12], the same as Sfx.voice_key() in Godot.

  python3 make_voices.py <project dir> [--engine kokoro|piper]

Kokoro (the default, free, Apache 2.0, runs on a CPU) needs its two model files
from https://github.com/thewh1teagle/kokoro-onnx/releases (model-files-v1.0):
kokoro-v1.0.onnx and voices-v1.0.bin, in tools/voices/kokoro/ or $KOKORO_DIR.
  pip install kokoro-onnx soundfile
"""
import glob, hashlib, io, json, os, re, sys, wave, warnings
import numpy as np
warnings.filterwarnings("ignore")
PROJ = sys.argv[1]
ENGINE = sys.argv[sys.argv.index("--engine") + 1] if "--engine" in sys.argv else "kokoro"
if ENGINE == "piper":
    from piper import PiperVoice
    from piper.config import SynthesisConfig
VDIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "voices")
SR = 22050

LIB = "voice-en-us-libritts-high/en-us-libritts-high.onnx"
# Character -> (model, speaker id, length scale (slower > 1), pitch shift in semitones)
CAST = {
    "GUS":           (LIB, 132, 1.04, -1.0),
    "DR. CROSS":     ("voice-en-us-ryan-high/en-us-ryan-high.onnx", None, 0.98, 0.0),
    "MABEL":         ("voice-en-us-lessac-medium/en-us-lessac-medium.onnx", None, 0.95, 1.0),
    "STATIONMASTER": (LIB, 498, 1.0, 0.0),
    "PASTOR":        (LIB, 738, 1.08, 0.0),
    "CARNY":         (LIB, 288, 0.88, 0.0),
    "RINGMASTER":    (LIB, 846, 0.95, -0.5),
    "FAIRGOER":      (LIB, 162, 0.9, 0.0),
    "GUARD":         (LIB, 22, 1.18, -1.5),   # the "National Guard" on the radio: too calm
    "DALE":          (LIB, 300, 0.92, -0.5),  # KCHG radio announcer
    "OPERATOR":      (LIB, 564, 0.95, 1.0),
    "JUNE":          ("voice-en-us-lessac-medium/en-us-lessac-medium.onnx", None, 1.0, -1.5),
    "JUNE_COPY":     ("voice-en-us-lessac-medium/en-us-lessac-medium.onnx", None, 1.22, -2.2),  # too calm
    "CROSS_COPY":    ("voice-en-us-ryan-high/en-us-ryan-high.onnx", None, 1.14, -0.7),          # only calmer
    "OVERSEER":      (LIB, 22, 1.3, -3.0),
    "FOLK0":         ("voice-en-us-lessac-medium/en-us-lessac-medium.onnx", None, 0.9, 2.0),  # waitress
    "FOLK1":         (LIB, 342, 0.95, 0.0),   # farmer
    "FOLK2":         (LIB, 90, 0.95, 0.0),    # banker
    "FOLK3":         (LIB, 564, 0.95, 0.0),   # church lady
}
FOLK_LINES = ["HELP!", "OW!", "THANK YOU!", "WAIT FOR ME!"]

# Kokoro cast: character -> (voice, speed (faster > 1), pitch shift in semitones).
# The copies are the same voice, slower and a touch lower: too calm.
KCAST = {
    "GUS":           ("am_michael", 0.98, -0.8),
    "DR. CROSS":     ("am_eric", 1.0, 0.0),
    "CROSS_COPY":    ("am_eric", 0.86, -0.8),
    "MABEL":         ("af_sarah", 1.04, 0.5),
    "STATIONMASTER": ("am_onyx", 1.0, 0.0),
    "PASTOR":        ("am_adam", 0.92, -0.5),
    "CARNY":         ("am_puck", 1.12, 0.0),
    "RINGMASTER":    ("am_liam", 1.05, -0.5),
    "FAIRGOER":      ("am_echo", 1.08, 0.0),
    "GUARD":         ("am_onyx", 0.84, -1.5),
    "DALE":          ("am_liam", 1.06, 0.0),
    "OPERATOR":      ("af_nicole", 1.02, 0.5),
    "JUNE":          ("af_heart", 1.0, 0.0),
    "JUNE_COPY":     ("af_heart", 0.82, -1.5),
    "OVERSEER":      ("am_onyx", 0.78, -3.0),
    "FOLK0":         ("af_bella", 1.1, 1.0),
    "FOLK1":         ("am_fenrir", 1.05, 0.0),
    "FOLK2":         ("am_eric", 1.05, 0.5),
    "FOLK3":         ("af_kore", 1.05, 0.5),
}


def key(speaker, text):
    return hashlib.md5((speaker + "|" + text).encode("utf-8")).hexdigest()[:12]


def unescape(s):
    return s.replace('\\"', '"').replace("\\\\", "\\")


def collect():
    lines = {}  # (speaker, text) -> radio
    for path in glob.glob(os.path.join(PROJ, "scenes", "*.tscn")):
        blocks = open(path, encoding="utf-8").read().split("\n[node ")
        for b in blocks:
            if "\nkind = 6\n" not in b:
                continue
            sp = re.search(r'\nspeaker = "((?:[^"\\]|\\.)*)"', b)
            tx = re.search(r'\ntext = "((?:[^"\\]|\\.)*)"', b)
            if sp and tx:
                radio = "\nradio = true" in b
                lines[(unescape(sp.group(1)), unescape(tx.group(1)))] = radio
    call = re.compile(r'say\(\s*"([^"]+)"\s*,\s*(\[[^\]]*\]|"(?:[^"\\]|\\.)*")\s*(?:,\s*([^,\)]+))?\s*(?:,\s*(true|false))?')
    for path in glob.glob(os.path.join(PROJ, "**", "*.gd"), recursive=True):
        if "/tests/" in path:
            continue
        for m in call.finditer(open(path, encoding="utf-8").read()):
            speaker, texts, radio = m.group(1), m.group(2), m.group(4) == "true"
            for t in re.findall(r'"((?:[^"\\]|\\.)*)"', texts):
                lines.setdefault((speaker, unescape(t)), radio)
        # say("X", "a" if cond else "b", ...): voice the "else" line too.
        for line in open(path, encoding="utf-8").read().splitlines():
            m = re.search(r'say\(\s*"([^"]+)"\s*,(.*)', line)
            if not m or " else " not in m.group(2):
                continue
            for e in re.finditer(r'\belse\s+"((?:[^"\\]|\\.)*)"', m.group(2)):
                parts = [x.strip() for x in m.group(2)[e.end():].split(",")]
                radio = len(parts) > 2 and parts[2].startswith("true")
                lines[(m.group(1), unescape(e.group(1)))] = radio
                first = re.match(r'\s*"((?:[^"\\]|\\.)*)"', m.group(2))
                if first:
                    lines[(m.group(1), unescape(first.group(1)))] = radio
    for i in range(4):
        for t in FOLK_LINES:
            lines[("FOLK%d" % i, t)] = False
    # The copy of Dr. Cross can say anything Cross says - calmer, and some
    # lines his own way (COPY_SWAP in core/story.gd).
    swap = {}
    story = open(os.path.join(PROJ, "core", "story.gd"), encoding="utf-8").read()
    block = story.split("const COPY_SWAP := {", 1)[1].split("\n}", 1)[0]
    for m in re.finditer(r'^\s*"((?:[^"\\]|\\.)*)":\s*"((?:[^"\\]|\\.)*)",?\s*$', block, re.M):
        swap[unescape(m.group(1))] = unescape(m.group(2))
    for (sp, t), radio in list(lines.items()):
        if sp == "DR. CROSS":
            lines.setdefault(("CROSS_COPY", swap.get(t, t)), radio)
    return lines


def speakable(text):
    """Massage the subtitle text so the TTS reads it naturally."""
    t = text.replace("Dr.", "Doctor").replace("WHOOO-EE", "Whoo-ee").replace("TIMBERRR", "Timberrr").replace("WHOOOOAAAA", "Whoooaaa")
    t = re.sub(r"\s+-\s+", ", ", t)
    t = t.replace("'em", "em").replace("...", ", ")
    t = re.sub(r"\b([A-Z]{2,})\b", lambda m: m.group(1).lower() if m.group(1) not in ("I",) else m.group(1), t)
    return t


_kokoro = None
def synth_kokoro(speaker, text):
    global _kokoro
    if _kokoro is None:
        from kokoro_onnx import Kokoro
        d = os.environ.get("KOKORO_DIR", os.path.join(VDIR, "kokoro"))
        _kokoro = Kokoro(os.path.join(d, "kokoro-v1.0.onnx"), os.path.join(d, "voices-v1.0.bin"))
    voice, speed, semis = KCAST.get(speaker, KCAST["GUS"])
    x, sr = _kokoro.create(speakable(text), voice=voice, speed=speed, lang="en-us")
    return _finish(np.asarray(x, np.float32), sr, semis)


_models = {}
def synth(speaker, text):
    if ENGINE == "kokoro":
        return synth_kokoro(speaker, text)
    model, spk, length, semis = CAST.get(speaker, CAST["GUS"])
    if model not in _models:
        _models[model] = PiperVoice.load(os.path.join(VDIR, model))
    v = _models[model]
    cfg = SynthesisConfig(speaker_id=spk, length_scale=length, noise_scale=0.75, noise_w_scale=0.9)
    buf = io.BytesIO()
    with wave.open(buf, "wb") as w:
        v.synthesize_wav(speakable(text), w, cfg)
    buf.seek(0)
    w = wave.open(buf)
    sr = w.getframerate()
    x = np.frombuffer(w.readframes(w.getnframes()), np.int16).astype(np.float32) / 32768.0
    return _finish(x, sr, semis)


def _finish(x, sr, semis):
    if semis:
        # Pitch shift by resampling (also nudges speed - fine for character).
        f = 2 ** (semis / 12.0)
        n = int(len(x) / f)
        x = np.interp(np.linspace(0, len(x) - 1, n), np.arange(len(x)), x)
    if sr != SR:
        n = int(len(x) * SR / sr)
        x = np.interp(np.linspace(0, len(x) - 1, n), np.arange(len(x)), x)
    # Trim silence at the ends.
    a = np.abs(x)
    idx = np.where(a > 0.02)[0]
    if len(idx):
        x = x[max(0, idx[0] - 400): idx[-1] + 1200]
    return x


def biquad(x, b, a):
    from scipy.signal import lfilter
    return lfilter(b, (1.0, a[0], a[1]), x).astype(np.float32)


def biquad_slow(x, b, a):
    y = np.zeros_like(x)
    x1 = x2 = y1 = y2 = 0.0
    b0, b1, b2 = b; a1, a2 = a
    for i in range(len(x)):
        xi = x[i]
        yi = b0 * xi + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
        x2, x1, y2, y1 = x1, xi, y1, yi
        y[i] = yi
    return y


def bandpass(x, f0, q):
    w0 = 2 * np.pi * f0 / SR
    al = np.sin(w0) / (2 * q)
    a0 = 1 + al
    return biquad(x, (al / a0, 0.0, -al / a0), (-2 * np.cos(w0) / a0, (1 - al) / a0))


def radio(x):
    """Walkie-talkie / CB radio: narrow band, clipped, a little static."""
    y = bandpass(x, 1400.0, 0.9) * 2.4
    y = np.tanh(y * 2.2) / np.tanh(2.2)
    rng = np.random.default_rng(len(x))
    y += rng.normal(0, 0.012, len(y)) * (0.6 + 0.4 * np.sin(np.arange(len(y)) / 900.0))
    return y


def main():
    lines = collect()
    print("%d lines" % len(lines))
    gap = np.zeros(int(SR * 0.3), np.float32)
    parts = [gap]
    index = {}
    pos = len(gap)
    for (speaker, text), is_radio in sorted(lines.items()):
        x = synth(speaker, text)
        if is_radio:
            x = radio(x)
        peak = np.max(np.abs(x)) or 1.0
        x = (x / peak * 0.85).astype(np.float32)
        index[key(speaker, text)] = [round(pos / SR, 4), round(len(x) / SR, 4)]
        parts += [x, gap]
        pos += len(x) + len(gap)
        print("  %-13s %5.2fs %s" % (speaker, len(x) / SR, text))
    out = np.concatenate(parts)
    od = os.path.join(PROJ, "audio", "voice")
    os.makedirs(od, exist_ok=True)
    tmp = os.path.join(od, "_voices_tmp.wav")
    with wave.open(tmp, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((np.clip(out, -1, 1) * 32767).astype(np.int16).tobytes())
    import subprocess
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-ac", "1", "-ar", str(SR),
                    "-c:a", "libvorbis", "-q:a", "4", os.path.join(od, "voices.ogg")], check=True)
    os.remove(tmp)
    json.dump(index, open(os.path.join(od, "voices.json"), "w"), indent=0, sort_keys=True)
    print("bank %.1fs, %d clips" % (len(out) / SR, len(index)))


if __name__ == "__main__":
    main()
