"""Gli attrezzi del forno dei modelli 3D (docs/superpowers/specs/2026-12-26-domatore-3d-design.md).

Un modello è fatto di teli (`Model.sheet`): griglie di punti che diventano facce, col loro
pezzo di tessuto. Il tessuto si dipinge sapendo, per ogni pixel, dove sta sul corpo, da che
parte guarda e quanto è riparato (`Texels`). In fondo si scrive un file .glb (glTF 2.0) con
ossa e movimenti. Tutto con numpy, sempre uguale a ogni sfornata.

Misure in unità del gioco. Y in alto, il modello guarda verso +Z, la sua sinistra è +X.
"""
import json
import struct

import numpy as np

BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0 - 0.46875


def hexes(text):
    """Una scala di colori scritta come 'aabbcc ddeeff ...', dal più scuro al più chiaro."""
    return np.array([[int(h[k:k + 2], 16) for k in (0, 2, 4)] for h in text.split()], float)


def axis_rot(axis, degrees):
    a = np.asarray(axis, float)
    a = a / np.linalg.norm(a)
    t = np.radians(degrees)
    k = np.array([[0, -a[2], a[1]], [a[2], 0, -a[0]], [-a[1], a[0], 0]])
    return np.eye(3) + np.sin(t) * k + (1 - np.cos(t)) * (k @ k)


def rot(x=0.0, y=0.0, z=0.0):
    """Prima attorno a Z, poi X, poi Y (gradi)."""
    return axis_rot((0, 1, 0), y) @ axis_rot((1, 0, 0), x) @ axis_rot((0, 0, 1), z)


def quat(m):
    """Da matrice a quaternione (x, y, z, w)."""
    w = np.sqrt(max(0.0, 1 + m[0, 0] + m[1, 1] + m[2, 2])) / 2
    x = np.sqrt(max(0.0, 1 + m[0, 0] - m[1, 1] - m[2, 2])) / 2
    y = np.sqrt(max(0.0, 1 - m[0, 0] + m[1, 1] - m[2, 2])) / 2
    z = np.sqrt(max(0.0, 1 - m[0, 0] - m[1, 1] + m[2, 2])) / 2
    x = np.copysign(x, m[2, 1] - m[1, 2])
    y = np.copysign(y, m[0, 2] - m[2, 0])
    z = np.copysign(z, m[1, 0] - m[0, 1])
    if w < 1e-3:
        # Mezzo giro: i segni qui sopra non dicono più niente, si prendono dal lato più lungo.
        k = int(np.argmax([x * x, y * y, z * z]))
        x, y, z = (m + m.T)[k] / 2 + np.eye(3)[k]
    q = np.array([x, y, z, w])
    return q / np.linalg.norm(q)


def noise(p, seed=0):
    """Rumore morbido in 3D, da 0 a 1, in ogni punto di p (N x 3)."""
    base = np.floor(p).astype(np.int64)
    f = p - base
    f = f * f * (3 - 2 * f)
    total = np.zeros(len(p))
    for k in range(8):
        o = np.array([k & 1, k >> 1 & 1, k >> 2 & 1])
        c = base + o
        h = (c[:, 0] * 374761393 + c[:, 1] * 668265263 + c[:, 2] * 2147483647 + seed * 1274126177) & 0xFFFFFFFF
        h = ((h ^ (h >> 13)) * 1103515245) & 0xFFFFFFFF
        h = ((h ^ (h >> 16)) & 0xFFFF) / 65535.0
        w = np.prod(np.where(o == 1, f, 1 - f), axis=1)
        total += h * w
    return total


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# Sotto questo volume una parte è piatta: non ha un dentro e un fuori.
FLAT = 1e-7


class Model:
    reach = 1.25          # quanto è grande la figura attorno al suo centro: per gli angoli riparati

    def __init__(self, bones, density, atlas, slots=()):
        """bones: elenco di (nome, padre, dove sta). density: pixel per unità. slots: i pezzi separati
        (fino a quattro), ognuno col suo quarto del foglio; si sceglie con `slot` prima dei teli."""
        self.slots = list(slots)
        self.slot = self.slots[0] if slots else None
        self.names = [b[0] for b in bones]
        self.parents = [self.names.index(b[1]) if b[1] else -1 for b in bones]
        self.rest = np.array([b[2] for b in bones], float)
        self.density = density
        self.atlas = atlas
        self.pos, self.local, self.weights, self.part_of, self.tris = [], [], [], [], []
        self.parts = []

    def sheet(self, name, points, weights, closed=False, flip=False, density=1.0, paint=None, settled=False, hard=False):
        """Un telo: points[riga][colonna]; weights(riga, colonna) dà {osso: peso}.
        closed = l'ultima colonna si chiude sulla prima (tubo). settled = il verso delle facce è già
        quello giusto: serve agli anelli quasi piatti, che _orient giudicherebbe a caso.
        hard = ogni faccia ha il suo spigolo vivo (pietra, schegge)."""
        grid = np.array(points, float)
        if closed:
            grid = np.concatenate([grid, grid[:, :1]], axis=1)
        rows, cols = grid.shape[:2]
        across = np.linalg.norm(np.diff(grid, axis=1), axis=2)
        down = np.linalg.norm(np.diff(grid, axis=0), axis=2)
        widest = across.sum(axis=1).max()
        tallest = down.sum(axis=0).max()
        u_steps = across.mean(axis=0) + 1e-6
        v_steps = down.mean(axis=1) + 1e-6
        us = np.concatenate([[0], np.cumsum(u_steps)]) / u_steps.sum()
        vs = np.concatenate([[0], np.cumsum(v_steps)]) / v_steps.sum()
        part = len(self.parts)
        self.parts.append(dict(slot=self.slot, name=name, w=widest, h=tallest, paint=paint or name, closed=closed, settled=settled, hard=hard,
                               px=(max(3, round(widest * self.density * density)), max(3, round(tallest * self.density * density)))))
        first = len(self.pos)
        for r in range(rows):
            for c in range(cols):
                self.pos.append(grid[r, c])
                self.local.append((us[c], vs[r]))
                self.weights.append(weights(r, c % (cols - 1) if closed else c))
                self.part_of.append(part)
        for r in range(rows - 1):
            for c in range(cols - 1):
                a, b = first + r * cols + c, first + r * cols + c + 1
                d, e = a + cols, b + cols
                # La diagonale più corta: pieghe più pulite.
                if np.linalg.norm(grid[r, c] - grid[r + 1, c + 1]) <= np.linalg.norm(grid[r, c + 1] - grid[r + 1, c]):
                    quads = [(a, d, e), (a, e, b)]
                else:
                    quads = [(a, d, b), (b, d, e)]
                for t in quads:
                    p = [self.pos[k] for k in t]
                    if np.linalg.norm(np.cross(p[1] - p[0], p[2] - p[0])) < 1e-7:
                        continue  # la punta di un cono: niente triangoli vuoti
                    self.tris.append(t[::-1] if flip else t)
        return part

    def face(self, name, points, weight, paint=None, density=1.0, **more):
        """Una faccia piana (poligono convesso, in senso antiorario per chi la guarda da fuori), a
        spigolo vivo. more = quello che serve al suo pittore, lo ritrova in t["part"]."""
        p = np.array(points, float)
        out = np.cross(p[1] - p[0], p[2] - p[0])
        side = p[1] - p[0]
        side /= np.linalg.norm(side)
        up = np.cross(out / np.linalg.norm(out), side)
        flat = np.stack([p @ side, p @ up], 1)
        flat -= flat.min(axis=0)
        wide, tall = flat.max(axis=0)
        first = len(self.pos)
        self.parts.append(dict(slot=self.slot, name=name, w=wide, h=tall, paint=paint or name, closed=False, settled=True, hard=True,
                               px=(max(3, round(wide * self.density * density)), max(3, round(tall * self.density * density))), **more))
        for q, uv in zip(p, flat):
            self.pos.append(q)
            self.local.append((uv[0] / wide, uv[1] / tall))
            self.weights.append(weight)
            self.part_of.append(len(self.parts) - 1)
        self.tris += [(first, first + k, first + k + 1) for k in range(1, len(p) - 1)]

    def finish(self):
        self.pos = np.array(self.pos)
        self.local = np.array(self.local)
        self.part_of = np.array(self.part_of)
        self.tris = np.array(self.tris)
        self._orient()
        self._split()
        self._pack()
        self._normals()
        joints = np.zeros((len(self.pos), 4), int)
        amounts = np.zeros((len(self.pos), 4))
        for k, w in enumerate(self.weights):
            best = sorted(w.items(), key=lambda it: -it[1])[:4]
            total = sum(v for _, v in best)
            for j, (bone, value) in enumerate(best):
                joints[k, j] = self.names.index(bone)
                amounts[k, j] = value / total
        self.joints, self.amounts = joints, amounts

    # Le parti a spigolo vivo: ogni triangolo ha i suoi tre punti, così non divide la luce coi vicini.
    def _split(self):
        self.alone = np.full(len(self.pos), -1)
        hard = np.array([q["hard"] for q in self.parts])[self.part_of]
        if not hard.any():
            return
        ids = list(np.where(~hard)[0])
        alone = [-1] * len(ids)
        place = {old: new for new, old in enumerate(ids)}
        tris = []
        for k, t in enumerate(self.tris):
            if hard[t[0]]:
                tris.append([len(ids) + j for j in range(3)])
                ids.extend(t)
                alone.extend([k] * 3)
            else:
                tris.append([place[j] for j in t])
        self.pos, self.local, self.part_of = self.pos[ids], self.local[ids], self.part_of[ids]
        self.weights = [self.weights[j] for j in ids]
        self.alone, self.tris = np.array(alone), np.array(tris)

    # I pezzi di tessuto uno accanto all'altro, a scaffali.
    def _pack(self):
        pad = 2
        self.used = 0
        for slot in self.slots or [None]:
            side = self.atlas // 2 if self.slots else self.atlas
            left, top = self.corner(slot)
            order = sorted((k for k, q in enumerate(self.parts) if q["slot"] == slot), key=lambda k: (-self.parts[k]["px"][1], k))
            x = y = pad
            shelf = 0
            for k in order:
                w, h = self.parts[k]["px"]
                if x + w + pad > side:
                    x, y, shelf = pad, y + shelf + 2 * pad, 0
                self.parts[k]["at"] = (left + x, top + y)
                x += w + 2 * pad
                shelf = max(shelf, h)
            used = y + shelf + pad
            self.used = max(self.used, used)
            if used > side:
                raise SystemExit("Il tessuto non ci sta%s: servono %d pixel su %d." % (" (%s)" % slot if slot else "", used, side))
        at = np.array([p["at"] for p in self.parts], float)[self.part_of]
        size = np.array([p["px"] for p in self.parts], float)[self.part_of]
        self.uv = (at + 0.5 + self.local * (size - 1)) / self.atlas

    def corner(self, slot):
        """L'angolo del quarto di foglio di un pezzo."""
        k = self.slots.index(slot) if slot else 0
        return k % 2 * (self.atlas // 2), k // 2 * (self.atlas // 2)

    def only(self, slot):
        """Un pezzo solo, con le stesse ossa e il suo quarto di foglio che diventa il foglio intero."""
        out = object.__new__(Model)
        out.names, out.parents, out.rest = self.names, self.parents, self.rest
        mine = np.array([self.parts[q]["slot"] == slot for q in self.part_of])
        number = np.cumsum(mine) - 1
        out.tris = number[self.tris[mine[self.tris[:, 0]]]]
        out.pos, out.normal, out.joints, out.amounts = (a[mine] for a in (self.pos, self.normal, self.joints, self.amounts))
        out.uv = self.uv[mine] * 2 - np.array(self.corner(slot)) / (self.atlas // 2)
        return out

    # Normali morbide dentro un telo, spigolo vivo fra un telo e l'altro.
    def volume(self, part):
        """Quanto spazio chiude una parte: negativo se le facce guardano in dentro."""
        t = self.tris[self.part_of[self.tris[:, 0]] == part]
        p = self.pos[t] - self.pos[self.part_of == part].mean(axis=0)
        return float(np.einsum("ij,ij->i", p[:, 0], np.cross(p[:, 1], p[:, 2])).sum() / 6)

    def _orient(self):
        """I tubi guardano in fuori: chi è nato al rovescio si gira qui (il gioco non disegna il
        retro delle facce). I teli aperti hanno due versi buoni: lì decide la ricetta."""
        self.turned = []
        for k, part in enumerate(self.parts):
            if part["closed"] and not part["settled"] and self.volume(k) < -FLAT:
                mine = self.part_of[self.tris[:, 0]] == k
                self.tris[mine] = self.tris[mine][:, ::-1]
                self.turned.append(part["name"])

    def _normals(self):
        p = self.pos[self.tris]
        face = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0])
        keys = {}
        for k in range(len(self.pos)):
            keys.setdefault((self.part_of[k], self.alone[k]) + tuple(np.round(self.pos[k], 5)), len(keys))
        ids = np.array([keys[(self.part_of[k], self.alone[k]) + tuple(np.round(self.pos[k], 5))] for k in range(len(self.pos))])
        sums = np.zeros((len(keys), 3))
        for j in range(3):
            np.add.at(sums, ids[self.tris[:, j]], face)
        n = sums[ids]
        self.normal = n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)

    def index(self, bone):
        return self.names.index(bone)

    def globals_of(self, pose):
        """pose: {osso: (rotazione, spostamento)}. Restituisce rotazioni e origini nel mondo."""
        rs, os_ = [], []
        for k, name in enumerate(self.names):
            r, move = pose.get(name, (np.eye(3), np.zeros(3)))
            parent = self.parents[k]
            if parent < 0:
                rs.append(r)
                os_.append(self.rest[k] + move)
            else:
                rs.append(rs[parent] @ r)
                os_.append(os_[parent] + rs[parent] @ (self.rest[k] - self.rest[parent] + move))
        return np.array(rs), np.array(os_)

    def posed(self, pose, normals=False):
        rs, os_ = self.globals_of(pose)
        out = np.zeros_like(self.pos)
        turned = np.zeros_like(self.pos)
        for j in range(4):
            k = self.joints[:, j]
            w = self.amounts[:, j:j + 1]
            out += w * (np.einsum("nij,nj->ni", rs[k], self.pos - self.rest[k]) + os_[k])
            turned += w * np.einsum("nij,nj->ni", rs[k], self.normal)
        return (out, turned) if normals else out


def raster(xy, depth, tris, w, h, visit):
    """Disegna i triangoli su una griglia: visit(t, righe, colonne, pesi, profondità)."""
    for t, (a, b, c) in enumerate(tris):
        pa, pb, pc = xy[a], xy[b], xy[c]
        area = (pb[0] - pa[0]) * (pc[1] - pa[1]) - (pb[1] - pa[1]) * (pc[0] - pa[0])
        if abs(area) < 1e-12:
            continue
        x0, x1 = max(int(min(pa[0], pb[0], pc[0])), 0), min(int(max(pa[0], pb[0], pc[0])) + 2, w)
        y0, y1 = max(int(min(pa[1], pb[1], pc[1])), 0), min(int(max(pa[1], pb[1], pc[1])) + 2, h)
        if x0 >= x1 or y0 >= y1:
            continue
        gx, gy = np.meshgrid(np.arange(x0, x1) + 0.5, np.arange(y0, y1) + 0.5)
        wb = ((gx - pa[0]) * (pc[1] - pa[1]) - (gy - pa[1]) * (pc[0] - pa[0])) / area
        wc = ((pb[0] - pa[0]) * (gy - pa[1]) - (pb[1] - pa[1]) * (gx - pa[0])) / area
        wa = 1 - wb - wc
        inside = (wa >= -1e-6) & (wb >= -1e-6) & (wc >= -1e-6)
        if not inside.any():
            continue
        weights = np.stack([wa[inside], wb[inside], wc[inside]], 1)
        visit(t, gy[inside].astype(int), gx[inside].astype(int), weights, weights @ depth[[a, b, c]])


class Texels:
    """Ogni pixel del tessuto: su quale telo è, dove, da che parte guarda, quanto è riparato."""

    def __init__(self, model):
        n = model.atlas
        self.model = model
        self.part = np.full((n, n), -1)
        self.p = np.zeros((n, n, 3))
        self.n = np.zeros((n, n, 3))
        self.u = np.zeros((n, n))
        self.v = np.zeros((n, n))
        # Prima si riempie ogni telo per intero (nei teli a punta gli angoli restano comunque
        # colorati), poi i triangoli danno a ogni pixel il suo posto vero.
        reach = np.full((n, n), 9.0)

        def fill(t, rows, cols, w, _d):
            ids = model.tris[t]
            off = np.maximum(-w.min(axis=1), 0)
            better = off < reach[rows, cols]
            rows, cols, w = rows[better], cols[better], w[better]
            reach[rows, cols] = off[better]
            self.part[rows, cols] = model.part_of[ids[0]]
            self.p[rows, cols] = w @ model.pos[ids]
            m = w @ model.normal[ids]
            self.n[rows, cols] = m / np.maximum(np.linalg.norm(m, axis=1, keepdims=True), 1e-9)
            loc = w @ model.local[ids]
            self.u[rows, cols], self.v[rows, cols] = loc[:, 0], loc[:, 1]

        raster(model.uv * n, np.zeros(len(model.pos)), model.tris, n, n, fill)
        self._spread(3)
        self.ao = np.ones((n, n))

    # I pixel attorno al bordo prendono quelli accanto: niente fili scuri sulle cuciture.
    def _spread(self, steps):
        for _ in range(steps):
            empty = self.part < 0
            for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0), (1, 1), (-1, -1), (1, -1), (-1, 1)):
                src = np.roll(self.part, (dy, dx), (0, 1))
                take = empty & (src >= 0) & (self.part < 0)
                for field in (self.p, self.n, self.u, self.v):
                    field[take] = np.roll(field, (dy, dx), (0, 1))[take]
                self.part[take] = src[take]

    def occlusion(self, directions=72, size=160, bias=0.012):
        """Quanto cielo vede ogni pixel: il modello guardato da tante parti, dall'alto."""
        m = self.model
        used = self.part >= 0
        p, n = self.p[used], self.n[used]
        seen = np.zeros(len(p))
        total = np.zeros(len(p))
        golden = np.pi * (3 - np.sqrt(5))
        middle, reach = m.pos.mean(axis=0), m.reach
        for k in range(directions):
            y = 1 - 1.45 * (k + 0.5) / directions  # anche un po' da sotto: la luce del terreno
            r = np.sqrt(max(0.0, 1 - y * y))
            d = np.array([r * np.cos(golden * k), y, r * np.sin(golden * k)])
            side = np.cross(d, (0, 0, 1) if abs(d[2]) < 0.9 else (1, 0, 0))
            side /= np.linalg.norm(side)
            up = np.cross(side, d)
            frame = np.stack([side, up, d], 1)
            to = lambda q: ((q - middle) @ frame) * (size / 2 / reach, size / 2 / reach, 1) + (size / 2, size / 2, 0)
            v = to(m.pos)
            top = np.full((size, size), -9.0)

            def visit(_t, rows, cols, _w, depth):
                np.maximum.at(top, (rows, cols), depth)

            raster(v[:, :2], v[:, 2], m.tris, size, size, visit)
            q = to(p + n * bias)
            free = top[np.clip(q[:, 1].astype(int), 0, size - 1), np.clip(q[:, 0].astype(int), 0, size - 1)] <= q[:, 2] + bias
            facing = np.maximum(n @ d, 0) * (1.0 if y > 0 else 0.45)
            seen += facing * free
            total += facing
        self.ao[used] = seen / np.maximum(total, 1e-6)


def ramp(scale, value, rows, cols, dither=0.9):
    """Dal valore (0-1) al colore della scala, a gradini, col retino fra un gradino e l'altro."""
    step = np.clip(value, 0, 1) * (len(scale) - 1) + BAYER[rows % 4, cols % 4] * dither
    return scale[np.clip(np.round(step), 0, len(scale) - 1).astype(int)]


def paint_model(m, painters, glows, directions=72):
    """Il tessuto: ogni parte la dipinge il suo pittore. glows = i colori che brillano da soli."""
    tx = Texels(m)
    tx.occlusion(directions)
    img = np.zeros((m.atlas, m.atlas, 3))
    for k, part in enumerate(m.parts):
        rows, cols = np.where(tx.part == k)
        if len(rows) == 0:
            continue
        t = dict(p=tx.p[rows, cols], n=tx.n[rows, cols], u=tx.u[rows, cols], v=tx.v[rows, cols], ao=tx.ao[rows, cols], rows=rows, cols=cols,
                 w=part["w"], h=part["h"], name=part["name"], part=part)
        # La luce dipinta: dall'alto, un po' davanti, e gli angoli riparati più scuri.
        t["lit"] = 0.50 + 0.26 * t["n"][:, 1] + 0.05 * t["n"][:, 2]
        t["dark"] = 0.35 + 0.65 * np.clip(t["ao"] * 1.12, 0, 1)
        img[rows, cols] = painters[part["paint"]](t)
    img = np.clip(np.round(img), 0, 255).astype(np.uint8)
    # Il quarto canale: 255 = prende luce come tutto, 128 = brilla da solo.
    glow = np.zeros(img.shape[:2], bool)
    for color in glows:
        glow |= (img == np.asarray(color)).all(axis=2)
    return np.dstack([img, np.where(glow, 128, 255).astype(np.uint8)])


def edged(img, solid, side, edge):
    """Una foto grande (img, solid = dove c'è la figura) rimpicciolita a side pixel, col fondo
    trasparente e un filo chiaro attorno, perché lo scuro non si perda nella casella."""
    big = img.shape[0] // side
    color = np.clip((img.astype(float) / 255) ** .86 * 255 * 1.05, 0, 255) * solid[:, :, None]
    small = lambda a: a.reshape(side, big, side, big, -1).mean((1, 3))
    cover = small(solid.astype(float)[:, :, None])
    color = small(color) / np.maximum(cover, 1e-6)
    alpha = cover[:, :, 0]
    # Il bordo: tutto ciò che sta entro tre pixel dalla figura.
    around = np.zeros_like(alpha)
    room = np.pad(alpha, 3)
    for dy in range(-3, 4):
        for dx in range(-3, 4):
            if dx * dx + dy * dy <= 10:
                around = np.maximum(around, room[3 + dy:3 + dy + side, 3 + dx:3 + dx + side])
    color = color * alpha[:, :, None] + np.array(edge, float) * (1 - alpha[:, :, None])
    return np.concatenate([color, around[:, :, None] * 255], 2).round().astype(np.uint8)


def write_glb(path, model, png, clips, fps, name="Tamer", every=False, skinned=None):
    """clips: {nome: (elenco di pose, si ripete)}. Vuoto = una cosa ferma: niente ossa, a meno che
    skinned sia vero (un pezzo da cucire addosso a chi i movimenti li ha). every: un osso che si sposta
    in un movimento ha il suo posto scritto in tutti, così passando da uno all'altro non resta spostato."""
    skinned = bool(clips) if skinned is None else skinned
    blob = bytearray()
    views, accessors = [], []

    def view(data, target=None):
        while len(blob) % 4:
            blob.append(0)
        entry = dict(buffer=0, byteOffset=len(blob), byteLength=len(data))
        if target:
            entry["target"] = target
        blob.extend(data)
        views.append(entry)
        return len(views) - 1

    def accessor(array, kind, component, target=None, bounds=False):
        dtype = {5126: "<f4", 5123: "<u2"}[component]
        data = np.asarray(array).astype(dtype)
        entry = dict(bufferView=view(data.tobytes(), target), componentType=component, count=len(data), type=kind)
        if bounds:
            entry["min"] = np.atleast_1d(data.min(axis=0)).tolist()
            entry["max"] = np.atleast_1d(data.max(axis=0)).tolist()
        accessors.append(entry)
        return len(accessors) - 1

    prim = dict(attributes=dict(
        POSITION=accessor(model.pos, "VEC3", 5126, 34962, True),
        NORMAL=accessor(model.normal, "VEC3", 5126, 34962),
        TEXCOORD_0=accessor(model.uv, "VEC2", 5126, 34962),
        JOINTS_0=accessor(model.joints, "VEC4", 5123, 34962),
        WEIGHTS_0=accessor(model.amounts, "VEC4", 5126, 34962)),
        indices=accessor(model.tris.reshape(-1), "SCALAR", 5123, 34963), material=0)
    if getattr(model, "scrap", None) is not None:             # di quale parte è ogni punto (gear_bake.py)
        prim["attributes"]["TEXCOORD_1"] = accessor(np.stack([model.scrap, np.zeros(len(model.scrap))], 1), "VEC2", 5126, 34962)
    if not skinned:
        prim["attributes"].pop("JOINTS_0"), prim["attributes"].pop("WEIGHTS_0")
    binds = []
    for origin in model.rest:
        m = np.eye(4)
        m[:3, 3] = -origin
        binds.append(m.T.reshape(-1))
    bind = accessor(np.array(binds), "MAT4", 5126)
    nodes = []
    for k, bone_name in enumerate(model.names):
        parent = model.parents[k]
        offset = model.rest[k] - (model.rest[parent] if parent >= 0 else 0)
        node = dict(name=bone_name, translation=[float(x) for x in offset])
        kids = [j for j, q in enumerate(model.parents) if q == k]
        if kids:
            node["children"] = kids
        nodes.append(node)
    nodes.append(dict(name="Body", mesh=0, skin=0) if skinned else dict(name="Body", mesh=0))
    shifts = {bone for poses, _loop in clips.values() for p in poses for bone, (_r, move) in p.items() if np.abs(move).max() > 1e-6} if every else set()
    animations = []
    for clip, (poses, _loop) in clips.items():
        times = accessor(np.arange(len(poses)) / fps, "SCALAR", 5126, None, True)
        samplers, channels = [], []
        for k, bone in enumerate(model.names):
            turns = np.array([quat(p.get(bone, (np.eye(3), np.zeros(3)))[0]) for p in poses])
            for i in range(1, len(turns)):
                if turns[i] @ turns[i - 1] < 0:
                    turns[i] *= -1
            samplers.append(dict(input=times, output=accessor(turns, "VEC4", 5126), interpolation="LINEAR"))
            channels.append(dict(sampler=len(samplers) - 1, target=dict(node=k, path="rotation")))
            moves = np.array([p.get(bone, (np.eye(3), np.zeros(3)))[1] for p in poses])
            if bone in shifts or np.abs(moves).max() > 1e-6:
                base = np.array(nodes[k]["translation"])
                samplers.append(dict(input=times, output=accessor(moves + base, "VEC3", 5126), interpolation="LINEAR"))
                channels.append(dict(sampler=len(samplers) - 1, target=dict(node=k, path="translation")))
        animations.append(dict(name=clip, samplers=samplers, channels=channels))
    image = view(png)
    doc = dict(asset=dict(version="2.0", generator="Monster Survivors, forno dei modelli"), scene=0,
               scenes=[dict(nodes=[k for k, q in enumerate(model.parents) if q < 0] + [len(nodes) - 1])],
               nodes=nodes, meshes=[dict(name=name, primitives=[prim])],
               skins=[dict(joints=list(range(len(model.names))), inverseBindMatrices=bind, skeleton=0)],
               materials=[dict(name="Cloth", pbrMetallicRoughness=dict(baseColorTexture=dict(index=0), metallicFactor=0, roughnessFactor=1))],
               textures=[dict(source=0, sampler=0)], samplers=[dict(magFilter=9728, minFilter=9728)],
               images=[dict(bufferView=image, mimeType="image/png")],
               animations=animations, accessors=accessors, bufferViews=views)
    if not skinned:
        del doc["skins"]
    while len(blob) % 4:
        blob.append(0)
    if not animations:
        del doc["animations"]
    doc["buffers"] = [dict(byteLength=len(blob))]
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 12 + 8 + len(text) + 8 + len(blob)))
        f.write(struct.pack("<I4s", len(text), b"JSON") + text)
        f.write(struct.pack("<I4s", len(blob), b"BIN\0") + bytes(blob))


def snapshot(model, texture, pose, turn, tilt=12.0, w=420, h=560, tall=2.0, middle=0.88, wire=False, back=(38, 44, 52), glow=False, gone=None):
    """Una foto veloce del modello in posa, senza Godot (per guardarlo mentre si lavora). gone: l'alfa dei buchi del tessuto."""
    p, n = model.posed(pose, True)
    view = axis_rot((1, 0, 0), tilt) @ axis_rot((0, 1, 0), turn)
    q = (p - (0, middle, 0)) @ view.T
    k = h / tall
    xy = np.stack([w / 2 + q[:, 0] * k, h / 2 - q[:, 1] * k], 1)
    near = np.full((h, w), -99.0)
    img = np.tile(np.array(back, float), (h, w, 1))
    light = np.array([-0.45, 0.75, 0.48])
    a = texture.shape[0]
    face = np.cross(q[model.tris[:, 1]] - q[model.tris[:, 0]], q[model.tris[:, 2]] - q[model.tris[:, 0]])
    keep = np.where(face[:, 2] > 0)[0]
    tn = n @ view.T

    def visit(t, rows, cols, weights, depth):
        ids = model.tris[keep][t]
        ok = depth > near[rows, cols]
        if gone is not None:
            uv = (weights @ model.uv[ids] * a).astype(int)
            ok &= texture[uv[:, 1] % a, uv[:, 0] % a, 3] != gone
        rows, cols, weights = rows[ok], cols[ok], weights[ok]
        near[rows, cols] = depth[ok]
        uv = (weights @ model.uv[ids] * a).astype(int)
        shade = 0.80 + 0.28 * np.clip((weights @ tn[ids]) @ light, -0.6, 1)
        if glow:  # quello che brilla da solo non si scurisce
            shade = np.where(texture[uv[:, 1] % a, uv[:, 0] % a, 3] < 200, 1.0, shade)
        color = texture[uv[:, 1] % a, uv[:, 0] % a, :3] * shade[:, None]
        if wire:
            color = np.where((weights.min(axis=1) < 0.05)[:, None], 20, color)
        img[rows, cols] = color

    raster(xy, q[:, 2], model.tris[keep], w, h, visit)
    return np.clip(img, 0, 255).astype(np.uint8)
