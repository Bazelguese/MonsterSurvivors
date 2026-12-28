"""I movimenti di chi sta in aria battendo le ali (colibri', stadi 1-3).

Ossa: body, head, lid (e lid2), crest, le ali, le zampe che pendono e la coda; chi ha il corpo a tromba
d'aria ha anche twist1..3 e gust1..3. Quali sono e da che parte si alzano lo dice la ricetta (Bird).
Ogni movimento dice poche cose (act): dove va il corpo, quanto battono le ali, quanto stanno alzate.
I gesti di ognuno stanno in un file suo: rig_bird_chick (Piumetea), rig_bird_needle (Spillino), rig_bird_storm (Tifoclo);
qui ci sono quelli che vanno bene a tutti. I momenti si scrivono anche in una riga, come in rig_four."""

import numpy as np

import rig_moods

from rig_four import curve
from rig_moves import MOODS, RATE, keys

ROLES = {"stand": "fermo", "go": "vola", "run": "vola", "hit": "stoccata", "leap": "picchiata", "cast": "raffica", "place": "posa",
         "call": "chiama", "help": "festa", "hurt": "colpito", "dodge": "schiva", "hop": "balza", "fall": "cade", "rise": "si_rialza", **MOODS, "gallop": "sfreccia"}


class Bird:
    """wings: (ossa dalla spalla alla punta, +1 se alzarsi e' girare in senso antiorario, gradi del battito, quanto sente l'alzata, ritardo)."""

    def __init__(self, wings, beats=16, tails=(), legs=(), hover=14.0, down=4.0, lids=("lid",), size=1.0, twister=False, limp=-46.0, dive=38.0, heart=None, ruffle=1.0):
        self.wings, self.beats, self.tails, self.legs = wings, beats, tails, legs
        self.hover, self.down, self.lids, self.size, self.twister = hover, down, lids, size, twister
        self.limp, self.dive = limp, dive      # quanto cadono le ali a terra, quanto si inclina in picchiata
        self.heart, self.ruffle = heart, ruffle  # il mezzo del corpo contato dal perno (avanti, in su), per rotolare; quanto si muove il ciuffo


def late(values, seconds):
    at = np.arange(len(values)) / RATE
    return np.interp(at - seconds, at, values)


def act(bird, s, beats, x, y, turn, flap=1.0, lift=0.0, rate=1.0, head=0.0, tail=0.0, legs=0.0, lid=0.0, thrust=0.0, crest=0.0, spin=1.0, sink=0.0, loop=False, roll=0.0, squash=0.0, trail=0.0):
    """flap = quanto battono le ali (1 = come da ferme), lift = quanto stanno alzate (gradi), rate = quanto in fretta,
    head = il muso che scende, thrust = la testa che si allunga avanti, tail = la coda alzata, legs = le zampe tirate indietro,
    spin = quanto si agita la tromba d'aria, sink = quanto si e' sgonfiata (sotto zero = cresce), trail = quanto resta indietro,
    roll = rotola attorno al suo mezzo (gradi, + = in avanti), squash = schiacciato."""
    n = int(round(s * RATE)) + 1
    def k(points):
        """Un canale: momenti, una riga, un numero, una curva gia' fatta, o una lista di queste cose da sommare."""
        if isinstance(points, (list, tuple)) and isinstance(points[0], tuple):
            return keys(s, points)
        return curve(s, points, loop)
    size, t, at = bird.size, {}, np.arange(n) / RATE
    fast, much, high = k(rate) * bird.beats / 2.4, k(flap), k(lift)
    turns = np.concatenate([[0.0], np.cumsum((fast[1:] + fast[:-1]) / 2 / RATE)])
    if loop:
        turns *= round(turns[-1]) / turns[-1]
    t["body.x"], t["body.y"], t["body.giro"] = size * k(x), size * k(y), k(turn)
    # A ogni colpo d'ala il corpo sale un poco: piu' le ali sono lente, piu' si vede.
    t["body.y"] = t["body.y"] - size * min(12.0 / bird.beats, 2.0) * much * np.sin(2 * np.pi * turns - 0.5)
    flat = k(squash)
    t["body.lungo"], t["body.largo"] = -flat, 0.6 * flat
    round_ = k(roll)
    fore, up = bird.heart or (0.0, 0.0)
    a = np.radians(round_)
    # Il mezzo resta dov'era: si sposta il perno.
    t["body.x"] += fore - fore * np.cos(a) - up * np.sin(a)
    t["body.y"] += up - up * np.cos(a) + fore * np.sin(a)
    for bones, way, swing, share, after in bird.wings:
        for i, bone in enumerate(bones):
            stroke = np.sin(2 * np.pi * turns - after - 0.95 * i) * (1.0 if i == 0 else 0.7)
            t[f"{bone}.giro"] = way * (swing * much * stroke + share * high * (1.0 if i == 0 else 0.45))
    t["head.giro"], t["head.x"] = k(head), size * k(thrust)
    if crest is not None:
        t["crest.giro"] = bird.ruffle * k(crest) + 2.0 * np.sin(2 * np.pi * at * max(round(s * 1.6), 1) / s)
    slow = max(round(s * 0.8), 1) / s
    for j, chain in enumerate(bird.tails):
        for i, bone in enumerate(chain):
            # La coda resta appesa al mondo: quando il corpo si impenna non gli va dietro sotto terra.
            hangs = -0.85 * late(np.minimum(t["body.giro"], 0), 0.03) if i == 0 else 0.0
            t[f"{bone}.giro"] = hangs + (4.0 + 2.2 * i) * np.sin(2 * np.pi * (at * slow - 0.15 * i - 0.3 * j)) + late(k(tail), 0.04 * i) * (0.8 if len(chain) == 1 else 1.6 / len(chain))
    for i, bone in enumerate(bird.legs):
        t[f"{bone}.giro"] = late(k(legs), 0.03 * i) + 3.0 * np.sin(2 * np.pi * (at * slow - 0.2 * i))
    for bone in bird.lids:
        t[f"{bone}.lungo"] = k(lid)
    t["body.giro"] = t["body.giro"] + round_
    if bird.twister:
        whirl, flat, quick, behind = k(spin), k(sink), max(round(s * 2.4), 1) / s, k(trail)
        for i in (1, 2, 3):
            phase = 2 * np.pi * (at * quick - 0.22 * i)
            t[f"twist{i}.x"] = (0.8 + 1.1 * i) * whirl * np.sin(phase)
            t[f"twist{i}.giro"] = 2.2 * whirl * np.sin(phase + 0.9) + late(behind, 0.035 * i) / 3
            t[f"twist{i}.lungo"] = -0.62 * flat + 0.03 * whirl * np.sin(phase)
            t[f"twist{i}.largo"] = -0.1 * flat
            # Gli anelli di vento non si staccano dal corpo, per quanto giri in fretta.
            t[f"gust{i}.x"] = 4.0 * np.minimum(whirl, 1.5) * np.sin(phase + 1.2)
            t[f"gust{i}.giro"] = 5.0 * np.minimum(whirl, 1.8) * np.sin(phase + 2.4)
            t[f"gust{i}.largo"] = 0.09 * whirl * np.sin(phase + 0.3) + 0.3 * flat
            t[f"gust{i}.lungo"] = 0.08 * whirl * np.sin(phase + 1.8)
    return {"seconds": s, "loop": loop, "beats": beats, "tracks": t}


def idle(b):
    s = 2.4
    clip = act(b, s, (), [(0, 0), (0.6, 1.5), (1.2, 0), (1.8, -1.5), (s, 0)], [(0, 0), (0.3, 3), (0.9, -3), (1.5, 3), (2.1, -3), (s, 0)], [(0, 0), (0.7, -2), (1.7, 2), (s, 0)],
               lift=[(0, 0), (0.5, 4), (1.7, -4), (s, 0)], head=[(0, 0), (0.8, 0), (0.92, -9), (1.35, -9), (1.47, 5), (1.8, 5), (2.0, 0), (s, 0)],
               lid=[(0, 0), (0.84, 0), (0.9, 1), (0.95, 1), (1.02, 0), (1.42, 0), (1.47, 1), (1.51, 1), (1.58, 0), (s, 0)], crest=[(0, 0), (0.95, 0), (1.05, 9), (1.35, 7), (1.55, -3), (s, 0)], loop=True)
    del clip["beats"]
    return clip


def fly(b):
    s = 1.2
    clip = act(b, s, (), 2.0, [(0, 0), (0.3, 3), (0.9, -3), (s, 0)], [(0, 13), (0.6, 16), (s, 13)], flap=1.15, rate=1.25, lift=5.0, head=-8.0, tail=-10.0, legs=24.0, thrust=2.0, crest=-9.0, spin=1.3, loop=True)
    del clip["beats"]
    clip["stride"] = 78.0
    return clip


def dash(b):
    """Il volo della partita: steso in avanti, colpi d'ala stretti e fitti, zampe e coda dietro."""
    s = 0.6
    clip = act(b, s, (), 3.0, [(0, 0), (0.15, 2), (0.45, -2), (s, 0)], [(0, 25), (0.3, 28), (s, 25)], flap=0.95, rate=1.5, lift=14.0, head=-17.0, tail=-16.0, legs=38.0, thrust=4.0, crest=-16.0, lid=0.2, spin=1.8, loop=True)
    del clip["beats"]
    clip["stride"] = 560.0
    return clip


def peck(b):
    """Prende la mira, parte dritto col becco, e da' altri due colpi rapidi."""
    return act(b, 1.15, (0.34, 0.46, 0.76, 1.05), [(0, 0), (0.28, -19), (0.36, -21), (0.46, 24), (0.54, 12), (0.6, 22), (0.67, 12), (0.73, 21), (0.92, 2), (1.15, 0)],
               [(0, 0), (0.28, 10), (0.36, 10), (0.46, -3), (0.73, -2), (0.92, 5), (1.15, 0)], [(0, 0), (0.28, -13), (0.36, -14), (0.45, 13), (0.54, 7), (0.6, 13), (0.67, 7), (0.73, 12), (0.95, -5), (1.15, 0)],
               flap=[(0, 1), (0.28, 0.6), (0.36, 0.3), (0.46, 0.35), (0.8, 1.2), (1.15, 1)], lift=[(0, 0), (0.3, 30), (0.36, 32), (0.45, -34), (0.6, -14), (0.73, -22), (0.95, 10), (1.15, 0)], rate=[(0, 1), (0.4, 1.4), (1.15, 1)],
               head=[(0, 0), (0.3, 10), (0.46, -8), (0.54, 5), (0.6, -6), (0.67, 5), (0.73, -5), (1.0, 0), (1.15, 0)], thrust=[(0, 0), (0.3, -4), (0.46, 5), (0.54, 0), (0.6, 5), (0.67, 0), (0.73, 5), (1.0, 0), (1.15, 0)],
               tail=[(0, 0), (0.3, 16), (0.48, -24), (0.75, -8), (1.0, 6), (1.15, 0)], legs=[(0, 0), (0.3, -14), (0.46, 42), (0.75, 30), (1.15, 0)], lid=[(0, 0), (0.2, 0.35), (0.76, 0.35), (0.95, 0), (1.15, 0)],
               crest=[(0, 0), (0.3, 12), (0.46, -22), (0.75, -8), (1.15, 0)], spin=[(0, 1), (0.36, 2.0), (0.8, 1.4), (1.15, 1)])


def dive(b):
    """Sale, chiude le ali e piomba a testa in giu'; poi le riapre e risale."""
    d = b.dive
    return act(b, 1.4, (0.3, 0.68, 0.88, 1.18), [(0, 0), (0.28, -8), (0.5, 0), (0.68, 9), (0.88, 6), (1.1, -4), (1.4, 0)], [(0, 0), (0.22, -8), (0.32, -5), (0.48, 14), (0.58, 14), (0.68, 2), (0.88, 1), (1.05, 14), (1.4, 0)],
               [(0, 0), (0.28, -12), (0.42, -20), (0.56, d * 0.8), (0.68, d), (0.86, d * 0.85), (1.04, -14), (1.2, 4), (1.4, 0)], flap=[(0, 1), (0.3, 1.5), (0.5, 0.7), (0.58, 0.08), (0.86, 0.15), (0.96, 1.6), (1.4, 1)],
               lift=[(0, 0), (0.26, -12), (0.46, 34), (0.58, 44), (0.7, 40), (0.86, 30), (0.98, -22), (1.15, 8), (1.4, 0)], rate=[(0, 1), (0.3, 1.4), (0.9, 1.4), (1.4, 1)], head=[(0, 0), (0.42, 9), (0.66, -10), (0.86, -6), (1.05, 6), (1.4, 0)],
               thrust=[(0, 0), (0.5, 0), (0.68, 5), (0.76, 0), (0.86, 4), (1.1, 0), (1.4, 0)], tail=[(0, 0), (0.42, -4), (0.66, 26), (0.9, 12), (1.08, -18), (1.4, 0)], legs=[(0, 0), (0.3, -10), (0.6, 46), (0.88, 38), (1.1, -8), (1.4, 0)],
               lid=[(0, 0), (0.3, 0.3), (0.88, 0.35), (1.0, 0), (1.4, 0)], crest=[(0, 0), (0.45, 6), (0.62, -24), (0.88, -14), (1.05, 12), (1.4, 0)], spin=[(0, 1), (0.5, 2.0), (0.9, 1.6), (1.4, 1)])


def gust(b):
    """Le ali su, tutte aperte, poi giu' con forza: il vento parte da li'."""
    return act(b, 1.15, (0.24, 0.34, 0.5, 0.95), [(0, 0), (0.22, -10), (0.34, 9), (0.42, 3), (0.62, 2), (0.95, 0), (1.15, 0)], [(0, 0), (0.22, 6), (0.34, -3), (0.5, 7), (0.7, 4), (1.15, 0)],
               [(0, 0), (0.22, -15), (0.34, 11), (0.5, 5), (0.7, 5), (0.95, -2), (1.15, 0)], flap=[(0, 1), (0.16, 0.2), (0.34, 0.2), (0.46, 1.5), (0.72, 1.5), (0.95, 1), (1.15, 1)], rate=[(0, 1), (0.4, 1.3), (0.75, 1.3), (1.15, 1)],
               lift=[(0, 0), (0.2, 40), (0.25, 42), (0.35, -42), (0.5, 0), (1.15, 0)], head=[(0, 0), (0.22, 9), (0.34, -6), (0.62, -4), (1.0, 0), (1.15, 0)], thrust=[(0, 0), (0.22, -3), (0.34, 5), (0.62, 3), (1.0, 0), (1.15, 0)],
               tail=[(0, 0), (0.22, 18), (0.38, -26), (0.65, 6), (1.15, 0)], legs=[(0, 0), (0.22, 16), (0.36, -26), (0.65, -12), (1.15, 0)], lid=[(0, 0), (0.16, 0.7), (0.26, 0.7), (0.34, 0), (0.8, 0), (0.86, 1), (0.9, 1), (0.98, 0), (1.15, 0)],
               crest=[(0, 0), (0.22, -14), (0.36, 20), (0.7, 10), (1.15, 0)], spin=[(0, 1), (0.24, 2.4), (0.6, 2.0), (1.15, 1)])


def lay(b):
    """Scende quasi a terra, col becco in basso, e lascia li' qualcosa."""
    return act(b, 1.15, (0.24, 0.34, 0.5, 0.95), [(0, 0), (0.22, -5), (0.36, 7), (0.64, 6), (0.95, 0), (1.15, 0)], [(0, 0), (0.2, 9), (0.36, -7), (0.64, -6), (0.92, 4), (1.15, 0)], [(0, 0), (0.2, -8), (0.36, 19), (0.64, 17), (0.92, -4), (1.15, 0)],
               flap=[(0, 1), (0.36, 1.25), (0.7, 1.25), (1.15, 1)], lift=[(0, 0), (0.22, 10), (0.4, 18), (0.64, 16), (1.0, 0), (1.15, 0)], rate=[(0, 1), (0.36, 1.25), (1.15, 1)],
               head=[(0, 0), (0.2, -5), (0.36, 11), (0.45, 4), (0.54, 12), (0.63, 5), (0.9, 0), (1.15, 0)], tail=[(0, 0), (0.22, -8), (0.4, 14), (0.64, 10), (1.0, -3), (1.15, 0)], legs=[(0, 0), (0.36, -20), (0.64, -16), (1.0, 0), (1.15, 0)],
               lid=[(0, 0), (0.3, 0), (0.38, 0.4), (0.62, 0.4), (0.8, 0), (1.15, 0)], crest=[(0, 0), (0.4, 8), (0.7, 6), (1.15, 0)])


def call(b):
    """Muso al cielo, ali spalancate che tremano."""
    return act(b, 1.3, (0.28, 0.86, 1.1), [(0, 0), (0.12, 3), (0.28, -6), (0.86, -5), (1.1, 0), (1.3, 0)], [(0, 0), (0.12, -7), (0.28, 13), (0.57, 10), (0.86, 13), (1.08, -2), (1.3, 0)], [(0, 0), (0.12, 7), (0.28, -20), (0.86, -17), (1.1, 2), (1.3, 0)],
               flap=[(0, 1), (0.2, 0.6), (0.3, 0.5), (0.86, 0.5), (1.1, 1), (1.3, 1)], lift=[(0, 0), (0.12, -22), (0.29, 34), (0.86, 30), (1.08, -8), (1.3, 0)], rate=[(0, 1), (0.3, 1.5), (0.86, 1.5), (1.3, 1)],
               head=[(0, 0), (0.12, 8), (0.28, -14), (0.42, -9), (0.55, -15), (0.7, -9), (0.86, -13), (1.1, 2), (1.3, 0)], tail=[(0, 0), (0.12, 8), (0.32, -18), (0.86, -14), (1.1, 6), (1.3, 0)], legs=[(0, 0), (0.12, 14), (0.3, -14), (0.86, -10), (1.3, 0)],
               lid=[(0, 0), (0.12, 0.5), (0.26, 0), (0.36, 0), (0.42, 1), (0.8, 1), (0.9, 0), (1.3, 0)], crest=[(0, 0), (0.12, -12), (0.3, 22), (0.86, 18), (1.1, -5), (1.3, 0)], spin=[(0, 1), (0.3, 1.9), (0.86, 1.9), (1.3, 1)])


def cheer(b):
    """Si stringe nelle ali, poi scatta su e le apre."""
    return act(b, 1.5, (0.2, 0.55), 0.0, [(0, 0), (0.2, -8), (0.55, -9), (0.7, 15), (0.86, 4), (1.0, 11), (1.25, 0), (1.5, 0)], [(0, 0), (0.2, 7), (0.55, 8), (0.7, -13), (0.86, 5), (1.0, -8), (1.25, 1), (1.5, 0)],
               flap=[(0, 1), (0.2, 0.35), (0.52, 0.35), (0.72, 0.9), (1.0, 1.3), (1.5, 1)], lift=[(0, 0), (0.2, -30), (0.55, -34), (0.69, 38), (0.86, 14), (1.0, 30), (1.25, 0), (1.5, 0)], rate=[(0, 1), (0.7, 1.5), (1.1, 1.4), (1.5, 1)],
               head=[(0, 0), (0.2, 11), (0.55, 13), (0.7, -11), (0.86, 5), (1.0, -8), (1.25, 0), (1.5, 0)], tail=[(0, 0), (0.2, 14), (0.55, 16), (0.75, -24), (1.0, -8), (1.3, 4), (1.5, 0)], legs=[(0, 0), (0.2, 14), (0.55, 16), (0.72, -24), (0.9, 6), (1.05, -14), (1.5, 0)],
               lid=[(0, 0), (0.14, 1), (0.57, 1), (0.66, 0), (1.5, 0)], crest=[(0, 0), (0.2, -14), (0.55, -14), (0.72, 24), (1.0, 14), (1.5, 0)], spin=[(0, 1), (0.55, 0.6), (0.72, 2.4), (1.1, 1.6), (1.5, 1)])


def hurt(b):
    clip = act(b, 0.7, (), [(0, 0), (0.07, -13), (0.25, -8), (0.5, 1), (0.7, 0)], [(0, 0), (0.08, 5), (0.24, -7), (0.45, 2), (0.7, 0)], [(0, 0), (0.07, -24), (0.22, 12), (0.38, -6), (0.55, 2), (0.7, 0)],
               flap=[(0, 1), (0.06, 0.2), (0.2, 0.3), (0.34, 1.7), (0.7, 1)], lift=[(0, 0), (0.07, 44), (0.2, -26), (0.36, 14), (0.7, 0)], rate=[(0, 1), (0.3, 1.5), (0.7, 1)], head=[(0, 0), (0.06, 16), (0.2, -10), (0.36, 5), (0.7, 0)],
               tail=[(0, 0), (0.1, -8), (0.28, 18), (0.48, -6), (0.7, 0)], legs=[(0, 0), (0.09, 34), (0.26, -22), (0.45, 8), (0.7, 0)], lid=[(0, 0), (0.05, 1), (0.32, 1), (0.44, 0), (0.7, 0)], crest=[(0, 0), (0.08, 26), (0.24, -14), (0.42, 6), (0.7, 0)], spin=[(0, 1), (0.1, 2.6), (0.7, 1)])
    del clip["beats"]
    return clip


def dodge(b):
    return act(b, 0.55, (0.13, 0.36), [(0, 0), (0.12, -9), (0.3, -1), (0.55, 0)], [(0, 0), (0.04, -3), (0.13, 13), (0.3, 1), (0.55, 0)], [(0, 0), (0.12, -23), (0.3, 7), (0.55, 0)], flap=[(0, 1), (0.05, 0.5), (0.14, 1.6), (0.55, 1)],
               lift=[(0, 0), (0.05, 26), (0.13, -30), (0.3, 10), (0.55, 0)], rate=[(0, 1), (0.15, 1.7), (0.55, 1)], head=[(0, 0), (0.12, 12), (0.32, -4), (0.55, 0)], tail=[(0, 0), (0.14, 24), (0.32, -10), (0.55, 0)], legs=[(0, 0), (0.13, 28), (0.32, -8), (0.55, 0)],
               lid=[(0, 0), (0.06, 0.45), (0.24, 0.3), (0.36, 0), (0.55, 0)], crest=[(0, 0), (0.13, -16), (0.32, 8), (0.55, 0)], spin=[(0, 1), (0.13, 2.2), (0.55, 1)])


def hop(b):
    return act(b, 0.7, (0.42,), 0.0, [(0, -5), (0.1, 9), (0.26, 7), (0.42, -7), (0.56, 3), (0.7, 0)], [(0, 2), (0.1, -10), (0.28, 5), (0.42, 6), (0.7, 0)], flap=[(0, 1), (0.1, 1.5), (0.42, 1), (0.7, 1)], lift=[(0, 26), (0.1, -26), (0.26, 22), (0.42, 12), (0.7, 0)],
               rate=1.2, head=[(0, 0), (0.12, -9), (0.42, 6), (0.7, 0)], tail=[(0, 0), (0.12, 18), (0.3, -12), (0.7, 0)], legs=[(0, 0), (0.14, 24), (0.42, -12), (0.7, 0)], lid=[(0, 0), (0.08, 0), (0.16, 1), (0.34, 1), (0.44, 0), (0.7, 0)], crest=[(0, 0), (0.12, -12), (0.3, 14), (0.7, 0)])


def fall(b):
    """Le ali smettono di battere e viene giu'. L'ultima posa resta."""
    d = b.down / b.size
    clip = act(b, 1.0, (0.35,), [(0, 0), (0.08, -9), (0.35, -4), (1.0, -3)], [(0, 0), (0.09, 8), (0.36, -d - 2), (0.46, -d + 7), (0.58, -d), (1.0, -d)], [(0, 0), (0.09, -20), (0.3, 6), (0.42, 14), (0.58, 9), (1.0, 10)],
               flap=[(0, 1), (0.1, 1.4), (0.3, 0.3), (0.4, 0), (1.0, 0)], lift=[(0, 0), (0.12, 40), (0.3, 44), (0.42, b.limp * 1.15), (0.52, b.limp * 0.8), (0.64, b.limp), (1.0, b.limp)], rate=[(0, 1), (0.12, 1.4), (0.4, 0.5), (1.0, 0.5)],
               head=[(0, 0), (0.09, 12), (0.3, -10), (0.42, 13), (0.56, 7), (1.0, 8)], tail=0.0, legs=[(0, 0), (0.12, 24), (0.36, 48), (1.0, 48)], lid=[(0, 0), (0.05, 1), (0.16, 0.5), (0.4, 0.5), (0.62, 1), (1.0, 1)], crest=[(0, 0), (0.1, 20), (0.4, -26), (0.52, -10), (0.66, -17), (1.0, -17)],
               spin=[(0, 1), (0.1, 2.2), (0.36, 0.5), (0.7, 0.0), (1.0, 0.0)], sink=[(0, 0), (0.1, 0), (0.36, 1.05), (0.48, 0.9), (0.6, 1), (1.0, 1)])
    # A terra e' fermo del tutto: anche coda, zampe e ciuffo.
    t = clip["tracks"]
    still = np.clip(1 - np.linspace(0, 1, len(t["body.x"])) / 0.7, 0, 1)
    for chain in b.tails:
        for bone in chain:
            t[f"{bone}.giro"] = t[f"{bone}.giro"] * still + b.tail_rest.get(bone, 0.0) * (1 - still)
    for name in ("crest.giro",):
        t[name] = np.where(still > 0, t[name], t[name][-1])
    return clip


def rise(b, lying):
    """Sbatte le ali per terra, si stacca e si scrolla."""
    s = 1.1
    end = {name: float(values[-1]) for name, values in lying["tracks"].items()}
    back = act(b, s, (), 0.0, 0.0, [(0, 0), (0.55, 0), (0.63, 8), (0.71, -8), (0.79, 6), (0.88, -3), (s, 0)], flap=[(0, 0), (0.1, 0), (0.24, 1.3), (0.6, 1.5), (s, 1)], rate=[(0, 0.5), (0.3, 1.5), (s, 1)], spin=[(0, 0), (0.3, 2), (0.6, 2), (s, 1)],
               head=[(0, 0), (0.55, 0), (0.65, -7), (0.74, 7), (0.84, -3), (s, 0)], crest=0.0)
    t = back["tracks"]
    t["crest.giro"] = t["crest.giro"] * np.clip(np.linspace(0, 1, len(t["crest.giro"])) * 3, 0, 1)
    for chain in b.tails:
        for bone in chain:
            t[f"{bone}.giro"] = t[f"{bone}.giro"] * np.clip(np.linspace(0, 1, len(t[f"{bone}.giro"])) * 2, 0, 1)
    for name, v in end.items():
        if abs(v) < 1e-6:
            continue
        leave = [(0, v), (0.16, v), (0.32, v * 0.4), (0.42, 0), (s, 0)] if name.startswith("lid") else [(0, v), (0.16, v), (0.46, v * 0.12), (0.58, -0.1 * v), (0.74, 0), (s, 0)]
        t[name] = np.asarray(t.get(name, 0.0)) + keys(s, leave)
    return back


def clips(b, tail_rest=None, own=None):
    """own = i gesti di quel mostro solo, al posto di quelli di tutti."""
    b.tail_rest = tail_rest or {}
    own = own(b) if own else {}
    lying = own.get("cade") or fall(b)
    made = {"fermo": idle(b), "vola": fly(b), "sfreccia": dash(b), "stoccata": peck(b), "picchiata": dive(b), "raffica": gust(b), "posa": lay(b), "chiama": call(b), "festa": cheer(b),
            "colpito": hurt(b), "schiva": dodge(b), "balza": hop(b), "cade": lying, "si_rialza": rise(b, lying), **rig_moods.birds(act, b), **own}
    for title, clip in made.items():
        y = clip["tracks"]["body.y"]
        part = np.linspace(0, 1, len(y))
        share = {"cade": 1 - np.clip(part / 0.36, 0, 1), "si_rialza": np.clip(part / 0.45, 0, 1)}.get(title, np.ones(len(y)))
        clip["tracks"]["body.y"] = y + b.hover * share
    return made
