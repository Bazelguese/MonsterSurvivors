"""Le vespe perforatrici, la parte comune ai tre stadi: come si tagliano (il nero delle zampe a mano, il resto da se'), le giunture a disco
dell'addome, le palpebre degli occhi obliqui, il ronzio delle ali e gli effetti (la falciata, la punta che parte). I gesti stanno in un file
per carattere: rig_wasp_bumble, rig_wasp_fencer, rig_wasp_queen."""

import numpy as np

import rig_cut
from rig_core import RES, spread
from rig_float import EVEN, off_ground
from rig_four import TAU, curve, later, scaled
from rig_spines import spun, stood

STEEL, LILAC, MINT, PETROL = (244, 247, 255), (188, 186, 234), (140, 240, 200), (44, 64, 92)


def carve(src, blacks, cuts, pale=0.5, **how):
    """blacks = [(pezzo, poligono)] i pezzi quasi neri, presi interi e per primi (dal piu' davanti); cuts = gli altri, come in rig_cut.share.
    pale = da quanto e' chiaro un puntino dentro ai neri lo si scurisce."""
    whole = src[..., 3] > 0.5
    taken = np.zeros_like(whole)
    for part, points in blacks:
        mine = whole & rig_cut.area_of(points) & ~taken
        taken |= mine
        src[mine & (src[..., :3].max(-1) > pale), :3] = 0.01      # il filo chiaro del vicino, rimasto sull'orlo
        part.keeps, part.grow = True, 0.0
        part.take_mask(src, mine)
    rig_cut.share(src, cuts, without=taken, **how)


def joint(part, x, y, r, color, line=3.4):
    """Il tondo su cui gira un pezzo, nascosto sotto quello davanti: comunque si pieghi, li' il bordo resta tondo e intero."""
    ring = [(x + r * np.cos(a), y + r * np.sin(a)) for a in np.linspace(0, TAU, 40)]
    part.fill(ring, color)
    part.stroke(ring, line)
    return part


def turned(points, pivot, degrees):
    """Punti girati attorno a un perno (gradi, antiorari come si vedono)."""
    a = np.radians(degrees)
    return [(pivot[0] + (x - pivot[0]) * np.cos(a) + (y - pivot[1]) * np.sin(a), pivot[1] - (x - pivot[0]) * np.sin(a) + (y - pivot[1]) * np.cos(a)) for x, y in points]


class Lid:
    """La palpebra di un occhio obliquo. Le palpebre si aprono solo in verticale: la si disegna come se l'occhio fosse dritto e la si gira
    al suo posto. shape = l'occhio col suo orlo; slope = quanto e' inclinato (gradi, + = il lato destro in alto);
    line = a che punto sta la riga da chiusa (0 = in cima, 1 = in fondo)."""

    def __init__(self, name, shape, slope, line=0.62):
        self.name, self.slope = name, slope
        mid = np.mean(np.array(shape, float), 0)
        flat = np.array(turned(shape, mid, -slope))
        self.top, self.low = flat[:, 1].min(), flat[:, 1].max()
        at = turned([(mid[0], self.top)], mid, slope)[0]
        self.pivot = (float(at[0]), float(at[1]))
        self.shape = turned(shape, self.pivot, -slope)
        self.tall = self.low - self.top
        self.line = self.pivot[1] + line * self.tall

    def bone(self, parent="head"):
        return (self.name, parent, self.pivot, (self.pivot[0], self.pivot[1] + self.tall))

    def paint(self, part, color, shade, ink=3.0, bow=1.0):
        part.fill(self.shape, color)
        under = np.array(self.shape)
        below = [(x, max(y, self.line)) for x, y in under]
        part.fill(below, shade)
        row = under[np.abs(under[:, 1] - self.line) < 0.3 * self.tall]
        x0, x1 = row[:, 0].min() + 0.6, row[:, 0].max() - 0.6
        part.stroke([(x0, self.line - bow), ((x0 + x1) / 2, self.line + bow * 0.4), (x1, self.line - bow)], ink)
        return part

    def settle(self, made):
        """La tiene girata al suo posto in ogni movimento."""
        for clip in made.values():
            t = clip["tracks"]
            t[f"{self.name}.giro"] = np.full(len(t["body.y"]), float(self.slope))
        return made


class BlockLid:
    """La palpebra di un disegno a quadretti grossi: chiusa copre l'occhio col suo orlo, sugli stessi quadretti e coi colori della testa,
    e lascia una riga sola. xs, ys = i bordi dei quadretti; zone = dove sta l'occhio; line = {colonna: riga} della riga da chiusa;
    tones = il metallo sopra la riga, quello sotto e l'ultimo in basso."""

    def __init__(self, name, xs, ys, zone, line, tones):
        self.name, self.xs, self.ys, self.zone, self.line, self.tones = name, xs, ys, zone, line, tones
        self.pivot = ((xs[0] + xs[-1]) / 2, ys[0])

    def bone(self, parent="head"):
        return (self.name, parent, self.pivot, (self.pivot[0], self.ys[-1]))

    def cover(self, src, part, ink):
        color = lambda x, y: src[int(y * RES), int(x * RES)]
        inside = rig_cut.area_of(self.zone)
        cells = {}
        for j in range(len(self.ys) - 1):
            y = (self.ys[j] + self.ys[j + 1]) / 2
            row = []
            for i in range(len(self.xs) - 1):
                x = (self.xs[i] + self.xs[i + 1]) / 2
                r, g, b, _ = color(x, y)
                if inside[int(y * RES), int(x * RES)] and (max(r, g, b) < 0.42 or g - r > 0.12 or r > 0.9):
                    row.append(i)
            for i in range(min(row), max(row) + 1) if row else ():
                cells[i, j] = True
        out = np.zeros_like(src)
        for i, j in cells:
            at = self.line.get(i, min(self.line.items(), key=lambda one: abs(one[0] - i))[1])
            tone = ink if self.line.get(i) == j else self.tones[0] if j < at else self.tones[2] if (i, j + 1) not in cells else self.tones[1]
            # Un filo oltre il quadretto, solo verso fuori: sotto resterebbe l'orlo sfumato dell'occhio.
            a, b = self.xs[i] - 0.7 * ((i - 1, j) not in cells), self.xs[i + 1] + 0.7 * ((i + 1, j) not in cells)
            c, d = self.ys[j] - 0.7 * ((i, j - 1) not in cells), self.ys[j + 1] + 0.7 * ((i, j + 1) not in cells)
            out[round(c * RES):round(d * RES), round(a * RES):round(b * RES)] = (*[v / 255 for v in tone], 1.0)
        part.under = out
        return part

    def settle(self, made):
        return made


def seal(src, zones, wide=1.8):
    """I forellini del disegno lungo un bordo sottile (il ritaglio dello sfondo ne ha portato via i puntini chiari): si riempiono col colore
    accanto. zones = dove cercarli; wide = quanto sono larghi al massimo."""
    whole = src[..., 3] > 0.5
    closed = ~spread(~spread(whole, wide * RES), wide * RES)
    area = np.zeros_like(whole)
    for zone in zones:
        area |= rig_cut.area_of(zone)
    todo = closed & area & ~whole
    done = whole.copy()
    for _ in range(int(3 * wide * RES)):
        for sy, sx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            here = todo & ~done & np.roll(done, (sy, sx), (0, 1))
            src[here, :3] = np.roll(src, (sy, sx), (0, 1))[here, :3]
            src[here, 3] = 1.0
            done |= here
    return src


def chain(shares, how, lag=0.012, loop=False, s=1.0):
    """Le ossa in fila (vedi rig_four.follow), con una riga di gradi in tutto: shares = quanta parte ne prende ognuna."""
    if isinstance(how, list):
        made = [chain(shares, one, lag) for one in how]
        return {bone: [m[bone] for m in made] for bone in shares}
    if callable(how):
        return {bone: (lambda p, b=share, d=lag * i: b * how(p - d)) for i, (bone, share) in enumerate(shares.items())}
    if np.isscalar(how) and not isinstance(how, str):
        return {bone: share * how for bone, share in shares.items()}
    return {bone: scaled(later(how, lag * i), share) for i, (bone, share) in enumerate(shares.items())}


def buzz(s, much="0:1", beats=15.0, loop=False, wide=(13.0, 12.0), names=("wing_near", "wing_far"), late=0.33):
    """Il ronzio: un ventaglio breve e svelto, due o tre posizioni che si alternano, l'ala lontana sfasata. much = quanto (0 = ferme)."""
    if isinstance(much, str) and float(much.split()[-1].split(":")[0]) < s:
        much += f" {s}:{much.split()[0 if loop else -1].split(':')[1]}"
    line = np.asarray(curve(s, much, loop), float)
    at = np.linspace(0, 1, len(line))
    times = max(round(beats * s), 1)
    return {name: line * w * np.sin(TAU * (times * at - late * k)) for k, (name, w) in enumerate(zip(names, wide))}


def add(*parts):
    """Piu' righe sullo stesso osso, sommate."""
    made = {}
    for part in parts:
        for bone, how in part.items():
            made.setdefault(bone, [])
            made[bone] += how if isinstance(how, list) else [how]
    return made


# --- Gli effetti ---

def crescent(center, radius, start, end, thick, lead=0.72, count=90):
    """Una falce: da start a end (gradi, come si vedono, antiorari) attorno a un centro, grossa thick verso la fine (lead) e a punta ai capi."""
    outer, inner = [], []
    for u in np.linspace(0, 1, count):
        a = np.radians(start + (end - start) * u)
        w = thick * (u / lead if u < lead else (1 - u) / (1 - lead)) ** 0.8
        outer.append((center[0] + (radius + 0.35 * w) * np.cos(a), center[1] - (radius + 0.35 * w) * np.sin(a)))
        inner.append((center[0] + (radius - 0.65 * w) * np.cos(a), center[1] - (radius - 0.65 * w) * np.sin(a)))
    return outer + inner[::-1]


def slash(part, center, radius, start, end, thick, lead=0.72):
    """La falciata: una forma sola, lilla fuori, d'acciaio dentro, col filo menta."""
    part.fill(crescent(center, radius, start, end, thick, lead), PETROL)
    part.fill(crescent(center, radius, start + 0.03 * (end - start), end - 0.02 * (end - start), thick * 0.8, lead), LILAC)
    part.fill(crescent(center, radius + thick * 0.06, start + 0.1 * (end - start), end - 0.03 * (end - start), thick * 0.5, lead), STEEL)
    part.fill(crescent(center, radius + thick * 0.27, start + 0.2 * (end - start), end - 0.05 * (end - start), thick * 0.16, lead), MINT)
    return part


class Small:
    """Un effetto si dipinge in piccolo in un angolo vuoto del disegno, e il suo osso lo riporta alla misura vera (vedi grown): dipinto
    addosso alla figura prenderebbe i riflessi della luna dei suoi bordi. at = il perno come lo si scrive nel disegno grande; to = dove
    sta il perno nell'angolo; turn = girato di quanto (gradi, antiorari); size = quanto e' piu' piccolo."""

    def __init__(self, part, at, to, turn=0.0, size=0.5):
        self.part, self.at, self.to, self.turn, self.size = part, at, to, turn, size

    def _move(self, points):
        return [(self.to[0] + (x - self.at[0]) * self.size, self.to[1] + (y - self.at[1]) * self.size) for x, y in turned(points, self.at, self.turn)]

    def fill(self, points, color, line=0.0):
        self.part.fill(self._move(points), color)
        if line:
            self.stroke(list(points) + [points[0], points[1]], line, self.part.ink)
        return self

    def stroke(self, points, thick, color):
        self.part.stroke(self._move(points), thick * self.size, color)
        return self


def grown(made, name, size):
    """L'effetto dipinto in piccolo torna alla sua misura."""
    for clip in made.values():
        t = clip["tracks"]
        for key, k in (("lungo", 1.0), ("largo", 1.4)):
            t[f"{name}.{key}"] = np.asarray(t.get(f"{name}.{key}", 0.0), float) / size + k * (1 / size - 1) + np.zeros(len(t["body.y"]))
    return made


def pin(made, bones, names, spot, titles=None):
    """Il perno di un effetto sta su un punto del corpo: spot = (osso, punto del disegno). Anche da spento: altrove finirebbe sotto terra."""
    for title in titles or made:
        t = made[title]["tracks"]
        pivot, where, turn, big = stood(bones, t)
        on, (x, y) = spot
        place = where[on] + spun((np.array([x, 256.0 - y]) - pivot[on]) * big[on], turn[on])
        for name in names:
            up = next(b[1] for b in bones if b[0] == name)
            home = where[up] + spun((pivot[name] - pivot[up]) * big[up], turn[up])
            t[f"{name}.x"], t[f"{name}.y"] = home[:, 0] - place[:, 0], place[:, 1] - home[:, 1]
    return made


def hide(made, bones, shown):
    """Gli effetti restano spenti: shown = {(movimento, osso): (da, a)} quando si vedono, in secondi."""
    for title, clip in made.items():
        t = clip["tracks"]
        n = len(t["body.y"])
        at = np.linspace(0, clip["seconds"], n)
        for bone in bones:
            spans = shown.get((title, bone), ())
            spans = [spans] if spans and np.isscalar(spans[0]) else spans
            on = np.zeros(n, bool)
            for a, b in spans:
                on |= (at >= a - 1e-6) & (at <= b + 1e-6)
            t[f"{bone}.via"] = np.where(on, 0.0, 1.0)
    return made


def level(made, bones, up="body"):
    """Un effetto attaccato al corpo non gira con lui: i suoi gradi si contano da come lo si guarda."""
    for clip in made.values():
        t = clip["tracks"]
        for bone in bones:
            t[f"{bone}.giro"] = np.asarray(t.get(f"{bone}.giro", 0.0), float) - np.asarray(t[f"{up}.giro"], float)
    return made


def shoot(made, title, bones, bolt, tip, at, until, way, far, start=0.0, slow=0.0, faces=180.0):
    """Qualcosa parte dalla punta di un osso e vola via: bolt = il suo osso, tip = (osso, punto del disegno), at e until = quando,
    way = verso dove (gradi, 180 = avanti), far = quanta strada; start = quanto piu' avanti nasce. faces = dove guarda il disegno (180 = a sinistra)."""
    clip = made[title]
    t = clip["tracks"]
    pivot, where, turn, big = stood(bones, t)
    name, (x, y) = tip
    spot = where[name] + spun((np.array([x, 256.0 - y]) - pivot[name]) * big[name], turn[name])
    n = len(spot)
    sec = np.linspace(0, clip["seconds"], n)
    k = int(np.argmin(np.abs(sec - at)))
    a = np.radians(way)
    head = np.array([np.cos(a), np.sin(a)])
    u = np.clip((sec - at) / (until - at), 0, 1)
    u = u + slow * u * (1 - u)
    path = spot[k] + head * (start + far * u)[:, None]
    # Prima di partire segue la punta.
    path = np.where((sec < at)[:, None], spot + head * start, path)
    up = next(b[1] for b in bones if b[0] == bolt)
    home = where[up] + spun((pivot[bolt] - pivot[up]) * big[up], turn[up])          # dove starebbe, attaccata a chi segue
    t[f"{bolt}.x"], t[f"{bolt}.y"] = home[:, 0] - path[:, 0], path[:, 1] - home[:, 1]
    t[f"{bolt}.giro"] = way - faces - turn[up]
    return made


def even(name, how):
    """Un effetto che cresce o si stringe intero."""
    return {f"{name}_lungo": how, f"{name}_largo": scaled(how, EVEN) if isinstance(how, str) else EVEN * how}


def with_wings(made, bones, picture, skip=(), **how):
    """rig_float.off_ground, ma contando anche le ali per quello che sono (di suo le salta, e le da' al corpo): skip = le ossa da non guardare."""
    wings = [b[0] for b in bones if b[0].startswith("w")]
    other = {name: "ala_" + name for name in wings}
    for clip in made.values():
        for name in wings:
            for way in ("giro", "x", "y", "lungo", "largo"):
                if f"{name}.{way}" in clip["tracks"]:
                    clip["tracks"][f"{other[name]}.{way}"] = clip["tracks"][f"{name}.{way}"]
    off_ground(made, [(other.get(b[0], b[0]), *b[1:]) for b in bones if b[0] not in skip], picture, **how)
    for clip in made.values():
        for name in [n for n in clip["tracks"] if n.startswith("ala_")]:
            del clip["tracks"][name]
    return made


def tip_low(made, bones, points):
    """Per le prove: quanto sta alto il punto piu' basso, movimento per movimento."""
    out = {}
    for title, clip in made.items():
        pivot, at, turn, big = stood(bones, clip["tracks"])
        out[title] = np.min([(at[n] + spun((np.array([x, 256.0 - y]) - pivot[n]) * big[n], turn[n]))[:, 1] for (x, y), n in points], 0)
    return out
