"""Story sounds: June's hum (the right hymn and the copy's wrong one), the
church phone ringing, breathing on the line, and radio static for the
intermissions.  python tools/make_story_sfx.py <project dir>"""
import os
import sys
import wave
import numpy as np

SR = 22050
rng = np.random.default_rng(56)


def write(path, x):
    x = np.clip(x, -1, 1)
    with wave.open(path, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767 * 0.9).astype(np.int16).tobytes())


def note_freq(n):
    names = {"C": -9, "D": -7, "E": -5, "F": -4, "G": -2, "A": 0, "B": 2}
    return 440.0 * 2 ** ((names[n[0]] + 12 * (int(n[-1]) - 4)) / 12.0)


def hum(notes, beat=0.42, detune=0.0, wobble=0.0, seed=0):
    r = np.random.default_rng(seed)
    out = []
    for n, b in notes:
        dur = b * beat
        t = np.arange(int(dur * SR)) / SR
        f = note_freq(n) * (2 ** (detune * r.uniform(-1, 1) / 12.0))
        vib = 1 + 0.006 * np.sin(2 * np.pi * 5.2 * t) + wobble * np.sin(2 * np.pi * 0.7 * t)
        ph = 2 * np.pi * np.cumsum(f * vib) / SR
        # A closed-mouth hum: strong fundamental, a little 2nd/3rd, soft nasal buzz.
        s = np.sin(ph) + 0.35 * np.sin(2 * ph) + 0.12 * np.sin(3 * ph) + 0.05 * np.sin(5 * ph)
        env = np.minimum(1, t / 0.06) * np.minimum(1, (dur - t) / 0.08)
        out.append(s * env * 0.32)
    x = np.concatenate(out)
    breath = rng.normal(0, 0.01, len(x))
    return x + breath


NEW_BRITAIN = [("D4", 1), ("G4", 2), ("B4", .5), ("G4", .5), ("B4", 2), ("A4", 1), ("G4", 2), ("E4", 1), ("D4", 2),
               ("D4", 1), ("G4", 2), ("B4", .5), ("G4", .5), ("B4", 2), ("A4", 1), ("D5", 3)]
# The copy has the shape of it and none of the sense: every interval upside down.
WRONG = [("D4", 1), ("A3", 2), ("F3", .5), ("A3", .5), ("F3", 2), ("G3", 1), ("A3", 2), ("C4", 1), ("D4", 2),
         ("D4", 1), ("A3", 2), ("F3", .5), ("A3", .5), ("F3", 2), ("G3", 1), ("D3", 3)]


def ring():
    # Two short bursts of a 20 Hz-modulated bell, then silence: a 1950s ring.
    t = np.arange(int(4.0 * SR)) / SR
    on = ((t % 4.0) < 0.4) | (((t % 4.0) > 0.6) & ((t % 4.0) < 1.0))
    bell = np.sin(2 * np.pi * 950 * t) * 0.6 + np.sin(2 * np.pi * 1420 * t) * 0.3
    hammer = 0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 20 * t))
    x = bell * hammer * on * 0.5
    return np.tile(x, 2)


def breath():
    n = int(5.0 * SR)
    t = np.arange(n) / SR
    noise = rng.normal(0, 1, n)
    # Band-limit by a running mean (cheap low-pass), then slow in-out swells.
    k = 40
    lp = np.convolve(noise, np.ones(k) / k, mode="same")
    swell = np.clip(np.sin(2 * np.pi * t / 2.5), 0, None) ** 2
    return lp * swell * 1.2


def static():
    n = int(4.0 * SR)
    white = rng.normal(0, 1, n)
    pink = np.cumsum(white)
    pink -= np.convolve(pink, np.ones(400) / 400, mode="same")
    pink /= np.max(np.abs(pink)) + 1e-9
    crackle = (rng.random(n) < 0.0015) * rng.normal(0, 1.0, n)
    x = pink * 0.25 + white * 0.05 + crackle * 0.6
    # Fold the tail into the head so it loops cleanly.
    f = int(0.2 * SR)
    x[:f] = x[:f] * np.linspace(0, 1, f) + x[-f:] * np.linspace(1, 0, f)
    return x[:-f] * 0.8


def main(proj):
    a = os.path.join(proj, "audio")
    write(os.path.join(a, "hum_real.wav"), hum(NEW_BRITAIN, seed=1))
    write(os.path.join(a, "hum_wrong.wav"), hum(WRONG, beat=0.47, detune=0.35, wobble=0.01, seed=2))
    write(os.path.join(a, "phone_ring.wav"), ring())
    write(os.path.join(a, "breath.wav"), breath())
    write(os.path.join(a, "radio_static.wav"), static())
    print("ok")


if __name__ == "__main__":
    main(sys.argv[1])
