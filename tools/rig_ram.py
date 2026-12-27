"""I montoni. Non sono predatori: la schiena non si piega mai, tutto quello che fanno lo fanno con la testa e col peso.
Si impennano facendo perno sulle zampe dietro, si piantano su quelle davanti, la lana si gonfia e si schiaccia.

Qui c'e' solo come si muove un corpo cosi' (act, gait, settle). Che cosa fa ognuno sta in tre file, perche' sono tre
caratteri diversi: rig_ram_lamb (l'agnellino che saltella e cozza), rig_ram_charge (la carica), rig_ram_stone (la testa dura)."""

import numpy as np

from rig_moves import RATE, cycle, keys, paw
from rig_worm import flicker

FEET = ("fn", "ff", "hn", "hf")


class Ram:
    """Le misure che servono, prese dalle ossa della ricetta."""

    def __init__(self, bones, flame, low=0.5, burn=1.0, down=20.0, splay=(26.0, 19.0, -10.0, -8.0)):
        at = {b[0]: np.array(b[2], float) for b in bones}
        self.pivot, self.hip, self.shoulder = at["body"], (at["hn1"] + at["hf1"]) / 2, (at["fn1"] + at["ff1"]) / 2
        self.joints = {f: at[f + "1"] for f in FEET}
        self.flame, self.low, self.burn, self.down, self.splay = flame, low, burn, down, splay

    def turned(self, point, degrees):
        """Di quanto si sposta un punto (avanti, in su) se il corpo gira attorno al suo perno (+ = il muso scende)."""
        a = np.radians(degrees)
        fore, up = self.pivot[0] - point[0], self.pivot[1] - point[1]
        return fore * np.cos(a) + up * np.sin(a) - fore, -fore * np.sin(a) + up * np.cos(a) - up


def shake(start, end, much, middle=0.0, step=0.05, fade=True):
    """Un tremito o una scrollata, da infilare in mezzo ai momenti."""
    n = max(int(round((end - start) / step)), 2)
    return [(start + (end - start) * i / n, middle + (much if i % 2 else -much) * ((1 - 0.7 * i / n) if fade else 1.0)) for i in range(n + 1)]


def act(r, s, beats=None, x=0.0, y=0.0, rear=0.0, kneel=0.0, dive=0.0, head=0.0, reach=0.0, nod=0.0, puff=0.0, squash=0.0, front=0.0, back=0.0, fire=0.0, lid=0.0, ears=0.0, tail=0.0, wag=0.0, wags=4.0, feet=None, loop=False):
    """rear = si impenna (perno sulle zampe dietro), kneel = cede davanti (stesso perno), dive = si pianta sulle zampe davanti
    e alza il sedere; head = il muso che scende (gradi), reach e nod = la testa avanti e in giu' (pixel);
    puff = la lana gonfia, squash = schiacciato; front e back = quanto le zampe seguono il corpo invece di stare piantate
    (0-1); feet = {"fn.x": momenti}; tail = coda alzata, wag = di quanto scodinzola."""
    n = int(round(s * RATE)) + 1
    k = lambda p: keys(s, p)[:n] if isinstance(p, (list, tuple)) else np.full(n, float(p)) if np.isscalar(p) else np.asarray(p, float)
    up, low, over = k(rear), k(kneel), k(dive)
    turn = low + over - up
    hx, hy = r.turned(r.hip, low - up)
    sx, sy = r.turned(r.shoulder, over)
    t = {"body.x": k(x) - hx - sx, "body.y": k(y) - hy - sy, "body.giro": turn}
    fat, flat = k(puff), k(squash)
    for bone in ("body", "chest", "hips"):
        t[f"{bone}.lungo"], t[f"{bone}.largo"] = fat - flat, 1.4 * fat - 0.1 * flat
    t["head.giro"], t["head.x"], t["head.y"] = k(head), k(reach), -k(nod)
    t["ear_near.giro"], t["ear_far.giro"] = k(ears), -0.8 * k(ears)
    at = np.arange(n) / RATE
    t["tail1.giro"] = k(tail) + k(wag) * np.sin(2 * np.pi * at * max(round(s * wags), 1) / s)
    for bone in ("lid_near", "lid_far"):
        t[f"{bone}.lungo"] = k(lid)
    # La fiamma cresce anche in largo: allungata e basta diventa un filo.
    for bone, share in zip(r.flame, (0.6, 1.0)):
        t[f"{bone}.lungo"], t[f"{bone}.largo"] = share * r.burn * k(fire), 0.7 * share * r.burn * np.maximum(k(fire), 0)
    for foot in FEET:
        share = k(front if foot[0] == "f" else back)
        dx, dy = r.turned(r.joints[foot], turn)
        own = lambda what: k((feet or {}).get(f"{foot}.{what}", 0.0))
        t[f"{foot}.x"] = share * (dx + t["body.x"]) + own("x")
        t[f"{foot}.y"] = np.maximum(share * (dy + t["body.y"]) + own("y"), 0.0)
        t[f"{foot}.giro"] = share * turn + own("giro")
    clip = {"seconds": s, "loop": loop, "tracks": t}
    if beats is not None:
        clip["beats"] = beats
    return clip


def gait(r, s, starts, ground, stride, high, curl=14.0, late=0.8, lift=None, **how):
    """Un passo che gira in tondo: starts = quando si posa ogni zampa, lift(p) = quanto le zampe in aria salgono col corpo;
    gli altri sono quelli di act, come funzioni del giro (0-1)."""
    made = act(r, s, loop=True, **{name: cycle(s, f) if callable(f) else f for name, f in how.items()})
    for foot, start in zip(FEET, starts):
        for what, values in paw(s, start, ground, stride, high, curl, late).items():
            if what == "y" and lift is not None:
                values = values + np.where(values > 0, cycle(s, lift), 0.0)
            made["tracks"][f"{foot}.{what}"] = values
    made["stride"] = stride / ground
    return made


def settle(made, s, extra, leave=(0.14, 0.5)):
    """Si rialza: parte dall'ultima posa di chi e' caduto e ci somma quello che dice extra (un act)."""
    for name, values in made["tracks"].items():
        v = float(np.asarray(values)[-1])
        if abs(v) > 1e-6:
            extra["tracks"][name] = np.asarray(extra["tracks"].get(name, 0.0), float) + keys(s, [(0, v), (leave[0], v), (leave[1], 0.06 * v), (leave[1] + 0.12, 0), (s, 0)])
    for foot in FEET:
        extra["tracks"][f"{foot}.y"] = np.maximum(extra["tracks"][f"{foot}.y"], 0.0)
    return extra


def finish(r, made):
    return flicker(made, r.flame, low=r.low)
