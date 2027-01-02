"""I colpi dell'attacco base cambiati dai frutti, terzo giro: grillo, canocchia, casuario, diavolo
spinoso, cactus, calamaro, rana pescatrice, chitone, vespa. In volo, e un pezzo di raggio a testa
(regole di vfx_fruits.py e vfx_fruits_eight.py). Di chi sono lo dice SHEETS in tools/fruits.py.
"""

import math

import numpy as np

from vfx_core import *  # noqa: F401,F403 - gli strumenti di disegno
from vfx_duel_far import local
from vfx_fruits import RayPiece
from vfx_fruits_eight import cut
from vfx_group_eight import bubble, fist, sunburst, thorn
from vfx_group_nine import bulb, current, kid, manta, tongue
from vfx_group_ten import sting
from vfx_lines import Effect, capsule


def helm(frame, x, y, size, turn, alpha=1.0, sway=0.0, hot=0):
    """La testa del grillo lottatore: un casco tondo e lucido, l'occhio a mandorla, la fascia da lottatore e le antenne che vanno indietro. (x, y) = la fronte, rivolta verso turn."""
    c, s = math.cos(turn), math.sin(turn)
    at = lambda u, v: (x - c * size * u - s * size * v, y - s * size * u + c * size * v)
    for way, far in ((-1, 2.9), (1, 2.5)):
        points = [at(0.5, -0.66), at(1.3, -1.15 + way * 0.14), at(2.1, -1.0 + way * (0.34 + sway)), at(far, -0.5 + way * (0.55 - sway))]
        for half, step in ((0.13, 1), (0.05, 5)):
            for a, b in zip(points, points[1:]):
                capsule(frame, *a, *b, max(size * half, 0.5), step, MAIN, alpha)
    lx, ly = local(frame, *at(0.78, 0.0), turn)
    for share, step in ((1.0, 0), (0.86, 2 + hot), (0.68, 3 + hot)):
        frame.fill((lx / (size * 0.84)) ** 2 + (ly / size) ** 2 <= share ** 2, step, MAIN, alpha)
    # Il lucido della fronte, che e' la parte che picchia.
    frame.fill(((lx - size * 0.28) / (size * 0.5)) ** 2 + ((ly + size * 0.24) / (size * 0.56)) ** 2 <= 0.5, 5, MAIN, alpha)
    frame.fill(((lx - size * 0.36) / (size * 0.3)) ** 2 + ((ly + size * 0.34) / (size * 0.3)) ** 2 <= 0.5, 7, MAIN, alpha)
    # La fascia, coi due capi al vento.
    band = np.abs(ly + size * 0.06 - 0.12 * lx) <= size * 0.15
    frame.fill(band & ((lx / (size * 0.84)) ** 2 + (ly / size) ** 2 <= 0.9), 7, GREY, alpha)
    for v, tip in ((0.0, 0.34 + sway), (0.1, -0.1 + sway)):
        frame.tri(*at(1.5, v - 0.14), *at(1.5, v + 0.14), *at(2.5, v + tip), 7 if v == 0.0 else 5, GREY, alpha)
    frame.disc(*at(0.5, 0.42), size * 0.24, 0, MAIN, alpha)
    frame.disc(*at(0.46, 0.38), size * 0.11, 7, MAIN, alpha)


def stone(frame, x, y, r, turn, alpha=1.0, seed=0, hot=0):
    """Un sasso tondeggiante a facce: gira, e la luce resta in alto a sinistra."""
    rng = np.random.RandomState(40 + seed)
    count = 8
    far = [r * rng.uniform(0.84, 1.12) for _ in range(count)]
    rim = [(x + math.cos(turn + math.tau * k / count) * far[k], y + math.sin(turn + math.tau * k / count) * far[k]) for k in range(count)]
    heart = (x + math.cos(turn + 1.1) * r * 0.2, y + math.sin(turn + 1.1) * r * 0.2)
    for k in range(count):
        a, b = rim[k], rim[(k + 1) % count]
        grow = lambda p: (x + (p[0] - x) * (1.0 + 1.5 / r), y + (p[1] - y) * (1.0 + 1.5 / r))
        frame.tri(*heart, *grow(a), *grow(b), 0, MAIN, alpha)
    for k in range(count):
        a, b = rim[k], rim[(k + 1) % count]
        mid = math.atan2((a[1] + b[1]) * 0.5 - y, (a[0] + b[0]) * 0.5 - x)
        light = 0.5 - 0.5 * math.cos(mid - 0.8)
        frame.tri(*heart, *a, *b, 2 + hot + int(round(3.4 * light)), MAIN, alpha)
    for k in (1, 4):
        # Una venatura.
        p = rim[k]
        capsule(frame, *heart, heart[0] + (p[0] - heart[0]) * 0.7, heart[1] + (p[1] - heart[1]) * 0.7, max(r * 0.05, 0.5), 1, MAIN, alpha)


class FruitHeader(Effect):
    """Grillo: la sua testa che vola da sola, con la fascia al vento, e davanti il botto che si porta dietro. Si ripete."""

    SIZE = (64, 46)
    ORIGIN = (42, 23)
    SECONDS = 0.3
    LOOP = 0.3
    FPS = 20
    RADIUS = 0.6
    PREVIEW = "fire"

    def draw(self, frame):
        phase = self.t / self.SECONDS
        sunburst(frame, 5, 0, 14.0 + 2.6 * math.sin(phase * math.tau), 9, phase * math.tau / 9)
        helm(frame, 9, 0, 12.0, 0.12 * math.sin(phase * math.tau), 1.0, 0.22 * math.sin(phase * math.tau + 1.0))


class FruitFist(Effect):
    """Canocchia: un pugno a martello che parte con la sua bolla davanti e una fila di bollicine dietro. Si ripete."""

    SIZE = (66, 40)
    ORIGIN = (44, 20)
    SECONDS = 0.3
    LOOP = 0.3
    FPS = 20
    RADIUS = 0.5
    PREVIEW = "water"

    def draw(self, frame):
        phase = self.t / self.SECONDS
        for k in range(4):
            back = (phase + k / 4) % 1.0
            bubble(frame, -12 - 26 * back, (-9, 8, -4, 11)[k], 4.2 * (1.0 - 0.6 * back), 1.0 - 0.4 * back)
        fist(frame, 11, 0, 11.0, 0.05 * math.sin(phase * math.tau), 1.0, 0.9)
        bubble(frame, 13, -7, 4.6, 1.0, 0.35, 0.12 * math.sin(phase * math.tau))


class FruitKicked(Effect):
    """Casuario: il sasso calciato, che rotola per aria e perde schegge. Si ripete."""

    SIZE = (56, 40)
    ORIGIN = (36, 20)
    SECONDS = 0.4
    LOOP = 0.4
    FPS = 20
    RADIUS = 0.7
    PREVIEW = "earth"

    def draw(self, frame):
        phase = self.t / self.SECONDS
        for way in (-1, 0, 1):
            # Tre scie di polvere a cuneo.
            long = 21 + 5 * math.sin(phase * math.tau + way * 2)
            frame.tri(-4, way * 8 - 3.4, -4, way * 8 + 3.4, -6 - long, way * 10, 2)
            frame.tri(-4, way * 8 - 1.5, -4, way * 8 + 1.5, -6 - long * 0.7, way * 9.4, 4)
        for k in range(3):
            back = (phase + k / 3) % 1.0
            stone(frame, -12 - 18 * back, (-12, 11, 3)[k], 2.9 * (1.0 - 0.5 * back), phase * 9 + k, 1.0, k)
        stone(frame, 2, 0, 12.5, phase * math.tau, 1.0, 1)


class FruitDevilSpine(Effect):
    """Diavolo spinoso: una delle sue spine, lunga e ricurva, che si avvita come un cavatappi e alza sabbia. Si ripete."""

    SIZE = (56, 26)
    ORIGIN = (40, 13)
    SECONDS = 0.3
    LOOP = 0.3
    FPS = 20
    RADIUS = 0.4
    PREVIEW = "nature"

    def draw(self, frame):
        phase = self.t / self.SECONDS
        roll = math.cos(phase * math.tau)
        for k in range(5):
            back = (phase + k / 5) % 1.0
            y = 8.0 * math.sin((phase + k / 5) * math.tau * 1.0 + k * 2.1)
            frame.disc(-22 - 14 * back, y * (0.5 + back), 1.7 * (1.0 - back) + 0.4, 5, WARM, 1.0 - 0.6 * back)
        thorn(frame, 12, 0, 0.0, 40.0, 13.0, 1.0, 0.07 + 0.11 * abs(roll), 1 if roll >= 0 else -1)


class FruitKid(Effect):
    """Cactus: uno dei figli lanciato a tutta velocita', che rotola strizzando gli occhi. Si ripete."""

    SIZE = (50, 42)
    ORIGIN = (30, 21)
    SECONDS = 0.4
    LOOP = 0.4
    FPS = 20
    RADIUS = 0.6
    PREVIEW = "nature"

    def draw(self, frame):
        phase = self.t / self.SECONDS
        for k, y in enumerate((-9, 1, 10)):
            long = 13 + 4 * math.sin(phase * math.tau + k * 2.2)
            capsule(frame, -14, y, -14 - long, y * 1.1, 1.3, 2)
            capsule(frame, -14, y, -14 - long * 0.8, y * 1.08, 0.6, 6)
        kid(frame, 1, 0, 11.0, phase * math.tau, 1.0, 1.0, 0.06 * math.sin(phase * math.tau * 2))


class FruitManta(Effect):
    """Calamaro volante: una sagoma d'aria con le sue due ali a falce, che batte e taglia. Si ripete."""

    SIZE = (54, 60)
    ORIGIN = (32, 30)
    SECONDS = 0.4
    LOOP = 0.4
    FPS = 20
    RADIUS = 0.8
    PREVIEW = "air"

    def draw(self, frame):
        phase = self.t / self.SECONDS
        beat = math.sin(phase * math.tau)
        for way in (-1, 1):
            # Le scie che partono dalle punte.
            for k in range(2):
                back = (phase + k * 0.5) % 1.0
                x, y = -12 - 15 * back, way * (19 - 2 * back)
                capsule(frame, x, y, x - 7 * (1.0 - back), y, 1.5 * (1.0 - back) + 0.3, 4, MAIN, 1.0 - 0.5 * back)
        for k in range(3):
            x = -11 - 3 * k
            capsule(frame, x, (k - 1) * 4, x - 9 - 2 * math.sin(phase * math.tau + k), (k - 1) * 5.5, 1.0, 3)
        manta(frame, 4, 0, 16.0, 1.0, beat * 0.6)


class FruitSpark(Effect):
    """Rana pescatrice: la sua esca che vola sul filo spezzato, e la scossa che le salta attorno. Si ripete."""

    SIZE = (60, 40)
    ORIGIN = (42, 20)
    SECONDS = 0.3
    LOOP = 0.3
    FPS = 20
    RADIUS = 0.6
    PREVIEW = "lightning"

    def draw(self, frame):
        phase = self.t / self.SECONDS
        current(frame, (-38, 0), (-3, 0), self.t, 3, 4.5, 6, 1.1, 1.0, 1)
        for k in range(3):
            a = math.tau * (k / 3 + phase / 3)
            near = (4 + math.cos(a) * 8.5, math.sin(a) * 8.5)
            far = (4 + math.cos(a + 0.35) * 15.5, math.sin(a + 0.35) * 15.5)
            current(frame, near, far, self.t, 5 + k, 2.4, 3, 0.7, 1.0, 0)
        bulb(frame, 4, 0, 8.0 + 0.7 * math.sin(phase * math.tau), 1.0, math.sin(phase * math.tau))


class FruitTongue(Effect):
    """Chitone: la lingua di ferro che schiocca da sola, arricciata, e stacca limatura. Si ripete."""

    SIZE = (58, 34)
    ORIGIN = (38, 17)
    SECONDS = 0.3
    LOOP = 0.3
    FPS = 20
    RADIUS = 0.6
    PREVIEW = "metal"

    def draw(self, frame):
        phase = self.t / self.SECONDS
        for k in range(5):
            back = (phase + k / 5) % 1.0
            x, y = 12 - 34 * back, (-11, 10, -7, 12, -13)[k] * (0.6 + 0.6 * back)
            frame.tri(x, y - 1.4, x + 3.4, y, x, y + 1.4, 6, MAIN, 1.0 - 0.6 * back)
        points = [(-34 + 46 * u, 6.5 * math.sin(u * 5.6 - phase * math.tau) * (1.0 - 0.45 * u)) for u in np.linspace(0.0, 1.0, 13)]
        tongue(frame, points[::-1], 6.4, 1.0, 5.0, 0.72)


class FruitSting(Effect):
    """Vespa: il pungiglione con gli anelli dell'addome, e due alette che non si vedono da quanto battono. Si ripete."""

    SIZE = (64, 52)
    ORIGIN = (44, 26)
    SECONDS = 0.2
    LOOP = 0.2
    FPS = 20
    RADIUS = 0.45
    PREVIEW = "metal"

    def draw(self, frame):
        phase = self.t / self.SECONDS
        for way in (-1, 1):
            a = way * (0.8 + 0.32 * math.sin(phase * math.tau))
            lx, ly = local(frame, -13 - math.cos(a) * 15, -math.sin(a) * 17, a)
            frame.fill((lx / 13.0) ** 2 + (ly / 4.8) ** 2 <= 1.0, 3, MAIN, 0.9)
            frame.fill((lx / 11.0) ** 2 + (ly / 2.8) ** 2 <= 1.0, 6, MAIN, 0.8)
        sting(frame, 15, 0, 0.0, 46.0, 5.4, 1.0, 0.0)


# ---------------------------------------------------------------------------
# I raggi: pezzi da 16 punti che combaciano
# ---------------------------------------------------------------------------

class FruitRayHeaders(RayPiece):
    """Testate del grillo a raffica: un casco dietro l'altro, col botto davanti a ognuno."""

    PREVIEW = "fire"

    def draw(self, frame):
        run = self.t / self.SECONDS * 16.0
        for k in (-2, -1, 0, 1, 2):
            x = k * 16.0 + run
            sunburst(frame, x + 2, 0, 9.6, 8, 0.2)
            helm(frame, x + 3, 0, 6.6, 0.0)
        cut(frame)


class FruitRayFists(RayPiece):
    """La raffica della canocchia: pugni su due corsie, uno avanti e uno indietro."""

    PREVIEW = "water"

    def draw(self, frame):
        run = self.t / self.SECONDS * 16.0
        for k in (-2, -1, 0, 1, 2, 3):
            fist(frame, k * 16.0 + run + 8.0, 5.0, 4.9, 0.0, 1.0, 0.5)
            fist(frame, k * 16.0 + run, -5.0, 4.9, 0.0, 1.0, 0.5)
        cut(frame)


class FruitRayStones(RayPiece):
    """Una frana del casuario: sassi grossi in fila, e pietruzze sopra e sotto."""

    PREVIEW = "earth"

    def draw(self, frame):
        phase = self.t / self.SECONDS
        for k in (-2, -1, 0, 1):
            x = k * 16.0 + phase * 16.0
            stone(frame, x + 8, -7.0, 2.8, phase * math.tau, 1.0, 2)
            stone(frame, x + 6, 7.4, 2.5, -phase * math.tau, 1.0, 3)
            stone(frame, x, 0, 7.0, phase * math.tau, 1.0, 1)
        cut(frame)


class FruitRaySpines(RayPiece):
    """Le spine del diavolo: una fila di zanne ricurve, una in su e una in giu'."""

    PREVIEW = "nature"

    def draw(self, frame):
        run = self.t / self.SECONDS * 16.0
        for k in (-2, -1, 0, 1, 2, 3):
            thorn(frame, k * 16.0 + run, -4.6, 0.0, 14.0, 6.0, 1.0, 0.12, 1)
            thorn(frame, k * 16.0 + run + 8.0, 4.6, 0.0, 14.0, 6.0, 1.0, 0.12, -1)
        cut(frame)


class FruitRayKids(RayPiece):
    """La processione dei figli del cactus, che rotolano tutti nello stesso verso."""

    PREVIEW = "nature"

    def draw(self, frame):
        phase = self.t / self.SECONDS
        frame.fill((np.abs(frame.px) <= 8.0) & (np.abs(frame.py - 7.4) <= 0.9), 1)
        for k in (-2, -1, 0, 1):
            kid(frame, k * 16.0 + phase * 16.0, 0, 6.4, phase * math.tau)
        cut(frame)


class FruitRayWings(RayPiece):
    """Lo stormo del calamaro: falci d'aria che volano una nell'altra."""

    PREVIEW = "air"

    def draw(self, frame):
        run = self.t / self.SECONDS * 16.0
        for k in (-2, -1, 0, 1, 2):
            manta(frame, k * 16.0 + run, 0, 8.0, 1.0, 0.5 * math.sin(self.t / self.SECONDS * math.tau))
        cut(frame)


class FruitRaySparks(RayPiece):
    """Il cavo della rana pescatrice: la corrente fra due lampadine, che corrono avanti."""

    PREVIEW = "lightning"

    def draw(self, frame):
        inside = np.abs(frame.px) <= 8.0
        phase = self.t / self.SECONDS
        for shift, tall, half in ((0.0, 4.6, 1.5), (2.6, -5.6, 1.1)):
            # Una spezzata che combacia: a denti di sega, mai tonda.
            u = np.mod(frame.px / 16.0 * 2.0 - phase * 2.0 + shift, 1.0)
            middle = tall * (np.abs(u - 0.5) * 4.0 - 1.0) * (0.75 + 0.25 * math.sin(phase * math.tau * 2))
            far = np.abs(frame.py - middle)
            frame.fill(inside & (far <= half + 1.6), 2)
            frame.fill(inside & (far <= half + 0.4), 5)
            frame.fill(inside & (far <= half * 0.5), 7)
        for k in (-2, -1, 0, 1):
            bulb(frame, k * 16.0 + phase * 16.0, 0, 3.9)
        cut(frame)
        frame.light[np.abs(frame.px) > 8.0] = 0.0


class FruitRayTongue(RayPiece):
    """La lingua del chitone tirata a nastro: i denti di ferro corrono avanti come quelli di una sega."""

    PREVIEW = "metal"

    def draw(self, frame):
        inside = np.abs(frame.px) <= 8.0
        run = self.t / self.SECONDS * 16.0
        for half, step in ((6.0, 0), (4.8, 2), (1.6, 3)):
            frame.fill(inside & (np.abs(frame.py) <= half), step, WARM)
        for k in range(-3, 4):
            x = k * 8.0 + run
            for way in (-1, 1):
                for grow, step in ((1.2, 0), (0.0, 5)):
                    frame.tri(x + 3.6 + grow, way * (1.4 - grow), x + 3.6 + grow, way * (7.6 + grow), x - 3.6 - grow * 1.4, way * (6.4 + grow), step, MAIN)
                frame.tri(x + 2.6, way * 3.0, x + 2.6, way * 6.8, x - 1.2, way * 6.2, 7, MAIN)
        cut(frame)


class FruitRayStings(RayPiece):
    """Lo sciame della vespa: pungiglioni su due corsie, tutti di punta."""

    PREVIEW = "metal"

    def draw(self, frame):
        run = self.t / self.SECONDS * 16.0
        for y, shift in ((-5.2, 0.0), (5.2, 8.0)):
            for k in (-2, -1, 0, 1, 2, 3):
                sting(frame, k * 16.0 + shift + run, y, 0.0, 15.5, 1.9, 1.0, 0.0, 1, 1)
        cut(frame)


GIRO_C_SHEETS = {
    "fruit_header": FruitHeader, "fruit_fist": FruitFist, "fruit_kicked": FruitKicked, "fruit_devil_spine": FruitDevilSpine,
    "fruit_kid": FruitKid, "fruit_manta": FruitManta, "fruit_spark": FruitSpark, "fruit_tongue": FruitTongue, "fruit_sting": FruitSting,
    "fruit_ray_headers": FruitRayHeaders, "fruit_ray_fists": FruitRayFists, "fruit_ray_stones": FruitRayStones, "fruit_ray_spines": FruitRaySpines,
    "fruit_ray_kids": FruitRayKids, "fruit_ray_wings": FruitRayWings, "fruit_ray_sparks": FruitRaySparks, "fruit_ray_tongue": FruitRayTongue, "fruit_ray_stings": FruitRayStings,
}
