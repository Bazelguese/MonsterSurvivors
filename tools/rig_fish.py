"""Chi nuota nell'aria: i pesci (il barracuda, poi lo squalo). Il volo e' quello dei colibri' (rig_bird), piu' composto,
con le pinne al posto delle ali; in piu' un'onda gli corre lungo il corpo fino alla coda, la bocca si apre quando attacca,
e chi ha gli anelli di corrente li vede pulsare, girare un poco e spegnersi quando cade."""

import numpy as np

import rig_bird
from rig_bird import Bird
from rig_moves import RATE, keys

ROLES = rig_bird.ROLES
# Quante onde in un giro (o in un gesto) e quanto grandi.
WAVES = {"fermo": (2, 0.6), "vola": (2, 1.1), "sfreccia": (2, 1.5), "stanco": (2, 0.4), "teme": (4, 0.4), "pronto": (2, 0.5)}
# Di quanto si apre la bocca (1 = tutta).
BITES = {
    "stoccata": [(0, 0), (0.24, 0.5), (0.36, 0.9), (0.47, -0.3), (0.54, 0.7), (0.61, -0.3), (0.67, 0.6), (0.74, -0.3), (0.95, 0.1), (1.15, 0)],
    "picchiata": [(0, 0), (0.3, 0.2), (0.56, 0.9), (0.7, -0.3), (0.78, 0.8), (0.88, -0.3), (1.1, 0), (1.4, 0)],
    "raffica": [(0, 0), (0.22, -0.3), (0.34, 1.0), (0.64, 0.8), (0.9, 0), (1.15, 0)], "posa": [(0, 0), (0.2, -0.2), (0.38, 0.7), (0.62, 0.5), (0.8, 0), (1.15, 0)],
    "chiama": [(0, 0), (0.12, -0.3), (0.3, 1.0), (0.45, 0.75), (0.6, 1.0), (0.86, 0.8), (1.1, 0), (1.3, 0)], "festa": [(0, 0), (0.2, -0.3), (0.55, -0.3), (0.7, 0.8), (0.86, 0.3), (1.0, 0.7), (1.3, 0), (1.5, 0)],
    "colpito": [(0, 0), (0.07, 0.9), (0.25, 0.3), (0.45, 0), (0.7, 0)], "cade": [(0, 0), (0.1, 0.8), (0.4, 0.2), (0.6, 0.5), (1.0, 0.45)], "si_rialza": [(0, 0.45), (0.3, 0.4), (0.6, -0.2), (0.9, 0), (1.2, 0)],
    "esulta": [(0, 0), (0.1, -0.2), (0.28, 0.9), (0.45, 0.2), (0.66, 0)], "trionfa": [(0, 0), (0.1, -0.2), (0.28, 0.9), (0.5, 0), (0.72, 0.8), (1.12, 0)], "sussulta": [(0, 0), (0.08, 0.6), (0.3, 0.2), (0.6, 0)],
}


class Fish:
    """spine = [(osso, gradi dell'onda, ritardo in giri)] dalla testa alla coda; fins = le pinne, come le ali di Bird;
    jaw = gradi di quando la bocca e' tutta aperta (in piu' del disegno) e shut = di quando e' chiusa; rings = [(osso, quanto gira)];
    tilt = quanto si inclina tutto il corpo; droop = {osso: gradi} come resta a terra; pace = quante onde rispetto al solito."""

    def __init__(self, spine, fins=(), jaw=10.0, shut=-3.0, rings=(), tilt=0.5, droop=None, hover=12.0, down=12.0, lids=("lid",), size=1.0, dive=30.0, pace=1.0, dim=0.3):
        self.spine, self.jaw, self.shut, self.rings, self.tilt, self.droop, self.pace, self.dim = spine, jaw, shut, rings, tilt, droop or {}, pace, dim
        self.bird = Bird(wings=list(fins), beats=5, tails=(), legs=(), hover=hover, down=down, lids=lids, size=size, limp=-24.0, dive=dive)


def clips(f):
    made = rig_bird.clips(f.bird)
    for title, clip in made.items():
        t, s = clip["tracks"], clip["seconds"]
        n = int(round(s * RATE)) + 1
        u = np.linspace(0, 1, n)
        bite = np.zeros(n)
        if title in BITES:
            points = BITES[title]
            bite = keys(s, [(at * s / points[-1][0], v) for at, v in points])[:n]
        elif clip["loop"]:
            bite = 0.12 * np.sin(2 * np.pi * u)
        t["body.giro"] = np.asarray(t["body.giro"], float) * f.tilt
        t["head.giro"] = np.asarray(t["head.giro"], float) * 0.7
        t["jaw.giro"] = np.where(bite > 0, bite * f.jaw, -bite / 0.3 * f.shut)
        # Chi e' caduto resta fermo; chi si rialza ricomincia piano.
        alive = {"cade": np.clip(1 - u / 0.55, 0, 1), "si_rialza": np.clip((u - 0.25) / 0.4, 0, 1)}.get(title, np.ones(n))
        times, much = WAVES.get(title, (max(round(s * 1.6), 1), 1.0))
        if clip["loop"]:
            times = max(int(round(times * f.pace)), 1)
        # La coda va anche dietro a come si gira il corpo: ci arriva dopo.
        lag = np.asarray(t["body.giro"], float)
        for i, (bone, degrees, after) in enumerate(f.spine):
            old = np.asarray(t.get(f"{bone}.giro", np.zeros(n)), float)
            at = np.arange(n) / RATE
            behind = np.interp(at - 0.05 * (i + 1), at, lag) - lag if not clip["loop"] else 0.0
            t[f"{bone}.giro"] = old + alive * (much * degrees * np.sin(2 * np.pi * (times * u - after)) + 0.35 * behind) + (1 - alive) * f.droop.get(bone, 0.0)
        for i, (bone, swing) in enumerate(f.rings):
            quick = max(round(s * 3.4), 1)
            pulse = np.sin(2 * np.pi * (quick * u - 0.23 * i))
            t[f"{bone}.giro"] = alive * swing * np.sin(2 * np.pi * (times * u - 0.2 * i))
            t[f"{bone}.lungo"] = alive * (0.05 * pulse + 0.10 * np.maximum(bite, 0)) - (1 - alive) * f.dim
            t[f"{bone}.largo"] = alive * (0.05 * np.sin(2 * np.pi * (quick * u - 0.23 * i) + 1.9) + 0.08 * np.maximum(bite, 0)) - (1 - alive) * f.dim * 0.7
    return made
