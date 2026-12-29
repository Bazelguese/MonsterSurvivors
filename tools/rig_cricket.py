"""I grilli lottatori: quello che serve a tutti e tre, e nessun gesto. Il cuore e' la zampa da salto: coscia e stinco piegati a Z,
col ginocchio in alto che brucia. Qui si calcola dove va il ginocchio a ogni fotogramma (lo stesso conto del gioco), cosi' la fiamma
gli resta attaccata, sta in su qualunque cosa faccia la coscia, si schiaccia quando il ginocchio sale di colpo e si allunga in
ritardo quando se ne va (flames). Le antenne lunghissime si posano per terra e non ci entrano (settle)."""

import numpy as np

import rig_ant
from rig_core import RES, SIDE, nearest, poly_mask, spread
from rig_four import TAU, book, curve, layers
from rig_moves import RATE

SMALL = ("fn", "ff", "mn", "mf")


def middles(cells=None):
    """Per ogni pixel, riga e colonna di dove sta il centro del suo quadretto."""
    y, x = np.mgrid[:SIDE, :SIDE]
    if cells:
        side, left, top = cells[:3]
        x, y = (np.clip(((np.floor((v / RES - o) / long) + 0.5) * long + o) * RES, 0, SIDE - 1).astype(int) for v, o, long in ((x, left, side), (y, top, cells[-1] if len(cells) > 3 else side)))
    return y, x


def squares(points, cells):
    """I quadretti interi col centro dentro il poligono, come maschera per repaint."""
    return poly_mask(points)[middles(cells)] > 0.5


def carve(src, shaped, bright=0.6, cells=None):
    """Ritaglia a mano, lungo i quadretti del disegno: [(pezzo, poligono)], chi viene prima vince; None = tutto quello che resta.
    cells = (lato, x, y) dei quadretti, piu' l'altezza se non e' il lato: un quadretto va intero a chi ne tiene il centro. Le fiamme (senza bordo) prendono solo i pixel
    accesi. Torna quello che e' gia' preso, per rig_cut.share."""
    whole = src[..., 3] > 0.05
    bright = bright or -1.0
    taken, masks = np.zeros(whole.shape, bool), []
    y, x = middles(cells)
    for part, points in shaped:
        mask = whole & ~taken
        if points is not None:
            mask &= poly_mask(points)[y, x] > 0.5
        if part.name.startswith("fire"):
            mask &= src[..., :3].max(-1) > bright
        mask &= spread(~spread(~mask, 1.1), 1.3)       # i fili rimasti fuori posto
        part.keeps, part.grow = True, 0.0
        masks.append((part, mask))
        taken |= mask
    if cells:
        masks = [(part, mask & ~spread(whole & ~mask, 0.75)) for part, mask in masks]
        masks = home(src, masks, whole & ~np.any([mask for _, mask in masks], 0))
        taken = whole
    for part, mask in masks:
        part.take_mask(src, mask)
    return taken


def home(src, masks, lost):
    """Gli orli fra un pezzo e l'altro (i quadretti veri sbordano di un pixel) vanno a chi, li' accanto, ha lo stesso colore: se no una riga nera sottile resta
    sulla pelle del vicino e girando diventa una fila di puntini."""
    ys, xs = np.nonzero(lost)
    best, owner = np.full(len(ys), 1e6), np.full(len(ys), -1)
    for k, (_, mask) in enumerate(masks):
        if not mask.any():
            continue
        dy, dx, _ = nearest(mask)
        dy, dx = dy[ys, xs], dx[ys, xs]
        off = np.abs(src[np.clip(ys + dy, 0, SIDE - 1), np.clip(xs + dx, 0, SIDE - 1), :3] - src[ys, xs, :3]).sum(1) + 0.08 * np.hypot(dy, dx) + 5.0 * (np.hypot(dy, dx) > 2.3)
        owner, best = np.where(off < best, k, owner), np.minimum(off, best)
    out = []
    for k, (part, mask) in enumerate(masks):
        mine = mask.copy()
        mine[ys[owner == k], xs[owner == k]] = True
        out.append((part, mine))
    return out


def dig(src, points, which):
    """Toglie lo sfondo rimasto in un buco: dentro il poligono, solo i colori scelti da which."""
    src[(poly_mask(points) > 0.5) & which(src[..., :3]), 3] = 0.0


class Body(rig_ant.Shell):
    """Il corpo in posa, piu' le zampe piegate come le piega il gioco."""

    def __init__(self, bones, legs):
        hung = {leg[k] for leg in legs for k in range(3)}
        for name, parent, *_ in bones:
            if parent in hung:
                hung.add(name)
        super().__init__([b for b in bones if b[0] not in hung or b[0] in {leg[k] for leg in legs for k in range(3)}])
        self.legs = legs
        self.all = {b[0]: b for b in bones}

    def bent(self, clip, done=None):
        """Per ogni zampa: dove sta il ginocchio (x, quota) e di quanto e' girata la coscia (gradi)."""
        t = clip["tracks"]
        done = done or self.pose(clip)
        n = len(np.asarray(t["body.y"]))
        get = lambda name: np.asarray(t[name], float) if name in t else np.zeros(n)
        out = {}
        for upper, lower, end, side in self.legs:
            foot = upper[:-1]
            hx, hy = self.where(done, self.parent[upper], (self.at[upper][0], rig_ant.TALL - self.at[upper][1]))
            gx, gy = self.at[end][0] - get(f"{foot}.x"), self.at[end][1] + get(f"{foot}.y")
            thigh = self.at[lower] - self.at[upper]
            a, b = np.hypot(*thigh), np.hypot(*(self.at[end] - self.at[lower]))
            far = np.maximum(np.hypot(gx - hx, gy - hy), 1.0)
            longer = np.clip(far / (a + b), 1.0, 1.4)
            a, b = a * longer, b * longer
            far = np.maximum(np.minimum(far, a + b), np.abs(a - b) + 0.5)
            bend = np.arccos(np.clip((a * a + far * far - b * b) / (2 * a * far), -1, 1))
            way = np.arctan2(gy - hy, gx - hx) - bend * side
            turn = np.degrees(way - np.arctan2(thigh[1], thigh[0]))
            out[foot] = (hx + np.cos(way) * a, hy + np.sin(way) * a, (turn + 180) % 360 - 180)
        return out


def eyes(new, near, far, skin, shade):
    """Le palpebre, due per occhio: quella di sopra scende con la sua riga sull'orlo, quella di sotto sale solo quando l'occhio si chiude
    (shut) e copre il resto del cerchio nero. Chiuso resta una riga corta quasi dritta, con un'ombra leggera sotto.
    near, far = {"top": sagoma, "low": sagoma, "line": punti, "wide": spessore, "shadow": sagoma}."""
    made = []
    for name, eye in (("near", near), ("far", far)):
        low, top = new(f"lid_low_{name}", [f"lid_low_{name}"]), new(f"lid_{name}", [f"lid_{name}"])
        for part, points in ((low, eye["low"]), (top, eye["top"])):
            part.fill(points, eye.get("skin", skin))
            for piece in eye.get("side", []):
                part.fill(piece[0] if part is top else piece[1], piece[2])
        low.fill(eye["shadow"], shade)
        top.stroke(eye["line"], eye["wide"])
        made += [low, top]
    return made


def shut(clip):
    """La palpebra di sotto segue quella di sopra solo nell'ultimo tratto: a mezz'occhio si vede ancora il suo bordo."""
    t = clip["tracks"]
    for name in ("near", "far"):
        p = np.clip((np.asarray(t[f"lid_{name}.lungo"], float) - 0.72) / 0.24, 0, 1)
        t[f"lid_low_{name}.lungo"] = p * p * (3 - 2 * p)
    return clip


def drag(values, seconds, loop):
    """Una velocita' che arriva in ritardo: la fiamma pesa poco ma non niente."""
    out, v = np.zeros(len(values)), values[0]
    share = 1.0 - np.exp(-1.0 / RATE / seconds)
    for _ in range(3 if loop else 1):
        for i, new in enumerate(values):
            v = v + (new - v) * share
            out[i] = v
    return out


def flames(body, clip, fires, title, wind=0.0016, late=0.05, shy=70.0, round_=None):
    """Le fiamme dei ginocchi: fires = {zampa: osso della fiamma}. Quanto sono grandi lo dicono le righe fire, fire_n, fire_f.
    round_ = (da, a, giri): quando la coscia fa il giro intero, la fiamma quasi spenta lo disfa in quei momenti."""
    t, s, loop = clip["tracks"], clip["seconds"], clip["loop"]
    n = len(np.asarray(t["body.y"]))
    bent = body.bent(clip)
    for foot, fire in fires.items():
        if foot not in bent:
            continue
        x, y, turn = bent[foot]
        slope = (lambda v: np.gradient(np.concatenate([v[-4:-1], v, v[1:4]]))[3:-3]) if loop else np.gradient
        vx, vy = drag(slope(x) * RATE, late, loop), drag(slope(y) * RATE, late, loop)
        if not loop:
            gate = np.clip(np.minimum(np.arange(n), np.arange(n)[::-1]) / 6.0, 0, 1)
            vx, vy = vx * gate, vy * gate
        ahead = clip.get("stride", 0.0) / s * 0.55 if loop else 0.0
        wx, wy = (ahead - vx) * wind, 1.0 - vy * wind
        lean = np.clip(np.degrees(np.arctan2(wx, np.maximum(wy, 0.35))), -shy, shy)
        long = np.clip(np.hypot(wx, np.maximum(wy, 0.5)), 0.55, 1.75)
        size = np.asarray(clip["fire"]["fire"] * clip["fire"].get(f"fire_{foot[1]}", 1.0), float)
        long, wide = long * size, np.clip(size, 0, 1.4) ** 0.6 * np.clip(1.2 - 0.2 * long, 0.8, 1.15)
        turn = np.degrees(np.unwrap(np.radians(turn)))
        if round_:
            p = np.clip((np.arange(n) / RATE - round_[0]) / (round_[1] - round_[0]), 0, 1)
            turn = turn + 360.0 * round_[2] * p * p * (3 - 2 * p)
        t[f"{fire}.giro"] = np.asarray(t.get(f"{fire}.giro", 0.0), float) - lean - turn
        add(clip, f"{fire}.lungo", long - 1.0)
        add(clip, f"{fire}.largo", wide - 1.0 + 0.4 * (long - 1.0))
    return clip


def add(clip, track, values):
    clip["tracks"][track] = np.asarray(clip["tracks"].get(track, 0.0), float) + values


def flicker(clip, licks, much=1.0):
    """Le lingue vive: licks = {osso: (gradi, allungo, giri al secondo, ritardo)}. Onde morbide, mai a scatti."""
    s, loop = clip["seconds"], clip["loop"]
    n = int(round(s * RATE)) + 1
    u = np.linspace(0, 1, n)
    gate = much * (1.0 if loop else np.clip(np.minimum(u, 1 - u) * 8, 0, 1))
    for bone, (degrees, longer, rate, late) in licks.items():
        one, two = max(round(s * rate), 1), max(round(s * rate * 1.6), 2)
        add(clip, f"{bone}.giro", gate * degrees * (0.7 * np.sin(TAU * (one * u - late)) + 0.4 * np.sin(TAU * (two * u - 1.9 * late + 0.2))))
        add(clip, f"{bone}.lungo", gate * longer * (0.7 * np.sin(TAU * (one * u - late * 1.3 + 0.3)) + 0.4 * np.sin(TAU * (two * u - late + 0.4))))


def scaled(line, times=1.0, late=0.0):
    """La stessa riga di momenti, piu' forte (o al contrario) e un po' in ritardo."""
    words = [w.split(":") for w in line.split()]
    return " ".join(f"{float(w[0]) + (late if float(w[0]) > 0 else 0.0):.3f}:{float(w[1]) * times:.2f}" for w in words)


def feet(names, x="0:0", y="0:0", late=0.02):
    """Piu' zampe che fanno la stessa cosa, ognuna un attimo dopo quella prima."""
    made = {}
    for i, foot in enumerate(names):
        made[f"{foot}_x"], made[f"{foot}_y"] = scaled(x, 1.0, late * i), scaled(y, 1.0, late * i)
    return made


def settle(body, clip, chains, when=None, room=5.0, side=0):
    """Le antenne e il terreno: chains = [ossa dalla radice alla punta]. Chi ci finirebbe dentro ci si posa sopra; when = una riga
    di momenti: 1 = cadono proprio per terra, anche se stavano per aria; side = da che parte si posano, per chi e' rovesciato (1 = verso la coda, -1 = davanti)."""
    t = clip["tracks"]
    n = len(np.asarray(t["body.y"]))
    down = np.clip(curve(clip["seconds"], when, clip["loop"]), 0, 1) if when is not None else np.zeros(n)
    for chain, blur in [(chain, blur) for blur in (1.4, 0.8, 0.5) for chain in chains]:       # le frustate svelte vogliono piu' giri
        root = body.pose(clip)[chain[0]][1]
        for i, bone in enumerate(chain):
            aim = room + np.maximum(root - room, 0.0) * (0.62, 0.14, 0.0, 0.0)[i if len(chain) > 2 else i + 1]      # cadono ad arco, non a piombo
            done = body.pose(clip)
            x0, y0, turn, _ = done[bone]
            tx, ty = body.where(done, bone, rig_ant.shell_point(body, bone))
            long = np.maximum(np.hypot(tx - x0, ty - y0), 1.0)
            now = np.arctan2(ty - y0, tx - x0)
            flat = np.arcsin(np.clip((room - y0) / long, -1, 1))
            left = np.cos(now) < 0 if side == 0 else np.full(n, side < 0)
            lie = np.arcsin(np.clip((aim - y0) / long, -1, 1))
            off, lay = (np.degrees((np.where(left, np.pi - to, to) - now + np.pi) % TAU - np.pi) for to in (flat, lie))
            fix = down * lay if blur > 1.0 else np.zeros(n)
            fix = np.where(y0 + long * np.sin(now + np.radians(fix)) < room, off, fix)
            fix = rig_ant.soft(fix, blur, clip["loop"])
            add(clip, f"{bone}.giro", fix)
    return clip


FIRES = ("fire", "fire_n", "fire_f")


def writer(r):
    """Come book, ma chi ha piu' righe sullo stesso osso le somma, e le righe del fuoco (1 = com'e' disegnato) si tengono da parte."""
    made, write = book(r)

    def hold(title, how):
        clip = made[title]
        clip["fire"] = {"fire": 1.0}
        for name, line in how.items():
            if isinstance(line, str) and not clip["loop"]:
                line = " ".join(([] if line.startswith("0:") else ["0:1"]) + [line] + ([] if float(line.split()[-1].split(":")[0]) >= clip["seconds"] - 1e-6 else [f"{clip['seconds']}:1"]))
            clip["fire"][name] = curve(clip["seconds"], line, clip["loop"])

    def do(title, *parts, **how):
        times, parts = [v for v in parts if not isinstance(v, dict)], [v for v in parts if isinstance(v, dict)]
        loop, fire = how.pop("loop", False), {k: how.pop(k) for k in FIRES if k in how}
        write(title, *times, loop=loop, **layers(how, *parts))
        hold(title, fire)
    return made, do, hold


def leash(body, clip, most):
    """Le zampe piccole non si stirano oltre most volte: se il corpo se ne va, il piede gli va dietro."""
    t = clip["tracks"]
    done = body.pose(clip)
    n = len(np.asarray(t["body.y"]))
    for upper, lower, end, _ in body.legs:
        foot = upper[:-1]
        long = np.hypot(*(body.at[lower] - body.at[upper])) + np.hypot(*(body.at[end] - body.at[lower]))
        hx, hy = body.where(done, body.parent[upper], (body.at[upper][0], rig_ant.TALL - body.at[upper][1]))
        fx, fy = (np.asarray(t.get(f"{foot}.{axis}", np.zeros(n)), float) for axis in "xy")
        gx, gy = body.at[end][0] - fx, body.at[end][1] + fy
        gap = np.maximum(np.hypot(gx - hx, gy - hy), 1.0)
        limit = most.get(foot, most["all"]) * long
        pull = np.where(gap > limit, 1 - limit / gap, 0.0)
        fx, fy = fx + (gx - hx) * pull, np.maximum(fy + (hy - gy) * pull, 0.0)
        # Se il piede e' gia' a terra e il corpo e' piu' giu' di lui, si avvicina solo di lato.
        gx, gy = body.at[end][0] - fx, body.at[end][1] + fy
        wide = np.sqrt(np.maximum(limit * limit - (gy - hy) ** 2, 1.0))
        t[f"{foot}.x"], t[f"{foot}.y"] = body.at[end][0] - np.clip(gx, hx - wide, hx + wide), fy
    return clip


def together(back, fore, x, y, start, step, times, feet=("hn", "hf"), end_x=0.0):
    """Le due zampe da salto insieme: tanti piccoli colpi uguali."""
    made = {}
    for foot in feet:
        xs, ys = [f"{start}:0"], [f"{start}:0"]
        for k in range(times):
            at = start + step * k
            xs += [f"{at + step * 0.4:.3f}:{fore}", f"{at + step * 0.8:.3f}:{back}"]
            ys += [f"{at + step * 0.4:.3f}:{y}", f"{at + step * 0.8:.3f}:0"]
        made[f"{foot}_x"], made[f"{foot}_y"] = " ".join(xs + [f"{start + step * times:.3f}:{end_x}"]), " ".join(ys + [f"{start + step * times:.3f}:0"])
    return made
