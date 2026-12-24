"""Night ambience for Cotton Hollow, synthesised (no samples).

Loops (seamless, 24 s):
  amb_field   crickets, katydids, a breath of wind       (farms, fields)
  amb_creek   spring peepers, a bullfrog, water, crickets (the creek, the pond)
  amb_woods   crickets, tree frogs, wind in the pines    (Route 9, the mill)
  amb_town    sparse crickets, a power-line hum, wind    (Main Street, the square)
One-shots, played far off at random by scenery/ambient_life.gd:
  dog_far, owl, whippoorwill, bullfrog, screech

  python tools/make_ambience.py <project dir>
"""
import os
import sys
import wave

import numpy as np

SR = 22050
LOOP = 24.0
rng = np.random.default_rng(1956)


def write(path, x, gain=0.9):
    x = x / max(1e-6, np.max(np.abs(x))) * gain
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((np.clip(x, -1, 1) * 32767).astype(np.int16).tobytes())


def t_of(sec):
    return np.arange(int(sec * SR)) / SR


def lowpass(x, cutoff):
    a = np.exp(-2 * np.pi * cutoff / SR)
    y = np.empty_like(x)
    acc = 0.0
    for i in range(len(x)):  # small loops only (one-shots); loops use fft_band
        acc = (1 - a) * x[i] + a * acc
        y[i] = acc
    return y


def fft_band(x, lo, hi):
    """Band-pass by FFT. Circular, so it keeps a loop seamless."""
    f = np.fft.rfft(x)
    fr = np.fft.rfftfreq(len(x), 1 / SR)
    mask = ((fr >= lo) & (fr <= hi)).astype(float)
    # soft edges
    edge = 0.15
    mask = np.where((fr > lo * (1 - edge)) & (fr < lo), (fr - lo * (1 - edge)) / (lo * edge), mask)
    mask = np.where((fr < hi * (1 + edge)) & (fr > hi), 1 - (fr - hi) / (hi * edge), mask)
    return np.fft.irfft(f * np.clip(mask, 0, 1), len(x))


def place(buf, start, x):
    """Add x into buf at sample `start`, wrapping round the end (loops)."""
    n = len(buf)
    idx = (np.arange(len(x)) + start) % n
    np.add.at(buf, idx, x)


def cricket(buf, freq, rate, amp, pulses=3):
    """A field cricket: trains of short tone pulses."""
    n = len(buf)
    t0 = rng.uniform(0, 1.0)
    pulse = t_of(0.018)
    env = np.sin(np.pi * pulse / pulse[-1]) ** 2
    tone = np.sin(2 * np.pi * freq * pulse) * env
    t = t0
    while t < LOOP:
        for k in range(pulses):
            place(buf, int((t + k * 0.032) * SR), tone * amp * rng.uniform(0.8, 1.0))
        t += rate * rng.uniform(0.85, 1.15)


def katydid(buf, amp):
    """"Ka-ty-did": three rasps of filtered noise every couple of seconds."""
    t = rng.uniform(0, 2)
    while t < LOOP:
        for k, ln in enumerate((0.07, 0.06, 0.09)):
            r = rng.normal(0, 1, int(ln * SR))
            r *= np.sin(np.pi * np.arange(len(r)) / len(r))
            r *= (np.sin(2 * np.pi * 180 * np.arange(len(r)) / SR) > 0)  # rasp
            place(buf, int((t + k * 0.13) * SR), r * amp)
        t += rng.uniform(1.6, 2.6)


def peeper(buf, amp):
    """Spring peeper: a short rising whistle, again and again."""
    t = rng.uniform(0, 1)
    f0 = rng.uniform(2600, 3000)
    while t < LOOP:
        tt = t_of(0.12)
        f = f0 + 400 * tt / tt[-1]
        ph = 2 * np.pi * np.cumsum(f) / SR
        env = np.sin(np.pi * tt / tt[-1])
        place(buf, int(t * SR), np.sin(ph) * env * amp)
        t += rng.uniform(0.7, 1.4)


def bullfrog_call(sec=1.1):
    """"Jug-o-rum": a low throaty drone with harmonics, twice."""
    out = np.zeros(int(sec * SR))
    for k, (st, ln, f) in enumerate(((0.0, 0.45, 115), (0.55, 0.5, 95))):
        tt = t_of(ln)
        env = np.sin(np.pi * tt / ln) ** 0.6
        sig = sum(np.sin(2 * np.pi * f * h * tt) / h for h in range(1, 7))
        sig *= 1 + 0.6 * np.sin(2 * np.pi * 28 * tt)  # the throat flutter
        s0 = int(st * SR)
        out[s0:s0 + len(tt)] += sig * env
    return out


def wind(amp, lo=80, hi=500):
    w = fft_band(rng.normal(0, 1, int(LOOP * SR)), lo, hi)
    slow = fft_band(rng.normal(0, 1, int(LOOP * SR)), 0.02, 0.25)
    slow = (slow - slow.min()) / (np.ptp(slow) + 1e-9)
    return w / (np.max(np.abs(w)) + 1e-9) * amp * (0.3 + 0.7 * slow)


def loop_field():
    b = np.zeros(int(LOOP * SR))
    for i in range(22):
        cricket(b, rng.uniform(4300, 5200), rng.uniform(0.45, 0.8), rng.uniform(0.05, 0.25))
    for i in range(5):
        katydid(b, rng.uniform(0.05, 0.12))
    b += wind(0.12)
    return b


def loop_creek():
    b = np.zeros(int(LOOP * SR))
    for i in range(18):
        peeper(b, rng.uniform(0.05, 0.22))
    for i in range(8):
        cricket(b, rng.uniform(4200, 5000), rng.uniform(0.5, 0.9), rng.uniform(0.03, 0.1))
    for st in (3.0, 14.5):
        place(b, int(st * SR), bullfrog_call() * 0.5)
    water = fft_band(rng.normal(0, 1, len(b)), 300, 2500)
    gurgle = fft_band(rng.normal(0, 1, len(b)), 1, 6)
    b += water / np.max(np.abs(water)) * 0.12 * (0.6 + 0.4 * np.tanh(gurgle * 3))
    return b


def loop_woods():
    b = np.zeros(int(LOOP * SR))
    for i in range(14):
        cricket(b, rng.uniform(4000, 4900), rng.uniform(0.5, 0.9), rng.uniform(0.04, 0.18))
    for i in range(6):  # tree frogs: a fast trill
        t = rng.uniform(0, LOOP)
        tt = t_of(rng.uniform(0.6, 1.2))
        trill = np.sin(2 * np.pi * 1800 * tt) * (np.sin(2 * np.pi * 22 * tt) > 0.3)
        place(b, int(t * SR), trill * np.sin(np.pi * tt / tt[-1]) * rng.uniform(0.05, 0.12))
    b += wind(0.22, 120, 900)  # wind in the pines: higher and hissier
    return b


def loop_town():
    b = np.zeros(int(LOOP * SR))
    for i in range(7):
        cricket(b, rng.uniform(4400, 5100), rng.uniform(0.6, 1.0), rng.uniform(0.04, 0.12))
    tt = np.arange(len(b)) / SR
    hum = sum(np.sin(2 * np.pi * 60 * h * tt) / (h * h) for h in (1, 2, 3, 5))
    b += hum * 0.015
    b += wind(0.08)
    return b


def dog_far():
    out = np.zeros(int(2.4 * SR))
    for st in (0.0, 0.42, 1.3):
        tt = t_of(0.22)
        f = 480 + 200 * np.exp(-tt * 18)
        ph = 2 * np.pi * np.cumsum(f) / SR
        voiced = sum(np.sin(ph * h) / h for h in range(1, 6))
        noise = rng.normal(0, 0.4, len(tt))
        env = np.exp(-tt * 9) * (1 - np.exp(-tt * 300))
        s0 = int(st * SR)
        out[s0:s0 + len(tt)] += (voiced + noise) * env
    out = lowpass(out, 1200)  # far away
    echo = np.zeros_like(out)
    d = int(0.28 * SR)
    echo[d:] = out[:-d] * 0.35
    return out + echo


def owl():
    out = np.zeros(int(2.6 * SR))
    for st, ln in ((0.0, 0.35), (0.5, 0.18), (0.75, 0.18), (1.05, 0.6)):
        tt = t_of(ln)
        f = 380 - 40 * tt / ln
        ph = 2 * np.pi * np.cumsum(f) / SR
        env = np.sin(np.pi * tt / ln) ** 1.5
        s0 = int(st * SR)
        out[s0:s0 + len(tt)] += (np.sin(ph) + 0.15 * np.sin(2 * ph)) * env
    return lowpass(out, 900)


def whippoorwill():
    """"Whip-poor-WILL": three whistled notes, the last swooping up."""
    out = np.zeros(int(1.3 * SR))
    for st, ln, f0, f1 in ((0.0, 0.12, 2200, 2600), (0.2, 0.1, 1700, 1600), (0.38, 0.28, 1800, 3100)):
        tt = t_of(ln)
        f = f0 + (f1 - f0) * (tt / ln) ** 1.5
        ph = 2 * np.pi * np.cumsum(f) / SR
        s0 = int(st * SR)
        out[s0:s0 + len(tt)] += np.sin(ph) * np.sin(np.pi * tt / ln)
    return out


def screech():
    """A screech owl's wavering whinny - the eeriest thing in a Georgia night."""
    tt = t_of(1.6)
    f = 1300 - 500 * tt / tt[-1] + 120 * np.sin(2 * np.pi * 11 * tt)
    ph = 2 * np.pi * np.cumsum(f) / SR
    env = np.sin(np.pi * tt / tt[-1]) ** 0.8
    return lowpass(np.sin(ph) * env, 2500)


def main(root):
    out = os.path.join(root, "audio")
    for name, fn in (("amb_field", loop_field), ("amb_creek", loop_creek), ("amb_woods", loop_woods), ("amb_town", loop_town)):
        write(os.path.join(out, name + ".wav"), fn(), 0.7)
    for name, fn in (("dog_far", dog_far), ("owl", owl), ("whippoorwill", whippoorwill), ("bullfrog", bullfrog_call), ("screech", screech)):
        write(os.path.join(out, name + ".wav"), fn(), 0.85)
    print("ambience written")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else ".")
