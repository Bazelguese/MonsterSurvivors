"""Gli aculei del pesce palla. Ogni aculeo e' un pezzo col suo osso; alla base resta attaccato alla pelle (segue quello che segue
lei), in punta segue il suo osso: cosi' quando si drizza o rientra la pelle si tira e non si apre niente. Quanto si drizzano
lo dice la forma del corpo: "dritto" vuol dire puntato in fuori dal centro."""

import numpy as np

from rig_core import poly_mask, settle, step
from rig_float import EVEN
from rig_four import follow, scaled


class Spine:
    """Un aculeo: da che osso dipende, dove nasce, dove finisce, e il suo contorno."""

    def __init__(self, name, parent, base, tip, shape, soft=(0.1, 0.6)):
        self.name, self.parent, self.shape, self.soft = name, parent, shape, soft
        self.base, self.tip = np.array(base, float), np.array(tip, float)

    def bone(self):
        return self.name, self.parent, tuple(self.base), tuple(self.tip)

    def along(self, x, y):
        """0 alla base, 1 in punta."""
        way = self.tip - self.base
        return ((x - self.base[0]) * way[0] + (y - self.base[1]) * way[1]) / (way @ way)

    def cold_bone(self):
        """L'osso della punta spenta: si vede solo quando e' acceso (0/1)."""
        return f"show_{self.name}", self.name, tuple(self.base), tuple(self.tip)

    def turn_out(self, center):
        """Di quanto deve girare per puntare in fuori dal centro del corpo (gradi, + = come tutte le ossa)."""
        way, out = self.tip - self.base, self.base - np.array(center, float)
        a, b = np.arctan2(-way[1], way[0]), np.arctan2(-out[1], out[0])
        return (np.degrees(b - a) + 180.0) % 360.0 - 180.0


def blend(w, spine, skin):
    """I pesi di un aculeo. skin = {osso: quanto}, quelli della pelle in quei punti."""
    free = step(*spine.soft, spine.along(w.x, w.y))
    for bone, much in skin.items():
        w.add(bone, much * (1 - free))
    return w.add(spine.name, free)


class Coat:
    """Tutti gli aculei insieme, in un certo ordine (di solito dal muso alla coda)."""

    def __init__(self, spines, center, order=None):
        self.out = {s.name: float(np.clip(s.turn_out(center), -60, 60)) for s in spines}
        self.names = order or [s.name for s in spines]

    def raised(self, how, lag=0.0, names=None):
        """how = 1: tutti dritti in fuori; negativo: ancora piu' piatti contro la pelle."""
        return follow({n: self.out[n] for n in names or self.names}, how, lag)

    def grown(self, how, lag=0.0, names=None):
        """how = quanto crescono (0.3) o rientrano (-0.5), restando delle stesse proporzioni."""
        names = names or self.names
        tall = follow({n: 1.0 for n in names}, how, lag)
        less = lambda text: scaled(text, EVEN) if isinstance(text, str) else (lambda p: EVEN * text(p)) if callable(text) else [less(t) for t in text] if isinstance(text, list) else EVEN * text
        return {**{f"{n}_lungo": v for n, v in tall.items()}, **{f"{n}_largo": less(v) for n, v in tall.items()}}


def spent(names, how, lag=0.0):
    """Le punte che si spengono: how = 1 spenta, 0 accesa (in mezzo non c'e' niente), una dopo l'altra con lag. Solo ad aculei
    della loro misura: la punta spenta non cresce e non rientra."""
    return {f"{k}_lungo": v for k, v in follow({f"show_{n}": 1.0 for n in names}, how, lag).items()}


def wedge(x, y, center, start, end):
    """Una raggiera: 0 sul raggio start, 1 sul raggio end (gradi, antiorari da destra), in mezzo a poco a poco."""
    angle = np.degrees(np.arctan2(center[1] - y, x - center[0]))
    return np.clip((angle - start) / (end - start), 0, 1)


def crust(src, parts, inside, near=2.0, soft=1.4):
    """Il contorno grosso che sporge dalla sagoma del corpo e che nessuno ha preso: quello attaccato a un pezzo (near, in pixel del
    disegno) va a quel pezzo, quello a filo del corpo (soft) resta a lui,
    il resto si butta. Lasciato li' sarebbe una spina nera."""
    owner = np.full(src.shape[:2], -1)
    for k, part in enumerate(parts):
        owner[part.real[..., 3] > 0.5] = k
    whole = src[..., 3] > 0.5
    left = whole & (owner < 0)
    for shape in inside:
        left &= ~wider(poly_mask(shape) > 0.5, int(soft * src.shape[0] / 256.0))
    owner = settle(owner, (owner >= 0) | left)
    scale = src.shape[0] / 256.0
    for k, part in enumerate(parts):
        mine = left & (owner == k)
        mine &= wider(part.real[..., 3] > 0.5, int(near * scale))
        if mine.any():
            part.take_mask(src, mine)
            left &= ~mine
    src[left, 3] = 0.0


def cold(src, shape):
    """La punta spenta di un aculeo: gli stessi pixel di fuoco, color brace morta. E' il disegno di ricambio (osso show_...)."""
    out = src.copy()
    rgb = src[..., :3]
    hot = (rgb[..., 0] > rgb[..., 2] + 0.06) | (rgb.min(-1) > 0.86)
    light = np.clip(rgb.mean(-1, keepdims=True), 0, 1)
    ramp = np.array([[40, 22, 32], [66, 38, 50], [92, 58, 66], [132, 96, 98], [160, 128, 124]]) / 255.0
    out[..., :3] = ramp[np.clip((light[..., 0] * 5).astype(int), 0, 4)]
    out[..., 3] *= hot & (poly_mask(shape) > 0.5)
    return out


def wider(mask, pixels):
    """La maschera allargata di tanti pixel."""
    for k in range(pixels):
        grown = mask.copy()
        for axis in (0, 1):
            for way in (-1, 1):
                grown |= np.roll(mask, way, axis)
        mask = grown
    return mask


def snug(made, lid, eye, radius, line, half, thin=1.0):
    """La palpebra a mezz'asta non e' piu' larga dell'occhio tondo su cui scende. radius = raggio dell'occhio, line = quanto sta sotto
    la cima la riga della palpebra chiusa, half = mezza lunghezza della riga,
    thin = quanto e' stretto l'occhio (1 = tondo). Se l'occhio si spalanca, si allarga con lui."""
    for clip in made.values():
        t = clip["tracks"]
        if f"{lid}.lungo" not in t:
            continue
        down = np.clip(t[f"{lid}.lungo"], 0, 1) * line
        chord = np.sqrt(np.maximum(radius ** 2 - (radius - down) ** 2, 9.0))
        t[f"{lid}.largo"] = np.minimum((chord * thin + 1.0) / half, 1.0) * (1 + np.maximum(t.get(f"{eye}.lungo", 0.0), 0.0)) - 1.0
    return made


def swell(made, bones, share=0.9):
    """Muso e pancia si gonfiano e si schiacciano col corpo: se no, quando lui si appiattisce, resterebbero alti e farebbero uno spigolo."""
    for clip in made.values():
        t = clip["tracks"]
        for bone in bones:
            for what in ("lungo", "largo"):
                t[f"{bone}.{what}"] = t.get(f"{bone}.{what}", 0.0) + share * t[f"body.{what}"]
    return made


def stood(bones, tracks, size=256.0):
    """Le ossa in posa, a ogni fotogramma, proprio come le mette il gioco (rig_body.gd): ognuna si allarga per conto suo, e chi la
    segue ne eredita solo il posto e il giro. Torna perni di riposo, posti, giri e misure."""
    n = max(len(np.atleast_1d(v)) for v in tracks.values())
    get = lambda name, what: np.asarray(tracks.get(f"{name}.{what}", np.zeros(n)), float)
    at, turn, big = {}, {}, {}
    pivot = {b[0]: np.array([b[2][0], size - b[2][1]], float) for b in bones}
    for name, up, *_ in bones:
        shift = np.stack([-get(name, "x"), get(name, "y")], 1)
        if up is None:
            at[name], turn[name] = pivot[name] + shift, get(name, "giro")
        else:
            at[name] = at[up] + spun((pivot[name] - pivot[up]) * big[up], turn[up]) + shift
            turn[name] = turn[up] + get(name, "giro")
        long = get(name, "lungo")
        big[name] = np.stack([1 - 0.4 * long + get(name, "largo"), 1 + long], 1)
    return pivot, at, turn, big


def lowest(bones, tracks, points, size=256.0):
    """Quanto sta alto da terra il punto piu' basso, a ogni fotogramma."""
    pivot, at, turn, big = stood(bones, tracks, size)
    low = np.full(len(at[bones[0][0]]), np.inf)
    for (x, y), name in points:
        low = np.minimum(low, (at[name] + spun((np.array([x, size - y]) - pivot[name]) * big[name], turn[name]))[:, 1])
    return low


def tucked(made, bones, names, into="body"):
    """Il disegno di ricambio di un corpo intero (show_...) ha tante ossa: spente, ognuna si chiuderebbe nel suo perno, e fra un perno e
    l'altro resterebbero triangoli da vedere. Cosi' da spente si raccolgono tutte nello stesso punto, e non si vede niente. Aiuta
    dare alle ossa show_... un perno solo, quando si puo': accendendosi e spegnendosi hanno meno strada da fare."""
    for clip in made.values():
        t = clip["tracks"]
        _, at, _, _ = stood(bones, t)
        for name in names:
            show = f"show_{name}"
            on = np.broadcast_to(np.asarray(t.get(f"{show}.lungo", 0.0), float), (len(at[into]),)) > 0.5
            away = (at[f"show_{into}"] - at[show]) * ~on[:, None]
            t[f"{show}.x"], t[f"{show}.y"] = -away[:, 0], away[:, 1]
            # Molto sotto zero: fra un fotogramma e l'altro si spegne subito, e si accende solo quando e' arrivato.
            t[f"{show}.lungo"] = np.where(on, 1.0, -60.0)
    return made


def spun(v, degrees):
    a = np.radians(degrees)
    v = np.broadcast_to(v, (len(a), 2))
    return np.stack([v[:, 0] * np.cos(a) - v[:, 1] * np.sin(a), v[:, 0] * np.sin(a) + v[:, 1] * np.cos(a)], 1)


def above_ground(made, bones, points, floor=11.0, lies=("cade", "si_rialza"), lying=2.0):
    """Chi si gonfia, si gira o cade non finisce sotto terra: si alza quanto serve. Chi e' caduto (lies) a terra ci sta
    appoggiato (lying); gli altri tengono un po' di posto (floor) perche' code e pinne molli, arrivando, vanno oltre."""
    for title, clip in made.items():
        t = clip["tracks"]
        low = lowest(bones, t, points)
        lift = np.maximum((lying if title in lies else floor) - low, 0.0)
        if clip["loop"]:
            wide = np.max([np.roll(lift[:-1], k) for k in (-2, -1, 0, 1, 2)], 0)
            lift = np.mean([np.roll(wide, k) for k in (-2, -1, 0, 1, 2)], 0)
            lift = np.append(lift, lift[0])
        else:
            wide = np.max([np.roll(np.pad(lift, 3, mode="edge"), k)[3:-3] for k in (-2, -1, 0, 1, 2)], 0)
            lift = np.convolve(np.pad(wide, 2, mode="edge"), np.ones(5) / 5, "valid")
        t["body.y"] = t["body.y"] + lift
    return made
