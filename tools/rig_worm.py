"""I bruchi e i vermi: chi avanza a onda, coi piedini o senza. Il corpo a pezzi (s1-s5, da davanti a dietro) e'
quello delle lumache (rig_snail), e anche i movimenti partono da li'; qui la testa fa quello che nelle lumache fanno
gli occhi sui gambi, e chi corre lo fa a balzi, raccolto e disteso, come un bruco che ha fretta.

Le ossa: body; s1-s5; leaf = la testa; f1-f3 i piedini (gli altri copiano, vedi feet); lid_far e lid_near.
Quello che sta sulla testa o sulla schiena (la fiamma) lo muove plant, come la pianta delle lumache."""

import numpy as np

import rig_snail
from rig_moves import RATE, keys, paw
from rig_snail import Snail, act, late

ROLES = {k: v for k, v in rig_snail.ROLES.items() if k != "slide"}
ROLES.update(hit="testata", gallop="balzella")


class Worm(Snail):
    """feet = {piedino in piu': (piedino che copia, ritardo in parte di giro)}; look = quanto la testa si piega;
    reach = di quanto si alza (pixel); low = quanto i pezzi davanti la seguono; gallop = (secondi, a terra, passo, quanto in alto);
    chin = quanto sono avanti il collo dal centro del corpo e il mento dal collo: chinandosi il mento non va sotto terra."""

    def __init__(self, plant, feet=None, look=0.6, reach=16.0, low=0.5, gallop=(0.34, 0.17, 62.0, 13.0), chin=(49.0, 56.0), **how):
        super().__init__(plant, **how)
        self.feet, self.look, self.reach, self.low, self.gallop, self.chin = feet or {}, look, reach, low, gallop, chin


def loop_keys(s, points):
    return keys(s, [(at * s, v) for at, v in points])


def bound(w):
    """Si raccoglie tutto, scatta disteso, atterra davanti e tira avanti il dietro."""
    s, ground, stride, high = w.gallop
    c = lambda *p: loop_keys(s, p)
    clip = act(w, s, (), eyes=c((0, -0.2), (0.3, 0.5), (0.6, 0.3), (0.85, -0.4), (1, -0.2)), look=c((0, 6), (0.25, -16), (0.6, 4), (0.85, 16), (1, 6)), bend=c((0, 3), (0.25, -8), (0.55, 1), (0.8, 9), (1, 3)),
               up=c((0, 0), (0.14, 1), (0.38, high), (0.55, high * 0.8), (0.78, 0), (1, 0)), bunch=c((0, 1.1), (0.14, 0.7), (0.36, -1.5), (0.6, -1.1), (0.84, 0.8), (1, 1.1)),
               whip=c((0, -8), (0.25, -26), (0.6, -30), (0.85, -4), (1, -8)), curl=c((0, 0), (0.3, -10), (0.8, 14), (1, 0)), open_=c((0, 0.2), (0.4, -0.3), (0.8, 0.5), (1, 0.2)), loop=True)
    t = clip["tracks"]
    for name, start in (("f3", 0.86), ("f2", 0.92), ("f1", 0.72)):
        for what, values in paw(s, start, ground, stride, high * 0.9, 16.0).items():
            t[f"{name}.{what}"] = values
    clip["stride"] = stride / ground
    return clip


def bash(w):
    """Si tira su davanti, resta un attimo in alto, e cala la testa addosso; poi un altro colpo piu' corto."""
    s = 1.2
    return act(w, s, (0.34, 0.46, 0.76, 1.06), eyes=[(0, 0), (0.12, -0.3), (0.3, 1.0), (0.36, 1.05), (0.46, -0.6), (0.58, 0.3), (0.68, -0.5), (0.78, -0.3), (1.06, 0.1), (s, 0)], look=[(0, 0), (0.3, -30), (0.36, -32), (0.46, 34), (0.58, 4), (0.68, 30), (0.8, 18), (1.06, -3), (s, 0)],
               lids=[(0, 0), (0.2, 0.35), (0.42, 0.3), (0.47, 0.8), (0.58, 0.35), (0.68, 0.8), (0.9, 0.1), (1.04, 0), (s, 0)], bend=[(0, 0), (0.3, -11), (0.36, -12), (0.46, 9), (0.58, 2), (0.68, 7), (0.8, 5), (1.06, -1), (s, 0)],
               ahead=[(0, 0), (0.32, -9), (0.38, -8), (0.46, 15), (0.76, 13), (1.06, 0), (s, 0)], bunch=[(0, 0), (0.3, 1.1), (0.37, 0.9), (0.46, -1.3), (0.6, -0.5), (0.69, -1.0), (0.86, -0.2), (1.06, 0.2), (s, 0)],
               whip=[(0, 0), (0.3, -18), (0.38, -26), (0.48, 34), (0.6, -6), (0.7, 24), (0.95, -8), (s, 0)], curl=[(0, 0), (0.32, 12), (0.48, -20), (0.7, -14), (s, 0)], open_=[(0, 0), (0.3, -0.3), (0.47, 0.9), (0.6, 0.2), (0.7, 0.6), (1.0, 0), (s, 0)], lift=[(0.38, 9), (0.95, -9)])


def heads(w, made):
    """Dagli occhi sui gambi alla testa: guardare in su o in giu' la piega, allungarsi la alza, e il collo la segue."""
    for title, clip in made.items():
        t = clip["tracks"]
        n = len(t["body.y"])
        get = lambda name: np.asarray(t.get(name, np.zeros(n)), float)
        lean, out = 0.5 * (get("kf.giro") + get("kn.giro")), 0.5 * (get("kf.lungo") + get("kn.lungo"))
        lean = np.clip(lean, -45, 45)
        t["leaf.giro"] = get("leaf.giro") + w.look * lean
        rise = w.reach * out
        t["leaf.y"] = get("leaf.y") + rise
        bend = get("body.giro")
        bend = np.where(bend > 0, 0.55 * bend, bend)
        t["body.giro"] = bend
        falls = w.chin[0] * np.sin(np.radians(bend)) + w.chin[1] * np.sin(np.radians(bend + t["leaf.giro"])) - t["leaf.y"] - get("body.y") - 3.0
        falls = np.clip(falls, 0.0, 30.0)
        falls = np.convolve(np.pad(falls, 3, mode="edge"), np.ones(7) / 7, "valid")
        t["leaf.y"] = t["leaf.y"] + 0.75 * falls
        t["body.y"] = get("body.y") + 0.25 * falls
        # Quando si tira su, i piedini lontani davanti si staccano con lui.
        front = 0.8 * np.maximum(rise, 0.0) * w.low + 0.8 * (w.chin[0] + w.chin[1]) * np.sin(np.radians(np.maximum(-bend, 0.0)))
        front = np.maximum(front - 5.0, 0.0)
        t["s1.y"] = get("s1.y") + w.low * np.maximum(rise, -3.0)
        for extra, (of, wait) in w.feet.items():
            for what in ("x", "y", "giro"):
                values = get(f"{of}.{what}")
                if title == "balzella" and what == "x":
                    values = 0.55 * values      # a balzi il piedino lontano non si stira: lo porta il corpo
                if clip["loop"] and wait:
                    at = np.linspace(0, 1, n)
                    values = np.interp((at - wait) % 1.0, at, values)
                t[f"{extra}.{what}"] = values + (front if what == "y" and of == "f1" else 0.0)
        for bone in ("kf", "kn", "ef", "en", "pf", "pn"):
            for what in ("lungo", "giro", "x", "y"):
                t.pop(f"{bone}.{what}", None)
    return made


def clips(w):
    made = rig_snail.clips(w, bash(w))
    made["testata"] = made.pop("frusta")
    del made["slitta"]
    made["balzella"] = bound(w)
    return heads(w, made)


# --- La fiamma ---

def fire(bones=("flame1", "flame2")):
    """La fiamma come pianta: si piega col colpo, e aperta si allarga e si allunga."""
    def plant(whip, curl, open_):
        return {f"{bones[0]}.giro": 0.4 * whip, f"{bones[1]}.giro": late(0.5 * whip, 0.05) + 0.35 * curl,
                f"{bones[0]}.lungo": 0.18 * open_, f"{bones[1]}.lungo": 0.3 * open_, f"{bones[0]}.largo": 0.10 * open_}
    return plant


def flicker(made, bones=("flame1", "flame2"), much=1.0, out=("cade", "si_rialza"), low=0.55):
    """La fiamma non sta mai ferma; quando chi la porta cade si abbassa quasi a spegnersi (low = di quanto)."""
    for title, clip in made.items():
        t, s = clip["tracks"], clip["seconds"]
        n = int(round(s * RATE)) + 1
        at, fast = np.linspace(0, 1, n), max(round(s * 3.2), 1)
        phase = 2 * np.pi * fast * at
        live = np.ones(n)
        if title in out:
            live = np.clip(1 - at / 0.6, 0, 1) if title == "cade" else np.clip((at - 0.2) / 0.5, 0, 1)
        for name, value in ((f"{bones[0]}.lungo", 0.07 * np.sin(phase)), (f"{bones[0]}.largo", -0.05 * np.sin(phase + 0.4)), (f"{bones[1]}.lungo", 0.12 * np.sin(phase + 1.2)),
                            (f"{bones[0]}.giro", 2.5 * np.sin(phase * 1.0 + 2.0)), (f"{bones[1]}.giro", 7.0 * np.sin(phase + 3.0))):
            old = np.asarray(t.get(name, np.zeros(n)), float)
            old = np.interp(at, np.linspace(0, 1, len(old)), old)
            t[name] = old * live + much * value * (0.3 + 0.7 * live) + ((-low if name.endswith("lungo") else 0.0) * (1 - live))
    return made


def slump(made, flat=0.26, wide=0.08, head=(12.0, -10.0)):
    """Chi non ha un davanti da far cadere si affloscia: il corpo si schiaccia, la testa scivola avanti e giu'.
    Le ossa del corpo sono sdraiate: largo e' l'altezza. head = (gradi, pixel)."""
    for title, points in (("cade", [(0, 0), (0.12, -0.3), (0.42, 1.12), (0.58, 0.9), (0.72, 1), (1, 1)]), ("si_rialza", [(0, 1), (0.2, 1), (0.55, -0.2), (0.75, 0.08), (0.9, 0), (1, 0)])):
        clip = made[title]
        t, n = clip["tracks"], int(round(clip["seconds"] * RATE)) + 1
        u = np.linspace(0, 1, n)
        down = np.interp(u, *zip(*points))
        for name, value in (("body.largo", -flat * down), ("body.lungo", wide * down), ("leaf.giro", head[0] * down), ("leaf.y", head[1] * down)):
            old = np.atleast_1d(np.asarray(t.get(name, 0.0), float))
            t[name] = np.interp(u, np.linspace(0, 1, len(old)), old) + value
    return made


# --- Chi tiene il davanti dritto come una colonna ---

COLUMN = (("c1", 0.30, 0.0), ("c2", 0.36, 0.05), ("c3", 0.34, 0.10))      # (osso, quanta parte, ritardo)
# La colonna quando cade: si piega in avanti fino a posare la testa.
FELL = {"c1": 42.0, "c2": 40.0, "c3": 18.0, "leaf": -44.0}


def column(made, lean=2.4, look=0.75, sway=3.0, fell=None, back=42.0):
    """Dai gesti del bruco a chi sta ritto: il busto che si china lo fa la colonna, un pezzo dopo l'altro, e la testa
    va con lei. Da fermo e in cammino ondeggia. fell = i gradi da caduto, back = di quanto il
    corpo scivola indietro intanto, perche' steso e' lungo il doppio."""
    fell = fell or FELL
    for title, clip in made.items():
        t, s = clip["tracks"], clip["seconds"]
        n = int(round(s * RATE)) + 1
        u = np.linspace(0, 1, n)
        def get(name):
            v = np.atleast_1d(np.asarray(t.get(name, 0.0), float))
            return np.interp(u, np.linspace(0, 1, len(v)), v)
        bend, turn = get("body.giro"), get("leaf.giro")
        alive = np.ones(n)
        down = np.zeros(n)
        if title == "cade":
            alive = np.clip(1 - u / 0.3, 0, 1)
            down = np.interp(u, [0, 0.10, 0.26, 0.56, 0.66, 0.78, 1], [0, -0.16, 0.1, 1.07, 0.92, 1, 1])
        elif title == "si_rialza":
            alive = np.clip((u - 0.65) / 0.3, 0, 1)
            down = np.interp(u, [0, 0.16, 0.62, 0.76, 0.88, 1], [1, 1, -0.06, 0.05, 0, 0])
        total = lean * bend + look * turn
        if title in ("testata", "piomba"):
            total = np.where(total > 0, 1.7 * total, total)      # il colpo arriva lontano
        times = max(int(round(s * 0.6)), 1) if title in ("fermo", "stanco", "pronto", "teme") else max(int(round(s * 1.2)), 1)
        for i, (bone, share, wait) in enumerate(COLUMN):
            value = share * total * alive
            if clip["loop"]:
                value = np.interp((u - wait) % 1.0, u, value) + sway * np.sin(2 * np.pi * (times * u - 0.16 * i)) * (1.0 if i < 2 else -1.4)
            else:
                value = np.interp(u - 0.5 * wait, u, value)
            t[f"{bone}.giro"] = value + np.interp(u - 0.4 * wait, u, down) * fell[bone]
        t["leaf.giro"] = 0.25 * turn * alive + np.interp(u - 0.06, u, down) * fell["leaf"]
        t["leaf.y"] = 0.35 * get("leaf.y") * alive
        t["leaf.x"] = 0.3 * get("leaf.x") * alive
        t["body.giro"] = 0.15 * bend * alive
        for bone in ("body", "f1", "f2", "f3", "ff1", "g2") if down.any() else ():
            t[f"{bone}.x"] = get(f"{bone}.x") - back * np.maximum(down, 0.0)
    return made
