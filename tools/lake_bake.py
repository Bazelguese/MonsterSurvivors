"""Forno del lago: musica e suoni delle domande dell'inizio (LakeSound nel gioco).

Come gli altri forni (tools/sfx_bake.py, tools/music_bake.py, di cui usa gli strumenti), niente file
registrati. Qui non c'e' un brano intero, perche' i tempi li decide chi gioca: ci sono
- i "letti", uno per inquadratura: musica lenta, senza battute, tutta attorno al Re, che si ripete senza stacco;
- le frasi, che partono da una scelta e hanno i tempi della scena: il violino mentre la sciarpa lo avvolge
  (tempi in data/config/lake.tres, "Il volo e il giro": si cambiano insieme) e l'accordo finale;
- i suoni: il vento, l'arpa (una nota sola, il gioco la intona), gocce, passi sull'acqua, stoffa.
Il motivo e' Re La, Fa Mi: la domanda sale, la risposta scende.

Uso:
    python3 tools/lake_bake.py                 tutto
    python3 tools/lake_bake.py violin harp     solo quelli nominati
    python3 tools/lake_bake.py --preview DIR   in piu' un'immagine (forma d'onda e spettrogramma) per ognuno
    python3 tools/lake_bake.py --list          l'elenco

Serve Python 3 con numpy e ffmpeg (e Pillow per --preview). Dopo, in Godot si importa. Sono segnaposto.
"""

import argparse
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from music_action import taiko  # noqa: E402
from music_bake import bass, flute, harp, hz, note_time  # noqa: E402
from music_run import write_import, write_ogg, write_wav  # noqa: E402
from sfx_bake import RATE, ROOT, envelope, fade_out, glide, noise, sine, swell, write_preview  # noqa: E402

MUSIC_DIR = os.path.join(ROOT, "audio", "music")
SFX_DIR = os.path.join(ROOT, "audio", "sfx")
PEAK = 10 ** (-2.0 / 20.0)
# I letti sono tutti forti uguale (valore efficace): quanto si sente ognuno lo dicono i dati.
BED_RMS = 10 ** (-23.0 / 20.0)


def lp(x, cutoff):
    """Lo stesso passa-basso di music_run.py, fatto con le trasformate: svelto anche a pochi Hz."""
    a = 1.0 - np.exp(-2.0 * np.pi * cutoff / RATE)
    n = min(int(np.ceil(np.log(1e-5) / np.log(1.0 - a))) + 1, x.size)
    size = 1 << int(np.ceil(np.log2(x.size + 2 * n)))
    once = np.fft.rfft(a * (1.0 - a) ** np.arange(n), size)
    return np.fft.irfft(np.fft.rfft(x, size) * once * once, size)[: x.size]


def hp(x, cutoff):
    return x - lp(x, cutoff)


# ---------------------------------------------------------------------------
# Il posto: un lago fra i monti, un'eco lunga che si scurisce


def valley(length=4.5, decay=1.35, seed=71):
    """La risposta del posto (sinistra, destra): fruscio che si spegne, prima gli acuti."""
    t = note_time(length)
    out = []
    for ear in range(2):
        x = noise(t.size, seed + ear)
        low = lp(x, 900.0)
        mid = lp(x, 3200.0) - low
        high = hp(lp(x, 7000.0), 3200.0)
        tail = low * 2.2 * np.exp(-t / decay) + mid * np.exp(-t / (decay * 0.62)) + high * 0.5 * np.exp(-t / (decay * 0.25))
        # L'eco comincia un attimo dopo il suono.
        tail *= np.clip((t - 0.018) / 0.05, 0.0, 1.0)
        out.append(tail / np.sqrt(np.sum(tail ** 2)))
    return out


class Scene:
    """Suoni messi a un istante e da una parte, con la loro eco. Se si ripete (loop) quello che esce dalla
    fine rientra dall'inizio, eco compresa."""

    def __init__(self, length, loop=False):
        self.n = int(round(length * RATE))
        self.loop = loop
        self.dry = np.zeros((self.n, 2))
        self.wet = np.zeros((self.n, 2))

    def add(self, x, at, gain=1.0, pan=0.0, far=0.4):
        """far: quanto e' lontano (0 = asciutto, 1 = solo eco)."""
        i = int(at * RATE)
        angle = (pan + 1.0) * np.pi / 4.0
        sides = np.array([np.cos(angle), np.sin(angle)]) * gain
        if self.loop:
            where = (i + np.arange(x.size)) % self.n
        else:
            x = x[: max(self.n - i, 0)]
            where = i + np.arange(x.size)
        for ear in range(2):
            np.add.at(self.dry[:, ear], where, x * sides[ear] * (1.0 - far))
            np.add.at(self.wet[:, ear], where, x * sides[ear] * far)

    def play(self, decay=1.35):
        out = self.dry.copy()
        for ear, tail in enumerate(valley(decay=decay)):
            size = self.n if self.loop else self.n + tail.size
            if self.loop and tail.size > size:
                tail = tail[:size]
            whole = np.fft.irfft(np.fft.rfft(self.wet[:, ear], size) * np.fft.rfft(tail, size), size)
            out[:, ear] += whole[: self.n] * 1.7
        return out - out.mean(axis=0)


# ---------------------------------------------------------------------------
# Strumenti


def body(freq):
    """La cassa di un violino: quanto rinforza ogni frequenza."""
    gain = 0.25
    for middle, wide, loud in ((280.0, 60.0, 0.9), (460.0, 90.0, 1.0), (700.0, 180.0, 0.7), (1100.0, 300.0, 0.55), (2500.0, 700.0, 0.6)):
        gain = gain + loud * np.exp(-((freq - middle) / wide) ** 2)
    return gain


def solo(notes, length, seed, breath=0.03, soft=1.0):
    """Violino solo che lega: notes = (quando, nota, quanto forte), l'ultima resta fino a length. Fra due
    note l'arco non si stacca, il dito scivola; il vibrato arriva piano su ogni nota."""
    t = note_time(length)
    starts = np.array([n[0] for n in notes])
    which = np.clip(np.searchsorted(starts, t, side="right") - 1, 0, len(notes) - 1)
    pitch = np.array([n[1] for n in notes], dtype=np.float64)[which]
    loud = np.array([n[2] for n in notes])[which]
    since = np.maximum(t - starts[which], 0.0)
    # Il dito scivola e l'arco cambia forza piano: due filtri lenti.
    pitch = lp_from(pitch, 9.0)
    loud = lp_from(loud, 2.6)
    shake = np.clip((since - 0.22) / 0.55, 0.0, 1.0)
    rng = np.random.default_rng(seed)
    wander = lp(rng.uniform(-1.0, 1.0, t.size), 3.0)
    wander /= np.max(np.abs(wander))
    speed = 5.3 + 0.4 * wander
    pitch = pitch + 0.17 * shake * np.sin(2.0 * np.pi * np.cumsum(speed) / RATE) + 0.035 * wander
    freq = hz(pitch)
    turn = 2.0 * np.pi * np.cumsum(freq) / RATE
    out = np.zeros_like(t)
    for k in range(1, 19):
        # Piu' forte suona, piu' e' brillante.
        out += np.sin(k * turn) * body(k * freq) / k ** (1.45 - 0.35 * loud) * np.clip((9000.0 - k * freq) / 3000.0, 0.0, 1.0)
    # Ogni nota si gonfia e cala un poco; quando cambia, l'arco alleggerisce.
    bow = loud * (0.62 + 0.38 * np.clip(since / 0.35, 0.0, 1.0)) * (0.94 + 0.06 * wander)
    hiss = hp(lp(rng.uniform(-1.0, 1.0, t.size), 5200.0), 1300.0)
    bow *= np.clip((t - starts[0]) / 0.4, 0.0, 1.0) ** 1.3 * np.clip((length - t) / 1.6, 0.0, 1.0) ** 1.6
    return lp(out * 0.42 + hiss * breath * 6.0 * (0.4 + shake * 0.2), 5200.0 * soft) * bow


def lp_from(x, cutoff):
    """Come lp, ma parte dal primo valore e non da zero."""
    return lp(x - x[0], cutoff) + x[0]


def section(midi, length, seed, rise=1.4, fall=1.8, bright=1.0):
    """Archi in fila, lontani: sei un po' stonati, ognuno col suo respiro."""
    t = note_time(length + fall)
    rng = np.random.default_rng(seed)
    out = np.zeros_like(t)
    top = 1900.0 * bright
    for _ in range(6):
        cents = rng.uniform(-9.0, 9.0)
        f = hz(midi) * 2.0 ** (cents / 1200.0) * (1.0 + 0.0028 * np.sin(2.0 * np.pi * rng.uniform(4.6, 5.8) * t + rng.uniform(0, 6.28)))
        turn = 2.0 * np.pi * np.cumsum(f) / RATE + rng.uniform(0, 6.28)
        own = np.zeros_like(t)
        for k in range(1, 15):
            if k * hz(midi) < 7000.0:
                own += np.sin(k * turn) / k * np.exp(-k * hz(midi) / top)
        out += own * (0.85 + 0.15 * np.sin(2.0 * np.pi * rng.uniform(0.12, 0.3) * t + rng.uniform(0, 6.28)))
    ease = np.minimum(np.clip(t / rise, 0.0, 1.0), np.clip((length + fall - t) / fall, 0.0, 1.0))
    return out * np.sin(ease * np.pi / 2.0) ** 2 / 6.0


def glass(midi, length, seed, wobble=0.004):
    """Un bicchiere sfregato: quasi un'onda pura, che trema come vista attraverso l'acqua."""
    t = note_time(length)
    f = hz(midi) * (1.0 + wobble * np.sin(2.0 * np.pi * 0.7 * t + seed) + wobble * 0.5 * np.sin(2.0 * np.pi * 1.9 * t + seed * 2.0))
    turn = 2.0 * np.pi * np.cumsum(f) / RATE
    x = np.sin(turn) + 0.16 * np.sin(2.0 * turn) + 0.09 * np.sin(3.01 * turn)
    return x * np.sin(np.clip(t / length, 0.0, 1.0) * np.pi) ** 1.5


def chord(scene, notes, at, length, gain, seed, far=0.55, **how):
    for k, m in enumerate(notes):
        spread = (k / max(len(notes) - 1.0, 1.0) - 0.5) * 1.1
        scene.add(section(m, length, seed + k, **how), at, gain, spread, far)


# ---------------------------------------------------------------------------
# I letti


def bed_scarves():
    """Le sciarpe nel vento: archi larghi che si aprono, il Re sempre sotto."""
    s = Scene(28.0, True)
    for k, (notes, low) in enumerate((((50, 57, 62, 65), 38), ((50, 58, 62, 65), 34), ((53, 57, 60, 69), 41), ((50, 55, 58, 62), 43))):
        chord(s, notes, k * 7.0, 6.6, 0.30, 10 * k, rise=2.2, fall=2.6)
        s.add(bass(low, 6.4), k * 7.0 + 0.3, 0.16, 0.0, 0.3)
    for at, m, long_ in ((3.0, 77, 4.5), (9.5, 74, 4.5), (16.5, 72, 4.0), (23.0, 74, 4.5)):
        s.add(section(m, long_, int(at) + 90, rise=2.0, fall=2.4), at, 0.13, 0.5, 0.7)
    return s.play()


def bed_storm():
    """Sta per succedere qualcosa di brutto: archi bassi che tremano, un tamburo lontano."""
    s = Scene(24.0, True)
    t = note_time(24.0)
    for k, (notes, at, long_) in enumerate((((38, 45, 50), 0.0, 11.0), ((38, 46, 50), 8.0, 9.0), ((37, 45, 52), 15.5, 9.0))):
        for j, m in enumerate(notes):
            x = section(m, long_, 200 + 10 * k + j, rise=3.0, fall=3.0, bright=0.8)
            # L'arco trema: fitto, mai del tutto uguale.
            shake = 0.62 + 0.38 * np.sin(2.0 * np.pi * (8.6 + 0.3 * j) * note_time(x.size / RATE) + j)
            s.add(x * shake[: x.size], at, 0.42, (j - 1) * 0.6, 0.45)
    s.add(np.sin(2.0 * np.pi * (1762 / 24.0) * t) * (0.6 + 0.4 * np.sin(2.0 * np.pi * t / 6.0)), 0.0, 0.07, 0.0, 0.0)
    for at, loud in ((2.0, 0.5), (2.62, 0.3), (10.0, 0.6), (17.6, 0.42), (18.2, 0.7)):
        s.add(lp(taiko(int(at)), 420.0), at, loud * 0.55, -0.25, 0.8)
    return s.play()


def bed_fear():
    """La paura: due note attaccate che si sfregano, in alto un filo che stride, e qualcuno che respira."""
    s = Scene(22.0, True)
    for k, (m, gain, pan) in enumerate(((38, 0.36, -0.3), (39, 0.30, 0.3), (50, 0.20, -0.6), (51, 0.18, 0.6))):
        for at in (0.0, 11.0):
            s.add(section(m, 10.0, 300 + k + int(at), rise=2.5, fall=3.5, bright=1.2), at, gain, pan, 0.4)
    for k, (m, at) in enumerate(((74, 1.5), (75, 4.0), (80, 7.0), (75, 12.5), (81, 15.0))):
        t = note_time(6.0)
        # Lo stridio scivola piano verso l'alto.
        f = hz(m + 0.7 * t / 6.0) * (1.0 + 0.004 * np.sin(2.0 * np.pi * 6.1 * t))
        x = sum(np.sin(j * 2.0 * np.pi * np.cumsum(f) / RATE) / j ** 1.3 for j in range(1, 6))
        s.add(x * np.sin(t / 6.0 * np.pi) ** 2, at, 0.045, 0.7 if k % 2 else -0.7, 0.75)
    for k in range(5):
        t = note_time(3.6)
        air = lp(hp(noise(t.size, 330 + k), 260.0), 900.0) * np.where(t < 1.5, np.sin(np.clip(t / 1.5, 0, 1) * np.pi) ** 2, 0.8 * np.sin(np.clip((t - 1.7) / 1.9, 0, 1) * np.pi) ** 2)
        s.add(air, k * 4.4 + 0.6, 0.5, (-0.8, 0.5, -0.2, 0.9, -0.6)[k], 0.55)
    return s.play()


def bed_lights():
    """Dove vai quando va tutto male: le luci salgono. Arpa lenta e un flauto lontano, caldo."""
    s = Scene(32.0, True)
    chords = (((41, 53, 57, 60), (65, 69, 72, 77)), ((38, 50, 57, 60), (62, 69, 72, 77)), ((34, 50, 53, 58), (65, 70, 74, 77)), ((36, 48, 55, 60), (64, 67, 72, 76)))
    rng = np.random.default_rng(41)
    for k, (low, high) in enumerate(chords):
        at = k * 8.0
        chord(s, low[1:], at, 7.4, 0.21, 400 + 10 * k, rise=2.4, fall=2.8)
        s.add(bass(low[0], 7.0), at + 0.2, 0.14, 0.0, 0.3)
        for j, step in enumerate((0, 1, 2, 3, 2, 1, 3, 2)):
            s.add(harp(high[step], 420 + j), at + j * 0.93 + rng.uniform(0.0, 0.06), rng.uniform(0.13, 0.2), rng.uniform(-0.5, 0.5), 0.6)
        s.add(glass(high[2] + 12, 5.0, k), at + 1.8, 0.035, 0.5 if k % 2 else -0.5, 0.8)
    for at, m, long_ in ((4.6, 72, 2.6), (7.6, 74, 1.1), (9.0, 77, 3.6), (20.6, 74, 2.4), (23.4, 72, 1.0), (24.8, 67, 3.6)):
        s.add(flute(m, long_, int(at)), at, 0.12, 0.25, 0.75)
    return s.play()


def bed_deep():
    """Sott'acqua: quasi niente. Un fondo che respira, bicchieri, e il motivo che torna all'indietro."""
    s = Scene(26.0, True)
    t = note_time(26.0)
    s.add(np.sin(2.0 * np.pi * (1908 / 26.0) * t) * (0.65 + 0.35 * np.sin(2.0 * np.pi * t / 13.0)) + 0.5 * np.sin(2.0 * np.pi * (2860 / 26.0) * t) * (0.5 + 0.5 * np.sin(2.0 * np.pi * t / 26.0 + 1.0)), 0.0, 0.11, 0.0, 0.1)
    for k, (m, at, long_) in enumerate(((57, 0.0, 9.0), (64, 3.5, 8.0), (62, 8.0, 9.0), (65, 11.5, 8.0), (57, 15.5, 9.0), (69, 18.5, 7.0), (60, 21.5, 7.0))):
        s.add(glass(m, long_, k + 1, 0.006), at, 0.13, 0.6 if k % 2 else -0.6, 0.7)
    for k, (m, at) in enumerate(((64, 2.0), (65, 3.3), (69, 5.4), (62, 6.9), (64, 14.6), (65, 15.9), (69, 18.0), (62, 19.6))):
        back = lp(harp(m, 500 + k), 1500.0)[: int(1.7 * RATE)][::-1]
        s.add(back * np.clip((1.7 - note_time(back.size / RATE)[: back.size]) / 0.05, 0.0, 1.0), at, 0.3, -0.35 if k % 2 else 0.35, 0.8)
    return lp_pair(s.play(decay=1.9), 2100.0)


def bed_dawn():
    """I tre mostri: qualcosa che aspetta di aprirsi. Senza dire ancora se e' maggiore o minore."""
    s = Scene(24.0, True)
    for k, (notes, low) in enumerate((((50, 57, 62, 64), 38), ((50, 55, 62, 69), 43), ((50, 57, 64, 69), 45))):
        chord(s, notes, k * 8.0, 7.4, 0.26, 600 + 10 * k, rise=2.6, fall=3.0)
        s.add(bass(low, 7.0), k * 8.0 + 0.2, 0.15, 0.0, 0.3)
    for k, m in enumerate((74, 69, 76, 74, 81, 76, 74, 69, 76, 69, 74, 81)):
        s.add(harp(m, 640 + k), k * 2.0 + 0.9, 0.12, 0.5 if k % 2 else -0.5, 0.75)
    return s.play()


def lp_pair(stereo, cutoff):
    # Il giro resta senza stacco: si filtra due volte di fila e si tiene la seconda.
    twice = np.concatenate([stereo, stereo])
    return np.stack([lp(twice[:, ear], cutoff)[stereo.shape[0]:] for ear in range(2)], axis=1)


def wind_low():
    """Il vento sul lago: largo e basso, a folate lente."""
    return air_loop(20.0, ((90.0, 420.0, 1.0),), 7)


def wind_high():
    """Il vento forte: sibila fra i rami."""
    return air_loop(17.0, ((420.0, 1500.0, 0.8), (1500.0, 4200.0, 0.22)), 17)


def air_loop(length, bands, seed):
    """Vento che si ripete: il rumore si fa a pezzi di frequenze, quindi e' gia' in giro."""
    n = int(length * RATE)
    t = np.arange(n) / RATE
    freq = np.fft.rfftfreq(n, 1.0 / RATE)
    out = np.zeros((n, 2))
    for ear in range(2):
        for b, (low, high, gain) in enumerate(bands):
            rng = np.random.default_rng(seed + ear * 5 + b)
            shape = np.exp(-(np.log(np.maximum(freq, 1.0) / np.sqrt(low * high)) / np.log(high / low) * 1.8) ** 2) / np.sqrt(np.maximum(freq, 20.0))
            x = np.fft.irfft(shape * np.exp(2j * np.pi * rng.uniform(0, 1, freq.size)), n)
            gust = 1.0
            for turns, deep in ((1, 0.22), (2, 0.2), (3, 0.16), (5, 0.12)):
                gust = gust + deep * np.sin(2.0 * np.pi * turns * t / length + rng.uniform(0, 6.28) * 0.3 + ear * 0.5 + b)
            out[:, ear] += x / np.max(np.abs(x)) * gust * gain
    return out


# ---------------------------------------------------------------------------
# Le frasi


def violin():
    """La sciarpa vola da lui e lo avvolge: il violino la segue, sale coi due giri e arriva in cima quando
    lui la stringe (5,35 s)."""
    s = Scene(13.0)
    notes = ((0.25, 69, 0.42), (1.7, 77, 0.6), (2.7, 74, 0.55), (3.55, 70, 0.55), (4.15, 72, 0.65), (4.65, 74, 0.72), (5.02, 76, 0.82), (5.35, 81, 1.0), (7.1, 79, 0.75), (7.6, 77, 0.7), (8.5, 74, 0.5))
    s.add(solo(notes, 11.2, 801), 0.0, 0.62, -0.12, 0.42)
    chord(s, (46, 53, 58, 65), 0.2, 2.6, 0.055, 820, rise=1.2, fall=1.4)
    chord(s, (43, 50, 58, 62), 2.6, 2.4, 0.05, 830, rise=1.0, fall=1.2)
    chord(s, (38, 45, 53, 57, 62, 69), 5.15, 3.4, 0.055, 840, rise=0.45, fall=3.4, bright=1.3)
    s.add(bass(34, 2.2), 0.3, 0.04, 0.0, 0.3)
    s.add(bass(31, 2.4), 2.7, 0.045, 0.0, 0.3)
    s.add(bass(38, 3.6), 5.3, 0.055, 0.0, 0.3)
    for k, m in enumerate((62, 65, 69, 74, 77, 81)):
        s.add(harp(m, 850 + k), 5.3 + k * 0.09, 0.09, -0.5 + k * 0.2, 0.55)
    return s.play()


def violin_alone():
    """La sciarpa nera: lo stesso violino, basso e da solo. Quando la stringe trova una nota ferma."""
    s = Scene(13.0)
    notes = ((0.9, 57, 0.3), (2.5, 65, 0.45), (3.7, 64, 0.42), (4.7, 60, 0.38), (5.35, 62, 0.55), (8.2, 62, 0.4))
    s.add(solo(notes, 11.0, 811, breath=0.05, soft=0.7), 0.0, 0.62, -0.12, 0.6)
    s.add(bass(38, 4.0), 5.35, 0.06, 0.0, 0.4)
    return s.play(decay=1.8)


def ending():
    """Scelto: tutto si apre in Re maggiore, lo stesso accordo della musica che arriva dopo."""
    s = Scene(8.5)
    chord(s, (38, 45, 50, 57, 62, 66, 69), 0.0, 2.7, 0.24, 900, rise=0.7, fall=4.2, bright=1.4)
    chord(s, (74, 78), 0.5, 2.0, 0.09, 920, rise=1.0, fall=4.0, bright=1.4)
    s.add(bass(38, 3.4), 0.0, 0.24, 0.0, 0.3)
    for k, m in enumerate((62, 66, 69, 74, 78, 81, 86)):
        s.add(harp(m, 930 + k), 0.08 + k * 0.13, 0.24 - k * 0.012, -0.6 + k * 0.2, 0.5)
    s.add(solo(((0.3, 74, 0.5), (1.1, 76, 0.65), (1.7, 78, 0.8)), 6.0, 941), 0.0, 0.55, 0.2, 0.55)
    return s.play()


# ---------------------------------------------------------------------------
# I suoni


def shot(length, *parts, decay=1.35):
    s = Scene(length)
    for part in parts:
        s.add(*part[:2], **part[2])
    return s.play(decay)


def harp_note():
    """L'arpa: un Re, che il gioco intona."""
    return shot(4.2, (harp(62, 701), 0.0, {"far": 0.45}))


def harp_high():
    """L'arpa: il Re un'ottava sopra, per le note alte."""
    return shot(3.8, (harp(74, 702), 0.0, {"far": 0.5}))


def drop():
    """Una goccia nel lago, lontana."""
    t = note_time(0.5)
    f = 620.0 * (1.0 + 0.55 * (1.0 - np.exp(-t * 38.0)))
    return shot(2.6, (sine(f) * envelope(t, 0.002, 0.045), 0.0, {"far": 0.7}))


def step():
    """Una zampa che batte sull'acqua ferma."""
    t = note_time(0.55)
    slap = lp(hp(noise(t.size, 711), 350.0), 2600.0) * envelope(t, 0.002, 0.05)
    plop = sine(glide(t, 210.0, 330.0)) * envelope(t, 0.004, 0.05)
    spray = hp(noise(t.size, 712), 2600.0) * swell(t, 0.18) * envelope(t, 0.02, 0.09)
    return shot(1.7, (slap * 0.7 + plop * 0.6 + spray * 0.14, 0.0, {"far": 0.35}))


def reply():
    """Ha risposto: un cerchio largo parte dai suoi piedi."""
    t = note_time(2.4)
    low = sine(glide(t, 96.0, 58.0)) * envelope(t, 0.012, 0.42)
    ring = sum(glass(m, 2.4, m) * g for m, g in ((62, 0.10), (69, 0.07)))
    water = lp(noise(t.size, 721), 700.0) * swell(t, 0.22, 1.5) * 0.35
    return shot(4.2, (low + ring + water, 0.0, {"far": 0.4}))


def moon_out():
    """La luna si spegne: un tonfo che scende e basta."""
    t = note_time(2.6)
    x = sine(glide(t, 92.0, 31.0)) * envelope(t, 0.03, 0.75) + lp(noise(t.size, 731), 240.0) * envelope(t, 0.02, 0.3) * 0.9
    return shot(5.0, (np.tanh(x * 1.4), 0.0, {"far": 0.45}), decay=1.9)


def deep_note():
    """Dal buio: un Re bassissimo che sale e se ne va."""
    low = section(38, 2.6, 741, rise=1.8, fall=3.0, bright=0.5)
    high = section(45, 2.4, 742, rise=2.2, fall=2.8, bright=0.5)
    return shot(7.0, (low, 0.0, {"far": 0.5}), (high, 0.0, {"gain": 0.5, "far": 0.5}), decay=1.9)


def turning():
    """Il mondo si capovolge: un'aspirata d'acqua, e le bolle."""
    t = note_time(3.8)
    rush = lp(hp(noise(t.size, 751), 120.0), 620.0) * swell(t, 0.55, 2.2)
    sink = sine(glide(t, 58.0, 130.0)) * swell(t, 0.6, 2.4) * 0.5
    parts = [(rush * 1.2 + sink, 0.0, {"far": 0.35})]
    rng = np.random.default_rng(752)
    for k in range(16):
        b = note_time(0.09)
        f = rng.uniform(320.0, 900.0)
        parts.append((sine(f * (1.0 + 4.0 * b)) * envelope(b, 0.004, 0.02), 1.2 + rng.uniform(0.0, 1.0) ** 0.8 * 1.9, {"gain": rng.uniform(0.08, 0.2), "pan": rng.uniform(-0.8, 0.8), "far": 0.5}))
    return shot(5.6, *parts)


def cloth():
    """La sciarpa si stacca dal ramo: uno schiocco di stoffa e sbatte via."""
    t = note_time(1.5)
    flap = np.abs(np.sin(2.0 * np.pi * np.cumsum(glide(t, 15.0, 7.0)) / RATE)) ** 2.5
    x = lp(hp(noise(t.size, 761), 260.0), 2300.0) * flap * envelope(t, 0.01, 0.5)
    snap = hp(lp(noise(t.size, 762), 4200.0), 700.0) * envelope(t, 0.001, 0.02)
    return shot(2.4, (x + snap * 0.7, 0.0, {"far": 0.3}))


def swish():
    """La sciarpa gli passa davanti: un soffio di stoffa."""
    t = note_time(0.95)
    x = lp(hp(noise(t.size, 771), 420.0), 2600.0) * swell(t, 0.5, 2.4)
    return shot(1.8, (x, 0.0, {"far": 0.25}))


def tug():
    """La stringe: la stoffa si tende e si ferma."""
    t = note_time(0.45)
    pull = lp(hp(noise(t.size, 781), 500.0), 3000.0) * np.clip(t / 0.13, 0.0, 1.0) ** 2 * np.clip((0.17 - t) / 0.02, 0.0, 1.0)
    thud = place_at(sine(glide(t, 170.0, 90.0)) * envelope(t, 0.002, 0.05) + lp(noise(t.size, 782), 900.0) * envelope(t, 0.001, 0.025), 0.15)
    return shot(1.2, (pull * 0.8 + thud[: t.size], 0.0, {"far": 0.2}))


def place_at(x, at):
    return np.concatenate([np.zeros(int(at * RATE)), x])


def lost():
    """Nel riflesso compare qualcuno: le due note della prima domanda, all'indietro e sott'acqua."""
    s = Scene(6.5)
    for at, m in ((0.0, 69), (1.3, 62)):
        back = lp(harp(m, 790 + m), 1800.0)[: int(2.0 * RATE)][::-1]
        back[-int(0.03 * RATE):] *= np.linspace(1.0, 0.0, int(0.03 * RATE))
        s.add(back, at, 0.9, 0.35, 0.7)
    for k, m in enumerate((50, 51, 57)):
        s.add(glass(m, 4.8, k + 3, 0.008), 0.4, 0.26, 0.5 - k * 0.3, 0.6)
    return s.play(decay=1.9)


# nome: (ricetta, cartella, si ripete)
SOUNDS = {
    "bed_scarves": (bed_scarves, MUSIC_DIR, True),
    "bed_storm": (bed_storm, MUSIC_DIR, True),
    "bed_fear": (bed_fear, MUSIC_DIR, True),
    "bed_lights": (bed_lights, MUSIC_DIR, True),
    "bed_deep": (bed_deep, MUSIC_DIR, True),
    "bed_dawn": (bed_dawn, MUSIC_DIR, True),
    "violin": (violin, MUSIC_DIR, False),
    "violin_alone": (violin_alone, MUSIC_DIR, False),
    "ending": (ending, MUSIC_DIR, False),
    "wind_low": (wind_low, SFX_DIR, True),
    "wind_high": (wind_high, SFX_DIR, True),
    "harp": (harp_note, SFX_DIR, False),
    "harp_high": (harp_high, SFX_DIR, False),
    "drop": (drop, SFX_DIR, False),
    "step": (step, SFX_DIR, False),
    "reply": (reply, SFX_DIR, False),
    "moon_out": (moon_out, SFX_DIR, False),
    "deep_note": (deep_note, SFX_DIR, False),
    "turning": (turning, SFX_DIR, False),
    "cloth": (cloth, SFX_DIR, False),
    "swish": (swish, SFX_DIR, False),
    "tug": (tug, SFX_DIR, False),
    "lost": (lost, SFX_DIR, False),
}


def level(x, loops):
    """I giri tutti forti uguale (senza mai superare il massimo), gli altri fino al massimo e con la coda
    che finisce a zero."""
    top = np.max(np.abs(x))
    if loops:
        # Contano le frequenze che si sentono anche da casse piccole.
        heard = np.stack([hp(np.concatenate([x[:, ear]] * 2), 150.0)[x.shape[0]:] for ear in range(2)], axis=1)
        return x * min(BED_RMS / np.sqrt(np.mean(heard ** 2)), PEAK / top)
    t = np.arange(x.shape[0]) / RATE
    x = x * (np.clip(t / 0.002, 0.0, 1.0) * fade_out(t, min(1.2, t[-1] * 0.4)))[:, None]
    return x * (PEAK / np.max(np.abs(x)))


def main(argv):
    parser = argparse.ArgumentParser(description="Forno del lago")
    parser.add_argument("names", nargs="*")
    parser.add_argument("--preview", metavar="DIR")
    parser.add_argument("--list", action="store_true")
    args = parser.parse_args(argv)
    if args.list:
        for name, (make, _folder, _loops) in SOUNDS.items():
            print(f"{name}: {make.__doc__.strip().splitlines()[0]}")
        return 0
    unknown = [n for n in args.names if n not in SOUNDS]
    if unknown:
        print("Sconosciuti:", ", ".join(unknown))
        return 1
    if args.preview:
        os.makedirs(args.preview, exist_ok=True)
    for name in args.names or list(SOUNDS):
        make, folder, loops = SOUNDS[name]
        x = level(make(), loops)
        path = os.path.join(folder, "lake_" + name)
        # I lunghi in Ogg, che pesa dieci volte meno.
        if loops or folder == MUSIC_DIR:
            write_ogg(path + ".ogg", x)
            write_import(path + ".ogg", 0, 0, loops)
        else:
            write_wav(path + ".wav", x)
        if args.preview:
            write_preview(os.path.join(args.preview, name + ".png"), name, x.mean(axis=1))
        rms = 20.0 * np.log10(np.sqrt(np.mean(x ** 2)))
        print(f"{name}: {x.shape[0] / RATE:.2f} s, {rms:.1f} dB, picco {20.0 * np.log10(np.max(np.abs(x))):.1f}{', si ripete' if loops else ''}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
