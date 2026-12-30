"""I disegni del grillo lottatore, della canocchia, del casuario e del diavolo spinoso (tools/line_data.py), per il forno.

Stesse regole di tools/vfx_new_lines.py, che in fondo prende le tabelle di qui: niente di
gigante nella partita, ogni cosa in proporzione ai mostri; poi i colpi del duello, in scala
col boss. Bolle addosso, sassi, segni di sfida, spine e testa finta li disegna tools/sign_sprites.py.
"""

import math

import numpy as np

from vfx_core import *  # noqa: F401,F403 - gli strumenti di disegno
from vfx_duel import CHEST, Hit, clamp01, gash, join, oval, pop, spray
from vfx_group_five import _parts, blaze
from vfx_group_four import dashes, stroke
from vfx_group_seven import fang
from vfx_group_one import facet, splash
from vfx_group_three import boulder
from vfx_line_volumes import burst, cone_point, dust_ring, fan, grit_up, part
from vfx_lines import Effect, capsule, star
from vfx_moves import ground_lines
from vfx_volume import Emitter, around


# ---------------------------------------------------------------------------
# Pezzi
# ---------------------------------------------------------------------------

def sunburst(frame, x, y, size, points, turn=0.0, alpha=1.0, deep=0.5, bands=((1.0, 2), (0.8, 4), (0.56, 7)), squash=1.0, ramp=MAIN):
    """La stella della botta: una sagoma sola a punte dritte, scura sull'orlo e chiara in mezzo."""
    if size < 1.5:
        return
    dist, a = frame.polar(x, y, squash)
    tooth = np.abs(np.mod((a - turn) * points / math.tau, 1.0) - 0.5) * 2.0
    edge = size * (1.0 - deep + deep * tooth)
    for share, step in bands:
        frame.fill(dist <= edge * share, step, ramp, alpha)


def fist(frame, x, y, size, a, alpha=1.0, arm=1.7):
    """La clava della canocchia: un guantone rosso da pugile, col pollice e il polsino, in cima al braccio a segmenti; (x, y) = le nocche, rivolte verso a."""
    ca, sa = math.cos(a), math.sin(a)
    at = lambda u, v: (x - ca * size * u - sa * size * v, y - sa * size * u + ca * size * v)
    # Il braccio, d'acqua: due segmenti di guscio.
    for u0, u1, half in ((2.2 + arm * 0.45, 2.2 + arm, 0.3), (1.9, 2.2 + arm * 0.5, 0.42)):
        for grow, step in ((1.0, 1), (0.7, 3)):
            capsule(frame, *at(u0, 0.0), *at(u1, 0.12), size * half * grow + 0.2, step, MAIN, alpha)
        capsule(frame, *at(u0, -half * 0.36), *at(u1, 0.12 - half * 0.36), size * half * 0.24, 6, MAIN, alpha)
    # Il guantone: alto davanti, stretto al polso.
    body = ((0.78, -0.34, 0.76), (0.82, 0.3, 0.74), (1.42, -0.04, 0.68))
    for u, v, r in body:
        frame.disc(*at(u, v), size * r + 1.0, 0, WARM, alpha)
    for u, v, r in body:
        frame.disc(*at(u, v), size * r, 2, WARM, alpha)
    for u, v, r in body:
        frame.disc(*at(u - 0.03, v - 0.12), size * r * 0.84, 3, WARM, alpha)
    frame.disc(*at(0.74, -0.42), size * 0.46, 4, WARM, alpha)
    capsule(frame, *at(0.66, -0.66), *at(1.0, -0.74), size * 0.12, 7, WARM, alpha)
    # Il pollice, sotto, e la piega che lo stacca.
    for grow, step in ((1.0, 0), (0.72, 3)):
        capsule(frame, *at(1.35, 0.56), *at(0.72, 0.5), size * 0.36 * grow, step, WARM, alpha)
    capsule(frame, *at(1.2, 0.42), *at(0.78, 0.36), size * 0.09, 4, WARM, alpha)
    # Il polsino.
    for grow, step in ((1.0, 0), (0.7, 6)):
        capsule(frame, *at(2.0, -0.42), *at(2.0, 0.42), size * 0.24 * grow + 0.2, step, GREY, alpha)


def bubble(frame, x, y, r, alpha=1.0, full=0.35, wob=0.0):
    """Una bolla: l'orlo chiaro, dentro quasi niente, il riflesso in alto a sinistra."""
    if r < 1.2:
        return
    rx, ry = r * (1.0 + wob), r * (1.0 - wob)
    d = np.hypot((frame.px - x) / rx, (frame.py - y) / ry)
    frame.fill(d <= 1.0 + 1.0 / r, 2, MAIN, alpha)
    frame.fill(d <= 1.0, 3, MAIN, alpha)
    frame.fill((d <= 0.98) & (d >= 1.0 - max(1.5, r * 0.13) / r), 6, MAIN, alpha)
    low = np.hypot((frame.px - x + r * 0.16) / rx, (frame.py - y + r * 0.2) / ry)
    frame.fill((d <= 0.8) & (low >= 0.74), 4, MAIN, alpha)
    a = np.arctan2(frame.py - y, frame.px - x)
    frame.fill((d <= 0.78) & (d >= 0.78 - max(1.4, r * 0.16) / r) & (np.abs(a + 2.3) < 0.55), 7, MAIN, alpha)
    frame.disc(x + r * 0.32, y + r * 0.34, max(r * 0.09, 0.6), 7, MAIN, alpha)


def burst_bubble(frame, x, y, r, u, alpha=1.0, seconds=0.3, points=9):
    """La bolla che scoppia: uno schizzo a creste che si svuota dal mezzo, e l'orlo rotto in spicchi curvi che volano in fuori."""
    if u < 0.0 or u >= seconds:
        return
    k = u / seconds
    grown = ease_out(clamp01(k * 3.0))
    splash(frame, x, y, r * (0.9 + 0.85 * grown), r * 1.7 + points, points, clamp01((k - 0.12) / 0.7) * 0.96, r * 0.5 * k * k, 1.0, alpha * (1.0 - clamp01((k - 0.7) / 0.3)))
    if k < 0.3:
        frame.disc(x, y, r * 0.62 * (1.0 - k / 0.3), 7, MAIN, alpha)
    for n in range(points):
        t = math.tau * (n + 0.5) / points
        w = r * (1.2 + 0.95 * ease_out(k))
        frame.disc(x + math.cos(t) * w, y + math.sin(t) * w + r * 0.5 * k * k, max(r * 0.13, 1.0) * (1.0 - k), 6 if n % 2 else 7, MAIN, alpha)


def foot(frame, x, y, size, a, alpha=1.0):
    """Il piede del casuario che calcia: tre dita a raggiera con l'unghia lunga, e la gamba dietro. (x, y) = la pianta, le dita verso a."""
    ca, sa = math.cos(a), math.sin(a)
    at = lambda u, v: (x + ca * size * u - sa * size * v, y + sa * size * u + ca * size * v)
    for grow, step in ((1.0, 1), (0.66, 3)):
        for k in range(8):
            u, v = k / 8, (k + 1) / 8
            capsule(frame, *at(-0.1 - 1.8 * u, 0.12 * u), *at(-0.1 - 1.8 * v, 0.12 * v), size * (0.26 + 0.42 * v ** 2.2) * grow, step, MAIN, alpha)
        frame.disc(*at(0.0, 0.0), size * 0.42 * grow + 0.3, step + (1 if step == 3 else 0), MAIN, alpha)
    for n, way in ((0, -0.6), (2, 0.6), (1, 0.0)):
        knuckle = at(0.72 * math.cos(way), 0.72 * math.sin(way) * 1.2)
        tip = at(1.35 * math.cos(way * 0.75), 1.35 * math.sin(way * 0.75) * 1.15)
        for grow, step in ((1.0, 1), (0.62, 5)):
            capsule(frame, *at(0.1, 0.0), *knuckle, size * 0.22 * grow + 0.2, step, MAIN, alpha)
        nx, ny = -(tip[1] - knuckle[1]) * 0.42, (tip[0] - knuckle[0]) * 0.42
        frame.tri(knuckle[0] + nx, knuckle[1] + ny, knuckle[0] - nx, knuckle[1] - ny, *tip, 1, MAIN, alpha)
        frame.tri(knuckle[0] + nx * 0.6, knuckle[1] + ny * 0.6, knuckle[0] - nx * 0.6, knuckle[1] - ny * 0.6, knuckle[0] + (tip[0] - knuckle[0]) * 0.94, knuckle[1] + (tip[1] - knuckle[1]) * 0.94, 7, MAIN, alpha)


def thorn(frame, x, y, a, long, base, alpha=1.0, curve=0.3, side=1):
    """Una spina: un cono d'osso appena ricurvo, con la punta in (x, y) rivolta verso a; in fondo si scurisce, e la buccia verde da cui si e' staccata e' un anello sottile."""
    ca, sa = math.cos(a), math.sin(a)
    rows = max(int(long * 0.5), 12)
    edge = 1.6 if long > 40 else 1.1
    spots = []
    for k in range(rows + 1):
        u = k / rows
        bend = side * curve * long * u * u
        # La normale segue la curva, se no il cono si schiaccia.
        turn = math.atan2(ca * 2 * side * curve * u - sa, -ca - sa * 2 * side * curve * u)
        spots.append((x - ca * long * u - sa * bend, y - sa * long * u + ca * bend, 0.5 * base * (0.04 + 0.96 * u ** 0.85), -math.sin(turn) * side, math.cos(turn) * side))
    across = lambda spot, v, more=0.0: (spot[0] + spot[3] * (spot[2] + more) * v, spot[1] + spot[4] * (spot[2] + more) * v)

    def band(k, v0, v1, step, ramp, more=0.0):
        p, q = spots[k], spots[k + 1]
        frame.tri(*across(p, v0, more), *across(p, v1, more), *across(q, v0, more), step, ramp, alpha)
        frame.tri(*across(p, v1, more), *across(q, v0, more), *across(q, v1, more), step, ramp, alpha)
    # Il contorno, col fondo tagliato netto.
    for k in range(rows):
        band(k, -1.0, 1.0, 0, MAIN, edge)
    last = spots[-1]
    capsule(frame, *across(last, -0.95), *across(last, 0.95), edge, 0, MAIN, alpha)
    for k in range(rows):
        u = k / rows
        green = u > 0.86
        dark = 1 if u > 0.6 else 0
        for v0, v1, step in ((-1.0, -0.2, 5), (-0.2, 0.45, 7), (0.45, 1.0, 6)):
            band(k, v0, v1, step - 2 if green else step - dark, MAIN if green else GREY)


def turf(frame, x, y, wide, tall, lean, alpha=1.0, seed=0):
    """Un lastrone di terra ribaltato: spesso, storto, la cima spezzata, gli strati a righe e il fianco in ombra."""
    if tall < 3.0:
        return
    c, s = math.cos(lean), math.sin(lean)
    put = lambda px, py: (x + px * c - py * s, y + px * s + py * c)
    r = np.random.RandomState(seed)
    top = [(-wide, -tall * r.uniform(0.72, 0.85)), (-wide * 0.35, -tall), (wide * 0.2, -tall * r.uniform(0.84, 0.92)), (wide * 0.62, -tall * r.uniform(0.92, 1.0)), (wide, -tall * r.uniform(0.66, 0.8))]
    ring = [(-wide * 0.9, 2.0)] + top + [(wide * 0.94, 2.0)]
    facet(frame, [put(px * (1 + 1.6 / wide), py * (1 + 1.4 / tall)) for px, py in ring], 0, MAIN, alpha)
    facet(frame, [put(*p) for p in ring], 3, MAIN, alpha)
    # Il fianco in ombra, la fascia chiara in cima, gli strati.
    facet(frame, [put(wide * 0.5, 2.0), put(*top[3]), put(*top[4]), put(wide * 0.94, 2.0)], 2, MAIN, alpha)
    for (ax, ay), (bx, by) in zip(top[:3], top[1:4]):
        facet(frame, [put(ax, ay), put(bx, by), put(bx, by + tall * 0.2), put(ax, ay + tall * 0.2)], 5, MAIN, alpha)
        capsule(frame, *put(ax, ay), *put(bx, by), 0.8, 6, MAIN, alpha)
    for n, share in enumerate((0.3, 0.52, 0.7)):
        capsule(frame, *put(-wide * 0.86, -tall * share), *put(wide * (0.1 + 0.3 * (n % 2)), -tall * (share - 0.04)), 0.7, 1 if n == 1 else 4, MAIN, alpha)


def flower(frame, x, y, size, open_, alpha=1.0, turn=0.0):
    """Il fiore della testa finta: petali bianchi a punta attorno al cuore giallo. open_ = 0 (bocciolo) - 1 (tondo aperto)."""
    if size < 2.0:
        return
    spread = 0.35 + (math.pi - 0.35) * open_
    for ring, (far, count, step) in enumerate(((1.0, 11, 6), (0.74, 9, 7))):
        for n in sorted(range(count), key=lambda j: -abs(j - (count - 1) / 2)):
            s = (n - (count - 1) / 2) / (count / 2)
            a = -math.pi / 2 + turn + spread * s
            long = size * far
            wide = size * (0.2 + 0.13 * (1.0 - open_))
            ca, sa = math.cos(a), math.sin(a)
            mx, my = x + ca * long * 0.6, y + sa * long * 0.6
            tip = (x + ca * long, y + sa * long)
            for grow, tone in ((1.0, 3), (0.76, step)):
                nx, ny = -sa * wide * grow, ca * wide * grow
                frame.tri(x, y, mx + nx, my + ny, mx - nx, my - ny, tone, GREY, alpha)
                frame.tri(mx + nx, my + ny, mx - nx, my - ny, x + (tip[0] - x) * (0.9 + 0.1 * grow), y + (tip[1] - y) * (0.9 + 0.1 * grow), tone, GREY, alpha)
    if open_ > 0.4:
        frame.disc(x, y, size * 0.3 * open_ + 0.8, 3, WARM, alpha)
        frame.disc(x, y, size * 0.3 * open_, 5, WARM, alpha)
        for n in range(6):
            frame.disc(x + math.cos(n * 1.05) * size * 0.17, y + math.sin(n * 1.05) * size * 0.17, max(size * 0.05, 0.5), 7, WARM, alpha)
    else:
        for grow, step in ((1.0, 1), (0.7, 4)):
            frame.disc(x, y + size * 0.05, size * 0.3 * grow, step, MAIN, alpha)


def spiny(frame, points, half, long, alpha=1.0, count=9):
    """La coda del diavolo: un corpo verde che si assottiglia lungo i punti, con le spine chiare da tutti e due i lati e una in punta."""
    many = len(points) - 1
    marks = [int(round(many * (n + 0.6) / count)) for n in range(count)]
    for m in marks:
        k = min(max(m, 1), many)
        u = k / many
        (ax, ay), (bx, by) = points[k - 1], points[k]
        far = math.hypot(bx - ax, by - ay) or 1.0
        tx, ty = (bx - ax) / far, (by - ay) / far
        for side in (-1, 1):
            r = half * (1.0 - 0.55 * u)
            a = math.atan2(tx * side, -ty * side)
            a += -side * 0.5
            fang(frame, bx + math.cos(a) * (r + long), by + math.sin(a) * (r + long), a, long * 1.35, half * 0.34, alpha, 1, 0.0)
    for grow, step in ((1.0, 1), (0.8, 3), (0.42, 5)):
        for k in range(many):
            r = half * (1.0 - 0.55 * k / many) * grow
            capsule(frame, *points[k], *points[k + 1], max(r, 0.6), step, MAIN, alpha)
    (ax, ay), (bx, by) = points[-2], points[-1]
    a = math.atan2(by - ay, bx - ax)
    fang(frame, bx + math.cos(a) * long * 1.3, by + math.sin(a) * long * 1.3, a, long * 1.7, half * 0.42, alpha, 1, 0.0)


def bow_of(cx, cy, r, start, sweep, count=16):
    """I punti di un arco."""
    return [(cx + math.cos(start + sweep * k / (count - 1)) * r, cy + math.sin(start + sweep * k / (count - 1)) * r) for k in range(count)]


def song(frame, cx, cy, radius, half, thick, alpha=1.0, clock=0.0, squash=1.0, tongues=7, trail=2.4):
    """Un'onda di canto che va a destra: un arco di fuoco netto e tremolante davanti, un filo che la precede, e dietro le lingue che si lascia."""
    d, a = frame.polar(cx, cy, squash)
    here = np.abs(a) <= half
    ends = np.clip(np.cos(np.clip(a / half, -1.0, 1.0) * math.pi * 0.5), 0.0, 1.0) ** 0.6
    front = radius + thick * 0.16 * np.sin(a / half * 13.0 + clock * 2.0) * ends
    along = (a + half) / (2.0 * half) * tongues
    lick = (1.0 - np.abs(np.mod(along + 0.12 * np.sin((radius - d) * 0.35 + clock), 1.0) - 0.5) * 2.0) ** 1.5
    tail = thick * (0.75 + trail * lick) * ends
    behind = front - d
    for share, step in ((1.0, 2), (0.76, 3), (0.54, 4), (0.36, 6)):
        frame.fill(here & (behind >= 0) & (behind <= tail * share), step, MAIN, alpha)
    frame.fill(here & (behind >= -thick * 0.12) & (behind <= thick * 0.3 * ends + 0.6), 7, MAIN, alpha)
    ahead = d - front
    gap = thick * 0.62
    frame.fill((np.abs(a) <= half * 0.82) & (np.abs(ahead - gap) <= max(thick * 0.09, 0.6) * ends + 0.2), 5, MAIN, alpha)


# ---------------------------------------------------------------------------
# Il grillo nella partita
# ---------------------------------------------------------------------------

class FlyingHeader(Effect):
    """Zuccata: una palla di fuoco cala ad arco, testa avanti, e la botta si apre in una stella a punte."""

    RADIUS = 0.7
    SIZE = (76, 64)
    ORIGIN = (44, 48)
    SECONDS = 0.36
    PREVIEW = "fire"

    def draw(self, frame):
        t = self.t
        go = clamp01(t / 0.08)
        gone = clamp01((t - 0.12) / 0.2)
        # La scia: l'arco della capocciata, che si richiude da dietro.
        way = bow_of(-4, -2, 32, math.pi * 1.02, math.pi * 0.52, 14)
        way = [(x, y * 0.85 + 4) for x, y in way]
        head, tail = max(int(13 * go), 1), int(13 * ease_out(gone))
        way = way[tail:head + 1]
        if len(way) > 1:
            for wide, step in ((6.5, 2), (4.4, 4), (2.0, 6)):
                for k, (a, b) in enumerate(zip(way, way[1:])):
                    capsule(frame, *a, *b, max(wide * (k + 1.5) / len(way), 0.5), step, MAIN, 1.0 - gone)
        if go < 1.0:
            x, y = way[-1]
            frame.disc(x, y, 6.5, 2); frame.disc(x, y, 5.2, 5); frame.disc(x + 1.5, y, 2.6, 7)
        if t > 0.07:
            k = clamp01((t - 0.07) / 0.05)
            sunburst(frame, 0, -13, 21 * (0.5 + 0.5 * k) * (1.0 - 0.75 * clamp01((t - 0.15) / 0.2)), 9, 0.2, 1.0 - clamp01((t - 0.22) / 0.12), 0.48)
            frame.glow(0, -13, 20, 0.5 * (1.0 - clamp01((t - 0.07) / 0.14)))


class FlyingHeader3D:
    """Zuccata: l'arco e la stella in piedi, le braci che saltano."""

    RADIUS = FlyingHeader.RADIUS
    GROUND = None
    BODY = "flying_header3d_body"

    @staticmethod
    def particles():
        out = Emitter()
        burst(out, Rng(8001), SPARK, 11, 12, (50, 150), (0.16, 0.36), delay=0.08)
        return out


class Ringside(Effect):
    """Ringside: un ring si accende attorno a dove è saltato: otto torce una dopo l'altra, due corde di fuoco a tenerle insieme, e in mezzo il rivale prende fuoco."""

    RADIUS = 3.0
    SIZE = (128, 124)
    ORIGIN = (64, 74)
    SECONDS = 1.0
    PREVIEW = "fire"
    POSTS = 8

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        gone = clamp01((t - 0.76) / 0.24)
        run = clamp01(t / 0.26)
        # Le corde a terra corrono da una torcia all'altra.
        for far, thick, step in ((0.97, 2.6, 2), (0.97, 1.2, 6), (0.86, 1.2, 4)):
            lines = []
            many = 72
            for k in range(int(many * run)):
                a, b = math.tau * k / many - 2.0, math.tau * (k + 1.2) / many - 2.0
                lines.append((math.cos(a) * reach * far, math.sin(a) * reach * far, math.cos(b) * reach * far, math.sin(b) * reach * far, step))
                if thick > 2.0:
                    lines.append((math.cos(a) * (reach * far + 1), math.sin(a) * (reach * far + 1), math.cos(b) * (reach * far + 1), math.sin(b) * (reach * far + 1), step))
            ground_lines(frame, lines, MAIN, 1.0 - gone)
        k = clamp01(t / 0.24)
        if k < 1.0:
            frame.ring(0, 0, 6 + 26 * ease_out(k), 4.0 * (1.0 - k) + 0.6, 6, MAIN, 1.0 - k ** 2)
        for n in sorted(range(self.POSTS), key=lambda j: math.sin(math.tau * j / self.POSTS - 2.0)):
            a = math.tau * n / self.POSTS - 2.0
            u = t - 0.26 * n / self.POSTS
            torch(frame, math.cos(a) * reach * 0.97, math.sin(a) * reach * 0.97 * GROUND, 0.66, u, 1.0 - gone, n)
        # Il rivale: una vampata sola, alta.
        if t < 0.7:
            left = 1.0 - clamp01((t - 0.3) / 0.4)
            for n, lean in ((1, -0.42), (2, 0.42), (0, 0.0)):
                blaze(frame, 8 * lean, 0, -math.pi / 2 + lean, (30 - 9 * abs(lean) / 0.42) * left * (0.6 + 0.4 * ease_out(clamp01(t / 0.1))), 6.0 * left, t * 2.4 + 0.3 * n, n, 1.0)
        pop(frame, 0, -8, t, 15, 30.0, 0.12)


def torch(frame, x, y, size, u, alpha=1.0, seed=0):
    """Una torcia del ring: il palo che salta su e la fiamma in cima. u = da quanto è accesa."""
    if u <= 0.0:
        return
    up = ease_out(clamp01(u / 0.1))
    tall = 13 * size * up
    capsule(frame, x, y, x, y - tall, 2.0 * size, 0, MAIN, alpha)
    capsule(frame, x - 0.4, y, x - 0.4, y - tall, 1.0 * size, 3, MAIN, alpha)
    if up > 0.6:
        beat = 1.0 + 0.16 * math.sin(u * 40 + seed) + 0.5 * (1.0 - clamp01((u - 0.08) / 0.2))
        blaze(frame, x, y - tall + 1, -math.pi / 2, 12 * size * beat, 3.8 * size, u * 2.6 + seed * 0.3, seed, alpha)


class RingPost(Effect):
    """Una torcia del ring di Ringside, da sola: il gioco ne mette otto in tondo."""

    RADIUS = 3.0
    SIZE = (24, 44)
    ORIGIN = (12, 38)
    SECONDS = 1.0
    PREVIEW = "fire"

    def draw(self, frame):
        torch(frame, 0, 0, 0.66, self.t + 0.02, 1.0 - clamp01((self.t - 0.8) / 0.2), 1)


class Ringside3D:
    """Ringside: le corde a terra, otto torce ognuna al suo posto, e in mezzo la vampata sul rivale."""

    RADIUS = Ringside.RADIUS
    GROUND = "ringside3d_ground"
    BODY = "ringside3d_body"
    SPOTS = [(math.cos(math.tau * n / 8 - 2.0) * 46.5, math.sin(math.tau * n / 8 - 2.0) * 46.5, 1.0, 0.032 * n, 0.0) for n in range(8)]
    LIGHT = (0.8, 1.2, 0.0, 0.5)

    @staticmethod
    def particles():
        r = Rng(8011)
        out = Emitter()
        for n in range(9):
            out.add(FIRE, (r.range(-6, 6), r.range(2, 8), r.range(-5, 5)), (r.range(-12, 12), r.range(30, 70), r.range(-10, 10)), r.range(0.25, 0.45), r.range(1.6, 2.8), delay=0.02 * n)
        burst(out, r, SPARK, 14, 10, (60, 170), (0.2, 0.45))
        return out


class MusicWaveOne(Effect):
    """Un pezzo dell'onda di Face the Music, rivolto a destra: un arco di fuoco che trema, le lingue dietro. Si ripete."""

    SIZE = (60, 66)
    ORIGIN = (42, 33)
    SECONDS = 0.15
    FPS = 20
    RADIUS = 1.0
    PREVIEW = "fire"

    def draw(self, frame):
        n = int(self.t * self.FPS + 0.5) % 3
        song(frame, -50, 0, 50, 0.52, 9, 1.0, n * 2.1, 1.0, 5, 1.6)
        frame.glow(-2, 0, 14, 0.25)


class FaceTheMusic(Effect):
    """Face the Music, il foglio piatto: tre onde di fuoco che si allargano a ventaglio, che tremano come una nota tenuta."""

    FLAT = True
    RADIUS = 8.0
    ANGLE = 90.0
    SIZE = (152, 200)
    ORIGIN = (8, 100)
    SECONDS = 0.62
    PREVIEW = "fire"

    def draw(self, frame):
        reach = self.RADIUS * PPU
        for wave in range(3):
            v = (self.t - 0.09 * wave) / 0.42
            if 0.0 < v < 1.0:
                r = 12 + (reach - 24) * ease_out(v)
                song(frame, 0, 0, r, math.radians(44), 8 * (1.0 - 0.4 * v), 1.0 - v ** 3, wave * 1.7 + self.t * 14, 1.0, 11, 1.8)


class FaceTheMusic3D:
    """Face the Music: due file di pezzi d'onda che avanzano affiancati e fanno un arco solo, con le braci dietro."""

    RADIUS = FaceTheMusic.RADIUS
    GROUND = None
    BODY = None
    FLIER = "face_the_music3d_one"
    FLIER_DRAG = 2.6
    FLIER_SHADOW = 12.0
    LIGHT = (0.7, 0.7, 0.05, 0.4)

    @staticmethod
    def fliers():
        r = Rng(8021)
        out = []
        for late, count, size in ((0.0, 6, (0.78, 0.78)), (0.14, 5, (0.66, 0.66))):
            out += fan(r, FaceTheMusic3D.RADIUS * PPU, 84.0, count, 0.5, FaceTheMusic3D.FLIER_DRAG, (14, 14), delay=(late, late), far=(0.93, 0.93), size=size)
        return out

    @staticmethod
    def particles():
        r = Rng(8022)
        out = Emitter()
        reach = FaceTheMusic3D.RADIUS * PPU
        for _ in range(30):
            dx, dz, _ = cone_point(r, 88.0, reach)
            push = r.range(130, 330)
            out.add(SPARK, (4, r.range(6, 22), 0), (dx * push, r.range(10, 80), dz * push), r.range(0.25, 0.5), 1, step=r.pick([5, 6, 7]), delay=r.range(0, 0.2))
        for _ in range(14):
            dx, dz, away = cone_point(r, 88.0, reach, 0.25)
            out.add(FIRE, (dx * away, 4, dz * away), (dx * 30, r.range(20, 50), dz * 30), r.range(0.25, 0.45), r.range(3, 5), delay=away / reach * 0.35)
        return out


# ---------------------------------------------------------------------------
# La canocchia nella partita
# ---------------------------------------------------------------------------

class SnapJab(Effect):
    """Gancio: la clava rossa entra di scatto, si pianta, e dove ha toccato l'acqua si apre in una bolla."""

    RADIUS = 0.6
    SIZE = (64, 48)
    ORIGIN = (34, 36)
    SECONDS = 0.3
    PREVIEW = "water"

    def draw(self, frame):
        t = self.t
        go = clamp01(t / 0.05) ** 0.7
        back = ease_out(clamp01((t - 0.09) / 0.1))
        if t < 0.17:
            fist(frame, -1 - 16 * (1.0 - go) - 14 * back, -13, 7.0, 0.0, 1.0 - clamp01((t - 0.12) / 0.05), 1.0)
        k = clamp01((t - 0.04) / 0.14)
        if 0.0 < k < 1.0:
            sunburst(frame, 5, -13, 15 * (1.0 - 0.7 * k), 7, 0.0, 1.0, 0.55, ((1.0, 3), (0.7, 7)))
        b = clamp01((t - 0.08) / 0.1)
        if b > 0.0:
            bubble(frame, 7, -14, 8.5 * ease_out(b) + 0.6 * math.sin(t * 60), 1.0 - clamp01((t - 0.24) / 0.06), wob=0.12 * math.sin(t * 50))


class SnapJab3D:
    """Gancio: clava e bolla in piedi, due schizzi."""

    RADIUS = SnapJab.RADIUS
    GROUND = None
    BODY = "snap_jab3d_body"

    @staticmethod
    def particles():
        r = Rng(8101)
        out = Emitter()
        for _ in range(7):
            out.add(SPARK, (4, 13, 0), (r.range(30, 110), r.range(-10, 70), r.sign() * r.range(10, 60)), r.range(0.14, 0.28), r.pick([1, 2]), step=r.pick([5, 6, 7]), delay=0.04)
        return out


class PunchDrunk(Effect):
    """Punch-Drunk: una clava grande come la testa del nemico arriva in piena faccia; poi tre bolle gli girano sopra come le stelle di chi è suonato."""

    RADIUS = 0.8
    SIZE = (100, 84)
    ORIGIN = (54, 64)
    SECONDS = 0.95
    PREVIEW = "water"

    def draw(self, frame):
        t = self.t
        go = clamp01(t / 0.07) ** 1.6
        back = ease_out(clamp01((t - 0.2) / 0.14))
        gone = clamp01((t - 0.76) / 0.19)
        hit = clamp01((t - 0.06) / 0.05)
        if t > 0.06:
            sunburst(frame, 5, -15, 27 * hit * (1.0 - 0.8 * clamp01((t - 0.16) / 0.2)), 11, 0.1, 1.0 - clamp01((t - 0.26) / 0.1), 0.45)
        if t < 0.34:
            fist(frame, 3 - 34 * (1.0 - go) - 26 * back, -15, 11.5, 0.0, 1.0 - clamp01((t - 0.24) / 0.1), 1.3)
        # Le tre bolle: salgono dalla botta e poi girano in tondo sopra la testa.
        v = clamp01((t - 0.12) / 0.2)
        if v > 0.0:
            spin = t * 7.5
            for n in sorted(range(3), key=lambda j: math.sin(spin + math.tau * j / 3)):
                a = spin + math.tau * n / 3
                x = 4 + math.cos(a) * 20 * ease_out(v)
                y = -15 - 23 * ease_out(v) + math.sin(a) * 6 * v
                bubble(frame, x, y, (5.6 + 0.9 * math.sin(a)) * (0.4 + 0.6 * v), 1.0 - gone, wob=0.1 * math.sin(t * 30 + n))
        frame.glow(4, -15, 26, 0.5 * (1.0 - clamp01((t - 0.06) / 0.14)) * (t > 0.06))


class PunchDrunk3D:
    """Punch-Drunk: la clava e le bolle in piedi, un cerchio di schizzi."""

    RADIUS = PunchDrunk.RADIUS
    GROUND = None
    BODY = "punch_drunk3d_body"

    @staticmethod
    def particles():
        r = Rng(8111)
        out = Emitter()
        for _ in range(18):
            out.add(SPARK, (6, 15, 0), (r.range(20, 170), r.range(-20, 110), r.sign() * r.range(10, 90)), r.range(0.2, 0.42), r.pick([1, 2]), step=r.pick([5, 6, 7]), delay=0.07)
        return out


class BurstYourBubble(Effect):
    """Burst Your Bubble: la bolla si gonfia fino a prendere tutto il nemico, trema, e scoppia in spicchi."""

    RADIUS = 1.2
    SIZE = (92, 88)
    ORIGIN = (46, 60)
    SECONDS = 0.5
    PREVIEW = "water"
    POP = 0.12

    def draw(self, frame):
        t = self.t
        y = -14
        if t < self.POP:
            k = clamp01(t / self.POP)
            bubble(frame, 0, y, 9 + 8 * ease_out(k), 1.0, wob=0.1 * math.sin(t * 90))
            return
        u = t - self.POP
        burst_bubble(frame, 0, y, 17, u, 1.0, 0.36, 10)
        k = clamp01(u / 0.3)
        frame.ring(0, 0, 6 + 14 * ease_out(k), 3.0 * (1.0 - k) + 0.5, 5, MAIN, 1.0 - k ** 2)
        frame.glow(0, y, 30, 0.6 * (1.0 - clamp01(u / 0.16)))


class BurstYourBubble3D:
    """Burst Your Bubble: la bolla in piedi, il cerchio a terra, gli schizzi che ricadono."""

    RADIUS = BurstYourBubble.RADIUS
    GROUND = "burst_your_bubble3d_ground"
    BODY = "burst_your_bubble3d_body"

    @staticmethod
    def particles():
        r = Rng(8121)
        out = Emitter()
        for _ in range(20):
            a, push = around(r), r.range(50, 130)
            out.add(SPARK, (math.cos(a) * 9, 14, math.sin(a) * 9), (math.cos(a) * push, r.range(20, 130), math.sin(a) * push), r.range(0.25, 0.5), r.pick([1, 2, 2]), step=r.pick([5, 6, 7]), delay=BurstYourBubble.POP)
        return out


class BubblePop(Effect):
    """Una bolla che scoppia da sola: l'orlo si rompe e una stellina bagnata."""

    RADIUS = 0.6
    SIZE = (44, 44)
    ORIGIN = (22, 34)
    SECONDS = 0.28
    PREVIEW = "water"

    def draw(self, frame):
        t = self.t
        if t < 0.03:
            bubble(frame, 0, -13, 8.0)
        else:
            burst_bubble(frame, 0, -13, 8.0, t - 0.03, 1.0, 0.24, 8)


class BubblePop3D:
    """La bolla che scoppia: in piedi, qualche goccia."""

    RADIUS = BubblePop.RADIUS
    GROUND = None
    BODY = "bubble_pop3d_body"

    @staticmethod
    def particles():
        out = Emitter()
        burst(out, Rng(8131), SPARK, 7, 13, (30, 90), (0.18, 0.32), delay=0.03, step=6)
        return out


# ---------------------------------------------------------------------------
# Il casuario nella partita
# ---------------------------------------------------------------------------

class StoneKick(Effect):
    """Pedata: il piede a tre dita entra dal basso e spazza in avanti; zolle e polvere partono davanti."""

    RADIUS = 0.8
    SIZE = (84, 66)
    ORIGIN = (40, 50)
    SECONDS = 0.42
    PREVIEW = "earth"

    def draw(self, frame):
        t = self.t
        go = ease_out(clamp01(t / 0.12))
        gone = clamp01((t - 0.2) / 0.2)
        # La spazzata: una mezzaluna larga dal basso in avanti.
        swing = lambda u: math.radians(125 - 150 * u)
        cx, cy, far = -8, -24, 25
        points = [(cx + math.cos(swing(u)) * far, cy + math.sin(swing(u)) * far * 0.92) for u in np.linspace(clamp01(gone * 1.1), max(go, 0.02), 14)]
        for wide, step in ((7.0, 2), (4.6, 4), (1.8, 6)):
            for k, (a, b) in enumerate(zip(points, points[1:])):
                capsule(frame, *a, *b, max(wide * (k + 1) / len(points), 0.5), step, MAIN, 1.0 - gone)
        a = swing(go)
        foot(frame, cx + math.cos(a) * (far - 5), cy + math.sin(a) * (far - 5) * 0.92, 11.0, a + 0.12, 1.0 - clamp01((t - 0.22) / 0.12))
        if t > 0.08:
            pop(frame, 15, -14, t - 0.09, 15, 22.0, 0.1)
            for n in range(5):
                v = clamp01((t - 0.09) / 0.32)
                boulder(frame, 12 + (12 + 5 * n) * ease_out(v), -8 - (10 + 6 * ((n * 2) % 5)) * math.sin(math.pi * min(v * 1.1, 1.0)) + 8 * v, 3.4 - 0.4 * (n % 3), 80 + n, MAIN, 0, 1.0 - v ** 3)


class StoneKick3D:
    """Pedata: il piede in piedi, le zolle che schizzano in avanti."""

    RADIUS = StoneKick.RADIUS
    GROUND = None
    BODY = "stone_kick3d_body"

    @staticmethod
    def particles():
        r = Rng(8201)
        out = Emitter()
        for _ in range(12):
            out.add(GRIT, (r.range(-4, 10), 3, r.range(-4, 4)), (r.range(40, 170), r.range(40, 130), r.sign() * r.range(0, 60)), r.range(0.3, 0.55), r.pick([1, 2]), step=r.pick([3, 4, 5]), delay=0.06, shadow=True)
        for _ in range(6):
            out.add(DUST, (r.range(-8, 8), 3, r.range(-4, 4)), (r.range(10, 60), r.range(6, 18), r.range(-20, 20)), r.range(0.3, 0.5), r.range(2.5, 4), GREY, delay=0.05)
        return out


class BreakNewGround(Effect):
    """Break New Ground: un solco dritto si apre nella terra, scuro in mezzo, con le due sponde di zolle rivoltate che si alzano dietro l'aratro."""

    RADIUS = 9.0
    WIDTH = 1.8
    SIZE = (int(RADIUS * PPU) + 40, 52)
    ORIGIN = (14, 26)
    SECONDS = 1.05
    RUN = 0.4
    FLAT = True
    PREVIEW = "earth"

    def draw(self, frame):
        t = self.t
        length = self.RADIUS * PPU
        head = length * clamp01(t / self.RUN)
        gone = clamp01((t - 0.7) / 0.35)
        x, y = frame.px, frame.py
        inside = (x >= -2) & (x <= head)
        wide = 7.5 * np.clip((head - x) / 16.0, 0.0, 1.0) ** 0.5 * np.clip((x + 6) / 14.0, 0.3, 1.0)
        rough = 1.3 * np.sin(x * 0.55) + 0.9 * np.sin(x * 1.3 + 2)
        frame.fill(inside & (np.abs(y) <= wide + 4.6 + rough), 2, MAIN, 1.0 - gone)
        frame.fill(inside & (np.abs(y) <= wide + 3.0 + rough), 4, MAIN, 1.0 - gone)
        frame.fill(inside & (np.abs(y) <= wide + 1.2), 6, MAIN, 1.0 - gone)
        frame.fill(inside & (np.abs(y) <= wide), 1, MAIN, 1.0 - gone)
        frame.fill(inside & (np.abs(y) <= wide * 0.55), 0, MAIN, 1.0 - gone)
        # Il fondo smosso: grumi sparsi, mai una riga che lo farebbe sembrare una strada.
        for n in range(22):
            at = 5 + 6.4 * n
            if at < head - 8:
                frame.disc(at, (n * 5 % 7 - 3) * 1.1, 1.5 + (n * 3 % 4) * 0.4, 2 + n % 2, MAIN, 1.0 - gone)
        # Le zolle rivoltate, una per parte ogni tanto.
        for n in range(30):
            at = 4 + 4.7 * n
            v = clamp01((head - at) / 26.0)
            if v <= 0.0:
                continue
            side = -1 if n % 2 else 1
            boulder(frame, at - 3 * v, side * (7 + (3 + n * 5 % 4) * ease_out(v)), 3.4 + (n * 7 % 4) * 0.9, 60 + n, MAIN, 0, 1.0 - gone)
        if t < self.RUN + 0.06:
            # La punta dell'aratro.
            lit = 1.0 - clamp01((t - self.RUN) / 0.06)
            frame.tri(head - 12, -9, head - 12, 9, head + 8, 0, 1, MAIN, lit)
            frame.tri(head - 11, -7, head - 11, 0, head + 6, 0, 6, MAIN, lit)
            frame.tri(head - 11, 7, head - 11, 0, head + 6, 0, 4, MAIN, lit)


class BreakNewGround3D:
    """Break New Ground: il solco a terra e, mentre l'aratro passa, due file di zolle che si ribaltano ai lati."""

    RADIUS = BreakNewGround.RADIUS
    GROUND = "break_new_ground"
    BODY = None

    @staticmethod
    def particles():
        r = Rng(8211)
        out = Emitter()
        length = BreakNewGround.RADIUS * PPU
        for n in range(44):
            x, side = r.range(4, length), r.sign()
            late = x / length * BreakNewGround.RUN
            out.add(GRIT, (x, 3, side * 5), (r.range(10, 60), r.range(70, 170), side * r.range(30, 110)), r.range(0.4, 0.7), r.pick([1, 2, 2, 3]), step=r.pick([3, 4, 5]), delay=late, shadow=n % 2 == 0)
            if n % 3 == 0:
                out.add(DUST, (x, 3, side * 8), (r.range(0, 20), r.range(8, 20), side * r.range(15, 40)), r.range(0.4, 0.7), r.range(3, 5), GREY, delay=late)
        return out


class NoStoneUnturned(Effect):
    """No Stone Unturned: sassi grossi arrivano rotolando da ogni lato, si scontrano in mezzo e restano ammucchiati."""

    RADIUS = 1.4
    SIZE = (108, 92)
    ORIGIN = (54, 62)
    SECONDS = 0.75
    PREVIEW = "earth"
    CRASH = 0.12
    # Dove finiscono nel mucchio, da che parte arrivano, quanto sono grossi.
    HEAP = ((-10, 2, 200, 8.0), (11, 1, -20, 8.6), (0, 5, 80, 7.4), (-5, -8, 235, 7.2), (6, -9, -60, 7.6), (1, -18, -95, 6.6))

    def draw(self, frame):
        t = self.t
        gone = clamp01((t - 0.55) / 0.2)
        u = t - self.CRASH
        if u > 0.0:
            k = clamp01(u / 0.3)
            frame.ring(0, 0, 8 + (self.RADIUS * PPU - 6) * ease_out(k), 4.0 * (1.0 - k) + 0.6, 6, MAIN, 1.0 - k ** 2)
            sunburst(frame, 0, -8, 34 * (1.0 - 0.6 * clamp01(u / 0.2)), 11, 0.15, 1.0 - clamp01((u - 0.06) / 0.16), 0.5)
        for n, (x, y, way, size) in enumerate(sorted(self.HEAP, key=lambda one: one[1])):
            late = 0.012 * n
            come = clamp01((t - late) / (self.CRASH - late)) ** 1.5
            a = math.radians(way)
            far = 44 * (1.0 - come)
            hop = 5 * math.sin(math.pi * clamp01(u / 0.18)) * (1 + n % 2) if u > 0 else 0
            boulder(frame, x + math.cos(a) * far, y + math.sin(a) * far * 0.7 - hop, size, 90 + n + int(5 * (1.0 - come) * 3), MAIN, 0, 1.0 - gone)


class NoStoneUnturned3D:
    """No Stone Unturned: il mucchio in piedi, la botta a terra, schegge e polvere."""

    RADIUS = NoStoneUnturned.RADIUS
    GROUND = "no_stone_unturned3d_ground"
    BODY = "no_stone_unturned3d_body"

    @staticmethod
    def particles():
        r = Rng(8221)
        out = Emitter()
        grit_up(out, r, 20, 8, (70, 180), (0.35, 0.7), delay=NoStoneUnturned.CRASH)
        dust_ring(out, r, 14, 8, (40, 90), (0.35, 0.6), (3, 5), delay=NoStoneUnturned.CRASH)
        return out


# ---------------------------------------------------------------------------
# Il diavolo spinoso nella partita
# ---------------------------------------------------------------------------

class BackSpines(Effect):
    """Spine: tre aculei lunghi calano a ventaglio sullo stesso nemico, si piantano e vibrano."""

    RADIUS = 0.6
    SIZE = (64, 68)
    ORIGIN = (32, 54)
    SECONDS = 0.42
    PREVIEW = "nature"

    def draw(self, frame):
        t = self.t
        gone = clamp01((t - 0.28) / 0.14)
        for n, (x, lean) in enumerate(((-5, 0.55), (6, -0.5), (0, 0.04))):
            u = t - 0.025 * n
            come = clamp01(u / 0.07)
            if u < 0.0:
                continue
            a = math.pi / 2 - lean + 0.09 * math.sin(u * 90) * (1.0 - clamp01((u - 0.07) / 0.14)) * (come >= 1.0)
            back = 34 * (1.0 - come)
            thorn(frame, x - math.cos(a) * back, -8 - math.sin(a) * back, a, 28, 6.0, 1.0 - gone, 0.06, 1 if n else -1)
        pop(frame, 0, -9, t - 0.07, 11, 20.0, 0.1)
        for n in range(3):
            v = clamp01((t - 0.08) / 0.2)
            if 0.0 < v < 1.0:
                oval(frame, 0, -8, 5 + 11 * ease_out(v), 3 + 6 * ease_out(v), 1.8 * (1.0 - v) + 0.3, 6, MAIN, 1.0 - v)


class BackSpines3D:
    """Spine: gli aculei in piedi, qualche scheggia verde."""

    RADIUS = BackSpines.RADIUS
    GROUND = None
    BODY = "back_spines3d_body"

    @staticmethod
    def particles():
        out = Emitter()
        burst(out, Rng(8301), GRIT, 7, 9, (30, 90), (0.2, 0.4), delay=0.07, step=5)
        return out


class CactusPrick(Effect):
    """Chi si punge: sei spine corte scattano fuori tutte insieme, e rientrano."""

    RADIUS = 0.6
    SIZE = (48, 44)
    ORIGIN = (24, 32)
    SECONDS = 0.28
    PREVIEW = "nature"

    def draw(self, frame):
        t = self.t
        out = ease_out(clamp01(t / 0.05)) * (1.0 - clamp01((t - 0.15) / 0.13))
        if out <= 0.05:
            return
        for n in range(7):
            a = -math.pi / 2 + (n - 3) * 0.52
            far = 6 + 12 * out * (1.0 if n % 2 else 0.8)
            fang(frame, math.cos(a) * far, -9 + math.sin(a) * far, a, 11 * out, 2.4, 1.0, 1, 0.0)
        pop(frame, 0, -9, t - 0.02, 8, 14.0, 0.09)


class CactusPrick3D:
    """La puntura: le spine in piedi."""

    RADIUS = CactusPrick.RADIUS
    GROUND = None
    BODY = "cactus_prick3d_body"

    @staticmethod
    def particles():
        out = Emitter()
        burst(out, Rng(8311), GRIT, 4, 9, (25, 70), (0.18, 0.32), delay=0.03, step=6)
        return out


class ThornInTheSide(Effect):
    """Thorn in the Side: una spina sola, grossa e ricurva, si pianta di sbieco nel fianco; dalla ferita si aprono tre viticci."""

    RADIUS = 0.8
    SIZE = (88, 72)
    ORIGIN = (50, 52)
    SECONDS = 0.75
    PREVIEW = "nature"

    def draw(self, frame):
        t = self.t
        come = clamp01(t / 0.08) ** 1.5
        gone = clamp01((t - 0.55) / 0.2)
        x, y = 0, -13
        # I viticci corrono sul corpo dal punto della ferita.
        grow = ease_out(clamp01((t - 0.1) / 0.24))
        if grow > 0.0:
            for n, (a, bend) in enumerate(((-0.75, 0.9), (0.15, -0.9), (0.95, 0.8))):
                points = []
                for k in range(11):
                    u = grow * k / 10
                    turn = a + bend * u * 1.5
                    points.append((x + math.cos(turn) * 17 * u, y + math.sin(turn) * 13 * u))
                stroke(frame, points, 2.2, ((1.0, 1), (0.55, 5)), 1.0 - gone, 0.6)
                for k in (4, 8):
                    px, py = points[k]
                    fang(frame, px + math.cos(a - 1.5) * 5, py + math.sin(a - 1.5) * 5, a - 1.5, 5.5, 1.6, 1.0 - gone, 1, 0.0)
        beat = 1.0 + 0.1 * math.sin(t * 26) * (t > 0.1)
        far = 32 * (1.0 - come)
        thorn(frame, x + 5 - far, y + 1 - far * 0.55, 0.5, 23 * beat, 7.0 * beat, 1.0 - gone, 0.36)
        pop(frame, x + 2, y, t - 0.08, 17, 26.0, 0.12)


class ThornInTheSide3D:
    """Thorn in the Side: la spina e i viticci in piedi, qualche goccia di linfa."""

    RADIUS = ThornInTheSide.RADIUS
    GROUND = None
    BODY = "thorn_in_the_side3d_body"

    @staticmethod
    def particles():
        r = Rng(8321)
        out = Emitter()
        for _ in range(12):
            out.add(GRIT, (3, 13, 0), (r.range(-40, 90), r.range(30, 110), r.sign() * r.range(10, 60)), r.range(0.3, 0.5), r.pick([1, 2]), step=r.pick([4, 5, 6]), delay=0.08)
        return out


class HeadsOrTails(Effect):
    """Heads or Tails: il fiore si apre in mezzo, si richiude, e la coda piena di spine gira sopra e cala come una mazza."""

    RADIUS = 3.2
    SIZE = (136, 136)
    ORIGIN = (68, 88)
    SECONDS = 0.95
    PREVIEW = "nature"
    SLAM = 0.3

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        u = t - self.SLAM
        gone = clamp01((t - 0.7) / 0.25)
        dashes(frame, reach, 20, 5, clamp01(t / 0.12) * (1.0 - gone))
        if u < 0.0:
            open_ = ease_out(clamp01(t / 0.12)) * (1.0 - clamp01((t - 0.2) / 0.1))
            flower(frame, 0, -15, 13, open_, 1.0 - clamp01((t - 0.24) / 0.06))
        else:
            k = clamp01(u / 0.34)
            frame.ring(0, 0, 8 + (reach - 8) * ease_out(k), 6.0 * (1.0 - k) + 0.8, 5, MAIN, 1.0 - k ** 2)
            frame.ring(0, 0, 6 + (reach - 12) * ease_out(k), 2.0 * (1.0 - k) + 0.6, 7, MAIN, 1.0 - k ** 2)
            # Le spine che la botta fa uscire da terra, attorno.
            for n in sorted(range(12), key=lambda j: math.sin(math.tau * j / 12)):
                a = math.tau * n / 12 + 0.2
                up = ease_out(clamp01((u - 0.05) / 0.1)) * (1.0 - clamp01((u - 0.3) / 0.25))
                far = reach * (0.8 if n % 2 else 0.6)
                if up > 0.05:
                    x, y = math.cos(a) * far, math.sin(a) * far * GROUND
                    fang(frame, x + 3 * math.cos(a), y - 14 * up, -math.pi / 2 + 0.25 * math.cos(a), 15 * up, 3.0, 1.0, 1, 0.0)
        # La coda: da dietro, sopra la testa, fino a terra davanti.
        turn = clamp01((t - 0.12) / (self.SLAM - 0.12)) ** 1.6
        if t > 0.12:
            lift = 6 * math.sin(math.pi * clamp01(u / 0.12)) * (u > 0)
            start = math.radians(-190 + 14 * turn)
            sweep = math.radians(50 + 132 * turn)
            points = [(x, y * 1.08 - lift) for x, y in bow_of(3, 0, 27, start, sweep, 19)]
            spiny(frame, points, 4.8, 6.5, 1.0 - gone, 11)
        if u > 0.0:
            sunburst(frame, 30, 0, 19 * (1.0 - 0.8 * clamp01((u - 0.05) / 0.16)), 11, 0.1, 1.0 - clamp01((u - 0.12) / 0.1), 0.5)
        pop(frame, 30, 0, u, 16, 30.0, 0.12)


class HeadsOrTails3D:
    """Heads or Tails: fiore e coda in piedi, l'onda e il bordo a terra, petali e spine che volano."""

    RADIUS = HeadsOrTails.RADIUS
    GROUND = "heads_or_tails3d_ground"
    BODY = "heads_or_tails3d_body"

    @staticmethod
    def particles():
        r = Rng(8331)
        out = Emitter()
        for _ in range(12):
            a, push = around(r), r.range(20, 80)
            out.add(DUST, (0, 18, 0), (math.cos(a) * push, r.range(20, 70), math.sin(a) * push), r.range(0.45, 0.8), r.pick([1, 2]), GREY, step=7, delay=0.24)
        grit_up(out, r, 22, 10, (70, 190), (0.35, 0.7), delay=HeadsOrTails.SLAM)
        dust_ring(out, r, 18, 12, (70, 130), (0.35, 0.6), (3, 5), delay=HeadsOrTails.SLAM)
        return out


# ---------------------------------------------------------------------------
# Il grillo nel duello, addosso al boss
# ---------------------------------------------------------------------------

class RingsideHit(Hit):
    """Ringside: quattro torce saltano su attorno al boss, tre corde di fuoco si tendono fra una e l'altra, e lui è chiuso sul ring; dai piedi gli sale la vampata della sfida."""

    PREVIEW = "fire"
    SIZE = (260, 210)
    ORIGIN = (130, 178)
    BITE = 0.3
    SECONDS = 1.45
    FADE = 0.3
    FRONT, BACK = ((-92, 12), (92, 12)), ((-66, -12), (66, -12))

    def _rope(self, frame, a, b, high, tight, alpha, thick=2.4, hole=0.0):
        points = []
        for k in range(17):
            v = k / 16
            x = a[0] + (b[0] - a[0]) * v
            y = a[1] + (b[1] - a[1]) * v - high + 15 * (1.0 - tight) * 4 * v * (1.0 - v) + 1.6 * math.sin(self.t * 60 + v * 9) * (1.0 - clamp01(self.after() / 0.3)) * 4 * v * (1.0 - v)
            points.append((x, y))
        for wide, step in ((1.0, 1), (0.66, 4), (0.3, 7)):
            for p, q in zip(points, points[1:]):
                if hole and abs(p[0] + q[0]) * 0.5 < hole:
                    continue
                capsule(frame, *p, *q, thick * wide, step, MAIN, alpha)

    def _post(self, frame, x, y, tall, up, alpha, seed):
        if up <= 0.0:
            return
        high = tall * up
        for half, step in ((5.0, 0), (3.6, 2), (1.4, 5)):
            capsule(frame, x - (1 if step == 5 else 0), y, x - (1 if step == 5 else 0), y - high, half, step, MAIN, alpha)
        lit = 1.0 + 0.12 * math.sin(self.t * 34 + seed) + 0.7 * (1.0 - clamp01((self.t - 0.12) / 0.3))
        blaze(frame, x, y - high + 3, -math.pi / 2, 30 * lit * up, 9.0, self.t * 2.2 + 0.25 * seed, seed, alpha)

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        up = [ease_out(clamp01((t - 0.03 * n) / 0.14)) for n in range(4)]
        pull = clamp01((t - 0.16) / (self.BITE - 0.16)) ** 2
        for n, (x, y) in enumerate(self.BACK):
            self._post(frame, x, y, 56, up[n], alpha, n)
        if t > 0.12:
            for high in (18, 34, 50):
                self._rope(frame, self.BACK[0], self.BACK[1], high, pull, alpha, 1.8, 40.0)
                for f, b in zip(self.FRONT, self.BACK):
                    self._rope(frame, f, b, high + 2, pull, alpha, 2.0)
        if u > 0.0:
            left = 1.0 - clamp01((u - 0.3) / 0.45)
            if left > 0.0:
                for n, (x, lean, tall) in enumerate(((-24, -0.28, 66), (24, 0.28, 66), (0, 0.0, 100))):
                    blaze(frame, x, 2, -math.pi / 2 + lean, tall * left * (0.55 + 0.45 * ease_out(clamp01(u / 0.12))), 17 * left, t * 2.0 + 0.4 * n, n, alpha)
        for n, (x, y) in enumerate(self.FRONT):
            self._post(frame, x, y, 60, up[2 + n], alpha, n + 2)
        if t > 0.12:
            for high in (18, 35, 52):
                self._rope(frame, self.FRONT[0], self.FRONT[1], high, pull, alpha, 2.8)
        for x, y in self.FRONT:
            pop(frame, x, y - 35, u, 22, 40.0, 0.12)
        pop(frame, 0, CHEST, u, 38, 74.0, 0.12)
        frame.glow(0, CHEST, 90, 0.35 * (1.0 - clamp01(u / 0.5)) * (u > 0))

    @staticmethod
    def particles():
        return join(spray(8401, 30, 0, 40, (40, 150), (40, 200), 0.3, kind=SPARK, steps=(5, 6, 7), life=(0.3, 0.7), size=(1, 2)),
                    spray(8402, 10, -92, 60, (10, 50), (40, 120), 0.14, kind=EMBER, steps=(6, 7), life=(0.4, 0.8)),
                    spray(8403, 10, 92, 60, (10, 50), (40, 120), 0.18, kind=EMBER, steps=(6, 7), life=(0.4, 0.8)))


class FaceTheMusicHit(Hit):
    """Face the Music: tre onde di canto alte quanto il boss gli passano attraverso una dopo l'altra, ognuna un arco netto con le lingue dietro; ai piedi resta il fuoco."""

    PREVIEW = "fire"
    SIZE = (270, 210)
    ORIGIN = (135, 178)
    BITE = 0.2
    SECONDS = 1.2
    FADE = 0.26
    BEATS = (0.2, 0.4)

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        for n in range(5):
            v = u - 0.08 * n
            if v > 0.0:
                left = 1.0 - clamp01((v - 0.35) / 0.4)
                x = (-34, 30, -12, 40, 8)[n]
                blaze(frame, x, 2, -math.pi / 2 + 0.12 * (n - 2), (44 + 14 * (n % 3)) * left, 10 * left, t * 2.2 + 0.3 * n, n, alpha)
        for n, late in enumerate((0.0,) + self.BEATS):
            v = u - late
            if v < -0.2 or v > 0.24:
                continue
            k = (v + 0.2) / 0.44
            x = -128 + 250 * k
            grown = 0.62 + 0.38 * clamp01(k * 2.0)
            fade = alpha * clamp01(k / 0.08) * (1.0 - clamp01((v - 0.1) / 0.14))
            song(frame, x - 92 * grown, CHEST + 4, 92 * grown, 0.6, 19 * grown, fade, n * 1.9 + t * 16, 1.0, 9, 2.6)
            pop(frame, 0, CHEST, v, 40, 70.0, 0.11)

    @staticmethod
    def particles():
        return join(*[spray(8411 + n, 18, 0, 52, (30, 120), (0, 140), 0.2 + late, kind=SPARK, steps=(5, 6, 7), side=120.0, life=(0.25, 0.6), size=(1, 2)) for n, late in enumerate((0.0, 0.2, 0.4))])


# ---------------------------------------------------------------------------
# La canocchia nel duello
# ---------------------------------------------------------------------------

class PunchDrunkHit(Hit):
    """Punch-Drunk: una clava larga quanto il suo petto gli arriva in piena faccia e ci resta un attimo; poi tre bolle grosse gli girano attorno alla testa."""

    PREVIEW = "water"
    SIZE = (250, 220)
    ORIGIN = (135, 192)
    BITE = 0.12
    SECONDS = 1.4
    FADE = 0.28
    FACE = -80

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        go = clamp01(t / self.BITE) ** 1.8
        back = ease_out(clamp01((u - 0.16) / 0.2))
        # Prima le bolle che passano dietro la testa, poi il pugno, poi quelle davanti.
        v = clamp01((u - 0.14) / 0.3)
        spin = u * 5.2 + 0.6
        spots = [(math.sin(spin + math.tau * n / 3), math.cos(spin + math.tau * n / 3), n) for n in range(3)]

        def ring_of(front):
            for s, c, n in sorted(spots):
                if v > 0.0 and (s > 0) == front:
                    bubble(frame, 6 + c * 62 * ease_out(v), self.FACE - 8 + s * 15 * v, (15 + 3 * s) * (0.3 + 0.7 * ease_out(v)), alpha, wob=0.07 * math.sin(t * 24 + n * 2))

        ring_of(False)
        if u > 0.0:
            size = 72 * (0.6 + 0.4 * ease_out(clamp01(u / 0.05))) * (1.0 - 0.85 * clamp01((u - 0.1) / 0.24))
            sunburst(frame, 8, self.FACE, size, 13, 0.12, alpha * (1.0 - clamp01((u - 0.24) / 0.1)), 0.46)
            k = clamp01(u / 0.3)
            oval(frame, 12, self.FACE, 14 + 30 * ease_out(k), 26 + 60 * ease_out(k), 6.0 * (1.0 - k) + 0.5, 6, MAIN, alpha * (1.0 - k))
        if u < 0.4:
            shake = 2.0 * math.sin(t * 95) * (0.0 < u < 0.14)
            fist(frame, 6 - 120 * (1.0 - go) - 96 * back, self.FACE + 6 * (1.0 - go) + 10 * back + shake, 30, -0.1 * (1.0 - go), alpha * (1.0 - clamp01((u - 0.24) / 0.14)), 2.1)
        ring_of(True)
        frame.glow(8, self.FACE, 80, 0.6 * (1.0 - clamp01(u / 0.18)) * (u > 0))

    @staticmethod
    def particles():
        return join(spray(8501, 40, 8, 80, (40, 170), (-10, 170), 0.12, kind=SPARK, steps=(5, 6, 7), side=70.0, life=(0.3, 0.7), size=(1, 2, 3)),
                    spray(8502, 8, 0, 100, (10, 40), (20, 60), 0.5, kind=SPARK, steps=(6, 7), life=(0.4, 0.7), size=(1, 2)))


class BurstYourBubbleHit(Hit):
    """Burst Your Bubble: cinque bolle grosse gli si gonfiano addosso, tremano, e scoppiano una dopo l'altra; l'ultima, sul petto, è la più grande."""

    PREVIEW = "water"
    SIZE = (250, 210)
    ORIGIN = (125, 178)
    BITE = 0.3
    SECONDS = 1.3
    FADE = 0.2
    BEATS = (0.13, 0.26, 0.39, 0.55)
    SPOTS = ((-40, -28, 21), (38, -66, 22), (-34, -82, 19), (40, -22, 20), (2, -52, 33))

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        for n, ((x, y, r), late) in enumerate(zip(self.SPOTS, (0.0,) + self.BEATS)):
            v = u - late
            if v < 0.0:
                grown = ease_out(clamp01((t - 0.03 * n) / 0.22))
                near = clamp01(1.0 + v / 0.1)
                bubble(frame, x + 1.2 * near * math.sin(t * 110), y, r * grown * (0.92 + 0.14 * near), alpha, wob=0.06 * math.sin(t * 30 + n))
        for n, ((x, y, r), late) in enumerate(zip(self.SPOTS, (0.0,) + self.BEATS)):
            v = u - late
            if v >= 0.0:
                burst_bubble(frame, x, y, r, v, alpha, 0.36 if n < 4 else 0.46, 9 if n < 4 else 13)
                frame.glow(x, y, r * 2.2, 0.5 * (1.0 - clamp01(v / 0.14)))

    @staticmethod
    def particles():
        return join(*[spray(8511 + n, 14 if n < 4 else 32, x, -y, (40, 130), (0, 130), 0.3 + late, kind=SPARK, steps=(5, 6, 7), life=(0.3, 0.6), size=(1, 2, 3)) for n, ((x, y, r), late) in enumerate(zip(BurstYourBubbleHit.SPOTS, (0.0,) + BurstYourBubbleHit.BEATS))])


# ---------------------------------------------------------------------------
# Il casuario nel duello
# ---------------------------------------------------------------------------

class BreakNewGroundHit(Hit):
    """Break New Ground: un aratro di pietra gli passa sotto da un lato all'altro, e la terra si ribalta dietro in una fila di lastroni alti fino alla vita."""

    PREVIEW = "earth"
    SIZE = (270, 190)
    ORIGIN = (135, 164)
    BITE = 0.2
    SECONDS = 1.35
    FADE = 0.3
    # Dove, quanto alto, quanto pende, quanto è largo.
    SLABS = ((0, 54, 0.05, 20), (-38, 49, -0.26, 19), (40, 47, 0.28, 19), (-74, 36, -0.52, 16), (76, 38, 0.54, 16), (-18, 31, -0.36, 15), (22, 29, 0.38, 14))

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        head = -128 + 250 * clamp01(t / 0.34)
        # La terra che si alza davanti e dietro l'aratro.
        for n in range(9):
            at = -112 + 28 * n
            v = t - (at + 128) / 250 * 0.34
            if v > 0.0:
                k = clamp01(v / 0.45)
                y = 8 - 24 * math.sin(math.pi * min(k, 1.0))
                boulder(frame, at + 12 * k * (-1) ** n, y, 7 + n % 3, 140 + n, MAIN, 0, alpha * (1.0 - clamp01((k - 0.8) / 0.2)))
        for n, (x, tall, lean, wide) in enumerate(self.SLABS):
            v = t - (x + 128) / 250 * 0.34
            if v <= 0.0:
                continue
            up = ease_out(clamp01(v / 0.12))
            up *= 1.0 + 0.12 * math.sin(math.pi * clamp01((v - 0.1) / 0.16))
            turf(frame, x, 9, wide, tall * up, lean * up, alpha, 11 + n)
        # Il bordo di terra smossa, ai piedi.
        reach = min(head, 112)
        if reach > -110:
            x = frame.px
            rough = 3.0 * np.sin(x * 0.21) + 2.0 * np.sin(x * 0.47 + 1)
            inside = (x > -114) & (x < reach)
            frame.fill(inside & (frame.py > 2 + rough) & (frame.py < 15 + rough * 0.4), 1, MAIN, alpha)
            frame.fill(inside & (frame.py > 3.6 + rough) & (frame.py < 12 + rough * 0.4), 3, MAIN, alpha)
            frame.fill(inside & (frame.py > 3.6 + rough) & (frame.py < 6 + rough), 5, MAIN, alpha)
        if t < 0.4:
            lit = alpha * (1.0 - clamp01((t - 0.34) / 0.06))
            # L'elmo-aratro: un cuneo d'ambra, basso davanti.
            for grow, step in ((1.0, 1), (0.88, 4)):
                frame.tri(head - 62 * grow, 6, head - 50 * grow, -48 * grow, head + 14 * grow, 10, step, MAIN, lit)
            frame.tri(head - 48, -42, head - 30, 4, head + 12, 9, 6, MAIN, lit)
            capsule(frame, head - 46, -40, head + 11, 8, 1.4, 7, MAIN, lit)
        pop(frame, 0, -20, u, 34, 64.0, 0.12)

    @staticmethod
    def particles():
        r = Rng(8601)
        out = Emitter()
        for n in range(48):
            x = r.range(-110, 110)
            out.add(GRIT, (x, 4, r.range(-6, 10)), (r.range(-40, 90), r.range(80, 230), r.range(-50, 60)), r.range(0.5, 0.95), r.pick([2, 2, 3, 4]), step=r.pick([3, 4, 5]), delay=(x + 128) / 250 * 0.34)
        return join(out, spray(8602, 12, 0, 6, (30, 90), (8, 30), 0.24, kind=DUST, ramp=GREY, steps=(4, 5), life=(0.5, 0.9), size=(5, 7)))


class NoStoneUnturnedHit(Hit):
    """No Stone Unturned: quattro massi gli arrivano addosso da lati diversi, uno dopo l'altro; dopo la botta cadono e gli restano ammucchiati ai piedi."""

    PREVIEW = "earth"
    SIZE = (270, 220)
    ORIGIN = (135, 188)
    BITE = 0.16
    SECONDS = 1.45
    FADE = 0.28
    BEATS = (0.16, 0.32, 0.5)
    # Da dove arriva, dove batte, dove cade, quanto è grosso, quando.
    STONES = (((-124, -30), (-20, -44), (-44, 2), 20, 0.0), ((124, -76), (20, -72), (42, 3), 21, 0.16), ((-120, -112), (-14, -84), (-10, 4), 19, 0.32), ((20, -186), (2, -58), (14, -16), 27, 0.5))

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        for n, (start, spot, rest, size, late) in enumerate(self.STONES):
            v = u - late
            if v < -0.16:
                continue
            if v < 0.0:
                k = (1.0 + v / 0.16) ** 1.4
                x, y = start[0] + (spot[0] - start[0]) * k, start[1] + (spot[1] - start[1]) * k
                dx, dy = spot[0] - start[0], spot[1] - start[1]
                far = math.hypot(dx, dy)
                for off in (-0.55, 0.0, 0.55):
                    ox, oy = -dy / far * size * off, dx / far * size * off
                    capsule(frame, x + ox - dx / far * size * 0.8, y + oy - dy / far * size * 0.8, x + ox - dx / far * size * (2.2 - abs(off)), y + oy - dy / far * size * (2.2 - abs(off)), 2.0, 5, MAIN, alpha)
                boulder(frame, x, y, size, 150 + n + int((v + 0.2) * 24), MAIN, 0, alpha)
            else:
                k = clamp01((v - 0.05) / 0.3)
                hop = 26 * math.sin(math.pi * k) * (1.0 if k < 1.0 else 0.0)
                x = spot[0] + (rest[0] - spot[0]) * k
                y = spot[1] + (rest[1] - spot[1]) * k * k - hop * 0.5
                sunburst(frame, spot[0], spot[1], (46 + 14 * (n == 3)) * (0.7 + 0.3 * clamp01(v / 0.04)) * (1.0 - 0.8 * clamp01((v - 0.06) / 0.16)), 11, 0.3 * n, alpha * (1.0 - clamp01((v - 0.14) / 0.08)), 0.5)
                boulder(frame, x, y, size, 150 + n + int(min(k, 1.0) * 3), MAIN, 0, alpha)
                frame.glow(spot[0], spot[1], 50, 0.4 * (1.0 - clamp01(v / 0.12)))

    @staticmethod
    def particles():
        return join(*[spray(8611 + n, 16 if n < 3 else 30, spot[0], -spot[1], (40, 150), (10, 160), 0.16 + late, kind=GRIT, steps=(3, 4, 5, 6), life=(0.4, 0.8), size=(2, 3)) for n, (_, spot, _, _, late) in enumerate(NoStoneUnturnedHit.STONES)])


# ---------------------------------------------------------------------------
# Il diavolo spinoso nel duello
# ---------------------------------------------------------------------------

def _vines(frame, x, y, grow, alpha, clock=0.0):
    """I viticci che dalla ferita gli corrono addosso, con le loro spine."""
    for n, (a, bend, long) in enumerate(((-1.25, 1.1, 56), (-0.35, -1.0, 62), (0.55, 1.0, 58), (1.35, -1.1, 50))):
        points = []
        for k in range(17):
            u = grow * k / 16
            turn = a + bend * u * 1.6
            points.append((x + math.cos(turn) * long * u, y + math.sin(turn) * long * 0.8 * u))
        stroke(frame, points, 5.0, ((1.0, 1), (0.64, 3), (0.26, 6)), alpha, 0.6)
        for k in (5, 9, 13):
            px, py = points[k]
            qx, qy = points[k + 1]
            side = 1 if k % 4 == 1 else -1
            b = math.atan2(qy - py, qx - px) + side * 1.2
            long_ = 13 * clamp01(grow * 1.6 - k / 16)
            if long_ > 2:
                fang(frame, px + math.cos(b) * long_, py + math.sin(b) * long_, b, long_ * 1.1, 3.4, alpha, 1, 0.1 * side)


class ThornInTheSideHit(Hit):
    """Thorn in the Side: una spina ricurva lunga quanto il suo busto gli si pianta nel fianco e ci resta; dalla ferita quattro viticci gli corrono addosso."""

    PREVIEW = "nature"
    SIZE = (240, 200)
    ORIGIN = (140, 172)
    BITE = 0.14
    SECONDS = 1.35
    FADE = 0.3
    SPOT = (-16, -50)

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        x, y = self.SPOT
        come = clamp01(t / self.BITE) ** 1.8
        if u > 0.02:
            _vines(frame, x + 4, y, ease_out(clamp01((u - 0.02) / 0.34)), alpha)
        push = 7 * math.sin(math.pi * clamp01((u - 0.4) / 0.14)) + 7 * math.sin(math.pi * clamp01((u - 0.66) / 0.14))
        beat = 1.0 + 0.012 * push
        far = 96 * (1.0 - come) - push
        thorn(frame, x + 16 - far, y + 3 - far * 0.42, 0.42, 92 * beat, 24 * beat, alpha, 0.24)
        k = clamp01(u / 0.28)
        if u > 0.0:
            oval(frame, x + 4, y, 10 + 34 * ease_out(k), 16 + 46 * ease_out(k), 5.0 * (1.0 - k) + 0.5, 6, MAIN, alpha * (1.0 - k))
        pop(frame, x + 10, y, u, 38, 68.0, 0.12)

    @staticmethod
    def particles():
        return join(spray(8701, 26, -12, 50, (30, 130), (20, 150), 0.14, kind=GRIT, steps=(4, 5, 6, 7), life=(0.35, 0.7), size=(1, 2, 3)),
                    spray(8702, 10, -12, 50, (20, 70), (0, 80), 0.55, kind=GRIT, steps=(5, 6), life=(0.35, 0.6), size=(1, 2)))


class ThornInTheSideTwist(Hit):
    """La spina che scatta quando attacca: gliela si vede nel fianco, si tira indietro mentre lui fa il passo, poi si rigira e va piu' a fondo, e la linfa schizza."""

    PREVIEW = "nature"
    SIZE = (240, 180)
    ORIGIN = (140, 146)
    BITE = 0.26
    SECONDS = 0.95
    FADE = 0.25

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        x, y = ThornInTheSideHit.SPOT
        load = ease_out(clamp01(t / 0.2))
        push = 20 * clamp01((t - 0.2) / (self.BITE - 0.2)) ** 1.5 - 13 * load * (1.0 - clamp01((t - 0.2) / (self.BITE - 0.2)))
        if u > 0.0:
            _vines(frame, x + 6, y, ease_out(clamp01(u / 0.2)), alpha)
        turn = 0.42 - 0.16 * load * (u <= 0) + 0.12 * math.sin(u * 40) * (1.0 - clamp01(u / 0.24)) * (u > 0)
        thorn(frame, x + 2 + push, y - 4 + push * 0.4, turn, 92 * (0.7 + 0.3 * load), 24, alpha, 0.24)
        if u > 0.0:
            size = 44 * (1.0 - 0.75 * clamp01(u / 0.24))
            sunburst(frame, x + 14, y, size, 9, 0.2, alpha * (1.0 - clamp01((u - 0.14) / 0.12)), 0.6, ((1.0, 2), (0.78, 5), (0.5, 7)))
        pop(frame, x + 14, y, u, 26, 50.0, 0.1)

    @staticmethod
    def particles():
        return spray(8711, 20, 0, 50, (40, 130), (20, 120), 0.26, kind=GRIT, steps=(5, 6, 7), life=(0.25, 0.5), size=(1, 2, 2))


class HeadsOrTailsHit(Hit):
    """Heads or Tails: un fiore grande quanto il suo petto gli si apre davanti e si chiude di scatto; poi la coda piena di spine gira sopra e gli cala addosso come una mazza."""

    PREVIEW = "nature"
    SIZE = (290, 250)
    ORIGIN = (145, 214)
    BITE = 0.3
    SECONDS = 1.55
    FADE = 0.3
    BEATS = (0.52,)

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        # La testa: si apre, invita, e morde.
        if u < 0.3:
            open_ = ease_out(clamp01(t / 0.18))
            shut = clamp01((u + 0.06) / 0.06) ** 2
            size = 54 * (0.5 + 0.5 * open_)
            flower(frame, -8 + 6 * shut, CHEST + 6 * shut, size, open_ * (1.0 - 0.78 * shut), alpha * (1.0 - clamp01((u - 0.12) / 0.16)), 0.35 * shut)
            pop(frame, 0, CHEST, u, 40, 70.0, 0.12)
            if u > 0.0:
                for n in range(6):
                    a = math.tau * n / 6 + 0.3
                    k = clamp01(u / 0.2)
                    fang(frame, math.cos(a) * (24 + 22 * k), CHEST + math.sin(a) * (24 + 22 * k), a, 20 * (1.0 - k), 4.0, alpha * (1.0 - k), 1, 0.0)
        # La croce: la coda.
        v = u - self.BEATS[0]
        if v > -0.26:
            turn = clamp01((v + 0.26) / 0.26) ** 2
            gone = clamp01((v - 0.34) / 0.22)
            lift = 9 * math.sin(math.pi * clamp01(v / 0.16)) * (v > 0)
            start = math.radians(-205) + math.radians(55) * turn
            sweep = math.radians(70 + 95 * turn)
            points = [(x, y - lift) for x, y in bow_of(-62 + 8 * turn, -46, 82, start, sweep, 19)]
            if turn < 1.0:
                ghost = [(x, y) for x, y in bow_of(-62, -46, 82, start - 0.35, sweep, 19)]
                stroke(frame, ghost[8:], 11, ((1.0, 2), (0.5, 4)), alpha * 0.5, 0.4)
            spiny(frame, points, 18, 19, alpha * (1.0 - gone), 9)
        if v > 0.0:
            k = clamp01(v / 0.3)
            sunburst(frame, 14, CHEST + 6, 74 * (1.0 - 0.8 * clamp01((v - 0.04) / 0.2)), 13, 0.1, alpha * (1.0 - clamp01((v - 0.12) / 0.1)), 0.5)
            oval(frame, 6, 6, 30 + 96 * ease_out(k), 8 + 14 * ease_out(k), 7.0 * (1.0 - k) + 0.5, 6, MAIN, alpha * (1.0 - k))
        pop(frame, 14, CHEST + 6, v, 46, 90.0, 0.13)

    @staticmethod
    def particles():
        return join(spray(8721, 16, 0, 52, (20, 90), (20, 90), 0.3, kind=DUST, ramp=GREY, steps=(6, 7), life=(0.5, 0.9), size=(2, 3)),
                    spray(8722, 44, 14, 46, (50, 190), (10, 190), 0.82, kind=GRIT, steps=(4, 5, 6, 7), life=(0.4, 0.8), size=(2, 2, 3)))


EIGHT_SHEETS = (_parts("flying_header", FlyingHeader, False) | {"ringside": Ringside, "ringside3d_ground": part(Ringside, "ground"), "ringside3d_body": RingPost}
                | {"face_the_music": FaceTheMusic, "face_the_music3d_one": MusicWaveOne}
                | _parts("snap_jab", SnapJab, False) | _parts("punch_drunk", PunchDrunk, False) | _parts("burst_your_bubble", BurstYourBubble) | _parts("bubble_pop", BubblePop, False)
                | _parts("stone_kick", StoneKick, False) | {"break_new_ground": BreakNewGround} | _parts("no_stone_unturned", NoStoneUnturned)
                | _parts("back_spines", BackSpines, False) | _parts("cactus_prick", CactusPrick, False) | _parts("thorn_in_the_side", ThornInTheSide, False) | _parts("heads_or_tails", HeadsOrTails))
EIGHT_VOLUMES = {"flying_header3d": FlyingHeader3D, "ringside3d": Ringside3D, "face_the_music3d": FaceTheMusic3D, "snap_jab3d": SnapJab3D, "punch_drunk3d": PunchDrunk3D,
                 "burst_your_bubble3d": BurstYourBubble3D, "bubble_pop3d": BubblePop3D, "stone_kick3d": StoneKick3D, "break_new_ground3d": BreakNewGround3D,
                 "no_stone_unturned3d": NoStoneUnturned3D, "back_spines3d": BackSpines3D, "cactus_prick3d": CactusPrick3D, "thorn_in_the_side3d": ThornInTheSide3D, "heads_or_tails3d": HeadsOrTails3D}
EIGHT_LINKS = {"signatures/%s" % name: name for name in ("ringside", "face_the_music", "punch_drunk", "burst_your_bubble", "break_new_ground", "no_stone_unturned", "thorn_in_the_side", "heads_or_tails")}
EIGHT_EXTRA_LIBRARY = ["flying_header", "snap_jab", "bubble_pop", "stone_kick", "back_spines", "cactus_prick"]
EIGHT_HITS = {
    "signatures/ringside": ("ringside_hit", RingsideHit, "SQUEEZE"),
    "signatures/face_the_music": ("face_the_music_hit", FaceTheMusicHit, "PUSH"),
    "signatures/punch_drunk": ("punch_drunk_hit", PunchDrunkHit, "TWIST"),
    "signatures/burst_your_bubble": ("burst_your_bubble_hit", BurstYourBubbleHit, "SHOCK"),
    "signatures/break_new_ground": ("break_new_ground_hit", BreakNewGroundHit, "TRIP"),
    "signatures/no_stone_unturned": ("no_stone_unturned_hit", NoStoneUnturnedHit, "PRESS"),
    "signatures/thorn_in_the_side": ("thorn_in_the_side_hit", ThornInTheSideHit, "SQUEEZE"),
    "signatures/heads_or_tails": ("heads_or_tails_hit", HeadsOrTailsHit, "PRESS"),
}
EIGHT_MOMENTS = {"trigger_sheet": {"signatures/thorn_in_the_side": ("thorn_in_the_side_twist", ThornInTheSideTwist, None)}}
