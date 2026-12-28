"""La schiena dei lombrichi: i pezzi del corpo sono in fila (dal mezzo in avanti s2, s1 e la testa; dal mezzo indietro s3, s4,
s5), quindi il verme si piega davvero, si inarca, si drizza e si stende. Chi scrive un gesto dice solo come si piega: a tenerlo
appoggiato per terra, coi piedini attaccati al pezzo che li porta, ci pensa settle.

I gesti sono uno per file: rig_worm_baby (Lombrillo), rig_worm_glass (Vetrolombro), rig_worm_tower (Folgoverme).
Le righe si scrivono come in rig_four: ".3:27 .46:0"."""

import numpy as np
from PIL import Image

from rig_core import ROOT, Weights, poly_mask
from rig_four import CHANNELS, curve
from rig_moods import FLINCH, JOY, TRIUMPH
from rig_moves import RATE, paw

FLOOR = 255.0
WHEN = {"testata": (1.2, (0.34, 0.46, 0.76, 1.06)), "piomba": (1.4, (0.3, 0.68, 0.88, 1.18)), "sparge": (1.2, (0.24, 0.34, 0.5, 0.95)), "posa": (1.2, (0.24, 0.34, 0.5, 0.95)),
        "chiama": (1.35, (0.28, 0.86, 1.1)), "sboccia": (1.5, (0.2, 0.55)), "colpito": (0.72, None), "schiva": (0.58, (0.13, 0.36)), "balza": (0.72, (0.42,)), "cade": (1.0, (0.35,)), "si_rialza": (1.15, ()),
        "esulta": (JOY, None), "trionfa": (TRIUMPH, None), "sussulta": (FLINCH, None)}
ROLES = {"stand": "fermo", "go": "striscia", "run": "scivola", "hit": "testata", "leap": "piomba", "cast": "sparge", "place": "posa", "call": "chiama", "help": "sboccia", "hurt": "colpito",
         "dodge": "schiva", "hop": "balza", "fall": "cade", "rise": "si_rialza", "tired": "stanco", "scared": "teme", "ready": "pronto", "joy": "esulta", "triumph": "trionfa", "flinch": "sussulta", "gallop": "balzella"}


class Spine:
    """recipe = la ricetta (ossa, pesi, HEAD, BOLT, FEET); front, neck = come si divide una piega davanti {osso: parte};
    tail = la coda; lag = di quanto ogni osso arriva dopo quello prima."""

    def __init__(self, recipe, front, neck, tail=(("s4", 0.45), ("s5", 0.55)), bolt=(("flame1", 0.4), ("flame2", 0.6)), lag=0.03):
        self.front, self.neck, self.tail, self.bolt, self.lag = front, neck, tail, bolt, lag
        self.names = [b[0] for b in recipe.BONES]
        self.up = [self.names.index(b[1]) if b[1] else -1 for b in recipe.BONES]
        self.at = np.array([b[2] for b in recipe.BONES], float)
        self.feet = list(recipe.FEET)
        # I punti da tenere sopra il terreno: tutto il disegno, ognuno coi pesi del suo pezzo.
        alpha = np.asarray(Image.open(ROOT / f"art/sprites/{recipe.PICTURE}.png").convert("RGBA"))[..., 3] > 128
        xs, ys = (v.ravel() for v in np.meshgrid(np.arange(2, 256, 5), np.arange(2, 256, 5)))
        inside = lambda mask: mask[np.minimum((ys * mask.shape[0] / 256.0).astype(int), mask.shape[0] - 1), np.minimum((xs * mask.shape[1] / 256.0).astype(int), mask.shape[1] - 1)] > 0.5
        left = alpha[ys, xs]
        spots, kinds = [], []
        for kind, shape in [("bolt", recipe.BOLT), ("head", recipe.HEAD)] + list(recipe.FEET.items()) + [("slab", None)]:
            mine = left & inside(poly_mask(shape)) if shape is not None else left.copy()
            left &= ~mine
            some = np.stack([xs[mine], ys[mine]], 1).astype(float)
            if kind == "slab":
                # Il contorno rimasto fuori dal taglio della testa e della saetta e' roba loro.
                near = np.concatenate([q for q, k in zip(spots, kinds) if k in ("head", "bolt")])
                some = some[np.hypot(*(some[:, None] - near[None]).transpose(2, 0, 1)).min(1) > 9.0]
            spots.append(some)
            kinds.append(kind)
        spots += [np.array([self.at[self.names.index(foot)]]) for foot in self.feet]
        kinds += self.feet
        every, load, sort = [], [], []
        for kind, some in zip(kinds, spots):
            w = Weights(recipe.BONES, some)
            if kind == "head":
                w.put("leaf", 1.0)
            else:
                part = type("P", (), {"name": "slab" if kind in self.feet else kind, "bones": [b for b, _ in bolt]})
                recipe.weigh(part, w)
            every.append(some)
            load.append(w.done())
            sort += [kind] * len(some)
        self.points, self.load, self.sort = np.concatenate(every), np.concatenate(load), np.array(sort)
        self.soles = np.isin(self.sort, self.feet)
        self.joint = {foot: len(self.points) - len(self.feet) + k for k, foot in enumerate(self.feet)}
        self.rest = FLOOR - self.points[:, 1]
        self.gap = None
        if getattr(recipe, "RINGS", None):
            self.gap = np.array(recipe.RINGS["edges"], float)
            w = Weights(recipe.BONES, self.gap)
            recipe.weigh(type("P", (), {"name": "slab", "bones": []}), w)
            self.ring_from = recipe.RINGS["from"]
            self.gap_load, self.rings, self.ring_wide, self.ring_up = w.done(), recipe.RINGS["bones"], recipe.RINGS["wide"], recipe.RINGS.get("up", 3.0)

    def unfold(self, t):
        """Gli anelli nascosti: quando il davanti si stende, fra colonna e schiena il dorso si apre, e li' ne spuntano di veri,
        messi in fila sull'apertura e larghi quanto serve a riempirla."""
        if self.gap is None:
            return
        n = len(t["body.y"])
        still = {**t, "body.x": 0.0, "body.y": np.zeros(n), "body.giro": 0.0}
        x, y, spin = self.carried(still, self.gap, self.gap_load)
        turn = np.radians(spin.mean(1))
        wide = (x[:, 0] - x[:, 1]) * np.cos(turn) + (y[:, 0] - y[:, 1]) * np.sin(turn) - np.hypot(*(self.gap[1] - self.gap[0]))
        far = np.maximum(np.hypot(x[:, 1] - x[:, 0], y[:, 1] - y[:, 0]), 1e-6)
        many = len(self.rings)
        slope = np.degrees(np.arctan2(y[:, 0] - y[:, 1], x[:, 0] - x[:, 1]))
        for k, bone in enumerate(self.rings):
            f = (k + 0.5) / many
            at = self.at[self.names.index(bone)]
            hump = self.ring_up * np.clip(wide / 15.0, 0.0, 1.0) + 0.05 * wide * 4 * f * (1 - f)
            px = x[:, 0] + (x[:, 1] - x[:, 0]) * f + (y[:, 1] - y[:, 0]) / far * hump
            py = y[:, 0] + (y[:, 1] - y[:, 0]) * f - (x[:, 1] - x[:, 0]) / far * hump
            out = wide > self.ring_from
            t[f"{bone}.x"], t[f"{bone}.y"] = np.where(out, at[0] - px, 0.0), np.where(out, py - (FLOOR - at[1]), 0.0)
            t[f"{bone}.giro"] = slope * np.clip(wide / 12.0, 0.0, 1.0)
            t[f"{bone}.lungo"] = np.clip((wide - self.ring_from) / 3.0, 0.0, 1.0) ** 0.6
            t[f"{bone}.largo"] = np.clip((wide / many + 0.4 * np.minimum(wide, 25.0)) / self.ring_wide, 0.0, 1.4) * np.clip((wide - self.ring_from) / 3.0, 0.0, 1.0) ** 0.6 - 1.0

    def carried(self, t, points=None, load=None):
        """Dove porta ogni punto lo scheletro, senza contare i piedini piantati: x a destra, y in su, e di quanto gira."""
        points, load = (self.points, self.load) if points is None else (points, load)
        n = len(t["body.y"])
        get = lambda name, what: np.asarray(t.get(f"{name}.{what}", 0.0)) * np.ones(n)
        place, turn, size = [], [], []
        gone = np.zeros((n, len(points), 2))
        spin = np.zeros((n, len(points)))
        flat = np.stack([self.at[:, 0], -self.at[:, 1]], 1)
        spots = np.stack([points[:, 0], -points[:, 1]], 1)
        for i, name in enumerate(self.names):
            own, shift = np.radians(get(name, "giro")), np.stack([-get(name, "x"), get(name, "y")], 1)
            grow = np.stack([1 - 0.4 * get(name, "lungo") + get(name, "largo"), 1 + get(name, "lungo")], 1)
            k = self.up[i]
            if k < 0:
                here, now = flat[i] + shift, own
            else:
                r = (flat[i] - flat[k]) * size[k]
                c, s = np.cos(turn[k]), np.sin(turn[k])
                here, now = place[k] + np.stack([r[:, 0] * c - r[:, 1] * s, r[:, 0] * s + r[:, 1] * c], 1) + shift, turn[k] + own
            place.append(here); turn.append(now); size.append(grow)
            mine = load[:, i]
            if not mine.any():
                continue
            r = (spots - flat[i])[None] * grow[:, None]
            c, s = np.cos(now)[:, None], np.sin(now)[:, None]
            gone += mine[None, :, None] * (np.stack([r[..., 0] * c - r[..., 1] * s, r[..., 0] * s + r[..., 1] * c], -1) + here[:, None])
            spin += mine[None] * np.degrees(now)[:, None]
        return gone[..., 0], gone[..., 1] + FLOOR, spin

    def settle(self, clip, air, crouch, planted=False, steps=None):
        """Il verme poggia sempre: sale e scende quanto serve perche' il punto piu' basso tocchi terra. air = quanto sta per aria;
        crouch = quanto la pancia scende fra i piedini; planted = i piedini non si muovono; steps = i passi {piedino: tracce}."""
        t = clip["tracks"]
        x, y, spin = self.carried(t)
        n = len(t["body.y"])
        belly = y[:, ~self.soles].min(1)
        if planted or steps:
            up = np.zeros(n)
            if steps:
                # Chi cammina: il pezzo piu' basso sta alla sua altezza, e ogni piedino lavora sotto il pezzo che lo porta.
                up = soft(self.rest[self.soles].min() - y[:, self.soles].min(1), True) + air
            t["body.y"] = t["body.y"] + up + np.maximum(1.0 - belly - up, 0.0)
            for foot, k in self.joint.items():
                for what in ("x", "y", "giro"):
                    own = steps[foot][what] if steps else 0.0
                    t[f"{foot}.{what}"] = t.get(f"{foot}.{what}", 0.0) * np.ones(n) + own
                if steps:
                    t[f"{foot}.x"] = t[f"{foot}.x"] - (x[:, k] - self.points[k, 0]).mean()
            return clip
        low = np.minimum(y[:, self.soles].min(1) - self.rest[self.soles].min(), belly - 1.0)
        sink = np.minimum(crouch, np.maximum(belly - low - 1.0, 0.0))
        up = soft(-low - sink, clip["loop"]) + air
        t["body.y"] = t["body.y"] + up
        # Ammorbidire non deve mandare nessuno sotto terra.
        deep = np.maximum(1.0 - (np.minimum(belly, y[:, self.soles].min(1) + sink) + up), 0.0)
        wide = np.stack([np.roll(deep, k) if clip["loop"] else np.pad(deep, 3, mode="edge")[3 + k:3 + k + n] for k in (-2, -1, 0, 1, 2)]).max(0)
        deep = soft(wide, clip["loop"])
        t["body.y"] = t["body.y"] + deep
        for foot, k in self.joint.items():
            t[f"{foot}.x"] = t.get(f"{foot}.x", 0.0) - (x[:, k] - self.points[k, 0])
            t[f"{foot}.y"] = np.maximum(t.get(f"{foot}.y", 0.0) + y[:, k] + up + deep - self.rest[k], 0.0)
            t[f"{foot}.giro"] = t.get(f"{foot}.giro", 0.0) + spin[:, k]
        return clip


def soft(values, loop, room=2):
    pad = np.concatenate([values[-1 - room:-1], values, values[1:1 + room]]) if loop else np.pad(values, room, mode="edge")
    return np.convolve(pad, np.ones(2 * room + 1) / (2 * room + 1), "valid")


def delayed(values, seconds, s, loop):
    at = np.arange(len(values)) / RATE
    back = (at - seconds) % s if loop else np.maximum(at - seconds, 0.0)
    out = np.interp(back, at, values)
    if not loop:
        out[-1] = values[-1]
        # Gli ultimi istanti arrivano insieme, se no all'ultimo fotogramma c'e' uno scatto.
        k = np.clip((at - (s - 0.12)) / 0.12, 0, 1)
        out = out * (1 - k) + values * k
    return out


def book(w):
    """do("testata", ...) coi tempi di WHEN; do("fermo", 3.4, loop=True, ...) coi suoi."""
    made = {}

    def do(title, s=None, loop=False, **how):
        seconds, beats = WHEN.get(title, (s, None))
        made[title] = act(w, s or seconds, beats, loop, **how)
    return made, do


def act(w, s, beats=None, loop=False, planted=False, steps=None, spare=True, **how):
    """x = avanti, y = per aria, tilt = tutto intero; front = il davanti si piega (+ = giu'), neck = il collo ritto (chi ce l'ha),
    arch = la schiena in su (+) o in giu' (-); tail = la coda (+ = in su), bolt = la saetta (+ = avanti); head = la testa (+ = giu'), reach e nod =
    avanti e in giu'; puff = gonfio, squash = schiacciato, long = disteso (tutto il corpo); crouch = la pancia scende fra i piedini; pulse = le scariche [(quando parte, passo da un anello all'altro, quanto gonfia)]; lid = occhi chiusi;
    splay = i piedini si allargano; spare = gli anelli nascosti possono spuntare. Ogni altro nome e' un osso, come in rig_four."""
    c = lambda name: curve(s, how.pop(name, 0.0), loop)
    n = len(c("_"))
    t = {f"body.{k}": c(v) for k, v in (("x", "x"), ("giro", "tilt"))}
    air, crouch = c("y"), c("crouch")
    t["body.y"] = np.zeros(n)

    def add(key, values):
        t[key] = t.get(key, 0.0) + values
    for name, shares in (("front", w.front), ("neck", w.neck), ("tail", w.tail), ("bolt", w.bolt)):
        whole = c(name)
        for k, (bone, share) in enumerate(shares):
            add(f"{bone}.giro", share * delayed(whole, w.lag * k, s, loop))
    arch = c("arch")
    for bone, share in (("s2", 0.5), ("s1", -0.35), ("s3", -0.5), ("s4", 0.3)):
        add(f"{bone}.giro", share * arch)
    fat, flat, long = c("puff"), c("squash"), c("long")
    for bone in [b for b in w.names if b[0] in "sc" and b[1:].isdigit()]:
        ring = b_long = long
        if bone[0] == "c":
            add(f"{bone}.lungo", fat * 0.4 + b_long), add(f"{bone}.largo", fat - 0.2 * b_long)
        else:
            add(f"{bone}.lungo", fat - flat - 0.5 * ring), add(f"{bone}.largo", 1.2 * fat + 0.1 * flat + 0.6 * ring)
    # La scarica corre da un anello all'altro, dalla coda alla testa (passo sotto zero: dalla testa alla coda).
    rings = sorted([b for b in w.names if b[0] == "s" and b != "s5" and b[1:].isdigit()], reverse=True) + sorted(b for b in w.names if b[0] == "c" and b[1:].isdigit())
    at = np.arange(n) / RATE
    for start, pace, much, *width in how.pop("pulse", ()):
        for k, bone in enumerate(rings if pace > 0 else rings[::-1]):
            far = at - start - abs(pace) * k
            far = (far + s / 2) % s - s / 2 if loop else far
            bump = much * np.exp(-(far / (width[0] if width else abs(pace) * 1.3)) ** 2)
            add(f"{bone}.largo", bump), add(f"{bone}.lungo", bump * (0.35 if bone[0] == "c" else 1.0))
    add("leaf.giro", c("head")), add("leaf.x", c("reach")), add("leaf.y", -c("nod"))
    lid = c("lid")
    for name in ("lid_far", "lid_near"):
        add(f"{name}.lungo", lid)
    splay = c("splay")
    for k, foot in enumerate(w.feet):
        add(f"{foot}.giro", splay * (-1.0 if w.at[w.names.index(foot)][0] < 130 else 1.0))
        add(f"{foot}.y", np.zeros(n))
    for name in list(how):
        bone, _, channel = name.rpartition("_")
        key = f"{bone}.{channel}" if channel in CHANNELS and bone else f"{name}.lungo" if name.startswith("lid") else f"{name}.giro"
        assert key.split(".")[0] in w.names, f"osso che non c'e': {name}"
        add(key, curve(s, how[name], loop))
    clip = {"seconds": s, "loop": loop, "tracks": t}
    if beats is not None:
        clip["beats"] = beats
    clip["crouch"] = float(crouch[-1])
    # Nei passi e nelle pose che girano la schiena si apre poco: un anello che va e viene a ogni giro sfarfallerebbe.
    if spare and not loop:
        w.unfold(t)
    w.settle(clip, air, crouch, planted, steps)
    t["lid_far.lungo"], t["lid_near.lungo"] = (np.clip(t[f"{k}.lungo"], 0, 1) for k in ("lid_far", "lid_near"))
    return clip


def gait(w, s, starts, ground, stride, high, curl=14.0, late=0.8, lift=None, **how):
    """Un passo in tondo: starts = {piedino: quando si posa}, ground = quanto resta a terra, stride = di quanto va indietro (pixel).
    lift = i piedini in aria salgono col corpo (riga)."""
    steps = {foot: paw(s, start, ground, stride, high, curl, late) for foot, start in starts.items()}
    if lift is not None:
        more = curve(s, lift, True)
        for one in steps.values():
            one["y"] = one["y"] + np.where(one["y"] > 0, more, 0.0)
    clip = act(w, s, None, True, steps=steps, **how)
    clip["stride"] = stride / ground
    return clip


def rising(w, lying, s, **how):
    """Si rialza: parte da com'era steso e torna su nel modo scritto in how, che si somma. blend = quando lascia ogni pezzo
    (riga 1 -> 0, "": quella di tutti)."""
    leave = how.pop("leave")
    made = {}
    n = int(round(s * RATE)) + 1
    for key, values in lying["tracks"].items():
        bone = key.split(".")[0]
        text = leave.get(bone, leave[""]) if bone not in w.feet else None
        if text is None or key == "body.y" or bone.startswith("lid_ring"):
            continue
        made[key.replace(".", "_")] = float(np.asarray(values).ravel()[-1]) * hold(s, text)
    crouch = lying.get("crouch", 0.0) * hold(s, leave[""])
    for key, values in how.items():
        full = {"head": "leaf_giro", "x": "body_x", "tilt": "body_giro", "lid": None}.get(key, key)
        if full in made:
            made[full] = made[full] + curve(s, values)
        else:
            made[key] = values
    return act(w, s, (), False, crouch=crouch, **made)


def hold(s, text):
    """Da 1 a 0: "0.2~0.6" = resta uno fino a 0,2 e a 0,6 e' andato."""
    a, b = (float(v) for v in text.split("~"))
    u = np.clip((np.arange(int(round(s * RATE)) + 1) / RATE - a) / (b - a), 0, 1)
    return 1 - u * u * (3 - 2 * u)
