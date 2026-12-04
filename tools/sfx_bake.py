#!/usr/bin/env python3
"""Il forno dei suoni: sintetizza gli effetti sonori del Focus e della raffica
(chiesti da Davide il 2026-12-04 per dare pathos alla scena) e li salva come
WAV in audio/sfx/baked/. Sono suoni originali fatti dal codice: nessuna
licenza. Sono pensati per funzionare, non per essere bellissimi: i suoni
scaricati (audio/sfx/cc0/) li possono sostituire, si sceglie in
data/config/sfx.tres.

Uso:  python3 tools/sfx_bake.py            (rifà tutti i suoni)
      python3 tools/sfx_bake.py --check    (scrive durata e volume di ognuno)
"""
import argparse
import math
import os
import wave

import numpy as np

RATE = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "audio", "sfx", "baked")
RNG = np.random.default_rng(7)


# --- Strumenti ----------------------------------------------------------------

def t_axis(seconds):
    return np.arange(int(RATE * seconds)) / RATE


def env(n, attack, release, curve=3.0):
    """Inviluppo: sale in "attack" secondi e scende fino alla fine (curva esponenziale)."""
    t = np.arange(n) / RATE
    a = np.clip(t / max(attack, 1e-4), 0.0, 1.0)
    total = n / RATE
    r = np.clip((total - t) / max(release, 1e-4), 0.0, 1.0) ** curve
    return a * r


def decay(n, seconds):
    t = np.arange(n) / RATE
    return np.exp(-t / max(seconds, 1e-4))


def sweep_sine(f0, f1, seconds, shape=1.0):
    """Sinusoide la cui frequenza va da f0 a f1 (shape > 1: scende/sale prima piano)."""
    t = t_axis(seconds)
    share = (t / seconds) ** shape
    freq = f0 + (f1 - f0) * share
    phase = 2 * np.pi * np.cumsum(freq) / RATE
    return np.sin(phase)


def noise(seconds):
    return RNG.uniform(-1.0, 1.0, int(RATE * seconds))


def lowpass(x, cutoff):
    """Filtro passa-basso a un polo; cutoff può essere un numero o una curva."""
    cut = np.broadcast_to(np.asarray(cutoff, dtype=float), x.shape)
    alpha = 1.0 - np.exp(-2 * np.pi * cut / RATE)
    y = np.empty_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc += alpha[i] * (x[i] - acc)
        y[i] = acc
    return y


def highpass(x, cutoff):
    return x - lowpass(x, cutoff)


def bell(freq, seconds, ratio=1.4, index=2.0):
    """Campana FM: portante e modulante, con il timbro che si spegne."""
    t = t_axis(seconds)
    d = decay(len(t), seconds / 4)
    mod = np.sin(2 * np.pi * freq * ratio * t) * index * d
    return np.sin(2 * np.pi * freq * t + mod) * d


def saw(freq, seconds):
    t = t_axis(seconds)
    return 2.0 * ((t * freq) % 1.0) - 1.0


def echo(x, delay, feedback, repeats=4):
    """Un'eco semplice: copie ritardate sempre più piano."""
    out = np.concatenate([x, np.zeros(int(RATE * delay * repeats))])
    for k in range(1, repeats + 1):
        shift = int(RATE * delay * k)
        out[shift:shift + len(x)] += x * feedback ** k
    return out


def mix(*parts):
    n = max(len(p) for p in parts)
    out = np.zeros(n)
    for p in parts:
        out[:len(p)] += p
    return out


def normalize(x, peak=0.85):
    top = np.max(np.abs(x))
    return x if top == 0 else x / top * peak


def save(name, x):
    os.makedirs(OUT, exist_ok=True)
    data = (np.clip(x, -1.0, 1.0) * 32767).astype(np.int16)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(data.tobytes())


# --- I suoni ------------------------------------------------------------------

def time_stop():
    """Il tempo si ferma: un risucchio che sale e si interrompe, un tonfo che
    scende e un luccichio sospeso."""
    n = noise(0.55)
    rise = lowpass(n, np.linspace(200, 6000, len(n)) ** 1.0) * np.linspace(0, 1, len(n)) ** 2
    drop = sweep_sine(220, 55, 0.9, 0.6) * decay(int(RATE * 0.9), 0.35) * 0.9
    shimmer = mix(bell(1568, 1.0, 2.01, 1.2), bell(2093, 1.0, 1.5, 0.8)) * 0.25
    return normalize(mix(rise * 0.8, np.concatenate([np.zeros(int(RATE * 0.5)), drop]), np.concatenate([np.zeros(int(RATE * 0.5)), shimmer])))


def time_resume():
    """Il tempo riparte: un soffio che sale."""
    n = noise(0.45)
    return normalize(lowpass(n, np.linspace(300, 5000, len(n))) * env(len(n), 0.3, 0.12, 1.5), 0.6)


def menu_move():
    t = t_axis(0.05)
    return normalize(np.sin(2 * np.pi * 1700 * t) * decay(len(t), 0.012), 0.35)


def menu_select():
    a = bell(880, 0.12, 2.0, 0.5)
    b = bell(1320, 0.2, 2.0, 0.5)
    return normalize(mix(a, np.concatenate([np.zeros(int(RATE * 0.06)), b])), 0.5)


def menu_back():
    a = bell(660, 0.1, 2.0, 0.4)
    b = bell(440, 0.18, 2.0, 0.4)
    return normalize(mix(a, np.concatenate([np.zeros(int(RATE * 0.06)), b])), 0.45)


def queue_confirm():
    """Una tecnica in coda: accordo di campane che sale."""
    notes = [784, 988, 1175]
    parts = [np.concatenate([np.zeros(int(RATE * 0.04 * k)), bell(f, 0.6, 1.0, 1.5)]) for k, f in enumerate(notes)]
    return normalize(mix(*parts), 0.6)


def announce():
    """L'annuncio della raffica: un colpo di timpano e un accordo di ottoni."""
    seconds = 0.9
    chord = mix(*[saw(f, seconds) for f in (220.0, 277.18, 329.63, 440.0)])
    brass = lowpass(chord, np.linspace(3500, 900, len(chord))) * env(len(chord), 0.03, 0.6, 2.0)
    timpani = sweep_sine(110, 70, 0.6, 0.5) * decay(int(RATE * 0.6), 0.18)
    return normalize(mix(brass * 0.6, timpani))


def cut_in():
    """Il cut-in di un mostro: una sciabolata d'aria."""
    n = noise(0.35)
    center = np.concatenate([np.linspace(800, 4500, len(n) // 2), np.linspace(4500, 1500, len(n) - len(n) // 2)])
    body = highpass(lowpass(n, center), 300)
    return normalize(body * env(len(n), 0.12, 0.2, 2.0), 0.7)


def impact():
    """Un colpo della raffica: tonfo basso e schiocco."""
    thump = sweep_sine(110, 40, 0.4, 0.5) * decay(int(RATE * 0.4), 0.12)
    crack = highpass(noise(0.06), 2500) * decay(int(RATE * 0.06), 0.015)
    grit = lowpass(noise(0.3), 1200) * decay(int(RATE * 0.3), 0.08) * 0.5
    return normalize(mix(thump, crack * 0.8, grit))


def knockdown():
    """Nemici a terra: un rintocco brillante."""
    return normalize(mix(bell(1975, 0.6, 2.76, 2.5), bell(2637, 0.5, 1.5, 1.0) * 0.6), 0.5)


def reaction():
    """Una reazione tra elementi: un arpeggio che luccica."""
    notes = [1047, 1319, 1568, 2093]
    parts = [np.concatenate([np.zeros(int(RATE * 0.05 * k)), bell(f, 0.4, 3.0, 1.0)]) for k, f in enumerate(notes)]
    return normalize(mix(*parts), 0.5)


def finale():
    """Il colpo finale: un boato con un'eco lunga."""
    boom = sweep_sine(80, 28, 1.4, 0.4) * decay(int(RATE * 1.4), 0.45)
    rumble = lowpass(noise(1.4), 400) * decay(int(RATE * 1.4), 0.5)
    crack = highpass(noise(0.1), 1800) * decay(int(RATE * 0.1), 0.03)
    body = mix(boom, rumble * 0.8, crack * 0.6)
    return normalize(echo(body, 0.18, 0.35, 3))


SOUNDS = {
    "time_stop": time_stop,
    "time_resume": time_resume,
    "menu_move": menu_move,
    "menu_select": menu_select,
    "menu_back": menu_back,
    "queue_confirm": queue_confirm,
    "announce": announce,
    "cut_in": cut_in,
    "impact": impact,
    "knockdown": knockdown,
    "reaction": reaction,
    "finale": finale,
}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true", help="scrive durata e volume di ogni suono")
    args = parser.parse_args()
    for name, make in SOUNDS.items():
        x = make()
        save(name, x)
        if args.check:
            rms = math.sqrt(float(np.mean(x ** 2)))
            print("%-14s %.2f s  picco %.2f  medio %.3f" % (name, len(x) / RATE, float(np.max(np.abs(x))), rms))


if __name__ == "__main__":
    main()
