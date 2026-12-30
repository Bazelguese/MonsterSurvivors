"""Le stelle canestro, la parte comune ai tre stadi. Le braccia sono tubi che finiscono a spirale: la ricetta ne da' il mezzo, il forno trova
da se' i due bordi, le ossa (piu' fitte dove il tubo gira stretto) e quanto ogni punto le segue. Ogni osso sta attaccato a quello prima: una
posa del braccio dice di quanto si piega ogni giuntura, e la spirale si srotola davvero, dalla radice alla punta.
Il musetto non si tocca mai: sorride sempre, cambiano solo gli occhi. I gesti stanno in un file a testa."""

import numpy as np

import rig_core
from rig_core import RES, SIDE, Part, ellipse, grid, near_to, nearest, poly_mask, spread
from rig_core import curve as through
from rig_four import TAU, curve
from rig_moves import RATE, keys

EVEN = 1.4
SOFT = np.hanning(17)[1:-1] / np.hanning(17)[1:-1].sum()


# --- I tubi ---

def even_line(points, step=1.0, count=16):
    """Una linea morbida per i punti dati, coi punti a distanza uguale."""
    p = np.asarray(points, float)
    out = np.array(through([tuple(q) for q in p], count))
    far = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(out, axis=0).T))])
    at = np.linspace(0, far[-1], max(int(round(far[-1] / step)), 2) + 1)
    return np.stack([np.interp(at, far, out[:, k]) for k in (0, 1)], 1)


def smoothed(values, wide):
    n = 2 * int(wide) + 1
    bell = np.hanning(n + 2)[1:-1]
    return np.convolve(np.pad(values, int(wide), mode="edge"), bell / bell.sum(), "valid")


class Arm:
    """middle = il mezzo del tubo, a occhio, dalla radice alla punta; solid = dove il disegno c'e' (maschera): da li' si trovano i bordi veri;
    most = mezza larghezza al massimo, [(a che punto 0-1, quanto)]; bones = quante ossa; parent = a chi sta attaccato."""

    def __init__(self, prefix, middle, solid, most=12.0, bones=14, parent="body", fixed=0.0, tight=26.0):
        self.prefix, self.parent = prefix, parent
        mid = even_line(middle, 1.0)
        for _ in range(3):
            n = len(mid)
            u = np.linspace(0, 1, n)
            d = np.gradient(mid, axis=0)
            d = np.stack([smoothed(d[:, k], 2) for k in (0, 1)], 1)
            d /= np.hypot(*d.T)[:, None]
            side = np.stack([-d[:, 1], d[:, 0]], 1)
            top = np.full(n, float(most)) if np.isscalar(most) else np.interp(u, *zip(*most))
            reach = []
            for sign in (1, -1):
                r = np.arange(0, 40, 0.34)
                p = mid[:, None] + sign * side[:, None] * r[None, :, None]
                x, y = np.clip((p * RES).astype(int), 0, SIDE - 1).transpose(2, 0, 1)
                out = ~solid[y, x]
                far = np.where(out.any(1), r[out.argmax(1)], 40.0)
                reach.append(smoothed(np.minimum(far, top), 3))
            move = (reach[0] - reach[1]) / 2
            move *= np.clip((u - fixed) / 0.05, 0, 1) * np.clip((1 - u) / 0.04, 0, 1)
            mid = even_line((mid + side * smoothed(move, 3)[:, None])[::4].tolist() + [mid[-1].tolist()], 1.0)
        n = len(mid)
        u = np.linspace(0, 1, n)
        self.mid, self.half = mid, smoothed(np.interp(u, np.linspace(0, 1, len(reach[0])), (reach[0] + reach[1]) / 2), 3)
        self.long = float(np.hypot(*np.diff(mid, axis=0).T).sum())
        self.s = np.linspace(0, self.long, n)
        d = np.gradient(mid, axis=0)
        self.angle = smoothed(np.degrees(np.unwrap(np.arctan2(-d[:, 1], d[:, 0]))), 3)      # antiorari, y in su
        need = np.concatenate([[0], np.cumsum(np.abs(np.diff(self.angle)) / tight + self.long / (n - 1) / 26.0)])
        self.at = np.interp(np.linspace(0, need[-1], bones + 1), need, self.s)
        self.names = [f"{prefix}{k}" for k in range(bones)]
        self.joints = np.stack([np.interp(self.at, self.s, mid[:, k]) for k in (0, 1)], 1)
        step = np.diff(self.joints, axis=0)
        self.gap = np.hypot(*step.T)
        self.way = np.degrees(np.unwrap(np.arctan2(-step[:, 1], step[:, 0])))       # come punta ogni osso da fermo
        self.bend = np.diff(self.way)       # quanto gira la spirale a ogni giuntura
        self.count = bones

    def rows(self):
        """Le righe delle ossa per la ricetta."""
        return [(n, self.names[k - 1] if k else self.parent, tuple(np.round(self.joints[k], 2)), tuple(np.round(self.joints[k + 1], 2))) for k, n in enumerate(self.names)]

    def where(self, start=0.0, end=None, wide=1.0):
        """Per ogni pixel: a che punto del tubo sta (nan = fuori), guardando solo il pezzo fra start ed end."""
        end = self.long if end is None else end
        out, best = np.full((SIDE, SIDE), np.nan), np.full((SIDE, SIDE), 9.0)
        x, y = grid()
        for s in np.arange(start, end + 0.01, 1.0):
            cx, cy = (np.interp(s, self.s, self.mid[:, k]) for k in (0, 1))
            r = np.interp(s, self.s, self.half) * wide
            a, b = np.s_[max(int((cy - r) * RES), 0):int((cy + r) * RES) + 2], np.s_[max(int((cx - r) * RES), 0):int((cx + r) * RES) + 2]
            d = np.hypot(x[a, b] - cx, y[a, b] - cy) / max(r, 0.1)
            won = (d <= 1.0) & (d < best[a, b])
            out[a, b][won], best[a, b][won] = s, d[won]
        return out

    def along(self, x, y, start=0.0, end=None, soft=0.22):
        """A che punto del tubo sta ogni punto della maglia, guardando solo il pezzo fra start ed end (la distanza si conta in mezze larghezze)."""
        end = self.long if end is None else end
        k = (self.s >= start - 0.6) & (self.s <= end + 0.6)
        m, s = self.mid[k], self.s[k]
        d = np.hypot(x[:, None] - m[None, :, 0], y[:, None] - m[None, :, 1]) / np.maximum(self.half[k], 3.0)
        w = np.exp(-((d - d.min(1, keepdims=True)) / soft) ** 2)
        return (w * s).sum(1) / w.sum(1)

    def shares(self, s):
        """Quanto pesa ogni osso su chi sta a quel punto: si sfuma a cavallo delle giunture."""
        w = np.zeros((len(s), self.count))
        inner = self.at[1:-1]
        reach = 0.5 * np.minimum(np.diff(self.at)[:-1], np.diff(self.at)[1:])
        gone = np.ones(len(s))
        for k in range(self.count):
            if k < self.count - 1:
                u = np.clip((s - inner[k]) / reach[k] / 2 + 0.5, 0, 1)
            else:
                u = np.zeros(len(s))
            w[:, k] = gone * (1 - u)
            gone = gone * u
        return w

    def weigh(self, w, share, start=0.0, end=None):
        for name, value in zip(self.names, self.shares(self.along(w.x, w.y, start, end)).T):
            w.add(name, value * share)

    def skin(self, start, end, bands, ink=(18, 12, 20), line=2.6, block=2.5, wide=1.0):
        """La pelle del tubo dove non si vede: bands = [(da che altezza, colore)] dal bordo destro (-1) al sinistro (1), andando verso la punta."""
        side = max(int(round(RES * block)), 1)
        s = self.where(start, end, wide)
        x, y = grid()
        n = SIDE // side
        pick = np.s_[side // 2::side, side // 2::side]
        s, x, y = (g[pick][:n, :n] for g in (s, x, y))
        on = np.isfinite(s)
        k = np.clip(np.round(np.nan_to_num(s) / self.long * (len(self.mid) - 1)).astype(int), 0, len(self.mid) - 1)
        a = np.radians(self.angle[k])
        dx, dy = x - self.mid[k, 0], y - self.mid[k, 1]
        off = -(dx * np.sin(a) + dy * np.cos(a))          # + = a sinistra di chi va verso la punta
        half = self.half[k] * wide
        rgb = np.zeros((n, n, 3))
        for low, color in bands:
            rgb[off / half >= low] = color
        rgb[half - np.abs(off) < line] = ink
        out = np.zeros((SIDE, SIDE, 4), np.float32)
        small = np.dstack([rgb / 255.0, on.astype(float)])
        out[:n * side, :n * side] = np.repeat(np.repeat(small, side, 0), side, 1)
        return out

    # --- Le pose: di quanto si piega ogni giuntura rispetto al disegno ---

    def pose(self, base=0.0, bends=(), open_=0.0, first=None, long=1.0, fat=1.0, free=0.0):
        """base = gradi alla radice (antiorari); bends = [(da che osso, a che osso, gradi in tutto)]; open_ = quanto e' srotolata la spirale (0 = com'e',
        1 = dritta, meno di 0 = piu' stretta), dall'osso first in poi; long, fat = piu' lungo, piu' grosso; free = quanto non segue chi lo porta."""
        turn = np.zeros(self.count)
        turn[0] = base
        first = self.first if first is None else first
        turn[first:] -= np.broadcast_to(open_, (self.count - first,)) * self.bend[first - 1:]
        for a, b, degrees in bends:
            turn[a:b + 1] += degrees / (b - a + 1)
        return Pose(turn, long, fat, free)

    def line(self, points, keep=None, curl=1.0, long=None, fat=1.0, free=0.0):
        """Una posa da una linea disegnata (coordinate del disegno, dalla radice alla punta): keep = da che osso in poi la spirale resta arrotolata
        (curl = quanto). Si allunga o si accorcia per starci."""
        path = even_line(points, 0.5)
        last = self.count if keep is None else keep
        gap = self.gap[:last]
        far = np.concatenate([[0], np.cumsum(gap)])
        real = np.hypot(*np.diff(path, axis=0).T).sum()
        at = np.linspace(0, 1, len(path))
        p = np.stack([np.interp(far / far[-1], at, path[:, k]) for k in (0, 1)], 1)
        step = np.diff(p, axis=0)
        way = np.degrees(np.unwrap(np.arctan2(-step[:, 1], step[:, 0])))
        turn = np.zeros(self.count)
        turn[0] = (way[0] - self.way[0] + 180) % 360 - 180
        for k in range(1, self.count):
            turn[k] = ((way[k] - way[k - 1] - self.bend[k - 1] + 180) % 360 - 180) if k < last else (curl - 1) * self.bend[k - 1]
        return Pose(turn, real / far[-1] if long is None else long, fat, free)

    head_room = 0.0     # quanto sta alta da terra la testa che ha in cima (0 = nessuna)
    hooks = {}      # {osso: quanto sta alto da terra}: dove ha un uncino che pende
    first = 1       # il primo osso della spirale (lo dice la ricetta)


class Pose:
    def __init__(self, turn, long=1.0, fat=1.0, free=0.0):
        self.turn, self.long, self.fat, self.free = np.asarray(turn, float), long, fat, free

    def plus(self, base=0.0, bends=(), long=None, fat=None, free=None):
        turn = self.turn.copy()
        turn[0] += base
        for a, b, degrees in bends:
            turn[a:b + 1] += degrees / (b - a + 1)
        return Pose(turn, self.long if long is None else long, self.fat if fat is None else fat, self.free if free is None else free)

    def mix(self, other, share):
        blend = lambda a, b: a + (b - a) * share
        return Pose(blend(self.turn, other.turn), blend(self.long, other.long), blend(self.fat, other.fat), blend(self.free, other.free))


class Wave:
    """Un'onda che corre lungo il braccio. what = "sway" (si piega tutto) o "curl" (la spirale si apre e si chiude); much = gradi in tutto, o quanto si
    apre; turns = quante volte nel giro (o al secondo, se il movimento non gira in tondo); late = quanto dopo arriva la punta (in giri)."""

    def __init__(self, what, much, turns=1, shift=0.0, late=0.25, when=1.0, middle=0.0):
        self.what, self.much, self.turns, self.shift, self.late, self.when, self.middle = what, much, turns, shift, late, when, middle

    def added(self, arm, s, n, loop):
        k = np.arange(arm.count) / (arm.count - 1)
        t = np.linspace(0, 1, n) if loop else np.linspace(0, s, n)
        line = np.sin(TAU * (self.turns * t[:, None] - self.shift - self.late * k[None])) + self.middle
        line = line * np.asarray(curve(s, self.when, loop), float)[:, None] * self.much
        if self.what == "sway":
            return line * ((k > 0) + 0.6) / arm.count
        out = np.zeros((n, arm.count))
        out[:, arm.first:] = -line[:, arm.first:] * arm.bend[arm.first - 1:]
        return out


def played(arm, clip, bones, how, floor=253.0, laid=True):
    """Mette un braccio in un movimento. how = {poses: [(secondi, posa)], lag: quanto dopo arriva la punta (secondi), waves: [Wave], long, fat: righe in piu',
    x, y: la radice si sposta}. Quello che finirebbe sotto terra ci si stende sopra."""
    from rig_spines import stood
    s, loop, t = clip["seconds"], clip["loop"], clip["tracks"]
    n = len(np.asarray(t["body.y"]))
    at = np.linspace(0, s, n)
    poses, lag = how.get("poses") or [(0.0, arm.pose())], how.get("lag", 0.12)
    poses = [(0.0, poses[0][1])] + list(poses) if poses[0][0] > 0 else list(poses)
    if poses[-1][0] < s:
        poses.append((s, poses[0][1] if loop else poses[-1][1]))

    def line_of(values, wait=0.0):
        v = keys(s, list(zip([p[0] for p in poses], values)))[:n]
        if wait <= 0:
            return v
        if loop:
            return np.interp((at - wait) % s, at, v)
        out = np.interp(np.maximum(at - wait, 0), at, v)
        ends = np.clip((at - (s - 0.12)) / 0.12, 0, 1)
        return out + (values[-1] - out[-1]) * ends * ends * (3 - 2 * ends)
    turn = np.stack([line_of([p.turn[k] for _, p in poses], lag * k / (arm.count - 1)) for k in range(arm.count)], 1)
    for w in how.get("waves", ()):
        turn += w.added(arm, s, n, loop)
    long, fat, free = (line_of([getattr(p, w) for _, p in poses]) for w in ("long", "fat", "free"))
    long, fat = long + np.asarray(curve(s, how.get("long", 0.0), loop), float), fat + np.asarray(curve(s, how.get("fat", 0.0), loop), float)
    t[f"{arm.names[0]}.x"], t[f"{arm.names[0]}.y"] = (np.asarray(curve(s, how.get(w, 0.0), loop), float) for w in "xy")
    pivot, place, spun_, big = stood(bones, {k: v for k, v in t.items() if k.split(".")[0] not in arm.names[1:]}) if n > 1 else None
    up = spun_[arm.parent]
    way = arm.way[None] + up[:, None] * (1 - free[:, None]) + np.cumsum(turn, 1)
    p = place[arm.names[0]].copy()
    thick = np.interp(arm.at[1:], arm.s, arm.half)
    if arm.head_room:      # la testa in cima e' piu' grossa del collo
        thick[-5:] = np.maximum(thick[-5:], np.array([0.45, 0.7, 0.9, 1.0, 1.0]) * arm.head_room)
    for k, tall in arm.hooks.items():
        thick[k] = tall
    gap = arm.gap[None] * long[:, None] * fat[:, None]
    ground = 256.0 - floor
    calm = lambda v: np.convolve(np.concatenate([v[-8:-1], v, v[1:8]]) if loop else np.pad(v, 7, mode="edge"), SOFT, "valid")
    for k in range(arm.count):
        r = np.radians(way[:, k])
        end = p[:, 1] + gap[:, k] * np.sin(r)
        need = ground + thick[k] * fat - end
        low = need > 0
        if laid and low.any():
            up_ = np.degrees(np.arcsin(np.clip((ground + thick[k] * fat - p[:, 1]) / gap[:, k], -1, 1)))
            right = np.cos(r)
            for j in range(1 - n if loop else 1, n):      # da che parte si stende: non cambia idea finche' punta quasi dritto in giu'
                right[j] = right[j] if abs(right[j]) > 0.4 else np.sign(right[j - 1]) * 0.1
            right = right >= 0
            goal = np.where(right, up_, 180 - up_)
            way[:, k] += calm(np.where(low, (goal - way[:, k] + 180) % 360 - 180, 0.0))       # ci si stende, senza scatti
            for _ in range(2):      # quel che resta sotto, a meta' e meta'
                left = p[:, 1] + gap[:, k] * np.sin(np.radians(way[:, k])) < ground + thick[k] * fat - 1.5
                way[:, k] += np.where(left, 0.6 * ((goal - way[:, k] + 180) % 360 - 180), 0.0)
            r = np.radians(way[:, k])
        p = p + np.stack([np.cos(r), np.sin(r)], 1) * gap[:, k:k + 1]
    before = up
    size = fat
    for k, name in enumerate(arm.names):
        lean = way[:, k] - arm.way[k]
        t[f"{name}.giro"] = lean - before
        t[f"{name}.lungo"], t[f"{name}.largo"] = size - 1, EVEN * (size - 1)
        if k:       # allungarsi: ogni osso si scosta da quello prima lungo la sua strada
            r = np.radians(way[:, k - 1])
            extra = arm.gap[k - 1] * fat * (long - 1)
            t[f"{name}.x"], t[f"{name}.y"] = -np.cos(r) * extra, np.sin(r) * extra
        before = lean
    if arm.names[0] + ".x" in t and np.abs(t[arm.names[0] + ".x"]).max() + np.abs(t[arm.names[0] + ".y"]).max() < 1e-6:
        del t[arm.names[0] + ".x"], t[arm.names[0] + ".y"]
    return p, before, fat


# --- Il libro dei momenti ---

class Star:
    """Chi scrive i movimenti: r = le misure del corpo (rig_four.Four), arms = {nome: Arm}, points = [(punto del disegno, {osso: quanto})] del corpo che
    non devono finire sotto terra, effects = {osso: perno} dei disegni che si vedono solo quando servono."""

    def __init__(self, r, bones, arms, when, points=(), effects=None, floor=253.0, lids=None):
        self.lids = lids or {}
        self.r, self.bones, self.arms, self.when, self.points, self.effects, self.floor = r, bones, arms, when, points, effects or {}, floor
        self.made, self.plays, self.shows = {}, {}, {}
        self.jaws = ()      # le bocche in cima alle braccia
        self.free = ()      # i momenti in cui le braccia non si stendono a terra (le ruote)

    def do(self, title, s=None, loop=False, arms=None, stride=0.0, effects=(), sink=0.0, **how):
        """arms = {nome: come (vedi played)}; effects = [(osso, da, a, x, y, grande, gradi)]; sink = di quanto il corpo puo' affondare i piedi."""
        from rig_four import act
        seconds, beats = self.when.get(title, (s, None))
        clip = act(self.r, s or seconds, beats, loop, **how)
        return self.keep(title, clip, arms, stride, effects)

    def keep(self, title, clip, arms=None, stride=0.0, effects=()):
        clip["carried_"] = clip.pop("carried", {})      # quanto i piedi seguono il corpo
        n = int(round(clip["seconds"] * RATE)) + 1
        clip["tracks"] = {k: np.array(np.broadcast_to(np.asarray(v, float), (n,))) for k, v in clip["tracks"].items()}
        if stride:
            clip["stride"] = stride
        self.made[title], self.plays[title], self.shows[title] = clip, arms or {}, effects
        return clip

    def heights(self, tracks):
        from rig_spines import spun, stood
        pivot, at, turn, big = stood(self.bones, tracks)
        out = []
        for (x, y), shares in self.points:
            out.append(sum(w * (at[b] + spun((np.array([x, 256.0 - y]) - pivot[b]) * big[b], turn[b]))[:, 1] for b, w in shares.items()))
        return np.stack(out)

    def finish(self, lies=("cade",)):
        for title, clip in self.made.items():
            t = clip["tracks"]
            if self.points:
                for _ in range(2):
                    low = self.heights(t).min(0) - (256.0 - self.floor)
                    need = np.maximum(-low, 0.0)
                    if title in lies:       # chi e' steso poggia davvero
                        u = np.clip((np.linspace(0, 1, len(need)) - 0.62) / 0.2, 0, 1)
                        need = need - np.maximum(low[-1], 0.0) * u * u * (3 - 2 * u)
                    if np.abs(need).max() < 0.2:
                        break
                    if need.min() >= 0:
                        mode = "wrap" if clip["loop"] else "edge"
                        need = np.max(np.stack([np.pad(need, 2, mode=mode)[k:len(need) + k] for k in range(5)]), 0)
                        need = np.convolve(np.pad(need, 2, mode=mode), np.ones(5) / 5, "valid")
                    t["body.y"] = t["body.y"] + need
            for name, (_, cy, _, ry, line) in self.lids.items():     # la palpebra a meta' e' larga quanto l'occhio li'
                if f"{name}.lungo" in t:
                    level = cy - ry + np.clip(t[f"{name}.lungo"], 0.02, 1) * (line - cy + ry)
                    chord = lambda y: np.sqrt(np.maximum(1 - ((y - cy) / ry) ** 2, 0.03))
                    t[f"{name}.largo"] = np.minimum(chord(level) / chord(line) * 1.04, 1.08) - 1
            clip["arms"] = {name: played(arm, clip, self.bones, self.plays[title].get(name, {}), self.floor + 1, title not in self.free) for name, arm in self.arms.items()}
            for jaws in self.jaws:
                jaws.play(clip, *clip["arms"][jaws.arm.prefix][1:], self.plays[title].get(jaws.arm.prefix, {}), self.bones)
            on = {}
            for name, start, end, x, y, size, turn in self.shows[title]:
                on.setdefault(name, []).append((start, end))
                show(clip, self.bones, name, start, end, x, y, size, turn)
            for name in self.effects:
                if name not in on:
                    show(clip, self.bones, name, 9.0, 9.0, 128.0, 100.0, 1.0, 0.0)      # spento, e fermo in un posto sopra terra
        return self.made


LOOSE_BY = {"giro": 0.1, "x": 0.12, "y": 0.12, "lungo": 0.003, "largo": 0.004}      # di quanto una traccia sfoltita puo' scostarsi (gradi, punti, parti)
WHOLE = ("body", "head", "face")      # queste restano intere: le legge anche chi confronta i mostri, e portano tutto il resto


def thinned(values, much):
    """La stessa linea con meno istanti: il gioco legge ogni traccia con la lunghezza che ha, e fra un istante e l'altro va dritto."""
    n = len(values)
    at = np.linspace(0, 1, n)
    for few in (2, 3, 4, 5, 6, 8, 10, 13, 16, 20, 25, 31, 38, 46, 56, 68, 82, 100, 125, 150, 190, 240, 300):
        if few >= n:
            break
        q = np.linspace(0, 1, few)
        line = np.interp(q, at, values)
        if np.abs(np.interp(at, q, line) - values).max() <= much:
            return line
    return values


def tidy(made):
    """Toglie cio' che serviva solo ai conti, le tracce ferme a zero e gli istanti di troppo: il file resta leggero."""
    for clip in made.values():
        clip.pop("arms", None)
        clip.pop("carried_", None)
        slim = {}
        for name, v in clip["tracks"].items():
            bone, way = name.split(".")
            v = np.atleast_1d(np.asarray(v, float))
            if np.abs(v).max() < 1e-4 and bone not in WHOLE:
                continue
            if bone in WHOLE or len(v) < 3:
                slim[name] = v
            elif way in LOOSE_BY:
                slim[name] = np.round(thinned(v, LOOSE_BY[way]), 2 if LOOSE_BY[way] > 0.01 else 3)
            else:
                slim[name] = v[:1].repeat(2) if np.ptp(v) == 0 else v
        clip["tracks"] = slim
    return made


def pin(clip, bones, name, x, y, turn, posed=None):
    """Mette un osso messo da parte in un punto del mondo: x, y col verso delle ossa (y in su), turn = gradi. posed = le ossa gia' in posa (stood)."""
    from rig_spines import spun, stood
    pivot, at, angle, big = posed or stood(bones, clip["tracks"])
    up, t = next(b[1] for b in bones if b[0] == name), clip["tracks"]
    held = at[up] + spun((pivot[name] - pivot[up]) * big[up], angle[up])
    t[f"{name}.x"], t[f"{name}.y"], t[f"{name}.giro"] = held[:, 0] - x, y - held[:, 1], turn - angle[up]


def show(clip, bones, name, start, end, x, y, size, turn):
    """Un disegno di ricambio, dipinto a parte: x, y = dove sta il suo perno (coordinate del disegno), size = 1 quando e' come dipinto."""
    s, loop, t = clip["seconds"], clip["loop"], clip["tracks"]
    at = np.linspace(0, s, len(t["body.y"]))
    line = lambda how: np.asarray(curve(s, how, loop), float)
    big = np.maximum(line(size), 0.01)
    pin(clip, bones, name, line(x), 256.0 - line(y), line(turn))
    t[f"{name}.lungo"], t[f"{name}.largo"] = big - 1, EVEN * (big - 1)
    t[f"{name}.via"] = np.where((at >= start - 1e-6) & (at <= end + 1e-6), 0.0, 1.0)


# --- I pezzi ---

def eyelid(name, cx, cy, rx, ry, line, skin, light, low, ink, tilt=0.0, rim=None):
    """La palpebra: tonda, coi colori della pelle, e una riga sola quasi dritta. line = a che quota; rim = (da, a) gradi dove l'ovale e' anche il contorno."""
    part = Part(name, [name], 1.0, ink)
    part.fill(ellipse(cx, cy, rx, ry), skin)
    part.fill([(x, max(y, line)) for x, y in ellipse(cx, cy, rx, ry)], low)
    part.fill(ellipse(cx - rx * 0.1, cy - ry * 0.5, rx * 0.55, ry * 0.16), light)
    if rim:     # l'occhio sul bordo del muso: il contorno va avanti
        part.stroke([(cx + rx * np.cos(a), cy + ry * np.sin(a)) for a in np.radians(np.linspace(*rim, 14))], 2.6)
    half = rx * np.sqrt(max(1 - ((line - cy) / ry) ** 2, 0.05)) - 1.8
    part.stroke(through([(cx - half, line - 0.8 + tilt), (cx - half * 0.4, line + 0.2 + tilt * 0.4), (cx + half * 0.4, line + 0.2 - tilt * 0.4), (cx + half, line - 0.8 - tilt)], 6), 2.6)
    return part


def bare(src, spared, much=0.045):
    """Le scaglie grigie dello sfondo rimaste negli occhielli dei riccioli: quando un braccio si srotola sembrano macchie bianche. Via, tranne negli occhi
    e fra i denti: spared = [(cx, cy, rx, ry)]."""
    low, high = src[..., :3].min(-1), src[..., :3].max(-1)
    grey = (src[..., 3] > 0.5) & (low > 0.5) & (high - low < much)
    y, x = np.mgrid[0:SIDE, 0:SIDE] / RES
    for cx, cy, rx, ry in spared:
        grey &= ((x - cx) / (rx + 3)) ** 2 + ((y - cy) / (ry + 3)) ** 2 > 1
    src[..., 3][grey] = 0.0


def crisp(part):
    """La pelle nascosta a quadretti netti: ognuno prende il colore che ha in mezzo. Se no, dove una riga ne taglia uno a meta', viene un orlo grigio."""
    side = int(RES * (part.block or 1.0))
    n = SIDE // side
    image = part.painted()
    pick = image[side // 2::side, side // 2::side][:n, :n].copy()
    pick[..., 3] = pick[..., 3] > 0.5
    whole = np.zeros_like(image)
    whole[:n * side, :n * side] = np.repeat(np.repeat(pick, side, 0), side, 1)
    part.under, part.img = whole, None
    return part


def flat(part, src, mask, color):
    """Sotto un pezzo, un colore solo (la pelle dietro un occhio)."""
    under = np.zeros_like(src)
    under[mask, :3], under[mask, 3] = np.array(color) / 255.0, 1.0
    part.under = under if part.under is None else rig_core.over(part.under, under)
    return part


def sliced(arm, src, whole, parts, cuts, room=7.0):
    """Il tubo tagliato in pezzi che non si toccano da soli: parts = dalla radice alla punta (il primo ha gia' tutto il braccio), cuts = a che punto del
    tubo. Di chi e' ogni pixel lo dice dove sta lungo il tubo; ogni pezzo continua un poco sotto quello prima, con gli stessi colori."""
    mine = parts[0].real[..., 3] > 0.5
    far = np.stack([_away(arm, a, b) for a, b in zip([0.0, *cuts], [*cuts, arm.long])])
    owner = far.argmin(0)
    drawing = parts[0].real.copy()
    for k, part in enumerate(parts):
        part.keeps, part.grow, part.outlined, part.exact, part.real = True, 0.0, False, True, None
        part.take_mask(drawing, mine & (owner == k))
        if k:
            under = src.copy()
            under[..., 3] = (np.isfinite(arm.where(cuts[k - 1] - room, cuts[k - 1] + 1.0, 1.25)) & mine & (owner == k - 1)).astype(np.float32)
            part.under = under
    return parts


def _away(arm, start, end):
    """Quanto ogni pixel e' lontano da un pezzo del tubo, in mezze larghezze."""
    x, y = grid()
    best = np.full(x.shape, 99.0)
    for s in np.arange(start, end + 0.01, 2.0):
        cx, cy, r = (np.interp(s, arm.s, v) for v in (arm.mid[:, 0], arm.mid[:, 1], arm.half))
        best = np.minimum(best, np.hypot(x - cx, y - cy) / max(r, 3.0))
    return best


def rounded(arm, src, zone, ink, start, fill=0.25, trim=0.95):
    """I bordi del tubo a scaletta, srotolati, sembrerebbero una sega: si riempiono le tacche piu' profonde e si tolgono i denti piu' sporgenti,
    di meno di un quadretto. Si fa sul disegno, prima di tagliarlo. zone = dove sta il braccio; start = da che punto del tubo."""
    x, y = grid()
    late, over_ = np.zeros(x.shape, bool), np.full(x.shape, 99.0)
    half = smoothed(arm.half, 9)
    for s in np.arange(0, arm.long + 0.01, 0.7):
        cx, cy, r = (np.interp(s, arm.s, v) for v in (arm.mid[:, 0], arm.mid[:, 1], half))
        a = np.s_[max(int((cy - 24) * RES), 0):int((cy + 24) * RES), max(int((cx - 24) * RES), 0):int((cx + 24) * RES)]
        off = np.hypot(x[a] - cx, y[a] - cy) - r
        won = off < over_[a]
        over_[a][won], late[a][won] = off[won], s >= start
    here = zone & late & (over_ < 12)
    solid = src[..., 3] > 0.5
    add = here & ~solid & (over_ < -fill)
    tip = np.hypot(x - arm.mid[-1, 0], y - arm.mid[-1, 1]) < 13      # la punta resta com'e'
    add, here = add & ~tip, here & ~tip
    cut_ = here & solid & (over_ > trim) & (src[..., :3].max(-1) < 0.35)
    src[add, :3], src[add, 3] = np.array(ink) / 255.0, 1.0
    src[cut_, 3] = 0.0
    return src



# --- Le bocche in cima alle braccia dell'ultimo stadio ---

class Jaws:
    """La bocca in cima a un braccio. Arrotolata e' quella del disegno (il bulbo, con la bocca che si stringe e si allarga). Quando il braccio si srotola, da
    quella bocca ne spunta una vista di fianco, la punta del braccio che si svasa (rig_basket_glow.maw), e il bulbo le si ritira sotto: niente scambi.
    E' dipinta in tre aperture; fra l'una e l'altra si stira, cosi' si apre e si chiude con continuita'.
    arm = il suo braccio (l'ultimo osso e' la testa); maw = (cx, cy, rx, ry) della bocca disegnata; hinge = dove sta la cerniera nel disegno."""

    STEPS = (0.0, 0.5, 1.0)     # le aperture dipinte
    GROW = 0.13     # secondi per spuntare

    def __init__(self, arm, maw, hinge, size=1.0):
        self.arm, self.maw, self.hinge, self.size = arm, maw, hinge, size
        self.head = arm.names[-1]
        self.bulb, self.mouth = f"{arm.prefix}_bulb", f"{arm.prefix}_maw"
        self.painted = tuple(f"{arm.prefix}_{k}" for k in ("shut", "half", "wide"))
        self.jaw = f"{arm.prefix}_jaw"      # l'osso che porta le tre aperture

    def rows(self):
        cx, cy, _, ry = self.maw
        return [(self.bulb, self.head, self.hinge, (cx, cy)), (self.mouth, self.head, (cx, cy), (cx, cy - ry))]

    def play(self, clip, lean, fat, how, bones):
        """hunts = [(da, a)] quando c'e' la bocca di fianco (o hunt = 1, sempre); open = quanto spalanca (0 chiusa, 1 tutta); munch = la bocca disegnata (1 = com'e'); head = quanto cresce."""
        from rig_basket_glow import maw_size
        from rig_spines import spun, stood
        s, loop, t = clip["seconds"], clip["loop"], clip["tracks"]
        line = lambda name, base: np.asarray(curve(s, how.get(name, base), loop), float) * np.ones_like(lean)
        at = np.linspace(0, s, len(lean))
        out = np.where(line("hunt", 0.0) >= 0.5, 1.0, 0.0)      # quanto e' spuntata
        for a, b in how.get("hunts", ()):
            rise, fall = np.clip((at - a) / self.GROW, 0, 1) if a > 0 else np.ones_like(at), np.clip((b - at) / self.GROW, 0, 1) if b < s else np.ones_like(at)
            out = np.maximum(out, np.where((at >= a - 1e-6) & (at <= b + 1e-6), np.maximum(np.minimum(rise, fall), 1e-3), 0))
        hunts, ease = out > 0, out * out * (3 - 2 * out)
        open_, munch = np.clip(line("open", 0.0), 0, 1.15) * ease + 0.6 * (1 - ease), line("munch", 1.0)     # nasce aperta come quella del disegno
        big = np.maximum(fat + np.clip(line("head", 0.0), -0.2, 0.12), 0.2)
        scaled = lambda name, tall, wide: t.update({f"{name}.lungo": tall - 1, f"{name}.largo": wide - 1 + 0.4 * (tall - 1)})
        t[f"{self.head}.lungo"], t[f"{self.head}.largo"] = big - 1, EVEN * (big - 1)
        bulb = big * (1 - 0.92 * np.sqrt(ease))
        scaled(self.bulb, bulb, bulb)
        munch = np.clip(munch, 0.12, 1.5)
        scaled(self.mouth, bulb * munch, bulb)
        t[f"{self.bulb}.via"], t[f"{self.mouth}.via"] = np.where(out > 0.7, 1.0, 0.0), np.where(out > 0.5, 1.0, 0.0)     # prima che resti un puntino davanti al muso
        r = np.radians(lean)
        # Chi guarda dall'altra parte non sta a pancia all'aria: la testa si specchia (tutta la caccia dalla stessa parte).
        side, start = np.ones_like(big), 0
        for k in range(1, len(big) + 1):
            if k == len(big) or hunts[k] != hunts[start]:
                side[start:k] = -1.0 if hunts[start] and np.median(np.cos(r[start:k])) < -0.15 else 1.0
                start = k
        posed = stood(bones, t)
        pivot, at_, _, _ = posed
        spot = lambda p: at_[self.head] + spun((np.array([p[0], 256.0 - p[1]]) - pivot[self.head]) * big[:, None], lean)
        grown = big * self.size * (0.66 + 0.34 * ease)
        place = spot(self.hinge) * ease[:, None] + (spot(self.maw[:2]) + spun(np.stack([5.0 * grown, 0 * grown], 1), lean)) * (1 - ease[:, None])       # nasce dov'e' la bocca disegnata
        tall = lambda q: sum(maw_size(q)[k] for k in (1, 3)) + 2.8
        which = np.abs(open_[:, None] - np.array(self.STEPS)).argmin(1)
        pin(clip, bones, self.jaw, place[:, 0], place[:, 1], lean, posed)
        if hunts.any():     # finche' non si vede va dritta da dove e' sparita a dove spuntera'
            seen, all_ = np.nonzero(hunts)[0], np.arange(len(hunts))
            for way in ("x", "y", "giro"):
                v = t[f"{self.jaw}.{way}"]
                t[f"{self.jaw}.{way}"] = np.interp(all_, seen, v[seen], period=len(hunts) - 1) if loop and not hunts.all() else np.interp(all_, seen, v[seen])
            t[f"{self.jaw}.giro"] -= 360.0 * np.round(t[f"{self.jaw}.giro"][-1] / 360.0)        # senza giri interi in piu'
        else:
            for way in ("x", "y", "giro"):
                del t[f"{self.jaw}.{way}"]
        for k, name in enumerate(self.painted):
            if not (hunts & (which == k)).any():
                t[f"{name}.via"] = np.ones_like(big)
                continue
            stretch = np.where(which == k, tall(open_) / tall(self.STEPS[k]), 1.0)
            scaled(name, grown * side * stretch, grown * (0.5 + 0.5 * stretch))
            t[f"{name}.via"] = np.where(hunts & (which == k), 0.0, 1.0)
