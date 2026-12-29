#!/usr/bin/env python3
"""Forno delle voci del Coro (docs/superpowers/specs/2026-12-27-boss-coro-design.md, "Le voci").

Come gli altri forni niente file registrati: qui c'e' una gola (throat), fatta di armoniche e delle
risonanze della bocca, e tutto il Coro e' QUELLA gola copiata tante volte, perche' le facce sono calchi
dello stesso volto. Le regole:
- nessuna parola, mai: solo vocali, fiato e un borbottio che non si capisce;
- una arriva sempre dopo le altre (LATE, uguale a late_seconds di choir_model.tres);
- quando ti fissano tacciono: il borbottio di fondo si spegne, ed e' quello che si sente.

Scrive audio/sfx/choir_*.wav (.ogg per quelli che si ripetono), data/sounds/choir_*.tres e
data/config/choir_sounds.tres (quando parte ognuno, tabelle in fondo: si cambiano qui).

Uso:
    python3 tools/choir_bake.py                 tutto (meno di un minuto)
    python3 tools/choir_bake.py roar own        solo quelli nominati
    python3 tools/choir_bake.py --data          solo i dati
    python3 tools/choir_bake.py --preview DIR   in piu' un'immagine per ognuno
Serve numpy, scipy e ffmpeg. Dopo, in Godot si importa.
"""

import argparse
import os
import sys

import numpy as np
from scipy import signal

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lake_bake import SFX_DIR, Scene as Lake, level  # noqa: E402
from music_run import write_import, write_ogg, write_wav  # noqa: E402
from sfx_bake import RATE, ROOT, write_preview  # noqa: E402

LATE = 0.85
STEP = 64
# Quanta dell'eco del lago resta qui.
NEAR = 0.3
# Le bocche: dove risuonano (Hz), quanto forte, quanto larghe. "m" = chiusa.
MOUTHS = {
    "a": ((760, 1.0, 110), (1180, 0.55, 130), (2550, 0.22, 200), (3500, 0.12, 280)),
    "o": ((520, 1.0, 90), (860, 0.5, 110), (2450, 0.10, 200), (3300, 0.05, 280)),
    "u": ((320, 1.0, 70), (740, 0.28, 100), (2250, 0.04, 200), (3200, 0.02, 280)),
    "e": ((500, 1.0, 90), (1750, 0.35, 140), (2500, 0.22, 200), (3450, 0.10, 280)),
    "i": ((290, 1.0, 60), (2150, 0.30, 140), (2950, 0.25, 220), (3600, 0.14, 280)),
    "m": ((240, 1.0, 80), (980, 0.05, 200), (2200, 0.015, 300), (3200, 0.006, 300)),
}


class Scene(Lake):
    """Il posto: una radura, non un lago. Poca eco: i silenzi devono restare silenzi."""

    def add(self, x, at, gain=1.0, pan=0.0, far=0.4):
        super().add(x, at, gain, pan, far * NEAR)


def dice(seed):
    return np.random.default_rng(seed)


def clock(length):
    return np.arange(int(round(length * RATE))) / RATE


def line(t, *points):
    """Una spezzata: (secondo, valore), ..."""
    return np.interp(t, [p[0] for p in points], [p[1] for p in points])


def band(x, low, high, order=2):
    return signal.sosfilt(signal.butter(order, [low, min(high, RATE * 0.47)], "band", fs=RATE, output="sos"), x)


def low(x, cut, order=2):
    return signal.sosfilt(signal.butter(order, cut, "low", fs=RATE, output="sos"), x)


def wander(n, speed, seed):
    """Un numero che va a spasso piano fra -1 e 1: niente di vivo sta fermo."""
    r = dice(seed)
    knots = max(int(n / RATE * speed) + 3, 4)
    return np.interp(np.arange(n), np.linspace(0, n, knots), r.uniform(-1.0, 1.0, knots))


def mouth_gain(freqs, shape, size):
    total = np.zeros_like(freqs)
    for f, g, w in shape:
        total = total + g / (1.0 + ((freqs / size - f) / (w * 0.5)) ** 2)
    return total


def mouth_at(freqs, times, path, size):
    """Quanto lascia passare la bocca, a ogni frequenza e in ogni momento. path = [(secondo, vocale), ...]."""
    out = np.zeros(np.broadcast(freqs, times).shape)
    knots = [p[0] for p in path]
    for k, (_at, name) in enumerate(path):
        share = np.interp(times, knots, [1.0 if j == k else 0.0 for j in range(len(path))]) if len(path) > 1 else np.ones_like(times)
        out += mouth_gain(freqs, MOUTHS[name], size) * share
    return out


def breathe(length, path, loud, seed, size=1.0, sharp=1.0):
    """Fiato che passa da quella bocca: un sussurro, un'inspirazione."""
    n = int(round(length * RATE))
    f, times, x = signal.stft(dice(seed).standard_normal(n), RATE, nperseg=1024, noverlap=768)
    shape = mouth_at(f[:, None] * np.ones((1, times.size)), np.ones((f.size, 1)) * times[None, :], path, size) + 0.03
    lift = np.clip(f / 900.0, 0.15, 1.6)[:, None] ** sharp
    y = signal.istft(x * shape * lift, RATE, nperseg=1024, noverlap=768)[1]
    return np.pad(y, (0, max(n - y.size, 0)))[:n] * loud * 6.0


def throat(length, pitch, path, loud, seed, breath=0.12, size=1.0, rough=0.0, bright=1.0, shake=0.0):
    """La gola. pitch e loud = un numero per campione; rough = quanto si rompe; bright = quanto grida."""
    n = int(round(length * RATE))
    t = np.arange(n) / RATE
    r = dice(seed)
    pitch = np.broadcast_to(pitch, n) * (1.0 + 0.006 * wander(n, 9.0, seed + 1) + 0.004 * wander(n, 2.0, seed + 2) + shake * np.sin(2 * np.pi * 5.1 * t + r.uniform(0, 6)))
    turn = 2.0 * np.pi * np.cumsum(pitch) / RATE
    coarse = np.arange(0, n, STEP)
    base, slow = pitch[coarse], t[coarse]
    out = np.zeros(n)
    for k in range(1, min(int(8200.0 / np.max(base)), 70) + 1):
        amp = mouth_at(k * base, slow, path, size) * k ** (-0.55 / bright)
        if np.max(amp) > 1e-3:
            out += np.interp(np.arange(n), coarse, amp) * np.sin(k * turn + r.uniform(0.0, 2.0 * np.pi) * 0.35)
    if rough > 0.0:
        out *= 1.0 + rough * np.sin(0.5 * turn) + rough * 0.6 * wander(n, 60.0, seed + 3)
    out /= max(np.sqrt(np.mean(out ** 2)), 1e-6)
    return (out * 0.25 * loud + breathe(length, path, loud, seed + 4, size) * breath) * (1.0 + 0.08 * wander(n, 7.0, seed + 5))


def clay(x):
    """Dietro ogni voce c'e' una maschera vuota di coccio: rimbomba un po' e toglie l'aria in alto."""
    return low(x + 0.7 * band(x, 390.0, 640.0), 6200.0)


def knock(seed, hard=1.0, big=1.0):
    """Una maschera che sbatte: coccio vuoto."""
    r = dice(seed)
    t = clock(0.22)
    base = r.uniform(620.0, 1050.0) / big
    out = np.zeros(t.size)
    for ratio, g, d in ((1.0, 1.0, 0.030), (1.58, 0.7, 0.020), (2.31, 0.5, 0.013), (3.47, 0.35, 0.008), (0.52, 0.6, 0.040)):
        out += g * np.sin(2 * np.pi * base * ratio * r.uniform(0.97, 1.03) * t) * np.exp(-t / (d * big))
    out += band(r.standard_normal(t.size), 1500.0, 9000.0) * np.exp(-t / 0.0022) * 0.9
    return out * hard


def palm(seed):
    """Una mano che si aggrappa alla stoffa."""
    r = dice(seed)
    t = clock(0.16)
    return band(r.standard_normal(t.size), 220.0, 1700.0) * np.exp(-t / 0.018) + np.sin(2 * np.pi * r.uniform(95.0, 150.0) * t) * np.exp(-t / 0.028) * 0.7


def cloth(length, loud, seed, dark=1.0):
    """Stoffa pesante che si muove: fruscio che va a pieghe."""
    n = int(round(length * RATE))
    r = dice(seed)
    folds = np.clip(wander(n, 26.0, seed + 1) * 0.6 + wander(n, 7.0, seed + 2) * 0.5 + 0.45, 0.0, 1.4)
    x = r.standard_normal(n)
    return (band(x, 260.0 / dark, 1500.0 / dark) + 0.5 * band(x, 1800.0 / dark, 5200.0 / dark)) * folds * loud


def tear(length, loud, seed):
    """Stoffa che si strappa: i fili cedono uno dopo l'altro, sempre piu' in fretta."""
    n = int(round(length * RATE))
    r = dice(seed)
    t = np.arange(n) / RATE
    rate = line(t, (0, 90), (length * 0.55, 420), (length, 900))
    clicks = (r.random(n) < rate / RATE) * r.uniform(0.3, 1.0, n) * np.sign(r.standard_normal(n))
    x = np.zeros(n)
    for f, g in ((900.0, 0.8), (1900.0, 1.0), (3700.0, 0.8)):
        x += band(clicks, f * 0.7, f * 1.5) * g * 5.0
    return x * loud


def thud(length, top, deep, fall, hard=2.4):
    t = clock(length)
    return np.tanh(hard * np.sin(2 * np.pi * np.cumsum(line(t, (0, top), (fall, deep), (length, deep * 0.9))) / RATE)) * np.exp(-t / (fall * 1.6)) * np.clip(t / 0.003, 0, 1)


def crowd(scene, many, make, at=0.0, spread=0.05, gain=1.0, far=0.4, late=True, seed=0, wide=0.85):
    """La stessa cosa fatta da tanti, quasi insieme; e una dopo. make(i) da' il suono di uno."""
    r = dice(seed + 900)
    for i in range(many):
        scene.add(make(i), at + r.uniform(0.0, spread), gain / np.sqrt(many) * r.uniform(0.75, 1.1), (i / max(many - 1, 1) * 2.0 - 1.0) * wide, far)
    if late:
        scene.add(make(many), at + LATE, gain / np.sqrt(many) * 1.15, 0.12, far * 0.7)


# --- Quelli che si ripetono: li tiene accesi il gioco, piu' o meno forti -------------------------------------


def murmur():
    """Il Coro, sempre: a bocca chiusa borbottano tutti, ognuno per conto suo. Non si capisce niente, e non deve."""
    length = 14.0
    s = Scene(length, loop=True)
    for who in range(7):
        r = dice(100 + who)
        at = r.uniform(0.0, 1.0)
        home = 92.0 * 2.0 ** (r.uniform(-1.0, 4.0) / 12.0)
        while at < length:
            # Una frase: cinque-undici sillabe, che scende alla fine; poi una pausa.
            count = int(r.integers(5, 12))
            beat = r.uniform(0.15, 0.22)
            long_ = count * beat + 0.12
            t = clock(long_)
            path, loud, tone = [(0.0, "m")], [(0.0, 0.0)], []
            for k in range(count):
                here = 0.05 + k * beat
                path += [(here, "m"), (here + beat * 0.5, str(r.choice(["u", "o", "e", "a", "i"], p=[0.32, 0.3, 0.16, 0.14, 0.08])))]
                loud += [(here, 0.22), (here + beat * 0.45, r.uniform(0.6, 1.0))]
                tone.append((here, home * 2.0 ** ((r.uniform(-1.0, 1.6) - 3.2 * k / count) / 12.0)))
            loud += [(long_ - 0.01, 0.0)]
            x = throat(long_, line(t, *tone), path, line(t, *loud), int(r.integers(1e6)), breath=0.28)
            s.add(low(clay(x), 1500.0), at, 0.5, r.uniform(-0.9, 0.9), 0.35)
            at += long_ + r.uniform(0.4, 1.9)
    return s.play(0.6)


def whisper():
    """L'enigma: una faccia sola sussurra, vicinissima. Fiato senza voce, a sillabe."""
    length = 9.0
    s = Scene(length, loop=True)
    r = dice(210)
    at = 0.1
    while at < length - 0.2:
        count = int(r.integers(4, 9))
        for _k in range(count):
            long_ = r.uniform(0.10, 0.21)
            t = clock(long_)
            path = [(0.0, "m"), (long_ * 0.4, str(r.choice(list("aeiou")))), (long_, "u")]
            s.add(breathe(long_, path, np.sin(np.pi * t / long_) ** 0.8, int(r.integers(1e6)), 1.0, 1.3), at, r.uniform(0.6, 1.0), 0.1 + r.uniform(-0.08, 0.08), 0.06)
            if r.random() < 0.3:
                # Una esse, una ti.
                hiss = clock(0.05)
                s.add(band(r.standard_normal(hiss.size), 4200.0, 9000.0) * np.sin(np.pi * hiss / 0.05), at + long_ * 0.9, 0.35, 0.1, 0.05)
            at += long_ + r.uniform(0.0, 0.05)
        at += r.uniform(0.35, 0.9)
    return s.play(0.5)


def drag():
    """Striscia: stoffa bagnata per terra, e le mani che la tirano avanti."""
    length = 7.0
    s = Scene(length, loop=True)
    n = int(length * RATE)
    t = np.arange(n) / RATE
    pull = 0.45 + 0.55 * np.clip(np.sin(2 * np.pi * t * 5.0 / length) * 1.4, 0.0, 1.0)
    for ear, seed in ((-0.6, 301), (0.6, 305)):
        s.add(cloth(length, pull, seed, dark=1.9), 0.0, 0.8, ear, 0.2)
    r = dice(309)
    for _k in range(46):
        s.add(palm(int(r.integers(1e6))), r.uniform(0.0, length), r.uniform(0.2, 0.6), r.uniform(-0.9, 0.9), 0.3)
    return s.play(0.5)


# --- Nel duello e nella tana -----------------------------------------------------------------------------


def glance():
    """Si voltano a guardarti: ventitre colli insieme, un colpo secco di coccio, un'inspirazione corta. Una dopo."""
    s = Scene(2.0)

    def one(i):
        t = clock(0.5)
        x = breathe(0.5, [(0, "e"), (0.4, "i")], line(t, (0, 0), (0.10, 0.2), (0.34, 1.0), (0.37, 0), (0.5, 0)), 400 + i)
        x[: int(0.22 * RATE)] += knock(430 + i, 0.8)
        return x
    crowd(s, 15, one, 0.02, 0.028, 1.6, 0.35, seed=1)
    return s.play(0.6)


def roar():
    """Cantano tutte insieme, addosso a te: un accordo che non chiude, a gola aperta. Una attacca dopo, e resta sola."""
    s = Scene(4.6)
    notes = (110.0, 110.0, 116.5, 130.8, 164.8, 174.6, 220.0, 233.1, 261.6, 329.6, 349.2)

    def one(i):
        late = i == len(notes)
        t = clock(2.35)
        f = (155.6 if late else notes[i]) * line(t, (0, 0.88), (0.16, 1.0), (1.6, 1.01), (2.35, 0.94))
        loud = line(t, (0, 0), (0.10, 0.8), (0.45, 1.0), (1.35, 0.95), (1.75, 0.35), (2.3, 0))
        return clay(throat(2.35, f, [(0, "o"), (0.22, "a"), (1.5, "a"), (2.2, "o")], loud, 500 + i, 0.2, rough=0.24, bright=1.5, shake=0.006))
    crowd(s, len(notes), one, 0.0, 0.07, 2.2, 0.4, seed=2)
    s.add(thud(1.6, 96.0, 41.0, 0.3), 0.0, 0.9, 0.0, 0.3)
    return s.play(1.1)


def scream():
    """Il volto grande, la prima volta che apre la bocca: le stesse voci, un'ottava sotto, e una gola sola che le tiene."""
    s = Scene(5.2)
    notes = (46.2, 55.0, 58.3, 92.5, 110.0, 116.5, 138.6, 174.6, 233.1, 277.2, 370.0, 392.0)

    def one(i):
        late = i == len(notes)
        t = clock(3.0)
        f = (207.7 if late else notes[i]) * line(t, (0, 0.7), (0.22, 1.05), (0.5, 1.0), (2.0, 0.97), (3.0, 0.72))
        loud = line(t, (0, 0), (0.05, 0.6), (0.3, 1.0), (1.9, 0.9), (2.9, 0))
        return clay(throat(3.0, f, [(0, "u"), (0.25, "a"), (2.0, "a"), (3.0, "u")], loud, 540 + i, 0.35, 0.82 if f[0] < 90 else 1.0, 0.45, 1.7))
    crowd(s, len(notes), one, 0.0, 0.05, 2.4, 0.42, seed=3)
    s.add(thud(2.4, 120.0, 33.0, 0.5), 0.0, 1.3, 0.0, 0.3)
    t = clock(2.6)
    s.add(breathe(2.6, [(0, "a")], line(t, (0, 0), (0.1, 1), (1.6, 0.6), (2.6, 0)), 560, 0.8), 0.0, 0.5, 0.0, 0.3)
    return s.play(1.3)


def poise():
    """Si tendono sopra qualcuno: la stoffa tira, e tutte trattengono il fiato."""
    s = Scene(2.4)
    t = clock(1.2)
    s.add(cloth(1.2, line(t, (0, 0), (0.15, 0.8), (0.7, 0.5), (1.2, 0)), 570, 1.5), 0.0, 0.8, 0.0, 0.3)
    creak = band(signal.sawtooth(2 * np.pi * np.cumsum(line(t, (0, 88), (0.8, 132), (1.2, 120))) / RATE), 340.0, 1500.0) * np.clip(np.sin(2 * np.pi * np.cumsum(line(t, (0, 11), (0.9, 26), (1.2, 14))) / RATE), 0, 1) ** 4
    s.add(creak * line(t, (0, 0), (0.2, 1), (0.8, 0.8), (1.2, 0)), 0.05, 0.35, -0.2, 0.3)
    crowd(s, 9, lambda i: breathe(1.0, [(0, "o"), (0.7, "e")], line(clock(1.0), (0, 0), (0.62, 1.0), (0.68, 0), (1.0, 0)), 580 + i), 0.05, 0.12, 0.9, 0.3, seed=4)
    return s.play(0.6)


def embrace():
    """L'Abbraccio: la stoffa arriva (1,25), poi le mani, una sull'altra, sempre piu' strette. Un sospiro di sollievo, tutte."""
    s = Scene(3.8)
    t = clock(1.3)
    s.add(cloth(1.3, line(t, (0, 0), (0.7, 0.25), (1.2, 1.0), (1.3, 0)), 600, 1.2), 0.0, 1.0, 0.0, 0.25)
    s.add(thud(0.9, 120.0, 48.0, 0.2), 1.25, 1.3, 0.0, 0.2)
    r = dice(602)
    at = 1.25
    for k in range(26):
        s.add(palm(610 + k), at, 0.9 - 0.02 * k, r.uniform(-0.8, 0.8), 0.25)
        at += 0.018 + 0.0032 * k
    t = clock(1.4)
    s.add(cloth(1.4, line(t, (0, 0.6), (0.9, 0.35), (1.4, 0)), 604, 1.8), 1.27, 0.6, 0.1, 0.25)
    crowd(s, 11, lambda i: clay(throat(1.1, 104.0 * 2 ** ((i % 4) / 12.0) * line(clock(1.1), (0, 1.1), (1.1, 0.86)), [(0, "m"), (0.3, "o"), (1.0, "m")], line(clock(1.1), (0, 0), (0.3, 1), (1.1, 0)), 640 + i, 0.8)), 1.65, 0.12, 0.8, 0.35, seed=5)
    return s.play(0.7)


def canon(which):
    """Il Canone: un gruppo attacca la stessa nota degli altri, piu' in alto. Tre entrate, una per colpo."""
    note = (146.8, 174.6, 220.0)[which]
    s = Scene(2.7)

    def one(i):
        t = clock(1.25)
        f = note * (1.0, 1.0, 2.0, 0.5)[i % 4] * line(t, (0, 0.94), (0.09, 1.0), (1.0, 1.0), (1.25, 0.97))
        return clay(throat(1.25, f, [(0, "u"), (0.12, "o"), (0.5, "a"), (1.2, "o")], line(t, (0, 0), (0.05, 0.7), (0.4, 1.0), (0.8, 0.5), (1.25, 0)), 700 + which * 20 + i, 0.18, bright=1.25, shake=0.005))
    crowd(s, 7, one, 0.0, 0.035, 1.8, 0.45, late=False, seed=6 + which, wide=0.6)
    return s.play(1.0)


def gust_in():
    """La Voltata: di spalle, tutte prendono fiato. L'aria se ne va dalla radura."""
    s = Scene(1.5)
    t = clock(1.2)
    crowd(s, 11, lambda i: breathe(1.2, [(0, "u"), (1.0, "e")], line(t, (0, 0), (0.5, 0.3), (1.12, 1.0), (1.16, 0), (1.2, 0)), 760 + i), 0.0, 0.04, 1.3, 0.25, late=False, seed=9)
    s.add(band(dice(771).standard_normal(t.size), 90.0, 420.0) * line(t, (0, 0), (1.1, 1.0), (1.16, 0), (1.2, 0)), 0.0, 0.9, 0.0, 0.2)
    return s.play(0.3)


def gust_out():
    """La Voltata: si girano, e il fiato esce da ventitre maschere vuote. Un vento che fischia nel coccio."""
    s = Scene(3.4)
    t = clock(2.0)
    push = line(t, (0, 0), (0.03, 1.0), (0.45, 0.8), (1.1, 0.25), (2.0, 0))
    s.add(band(dice(780).standard_normal(t.size), 120.0, 1300.0) * push, 0.0, 1.3, -0.3, 0.25)
    s.add(band(dice(781).standard_normal(t.size), 300.0, 3600.0) * push, 0.0, 0.9, 0.3, 0.25)

    def one(i):
        f = (196.0, 233.1, 277.2, 311.1, 370.0, 415.3, 466.2, 554.4)[i % 8] * line(t, (0, 0.8), (0.12, 1.0), (1.2, 0.96), (2.0, 0.8))
        turn = 2 * np.pi * np.cumsum(f * (1 + 0.006 * wander(t.size, 8, 790 + i))) / RATE
        return (np.sin(turn) + 0.22 * np.sin(3 * turn)) * push ** 1.4 * (0.75 + 0.25 * wander(t.size, 14, 800 + i))
    crowd(s, 8, one, 0.0, 0.05, 0.8, 0.45, seed=10)
    s.add(thud(1.2, 88.0, 38.0, 0.25), 0.0, 1.2, 0.0, 0.2)
    return s.play(0.8)


def stare():
    """Lo Sguardo: si accendono uno alla volta, ognuno una voce sottile attaccata a quella di prima. Quando ci sono tutti
    (1,5) tacciono di colpo, e qualcosa si crepa."""
    s = Scene(3.4)
    many = 16
    for i in range(many):
        at = 0.10 + 1.15 * (i / many) ** 0.8
        long_ = 1.5 - at
        t = clock(long_)
        f = 415.3 * 2.0 ** ((i % 8) * 0.55 / 12.0) * (2.0 if i % 5 == 4 else 1.0)
        loud = line(t, (0, 0), (0.06, 0.5), (long_ - 0.012, 1.0), (long_, 0))
        s.add(throat(long_, f, [(0, "u"), (long_, "i")], loud, 820 + i, 0.3, 1.05), at, 0.34, (i / (many - 1) * 2 - 1) * 0.9, 0.12)
    r = dice(850)
    t = clock(0.5)
    s.add(band(r.standard_normal(t.size), 900.0, 9000.0) * np.exp(-t / 0.010), 1.5, 1.6, 0.0, 0.15)
    s.add(thud(0.7, 210.0, 70.0, 0.08), 1.5, 1.0, 0.0, 0.2)
    at = 1.52
    for k in range(22):
        s.add(knock(860 + k, 0.7 * 0.93 ** k, 0.55), at, 0.9, r.uniform(-0.5, 0.5), 0.2)
        at += r.uniform(0.012, 0.07)
    return s.play(0.8)


def own():
    """La tua voce: una sola, quella in ritardo. Comincia piano, da vicino, e cresce finche' (2,5) e' piu' forte di te."""
    s = Scene(5.0)
    t = clock(3.1)
    f = 164.8 * line(t, (0, 0.98), (0.9, 1.0), (1.7, 1.05), (2.4, 1.19), (2.6, 1.22), (3.1, 0.82))
    loud = line(t, (0, 0), (0.25, 0.07), (1.0, 0.16), (1.8, 0.42), (2.4, 1.0), (2.62, 1.0), (2.8, 0.3), (3.1, 0))
    x = throat(3.1, f, [(0, "u"), (0.8, "o"), (1.8, "a"), (2.6, "a"), (3.1, "o")], loud, 900, 0.35, rough=0.0, bright=1.35, shake=0.004)
    torn = throat(3.1, f, [(0, "o"), (1.8, "a"), (3.1, "a")], loud * line(t, (0, 0), (1.7, 0), (2.4, 0.8), (3.1, 0.5)), 910, 0.3, rough=0.7, bright=1.8)
    s.add(clay(x + torn), 0.0, 1.5, 0.0, 0.12)
    s.add(thud(1.0, 130.0, 44.0, 0.22), 2.5, 1.1, 0.0, 0.2)
    return s.play(1.2)


def hurt():
    """Colpito: le maschere sbattono fra loro, e a tutte manca il fiato."""
    s = Scene(1.6)
    r = dice(930)
    for k in range(13):
        s.add(knock(932 + k, r.uniform(0.5, 1.0)), r.uniform(0.0, 0.16) ** 1.2, 0.7, r.uniform(-0.8, 0.8), 0.25)
    crowd(s, 9, lambda i: clay(throat(0.34, 168.0 * 2 ** ((i % 5) / 12.0) * line(clock(0.34), (0, 1.15), (0.34, 0.8)), [(0, "e"), (0.3, "o")], line(clock(0.34), (0, 0), (0.02, 1), (0.12, 0.6), (0.34, 0)), 950 + i, 0.7, rough=0.3)), 0.01, 0.04, 1.0, 0.3, seed=11)
    return s.play(0.5)


def drop():
    """Mollano tutte: ventitre maschere di coccio per terra, che rimbalzano. Poi la stoffa, vuota."""
    s = Scene(4.2)
    r = dice(970)
    for k in range(23):
        at, hard, wait, tone = 0.32 + r.uniform(0.0, 0.62), 1.0, r.uniform(0.13, 0.24), 980 + k
        for _n in range(6):
            s.add(knock(tone, hard, 1.1), at, 0.75, (k / 22 * 2 - 1) * 0.9, 0.28)
            at += wait
            wait *= 0.62
            hard *= 0.5
    # L'ultima gira su se stessa prima di fermarsi.
    at, wait = 1.7, 0.16
    for k in range(17):
        s.add(knock(1010, 0.42 * 0.93 ** k), at, 0.6, 0.3, 0.3)
        at += wait
        wait *= 0.88
    t = clock(1.5)
    s.add(cloth(1.5, line(t, (0, 0), (0.25, 1.0), (0.5, 0.55), (1.5, 0)), 1020, 1.6), 0.95, 1.1, 0.0, 0.25)
    s.add(thud(1.2, 74.0, 36.0, 0.25), 1.15, 0.9, 0.0, 0.25)
    return s.play(0.8)


def gather():
    """Si rialza: le mani tastano per terra, trovano le facce, se le rimettono. Poi respirano."""
    s = Scene(3.6)
    r = dice(1040)
    for k in range(34):
        s.add(palm(1050 + k), 0.05 + 1.5 * (k / 34) ** 0.8 + r.uniform(0, 0.05), r.uniform(0.3, 0.7), r.uniform(-0.9, 0.9), 0.3)
    for k in range(18):
        s.add(knock(1090 + k, r.uniform(0.25, 0.6))[::-1], 0.35 + 1.2 * k / 18, 0.7, r.uniform(-0.9, 0.9), 0.35)
    t = clock(1.6)
    s.add(cloth(1.6, line(t, (0, 0), (0.9, 0.8), (1.6, 0)), 1110, 1.5), 0.5, 0.8, 0.0, 0.25)
    crowd(s, 11, lambda i: breathe(0.9, [(0, "o"), (0.7, "a")], line(clock(0.9), (0, 0), (0.6, 1), (0.9, 0)), 1120 + i), 1.6, 0.08, 1.2, 0.35, seed=12)
    return s.play(0.7)


def swallow():
    """Meta' vita: le mani si tirano le facce dentro la stoffa, dalla coda in su. Inghiotte."""
    s = Scene(2.0)
    r = dice(1140)
    for k in range(11):
        at = 0.04 + 1.05 * k / 11
        s.add(cloth(0.14, np.sin(np.pi * clock(0.14) / 0.14), 1150 + k, 1.3), at, 0.9, r.uniform(-0.7, 0.7), 0.2)
        # Un sorso: la gola che si chiude su qualcosa.
        t = clock(0.13)
        s.add(np.sin(2 * np.pi * np.cumsum(line(t, (0, 95 + 11 * k), (0.05, 210 + 16 * k), (0.13, 70))) / RATE) * np.sin(np.pi * t / 0.13) ** 0.6, at + 0.05, 0.75, 0.0, 0.15)
        s.add(clay(throat(0.10, 180.0 + 5 * k, [(0, "a"), (0.09, "m")], line(clock(0.10), (0, 0.8), (0.03, 0.9), (0.10, 0)), 1180 + k, 0.4)), at - 0.03, 0.35, r.uniform(-0.6, 0.6), 0.2)
    return s.play(0.4)


def rip():
    """Meta' vita: in cima si apre una fessura, e da dentro le mani spalancano il cappuccio."""
    s = Scene(3.0)
    t = clock(1.45)
    loud = line(t, (0, 0), (0.3, 0.35), (0.72, 0.5), (0.9, 0.75), (1.3, 1.0), (1.45, 0))
    s.add(tear(1.45, loud, 1210), 0.05, 0.9, -0.35, 0.2)
    s.add(tear(1.45, loud, 1211), 0.05, 0.9, 0.35, 0.2)
    for k in range(12):
        s.add(palm(1215 + k), 0.45 + 0.03 * k, 0.8, (k / 11 * 2 - 1) * 0.8, 0.2)
    s.add(cloth(1.0, line(clock(1.0), (0, 1.0), (0.4, 0.5), (1.0, 0)), 1230, 1.7), 1.3, 1.3, 0.0, 0.25)
    s.add(thud(1.4, 82.0, 34.0, 0.3), 1.33, 1.3, 0.0, 0.25)
    return s.play(0.8)


def turned():
    """Di scatto ti guardano tutte: un colpo solo di coccio, asciutto. Poi niente."""
    s = Scene(1.3)
    r = dice(1250)
    for k in range(23):
        s.add(knock(1251 + k, r.uniform(0.7, 1.0), 1.15), r.uniform(0.0, 0.014), 0.8, (k / 22 * 2 - 1) * 0.9, 0.18)
    s.add(thud(0.6, 140.0, 52.0, 0.10), 0.0, 1.2, 0.0, 0.1)
    return s.play(0.35)


def one():
    """Se ne volta una: un collo che gira piano, uno scatto alla fine."""
    s = Scene(1.8)
    t = clock(0.8)
    grip = np.clip(np.sin(2 * np.pi * np.cumsum(line(t, (0, 15), (0.5, 9), (0.8, 22))) / RATE), 0, 1) ** 6
    s.add(band(signal.sawtooth(2 * np.pi * np.cumsum(line(t, (0, 210), (0.8, 150))) / RATE), 500.0, 2600.0) * grip * line(t, (0, 0), (0.1, 1), (0.8, 0.7)), 0.0, 0.5, 0.0, 0.25)
    s.add(knock(1281, 1.0), 0.80, 1.0, 0.0, 0.3)
    return s.play(0.7)


def last():
    """La sua fine: un accordo, e a ogni respiro ne manca una. Resta quella in ritardo, da sola, finche' non ha piu' fiato."""
    s = Scene(7.6)
    notes = (110.0, 130.8, 146.8, 164.8, 174.6, 196.0, 220.0, 246.9, 261.6, 293.7)
    for i, f in enumerate(notes):
        ends = 1.0 + 2.9 * i / (len(notes) - 1)
        t = clock(ends)
        loud = line(t, (0, 0), (0.35, 0.9), (ends - 0.16, 0.7), (ends - 0.02, 0), (ends, 0)) if ends > 0.6 else np.ones(t.size)
        s.add(clay(throat(ends, f * line(t, (0, 0.98), (0.3, 1.0), (ends, 0.985)), [(0, "u"), (0.4, "o"), (ends, "u")], loud, 1300 + i, 0.25, shake=0.004)), 0.0, 0.42, (i / 9 * 2 - 1) * 0.8, 0.45)
    t = clock(5.4)
    f = 155.6 * line(t, (0, 0.97), (0.5, 1.0), (3.2, 1.0), (4.6, 0.93), (5.4, 0.86))
    loud = line(t, (0, 0), (0.6, 0.55), (2.6, 0.7), (3.4, 0.6), (4.3, 0.28), (4.6, 0.32), (5.3, 0))
    s.add(clay(throat(5.4, f, [(0, "o"), (3.0, "a"), (5.0, "u")], loud, 1320, 0.45, shake=0.008)), LATE * 0.5, 0.62, 0.1, 0.35)
    s.add(breathe(0.9, [(0, "a"), (0.8, "o")], line(clock(0.9), (0, 0), (0.3, 0.8), (0.9, 0)), 1330), 5.75, 0.5, 0.1, 0.25)
    return s.play(1.2)


def slam():
    """Nella tana, la testata: tutta la testa per terra, maschere e fiato compresi."""
    s = Scene(2.6)
    s.add(thud(1.8, 118.0, 31.0, 0.34, 3.0), 0.0, 1.9, 0.0, 0.18)
    s.add(cloth(0.8, line(clock(0.8), (0, 1.0), (0.2, 0.5), (0.8, 0)), 1350, 1.8), 0.0, 1.2, 0.0, 0.2)
    r = dice(1352)
    for k in range(16):
        s.add(knock(1355 + k, r.uniform(0.6, 1.0), 1.2), 0.005 + r.uniform(0.0, 0.11), 0.8, r.uniform(-0.8, 0.8), 0.22)
    crowd(s, 9, lambda i: clay(throat(0.4, 98.0 * 2 ** ((i % 5) / 12.0) * line(clock(0.4), (0, 1.2), (0.4, 0.75)), [(0, "a"), (0.35, "u")], line(clock(0.4), (0, 0), (0.015, 1), (0.4, 0)), 1375 + i, 0.8, rough=0.4)), 0.01, 0.03, 1.2, 0.25, seed=13)
    return s.play(0.6)


def scythe():
    """Nella tana, il collo che falcia: una vela bagnata che passa, con le voci dentro."""
    s = Scene(2.4)
    t = clock(1.1)
    push = line(t, (0, 0), (0.12, 0.7), (0.26, 1.0), (0.5, 0.6), (1.1, 0))
    for pan, seed, at in ((-0.8, 1400, 0.0), (0.0, 1404, 0.06), (0.8, 1408, 0.13)):
        s.add(band(dice(seed).standard_normal(t.size), 110.0, 900.0) * push * 1.3 + cloth(1.1, push, seed + 1, 1.2), at, 1.0, pan, 0.2)
    crowd(s, 9, lambda i: clay(throat(0.8, 123.5 * 2 ** ((i % 6) / 12.0) * line(clock(0.8), (0, 0.85), (0.25, 1.12), (0.8, 0.8)), [(0, "u"), (0.25, "a"), (0.8, "u")], line(clock(0.8), (0, 0), (0.22, 1), (0.8, 0)), 1420 + i, 0.4)), 0.0, 0.2, 0.9, 0.35, seed=14)
    s.add(thud(0.9, 90.0, 40.0, 0.2), 0.04, 1.0, 0.0, 0.2)
    return s.play(0.7)


def rises():
    """Si alza in tutta la sua altezza: un telo enorme che si srotola, e un lamento basso che sale con lui."""
    s = Scene(4.2)
    t = clock(2.8)
    s.add(cloth(2.8, line(t, (0, 0), (0.5, 0.7), (2.0, 1.0), (2.8, 0)), 1450, 1.7), 0.0, 1.0, -0.4, 0.25)
    s.add(cloth(2.8, line(t, (0, 0), (0.9, 0.6), (2.2, 1.0), (2.8, 0)), 1454, 1.5), 0.0, 1.0, 0.4, 0.25)
    crowd(s, 11, lambda i: clay(throat(2.7, (65.4, 73.4, 98.0, 110.0, 116.5)[i % 5] * line(clock(2.7), (0, 0.8), (2.0, 1.19), (2.7, 1.12)), [(0, "m"), (1.0, "u"), (2.2, "o"), (2.7, "m")], line(clock(2.7), (0, 0), (1.9, 1), (2.7, 0)), 1460 + i, 0.3)), 0.05, 0.25, 1.4, 0.4, seed=15)
    return s.play(1.0)


def rings():
    """Il collo gli gira attorno a bocche aperte: nessuna voce, solo fiato, che passa da un orecchio all'altro."""
    s = Scene(4.4)
    r = dice(1500)
    for k in range(8):
        at = 0.42 * k
        long_ = 0.72
        x = breathe(long_, [(0, "a"), (long_, "o")], np.sin(np.pi * clock(long_) / long_) ** 1.4, 1510 + k)
        s.add(x, at, 1.0, np.sin(k * 0.9) * 0.95, 0.14)
        s.add(palm(1530 + k), at + r.uniform(0.2, 0.8), 0.3, -np.sin(k * 0.9) * 0.8, 0.25)
    t = clock(3.6)
    s.add(cloth(3.6, line(t, (0, 0), (0.6, 0.5), (3.0, 0.5), (3.6, 0)), 1545, 1.9), 0.0, 0.7, 0.0, 0.2)
    return s.play(0.6)


def name():
    """Il suo nome: un colpo largo, e tutte sulla stessa nota. Quella in ritardo la prende un semitono sopra, e non si corregge."""
    s = Scene(6.0)
    s.add(thud(3.0, 84.0, 27.5, 0.6), 0.0, 1.8, 0.0, 0.25)

    def sings(i):
        late = i == 13
        t = clock(3.6)
        f = 73.4 * (1.0, 1.0, 2.0, 2.0, 4.0, 3.0)[i % 6] * (1.0595 * 2.0 if late else 1.0)
        f = (155.6 if late else f) * line(t, (0, 0.97), (0.4, 1.0), (3.6, 0.995))
        return clay(throat(3.6, f, [(0, "m"), (0.35, "o"), (1.4, "a"), (3.4, "u")], line(t, (0, 0), (0.5, 0.8), (1.3, 1.0), (3.6, 0)), 1560 + i, 0.2, bright=1.2, shake=0.004))
    crowd(s, 13, sings, 0.12, 0.12, 1.9, 0.45, seed=16)
    return s.play(1.4)


# --- I dati ----------------------------------------------------------------------------------------------

UI, WORLD = 1, 0
# nome: (come si fa, si ripete, didascalia, volume in dB, canale, copie insieme, quanto cambia il tono)
SOUNDS = {
    "murmur": (murmur, True, "Il Coro borbotta a bocca chiusa", -8.0, WORLD, 1, 0.0),
    "whisper": (whisper, True, "Il Coro: una faccia sola sussurra l'enigma", -7.5, UI, 1, 0.0),
    "drag": (drag, True, "Il Coro striscia", -7.0, WORLD, 1, 0.0),
    "glance": (glance, False, "Il Coro si volta a guardarti", -9.0, UI, 1, 0.03),
    "roar": (roar, False, "Il Coro canta addosso a te", -4.0, UI, 1, 0.02),
    "scream": (scream, False, "Il volto grande urla", 1.0, UI, 1, 0.0),
    "poise": (poise, False, "Il Coro si tende e trattiene il fiato", -8.0, UI, 1, 0.04),
    "embrace": (embrace, False, "L'Abbraccio", -1.0, UI, 1, 0.03),
    "canon_1": (lambda: canon(0), False, "Il Canone, prima voce", -6.0, UI, 2, 0.0),
    "canon_2": (lambda: canon(1), False, "Il Canone, seconda voce", -7.0, UI, 2, 0.0),
    "canon_3": (lambda: canon(2), False, "Il Canone, terza voce", -4.5, UI, 2, 0.0),
    "gust_in": (gust_in, False, "La Voltata: prendono fiato", -7.0, UI, 1, 0.0),
    "gust_out": (gust_out, False, "La Voltata: il fiato esce", -3.0, UI, 1, 0.02),
    "stare": (stare, False, "Lo Sguardo", -3.0, UI, 1, 0.0),
    "own": (own, False, "La tua voce", -3.5, UI, 1, 0.0),
    "hurt": (hurt, False, "Il Coro è colpito", -8.0, UI, 2, 0.06),
    "drop": (drop, False, "Le maschere cadono", -1.0, UI, 1, 0.0),
    "gather": (gather, False, "Le mani riprendono le facce", -7.0, UI, 1, 0.0),
    "swallow": (swallow, False, "Il Coro inghiotte le sue facce", -9.0, UI, 1, 0.0),
    "rip": (rip, False, "Il cappuccio si apre", -1.5, UI, 1, 0.0),
    "turned": (turned, False, "Ti guardano tutte", -0.5, UI, 1, 0.0),
    "one": (one, False, "Se ne volta una", -3.0, UI, 1, 0.0),
    "last": (last, False, "Il Coro: ne resta una", -5.0, UI, 1, 0.0),
    "slam": (slam, False, "La testata", 0.0, WORLD, 1, 0.04),
    "scythe": (scythe, False, "Il collo che falcia", -2.0, WORLD, 1, 0.04),
    "rises": (rises, False, "Il Coro si alza", -8.0, UI, 1, 0.0),
    "rings": (rings, False, "Il Coro gli gira attorno", -7.0, UI, 1, 0.0),
    "name": (name, False, "Il Coro: il nome", -2.0, UI, 1, 0.0),
}

# In quale movimento (col corpo o col volto), a che secondo, che suono, di quanto più piano. Un quinto numero = il secondo
# del suono in cui arriva il colpo: allora batte col colpo vero, comunque sia partito il movimento; con True batte quando
# il colpo arriva addosso, non quando scatta.
CUES = [
    ("twitch", 0.45, "glance", 6), ("glance", 0.3, "glance", 5), ("ready_embrace", 0.0, "poise", 0), ("ready_plunge", 0.0, "poise", 2), ("ready_scythe", 0.0, "poise", 3),
    ("embrace", 0.0, "embrace", 0, 1.25), ("turn", 0.0, "gust_in", 0, 1.16), ("turn", 1.2, "gust_out", 0), ("breath", 0.0, "gust_in", 0, 1.16), 
    ("stare", 0.0, "stare", 0, 1.5, True), ("voice", 0.0, "own", 0, 2.5, True), ("hit", 0.0, "hurt", 0),
    ("fall", 0.0, "hurt", 2), ("fall", 0.2, "drop", 0), ("rise", 0.1, "gather", 0), ("gets_up", 0.1, "gather", 0),
    ("split", 0.45, "swallow", 0), ("split", 1.72, "rip", 0), ("split", 4.6, "turned", 0), ("split", 6.35, "scream", 0),
    ("die", 0.0, "last", 0), ("die", 5.8, "drop", 1), ("die_face", 0.3, "last", 0), ("die_face", 6.3, "drop", 0),
    ("one", 0.0, "one", 0), ("all", 0.05, "turned", 3), ("unfolds", 0.0, "rises", 0), ("rings", 0.0, "rings", 0), ("wake", 0.0, "rises", 2),
]
# Quanto borbottano in ogni movimento (dove non è detto: 1). Quando ti fissano, tacciono.
MURMURS = {
    "loom": 0.25, "ready_embrace": 0.15, "ready_canon": 0.0, "ready_turn": 0.1, "ready_stare": 0.0, "ready_voice": 0.0, "embrace": 0.2, "canon": 0.0, "turn": 0.0, "stare": 0.0, "voice": 0.0,
    "hit": 0.3, "fall": 0.0, "down": 0.0, "rise": 0.2, "split": 0.0, "die": 0.0, "twitch": 0.35, "glance": 0.35, "asleep": 0.45, "wake": 0.4, "one": 0.3, "all": 0.0, "unfolds": 0.35, "rings": 0.0, "lies": 0.0, "gets_up": 0.2,
    "ready_plunge": 0.2, "plunge": 0.2, "ready_scythe": 0.2, "scythe": 0.3, "ready_breath": 0.0, "breath": 0.0, "pressed": 0.5, "chorus": 0.0,
}


def write_data():
    for sound, (_make, loops, caption, db, channel, copies, pitch) in SOUNDS.items():
        with open(os.path.join(ROOT, "data/sounds/choir_%s.tres" % sound), "w") as f:
            f.write('[gd_resource type="Resource" script_class="SoundData" format=3]\n\n[ext_resource type="Script" path="res://scripts/resources/sound_data.gd" id="1"]\n'
                    '[ext_resource type="AudioStream" path="res://audio/sfx/choir_%s.%s" id="2"]\n\n[resource]\nscript = ExtResource("1")\ncaption = "%s"\nstream = ExtResource("2")\nchannel = %d\nvolume_db = %s\n' % (sound, "ogg" if loops else "wav", caption, channel, db)
                    + ("pitch_random = %s\n" % pitch if pitch else "") + "max_voices = %d\n" % copies)
    used = sorted({c[2] for c in CUES} | {"murmur", "whisper", "drag", "canon_1", "canon_2", "canon_3"})
    out = ['[gd_resource type="Resource" script_class="ChoirSoundConfig" format=3]', "", '[ext_resource type="Script" path="res://scripts/resources/choir_sound_config.gd" id="1"]', '[ext_resource type="Script" path="res://scripts/resources/choir_cue.gd" id="2"]',
           '[ext_resource type="Script" path="res://scripts/resources/sound_data.gd" id="3"]']
    out += ['[ext_resource type="Resource" path="res://data/sounds/choir_%s.tres" id="%s"]' % (s, s) for s in used]
    for k, (move, at, sound, down, *lands) in enumerate(CUES):
        out += ["", '[sub_resource type="Resource" id="cue_%d"]' % k, 'script = ExtResource("2")', 'movement = &"%s"' % move, "at = %s" % at, 'sound = ExtResource("%s")' % sound, "quieter = %s" % float(down)] + ["lands = %s" % x for x in lands[:1]] + ["arrives = true" for _x in lands[1:]]
    out += ["", "[resource]", 'script = ExtResource("1")', 'cues = Array[ExtResource("2")]([%s])' % ", ".join('SubResource("cue_%d")' % k for k in range(len(CUES))),
            'murmur = ExtResource("murmur")', 'whisper = ExtResource("whisper")', 'drag = ExtResource("drag")', 'songs = Array[ExtResource("3")]([ExtResource("canon_1"), ExtResource("canon_2"), ExtResource("canon_3")])',
            "murmurs = Dictionary[StringName, float]({\n%s\n})" % ",\n".join('&"%s": %s' % kv for kv in MURMURS.items()), ""]
    with open(os.path.join(ROOT, "data/config/choir_sounds.tres"), "w") as f:
        f.write("\n".join(out))


def main(argv):
    parser = argparse.ArgumentParser(description="Forno delle voci del Coro")
    parser.add_argument("names", nargs="*")
    parser.add_argument("--preview", metavar="DIR")
    parser.add_argument("--data", action="store_true")
    args = parser.parse_args(argv)
    unknown = [n for n in args.names if n not in SOUNDS]
    if unknown:
        print("Sconosciuti:", ", ".join(unknown))
        return 1
    if args.preview:
        os.makedirs(args.preview, exist_ok=True)
    for sound in [] if args.data else args.names or list(SOUNDS):
        make, loops = SOUNDS[sound][:2]
        x = level(make(), loops)
        path = os.path.join(SFX_DIR, "choir_" + sound)
        if loops:
            write_ogg(path + ".ogg", x)
            write_import(path + ".ogg", 0, 0, True)
        else:
            write_wav(path + ".wav", x)
        if args.preview:
            write_preview(os.path.join(args.preview, sound + ".png"), sound, x.mean(axis=1))
        print(f"{sound}: {x.shape[0] / RATE:.2f} s, {20.0 * np.log10(np.sqrt(np.mean(x ** 2))):.1f} dB{', si ripete' if loops else ''}", flush=True)
    write_data()
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
