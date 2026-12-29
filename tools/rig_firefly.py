"""La luce delle lucciole, comune ai tre stadi: quanto e' accesa la lampada si scrive in una riga come ogni altro momento
(1 = come nel disegno, 0 = spenta, sopra 1 = abbaglia), e qui diventa un disegno di ricambio per volta: la luce scende e sale a
gradini vicini, mai di colpo fra acceso e spento. Le ossa dei ricambi (glow_...) stanno nel perno della lampada e ne
prendono la misura. I raggi escono quando la luce passa 1."""

import numpy as np

from rig_core import RES, near_to, nearest, over, poly_mask, settle, spread
from rig_float import EVEN
from rig_four import curve

INK = np.array([34, 26, 2]) / 255.0
LEVELS = (("dark", -9.0, 0.16), ("low", 0.16, 0.45), ("dim", 0.45, 0.8), ("flash", 1.25, 9.0))


def bones(parent, pivot, tip, key=""):
    """key = di che cosa sono i ricambi, quando non e' la lampada intera (l'occhio, la palpebra)."""
    return [(f"glow_{name}{key}", parent, pivot, tip) for name, *_ in LEVELS]


def skins(new, drawing, tones, key=""):
    """I quattro ricambi: drawing = la lampada intera (anche dov'e' coperta), tones = {nome: funzione dai colori ai colori}."""
    made = []
    if key:
        # Un filo piu' larghi dell'originale, che resta sotto: se no ai bordi se ne vedrebbero i puntini accesi.
        seen = drawing[..., 3] > 0.5
        dy, dx, far = nearest(seen)
        ys, xs = np.nonzero(far <= 0.9 * RES)
        drawing = drawing.copy()
        drawing[ys, xs] = drawing[ys + dy[ys, xs], xs + dx[ys, xs]]
        drawing[ys, xs, 3] = 1.0
    for name, *_ in LEVELS:
        part = new(f"show_{name}{key}", [f"glow_{name}{key}"])
        part.under = drawing.copy()
        part.under[..., :3] = np.clip(tones[name](drawing[..., :3]), 0, 1)
        made.append(part)
    return made


def ramp(*colors):
    """Dal piu' scuro al piu' chiaro: la luce di ogni punto sceglie il colore (0-255), a fasce morbide."""
    table = np.array(colors, float) / 255.0

    def paint(rgb):
        light = rgb.mean(-1)
        at = np.clip(light, 0, 1) * (len(table) - 1)
        low = np.clip(at.astype(int), 0, len(table) - 2)
        u = (at - low)[..., None]
        return table[low] * (1 - u) + table[low + 1] * u
    return paint


def shine(made, lights, rays=(), burst=0.45, reach=1.0, lamp="lamp", swell=0.0, more=None, even=False):
    """lights = {momento: riga}; chi non c'e' resta accesa. rays = le ossa dei raggi (o delle scintille), che partono uno
    dopo l'altro; reach = quanto si allungano oltre il disegno; swell = quanto la lampada si gonfia
    quando abbaglia e si stringe quando si spegne; more = {ricambi in piu': l'osso di cui prendono la misura}; even = i raggi
    crescono uguali da ogni parte (cerchi)."""
    for title, clip in made.items():
        t, s = clip["tracks"], clip["seconds"]
        n = len(np.asarray(t["body.y"]))
        how = lights.get(title, 1.0)
        if isinstance(how, str) and float(how.split()[-1].split(":")[0].strip("^").split("~")[0]) < s - 1e-6:
            how += f" {s}:{how.split()[0 if clip['loop'] else -1].split(':')[1]}"      # l'ultimo valore resta fino in fondo
        light = np.asarray(curve(s, how, clip["loop"]), float)
        if swell:
            for what, share in (("lungo", 1.0), ("largo", EVEN)):
                t[f"{lamp}.{what}"] = np.asarray(t.get(f"{lamp}.{what}", np.zeros(n)), float) + share * swell * np.clip(light - 1, -0.6, 0.7)
        for key, like in {"": lamp, **(more or {})}.items():
            for name, start, end in LEVELS:
                t[f"glow_{name}{key}.via"] = np.where((light >= start) & (light < end), 0.0, 1.0)
                if f"{like}.via" in t:
                    t[f"glow_{name}{key}.via"] = np.maximum(t[f"glow_{name}{key}.via"], t[f"{like}.via"])
                for what in ("lungo", "largo"):
                    if f"{like}.{what}" in t:
                        t[f"glow_{name}{key}.{what}"] = np.asarray(t[f"{like}.{what}"], float)
        at = np.linspace(0, s, n)
        for k, ray in enumerate(rays):
            late = np.interp((at - 0.014 * k) % s if clip["loop"] else np.maximum(at - 0.014 * k, 0), at, light)
            out = np.clip((late - 1.12) / burst, 0, 1)
            t[f"{ray}.lungo"] = -0.985 + (0.985 + reach) * out
            t[f"{ray}.largo"] = np.maximum(-0.985 * EVEN * (1 - out), -0.985 * EVEN) + (EVEN if even else 0.5) * reach * out
            t[f"{ray}.via"] = np.where(out > 0.02, 0.0, 1.0)
    return made


def whole(part, room):
    """Un pezzo com'e' alla fine: il disegno vero e, sotto quelli che lo coprono, la parte dipinta."""
    seen = part.real
    back = part.painted()
    back[..., 3] *= room & (seen[..., 3] < 0.5)
    return over(back, seen)


def divide(src, cuts, ink=0.165, wide=4.4, lines=None, bright=None, limits=None, hair=1.4):
    """Il taglio delle lucciole, che hanno tutte lo stesso nero e un contorno grosso uguale dappertutto: cuts = [(pezzo, poligono)]
    da quello piu' davanti; ink = quanto e' scuro il contorno, o la funzione che lo riconosce; ognuno ha la sua pelle, e attorno una riga larga wide (lines = {pezzo: la sua}) che e' sua se nessuno sta piu'
    avanti. Il resto del nero va al piu' vicino. bright = {pezzo luminoso: quali colori sono suoi}: il suo colore non va mai agli altri, e lungo il taglio non
    gli resta niente di scuro. limits = {pezzo: (fin dove arriva, quanto contorno attorno)}: il nero oltre, nelle fessure fra due pezzi, va a chi e' li' accanto."""
    lines, bright, limits = lines or {}, bright or {}, limits or {}
    whole = src[..., 3] > 0.5
    rgb = src[..., :3]
    black = whole & (ink(rgb) if callable(ink) else rgb.max(-1) < ink)
    clean = whole & ~spread(black, 2.0) & ~spread(~whole, 5.0)
    owner, taken = np.full(whole.shape, -1), np.zeros_like(whole)
    areas = [shape if isinstance(shape, np.ndarray) else poly_mask(shape) > 0.5 for _, shape in cuts]
    for k, (part, _) in enumerate(cuts):
        if part.name in bright:
            owner[whole & areas[k] & bright[part.name](rgb)] = k
    for k, area in enumerate(areas):
        owner[clean & area & ~taken & (owner < 0)] = k
        taken |= area
    skin = owner.copy()
    for k, (part, _) in enumerate(cuts):
        zone = nearest(skin == k)[2] <= lines.get(part.name, wide) * RES
        owner[whole & (owner < 0) & zone] = k
    owner = settle(owner, whole)
    room = {k: spread(poly_mask(limits[part.name][0]) > 0.5, limits[part.name][1] * RES) for k, (part, _) in enumerate(cuts) if part.name in limits}
    lost = np.zeros_like(whole)
    for k, area in room.items():
        lost |= (owner == k) & ~area
    if lost.any():
        best, chosen = np.full(whole.shape, 1e9), np.full(whole.shape, -1)
        for k in range(len(cuts)):
            far = nearest((owner == k) & ~lost)[2] + (0 if k not in room else np.where(room[k], 0, 1e6))
            chosen = np.where(far < best, k, chosen)
            best = np.minimum(best, far)
        owner[lost] = np.where(best < 1e5, chosen, -1)[lost]      # chi non e' di nessuno se ne va: fili nelle fessure
    # Una sbavatura luminosa rimasta agli altri torna nera.
    for k, (part, _) in enumerate(cuts):
        if part.name in bright:
            smear = whole & (owner != k) & near_to(owner == k, 4.0) & (rgb[..., 1] > 0.24) & (rgb[..., 1] > rgb[..., 2] * 1.7)
            src[smear, :3] = INK
    rgb = src[..., :3]
    fresh = rgb.copy()
    for k, (part, _) in enumerate(cuts):
        # Lungo il taglio la riga e' di chi sta davanti: qui sotto continua la pelle, senza filetti scuri.
        front = whole & (owner >= 0) & (owner < k)
        body = (owner == k) | (front & (part.painted()[..., 3] > 0.5))
        good = (skin == k) & (bright[part.name](rgb) if part.name in bright else True)
        stain = (owner == k) & ~good & ~spread(~body, (wide + 0.8) * RES) & near_to(front, 24.0 if part.name in bright else 3.0)
        if stain.any():
            dy, dx, _ = nearest(good)
            ys, xs = np.nonzero(stain)
            fresh[ys, xs] = rgb[ys + dy[ys, xs], xs + dx[ys, xs]]
    src[..., :3] = fresh
    for k, (part, _) in enumerate(cuts):
        part.keeps, part.grow, part.real = True, 0.0, None
        # Le punte sottili come un pelo, resti del contorno di chi stava accanto, si tolgono.
        mine = owner == k
        body = mine | (part.painted()[..., 3] > 0.5)
        firm = spread(~spread(~body, hair * RES), hair * RES + 1.0)
        part.take_mask(src, mine & firm)
