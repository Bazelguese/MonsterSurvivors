"""Gli effetti fatti apposta per le mosse dei cataloghi (data/moves/), per il forno.

Regole di Davide (2026-12-05): niente di gigante. Ogni disegno sta in
proporzione ai mostri (un mostro e' alto piu' o meno 16-24 pixel, cioe' 1-1,5
unita'), e un colpo su una zona grande non la riempie tutta: ne segna il bordo
e ci mette pochi accenti.

Ogni mossa ha:
- un foglio "di libreria" (quello indicato dal campo vfx_sheet della mossa):
  steso a terra per linee e coni, in piedi per i cerchi. E' quello che si vede
  nell'anteprima fantasma della mira;
- un effetto a volume con lo stesso nome piu' "3d", che e' quello che si vede
  in partita (vedi tools/vfx_line_volumes.py per come sono fatti).

Quale mossa usa quale disegno sta in MOVE_LINKS, in fondo: lo applica ai dati
tools/link_move_effects.py.
"""

import math

import numpy as np

from vfx_core import *  # noqa: F401,F403 - gli strumenti di disegno
from vfx_lines import Effect, arc, bolt, capsule, crystal, star, zigzag
from vfx_volume import Emitter, around, loop_times
from vfx_line_volumes import CrystalOne, cone_point, fan, lifted, part, stood


def clamp01(value):
    return min(max(value, 0.0), 1.0)


def blade(frame, x, y, radius, half, bands, ramp=MAIN, alpha=1.0):
    """Una mezzaluna rivolta a destra col bordo davanti in (x, y), che si
    assottiglia verso le punte. bands: (spessore, gradino, quanto si vede), dal piu' largo."""
    dist, angle = frame.polar(x - radius, y)
    taper = np.maximum(np.cos(np.clip(angle / half, -1.0, 1.0) * math.pi * 0.5), 0.0) ** 0.6
    behind = radius - dist
    inside = (np.abs(angle) <= half) & (behind >= 0)
    for thick, step, shown in bands:
        frame.fill(inside & (behind < thick * taper + 0.3), step, ramp, shown * alpha)


def rope(frame, points, half, step, core, ramp=MAIN, alpha=1.0, taper=0.0):
    """Una corda lungo dei punti: il corpo scuro e l'anima chiara. taper (0-1):
    di quanto si assottiglia verso la fine."""
    count = max(len(points) - 1, 1)
    for k, ((ax, ay), (bx, by)) in enumerate(zip(points, points[1:])):
        capsule(frame, ax, ay, bx, by, max(half * (1.0 - taper * k / count), 0.5), step, ramp, alpha)
    for (ax, ay), (bx, by) in zip(points, points[1:]):
        frame.line(ax, ay, bx, by, core, ramp, alpha)


def span_volume(name, doc, sheet, radius, lift, shadow, particles, light=None):
    """L'effetto a volume di una mossa lunga quanto il colpo: lo stesso disegno
    del foglio di libreria, ma sollevato da terra lungo la direzione, con la
    sua striscia d'ombra e le cose che volano date da particles()."""
    parts = {"__doc__": doc, "RADIUS": radius, "GROUND": None, "BODY": None, "FLIER": sheet, "SPANS": True, "FLIER_SHADOW": shadow,
             "fliers": staticmethod(lambda: lifted(lift)), "particles": staticmethod(particles)}
    if light:
        parts["LIGHT"] = light
    return type(name, (), parts)


# ---------------------------------------------------------------------------
# Linee
# ---------------------------------------------------------------------------

class WindShear(Effect):
    """Wind Shear, lama di vento: una mezzaluna d'aria sottile corre lungo la linea, con due fili che si lascia dietro."""

    RADIUS = 14.0
    WIDTH = 0.5
    SIZE = (int(RADIUS * PPU) + 32, 40)
    ORIGIN = (12, 20)
    SECONDS = 0.4
    RUN = 0.24
    FLAT = True
    PREVIEW = "water"

    def draw(self, frame):
        t = self.t
        head = self.RADIUS * PPU * min(t / self.RUN, 1.0)
        fade = 1.0 if t < self.RUN else max(0.0, 1.0 - (t - self.RUN) / (self.SECONDS - self.RUN))
        for off, back, top in ((-3, 46, 6), (3, 34, 5)):
            start = max(0.0, head - back * (0.5 + 0.5 * fade))
            if head - 4 > start:
                frame.line(start, off, head - 4, off, lambda u, top=top: top - 3 + int(u * 3.9), MAIN, 0.8 * fade)
        if t < self.RUN + 0.02:
            blade(frame, head, 0, 9.0, 0.95, ((3.0, 4, 0.8), (1.8, 6, 1.0), (0.7, 7, 1.0)))
            frame.glow(head - 3, 0, 7.0, 0.2)


def wind_shear_bits():
    r = Rng(301)
    out = Emitter()
    length = WindShear.RADIUS * PPU
    for _ in range(7):
        x, side = r.range(20, length), r.sign()
        out.add(DUST, (x, 11, side * 2), (r.range(10, 30), r.range(2, 8), side * r.range(10, 25)), r.range(0.22, 0.34), r.range(1.6, 2.4), MAIN, delay=x / length * WindShear.RUN)
    return out


class Whiplash(Effect):
    """Whiplash, colpo di frusta: la coda si srotola a onda lungo la linea e schiocca in punta."""

    RADIUS = 5.0
    WIDTH = 0.8
    SIZE = (int(RADIUS * PPU) + 40, 40)
    ORIGIN = (12, 20)
    SECONDS = 0.36
    CRACK = 0.1
    FLAT = True

    def draw(self, frame):
        t = self.t
        length = self.RADIUS * PPU
        reach = length * min(t / self.CRACK, 1.0)
        fade = 1.0 if t < 0.16 else max(0.0, 1.0 - (t - 0.16) / 0.2)
        swing = max(0.0, 1.0 - t / 0.22)
        points = []
        for k in range(15):
            u = k / 14.0
            wave = math.sin(u * math.pi * 2.2 - t * 38.0) * 5.0 * (1.0 - u) ** 0.3 * u ** 0.5 * swing
            points.append((reach * u, wave))
        rope(frame, points, 1.5, 4, 6, MAIN, fade, 0.6)
        if self.CRACK - 0.01 <= t < self.CRACK + 0.1:
            star(frame, length, 0, 4 if t < self.CRACK + 0.04 else 2)
            frame.glow(length, 0, 8.0, 0.5)


def whiplash_bits():
    r = Rng(302)
    out = Emitter()
    tip = Whiplash.RADIUS * PPU
    for _ in range(8):
        turn = around(r)
        out.add(SPARK, (tip, 10, 0), (math.cos(turn) * r.range(50, 130), r.range(20, 90), math.sin(turn) * r.range(50, 130)), r.range(0.1, 0.22), delay=Whiplash.CRACK)
    return out


class Ravage(Effect):
    """Ravage, la zampata del tasso: tre solchi d'artiglio paralleli lungo la linea, che partono uno dopo l'altro."""

    RADIUS = 4.5
    WIDTH = 2.2
    SIZE = (int(RADIUS * PPU) + 32, 48)
    ORIGIN = (10, 24)
    SECONDS = 0.34
    FLAT = True

    def draw(self, frame):
        t = self.t
        length = self.RADIUS * PPU
        for n, off in enumerate((-9, 0, 9)):
            late = n * 0.025
            head = length * ease_out(clamp01((t - late) / 0.09))
            tail = length * clamp01((t - late - 0.12) / 0.18)
            if head - tail < 2.0:
                continue
            points = []
            for k in range(9):
                u = k / 8.0
                x = tail + (head - tail) * u
                points.append((x, off + math.sin(x / length * math.pi) * (3.0 - n * 0.5)))
            for k, ((ax, ay), (bx, by)) in enumerate(zip(points, points[1:])):
                capsule(frame, ax, ay, bx, by, 0.6 + 1.5 * math.sin((k + 0.5) / 8.0 * math.pi), 3, MAIN)
            for (ax, ay), (bx, by) in zip(points[1:], points[2:-1]):
                frame.line(ax, ay, bx, by, 7 if t < 0.2 else 6, MAIN)
        if t < 0.12:
            frame.glow(length * 0.5, 0, length * 0.4, 0.3, 0.4)


def ravage_bits():
    r = Rng(303)
    out = Emitter()
    length = Ravage.RADIUS * PPU
    for _ in range(9):
        x = r.range(length * 0.4, length)
        out.add(SPARK, (x, 10 + r.range(-6, 6), 0), (r.range(40, 120), r.range(10, 70), r.sign() * r.range(20, 80)), r.range(0.1, 0.2), delay=x / length * 0.09)
    return out


class Grapple(Effect):
    """Grapple, presa: un'appendice si allunga fino al nemico, lo afferra con una piccola morsa e torna indietro."""

    RADIUS = 8.0
    WIDTH = 0.3
    SIZE = (int(RADIUS * PPU) + 32, 32)
    ORIGIN = (10, 16)
    SECONDS = 0.5
    GRAB = 0.1
    FLAT = True

    def draw(self, frame):
        t = self.t
        length = self.RADIUS * PPU
        out = min(t / self.GRAB, 1.0) if t < 0.2 else max(0.0, 1.0 - (t - 0.2) / 0.28)
        reach = length * out
        if reach < 2.0:
            return
        points = [(reach * k / 12.0, math.sin(reach * k / 12.0 * 0.22 + t * 20.0) * 1.6 * math.sin(k / 12.0 * math.pi)) for k in range(13)]
        rope(frame, points, 1.1, 3, 5, MAIN)
        # La morsa in punta: due dita che si chiudono.
        shut = clamp01((t - self.GRAB) / 0.05)
        for side in (-1, 1):
            frame.line(reach, 0, reach + 4, side * (4.5 - 3.5 * shut), 6, MAIN)
            frame.line(reach + 4, side * (4.5 - 3.5 * shut), reach + 6, side * (2.5 - 2.5 * shut), 7, MAIN)
        if self.GRAB <= t < self.GRAB + 0.07:
            star(frame, reach + 5, 0, 3)
            frame.glow(reach + 5, 0, 7.0, 0.5)


def grapple_bits():
    r = Rng(304)
    out = Emitter()
    tip = Grapple.RADIUS * PPU
    for _ in range(5):
        turn = around(r)
        out.add(SPARK, (tip, 9, 0), (math.cos(turn) * r.range(40, 100), r.range(20, 70), math.sin(turn) * r.range(40, 100)), r.range(0.1, 0.18), delay=Grapple.GRAB)
    return out


# ---------------------------------------------------------------------------
# Scatti: quello che il mostro si lascia dietro mentre corre lungo la linea
# ---------------------------------------------------------------------------

class Slipstream(Effect):
    """Slipstream, scia di vento: quattro fili d'aria lunghi e sottili e due riccioli, dietro al mostro che sfreccia."""

    RADIUS = 9.0
    WIDTH = 1.2
    SIZE = (int(RADIUS * PPU) + 32, 40)
    ORIGIN = (10, 20)
    SECONDS = 0.42
    RUN = 0.2
    FLAT = True
    PREVIEW = "water"

    def draw(self, frame):
        t = self.t
        length = self.RADIUS * PPU
        fade = 1.0 if t < self.RUN else max(0.0, 1.0 - (t - self.RUN) / (self.SECONDS - self.RUN))
        for off, lag, long, top in ((-7, 0.0, 70, 6), (-2, 0.12, 100, 7), (4, 0.05, 60, 5), (8, 0.18, 45, 5)):
            head = length * clamp01((t - lag * self.RUN) / self.RUN)
            start = max(0.0, head - long * (0.4 + 0.6 * fade))
            if head > start + 2:
                frame.line(start, off, head, off, lambda u, top=top: top - 4 + int(u * 4.9), MAIN, fade)
        for at, side in ((0.35, -1), (0.7, 1)):
            age = clamp01((t - at * self.RUN) / 0.22)
            if 0.0 < age < 1.0:
                arc(frame, length * at, side * (7 + age * 4), 2.5 + age * 2.5, 1.0 + age * 3.0, 3.8, 1.0, 5 - int(age * 3), MAIN, 1.0 - age)


def slipstream_bits():
    r = Rng(305)
    out = Emitter()
    length = Slipstream.RADIUS * PPU
    for _ in range(8):
        x, side = r.range(8, length), r.sign()
        out.add(DUST, (x, 3, side * 4), (r.range(10, 30), r.range(3, 9), side * r.range(15, 35)), r.range(0.25, 0.4), r.range(1.8, 2.8), GREY, delay=x / length * Slipstream.RUN)
    return out


class Bayonet(Effect):
    """Bayonet Charge, carica alla baionetta: un'asta chiara con la punta a rombo corre lungo la linea e lampeggia in fondo."""

    RADIUS = 9.0
    WIDTH = 1.4
    SIZE = (int(RADIUS * PPU) + 40, 40)
    ORIGIN = (10, 20)
    SECONDS = 0.38
    RUN = 0.18
    FLAT = True
    PREVIEW = "water"

    def draw(self, frame):
        t = self.t
        length = self.RADIUS * PPU
        head = length * min(t / self.RUN, 1.0)
        fade = 1.0 if t < self.RUN else max(0.0, 1.0 - (t - self.RUN) / (self.SECONDS - self.RUN))
        start = max(0.0, head - 64 * (0.3 + 0.7 * fade))
        if head > start + 2:
            frame.line(start, 0, head, 0, lambda u: 4 + int(u * 3.9), MAIN, fade)
            frame.line(start + 6, 1, head, 1, lambda u: 2 + int(u * 2.9), MAIN, 0.8 * fade)
        if t < self.RUN + 0.04:
            frame.tri(head - 7, -3.2, head - 7, 3.2, head + 6, 0, 5, MAIN)
            frame.tri(head - 5, -1.6, head - 5, 1.6, head + 6, 0, 7, MAIN)
            for side in (-1, 1):
                frame.line(head - 15, side * 7, head - 7, side * 3.5, 5, MAIN, 0.8)
        if self.RUN - 0.01 <= t < self.RUN + 0.1:
            star(frame, length + 5, 0, 5 if t < self.RUN + 0.05 else 3)
            frame.glow(length + 5, 0, 9.0, 0.5)


def bayonet_bits():
    r = Rng(306)
    out = Emitter()
    length = Bayonet.RADIUS * PPU
    for _ in range(10):
        turn = r.range(-1.2, 1.2)
        out.add(SPARK, (length, 10, 0), (math.cos(turn) * r.range(50, 140), r.range(10, 80), math.sin(turn) * r.range(50, 140)), r.range(0.1, 0.22), ramp=GREY, delay=Bayonet.RUN)
    return out


class Ram(Effect):
    """Battering Ram, ariete: tre frecce d'urto spesse avanzano una dietro l'altra lungo la linea."""

    RADIUS = 8.0
    WIDTH = 1.6
    SIZE = (int(RADIUS * PPU) + 32, 48)
    ORIGIN = (10, 24)
    SECONDS = 0.42
    FLAT = True

    def draw(self, frame):
        t = self.t
        length = self.RADIUS * PPU
        for n in range(3):
            k = (t - n * 0.05) / 0.28
            if k <= 0.0 or k >= 1.0:
                continue
            x = length * (0.18 + 0.82 * ease_out(k)) - n * 9
            fade = min(1.0, (1.0 - k) * 2.2)
            wide = 10.0 - n * 1.5
            for side in (-1, 1):
                capsule(frame, x - 7, side * wide, x, 0, 1.9, 3, MAIN, fade)
                capsule(frame, x - 6, side * (wide - 1.5), x, 0, 0.9, 6 if n else 7, MAIN, fade)


def ram_bits():
    r = Rng(307)
    out = Emitter()
    length = Ram.RADIUS * PPU
    for _ in range(8):
        x, side = r.range(10, length), r.sign()
        out.add(DUST, (x, 3, side * 6), (r.range(10, 40), r.range(4, 10), side * r.range(20, 45)), r.range(0.28, 0.42), r.range(2.2, 3.2), GREY, delay=x / length * 0.2)
    for _ in range(5):
        x = r.range(length * 0.3, length)
        out.add(GRIT, (x, 2, r.range(-5, 5)), (r.range(10, 50), r.range(50, 110), r.sign() * r.range(20, 60)), r.range(0.3, 0.45), 1, GREY, step=r.pick([4, 5, 6]), delay=x / length * 0.2, shadow=True)
    return out


class BlazeTrail(Effect):
    """Blaze Trail, scia ardente: piccole lingue di fuoco si accendono una dopo l'altra dove il mostro e' passato."""

    RADIUS = 9.0
    WIDTH = 1.2
    SIZE = (int(RADIUS * PPU) + 32, 48)
    ORIGIN = (10, 36)
    SECONDS = 0.56
    RUN = 0.2
    COUNT = 8
    FLAT = True
    PREVIEW = "fire"

    def draw(self, frame):
        t = self.t
        length = self.RADIUS * PPU
        for k in range(self.COUNT):
            x = 8 + k * (length - 14) / (self.COUNT - 1)
            age = t - x / length * self.RUN
            if age <= 0.0:
                continue
            size = 4.6 * min(age / 0.05, 1.0) * max(0.0, 1.0 - max(age - 0.18, 0.0) / 0.18)
            if size > 0.6:
                flame(frame, x, 0, size, (t * 2.2 + k * 0.37) % 1.0)
        frame.glow(length * min(t / self.RUN, 1.0) * 0.5, -3, length * 0.3, 0.16 * max(0.0, 1.0 - t / 0.4), 0.3)


def blaze_trail_bits():
    r = Rng(308)
    out = Emitter()
    length = BlazeTrail.RADIUS * PPU
    for _ in range(9):
        x = r.range(8, length)
        out.add(EMBER, (x, r.range(3, 9), r.range(-3, 3)), (r.range(-10, 20), r.range(20, 50), r.range(-15, 15)), r.range(0.3, 0.5), step=7, delay=x / length * BlazeTrail.RUN + 0.05, bounce=False)
    return out


# ---------------------------------------------------------------------------
# Catene: l'anello che salta da un nemico al vicino
# ---------------------------------------------------------------------------

class Contagion(Effect):
    """Contagion, il contagio che salta: un filamento scuro che si allunga da un nemico all'altro, con tre bolle che ci corrono dentro."""

    RADIUS = 3.0
    WIDTH = 1.0
    SIZE = (int(RADIUS * PPU) + 24, 32)
    ORIGIN = (10, 16)
    SECONDS = 0.32
    FLAT = True

    def draw(self, frame):
        t = self.t
        length = self.RADIUS * PPU
        reach = length * min(t / 0.08, 1.0)
        fade = 1.0 if t < 0.14 else max(0.0, 1.0 - (t - 0.14) / 0.18)
        points = [(reach * k / 10.0, math.sin(reach * k / 10.0 * 0.4 + t * 26.0) * 2.4 * math.sin(k / 10.0 * math.pi)) for k in range(11)]
        rope(frame, points, 1.4, 2, 5, MAIN, fade)
        for k in range(3):
            u = (k / 3.0 + t * 2.6) % 1.0
            if u * length <= reach:
                at = points[min(int(u * 10), 10)]
                frame.disc(at[0], at[1], 1.8, 6, MAIN, fade)
                frame.put(at[0], at[1] - 1, 7, MAIN, fade)


def contagion_bits():
    r = Rng(309)
    out = Emitter()
    for _ in range(4):
        out.add(EMBER, (Contagion.RADIUS * PPU, r.range(6, 12), r.range(-3, 3)), (r.range(-15, 15), r.range(15, 40), r.range(-15, 15)), r.range(0.25, 0.4), step=6, delay=0.08, bounce=False)
    return out


# ---------------------------------------------------------------------------
# Coni
# ---------------------------------------------------------------------------

class Rend(Effect):
    """Rend, squarcio: tre unghiate curve davanti al mostro, una dopo l'altra."""

    RADIUS = 3.0
    ANGLE = 90.0
    SIZE = (72, 56)
    ORIGIN = (8, 28)
    SECONDS = 0.32
    FLAT = True

    def draw(self, frame):
        t = self.t
        for n in range(3):
            late = n * 0.03
            grown = ease_out(clamp01((t - late) / 0.07))
            fade = 1.0 if t < late + 0.12 else max(0.0, 1.0 - (t - late - 0.12) / 0.16)
            if grown <= 0.0 or fade <= 0.0:
                continue
            off = (n - 1) * 8.0
            points = []
            for k in range(8):
                u = k / 7.0 * grown
                points.append((12 + u * 30, off - 9 + u * 16 + math.sin(u * math.pi) * 4.0))
            for k, ((ax, ay), (bx, by)) in enumerate(zip(points, points[1:])):
                capsule(frame, ax, ay, bx, by, 0.5 + 1.5 * math.sin((k + 0.5) / 7.0 * math.pi), 3, MAIN, fade)
            for (ax, ay), (bx, by) in zip(points[1:], points[2:-1]):
                frame.line(ax, ay, bx, by, 7, MAIN, fade)
        if t < 0.1:
            frame.glow(28, 0, 16.0, 0.3)


def rend_bits():
    r = Rng(311)
    out = Emitter()
    for _ in range(8):
        x = r.range(20, 44)
        out.add(SPARK, (x, 11 + r.range(-7, 7), 0), (r.range(40, 110), r.range(0, 60), r.sign() * r.range(20, 70)), r.range(0.1, 0.2), delay=0.07)
    return out


def tentacle(frame, t, angle, length, hold, alpha=1.0):
    """Un tentacolo dall'origine lungo "angle": si allunga, ondeggia finche' tiene, si ritira."""
    out = ease_out(clamp01(t / 0.12)) if t < hold else max(0.0, 1.0 - (t - hold) / 0.16)
    reach = length * out
    if reach < 3.0:
        return
    ux, uy = math.cos(angle), math.sin(angle)
    points = []
    for k in range(13):
        u = k / 12.0
        wave = math.sin(u * 7.0 - t * 9.0 + angle * 5.0) * 3.2 * u ** 0.7
        points.append((ux * reach * u - uy * wave, uy * reach * u + ux * wave))
    rope(frame, points, 2.0, 3, 5, MAIN, alpha, 0.7)
    # Le ventose: puntini chiari lungo un fianco.
    for k in range(2, 12, 2):
        frame.put(points[k][0] + uy * 1.5, points[k][1] - ux * 1.5, 7, MAIN, alpha)
    frame.disc(points[-1][0], points[-1][1], 1.6, 6, MAIN, alpha)


class Tangle(Effect):
    """Tangle, groviglio: tre tentacoli si allungano a ventaglio, tengono fermi i nemici ondeggiando e poi si ritirano."""

    RADIUS = 4.0
    ANGLE = 70.0
    SIZE = (88, 72)
    ORIGIN = (8, 36)
    SECONDS = 1.0
    HOLD = 0.82
    FLAT = True
    PREVIEW = "water"
    TURNS = (-0.38, 0.0, 0.38)

    def draw(self, frame):
        for turn in self.TURNS:
            tentacle(frame, self.t, turn, self.RADIUS * PPU * (0.92 if turn else 1.0), self.HOLD)


class TentacleOne(Effect):
    """Un tentacolo solo, rivolto a destra: il pezzo che Tangle mette tre volte a ventaglio."""

    RADIUS = Tangle.RADIUS
    WIDTH = 1.0
    SIZE = (88, 24)
    ORIGIN = (8, 12)
    SECONDS = Tangle.SECONDS
    PREVIEW = "water"

    def draw(self, frame):
        tentacle(frame, self.t, 0.0, self.RADIUS * PPU, Tangle.HOLD)


class Tangle3D:
    """Tangle: tre tentacoli a mezz'aria, a ventaglio nel cono, ognuno con la sua ombra."""

    RADIUS = Tangle.RADIUS
    GROUND = None
    BODY = None
    FLIER = "tentacle3d_one"
    SPANS = True
    FLIER_SHADOW = 4.0

    @staticmethod
    def fliers():
        # Fermi: la spinta piccolissima serve solo a dire da che parte guardano.
        return [((0, 8, 0), (math.cos(turn), 0, math.sin(turn)), 0.0, 0.0, 0.92 if turn else 1.0, 0.0) for turn in Tangle.TURNS]

    @staticmethod
    def particles():
        return Emitter()


def thorn(frame, x, y, ux, uy, alpha=1.0):
    """Una spina che vola: corta, scura dietro e chiara in punta."""
    frame.line(x - ux * 6, y - uy * 6, x + ux * 4, y + uy * 4, lambda u: 3 + int(u * 3.9), MAIN, alpha)
    frame.line(x - ux * 2 - uy, y - uy * 2 + ux, x + ux * 2 - uy, y + uy * 2 + ux, 4, MAIN, alpha)
    frame.put(x + ux * 5, y + uy * 5, 7, MAIN, alpha)


class ThornVolley(Effect):
    """Thorn Volley, raffica di spine: sette spine corte partono a ventaglio nel cono."""

    RADIUS = 6.0
    ANGLE = 50.0
    SIZE = (112, 72)
    ORIGIN = (8, 36)
    SECONDS = 0.45
    COUNT = 7
    FLAT = True
    PREVIEW = "nature"

    def draw(self, frame):
        t = self.t
        half = math.radians(self.ANGLE) * 0.5 * 0.9
        for k in range(self.COUNT):
            turn = -half + 2 * half * k / (self.COUNT - 1)
            late = (k * 5 % self.COUNT) * 0.012
            u = (t - late) / 0.36
            if u <= 0.0 or u >= 1.0:
                continue
            away = 8 + (self.RADIUS * PPU * 0.92 - 8) * ease_out(u)
            thorn(frame, math.cos(turn) * away, math.sin(turn) * away, math.cos(turn), math.sin(turn), min(1.0, (1.0 - u) * 3.0))


class ThornOne(Effect):
    """Una spina sola, rivolta a destra: il pezzo che Thorn Volley fa volare sette volte."""

    SIZE = (24, 12)
    ORIGIN = (14, 6)
    SECONDS = 0.1
    FPS = 20
    RADIUS = 1.0
    PREVIEW = "nature"

    def draw(self, frame):
        thorn(frame, 0, 0, 1.0, 0.0)


class ThornVolley3D:
    """Thorn Volley: sette spine a mezz'aria che partono a ventaglio e frenano, ognuna con la sua ombra."""

    RADIUS = ThornVolley.RADIUS
    GROUND = None
    BODY = None
    FLIER = "thorn3d_one"
    FLIER_DRAG = 4.0
    FLIER_SHADOW = 4.0

    @staticmethod
    def fliers():
        return fan(Rng(312), ThornVolley.RADIUS * PPU, ThornVolley.ANGLE, ThornVolley.COUNT, 0.4, ThornVolley3D.FLIER_DRAG, (8, 12), delay=(0.0, 0.07), far=(0.86, 1.0))

    @staticmethod
    def particles():
        return Emitter()


class ConePuffs(Effect):
    """Base dei soffi: pochi sbuffi piccoli che avanzano nel cono e si spengono. Il cono non si riempie."""

    FLAT = True
    SECONDS = 0.5
    COUNT = 9
    SEED = 1
    BLOB = (2.0, 3.4)
    STEPS = (4, 6)
    RAMP = MAIN
    SOFT = True

    def setup(self):
        r = Rng(self.SEED)
        half = math.radians(self.ANGLE) * 0.5 * 0.85
        self.blobs = [(r.range(-half, half), r.range(0.45, 1.0), r.range(0.0, 0.12), r.range(*self.BLOB)) for _ in range(self.COUNT)]

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        for turn, far, late, size in self.blobs:
            u = (t - late) / (self.SECONDS - 0.12)
            if u <= 0.0 or u >= 1.0:
                continue
            away = 6 + (reach * far - 6) * ease_out(u)
            x, y = math.cos(turn) * away, math.sin(turn) * away
            step = self.STEPS[1] - int(u * (self.STEPS[1] - self.STEPS[0] + 0.9))
            if self.SOFT:
                frame.soft_disc(x, y, size * (0.8 + 0.8 * u), step, self.RAMP, 0.85 * (1.0 - u))
            else:
                frame.disc(x, y, size * (1.0 - 0.5 * u), step, self.RAMP, min(1.0, (1.0 - u) * 2.5))
        if t < 0.08:
            frame.glow(4, 0, 9.0, 0.4)


class HotBreath(ConePuffs):
    """Hot Breath, fiato rovente: poche palle di fuoco piccole soffiate nel cono, che si spengono salendo."""

    RADIUS = 4.0
    ANGLE = 70.0
    SIZE = (80, 72)
    ORIGIN = (8, 36)
    SEED = 313
    COUNT = 10
    BLOB = (2.2, 3.6)
    STEPS = (3, 7)
    RAMP = WARM
    SOFT = False
    PREVIEW = "fire"


class HotBreath3D:
    """Hot Breath: palle di fuoco piccole dalla bocca del mostro, dentro il cono, con qualche brace."""

    RADIUS = HotBreath.RADIUS
    GROUND = None
    BODY = None
    LIGHT = (0.5, 0.6, 0.0, 0.4)

    @staticmethod
    def particles():
        r = Rng(313)
        out = Emitter()
        reach = HotBreath.RADIUS * PPU
        for _ in range(13):
            dx, dz, _ = cone_point(r, HotBreath.ANGLE, reach)
            push = r.range(150, 250)
            out.add(FIRE, (4, r.range(8, 12), 0), (dx * push, r.range(-10, 20), dz * push), r.range(0.24, 0.4), r.range(2.2, 3.4), WARM, delay=r.range(0, 0.14))
        for _ in range(7):
            dx, dz, _ = cone_point(r, HotBreath.ANGLE, reach)
            push = r.range(120, 260)
            out.add(SPARK, (4, 10, 0), (dx * push, r.range(10, 60), dz * push), r.range(0.15, 0.3), delay=r.range(0, 0.12), bounce=False)
        return out


class Miasma(ConePuffs):
    """Miasma: pochi sbuffi di vapore malsano che avanzano piano nel cono."""

    RADIUS = 5.0
    ANGLE = 70.0
    SIZE = (96, 80)
    ORIGIN = (8, 40)
    SECONDS = 0.7
    SEED = 314
    COUNT = 8
    BLOB = (2.6, 4.0)
    STEPS = (2, 5)


class Miasma3D:
    """Miasma: sbuffi di vapore malsano che avanzano a mezz'aria nel cono, con qualche bolla che sale."""

    RADIUS = Miasma.RADIUS
    GROUND = None
    BODY = None

    @staticmethod
    def particles():
        r = Rng(314)
        out = Emitter()
        reach = Miasma.RADIUS * PPU
        for _ in range(11):
            dx, dz, _ = cone_point(r, Miasma.ANGLE, reach)
            push = r.range(110, 210)
            out.add(DUST, (4, r.range(7, 12), 0), (dx * push, r.range(0, 10), dz * push), r.range(0.45, 0.7), r.range(2.4, 3.6), MAIN, delay=r.range(0, 0.15))
        for _ in range(6):
            dx, dz, away = cone_point(r, Miasma.ANGLE, reach, 0.3, 0.9)
            out.add(EMBER, (dx * away, r.range(4, 10), dz * away), (dx * 10, r.range(15, 35), dz * 10), r.range(0.3, 0.5), step=6, delay=0.1 + away / reach * 0.3, bounce=False)
        return out


class SporeBurst(ConePuffs):
    """Spore Burst, sbuffo di spore: tanti puntini chiari che galleggiano nel cono, e due sbuffi alla bocca."""

    RADIUS = 4.5
    ANGLE = 70.0
    SIZE = (88, 76)
    ORIGIN = (8, 38)
    SECONDS = 0.6
    SEED = 315
    COUNT = 16
    BLOB = (0.8, 1.3)
    STEPS = (5, 7)
    SOFT = False
    PREVIEW = "nature"


class SporeBurst3D:
    """Spore Burst: una nuvola rada di spore chiare che galleggiano a mezz'aria nel cono."""

    RADIUS = SporeBurst.RADIUS
    GROUND = None
    BODY = None

    @staticmethod
    def particles():
        r = Rng(315)
        out = Emitter()
        reach = SporeBurst.RADIUS * PPU
        for _ in range(20):
            dx, dz, away = cone_point(r, SporeBurst.ANGLE, reach, 0.15, 0.95)
            out.add(EMBER, (dx * away * 0.5, r.range(5, 13), dz * away * 0.5), (dx * r.range(40, 90), r.range(-10, 20), dz * r.range(40, 90)), r.range(0.4, 0.65), step=7,
                    delay=away / reach * 0.2, bounce=False)
        for _ in range(3):
            dx, dz, _ = cone_point(r, SporeBurst.ANGLE, reach)
            out.add(DUST, (5, 9, 0), (dx * r.range(40, 70), r.range(2, 8), dz * r.range(40, 70)), r.range(0.3, 0.42), r.range(2.2, 3.0), MAIN)
        return out


# ---------------------------------------------------------------------------
# Cerchi: un colpo
# ---------------------------------------------------------------------------

def ground_lines(frame, lines_to_draw, ramp, alpha):
    """Righe stese a terra (crepe, venature): per gli effetti a volume vanno nella parte a terra."""
    grounded = hasattr(frame, "begin_ground")
    if grounded:
        frame.begin_ground()
    for x0, y0, x1, y1, step in lines_to_draw:
        frame.line(x0, y0 * GROUND, x1, y1 * GROUND, step, ramp, alpha)
    if grounded:
        frame.end_ground()


def ground_arc(frame, radius, start, sweep, thick, step, ramp, alpha):
    """Un pezzo di anello steso a terra attorno al punto d'appoggio."""
    grounded = hasattr(frame, "begin_ground")
    if grounded:
        frame.begin_ground()
    arc(frame, 0, 0, radius, start, sweep, thick, step, ramp, alpha, GROUND)
    if grounded:
        frame.end_ground()


class BallLightning(Effect):
    """Ball Lightning, fulmine globulare: una sfera piccola crepita a mezz'aria e scoppia; un anello sottile segna fin dove carica i nemici."""

    RADIUS = 2.5
    SIZE = (104, 88)
    ORIGIN = (52, 60)
    SECONDS = 0.5
    HANG = 0.14
    HIGH = 15
    PREVIEW = "fire"

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        high = self.HIGH
        if t < self.HANG:
            pulse = 4.6 + math.sin(t * 90.0) * 0.8
            frame.disc(0, -high, pulse, 5, MAIN)
            frame.disc(-1, -high - 1, pulse * 0.55, 7, MAIN)
            frame.glow(0, -high, 13.0, 0.6)
            for n in range(3):
                turn = n * 2.1 + int(t * 30) * 0.9
                bolt(frame, zigzag(40 + n + int(t * 30), 0, -high, math.cos(turn) * 9, -high + math.sin(turn) * 7, 2.0, 3), 7, 5, MAIN, 1.0, 0.6)
            return
        k = (t - self.HANG) / (self.SECONDS - self.HANG)
        fade = min(1.0, (1.0 - k) * 1.8)
        frame.ring(0, 0, reach * ease_out(k), 1.6, 6 if k < 0.5 else 4, MAIN, fade)
        if k < 0.3:
            star(frame, 0, -high, 5)
            frame.glow(0, -high, 18.0, 0.7 * (1.0 - k / 0.3))
        if k < 0.6:
            for n in range(5):
                turn = n * 1.2566 + 0.4
                near, far = reach * 0.12, reach * (0.3 + 0.4 * ease_out(k / 0.6))
                points = zigzag(60 + n + int(t * 24), math.cos(turn) * near, -high * (1.0 - k) + math.sin(turn) * near * GROUND,
                                math.cos(turn) * far, math.sin(turn) * far * GROUND, 2.5, 4)
                bolt(frame, points, 7, 5, MAIN, fade, 0.7)


class BallLightning3D:
    """Ball Lightning: la sfera a mezz'aria, l'anello sottile a terra e le scintille dello scoppio."""

    RADIUS = BallLightning.RADIUS
    GROUND = "ball_lightning3d_ground"
    BODY = "ball_lightning3d_body"
    LIGHT = (0.6, 1.0, BallLightning.HANG, 0.4)

    @staticmethod
    def particles():
        r = Rng(321)
        out = Emitter()
        for _ in range(10):
            turn = around(r)
            out.add(SPARK, (0, BallLightning.HIGH, 0), (math.cos(turn) * r.range(60, 150), r.range(10, 90), math.sin(turn) * r.range(60, 150)), r.range(0.12, 0.26), delay=BallLightning.HANG)
        return out


class Wither(Effect):
    """Wither, avvizzimento: tre fili scuri si avvitano attorno al nemico stringendosi e scendendo, e un anello sottile a terra si chiude."""

    RADIUS = 1.5
    SIZE = (64, 64)
    ORIGIN = (32, 48)
    SECONDS = 0.6

    def draw(self, frame):
        t = self.t
        k = t / self.SECONDS
        fade = min(1.0, (1.0 - k) * 2.2)
        wide = 11.0 * (1.0 - 0.7 * ease_out(k))
        for n in range(3):
            turn = n * math.tau / 3 + t * 14.0
            y = -22 + 14 * k + n * 3
            arc(frame, 0, y, wide, turn, 2.4, 1.8, 2, MAIN, fade, 0.55)
            arc(frame, 0, y, wide, turn + 0.5, 1.2, 0.9, 5, MAIN, fade, 0.55)
        frame.ring(0, 0, self.RADIUS * PPU * (1.0 - 0.5 * k), 1.0, 3, MAIN, 0.8 * fade)


class Wither3D:
    """Wither: i fili che si avvitano attorno al nemico, l'anello a terra e qualche petalo secco che cade."""

    RADIUS = Wither.RADIUS
    GROUND = "wither3d_ground"
    BODY = "wither3d_body"

    @staticmethod
    def particles():
        r = Rng(322)
        out = Emitter()
        for _ in range(6):
            turn = around(r)
            out.add(GRIT, (math.cos(turn) * 7, r.range(12, 22), math.sin(turn) * 7), (math.cos(turn) * r.range(5, 25), r.range(-10, 20), math.sin(turn) * r.range(5, 25)), r.range(0.35, 0.55), 1, MAIN,
                    step=r.pick([2, 3, 4]), delay=r.range(0.1, 0.35))
        return out


class CanOpener(Effect):
    """Can Opener, apriscatole: una lama gira quasi tutta attorno al nemico tagliando, e l'armatura salta via a schegge."""

    RADIUS = 1.0
    SIZE = (56, 56)
    ORIGIN = (28, 42)
    SECONDS = 0.42
    CUT = 0.2
    HIGH = 11
    PREVIEW = "water"

    def draw(self, frame):
        t = self.t
        fade = 1.0 if t < self.CUT + 0.04 else max(0.0, 1.0 - (t - self.CUT - 0.04) / 0.18)
        sweep = math.tau * 0.8 * min(t / self.CUT, 1.0)
        arc(frame, 0, -self.HIGH, 9.0, -2.2, sweep, 2.2, 4, MAIN, fade, 0.6)
        arc(frame, 0, -self.HIGH, 9.5, -2.2, sweep, 0.9, 7, MAIN, fade, 0.6)
        if t < self.CUT + 0.03:
            turn = -2.2 + sweep
            x, y = math.cos(turn) * 9.0, -self.HIGH + math.sin(turn) * 9.0 * 0.6
            star(frame, x, y, 3)
            frame.glow(x, y, 6.0, 0.5)
        frame.ring(0, 0, self.RADIUS * PPU, 1.0, 3, GREY, 0.6 * fade)


class CanOpener3D:
    """Can Opener: la lama che gira attorno al nemico, le scintille del taglio e le schegge d'armatura che volano via."""

    RADIUS = CanOpener.RADIUS
    GROUND = "can_opener3d_ground"
    BODY = "can_opener3d_body"

    @staticmethod
    def particles():
        r = Rng(323)
        out = Emitter()
        for _ in range(8):
            turn = around(r)
            out.add(SPARK, (math.cos(turn) * 8, CanOpener.HIGH, math.sin(turn) * 8), (math.cos(turn) * r.range(40, 110), r.range(10, 70), math.sin(turn) * r.range(40, 110)), r.range(0.1, 0.2),
                    ramp=GREY, delay=r.range(0.0, CanOpener.CUT))
        for _ in range(5):
            turn = around(r)
            out.add(GRIT, (0, CanOpener.HIGH, 0), (math.cos(turn) * r.range(30, 80), r.range(60, 120), math.sin(turn) * r.range(30, 80)), r.range(0.3, 0.45), r.pick([1, 2]), GREY,
                    step=r.pick([4, 5, 6]), delay=CanOpener.CUT, shadow=True)
        return out


class CoupDeGrace(Effect):
    """Coup de Grace, colpo di grazia: una lama stretta piomba dall'alto sul nemico, con un lampo a croce quando arriva."""

    RADIUS = 1.5
    SIZE = (64, 120)
    ORIGIN = (32, 104)
    SECONDS = 0.5
    DROP = 0.09
    PREVIEW = "water"

    def draw(self, frame):
        t = self.t
        y = -64.0 * (1.0 - t / self.DROP) if t < self.DROP else 0.0
        alpha = 1.0 if t < 0.3 else max(0.0, 1.0 - (t - 0.3) / 0.2)
        top = y - 24
        frame.tri(-3, top, 3, top, 0, y, 4, MAIN, alpha)
        frame.tri(-1.2, top, 1.2, top, 0, y - 2, 7, MAIN, alpha)
        frame.line(-6, top, 6, top, 6, MAIN, alpha)
        frame.line(0, top - 6, 0, top, 5, MAIN, alpha)
        if t < self.DROP:
            frame.line(0, top - 20, 0, top - 7, lambda u: 2 + int(u * 3.9), MAIN, 0.7)
            return
        if t < self.DROP + 0.1:
            star(frame, 0, -2, 6)
            frame.line(-11, -2, 11, -2, 7, MAIN)
            frame.glow(0, -2, 15.0, 0.8)
        frame.ring(0, 0, self.RADIUS * PPU * ease_out(clamp01((t - self.DROP) / 0.25)), 1.2, 5, MAIN, 0.9 * alpha)


class CoupDeGrace3D:
    """Coup de Grace: la lama che piomba, l'anello sottile a terra e le scintille dell'urto."""

    RADIUS = CoupDeGrace.RADIUS
    GROUND = "coup_de_grace3d_ground"
    BODY = "coup_de_grace3d_body"
    LIGHT = (0.5, 1.2, CoupDeGrace.DROP, 0.3)

    @staticmethod
    def particles():
        r = Rng(324)
        out = Emitter()
        for _ in range(10):
            turn = around(r)
            out.add(SPARK, (0, 3, 0), (math.cos(turn) * r.range(60, 150), r.range(30, 110), math.sin(turn) * r.range(60, 150)), r.range(0.12, 0.26), ramp=GREY, delay=CoupDeGrace.DROP)
        return out


class Puffball(Effect):
    """Puffball, vescia: il fungo scoppia in pochi sbuffi; un anello sottile segna fin dove arriva la nube di spore."""

    RADIUS = 1.8
    SIZE = (80, 64)
    ORIGIN = (40, 48)
    SECONDS = 0.5
    PREVIEW = "nature"

    def draw(self, frame):
        t = self.t
        k = t / self.SECONDS
        fade = min(1.0, (1.0 - k) * 2.0)
        if t < 0.08:
            swell = 1.0 + t / 0.08 * 0.5
            frame.disc(0, -4, 5.0 * swell, 4, MAIN, 1.0, 0.7)
            frame.disc(-1, -6, 2.4 * swell, 6, MAIN, 1.0, 0.7)
        frame.ring(0, 0, self.RADIUS * PPU * ease_out(k), 1.4, 4, MAIN, 0.7 * fade)
        for n in range(4):
            turn = n * 1.571 + 0.5
            away = 5 + 9 * ease_out(k)
            frame.soft_disc(math.cos(turn) * away, -6 + math.sin(turn) * away * 0.5 - 4 * k, 3.5 + 2.5 * k, 5, MAIN, 0.7 * fade)


class Puffball3D:
    """Puffball: gli sbuffi dello scoppio, l'anello sottile a terra e le spore che salgono."""

    RADIUS = Puffball.RADIUS
    GROUND = "puffball3d_ground"
    BODY = "puffball3d_body"

    @staticmethod
    def particles():
        r = Rng(325)
        out = Emitter()
        for _ in range(14):
            turn = around(r)
            push = r.range(40, 110)
            out.add(EMBER, (0, r.range(4, 9), 0), (math.cos(turn) * push, r.range(0, 30), math.sin(turn) * push), r.range(0.35, 0.6), step=7, bounce=False)
        return out


# ---------------------------------------------------------------------------
# Cerchi: aree che restano. Segnano il bordo e hanno pochi accenti dentro.
# ---------------------------------------------------------------------------

class Lasting(Effect):
    """Base delle aree che restano: un inizio, un giro che si ripete finche' durano e una chiusura."""

    INTRO = 0.3
    LOOP = 0.8
    SECONDS = 1.5
    FPS = 20


class Sinkhole(Lasting):
    """Sinkhole, voragine: il bordo del terreno che cede, crepe corte verso l'interno e un buco piccolo al centro."""

    RADIUS = 2.5
    SIZE = (104, 96)
    ORIGIN = (52, 52)
    PREVIEW = "earth"

    def draw(self, frame):
        show, phase, gone = loop_times(self)
        reach = self.RADIUS * PPU * ease_out(min(self.t / self.INTRO, 1.0))
        alpha = 1.0 - gone
        frame.ring(0, 0, reach, 2.0, 1, GREY, 0.9 * alpha)
        frame.ring(0, 0, reach - 1.5, 0.8, 4, GREY, alpha)
        frame.disc(0, 0, reach * 0.28, 0, GREY, 0.95 * alpha, GROUND)
        frame.ring(0, 0, reach * 0.28, 1.2, 2, GREY, alpha)
        state = np.random.RandomState(7)
        cracks = []
        for n in range(8):
            turn = math.tau * n / 8 + state.uniform(-0.2, 0.2)
            inner = reach * state.uniform(0.5, 0.72)
            bend = turn + state.uniform(-0.25, 0.25)
            cracks.append((math.cos(turn) * reach, math.sin(turn) * reach, math.cos(bend) * inner, math.sin(bend) * inner, lambda u: 2 - int(u * 1.9)))
        ground_lines(frame, cracks, GREY, alpha)
        # Un sassolino chiaro che gira sul bordo del buco: il terreno si muove ancora.
        glint = phase * math.tau
        ground_lines(frame, [(math.cos(glint) * reach * 0.28, math.sin(glint) * reach * 0.28, math.cos(glint) * reach * 0.34, math.sin(glint) * reach * 0.34, 5)], GREY, alpha * show)


class Sinkhole3D:
    """Sinkhole: tutto steso a terra; in piu' qualche sasso che dal bordo rotola nel buco, a ogni giro."""

    RADIUS = Sinkhole.RADIUS
    GROUND = "sinkhole3d_ground"
    BODY = None
    REPEAT = Sinkhole.LOOP

    @staticmethod
    def particles():
        r = Rng(331)
        out = Emitter()
        reach = Sinkhole.RADIUS * PPU
        for _ in range(5):
            turn = around(r)
            out.add(GRIT, (math.cos(turn) * reach * 0.9, r.range(3, 7), math.sin(turn) * reach * 0.9), (-math.cos(turn) * r.range(40, 70), r.range(10, 40), -math.sin(turn) * r.range(40, 70)),
                    r.range(0.4, 0.6), 1, GREY, step=r.pick([4, 5, 6]), delay=r.range(0.0, 0.5), shadow=True)
        return out


def mushroom(frame, x, y, grown, bob, alpha=1.0):
    """Un funghetto: gambo chiaro e cappella col riflesso e due puntini."""
    if grown <= 0.05:
        return
    tall = 5.0 * grown
    frame.line(x, y, x, y - tall, 6, GREY, alpha)
    frame.line(x + 1, y, x + 1, y - tall, 5, GREY, alpha)
    top = y - tall - 1 + bob
    frame.disc(x + 0.5, top, 4.6 * grown, 3, MAIN, alpha, 0.7)
    frame.disc(x, top - 1, 3.2 * grown, 5, MAIN, alpha, 0.7)
    if grown > 0.7:
        frame.put(x - 2, top - 1, 7, MAIN, alpha)
        frame.put(x + 2, top, 7, MAIN, alpha)


FAIRY_SPOTS = [(math.cos(n * math.tau / 9 + 0.3) * 0.92, math.sin(n * math.tau / 9 + 0.3) * 0.92, 0.85 + 0.3 * ((n * 4) % 5) / 4, 0.04 * ((n * 5) % 9), ((n * 7) % 9) / 9.0)
               for n in range(9)]


class FairyRing(Lasting):
    """Fairy Ring, cerchio delle fate: nove funghetti sul bordo del cerchio e un filo d'anello a terra; dentro non c'e' niente."""

    RADIUS = 3.0
    SIZE = (120, 112)
    ORIGIN = (60, 64)
    PREVIEW = "nature"

    def draw(self, frame):
        show, phase, gone = loop_times(self)
        reach = self.RADIUS * PPU
        frame.ring(0, 0, reach * 0.92, 1.0, 3, MAIN, 0.45 * show)
        for x, z, size, late, shift in FAIRY_SPOTS:
            grown = ease_out(clamp01((self.t - late) / self.INTRO)) * (1.0 - gone) * size
            mushroom(frame, x * reach, z * reach * GROUND, grown, math.sin((phase + shift) * math.tau) * 0.6, 1.0 - gone)


class MushroomOne(Lasting):
    """Un funghetto solo: spunta, dondola finche' dura, si ritira. Fairy Ring lo mette nove volte sul bordo."""

    RADIUS = 1.0
    SIZE = (24, 28)
    ORIGIN = (12, 22)
    PREVIEW = "nature"

    def draw(self, frame):
        _, phase, gone = loop_times(self)
        mushroom(frame, 0, 0, ease_out(clamp01(self.t / self.INTRO)) * (1.0 - gone), math.sin(phase * math.tau) * 0.6, 1.0 - gone)


class FairyRing3D:
    """Fairy Ring: i funghetti in piedi sul bordo, ognuno al suo posto, il filo d'anello a terra e qualche luccichio."""

    RADIUS = FairyRing.RADIUS
    GROUND = "fairy_ring3d_ground"
    BODY = "mushroom3d_one"
    SPOTS = [(x * FairyRing.RADIUS * PPU, z * FairyRing.RADIUS * PPU, size, late, shift) for x, z, size, late, shift in FAIRY_SPOTS]
    REPEAT = 1.0

    @staticmethod
    def particles():
        r = Rng(332)
        out = Emitter()
        reach = FairyRing.RADIUS * PPU * 0.92
        for _ in range(3):
            turn = around(r)
            out.add(STAR, (math.cos(turn) * reach, r.range(8, 14), math.sin(turn) * reach), (0, r.range(8, 18), 0), r.range(0.3, 0.45), 2, delay=r.range(0.0, 0.8), bounce=False)
        return out


BLIGHT_SPOTS = [(math.cos(n * 2.39996 + 1.0) * (0.35 + 0.1 * n), math.sin(n * 2.39996 + 1.0) * (0.35 + 0.1 * n), 0.8 + 0.25 * (n % 3), 0.05 * n, ((n * 3) % 5) / 5.0) for n in range(5)]


def pustule(frame, x, y, grown, swell, alpha=1.0):
    """Una bolla della piaga su un gambo corto e storto."""
    if grown <= 0.05:
        return
    frame.line(x, y, x + 1, y - 4 * grown, 2, MAIN, alpha)
    size = (2.2 + swell) * grown
    frame.disc(x + 1, y - 4 * grown - size, size, 4, MAIN, alpha)
    frame.disc(x + 0.5, y - 4 * grown - size - 0.5, size * 0.55, 6, MAIN, alpha)


class Blight(Lasting):
    """Blight, piaga: un bordo spezzato e scuro, qualche macchia a terra e cinque bolle che pulsano; il resto del cerchio resta vuoto."""

    RADIUS = 2.5
    SIZE = (104, 96)
    ORIGIN = (52, 56)

    def draw(self, frame):
        show, phase, gone = loop_times(self)
        reach = self.RADIUS * PPU * ease_out(min(self.t / self.INTRO, 1.0))
        alpha = 1.0 - gone
        # Il bordo: quattro pezzi d'anello, non un cerchio pieno.
        for n in range(4):
            ground_arc(frame, reach, n * 1.571 + 0.2, 1.05, 1.6, 1 if n % 2 else 2, MAIN, 0.85 * alpha)
        state = np.random.RandomState(11)
        for n in range(6):
            turn, away = state.uniform(0, math.tau), reach * state.uniform(0.45, 0.85)
            frame.disc(math.cos(turn) * away, math.sin(turn) * away * GROUND, state.uniform(2.5, 4.5), 1, MAIN, 0.7 * alpha, GROUND)
        for x, z, size, late, shift in BLIGHT_SPOTS:
            grown = ease_out(clamp01((self.t - late) / self.INTRO)) * (1.0 - gone) * size
            pustule(frame, x * reach, z * reach * GROUND, grown, math.sin((phase + shift) * math.tau) * 0.7, alpha)


class PustuleOne(Lasting):
    """Una bolla della piaga: spunta, pulsa finche' dura, si affloscia. Blight la mette in cinque punti."""

    RADIUS = 1.0
    SIZE = (20, 24)
    ORIGIN = (9, 20)

    def draw(self, frame):
        _, phase, gone = loop_times(self)
        pustule(frame, 0, 0, ease_out(clamp01(self.t / self.INTRO)) * (1.0 - gone), math.sin(phase * math.tau) * 0.7, 1.0 - gone)


class Blight3D:
    """Blight: il bordo spezzato e le macchie a terra, le bolle in piedi ai loro posti e qualche bollicina che sale a ogni giro."""

    RADIUS = Blight.RADIUS
    GROUND = "blight3d_ground"
    BODY = "pustule3d_one"
    SPOTS = [(x * Blight.RADIUS * PPU, z * Blight.RADIUS * PPU, size, late, shift) for x, z, size, late, shift in BLIGHT_SPOTS]
    REPEAT = Blight.LOOP

    @staticmethod
    def particles():
        r = Rng(333)
        out = Emitter()
        for x, z, _, _, _ in Blight3D.SPOTS[:4]:
            out.add(EMBER, (x, r.range(5, 9), z), (r.range(-8, 8), r.range(15, 30), r.range(-8, 8)), r.range(0.35, 0.55), step=6, delay=r.range(0.0, 0.6), bounce=False)
        return out


# ---------------------------------------------------------------------------
# Colpi che arrivano dopo il lancio: li fa partire il combattimento
# ---------------------------------------------------------------------------

class CrystalHit(Effect):
    """Crystal Shower, un cristallo solo e piccolo: cade di traverso, si pianta, va in pezzi. Il combattimento ne fa cadere uno per colpo, dove colpisce."""

    # La misura con cui il combattimento mostra il lampo di un cristallo
    # (CRYSTAL_FLASH_RADIUS in combat.gd): cosi' nel gioco e' grande com'e' disegnato.
    RADIUS = 0.45
    SIZE = (48, 96)
    ORIGIN = (30, 88)
    SECONDS = CrystalOne.SECONDS
    PREVIEW = "earth"

    def draw(self, frame):
        u = self.t
        high, wide = 14.0, 6.5
        if u < 0.13:
            k = u / 0.13
            x, y = -17 * (1.0 - k), -62 * (1.0 - k)
            frame.line(x - 5, y - high - 14, x - 1, y - high, lambda v: 2 + int(v * 3.5), MAIN, 0.8)
            crystal(frame, x, y, high, wide, -high * 0.27, 1.0, MAIN, both=True)
            frame.glow(x, y - high * 0.5, 5.0, 0.3)
            return
        gone = clamp01((u - 0.55) / 0.05)
        crystal(frame, -wide * 0.7, 1, high * 0.45, wide * 0.7, -2.0, 1.0 - gone)
        crystal(frame, 0, 0, high, wide, 1.0, 1.0 - gone)
        if u < 0.2:
            star(frame, 1, -high, 2)
            frame.glow(0, -3, 6.0, 0.5)


class CrystalHit3D:
    """Un cristallo della pioggia: in piedi dove cade, con le scintille dell'urto e le schegge quando si rompe."""

    RADIUS = CrystalHit.RADIUS
    GROUND = None
    BODY = "crystal_drop"

    @staticmethod
    def particles():
        r = Rng(341)
        out = Emitter()
        for _ in range(3):
            turn = around(r)
            out.add(SPARK, (0, 3, 0), (math.cos(turn) * r.range(50, 120), r.range(40, 110), math.sin(turn) * r.range(50, 120)), r.range(0.12, 0.26), delay=0.13)
        for _ in range(3):
            out.add(GRIT, (r.range(-2, 2), r.range(2, 12), r.range(-2, 2)), (r.range(-55, 55), r.range(10, 70), r.range(-55, 55)), r.range(0.2, 0.36), 1, MAIN,
                    step=r.pick([5, 6, 7]), delay=0.55, shadow=True)
        return out


class Flytrap(Effect):
    """Flytrap, pianta carnivora: due fauci verdi coi denti si chiudono di scatto sul nemico, tengono un attimo e si riaprono."""

    RADIUS = 0.8
    SIZE = (56, 56)
    ORIGIN = (28, 44)
    SECONDS = 0.5
    SNAP = 0.07
    PREVIEW = "nature"

    def draw(self, frame):
        t = self.t
        shut = clamp01(t / self.SNAP) ** 2 if t < 0.34 else 1.0 - clamp01((t - 0.34) / 0.16)
        alpha = 1.0 if t < 0.4 else max(0.0, 1.0 - (t - 0.4) / 0.1)
        gap = 9.0 * (1.0 - shut) + 1.0
        frame.line(0, 0, 0, -5, 3, MAIN, alpha)
        frame.line(1, 0, 1, -5, 2, MAIN, alpha)
        for side in (-1, 1):
            x = side * gap
            # La fauce: una mezzaluna in piedi, panciuta verso fuori.
            arc(frame, x - side * 6.0, -12, 9.0, (0.0 if side < 0 else math.pi) - 1.0, 2.0, 2.6, 3, MAIN, alpha, 1.0)
            arc(frame, x - side * 6.0, -12, 9.5, (0.0 if side < 0 else math.pi) - 0.8, 1.6, 1.0, 5, MAIN, alpha, 1.0)
            for k in range(4):
                y = -18 + k * 4
                frame.tri(x + side * 1.0, y - 1.3, x + side * 1.0, y + 1.3, x - side * 2.2, y, 7, MAIN, alpha)
        if self.SNAP <= t < self.SNAP + 0.08:
            star(frame, 0, -12, 4)
            frame.glow(0, -12, 9.0, 0.5)
        frame.ring(0, 0, self.RADIUS * PPU, 1.0, 3, MAIN, 0.6 * alpha)


class Flytrap3D:
    """Flytrap: le fauci in piedi che si chiudono, un filo d'anello a terra e qualche pezzetto di foglia che salta."""

    RADIUS = Flytrap.RADIUS
    GROUND = "flytrap3d_ground"
    BODY = "flytrap3d_body"

    @staticmethod
    def particles():
        r = Rng(342)
        out = Emitter()
        for _ in range(6):
            turn = around(r)
            out.add(GRIT, (0, 12, 0), (math.cos(turn) * r.range(30, 70), r.range(40, 100), math.sin(turn) * r.range(30, 70)), r.range(0.25, 0.4), 1, MAIN, step=r.pick([4, 5, 6]), delay=Flytrap.SNAP)
        return out


class Tripwire(Effect):
    """Tripwire, filo d'inciampo che scatta: lungo il filo spuntano una dopo l'altra piccole lame, restano un attimo luccicando e rientrano."""

    RADIUS = 8.0
    WIDTH = 0.8
    SIZE = (int(RADIUS * PPU) + 24, 32)
    ORIGIN = (10, 24)
    INTRO = 0.1
    LOOP = 0.2
    SECONDS = 0.45
    FPS = 20
    COUNT = 11
    FLAT = True
    PREVIEW = "water"

    def draw(self, frame):
        t = self.t
        length = self.RADIUS * PPU
        _, phase, gone = loop_times(self)
        frame.line(0, 0, length, 0, 3, MAIN, 0.8 * (1.0 - gone))
        for k in range(self.COUNT):
            x = 6 + k * (length - 12) / (self.COUNT - 1)
            up = ease_out(clamp01((t - k / self.COUNT * self.INTRO) / 0.05)) * (1.0 - gone)
            tall = 7.0 * up
            if tall < 1.0:
                continue
            frame.tri(x - 2.2, 0, x + 2.2, 0, x + 0.6, -tall, 4, MAIN)
            frame.tri(x - 0.4, 0, x + 2.2, 0, x + 0.6, -tall, 6, MAIN)
            if int(phase * self.COUNT) == k:
                frame.put(x + 0.6, -tall, 7, MAIN)
                frame.put(x + 0.6, -tall - 1, 7, MAIN)


def tripwire_bits():
    r = Rng(343)
    out = Emitter()
    length = Tripwire.RADIUS * PPU
    for _ in range(8):
        x = r.range(6, length)
        out.add(SPARK, (x, 5, 0), (r.range(-30, 30), r.range(40, 100), r.sign() * r.range(20, 70)), r.range(0.1, 0.2), ramp=GREY, delay=x / length * Tripwire.INTRO)
    return out


# ---------------------------------------------------------------------------
# Trappole che scattano nel duello. Sono in scala col boss (alto 6 unita', cioe'
# 96 pixel), non coi mostri: la rincorsa (BITE) e' il passo del boss che ci
# finisce dentro, poi scattano. Nella partita non si usano.
# ---------------------------------------------------------------------------

class Snap(Effect):
    """Base delle trappole del duello: aperta fino a BITE, poi scatta, tiene e sparisce."""

    BITE = 0.4
    SECONDS = 1.3
    RADIUS = 2.0

    def times(self):
        """Quanto e' spuntata, quanto e' scattata (0-1, con un piccolo rimbalzo), quanto si vede."""
        u = self.t - self.BITE
        shut = clamp01(u / 0.07) ** 2
        if 0.07 < u < 0.2:
            shut -= 0.1 * math.sin((u - 0.07) / 0.13 * math.pi)
        return ease_out(self.t / 0.14), shut, 1.0 - clamp01((self.t - self.SECONDS + 0.25) / 0.22)


def turned(points, angle, side):
    """Punti di una fauce di destra, aperta di angle attorno alla cerniera; side = -1 la specchia."""
    c, s = math.cos(angle), math.sin(angle)
    return [(side * (x * c - y * s), x * s + y * c) for x, y in points]


class TrapSnap(Snap):
    """Tagliola: due archi di ferro dentati si chiudono di scatto sulla gamba del boss, con la catena che si tende."""

    SIZE = (136, 88)
    ORIGIN = (68, 78)
    PREVIEW = "water"

    def draw(self, frame):
        out, shut, alpha = self.times()
        angle = math.radians(50.0) * (1.0 - shut) * out
        tall = 46.0 * (0.35 + 0.65 * out)
        shake = math.sin(self.t * 90.0) * 1.2 if self.BITE < self.t < self.BITE + 0.25 else 0.0
        # La catena col picchetto, tesa quando morde.
        for k in range(8):
            u = (k + 0.5) / 8
            sag = 3.0 * math.sin(u * math.pi) * (1.0 - shut)
            frame.ring(-14 - 44 * u, -2 + sag, 3.0, 1.4, 5 if k % 2 else 3, GREY, alpha * out, 0.7)
        capsule(frame, -60, 2, -60, -9, 1.8, 4, GREY, alpha * out)
        # La base, le due molle.
        capsule(frame, -15, 0, 15, 0, 3.2, 2, GREY, alpha * out)
        capsule(frame, -13, -1, 13, -1, 1.2, 5, GREY, alpha * out)
        for side in (-1, 1):
            capsule(frame, side * 15, -1, side * (24 - 5 * shut), -4 - 7 * shut, 2.4, 3, GREY, alpha * out)
        rim = [(4.0 + 17.0 * math.sin(math.pi * u) ** 0.75, -tall * u) for u in np.linspace(0.0, 1.0, 13)]
        for side in (-1, 1):
            jaw = [(x + shake, y - 2) for x, y in turned(rim, angle, side)]
            for (ax, ay), (bx, by) in zip(jaw, jaw[1:]):
                capsule(frame, ax, ay, bx, by, 3.4, 2, GREY, alpha)
            for (ax, ay), (bx, by) in zip(jaw, jaw[1:]):
                capsule(frame, ax, ay, bx, by, 1.8, 4, MAIN, alpha)
                frame.line(ax + side, ay - 1, bx + side, by - 1, 7, MAIN, alpha)
            for k in range(2, 12, 2):
                x, y = rim[k if side > 0 else k - 1]
                teeth = [(x - 1, y - 3.6), (x - 1, y + 3.6), (x - 14.0, y + (1.8 if side > 0 else -1.8))]
                (ax, ay), (bx, by), (cx, cy) = [(px + shake, py - 2) for px, py in turned(teeth, angle, side)]
                frame.tri(ax, ay, bx, by, cx, cy, 6, GREY, alpha)
                frame.put(cx, cy, 7, MAIN, alpha)
        u = self.t - self.BITE
        if 0.03 <= u < 0.16:
            star(frame, 0, -26, 16 - 60 * u)
            frame.glow(0, -26, 34.0, 0.8 * (1.0 - u / 0.16))


class LatchOn(Effect):
    """Latch On: due file di denti si chiudono sul nemico e non mollano: tremano e tirano finche' durano."""

    SIZE = (56, 52)
    ORIGIN = (28, 44)
    SECONDS = 1.3
    RADIUS = 2.3  # piu' grande del raggio della mossa: la bocca resta alta quanto un nemico
    BITE = 0.12
    PREVIEW = "water"

    def draw(self, frame):
        u = self.t - self.BITE
        shut = clamp01(self.t / self.BITE) ** 2
        alpha = 1.0 - clamp01((self.t - self.SECONDS + 0.2) / 0.18)
        gap = 13.0 * (1.0 - shut)
        tug = 1.6 * math.sin(u * 24.0) * clamp01(1.2 - u) if u > 0.0 else 0.0
        wide, middle = 15.0, -13.0
        for way in (-1, 1):
            points = []
            for s in np.linspace(-1.0, 1.0, 9):
                points.append((tug + s * wide, middle + way * (gap + 9.0 * (1.0 - s * s) + 0.5)))
            for (ax, ay), (bx, by) in zip(points, points[1:]):
                capsule(frame, ax, ay, bx, by, 2.4, 2, MAIN, alpha)
            for (ax, ay), (bx, by) in zip(points, points[1:]):
                frame.line(ax, ay + way, bx, by + way, 5, MAIN, alpha)
            for k in range(5):
                s = (k - 2.0 + (0.5 if way > 0 else 0.0)) / 2.6
                if abs(s) > 0.92:
                    continue
                x, base = tug + s * wide, middle + way * (gap + 9.0 * (1.0 - s * s))
                fang = (11.0 if k in (1, 3) else 7.5) * (1.0 - 0.4 * s * s)
                frame.tri(x - 2.6, base, x + 2.6, base, x - s * 2.0, base - way * fang, 6, GREY, alpha)
                frame.line(x - 0.6, base, x - s * 2.0, base - way * (fang - 1.0), 7, GREY, alpha)
        if 0.0 <= u < 0.1:
            star(frame, tug, middle, 9 - 60 * u)
            frame.glow(tug, middle, 14.0, 0.6 * (1.0 - u / 0.1))


class LatchOn3D:
    """La presa: i denti in piedi addosso al nemico, e la terra che i due smuovono tirando."""

    RADIUS = LatchOn.RADIUS
    GROUND = None
    BODY = "latch_on"
    LIGHT = (0.7, 1.6, LatchOn.BITE, 0.2)

    @staticmethod
    def particles():
        r = Rng(421)
        out = Emitter()
        for _ in range(12):
            turn = around(r)
            push = r.range(30, 90)
            out.add(SPARK, (r.range(-6, 6), r.range(8, 20), 2), (math.cos(turn) * push, r.range(20, 110), math.sin(turn) * push), r.range(0.15, 0.35), delay=LatchOn.BITE)
        for k in range(18):
            turn = around(r)
            push = r.range(15, 45)
            out.add(DUST, (math.cos(turn) * 8, 2, math.sin(turn) * 5), (math.cos(turn) * push, r.range(8, 30), math.sin(turn) * push), r.range(0.3, 0.55), r.range(1.6, 2.6), GREY, step=r.pick([3, 4]), delay=LatchOn.BITE + r.range(0.05, 0.9))
        return out


def scute(frame, x, y, wide, tall, turn, steps, alpha=1.0):
    """Uno scudo del guscio: un esagono girato di turn, dal bordo scuro al centro chiaro."""
    for grow, step in zip((1.0, 0.76, 0.42), steps):
        corners = []
        for k in range(6):
            a = math.tau * k / 6 + math.pi / 6
            px, py = math.cos(a) * wide * grow, math.sin(a) * tall * grow
            corners.append((x + px * math.cos(turn) - py * math.sin(turn), y + px * math.sin(turn) + py * math.cos(turn)))
        for k in range(6):
            (ax, ay), (bx, by) = corners[k], corners[(k + 1) % 6]
            frame.tri(x, y, ax, ay, bx, by, step, MAIN, alpha)


class Backlash(Effect):
    """Backlash: le piastre di un guscio si chiudono a cupola sopra chi va coperto, e le fughe fra l'una e l'altra si accendono: aspetta i colpi."""

    RADIUS = 1.3
    SIZE = (76, 80)
    ORIGIN = (38, 64)
    SECONDS = 0.9
    SHUT = 0.18
    PREVIEW = "plain"

    def draw(self, frame):
        t = self.t
        come = clamp01(t / self.SHUT) ** 2
        alpha = 1.0 if t < 0.6 else max(0.0, 1.0 - (t - 0.6) / 0.3)
        swell = 1.0 + 0.45 * (1.0 - come)
        wide, tall = 25.0 * swell, 45.0 * swell
        frame.ring(0, 0, 26 * swell, 2.0, 3, MAIN, 0.9 * alpha * come)
        dx, dy = frame.px / wide, (frame.py - 2.0) / tall
        dist = np.hypot(dx, dy)
        dome = (dist <= 1.0) & (frame.py <= 2.0)
        # Il guscio: piu' gonfio verso il bordo, a esagoni grandi.
        bulge = 1.0 / np.sqrt(np.maximum(1.05 - dist ** 2 * 0.7, 0.1))
        size = 15.0
        gx, gy = frame.px * bulge / size, (frame.py + 22.0) * bulge / size
        best = np.full(frame.px.shape, 9.0)
        second = np.full(frame.px.shape, 9.0)
        for row in range(-3, 4):
            for col in range(-3, 4):
                cx, cy = col + (0.5 if row % 2 else 0.0), row * 0.866
                far = np.hypot(gx - cx, gy - cy)
                second = np.where(far < best, best, np.minimum(second, far))
                best = np.minimum(best, far)
        edge = second - best
        # In alto le piastre sono piene, davanti a chi e' coperto si vede attraverso.
        frame.fill(dome & (edge > 0.17) & (dist > 0.72), 3, MAIN, alpha * come)
        frame.fill(dome & (edge > 0.5) & (dist > 0.72), 5, MAIN, alpha * come)
        frame.fill(dome & (edge > 0.17) & (dist <= 0.72), 4, MAIN, 0.28 * alpha * come)
        frame.fill(dome & (edge <= 0.17), 1, MAIN, alpha * come)
        frame.fill((np.abs(dist - 1.0) * wide <= 2.4) & (frame.py <= 2.0), 1, MAIN, alpha)
        frame.fill((np.abs(dist - 1.0) * wide <= 1.1) & (frame.py <= 2.0), 6, MAIN, alpha)
        # Una luce scende per le fughe, due volte: il guscio aspetta i colpi.
        if t > self.SHUT:
            level = -46.0 + ((t - self.SHUT) * 150.0) % 60.0
            frame.fill(dome & (edge <= 0.17) & (np.abs(frame.py - level) < 5.0), 7, MAIN, alpha)
        if self.SHUT <= t < self.SHUT + 0.1:
            frame.glow(0, -20, 30.0, 0.7)


class Backlash3D:
    """Backlash: la cupola di piastre in piedi, l'anello a terra e le scintille di quando si chiude."""

    RADIUS = Backlash.RADIUS
    GROUND = "backlash3d_ground"
    BODY = "backlash3d_body"
    LIGHT = (0.5, 1.5, Backlash.SHUT, 0.3)

    @staticmethod
    def particles():
        r = Rng(431)
        out = Emitter()
        for _ in range(14):
            turn = around(r)
            out.add(SPARK, (math.cos(turn) * 20, r.range(6, 38), math.sin(turn) * 12), (math.cos(turn) * r.range(30, 90), r.range(10, 80), math.sin(turn) * 40), r.range(0.12, 0.26), ramp=GREY, delay=Backlash.SHUT)
        return out


class BacklashBurst(Effect):
    """Il guscio che si apre: le piastre schizzano in tutte le direzioni fin dove arriva il colpo, e un filo ne segna il bordo."""

    RADIUS = 3.5
    SIZE = (128, 96)
    ORIGIN = (64, 60)
    SECONDS = 0.5
    PREVIEW = "plain"

    def draw(self, frame):
        k = clamp01(self.t / self.SECONDS)
        out = ease_out(clamp01(k * 1.5))
        reach = self.RADIUS * PPU
        alpha = min(1.0, (1.0 - k) * 2.4)
        frame.ring(0, 0, reach * out, 2.4 - 1.4 * k, 5, MAIN, alpha)
        frame.ring(0, 0, reach * out * 0.86, 1.2, 3, MAIN, 0.6 * alpha)
        for n in range(9):
            turn = math.tau * n / 9 + 0.2 + 0.12 * (n % 3)
            far = reach * (0.94 if n % 2 else 0.78) * out
            x, y = math.cos(turn) * far, math.sin(turn) * far * GROUND - 7 - 13 * math.sin(clamp01(k * 1.5) * math.pi)
            size = 9.0 * (1.0 - 0.4 * k)
            back = 13.0 * (1.0 - k)
            frame.line(x - math.cos(turn) * back, y - math.sin(turn) * back * GROUND, x, y, 4, MAIN, 0.8 * alpha)
            scute(frame, x, y, size, size * 0.8, turn + k * 7.0, (1, 4, 6), alpha)
        if k < 0.25:
            frame.disc(0, -14, 11 * (1.0 - k * 3.0), 7, MAIN)
            frame.glow(0, -14, 34.0, 0.9 * (1.0 - k / 0.25))


class BacklashBurst3D:
    """Il guscio che si apre: piastre in volo, il filo del bordo, schegge e polvere."""

    RADIUS = BacklashBurst.RADIUS
    GROUND = "backlash_burst3d_ground"
    BODY = "backlash_burst3d_body"
    LIGHT = (1.3, 3.4, 0.03, 0.3)

    @staticmethod
    def particles():
        r = Rng(432)
        out = Emitter()
        for _ in range(26):
            turn, push = around(r), r.range(90, 210)
            out.add(GRIT, (math.cos(turn) * 8, r.range(8, 26), math.sin(turn) * 8), (math.cos(turn) * push, r.range(30, 130), math.sin(turn) * push), r.range(0.3, 0.55), r.pick([1, 2, 2]), step=r.pick([3, 4, 5]))
        for _ in range(12):
            turn, push = around(r), r.range(60, 120)
            out.add(DUST, (math.cos(turn) * 10, 2, math.sin(turn) * 10), (math.cos(turn) * push, r.range(6, 22), math.sin(turn) * push), r.range(0.3, 0.5), r.range(2.4, 4.0), GREY)
        return out


class Feast(Effect):
    """Feast: una bocca larga quanto tutto l'arco si chiude davanti al mostro, coi denti di fuori e di dentro che si incrociano, e poi mastica."""

    RADIUS = 2.8
    ANGLE = 110.0
    SIZE = (64, 96)
    ORIGIN = (8, 48)
    SECONDS = 0.5
    BITE = 0.11
    FLAT = True
    PREVIEW = "nature"

    def draw(self, frame):
        t = self.t
        shut = clamp01(t / self.BITE) ** 2
        u = t - self.BITE
        chew = 0.35 * math.sin(clamp01((u - 0.1) / 0.14) * math.pi) if u > 0.1 else 0.0
        alpha = 1.0 - clamp01((t - self.SECONDS + 0.16) / 0.15)
        gap = 13.0 * (1.0 - shut + chew)
        half = math.radians(self.ANGLE / 2) * 0.94
        middle = self.RADIUS * PPU * 0.68
        for way in (1, -1):  # fuori, dentro
            base = middle + way * (gap + 5.5)
            turns = np.linspace(-half, half, 15)
            points = [(math.cos(a) * base, math.sin(a) * base) for a in turns]
            for (ax, ay), (bx, by) in zip(points, points[1:]):
                capsule(frame, ax, ay, bx, by, 2.6, 1, MAIN, alpha)
            for (ax, ay), (bx, by) in zip(points, points[1:]):
                capsule(frame, ax, ay, bx, by, 1.2, 4, MAIN, alpha)
            count = 9 if way > 0 else 8
            for k in range(count):
                a = -half + 2 * half * (k + 0.5) / count
                fang = (12.5 if k % 3 == 1 else 9.0) * (1.0 if way > 0 else 0.85)
                wide = 3.0 / base
                tip = base - way * fang
                frame.tri(math.cos(a - wide) * base, math.sin(a - wide) * base, math.cos(a + wide) * base, math.sin(a + wide) * base, math.cos(a) * tip, math.sin(a) * tip, 5, GREY, alpha)
                frame.line(math.cos(a) * base, math.sin(a) * base, math.cos(a) * (tip + way), math.sin(a) * (tip + way), 7, GREY, alpha)
        for beat in (0.0, 0.22):
            if 0.0 <= u - beat < 0.08:
                for a in (-0.6, 0.0, 0.6):
                    star(frame, math.cos(a) * middle, math.sin(a) * middle, 8 - 70 * (u - beat))
                frame.glow(middle, 0, 22.0, 0.6 * (1.0 - (u - beat) / 0.08))


def feast_bits():
    r = Rng(433)
    out = Emitter()
    for late, count in ((Feast.BITE, 16), (Feast.BITE + 0.22, 8)):
        for _ in range(count):
            a, far = r.range(-0.85, 0.85), r.range(22, 38)
            out.add(SPARK, (math.cos(a) * far, 11 + r.range(-5, 6), math.sin(a) * far), (math.cos(a) * r.range(20, 80), r.range(10, 90), math.sin(a) * r.range(20, 80)), r.range(0.12, 0.26), delay=late)
    for _ in range(10):
        a = r.range(-0.8, 0.8)
        out.add(GRIT, (math.cos(a) * 30, 9, math.sin(a) * 30), (r.range(-40, 60), r.range(40, 110), r.range(-50, 50)), r.range(0.3, 0.5), r.pick([1, 2]), step=r.pick([2, 3]), delay=Feast.BITE)
    return out


class TrapSnap3D:
    """La tagliola: il ferro in piedi, le scintille del morso e la terra che salta."""

    RADIUS = Snap.RADIUS
    GROUND = None
    BODY = "trap_snap"
    LIGHT = (1.2, 2.6, Snap.BITE, 0.3)

    @staticmethod
    def particles():
        r = Rng(401)
        out = Emitter()
        for _ in range(26):
            turn = around(r)
            push = r.range(50, 150)
            out.add(SPARK, (r.range(-6, 6), r.range(14, 40), 2), (math.cos(turn) * push, r.range(20, 190), math.sin(turn) * push), r.range(0.2, 0.45), ramp=GREY, delay=Snap.BITE + 0.05)
        for _ in range(16):
            turn = around(r)
            push = r.range(30, 90)
            out.add(GRIT, (math.cos(turn) * 12, 2, math.sin(turn) * 8), (math.cos(turn) * push, r.range(60, 170), math.sin(turn) * push), r.range(0.4, 0.7), r.pick([1, 2]), GREY, step=r.pick([2, 3, 4]), delay=Snap.BITE + 0.04)
        return out


class FlytrapSnap(Snap):
    """Pianta carnivora: due foglie carnose, rosse dentro e con le ciglia lunghe, spuntano da terra e si chiudono sulla gamba del boss."""

    SIZE = (120, 96)
    ORIGIN = (60, 86)
    PREVIEW = "nature"

    def draw(self, frame):
        out, shut, alpha = self.times()
        angle = math.radians(58.0) * (1.0 - shut) + math.radians(3.0)
        tall = 46.0 * (0.2 + 0.8 * out)
        chew = 1.5 * math.sin(self.t * 26.0) if self.t > self.BITE + 0.2 else 0.0
        for side in (-1, 1):
            # Le foglie basse e il gambo.
            capsule(frame, side * 3, 0, side * 24 * out, -5, 3.0, 2, MAIN, alpha)
            capsule(frame, side * 3, -1, side * 22 * out, -6, 1.2, 4, MAIN, alpha)
        capsule(frame, 0, 2, 0, -8, 4.0, 3, MAIN, alpha)
        steps = np.linspace(0.0, 1.0, 14)
        spine = [(3.0 + 13.0 * math.sin(math.pi * u) ** 0.7, -11.0 - tall * u) for u in steps]
        for side in (-1, 1):
            lobe = [(x + side * chew * u, y) for (x, y), u in zip(turned(spine, angle, side), steps)]
            inner = [(x + side * chew * u, y) for (x, y), u in zip(turned([(x - 4.5, y) for x, y in spine], angle, side), steps)]
            for (x, y), u in zip(lobe, steps):
                frame.disc(x, y, 2.5 + 6.0 * math.sin(math.pi * min(u + 0.08, 1.0)), 2, MAIN, alpha)
            for (x, y), u in zip(lobe, steps):
                frame.disc(x + side, y - 1, 1.5 + 4.6 * math.sin(math.pi * min(u + 0.08, 1.0)), 4, MAIN, alpha)
            for (x, y), u in zip(inner, steps):
                frame.disc(x, y, 0.8 + 3.4 * math.sin(math.pi * u), 3, WARM, alpha)
            for k in range(3, 14):
                x, y = spine[k]
                base = [(x - 5.0, y - 1.6), (x - 5.0, y + 1.6), (x - 17.0, y - 5.0 + (1.8 if side > 0 else -1.8))]
                (ax, ay), (bx, by), (cx, cy) = turned(base, angle, side)
                frame.tri(ax + side * chew, ay, bx + side * chew, by, cx + side * chew, cy, 6, MAIN, alpha)
        u = self.t - self.BITE
        if 0.03 <= u < 0.16:
            star(frame, 0, -34, 15 - 60 * u)
            frame.glow(0, -34, 32.0, 0.7 * (1.0 - u / 0.16))


class FlytrapSnap3D:
    """La pianta carnivora: le foglie in piedi, brandelli di foglia e terra che saltano."""

    RADIUS = Snap.RADIUS
    GROUND = None
    BODY = "flytrap_snap"
    LIGHT = (0.9, 2.6, Snap.BITE, 0.3)

    @staticmethod
    def particles():
        r = Rng(402)
        out = Emitter()
        for k in range(30):
            turn = around(r)
            push = r.range(30, 110)
            early = k < 10
            out.add(GRIT, (math.cos(turn) * 8, 2 if early else r.range(16, 46), math.sin(turn) * 6), (math.cos(turn) * push, r.range(50, 160), math.sin(turn) * push), r.range(0.4, 0.75), r.pick([1, 2]), GREY if early else MAIN, step=r.pick([3, 4, 5]), delay=0.02 if early else Snap.BITE + 0.05)
        return out


class TripwireSnap(Snap):
    """Filo d'inciampo: il boss tende il filo con la gamba, il filo si spezza e dal terreno scattano lame alte che si incrociano su di lui."""

    SIZE = (152, 96)
    ORIGIN = (76, 86)
    PREVIEW = "water"
    # (da dove spunta, quanto pende, quanto e' alta, dopo quanto)
    BLADES = ((-34, 24, 52, 0.0), (32, -25, 56, 0.02), (-18, 12, 58, 0.03), (17, -13, 55, 0.04), (0, 2, 62, 0.05), (-46, 15, 34, 0.06), (45, -16, 36, 0.07))

    def draw(self, frame):
        out, _, alpha = self.times()
        u = self.t - self.BITE
        for side in (-1, 1):
            capsule(frame, side * 62, 2, side * 62, -13 * out, 2.0, 3, GREY, alpha)
            frame.line(side * 62, 0, side * 62, -13 * out, 6, GREY, alpha)
        if u < 0.0:
            pull = clamp01((self.t - 0.22) / 0.18)
            glint = 7 if int(self.t * 30) % 3 else 5
            frame.line(62, -10, -9 * pull, -10 - 3 * pull, glint, MAIN, out)
            frame.line(-62, -10, -9 * pull, -10 - 3 * pull, glint, MAIN, out)
        elif u < 0.2:
            # Il filo spezzato che frusta via.
            for side in (-1, 1):
                rope(frame, [(side * (62 - 10 * k), -10 - k * k * 40 * u) for k in range(5)], 0.6, 5, 7, MAIN, 1.0 - u / 0.2)
        for x, lean, tall, late in self.BLADES:
            v = u - late
            if v < 0.0:
                continue
            up = tall * ease_out(v / 0.07) * (1.0 + 0.08 * max(0.0, 1.0 - v / 0.2))
            tip = (x + lean * up / tall, -up)
            frame.tri(x - 4.5, 1, x + 4.5, 1, tip[0], tip[1], 3, GREY, alpha)
            frame.tri(x - 1.0, 1, x + 4.5, 1, tip[0], tip[1], 5, MAIN, alpha)
            frame.line(x + 1, 0, tip[0], tip[1], 7, MAIN, alpha)
            if v < 0.1:
                star(frame, tip[0], tip[1], 7 - 60 * v)
                frame.glow(tip[0], tip[1], 14.0, 0.7)


class TripwireSnap3D:
    """Il filo d'inciampo: le lame in piedi, scintille lungo ognuna e terra alla base."""

    RADIUS = Snap.RADIUS
    GROUND = None
    BODY = "tripwire_snap"
    LIGHT = (1.0, 2.6, Snap.BITE, 0.3)

    @staticmethod
    def particles():
        r = Rng(403)
        out = Emitter()
        for x, lean, tall, late in TripwireSnap.BLADES:
            for _ in range(4):
                out.add(SPARK, (x + lean, tall * r.range(0.6, 1.0), 2), (r.range(-70, 70), r.range(20, 140), r.range(-60, 60)), r.range(0.2, 0.4), ramp=GREY, delay=Snap.BITE + late + 0.05)
            for _ in range(3):
                out.add(GRIT, (x, 2, 1), (r.range(-50, 50), r.range(60, 150), r.range(-40, 40)), r.range(0.35, 0.6), 1, GREY, step=r.pick([2, 3, 4]), delay=Snap.BITE + late)
        return out


class PuffballSnap(Snap):
    """Vescia: il boss pesta il fungo, che si schiaccia e scoppia in una nuvola di spore alta fino alla sua pancia."""

    SECONDS = 1.45
    SIZE = (136, 104)
    ORIGIN = (68, 94)
    PREVIEW = "nature"

    def draw(self, frame):
        out, _, _ = self.times()
        u = self.t - self.BITE
        if u < 0.05:
            flat = clamp01((self.t - self.BITE + 0.08) / 0.12)
            out = max(out, 0.05)
            wide, high = 15.0 * out * (1.0 + 0.5 * flat), 14.0 * out * (1.0 - 0.6 * flat)
            capsule(frame, 0, 2, 0, -5 * out, 4.0, 5, GREY)
            for grow, step in ((1.0, 2), (0.86, 4), (0.55, 5)):
                frame.disc(-3.0 * (1.0 - grow), -4 - high - 2.0 * (1.0 - grow), wide * grow, step, MAIN, 1.0, high / wide)
            for k in range(6):
                frame.disc((-9 + 3.8 * k) * out, -4 - high + (3 if k % 2 else -4) * out, 1.4, 7, MAIN)
            return
        k = clamp01(u / (self.SECONDS - self.BITE))
        fade = min(1.0, (1.0 - k) * 1.8)
        if u < 0.14:
            star(frame, 0, -20, 20 - 100 * u)
            frame.glow(0, -20, 40.0, 0.8 * (1.0 - u / 0.14))
        state = np.random.RandomState(404)
        grown = ease_out(clamp01(u / 0.35))
        for n in range(20):
            turn = math.pi * (0.04 + 0.92 * ((n * 0.618) % 1.0))
            far = state.uniform(0.25, 1.0)
            x = math.cos(turn) * 46.0 * far * grown
            y = -6 - math.sin(turn) * 56.0 * far * grown - 8.0 * k
            size = state.uniform(8.0, 13.0) * (0.45 + 0.55 * grown)
            frame.soft_disc(x, y, size, 3 + n % 3, MAIN, 0.85 * fade)
            frame.soft_disc(x - size * 0.25, y - size * 0.3, size * 0.5, 6, MAIN, 0.75 * fade)


class PuffballSnap3D:
    """La vescia: la nuvola in piedi e le spore che salgono e ricadono piano."""

    RADIUS = Snap.RADIUS
    GROUND = None
    BODY = "puffball_snap"
    LIGHT = (0.8, 2.6, Snap.BITE, 0.3)

    @staticmethod
    def particles():
        r = Rng(405)
        out = Emitter()
        for _ in range(36):
            turn = around(r)
            push = r.range(20, 90)
            out.add(EMBER, (r.range(-8, 8), r.range(6, 30), 0), (math.cos(turn) * push, r.range(20, 110), math.sin(turn) * push), r.range(0.6, 1.0), step=r.pick([6, 7]), bounce=False, delay=Snap.BITE + 0.03)
        return out


# ---------------------------------------------------------------------------
# Gli elenchi per il forno
# ---------------------------------------------------------------------------

# (nome, classe del foglio di libreria, altezza da terra in pixel, larghezza dell'ombra, cose che volano, luce)
_SPANS = [
    ("wind_shear", WindShear, 11, 0.0, wind_shear_bits, None),
    ("whiplash", Whiplash, 10, 4.0, whiplash_bits, None),
    ("ravage", Ravage, 12, 8.0, ravage_bits, None),
    ("grapple", Grapple, 9, 3.0, grapple_bits, None),
    ("slipstream", Slipstream, 10, 0.0, slipstream_bits, None),
    ("bayonet", Bayonet, 10, 0.0, bayonet_bits, None),
    ("ram", Ram, 10, 6.0, ram_bits, None),
    ("blaze_trail", BlazeTrail, 1, 0.0, blaze_trail_bits, (0.4, 0.5, 0.05, 0.5)),
    ("contagion", Contagion, 11, 3.0, contagion_bits, None),
    ("rend", Rend, 11, 7.0, rend_bits, None),
    ("feast", Feast, 11, 7.0, feast_bits, None),
    ("tripwire", Tripwire, 1, 0.0, tripwire_bits, None),
]

MOVE_SHEETS = {}
MOVE_VOLUMES = {}
for _name, _sheet, _lift, _shadow, _bits, _light in _SPANS:
    MOVE_SHEETS[_name] = _sheet
    MOVE_SHEETS[_name + "3d_one"] = stood(_sheet)
    MOVE_VOLUMES[_name + "3d"] = span_volume(_sheet.__name__ + "3D", _sheet.__doc__, _name + "3d_one", _sheet.RADIUS, _lift, _shadow, _bits, _light)

# I coni fatti di pezzi che volano o di sole cose che volano.
MOVE_SHEETS.update({
    "tangle": Tangle, "tentacle3d_one": TentacleOne,
    "thorn_volley": ThornVolley, "thorn3d_one": ThornOne,
    "hot_breath": HotBreath, "miasma": Miasma, "spore_burst": SporeBurst,
})
MOVE_VOLUMES.update({"tangle3d": Tangle3D, "thorn_volley3d": ThornVolley3D, "hot_breath3d": HotBreath3D, "miasma3d": Miasma3D, "spore_burst3d": SporeBurst3D})

# I cerchi: il foglio di libreria e' il disegno tutto intero, in piedi; l'effetto
# a volume lo divide in parte a terra e parte in piedi (vedi PartFrame).
for _name, _sheet, _volume in (("ball_lightning", BallLightning, BallLightning3D), ("wither", Wither, Wither3D), ("can_opener", CanOpener, CanOpener3D),
                               ("coup_de_grace", CoupDeGrace, CoupDeGrace3D), ("puffball", Puffball, Puffball3D), ("sinkhole", Sinkhole, Sinkhole3D),
                               ("fairy_ring", FairyRing, FairyRing3D), ("blight", Blight, Blight3D)):
    MOVE_SHEETS[_name] = _sheet
    MOVE_SHEETS[_name + "3d_ground"] = part(_sheet, "ground")
    if _volume.BODY == _name + "3d_body":
        MOVE_SHEETS[_name + "3d_body"] = part(_sheet, "body")
    MOVE_VOLUMES[_name + "3d"] = _volume
MOVE_SHEETS.update({"mushroom3d_one": MushroomOne, "pustule3d_one": PustuleOne})

# I colpi che arrivano dopo il lancio.
MOVE_SHEETS.update({"crystal_drop": CrystalHit, "flytrap": Flytrap, "flytrap3d_ground": part(Flytrap, "ground"), "flytrap3d_body": part(Flytrap, "body")})
MOVE_VOLUMES.update({"crystal_drop3d": CrystalHit3D, "flytrap3d": Flytrap3D})

# Le trappole che scattano nel duello: il foglio di libreria e' gia' la parte in piedi.
MOVE_SHEETS.update({"latch_on": LatchOn})
MOVE_SHEETS.update({"backlash": Backlash, "backlash3d_ground": part(Backlash, "ground"), "backlash3d_body": part(Backlash, "body")})
MOVE_SHEETS.update({"backlash_burst": BacklashBurst, "backlash_burst3d_ground": part(BacklashBurst, "ground"), "backlash_burst3d_body": part(BacklashBurst, "body")})
MOVE_VOLUMES.update({"backlash3d": Backlash3D, "backlash_burst3d": BacklashBurst3D})
MOVE_VOLUMES.update({"latch_on3d": LatchOn3D})
MOVE_SHEETS.update({"trap_snap": TrapSnap, "flytrap_snap": FlytrapSnap, "tripwire_snap": TripwireSnap, "puffball_snap": PuffballSnap})
MOVE_VOLUMES.update({"trap_snap3d": TrapSnap3D, "flytrap_snap3d": FlytrapSnap3D, "tripwire_snap3d": TripwireSnap3D, "puffball_snap3d": PuffballSnap3D})

# Quale mossa (file in data/moves/, senza .tres) usa quale foglio di libreria.
MOVE_LINKS = {
    "air/wind_shear": "wind_shear",
    "body/whiplash": "whiplash",
    "body/latch_on": "latch_on",
    "body/backlash": "backlash",
    "body/feast": "feast",
    "signatures/ravage": "ravage",
    "body/grapple": "grapple",
    "air/slipstream": "slipstream",
    "metal/bayonet_charge": "bayonet",
    "body/battering_ram": "ram",
    "fire/blaze_trail": "blaze_trail",
    "body/rend": "rend",
    "body/tangle": "tangle",
    "nature/thorn_volley": "thorn_volley",
    "fire/hot_breath": "hot_breath",
    "corruption/miasma": "miasma",
    "nature/spore_burst": "spore_burst",
    "lightning/ball_lightning": "ball_lightning",
    "corruption/wither": "wither",
    "metal/can_opener": "can_opener",
    "metal/coup_de_grace": "coup_de_grace",
    "nature/puffball": "puffball",
    "earth/sinkhole": "sinkhole",
    "nature/fairy_ring": "fairy_ring",
    "corruption/blight": "blight",
    # Colpi che arrivano dopo il lancio: il disegno lo porta il combattimento.
    "signatures/fleche": "leap",
    "signatures/undermine": "drill",
    "earth/crystal_shower": "crystal_drop",
    "nature/flytrap": "flytrap",
    "metal/tripwire": "tripwire",
}

# I fogli di libreria che non sono di una mossa sola (li sceglie il codice dai
# dati di configurazione, non dal campo vfx_sheet): vanno comunque in libreria.
MOVE_EXTRA_LIBRARY = ["backlash_burst", "contagion", "trap_snap", "flytrap_snap", "tripwire_snap", "puffball_snap"]
