"""I disegni del geco elettrostatico e della stella canestro (tools/line_data.py), per il forno.

Stesse regole di tools/vfx_new_lines.py, che in fondo prende le tabelle di qui: niente di
gigante nella partita, ogni cosa in proporzione ai mostri; poi i colpi del duello, in scala
col boss. I più e i meno, le braccia che tengono, la rete aperta e i regali che volano li
disegna tools/sign_sprites.py.
"""

import math

import numpy as np

from vfx_core import *  # noqa: F401,F403 - gli strumenti di disegno
from vfx_duel import Hit, clamp01, gash, join, lightning, oval, pop, spray
from vfx_group_eight import sunburst
from vfx_group_five import _parts
from vfx_line_volumes import burst, cone_point, fan
from vfx_lines import Effect, capsule
from vfx_volume import Emitter


# ---------------------------------------------------------------------------
# Pezzi
# ---------------------------------------------------------------------------

# Le dita del geco, da una parte all'altra: (da che parte vanno, quanto sono lunghe). L'ultima è il pollice.
TOES = ((-0.62, 1.0), (-0.2, 1.16), (0.22, 1.14), (0.66, 0.96), (1.5, 0.78))


def palm(frame, x, y, size, a, open_=1.0, side=1, alpha=1.0, hot=0, sign=0, tones=(1, 4, 5, 7)):
    """La mano del geco vista di palmo: tonda, cinque dita larghe coi cuscinetti in punta e il disco acceso in mezzo. a = dove puntano le dita; open_ = quanto sono aperte; side = da che parte sta il pollice; sign = 1 o -1 il segno inciso nel palmo."""
    if size < 3.0:
        return
    dark, body, light, pad = tones
    spots = []
    for lean, far in TOES:
        b = a + side * lean * (0.5 + 0.5 * open_) * (1.0 if abs(lean) > 1.0 else 1.05)
        long = size * far * (0.82 + 0.18 * open_)
        bend = side * 0.12 * (1 if lean > 0 else -1)
        spots.append((x + math.cos(b) * size * 0.34, y + math.sin(b) * size * 0.34, x + math.cos(b + bend) * long, y + math.sin(b + bend) * long))
    edge = max(size * 0.07, 1.1)
    for grow, step in ((edge, dark), (0.0, body)):
        for sx, sy, ex, ey in spots:
            capsule(frame, sx, sy, ex, ey, size * 0.12 + grow, step, MAIN, alpha)
            frame.disc(ex, ey, size * 0.21 + grow, step, MAIN, alpha)
        frame.disc(x, y, size * 0.46 + grow, step, MAIN, alpha)
    for _sx, _sy, ex, ey in spots:
        frame.disc(ex, ey, size * 0.14, pad, MAIN, alpha)
    frame.disc(x - size * 0.06, y - size * 0.08, size * 0.34, light + min(hot, 1), MAIN, alpha)
    if sign:
        plus_minus(frame, x, y, size * 0.3, sign, dark, alpha)
    else:
        frame.disc(x, y, size * 0.19, dark, MAIN, alpha)
        frame.disc(x, y, size * 0.13, 7, MAIN, alpha)


def plus_minus(frame, x, y, r, sign, step, alpha=1.0, thick=0.34, ramp=MAIN):
    """Un più o un meno, a sbarre piene."""
    half = r * thick
    frame.fill((np.abs(frame.px - x) <= r) & (np.abs(frame.py - y) <= half), step, ramp, alpha)
    if sign > 0:
        frame.fill((np.abs(frame.px - x) <= half) & (np.abs(frame.py - y) <= r), step, ramp, alpha)


def charge(frame, x, y, r, sign, turn=0.0, alpha=1.0):
    """Una carica che vola: il più è giallo e a croce, il meno è scuro e a pastiglia. Uno spesso bordo, il corpo, il filo di luce."""
    c, s = math.cos(turn), math.sin(turn)
    u = (frame.px - x) * c + (frame.py - y) * s
    v = -(frame.px - x) * s + (frame.py - y) * c
    ramp = MAIN if sign > 0 else GREY
    for grow, step, up in ((1.0, 0, 0.0), (0.84, 3 if sign > 0 else 1, 0.0), (0.66, 5 if sign > 0 else 3, -0.05), (0.3, 7 if sign > 0 else 6, -0.1)):
        long, half = r * (0.42 + 0.58 * grow) if grow < 1.0 else r * 1.06, r * 0.44 * grow
        here = (np.abs(u) <= long) & (np.abs(v - up * r) <= half)
        if sign > 0:
            here |= (np.abs(v) <= long) & (np.abs(u - up * r) <= half)
        frame.fill(here, step, ramp, alpha)
    frame.glow(x, y, r * 1.7, (0.3 if sign > 0 else 0.1) * alpha)


def field(frame, x, y, far, tall, alpha=1.0, thick=1.4, loops=(1.0, 0.45)):
    """Le linee di una calamita fra due poli a sinistra e a destra: archi sopra e sotto che vanno dall'uno all'altro."""
    for share in loops:
        for side in (-1, 1):
            points = [(x - far * math.cos(b), y + side * tall * share * math.sin(b) ** 0.8) for b in np.linspace(0.12, math.pi - 0.12, 20)]
            for half, step in ((thick + 1.0, 1), (thick * 0.72, 6)):
                for p, q in zip(points, points[1:]):
                    capsule(frame, *p, *q, half, step, MAIN, alpha)


def drawn_in(frame, x, y, r, tall, thick, alpha=1.0):
    """Un'onda che viene tirata dentro: due parentesi, una per parte, attorno a chi attira."""
    for side in (-1, 1):
        points = [(x + side * (r - tall * 0.34 * (1.0 - math.cos(b))), y + tall * math.sin(b)) for b in np.linspace(-1.15, 1.15, 10)]
        for more, step in ((1.0, 1), (0.0, 7)):
            for k, (p, q) in enumerate(zip(points, points[1:])):
                capsule(frame, *p, *q, thick * (0.55 + 0.45 * math.sin(math.pi * (k + 0.5) / 9)) + more, step, MAIN, alpha)


def spiral(x, y, a, long, roll, many=30, power=1.7, sway=0.0, clock=0.0):
    """I punti di un braccio che esce da (x, y) verso a e in fondo si arrotola: roll = di quanto gira in tutto (0 = dritto)."""
    points, step = [(x, y)], long / many
    for k in range(many):
        u = (k + 0.5) / many
        b = a + roll * u ** power * (power + 1.0) / 2.7 + sway * math.sin(u * 5.0 - clock)
        x, y = x + math.cos(b) * step, y + math.sin(b) * step
        points.append((x, y))
    return points


def arm(frame, points, half, alpha=1.0, rings=5, dark=0.36, hooks=0, side=1):
    """Un braccio della stella canestro: rosa e lucido, con gli anelli scuri, che si fa sottile e viola in punta; hooks = gli uncini lungo la pancia (da che parte: side)."""
    many = len(points) - 1
    if many < 2 or half < 0.8:
        return
    at = lambda k: half * (1.0 - 0.66 * (k / many) ** 1.1)
    edge = max(half * 0.2, 1.0)
    # Gli uncini stanno sotto.
    for n in range(hooks):
        k = int(many * (0.3 + 0.6 * n / max(hooks - 1, 1)))
        (px, py), (qx, qy) = points[max(k - 1, 0)], points[min(k + 1, many)]
        far = math.hypot(qx - px, qy - py) or 1.0
        tx, ty = (qx - px) / far, (qy - py) / far
        nx, ny = -ty * side, tx * side
        r, (x, y) = at(k), points[k]
        for grow, step in ((1.0, 0), (0.62, 6)):
            frame.tri(x + tx * r * 0.6 * grow, y + ty * r * 0.6 * grow, x - tx * r * 0.6 * grow, y - ty * r * 0.6 * grow, x + nx * r * 2.1 * grow - tx * r * 0.7, y + ny * r * 2.1 * grow - ty * r * 0.7, step, MAIN, alpha)
    for wide, step, tip, up in ((0.0, 0, 0, 0.0), (1.0, 4, 1, 0.0), (0.52, 5, 2, -0.26)):
        for k, (p, q) in enumerate(zip(points, points[1:])):
            r = at(k) + edge if wide == 0.0 else at(k) * wide
            lift = at(k) * up
            capsule(frame, p[0], p[1] + lift, q[0], q[1] + lift, max(r, 0.5), tip if k / many > 1.0 - dark else step, MAIN, alpha)
    for n in range(rings):
        k = int(many * (1.0 - dark - 0.05) * (n + 0.5) / rings)
        x, y = points[k]
        r = at(k) * 0.56
        frame.disc(x, y, r, 1, MAIN, alpha)
        frame.disc(x, y, r * 0.48, 4, MAIN, alpha)


def maw(frame, x, y, r, a, gape, alpha=1.0, horns=True):
    """Una bocca in punta a un braccio: nera e viola, tonda, coi riccioli che le fanno da corna, e i denti tutto attorno. a = da che parte guarda; gape = quanto è aperta (0-1)."""
    if r < 2.0:
        return
    flip = -1.0 if math.cos(a) < 0 else 1.0
    ca, sa = math.cos(a), math.sin(a)
    put = lambda u, v: (x + (u * 1.24 * ca - v * 0.94 * sa * flip) * r, y + (u * 1.24 * sa + v * 0.94 * ca * flip) * r)
    if horns:
        for lean, tall in ((-1.15, 1.25), (-0.5, 0.95), (0.75, 1.0)):
            points = []
            for w in np.linspace(0.0, 1.0, 9):
                b = math.pi - lean * (1.0 - 0.75 * w * w)
                points.append((math.cos(b) * (0.75 + tall * w), math.sin(b) * (0.75 + tall * w * 0.9) * (1.0 if lean > 0 else 1.0)))
            for wide, step in ((0.36, 0), (0.24, 1), (0.1, 3)):
                for k, (p, q) in enumerate(zip(points, points[1:])):
                    capsule(frame, *put(*p), *put(*q), max(r * wide * (1.0 - 0.1 * k), 0.5), step, MAIN, alpha)
    dx, dy = frame.px - x, frame.py - y
    u = (dx * ca + dy * sa) / (r * 1.24)
    v = (-dx * sa + dy * ca) * flip / (r * 0.94)
    d = np.hypot(u, v)
    turn = np.arctan2(v, u + 0.35)
    wedge = np.abs(turn) < 0.95 * gape
    far = np.hypot(u + 0.35, v)
    frame.fill((d <= 1.0 + 1.5 / r) & ~(wedge & (far > 0.9)), 0, MAIN, alpha)
    frame.fill((d <= 1.0) & ~wedge, 2, MAIN, alpha)
    frame.fill((np.hypot(u + 0.16, v + 0.3) <= 0.66) & ~wedge & (d <= 0.95), 3, MAIN, alpha)
    frame.fill((np.hypot(u + 0.34, v + 0.52) <= 0.2) & ~wedge, 5, MAIN, alpha)
    if gape > 0.04:
        frame.fill(wedge & (d <= 1.0) & (far <= 1.02), 0, MAIN, alpha)
        frame.fill(wedge & (far <= 0.62), 3, MAIN, alpha)
        frame.fill(wedge & (far <= 0.4), 4, MAIN, alpha)
    if gape <= 0.06:
        # Chiusa: un ghigno, due file di denti che s'incastrano.
        mouth = (u > -0.3) & (d <= 0.99)
        saw = 0.1 * (np.abs(((u * 3.4) % 1.0) * 2.0 - 1.0) * 2.0 - 1.0)
        thin = np.sqrt(np.clip((u + 0.3) / 0.7, 0.0, 1.0))
        frame.fill(mouth & (np.abs(v) <= 0.27 * thin), 0, MAIN, alpha)
        frame.fill(mouth & (np.abs(v) <= 0.2 * thin - 0.03), 7, GREY, alpha)
        frame.fill(mouth & (np.abs(v - saw * thin) <= max(0.035, 0.55 / r)), 0, MAIN, alpha)
        return
    for lip in (-1, 1):
        edge = lip * 0.95 * gape
        for k in range(4):
            away = 0.42 + 0.27 * k
            bx, by = -0.35 + math.cos(edge) * away, math.sin(edge) * away
            inward = edge - lip * 1.4
            tall = (0.44 - 0.03 * k) * (0.5 + 0.5 * min(gape * 2.5, 1.0))
            half = 0.14
            for grow, step, ramp in ((0.05, 0, MAIN), (0.0, 7, GREY)):
                w = half + grow
                frame.tri(*put(bx - math.cos(edge) * w, by - math.sin(edge) * w), *put(bx + math.cos(edge) * w, by + math.sin(edge) * w),
                          *put(bx + math.cos(inward) * (tall + grow), by + math.sin(inward) * (tall + grow)), step, ramp, alpha)


def nip(frame, x, y, r, u, alpha=1.0):
    """Il morso che si chiude: due archi di denti che restano un attimo sulla preda."""
    if u < 0.0:
        return
    for lip in (-1, 1):
        for k in range(5):
            b = lip * (math.pi / 2) + (k - 2) * 0.42
            px, py = x + math.cos(b) * r, y + math.sin(b) * r * 0.86
            qx, qy = x + math.cos(b) * r * 0.45, y + math.sin(b) * r * 0.3
            nx, ny = -math.sin(b) * r * 0.17, math.cos(b) * r * 0.17
            frame.tri(px + nx * 1.5, py + ny * 1.5, px - nx * 1.5, py - ny * 1.5, qx, qy, 0, MAIN, alpha)
            frame.tri(px + nx, py + ny, px - nx, py - ny, qx + (px - qx) * 0.2, qy + (py - qy) * 0.2, 7, MAIN, alpha)


# ---------------------------------------------------------------------------
# Il geco nella partita
# ---------------------------------------------------------------------------

class StaticSlap(Effect):
    """Schiaffo: la manata ce la mette lui; resta stampato il palmo, grande e acceso, con le dita a ventosa, e fra un dito e l'altro salta la scossa."""

    RADIUS = 0.5
    SIZE = (84, 72)
    ORIGIN = (40, 52)
    SECONDS = 0.4
    PREVIEW = "lightning"
    BITE = 0.05

    def draw(self, frame):
        t = self.t
        u = t - self.BITE
        gone = clamp01((u - 0.16) / 0.16)
        x, y, a = 1, -12, -1.15
        # L'aria della manata: una virgola larga che arriva di lato.
        air = clamp01(t / 0.07)
        if u < 0.1:
            gash(frame, -27, -27, 2, -10, 8, -5, air, clamp01((t - 0.05) / 0.09) * 0.96, 1.0, ((1.0, 3), (0.64, 5), (0.3, 7)))
        if u < 0.0:
            return
        jolt = math.exp(-u * 16)
        size = 10.5 * (1.0 + 0.36 * jolt)
        palm(frame, x, y, size, a, 1.0 + 0.4 * jolt, 1, 1.0 - gone, 2 if u < 0.05 else 0)
        # La scossa: due archi che saltano da un cuscinetto all'altro.
        beat = int(t * 30) // 2
        if 0.03 < u < 0.28:
            for n, (b, c) in enumerate(((-1.9, -0.9), (-0.5, 0.35))):
                r = size * 1.22
                lightning(frame, 31 + beat * 7 + n, x + math.cos(b) * r, y + math.sin(b) * r, x + math.cos(c) * r, y + math.sin(c) * r, 2.6, 3, 1.2, 1.0 - gone)
        pop(frame, x, y, u, 12, 18.0, 0.07)


class StaticSlap3D:
    """Schiaffo: il palmo in piedi, poche scintille."""

    RADIUS = StaticSlap.RADIUS
    GROUND = None
    BODY = "static_slap3d_body"
    LIGHT = (0.35, 1.2, 0.05, 0.2)

    @staticmethod
    def particles():
        out = Emitter()
        burst(out, Rng(12001), SPARK, 9, 14, (50, 140), (0.14, 0.28), delay=StaticSlap.BITE, step=7)
        return out


class HighFive(Effect):
    """High Five: due palmi grandi arrivano dai lati, sopra la testa di chi lo riceve, e battono: una stella sola e la scossa che gli cola addosso."""

    RADIUS = 1.4
    SIZE = (120, 104)
    ORIGIN = (60, 84)
    SECONDS = 0.66
    PREVIEW = "lightning"
    CLAP = 0.14

    def draw(self, frame):
        t = self.t
        u = t - self.CLAP
        y = -33
        go = clamp01(t / self.CLAP) ** 1.8
        gone = clamp01((u - 0.26) / 0.2)
        back = 6 * ease_out(clamp01((u - 0.05) / 0.2)) if u > 0 else 0.0
        jolt = math.exp(-u * 14) if u > 0 else 0.0
        far = 26 * (1.0 - go) + 6.5 + back - 1.6 * jolt
        # La stella sta dietro alle mani.
        if u > 0.0:
            k = clamp01(u / 0.2)
            sunburst(frame, 0, y - 2, 25 * (0.6 + 0.4 * ease_out(k)) * (1.0 - 0.4 * k), 12, 0.26, 1.0 - clamp01((k - 0.5) / 0.5), 0.5, ((1.0, 3), (0.78, 6), (0.5, 7)))
        for side in (-1, 1):
            tilt = 0.34 + 0.36 * (1.0 - go)
            palm(frame, side * far, y, 12.5 * (1.0 + 0.16 * jolt), -math.pi / 2 - side * (tilt - 0.62), 0.55 + 0.45 * min(1.0, go + jolt), -side, 1.0 - gone, 2 if 0 < u < 0.06 else 0, side)
            if u < 0.0:
                for off in (-6, 2):
                    capsule(frame, side * (far + 14), y + off + 5, side * (far + 22), y + off + 8, 0.9, 6)
        if u > 0.02:
            # La scossa che scende fino ai piedi, da una parte e dall'altra.
            drop = clamp01((u - 0.02) / 0.1)
            beat = int(t * 30) // 2
            fade = 1.0 - clamp01((u - 0.2) / 0.16)
            for side in (-1, 1):
                lightning(frame, 71 + beat * 3 + side, side * 4, y + 9, side * 11, y + 9 + 23 * drop, 4.0, 5, 1.4, fade)
            if drop >= 1.0:
                r = clamp01((u - 0.12) / 0.2)
                frame.ring(0, 0, 9 + 11 * ease_out(r), 2.4 * (1.0 - r) + 0.6, 6, MAIN, 1.0 - r ** 2)
        pop(frame, 0, y - 2, u, 19, 34.0, 0.09)


class HighFive3D:
    """High Five: i palmi e la stella in piedi, l'anello a terra, scintille."""

    RADIUS = HighFive.RADIUS
    GROUND = "high_five3d_ground"
    BODY = "high_five3d_body"
    LIGHT = (0.8, 2.0, 0.14, 0.4)

    @staticmethod
    def particles():
        out = Emitter()
        burst(out, Rng(12011), SPARK, 16, 34, (70, 190), (0.2, 0.42), delay=HighFive.CLAP, step=7)
        return out


class OppositesAttract(Effect):
    """Opposites Attract: attorno a ogni segnato le onde non si allargano, rientrano: due parentesi dopo l'altra gli si chiudono addosso, e lui parte."""

    RADIUS = 1.1
    SIZE = (72, 64)
    ORIGIN = (36, 48)
    SECONDS = 0.42
    PREVIEW = "lightning"
    PULL = 0.24

    def draw(self, frame):
        t = self.t
        y = -11
        for late in (0.0, 0.07, 0.14):
            k = clamp01((t - late) / 0.18)
            if 0.0 < k < 1.0:
                drawn_in(frame, 0, y, 19 - 12 * k ** 1.5, 11 - 5 * k, 1.7 - 0.5 * (1.0 - k), 0.5 + 0.5 * min(k * 3, 1.0))
        u = t - self.PULL
        if u > 0.0:
            # Uno strappo solo, di lato: qualcosa l'ha preso.
            k = clamp01(u / 0.14)
            for side in (-1, 1):
                capsule(frame, side * (3 + 12 * k), y, side * (8 + 10 * k), y, 1.3 * (1.0 - k) + 0.3, 7, MAIN, 1.0 - k ** 2)
        pop(frame, 0, y, u, 8, 14.0, 0.06)


class OppositesAttract3D:
    """Opposites Attract: le linee in piedi, due scintille per parte."""

    RADIUS = OppositesAttract.RADIUS
    GROUND = None
    BODY = "opposites_attract3d_body"

    @staticmethod
    def particles():
        out = Emitter()
        burst(out, Rng(12021), SPARK, 6, 16, (60, 130), (0.14, 0.26), delay=OppositesAttract.PULL, step=7)
        return out


# ---------------------------------------------------------------------------
# La stella canestro nella partita
# ---------------------------------------------------------------------------

class StarArm(Effect):
    """Abbraccio: un braccio a spirale si srotola di colpo, gli fa il giro attorno e stringe, con la punta che si arriccia."""

    RADIUS = 0.5
    SIZE = (92, 68)
    ORIGIN = (54, 50)
    SECONDS = 0.46
    PREVIEW = "corruption"
    BITE = 0.11

    def draw(self, frame):
        t = self.t
        u = t - self.BITE
        gone = clamp01((t - 0.34) / 0.12)
        out = ease_out(clamp01(t / self.BITE))
        y = -14
        squeeze = math.sin(math.pi * clamp01(u / 0.16)) if u > 0 else 0.0
        # Prima è un ricciolo che si srotola, poi un anello che stringe.
        if u < 0.03:
            arm(frame, spiral(-50, -25, 0.24, 52 * (0.45 + 0.55 * out), 8.0 * (1.0 - out) + 0.3, 26), 4.4, 1.0, 4, 0.34, 3)
            return
        # Sale girandogli attorno: due fasce davanti, dietro non si vede, e in cima la punta si arriccia in fuori.
        turn = clamp01((u - 0.02) / 0.1)
        wide = 13.0 - 3.0 * squeeze
        line = [(-50 + (50 - wide) * w, -25 + 20 * w - 5 * math.sin(math.pi * w)) for w in np.linspace(0.0, 1.0, 12)]
        arm(frame, line, 4.2, 1.0 - gone, 4, 0.0)
        for n, low in enumerate((-5, -16)):
            part = clamp01(turn * 2.0 - n)
            if part > 0.05:
                band = [(-wide + 2 * wide * w, low - 5 * w + 4.5 * math.sin(math.pi * w)) for w in np.linspace(0.0, part, 12)]
                arm(frame, band, 3.9 - 0.5 * n, 1.0 - gone, 3, 0.0, 3, -1)
        if turn >= 1.0:
            arm(frame, spiral(wide - 1, -20, -0.5, 30, -(5.4 + 1.4 * squeeze), 20), 3.0, 1.0 - gone, 0, 1.0)
        pop(frame, 0, y, u - 0.08, 14, 24.0, 0.07)


class StarArm3D:
    """Abbraccio: il braccio in piedi, poche gocce."""

    RADIUS = StarArm.RADIUS
    GROUND = None
    BODY = "star_arm3d_body"

    @staticmethod
    def particles():
        out = Emitter()
        burst(out, Rng(12101), GRIT, 7, 14, (30, 80), (0.2, 0.4), delay=StarArm.BITE + 0.06, step=5)
        return out


class WithOpenArms(Effect):
    """With Open Arms, il foglio piatto (libreria): cinque braccia si srotolano a ventaglio fin sull'orlo, con la punta che si apre."""

    FLAT = True
    RADIUS = 6.5
    ANGLE = 110.0
    SIZE = (132, 190)
    ORIGIN = (16, 95)
    SECONDS = 0.6
    PREVIEW = "corruption"

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        out = ease_out(clamp01(t / 0.24))
        gone = clamp01((t - 0.34) / 0.24)
        half = math.radians(self.ANGLE) * 0.5
        for n in range(5):
            a = -half * 0.92 + half * 1.84 * n / 4
            side = 1 if n % 2 else -1
            arm(frame, spiral(0, 0, a - side * 0.12, reach * (0.35 + 0.75 * out), side * (7.5 - 4.5 * out), 30, 2.6), 5.0, 1.0 - gone, 5, 0.3, 4, side)


class OpenCurl(Effect):
    """Una punta di braccio di With Open Arms, rivolta a destra: il ricciolo scuro che si srotola volando, con gli uncini. """

    SIZE = (60, 48)
    ORIGIN = (36, 26)
    SECONDS = 0.34
    RADIUS = 1.0
    PREVIEW = "corruption"

    def draw(self, frame):
        t = self.t
        out = ease_out(clamp01(t / 0.26))
        arm(frame, spiral(-26, 7 - 4 * out, -0.1, 50, -(11.0 - 6.5 * out), 30, 1.5), 5.2, 1.0 - clamp01((t - 0.26) / 0.08), 3, 0.5, 4, -1)


class ArmsThrown(Effect):
    """Dalla stella parte l'abbraccio: uno sbuffo viola con dentro tre riccioli, per un attimo."""

    SIZE = (76, 64)
    ORIGIN = (38, 44)
    SECONDS = 0.3
    RADIUS = 6.5
    PREVIEW = "corruption"

    def draw(self, frame):
        k = clamp01(self.t / 0.22)
        sunburst(frame, 0, -15, 25 * (0.5 + 0.5 * ease_out(k)) * (1.0 - 0.3 * k), 9, self.t * 3, 1.0 - clamp01((k - 0.4) / 0.6), 0.55, ((1.0, 1), (0.8, 3), (0.52, 5)))
        frame.glow(0, -15, 26, 0.4 * (1.0 - k))


class WithOpenArms3D:
    """With Open Arms: i riccioli scuri partono a ventaglio dalla stella e si aprono sull'orlo; la rete che resta la disegnano i suoi segni."""

    RADIUS = WithOpenArms.RADIUS
    GROUND = None
    BODY = "with_open_arms3d_body"
    BEHIND = True
    SPOTS = [(0.0, 0.0, 0.5, 0.0, 0.0)]
    FLIER = "with_open_arms3d_one"
    FLIER_DRAG = 4.2
    FLIER_SHADOW = 7.0

    @staticmethod
    def fliers():
        return fan(Rng(12111), WithOpenArms.RADIUS * PPU, 108.0, 5, 0.34, WithOpenArms3D.FLIER_DRAG, (11, 14), far=(0.92, 0.96), size=(0.26, 0.32))

    @staticmethod
    def particles():
        r = Rng(12112)
        out = Emitter()
        reach = WithOpenArms.RADIUS * PPU
        for _ in range(16):
            dx, dz, away = cone_point(r, 110.0, reach, 0.3)
            out.add(EMBER, (dx * away, r.range(4, 14), dz * away), (dx * 50, r.range(10, 40), dz * 50), r.range(0.3, 0.5), 1, step=r.pick([4, 5, 6]), delay=away / reach * 0.24)
        return out


class BiteOff(Effect):
    """Bite Off More Than You Can Chew, il primo morso: una bocca grande quanto lui piomba in fondo al suo braccio, si chiude, tira e se ne va. Gli altri morsi li fanno i segni, sempre più grandi."""

    RADIUS = 1.2
    SIZE = (116, 100)
    ORIGIN = (70, 78)
    SECONDS = 0.56
    PREVIEW = "corruption"
    BITE = 0.12

    def draw(self, frame):
        t = self.t
        u = t - self.BITE
        go = clamp01(t / (self.BITE - 0.02)) ** 1.5
        shut = clamp01((u + 0.04) / 0.045) ** 2
        leave = ease_out(clamp01((u - 0.2) / 0.16))
        gone = clamp01((u - 0.28) / 0.14)
        shake = 2.2 * math.sin(u * 75) * (1.0 - clamp01(u / 0.18)) if u > 0 else 0.0
        x = -28 + 26 * go - 17 * leave + shake
        y = -34 + 24 * go - 15 * leave
        line = [(-42 + (x + 42) * w, -25 - 14 * math.sin(math.pi * w * 0.9) * (1.0 - 0.4 * go) + (y + 25) * w) for w in np.linspace(0.0, 1.0, 16)]
        arm(frame, line, 3.2, 1.0 - gone, 4, 0.3, 0)
        maw(frame, x, y, 7.6, 0.62 - 0.34 * shut, max(1.0 - shut, 0.3 * math.sin(math.pi * leave)), 1.0 - gone)
        if u > 0.0:
            nip(frame, 4, -10, 8.5 - 2.0 * clamp01(u / 0.1), u, 1.0 - clamp01((u - 0.2) / 0.14))
            k = clamp01(u / 0.2)
            oval(frame, 4, -10, 7 + 8 * ease_out(k), 6 + 6 * ease_out(k), 1.8 * (1.0 - k) + 0.5, 6, MAIN, 1.0 - k)
        pop(frame, 4, -10, u, 11, 18.0, 0.08)


class BiteOff3D:
    """Bite Off More Than You Can Chew: la bocca in piedi, gocce rosa dal morso."""

    RADIUS = BiteOff.RADIUS
    GROUND = None
    BODY = "bite_off_more_than_you_can_chew3d_body"

    @staticmethod
    def particles():
        out = Emitter()
        burst(out, Rng(12121), GRIT, 14, 14, (40, 130), (0.25, 0.5), delay=BiteOff.BITE, step=5)
        return out


# ---------------------------------------------------------------------------
# Il geco nel duello
# ---------------------------------------------------------------------------

class HighFiveHit(Hit):
    """High Five: due palmi grandi quanto il suo petto gli battono davanti alla faccia, uno col più e uno col meno; lo schiocco lo fa voltare e la scossa gli corre giù."""

    PREVIEW = "lightning"
    SIZE = (220, 150)
    ORIGIN = (110, 126)
    BITE = 0.16
    SECONDS = 1.05
    FADE = 0.24
    SPOT = (0.0, -50.0)

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        x, y = self.SPOT
        go = clamp01(t / self.BITE) ** 1.9
        jolt = math.exp(-u * 12) if u > 0 else 0.0
        back = 19 * ease_out(clamp01((u - 0.08) / 0.24)) if u > 0 else 0.0
        far = 70 * (1.0 - go) + 16 + back - 4 * jolt
        if u > 0.0:
            k = clamp01(u / 0.26)
            sunburst(frame, x, y - 4, 64 * (0.55 + 0.45 * ease_out(k)) * (1.0 - 0.45 * k), 14, 0.2, alpha * (1.0 - clamp01((k - 0.45) / 0.55)), 0.5, ((1.0, 2), (0.84, 4), (0.62, 6), (0.38, 7)))
            for late in (0.0, 0.09):
                k = clamp01((u - late) / 0.3)
                if 0.0 < k < 1.0:
                    oval(frame, x, y - 4, 18 + 44 * ease_out(k), 17 + 36 * ease_out(k), 4.4 * (1.0 - k) + 0.8, 6, MAIN, alpha * (1.0 - k))
        beat = int(t * 30) // 2
        if u > 0.05:
            drop = clamp01((u - 0.05) / 0.14)
            for n, side in enumerate((-1, 1)):
                lightning(frame, 211 + beat * 5 + n, x + side * 8, y + 20, x + side * 21, y + 20 + 28 * drop, 8.0, 5, 2.5, alpha * (1.0 - clamp01((u - 0.42) / 0.2)))
        for side in (-1, 1):
            tilt = 0.3 + 0.45 * (1.0 - go)
            palm(frame, x + side * far, y, 31.0 * (1.0 + 0.1 * jolt), -math.pi / 2 - side * (tilt - 0.58), 0.5 + 0.5 * min(1.0, go + jolt), -side, alpha, 2 if 0 < u < 0.07 else 0, side)
            if u < 0.0:
                for off in (-16, 0, 16):
                    capsule(frame, x + side * (far + 34), y + off + 8, x + side * (far + 56), y + off + 15, 1.8, 6)
        if 0.16 < u < 0.7:
            # Fra i due palmi resta l'arco.
            for n in range(2):
                lightning(frame, 251 + beat * 3 + n * 17, x - far + 15, y - 5 + 10 * n, x + far - 15, y - 5 + 10 * n, 8.0, 6, 2.2, alpha * (1.0 - clamp01((u - 0.5) / 0.2)))
        pop(frame, x, y - 4, u, 31, 60.0, 0.11)

    @staticmethod
    def particles():
        return join(spray(12201, 26, 0, 54, (70, 210), (20, 160), HighFiveHit.BITE, life=(0.25, 0.5), size=(1, 2)),
                    spray(12202, 12, 0, 28, (30, 90), (10, 80), HighFiveHit.BITE + 0.16, life=(0.2, 0.4)))


class OppositesAttractHit(Hit):
    """Opposites Attract: i più da una parte e i meno dall'altra gli volano addosso e gli restano attaccati; fra l'uno e l'altro salta l'arco, e l'ultimo paio, grande quanto il suo petto, si chiude come due palmi."""

    PREVIEW = "lightning"
    SIZE = (230, 160)
    ORIGIN = (115, 134)
    BITE = 0.14
    SECONDS = 1.4
    FADE = 0.26
    BEATS = (0.15, 0.3, 0.45, 0.66)
    # Dove si attaccano, che segno è, quanto è grande.
    SPOTS = ((-17, -66, 1, 12.5), (18, -52, -1, 12.5), (-19, -34, 1, 13.0), (16, -20, -1, 13.0))
    LAST = (0.0, -44.0)

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        end = u - self.BEATS[3]
        beat = int(t * 30) // 2
        burnt = clamp01(end / 0.1)
        landed = []
        for n, (x, y, sign, r) in enumerate(self.SPOTS):
            v = u - (0.0 if n == 0 else self.BEATS[n - 1])
            if v < -self.BITE or burnt >= 1.0:
                continue
            go = clamp01((v + self.BITE) / self.BITE) ** 1.7
            px = x - sign * 94 * (1.0 - go)
            py = y - 14 * math.sin(math.pi * go) - 7 * (1.0 - go)
            if v < 0.0:
                for off in (-0.5, 0.5):
                    capsule(frame, px - sign * r * 1.5, py + off * r, px - sign * r * 3.3, py + off * r * 1.3, 1.7, 6 if sign > 0 else 5, MAIN if sign > 0 else GREY)
            shake = 2.0 * math.sin(v * 70) * (1.0 - clamp01(v / 0.2)) if v > 0 else 0.0
            charge(frame, px + shake, py, r * (1.0 + 0.22 * math.exp(-v * 16) if v > 0 else 1.0), sign, 0.5 * (1.0 - go), alpha * (1.0 - burnt))
            if v > 0.0:
                landed.append((x, y, sign))
                pop(frame, x, y, v, 20, 36.0, 0.1)
        for n, (one, two) in enumerate(zip(landed, landed[1:])):
            if burnt < 1.0:
                lightning(frame, 311 + beat * 7 + n * 3, one[0], one[1], two[0], two[1], 8.0, 5, 2.3, alpha * (1.0 - burnt))
        # L'ultimo paio: grandi, da fuori, tutti e due insieme.
        if end > -self.BITE - 0.04:
            x, y = self.LAST
            go = clamp01((end + self.BITE + 0.04) / (self.BITE + 0.04)) ** 2.0
            shut = clamp01((end - 0.1) / 0.14)
            if end > 0.0:
                k = clamp01(end / 0.3)
                sunburst(frame, x, y, 72 * (0.5 + 0.5 * ease_out(k)) * (1.0 - 0.35 * k), 13, 0.1, alpha * (1.0 - clamp01((k - 0.5) / 0.5)), 0.52, ((1.0, 2), (0.84, 4), (0.62, 6), (0.38, 7)))
            if shut < 1.0:
                # Fra i due poli, da quando si vedono: le linee che li tirano uno contro l'altro.
                field(frame, x, y, 92 * (1.0 - go) + 23, 21 + 25 * go, alpha * (1.0 - shut), 2.0)
            for sign in (1, -1):
                far = 92 * (1.0 - go) + 23 * (1.0 - 0.35 * shut)
                charge(frame, x - sign * far, y, 24.0 * (1.0 - 0.9 * shut), sign, 0.0, alpha * (1.0 - clamp01((shut - 0.5) / 0.5)))
                if end < 0.0:
                    for off in (-14, 0, 14):
                        capsule(frame, x - sign * (far + 30), y + off, x - sign * (far + 54), y + off * 1.2, 2.0, 6 if sign > 0 else 5, MAIN if sign > 0 else GREY)
            pop(frame, x, y, end, 36, 68.0, 0.12)

    @staticmethod
    def particles():
        beats = (0.0,) + OppositesAttractHit.BEATS
        return join(*[spray(12211 + n, 12, x, -y, (40, 130), (10, 110), OppositesAttractHit.BITE + beats[n], life=(0.2, 0.42), size=(1, 2)) for n, (x, y, _sign, _r) in enumerate(OppositesAttractHit.SPOTS)],
                    spray(12219, 30, 0, 44, (80, 230), (20, 170), OppositesAttractHit.BITE + beats[4], life=(0.25, 0.55), size=(1, 2)))


# ---------------------------------------------------------------------------
# La stella canestro nel duello
# ---------------------------------------------------------------------------

class WithOpenArmsHit(Hit):
    """With Open Arms: sei braccia lunghe gli si aprono attorno come petali, si chiudono davanti al petto una sopra l'altra e stringono due volte; le punte gli si arricciano addosso."""

    PREVIEW = "corruption"
    SIZE = (220, 160)
    ORIGIN = (110, 136)
    BITE = 0.24
    SECONDS = 1.5
    FADE = 0.3
    BEATS = (0.3, 0.62)
    # Da che parte, da dove spuntano da terra, a che altezza stringono: le ultime stanno davanti.
    ARMS = ((-1, 68, -58), (1, 71, -52), (-1, 55, -41), (1, 58, -35), (-1, 41, -25), (1, 44, -19))

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        out = ease_out(clamp01(t / (self.BITE * 0.62)))
        shut = clamp01((t - self.BITE * 0.5) / (self.BITE * 0.5)) ** 1.6
        squeeze = 0.0
        for late in self.BEATS:
            v = u - late
            if v > 0.0:
                squeeze = max(squeeze, math.sin(math.pi * clamp01(v / 0.24)))
        for n, (side, far, ty) in enumerate(self.ARMS):
            # Spuntano da terra ai suoi lati. Aperte: larghe e alte; chiuse: gli passano davanti, curve come costole, e la punta si arriccia dall'altra parte.
            root = (side * far, 6)
            wave = 2.0 * math.sin(t * 7 + n)
            bend = (side * (far + 10 + 16 * shut - 5 * squeeze), (ty * 1.1 - 7) * (1.0 - 0.25 * (1.0 - shut)) - 14 * shut + wave)
            tip = (side * ((far * 0.45 + 50) * (1.0 - shut) - (15 - 4 * squeeze) * shut), (ty - 42) * (1.0 - shut) + (ty + 8 + 2 * squeeze) * shut)
            points = []
            for w in np.linspace(0.0, 1.0, 24):
                q = w * (0.3 + 0.7 * out)
                points.append(((1 - q) ** 2 * root[0] + 2 * q * (1 - q) * bend[0] + q * q * tip[0], (1 - q) ** 2 * root[1] + 2 * q * (1 - q) * bend[1] + q * q * tip[1]))
            (px, py), (qx, qy) = points[-2], points[-1]
            a = math.atan2(qy - py, qx - px)
            # Il ricciolo in fondo: stretto quando arriva, poi si apre e si richiude stringendo; da fuori gira in fuori, da chiuso in su.
            roll = side * (9.0 - 3.0 * out + 1.5 * shut + 1.2 * squeeze)
            arm(frame, points + spiral(qx, qy, a, 36, roll, 24, 1.3)[1:], 7.4 + 1.3 * squeeze, alpha, 7, 0.34, 5, side)
        pop(frame, 0, -40, u, 29, 54.0, 0.11)
        for late in self.BEATS:
            v = u - late
            if 0.0 < v < 0.28:
                k = v / 0.28
                oval(frame, 0, -40, 34 + 28 * ease_out(k), 30 + 24 * ease_out(k), 4.2 * (1.0 - k) + 0.8, 6, MAIN, alpha * (1.0 - k))

    @staticmethod
    def particles():
        return join(*[spray(12221 + n, 16, 0, 42, (50, 150), (10, 120), WithOpenArmsHit.BITE + late, kind=GRIT, steps=(4, 5, 7), life=(0.3, 0.6), size=(2, 2, 3)) for n, late in enumerate((0.0,) + WithOpenArmsHit.BEATS)])


class BiteOffHit(Hit):
    """Bite Off More Than You Can Chew: tre bocche in fondo alle loro braccia lo mordono una dopo l'altra, spalla, fianco e poi da sopra, con l'ultima larga quanto lui che gli si chiude addosso."""

    PREVIEW = "corruption"
    SIZE = (220, 190)
    ORIGIN = (110, 160)
    BITE = 0.16
    SECONDS = 1.4
    FADE = 0.26
    BEATS = (0.26, 0.56)
    # Dove morde, da dove arriva, quanto è grande, da che parte guarda.
    MAWS = ((-13, -58, (-112, -96), 15.0, 0.5), (15, -30, (112, -48), 20.0, math.pi - 0.1), (2, -50, (-26, -160), 30.0, 1.38))

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        for n, (mx, my, root, r, look) in enumerate(self.MAWS):
            v = u - (0.0 if n == 0 else self.BEATS[n - 1])
            if v < -self.BITE:
                continue
            go = clamp01((v + self.BITE) / (self.BITE - 0.02)) ** 1.5
            shut = clamp01((v + 0.05) / 0.055) ** 2
            tug = (5 * math.sin(math.pi * clamp01((v - 0.12) / 0.16)) if n < 2 else 26 * ease_out(clamp01((v - 0.24) / 0.2))) if v > 0 else 0.0
            shake = (2.0 + n) * math.sin(v * 66) * (1.0 - clamp01(v / 0.2)) if v > 0 else 0.0
            ca, sa = math.cos(look), math.sin(look)
            # La testa sta fuori, i denti dentro.
            hx, hy = mx - ca * r * 0.62, my - sa * r * 0.62
            x = root[0] * 0.72 + (hx - root[0] * 0.72) * go - ca * tug + shake
            y = root[1] * 0.86 + (hy - root[1] * 0.86) * go - sa * tug
            sag = 18 if n < 2 else 9
            line = [(root[0] + (x - root[0]) * w, root[1] + (y - root[1]) * w - sag * math.sin(math.pi * w) + 3 * math.sin(t * 9 + w * 5)) for w in np.linspace(0.0, 1.0, 20)]
            # Le prime due se ne vanno prima che l'ultima abbia finito: si deve vedere lui.
            seen = alpha * (1.0 - clamp01((v - 0.4) / 0.14)) if n < 2 else alpha
            arm(frame, line, r * 0.4, seen, 5, 0.26, 0)
            maw(frame, x, y, r, look, max(1.0 - shut, 0.22 * math.sin(math.pi * clamp01((v - 0.12) / 0.14)) if n < 2 else 0.0), seen)
            if v > 0.0:
                k = clamp01(v / 0.24)
                oval(frame, mx, my, r * (0.7 + 1.1 * ease_out(k)), r * (0.62 + 0.95 * ease_out(k)), 5.4 * (1.0 - k) + 0.7, 6, MAIN, alpha * (1.0 - k))
            pop(frame, mx, my, v, 18 + 7 * n, 36.0 + 12 * n, 0.11)

    @staticmethod
    def particles():
        return join(*[spray(12231 + n, 14 + 8 * n, mx, -my, (50, 150 + 20 * n), (10, 130), BiteOffHit.BITE + (0.0 if n == 0 else BiteOffHit.BEATS[n - 1]), kind=GRIT, steps=(4, 5, 7), life=(0.3, 0.6), size=(2, 2, 3)) for n, (mx, my, _root, _r, _look) in enumerate(BiteOffHit.MAWS)])


# ---------------------------------------------------------------------------
# Le tabelle per il forno
# ---------------------------------------------------------------------------

BITE_OFF = "bite_off_more_than_you_can_chew"
TWELVE_SHEETS = (_parts("static_slap", StaticSlap, False) | _parts("star_arm", StarArm, False)
                 | _parts("high_five", HighFive) | _parts("opposites_attract", OppositesAttract, False)
                 | {"with_open_arms": WithOpenArms, "with_open_arms3d_body": ArmsThrown, "with_open_arms3d_one": OpenCurl} | _parts(BITE_OFF, BiteOff, False))
TWELVE_VOLUMES = {"static_slap3d": StaticSlap3D, "star_arm3d": StarArm3D, "high_five3d": HighFive3D, "opposites_attract3d": OppositesAttract3D,
                  "with_open_arms3d": WithOpenArms3D, BITE_OFF + "3d": BiteOff3D}
TWELVE_LINKS = {"signatures/high_five": "high_five", "signatures/opposites_attract": "opposites_attract", "signatures/with_open_arms": "with_open_arms",
                "signatures/bite_off_more_than_you_can_chew": BITE_OFF}
TWELVE_EXTRA_LIBRARY = ["static_slap", "star_arm"]
TWELVE_HITS = {
    "signatures/high_five": ("high_five_hit", HighFiveHit, "TWIST"),
    "signatures/opposites_attract": ("opposites_attract_hit", OppositesAttractHit, "SHOCK"),
    "signatures/with_open_arms": ("with_open_arms_hit", WithOpenArmsHit, "SQUEEZE"),
    "signatures/bite_off_more_than_you_can_chew": (BITE_OFF + "_hit", BiteOffHit, "TWIST"),
}
