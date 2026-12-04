"""Musiche d'azione per la partita: proposte da far ascoltare a Davide.

Ogni proposta e' un giro di 16 battute diviso in tre strati che suonano
insieme e si possono accendere uno alla volta (nel gioco: la musica cresce con
la partita, deciso da Davide il 2026-12-04):
    strato 0  ritmo e basso
    strato 1  accompagnamento (archi, arpeggi, accordi)
    strato 2  melodia e piatti
Usa gli strumenti di tools/music_bake.py e tools/sfx_bake.py.

Uso:
    python3 tools/music_action.py --demo DIR          tutte le proposte
    python3 tools/music_action.py --demo DIR battle   solo quelle nominate
    python3 tools/music_action.py --list

--demo scrive in DIR, per ogni proposta, un ascolto: due giri, nel primo
solo lo strato 0 e dalla nona battuta anche l'1, nel secondo tutti e tre.
"""

import argparse
import os
import sys
import wave

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from music_bake import (MUSIC_PEAK, Track, additive, adsr, hz, note_time,  # noqa: E402
                        strings, vibrato)
from sfx_bake import RATE, bell, lowpass, noise, room, sine  # noqa: E402

LAYERS = 3


# ---------------------------------------------------------------------------
# Batteria e percussioni (ogni colpo si calcola una volta e si riusa)

_cache = {}


def cached(key, make):
    if key not in _cache:
        _cache[key] = make()
    return _cache[key]


def kick():
    def make():
        t = note_time(0.35)
        f = 45.0 + 110.0 * np.exp(-t * 25.0)
        return sine(f) * np.exp(-t / 0.13) + noise(t.size, 11) * np.exp(-t / 0.003) * 0.25
    return cached("kick", make)


def snare(variant=0):
    def make():
        t = note_time(0.3)
        n = noise(t.size, 20 + variant)
        n = lowpass(n, 7000.0) - lowpass(n, 180.0)
        tone = sine(190.0 * (1.0 + 0.3 * np.exp(-t * 30.0))) * np.exp(-t / 0.04)
        return n * np.exp(-t / 0.09) * 0.9 + tone * 0.5
    return cached(("snare", variant), make)


def hat(open_=False):
    def make():
        t = note_time(0.3 if open_ else 0.06)
        n = noise(t.size, 30 + int(open_))
        n = n - lowpass(n, 7000.0)
        return n * np.exp(-t / (0.12 if open_ else 0.014)) * 0.6
    return cached(("hat", open_), make)


def crash():
    def make():
        t = note_time(2.0)
        n = noise(t.size, 40)
        n = n - lowpass(n, 4000.0)
        ring = sum(np.sin(2 * np.pi * f * t) for f in (3150.0, 4410.0, 5390.0, 6720.0)) * 0.05
        return (n + ring) * np.exp(-t / 0.6) * np.minimum(t / 0.002, 1.0)
    return cached("crash", make)


def taiko(variant=0):
    def make():
        t = note_time(0.9)
        f = 48.0 + 60.0 * np.exp(-t * 12.0)
        skin = lowpass(noise(t.size, 50 + variant), 500.0) * np.exp(-t / 0.05)
        return sine(f) * np.exp(-t / 0.3) + skin * 0.7
    return cached(("taiko", variant), make)


def timpani(midi):
    def make():
        t = note_time(1.3)
        f = hz(midi) * (1.0 + 0.02 * np.exp(-t * 20.0))
        body = additive(f, t, [1.0, 0.5, 0.25, 0.1]) * np.exp(-t / 0.45)
        return body + lowpass(noise(t.size, 60), 800.0) * np.exp(-t / 0.02) * 0.4
    return cached(("timpani", midi), make)


def shaker(variant=0):
    def make():
        t = note_time(0.07)
        n = noise(t.size, 70 + variant)
        n = n - lowpass(n, 5000.0)
        return n * np.minimum(t / 0.008, 1.0) * np.exp(-t / 0.02) * 0.5
    return cached(("shaker", variant), make)


# ---------------------------------------------------------------------------
# Strumenti


def string_stac(midi, length, seed):
    """Archi staccati (note corte e decise), tre voci."""
    t = note_time(length + 0.08)
    out = np.zeros_like(t)
    for cents in (-6.0, 0.0, 5.0):
        out += additive(hz(midi) * 2 ** (cents / 1200.0), t, [1.0 / k for k in range(1, 11)])
    return out * adsr(t, 0.008, length, 0.06) / 3.0


def brass(midi, length, seed):
    """Ottoni: il suono si apre (piu' armoniche) appena la nota parte."""
    t = note_time(length + 0.15)
    out = np.zeros_like(t)
    bright = 1.5 + 7.0 * np.clip(t / 0.08, 0.0, 1.0)
    for cents in (-4.0, 4.0):
        f = hz(midi) * 2 ** (cents / 1200.0) * vibrato(t, 5.0, 0.004, 0.3)
        p = 2.0 * np.pi * np.cumsum(f) / RATE
        for k in range(1, 15):
            out += np.clip(bright - k + 1.0, 0.0, 1.0) / k * np.sin(k * p)
    return out * adsr(t, 0.03, length, 0.12) / 2.0


def synth_bass(midi, length):
    """Basso elettronico: si chiude subito dopo l'attacco, come un filtro."""
    t = note_time(length + 0.04)
    p = 2.0 * np.pi * hz(midi) * t
    bright = 1.5 + 12.0 * np.exp(-t / 0.07)
    out = np.sin(p) * 0.6
    for k in range(1, 17):
        out += np.exp(-(k - 1) / bright) / k * np.sin(k * p)
    return out * adsr(t, 0.004, length, 0.03)


def synth_pluck(midi):
    """Arpeggio elettronico: un pizzico quadrato che si spegne presto."""
    t = note_time(0.35)
    p = 2.0 * np.pi * hz(midi) * t
    bright = 1.0 + 9.0 * np.exp(-t / 0.05)
    out = np.zeros_like(t)
    for k in range(1, 16, 2):
        out += np.exp(-(k - 1) / bright) / k * np.sin(k * p)
    return out * np.minimum(t / 0.002, 1.0) * np.exp(-t / 0.12)


def synth_lead(midi, length):
    """Voce elettronica: due denti di sega appena stonati, vibrato."""
    t = note_time(length + 0.1)
    out = np.zeros_like(t)
    for cents in (-8.0, 8.0):
        f = hz(midi) * 2 ** (cents / 1200.0) * vibrato(t, 5.5, 0.006, 0.2)
        out += additive(f, t, [1.0 / k for k in range(1, 13)])
    return out * adsr(t, 0.01, length, 0.08) / 2.0


def guitar_power(root, length, palm):
    """Chitarra distorta finta: accordo di quinta, saturato. Smorzato (palm)
    = corto e cupo."""
    t = note_time(length + 0.06)
    harmonics = 8 if palm else 18
    x = np.zeros_like(t)
    for i, m in enumerate((root, root + 7, root + 12)):
        f = hz(m) * 2 ** ((i - 1) * 3.0 / 1200.0)
        x += additive(f, t, [1.0 / k for k in range(1, harmonics + 1)])
    x = np.tanh(x * 4.0)
    env = np.exp(-t / 0.08) if palm else adsr(t, 0.003, length, 0.05)
    return x * env * np.minimum(t / 0.002, 1.0)


def lead_guitar(midi, length):
    t = note_time(length + 0.12)
    f = hz(midi) * vibrato(t, 5.5, 0.012, 0.2)
    x = additive(f, t, [1.0 / k for k in range(1, 17)])
    return np.tanh(x * 3.0) * adsr(t, 0.01, length, 0.1)


def harp_fast(midi):
    t = note_time(1.0)
    out = np.zeros_like(t)
    for k in range(1, 9):
        out += abs(np.sin(np.pi * k * 0.18)) / k ** 1.3 * np.sin(2 * np.pi * hz(midi) * k * t) * np.exp(-t * k ** 0.8 / 0.6)
    return out * np.minimum(t / 0.003, 1.0) * np.clip((1.0 - t) / 0.1, 0.0, 1.0)


def glock(midi):
    t = note_time(1.2)
    return bell(hz(midi), t, 0.5, ((1.0, 1.0), (2.76, 0.2), (5.4, 0.06))) * np.minimum(t / 0.001, 1.0)


def melody_notes(bars_melody, bar, beat):
    """Da [[(nota, battiti), ...] per battuta] a (inizio s, nota, durata s)."""
    out = []
    for b, notes in enumerate(bars_melody):
        pos = b * bar
        for m, beats in notes:
            if m is not None:
                out.append((pos, m, beats * beat))
            pos += beats * beat
    return out


# ---------------------------------------------------------------------------
# Mixer a strati


class Song:
    def __init__(self, bpm, bars=16):
        self.beat = 60.0 / bpm
        self.bar = self.beat * 4
        self.loop_length = self.bar * bars
        self.total = self.loop_length + 4.0
        self.layers = [[] for _ in range(LAYERS)]

    def track(self, layer, pan, filter_hz=None, gain=1.0):
        """gain: volume della traccia intera (bilanciamento fra strumenti)."""
        tr = Track(self.total, pan)
        tr.filter_hz = filter_hz
        tr.gain = gain
        self.layers[layer].append(tr)
        return tr


def render_layers(song, reverb_mix=0.22):
    """Ogni strato in stereo, con riverbero e coda ripiegata sull'inizio;
    tutti con lo stesso guadagno (la somma arriva a MUSIC_PEAK)."""
    n = int(round(song.loop_length * RATE))
    stems = []
    for tracks in song.layers:
        left = np.zeros(int(song.total * RATE))
        right = np.zeros_like(left)
        for tr in tracks:
            data = (tr.data if tr.filter_hz is None else lowpass(tr.data, tr.filter_hz)) * tr.gain
            angle = (tr.pan + 1.0) * np.pi / 4.0
            left += data * np.cos(angle)
            right += data * np.sin(angle)
        chans = []
        for ch, size in ((left, 2.2), (right, 2.0)):
            wet = room(ch, size=size, mix=reverb_mix, tail=0.0)
            folded = wet[:n].copy()
            tail = wet[n:]
            while tail.size:
                k = min(n, tail.size)
                folded[:k] += tail[:k]
                tail = tail[k:]
            chans.append(folded)
        stems.append(np.stack(chans, axis=1))
    full = sum(stems)
    full -= full.mean(axis=0)
    gain = MUSIC_PEAK / np.max(np.abs(full))
    return [s * gain for s in stems]


# ---------------------------------------------------------------------------
# Le proposte


def battle():
    """Battaglia orchestrale: Re minore, 140 bpm. Archi bassi al galoppo,
    taiko e timpani; poi violini e ottoni a colpi; poi la melodia dei corni."""
    s = Song(140)
    beat, bar = s.beat, s.bar
    Dm, Bb, C, A, Gm = "Dm", "Bb", "C", "A", "Gm"
    chords = [Dm, Dm, Bb, C, Dm, Dm, Bb, A, Gm, Gm, Dm, Dm, Bb, C, A, A]
    triad = {Dm: (62, 65, 69), Bb: (62, 65, 70), C: (64, 67, 72), A: (61, 64, 69), Gm: (62, 67, 70)}
    root = {Dm: 38, Bb: 34, C: 36, A: 33, Gm: 31}
    melody = [
        [(74, 2), (69, 1), (74, 1)], [(77, 1.5), (76, 0.5), (74, 1), (69, 1)],
        [(70, 2), (77, 2)], [(76, 1), (72, 1), (79, 2)],
        [(81, 2), (77, 1), (74, 1)], [(76, 1), (77, 1), (74, 2)],
        [(74, 1), (77, 1), (82, 2)], [(81, 2), (76, 1), (73, 1)],
        [(79, 2), (74, 1), (79, 1)], [(82, 1.5), (81, 0.5), (79, 1), (74, 1)],
        [(77, 2), (81, 2)], [(74, 3), (None, 1)],
        [(77, 1), (79, 1), (81, 1), (82, 1)], [(84, 2), (79, 1), (76, 1)],
        [(81, 1), (79, 0.5), (77, 0.5), (76, 1), (73, 1)], [(69, 2), (None, 2)],
    ]
    low = s.track(0, -0.1, 2500.0, 0.47)
    drums = s.track(0, 0.0, None, 0.82)
    violins = s.track(1, 0.4, 4000.0, 1.4)
    stabs = s.track(1, -0.3, 3500.0)
    horns = s.track(2, 0.1, 4000.0)
    cym = s.track(2, 0.3)
    for b, ch in enumerate(chords):
        at = b * bar
        r = root[ch]
        for q in range(4):  # galoppo: croma e due semicrome, a ogni battito
            for off, length in ((0.0, 0.45), (0.5, 0.2), (0.75, 0.2)):
                t0 = at + (q + off) * beat
                low.add(string_stac(r + 12, length * beat, b), t0, 0.32)
                low.add(string_stac(r, length * beat, b), t0, 0.22)
        drums.add(timpani(r + 12), at, 0.5)
        for pos, g, v in ((0.0, 1.0, 0), (1.5, 0.6, 1), (2.0, 0.85, 0), (3.0, 0.7, 1), (3.5, 0.6, 1)):
            drums.add(taiko(v), at + pos * beat, 0.55 * g)
        ladder = [triad[ch][0] + 12, triad[ch][2], triad[ch][1] + 12, triad[ch][2]]
        for i in range(16):
            violins.add(string_stac(ladder[i % 4], beat * 0.2, b), at + i * beat / 4, 0.12)
        for pos in (0.0, 1.5):
            for m in triad[ch]:
                stabs.add(brass(m - 12, beat * 0.35, b), at + pos * beat, 0.2)
        if b in (0, 8):
            cym.add(crash(), at, 0.25)
        if b == 15:
            for i in range(16):  # rullante che porta al giro dopo
                cym.add(snare(i % 2), at + i * beat / 4, 0.1 + 0.25 * i / 16)
    for t0, m, length in melody_notes(melody, bar, beat):
        horns.add(brass(m - 12, length * 0.95, 1), t0, 0.33)
        horns.add(brass(m, length * 0.95, 2), t0, 0.16)
    return s


def adventure_fast():
    """Avventura veloce: Re maggiore, 132 bpm. Batteria leggera e basso
    pizzicato; poi arpa a semicrome e archi in levare; poi violino, flauto e
    glockenspiel sulla melodia."""
    s = Song(132)
    beat, bar = s.beat, s.bar
    D, A, Bm, G, Em, Fsm = "D", "A", "Bm", "G", "Em", "F#m"
    chords = [D, A, Bm, G, D, G, Em, A, G, A, Fsm, Bm, G, A, D, A]
    triad = {D: (62, 66, 69), A: (61, 64, 69), Bm: (62, 66, 71), G: (62, 67, 71), Em: (64, 67, 71), Fsm: (61, 66, 69)}
    root = {D: 38, A: 45, Bm: 35, G: 43, Em: 40, Fsm: 42}
    melody = [
        [(66, 0.5), (69, 0.5), (74, 1), (73, 0.5), (74, 0.5), (76, 1)],
        [(73, 1.5), (71, 0.5), (69, 2)],
        [(71, 0.5), (74, 0.5), (78, 1), (76, 0.5), (74, 0.5), (71, 1)],
        [(74, 1), (71, 1), (67, 2)],
        [(69, 0.5), (74, 0.5), (78, 1), (81, 1.5), (78, 0.5)],
        [(79, 1), (78, 0.5), (76, 0.5), (74, 2)],
        [(76, 0.5), (78, 0.5), (79, 1), (78, 0.5), (76, 0.5), (74, 1)],
        [(73, 1), (76, 1), (81, 2)],
        [(83, 1), (81, 0.5), (79, 0.5), (78, 1), (79, 1)],
        [(81, 1.5), (76, 0.5), (73, 2)],
        [(78, 0.5), (76, 0.5), (73, 1), (69, 1), (73, 1)],
        [(74, 1), (78, 1), (71, 2)],
        [(71, 0.5), (74, 0.5), (79, 1), (83, 1.5), (81, 0.5)],
        [(79, 1), (76, 1), (73, 2)],
        [(74, 1), (78, 0.5), (81, 0.5), (86, 2)],
        [(85, 1), (81, 1), (76, 1), (73, 1)],
    ]
    drums = s.track(0, 0.0, None, 1.36)
    shake = s.track(0, 0.45)
    pizz = s.track(0, -0.1, 2000.0, 0.74)
    harp_tr = s.track(1, -0.45)
    offbeat = s.track(1, 0.35, 3000.0, 1.46)
    lead = s.track(2, 0.15, 4500.0, 1.5)
    sparkle = s.track(2, -0.3, None, 0.8)
    for b, ch in enumerate(chords):
        at = b * bar
        r = root[ch]
        for q in range(4):
            drums.add(kick() if q % 2 == 0 else snare(q % 3), at + q * beat, 0.55 if q % 2 == 0 else 0.3)
        drums.add(kick(), at + 2.5 * beat, 0.35)
        for i in range(16):
            shake.add(shaker(i % 3), at + i * beat / 4, 0.5 if i % 2 else 0.8)
        for i in range(8):
            pizz.add(string_stac(r + (12 if i % 2 else 0), beat * 0.25, b), at + i * beat / 2, 0.35)
        ladder = [triad[ch][0], triad[ch][1], triad[ch][2], triad[ch][0] + 12]
        for i in range(16):
            step = (0, 1, 2, 3, 2, 1)[i % 6]
            harp_tr.add(harp_fast(ladder[step] + 12), at + i * beat / 4, 0.16)
        for q in range(4):
            for m in triad[ch]:
                offbeat.add(string_stac(m, beat * 0.3, b), at + (q + 0.5) * beat, 0.09)
        if b in (0, 8):
            sparkle.add(crash(), at, 0.2)
    for t0, m, length in melody_notes(melody, bar, beat):
        lead.add(strings(m, length * 0.85, 4)[: int((length + 0.3) * RATE)], t0, 0.3)
        lead.add(additive(hz(m + 12) * vibrato(note_time(length + 0.1), 5.0, 0.005), note_time(length + 0.1), [1.0, 0.2, 0.05]) * adsr(note_time(length + 0.1), 0.03, length * 0.9, 0.1), t0, 0.12)
        sparkle.add(glock(m + 12), t0, 0.12)
    return s


def synth_orchestra():
    """Orchestra e synth: La minore, 140 bpm. Cassa dritta, rullante e basso
    elettronico pulsante; poi arpeggio elettronico e archi; poi la melodia
    con ottoni e voce elettronica."""
    s = Song(140)
    beat, bar = s.beat, s.bar
    Am, F, C, G, E = "Am", "F", "C", "G", "E"
    chords = [Am, F, C, G, Am, F, G, E, Am, F, C, G, F, G, E, E]
    triad = {Am: (57, 60, 64), F: (57, 60, 65), C: (55, 60, 64), G: (55, 59, 62), E: (56, 59, 64)}
    root = {Am: 33, F: 41, C: 36, G: 43, E: 40}
    first = [
        [(69, 1), (72, 1), (76, 1.5), (74, 0.5)], [(72, 2), (69, 2)],
        [(67, 1), (72, 1), (76, 1), (79, 1)], [(77, 1.5), (76, 0.5), (74, 2)],
        [(76, 1), (81, 1), (79, 1), (76, 1)], [(77, 2), (72, 2)],
        [(74, 1), (79, 1), (77, 1), (74, 1)], [(76, 2), (68, 1), (71, 1)],
    ]
    melody = first + first[:4] + [
        [(81, 1), (79, 1), (77, 1), (72, 1)], [(74, 1), (76, 1), (77, 1), (79, 1)],
        [(80, 2), (76, 2)], [(76, 2), (None, 2)],
    ]
    drums = s.track(0, 0.0)
    hats = s.track(0, 0.35, None, 2.2)
    bass_tr = s.track(0, 0.0, 3000.0, 0.43)
    arp = s.track(1, -0.4, 5000.0, 1.3)
    pad = s.track(1, 0.3, 2500.0, 1.2)
    lead = s.track(2, 0.1, 5000.0, 1.45)
    cym = s.track(2, -0.2)
    for b, ch in enumerate(chords):
        at = b * bar
        r = root[ch]
        for q in range(4):
            drums.add(kick(), at + q * beat, 0.6)
            if q % 2:
                drums.add(snare(q), at + q * beat, 0.35)
            hats.add(hat(), at + (q + 0.5) * beat, 0.5)
            hats.add(hat(), at + (q + 0.25) * beat, 0.2)
            hats.add(hat(), at + (q + 0.75) * beat, 0.2)
        for i in range(8):
            bass_tr.add(synth_bass(r + (12 if i in (3, 7) else 0), beat * 0.42), at + i * beat / 2, 0.42)
        ladder = [triad[ch][0], triad[ch][1], triad[ch][2], triad[ch][0] + 12]
        for i in range(16):
            arp.add(synth_pluck(ladder[(0, 1, 2, 3, 2, 3, 1, 2)[i % 8]] + 12), at + i * beat / 4, 0.16)
        for m in triad[ch]:
            pad.add(strings(m, bar, b), at, 0.1)
        if b % 4 == 0:
            cym.add(crash(), at, 0.22)
        for q in range(4):
            cym.add(hat(True), at + (q + 0.5) * beat, 0.12)
    for t0, m, length in melody_notes(melody, bar, beat):
        lead.add(synth_lead(m, length * 0.92), t0, 0.16)
        lead.add(brass(m - 12, length * 0.92, 5), t0, 0.22)
    return s


def rock_symphonic():
    """Rock sinfonico: Mi minore, 150 bpm. Batteria rock, chitarre smorzate
    a crome e basso; poi accordi aperti e archi; poi la chitarra solista con
    il violino sulla melodia."""
    s = Song(150)
    beat, bar = s.beat, s.bar
    Em, C, D, B, Am = "Em", "C", "D", "B", "Am"
    chords = [Em, Em, C, D, Em, Em, C, B, Am, Am, Em, Em, C, D, B, B]
    power = {Em: 40, C: 48, D: 50, B: 47, Am: 45}
    triad = {Em: (64, 67, 71), C: (64, 67, 72), D: (62, 66, 69), B: (63, 66, 71), Am: (64, 69, 72)}
    melody = [
        [(76, 1), (79, 1), (83, 2)], [(81, 1), (79, 1), (78, 1), (76, 1)],
        [(79, 2), (76, 1), (72, 1)], [(74, 1), (78, 1), (81, 2)],
        [(83, 2), (81, 1), (79, 1)], [(78, 1), (79, 1), (76, 2)],
        [(76, 1), (79, 1), (84, 2)], [(83, 2), (75, 1), (78, 1)],
        [(81, 2), (76, 1), (81, 1)], [(84, 1), (83, 1), (81, 1), (76, 1)],
        [(79, 2), (83, 2)], [(76, 3), (None, 1)],
        [(76, 1), (79, 1), (84, 1), (83, 1)], [(86, 2), (81, 1), (78, 1)],
        [(83, 1), (81, 0.5), (79, 0.5), (78, 1), (75, 1)], [(71, 2), (None, 2)],
    ]
    drums = s.track(0, 0.0, None, 1.15)
    chug = s.track(0, -0.5, 2200.0)
    chug_r = s.track(0, 0.5, 2200.0)
    bass_tr = s.track(0, 0.0, 1500.0, 0.4)
    chords_tr = s.track(1, -0.4, 3500.0, 0.77)
    strings_tr = s.track(1, 0.4, 3000.0)
    lead = s.track(2, 0.15, 4500.0, 1.6)
    cym = s.track(2, -0.1)
    for b, ch in enumerate(chords):
        at = b * bar
        r = power[ch]
        for pos in (0.0, 2.0, 2.5):
            drums.add(kick(), at + pos * beat, 0.6)
        for pos in (1.0, 3.0):
            drums.add(snare(int(pos)), at + pos * beat, 0.5)
        for i in range(8):
            drums.add(hat(), at + i * beat / 2, 0.3 if i % 2 else 0.45)
            g = guitar_power(r, beat * 0.4, True)
            chug.add(g, at + i * beat / 2, 0.22)
            chug_r.add(g, at + i * beat / 2 + 0.012, 0.22)
            bass_tr.add(synth_bass(r - 12, beat * 0.45), at + i * beat / 2, 0.35)
        chords_tr.add(guitar_power(r, bar * 0.95, False), at, 0.2)
        for m in triad[ch]:
            strings_tr.add(strings(m, bar, b), at, 0.12)
        if b % 4 == 0:
            cym.add(crash(), at, 0.25)
        if b == 15:
            for i in range(8):
                cym.add(snare(i % 2), at + 2 * beat + i * beat / 4, 0.2 + 0.3 * i / 8)
    for t0, m, length in melody_notes(melody, bar, beat):
        lead.add(lead_guitar(m - 12, length * 0.95), t0, 0.14)
        lead.add(strings(m, length * 0.85, 9)[: int((length + 0.3) * RATE)], t0, 0.18)
    return s


PROPOSALS = {
    "battle": battle,
    "adventure_fast": adventure_fast,
    "synth_orchestra": synth_orchestra,
    "rock_symphonic": rock_symphonic,
}


def demo(stems, song):
    """Due giri: nel primo lo strato 0, e l'1 dalla nona battuta; nel
    secondo tutti e tre."""
    n = stems[0].shape[0]
    mask = np.zeros(n)
    half = int(round(8 * song.bar * RATE))
    ramp = int(0.02 * RATE)
    mask[half:] = 1.0
    mask[half - ramp: half] = np.linspace(0.0, 1.0, ramp)
    first = stems[0] + stems[1] * mask[:, None]
    second = stems[0] + stems[1] + stems[2]
    return np.concatenate([first, second])


def write_stereo(path, stereo):
    pcm = (np.clip(stereo, -1.0, 1.0) * 32767.0).astype("<i2")
    with wave.open(path, "wb") as f:
        f.setnchannels(2)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(pcm.tobytes())


def main(argv):
    parser = argparse.ArgumentParser(description="Musiche d'azione (proposte)")
    parser.add_argument("names", nargs="*")
    parser.add_argument("--demo", metavar="DIR")
    parser.add_argument("--list", action="store_true")
    args = parser.parse_args(argv)
    if args.list or not args.demo:
        for name, fn in PROPOSALS.items():
            print(f"{name}: {fn.__doc__.strip().splitlines()[0]}")
        return 0
    os.makedirs(args.demo, exist_ok=True)
    for name in args.names or list(PROPOSALS):
        song = PROPOSALS[name]()
        stems = render_layers(song)
        write_stereo(os.path.join(args.demo, name + ".wav"), demo(stems, song))
        print(f"{name}: giro di {song.loop_length:.1f} s, ascolto di {2 * song.loop_length:.1f} s")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
