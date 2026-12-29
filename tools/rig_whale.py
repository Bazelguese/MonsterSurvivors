"""Le megattere, la parte comune ai tre stadi: la pinna che finisce a ricciolo (un nastro che si puo' srotolare davvero), i forellini del
disegno, le palpebre, il terreno contato su tutta la figura e gli effetti d'acqua. I gesti stanno in un file a testa: rig_whale_calf,
rig_whale_dancer, rig_whale_tide."""

import numpy as np
from PIL import Image, ImageDraw

import rig_core as core
from rig_core import RES, SIDE, Part, Weights, poly_mask, spread, step
from rig_core import curve as through
from rig_four import TAU, curve, follow, later, scaled
from rig_moves import RATE
from rig_spines import spun, stood

INK = (0, 0, 0)


def times(text, much):
    """La stessa riga (o elenco, funzione, numero) piu' forte o piu' piano."""
    if isinstance(text, (list, tuple)):
        return [times(one, much) for one in text]
    return scaled(text, much) if isinstance(text, str) else (lambda p: much * text(p)) if callable(text) else much * text


def add(*parts):
    """Piu' cose sullo stesso osso, sommate (righe, elenchi, funzioni, numeri)."""
    made = {}
    for part in parts:
        for bone, how in part.items():
            made.setdefault(bone, [])
            made[bone] += list(how) if isinstance(how, list) else [how]
    return {bone: hows[0] if len(hows) == 1 else hows for bone, hows in made.items()}


# --- Il nastro ---

class Ribbon:
    """Una pinna che si arriccia: la sua linea di mezzo, dalla radice alla punta, e quanto e' larga (mezza larghezza, contorno
    compreso) in ogni punto. La si taglia di traverso in piu' pezzi, cosi' i giri della spirale, che nel disegno si toccano, si possono
    allontanare; ma tutti i pezzi seguono le stesse ossa allo stesso modo, e sul taglio non si apre niente."""

    def __init__(self, points, halves, names, joints, soft=0.9):
        """names = le ossa in fila; joints = dove comincia ognuna (indice, anche a meta', nell'elenco dei punti)."""
        self.points = np.array(points, float)
        line = np.array(through(points, 24), float)
        self.line = line
        self.way = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(line, axis=0).T))])
        at = np.arange(len(points)) * 24
        self.long = self.way[-1]
        self.half = np.interp(np.arange(len(line)), at, halves)
        self.names = list(names)
        self.starts = [float(np.interp(j * 24, np.arange(len(line)), self.way)) for j in joints]
        self.soft = soft

    def mark(self, j):
        """Quanta strada c'e' fino al punto j dell'elenco."""
        return float(np.interp(j * 24, np.arange(len(self.line)), self.way))

    def bones(self, parent):
        spots = [self.at(s) for s in self.starts] + [tuple(self.line[-1])]
        return [(name, parent if k == 0 else self.names[k - 1], spots[k], spots[k + 1]) for k, name in enumerate(self.names)]

    def at(self, s):
        return float(np.interp(s, self.way, self.line[:, 0])), float(np.interp(s, self.way, self.line[:, 1]))

    def shape(self, a, b, more=0.0, cap=False):
        """Il pezzo di nastro fra due punti (della lista), un po' piu' largo se serve. cap = la punta e' tonda."""
        a, b = self.mark(a), self.mark(b)
        s = np.linspace(a, b, 60)
        x, y, w = np.interp(s, self.way, self.line[:, 0]), np.interp(s, self.way, self.line[:, 1]), np.interp(s, self.way, self.half) + more
        dx, dy = np.gradient(x), np.gradient(y)
        n = np.maximum(np.hypot(dx, dy), 1e-6)
        dx, dy = dx / n, dy / n
        one, two = [(p - v * h, q + u * h) for p, q, u, v, h in zip(x, y, dx, dy, w)], [(p + v * h, q - u * h) for p, q, u, v, h in zip(x, y, dx, dy, w)]
        end = []
        if cap:
            for g in np.linspace(90, -90, 14):
                g = np.radians(g)
                end.append((x[-1] + w[-1] * (dx[-1] * np.cos(g) - dy[-1] * np.sin(g)), y[-1] + w[-1] * (dy[-1] * np.cos(g) + dx[-1] * np.sin(g))))
        return one + end + two[::-1]

    def along(self, x, y, a, b):
        """A che punto della strada sta ogni punto, cercando solo fra a e b (dell'elenco)."""
        lo, hi = np.searchsorted(self.way, [self.mark(a), self.mark(b)])
        part, way = self.line[lo:hi + 1], self.way[lo:hi + 1]
        far = (x[:, None] - part[None, :, 0]) ** 2 + (y[:, None] - part[None, :, 1]) ** 2
        return way[(far / self.half[None, lo:hi + 1] ** 2).argmin(1)]      # contando quanto e' larga li' la pinna

    def weigh(self, w, a, b, root=None, root_share=None, crest=None):
        """crest = (quali punti, fin dove): le creste stanno vicine al ricciolo, ma sono della parte di pinna da cui nascono. root = l'osso a cui e' attaccata; root_share = quanto lo segue ogni punto (0-1)."""
        s = self.along(w.x, w.y, a, b)
        if crest is not None and crest[0].any():
            s[crest[0]] = self.along(w.x[crest[0]], w.y[crest[0]], a, crest[1])
        free = np.ones(len(s)) if root_share is None else 1 - root_share
        edges = self.starts + [self.long]
        cum = [np.ones(len(s))]
        for k in range(1, len(self.names)):
            h = self.soft * 0.5 * min(edges[k] - edges[k - 1], edges[k + 1] - edges[k])
            cum.append(step(edges[k] - h, edges[k] + h, s))
        cum.append(np.zeros(len(s)))
        for k, name in enumerate(self.names):
            w.add(name, free * (cum[k] - cum[k + 1]))
        if root_share is not None:
            w.add(root, root_share)


def seal(src, wide=2.2, small=400, zones=None, white=0.62):
    """I forellini del disegno (il ritaglio dello sfondo si e' portato via dei puntini bianchi): si riempiono col chiaro che hanno accanto."""
    whole = src[..., 3] > 0.5
    closed = ~spread(~spread(whole, wide * RES), wide * RES)
    todo = closed & ~whole
    if zones is not None:
        todo &= np.any([poly_mask(z) > 0.5 for z in zones], 0)
    # Il colore: quello chiaro piu' vicino.
    light = whole & (src[..., :3].min(-1) > white) & (src[..., 1] < src[..., [0, 2]].max(-1) + 0.03)      # mai il verdino dello sfondo
    if not light.any() or not todo.any():
        return src
    dy, dx, _ = core.nearest(light)
    ys, xs = np.nonzero(todo)
    src[ys, xs, :3] = src[ys + dy[ys, xs], xs + dx[ys, xs], :3]
    src[ys, xs, 3] = 1.0
    # Il verdino sfumato attorno ai forellini.
    halo = spread(todo, 2.0) & whole
    r, g, b = (src[..., k] for k in range(3))
    green = halo & (g > r + 0.04) & (g > b + 0.04)
    ys, xs = np.nonzero(green)
    src[ys, xs, :3] = src[ys + dy[ys, xs], xs + dx[ys, xs], :3]
    return src


def islands(src, most=150, white=0.62):
    """I buchini chiusi dentro il disegno, piccoli davvero (in punti fini): si riempiono col chiaro che hanno accanto."""
    empty = src[..., 3] <= 0.5
    light = ~empty & (src[..., :3].min(-1) > white) & (src[..., 1] < src[..., [0, 2]].max(-1) + 0.03)
    dy, dx, _ = core.nearest(light)
    seen = ~empty
    for y0, x0 in zip(*np.nonzero(empty)):
        if seen[y0, x0]:
            continue
        seen[y0, x0] = True
        spot, k = [(y0, x0)], 0
        while k < len(spot):
            y, x = spot[k]
            k += 1
            for v, u in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
                if 0 <= v < seen.shape[0] and 0 <= u < seen.shape[1] and not seen[v, u]:
                    seen[v, u] = True
                    spot.append((v, u))
        if len(spot) <= most:
            for y, x in spot:
                src[y, x, :3] = src[y + dy[y, x], x + dx[y, x], :3]
                src[y, x, 3] = 1.0
    return src


def wipe(src, zones, white=0.5):
    """Gli avanzi grigi dello sfondo chiusi fra due contorni: via."""
    rgb = src[..., :3]
    grey = (rgb.min(-1) > white) & (rgb.max(-1) - rgb.min(-1) < 0.09)
    for zone in zones:
        src[(poly_mask(zone) > 0.5) & grey, 3] = 0.0
    return src


def trim(src, rounds=5, white=0.6):
    """Via il chiarore rimasto fuori dal contorno: un filo grigio, che sul prato si vedrebbe."""
    for _ in range(rounds):
        whole = src[..., 3] > 0.5
        edge = whole & spread(~whole, 1.0)
        rgb = src[..., :3]
        gone = edge & (rgb.min(-1) > white - 0.25 * (rgb.max(-1) - rgb.min(-1) < 0.08))
        if not gone.any():
            break
        src[gone, 3] = 0.0
    src[src[..., 3] <= 0.5, 3] = 0.0
    return src


def only_inside(part):
    """I colori stesi a mano restano dentro le forme nascoste del pezzo."""
    img = np.asarray(part.img).copy()
    page = Image.new("L", (img.shape[1], img.shape[0]), 0)
    for shape in part.shapes:
        ImageDraw.Draw(page).polygon([(x * core.FINE, y * core.FINE) for x, y in shape], fill=255)
    img[np.asarray(page) == 0] = 0
    part.img = Image.fromarray(img)
    return part


# --- Il terreno ---

class Spots:
    """Tanti punti dell'orlo di ogni pezzo coi loro pesi: per sapere davvero quanto sta in basso la figura in ogni posa."""

    def __init__(self, recipe, skip=()):
        self.recipe, self.skip, self.found = recipe, skip, None

    def take(self, parts, src):
        pts, ws = [], []
        for part in parts:
            if core.hidden(part.name) or part.name in self.skip or part.real is None:
                continue
            mask = (part.real[..., 3] > 0.5)[::6, ::6]
            rim = mask & ~(np.roll(mask, 1, 0) & np.roll(mask, -1, 0) & np.roll(mask, 1, 1) & np.roll(mask, -1, 1))
            ys, xs = np.nonzero(rim)
            p = np.stack([xs * 2.0 + 0.5, ys * 2.0 + 0.5], 1)
            if not len(p):
                continue
            w = Weights(self.recipe.BONES, p)
            if len(part.bones) == 1:
                w.put(part.bones[0], 1.0)
            else:
                self.recipe.weigh(part, w)
            pts.append(p)
            ws.append(w.done())
        self.found = np.concatenate(pts), np.concatenate(ws)

    def low(self, tracks):
        """Quanto sta alto da terra il punto piu' basso, a ogni fotogramma."""
        if self.found is None:
            src = core.load_source(self.recipe.PICTURE)
            self.recipe.build_parts(src)
        p, w = self.found
        pivot, at, turn, big = stood(self.recipe.BONES, tracks)
        n = len(at["body"])
        y = np.zeros((n, len(p)))
        for b, bone in enumerate(self.recipe.BONES):
            name = bone[0]
            who = w[:, b] > 1e-4
            if not who.any():
                continue
            vx, vy = p[who, 0] - pivot[name][0], 256.0 - p[who, 1] - pivot[name][1]
            a = np.radians(np.broadcast_to(turn[name], (n,)))[:, None]
            y[:, who] += w[who, b] * (at[name][:, 1:2] + vx * big[name][:, 0:1] * np.sin(a) + vy * big[name][:, 1:2] * np.cos(a))
        return y.min(1)


def leave_room(w, taken):
    """I pesi messi finora si stringono per far posto a quelli di taken ({osso: quanto, 0-1})."""
    w.w *= (1 - np.clip(sum(taken.values()), 0, 1))[:, None]
    for bone, much in taken.items():
        w.add(bone, much)
    return w


def soften(w, room=4.5):
    """Si sfumano i pesi fra punti vicini: nell'incavo di un ricciolo, dove la strada piu' vicina cambia di colpo, se no l'orlo si strappa."""
    old, new = w.w, np.empty_like(w.w)
    for k in range(0, len(old), 500):
        far = ((w.p[k:k + 500, None] - w.p[None]) ** 2).sum(-1)
        near = np.exp(-far / (2 * room ** 2))
        new[k:k + 500] = near @ old / near.sum(1, keepdims=True)
    w.w = new
    return w


def eased(lift, loop):
    if loop:
        wide = np.max([np.roll(lift[:-1], k) for k in (-2, -1, 0, 1, 2)], 0)
        lift = np.mean([np.roll(wide, k) for k in (-2, -1, 0, 1, 2)], 0)
        return np.append(lift, lift[0])
    wide = np.max([np.roll(np.pad(lift, 3, mode="edge"), k)[3:-3] for k in (-2, -1, 0, 1, 2)], 0)
    return np.convolve(np.pad(wide, 2, mode="edge"), np.ones(5) / 5, "valid")


def ground(made, spots, room=5.0, lying=1.0, land=0.6, leave=0.2, up=0.45, swing=12.0):
    """Nessuno finisce sotto terra: si alza quanto serve. Chi cade, da land in poi (parte del movimento) sta proprio appoggiato; chi si
    rialza ci resta fino a leave e se ne stacca entro up. swing = il posto che si lascia, cadendo, alle parti molli che oscillano."""
    for title, clip in made.items():
        t = clip["tracks"]
        n = len(t["body.y"])
        low = spots.low(t)
        u = np.linspace(0, 1, n)
        lift = eased(np.maximum((swing if title in ("cade", "si_rialza") else room) - low, 0.0), clip["loop"])
        if title in ("cade", "si_rialza"):
            on = core.step(land - 0.12, land, u) if title == "cade" else 1 - core.step(leave, up, u)
            lift = lift * (1 - on) + (lying - low) * on
        t["body.y"] = t["body.y"] + lift
    return made


def hovering(made, high, lost=(0.3, 0.6), found=(0.3, 0.7)):
    """Sta sospesa: high = di quanto. Chi cade lo perde, chi si rialza lo ritrova."""
    for title, clip in made.items():
        t = clip["tracks"]
        u = np.linspace(0, 1, len(t["body.y"]))
        live = 1 - core.step(*lost, u) if title == "cade" else core.step(*found, u) if title == "si_rialza" else 1.0
        t["body.y"] = t["body.y"] + high * live
    return made


# --- Gli effetti d'acqua ---

class Water:
    """Dove va un effetto e quanto e' grande, a ogni istante. Le righe si leggono nel disegno: x e y sono punti del foglio (y in giu'),
    big quanto e' grande rispetto a come lo si e' pensato (1 = quello), tall = in piu' solo in altezza; turn = gradi antiorari."""

    def __init__(self, bones, sizes):
        self.bones, self.sizes = bones, sizes       # sizes = {osso: quanto e' stato rimpicciolito}

    def rest(self, made):
        """Da spenti stanno raccolti in mezzo al corpo (se no, quando si rovescia, finirebbero sotto terra)."""
        for clip in made.values():
            t = clip["tracks"]
            n = len(t["body.y"])
            for name in self.sizes:
                on = t.setdefault(f"{name}.via", np.ones(n)) <= 0.5
                off = ~np.convolve(np.pad(on, 2), np.ones(5), "valid").astype(bool)      # due fotogrammi in piu' al suo posto, se no spegnendosi salta
                still = {k: v for k, v in t.items() if not k.startswith(name + ".")}
                pivot, at, giro, size = stood(self.bones, still)
                home = spun((pivot[name] - pivot["body"]) * size["body"], np.broadcast_to(giro["body"], (n,))) + np.zeros((n, 2))
                t[f"{name}.x"] = np.where(off, home[:, 0], t.get(f"{name}.x", 0.0))
                t[f"{name}.y"] = np.where(off, -home[:, 1], t.get(f"{name}.y", 0.0))
        return made

    def show(self, clip, name, start, end, x, y, big, tall=0.0, turn=0.0, stuck=None, flip=False):
        """flip = rovesciato, sopra al posto di sotto. Si vede da start a end (secondi). stuck = (osso, punto del disegno): x e y si contano da li' invece che dal foglio."""
        t, s = clip["tracks"], clip["seconds"]
        n = len(t["body.y"])
        line = lambda how: np.asarray(curve(s, how, clip["loop"]), float) + np.zeros(n)
        pivot, at, giro, size = stood(self.bones, t)
        goal = np.stack([line(x), -line(y)], 1)
        if stuck:
            bone, (px, py) = stuck
            goal = goal + at[bone] + spun((np.array([px, 256.0 - py]) - pivot[bone]) * size[bone], np.broadcast_to(giro[bone], (n,)))
        else:
            goal[:, 1] += 256.0
        home = at["body"] + spun((pivot[name] - pivot["body"]) * size["body"], giro["body"])
        t[f"{name}.x"], t[f"{name}.y"] = home[:, 0] - goal[:, 0], goal[:, 1] - home[:, 1]
        t[f"{name}.giro"] = line(turn) - giro["body"]
        wide = np.maximum(line(big), 0.01) / self.sizes[name]
        long = np.maximum(line(big) + line(tall), 0.01) / self.sizes[name]
        t[f"{name}.lungo"] = (-long if flip else long) - 1
        t[f"{name}.largo"] = wide - 1 + 0.4 * (long - 1)
        sec = np.linspace(0, s, n)
        t[f"{name}.via"] = np.where((sec >= start - 1e-6) & (sec <= end + 1e-6), 0.0, 1.0)
        return clip


def flat_lid(part, shape, line, color, shade, ink=2.6, bow=0.5, low=None):
    """Una palpebra dipinta a mano: la forma dell'occhio col suo orlo, coi colori della pelle, e una riga sola quasi dritta a quota line."""
    pts = np.array(shape, float)
    part.fill(shape, color)
    part.fill([(x, max(y, line[0] if isinstance(line, tuple) else line)) for x, y in shape], shade)
    x0, x1 = pts[:, 0].min() + 1.6, pts[:, 0].max() - 1.6
    a, b = line if isinstance(line, tuple) else (line, line)
    part.stroke([(x0, a - bow), ((x0 + x1) / 2, (a + b) / 2 + bow * 0.5), (x1, b - bow)], ink)
    return part
