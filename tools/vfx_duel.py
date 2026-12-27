"""I colpi del duello col boss, per il forno (docs/PIANO_ANIMAZIONI_DUELLO.md).

Nella partita si guarda dall'alto e i nemici sono alti quanto i mostri; nel
duello la camera e' quasi rasoterra e il boss e' alto 6 unita' (96 pixel).
Questi disegni sono fatti per lui: in piedi, in scala col suo corpo, con (0, 0)
fra i suoi piedi e il petto attorno a y = -52. Chi colpisce arriva da sinistra.

BITE e' il momento in cui il colpo tocca: il gioco fa partire il disegno
altrettanto prima dell'impatto. DUEL_HITS, in fondo, dice quale mossa usa quale
colpo e come reagisce il boss; lo scrive nei dati tools/link_duel_hits.py.
"""

import math

import numpy as np

from vfx_core import *  # noqa: F401,F403 - gli strumenti di disegno
from vfx_lines import Effect, arc, capsule, star, zigzag
from vfx_volume import Emitter, around

CHEST = -52.0


def clamp01(value):
    return min(max(value, 0.0), 1.0)


class Hit(Effect):
    """Base dei colpi sul boss."""

    SIZE = (176, 136)
    ORIGIN = (88, 126)
    RADIUS = 2.0
    SECONDS = 0.75
    BITE = 0.1
    FADE = 0.22
    PREVIEW = "fire"
    # I colpi dopo il primo dentro il disegno: il boss li sente uno per uno.
    BEATS = ()

    def after(self, late=0.0):
        """Secondi dal colpo (o da late dopo il colpo)."""
        return self.t - self.BITE - late

    def shown(self):
        return 1.0 - clamp01((self.t - self.SECONDS + self.FADE) / (self.FADE - 0.03))


def pop(frame, x, y, u, arm=18, reach=30.0, seconds=0.12):
    """Il lampo di un colpo a segno: una stella che si chiude e la luce attorno."""
    if 0.0 <= u < seconds:
        left = 1.0 - u / seconds
        star(frame, x, y, max(2, arm * left))
        frame.disc(x, y, 5.0 * left, 7)
        frame.glow(x, y, reach, 0.8 * left)


def gash(frame, x0, y0, x1, y1, wide, bend, head, tail=0.0, alpha=1.0, bands=((1.0, 2), (0.68, 4), (0.34, 7))):
    """Un taglio curvo che si assottiglia alle punte. head e tail (0-1): fin dove
    e' arrivato e da dove si e' gia' richiuso. bands: (parte della larghezza, gradino)."""
    if head <= tail:
        return
    dx, dy = x1 - x0, y1 - y0
    length = math.hypot(dx, dy)
    nx, ny = -dy / length, dx / length
    u = ((frame.px - x0) * dx + (frame.py - y0) * dy) / (length * length)
    off = (frame.px - x0) * nx + (frame.py - y0) * ny - bend * 4.0 * u * (1.0 - u)
    span = np.clip((u - tail) / max(head - tail, 0.01), 0.0, 1.0)
    half = wide * 0.5 * np.sin(np.pi * span) ** 0.7
    inside = (u >= tail) & (u <= head)
    for share, step in bands:
        frame.fill(inside & (np.abs(off) <= half * share + (0.4 if share > 0.5 else 0.0)), step, MAIN, alpha)


def oval(frame, cx, cy, rx, ry, thick, step, ramp=MAIN, alpha=1.0):
    """Un anello in piedi, stretto o largo a piacere."""
    if rx < 1.0 or ry < 1.0:
        return
    dist = np.hypot((frame.px - cx) / rx, (frame.py - cy) / ry)
    frame.fill(np.abs(dist - 1.0) * min(rx, ry) <= thick * 0.5, step, ramp, alpha)


def lightning(frame, seed, x0, y0, x1, y1, jag, parts, thick, alpha=1.0):
    points = zigzag(seed, x0, y0, x1, y1, jag, parts)
    for half, step in ((thick, 3), (thick * 0.6, 5)):
        for (ax, ay), (bx, by) in zip(points, points[1:]):
            capsule(frame, ax, ay, bx, by, half, step, MAIN, alpha)
    for (ax, ay), (bx, by) in zip(points, points[1:]):
        frame.line(ax, ay, bx, by, 7, MAIN, alpha)


def spray(seed, count, x, y, push, up, delay, kind=SPARK, ramp=MAIN, steps=(6, 7), side=0.0, life=(0.25, 0.5), size=(1,)):
    """Schegge che saltano dal punto (x, y) (y in su). side: quanto vanno verso destra."""
    r = Rng(seed)
    out = Emitter()
    for _ in range(count):
        turn = around(r)
        force = r.range(*push)
        out.add(kind, (x + r.range(-5, 5), y + r.range(-6, 6), 2), (math.cos(turn) * force + side, r.range(*up), math.sin(turn) * force * 0.7), r.range(*life), r.pick(list(size)), ramp, step=r.pick(list(steps)), delay=delay + r.range(0.0, 0.03))
    return out


def join(*parts):
    out = Emitter()
    for one in parts:
        out.items.extend(one.items)
    return out


# ---------------------------------------------------------------------------
# Morsi e artigli
# ---------------------------------------------------------------------------

class MawHit(Hit):
    """Chomp: due fauci grandi quanto il busto si chiudono sul boss da sopra e da sotto, e lo strattonano."""

    BITE = 0.2
    SECONDS = 0.85
    BEATS = (0.36,)

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        shut = clamp01((self.t - 0.1) / (self.BITE - 0.1)) ** 2
        chew = math.sin(clamp01((u - 0.16) / 0.2) * math.pi)
        gap = 34.0 * (1.0 - shut) + 5.0 * chew
        tug = -7.0 * math.sin(clamp01(u / 0.3) * math.pi) + (math.sin(self.t * 80.0) * 1.5 if 0.0 < u < 0.25 else 0.0)
        out = ease_out(self.t / 0.1)
        wide = 46.0 * out
        across = np.clip((frame.px - tug) / wide, -1.0, 1.0)
        inside = np.abs(frame.px - tug) <= wide
        for way in (-1, 1):  # sopra, sotto
            deep, thick = (24.0, 15.0) if way < 0 else (19.0, 11.0)
            # La gengiva e' un arco: chiusa, la bocca ha la forma di un occhio pieno di denti.
            far = (frame.py - CHEST) * way - gap - deep * (1.0 - across ** 2)
            band = thick * np.sqrt(1.0 - across ** 2) + 1.5
            frame.fill(inside & (far >= -1.5) & (far <= band + 1.5), 5, MAIN, alpha)
            frame.fill(inside & (far >= 0.0) & (far <= band), 1, MAIN, alpha)
            frame.fill(inside & (far >= band * 0.55) & (far <= band * 0.85), 3, MAIN, alpha)
            for k in range(8):
                share = (k - 3.5 + (0.5 if way > 0 else 0.0)) / 4.3
                if abs(share) > 0.88:
                    continue
                x = tug + share * wide
                base = CHEST + way * (gap + deep * (1.0 - share * share) + 1.0)
                fang = (deep * 1.55 if k in (2, 5) else deep * 1.0) * (1.0 - 0.5 * share * share) * out
                tip = x - share * 5.0
                frame.tri(x - 6.0, base, x + 6.0, base, tip, base - way * fang, 4, GREY, alpha)
                frame.tri(x - 4.6, base, x + 3.4, base, tip, base - way * (fang - 2.5), 7, GREY, alpha)
        for x in (-24, 0, 24):
            pop(frame, x, CHEST, u - 0.01, 17, 28.0)
        pop(frame, 0, CHEST, u - 0.36, 15, 28.0)

    @staticmethod
    def particles():
        return spray(501, 34, 0, 52, (50, 150), (-20, 170), MawHit.BITE + 0.01)


def jaws(frame, x, y, wide, deep, gap, alpha):
    """Due file di denti che si chiudono attorno a (x, y)."""
    across = np.clip((frame.px - x) / max(wide, 0.1), -1.0, 1.0)
    inside = np.abs(frame.px - x) <= wide
    for way in (-1, 1):
        far = (frame.py - y) * way - gap - deep * (1.0 - across ** 2)
        band = deep * 0.62 * np.sqrt(1.0 - across ** 2) + 1.5
        frame.fill(inside & (far >= -1.2) & (far <= band + 1.2), 5, MAIN, alpha)
        frame.fill(inside & (far >= 0.0) & (far <= band), 1, MAIN, alpha)
        frame.fill(inside & (far >= band * 0.5) & (far <= band * 0.82), 3, MAIN, alpha)
        for k in range(6):
            share = (k - 2.5 + (0.5 if way > 0 else 0.0)) / 3.3
            if abs(share) > 0.88:
                continue
            fx, base = x + share * wide, y + way * (gap + deep * (1.0 - share * share) + 1.0)
            fang = deep * (1.6 if k in (1, 4) else 1.1) * (1.0 - 0.5 * share * share)
            half = wide * 0.13
            frame.tri(fx - half, base, fx + half, base, fx - share * 3, base - way * fang, 4, GREY, alpha)
            frame.tri(fx - half * 0.72, base, fx + half * 0.5, base, fx - share * 3, base - way * (fang - 2), 7, GREY, alpha)


class FeastHit(Hit):
    """Feast: tre morsi larghi, in alto, in basso e poi in mezzo, sempre piu' grandi: il boss viene mangiato a bocconi."""

    BITE = 0.14
    SECONDS = 0.95
    BEATS = (0.17, 0.36)
    # Dove, quanto larga la bocca, quanto fonda.
    SPOTS = ((-17, CHEST - 17, 25.0, 11.0), (17, CHEST + 15, 28.0, 12.0), (0, CHEST, 45.0, 18.0))

    def draw(self, frame):
        for (x, y, wide, deep), beat in zip(self.SPOTS, (0.0,) + self.BEATS):
            u = self.t - self.BITE - beat
            if u < -0.12:
                continue
            shut = clamp01((u + 0.12) / 0.12) ** 2
            last = beat == self.BEATS[-1]
            alpha = clamp01((u + 0.12) / 0.04) * (1.0 - clamp01((u - (0.2 if last else 0.1)) / 0.14))
            if alpha <= 0.0:
                continue
            tug = 3.0 * math.sin(u * 60.0) * clamp01(1.0 - u / 0.16) if u > 0.0 else 0.0
            jaws(frame, x + tug, y, wide * ease_out((u + 0.12) / 0.08), deep, deep * 1.7 * (1.0 - shut), alpha)
            pop(frame, x, y, u, 22 if last else 14, 30.0)

    @staticmethod
    def particles():
        return join(*[spray(521 + n, 24 if n == 2 else 13, x, -y, (50, 150), (-30, 150), FeastHit.BITE + beat + 0.01, side=26) for n, ((x, y, _w, _d), beat) in enumerate(zip(FeastHit.SPOTS, (0.0,) + FeastHit.BEATS))])


class LatchHit(MawHit):
    """Latch On: le fauci si chiudono sul boss e non mollano: restano serrate e tirano, a destra e a sinistra."""

    SECONDS = 1.35
    BEATS = (0.34, 0.64)

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        shut = clamp01((self.t - 0.1) / (self.BITE - 0.1)) ** 2
        gap = 34.0 * (1.0 - shut)
        # Il tiro alla fune: tre strattoni che si smorzano.
        tug = 9.0 * math.sin(u * 21.0) * clamp01(1.0 - u / 1.0) if u > 0.0 else 0.0
        lean = 0.12 * math.sin(u * 21.0 + 0.8) * clamp01(1.0 - u / 1.0) if u > 0.0 else 0.0
        out = ease_out(self.t / 0.1)
        wide = max(38.0 * out, 0.1)
        px, py = frame.px - tug, frame.py - CHEST
        px, py = px * math.cos(lean) + py * math.sin(lean), py * math.cos(lean) - px * math.sin(lean)
        across = np.clip(px / wide, -1.0, 1.0)
        inside = np.abs(px) <= wide
        for way in (-1, 1):
            deep, thick = (19.0, 16.0) if way < 0 else (15.0, 14.0)
            far = py * way - gap - deep * (1.0 - across ** 2)
            band = thick * np.sqrt(1.0 - across ** 2) + 2.0
            frame.fill(inside & (far >= -1.5) & (far <= band + 1.5), 5, MAIN, alpha)
            frame.fill(inside & (far >= 0.0) & (far <= band), 1, MAIN, alpha)
            frame.fill(inside & (far >= band * 0.5) & (far <= band * 0.8), 3, MAIN, alpha)
            for k in range(6):
                share = (k - 2.5 + (0.5 if way > 0 else 0.0)) / 3.2
                if abs(share) > 0.9:
                    continue
                x, base = share * wide, way * (gap + deep * (1.0 - share * share) + 1.0)
                fang = (deep * 1.8 if k in (1, 4) else deep * 1.15) * (1.0 - 0.5 * share * share) * out
                corners = [(x - 6.5, base), (x + 6.5, base), (x - share * 5.0, base - way * fang)]
                turn = [(a * math.cos(lean) - b * math.sin(lean) + tug, a * math.sin(lean) + b * math.cos(lean) + CHEST) for a, b in corners]
                (ax, ay), (bx, by), (cx, cy) = turn
                frame.tri(ax, ay, bx, by, cx, cy, 4, GREY, alpha)
                frame.tri(ax + 1.6, ay, bx - 2.6, by, cx, cy + way * 2.5, 7, GREY, alpha)
        pop(frame, 0, CHEST, u - 0.01, 20, 28.0)
        for beat in self.BEATS:
            pop(frame, tug, CHEST, u - beat, 9, 26.0)

    @staticmethod
    def particles():
        return join(spray(511, 26, 0, 52, (50, 140), (-20, 160), MawHit.BITE + 0.01), spray(512, 12, 8, 50, (40, 110), (-20, 120), MawHit.BITE + 0.36), spray(513, 12, -8, 50, (40, 110), (-20, 120), MawHit.BITE + 0.66))


class ViseHit(Hit):
    """Clamp Down: due ganasce d'acciaio coi denti squadrati stringono il boss di lato, poi danno un secondo giro di vite."""

    BITE = 0.2
    SECONDS = 0.95
    BEATS = (0.22,)
    PREVIEW = "water"

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        shut = clamp01((self.t - 0.09) / (self.BITE - 0.09)) ** 2
        squeeze = clamp01((u - 0.2) / 0.05)
        gap = 46.0 * (1.0 - shut) + 15.0 - 6.0 * squeeze
        out = ease_out(self.t / 0.09)
        for side in (-1, 1):
            x0 = side * gap
            # Il pistone che spinge.
            for y in (CHEST - 13, CHEST + 13):
                capsule(frame, x0 + side * 14, y, side * 78, y, 5.5, 2, GREY, alpha * out)
                capsule(frame, x0 + side * 14, y - 1, side * 78, y - 2, 2.0, 5, GREY, alpha * out)
            # La ganascia: una C di ferro.
            far = (frame.px - x0) * side
            tall = np.abs(frame.py - CHEST)
            curve = 13.0 - 17.0 * (tall / 34.0) ** 2
            plate = (tall <= 34.0 * out) & (far >= curve - 13.0) & (far <= curve + 6.0)
            frame.fill(plate, 1, GREY, alpha)
            frame.fill(plate & (far >= curve - 11.0) & (far <= curve + 4.0) & (tall <= 32.0 * out), 3, GREY, alpha)
            frame.fill(plate & (far >= curve - 11.0) & (far <= curve - 6.0) & (tall <= 32.0 * out), 5, MAIN, alpha)
            for k in range(-2, 3):
                y = CHEST + k * 12.0
                root = x0 + side * (13.0 - 17.0 * (k * 12.0 / 34.0) ** 2 - 12.0)
                tooth = (np.abs(frame.py - y) <= 4.0) & ((root - frame.px) * side >= -1.0) & ((root - frame.px) * side <= 9.0)
                frame.fill(tooth, 4, GREY, alpha)
                frame.fill(tooth & (np.abs(frame.py - y + 1.0) <= 2.0), 7, GREY, alpha)
            for y in (-22, 0, 22):
                frame.disc(x0 + side * (11.0 - 17.0 * (y / 34.0) ** 2), CHEST + y, 2.0, 6, GREY, alpha)
        for late in (0.01, 0.22):
            for x in (-9, 9):
                pop(frame, x, CHEST + (10 if late > 0.1 else -8), u - late, 14, 26.0)

    @staticmethod
    def particles():
        hit = ViseHit.BITE
        return join(spray(502, 22, 0, 54, (50, 140), (-10, 170), hit, ramp=GREY), spray(503, 22, 0, 48, (60, 160), (0, 190), hit + 0.22, ramp=GREY))


class RendHit(Hit):
    """Rend: quattro artigliate parallele aprono il boss dalla spalla al fianco; dopo un attimo le ferite si riaprono, piu' larghe."""

    BITE = 0.08
    SECONDS = 0.85

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        again = math.sin(clamp01((u - 0.2) / 0.3) * math.pi)
        for k in range(4):
            aside = (k - 1.5) * 14.0
            head = ease_out((self.t - 0.012 * k) / 0.075)
            x0, y0, x1, y1 = -26 + aside, -94 + abs(k - 1.5) * 5, 14 + aside, -14 - abs(k - 1.5) * 6
            if u < 0.09:
                gash(frame, x0, y0, x1, y1, 11.0, -7.0, head)
            else:
                # La ferita aperta: buia dentro, accesa sui bordi.
                open_by = 7.0 + 6.0 * again
                gash(frame, x0, y0, x1, y1, open_by, -7.0, 1.0, 0.0, alpha, ((1.0, 5 + int(2 * again)), (0.62, 3), (0.34, 0)))
        pop(frame, -4, CHEST, u, 22, 36.0)
        if 0.2 <= u < 0.34:
            frame.glow(-4, CHEST, 38.0, 0.6 * (1.0 - (u - 0.2) / 0.14))

    @staticmethod
    def particles():
        hit = RendHit.BITE
        return join(spray(504, 26, 6, 42, (40, 130), (-60, 120), hit, side=50), spray(505, 26, 0, 50, (30, 100), (-40, 110), hit + 0.22, kind=EMBER, life=(0.35, 0.6)))


class RavageHit(Hit):
    """Ravage: tre zampate furiose che si incrociano, ognuna piu' grande di quella prima; l'ultima resta aperta."""

    BITE = 0.07
    SECONDS = 1.05
    BEATS = (0.12, 0.26)
    SWIPES = ((-34, -84, 26, -24, 9.0, 3, 0.0), (32, -88, -28, -18, 11.0, 3, 0.12), (-44, -60, 46, -48, 17.0, 3, 0.26))

    def draw(self, frame):
        alpha = self.shown()
        for n, (x0, y0, x1, y1, wide, count, late) in enumerate(self.SWIPES):
            u = self.after(late)
            if u < -0.06:
                continue
            length = math.hypot(x1 - x0, y1 - y0)
            nx, ny = -(y1 - y0) / length, (x1 - x0) / length
            for k in range(count):
                off = (k - 1) * (wide * 1.35)
                head = ease_out((u + 0.06) / 0.07)
                last = n == 2
                tail = 0.0 if last else clamp01((u - 0.05) / 0.14)
                line = (x0 + nx * off, y0 + ny * off, x1 + nx * off, y1 + ny * off)
                if last and u > 0.1:
                    gash(frame, *line, wide * 0.8, 7.0, 1.0, 0.0, alpha, ((1.0, 5), (0.66, 3), (0.36, 0)))
                else:
                    gash(frame, *line, wide, 7.0, head, tail, 1.0)
            pop(frame, (x0 + x1) / 2, (y0 + y1) / 2, u, 14 + 7 * n, 26.0 + 8 * n)

    @staticmethod
    def particles():
        hit = RavageHit.BITE
        return join(spray(506, 14, 0, 54, (40, 110), (-30, 120), hit, side=50), spray(507, 16, 0, 54, (40, 120), (-30, 120), hit + 0.12, side=-50),
                    spray(508, 34, 0, 54, (60, 190), (-60, 180), hit + 0.26, life=(0.3, 0.6)))


class FlurryHit(Hit):
    """Flurry: una raffica di graffi rapidi, ogni volta da un'altra parte del corpo."""

    BITE = 0.05
    SECONDS = 0.8
    BEATS = (0.09, 0.18, 0.27)
    CUTS = ((-24, -80, 14, -50, 5.0), (26, -66, -10, -34, -5.0), (-30, -40, 12, -28, 5.0), (22, -92, -14, -62, -5.0))
    STEP = 0.09

    def draw(self, frame):
        for n, (x0, y0, x1, y1, bend) in enumerate(self.CUTS):
            u = self.after(n * self.STEP)
            if u < -0.05:
                continue
            head, tail = ease_out((u + 0.05) / 0.06), clamp01((u - 0.07) / 0.2)
            length = math.hypot(x1 - x0, y1 - y0)
            nx, ny = -(y1 - y0) / length, (x1 - x0) / length
            for k in range(3):
                off = (k - 1) * 8.5
                gash(frame, x0 + nx * off, y0 + ny * off, x1 + nx * off, y1 + ny * off, 8.0, bend, head, tail)
            pop(frame, (x0 + x1) / 2, (y0 + y1) / 2, u, 13, 22.0, 0.09)

    @staticmethod
    def particles():
        return join(*[spray(510 + n, 8, (c[0] + c[2]) / 2, -(c[1] + c[3]) / 2, (40, 120), (-20, 130), FlurryHit.BITE + n * FlurryHit.STEP) for n, c in enumerate(FlurryHit.CUTS)])


class TailHit(Hit):
    """Tail Sweep: la coda gira come una frusta grossa: una spazzata bassa sulle gambe, poi una di ritorno alla pancia."""

    BITE = 0.08
    SECONDS = 0.75
    BEATS = (0.14,)

    def draw(self, frame):
        # La coda gira attorno al boss: grossa davanti, sottile dove e' gia' passata.
        for y, rx, ry, way, late in ((-20, 64, 26, 1, 0.0), (-54, 68, 28, -1, 0.14)):
            u = self.after(late)
            if u < -0.07:
                continue
            px, py = frame.px * way, frame.py - y + frame.px * way * 0.14
            dist = np.hypot(px / rx, py / ry)
            along = np.mod(math.pi - np.arctan2(py / ry, px / rx), math.tau) / math.tau   # 0 da dove parte, davanti prima
            head = 0.1 + 0.52 * ease_out((u + 0.07) / 0.16)
            tail = 0.62 * clamp01((u - 0.06) / 0.24)
            if head - tail < 0.05:
                continue
            grow = np.clip((along - tail) / (head - tail), 0.0, 1.0)
            body = (along >= tail) & (along <= head)
            thick = 0.86 * grow ** 0.8 * np.sqrt(np.clip((1.0 - grow) / 0.12, 0.0, 1.0))
            for inner, outer, step in ((0.0, 1.0, 1), (0.05, 0.93, 3), (0.42, 0.86, 5), (0.68, 0.8, 7)):
                frame.fill(body & (dist <= 1.08 - thick * (1.0 - outer)) & (dist >= 1.08 - thick * (1.0 - inner)), step)
            # Gli anelli della coda.
            rings = np.mod(along * 26.0, 1.0) < 0.16
            frame.fill(body & rings & (dist <= 1.06) & (dist >= 1.08 - thick * 0.9), 1)
            pop(frame, 0, y + ry * 0.75, u, 22, 36.0)

    @staticmethod
    def particles():
        hit = TailHit.BITE
        return join(spray(516, 24, 4, 8, (50, 130), (40, 170), hit, side=70, kind=GRIT, ramp=GREY, steps=(2, 3, 4), life=(0.4, 0.7), size=(1, 2)),
                    spray(517, 26, -4, 36, (50, 150), (0, 160), hit + 0.14, side=-70))


# ---------------------------------------------------------------------------
# Lame e cariche
# ---------------------------------------------------------------------------

class CanOpenerHit(Hit):
    """Can Opener: tre colpi secchi: sul boss compare la corazza, si crepa sempre di piu' e al terzo va in mille pezzi."""

    BITE = 0.06
    SECONDS = 1.05
    BEATS = (0.15, 0.32)
    PREVIEW = "water"
    BLOWS = ((-9, -66, 0.0), (11, -42, 0.15), (0, -55, 0.32))
    MID = -54.0

    def __init__(self):
        super().__init__()
        r = Rng(520)
        self.seeds = []
        while len(self.seeds) < 26:
            x, y = r.range(-30, 30), r.range(-90, -18)
            if all(math.hypot(x - a, y - b) > 9.5 for a, b, *_ in self.seeds):
                away = math.atan2(y - self.MID, x)
                force = r.range(70, 170)
                self.seeds.append((x, y, math.cos(away) * force + 25, math.sin(away) * force - 60, r.range(-5, 5)))

    def plates(self, x, y):
        """La corazza in quelle coordinate: (dove c'e', quale pezzo, quanto manca al bordo del pezzo)."""
        down = (y + 92.0) / 78.0
        half = 33.0 * np.where(down < 0.2, 0.72 + 1.4 * np.clip(down, 0, 0.2), 1.0 - 0.62 * np.clip((down - 0.45) / 0.55, 0, 1) ** 1.6)
        neck = np.hypot(x / 15.0, (y + 94.0) / 11.0) > 1.0
        inside = (down >= 0.0) & (down <= 1.0) & (np.abs(x) <= half) & neck
        dist = np.stack([np.hypot(x - a, y - b) for a, b, *_ in self.seeds])
        order = np.sort(dist, axis=0)
        return inside, np.argmin(dist, axis=0), order[1] - order[0], half - np.abs(x), down

    def paint(self, frame, mask, x, y, half_left, down, alpha):
        """L'acciaio: bordo, lastra, riflesso di traverso, borchie."""
        frame.fill(mask, 3, GREY, alpha)
        frame.fill(mask & (x < 0), 4, GREY, alpha)
        frame.fill(mask & (np.abs(x + y * 0.5 + 20.0) < 5.0), 7, GREY, alpha)
        frame.fill(mask & (np.abs(x + y * 0.5 + 9.0) < 1.6), 6, GREY, alpha)
        frame.fill(mask & (np.abs(x) < 1.2), 1, GREY, alpha)
        frame.fill(mask & ((half_left < 3.4) | (down < 0.05) | (down > 0.95)), 5, MAIN, alpha)

    def draw(self, frame):
        u = self.after()
        burst = self.after(0.32)
        here = clamp01((u + 0.05) / 0.05)
        if burst < 0.0:
            jolt = sum(3.0 * math.sin(v * 90.0) * math.exp(-v * 16.0) for v in (u, u - 0.15) if v > 0.0)
            x, y = frame.px - jolt, frame.py
            inside, _piece, edge, half_left, down = self.plates(x, y)
            self.paint(frame, inside, x, y, half_left, down, here)
            for cx, cy, late in self.BLOWS[:2]:
                v = self.after(late)
                if v < 0.0:
                    continue
                # La crepa si allarga dal punto colpito.
                near = np.hypot(x - cx, y - cy) < 10.0 + 34.0 * ease_out(v / 0.08)
                frame.fill(inside & near & (edge < 2.8), 6, MAIN)
                frame.fill(inside & near & (edge < 1.5), 0, GREY)
        else:
            fade = 1.0 - clamp01((burst - 0.42) / 0.22)
            for k, (a, b, vx, vy, spin) in enumerate(self.seeds):
                dx, dy = vx * burst, vy * burst + 210.0 * burst * burst
                turn = spin * burst
                c, s = math.cos(turn), math.sin(turn)
                rx, ry = frame.px - a - dx, frame.py - b - dy
                close = np.hypot(rx, ry) < 17.0
                if not close.any():
                    continue
                x, y = rx * c + ry * s + a, ry * c - rx * s + b
                inside, piece, edge, half_left, down = self.plates(x, y)
                mask = close & inside & (piece == k)
                self.paint(frame, mask, x, y, half_left, down, fade)
                frame.fill(mask & (edge < 1.6), 7, MAIN, fade)
            if burst < 0.3:
                left = 1.0 - burst / 0.3
                oval(frame, 0, self.MID, 20 + 60 * (1 - left), 26 + 66 * (1 - left), 6.0 * left + 1.0, 6, MAIN, left)
        for n, (cx, cy, late) in enumerate(self.BLOWS):
            v = self.after(late)
            if -0.06 <= v < 0.12:
                # L'artigliata che la colpisce.
                way = -1 if n % 2 else 1
                gash(frame, cx - 24 * way, cy - 26, cx + 20 * way, cy + 22, 9.0 + 5 * (n == 2), 5.0 * way, clamp01((v + 0.06) / 0.06), clamp01((v - 0.03) / 0.09))
            pop(frame, cx, cy, v, 20 + 7 * n, 32.0 + 10 * n)

    @staticmethod
    def particles():
        hit = CanOpenerHit.BITE
        return join(spray(521, 14, -9, 66, (40, 120), (-20, 130), hit, ramp=GREY), spray(522, 14, 11, 42, (40, 120), (-20, 130), hit + 0.15, ramp=GREY),
                    spray(523, 46, 0, 54, (70, 210), (0, 210), hit + 0.32, kind=GRIT, ramp=GREY, steps=(4, 5, 6, 7), size=(1, 2), life=(0.45, 0.8)))


class CoupHit(Hit):
    """Coup de Grâce: una spada alta quanto il boss cade dal cielo e lo inchioda a terra, con una lama di luce."""

    SIZE = (152, 184)
    ORIGIN = (76, 174)
    BITE = 0.14
    SECONDS = 1.05
    PREVIEW = "water"

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        fall = clamp01(self.t / self.BITE) ** 2
        tip = -6.0 - 150.0 * (1.0 - fall) + (math.sin(self.t * 90.0) * 1.2 if 0 < u < 0.2 else 0.0)
        if 0.0 <= u < 0.3:
            left = 1.0 - u / 0.3
            frame.fill(np.abs(frame.px) <= 15.0 * left, 5, MAIN, 0.55 * left)
            frame.fill(np.abs(frame.px) <= 7.0 * left, 7, MAIN, left)
        guard = tip - 84.0
        # La lama, con la punta e la costa in mezzo.
        far = tip - frame.py
        half = np.minimum(9.0, far * 0.55)
        blade_part = (far >= 0.0) & (frame.py >= guard)
        frame.fill(blade_part & (np.abs(frame.px) <= half + 1.2), 1, GREY, alpha)
        frame.fill(blade_part & (np.abs(frame.px) <= half), 5, GREY, alpha)
        frame.fill(blade_part & (frame.px >= 0.0) & (frame.px <= half), 6, MAIN, alpha)
        frame.fill(blade_part & (np.abs(frame.px) <= 1.2), 3, GREY, alpha)
        frame.fill(blade_part & (frame.px <= -half + 2.0) & (frame.px >= -half), 7, GREY, alpha)
        # Guardia, manico, pomo.
        capsule(frame, -23, guard + 3, 23, guard + 3, 4.0, 2, GREY, alpha)
        capsule(frame, -22, guard + 2, 22, guard + 2, 2.0, 6, MAIN, alpha)
        for side in (-1, 1):
            frame.disc(side * 24, guard + 3, 4.5, 5, MAIN, alpha)
        capsule(frame, 0, guard, 0, guard - 22, 3.6, 2, GREY, alpha)
        for k in range(4):
            frame.line(-3, guard - 4 - 5 * k, 3, guard - 7 - 5 * k, 5, GREY, alpha)
        frame.disc(0, guard - 25, 5.0, 4, MAIN, alpha)
        frame.disc(-1, guard - 26, 2.2, 7, MAIN, alpha)
        if 0.0 <= u:
            # Le crepe di luce ai piedi, viste quasi di taglio.
            open_by = ease_out(u / 0.12)
            for k, (dx, dy) in enumerate(((-62, 4), (-40, -2), (44, -1), (66, 5), (-20, 6), (24, 7))):
                points = zigzag(60 + k, 0, 0, dx * open_by, dy, 2.0, 5)
                for (ax, ay), (bx, by) in zip(points, points[1:]):
                    capsule(frame, ax, ay, bx, by, 1.4, 6, MAIN, alpha)
        pop(frame, 0, -8, u, 26, 40.0)

    @staticmethod
    def particles():
        hit = CoupHit.BITE
        return join(spray(522, 30, 0, 6, (60, 170), (60, 220), hit, kind=GRIT, ramp=GREY, steps=(2, 3, 5), size=(1, 2), life=(0.45, 0.8)), spray(523, 22, 0, 30, (40, 120), (40, 200), hit))


class BayonetHit(Hit):
    """Bayonet Charge: una lancia d'acciaio entra nel petto del boss e gli esce dalla schiena."""

    BITE = 0.09
    SECONDS = 0.85
    PREVIEW = "water"

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        head = -86.0 + 158.0 * clamp01((self.t - 0.02) / (self.BITE + 0.02)) ** 1.5
        pull = 26.0 * clamp01((u - 0.42) / 0.2) ** 2
        head -= pull
        slope = -0.12

        def at(x):
            return CHEST + 4 + (x + 20) * slope

        # L'asta: si vede fin dove entra, poi la nasconde il corpo.
        start = -86.0
        stop = min(head - 22, -16.0)
        if stop > start:
            capsule(frame, start, at(start), stop, at(stop), 8.0, 1, GREY, alpha)
            capsule(frame, start, at(start), stop, at(stop), 6.2, 3, GREY, alpha)
            capsule(frame, start, at(start) - 2, stop, at(stop) - 2, 2.2, 6, MAIN, alpha)
            for x in range(-78, int(stop), 13):
                capsule(frame, x, at(x) - 6, x + 3, at(x) + 6, 1.4, 1, GREY, alpha)
        # La punta: prima di entrare, e quando esce dall'altra parte.
        if head < -14.0 or head > 26.0:
            y = at(head)
            back = max(head - 46.0, 20.0) if head > 26.0 else head - 46.0
            share = (head - back) / 46.0
            for grow, step, ramp in ((1.5, 1, GREY), (0.0, 5, GREY)):
                frame.tri(back, at(back) - 16 * share - grow, back, at(back) + 16 * share + grow, head + grow, y, step, ramp, alpha)
            frame.tri(back, at(back) - 16 * share, back, at(back), head, y, 7, MAIN, alpha)
        if u >= 0.0:
            # Entrata e uscita: due bocche di luce, e gli schizzi che scappano dietro.
            left = 1.0 - clamp01(u / 0.35)
            for x, grow in ((-16, 12.0), (22, 17.0)):
                oval(frame, x, at(x), (4 + grow * 0.35 * (1 - left)), 7 + grow * (1 - left), 3.0, 6, MAIN, left * alpha)
                frame.disc(x, at(x), 3.5 + 3 * left, 7, MAIN, alpha)
            for k in range(7):
                spread = (k - 3) * 0.17
                near, far = 26 + 34 * (1 - left), 40 + 44 * (1 - left)
                frame.line(22 + near * math.cos(spread), at(22) + near * math.sin(spread), 22 + far * math.cos(spread), at(22) + far * math.sin(spread), 7, MAIN, left)
        pop(frame, -16, at(-16), u, 18, 30.0)
        pop(frame, 24, at(24), u - 0.02, 22, 38.0)

    @staticmethod
    def particles():
        return spray(524, 40, 24, 56, (20, 90), (-50, 130), BayonetHit.BITE, side=150, ramp=GREY, steps=(6, 7))


class RamHit(Hit):
    """Battering Ram: l'urto. Anelli in piedi che si allargano dal punto colpito, linee di spinta e massi che volano via."""

    BITE = 0.05
    SECONDS = 0.75
    PREVIEW = "earth"

    def draw(self, frame):
        u = self.after()
        x0, y0 = -16.0, -40.0
        if u < 0.0:
            k = 1.0 + u / self.BITE
            for n in range(-2, 3):
                frame.line(-86, y0 + n * 9, -86 + 50 * k, y0 + n * 7, 6)
            return
        for n in range(3):
            v = u - 0.05 * n
            if not 0.0 <= v < 0.42:
                continue
            k = ease_out(v / 0.42)
            fade = min(1.0, (1.0 - v / 0.42) * 1.6)
            tall = 12.0 + (46.0 - 6 * n) * k
            thick = 8.0 * (1.0 - k) + 1.5
            x = x0 + (8 + 26 * n) * k
            oval(frame, x, y0, tall * 0.42, tall, thick + 2.0, 2, MAIN, fade)
            oval(frame, x, y0, tall * 0.42, tall, thick, 5 if n else 6, MAIN, fade)
            oval(frame, x - 1, y0, tall * 0.42, tall, max(thick * 0.4, 1.0), 7, MAIN, fade)
        left = 1.0 - clamp01(u / 0.3)
        if left > 0.0:
            state = np.random.RandomState(9)
            for n in range(13):
                turn = -1.25 + 2.5 * n / 12
                near = 14 + 50 * (1 - left)
                far = near + state.uniform(10, 34)
                ax, ay = x0 + near * math.cos(turn), y0 + near * math.sin(turn)
                bx, by = x0 + far * math.cos(turn), y0 + far * math.sin(turn)
                capsule(frame, ax, ay, bx, by, 1.6 * left, 6, MAIN, min(1.0, left * 1.5))
        pop(frame, x0, y0, u, 30, 44.0, 0.16)

    @staticmethod
    def particles():
        return join(spray(525, 34, -10, 40, (30, 120), (20, 190), RamHit.BITE, side=130, kind=GRIT, ramp=GREY, steps=(2, 3, 4), size=(1, 2, 2), life=(0.5, 0.85)),
                    spray(526, 18, -14, 40, (60, 160), (-20, 170), RamHit.BITE, side=60))


class SlipstreamHit(Hit):
    """Slipstream: la folata passa attraverso il boss e gli si avvita attorno, tagliandolo a ogni giro."""

    BITE = 0.08
    SECONDS = 0.85
    PREVIEW = "water"

    def draw(self, frame):
        for n in range(5):
            late = 0.055 * n
            u = self.t - late
            if u < 0.0:
                continue
            y = -18.0 - 16.5 * n
            rx = 52.0 - 5.0 * abs(n - 2) + 6 * u
            ry = 10.0
            dist = np.hypot(frame.px / rx, (frame.py - y - frame.px * 0.12) / ry)
            angle = np.arctan2((frame.py - y - frame.px * 0.12) / ry, frame.px / rx)
            along = np.mod(math.pi - angle, math.tau) / math.tau   # 0 a sinistra, davanti prima, poi dietro
            head = 0.95 * ease_out(u / 0.2)
            tail = clamp01((u - 0.1) / 0.34)
            body = (along <= head) & (along >= tail)
            grow = np.clip((along - tail) / max(head - tail, 0.05), 0.0, 1.0)
            behind = along > 0.5
            for share, step in ((1.0, 3), (0.62, 5), (0.26, 7)):
                band = body & (dist <= 1.05) & (dist >= 1.05 - 0.62 * share * np.sin(np.pi * grow * 0.86 + 0.14))
                frame.fill(band & ~behind, step)
                frame.fill(band & behind & (share < 0.7), step - 2, MAIN, 0.6)
            pop(frame, -8 + 7 * n, y + 6, self.after(late), 13, 22.0, 0.1)

    @staticmethod
    def particles():
        r = Rng(527)
        out = Emitter()
        for k in range(36):
            y = r.range(10, 92)
            out.add(SPARK, (r.range(-40, 10), y, r.range(-6, 10)), (r.range(120, 260), r.range(-10, 70), r.range(-60, 60)), r.range(0.2, 0.4), step=7, delay=SlipstreamHit.BITE + 0.004 * (y / 0.6) * 0.3, bounce=False)
        return out


# ---------------------------------------------------------------------------
# Fulmine e corruzione
# ---------------------------------------------------------------------------

class FlashStepHit(Hit):
    """Flash Step: tre tagli di fulmine attraversano il boss in tre direzioni, piu' veloci dell'occhio."""

    BITE = 0.05
    SECONDS = 0.7
    BEATS = (0.1, 0.2)
    PATHS = ((-70, -26, 62, -78), (60, -30, -50, -88), (-66, -56, 70, -50))

    def draw(self, frame):
        for n, (x0, y0, x1, y1) in enumerate(self.PATHS):
            u = self.after(0.1 * n)
            if u < -0.03:
                continue
            left = 1.0 - clamp01((u - 0.06) / 0.26)
            if left <= 0.0:
                continue
            head = ease_out((u + 0.03) / 0.04)
            ex, ey = x0 + (x1 - x0) * head, y0 + (y1 - y0) * head
            gash(frame, x0, y0, x1, y1, 13.0 * left, 0.0, head, 0.0, 0.8 * left, ((1.0, 3), (0.5, 5)))
            lightning(frame, 70 + n * 5 + int(self.t * 30) // 2, x0, y0, ex, ey, 6.0, 9, 2.6 * left + 0.5, min(1.0, left * 1.6))
            for x, y in ((x0, y0), (ex, ey)):
                star(frame, x, y, 8 * left)
            pop(frame, (x0 + x1) / 2, (y0 + y1) / 2, u, 24, 40.0)

    @staticmethod
    def particles():
        return join(*[spray(530 + n, 13, 0, 54, (70, 190), (-60, 170), FlashStepHit.BITE + 0.1 * n, life=(0.15, 0.35)) for n in range(3)])


class BallHit(Hit):
    """Ball Lightning: il globo scoppia sul petto, le scariche corrono su tutto il corpo e restano tre cariche a girargli attorno."""

    BITE = 0.15
    SECONDS = 1.15

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        if u < 0.0:
            k = clamp01(self.t / self.BITE)
            x, y, size = -74 + 74 * k, CHEST + 22 - 22 * k - 16 * math.sin(k * math.pi), 9 + 10 * k
        else:
            x, y, size = 0.0, CHEST, 19.0 + 13.0 * ease_out(u / 0.08)
        ball = 1.0 - clamp01((u - 0.12) / 0.3)
        if ball > 0.0:
            frame.disc(x, y, size, 2, MAIN, 0.6 * ball)
            frame.ring(x, y, size, 3.0, 5, MAIN, ball, 1.0)
            frame.disc(x, y, size * 0.45, 7, MAIN, ball)
            frame.glow(x, y, size * 1.6, 0.7 * ball)
        beat = int(self.t * 30) // 2
        for k in range(3 if u < 0 else 7):
            state = np.random.RandomState(80 + beat * 9 + k)
            if u < 0.0:
                turn = state.uniform(0, math.tau)
                lightning(frame, beat + k, x, y, x + math.cos(turn) * size * 1.5, y + math.sin(turn) * size * 1.5, 4.0, 4, 1.0)
            elif u < 0.62:
                lightning(frame, beat + k, state.uniform(-24, 24), state.uniform(-86, -14), state.uniform(-28, 28), state.uniform(-88, -10), 6.0, 6, 1.7, 1.0 - clamp01((u - 0.45) / 0.17))
        if u > 0.2:
            grown = ease_out((u - 0.2) / 0.2)
            for k in range(3):
                turn = math.tau * k / 3 + self.t * 6.0
                cx, cy = math.cos(turn) * 46 * grown, CHEST + 4 + math.sin(turn) * 13 * grown
                frame.disc(cx, cy, 6.0, 3, MAIN, alpha)
                frame.disc(cx, cy, 4.0, 5, MAIN, alpha)
                frame.disc(cx, cy, 2.0, 7, MAIN, alpha)
                star(frame, cx, cy, 6 + (beat + k) % 3, 7, MAIN, alpha)
        pop(frame, 0, CHEST, u, 30, 46.0, 0.16)

    @staticmethod
    def particles():
        return spray(534, 40, 0, 52, (70, 200), (-60, 190), BallHit.BITE, life=(0.2, 0.45))


class WitherHit(Hit):
    """Wither: dal punto toccato la corruzione si dirama su tutto il corpo, poi si ritira portandosi via la vita."""

    BITE = 0.1
    SECONDS = 1.1

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        x0, y0 = -8.0, CHEST + 4
        grow = ease_out((self.t - 0.03) / 0.26) if self.t > 0.03 else 0.0
        back = clamp01((u - 0.5) / 0.35)
        pulse = 1.0 + 0.12 * math.sin(self.t * 24.0)
        state = np.random.RandomState(90)
        for k in range(11):
            turn = math.tau * k / 11 + state.uniform(-0.2, 0.2)
            reach = (state.uniform(34, 46) if abs(math.cos(turn)) < 0.6 else state.uniform(26, 36))
            curl = state.uniform(-1.0, 1.0)
            points = []
            for n in range(9):
                v = n / 8
                bend = turn + curl * v * v * 1.6
                points.append((x0 + math.cos(bend) * reach * v, y0 + math.sin(bend) * reach * v * 1.05))
            end = grow * (1.0 - back)
            count = int(round(end * 8))
            for n in range(count):
                (ax, ay), (bx, by) = points[n], points[n + 1]
                half = 5.0 * (1.0 - n / 9.0) * pulse
                capsule(frame, ax, ay, bx, by, half + 1.2, 4, MAIN, alpha)
            for n in range(count):
                (ax, ay), (bx, by) = points[n], points[n + 1]
                capsule(frame, ax, ay, bx, by, 5.0 * (1.0 - n / 9.0) * pulse - 0.6, 1, MAIN, alpha)
            if count:
                # La vita che scorre verso il centro.
                flow = 1.0 - ((self.t * 2.2 + k * 0.37) % 1.0)
                px, py = points[min(int(flow * count), count)]
                frame.disc(px, py, 2.6, 7, MAIN, alpha)
        core = 10.0 * grow * pulse * (1.0 + 0.7 * math.sin(back * math.pi))
        frame.disc(x0, y0, core + 2.5, 5, MAIN, alpha)
        frame.disc(x0, y0, core, 0, MAIN, alpha)
        frame.ring(x0, y0, core * 0.55, 2.0, 6, MAIN, alpha, 1.0)
        pop(frame, x0, y0, u, 24, 40.0)
        pop(frame, x0, y0, u - 0.82, 18, 30.0)

    @staticmethod
    def particles():
        r = Rng(540)
        out = Emitter()
        for k in range(30):
            out.add(EMBER, (r.range(-30, 30), r.range(20, 92), 3), (r.range(-150, -60), r.range(-30, 60), r.range(-30, 30)), r.range(0.4, 0.7), step=r.pick([5, 6, 7]), bounce=False, delay=WitherHit.BITE + 0.35 + r.range(0, 0.35))
        return join(out, spray(541, 18, -8, 48, (50, 140), (-20, 140), WitherHit.BITE))


# ---------------------------------------------------------------------------
# Gli elenchi per il forno
# ---------------------------------------------------------------------------

# mossa (file in data/duel_moves/; quelli da lontano sono in vfx_duel_far.py): (nome del foglio, classe, come reagisce il boss: DuelMoveData.Reaction)
DUEL_HITS = {
    "body/chomp": ("maw_hit", MawHit, "PULL"),
    "body/latch_on": ("latch_hit", LatchHit, "PULL"),
    "body/feast": ("feast_hit", FeastHit, "SQUEEZE"),
    "signatures/clamp_down": ("vise_hit", ViseHit, "SQUEEZE"),
    "body/rend": ("rend_hit", RendHit, "TWIST"),
    "signatures/ravage": ("ravage_hit", RavageHit, "TWIST"),
    "body/flurry": ("flurry_hit", FlurryHit, "SHOCK"),
    "body/tail_sweep": ("tail_hit", TailHit, "TRIP"),
    "metal/can_opener": ("can_opener_hit", CanOpenerHit, "SHOCK"),
    "metal/coup_de_grace": ("coup_hit", CoupHit, "PRESS"),
    "metal/bayonet_charge": ("bayonet_hit", BayonetHit, "PUSH"),
    "body/battering_ram": ("ram_hit", RamHit, "PUSH"),
    "air/slipstream": ("slipstream_hit", SlipstreamHit, "TWIST"),
    "lightning/flash_step": ("flash_step_hit", FlashStepHit, "SHOCK"),
    "lightning/ball_lightning": ("ball_hit", BallHit, "SHOCK"),
    "corruption/wither": ("wither_hit", WitherHit, "PRESS"),
}


def tables(hits):
    """I fogli e gli effetti a volume di un elenco di colpi, come li vuole il forno."""
    sheets, volumes = {}, {}
    for name, sheet, _reaction in hits.values():
        sheets[name] = sheet
        volumes[name + "3d"] = type(sheet.__name__ + "3D", (), {
            "__doc__": sheet.__doc__, "RADIUS": sheet.RADIUS, "GROUND": None, "BODY": name,
            "LIGHT": (1.0, 2.8, sheet.BITE, 0.3), "particles": staticmethod(sheet.particles)})
    return sheets, volumes
