"""Le penne del cuculo: ognuna e' un pezzo con un osso solo e il suo contorno intero, anche dove nel disegno la copre la vicina o
la spalla. Se piu' penne stanno sullo stesso pezzo, aprendosi a ventaglio il nero fra l'una e l'altra si strappa a denti di sega."""

import numpy as np

import rig_dots
from rig_core import RES, SIDE, near_to, nearest, poly_mask, settle, smooth_shape, spread

DOT = 2 * RES       # il quadretto del disegno: le parti nuove hanno gli stessi gradini


def dotted(mask):
    n = SIDE // DOT * DOT
    small = mask[:n, :n].reshape(n // DOT, DOT, n // DOT, DOT).mean((1, 3)) > 0.5
    return np.repeat(np.repeat(small, DOT, 0), DOT, 1)


def lint(src, most=140):
    """La carta rimasta nel disegno: macchioline grigie che si affacciano sul vuoto. Prendono il nero del contorno."""
    whole = src[..., 3] > 0.5
    rgb = src[..., :3]
    pale = whole & (rgb.min(-1) > 0.35) & (rgb.max(-1) - rgb.min(-1) < 0.1)
    edge = nearest(~whole)[2] < 2.1
    for spot in rig_dots.loose(pale):
        if len(spot) <= most and edge[spot[:, 0], spot[:, 1]].any():
            src[spot[:, 0], spot[:, 1], :3] = (0.01, 0.012, 0.02)


def owners(shapes, free, dark, wide):
    """Di quale penna e' ogni pixel libero: i colori secondo il contorno (vince chi sta davanti), il nero a chi ce l'ha accanto, per quanto
    e' larga una riga; il resto al piu' vicino. Le scaglie piu' sottili di una riga vanno all'altra."""
    out = np.full(free.shape, -1)
    for k, shape in enumerate(shapes):
        out[free & ~dark & shape] = k
    out = settle(out, free & ~dark)
    skins = [out == k for k in range(len(shapes))]
    for k in range(len(shapes))[::-1]:
        if skins[k].any():
            out[free & dark & (out < 0) & (nearest(skins[k])[2] <= wide * RES)] = k
    out = settle(out, free)
    for k in range(len(shapes)):
        mine = out == k
        flakes = mine & dark & ~spread(~spread(~(mine | ~free), 2.3), 2.3)
        out[flakes] = -1
    out = settle(out, free)
    # Fuori dal suo contorno una penna non ha niente: va a quella accanto, e il nero in fondo all'angolo fra due penne non e' di nessuna
    # (aperte, sarebbe una ragnatela).
    room = [near_to(dotted(shape), 1.0) for shape in shapes]
    for k in range(len(shapes)):
        spare = (out == k) & ~room[k]
        out[spare] = -1
        for j in range(len(shapes)):
            out[spare & room[j]] = j
    return out


def plumes(src, feathers, area, front, ink, wide=4.2, torn=(), hidden=None):
    """feathers = [(pezzo, contorno, (radice, punta))] da quella dietro a quella davanti. area = dove nel disegno ci sono le penne; front = i
    pixel di chi le copre; torn = strappi neri del disegno da chiudere (forma, colore); hidden = il colore di cio' che non si
    vede mai da fermo, se quello preso piu' avanti non va. Da ferme restano i pixel del disegno; il resto della penna (sotto la vicina, sotto la spalla) si rifa' coi suoi."""
    rgb = src[..., :3]
    whole = src[..., 3] > 0.5
    # La carta rimasta fra una penna e l'altra.
    dust = area & ~front & (rgb.min(-1) > 0.4) & (rgb.max(-1) - rgb.min(-1) < 0.1) & (nearest(~whole)[2] < 2.3 * RES)
    src[dust, 3] = 0.0
    shapes = [poly_mask(smooth_shape(points)) > 0.5 for _, points, _ in feathers]
    free = (area | (np.any(shapes, 0) & whole & (rgb.max(-1) < 0.3))) & ~front
    for spot, tone in torn:
        rgb[poly_mask(spot) > 0.5] = np.array(tone) / 255.0
    free &= src[..., 3] > 0.5
    owner = owners(shapes, free, rgb.max(-1) < 0.3, wide)
    src[free & (owner < 0) & ~near_to(whole & ~free, 2.5), 3] = 0.0
    for k, (part, _, _) in enumerate(feathers):
        part.take_mask(src, owner == k)
    for (part, _, (root, tip)), shape in zip(feathers, shapes):
        shape = dotted(shape)
        mine = part.real[..., 3] > 0.5
        good = mine & (src[..., :3].max(-1) > 0.36)
        good &= ~near_to(~mine, 0.8) & ~near_to(mine & (src[..., :3].max(-1) < 0.24), 0.8)
        dy, dx, _ = nearest(good)
        # Il filo bruno che la spalla lascia sul bordo della penna.
        ys, xs = np.nonzero(mine & near_to(front, 1.6) & (src[..., 2] - src[..., 0] < 0.1) & (src[..., :3].min(-1) < 0.6) & (src[..., :3].max(-1) > 0.13))
        src[ys, xs, :3] = part.real[ys, xs, :3] = src[ys + dy[ys, xs], xs + dx[ys, xs], :3]
        color = src[..., :3].copy()
        ys, xs = np.nonzero(shape & ~good)
        color[ys, xs] = src[ys + dy[ys, xs], xs + dx[ys, xs], :3]
        # Sotto la spalla la penna continua com'e' piu' avanti.
        way = np.array(tip, float) - root
        way /= np.hypot(*way)
        left = shape & ~mine
        for step in range(2, 40 * RES):
            ys, xs = np.nonzero(left)
            if not len(ys):
                break
            v, u = np.clip(ys + int(round(way[1] * step)), 0, SIDE - 1), np.clip(xs + int(round(way[0] * step)), 0, SIDE - 1)
            hit = good[v, u]
            color[ys[hit], xs[hit]] = src[v[hit], u[hit], :3]
            left[ys[hit], xs[hit]] = False
        if hidden:
            color[shape & ~mine] = np.array(hidden) / 255.0
        n = SIDE // DOT * DOT
        flat = color[:n, :n].reshape(n // DOT, DOT, n // DOT, DOT, 3).mean((1, 3))
        color[:n, :n] = np.repeat(np.repeat(flat, DOT, 0), DOT, 1)
        color[shape & near_to(~shape, 3.4)] = np.array(ink) / 255.0
        part.reach(keeps=True, grow=0.0, outlined=False)
        part.shade = 0.0        # dove il forno arrotonda gli angoli di suo, nero
        part.under = np.dstack([color, shape.astype(np.float32)])


def plug(src, parts, most=14):
    """I forellini: uno o pochi pixel vuoti, o di un altro pezzo, in mezzo a un pezzo. Si chiudono col colore accanto."""
    def pins(mask):
        out = np.zeros_like(mask)
        for spot in rig_dots.loose(~mask & near_to(mask, 2.0)):
            if len(spot) <= most:
                out[spot[:, 0], spot[:, 1]] = True
        return out

    def close(image, spots):
        dy, dx, _ = nearest((image[..., 3] > 0.5) & ~spots)
        ys, xs = np.nonzero(spots)
        image[ys, xs, :3], image[ys, xs, 3] = image[ys + dy[ys, xs], xs + dx[ys, xs], :3], 1.0

    spots = pins(src[..., 3] > 0.5)
    close(src, spots)
    for part in parts:
        if part.real is None:
            continue
        spots = pins(part.real[..., 3] > 0.5)
        close(part.real, spots)
        src[spots] = part.real[spots]
        for other in parts:
            if other is not part and other.real is not None:
                other.real[spots, 3] = 0.0
