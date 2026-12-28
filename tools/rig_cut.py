"""Il taglio pulito, per chi ha lo stesso colore dappertutto e il contorno grosso (cervi e clamidosauri): la ricetta dice solo
a chi va la pelle, e il contorno si divide da se'. Ogni riga nera va a chi ce l'ha accanto, e chi sta davanti ne prende solo
quanto e' grossa una riga: cosi' nessuno si porta via il bordo di un altro."""

import numpy as np

from rig_core import RES, SIDE, creep, find_line, grid, near_to, nearest, patches, poly_mask, settle, spread


def share(src, cuts, ink_max=0.2, wide=3.9, crumb=12.0, lines=None, without=None, even=0.0):
    """cuts = [(pezzo, poligono)] da quello piu' davanti a quello piu' dietro; None = tutta la pelle che non e' di altri. wide = quanto e' grossa una riga (lines = {pezzo: la sua}). Ogni pezzo tiene quello che gli tocca (keeps); dove sparisce sotto un altro continua con la
    forma che gli da' la ricetta. without = i pixel gia' dati ad altri (i fulmini). even = quanto si lisciano i denti lungo i tagli nella riga. I puntini sfumati lungo una riga altrui prendono il colore della pelle."""
    lines = lines or {}
    whole = src[..., 3] > 0.5
    rgb = src[..., :3]
    ink = whole & find_line(src, whole, ink_max)
    pale = whole & (rgb.min(-1) > 0.3) & (rgb.max(-1) - rgb.min(-1) < 0.16) & near_to(~whole, 1.5)
    if without is not None:
        whole, ink = whole & ~without, ink & ~without
    loose = whole & ~ink & ~pale
    loose &= spread(~spread(~loose, 2.0), 2.4)      # la pelle vera: il filo sfumato sul bordo va con la riga
    skin = np.full(whole.shape, -1)
    for k in sorted(range(len(cuts)), key=lambda k: cuts[k][1] is None):
        area = np.ones_like(whole) if cuts[k][1] is None else area_of(cuts[k][1])
        skin[loose & (skin < 0) & area] = k
    skin = drop_crumbs(skin, loose, len(cuts), crumb)
    owner = skin.copy()
    ways = [nearest(skin == k) for k in range(len(cuts))]
    for k, (part, _) in enumerate(cuts):
        reach = lines.get(part.name, wide)
        dy, dx, far = ways[k]
        mine = ink & (owner < 0) & (far <= reach * RES)
        # L'inizio della riga di un altro, che arriva di fianco, resta all'altro.
        for j in range(k + 1, len(cuts)):
            ey, ex, off = ways[j]
            mine &= ~((off < far) & (dy * ey + dx * ex > -0.45 * far * off))
        owner[creep(skin == k, mine, int(reach * RES * 2)) & mine] = k
    owner = settle(owner, whole)
    if even:
        weight = np.stack([soften(whole & (owner == k), even * RES) for k in range(len(cuts))])
        line = whole & (skin < 0)
        owner[line] = weight.argmax(0)[line]
        # Spine e filetti: quello che e' piu' sottile di due pixel va a chi ce l'ha accanto.
        thin = np.zeros_like(whole)
        for k in range(len(cuts)):
            mine = (owner == k) | ~whole
            thin |= (owner == k) & ~spread(~spread(~mine, 1.1), 1.3)
        owner = settle(np.where(thin & (skin < 0), -1, owner), whole)
    for k, (part, points) in enumerate(cuts):
        for patch in patches(owner == k)[1:]:
            if patch.sum() < crumb * RES * RES:
                owner[patch] = settle(np.where(patch, -1, owner), whole)[patch]
    # Il filo sfumato fra la pelle di uno e la riga di chi gli sta davanti.
    clean_rgb = rgb.copy()
    for k in range(1, len(cuts)):
        front = ink & (owner >= 0) & (owner < k)
        mine = (owner == k) & ~ink
        edge, clean = mine & near_to(front, 1.7), mine & ~near_to(front, 1.7) & ~pale
        if even:
            edge |= mine & ~loose & near_to(front, 5.0)
            clean &= loose
        if edge.any() and clean.any():
            dy, dx, off = nearest(clean)
            ys, xs = np.nonzero(edge & (off < 5 * RES))
            clean_rgb[ys, xs] = rgb[ys + dy[ys, xs], xs + dx[ys, xs]]
        # Le scaglie di riga rimaste lungo il taglio: con la parte nascosta di fianco finirebbero in mezzo alla pelle.
        over_me = whole & (owner >= 0) & (owner < k)
        body = (owner == k) | (over_me & (cuts[k][0].painted()[..., 3] > 0.5))
        flakes = (owner == k) & ink & near_to(over_me, 2.4) & ~near_to(~body, lines.get(cuts[k][0].name, wide) + 0.6)
        if flakes.any() and clean.any():
            dy, dx, off = nearest(clean)
            ys, xs = np.nonzero(flakes & (off < 6 * RES))
            clean_rgb[ys, xs] = rgb[ys + dy[ys, xs], xs + dx[ys, xs]]
    src[..., :3] = clean_rgb
    for k, (part, points) in enumerate(cuts):
        part.keeps, part.grow, part.real = True, 0.0, None
        part.take_mask(src, owner == k)


def erase(src, *spots):
    """Toglie dal disegno i puntini che col movimento sembrerebbero staccati (una punta d'unghia, un gradino del bordo)."""
    for spot in spots:
        src[area_of(spot), 3] = 0.0


def soften(mask, size):
    """Una maschera sfumata a campana, larga size pixel."""
    far = int(size * 3)
    bell = np.exp(-0.5 * (np.arange(-far, far + 1) / size) ** 2)
    out = mask.astype(np.float64)
    for axis in (0, 1):
        out = np.apply_along_axis(lambda row: np.convolve(row, bell / bell.sum(), "same"), axis, out)
    return out


def repaint(src, points, color, which):
    """Pulisce il disegno: dentro il poligono, i colori scelti da which diventano color."""
    spot = area_of(points) & (src[..., 3] > 0.5) & which(src[..., :3])
    src[spot, :3] = np.array(color) / 255.0


def area_of(points):
    """Un poligono, piu' poligoni o una maschera gia' fatta."""
    if isinstance(points, np.ndarray):
        return points
    many = points if isinstance(points[0], list) else [points]
    return np.any([poly_mask(p) > 0.5 for p in many], 0)


def drop_crumbs(skin, loose, count, crumb):
    """Pezzetti di pelle rimasti al di la' di una riga: vanno a chi ce li ha attaccati."""
    skin = skin.copy()
    for k in range(count):
        for patch in patches(skin == k)[1:]:
            if patch.sum() < crumb * RES * RES:
                around = spread(patch, 2.0) & (skin >= 0) & (skin != k)
                if around.any():
                    skin[patch] = int(np.bincount(skin[around]).argmax())
    return skin


def touch_up(src, part, points, color, which):
    """Come repaint, ma dopo il taglio e su un pezzo solo: le briciole di riga altrui che gli sono rimaste."""
    spot = area_of(points) & (part.real[..., 3] > 0.5) & which(src[..., :3])
    src[spot, :3] = np.array(color) / 255.0


def spin(src, center, good, where, turns):
    """Una cosa tonda (un collare a ventaglio) intera anche dove non si vede: ogni punto di where prende il colore dello stesso raggio, girato, li' dove il disegno e' buono (good: una maschera, o piu' d'una dalla migliore alla meno buona)."""
    x, y = grid()
    out = np.zeros_like(src)
    left = where.copy()
    dx, dy = x - center[0], y - center[1]
    for mask in good if isinstance(good, list) else [good]:
        for turn in turns:
            a = np.deg2rad(turn)
            sx = np.clip(np.round((center[0] + dx * np.cos(a) - dy * np.sin(a)) * RES), 0, SIDE - 1).astype(int)
            sy = np.clip(np.round((center[1] + dx * np.sin(a) + dy * np.cos(a)) * RES), 0, SIDE - 1).astype(int)
            take = left & mask[sy, sx]
            out[take] = src[sy, sx][take]
            left &= ~take
    return out
