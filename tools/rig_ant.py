"""Le formiche corazzate: i conti che servono a tutte e tre, e nessun gesto. Un insetto e' fatto di gusci rigidi che poggiano per
terra: qui si calcola dove arriva ogni guscio a ogni fotogramma, cosi' chi rotola, si siede o crolla tocca terra davvero (touch),
e le antenne che pendono si posano invece di finirci dentro (droop)."""

import numpy as np

from rig_four import curve, layers
from rig_moves import RATE

TALL = 256.0


def many(*parts):
    return parts


def say(write, title, *parts, **how):
    """Scrive un momento; chi ha piu' di una riga sullo stesso osso le somma."""
    times, parts = [v for v in parts if not isinstance(v, dict)], [v for v in parts if isinstance(v, dict)]
    loop = how.pop("loop", False)
    write(title, *times, loop=loop, **layers(how, *parts))


def turned(x, y, degrees):
    a = np.radians(degrees)
    return x * np.cos(a) - y * np.sin(a), x * np.sin(a) + y * np.cos(a)


class Shell:
    """Il corpo in posa, come lo mette il gioco (senza zampe e senza molle)."""

    def __init__(self, bones):
        self.bones = [b for b in bones if b[0][-1] not in "123" or b[0][:2] not in ("fn", "ff", "mn", "mf", "hn", "hf")]
        self.parent = {b[0]: b[1] for b in bones}
        self.at = {b[0]: np.array((b[2][0], TALL - b[2][1]), float) for b in bones}
        self.tip = {b[0]: np.array((b[3][0], TALL - b[3][1]), float) for b in bones}

    def pose(self, clip):
        t = clip["tracks"]
        n = len(np.asarray(t["body.y"]))
        get = lambda name: np.asarray(t[name], float) if name in t else np.zeros(n)
        done = {}
        for name, parent, *_ in self.bones:
            if name.startswith(("lid", "show")):
                continue
            mx, my, turn = -get(name + ".x"), get(name + ".y"), get(name + ".giro")
            size = (1 - 0.4 * get(name + ".lungo") + get(name + ".largo"), 1 + get(name + ".lungo"))
            if parent is None:
                x, y = self.at[name][0] + mx, self.at[name][1] + my
            else:
                px, py, pa, ps = done[parent]
                dx, dy = self.at[name] - self.at[parent]
                rx, ry = turned(dx * ps[0], dy * ps[1], pa)
                x, y, turn = px + rx + mx, py + ry + my, turn + pa
            done[name] = (x, y, turn, size)
        return done

    def where(self, done, bone, point):
        """Dove sta adesso un punto del disegno (x, y in giu') portato da un osso: x e quota da terra."""
        x, y, turn, size = done[bone]
        rx, ry = turned((point[0] - self.at[bone][0]) * size[0], (TALL - point[1] - self.at[bone][1]) * size[1], turn)
        return x + rx, y + ry

    def lowest(self, clip, hull):
        """La quota del punto piu' basso dei gusci. hull = {osso: punti del bordo}."""
        done = self.pose(clip)
        return np.min([self.where(done, bone, p)[1] for bone, points in hull.items() for p in points], axis=0)


def soft(values, wide, loop=False):
    """Una curva lisciata un poco."""
    k = int(np.ceil(wide * 3))
    bell = np.exp(-0.5 * (np.arange(-k, k + 1) / wide) ** 2)
    padded = np.concatenate([values[-k - 1:-1], values, values[1:k + 1]]) if loop else np.pad(values, k, "edge")
    return np.convolve(padded, bell / bell.sum(), "valid")


def touch(shell, clip, hull, when=None, floor=1.0, above=None):
    """Appoggia i gusci per terra. when = una riga di momenti: 1 = il punto piu' basso sta sempre a terra (rotola, e' seduto, e'
    steso; body.y ci si somma sopra), 0 = si corregge solo se ci finisce sotto. above = quanto sta sopra il terreno mentre e' steso,
    al posto di body.y: chi e' rovesciato in body.y ha gia' lo spostamento della capriola, e resterebbe sospeso di altrettanto."""
    t = clip["tracks"]
    y = np.asarray(t["body.y"], float)
    stick = np.clip(curve(clip["seconds"], when, clip["loop"]), 0, 1) if when else np.zeros(len(y))
    low = shell.lowest(clip, hull) - floor
    lift = stick * ((y if above is None else above) - low) + (1 - stick) * np.maximum(-low, 0.0)
    if when is None or not stick.any():
        lift = np.where(lift > 0, lift, 0.0)
    lift = soft(lift, 1.2, clip["loop"])
    t["body.y"] = y + lift
    for foot, share in clip.get("carried", {}).items():
        t[f"{foot}.y"] = np.maximum(np.asarray(t[f"{foot}.y"], float) + np.asarray(share, float) * lift, 0.0)
    return clip


def droop(shell, clip, feelers, room=4.0, most=150.0):
    """Le antenne non bucano il terreno: dove la punta ci finirebbe dentro si piegano e ci si posano sopra. feelers = [(osso, osso dopo)]."""
    t = clip["tracks"]
    n = len(np.asarray(t["body.y"]))
    for first, second in feelers:
        fix = np.zeros(n)
        base = {bone: np.asarray(t.get(f"{bone}.giro", np.zeros(n)), float) for bone in (first, second)}

        def height(extra):
            t[f"{first}.giro"], t[f"{second}.giro"] = base[first] + 0.45 * extra, base[second] + 0.55 * extra
            done = shell.pose(clip)
            ends = [shell.where(done, first, shell_point(shell, first)), shell.where(done, second, shell_point(shell, second))]
            return np.minimum(ends[0][1], ends[1][1])
        low = height(fix)
        if (low < room).any():
            way = np.where(height(fix + 5.0) >= height(fix - 5.0), 1.0, -1.0)
            for _ in range(int(most / 2.5)):
                bad = height(fix) < room
                if not bad.any():
                    break
                fix = np.where(bad & (np.abs(fix) < most), fix + 2.5 * way, fix)
            fix = soft(fix, 1.5, clip["loop"])
        height(fix)
    return clip


def shell_point(shell, bone):
    x, y = shell.tip[bone]
    return x, TALL - y


ODD, EVEN = ("fn", "mf", "hn"), ("ff", "mn", "hf")     # tre zampe e tre zampe


def trot(start, end, step, x, y, end_x=0.0):
    """Le zampe camminano sul posto tre a tre, a scatti, da start a end: x = quanto avanti e indietro, y = quanto si alzano."""
    tracks = {}
    for side, feet in ((1, ODD), (-1, EVEN)):
        ahead, up, t, way = [(start, 0.0)], [(start, 0.0)], start, side
        while t + step < end - 1e-6:
            if way > 0:
                up += [(t + 0.5 * step, y), (t + step, 0.0)]
            else:
                up += [(t + step, 0.0)]
            t += step
            ahead.append((t, way * x))
            way = -way
        ahead.append((end, end_x))
        up.append((end, 0.0))
        for foot in feet:
            tracks[f"{foot}_x"] = " ".join(f"{a:.3f}:{b:g}" for a, b in ahead)
            tracks[f"{foot}_y"] = " ".join(f"{a:.3f}:{b:g}" for a, b in up)
    return tracks


def clear(shell, clip, blades, floor=2.0, most=110.0, over=64.0):
    """Le mandibole poggiano per terra e non ci entrano: chi ci finirebbe dentro si alza di quanto basta. blades = {osso: punti del bordo}.
    Se la testa e' rotolata piu' di over gradi non si alzano piu' in avanti: penzolano dall'altra parte, e se il posto non basta si vedono di scorcio."""
    t = clip["tracks"]
    n = len(np.asarray(t["body.y"]))
    for bone, points in blades.items():
        base, fix = np.asarray(t.get(f"{bone}.giro", np.zeros(n)), float), np.zeros(n)
        for _ in range(int(most)):
            t[f"{bone}.giro"] = base - fix
            done = shell.pose(clip)
            rolled = done["head"][2] > over
            bad = (np.min([shell.where(done, bone, p)[1] for p in points], axis=0) < floor) & ~rolled
            if not bad.any():
                break
            fix = np.where(bad, fix + 1.0, fix)
        wide = np.max([np.roll(fix, k) if clip["loop"] else np.pad(fix, 3, "edge")[3 + k:3 + k + n] for k in (-2, -1, 0, 1, 2)], axis=0)
        t[f"{bone}.giro"] = base - soft(wide, 1.0, clip["loop"])
        if not rolled.any():
            continue
        base, back = np.array(t[f"{bone}.giro"]), np.zeros(n)
        for _ in range(60):
            t[f"{bone}.giro"] = base + back
            done = shell.pose(clip)
            bad = (np.min([shell.where(done, bone, p)[1] for p in points], axis=0) < floor) & rolled
            if not bad.any():
                break
            back = np.where(bad, back + 1.0, back)
        t[f"{bone}.giro"] = base + soft(back, 1.0)
        cut = np.zeros(n)
        for _ in range(30):
            t[f"{bone}.lungo"], t[f"{bone}.largo"] = -cut, -1.4 * cut
            done = shell.pose(clip)
            bad = np.min([shell.where(done, bone, p)[1] for p in points], axis=0) < floor
            if not bad.any():
                break
            cut = np.where(bad, cut + 0.025, cut)
        cut = soft(np.max([np.pad(cut, 1, "edge")[1 + k:1 + k + n] for k in (-1, 0, 1)], axis=0), 0.8)
        t[f"{bone}.lungo"], t[f"{bone}.largo"] = -cut, -1.4 * cut
    return clip


def reach(shell, clip, legs, most=1.3):
    """Nessuna zampa si tira oltre most volte la sua misura: il piede che resta troppo indietro segue l'anca (di lato, o si alza)."""
    t = clip["tracks"]
    n = len(np.asarray(t["body.y"]))
    done = shell.pose(clip)
    for upper, lower, end, *_ in legs:
        foot = upper[:-1]
        long = np.hypot(*(shell.at[lower] - shell.at[upper])) + np.hypot(*(shell.at[end] - shell.at[lower]))
        hx, hy = shell.where(done, shell.parent[upper], (shell.at[upper][0], TALL - shell.at[upper][1]))
        fx, fy = (np.asarray(t.get(f"{foot}.{axis}", np.zeros(n)), float) for axis in "xy")
        gx, gy = shell.at[end][0] - fx, shell.at[end][1] + fy
        free = 1.0 - np.clip(np.asarray(clip.get("carried", {}).get(foot, 0.0), float), 0, 1)
        room = np.sqrt(np.maximum((most * long) ** 2 - (hy - gy) ** 2, 0.0))
        pull = np.sign(gx - hx) * np.maximum(np.abs(gx - hx) - room, 0.0) * free
        high = np.maximum(hy - gy - most * long, 0.0) * free
        if np.abs(pull).max() > 0.2 or high.max() > 0.2:
            t[f"{foot}.x"], t[f"{foot}.y"] = fx + soft(pull, 1.2, clip["loop"]), fy + soft(high, 1.2, clip["loop"])
    return clip
