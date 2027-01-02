"""I disegni del cactus, del calamaro volante, della rana pescatrice e del chitone (tools/line_data.py), per il forno.

Stesse regole di tools/vfx_new_lines.py, che in fondo prende le tabelle di qui: niente di
gigante nella partita, ogni cosa in proporzione ai mostri; poi i colpi del duello, in scala
col boss. Figli, scie, vortici, fili e piastre che si staccano li disegna tools/sign_sprites.py.
"""

import math

import numpy as np

from vfx_core import *  # noqa: F401,F403 - gli strumenti di disegno
from vfx_duel import CHEST, Hit, clamp01, gash, join, oval, pop, spray
from vfx_group_eight import sunburst
from vfx_group_five import _parts
from vfx_group_four import dashes, stroke, swirl
from vfx_group_one import facet
from vfx_line_volumes import burst, dust_ring
from vfx_lines import Effect, capsule, star, zigzag
from vfx_moves import ground_lines, span_volume
from vfx_volume import Emitter, around


# ---------------------------------------------------------------------------
# Pezzi
# ---------------------------------------------------------------------------

def needle(frame, x, y, a, long, half, alpha=1.0):
    """Una spina di cactus: dritta, color osso, con la punta in (x, y) rivolta verso a e la radice verde."""
    if long < 2.0:
        return
    ca, sa = math.cos(a), math.sin(a)
    dx, dy = frame.px - x, frame.py - y
    back = -(dx * ca + dy * sa)
    side = -dx * sa + dy * ca
    if ca < 0:
        side = -side  # la luce resta di sopra
    wide = half * np.clip(back / long, 0.0, 1.0) ** 0.75
    rim = 1.0 if long > 14 else 0.8
    frame.fill((back >= -rim) & (back <= long + rim) & (np.abs(side) <= wide + rim), 0, MAIN, alpha)
    there = (back >= 0.0) & (back <= long) & (np.abs(side) <= wide)
    frame.fill(there, 7, GREY, alpha)
    frame.fill(there & (side > wide * 0.25), 5, GREY, alpha)
    frame.fill(there & (back > long * 0.84), 4, MAIN, alpha)


def kid(frame, x, y, r, turn=0.0, alpha=1.0, spines=1.0, squash=0.0, shut=0.0, hot=0):
    """Un figlio del cactus: una palla verde a spicchi, spinosa tutto attorno, con due occhietti arancioni. shut = occhi strizzati."""
    if r < 1.5:
        return
    rx, ry = r * (1.0 + squash), r * (1.0 - squash)
    count = 11
    for n in range(count):
        a = turn + math.tau * n / count
        far = 1.0 + 0.46 * spines
        needle(frame, x + math.cos(a) * rx * far, y + math.sin(a) * ry * far, a, r * (0.3 + 0.46 * spines), max(r * 0.15, 0.9), alpha)
    d = np.hypot((frame.px - x) / rx, (frame.py - y) / ry)
    frame.fill(d <= 1.0 + 1.1 / r, 0, MAIN, alpha)
    frame.fill(d <= 1.0, 3 + hot, MAIN, alpha)
    lit = np.hypot((frame.px - x + r * 0.24) / rx, (frame.py - y + r * 0.28) / ry)
    frame.fill((d <= 0.97) & (lit <= 0.72), 4 + hot, MAIN, alpha)
    # Gli spicchi girano con lui.
    ct, st = math.cos(turn), math.sin(turn)
    lx = ((frame.px - x) * ct + (frame.py - y) * st) / rx
    ly = (-(frame.px - x) * st + (frame.py - y) * ct) / ry
    for off in (-0.62, 0.0, 0.62):
        bend = off * np.sqrt(np.clip(1.0 - ly * ly, 0.0, 1.0))
        frame.fill((d <= 0.96) & (np.abs(lx - bend) <= max(0.05, 0.55 / r)), 1 + hot, MAIN, alpha)
    for u, v in ((-0.34, -0.5), (0.36, -0.58), (0.0, -0.2) if r > 9 else (0.34, 0.62), (-0.36, 0.66)):
        px, py = x + (u * ct - v * st) * rx, y + (u * st + v * ct) * ry
        capsule(frame, px, py, px + r * 0.09, py - r * 0.13, max(r * 0.06, 0.45), 7, GREY, alpha)
    for side in (-1, 1):
        u, v = side * 0.32, 0.14
        ex, ey = x + (u * ct - v * st) * rx, y + (u * st + v * ct) * ry
        if shut > 0.5:
            capsule(frame, ex - r * 0.15 * ct, ey - r * 0.15 * st, ex + r * 0.15 * ct, ey + r * 0.15 * st, max(r * 0.07, 0.6), 0, GREY, alpha)
        else:
            frame.disc(ex, ey, max(r * 0.2, 1.2), 0, MAIN, alpha)
            frame.disc(ex, ey, max(r * 0.13, 0.8), 5, WARM, alpha)


def tongue(frame, points, half, alpha=1.0, teeth=5.0, taper=0.35):
    """La lingua del chitone: rossa, col solco in mezzo e la fila di dentini di ferro che gratta."""
    many = max(len(points) - 1, 1)
    for wide, step in ((1.0, 0), (0.8, 2), (0.24, 3)):
        for k, (a, b) in enumerate(zip(points, points[1:])):
            r = half * (1.0 - taper * k / many)
            capsule(frame, *a, *b, max(r * wide, 0.5), step, WARM, alpha)
    gone, last = 0.0, 0.0
    for k, ((ax, ay), (bx, by)) in enumerate(zip(points, points[1:])):
        gone += math.hypot(bx - ax, by - ay)
        if gone - last >= teeth and k > 0:
            last = gone
            far = math.hypot(bx - ax, by - ay) or 1.0
            nx, ny = -(by - ay) / far, (bx - ax) / far
            r = half * (1.0 - taper * k / many)
            for side in (-0.4, 0.4):
                frame.disc(bx + nx * r * side, by + ny * r * side, max(r * 0.17, 0.6), 7, GREY, alpha)


def claw(frame, x, y, a, long, half, side, alpha=1.0, lit=0):
    """Un braccio della tagliola: scuro e ricurvo, la punta gialla accesa in (x, y) rivolta verso a."""
    ca, sa = math.cos(a), math.sin(a)
    many = max(int(long / 1.2), 6)
    spot = lambda u: (x - ca * long * u - sa * side * 0.42 * long * u * u, y - sa * long * u + ca * side * 0.42 * long * u * u)
    for grow, step, ramp in ((1.0, 0, GREY), (0.74, 2, GREY), (0.3, 4, GREY)):
        for k in range(many + 1):
            u = k / many
            r = half * (0.12 + 0.88 * u ** 0.7) * grow
            px, py = spot(u)
            frame.disc(px, py, max(r + (1.0 if grow == 1.0 else 0.0), 0.5), step, ramp, alpha)
    for grow, step in ((0.9, 4 + lit), (0.45, 7)):
        for k in range(int(many * 0.4) + 1):
            u = k / many
            px, py = spot(u)
            frame.disc(px, py, max(half * (0.12 + 0.88 * u ** 0.7) * grow, 0.6), step, MAIN, alpha)


def hook(frame, x, y, size, turn=0.0, alpha=1.0, lit=0):
    """L'amo: il gambo, la curva e la punta col dente che trattiene; (x, y) = l'occhiello, dove si lega il filo."""
    ct, st = math.cos(turn), math.sin(turn)
    put = lambda u, v: (x + (u * ct - v * st) * size, y + (u * st + v * ct) * size)
    line = [put(0.0, 0.0), put(0.0, 0.5), put(0.0, 0.86)] + [put(-0.36 + 0.36 * math.cos(b), 0.9 + 0.4 * math.sin(b)) for b in np.linspace(0.0, math.pi, 9)] + [put(-0.74, 0.62)]
    for wide, step in ((1.0, 0), (0.66, 5 + lit), (0.26, 7)):
        for k, (a, b) in enumerate(zip(line, line[1:])):
            capsule(frame, *a, *b, max(size * 0.13 * wide * (1.0 - 0.45 * k / len(line)), 0.5), step, MAIN, alpha)
    tip, low, barb = put(-0.76, 0.36), put(-0.86, 0.74), put(-0.46, 0.66)
    for grow, step in ((1.25, 0), (0.86, 6)):
        mx, my = (tip[0] + low[0] + barb[0]) / 3, (tip[1] + low[1] + barb[1]) / 3
        frame.tri(*[c for p in (tip, low, barb) for c in (mx + (p[0] - mx) * grow, my + (p[1] - my) * grow)], step, MAIN, alpha)
    frame.disc(*put(0.0, -0.06), size * 0.15 + 0.6, 0, MAIN, alpha)
    frame.disc(*put(0.0, -0.06), size * 0.13, 6, MAIN, alpha)
    frame.disc(*put(0.0, -0.06), size * 0.05, 0, MAIN, alpha)


def bulb(frame, x, y, r, alpha=1.0, beat=0.0):
    """L'esca: una goccia di luce."""
    frame.disc(x, y, r + 1.2, 0, MAIN, alpha)
    frame.disc(x, y, r, 5, MAIN, alpha)
    frame.disc(x - r * 0.1, y - r * 0.1, r * 0.72, 6, MAIN, alpha)
    frame.disc(x - r * 0.2, y - r * 0.2, r * (0.4 + 0.1 * beat), 7, MAIN, alpha)
    frame.glow(x, y, r * 3.2, 0.6 * alpha)


def current(frame, a, b, clock, seed=0, jag=5.0, parts=9, thick=1.4, alpha=1.0, limbs=2):
    """La corrente in un filo: una spezzata che cambia a ogni fotogramma, con qualche ramo."""
    n = int(clock * 30 + 0.5)
    points = zigzag(seed * 97 + n, *a, *b, jag, parts)
    for half, step in ((thick + 1.0, 2), (thick, 5), (thick * 0.45, 7)):
        for p, q in zip(points, points[1:]):
            capsule(frame, *p, *q, half, step, MAIN, alpha)
    state = np.random.RandomState(seed * 31 + n)
    for _ in range(limbs):
        k = state.randint(1, max(len(points) - 1, 2))
        x, y = points[k]
        turn = state.uniform(0.6, 1.3) * (1 if state.uniform() < 0.5 else -1) + math.atan2(b[1] - a[1], b[0] - a[0])
        far = jag * state.uniform(1.4, 2.6)
        mid = (x + math.cos(turn) * far * 0.5 + state.uniform(-2, 2), y + math.sin(turn) * far * 0.5)
        end = (x + math.cos(turn) * far, y + math.sin(turn) * far)
        for p, q in ((points[k], mid), (mid, end)):
            capsule(frame, *p, *q, thick * 0.6, 5, MAIN, alpha)
            capsule(frame, *p, *q, 0.45, 7, MAIN, alpha)
    return points


def wheel(frame, x, y, r, turn, alpha=1.0, plates=9):
    """Il chitone chiuso a ruota: le piastre una sull'altra tutto attorno, ognuna con la sua punta, e dentro il buio."""
    order = [k for k in range(plates)]
    for grow, tone in ((True, None), (False, None)):
        for k in order:
            a = turn + math.tau * k / plates
            at = lambda b, far: (x + math.cos(a + b) * r * far, y + math.sin(a + b) * r * far)
            step = math.tau / plates
            if grow:
                # Il contorno scuro di tutte, prima.
                facet(frame, [at(-0.12 * step, 0.5), at(-0.2 * step, 1.03), at(0.5 * step, 1.12), at(1.0 * step, 1.44), at(1.16 * step, 1.0), at(1.1 * step, 0.48)], 0, MAIN, alpha)
                continue
            light = 0.5 - 0.5 * math.sin(a + step * 0.5 + 0.6)
            body = 3 + int(round(2.2 * light))
            facet(frame, [at(0.0, 0.56), at(-0.04 * step, 0.95), at(0.5 * step, 1.04), at(0.98 * step, 1.3), at(1.02 * step, 0.94), at(1.0 * step, 0.54)], body, MAIN, alpha)
            facet(frame, [at(-0.04 * step, 0.95), at(0.5 * step, 1.04), at(0.98 * step, 1.3), at(0.72 * step, 0.92), at(0.1 * step, 0.8)], min(body + 2, 7), MAIN, alpha)
            capsule(frame, *at(1.0 * step, 0.54), *at(1.02 * step, 0.92), max(r * 0.03, 0.5), 0, MAIN, alpha)
    frame.disc(x, y, r * 0.58, 0, MAIN, alpha)
    frame.disc(x, y, r * 0.5, 1, GREY, alpha)
    for k in range(5):
        a = turn * 1.0 + math.tau * k / 5
        capsule(frame, x + math.cos(a) * r * 0.16, y + math.sin(a) * r * 0.16, x + math.cos(a + 0.5) * r * 0.46, y + math.sin(a + 0.5) * r * 0.46, max(r * 0.045, 0.5), 3, GREY, alpha)


def rasps(frame, x, y, a, long, gap, count, k, alpha=1.0, wide=1.0, bend=0.0):
    """I graffi di una lima: righe chiare parallele, col fondo scuro. k = quanto sono arrivate."""
    ca, sa = math.cos(a), math.sin(a)
    for n in range(count):
        off = (n - (count - 1) / 2) * gap
        far = long * (1.0 - 0.22 * abs(n - (count - 1) / 2) / max(count - 1, 1) * 2)
        points = []
        for j in range(7):
            u = (j / 6 - 0.5) * far * k
            v = off + bend * (1.0 - (2.0 * j / 6 - 1.0) ** 2)
            points.append((x + ca * u - sa * v, y + sa * u + ca * v))
        stroke(frame, points, wide + 0.7, ((1.0, 1),), alpha)
        stroke(frame, points, wide * 0.7, ((1.0, 7),), alpha)


# ---------------------------------------------------------------------------
# Il cactus nella partita
# ---------------------------------------------------------------------------

class TossedChild(Effect):
    """Va' da papà: la palla spinosa piomba addosso, si schiaccia, e tutte le spine le scattano fuori insieme."""

    RADIUS = 0.6
    SIZE = (72, 64)
    ORIGIN = (38, 46)
    SECONDS = 0.4
    PREVIEW = "nature"

    def draw(self, frame):
        t = self.t
        go = clamp01(t / 0.07)
        u = t - 0.07
        gone = clamp01((t - 0.27) / 0.12)
        x, y = -20 * (1.0 - go), -10 - 12 * (1.0 - go) ** 1.4
        if go < 1.0:
            for off in (-3, 3):
                capsule(frame, x - 5 + off * 0.5, y - 4 - off * 0.8, x - 14 + off * 0.5, y - 10 - off * 0.8, 0.8, 5, MAIN, 1.0)
        if u > 0.0:
            out = ease_out(clamp01(u / 0.05)) * (1.0 - clamp01((u - 0.12) / 0.14))
            for n in range(10):
                a = math.tau * n / 10 + 0.16
                far = 5 + 9 * out * (1.0 if n % 2 else 0.76)
                needle(frame, x + math.cos(a) * far, y + math.sin(a) * far, a, 9 * out, 1.7, 1.0 - gone)
        flat = 0.26 * math.sin(math.pi * clamp01(u / 0.12)) * (u > 0)
        kid(frame, x, y + 1.5 * flat, 5.2, -1.2 * (1.0 - go), 1.0 - gone, 0.5, flat, 1.0 if u > 0 else 0.0)
        pop(frame, x + 3, y, u, 9, 16.0, 0.08)


class TossedChild3D:
    """Va' da papà: la palla e le spine in piedi, qualche scheggia verde."""

    RADIUS = TossedChild.RADIUS
    GROUND = None
    BODY = "tossed_child3d_body"

    @staticmethod
    def particles():
        out = Emitter()
        burst(out, Rng(9001), GRIT, 8, 12, (30, 95), (0.2, 0.42), delay=0.07, step=5)
        return out


class FamilyTies(Effect):
    """Family Ties: tutto attorno al gruppo spuntano spine lunghe ricurve in dentro, come le dita di una mano sola, e si chiudono di colpo."""

    RADIUS = 2.2
    SIZE = (112, 110)
    ORIGIN = (56, 72)
    SECONDS = 0.72
    PREVIEW = "nature"
    SHUT = 0.24

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        up = ease_out(clamp01(t / 0.12))
        shut = clamp01((t - 0.13) / (self.SHUT - 0.13)) ** 2
        u = t - self.SHUT
        gone = clamp01((t - 0.5) / 0.2)
        dashes(frame, reach, 18, 4, up * (1.0 - clamp01(u / 0.12)))
        if u > 0.0:
            k = clamp01(u / 0.26)
            frame.ring(0, 0, 9 + 14 * ease_out(k), 3.4 * (1.0 - k) + 0.6, 6, MAIN, 1.0 - k ** 2)
        count = 10
        for n in sorted(range(count), key=lambda j: math.sin(math.tau * j / count + 0.3)):
            a = math.tau * n / count + 0.3
            ca, sa = math.cos(a), math.sin(a)
            far = reach * (0.96 - 0.6 * shut)
            tall = (13 + 2 * (n % 2)) * up * (1.0 - 0.5 * gone)
            tug = 1.5 * math.sin(u * 70 + n) * (1.0 - clamp01(u / 0.2)) if u > 0 else 0.0
            bx, by = ca * far + tug, sa * far * GROUND
            # Un dito: sale dritto, poi si piega verso il mezzo.
            lean = (0.32 + 0.92 * shut)
            points = []
            for j in range(9):
                v = j / 8
                points.append((bx - ca * tall * lean * v * v, by - sa * tall * lean * v * v * GROUND - tall * math.sin(v * (1.45 - 0.25 * shut)) * (1.0 - 0.28 * shut)))
            stroke(frame, points[:7], 2.9, ((1.0, 0), (0.66, 3), (0.26, 5)), 1.0 - gone, 0.35)
            px, py = points[3]
            needle(frame, px - 4.5, py - 2, math.pi + 0.4, 4, 1.0, 1.0 - gone)
            needle(frame, px + 4.5, py - 2, -0.4, 4, 1.0, 1.0 - gone)
            (px, py), (qx, qy) = points[6], points[8]
            b = math.atan2(qy - py, qx - px)
            needle(frame, px + math.cos(b) * 8 * up, py + math.sin(b) * 8 * up, b, 9 * up, 2.0, 1.0 - gone)
        pop(frame, 0, -9, u, 14, 26.0, 0.1)


class FamilyTies3D:
    """Family Ties: le dita di spine in piedi, il bordo a terra, zolle strappate verso il mezzo."""

    RADIUS = FamilyTies.RADIUS
    GROUND = "family_ties3d_ground"
    BODY = "family_ties3d_body"

    @staticmethod
    def particles():
        r = Rng(9011)
        out = Emitter()
        for n in range(26):
            a = math.tau * n / 26 + r.range(-0.1, 0.1)
            far = FamilyTies.RADIUS * PPU * 0.9
            out.add(GRIT, (math.cos(a) * far, 2, math.sin(a) * far), (-math.cos(a) * r.range(50, 110), r.range(40, 110), -math.sin(a) * r.range(50, 110)), r.range(0.3, 0.5), r.pick([1, 2]), step=r.pick([3, 4, 5]), delay=0.13)
        return out


class ChipOff(Effect):
    """Chip off the Old Block: la palla si gonfia fino al doppio, trema, e spara tutte le spine a raggiera; poi resta spelacchiata."""

    RADIUS = 2.0
    SIZE = (120, 108)
    ORIGIN = (60, 70)
    SECONDS = 0.62
    PREVIEW = "nature"
    BANG = 0.17

    def draw(self, frame):
        t = self.t
        u = t - self.BANG
        reach = self.RADIUS * PPU
        y = -10
        if u < 0.0:
            k = ease_out(clamp01(t / self.BANG))
            kid(frame, 0.9 * math.sin(t * 150) * k, y - 2 * k, 5.0 + 4.5 * k, 0.0, 1.0, 0.45 + 0.5 * k, 0.08 * math.sin(t * 60), 1.0)
            return
        k = clamp01(u / 0.24)
        frame.ring(0, 0, 8 + (reach - 8) * ease_out(k), 3.2 * (1.0 - k) + 0.7, 6, MAIN, 1.0 - k ** 2)
        fly = ease_out(clamp01(u / 0.2))
        out = 1.0 - clamp01((u - 0.16) / 0.12)
        sunburst(frame, 0, y, 18 * (1.0 - 0.6 * clamp01(u / 0.12)), 13, 0.1, 1.0 - clamp01((u - 0.05) / 0.07), 0.4)
        for n in range(14):
            a = math.tau * (n + 0.5) / 14
            far = 9 + 18 * fly
            needle(frame, math.cos(a) * far, y + math.sin(a) * far * 0.8, math.atan2(math.sin(a) * 0.8, math.cos(a)), 13 * (0.7 + 0.3 * out), 2.1, out)
        gone = clamp01((u - 0.3) / 0.14)
        kid(frame, 0, y + 4 * clamp01(u / 0.2) - 5 * math.sin(math.pi * clamp01(u / 0.2)), 9.5 - 4.5 * ease_out(clamp01(u / 0.1)), 0.0, 1.0 - gone, 0.0, 0.1 * math.sin(u * 50) * (1.0 - clamp01(u / 0.25)), 0.0)
        frame.glow(0, y, 26, 0.5 * (1.0 - clamp01(u / 0.12)))


class ChipOff3D:
    """Chip off the Old Block: la palla e la raggiera in piedi, il cerchio a terra, spine che volano via."""

    RADIUS = ChipOff.RADIUS
    GROUND = "chip_off_the_old_block3d_ground"
    BODY = "chip_off_the_old_block3d_body"

    @staticmethod
    def particles():
        r = Rng(9021)
        out = Emitter()
        for n in range(22):
            a = math.tau * n / 22
            push = r.range(120, 190)
            out.add(SPARK, (math.cos(a) * 8, 12, math.sin(a) * 8), (math.cos(a) * push, r.range(10, 70), math.sin(a) * push), r.range(0.18, 0.32), 2, GREY, step=7, delay=ChipOff.BANG)
        burst(out, r, GRIT, 8, 12, (40, 120), (0.25, 0.5), delay=ChipOff.BANG, step=4)
        return out


# ---------------------------------------------------------------------------
# Il calamaro volante nella partita
# ---------------------------------------------------------------------------

def manta(frame, x, y, size, alpha=1.0, beat=0.0):
    """Il calamaro visto da sopra che vola verso destra: due falci larghe e scure tese ai lati, col filo chiaro davanti, e il corpo in mezzo."""
    for side in (-1, 1):
        for grow, step, ramp in ((1.0, 6, MAIN), (0.84, 0, GREY)):
            front, rear = [], []
            for v in np.linspace(0.0, 1.0, 9):
                out = side * size * 1.35 * v * (0.96 if grow < 1.0 else 1.0)
                front.append((x + size * (0.55 - 0.1 * v - 1.05 * v * v - 0.12 * beat * v) - (0.0 if grow == 1.0 else 2.2), y + out))
                rear.append((x - size * (0.42 + 0.02 * v - 0.6 * (v - 0.5) ** 2 + 0.36 * v ** 3) - (1.5 if grow == 1.0 else 0.0), y + out))
            for (a, b), (c, d) in zip(zip(front, front[1:]), zip(rear, rear[1:])):
                facet(frame, [a, b, d, c], step, ramp, alpha)
        for v in (0.3, 0.55):
            capsule(frame, x + size * (0.28 - 0.6 * v), y + side * size * 1.3 * v, x - size * 0.34, y + side * size * 1.25 * v, max(size * 0.045, 0.5), 3, MAIN, alpha)
    for grow, step in ((1.0, 1), (0.66, 4), (0.3, 7)):
        capsule(frame, x - 0.4 * size, y, x + 0.5 * size, y, size * 0.2 * grow, step, MAIN, alpha)


class WingCrossing(Effect):
    """Traversata: la falce dell'ala entra da una parte, esce dall'altra, e in mezzo resta il taglio che si apre e si richiude."""

    RADIUS = 0.8
    SIZE = (92, 60)
    ORIGIN = (46, 42)
    SECONDS = 0.32
    PREVIEW = "air"

    def draw(self, frame):
        t = self.t
        go = clamp01(t / 0.1)
        shut = clamp01((t - 0.12) / 0.18)
        gash(frame, -20, -4, 20, -15, 8 * (1.0 - 0.75 * shut), -3, clamp01(go * 1.1), 0.9 * shut ** 1.5, 1.0, ((1.0, 1), (0.74, 4), (0.4, 7)))
        if t < 0.13:
            x, y = -22 + 44 * go, -3 - 12 * go
            fade = 1.0 - clamp01((t - 0.09) / 0.04)
            # L'ala: una falce ritta, scura, col filo chiaro davanti.
            for thick, step, ramp in ((6.4, 0, GREY), (2.8, 4, MAIN), (1.4, 7, MAIN)):
                dist, a = frame.polar(x - 9, y)
                lean = np.clip(np.cos(np.clip((a + 0.25) / 1.15, -1.0, 1.0) * math.pi * 0.5), 0.0, 1.0) ** 0.7
                frame.fill((np.abs(a + 0.25) <= 1.15) & (dist <= 12) & (dist >= 12 - thick * lean), step, ramp, fade)
        pop(frame, 0, -10, t - 0.05, 9, 16.0, 0.08)


class WingCrossing3D:
    """Traversata: la falce e il taglio in piedi, due soffi di polvere."""

    RADIUS = WingCrossing.RADIUS
    GROUND = None
    BODY = "wing_crossing3d_body"

    @staticmethod
    def particles():
        r = Rng(9101)
        out = Emitter()
        for _ in range(7):
            out.add(DUST, (r.range(-10, 14), r.range(6, 18), r.range(-3, 3)), (r.range(40, 110), r.range(0, 30), r.range(-20, 20)), r.range(0.16, 0.3), r.pick([1.5, 2]), step=r.pick([5, 6, 7]), delay=0.05)
        return out


class FlyByNight(Effect):
    """Fly-by-Night: l'ombra di due ali tese corre lungo la linea, e dietro si srotola una striscia d'inchiostro coi bordi che si arricciano."""

    RADIUS = 13.0
    WIDTH = 1.6
    SIZE = (int(RADIUS * PPU) + 48, 56)
    ORIGIN = (22, 28)
    SECONDS = 0.95
    RUN = 0.42
    FLAT = True
    PREVIEW = "air"

    def draw(self, frame):
        t = self.t
        length = self.RADIUS * PPU
        head = length * clamp01(t / self.RUN)
        gone = clamp01((t - 0.62) / 0.33)
        x, y = frame.px, frame.py
        inside = (x >= -4) & (x <= head)
        open_ = np.clip((head - x) / 34.0, 0.0, 1.0) ** 0.6 * np.clip((x + 8) / 16.0, 0.2, 1.0)
        wave = lambda s: 1.6 * np.sin(x * 0.13 + s * 1.7 - t * 6) + 1.0 * np.sin(x * 0.31 + s)
        up, low = 7.5 * open_ + wave(1.0) * open_, 7.5 * open_ + wave(-2.0) * open_
        there = inside & (y <= low) & (y >= -up)
        frame.fill(inside & (y <= low + 1.2) & (y >= -up - 1.2), 4, MAIN, 1.0 - gone)
        frame.fill(there, 1, MAIN, 1.0 - gone)
        frame.fill(inside & (y <= low - 2.4) & (y >= -up + 2.4), 0, GREY, 1.0 - gone)
        # I riccioli sul bordo, dalla parte in cui va.
        for n in range(7):
            at = 14 + 29 * n
            v = clamp01((head - at) / 40)
            if v > 0.0:
                side = -1 if n % 2 else 1
                swirl(frame, at + 4 * v, side * (6.5 + 2 * v), 4.0 * ease_out(v), -side * (1.6 + 1.5 * v), side * 4.2, 1.5, 1.0 - gone, 1.0, ((1.0, 1), (0.42, 5)))
        if t < self.RUN + 0.08:
            manta(frame, head + 2, 0, 12.0, 1.0 - clamp01((t - self.RUN) / 0.08), math.sin(t * 24))


class FlyByNight3D:
    """Fly-by-Night: l'ombra e l'inchiostro a terra, e i fiotti neri che si alzano al suo passaggio."""

    RADIUS = FlyByNight.RADIUS
    GROUND = "fly_by_night"
    BODY = None

    @staticmethod
    def particles():
        r = Rng(9111)
        out = Emitter()
        length = FlyByNight.RADIUS * PPU
        for n in range(26):
            x = r.range(4, length)
            out.add(SMOKE, (x, r.range(3, 8), r.range(-9, 9)), (r.range(10, 40), r.range(14, 40), r.range(-10, 10)), r.range(0.35, 0.65), r.range(2.5, 4.5), GREY, step=2, delay=x / length * FlyByNight.RUN)
        return out


class PerfectStorm(Effect):
    """Perfect Storm: la scia si stacca da terra e corre via tutta intera, un'onda sola con la testa arricciata. Se ne alzano tante insieme: una per una
    devono restare semplici."""

    RADIUS = 10.0
    WIDTH = 1.6
    SIZE = (int(RADIUS * PPU) + 40, 60)
    ORIGIN = (18, 32)
    SECONDS = 0.6
    FLAT = True
    PREVIEW = "air"
    LONG = 74.0      # quanto è lunga l'onda, in pixel

    def draw(self, frame):
        t = self.t
        length = self.RADIUS * PPU
        head = (length - 6) * clamp01(t / 0.36) ** 1.25
        gone = clamp01((t - 0.4) / 0.2)
        # Per terra resta un filo, dove passava la scia.
        low = [(head * v, 1.2 * math.sin(v * 17)) for v in np.linspace(0.0, 1.0, 36)]
        stroke(frame, low, 1.6, ((1.0, 3),), 0.7 * (1.0 - clamp01(t / 0.46)), 1.0)
        if head < 4:
            return
        rise = ease_out(clamp01(t / 0.12))
        for off, share, thick in ((8.0, 0.74, 3.4), (0.0, 1.0, 6.6)):
            back = max(head - self.LONG * share, 0.0) + (head - max(head - self.LONG * share, 0.0)) * 0.8 * gone
            points = [(back + (head - back) * v, off - 5.0 * math.sin(v * math.pi) * rise) for v in np.linspace(0.0, 1.0, 16)]
            r = (9.0 if off == 0.0 else 4.5) * rise
            side = -1.0 if off == 0.0 else 1.0
            hx, hy = points[-1]
            for j in range(1, 14):
                a = -side * math.pi / 2 + side * 4.5 * j / 13
                shrink = r * (1.0 - 0.6 * j / 13)
                points.append((hx + math.cos(a) * shrink, hy + side * r + math.sin(a) * shrink))
            stroke(frame, points[::-1], thick, ((1.0, 1), (0.72, 4), (0.36, 7)), 1.0 - gone, 0.92)      # grossa in testa, a punta in coda


def perfect_storm_bits():
    r = Rng(9121)
    out = Emitter()
    for _ in range(14):
        x = r.range(4, PerfectStorm.RADIUS * PPU)
        out.add(DUST, (x, r.range(4, 22), r.range(-10, 10)), (r.range(40, 120), r.range(30, 90), r.range(-14, 14)), r.range(0.3, 0.6), r.pick([1.5, 2, 2.5]), step=r.pick([5, 6, 7]), delay=r.range(0.0, 0.16))
    return out


# ---------------------------------------------------------------------------
# La rana pescatrice nella partita
# ---------------------------------------------------------------------------

class WireShock(Effect):
    """Scossa: la corrente corre da un capo all'altro del filo, spezzata e bianca in mezzo, e in fondo schiocca."""

    RADIUS = 7.0
    WIDTH = 1.1
    SIZE = (int(RADIUS * PPU) + 32, 44)
    ORIGIN = (14, 22)
    SECONDS = 0.27
    RUN = 0.09
    FLAT = True
    PREVIEW = "lightning"

    def draw(self, frame):
        t = self.t
        length = self.RADIUS * PPU
        head = max(length * clamp01((t + 0.02) / self.RUN), 12)
        gone = clamp01((t - 0.15) / 0.12)
        current(frame, (0, 0), (head, 0), t, 3, 4.5 * (1.0 - 0.6 * gone), max(int(head / 9), 3), 1.7 * (1.0 - 0.6 * gone), 1.0 - gone, 3 if gone <= 0 else 0)
        if t < self.RUN:
            star(frame, head, 0, 6)
            frame.disc(head, 0, 3.0, 7)
        pop(frame, length, 0, t - self.RUN + 0.02, 11, 20.0, 0.09)


def wire_shock_bits():
    r = Rng(9201)
    out = Emitter()
    for _ in range(12):
        x = r.range(4, WireShock.RADIUS * PPU)
        out.add(SPARK, (x, 11, r.range(-3, 3)), (r.range(-30, 60), r.range(-10, 60), r.range(-60, 60)), r.range(0.12, 0.26), 1, step=r.pick([6, 7]), delay=x / (WireShock.RADIUS * PPU) * WireShock.RUN)
    return out


class HookLine(Effect):
    """Hook, Line and Sinker: l'esca cala dall'alto appesa al filo, l'amo gli passa sotto e lo strappa in su; la corrente risale lungo il filo."""

    RADIUS = 0.8
    SIZE = (84, 108)
    ORIGIN = (50, 92)
    SECONDS = 0.72
    PREVIEW = "lightning"
    BITE = 0.16

    def draw(self, frame):
        t = self.t
        come = ease_out(clamp01(t / self.BITE))
        u = t - self.BITE
        gone = clamp01((t - 0.54) / 0.18)
        tug = 7 * ease_out(clamp01(u / 0.06)) * (1.0 - 0.45 * clamp01((u - 0.06) / 0.16)) if u > 0 else 0.0
        x = 6 - 18 * (1.0 - come)
        y = -18 - 20 * (1.0 - come) - tug
        # Il filo: molle mentre cala, teso quando tira.
        slack = 6 * (1.0 - clamp01(u / 0.05)) if u > 0 else 6
        top = (-20, -44)
        line = [(top[0] + (x - top[0]) * v - slack * math.sin(math.pi * v) * 0.6, top[1] + (y - top[1]) * v + slack * math.sin(math.pi * v)) for v in np.linspace(0.0, 1.0, 12)]
        stroke(frame, line, 1.3, ((1.0, 0), (0.5, 5)), 1.0 - gone)
        hook(frame, x, y, 13.5, 0.32 * (1.0 - come), 1.0 - gone, 1 if 0 < u < 0.1 else 0)
        bulb(frame, x, y - 1, 3.4, 1.0 - gone, math.sin(t * 40))
        if u > 0.0 and u < 0.34:
            v = clamp01(u / 0.2)
            end = (x + (top[0] - x) * v, y + (top[1] - y) * v)
            current(frame, (x, y), end, t, 5, 3.0, max(int(7 * v), 2), 1.1, 1.0 - clamp01((u - 0.22) / 0.12), 1)
            k = clamp01(u / 0.24)
            oval(frame, 0, -9, 6 + 10 * ease_out(k), 4 + 7 * ease_out(k), 2.4 * (1.0 - k) + 0.5, 6, MAIN, 1.0 - k)
        pop(frame, 1, -9, u, 10, 18.0, 0.08)


class HookLine3D:
    """Hook, Line and Sinker: l'amo e il filo in piedi, le scintille dello strappo."""

    RADIUS = HookLine.RADIUS
    GROUND = None
    BODY = "hook_line_and_sinker3d_body"
    LIGHT = (0.7, 2.0, 0.12, 0.4)

    @staticmethod
    def particles():
        out = Emitter()
        burst(out, Rng(9211), SPARK, 14, 12, (40, 130), (0.16, 0.36), delay=HookLine.BITE, step=7)
        return out


class BiggerFish(Effect):
    """Bigger Fish to Fry: quattro bracci scuri dalla punta accesa si aprono attorno al bersaglio e scattano come una tagliola; la corrente salta da una punta all'altra."""

    RADIUS = 0.8
    SIZE = (104, 96)
    ORIGIN = (52, 66)
    SECONDS = 0.66
    PREVIEW = "lightning"
    SNAP = 0.15
    ARMS = (-2.45, -0.69, 2.45, 0.69)

    def draw(self, frame):
        t = self.t
        out = ease_out(clamp01(t / 0.08))
        shut = clamp01((t - 0.09) / (self.SNAP - 0.09)) ** 2
        u = t - self.SNAP
        gone = clamp01((t - 0.48) / 0.18)
        y0 = -11
        bounce = 2.0 * math.sin(math.pi * clamp01(u / 0.09)) * (u > 0)
        gap = 11 - 7 * shut + bounce
        if u > 0.0:
            sunburst(frame, 0, y0, 16 * (1.0 - 0.7 * clamp01(u / 0.16)), 10, 0.2, 1.0 - clamp01((u - 0.08) / 0.08), 0.55)
        tips = []
        for n, a in enumerate(self.ARMS):
            side = 1 if (a > 0) == (abs(a) > math.pi / 2) else -1
            x, y = math.cos(a) * gap, y0 + math.sin(a) * gap * 0.86
            inward = math.atan2(y0 - y, -x) + side * 0.34 * (1.0 - shut)
            tips.append((x, y))
            claw(frame, x, y, inward, 11.5 * out, 2.9, side, 1.0 - gone, 2 if 0 < u < 0.12 else 0)
        if t < self.SNAP or u < 0.3:
            fade = 1.0 - clamp01((u - 0.18) / 0.12) if u > 0 else out
            for n, (p, q) in enumerate(((0, 1), (1, 3), (3, 2), (2, 0))):
                current(frame, tips[p], tips[q], t, 11 + n, 2.4, 3, 0.8, fade, 0)
        pop(frame, 0, y0, u, 11, 20.0, 0.1)


class BiggerFish3D:
    """Bigger Fish to Fry: la tagliola in piedi, le scintille dello scatto."""

    RADIUS = BiggerFish.RADIUS
    GROUND = None
    BODY = "bigger_fish_to_fry3d_body"
    LIGHT = (0.9, 2.6, 0.12, 0.4)

    @staticmethod
    def particles():
        out = Emitter()
        burst(out, Rng(9221), SPARK, 20, 14, (60, 180), (0.18, 0.4), delay=BiggerFish.SNAP, step=7)
        return out


# ---------------------------------------------------------------------------
# Il chitone nella partita
# ---------------------------------------------------------------------------

class RaspLick(Effect):
    """Leccata: la lingua rossa coi dentini di ferro schizza fuori, gratta in fondo e torna, e lascia quattro righe chiare."""

    RADIUS = 4.2
    WIDTH = 0.9
    SIZE = (int(RADIUS * PPU) + 40, 48)
    ORIGIN = (12, 26)
    SECONDS = 0.36
    FLAT = True
    PREVIEW = "metal"

    def draw(self, frame):
        t = self.t
        length = self.RADIUS * PPU
        out = ease_out(clamp01(t / 0.08)) * (1.0 - clamp01((t - 0.15) / 0.12) ** 1.4)
        gone = clamp01((t - 0.26) / 0.1)
        if t > 0.07:
            rasps(frame, length - 9, -1, -1.15, 20, 4.2, 4, clamp01((t - 0.06) / 0.07), 1.0 - gone, 0.9, 1.5)
        reach = length * out
        if reach > 6:
            points = [(reach * v, 3.0 * math.sin(v * 5.5 + t * 26) * v * (1.0 - 0.6 * v)) for v in np.linspace(0.0, 1.0, 16)]
            tip = 7.5 * clamp01((t - 0.05) / 0.06)
            for j in range(1, 7):
                b = 1.57 - 2.6 * j / 6
                points.append((reach + math.cos(b) * tip, -tip + 1 + math.sin(b) * tip))
            tongue(frame, points, 4.4, 1.0, 5.0, 0.2)
        pop(frame, length - 4, -3, t - 0.07, 8, 14.0, 0.07)


def rasp_lick_bits():
    r = Rng(9301)
    out = Emitter()
    length = RaspLick.RADIUS * PPU
    for _ in range(9):
        out.add(GRIT, (length - r.range(2, 12), r.range(8, 16), r.range(-4, 4)), (r.range(-40, 50), r.range(50, 120), r.range(-40, 40)), r.range(0.25, 0.45), r.pick([1, 2]), step=r.pick([5, 6, 7]), delay=0.09)
    return out


class ScratchTheSurface(Effect):
    """Scratch the Surface: una lingua lunga quanto il ventaglio spazza da una parte all'altra, e dietro restano le righe della lima, tutte in curva."""

    FLAT = True
    RADIUS = 5.0
    ANGLE = 120.0
    SIZE = (112, 172)
    ORIGIN = (14, 86)
    SECONDS = 0.72
    SWEEP = 0.34
    PREVIEW = "metal"

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        go = clamp01((t - 0.05) / self.SWEEP)
        go = go * go * (3 - 2 * go)
        half = math.radians(56)
        a = -half + 2 * half * go
        gone = clamp01((t - 0.48) / 0.24)
        # Le righe della lima: archi chiari sul fondo scuro, dalla partenza fin dove è arrivata.
        dist, turn = frame.polar(0, 0)
        swept = (turn >= -half - 0.02) & (turn <= a)
        for n, far in enumerate((0.42, 0.54, 0.66, 0.78, 0.9)):
            wave = reach * far + 1.0 * np.sin(turn * 16 + n * 2)
            thin = 1.0 - 0.35 * clamp01((t - 0.3) / 0.3)
            frame.fill(swept & (np.abs(dist - wave) <= 2.6 * thin), 1, MAIN, 1.0 - gone)
            frame.fill(swept & (np.abs(dist - wave) <= 1.3 * thin), 7 if n % 2 == 0 else 5, MAIN, 1.0 - gone)
        out = ease_out(clamp01(t / 0.07)) * (1.0 - ease_out(clamp01((t - 0.4) / 0.13)))
        if out > 0.05:
            points = []
            lag = 0.7 * math.sin(math.pi * go)
            for v in np.linspace(0.04, 1.0, 20):
                b = a - lag * v ** 1.6
                points.append((math.cos(b) * reach * v * out, math.sin(b) * reach * v * out))
            # La punta si piega indietro.
            px, py = points[-1]
            b = a - lag - 0.35
            for j in range(1, 5):
                points.append((px + math.cos(b - 0.55 * j) * 3.0 * j, py + math.sin(b - 0.55 * j) * 3.0 * j))
            tongue(frame, points, 6.4, 1.0, 6.0, 0.25)


class ScratchTheSurface3D:
    """Scratch the Surface: lingua e righe a terra, le scaglie di metallo che saltano dove passa."""

    RADIUS = ScratchTheSurface.RADIUS
    GROUND = "scratch_the_surface"
    BODY = None

    @staticmethod
    def particles():
        r = Rng(9311)
        out = Emitter()
        reach = ScratchTheSurface.RADIUS * PPU
        for _ in range(34):
            turn = r.range(-0.95, 0.95)
            away = r.range(0.4, 0.95) * reach
            late = 0.05 + ScratchTheSurface.SWEEP * (turn + 0.98) / 1.96
            out.add(GRIT, (math.cos(turn) * away, r.range(4, 14), math.sin(turn) * away), (-math.sin(turn) * r.range(30, 90), r.range(70, 160), math.cos(turn) * r.range(30, 90)), r.range(0.35, 0.6), r.pick([2, 2, 3]), step=r.pick([5, 6, 7]), delay=late, shadow=True)
        return out


class BallRolling(Effect):
    """Get the Ball Rolling: la ruota di piastre passa e lascia per terra la sua pista, due file di tacche come quelle di un ingranaggio, con le scintille dietro."""

    RADIUS = 9.0
    WIDTH = 1.5
    SIZE = (int(RADIUS * PPU) + 40, 52)
    ORIGIN = (16, 26)
    SECONDS = 1.0
    RUN = 0.5
    FLAT = True
    PREVIEW = "metal"

    def draw(self, frame):
        t = self.t
        length = self.RADIUS * PPU
        head = length * clamp01(t / self.RUN)
        gone = clamp01((t - 0.72) / 0.28)
        for n in range(int(length / 9) + 1):
            x = 2 + 9 * n
            v = clamp01((head - x) / 12)
            if v <= 0.0:
                continue
            fade = 1.0 - max(gone, clamp01((t - self.RUN * x / length - 0.34) / 0.4) * 0.6)
            for side in (-1, 1):
                # Una tacca: il segno di una piastra, a freccia nel verso in cui va.
                wide = 11.5 * v
                a, b, c, d = (x + 5, side * 0.8), (x - 1.5, side * wide), (x - 6.0, side * wide), (x - 1.0, side * 0.8)
                facet(frame, [(a[0] + 1.4, a[1]), (b[0] + 1.0, b[1] + side), (c[0] - 1.2, c[1] + side), (d[0] - 1.4, d[1])], 6, MAIN, fade)
                facet(frame, [a, b, c, d], 1, MAIN, fade)
        if t < self.RUN + 0.05:
            lit = 1.0 - clamp01((t - self.RUN) / 0.05)
            state = np.random.RandomState(int(t * 30) + 5)
            for n in range(8):
                a = math.pi + (n - 3.5) * 0.24
                far = state.uniform(16, 36)
                bx, by = math.cos(a), math.sin(a)
                capsule(frame, head + bx * 6, by * 6, head + bx * far, by * far, 0.9, 5, WARM, lit)
                capsule(frame, head + bx * 6, by * 6, head + bx * far * 0.6, by * far * 0.6, 0.6, 7, WARM, lit)
            frame.glow(head, 0, 14, 0.3)


class BallRolling3D:
    """Get the Ball Rolling: la pista a terra, le scintille che schizzano dietro la ruota."""

    RADIUS = BallRolling.RADIUS
    GROUND = "get_the_ball_rolling"
    BODY = None

    @staticmethod
    def particles():
        r = Rng(9321)
        out = Emitter()
        length = BallRolling.RADIUS * PPU
        for _ in range(46):
            x = r.range(2, length)
            out.add(SPARK, (x, r.range(2, 8), r.range(-6, 6)), (r.range(-150, -40), r.range(40, 130), r.sign() * r.range(10, 70)), r.range(0.2, 0.42), r.pick([1, 2]), WARM, step=r.pick([5, 6, 7]), delay=x / length * BallRolling.RUN)
        dust_ring(out, r, 8, 4, (20, 50), (0.3, 0.5), (2.5, 4), delay=BallRolling.RUN)
        return out


# ---------------------------------------------------------------------------
# Il cactus nel duello
# ---------------------------------------------------------------------------

class FamilyTiesHit(Hit):
    """Family Ties: quattro figli gli piombano addosso e gli si piantano dai piedi alla spalla; poi strappano tutti insieme dalla stessa parte."""

    PREVIEW = "nature"
    SIZE = (240, 180)
    ORIGIN = (128, 150)
    BITE = 0.12
    SECONDS = 1.15
    FADE = 0.24
    SPOTS = ((-20, -30, 13, 0.0), (18, -50, 15, 0.09), (-14, -76, 14, 0.18), (8, -18, 12, 0.25))
    TUG = 0.42

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        pull = clamp01((u - self.TUG) / 0.07)
        drag = 40 * ease_out(pull) - 12 * clamp01((u - self.TUG - 0.12) / 0.2)
        strain = 1.8 * math.sin(t * 90) * clamp01((u - 0.3) / 0.1) * (1.0 - clamp01((u - self.TUG) / 0.05)) if u > 0.3 else 0.0
        for n, (x, y, r, late) in enumerate(self.SPOTS):
            go = clamp01((t - late + 0.02) / self.BITE)
            if go <= 0.0:
                continue
            v = u - late
            if go < 1.0:
                px, py = x - 96 * (1.0 - go), y - 34 * math.sin(math.pi * go) - 6 * (1.0 - go)
                for off in (-5, 0, 5):
                    capsule(frame, px - r, py + off, px - r - 26, py + off * 1.2 + 4, 1.4, 5, MAIN, alpha)
                kid(frame, px, py, r, -6.0 * (1.0 - go), alpha, 0.5)
                continue
            flat = 0.24 * math.sin(math.pi * clamp01(v / 0.14))
            px, py = x + strain + drag * (0.85 + 0.1 * n), y + 5 * pull
            if pull > 0.0 and u < self.TUG + 0.24:
                fade = 1.0 - clamp01((u - self.TUG - 0.1) / 0.14)
                for off in (-0.55, 0.0, 0.55):
                    capsule(frame, x + off * 6, py + off * r, px - r * 0.8, py + off * r, 2.2 if off == 0.0 else 1.4, 5 if off else 7, MAIN, alpha * fade)
            kid(frame, px, py, r, 0.22 * pull, alpha, 0.55 + 0.25 * (1.0 - clamp01(v / 0.2)), flat, 1.0 if 0.0 < v < 0.18 or u > 0.3 else 0.0)
            pop(frame, x, y, v, 20, 36.0, 0.09)

    @staticmethod
    def particles():
        return join(*[spray(8811 + n, 9, x, -y, (30, 110), (20, 110), FamilyTiesHit.BITE + late, kind=GRIT, steps=(4, 5, 6), life=(0.3, 0.55), size=(1, 2, 2)) for n, (x, y, _r, late) in enumerate(FamilyTiesHit.SPOTS)],
                    spray(8819, 20, 20, 40, (40, 120), (10, 90), FamilyTiesHit.BITE + FamilyTiesHit.TUG, kind=GRIT, steps=(3, 5, 6), side=110.0, life=(0.35, 0.6), size=(2, 2, 3)))


class ChipOffHit(Hit):
    """Chip off the Old Block: la scarica di spine del padre, poi i figli che ha addosso si gonfiano e scoppiano uno dopo l'altro in una raggiera di spine."""

    PREVIEW = "nature"
    SIZE = (260, 200)
    ORIGIN = (136, 158)
    BITE = 0.14
    SECONDS = 1.3
    FADE = 0.22
    BEATS = (0.2, 0.34, 0.48, 0.62, 0.76)
    SPOTS = ((26, -64), (-28, -40), (4, -88), (22, -26), (-14, -66))

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        # La scarica del padre: spine lunghe, tutte insieme, che si piantano nel petto.
        for n, (dy, late) in enumerate(((0, 0.0), (-14, 0.015), (13, 0.02), (-27, 0.035), (25, 0.04))):
            go = clamp01((t - late) / (self.BITE - 0.01))
            if go > 0.0:
                x = -118 + (126 + 5 * (n % 2)) * go ** 1.2
                left = alpha * (1.0 - clamp01((u - 0.24) / 0.16))
                if go < 1.0:
                    capsule(frame, x - 54, CHEST + dy, x - 38, CHEST + dy, 1.2, 5, MAIN, left)
                needle(frame, x, CHEST + dy + (0.4 * math.sin(t * 90) if 0 < u < 0.12 else 0), 0.0, 40, 4.4, left)
        pop(frame, -6, CHEST, u, 26, 44.0, 0.1)
        for n, (x, y) in enumerate(self.SPOTS):
            v = u - self.BEATS[n]
            grow = clamp01((v + 0.2) / 0.2)
            if grow <= 0.0:
                continue
            if v < 0.0:
                kid(frame, x + 1.2 * math.sin(t * 110 + n) * grow, y, 9 + 11 * grow ** 2, 0.0, alpha, 0.4 + 0.5 * grow, 0.06 * math.sin(t * 60), 1.0)
                continue
            fly = ease_out(clamp01(v / 0.12))
            gone = clamp01((v - 0.24) / 0.16)
            sunburst(frame, x, y, 48 * (1.0 - 0.75 * clamp01(v / 0.14)), 12, 0.1 + n, alpha * (1.0 - clamp01((v - 0.06) / 0.08)), 0.42)
            for k in range(13):
                a = math.tau * (k + 0.3 * n) / 13
                far = 24 + 27 * fly
                needle(frame, x + math.cos(a) * far, y + math.sin(a) * far, a, 30, 4.0, alpha * (1.0 - gone))
            frame.glow(x, y, 60, 0.6 * (1.0 - clamp01(v / 0.12)))
            frame.disc(x, y, 12 * (1.0 - clamp01(v / 0.08)), 7)

    @staticmethod
    def particles():
        return join(*[spray(8821 + n, 12, x, -y, (60, 170), (0, 110), ChipOffHit.BITE + ChipOffHit.BEATS[n], kind=GRIT, steps=(4, 5, 7), life=(0.25, 0.5), size=(1, 2, 2)) for n, (x, y) in enumerate(ChipOffHit.SPOTS)])


# ---------------------------------------------------------------------------
# Il calamaro volante nel duello
# ---------------------------------------------------------------------------

class FlyByNightHit(Hit):
    """Fly-by-Night: passandogli davanti gli dà sugli occhi una pennellata d'inchiostro, che poi cola sul petto."""

    PREVIEW = "air"
    SIZE = (200, 170)
    ORIGIN = (100, 146)
    BITE = 0.13
    SECONDS = 1.25
    FADE = 0.3
    EYES = -84.0
    DRIPS = ((-20, 26, 0.10, 2.6), (-9, 52, 0.04, 3.4), (3, 34, 0.14, 2.2), (12, 66, 0.07, 3.8), (24, 22, 0.17, 2.4))

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        head = -62 + 104 * ease_out(clamp01((t - 0.05) / 0.12))
        x, y = frame.px, frame.py
        # Il colpo di pennello: sale un poco, è grosso dove comincia e finisce in tanti peli.
        mid = self.EYES - 0.14 * x + 3.0 * np.sin(x * 0.05 + 0.4)
        across = np.clip((x + 40.0) / 80.0, 0.0, 1.0)
        half = 11.5 * np.clip(across / 0.12, 0.0, 1.0) ** 0.5 * (1.0 - 0.35 * across) + 1.2 * np.sin(x * 0.5)
        hair = 6.0 * np.sin((y - mid) * 1.7) + 4.0 * np.sin((y - mid) * 0.9 + 1.0)
        there = (x >= -40) & (x <= np.minimum(head, 36 + hair)) & (np.abs(y - mid) <= half)
        rim = (x >= -42) & (x <= np.minimum(head + 2, 38 + hair)) & (np.abs(y - mid) <= half + 1.8)
        frame.fill(rim, 4, MAIN, alpha)
        for n, (dx, far, late, fat) in enumerate(self.DRIPS):
            v = ease_out(clamp01((u - late) / 0.6))
            if v <= 0.0:
                continue
            top = self.EYES - 0.14 * dx + 4
            many = max(int(far * v), 2)
            for grow, step, ramp in ((1.4, 4, MAIN), (0.0, 0, GREY)):
                for k in range(many + 1):
                    w = k / many
                    # Larga in cima, sottile in mezzo, con la goccia in fondo.
                    r = fat * (0.5 + 0.8 * (1.0 - w) ** 3 + 0.55 * clamp01((w - 0.8) / 0.2))
                    frame.disc(dx + 0.8 * math.sin(w * 5 + n), top + far * v * w, r + grow, step, ramp, alpha)
        frame.fill(there, 0, GREY, alpha)
        frame.fill(there & (np.abs(y - mid + half * 0.55) <= 1.0) & (np.sin(x * 0.23) > -0.4), 5, MAIN, alpha)
        if 0.0 <= u < 0.16:
            # Gli schizzi, dalla parte in cui è andato.
            for n in range(9):
                a = -0.9 + 0.2 * n
                far = 30 + (190 + 40 * (n % 3)) * u
                frame.disc(10 + math.cos(a) * far, self.EYES + math.sin(a) * far, 3.4 - 14 * u + (n % 2), 0, GREY, alpha)
        pop(frame, 0, self.EYES, u, 18, 34.0, 0.07)

    @staticmethod
    def particles():
        return join(spray(8911, 20, 10, 80, (30, 120), (0, 80), FlyByNightHit.BITE, kind=GRIT, ramp=GREY, steps=(0, 1), side=80.0, life=(0.35, 0.65), size=(2, 2, 3)),
                    spray(8912, 9, 20, 78, (20, 60), (0, 30), FlyByNightHit.BITE + 0.03, kind=DUST, steps=(5, 6, 7), side=90.0, life=(0.25, 0.45), size=(2, 3)))


class PerfectStormHit(Hit):
    """Perfect Storm: le scie si alzano e gli arrivano addosso una dopo l'altra, ognuna di traverso; l'ultima le avvolge tutte in un vortice solo."""

    PREVIEW = "air"
    SIZE = (270, 214)
    ORIGIN = (135, 182)
    BITE = 0.14
    SECONDS = 1.3
    FADE = 0.26
    BEATS = (0.13, 0.26, 0.39, 0.56)
    WAYS = ((-82, -8, 72, -90, 14), (80, -30, -72, -100, -14), (-80, -94, 78, -22, -12), (82, -78, -76, -10, 12))

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        whirl = clamp01((u - 0.44) / 0.14)
        fade = 1.0 - clamp01((u - 0.5) / 0.12)
        for n, (x0, y0, x1, y1, bend) in enumerate(self.WAYS):
            v = t - 0.13 * n
            if v <= 0.0:
                continue
            head = clamp01(v / 0.18)
            tail = 0.98 * ease_out(clamp01((v - 0.13) / 0.17))      # passa oltre: quando arriva la prossima questa è già andata
            # Una raffica grossa con un filo accanto, che in testa si arriccia.
            far = math.hypot(x1 - x0, y1 - y0)
            ux, uy = (x1 - x0) / far, (y1 - y0) / far
            side = 1 if x1 > x0 else -1
            if tail > 0.94:
                continue
            for k, (off, share, thick) in enumerate(((-14, 0.84, 4.0), (0, 1.0, 8.0))):
                ahead, behind = head * share, min(tail + 0.05 * (k < 1), head * share)
                points = []
                for w in np.linspace(behind, ahead, 14):
                    push = 4.0 * w * (1.0 - w) * bend + off
                    points.append((x0 + ux * far * w - uy * push, y0 + uy * far * w + ux * push))
                hx, hy = points[-1]
                a = math.atan2(points[-1][1] - points[-2][1], points[-1][0] - points[-2][0]) if ahead > behind else math.atan2(uy, ux)
                r = (15 if k == 1 else 8) * head
                cx, cy = hx + math.cos(a - side * math.pi / 2) * r, hy + math.sin(a - side * math.pi / 2) * r
                for j in range(1, 13):
                    b = a + side * math.pi / 2 - side * 4.4 * j / 12
                    points.append((cx + math.cos(b) * r * (1.0 - 0.55 * j / 12), cy + math.sin(b) * r * (1.0 - 0.55 * j / 12)))
                stroke(frame, points, thick, ((1.0, 1), (0.7, 4), (0.32, 7)), alpha * fade, 0.45)
            pop(frame, 4 - 5 * n, CHEST - 8 + 6 * n, v - self.BITE, 20, 36.0, 0.08)
        if whirl <= 0.0:
            return
        # Il vortice: giri di vento stretti ai piedi e larghi in cima, che gli corrono attorno.
        up = ease_out(whirl)
        for front in (False, True):
            for n in range(6):
                high = n / 5
                if high > up + 0.05:
                    continue
                cy = -6 - 106 * high
                rx, ry = 24 + 44 * high ** 1.2 + 3 * math.sin(t * 20 + n), 7 + 9 * high
                start = t * (15 - 5 * high) + n * 1.9
                points = []
                for k in range(22):
                    b = start + 4.6 * k / 21
                    if (math.sin(b) >= 0) == front:
                        points.append((math.cos(b) * rx + 5 * math.sin(t * 9 + high * 3), cy + math.sin(b) * ry, k / 21))
                    if points and ((math.sin(b) >= 0) != front or k == 21):
                        if len(points) > 1:
                            for wide, step in (((1.0, 1), (0.7, 4), (0.3, 7)) if front else ((1.0, 1), (0.6, 2))):
                                for p, q in zip(points, points[1:]):
                                    capsule(frame, p[0], p[1], q[0], q[1], max(6.4 * wide * (0.25 + 0.75 * q[2]), 0.6), step, MAIN, alpha)
                        points = []

    @staticmethod
    def particles():
        out = Emitter()
        r = Rng(8921)
        for _ in range(26):
            a = around(r)
            out.add(DUST, (math.cos(a) * 34, r.range(6, 90), math.sin(a) * 20), (-math.sin(a) * r.range(90, 180), r.range(20, 90), math.cos(a) * 60), r.range(0.3, 0.6), r.pick([2, 2, 3]), step=r.pick([5, 6, 7]), delay=0.62 + r.range(0.0, 0.3))
        return out


# ---------------------------------------------------------------------------
# La rana pescatrice nel duello
# ---------------------------------------------------------------------------

class HookLineHit(Hit):
    """Hook, Line and Sinker: un amo d'oro grande quanto il suo busto gli entra nella spalla, il filo si tende e lo tira giù; la corrente gli arriva addosso lungo il filo."""

    PREVIEW = "lightning"
    SIZE = (270, 200)
    ORIGIN = (160, 170)
    BITE = 0.16
    SECONDS = 1.25
    FADE = 0.24
    TOP = (-140.0, -96.0)

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        go = ease_out(clamp01(t / self.BITE))
        tug = 0.0
        if u > 0.0:
            tug = 15 * ease_out(clamp01(u / 0.07)) - 7 * clamp01((u - 0.12) / 0.16) + 11 * ease_out(clamp01((u - 0.4) / 0.08)) - 5 * clamp01((u - 0.52) / 0.2)
        x, y = 20 - 124 * (1.0 - go) - tug, -94 - 22 * math.sin(math.pi * go) + tug * 0.35
        slack = 26 * (1.0 - clamp01(u / 0.06)) if u > 0 else 26
        line = [(self.TOP[0] + (x - self.TOP[0]) * v, self.TOP[1] + (y - self.TOP[1]) * v + slack * math.sin(math.pi * v)) for v in np.linspace(0.0, 1.0, 16)]
        stroke(frame, line, 2.4, ((1.0, 0), (0.62, 5)), alpha)
        hook(frame, x, y, 56, 0.5 * (1.0 - go) - 0.06 * clamp01(u / 0.07) * (u > 0), alpha, 1 if 0 < u < 0.12 else 0)
        bulb(frame, x, y - 3, 9.0, alpha, math.sin(t * 40))
        for late in (0.06, 0.44):
            v = u - late
            if 0.0 < v < 0.34:
                run = clamp01(v / 0.1)
                end = (self.TOP[0] + (x - self.TOP[0]) * run, self.TOP[1] + (y - self.TOP[1]) * run)
                fade = 1.0 - clamp01((v - 0.2) / 0.14)
                current(frame, self.TOP, end, t, 21, 6.0, max(int(12 * run), 3), 2.0, alpha * fade, 3)
                if v > 0.1:
                    # Gli arriva addosso: si apre in rami giù per il corpo.
                    for n, (ex, ey) in enumerate(((18, -10), (-26, -34), (38, -46))):
                        current(frame, (x - 14, y + 52), (ex, ey), t, 31 + n, 8.0, 6, 1.8, alpha * fade, 1)
                    pop(frame, x - 14, y + 52, v - 0.1, 30, 56.0, 0.1)
        pop(frame, x - 28, y + 24, u, 26, 46.0, 0.1)

    @staticmethod
    def particles():
        return join(spray(9011, 14, -6, 56, (40, 130), (20, 110), HookLineHit.BITE, life=(0.2, 0.4)),
                    spray(9012, 20, 0, 40, (50, 170), (20, 130), HookLineHit.BITE + 0.16, life=(0.2, 0.45), size=(1, 2)),
                    spray(9013, 20, 0, 40, (50, 170), (20, 130), HookLineHit.BITE + 0.54, life=(0.2, 0.45), size=(1, 2)))


class HookLineAnswer(Hit):
    """Il filo che gli dà la scossa mentre è all'amo: una frustata di corrente corta, dalla spalla ai piedi."""

    PREVIEW = "lightning"
    SIZE = (240, 180)
    ORIGIN = (150, 152)
    BITE = 0.06
    SECONDS = 0.42
    FADE = 0.16

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        run = clamp01(t / self.BITE)
        spot = (-4, -58)
        start = (-130, -92)
        end = (start[0] + (spot[0] - start[0]) * run, start[1] + (spot[1] - start[1]) * run)
        current(frame, start, end, t, 41, 7.0, max(int(11 * run), 3), 2.4 * (1.0 - 0.4 * clamp01(u / 0.3)), alpha, 3)
        if u > 0.0:
            for n, (ex, ey) in enumerate(((20, -8), (-26, -20), (40, -50), (10, -100))):
                current(frame, spot, (ex, ey), t, 51 + n, 8.0, 6, 2.0 * (1.0 - 0.5 * clamp01(u / 0.3)), alpha, 1)
            sunburst(frame, spot[0], spot[1], 40 * (1.0 - 0.8 * clamp01(u / 0.16)), 9, 0.3, alpha, 0.5)
        pop(frame, spot[0], spot[1], u, 32, 60.0, 0.12)

    @staticmethod
    def particles():
        return spray(9021, 18, -4, 58, (60, 180), (10, 120), 0.06, life=(0.18, 0.36), size=(1, 2))


class BiggerFishHit(Hit):
    """Bigger Fish to Fry: i fili di corrente gli si piantano addosso uno dopo l'altro da tutte le parti; poi quattro bracci scuri dalla punta accesa si chiudono su di lui come una tagliola."""

    PREVIEW = "lightning"
    SIZE = (290, 220)
    ORIGIN = (145, 178)
    BITE = 0.12
    SECONDS = 1.4
    FADE = 0.26
    BEATS = (0.12, 0.24, 0.36, 0.62)
    FROM = ((-112, -92), (112, -104), (-112, -20), (112, -30))
    ONTO = ((-12, -64), (16, -72), (-14, -40), (16, -36))
    ARMS = ((-1, -1), (1, -1), (-1, 1), (1, 1))
    SNAP = 0.62

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        for n, (a, b) in enumerate(zip(self.FROM, self.ONTO)):
            v = t - 0.12 * n
            if v <= 0.0:
                continue
            run = clamp01(v / self.BITE)
            end = (a[0] + (b[0] - a[0]) * run, a[1] + (b[1] - a[1]) * run)
            fade = 1.0 - clamp01((u - self.SNAP) / 0.12)
            current(frame, a, end, t, 61 + n, 7.0, max(int(12 * run), 3), 2.6 if v - self.BITE < 0.1 else 1.7, alpha * fade, 2)
            pop(frame, b[0], b[1], v - self.BITE, 26, 44.0, 0.1)
        out = ease_out(clamp01((u - 0.38) / 0.12))
        if out <= 0.0:
            return
        shut = clamp01((u - 0.52) / (self.SNAP - 0.52)) ** 2
        w = u - self.SNAP
        bounce = 8 * math.sin(math.pi * clamp01(w / 0.1)) * (w > 0)
        if w > 0.0:
            sunburst(frame, 0, CHEST, 64 * (1.0 - 0.75 * clamp01(w / 0.18)), 12, 0.2, alpha * (1.0 - clamp01((w - 0.1) / 0.1)), 0.5)
        tips = []
        for n, (sx, sy) in enumerate(self.ARMS):
            gapx, gapy = 48 - 35 * shut + bounce, 40 - 27 * shut + bounce * 0.7
            x, y = sx * gapx, CHEST + sy * gapy
            inward = math.atan2(-sy * 30, -sx * 34) - sx * sy * 0.35 * (1.0 - shut)
            tips.append((x, y))
            claw(frame, x, y, inward, 50 * out, 10.5, -sx * sy, alpha, 2 if 0 < w < 0.14 else 0)
        if w < 0.34:
            fade = alpha * (1.0 - clamp01((w - 0.2) / 0.14))
            for n, (p, q) in enumerate(((0, 1), (1, 3), (3, 2), (2, 0))):
                current(frame, tips[p], tips[q], t, 81 + n, 7.0, 5, 1.9, fade, 0)
        pop(frame, 0, CHEST, w, 34, 70.0, 0.1)

    @staticmethod
    def particles():
        return join(*[spray(9031 + n, 7, x, -y, (40, 120), (10, 90), 0.12 + 0.12 * n, life=(0.18, 0.36)) for n, (x, y) in enumerate(BiggerFishHit.ONTO)],
                    spray(9039, 30, 0, 52, (70, 210), (10, 150), BiggerFishHit.BITE + BiggerFishHit.SNAP, life=(0.25, 0.5), size=(1, 2, 2)))


# ---------------------------------------------------------------------------
# Il chitone nel duello
# ---------------------------------------------------------------------------

class ScratchTheSurfaceHit(Hit):
    """Scratch the Surface: una lingua grande quanto lui lo lecca dai piedi alla testa, e dove passa resta una striscia raschiata e lucida, con le scaglie che saltano."""

    PREVIEW = "metal"
    SIZE = (150, 190)
    ORIGIN = (74, 160)
    BITE = 0.12
    SECONDS = 1.2
    FADE = 0.26
    CLIMB = 0.34

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        climb = clamp01(u / self.CLIMB)
        climb = climb * climb * (3 - 2 * climb)
        top = -12 - 96 * climb
        x, y = frame.px, frame.py
        # La striscia raschiata: righe parallele in piedi, chiare e scure.
        if u > 0.0:
            mid = 2 + 4 * np.sin(y * 0.045 + 0.6)
            shine = -118 + 150 * clamp01((u - self.CLIMB) / 0.3)
            for n, (off, low, high) in enumerate(((-13, -14, 0.8), (-6, -5, 0.95), (1, -9, 1.0), (8, -3, 0.92), (15, -16, 0.78))):
                end = -100 * high
                there = (y >= max(top - 6, end)) & (y <= low)
                half = 2.7 * np.clip((low - y) / 9.0, 0.0, 1.0) ** 0.6 * np.clip((y - end) / 16.0, 0.0, 1.0) ** 0.6
                away = np.abs(x - mid - off - 0.7 * np.sin(y * 0.4 + n))
                frame.fill(there & (away <= half + 1.3), 0, MAIN, alpha)
                frame.fill(there & (away <= half), 5, MAIN, alpha)
                frame.fill(there & (away <= half * 0.5), 7, MAIN, alpha)
                if u > self.CLIMB:
                    frame.fill(there & (away <= half + 1.3) & (np.abs(y + 0.5 * x - shine) <= 6.0), 7, MAIN, alpha)
        # La lingua: esce dalla bocca del chitone, che gli sta ai piedi, e sale strisciando fino in cima.
        out = ease_out(clamp01(t / (self.BITE - 0.01)))
        back = ease_out(clamp01((u - self.CLIMB - 0.1) / 0.16))
        if back < 0.96 and out > 0.05:
            root = np.array([-24.0, -14.0])
            tip = np.array([4.0 + 3.0 * math.sin(top * 0.05), top + 4])
            points = []
            for v in np.linspace(0.0, 1.0, 22):
                p = root * (1 - v) ** 2 + np.array([8.0, -8.0 - 22 * climb]) * 2 * v * (1 - v) + tip * v * v
                q = root + (p - root) * out * (1.0 - back)
                points.append((float(q[0]) + 2.4 * math.sin(v * 9 - t * 26) * v * climb, float(q[1])))
            px, py = points[-1]
            curl = 11.0 * clamp01((u + 0.02) / 0.08) * (1.0 - back)
            for j in range(1, 9):
                b = math.pi * 0.1 - 0.42 * j
                points.append((px + curl * (math.cos(b) - math.cos(math.pi * 0.1)), py + curl * (math.sin(b) - math.sin(math.pi * 0.1))))
            tongue(frame, points, 9.0, alpha, 8.0, 0.2)
        pop(frame, 4, -10, u, 22, 40.0, 0.09)

    @staticmethod
    def particles():
        r = Rng(9111)
        out = Emitter()
        for n in range(34):
            v = n / 34
            out.add(GRIT, (3 + r.range(-12, 14), 10 + 84 * v, 4), (r.range(20, 150), r.range(40, 140), r.range(10, 80)), r.range(0.4, 0.7), r.pick([2, 3, 3, 4]), step=r.pick([3, 5, 6, 7]), delay=ScratchTheSurfaceHit.BITE + ScratchTheSurfaceHit.CLIMB * v, shadow=True)
        return out


class BallRollingHit(Hit):
    """Get the Ball Rolling: la ruota di piastre gli arriva addosso, gli gira contro facendo scintille, rimbalza e torna, ogni volta più in alto."""

    PREVIEW = "metal"
    SIZE = (270, 200)
    ORIGIN = (160, 170)
    BITE = 0.15
    SECONDS = 1.45
    FADE = 0.2
    BEATS = (0.17, 0.34, 0.51, 0.68, 0.85)
    R = 28.0

    def _place(self, u):
        """Dove sta la ruota: contro di lui a ogni colpo, e in mezzo un rimbalzo all'indietro."""
        base = lambda n: (-22.0 + 5.0 * n, -self.R - 9.0 * n)
        if u <= 0.0:
            go = clamp01(self.t / self.BITE) ** 1.3
            return -96 + (base(0)[0] + 96) * go, base(0)[1], 0
        n = min(int(u / 0.17), 5)
        v = clamp01((u - 0.17 * n) / 0.17)
        x, y = base(n)
        if n == 5:
            v = clamp01((u - 0.85) / 0.4)
            return x - 104 * v, y + (-self.R - y) * v ** 2 - 42 * math.sin(math.pi * v), n
        nx, ny = base(n + 1)
        hop = math.sin(math.pi * clamp01((v - 0.3) / 0.7))
        return x + (nx - x) * v - 30 * hop, y + (ny - y) * v - 8 * hop, n

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        x, y, n = self._place(u)
        turn = t * 17.0
        if u <= 0.0 or n == 5 and u > 0.95:
            side = -1 if u <= 0.0 else 1
            for off in (-20, -6, 9, 22):
                capsule(frame, x + side * (self.R + 4), y + off, x + side * (self.R + 40 - abs(off)), y + off, 1.8, 5, MAIN, alpha * (1.0 if u <= 0 else 1.0 - clamp01((u - 1.05) / 0.15)))
        wheel(frame, x, y, self.R, turn, alpha)
        if u > 0.0:
            v = u - 0.17 * n
            state = np.random.RandomState(int(t * 30) + 7)
            if v < 0.1:
                # Dove morde: un ventaglio di scintille che schizza via lungo il bordo.
                sx, sy = x + self.R * 1.08, y
                for k in range(12):
                    a = -math.pi / 2 + (k - 5.5) * 0.17 + (0.5 if n % 2 else 0.0)
                    far = state.uniform(26, 66) * (1.0 - 4.0 * v)
                    capsule(frame, sx, sy, sx + math.cos(a) * far, sy + math.sin(a) * far, 1.7, 5, WARM, alpha)
                    capsule(frame, sx, sy, sx + math.cos(a) * far * 0.7, sy + math.sin(a) * far * 0.7, 0.9, 7, WARM, alpha)
            pop(frame, x + self.R, y, v, 28 + 2 * n, 48.0, 0.09)

    @staticmethod
    def particles():
        return join(*[spray(9121 + n, 13, 10 + 4 * n, 31 + 9 * n, (40, 130), (40, 170), BallRollingHit.BITE + 0.17 * n, ramp=WARM, steps=(5, 6, 7), side=20.0, life=(0.25, 0.5), size=(1, 2)) for n in range(6)],
                    spray(9129, 14, 20, 60, (40, 130), (20, 110), BallRollingHit.BITE + 0.85, kind=GRIT, steps=(5, 6, 7), side=40.0, life=(0.35, 0.6), size=(2, 3)))


# ---------------------------------------------------------------------------
# Le tabelle per il forno
# ---------------------------------------------------------------------------

NINE_SHEETS = (_parts("tossed_child", TossedChild, False) | _parts("family_ties", FamilyTies) | _parts("chip_off_the_old_block", ChipOff)
               | _parts("wing_crossing", WingCrossing, False) | {"fly_by_night": FlyByNight, "perfect_storm": PerfectStorm}
               | {"wire_shock": WireShock} | _parts("hook_line_and_sinker", HookLine, False) | _parts("bigger_fish_to_fry", BiggerFish, False)
               | {"rasp_lick": RaspLick, "scratch_the_surface": ScratchTheSurface, "get_the_ball_rolling": BallRolling})
NINE_VOLUMES = {
    "tossed_child3d": TossedChild3D, "family_ties3d": FamilyTies3D, "chip_off_the_old_block3d": ChipOff3D,
    "wing_crossing3d": WingCrossing3D, "fly_by_night3d": FlyByNight3D,
    "perfect_storm3d": span_volume("PerfectStorm3D", "Perfect Storm: l'onda che corre via lungo la scia.", "perfect_storm", PerfectStorm.RADIUS, 0.0, 9.0, perfect_storm_bits),
    "wire_shock3d": span_volume("WireShock3D", "Scossa: la corrente all'altezza del petto, lungo il filo.", "wire_shock", WireShock.RADIUS, 11.0, 4.0, wire_shock_bits, (0.5, 2.0, 0.0, 0.2)),
    "hook_line_and_sinker3d": HookLine3D, "bigger_fish_to_fry3d": BiggerFish3D,
    "rasp_lick3d": span_volume("RaspLick3D", "Leccata: la lingua a mezz'aria, lunga quanto il colpo.", "rasp_lick", RaspLick.RADIUS, 11.0, 6.0, rasp_lick_bits),
    "scratch_the_surface3d": ScratchTheSurface3D, "get_the_ball_rolling3d": BallRolling3D,
}
NINE_LINKS = {"signatures/%s" % name: name for name in ("family_ties", "chip_off_the_old_block", "fly_by_night", "perfect_storm", "hook_line_and_sinker", "bigger_fish_to_fry", "scratch_the_surface", "get_the_ball_rolling")}
NINE_EXTRA_LIBRARY = ["tossed_child", "wing_crossing", "wire_shock", "rasp_lick"]
NINE_HITS = {
    "signatures/family_ties": ("family_ties_hit", FamilyTiesHit, "TRIP"),
    "signatures/chip_off_the_old_block": ("chip_off_the_old_block_hit", ChipOffHit, "SHOCK"),
    "signatures/fly_by_night": ("fly_by_night_hit", FlyByNightHit, "TWIST"),
    "signatures/perfect_storm": ("perfect_storm_hit", PerfectStormHit, "TWIST"),
    "signatures/hook_line_and_sinker": ("hook_line_and_sinker_hit", HookLineHit, "PULL"),
    "signatures/bigger_fish_to_fry": ("bigger_fish_to_fry_hit", BiggerFishHit, "SQUEEZE"),
    "signatures/scratch_the_surface": ("scratch_the_surface_hit", ScratchTheSurfaceHit, "PUSH"),
    "signatures/get_the_ball_rolling": ("get_the_ball_rolling_hit", BallRollingHit, "PRESS"),
}
NINE_MOMENTS = {"answer_sheet": {"signatures/hook_line_and_sinker": ("hook_line_and_sinker_answer", HookLineAnswer, None)}}
