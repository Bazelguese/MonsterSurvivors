"""Quello che hanno in comune le tre fregate: la sacca di fuoco sotto il becco (si gonfia intera, e la fiamma dentro cresce con lei e non sta
mai ferma) e il fuoco che ne esce, disegnato in alto nel foglio perche' non venga scurito e portato al suo posto dalle ossa.
I gesti di ognuna stanno nel suo file: rig_frigate_balloon, rig_frigate_pirate, rig_frigate_queen."""

import numpy as np

from rig_core import RES, SIDE, Part, smooth_shape, spread
from rig_dots import loose
from rig_four import TAU, book, curve
from rig_moves import RATE

GONE = -0.999
RED, ORANGE, AMBER, CREAM = (206, 34, 48), (255, 92, 46), (255, 168, 78), (255, 232, 158)
FIRE = (RED, ORANGE, AMBER, CREAM)


# --- Il disegno ---

def heal(src, whole, hole, rounds=60):
    """Un pezzo (whole) senza quello che gli sta sopra: dentro hole si ripete il colore che c'e' attorno, sempre piu' in dentro."""
    out = src.copy()
    known = whole & ~spread(hole, 2.0)
    left = whole & ~known
    for _ in range(rounds):
        if not left.any():
            break
        total, count = np.zeros_like(out[..., :3]), np.zeros(known.shape, np.float32)
        for sy, sx in ((0, 3), (0, -3), (3, 0), (-3, 0), (2, 2), (2, -2), (-2, 2), (-2, -2)):
            k = np.roll(known, (sy, sx), (0, 1))
            total += np.roll(out[..., :3], (sy, sx), (0, 1)) * k[..., None]
            count += k
        new = left & (count > 0)
        out[new, :3] = total[new] / count[new][:, None]
        known |= new
        left &= ~new
    out[..., 3] = whole.astype(np.float32)
    return out


def soft(image, where, wide=7):
    """Sfuma il colore dentro where: quello ripetuto lascerebbe le strisce."""
    rgb, k = image[..., :3] * image[..., 3:4], image[..., 3:4].copy()
    for axis in (0, 1, 0, 1):
        rgb = sum(np.roll(rgb, d, axis) for d in range(-wide, wide + 1)) / (2 * wide + 1)
        k = sum(np.roll(k, d, axis) for d in range(-wide, wide + 1)) / (2 * wide + 1)
    image[where, :3] = (rgb / np.maximum(k, 1e-6))[where]
    return image


class Tiny:
    """Un effetto grande disegnato in piccolo in un angolo vuoto del foglio: la vetrina illumina il bordo del mostro anche su cio' che gli e'
    disegnato sopra, e sul fuoco resterebbero dei graffi bianchi. size = quanto e' piccolo, frm = un suo punto, to = dove va. Lo rifa' grande grown."""

    def __init__(self, name, bone, block, ink, size, frm, to):
        self.part = Part(name, [bone], block * size, ink).reach(outlined=False)
        self.at = lambda p: tiny(p, size, frm, to)
        self.tones = ()

    def fill(self, points, tone):
        self.part.tones = list(self.tones)
        self.part.fill([self.at(p) for p in points], tone)
        return self


def tiny(p, size, frm, to):
    return (to[0] + (p[0] - frm[0]) * size, to[1] + (p[1] - frm[1]) * size)


def grown(made, bones, home, sizes):
    """Le ossa degli effetti disegnati in piccolo (osso: size), rifatte grandi in tutti i movimenti: va chiamato per ultimo.
    Da spenti stanno nel corpo (home, un suo punto): dall'angolo del foglio, quando il mostro si corica, finirebbero sotto terra."""
    for clip in made.values():
        t = clip["tracks"]
        for bone, size in sizes.items():
            tall = t[f"{bone}.lungo"]
            lit = {axis: t.get(f"{bone}.{axis}", 0.0) for axis in ("x", "y", "giro")}
            carry(clip, bones, bone, Place(t, bones, count(clip)).point("body", home))
            for axis in ("x", "y"):
                t[f"{bone}.{axis}"] = np.where(tall > -0.99, lit[axis], t[f"{bone}.{axis}"])
            t[f"{bone}.giro"] = lit["giro"] * np.ones(count(clip))
            wide = 1 - 0.4 * tall + t[f"{bone}.largo"]
            t[f"{bone}.lungo"] = (1 + tall) / size - 1
            t[f"{bone}.largo"] = wide / size - 1 + 0.4 * t[f"{bone}.lungo"]


def tongue(root, tip, wide, bend=0.0, belly=0.32):
    """Una lingua di fuoco: larga vicino alla radice, a punta in cima, piegata di bend (parte della sua lunghezza)."""
    root, tip = np.array(root, float), np.array(tip, float)
    along = tip - root
    side = np.array((-along[1], along[0]))
    unit = side / max(np.hypot(*side), 1e-6)
    spots = [(0.0, 0.42), (0.14, 0.78), (belly, 1.0), (0.56, 0.72), (0.78, 0.36), (1.0, 0.0)]
    at = lambda u, v: tuple(root + along * u + side * bend * np.sin(np.pi * u * 0.5) * u + unit * v * wide / 2)
    return [at(u, v) for u, v in spots] + [at(u, -v) for u, v in spots[-2::-1]]


def fire(part, tongues, tones=FIRE, steps=((1.0, 1.0), (0.76, 0.84), (0.5, 0.64), (0.26, 0.42))):
    """Tante lingue una sull'altra, a strati: prima tutto il rosso, poi l'arancio, poi il chiaro. tongues = [(radice, punta, largo, piega)]."""
    part.tones = list(tones)
    for tone, (wide, long) in zip(tones, steps):
        for root, tip, much, bend in tongues:
            root, tip = np.array(root, float), np.array(tip, float)
            inset = (tip - root) * 0.10 * (1 - long)
            part.fill(smooth_shape(tongue(root + inset, root + (tip - root) * long, much * wide, bend), 6), tone)
    return part


def clean(src, small=60):
    """Via i puntini che non toccano la figura: nel movimento volerebbero da soli."""
    for spot in loose(src[..., 3] > 0.05)[1:]:
        if len(spot) <= small:
            src[spot[:, 0], spot[:, 1], 3] = 0.0


# --- Dove sta un osso ---

class Place:
    """Gli stessi conti del gioco: dove sta e come e' girato ogni osso, istante per istante (senza le parti morbide)."""

    def __init__(self, tracks, bones, n):
        self.bone = {b[0]: (b[1], np.array(b[2], float), np.array(b[3], float)) for b in bones}
        self.tracks, self.n = tracks, n

    def get(self, name, channel):
        values = self.tracks.get(f"{name}.{channel}")
        return np.zeros(self.n) if values is None else np.asarray(values, float) * np.ones(self.n)

    def turn(self, name):
        up = self.bone[name][0]
        return self.get(name, "giro") + (self.turn(up) if up else 0.0)

    def pivot(self, name):
        up, at, _ = self.bone[name]
        shift = np.array([self.get(name, "x"), self.get(name, "y")])
        start = at[:, None] * np.ones(self.n) if up is None else self.point(up, at)
        return start - shift

    def point(self, name, point):
        """Dove finisce un punto del disegno portato da quell'osso (x a destra, y in giu', come nel disegno)."""
        dx, dy = np.array(point, float) - self.bone[name][1]
        long, wide = self.get(name, "lungo"), self.get(name, "largo")
        dx, dy = dx * (1 - 0.4 * long + wide), dy * (1 + long)
        a = np.radians(self.turn(name))
        return self.pivot(name) + np.array([dx * np.cos(a) + dy * np.sin(a), dy * np.cos(a) - dx * np.sin(a)])


def writer(r, finish):
    """Come rig_four.book, ma ogni momento passa da finish(titolo, movimento, righe in piu') appena scritto."""
    made, do = book(r)

    def write(title, s=None, loop=False, extra=None, **how):
        do(title, s, loop, **how)
        finish(title, made[title], extra or {})
    return made, write


def on_floor(clip, bones, points, floor=252.0, lying=None):
    """Nessun punto (osso, x, y) finisce sotto terra: dove succederebbe si alza tutto il corpo, coi piedi che lo seguono quanto devono.
    lying (una riga da 0 a 1) = quanto invece ci si appoggia: allora scende anche, finche' tocca."""
    t = clip["tracks"]
    place = Place(t, bones, count(clip))
    low = np.max([place.point(name, (x, y))[1] for name, x, y in points], 0) - floor
    need = np.maximum(low, 0.0)
    pad = "wrap" if clip["loop"] else "edge"
    wide = np.max(np.stack([np.roll(np.pad(need, 3, mode=pad), k)[3:-3] for k in (-2, -1, 0, 1, 2)]), 0)
    lift = np.convolve(np.pad(wide, 2, mode=pad), np.ones(5) / 5, "valid")
    if lying is not None:
        share = line(clip, lying)
        lift = lift * (1 - share) + low * share
    t["body.y"] = t["body.y"] + lift
    for foot, share in clip.get("carried", {}).items():
        t[f"{foot}.y"] = t[f"{foot}.y"] + share * lift


def count(clip):
    return int(round(clip["seconds"] * RATE)) + 1


def scale(clip, bone, size, wide=None):
    """Quanto e' grande un osso: 1 = com'e' nel disegno, 0 = sparito. wide = quanto e' largo, se non cresce tutto uguale."""
    long = np.maximum(size, 1 + GONE) - 1.0
    clip["tracks"][f"{bone}.lungo"] = long
    clip["tracks"][f"{bone}.largo"] = 1.4 * long if wide is None else np.maximum(wide, 1 + GONE) - 1.0 + 0.4 * long


def carry(clip, bones, bone, at, turn=0.0):
    """Mette un osso (un getto, una palla di fuoco) in un punto dello schermo, girato come si dice, qualunque cosa faccia chi lo porta."""
    n = count(clip)
    t = clip["tracks"]
    for name in ("x", "y", "giro"):
        t.pop(f"{bone}.{name}", None)
    place = Place(t, bones, n)
    home = place.pivot(bone)
    x, y = (np.asarray(v, float) * np.ones(n) for v in at)
    t[f"{bone}.x"], t[f"{bone}.y"] = home[0] - x, home[1] - y
    t[f"{bone}.giro"] = np.asarray(turn, float) - place.turn(place.bone[bone][0])


def flicker(clip, bone, rate, late=0.0, much=0.06, bend=4.0, slow=0.0):
    """La fiamma viva: sale piu' di quanto si allarga e si piega. Nei movimenti che girano in tondo il giro si chiude."""
    s, n = clip["seconds"], count(clip)
    u = np.linspace(0, 1, n)
    one, two, three = (max(round(s * rate * k), 1) for k in (1.0, 1.7, 2.6))
    tall = 0.65 * np.sin(TAU * (one * u - late)) + 0.4 * np.sin(TAU * (three * u - 1.7 * late))
    fat = 0.6 * np.sin(TAU * (one * u - late + 0.45)) + 0.3 * np.sin(TAU * (two * u - late))
    lean = 0.7 * np.sin(TAU * (two * u - late + 0.2)) + 0.35 * np.sin(TAU * (one * u + 0.3 - late))
    gate = 1.0 if clip["loop"] else np.clip(np.minimum(u, 1 - u) * 8, 0, 1)
    return 1 + gate * much * tall, 1 + gate * much * 0.6 * fat, gate * bend * lean


def line(clip, how, base=0.0):
    """Una riga di momenti che comincia e finisce a base invece che a zero."""
    if not isinstance(how, str):
        return curve(clip["seconds"], how, clip["loop"])
    if clip["loop"]:
        return curve(clip["seconds"], how, True)
    return base + curve(clip["seconds"], " ".join(shifted(w, -base) for w in how.split()), False)


def shifted(word, much):
    at, first, *rest = word.split(":")
    return ":".join([at, f"{float(first) + much:.4g}", *rest])


def lasting(clip, how, base=0.0):
    """Come line, ma se l'ultimo momento non arriva in fondo resta li' (chi cade non si rigonfia)."""
    last = how.split()[-1]
    return line(clip, how + f" {clip['seconds']}:{last.split(':')[1]}" if float(last.split(":")[0].strip("^")) < clip["seconds"] else how, base)


def jet(part, root, long, wide, tones, steps, lag=0.0):
    """Un getto di fuoco, una forma sola: esce sottile da root, va verso sinistra e si apre a cono; in fondo finisce a lingue, i bordi ondeggiano."""
    part.tones = list(tones)
    root = np.array(root, float)
    for tone, (fat, far) in zip(tones, steps):
        L, W = long * far, wide * fat / 2
        half = lambda u: W * (0.10 + 0.90 * u ** 0.85)
        wave = lambda u, side: 1 + 0.16 * np.sin(TAU * (2.6 * u + lag + 0.5 * side))
        body = 0.74
        us = np.linspace(0, body, 14)
        top = [(u, -half(u) * wave(u, 0)) for u in us]
        low = [(u, half(u) * wave(u, 1)) for u in us[::-1]]
        ends = [(0.98, -0.86), (0.80, -0.56), (1.02, -0.34), (0.86, -0.12), (1.08, 0.10), (0.84, 0.34), (0.99, 0.56), (0.79, 0.74), (0.92, 0.98)]
        tips = [(u, v * half(1.0)) for u, v in ends]
        part.fill(smooth_shape([tuple(root + (-u * L, v)) for u, v in top + tips + low], 3), tone)
    return part


def breathe(clip, lines, own, sacs=("sac",), fires=(("fire", 1.6, 0.0, 0.08, 4.0), ("core", 2.3, 0.3, 0.12, 6.0)), most=1.3, still=()):
    """La sacca e il fuoco di un movimento, dalle righe air (quanto e' gonfia), tall e wide (la forma), glow (quanto e' grande la fiamma dentro).
    still = le ossa del fuoco che esce, spente finche' qualcuno non le accende."""
    get = lambda name: lasting(clip, lines[name], own[name]) if isinstance(lines.get(name), str) else line(clip, lines.get(name, own[name]))
    air, tall, wide, glow = (get(name) for name in ("air", "tall", "wide", "glow"))
    for bone in sacs:
        scale(clip, bone, air * tall, air * wide)
    size = np.minimum(glow, most)
    for bone, rate, late, much, bend in fires:
        up, fat, lean = flicker(clip, bone, rate, late, much, bend)
        scale(clip, bone, air * tall * size * up, air * wide * size * fat)
        clip["tracks"][f"{bone}.giro"] = clip["tracks"].get(f"{bone}.giro", 0.0) + lean
    n = count(clip)
    for bone in still:
        clip["tracks"][f"{bone}.lungo"], clip["tracks"][f"{bone}.largo"] = np.full(n, GONE), np.full(n, 1.4 * GONE)


def stream(clip, bones, names, head, mouth, long, wide, turn, rate=6.0, much=0.07):
    """Il getto acceso: names = i suoi strati (ossa coricate, con la radice alla bocca), long e wide = righe da 0 a 1, turn = gradi (+ = in giu')."""
    n = count(clip)
    x, y = Place(clip["tracks"], bones, n).point(head, mouth)
    far, fat = line(clip, long), line(clip, wide)
    for k, name in enumerate(names):
        a, b, lean = flicker(clip, name, rate * (1 + 0.4 * k), 0.37 * k, much, 2.0)
        size, girth = np.maximum(far * a, 1 + GONE), np.maximum(fat * (1 + 1.4 * (b - 1)), 1 + GONE)
        clip["tracks"][f"{name}.lungo"] = girth - 1.0
        clip["tracks"][f"{name}.largo"] = size - 1.0 + 0.4 * (girth - 1.0)
        carry(clip, bones, name, (x, y), line(clip, turn) + lean)
