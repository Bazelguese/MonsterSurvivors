"""Gli attrezzi della linea istrice: tenere a terra un corpo pieno di aculei. Ogni punto del bordo si segue coi pesi veri, con le
ossa messe in posa come fa il gioco: chi si gonfia, rotola o cade si alza quanto serve, e chi e' svenuto si posa proprio a terra."""

import numpy as np

from rig_core import RES, SIZE, Weights, hidden
from rig_float import EVEN
from rig_four import curve, follow, scaled
from rig_moves import keys
from rig_spines import spun, stood


def rim(parts, step=4, skip=()):
    """I punti del bordo di ogni pezzo, zampe escluse: {nome: (pezzo, punti)}."""
    made = {}
    for part in parts:
        if hidden(part.name) or part.name in skip or part.real is None:
            continue
        mask = part.real[1::RES, 1::RES, 3] > 0.5
        edge = mask & ~(np.roll(mask, 1, 0) & np.roll(mask, -1, 0) & np.roll(mask, 1, 1) & np.roll(mask, -1, 1))
        ys, xs = np.nonzero(edge)
        if len(xs):
            made[part.name] = (part, np.stack([xs[::step], ys[::step]], 1) + 0.5)
    return made


def low(recipe, edges, tracks):
    """Quanto sta alto da terra il punto piu' basso, a ogni fotogramma (pixel)."""
    pivot, at, turn, big = stood(recipe.BONES, tracks)
    names = [b[0] for b in recipe.BONES]
    best = None
    for part, pts in edges.values():
        w = Weights(recipe.BONES, pts)
        if len(part.bones) == 1:
            w.put(part.bones[0], 1.0)
        else:
            recipe.weigh(part, w)
        w = w.done()
        total = 0.0
        for i in np.nonzero(w.max(0) > 0.002)[0]:
            n = names[i]
            way = np.stack([pts[:, 0], SIZE - pts[:, 1]], 1) - pivot[n]
            a = np.radians(turn[n])[:, None]
            total = total + w[:, i] * (at[n][:, 1:2] + way[:, 0] * big[n][:, :1] * np.sin(a) + way[:, 1] * big[n][:, 1:] * np.cos(a))
        best = total.min(1) if best is None else np.minimum(best, total.min(1))
    return best


def soft(lift, loop):
    """Lo stesso rialzo, senza scatti."""
    n = 2
    if loop:
        wide = np.max([np.roll(lift[:-1], k) for k in range(-n, n + 1)], 0)
        out = np.mean([np.roll(wide, k) for k in range(-n, n + 1)], 0)
        return np.append(out, out[0])
    wide = np.max([np.roll(np.pad(lift, n + 1, mode="edge"), k)[n + 1:-n - 1] for k in range(-n, n + 1)], 0)
    return np.convolve(np.pad(wide, n, mode="edge"), np.ones(2 * n + 1) / (2 * n + 1), "valid")


def grounded(made, recipe, edges, floor=3.0, lies=None, rest=1.0):
    """floor = quanto resta alto chi si muove; lies = {momento: riga da 0 a 1}: quanto, in quel punto, il corpo e' posato a terra
    (1 = il punto piu' basso tocca proprio, anche se bisogna scendere)."""
    for title, clip in made.items():
        t = clip["tracks"]
        under = low(recipe, edges, t)
        lift = soft(np.maximum(floor - under, 0.0), clip["loop"])
        if lies and title in lies:
            much = keys(clip["seconds"], [tuple(float(v) for v in w.split(":")) for w in lies[title].split()])[:len(under)]
            lift = lift * (1 - much) + much * (rest - under)
        t["body.y"] = np.asarray(t["body.y"], float) + lift
        for foot, share in clip.get("carried", {}).items():
            t[f"{foot}.y"] = np.maximum(t[f"{foot}.y"] + share * lift, 0.0)
    return made


def even(names, how, lag=0.0):
    """Tanti aculei che crescono (0.3) o spariscono (-0.985) restando delle stesse proporzioni, uno dopo l'altro."""
    tall = follow({n: 1.0 for n in names}, how, lag)
    less = lambda v: scaled(v, EVEN) if isinstance(v, str) else (lambda p: EVEN * v(p)) if callable(v) else [less(k) for k in v] if isinstance(v, list) else EVEN * v
    return {**{f"{n}_lungo": v for n, v in tall.items()}, **{f"{n}_largo": less(v) for n, v in tall.items()}}


def each(names, line):
    """La stessa riga per tutti (o una funzione del numero d'ordine che la da')."""
    return {n: line(i) if callable(line) else line for i, n in enumerate(names)}


def give(src, one, other, points):
    """Quello che 'one' ha dentro il poligono passa a 'other' (un filo di contorno rimasto al pezzo sbagliato)."""
    from rig_cut import area_of
    a, b = one.real[..., 3] > 0.5, other.real[..., 3] > 0.5
    moved = a & area_of(points)
    one.real = other.real = None
    one.take_mask(src, a & ~moved)
    other.take_mask(src, b | moved)


def lines_of(spines, at):
    """Dove va ogni aculeo perche' punti da quella parte: at(aculeo, posto da 0 a 1) = angolo voluto (0 = verso la coda, 90 = in su,
    180 = verso il muso). Ritorna di quanto deve girare ognuno."""
    out = {}
    for i, s in enumerate(spines):
        way = s.tip - s.base
        now = np.degrees(np.arctan2(-way[1], way[0]))
        out[s.name] = float((at(s, i / max(len(spines) - 1, 1)) - now + 180.0) % 360.0 - 180.0)
    return out


def tinted(part, kind):
    """Il disegno di ricambio di una saetta: hot = tutta bianca col bordo giallo (ci passa la carica), cold = spenta, color piombo."""
    from rig_core import over
    from rig_core import near_to, nearest
    out = part.painted().copy() if part.img is not None else np.zeros_like(part.real)
    out = over(out, part.real) if part.real is not None else out
    rgb = out[..., :3]
    light = rgb.max(-1) > 0.35
    # Il filo grigio sfumato sul bordo del disegno e' riga, non luce.
    solid = out[..., 3] > 0.5
    light &= ~(near_to(~solid, 2.0) & (rgb.max(-1) < 0.86) & (rgb.max(-1) - rgb.min(-1) < 0.2))
    rgb[solid & ~light & (rgb.max(-1) > 0.35)] = np.array(part.ink) / 255.0
    ramp = np.array([[66, 58, 70], [88, 80, 92], [116, 108, 120]]) / 255.0
    if kind == "cold":
        tone = ramp[np.digitize(rgb[..., 2], [0.5, 0.8])]
    else:
        edge = light & near_to(~light, 1.2)
        tone = np.where(edge[..., None], np.array([255, 244, 140]) / 255.0, 1.0)
    out[..., :3] = np.where(light[..., None], tone, rgb)
    # Un filo piu' larga: sul bordo non si deve vedere il giallo che c'e' sotto.
    full = out[..., 3] > 0.5
    dy, dx, off = nearest(full)
    ys, xs = np.nonzero(~full & (off <= 0.8 * RES))
    out[ys, xs] = out[ys + dy[ys, xs], xs + dx[ys, xs]]
    return out


def alone(made, recipe, title, bone, x, y, grow, giro="0:0"):
    """Una cosa che si stacca dal corpo (un ciuffo, una lama) e sta dove le si dice, qualunque cosa lui faccia: x = quanto e' avanti al
    centro del disegno, y = quanto e' alta da terra, grow = quanto e' grande (0 = non c'e'). Il suo osso comincia per lid_: da fermo non si vede.
    Va chiamata dopo grounded, che sposta il corpo."""
    clip = made[title]
    s, t = clip["seconds"], clip["tracks"]
    pivot, at, turn, big = stood(recipe.BONES, t)
    home = at["body"] + spun((pivot[bone] - pivot["body"]) * big["body"], turn["body"])
    size = np.clip(curve(s, grow), 0.0, None)
    t[f"{bone}.x"] = home[:, 0] - (SIZE * 0.5 - curve(s, x))
    t[f"{bone}.y"] = curve(s, y) - home[:, 1]
    t[f"{bone}.giro"] = curve(s, giro) - turn["body"]
    t[f"{bone}.lungo"], t[f"{bone}.largo"] = size, np.maximum(size - 1.0, -0.999)
    return made


def snapped(made, above=0.5, half=True):
    """L'occhio non passa mai dalla mezza chiusura, che sembra un sorriso: sopra above e' chiuso del tutto; half = fino a li' puo' stare socchiuso."""
    for clip in made.values():
        for name in [n for n in clip["tracks"] if n.startswith("lid_") and n.split(".")[0] not in ("lid_near", "lid_far") and f"{n.split('.')[0]}.largo" not in clip["tracks"]]:
            # Le cose che si staccano non sono palpebre: ci sono solo dove le mette alone.
            clip["tracks"][name] = np.zeros_like(clip["tracks"][name])
            clip["tracks"][name.split(".")[0] + ".largo"] = np.full_like(clip["tracks"][name], -0.999)
        for name in ("lid_near.lungo", "lid_far.lungo"):
            v = np.asarray(clip["tracks"].get(name, 0.0), float)
            clip["tracks"][name] = np.where(v >= above, 1.0, v if half else np.minimum(v, 0.0))
    return made


def gone(made, names):
    """Una lama partita non lascia puntini: quando e' ridotta a niente sparisce proprio."""
    for clip in made.values():
        t = clip["tracks"]
        for n in names:
            small = np.asarray(t.get(f"{n}.lungo", 0.0), float) < -0.9
            if small.any():
                t[f"{n}.via"] = small.astype(float)
    return made


def copied(image, one, other, wide):
    """Il disegno di una lama rifatto sulla misura di un'altra: one, other = (base, punta); wide = quanto e' larga rispetto alla prima."""
    a, b, c, d = (np.array(p, float) for p in (*one, *other))
    way, to = (b - a) / np.hypot(*(b - a)), (d - c) / np.hypot(*(d - c))
    ys, xs = np.mgrid[0:image.shape[0], 0:image.shape[1]]
    x, y = (xs // RES) + 0.5 - c[0], (ys // RES) + 0.5 - c[1]
    along, side = (x * to[0] + y * to[1]) * np.hypot(*(b - a)) / np.hypot(*(d - c)), (-x * to[1] + y * to[0]) / wide
    sx, sy = a[0] + along * way[0] - side * way[1], a[1] + along * way[1] + side * way[0]
    inside = (sx >= 0) & (sy >= 0) & (sx < SIZE) & (sy < SIZE)
    col, row = (np.clip(v, 0, SIZE - 1).astype(int) * RES + RES // 2 for v in (sx, sy))
    out = image[row, col].copy()
    out[..., 3] = np.where(inside & (out[..., 3] > 0.5), 1.0, 0.0)
    return out
