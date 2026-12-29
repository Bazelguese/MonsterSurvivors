"""Effetti a volume vero (prototipo), per il forno.

Un effetto a volume non e' un filmato solo: e' fatto di tre parti che il gioco
rimette insieme nello spazio, cosi' regge con qualunque camera.
- A TERRA: un foglio visto dall'alto (anelli, crepe, bruciature, luce), che il
  gioco stende davvero sul terreno.
- IN PIEDI: un foglio con le cose che hanno una forma (lampo, saetta, masso),
  che il gioco tiene sempre girato verso la camera.
- CHE VOLA: scintille, sassi, palle di fuoco, fumo. Qui non si disegnano: si
  scrive da dove partono e con che spinta, e il gioco le fa volare davvero,
  ognuna con la sua altezza.

Misure in pixel (16 = un'unita'). Nello spazio: x a destra, h in alto,
z verso chi guarda.
"""

import math

import numpy as np

from vfx_core import *  # noqa: F401,F403 - gli strumenti di disegno
from vfx_lines import Effect, bolt, rock, star, zigzag

VOLUME_DIR = DATA_DIR / "volumes"

FLAG_SMOKES = 1     # una palla di fuoco che finendo diventa fumo
FLAG_SHADOW = 2     # fa ombra a terra
FLAG_NO_BOUNCE = 4  # non rimbalza: sparisce in volo


class Emitter:
    """L'elenco delle cose che volano di un effetto."""

    def __init__(self):
        self.items = []

    def add(self, kind, pos, vel, life, size=1.0, ramp=MAIN, step=7, delay=0.0, smokes=False, shadow=False, bounce=True):
        flags = (FLAG_SMOKES if smokes else 0) | (FLAG_SHADOW if shadow else 0) | (0 if bounce else FLAG_NO_BOUNCE)
        self.items.append((kind, pos, vel, life, size, ramp, step, delay, flags))


def around(rng, low=0.0, high=math.tau):
    return rng.range(low, high)


def cracks_flat(frame, seed, reach, count, alpha, ramp=GREY, bright=2):
    """Crepe a raggiera viste dall'alto."""
    state = np.random.RandomState(seed)
    for _ in range(count):
        angle = state.uniform(0, math.tau)
        length = reach * state.uniform(0.45, 0.95)
        frame.line(0, 0, math.cos(angle) * length, math.sin(angle) * length, lambda u: bright - int(u * 2), ramp, alpha)


# ---------------------------------------------------------------------------
# Scoppio
# ---------------------------------------------------------------------------

class BlastGround(Effect):
    """Scoppio, la parte a terra: lampo, anello che corre, bruciatura con le crepe, luce."""

    SIZE = (128, 128)
    ORIGIN = (64, 64)
    SECONDS = 1.8
    RADIUS = 2.5
    FLAT = True

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        scorch = 1.0 - min(max((t - 1.0) / 0.7, 0.0), 1.0)
        if t > 0.05:
            frame.disc(0, 0, reach * 0.6, 1, GREY, 0.75 * scorch, 1.0)
            frame.disc(0, 0, reach * 0.34, 0, GREY, 0.9 * scorch, 1.0)
            cracks_flat(frame, 71, reach * 0.9, 9, scorch)
        k = t / 0.45
        if k < 1.0:
            radius = reach * (0.3 + 0.75 * ease_out(k))
            frame.ring(0, 0, radius, max(1.0, 5.0 * (1.0 - k)), 6 if k < 0.35 else 5 if k < 0.7 else 3, MAIN, min(1.0, (1.0 - k) * 1.8), 1.0)
        if t < 0.06:
            frame.disc(0, 0, reach * 0.55, 7, MAIN, 1.0, 1.0)
            frame.glow(0, 0, reach * 1.5, 0.9)
        frame.glow(0, 0, reach * 1.2, 0.5 * max(0.0, 1.0 - t / 0.6) ** 2)
        frame.glow(0, 0, reach * 1.0, 0.2 * max(0.0, 1.0 - t / 1.1))


class BlastBody(Effect):
    """Scoppio, la parte in piedi: il fotogramma bianco e i raggi del primo istante."""

    SIZE = (128, 120)
    ORIGIN = (64, 92)
    SECONDS = 0.3
    RADIUS = 2.5

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        if t < 0.05:
            frame.disc(0, -10, reach * 0.55, 6, MAIN)
            frame.disc(0, -10, reach * 0.44, 7, MAIN)
            frame.glow(0, -12, reach * 1.4, 0.8)
        elif t < 0.11:
            shrink = 1.0 - (t - 0.05) / 0.06
            frame.disc(0, -10, reach * 0.4 * shrink + 2, 7, MAIN, 0.5 + 0.5 * shrink)
        if t < 0.22:
            rays(frame, 0, -10, reach * 1.2 * (1.0 - t / 0.22) ** 0.6 + 6, 1.0 - t / 0.22, 5, 12)
        frame.glow(0, -12, reach * 1.1, 0.4 * max(0.0, 1.0 - t / 0.3) ** 2)


class Blast3D:
    """Scoppio: palle di fuoco che salgono e diventano fumo, scintille e sassi in ogni direzione."""

    RADIUS = 2.5
    # La luce sulle figure vicine: forza, fin dove arriva (in raggi dell'effetto), ritardo e durata.
    LIGHT = (0.9, 2.3, 0.0, 0.5)
    GROUND = "blast3d_ground"
    BODY = "blast3d_body"

    @staticmethod
    def particles():
        r = Rng(11)
        out = Emitter()
        reach = Blast3D.RADIUS * PPU
        # Il cuore dello scoppio: poche palle grandi, che durano poco.
        for _ in range(6):
            out.add(FIRE, (r.range(-3, 3), 8 + r.range(-3, 3), r.range(-3, 3)), (r.range(-10, 10), r.range(4, 18), r.range(-10, 10)),
                    r.range(0.2, 0.32), r.range(reach * 0.2, reach * 0.27), WARM, shadow=True)
        # La nuvola: una cupola di palle che si allarga e sale.
        for _ in range(22):
            turn = around(r)
            lift = r.range(0.1, 1.1)
            away = r.range(0, reach * 0.42)
            speed = r.range(20, 90)
            out.add(FIRE, (math.cos(turn) * away * math.cos(lift), 6 + away * math.sin(lift) * 0.6, math.sin(turn) * away * math.cos(lift)),
                    (math.cos(turn) * speed * math.cos(lift), speed * math.sin(lift) * 0.55 + 12, math.sin(turn) * speed * math.cos(lift)),
                    r.range(0.4, 0.8), r.range(reach * 0.1, reach * 0.19), WARM, smokes=r.chance(0.6), shadow=True)
        # Scintille: in ogni direzione, cadono e rimbalzano.
        for _ in range(80):
            turn = around(r)
            lift = r.range(-0.1, 1.3)
            speed = r.range(120, 380)
            out.add(SPARK, (0, 8, 0), (math.cos(turn) * speed * math.cos(lift), speed * math.sin(lift) * 0.8 + 60, math.sin(turn) * speed * math.cos(lift)), r.range(0.2, 0.6))
        # Braci che restano nell'aria.
        for _ in range(26):
            turn = around(r)
            speed = r.range(20, 110)
            out.add(EMBER, (math.cos(turn) * reach * 0.3, 8 + r.range(0, reach * 0.25), math.sin(turn) * reach * 0.3),
                    (math.cos(turn) * speed, r.range(20, 90), math.sin(turn) * speed), r.range(0.8, 1.5), step=5, bounce=False)
        # Polvere che corre a terra tutto attorno.
        for k in range(18):
            turn = math.tau * k / 18 + r.range(-0.15, 0.15)
            speed = r.range(60, 150)
            out.add(DUST, (math.cos(turn) * reach * 0.2, r.range(1, 5), math.sin(turn) * reach * 0.2), (math.cos(turn) * speed, r.range(2, 12), math.sin(turn) * speed),
                    r.range(0.6, 1.1), r.range(4, 7), GREY)
        # Sassi sparati in alto.
        for _ in range(34):
            turn = around(r)
            lift = r.range(0.5, 1.5)
            speed = r.range(110, 300)
            out.add(GRIT, (r.range(-6, 6), 1, r.range(-6, 6)), (math.cos(turn) * speed * math.cos(lift), speed * math.sin(lift), math.sin(turn) * speed * math.cos(lift)),
                    r.range(0.6, 1.2), r.pick([1, 1, 2]), GREY, step=r.pick([3, 4, 5]), shadow=True)
        return out


# ---------------------------------------------------------------------------
# Sasso lanciato
# ---------------------------------------------------------------------------

BOULDER_FALL = 0.22


class BoulderGround(Effect):
    """Sasso lanciato, la parte a terra: l'ombra che cresce, poi cratere, crepe e anello."""

    SIZE = (128, 128)
    ORIGIN = (64, 64)
    SECONDS = 1.0
    RADIUS = 2.5
    FLAT = True
    PREVIEW = "earth"

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        if t < BOULDER_FALL:
            k = (t / BOULDER_FALL) ** 2
            frame.disc(0, 0, reach * 0.25 + reach * 0.25 * k, 0, GREY, 0.35 + 0.4 * k, 1.0)
            return
        u = t - BOULDER_FALL
        crater = 1.0 - min(max((u - 0.45) / 0.3, 0.0), 1.0)
        frame.disc(0, 0, reach * 0.6, 1, GREY, 0.7 * crater, 1.0)
        frame.disc(0, 0, reach * 0.36, 0, GREY, 0.85 * crater, 1.0)
        cracks_flat(frame, 41, reach * 0.98, 10, crater)
        k = u / 0.4
        if k < 1.0:
            frame.ring(0, 0, reach * (0.2 + 0.85 * ease_out(k)), max(1.0, 5.0 * (1.0 - k)), 5 if k < 0.4 else 3, MAIN, min(1.0, (1.0 - k) * 1.6), 1.0)
        if u < 0.05:
            frame.disc(0, 0, reach * 0.42, 7, MAIN, 1.0, 1.0)
            frame.glow(0, 0, reach * 1.3, 0.7)
        frame.glow(0, 0, reach, 0.25 * max(0.0, 1.0 - u / 0.4))


class BoulderBody(Effect):
    """Sasso lanciato, la parte in piedi: il masso che cade girando, e il lampo dell'urto."""

    SIZE = (72, 176)
    ORIGIN = (36, 164)
    SECONDS = 0.3
    RADIUS = 2.5
    PREVIEW = "earth"

    def draw(self, frame):
        t = self.t
        if t < BOULDER_FALL:
            k = (t / BOULDER_FALL) ** 2
            y = -130 * (1.0 - k) - 12
            for off in (-7, 1, 8):
                frame.line(off, y - 44 - abs(off), off, y - 18, lambda u: 1 + int(u * 2.5), MAIN, 0.7)
            rock(frame, 0, y, 17, t * 7.0)
        elif t < BOULDER_FALL + 0.05:
            frame.disc(0, -6, 16, 7, MAIN, 1.0, 0.8)
            frame.glow(0, -6, 30.0, 0.6)


class Boulder3D:
    """Sasso lanciato: all'urto pezzi di roccia e sassolini schizzano in ogni direzione, la polvere corre a terra."""

    RADIUS = 2.5
    # La luce sulle figure vicine: forza, fin dove arriva (in raggi dell'effetto), ritardo e durata.
    LIGHT = (0.45, 1.6, BOULDER_FALL, 0.3)
    GROUND = "boulder3d_ground"
    BODY = "boulder3d_body"

    @staticmethod
    def particles():
        r = Rng(223)
        out = Emitter()
        reach = Boulder3D.RADIUS * PPU
        for k in range(8):
            turn = math.tau * k / 8 + r.range(-0.3, 0.3)
            speed = r.range(70, 130)
            out.add(GRIT, (r.range(-5, 5), 8, r.range(-5, 5)), (math.cos(turn) * speed, r.range(110, 190), math.sin(turn) * speed),
                    r.range(0.7, 0.75), r.pick([3, 4, 4, 5]), MAIN, step=r.pick([4, 5]), delay=BOULDER_FALL, shadow=True)
        for _ in range(40):
            turn = around(r)
            lift = r.range(0.4, 1.5)
            speed = r.range(90, 260)
            out.add(GRIT, (r.range(-8, 8), 3, r.range(-8, 8)), (math.cos(turn) * speed * math.cos(lift), speed * math.sin(lift), math.sin(turn) * speed * math.cos(lift)),
                    r.range(0.5, 0.9), r.pick([1, 2, 2]), MAIN, step=r.pick([3, 4, 5, 6]), delay=BOULDER_FALL, shadow=True)
        for k in range(22):
            turn = math.tau * k / 22
            out.add(DUST, (math.cos(turn) * 8, 3, math.sin(turn) * 8), (math.cos(turn) * r.range(80, 120), 6, math.sin(turn) * r.range(80, 120)),
                    r.range(0.45, 0.75), r.range(3.5, 5.5), GREY, delay=BOULDER_FALL)
        for _ in range(8):
            out.add(DUST, (r.range(-reach * 0.3, reach * 0.3), 4, r.range(-reach * 0.3, reach * 0.3)), (r.range(-15, 15), r.range(30, 70), r.range(-15, 15)),
                    r.range(0.5, 0.8), r.range(4, 6), GREY, delay=BOULDER_FALL)
        return out


# ---------------------------------------------------------------------------
# Fulmine mirato
# ---------------------------------------------------------------------------

class ThunderGround(Effect):
    """Fulmine mirato, la parte a terra: bruciatura, anello, scariche che corrono a raggiera, luce."""

    SIZE = (112, 112)
    ORIGIN = (56, 56)
    SECONDS = 0.65
    RADIUS = 2.2
    FLAT = True
    PREVIEW = "fire"

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        scorch = 1.0 - min(max((t - 0.35) / 0.3, 0.0), 1.0)
        frame.disc(0, 0, reach * 0.7, 1, GREY, 0.5 * scorch, 1.0)
        frame.disc(0, 0, reach * 0.42, 0, GREY, 0.8 * scorch, 1.0)
        k = t / 0.35
        if k < 1.0:
            frame.ring(0, 0, reach * (0.2 + 0.85 * ease_out(k)), max(1.0, 5.0 * (1.0 - k)), 6 if k < 0.4 else 4, MAIN, min(1.0, (1.0 - k) * 1.7), 1.0)
        if t < 0.3:
            for n in range(7):
                turn = math.tau * n / 7 + 0.4
                far = reach * (0.5 + 0.5 * min(t / 0.12, 1.0))
                pts = zigzag(300 + n * 5 + int(t * 20), 0, 0, math.cos(turn) * far, math.sin(turn) * far, 3.0, 5)
                bolt(frame, pts, 7, 5, MAIN, 1.0 - t / 0.3, 0.7)
        if t < 0.07 or 0.11 <= t < 0.19:
            frame.disc(0, 0, reach * 0.4, 7, MAIN, 1.0, 1.0)
            frame.glow(0, 0, reach * 1.6, 0.9)
        frame.glow(0, 0, reach * 1.1, 0.3 * max(0.0, 1.0 - t / 0.45))


class ThunderBody(Effect):
    """Fulmine mirato, la parte in piedi: la saetta che cade dal cielo in due lampi."""

    SIZE = (112, 176)
    ORIGIN = (56, 166)
    SECONDS = 0.35
    RADIUS = 2.2
    PREVIEW = "fire"

    def draw(self, frame):
        t = self.t
        strike = t < 0.07 or 0.11 <= t < 0.19
        after = (0.07 <= t < 0.11) or (0.19 <= t < 0.3)
        if not (strike or after):
            return
        shape = 0 if t < 0.11 else 1
        pts = zigzag(400 + shape, -14 if shape == 0 else 12, -150, 0, -2, 9.0, 11)
        if strike:
            bolt(frame, pts, 7, 5, MAIN, 1.0, 2.2)
            bolt(frame, pts, 7, 7, MAIN, 1.0, 0.9)
            for at, seed in ((3, 1), (6, 2)):
                x, y = pts[at]
                way = 1 if (seed + shape) % 2 == 0 else -1
                bolt(frame, zigzag(410 + seed + shape, x, y, x + way * 22, y + 26, 4.0, 4), 6, 4, MAIN, 1.0, 0.8)
            star(frame, 0, -3, 6)
            frame.glow(0, -6, 30.0, 0.7)
            frame.glow(0, -80, 46.0, 0.4)
        else:
            bolt(frame, pts, 4, 3, MAIN, 0.6, 0.8)


class Thunder3D:
    """Fulmine mirato: dal punto colpito le scintille schizzano in ogni direzione e rimbalzano."""

    RADIUS = 2.2
    # La luce sulle figure vicine: forza, fin dove arriva (in raggi dell'effetto), ritardo e durata.
    LIGHT = (1.0, 2.3, 0.0, 0.4)
    GROUND = "thunder3d_ground"
    BODY = "thunder3d_body"

    @staticmethod
    def particles():
        r = Rng(252)
        out = Emitter()
        for start in (0.0, 0.11):
            for _ in range(26):
                turn = around(r)
                lift = r.range(0.0, 1.2)
                speed = r.range(90, 280)
                out.add(SPARK, (0, 3, 0), (math.cos(turn) * speed * math.cos(lift), speed * math.sin(lift) * 0.7 + 50, math.sin(turn) * speed * math.cos(lift)),
                        r.range(0.15, 0.4), delay=start)
        for _ in range(14):
            turn = around(r)
            out.add(EMBER, (math.cos(turn) * r.range(4, 20), r.range(2, 10), math.sin(turn) * r.range(4, 20)), (r.range(-10, 10), r.range(20, 60), r.range(-10, 10)),
                    r.range(0.4, 0.9), step=6, delay=r.range(0.0, 0.2), bounce=False)
        return out


# ---------------------------------------------------------------------------
# Colpo a terra (attacco base a cerchio)
# ---------------------------------------------------------------------------

class SlamGround(Effect):
    """Colpo a terra, la parte a terra: lampo, doppio anello che corre, crepe."""

    SIZE = (112, 112)
    ORIGIN = (56, 56)
    SECONDS = 0.8
    RADIUS = 2.2
    FLAT = True

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        crack = 1.0 - min(max((t - 0.4) / 0.35, 0.0), 1.0)
        state = np.random.RandomState(5)
        for _ in range(8):
            turn = state.uniform(0, math.tau)
            length = reach * state.uniform(0.35, 0.7) * min(1.0, t / 0.08)
            frame.line(0, 0, math.cos(turn) * length, math.sin(turn) * length, lambda u: 2 - int(u * 2), GREY, crack)
        k = t / 0.4
        if k < 1.0:
            radius = reach * (0.2 + 0.85 * ease_out(k))
            thick = max(1.0, 6.0 * (1.0 - k))
            frame.ring(0, 0, radius, thick + 2, 3, MAIN, min(1.0, (1.0 - k) * 1.5), 1.0)
            frame.ring(0, 0, radius, thick, 6 if k < 0.4 else 5, MAIN, min(1.0, (1.0 - k) * 1.8), 1.0)
        if t < 0.05:
            frame.disc(0, 0, reach * 0.4, 7, MAIN, 1.0, 1.0)
            frame.glow(0, 0, reach * 1.2, 0.7)
        frame.glow(0, 0, reach * 1.1, 0.3 * max(0.0, 1.0 - t / 0.4))


class SlamBody(Effect):
    """Colpo a terra, la parte in piedi: i raggi del primo istante."""

    SIZE = (96, 80)
    ORIGIN = (48, 60)
    SECONDS = 0.15
    RADIUS = 2.2

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        if t < 0.04:
            frame.disc(0, -3, reach * 0.3, 7, MAIN, 1.0, 0.8)
            frame.glow(0, -3, reach * 0.9, 0.5)
        else:
            rays(frame, 0, -3, reach * 0.9 * (1.0 - (t - 0.04) / 0.11) + 4, 1.0 - (t - 0.04) / 0.11, 9, 9)


class Slam3D:
    """Colpo a terra: polvere che corre tutto attorno, sassolini e scintille che saltano."""

    RADIUS = 2.2
    # La luce sulle figure vicine: forza, fin dove arriva (in raggi dell'effetto), ritardo e durata.
    LIGHT = (0.5, 1.6, 0.0, 0.3)
    GROUND = "slam3d_ground"
    BODY = "slam3d_body"

    @staticmethod
    def particles():
        r = Rng(3)
        out = Emitter()
        reach = Slam3D.RADIUS * PPU
        for k in range(22):
            turn = math.tau * k / 22 + r.range(-0.1, 0.1)
            speed = r.range(70, 110)
            out.add(DUST, (math.cos(turn) * 5, 3, math.sin(turn) * 5), (math.cos(turn) * speed, 6, math.sin(turn) * speed), r.range(0.4, 0.7), r.range(3, 5), GREY)
        for _ in range(26):
            turn = around(r)
            away = r.range(0, reach * 0.4)
            lift = r.range(0.5, 1.5)
            speed = r.range(90, 230)
            out.add(GRIT, (math.cos(turn) * away, 1, math.sin(turn) * away), (math.cos(turn) * speed * math.cos(lift), speed * math.sin(lift), math.sin(turn) * speed * math.cos(lift)),
                    r.range(0.4, 0.75), r.pick([1, 1, 2]), MAIN, step=r.pick([3, 4, 6]), shadow=True)
        for _ in range(16):
            turn = around(r)
            lift = r.range(0.0, 1.1)
            speed = r.range(90, 220)
            out.add(SPARK, (0, 3, 0), (math.cos(turn) * speed * math.cos(lift), speed * math.sin(lift) * 0.6 + 50, math.sin(turn) * speed * math.cos(lift)), r.range(0.15, 0.35))
        return out


# ---------------------------------------------------------------------------
# Colpo che va a segno
# ---------------------------------------------------------------------------

class HitBody(Effect):
    """Colpo a segno, la parte in piedi: la stella bianca di un attimo e l'anellino."""

    SIZE = (48, 48)
    ORIGIN = (24, 34)
    SECONDS = 0.2
    RADIUS = 1.0

    def draw(self, frame):
        t = self.t
        cy = -9
        k = t / 0.2
        if k < 1.0:
            frame.ring(0, cy, 4 + 9 * ease_out(k), max(1.0, 2.5 * (1.0 - k)), 6 if k < 0.4 else 4, MAIN, min(1.0, (1.0 - k) * 1.6), 1.0)
        if t < 0.07:
            arm = 11 if t < 0.035 else 7
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                frame.line(0, cy, dx * arm, cy + dy * arm, lambda u: 7 - int(u * 2.5), MAIN)
            for dx, dy in ((1, 1), (-1, 1), (1, -1), (-1, -1)):
                frame.line(0, cy, dx * arm * 0.45, cy + dy * arm * 0.45, 6, MAIN)
            frame.disc(0, cy, 3.4 if t < 0.035 else 2.2, 7, MAIN)
            frame.glow(0, cy, 14.0, 0.7)
        frame.glow(0, cy, 10.0, 0.3 * max(0.0, 1.0 - t / 0.2))


class Hit3D:
    """Colpo a segno: poche scintille che schizzano dal punto colpito e cadono. E' l'effetto piu' frequente: deve restare leggero."""

    RADIUS = 1.0
    GROUND = None
    BODY = "hit3d_body"

    @staticmethod
    def particles():
        r = Rng(111)
        out = Emitter()
        for _ in range(7):
            turn = around(r)
            lift = r.range(-0.2, 1.2)
            speed = r.range(90, 230)
            out.add(SPARK, (0, 9, 0), (math.cos(turn) * speed * math.cos(lift), speed * math.sin(lift) * 0.85 + 40, math.sin(turn) * speed * math.cos(lift)), r.range(0.14, 0.3))
        for _ in range(2):
            out.add(EMBER, (r.range(-3, 3), 9 + r.range(-3, 3), r.range(-3, 3)), (r.range(-40, 40), r.range(10, 50), r.range(-40, 40)), r.range(0.2, 0.36), step=6, bounce=False)
        return out


# ---------------------------------------------------------------------------
# Movimenti: polvere dei passi, caduta, nemico eliminato
# ---------------------------------------------------------------------------

class Dust3D:
    """Passo: sbuffi di polvere bassi attorno ai piedi e due sassolini."""

    RADIUS = 0.5
    GROUND = None
    BODY = None

    @staticmethod
    def particles():
        r = Rng(301)
        out = Emitter()
        for k in range(6):
            turn = math.tau * k / 6 + r.range(-0.3, 0.3)
            speed = r.range(18, 46)
            out.add(DUST, (math.cos(turn) * 2, 2, math.sin(turn) * 2), (math.cos(turn) * speed, r.range(4, 16), math.sin(turn) * speed), r.range(0.22, 0.38), r.range(1.8, 3.2), GREY)
        for _ in range(3):
            turn = around(r)
            out.add(GRIT, (r.range(-3, 3), 1, r.range(-3, 3)), (math.cos(turn) * 30, r.range(30, 70), math.sin(turn) * 30), r.range(0.15, 0.3), 1, GREY, step=r.pick([4, 5, 6]))
        return out


class ThudGround(Effect):
    """Caduta, la parte a terra: l'anello del tonfo."""

    SIZE = (48, 48)
    ORIGIN = (24, 24)
    SECONDS = 0.3
    RADIUS = 1.0
    FLAT = True

    def draw(self, frame):
        k = self.t / 0.3
        frame.ring(0, 0, 4 + 13 * ease_out(k), 2.0 * (1.0 - k) + 0.8, 4, GREY, min(1.0, (1.0 - k) * 1.6), 1.0)


class ThudBody(Effect):
    """Caduta, la parte in piedi: le stelline che girano sopra la testa di chi e' andato a terra."""

    SIZE = (40, 40)
    ORIGIN = (20, 34)
    SECONDS = 1.1
    FPS = 20
    RADIUS = 1.0   # l'altezza del nemico
    PREVIEW = "fire"

    def draw(self, frame):
        u = (self.t - 0.15) / 0.95
        if not 0.0 < u < 1.0:
            return
        cy = -self.RADIUS * PPU * 0.78
        fade = min(1.0, u * 6.0) * min(1.0, (1.0 - u) * 4.0)
        stars = []
        for n in range(3):
            turn = math.tau * (u * 1.5 + n / 3.0)
            stars.append((math.sin(turn), math.cos(turn) * 11.0, cy + math.sin(turn) * 3.5))
        for depth, x, y in sorted(stars):
            star(frame, x, y, 2 if depth > -0.2 else 1, 7 if depth > 0 else 5, MAIN, fade)
            frame.glow(x, y, 4.0, 0.2 * fade)


class Thud3D:
    """Caduta: la polvere del tonfo corre a terra tutto attorno."""

    RADIUS = 1.0
    GROUND = "thud3d_ground"
    BODY = "thud3d_body"

    @staticmethod
    def particles():
        r = Rng(302)
        out = Emitter()
        for k in range(10):
            turn = math.tau * k / 10
            out.add(DUST, (math.cos(turn) * 4, 2, math.sin(turn) * 4), (math.cos(turn) * r.range(40, 70), 4, math.sin(turn) * r.range(40, 70)), r.range(0.3, 0.5), r.range(2.5, 4), GREY)
        return out


class PoofBody(Effect):
    """Nemico eliminato, la parte in piedi: il lampo, i raggi e l'anello nel punto dove stava."""

    SIZE = (64, 64)
    ORIGIN = (32, 46)
    SECONDS = 0.3
    RADIUS = 1.0   # l'altezza del nemico
    PREVIEW = "nature"

    def draw(self, frame):
        t = self.t
        cy = -self.RADIUS * PPU * 0.4
        if t < 0.06:
            frame.disc(0, cy, 8, 7, MAIN, 1.0, 0.9)
            frame.glow(0, cy, 22.0, 0.8)
        elif t < 0.16:
            rays(frame, 0, cy, 16 * (1.0 - (t - 0.06) / 0.1) + 4, 1.0 - (t - 0.06) / 0.1, 5, 8)
        k = t / 0.3
        frame.ring(0, cy, 5 + 15 * ease_out(k), 2.5 * (1.0 - k) + 0.8, 6 if k < 0.4 else 4, MAIN, min(1.0, (1.0 - k) * 1.7), 1.0)
        frame.glow(0, cy, 14.0, 0.3 * max(0.0, 1.0 - t / 0.3))


class Poof3D:
    """Nemico eliminato: sbuffi di fumo in ogni direzione, scintille del suo colore, stelline che salgono."""

    RADIUS = 1.0
    # La luce sulle figure vicine: forza, fin dove arriva (in raggi dell'effetto), ritardo e durata.
    LIGHT = (0.35, 1.6, 0.0, 0.25)
    GROUND = None
    BODY = "poof3d_body"

    @staticmethod
    def particles():
        r = Rng(303)
        out = Emitter()
        high = Poof3D.RADIUS * PPU * 0.4
        for k in range(8):
            turn = math.tau * k / 8 + r.range(-0.2, 0.2)
            lift = r.range(-0.3, 0.9)
            speed = r.range(45, 85)
            out.add(SMOKE, (math.cos(turn) * 3, high, math.sin(turn) * 3), (math.cos(turn) * speed * math.cos(lift), speed * math.sin(lift) + 10, math.sin(turn) * speed * math.cos(lift)),
                    r.range(0.3, 0.5), r.range(3.5, 5.5), GREY)
        for _ in range(10):
            turn = around(r)
            lift = r.range(-0.2, 1.2)
            speed = r.range(70, 190)
            out.add(SPARK, (0, high, 0), (math.cos(turn) * speed * math.cos(lift), speed * math.sin(lift) + 30, math.sin(turn) * speed * math.cos(lift)), r.range(0.15, 0.35))
        for _ in range(4):
            out.add(STAR, (r.range(-8, 8), high + r.range(-4, 6), r.range(-8, 8)), (r.range(-8, 8), r.range(25, 55), r.range(-8, 8)), r.range(0.3, 0.5), 2, delay=r.range(0.05, 0.2), bounce=False)
        return out


# ---------------------------------------------------------------------------
# Effetti che restano: fiamme, spuntoni, nebbia, gorgo, scudo, cura, esca
#
# I fogli hanno un inizio (INTRO), un pezzo che si ripete (LOOP) e una
# chiusura. La parte in piedi puo' essere messa in piu' punti (SPOTS): ogni
# lingua di fuoco e ogni spuntone sta al suo posto, e un mostro puo' passarci
# in mezzo. Con REPEAT le cose che volano ripartono a ogni giro.
# ---------------------------------------------------------------------------

def loop_times(effect):
    """Quanto e' acceso (0-1) e a che punto del giro (0-1) e' un effetto che resta."""
    t = effect.t
    out_at = effect.INTRO + effect.LOOP
    gone = min(max((t - out_at) / max(effect.SECONDS - out_at, 0.001), 0.0), 1.0)
    show = min(1.0, t / effect.INTRO) * (1.0 - gone)
    phase = ((t - effect.INTRO) % effect.LOOP) / effect.LOOP if t >= effect.INTRO else 0.0
    return show, phase, gone


def spiral_spots(rng, count, reach, turn=0.0, scale=(0.8, 1.15), delay=0.03):
    """Punti sparsi su una spirale dentro un cerchio: (x, z, grandezza, ritardo, sfasamento)."""
    spots = []
    for n in range(count):
        away = reach * 0.82 * math.sqrt((n + 0.5) / count)
        angle = n * 2.39996 + turn
        spots.append((math.cos(angle) * away, math.sin(angle) * away, rng.range(*scale) * (1.1 - 0.3 * away / reach), delay * n, rng.range(0, 1)))
    return spots


class FlamesGround(Effect):
    """Area che brucia, la parte a terra: terra bruciata, brace che pulsa, il bordo acceso."""

    SIZE = (112, 112)
    ORIGIN = (56, 56)
    INTRO = 0.3
    LOOP = 0.8
    SECONDS = 1.4
    RADIUS = 2.5
    FLAT = True

    def draw(self, frame):
        show, phase, gone = loop_times(self)
        t = self.t
        reach = self.RADIUS * PPU
        pulse = 0.85 + 0.15 * math.sin(phase * math.tau)
        frame.disc(0, 0, reach * 0.98, 1, GREY, 0.6 * min(1.0, t / 0.1) * (1.0 - gone), 1.0)
        frame.disc(0, 0, reach * 0.9, 2, MAIN, 0.5 * show * pulse, 1.0)
        frame.disc(0, 0, reach * 0.6, 3, MAIN, 0.45 * show * pulse, 1.0)
        frame.ring(0, 0, reach * 0.97, 1.5, 4, MAIN, 0.8 * show, 1.0)
        # Braci sparse che si accendono e si spengono a turno.
        state = np.random.RandomState(31)
        for _ in range(22):
            turn, away, when = state.uniform(0, math.tau), math.sqrt(state.uniform(0, 1)) * reach * 0.9, state.uniform(0, 1)
            lit = 1.0 - abs(((phase - when) % 1.0) * 2.0 - 1.0)
            frame.put(math.cos(turn) * away, math.sin(turn) * away, 4 + int(lit * 3.9), MAIN, show)
        if t < 0.06:
            frame.disc(0, 0, reach * 0.5, 7, MAIN, 1.0, 1.0)
            frame.glow(0, 0, reach * 1.4, 0.7)
        frame.glow(0, 0, reach * 1.15, 0.26 * show * pulse)


class FlameTongue(Effect):
    """Una lingua di fuoco: cresce, tremola finche' dura, si abbassa e si spegne."""

    SIZE = (32, 48)
    ORIGIN = (16, 40)
    INTRO = 0.2
    LOOP = 0.8
    SECONDS = 1.25
    RADIUS = 2.5

    def draw(self, frame):
        show, phase, _ = loop_times(self)
        if show > 0.05:
            flame(frame, 0, 0, 6.0, phase, show)


class Flames3D:
    """Area che brucia: lingue di fuoco ognuna al suo posto, braci che salgono, un filo di fumo."""

    RADIUS = 2.5
    GROUND = "flames3d_ground"
    BODY = "flame3d_tongue"
    REPEAT = 0.4
    SPOTS = spiral_spots(Rng(31), 8, RADIUS * PPU, 1.1, (0.75, 1.1), 0.02)

    @staticmethod
    def particles():
        r = Rng(32)
        out = Emitter()
        reach = Flames3D.RADIUS * PPU
        for _ in range(6):
            turn, away = around(r), math.sqrt(r.range(0, 1)) * reach * 0.85
            out.add(EMBER, (math.cos(turn) * away, r.range(3, 10), math.sin(turn) * away), (r.range(-8, 8), r.range(26, 44), r.range(-8, 8)),
                    r.range(0.5, 0.9), step=7, delay=r.range(0, 0.4), bounce=False)
        for _ in range(2):
            turn, away = around(r), math.sqrt(r.range(0, 1)) * reach * 0.7
            out.add(SMOKE, (math.cos(turn) * away, r.range(14, 20), math.sin(turn) * away), (r.range(-6, 6), r.range(18, 30), r.range(-6, 6)),
                    r.range(0.45, 0.7), r.range(2.5, 4), GREY, delay=r.range(0, 0.4))
        return out


class SpikesGround(Effect):
    """Spuntoni, la parte a terra: terra smossa e crepe accese."""

    SIZE = (80, 80)
    ORIGIN = (40, 40)
    INTRO = 0.2
    LOOP = 0.6
    SECONDS = 1.0
    RADIUS = 1.8
    FLAT = True
    PREVIEW = "nature"

    def draw(self, frame):
        show, _, _ = loop_times(self)
        reach = self.RADIUS * PPU
        frame.disc(0, 0, reach * 0.95, 1, GREY, 0.55 * show, 1.0)
        frame.disc(0, 0, reach * 0.6, 0, GREY, 0.7 * show, 1.0)
        cracks_flat(frame, 8, reach * 0.95, 8, 0.85 * show, MAIN, 5)
        frame.glow(0, 0, reach, 0.22 * show)
        if self.t < 0.1:
            frame.glow(0, 0, reach * 1.2, 0.5 * (1.0 - self.t / 0.1))


class SpikeBody(Effect):
    """Uno spuntone: esce di scatto, resta fuori luccicando, si sbriciola."""

    SIZE = (24, 48)
    ORIGIN = (12, 40)
    INTRO = 0.15
    LOOP = 0.6
    SECONDS = 0.95
    RADIUS = 1.8
    PREVIEW = "nature"

    def draw(self, frame):
        t = self.t
        _, phase, gone = loop_times(self)
        up = min(t / 0.12, 1.0)
        grow = (1.0 + 0.3 * math.sin(up * math.pi) - (1.0 - up) ** 2) * (1.0 - gone * 0.55)
        height = 24.0 * max(grow, 0.0)
        if height < 1.0:
            return
        alpha = 1.0 - gone
        half, tipx, tipy = 4.5, 1.5, -height
        frame.tri(-half, 0, 0, 1, tipx, tipy, 3, MAIN, alpha)
        frame.tri(0, 1, half, 0, tipx, tipy, 5, MAIN, alpha)
        frame.line(-half, 0, tipx, tipy, 2, MAIN, alpha)
        frame.line(0, 1, tipx, tipy, lambda u: 6 + int(u > 0.6), MAIN, alpha)
        if t >= self.INTRO and phase < 0.18 and gone == 0.0:
            star(frame, tipx, tipy, 1)
            frame.glow(tipx, tipy, 4.0, 0.25)


def spike_burst(out, rng, x, z, delay):
    """Terra e sassolini che schizzano dove esce uno spuntone."""
    for _ in range(3):
        turn = around(rng)
        out.add(GRIT, (x + rng.range(-3, 3), 1, z + rng.range(-3, 3)), (math.cos(turn) * rng.range(20, 70), rng.range(60, 170), math.sin(turn) * rng.range(20, 70)),
                rng.range(0.3, 0.6), rng.pick([1, 2]), GREY, step=rng.pick([3, 4, 5]), delay=delay, shadow=True)
    out.add(DUST, (x, 2, z), (rng.range(-25, 25), rng.range(4, 14), rng.range(-25, 25)), rng.range(0.3, 0.5), rng.range(2.5, 4), GREY, delay=delay)


class Spikes3D:
    """Spuntoni: un gruppo che esce uno dopo l'altro, ognuno al suo posto."""

    RADIUS = 1.8
    GROUND = "spikes3d_ground"
    BODY = "spike3d_body"
    SPOTS = spiral_spots(Rng(21), 9, RADIUS * PPU, 0.6, (0.7, 1.25), 0.03)

    @staticmethod
    def particles():
        r = Rng(22)
        out = Emitter()
        for x, z, _, delay, _ in Spikes3D.SPOTS:
            spike_burst(out, r, x, z, delay)
        return out


class SpikeTrio3D:
    """Tre spuntoni piccoli: per le file e i campi di rovi, dove se ne mettono tanti."""

    RADIUS = 1.0
    GROUND = None
    BODY = "spike3d_body"
    SPOTS = [(-5.0, 2.0, 0.55, 0.0, 0.1), (4.0, -3.0, 0.7, 0.03, 0.5), (1.0, 5.0, 0.5, 0.06, 0.8)]

    @staticmethod
    def particles():
        r = Rng(23)
        out = Emitter()
        for x, z, _, delay, _ in SpikeTrio3D.SPOTS[:2]:
            spike_burst(out, r, x, z, delay)
        return out


class MistGround(Effect):
    """Nebbia, la parte a terra: un velo basso che ondeggia."""

    SIZE = (64, 64)
    ORIGIN = (32, 32)
    INTRO = 0.3
    LOOP = 1.2
    SECONDS = 1.9
    FPS = 20
    RADIUS = 1.3
    FLAT = True
    PREVIEW = "water"

    def draw(self, frame):
        show, phase, _ = loop_times(self)
        if show <= 0.0:
            return
        reach = self.RADIUS * PPU
        state = np.random.RandomState(81)
        for _ in range(6):
            turn, away, when = state.uniform(0, math.tau), state.uniform(0, 0.55) * reach, state.uniform(0, 1)
            wave = math.sin((phase + when) * math.tau)
            frame.soft_disc(math.cos(turn) * away + wave * 2, math.sin(turn) * away, reach * (0.42 + 0.05 * wave), 3, MAIN, 0.4 * show)
        frame.glow(0, 0, reach, 0.1 * show)


class Mist3D:
    """Nebbia: sbuffi chiari che si alzano piano e si diradano, uno dopo l'altro finche' dura."""

    RADIUS = 1.3
    GROUND = "mist3d_ground"
    BODY = None
    REPEAT = 0.45

    @staticmethod
    def particles():
        r = Rng(82)
        out = Emitter()
        reach = Mist3D.RADIUS * PPU
        for _ in range(3):
            turn, away = around(r), r.range(0, 0.7) * reach
            out.add(SMOKE, (math.cos(turn) * away, r.range(4, 9), math.sin(turn) * away), (r.range(-10, 10), r.range(2, 8), r.range(-10, 10)),
                    r.range(0.9, 1.3), r.range(5, 8), MAIN, step=8, delay=r.range(0, 0.45))
        return out


class VortexGround(Effect):
    """Gorgo, la parte a terra: bracci a spirale che girano verso il centro, schiuma sul bordo."""

    SIZE = (128, 128)
    ORIGIN = (64, 64)
    INTRO = 0.25
    LOOP = 0.8
    SECONDS = 1.4
    RADIUS = 3.5
    FLAT = True
    PREVIEW = "water"

    def setup(self):
        r = Rng(41)
        self.drops = [{"angle": r.range(0, math.tau), "phase": r.range(0, 1)} for _ in range(22)]

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        out_at = self.INTRO + self.LOOP
        size = ease_out(t / self.INTRO) * (1.0 - min(max((t - out_at) / 0.35, 0.0), 1.0))
        if size <= 0.02:
            return
        phase = ((t - self.INTRO) % self.LOOP) / self.LOOP
        turn = phase * math.tau / 3.0   # tre bracci uguali: dopo un terzo di giro e' identico
        radius, angle = frame.polar(0, 0, 1.0)
        r = radius / (reach * size)
        inside = r <= 1.0
        frame.fill(inside & (r > 0.25), 1, MAIN, 0.55)
        frame.fill(r <= 0.55, 2, MAIN, 0.6)
        swirl = np.sin(3.0 * (angle - turn) + r * 7.0)
        frame.fill(inside & (swirl > 0.35), 3, MAIN)
        frame.fill(inside & (swirl > 0.7) & (r < 0.85), 5, MAIN)
        frame.fill(inside & (swirl > 0.9) & (r < 0.6), 6, MAIN)
        frame.fill(r <= 0.16, 6, MAIN)
        frame.fill(r <= 0.09, 7, MAIN)
        frame.ring(0, 0, reach * size, 1.5, 4, MAIN, 0.9, 1.0)
        for k in range(18):
            a = math.tau * k / 18 + turn
            frame.put(math.cos(a) * reach * size, math.sin(a) * reach * size, 7, MAIN)
        for drop in self.drops:
            age = (phase + drop["phase"]) % 1.0
            away = reach * size * (1.0 - age * 0.9)
            a = drop["angle"] + age * 4.0 + turn
            frame.put(math.cos(a) * away, math.sin(a) * away, 7 if age < 0.6 else 6, MAIN, min(1.0, age * 5.0))
        frame.glow(0, 0, reach * size * 0.5, 0.35)
        frame.glow(0, 0, reach * size * 1.1, 0.15)


class Vortex3D:
    """Gorgo: dal bordo saltano spruzzi, dal centro si alza un filo di schiuma."""

    RADIUS = 3.5
    GROUND = "vortex3d_ground"
    BODY = None
    REPEAT = 0.4

    @staticmethod
    def particles():
        r = Rng(42)
        out = Emitter()
        reach = Vortex3D.RADIUS * PPU
        for _ in range(8):
            turn = around(r)
            out.add(GRIT, (math.cos(turn) * reach * 0.95, 1, math.sin(turn) * reach * 0.95), (-math.sin(turn) * 40 - math.cos(turn) * 25, r.range(60, 120), math.cos(turn) * 40 - math.sin(turn) * 25),
                    r.range(0.3, 0.5), r.pick([1, 1, 2]), MAIN, step=r.pick([6, 7]), delay=r.range(0, 0.4), bounce=False)
        for _ in range(3):
            out.add(EMBER, (r.range(-4, 4), 2, r.range(-4, 4)), (r.range(-6, 6), r.range(30, 60), r.range(-6, 6)), r.range(0.4, 0.7), step=7, delay=r.range(0, 0.4), bounce=False)
        return out


class ShieldGround(Effect):
    """Scudo, la parte a terra: l'anello dove la cupola tocca il terreno."""

    SIZE = (56, 56)
    ORIGIN = (28, 28)
    INTRO = 0.2
    LOOP = 0.8
    SECONDS = 1.3
    RADIUS = 1.4
    FLAT = True
    PREVIEW = "nature"

    def draw(self, frame):
        show, phase, gone = loop_times(self)
        reach = self.RADIUS * PPU * (0.6 + 0.4 * ease_out(self.t / self.INTRO)) * (1.0 + 0.2 * gone)
        frame.ring(0, 0, reach, 1.6, 5, MAIN, show, 1.0)
        frame.ring(0, 0, reach * 0.8, 1.0, 3, MAIN, 0.6 * show, 1.0)
        glint = phase * math.tau
        frame.put(math.cos(glint) * reach, math.sin(glint) * reach, 7, MAIN, show)
        frame.glow(0, 0, reach, 0.15 * show)


class ShieldBody(Effect):
    """Scudo, la parte in piedi: la cupola, con un riflesso che la percorre e qualche luccichio."""

    SIZE = (64, 64)
    ORIGIN = (32, 56)
    INTRO = 0.2
    LOOP = 0.8
    SECONDS = 1.3
    RADIUS = 1.4
    PREVIEW = "nature"

    def draw(self, frame):
        t = self.t
        _, phase, _ = loop_times(self)
        out_at = self.INTRO + self.LOOP
        gone = min(max((t - out_at) / 0.12, 0.0), 1.0)
        reach = self.RADIUS * PPU
        size = (0.6 + 0.4 * ease_out(t / self.INTRO) + 0.12 * math.sin(min(t / self.INTRO, 1.0) * math.pi)) * (1.0 + 0.2 * gone)
        alpha = 1.0 - gone
        rx, ry = reach * size, reach * size * 1.25
        dx = frame.px / rx
        dy = frame.py / ry
        d = np.hypot(dx, dy)
        dome = frame.py <= 0
        frame.fill(dome & (d <= 1.0), 2, MAIN, 0.3 * alpha)
        frame.fill(dome & (d <= 1.0) & (d > 0.86), 4, MAIN, 0.75 * alpha)
        frame.fill(dome & (np.abs(d - 1.0) <= 0.045), 6, MAIN, alpha)
        sweep = -1.4 + phase * 2.8
        band = np.abs(dx + dy * 0.5 - sweep) < 0.16
        frame.fill(dome & (d <= 1.0) & band, 5, MAIN, 0.8 * alpha)
        frame.fill(dome & (np.abs(d - 1.0) <= 0.06) & band, 7, MAIN, alpha)
        state = np.random.RandomState(4)
        for _ in range(5):
            a = state.uniform(-math.pi * 0.9, -math.pi * 0.1)
            when = state.uniform(0, 1)
            if (phase - when) % 1.0 < 0.2 and gone == 0.0:
                star(frame, math.cos(a) * rx * 0.8, math.sin(a) * ry * 0.8, 1)
        frame.glow(0, -ry * 0.4, rx * 1.3, 0.2 * alpha + 0.5 * max(0.0, 1.0 - t / 0.12))


class Shield3D:
    """Scudo: una cupola attorno al domatore; ogni tanto una stellina le sale accanto."""

    RADIUS = 1.4
    GROUND = "shield3d_ground"
    BODY = "shield3d_body"
    REPEAT = 0.5

    @staticmethod
    def particles():
        r = Rng(52)
        out = Emitter()
        reach = Shield3D.RADIUS * PPU
        for _ in range(2):
            turn = around(r)
            out.add(STAR, (math.cos(turn) * reach * 0.9, r.range(4, 16), math.sin(turn) * reach * 0.9), (0, r.range(14, 26), 0), r.range(0.4, 0.6), 2, delay=r.range(0, 0.5), bounce=False)
        return out


class HealGround(Effect):
    """Cura, la parte a terra: anelli morbidi che si allargano."""

    SIZE = (88, 88)
    ORIGIN = (44, 44)
    SECONDS = 1.1
    RADIUS = 2.1
    FLAT = True
    PREVIEW = "nature"

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        for start in (0.0, 0.18, 0.36):
            k = (t - start) / 0.5
            if 0.0 <= k < 1.0:
                frame.ring(0, 0, reach * (0.15 + 0.85 * ease_out(k)), max(1.0, 3.0 * (1.0 - k)), 6 if k < 0.4 else 4, MAIN, min(1.0, (1.0 - k) * 1.6), 1.0)
        fade = max(0.0, 1.0 - t / 0.9)
        frame.disc(0, 0, reach * 0.9, 3, MAIN, 0.3 * fade, 1.0)
        frame.glow(0, 0, reach, 0.3 * fade)


class HealBody(Effect):
    """Cura, la parte in piedi: fasci di luce sottili che salgono."""

    SIZE = (80, 72)
    ORIGIN = (40, 62)
    SECONDS = 0.85
    RADIUS = 2.1
    PREVIEW = "nature"

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        state = np.random.RandomState(6)
        for _ in range(7):
            x = state.uniform(-reach * 0.8, reach * 0.8)
            k = (t - state.uniform(0, 0.3)) / 0.5
            if 0.0 < k < 1.0:
                top = -k * 44
                frame.line(x, top + 12, x, top, lambda u: 4 + int(u * 3), MAIN, 1.0 - k)
        frame.glow(0, -10, reach * 1.1, 0.35 * max(0.0, 1.0 - t / 0.8))


class Heal3D:
    """Cura: crocette e luci che salgono tutto attorno."""

    RADIUS = 2.1
    GROUND = "heal3d_ground"
    BODY = "heal3d_body"
    LIGHT = (0.35, 1.4, 0.0, 0.6)

    @staticmethod
    def particles():
        r = Rng(61)
        out = Emitter()
        reach = Heal3D.RADIUS * PPU
        for _ in range(14):
            turn, away = around(r), r.range(0.2, 0.95) * reach
            out.add(STAR, (math.cos(turn) * away, 2, math.sin(turn) * away), (r.range(-4, 4), r.range(22, 46), r.range(-4, 4)), r.range(0.5, 0.95), r.pick([1, 2, 2, 3]), delay=r.range(0, 0.35), bounce=False)
        for _ in range(16):
            turn, away = around(r), r.range(0.1, 0.9) * reach
            out.add(EMBER, (math.cos(turn) * away, 1, math.sin(turn) * away), (0, r.range(30, 60), 0), r.range(0.4, 0.8), step=7, delay=r.range(0, 0.4), bounce=False)
        return out


class LureGround(Effect):
    """Esca, la parte a terra: cerchi che corrono verso il centro e stelline che si accendono."""

    SIZE = (112, 112)
    ORIGIN = (56, 56)
    INTRO = 0.25
    LOOP = 0.8
    SECONDS = 1.35
    RADIUS = 3.0
    FLAT = True
    PREVIEW = "nature"

    def setup(self):
        r = Rng(71)
        self.stars = [{"a": r.range(0, math.tau), "d": r.range(0.3, 0.95), "phase": r.range(0, 1)} for _ in range(9)]

    def draw(self, frame):
        show, phase, _ = loop_times(self)
        if show <= 0.0:
            return
        reach = self.RADIUS * PPU
        frame.ring(0, 0, reach, 1.5, 4, MAIN, 0.85 * show, 1.0)
        for k in range(3):
            age = (phase + k / 3.0) % 1.0
            frame.ring(0, 0, reach * (1.0 - age * 0.9), 1.0 + age, 3 + int(age * 3.9), MAIN, min(1.0, age * 3.0) * (1.0 - age * 0.3) * show, 1.0)
        for item in self.stars:
            twinkle = (phase + item["phase"]) % 1.0
            if twinkle < 0.35:
                star(frame, math.cos(item["a"]) * reach * item["d"], math.sin(item["a"]) * reach * item["d"], 1 + int(twinkle < 0.18), 7, MAIN, show)
        frame.glow(0, 0, reach * 0.9, 0.12 * show)


class LureBody(Effect):
    """Esca, la parte in piedi: il faro, una stella a quattro punte che pulsa sospesa sul centro."""

    SIZE = (40, 48)
    ORIGIN = (20, 40)
    INTRO = 0.25
    LOOP = 0.8
    SECONDS = 1.35
    RADIUS = 3.0
    PREVIEW = "nature"

    def draw(self, frame):
        show, phase, _ = loop_times(self)
        if show <= 0.0:
            return
        pulse = 0.75 + 0.25 * math.sin(phase * math.tau * 2.0)
        cy = -16 - 2 * math.sin(phase * math.tau)
        arm = 9 * pulse * show
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            frame.line(0, cy, dx * arm, cy + dy * arm, lambda u: 7 - int(u * 3), MAIN)
        frame.disc(0, cy, 3.2 * pulse * show, 6, MAIN)
        frame.disc(0, cy, 2.0 * pulse * show, 7, MAIN)
        frame.line(0, cy + 4, 0, -1, lambda u: 5 - int(u * 3), MAIN, 0.7 * show)
        frame.glow(0, cy, 14.0, 0.45 * show * pulse)


class Lure3D:
    """Esca: dal faro salgono piano delle luci."""

    RADIUS = 3.0
    GROUND = "lure3d_ground"
    BODY = "lure3d_body"
    REPEAT = 0.5

    @staticmethod
    def particles():
        r = Rng(72)
        out = Emitter()
        for _ in range(3):
            out.add(EMBER, (r.range(-5, 5), r.range(12, 20), r.range(-5, 5)), (r.range(-8, 8), r.range(20, 40), r.range(-8, 8)), r.range(0.4, 0.7), step=7, delay=r.range(0, 0.5), bounce=False)
        return out


VOLUME_SHEETS = {
    "blast3d_ground": BlastGround,
    "blast3d_body": BlastBody,
    "boulder3d_ground": BoulderGround,
    "boulder3d_body": BoulderBody,
    "thunder3d_ground": ThunderGround,
    "thunder3d_body": ThunderBody,
    "slam3d_ground": SlamGround,
    "slam3d_body": SlamBody,
    "hit3d_body": HitBody,
    "thud3d_ground": ThudGround,
    "thud3d_body": ThudBody,
    "poof3d_body": PoofBody,
    "flames3d_ground": FlamesGround,
    "flame3d_tongue": FlameTongue,
    "spikes3d_ground": SpikesGround,
    "spike3d_body": SpikeBody,
    "mist3d_ground": MistGround,
    "vortex3d_ground": VortexGround,
    "shield3d_ground": ShieldGround,
    "shield3d_body": ShieldBody,
    "heal3d_ground": HealGround,
    "heal3d_body": HealBody,
    "lure3d_ground": LureGround,
    "lure3d_body": LureBody,
}

VOLUMES = {
    "blast3d": Blast3D,
    "boulder3d": Boulder3D,
    "thunder3d": Thunder3D,
    "slam3d": Slam3D,
    "hit3d": Hit3D,
    "dust3d": Dust3D,
    "thud3d": Thud3D,
    "poof3d": Poof3D,
    "flames3d": Flames3D,
    "spikes3d": Spikes3D,
    "spike_trio3d": SpikeTrio3D,
    "mist3d": Mist3D,
    "vortex3d": Vortex3D,
    "shield3d": Shield3D,
    "heal3d": Heal3D,
    "lure3d": Lure3D,
}


def lasting_lines(volume):
    """Le righe di un effetto che resta: ogni quanto ripartono le cose che volano, e i posti della parte in piedi."""
    lines = []
    repeat = getattr(volume, "REPEAT", 0.0)
    if repeat:
        lines.append(f"repeat_seconds = {float(repeat)}")
    if getattr(volume, "BEHIND", False):
        lines.append("body_behind = true")
    if getattr(volume, "MOST", 0.0):
        lines.append(f"body_most = {float(volume.MOST)}")
    spots = getattr(volume, "SPOTS", None)
    if spots:
        unit = 1.0 / PPU
        lines.append("body_spots = PackedVector3Array(" + ", ".join(f"{x * unit:.4g}, {z * unit:.4g}, {size:.4g}" for x, z, size, _, _ in spots) + ")")
        lines.append("body_delays = PackedFloat32Array(" + ", ".join(f"{delay:.4g}" for _, _, _, delay, _ in spots) + ")")
        lines.append("body_phases = PackedFloat32Array(" + ", ".join(f"{phase:.4g}" for _, _, _, _, phase in spots) + ")")
    return lines


def flier_lines(volume):
    """Le righe dei pezzi che volano (foglie, piume): piccoli fogli in piedi che si muovono a mezz'aria."""
    if not getattr(volume, "FLIER", None):
        return []
    items = volume.fliers()
    unit = 1.0 / PPU

    def floats(values):
        return ", ".join(f"{v:.4g}" for v in values)

    return [
        "flier_starts = PackedVector3Array(" + floats(c * unit for i in items for c in i[0]) + ")",
        "flier_velocities = PackedVector3Array(" + floats(c * unit for i in items for c in i[1]) + ")",
        "flier_lives = PackedFloat32Array(" + floats(i[2] for i in items) + ")",
        "flier_delays = PackedFloat32Array(" + floats(i[3] for i in items) + ")",
        "flier_sizes = PackedFloat32Array(" + floats(i[4] for i in items) + ")",
        "flier_phases = PackedFloat32Array(" + floats(i[5] for i in items) + ")",
        f"flier_spans = {'true' if getattr(volume, 'SPANS', False) else 'false'}",
        f"flier_drag = {float(getattr(volume, 'FLIER_DRAG', 0.0))}",
        f"flier_shadow = {float(getattr(volume, 'FLIER_SHADOW', 0.0))}",
    ]


def light_lines(volume):
    """Le righe della luce di un effetto, se ne fa."""
    light = getattr(volume, "LIGHT", None)
    if not light:
        return []
    strength, reach, delay, seconds = light
    return [f"light_strength = {float(strength)}", f"light_reach = {float(reach) * float(volume.RADIUS)}", f"light_delay = {float(delay)}", f"light_seconds = {float(seconds)}"]


def write_volume(name, volume):
    """Il file che dice al gioco come rimettere insieme un effetto a volume."""
    items = volume.particles().items
    unit = 1.0 / PPU

    def floats(values):
        return ", ".join(f"{v:.4g}" for v in values)

    lines = [
        '[gd_resource type="Resource" script_class="VfxVolume" format=3]',
        "",
        '[ext_resource type="Script" path="res://scripts/resources/vfx_volume.gd" id="1"]',
    ]
    parts = []
    for key, sheet in (("ground", volume.GROUND), ("body", volume.BODY), ("flier", getattr(volume, "FLIER", None))):
        if sheet:
            lines.append(f'[ext_resource type="Resource" path="res://data/vfx/{sheet}.tres" id="{key}"]')
            parts.append(f'{key} = ExtResource("{key}")')
    lines += ["", "[resource]", 'script = ExtResource("1")'] + parts
    lines += [
        f"radius = {float(volume.RADIUS)}",
        *light_lines(volume),
        *lasting_lines(volume),
        *flier_lines(volume),
        "kinds = PackedInt32Array(" + ", ".join(str(i[0]) for i in items) + ")",
        "starts = PackedVector3Array(" + floats(c * unit for i in items for c in i[1]) + ")",
        "velocities = PackedVector3Array(" + floats(c * unit for i in items for c in i[2]) + ")",
        "lives = PackedFloat32Array(" + floats(i[3] for i in items) + ")",
        "sizes = PackedFloat32Array(" + floats(i[4] for i in items) + ")",
        "ramps = PackedInt32Array(" + ", ".join(str(i[5]) for i in items) + ")",
        "steps = PackedInt32Array(" + ", ".join(str(i[6]) for i in items) + ")",
        "delays = PackedFloat32Array(" + floats(i[7] for i in items) + ")",
        "flags = PackedInt32Array(" + ", ".join(str(i[8]) for i in items) + ")",
        "",
    ]
    VOLUME_DIR.mkdir(parents=True, exist_ok=True)
    (VOLUME_DIR / f"{name}.tres").write_text("\n".join(lines))
    return len(items)
