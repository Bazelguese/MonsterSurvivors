"""Gli attrezzi della linea diavolo spinoso: le spine. Ogni spina e' un pezzo rigido col suo osso, che gira sulla radice e non si piega
mai: si riconosce dal colore (sabbia) e si porta via la riga nera che ha attorno. Sotto, la pelle continua."""

import numpy as np

import rig_core
import rig_cut
from rig_core import RES, SIDE, Part, find_line, hidden, nearest, patches, spread
from rig_dots import loose
from rig_four import later, layers, scaled

CRUMB = 160      # sotto questi pixel un pezzo di spina staccato e' una briciola


class Thorn:
    """Una spina: l'osso che la porta, dove nasce, la punta, e un poligono largo che contiene solo lei."""

    def __init__(self, name, parent, base, tip, area, own=True):
        self.name, self.parent, self.area, self.own = name, parent, area, own
        self.base, self.tip = np.array(base, float), np.array(tip, float)

    def bone(self):
        return self.name, self.parent, tuple(self.base), tuple(self.tip)


def sandy(rgb):
    """I colori delle spine: sabbia, bruno e le loro luci; non il verde e non la crema della pancia."""
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    return (r > g * 1.045) & (r > b * 1.12)


def pull(src, thorns, ink_max, wide, bias=3.2, tone=sandy, crumb=2.0, shadow=0.0, dim=0.36, alone=False):
    """Di chi e' ogni pixel delle spine: {nome: maschera}. wide = quanto e' grossa la riga attorno; bias = di quanto la riga fra una
    spina e la pelle va alla spina; shadow = quanto della pelle scura li' attorno (piu' scura di dim) e' la sua ombra, e va con lei."""
    whole = src[..., 3] > 0.5
    ink = whole & find_line(src, whole, ink_max)
    good = whole & ~ink & tone(src[..., :3])
    owner = np.full(whole.shape, -1)
    for k, t in enumerate(thorns):
        core = good & rig_cut.area_of(t.area) & (owner < 0)
        for patch in patches(core)[1:]:
            if patch.sum() < crumb * RES * RES:
                core &= ~patch
        owner[core] = k
    skin = skin_all = whole & ~ink & (owner < 0)
    skin = spread(~spread(~skin, 1.5), 1.9) & skin
    _, _, off = nearest(skin)
    dy, dx, best = nearest(owner >= 0)
    ys, xs = np.mgrid[0:whole.shape[0], 0:whole.shape[1]]
    known = best <= wide * RES + 2
    who = np.where(known, owner[np.where(known, ys + dy, 0), np.where(known, xs + dx, 0)], -1)
    line = whole & (owner < 0) & ~skin & (best <= wide * RES) & (best <= off + bias * RES)
    owner[line] = who[line]
    if shadow:
        near = skin_all & (src[..., :3].max(-1) < dim) & (owner < 0) & spread(owner >= 0, shadow * RES)
        owner[near] = who[near]
    # Il filo sfumato attorno va con la spina, se no sulla pelle ne resta l'impronta.
    dy, dx, off = nearest(owner >= 0)
    ring = whole & (owner < 0) & (off <= 2.0)
    by, bx = np.nonzero(ring)
    owner[by, bx] = owner[by + dy[by, bx], bx + dx[by, bx]]
    made = {t.name: owner == k for k, t in enumerate(thorns)}
    if alone:
        # Le briciole staccate dalla spina restano a chi sta sotto.
        for mask in made.values():
            spots = patches(mask)[1:]
            big = max((p.sum() for p in spots), default=0)
            for p in spots:
                if p.sum() < 0.3 * big:
                    mask &= ~p
    return made


def pieces(src, thorns, masks, block, ink):
    """Un pezzo per spina, che resta com'e' disegnato. Thorn.own = ha il suo osso (se no sta fermo su quello che lo porta)."""
    made = {}
    for t in thorns:
        part = Part(t.name, [t.name] if t.own else [t.parent], block, ink)
        part.keeps, part.grow, part.exact = True, 0.0, True
        part.take_mask(src, masks[t.name])
        made[t.name] = part
    return made


def closed(images, limit=40):
    """I forellini di pochi pixel dentro un pezzo (rig_core salta quelli di uno) prendono il colore di chi hanno accanto."""
    for image in images:
        gap = image[..., 3] < 0.5
        spots = [s for s in small_gaps(gap, limit)]
        if not spots:
            continue
        hole = np.zeros_like(gap)
        for s in spots:
            hole[s[:, 0], s[:, 1]] = True
        dy, dx, _ = nearest(image[..., 3] >= 0.5)
        ys, xs = np.nonzero(hole)
        image[ys, xs] = image[ys + dy[ys, xs], xs + dx[ys, xs]]
        image[ys, xs, 3] = 1.0


def small_gaps(gap, limit):
    """Le macchie vuote piu' piccole di limit pixel, a quattro vicini (chi tocca il vuoto grande non e' un forellino)."""
    state = np.where(gap, 0, 3)      # 0 = da guardare, 1 = di questo giro, 2 = vuoto grande, 3 = pieno
    high, wide = gap.shape
    for y, x in np.argwhere(gap & spread(~gap, 1.0)).tolist():
        if state[y, x]:
            continue
        spot, k, big = [(y, x)], 0, False
        state[y, x] = 1
        while k < len(spot) and not big:
            b, a = spot[k]
            k += 1
            for q, p in ((b - 1, a), (b + 1, a), (b, a - 1), (b, a + 1)):
                if not (0 <= q < high and 0 <= p < wide) or state[q, p] == 2:
                    big = True
                elif state[q, p] == 0:
                    state[q, p] = 1
                    spot.append((q, p))
            big |= len(spot) > limit
        for q, p in spot:
            state[q, p] = 2 if big else 3
        if not big:
            yield np.array(spot)


def heel(clip, foot, at, much, wide=0.09):
    """Nel passo, mentre spinge, il piede si alza un filo (much pixel) al momento at (0-1): la zampa piegata non finisce sotto terra."""
    y = clip["tracks"][f"{foot}.y"]
    p = np.arange(len(y)) / (len(y) - 1.0)
    off = np.abs((p - at + 0.5) % 1.0 - 0.5)
    clip["tracks"][f"{foot}.y"] = y + much * np.clip(1.0 - (off / wide) ** 2, 0.0, 1.0)


class Rows:
    """Le spine come le sente lui: ogni fila si drizza un attimo dopo quella davanti. center = il mezzo del corpo: dritta vuol dire che punta
    in fuori da li'; row = {spina: numero della fila}; keep = {spina: quanto segue le altre} (i corni quasi niente)."""

    def __init__(self, thorns, center, row, keep=None, most=60.0):
        self.row, self.up, self.flat = row, {}, {}
        for t in thorns:
            if t.name not in row:
                continue
            way, out = t.tip - t.base, t.base - np.array(center, float)
            at = lambda v: np.degrees(np.arctan2(-v[1], v[0]))
            turn = lambda a: (a - at(way) + 180.0) % 360.0 - 180.0
            much = (keep or {}).get(t.name, 1.0)
            self.up[t.name] = float(np.clip(turn(at(out)), -most, most)) * much
            # Appiattita: lungo la pelle, con la punta verso la coda.
            along = at(out) - 78.0 if np.cos(np.radians(at(out) - 78.0)) > np.cos(np.radians(at(out) + 78.0)) else at(out) + 78.0
            self.flat[t.name] = float(np.clip(turn(along), -most, most)) * much

    def spread(self, shares, how, lag):
        """how: righe di momenti, funzioni del giro o numeri; lag = secondi fra una fila e l'altra (per le funzioni: parte del giro)."""
        if isinstance(how, list):
            return layers(*(self.spread(shares, one, lag) for one in how))
        out = {}
        for name, share in shares.items():
            late = lag * self.row[name]
            if isinstance(how, str):
                out[name] = scaled(later(how, late), share)
            elif callable(how):
                out[name] = lambda p, s=share, d=late: s * how(p - d)
            else:
                out[name] = share * how
        return out

    def raised(self, how, lag=0.018):
        return self.spread(self.up, how, lag)

    def lowered(self, how, lag=0.012):
        return self.spread(self.flat, how, lag)

    def shaken(self, how, lag=0.01, much=1.0):
        """Tutte dalla stessa parte (+ = verso il muso)."""
        return self.spread({n: much for n in self.row}, how, lag)

    def longer(self, how, lag=0.018):
        """Escono dalla pelle: 0.3 = piu' lunghe di un terzo, restando delle stesse proporzioni."""
        tall = self.spread({n: 1.0 for n in self.row}, how, lag)
        more = lambda v: [more(k) for k in v] if isinstance(v, list) else scaled(v, 1.4) if isinstance(v, str) else (lambda p: 1.4 * v(p)) if callable(v) else 1.4 * v
        return {**{f"{n}_lungo": v for n, v in tall.items()}, **{f"{n}_largo": more(v) for n, v in tall.items()}}


class Bloom:
    """Un fiore: i petali girano sulla base, uno dopo l'altro, e non si schiacciano mai. tips = {petalo: punta}; way = da che parte guarda
    quando e' chiuso (gradi, 90 = in su, 180 = verso il muso)."""

    def __init__(self, tips, center, way, tight=0.86):
        self.turn, self.away = {}, {}
        for name, tip in tips.items():
            now = np.degrees(np.arctan2(center[1] - tip[1], tip[0] - center[0]))
            gap = (way - now + 180.0) % 360.0 - 180.0
            self.turn[name] = gap * tight
            self.away[name] = -np.sign(gap)
        self.order = {n: k for k, n in enumerate(sorted(self.turn, key=lambda n: -abs(self.turn[n])))}

    def _all(self, shares, how, lag):
        if isinstance(how, list):
            return layers(*(self._all(shares, one, lag) for one in how))
        if isinstance(how, str):
            return {n: scaled(later(how, lag * self.order[n]), v) for n, v in shares.items()}
        if callable(how):
            return {n: (lambda p, s=v, d=lag * self.order[n]: s * how(p - d)) for n, v in shares.items()}
        return {n: v * how for n, v in shares.items()}

    def closed(self, how, lag=0.006):
        """1 = un bocciolo, 0 = come nel disegno."""
        return self._all(self.turn, how, lag)

    def flutter(self, how, lag=0.012):
        """Tremolano: gradi, ognuno dalla sua parte."""
        return self._all(self.away, how, lag)

    def spun(self, how, lag=0.0):
        """Girano tutti insieme, come una girandola."""
        return self._all({n: 1.0 for n in self.turn}, how, lag)


def crumbs(src, giver, takers, ink_max, most=14.0, near=6.0):
    """I puntini neri rimasti sulla pelle vanno alla spina piu' vicina; most = quanto e' grande al massimo un puntino (pixel)."""
    own = giver.real[..., 3] > 0.5
    whole = src[..., 3] > 0.5
    dark = own & find_line(src, whole, ink_max)
    dark = own & spread(dark, 1.5) & (src[..., :3].max(-1) < 0.42)
    masks = {p.name: p.real[..., 3] > 0.5 for p in takers}
    moved = set()
    for patch in patches(dark)[1:]:
        if patch.sum() > most * RES * RES or (spread(patch, 2.0) & ~whole).any():
            continue
        close = [(np.hypot(*(np.argwhere(m)[:, None] - np.argwhere(patch)[None, ::9]).transpose(2, 0, 1)).min(), n) for n, m in masks.items() if (spread(patch, near * RES) & m).any()]
        if close:
            name = min(close)[1]
            masks[name] = masks[name] | patch
            own &= ~patch
            moved.add(name)
    for part in takers:
        if part.name in moved:
            part.real = None
            part.take_mask(src, masks[part.name])
    giver.real = None
    giver.take_mask(src, own)


def hand_over(src, giver, takers, ink_max, wide=3.6, inside=3.0):
    """La riga fra la pelle e una zampa e' della zampa: quando si muove deve andare con lei. inside = le righe piu' vicine di cosi' al vuoto
    restano dov'erano (e' il profilo)."""
    own = giver.real[..., 3] > 0.5
    whole = src[..., 3] > 0.5
    dark = own & find_line(src, whole, ink_max) & ~spread(~whole, inside * RES)
    for part in takers:
        mask = part.real[..., 3] > 0.5
        moved = dark & spread(mask, wide * RES)
        moved |= own & spread(moved, 2.0) & spread(mask, wide * RES)
        own &= ~moved
        dark &= ~moved
        part.real = None
        part.take_mask(src, mask | moved)
    giver.real = None
    giver.take_mask(src, own)


class Done(Part):
    """Un pezzo gia' finito, pixel per pixel: rig_core lo mette al suo posto senza rifarlo."""

    def __init__(self, part, real, image):
        super().__init__(part.name, part.bones, 0.34, part.ink)
        self.real, self.image = real, image
        self.keeps, self.exact, self.grow, self.outlined = True, True, 0.0, False

    def painted(self):
        return self.image.copy()


def base_under(own, src, room, dirty, shapes, block, ink, line=3.0, clean=3.4, lines=()):
    """Un pezzo intero: quello che si vede e, sotto chi gli sta davanti (room), la stessa pelle che continua fino alla forma data, col
    colore pulito piu' vicino e il suo contorno in fondo. dirty = le righe e le spine, da cui non si prende il colore."""
    image = src.copy()
    image[..., 3] = own
    want = np.zeros_like(own)
    for shape in shapes:
        want |= rig_cut.area_of(shape)
    if block > 1 and want.any():
        # Il bordo a quadretti, come il disegno.
        side = int(round(block * RES))
        n = SIDE // side
        few = want[:n * side, :n * side].reshape(n, side, n, side).mean((1, 3)) > 0.5
        want[:n * side, :n * side] = np.repeat(np.repeat(few, side, 0), side, 1)
    want &= room & ~own
    if not want.any():
        return image
    good = own & ~dirty
    for much in (clean, clean * 0.5, 0.0):
        tidy = good & ~spread(~good, much * RES) if much else good
        if tidy.sum() > 40 * RES * RES:
            break
    # Il colore si prende un quadretto per volta, come nel disegno.
    side = int(round(block * RES))
    ys, xs = np.nonzero(want)
    my, mx = (np.clip(v // side * side + side // 2, 0, SIDE - 1) for v in (ys, xs))
    dy, dx, off = nearest(tidy)
    py, px = np.nonzero(tidy)
    far = off[my, mx] > 1000
    fy, fx = my + np.where(far, 0, dy[my, mx]), mx + np.where(far, 0, dx[my, mx])
    if far.any():
        for i in np.nonzero(far)[0]:
            at = ((py[::7] - my[i]) ** 2 + (px[::7] - mx[i]) ** 2).argmin()
            fy[i], fx[i] = py[::7][at], px[::7][at]
    image[ys, xs, :3] = src[fy, fx, :3]
    image[ys, xs, 3] = 1.0
    full = own | want
    if line > 0:
        # Il contorno: dove il pezzo finisce davvero, a quadretti anche lui.
        edge = want & spread(~full, line * RES * 0.9) & spread(~(full | spread(own, 1.5)), line * RES)
        image[edge, :3] = np.array(ink) / 255.0
    for points, width, color in lines:
        d = Part("", [], block).stroke(points, width, color).painted()
        spot = want & (d[..., 3] > 0.5)
        image[spot, :3] = d[spot, :3]
    return image


def finish(src, parts, shapes, block, ink, ink_max, lines=None, line=3.0, mend=None, limit=30, clean=3.4, avoid=None):
    """Rende i pezzi gia' finiti: ognuno con quello che si vede di lui (part.real) e, sotto chi gli sta davanti, la forma che gli da' la
    ricetta (shapes = {pezzo: forme}). Chiude i forellini. lines = {pezzo: righe da disegnare nella parte nascosta}; line = quanto e'
    grosso il contorno nuovo; mend = {pezzo: funzione(immagine)}, gli ultimi ritocchi; avoid =
    zone da cui non si prende il colore (gli occhi)."""
    shown = [k for k, p in enumerate(parts) if not hidden(p.name)]
    whole = src[..., 3] > 0.5
    owner = np.full(whole.shape, -1)
    for k in shown:
        if parts[k].real is not None:
            owner[parts[k].real[..., 3] > 0.5] = k
    owner[~whole] = -1
    owner = rig_core.settle(owner, whole)
    # Una briciola staccata dalla sua spina va al pezzo che la circonda, se no gira da sola.
    for k in shown:
        if parts[k].name in shapes:
            continue
        for dots in loose(owner == k)[1:]:
            if len(dots) <= CRUMB:
                spot = np.zeros_like(whole)
                spot[dots[:, 0], dots[:, 1]] = True
                around = owner[spread(spot, 1.5) & ~spot]
                around = around[(around >= 0) & (around != k)]
                if len(around):
                    owner[spot] = np.bincount(around).argmax()
    dark = whole & find_line(src, whole, ink_max)
    if avoid:
        dark |= rig_cut.area_of(avoid)
    thorn = np.isin(owner, [k for k in shown if parts[k].name not in shapes])
    out, images = list(parts), {}
    for k in shown:
        room = whole & (owner > k)
        image = base_under(owner == k, src, room, dark | thorn, shapes.get(parts[k].name, ()), block, ink, 0.0 if parts[k].line == 0 else line, clean, (lines or {}).get(parts[k].name, ()))
        if parts[k].img is not None:      # quello che la ricetta ha dipinto a mano, sotto a tutto
            made = parts[k].painted()
            spot = room & (made[..., 3] > 0.5) & (image[..., 3] < 0.5)
            image[spot] = made[spot]
        if mend and parts[k].name in mend:
            mend[parts[k].name](image)
        before = image[..., 3] > 0.5
        closed([image], limit)
        new = (image[..., 3] > 0.5) & ~before & (owner < k)
        src[new] = image[new]
        owner[new] = k
        images[k] = image
    for k in shown:
        real = src.copy()
        real[..., 3] = owner == k
        out[k] = Done(parts[k], real, images[k])
    return out
