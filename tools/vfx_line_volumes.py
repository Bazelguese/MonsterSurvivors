"""Gli effetti delle linee di mostri rifatti a volume vero, per il forno.

I disegni sono quelli di tools/vfx_lines.py: qui ognuno viene diviso in due
(la parte a terra e la parte in piedi, vedi PartFrame in vfx_core.py) e gli
si aggiunge l'elenco delle cose che volano, scritte a mano nello spazio.
Quelli fatti di tanti pezzi uguali (cristalli, rovi) hanno un pezzo solo come
parte in piedi, messo in piu' punti.
Gli effetti lungo un cono o una linea tengono a terra il loro foglio piatto
(il gioco lo gira e lo allunga) e ci aggiungono le cose che volano.
Resta com'era solo l'ago, che e' un proiettile.
"""

import math

import numpy as np

from vfx_core import *  # noqa: F401,F403 - gli strumenti di disegno
import vfx_lines as lines
from vfx_lines import Effect, Flecks, crystal, leaf_shape, star
from vfx_volume import BOULDER_FALL, Emitter, around, loop_times, spiral_spots


def part(base, which, flat_all=False):
    """La classe che disegna una parte sola (a terra o in piedi) di un effetto delle linee."""
    extra = {"PART": which, "FLAT_ALL": flat_all, "__doc__": base.__doc__}
    if which == "ground":
        # Vista dall'alto: una tela quadrata col punto d'appoggio al centro.
        width, height = base.SIZE
        ox, oy = base.ORIGIN
        half = int(max(ox, width - ox, (height - oy) / GROUND, oy / GROUND if flat_all else 0) + 16)
        extra.update({"FLAT": True, "SIZE": (half * 2, half * 2), "ORIGIN": (half, half)})
    return type(base.__name__ + which.capitalize(), (base,), extra)


def burst(out, rng, kind, count, height, speed, life, lift=(0.0, 1.2), delay=0.0, up=0.0, **more):
    """Uno scoppio di cose in ogni direzione, da un punto sopra il centro."""
    for _ in range(count):
        turn, rise, push = around(rng), rng.range(*lift), rng.range(*speed)
        out.add(kind, (0, height, 0), (math.cos(turn) * push * math.cos(rise), push * math.sin(rise) + up, math.sin(turn) * push * math.cos(rise)),
                rng.range(*life), delay=delay, **more)


def dust_ring(out, rng, count, start, speed, life, size, delay=0.0):
    """Polvere che corre a terra tutto attorno."""
    for k in range(count):
        turn = math.tau * k / count + rng.range(-0.1, 0.1)
        push = rng.range(*speed)
        out.add(DUST, (math.cos(turn) * start, 3, math.sin(turn) * start), (math.cos(turn) * push, 5, math.sin(turn) * push), rng.range(*life), rng.range(*size), GREY, delay=delay)


def grit_up(out, rng, count, spread, speed, life, delay=0.0, ramp=MAIN, steps=(3, 4, 5), sizes=(1, 2), lift=(0.5, 1.5)):
    """Sassi e terra sparati in alto, che ricadono e rimbalzano."""
    for _ in range(count):
        turn, rise, push = around(rng), rng.range(*lift), rng.range(*speed)
        out.add(GRIT, (rng.range(-spread, spread), 2, rng.range(-spread, spread)), (math.cos(turn) * push * math.cos(rise), push * math.sin(rise), math.sin(turn) * push * math.cos(rise)),
                rng.range(*life), rng.pick(list(sizes)), ramp, step=rng.pick(list(steps)), delay=delay, shadow=True)


# --- Fuoco ------------------------------------------------------------------

class TailWhip3D:
    """Frustata di coda: la mezzaluna corre a terra e accende una fiamma dopo l'altra; le braci schizzano fuori."""

    RADIUS = 2.5
    GROUND = "tail_whip3d_ground"
    BODY = "flame3d_tongue"
    SPOTS = [(math.cos(-math.pi / 2 + math.tau * k / 12) * 34, math.sin(-math.pi / 2 + math.tau * k / 12) * 34, 0.55, 0.025 * k, (k * 0.37) % 1.0) for k in range(12)]
    LIGHT = (0.4, 1.4, 0.0, 0.5)

    @staticmethod
    def particles():
        r = Rng(202)
        out = Emitter()
        for k in range(36):
            turn = -math.pi / 2 + math.tau * ease_out(k / 36)
            push = r.range(60, 190)
            out.add(SPARK, (math.cos(turn) * 34, 3, math.sin(turn) * 34), (math.cos(turn) * push, r.range(20, 90), math.sin(turn) * push), r.range(0.15, 0.4), delay=0.3 * k / 36)
        return out


class Leap3D:
    """Balzo fiammante: la cometa piomba giu'; all'urto fuoco, scintille e polvere in ogni direzione."""

    RADIUS = 2.5
    GROUND = "leap3d_ground"
    BODY = "leap3d_body"
    LIGHT = (0.8, 2.2, 0.16, 0.5)

    @staticmethod
    def particles():
        r = Rng(203)
        out = Emitter()
        reach = Leap3D.RADIUS * PPU
        fall = lines.Leap.FALL
        for _ in range(12):
            turn, away = around(r), r.range(0, reach * 0.35)
            out.add(FIRE, (math.cos(turn) * away, r.range(4, 12), math.sin(turn) * away), (math.cos(turn) * r.range(20, 80), r.range(10, 50), math.sin(turn) * r.range(20, 80)),
                    r.range(0.3, 0.6), r.range(reach * 0.09, reach * 0.17), WARM, delay=fall, smokes=r.chance(0.5), shadow=True)
        burst(out, r, SPARK, 46, 5, (110, 330), (0.2, 0.5), delay=fall, up=50)
        dust_ring(out, r, 16, 6, (70, 110), (0.4, 0.6), (3, 4.5), fall)
        return out


# --- Acqua ------------------------------------------------------------------

class Pulse3D:
    """Pulsazione: le onde corrono a terra, le gocce saltano tutto attorno. E' un attacco base: resta leggero."""

    RADIUS = 2.2
    GROUND = "pulse3d_ground"
    BODY = None

    @staticmethod
    def particles():
        r = Rng(211)
        out = Emitter()
        for k in range(14):
            turn = math.tau * k / 14 + r.range(-0.1, 0.1)
            out.add(GRIT, (math.cos(turn) * 8, 2, math.sin(turn) * 8), (math.cos(turn) * r.range(60, 120), r.range(60, 150), math.sin(turn) * r.range(60, 120)),
                    r.range(0.3, 0.55), r.pick([1, 1, 2]), MAIN, step=r.pick([6, 7, 7]), bounce=False)
        return out


class Bubble3D:
    """Bolla: la sfera attorno al domatore, l'anello dove tocca terra, e bollicine che salgono."""

    RADIUS = 1.4
    GROUND = "bubble3d_ground"
    BODY = "bubble3d_body"
    REPEAT = 0.5

    @staticmethod
    def particles():
        r = Rng(213)
        out = Emitter()
        for _ in range(2):
            turn = around(r)
            out.add(EMBER, (math.cos(turn) * 18, r.range(2, 10), math.sin(turn) * 18), (0, r.range(20, 36), 0), r.range(0.4, 0.7), step=7, delay=r.range(0, 0.5), bounce=False)
        return out


class Rain3D:
    """Diluvio: la pioggia cade davvero dall'alto su tutta l'area; a terra i cerchi delle gocce."""

    RADIUS = 4.0
    GROUND = "rain3d_ground"
    BODY = None
    REPEAT = 0.25

    @staticmethod
    def particles():
        r = Rng(214)
        out = Emitter()
        reach = Rain3D.RADIUS * PPU
        for _ in range(32):
            turn, away = around(r), math.sqrt(r.range(0, 1)) * reach * 0.95
            # Parte da 100 pixel d'altezza e arriva a terra proprio quando finisce.
            out.add(SPARK, (math.cos(turn) * away + 16, 100, math.sin(turn) * away), (-45, -200, 0), 0.34, step=7, delay=r.range(0, 0.25), bounce=False)
        return out


# --- Terra ------------------------------------------------------------------

class RockSpike3D:
    """Spuntone: la roccia esce di scatto tra terra e sassi, poi si sbriciola."""

    RADIUS = 1.0
    GROUND = "rock_spike3d_ground"
    BODY = "rock_spike3d_body"

    @staticmethod
    def particles():
        r = Rng(221)
        out = Emitter()
        grit_up(out, r, 16, 7, (70, 210), (0.3, 0.6))
        dust_ring(out, r, 8, 5, (40, 60), (0.3, 0.5), (2.5, 4))
        for _ in range(16):
            out.add(GRIT, (r.range(-8, 8), r.range(2, 36), r.range(-5, 5)), (r.range(-50, 50), r.range(0, 60), r.range(-50, 50)), r.range(0.25, 0.45), r.pick([1, 2]), MAIN,
                    step=r.pick([3, 4, 5]), delay=0.48, shadow=True)
        return out


class Drill3D:
    """Trivella: la punta esce girando; terra e sassi volano in alto e ricadono tutto attorno."""

    RADIUS = 2.5
    GROUND = "drill3d_ground"
    BODY = "drill3d_body"
    LIGHT = (0.4, 1.6, 0.15, 0.3)

    @staticmethod
    def particles():
        r = Rng(224)
        out = Emitter()
        rise = lines.Drill.RISE_AT
        grit_up(out, r, 54, 8, (180, 420), (0.5, 0.95), rise, steps=(2, 3, 4, 5), sizes=(1, 2, 2), lift=(1.0, 1.55))
        for _ in range(10):
            out.add(DUST, (r.range(-10, 10), r.range(2, 20), r.range(-10, 10)), (r.range(-30, 30), r.range(40, 120), r.range(-30, 30)), r.range(0.4, 0.7), r.range(4, 6.5), GREY, delay=rise + r.range(0, 0.1))
        dust_ring(out, r, 14, 8, (70, 100), (0.4, 0.6), (3, 4.5), rise)
        return out


CRYSTAL_SPOTS = [(math.cos(n * 2.39996) * 56 * 0.9 * math.sqrt((n + 0.5) / 11), math.sin(n * 2.39996) * 56 * 0.9 * math.sqrt((n + 0.5) / 11), 0.65 + 0.25 * ((n * 7) % 5) / 4, 0.08 * n, 0.0) for n in range(11)]


class CrystalOne(Effect):
    """Un cristallo: cade di traverso con la scia, si pianta luccicando, va in pezzi."""

    SIZE = (64, 136)
    ORIGIN = (40, 124)
    SECONDS = 0.62
    RADIUS = 3.5
    PREVIEW = "earth"

    def draw(self, frame):
        u = self.t
        high, wide = 22.0, 10.0
        if u < 0.13:
            k = u / 0.13
            x, y = -26 * (1.0 - k), -96 * (1.0 - k)
            frame.line(x - 7, y - high - 22, x - 1, y - high, lambda v: 2 + int(v * 3.5), MAIN, 0.8)
            crystal(frame, x, y, high, wide, -high * 0.27, 1.0, MAIN, both=True)
            frame.glow(x, y - high * 0.5, 7.0, 0.3)
            return
        gone = min(max((u - 0.55) / 0.05, 0.0), 1.0)
        crystal(frame, -wide * 0.7, 1, high * 0.45, wide * 0.7, -3.0, 1.0 - gone)
        crystal(frame, 0, 0, high, wide, 1.5, 1.0 - gone)
        if u < 0.2:
            star(frame, 1.5, -high, 3)
            frame.glow(0, -4, 9.0, 0.5)
        elif int(u * 14) % 5 == 0:
            star(frame, 2, -high * 0.7, 1)


class CrystalRain3D:
    """Pioggia di cristalli: cadono uno dopo l'altro, ognuno al suo posto; scintille all'urto, schegge quando si rompono."""

    RADIUS = 3.5
    GROUND = "crystal_rain3d_ground"
    BODY = "crystal3d_one"
    SPOTS = CRYSTAL_SPOTS

    @staticmethod
    def particles():
        r = Rng(225)
        out = Emitter()
        for x, z, _, late, _ in CRYSTAL_SPOTS:
            for _ in range(4):
                turn = around(r)
                out.add(SPARK, (x, 3, z), (math.cos(turn) * r.range(50, 130), r.range(40, 120), math.sin(turn) * r.range(50, 130)), r.range(0.12, 0.28), delay=late + 0.13)
            for _ in range(5):
                out.add(GRIT, (x + r.range(-2, 2), r.range(2, 20), z + r.range(-2, 2)), (r.range(-60, 60), r.range(10, 80), r.range(-60, 60)), r.range(0.2, 0.4), 1, MAIN,
                        step=r.pick([5, 6, 7]), delay=late + 0.55, shadow=True)
        return out


# --- Natura -----------------------------------------------------------------

class VineOne(Effect):
    """Un tralcio spinoso: cresce da terra, ondeggia finche' dura, appassisce."""

    SIZE = (32, 48)
    ORIGIN = (16, 40)
    INTRO = 0.35
    LOOP = 0.6
    SECONDS = 1.3
    FPS = 20
    RADIUS = 1.0
    PREVIEW = "nature"

    def draw(self, frame):
        _, phase, gone = loop_times(self)
        grown = ease_out(self.t / self.INTRO) * (1.0 - gone * 0.6)
        alpha = 1.0 - gone
        sway = math.sin(phase * math.tau) * 1.6
        last = None
        for k in range(17):
            s = k / 16 * grown
            x = math.sin(s * 4.8 + 1.3) * 5.0 * s + (3.0 + sway) * s * s
            y = -s * 28.0
            if last is not None:
                lines.capsule(frame, last[0], last[1], x, y, 1.4 * (1.0 - s * 0.55), 2, MAIN, alpha)
                frame.line(last[0] + 0.8, last[1], x + 0.8, y, 4, MAIN, alpha)
                if k % 3 == 0:
                    way = 1 if (k // 3) % 2 == 0 else -1
                    frame.put(x + way * 2, y - 1, 5, MAIN, alpha)
                    frame.put(x + way * 3, y - 2, 6, MAIN, alpha)
            last = (x, y)
        if grown > 0.5:
            frame.put(last[0], last[1] - 1, 6, MAIN, alpha)


class Brambles3D:
    """Rovi: sei tralci spinosi, ognuno al suo posto, che crescono, ondeggiano e appassiscono."""

    RADIUS = 1.0
    GROUND = "brambles3d_ground"
    BODY = "vine3d_one"
    SPOTS = [(-11, -3, 0.9, 0.0, 0.1), (-4, 4, 1.05, 0.05, 0.6), (5, -5, 0.8, 0.1, 0.3), (11, 2, 1.0, 0.03, 0.8), (0, -2, 1.15, 0.08, 0.45), (-7, 6, 0.75, 0.12, 0.95)]

    @staticmethod
    def particles():
        return Emitter()


class Unfurl3D:
    """Srotolata: la felce si srotola a terra tutto attorno; alla fine foglioline volano via."""

    RADIUS = 2.5
    GROUND = "unfurl3d_ground"
    BODY = None

    @staticmethod
    def particles():
        r = Rng(232)
        out = Emitter()
        reach = Unfurl3D.RADIUS * PPU
        for k in range(22):
            turn = math.tau * k / 22
            out.add(EMBER, (math.cos(turn) * reach * 0.9, 3, math.sin(turn) * reach * 0.9), (math.cos(turn) * r.range(40, 110), r.range(10, 50), math.sin(turn) * r.range(40, 110)),
                    r.range(0.25, 0.45), step=7, delay=0.26, bounce=False)
        return out


# --- Aria -------------------------------------------------------------------

class Pierce3D:
    """Colpo al cuore: il mirino si stringe, l'ago trapassa, le scintille partono da tutte e due le parti."""

    RADIUS = 1.0
    GROUND = None
    BODY = "pierce3d_body"
    LIGHT = (0.4, 1.5, 0.14, 0.25)

    @staticmethod
    def particles():
        r = Rng(243)
        out = Emitter()
        for _ in range(18):
            way = r.sign()
            push = r.range(80, 240)
            out.add(SPARK, (0, 12, 0), (way * push * 0.85, way * push * 0.5 + r.range(-40, 40), r.range(-50, 50)), r.range(0.12, 0.3), delay=0.14, bounce=False)
        return out


# --- Fulmine ----------------------------------------------------------------

class Surge3D:
    """Carica: gli anelli corrono a terra, le scariche risalgono, le stelline salgono tutto attorno."""

    RADIUS = 1.2
    GROUND = "surge3d_ground"
    BODY = "surge3d_body"

    @staticmethod
    def particles():
        r = Rng(253)
        out = Emitter()
        for _ in range(12):
            turn, away = around(r), r.range(4, 16)
            out.add(STAR, (math.cos(turn) * away, r.range(0, 12), math.sin(turn) * away), (r.range(-5, 5), r.range(35, 70), r.range(-5, 5)), r.range(0.4, 0.75), r.pick([1, 2, 2]),
                    delay=r.range(0, 0.4), bounce=False)
        return out


# --- Metallo ----------------------------------------------------------------

class Trap3D:
    """Tagliola: aperta a terra con i denti in su, luccica finche' dura; alla fine scatta."""

    RADIUS = 0.8
    GROUND = "trap3d_ground"
    BODY = "trap3d_body"

    @staticmethod
    def particles():
        return Emitter()


# --- Corruzione -------------------------------------------------------------

class Claws3D:
    """Graffi: tre unghiate nell'aria, con le scintille che cadono."""

    RADIUS = 1.0
    GROUND = None
    BODY = "claws3d_body"

    @staticmethod
    def particles():
        r = Rng(271)
        out = Emitter()
        for n in range(3):
            for _ in range(5):
                out.add(SPARK, (-13 + n * 9, 6, r.range(-3, 3)), (-r.range(40, 140), -r.range(20, 120) + 60, r.range(-40, 40)), r.range(0.1, 0.22), delay=0.05 * n + 0.06)
        return out


class Eye3D:
    """L'occhio si apre: un grande occhio sospeso che si spalanca, pulsa e si richiude."""

    RADIUS = 1.2
    GROUND = None
    BODY = "eye3d_body"
    LIGHT = (0.4, 2.5, 0.1, 0.6)

    @staticmethod
    def particles():
        return Emitter()


class Pillar3D:
    """Raggio dal sottosuolo: il terreno si accende, la colonna sale; le braci salgono tutto attorno."""

    RADIUS = 2.0
    GROUND = "pillar3d_ground"
    BODY = "pillar3d_body"
    LIGHT = (0.9, 2.4, 0.2, 0.7)

    @staticmethod
    def particles():
        r = Rng(273)
        out = Emitter()
        reach = Pillar3D.RADIUS * PPU
        for _ in range(26):
            turn, away = around(r), r.range(0.2, 0.95) * reach
            out.add(EMBER, (math.cos(turn) * away, 2, math.sin(turn) * away), (0, r.range(40, 120), 0), r.range(0.4, 0.8), step=7, delay=r.range(0, 0.6), bounce=False)
        burst(out, r, SPARK, 20, 4, (90, 240), (0.2, 0.4), delay=0.2, up=40)
        return out


# ---------------------------------------------------------------------------
# Effetti lungo un cono o una linea
#
# La parte a terra e' il foglio piatto che c'era gia' (visto dall'alto,
# rivolto a destra): il gioco lo gira nella direzione del colpo e lo allunga.
# Qui si aggiungono solo le cose che volano, scritte per un effetto rivolto a
# destra: x in lungo dalla punta, z di traverso, h in alto.
# ---------------------------------------------------------------------------

def cone_point(rng, angle_degrees, reach, near=0.1, far=1.0):
    """Un punto a caso dentro un cono rivolto a destra: (direzione x, direzione z, distanza)."""
    turn = rng.range(-1.0, 1.0) * math.radians(angle_degrees) * 0.5 * 0.9
    return math.cos(turn), math.sin(turn), rng.range(near, far) * reach


def stood(base, bare=False):
    """Lo stesso disegno di un effetto steso lungo il colpo, ma da tenere
    sollevato da terra col lato largo verso la camera (un pezzo lungo quanto il
    colpo: vedi SPANS). Con bare=True senza le sue scintille viste dall'alto:
    quelle le fa il gioco, una per una."""
    changes = {"FLAT": False}
    if bare:
        changes["setup"] = lambda self: setattr(self, "flecks", Flecks())
    return type(base.__name__ + "Stood", (base,), changes)


def lifted(height):
    """La riga di un pezzo lungo quanto il colpo: fermo all'inizio, sollevato di "height" pixel."""
    return [((0, height, 0), (0, 0, 0), 0.0, 0.0, 1.0, 0.0)]


def fan(rng, reach, angle_degrees, count, seconds, drag, height, near=8.0, delay=(0.0, 0.0), far=(0.9, 1.0), size=(1.0, 1.0)):
    """Pezzi che partono a ventaglio dentro un cono rivolto a destra e frenano
    fino in fondo: una riga per pezzo (vedi fliers)."""
    half = math.radians(angle_degrees) * 0.5
    # Con questo freno, in "seconds" un pezzo fa questa quota della spinta iniziale.
    glide = (1.0 - math.exp(-drag * seconds)) / drag
    out = []
    for k in range(count):
        turn = -half * 0.9 + half * 1.8 * k / (count - 1)
        speed = (reach * rng.range(*far) - near) / glide
        ux, uz = math.cos(turn), math.sin(turn)
        out.append(((ux * near, rng.range(*height), uz * near), (ux * speed, rng.range(-6, 10), uz * speed), seconds, rng.range(*delay), rng.range(*size), rng.range(0, 0.2)))
    return out


def crescent(frame, radius, half, bands):
    """Una mezzaluna rivolta a destra col bordo davanti nell'origine, che si
    assottiglia verso le punte. bands: (spessore, gradino, quanto si vede), dal piu' largo."""
    dist, angle = frame.polar(-radius, 0)
    taper = np.maximum(np.cos(np.clip(angle / half, -1.0, 1.0) * math.pi * 0.5), 0.0) ** 0.6
    behind = radius - dist
    inside = (np.abs(angle) <= half) & (behind >= 0)
    for thick, step, alpha in bands:
        frame.fill(inside & (behind < thick * taper + 0.3), step, MAIN, alpha)


class GustOne(Effect):
    """Una folata, rivolta a destra: una mezzaluna d'aria col bordo chiaro davanti e le strisce che si lascia dietro. Si ripete."""

    SIZE = (56, 44)
    ORIGIN = (44, 22)
    SECONDS = 0.15
    FPS = 20
    RADIUS = 1.0
    PREVIEW = "water"

    def draw(self, frame):
        n = int(self.t * self.FPS + 0.5) % 3
        crescent(frame, 13.0, 0.85, ((5.5, 3, 0.55), (3.6, 4, 0.8), (2.3, 5, 1.0), (1.2, 6, 1.0), (0.5, 7, 1.0)))
        for k, off in enumerate((-7, -2, 3, 7)):
            start = -18 - ((k * 5 + n * 4) % 8)
            frame.line(start, off, start + 9, off, lambda u: 2 + int(u * 2.9), MAIN, 0.55)
        frame.glow(-3, 0, 8.0, 0.16)


class Sweep3D:
    """Ventata: folate d'aria che partono a ventaglio a mezz'aria, con le scintille sparate in avanti e la polvere che alzano da terra."""

    RADIUS = 5.0
    GROUND = None
    BODY = None
    FLIER = "gust3d_one"
    FLIER_DRAG = 4.0
    FLIER_SHADOW = 9.0

    @staticmethod
    def fliers():
        return fan(Rng(91), Sweep3D.RADIUS * PPU, 70.0, 5, 0.45, Sweep3D.FLIER_DRAG, (10, 13), delay=(0.0, 0.05), far=(0.88, 1.0), size=(0.9, 1.15))

    @staticmethod
    def particles():
        r = Rng(91)
        out = Emitter()
        reach = Sweep3D.RADIUS * PPU
        for _ in range(20):
            dx, dz, _ = cone_point(r, 70.0, reach)
            push = r.range(150, 330)
            out.add(SPARK, (3, r.range(6, 16), 0), (dx * push, r.range(10, 70), dz * push), r.range(0.2, 0.42), delay=r.range(0, 0.1))
        for _ in range(8):
            dx, dz, away = cone_point(r, 70.0, reach, 0.3)
            out.add(DUST, (dx * away, 3, dz * away), (dx * 40, r.range(4, 12), dz * 40), r.range(0.3, 0.45), r.range(2.5, 4), GREY, delay=away / reach * 0.3)
        return out


class Waves3D:
    """Onde: dietro ogni fronte le gocce saltano."""

    RADIUS = 6.0
    GROUND = "waves"
    BODY = None

    @staticmethod
    def particles():
        r = Rng(92)
        out = Emitter()
        reach = Waves3D.RADIUS * PPU
        for front in range(3):
            for _ in range(9):
                dx, dz, away = cone_point(r, 80.0, reach, 0.25)
                out.add(GRIT, (dx * away, 2, dz * away), (dx * r.range(30, 70), r.range(60, 130), dz * r.range(30, 70)), r.range(0.3, 0.5), r.pick([1, 1, 2]), MAIN,
                        step=r.pick([6, 7, 7]), delay=front * 0.11 + away / reach * 0.45, bounce=False)
        return out


class Beam3D:
    """Getto: corre a mezz'aria lungo la linea, con la sua ombra a terra; le scintille schizzano ai lati e qualche scheggia cade."""

    RADIUS = 7.0
    GROUND = None
    BODY = None
    FLIER = "beam3d_one"
    SPANS = True
    FLIER_SHADOW = 7.0
    LIFT = 10

    @staticmethod
    def fliers():
        return lifted(Beam3D.LIFT)

    @staticmethod
    def particles():
        r = Rng(93)
        out = Emitter()
        length = Beam3D.RADIUS * PPU
        for _ in range(20):
            x = r.range(4, length)
            out.add(SPARK, (x, Beam3D.LIFT, r.range(-3, 3)), (r.range(40, 130), r.range(10, 80), r.sign() * r.range(40, 120)), r.range(0.15, 0.35), delay=x / length * 0.135)
        for _ in range(8):
            x = r.range(4, length)
            out.add(GRIT, (x, Beam3D.LIFT, r.range(-4, 4)), (r.range(10, 60), r.range(30, 90), r.sign() * r.range(20, 70)), r.range(0.3, 0.5), 1, MAIN, step=r.pick([5, 6, 7]), delay=x / length * 0.135, shadow=True)
        return out


class Thrust3D:
    """Stoccata: la lama affonda a mezz'aria, con la sua ombra a terra; le scintille partono di lato."""

    RADIUS = 3.0
    GROUND = None
    BODY = None
    FLIER = "thrust3d_one"
    SPANS = True
    FLIER_SHADOW = 6.0
    LIFT = 10

    @staticmethod
    def fliers():
        return lifted(Thrust3D.LIFT)

    @staticmethod
    def particles():
        r = Rng(201)
        out = Emitter()
        for _ in range(14):
            x = r.range(6, 44)
            out.add(SPARK, (x, Thrust3D.LIFT + r.range(-2, 2), r.range(-2, 2)), (r.range(60, 160), r.range(0, 60), r.sign() * r.range(30, 110)), r.range(0.1, 0.22), delay=x / 480.0)
        return out


class GazeOne(Effect):
    """Un'onda dello sguardo, rivolta a destra: un arco sottile col filo chiaro davanti, che tremola. Si ripete."""

    SIZE = (40, 48)
    ORIGIN = (32, 24)
    SECONDS = 0.1
    FPS = 20
    RADIUS = 1.0
    PREVIEW = "water"

    def draw(self, frame):
        n = int(self.t * self.FPS + 0.5) % 2
        crescent(frame, 15.0, 0.75, ((2.4, 4, 0.7), (0.8 + 0.4 * n, 7 - n, 1.0)))
        frame.glow(-2, 0, 7.0, 0.12)


class GazeEye(Effect):
    """L'occhio che si spalanca da dove parte lo sguardo, a mezz'aria."""

    SIZE = (48, 48)
    ORIGIN = (24, 40)
    SECONDS = 0.3
    RADIUS = 5.0
    PREVIEW = "water"
    HEIGHT = 13

    def draw(self, frame):
        t = self.t
        wide = min(t / 0.06, 1.0) * (1.0 - max(t - 0.2, 0.0) / 0.1)
        frame.disc(0, -self.HEIGHT, 6 * wide, 6, MAIN, 1.0, 0.75)
        frame.disc(0, -self.HEIGHT, 3 * wide, 7, MAIN)
        frame.glow(0, -self.HEIGHT, 16.0, 0.6 * wide)


class Gaze3D:
    """Sguardo paralizzante: un occhio si spalanca e quattro onde sottili partono a ventaglio a mezz'aria; dove passano si accendono stelline."""

    RADIUS = 5.0
    GROUND = None
    BODY = "gaze3d_eye"
    FLIER = "gaze3d_one"
    FLIER_DRAG = 4.0
    FLIER_SHADOW = 7.0

    @staticmethod
    def fliers():
        r = Rng(212)
        out = []
        for wave in range(4):
            late = wave * 0.08
            out += fan(r, Gaze3D.RADIUS * PPU, 70.0, 4, 0.36, Gaze3D.FLIER_DRAG, (12, 14), delay=(late, late), far=(0.95, 1.0))
        return out

    @staticmethod
    def particles():
        r = Rng(212)
        out = Emitter()
        reach = Gaze3D.RADIUS * PPU
        for _ in range(10):
            dx, dz, away = cone_point(r, 70.0, reach, 0.3, 0.95)
            out.add(STAR, (dx * away, r.range(6, 14), dz * away), (0, r.range(16, 34), 0), r.range(0.2, 0.35), 2, delay=0.1 + away / reach * 0.3, bounce=False)
        return out


class Crack3D:
    """Colpo d'artigli: dalla crepa schizzano schegge e si alza la polvere, man mano che corre."""

    RADIUS = 6.0
    GROUND = "crack"
    BODY = None

    @staticmethod
    def particles():
        r = Rng(222)
        out = Emitter()
        length = Crack3D.RADIUS * PPU
        for _ in range(22):
            x = r.range(2, length)
            out.add(GRIT, (x, 2, r.range(-2, 2)), (r.range(-20, 40), r.range(70, 190), r.sign() * r.range(30, 110)), r.range(0.3, 0.55), r.pick([1, 1, 2]), MAIN,
                    step=r.pick([4, 5, 6]), delay=x / length * 0.2, shadow=True)
        for _ in range(8):
            x = r.range(4, length)
            out.add(DUST, (x, 3, r.range(-3, 3)), (0, r.range(6, 16), r.sign() * r.range(15, 35)), r.range(0.3, 0.5), r.range(2.5, 4), GREY, delay=x / length * 0.2)
        return out


class LeafOne(Effect):
    """Una foglia tagliente, rivolta a destra: gira su se stessa (di piatto, di tre quarti, di taglio) con la scia tratteggiata dietro. Si ripete."""

    SIZE = (56, 20)
    ORIGIN = (40, 10)
    SECONDS = 0.2
    FPS = 20
    RADIUS = 1.0
    PREVIEW = "nature"

    def draw(self, frame):
        for j in range(1, 9):
            if j % 2 == 0:
                frame.put(-j * 2.6, 0, 4 - j // 3, MAIN, 1.0 - j / 9.0)
        wide = (4.0, 2.6, 1.0, 2.6)[int(self.t * self.FPS + 0.5) % 4]
        leaf_shape(frame, 0, 0, 1.0, 0.0, 14.0, wide)
        frame.glow(0, 0, 5.0, 0.18)


class LeafFan3D:
    """Ventaglio di foglie: le foglie taglienti partono a ventaglio a mezz'aria, ognuna con la sua ombra; dietro volteggiano pezzetti di foglia."""

    RADIUS = 6.0
    GROUND = None
    BODY = None
    FLIER = "leaf3d_one"
    FLIER_DRAG = 4.0
    FLIER_SHADOW = 9.0
    ANGLE = 60.0
    SECONDS = 0.45

    @staticmethod
    def fliers():
        """Una riga per foglia: da dove parte e con che spinta (pixel, per un effetto rivolto a destra: in lungo, altezza, di traverso), durata, ritardo, grandezza, sfasamento."""
        return fan(Rng(233), LeafFan3D.RADIUS * PPU, LeafFan3D.ANGLE, 9, LeafFan3D.SECONDS, LeafFan3D.FLIER_DRAG, (9, 14), delay=(0.0, 0.08), far=(0.88, 1.0), size=(0.9, 1.1))

    @staticmethod
    def particles():
        r = Rng(233)
        out = Emitter()
        reach = LeafFan3D.RADIUS * PPU
        for _ in range(16):
            dx, dz, away = cone_point(r, 60.0, reach, 0.2, 0.9)
            out.add(EMBER, (dx * away, r.range(6, 14), dz * away), (dx * r.range(40, 90), r.range(10, 40), dz * r.range(40, 90)), r.range(0.3, 0.5), step=7,
                    delay=away / reach * 0.3, bounce=False)
        # Lo sbuffo da dove partono.
        for _ in range(5):
            turn = around(r)
            out.add(DUST, (4, 10, 0), (math.cos(turn) * r.range(10, 30) + 20, r.range(2, 12), math.sin(turn) * r.range(10, 30)), r.range(0.2, 0.32), r.range(2, 3.2), MAIN)
        return out


class Feather3D:
    """Piuma tagliente: la piuma attraversa la linea a mezz'aria con le sue strisce d'aria e l'ombra a terra; ai lati si staccano riccioli."""

    RADIUS = 9.0
    GROUND = None
    BODY = None
    FLIER = "feather3d_one"
    SPANS = True
    FLIER_SHADOW = 6.0
    LIFT = 11

    @staticmethod
    def fliers():
        return lifted(Feather3D.LIFT)

    @staticmethod
    def particles():
        r = Rng(242)
        out = Emitter()
        length = Feather3D.RADIUS * PPU
        for _ in range(12):
            x, side = r.range(8, length), r.sign()
            out.add(DUST, (x, Feather3D.LIFT, side * 5), (r.range(10, 30), r.range(4, 10), side * r.range(20, 40)), r.range(0.28, 0.42), r.range(2.2, 3.5), MAIN, delay=x / length * 0.16)
        for _ in range(8):
            x = r.range(8, length)
            out.add(SPARK, (x, Feather3D.LIFT, 0), (r.range(80, 160), r.range(10, 50), r.sign() * r.range(20, 70)), r.range(0.1, 0.2), delay=x / length * 0.16, bounce=False)
        return out


class SparkArc3D:
    """Scintilla a catena: l'arco elettrico salta a mezz'aria tra i due punti; ai due capi le scintille schizzano via."""

    RADIUS = 3.0
    GROUND = None
    BODY = None
    FLIER = "spark_arc3d_one"
    SPANS = True
    FLIER_SHADOW = 5.0
    LIFT = 12
    LIGHT = (0.5, 1.0, 0.0, 0.27)

    @staticmethod
    def fliers():
        return lifted(SparkArc3D.LIFT)

    @staticmethod
    def particles():
        r = Rng(251)
        out = Emitter()
        length = SparkArc3D.RADIUS * PPU
        for x in (0.0, length):
            for _ in range(6):
                turn = around(r)
                out.add(SPARK, (x, SparkArc3D.LIFT, 0), (math.cos(turn) * r.range(50, 130), r.range(30, 90), math.sin(turn) * r.range(50, 130)), r.range(0.1, 0.22))
        return out


class Bite3D:
    """Morso: due file di denti si chiudono di scatto a mezz'aria, una da sopra e una da sotto; dove battono, scintille e schegge in ogni direzione."""

    RADIUS = 2.5
    GROUND = None
    BODY = None
    FLIER = "bite3d_one"
    SPANS = True
    FLIER_SHADOW = 10.0
    LIFT = 14

    @staticmethod
    def fliers():
        return lifted(Bite3D.LIFT)

    @staticmethod
    def particles():
        r = Rng(261)
        out = Emitter()
        middle = Bite3D.RADIUS * PPU * 0.5
        snap = lines.Bite.SNAP
        for _ in range(16):
            turn = around(r)
            out.add(SPARK, (middle + r.range(-12, 12), Bite3D.LIFT, 0), (math.cos(turn) * r.range(60, 170), r.range(30, 110), math.sin(turn) * r.range(60, 170)), r.range(0.12, 0.26), delay=snap)
        for _ in range(6):
            turn = around(r)
            out.add(GRIT, (middle + r.range(-10, 10), Bite3D.LIFT, 0), (math.cos(turn) * r.range(30, 80), r.range(60, 130), math.sin(turn) * r.range(30, 80)), r.range(0.3, 0.45), 1, GREY,
                    step=r.pick([4, 5, 6]), delay=snap, shadow=True)
        return out


LINE_VOLUME_SHEETS = {
    "tail_whip3d_ground": part(lines.TailWhip, "ground", True),
    "leap3d_ground": part(lines.Leap, "ground"),
    "leap3d_body": part(lines.Leap, "body"),
    "pulse3d_ground": part(lines.Pulse, "ground", True),
    "bubble3d_ground": part(lines.Bubble, "ground"),
    "bubble3d_body": part(lines.Bubble, "body"),
    "rain3d_ground": part(lines.Rain, "ground"),
    "rock_spike3d_ground": part(lines.RockSpike, "ground"),
    "rock_spike3d_body": part(lines.RockSpike, "body"),
    "drill3d_ground": part(lines.Drill, "ground"),
    "drill3d_body": part(lines.Drill, "body"),
    "crystal_rain3d_ground": part(lines.CrystalRain, "ground"),
    "crystal3d_one": CrystalOne,
    "brambles3d_ground": part(lines.Brambles, "ground"),
    "vine3d_one": VineOne,
    "unfurl3d_ground": part(lines.Unfurl, "ground", True),
    "pierce3d_body": part(lines.Pierce, "body"),
    "surge3d_ground": part(lines.Surge, "ground"),
    "surge3d_body": part(lines.Surge, "body"),
    "trap3d_ground": part(lines.Trap, "ground"),
    "trap3d_body": part(lines.Trap, "body"),
    "claws3d_body": part(lines.Claws, "body"),
    "eye3d_body": part(lines.Eye, "body"),
    "pillar3d_ground": part(lines.Pillar, "ground"),
    "pillar3d_body": part(lines.Pillar, "body"),
    "leaf3d_one": LeafOne,
    "gust3d_one": GustOne,
    "gaze3d_one": GazeOne,
    "gaze3d_eye": GazeEye,
    "thrust3d_one": stood(lines.Thrust, True),
    "feather3d_one": stood(lines.Feather),
    "spark_arc3d_one": stood(lines.SparkArc),
    "bite3d_one": stood(lines.Bite, True),
}

# Il nome di ogni effetto a volume e' quello del foglio piatto che sostituisce, piu' "3d".
LINE_VOLUMES = {
    "tail_whip3d": TailWhip3D,
    "leap3d": Leap3D,
    "pulse3d": Pulse3D,
    "bubble3d": Bubble3D,
    "rain3d": Rain3D,
    "rock_spike3d": RockSpike3D,
    "drill3d": Drill3D,
    "crystal_rain3d": CrystalRain3D,
    "brambles3d": Brambles3D,
    "unfurl3d": Unfurl3D,
    "pierce3d": Pierce3D,
    "surge3d": Surge3D,
    "trap3d": Trap3D,
    "claws3d": Claws3D,
    "eye3d": Eye3D,
    "pillar3d": Pillar3D,
    "sweep3d": Sweep3D,
    "waves3d": Waves3D,
    "beam3d": Beam3D,
    "thrust3d": Thrust3D,
    "gaze3d": Gaze3D,
    "crack3d": Crack3D,
    "leaf_fan3d": LeafFan3D,
    "feather3d": Feather3D,
    "spark_arc3d": SparkArc3D,
    "bite3d": Bite3D,
}
