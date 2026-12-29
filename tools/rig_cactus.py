"""Gli attrezzi della linea cactus. Le spine si trovano da sole, dal colore: ognuna e' un pezzo rigido col suo osso, attaccata al
segmento su cui cresce. In piu', come si spostano le cose che si staccano: i cactus perdono pezzi, e i pezzi hanno una testa loro."""

import numpy as np

import rig_cut
import rig_quills
from rig_core import RES, spread
from rig_devil import Thorn
from rig_dots import loose
from rig_four import curve
from rig_spines import spun, stood

_seen = {}


def cream(rgb):
    """I colori delle spine: crema e la loro ombra rosata; mai il verde."""
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    return (r > g * 1.0) & (r > 0.42) & (b > r * 0.38)


def spots(src, red=1.0, blue=0.45, light=0.6, least=30):
    """Le macchie crema del disegno: [(centro, maschera)]."""
    r, g, b = src[..., 0], src[..., 1], src[..., 2]
    found = []
    for s in loose((src[..., 3] > 0.5) & (r > g * red) & (b > blue * r) & (r > light)):
        if len(s) < least:
            break
        found.append(s)
    return found


def spikes(src, wanted, near=9.0, room=2.0):
    """Le spine della ricetta: wanted = {nome: (osso che la porta, (dove sta), punta o None)}. La punta, se non e' detta, e' il capo piu'
    sottile. Torna i Thorn, con per zona la loro macchia."""
    made, pool = [], spots(src)
    mids = np.array([[s[:, 1].mean(), s[:, 0].mean()] for s in pool]) / RES
    for name, (parent, at, tip) in wanted.items():
        far = np.hypot(*(mids - np.array(at, float)).T)
        k = int(far.argmin())
        assert far[k] < near, f"nessuna spina in {name} {at}: la piu' vicina e' a {far[k]:.0f}"
        s = pool[k]
        xy = s[:, ::-1] / RES + 0.17
        mid = xy.mean(0)
        way = np.linalg.svd(xy - mid, full_matrices=False)[2][0] if len(s) > 3 else np.array([0.0, 1.0])
        along, side = (xy - mid) @ way, (xy - mid) @ np.array([-way[1], way[0]])
        low, high = along.min(), along.max()
        if tip is not None:
            flip = (np.array(tip, float) - mid) @ way < 0
        else:
            wide = lambda sel: np.ptp(side[sel]) if sel.any() else 0.0
            flip = wide(along < low + 0.25 * (high - low)) < wide(along > high - 0.25 * (high - low))
        ends = [mid + way * low, mid + way * high]
        base, point = ends[::-1] if flip else ends
        mask = np.zeros(src.shape[:2], bool)
        mask[s[:, 0], s[:, 1]] = True
        made.append(Thorn(name, parent, tuple(np.round(base, 1)), tuple(np.round(point, 1)), spread(mask, room * RES)))
    return made


def frame(recipe, clip):
    """Le ossa in posa in un movimento: perni, posti, giri, misure."""
    return stood(recipe.BONES, clip["tracks"])


def add(clip, bone, dx, dy):
    """Sposta un osso di dx a destra e dy in su (pixel del disegno)."""
    t = clip["tracks"]
    t[f"{bone}.x"] = np.asarray(t.get(f"{bone}.x", 0.0), float) - dx
    t[f"{bone}.y"] = np.asarray(t.get(f"{bone}.y", 0.0), float) + dy


def inside(made, recipe, title, bone, how, center, parent="body"):
    """Un pezzo che rientra verso il centro del corpo (o ne esce: how negativo), comunque sia girato lui. how = pixel."""
    clip = made[title]
    much = curve(clip["seconds"], how, clip["loop"])
    pivot, at, turn, big = frame(recipe, clip)
    way = np.array([center[0], 256.0 - center[1]]) - pivot[bone if bone in pivot else bone + "3"]
    way = spun(way / np.hypot(*way), turn[parent])
    add(clip, bone, way[:, 0] * much, way[:, 1] * much)


def grounded(made, recipe, edges, floor, lies, rest):
    """Come rig_quills.grounded, ma conta anche i piedi: i loro passi si chiamano "fn", il loro osso "fn3"."""
    for clip in made.values():
        for key in [k for k in clip["tracks"] if k.split(".")[0] in ("fn", "ff", "hn", "hf")]:
            foot, what = key.split(".")
            clip["tracks"][f"{foot}3.{what}"] = clip["tracks"][key]
    rig_quills.grounded(made, recipe, edges, floor, lies, rest)
    for clip in made.values():
        for key in [k for k in clip["tracks"] if k.split(".")[0] in ("fn3", "ff3", "hn3", "hf3")]:
            del clip["tracks"][key]
    return made


def flown(made, recipe, title, bone, hold, x, y, giro=None):
    """Un pezzo che si stacca e va per conto suo. hold = quanto sta per conto suo (0 = attaccato, 1 = dove dicono x e y); x = quanto e'
    avanti al centro del disegno, y = quanto e' alto da terra il suo perno; giro = come e' girato nel mondo."""
    clip = made[title]
    s, t = clip["seconds"], clip["tracks"]
    much = np.clip(curve(s, hold, clip["loop"]), 0.0, 1.0)
    _, at, turn, _ = frame(recipe, clip)
    add(clip, bone, much * (128.0 - curve(s, x, clip["loop"]) - at[bone][:, 0]), much * (curve(s, y, clip["loop"]) - at[bone][:, 1]))
    if giro is not None:
        t[f"{bone}.giro"] = np.asarray(t.get(f"{bone}.giro", 0.0), float) + much * (curve(s, giro, clip["loop"]) - turn[bone])


def where(recipe, clip, bone, point=None):
    """Dove sta, a ogni fotogramma, un punto del disegno portato da un osso: (avanti al centro, alto da terra)."""
    pivot, at, turn, big = frame(recipe, clip)
    p = at[bone] if point is None else at[bone] + spun((np.array([point[0], 256.0 - point[1]]) - pivot[bone]) * big[bone], turn[bone])
    return 128.0 - p[:, 0], p[:, 1]


def taken(src, thorns, ink_max, wide, **how):
    """Le maschere delle spine e di tutte insieme."""
    import rig_devil
    masks = rig_devil.pull(src, thorns, ink_max, wide, tone=cream, **how)
    return masks, np.any(list(masks.values()), 0)


def ink_in(src, points, ink_max):
    """La riga scura dentro un poligono (una bocca disegnata con una linea sola)."""
    from rig_core import find_line
    whole = src[..., 3] > 0.5
    return rig_cut.area_of(points) & whole & find_line(src, whole, ink_max)


def strays(src, parts):
    """Le briciole: ogni pezzo e' uno solo, quello che gli resta staccato va a chi gli sta accanto."""
    from rig_core import hidden, settle
    whole = src[..., 3] > 0.5
    owner = np.full(whole.shape, -1)
    shown = [k for k, p in enumerate(parts) if not hidden(p.name) and p.real is not None]
    for k in shown:
        owner[parts[k].real[..., 3] > 0.5] = k
    lost = np.zeros_like(whole)
    for k in shown:
        for bit in loose(owner == k)[1:]:
            lost[bit[:, 0], bit[:, 1]] = True
    owner = settle(np.where(whole & ~lost, owner, -1), whole)
    for k in shown:
        parts[k].real = None
        parts[k].take_mask(src, owner == k)


def erode(mask, radius):
    return ~spread(~mask, radius)


def round_off(mask, radius):
    """Via le punte e i ganci piu' sottili di due raggi: resta la palla."""
    small = mask[1::3, 1::3]
    core = spread(erode(small, radius), radius)
    wide = np.repeat(np.repeat(core, 3, 0), 3, 1)[:mask.shape[0], :mask.shape[1]]
    return mask & spread(wide, 2.0)


def balls(src, parts, shapes, forms, ink_max, line=5.0, rounds=6.0, near=6.0, pure=0.72, ink=(66, 20, 0), ring_size=4.0, keep=None):
    """I segmenti sono palle lisce: dentro non hanno righe nere, e fuori dal loro profilo non hanno ganci. forms = {pezzo: fin dove
    continua sotto gli altri}. Le righe rimaste in mezzo vanno a chi gli sta davanti (o diventano pelle), i ganci a chi gli sta
    accanto; il profilo intero finisce in shapes. parts dal piu' lontano al piu' vicino. Una forma puo' essere (forma, raggio, corpo, zona, bordo): sono i
    piedi, prima degli altri: si tolgono i fili piu' sottili del raggio, quello che esce dalla zona torna al corpo. pure = quanto rosso c'e' al massimo nella pelle verde: oltre, e' l'impronta di una spina.
    keep = dove le righe restano (occhi e bocca disegnati sulla pelle)."""
    from rig_core import find_line, hidden, nearest, settle
    from rig_devil import loose
    whole = src[..., 3] > 0.5
    owner = np.full(whole.shape, -1)
    shown = [k for k, p in enumerate(parts) if not hidden(p.name) and p.real is not None]
    for k in shown:
        owner[parts[k].real[..., 3] > 0.5] = k
    owner = settle(np.where(whole, owner, -1), whole)
    dark = whole & find_line(src, whole, ink_max)
    if keep:
        dark &= ~rig_cut.area_of(keep)
    names = [p.name for p in parts]
    first = whole.copy()
    for name, form in forms.items():
        k = names.index(name)
        own, front = owner == k, whole & (owner > k)
        foot = isinstance(form, tuple)
        full = own | (front & rig_cut.area_of(form[0] if foot else form))
        if foot:
            body = names.index(form[2])
            owner[own & ~rig_cut.area_of(form[3])] = body
            own = owner == k
            hooks = own & ~spread(erode(full, form[1] * RES), form[1] * RES + 1.0)
            others = settle(np.where(own, -1, owner), whole)
            owner[hooks] = others[hooks]
            # Le righe lontane dal bordo della figura sono l'orlo di una spina: pelle.
            inner = (owner == k) & spread(dark, 1.0) & ~spread(~first, form[4] * RES) if form[4] else np.zeros_like(own)
            clean = (owner == k) & ~spread(dark, 1.5) & ~inner
            if inner.any():
                dy, dx, _ = nearest(clean)
                ys, xs = np.nonzero(inner)
                src[ys, xs, :3] = src[ys + dy[ys, xs], xs + dx[ys, xs], :3]
            shapes[name] = [form[0]]
            continue
        full = round_off(full, rounds)
        hooks = own & ~full
        deep = own & spread(dark, 1.0) & erode(full, (line + 1.0) * RES)
        others = settle(np.where(owner == k, -1, owner), whole)
        dy, dx, off = nearest(front)
        ys, xs = np.nonzero(deep)
        close = off[ys, xs] <= near * RES
        owner[ys[close], xs[close]] = owner[ys + dy[ys, xs], xs + dx[ys, xs]][close]
        # Un filo che sporge non e' di nessuno, se accanto non ha un altro pezzo.
        lone = hooks & ~spread((owner != k) & (owner >= 0), 2.0)
        owner[hooks] = others[hooks]
        owner[lone] = -1
        src[lone, 3] = 0.0
        whole = whole & ~lone
        rest = deep & (owner == k)
        if rest.any():
            dy, dx, _ = nearest((owner == k) & erode(own & ~deep, 2.0) & ~dark)
            ys, xs = np.nonzero(rest)
            src[ys, xs, :3] = src[ys + dy[ys, xs], xs + dx[ys, xs], :3]
        # Le impronte delle spine: pixel sfumati ne' verdi ne' neri.
        mine = (owner == k) & ~spread(dark, 1.0)
        stain = mine & (src[..., 0] > pure * src[..., 1])
        clean = mine & ~spread(stain, 1.5)
        if stain.any() and clean.any():
            dy, dx, _ = nearest(clean)
            ys, xs = np.nonzero(spread(stain, 1.5) & mine)
            src[ys, xs, :3] = src[ys + dy[ys, xs], xs + dx[ys, xs], :3]
        # Il contorno si ripassa: sempre grosso uguale.
        ring = (owner == k) & ~erode(full, ring_size * RES)
        blot = (owner == k) & ~ring & ~erode(full, (ring_size + 3.0) * RES) & spread(dark, 1.0)
        clean = (owner == k) & ~ring & ~spread(dark, 1.5)
        if blot.any() and clean.any():
            dy, dx, _ = nearest(clean)
            ys, xs = np.nonzero(blot)
            src[ys, xs, :3] = src[ys + dy[ys, xs], xs + dx[ys, xs], :3]
        src[ring, :3] = np.asarray(ink, float) / 255.0
        shapes[name] = [full]
    # Un filo tolto in mezzo alla figura lascerebbe un buco: torna a chi gli sta accanto.
    gap = np.zeros_like(whole)
    for dots in loose(~whole)[1:]:
        gap[dots[:, 0], dots[:, 1]] = True
    gap &= first
    if gap.any():
        dy, dx, _ = nearest((owner >= 0) & whole & ~spread(gap, 1.0))
        ys, xs = np.nonzero(gap)
        src[ys, xs] = src[ys + dy[ys, xs], xs + dx[ys, xs]]
        owner[ys, xs] = owner[ys + dy[ys, xs], xs + dx[ys, xs]]
    for k in shown:
        parts[k].real = None
        parts[k].take_mask(src, owner == k)
