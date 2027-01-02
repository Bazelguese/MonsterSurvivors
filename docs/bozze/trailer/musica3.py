"""La musica del trailer introduttivo (quarta stesura): strumenti del gioco (tools/music_*.py), Re minore, 150 bpm, 86 battute (una battuta = 1,6 s = 96 fotogrammi).
Va a onde come i tagli (tagli3.py): lo stesso tema torna a ogni onda, ogni volta piu' pieno; sul lago restano un pedale e una voce sola.
Uso: python3 musica3.py <file.wav> [battuta d'inizio battuta di fine]."""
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
BARS = 86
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

    def race(a, z, name, g0, g1):
        """Semicrome sul grave che crescono: la corsa verso il colpo dopo."""
        n = int(round((z - a) * 16))
        r = BASS[name] if BASS[name] > 30 else BASS[name] + 12
        for k in range(n):
            b["low"].add(string_stac(r + 12, BEAT * 0.2, k), at(a, k / 4), g0 + (g1 - g0) * k / n)

    def quiet(bar, length, name, seed):
        """Il lago: un pedale e il coro lontano."""
        low_drone(bar, length * 0.97, 0.32, seed)
        chord("pad", name, bar, BAR * length * 0.97, 0.1, strings, 0, seed)

    def hit(bar, name, g=0.5):
        b["drum"].add(taiko(0), at(bar), 0.9 * g)
        b["drum"].add(kick(), at(bar), 0.7 * g)
        for m in TRIAD[name]:
            b["stab"].add(brass(m - 12, BEAT * 0.4, int(bar * 4)), at(bar), 0.3 * g)

    # 0-4. Il gancio: un colpo per taglio, poi il vuoto.
    boom(0, 0.9, 2.0)
    low_drone(0, 1.2, 0.3, 1)
    race(0, 1, "Dm", 0.05, 0.3)
    riser(0, 1, 0.6)
    for bar, name in ((1, "Dm"), (1.5, "Eb"), (2, "Gm"), (2.25, "Gm"), (2.5, "Bb"), (2.75, "A")):
        hit(bar, name, 1.0)
    race(1, 3, "Dm", 0.26, 0.4)
    chord("choir", "Dm", 1, BAR, 0.2, choir, 0, 2)
    chord("choir", "A", 2, BAR, 0.26, choir, 0, 3)
    roll(2, 3, 0.7)
    slam(3, "Dm", 1.0, 0.5)
    heart(3.5, 0.6, 0.8)

    # 4-7. Prima domanda: l'arpa comincia il tema e non lo finisce.
    quiet(4, 3, "Dm", 21)
    for bar, beat, m, g in ((4, 1, 62, 0.4), (4, 3, 69, 0.36), (5, 1, 74, 0.42), (5, 3, 69, 0.36), (6, 0, 74, 0.42), (6, 1, 77, 0.42), (6, 2.5, 76, 0.36)):
        b["harp"].add(harp(m, int(bar * 4 + beat)), at(bar, beat), g)
    riser(6.3, 7, 0.4)
    suck(7, 0.5, 0.5)

    # 7-21. Prima onda: parte in punta di piedi e a ogni quattro battute si aggiunge qualcosa.
    for bar, name in ((7, "Dm"), (8, "Dm"), (9, "Bb"), (10, "A")):
        stalk(bar, name, 0.75 + 0.08 * (bar - 7), bar > 7)
    boom(7, 0.6)
    boom(9.5, 0.6, 2.0)
    b["bell"].add(church_bell(50), at(9.5), 0.3)
    tune("solo", violin, 7, [(None, 2), (74, 0.5), (76, 0.5), (77, 1), (74, 1), (70, 0.5), (74, 0.5), (69, 2), (77, 1), (76, 0.5), (74, 0.5), (70, 2), (74, 0.5), (76, 0.5), (79, 1), (77, 0.5), (76, 0.5), (73, 1)], 0.26)
    slam(11.25, "Dm", 0.7, 0.5)
    for bar, name in zip(range(11, 15), ("Dm", "F", "Gm", "A")):
        gallop(bar, name, 0.72, bar > 12, 0.75)
    tune("horn", horn, 11, [(None, 1)] + THEME[:5] + [(74, 1), (72, 1), (77, 2), (74, 1), (70, 1), (74, 1), (79, 1), (76, 1), (73, 1)], 0.36, -12)
    slam(13.75, "Gm", 0.5, 0.4)
    for bar, name in ((15, "Bb"), (16, "F"), (17, "C")):
        bright(bar, name, 1.05)
        gallop(bar, name, 0.4, False, 0.4)
    b["cym"].add(crash(), at(15.25), 0.16)
    tune("solo", flute, 15, [(77, 1.5), (79, 0.5), (81, 1), (82, 1), (84, 2), (81, 1), (77, 1), (79, 1), (81, 1)], 0.34)
    for k in range(6):
        hit(17.5 + k / 4, ("C", "C", "Dm", "Dm", "Bb", "A")[k], 0.7 + 0.05 * k)
    race(17.5, 19, "C", 0.14, 0.34)
    slam(19, "D", 0.8, 0.5)
    gallop(19, "D", 0.8, True, 0.8, True)
    suck(19.5, 0.4, 0.6)
    boom(19.5, 1.0, 2.4)
    low_drone(19.5, 1.5, 0.42, 5)
    chord("choir", "Dm", 19.5, BAR * 1.4, 0.26, choir, -12, 18)
    for beat in (0, 2, 4):
        heart(19.5, beat, 0.9)
    riser(20, 21, 0.8, 6)

    # 21-28. Il tempo fermo (ovattato in fondo al file), la costellazione, la raffica.
    boom(21, 1.15, 2.8)
    for m in (38, 50, 57):
        b["drone"].add(strings(m, BAR * 3.9, m + 3), at(21.1), 0.17)
    for q in range(32):
        b["harp"].add(harp_fast((74, 69, 77, 69, 76, 69, 74, 69)[q % 8]), at(21, q / 2), 0.1 + 0.005 * q)
    for q in range(4):
        heart(21, q * 4, 0.5)
    race(23.5, 25, "A", 0.1, 0.36)
    chord("choir", "A", 24, BAR * 0.98, 0.18, choir, -12, 40)
    roll(24, 25, 0.7)
    riser(23, 25, 1.0, 5)
    suck(25, 0.5, 0.9)
    for bar, name in ((25, "Dm"), (26, "Bb"), (27, "A")):
        slam(bar, name, 1.0 + 0.06 * (bar - 25), 0.7 if bar < 27 else 1.4)
        if bar < 27:
            race(bar + 0.25, bar + 0.95, name, 0.16, 0.36)
            roll(bar + 0.6, bar + 1, 0.4)
            suck(bar + 1, 0.35, 0.6)
    chord("choir", "A", 27, BAR * 0.95, 0.26, choir, 0, 50)

    # 28-31. Le sciarpe: una nota per una; poi il violino canta il tema, da solo.
    quiet(28, 3, "Bb", 32)
    for k, m in enumerate((62, 65, 69, 70, 74, 77, 81, 82)):
        b["harp"].add(harp_fast(m), at(28, 0.25 + k * 0.25), 0.34)
    tune("solo", violin, 29.25, [(74, 1), (69, 0.5), (74, 0.5), (77, 1), (76, 0.5), (74, 0.5), (81, 2), (79, 0.5), (77, 0.5)], 0.3, 0, 31)
    roll(30.4, 31, 0.5)
    riser(30.2, 31, 0.5, 9)
    suck(31, 0.45, 0.7)

    # 31-47. Seconda onda: in maggiore, tutti insieme. Il tema lo prendono i corni con i violini.
    plan = ("Bb", "F", "C", "Dm", "Bb", "F", "Gm", "A")
    for bar, name in zip(range(31, 39), plan):
        if bar == 37:
            pluck(bar, name, 0.9)
            chord("pad", name, bar, BAR * 0.98, 0.2, strings, 0, 53)
            continue
        gallop(bar, name, 0.9, True, 0.95)
        chord("pad", name, bar, BAR * 0.98, 0.16, strings, 0, bar)
        stabs(bar, name, 0.22)
        if bar > 33:
            chord("choir", name, bar, BAR * 0.98, 0.16, choir, 0, bar)
    slam(31, "Bb", 0.85, 0.7)
    for bar, name in ((32, "F"), (36, "F")):
        suck(bar, 0.3, 0.5)
        slam(bar, name, 0.9, 0.7)
    for bar, name in ((33.5, "C"), (34.75, "Bb"), (35.25, "Bb"), (35.5, "Bb"), (35.75, "A"), (38, "A")):
        hit(bar, name, 0.7)
    up = HOPE[:8] + [(79, 1), (77, 1), (74, 1), (77, 1), (81, 2), (77, 1), (74, 1), (82, 1.5), (81, 0.5), (77, 1), (79, 1), (81, 3), (None, 1)]
    tune("horn", horn, 31, up, 0.4, -12)
    tune("viol", violin, 31, up, 0.26, 0, 3)
    tune("solo", flute, 37, [(None, 0.5), (82, 1), (79, 0.5), (74, 1), (79, 1)], 0.3)
    suck(38.5, 0.4, 0.7)
    boom(38.5, 1.0, 2.2)
    b["bell"].add(church_bell(50), at(38.5), 0.45)
    low_drone(38.5, 2.5, 0.4, 11)
    chord("choir", "Dm", 38.5, BAR * 0.98, 0.26, choir, -12, 60)
    heart(38.5, 0, 0.85)
    heart(38.5, 2, 0.85)
    slam(39.5, "Dm", 0.8, 0.5)
    for k in range(8):
        b["harp"].add(harp_fast((74, 69, 77, 69, 76, 69, 74, 68)[k]), at(40, k / 2), 0.26)
    race(40, 41, "Dm", 0.1, 0.3)
    roll(40.5, 41, 0.5)
    for bar, name in zip(range(41, 45), ("Dm", "Bb", "C", "A")):
        gallop(bar, name, 1.0, True, 1.0)
        stabs(bar, name, 0.26, (0.0, 1.5, 3.0))
        chord("choir", name, bar, BAR * 0.98, 0.22, choir, 0, 20 + bar)
    slam(41, "Dm", 0.9, 0.5)
    for bar, name in ((41.5, "Dm"), (42.25, "Bb"), (43.5, "C"), (43.75, "C"), (44, "A"), (44.5, "A")):
        hit(bar, name, 0.75)
    run = [(81, 1), (77, 0.5), (74, 0.5), (77, 1), (81, 1), (82, 1.5), (81, 0.5), (77, 1), (74, 1), (84, 1), (81, 0.5), (79, 0.5), (76, 1), (84, 1), (85, 2), (81, 1), (85, 1)]
    tune("horn", horn, 41, run, 0.42, -12)
    tune("viol", violin, 41, run, 0.28, 0, 3)
    for k, name in enumerate(("Dm", "Bb", "F", "C")):
        bar = 45 + k * 0.5
        chord("pad", name, bar, BAR * 0.5, 0.2 + 0.05 * k, strings, 0, 70 + k)
        chord("choir", name, bar, BAR * 0.5, 0.12 + 0.07 * k, choir, 0, 70 + k)
        for q in range(8):
            tr = TRIAD[name]
            b["harp"].add(harp_fast((tr[0], tr[1], tr[2], tr[0] + 12)[q % 4] + (12 if k > 1 else 0)), at(bar, q / 4), 0.2 + 0.04 * k)
        heart(bar, 0, 0.5)
    tune("horn", horn, 45, [(69, 2), (74, 2), (77, 2), (79, 1), (84, 1)], 0.36, -12)
    riser(45.3, 46.8, 1.0, 21)
    roll(46, 46.8, 0.8)

    # 47-49. La luna rossa: il mezzo tono sbagliato, e il cuore.
    suck(47, 0.3, 0.7)
    boom(47, 1.0, 2.6)
    low_drone(47, 2, 0.34, 33)
    chord("choir", "Eb", 47, BAR * 1.9, 0.17, choir, -12, 33)
    for q in range(4):
        heart(47, q * 2, 0.6 + 0.1 * q)
    for beat, m in ((1, 75), (3, 74), (5.5, 69)):
        b["harp"].add(harp(m, int(beat * 4)), at(47, beat), 0.34)

    # 49-68. Terza onda: la paura. Campane e coro basso fra i galoppi, poi il tema intero, e si sale fino al colpo.
    for bar, name in ((49, "Dm"), (50, "Eb"), (51, "Dm"), (52, "A")):
        b["bell"].add(church_bell(50 if name != "Eb" else 51), at(bar), 0.4)
        chord("choir", name, bar, BAR * 0.98, 0.26 + 0.03 * (bar - 49), choir, -12, 70 + bar)
        b["drone"].add(strings((BASS[name] if BASS[name] > 30 else BASS[name] + 12), BAR * 0.98, bar), at(bar), 0.4)
        race(bar, bar + 1, name, 0.1 + 0.05 * (bar - 49), 0.16 + 0.06 * (bar - 49))
        for beat in range(0, 4, 2 if bar < 51 else 1):
            heart(bar, beat, 0.7)
    tune("horn", horn, 49, [(45, 1.5), (41, 0.5), (38, 2), (46, 1.5), (43, 0.5), (39, 2), (50, 1), (45, 1), (38, 2), (49, 2)], 0.46, 0, 9)
    gallop(50.5, "Eb", 0.9, True, 0.9, True)
    for bar, name in ((50, "Eb"), (50.5, "Eb"), (51.25, "Dm"), (51.75, "Gm"), (52.25, "A")):
        hit(bar, name, 0.9)
    roll(52, 52.75, 0.8)
    slam(52.75, "Dm", 1.0, 0.6)
    plan = ("Dm", "Bb", "C", "Dm", "Gm", "Bb", "A", "Dm", "F", "C", "A")
    for bar, name in zip(range(53, 64), plan):
        gallop(bar, name, 1.0, True, 1.0)
        chord("choir", name, bar, BAR * 0.98, 0.2 + 0.01 * (bar - 53), choir, 0, 90 + bar)
        stabs(bar, name, 0.26, (0.0, 1.5, 3.0))
        for k in range(4):
            b["drum"].add(tom(BASS[name] + 19 - 2 * k, k), at(bar, 3 + k / 4), 0.28 + 0.06 * k)
    for bar, name in ((56, "Dm"), (59, "A"), (61, "F"), (62.6, "C")):
        suck(bar, 0.3, 0.5)
        slam(bar, name, 0.95, 0.8)
    for bar, name in ((53.75, "Dm"), (54.25, "Bb"), (56.5, "Dm"), (57, "Gm"), (57.25, "Gm"), (57.5, "Gm"), (59.75, "A"), (60.25, "Dm"), (60.75, "Dm"), (63.25, "A")):
        hit(bar, name, 0.75)
    lead = THEME + [(70, 2), (77, 2), (76, 1), (72, 1), (79, 2), (81, 2), (77, 1), (74, 1), (82, 1.5), (81, 0.5), (79, 1), (74, 1), (82, 2), (86, 2), (85, 1), (81, 1), (85, 2),
                    (86, 2), (81, 1), (77, 1), (81, 1.5), (84, 0.5), (81, 1), (77, 1), (84, 2), (79, 2), (85, 2), (88, 2)]
    tune("horn", horn, 53, lead, 0.42, -12)
    tune("horn", horn, 53, lead, 0.2, 0, 2)
    tune("viol", violin, 60, lead[-15:], 0.22, 0, 3)
    suck(64, 0.5, 0.9)
    boom(64, 1.15, 2.6)
    b["bell"].add(gong(4), at(64), 0.4)
    for m in (26, 38, 39):
        b["drone"].add(strings(m, BAR * 2.0, m + 9), at(64), 0.36)
    for q in range(8):
        heart(64, q, 0.9)
    for k in range(32):
        b["viol"].add(string_stac((81, 82)[k // 2 % 2], BEAT * 0.2, k), at(64, k / 4), 0.08 + 0.008 * k)
    chord("choir", "Eb", 64, BAR * 1.95, 0.24, choir, -12, 120)
    roll(65, 66, 0.9)
    riser(64.5, 66, 1.0, 31)
    slam(66, "D", 1.1, BAR * 0.6)
    b["viol"].add(violin(86, BAR * 0.7, 5), at(66), 0.3)
    gallop(66.75, "Bb", 1.05, True, 1.1, True)
    race(66.75, 67.5, "A", 0.24, 0.42)
    hit(66.75, "Bb", 1.0)
    roll(67, 67.5, 0.9)
    slam(67.5, "A", 1.2, 0.7)

    # 68-70. Silenzio: una nota d'arpa per riga, e basta.
    b["drone"].add(strings(38, BAR * 1.9, 77), at(68.1), 0.1)
    for beat, m in ((0.5, 81), (3, 77), (5.5, 76)):
        b["harp"].add(harp(m, int(beat * 7)), at(68, beat), 0.42)
    heart(69, 2.5, 0.5)
    suck(70, 0.45, 0.6)

    # 70-79. Tutto insieme: sotto riparte piano, poi raddoppia ogni due battute; il tema e la sua versione in maggiore si sommano.
    for bar, name in zip(range(70, 77), ("Dm", "Bb", "F", "C", "Dm", "Bb", "A")):
        late = bar - 70
        gallop(bar, name, 0.8 + 0.05 * late, True, 0.85 + 0.05 * late)
        chord("choir", name, bar, BAR * 0.98, 0.2 + 0.025 * late, choir, 0, 131 + bar)
        stabs(bar, name, 0.26, (0.0, 2.0) if late < 2 else (0.0, 1.0, 2.0, 3.0))
        if late > 2:
            chord("choir", name, bar, BAR * 0.98, 0.18, choir, -12, 145 + bar)
            slam(bar, name, 0.6 + 0.08 * (late - 3), 0.5)
    slam(70, "Dm", 0.9, 0.7)
    for k in range(8):
        hit(76 + k / 8, "A", 0.6)
    last = THEME[:7] + [(82, 1.5), (81, 0.5), (77, 1), (74, 1), (81, 2), (77, 1), (81, 1), (84, 1.5), (82, 0.5), (79, 1), (84, 1), (86, 2), (81, 1), (86, 1), (89, 1.5), (86, 0.5), (82, 1), (86, 1), (88, 2), (85, 2)]
    tune("horn", horn, 70, last, 0.44, -12)
    tune("horn", horn, 70, last, 0.22, 0, 2)
    tune("viol", violin, 72, last[11:], 0.26, 0, 3)
    for k in range(32):
        b["drum"].add(snare(k % 2), at(75, k / 4), 0.06 + 0.32 * k / 32)
    slam(77, "Bb", 1.0, 0.8)
    race(77.25, 78, "Bb", 0.2, 0.42)
    chord("choir", "Bb", 77, BAR * 0.98, 0.34, choir, 0, 160)
    slam(78, "D", 1.15, 1.2)
    chord("choir", "D", 78, BAR * 0.74, 0.4, choir, 0, 161)
    suck(78.75, 0.4, 0.9)
    slam(78.75, "Dm", 1.15, 0.35)
    heart(79, 1.0, 0.9)
    suck(79.5, 0.35, 0.9)

    # 79,5. Il nome.
    T = 79.5
    boom(T, 1.15, 3.0)
    b["bell"].add(gong(500), at(T), 0.6)
    b["bell"].add(church_bell(50), at(T), 0.6)
    b["drum"].add(taiko(0), at(T), 1.1)
    b["cym"].add(crash(), at(T), 0.4)
    for m, g in ((26, 0.5), (38, 0.5), (45, 0.36), (50, 0.3), (57, 0.22), (62, 0.18)):
        b["drone"].add(strings(m, BAR * 3.2, m + 1), at(T), g)
    for m, g in ((50, 0.3), (57, 0.26), (62, 0.24), (69, 0.18)):
        b["choir"].add(choir(m, BAR * 2.6, m), at(T), g)
    for m in (38, 45, 50):
        b["horn"].add(brass(m, BAR * 1.2, m), at(T), 0.4)
    tune("solo", violin, T + 0.5, [(74, 2), (69, 1), (74, 1), (77, 1.5), (76, 1.0), (74, 3)], 0.26)

    # 83. L'ultima domanda: la stessa arpa dell'inizio, che anche stavolta non finisce la frase.
    b["drone"].add(strings(38, BAR * 2.4, 78), at(83), 0.14)
    for bar, beat, m in ((83, 0.5, 62), (83, 2, 69), (83, 3.5, 74), (84, 1, 69), (84, 2, 74), (84, 3, 77), (85, 0.5, 76)):
        b["harp"].add(harp(m, int(bar * 4 + beat)), at(bar, beat), 0.42)
    boom(85.5, 0.7, 1.0)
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
    # Il tempo fermo (battute 21-24): ovattato, come nel gioco; si riapre col colpo.
    a, z = int(21.02 * BAR * RATE), int(24.2 * BAR * RATE)
    e = int(25.0 * BAR * RATE)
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
