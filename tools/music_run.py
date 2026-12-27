"""Forno delle musiche della partita: Battaglia orchestrale e Rock sinfonico.

Scelte da Davide il 2026-12-04 fra quattro proposte (tools/music_action.py):
una a caso per partita, ognuna ~1:30 in quattro parti (strofa 16 battute,
ritornello 16, ponte 8, ritornello variato 16) e divisa in strati che il gioco
accende uno alla volta mentre la partita va avanti:
    strato 1  pulsazione: basso e un tamburo leggero
    strato 2  batteria piena e galoppo (orchestra) o chitarre smorzate (rock)
    strato 3  accordi: ottoni o chitarre aperte, archi
    strato 4  controcanto e arpeggi
    strato 5  melodia e piatti
    elite     solo con un elite in campo, al posto della melodia: coro,
              campane gravi, tamburi di guerra e tromboni (orchestra);
              organo da cattedrale, coro, doppia cassa (rock)
Piu' due "colpi" brevi per l'elite: all'annuncio e alla sconfitta.

Ogni strato e' un file Ogg in audio/music/ (<brano>_<strato>.ogg), tutti
lunghi uguali, cosi' nel gioco suonano insieme a tempo. I colpi sono WAV.

Uso:
    python3 tools/music_run.py                    tutti e due i brani
    python3 tools/music_run.py battle             solo quelli nominati
    python3 tools/music_run.py --demo DIR         in piu', in DIR un ascolto
        per brano: la musica che cresce dal primo al quinto strato, poi un
        elite (annuncio, il suo strato, la vittoria) e il ritorno
Serve Python 3 con numpy e ffmpeg (per scrivere gli Ogg). Dopo, in Godot
(o con tools/godot.sh --headless --path . --import) i file si reimportano.
"""

import argparse
import os
import subprocess
import sys
import tempfile
import wave

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from music_action import (brass, crash, guitar_power, harp_fast, hat, kick,  # noqa: E402
                          lead_guitar, melody_notes, snare, string_stac, synth_bass,
                          taiko, timpani)
from music_bake import MUSIC_PEAK, Track, additive, adsr, bass, hz, note_time, strings, vibrato  # noqa: E402
from sfx_bake import RATE, ROOT, noise, sine  # noqa: E402

OUT_DIR = os.path.join(ROOT, "audio", "music")
STEMS = ["1", "2", "3", "4", "5", "elite"]
# Qualita' degli Ogg (0-10): 4 e' circa 128 kbit/s.
OGG_QUALITY = 4


# ---------------------------------------------------------------------------
# Filtri veloci (la versione di sfx_bake.py va campione per campione: per
# brani lunghi e' troppo lenta). Stesso filtro a un polo, passato due volte,
# fatto come convoluzione con la sua risposta (esponenziale troncata).


def lp(x, cutoff):
    a = 1.0 - np.exp(-2.0 * np.pi * cutoff / RATE)
    n = int(np.ceil(np.log(1e-5) / np.log(1.0 - a))) + 1
    h = a * (1.0 - a) ** np.arange(n)
    for _ in range(2):
        x = np.convolve(x, h)[: x.size]
    return x


def hp(x, cutoff):
    return x - lp(x, cutoff)


def reverb(x, size, mix, damp=5000.0):
    """Riverbero povero ma lungo: eco sfalsate che si richiudono su se'
    stesse (come room() di sfx_bake.py, con i filtri veloci)."""
    taps = (0.029, 0.037, 0.041, 0.053)
    wet = np.zeros_like(x)
    for i, tap in enumerate(taps):
        d = int(tap * size * RATE)
        fb = 0.72 - 0.03 * i
        out = x.copy()
        for start in range(d, out.size, d):
            end = min(start + d, out.size)
            out[start:end] += fb * out[start - d: end - d]
        wet += out
    wet = lp(wet / len(taps), damp)
    return x * (1.0 - mix) + wet * mix


# ---------------------------------------------------------------------------
# Strumenti nuovi


def choir(midi, length, seed, voices=4):
    """Coro finto su "ah": onde ricche filtrate dalle formanti della vocale,
    piu' voci un po' stonate fra loro, attacco lento."""
    f0 = hz(midi)
    formants = ((700.0, 1.0, 110.0), (1100.0, 0.55, 130.0), (2600.0, 0.25, 220.0)) if midi < 57 \
        else ((800.0, 1.0, 120.0), (1150.0, 0.5, 140.0), (2900.0, 0.22, 240.0))
    nh = max(1, int(5000.0 / f0))
    amps = []
    for k in range(1, nh + 1):
        f = k * f0
        a = sum(g * np.exp(-((f - fc) / bw) ** 2) for fc, g, bw in formants) + 0.03 / k
        amps.append(a)
    t = note_time(length + 0.5)
    rng = np.random.default_rng(seed)
    out = np.zeros_like(t)
    for _ in range(voices):
        cents = rng.uniform(-12.0, 12.0)
        f = f0 * 2 ** (cents / 1200.0) * vibrato(t + rng.uniform(0, 1), rng.uniform(4.6, 5.6), 0.007, 0.0)
        out += additive(f, t, amps)
    return out * adsr(t, 0.25, length, 0.5) / voices


def church_bell(midi):
    """Campana grave: parziali da campana (sotto, prima, terza minore,
    quinta, ottava...), le alte si spengono prima."""
    t = note_time(4.5)
    f = hz(midi)
    out = np.zeros_like(t)
    for ratio, gain in ((0.5, 0.6), (1.0, 1.0), (1.2, 0.5), (1.5, 0.35), (2.0, 0.5), (2.5, 0.25), (3.0, 0.2), (4.2, 0.1)):
        out += gain * np.sin(2 * np.pi * f * ratio * t) * np.exp(-t * ratio ** 0.7 / 1.6)
    strike = lp(noise(t.size, int(midi)), 3000.0) * np.exp(-t / 0.01) * 0.3
    return (out + strike) * np.minimum(t / 0.002, 1.0) * np.clip((4.5 - t) / 0.3, 0.0, 1.0)


def tom(midi, variant=0):
    t = note_time(0.5)
    f = hz(midi) * (1.0 + 0.5 * np.exp(-t * 30.0))
    skin = lp(noise(t.size, 300 + variant), 1500.0) * np.exp(-t / 0.03)
    return sine(f) * np.exp(-t / 0.22) + skin * 0.4


def organ(midi, length):
    """Organo da chiesa: registri sopra e sotto la nota, due canne appena
    stonate fra loro."""
    t = note_time(length + 0.2)
    out = np.zeros_like(t)
    for cents in (-2.0, 2.0):
        f = hz(midi) * 2 ** (cents / 1200.0)
        p = 2 * np.pi * f * t
        for ratio, gain in ((0.5, 0.5), (1.0, 1.0), (1.5, 0.4), (2.0, 0.7), (3.0, 0.35), (4.0, 0.35), (6.0, 0.15), (8.0, 0.12)):
            out += gain * np.sin(p * ratio)
    return out * adsr(t, 0.04, length, 0.15) / 2.0


def gong(seed):
    t = note_time(4.0)
    out = np.zeros_like(t)
    rng = np.random.default_rng(seed)
    for _ in range(14):
        f = rng.uniform(70.0, 900.0)
        out += np.sin(2 * np.pi * f * t + rng.uniform(0, 6)) * np.exp(-t / rng.uniform(0.8, 2.5)) * rng.uniform(0.3, 1.0)
    swell = lp(noise(t.size, seed), 2500.0) * np.clip(t / 0.4, 0, 1) * np.exp(-t / 1.2) * 0.6
    return (out / 6.0 + swell) * np.minimum(t / 0.01, 1.0)


def fit(x, n):
    """x lungo esattamente n campioni (tagliato o allungato con silenzio)."""
    return x[:n] if x.size >= n else np.concatenate([x, np.zeros(n - x.size)])


# ---------------------------------------------------------------------------
# Armonia: la terza sopra o sotto nella scala del brano


def third(m, scale, up=True):
    for step in ((3, 4) if up else (-3, -4)):
        if (m + step) % 12 in scale:
            return m + step
    return m + (3 if up else -4)


# ---------------------------------------------------------------------------
# Brano a strati


class LayeredSong:
    def __init__(self, bpm, sections):
        """sections: [(nome, [accordi per battuta], melodia per battuta)]."""
        self.beat = 60.0 / bpm
        self.bar = self.beat * 4
        self.sections = sections
        self.bars = []  # (sezione, battuta nella sezione, accordo, inizio s)
        for name, chords, _melody in sections:
            for i, ch in enumerate(chords):
                self.bars.append((name, i, ch, len(self.bars) * self.bar))
        self.loop_length = self.bar * len(self.bars)
        self.total = self.loop_length + 6.0
        self.layers = {name: [] for name in STEMS}
        self.reverb_mix = {name: 0.22 for name in STEMS}

    def track(self, layer, pan, filter_hz=None, gain=1.0):
        tr = Track(self.total, pan)
        tr.filter_hz = filter_hz
        tr.gain = gain
        self.layers[layer].append(tr)
        return tr

    def melody(self, section_name):
        """Le note della melodia di una sezione: (inizio s, nota, durata s)."""
        start = next(b[3] for b in self.bars if b[0] == section_name)
        mel = next(s[2] for s in self.sections if s[0] == section_name)
        return [(start + t0, m, length) for t0, m, length in melody_notes(mel, self.bar, self.beat)]


def render(song):
    """Ogni strato in stereo con il suo riverbero, la coda ripiegata
    sull'inizio; stesso guadagno per tutti (la somma di tutti arriva a
    MUSIC_PEAK, cosi' nessuna combinazione satura)."""
    n = int(round(song.loop_length * RATE))
    size = int(song.total * RATE)
    stems = {}
    for name in STEMS:
        left = np.zeros(size)
        right = np.zeros(size)
        for tr in song.layers[name]:
            data = (tr.data if tr.filter_hz is None else lp(tr.data, tr.filter_hz)) * tr.gain
            angle = (tr.pan + 1.0) * np.pi / 4.0
            left += data * np.cos(angle)
            right += data * np.sin(angle)
        chans = []
        for ch, room_size in ((left, 2.2), (right, 2.0)):
            wet = reverb(ch, room_size, song.reverb_mix[name])
            folded = wet[:n].copy()
            tail = wet[n:]
            while tail.size:
                k = min(n, tail.size)
                folded[:k] += tail[:k]
                tail = tail[k:]
            chans.append(folded - folded.mean())
        stems[name] = np.stack(chans, axis=1)
    full = sum(stems.values())
    gain = MUSIC_PEAK / np.max(np.abs(full))
    return {k: v * gain for k, v in stems.items()}, gain


# ---------------------------------------------------------------------------
# Battaglia orchestrale (Re minore, 140 bpm)

D_MINOR = {2, 4, 5, 7, 9, 10, 0, 1}  # con il Do diesis dell'accordo di La


def battle():
    """Battaglia orchestrale: Re minore, 140 bpm, ~1:36. Archi al galoppo,
    taiko e timpani, ottoni, corni; elite: coro, campane e tromboni."""
    Dm, Bb, C, A, Gm, F = "Dm", "Bb", "C", "A", "Gm", "F"
    triad = {Dm: (62, 65, 69), Bb: (62, 65, 70), C: (64, 67, 72), A: (61, 64, 69), Gm: (62, 67, 70), F: (60, 65, 69)}
    root = {Dm: 38, Bb: 34, C: 36, A: 33, Gm: 31, F: 29}
    verse = [Dm, C, Bb, A, Dm, C, Bb, A, Gm, F, Bb, A, Gm, Bb, A, A]
    chorus = [Dm, Dm, Bb, C, Dm, Dm, Bb, A, Gm, Gm, Dm, Dm, Bb, C, A, A]
    bridge = [Bb, Bb, Gm, Gm, F, F, A, A]
    verse_mel = [
        [(69, 1.5), (70, 0.5), (69, 1), (65, 1)], [(67, 1.5), (69, 0.5), (67, 1), (64, 1)],
        [(65, 1), (67, 1), (69, 1), (70, 1)], [(69, 3), (None, 1)],
        [(74, 1.5), (72, 0.5), (70, 1), (69, 1)], [(67, 1.5), (69, 0.5), (70, 1), (72, 1)],
        [(74, 2), (70, 1), (67, 1)], [(69, 2), (73, 2)],
        [(70, 1.5), (69, 0.5), (67, 1), (62, 1)], [(65, 1.5), (67, 0.5), (69, 1), (72, 1)],
        [(74, 1), (72, 1), (70, 1), (69, 1)], [(73, 1), (69, 1), (64, 2)],
        [(70, 2), (74, 2)], [(77, 1.5), (76, 0.5), (74, 1), (70, 1)],
        [(73, 2), (76, 2)], [(69, 3), (None, 1)],
    ]
    chorus_mel = [
        [(74, 2), (69, 1), (74, 1)], [(77, 1.5), (76, 0.5), (74, 1), (69, 1)],
        [(70, 2), (77, 2)], [(76, 1), (72, 1), (79, 2)],
        [(81, 2), (77, 1), (74, 1)], [(76, 1), (77, 1), (74, 2)],
        [(74, 1), (77, 1), (82, 2)], [(81, 2), (76, 1), (73, 1)],
        [(79, 2), (74, 1), (79, 1)], [(82, 1.5), (81, 0.5), (79, 1), (74, 1)],
        [(77, 2), (81, 2)], [(74, 3), (None, 1)],
        [(77, 1), (79, 1), (81, 1), (82, 1)], [(84, 2), (79, 1), (76, 1)],
        [(81, 1), (79, 0.5), (77, 0.5), (76, 1), (73, 1)], [(69, 2), (None, 2)],
    ]
    bridge_mel = [[(74, 4)], [(72, 2), (70, 2)], [(70, 4)], [(69, 2), (67, 2)],
                  [(69, 4)], [(72, 2), (77, 2)], [(76, 4)], [(73, 2), (76, 1), (None, 1)]]
    s = LayeredSong(140, [("A", verse, verse_mel), ("B", chorus, chorus_mel),
                          ("C", bridge, bridge_mel), ("D", chorus, chorus_mel)])
    beat, bar = s.beat, s.bar
    s.reverb_mix["elite"] = 0.32

    pulse = s.track("1", 0.0, 1200.0, 0.55)
    timp = s.track("1", 0.0, None, 0.7)
    low = s.track("2", -0.1, 2500.0, 0.47)
    drums = s.track("2", 0.0, None, 0.82)
    stabs = s.track("3", -0.3, 3500.0, 1.5)
    pads = s.track("3", 0.3, 2500.0, 1.5)
    violins = s.track("4", 0.4, 4000.0, 2.0)
    harp_tr = s.track("4", -0.45, None, 1.4)
    horns = s.track("5", 0.1, 4000.0, 1.0)
    horns2 = s.track("5", -0.15, 4000.0, 1.0)
    cym = s.track("5", 0.3, None, 1.0)
    e_choir = s.track("elite", -0.2, 4500.0, 1.0)
    e_bell = s.track("elite", 0.25, None, 1.0)
    e_drums = s.track("elite", 0.0, None, 1.0)
    e_bones = s.track("elite", 0.1, 3000.0, 1.0)

    for b, (sec, i, ch, at) in enumerate(s.bars):
        r = root[ch]
        last_of_section = i == len(next(x[1] for x in s.sections if x[0] == sec)) - 1
        # 1: pulsazione. Basso tenuto e timpano sul primo battito (nel ponte
        # anche sul terzo, piano).
        pulse.add(bass(r + 12, bar * 0.95), at, 0.5)
        timp.add(timpani(r + 12), at, 0.5)
        if sec == "C":
            timp.add(timpani(r + 12), at + 2 * beat, 0.25)
        # 2: galoppo e taiko (nella strofa crome dritte, nel ponte tremolo).
        if sec == "A":
            for q in range(8):
                low.add(string_stac(r + 12, beat * 0.4, b), at + q * beat / 2, 0.3)
        elif sec == "C":
            for q in range(16):
                low.add(string_stac(r + 12, beat * 0.2, b), at + q * beat / 4, 0.14)
        else:
            for q in range(4):
                for off, length in ((0.0, 0.45), (0.5, 0.2), (0.75, 0.2)):
                    t0 = at + (q + off) * beat
                    low.add(string_stac(r + 12, length * beat, b), t0, 0.32)
                    low.add(string_stac(r, length * beat, b), t0, 0.22)
        hits = ((0.0, 1.0, 0), (2.0, 0.8, 0)) if sec == "C" else \
            ((0.0, 1.0, 0), (1.5, 0.6, 1), (2.0, 0.85, 0), (3.0, 0.7, 1), (3.5, 0.6, 1))
        for pos, g, v in hits:
            drums.add(taiko(v), at + pos * beat, 0.55 * g)
        if sec == "D" and i % 4 == 3:
            for k in range(4):
                drums.add(taiko(1), at + (3 + k / 4) * beat, 0.3 + 0.1 * k)
        # 3: accordi. Colpi di ottoni (nel ponte archi tenuti).
        if sec == "C":
            for m in triad[ch]:
                pads.add(strings(m, bar, b), at, 0.18)
        else:
            for pos in ((0.0,) if sec == "A" else (0.0, 1.5)):
                for m in triad[ch]:
                    stabs.add(brass(m - 12, beat * 0.35, b), at + pos * beat, 0.2)
        # 4: violini a semicrome (nel ponte arpa a crome).
        ladder = [triad[ch][0] + 12, triad[ch][2], triad[ch][1] + 12, triad[ch][2]]
        if sec == "C":
            for k in range(8):
                harp_tr.add(harp_fast(ladder[k % 4] + (12 if k >= 4 else 0)), at + k * beat / 2, 0.2)
        else:
            for k in range(16):
                violins.add(string_stac(ladder[k % 4], beat * 0.2, b), at + k * beat / 4, 0.12)
        # 5: piatti all'inizio delle parti e rullante alla fine.
        if i == 0:
            cym.add(crash(), at, 0.25)
        if last_of_section:
            for k in range(16):
                cym.add(snare(k % 2), at + k * beat / 4, 0.08 + 0.22 * k / 16)
        # Elite: coro sugli accordi, campana ogni due battute, tamburi di guerra.
        for m in triad[ch]:
            e_choir.add(choir(m - 12, bar * 0.98, 100 + b), at, 0.22)
        if i % 2 == 0:
            e_bell.add(church_bell(r + 12), at, 0.35)
        e_drums.add(taiko(0), at, 0.6)
        for k, pos in enumerate((1.0, 1.5, 2.5)):
            e_drums.add(tom(r + 12 - 5 * k, k), at + pos * beat, 0.35)
        for k in range(4):
            e_drums.add(tom(r + 19 - 2 * k, k), at + (3 + k / 4) * beat, 0.2 + 0.08 * k)
        # Il tema dell'elite: tromboni, quinta-terza-fondamentale, minaccioso.
        a = r + 12
        c = a + (3 if ch.endswith("m") else 4)
        e = a + 7
        theme = ((e, 1.5), (c, 0.5), (a, 2)) if i % 2 == 0 else ((a, 1), (e, 1), (a + 12, 2))
        pos = at
        for m, beats in theme:
            e_bones.add(brass(m, beats * beat * 0.92, b), pos, 0.3)
            pos += beats * beat

    for name in ("A", "B", "C", "D"):
        for t0, m, length in s.melody(name):
            soft = 0.6 if name == "C" else 1.0
            horns.add(brass(m - 12, length * 0.95, 1), t0, 0.33 * soft)
            horns.add(brass(m, length * 0.95, 2), t0, 0.16 * soft)
            if name == "D":  # ritornello variato: una seconda voce una terza sotto
                horns2.add(brass(third(m, D_MINOR, up=False) - 12, length * 0.95, 3), t0, 0.2)
    return s


def battle_stings():
    """Annuncio: gong e ottoni gravi che crescono. Vittoria: fanfara in Re
    maggiore (la terza maggiore, dopo tanto minore, suona come una luce)."""
    t = note_time(3.0)
    swell = np.zeros_like(t)
    for m in (38, 45, 50, 51):  # Re, La, Re e un Mi bemolle che stride
        f = hz(m) * vibrato(t, 4.5, 0.004, 0.5)
        p = 2 * np.pi * np.cumsum(f) / RATE
        bright = 1.0 + 9.0 * np.clip(t / 2.4, 0, 1)
        for k in range(1, 14):
            swell += np.clip(bright - k + 1, 0, 1) / k * np.sin(k * p)
    swell *= np.clip(t / 2.4, 0, 1) ** 2 * np.clip((3.0 - t) / 0.4, 0, 1)
    announce = fit(gong(500), t.size) * 0.9 + lp(swell, 3000.0) * 0.12
    announce += fit(np.concatenate([np.zeros(int(2.4 * RATE)), taiko(0)]), t.size) * 0.7
    t2 = note_time(3.0)
    victory = np.zeros_like(t2)
    for at, notes, length in ((0.0, (69,), 0.12), (0.14, (69,), 0.12), (0.28, (69,), 0.12),
                              (0.42, (62, 66, 69, 74), 2.2)):
        for m in notes:
            n = brass(m, length, 7)
            i = int(at * RATE)
            victory[i: i + n.size] += n[: victory.size - i] * 0.3
    victory = lp(victory, 4000.0)
    roll = np.zeros_like(t2)
    for k in range(10):
        n = timpani(50)
        i = int(k * 0.04 * RATE)
        roll[i: i + n.size] += n[: roll.size - i] * 0.12
    victory += roll + fit(np.concatenate([np.zeros(int(0.42 * RATE)), crash()]), t2.size) * 0.3
    return {"announce": announce, "victory": victory * np.clip((3.0 - t2) / 0.5, 0, 1)}


# ---------------------------------------------------------------------------
# Rock sinfonico (Mi minore, 150 bpm)

E_MINOR = {4, 6, 7, 9, 11, 0, 2, 3}  # con il Re diesis dell'accordo di Si


def rock():
    """Rock sinfonico: Mi minore, 150 bpm, ~1:30. Chitarre distorte finte,
    batteria rock, archi, chitarra solista e violino; elite: organo, coro,
    doppia cassa e una toccata d'organo."""
    Em, C, D, B, Am = "Em", "C", "D", "B", "Am"
    power = {Em: 40, C: 48, D: 50, B: 47, Am: 45}
    triad = {Em: (64, 67, 71), C: (64, 67, 72), D: (62, 66, 69), B: (63, 66, 71), Am: (64, 69, 72)}
    verse = [Em, Em, C, D, Em, Em, C, B, Em, Em, C, D, Am, C, B, B]
    chorus = [Em, Em, C, D, Em, Em, C, B, Am, Am, Em, Em, C, D, B, B]
    bridge = [C, C, Am, Am, D, D, B, B]
    verse_mel = [
        [(64, 1), (67, 1), (71, 1), (69, 1)], [(67, 1.5), (66, 0.5), (64, 2)],
        [(67, 1), (72, 1), (71, 1), (67, 1)], [(66, 2), (69, 2)],
        [(71, 1), (74, 1), (76, 2)], [(74, 1), (71, 1), (67, 2)],
        [(72, 1.5), (71, 0.5), (69, 1), (67, 1)], [(66, 2), (63, 2)],
        [(64, 1), (67, 1), (71, 1), (76, 1)], [(74, 1.5), (71, 0.5), (67, 2)],
        [(72, 1), (76, 1), (79, 2)], [(78, 1), (76, 1), (74, 2)],
        [(76, 1), (72, 1), (69, 2)], [(67, 1), (72, 1), (76, 2)],
        [(75, 2), (78, 2)], [(71, 3), (None, 1)],
    ]
    chorus_mel = [
        [(76, 1), (79, 1), (83, 2)], [(81, 1), (79, 1), (78, 1), (76, 1)],
        [(79, 2), (76, 1), (72, 1)], [(74, 1), (78, 1), (81, 2)],
        [(83, 2), (81, 1), (79, 1)], [(78, 1), (79, 1), (76, 2)],
        [(76, 1), (79, 1), (84, 2)], [(83, 2), (75, 1), (78, 1)],
        [(81, 2), (76, 1), (81, 1)], [(84, 1), (83, 1), (81, 1), (76, 1)],
        [(79, 2), (83, 2)], [(76, 3), (None, 1)],
        [(76, 1), (79, 1), (84, 1), (83, 1)], [(86, 2), (81, 1), (78, 1)],
        [(83, 1), (81, 0.5), (79, 0.5), (78, 1), (75, 1)], [(71, 2), (None, 2)],
    ]
    bridge_mel = [[(76, 4)], [(79, 2), (76, 2)], [(81, 4)], [(76, 2), (72, 2)],
                  [(78, 4)], [(81, 2), (78, 2)], [(75, 4)], [(78, 2), (None, 2)]]
    s = LayeredSong(150, [("A", verse, verse_mel), ("B", chorus, chorus_mel),
                          ("C", bridge, bridge_mel), ("D", chorus, chorus_mel)])
    beat, bar = s.beat, s.bar
    s.reverb_mix["elite"] = 0.4  # la cattedrale

    pulse = s.track("1", 0.0, 1500.0, 0.4)
    kick1 = s.track("1", 0.0, None, 1.0)
    drums = s.track("2", 0.0, None, 1.15)
    chug = s.track("2", -0.5, 2200.0, 1.0)
    chug_r = s.track("2", 0.5, 2200.0, 1.0)
    chords_tr = s.track("3", -0.4, 3500.0, 0.77)
    pad = s.track("3", 0.4, 3000.0, 1.0)
    ost = s.track("4", 0.35, 4000.0, 1.9)
    harp_tr = s.track("4", -0.4, None, 1.4)
    lead = s.track("5", 0.15, 4500.0, 1.6)
    lead2 = s.track("5", -0.2, 4500.0, 1.6)
    cym = s.track("5", -0.1, None, 1.0)
    e_organ = s.track("elite", 0.0, 5000.0, 1.0)
    e_toccata = s.track("elite", 0.3, 6000.0, 1.0)
    e_choir = s.track("elite", -0.3, 4500.0, 1.0)
    e_kicks = s.track("elite", 0.0, None, 1.0)

    for b, (sec, i, ch, at) in enumerate(s.bars):
        r = power[ch]
        last_of_section = i == len(next(x[1] for x in s.sections if x[0] == sec)) - 1
        # 1: basso a crome e cassa sull'1 e il 3 (nel ponte basso tenuto).
        if sec == "C":
            pulse.add(synth_bass(r - 12, bar * 0.95), at, 0.35)
            kick1.add(kick(), at, 0.6)
        else:
            for k in range(8):
                pulse.add(synth_bass(r - 12, beat * 0.45), at + k * beat / 2, 0.35)
            for pos in (0.0, 2.0):
                kick1.add(kick(), at + pos * beat, 0.6)
        # 2: batteria piena e chitarre smorzate (nel ponte mezzo tempo).
        if sec == "C":
            drums.add(snare(0), at + 2 * beat, 0.45)
            for k in range(4):
                drums.add(hat(), at + k * beat, 0.35)
        else:
            drums.add(kick(), at + 2.5 * beat, 0.5)
            for pos in (1.0, 3.0):
                drums.add(snare(int(pos)), at + pos * beat, 0.5)
            for k in range(8):
                drums.add(hat(), at + k * beat / 2, 0.3 if k % 2 else 0.45)
                g = guitar_power(r, beat * 0.4, True)
                chug.add(g, at + k * beat / 2, 0.22)
                chug_r.add(g, at + k * beat / 2 + 0.012, 0.22)
        if last_of_section:
            for k in range(8):
                drums.add(tom(r + 12 - k, k), at + (2 + k / 4) * beat, 0.3)
        # 3: accordi aperti e archi.
        chords_tr.add(guitar_power(r, bar * 0.95, False), at, 0.14 if sec == "C" else 0.2)
        for m in triad[ch]:
            pad.add(strings(m, bar, b), at, 0.12)
        # 4: archi staccati a crome (nel ponte arpa).
        ladder = [triad[ch][0] + 12, triad[ch][2], triad[ch][1] + 12, triad[ch][2]]
        if sec == "C":
            for k in range(8):
                harp_tr.add(harp_fast(ladder[k % 4] + (12 if k >= 4 else 0)), at + k * beat / 2, 0.2)
        else:
            for k in range(8):
                ost.add(string_stac(ladder[k % 4], beat * 0.3, b), at + k * beat / 2, 0.12)
        # 5: piatti.
        if i % 4 == 0:
            cym.add(crash(), at, 0.25 if i == 0 else 0.15)
        # Elite: organo tenuto, coro, doppia cassa a semicrome, toccata.
        for m in triad[ch]:
            e_organ.add(organ(m - 12, bar * 0.98), at, 0.13)
        e_organ.add(organ(r, bar * 0.98), at, 0.18)  # pedale
        for m in triad[ch]:
            e_choir.add(choir(m - 12, bar * 0.98, 200 + b), at, 0.2)
        for k in range(16):
            e_kicks.add(kick(), at + k * beat / 4, 0.32 if k % 4 else 0.45)
        tocc = [triad[ch][0] + 12, triad[ch][2] + 12, triad[ch][1] + 12, triad[ch][2] + 12]
        if i % 2:
            tocc = tocc[::-1]
        for k in range(16):
            e_toccata.add(organ(tocc[k % 4], beat * 0.22), at + k * beat / 4, 0.1)

    for name in ("A", "B", "C", "D"):
        for t0, m, length in s.melody(name):
            if name == "C":  # nel ponte il violino da solo, chitarra piano
                lead.add(strings(m, length * 0.9, 9)[: int((length + 0.3) * RATE)], t0, 0.24)
                lead.add(lead_guitar(m - 12, length * 0.95), t0, 0.07)
                continue
            lead.add(lead_guitar(m - 12, length * 0.95), t0, 0.14)
            lead.add(strings(m, length * 0.85, 9)[: int((length + 0.3) * RATE)], t0, 0.18)
            if name == "D":  # ritornello variato: seconda chitarra una terza sopra
                lead2.add(lead_guitar(third(m, E_MINOR) - 12, length * 0.95), t0, 0.1)
    return s


def rock_stings():
    """Annuncio: piatto al contrario, accordo di Mi che fischia e doppia
    cassa. Vittoria: accordo di Mi maggiore, chitarre, organo e piatto."""
    t = note_time(2.6)
    rev = crash()[: int(1.8 * RATE)][::-1]
    announce = np.zeros_like(t)
    announce[: rev.size] += rev * 0.5
    i = int(1.8 * RATE)
    g = guitar_power(40, 0.8, False)
    announce[i: i + g.size] += g[: announce.size - i] * 0.3
    whine = np.sin(2 * np.pi * np.cumsum(np.full(t.size, 1318.5) * (1 + 0.01 * np.sin(2 * np.pi * 6 * t))) / RATE)
    announce += whine * np.clip((t - 1.9) / 0.4, 0, 1) * np.clip((2.6 - t) / 0.3, 0, 1) * 0.06
    for k in range(8):
        n = kick()
        j = int((1.8 + k * 0.1) * RATE)
        announce[j: j + n.size] += n[: announce.size - j] * 0.4
    announce = lp(announce, 6000.0)
    t2 = note_time(3.0)
    victory = np.zeros_like(t2)
    g = guitar_power(40, 2.3, False)
    victory[: g.size] += g[: victory.size] * 0.25
    for m in (52, 56, 59, 64):
        o = organ(m, 2.3)
        victory[: o.size] += o[: victory.size] * 0.12
    victory += fit(crash(), t2.size) * 0.3
    k = kick()
    victory[: k.size] += k * 0.5
    return {"announce": announce, "victory": lp(victory, 5000.0) * np.clip((3.0 - t2) / 0.5, 0, 1)}


SONGS = {
    "battle": (battle, battle_stings),
    "rock": (rock, rock_stings),
}


# ---------------------------------------------------------------------------
# Ascolto per Davide


def demo(song, stems, stings, gain):
    """La musica che cresce (8 battute per strato, poi il quinto per 24),
    un elite (annuncio, il suo strato al posto della melodia per 16 battute,
    la vittoria) e 8 battute di ritorno."""
    bar_n = int(round(song.bar * RATE))
    n_loop = stems["1"].shape[0]
    plan = []  # per battuta: strati accesi
    for level in range(1, 5):
        plan += [[str(k) for k in range(1, level + 1)]] * 8
    plan += [["1", "2", "3", "4", "5"]] * 24
    announce_bar = len(plan)
    plan += [["1", "2", "3", "4", "elite"]] * 16
    victory_bar = len(plan)
    plan += [["1", "2", "3", "4", "5"]] * 8
    out = np.zeros((len(plan) * bar_n + int(3 * RATE), 2))
    ramp = int(0.03 * RATE)
    for b, on in enumerate(plan):
        s0 = (b * bar_n) % n_loop
        for name in STEMS:
            prev_on = b > 0 and name in plan[b - 1]
            if name not in on and not prev_on:
                continue
            seg = np.take(stems[name], np.arange(s0, s0 + bar_n) % n_loop, axis=0).copy()
            if name in on and not prev_on:
                seg[:ramp] *= np.linspace(0, 1, ramp)[:, None]
            elif name not in on:  # appena spento: sfuma via
                seg *= np.clip(1.0 - np.arange(bar_n) / ramp / 10, 0, 1)[:, None]
            out[b * bar_n: (b + 1) * bar_n] += seg
    for at_bar, key in ((announce_bar - 1, "announce"), (victory_bar, "victory")):
        x = stings[key] * gain
        start = at_bar * bar_n + (bar_n - int(2.4 * RATE) if key == "announce" else 0)
        out[start: start + x.size] += x[: out.shape[0] - start, None]
    top = np.max(np.abs(out))
    return out * (MUSIC_PEAK / top if top > MUSIC_PEAK else 1.0)


# ---------------------------------------------------------------------------
# Scrittura


def write_wav(path, x):
    x = np.atleast_2d(x.T).T if x.ndim == 1 else x
    pcm = (np.clip(x, -1.0, 1.0) * 32767.0).astype("<i2")
    with wave.open(path, "wb") as f:
        f.setnchannels(x.shape[1] if x.ndim == 2 else 1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(pcm.tobytes())


def write_ogg(path, stereo):
    with tempfile.TemporaryDirectory() as tmp:
        src = os.path.join(tmp, "stem.wav")
        write_wav(src, stereo)
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", src, "-c:a", "libvorbis",
                        "-q:a", str(OGG_QUALITY), path], check=True)


def write_import(ogg_path, bpm, beats, loops=True):
    """Le impostazioni d'importazione di Godot per uno strato: si ripete, e
    con bpm e battiti Godot sa esattamente quanto e' lungo il giro. Se il
    file .import c'e' gia' (con il suo uid) si cambiano solo questi valori."""
    params = {"loop": "true" if loops else "false", "loop_offset": "0", "bpm": f"{bpm:g}", "beat_count": str(beats), "bar_beats": "4"}
    path = ogg_path + ".import"
    if os.path.exists(path):
        lines = open(path).read().splitlines()
        out = []
        for line in lines:
            key = line.split("=", 1)[0]
            out.append(f"{key}={params[key]}" if "=" in line and key in params else line)
        text = "\n".join(out) + "\n"
    else:
        text = '[remap]\n\nimporter="oggvorbisstr"\ntype="AudioStreamOggVorbis"\n\n[params]\n\n'
        text += "".join(f"{k}={v}\n" for k, v in params.items())
    with open(path, "w") as f:
        f.write(text)


def main(argv):
    parser = argparse.ArgumentParser(description="Forno delle musiche della partita")
    parser.add_argument("names", nargs="*")
    parser.add_argument("--demo", metavar="DIR")
    parser.add_argument("--list", action="store_true")
    args = parser.parse_args(argv)
    if args.list:
        for name, (fn, _s) in SONGS.items():
            print(f"{name}: {fn.__doc__.strip().splitlines()[0]}")
        return 0
    os.makedirs(OUT_DIR, exist_ok=True)
    for name in args.names or list(SONGS):
        make, make_stings = SONGS[name]
        song = make()
        stems, gain = render(song)
        stings = make_stings()
        bpm = 60.0 / song.beat
        for stem, x in stems.items():
            path = os.path.join(OUT_DIR, f"{name}_{stem}.ogg")
            write_ogg(path, x)
            write_import(path, bpm, len(song.bars) * 4)
        for key, x in stings.items():
            x = x - x.mean()
            write_wav(os.path.join(OUT_DIR, f"{name}_{key}.wav"), x * (MUSIC_PEAK / np.max(np.abs(x))))
        print(f"{name}: {len(song.bars)} battute, {song.loop_length:.2f} s, {len(stems)} strati")
        if args.demo:
            os.makedirs(args.demo, exist_ok=True)
            write_wav(os.path.join(args.demo, name + "_demo.wav"), demo(song, stems, stings, gain))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
