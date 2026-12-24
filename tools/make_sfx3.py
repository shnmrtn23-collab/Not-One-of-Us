"""Reel 3 sound effects: spit, splat, wings buzz, coaster lift clacks, coaster
rush, and a looping midway calliope.   python3 make_sfx3.py <project dir>"""
import os, sys, wave
import numpy as np
from scipy.signal import lfilter, butter

PROJ = sys.argv[1]
SR = 22050
rng = np.random.default_rng(11)
T = lambda s: np.arange(int(SR * s)) / SR


def save(name, x, peak=0.9):
    x = x / (np.max(np.abs(x)) or 1) * peak
    with wave.open(os.path.join(PROJ, "audio", name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((np.clip(x, -1, 1) * 32767).astype(np.int16).tobytes())
    print("%-8s %.2fs" % (name, len(x) / SR))


def bp(x, lo, hi):
    b, a = butter(2, [lo / (SR / 2), hi / (SR / 2)], "band"); return lfilter(b, a, x)
def lp(x, f):
    b, a = butter(2, f / (SR / 2)); return lfilter(b, a, x)
def hp(x, f):
    b, a = butter(2, f / (SR / 2), "high"); return lfilter(b, a, x)


# Spit: a wet hork - a gurgle rising into a sharp ptoo.
t = T(0.5)
gurgle = bp(rng.normal(0, 1, len(t)), 200, 900) * (1 + np.sin(2 * np.pi * 28 * t)) * np.exp(-((t - 0.15) / 0.1) ** 2)
ptoo = bp(rng.normal(0, 1, len(t)), 900, 3500) * np.exp(-((t - 0.33) / 0.03) ** 2) * 2.5
save("spit", gurgle + ptoo)

# Splat: a thick wet slap.
t = T(0.45)
slap = lp(rng.normal(0, 1, len(t)), 1400) * np.exp(-t / 0.05) * 2
drip = sum(np.sin(2 * np.pi * f * t) * np.exp(-((t - d) / 0.015) ** 2) for f, d in [(900, 0.12), (1300, 0.2), (700, 0.3)])
save("splat", slap + drip * 0.4)

# Wings: a swarm drone that swells (many detuned buzzing saws).
t = T(4.0)
x = np.zeros_like(t)
for i in range(14):
    f = rng.uniform(110, 190)
    ph = 2 * np.pi * np.cumsum(f * (1 + 0.03 * np.sin(2 * np.pi * rng.uniform(3, 9) * t))) / SR
    x += ((ph / (2 * np.pi)) % 1.0 - 0.5)
x = bp(x, 150, 2500) * np.minimum(t / 1.2, 1) * np.minimum((4.0 - t) / 1.0, 1)
save("buzz", x, 0.8)

# Lift hill: a chain-dog clack-clack-clack, ~8 s.
L = 8.5
x = np.zeros(int(SR * L))
k = 0.0
while k < L - 0.1:
    s = int(k * SR); n = int(0.06 * SR)
    tt = np.arange(n) / SR
    click = (bp(rng.normal(0, 1, n), 1500, 4500) * 1.2 + np.sin(2 * np.pi * 420 * tt) * 0.5) * np.exp(-tt / 0.012)
    x[s:s + n] += click
    k += 0.18 + 0.02 * np.sin(k)
x += lp(rng.normal(0, 0.05, len(x)), 250)  # chain rumble
save("lift", x)

# Coaster rush: wind roaring up, the wheels rattling, then easing.
t = T(4.5)
wind = bp(rng.normal(0, 1, len(t)), 250, 2200) * np.minimum(t / 0.6, 1) * np.exp(-np.maximum(t - 2.5, 0) / 1.2)
rattle = bp(rng.normal(0, 1, len(t)), 80, 400) * (0.6 + 0.4 * np.sign(np.sin(2 * np.pi * 14 * t))) * 0.8
save("rush", wind + rattle * np.minimum(t / 0.3, 1) * np.exp(-t / 3.0))

# Midway loop: a brighter calliope tune that loops cleanly (12 beats/bar).
notes = [(7, 1), (12, 1), (16, 1), (19, 2), (16, 1), (14, 1), (12, 1), (9, 1), (12, 2), (7, 1),
         (5, 1), (9, 1), (12, 1), (17, 2), (14, 1), (12, 1), (11, 1), (7, 1), (11, 2), (7, 1),
         (7, 1), (12, 1), (16, 1), (19, 2), (21, 1), (19, 1), (16, 1), (12, 1), (14, 2), (11, 1),
         (12, 1), (7, 1), (4, 1), (0, 3)]
beat = 0.24
beats = sum(b for _, b in notes)
total = beats * beat
x = np.zeros(int(SR * total))
pos = 0.0
for st, b in notes:
    f = 392.0 * 2 ** ((st - 7) / 12)
    n = int(b * beat * SR); tt = np.arange(n) / SR
    tone = (np.sign(np.sin(2 * np.pi * f * tt)) * 0.3 + np.sin(2 * np.pi * f * tt) * 0.45 + np.sin(4 * np.pi * f * tt) * 0.15)
    tone *= np.minimum(tt / 0.015, 1) * np.minimum((b * beat - tt) / 0.04, 1) * (1 + 0.12 * np.sin(2 * np.pi * 6.5 * tt))
    s = int(pos * SR)
    x[s:s + n] += tone[:len(x) - s]
    pos += b * beat
bass = [0, 5, 7, 0]
for k in range(beats):
    bar = (k // 3) % 4
    f = 98.0 * 2 ** (bass[bar] / 12) * (1 if k % 3 == 0 else 2)
    n = int(beat * 0.6 * SR); tt = np.arange(n) / SR
    s = int(k * beat * SR)
    x[s:s + n] += (np.sin(2 * np.pi * f * tt) * np.exp(-tt / 0.1) * (0.55 if k % 3 == 0 else 0.28))[:len(x) - s]
x = lp(hp(x, 200), 3200)
# Fold the tail onto the head so the loop is seamless.
save("midway", x, 0.6)
