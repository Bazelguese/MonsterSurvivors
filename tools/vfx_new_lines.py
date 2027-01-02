"""I disegni delle linee entrate dopo le prime otto (tools/line_data.py), per il forno.

Stesse regole di tools/vfx_mixed.py, che in fondo prende le tabelle di qui: niente di
gigante, ogni cosa in proporzione ai mostri; poi i colpi del duello, in scala col boss.

La falena: l'Occhiata (attacco base), Doomlight e Harbinger.
"""

import math

import numpy as np

from vfx_core import *  # noqa: F401,F403 - gli strumenti di disegno
from vfx_duel import CHEST, clamp01, join, oval, pop, spray
from vfx_duel_far import MUZZLE, Shot, flame, stream
from vfx_duel_rest import EvilEyeHit
from vfx_line_volumes import fan, part
from vfx_lines import Effect, capsule
from vfx_moves import Lasting
from vfx_volume import Emitter, around, loop_times

eye = EvilEyeHit.eye


# ---------------------------------------------------------------------------
# Nella partita
# ---------------------------------------------------------------------------

class Glance(Effect):
    """L'Occhiata: sopra la testa di chi è guardato un occhio piccolo si spalanca, sbatte e si richiude."""

    RADIUS = 0.8
    SIZE = (48, 60)
    ORIGIN = (24, 48)
    SECONDS = 0.5
    HIGH = 30

    def draw(self, frame):
        t = self.t
        lid = ease_out(clamp01(t / 0.08)) * (1.0 - clamp01((t - 0.36) / 0.1))
        blink = 1.0 - 0.95 * math.exp(-((t - 0.2) / 0.022) ** 2)
        ring = clamp01((t - 0.04) / 0.16)
        if 0.0 < ring < 1.0:
            frame.ring(0, -self.HIGH, 6 + 9 * ring, 1.2, 5, MAIN, 1.0 - ring, 0.7)
        if t < 0.45:
            eye(frame, 0, -self.HIGH, 7.5, lid * blink, 0.0, t)
        frame.glow(0, -self.HIGH, 15.0, 0.5 * lid)


class Glance3D:
    """L'Occhiata: l'occhio in piedi, sospeso, con due lacrime di luce che cadono."""

    RADIUS = Glance.RADIUS
    GROUND = None
    BODY = "glance3d_body"
    LIGHT = (0.4, 1.4, 0.06, 0.3)

    @staticmethod
    def particles():
        r = Rng(1201)
        out = Emitter()
        for _ in range(5):
            out.add(EMBER, (r.range(-8, 8), 26, 0), (r.range(-14, 14), r.range(-10, 20), r.range(-10, 10)), r.range(0.25, 0.45), step=6, delay=r.range(0.12, 0.3), bounce=False)
        return out


class Doomlight(Effect):
    """Doomlight: l'occhio sopra la testa si accende e cola: diventa una fiamma di candela, alta e dritta, con dentro ancora la pupilla."""

    RADIUS = 0.8
    SIZE = (56, 92)
    ORIGIN = (28, 80)
    SECONDS = 0.9
    TURN = 0.16
    PREVIEW = "fire"

    def draw(self, frame):
        t = self.t
        if t < self.TURN + 0.04:
            eye(frame, 0, -26, 6.0 + 1.5 * clamp01(t / self.TURN), ease_out(clamp01(t / 0.05)), 1.0 if t > 0.1 else 0.0, t)
        u = t - self.TURN
        if u > 0.0:
            up = ease_out(clamp01(u / 0.14))
            gone = clamp01((u - 0.42) / 0.28)
            tall = (31 * up + 2.5 * math.sin(t * 30)) * (1.0 - 0.75 * gone)
            flame(frame, 0, 0, 6.8 * up * (1.0 - 0.5 * gone), tall, t, 2, 1.0 - gone)
            # La pupilla resta un attimo nel cuore della fiamma.
            look = 1.0 - clamp01((u - 0.12) / 0.16)
            if look > 0.0:
                frame.disc(0, -13, 3.8 * look, 1, MAIN, 1.0, 1.5)
                frame.disc(0, -13, 1.6 * look, 7, MAIN, 1.0, 1.8)
            pop(frame, 0, -26, u, 9, 16.0)
            frame.glow(0, -15, 20.0, 0.6 * (1.0 - gone))


class Doomlight3D:
    """Doomlight: la fiamma in piedi, e le braci che le salgono attorno."""

    RADIUS = Doomlight.RADIUS
    GROUND = None
    BODY = "doomlight3d_body"
    LIGHT = (1.0, 2.2, 0.16, 0.6)

    @staticmethod
    def particles():
        r = Rng(1202)
        out = Emitter()
        for _ in range(12):
            turn = around(r)
            out.add(EMBER, (math.cos(turn) * 6, r.range(4, 30), math.sin(turn) * 6), (math.cos(turn) * r.range(6, 26), r.range(30, 75), math.sin(turn) * r.range(6, 26)), r.range(0.3, 0.55), step=r.pick([5, 6, 7]), delay=Doomlight.TURN + r.range(0.0, 0.3), bounce=False)
        return out


def wing(frame, side, spread, clock, alpha=1.0, size=1.0, x0=0.0, y0=-34.0):
    """Un'ala della falena, aperta di spread (0-1): lingue di fuoco lungo il bordo e in mezzo l'occhio finto. side = -1 o 1."""
    if spread <= 0.03:
        return
    dx = side * (frame.px - x0) / (size * max(spread, 0.05)) - 2
    dy = (frame.py - y0) / size - 8
    turn = np.arctan2(dy, dx)
    far = np.hypot(dx, dy)
    # Nasce stretta dalla schiena e si allarga; il bordo è di fiamma: punte lunghe verso fuori.
    lick = 3.6 * np.sin(turn * 11 + clock * 11) + 2.4 * np.sin(turn * 19 - clock * 17)
    edge = 50 * np.clip(np.cos((turn + 0.32) * 1.08), 0.0, 1.0) ** 0.42 + lick
    there = (dx >= -1.0) & (np.abs(turn + 0.32) <= 1.3)
    for grow, step in ((1.0, 2), (0.9, 4), (0.76, 5)):
        frame.fill(there & (far <= edge * grow), step, WARM, alpha)
    # Le nervature, scure, dalla schiena al bordo; attorno all'occhio il fuoco è più chiaro.
    for vein in (-1.1, -0.72, 0.16, 0.5):
        frame.fill(there & (far <= edge * 0.86) & (np.abs(turn - vein) * far <= 1.1), 2, WARM, alpha)
    halo = np.hypot((dx - 24) / 19, (dy + 10) / 13)
    frame.fill(there & (far <= edge * 0.84) & (halo <= 1.0), 6, WARM, alpha)


class HarbingerWings(Lasting):
    """Harbinger: dietro la falena si spalancano due ali di fuoco con un occhio ciascuna: fissano, sbattono piano, e alla fine si richiudono."""

    RADIUS = 2.0
    SIZE = (76, 64)
    ORIGIN = (38, 56)
    INTRO = 0.35
    LOOP = 1.2
    SECONDS = 1.85
    WING = 0.56

    def draw(self, frame):
        show, phase, gone = loop_times(self)
        t = self.t
        spread = ease_out(clamp01(t / 0.22)) * (1.0 - 0.9 * gone) * (0.95 + 0.05 * math.sin(phase * math.tau))
        alpha = 1.0 - clamp01((gone - 0.5) / 0.5)
        for side in (-1, 1):
            wing(frame, side, spread, phase * math.tau / 11 * 2, alpha, self.WING, 0.0, -25.0)
        lid = ease_out(clamp01((t - 0.14) / 0.16)) * (1.0 - clamp01(gone / 0.5))
        blink = 1.0 - 0.95 * math.exp(-((phase - 0.55) / 0.03) ** 2) if t > self.INTRO else 1.0
        if lid > 0.02:
            for side in (-1, 1):
                eye(frame, side * 15.5 * spread, -26, 8.0, lid * blink, 0.0, phase * math.tau / 9 * 2)
        frame.glow(0, -25, 30.0, 0.35 * show)


class Harbinger(Lasting):
    """Harbinger visto dall'alto: gli sguardi che avanzano piano nel cono, a ondate, finche' dura."""

    FLAT = True
    RADIUS = 9.0
    ANGLE = 80.0
    SIZE = (160, 216)
    ORIGIN = (8, 108)
    INTRO = 0.3
    LOOP = 1.2
    SECONDS = 1.8

    def draw(self, frame):
        show, phase, _ = loop_times(self)
        reach = self.RADIUS * PPU
        for wave in range(2):
            u = (phase + 0.5 * wave) % 1.0
            for k in range(6):
                turn = math.radians(self.ANGLE) * (-0.45 + 0.18 * k)
                away = 12 + (reach - 16) * u
                size = 5.0 * math.sin(math.pi * clamp01(u * 0.9 + 0.05))
                x, y = math.cos(turn) * away, math.sin(turn) * away
                frame.disc(x, y, size, 3, MAIN, 0.8 * show, 1.0)
                frame.disc(x, y, size * 0.6, 6, MAIN, show, 1.0)
                frame.disc(x, y, size * 0.25, 0, GREY, show, 1.0)


class HarbingerGaze(Effect):
    """Un'onda dello sguardo di Harbinger: un occhio socchiuso che vola avanti, piccolo, disegnato rivolto a destra. Si ripete."""

    SIZE = (16, 18)
    ORIGIN = (8, 9)
    SECONDS = 0.2
    FPS = 10
    RADIUS = 1.0

    def draw(self, frame):
        n = int(self.t * self.FPS + 0.5) % 2
        x, y = frame.px, frame.py
        frame.fill(np.abs(x) <= 4.2 * np.clip(1.0 - (y / 7.5) ** 2, 0.0, 1.0), 2, MAIN, 0.9)
        frame.fill(np.abs(x) <= 3.0 * np.clip(1.0 - (y / 6.0) ** 2, 0.0, 1.0), 5 + n, MAIN)
        frame.disc(0.6, 0, 1.4, 1)
        frame.glow(0, 0, 6.0, 0.15)


class Harbinger3D:
    """Harbinger: le ali in piedi dietro la falena; davanti, a ogni giro, un ventaglio di sguardi che galleggiano fino in fondo al cono."""

    RADIUS = Harbinger.RADIUS
    GROUND = None
    BODY = "harbinger3d_body"
    # Le ali stanno dietro la falena, e non crescono con la larghezza del cono.
    SPOTS = [(0.0, 0.0, 0.72, 0.0, 0.0)]
    BEHIND = True
    FLIER = "harbinger3d_gaze"
    FLIER_DRAG = 1.4
    FLIER_SHADOW = 6.0
    REPEAT = Harbinger.LOOP
    LIGHT = (0.8, 3.0, 0.3, 1.2)

    @staticmethod
    def fliers():
        r = Rng(1203)
        out = []
        for wave in range(2):
            late = 0.1 + wave * 0.55
            out += fan(r, Harbinger.RADIUS * PPU, Harbinger.ANGLE, 6, 0.85, Harbinger3D.FLIER_DRAG, (12, 17), near=20.0, delay=(late, late + 0.06), far=(0.9, 1.0), size=(0.5, 0.6))
        return out

    @staticmethod
    def particles():
        r = Rng(1204)
        out = Emitter()
        for _ in range(16):
            side = r.sign()
            out.add(EMBER, (-8, r.range(14, 34), side * r.range(8, 24)), (side * r.range(0, 16), r.range(30, 80), r.range(-12, 12)), r.range(0.4, 0.8), step=r.pick([5, 6, 7]), delay=r.range(0.05, 1.1), bounce=False)
        return out


NEW_SHEETS = {"glance": Glance, "glance3d_body": part(Glance, "body"), "doomlight": Doomlight, "doomlight3d_body": part(Doomlight, "body"),
              "harbinger": Harbinger, "harbinger3d_body": part(HarbingerWings, "body"), "harbinger3d_gaze": HarbingerGaze}
NEW_VOLUMES = {"glance3d": Glance3D, "doomlight3d": Doomlight3D, "harbinger3d": Harbinger3D}
NEW_LINKS = {"signatures/doomlight": "doomlight", "signatures/harbinger": "harbinger"}
# L'attacco base non è una mossa: il suo foglio va solo in libreria.
NEW_EXTRA_LIBRARY = ["glance"]


# ---------------------------------------------------------------------------
# Nel duello, addosso al boss
# ---------------------------------------------------------------------------

class DoomlightHit(Shot):
    """Doomlight: sul boss si riaprono gli occhi del presagio; uno dopo l'altro prendono fuoco, e le fiamme si uniscono in una sola che lo avvolge."""

    PREVIEW = "fire"
    SIZE = (190, 176)
    ORIGIN = (95, 160)
    BITE = 0.26
    SECONDS = 1.35
    FADE = 0.3
    EYES = ((-22, -30, 11, 0.0), (20, -44, 12, 0.08), (-16, -66, 12, 0.16), (18, -84, 11, 0.24), (0, -104, 13, 0.32))
    BEATS = (0.16, 0.34)

    def draw(self, frame):
        t, alpha = self.t, self.shown()
        whole = clamp01((self.after() - 0.36) / 0.2)
        # Il fuoco di tutti insieme: largo in basso, dietro gli occhi.
        if whole > 0.0:
            for x, wide, tall, seed in ((-26, 17, 84, 1), (24, 18, 96, 4), (0, 26, 140, 2)):
                flame(frame, x, -2, wide * ease_out(whole), tall * ease_out(whole) * (0.94 + 0.06 * math.sin(t * 22 + seed)), t, seed, alpha * 0.92)
        for n, (x, y, size, late) in enumerate(self.EYES):
            v = t - 0.02 * n
            lit = self.after(late)
            if lit < 0.05:
                eye(frame, x, y, size, ease_out(clamp01(v / 0.1)), 1.0 if lit > -0.05 else 0.0, t)
            if lit > 0.0 and whole < 1.0:
                flame(frame, x, y + 9, size * 0.95, 40 * ease_out(clamp01(lit / 0.12)), t, n, alpha * (1.0 - 0.6 * whole))
            pop(frame, x, y, lit, 18, 34.0)
        frame.glow(0, CHEST, 86.0, 0.6 * whole * alpha)

    @staticmethod
    def particles():
        return join(*[spray(1211 + k, 7, x, -y, (20, 80), (30, 150), 0.26 + late, kind=EMBER, steps=(5, 6, 7), life=(0.3, 0.7)) for k, (x, y, _size, late) in enumerate(DoomlightHit.EYES)],
                    spray(1217, 34, 0, 60, (20, 110), (60, 220), 0.66, kind=EMBER, steps=(5, 6, 7), life=(0.4, 0.8)))


class HarbingerHit(Shot):
    """Harbinger: davanti al boss si spalancano due ali di fuoco grandi quanto lui; i due occhi lo fissano insieme, e il viola gli si chiude addosso ad anelli."""

    SIZE = (220, 160)
    ORIGIN = (110, 146)
    BITE = 0.22
    SECONDS = 1.35
    FADE = 0.26
    BEATS = (0.2, 0.4)
    # Fra le due ali si deve vedere il boss.
    GAP = 20

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        spread = ease_out(clamp01(t / 0.2)) * (1.0 - 0.8 * clamp01((t - 1.1) / 0.22))
        for side in (-1, 1):
            wing(frame, side, spread, t, alpha, 1.5, side * self.GAP, -62.0)
        for n in range(3):
            w = (u - 0.2 * n) / 0.24
            if 0.0 <= w < 1.0:
                # Al contrario di Third Eye: gli anelli si stringono su di lui.
                oval(frame, 0, CHEST, 84 - 58 * w, 70 - 40 * w, 2.0 + 3.0 * w, 5, MAIN, 0.4 + 0.6 * w)
        lid = ease_out(clamp01((t - 0.1) / 0.1)) * (1.0 - clamp01((t - 1.02) / 0.12))
        blink = 1.0 - 0.92 * math.exp(-((u - 0.52) / 0.03) ** 2)
        flash = math.exp(-((u - 0.02) / 0.05) ** 2) + math.exp(-((u - 0.62) / 0.05) ** 2)
        if lid > 0.02:
            for side in (-1, 1):
                eye(frame, side * (self.GAP + 40 * spread), -66, 19.0, lid * blink, flash, t)
        if 0.0 <= u < 0.16:
            frame.glow(0, CHEST, 90.0, 0.7 * (1.0 - u / 0.16))

    @staticmethod
    def particles():
        return join(spray(1221, 26, -60, 66, (20, 90), (10, 130), 0.16, kind=EMBER, steps=(5, 6, 7), life=(0.4, 0.8)),
                    spray(1222, 26, 60, 66, (20, 90), (10, 130), 0.16, kind=EMBER, steps=(5, 6, 7), life=(0.4, 0.8)))


NEW_HITS = {
    "signatures/doomlight": ("doomlight_hit", DoomlightHit, "SHOCK"),
    "signatures/harbinger": ("harbinger_hit", HarbingerHit, "SQUEEZE"),
}
NEW_MOMENTS = {}


# Lo scarabeo, il barracuda e la sfinge stanno in un file loro.
from vfx_group_one import ONE_EXTRA_LIBRARY, ONE_HITS, ONE_LINKS, ONE_MOMENTS, ONE_SHEETS, ONE_VOLUMES  # noqa: E402

NEW_SHEETS |= ONE_SHEETS
NEW_VOLUMES |= ONE_VOLUMES
NEW_LINKS |= ONE_LINKS
NEW_EXTRA_LIBRARY += ONE_EXTRA_LIBRARY
NEW_HITS |= ONE_HITS
NEW_MOMENTS |= ONE_MOMENTS

# Squalo, lombrico, coniglio e leone anche.
from vfx_group_two import TWO_EXTRA_LIBRARY, TWO_HITS, TWO_LINKS, TWO_MOMENTS, TWO_SHEETS, TWO_VOLUMES  # noqa: E402

NEW_SHEETS |= TWO_SHEETS
NEW_VOLUMES |= TWO_VOLUMES
NEW_LINKS |= TWO_LINKS
NEW_EXTRA_LIBRARY += TWO_EXTRA_LIBRARY
NEW_HITS |= TWO_HITS
for _kind, _moves in TWO_MOMENTS.items():
    NEW_MOMENTS.setdefault(_kind, {}).update(_moves)

# Montone, scorpione, pipistrello e axolotl anche.
from vfx_group_three import THREE_EXTRA_LIBRARY, THREE_HITS, THREE_LINKS, THREE_MOMENTS, THREE_SHEETS, THREE_VOLUMES  # noqa: E402

NEW_SHEETS |= THREE_SHEETS
NEW_VOLUMES |= THREE_VOLUMES
NEW_LINKS |= THREE_LINKS
NEW_EXTRA_LIBRARY += THREE_EXTRA_LIBRARY
NEW_HITS |= THREE_HITS
for _kind, _moves in THREE_MOMENTS.items():
    NEW_MOMENTS.setdefault(_kind, {}).update(_moves)

# Cavalluccio, cervo, scoiattolo volante e clamidosauro anche, con Hoist.
from vfx_group_four import FOUR_EXTRA_LIBRARY, FOUR_HITS, FOUR_LINKS, FOUR_MOMENTS, FOUR_SHEETS, FOUR_VOLUMES  # noqa: E402

NEW_SHEETS |= FOUR_SHEETS
NEW_VOLUMES |= FOUR_VOLUMES
NEW_LINKS |= FOUR_LINKS
NEW_EXTRA_LIBRARY += FOUR_EXTRA_LIBRARY
NEW_HITS |= FOUR_HITS
for _kind, _moves in FOUR_MOMENTS.items():
    NEW_MOMENTS.setdefault(_kind, {}).update(_moves)

# Elefante d'argilla, pesce palla, upupa e formica corazzata anche, con Pinpoint.
from vfx_group_five import FIVE_EXTRA_LIBRARY, FIVE_HITS, FIVE_LINKS, FIVE_SHEETS, FIVE_VOLUMES  # noqa: E402

NEW_SHEETS |= FIVE_SHEETS
NEW_VOLUMES |= FIVE_VOLUMES
NEW_LINKS |= FIVE_LINKS
NEW_EXTRA_LIBRARY += FIVE_EXTRA_LIBRARY
NEW_HITS |= FIVE_HITS

# Cuculo, martin pescatore, istrice e lucciola.
from vfx_group_six import SIX_EXTRA_LIBRARY, SIX_HITS, SIX_LINKS, SIX_SHEETS, SIX_VOLUMES  # noqa: E402

NEW_SHEETS |= SIX_SHEETS
NEW_VOLUMES |= SIX_VOLUMES
NEW_LINKS |= SIX_LINKS
NEW_EXTRA_LIBRARY += SIX_EXTRA_LIBRARY
NEW_HITS |= SIX_HITS

# Ghepardo, rana che medita, gipeto e bruco di ferro.
from vfx_group_seven import SEVEN_EXTRA_LIBRARY, SEVEN_HITS, SEVEN_LINKS, SEVEN_MOMENTS, SEVEN_SHEETS, SEVEN_VOLUMES  # noqa: E402

NEW_SHEETS |= SEVEN_SHEETS
NEW_VOLUMES |= SEVEN_VOLUMES
NEW_LINKS |= SEVEN_LINKS
NEW_EXTRA_LIBRARY += SEVEN_EXTRA_LIBRARY
NEW_HITS |= SEVEN_HITS
for _kind, _moves in SEVEN_MOMENTS.items():
    NEW_MOMENTS.setdefault(_kind, {}).update(_moves)

# Grillo lottatore, canocchia, casuario e diavolo spinoso.
from vfx_group_eight import EIGHT_EXTRA_LIBRARY, EIGHT_HITS, EIGHT_LINKS, EIGHT_MOMENTS, EIGHT_SHEETS, EIGHT_VOLUMES  # noqa: E402

NEW_SHEETS |= EIGHT_SHEETS
NEW_VOLUMES |= EIGHT_VOLUMES
NEW_LINKS |= EIGHT_LINKS
NEW_EXTRA_LIBRARY += EIGHT_EXTRA_LIBRARY
NEW_HITS |= EIGHT_HITS
for _kind, _moves in EIGHT_MOMENTS.items():
    NEW_MOMENTS.setdefault(_kind, {}).update(_moves)

# Cactus, calamaro volante, rana pescatrice e chitone.
from vfx_group_nine import NINE_EXTRA_LIBRARY, NINE_HITS, NINE_LINKS, NINE_MOMENTS, NINE_SHEETS, NINE_VOLUMES  # noqa: E402

NEW_SHEETS |= NINE_SHEETS
NEW_VOLUMES |= NINE_VOLUMES
NEW_LINKS |= NINE_LINKS
NEW_EXTRA_LIBRARY += NINE_EXTRA_LIBRARY
NEW_HITS |= NINE_HITS
for _kind, _moves in NINE_MOMENTS.items():
    NEW_MOMENTS.setdefault(_kind, {}).update(_moves)
# Vespa, planaria, fregata e ragno palombaro.
from vfx_group_ten import TEN_EXTRA_LIBRARY, TEN_HITS, TEN_LINKS, TEN_MOMENTS, TEN_SHEETS, TEN_VOLUMES  # noqa: E402

NEW_SHEETS |= TEN_SHEETS
NEW_VOLUMES |= TEN_VOLUMES
NEW_LINKS |= TEN_LINKS
NEW_EXTRA_LIBRARY += TEN_EXTRA_LIBRARY
NEW_HITS |= TEN_HITS
for _kind, _moves in TEN_MOMENTS.items():
    NEW_MOMENTS.setdefault(_kind, {}).update(_moves)
# Megattera, granchio scultore, ratto canguro e serpente delle correnti.
from vfx_group_eleven import ELEVEN_EXTRA_LIBRARY, ELEVEN_HITS, ELEVEN_LINKS, ELEVEN_MOMENTS, ELEVEN_SHEETS, ELEVEN_VOLUMES  # noqa: E402

NEW_SHEETS |= ELEVEN_SHEETS
NEW_VOLUMES |= ELEVEN_VOLUMES
NEW_LINKS |= ELEVEN_LINKS
NEW_EXTRA_LIBRARY += ELEVEN_EXTRA_LIBRARY
NEW_HITS |= ELEVEN_HITS
for _kind, _moves in ELEVEN_MOMENTS.items():
    NEW_MOMENTS.setdefault(_kind, {}).update(_moves)
# Geco elettrostatico e stella canestro.
from vfx_group_twelve import TWELVE_EXTRA_LIBRARY, TWELVE_HITS, TWELVE_LINKS, TWELVE_SHEETS, TWELVE_VOLUMES  # noqa: E402

NEW_SHEETS |= TWELVE_SHEETS
NEW_VOLUMES |= TWELVE_VOLUMES
NEW_LINKS |= TWELVE_LINKS
NEW_EXTRA_LIBRARY += TWELVE_EXTRA_LIBRARY
NEW_HITS |= TWELVE_HITS
