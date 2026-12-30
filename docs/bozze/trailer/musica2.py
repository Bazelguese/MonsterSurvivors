"""La musica del trailer introduttivo (il secondo): strumenti del gioco (tools/music_*.py), Re minore, 140 bpm, 104 battute.
Uso: python3 musica2.py <file.wav> [battuta d'inizio battuta di fine]."""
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
BARS = 104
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

    THEME = [(74, 2), (69, 1), (74, 1), (77, 1.5), (76, 0.5), (74, 1), (69, 1)]
    HOPE = [(77, 2), (74, 1), (77, 1), (81, 1.5), (79, 0.5), (77, 1), (72, 1), (79, 2), (84, 2), (81, 1), (82, 1), (84, 1), (86, 1)]

    def low_drone(start, bars, g=0.34, seed=0):
        for m, k in ((26, 0.8), (38, 1.0), (45, 0.7)):
            b["drone"].add(strings(m, BAR * bars, m + seed), at(start), g * k)

    def stalk(bar, name, g=1.0, hats=True):
        """Il passo furtivo del vestirsi: basso corto, rullante sul bordo, arpa storta."""
        r = BASS[name] if BASS[name] > 30 else BASS[name] + 12
        for pos, up in ((0, 0), (0.75, 0), (1.5, 7), (2, 0), (2.75, 12), (3.5, 7)):
            b["low"].add(string_stac(r + up, BEAT * 0.3, bar), at(bar, pos), 0.42 * g)
            b["low"].add(string_stac(r + 12 + up, BEAT * 0.25, bar), at(bar, pos), 0.25 * g)
        for pos, v in ((0, 1.0), (2.5, 0.7)):
            b["drum"].add(kick(), at(bar, pos), 0.6 * v * g)
        for pos in (1, 3):
            b["drum"].add(snare(1), at(bar, pos), 0.22 * g)
        if hats:
            for k in range(8):
                b["drum"].add(taiko(1), at(bar, k / 2), (0.05 + 0.05 * (k % 2)) * g)

    def bright(bar, name, g=1.0):
        chord("pad", name, bar, BAR, 0.24 * g, strings, 0, bar)
        r = BASS[name] + (12 if BASS[name] < 32 else 0)
        b["low"].add(bass(r + 12, BAR * 0.95), at(bar), 0.38 * g)
        tr = TRIAD[name]
        lad = [tr[0], tr[1], tr[2], tr[0] + 12, tr[1] + 12, tr[0] + 12, tr[2], tr[1]]
        for k in range(8):
            b["harp"].add(harp_fast(lad[k]), at(bar, k / 2), 0.28 * g)

    def stabs(bar, name, g=0.26, places=(0.0, 1.5)):
        for pos in places:
            for m in TRIAD[name]:
                b["stab"].add(brass(m - 12, BEAT * 0.35, bar), at(bar, pos), g)

    # 0-9: la cabina di notte, la porta, il cortile. Gocce d'arpa, il cuore, un coro lontano.
    low_drone(0, 9.2, 0.42)
    for bar, beat, m in ((0, 2, 74), (1, 1, 69), (1, 3, 77), (2, 1.5, 76), (3, 0, 62), (3, 2, 74), (4, 0.5, 68), (4, 2.5, 65)):
        b["harp"].add(harp(m, bar), at(bar, beat), 0.42)
    tune("solo", violin, 1, [(74, 3), (69, 1), (74, 3), (None, 1)], 0.17)
    boom(5, 0.8, 2.4)
    b["bell"].add(church_bell(50), at(5), 0.4)
    for bar in range(5, 9):
        heart(bar, 0, 0.6)
        heart(bar, 2, 0.5)
        for k in range(4):
            b["harp"].add(harp_fast((74, 75, 69, 68)[k]), at(bar, k + 0.5 * (bar % 2)), 0.16)
    chord("choir", "Dm", 5, BAR * 1.9, 0.12, choir, -12)
    chord("choir", "Eb", 7, BAR * 1.9, 0.15, choir, -12, 9)
    riser(7.5, 9, 0.5)
    suck(9, 0.5, 0.6)

    # 9-14: chi sei? Il vestirsi, con passo da ladro.
    for bar, name in ((9, "Dm"), (10, "Dm"), (11, "Bb"), (12, "Gm"), (13, "A")):
        stalk(bar, name, 0.9 if bar > 9 else 0.75)
    boom(9, 0.7)
    tune("solo", violin, 10, [(None, 1), (74, 0.5), (76, 0.5), (77, 1), (74, 1), (70, 1.5), (74, 0.5), (77, 1), (79, 1), (82, 1.5), (81, 0.5), (79, 1), (77, 1), (76, 2), (73, 2)], 0.26)
    for k in range(8):
        b["viol"].add(string_stac((81, 80, 81, 85)[k % 4], BEAT * 0.2, k), at(13, 2 + k / 4), 0.1 + 0.02 * k)
    suck(14, 0.7, 0.7)

    # 14-17: la conca di giorno. Tutto si apre.
    for bar, name in ((14, "Bb"), (15, "F"), (16, "C")):
        bright(bar, name, 1.05)
    b["cym"].add(crash(), at(14), 0.16)
    tune("solo", flute, 14, [(77, 1.5), (79, 0.5), (81, 1), (82, 1), (84, 2), (81, 1), (77, 1), (79, 1.5), (81, 0.5), (79, 1), (76, 1)], 0.32)

    # 17-21: la fila al tramonto, sempre piu' svelta.
    for bar, name in ((17, "Dm"), (18, "Bb"), (19, "C"), (20, "A")):
        chord("pad", name, bar, BAR, 0.2, strings, 0, bar)
        tr = TRIAD[name]
        n = 4 if bar == 17 else 8 if bar < 20 else 16
        for k in range(n):
            b["harp"].add(harp_fast((tr[0], tr[1], tr[2], tr[0] + 12)[k % 4] + (12 if bar == 20 and k > 7 else 0)), at(bar, k * 4.0 / n), 0.3)
            b["low"].add(string_stac(BASS[name] + 12, BEAT * 0.2, k), at(bar, k * 4.0 / n), 0.16 + 0.03 * (bar - 17))
        b["drum"].add(taiko(0), at(bar), 0.3 + 0.1 * (bar - 17))
    roll(20, 21, 0.5)

    # 21-25: le tane. Un valzer in quattro, leggero; poi il vuoto prima dell'orda.
    for bar, name in ((21, "F"), (22, "Bb"), (23, "Gm"), (24, "A")):
        bright(bar, name, 0.85)
        for pos in (1, 2, 3):
            b["viol"].add(string_stac(TRIAD[name][pos % 3] + 12, BEAT * 0.25, bar), at(bar, pos), 0.14)
        b["drum"].add(taiko(1), at(bar), 0.24)
    tune("solo", flute, 21, [(81, 1), (77, 1), (72, 1), (77, 1), (82, 1.5), (81, 0.5), (77, 2), (79, 1), (74, 1), (70, 1), (74, 1), (76, 2), (None, 2)], 0.28)
    riser(24, 25, 0.8, 4)
    roll(24.25, 25, 0.7)

    # 25-29: l'orda. Combattono da soli.
    for bar, name in ((25, "Dm"), (26, "Dm"), (27, "Bb"), (28, "C")):
        gallop(bar, name, 1.0, True, 1.0)
        stabs(bar, name)
    slam(25, "Dm", 0.95)
    tune("horn", horn, 25, THEME + [(70, 2), (77, 2), (76, 1), (72, 1), (79, 2)], 0.42, -12)
    tune("horn", horn, 25, THEME + [(70, 2), (77, 2), (76, 1), (72, 1), (79, 2)], 0.2, 0, 2)
    suck(29, 0.6, 0.8)

    # 29-31: la luna rossa. Un respiro trattenuto.
    boom(29, 1.0, 2.4)
    low_drone(29, 2.0, 0.42, 5)
    chord("choir", "Dm", 29, BAR * 1.9, 0.26, choir, -12, 14)
    for beat in (0, 2, 4, 6):
        heart(29, beat, 0.9)
    riser(29.75, 31, 0.8, 6)

    # 31-37: il tempo fermo. Ticchettio, basso lontano, e si ricarica.
    boom(31, 1.15, 2.8)
    for m in (38, 50, 57):
        b["drone"].add(strings(m, BAR * 5.8, m + 3), at(31.1), 0.17)
    for bar in range(31, 37):
        for k in range(8):
            b["harp"].add(harp_fast((74, 69, 77, 69, 76, 69, 74, 69)[k]) * (1.0 if bar < 35 else 1.4), at(bar, k / 2), 0.1 + 0.02 * (bar - 31))
        heart(bar, 0, 0.55)
        if bar < 35:
            heart(bar, 2, 0.4)
    for bar in (35, 36):
        for k in range(8 if bar == 35 else 16):
            step = 4.0 / (8 if bar == 35 else 16)
            b["low"].add(string_stac(45, BEAT * 0.2, k), at(bar, k * step), 0.16 + (0.2 if bar == 36 else 0.05) * k / 16)
    chord("choir", "A", 35.5, BAR * 1.4, 0.16, choir, -12, 40)
    roll(36, 37, 0.7)
    riser(35, 37, 1.0, 5)
    suck(37, 0.5, 0.9)

    # 37-40: la raffica.
    for bar, name in ((37, "Dm"), (38, "Bb"), (39, "A")):
        slam(bar, name, 1.0 + 0.06 * (bar - 37), 0.7 if bar < 39 else 1.6)
        if bar < 39:
            for k in range(4, 15):
                b["low"].add(string_stac(BASS[name] + 12, BEAT * 0.2, k), at(bar, k / 4), 0.12 + 0.02 * k)
            roll(bar + 0.6, bar + 1, 0.4)
            suck(bar + 1, 0.35, 0.6)
    chord("choir", "A", 39, BAR * 0.9, 0.26, choir, 0, 50)

    # 40-46: il temporale, poi una reazione a battuta (42,5 43,5 44,5).
    low_drone(40, 2.4, 0.4, 7)
    for bar in (40, 41):
        for k in range(16):
            b["low"].add(string_stac(38 if k % 4 else 45, BEAT * 0.2, k), at(bar, k / 4), 0.14 + 0.012 * k + 0.06 * (bar - 40))
        heart(bar, 0, 0.7)
    boom(41, 0.8)
    b["cym"].add(crash(), at(41), 0.2)
    riser(41, 42.5, 0.9, 12)
    for q, name in ((42.5, "Dm"), (43.5, "F"), (44.5, "C")):
        suck(q, 0.35, 0.7)
        slam(q, name, 0.95, 0.8)
        for k in range(2, 13):
            b["low"].add(string_stac((BASS[name] if BASS[name] > 30 else BASS[name] + 12) + 12, BEAT * 0.2, k), at(q, k / 4), 0.2)
            b["viol"].add(string_stac(TRIAD[name][k % 3] + 12, BEAT * 0.2, k), at(q, k / 4), 0.16)
    chord("choir", "C", 44.5, BAR * 1.3, 0.24, choir, 0, 52)

    # 46-52,5: la bestia, e il prezzo. Grave, poi un orologio.
    boom(46, 1.0, 2.6)
    b["bell"].add(church_bell(50), at(46), 0.5)
    low_drone(46, 6.6, 0.4, 11)
    chord("choir", "Dm", 46, BAR * 1.9, 0.24, choir, -12, 60)
    for beat in (0, 2, 4, 6):
        heart(46, beat, 0.85)
    tune("horn", horn, 46, [(45, 1.5), (41, 0.5), (38, 2), (46, 1.5), (43, 0.5), (39, 2)], 0.4, 0, 9)
    slam(48, "Dm", 0.8, 0.6)
    for k in range(3):
        b["drum"].add(tom(50 - 4 * k, k), at(48.35 + 0.3 * k), 0.5)
    for bar in (49, 50, 51, 52):
        for k in range(8 if bar < 52 else 4):
            b["harp"].add(harp_fast((74, 69, 77, 69, 76, 69, 74, 68)[k]), at(bar, k / 2), 0.24)
            b["low"].add(string_stac(38 if k % 2 == 0 else 50, BEAT * 0.2, k), at(bar, k / 2), 0.16 + 0.04 * (bar - 49))
        heart(bar, 0, 0.6)
    suck(52.5, 0.7, 0.6)

    # 52,5-55: i colori tornano. Il tema da solo, poi gli archi.
    tune("harp", lambda m, ln, s: harp(m, s), 52.5, [(77, 2), (74, 1), (77, 1), (81, 1.5), (79, 0.5), (77, 1), (72, 1), (79, 2)], 0.55)
    chord("pad", "Bb", 52.5, BAR * 1.0, 0.2, strings, 0, 62)
    chord("pad", "F", 53.5, BAR * 0.98, 0.24, strings, 0, 63)
    chord("choir", "F", 53.5, BAR * 1.4, 0.12, choir, 0, 64)
    b["low"].add(bass(46, BAR * 0.9), at(52.5), 0.3)
    b["low"].add(bass(41, BAR * 0.9), at(53.5), 0.34)

    # 55-62: crescere. Il passo riparte, poi tutto sale verso la luce, e si ferma prima.
    for bar, name in ((55, "Bb"), (56, "F"), (57, "C")):
        bright(bar, name, 0.9)
        for pos in (0, 1.5, 2, 3):
            b["drum"].add(taiko(int(pos) % 2), at(bar, pos), 0.34)
        for k in range(8):
            b["low"].add(string_stac((BASS[name] if BASS[name] > 30 else BASS[name] + 12) + 12, BEAT * 0.25, k), at(bar, k / 2), 0.24)
    tune("viol", violin, 55, HOPE[:8], 0.26, 0, 3)
    for bar, name in ((58, "Dm"), (59, "Bb"), (60, "F"), (61, "C")):
        chord("pad", name, bar, BAR * 0.98, 0.18 + 0.05 * (bar - 58), strings, 0, bar)
        chord("choir", name, bar, BAR * 0.98, 0.1 + 0.06 * (bar - 58), choir, 0, bar)
        n = 8 if bar < 60 else 16
        for k in range(n):
            tr = TRIAD[name]
            b["harp"].add(harp_fast((tr[0], tr[1], tr[2], tr[0] + 12)[k % 4] + (12 if bar > 59 else 0)), at(bar, k * 4.0 / n), 0.18 + 0.04 * (bar - 58))
        heart(bar, 0, 0.5)
    tune("horn", horn, 60, [(72, 2), (77, 2), (79, 1), (81, 1), (84, 2)], 0.36, -12)
    riser(59, 62, 1.0, 21)
    roll(61, 62, 0.8)
    suck(62, 0.5, 0.8)

    # 62-65: il libro. Meraviglia.
    b["bell"].add(gong(4), at(62), 0.25)
    for bar, name in ((62, "Bb"), (63, "Dm"), (64, "C")):
        bright(bar, name, 0.9)
    tune("solo", flute, 62, [(None, 1), (77, 1), (82, 1), (86, 1), (84, 1.5), (82, 0.5), (81, 2), (79, 1), (81, 1), (79, 1), (76, 1)], 0.3)
    roll(64.25, 65, 0.7)
    riser(64, 65, 0.6, 22)

    # 65-73: la cavalcata. Il tema in maggiore, tutti insieme.
    for bar, name in ((65, "Bb"), (66, "F"), (67, "C"), (68, "Dm"), (69, "Bb"), (70, "F"), (71, "C"), (72, "D")):
        gallop(bar, name, 0.85, True, 0.85 if bar < 69 else 1.0)
        chord("pad", name, bar, BAR * 0.98, 0.24, strings, 0, bar)
        chord("choir", name, bar, BAR * 0.98, 0.18, choir, 0, bar)
        if bar > 68:
            stabs(bar, name, 0.2)
    slam(65, "Bb", 0.75)
    slam(69, "Bb", 0.7)
    for start in (65, 69):
        tune("horn", horn, start, HOPE, 0.42, -12)
        tune("viol", violin, start, HOPE, 0.28, 0, 3)
    suck(73, 0.8, 0.9)

    # 73-80: la tana. Campana, coro grave; il cuore accelera.
    for bar, name in ((73, "Dm"), (74, "Dm"), (75, "Eb"), (76, "Dm"), (77, "Gm"), (78, "Eb"), (79, "A")):
        b["bell"].add(church_bell(50 if name != "Eb" else 51), at(bar), 0.45)
        chord("choir", name, bar, BAR * 0.98, 0.22 + 0.02 * (bar - 73), choir, -12, 70 + bar)
        b["drone"].add(strings((BASS[name] if BASS[name] > 30 else BASS[name] + 12), BAR * 0.98, bar), at(bar), 0.42)
        for beat in ((0, 2) if bar < 77 else (0, 1, 2, 3)):
            heart(bar, beat, 0.75)
    boom(73, 1.0, 2.4)
    boom(76, 0.9, 2.0)
    boom(78, 0.8)
    tune("horn", horn, 74, [(45, 1.5), (41, 0.5), (38, 2), (46, 1.5), (43, 0.5), (39, 2), (50, 1), (45, 1), (38, 2), (43, 2), (46, 2), (51, 2), (46, 2), (49, 2), (52, 2)], 0.48, 0, 9)
    roll(79, 80, 0.95)
    riser(78, 80, 1.0, 11)

    # 80-88: il duello.
    for bar, name in ((80, "Dm"), (81, "Dm"), (82, "Bb"), (83, "C"), (84, "Dm"), (85, "Gm"), (86, "Bb"), (87, "A")):
        gallop(bar, name, 0.95, True, 1.0)
        chord("choir", name, bar, BAR * 0.98, 0.22, choir, 0, 90 + bar)
        stabs(bar, name, 0.26, (0.0, 1.5, 3.0))
        for k in range(4):
            b["drum"].add(tom(BASS[name] + 19 - 2 * k, k), at(bar, 3 + k / 4), 0.3 + 0.08 * k)
    slam(80, "Dm", 1.0)
    slam(83, "C", 0.75, 0.8)
    slam(85.5, "Gm", 0.95, 1.0)
    lead = THEME + [(70, 2), (77, 2), (76, 1), (72, 1), (79, 2), (81, 2), (77, 1), (74, 1), (82, 1.5), (81, 0.5), (79, 1), (74, 1), (82, 2), (86, 2), (85, 1), (81, 1), (85, 2)]
    tune("horn", horn, 80, lead, 0.42, -12)
    tune("horn", horn, 80, lead, 0.2, 0, 2)
    suck(88, 0.5, 0.9)

    # 88-90,5: chi lo ferma? Sirena bassa, cuore, archi stretti.
    boom(88, 1.15, 2.6)
    b["bell"].add(gong(4), at(88), 0.4)
    for m in (26, 38, 39):
        b["drone"].add(strings(m, BAR * 2.5, m + 9), at(88), 0.36)
    for q in range(10):
        heart(88, q, 0.9)
    for k in range(40):
        b["viol"].add(string_stac((81, 82)[k // 2 % 2], BEAT * 0.2, k), at(88, k / 4), 0.07 + 0.006 * k)
    chord("choir", "Eb", 88, BAR * 2.4, 0.22, choir, -12, 120)
    roll(89.5, 90.5, 0.9)
    riser(88.5, 90.5, 1.0, 31)

    # 90,5-93: lo ferma. Poi 93-97: tutto insieme, sempre piu' stretto.
    slam(90.5, "D", 1.1, BAR * 0.8)
    b["horn"].add(brass(66, BAR * 0.9, 4), at(90.5), 0.42)
    b["viol"].add(violin(86, BAR * 0.9, 5), at(90.5), 0.3)
    gallop(91.5, "Gm", 0.95, True, 1.0)
    chord("choir", "Gm", 91.5, BAR * 0.98, 0.26, choir, 0, 131)
    gallop(92.5, "A", 0.8, True, 0.9, True)
    for bar, name in ((93, "Dm"), (94, "Bb"), (95, "Gm"), (96, "A")):
        gallop(bar, name, 1.05, True, 1.1)
        chord("choir", name, bar, BAR * 0.98, 0.32, choir, 0, 140 + bar)
        chord("choir", name, bar, BAR * 0.98, 0.2, choir, -12, 145 + bar)
        stabs(bar, name, 0.28, (0.0, 1.0, 2.0, 3.0))
        slam(bar, name, 0.7 + 0.1 * (bar - 93), 0.6)
        b["bell"].add(church_bell(50), at(bar), 0.3)
    lead = [(81, 2), (77, 1), (74, 1), (82, 1.5), (81, 0.5), (77, 1), (74, 1), (79, 2), (82, 1), (86, 1), (85, 1), (81, 1), (85, 1), (88, 1)]
    tune("horn", horn, 93, lead, 0.45, -12)
    tune("horn", horn, 93, lead, 0.25, 0, 2)
    tune("viol", violin, 93, lead, 0.25, 0, 3)
    for k in range(32):
        b["drum"].add(snare(k % 2), at(95, k / 4), 0.06 + 0.32 * k / 32)
    suck(97, 0.6, 1.0)

    # 97: l'ultimo colpo, il nero, il cuore. 98,5: il nome.
    slam(97, "Dm", 1.15, 0.35)
    heart(97, 3, 0.9)
    heart(98, 1, 1.0)
    suck(98.5, 0.9, 1.0)
    T = 98.5
    boom(T, 1.15, 3.0)
    b["bell"].add(gong(500), at(T), 0.6)
    b["bell"].add(church_bell(50), at(T), 0.6)
    b["drum"].add(taiko(0), at(T), 1.1)
    b["cym"].add(crash(), at(T), 0.4)
    for m, g in ((26, 0.5), (38, 0.5), (45, 0.36), (50, 0.3), (57, 0.22), (62, 0.18)):
        b["drone"].add(strings(m, BAR * 3.8, m + 1), at(T), g)
    for m, g in ((50, 0.3), (57, 0.26), (62, 0.24), (69, 0.18)):
        b["choir"].add(choir(m, BAR * 3.0, m), at(T), g)
    for m in (38, 45, 50):
        b["horn"].add(brass(m, BAR * 1.2, m), at(T), 0.4)
    tune("solo", violin, T + 1, [(74, 2), (69, 1), (74, 1), (77, 1.5), (76, 1.0), (74, 3)], 0.26)
    b["harp"].add(harp(62, 1), at(T + 3, 1), 0.6)
    b["harp"].add(harp(74, 2), at(T + 3, 1.5), 0.45)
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
    # Il tempo fermo (battute 31-36): ovattato, come nel gioco; si riapre col colpo.
    a, z = int(31.02 * BAR * RATE), int(36.0 * BAR * RATE)
    e = int(37.0 * BAR * RATE)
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
