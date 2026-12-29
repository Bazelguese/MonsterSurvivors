"""I serpenti delle correnti, la parte comune ai tre stadi. Il corpo e' un tubo solo, dalla nuca alla coda: la ricetta ne da' le sezioni
(un punto per lato), e da li' vengono le ossa, quanto ogni punto le segue e la pelle nascosta dove una spira passa dietro a un'altra
(gli stessi colori, presi piu' avanti lungo il tubo: anche srotolato il corpo e' intero).
Le ossa del tubo stanno tutte sotto body e si mettono in posa insieme: una posa e' una linea (Pose), i movimenti passano da una linea
all'altra, e ogni osso ci arriva un attimo dopo quello prima. E' la corrente che va dalla testa alla coda.
I gesti stanno in un file per carattere: rig_serpent_spring, rig_serpent_cobra, rig_serpent_cyclone."""

import numpy as np

import rig_cut
from rig_core import ASIDE_BY, RES, SIDE, SIZE, near_to, poly_mask, spread
from rig_dots import loose
from rig_moves import RATE, keys

TAU = 2 * np.pi
EVEN = 1.4


def smooth_line(points, step=1.0, count=16):
    """Una linea morbida per i punti dati, coi punti a distanza uguale."""
    p = np.asarray(points, float)
    p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    t = np.linspace(0, 1, count, endpoint=False)[:, None]
    out = [0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3)
           for a, b, c, d in zip(p, p[1:], p[2:], p[3:])]
    out = np.vstack(out + [p[-2:-1]])
    if step is None:
        return out
    far = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(out, axis=0).T))])
    at = np.linspace(0, far[-1], max(int(round(far[-1] / step)), 2) + 1)
    return np.stack([np.interp(at, far, out[:, k]) for k in (0, 1)], 1)


class Tube:
    """sections = [(lato di sotto, lato di sopra)] dalla nuca alla punta: "di sotto" e' la pancia, quello che il corpo srotolato, con la
    testa a sinistra, ha verso terra. bones = quante ossa; prefix = come si chiamano."""

    def __init__(self, sections, bones=24, prefix="s"):
        low = smooth_line([a for a, _ in sections], None)
        top = smooth_line([b for _, b in sections], None)
        mid = (low + top) / 2
        far = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(mid, axis=0).T))])
        self.long = far[-1]
        at = np.arange(0, self.long, 0.5)
        pick = lambda line: np.stack([np.interp(at, far, line[:, k]) for k in (0, 1)], 1)
        self.s, self.low, self.top, self.mid = at, pick(low), pick(top), pick(mid)
        self.half = np.hypot(*(self.top - self.low).T) / 2
        self.marks = np.interp(np.linspace(0, len(sections) - 1, len(sections)) * 16, np.arange(len(far)), far)    # dove cade ogni sezione
        # Piu' ossa dove il tubo gira stretto: li' raddrizzandolo il bordo farebbe le onde.
        way = np.degrees(np.unwrap(np.arctan2(*np.diff(pick(mid)[::8], axis=0).T[::-1])))
        turn = np.interp(at, at[::8][:len(way) - 1] + 4, np.abs(np.diff(way)) / 4.0)
        need = np.concatenate([[0], np.cumsum((1 / 34 + np.convolve(np.pad(turn, 12, mode="edge"), np.ones(25) / 25, "valid") / 34) * 0.5)])[:-1]
        self.at = np.interp(np.linspace(0, need[-1], bones + 1)[:-1], need, at)
        self.names = [f"{prefix}{k}" for k in range(len(self.at))]
        ends = np.append(self.at[1:], self.long)
        self.pivots = self.on(self.mid, self.at)
        self.tips = self.on(self.mid, ends)
        self.gaps = np.hypot(*(self.tips - self.pivots).T)
        way = self.on(self.mid, self.at + 3) - self.on(self.mid, self.at - 3)
        self.rest = np.degrees(np.unwrap(np.arctan2(way[:, 1], way[:, 0])))      # come punta ogni osso da fermo (gradi, orari)
        self.thick = np.interp(self.at, self.s, self.half)

    def on(self, line, at):
        at = np.asarray(at, float)
        return np.stack([np.interp(at, self.s, line[:, k]) for k in (0, 1)], 1)

    def rows(self, parent="body", names=None):
        """Le righe delle ossa per la ricetta."""
        return [(n, parent, tuple(np.round(a, 2)), tuple(np.round(b, 2))) for n, a, b in zip(names or self.names, self.pivots, self.tips)]

    def _samples(self, start, end, wide=1.0, dense=0.24):
        s = np.arange(max(start, 0), min(end, self.long - 0.6), dense)
        low, top = self.on(self.low, s), self.on(self.top, s)
        many = int(np.hypot(*(top - low).T).max() * wide / dense)
        v = np.linspace(-wide, wide, many)
        p = low[:, None] * ((1 - v) / 2)[None, :, None] + top[:, None] * ((1 + v) / 2)[None, :, None]
        return s, v, p

    def where(self, start, end, wide=1.0):
        """Per ogni pixel dei pezzi: a che punto del tubo sta (s) e quanto di lato (v: -1 pancia, 1 dorso); nan = fuori."""
        s, v, p = self._samples(start, end, wide)
        out_s, out_v = np.full((SIDE, SIDE), np.nan), np.full((SIDE, SIDE), np.nan)
        x, y = np.floor(p[..., 0] * RES).astype(int), np.floor(p[..., 1] * RES).astype(int)
        good = (x >= 0) & (y >= 0) & (x < SIDE) & (y < SIDE)
        ss, vv = np.broadcast_to(s[:, None], x.shape), np.broadcast_to(v[None], x.shape)
        # Nelle curve strette vince chi sta piu' vicino al mezzo del tubo.
        order = np.argsort(-np.abs(vv[good]), kind="stable")
        out_s[y[good][order], x[good][order]] = ss[good][order]
        out_v[y[good][order], x[good][order]] = vv[good][order]
        # I pixel saltati, dove il tubo si allarga in curva, prendono dal vicino.
        for _ in range(3):
            for way in ((0, 1), (0, -1), (1, 0), (-1, 0)):
                near = np.roll(out_s, way, (0, 1))
                lone = np.isnan(out_s) & np.isfinite(near) & np.isfinite(np.roll(out_s, (-way[0], -way[1]), (0, 1)))
                out_s[lone], out_v[lone] = near[lone], np.roll(out_v, way, (0, 1))[lone]
        return out_s, out_v

    def paint(self, start, end, tones, spots=(), block=1.0, ink=(10, 10, 20), line=3.2, wide=1.0):
        """La pelle del tubo fra start ed end, per dove non si vede. tones = [(a che punto, [(da che altezza, colore)])], le altezze dalla
        pancia (-1) al dorso (1); fra un punto e l'altro i colori sfumano a gradini. spots = [(punto, altezza, lungo, alto, colore)]."""
        side = max(int(round(RES * block)), 1)
        s, v = self.where(start, end, wide)
        n, mid = SIDE // side, side // 2
        s, v = s[mid::side, mid::side][:n, :n], v[mid::side, mid::side][:n, :n]
        on = np.isfinite(s)
        s, v = s[on], v[on]
        half = np.interp(s, self.s, self.half)
        colors = []
        for _, bands in tones:
            tone = np.zeros((len(s), 3))
            for low, color in bands:
                tone[v >= low] = color
            colors.append(tone)
        at = np.array([t for t, _ in tones], float)
        rgb = np.empty((len(s), 3))
        for c in range(3):
            k = np.clip(np.searchsorted(at, s, side="right") - 1, 0, len(at) - 1)
            nxt = np.minimum(k + 1, len(at) - 1)
            u = np.clip((s - at[k]) / np.maximum(at[nxt] - at[k], 1e-6), 0, 1)
            u = np.round(u * 4) / 4
            table = np.stack([tone[:, c] for tone in colors], 1)
            rows = np.arange(len(s))
            rgb[:, c] = table[rows, k] * (1 - u) + table[rows, nxt] * u
        for where, up, long, tall, color in spots:
            rgb[((s - where) / long) ** 2 + ((v - up) * half / tall) ** 2 <= 1] = color
        rgb[(1 - np.abs(v)) * half < line] = ink
        small = np.zeros((n, n, 4), np.float32)
        small[on, :3], small[on, 3] = rgb / 255.0, 1.0
        out = np.zeros((SIDE, SIDE, 4), np.float32)
        out[:n * side, :n * side] = np.repeat(np.repeat(small, side, 0), side, 1)
        return out

    def hull(self, start, end, wide=1.08):
        return np.isfinite(self.where(start, end, wide)[0])

    def follow(self, x, y, start, end, names=None, soft=5.0, wide=1.25):
        """Quanto ogni punto segue ogni osso: secondo dove sta lungo il tubo, sfumando fra un osso e l'altro."""
        s, v, p = self._samples(start, end, wide, 2.0)
        q = p.reshape(-1, 2)
        ss = np.broadcast_to(s[:, None], p.shape[:2]).ravel()
        lean = np.abs(np.broadcast_to(v[None], p.shape[:2]).ravel())
        out = np.zeros(len(x))
        for k, (a, b) in enumerate(zip(x, y)):
            d = np.hypot(q[:, 0] - a, q[:, 1] - b)
            # Fra due punti ugualmente vicini conta di piu' quello in mezzo al tubo.
            cost = d + 3.0 * np.maximum(lean - 1.0, 0)
            w = np.exp(-((cost - cost.min()) / soft) ** 2)
            out[k] = (w * ss).sum() / w.sum()
        return self.share(out)

    def across(self, x, y, start, end):
        """Per ogni punto: a che punto del tubo sta, e quanto e' di lato (-1 = il bordo della pancia, 1 = quello del dorso, anche oltre)."""
        k = np.nonzero((self.s >= start) & (self.s <= end))[0][::4]
        mid, side = self.mid[k], (self.top[k] - self.mid[k]) / np.maximum(self.half[k], 1e-6)[:, None]
        d = np.stack([np.asarray(x)[:, None] - mid[None, :, 0], np.asarray(y)[:, None] - mid[None, :, 1]], -1)
        near = (np.hypot(d[..., 0], d[..., 1]) / self.half[k][None]).argmin(1)
        rows = np.arange(len(x))
        return self.s[k][near], (d[rows, near] * side[near]).sum(1) / self.half[k][near]

    def share(self, s):
        """Da un punto lungo il tubo a quanto pesano le ossa."""
        centers = self.at
        k = np.clip(np.searchsorted(centers, s, side="right") - 1, 0, len(centers) - 1)
        nxt = np.minimum(k + 1, len(centers) - 1)
        gap = np.maximum(centers[nxt] - centers[k], 1e-6)
        u = np.where(nxt > k, np.clip((s - centers[k]) / gap, 0, 1), 0.0)
        w = np.zeros((len(s), len(centers)))
        rows = np.arange(len(s))
        w[rows, k] += 1 - u
        w[rows, nxt] += u
        return w


class Rope:
    """Il corpo srotolato, dipinto intero e dritto in un pezzo suo, da un punto del tubo a un altro: arrotolato, meta' del corpo sta dietro
    all'altra meta' e i pezzi del disegno si fermano li'; quando si srotola la fune copre quelle giunte. half = [(punto, mezza larghezza)] come
    si vede srotolato; y0 = a che altezza sta nel foglio (la luce della scena scurisce in basso: dev'essere quella del corpo li'); squeeze = [(da, a, quanto)] i tratti dipinti piu' corti; tuck = {bordo: quanto rientra ogni
    suo osso} quello che allora non deve sporgere (il mantello)."""

    def __init__(self, tube, start, end, half, slim, squeeze=(), tuck={}, x0=12.0, y0=226.0, prefix="r"):
        self.tube, self.start, self.end, self.tuck, self.y0 = tube, start, end, dict(tuck), y0
        at = np.arange(-40, tube.long + 40, 0.5)
        pace = np.ones(len(at))
        for a, b, much in squeeze:
            pace[(at >= a) & (at < b)] = much
        go = np.concatenate([[0], np.cumsum(pace[:-1] * 0.5)])
        self.at, self.go = at, go - np.interp(start, at, go) + x0
        first = max(int(np.searchsorted(tube.at, start, side="right")) - 1, 0)
        last = min(int(np.searchsorted(tube.at, end)), len(tube.at) - 1)
        self.used = list(range(first, last + 1))
        self.names = [f"{prefix}{j}" for j in self.used]
        self.pivots = np.stack([self.x_of(tube.at[self.used]), np.full(len(self.used), y0)], 1) + ASIDE_BY
        fat = np.clip(np.interp(tube.at / tube.long, *zip(*slim)) / tube.thick, 0.6, 1.5)
        self.half = lambda s: np.interp(s, *zip(*half)) / np.interp(s, tube.at, fat)

    def x_of(self, s):
        return np.interp(s, self.at, self.go)

    def rows(self):
        return [(n, "body", (round(x, 2), round(y, 2)), (round(x + 10, 2), round(y, 2))) for n, (x, y) in zip(self.names, self.pivots)]

    def weigh(self, w):
        share = self.tube.share(np.clip(np.interp(w.x, self.go, self.at), self.tube.at[self.used[0]], self.tube.at[self.used[-1]]))
        for n, j in zip(self.names, self.used):
            w.put(n, share[:, j])

    def paint(self, part, tones, marks=(), block=1.34, ink=(4, 3, 4), line=2.8, ends=(0.0, 0.0), belly=None):
        """tones = come Tube.paint; marks = [([(punto, altezza)], [larghezze], colore)] i riccioli e le squame, a pennellate;
        belly = ([(punto, fin dove arriva)], colore, ombra, riga) la pancia, che va a morire; ends = di quanto i due capi finiscono a punta (dal mezzo verso i bordi)."""
        side = int(round(RES * block))
        n = SIDE // side
        gy, gx = np.mgrid[0:n, 0:n]
        x, y = (gx + 0.5) * side / RES, (gy + 0.5) * side / RES
        s = np.interp(x, self.go, self.at)
        half = self.half(s)
        up = self.y0 - y
        v = up / half
        on = (np.abs(v) <= 1) & (s >= self.start + ends[0] * np.abs(v) ** 1.5) & (s <= self.end - ends[1] * np.abs(v) ** 1.5)
        at = np.array([t for t, _ in tones], float)
        k = np.clip(np.searchsorted(at, s, side="right") - 1, 0, len(at) - 1)
        nxt = np.minimum(k + 1, len(at) - 1)
        u = np.clip((s - at[k]) / np.maximum(at[nxt] - at[k], 1e-6), 0, 1)
        u = np.round((u + 0.05 * np.sin(up * 0.9)) * 6) / 6
        colors = []
        for _, bands in tones:
            tone = np.zeros((n, n, 3))
            for low, color in bands:
                tone[v >= low] = color
            colors.append(tone)
        table = np.stack(colors)
        rgb = table[k, gy, gx] * (1 - u[..., None]) + table[nxt, gy, gx] * u[..., None]
        for road, widths, color in marks:
            path = smooth_line([(float(self.x_of(a)), self.y0 - b * float(self.half(a))) for a, b in road], 0.6)
            wide = np.interp(np.linspace(0, 1, len(path)), np.linspace(0, 1, len(widths)), widths) / 2
            for (px, py), r in zip(path, wide):
                rgb[np.hypot(x - px, y - py) <= max(r, 0.5 * block)] = color
        if belly is not None:
            road, skin, shade, seam = belly
            top = np.interp(s, *zip(*road))
            rgb[v < top + 1.7 / half] = seam
            rgb[v < top] = shade
            rgb[v < top - np.clip(0.26 * (top + 1), 0.02, 0.2)] = skin
            rgb[v < -1 + 0.22 * np.clip(top + 1, 0, 1)] = shade
        rgb[(1 - np.abs(v)) * half < line] = ink
        small = np.concatenate([np.clip(rgb, 0, 255) / 255.0, on[..., None]], -1).astype(np.float32)
        out = np.zeros((SIDE, SIDE, 4), np.float32)
        out[:n * side, :n * side] = np.repeat(np.repeat(small, side, 0), side, 1)
        part.under, part.img = out, None
        return part


class Mantle(Rope):
    """Il mantello in corsa: un pezzo suo, steso lungo la schiena, che si vede insieme alla fune al posto di quello del disegno, che cosi'
    stirato avrebbe il bordo a macchie. crest = [(punto, quanto sporge dalla schiena)]; hide = {bordo: quanto rientra intanto quello vero}."""

    def __init__(self, tube, start, end, crest, hide, x0=6.0, y0=150.0):
        super().__init__(tube, start, end, [(0, 1.0)], [(0, 1.0), (1, 1.0)], x0=x0, y0=y0, prefix="m")
        self.half = lambda s: np.interp(s, tube.s, tube.half)
        self.crest, self.hide = crest, dict(hide)

    def paint(self, part, tones, ribs, block=1.34, ink=(4, 3, 4), line=2.0):
        """tones = i colori dalla schiena al bordo [(da che parte dell'altezza, colore)]; ribs = (ogni quanto, colore) le pieghe chiare."""
        side = int(round(RES * block))
        n = SIDE // side
        gy, gx = np.mgrid[0:n, 0:n]
        x, y = (gx + 0.5) * side / RES, (gy + 0.5) * side / RES
        s, up = np.interp(x, self.go, self.at), self.y0 - y
        half, high = self.half(s), np.interp(s, *zip(*self.crest))
        over_back = up - half
        inside = (s >= self.start) & (s <= self.end)
        on = inside & (over_back > -0.8) & (over_back <= high)
        u = np.clip(over_back / np.maximum(high, 1.0), 0, 1)
        rgb = np.zeros((n, n, 3))
        for low, color in tones:
            rgb[u >= low] = color
        every, light = ribs
        fold = (s + 26 * u * u) % every
        rgb[(fold < 1.0 + 3.4 * u) & (u > 0.12)] = light
        rgb[(over_back > high - line) | (s < self.start + line) | (over_back < 0.9)] = ink
        small = np.concatenate([np.clip(rgb, 0, 255) / 255.0, on[..., None]], -1).astype(np.float32)
        out = np.zeros((SIDE, SIDE, 4), np.float32)
        out[:n * side, :n * side] = np.repeat(np.repeat(small, side, 0), side, 1)
        part.under, part.img = out, None
        return part

    def throat(self, part, start, end, inner, color, block=1.34, ink=(4, 3, 4), line=2.0):
        """La gola senza la falda: un tratto pieno che sta dietro al collo e ne ripassa la riga, senza fessure in mezzo; inner = [(punto,
        quanto in dentro)]."""
        side = int(round(RES * block))
        n = SIDE // side
        gy, gx = np.mgrid[0:n, 0:n]
        s, up = np.interp((gx + 0.5) * side / RES, self.go, self.at), self.y0 - (gy + 0.5) * side / RES
        low = np.interp(s, *zip(*inner)) - self.half(s) - line
        on = (s >= start) & (s <= end) & (up >= low) & (up <= 0)
        rgb = np.where((up < low + line)[..., None], ink, color)
        small = np.concatenate([np.clip(rgb, 0, 255) / 255.0, on[..., None]], -1).astype(np.float32)
        out = np.zeros((SIDE, SIDE, 4), np.float32)
        out[:n * side, :n * side] = np.repeat(np.repeat(small, side, 0), side, 1)
        part.under, part.img = out, None
        return part


def swirl(at, up, size, color, side=1, wide=2.8):
    """Un ricciolo della corrente sulla fune, coi due capi che scorrono lungo il corpo; side = da che parte si arrotola."""
    a = np.linspace(0, 1, 14)
    turn, r = np.radians(200 - 430 * a), size * (1 - 0.72 * a)
    road = [(at - 1.9 * size, up - 0.34 * side), (at - 1.3 * size, up - 0.1 * side)] + [(at + x, up + side * y / 18.0) for x, y in zip(r * np.cos(turn), r * np.sin(turn))]
    return road, [1.2, wide, wide, wide, wide * 0.9, wide * 0.8, 1.2], color


def dark_lines(src, light=0.545, wide=6.5, zones=()):
    """Il contorno di chi le righe interne le ha blu scuro e non nere: tutto cio' che e' scuro e sottile. zones = dove non cercarlo."""
    whole = src[..., 3] > 0.5
    top = src[..., :3].max(-1)
    dark = whole & (top < light)
    thick = spread(~spread(~dark, wide * RES / 2), wide * RES / 2 + 1.5) & (top > 0.2)
    lines = dark & ~thick
    for zone in zones:
        lines &= (poly_mask(zone) <= 0.5) | (top < 0.2)
    return lines


def heal(part, others, reach=3.4, light=0.66, zone=None, src=None):
    """Le righe di chi sta davanti (others), rimaste sulla pelle di chi sta dietro, prendono il colore della pelle accanto.
    Con src cambia anche il disegno da fermo: solo dove serve davvero, e il forno da se' non lo conta."""
    mine = part.real[..., 3] > 0.5
    front = np.zeros_like(mine)
    for other in others:
        front |= other.real[..., 3] > 0.5
    dirt = mine & near_to(front, reach) & (part.real[..., :3].max(-1) < light)
    if zone is not None:
        dirt &= poly_mask(zone) > 0.5
    clean = mine & ~near_to(front, reach + 0.6) & (part.real[..., :3].max(-1) > light)
    dy, dx, _ = rig_cut.nearest(clean)
    y, x = np.nonzero(dirt)
    part.real[y, x, :3] = part.real[y + dy[y, x], x + dx[y, x], :3]
    if src is not None:
        src[y, x, :3] = part.real[y, x, :3]


def crumbs(part, light=0.45, small=8.0, src=None):
    """Le briciole di riga rimaste sul bordo di un pezzo, dove sotto continua: prendono il colore di sotto (small = quanto sono grandi, in pixel quadri)."""
    under = part.painted()
    for spot in loose((part.real[..., 3] > 0.5) & (part.real[..., :3].max(-1) < light)):
        y, x = spot.T
        if len(spot) < small * RES * RES and (under[y, x, 3] > 0.5).mean() > 0.8:
            good = under[y, x, 3] > 0.5
            y, x = y[good], x[good]
            part.real[y, x, :3] = under[y, x, :3]
            if src is not None:
                src[y, x, :3] = under[y, x, :3]


def share(src, cuts, lines, **how):
    """rig_cut.share con le righe trovate qui."""
    usual, rig_cut.find_line = rig_cut.find_line, lambda *_: lines
    try:
        rig_cut.share(src, cuts, **how)
    finally:
        rig_cut.find_line = usual


# --- Le pose ---

class Pose:
    """Una linea per il corpo: way = come punta ogni osso (gradi, orari: 0 = verso destra, 90 = in giu'), gap = quanto e' lontano il
    prossimo, spot = dove sta l'osso pin (gli altri si contano da lui)."""

    def __init__(self, way, gap, pin, spot, fat=None):
        self.way, self.gap, self.pin, self.spot = np.array(way, float), np.array(gap, float), pin, np.array(spot, float)
        self.fat = np.ones(len(self.way)) if fat is None else np.array(fat, float)

    def places(self):
        r = np.radians(self.way)
        p = np.vstack([[0, 0], np.cumsum(np.stack([np.cos(r), np.sin(r)], 1) * self.gap[:, None], 0)[:-1]])
        return p - p[self.pin] + self.spot

    def pinned(self, pin):
        return Pose(self.way, self.gap, pin, self.places()[pin], self.fat)

    def moved(self, x=0.0, y=0.0):
        """Tutta avanti (x) e in su (y)."""
        return Pose(self.way, self.gap, self.pin, self.spot + (-x, -y), self.fat)

    def bent(self, *bends):
        """bends = (da che osso, a che osso, gradi): fra i due la linea si piega di tanto; + = la testa scende in avanti. Il perno sta fermo."""
        way = self.way.copy()
        k = np.arange(len(way))
        for first, last, degrees in bends:
            u = np.clip((k - first + 0.5) / max(last - first, 1), 0, 1)
            way -= degrees * (1 - u) if self.pin >= last else -degrees * u
        return Pose(way, self.gap, self.pin, self.spot, self.fat)

    def longer(self, first, last, much):
        """Piu' lungo (o piu' corto) di tanto, dal primo all'ultimo osso."""
        gap = self.gap.copy()
        gap[first:last + 1] *= 1 + much
        return Pose(self.way, gap, self.pin, self.spot, self.fat)

    def aimed(self, first, last, degrees, soft=2.0):
        """Le ossa da first a last puntano tutte da quella parte (sfumando in soft ossa)."""
        k = np.arange(len(self.way))
        u = np.clip((k - first) / soft + 1, 0, 1) * np.clip((last - k) / soft + 1, 0, 1)
        u = u * u * (3 - 2 * u)
        return Pose(self.way + u * (degrees - self.way), self.gap, self.pin, self.spot, self.fat)

    def slimmer(self, first, last, much):
        fat = self.fat.copy()
        fat[first:last + 1] *= much
        return Pose(self.way, self.gap, self.pin, self.spot, fat)

    def waved(self, degrees, times, shift=0.0):
        k = np.linspace(0, 1, len(self.way))
        return Pose(self.way + degrees * np.sin(TAU * (times * k - shift)), self.gap, self.pin, self.spot, self.fat)


class Snake:
    """Chi scrive i movimenti: neck = l'osso del tubo a cui sta attaccata la testa, floor = dov'e' la terra."""

    def __init__(self, tube, bones, neck=1, pin=10, floor=254.0, slim=(), hidden=(), curl=None, blob=(), blob_at=-1, belly=(5, 15), rims=None, riders=None, rope=None, mantle=None):
        self.rope, self.mantle = rope, mantle
        self.tube, self.bones, self.neck, self.floor, self.hidden, self.curl, self.belly = tube, bones, neck, floor, hidden, curl, belly
        self.rims = {}
        for prefix, at in (rims or {}).items():
            share = tube.share(np.asarray(at, float))
            place = np.array([b[2] for b in bones if b[0].startswith(prefix)], float)
            self.rims[prefix] = (share, place, tube.on(tube.mid, at))
        # Chi viaggia sul corpo (le nuvole): a che punto del tubo sta, e dove.
        self.riders = {}
        for name, place in (riders or {}).items():
            at, _ = tube.across([place[0]], [place[1]], 0, tube.marks[30])
            self.riders[name] = (tube.share(at)[0], np.array(place, float))
        self.blob_at = blob_at
        self.blob = np.array(blob, float)       # il ricciolo in punta, visto dal suo osso: quanto scende dipende da come e' girato
        step = tube.tips - tube.pivots
        self.way0 = np.degrees(np.unwrap(np.arctan2(step[:, 1], step[:, 0])))
        self.count = len(self.way0)
        self.rest = Pose(self.way0, np.hypot(*step.T), pin, tube.pivots[pin])
        self.names = {b[0] for b in bones}
        self.head = np.array(next(b[2] for b in bones if b[0] == "head"), float)
        self.made = {}
        # Srotolato il corpo ha un'altra misura: slim = [(a che punto da 0 a 1, mezza larghezza)].
        self.slim = np.interp(tube.at / tube.long, *zip(*slim)) / tube.thick if slim else np.ones(self.count)
        self.slim = np.clip(self.slim, 0.6, 1.5)
        self.over = np.maximum(self.rest.places()[:, 1] - self._limit(self.way0), 0.0)

    def _limit(self, way, size=None):
        """Fin dove puo' scendere il mezzo del tubo: conta quanto e' grosso li' dopo che l'osso l'ha gonfiato e girato."""
        a, turn = np.radians(self.way0), np.radians(way - self.way0)
        x, y = (1.0, 1.0) if size is None else size.T
        low = self.floor - self.tube.thick * np.abs(-np.sin(a) * x * np.sin(turn) + np.cos(a) * y * np.cos(turn))
        if len(self.blob):
            j = self.blob_at
            t = turn[j]
            low[j] = min(low[j], self.floor - (self.blob[:, 0] * np.sin(t) + self.blob[:, 1] * np.cos(t)).max())
        return low

    def line(self, points, pin=None, pack=None, turns=0, near=None):
        """Una posa da una linea disegnata, dalla nuca alla punta della coda. pack = {(da, a): quanto si accorcia quel pezzo}: le spire che
        restano nascoste stanno in meno posto. turns = giri interi in piu'; near = l'osso su cui contare i giri."""
        gap = self.rest.gap.copy()
        for (first, last), much in (pack or {}).items():
            gap[first:last + 1] *= much
        far = np.concatenate([[0], np.cumsum(gap)])
        path = smooth_line(points, 0.5)
        at = np.linspace(0, 1, len(path))
        p = np.stack([np.interp(far / far[-1], at, path[:, k]) for k in (0, 1)], 1)
        step = np.diff(p, axis=0)
        way = np.degrees(np.unwrap(np.arctan2(step[:, 1], step[:, 0])))
        k = self.neck if near is None else near
        way += 360 * (np.round((self.way0[k] - way[k]) / 360) + turns)
        pin = self.rest.pin if pin is None else pin
        gap = np.hypot(*step.T)
        if self.curl is not None:       # il ricciolo in fondo alla coda resta un ricciolo
            c = self.curl
            way[c:] = way[c] + self.way0[c:] - self.way0[c]
            gap[c:] = self.rest.gap[c:]
        return Pose(way, gap, pin, p[pin], self.slim)

    def clip(self, title, s, poses, beats=None, loop=False, lag=0.05, first=0, squash=None, squash_at=None, fat=None, waves=(), follow=0.35, head=0.0, reach=0.0, nod=0.0,
             head_at=None, lean=1.0, sail=None, carry=None, puff=1.0, trail=0.03, ground=True, settle=1.0, stride=0.0, slant=None, lift=None, shift=None, spin=None, spin_at=(128.0, 135.0), rope=(), **how):
        """poses = [(secondi, posa)]: ogni osso va da una all'altra un attimo dopo quello prima (lag = quanto dopo arriva l'ultimo; first =
        l'osso da cui parte). squash = [(secondi, quanto si schiaccia)] il mucchio intero; fat = funzione(secondi, osso) quanto e' gonfio
        li'; waves = [(gradi, onde nel corpo, giri, sfasatura, (da osso, a osso))]; follow = quanto la testa segue il collo; head, reach,
        nod = i gradi della testa, avanti, in giu'; slant = quanto pende tutto in avanti (gradi, il piede sta fermo); lift, shift = in su e in
        avanti; spin = gira tutto attorno a spin_at; head_at = (x, y) dove
        sta la testa, se non segue il collo; lean = quanto il busto gira con la pancia (0 se poi resta girato); sail = {bordo: quanto
        si gonfia (pixel), o (quanto, ogni quanti battiti sventola di quanto)}: il bordo libero del mantello; carry = {osso:
        (osso del tubo, da quando, a quando, quanto grande, spostato di (x, y))}: una cosa che sta sul corpo solo per un po'; puff = quanto
        sono grandi le nuvole; rope = [(da, a)]: quando si vede la fune, il corpo srotolato (una riga, o {nuvola: riga}), trail = quanto arrivano dopo il corpo (secondi). Ogni altro nome e' un osso, come in rig_four.act."""
        n = int(round(s * RATE)) + 1
        t = np.linspace(0, s, n)
        pin = poses[0][1].pin
        poses = [(at, p.pinned(pin)) for at, p in poses]
        times = [at for at, _ in poses]
        k = np.arange(self.count)
        late = lag * np.abs(k - first) / max(self.count - 1, 1)

        def line_of(values):
            if len(times) == 1:
                return np.full(n, float(values[0]))
            return keys(s, list(zip(times, values))) if times[0] <= 0 else keys(s, [(0, values[0])] + list(zip(times, values)))

        def delayed(values, wait):
            if wait <= 0:
                return values
            if loop:
                return np.interp((t - wait) % s, t, values)
            out = np.interp(np.maximum(t - wait, 0), t, values)
            ends = np.clip((t - (s - 0.12)) / 0.12, 0, 1)
            return out + (values[-1] - out[-1]) * ends * ends * (3 - 2 * ends)
        way = np.stack([delayed(line_of([p.way[i] for _, p in poses]), late[i]) for i in k], 1)
        gap = np.stack([delayed(line_of([p.gap[i] for _, p in poses]), late[i]) for i in k], 1)
        spot = np.stack([line_of([p.spot[c] for _, p in poses]) for c in (0, 1)], 1)
        for degrees, along, turns, shift, (a, b) in waves:
            u = k / max(self.count - 1, 1)
            edge = np.clip((k - a) / 2 + 0.5, 0, 1) * np.clip((b - k) / 2 + 0.5, 0, 1)
            much = line_wave(degrees, s, n, loop)
            way += much[:, None] * edge * np.sin(TAU * (along * u[None] - turns * (t / s)[:, None] + shift))
        r = np.radians(way)
        step = np.stack([np.cos(r), np.sin(r)], -1) * gap[..., None]
        p = np.concatenate([np.zeros((n, 1, 2)), np.cumsum(step, 1)[:, :-1]], 1)
        p = p - p[:, pin:pin + 1] + spot[:, None]
        size = np.repeat(np.stack([delayed(line_of([p.fat[i] for _, p in poses]), late[i]) for i in k], 1)[..., None], 2, 2)
        if fat is not None:
            size *= (1 + np.array([[fat(a, i) for i in k] for a in t]))[..., None]
        down = np.zeros(n)
        if squash is not None:
            down = np.asarray(_curve(s, squash, loop), float)
            mid = 135.0 if squash_at is None else squash_at
            wide = 1 + 0.55 * down
            tall = 1 - down
            p[..., 0] = mid + (p[..., 0] - mid) * wide[:, None]
            p[..., 1] = self.floor + (p[..., 1] - self.floor) * tall[:, None]
            size[..., 0] *= wide[:, None]
            size[..., 1] *= tall[:, None]
        if ground:
            limit = np.stack([self._limit(way[f], size[f]) for f in range(n)]) + self.over * np.exp(-np.abs(way - self.way0).mean(1) / 5)[:, None]
            # Il mucchio resta appoggiato: se la posa lo solleva, scende finche' tocca.
            p[..., 1] += np.maximum((limit - p[..., 1]).min(1), 0.0)[:, None] * settle
            p[..., 1] = np.minimum(p[..., 1], limit)
        tip = np.zeros(n)
        if slant is not None:
            tip = _curve(s, slant, loop)
            p[..., 0] -= np.tan(np.radians(tip))[:, None] * (self.floor - p[..., 1])
        p[..., 0] -= _curve(s, shift, loop)[:, None] if shift is not None else 0.0
        p[..., 1] -= _curve(s, lift, loop)[:, None] if lift is not None else 0.0
        whole = np.zeros(n) if spin is None else _curve(s, spin, loop)
        spin_at = (spin_at[0] - (_curve(s, shift, loop) if shift is not None else 0.0), spin_at[1] - (_curve(s, lift, loop) if lift is not None else 0.0))
        tracks = {"body.y": np.zeros(n), "body.x": np.zeros(n), "body.giro": np.zeros(n)}
        for i, name in enumerate(self.tube.names):
            self._set(tracks, name, self.tube.pivots[i], _spun(p[:, i], spin_at, whole), self.way0[i] - way[:, i] + 0.5 * tip + whole, size[:, i])
        tuck, seen = np.zeros(n), np.zeros(n, bool)
        if self.rope is not None:
            clock = np.linspace(0, s, n)
            near = np.zeros(n, bool)
            for start, end in rope:
                seen |= (clock >= start - 1e-6) & (clock <= end + 1e-6)
                near |= (clock >= start - 1.6 / RATE) & (clock <= end + 1.6 / RATE)
                tuck = np.maximum(tuck, np.clip(np.minimum((clock - start) / 0.07 + 1, (end - clock) / 0.07 + 1), 0, 1))
            strands = [self.rope] + ([self.mantle] if self.mantle else [])
            for name, j, pivot, begin in [(name, j, pivot, strand.used[0]) for strand in strands for name, j, pivot in zip(strand.names, strand.used, strand.pivots)]:
                # Quando non si vede sta tutta in un punto solo.
                place = np.where(near[:, None], p[:, j], p[:, begin])
                self._set(tracks, name, pivot, _spun(place, spin_at, whole), -way[:, j] + 0.5 * tip + whole, size[:, j])
                tracks[f"{name}.via"] = np.where(seen, 0.0, 1.0)
        for name, how_far in ({m: 0.0 for m in self.rims if self.rope is not None and m not in (sail or {})} | (sail or {})).items():
            self._sail(tracks, name, how_far, s, n, loop, p, way, size, whole, spin_at, tuck, seen)
        t = np.linspace(0, s, n)
        for name, (j, start, end, big, (dx, dy)) in (carry or {}).items():
            turn = self.way0[j] - way[:, j]
            much = np.maximum(_curve(s, big, loop), 0.01)
            self._set(tracks, name, next(b[2] for b in self.bones if b[0] == name), _spun(p[:, j] + (dx, dy), spin_at, whole), 0.6 * turn + whole, np.stack([much, much], 1))
            tracks[f"{name}.via"] = np.where((t >= start - 1e-6) & (t <= end + 1e-6), 0.0, 1.0)
        for name, (part_of, place) in self.riders.items():
            at, turn = np.zeros((n, 2)), np.zeros(n)
            for j in np.nonzero(part_of > 1e-6)[0]:
                a = np.radians(self.way0[j] - way[:, j])
                d = place - self.tube.pivots[j]
                at += part_of[j] * (p[:, j] + np.stack([d[0] * np.cos(a) + d[1] * np.sin(a), -d[0] * np.sin(a) + d[1] * np.cos(a)], 1))
                turn += part_of[j] * np.degrees(a)
            at = np.stack([delayed(at[:, c], trail) for c in (0, 1)], 1)
            big = puff.get(name, 1.0) if isinstance(puff, dict) else puff
            if isinstance(big, str):      # prima e dopo la riga le nuvole sono come nel disegno, o come la riga le lascia
                last = big.split()[-1].split(":")
                big = ("" if big.startswith("0:") else "0:1 ") + big + (f" {s}:{last[1]}" if float(last[0]) < s else "")
            much = np.maximum(_curve(s, big, loop), 0.02)
            self._set(tracks, name, place, _spun(at, spin_at, whole), 14 * np.sin(np.radians(turn + whole)), np.stack([much, much], 1))
        # La testa: sta sull'osso del collo, e gira solo in parte con lui.
        j = self.neck
        turn = self.way0[j] - way[:, j]
        off = self.head - self.tube.pivots[j]
        g = follow * turn + _curve(s, head, loop) + 0.5 * tip + whole
        a = np.radians(turn)
        x = p[:, j, 0] + off[0] * np.cos(a) + off[1] * np.sin(a) - _curve(s, reach, loop)
        y = p[:, j, 1] - off[0] * np.sin(a) + off[1] * np.cos(a) + _curve(s, nod, loop)
        if head_at is not None:
            x, y = _curve(s, head_at[0], loop), _curve(s, head_at[1], loop)
        self._set(tracks, "head", self.head, _spun(np.stack([x, y], 1), spin_at, whole), g, None)
        lids = how.pop("lid", 0.0)
        for name in self.names:
            if name.startswith("lid"):
                tracks[f"{name}.lungo"] = np.asarray(_curve(s, lids, loop), float)
        for name in list(how):
            bone, _, channel = name.rpartition("_")
            key = f"{bone}.{channel}" if channel in ("x", "y", "giro", "lungo", "largo", "via") and bone else f"{name}.lungo" if name.startswith("lid") else f"{name}.giro"
            assert key.split(".")[0] in self.names, f"osso che non c'e': {name}"
            tracks[key] = tracks.get(key, 0.0) + _curve(s, how[name], loop)
        # Il busto va dov'e' la pancia; chi gli sta attaccato si conta da li'.
        a, b = self.belly
        middle = np.stack([tracks[f"{m}.{c}"] for m in self.tube.names[a:b] for c in ("x", "y")]).reshape(b - a, 2, n).mean(0)
        tilt = np.stack([tracks[f"{m}.giro"] for m in self.tube.names[a:b]]).mean(0) * lean
        tracks["body.x"], tracks["body.y"], tracks["body.giro"] = *middle, tilt
        self.root = next(bone[2] for bone in self.bones if bone[1] is None or bone[1] == "")
        for bone in self.bones:
            if bone[1] == "body" and f"{bone[0]}.x" in tracks or bone[1] == "body" and not bone[0].startswith("r"):
                hang(tracks, bone[0], bone[2], self.root)
        for name in self.hidden:      # quello che di solito non si vede; {nome}_via = "0:0 ..." quando c'e'
            tracks.setdefault(f"{name}.via", np.ones(n))
        self.made[title] = {"seconds": s, "loop": loop, "tracks": tracks}
        if beats is not None:
            self.made[title]["beats"] = beats
        if stride:
            self.made[title]["stride"] = stride
        self.places = p
        return self.made[title]

    def _sail(self, tracks, name, how_far, s, n, loop, p, way, size, whole, spin_at, tuck, seen):
        """Il bordo libero: va col tubo, piu' quanto lo gonfia il vento; dall'alto in basso, un attimo dopo l'altro."""
        share, place, mid = self.rims[name]
        far, waves, flap = how_far if isinstance(how_far, tuple) else (how_far, 0, 0.0)
        t = np.linspace(0, s, n)
        blown = _curve(s, far, loop)
        many = len(place)
        for i in range(many):
            late = 0.022 * i
            u = i / max(many - 1, 1)
            puff = (np.interp((t - late) % s, t, blown) if loop else np.interp(np.maximum(t - late, 0), t, blown)) * (0.35 + 0.85 * np.sin(np.pi * min(0.12 + 0.8 * u, 1)))
            puff = puff + flap * np.sin(TAU * (waves * t / s - 0.8 * u)) * (np.ones(n) if loop else np.clip(np.minimum(t, s - t) / 0.12, 0, 1))
            out = (place[i] - mid[i]) / np.hypot(*(place[i] - mid[i]))
            # Sotto la fune il mantello rientra, e finisce a punta.
            into = tuck * self.rope.tuck[name][i] if self.rope is not None and name in self.rope.tuck else np.zeros(n)
            if self.mantle is not None and name in self.mantle.hide:
                into = np.maximum(into, np.where(seen, self.mantle.hide[name], 0.0))
            puff = puff * (1 - into)
            at, turn = np.zeros((n, 2)), np.zeros(n)
            for k in np.nonzero(share[i] > 1e-6)[0]:
                lean = self.way0[k] - way[:, k]
                a = np.radians(lean)
                d = place[i] - self.tube.pivots[k]
                dx, dy = d[0] * size[:, k, 0] * (1 - into) + out[0] * puff, d[1] * size[:, k, 1] * (1 - into) + out[1] * puff
                at += share[i, k] * (p[:, k] + np.stack([dx * np.cos(a) + dy * np.sin(a), -dx * np.sin(a) + dy * np.cos(a)], 1))
                turn += share[i, k] * lean
            self._set(tracks, f"{name}{i}", place[i], _spun(at, spin_at, whole), turn + whole, np.repeat(np.maximum(1 - into, 0.02)[:, None], 2, 1) if into.any() else None)

    @staticmethod
    def _set(tracks, name, pivot, place, turn, size):
        tracks[f"{name}.x"], tracks[f"{name}.y"] = pivot[0] - place[:, 0], pivot[1] - place[:, 1]
        tracks[f"{name}.giro"] = turn
        if size is not None:
            tracks[f"{name}.lungo"] = size[:, 1] - 1
            tracks[f"{name}.largo"] = size[:, 0] - 1 + 0.4 * (size[:, 1] - 1)


def _spun(p, center, degrees):
    a = np.radians(degrees)
    dx, dy = p[:, 0] - center[0], p[:, 1] - center[1]
    return np.stack([center[0] + dx * np.cos(a) + dy * np.sin(a), center[1] - dx * np.sin(a) + dy * np.cos(a)], 1)


def hang(tracks, name, pivot, root):
    """Da "dov'e' nel disegno" a "quanto si sposta da dove lo porta il busto"."""
    a = np.radians(tracks["body.giro"])
    dx, dy = pivot[0] - root[0], root[1] - pivot[1]
    tracks[f"{name}.x"] = tracks.get(f"{name}.x", 0.0) - tracks["body.x"] + (dx * np.cos(a) - dy * np.sin(a) - dx)
    tracks[f"{name}.y"] = tracks.get(f"{name}.y", 0.0) - tracks["body.y"] - (dx * np.sin(a) + dy * np.cos(a) - dy)
    tracks[f"{name}.giro"] = tracks.get(f"{name}.giro", 0.0) - tracks["body.giro"]


def effect(clip, name, bones, start, end, x, y, size, turn=0.0):
    """Un effetto: si vede da start a end (secondi); x, y = dove sta (nel disegno), size = quanto e' piu' grande,
    turn = i gradi; tutti con le righe di rig_four."""
    pivot = next(b[2] for b in bones if b[0] == name)
    n = len(clip["tracks"]["body.y"])
    s, loop = clip["seconds"], clip["loop"]
    t = np.linspace(0, s, n)
    big = np.maximum(_curve(s, size, loop), 0.01)
    clip["tracks"].update({f"{name}.x": pivot[0] - _curve(s, x, loop), f"{name}.y": pivot[1] - _curve(s, y, loop), f"{name}.giro": _curve(s, turn, loop),
                           f"{name}.lungo": big - 1, f"{name}.largo": EVEN * (big - 1), f"{name}.via": np.where((t >= start - 1e-6) & (t <= end + 1e-6), 0.0, 1.0)})
    hang(clip["tracks"], name, pivot, bones[0][2])


def _curve(s, how, loop=False):
    from rig_four import curve
    return np.asarray(curve(s, how, loop), float)


def line_wave(degrees, s, n, loop):
    return np.full(n, float(degrees)) if np.isscalar(degrees) and not isinstance(degrees, str) else _curve(s, degrees, loop)
