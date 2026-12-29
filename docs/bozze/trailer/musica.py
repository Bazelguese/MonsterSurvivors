"""La musica del trailer: strumenti del gioco (tools/music_*.py), Re minore, 140 bpm, 46 battute.
Uso: python3 musica.py <file.wav> [battuta d'inizio battuta di fine]."""
import os
import sys
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from scipy.signal import butter, fftconvolve, sosfilt

ROOT = os.environ.get("GIOCO", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../.."))
sys.path.insert(0, os.path.join(ROOT, "tools"))
from music_action import brass, crash, harp_fast, kick, snare, string_stac, taiko, timpani  # noqa: E402
from music_bake import bass, flute, harp, strings, violin  # noqa: E402
from music_run import choir, church_bell, gong, tom  # noqa: E402
from sfx_bake import RATE  # noqa: E402

BEAT = 60.0 / 140.0
BAR = BEAT * 4
BARS = 46
N = int((BARS * BAR + 3.0) * RATE)
TRIAD = {"Dm": (62, 65, 69), "Bb": (62, 65, 70), "C": (64, 67, 72), "A": (61, 64, 69), "Gm": (62, 67, 70),
         "F": (60, 65, 69), "D": (62, 66, 69), "Eb": (63, 67, 70)}
BASS = {"Dm": 38, "Bb": 34, "C": 36, "A": 33, "Gm": 31, "F": 29, "D": 38, "Eb": 27}


class Bus:
    """Una traccia: somma note, poi equalizza e mette nello spazio."""

    def __init__(self, pan=0.0, low=None, high=None, wet=0.2, gain=1.0):
        self.x = np.zeros(N)
        self.pan, self.low, self.high, self.wet, self.gain = pan, low, high, wet, gain

    def add(self, note, at, g=1.0):
        a = int(round(at * RATE))
        if a < 0:
            note, a = note[-a:], 0
        n = min(note.size, N - a)
        if n > 0:
            self.x[a:a + n] += note[:n] * g


def filt(x, kind, f):
    return sosfilt(butter(2, f, kind, fs=RATE, output="sos"), x)


def hall(seconds, seed, dark):
    t = np.arange(int(seconds * RATE)) / RATE
    ir = np.random.default_rng(seed).standard_normal(t.size) * np.exp(-6.9 * t / seconds)
    ir = filt(filt(ir, "low", dark), "high", 140.0)
    ir[:int(0.012 * RATE)] *= 0.0
    return ir / np.sqrt(np.sum(ir ** 2))


def score():
    b = {name: Bus(*args) for name, args in {
        "drone": (0.0, 900.0, None, 0.35, 1.0), "pad": (0.2, 3200.0, 90.0, 0.4, 1.0),
        "harp": (-0.3, None, 120.0, 0.45, 1.0), "solo": (0.25, 6000.0, 180.0, 0.45, 1.0),
        "low": (-0.12, 3000.0, None, 0.12, 1.0), "viol": (0.35, 6500.0, 250.0, 0.25, 1.0),
        "horn": (-0.15, 4500.0, 100.0, 0.3, 1.0), "stab": (0.15, 4200.0, 80.0, 0.25, 1.0),
        "drum": (0.0, None, None, 0.16, 1.0), "timp": (-0.1, None, None, 0.25, 1.0),
        "cym": (0.2, None, 300.0, 0.25, 1.0), "choir": (0.0, 5500.0, 110.0, 0.5, 1.0),
        "bell": (0.2, None, None, 0.45, 1.0), "sub": (0.0, 400.0, None, 0.0, 1.0)}.items()}
    at = lambda bar, beat=0.0: bar * BAR + beat * BEAT  # noqa: E731

    def chord(bus, name, bar, length, g, make, octave=0, seed=0):
        for k, m in enumerate(TRIAD[name]):
            b[bus].add(make(m + octave, length, seed + k), at(bar), g)

    def boom(bar, g=1.0, fall=1.6):
        t = np.arange(int(2.6 * RATE)) / RATE
        f = 34.0 + 62.0 * np.exp(-t * 9.0)
        x = np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.exp(-t / fall * 2.2)
        b["sub"].add(np.tanh(x * 1.6), at(bar), 0.62 * g)

    def heart(bar, beat, g=1.0):
        for d, s in ((0.0, 1.0), (0.62, 0.7)):
            t = np.arange(int(0.4 * RATE)) / RATE
            x = np.sin(2 * np.pi * np.cumsum(42.0 + 36.0 * np.exp(-t * 30)) / RATE) * np.exp(-t * 11.0)
            b["sub"].add(x, at(bar, beat + d), 0.5 * g * s)

    def riser(start, end, g=1.0, seed=3):
        n = int((end - start) * BAR * RATE)
        t = np.linspace(0.0, 1.0, n)
        x = np.random.default_rng(seed).standard_normal(n)
        y = np.zeros(n)
        for k in range(12):
            lo = 300.0 * 1.32 ** k
            w = np.clip(1.0 - np.abs(t * 11.0 - k), 0.0, 1.0)
            if w.any():
                y += filt(x, "band", (lo, min(lo * 1.7, 20000.0))) * w
        b["cym"].add(y * t ** 2.2, at(start), 0.32 * g)

    def suck(bar, length=0.9, g=0.8):
        c = crash()[:int(length * RATE)][::-1].copy()
        c *= np.linspace(0, 1, c.size) ** 2
        b["cym"].add(c, at(bar) - length, g)

    def roll(start, end, g):
        k0 = int(round((end - start) * 16))
        for k in range(k0):
            b["drum"].add(taiko(k % 2), at(start) + k * BAR / 16, g * (0.12 + 0.88 * (k / k0) ** 1.6))

    def slam(bar, name, g=1.0, long=1.2):
        boom(bar, g)
        b["drum"].add(taiko(0), at(bar), 1.0 * g)
        b["drum"].add(taiko(1), at(bar) + 0.012, 0.7 * g)
        b["timp"].add(timpani(BASS[name] + 12), at(bar), 0.9 * g)
        b["cym"].add(crash(), at(bar), 0.42 * g)
        for m in TRIAD[name]:
            b["stab"].add(brass(m - 12, long, 5), at(bar), 0.42 * g)
            b["stab"].add(brass(m - 24, long, 6), at(bar), 0.3 * g)
            b["viol"].add(string_stac(m + 12, 0.4, 7), at(bar), 0.35 * g)
        b["low"].add(string_stac(BASS[name] + 12, 0.5, 8), at(bar), 0.6 * g)

    def gallop(bar, name, g=1.0, violins=True, drums=1.0, half=False):
        r = BASS[name] if BASS[name] > 30 else BASS[name] + 12
        for q in range(2 if half else 4):
            for off, ln in ((0.0, 0.45), (0.5, 0.2), (0.75, 0.2)):
                t0 = at(bar, q + off)
                b["low"].add(string_stac(r + 12, ln * BEAT, bar), t0, 0.34 * g)
                b["low"].add(string_stac(r, ln * BEAT, bar), t0, 0.26 * g)
        for pos, s, v in ((0.0, 1.0, 0), (1.5, 0.6, 1), (2.0, 0.85, 0), (3.0, 0.7, 1), (3.5, 0.6, 1)):
            if not half or pos < 2:
                b["drum"].add(taiko(v), at(bar, pos), 0.6 * s * drums)
        b["timp"].add(timpani(r + 12), at(bar), 0.5 * drums)
        b["low"].add(bass(r + 12, BAR * (0.45 if half else 0.95)), at(bar), 0.45 * g)
        if violins:
            tr = TRIAD[name]
            lad = [tr[0] + 12, tr[2], tr[1] + 12, tr[2]]
            for k in range(8 if half else 16):
                b["viol"].add(string_stac(lad[k % 4], BEAT * 0.2, bar), at(bar, k / 4), 0.2 * g)

    def tune(bus, make, bar, notes, g, octave=0, seed=1):
        pos = 0.0
        for m, ln in notes:
            if m is not None:
                b[bus].add(make(m + octave, ln * BEAT * 0.95, seed), at(bar, pos), g)
            pos += ln

    horn = lambda m, ln, s: brass(m, ln, s)  # noqa: E731

    # 0-5: il lago. Un bordone, l'arpa rada, il violino accenna il tema (Re La Re, Fa Mi Re), il cuore.
    for m, g in ((38, 0.5), (45, 0.3), (26, 0.35)):
        b["drone"].add(strings(m, BAR * 5.0, m), 0.0, g)
    for bar, beat, m in ((0, 2, 74), (1, 0, 69), (1, 2, 77), (2, 0, 62), (2, 1.5, 69), (2, 3, 76), (3, 0.5, 74), (3, 2, 65),
                         (3, 3, 81), (4, 0, 62), (4, 1, 69), (4, 2, 74), (4, 3, 77)):
        b["harp"].add(harp(m, bar), at(bar, beat), 0.42)
    tune("solo", violin, 2, [(74, 3), (69, 1), (74, 3), (None, 1), (77, 1.5), (76, 1.5), (74, 1)], 0.2)
    for bar in (3, 4):
        heart(bar, 0, 0.7)
        heart(bar, 2, 0.7)
    chord("choir", "Dm", 3.5, BAR * 1.4, 0.07, choir, -12)

    # 5-8: il giorno. Maggiore, arpa a crome e flauto; poi si spezza.
    for bar, name in ((5, "Bb"), (6, "F"), (7, "C")):
        chord("pad", name, bar, BAR, 0.24, strings, 0, bar)
        r = BASS[name] + (12 if BASS[name] < 32 else 0)
        b["low"].add(bass(r + 12, BAR * 0.95), at(bar), 0.4)
        tr = TRIAD[name]
        lad = [tr[0], tr[1], tr[2], tr[0] + 12, tr[1] + 12, tr[0] + 12, tr[2], tr[1]]
        for k in range(8):
            b["harp"].add(harp_fast(lad[k]), at(bar, k / 2), 0.3)
        b["drum"].add(taiko(1), at(bar), 0.18)
    tune("solo", flute, 5, [(77, 1.5), (79, 0.5), (81, 1), (82, 1), (84, 2), (81, 1), (77, 1), (79, 1.5), (81, 0.5), (79, 1), (76, 1)], 0.3)
    suck(8, 0.7, 0.7)

    # 8-10: la stessa creatura, corrotta. Colpo, vuoto, cuore; il coro sale.
    boom(8, 1.0)
    b["bell"].add(church_bell(50), at(8), 0.55)
    b["bell"].add(gong(4), at(8), 0.35)
    for m in (26, 38, 39):
        b["drone"].add(strings(m, BAR * 1.9, m + 9), at(8), 0.34)
    for beat in (2, 4, 6):
        heart(8, beat, 0.9)
    chord("choir", "Dm", 8.5, BAR * 1.4, 0.2, choir, -12, 20)
    roll(9.25, 10, 0.75)
    riser(9, 10, 0.7)

    # 10-14: il caos.
    for bar, name in ((10, "Dm"), (11, "Dm"), (12, "Bb"), (13, "C")):
        gallop(bar, name, 1.0, True, 1.0)
        for pos in (0.0, 1.5):
            for m in TRIAD[name]:
                b["stab"].add(brass(m - 12, BEAT * 0.35, bar), at(bar, pos), 0.26)
    slam(10, "Dm", 0.85)
    tune("horn", horn, 10, [(74, 2), (69, 1), (74, 1), (77, 1.5), (76, 0.5), (74, 1), (69, 1), (70, 2), (77, 2), (76, 1), (72, 1), (79, 2)], 0.42, -12)
    tune("horn", horn, 10, [(74, 2), (69, 1), (74, 1), (77, 1.5), (76, 0.5), (74, 1), (69, 1), (70, 2), (77, 2), (76, 1), (72, 1), (79, 2)], 0.2, 0, 2)
    roll(13.25, 14, 0.6)
    suck(14, 0.8, 0.9)

    # 14-20: il tempo fermo. Quasi niente: un colpo, un ticchettio, un basso lontano; poi si ricarica.
    boom(14, 1.1, 2.6)
    for m in (38, 50, 57):
        b["drone"].add(strings(m, BAR * 5.6, m + 3), at(14.1), 0.17)
    for bar in range(15, 20):
        for k in range(8):
            b["harp"].add(harp_fast((74, 69, 77, 69, 76, 69, 74, 69)[k]) * (1.0 if bar < 18 else 1.4), at(bar, k / 2), 0.09 + 0.02 * (bar - 15))
        heart(bar, 0, 0.55)
        if bar < 18:
            heart(bar, 2, 0.4)
    for bar in (18, 19):
        for k in range(8 if bar == 18 else 16):
            step = 4.0 / (8 if bar == 18 else 16)
            b["low"].add(string_stac(45, BEAT * 0.2, k), at(bar, k * step), 0.16 + (0.2 if bar == 19 else 0.05) * k / 16)
    chord("choir", "A", 18.5, BAR * 1.4, 0.16, choir, -12, 40)
    roll(19, 20, 0.7)
    riser(18, 20, 1.0, 5)
    suck(20, 0.5, 0.9)

    # 20-23: la raffica, un colpo per battuta.
    for bar, name in ((20, "Dm"), (21, "Bb"), (22, "A")):
        slam(bar, name, 1.0 + 0.06 * (bar - 20), 0.7 if bar < 22 else 1.9)
        if bar < 22:
            for k in range(4, 15):
                b["low"].add(string_stac(BASS[name] + 12, BEAT * 0.2, k), at(bar, k / 4), 0.12 + 0.02 * k)
            roll(bar + 0.6, bar + 1, 0.4)
            suck(bar + 1, 0.35, 0.6)
    chord("choir", "A", 22, BAR * 0.8, 0.26, choir, 0, 50)

    # 23-25: silenzio. Il tema da solo, all'arpa; da 24,25 cresce.
    tune("harp", lambda m, ln, s: harp(m, s), 23, [(74, 2), (69, 1), (74, 1), (77, 1.5), (76, 0.5), (74, 1), (69, 1)], 0.5)
    b["drone"].add(strings(38, BAR * 1.9, 77), at(23.1), 0.3)
    heart(23, 2, 0.45)
    heart(24, 0, 0.45)
    chord("pad", "Bb", 24, BAR * 0.95, 0.2, strings, 0, 60)
    n = int(BAR * 0.95 * RATE)
    a0 = int(at(24) * RATE)
    b["pad"].x[a0:a0 + n] *= np.linspace(0.15, 1.3, n)
    riser(24.2, 25, 0.5, 8)

    # 25-30: la speranza. Lo stesso tema in maggiore, tutti insieme.
    for bar, name in ((25, "Bb"), (26, "F"), (27, "C"), (28, "Dm"), (29, "D")):
        gallop(bar, name, 0.8, bar < 29, 0.75 if bar < 28 else 1.0)
        chord("pad", name, bar, BAR * 0.98, 0.26, strings, 0, bar)
        chord("choir", name, bar, BAR * 0.98, 0.2, choir, 0, bar)
        for k in range(8):
            tr = TRIAD[name]
            b["harp"].add(harp_fast((tr[0], tr[1], tr[2], tr[0] + 12)[k % 4] + (12 if k > 3 else 0)), at(bar, k / 2), 0.2)
    slam(25, "Bb", 0.7)
    lead = [(77, 2), (74, 1), (77, 1), (81, 1.5), (79, 0.5), (77, 1), (72, 1), (79, 2), (84, 2), (81, 1), (82, 1), (84, 1), (86, 1)]
    tune("horn", horn, 25, lead, 0.42, -12)
    tune("viol", violin, 25, lead, 0.3, 0, 3)
    roll(28.25, 29, 0.6)
    slam(29, "D", 1.05, BAR * 0.9)
    b["horn"].add(brass(78 - 12, BAR * 0.9, 4), at(29), 0.42)
    b["viol"].add(violin(86, BAR * 0.9, 5), at(29), 0.3)
    suck(30, 0.9, 0.9)

    # 30-35: la paura. Campana, coro grave, tromboni; il cuore accelera.
    for bar, name in ((30, "Dm"), (31, "Dm"), (32, "Eb"), (33, "Dm"), (34, "A")):
        b["bell"].add(church_bell(50 if name != "Eb" else 51), at(bar), 0.5)
        chord("choir", name, bar, BAR * 0.98, 0.3, choir, -12, 70 + bar)
        b["drone"].add(strings((BASS[name] if BASS[name] > 30 else BASS[name] + 12), BAR * 0.98, bar), at(bar), 0.42)
        for beat in ((0, 2) if bar < 33 else (0, 1, 2, 3)):
            heart(bar, beat, 0.75)
    boom(30, 1.0, 2.2)
    tune("horn", horn, 31, [(45, 1.5), (41, 0.5), (38, 2), (46, 1.5), (43, 0.5), (39, 2), (50, 1), (45, 1), (38, 2), (49, 2), (52, 2)], 0.5, 0, 9)
    boom(32, 0.7)
    boom(33, 0.8)
    roll(34, 35, 0.95)
    riser(33.5, 35, 1.0, 11)

    # 35-39: il duello. Tutto insieme.
    for bar, name in ((35, "Dm"), (36, "Bb"), (37, "Gm"), (38, "A")):
        gallop(bar, name, 1.05, True, 1.1)
        chord("choir", name, bar, BAR * 0.98, 0.3, choir, 0, 90 + bar)
        chord("choir", name, bar, BAR * 0.98, 0.2, choir, -12, 95 + bar)
        for pos in (0.0, 1.5, 3.0):
            for m in TRIAD[name]:
                b["stab"].add(brass(m - 12, BEAT * 0.35, bar), at(bar, pos), 0.28)
        for k in range(4):
            b["drum"].add(tom(BASS[name] + 19 - 2 * k, k), at(bar, 3 + k / 4), 0.35 + 0.1 * k)
        b["bell"].add(church_bell(50), at(bar), 0.3)
    slam(35, "Dm", 1.0)
    slam(37, "Gm", 0.7)
    lead = [(81, 2), (77, 1), (74, 1), (82, 1.5), (81, 0.5), (77, 1), (74, 1), (79, 2), (82, 1), (86, 1), (85, 1), (81, 1), (85, 1), (88, 1)]
    tune("horn", horn, 35, lead, 0.45, -12)
    tune("horn", horn, 35, lead, 0.25, 0, 2)
    tune("viol", violin, 35, lead, 0.25, 0, 3)
    for k in range(16):
        b["drum"].add(snare(k % 2), at(38, k / 4), 0.08 + 0.3 * k / 16)
    suck(39, 0.6, 1.0)

    # 39: l'ultimo colpo, poi il nero. Solo il cuore.
    slam(39, "Dm", 1.15, 0.35)
    heart(40, 0, 0.9)
    heart(40, 2, 1.0)
    heart(41, 0, 1.1)
    suck(42, 1.1, 1.0)

    # 42: il titolo. Quinta vuota, coro, gong; il tema un'ultima volta, e l'arpa da sola.
    boom(42, 1.15, 3.0)
    b["bell"].add(gong(500), at(42), 0.6)
    b["bell"].add(church_bell(50), at(42), 0.6)
    b["drum"].add(taiko(0), at(42), 1.1)
    b["cym"].add(crash(), at(42), 0.4)
    for m, g in ((26, 0.5), (38, 0.5), (45, 0.36), (50, 0.3), (57, 0.22), (62, 0.18)):
        b["drone"].add(strings(m, BAR * 3.0, m + 1), at(42), g)
    for m, g in ((50, 0.3), (57, 0.26), (62, 0.24), (69, 0.18)):
        b["choir"].add(choir(m, BAR * 2.6, m), at(42), g)
    for m in (38, 45, 50):
        b["horn"].add(brass(m, BAR * 1.2, m), at(42), 0.4)
    tune("solo", violin, 43, [(74, 2), (69, 1), (74, 1), (77, 1.5), (76, 1.0), (74, 3)], 0.26)
    b["harp"].add(harp(62, 1), at(45, 1), 0.6)
    b["harp"].add(harp(74, 2), at(45, 1.5), 0.45)
    return b


GAIN = {"drone": 1.0, "pad": 1.5, "harp": 1.3, "solo": 1.7, "low": 0.95, "viol": 1.6, "horn": 1.0, "stab": 1.05, "drum": 1.0,
        "timp": 0.8, "cym": 0.85, "choir": 1.5, "bell": 0.8, "sub": 1.0}


def finish(args):
    name, x, pan, low, high, wet = args
    if low:
        x = filt(x, "low", low)
    if high:
        x = filt(x, "high", high)
    x = x * GAIN[name]
    a = (pan + 1.0) * np.pi / 4
    out = np.stack([x * np.cos(a), x * np.sin(a)]) * 1.2
    if wet > 0:
        for c in range(2):
            out[c] = out[c] * (1.0 - wet * 0.4) + fftconvolve(x, hall(2.8, 10 + c, 4200.0))[:N] * wet * 0.75
    return name, out


def main():
    tracks = score()
    with ProcessPoolExecutor(4) as pool:
        done = dict(pool.map(finish, [(n, t.x, t.pan, t.low, t.high, t.wet) for n, t in tracks.items()]))
    for n, x in done.items():
        print("%-6s picco %.2f  rms %.3f" % (n, np.abs(x).max(), np.sqrt(np.mean(x ** 2))))
    x = sum(done.values())
    # Il tempo fermo (battute 14-19): ovattato, come nel gioco; si riapre col colpo.
    a, z = int(14.02 * BAR * RATE), int(19.0 * BAR * RATE)
    e = int(20.0 * BAR * RATE)
    muffled = np.stack([filt(c, "low", 750.0) for c in x])
    m = np.zeros(N)
    m[a:z] = 1.0
    m[z:e] = np.linspace(1.0, 0.0, e - z)
    ramp = int(0.03 * RATE)
    m[a:a + ramp] = np.linspace(0, 1, ramp)
    x = x * (1 - m) + muffled * m * 1.25
    x = np.tanh(x / 1.9) * 1.0
    x /= np.abs(x).max() / 0.89
    out = (x.T * 32767).astype("<i2")
    import wave
    with wave.open(sys.argv[1], "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(out.tobytes())
    print(sys.argv[1], RATE, N / RATE)
    for bar in range(0, BARS):
        s = x[:, int(bar * BAR * RATE):int((bar + 1) * BAR * RATE)]
        print("%2d %5.1f dB" % (bar, 20 * np.log10(np.sqrt(np.mean(s ** 2)) + 1e-6)), end="  " if bar % 8 < 7 else "\n")


main()
