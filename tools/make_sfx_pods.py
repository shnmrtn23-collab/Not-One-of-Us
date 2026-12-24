"""Not One of Us: replaces the weevil-era sounds with pod sounds and a
theremin score.   python3 make_sfx_pods.py <project dir>
  theme   - eerie theremin melody over a low organ drone (loops)
  chitter - a pod's dry, whispering rasp (was the weevil chitter)
  squelch - a pod bursting wetly (was the weevil squelch)
  scream  - the pod person's shriek when it turns
  burn    - TV static swelling to silence (the end-of-night fade)
"""
import os, sys, wave
import numpy as np
from scipy.signal import lfilter, butter

PROJ = sys.argv[1]
SR = 22050
rng = np.random.default_rng(1956)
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


# Theremin theme: a slow, wavering melody (portamento + vibrato) over a drone.
# 16 bars of 4 beats at 66 bpm, written to loop.
beat = 60 / 66
melody = [  # (semitones above A3, beats)
    (7, 2), (8, 1), (7, 1), (3, 4), (5, 2), (7, 1), (8, 1), (12, 4),
    (11, 2), (8, 2), (7, 3), (3, 1), (5, 4), (2, 4),
    (7, 2), (8, 1), (7, 1), (3, 4), (10, 2), (8, 1), (7, 1), (5, 4),
    (3, 2), (2, 2), (0, 8)]
total_beats = sum(b for _, b in melody)
L = total_beats * beat
t = T(L)
# Target pitch curve with glides between notes.
pitch = np.zeros_like(t)
pos = 0
for st, b in melody:
    n = int(b * beat * SR)
    pitch[pos:pos + n] = st
    pos += n
pitch[pos:] = melody[-1][0]
glide = int(0.18 * SR)
k = np.ones(glide) / glide
pitch = np.convolve(np.concatenate([np.full(glide, pitch[0]), pitch]), k, mode="same")[glide:]
f = 220.0 * 2 ** (pitch / 12) * (1 + 0.012 * np.sin(2 * np.pi * 5.5 * t))
ph = 2 * np.pi * np.cumsum(f) / SR
lead = np.sin(ph) * 0.8 + np.sin(2 * ph) * 0.12
# Breathe in and out with each note.
env = np.ones_like(t)
pos = 0
for st, b in melody:
    n = int(b * beat * SR)
    e = np.minimum(np.arange(n) / (0.12 * SR), 1) * np.minimum((n - np.arange(n)) / (0.25 * SR), 1)
    env[pos:pos + n] = 0.55 + 0.45 * e
    pos += n
lead *= env
drone = sum(np.sin(2 * np.pi * fr * t) * a for fr, a in [(55.0, 0.5), (82.4, 0.25), (110.0, 0.15)])
drone *= 0.7 + 0.3 * np.sin(2 * np.pi * t / (L / 2))
x = lead * 0.7 + drone * 0.45
fade = int(0.4 * SR)  # cross-fade the ends so it loops cleanly
x[:fade] *= np.linspace(0.6, 1, fade); x[-fade:] *= np.linspace(1, 0.6, fade)
save("theme", lp(x, 3500), 0.7)

# Pod rasp: a dry, breathy whisper with a clicking husk.
t = T(0.9)
breath = bp(rng.normal(0, 1, len(t)), 1800, 5200) * (np.sin(np.pi * t / 0.9) ** 2)
clicks = np.zeros_like(t)
for c in rng.uniform(0.05, 0.8, 9):
    s = int(c * SR); n = int(0.01 * SR)
    clicks[s:s + n] += rng.normal(0, 1, n) * np.exp(-np.arange(n) / (0.002 * SR))
save("chitter", breath * 0.8 + hp(clicks, 1500) * 0.7)

# Pod burst: a fibrous tear, a wet pop and a hiss of spores.
t = T(0.8)
tear = bp(rng.normal(0, 1, len(t)), 400, 2500) * np.exp(-t / 0.06) * (1 + np.sign(np.sin(2 * np.pi * 70 * t)))
pop = lp(rng.normal(0, 1, len(t)), 700) * np.exp(-t / 0.04) * 2
hiss = hp(rng.normal(0, 1, len(t)), 3000) * np.exp(-np.maximum(t - 0.08, 0) / 0.25) * (t > 0.08) * 0.5
save("squelch", tear + pop + hiss)

# The shriek: a rising, warbling, inhuman wail (thin, nasal, then a rasp).
t = T(1.4)
f0 = 600 + 900 * (1 - np.exp(-t / 0.25)) + 60 * np.sin(2 * np.pi * 9 * t)
ph = 2 * np.pi * np.cumsum(f0) / SR
voice = np.sign(np.sin(ph)) * 0.4 + np.sin(ph) * 0.4 + np.sin(2 * ph + 0.3) * 0.3
voice = bp(voice, 700, 4500)
rasp = bp(rng.normal(0, 1, len(t)), 2000, 6000) * 0.35
env = np.minimum(t / 0.08, 1) * np.minimum((1.4 - t) / 0.5, 1)
save("scream", (voice + rasp) * env)

# Static: TV snow swelling up, then cutting to silence.
t = T(2.2)
snow = hp(rng.normal(0, 1, len(t)), 400) * np.minimum(t / 1.2, 1) * (t < 1.9)
hum = np.sin(2 * np.pi * 60 * t) * 0.15 * (t < 1.9)
save("burn", snow + hum, 0.75)
