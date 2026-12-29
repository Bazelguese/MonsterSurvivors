"""I colpi dell'attacco base cambiati dai frutti, per gli otto mostri dei due gruppi nuovi: falena,
scarabeo, barracuda, sfinge, squalo, lombrico, coniglio, leone. In volo, e un pezzo di raggio a testa
(come in vfx_fruits.py: rivolti a destra, si ripetono; un pezzo di raggio e' largo 16 punti e il suo
disegno combacia con quello dopo). Di chi sono lo dice SHEETS in tools/fruits.py.
"""

import math

import numpy as np

from vfx_core import *  # noqa: F401,F403 - gli strumenti di disegno
from vfx_fruits import RayPiece
from vfx_lines import Effect, bolt, capsule, crystal, zigzag


def cut(frame):
    """Toglie cio' che esce dal pezzo di raggio: quello dopo lo ridisegna."""
    frame.cover[np.abs(frame.px) > 8.0] = 0.0


def smoked(frame):
    """Vetro affumicato: tanti insieme, coi toni chiari del cristallo, diventerebbero una macchia bianca."""
    frame.step[:] = np.where(frame.step > 1, np.maximum(frame.step - 2, 1), frame.step)


def almond(frame, x, y, wide, tall, lid, look, alpha=1.0):
    """Un occhio aperto: la mandorla scura, il bianco, l'iride e la pupilla che guarda da look (-1..1)."""
    across = np.clip((frame.px - x) / wide, -1.0, 1.0)
    edge = tall * lid * (1.0 - across ** 2) ** 0.75
    high = np.abs(frame.py - y)
    inside = np.abs(frame.px - x) <= wide
    frame.fill(inside & (high <= edge + 1.6), 1, MAIN, alpha)
    frame.fill(inside & (high <= edge + 0.5), 4, MAIN, alpha)
    frame.fill(inside & (high <= edge - 0.9), 7, MAIN, alpha)
    if lid > 0.35:
        eye = np.hypot(frame.px - x - look * wide * 0.35, frame.py - y)
        there = inside & (high <= edge - 0.4)
        frame.fill(there & (eye <= tall * 0.72), 5, MAIN, alpha)
        frame.fill(there & (eye <= tall * 0.42), 1, MAIN, alpha)
        frame.put(x + look * wide * 0.35 - 1.5, y - 1.8, 7, MAIN, alpha)


class FruitEye(Effect):
    """Falena: un occhio che vola guardando avanti, con le ciglia che sbattono dietro come ali. Si ripete."""

    SIZE = (46, 34)
    ORIGIN = (26, 17)
    SECONDS = 0.5
    LOOP = 0.5
    FPS = 20
    RADIUS = 0.6
    PREVIEW = "corruption"

    def draw(self, frame):
        phase = self.t / self.SECONDS * math.tau
        beat = math.sin(phase)
        for side in (-1, 1):
            for k, (far, long) in enumerate(((-3.0, 9.0), (-7.0, 11.0), (-10.0, 8.0))):
                tip = side * (6.0 + (5.0 - k) * (0.6 + 0.4 * beat))
                frame.tri(far - 2.2, side * 2.0, far + 2.2, side * 3.5, far - long, tip, 2 if k else 3)
                frame.tri(far - 1.0, side * 2.0, far + 1.6, side * 3.2, far - long * 0.75, tip * 0.8, 5)
        almond(frame, 1.0, 0.0, 11.0, 7.0, 0.88 + 0.12 * math.sin(phase * 2.0), 1.0)
        frame.glow(2, 0, 12.0, 0.12)


class FruitEmber(Effect):
    """Scarabeo: una palla di brace che rotola, con le croste scure che girano e il fuoco nelle crepe. Si ripete."""

    SIZE = (52, 40)
    ORIGIN = (30, 20)
    SECONDS = 0.5
    LOOP = 0.5
    FPS = 24
    RADIUS = 0.8

    def draw(self, frame):
        phase = self.t / self.SECONDS
        # Le lingue che restano indietro.
        for k, (y, long) in enumerate(((-8.0, 9.0), (0.0, 14.0), (8.0, 8.0), (-4.0, 11.0), (4.0, 12.0))):
            back = long + 3.0 * math.sin((phase * 2 + k * 0.37) * math.tau)
            frame.tri(-6, y - 3.6, -6, y + 3.6, -11 - back, y * 0.8 + 1.5 * math.sin((phase + k * 0.21) * math.tau), 3 if k < 3 else 5, MAIN, 0.9)
        frame.disc(0, 0, 13.0, 2)
        frame.disc(0, 0, 12.0, 5)
        frame.disc(0.5, -0.5, 9.0, 6)
        # Tre croste nere, grandi, che la coprono quasi: il fuoco si vede solo nelle crepe. In un ciclo
        # girano di un terzo (la palla rotola verso destra).
        dist, angle = frame.polar(0, 0)
        for k in range(3):
            along = np.mod(angle - math.tau * (k + phase) / 3.0 - dist * 0.09, math.tau)
            plate = (dist <= 12.6) & (dist >= 2.6) & (along > 0.22 + 1.0 / np.maximum(dist, 1.0)) & (along < 1.95)
            frame.fill(plate, 0)
            frame.fill(plate & (dist <= 11.4) & (dist >= 4.0) & (along > 0.5) & (along < 1.75), 1)
            frame.fill(plate & (np.abs(dist - 9.4) <= 0.6) & (along > 0.8) & (along < 1.5), 3)
        frame.glow(-6, 0, 13.0, 0.2)


class FruitTorpedo(Effect):
    """Barracuda: un siluro d'acqua dal muso chiaro, con un anello acceso che gli corre sopra e la scia. Si ripete."""

    SIZE = (44, 24)
    ORIGIN = (28, 12)
    SECONDS = 0.3
    LOOP = 0.3
    FPS = 20
    RADIUS = 0.35
    PREVIEW = "water"

    def draw(self, frame):
        phase = self.t / self.SECONDS
        for k in range(4):
            back = (phase + k / 4.0) % 1.0
            frame.disc(-8 - 16 * back, 2.4 * math.sin(k * 2.1 + back * 6.0), 2.2 * (1.0 - back) + 0.4, 5 if k % 2 else 7, MAIN, 1.0 - 0.7 * back)
        for half, tail, step in ((4.6, -11.0, 2), (3.6, -9.0, 4), (2.0, -6.0, 6)):
            capsule(frame, tail * 0.5, 0, 4.5, 0, half, step)
            frame.tri(tail * 0.5, -half, tail * 0.5, half, tail - 6.0, 0, step)
        frame.disc(6.5, -0.3, 1.7, 7)
        ring = -7.0 + 12.0 * phase
        dist = np.hypot((frame.px - ring) / 0.42, frame.py)
        frame.fill(np.abs(dist - 7.4) <= 1.7, 3)
        frame.fill(np.abs(dist - 7.4) <= 0.9, 7)
        frame.glow(2, 0, 9.0, 0.3)


class FruitSplinter(Effect):
    """Sfinge: un cuneo d'arenaria con due schegge accanto, e la sabbia che si perde dietro. Si ripete."""

    SIZE = (46, 34)
    ORIGIN = (26, 17)
    SECONDS = 0.4
    LOOP = 0.4
    FPS = 20
    RADIUS = 0.6
    PREVIEW = "earth"

    def draw(self, frame):
        phase = self.t / self.SECONDS
        for k in range(9):
            back = (phase + k * 0.29) % 1.0
            frame.put(-8 - 15 * back, -7 + (k * 5.3) % 14.0 + 2.0 * back, 6 if k % 3 else 4, MAIN, 1.0 - 0.6 * back)
        for x, y, long, half in ((-6.0, -8.0, 11.0, 2.8), (-7.0, 8.0, 10.0, 2.6), (2.0, 0.0, 22.0, 5.4)):
            y += 0.7 * math.sin(phase * math.tau + x)
            tip, back = x + long * 0.6, x - long * 0.4
            frame.tri(back - 1.5, y - half - 1.0, back - 1.5, y + half + 1.0, tip + 2.0, y, 1)
            frame.tri(back, y - half, back + long * 0.25, y, tip, y, 6)
            frame.tri(back, y + half, back + long * 0.25, y, tip, y, 3)
            frame.tri(back, y - half, back, y + half, back + long * 0.3, y, 4)
            frame.line(back + long * 0.25, y, tip, y, 7)


class FruitHammer(Effect):
    """Squalo: una testa di martello d'acciaio che vola di piatto, con l'aria schiacciata davanti. Si ripete."""

    SIZE = (50, 50)
    ORIGIN = (28, 25)
    SECONDS = 0.4
    LOOP = 0.4
    FPS = 20
    RADIUS = 0.9
    PREVIEW = "metal"

    def draw(self, frame):
        phase = self.t / self.SECONDS
        push = 0.8 * math.sin(phase * math.tau)
        # Il collo, che si perde all'indietro.
        fade = np.clip(1.0 + (frame.px + 2.0) / 22.0, 0.0, 1.0)
        for half, step in ((7.4, 1), (6.0, 3), (2.2, 5)):
            frame.fill((np.abs(frame.py) <= half * (0.6 + 0.4 * fade)) & (frame.px < 2) & (frame.bayer < fade * 1.05), step)
        # La traversa: larga, coi capi piu' grossi e gli occhi in cima.
        for grow, step in ((1.4, 1), (0.0, 3)):
            capsule(frame, 3, -14, 3, 14, 4.4 + grow, step)
            for side in (-1, 1):
                capsule(frame, 0.5, side * 15, 5, side * 15, 4.4 + grow, step)
        frame.fill((np.abs(frame.py) <= 17) & (np.abs(frame.px - 5.2) <= 1.8), 5)
        frame.fill((np.abs(frame.py) <= 16) & (np.abs(frame.px - 7.0) <= 0.8), 7)
        for side in (-1, 1):
            frame.disc(0.5, side * 16, 1.7, 1)
            frame.put(0, side * 16 - 0.5, 7)
        # L'aria davanti: due archi che si aprono.
        for k in range(2):
            out = (phase + k * 0.5) % 1.0
            dist = np.hypot((frame.px + 2) / 0.8, frame.py)
            frame.fill((frame.px > 6) & (np.abs(dist - 17 - 5 * out - push) <= 0.8) & (np.abs(frame.py) < 13), 6, MAIN, 0.8 * (1.0 - out))
        frame.glow(6, 0, 14.0, 0.25)


class FruitGlass(Effect):
    """Lombrico: dove passa la scintilla il terreno diventa vetro: due punte, un guizzo in cima, poi ricadono. Si vede una volta."""

    SIZE = (32, 36)
    ORIGIN = (16, 29)
    SECONDS = 0.55
    FPS = 20
    RADIUS = 0.45
    PREVIEW = "lightning"

    def draw(self, frame):
        t = self.t / self.SECONDS
        up = ease_out(min(t / 0.16 + 0.3, 1.0))
        down = min(max((t - 0.55) / 0.45, 0.0), 1.0)
        high = max(up * (1.0 - down ** 1.5), 0.05)
        frame.disc(0, 0, 6.5, 1, GREY, 0.75 * (1.0 - 0.5 * down), GROUND)
        frame.disc(0, 0, 4.0, 4, MAIN, 0.8 * (1.0 - 0.6 * down), GROUND)
        for x, tall, wide, lean in ((-3.5, 8, 4, -4), (1, 17, 6, 2)):
            if tall * high > 2.5:
                crystal(frame, x, 1, tall * high, wide, lean)
        if t < 0.55:
            shape = int(self.t * 20)
            smoked(frame)
            for k, way in enumerate((1,)):
                bolt(frame, zigzag(500 + shape * 3 + k, 2, -16 * high, way * 8, -7 - 4 * k, 3.0, 4), 6, 4, MAIN, 1.0, 0.6)
            frame.glow(0, -12, 9.0, 0.12)
        else:
            smoked(frame)


class FruitThorn(Effect):
    """Coniglio: una spina curva come un artiglio, che vola di punta con una fogliolina strappata. Si ripete."""

    SIZE = (36, 24)
    ORIGIN = (20, 12)
    SECONDS = 0.4
    LOOP = 0.4
    FPS = 20
    RADIUS = 0.35
    PREVIEW = "nature"

    def draw(self, frame):
        phase = self.t / self.SECONDS * math.tau
        # Una spina di rosa: base larga e tagliata, dorso curvo, punta aguzza.
        for grow, step in ((1.2, 0), (0.0, 3)):
            v = np.clip((frame.px + 9.0) / 24.0, 0.0, 1.0)
            back = -7.0 * (1.0 - v) ** 1.6 + 1.5 * v - grow
            belly = 6.0 * (1.0 - v) ** 2.6 + 1.5 * v + grow
            inside = (frame.px >= -9.0 - grow) & (frame.px <= 14.5 + grow)
            frame.fill(inside & (frame.py >= back) & (frame.py <= belly), step)
        frame.fill(inside & (frame.px <= 13.5) & (frame.py >= back + 1.2) & (frame.py <= back + 1.2 + (belly - back) * 0.42), 5)
        frame.fill(inside & (frame.py >= back + 1.4) & (frame.py <= back + 2.6), 7)
        frame.fill((np.abs(frame.px + 8.6) <= 1.0) & (np.abs(frame.py) <= 5.6), 1)
        for side in (-1, 1):
            sway = 2.0 * math.sin(phase + side)
            frame.tri(-10, side * 2 - 1, -9, side * 5, -17, side * 6.0 + sway, 4 if side > 0 else 6)
        frame.line(-18, 3, -12 - 2 * math.sin(phase), 3, 5, MAIN, 0.7)


class FruitCurl(Effect):
    """Leone: un ricciolo di vento che rotola in avanti, con due ciuffi che si staccano. Si ripete."""

    SIZE = (48, 40)
    ORIGIN = (27, 20)
    SECONDS = 0.4
    LOOP = 0.4
    FPS = 20
    RADIUS = 0.7
    PREVIEW = "air"

    def draw(self, frame):
        phase = self.t / self.SECONDS
        dist, angle = frame.polar(1, 0)
        # Tre bracci a spirale: in un ciclo girano di un terzo, e il disegno torna uguale.
        for arm in range(3):
            along = np.mod(angle - math.tau * (arm + phase) / 3.0 - dist * 0.17, math.tau) / math.tau
            thick = 5.2 * np.clip(1.0 - along * 1.5, 0.0, 1.0) * np.clip(dist / 5.0, 0.3, 1.0)
            line = np.abs(dist - 12.5 + along * 13.0)
            for share, step in ((1.0, 2), (0.72, 4), (0.4, 6), (0.16, 7)):
                frame.fill((along < 0.66) & (line <= thick * 0.5 * share + 0.2), step)
        for k, y in enumerate((-9.0, 9.0, 0.0)):
            back = (phase + k * 0.33) % 1.0
            capsule(frame, -13 - 9 * back, y, -8 - 9 * back, y - 1.0, 1.1 * (1.0 - back) + 0.3, 6, MAIN, 1.0 - 0.6 * back)
        frame.glow(1, 0, 13.0, 0.25)


class FruitRayGaze(RayPiece):
    """Lo sguardo della falena: due fili tesi, e occhi che ci corrono in mezzo uno dietro l'altro."""

    PREVIEW = "corruption"

    def draw(self, frame):
        inside = np.abs(frame.px) <= 8.0
        run = self.t / self.SECONDS * 16.0
        pinch = 4.6 + 0.9 * self.wave(frame, 1, 1.0, 1.0)
        for side in (-1, 1):
            far = np.abs(frame.py - side * pinch)
            frame.fill(inside & (far <= 1.6), 2)
            frame.fill(inside & (far <= 0.8), 5)
        for k in (-1, 0, 1):
            almond(frame, k * 16.0 + run - 8.0, 0.0, 6.0, 4.2, 1.0, 0.8)
        cut(frame)
        frame.light += np.where(inside, 0.25 * np.exp(-(frame.py / 6.0) ** 2), 0.0)


class FruitRayEmbers(RayPiece):
    """La lingua di brace dello scarabeo: grumi accesi che rotolano in avanti, coi bordi che bollono."""

    def draw(self, frame):
        inside = np.abs(frame.px) <= 8.0
        half = 8.6 + 1.4 * self.wave(frame, 2, 1.0) + 0.8 * self.wave(frame, 3, 2.0, 1.0)
        for share, step in ((1.0, 2), (0.82, 4), (0.6, 5)):
            frame.fill(inside & (np.abs(frame.py) <= half * share), step)
        run = self.t / self.SECONDS * 16.0
        for n, (x, y, size) in enumerate(((0.0, -3.6, 3.4), (8.0, 3.4, 3.8), (4.0, 0.2, 2.4), (12.0, -5.4, 2.2))):
            for k in (-2, -1, 0, 1):
                at = k * 16.0 + x + run
                frame.disc(at, y, size, 0)
                frame.disc(at - 0.6, y - 0.8, size * 0.6, 2)
        cut(frame)
        frame.light += np.where(inside, 0.15 * np.exp(-(frame.py / 8.0) ** 2), 0.0)


class FruitRayJet(RayPiece):
    """Il getto del barracuda: un filo sottile e dritto, con gli anelli accesi che gli corrono sopra."""

    PREVIEW = "water"

    def draw(self, frame):
        inside = np.abs(frame.px) <= 8.0
        high = np.abs(frame.py)
        for half, step in ((3.4, 2), (2.3, 4), (1.2, 7)):
            frame.fill(inside & (high <= half), step)
        run = self.t / self.SECONDS * 16.0
        for k in (-1, 0, 1):
            dist = np.hypot((frame.px - k * 16.0 - run + 8.0) / 0.4, frame.py)
            frame.fill(inside & (np.abs(dist - 7.6) <= 1.9), 3)
            frame.fill(inside & (np.abs(dist - 7.6) <= 0.9), 6)
        frame.light += np.where(inside, 0.3 * np.exp(-(frame.py / 5.0) ** 2), 0.0)


class FruitRaySand(RayPiece):
    """La raffica della sfinge: schegge di pietra che corrono in avanti nella sabbia."""

    PREVIEW = "earth"

    def draw(self, frame):
        inside = np.abs(frame.px) <= 8.0
        run = self.t / self.SECONDS * 16.0
        # La sabbia: rada, che corre piu' svelta delle schegge.
        grain = np.mod(np.floor(np.mod(frame.px - run * 2.0, 16.0)) * 7.0 + np.floor(frame.py + 12.0) * 11.0, 13.0)
        frame.fill(inside & (np.abs(frame.py) <= 9.0) & (grain < 3.0), 3)
        frame.fill(inside & (np.abs(frame.py) <= 8.0) & (grain < 1.0), 6)
        for x, y, long, half in ((0.0, -4.4, 11.0, 2.7), (8.0, 4.0, 12.0, 3.0), (4.5, -0.4, 8.0, 1.9)):
            for k in (-2, -1, 0, 1, 2):
                at = k * 16.0 + x + run
                frame.tri(at - 1.0, y - half - 0.9, at - 1.0, y + half + 0.9, at + long + 1.5, y, 1)
                frame.tri(at, y - half, at, y, at + long, y, 6)
                frame.tri(at, y + half, at, y, at + long, y, 4)
        cut(frame)


class FruitRayHammers(RayPiece):
    """I magli dello squalo: teste d'acciaio di piatto che battono una dietro l'altra."""

    PREVIEW = "metal"

    def draw(self, frame):
        inside = np.abs(frame.px) <= 8.0
        frame.fill(inside & (np.abs(frame.py) <= 2.6), 1)
        frame.fill(inside & (np.abs(frame.py) <= 1.5), 3)
        run = self.t / self.SECONDS * 16.0
        high = np.abs(frame.py)
        for k in (-1, 0, 1):
            off = frame.px - k * 16.0 - run + 8.0
            wide = 3.2 + np.where(high > 5.5, 1.3, 0.0)
            frame.fill(inside & (np.abs(off) <= wide + 1.0) & (high <= 10.6), 1)
            frame.fill(inside & (np.abs(off) <= wide) & (high <= 9.8), 3)
            frame.fill(inside & (off >= 0.8) & (off <= wide) & (high <= 9.6), 5)
            frame.fill(inside & (off >= wide - 1.1) & (off <= wide) & (high <= 9.2), 7)


class FruitHedge(Effect):
    """Un pezzo della siepe di vetro del lombrico: punte che spuntano e restano, con la corrente in cima."""

    SIZE = (34, 42)
    ORIGIN = (17, 34)
    INTRO = 0.15
    LOOP = 0.4
    SECONDS = 0.55
    FPS = 20
    RADIUS = 0.5
    PREVIEW = "lightning"

    def draw(self, frame):
        up = ease_out(min(self.t / self.INTRO, 1.0)) if self.t > 0 else 0.3
        shape = int(max(self.t - self.INTRO, 0.0) * self.FPS)
        frame.disc(0, 0, 8.0, 1, GREY, 0.7, GROUND)
        for x, tall, wide, lean in ((-5, 11, 5, -4), (3, 18, 6, 2)):
            crystal(frame, x, 1 + (x > 0), tall * up, wide, lean)
        smoked(frame)
        if up > 0.8:
            for k, (a, b) in enumerate((((-9, -10), (4, -17)), ((4, -17), (10, -8)))):
                bolt(frame, zigzag(700 + shape * 2 + k, *a, *b, 3.4, 4), 6, 4, MAIN, 1.0, 0.7)
            frame.glow(0, -16, 10.0, 0.1)


class FruitRayThorns(RayPiece):
    """Il tralcio del coniglio: uno stelo dritto con le spine curve, grandi, tutte piegate in avanti."""

    PREVIEW = "nature"

    def draw(self, frame):
        inside = np.abs(frame.px) <= 8.0
        middle = 0.8 * self.wave(frame, 1, 1.0)
        far = np.abs(frame.py - middle)
        for half, step in ((3.0, 1), (2.1, 3), (0.8, 5)):
            frame.fill(inside & (far <= half), step)
        run = self.t / self.SECONDS * 16.0
        for x, side in ((0.0, -1), (8.0, 1)):
            for k in (-2, -1, 0, 1):
                at = k * 16.0 + x + run
                for grow, step in ((1.2, 1), (0.0, 4)):
                    frame.tri(at - 3.4 - grow, side * 1.5, at + 3.4 + grow, side * 1.5, at + 7.5, side * (9.0 + grow), step)
                frame.tri(at + 0.6, side * 1.8, at + 3.2, side * 1.8, at + 7.3, side * 8.7, 7)
        cut(frame)


class FruitRayWind(RayPiece):
    """La corrente del leone: larga, a nastri che scorrono in avanti e si arricciano in cresta."""

    PREVIEW = "air"

    def draw(self, frame):
        inside = np.abs(frame.px) <= 8.0
        for lane, (y, speed, shift) in enumerate(((-7.0, 1.0, 0.0), (0.0, 2.0, 2.0), (7.0, 1.0, 4.0))):
            middle = y + 1.8 * self.wave(frame, 1, speed, shift)
            # Sbuffi staccati, a goccia, non un nastro continuo: si vedono correre, e resta aria in mezzo.
            thick = 3.4 * np.clip(self.wave(frame, 1, speed, shift + 1.6) - 0.1, 0.0, 1.0)
            far = np.abs(frame.py - middle)
            for share, step in ((1.0, 3), (0.66, 5), (0.3, 7)):
                frame.fill(inside & (thick > 0.2) & (far <= thick * share), step)
            frame.fill(inside & (far <= 0.5) & (thick <= 0.2), 3, MAIN, 0.5)


EIGHT_SHEETS = {
    "fruit_eye": FruitEye, "fruit_ember": FruitEmber, "fruit_torpedo": FruitTorpedo, "fruit_splinter": FruitSplinter,
    "fruit_hammer": FruitHammer, "fruit_glass": FruitGlass, "fruit_thorn": FruitThorn, "fruit_curl": FruitCurl,
    "fruit_ray_gaze": FruitRayGaze, "fruit_ray_embers": FruitRayEmbers, "fruit_ray_jet": FruitRayJet, "fruit_ray_sand": FruitRaySand,
    "fruit_ray_hammers": FruitRayHammers, "fruit_hedge": FruitHedge, "fruit_ray_thorns": FruitRayThorns, "fruit_ray_wind": FruitRayWind,
}
