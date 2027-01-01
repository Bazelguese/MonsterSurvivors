"""Chi sta sospeso e non ha zampe da piantare: pesci, squali, pipistrelli. I gesti si scrivono come per chi ha quattro zampe
(rig_four), qui si aggiunge solo quello che vale per ogni momento: quanto sta alto da terra, l'onda che gli corre lungo il
corpo e il galleggiare. Chi cade perde l'una e l'altro, chi si rialza li ritrova. Il carattere sta nei file di ognuno."""

import re
from pathlib import Path

import numpy as np
from PIL import Image

from rig_four import TAU, Four, scaled
from rig_moves import RATE

SPRITES = Path(__file__).resolve().parent.parent / "art/sprites"


class Float(Four):
    """Come Four, ma senza piedi: hip e shoulder sono la radice della coda e le spalle (i perni di rear e dive)."""

    def __init__(self, bones, hip, shoulder, middle, **how):
        super().__init__(bones, hip=hip, shoulder=shoulder, middle=middle, **how)


def alive(title, u, lost=0.36, found=(0.2, 0.5)):
    """1 da vivo; cadendo va a zero, rialzandosi torna."""
    if title == "cade":
        return 1 - np.clip(u / lost, 0, 1)
    if title == "si_rialza":
        return np.clip((u - found[0]) / (found[1] - found[0]), 0, 1)
    return np.ones(len(u))


def afloat(made, hover, spine=(), waves=None, bob=0.0, bobs=1, lost=0.36, found=(0.2, 0.5)):
    """hover = quanto sta alto; spine = [(osso, gradi, ritardo in giri)] l'onda dalla testa alla coda; waves = {momento: (quante
    onde, quanto grandi)}, "" per tutti gli altri; bob = quanto galleggia su e giu' (nei movimenti che girano in tondo)."""
    waves = waves or {}
    for title, clip in made.items():
        t, s = clip["tracks"], clip["seconds"]
        n = int(round(s * RATE)) + 1
        u = np.linspace(0, 1, n)
        live = alive(title, u, lost, found)
        live = live * live * (3 - 2 * live)
        t["body.y"] = t["body.y"] + hover * live
        if clip["loop"] and bob:
            t["body.y"] = t["body.y"] + bob * np.sin(TAU * bobs * u)
        times, much = waves.get(title, waves.get("", (0, 0.0)))
        for bone, degrees, after in spine if much else ():
            t[f"{bone}.giro"] = np.asarray(t.get(f"{bone}.giro", np.zeros(n)), float) + live * much * degrees * np.sin(TAU * (times * u - after))
    return made


EVEN = 1.4


def both(name, text, wide=1.0):
    """Un osso che cresce o si stringe tutto (un anello, un occhio): lungo e largo insieme. Chi si allunga si assottiglia da se', quindi
    per restare delle stesse proporzioni (e per sparire davvero, a -0.985) wide dev'essere EVEN."""
    less = scaled(text, wide) if isinstance(text, str) else (lambda p: wide * text(p)) if callable(text) else wide * text
    return {f"{name}_lungo": text, f"{name}_largo": less}


def one_after(names, start, step, line, tail=""):
    """La stessa riga per ogni osso, ognuno un poco dopo: line usa {0}, {1}... per i secondi contati dal suo inizio."""
    return {name: re.sub(r"\{([-\d.]+)\}", lambda m: f"{start + step * i + float(m[1]):.3f}", line) + " " + tail for i, name in enumerate(names)}


def stride(made, **how):
    for title, pixels in how.items():
        made[title]["stride"] = pixels
    return made


def quicken(made, title, seconds):
    """Lo stesso movimento, ma in meno tempo: per un passo che deve reggere la corsa del domatore."""
    clip, many = made[title], int(round(seconds * RATE)) + 1
    for name, values in clip["tracks"].items():
        v = np.asarray(values, float)
        if v.ndim and len(v) > 1:
            clip["tracks"][name] = np.interp(np.linspace(0, len(v) - 1, many), np.arange(len(v)), v)
    clip["seconds"] = seconds
    return made


def lay_down(made, gap, falls=(0.6, 0.86), rises=(0.03, 0.2)):
    """Chi, svenuto, resta sospeso di gap pixel si posa: scende mentre cade e risale rialzandosi, senza cambiare posa. Quanto
    manca lo dice il controllo "alla fine poggia a terra" della vetrina. falls e rises = fra quali parti del movimento."""
    for title, (a, b), way in (("cade", falls, 1.0), ("si_rialza", rises, -1.0)):
        t = made[title]["tracks"]
        y = np.asarray(t["body.y"], float)
        u = np.clip((np.linspace(0, 1, len(y)) - a) / (b - a), 0, 1)
        u = u * u * (3 - 2 * u)
        t["body.y"] = y - gap * (u if way > 0 else 1 - u)
    return made


def off_ground(made, bones, picture, room=0.0, floor=254.0, flipped=False, extra=(), legs=()):
    """Chi si gira tutto intero (una picchiata, una caduta) non finisce sotto terra: si alza quanto serve. Si guardano i bordi
    del disegno, ognuno portato dal suo osso e da quelli sopra; extra = altri
    [(punto, osso)] da tenere d'occhio. legs = le ossa delle zampe (LEGS della ricetta): chi le ha si accuccia piegandole, e qui non
    vanno contate, se no ogni accucciata verrebbe annullata."""
    alpha = np.asarray(Image.open(SPRITES / f"{picture}.png").convert("RGBA"))[..., 3] > 128
    ys, xs = np.nonzero(alpha)
    xs = 255 - xs if flipped else xs
    ways = np.linspace(0, TAU, 72, endpoint=False)
    rim = np.array(sorted({(int(xs[k]), int(ys[k])) for a in ways for k in [int(np.argmax(xs * np.cos(a) + ys * np.sin(a)))]}), float)
    bone = {b[0]: (b[1], np.array(b[2], float), np.array(b[3], float)) for b in bones if not b[0].startswith(("lid", "fan", "w"))}

    def far(p, a, b):
        u = np.clip(np.dot(p - a, b - a) / max(np.dot(b - a, b - a), 1e-6), 0, 1)
        return np.hypot(*(p - a - u * (b - a)))
    # Le punte delle ossa contano anche loro: una coda che si arriccia non e' sul bordo del disegno.
    points = [(p, min(bone, key=lambda n: far(p, *bone[n][1:]))) for p in rim] + [(b, n) for n, (_, a, b) in bone.items() if n != "body"]
    skip = {name for leg in legs for name in leg[:3]}
    points = [(p, name) for p, name in points if name not in skip]
    points += [(np.array(p, float), name) for p, name in extra]
    for clip in made.values():
        t = clip["tracks"]
        n = len(t["body.y"])
        get = lambda name: np.asarray(t[name], float) if name in t else np.zeros(n)
        low = np.full(n, np.inf)
        for p, name in points:
            x, y = np.full(n, p[0]), np.full(n, p[1])
            while name is not None:
                up, a, b = bone[name]
                way = (b - a) / max(np.hypot(*(b - a)), 1e-6)
                dx, dy = x - a[0], y - a[1]
                along = (dx * way[0] + dy * way[1]) * (1 + get(f"{name}.lungo"))
                side = (dy * way[0] - dx * way[1]) * (1 + get(f"{name}.largo"))
                dx, dy = along * way[0] - side * way[1], along * way[1] + side * way[0]
                g = np.radians(get(f"{name}.giro"))
                x = a[0] + dx * np.cos(g) + dy * np.sin(g) - get(f"{name}.x")
                y = a[1] - dx * np.sin(g) + dy * np.cos(g) - get(f"{name}.y")
                name = up
            low = np.minimum(low, floor - y)
        need = np.maximum(-room - low, 0.0)
        wide = np.max(np.stack([np.roll(np.pad(need, 3, mode="edge"), k)[3:-3] for k in (-2, -1, 0, 1, 2)]), 0)
        lift = np.convolve(np.pad(wide, 2, mode="edge"), np.ones(5) / 5, "valid")
        t["body.y"] = t["body.y"] + lift
        for foot, share in clip.get("carried", {}).items():
            t[f"{foot}.y"] = t[f"{foot}.y"] + share * lift
    return made
