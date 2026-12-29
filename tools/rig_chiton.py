"""I chitoni: quello che serve a tutti e tre, e nessun gesto. Placche rigide in fila che scorrono una sotto l'altra, una lingua che
si allunga, un corpo che poggia sempre per terra. I gesti stanno in rig_chiton_pebble, rig_chiton_tower e rig_chiton_grinder.

Si scrive come in rig_four: x, y = dove va il corpo; turn = gira sul suo perno; roll = gira attorno al suo mezzo; ogni altro nome e'
un osso (osso, osso_x, osso_y, osso_lungo, osso_largo, osso_via). lid = tutti e due gli occhi."""

import numpy as np

from rig_ant import Shell, soft, touch, turned
from rig_core import RES, SIDE, near_to, nearest, poly_mask
from rig_four import CHANNELS, WHEN, curve, later, layers, scaled

TALL = 256.0
TIMES = {**WHEN, "raschia": WHEN["morde"]}


class Body:
    """bones, hull = {osso: punti del bordo} per poggiare a terra; middle = attorno a cosa rotola; floor = la quota del terreno."""

    def __init__(self, bones, hull, middle, floor=3.0):
        self.shell, self.hull, self.middle, self.floor = Shell(bones), hull, middle, floor
        self.at = {b[0]: b[2] for b in bones}
        self.names = [b[0] for b in bones]


def act(b, s, beats=None, loop=False, stick=None, above=None, lands=True, **how):
    """Un movimento intero. stick = 1: il punto piu' basso sta a terra; above = quanto sopra. lands = False: niente appoggio."""
    c = lambda name: curve(s, how.pop(name, 0.0), loop)
    t = {}
    roll, turn = c("roll"), c("turn")
    pivot = b.at["body"]
    dx, dy = turned(b.middle[0] - pivot[0], pivot[1] - b.middle[1], roll)
    t["body.x"] = c("x") + dx - (b.middle[0] - pivot[0])
    t["body.y"] = c("y") - dy + (pivot[1] - b.middle[1])
    t["body.giro"] = roll + turn
    lid = c("lid")
    for name in b.names:
        if name.startswith(("lid_near", "lid_far")):
            t[f"{name}.lungo"] = np.clip(lid + c(name), 0, 1)
    for name in list(how):
        bone, _, channel = name.rpartition("_")
        key = f"{bone}.{channel}" if channel in CHANNELS + ("via",) and bone else f"{name}.lungo" if name.startswith("lid") else f"{name}.giro"
        assert key.split(".")[0] in b.names, f"osso che non c'e': {name}"
        t[key] = t.get(key, 0.0) + curve(s, how[name], loop)
    clip = {"seconds": s, "loop": loop, "tracks": t}
    if beats is not None:
        clip["beats"] = beats
    if lands:
        touch(b.shell, clip, b.hull, stick, floor=b.floor, above=None if above is None else curve(s, above, loop))
    return clip


def book(b):
    made = {}

    def do(title, s=None, loop=False, parts=(), **how):
        seconds, beats = TIMES.get(title, (s, None))
        made[title] = act(b, s or seconds, beats, loop, **layers(how, *parts))
    return made, do


def each(names, line, lag=0.03, shares=None, channel=""):
    """La stessa riga per ogni osso, uno dopo l'altro. shares = quanto a testa. line puo' essere anche una funzione del giro."""
    out = {}
    for i, name in enumerate(names):
        k = 1.0 if shares is None else shares[i]
        if callable(line):
            out[name + channel] = lambda p, k=k, d=lag * i: k * line(p - d)
        elif isinstance(line, str):
            out[name + channel] = scaled(later(line, lag * i), k)
        else:
            out[name + channel] = k * line
    return out


def last(clip):
    return {name: float(np.asarray(v).reshape(-1)[-1]) for name, v in clip["tracks"].items()}


def tidy(src):
    """Il filo chiaro rimasto attorno alla figura dal ritaglio dello sfondo: via, resta il contorno nero."""
    whole = src[..., 3] > 0.5
    rgb = src[..., :3]
    pale = whole & near_to(~whole, 1.4) & (rgb.max(-1) > 0.34)
    src[pale, 3] = 0.0


def fill_holes(src):
    """I buchini lasciati dentro la figura da chi ha tolto lo sfondo: prendono il colore che hanno accanto."""
    empty = src[..., 3] <= 0.5
    outside = np.zeros_like(empty)
    outside[0], outside[-1], outside[:, 0], outside[:, -1] = empty[0], empty[-1], empty[:, 0], empty[:, -1]
    for _ in range(400):
        grown = outside.copy()
        for line, back in ((grown, False), (grown[::-1], False), (grown.T, True), (grown.T[::-1], True)):      # a passate intere, nei quattro versi
            free = empty.T if back else empty
            free = free[::-1] if line.base is not None and line.strides[0] < 0 else free
            for k in range(1, len(line)):
                line[k] |= line[k - 1] & free[k]
        if (grown == outside).all():
            break
        outside = grown
    holes = empty & ~outside
    if holes.any():
        clean = ~empty & (src[..., :3].max(-1) > 0.45)
        dy, dx, off = nearest(clean)
        ys, xs = np.nonzero(holes & (off < 5 * RES))
        src[ys, xs, :3] = src[ys + dy[ys, xs], xs + dx[ys, xs], :3]
        src[ys, xs, 3] = 1.0


def blocky(paint, block=8):
    """Un disegno a quadretti grossi: paint(x, y) torna rgb (0-1) e dove c'e', per il centro di ogni quadretto (pixel dello sprite)."""
    n = SIDE // block
    y, x = np.mgrid[0:n, 0:n]
    rgb, mask = paint((x + 0.5) * block / RES, (y + 0.5) * block / RES)
    out = np.zeros((n, n, 4), np.float32)
    out[..., :3], out[..., 3] = rgb, mask
    return np.repeat(np.repeat(out, block, 0), block, 1)


def clean_cuts(src, parts, below, wide, tone):
    """Dopo il taglio: le scaglie di riga rimaste a una placca lungo quella che le sta davanti. Con la parte nascosta di fianco
    finirebbero in mezzo al metallo e si vedrebbero appena l'altra scorre: diventano metallo. parts = da dietro a davanti; below = sotto che luce e' riga;
    tone = il metallo in ombra che scorre sotto."""
    dark = src[..., :3].max(-1) < below
    for k, part in enumerate(parts):
        front = np.zeros(src.shape[:2], bool)
        for other in parts[k + 1:]:
            if other.real is not None:
                front |= other.real[..., 3] > 0.5
        if part.real is None or not (part.shapes or part.img) or not front.any():
            continue
        own = part.real[..., 3] > 0.5
        hidden = part.painted()[..., 3] > 0.5
        for shape in part.shapes:
            hidden |= poly_mask(shape) > 0.5
        body = own | (front & hidden)
        flakes = own & dark & near_to(front, 5.0) & ~near_to(~body, wide)
        if flakes.any():
            part.real[flakes, :3] = src[flakes, :3] = np.asarray(tone, np.float32) / 255.0


def tongue(bones, line, wide=1.0, slim=0.985):
    """Una lingua disegnata a parte, che da ferma non si vede: line = quanto e' fuori (0-1, o piu'), osso per osso dalla radice."""
    tracks = {}
    out = np.asarray(line, float)
    for i, bone in enumerate(bones):
        long = np.maximum(out, 1 - slim) - 1.0
        across = wide * np.clip(out * 3.0, 1 - slim, 1.0) * np.clip(1.0 - 0.18 * (out - 1.0), 0.7, 1.0)
        tracks[f"{bone}.lungo"], tracks[f"{bone}.largo"] = long, across - 1.0 + 0.4 * long
    return tracks
