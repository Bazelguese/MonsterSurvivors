"""Forno della musica: scrive la musica del gioco a partire da numeri.

Come il forno dei suoni (tools/sfx_bake.py, di cui usa gli strumenti), niente
file registrati: ogni brano e' una partitura scritta qui sotto (accordi, basso,
arpa, melodia, un ritmo leggero) suonata da strumenti finti fatti di onde.
Il brano si ripete senza stacco: la coda del riverbero che esce dalla fine
viene rimessa all'inizio, e nel file c'e' il punto di ripetizione (blocco
"smpl" del WAV), che Godot legge da solo.

Sono segnaposto (DESIGN.md: "audio oltre ai segnaposto" e' fuori dal prototipo).

Uso:
    python3 tools/music_bake.py                  tutti i brani
    python3 tools/music_bake.py adventure        solo quelli nominati
    python3 tools/music_bake.py --preview DIR    in piu' un'immagine per brano
    python3 tools/music_bake.py --list           l'elenco dei brani

Serve Python 3 con numpy (e Pillow per --preview).
"""

import argparse
import os
import struct
import sys
import wave

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sfx_bake import RATE, ROOT, lowpass, noise, room, sine, write_preview  # noqa: E402

OUT_DIR = os.path.join(ROOT, "audio", "music")
# La musica arriva a -3 dB: si alza o abbassa dai dati (data/sounds/).
MUSIC_PEAK = 10 ** (-3.0 / 20.0)


# ---------------------------------------------------------------------------
# Note e strumenti


def hz(midi):
    """La frequenza di una nota MIDI (69 = La 440 Hz)."""
    return 440.0 * 2.0 ** ((midi - 69) / 12.0)


def note_time(length):
    return np.arange(int(length * RATE)) / RATE


def adsr(t, attack, release_at, release):
    """Sale in `attack`, resta fino a `release_at`, poi scende in `release`."""
    up = np.clip(t / max(attack, 1e-4), 0.0, 1.0)
    down = np.clip(1.0 - (t - release_at) / max(release, 1e-4), 0.0, 1.0)
    return np.minimum(up, down) ** 1.5


def vibrato(t, rate, depth, delay_=0.25):
    """Moltiplicatore della frequenza: un vibrato che arriva piano."""
    grow = np.clip((t - delay_) / 0.4, 0.0, 1.0)
    return 1.0 + depth * grow * np.sin(2.0 * np.pi * rate * t)


def additive(freq, t, amps):
    """Somma di armoniche (amps[k] per l'armonica k+1); freq puo' variare."""
    p = 2.0 * np.pi * np.cumsum(np.broadcast_to(freq, t.shape)) / RATE
    out = np.zeros_like(t)
    for k, a in enumerate(amps):
        if a:
            out += a * np.sin((k + 1) * p)
    return out


def strings(midi, length, seed):
    """Archi d'insieme (pad): tre voci un po' stonate fra loro, attacco lento."""
    t = note_time(length + 0.8)
    rng = np.random.default_rng(seed)
    out = np.zeros_like(t)
    amps = [1.0 / k for k in range(1, 13)]
    for cents in (-7.0, 0.0, 6.0):
        f = hz(midi) * 2 ** (cents / 1200.0) * vibrato(t + rng.uniform(0, 1), 5.2, 0.003, 0.0)
        out += additive(f, t, amps)
    return out * adsr(t, 0.45, length, 0.8) / 3.0


def harp(midi, seed):
    """Arpa: corda pizzicata, le armoniche alte si spengono prima."""
    t = note_time(2.2)
    out = np.zeros_like(t)
    for k in range(1, 11):
        a = abs(np.sin(np.pi * k * 0.18)) / k ** 1.3  # dove si pizzica la corda
        out += a * np.sin(2.0 * np.pi * hz(midi) * k * t) * np.exp(-t * k ** 0.8 / 1.1)
    attack = np.clip(t / 0.003, 0.0, 1.0)
    return out * attack * np.clip((2.2 - t) / 0.2, 0.0, 1.0)


def flute(midi, length, seed):
    """Flauto: quasi un'onda pura, un filo di fiato e il vibrato."""
    t = note_time(length + 0.15)
    f = hz(midi) * vibrato(t, 5.0, 0.006)
    body = additive(f, t, [1.0, 0.22, 0.09, 0.03])
    breath = lowpass(noise(t.size, seed), hz(midi) * 3) * 0.06
    return (body + breath) * adsr(t, 0.06, length, 0.15)


def violin(midi, length, seed):
    """Violino solista: dente di sega addolcito, archetto lento e vibrato largo."""
    t = note_time(length + 0.2)
    f = hz(midi) * vibrato(t, 5.6, 0.008, 0.15)
    amps = [1.0 / k ** 1.15 for k in range(1, 16)]
    return additive(f, t, amps) * adsr(t, 0.09, length, 0.2) * 0.5


def bass(midi, length):
    """Contrabbasso con l'arco: tondo e morbido."""
    t = note_time(length + 0.4)
    body = additive(hz(midi), t, [1.0, 0.45, 0.2, 0.1, 0.05])
    return body * adsr(t, 0.12, length, 0.4)


def frame_drum(strength, seed):
    """Tamburo a cornice: un tonfo morbido con un po' di pelle."""
    t = note_time(0.6)
    thump = sine(110.0 * np.exp(-t * 6.0) + 55.0) * np.exp(-t / 0.18)
    skin = lowpass(noise(t.size, seed), 900.0) * np.exp(-t / 0.03)
    return (thump + skin * 0.5) * strength


def shaker(seed):
    """Sonaglio: un soffio corto e acuto."""
    t = note_time(0.08)
    x = noise(t.size, seed)
    x = x - lowpass(x, 5000.0)
    return x * np.minimum(t / 0.01, 1.0) * np.exp(-t / 0.025) * 0.5


# ---------------------------------------------------------------------------
# Mixer: tracce mono messe a sinistra/destra, riverbero, giro senza stacco


class Track:
    def __init__(self, length, pan):
        self.data = np.zeros(int(length * RATE))
        self.pan = pan  # -1 tutto a sinistra, +1 tutto a destra

    def add(self, x, at, gain=1.0):
        i = int(at * RATE)
        end = min(self.data.size, i + x.size)
        if end > i:
            self.data[i:end] += x[: end - i] * gain


def loop_mix(tracks, loop_length, reverb_mix):
    """Somma le tracce in stereo, aggiunge il riverbero e ripiega la coda
    (tutto quel che esce oltre loop_length) sull'inizio."""
    left = np.zeros(tracks[0].data.size)
    right = np.zeros_like(left)
    for tr in tracks:
        angle = (tr.pan + 1.0) * np.pi / 4.0
        left += tr.data * np.cos(angle)
        right += tr.data * np.sin(angle)
    # Due riverberi un po' diversi: la stanza si allarga fra le casse.
    wet_l = room(left, size=2.6, mix=reverb_mix, tail=0.0)
    wet_r = room(right, size=2.3, mix=reverb_mix, tail=0.0)
    n = int(round(loop_length * RATE))
    out = []
    for ch in (wet_l, wet_r):
        ch = ch - np.mean(ch)
        folded = ch[:n].copy()
        tail = ch[n:]
        while tail.size:
            k = min(n, tail.size)
            folded[:k] += tail[:k]
            tail = tail[k:]
        out.append(folded)
    stereo = np.stack(out, axis=1)
    return stereo * (MUSIC_PEAK / np.max(np.abs(stereo)))


# ---------------------------------------------------------------------------
# I brani


def adventure():
    """Avventura fantasy: archi, arpa, flauto e violino, tempo medio (96 bpm).
    16 battute in Re maggiore, ~40 s che si ripetono."""
    beat = 60.0 / 96.0
    bar = beat * 4
    bars = 16
    loop_length = bar * bars
    total = loop_length + 6.0  # spazio per code e riverbero, poi ripiegato

    D, A, Bm, G, Em, Fsm = "D", "A", "Bm", "G", "Em", "F#m"
    chords = [D, A, Bm, G, D, G, Em, A,
              G, A, Fsm, Bm, G, A, D, A]
    voicing = {D: (50, 54, 57), A: (49, 52, 57), Bm: (50, 54, 59), G: (50, 55, 59),
               Em: (52, 55, 59), Fsm: (49, 54, 57)}
    root = {D: 38, A: 45, Bm: 35, G: 43, Em: 40, Fsm: 42}

    # Melodia: (nota MIDI o None per la pausa, battiti), una lista per battuta.
    melody = [
        [(66, 1), (69, 1), (74, 2)],
        [(73, 1.5), (71, 0.5), (69, 2)],
        [(71, 1), (74, 1), (78, 2)],
        [(76, 1), (74, 1), (71, 2)],
        [(69, 2), (66, 1), (69, 1)],
        [(71, 1), (74, 1), (79, 2)],
        [(78, 1), (76, 1), (74, 1), (71, 1)],
        [(73, 2), (76, 2)],
        [(74, 1.5), (76, 0.5), (74, 1), (71, 1)],
        [(73, 1), (76, 1), (81, 2)],
        [(81, 1), (78, 1), (73, 2)],
        [(74, 1), (73, 1), (71, 2)],
        [(67, 1), (71, 1), (74, 2)],
        [(76, 1), (73, 1), (69, 2)],
        [(74, 1), (69, 1), (66, 1), (69, 1)],
        [(69, 2), (None, 2)],
    ]

    pad = Track(total, -0.1)
    pad_hi = Track(total, 0.35)
    harp_tr = Track(total, -0.45)
    bass_tr = Track(total, 0.0)
    lead_a = Track(total, 0.2)   # flauto (prima meta')
    lead_b = Track(total, 0.15)  # violino (seconda meta')
    drums = Track(total, 0.0)
    shakers = Track(total, 0.5)

    arp = (0, 1, 2, 3, 4, 3, 2, 1)  # quale nota dell'accordo, a crome
    for b, ch in enumerate(chords):
        at = b * bar
        notes = voicing[ch]
        for k, m in enumerate(notes):
            pad.add(strings(m, bar, 10 * b + k), at, 0.25)
        # Nella seconda meta' gli archi raddoppiano un'ottava sopra.
        if b >= 8:
            for k, m in enumerate(notes):
                pad_hi.add(strings(m + 12, bar, 500 + 10 * b + k), at, 0.12)
        bass_tr.add(bass(root[ch], bar * 0.95), at, 0.23)
        ladder = [m + 12 for m in notes] + [m + 24 for m in notes]
        for i, step in enumerate(arp):
            harp_tr.add(harp(ladder[step], 1000 + 8 * b + i), at + i * beat / 2, 0.28 if i else 0.38)
        # Ritmo leggero: tamburo sui battiti 1 e 3 (piu' piano nella prima
        # meta'), sonaglio a crome nella seconda.
        drum_gain = 0.35 if b < 8 else 0.55
        drums.add(frame_drum(1.0, 2000 + b), at, drum_gain)
        drums.add(frame_drum(0.6, 2100 + b), at + 2 * beat, drum_gain)
        if b >= 8:
            drums.add(frame_drum(0.4, 2200 + b), at + 3.5 * beat, drum_gain)
            for i in range(8):
                shakers.add(shaker(3000 + 8 * b + i), at + i * beat / 2, 0.6 if i % 2 else 1.0)
        # Melodia.
        pos = at
        for m, beats in melody[b]:
            length = beats * beat
            if m is not None:
                if b < 8:
                    lead_a.add(flute(m, length * 0.95, 4000 + b), pos, 0.42)
                else:
                    lead_b.add(violin(m, length * 0.97, 5000 + b), pos, 0.75)
            pos += length

    # Gli archi e il violino si ammorbidiscono con un filtro sull'insieme
    # (un filtro per traccia, non per nota: e' lento).
    pad.data = lowpass(pad.data, 2200.0)
    pad_hi.data = lowpass(pad_hi.data, 3000.0)
    lead_b.data = lowpass(lead_b.data, 3500.0)
    tracks = [pad, pad_hi, harp_tr, bass_tr, lead_a, lead_b, drums, shakers]
    return loop_mix(tracks, loop_length, reverb_mix=0.28)


MUSIC = {
    "adventure": adventure,
}


# ---------------------------------------------------------------------------
# Scrittura


def write_loop_wav(path, stereo):
    """WAV stereo a 16 bit con il punto di ripetizione (blocco "smpl"):
    il brano ricomincia dall'inizio quando arriva alla fine."""
    pcm = (np.clip(stereo, -1.0, 1.0) * 32767.0).astype("<i2")
    with wave.open(path, "wb") as f:
        f.setnchannels(2)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(pcm.tobytes())
    frames = stereo.shape[0]
    smpl = struct.pack("<9I", 0, 0, int(1e9 / RATE), 60, 0, 0, 0, 1, 0)
    # Giro in avanti, da 0 alla fine. Godot legge la fine come "primo campione
    # fuori dal giro", quindi si scrive il numero di campioni.
    smpl += struct.pack("<6I", 0, 0, 0, frames, 0, 0)
    with open(path, "r+b") as f:
        f.seek(0, os.SEEK_END)
        f.write(b"smpl" + struct.pack("<I", len(smpl)) + smpl)
        size = f.tell()
        f.seek(4)
        f.write(struct.pack("<I", size - 8))


def main(argv):
    parser = argparse.ArgumentParser(description="Forno della musica")
    parser.add_argument("names", nargs="*", help="solo questi brani")
    parser.add_argument("--preview", metavar="DIR", help="immagini di controllo in DIR")
    parser.add_argument("--list", action="store_true", help="elenca i brani")
    args = parser.parse_args(argv)
    if args.list:
        for name, fn in MUSIC.items():
            print(f"{name}: {fn.__doc__.strip().splitlines()[0]}")
        return 0
    names = args.names or list(MUSIC)
    unknown = [n for n in names if n not in MUSIC]
    if unknown:
        print("Brani sconosciuti:", ", ".join(unknown))
        return 1
    os.makedirs(OUT_DIR, exist_ok=True)
    if args.preview:
        os.makedirs(args.preview, exist_ok=True)
    for name in names:
        stereo = MUSIC[name]()
        write_loop_wav(os.path.join(OUT_DIR, name + ".wav"), stereo)
        if args.preview:
            write_preview(os.path.join(args.preview, name + ".png"), name, stereo.mean(axis=1))
        print(f"{name}: {stereo.shape[0] / RATE:.2f} s, stereo, si ripete")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
