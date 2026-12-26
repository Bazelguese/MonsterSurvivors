"""PROVA: il furetto (stadio 1) con lo scheletro.

Dal disegno intero (art/sprites/furetto_mascherato_1.png) fa i pezzi: coda,
quattro zampe, busto col collo, mandibola, bocca, testa, palpebre. Dove un
pezzo ne copriva un altro il disegno non c'era: qui viene completato (pancia
dietro le zampe, collo sotto la testa, quarta zampa, interno della bocca).
Poi ossa, pesi (quanto ogni punto segue ogni osso) e movimenti.

Scrive art/rig/furetto_1.png (i pezzi) e data/rig/furetto_1.tres (RigData).
Lo sprite originale non viene toccato.

Uso: python3 tools/rig_furetto.py [--preview <cartella>]
Coordinate: pixel dello sprite, x a destra e y in giu'. Il furetto guarda a sinistra.
"""

import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

from rig_moves import clips

ROOT = Path(__file__).resolve().parent.parent
SPRITE = ROOT / "art/sprites/furetto_mascherato_1.png"
ATLAS = ROOT / "art/rig/furetto_1.png"
DATA = ROOT / "data/rig/furetto_1.tres"
SIZE = 256
FINE = 4        # le parti nuove si disegnano piu' grandi e si riducono
PAD = 6         # spazio fra un pezzo e l'altro nell'atlante
CELL = 5        # lato dei quadretti della maglia, in pixel

INK = (3, 13, 11)
RED = (172, 40, 36)
RED_DARK = (126, 32, 32)
LEG = (69, 28, 29)
LEG_FAR = (52, 21, 24)
BEIGE = (174, 149, 126)
MASK = (255, 42, 34)
MASK_DARK = (92, 20, 22)
MOUTH = (74, 12, 20)
TONGUE = (206, 84, 92)
TOOTH = (250, 238, 214)
MUZZLE = (120, 72, 66)

# Le ossa: nome, da chi dipende, dove gira, dove finisce.
BONES = [
    ("body", None, (128, 190), (100, 180)),
    ("hips", "body", (152, 188), (172, 188)),
    ("chest", "body", (104, 180), (78, 172)),
    ("neck", "chest", (84, 166), (82, 138)),
    ("head", "neck", (84, 134), (50, 100)),
    ("jaw", "head", (54, 133), (20, 134)),
    ("ear_near", "head", (100, 92), (112, 66)),
    ("ear_far", "head", (38, 70), (34, 56)),
    ("flame", "head", (88, 106), (106, 98)),
    ("lid_near", "head", (60, 97), (60, 122)),
    ("lid_far", "head", (13, 95), (13, 113)),
    ("tail1", "hips", (168, 206), (190, 209)),
    ("tail2", "tail1", (190, 209), (210, 213)),
    ("tail3", "tail2", (210, 213), (230, 208)),
    ("tail4", "tail3", (230, 208), (250, 188)),
    ("fn1", "chest", (112, 188), (115, 214)),
    ("fn2", "fn1", (115, 214), (113, 236)),
    ("fn3", "fn2", (113, 236), (100, 244)),
    ("ff1", "chest", (74, 184), (74, 206)),
    ("ff2", "ff1", (74, 206), (70, 224)),
    ("ff3", "ff2", (70, 224), (56, 230)),
    ("hn1", "hips", (156, 192), (151, 212)),
    ("hn2", "hn1", (151, 212), (164, 225)),
    ("hn3", "hn2", (164, 225), (150, 232)),
    ("hf1", "hips", (116, 184), (111, 204)),
    ("hf2", "hf1", (111, 204), (124, 217)),
    ("hf3", "hf2", (124, 217), (110, 224)),
]
INDEX = {b[0]: i for i, b in enumerate(BONES)}
# Le zampe: coscia, gamba, piede, e da che parte piega il ginocchio (+1 = in avanti).
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1), ("hn1", "hn2", "hn3", 1), ("hf1", "hf2", "hf3", 1)]
# Le ossa morbide: vanno dietro al movimento da sole (quanto, molla, freno).
LOOSE = [("tail1", 0.25, 90.0, 9.0), ("tail2", 0.5, 70.0, 7.0), ("tail3", 0.75, 55.0, 6.0), ("tail4", 1.0, 45.0, 5.0),
         ("ear_near", 0.7, 160.0, 12.0), ("ear_far", 0.7, 160.0, 12.0), ("flame", 0.6, 120.0, 10.0)]


def poly_mask(points):
    img = Image.new("L", (SIZE * FINE, SIZE * FINE), 0)
    ImageDraw.Draw(img).polygon([(x * FINE, y * FINE) for x, y in points], fill=255)
    return np.asarray(img.resize((SIZE, SIZE), Image.BOX), dtype=np.float32) / 255.0


class Part:
    """Un pezzo: prima si dipinge il fondo nuovo, poi sopra il disegno vero."""

    def __init__(self, name, bones):
        self.name, self.bones = name, bones
        self.img = Image.new("RGBA", (SIZE * FINE, SIZE * FINE), (0, 0, 0, 0))
        self.real = None

    def fill(self, points, color, line=0.0, closed=True):
        d = ImageDraw.Draw(self.img)
        pts = [(x * FINE, y * FINE) for x, y in points]
        d.polygon(pts, fill=color + (255,))
        if line > 0:
            self.stroke(points + ([points[0]] if closed else []), line)
        return self

    def stroke(self, points, width, color=INK):
        d = ImageDraw.Draw(self.img)
        pts = [(x * FINE, y * FINE) for x, y in points]
        d.line(pts, fill=color + (255,), width=int(width * FINE), joint="curve")
        r = width * FINE / 2
        for x, y in pts:
            d.ellipse((x - r, y - r, x + r, y + r), fill=color + (255,))
        return self

    def take(self, source, points, minus=()):
        mask = poly_mask(points)
        for hole in minus:
            mask *= 1.0 - poly_mask(hole)
        real = source.copy()
        real[..., 3] *= (mask > 0.5)
        self.real = real if self.real is None else over(self.real, real)
        return self

    def done(self):
        base = np.asarray(self.img.resize((SIZE, SIZE), Image.BOX), dtype=np.float32) / 255.0
        return base if self.real is None else over(base, self.real)


def over(under, top):
    a = top[..., 3:4]
    out = np.zeros_like(under)
    alpha = a + under[..., 3:4] * (1 - a)
    out[..., :3] = np.where(alpha > 0, (top[..., :3] * a + under[..., :3] * under[..., 3:4] * (1 - a)) / np.maximum(alpha, 1e-6), 0)
    out[..., 3:4] = alpha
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


def build_parts(src):
    parts = []
    # --- Coda: sotto al sedere continua, cosi' puo' alzarsi senza staccarsi.
    tail = Part("tail", ["tail1", "tail2", "tail3", "tail4"])
    tail.fill(curve([(182, 186), (166, 190), (157, 204), (164, 220), (184, 229)]), BEIGE, 5.0, False)
    tail.fill([(166, 192), (184, 188), (184, 204), (166, 204)], (250, 234, 207))
    tail.take(src, [(178, 178), (256, 178), (256, 240), (179, 240), (178, 226), (178, 200)])
    parts.append(tail)

    # --- Zampa dietro lontana: quasi tutta nascosta nel disegno. E' la copia di
    # quella vicina, piu' scura, al posto che dicono i pezzetti che si vedono.
    haunch = [(147, 180), (139, 190), (135, 200), (136, 210), (141, 217), (145, 220), (141, 224), (140, 238), (150, 244), (176, 242),
              (177, 225), (173.5, 212), (173.5, 190), (175, 186), (171, 178), (160, 174), (151, 176)]
    near = np.zeros_like(src)
    near[...] = src
    near[..., 3] *= poly_mask(haunch) > 0.5
    far = np.zeros_like(src)
    dx, dy = -40, -8
    far[:dy, :dx] = near[-dy:, -dx:]
    lum = far[..., :3].copy()
    far[..., :3] = lum * np.array([0.50, 0.52, 0.60])
    hf = Part("hind_far", ["hf1", "hf2", "hf3"])
    hf.real = far
    parts.append(hf)

    # --- Zampa davanti lontana: la coscia continua sotto il petto.
    ff = Part("front_far", ["ff1", "ff2", "ff3"])
    ff.fill([(60, 200), (61, 182), (68, 174), (80, 174), (87, 184), (86, 206)], LEG, 4.0)
    ff.fill([(62, 206), (62, 184), (86, 184), (85, 206)], LEG)
    ff.take(src, [(56, 184), (62, 190), (68, 197), (78, 204), (87, 208), (91, 209), (91, 215), (84, 240), (44, 242), (44, 220), (56, 214)])
    parts.append(ff)

    # --- Busto e collo: la pancia continua dietro le zampe vicine, il collo sotto la testa.
    body = Part("body", ["hips", "chest", "neck", "head"])
    belly = curve([(60, 183), (70, 193), (84, 201), (97, 206), (116, 209), (136, 209), (156, 208), (168, 202), (174, 190), (172, 178)])
    body.fill([(58, 176), (100, 164), (160, 166)] + belly[::-1], RED_DARK)
    body.fill([(98, 176), (110, 168), (168, 168), (172, 190), (150, 194), (128, 190), (104, 196)], RED)
    body.stroke(belly, 5.0)
    # Il collo, sotto la testa.
    body.fill([(53, 146), (54, 122), (70, 112), (96, 110), (107, 114), (110, 146)], BEIGE)
    body.fill([(86, 146), (87, 126), (92, 111), (106, 113), (111, 146)], RED_DARK)
    body.stroke([(51, 146), (52, 122)], 5.0)
    body.stroke([(110.5, 146), (109.5, 119)], 5.0)
    chin = [(40, 146), (50, 141.5), (62, 142.5), (76, 140), (90, 135), (99, 128), (105, 119), (107, 108), (107, 101), (130, 101)]
    body.take(src, chin + [(200, 150), (178, 184), (174.5, 184), (171, 178), (165, 173), (118, 173), (112, 175), (103, 182), (96, 190), (98, 206), (86, 204), (76, 198), (66, 190), (58, 182), (44, 180), (36, 150)])
    parts.append(body)

    # --- Zampa dietro vicina, con la coscia.
    hn = Part("hind_near", ["hn1", "hn2", "hn3"])
    hn.take(src, haunch)
    parts.append(hn)

    # --- Zampa davanti vicina, con la spalla.
    fn = Part("front_near", ["fn1", "fn2", "fn3"])
    fn.take(src, [(97.5, 191), (103, 184), (110, 178), (120, 178), (124.5, 182), (127, 196), (128.5, 208), (129, 214), (128.5, 226), (127.5, 234), (130, 240), (124, 256), (88, 256), (88, 232),
                  (98.5, 226), (99, 208), (98, 200)])
    parts.append(fn)

    # --- Bocca: l'interno si allunga fra labbro e mandibola; coi denti di sopra.
    lip = [(11, 124), (20, 127.5), (28, 128), (36, 130.5), (47, 132.5), (54, 133)]
    mouth = Part("mouth", ["head", "jaw"])
    mouth.fill([(12, 122), (22, 124), (36, 126), (54, 129), (54, 137), (44, 139), (26, 137), (14, 131)], MOUTH, 3.0)
    mouth.fill([(24, 134), (36, 132), (46, 135), (40, 138), (28, 137)], TONGUE)
    parts.append(mouth)
    fangs = Part("fangs", ["head"])
    fangs.fill([(18, 124), (24, 125), (21.5, 136)], TOOTH)
    fangs.fill([(36, 127), (43, 129), (38.5, 140)], TOOTH)
    fangs.fill([(27, 126), (31, 126), (29, 131)], TOOTH)
    parts.append(fangs)

    jaw = Part("jaw", ["jaw"])
    under = [(x, y) for x, y in lip]
    jaw.fill([(14, 125), (30, 126), (56, 130), (56, 139), (30, 139), (17, 132)], MUZZLE)
    jaw.take(src, under + [(56, 136), (54, 146), (30, 146), (6, 134), (6, 124)])
    # Il dente di sotto, che si vede solo a bocca aperta.
    parts.append(jaw)

    head = Part("head", ["head", "ear_near", "ear_far", "flame"])
    head.take(src, [(0, 124)] + under + [(55, 138), (50, 141.5), (62, 142.5), (76, 140), (90, 135), (99, 128), (105, 119), (107, 108), (107.5, 102), (126, 100), (126, 50), (0, 50)])
    parts.append(head)

    # --- Palpebre: chiuse di regola non si vedono (l'osso le schiaccia in alto).
    for name, cx, cy, rx, ry in (("lid_near", 60.5, 111, 13.5, 14.0), ("lid_far", 13, 104, 6.0, 10.0)):
        lid = Part(name, [name])
        ring = [(cx + rx * np.cos(a), cy + ry * np.sin(a)) for a in np.linspace(0, 2 * np.pi, 28, endpoint=False)]
        lid.fill(ring, MASK)
        low = [(cx + rx * np.cos(a), cy + ry * np.sin(a)) for a in np.linspace(0.12 * np.pi, 0.88 * np.pi, 12)]
        lid.stroke(low, 3.2, MASK_DARK)
        parts.append(lid)
    return parts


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
    ys, xs = np.nonzero(img[..., 3] > 0.05)
    return max(xs.min() - 2, 0), max(ys.min() - 2, 0), min(xs.max() + 3, SIZE), min(ys.max() + 3, SIZE)


def segment_distance(p, a, b):
    a, b = np.array(a, float), np.array(b, float)
    ab = b - a
    t = np.clip(((p - a) @ ab) / max(ab @ ab, 1e-6), 0, 1)
    return np.linalg.norm(p - (a + t[:, None] * ab), axis=1)


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def weights_of(part, p):
    """Quanto ogni punto segue ogni osso del suo pezzo."""
    w = np.zeros((len(p), len(BONES)))
    x, y = p[:, 0], p[:, 1]
    put = lambda bone, value: w.__setitem__((slice(None), INDEX[bone]), value)
    if part.name == "body":
        back = step(100, 158, x)
        up = step(174, 142, y) * step(122, 108, x)
        # La cima del collo segue la testa: cosi' sulla nuca non si apre mai.
        nape = step(126, 106, y)
        put("neck", up * (1 - nape))
        put("head", up * nape)
        put("hips", back * (1 - up))
        put("chest", (1 - back) * (1 - up))
    elif part.name == "head":
        near = step(84, 70, y) * step(84, 108, x) * 0.8
        far = step(70, 60, y) * step(48, 38, x) * 0.7
        flame = step(88, 106, x) * step(84, 92, y) * step(126, 112, y) * 0.6 * (1 - near)
        put("ear_near", near)
        put("ear_far", far)
        put("flame", flame)
        put("head", 1 - near - far - flame)
    elif part.name == "mouth":
        low = step(125, 135, y) * step(56, 44, x)
        put("jaw", low)
        put("head", 1 - low)
    elif len(part.bones) == 1:
        put(part.bones[0], 1.0)
    else:
        power = 3.0 if part.name == "tail" else 5.0
        for name in part.bones:
            _, _, a, b = BONES[INDEX[name]]
            put(name, 1.0 / (segment_distance(p, a, b) + 2.0) ** power)
        if part.name != "tail":
            # Il piede resta rigido, se no le dita si sciolgono.
            foot = BONES[INDEX[part.bones[2]]]
            solid = step(foot[2][1] - 6, foot[2][1] + 2, y)
            w *= (1 - solid)[:, None]
            w[:, INDEX[foot[0]]] += solid * np.maximum(1e-6, 1)
            rest = w[:, [INDEX[n] for n in part.bones[:2]]].sum(1)
            scale = np.where(rest > 0, (1 - solid) / np.maximum(rest + 0, 1e-9), 0)
            for n in part.bones[:2]:
                w[:, INDEX[n]] *= scale
            w[:, INDEX[foot[0]]] = solid
    return w / w.sum(1, keepdims=True)


def main():
    src = np.asarray(Image.open(SPRITE).convert("RGBA"), dtype=np.float32) / 255.0
    parts = build_parts(src)
    images = [bleed(p.done()) for p in parts]
    boxes = [box_of(i) for i in images]
    # I pezzi in fila nell'atlante, dal piu' alto.
    side, x, y, row = 512, PAD, PAD, 0
    atlas = np.zeros((side, side, 4), np.float32)
    places = {}
    for k in sorted(range(len(parts)), key=lambda k: boxes[k][1] - boxes[k][3]):
        x0, y0, x1, y1 = boxes[k]
        if x + x1 - x0 + PAD > side:
            x, y, row = PAD, y + row + PAD, 0
        atlas[y:y + y1 - y0, x:x + x1 - x0] = images[k][y0:y1, x0:x1]
        places[k] = (x, y)
        x += x1 - x0 + PAD
        row = max(row, y1 - y0)
    assert y + row < side, "atlante troppo piccolo"
    ATLAS.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray((np.clip(atlas, 0, 1) * 255 + 0.5).astype(np.uint8)).save(ATLAS)

    verts, uvs, bone_ids, bone_ws, tris = [], [], [], [], []
    for k, part in enumerate(parts):
        x0, y0, x1, y1 = boxes[k]
        xs = np.unique(np.append(np.arange(x0, x1, CELL), x1))
        ys = np.unique(np.append(np.arange(y0, y1, CELL), y1))
        ids = {}
        cells = []
        for i in range(len(xs) - 1):
            for j in range(len(ys) - 1):
                if images[k][ys[j]:ys[j + 1], xs[i]:xs[i + 1], 3].max() > 0.05:
                    cells.append((i, j))
        for i, j in cells:
            for c in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)):
                ids.setdefault(c, len(ids))
        pts = np.array([(xs[c[0]], ys[c[1]]) for c in ids], float)
        base = len(verts) // 3
        w = weights_of(part, pts)
        ax, ay = places[k]
        for q, row_w in zip(pts, w):
            verts += [q[0], q[1], float(k)]
            uvs += [(q[0] - x0 + ax) / side, (q[1] - y0 + ay) / side]
            best = np.argsort(-row_w)[:4]
            ww = row_w[best] / row_w[best].sum()
            bone_ids += [int(b) for b in best]
            bone_ws += [float(v) for v in ww]
        for i, j in cells:
            a, b, c, d = (base + ids[q] for q in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)))
            tris += [a, b, c, a, c, d]

    write(parts, verts, uvs, bone_ids, bone_ws, tris)
    print(f"{len(parts)} pezzi, {len(BONES)} ossa, {len(verts) // 3} punti, {len(tris) // 3} triangoli")
    if "--preview" in sys.argv:
        out = Path(sys.argv[sys.argv.index("--preview") + 1])
        sheet = Image.new("RGBA", (5 * 390, 3 * 400), (90, 130, 90, 255))
        for k, im in enumerate(images):
            pic = Image.fromarray((np.clip(im, 0, 1) * 255).astype(np.uint8)).resize((384, 384), Image.NEAREST)
            sheet.alpha_composite(pic, ((k % 5) * 390, (k // 5) * 400 + 10))
            ImageDraw.Draw(sheet).text(((k % 5) * 390 + 5, (k // 5) * 400), parts[k].name)
        sheet.save(out / "pezzi.png")
        total = np.zeros_like(images[0])
        for k, im in enumerate(images):
            if not parts[k].name.startswith("lid"):
                total = over(total, im)
        bg = np.ones_like(total) * np.array([0.35, 0.5, 0.35, 1])
        diff = np.abs(over(bg, total) - over(bg, src))[..., :3].max(-1)
        print("pixel diversi dal disegno originale (posa ferma):", int((diff > 0.15).sum()))
        pair = np.concatenate([over(bg, src), over(bg, total), np.repeat(diff[..., None], 4, -1) * [1, 1, 1, 0] + [0, 0, 0, 1]], 1)
        Image.fromarray((np.clip(pair, 0, 1) * 255).astype(np.uint8)).resize((768 * 5 // 2, 640), Image.NEAREST).save(out / "ricomposto.png")


def nums(values, digits=4):
    return ", ".join(f"{v:.{digits}f}".rstrip("0").rstrip(".") if isinstance(v, float) else str(v) for v in values)


def write(parts, verts, uvs, bone_ids, bone_ws, tris):
    names = ", ".join(f'"{b[0]}"' for b in BONES)
    parents = nums([INDEX[b[1]] if b[1] else -1 for b in BONES])
    pivots = nums([float(v) for b in BONES for p in b[2:] for v in p])
    legs = nums([v for leg in LEGS for v in (INDEX[leg[0]], INDEX[leg[1]], INDEX[leg[2]], leg[3])])
    loose = nums([float(v) for b in LOOSE for v in (INDEX[b[0]], *b[1:])])
    lines = ['[gd_resource type="Resource" script_class="RigData" format=3]', "",
             '[ext_resource type="Script" path="res://scripts/rig_spike/rig_data.gd" id="1"]',
             '[ext_resource type="Texture2D" path="res://art/rig/furetto_1.png" id="2"]', "", "[resource]",
             'script = ExtResource("1")', 'atlas = ExtResource("2")', f"picture_size = {float(SIZE)}",
             f"bone_names = PackedStringArray({names})", f"bone_parents = PackedInt32Array({parents})",
             f"bone_pivots = PackedVector2Array({pivots})", f"legs = PackedInt32Array({legs})", f"loose = PackedFloat32Array({loose})",
             f"points = PackedVector3Array({nums([float(v) for v in verts], 2)})", f"uvs = PackedVector2Array({nums(uvs, 5)})",
             f"point_bones = PackedInt32Array({nums(bone_ids)})", f"point_weights = PackedFloat32Array({nums(bone_ws)})",
             f"triangles = PackedInt32Array({nums(tris)})"]
    text = []
    for name, clip in clips().items():
        tracks = ", ".join(f'"{t}": PackedFloat32Array({nums([float(v) for v in values], 3)})' for t, values in clip["tracks"].items())
        text.append(f'"{name}": {{"seconds": {clip["seconds"]}, "loop": {str(clip["loop"]).lower()}, "stride": {float(clip.get("stride", 0.0)):.2f}, "tracks": {{{tracks}}}}}')
    lines.append("clips = {" + ",\n".join(text) + "}")
    DATA.parent.mkdir(parents=True, exist_ok=True)
    DATA.write_text("\n".join(lines) + "\n")


if __name__ == "__main__":
    main()
