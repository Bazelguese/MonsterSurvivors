"""Le falci di Pipiferro usate come stampelle (stadio 1, che ancora non vola): ognuna resta dritta e rigida, la punta sta a
terra e la spalla le gira sopra."""

import numpy as np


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
