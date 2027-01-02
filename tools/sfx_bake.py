"""Forno dei suoni: crea gli effetti sonori del gioco a partire da numeri.

Come il forno degli effetti visivi (tools/vfx_bake.py), qui non si usano file
registrati: ogni suono e' una piccola ricetta scritta sotto (onde, rumore,
filtri, inviluppi, eco). Lo script la "cuoce" e salva un file WAV in
audio/sfx/. Nel gioco i WAV li suona il sistema Suoni
(scripts/systems/sounds.gd), secondo i file di dati in data/sounds/
(volume, quanto varia il tono, quante copie insieme): quelli il forno non li
tocca, cosi' si possono ritoccare senza rifare il suono.

Sono segnaposto (DESIGN.md: "audio oltre ai segnaposto" e' fuori dal
prototipo): per cambiare un suono si cambia la sua ricetta e si rilancia.

Uso:
    python3 tools/sfx_bake.py                    tutti i suoni
    python3 tools/sfx_bake.py focus_open         solo quelli nominati
    python3 tools/sfx_bake.py --preview DIR      in piu', in DIR un'immagine
                                                 per suono (forma d'onda e
                                                 spettrogramma), per guardarli
    python3 tools/sfx_bake.py --list             l'elenco dei suoni

Serve Python 3 con numpy (e Pillow per --preview).
"""

import argparse
import math
import os
import sys
import wave

import numpy as np

RATE = 44100
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_DIR = os.path.join(ROOT, "audio", "sfx")
# Il suono piu' forte arriva a -1 dB: c'e' margine per sommarne diversi.
PEAK = 10 ** (-1.0 / 20.0)


# ---------------------------------------------------------------------------
# Strumenti di base


def seconds(length):
    """Il tempo di ogni campione, per un suono lungo `length` secondi."""
    return np.arange(int(length * RATE)) / RATE


def curve(t, start, end, shape=1.0):
    """Da `start` a `end` lungo tutto t; shape > 1 cambia piano all'inizio."""
    x = t / max(t[-1], 1e-9)
    return start + (end - start) * x ** shape


def glide(t, start, end):
    """Come curve(), ma in modo esponenziale: per le frequenze (un'ottava
    in giu' suona uguale ovunque)."""
    x = t / max(t[-1], 1e-9)
    return start * (end / start) ** x


def phase(freq):
    """La fase di un'onda la cui frequenza cambia nel tempo."""
    return 2.0 * np.pi * np.cumsum(np.asarray(freq, dtype=np.float64)) / RATE


def sine(freq, t=None):
    if np.isscalar(freq):
        return np.sin(2.0 * np.pi * freq * t)
    return np.sin(phase(freq))


def triangle(freq, t=None):
    p = 2.0 * np.pi * freq * t if np.isscalar(freq) else phase(freq)
    return 2.0 / np.pi * np.arcsin(np.sin(p))


def saw(freq, t=None, harmonics=24):
    """Onda a dente di sega morbida (somma di armoniche, niente fruscio)."""
    p = 2.0 * np.pi * freq * t if np.isscalar(freq) else phase(freq)
    out = np.zeros_like(p)
    for k in range(1, harmonics + 1):
        out += np.sin(k * p) / k
    return out * (2.0 / np.pi)


def square(freq, t=None, harmonics=15):
    p = 2.0 * np.pi * freq * t if np.isscalar(freq) else phase(freq)
    out = np.zeros_like(p)
    for k in range(1, 2 * harmonics, 2):
        out += np.sin(k * p) / k
    return out * (4.0 / np.pi)


def bell(freq, t, decay, partials=((1.0, 1.0), (2.76, 0.5), (5.4, 0.25), (8.93, 0.12))):
    """Campanella: parziali non armoniche, le piu' alte si spengono prima."""
    out = np.zeros_like(t)
    for ratio, gain in partials:
        out += gain * np.sin(2.0 * np.pi * freq * ratio * t) * np.exp(-t * ratio / decay)
    return out


def noise(n, seed):
    return np.random.default_rng(seed).uniform(-1.0, 1.0, n)


def lowpass(x, cutoff):
    """Filtro passa-basso a un polo (cutoff in Hz, anche variabile nel tempo),
    passato due volte per tagliare di piu'."""
    cutoff = np.broadcast_to(np.asarray(cutoff, dtype=np.float64), x.shape)
    a = 1.0 - np.exp(-2.0 * np.pi * cutoff / RATE)
    for _ in range(2):
        y = np.empty_like(x)
        state = 0.0
        for i in range(x.size):
            state += a[i] * (x[i] - state)
            y[i] = state
        x = y
    return x


def highpass(x, cutoff):
    return x - lowpass(x, cutoff)


def bandpass(x, low, high):
    return highpass(lowpass(x, high), low)


def envelope(t, attack, decay, hold=0.0, curve_power=1.0):
    """Sale in `attack` secondi, resta `hold`, poi si spegne in modo
    esponenziale (a 1/e dopo `decay` secondi)."""
    env = np.ones_like(t)
    if attack > 0:
        env = np.minimum(t / attack, 1.0) ** curve_power
    after = np.maximum(t - attack - hold, 0.0)
    return env * np.exp(-after / decay)


def swell(t, peak_at, power=2.0):
    """Sale fino a `peak_at` (frazione della durata) e poi ridiscende."""
    x = t / max(t[-1], 1e-9)
    up = np.clip(x / peak_at, 0.0, 1.0) ** power
    down = np.clip((1.0 - x) / (1.0 - peak_at), 0.0, 1.0) ** power
    return np.where(x < peak_at, up, down)


def delay(x, seconds_, feedback, mix, samples=None):
    """Eco: ripete il suono dopo `seconds_`, ogni volta piu' piano; il
    risultato e' lungo `samples` campioni (di norma quanto x)."""
    d = int(seconds_ * RATE)
    total = x.size if samples is None else samples
    y = np.zeros(max(total, x.size))
    y[: x.size] += x
    out = y.copy()
    for start in range(d, out.size, d):
        end = min(start + d, out.size)
        out[start:end] += feedback * out[start - d : end - d]
    return y * (1.0 - mix) + out * mix


def room(x, size=1.0, mix=0.25, tail=0.6):
    """Un po' di stanza: alcune eco corte sfalsate (riverbero povero)."""
    taps = (0.029, 0.037, 0.041, 0.053)
    total = x.size + int(tail * RATE)
    wet = np.zeros(total)
    for i, tap in enumerate(taps):
        wet += delay(x, tap * size, 0.72 - 0.03 * i, 1.0, total)
    wet = lowpass(wet, 5000.0) / len(taps)
    dry = np.zeros(total)
    dry[: x.size] = x
    return dry * (1.0 - mix) + wet * mix


def fade_out(t, seconds_):
    """1 fino a `seconds_` dalla fine, poi scende dolcemente a 0."""
    return np.clip((t[-1] - t) / seconds_, 0.0, 1.0) ** 2


def place(total, x, at):
    """Mette il suono x dentro un silenzio lungo `total` secondi, a `at` s."""
    out = np.zeros(int(total * RATE))
    i = int(at * RATE)
    end = min(out.size, i + x.size)
    out[i:end] += x[: end - i]
    return out


def mix(*parts):
    n = max(p.size for p in parts)
    out = np.zeros(n)
    for p in parts:
        out[: p.size] += p
    return out


def finish(x, fade=0.01, floor_db=-54.0):
    """Taglia la coda quasi muta (sotto floor_db dal picco), toglie il
    gradino all'inizio e alla fine e porta il picco a PEAK."""
    x = x - np.mean(x)
    loud = np.nonzero(np.abs(x) > np.max(np.abs(x)) * 10 ** (floor_db / 20.0))[0]
    if loud.size:
        x = x[: min(x.size, loud[-1] + int(fade * RATE) + 1)].copy()
    n = int(fade * RATE)
    if n > 0 and x.size > 2 * n:
        ramp = np.linspace(0.0, 1.0, n)
        x[:n] *= ramp
        x[-n:] *= ramp[::-1]
    top = np.max(np.abs(x))
    if top > 0:
        x = x * (PEAK / top)
    return x


# ---------------------------------------------------------------------------
# I suoni del Focus (passo S1)


def focus_open():
    """Apertura del Focus: il tempo che rallenta. Un accordo che scende come
    un nastro che si ferma, un soffio che si chiude e un rintocco grave."""
    length = 1.1
    t = seconds(length)
    slow = glide(t, 1.0, 0.5)  # tutto scende di un'ottava
    chord = np.zeros_like(t)
    for f, g in ((440.0, 1.0), (523.25, 0.7), (659.25, 0.6), (220.0, 0.8)):
        chord += g * triangle(f * slow)
    chord = lowpass(chord, glide(t, 4000.0, 600.0)) * envelope(t, 0.01, 0.6)
    whoosh = lowpass(noise(t.size, 1), glide(t, 7000.0, 300.0)) * swell(t, 0.12) * 0.7
    dong = bell(110.0, t, 0.5, ((1.0, 1.0), (2.0, 0.35), (3.01, 0.15))) * envelope(t, 0.005, 0.6)
    body = (chord * 0.8 + whoosh + dong * 0.4) * fade_out(t, 0.4)
    return finish(room(body, size=1.4, mix=0.35, tail=0.5))


def focus_close():
    """Chiusura del Focus: il tempo che riparte. Il contrario dell'apertura,
    piu' corto: soffio che si apre e accordo che risale."""
    length = 0.55
    t = seconds(length)
    fast = glide(t, 0.5, 1.0)
    chord = np.zeros_like(t)
    for f, g in ((440.0, 1.0), (554.37, 0.6), (659.25, 0.6)):
        chord += g * triangle(f * fast)
    chord = lowpass(chord, glide(t, 600.0, 5000.0)) * swell(t, 0.75, 1.5)
    whoosh = lowpass(noise(t.size, 2), glide(t, 300.0, 8000.0)) * swell(t, 0.8, 2.5)
    return finish(room(chord * 0.45 + whoosh, size=1.0, mix=0.25, tail=0.3))


def technique_queued():
    """Tecnica messa in coda: un cristallo. Nel gioco si alza di tono a ogni
    tecnica in piu' nella coda (data/config/sounds.tres)."""
    t = seconds(0.6)
    chime = bell(1046.5, t, 0.18) * envelope(t, 0.002, 0.25)
    click = highpass(noise(t.size, 3), 3000.0) * envelope(t, 0.0005, 0.008)
    return finish(room(chime + click * 0.4, size=0.7, mix=0.3, tail=0.3))


def technique_unqueued():
    """Tecnica tolta dalla coda: due note che scendono, morbide."""
    t = seconds(0.09)
    a = lowpass(square(659.25, t), 2500.0) * envelope(t, 0.003, 0.05)
    b = lowpass(square(440.0, t), 2000.0) * envelope(t, 0.003, 0.06)
    return finish(mix(place(0.25, a, 0.0), place(0.25, b, 0.08)) * 0.8)


def cut_in():
    """Un cut-in (la fascia col ritratto del mostro): un fendente d'aria con
    una lama che vibra."""
    t = seconds(0.4)
    air = bandpass(noise(t.size, 4), glide(t, 1500.0, 600.0), glide(t, 9000.0, 3000.0))
    air *= envelope(t, 0.015, 0.08)
    shing = bell(2637.0, t, 0.25, ((1.0, 1.0), (1.51, 0.5), (2.41, 0.3))) * envelope(t, 0.01, 0.09)
    return finish(room(air + shing * 0.35, size=0.8, mix=0.2, tail=0.2))


def all_out_ready():
    """All-Out pronto (barra piena): un arpeggio che sale e brilla."""
    total = 1.0
    notes = (523.25, 659.25, 783.99, 1046.5, 1318.5)
    out = np.zeros(int(total * RATE))
    for i, f in enumerate(notes):
        t = seconds(total - i * 0.06)
        note = bell(f, t, 0.3) * envelope(t, 0.003, 0.3) * fade_out(t, 0.3)
        out += place(total, note * (0.8 + 0.05 * i), i * 0.06)
    t = seconds(total)
    shimmer = highpass(noise(t.size, 5), 6000.0) * swell(t, 0.35) * 0.15
    return finish(room(out + shimmer, size=1.0, mix=0.3, tail=0.4))


def all_out_gather():
    """La carica dell'All-Out (i mostri si radunano): un ronzio che sale."""
    t = seconds(0.45)
    hum = lowpass(saw(glide(t, 70.0, 220.0)), glide(t, 400.0, 3000.0))
    air = lowpass(noise(t.size, 6), glide(t, 500.0, 6000.0))
    env = curve(t, 0.15, 1.0, 2.0)
    return finish((hum * 0.7 + air * 0.5) * env, fade=0.005)


def all_out_hit():
    """Il colpo dell'All-Out su tutto lo schermo: un tonfo grave, uno
    schianto che si spegne e la stanza che risuona."""
    t = seconds(1.3)
    kick = sine(glide(t, 140.0, 35.0)) * envelope(t, 0.002, 0.35)
    crash = lowpass(noise(t.size, 7), glide(t, 9000.0, 800.0)) * envelope(t, 0.002, 0.3)
    crunch = bandpass(noise(t.size, 8), 200.0, 1200.0) * envelope(t, 0.001, 0.06)
    return finish(room(kick * 1.2 + crash * 0.6 + crunch * 0.6, size=1.6, mix=0.3, tail=0.8))


# La lista del Focus, l'annuncio e la raffica (dopo il nuovo Focus).


def menu_move():
    """Il cursore della lista del Focus si sposta: un tic di legno, leggero."""
    t = seconds(0.06)
    tick = bell(1760.0, t, 0.02, ((1.0, 1.0), (2.3, 0.3))) * envelope(t, 0.0005, 0.015)
    return finish(tick + bandpass(noise(t.size, 201), 2000.0, 6000.0) * envelope(t, 0.0003, 0.003) * 0.3)


def menu_switch():
    """Si passa a un altro mostro nella lista: un fruscio corto con una nota."""
    t = seconds(0.18)
    swish = bandpass(noise(t.size, 202), glide(t, 800.0, 2500.0), glide(t, 4000.0, 9000.0)) * swell(t, 0.35, 1.5)
    tone = triangle(glide(t, 587.33, 698.46)) * envelope(t, 0.003, 0.06) * fade_out(t, 0.04)
    return finish(swish * 0.6 + tone * 0.5)


def menu_select():
    """Tecnica scelta nella lista, si passa a mirare: due note decise che salgono."""
    return finish(room(melody(0.4, [(0.0, 880.0, 0.12, 0.05, "lead", 0.6), (0.05, 1318.5, 0.3, 0.1, "bell", 0.9)]),
                       size=0.6, mix=0.2, tail=0.2))


def menu_back():
    """Scelta annullata, si torna indietro nella lista: un tic che scende."""
    t = seconds(0.1)
    tick = sine(glide(t, 1100.0, 550.0)) * envelope(t, 0.001, 0.035) * fade_out(t, 0.02)
    return finish(tick + highpass(noise(t.size, 203), 2500.0) * envelope(t, 0.0005, 0.004) * 0.3)


def announce():
    """L'annuncio della raffica alla chiusura del Focus: un colpo di taiko,
    uno squillo di ottoni finti e l'aria che si apre."""
    t = seconds(1.0)
    taiko = sine(glide(t, 120.0, 55.0)) * envelope(t, 0.002, 0.25)
    skin = bandpass(noise(t.size, 204), 150.0, 900.0) * envelope(t, 0.001, 0.04)
    brass = melody(1.0, [(0.06, 392.0, 0.7, 0.35, "lead", 0.45), (0.06, 587.33, 0.7, 0.35, "lead", 0.35),
                         (0.06, 783.99, 0.7, 0.3, "lead", 0.3)])
    air = lowpass(noise(t.size, 205), glide(t, 1500.0, 7000.0)) * swell(t, 0.4, 1.5) * 0.25
    return finish(room((taiko * 1.1 + skin * 0.5 + brass + air) * fade_out(t, 0.3), size=1.3, mix=0.3, tail=0.5))


def burst_finale():
    """L'ultimo colpo della raffica: un boato grave con uno scroscio che si
    allarga (si somma al suono della tecnica)."""
    t = seconds(1.2)
    boom = sine(glide(t, 90.0, 30.0)) * envelope(t, 0.003, 0.4)
    roar = lowpass(noise(t.size, 206), glide(t, 5000.0, 400.0)) * envelope(t, 0.01, 0.35)
    ring = bell(220.0, t, 0.6, ((1.0, 1.0), (2.0, 0.4), (3.0, 0.2))) * envelope(t, 0.005, 0.5)
    return finish(room((boom * 1.2 + roar * 0.6 + ring * 0.25) * fade_out(t, 0.3), size=1.6, mix=0.35, tail=0.7))


def knockdown():
    """Nemici a terra dopo un colpo della raffica: tonfi che rotolano."""
    t = seconds(0.5)
    out = rocks(t, 5, 207) * 0.8
    thud = sine(glide(t, 160.0, 60.0)) * envelope(t, 0.002, 0.08)
    return finish(out + thud * 0.7)


# ---------------------------------------------------------------------------
# Colpi e tecniche (passo S2): per ogni elemento un attacco base (corto,
# suona spesso: leggero) e una tecnica (piu' piena). Piu' i colpi a segno e
# le reazioni, uguali per tutti gli elementi.


def crackle(t, density, seed, decay=0.004):
    """Scoppiettio: tanti piccoli clic a caso (fuoco, scintille)."""
    rng = np.random.default_rng(seed)
    out = np.zeros_like(t)
    count = int(density * t[-1])
    click_t = seconds(0.02)
    click = highpass(noise(click_t.size, seed + 100), 1500.0) * np.exp(-click_t / decay)
    for start in rng.uniform(0.0, t[-1], count):
        i = int(start * RATE)
        end = min(out.size, i + click.size)
        out[i:end] += click[: end - i] * rng.uniform(0.3, 1.0)
    return out


def bubbles(t, count, seed, low=400.0, high=1400.0):
    """Bollicine: piccoli 'blop' che salgono di tono."""
    rng = np.random.default_rng(seed)
    out = np.zeros_like(t)
    for start in rng.uniform(0.0, t[-1] * 0.8, count):
        f = rng.uniform(low, high)
        bt = seconds(rng.uniform(0.03, 0.07))
        blop = sine(glide(bt, f, f * 1.8)) * envelope(bt, 0.002, 0.015)
        out += place(t[-1] + 1.0 / RATE, blop * rng.uniform(0.4, 1.0), start)[: t.size]
    return out


def rocks(t, count, seed, start_at=0.0):
    """Sassi che cadono: tonfi brevi e secchi a caso."""
    rng = np.random.default_rng(seed)
    out = np.zeros_like(t)
    for start in rng.uniform(start_at, t[-1] * 0.7, count):
        rt = seconds(0.08)
        f = rng.uniform(150.0, 500.0)
        knock = (sine(f, rt) * 0.6 + bandpass(noise(rt.size, int(start * 1000) + seed), f, f * 6)) * envelope(rt, 0.001, 0.015)
        out += place(t[-1] + 1.0 / RATE, knock * rng.uniform(0.3, 1.0), start)[: t.size]
    return out


def attack_fire():
    """Attacco base di Fuoco: una vampata corta che scoppietta."""
    t = seconds(0.3)
    body = bandpass(noise(t.size, 11), 300.0, glide(t, 5000.0, 1200.0)) * envelope(t, 0.01, 0.07)
    return finish(body + crackle(t, 60, 12) * 0.3)


def technique_fire():
    """Tecnica di Fuoco: un ruggito di fiamme che si gonfia e scoppietta."""
    t = seconds(1.0)
    roar = lowpass(noise(t.size, 13), glide(t, 600.0, 3000.0) * swell(t, 0.3, 0.5) + 200.0)
    roar *= swell(t, 0.25, 1.2)
    rumble = lowpass(saw(glide(t, 55.0, 45.0)), 300.0) * swell(t, 0.2, 1.5) * 0.5
    body = (roar + rumble + crackle(t, 90, 14) * 0.25) * fade_out(t, 0.3)
    return finish(room(body, size=1.2, mix=0.2, tail=0.3))


def attack_water():
    """Attacco base d'Acqua: una goccia che schizza."""
    t = seconds(0.18)
    drop = sine(glide(t, 500.0, 1400.0)) * envelope(t, 0.002, 0.03)
    splash = bandpass(noise(t.size, 21), 1500.0, 7000.0) * envelope(t, 0.003, 0.025)
    return finish(drop + splash * 0.5)


def technique_water():
    """Tecnica d'Acqua: un'onda che si alza e si rompe, con bolle."""
    t = seconds(1.0)
    wave_ = lowpass(noise(t.size, 22), glide(t, 400.0, 4000.0)) * swell(t, 0.35, 1.5)
    crash = bandpass(noise(t.size, 23), 800.0, 8000.0) * place(1.0, envelope(seconds(0.65), 0.01, 0.15), 0.35)[: t.size]
    return finish(room(wave_ + crash * 0.7 + bubbles(t, 14, 24) * 0.5, size=1.0, mix=0.25, tail=0.3))


def attack_earth():
    """Attacco base di Terra: un sasso che picchia."""
    t = seconds(0.22)
    thud = sine(glide(t, 160.0, 60.0)) * envelope(t, 0.001, 0.05)
    crunch = bandpass(noise(t.size, 31), 300.0, 2500.0) * envelope(t, 0.001, 0.02)
    return finish(thud + crunch * 0.7)


def technique_earth():
    """Tecnica di Terra: il terreno che trema e si spacca, sassi che ricadono."""
    t = seconds(1.1)
    rumble = lowpass(noise(t.size, 32), 180.0) * swell(t, 0.15, 1.0) * 2.0
    crack = bandpass(noise(t.size, 33), 400.0, 4000.0) * envelope(t, 0.002, 0.06)
    boom = sine(glide(t, 90.0, 35.0)) * envelope(t, 0.003, 0.25)
    return finish(room(rumble + crack + boom + rocks(t, 12, 34, 0.1) * 0.6, size=1.3, mix=0.2, tail=0.3))


def attack_nature():
    """Attacco base di Natura: una foglia che taglia l'aria, con uno schiocco di legno."""
    t = seconds(0.2)
    swish = bandpass(noise(t.size, 41), glide(t, 1200.0, 2500.0), glide(t, 4000.0, 7000.0)) * swell(t, 0.4, 1.5)
    wood = sine(820.0, t) * envelope(t, 0.001, 0.012) + sine(1230.0, t) * envelope(t, 0.001, 0.008)
    return finish(swish * 0.8 + wood * 0.6)


def technique_nature():
    """Tecnica di Natura: un fruscio di foglie che cresce e una magia che sboccia."""
    t = seconds(1.0)
    rustle = bandpass(noise(t.size, 42), 1500.0, 6000.0) * (0.6 + 0.4 * np.sin(2 * np.pi * 9 * t) ** 2) * swell(t, 0.5, 1.0)
    bloom = np.zeros_like(t)
    for i, f in enumerate((392.0, 493.88, 587.33, 783.99)):
        bt = seconds(1.0 - 0.12 * i)
        bloom += place(1.0, bell(f, bt, 0.4, ((1.0, 1.0), (2.0, 0.3), (3.0, 0.1))) * envelope(bt, 0.02, 0.35), 0.12 * i)[: t.size]
    return finish(room(rustle * 0.6 + bloom * 0.5, size=1.0, mix=0.3, tail=0.4))


def attack_air():
    """Attacco base d'Aria: una frustata di vento."""
    t = seconds(0.22)
    whip = bandpass(noise(t.size, 51), glide(t, 700.0, 2500.0), glide(t, 2500.0, 9000.0)) * swell(t, 0.35, 2.0)
    return finish(whip)


def technique_air():
    """Tecnica d'Aria: una raffica che passa da una parte all'altra."""
    t = seconds(1.0)
    center = glide(t, 400.0, 2500.0) * (1.0 + 0.3 * np.sin(2 * np.pi * 3 * t))
    gust = bandpass(noise(t.size, 52), center * 0.5, center * 2.5) * swell(t, 0.45, 1.5)
    howl = sine(center * 0.8) * swell(t, 0.5, 2.0) * 0.12
    return finish(room(gust + howl, size=1.2, mix=0.25, tail=0.3))


def attack_lightning():
    """Attacco base di Fulmine: una scintilla elettrica che ronza."""
    t = seconds(0.2)
    rng = np.random.default_rng(61)
    jitter = np.repeat(rng.uniform(0.6, 1.6, t.size // 200 + 1), 200)[: t.size]
    zap = lowpass(square(1800.0 * jitter * glide(t, 1.0, 0.5)), 6000.0) * envelope(t, 0.001, 0.05)
    return finish(zap * 0.6 + crackle(t, 120, 62, 0.002) * 0.5)


def technique_lightning():
    """Tecnica di Fulmine: lo schiocco del fulmine e il tuono che rotola."""
    t = seconds(1.3)
    snap = highpass(noise(t.size, 63), 1500.0) * envelope(t, 0.0005, 0.03)
    sizzle = crackle(t, 200, 64, 0.002) * envelope(t, 0.0, 0.12)
    thunder = lowpass(noise(t.size, 65), glide(t, 900.0, 150.0)) * envelope(t, 0.05, 0.45) * (1.0 + 0.5 * np.sin(2 * np.pi * 5 * t))
    return finish(room(snap + sizzle * 0.7 + thunder * 1.5, size=1.6, mix=0.25, tail=0.5))


def attack_metal():
    """Attacco base di Metallo: un rintocco di lama, corto."""
    t = seconds(0.3)
    clang = bell(1350.0, t, 0.08, ((1.0, 1.0), (1.47, 0.6), (2.09, 0.4), (2.56, 0.3), (3.9, 0.2))) * envelope(t, 0.001, 0.07)
    tick = highpass(noise(t.size, 71), 4000.0) * envelope(t, 0.0005, 0.004)
    return finish(clang + tick * 0.5)


def technique_metal():
    """Tecnica di Metallo: una lama sguainata e un colpo d'acciaio che risuona."""
    t = seconds(1.2)
    draw = bandpass(noise(t.size, 72), 3000.0, 9000.0) * place(1.2, swell(seconds(0.3), 0.8, 1.5), 0.0)[: t.size]
    ring_t = seconds(0.95)
    ring = bell(523.0, ring_t, 0.35, ((1.0, 1.0), (1.47, 0.7), (2.09, 0.5), (2.56, 0.4), (3.9, 0.25), (5.2, 0.15))) * envelope(ring_t, 0.001, 0.4)
    hit = bandpass(noise(ring_t.size, 73), 500.0, 5000.0) * envelope(ring_t, 0.001, 0.015)
    return finish(room(draw * 0.6 + place(1.2, ring + hit, 0.25)[: t.size], size=1.2, mix=0.25, tail=0.4))


def attack_corruption():
    """Attacco base di Corruzione: un sussurro scuro e umido."""
    t = seconds(0.3)
    hiss = bandpass(noise(t.size, 81), 600.0, 2500.0) * swell(t, 0.3, 1.5)
    hiss *= 0.6 + 0.4 * np.sin(2 * np.pi * 37 * t)  # vibrato inquieto
    low = sine(glide(t, 140.0, 90.0)) * envelope(t, 0.01, 0.08) * 0.5
    return finish(hiss + low)


def technique_corruption():
    """Tecnica di Corruzione: un'ombra che si gonfia, voci stonate e un risucchio."""
    t = seconds(1.2)
    drone = np.zeros_like(t)
    for f in (73.0, 77.5, 110.0, 116.0):  # note vicine che battono: stonato
        drone += saw(f, t, harmonics=12)
    drone = lowpass(drone, glide(t, 300.0, 1500.0)) * swell(t, 0.6, 1.5)
    suck = bandpass(noise(t.size, 82), glide(t, 300.0, 2000.0), glide(t, 1200.0, 6000.0)) * curve(t, 0.0, 1.0, 3.0)
    return finish(room((drone * 0.35 + suck * 0.6) * fade_out(t, 0.25), size=1.4, mix=0.35, tail=0.4))


def attack_neutral():
    """Attacco base senza elemento: un colpo d'aria semplice."""
    t = seconds(0.15)
    return finish(bandpass(noise(t.size, 91), 800.0, 5000.0) * envelope(t, 0.005, 0.04))


def hit():
    """Un colpo a segno su un nemico: un tonfo morbido e corto."""
    t = seconds(0.12)
    thump = sine(glide(t, 220.0, 90.0)) * envelope(t, 0.001, 0.03)
    slap = bandpass(noise(t.size, 92), 500.0, 3000.0) * envelope(t, 0.001, 0.01)
    return finish(thump + slap * 0.6)


def hit_weak():
    """Un colpo su un nemico debole all'elemento: piu' secco, con un 'ding'."""
    t = seconds(0.35)
    thump = sine(glide(t, 260.0, 80.0)) * envelope(t, 0.001, 0.04)
    crunch = bandpass(noise(t.size, 93), 800.0, 6000.0) * envelope(t, 0.001, 0.02)
    ding = bell(1760.0, t, 0.12) * envelope(t, 0.002, 0.1)
    return finish(thump + crunch * 0.8 + ding * 0.5)


def reaction():
    """Una reazione fra due elementi: uno scoppio che brilla."""
    t = seconds(0.8)
    pop = lowpass(noise(t.size, 94), glide(t, 6000.0, 400.0)) * envelope(t, 0.002, 0.08)
    boom = sine(glide(t, 180.0, 60.0)) * envelope(t, 0.002, 0.12)
    sparkle = np.zeros_like(t)
    for i, f in enumerate((1318.5, 1567.98, 2093.0)):
        st = seconds(0.8 - 0.05 * i)
        sparkle += place(0.8, bell(f, st, 0.15) * envelope(st, 0.002, 0.15), 0.05 + 0.05 * i)[: t.size]
    return finish(room(pop + boom + sparkle * 0.4, size=1.0, mix=0.25, tail=0.3))


# ---------------------------------------------------------------------------
# Interfaccia (passo S3): scelta della squadra, level-up e carte, evoluzione,
# oggetti raccolti, mostro che sale di livello. Tutti sul canale Interfaccia.


def soft_lead(freq, t):
    """Una voce morbida da fanfara (dente di sega addolcito)."""
    return lowpass(saw(freq, t, harmonics=10), 2500.0)


def note(freq, length, decay, voice="bell"):
    t = seconds(length)
    if voice == "lead":
        return soft_lead(freq, t) * envelope(t, 0.01, decay) * fade_out(t, 0.05)
    return bell(freq, t, decay) * envelope(t, 0.002, decay) * fade_out(t, 0.05)


def melody(total, notes):
    """notes: (quando, frequenza, durata, decadimento, voce, volume)."""
    out = np.zeros(int(total * RATE))
    for at, f, length, decay, voice, gain in notes:
        out += place(total, note(f, length, decay, voice) * gain, at)
    return out


def ui_select():
    """Un mostro (o una classe) scelto nella schermata della squadra: un clic che sale."""
    t = seconds(0.12)
    tick = sine(glide(t, 900.0, 1500.0)) * envelope(t, 0.001, 0.03)
    return finish(tick + highpass(noise(t.size, 101), 3000.0) * envelope(t, 0.0005, 0.004) * 0.4)


def ui_deselect():
    """Un mostro tolto dalla squadra: un clic che scende."""
    t = seconds(0.12)
    tick = sine(glide(t, 1200.0, 700.0)) * envelope(t, 0.001, 0.03)
    return finish(tick + highpass(noise(t.size, 102), 3000.0) * envelope(t, 0.0005, 0.004) * 0.4)


def ui_refuse():
    """Scelta rifiutata (squadra gia' piena): due note basse e opache."""
    t = seconds(0.09)
    a = lowpass(square(196.0, t), 900.0) * envelope(t, 0.003, 0.05) * fade_out(t, 0.03)
    return finish(mix(place(0.25, a, 0.0), place(0.25, a, 0.11)))


def run_start():
    """La squadra e' scelta, si parte: un colpo di gong e un soffio che sale."""
    t = seconds(1.6)
    gong = bell(98.0, t, 0.9, ((1.0, 1.0), (1.48, 0.5), (2.03, 0.4), (2.74, 0.25), (3.76, 0.15))) * envelope(t, 0.003, 0.6)
    rise = lowpass(noise(t.size, 103), glide(t, 300.0, 5000.0)) * place(1.6, swell(seconds(0.6), 0.85, 2.0), 0.0)[: t.size]
    chord = melody(1.6, [(0.45, 392.0, 1.1, 0.5, "lead", 0.35), (0.45, 493.88, 1.1, 0.5, "lead", 0.3), (0.45, 587.33, 1.1, 0.5, "lead", 0.3)])
    return finish(room(gong * 0.8 + rise * 0.5 + chord, size=1.3, mix=0.3, tail=0.5))


def level_up():
    """Level-up del domatore: una fanfara corta (sol-do-mi, poi sol lungo)."""
    notes = [(0.0, 392.0, 0.12, 0.08, "lead", 0.7), (0.1, 523.25, 0.12, 0.08, "lead", 0.7),
             (0.2, 659.25, 0.12, 0.08, "lead", 0.7), (0.3, 783.99, 0.8, 0.35, "lead", 0.9),
             (0.3, 1567.98, 0.8, 0.3, "bell", 0.25), (0.3, 392.0, 0.8, 0.35, "lead", 0.4)]
    t = seconds(1.2)
    shimmer = highpass(noise(t.size, 104), 7000.0) * place(1.2, swell(seconds(0.8), 0.2), 0.3)[: t.size] * 0.12
    return finish(room(melody(1.2, notes) + shimmer, size=1.0, mix=0.3, tail=0.4))


def cards_dealt():
    """Le carte arrivano sul tavolo: tre fruscii di carta, uno dopo l'altro."""
    out = np.zeros(int(0.45 * RATE))
    for i in range(3):
        ft = seconds(0.12)
        flick = bandpass(noise(ft.size, 105 + i), 1500.0, 7000.0) * swell(ft, 0.25, 1.5)
        out += place(0.45, flick * (0.8 + 0.1 * i), 0.09 * i)
    return finish(out)


def card_chosen():
    """Una carta scelta: un tocco morbido e due note che salgono."""
    t = seconds(0.1)
    thump = sine(glide(t, 300.0, 120.0)) * envelope(t, 0.001, 0.03)
    notes = melody(0.8, [(0.02, 659.25, 0.5, 0.2, "bell", 0.8), (0.11, 880.0, 0.6, 0.3, "bell", 0.9)])
    return finish(room(place(0.8, thump * 0.6, 0.0) + notes, size=0.9, mix=0.25, tail=0.3))


def reroll():
    """Rimescolata: il mazzo che frulla tra le dita."""
    t = seconds(0.5)
    rng = np.random.default_rng(106)
    out = np.zeros_like(t)
    flick_t = seconds(0.012)
    flick = bandpass(noise(flick_t.size, 107), 2000.0, 8000.0) * np.exp(-flick_t / 0.003)
    at = 0.0
    while at < 0.42:
        i = int(at * RATE)
        out[i : i + flick.size] += flick * rng.uniform(0.5, 1.0)
        at += 0.018 + 0.03 * (at / 0.42) ** 2  # rallenta verso la fine
    return finish(out * swell(t, 0.3, 0.7))


def evolution_start():
    """Inizia un'evoluzione: un luccichio che sale e si gonfia."""
    t = seconds(1.6)
    rise = glide(t, 220.0, 880.0)
    pad = np.zeros_like(t)
    for detune in (1.0, 1.005, 0.995, 1.5):
        pad += saw(rise * detune, harmonics=8)
    pad = lowpass(pad, glide(t, 500.0, 4000.0)) * curve(t, 0.1, 1.0, 1.5) * fade_out(t, 0.12)
    sparkle = np.zeros_like(t)
    rng = np.random.default_rng(108)
    for start in np.linspace(0.1, 1.4, 14):
        f = rng.choice([1318.5, 1567.98, 1760.0, 2093.0, 2637.0])
        st = seconds(0.3)
        sparkle += place(1.6, bell(f, st, 0.1) * envelope(st, 0.002, 0.08) * rng.uniform(0.3, 0.7), start)[: t.size]
    return finish(room(pad * 0.6 + sparkle * 0.4, size=1.2, mix=0.35, tail=0.5))


def evolution_done():
    """Evoluzione fatta: un accordo pieno di campane e uno sbuffo di luce."""
    t = seconds(1.6)
    burst = lowpass(noise(t.size, 109), glide(t, 8000.0, 1000.0)) * envelope(t, 0.003, 0.15)
    chord = melody(1.6, [(0.0, 523.25, 1.6, 0.6, "bell", 0.6), (0.0, 659.25, 1.6, 0.6, "bell", 0.5),
                         (0.0, 783.99, 1.6, 0.6, "bell", 0.5), (0.0, 1046.5, 1.6, 0.5, "bell", 0.4),
                         (0.0, 261.63, 1.6, 0.7, "lead", 0.5)])
    return finish(room(chord + burst * 0.6, size=1.4, mix=0.35, tail=0.6))


# La scena dell'evoluzione e' tutta in Re maggiore: la luce che sale, le note del cambio, l'accordo che si apre.
EVOLVE_NOTES = (587.33, 659.26, 739.99, 880.0, 987.77, 1174.66, 1318.51, 1479.98, 1760.0)


def pluck(freq, length, decay=0.7):
    """Una corda d'arpa: armoniche vere, le alte si spengono prima, con un'unghiata di campana in cima."""
    t = seconds(length)
    out = np.zeros_like(t)
    for k in range(1, 9):
        if freq * k < 15000.0:
            out += np.sin(2.0 * np.pi * freq * k * t) / k ** 1.5 * np.exp(-t * (0.6 + 0.4 * k) / decay)
    return (out + 0.12 * np.sin(2.0 * np.pi * freq * 3.98 * t) * np.exp(-t / 0.12)) * np.minimum(t / 0.003, 1.0)


def warm_chord(freqs, t, bright=1500.0):
    """Archi e voci lontane: ogni nota tre volte, appena scordata, con un respiro lento."""
    out = np.zeros_like(t)
    for n, freq in enumerate(freqs):
        for d, detune in enumerate((0.9965, 1.0, 1.0035)):
            wave_ = freq * detune * (1.0 + 0.0025 * np.sin(2.0 * np.pi * (4.6 + 0.3 * n) * t + n + d))
            out += saw(wave_, harmonics=10) / (1.0 + 0.25 * n)
    return lowpass(out, bright) / len(freqs)


def evolve_glow():
    """La luce sale e lo riempie: un accordo caldo che cresce da niente, e l'arpa che lo accompagna in su."""
    t = seconds(2.4)
    pad = warm_chord((146.83, 220.0, 293.66, 369.99, 440.0), t, curve(t, 500.0, 2200.0)) * swell(t, 0.72, 1.3)
    harp = np.zeros_like(t)
    for start, freq, gain in ((0.12, 293.66, 0.5), (0.34, 369.99, 0.55), (0.54, 440.0, 0.6), (0.72, 587.33, 0.7), (0.88, 739.99, 0.75)):
        harp += place(2.4, pluck(freq, 1.2) * gain, start)[: t.size]
    air = highpass(noise(t.size, 621), 5000.0) * swell(t, 0.7, 2.5)
    return finish(room(pad * 0.75 + harp * 0.42 + air * 0.05, size=1.7, mix=0.36, tail=0.8), fade=0.2)


def evolve_note(index):
    """Una nota del cambio: arpa e campanella insieme, ogni volta piu' in alto."""
    freq = EVOLVE_NOTES[index]
    t = seconds(0.9)
    return finish(room(pluck(freq, 0.9, 0.5) * 0.7 + bell(freq * 2.0, t, 0.3) * 0.16 + pluck(freq * 0.5, 0.9, 0.5) * 0.3, size=1.4, mix=0.32, tail=0.7), fade=0.1)


def return_beat(which):
    """Un elite battuto si strizza: un colpo di cuore grosso e sordo, il corpo che si accartoccia come cuoio
    bagnato, e il fumo che soffia via. Il secondo e' di un corpo piu' piccolo: piu' acuto e piu' corto."""
    up = (1.0, 1.42)[which]
    t = seconds((0.95, 0.75)[which])
    creak = np.tanh(2.4 * bandpass(noise(t.size, 641 + which) * (0.55 + 0.45 * np.sign(sine(glide(t, 34.0 * up, 78.0 * up)))), 320.0 * up, 1500.0 * up)) * swell(t[: int(t.size)], 0.16, 2.2)
    out = creak * 0.34
    hit = seconds(0.6)
    thump = sine(glide(hit, 118.0 * up, 41.0 * up)) * envelope(hit, 0.004, 0.17)
    body = np.tanh(2.6 * sine(glide(hit, 176.0 * up, 74.0 * up))) * envelope(hit, 0.003, 0.07)
    wet = lowpass(noise(hit.size, 651 + which), glide(hit, 1900.0, 260.0)) * envelope(hit, 0.002, 0.06)
    smoke = bandpass(noise(hit.size, 661 + which), 500.0, 3200.0 * up) * envelope(hit, 0.03, 0.22)
    blow = thump * 1.2 + body * 0.4 + wet * 0.7 + smoke * 0.34
    out += place(t.size / RATE, blow, 0.2)[: t.size]
    return finish(room(out, size=1.1, mix=0.2, tail=0.35), fade=0.08)


def return_growl():
    """Il piccolo si rimette in piedi, ancora corrotto: un ringhio corto e roco, di un animale piccolo."""
    t = seconds(0.55)
    wobble = 1.0 + 0.05 * sine(27.0, t)
    voice = saw(curve(t, 150.0, 212.0) * wobble) + 0.7 * saw(curve(t, 227.0, 300.0) * wobble)
    throat = bandpass(voice, 380.0, 1700.0) * (0.6 + 0.4 * sine(33.0, t))
    breath = bandpass(noise(t.size, 671), 900.0, 4200.0)
    return finish(room(np.tanh(throat * 1.8) * swell(t, 0.25, 1.5) + breath * 0.22 * swell(t, 0.35, 1.8), size=0.8, mix=0.18, tail=0.25), fade=0.06)


def return_shed():
    """Il patto: la corruzione si stacca dal piccolo. Un sospiro scuro che si apre e se ne va in alto."""
    t = seconds(1.1)
    breath = lowpass(noise(t.size, 631), curve(t, 380.0, 2600.0)) * swell(t, 0.3, 1.5)
    hiss = highpass(noise(t.size, 632), 3500.0) * swell(t, 0.5, 2.5)
    moan = sine(curve(t, 92.0, 150.0)) * swell(t, 0.25, 1.6) + 0.4 * sine(curve(t, 139.0, 221.0)) * swell(t, 0.35, 2.0)
    return finish(room(breath * 0.9 + hiss * 0.12 + moan * 0.35, size=1.5, mix=0.34, tail=0.6), fade=0.2)


def return_wake():
    """Il piccolo e' libero ed esulta: due note d'arpa leggere e un campanellino, come un "oh!"."""
    t = seconds(1.0)
    out = np.zeros_like(t)
    for start, freq, gain in ((0.0, 587.33, 0.6), (0.1, 880.0, 0.8)):
        out += place(1.0, pluck(freq, 0.8, 0.5) * gain, start)[: t.size]
    out += place(1.0, bell(1760.0, seconds(0.8), 0.3) * 0.16, 0.1)[: t.size]
    return finish(room(out, size=1.2, mix=0.3, tail=0.5), fade=0.1)


def evolve_bloom():
    """La luce si apre: l'arpa corre in su, e l'accordo pieno di Re maggiore arriva largo, con le campane."""
    t = seconds(3.0)
    pad = warm_chord((146.83, 220.0, 293.66, 369.99, 440.0, 587.33, 739.99), t, 2600.0) * envelope(t, 0.07, 0.95, hold=0.5)
    low = (sine(73.42, t) + 0.5 * sine(146.83, t)) * envelope(t, 0.02, 0.8, hold=0.2)
    run = np.zeros_like(t)
    for k, freq in enumerate((293.66, 329.63, 369.99, 440.0, 493.88, 587.33, 659.26, 739.99, 880.0, 987.77, 1174.66, 1479.98)):
        run += place(3.0, pluck(freq, 1.4) * (0.4 + 0.03 * k), 0.028 * k)[: t.size]
    bells = np.zeros_like(t)
    for start, freq, gain in ((0.3, 1174.66, 0.5), (0.3, 1479.98, 0.35), (0.62, 1760.0, 0.3), (0.86, 2349.32, 0.22), (1.14, 2959.96, 0.14)):
        bells += place(3.0, bell(freq, seconds(1.6), 0.7) * gain, start)[: t.size]
    air = highpass(noise(t.size, 622), 6000.0) * envelope(t, 0.12, 0.5)
    return finish(room(pad * 0.9 + low * 0.3 + run * 0.42 + bells * 0.3 + air * 0.05, size=1.8, mix=0.36, tail=0.9), fade=0.25)


def pact_tear():
    """Lo strappo del patto: una tela grossa che si apre di netto dall'alto in basso, fibra per fibra, e in fondo un colpo
    sordo; sopra, appena, un vetro che canta: di la' ci sono i suoi colori."""
    t = seconds(1.5)
    push = line_through(t, ((0.0, 0.25), (0.03, 1.0), (0.2, 0.8), (0.27, 0.0)))
    fibers = np.clip(crackle(t, 900.0, 7301, 0.0016) * 1.6, -1.0, 1.0)
    cloth = bandpass(noise(t.size, 7302), 700.0, 5200.0) * (0.35 + 0.65 * np.abs(fibers))
    rip = (cloth * 1.1 + highpass(fibers, 900.0) * 0.7) * push
    low = sine(glide(t, 150.0, 46.0), t) * envelope(np.maximum(t - 0.19, 0.0), 0.004, 0.22) * (t > 0.19)
    flaps = bandpass(noise(t.size, 7303), 180.0, 900.0) * envelope(np.maximum(t - 0.2, 0.0), 0.02, 0.3) * (0.6 + 0.4 * np.sin(t * 74.0)) * (t > 0.2)
    shine = np.zeros_like(t)
    for start, freq, gain in ((0.2, 587.33, 0.5), (0.24, 880.0, 0.4), (0.29, 1174.66, 0.3)):
        shine += place(1.5, bell(freq, seconds(1.2), 0.5) * gain, start)[: t.size]
    return finish(room(rip * 0.95 + low * 0.9 + flaps * 0.35 + shine * 0.13, size=1.3, mix=0.2, tail=0.5), fade=0.12)


def line_through(t, points):
    """Una linea spezzata che passa da quei punti (secondo, valore)."""
    return np.interp(t, [p[0] for p in points], [p[1] for p in points])


def evolve_name():
    """Il nome nuovo: tre note che salgono e si fermano sull'accordo, come un saluto."""
    t = seconds(1.8)
    out = np.zeros_like(t)
    for start, freq, gain in ((0.0, 440.0, 0.7), (0.11, 587.33, 0.8), (0.22, 739.99, 1.0), (0.22, 880.0, 0.6)):
        out += place(1.8, pluck(freq, 1.5, 0.8) * gain, start)[: t.size]
        out += place(1.8, bell(freq * 2.0, seconds(1.2), 0.45) * gain * 0.12, start)[: t.size]
    horns = warm_chord((146.83, 220.0, 293.66, 369.99), t, 1300.0) * envelope(np.maximum(t - 0.2, 0.0), 0.05, 0.5, hold=0.15)
    return finish(room(out * 0.6 + horns * 0.5, size=1.6, mix=0.34, tail=0.7), fade=0.15)


def item_pickup():
    """Un oggetto (frammento) raccolto: un 'pling' brillante."""
    return finish(room(melody(0.35, [(0.0, 1567.98, 0.25, 0.08, "bell", 0.8), (0.06, 2093.0, 0.3, 0.12, "bell", 1.0)]), size=0.6, mix=0.2, tail=0.2))


def monster_level_up():
    """Un mostro sale di livello: due note veloci che salgono."""
    return finish(room(melody(0.45, [(0.0, 783.99, 0.2, 0.08, "lead", 0.7), (0.08, 1174.66, 0.35, 0.15, "lead", 0.8),
                                     (0.08, 2349.32, 0.3, 0.1, "bell", 0.2)]), size=0.7, mix=0.25, tail=0.2))


# ---------------------------------------------------------------------------
# Passo S5: nemici eliminati, domatore, attacchi degli élite.


def enemy_die():
    """Un nemico corrotto eliminato: un soffio che si dissolve con un filo di
    luce (la corruzione che se ne va). Suona spesso: leggero e corto."""
    t = seconds(0.3)
    puff = bandpass(noise(t.size, 301), glide(t, 600.0, 2500.0), glide(t, 3000.0, 9000.0)) * envelope(t, 0.004, 0.06)
    drop = sine(glide(t, 700.0, 260.0)) * envelope(t, 0.002, 0.05)
    glint = bell(2349.32, t, 0.08) * envelope(t, 0.01, 0.06)
    return finish(puff * 0.7 + drop * 0.5 + glint * 0.25)


def tamer_hurt():
    """Il domatore colpito: un tonfo sordo e uno strappo, che scendono."""
    t = seconds(0.35)
    thump = sine(glide(t, 180.0, 60.0)) * envelope(t, 0.002, 0.08)
    rip = lowpass(noise(t.size, 302), glide(t, 4000.0, 500.0)) * envelope(t, 0.001, 0.05)
    sting = lowpass(square(glide(t, 330.0, 220.0), t), 1500.0) * envelope(t, 0.003, 0.06) * fade_out(t, 0.1)
    return finish(thump + rip * 0.6 + sting * 0.25)


def tamer_down():
    """Il domatore a terra (partita persa): tre note che scendono e un tonfo."""
    notes = melody(2.0, [(0.0, 392.0, 0.5, 0.25, "lead", 0.6), (0.3, 311.13, 0.5, 0.25, "lead", 0.6),
                         (0.6, 261.63, 1.3, 0.6, "lead", 0.7), (0.6, 130.81, 1.3, 0.6, "lead", 0.4)])
    t = seconds(2.0)
    boom = sine(glide(t, 90.0, 35.0)) * envelope(t, 0.003, 0.4)
    return finish(room(notes + boom * 0.6, size=1.4, mix=0.35, tail=0.5))


def elite_warning():
    """Un élite carica un attacco (la zona segnata a terra): un ronzio grave
    che sale e un fischio che si stringe."""
    t = seconds(1.0)
    hum = lowpass(saw(glide(t, 55.0, 110.0)), glide(t, 300.0, 1800.0)) * curve(t, 0.1, 1.0, 1.5)
    whine = sine(glide(t, 900.0, 1800.0)) * curve(t, 0.0, 1.0, 2.5) * 0.25
    return finish((hum * 0.8 + whine) * fade_out(t, 0.08))


def elite_impact():
    """L'attacco dell'élite che si abbatte: uno schianto pesante e detriti."""
    t = seconds(1.1)
    boom = sine(glide(t, 120.0, 32.0)) * envelope(t, 0.002, 0.3)
    crash_ = lowpass(noise(t.size, 303), glide(t, 7000.0, 600.0)) * envelope(t, 0.002, 0.2)
    debris = rocks(t, 7, 304, start_at=0.08) * 0.6
    return finish(room(boom * 1.2 + crash_ * 0.6 + debris, size=1.4, mix=0.3, tail=0.5))


def elite_knockdown():
    """Un élite che cade a terra (stordito): un tonfo enorme e un clangore."""
    t = seconds(0.9)
    thud = sine(glide(t, 90.0, 40.0)) * envelope(t, 0.003, 0.25)
    clang = bell(196.0, t, 0.35, ((1.0, 1.0), (2.4, 0.6), (3.9, 0.35), (5.6, 0.2))) * envelope(t, 0.002, 0.3)
    dust = lowpass(noise(t.size, 305), 1500.0) * envelope(t, 0.01, 0.2)
    return finish(room(thud * 1.2 + clang * 0.4 + dust * 0.4, size=1.2, mix=0.3, tail=0.4))


def duel_ring():
    """Duello col boss: compare l'anello di un colpo in arrivo. Un rintocco
    basso e corto, che si sente bene anche in mezzo agli altri: dice 'arriva'."""
    t = seconds(0.22)
    knock = sine(glide(t, 330.0, 220.0)) * envelope(t, 0.002, 0.09)
    ping = bell(660.0, t, 0.08, ((1.0, 1.0), (2.0, 0.35))) * envelope(t, 0.001, 0.1)
    return finish(knock * 0.8 + ping * 0.5)


def duel_roar():
    """Duello col boss: il boss ruggisce (entrata, meta' vita). Una gola larga
    che si apre e scende, col fiato sopra e il petto che trema sotto."""
    t = seconds(1.5)
    shape = envelope(t, 0.09, 0.55, hold=0.35)
    pitch = glide(t, 150.0, 62.0) * (1.0 + 0.05 * sine(np.full(t.size, 27.0)))
    throat = saw(pitch) + 0.7 * saw(pitch * 1.013) + 0.5 * saw(pitch * 0.503)
    mouth = bandpass(throat, glide(t, 300.0, 180.0), glide(t, 1900.0, 700.0))
    breath = bandpass(noise(t.size, 511), 500.0, glide(t, 5200.0, 1400.0)) * (0.7 + 0.3 * sine(np.full(t.size, 41.0)))
    chest = sine(glide(t, 74.0, 38.0)) * envelope(t, 0.03, 0.8)
    return finish(room(np.tanh((mouth * 1.5 + breath * 0.55) * 1.6) * shape + chest * 0.7, size=1.6, mix=0.35, tail=0.7))


def duel_growl():
    """Duello col boss: minaccia mentre scegli. La stessa gola del ruggito, ma
    chiusa e bassa: un ringhio che vibra e non copre la musica."""
    t = seconds(0.95)
    shape = swell(t, 0.35, 1.3)
    pitch = glide(t, 58.0, 47.0) * (1.0 + 0.04 * sine(np.full(t.size, 21.0)))
    throat = saw(pitch) + 0.6 * saw(pitch * 1.019)
    mouth = bandpass(throat, 90.0, glide(t, 620.0, 380.0)) * (0.65 + 0.35 * sine(np.full(t.size, 24.0)))
    breath = bandpass(noise(t.size, 513), 300.0, 1500.0) * 0.18
    return finish(room(np.tanh((mouth * 1.3 + breath) * 1.4) * shape, size=1.2, mix=0.2, tail=0.35))


def duel_stomp():
    """Duello col boss: sbatte la zampa a terra. Un tonfo sordo e un po' di
    sassi, piu' piccolo dell'attacco vero."""
    t = seconds(0.6)
    thud = sine(glide(t, 105.0, 40.0)) * envelope(t, 0.002, 0.14)
    dirt = lowpass(noise(t.size, 514), glide(t, 2200.0, 400.0)) * envelope(t, 0.002, 0.07)
    return finish(room(thud * 1.1 + dirt * 0.5 + rocks(t, 4, 515, start_at=0.06) * 0.3, size=1.0, mix=0.2, tail=0.3))


def duel_alarm():
    """Duello col boss, l'allarme: il tempo rallenta di colpo. Una botta secca e
    bassa, poi una nota che scende come un disco che si ferma."""
    t = seconds(1.0)
    punch = sine(glide(t, 170.0, 42.0)) * envelope(t, 0.001, 0.13)
    crack = bandpass(noise(t.size, 521), 700.0, 5200.0) * envelope(t, 0.0005, 0.02)
    plate = bell(147.0, t, 0.2, ((1.0, 1.0), (2.41, 0.6), (4.07, 0.35))) * envelope(t, 0.001, 0.16)
    fall = lowpass(saw(glide(t, 190.0, 46.0)) + saw(glide(t, 193.0, 45.0)), glide(t, 1500.0, 180.0)) * envelope(t, 0.03, 0.34)
    return finish(room(np.tanh((punch * 1.4 + crack * 0.6 + plate * 0.4) * 1.5) + fall * 0.32, size=1.3, mix=0.22, tail=0.35))


def duel_heart():
    """Duello col boss, l'allarme: un colpo del cuore. Sordo e corto; il gioco lo
    suona due volte vicine, la seconda piu' piano e piu' acuta. Un po' di nota
    sopra il basso, perche' si senta anche nelle casse piccole."""
    t = seconds(0.32)
    low = sine(glide(t, 82.0, 44.0)) * envelope(t, 0.006, 0.1)
    body = np.tanh(2.2 * sine(glide(t, 128.0, 70.0))) * envelope(t, 0.004, 0.05)
    skin = lowpass(noise(t.size, 522), 420.0) * envelope(t, 0.002, 0.03)
    return finish(low + body * 0.42 + skin * 0.5)


def duel_parry():
    """Duello col boss: parata riuscita. Un colpo di metallo chiaro e secco,
    con una coda che brilla: il suono piu' bello del duello, perche' premia."""
    t = seconds(0.7)
    clang = bell(1396.9, t, 0.22, ((1.0, 1.0), (2.4, 0.6), (3.9, 0.35), (5.6, 0.2))) * envelope(t, 0.0008, 0.3)
    snap = highpass(noise(t.size, 411), 4000.0) * envelope(t, 0.0003, 0.012)
    shine = bell(2793.8, t, 0.3) * envelope(t, 0.02, 0.4) * 0.35
    return finish(room(clang + snap * 0.7 + shine, size=0.8, mix=0.3, tail=0.35))


def duel_dodge():
    """Duello col boss: schivata riuscita. Un soffio d'aria veloce che passa,
    senza nota: e' la mossa sicura, non quella che premia."""
    t = seconds(0.26)
    swish = bandpass(noise(t.size, 412), glide(t, 600.0, 3200.0), glide(t, 3000.0, 9000.0)) * swell(t, 0.3, 1.6)
    return finish(swish * 0.9)


# ---------------------------------------------------------------------------
# Colpi legati (passo L6): il colpo che corre lungo i fili, la catena spezzata.


def link_run():
    """Colpi legati: il colpo corre lungo i fili. Cinque corde pizzicate in
    salita, vicinissime, con un filo di corrente sotto: di nemico in nemico."""
    t = seconds(0.55)
    out = np.zeros_like(t)
    for k, note in enumerate((523.3, 659.3, 784.0, 1046.5, 1318.5)):
        start = 0.045 * k
        local = np.maximum(t - start, 0.0)
        pluck = triangle(np.full_like(t, note)) * 0.6 + bell(note, local, 0.12, ((1.0, 0.7), (2.0, 0.4)))
        out += pluck * envelope(local, 0.001, 0.13) * (t >= start) * (0.7 + 0.1 * k)
    spark = bandpass(noise(t.size, 511), glide(t, 1500.0, 5000.0), glide(t, 4000.0, 9000.0)) * swell(t, 0.25, 1.4) * 0.35
    return finish(room(out + spark, size=0.6, mix=0.22, tail=0.25))


def link_snap():
    """Colpi legati: la catena si spezza. Una corda tesa che salta: lo schiocco,
    la nota che cade e la corda che resta a vibrare storta."""
    t = seconds(0.42)
    crack = highpass(noise(t.size, 512), 2500.0) * envelope(t, 0.0004, 0.02)
    fall = triangle(glide(t, 620.0, 130.0)) * envelope(t, 0.001, 0.12)
    wobble = sine(196.0 + 24.0 * np.sin(2.0 * np.pi * 17.0 * t)) * envelope(t, 0.01, 0.16) * 0.5
    return finish(room(crack * 0.9 + fall * 0.8 + wobble, size=0.5, mix=0.18, tail=0.2))


# ---------------------------------------------------------------------------
# Vita dei mostri (passo V8): un mostro colpito, a terra, rialzato.


def monster_hurt():
    """Un mostro della squadra colpito da un élite: un colpo piu' leggero e
    piu' acuto di quello del domatore, con un guaito breve che sale e scende
    (e' un animaletto, non una persona)."""
    t = seconds(0.3)
    thump = sine(glide(t, 260.0, 110.0)) * envelope(t, 0.002, 0.06)
    yelp = triangle(glide(t, 880.0, 520.0), t) * envelope(t, 0.004, 0.08) * fade_out(t, 0.08)
    grit = bandpass(noise(t.size, 501), 1200.0, 5000.0) * envelope(t, 0.001, 0.03)
    return finish(thump * 0.8 + yelp * 0.35 + grit * 0.4)


def monster_down():
    """Un mostro a terra (KO): due note che scendono, morbide, e un tonfo
    piccolo. Triste ma breve: la partita continua."""
    notes = melody(1.1, [(0.0, 523.25, 0.35, 0.2, "lead", 0.5), (0.22, 392.0, 0.8, 0.45, "lead", 0.55)])
    t = seconds(1.1)
    thud = sine(glide(t, 140.0, 55.0)) * envelope(t, 0.003, 0.15)
    return finish(room(notes + thud * 0.5, size=0.9, mix=0.25, tail=0.35))


def monster_revived():
    """Un mostro che si rialza: tre note che salgono e un luccichio, come una
    piccola guarigione."""
    notes = melody(1.0, [(0.0, 392.0, 0.25, 0.15, "lead", 0.45), (0.12, 523.25, 0.25, 0.15, "lead", 0.45),
                         (0.24, 659.25, 0.6, 0.4, "lead", 0.55)])
    t = seconds(1.0)
    sparkle = bell(1318.5, t, 0.3) * envelope(t, 0.25, 0.4) * 0.3
    return finish(room(notes + sparkle, size=0.9, mix=0.3, tail=0.4))


def monster_swap():
    """Cambio con la riserva: un soffio che scende (chi esce) e uno che sale
    con due note (chi entra)."""
    t = seconds(0.75)
    out = bandpass(noise(t.size, 421), glide(t, 1800.0, 400.0), glide(t, 5200.0, 1200.0)) * envelope(t, 0.02, 0.12)
    back = bandpass(noise(t.size, 422), glide(t, 300.0, 2200.0), glide(t, 1000.0, 7000.0)) * swell(t, 0.45, 1.6)
    notes = melody(0.75, [(0.2, 440.0, 0.16, 0.1, "lead", 0.5), (0.32, 659.25, 0.35, 0.25, "lead", 0.6)])
    return finish(room(out * 0.7 + back * 0.5 + notes, size=0.7, mix=0.2, tail=0.25))


def bell_toll():
    """Brughiera, Torre caduta: il rintocco della campana. Un colpo di metallo pesante,
    con la nota grave che resta a lungo e batte piano."""
    t = seconds(3.2)
    toll = bell(98.0, t, 1.5, ((1.0, 0.9), (2.0, 0.8), (2.4, 0.6), (3.0, 0.5), (4.0, 0.35), (5.4, 0.2), (6.8, 0.1)))
    toll *= 1.0 + 0.22 * sine(np.full(t.size, 1.7))
    clapper = bandpass(noise(t.size, 911), 300.0, 2600.0) * envelope(t, 0.001, 0.03)
    return finish(room(toll * envelope(t, 0.002, 1.3) + clapper * 0.5, size=1.6, mix=0.3, tail=0.6), fade=0.3)


def thunder_far():
    """Brughiera, il temporale: un tuono lontano che rotola, senza schiocco."""
    t = seconds(3.0)
    roll = np.zeros(t.size)
    for at, loud, seed in ((0.0, 0.7, 921), (0.42, 1.0, 922), (0.95, 0.65, 923), (1.5, 0.4, 924)):
        part = seconds(1.5)
        roll += place(3.0, lowpass(noise(part.size, seed), glide(part, 260.0, 70.0)) * envelope(part, 0.12, 0.4), at) * loud
    return finish(room(roll, size=1.8, mix=0.35, tail=0.6), fade=0.4)


def storm_rain():
    """Brughiera, il temporale: sei secondi di pioggia, che si alza e si spegne piano,
    cosi' due copie si sfumano una nell'altra."""
    t = seconds(6.0)
    sheet = bandpass(noise(t.size, 931), 900.0, 6500.0) * (0.9 + 0.1 * np.sin(2 * np.pi * 0.5 * t))
    body = bandpass(noise(t.size, 932), 180.0, 900.0) * 0.6
    ramp = np.clip(np.minimum(t, t[-1] - t) / 1.0, 0.0, 1.0)
    return finish((sheet * 0.5 + body * 0.5 + crackle(t, 60, 933, 0.003) * 0.25) * np.sin(ramp * np.pi / 2), fade=0.05)


def hub_fall():
    """Hub: la cascata, sei secondi che ricominciano senza stacco (la coda si scioglie nell'inizio)."""
    t = seconds(7.0)
    deep = bandpass(noise(t.size, 1501), 60.0, 420.0) * (0.85 + 0.15 * np.sin(2 * np.pi * 0.31 * t))
    wash = bandpass(noise(t.size, 1502), 420.0, 2600.0)
    spray = bandpass(noise(t.size, 1503), 2600.0, 7000.0) * (0.8 + 0.2 * np.sin(2 * np.pi * 0.23 * t + 1.0))
    x = deep * 1.3 + wash * 0.55 + spray * 0.22
    over = seconds(1.0).size
    join = np.linspace(0.0, np.pi / 2, over)
    x[:over] = x[:over] * np.sin(join) + x[-over:] * np.cos(join)
    x = x[:-over]
    return x / np.max(np.abs(x)) * 0.8


def moor_fire():
    """Brughiera, l'incendio: cinque secondi di fuoco che scoppietta, che si alza e si spegne
    piano, cosi' due copie si sfumano una nell'altra."""
    t = seconds(5.5)
    roar = lowpass(noise(t.size, 941), 700.0) * (0.8 + 0.2 * np.sin(2 * np.pi * 0.7 * t))
    ramp = np.clip(np.minimum(t, t[-1] - t) / 1.0, 0.0, 1.0)
    return finish((roar * 0.7 + crackle(t, 26, 942, 0.005) * 0.7) * np.sin(ramp * np.pi / 2), fade=0.05)


def altar_rise():
    """Brughiera, l'altare: la terra trema, la pietra striscia fuori e si ferma con un tonfo."""
    t = seconds(2.5)
    going = np.clip(np.minimum(t / 0.25, (1.85 - t) / 0.35), 0.0, 1.0)
    rumble = lowpass(noise(t.size, 951), 120.0) * 1.5 + sine(np.full(t.size, 43.0)) * 0.35
    # Lo striscio va a strappi, sempre piu' radi.
    grip = 0.45 + 0.55 * np.abs(np.sin(2 * np.pi * np.cumsum(glide(t, 9.0, 4.0)) / RATE))
    scrape = bandpass(noise(t.size, 952), 240.0, 1500.0) * grip
    total = (rumble * 0.9 + scrape * 0.42) * going + rocks(t, 26, 953) * going * 0.5
    thud_t = seconds(0.6)
    thud = sine(glide(thud_t, 74.0, 38.0)) * envelope(thud_t, 0.004, 0.16) + lowpass(noise(thud_t.size, 954), 500.0) * envelope(thud_t, 0.002, 0.06)
    return finish(room(total + place(2.5, thud, 1.76) * 1.1, size=1.4, mix=0.25, tail=0.6), fade=0.3)


def star_fall():
    """Brughiera, cade una stella: un fischio che scende e un ruggito d'aria che cresce. Dura quanto la
    caduta (star_falls di ZonesConfig, 1,7 secondi)."""
    t = seconds(1.75)
    rise = np.clip(t / 1.7, 0.0, 1.0)
    whistle = (sine(glide(t, 1650.0, 410.0)) * 0.5 + triangle(glide(t, 826.0, 204.0)) * 0.5) * (0.12 + 0.55 * rise ** 1.5)
    air = bandpass(noise(t.size, 971), 180.0, 1900.0) * rise ** 2.4 * 1.3
    low = lowpass(noise(t.size, 972), 110.0) * rise ** 3.0 * 2.2
    total = (whistle + air + low) * np.clip((1.75 - t) / 0.06, 0.0, 1.0)
    return finish(room(total, size=1.5, mix=0.2, tail=0.5), fade=0.05)


def star_land():
    """Brughiera, la stella tocca terra: un colpo profondo, la terra che salta, sassi che ricadono."""
    t = seconds(3.0)
    boom = sine(glide(t, 92.0, 27.0)) * envelope(t, 0.003, 0.62) * 1.5
    crack = lowpass(noise(t.size, 973), 2600.0) * envelope(t, 0.001, 0.10) * 1.2
    earth = lowpass(noise(t.size, 974), 320.0) * envelope(t, 0.01, 0.55) * 1.6
    hiss = bandpass(noise(t.size, 975), 2400.0, 6500.0) * swell(t, 0.5, 1.4) * np.exp(-t / 0.9) * 0.16
    return finish(room(boom + crack + earth + hiss + rocks(t, 44, 976, start_at=0.35) * 0.7, size=1.9, mix=0.3, tail=0.9), fade=0.4)


def wisp_light():
    """Brughiera, un fuoco fatuo che si accende davanti: una nota di vetro con un soffio sotto."""
    t = seconds(0.9)
    glass = bell(1174.0, t, 0.34, ((1.0, 1.0), (2.01, 0.35), (3.02, 0.12))) * 0.6
    breath = bandpass(noise(t.size, 981), 700.0, 2600.0) * swell(t, 0.12, 1.5) * np.exp(-t / 0.2) * 0.35
    return finish(room(glass * np.clip(t / 0.02, 0.0, 1.0) + breath, size=1.3, mix=0.4, tail=0.7), fade=0.15)


def wisp_eyes():
    """Brughiera, le luci false: due note storte che scivolano in basso, e un ringhio vicino."""
    t = seconds(1.3)
    wrong = (bell(1174.0, t, 0.25) * 0.3 + sine(glide(t, 622.0, 205.0)) * envelope(t, 0.01, 0.35) * 0.45 + sine(glide(t, 659.0, 211.0)) * envelope(t, 0.01, 0.35) * 0.45)
    growl = lowpass(saw(glide(t, 74.0, 52.0)) * (0.6 + 0.4 * np.sin(2 * np.pi * 23.0 * t)), 620.0) * swell(t, 0.45, 1.6) * 0.9
    return finish(room(wrong + growl, size=1.1, mix=0.25, tail=0.5), fade=0.2)


def clang(length, freqs, decay, seed, bright=5200.0):
    """Un pezzo di ferro che batte: poche note stonate e un colpo secco davanti."""
    t = seconds(length)
    rng = np.random.default_rng(seed)
    x = sum(np.sin(2 * np.pi * f * t + rng.uniform(0, 6.28)) * np.exp(-t / (decay * (420.0 / f) ** 0.45)) / (k + 1) ** 0.6 for k, f in enumerate(freqs))
    return x * 0.5 + bandpass(noise(t.size, seed + 1), 900.0, bright) * envelope(t, 0.001, 0.014) * 1.3


def bard_melt():
    """Bardatura: la creatura si tuffa nel petto dell'armatura vuota, e la luce la riempie."""
    total = np.zeros(seconds(0.85).size)
    t = seconds(0.40)
    total += place((total.size + 0.5) / RATE, sine(glide(t, 150.0, 52.0)) * envelope(t, 0.003, 0.11) * 1.0, 0.0)
    # La luce che corre dal petto alla coda: un soffio che si apre, con dentro un accordo.
    t = seconds(0.70)
    air = bandpass(noise(t.size, 1101), 500.0, 3000.0) * swell(t, 0.30, 1.5) * 0.55
    hum = sum(sine(glide(t, f, f * 1.5)) * g for f, g in ((130.0, 0.5), (196.0, 0.36), (393.0, 0.18))) * swell(t, 0.32, 1.6)
    total += place((total.size + 0.5) / RATE, air + hum, 0.02)
    # Le piastre che tremano al colpo.
    for k in range(5):
        total += place((total.size + 0.5) / RATE, clang(0.2, (260.0 + 53 * k, 640.0 + 71 * k, 1290.0 + 90 * k), 0.05, 1110 + 3 * k) * (0.30 - 0.045 * k), 0.01 + 0.035 * k)
    return finish(room(total, size=0.9, mix=0.2, tail=0.3), fade=0.10)


# Quando scattano i pezzi montandosi, in secondi da quando si preme (BUILD_AT di BardPieces, con mezzo secondo di
# salita): si cambiano insieme.
SNAPS = (0.200, 0.224, 0.236, 0.260, 0.290, 0.314, 0.338, 0.374, 0.404, 0.434)


def bard_close():
    """Bardatura: il ferro esce da terra e si monta, dal dorso agli zoccoli al collo; per ultima la testiera."""
    total = np.zeros(seconds(1.25).size)
    # I pezzi che escono dalla terra e girano.
    t = seconds(0.30)
    total += place((total.size + 0.5) / RATE, bandpass(noise(t.size, 1125), 220.0, 1500.0) * swell(t, 0.6, 1.4) * 0.42, 0.0)
    for k in range(5):
        total += place((total.size + 0.5) / RATE, clang(0.12, (420.0 + 61 * k, 1010.0 + 83 * k, 1900.0), 0.03, 1120 + k) * 0.12, 0.02 + 0.033 * k)
    for k, at in enumerate(SNAPS):
        total += place((total.size + 0.5) / RATE, clang(0.28, (176.0 + 23 * k, 431.0 + 41 * k, 853.0 + 73 * k, 1540.0 + 88 * k), 0.06, 1130 + 3 * k) * (0.34 + 0.03 * k), at)
    # La testiera: il colpo grosso, e il peso che si assesta sulle zampe.
    total += place((total.size + 0.5) / RATE, clang(0.72, (147.0, 349.0, 662.0, 1187.0, 1975.0), 0.16, 1160) * 1.0, 0.500)
    t = seconds(0.40)
    total += place((total.size + 0.5) / RATE, sine(glide(t, 92.0, 46.0)) * envelope(t, 0.003, 0.12) * 0.8, 0.500)
    return finish(room(total, size=1.0, mix=0.2, tail=0.4), fade=0.12)


def bard_fall():
    """Bardatura: i pezzi di ferro cadono a terra, rimbalzano e si fermano."""
    total = np.zeros(seconds(1.3).size)
    rng = np.random.default_rng(1180)
    for k in range(17):
        # Fitti all'inizio, poi gli ultimi rimbalzi.
        at = 0.01 + 0.95 * (k / 17) ** 1.5 + rng.uniform(0, 0.03)
        f = rng.uniform(170.0, 420.0)
        total += place((total.size + 0.5) / RATE, clang(0.26, (f, f * 2.37, f * 4.61, f * 7.9), rng.uniform(0.03, 0.08), 1181 + 3 * k) * rng.uniform(0.35, 0.8) * (1 - k / 21), at)
    t = seconds(0.35)
    total += place((total.size + 0.5) / RATE, lowpass(noise(t.size, 1240), 320.0) * envelope(t, 0.004, 0.09) * 1.1, 0.12)
    return finish(room(total, size=0.9, mix=0.18, tail=0.3), fade=0.12)


def bard_hoof():
    """Bardatura: uno zoccolo di ferro sulla terra, corto e pesante."""
    t = seconds(0.2)
    thump = sine(glide(t, 128.0, 58.0)) * envelope(t, 0.002, 0.045)
    dirt = lowpass(noise(t.size, 1250), 900.0) * envelope(t, 0.002, 0.03) * 0.9
    iron = clang(0.2, (384.0, 911.0, 1720.0), 0.022, 1252, 3600.0) * 0.26
    return finish(thump + dirt + iron, fade=0.03)


def lantern_shut():
    """La lanterna del domatore: le piastrine che scattano una sull'altra, e la fiamma che prende."""
    total = np.zeros(seconds(0.75).size)
    for k in range(6):
        f = 520.0 + 70 * k
        total += place((total.size + 0.5) / RATE, clang(0.12, (f, f * 2.31, f * 4.2), 0.03, 1260 + 3 * k) * (0.25 + 0.07 * k), 0.028 * k)
    total += place((total.size + 0.5) / RATE, clang(0.4, (610.0, 1440.0, 2790.0), 0.10, 1290) * 0.62, 0.175)
    t = seconds(0.45)
    total += place((total.size + 0.5) / RATE, bandpass(noise(t.size, 1294), 260.0, 1500.0) * swell(t, 0.16, 1.5) * 0.7, 0.16)
    return finish(room(total, size=0.7, mix=0.18, tail=0.25), fade=0.08)


def relic_shown():
    """Brughiera, il cimelio compare sull'altare: un soffio che sale, poi una nota vecchia e
    calda che resta sospesa."""
    t = seconds(2.2)
    air = bandpass(noise(t.size, 961), 500.0, 2400.0) * swell(t, 0.28) * np.clip((0.5 - t) / 0.2, 0.0, 1.0)
    total = air * 0.35
    for at, freq, loud in ((0.26, 146.8, 0.9), (0.30, 220.0, 0.6), (0.38, 293.7, 0.45)):
        part = seconds(1.8)
        total = total + place(2.2, bell(freq, part, 0.75, ((1.0, 1.0), (2.0, 0.35), (2.98, 0.14))) * envelope(part, 0.012, 0.8), at) * loud
    return finish(room(total, size=1.5, mix=0.35, tail=0.6), fade=0.4)


def lair_wind():
    """Brughiera, il boss entra nella tana: dieci secondi di vento basso che sibila piano,
    si alza e si spegne da solo."""
    t = seconds(10.0)
    gust = 0.62 + 0.24 * np.sin(2 * np.pi * 0.17 * t) + 0.14 * np.sin(2 * np.pi * 0.41 * t + 1.0)
    low = lowpass(noise(t.size, 971), 260.0 + 160.0 * gust) * 1.5
    hiss = bandpass(noise(t.size, 972), 480.0 + 260.0 * gust, 900.0 + 420.0 * gust) * gust
    drone = sine(np.full(t.size, 41.2)) * 0.18 + sine(np.full(t.size, 61.9)) * 0.08
    ramp = np.clip(np.minimum(t / 1.4, (t[-1] - t) / 2.6), 0.0, 1.0)
    return finish((low * gust + hiss * 0.5 + drone) * np.sin(ramp * np.pi / 2), fade=0.05)


def lair_snatch():
    """Brughiera, il boss entra nella tana: uno strattone alla stoffa, e la terra si richiude."""
    t = seconds(0.75)
    cloth = bandpass(noise(t.size, 973), glide(t, 900.0, 300.0), glide(t, 6500.0, 1500.0)) * envelope(t, 0.004, 0.07)
    snap = bandpass(noise(t.size, 974), 1200.0, 7000.0) * envelope(t, 0.0005, 0.012)
    gulp_t = seconds(0.5)
    gulp = sine(glide(gulp_t, 92.0, 36.0)) * envelope(gulp_t, 0.004, 0.14) + lowpass(noise(gulp_t.size, 975), 480.0) * envelope(gulp_t, 0.004, 0.09) * 0.8
    return finish(room(cloth * 0.9 + snap * 0.5 + place(0.75, gulp, 0.12), size=1.3, mix=0.25, tail=0.5))


def lair_hand():
    """Brughiera, il boss entra nella tana: una mano enorme sale piano dalla terra. Terra che
    scricchiola, sassi che rotolano, un legno vecchio che si piega; niente colpi."""
    t = seconds(2.6)
    going = np.clip(np.minimum(t / 0.5, (2.4 - t) / 0.9), 0.0, 1.0)
    earth = lowpass(noise(t.size, 976), 190.0) * 1.3 * going
    grip = np.clip(np.sin(2 * np.pi * np.cumsum(glide(t, 11.0, 4.0)) / RATE), 0.0, 1.0) ** 3
    creak = bandpass(saw(glide(t, 74.0, 52.0)) + 0.6 * saw(glide(t, 111.0, 83.0)), 260.0, 1300.0) * grip * going
    total = earth * 1.6 + creak * 0.8 + rocks(t, 16, 977) * going * 0.35
    return finish(room(np.tanh(total * 1.7), size=1.6, mix=0.32, tail=0.7), fade=0.3)


def lair_plant():
    """Brughiera, il boss entra nella tana: una mano si pianta a terra. Un tonfo lento e
    pesante, col petto della terra che risponde."""
    t = seconds(1.1)
    thud = sine(glide(t, 78.0, 31.0)) * envelope(t, 0.003, 0.24)
    knock = sine(glide(t, 160.0, 74.0)) * envelope(t, 0.002, 0.06)
    dirt = lowpass(noise(t.size, 978), glide(t, 1500.0, 260.0)) * envelope(t, 0.003, 0.11)
    return finish(room(np.tanh((thud * 1.2 + knock * 0.5) * 1.3) + dirt * 0.5 + rocks(t, 7, 979, start_at=0.08) * 0.3, size=1.7, mix=0.3, tail=0.7))


def lair_rise():
    """Brughiera, il boss entra nella tana: il corpo si tira fuori dalla terra. La terra brontola
    e cresce, le ossa schioccano, sassi che cadono; finisce con lui in piedi."""
    t = seconds(4.5)
    grow = np.clip(t / 2.4, 0.0, 1.0) ** 1.3 * np.clip((4.2 - t) / 1.7, 0.0, 1.0)
    earth = lowpass(noise(t.size, 981), 95.0 + 130.0 * grow) * 2.0
    drone = (saw(glide(t, 36.0, 49.0), harmonics=9) + saw(glide(t, 36.4, 49.9), harmonics=9)) * 0.42
    total = np.tanh((earth + lowpass(drone, 420.0)) * grow * 1.5)
    for at, freq, loud in ((0.35, 210.0, 0.4), (0.8, 160.0, 0.5), (1.15, 250.0, 0.45), (1.55, 140.0, 0.7), (1.8, 190.0, 0.5), (2.3, 120.0, 0.8)):
        part = seconds(0.5)
        crack = bandpass(noise(part.size, int(freq)), freq * 1.5, freq * 12.0) * envelope(part, 0.001, 0.02) + triangle(glide(part, freq, freq * 0.55)) * envelope(part, 0.002, 0.07)
        total = total + place(4.5, crack, at) * loud * 0.6
    return finish(room(total + rocks(t, 22, 982) * grow * 0.5, size=1.8, mix=0.32, tail=0.8), fade=0.4)


def lair_breath():
    """Brughiera, il boss entra nella tana: il volto è a un palmo. Un respiro enorme, lento,
    dentro e fuori, e una nota bassissima che non se ne va."""
    t = seconds(3.4)
    pull = np.interp(t, [0.0, 0.9, 1.35, 1.6, 2.2, 3.3], [0.0, 0.75, 0.0, 0.0, 1.0, 0.0])
    air = bandpass(noise(t.size, 983), 160.0 + 120.0 * pull, np.where(t < 1.45, 1900.0, 950.0))
    rattle = 0.72 + 0.28 * np.sin(2 * np.pi * np.where(t < 1.45, 23.0, 15.0) * t)
    throat = lowpass(saw(np.full(t.size, 38.0), harmonics=14), 300.0) * np.clip((t - 1.55) / 0.5, 0.0, 1.0) * pull * 0.6
    under = sine(np.full(t.size, 48.0)) * np.interp(t, [0.0, 0.6, 2.9, 3.4], [0.0, 0.4, 0.4, 0.0])
    return finish(room(air * rattle * pull * 1.3 + throat + under, size=1.2, mix=0.22, tail=0.5), fade=0.2)


def lair_order():
    """Brughiera, il boss entra nella tana: alza la mano. Una nota grave che monta e si tronca,
    un attimo prima del colpo."""
    t = seconds(2.5)
    swell_up = np.clip(t / 2.35, 0.0, 1.0) ** 1.9 * np.clip((2.44 - t) / 0.06, 0.0, 1.0)
    horn = np.zeros(t.size)
    for freq, loud in ((55.0, 1.0), (55.6, 0.8), (82.4, 0.6), (110.9, 0.35)):
        horn += saw(np.full(t.size, freq), harmonics=12) * loud
    horn = lowpass(horn, 220.0 + 1300.0 * swell_up)
    crowd = bandpass(noise(t.size, 984), 240.0, 1300.0) * (0.6 + 0.4 * np.sin(2 * np.pi * 19.0 * t)) * 0.5
    return finish(room(np.tanh((horn * 0.6 + crowd) * swell_up * 1.6), size=1.5, mix=0.25, tail=0.35))


def lair_slam():
    """Brughiera, il boss entra nella tana: il colpo che apre la battaglia. Il più grosso di
    tutti: schianto, terra che scoppia e una coda che rotola."""
    t = seconds(2.6)
    thud = sine(glide(t, 96.0, 27.0)) * envelope(t, 0.001, 0.42)
    body = np.tanh(2.6 * sine(glide(t, 210.0, 52.0))) * envelope(t, 0.001, 0.12)
    crack = bandpass(noise(t.size, 985), 500.0, 6500.0) * envelope(t, 0.0005, 0.035)
    dirt = lowpass(noise(t.size, 986), glide(t, 3200.0, 180.0)) * envelope(t, 0.002, 0.3)
    return finish(room(np.tanh((thud * 1.5 + body * 0.8 + crack * 0.7) * 1.5) + dirt * 0.7 + rocks(t, 20, 987, start_at=0.08) * 0.45, size=1.9, mix=0.3, tail=0.9))


def lair_stir():
    """Brughiera, il boss creduto finito: uno schiocco d'ossa, il volto è su, e gli occhi si accendono."""
    t = seconds(1.5)
    total = np.zeros(t.size)
    for at, freq, loud in ((0.02, 230.0, 1.0), (0.09, 170.0, 0.7), (0.2, 300.0, 0.35)):
        part = seconds(0.4)
        crack = bandpass(noise(part.size, 990 + int(freq)), freq * 2.0, freq * 16.0) * envelope(part, 0.001, 0.016) + triangle(glide(part, freq, freq * 0.5)) * envelope(part, 0.001, 0.06)
        total = total + place(1.5, crack, at) * loud
    glow = np.clip((t - 0.06) / 0.3, 0.0, 1.0) * np.clip((1.45 - t) / 1.0, 0.0, 1.0)
    burn = lowpass(saw(np.full(t.size, 58.3), harmonics=14) + saw(np.full(t.size, 61.7), harmonics=14), 260.0 + 1500.0 * glow) * glow * 0.5
    return finish(room(np.tanh(total * 1.2 + burn), size=1.5, mix=0.3, tail=0.4))


def lair_eyes():
    """Brughiera, dentro gli occhi del boss: tutto corre in avanti e si tronca, un attimo prima del duello."""
    t = seconds(0.78)
    rush = np.clip(t / 0.74, 0.0, 1.0) ** 2.4 * np.clip((0.775 - t) / 0.02, 0.0, 1.0)
    air = bandpass(noise(t.size, 993), 200.0 + 900.0 * rush, 1200.0 + 6000.0 * rush)
    tone = saw(glide(t, 55.0, 165.0), harmonics=12) + saw(glide(t, 58.0, 174.0), harmonics=12)
    return finish(np.tanh((air * 1.2 + lowpass(tone, 300.0 + 2400.0 * rush) * 0.7) * rush * 1.8), fade=0.004)


def lair_dark():
    """Brughiera, il boss entra nella tana: la mano copre la luna. L'aria viene risucchiata e tutto
    scivola giù, finché resta una nota che si sente più nella pancia che nelle orecchie."""
    t = seconds(3.2)
    away = np.clip(t / 1.5, 0.0, 1.0)
    air = bandpass(noise(t.size, 1001), 120.0, 2600.0 * (1.0 - away) ** 1.6 + 260.0) * np.interp(t, [0.0, 0.5, 1.4, 1.6], [0.0, 0.8, 0.35, 0.0])
    drop = np.tanh(1.8 * sine(glide(t, 92.0, 36.0))) * np.interp(t, [0.0, 0.35, 1.6, 3.2], [0.0, 0.7, 0.85, 0.0])
    beat = lowpass(saw(np.full(t.size, 41.2), harmonics=18) + saw(np.full(t.size, 43.7), harmonics=18), 240.0) * np.interp(t, [0.0, 1.0, 1.8, 3.2], [0.0, 0.15, 0.35, 0.0])
    return finish(room(air + drop + beat, size=1.8, mix=0.25, tail=0.5), fade=0.2)


def lair_heart():
    """Brughiera, il boss entra nella tana: nel silenzio, un cuore. Due colpi vicini, da dentro."""
    total = np.zeros(int(seconds(1.1).size))
    for at, loud, low in ((0.02, 1.0, 40.0), (0.30, 0.72, 46.0)):
        part = seconds(0.6)
        thump = sine(glide(part, 78.0, low)) * envelope(part, 0.008, 0.15) + np.tanh(2.0 * sine(glide(part, 124.0, 64.0))) * envelope(part, 0.006, 0.05) * 0.45
        total = total + place(1.1, thump + lowpass(noise(part.size, 1002), 380.0) * envelope(part, 0.003, 0.03) * 0.5, at) * loud
    return finish(room(total, size=0.7, mix=0.14, tail=0.3))


def lair_moon():
    """Brughiera, il boss entra nella tana: la luna torna e lui è lì. Un colpo largo e un coro
    bassissimo che non risolve: tre note che si danno fastidio."""
    t = seconds(4.4)
    hit = np.tanh(2.2 * sine(glide(t, 88.0, 33.0))) * envelope(t, 0.004, 0.7)
    swell_up = np.interp(t, [0.0, 0.12, 1.2, 4.3], [0.0, 0.7, 1.0, 0.0])
    voices = np.zeros(t.size)
    for freq, loud in ((55.0, 1.0), (58.3, 0.75), (82.4, 0.7), (110.0, 0.5), (116.5, 0.45), (164.8, 0.22)):
        shake = 1.0 + 0.004 * np.sin(2 * np.pi * (4.3 + freq * 0.004) * t + freq)
        voices = voices + saw(freq * shake, harmonics=16) * loud
    choir = bandpass(voices, 90.0, 900.0) * swell_up * 0.32
    return finish(room(np.tanh(hit * 1.2 + choir), size=2.4, mix=0.38, tail=1.0), fade=0.3)


def lair_fall():
    """Brughiera, il boss entra nella tana: la mano cala su chi guarda. L'aria si gonfia, sempre più
    vicina, e si tronca di netto."""
    t = seconds(1.15)
    rush = np.clip(t / 1.12, 0.0, 1.0) ** 2.6 * np.clip((1.145 - t) / 0.012, 0.0, 1.0)
    air = bandpass(noise(t.size, 1003), 90.0 + 260.0 * rush, 700.0 + 5200.0 * rush)
    flutter = 0.7 + 0.3 * np.sin(2 * np.pi * (9.0 + 14.0 * rush) * t)
    scream = bandpass(saw(glide(t, 220.0, 392.0), harmonics=12) + saw(glide(t, 233.0, 415.0), harmonics=12), 400.0, 2600.0) * 0.28
    low = sine(glide(t, 40.0, 95.0)) * 0.7
    return finish(np.tanh((air * flutter * 1.3 + scream + low) * rush * 2.0), fade=0.003)


def lair_crush():
    """Brughiera, il boss entra nella tana: la mano si schianta dov'era il domatore. Prima lo schiocco,
    poi il fondo della terra, poi le pietre che ricadono a lungo."""
    t = seconds(3.6)
    snap_ = bandpass(noise(t.size, 1004), 900.0, 9000.0) * envelope(t, 0.0004, 0.022)
    thud = sine(glide(t, 118.0, 24.0)) * envelope(t, 0.001, 0.62)
    body = np.tanh(4.0 * sine(glide(t, 230.0, 46.0))) * envelope(t, 0.001, 0.16)
    bone = np.tanh(3.0 * triangle(glide(t, 420.0, 130.0))) * envelope(t, 0.0008, 0.045)
    dirt = lowpass(noise(t.size, 1005), glide(t, 5200.0, 150.0)) * envelope(t, 0.002, 0.42)
    mix = np.tanh((thud * 2.0 + body * 1.1 + snap_ * 1.0 + bone * 0.6) * 1.8) + dirt * 0.85
    return finish(room(mix + rocks(t, 34, 1006, start_at=0.12) * 0.5, size=2.2, mix=0.3, tail=1.0))


def lair_dodge():
    """Brughiera, il boss entra nella tana: il domatore si butta di lato. Il cappotto che frusta l'aria
    e la suola che striscia sulla terra."""
    t = seconds(0.75)
    whip = bandpass(noise(t.size, 1007), 300.0, 3600.0) * np.interp(t, [0.0, 0.05, 0.13, 0.26], [0.0, 1.0, 0.45, 0.0])
    skid = bandpass(noise(t.size, 1008), 180.0, 1500.0) * np.interp(t, [0.0, 0.2, 0.28, 0.7], [0.0, 0.0, 0.7, 0.0]) * (0.75 + 0.25 * np.sin(2 * np.pi * 31.0 * t))
    return finish(whip + skid)


def padrone_dark():
    """Il Padrone entra nella tana: la luna si spegne. Uno scatto secco, come un interruttore enorme, e l'aria che manca."""
    t = seconds(1.0)
    click = bandpass(noise(t.size, 1101), 700.0, 5200.0) * envelope(t, 0.0004, 0.010)
    drop = np.tanh(2.0 * sine(glide(t, 74.0, 29.0))) * envelope(t, 0.002, 0.26)
    air = bandpass(noise(t.size, 1102), 90.0, glide(t, 1400.0, 160.0)) * envelope(t, 0.004, 0.12) * 0.5
    return finish(room(click * 0.45 + drop + air, size=2.2, mix=0.3, tail=0.8), fade=0.1)


def padrone_bark():
    """Il Padrone abbaia: un cane enorme, e dentro la stessa gola un uomo che urla. Parte di schianto, sale un attimo e crolla; sotto la
    botta d'aria che ti arriva nel petto, e in coda il rantolo che gli resta in gola."""
    t = seconds(0.95)
    shape = np.interp(t, [0.0, 0.012, 0.09, 0.20, 0.34, 0.95], [0.0, 1.0, 0.95, 0.55, 0.12, 0.0])
    rough = 1.0 + 0.09 * np.sin(2 * np.pi * 71.0 * t) + 0.05 * np.sin(2 * np.pi * 113.0 * t)
    pitch = np.interp(t, [0.0, 0.035, 0.11, 0.30, 0.95], [165.0, 252.0, 205.0, 92.0, 70.0]) * rough
    dog = np.tanh(2.6 * (saw(pitch) + 0.8 * saw(pitch * 0.502) + 0.5 * saw(pitch * 1.021)))
    muzzle = bandpass(dog, 260.0, np.interp(t, [0.0, 0.07, 0.30, 0.95], [1500.0, 2900.0, 900.0, 500.0]))
    voice = np.interp(t, [0.0, 0.05, 0.16, 0.34, 0.95], [310.0, 418.0, 372.0, 190.0, 150.0]) * (1.0 + 0.02 * np.sin(2 * np.pi * 34.0 * t))
    man = bandpass(saw(voice, harmonics=16), 620.0, 1250.0) + 0.6 * bandpass(saw(voice * 1.012, harmonics=16), 2300.0, 3100.0)
    air = bandpass(noise(t.size, 1131), 380.0, glide(t, 6800.0, 900.0)) * envelope(t, 0.003, 0.11)
    chest = np.tanh(2.2 * sine(glide(t, 128.0, 41.0))) * envelope(t, 0.003, 0.15)
    rattle = bandpass(saw(np.full(t.size, 63.0) * rough), 140.0, 760.0) * np.clip(np.sin(2 * np.pi * 19.0 * t), 0.0, 1.0) * np.interp(t, [0.0, 0.22, 0.34, 0.80], [0.0, 0.0, 0.5, 0.0])
    return finish(room(np.tanh((muzzle * 1.25 + man * 0.62 + air * 0.55) * 1.7) * shape + chest * 0.95 + rattle * 0.45, size=2.0, mix=0.3, tail=0.8), fade=0.12)


def leash_grab():
    """Due dita si chiudono su una sciarpa e la sfilano piano: stoffa che striscia, poi si tende con uno scricchiolio."""
    t = seconds(0.7)
    slide = bandpass(noise(t.size, 1207), 900.0, glide(t, 2600.0, 5200.0)) * np.interp(t, [0.0, 0.05, 0.30, 0.42, 0.7], [0.0, 0.8, 0.5, 0.1, 0.0])
    grain = np.clip(np.sin(2 * np.pi * np.cumsum(np.interp(t, [0.0, 0.34, 0.6], [38.0, 70.0, 120.0])) / RATE), 0.0, 1.0) ** 6
    creak = bandpass(noise(t.size, 1213), 420.0, 1500.0) * grain * np.interp(t, [0.0, 0.26, 0.36, 0.6, 0.7], [0.0, 0.0, 1.0, 0.25, 0.0])
    return finish(room(slide * 0.7 + creak * 1.1, size=1.2, mix=0.2, tail=0.4), fade=0.08)


def leash_yank():
    """Uno strattone: la stoffa schiocca tesa come una vela, sotto un tonfo sordo, e i piedi che scavano nella terra."""
    t = seconds(0.9)
    snap = bandpass(noise(t.size, 1217), 700.0, glide(t, 7200.0, 1300.0)) * envelope(t, 0.002, 0.055)
    hum = np.tanh(2.0 * sine(glide(t, 210.0, 88.0))) * envelope(t, 0.003, 0.10)
    thud = np.tanh(2.2 * sine(glide(t, 112.0, 40.0))) * envelope(t, 0.003, 0.14)
    dirt = bandpass(noise(t.size, 1223), 180.0, 1400.0) * np.clip(noise(t.size, 1229), 0.0, 1.0) * np.interp(t, [0.0, 0.05, 0.12, 0.42, 0.9], [0.0, 0.2, 0.9, 0.3, 0.0])
    return finish(room(snap * 1.2 + hum * 0.5 + thud * 0.9 + dirt * 0.8, size=1.8, mix=0.25, tail=0.6), fade=0.1)


def padrone_light():
    """Il Padrone entra nella tana: la luna si riaccende, e lui è più vicino. Un archetto storto e lontano, brevissimo."""
    t = seconds(1.6)
    out = np.interp(t, [0.0, 0.02, 0.35, 1.5], [0.0, 1.0, 0.45, 0.0])
    bow = np.zeros(t.size)
    for freq, loud in ((233.1, 1.0), (247.4, 0.9), (349.2, 0.35), (369.9, 0.3)):
        bow += saw(freq * (1.0 + 0.006 * np.sin(2 * np.pi * 5.3 * t + freq)), harmonics=14) * loud
    low = sine(np.full(t.size, 43.6)) * 0.8
    return finish(room(bandpass(bow, 300.0, 2300.0) * out * 0.4 + low * out, size=2.4, mix=0.45, tail=1.0), fade=0.2)


def padrone_sniff():
    """Il Padrone annusa il domatore: tre annusate svelte, due, una lunga. Aria bagnata in un muso lungo. I tempi sono quelli di sniffing()
    in padrone_lair.py, contati da 5,2."""
    total = np.zeros(int(seconds(3.0).size))
    for at, long_, loud in ((0.03, 0.17, 0.7), (0.33, 0.17, 0.85), (0.58, 0.20, 1.0), (1.28, 0.15, 0.7), (1.50, 0.18, 0.8), (1.92, 0.55, 1.0)):
        part = seconds(long_ + 0.05)
        pull = np.sin(np.pi * np.clip(part / long_, 0.0, 1.0)) ** 0.7
        air = bandpass(noise(part.size, 1110 + int(at * 100)), 420.0, glide(part, 1500.0, 3900.0))
        wet = 0.7 + 0.3 * np.sin(2 * np.pi * 47.0 * part)
        nose = bandpass(noise(part.size, 1150 + int(at * 100)), 250.0, 520.0) * 0.9
        total = total + place(3.0, (air + nose) * wet * pull, at) * loud
    return finish(room(total, size=0.8, mix=0.16, tail=0.3))


def padrone_breath():
    """Il Padrone è a un palmo: un respiro lento dal naso, e sotto un gemito di cane che non esce."""
    t = seconds(3.2)
    pull = np.interp(t, [0.0, 0.8, 1.2, 1.5, 2.2, 3.1], [0.0, 0.8, 0.0, 0.0, 1.0, 0.0])
    air = bandpass(noise(t.size, 1121), 200.0, np.where(t < 1.35, 2100.0, 1000.0))
    whine = bandpass(saw(glide(t, 410.0, 330.0) * (1.0 + 0.012 * np.sin(2 * np.pi * 6.1 * t)), harmonics=8), 350.0, 1300.0) * np.clip((t - 1.5) / 0.5, 0.0, 1.0) * pull * 0.16
    under = sine(np.full(t.size, 46.2)) * np.interp(t, [0.0, 0.6, 2.7, 3.2], [0.0, 0.35, 0.35, 0.0])
    return finish(room(air * pull * (0.8 + 0.2 * np.sin(2 * np.pi * 27.0 * t)) + whine + under, size=1.1, mix=0.2, tail=0.4), fade=0.2)


def padrone_drone():
    """Il Padrone: gli occhi sono accesi e non succede niente. Due note bassissime che si danno fastidio, e salgono appena."""
    t = seconds(3.6)
    swell_up = np.interp(t, [0.0, 1.6, 2.9, 3.55], [0.0, 0.8, 1.0, 0.0])
    tone = saw(glide(t, 38.9, 41.2), harmonics=16) + saw(glide(t, 41.2, 43.9), harmonics=16) + 0.5 * saw(glide(t, 77.8, 87.3), harmonics=10)
    return finish(room(np.tanh(lowpass(tone, 240.0 + 460.0 * swell_up) * swell_up * 1.2), size=1.9, mix=0.3, tail=0.6), fade=0.15)


def padrone_creak():
    """Il Padrone si muove: niente passi, solo ossa lunghe e cuoio vecchio che si piegano piano."""
    t = seconds(2.2)
    going = np.clip(np.minimum(t / 0.3, (2.1 - t) / 0.7), 0.0, 1.0)
    grip = np.clip(np.sin(2 * np.pi * np.cumsum(glide(t, 17.0, 6.0)) / RATE), 0.0, 1.0) ** 5
    creak = bandpass(saw(glide(t, 96.0, 63.0)) + 0.7 * saw(glide(t, 143.0, 101.0)), 380.0, 1900.0) * grip * going
    total = creak * 0.8
    for at, freq in ((0.42, 260.0), (0.95, 190.0), (1.12, 310.0)):
        part = seconds(0.35)
        total = total + place(2.2, bandpass(noise(part.size, 1130 + int(freq)), freq * 2.0, freq * 12.0) * envelope(part, 0.0008, 0.013), at) * 0.6
    return finish(room(total, size=1.3, mix=0.28, tail=0.6), fade=0.2)


def padrone_parry():
    """Un mostro della squadra prende la mano del Padrone a mezz'aria: osso contro osso, e la mano che parte di lato."""
    t = seconds(0.9)
    crack = bandpass(noise(t.size, 1141), 900.0, 8200.0) * envelope(t, 0.0004, 0.018)
    bone = np.tanh(3.2 * triangle(glide(t, 620.0, 170.0))) * envelope(t, 0.0006, 0.05)
    thud = sine(glide(t, 150.0, 58.0)) * envelope(t, 0.001, 0.15)
    whoosh = bandpass(noise(t.size, 1142), 200.0, 2600.0) * np.interp(t, [0.0, 0.06, 0.16, 0.42], [0.0, 0.2, 0.7, 0.0])
    return finish(room(np.tanh((crack + bone * 0.8 + thud * 1.3) * 1.5) + whoosh * 0.5, size=1.2, mix=0.22, tail=0.4))


def padrone_name():
    """Il Padrone, il nome: la luna torna un'ultima volta. Un colpo largo e una voce sola, bassa, che non chiude mai."""
    t = seconds(4.4)
    hit = np.tanh(2.4 * sine(glide(t, 80.0, 27.0))) * envelope(t, 0.003, 0.85)
    swell_up = np.interp(t, [0.0, 0.3, 1.4, 4.3], [0.0, 0.5, 1.0, 0.0])
    voices = np.zeros(t.size)
    for freq, loud in ((58.3, 1.0), (61.7, 0.8), (87.3, 0.6), (116.5, 0.45), (123.5, 0.4), (174.6, 0.16)):
        voices += saw(freq * (1.0 + 0.005 * np.sin(2 * np.pi * (3.9 + freq * 0.005) * t + freq)), harmonics=16) * loud
    return finish(room(np.tanh(hit * 1.3 + bandpass(voices, 80.0, 760.0) * swell_up * 0.34), size=2.5, mix=0.4, tail=1.0), fade=0.3)


SOUNDS = {
    "padrone_dark": padrone_dark,
    "padrone_bark": padrone_bark,
    "padrone_light": padrone_light,
    "leash_grab": leash_grab,
    "leash_yank": leash_yank,
    "padrone_sniff": padrone_sniff,
    "padrone_breath": padrone_breath,
    "padrone_drone": padrone_drone,
    "padrone_creak": padrone_creak,
    "padrone_parry": padrone_parry,
    "padrone_name": padrone_name,
    "lair_dark": lair_dark,
    "lair_heart": lair_heart,
    "lair_moon": lair_moon,
    "lair_fall": lair_fall,
    "lair_crush": lair_crush,
    "lair_dodge": lair_dodge,
    "lair_stir": lair_stir,
    "lair_eyes": lair_eyes,
    "lair_rise": lair_rise,
    "lair_breath": lair_breath,
    "lair_order": lair_order,
    "lair_slam": lair_slam,
    "lair_wind": lair_wind,
    "lair_snatch": lair_snatch,
    "lair_hand": lair_hand,
    "lair_plant": lair_plant,
    "altar_rise": altar_rise,
    "star_fall": star_fall,
    "star_land": star_land,
    "wisp_light": wisp_light,
    "wisp_eyes": wisp_eyes,
    "relic_shown": relic_shown,
    "bard_melt": bard_melt,
    "bard_close": bard_close,
    "bard_fall": bard_fall,
    "bard_hoof": bard_hoof,
    "lantern_shut": lantern_shut,
    "moor_fire": moor_fire,
    "bell_toll": bell_toll,
    "thunder_far": thunder_far,
    "storm_rain": storm_rain,
    "hub_fall": hub_fall,
    "monster_swap": monster_swap,
    "duel_ring": duel_ring,
    "duel_parry": duel_parry,
    "duel_roar": duel_roar,
    "duel_growl": duel_growl,
    "duel_stomp": duel_stomp,
    "duel_dodge": duel_dodge,
    "duel_alarm": duel_alarm,
    "duel_heart": duel_heart,
    "link_run": link_run,
    "link_snap": link_snap,
    "focus_open": focus_open,
    "focus_close": focus_close,
    "technique_queued": technique_queued,
    "technique_unqueued": technique_unqueued,
    "cut_in": cut_in,
    "menu_move": menu_move,
    "menu_switch": menu_switch,
    "menu_select": menu_select,
    "menu_back": menu_back,
    "announce": announce,
    "burst_finale": burst_finale,
    "knockdown": knockdown,
    "all_out_ready": all_out_ready,
    "all_out_gather": all_out_gather,
    "all_out_hit": all_out_hit,
    "attack_fire": attack_fire,
    "technique_fire": technique_fire,
    "attack_water": attack_water,
    "technique_water": technique_water,
    "attack_earth": attack_earth,
    "technique_earth": technique_earth,
    "attack_nature": attack_nature,
    "technique_nature": technique_nature,
    "attack_air": attack_air,
    "technique_air": technique_air,
    "attack_lightning": attack_lightning,
    "technique_lightning": technique_lightning,
    "attack_metal": attack_metal,
    "technique_metal": technique_metal,
    "attack_corruption": attack_corruption,
    "technique_corruption": technique_corruption,
    "attack_neutral": attack_neutral,
    "hit": hit,
    "hit_weak": hit_weak,
    "reaction": reaction,
    "ui_select": ui_select,
    "ui_deselect": ui_deselect,
    "ui_refuse": ui_refuse,
    "run_start": run_start,
    "level_up": level_up,
    "cards_dealt": cards_dealt,
    "card_chosen": card_chosen,
    "reroll": reroll,
    "evolution_start": evolution_start,
    "evolution_done": evolution_done,
    "evolve_glow": evolve_glow,
    "return_beat_1": lambda: return_beat(0),
    "return_beat_2": lambda: return_beat(1),
    "return_growl": return_growl,
    "return_shed": return_shed,
    "return_wake": return_wake,
    **{f"evolve_note_{k + 1}": (lambda k=k: evolve_note(k)) for k in range(len(EVOLVE_NOTES))},
    "evolve_bloom": evolve_bloom,
    "evolve_name": evolve_name,
    "pact_tear": pact_tear,
    "item_pickup": item_pickup,
    "monster_level_up": monster_level_up,
    "enemy_die": enemy_die,
    "tamer_hurt": tamer_hurt,
    "tamer_down": tamer_down,
    "elite_warning": elite_warning,
    "elite_impact": elite_impact,
    "elite_knockdown": elite_knockdown,
    "monster_hurt": monster_hurt,
    "monster_down": monster_down,
    "monster_revived": monster_revived,
}


# ---------------------------------------------------------------------------
# Scrittura


def write_wav(path, x):
    data = np.clip(x, -1.0, 1.0)
    pcm = (data * 32767.0).astype("<i2")
    with wave.open(path, "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(pcm.tobytes())


def write_preview(path, name, x):
    """Un'immagine per guardare il suono: in alto la forma d'onda, sotto lo
    spettrogramma (frequenze basse in basso, scala logaritmica)."""
    from PIL import Image, ImageDraw

    width, wave_h, spec_h = 800, 120, 300
    img = Image.new("RGB", (width, wave_h + spec_h + 20), (16, 18, 28))
    draw = ImageDraw.Draw(img)
    draw.text((6, 2), f"{name}  {x.size / RATE:.2f} s", fill=(220, 220, 230))
    # Forma d'onda: minimo e massimo per colonna.
    cols = np.array_split(x, width)
    mid = 20 + wave_h // 2
    for i, c in enumerate(cols):
        if c.size:
            draw.line([(i, mid - c.max() * wave_h / 2), (i, mid - c.min() * wave_h / 2)], fill=(120, 200, 255))
    # Spettrogramma.
    win = 1024
    hop = max(1, (x.size - win) // width)
    window = np.hanning(win)
    freqs = np.fft.rfftfreq(win, 1.0 / RATE)
    rows = np.geomspace(40.0, RATE / 2, spec_h)
    idx = np.clip(np.searchsorted(freqs, rows), 0, freqs.size - 1)
    spec = np.zeros((spec_h, width))
    for i in range(width):
        s = i * hop
        frame = x[s : s + win]
        if frame.size < win:
            frame = np.pad(frame, (0, win - frame.size))
        mag = np.abs(np.fft.rfft(frame * window))
        spec[:, i] = mag[idx]
    db = 20 * np.log10(spec + 1e-6)
    db = np.clip((db - db.max() + 70) / 70, 0, 1)
    rgb = np.stack([db ** 0.7 * 255, db ** 1.5 * 200, (1 - db) * 60 + db * 80], axis=-1).astype(np.uint8)
    img.paste(Image.fromarray(rgb[::-1]), (0, 20 + wave_h))
    img.save(path)


def main(argv):
    parser = argparse.ArgumentParser(description="Forno dei suoni")
    parser.add_argument("names", nargs="*", help="solo questi suoni")
    parser.add_argument("--preview", metavar="DIR", help="immagini di controllo in DIR")
    parser.add_argument("--list", action="store_true", help="elenca i suoni")
    args = parser.parse_args(argv)
    if args.list:
        for name, fn in SOUNDS.items():
            print(f"{name}: {fn.__doc__.strip().splitlines()[0]}")
        return 0
    names = args.names or list(SOUNDS)
    unknown = [n for n in names if n not in SOUNDS]
    if unknown:
        print("Suoni sconosciuti:", ", ".join(unknown))
        return 1
    os.makedirs(OUT_DIR, exist_ok=True)
    if args.preview:
        os.makedirs(args.preview, exist_ok=True)
    for name in names:
        x = SOUNDS[name]()
        write_wav(os.path.join(OUT_DIR, name + ".wav"), x)
        if args.preview:
            write_preview(os.path.join(args.preview, name + ".png"), name, x)
        print(f"{name}: {x.size / RATE:.2f} s")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
