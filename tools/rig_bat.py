"""Quello che i tre pipistrelli hanno in comune: il morso, le falci d'acciaio che sferzano, e (stadio 1, che ancora non vola)
le falci usate come stampelle: ognuna resta dritta e rigida, la punta sta a terra e la spalla le gira sopra."""

import numpy as np

from rig_heavy import more

BITE = {
    "stoccata": [(0, 0), (0.24, -0.8), (0.42, -1), (0.47, 0.5), (0.54, -0.7), (0.6, 0.5), (0.67, -0.7), (0.73, 0.5), (0.95, 0), (1.15, 0)],
    "picchiata": [(0, 0), (0.36, -0.6), (0.62, -1), (0.69, 0.5), (0.9, 0.3), (1.1, 0), (1.4, 0)],
    "raffica": [(0, 0), (0.2, 0.3), (0.33, -1), (0.62, -0.85), (0.9, 0), (1.15, 0)],
    "chiama": [(0, 0), (0.12, 0.3), (0.28, -1), (0.42, -0.7), (0.55, -1), (0.7, -0.7), (0.86, -0.9), (1.08, 0), (1.3, 0)],
    "festa": [(0, 0), (0.55, 0.3), (0.7, -0.9), (1.0, -0.6), (1.25, 0), (1.5, 0)],
    "colpito": [(0, 0), (0.07, -0.9), (0.3, 0.3), (0.7, 0)],
}
SLASH = {
    "stoccata": [(0, 0), (0.28, 34), (0.38, 38), (0.46, -72), (0.54, -20), (0.6, -64), (0.67, -20), (0.73, -60), (0.95, 6), (1.15, 0)],
    "picchiata": [(0, 0), (0.42, 26), (0.58, 34), (0.68, -66), (0.88, -40), (1.08, 8), (1.4, 0)],
    "raffica": [(0, 0), (0.22, 30), (0.35, -40), (0.6, -24), (0.95, 0), (1.15, 0)],
    "festa": [(0, 0), (0.55, 16), (0.7, -34), (0.86, 4), (1.0, -24), (1.3, 0), (1.5, 0)],
}


def bite(made, much=7.0):
    for title, points in BITE.items():
        more(made, title, jaw_y=[(t, v * much) for t, v in points])
    return made


def slash(made, blades=(("blade_near", 1.0), ("blade_far", 0.8))):
    for title, points in SLASH.items():
        for bone, much in blades:
            more(made, title, **{f"{bone}_giro": [(t, v * much) for t, v in points]})
    return made


def stilts(made, blades, pivot, body="body"):
    """blades = {zampa: (osso, spalla, punta)}: la falce non si stira mai. Se la spalla si abbassa la punta scivola in fuori."""
    for clip in made.values():
        t = clip["tracks"]
        n = len(np.asarray(t[f"{body}.y"]))
        get = lambda name: np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(v)), v) if len(v := np.atleast_1d(np.asarray(t.get(name, 0.0), float))) else None
        turn = np.radians(get(f"{body}.giro"))
        tall, wide = 1 + get(f"{body}.lungo"), 1 + get(f"{body}.largo")
        for foot, (bone, (sx, sy), (tx, ty)) in blades.items():
            fore, up = (pivot[0] - sx) * wide, (pivot[1] - sy) * tall
            x = fore * np.cos(turn) + up * np.sin(turn) + get(f"{body}.x")
            y = -fore * np.sin(turn) + up * np.cos(turn) + get(f"{body}.y")
            long = np.hypot(tx - sx, ty - sy)
            dx, dy = (pivot[0] - tx) + get(f"{foot}.x") - x, (pivot[1] - ty) + get(f"{foot}.y") - y
            far = np.hypot(dx, dy)
            side = np.where(dx >= 0, 1.0, -1.0)
            dx = np.where(far < long, side * np.sqrt(np.maximum(long ** 2 - dy ** 2, 0.0)), dx)
            # Dalla direzione di sempre a quella che serve; il segno: positivo = quello che sta davanti va giu'.
            now, rest = np.arctan2(-dx, -dy), np.arctan2(-(sx - tx), -(sy - ty))
            t[f"{bone}.giro"] = np.degrees(np.unwrap(now - rest)) - np.degrees(turn)
            for what in ("x", "y", "giro"):
                t.pop(f"{foot}.{what}", None)
    return made
