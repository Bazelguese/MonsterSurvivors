"""Gli oggetti disegnati del forno delle mappe (tools/map_bake.py), buoni per ogni mappa.

Ciuffi secchi, rami, sterpi, ossa: cose basse ai piedi delle creature. Si
disegnano come le creature (docs/STYLE_BIBLE.md, R1 e R2): contorno quasi nero e
continuo, righe interne piu' sottili, tre toni netti per colore, luce dall'alto a
sinistra, nessuna sfumatura. Qui ci sono il foglio da disegno (Canvas), le forme
(nastri, ovali, lame), un disegnatore per tipo di oggetto e chi li sparge sulla
mappa. Quali oggetti, coi loro numeri e colori, e dove stanno, lo dice la ricetta.

Le misure sono in unita' di gioco: x dal centro dell'oggetto, y da terra.
"""

import math
from dataclasses import dataclass

import numpy as np
from PIL import Image, ImageDraw

from map_core import inside_polygon, polyline_distance, the_only, walk_polyline

# La luce viene dall'alto a sinistra: verso dove guardano i bordi che la prendono.
LIGHT_FROM = (-0.7071, 0.7071)
SHADE, BASE, LIGHT = 0, 1, 2  # i tre toni di un colore, nell'ordine in cui si scrivono
SOLID = 128  # un pixel fa parte del disegno da questa opacita' in su (su 255)


# ---------------------------------------------------------------------------
# Le forme: elenchi di punti (x, y)


def curve(start, control, end, count=14):
    """Una curva morbida da `start` a `end`, tirata verso `control`."""
    t = np.linspace(0.0, 1.0, count)[:, None]
    points = ((1 - t) ** 2 * np.array(start) + 2 * (1 - t) * t * np.array(control)
              + t**2 * np.array(end))
    return [tuple(point) for point in points]


def curve3(start, first, second, end, count=18):
    """Come curve(), con due punti che la tirano."""
    t = np.linspace(0.0, 1.0, count)[:, None]
    points = ((1 - t) ** 3 * np.array(start) + 3 * (1 - t) ** 2 * t * np.array(first)
              + 3 * (1 - t) * t**2 * np.array(second) + t**3 * np.array(end))
    return [tuple(point) for point in points]


def ribbon(spine, widths):
    """Un nastro lungo la linea `spine`, largo `widths` (un numero per punto, o
    una funzione di quanto si e' avanti, da 0 a 1). Dove e' largo zero finisce a punta."""
    line = np.array(spine, dtype=float)
    if callable(widths):
        steps = np.hypot(*np.diff(line, axis=0).T)
        along = np.append(0.0, np.cumsum(steps)) / max(steps.sum(), 1e-9)
        widths = [widths(min(float(t), 1.0)) for t in along]
    widths = np.broadcast_to(np.asarray(widths, dtype=float), (len(line),))
    ahead = np.gradient(line, axis=0)
    ahead /= np.maximum(np.hypot(ahead[:, 0], ahead[:, 1]), 1e-9)[:, None]
    aside = np.column_stack((-ahead[:, 1], ahead[:, 0])) * (widths[:, None] / 2)
    return [tuple(point) for point in np.vstack((line + aside, (line - aside)[::-1]))]


def oval(center, radius, turn=0.0, count=36, part=(0.0, 360.0)):
    """Un ovale di raggi `radius` (x, y), girato di `turn` gradi; con `part` solo
    l'arco fra due angoli (0 = destra, 90 = su)."""
    angles = np.radians(np.linspace(part[0], part[1], count, endpoint=part[1] - part[0] < 360))
    x, y = radius[0] * np.cos(angles), radius[1] * np.sin(angles)
    cos, sin = math.cos(math.radians(turn)), math.sin(math.radians(turn))
    return [(center[0] + px * cos - py * sin, center[1] + px * sin + py * cos)
            for px, py in zip(x, y)]


def above_ground(shape):
    """La forma tagliata all'altezza del terreno: quel che starebbe sotto non c'e'."""
    kept = []
    for (ax, ay), (bx, by) in zip(shape, shape[1:] + shape[:1]):
        if ay >= 0:
            kept.append((ax, ay))
        if (ay >= 0) != (by >= 0):
            kept.append((ax + (bx - ax) * ay / (ay - by), 0.0))
    return kept


def toward(start, degrees, length):
    """Il punto a `length` da `start`, andando a `degrees` dalla verticale (+ = destra)."""
    lean = math.radians(degrees)
    return (start[0] + length * math.sin(lean), start[1] + length * math.cos(lean))


def blade(root, degrees, length, width, arch=0.5, droop=0.0, blunt=0.0):
    """Una lama (un filo d'erba, una foglia stretta): parte da `root` quasi dritta e
    piega fino a `degrees` dalla verticale, lunga `length`, larga `width` alla base e a
    punta in cima (`blunt`: quanta larghezza le resta). `arch` (0-1) e' quanto resta
    dritta prima di piegare; `droop` di quanto la punta ricade, in parti della lunghezza."""
    tip = toward(root, degrees, length)
    tip = (tip[0], tip[1] - droop * length)
    control = toward(root, degrees * (1.0 - arch), length * 0.55)
    return ribbon(curve(root, control, tip), lambda t: width * (blunt + (1 - blunt) * (1 - t) ** 0.75))


# ---------------------------------------------------------------------------
# Il foglio da disegno


class Canvas:
    """Un foglio per un oggetto. Si disegna `oversample` volte piu' grande del vero e
    alla fine si riduce: bordi lisci, niente scalette. Ogni pezzo che si aggiunge
    copre quelli di prima; dove li copre lascia attorno a se' una riga a inchiostro
    sottile, e tutto l'oggetto, alla fine, ha attorno il contorno spesso."""

    def __init__(self, box, pixels_per_unit, oversample, outline, line, ink):
        self.oversample = oversample
        self.scale = pixels_per_unit * oversample
        self.outline, self.line, self.ink = outline, line, np.array(ink, dtype=float)
        # Attorno al disegno resta il posto per il contorno.
        self.pad = (math.ceil(outline * pixels_per_unit) + 1) * oversample
        self.middle = math.ceil(box[0] * pixels_per_unit / 2) * oversample + self.pad
        self.size = (2 * self.middle,
                     math.ceil(box[1] * pixels_per_unit) * oversample + 2 * self.pad)
        self.color = np.zeros((self.size[1], self.size[0], 3))
        self.solid = np.zeros((self.size[1], self.size[0]), dtype=bool)
        self.around = self.solid.copy()  # dove arriva il contorno
        self.last = self.solid.copy()  # l'ultimo pezzo aggiunto

    def _mask(self, shapes, grow=0.0):
        """Dove stanno le forme (ognuna un elenco di punti), allargate di `grow`."""
        image = Image.new("L", self.size, 0)
        draw = ImageDraw.Draw(image)
        reach = grow * self.scale
        for shape in shapes:
            spots = [(self.middle + x * self.scale, self.size[1] - self.pad - y * self.scale)
                     for x, y in above_ground(shape)]
            if len(spots) < 3:
                continue
            draw.polygon(spots, fill=255)
            if reach > 0:
                draw.line(spots + spots[:1], fill=255, width=round(2 * reach))
                for x, y in spots:  # angoli tondi
                    draw.ellipse((x - reach, y - reach, x + reach, y + reach), fill=255)
        return np.asarray(image) > 0

    def _shifted(self, mask, toward_light):
        """La stessa macchia, spostata di `toward_light` unita' verso la luce."""
        dx = round(LIGHT_FROM[0] * toward_light * self.scale)
        dy = round(-LIGHT_FROM[1] * toward_light * self.scale)
        moved = np.zeros_like(mask)
        rows, cols = mask.shape
        moved[max(dy, 0):rows + min(dy, 0), max(dx, 0):cols + min(dx, 0)] = \
            mask[max(-dy, 0):rows + min(-dy, 0), max(-dx, 0):cols + min(-dx, 0)]
        return moved

    def part(self, shapes, tones, tone=BASE, rim=None, line=True):
        """Aggiunge un pezzo fatto di una o piu' forme fuse insieme, del tono `tone`
        dei tre di `tones`. Con `rim` = (luce, ombra) prende anche gli altri due: una
        fascia larga cosi' (unita') lungo i bordi che guardano la luce, e una lungo
        quelli che le danno le spalle. Senza `line` si fonde coi pezzi di prima."""
        mask = self._mask(shapes)
        if line:
            self.color[self._mask(shapes, self.line) & self.solid] = self.ink
        self.color[mask] = tones[tone]
        if rim is not None:
            lit, dark = rim
            if lit > 0:
                self.color[mask & ~self._shifted(mask, -lit)] = tones[LIGHT]
            if dark > 0:
                self.color[mask & ~self._shifted(mask, dark)] = tones[SHADE]
        self.solid |= mask
        self.around |= self._mask(shapes, self.outline)
        self.last = mask

    def patch(self, shapes, color, grow=0.0):
        """Colora le forme, ma solo dentro l'ultimo pezzo aggiunto: una macchia
        d'ombra, un buco (col colore dell'inchiostro), una riga (con `grow`)."""
        self.color[self._mask(shapes, grow) & self.last] = color

    def finish(self):
        """Il disegno finito, ridotto alla grandezza vera: [righe, colonne, 4] fra 0
        e 255 (rosso, verde, blu, opacita'). Dove e' trasparente il colore e' quello
        dell'inchiostro: cosi' chi lo ingrandisce o lo riduce non trova mai un orlo chiaro."""
        cover = self.solid | self.around
        color = np.where(self.solid[..., None], self.color, self.ink)
        by = self.oversample
        blocks = (self.size[1] // by, by, self.size[0] // by, by)
        alpha = cover.reshape(blocks).mean(axis=(1, 3))
        color = (color * cover[..., None]).reshape(blocks + (3,)).mean(axis=(1, 3))
        color = np.where(alpha[..., None] > 0, color / np.maximum(alpha, 1e-9)[..., None], self.ink)
        return np.rint(np.dstack((color, alpha * 255.0))).astype(np.uint8)


# ---------------------------------------------------------------------------
# I disegnatori: uno per tipo di oggetto. Ognuno riceve il foglio, il caso (sempre lo
# stesso), i numeri della ricetta (`look`) e i colori (nome -> tre toni).


def draw_tuft(canvas, rng, look, colors):
    """Un ciuffo d'erba secca: lame a ventaglio su tre piani, dal fondo in ombra al
    davanti in luce. Con "lean" il vento lo piega tutto da una parte."""
    tones = colors[look["color"]]
    tall, spread, lean = look["tall"], look["spread"], look.get("lean", 0.0)
    root = look["root"]

    def fan(count, reach, long, wide, shift, jitter):
        """`count` lame aperte su `reach` parti del ventaglio, lunghe `long` parti."""
        blades = []
        for i in range(count):
            side = (i + 0.5) / count * 2 - 1 + shift / count  # da -1 (sinistra) a 1
            side = float(np.clip(side + rng.uniform(-jitter, jitter) / count, -1, 1))
            degrees = side * spread * reach + lean
            # Le lame di mezzo sono le piu' lunghe; quelle ai lati ricadono.
            length = tall * long * (1.0 - look["taper"] * side * side) * rng.uniform(0.9, 1.0)
            start = (side * root / 2, 0.0)
            blades.append(blade(start, degrees, length, wide * rng.uniform(0.85, 1.1),
                                arch=look["arch"], droop=look["droop"] * side * side))
        return blades

    back, middle, front = look["blades"]
    width = look["width"]
    canvas.part(fan(back, 1.0, 1.0, width, 0.0, 0.5), tones, SHADE)
    canvas.part(fan(middle, 0.82, 0.86, width * 1.05, 0.5, 0.4), tones, BASE)
    # Le lame in luce: poche, corte, dalla parte del sole.
    lit = fan(front, 0.55, 0.62, width * 0.95, -0.6, 0.3)
    canvas.part(lit, tones, LIGHT)
    # Il piede: un ciuffetto basso che nasconde dove le lame si incontrano.
    foot = [blade((side * root * 0.55, 0.0), side * 70 + lean * 0.3, tall * look["foot"],
                  width * 1.15, arch=0.3) for side in (-1.0, -0.35, 0.4, 1.0)]
    canvas.part(foot, tones, BASE)


def draw_stalks(canvas, rng, look, colors):
    """Steli secchi con la spiga in cima, e qualche lama al piede."""
    stem, head = colors[look["color"]], colors[look["head_color"]]
    tall, count = look["tall"], look["stalks"]
    order = rng.permutation(count)
    for place in order:
        side = (place + 0.5) / count * 2 - 1
        degrees = side * look["spread"] + rng.uniform(-4, 4)
        length = tall * (1.0 - look["taper"] * abs(side)) * rng.uniform(0.82, 1.0)
        root = (side * look["root"] / 2, 0.0)
        tip = toward(root, degrees, length)
        spine = curve(root, toward(root, degrees * 0.3, length * 0.5), tip)
        canvas.part([ribbon(spine, look["width"])], stem, BASE if side < 0.2 else SHADE)
        # La spiga: una goccia allungata, girata come lo stelo dove finisce.
        ahead = np.array(spine[-1]) - np.array(spine[-3])
        lean = math.degrees(math.atan2(ahead[0], ahead[1]))
        center = toward(tip, lean, look["head"][1] * 0.5)
        canvas.part([oval(center, look["head"], -lean)], head, BASE, rim=look["head_rim"])
    foot = [blade((side * look["root"] * 0.6, 0.0), side * 62, tall * look["foot"], look["width"] * 1.9,
                  arch=0.3) for side in (-1.0, -0.3, 0.45, 1.0)]
    canvas.part(foot, stem, BASE)
    canvas.part([foot[1]], stem, LIGHT, line=False)


def draw_brush(canvas, rng, look, colors):
    """Uno sterpo: rami nudi che si aprono da un piede solo, coi rametti spezzati."""
    tones = colors[look["color"]]
    tall, width = look["tall"], look["width"]

    def stem(degrees, length, thick, twigs):
        """Un ramo che parte dal piede, e i suoi rametti: le forme."""
        root = (math.sin(math.radians(degrees)) * look["root"] / 2, 0.0)
        bend = degrees + rng.uniform(-14, 14)
        knee = toward(root, degrees * 0.7, length * 0.5)
        tip = toward(knee, bend, length * 0.55)
        shapes = [ribbon([root, knee, tip], [thick, thick * 0.72, thick * 0.38])]
        for twig in range(twigs):
            start = np.array(root) + (np.array(knee) - root) * rng.uniform(0.55, 0.95) if twig == 0 \
                else np.array(knee) + (np.array(tip) - knee) * rng.uniform(0.2, 0.6)
            aside = (1 if (twig + (degrees > 0)) % 2 else -1) * rng.uniform(34, 58)
            end = toward(start, bend + aside, length * rng.uniform(0.24, 0.36))
            shapes.append(ribbon([tuple(start), end], [thick * 0.6, thick * 0.34]))
        return shapes

    back, front = look["stems"]
    for layer, count, tone, long in ((0, back, SHADE, 1.0), (1, front, BASE, 0.84)):
        shapes, lit = [], []
        for i in range(count):
            side = (i + 0.5) / count * 2 - 1 + (0.5 / count if layer else 0.0)
            degrees = float(np.clip(side, -1, 1)) * look["spread"] + rng.uniform(-6, 6)
            length = tall * long * (1.0 - look["taper"] * side * side) * rng.uniform(0.9, 1.0)
            made = stem(degrees, length, width * rng.uniform(0.9, 1.1), 2)
            # Davanti, i rami girati verso il sole sono in luce.
            (lit if layer and degrees < -look["spread"] * 0.25 else shapes).extend(made)
        canvas.part(shapes, tones, tone)
        if lit:
            canvas.part(lit, tones, LIGHT)
    # Il piede: un nodo di legno da cui esce tutto.
    canvas.part([oval((0.0, 0.0), look["knot"], part=(0.0, 180.0))], tones, BASE,
                rim=(look["knot"][1] * 0.45, 0.0))


def draw_twig(canvas, rng, look, colors):
    """Un ramo caduto, steso a terra: il fusto, una forcella, un moncone, il taglio."""
    tones = colors[look["color"]]
    long, thick = look["long"], look["width"]
    left, right = -long / 2, long / 2
    lift = thick * 0.55
    spine = curve((left, lift), (0.0, lift + look["bow"]), (right, lift + look["rise"]), 16)
    shapes = [ribbon(spine, lambda t: thick * (1.0 - 0.6 * t))]
    for at, degrees, length, share in look["limbs"]:
        start = spine[round(at * (len(spine) - 1))]
        knee = toward(start, degrees, length * 0.6)
        tip = toward(knee, degrees + rng.uniform(-22, 22), length * 0.45)
        wide = thick * share * (1.0 - 0.5 * at)
        shapes.append(ribbon([start, knee, tip], [wide, wide * 0.8, wide * 0.5]))
    canvas.part(shapes, tones, BASE, rim=look["rim"])
    # Il taglio, dalla parte grossa: legno chiaro.
    canvas.part([oval((left, lift), (thick * 0.3, thick * 0.5), 12)], tones, LIGHT)


def draw_rosette(canvas, rng, look, colors):
    """Una rosetta di foglie a lancia (un'agave secca): le foglie basse ai lati, quelle
    dritte in mezzo, ognuna con la sua piega: meta' in luce e meta' no."""
    tones = colors[look["color"]]
    long, wide = look["long"], look["width"]

    def leaf(degrees, length):
        root = (math.sin(math.radians(degrees)) * look["root"] / 2, look["lift"])
        curl = look["curl"] * (degrees / 90.0)
        tip = toward(root, degrees, length)
        tip = (tip[0], tip[1] + abs(curl) * length)
        spine = curve(root, toward(root, degrees + curl * 40, length * 0.5), tip, 16)
        swell = lambda t: wide * (0.55 + 0.45 * math.sin(min(t / 0.38, 1.0) * math.pi / 2)) \
            * (1.0 if t < 0.38 else (1.0 - ((t - 0.38) / 0.62) ** 1.6))
        whole = ribbon(spine, swell)
        # La meta' che da' le spalle alla luce: quella di sotto, o di destra.
        half = len(whole) // 2
        under = whole[:half] + spine[::-1] if degrees < 0 else whole[half:] + spine
        return whole, under

    leaves = sorted(look["leaves"], key=lambda item: -abs(item[0]))
    for degrees, share in leaves:
        whole, under = leaf(degrees + rng.uniform(-4, 4), long * share)
        facing_light = degrees < 12
        canvas.part([whole], tones, LIGHT if facing_light else BASE)
        canvas.patch([under], tones[BASE if facing_light else SHADE])


def draw_bone(canvas, rng, look, colors):
    """Un osso lungo steso a terra, coi due capi a doppia testa; con "pair" ce n'e'
    un altro piu' piccolo dietro, di traverso."""
    tones = colors[look["color"]]

    def bone(center, degrees, length, thick, heads):
        lean = math.radians(degrees)
        ahead = np.array((math.cos(lean), math.sin(lean)))
        aside = np.array((-ahead[1], ahead[0]))
        ends = [np.array(center) - ahead * length / 2, np.array(center) + ahead * length / 2]
        shapes = [ribbon([tuple(ends[0]), tuple(center), tuple(ends[1])],
                         [thick * 1.15, thick * 0.82, thick * 1.1])]
        for end, out, size in ((ends[0], -1, heads[0]), (ends[1], 1, heads[1])):
            for which in (-1, 1):
                spot = end + ahead * out * size * 0.35 + aside * which * size * 0.62
                shapes.append(oval(tuple(spot), (size, size * 0.92), degrees))
        return shapes

    if "pair" in look:
        center, degrees, share = look["pair"]
        canvas.part(bone(center, degrees, look["long"] * share, look["width"] * 0.85,
                         [size * 0.85 for size in look["heads"]]), tones, BASE, rim=look["rim"])
    canvas.part(bone(look["center"], look["turn"], look["long"], look["width"], look["heads"]),
                tones, BASE, rim=look["rim"])


def draw_ribs(canvas, rng, look, colors):
    """Una fila di costole che escono da terra, curve tutte dalla stessa parte, e la
    spina a terra che le tiene insieme: quel che resta di una carcassa."""
    tones = colors[look["color"]]
    ribs = look["ribs"]
    first, last = ribs[0][0], ribs[-1][0]
    knobs = [oval((x, 0.0), look["knob"], part=(0.0, 180.0))
             for x in np.linspace(first - look["knob"][0], last + look["knob"][0], look["knobs"])]
    canvas.part(knobs, tones, SHADE)
    for x, tall in reversed(ribs):  # da destra: quelle di sinistra passano davanti
        bulge, reach = look["bulge"] * tall, look["reach"] * tall
        spine = curve3((x, 0.0), (x + bulge, tall * 0.5), (x + bulge * 0.6, tall * 1.08),
                       (x - reach, tall * 0.9), 22)
        canvas.part([ribbon(spine, lambda t: look["width"] * (1.0 - 0.78 * t ** 1.7))], tones,
                    BASE, rim=look["rim"])


def draw_skull(canvas, rng, look, colors):
    """Il teschio di un animale con le corna, di tre quarti, col muso a sinistra."""
    bone, horn = colors[look["color"]], colors[look["horn_color"]]
    size = look["size"]
    at = lambda x, y: (x * size, y * size)
    # Il corno lontano spunta da dietro la testa.
    far = curve(at(0.02, 0.62), at(-0.2, 0.98), at(-0.02, 1.12))
    canvas.part([ribbon(far, lambda t: 0.15 * size * (1 - t) ** 0.8)], horn, SHADE)
    # Testa e muso, un pezzo solo; i denti sono le tacche lungo il bordo di sotto.
    head = oval(at(0.2, 0.46), (0.36 * size, 0.3 * size), -8)
    jaw = [at(-0.1, 0.66), at(-0.42, 0.42), at(-0.68, 0.3), at(-0.72, 0.16), at(-0.64, 0.06)]
    for tooth in range(look["teeth"]):
        x = -0.6 + tooth * 0.115
        jaw += [at(x, 0.0), at(x + 0.07, 0.0), at(x + 0.085, 0.09)]
    jaw += [at(-0.06, 0.12), at(0.2, 0.2)]
    canvas.part([head, jaw], bone, BASE, rim=look["rim"])
    # L'ombra sotto lo zigomo, l'orbita e la narice.
    canvas.patch([[at(-0.5, 0.2), at(-0.2, 0.3), at(0.08, 0.3), at(0.3, 0.2), at(0.2, 0.05),
                   at(-0.5, 0.05)]], bone[SHADE])
    canvas.patch([oval(at(-0.03, 0.47), (0.125 * size, 0.115 * size), -12)], canvas.ink)
    canvas.patch([oval(at(-0.585, 0.24), (0.04 * size, 0.06 * size), -24)], canvas.ink)
    # Il corno vicino, davanti.
    near = curve(at(0.36, 0.6), at(0.86, 0.72), at(0.6, 1.2))
    canvas.part([ribbon(near, lambda t: 0.2 * size * (1 - t) ** 0.8)], horn, BASE,
                rim=look["horn_rim"])


DRAWERS = {"tuft": draw_tuft, "stalks": draw_stalks, "brush": draw_brush, "twig": draw_twig,
           "rosette": draw_rosette, "bone": draw_bone, "ribs": draw_ribs, "skull": draw_skull}


# ---------------------------------------------------------------------------
# Il foglio con tutti i disegni


@dataclass
class PropSheet:
    """Il foglio degli oggetti: caselle uguali, ogni disegno in basso al centro della sua."""

    image: np.ndarray  # [righe, colonne, 4] fra 0 e 255
    cells: tuple[int, int]  # colonne, righe
    tall: list[float]  # quanto e' alto ogni disegno, in unita'
    fill: list[float]  # e quanta parte dell'altezza della casella occupa


def hex_color(code):
    """Un colore scritto "#rrggbb" come tre numeri fra 0 e 255."""
    return tuple(int(code[at:at + 2], 16) for at in (1, 3, 5))


def draw_prop(kind, style, seed):
    """Il disegno di un oggetto della ricetta, ritagliato: [righe, colonne, 4], col
    centro dell'oggetto a meta' larghezza e l'ultima riga a terra."""
    colors = {name: [np.array(hex_color(code), dtype=float) for code in tones]
              for name, tones in style["colors"].items()}
    canvas = Canvas(kind["box"], style["pixels_per_unit"], style["oversample"], style["outline"],
                    style["line"], hex_color(style["ink"]))
    DRAWERS[kind["draw"]](canvas, np.random.default_rng(seed), kind, colors)
    drawing = canvas.finish()
    rows = np.nonzero((drawing[..., 3] >= SOLID).any(axis=1))[0]
    if rows.size == 0:
        raise SystemExit(f"Oggetti: il disegno \"{kind['name']}\" e' vuoto.")
    return drawing[rows[0]:rows[-1] + 1]


def draw_sheet(kinds, style, seed):
    """Disegna tutti gli oggetti della ricetta su un foglio a caselle (PropSheet)."""
    side_x, side_y = style["cell"]
    columns = style["columns"]
    rows = math.ceil(len(kinds) / columns)
    ink = hex_color(style["ink"])
    image = np.zeros((rows * side_y, columns * side_x, 4), dtype=np.uint8)
    image[..., :3] = ink
    tall, fill = [], []
    for number, kind in enumerate(kinds):
        drawing = draw_prop(kind, style, seed + number)
        high, wide = drawing.shape[:2]
        if wide > side_x or high > side_y:
            raise SystemExit(f"Oggetti: \"{kind['name']}\" ({wide}x{high} pixel) non sta nella "
                             f"casella ({side_x}x{side_y}).")
        left = (number % columns) * side_x + (side_x - wide) // 2
        bottom = (number // columns + 1) * side_y
        image[bottom - high:bottom, left:left + wide] = drawing
        tall.append(high / style["pixels_per_unit"])
        fill.append(high / side_y)
    empty = [0.0] * (columns * rows - len(kinds))  # le caselle rimaste vuote
    return PropSheet(image, (columns, rows), tall + empty, fill + empty)


# ---------------------------------------------------------------------------
# I posti


@dataclass
class PropLayout:
    """Dove stanno gli oggetti: i numeri, spiegati uno per uno nella ricetta."""

    seed: int
    scale: tuple[float, float]  # quanto e' grande ogni copia, in parti del suo disegno
    mirror: list[bool]  # quali disegni si possono specchiare
    low: float  # dentro il campo, piu' alti di cosi' no
    start_clear: float
    ford_clear: float
    water_clear: float
    rock_clear: float
    stone_clear: float
    border_clear: float
    spacing: float
    window: float
    most: int
    clump_every: float
    clump_jitter: float
    clump_radius: float
    bank: tuple[float, float]
    bank_every: tuple[float, float]
    foot: float
    habitats: dict  # nome -> (quante volte su uno c'e' una macchia, [(disegno, da, a)])
    sites: list  # (nome, (x, z), [(disegno, dx, dz, grandezza, specchiato)])
    tries: int


def fullest_window(spots, spot, side):
    """Quanti oggetti ha, al piu', un riquadro largo `side` che contiene `spot`,
    contando lui e quelli di `spots`."""
    near = [other for other in spots
            if abs(other[0] - spot[0]) <= side and abs(other[1] - spot[1]) <= side] + [spot]
    most = 0
    for left in {other[0] for other in near if other[0] <= spot[0]}:
        for top in {other[1] for other in near if other[1] <= spot[1]}:
            if left + side >= spot[0] and top + side >= spot[1]:
                most = max(most, sum(left <= x <= left + side and top <= z <= top + side
                                     for x, z in near))
    return most


def place_props(layout, tall, height, rect, cell, mask, obstacles, fords, ford_width, start,
                stones):
    """Dove sta ogni oggetto, secondo il progetto della ricetta (PropLayout): (x, z,
    disegno, altezza in unita', specchiato). `tall` e' l'altezza di ogni disegno;
    `stones` le rocce gia' posate: (x, z, raggio)."""
    rng = np.random.default_rng(layout.seed)
    border = the_only(obstacles, "border", "il bordo")
    water = the_only(obstacles, "water", "il torrente")
    rocks = [obstacle for obstacle in obstacles if obstacle.kind == "rock"]
    stones = np.array(stones, dtype=float).reshape(-1, 3)
    props = []

    def at_grid(table, x, z):
        row = int(np.clip(round((z - rect[1]) / cell), 0, table.shape[0] - 1))
        column = int(np.clip(round((x - rect[0]) / cell), 0, table.shape[1] - 1))
        return table[row, column]

    def from_water(x, z):
        return float(polyline_distance(x, z, water.points)) - water.radius

    def from_rock(x, z):
        return min((float(polyline_distance(x, z, rock.points)) - rock.radius for rock in rocks),
                   default=math.inf)

    def from_border(x, z):
        """Quanto manca alla linea dove ci si ferma (negativo: oltre)."""
        away = float(polyline_distance(x, z, border.points, True)) - border.radius
        return away if inside_polygon(np.array(x), np.array(z), border.points) else -away

    def free(x, z):
        """Vero se qui un oggetto sta bene: all'asciutto, fuori da rocce e sassi, lontano
        dalla partenza e dai guadi, dentro il campo."""
        return (from_border(x, z) >= layout.border_clear
                and from_water(x, z) >= layout.water_clear
                and at_grid(mask[..., 1], x, z) < 0.5
                and from_rock(x, z) >= layout.rock_clear
                and bool((np.hypot(stones[:, 0] - x, stones[:, 1] - z)
                          >= stones[:, 2] + layout.stone_clear).all())
                and math.dist((x, z), start) >= layout.start_clear
                and all(math.dist((x, z), ford) >= ford_width / 2 + layout.ford_clear
                        for ford in fords))

    def roomy(x, z):
        """Vero se qui non si pestano i piedi e il terreno resta sgombro."""
        spots = [(prop[0], prop[1]) for prop in props]
        return (all(math.dist((x, z), spot) >= layout.spacing for spot in spots)
                and fullest_window(spots, (x, z), layout.window) <= layout.most)

    def put(kind, x, z, size, mirrored):
        props.append((round(float(x), 2), round(float(z), 2), int(kind),
                      round(float(tall[kind] * size), 3), int(mirrored and layout.mirror[kind])))

    # Prima i posti scritti a mano: se uno non va bene, la ricetta e' sbagliata.
    for name, (site_x, site_z), members in layout.sites:
        for kind, dx, dz, size, mirrored in members:
            x, z = site_x + dx, site_z + dz
            if not (free(x, z) and roomy(x, z)):
                raise SystemExit(f"Oggetti, \"{name}\": in ({x:.1f}, {z:.1f}) non c'e' posto.")
            put(kind, x, z, size, mirrored)

    def grow(center_x, center_z, name):
        """Una macchia del tipo `name` attorno a un punto: il primo oggetto in mezzo,
        gli altri attorno, ognuno dove trova posto (se lo trova)."""
        share, members = layout.habitats[name]
        # Il caso si tira tutto subito: cosi' una macchia non cambia le successive.
        pick, sizes, flips = rng.random(), rng.uniform(*layout.scale, 16), rng.random(16)
        counts = [int(rng.integers(least, most + 1)) for _, least, most in members]
        around = rng.uniform(0.0, 2 * math.pi, (16, layout.tries))
        away = rng.uniform(layout.spacing, layout.clump_radius, (16, layout.tries))
        if pick >= share:
            return
        number = 0
        for (kind, _, _), count in zip(members, counts):
            for _ in range(count):
                for attempt in range(layout.tries):
                    reach = 0.0 if number == 0 and attempt == 0 else away[number % 16, attempt]
                    x = center_x + reach * math.cos(around[number % 16, attempt])
                    z = center_z + reach * math.sin(around[number % 16, attempt])
                    if free(x, z) and roomy(x, z):
                        put(kind, x, z, sizes[number % 16], flips[number % 16] < 0.5)
                        break
                number += 1

    # Poi le rive: lungo il torrente, una macchia ogni tanto, di qua o di la'.
    for x, z, (along_x, along_z) in walk_polyline(water.points, layout.bank_every, rng=rng):
        side = 1.0 if rng.random() < 0.5 else -1.0
        away = water.radius + rng.uniform(*layout.bank)
        grow(x - along_z * side * away, z + along_x * side * away, "riva")

    # Poi il resto del campo: una macchia ogni tanto, e cosa ci cresce dipende da dove cade.
    def habitat(x, z):
        if min(from_rock(x, z), from_border(x, z)) <= layout.foot:
            return "roccia"
        return "sabbia" if at_grid(mask[..., 0], x, z) < 0.5 else "piana"

    every = layout.clump_every
    for row in range(math.ceil(rect[3] / every)):
        for column in range(math.ceil(rect[2] / every)):
            jitter = rng.uniform(-layout.clump_jitter, layout.clump_jitter, 2)
            center_x = rect[0] + (column + 0.5) * every + jitter[0]
            center_z = rect[1] + (row + 0.5) * every + jitter[1]
            # Fuori dal campo niente; lungo l'acqua ci sono gia' le rive.
            if (from_border(center_x, center_z) >= layout.border_clear
                    and from_water(center_x, center_z) > layout.bank[1]):
                grow(center_x, center_z, habitat(center_x, center_z))

    inside = inside_polygon(np.array([prop[0] for prop in props]),
                            np.array([prop[1] for prop in props]), border.points)
    for prop, within in zip(props, inside):
        if within and prop[3] > layout.low:
            raise SystemExit(f"Oggetti: in ({prop[0]}, {prop[1]}) uno e' alto {prop[3]}, piu' di "
                             f"{layout.low}.")
    return props
