"""Quello che i tre disegni dell'upupa hanno in comune: la fiamma che non sta mai ferma, le cose ripiegate che si aprono (le lingue
del ventaglio, l'ala lontana) e il passo da uccello, con la testa che resta indietro e poi scatta avanti. I gesti di ognuno stanno
nel suo file: rig_hoopoe_chick, rig_hoopoe_dancer, rig_hoopoe_sun."""

import numpy as np

from rig_four import TAU, book, curve
from rig_moves import RATE

GONE = -0.985


def add(clip, track, values):
    old = clip["tracks"].get(track, 0.0)
    clip["tracks"][track] = np.asarray(old, float) + values


def folded(clip, bone, grown):
    """Un pezzo che da fermo non c'e': grown = quanto e' grande (0 = sparito, 1 = intero), delle stesse proporzioni."""
    less = np.clip(grown, 0.0005, None) - 1.0
    clip["tracks"][f"{bone}.lungo"], clip["tracks"][f"{bone}.largo"] = less, 1.4 * less


def writer(r, finish):
    """Come book, ma ogni momento passa da finish(titolo, movimento, extra): extra sono le righe con questi nomi in piu'."""
    made, do = book(r)

    def write(title, s=None, loop=False, extra=None, **how):
        do(title, s, loop, **how)
        clip = made[title]
        lines = {}
        for name, line in (extra or {}).items():
            if name in ("fire", "glow") and isinstance(line, str) and not loop:
                # Il fuoco comincia e finisce intero (1), non spento.
                line = " ".join(([] if line.startswith("0:") else ["0:1"]) + [line] + ([] if float(line.split()[-1].split(":")[0]) >= clip["seconds"] - 1e-6 else [f"{clip['seconds']}:1"]))
            lines[name] = curve(clip["seconds"], line, loop)
        finish(title, clip, lines)
    return made, write


def embers(clip, tongues, much=1.0, life=None):
    """La fiamma viva: tongues = {osso: (gradi, allungo, giri al secondo, ritardo)}. much puo' essere una curva (0 = spenta).
    Nei movimenti che finiscono comincia e finisce da ferma."""
    s = clip["seconds"]
    n = int(round(s * RATE)) + 1
    u = np.linspace(0, 1, n)
    gate = 1.0 if clip["loop"] else np.clip(np.minimum(u, 1 - u) * 8, 0, 1)
    force = gate * much if life is None else gate * much * life
    for bone, (degrees, longer, rate, late) in tongues.items():
        one, two = max(round(s * rate), 1), max(round(s * rate * 1.7), 2)
        wave = 0.7 * np.sin(TAU * (one * u - late)) + 0.45 * np.sin(TAU * (two * u - 1.9 * late + 0.2))
        lick = 0.7 * np.sin(TAU * (two * u - late * 1.3)) + 0.4 * np.sin(TAU * (one * u - late + 0.4))
        add(clip, f"{bone}.giro", force * degrees * wave)
        add(clip, f"{bone}.lungo", force * longer * lick)


def bob(much, times=2, snap=0.32, shift=0.0):
    """La testa dei piccioni e delle upupe: resta ferma sul posto mentre il corpo va avanti, poi scatta a raggiungerlo."""
    def how(p):
        q = (p * times - shift) % 1.0
        if q < snap:
            v = q / snap
            return much * (2 * v * v * (3 - 2 * v) - 1)
        return much * (1 - 2 * (q - snap) / (1 - snap))
    return how
