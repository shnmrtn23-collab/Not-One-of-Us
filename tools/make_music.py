"""Synthesizes the music loops for Not One of Us (1950s sci-fi B-movie style:
theremin, pizzicato bass, tremolo strings, timpani, calliope, pulses).

  python3 make_music.py <project dir>

Writes audio/m_*.wav (22.05 kHz mono, seamless loops). Each track is built
on a tempo grid; the tail past the loop point is folded back onto the start
so the loop has no click."""
import os, sys, wave
import numpy as np

SR = 22050
OUT = os.path.join(sys.argv[1] if len(sys.argv) > 1 else ".", "audio")
rng = np.random.default_rng(1956)

NOTE = {n: i for i, n in enumerate(["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"])}
def hz(name):
    """'A3', 'C#4' -> frequency."""
    n, o = (name[:-1], int(name[-1]))
    return 440.0 * 2 ** ((NOTE[n] + 12 * (o + 1) - 69) / 12.0)


class Track:
    def __init__(self, bpm, bars, beats_per_bar=4):
        self.bpm = bpm
        self.beat = 60.0 / bpm
        self.length = bars * beats_per_bar * self.beat
        self.n = int(self.length * SR)
        self.buf = np.zeros(self.n + SR * 4)

    def add(self, t_beats, sig, gain=1.0):
        i = int(t_beats * self.beat * SR)
        j = min(len(self.buf), i + len(sig))
        if i < len(self.buf):
            self.buf[i:j] += sig[: j - i] * gain

    def render(self):
        out = self.buf[: self.n].copy()
        tail = self.buf[self.n:]
        out[: len(tail)] += tail  # fold the tail into the start: seamless loop
        out /= max(1e-6, np.max(np.abs(out))) / 0.85
        return out


def env(n, a=0.01, r=0.1, s=1.0):
    t = np.arange(n) / SR
    e = np.minimum(1.0, t / max(a, 1e-4))
    rel = np.clip((n / SR - t) / max(r, 1e-4), 0, 1)
    return e * rel * s


def lowpass(x, cutoff):
    """One-pole low-pass."""
    from scipy.signal import lfilter
    a = np.exp(-2 * np.pi * cutoff / SR)
    return lfilter([1 - a], [1, -a], x)


def noise(n):
    return rng.uniform(-1, 1, n)


# --- Instruments ------------------------------------------------------------

def theremin(notes, beat, glide=0.12, vib=5.6, depth=0.007):
    """notes: list of (freq or None, beats). A gliding, wobbling sine."""
    total = int(sum(b for _, b in notes) * beat * SR)
    f = np.zeros(total)
    amp = np.zeros(total)
    i = 0
    prev = notes[0][0] or 440.0
    for fr, b in notes:
        n = int(b * beat * SR)
        if fr is None:
            amp[i:i + n] = 0.0
            f[i:i + n] = prev
        else:
            g = min(n, int(glide * SR))
            f[i:i + n] = fr
            f[i:i + g] = np.linspace(prev, fr, g)
            amp[i:i + n] = 1.0
            prev = fr
        i += n
    amp = np.convolve(amp, np.ones(int(0.08 * SR)) / int(0.08 * SR), mode="same")
    t = np.arange(total) / SR
    f = f * (1 + depth * np.sin(2 * np.pi * vib * t))
    ph = 2 * np.pi * np.cumsum(f) / SR
    return (np.sin(ph) + 0.15 * np.sin(2 * ph)) * amp


def pizz(f, dur=0.6):
    n = int(dur * SR)
    t = np.arange(n) / SR
    s = sum(np.sin(2 * np.pi * f * k * t) * np.exp(-t * (6 + 5 * k)) / k for k in range(1, 6))
    return s * env(n, 0.003, 0.05)


def pad(freqs, dur, trem=0.0, bright=6):
    n = int(dur * SR)
    t = np.arange(n) / SR
    s = np.zeros(n)
    for f in freqs:
        for det in (-0.004, 0.0, 0.004):
            for k in range(1, bright):
                s += np.sin(2 * np.pi * f * (1 + det) * k * t + k) / (k * k)
    if trem:
        s *= 0.65 + 0.35 * np.sin(2 * np.pi * trem * t)
    return s / (len(freqs) * 3) * env(n, 0.4, 0.4)


def timpani(f, dur=1.2):
    n = int(dur * SR)
    t = np.arange(n) / SR
    fr = f * (1 + 0.25 * np.exp(-t * 18))
    s = np.sin(2 * np.pi * np.cumsum(fr) / SR) * np.exp(-t * 3.2)
    hit = lowpass(noise(min(n, 2400)), 900) * np.exp(-np.arange(min(n, 2400)) / 400)
    s[: len(hit)] += hit * 0.6
    return s


def brush(dur=0.18):
    n = int(dur * SR)
    return lowpass(noise(n), 4000) * np.exp(-np.arange(n) / (0.05 * SR))


def calliope(f, dur, trem=6.0):
    n = int(dur * SR)
    t = np.arange(n) / SR
    s = sum(np.sin(2 * np.pi * f * k * t) / k for k in (1, 3, 5, 7))
    s *= 0.8 + 0.2 * np.sin(2 * np.pi * trem * t)
    return s * env(n, 0.02, 0.06)


def clank(f=320, dur=0.5):
    n = int(dur * SR)
    t = np.arange(n) / SR
    s = sum(np.sin(2 * np.pi * f * r * t) * np.exp(-t * (7 + 4 * i)) for i, r in enumerate((1.0, 2.76, 5.4, 8.93)))
    return s * env(n, 0.001, 0.05)


def pulse(f, dur, width=0.3):
    n = int(dur * SR)
    t = np.arange(n) / SR
    ph = (f * t) % 1.0
    s = np.where(ph < width, 1.0, -1.0) * 0.5
    return lowpass(s, 2200) * np.exp(-t * 4) * env(n, 0.002, 0.03)


def thump(dur=0.35):
    n = int(dur * SR)
    t = np.arange(n) / SR
    return np.sin(2 * np.pi * 52 * t * (1 + 0.8 * np.exp(-t * 30))) * np.exp(-t * 9)


def ping(f, dur=0.8):
    n = int(dur * SR)
    t = np.arange(n) / SR
    return np.sin(2 * np.pi * f * t) * np.exp(-t * 7)


def brass(freqs, dur):
    n = int(dur * SR)
    t = np.arange(n) / SR
    s = np.zeros(n)
    for f in freqs:
        for k in range(1, 9):
            s += np.sin(2 * np.pi * f * k * t) / k * np.exp(-max(0, k - 3) * 0.4)
    return s / len(freqs) * env(n, 0.03, 0.12) * (0.7 + 0.3 * np.exp(-t * 6))


# --- Tracks -----------------------------------------------------------------

def farm():
    tr = Track(72, 16)
    bass = ["A2", "E2", "A2", "C3", "D3", "A2", "E2", "E2"] * 2
    for bar, nname in enumerate(bass):
        for b in range(4):
            f = hz(nname) * (1.0 if b % 2 == 0 else 1.5)
            tr.add(bar * 4 + b, pizz(f, 0.7), 0.55)
    chords = [["A3", "C4", "E4"], ["E3", "G#3", "B3"], ["D3", "F3", "A3"], ["E3", "G#3", "B3"]] * 4
    for i, c in enumerate(chords):
        tr.add(i * 4, pad([hz(x) for x in c], tr.beat * 4.2), 0.35)
    mel = [("E5", 4), ("C5", 2), ("D5", 2), ("E5", 3), ("F5", 1), ("E5", 4), (None, 4),
           ("A4", 4), ("C5", 2), ("B4", 2), ("G#4", 6), (None, 2), ("A4", 3), ("B4", 1), ("C5", 4), ("B4", 4), ("A4", 8), (None, 8)]
    tr.add(0, theremin([(hz(n) if n else None, b) for n, b in mel], tr.beat), 0.45)
    return tr.render()


def creek():
    tr = Track(96, 16)
    for bar in range(16):
        root = ["D3", "D3", "A2", "A#2"][bar % 4]
        for b in range(8):
            tr.add(bar * 4 + b * 0.5, pizz(hz(root) * (1, 1.5, 2, 1.5)[b % 4], 0.35), 0.4)
    for i, c in enumerate([["D3", "F3", "A3"], ["A2", "C#3", "E3"], ["A#2", "D3", "F3"], ["A2", "C#3", "E3"]] * 4):
        tr.add(i * 4, pad([hz(x) for x in c], tr.beat * 4.2, trem=8.0), 0.4)
    for k in range(40):
        tr.add(rng.uniform(0, 64), ping(rng.uniform(1400, 2600), 0.5), 0.12)
    mel = [(None, 8), ("A4", 3), ("F4", 1), ("D4", 4), ("E4", 2), ("F4", 2), ("A4", 4), (None, 8),
           ("D5", 4), ("C#5", 2), ("A4", 2), ("A#4", 6), ("A4", 2), ("A4", 8), (None, 8)]
    tr.add(0, theremin([(hz(n) if n else None, b) for n, b in mel], tr.beat), 0.38)
    return tr.render()


def town():
    tr = Track(108, 16)
    roots = ["E2", "E2", "C2", "B1"] * 4
    for bar, r in enumerate(roots):
        for b in range(8):
            tr.add(bar * 4 + b * 0.5, pad([hz(r) * 2], tr.beat * 0.45, bright=8), 0.5)
        tr.add(bar * 4 + 1, brush(), 0.35)
        tr.add(bar * 4 + 3, brush(), 0.35)
        if bar % 2 == 1:
            tr.add(bar * 4 + 3.5, brass([hz(r) * 4, hz(r) * 4 * 1.19], tr.beat * 0.5), 0.3)
    mel = [(None, 16), ("B4", 2), ("C5", 2), ("B4", 4), ("G4", 4), ("F#4", 4), ("E4", 8), (None, 8), ("E5", 4), ("D#5", 4), ("B4", 8)]
    tr.add(0, theremin([(hz(n) if n else None, b) for n, b in mel], tr.beat), 0.35)
    return tr.render()


def mill():
    tr = Track(100, 16)
    patt = [0, 0.75, 1.5, 2, 3, 3.5]
    for bar in range(16):
        for k, b in enumerate(patt):
            tr.add(bar * 4 + b, clank(260 if k % 2 == 0 else 410, 0.4), 0.35)
        tr.add(bar * 4, timpani(hz("D2"), 1.0), 0.5 if bar % 2 == 0 else 0.3)
    for i in range(4):
        tr.add(i * 16, pad([hz("D2"), hz("G#2")], tr.beat * 16.4, bright=10), 0.45)
    mel = [(None, 32), ("D5", 6), ("G#4", 2), ("A4", 8), ("F4", 6), ("D4", 2), ("D4", 8)]
    tr.add(0, theremin([(hz(n) if n else None, b) for n, b in mel], tr.beat, depth=0.012), 0.3)
    return tr.render()


def fair():
    tr = Track(132, 24, 3)
    bass = ["A2", "E2", "D2", "E2"] * 6
    chords = {"A2": ["C4", "E4", "A4"], "E2": ["B3", "E4", "G#4"], "D2": ["D4", "F4", "A4"]}
    for bar, r in enumerate(bass):
        tr.add(bar * 3, pizz(hz(r), 0.5), 0.6)
        for b in (1, 2):
            tr.add(bar * 3 + b, sum(calliope(hz(x), tr.beat * 0.5) for x in chords[r]) / 3, 0.25)
    mel = ["E5", "E5", "F5", "E5", "D5", "C5", "B4", "C5", "D5", "C5", "B4", "A4",
           "E5", "G#5", "A5", "B5", "A5", "E5", "F5", "E5", "D5", "C5", "B4", "A4"]
    for i, nname in enumerate(mel):
        # Slightly out of tune, like a calliope left out in the rain.
        tr.add(i * 3, calliope(hz(nname) * (1 + rng.uniform(-0.012, 0.012)), tr.beat * 2.6), 0.4)
    return tr.render()


def bunker():
    tr = Track(70, 12)
    for bar in range(12):
        tr.add(bar * 4, thump(), 0.7)
        tr.add(bar * 4 + 0.35, thump(), 0.45)
        tr.add(bar * 4 + 2, thump(), 0.6)
        tr.add(bar * 4 + 2.35, thump(), 0.4)
        for b in range(4):
            tr.add(bar * 4 + b + 0.5, clank(1800, 0.12), 0.06)
    tr.add(0, pad([hz("C2"), hz("F#2")], tr.beat * 48.5, bright=7), 0.5)
    mel = [(None, 12), ("F#4", 6), ("G4", 2), ("F#4", 8), (None, 8), ("C5", 6), ("B4", 2), ("C5", 4)]
    tr.add(0, theremin([(hz(n) if n else None, b) for n, b in mel], tr.beat, depth=0.015), 0.3)
    return tr.render()


def ship():
    tr = Track(120, 16)
    arp = ["E3", "B3", "E4", "G4", "F#4", "E4", "B3", "G3"]
    roots = [1.0, 1.0, 0.8909, 0.9439]  # E, E, D, D#-ish: alien
    for bar in range(16):
        for k in range(8):
            tr.add(bar * 4 + k * 0.5, pulse(hz(arp[k]) * roots[bar % 4], tr.beat * 0.45, 0.25 + 0.2 * (k % 2)), 0.3)
        if bar % 2 == 0:
            tr.add(bar * 4, timpani(hz("E2"), 1.4), 0.5)
    tr.add(0, pad([hz("E2"), hz("A#2")], tr.beat * 64.5, bright=9, trem=0.25), 0.35)
    mel = [(None, 16), ("B5", 4), ("A#5", 4), ("E5", 8), (None, 8), ("G5", 4), ("F#5", 2), ("E5", 2), ("D#5", 8), ("E5", 8)]
    tr.add(0, theremin([(hz(n) if n else None, b) for n, b in mel], tr.beat, depth=0.01), 0.35)
    return tr.render()


def boss():
    tr = Track(138, 16)
    roots = ["C2", "C2", "C#2", "B1"] * 4
    for bar, r in enumerate(roots):
        for k in range(8):
            tr.add(bar * 4 + k * 0.5, timpani(hz(r) * (2 if k % 4 == 3 else 1), 0.5), 0.45 if k % 2 == 0 else 0.3)
        tr.add(bar * 4 + 1, brush(0.12), 0.5)
        tr.add(bar * 4 + 3, brush(0.12), 0.5)
        if bar % 2 == 0:
            tr.add(bar * 4, brass([hz(r) * 4, hz(r) * 4 * 1.189, hz(r) * 4 * 1.414], tr.beat * 1.5), 0.4)
            tr.add(bar * 4 + 2.5, brass([hz(r) * 4 * 1.059, hz(r) * 4 * 1.26], tr.beat * 1.2), 0.35)
    mel = [("C6", 3), ("B5", 1), ("G5", 4), ("F#5", 4), ("C6", 2), ("C#6", 2), ("C6", 8), (None, 8),
           ("G5", 3), ("F#5", 1), ("D#5", 4), ("C5", 8), (None, 8), ("C6", 4), ("F#6", 4)]
    tr.add(0, theremin([(hz(n) if n else None, b) for n, b in mel], tr.beat, glide=0.2, depth=0.012), 0.4)
    return tr.render()


TRACKS = {"m_farm": farm, "m_creek": creek, "m_town": town, "m_mill": mill, "m_fair": fair,
          "m_bunker": bunker, "m_ship": ship, "boss": boss}


def write(name, x):
    path = os.path.join(OUT, name + ".wav")
    pcm = (np.clip(x, -1, 1) * 32767).astype(np.int16)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    print("%-10s %5.1fs  %s" % (name, len(x) / SR, path))


if __name__ == "__main__":
    only = sys.argv[2:] or list(TRACKS)
    for name in only:
        write(name, TRACKS[name]())
