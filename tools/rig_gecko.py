"""I gechi elettrostatici, la parte comune ai tre stadi: la coda a ricciolo che si arrotola e si srotola (mai una ruota rigida) e, molle, si
posa a terra da se'; le braccia che si comandano dalla mano (dove sta, se e' appiccicata li', quanto e' girata, quanto e' chiusa); i fulmini,
una forma sola coi gomiti vivi e le punte vere. I gesti stanno in un file per carattere: rig_gecko_sticky, rig_gecko_mime, rig_gecko_wire."""

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

from rig_angler import ribbon
from rig_core import RES, SIDE, SIZE, Part, near_to, patches, poly_mask, spread
from rig_float import EVEN
from rig_four import TAU, Four, act, curve
from rig_moves import RATE, keys, paw
from rig_spines import spun, stood

FLOOR = 254.0
# Il polso e' un polso, non una ventola: la mano segue l'avambraccio e puo' piegarsi di tanto (gradi), di piu' se e' appoggiata a qualcosa.
WRIST, WRIST_HELD = 26.0, 34.0
# Quanto restano grandi i gesti scritti nei file dei caratteri: le mani, la coda che si srotola, la coda che frusta.
HANDS, UNROLL, WHIP = 0.85, 0.55, 0.7


# --- Il taglio ---

def blur(mask, much):
    return np.asarray(Image.fromarray((np.asarray(mask) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(much * RES))).astype(np.float32)


def heal(src, holes, tones, soft=5.0):
    """Quello che c'era sotto un archetto: la tinta piatta che gli sta piu' attorno, mai una sbavatura."""
    good = (src[..., 3] > 0.5) & ~spread(holes, 2.4)
    colors = np.array(tones, float) / 255
    kind = np.stack([np.abs(src[..., :3] - c).sum(-1) for c in colors]).argmin(0)
    votes = np.stack([blur(((kind == k) & good & (np.abs(src[..., :3] - c).sum(-1) < 0.3)).astype(np.float32), soft) for k, c in enumerate(colors)])
    out = src.copy()
    out[holes, :3] = colors[votes.argmax(0)][holes]
    out[holes, 3] = 1.0
    return out


def sparks(src, zones, extra=None):
    """Gli archetti azzurri dentro certe zone, col filo sfumato attorno."""
    r, g, b = src[..., 0], src[..., 1], src[..., 2]
    zone = np.zeros(src.shape[:2], bool)
    for points in zones:
        zone |= poly_mask(points) > 0.5
    blue = zone & (src[..., 3] > 0.5) & (b > 0.55) & (b > r + 0.16)
    pale = zone & (src[..., 3] > 0.5) & (src[..., :3].min(-1) > 0.72)
    near = near_to(blue, 1.2)
    return blue | (pale & near)


def unlit(src, zones, tones, keep=None, inside=None, edges=(), ink=(6, 4, 6)):
    """Il disegno senza gli archetti: {nome: zone} -> (disegno pulito, {nome: dove sono}, dove il disegno e' cambiato). keep = quello che non si tocca;
    inside = dove sotto c'e' il corpo (fuori di li' c'e' l'aria); edges = il contorno da ripassare dove un archetto lo tagliava [(punti, grossezza)]."""
    size = src.shape[:2]
    keep = np.zeros(size, bool) if keep is None else keep
    marks = {name: sparks(src, where) & ~keep for name, where in zones.items()}
    holes = np.any(list(marks.values()), 0)
    rims = near_to(holes, 1.3) & (src[..., 3] > 0.5) & (src[..., :3].max(-1) > 0.35) & ~((src[..., 2] > src[..., 0] + 0.1) & ~holes) & ~keep
    rims |= near_to(holes, 3.0) & (src[..., 3] > 0.05) & (np.maximum(src[..., 1], src[..., 2]) > src[..., 0] + 0.02) & (src[..., :3].max(-1) > 0.3) & ~keep
    clean = heal(src, holes | rims, tones)
    # I moncherini di una striscia tagliata non sono strisce: via.
    dark = (clean[..., 3] > 0.5) & (clean[..., :3].max(-1) < 0.42) & ~keep
    crumbs = np.zeros(size, bool)
    for patch in patches(dark):
        if patch.sum() < 16 * RES * RES and (patch & near_to(holes, 3.0)).any():
            crumbs |= patch
    clean = heal(clean, near_to(crumbs, 0.7) & (clean[..., 3] > 0.5) & ~keep, [c for c in tones if max(c) > 110])
    air = (holes | rims) & ~inside
    clean[air, 3] = 0.0
    line = np.zeros(size, bool)
    for points, width in edges:
        d = ImageDraw.Draw(canvas := Image.new("L", (size[1], size[0]), 0))
        d.line([(x * RES, y * RES) for x, y in points], fill=255, width=int(width * RES), joint="curve")
        line |= np.asarray(canvas) > 127
    line &= near_to(holes, 1.6) & ~keep
    clean[line] = (*(np.array(ink) / 255), 1.0)
    # Quello che resta staccato in aria (un orlo sfumato) non e' di nessuno.
    for patch in patches(clean[..., 3] > 0.05)[1:]:
        clean[patch, 3] = 0.0
    return clean, marks, holes | line | crumbs | rims


def pieces_of(coil, tail, parts, clean, u, more=0.035):
    """La coda gia' tagliata dal resto (tail) si divide nei pezzi di coil.cuts, che continuano un poco uno sotto l'altro. u = a che punto
    della strada sta ogni pixel."""
    whole = tail.real[..., 3] > 0.5
    for part, (_, a, b) in zip(parts, coil.cuts):
        part.keeps, part.grow = True, 0.0
        part.take_mask(tail.real, whole & (u >= a) & ((u < b) | (b >= 1)))
        extra = whole & (u >= a - more) & (u < b + more)
        part.under = np.where(extra[..., None], clean, 0.0)
        if a == 0.0:
            part.img = tail.img
    return parts


def off_line(x, y, line):
    """Quanto ogni pixel e' lontano da una riga spezzata."""
    out = np.full(np.shape(x), 1e9, np.float32)
    for a, b in zip(line[:-1], line[1:]):
        a, way = np.array(a, float), np.array(b, float) - np.array(a, float)
        t = np.clip(((x - a[0]) * way[0] + (y - a[1]) * way[1]) / (way @ way), 0, 1)
        out = np.minimum(out, np.hypot(x - a[0] - t * way[0], y - a[1] - t * way[1]))
    return out


def finger(w, hand, tips, *joints):
    """Un dito: la radice resta col palmo, poi segue le sue ossa una dopo l'altra. joints = i punti, dalla radice alla punta."""
    p = np.array(joints, float)
    way = p[-1] - p[0]
    long = np.hypot(*way)
    t = ((w.x - p[0][0]) * way[0] + (w.y - p[0][1]) * way[1]) / long
    held = 1 - np.clip((t + 4) / 7, 0, 1)
    middle = np.hypot(*(p[1] - p[0])) if len(p) > 2 else 1e9
    second = np.clip((t - middle + 4) / 8, 0, 1) if len(tips) > 1 else 0 * t
    w.put(hand, held).put(tips[0], (1 - held) * (1 - second))
    if len(tips) > 1:
        w.put(tips[1], (1 - held) * second)
    return w


def between(made, bones, name, ends, length, titles=None):
    """Un arco teso fra due punti: sta in mezzo, gira con loro e si allunga. ends = ((osso, punto), (osso, punto)); length = quanto e' lungo nel disegno."""
    base = {b[0]: (b[1], np.array([b[2][0], 256 - b[2][1]], float)) for b in bones}
    for title in titles or made:
        t = made[title]["tracks"]
        pivot, at, turn, big = stood(bones, t)
        a, b = (at[n] + spun((np.array([x, 256.0 - y]) - pivot[n]) * big[n], turn[n]) for n, (x, y) in ends)
        up, own = base[name]
        home = at[up] + spun((own - pivot[up]) * big[up], turn[up])
        spot, line = (a + b) / 2 - home, b - a
        way = np.degrees(np.unwrap(np.arctan2(line[:, 1], line[:, 0]) * 2) / 2)
        size = np.hypot(*line.T) / length
        t[f"{name}.x"], t[f"{name}.y"], t[f"{name}.giro"] = -spot[:, 0], spot[:, 1], way - turn[up]
        tall = np.clip(size, 0.75, 1.15)
        t[f"{name}.lungo"], t[f"{name}.largo"] = tall - 1, size - 1 + 0.4 * (tall - 1)
    return made


class Tail:
    """La coda. line = il centro, dalla radice alla punta; half = mezza larghezza alla radice e in punta; cuts = i pezzi [(nome, da, a)] in parti
    della sua lunghezza (0-1), perche' due giri vicini non si tirino la pelle a vicenda; curl = da che osso comincia il ricciolo."""

    def __init__(self, line, half, cuts, curl, parent="body", name="tail", fat=False, soft=0.0):
        self.soft = soft    # quanti fotogrammi di morbidezza quando si affloscia o si riarrotola
        self.fat = fat      # chi si avvolge stretto: conta la distanza misurata in grossezze, non in punti
        self.line = np.array(line, float)
        self.names = [f"{name}{k + 1}" for k in range(len(line) - 1)]
        self.parent, self.cuts, self.curl = parent, cuts, curl
        way = np.diff(self.line, axis=0)
        self.long = np.hypot(*way.T)
        self.at = np.concatenate([[0], np.cumsum(self.long)]) / self.long.sum()
        self.angle = np.degrees(np.unwrap(np.arctan2(-way[:, 1], way[:, 0])))
        self.half = np.interp(self.at[1:], np.linspace(0, 1, len(half)), half)

    def bones(self):
        return [(n, self.names[k - 1] if k else self.parent, tuple(self.line[k]), tuple(self.line[k + 1])) for k, n in enumerate(self.names)]

    def along(self, x, y, first=0.0, last=1.0):
        """A che punto della coda sta un punto del disegno, guardando solo un tratto."""
        u = np.linspace(max(first - 0.04, 0), min(last + 0.04, 1), 160)
        cx, cy = np.interp(u, self.at, self.line[:, 0]), np.interp(u, self.at, self.line[:, 1])
        thick = np.interp(u, (self.at[1:] + self.at[:-1]) / 2, self.half) ** 2 if self.fat else 1.0
        x, y = np.asarray(x, np.float32)[..., None], np.asarray(y, np.float32)[..., None]
        return u[(((x - cx) ** 2 + (y - cy) ** 2) / thick).argmin(-1)]

    def weigh(self, w, first=0.0, last=1.0, root=None):
        """Ogni punto segue le due ossa piu' vicine lungo la strada: la pelle si piega, non si spezza."""
        u = self.along(w.x, w.y, first, last)
        mids = (self.at[1:] + self.at[:-1]) / 2
        place = np.interp(u, mids, np.arange(len(mids)))
        for k, name in enumerate(self.names):
            w.add(name, np.clip(1 - np.abs(place - k), 0, 1))
        if root is not None:
            bone, start, end = root
            t = np.clip((u - start) / (end - start), 0, 1)
            keep = w.w.copy() * (t * t * (3 - 2 * t))[:, None]
            w.w[:] = keep
            w.add(bone, 1 - t * t * (3 - 2 * t))
        return w

    def pose(self, tracks, bones, s, loop, root, arch, coil, swing, tip, limp, lag, floor=2.6):
        """arch e coil = quanto resta arrotolata, la parte bassa e il ricciolo: 1 come nel disegno, 0 dritta, 1.4 piu' stretta. swing = gradi in
        tutto (+ = verso la testa), tip = solo la punta; limp = 1 pende e si posa a terra; root = gradi alla radice sola. lag = ogni osso arriva dopo quello prima."""
        n = len(tracks["body.y"])
        now = np.linspace(0, s, n)

        def late(v, k):
            v = np.asarray(v, float) + np.zeros(n)
            if loop:
                return np.interp((now - lag * k) % s, now, v)
            return np.interp(now - lag * k * np.clip((s - now) / 0.25, 0, 1), now, v)
        count = len(self.names)
        turn = np.zeros((count, n))
        for k in range(count):
            bend = self.angle[k] - self.angle[k - 1] if k else 0.0
            keep = late(coil if k >= self.curl else arch, k)
            share = 1.6 / count if k < count / 2 else 0.4 / count
            turn[k] = -(1 - keep) * bend + late(swing, k) * share + late(root, k) * (0.4, 0.35, 0.25, 0.0)[min(k, 3)] + (late(tip, k) * 1.0 / (count - self.curl) if k >= self.curl else 0.0)
        # Dove finisce davvero: la radice sta sul corpo, e sotto il pavimento non si va.
        pivot, at, body, big = stood(bones, tracks)
        start = np.array([self.line[0][0], 256 - self.line[0][1]])
        spot = at[self.parent] + spun((start - pivot[self.parent]) * big[self.parent], body[self.parent])
        whole, before = body[self.parent].copy(), body[self.parent].copy()
        y = spot[:, 1]
        limp, ways = np.asarray(limp, float) + np.zeros(n), []
        for k, name in enumerate(self.names):
            whole = whole + turn[k]
            way = self.angle[k] + whole
            soft = late(limp, k * 0.7) * min((k + 1.0) / 5.0, 1.0)
            down = -72.0 * np.clip((y - (256 - FLOOR) - self.half[k] - floor) / 24.0, 0, 1)
            aim = way + ((down - way + 180.0) % 360.0 - 180.0) * np.clip(soft, 0, 1)
            low = 256 - FLOOR + self.half[k] * 0.92 + floor
            most = np.clip((low - y) / self.long[k], -1, 0.985)
            least = np.degrees(np.arcsin(most))
            wrapped = (aim + 180.0) % 360.0 - 180.0
            right = np.abs(wrapped) <= 90
            fixed = np.where(right, np.maximum(wrapped, least), np.where(wrapped > 0, np.minimum(wrapped, 180 - least), np.maximum(wrapped, -180 - least)))
            fixed = np.where(np.sin(np.radians(wrapped)) < most, fixed, wrapped)
            aim = aim + fixed - wrapped
            tracks[f"{name}.giro"] = aim - self.angle[k] - before
            ways.append(aim)
            before = aim - self.angle[k]
            # Quello che ha cambiato il pavimento vale anche per le ossa dopo, solo in parte: il resto si riarrotola.
            whole = whole + (before - whole) * np.clip(np.maximum(soft, np.abs(fixed - wrapped) / 40.0), 0, 1)
            y = y + self.long[k] * np.sin(np.radians(aim))
        # Quando si affloscia o si riarrotola il pavimento la prende e la lascia di colpo: qui si ammorbidisce, se no scatta.
        # Si ammorbidisce la direzione nel mondo, non il giro contato dal corpo: cosi' resta sul pavimento anche mentre lui si ribalta.
        if limp.max() > 0 and not loop and self.soft > 0:
            bell = np.exp(-0.5 * (np.arange(-8, 9) / self.soft) ** 2)
            edge = np.clip(np.minimum(np.arange(n), np.arange(n)[::-1]) / 6.0, 0, 1)
            before = raw = body[self.parent]
            for k, name in enumerate(self.names):
                near = ways[k] - self.angle[k] - raw
                v = raw + (near + 180.0) % 360.0 - 180.0 + self.angle[k]
                raw = v - self.angle[k]
                soft = np.convolve(np.pad(v, 8, mode="edge"), bell / bell.sum(), "valid")
                now_is = v + (soft - v) * edge - self.angle[k]
                tracks[f"{name}.giro"], before = now_is - before, now_is
        return tracks


def flat(part, tone, block):
    """Dipinge un pezzo a quadretti interi e tinte piatte: tone(x, y) dice il colore di ogni quadretto (alfa 0 = niente). Il pezzo sta fra
    quelli nascosti (show_), cosi' il suo bordo resta intero anche dove da fermo lo copre una mano."""
    count = int(round(SIZE / block))
    at = (np.arange(count) + 0.5) * SIZE / count
    x, y = np.meshgrid(at, at)
    small = Image.fromarray(tone(x, y).astype(np.uint8), "RGBA")
    part.under = np.asarray(small.resize((SIDE, SIDE), Image.NEAREST)).astype(np.float32) / 255
    return part


def limb(name, bone, a, b, wide, skin, shade, dark, block, line, under=1.0, stripes=(), ink=(6, 4, 6), light=None, whole=True):
    """Un pezzo di braccio cicciotto da a a b: (contorno, pelle), due pezzi. Messi in fila prima tutti i contorni e poi tutte le pelli, spalla
    gomito e polso restano un braccio solo con una riga attorno. wide = mezza larghezza (inizio, in mezzo, fine); under = da che parte sta
    l'ombra; stripes = [(dove, quanto larga, fin dove arriva)]; whole = falso: all'inizio niente riga, perche' li' continua nel corpo."""
    a, b = np.array(a, float), np.array(b, float)
    long = np.hypot(*(b - a))
    way = (b - a) / long

    def spot(x, y):
        t = (x - a[0]) * way[0] + (y - a[1]) * way[1]
        u = np.clip(t / long, 0, 1)
        r = np.interp(u, [0, 0.5, 1], wide)
        side = ((x - a[0]) * -way[1] + (y - a[1]) * way[0]) * under
        past = np.where(t < 0, t, np.where(t > long, t - long, 0.0))
        return t, u, r, side, np.hypot(side, past)

    def rim(x, y):
        t, _, r, _, far = spot(x, y)
        on = (far <= r + line) & (whole | (t > 0))
        return np.where(on[..., None], np.array([*ink, 255]), 0)

    def flesh(x, y):
        t, u, r, side, far = spot(x, y)
        color = np.where((side > 0.34 * r)[..., None], np.array(shade), np.array(skin))
        if light is not None:
            color = np.where(((side < -0.4 * r) & (side > -0.75 * r) & (u > 0.2) & (u < 0.75))[..., None], np.array(light), color)
        for where, thick, deep in stripes:      # dal dorso verso l'ombra, a punta come quelle della schiena
            through = (side / r + 1) / 2
            half = thick / 2 * np.clip(1 - through / deep, 0, 1) ** 0.5
            color = np.where(((np.abs(t - where * long - 2.0 * through) < half) & (through < deep))[..., None], np.array(dark), color)
        return np.concatenate([color, np.where(far <= r, 255, 0)[..., None]], -1)
    return [flat(Part(f"show_{name}_{kind}", [bone], block, ink).reach(outlined=False), tone, block) for kind, tone in (("line", rim), ("skin", flesh))]


class Arm:
    """Un braccio comandato dalla mano: spalla, gomito e polso si trovano da se' (come le zampe), e si allunga un po' se serve.
    fingers = [(osso, verso dove si chiude in gradi)]; slide = il braccio e' un osso solo nascosto dietro la mano, che scorre fuori; upright = chi ha il braccio cortissimo tiene
    la mano dritta come nel disegno, e la gira al massimo di tanto (gradi)."""

    LIMB = ("x", "y", "g", "hold", "fist")

    def __init__(self, name, upper, lower, hand, fingers=(), slide=False, most=1.35, low=False, upright=0.0):
        self.name, self.upper, self.lower, self.hand, self.fingers, self.slide, self.most, self.low = name, upper, lower, hand, fingers, slide, most, low
        self.upright = upright

    def solve(self, tracks, bones, x, y, turn, hold, seconds):
        """x, y = di quanto la mano si sposta (avanti, in su) da dove la porta il corpo; hold = 1: appiccicata nel mondo, il corpo si muove e
        lei no; turn = quanto e' girata (contata dal petto, o dal mondo se appiccicata)."""
        up = {b[0]: b[1] for b in bones}
        pivot, at, giro, big = stood(bones, tracks)
        n = len(tracks["body.y"])
        full = lambda v: np.asarray(v, float) + np.zeros(n)
        x, y, turn, hold = full(x), full(y), full(turn), np.clip(full(hold), 0, 1)
        base = up[self.upper]
        carried = lambda p: at[base] + spun((p - pivot[base]) * big[base], giro[base])
        shoulder = carried(pivot[self.upper]) + np.stack([-full(tracks.get(f"{self.upper}.x", 0.0)), full(tracks.get(f"{self.upper}.y", 0.0))], 1)
        wrist = pivot[self.hand]
        goal = carried(wrist) * (1 - hold)[:, None] + wrist * hold[:, None] + np.stack([-x, y], 1)
        wanted = giro[base] * (1 - hold) + turn
        line = goal - shoulder
        far = np.maximum(np.hypot(*line.T), 1.0)
        if self.slide:
            rest = wrist - pivot[self.upper]
            end = np.array([next(b[3] for b in bones if b[0] == self.upper)][0], float)
            whole = np.hypot(*(np.array([end[0], 256 - end[1]]) - pivot[self.upper]))
            a = np.degrees(np.arctan2(line[:, 1], line[:, 0]) - np.arctan2(rest[1], rest[0]))
            a = eased(turned_on((a + 180.0) % 360.0 - 180.0), seconds, 0.05)
            tracks[f"{self.upper}.giro"] = turned_on(a - giro[base])
            longer = np.clip(far / whole, 1.0, self.most)
            goal = shoulder + line * (np.minimum(far, whole * self.most) / far)[:, None]
            tracks[f"{self.upper}.lungo"] = longer - 1
            tracks[f"{self.upper}.largo"] = 0.4 * (longer - 1) - 0.12 * (longer - 1)
            home = shoulder + spun(rest * np.stack([np.ones(n), longer], 1), a)
            off = goal - home
            tracks[f"{self.hand}.x"], tracks[f"{self.hand}.y"] = -off[:, 0], off[:, 1]
            tracks[f"{self.hand}.giro"] = turned_on(self.palm(wanted, a, giro[base], hold, seconds) - a)
            return tracks
        # Quando la mano passa a un dito dalla spalla il braccio si ribalterebbe in un fotogramma: li' fa il giro piu' piano.
        angle = np.unwrap(np.arctan2(line[:, 1], line[:, 0]))
        rate = eased(np.abs(np.gradient(angle)) * (n - 1) / seconds, seconds, 0.03)
        angle = angle + (eased(angle, seconds, 0.05) - angle) * np.clip((rate - 14.0) / 20.0, 0, 1)
        line = np.stack([np.cos(angle), np.sin(angle)], 1) * far[:, None]
        thigh, shin = pivot[self.lower] - pivot[self.upper], pivot[self.hand] - pivot[self.lower]
        la, lb = np.hypot(*thigh), np.hypot(*shin)
        rest = pivot[self.hand] - pivot[self.upper]
        side = np.sign(rest[0] * thigh[1] - rest[1] * thigh[0]) or 1.0       # da che parte sta il gomito nel disegno
        reach = (la + lb) * 0.9995
        far = np.minimum(far, reach * self.most)
        longer = np.maximum(far / reach, 1.0)
        a, b = la * longer, lb * longer
        far = np.maximum(far, np.abs(a - b) + 0.5)
        along = (a * a + far * far - b * b) / (2 * far)
        high = np.sqrt(np.maximum(a * a - along * along, 0.0))
        way = line / np.maximum(np.hypot(*line.T), 1e-6)[:, None]
        goal = shoulder + way * far[:, None]
        # low = il gomito sta sempre sotto: quando la mano passa sopra la spalla il braccio si accorcia e si riapre dall'altra parte.
        turned = np.clip(way[:, 0] * 2.2 * np.sign(rest[0]), -1, 1) if self.low else 1.0
        if self.upright:    # il gomito si vede solo dov'e' disegnato: appena la mano si sposta il braccio e' una riga sola, che non si ribalta
            still = spun(np.broadcast_to(rest * big[base], (n, 2)), giro[base])
            turned = np.clip(1 - np.hypot(*(way * far[:, None] - still).T) / 16.0, 0, 1)
        along = along * np.abs(turned) + 0.5 * far * (1 - np.abs(turned))
        elbow = shoulder + way * along[:, None] + np.stack([-way[:, 1], way[:, 0]], 1) * (high * side * turned)[:, None]
        first = np.arctan2(elbow[:, 1] - shoulder[:, 1], elbow[:, 0] - shoulder[:, 0])
        second = np.arctan2(goal[:, 1] - elbow[:, 1], goal[:, 0] - elbow[:, 0])
        sizes = np.maximum(np.hypot(*(elbow - shoulder).T) / la, 0.3), np.maximum(np.hypot(*(goal - elbow).T) / lb, 0.3)
        before = giro[base]
        for bone, angle, part, size in ((self.upper, first, thigh, sizes[0]), (self.lower, second, shin, sizes[1])):
            whole = np.degrees(angle - np.arctan2(part[1], part[0]))
            local = eased(turned_on(whole), seconds, 0.03) - before
            tracks[f"{bone}.giro"] = turned_on(local)
            before = before + tracks[f"{bone}.giro"]
            # Si allunga tutto insieme, e resta quasi della stessa grossezza.
            tracks[f"{bone}.lungo"], tracks[f"{bone}.largo"] = stretched(part, size)
        tracks[f"{self.hand}.giro"] = turned_on(self.palm(wanted, before, giro[base], hold, seconds) - before)
        return tracks

    def lowest(self, tracks, bones):
        """Quanto sta in basso la punta piu' bassa della mano, dita comprese."""
        pivot, at, turn, big = stood(bones, tracks)
        ends = {b[0]: np.array([b[3][0], 256.0 - b[3][1]], float) for b in bones}
        names = [self.hand] + [n for one, _ in self.fingers for n in one if n in at]
        return np.min([(at[n] + spun((ends[n] - pivot[n]) * big[n], turn[n]))[:, 1] for n in names], 0)

    def palm(self, wanted, arm, chest, hold, seconds):
        """Come sta la mano nel mondo: segue l'avambraccio (o il petto, se il braccio e' cortissimo) e non gira mai di scatto, nemmeno quando
        passa vicino alla spalla e il braccio si ribalta."""
        if self.upright:
            return chest + self.upright * np.tanh((wanted - chest) / self.upright)
        whole = np.degrees(np.unwrap(np.radians(arm + (WRIST + WRIST_HELD * hold) * np.sin(np.radians(wanted - arm)))))
        whole = whole - 360.0 * np.round((whole[0] - arm[0]) / 360.0)
        return eased(whole, seconds, 0.04)

    def close(self, tracks, how, apart=None):
        """La mano: 0 com'e' nel disegno, 1 = pugno (le dita si arrotolano sul palmo), sotto zero = spalancata. apart = {osso: quanto in piu'}."""
        for names, inward in self.fingers:
            for k, name in enumerate(names):
                much = how + (apart or {}).get(name, 0.0)
                small = 1 - np.clip(much, 0, 1.2) * (0.26 if k == 0 and len(names) > 1 else 0.5) + np.clip(-much, 0, 1) * 0.12
                tracks[f"{name}.giro"] = tracks.get(f"{name}.giro", 0.0) + inward * much * (1.0 if k == 0 else 1.6)
                tracks[f"{name}.lungo"] = small - 1
                tracks[f"{name}.largo"] = EVEN * (small - 1)
        return tracks


class SideArm(Arm):
    """Un braccio di chi mostra sempre il palmo a chi guarda (geco 2 e 3). Si apre e si chiude di lato, dalla sua parte, come in un saluto: mai
    davanti al petto, perche' li' il palmo dovrebbe girare come una ventola. Si comanda dalla spalla: open = quanti gradi il braccio si apre
    in fuori da come sta nel disegno, fore = quanto l'avambraccio (contati nel mondo, tutti e due: se il busto si piega le braccia pendono lo
    stesso); turn = il polso, poco; long = quanto si allunga. hold = 1: la mano e' piantata per terra, spostata di (x, y) da com'e' nel disegno."""

    LIMB = ("open", "fore", "turn", "long", "hold", "x", "y", "fist")
    LEAST, MOST = -50.0, 125.0
    STEADY = 0.3      # quanto la mano resta dritta mentre l'avambraccio gira

    def __init__(self, name, upper, lower, hand, fingers, out, most=1.15):
        super().__init__(name, upper, lower, hand, fingers, most=most)
        self.out = out      # da che parte ci si apre: 1 = verso destra nel foglio, -1 = verso sinistra

    def solve(self, tracks, bones, open_, fore, turn, long, hold, x, y, seconds):
        up = {b[0]: b[1] for b in bones}
        pivot, at, giro, _ = stood(bones, tracks)
        n = len(tracks["body.y"])
        full = lambda v: np.asarray(v, float) + np.zeros(n)
        open_, fore, turn, long, hold, x, y = (full(v) for v in (open_, fore, turn, long, hold, x, y))
        if open_.min() < self.LEAST or open_.max() > self.MOST:
            raise ValueError(f"{self.name}: il braccio si apre da {open_.min():.0f} a {open_.max():.0f} gradi, passerebbe davanti al corpo")
        first, second = self.out * open_, self.out * fore
        size = 1 + long
        if hold.max() > 0:
            thigh, shin = pivot[self.lower] - pivot[self.upper], pivot[self.hand] - pivot[self.lower]
            la, lb = np.hypot(*thigh), np.hypot(*shin)
            line = pivot[self.hand] + np.stack([-x, y], 1) - at[self.upper]
            far = np.clip(np.hypot(*line.T), abs(la - lb) + 1.0, (la + lb) * self.most)
            longer = np.maximum(far / ((la + lb) * 0.999), 1.0)
            a, b = la * longer, lb * longer
            way = np.arctan2(line[:, 1], line[:, 0])
            high = np.arccos(np.clip((a * a + far * far - b * b) / (2 * a * far), -1, 1))
            low = np.arccos(np.clip((b * b + far * far - a * a) / (2 * b * far), -1, 1))
            near = lambda v, part: (np.degrees(v - np.arctan2(part[1], part[0])) + 180.0) % 360.0 - 180.0
            first = first + (near(way + self.out * high, thigh) - first) * hold      # il gomito sta sempre in fuori
            second = second + (near(way - self.out * low, shin) - second) * hold
            size = size + (longer - size) * hold
        first, second = eased(first, seconds, 0.025), eased(second, seconds, 0.035)
        palm = eased(second - np.clip(self.STEADY * second, -WRIST, WRIST) + self.out * np.clip(turn, -WRIST, WRIST), seconds, 0.03)
        before = giro[up[self.upper]]
        for bone, whole, end in ((self.upper, first, self.lower), (self.lower, second, self.hand)):
            tracks[f"{bone}.giro"] = whole - before
            before = whole
            tracks[f"{bone}.lungo"], tracks[f"{bone}.largo"] = stretched(pivot[end] - pivot[bone], size)
        tracks[f"{self.hand}.giro"] = palm - before
        return tracks


def stretched(part, size):
    """Un osso lungo size volte tanto ma quasi grosso uguale: le due misure sono quelle del foglio, quindi dipende da come sta disegnato."""
    flat = abs(part[0]) / np.hypot(*part)
    thin = 1 - 0.35 * (np.minimum(size, 1.6) - 1)
    wide, tall = flat ** 2 * size + (1 - flat ** 2) * thin, (1 - flat ** 2) * size + flat ** 2 * thin
    even = 0.55
    wide, tall = wide + (size - wide) * even, tall + (size - tall) * even
    return tall - 1, wide - 1 + 0.4 * (tall - 1)


def eased(v, seconds, much):
    """Una riga senza scatti (much = secondi); in cima e in fondo resta quella vera."""
    n = len(v)
    wide = much * (n - 1) / seconds
    reach = int(np.ceil(3 * wide))
    bell = np.exp(-0.5 * (np.arange(-reach, reach + 1) / wide) ** 2)
    soft = np.convolve(np.pad(v, reach, mode="edge"), bell / bell.sum(), "valid")
    edge = np.clip(np.minimum(np.arange(n), np.arange(n)[::-1]) / max(2 * wide, 1.0), 0, 1)
    return v + (soft - v) * edge


def turned_on(v):
    """Gradi di seguito, senza salti di un giro: se alla fine ne resta uno intero lo toglie il gioco (RigBody)."""
    v = np.degrees(np.unwrap(np.radians(v)))
    return v - 360.0 * np.round(v[0] / 360.0)


def around_one(s, how, loop):
    """Un canale che da fermo vale 1: comincia e finisce li' anche se la riga non lo dice."""
    if isinstance(how, list):
        return around_one(s, how[0], loop) + sum(curve(s, one, loop) for one in how[1:])
    if isinstance(how, str) and not loop:
        spots = how.split()
        first, last = (float(p.lstrip("^").split(":")[0].split("~")[0]) for p in (spots[0], spots[-1]))
        how = ("0:1 " if first > 0 else "") + how + (f" {s}:1" if last < s - 1e-6 else "")
    return curve(s, how, loop)


class Gecko(Four):
    """Un corpo di geco: i movimenti si scrivono come in rig_four (act), piu' le braccia (near_x, near_y, near_g, near_hold, near_fist, e lo
    stesso con far_) e la coda (arch, coil, swing, tip, limp). lie = i punti che non vanno sotto terra [(punto, osso)]."""

    TAIL = {"root": 0.0, "arch": 1.0, "coil": 1.0, "swing": 0.0, "tip": 0.0, "limp": 0.0}

    def __init__(self, bones, tail, near, far, lie, middle=None, lag=0.03, sides=None, **how):
        super().__init__(bones, middle=middle, whip=[0.0] * len(tail.names), **how)
        self.bones, self.coil, self.arms, self.lie, self.lag = bones, tail, {"near": near, "far": far}, lie, lag
        self.sides = sides or {}      # {movimento: cosa fanno le braccia}, per chi le tiene in una tabella a parte
        self.said, self.made, self.more = {}, {}, {}

    def do(self, title, s, beats=None, loop=False, **how):
        how.update(self.sides.get(title, {}))
        self.said[title] = (s, beats, loop, how)
        body, mine = dict(how), {}
        for name, always in self.TAIL.items():
            mine[name] = (around_one if always else curve)(s, body.pop(name, always), loop)
        lag = body.pop("lag", self.lag)
        for arm, side in self.arms.items():
            for what in side.LIMB:
                mine[f"{arm}_{what}"] = curve(s, body.pop(f"{arm}_{what}", 0.0), loop)
            mine[f"{arm}_apart"] = {bone: curve(s, line, loop) for bone, line in body.pop(f"{arm}_apart", {}).items()}
        clip = act(self, s, beats, loop, **body)
        for name in mine:
            if name.endswith(("_x", "_y")) and not clip["loop"] and not isinstance(self.arms[name.split("_")[0]], SideArm):      # nei passi la mano e' un piede: il suo passo non si tocca
                mine[name] = HANDS * mine[name]
        if title not in ("cade", "si_rialza", "stanco"):
            mine["limp"] = 0.45 * mine["limp"]      # da svegli non la butta per terra
        for name in ("arch", "coil"):
            mine[name] = 1.0 + UNROLL * (mine[name] - 1.0)
        for name in ("root", "swing", "tip"):
            mine[name] = WHIP * mine[name]
        self.made[title] = clip
        self.more[title] = (mine, lag)
        return clip

    def rise(self, title, lying, s, leave=(0.14, 0.5), leaves=None, **how):
        """Si rialza: comincia da come e' caduto, e ogni cosa torna a posto; leaves = {cosa: (da, a)} chi parte prima o dopo."""
        _, _, _, fell = self.said[lying]
        how.update(self.sides.pop(title, {}))
        full = {}
        for name, line in fell.items():
            if name in ("lag", "wags"):
                continue
            if name.endswith("_apart"):
                a, b = (leaves or {}).get(name[:-6] + "_fist", leave)
                ends = {bone: float(np.atleast_1d(curve(self.said[lying][0], v))[-1]) for bone, v in line.items()}
                how[name] = {**{bone: keys(s, [(0, end), (a, end), (b, 0.0), (s, 0.0)]) for bone, end in ends.items()}, **how.get(name, {})}
                continue
            end = float(np.atleast_1d(curve(self.said[lying][0], line))[-1])
            rest = self.TAIL.get(name, 0.0)
            if abs(end - rest) < 1e-6 and name not in how:
                continue
            a, b = (leaves or {}).get(name, leave)
            full[name] = keys(s, [(0, end), (a, end), (b, rest), (s, rest)])
        for name, line in how.items():
            full[name] = [full[name], line] if name in full else line
        return self.do(title, s, None, **full)

    def gait(self, title, s, starts, ground, stride, high, curl=14.0, late=0.8, lift=None, ahead=0.0, **how):
        """Un passo: starts = quando si posa ogni zampa, nell'ordine di self.feet."""
        clip = self.do(title, s, None, True, **how)
        for foot, start in zip(self.feet, starts):
            for what, values in paw(s, start, ground, stride, high, curl, late).items():
                clip["tracks"][f"{foot}.{what}"] = values + (ahead if what == "x" else 0.0)
        clip["stride"] = stride / ground
        return clip

    def finish(self, skip=()):
        """In fila: il corpo sopra il pavimento, le braccia dove vanno le mani, la coda."""
        for title, clip in self.made.items():
            t, s, loop = clip["tracks"], clip["seconds"], clip["loop"]
            mine, lag = self.more[title]
            pivot, at, turn, big = stood(self.bones, t)
            low = np.min([(at[n] + spun((np.array([x, 256.0 - y]) - pivot[n]) * big[n], turn[n]))[:, 1] for (x, y), n in self.lie], 0)
            lift = np.maximum(256.0 - FLOOR + 1.0 - low, 0.0)
            if lift.max() > 0:
                wide = np.max([np.roll(np.pad(lift, 3, mode="wrap" if loop else "edge"), k)[3:-3] for k in (-2, -1, 0, 1, 2)], 0)
                lift = np.convolve(np.pad(wide, 2, mode="edge"), np.ones(5) / 5, "valid")
                t["body.y"] = t["body.y"] + lift
            for name, arm in self.arms.items():
                want = {w: np.asarray(mine[f"{name}_{w}"], float) for w in arm.LIMB if w != "fist"}
                open_hand = {f"{n}.giro": t.get(f"{n}.giro", 0.0) for one, _ in arm.fingers for n in one}
                for _ in range(6):      # le dita che finirebbero nel terreno alzano la mano
                    t.update(open_hand)
                    arm.solve(t, self.bones, *want.values(), s)
                    arm.close(t, mine[f"{name}_fist"], mine[f"{name}_apart"])
                    sunk = np.maximum(256.0 - FLOOR + (7.0 if isinstance(arm, SideArm) else 4.0) - arm.lowest(t, self.bones), 0.0)
                    if sunk.max() < 0.5:
                        break
                    want["y"] = want["y"] + sunk
                    if "fore" in want:
                        want["fore"] = want["fore"] + 1.1 * sunk
            self.coil.pose(t, self.bones, s, loop, *(mine[k] for k in self.TAIL), lag)
        return self.made


# --- I fulmini ---

def zigzag(start, end, steps, much, seed=1):
    """Una riga spezzata coi gomiti da una parte e dall'altra, mai uguali."""
    a, b = np.array(start, float), np.array(end, float)
    way = b - a
    side = np.array([-way[1], way[0]]) / np.hypot(*way)
    dice = np.random.RandomState(seed)
    out = [tuple(a)]
    for k in range(1, steps):
        u = (k + dice.uniform(-0.18, 0.18)) / steps
        out.append(tuple(a + way * u + side * much * (1 if k % 2 else -1) * dice.uniform(0.7, 1.15)))
    return out + [tuple(b)]


def lightning(part, line, wide, tones, rim=4.0, branches=(), belly=0.35):
    """Una saetta piena: nasce a punta, e' piu' larga a un certo punto (belly) e finisce a punta. tones = (contorno, colore, chiaro, cuore)."""
    layers = [(tones[0], 1.0, rim * 2), (tones[1], 1.0, 0.0), (tones[2], 0.66, 0.0), (tones[3], 0.34, 0.0)]
    for color, share, more in layers:
        for points, first, whole in [(line, wide, True)] + [(b, w, False) for b, w in branches]:
            if whole:
                width = lambda t, f=first: f * share * np.interp(t, [0, belly, 1], [0.05, 1, 0]) + more * np.interp(t, [0, 0.06, 0.9, 1], [0.2, 1, 0.8, 0.1])
            else:
                width = lambda t, f=first: f * share * (1 - t) + more * np.interp(t, [0, 0.7, 1], [1, 0.8, 0.1])
            part.fill(ribbon(points, width, ([0, 1], [1, 1])), color)
    return part


def spiky(center, long, short, count, seed=3, turn=0.0, flat=1.0):
    """Una stella storta, di scarica: punte lunghe e corte che non si somigliano."""
    dice = np.random.RandomState(seed)
    out = []
    for k in range(count * 2):
        a = np.pi * (k + dice.uniform(-0.18, 0.18)) / count + np.radians(turn)
        r = long * dice.uniform(0.72, 1.0) if k % 2 == 0 else short * dice.uniform(0.9, 1.1)
        out.append((center[0] + r * np.cos(a), center[1] - r * np.sin(a) * flat))
    return out


def flicker(made, names, off=(), rate=9.0, seed=0, share=0.62):
    """Gli archetti piccoli attorno al corpo: si accendono e si spengono a scatti, mai tutti insieme. off = {movimento: [(da, a)]} spenti."""
    for title, clip in made.items():
        n = len(clip["tracks"]["body.y"])
        now = np.linspace(0, clip["seconds"], n)
        for k, name in enumerate(names):
            dice = np.random.RandomState(seed + 17 * k + len(title))
            count = max(int(round(rate * clip["seconds"])), 1)
            on = dice.uniform(size=count) < share
            seen = on[np.minimum((now / clip["seconds"] * count).astype(int), count - 1)]
            for a, b in (off or {}).get(title, ()):
                seen &= ~((now >= a) & (now <= b))
            clip["tracks"][f"{name}.via"] = np.where(seen, 0.0, 1.0)
            if clip["loop"]:
                clip["tracks"][f"{name}.via"][-1] = clip["tracks"][f"{name}.via"][0]
    return made


def pulse(made, name, much=0.06, times=2.2):
    """Un disco che respira di luce, sopra a quello che gli fa fare il gesto."""
    for clip in made.values():
        t = clip["tracks"]
        n = len(t["body.y"])
        turns = max(round(times * clip["seconds"]), 1)
        wavy = much * np.sin(TAU * turns * np.linspace(0, 1, n))
        t[f"{name}.lungo"] = t.get(f"{name}.lungo", 0.0) + wavy
        t[f"{name}.largo"] = t.get(f"{name}.largo", 0.0) + EVEN * wavy
    return made


def away(made, *names):
    """Pezzi che servono solo a tenere il posto (il braccio del disegno, rifatto pulito): non si vedono mai."""
    for clip in made.values():
        for name in names:
            clip["tracks"][f"{name}.via"] = np.ones(len(clip["tracks"]["body.y"]))
    return made


def even(name, how):
    """Un osso che cresce o si stringe tutto intero."""
    if isinstance(how, list):
        return {f"{name}_lungo": how, f"{name}_largo": [scale(one) for one in how]}
    return {f"{name}_lungo": how, f"{name}_largo": scale(how)}


def scale(how, much=EVEN):
    from rig_four import scaled
    return scaled(how, much) if isinstance(how, str) else (lambda p: much * how(p)) if callable(how) else much * how


def way_of(bones, legs):
    """Da che parte sta il ginocchio nel disegno, per LEGS."""
    at = {b[0]: np.array(b[2], float) for b in bones}
    out = []
    for a, b, c in legs:
        hip, knee, foot = (at[n] * (1, -1) for n in (a, b, c))
        line, thigh = foot - hip, knee - hip
        out.append((a, b, c, 1 if line[0] * thigh[1] - line[1] * thigh[0] < 0 else -1))
    return out
