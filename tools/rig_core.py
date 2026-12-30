"""Il forno dei mostri con lo scheletro, la parte comune.

Una ricetta (tools/rig_<mostro>.py) dice da che disegno si parte, dove si taglia,
dove stanno le ossa, quanto ogni punto le segue e come ci si muove. Qui ci sono gli
attrezzi e la scrittura: art/rig/<nome>.png (i pezzi) e data/rig/<nome>.tres (RigData).

Si taglia dall'originale (art/concept), ridotto a RES volte lo sprite del gioco: i bordi
restano netti. Le misure delle ricette sono in pixel dello sprite da 256: x a destra,
y in giu'. Gli sprite del gioco non vengono toccati.
"""

import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

import sprite_pipeline

ROOT = Path(__file__).resolve().parent.parent
SIZE = 256
RES = 3         # pixel dei pezzi per ogni pixel dello sprite
SIDE = SIZE * RES
FINE = 4        # le parti nuove si disegnano piu' grandi e si riducono
PAD = 12        # spazio fra un pezzo e l'altro nell'atlante, in pixel dell'atlante
ATLAS_WIDE = 2048
CELL = 5        # lato dei quadretti della maglia, in pixel dello sprite
PIN = 12        # un buco chiuso piu' piccolo di cosi' (pixel dei pezzi, circa uno dello sprite) e' un forellino


def load_source(picture):
    """Il disegno intero, ritagliato come fa la pipeline degli sprite ma piu' grande."""
    rules = json.loads(sprite_pipeline.RETOUCH_FILE.read_text()).get(picture, {})
    sprite_pipeline.SPRITE_SIZE, sprite_pipeline.MARGIN = SIDE, 2 * RES
    path = ROOT / f"art/concept/{picture}.png"
    if not path.exists():   # le linee 40-50 stanno fra le bozze, qualcuna in webp
        path = next(ROOT.glob(f"art/concept/bozze/{picture}.*"))
    done = sprite_pipeline.process(path, rules)
    return np.asarray(done, dtype=np.float32) / 255.0


def poly_mask(points):
    img = Image.new("L", (SIDE * 2, SIDE * 2), 0)
    ImageDraw.Draw(img).polygon([(x * RES * 2, y * RES * 2) for x, y in points], fill=255)
    return np.asarray(img.resize((SIDE, SIDE), Image.BOX), dtype=np.float32) / 255.0


def wipe(src, *spots):
    """Toglie dal disegno i puntini di sfondo rimasti nel ritaglio: dentro ogni zona solo i pixel
    chiari e senza colore, cosi' il contorno resta e non viene un buco squadrato."""
    rgb = src[..., :3]
    pale = (rgb.min(axis=2) > 0.3) & (rgb.max(axis=2) - rgb.min(axis=2) < 0.16)
    for spot in spots:
        src[..., 3] *= (poly_mask(spot) <= 0.5) | ~pale


def dust(src, area=60):
    """Toglie i granelli rimasti nel ritaglio lontano dal corpo: macchie staccate piu' piccole di area (pixel dello sprite)."""
    for patch in patches(src[..., 3] > 0.05)[1:]:
        if patch.sum() < area * RES * RES:
            src[..., 3] *= ~near_to(patch, 1.0)
    return src


def ellipse(cx, cy, rx, ry, count=40, start=0.0, end=2 * np.pi):
    return [(cx + rx * np.cos(a), cy + ry * np.sin(a)) for a in np.linspace(start, end, count)]


def grid():
    """x e y (pixel dello sprite) di ogni pixel dei pezzi."""
    y, x = np.mgrid[0:SIDE, 0:SIDE]
    return (x + 0.5) / RES, (y + 0.5) / RES


class Part:
    """Un pezzo: prima si dipinge il fondo nuovo, poi sopra il disegno vero.
    block = lato dei quadretti con cui si dipinge il nuovo (quelli del disegno; 0 = liscio)."""

    def __init__(self, name, bones=(), block=0.0, ink=(0, 0, 0)):
        self.name, self.bones, self.block, self.ink = name, list(bones), block, ink
        self.img = None
        self.under = None     # fondo nuovo gia' pronto (una copia di pezzi veri)
        self.real = None
        self.shapes = []      # fin dove continua sotto gli altri pezzi
        self.shade = 0.8      # quanto si scurisce ogni 10 pixel la' sotto
        self.line = 4.0       # grossezza del contorno nuovo
        self.grow = GROW
        self.outlined = True
        self.keeps = False    # il suo contorno resta suo (occhi, denti, bocca)
        self.exact = False    # solo quello che gli da' la ricetta: niente briciole di contorno dei vicini (una ventola che gira)
        self.ink_reach = None # quanto contorno si prende attorno (None = quello della ricetta)
        self.tones = None     # i soli colori che puo' avere cio' che e' dipinto (None = quelli che vengono)
        self.like = None      # quali dei suoi colori usare per la parte nascosta

    def reach(self, *shapes, **how):
        """Fin dove il pezzo continua, nascosto, sotto quelli davanti."""
        self.shapes += shapes
        for name, value in how.items():
            setattr(self, name, value)
        return self

    def _draw(self):
        if self.img is None:
            self.img = Image.new("RGBA", (SIZE * FINE, SIZE * FINE), (0, 0, 0, 0))
        return ImageDraw.Draw(self.img)

    def fill(self, points, color, line=0.0, closed=True):
        self._draw().polygon([(x * FINE, y * FINE) for x, y in points], fill=tuple(color) + (255,))
        if line > 0:
            self.stroke(points + ([points[0]] if closed else []), line)
        return self

    def stroke(self, points, width, color=None):
        d, color = self._draw(), tuple(color or self.ink) + (255,)
        pts = [(x * FINE, y * FINE) for x, y in points]
        d.line(pts, fill=color, width=int(width * FINE), joint="curve")
        r = width * FINE / 2
        for x, y in pts:
            d.ellipse((x - r, y - r, x + r, y + r), fill=color)
        return self

    def band(self, points, *layers):
        """Una fascia curva a strati, dal piu' largo al piu' stretto (larghezza, colore): la meta' di un anello che passa dietro."""
        self.tones = [color for _, color in layers]
        for width, color in layers:
            self.stroke(curve(points), width, color)
        return self

    def take(self, source, points, minus=()):
        mask = poly_mask(points)
        for hole in minus:
            mask = mask * (1.0 - poly_mask(hole))
        return self.take_mask(source, mask > 0.5)

    def take_like(self, source, points, tone):
        """Come take, ma solo il contorno e i colori che tone riconosce come suoi."""
        self.like = tone
        rgb = source[..., :3]
        return self.take_mask(source, (poly_mask(points) > 0.5) & (tone(rgb) | (rgb.max(-1) < INK_MAX)))

    def take_rest(self, source, points, others):
        """Tutto quello che c'e' dentro una forma e che gli altri pezzi non hanno preso."""
        mask = poly_mask(points) > 0.5
        for other in others:
            mask &= other.real[..., 3] <= 0.5
        return self.take_mask(source, mask)

    def take_mask(self, source, mask):
        real = source.copy()
        real[..., 3] *= mask
        self.real = real if self.real is None else over(self.real, real)
        return self

    def painted(self):
        """Solo il fondo nuovo."""
        if self.img is None:
            return np.zeros((SIDE, SIDE, 4), np.float32) if self.under is None else self.under.copy()
        if self.block > 0:
            cells = int(round(SIZE / self.block))
            small = np.array(self.img.resize((cells, cells), Image.BOX))
            small[..., 3] = np.where(small[..., 3] > 127, 255, 0)
            if self.tones:
                tones = np.array(self.tones, np.int32)
                small[..., :3] = tones[((small[..., None, :3].astype(np.int32) - tones) ** 2).sum(-1).argmin(-1)]
            base = Image.fromarray(small).resize((SIDE, SIDE), Image.NEAREST)
        else:
            base = self.img.resize((SIDE, SIDE), Image.BICUBIC)
        base = np.array(base, dtype=np.float32) / 255.0
        return base if self.under is None else over(base, self.under)


def over(under, top):
    a = top[..., 3:4]
    out = np.zeros_like(under)
    alpha = a + under[..., 3:4] * (1 - a)
    out[..., :3] = np.where(alpha > 0, (top[..., :3] * a + under[..., :3] * under[..., 3:4] * (1 - a)) / np.maximum(alpha, 1e-6), 0)
    out[..., 3:4] = alpha
    return out


INK_MAX = 0.2        # sotto questa luce un pixel e' contorno (chi ha la pelle quasi nera ne ha uno suo: INK_MAX della ricetta)
INK_REACH = 4.3      # quanto contorno attorno a se' si prende il pezzo davanti, in pixel dello sprite (di piu' per chi ha linee piu' grosse)
CRUMB = 1.0          # mezza larghezza sotto cui un pezzetto e' una briciola
STUB = 2.6           # mezza larghezza di un mozzicone di contorno
ISLAND = 60          # sotto quest'area un pezzetto staccato va al vicino
GROW = 7.0           # di quanto ogni pezzo continua, sempre, sotto quelli che lo coprono


def spread(mask, radius):
    """Allarga una maschera di tanti pixel, in tondo."""
    out, r = mask.copy(), int(np.ceil(radius))
    for dy in range(-r, r + 1):
        for dx in range(-r, r + 1):
            if (dx or dy) and dx * dx + dy * dy <= radius * radius + 0.5:
                a = mask[max(-dy, 0):mask.shape[0] - max(dy, 0), max(-dx, 0):mask.shape[1] - max(dx, 0)]
                out[max(dy, 0):mask.shape[0] + min(dy, 0), max(dx, 0):mask.shape[1] + min(dx, 0)] |= a
    return out


def creep(start, through, steps):
    """Si allarga passo passo, solo dove si puo' passare."""
    out = start.copy()
    for _ in range(steps):
        wide = out.copy()
        wide[1:] |= out[:-1]
        wide[:-1] |= out[1:]
        wide[:, 1:] |= out[:, :-1]
        wide[:, :-1] |= out[:, 1:]
        out = out | (wide & through)
    return out


def near_to(mask, radius):
    """Chi sta entro tanti pixel dello sprite da una maschera (un pixel ogni tre: basta e va svelto)."""
    wide = spread(mask[1::3, 1::3], radius * RES / 3)
    return np.repeat(np.repeat(wide, 3, 0), 3, 1)[:SIDE, :SIDE]


def patches(mask):
    """Le macchie staccate di una maschera, dalla piu' grande."""
    small, out = mask[1::3, 1::3].copy(), []
    while small.any():
        seed = np.zeros_like(small)
        seed[tuple(np.argwhere(small)[0])] = True
        size = 0
        while seed.sum() != size:
            size = int(seed.sum())
            seed = creep(seed, small, 20)
        small &= ~seed
        out.append(seed)
    out.sort(key=lambda patch: -int(patch.sum()))
    return [np.repeat(np.repeat(patch, 3, 0), 3, 1)[:SIDE, :SIDE] & mask for patch in out]


def settle(owner, whole):
    """I pixel senza pezzo vanno al pezzo piu' vicino."""
    owner = owner.copy()
    for _ in range(80):
        if not (whole & (owner < 0)).any():
            break
        for sy, sx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            near = np.roll(owner, (sy, sx), (0, 1))
            owner = np.where((owner < 0) & whole & (near >= 0), near, owner)
    return owner


def assemble(parts, src, ink_max=INK_MAX, reach=INK_REACH, spur=0.0, tidy=False):
    """Mette insieme disegno vero e parti nascoste. Da fermo si vede proprio il disegno: ogni suo
    pixel e' di un pezzo solo, e il nuovo sta soltanto dove qualcosa davanti lo copre.
    Il contorno fra due pezzi va a quello davanti; quello dietro continua sotto, coi suoi colori,
    e finisce con un contorno suo: cosi' quando il pezzo davanti si sposta non resta un buco,
    ne' un bordo tagliato, ne' una riga nera di un altro."""
    shown = [k for k, part in enumerate(parts) if not hidden(part.name)]
    whole = src[..., 3] > 0.5
    ink = whole & find_line(src, whole, ink_max)
    owner = np.full(whole.shape, -1)
    for k in shown:
        if parts[k].real is not None:
            owner[parts[k].real[..., 3] > 0.5] = k
    alone = int((whole & (owner < 0)).sum())
    owner = settle(owner, whole)
    # Il contorno: va al pezzo piu' avanti fra quelli che ha li' accanto, qualunque cosa dica il
    # taglio della ricetta (che passa a meta' della riga nera). Lontano da tutti, al piu' vicino.
    kept = np.isin(owner, [k for k in shown if parts[k].keeps])
    line = ink & ~kept
    owner[line] = -1
    owner = give_back(parts, settle(owner, whole & ~line), line)
    owner, usual = share_line(parts, owner, line, reach)
    owner = settle(owner, whole)
    # Le briciole: pezzetti staccati o schegge sottili vanno al vicino.
    for k in shown:
        if parts[k].real is None or parts[k].keeps:
            continue
        mine = owner == k
        core = ~spread(~mine, CRUMB * RES)
        if core.any():
            owner[mine & ~near_to(core, CRUMB + 0.7)] = -1
        for patch in patches(owner == k)[1:]:
            if patch.sum() < ISLAND * RES * RES:
                owner[patch] = -1
    owner = settle(clip_thorns(parts, settle(owner, whole), line, usual), whole)
    for k, part in enumerate(parts):
        if part.exact and part.real is not None:
            stray = (owner == k) & (part.real[..., 3] <= 0.5)
            owner[stray] = settle(np.where(owner == k, -1, owner), whole)[stray]
    images = []
    for k, part in enumerate(parts):
        if hidden(part.name):
            images.append(part.painted())
            continue
        mine = src.copy()
        mine[..., 3] *= owner == k
        if not part.keeps:
            fade_out(mine, (owner == k) & ~ink, whole & (owner > k))
        back = complete(part, mine, ink, whole & (owner > k))
        if spur > 0 and part.outlined and not part.keeps:
            skin = ((mine[..., 3] > 0.5) & ~ink) | ((back[..., 3] > 0.5) & (np.abs(back[..., :3] - np.array(part.ink) / 255.0).max(-1) > 0.012))
            back[..., 3] *= near_to(skin, spur)
        if not part.keeps:
            rub_out(mine, back, (owner == k) & ink, whole & (owner > k), ink, usual)
            done = over(back, mine)
            threads = hairlines(done, whole & (owner > k), owner == k, ink)
            images.append(repaint(done, threads))
            continue
        images.append(over(back, mine))
    return images, alone


def mean_around(values, mask, half):
    """La media dei valori di una maschera in un quadrato attorno a ogni pixel (0 dove non ce ne sono)."""
    sums = []
    for grid_ in (values * mask, mask.astype(np.float64)):
        total = np.pad(np.cumsum(np.cumsum(np.pad(grid_, half), 0), 1), ((1, 0), (1, 0)))
        n = 2 * half + 1
        sums.append(total[n:, n:] - total[:-n, n:] - total[n:, :-n] + total[:-n, :-n])
    return sums[0] / np.maximum(sums[1], 1.0)


def find_line(src, whole, ink_max):
    """Il contorno: i pixel quasi neri, piu' quelli scuri attaccati a loro (una riga ha spesso un pezzo un po' meno
    nero). Quanto e' scuro lo dice la pelle li' attorno: chi ha la pelle scura non perde la sua."""
    light = src[..., :3].max(-1)
    ink = whole & (light < ink_max)
    skin = whole & (light >= ink_max * 1.8)
    dim = whole & ~ink & (light < ink_max * 1.8) & (light < 0.42 * mean_around(light, skin, 8 * RES))
    return creep(ink, dim, 12 * RES)


def nearest(mask):
    """Per ogni pixel, dove sta il pixel piu' vicino della maschera: (righe, colonne) di distanza, in pixel dei pezzi."""
    far = 10 ** 4
    ys, xs = np.mgrid[0:mask.shape[0], 0:mask.shape[1]].astype(np.int32)
    ty, tx = np.where(mask, ys, far * 3), np.where(mask, xs, far * 3)
    best = (ty - ys) ** 2 + (tx - xs) ** 2
    hop = 64
    while hop:
        for dy, dx in ((0, hop), (0, -hop), (hop, 0), (-hop, 0), (hop, hop), (hop, -hop), (-hop, hop), (-hop, -hop)):
            into = np.s_[max(dy, 0):mask.shape[0] + min(dy, 0), max(dx, 0):mask.shape[1] + min(dx, 0)]
            out_of = np.s_[max(-dy, 0):mask.shape[0] - max(dy, 0), max(-dx, 0):mask.shape[1] - max(dx, 0)]
            ny, nx = ty[out_of], tx[out_of]
            off = (ny - ys[into]) ** 2 + (nx - xs[into]) ** 2
            won = off < best[into]
            for grid_, new in ((ty, ny), (tx, nx), (best, off)):
                grid_[into] = np.where(won, new, grid_[into])
        hop //= 2
    return ty - ys, tx - xs, np.sqrt(best)


def thickness(line, most):
    """Quanto e' grossa la riga in ogni suo punto: il disco piu' largo che ci sta dentro (pixel dei pezzi)."""
    wide = np.where(line, 1.0, 0.0)
    for r in range(1, int(np.ceil(most / 2)) + 1):
        inside = ~spread(~line, r)
        if not inside.any():
            break
        wide[spread(inside, r) & line] = 2.0 * r + 1.0
    return wide


def give_back(parts, owner, line):
    """Le schegge di pelle che il taglio della ricetta ha preso al vicino: pezzetti divisi dal corpo del loro pezzo
    da una riga, e attaccati senza riga alla pelle di un altro. Tornano a lui."""
    owner = owner.copy()
    for k in range(len(parts)):
        skin = (owner == k) & ~line
        if parts[k].real is None or parts[k].keeps or parts[k].exact or not skin.any():
            continue
        islands = patches(skin)
        most = islands[0].sum()
        for island in islands[1:]:
            if island.sum() > 0.2 * most:
                continue
            around_ = spread(island, 2.0) & (owner >= 0) & (owner != k) & ~line
            if around_.sum() < 3 * RES * RES:
                continue
            found = np.bincount(owner[around_])
            if not parts[int(found.argmax())].keeps and not parts[int(found.argmax())].exact:
                owner[island] = int(found.argmax())
    return owner


def clip_thorns(parts, owner, line, usual):
    """L'ultima passata sulle spine: contorno che sporge dalla sagoma del suo pezzo piu' sottile di una riga
    va a chi gli sta accanto."""
    out, r = owner.copy(), min(usual, 5 * RES) * 0.62
    for k in range(len(parts)):
        mine = owner == k
        if parts[k].real is None or parts[k].keeps or not mine.any():
            continue
        thorn = mine & line & ~near_to(~spread(~mine, r), r / RES + 0.5) & near_to((owner >= 0) & ~mine, 1.0)
        for patch in patches(thorn):
            if patch.sum() >= 1.5 * RES * RES:
                out[patch] = -1
    return out


def share_line(parts, owner, line, reach):
    """Di chi e' ogni pixel di contorno. Una riga e' di chi ha la pelle li' accanto; se sta in mezzo a due
    pezzi (la pelle dell'uno da una parte, quella dell'altro dall'altra) e' di quello davanti, tutta quanta
    e' grossa. L'inizio della riga di quello dietro, che arriva di fianco, resta a quello dietro: se la
    prendesse chi sta davanti, muovendosi si porterebbe via una spina nera.
    Torna chi possiede cosa e quanto e' grossa di solito una riga (pixel dei pezzi)."""
    owner = owner.copy()
    ys, xs = np.nonzero(line)
    if not len(ys):
        return owner, 0.0
    box = np.s_[max(ys.min() - 40, 0):ys.max() + 41, max(xs.min() - 40, 0):xs.max() + 41]
    here, mine = line[box].copy(), owner[box]
    wide = np.minimum(thickness(here, reach * RES), reach * RES)
    usual = float(np.median(wide[here]))
    # La pelle vera: quella larga. Il filo sfumato lungo una riga o sul bordo del ritaglio va con la riga.
    who, skins = [], []
    for k in range(len(parts)):
        skin = (mine == k) & ~line[box]
        if parts[k].keeps or not skin.any():
            continue
        solid = spread(~spread(~skin, 2.0), 2.4) & skin
        if solid.any():
            here |= skin & ~solid & spread(line[box], 3.0)
            who.append(k)
            skins.append(solid)
    if not who:
        return owner, usual
    at = [[side[here] for side in nearest(skin)] for skin in skins]
    room = np.minimum(np.maximum(wide[here], usual), usual * 2.0) + 0.5 * RES
    far, down, right = (np.stack([a[n] for a in at]) for n in (2, 0, 1))
    won = far.argmin(0)
    pick = np.arange(far.shape[1])
    for j in range(len(who)):
        across = down[j] * down[won, pick] + right[j] * right[won, pick] < -0.45 * far[j] * far[won, pick]
        won = np.where((j > won) & (far[j] <= room) & across, j, won)
    mine[here] = np.array(who)[won]
    owner[box] = mine
    return owner, usual


def fade_out(mine, skin, front):
    """Il filo sfumato fra la pelle di un pezzo e quello che ha davanti (la sua riga, o il giallo di un lampo): quando
    l'altro se ne va resterebbe una traccia sottile. Prende il colore della pelle pulita piu' vicina."""
    edge = skin & near_to(front, 1.7)
    clean = skin & ~near_to(front, 1.7)
    if not edge.any() or not clean.any():
        return
    dy, dx, off = nearest(clean)
    ys, xs = np.nonzero(edge & (off < 5 * RES))
    fresh = mine[ys + dy[ys, xs], xs + dx[ys, xs], :3]
    other = np.abs(mine[ys, xs, :3] - fresh).max(-1) > 0.08
    mine[ys[other], xs[other], :3] = fresh[other]


def rub_out(mine, back, own, front, ink, usual):
    """Le scaglie di riga rimaste a un pezzo proprio lungo il taglio: con la parte nascosta di fianco finirebbero in
    mezzo alla sua pelle, e si vedrebbero appena quello davanti si sposta. Diventano pelle."""
    body = (mine[..., 3] > 0.5) | (back[..., 3] > 0.5)
    skin = (mine[..., 3] > 0.5) & ~ink
    flakes = creep(spread(front, 1.0), own, 4) & own & ~spread(~body, usual * 1.3)
    if not flakes.any() or not skin.any():
        return
    dy, dx, off = nearest(skin)
    ys, xs = np.nonzero(flakes & (off < 6 * RES))
    mine[ys, xs, :3] = mine[ys + dy[ys, xs], xs + dx[ys, xs], :3]


def hairlines(image, front, own, ink):
    """I fili scuri, piu' sottili di una riga, rimasti in mezzo alla pelle di un pezzo proprio lungo il taglio."""
    body = image[..., 3] > 0.5
    band = spread(front, 5.0) & spread(own, 5.0) & body & ~spread(~body, 4.0)
    if not band.any():
        return band
    light = image[..., :3].max(-1)
    dark = body & (light < 0.62 * mean_around(light, body & ~ink & ~spread(~body, 4.0), 5 * RES))
    return band & dark & ~spread(~spread(~dark, 3.0), 3.4)


def repaint(image, spots):
    """Ridipinge dei punti col colore pulito piu' vicino."""
    if spots.any():
        dy, dx, _ = nearest((image[..., 3] > 0.5) & ~spread(spots, 1.0))
        ys, xs = np.nonzero(spots)
        image[ys, xs, :3] = image[ys + dy[ys, xs], xs + dx[ys, xs], :3]
    return image


def complete(part, mine, ink, room):
    """La parte nascosta di un pezzo, dentro room (dove qualcosa lo copre)."""
    side = int(RES * (part.block or 1.0))
    n = SIDE // side
    big = lambda grid: np.repeat(np.repeat(grid, side, 0), side, 1)
    small = lambda image: image[:n * side, :n * side].reshape(n, side, n, side, *image.shape[2:]).mean((1, 3))
    mask = mine[..., 3] > 0.5
    have, open_ = small(mask.astype(np.float32)), small(room.astype(np.float32)) > 0.02
    drawn = part.painted()
    extra = small(drawn[..., 3]) > 0.5
    want = extra.copy()
    for shape in part.shapes:
        want |= small(poly_mask(shape)) > 0.5
    if have.max() > 0 and part.grow > 0:
        # Solo oltre i tagli: dove il pezzo ha gia' il suo contorno e' finito davvero.
        cuts = (small((mask & ~ink).astype(np.float32)) > 0.3) & spread(open_, 1.0)
        want |= spread(cuts, part.grow * RES / side)
    want &= open_
    # Via le punte sottili: resta solo cio' che e' largo almeno quanto un contorno.
    # Prima si chiudono le fessure, se no ci nascerebbe dentro un contorno.
    full = want | (have > 0.5)
    full |= ~spread(~spread(full, 2.3), 2.3) & open_
    core = ~spread(~full, 1.5)
    want = full & open_ & spread(core, 2.3)
    if not want.any():
        return np.zeros_like(mine)
    color = np.zeros((n, n, 3), np.float32)
    # I colori: ogni quadretto nuovo e' lo specchio di uno vero, oltre il taglio piu' vicino.
    good = mask & ~ink
    if part.like is not None:
        good &= part.like(mine[..., :3])
    weight = small(good.astype(np.float32))
    known = weight > 0.3
    if known.any():
        tone = small(mine[..., :3] * good[..., None]) / np.maximum(weight, 1e-6)[..., None]
        ky, kx = np.nonzero(known)
        for y, x in zip(*np.nonzero(want & ~extra)):
            far = (ky - y) ** 2 + (kx - x) ** 2
            at = far.argmin()
            my, mx = 2 * ky[at] - y, 2 * kx[at] - x
            real = 0 <= my < n and 0 <= mx < n and known[my, mx]
            color[y, x] = (tone[my, mx] if real else tone[ky[at], kx[at]]) * part.shade ** min(np.sqrt(far[at]) * side / RES / 10.0, 2.0)
    if extra.any():
        color[extra] = small(drawn[..., :3] * drawn[..., 3:])[extra] / small(drawn[..., 3])[extra][:, None]
    # Il contorno, dove il pezzo finisce davvero.
    if part.outlined:
        rim = want & spread(~want & (have < 0.05), part.line * RES / side)
        color[rim] = np.array(part.ink) / 255.0
    out = np.zeros_like(mine)
    out[:n * side, :n * side, :3] = big(color)
    out[:n * side, :n * side, 3] = big(want.astype(np.float32))
    out[..., 3] *= room
    return out


def smooth_shape(points, count=10):
    """Una forma chiusa coi bordi tondi, che passa dai punti."""
    ring = list(points)
    return curve(ring + ring[:3], count)[count:(len(ring) + 1) * count + 1]


def moved(img, dx, dy, tint=(1.0, 1.0, 1.0)):
    """Una copia del disegno, spostata (pixel dello sprite) e scurita."""
    out = np.zeros_like(img)
    dx, dy = int(round(dx * RES)), int(round(dy * RES))
    a = img[max(-dy, 0):SIDE - max(dy, 0), max(-dx, 0):SIDE - max(dx, 0)]
    out[max(dy, 0):SIDE + min(dy, 0), max(dx, 0):SIDE + min(dx, 0)] = a
    out[..., :3] *= np.array(tint)
    return out


def cut(img, points):
    """Solo il pezzo del disegno dentro una forma."""
    out = img.copy()
    out[..., 3] *= poly_mask(points) > 0.5
    return out


def rotated(img, center, degrees):
    """Il disegno girato attorno a un punto (antiorario): per rifare un pezzo nascosto con pezzi veri."""
    pic = Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8))
    pic = pic.rotate(degrees, Image.NEAREST, center=(center[0] * RES, center[1] * RES))
    return np.asarray(pic, dtype=np.float32) / 255.0


def around(img, center, ring, covered, turns=(180, 150, -150, 120, -120, 90, -90, 60, -60, 30, -30)):
    """Una cosa tonda (una ruota di fiamme, un ventaglio) intera anche dov'e' coperta: li' si mettono i suoi stessi pezzi, presi
    piu' avanti lungo il giro. ring = dove si vede lei, covered = dove le sta davanti qualcos'altro."""
    x, y = grid()
    out = img.copy()
    out[..., 3] *= ring
    left = covered & ~ring
    for turn in turns:
        a = np.deg2rad(turn)
        dx, dy = x - center[0], y - center[1]
        sx = np.round((center[0] + dx * np.cos(a) - dy * np.sin(a)) * RES).astype(int)
        sy = np.round((center[1] + dx * np.sin(a) + dy * np.cos(a)) * RES).astype(int)
        inside = (sx >= 0) & (sy >= 0) & (sx < SIDE) & (sy < SIDE)
        sx, sy = np.clip(sx, 0, SIDE - 1), np.clip(sy, 0, SIDE - 1)
        good = left & (~inside | ~covered[sy, sx])
        out[good] = img[sy, sx][good]
        out[..., 3][good] *= (ring[sy, sx] & inside)[good]
        left &= ~good
    return out


def curve(points, steps=8):
    """Una linea morbida che passa per i punti."""
    p = [np.array(q, float) for q in points]
    p = [2 * p[0] - p[1]] + p + [2 * p[-1] - p[-2]]
    out = []
    for i in range(1, len(p) - 2):
        for k in range(steps):
            t = k / steps
            a, b, c, d = p[i - 1:i + 3]
            out.append(tuple(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)))
    return out + [tuple(p[-2])]


def bleed(img, rounds=8):
    """Fuori dal bordo si ripete il colore del bordo: senza, ai tagli si vedrebbe un filo scuro."""
    rgb, known = img[..., :3].copy(), img[..., 3] > 0.4
    for _ in range(rounds):
        total, count = np.zeros_like(rgb), np.zeros(known.shape, np.float32)
        for sy, sx in ((0, 1), (0, -1), (1, 0), (-1, 0), (1, 1), (1, -1), (-1, 1), (-1, -1)):
            k = np.roll(known, (sy, sx), (0, 1))
            total += np.roll(rgb, (sy, sx), (0, 1)) * k[..., None]
            count += k
        new = ~known & (count > 0)
        rgb[new] = total[new] / count[new][:, None]
        known |= new
    return np.concatenate([rgb, img[..., 3:4]], -1)


def box_of(img):
    """Quanto occupa un pezzo, in pixel dello sprite."""
    ys, xs = np.nonzero(img[..., 3] > 0.05)
    return (max(xs.min() // RES - 1, 0), max(ys.min() // RES - 1, 0), min(xs.max() // RES + 2, SIZE), min(ys.max() // RES + 2, SIZE))


def segment_distance(p, a, b):
    a, b = np.array(a, float), np.array(b, float)
    ab = b - a
    t = np.clip(((p - a) @ ab) / max(ab @ ab, 1e-6), 0, 1)
    return np.linalg.norm(p - (a + t[:, None] * ab), axis=1)


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


class Weights:
    """Quanto ogni punto di un pezzo segue ogni osso."""

    def __init__(self, bones, points):
        self.index = {b[0]: i for i, b in enumerate(bones)}
        self.bones, self.p = bones, points
        self.x, self.y = points[:, 0], points[:, 1]
        self.w = np.zeros((len(points), len(bones)))

    def put(self, bone, value):
        self.w[:, self.index[bone]] = value
        return self

    def add(self, bone, value):
        self.w[:, self.index[bone]] += value
        return self

    def chain(self, names, power=3.0, share=1.0):
        """Ossa in fila: ogni punto segue quelle piu' vicine."""
        near = np.stack([1.0 / (segment_distance(self.p, *self.bones[self.index[n]][2:4]) + 2.0) ** power for n in names], 1)
        near /= near.sum(1, keepdims=True)
        for k, n in enumerate(names):
            self.w[:, self.index[n]] += near[:, k] * share
        return self

    def leg(self, names, solid_from=-6.0, solid_to=2.0):
        """Coscia e gamba si sfumano, il piede resta rigido (se no le dita si sciolgono)."""
        foot = self.bones[self.index[names[2]]]
        solid = step(foot[2][1] + solid_from, foot[2][1] + solid_to, self.y)
        self.chain(names[:2], 5.0, 1.0 - solid)
        return self.add(names[2], solid)

    def done(self):
        total = self.w.sum(1, keepdims=True)
        assert (total > 0).all(), "un punto non segue nessun osso"
        return self.w / total


def plug(image):
    """Chiude i forellini di un pezzo: dove il disegno vero incontra la parte rifatta sotto resta ogni tanto qualche
    pixel vuoto, che in movimento lampeggia. Solo i buchi chiusi e minuscoli: gli spazi fra due rami restano."""
    empty = image[..., 3] < 0.4
    wide = ~spread(~empty, 2.0)
    wide[[0, -1]], wide[:, [0, -1]] = empty[[0, -1]], empty[:, [0, -1]]
    seen, filled = set(), 0
    for spot in zip(*np.nonzero(empty & ~creep(wide, empty, 6))):
        if spot in seen:
            continue
        hole, more = {spot}, [spot]
        while more and len(hole) <= PIN:
            y, x = more.pop()
            for near in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
                if empty[near] and near not in hole:
                    hole.add(near)
                    more.append(near)
        seen |= hole
        if len(hole) > PIN:
            continue
        for y, x in hole:
            ys, xs = np.nonzero(image[y - 6:y + 7, x - 6:x + 7, 3] > 0.9)
            if len(ys):
                best = int(np.argmin((ys - 6) ** 2 + (xs - 6) ** 2))
                image[y, x] = [*image[y - 6 + ys[best], x - 6 + xs[best], :3], 1.0]
                filled += 1
    return filled


def check_knees(recipe, most=6.0):
    """Da fermo il gioco deve rimettere gomiti e ginocchia dove li ha il disegno: col segno sbagliato in LEGS la gamba piega dall'altra parte."""
    at = {b[0]: np.array([b[2][0], 256.0 - b[2][1]]) for b in recipe.BONES}
    for upper, lower, paw, way in getattr(recipe, "LEGS", []):
        hip, knee, end = at[upper], at[lower], at[paw]
        a, b, far = np.hypot(*(knee - hip)), np.hypot(*(end - knee)), np.hypot(*(end - hip))
        bend = np.arccos(np.clip((a * a + far * far - b * b) / (2 * a * far), -1, 1))
        turn = np.arctan2(end[1] - hip[1], end[0] - hip[0]) - bend * way
        off = np.hypot(*(hip + a * np.array([np.cos(turn), np.sin(turn)]) - knee))
        if off > most:
            raise SystemExit(f"{recipe.NAME}: da fermo il ginocchio di {upper} finirebbe a {off:.0f} pixel dal disegno: in LEGS il suo segno va girato")


def bake(recipe, preview=None):
    check_knees(recipe)
    src = load_source(recipe.PICTURE)
    parts = recipe.build_parts(src)
    images, alone = assemble(parts, src, getattr(recipe, "INK_MAX", INK_MAX), getattr(recipe, "INK_REACH", INK_REACH), getattr(recipe, "SPUR", 0.0), getattr(recipe, "TIDY", False))
    if getattr(recipe, "CRUMBS", 0):
        for image in images:
            kept = np.zeros(image.shape[:2], bool)
            for patch in patches(image[..., 3] > 0.05):
                if patch.sum() >= recipe.CRUMBS * RES * RES:
                    kept |= patch
            image[..., 3] *= near_to(kept, 1.5)
    plugged = sum(plug(image) for image in images)
    images = [bleed(i) for i in images]
    boxes = [box_of(i) for i in images]
    # I pezzi in fila nell'atlante, dal piu' alto.
    x, y, row, places = PAD, PAD, 0, {}
    for k in sorted(range(len(parts)), key=lambda k: boxes[k][1] - boxes[k][3]):
        wide, tall = (boxes[k][2] - boxes[k][0]) * RES, (boxes[k][3] - boxes[k][1]) * RES
        if x + wide + PAD > ATLAS_WIDE:
            x, y, row = PAD, y + row + PAD, 0
        places[k] = (x, y)
        x += wide + PAD
        row = max(row, tall)
    high = (y + row + PAD + 3) // 4 * 4
    atlas = np.zeros((high, ATLAS_WIDE, 4), np.float32)
    for k, (ax, ay) in places.items():
        x0, y0, x1, y1 = [v * RES for v in boxes[k]]
        atlas[ay:ay + y1 - y0, ax:ax + x1 - x0] = images[k][y0:y1, x0:x1]
    target = ROOT / f"art/rig/{recipe.NAME}.png"
    target.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray((np.clip(atlas, 0, 1) * 255 + 0.5).astype(np.uint8)).save(target)

    verts, uvs, bone_ids, bone_ws, tris = [], [], [], [], []
    for k, part in enumerate(parts):
        x0, y0, x1, y1 = boxes[k]
        xs = np.unique(np.append(np.arange(x0, x1, CELL), x1))
        ys = np.unique(np.append(np.arange(y0, y1, CELL), y1))
        ids, cells = {}, []
        for i in range(len(xs) - 1):
            for j in range(len(ys) - 1):
                if images[k][ys[j] * RES:ys[j + 1] * RES, xs[i] * RES:xs[i + 1] * RES, 3].max() > 0.05:
                    cells.append((i, j))
        for i, j in cells:
            for c in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)):
                ids.setdefault(c, len(ids))
        pts = np.array([(xs[c[0]], ys[c[1]]) for c in ids], float)
        base = len(verts) // 3
        weights = Weights(recipe.BONES, pts)
        if len(part.bones) == 1:
            weights.put(part.bones[0], 1.0)
        else:
            recipe.weigh(part, weights)
        ax, ay = places[k]
        for q, row_w in zip(pts, weights.done()):
            verts += [q[0], q[1], float(k)]
            uvs += [((q[0] - x0) * RES + ax) / ATLAS_WIDE, ((q[1] - y0) * RES + ay) / high]
            best = np.argsort(-row_w)[:4]
            ww = row_w[best] / row_w[best].sum()
            bone_ids += [int(b) for b in best]
            bone_ws += [float(v) for v in ww]
        for i, j in cells:
            a, b, c, d = (base + ids[q] for q in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)))
            tris += [a, b, c, a, c, d]
    write(recipe, verts, uvs, bone_ids, bone_ws, tris)
    diff = compare(src, parts, images, preview, recipe.NAME)
    print(f"{recipe.NAME}: {len(parts)} pezzi, {len(recipe.BONES)} ossa, {len(verts) // 3} punti, {len(tris) // 3} triangoli, "
          f"atlante {ATLAS_WIDE}x{high}; da fermo cambia lo {diff * 100:.2f}% della figura (pixel senza pezzo: {alone}, forellini chiusi: {plugged})")


def hidden(name):
    """Pezzi che da fermi non si vedono (palpebre, disegni di ricambio)."""
    return name.startswith(("lid", "show"))


def compare(src, parts, images, folder, name):
    """Ricompone i pezzi da fermi: quanto si scostano dal disegno intero (parte della figura)."""
    total = np.zeros_like(images[0])
    for part, im in zip(parts, images):
        if not hidden(part.name):
            top = im.copy()
            top[..., 3] = top[..., 3] > 0.5
            total = over(total, top)
    bg = np.ones_like(total) * np.array([0.35, 0.5, 0.35, 1])
    diff = np.abs(over(bg, total) - over(bg, src))[..., :3].max(-1)
    if folder is not None:
        cols, cell = 6, 330
        sheet = Image.new("RGBA", (cols * cell, -(-len(parts) // cols) * (cell + 16)), (90, 130, 90, 255))
        for k, im in enumerate(images):
            pic = Image.fromarray((np.clip(im, 0, 1) * 255).astype(np.uint8)).resize((cell - 6, cell - 6), Image.BILINEAR)
            sheet.alpha_composite(pic, ((k % cols) * cell, (k // cols) * (cell + 16) + 14))
            ImageDraw.Draw(sheet).text(((k % cols) * cell + 5, (k // cols) * (cell + 16)), parts[k].name)
        sheet.convert("RGB").save(Path(folder) / f"pezzi_{name}.png")
        pair = np.concatenate([over(bg, total)[..., :3], np.repeat(diff[..., None], 3, -1)], 1)
        Image.fromarray((np.clip(pair, 0, 1) * 255).astype(np.uint8)).save(Path(folder) / f"ricomposto_{name}.png")
    return float((diff > 0.2).sum() / (src[..., 3] > 0.5).sum())


def nums(values, digits=4):
    return ", ".join(f"{v:.{digits}f}".rstrip("0").rstrip(".") if isinstance(v, float) else str(v) for v in values)


# Un effetto dipinto grande (un'onda, una fiammata) sta "sopra" al corpo nel foglio, e il filo di luce del duello, che si legge dal disegno
# intero dove un pezzo sta da fermo, gliene porterebbe addosso l'orlo in tanti schizzi. La ricetta elenca le sue ossa in ASIDE e i loro
# punti, da fermi, stanno di lato fuori dal foglio. Quelle ossa vanno scritte gia' spostate: aside_bones.
ASIDE_BY = (-400.0, -50.0)


def aside_bones(places, parent="body"):
    """Le ossa degli effetti messi da parte: places = {nome: dove sta il perno nel foglio dipinto}."""
    return [(name, parent, (x + ASIDE_BY[0], y + ASIDE_BY[1]), (x + ASIDE_BY[0], y + ASIDE_BY[1] - 10)) for name, (x, y) in places.items()]


def write(recipe, verts, uvs, bone_ids, bone_ws, tris):
    aside = getattr(recipe, "ASIDE", ())
    if aside:
        mine = [b[0] in aside for b in recipe.BONES]
        verts = [v + (ASIDE_BY[k % 3] if k % 3 < 2 and mine[bone_ids[4 * (k // 3)]] else 0.0) for k, v in enumerate(verts)]
    index = {b[0]: i for i, b in enumerate(recipe.BONES)}
    # Chi e' disegnato rivolto a destra: ossa e punti allo specchio, cosi' "avanti" vale come per tutti.
    flipped = getattr(recipe, "FLIPPED", False)
    side = lambda x: SIZE - x if flipped else x
    verts = [side(v) if k % 3 == 0 else v for k, v in enumerate(verts)]
    # Le tracce delle ossa che questo mostro non ha non servono.
    known = lambda track: track.split(".")[0] in index or track.split(".")[0] + "3" in index
    names = ", ".join(f'"{b[0]}"' for b in recipe.BONES)
    lines = ['[gd_resource type="Resource" script_class="RigData" format=3]', "",
             '[ext_resource type="Script" path="res://scripts/resources/rig_data.gd" id="1"]',
             f'[ext_resource type="Texture2D" path="res://art/rig/{recipe.NAME}.png" id="2"]', "", "[resource]",
             'script = ExtResource("1")', 'atlas = ExtResource("2")', f"picture_size = {float(SIZE)}",
             f"bone_names = PackedStringArray({names})",
             f"bone_parents = PackedInt32Array({nums([index[b[1]] if b[1] else -1 for b in recipe.BONES])})",
             f"bone_pivots = PackedVector2Array({nums([float(v) for b in recipe.BONES for p in b[2:4] for v in (side(p[0]), p[1])])})",
             f"legs = PackedInt32Array({nums([v for a, b, c, way in recipe.LEGS for v in (index[a], index[b], index[c], way)])})",
             f"loose = PackedFloat32Array({nums([float(v) for b in recipe.LOOSE for v in (index[b[0]], *b[1:])])})",
             f"points = PackedVector3Array({nums([float(v) for v in verts], 2)})", f"uvs = PackedVector2Array({nums(uvs, 5)})",
             f"point_bones = PackedInt32Array({nums(bone_ids)})", f"point_weights = PackedFloat32Array({nums(bone_ws)})",
             f"triangles = PackedInt32Array({nums(tris)})"]
    text = []
    for name, clip in recipe.clips().items():
        tracks = ", ".join(f'"{t}": PackedFloat32Array({nums([float(v) for v in values], 3)})' for t, values in clip["tracks"].items() if known(t))
        extra = f'"beats": PackedFloat32Array({nums([float(v) for v in clip["beats"]], 3)}), ' if "beats" in clip else ""
        if "slow" in clip:      # (secondi, ossa): negli umori quelle arrivano piu' piano, come una coda che si avvolge
            extra += f'"slow": [{clip["slow"][0]}, [{", ".join(chr(34) + n + chr(34) for n in clip["slow"][1])}]], '
        text.append(f'"{name}": {{"seconds": {clip["seconds"]}, "loop": {str(clip["loop"]).lower()}, "stride": {float(clip.get("stride", 0.0)):.2f}, {extra}"tracks": {{{tracks}}}}}')
    lines.append("roles = {" + ", ".join(f'"{role}": "{name}"' for role, name in recipe.ROLES.items()) + "}")
    if flipped:
        lines.append("flipped = true")
    lines.append(f"floats = {str(getattr(recipe, 'FLOATS', False)).lower()}")
    lines.append("clips = {" + ",\n".join(text) + "}")
    target = ROOT / f"data/rig/{recipe.NAME}.tres"
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_text("\n".join(lines) + "\n")
