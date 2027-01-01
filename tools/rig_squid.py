"""I calamari volanti, la parte comune ai tre stadi: come si toglie la pupilla per farla muovere, il bordo nero che sta dietro a un
tentacolo, il soffio d'aria che si vede solo quando serve, e il corpo che si riempie e si svuota. I gesti stanno in un file a testa."""

import numpy as np

from rig_core import FINE, RES, SIDE, Part, ellipse, grid, poly_mask, spread
from rig_core import curve as curve_through
from rig_four import curve, scaled
from rig_moves import RATE


def times(text, much):
    """La stessa riga (o elenco, funzione, numero) piu' forte o piu' piano."""
    if isinstance(text, list):
        return [times(one, much) for one in text]
    return scaled(text, much) if isinstance(text, str) else (lambda p: much * text(p)) if callable(text) else much * text


def size(names, text, wide=1.0):
    """Ossa che crescono insieme: text = in su (come lungo); wide = quanto di quello va anche in largo."""
    made = {}
    for name in [names] if isinstance(names, str) else names:
        made[f"{name}_lungo"] = text
        made[f"{name}_largo"] = times(text, wide)
    return made


def without_pupil(src, dash):
    """Il disegno senza la pupilla (dash: una maschera): in ogni colonna l'arancio di sopra sfuma in quello di sotto."""
    out = src.copy()
    hole = spread(dash, 2.0)
    for x in np.nonzero(hole.any(0))[0]:
        ys = np.nonzero(hole[:, x])[0]
        a, b = ys.min() - 1, ys.max() + 1
        t = ((np.arange(a, b + 1) - a) / (b - a))[:, None]
        t = np.round(t * 6) / 6
        out[a:b + 1, x, :3] = src[a, x, :3] * (1 - t) + src[b, x, :3] * t
    return out


def no_blot(part, wide=5.4):
    """Toglie il nero lontano dalla pelle (la macchia fra due tentacoli vicini): a ognuno resta solo il suo contorno."""
    skin = (part.real[..., 3] > 0.5) & (part.real[..., :3].max(-1) > 0.42)
    part.real[..., 3] *= spread(skin, wide * RES)
    return part


def rim(name, bones, front, src, ink, wide=5.0, skin_from=0.42):
    """Il contorno nero di un pezzo che nel disegno ha solo una riga sottile, perche' ne ha un altro dietro: sta in fondo a tutto, e si
    vede solo quando dietro non c'e' piu' nessuno. Da fermo lo coprono gli altri."""
    part = Part(name, bones, 0.0, ink)
    skin = (front.real[..., 3] > 0.5) & (front.real[..., :3].max(-1) > skin_from)
    part.under = np.zeros((SIDE, SIDE, 4), np.float32)
    part.under[..., :3] = np.array(ink) / 255.0
    part.under[..., 3] = spread(skin, wide * RES) & (src[..., 3] > 0.5)
    return part


def only_inside(part):
    """I colori stesi a mano restano dentro la forma nascosta del pezzo."""
    from PIL import Image
    img = np.asarray(part.img).copy()
    keep = np.zeros(img.shape[:2], bool)
    for shape in part.shapes:
        keep |= inside_fine(shape, img.shape)
    img[~keep] = 0
    part.img = Image.fromarray(img)
    return part


def cap(cx, cy, rx, ry, flat):
    """La parte di sopra di un ovale, tagliata dritta a quota flat: una palpebra di sopra. (cup: quella di sotto.)"""
    return [(x, min(y, flat)) for x, y in ellipse(cx, cy, rx, ry)]


def cup(cx, cy, rx, ry, flat):
    return [(x, max(y, flat)) for x, y in ellipse(cx, cy, rx, ry)]


AIR_LIGHT, AIR, AIR_SHADE = (246, 252, 255), (206, 232, 252), (134, 186, 234)


def smoke_ring(part, cx, cy, rx, ry):
    """Un anello d'aria visto di tre quarti: una ciambella grossa col buco, chiara davanti e azzurra sotto."""
    oval = lambda k, dx=0.0, dy=0.0: ellipse(cx + dx, cy + dy, rx * k, ry * k)
    part.fill(oval(1.0), AIR_SHADE, line=5.0).fill(oval(0.94, -1.6, -2.6), AIR).fill(ellipse(cx - 1, cy, rx * 0.36, ry * 0.5), part.ink)
    part.stroke([(cx - rx * 0.66, cy + ry * 0.36), (cx - rx * 0.76, cy), (cx - rx * 0.6, cy - ry * 0.46), (cx - rx * 0.2, cy - ry * 0.74)], 6.0, AIR_LIGHT)
    img = np.asarray(part.img).copy()
    hole = inside_fine(ellipse(cx - 1, cy, rx * 0.36 - 4.6, ry * 0.5 - 4.6), img.shape)
    img[hole] = 0
    from PIL import Image
    part.img = Image.fromarray(img)
    return part


def swoosh(points, widths):
    """Una striscia che segue points, larga widths (punto per punto): il contorno chiuso."""
    line = np.array(curve_through(points, 14), float)
    d = np.gradient(line, axis=0)
    d /= np.maximum(np.hypot(d[:, 0], d[:, 1]), 1e-6)[:, None]
    w = np.interp(np.linspace(0, 1, len(line)), np.linspace(0, 1, len(widths)), widths)[:, None] / 2
    side = np.stack([-d[:, 1], d[:, 0]], 1) * w
    return [tuple(p) for p in np.concatenate([line + side, (line - side)[::-1]])]


def gust(part, cx, cy):
    """Una folata sola che si arriccia davanti, come una virgola grassa: la coda dietro, il ricciolo verso il muso."""
    spine = [(cx + 76, cy + 26), (cx + 40, cy + 34), (cx + 2, cy + 32), (cx - 34, cy + 16), (cx - 46, cy - 12), (cx - 28, cy - 36), (cx + 2, cy - 34), (cx + 14, cy - 12), (cx - 2, cy + 2)]
    part.fill(swoosh(spine, [2, 16, 30, 38, 36, 31, 26, 19, 5]), AIR, line=5.0)
    light = [(x, y - 5) for x, y in spine[1:4]] + [(cx - 40, cy - 12), (cx - 24, cy - 31)]
    part.fill(swoosh(light, [1, 6, 9, 8, 2]), AIR_LIGHT)
    part.fill(swoosh([(cx + 50, cy + 39), (cx + 6, cy + 40), (cx - 26, cy + 28)], [1, 7, 2]), AIR_SHADE)
    return part


def crescent(part, cx, cy, radius, thick, half, bend=0.75):
    """Un'ondata sola: un arco grosso in mezzo e sottile alle punte, con la pancia verso il muso. half = mezza apertura in gradi."""
    a = np.radians(np.linspace(180 - half, 180 + half, 60))
    u = np.linspace(-1, 1, 60)
    arc = lambda r, k, dx=0.0: [(cx + dx + (r * bend) * np.cos(t), cy + r * np.sin(t)) for t in a[k]]
    whole = slice(None)
    inner = lambda share, dx=0.0: [(cx + dx + ((radius - thick * share * (1 - v * v)) * bend) * np.cos(t), cy + (radius - 0.25 * thick * share * (1 - v * v)) * np.sin(t)) for t, v in zip(a, u)]
    part.fill(arc(radius, whole) + inner(1.7)[::-1], AIR, line=5.0)
    k = slice(8, 52)
    part.fill(inner(0.22)[8:52] + inner(0.62)[8:52][::-1], AIR_LIGHT)
    part.fill(inner(1.2)[14:46] + inner(1.5)[14:46][::-1], AIR_SHADE)
    return part


def inside_fine(points, shape):
    from PIL import Image, ImageDraw
    img = Image.new("L", (shape[1], shape[0]), 0)
    ImageDraw.Draw(img).polygon([(x * FINE, y * FINE) for x, y in points], fill=255)
    return np.asarray(img) > 0


def lit(clip, bone, spans):
    """Un disegno di ricambio che si vede solo fra questi secondi: [(da, a)]."""
    n = int(round(clip["seconds"] * RATE)) + 1
    at = np.arange(n) / RATE
    on = np.zeros(n, bool)
    for a, b in spans:
        on |= (at >= a - 1e-6) & (at <= b + 1e-6)
    clip["tracks"][f"{bone}.via"] = np.where(on, 0.0, 1.0)


def puffs(made, bones, shown):
    """shown = {momento: {osso: [(da, a)]}}: tutti gli altri restano spenti."""
    for title, clip in made.items():
        for bone in bones:
            lit(clip, bone, shown.get(title, {}).get(bone, []))
    return made


def fly(clip, bone, x, y, big, turn=0.0):
    """Una cosa lanciata: va per conto suo (non col corpo), e cresce tutta insieme (big: -0.98 = niente, 0 = com'e' disegnata)."""
    t, s = clip["tracks"], clip["seconds"]
    a = curve(s, big, False)
    t[f"{bone}.x"] = curve(s, x, False) - t["body.x"]
    t[f"{bone}.y"] = curve(s, y, False) - t["body.y"]
    t[f"{bone}.giro"] = curve(s, turn, False) - t["body.giro"]
    t[f"{bone}.lungo"], t[f"{bone}.largo"] = a, 1.4 * a
    return clip


def lids(made, eyes):
    """Le palpebre in due pezzi che si incontrano: eyes = {nome: (raggio in largo, in alto, quanto scende quella di sopra, mezza riga)}.
    A meta' la riga e' larga quanto l'occhio li', mai di piu'."""
    for clip in made.values():
        t = clip["tracks"]
        for name, (rx, ry, fall, half) in eyes.items():
            down = np.clip(np.asarray(t.get(f"lid_{name}.lungo", np.zeros(len(t["body.y"]))), float), 0, 1)
            deep = down * fall
            chord = rx * np.sqrt(np.clip(1 - ((ry - deep) / ry) ** 2, 0.0, 1))
            up = np.clip((down - 0.5) / 0.5, 0, 1) ** 1.5
            t[f"lid_{name}.lungo"], t[f"lid_low_{name}.lungo"] = down, up
            t[f"lid_{name}.largo"] = np.where(down > 0.02, np.clip((chord + 1.5) / half, 0.05, 1.0), 0.02) - 1.0
            rise_ = up * (2 * ry - fall)
            low = rx * np.sqrt(np.clip(1 - ((ry - rise_) / ry) ** 2, 0.0, 1))
            t[f"lid_low_{name}.largo"] = np.where(up > 0.02, np.clip((low + 1.0) / rx, 0.05, 1.0), 0.02) - 1.0
    return made


def disc(cx, cy, r):
    x, y = grid()
    return np.hypot(x - cx, y - cy) <= r


def inside(points):
    return poly_mask(points) > 0.5


# --- Tentacoli che fanno da zampe (stadio 1) ---

SIDE_OF = {"fn": 1.0, "ff": 1.0, "hn": -1.0, "hf": -1.0}
# Dove va ogni ricciolo, rispetto al corpo (verso il muso, in su, giro), in ogni modo di tenerli.
WAYS = {
    "bunch": {"fn": (-14, -12, 62), "ff": (-34, -8, 66), "hn": (18, -12, -62), "hf": (38, -8, -66)},      # un fascio dietro, come un siluro
    "spread": {"fn": (24, 20, -30), "ff": (24, 40, -44), "hn": (-24, 20, 30), "hf": (-24, 40, 44)},       # a stella
    "fist": {"fn": (-6, 24, 66), "ff": (-20, 26, 74), "hn": (8, 24, -66), "hf": (22, 26, -74)},           # raccolti a pugno
    "toes": {"fn": (0, 9, 34), "ff": (-4, 9, 34), "hn": (2, 9, -34), "hf": (6, 9, -34)},                   # in punta di riccioli
}


def arms(clip, middle, air, pivot, drag=0.06, **ways):
    """I riccioli rispetto al corpo: ways = quanto (0-1) di ogni modo. In aria (air) girano col corpo e gli restano un po' indietro."""
    t, s, loop = clip["tracks"], clip["seconds"], clip["loop"]
    n = len(t["body.y"])
    flying = np.clip(curve(s, air, loop), 0, 1)
    turn = np.radians(np.asarray(t["body.giro"], float)) * flying
    at = np.arange(n) / RATE
    behind = {}
    for axis in "xy":
        v = np.asarray(t[f"body.{axis}"], float)
        back = (at - drag) % s if loop else np.maximum(at - drag, 0.0)
        behind[axis] = (np.interp(back, at, v) - v) * flying
    much = {way: curve(s, how, loop) for way, how in ways.items()}
    for foot in ("fn", "ff", "hn", "hf"):
        dx, dy, g = (sum(much[way] * WAYS[way][foot][k] for way in much) + np.zeros(n) for k in range(3))
        t[f"{foot}.x"] = t[f"{foot}.x"] + dx * np.cos(turn) + dy * np.sin(turn) + behind["x"]
        t[f"{foot}.y"] = t[f"{foot}.y"] - dx * np.sin(turn) + dy * np.cos(turn) + behind["y"]
        t[f"{foot}.giro"] = t[f"{foot}.giro"] + g
    clip["carried"] = {foot: flying for foot in SIDE_OF}
    return clip


def over_ground(made, bones, points, feet, floor=3.0, size_=256.0, lying=7.0):
    """Niente finisce sotto terra: il corpo si alza quanto serve (points = [(punto, osso)]), e in aria i tentacoli con lui;
    feet = {piede: [punti del ricciolo]}."""
    from rig_spines import lowest, spun
    pivot = {b[0]: b[2] for b in bones}
    for title, clip in made.items():
        t = clip["tracks"]
        room = lying if title in ("cade", "si_rialza") else floor
        smooth_ = lambda lift: np.convolve(np.pad(np.max(np.stack([np.roll(np.pad(lift, 3, mode="edge"), k)[3:-3] for k in (-2, -1, 0, 1, 2)]), 0), 2, mode="edge"), np.ones(5) / 5, "valid")
        lift = smooth_(np.maximum(room - lowest(bones, t, points), 0.0))
        t["body.y"] = t["body.y"] + lift
        for foot, dots in feet.items():
            share = np.asarray(clip.get("carried", {}).get(foot, 0.0), float)
            t[f"{foot}.y"] = t[f"{foot}.y"] + share * lift
            px, py = pivot[f"{foot}3"]
            low = np.min([size_ - py + t[f"{foot}.y"] + spun(np.array([x - px, py - y]), t[f"{foot}.giro"])[:, 1] for x, y in dots], 0)
            t[f"{foot}.y"] = t[f"{foot}.y"] + smooth_(np.maximum(0.0 - low, 0.0))
    return made
