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


SOUNDS = {
    "focus_open": focus_open,
    "focus_close": focus_close,
    "technique_queued": technique_queued,
    "technique_unqueued": technique_unqueued,
    "cut_in": cut_in,
    "all_out_ready": all_out_ready,
    "all_out_gather": all_out_gather,
    "all_out_hit": all_out_hit,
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
