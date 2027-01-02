"""La musica del trailer introduttivo (il secondo): strumenti del gioco (tools/music_*.py), Re minore, 150 bpm, 119 battute (una battuta = 1,6 s = 96 fotogrammi).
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

BEAT = 60.0 / 150.0
BAR = BEAT * 4
BARS = 119
N = int((BARS * BAR + 3.0) * RATE)
TRIAD = {"Dm": (62, 65, 69), "Bb": (62, 65, 70), "C": (64, 67, 72), "A": (61, 64, 69), "Gm": (62, 67, 70),
         "F": (60, 65, 69), "D": (62, 66, 69), "Eb": (63, 67, 70)}
BASS = {"Dm": 38, "Bb": 34, "C": 36, "A": 33, "Gm": 31, "F": 29, "D": 38, "Eb": 27}


PARADE_OF_FOUR = (15, 19, 22, 23)  # battute della sfilata con quattro mostri da un quarto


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


def moved(bar):
    """Dove cade nel trailer la battuta `bar` della seconda stesura."""
    return bar + (6 if bar < 11 else 7)


def score():
    b = {name: Bus(*args) for name, args in {
        "drone": (0.0, 900.0, None, 0.35, 1.0), "pad": (0.2, 3200.0, 90.0, 0.4, 1.0),
        "harp": (-0.3, None, 120.0, 0.45, 1.0), "solo": (0.25, 6000.0, 180.0, 0.45, 1.0),
        "low": (-0.12, 3000.0, None, 0.12, 1.0), "viol": (0.35, 6500.0, 250.0, 0.25, 1.0),
        "horn": (-0.15, 4500.0, 100.0, 0.3, 1.0), "stab": (0.15, 4200.0, 80.0, 0.25, 1.0),
        "drum": (0.0, None, None, 0.16, 1.0), "timp": (-0.1, None, None, 0.25, 1.0),
        "cym": (0.2, None, 300.0, 0.25, 1.0), "choir": (0.0, 5500.0, 110.0, 0.5, 1.0),
        "bell": (0.2, None, None, 0.45, 1.0), "sub": (0.0, 400.0, None, 0.0, 1.0)}.items()}
    # Terza stesura: davanti ci sono sei battute nuove (le domande sul lago), e una in piu' prima della 11 (lo schedario). Il resto della
    # partitura conserva i numeri di battuta della seconda stesura: li sposta `at`. `new[0]` acceso = battute contate dall'inizio vero.
    new = [False]
    at = lambda bar, beat=0.0: (bar if new[0] else moved(bar)) * BAR + beat * BEAT  # noqa: E731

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

    def pluck(bar, name, g=1.0, storto=False):
        """Il passo delle passive: pizzicati, rullante leggero, un accento fuori posto."""
        r = BASS[name] if BASS[name] > 30 else BASS[name] + 12
        tr = TRIAD[name]
        for k, up in enumerate((0, None, 7, 12, None, 7, 0, None)):
            if up is not None:
                b["low"].add(string_stac(r + 12 + up, BEAT * 0.22, k), at(bar, k / 2), 0.32 * g)
        for k in (1, 3, 4, 7):
            b["harp"].add(harp_fast(tr[k % 3] + 12), at(bar, k / 2 + (0.25 if storto and k == 4 else 0)), 0.3 * g)
        b["drum"].add(kick(), at(bar), 0.5 * g)
        for pos in (1, 3):
            b["drum"].add(snare(1), at(bar, pos), 0.2 * g)

    def parade(bar, name, g=1.0):
        """La sfilata dei mostri: un colpo a ogni taglio (mezza, un quarto, un quarto)."""
        r = BASS[name] if BASS[name] > 30 else BASS[name] + 12
        for pos, v in ((0.0, 1.0), (2.0, 0.75), (3.0, 0.75)):
            b["drum"].add(taiko(0), at(bar, pos), 0.8 * v * g)
            b["drum"].add(kick(), at(bar, pos), 0.6 * v * g)
            for m in TRIAD[name]:
                b["stab"].add(brass(m - 12, BEAT * 0.4, bar), at(bar, pos), 0.26 * v * g)
            b["low"].add(string_stac(r, BEAT * 0.5, bar), at(bar, pos), 0.4 * v * g)
        if bar in PARADE_OF_FOUR:
            b["drum"].add(taiko(0), at(bar, 1.0), 0.6 * g)
            for m in TRIAD[name]:
                b["stab"].add(brass(m - 12, BEAT * 0.4, bar), at(bar, 1.0), 0.2 * g)
        for pos in (1.0, 2.5, 3.5):
            b["drum"].add(snare(1), at(bar, pos), 0.2 * g)
        for k in range(16):
            b["low"].add(string_stac(r + 12, BEAT * 0.2, k), at(bar, k / 4), (0.2 if k % 4 else 0.3) * g)

    # Le domande sul lago (battute vere 0-9): un pedale, l'arpa che chiede, le sciarpe una nota per una, la luna rossa (6), la domanda (7,5).
    new[0] = True
    low_drone(0, 6.4, 0.36, 21)
    for bar, beat, m, g in ((0, 2, 62, 0.4), (1, 1, 69, 0.4), (1, 3, 74, 0.3), (2, 2, 69, 0.34), (2, 3, 65, 0.3)):
        b["harp"].add(harp(m, int(bar * 4 + beat)), at(bar, beat), g)
    for k, m in enumerate((62, 65, 69, 70, 74, 77, 81, 82)):
        b["harp"].add(harp_fast(m), at(3, 0.25 + k * 0.25), 0.3)
    tune("solo", violin, 4, [(None, 2), (69, 0.5), (74, 0.5), (77, 1), (81, 1.5), (79, 0.5), (77, 2)], 0.24, 0, 31)
    chord("pad", "Dm", 3, BAR * 2.9, 0.12, strings, 0, 32)
    suck(6, 0.6, 0.5)
    boom(6, 0.9, 2.4)
    for q in range(6):
        heart(6, q, 0.7)
    chord("choir", "Eb", 6, BAR * 1.45, 0.15, choir, -12, 33)
    boom(7.5, 0.5, 1.8)
    chord("choir", "Dm", 7.5, BAR * 1.5, 0.13, choir, -12, 34)
    b["harp"].add(harp(81, 35), at(7.5), 0.36)
    b["harp"].add(harp(77, 36), at(8, 1), 0.3)
    new[0] = False

    # 0-9: la cabina di notte, la porta, il cortile (4,5), i vestiti (7).
    low_drone(0, 7.2, 0.42)
    for bar, beat, m in ((0, 2, 74), (1, 1, 69), (1, 3, 77), (2, 1.5, 76), (3, 0, 62), (3, 2, 74), (4, 0.5, 68)):
        b["harp"].add(harp(m, bar), at(bar, beat), 0.42)
    tune("solo", violin, 1, [(74, 3), (69, 1), (74, 3), (None, 1)], 0.17)
    boom(4.5, 0.85, 2.4)
    b["bell"].add(church_bell(50), at(4.5), 0.4)
    for bar in (4.5, 5.5):
        heart(bar, 0, 0.6)
        heart(bar, 2, 0.55)
        for k in range(8):
            b["harp"].add(harp_fast((74, 75, 69, 68)[k % 4]), at(bar, k / 2), 0.13)
    chord("choir", "Dm", 4.5, BAR * 1.2, 0.13, choir, -12)
    chord("choir", "Eb", 5.7, BAR * 1.3, 0.16, choir, -12, 9)
    riser(6, 7, 0.6)
    suck(7, 0.5, 0.7)
    for bar, name in ((7, "Dm"), (8, "A")):
        stalk(bar, name, 0.95)
    boom(7, 0.7)
    tune("solo", violin, 7, [(74, 0.5), (76, 0.5), (77, 1), (74, 1), (70, 0.5), (74, 0.5), (76, 1), (79, 1), (77, 0.5), (76, 0.5), (73, 1)], 0.28)
    suck(9, 0.7, 0.7)

    # 9-12: la conca di giorno, la fila al tramonto.
    for bar, name in ((9, "Bb"), (10, "F"), (11, "C")):
        bright(bar, name, 1.05)
    new[0] = True
    bright(17, "Gm", 1.05)  # la battuta in piu' dello schedario
    tune("solo", flute, 17, [(82, 1), (79, 0.5), (82, 0.5), (86, 1), (84, 1)], 0.32)
    new[0] = False
    b["cym"].add(crash(), at(9), 0.16)
    tune("solo", flute, 9, [(77, 1.5), (79, 0.5), (81, 1), (82, 1), (84, 2), (81, 1), (77, 1)], 0.32)
    tune("solo", flute, 11, [(79, 1.5), (81, 0.5), (79, 1), (76, 1)], 0.32)
    for k in range(16):
        b["low"].add(string_stac(48, BEAT * 0.2, k), at(11, k / 4), 0.08 + 0.02 * k)
    roll(11, 12, 0.7)
    riser(11, 12, 0.7, 4)

    # 12-24: i trentasei. Un colpo a ogni mostro; sopra, il tema che cresce.
    for bar, name in zip(range(12, 24), ("Dm", "Dm", "Bb", "C", "Dm", "F", "Gm", "A", "Bb", "C", "Dm", "A")):
        parade(bar, name, 0.8 + 0.02 * (bar - 12))
        if bar > 15:
            chord("choir", name, bar, BAR * 0.98, 0.1 + 0.015 * (bar - 16), choir, 0, bar)
        if bar > 19:
            for k in range(16):
                b["viol"].add(string_stac(TRIAD[name][k % 3] + 12, BEAT * 0.2, k), at(bar, k / 4), 0.16)
    slam(12, "Dm", 0.8, 0.6)
    slam(16, "Dm", 0.6, 0.6)
    slam(20, "Bb", 0.7, 0.6)
    MARCH = [(62, 1), (65, 0.5), (69, 0.5), (74, 1.5), (72, 0.5), (69, 1), (65, 1), (67, 1), (69, 1), (70, 1.5), (69, 0.5), (65, 1), (62, 1), (64, 2), (67, 2)]
    tune("horn", horn, 12, MARCH, 0.36, -12)
    tune("horn", horn, 16, MARCH[:8] + [(69, 1), (70, 1), (74, 1.5), (72, 0.5), (70, 1), (67, 1), (69, 2), (73, 2)], 0.4, -12)
    tune("horn", horn, 20, [(77, 2), (74, 1), (77, 1), (79, 2), (76, 1), (79, 1), (81, 2), (77, 1), (81, 1), (82, 1), (81, 1), (79, 1), (76, 1)], 0.42, -12)
    tune("viol", violin, 20, [(77, 2), (74, 1), (77, 1), (79, 2), (76, 1), (79, 1), (81, 2), (77, 1), (81, 1), (82, 1), (81, 1), (79, 1), (76, 1)], 0.24, 0, 3)
    roll(23, 24, 0.8)
    suck(24, 0.5, 0.8)

    # 24-33: il combattimento. L'orda, gli elite (29), l'All-Out (31).
    for bar, name in ((24, "Dm"), (25, "Dm"), (26, "Bb"), (27, "C"), (28, "A")):
        gallop(bar, name, 1.0, True, 1.0)
        stabs(bar, name)
    slam(24, "Dm", 0.95)
    tune("horn", horn, 24, THEME + [(70, 2), (77, 2), (76, 1), (72, 1), (79, 2), (76, 1), (73, 1), (69, 2)], 0.42, -12)
    tune("horn", horn, 24, THEME + [(70, 2), (77, 2), (76, 1), (72, 1), (79, 2), (76, 1), (73, 1), (69, 2)], 0.2, 0, 2)
    boom(29, 1.0, 2.0)
    b["bell"].add(church_bell(50), at(29), 0.5)
    low_drone(29, 2.0, 0.4, 5)
    chord("choir", "Dm", 29, BAR * 0.98, 0.28, choir, -12, 14)
    chord("choir", "Eb", 30, BAR * 0.98, 0.32, choir, -12, 15)
    for q in range(4):
        b["drum"].add(taiko(0), at(29, q * 2), 0.8)
        b["timp"].add(timpani(50), at(29, q * 2), 0.6)
    tune("horn", horn, 29, [(45, 1.5), (41, 0.5), (38, 2), (46, 1.5), (43, 0.5), (39, 2)], 0.44, 0, 9)
    riser(30, 31, 0.8, 8)
    roll(30.5, 31, 0.6)
    slam(31, "Bb", 0.9, 0.8)
    slam(32, "D", 1.1, 1.4)
    chord("choir", "Bb", 31, BAR * 0.98, 0.26, choir, 0, 16)
    chord("choir", "D", 32, BAR * 0.98, 0.32, choir, 0, 17)
    for k in range(4, 16):
        b["low"].add(string_stac(46, BEAT * 0.2, k), at(31, k / 4), 0.14 + 0.02 * k)
    suck(33, 0.6, 0.8)

    # 33-39: la luna rossa, poi il tempo fermo (34,5).
    boom(33, 1.0, 2.4)
    low_drone(33, 1.5, 0.42, 5)
    chord("choir", "Dm", 33, BAR * 1.4, 0.26, choir, -12, 18)
    for beat in (0, 2, 4):
        heart(33, beat, 0.9)
    riser(33.5, 34.5, 0.8, 6)
    boom(34.5, 1.15, 2.8)
    for m in (38, 50, 57):
        b["drone"].add(strings(m, BAR * 4.4, m + 3), at(34.6), 0.17)
    for q in range(36):
        b["harp"].add(harp_fast((74, 69, 77, 69, 76, 69, 74, 69)[q % 8]), at(34.5, q / 2), 0.1 + 0.004 * q)
    for q in range(5):
        heart(34.5, q * 4, 0.5)
    for k in range(24):
        b["low"].add(string_stac(45, BEAT * 0.2, k), at(37.5, k / 4), 0.12 + 0.012 * k)
    chord("choir", "A", 38, BAR * 0.98, 0.16, choir, -12, 40)
    roll(38, 39, 0.7)
    riser(37, 39, 1.0, 5)
    suck(39, 0.5, 0.9)

    # 39-42: la raffica.
    for bar, name in ((39, "Dm"), (40, "Bb"), (41, "A")):
        slam(bar, name, 1.0 + 0.06 * (bar - 39), 0.7 if bar < 41 else 1.4)
        if bar < 41:
            for k in range(4, 15):
                b["low"].add(string_stac(BASS[name] + 12, BEAT * 0.2, k), at(bar, k / 4), 0.12 + 0.02 * k)
            roll(bar + 0.6, bar + 1, 0.4)
            suck(bar + 1, 0.35, 0.6)
    chord("choir", "A", 41, BAR * 0.9, 0.26, choir, 0, 50)
    roll(41.4, 42, 0.8)

    # 42-50: le mosse, una dietro l'altra. Tutto al galoppo, un colpo a ogni mezza battuta.
    for bar, name in zip(range(42, 50), ("Dm", "Bb", "F", "C", "Dm", "Gm", "Bb", "A")):
        gallop(bar, name, 1.0, True, 1.05)
        stabs(bar, name, 0.28, (0.0, 1.0, 2.0, 3.0))
        chord("choir", name, bar, BAR * 0.98, 0.2 + 0.015 * (bar - 42), choir, 0, 20 + bar)
        for half in (0.0, 2.0):
            b["drum"].add(taiko(0), at(bar, half), 0.8)
            b["cym"].add(crash(), at(bar, half), 0.1)
        for k in range(4):
            b["drum"].add(tom(BASS[name] + 19 - 2 * k, k), at(bar, 3 + k / 4), 0.26 + 0.07 * k)
    slam(42, "Dm", 0.9)
    slam(46, "Dm", 0.85)
    chase = [(81, 1), (77, 0.5), (74, 0.5), (77, 1), (81, 1), (82, 1.5), (81, 0.5), (77, 1), (74, 1), (84, 1), (81, 0.5), (77, 0.5), (81, 1), (84, 1), (86, 1.5), (84, 0.5), (82, 1), (79, 1),
             (81, 1), (77, 0.5), (74, 0.5), (77, 1), (81, 1), (82, 1), (79, 1), (82, 1), (86, 1), (89, 1.5), (86, 0.5), (82, 1), (86, 1), (88, 2), (85, 2)]
    tune("horn", horn, 42, chase, 0.42, -12)
    tune("viol", violin, 42, chase, 0.28, 0, 3)
    for k in range(16):
        b["drum"].add(snare(k % 2), at(49, k / 4), 0.06 + 0.3 * k / 16)
    suck(50, 0.6, 0.9)

    # 50-55,5: il temporale, poi una reazione a battuta (51,5 52,5 53,5 54,5).
    boom(50, 0.9)
    low_drone(50, 1.5, 0.4, 7)
    for k in range(24):
        b["low"].add(string_stac(38 if k % 4 else 45, BEAT * 0.2, k), at(50, k / 4), 0.14 + 0.012 * k)
    heart(50, 0, 0.7)
    riser(50.5, 51.5, 0.9, 12)
    for q, name in ((51.5, "Dm"), (52.5, "F"), (53.5, "C"), (54.5, "A")):
        suck(q, 0.3, 0.6)
        slam(q, name, 0.95, 0.8)
        for k in range(2, 13):
            b["low"].add(string_stac((BASS[name] if BASS[name] > 30 else BASS[name] + 12) + 12, BEAT * 0.2, k), at(q, k / 4), 0.2)
            b["viol"].add(string_stac(TRIAD[name][k % 3] + 12, BEAT * 0.2, k), at(q, k / 4), 0.16)
    chord("choir", "A", 54.5, BAR * 0.95, 0.24, choir, 0, 52)

    # 55,5-63: il bivacco, poi le passive: un passo storto e curioso, un colpetto a ognuna.
    chord("pad", "F", 55.5, BAR * 1.45, 0.24, strings, 0, 53)
    b["low"].add(bass(41, BAR * 1.4), at(55.5), 0.3)
    tune("solo", flute, 55.5, [(None, 0.5), (81, 1), (77, 0.5), (72, 1), (77, 1), (79, 1), (76, 1)], 0.3)
    for bar, name in zip(range(6), ("Dm", "Gm", "Bb", "C", "Dm", "A")):
        pluck(57 + bar, name, 1.0, bar % 2 == 1)
        chord("pad", name, 57 + bar, BAR * 0.98, 0.12, strings, 0, 54 + bar)
    for k in range(4):
        b["bell"].add(church_bell(62 + (0, 3, 7, 10)[k]), at(57 + 1.5 * k), 0.16)
        b["drum"].add(taiko(0), at(57 + 1.5 * k), 0.6)
        b["cym"].add(crash(), at(57 + 1.5 * k), 0.1)
        boom(57.75 + 1.5 * k, 0.5, 0.8)
    tune("solo", violin, 57, [(74, 0.5), (76, 0.5), (77, 1), (74, 0.5), (70, 1), (74, 0.5), (79, 1), (77, 0.5), (74, 0.5), (70, 2), (77, 0.5), (79, 0.5), (82, 1), (77, 1), (74, 1),
                              (79, 1), (76, 0.5), (72, 0.5), (79, 2), (81, 0.5), (79, 0.5), (77, 1), (74, 1), (69, 1), (73, 1), (76, 1), (81, 2)], 0.26)
    suck(63, 0.6, 0.7)

    # 63-68,5: la bestia, e il prezzo. Grave, poi un orologio; i colori tornano a 67,5.
    boom(63, 1.0, 2.4)
    b["bell"].add(church_bell(50), at(63), 0.5)
    low_drone(63, 4.6, 0.4, 11)
    chord("choir", "Dm", 63, BAR * 0.98, 0.26, choir, -12, 60)
    for beat in (0, 2):
        heart(63, beat, 0.85)
    tune("horn", horn, 63, [(45, 1.5), (41, 0.5), (38, 2)], 0.42, 0, 9)
    slam(64, "Dm", 0.85, 0.6)
    for k in range(3):
        b["drum"].add(tom(50 - 4 * k, k), at(64.35 + 0.3 * k), 0.5)
    for bar in (65, 66, 67):
        for k in range(8 if bar < 67 else 4):
            b["harp"].add(harp_fast((74, 69, 77, 69, 76, 69, 74, 68)[k]), at(bar, k / 2), 0.24)
            b["low"].add(string_stac(38 if k % 2 == 0 else 50, BEAT * 0.2, k), at(bar, k / 2), 0.16 + 0.05 * (bar - 65))
        heart(bar, 0, 0.6)
    suck(67.5, 0.6, 0.6)
    tune("harp", lambda m, ln, s: harp(m, s), 67.5, [(77, 1), (74, 0.5), (77, 0.5), (81, 1), (84, 1)], 0.55)
    chord("pad", "Bb", 67.5, BAR * 1.0, 0.24, strings, 0, 62)
    chord("choir", "Bb", 67.5, BAR * 1.0, 0.14, choir, 0, 64)
    b["low"].add(bass(46, BAR * 0.9), at(67.5), 0.34)

    # 68,5-73,5: crescere. La mossa nuova, poi tutto sale verso la luce e si ferma prima.
    for bar, name in ((68.5, "F"), (69.5, "C")):
        if bar < 69 or True:
            tr = TRIAD[name]
            chord("pad", name, bar, BAR * (0.98 if bar < 69 else 0.5), 0.22, strings, 0, int(bar))
            for k in range(8 if bar < 69 else 4):
                b["harp"].add(harp_fast((tr[0], tr[1], tr[2], tr[0] + 12)[k % 4]), at(bar, k / 2), 0.28)
                b["low"].add(string_stac((BASS[name] if BASS[name] > 30 else BASS[name] + 12) + 12, BEAT * 0.25, k), at(bar, k / 2), 0.24)
            for pos in (0, 1.5) if bar > 69 else (0, 1.5, 2, 3):
                b["drum"].add(taiko(int(pos) % 2), at(bar, pos), 0.36)
    tune("viol", violin, 68.5, [(77, 1), (74, 0.5), (77, 0.5), (81, 1), (79, 1), (79, 1), (84, 1)], 0.26, 0, 3)
    for k, name in enumerate(("Dm", "Bb", "F", "C")):
        bar = 70 + k * 0.875
        chord("pad", name, bar, BAR * 0.87, 0.18 + 0.05 * k, strings, 0, 70 + k)
        chord("choir", name, bar, BAR * 0.87, 0.1 + 0.06 * k, choir, 0, 70 + k)
        n = 7 if k < 2 else 14
        for q in range(n):
            tr = TRIAD[name]
            b["harp"].add(harp_fast((tr[0], tr[1], tr[2], tr[0] + 12)[q % 4] + (12 if k > 1 else 0)), at(bar, q * 3.5 / n), 0.18 + 0.04 * k)
        heart(bar, 0, 0.5)
    tune("horn", horn, 71.75, [(72, 1.75), (77, 1.75), (79, 1), (81, 1), (84, 1.5)], 0.36, -12)
    riser(71.5, 73.5, 1.0, 21)
    roll(72.7, 73.5, 0.8)
    suck(73.5, 0.5, 0.8)

    # 73,5-82: il mondo. Il libro, poi la cavalcata col tema in maggiore.
    b["bell"].add(gong(4), at(73.5), 0.25)
    chord("pad", "Bb", 73.5, BAR * 0.75, 0.24, strings, 0, 74)
    chord("pad", "C", 74.25, BAR * 0.75, 0.26, strings, 0, 75)
    for k in range(12):
        b["harp"].add(harp_fast((70, 74, 77, 82, 86, 82, 72, 76, 79, 84, 88, 84)[k]), at(73.5, k / 2), 0.32)
    tune("solo", flute, 73.5, [(None, 0.5), (77, 0.5), (82, 1), (86, 1), (84, 1), (79, 1), (84, 1)], 0.3)
    roll(74.4, 75, 0.7)
    riser(74, 75, 0.6, 22)
    for bar, name in zip(range(75, 82), ("Bb", "F", "C", "Dm", "Bb", "C", "D")):
        gallop(bar, name, 0.85, True, 0.9 if bar < 78 else 1.0)
        chord("pad", name, bar, BAR * 0.98, 0.24, strings, 0, bar)
        chord("choir", name, bar, BAR * 0.98, 0.18, choir, 0, bar)
        if bar > 77:
            stabs(bar, name, 0.2)
    slam(75, "Bb", 0.8)
    slam(79, "Bb", 0.7)
    ride = HOPE[:8] + [(79, 2), (84, 2), (81, 1), (82, 1), (84, 1), (86, 1), (89, 1.5), (86, 0.5), (82, 1), (86, 1), (88, 1.5), (84, 0.5), (79, 1), (84, 1), (86, 4)]
    tune("horn", horn, 75, ride, 0.42, -12)
    tune("viol", violin, 75, ride, 0.28, 0, 3)
    suck(82, 0.8, 0.9)

    # 82-87: la tana. Campana, coro grave; il cuore accelera.
    for bar, name in zip(range(82, 87), ("Dm", "Eb", "Dm", "Gm", "A")):
        b["bell"].add(church_bell(50 if name != "Eb" else 51), at(bar), 0.45)
        chord("choir", name, bar, BAR * 0.98, 0.24 + 0.03 * (bar - 82), choir, -12, 70 + bar)
        b["drone"].add(strings((BASS[name] if BASS[name] > 30 else BASS[name] + 12), BAR * 0.98, bar), at(bar), 0.42)
        for beat in ((0, 2) if bar < 85 else (0, 1, 2, 3)):
            heart(bar, beat, 0.75)
    boom(82, 1.0, 2.4)
    boom(84, 0.9, 2.0)
    tune("horn", horn, 82, [(None, 1), (45, 1), (41, 0.5), (38, 1.5), (46, 1.5), (43, 0.5), (39, 2), (50, 1), (45, 1), (38, 2), (43, 2), (46, 2), (49, 2), (52, 2)], 0.48, 0, 9)
    roll(86, 87, 0.95)
    riser(85, 87, 1.0, 11)

    # 87-95: il duello.
    for bar, name in zip(range(87, 95), ("Dm", "Dm", "Bb", "C", "Dm", "Gm", "Bb", "A")):
        gallop(bar, name, 0.95, True, 1.0)
        chord("choir", name, bar, BAR * 0.98, 0.22, choir, 0, 90 + bar)
        stabs(bar, name, 0.26, (0.0, 1.5, 3.0))
        for k in range(4):
            b["drum"].add(tom(BASS[name] + 19 - 2 * k, k), at(bar, 3 + k / 4), 0.3 + 0.08 * k)
    slam(87, "Dm", 1.0)
    slam(89, "Bb", 0.75, 0.8)
    slam(91, "Dm", 0.9, 0.8)
    slam(93, "Bb", 0.8, 0.8)
    lead = THEME + [(70, 2), (77, 2), (76, 1), (72, 1), (79, 2), (81, 2), (77, 1), (74, 1), (82, 1.5), (81, 0.5), (79, 1), (74, 1), (82, 2), (86, 2), (85, 1), (81, 1), (85, 2)]
    tune("horn", horn, 87, lead, 0.42, -12)
    tune("horn", horn, 87, lead, 0.2, 0, 2)
    suck(95, 0.5, 0.9)

    # 95-98: chi lo ferma? Sirena bassa, cuore, archi stretti. A 98 lo ferma.
    boom(95, 1.15, 2.6)
    b["bell"].add(gong(4), at(95), 0.4)
    for m in (26, 38, 39):
        b["drone"].add(strings(m, BAR * 3.0, m + 9), at(95), 0.36)
    for q in range(12):
        heart(95, q, 0.9)
    for k in range(48):
        b["viol"].add(string_stac((81, 82)[k // 2 % 2], BEAT * 0.2, k), at(95, k / 4), 0.07 + 0.005 * k)
    chord("choir", "Eb", 95, BAR * 2.9, 0.22, choir, -12, 120)
    roll(97, 98, 0.9)
    riser(96, 98, 1.0, 31)
    slam(98, "D", 1.1, BAR * 0.8)
    b["horn"].add(brass(66, BAR * 0.9, 4), at(98), 0.42)
    b["viol"].add(violin(86, BAR * 0.9, 5), at(98), 0.3)

    # 99-103: di nuovo all'attacco. 103-107: tutto insieme, sempre piu' stretto.
    for bar, name in zip(range(99, 107), ("Gm", "Bb", "C", "A", "Dm", "Bb", "Gm", "A")):
        late = bar > 102
        gallop(bar, name, 1.05 if late else 0.95, True, 1.1 if late else 1.0)
        chord("choir", name, bar, BAR * 0.98, 0.32 if late else 0.26, choir, 0, 131 + bar)
        stabs(bar, name, 0.28, (0.0, 1.0, 2.0, 3.0) if late else (0.0, 1.5, 3.0))
        if late:
            chord("choir", name, bar, BAR * 0.98, 0.2, choir, -12, 145 + bar)
            slam(bar, name, 0.7 + 0.1 * (bar - 103), 0.6)
            b["bell"].add(church_bell(50), at(bar), 0.3)
    slam(101, "C", 0.8, 0.8)
    push = [(79, 1.5), (77, 0.5), (74, 1), (79, 1), (82, 1.5), (81, 0.5), (77, 1), (74, 1), (84, 2), (79, 1), (76, 1), (81, 2), (85, 2)]
    last = [(81, 2), (77, 1), (74, 1), (82, 1.5), (81, 0.5), (77, 1), (74, 1), (79, 2), (82, 1), (86, 1), (85, 1), (81, 1), (85, 1), (88, 1)]
    tune("horn", horn, 99, push + last, 0.44, -12)
    tune("horn", horn, 99, push + last, 0.22, 0, 2)
    tune("viol", violin, 103, last, 0.25, 0, 3)
    for k in range(32):
        b["drum"].add(snare(k % 2), at(105, k / 4), 0.06 + 0.32 * k / 32)
    suck(107, 0.6, 1.0)

    # 107: l'ultimo colpo, il nero, il cuore. 108: il nome.
    slam(107, "Dm", 1.15, 0.35)
    heart(107, 2.4, 0.9)
    suck(108, 0.55, 1.0)
    T = 108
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
    with ProcessPoolExecutor(int(os.environ.get("PROC", "4"))) as pool:
        done = dict(pool.map(finish, [(n, t.x, t.pan, t.low, t.high, t.wet) for n, t in tracks.items()]))
    for n, x in done.items():
        print("%-6s picco %.2f  rms %.3f" % (n, np.abs(x).max(), np.sqrt(np.mean(x ** 2))))
    x = sum(done.values())
    # Il tempo fermo (battute 34,5-38 della seconda stesura): ovattato, come nel gioco; si riapre col colpo.
    a, z = int(moved(34.52) * BAR * RATE), int(moved(38.2) * BAR * RATE)
    e = int(moved(39.0) * BAR * RATE)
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
