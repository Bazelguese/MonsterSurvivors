"""Quello che Scavino e Drusore hanno in comune: la trivella che gira, i cristalli che suonano, il modo di attaccare (si siedono
indietro, la trivella parte, scattano e trapanano) e quello di nuotare nella terra. Tutto il resto e' di ognuno:
rig_mole_worker (Scavino) e rig_mole_geode (Drusore). Il cucciolo, Ciottolo, sta in rig_mole_stone."""

import numpy as np

import rig_moves
from rig_core import RES, Part, cut, poly_mask, segment_distance
from rig_moves import RATE, cycle, keys, square, wave

# "dig" = segue il domatore mezza sepolta (Davide, 2026-12-27): nel gioco il corpo sta sotto terra fino al fianco.
ROLES = {**rig_moves.ROLES, "hit": "trapana", "dig": "scava"}
CRYSTALS = ("c1", "c2", "c3", "c4", "c5", "c6")


def spinning(src, shape, marks_x, last, base, block, ink):
    """I tre disegni della trivella che gira: gli anelli del disegno vero scorrono verso la punta, la
    sagoma no. marks_x = dove cadono gli anelli, dalla punta alla base; last = fin dove si puo' copiare
    (oltre c'e' la testa); base = il pezzo che sta sotto la testa."""
    real = cut(src, shape)
    solid = real[..., 3] > 0.5
    marks_q = [3.0, 2.0, 1.0, 0.0]
    columns = np.nonzero(solid.any(0))[0]
    top = {c: np.nonzero(solid[:, c])[0].min() for c in columns}
    low = {c: np.nonzero(solid[:, c])[0].max() for c in columns}
    parts = []
    for turn in range(3):
        out = np.zeros_like(src)
        for c in columns:
            q = np.interp((c + 0.5) / RES, marks_x, marks_q) - turn / 3.0
            if q < 0:
                q += 1.0
            there = int(np.clip(np.interp(q, marks_q[::-1], marks_x[::-1]) * RES, columns[0], last * RES))
            rows = np.arange(top[c], low[c] + 1)
            share = (rows - top[c]) / max(low[c] - top[c], 1)
            out[rows, c] = real[np.round(top[there] + share * (low[there] - top[there])).astype(int), there]
        part = Part("show_" + "abc"[turn], ["show_" + "abc"[turn]], block, ink)
        part.fill(base, ink)
        part.under = out
        parts.append(part)
    return parts


def inside(shape, p):
    """1 dentro la forma, 0 da 4 pixel fuori in poi."""
    far = np.min([segment_distance(p, shape[k], shape[(k + 1) % len(shape)]) for k in range(len(shape))], 0)
    mask = poly_mask(shape)
    at = np.clip((p * mask.shape[0] / 256).astype(int), 0, mask.shape[0] - 1)
    return np.where(mask[at[:, 1], at[:, 0]] > 0.5, 1.0, np.clip(1 - far / 4.0, 0, 1))


def drill():
    """Si siede indietro, la trivella parte, scatta e trapana spingendo, poi si stacca."""
    s = 1.4
    k = lambda *p: keys(s, p)
    on, off = 0.16, 1.02
    push = [(0.56, 8), (0.61, 12), (0.66, 9), (0.71, 13), (0.76, 9), (0.81, 13), (0.86, 10), (0.9, 12)]
    t = {
        "body.x": k((0, 0), (0.34, -14), (0.44, -15), (0.56, 16), (0.9, 18), (1.2, -2), (s, 0)),
        "body.y": k((0, 0), (0.34, -7), (0.44, -8), (0.5, 9), (0.57, -3), (0.9, -4), (1.2, 1), (s, 0)),
        "body.giro": k((0, 0), (0.36, -7), (0.44, -8), (0.56, 7), (0.9, 8), (1.2, -1), (s, 0)),
        "hips.y": k((0, 0), (0.4, -3), (0.56, 4), (0.9, 3), (s, 0)), "chest.x": k((0, 0), (0.4, -4), (0.56, 6), (0.9, 7), (s, 0)),
        "head.giro": k((0, 0), (0.36, -15), (0.44, -17), (0.55, 3), (0.62, 0), (0.7, 4), (0.78, 0), (0.86, 4), (1.15, -4), (s, 0)),
        "head.x": k((0, 0), (0.4, -7), *push, (1.12, 0), (s, 0)), "head.y": k((0, 0), (0.4, 4), (0.56, -2), (0.9, -3), (1.12, 1), (s, 0)),
        "drill.via": sum(square(s, on, off, 9.0, turn) for turn in range(3)),
        "ruff.giro": k((0, 0), (0.4, 14), (0.56, -16), (0.7, -8), (0.9, -12), (1.15, 5), (s, 0)),
        "crest.giro": k((0, 0), (0.4, 8), (0.56, -20), (0.9, -16), (1.15, 4), (s, 0)),
        "fn.x": k((0, 0), (0.42, 0), (0.52, 24), (0.57, 28), (1.0, 28), (1.12, 8), (1.22, 0), (s, 0)),
        "fn.y": k((0, 0), (0.42, 0), (0.5, 22), (0.57, 0), (1.0, 0), (1.1, 9), (1.2, 0), (s, 0)),
        "fn.giro": k((0, 0), (0.42, 0), (0.5, -24), (0.57, 0), (s, 0)),
        "ff.x": k((0, 0), (0.4, 0), (0.5, 22), (0.55, 24), (1.06, 24), (1.18, 6), (1.28, 0), (s, 0)),
        "ff.y": k((0, 0), (0.4, 0), (0.48, 20), (0.55, 0), (1.06, 0), (1.16, 8), (1.26, 0), (s, 0)),
        "ff.giro": k((0, 0), (0.4, 0), (0.48, -22), (0.55, 0), (s, 0)),
        "hn.giro": k((0, 0), (0.44, 0), (0.56, 14), (0.9, 12), (1.05, 0), (s, 0)), "hn.y": k((0, 0), (0.44, 0), (0.56, 2), (0.9, 2), (1.05, 0), (s, 0)),
    }
    for turn, name in enumerate("abc"):
        t[f"show_{name}.lungo"] = square(s, on, off, 9.0, turn)
    for at, name in enumerate(("c1", "c2", "c3", "c4", "c5", "c6")):
        shake = [(0.56 + 0.05 * n, (2.6 if (n + at) % 2 else -2.6)) for n in range(8)]
        t[f"{name}.giro"] = k((0, 0), (0.44, 0), *shake, (1.02, 0), (s, 0))
    return {"seconds": s, "loop": False, "beats": (0.44, 0.56, 0.94, 1.26, 0.03, 0.05), "tracks": t}


def swim():
    """Nuota nella terra: le zampone davanti si danno il cambio, escono avanti e tirano indietro; la
    trivella apre la strada. Le zampe dietro non si vedono. Quanto sta sotto lo decide il gioco."""
    s = 0.56
    c = lambda f: cycle(s, f)
    t = {
        "body.y": c(wave(5.0, 0.05, 2, 1.0)), "body.giro": c(wave(4.0, 0.0, 2, -5.0)), "chest.giro": c(wave(3.0, 0.1, 1)), "chest.y": c(wave(2.0, 0.12, 2)), "hips.y": c(wave(3.0, 0.3, 2)),
        "head.giro": c(wave(4.5, 0.2, 2, -3.0)), "head.y": c(wave(2.0, 0.15, 2, 2.0)), "head.x": c(wave(3.0, 0.3, 2, 3.0)),
        "ruff.giro": c(wave(7.0, 0.35, 2, 4.0)), "crest.giro": c(wave(-6.0, 0.4, 2, -4.0)),
        "drill.via": sum(square(s, 0.0, s, 3 / s, turn) for turn in range(3)),
    }
    for turn, name in enumerate("abc"):
        t[f"show_{name}.lungo"] = square(s, 0.0, s, 3 / s, turn)
    for at, name in enumerate(CRYSTALS):
        t[f"{name}.giro"] = c(wave(1.6, 0.17 * at, 3))
    for name, start, middle, wide in (("fn", 0.0, 24.0, 38.0), ("ff", 0.5, 14.0, 22.0)):
        # 0-0.5 tira sotto terra, da davanti a dietro; 0.5-1 torna passando bassa ed esce davanti. Alta sotto la spalla si accartocciava.
        t[f"{name}.x"] = c(lambda p, k=start, m=middle, w=wide: m + w * np.cos(2 * np.pi * ((p - k) % 1.0)))
        t[f"{name}.y"] = c(lambda p, k=start: 10.0 + 24.0 * np.cos(2 * np.pi * ((p - k - 0.92) % 1.0)))
        t[f"{name}.giro"] = c(lambda p, k=start: 10.0 - 30.0 * np.cos(2 * np.pi * ((p - k) % 1.0) - 0.8))
    for name in ("hn", "hf"):
        t[f"{name}.x"] = c(wave(10.0, 0.0 if name == "hn" else 0.5, 1, -8.0))
    return {"seconds": s, "loop": True, "stride": 470.0, "tracks": t}


def spin(clip, on, off, rate=9.0):
    """La trivella gira da on a off (secondi)."""
    t, s = clip["tracks"], clip["seconds"]
    t["drill.via"] = sum(square(s, on, off, rate, turn) for turn in range(3))
    for turn, name in enumerate("abc"):
        t[f"show_{name}.lungo"] = square(s, on, off, rate, turn)


def ring(clip, *hits, much=2.6, late=0.0):
    """I cristalli suonano: a ogni colpo (secondi) tremano e si spengono; late = di quanto ognuno parte dopo quello prima."""
    s = clip["seconds"]
    t = np.arange(int(round(s * RATE)) + 1) / RATE
    for at, name in enumerate(CRYSTALS):
        total = np.zeros(len(t))
        for hit in hits:
            since = t - hit - late * at
            total += np.where(since > 0, much * np.exp(-6.0 * np.maximum(since, 0)) * np.sin(2 * np.pi * 9.0 * since) * (1 if at % 2 else -1), 0.0)
        clip["tracks"][f"{name}.giro"] = total * np.clip((s - t) / 0.1, 0, 1)


def hum(clip, much=1.6, times=12, late=0.17):
    """I cristalli tremano sempre, in un movimento che gira in tondo."""
    for at, name in enumerate(CRYSTALS):
        clip["tracks"][f"{name}.giro"] = cycle(clip["seconds"], wave(much, late * at, times))
