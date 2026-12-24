"""Reel 2 sound effects, synthesized: church bell, chain snap, glass crash,
neon zap, gate creak, train whistle, crowd panic, distant calliope, and a
night-crickets ambience loop.   python3 make_sfx2.py <project dir>"""
import io, os, sys, wave, warnings
import numpy as np
from scipy.signal import lfilter, butter
warnings.filterwarnings("ignore")

PROJ = sys.argv[1]
SR = 22050
rng = np.random.default_rng(7)
T = lambda s: np.arange(int(SR * s)) / SR


def save(name, x, peak=0.9):
    x = x / (np.max(np.abs(x)) or 1) * peak
    with wave.open(os.path.join(PROJ, "audio", name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((np.clip(x, -1, 1) * 32767).astype(np.int16).tobytes())
    print("%-10s %.2fs" % (name, len(x) / SR))


def bp(x, lo, hi, order=2):
    b, a = butter(order, [lo / (SR / 2), hi / (SR / 2)], "band")
    return lfilter(b, a, x)


def lp(x, f, order=2):
    b, a = butter(order, f / (SR / 2))
    return lfilter(b, a, x)


def hp(x, f, order=2):
    b, a = butter(order, f / (SR / 2), "high")
    return lfilter(b, a, x)


def env(n, attack, decay):
    t = np.arange(n) / SR
    return np.minimum(t / max(attack, 1e-4), 1.0) * np.exp(-t / decay)


def reverb(x, wet=0.35, size=0.08):
    """Cheap comb-filter room."""
    y = x.copy()
    for d, g in [(size, 0.5), (size * 1.37, 0.42), (size * 1.79, 0.36), (size * 2.3, 0.3)]:
        k = int(d * SR)
        c = np.zeros(len(x) + k * 8)
        c[:len(x)] = x
        for i in range(1, 8):
            c[k * i:k * i + len(x)] += x * (g ** i)
        y = np.pad(y, (0, len(c) - len(y)))
        y += c * wet / 4
    return y


# Church bell: inharmonic partials (hum, prime, tierce, quint, nominal...).
t = T(4.5)
f0 = 196.0
bell = np.zeros_like(t)
for ratio, amp, dec in [(0.5, 0.5, 3.5), (1.0, 0.8, 2.6), (1.19, 0.5, 2.0), (1.5, 0.35, 1.6), (2.0, 0.6, 1.4), (2.51, 0.25, 0.9), (3.0, 0.2, 0.7), (4.07, 0.15, 0.4)]:
    bell += amp * np.sin(2 * np.pi * f0 * ratio * t + rng.uniform(0, 6)) * np.exp(-t / dec)
bell += 0.4 * rng.normal(0, 1, len(t)) * np.exp(-t / 0.01)  # clapper strike
save("bell", reverb(bell, 0.4, 0.11))

# Chain snap: a sharp metal crack and a few jangling links.
x = np.zeros(int(SR * 0.9))
for k in range(6):
    s = int(SR * (0.0 if k == 0 else 0.05 + k * 0.07 + rng.uniform(0, 0.04)))
    n = int(SR * 0.25)
    tt = np.arange(n) / SR
    tone = sum(np.sin(2 * np.pi * f * tt) for f in rng.uniform(1800, 5200, 4)) / 4
    burst = (tone * 0.7 + rng.normal(0, 0.5, n)) * np.exp(-tt / (0.04 if k else 0.08)) * (1.0 if k == 0 else 0.45 / k ** 0.5)
    x[s:s + n] += burst[:len(x) - s]
save("chain", hp(x, 600))

# Glass crash: a thump and a shower of bright tinkling grains.
x = np.zeros(int(SR * 1.6))
x[:int(SR * 0.3)] += lp(rng.normal(0, 1, int(SR * 0.3)), 300) * env(int(SR * 0.3), 0.002, 0.08) * 2
for i in range(260):
    s = int(abs(rng.normal(0, 0.25)) * SR)
    n = int(SR * rng.uniform(0.01, 0.05))
    if s + n >= len(x):
        continue
    tt = np.arange(n) / SR
    f = rng.uniform(2500, 8000)
    x[s:s + n] += np.sin(2 * np.pi * f * tt) * np.exp(-tt / rng.uniform(0.004, 0.02)) * rng.uniform(0.2, 0.8) * np.exp(-s / SR / 0.5)
x += hp(rng.normal(0, 0.3, len(x)), 3000) * np.exp(-T(1.6) / 0.12)
save("glass", x)

# Neon zap: mains hum crackling into a spark.
t = T(0.6)
sq = np.sign(np.sin(2 * np.pi * 120 * t)) * 0.5 + np.sin(2 * np.pi * 240 * t) * 0.3
crack = rng.normal(0, 1, len(t)) * (rng.uniform(0, 1, len(t)) > 0.93)
x = (sq * 0.5 + hp(crack, 2000) * 1.4) * np.exp(-t / 0.18)
save("zap", x)

# Gate creak: stick-slip pulses through a wooden/metal resonance, pitch sliding.
t = T(1.3)
rate = 55 + 70 * np.sin(np.pi * t / 1.3) + 10 * np.sin(2 * np.pi * 3 * t)
phase = np.cumsum(rate) / SR
pulses = (np.diff(np.floor(phase), prepend=0) > 0).astype(float)
x = bp(pulses, 500, 1600) * 3 + bp(pulses, 1900, 2600) * 1.5
x *= np.minimum(t / 0.05, 1) * np.minimum((1.3 - t) / 0.2, 1)
save("creak", reverb(x, 0.25, 0.06))

# Steam train whistle: a breathy three-note chord with a pitch scoop.
t = T(2.8)
scoop = 1.0 - 0.06 * np.exp(-t / 0.15)
x = np.zeros_like(t)
for f in (370.0, 440.0, 554.0):
    ph = 2 * np.pi * np.cumsum(f * scoop) / SR
    x += np.sin(ph) + 0.3 * np.sin(2 * ph) + 0.12 * np.sin(3 * ph)
breath = bp(rng.normal(0, 1, len(t)), 300, 1500) * 0.6
x = (x / 3 + breath) * np.minimum(t / 0.12, 1) * np.minimum((2.8 - t) / 0.6, 1)
save("horn", reverb(lp(x, 3500), 0.45, 0.13))

# Distant calliope: an original little waltz on a reedy organ, far away.
notes = [  # (semitones from C5, beats)
    (0, 1), (4, 1), (7, 1), (12, 2), (11, 1), (9, 1), (7, 1), (9, 1), (7, 2), (4, 1),
    (5, 1), (9, 1), (12, 1), (14, 2), (12, 1), (11, 1), (7, 1), (11, 1), (7, 2), (2, 1),
    (0, 1), (4, 1), (7, 1), (12, 2), (11, 1), (9, 1), (12, 1), (16, 1), (14, 2), (12, 1),
    (11, 1), (7, 1), (5, 1), (4, 2), (2, 1), (0, 3)]
beat = 0.28
total = sum(b for _, b in notes) * beat + 1.0
x = np.zeros(int(SR * total))
pos = 0.0
bass = [0, 5, 7, 0]
for i, (st, b) in enumerate(notes):
    f = 523.25 * 2 ** (st / 12)
    n = int(b * beat * SR)
    tt = np.arange(n) / SR
    tone = np.sign(np.sin(2 * np.pi * f * tt)) * 0.35 + np.sin(2 * np.pi * f * tt) * 0.4 + np.sin(4 * np.pi * f * tt) * 0.2
    tone *= np.minimum(tt / 0.02, 1) * np.minimum((b * beat - tt) / 0.05, 1) * (1 + 0.15 * np.sin(2 * np.pi * 6 * tt))
    s = int(pos * SR)
    x[s:s + n] += tone
    pos += b * beat
# oom-pah-pah under it
for k in range(int(total / beat) - 3):
    bar = (k // 3) % 4
    f = 130.8 * 2 ** (bass[bar] / 12) * (1 if k % 3 == 0 else 2)
    n = int(beat * 0.6 * SR)
    tt = np.arange(n) / SR
    s = int(k * beat * SR)
    if s + n < len(x):
        x[s:s + n] += np.sin(2 * np.pi * f * tt) * np.exp(-tt / 0.12) * (0.6 if k % 3 == 0 else 0.3)
x = lp(hp(x, 250), 2200)  # far away across the fields
save("calliope", reverb(x, 0.55, 0.15), 0.6)

# Night ambience loop (8 s, seamless): crickets and a faint breeze.
L = 8.0
t = T(L)
x = hp(lp(rng.normal(0, 1, len(t)), 500), 80) * 0.05 * (1 + 0.4 * np.sin(2 * np.pi * t / L))
for c, (f, period, pulses, gain) in enumerate([(4600, 0.62, 3, 0.25), (4250, 0.9, 4, 0.18), (5100, 0.47, 2, 0.12), (3900, 1.6, 6, 0.1)]):
    tt = np.arange(int(0.012 * SR)) / SR
    chirp = np.sin(2 * np.pi * f * tt) * np.sin(np.pi * tt / 0.012)
    period = L / round(L / period)  # whole number of chirps per loop
    start = rng.uniform(0, period)
    k = start
    while k < L:
        for p in range(pulses):
            s = int((k + p * 0.018) * SR) % len(x)
            e = min(s + len(chirp), len(x))
            x[s:e] += chirp[:e - s] * gain
        k += period
save("night", x, 0.5)


# Crowd panic: lots of overlapping voices, muffled, from the TTS voices.
try:
    from piper import PiperVoice
    from piper.config import SynthesisConfig
    vd = os.path.join(os.path.dirname(os.path.abspath(__file__)), "voices")
    v = PiperVoice.load(os.path.join(vd, "voice-en-us-libritts-high/en-us-libritts-high.onnx"))
    shouts = ["Run!", "Help!", "Look out!", "They're everywhere!", "Get to the truck!", "Oh my stars!", "Hurry!", "Somebody help!", "Go, go, go!", "Aaah!"]
    x = np.zeros(int(SR * 3.2))
    for i in range(18):
        buf = io.BytesIO()
        with wave.open(buf, "wb") as w:
            v.synthesize_wav(shouts[i % len(shouts)], w, SynthesisConfig(speaker_id=int(rng.integers(0, 900)), length_scale=0.85))
        buf.seek(0); w = wave.open(buf)
        y = np.frombuffer(w.readframes(w.getnframes()), np.int16).astype(np.float32) / 32768
        if w.getframerate() != SR:
            y = np.interp(np.linspace(0, len(y) - 1, int(len(y) * SR / w.getframerate())), np.arange(len(y)), y)
        s = int(rng.uniform(0, 2.2) * SR)
        e = min(s + len(y), len(x))
        x[s:e] += y[:e - s] * rng.uniform(0.3, 0.8)
    x *= np.minimum(T(3.2) / 0.2, 1) * np.minimum((3.2 - T(3.2)) / 0.6, 1)
    save("crowd", reverb(lp(x, 3000), 0.35, 0.07), 0.7)
except Exception as e:
    print("crowd skipped:", e)
