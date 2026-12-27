"""Le ali di chi non ci vola: sulla schiena di chi cammina (le sfingi, la falena). Si aggiungono ai movimenti che
ci sono gia': ogni ala dice quali ossa ha e quanto le sente. In su = l'ala si alza."""

import numpy as np

from rig_moves import RATE, keys

# Per ogni movimento: (momento, quanto in su), con i secondi del movimento di partenza (si stirano su quelli veri).
BEATS = {
    "morde": [(0, 0), (0.3, 0.9), (0.36, 1.0), (0.47, -0.8), (0.62, -0.3), (0.74, -0.5), (1.0, 0.15), (1.15, 0)],
    "piomba": [(0, 0), (0.28, -0.5), (0.4, 1.2), (0.52, -0.7), (0.6, 0.9), (0.7, -0.9), (0.88, -0.4), (1.02, 0.8), (1.18, -0.3), (1.4, 0)],
    "soffia": [(0, 0), (0.24, 1.0), (0.35, -0.7), (0.62, -0.4), (0.95, 0.1), (1.15, 0)],
    "posa": [(0, 0), (0.22, 0.6), (0.35, -0.4), (0.64, -0.3), (0.95, 0.1), (1.15, 0)],
    "chiama": [(0, 0), (0.12, -0.5), (0.28, 1.2), (0.4, 0.8), (0.5, 1.1), (0.62, 0.8), (0.74, 1.1), (0.86, 0.9), (1.1, -0.2), (1.3, 0)],
    "incita": [(0, 0), (0.2, -0.6), (0.55, -0.7), (0.68, 1.2), (0.82, 0.2), (0.96, 1.0), (1.12, 0.1), (1.5, 0)],
    "colpito": [(0, 0), (0.08, 0.9), (0.22, -0.5), (0.4, 0.2), (0.68, 0)],
    "schiva": [(0, 0), (0.05, 0.4), (0.14, -0.8), (0.28, 0.6), (0.55, 0)],
    "balza": [(0, 0.4), (0.1, -0.9), (0.24, 0.9), (0.42, 0.7), (0.52, -0.4), (0.7, 0)],
    "cade": [(0, 0), (0.1, 0.8), (0.35, 0.6), (0.55, -0.9), (0.68, -0.6), (0.8, -0.7), (1.0, -0.7)],
    "si_rialza": [(0, -0.7), (0.2, -0.7), (0.5, 0.8), (0.64, -0.5), (0.76, 0.5), (0.9, -0.1), (1.05, 0)],
    "esulta": [(0, 0), (0.09, -0.5), (0.25, 1.1), (0.42, -0.4), (0.52, 0.2), (0.66, 0)],
    "trionfa": [(0, 0), (0.09, -0.5), (0.27, 1.2), (0.45, -0.4), (0.53, -0.3), (0.7, 1.0), (0.87, -0.3), (1.12, 0)],
    "sussulta": [(0, 0), (0.08, 0.9), (0.3, 0.5), (0.6, 0)],
}
# Lo stesso gesto ha un nome diverso in ogni famiglia.
BEATS["artiglia"] = BEATS["morde"]
BEATS["ruggisce"] = BEATS["soffia"]

# Quelli che girano in tondo: quanti colpi d'ala, quanto grandi, e attorno a dove.
ROUND = {"fermo": (1, 0.22, 0.0), "cammina": (1, 0.3, 0.05), "corre": (1, 0.55, 0.15), "galoppa": (1, 0.85, 0.3), "stanco": (1, 0.12, -0.55), "teme": (4, 0.07, -0.45), "pronto": (1, 0.16, 0.75)}


def late(values, seconds, loop):
    at = np.arange(len(values)) / RATE
    if loop:
        long = at[-1]
        return np.interp((at - seconds) % long, at, values)
    return np.interp(at - seconds, at, values)


def flap(clips, wings, round_=None):
    """wings = [(osso, gradi, ritardo, quanto si apre)]: gradi sotto zero per un'ala che nel disegno punta a sinistra;
    quanto si apre (facoltativo) = chi si vede di fronte apre e chiude le ali: si allungano e si accorciano.
    round_ = i giri di chi li vuole diversi."""
    turns = {**ROUND, **(round_ or {})}
    for title, clip in clips.items():
        s, loop = clip["seconds"], clip["loop"]
        n = int(round(s * RATE)) + 1
        if title in turns:
            times, much, middle = turns[title]
            up = middle + much * np.sin(2 * np.pi * times * np.linspace(0, 1, n))
        elif title in BEATS:
            points = BEATS[title]
            up = keys(s, [(t * s / points[-1][0], v) for t, v in points])
        else:
            continue
        for bone, degrees, after, *wide in wings:
            if wide:
                clip["tracks"][f"{bone}.lungo"] = wide[0] * np.minimum(late(up, after + 0.02, loop), 0.9)
            old = clip["tracks"].get(f"{bone}.giro")
            value = degrees * late(up, after, loop)
            clip["tracks"][f"{bone}.giro"] = value if old is None else value + np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(old)), old)
    return clips
