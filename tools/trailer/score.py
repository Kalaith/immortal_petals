"""The trailer's music, made from nothing: war drums, a plucked guqin and a bowed lead, 120 beats
a minute on the five notes D F G A C, stereo at 48 kHz. `make(at, seconds)` is told where each
part of the cut begins, in seconds (see cut.py)."""
import numpy as np
from scipy.signal import butter, fftconvolve, lfilter, sosfilt

RATE = 48000
BEAT = 0.5
rng = np.random.default_rng(7)


def hz(note):
    return 440.0 * 2 ** ((note - 69) / 12)


def times(seconds):
    return np.arange(int(seconds * RATE)) / RATE


def filtered(x, kind, cut, order=2):
    return sosfilt(butter(order, cut, kind, fs=RATE, output="sos"), x)


def noise(seconds):
    return rng.standard_normal(int(seconds * RATE))


def saw(f, t):
    """`f` may glide: a number, or one for every sample."""
    turn = 2 * np.pi * np.cumsum(np.broadcast_to(f, t.shape)) / RATE
    top = float(np.max(f))
    return 0.6 * sum(np.sin(turn * n + n) / n for n in range(1, min(20, int(8000 / top)) + 1))


class Track:
    def __init__(self, seconds):
        self.dry = np.zeros((int(seconds * RATE), 2))
        self.wet = np.zeros_like(self.dry)

    def add(self, at, x, gain=1.0, pan=0.0, room=0.2):
        i = max(int(at * RATE), 0)
        x = x[: max(len(self.dry) - i, 0)]
        two = np.stack([x * np.sqrt((1 - pan) / 2), x * np.sqrt((1 + pan) / 2)], 1) * gain * 1.414
        self.dry[i:i + len(x)] += two
        self.wet[i:i + len(x)] += two * room

    def mixed(self):
        t = times(2.8)
        hall = np.stack([filtered(noise(2.8), "low", 4500) * np.exp(-t * 2.1) for _ in range(2)], 1)
        hall /= np.sqrt((hall ** 2).sum(0))
        wet = np.stack([fftconvolve(self.wet[:, c], hall[:, c])[: len(self.dry)] for c in range(2)], 1)
        return np.stack([filtered(c, "high", 30) for c in (self.dry + wet).T], 1)


def taiko(f=62.0, long=0.9, skin=0.5):
    t = times(long)
    body = np.sin(2 * np.pi * np.cumsum(f + f * 0.9 * np.exp(-t * 30)) / RATE) * np.exp(-t * 6)
    over = np.sin(2 * np.pi * f * 2.3 * t) * np.exp(-t * 14) * 0.35
    return np.tanh((body + over + filtered(noise(long), "band", [200, 2400]) * np.exp(-t * 38) * skin) * 1.5)


def clack(long=0.12):
    t = times(long)
    return (np.sin(2 * np.pi * 1150 * t) + 0.6 * np.sin(2 * np.pi * 1830 * t)) * np.exp(-t * 70) + filtered(noise(long), "high", 3000) * np.exp(-t * 90) * 0.4


def gong(f=78.0, long=5.0):
    t = times(long)
    parts = [(1, 1.0, 0.7), (1.52, 0.7, 0.9), (2.03, 0.6, 1.2), (2.74, 0.5, 1.7), (3.9, 0.35, 2.4), (5.3, 0.25, 3.4)]
    return sum(np.sin(2 * np.pi * f * r * t * (1 + 0.002 * np.exp(-t))) * g * np.exp(-t * d) * np.minimum(t * (200 / r), 1) for r, g, d in parts) * 0.5


def swell(long):
    """A cymbal rolled up to the next thing."""
    t = times(long)
    return filtered(noise(long), "high", 3500) * (t / long) ** 3 + filtered(noise(long), "band", [300, 1500]) * (t / long) ** 3 * 0.5


def guqin(note, long=2.6, bend=0.0):
    """A string plucked and let ring: a loop of noise that loses its edge each time round."""
    n = int(long * RATE)
    period = max(int(RATE / hz(note)), 2)
    burst = np.zeros(n)
    burst[:period] = filtered(rng.uniform(-1, 1, period), "low", 5200)
    back = np.zeros(period + 2)
    back[0], back[period], back[period + 1] = 1.0, -0.4985, -0.4985
    x = lfilter([1.0], back, burst)
    t = times(long)[:n]
    return x / max(np.abs(x).max(), 1e-9) * np.minimum((long - t) * 6, 1) * np.exp(-t * 0.5)


def bowed(note, long, before=None):
    """The lead: slides up into its note, then sways."""
    t = times(long)
    start = hz(note if before is None else before)
    f = hz(note) + (start - hz(note)) * np.exp(-t * 26)
    f = f * (1 + 0.007 * np.sin(2 * np.pi * 5.6 * t) * np.clip((t - 0.15) * 4, 0, 1))
    x = saw(f, t)
    x = filtered(x, "band", [380, 3400], 1) + 0.25 * filtered(x, "low", 700)
    return x * np.minimum(t * 16, 1) * np.minimum((long - t) * 12, 1)


def pad(notes, long, cut=900, rise=0.5):
    t = times(long)
    x = sum(saw(hz(n) * d, t) for n in notes for d in (0.996, 1.004))
    return filtered(x, "low", cut) / len(notes) * np.minimum(t / rise, 1) * np.minimum((long - t) / 0.3, 1)


def bass(note, long=0.24):
    t = times(long)
    return np.tanh(filtered(saw(hz(note), t), "low", 600) * 2) * np.exp(-t * 6) * np.minimum((long - t) * 40, 1)


# Four bars, a beat each step: what the lead sings over the drums. 0 holds the note before.
TUNE = [74, 0, 72, 69, 72, 0, 69, 67, 65, 0, 67, 69, 67, 0, 62, 0]
ROOTS = [38, 36, 34, 36]
CHORDS = [[62, 65, 69], [60, 64, 67], [58, 62, 65], [60, 64, 67]]


def sing(m, start, end, tune, step, gain, octave=0, pan=0.1):
    i, before = 0, None
    while start + i * step < end - 0.01:
        k = i % len(tune)
        held = 1
        while k + held < len(tune) and tune[k + held] == 0 and start + (i + held) * step < end - 0.01:
            held += 1
        note = tune[k] + octave
        m.add(start + i * step, bowed(note, held * step * 0.98, before), gain, pan, 0.6)
        before = note
        i += held


def war(m, start, end, hard):
    """The drums and all that goes with them, in sixteenths."""
    step = BEAT / 4
    for s in range(int(round((end - start) / step))):
        when = start + s * step
        place, bar = s % 16, (s // 16) % 4
        if place in (0, 3, 6, 10, 12):
            m.add(when, taiko(52 if place == 0 else 62), (1.0 if place == 0 else 0.62) * hard, room=0.35)
        if place in (4, 12):
            m.add(when, taiko(98, 0.5, 0.9), 0.55 * hard, 0.25, 0.4)
        m.add(when, taiko(135 + 12 * (s % 3), 0.2, 0.7), (0.2 if s % 4 else 0.3) * hard, -0.45 + 0.9 * (s % 2), 0.15)
        if place in (2, 7, 10, 15):
            m.add(when, clack(), 0.16 * hard, 0.5, 0.4)
        if s % 2 == 0:
            m.add(when, bass(ROOTS[bar] + (12 if place in (6, 14) else 0)), 0.34 * hard)
        if place == 0:
            long = min(16 * step, end - when)
            m.add(when, pad(CHORDS[bar], long, 1500, 0.08), 0.32 * hard, room=0.6)
        if place % 4 == 2:
            m.add(when, guqin(CHORDS[bar][(s // 4) % 3] + 12, 0.9), 0.3 * hard, -0.3, 0.3)


def make(at, seconds):
    """`at`: card, army, march, ring, drop, count, duel, petals, bloom, last, black, title (seconds)."""
    m = Track(seconds)
    # The painting: one string at a time over a low note.
    low = at["drop"]
    t = times(low)
    drone = (np.sin(2 * np.pi * hz(38) * t) + 0.5 * np.sin(2 * np.pi * hz(45) * t * 1.001)) * np.minimum(t / 2, 1) * np.minimum((low - t) * 6, 1)
    m.add(0, drone, 0.17)
    m.add(0.1, gong(), 0.3, room=0.8)
    for when, note in [(0.6, 62), (1.1, 69), (1.6, 72), (2.1, 74), (2.85, 72), (3.1, 69), (3.35, 67)]:
        m.add(when, guqin(note, 3.0), 0.42, -0.2 + 0.1 * (note % 5), 0.8)
    # The army: drums a long way off, and then not.
    for i in range(int(round((at["ring"] - at["army"]) / BEAT))):
        if i % 2 == 0:
            m.add(at["army"] + i * BEAT, taiko(50, 1.2), 0.5 + 0.03 * i, room=0.7)
        if i % 4 == 3:
            m.add(at["army"] + (i + 0.5) * BEAT, taiko(60, 0.8), 0.34, 0.2, 0.7)
    m.add(at["army"], pad([50, 57, 62], at["march"] - at["army"], 700, 0.8), 0.24, room=0.7)
    sing(m, at["march"], at["ring"], [62, 0, 65, 69], BEAT, 0.16)
    m.add(at["march"], pad([50, 57, 65], at["ring"] - at["march"], 900, 0.4), 0.22, room=0.7)
    # The ring closes: the same drum, faster and faster.
    long = at["drop"] - at["ring"]
    m.add(at["ring"], pad([50, 51, 57], long, 1300, long * 0.8), 0.3, room=0.6)
    when = 0.0
    while when < long - 0.3:
        share = when / long
        m.add(at["ring"] + when, taiko(56 + 30 * share, 0.6), 0.4 + 0.45 * share, 0.3 * (-1) ** int(when * 8), 0.4)
        when += BEAT / (1 if share < 0.33 else 2 if share < 0.66 else 4)
    m.add(at["drop"] - 2.0, swell(1.8), 0.28, room=0.4)

    for name in ("drop", "count", "duel", "bloom"):
        m.add(at[name], gong(65 if name != "duel" else 78, 4), 0.42, room=0.6)
        m.add(at[name], taiko(42, 1.8), 1.1, room=0.5)
    war(m, at["drop"], at["count"], 0.95)
    war(m, at["count"], at["duel"], 0.85)
    war(m, at["duel"], at["petals"] - 0.25, 1.0)
    sing(m, at["drop"] + 8 * BEAT, at["duel"], TUNE, BEAT, 0.34)
    sing(m, at["duel"], at["petals"] - 0.25, TUNE, BEAT / 2, 0.3, 0, -0.1)

    # The garden.
    long = at["bloom"] - at["petals"]
    m.add(at["petals"], gong(98, 4), 0.16, room=0.9)
    for bar, notes in enumerate([[50, 57, 65, 69], [46, 58, 62, 65], [53, 60, 65, 69], [48, 60, 64, 67], [50, 57, 65, 69]]):
        start = bar * 4 * BEAT
        if start >= long - 0.01:
            break
        m.add(at["petals"] + start, pad(notes, min(4 * BEAT, long - start) + 0.25, 800, 0.35), 0.24, room=0.8)
        for i in range(8):
            if start + i * BEAT / 2 < long - 0.3:
                m.add(at["petals"] + start + i * BEAT / 2, guqin([notes[0] + 12, notes[1], notes[2], notes[3], notes[2] + 12, notes[3], notes[2], notes[1]][i], 2.2), 0.34, 0.35 * (-1) ** i, 0.7)
    sing(m, at["petals"] + 2 * BEAT, at["bloom"] - 0.6, [74, 0, 0, 77, 76, 0, 72, 0, 74, 0, 69, 0, 72, 0, 74, 0], BEAT, 0.17)
    m.add(at["bloom"] - 1.5, swell(1.5), 0.32, room=0.4)

    # In flower.
    war(m, at["bloom"], at["black"], 1.15)
    sing(m, at["bloom"], at["last"], TUNE, BEAT, 0.34)
    sing(m, at["bloom"], at["last"], TUNE, BEAT, 0.2, 12, -0.3)
    for i in range(int(round((at["black"] - at["last"]) / (BEAT / 4)))):
        m.add(at["last"] + i * BEAT / 4, taiko(80 + 3 * i, 0.3, 0.8), 0.45 + 0.02 * i, 0.3 * (-1) ** i, 0.3)
    sing(m, at["last"], at["black"], [74, 77, 79, 81], BEAT, 0.34, 0)

    close(m, at["title"], seconds)
    return m.mixed()


def close(m, title, seconds):
    """The painting again."""
    m.add(title, taiko(40, 2.4), 1.7, room=0.7)
    m.add(title, gong(65, 5), 0.9, room=0.8)
    left = seconds - title
    m.add(title, pad([38, 50, 57, 62, 65], left, 900, 0.2) * np.linspace(1, 0, int(left * RATE)), 0.5, room=0.8)
    for when, note in [(0.5, 62), (1.0, 69), (1.5, 72), (2.0, 74), (2.75, 69), (3.25, 62)]:
        m.add(title + when, guqin(note, 3.0), 0.55, 0.1, 0.8)
