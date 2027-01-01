"""Il ginocchio di chi e' steso o accucciato: se finirebbe sotto terra il piede si allontana dall'anca e la gamba si distende, finche' il
ginocchio resta sopra. Lo si chiede dalla ricetta, per i soli momenti che ne hanno bisogno."""

import numpy as np

from rig_ant import Shell, soft

TALL = 256.0


def _knee(hip, end, thigh, shin, way):
    """Dove il gioco mette il ginocchio (rig_body.gd, _place_legs); y in su."""
    dx, dy = end[0] - hip[0], end[1] - hip[1]
    far = np.maximum(np.hypot(dx, dy), abs(thigh - shin) + 0.5)
    longer = np.maximum(far / (thigh + shin), 1.0)
    a, b = thigh * longer, shin * longer
    bend = np.arccos(np.clip((a * a + far * far - b * b) / (2 * a * far), -1, 1))
    turn = np.arctan2(dy, dx) - bend * way
    return hip[0] + a * np.cos(turn), hip[1] + a * np.sin(turn)


def lifted(made, bones, legs, titles, lowest, most=1.3):
    """lowest = la quota piu' bassa del ginocchio (il suo mezzo, da terra); most = quanto si puo' stirare la gamba."""
    shell = Shell(bones)
    for title in titles:
        clip = made[title]
        t = clip["tracks"]
        done, n = shell.pose(clip), len(np.asarray(t["body.y"]))
        for upper, lower, paw, way in legs:
            foot = upper[:-1]
            a, b, c = shell.at[upper], shell.at[lower], shell.at[paw]
            thigh, shin = np.hypot(*(b - a)), np.hypot(*(c - b))
            hip = shell.where(done, shell.parent[upper], (a[0], TALL - a[1]))
            x, y = (np.asarray(t.get(f"{foot}.{k}", np.zeros(n)), float) for k in "xy")
            out = np.sign(np.median(c[0] - x - hip[0])) or 1.0
            push = np.zeros(n)
            for _ in range(60):
                bad = _knee(hip, (c[0] - x + out * push, c[1] + y), thigh, shin, way)[1] < lowest
                bad &= np.hypot(c[0] - x + out * push - hip[0], c[1] + y - hip[1]) < most * (thigh + shin)
                if not bad.any():
                    break
                push += 1.5 * bad
            if push.any():
                t[f"{foot}.x"] = x - out * soft(push, 1.5, clip["loop"])
    return made
