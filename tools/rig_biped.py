"""Chi sta in piedi su due gambe con due braccia: la falena, il coniglio, l'elefante. I gesti sono quelli di Rampasso
(rig_rampasso), misurati sul corpo di ognuno; il passo, la caduta e come si rialza si fanno qui, dalle sue misure.

Le ossa: body (il bacino), chest, head, jaw; an1-3 e af1-3 le braccia (vicino, lontano); hn1-3 e hf1-3 le gambe; e chi
le ha: ear_near, ear_far, ruff, tail1-3, lid_near, lid_far, jaw."""

import numpy as np

import rig_moods
import rig_moves
import rig_rampasso as ram
from rig_moves import RATE, keys

ROLES = ram.ROLES
SMALL = 70.0       # quanto sono lunghe le gambe di Rampasso, su cui sono scritti i gesti


class Biped:
    """hip = quanto e' alto il bacino (pixel), thick = mezzo spessore del busto steso a terra; walk, run, gallop =
    (secondi, passo, quanto alza i piedi, quanto pende avanti, quota a terra, volo); gains e stance come in rig_moves.tuned;
    shut = di quanto gira la mascella per chiudersi; lying = tracce in piu' per la posa a terra; sag = la testa a terra;
    kneel = chi non puo' stendersi (ha le ali grandi) resta in ginocchio, col bacino giu' di questa parte dell'altezza;
    flat = di quanto si gira il busto per stendersi (meno per chi e' disegnato gia' curvo)."""

    def __init__(self, hip, thick, walk=(0.95, 46.0, 14.0, 4.0, 0.6), run=(0.5, 66.0, 26.0, 13.0, 0.42), gallop=(0.4, 68.0, 34.0, 20.0, 0.27, 14.0), gains=None, stance=None, shut=0.0, lying=None, sag=-52.0, kneel=0.0, flat=84.0):
        self.hip, self.thick, self.walk, self.run, self.gallop = hip, thick, walk, run, gallop
        self.gains, self.stance, self.shut, self.lying, self.sag, self.kneel, self.flat = gains or {}, stance or {}, shut, lying or {}, sag, kneel, flat


def fall(b):
    """Le ginocchia cedono, resta un attimo li', poi il petto va giu' in avanti."""
    s = 1.0
    k = lambda *p: keys(s, p)
    low, down = 0.46 * b.hip, b.hip - b.thick
    early = 0.7 * (84.0 - b.flat) / 84.0      # chi e' gia' curvo mette avanti le mani prima, se no toccano sotto terra
    shut = k((0, 0), (0.05, 0.8), (0.2, 0.4), (0.5, 0.6), (0.72, 1), (s, 1))
    end = {"chest.giro": 4.0, "head.giro": b.sag, "jaw.giro": 0.6 * b.shut, "an1.giro": -150.0, "an2.giro": 34.0, "an3.giro": 10.0, "af1.giro": -118.0, "af2.giro": -10.0, "af3.giro": 0.0, "tail1.giro": -40.0, "tail2.giro": -14.0,
           "ear_near.giro": -26.0, "ruff.giro": 6.0}
    for name in ("an1.giro", "af1.giro"):
        end[name] += 84.0 - b.flat      # le braccia finiscono stese davanti comunque sia il busto
    end.update(b.lying)
    e = lambda name, *p: k((0, 0), *[(t, end[name] * v) for t, v in p], (s, end[name]))
    t = {
        "body.y": k((0, 0), (0.08, 3), (0.32, -low), (0.42, -low + 2), (0.62, -down - 2), (0.7, -down + 3), (0.8, -down), (s, -down)), "body.x": k((0, 0), (0.08, -7), (0.35, -4), (0.62, 12), (s, 12)),
        "body.giro": k((0, 0), (0.08, -9), (0.32, 12), (0.42, 15), (0.62, b.flat + 4), (0.7, b.flat - 4), (0.8, b.flat), (s, b.flat)), "chest.giro": e("chest.giro", (0.08, -2.0), (0.34, 3.0), (0.62, 1.4), (0.8, 1.0)),
        "head.giro": k((0, 0), (0.08, -14), (0.22, 16), (0.4, 10), (0.64, end["head.giro"] * 1.1), (0.74, end["head.giro"] * 0.92), (0.84, end["head.giro"]), (s, end["head.giro"])),
        "jaw.giro": e("jaw.giro", (0.06, -0.2), (0.4, 0.4), (0.7, 1.0)),
        "an1.giro": e("an1.giro", (0.08, 0.2), (0.34, 0.05 + early), (0.5, 0.5 + 0.6 * early), (0.66, 1.0)), "an2.giro": e("an2.giro", (0.1, -0.8), (0.36, 0.2), (0.66, 1.0)), "an3.giro": e("an3.giro", (0.36, -1.0), (0.66, 1.0)),
        "af1.giro": e("af1.giro", (0.08, 0.25), (0.34, 0.05 + early), (0.52, 0.5 + 0.6 * early), (0.68, 1.0)), "af2.giro": e("af2.giro", (0.1, 2.0), (0.36, -0.5), (0.66, 1.0)), "af3.giro": k((0, 0), (s, end["af3.giro"])),
        "tail1.giro": e("tail1.giro", (0.12, -0.3), (0.36, 0.3), (0.66, 1.1), (0.82, 1.0)), "tail2.giro": e("tail2.giro", (0.14, -0.8), (0.4, -0.5), (0.7, 1.4), (0.86, 1.0)),
        "ear_near.giro": e("ear_near.giro", (0.1, 1.2), (0.4, -0.5), (0.7, 1.2), (0.84, 1.0)), "ruff.giro": k((0, 0), (0.6, end["ruff.giro"] * 2), (s, end["ruff.giro"])), "lid_near.lungo": shut, "lid_far.lungo": shut,
    }
    for name, late in (("hn", 0.0), ("hf", 0.03)):
        t[f"{name}.x"] = k((0, 0), (0.3 + late, -0.42 * b.hip), (0.44, -0.44 * b.hip), (0.62, -0.92 * b.hip + 12), (s, -0.92 * b.hip + 12))
        t[f"{name}.y"] = k((0, 0), (0.3 + late, 5), (0.62, 9), (s, 9))
        t[f"{name}.giro"] = k((0, 0), (0.3 + late, 30), (0.44, 34), (0.62, 58), (s, 58))
    for name in b.lying:
        if name not in t:
            t[name] = k((0, 0), (0.35, 0), (0.62, 1.1 * end[name]), (0.74, 0.92 * end[name]), (0.84, end[name]), (s, end[name]))
    return {"seconds": s, "loop": False, "beats": (0.35,), "tracks": t}


def kneel(b):
    """Cade in ginocchio e resta li', piegato in avanti, con la testa e le braccia che pendono."""
    s = 1.0
    k = lambda *p: keys(s, p)
    low = b.kneel * b.hip
    end = {"body.giro": 24.0, "chest.giro": 22.0, "head.giro": 26.0, "jaw.giro": 0.6 * b.shut, "an1.giro": 14.0, "an2.giro": 8.0, "an3.giro": 14.0, "af1.giro": 6.0, "af2.giro": 6.0, "af3.giro": 14.0, "tail1.giro": -20.0, "tail2.giro": -10.0, "ear_near.giro": 20.0, **b.lying}
    t = {name: k((0, 0), (0.09, -0.35 * v), (0.36, 0.5 * v), (0.54, 1.16 * v), (0.68, 0.94 * v), (0.8, v), (s, v)) for name, v in end.items()}
    t["body.y"] = k((0, 0), (0.08, 3), (0.34, -low), (0.42, -low + 3), (0.52, -low), (s, -low))
    t["body.x"] = k((0, 0), (0.08, -7), (0.35, -2), (0.6, 4), (s, 4))
    t["lid_near.lungo"] = t["lid_far.lungo"] = k((0, 0), (0.05, 0.8), (0.2, 0.4), (0.5, 0.6), (0.72, 1), (s, 1))
    for name, late, far in (("hn", 0.0, -0.52), ("hf", 0.03, -0.42)):
        t[f"{name}.x"] = k((0, 0), (0.32 + late, far * b.hip), (s, far * b.hip))
        t[f"{name}.y"] = k((0, 0), (0.32 + late, 7), (s, 7))
        t[f"{name}.giro"] = k((0, 0), (0.32 + late, 44), (s, 44))
    return {"seconds": s, "loop": False, "beats": (0.35,), "tracks": t}


def rise(b, lying):
    """Si puntella sulle braccia, porta sotto le ginocchia, si alza; in piedi scuote la testa."""
    s = 1.3
    k = lambda *p: keys(s, p)
    end = {name: float(values[-1]) for name, values in lying["tracks"].items()}
    t = {name: k((0, v), (0.14, v), (0.4, v * 0.5), (0.72, 0), (s, 0)) for name, v in end.items() if v}
    low, down, bent = (-0.38 if b.kneel else -0.46) * b.hip, end["body.y"], end["body.giro"]
    t["body.y"] = k((0, down), (0.12, down), (0.42, low), (0.52, low - 2), (0.76, 3), (0.88, -3), (s, 0))
    t["body.giro"] = k((0, bent), (0.12, bent), (0.42, min(bent, 26.0)), (0.54, 20), (0.76, -3), (0.9, 0), (s, 0))
    for name, late in (("hn", 0.0), ("hf", 0.08)):
        t[f"{name}.x"] = k((0, end[f"{name}.x"]), (0.14, end[f"{name}.x"]), (0.42, -0.44 * b.hip), (0.5 + late, -0.40 * b.hip), (0.62 + late, 0), (s, 0))
        t[f"{name}.y"] = k((0, end[f"{name}.y"]), (0.42, 5), (0.5 + late, 5), (0.56 + late, 12), (0.63 + late, 0), (s, 0))
        t[f"{name}.giro"] = k((0, end[f"{name}.giro"]), (0.42, 34), (0.5 + late, 26), (0.63 + late, 0), (s, 0))
    for name, points in {"head.giro": [(0, 0), (0.5, 0), (0.76, 0), (0.84, 11), (0.91, -11), (0.98, 9), (1.06, -4), (1.16, 0), (s, 0)], "ear_near.giro": [(0, 0), (0.78, 0), (0.86, -18), (0.93, 16), (1.0, -10), (1.12, 0), (s, 0)]}.items():
        t[name] = t.get(name, 0.0) + keys(s, points)
    return {"seconds": s, "loop": False, "beats": (), "tracks": t}


def clips(b):
    """I gesti di Rampasso misurati su questo corpo: chi ha le gambe piu' lunghe si abbassa e si alza di piu'."""
    big = b.hip / SMALL
    made = {"fermo": ram.idle(), "artiglia": ram.slash(), "piomba": ram.pounce(), "ruggisce": ram.roar(), "posa": ram.stamp(), "chiama": ram.howl(), "incita": ram.cheer(), "colpito": ram.hurt(), "schiva": ram.dodge(), "balza": ram.hop(),
            **rig_moods.upright(b.shut)}
    # La bocca di Rampasso nel disegno e' spalancata: chi l'ha chiusa la apre, chi non l'ha non se ne accorge.
    gains = {"body.y": big, "body.x": big ** 0.5, **{f"{n}.{c}": big for n in ("hn", "hf") for c in ("x", "y")}, "jaw.giro": b.shut / ram.SHUT if b.shut else 0.0, "tail1.giro": 1.0, "posa:body.y": 0.72 * big, **b.gains}
    made = rig_moves.tuned(made, gains, {})
    made.update(cammina=ram.walk(*b.walk), corre=ram.walk(*b.run), galoppa=ram.walk(*b.gallop))
    for title in ("cammina", "corre", "galoppa"):
        for name, much in b.gains.items():
            if name in made[title]["tracks"]:
                made[title]["tracks"][name] = np.asarray(made[title]["tracks"][name], float) * much
    lying = kneel(b) if b.kneel else fall(b)
    made.update(cade=lying, si_rialza=rise(b, lying))
    for title, clip in made.items():
        t = clip["tracks"]
        n = int(round(clip["seconds"] * RATE)) + 1
        for name, always in b.stance.items():
            live = np.ones(n)
            if title == "cade":
                live = 1 - np.clip(np.linspace(0, 1, n) / 0.4, 0, 1)
            elif title == "si_rialza":
                live = np.clip((np.linspace(0, 1, n) - 0.4) / 0.4, 0, 1)
            old = np.asarray(t.get(name, np.zeros(n)), float)
            t[name] = np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(old)), old) + always * live
        # L'altro orecchio (o l'altra antenna) segue il primo, un attimo dopo e un po' meno.
        if "ear_near.giro" in t and "ear_far.giro" not in t:
            ear = np.asarray(t["ear_near.giro"], float)
            t["ear_far.giro"] = 0.85 * (np.roll(ear[:-1], 3)[np.r_[0:len(ear) - 1, 0]] if clip["loop"] else np.interp(np.arange(len(ear)) - 3, np.arange(len(ear)), ear))
    return made
