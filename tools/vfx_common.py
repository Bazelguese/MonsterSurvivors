"""Gli effetti delle sette mosse comuni (docs/PIANO_NUOVO_SISTEMA.md, passo N6), per il forno.

Stesse regole di tools/vfx_moves.py: niente di gigante, in proporzione ai mostri, su
una zona si segna il bordo e ci si mettono pochi accenti. Assalto e Stuzzica prendono
il colore dell'elemento di chi li usa; le altre cinque sono color crema (senza elemento).
"""

import math

from vfx_core import *  # noqa: F401,F403 - gli strumenti di disegno
from vfx_lines import Effect, arc, capsule, star
from vfx_line_volumes import part, stood
from vfx_moves import blade, clamp01, span_volume
from vfx_volume import Emitter, around


class Assalto(Effect):
    """Assalto: tre strisce corte di spinta convergono sul nemico e la botta si apre a stella, con le punte grosse."""

    RADIUS = 1.5
    SIZE = (88, 72)
    ORIGIN = (44, 50)
    SECONDS = 0.42
    HIT = 0.07
    PREVIEW = "fire"

    def draw(self, frame):
        t = self.t
        cx, cy = 0, -13
        if t < self.HIT + 0.05:
            k = clamp01(t / self.HIT)
            for turn, far in ((-2.85, 34), (3.1, 38), (2.75, 34)):
                near, tail = far * (1.0 - k) + 5, far * (1.0 - k) + 5 + 13 * (1.0 - 0.5 * k)
                capsule(frame, cx + math.cos(turn) * near, cy + math.sin(turn) * near, cx + math.cos(turn) * tail, cy + math.sin(turn) * tail, 1.7, 5, MAIN)
                frame.line(cx + math.cos(turn) * near, cy + math.sin(turn) * near, cx + math.cos(turn) * tail, cy + math.sin(turn) * tail, 7, MAIN)
        if t < self.HIT:
            return
        k = clamp01((t - self.HIT) / (self.SECONDS - self.HIT))
        out, alpha = ease_out(clamp01(k * 2.2)), min(1.0, (1.0 - k) * 2.2)
        # La botta: otto punte grosse e disuguali che si staccano dal centro.
        for n in range(8):
            turn = n * math.tau / 8 + 0.2
            tall = (17 if n % 2 == 0 else 11) * (0.5 + 0.5 * out)
            start = 3 + 9 * k
            wide = 0.42 * (1.0 - 0.6 * k)
            for grow, step in ((1.0, 3), (0.72, 5), (0.45, 7)):
                frame.tri(cx + math.cos(turn - wide) * start, cy + math.sin(turn - wide) * start * 0.9,
                          cx + math.cos(turn + wide) * start, cy + math.sin(turn + wide) * start * 0.9,
                          cx + math.cos(turn) * (start + tall * grow), cy + math.sin(turn) * (start + tall * grow) * 0.9, step, MAIN, alpha)
        if k < 0.3:
            frame.disc(cx, cy, 6.5 * (1.0 - k * 2.4), 7, MAIN)
            frame.glow(cx, cy, 20.0, 0.8 * (1.0 - k / 0.3))
        frame.ring(0, 0, 6 + 13 * out, 1.4, 4, MAIN, 0.7 * alpha)


class Assalto3D:
    """Assalto: la botta a stella, l'anello corto a terra e le schegge che schizzano via."""

    RADIUS = Assalto.RADIUS
    GROUND = "assalto3d_ground"
    BODY = "assalto3d_body"
    LIGHT = (0.5, 1.2, Assalto.HIT, 0.25)

    @staticmethod
    def particles():
        r = Rng(601)
        out = Emitter()
        for _ in range(14):
            turn, push = around(r), r.range(60, 150)
            out.add(SPARK, (0, 12, 0), (math.cos(turn) * push, r.range(10, 110), math.sin(turn) * push), r.range(0.14, 0.3), delay=Assalto.HIT)
        for _ in range(5):
            turn = around(r)
            out.add(DUST, (math.cos(turn) * 4, 2, math.sin(turn) * 4), (math.cos(turn) * 34, r.range(4, 14), math.sin(turn) * 34), r.range(0.25, 0.4), r.range(1.8, 2.8), GREY, delay=Assalto.HIT)
        return out


class Stuzzica(Effect):
    """Stuzzica: un bordo sottile si apre a scatti e tutto attorno saltano sei schiocchi, uno dopo l'altro, come dispetti."""

    RADIUS = 2.4
    SIZE = (104, 96)
    ORIGIN = (52, 58)
    SECONDS = 0.6
    PREVIEW = "fire"
    POPS = ((0.62, 0.4), (0.8, 1.6), (0.55, 2.7), (0.82, 3.7), (0.7, 4.7), (0.35, 5.6))

    def draw(self, frame):
        t = self.t
        k = t / self.SECONDS
        alpha = min(1.0, (1.0 - k) * 2.4)
        reach = self.RADIUS * PPU * ease_out(clamp01(t / 0.2))
        # Il bordo a tratti, che gira piano.
        grounded = hasattr(frame, "begin_ground")
        if grounded:
            frame.begin_ground()
        for n in range(12):
            arc(frame, 0, 0, reach, n * math.tau / 12 + t * 1.2, 0.3, 1.2, 6 if n % 3 == 0 else 4, MAIN, 0.9 * alpha, GROUND)
        if grounded:
            frame.end_ground()
        for n, (far, turn) in enumerate(self.POPS):
            u = (t - 0.05 - n * 0.045) / 0.24
            if not 0.0 <= u < 1.0:
                continue
            x, y = math.cos(turn) * far * self.RADIUS * PPU, math.sin(turn) * far * self.RADIUS * PPU * GROUND - 8 - 6 * ease_out(u)
            show = min(1.0, (1.0 - u) * 2.0)
            # Uno schiocco: tre trattini a ventaglio e un puntino.
            for lean in (-0.75, 0.0, 0.75):
                a, b = 2 + 1.5 * u, 4 + 2 * u
                dx, dy = math.sin(lean), -math.cos(lean)
                capsule(frame, x + dx * a, y + dy * a, x + dx * b, y + dy * b, 0.7, 6 if lean else 7, MAIN, show)
            frame.disc(x, y, 1.1 * (1.0 - 0.5 * u), 7, MAIN, show)


class Stuzzica3D:
    """Stuzzica: il bordo a tratti a terra, gli schiocchi in piedi e qualche scintilla dispettosa."""

    RADIUS = Stuzzica.RADIUS
    GROUND = "stuzzica3d_ground"
    BODY = "stuzzica3d_body"
    LIGHT = (0.25, 1.6, 0.0, 0.3)

    @staticmethod
    def particles():
        r = Rng(602)
        out = Emitter()
        reach = Stuzzica.RADIUS * PPU
        for n, (far, turn) in enumerate(Stuzzica.POPS):
            x, z = math.cos(turn) * far * reach, math.sin(turn) * far * reach
            for _ in range(3):
                away = around(r)
                out.add(EMBER, (x, r.range(6, 12), z), (math.cos(away) * 30, r.range(20, 60), math.sin(away) * 30), r.range(0.2, 0.4), step=7, delay=0.05 + n * 0.045, bounce=False)
        return out


class Incoraggia(Effect):
    """Incoraggia: tre frecce larghe salgono una dopo l'altra addosso al compagno, sopra un anello che si stringe."""

    RADIUS = 1.2
    SIZE = (64, 88)
    ORIGIN = (32, 74)
    SECONDS = 0.95
    PREVIEW = "plain"

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        k = clamp01(t / 0.35)
        frame.ring(0, 0, reach * (1.35 - 0.45 * ease_out(k)), 1.8, 6, MAIN, min(1.0, (self.SECONDS - t) * 3.0))
        for n in range(3):
            u = (t - n * 0.15) / 0.62
            if not 0.0 <= u < 1.0:
                continue
            y = -5 - 30 * ease_out(u)
            alpha = min(1.0, u * 8.0, (1.0 - u) * 2.6)
            wide = 8.5 - n
            for half, step, drop in ((2.6, 3, 1.0), (1.7, 5, 0.0), (0.6, 7, -0.5)):
                for side in (-1, 1):
                    capsule(frame, side * wide, y + 6 + drop, 0, y + drop, half, step, MAIN, alpha)
        frame.glow(0, -16, 22.0, 0.35 * max(0.0, 1.0 - t / 0.7))


class Incoraggia3D:
    """Incoraggia: le frecce che salgono, l'anello a terra e le luci che le seguono."""

    RADIUS = Incoraggia.RADIUS
    GROUND = "incoraggia3d_ground"
    BODY = "incoraggia3d_body"
    LIGHT = (0.4, 1.2, 0.0, 0.6)

    @staticmethod
    def particles():
        r = Rng(603)
        out = Emitter()
        for _ in range(14):
            turn, away = around(r), r.range(8, 19)
            out.add(EMBER, (math.cos(turn) * away, 1, math.sin(turn) * away), (0, r.range(45, 90), 0), r.range(0.35, 0.7), step=7, delay=r.range(0, 0.4), bounce=False)
        return out


class LeccaFerite(Effect):
    """Lecca ferite: due leccate larghe passano sulla ferita, una per verso, e dove passano restano crocette che salgono."""

    RADIUS = 1.2
    SIZE = (64, 80)
    ORIGIN = (32, 66)
    SECONDS = 0.95
    PREVIEW = "plain"

    def draw(self, frame):
        t = self.t
        for n, side in enumerate((1, -1)):
            u = (t - n * 0.2) / 0.34
            if 0.0 <= u < 1.0:
                # Una linguata: un arco che si apre dal basso e si assottiglia in coda.
                y = -12 - 7 * n
                head = ease_out(clamp01(u * 1.5)) * 2.5
                fade = min(1.0, (1.0 - u) * 2.5)
                for k in range(16):
                    v = k / 15
                    turn = math.pi * 0.5 + side * (1.25 - head * v)
                    x, yy = math.cos(turn) * 16, y + math.sin(turn) * 9 - 3
                    size = 0.8 + 2.3 * v
                    frame.disc(x, yy, size, 4, MAIN, fade)
                for k in range(16):
                    v = k / 15
                    turn = math.pi * 0.5 + side * (1.25 - head * v)
                    frame.disc(math.cos(turn) * 16, y + math.sin(turn) * 9 - 4, 0.3 + 1.1 * v, 7, MAIN, fade)
        for n, (x, y, late) in enumerate(((-11, -14, 0.18), (9, -10, 0.26), (-2, -24, 0.34), (13, -25, 0.42), (-13, -29, 0.48))):
            u = (t - late) / 0.45
            if 0.0 <= u < 1.0:
                arm = 3.4 * min(1.0, u * 6.0) * (1.0 if u < 0.7 else (1.0 - u) / 0.3)
                yy = y - 13 * u
                capsule(frame, x - arm, yy, x + arm, yy, 1.2, 6, MAIN)
                capsule(frame, x, yy - arm, x, yy + arm, 1.2, 6, MAIN)
                frame.put(x, yy, 7, MAIN)
        frame.ring(0, 0, 9 + 9 * ease_out(clamp01(t / 0.5)), 1.4, 5, MAIN, 0.8 * max(0.0, 1.0 - t / 0.8))
        frame.glow(0, -15, 20.0, 0.3 * max(0.0, 1.0 - t / 0.8))


class LeccaFerite3D:
    """Lecca ferite: le leccate in piedi, l'anello a terra e qualche goccia che salta."""

    RADIUS = LeccaFerite.RADIUS
    GROUND = "lecca_ferite3d_ground"
    BODY = "lecca_ferite3d_body"
    LIGHT = (0.35, 1.2, 0.0, 0.6)

    @staticmethod
    def particles():
        r = Rng(604)
        out = Emitter()
        for _ in range(9):
            turn = around(r)
            out.add(EMBER, (math.cos(turn) * 10, r.range(8, 18), math.sin(turn) * 8), (math.cos(turn) * 22, r.range(20, 60), math.sin(turn) * 22), r.range(0.3, 0.55), step=7, delay=r.pick([0.1, 0.3]), bounce=False)
        return out


class Riparo(Effect):
    """Riparo: cinque scudetti si chiudono di scatto attorno a chi va protetto, un riflesso li percorre e svaniscono."""

    RADIUS = 1.3
    SIZE = (72, 80)
    ORIGIN = (36, 64)
    SECONDS = 0.85
    SHUT = 0.16
    PREVIEW = "plain"

    def draw(self, frame):
        t = self.t
        come = clamp01(t / self.SHUT) ** 2
        alpha = 1.0 if t < 0.55 else max(0.0, 1.0 - (t - 0.55) / 0.3)
        away = 1.0 + 0.7 * (1.0 - come)
        shake = math.sin(t * 80.0) * 0.8 if self.SHUT < t < self.SHUT + 0.12 else 0.0
        lit = (t - 0.22) / 0.3 * 5.0
        frame.ring(0, 0, 21 * away, 1.4, 4, MAIN, 0.8 * alpha * come)
        # Dal piu' lontano (in alto, dietro) al piu' vicino.
        for n in (2, 1, 3, 0, 4):
            turn = -math.pi * (0.5 + (n - 2) * 0.235)
            x = math.cos(turn) * 20 * away + shake
            y = -15 + math.sin(turn) * 16 * away
            bright = abs(lit - n) < 0.7
            tall, wide = 9.5, 6.5
            for grow, step in ((1.0, 2), (0.8, 6 if bright else 4), (0.5, 7 if bright else 5)):
                w, h = wide * grow, tall * grow
                # Uno scudetto: dritto in cima, a punta in fondo.
                frame.tri(x - w, y - h * 0.8, x + w, y - h * 0.8, x - w, y + h * 0.2, step, MAIN, alpha)
                frame.tri(x + w, y - h * 0.8, x - w, y + h * 0.2, x + w, y + h * 0.2, step, MAIN, alpha)
                frame.tri(x - w, y + h * 0.2, x + w, y + h * 0.2, x, y + h, step, MAIN, alpha)
        if self.SHUT <= t < self.SHUT + 0.1:
            frame.glow(0, -16, 26.0, 0.7)


class Riparo3D:
    """Riparo: gli scudetti in piedi, l'anello a terra e le scintille di quando si chiudono."""

    RADIUS = Riparo.RADIUS
    GROUND = "riparo3d_ground"
    BODY = "riparo3d_body"
    LIGHT = (0.4, 1.3, Riparo.SHUT, 0.3)

    @staticmethod
    def particles():
        r = Rng(605)
        out = Emitter()
        for _ in range(12):
            turn = around(r)
            out.add(SPARK, (math.cos(turn) * 18, r.range(4, 26), math.sin(turn) * 12), (math.cos(turn) * r.range(30, 80), r.range(10, 70), math.sin(turn) * 40), r.range(0.12, 0.25), ramp=GREY, delay=Riparo.SHUT)
        return out


class Spallata(Effect):
    """Spallata: una mezzaluna tozza parte dalla spalla del mostro e spinge tutto in avanti, con la polvere dietro."""

    RADIUS = 4.0
    ANGLE = 100.0
    SIZE = (88, 112)
    ORIGIN = (10, 56)
    SECONDS = 0.42
    FLAT = True
    PREVIEW = "plain"

    def draw(self, frame):
        t = self.t
        k = clamp01(t / (self.SECONDS - 0.06))
        reach = self.RADIUS * PPU
        x = 10 + (reach - 14) * ease_out(k)
        alpha = min(1.0, (1.0 - k) * 2.6)
        blade(frame, x, 0, 12 + 13 * k, 0.95, ((11 - 4 * k, 3, 0.85), (7 - 2.5 * k, 5, 1.0), (3.0 - 1.0 * k, 7, 1.0)), MAIN, alpha)
        for y, late in ((-9, 0.0), (0, 0.03), (9, 0.0)):
            u = clamp01((t - late) / 0.26)
            if 0.0 < u < 1.0:
                frame.line(2 + 20 * u, y * (1 + u), 14 + 34 * u, y * (1 + 1.3 * u), 5, MAIN, 1.0 - u)
        if t < 0.08:
            frame.glow(6, 0, 14.0, 0.6)


def spallata_bits():
    r = Rng(606)
    out = Emitter()
    for _ in range(16):
        turn = r.range(-0.8, 0.8)
        push = r.range(90, 190)
        out.add(DUST, (8, 3, r.range(-6, 6)), (math.cos(turn) * push, r.range(4, 22), math.sin(turn) * push), r.range(0.25, 0.42), r.range(2.0, 3.6), GREY, delay=r.range(0, 0.06))
    for _ in range(8):
        turn = r.range(-0.8, 0.8)
        push = r.range(120, 220)
        out.add(GRIT, (8, 2, 0), (math.cos(turn) * push, r.range(40, 110), math.sin(turn) * push), r.range(0.25, 0.45), r.pick([1, 2]), GREY, step=r.pick([3, 4, 5]))
    return out


class Buca(Effect):
    """Buca: il terreno cede di colpo, si apre un buco scuro col bordo sbeccato e la terra salta tutto attorno."""

    RADIUS = 1.6
    SIZE = (88, 72)
    ORIGIN = (44, 46)
    SECONDS = 0.75
    PREVIEW = "plain"

    def draw(self, frame):
        t = self.t
        open_ = ease_out(clamp01(t / 0.12))
        alpha = 1.0 if t < 0.5 else max(0.0, 1.0 - (t - 0.5) / 0.25)
        reach = self.RADIUS * PPU * 0.72 * open_
        dist, angle = frame.polar(0, 0, GROUND)
        rough = 1.0 + 0.09 * np.sin(angle * 5.0 + 1.0) + 0.06 * np.sin(angle * 9.0)
        if hasattr(frame, "begin_ground"):
            frame.begin_ground()
        frame.fill(dist <= reach * rough + 2.6, 3, MAIN, alpha)
        frame.fill(dist <= reach * rough, 1, MAIN, alpha)
        frame.fill(dist <= reach * rough * 0.78, 0, MAIN, alpha)
        for n in range(7):
            turn = n * math.tau / 7 + 0.35
            near, far = reach + 2, reach + 5 + 5 * open_ * (1 if n % 2 else 0.5)
            frame.line(math.cos(turn) * near, math.sin(turn) * near * GROUND, math.cos(turn + 0.12) * far, math.sin(turn + 0.12) * far * GROUND, 2, MAIN, alpha)
        if hasattr(frame, "end_ground"):
            frame.end_ground()
        # Il bordo d'attacco: un anello che scatta fuori, fin dove arriva lo scoppio.
        k = clamp01(t / 0.3)
        frame.ring(0, 0, self.RADIUS * PPU * ease_out(k), 1.6, 6, MAIN, 1.0 - k)


class Buca3D:
    """Buca: il buco a terra, le zolle che saltano e la polvere."""

    RADIUS = Buca.RADIUS
    GROUND = "buca3d_ground"
    BODY = None

    @staticmethod
    def particles():
        r = Rng(607)
        out = Emitter()
        for _ in range(20):
            turn, push = around(r), r.range(30, 90)
            out.add(GRIT, (math.cos(turn) * 12, 2, math.sin(turn) * 12), (math.cos(turn) * push, r.range(90, 190), math.sin(turn) * push), r.range(0.35, 0.6), r.pick([1, 2, 2, 3]), step=r.pick([2, 3, 4]), shadow=True)
        for _ in range(9):
            turn = around(r)
            out.add(DUST, (math.cos(turn) * 13, 2, math.sin(turn) * 13), (math.cos(turn) * 30, r.range(8, 22), math.sin(turn) * 30), r.range(0.35, 0.6), r.range(2.4, 4.0), GREY, delay=r.range(0, 0.08))
        return out


COMMON_SHEETS = {}
COMMON_VOLUMES = {}
for _name, _sheet, _volume in (("assalto", Assalto, Assalto3D), ("stuzzica", Stuzzica, Stuzzica3D), ("incoraggia", Incoraggia, Incoraggia3D),
                               ("lecca_ferite", LeccaFerite, LeccaFerite3D), ("riparo", Riparo, Riparo3D), ("buca", Buca, Buca3D)):
    COMMON_SHEETS[_name] = _sheet
    COMMON_SHEETS[_name + "3d_ground"] = part(_sheet, "ground")
    if _volume.BODY is not None:
        COMMON_SHEETS[_name + "3d_body"] = part(_sheet, "body")
    COMMON_VOLUMES[_name + "3d"] = _volume
COMMON_SHEETS["spallata"] = Spallata
COMMON_SHEETS["spallata3d_one"] = stood(Spallata)
COMMON_VOLUMES["spallata3d"] = span_volume("Spallata3D", Spallata.__doc__, "spallata3d_one", Spallata.RADIUS, 9, 6.0, spallata_bits)

COMMON_LINKS = {"common/" + _name: _name for _name in ("assalto", "stuzzica", "incoraggia", "lecca_ferite", "riparo", "spallata", "buca")}
