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
from vfx_lines import Effect, arc, capsule, star
from vfx_volume import Emitter, around
from vfx_line_volumes import lifted, stood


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
]

MOVE_SHEETS = {}
MOVE_VOLUMES = {}
for _name, _sheet, _lift, _shadow, _bits, _light in _SPANS:
    MOVE_SHEETS[_name] = _sheet
    MOVE_SHEETS[_name + "3d_one"] = stood(_sheet)
    MOVE_VOLUMES[_name + "3d"] = span_volume(_sheet.__name__ + "3D", _sheet.__doc__, _name + "3d_one", _sheet.RADIUS, _lift, _shadow, _bits, _light)

# Quale mossa (file in data/moves/, senza .tres) usa quale foglio di libreria.
MOVE_LINKS = {
    "air/wind_shear": "wind_shear",
    "body/whiplash": "whiplash",
    "signatures/ravage": "ravage",
    "body/grapple": "grapple",
    "air/slipstream": "slipstream",
    "metal/bayonet_charge": "bayonet",
    "body/battering_ram": "ram",
    "fire/blaze_trail": "blaze_trail",
}

# I fogli di libreria che non sono di una mossa sola (li sceglie il codice dai
# dati di configurazione, non dal campo vfx_sheet): vanno comunque in libreria.
MOVE_EXTRA_LIBRARY = ["contagion"]
