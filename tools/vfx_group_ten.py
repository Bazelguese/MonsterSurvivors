"""I disegni della vespa, della planaria, della fregata e del ragno palombaro (tools/line_data.py), per il forno.

Stesse regole di tools/vfx_new_lines.py, che in fondo prende le tabelle di qui: niente di
gigante nella partita, ogni cosa in proporzione ai mostri; poi i colpi del duello, in scala
col boss. Fori, pezzi, corde, gole piene e campane che restano sul campo li disegna
tools/sign_sprites.py.
"""

import math

import numpy as np

from vfx_core import *  # noqa: F401,F403 - gli strumenti di disegno
from vfx_duel import CHEST, Hit, clamp01, gash, join, oval, pop, spray
from vfx_group_eight import sunburst
from vfx_group_five import _parts, blaze
from vfx_group_four import dashes, stroke
from vfx_group_one import crown, petal, splash
from vfx_line_volumes import burst, cone_point, dust_ring, fan
from vfx_lines import Effect, capsule, star
from vfx_moves import span_volume
from vfx_volume import Emitter, around


# ---------------------------------------------------------------------------
# Pezzi
# ---------------------------------------------------------------------------

def sting(frame, x, y, a, long, half, alpha=1.0, bend=0.0, rings=4, hot=0):
    """Il pungiglione della vespa: l'ago d'acciaio con la punta in (x, y) rivolta verso a, e dietro gli anelli scuri dell'addome, orlati di chiaro."""
    if long < 3.0:
        return
    ca, sa = math.cos(a), math.sin(a)
    spot = lambda u: (x - ca * long * u - sa * bend * long * u * u, y - sa * long * u + ca * bend * long * u * u)
    needle_part = 0.56
    # L'addome: anelli sempre più larghi, scuri, con l'orlo chiaro di traverso e il lucido di sopra.
    if rings:
        at = lambda u: half * (1.0 + 1.15 * math.sin(math.pi * 0.62 * (u - needle_part) / (1.0 - needle_part)))
        steps = np.linspace(needle_part, 1.0, 14)
        for grow, step in ((1.25, 0), (0.0, 2)):
            for u in steps:
                frame.disc(*spot(u), at(u) + grow, step, MAIN, alpha)
        up = 1.0 if ca >= 0 else -1.0
        for u in steps[1:-1]:
            px, py = spot(u)
            frame.disc(px + sa * at(u) * 0.42 * up, py - ca * at(u) * 0.42 * up, max(at(u) * 0.24, 0.6), 4, MAIN, alpha)
        for n in range(rings):
            u = needle_part + (1.0 - needle_part) * (n + 0.35) / rings
            px, py = spot(u)
            wide = at(u) - 0.3
            capsule(frame, px - sa * wide, py + ca * wide, px + sa * wide, py - ca * wide, max(half * 0.13, 0.55), 6 + hot, MAIN, alpha)
    # L'ago: un cono lungo, chiaro sopra e scuro sotto.
    many = max(int(long * needle_part / 1.4), 6)
    for grow, step, off in ((1.0, 0, 0.0), (0.8, 4, 0.0), (0.5, 6 + hot, -0.22), (0.22, 7, -0.3)):
        for k in range(many + 1):
            u = needle_part * 1.06 * k / many
            wide = half * (0.06 + 0.94 * (k / many) ** 0.85)
            px, py = spot(u)
            up = wide * off * (1.0 if ca >= 0 else -1.0)
            frame.disc(px - sa * up, py + ca * up, max(wide * grow + (1.0 if step == 0 else 0.0), 0.5), min(step, 7), MAIN, alpha)


def wings(frame, x, y, a, long, half, side, alpha=1.0):
    """Un'ala di vespa tirata indietro: una lama chiara con le nervature, dalla spalla (x, y) all'opposto di a."""
    b = a + math.pi + side * 0.24
    tip = (x + math.cos(b) * long, y + math.sin(b) * long)
    petal(frame, x, y, *tip, half * 1.0 + 2.2, ((1.0, 0),), alpha, MAIN, 0.62)
    petal(frame, x, y, x + (tip[0] - x) * 0.96, y + (tip[1] - y) * 0.96, half * 0.86, ((1.0, 6), (0.45, 7)), alpha, MAIN, 0.62)
    capsule(frame, x, y, x + (tip[0] - x) * 0.8, y + (tip[1] - y) * 0.8, 0.5, 4, MAIN, alpha)


def worm(frame, x, y, r, a=0.0, open_=0.0, alpha=1.0, squash=0.0, ears=0.0, neck=(), look=1.0, smile=True):
    """La testa molle della planaria, rivolta verso a: tonda, due orecchie lunghe dalla punta scura, gli occhietti e il sorriso; open_ = quanto spalanca la bocca piena di denti. neck = i punti del collo, dalla testa in giù."""
    if r < 2.0:
        return
    flip = -1.0 if math.cos(a) < 0 else 1.0
    ca, sa = math.cos(a), math.sin(a)
    # (u, v): u verso dove guarda, v verso il basso.
    put = lambda u, v: (x + (u * ca - v * sa * flip) * r, y + (u * sa + v * ca * flip) * r)
    rx, ry = r * (1.0 - squash), r * (1.0 + squash)
    if neck:
        line = [(x, y)] + list(neck)
        for wide, step in ((1.0, 0), (0.86, 3), (0.5, 4)):
            many = len(line) - 1
            for k, (p, q) in enumerate(zip(line, line[1:])):
                capsule(frame, *p, *q, max(r * 0.62 * wide * (1.0 - 0.25 * k / many), 0.6), step, MAIN, alpha)
        # Le fasce scure del collo.
        for k in range(1, len(line) - 1, 2):
            (px, py), (qx, qy) = line[k], line[k + 1]
            far = math.hypot(qx - px, qy - py) or 1.0
            nx, ny = -(qy - py) / far * r * 0.5, (qx - px) / far * r * 0.5
            capsule(frame, px + nx, py + ny, px - nx * 0.2, py - ny * 0.2, max(r * 0.1, 0.6), 0, MAIN, alpha)
    # Le orecchie: tentacoli che vanno indietro e in su, e si piegano in punta.
    for n, (root, tall, lean) in enumerate(((-0.46, 1.95, -0.62), (0.18, 2.05, -0.2))):
        points = []
        for j in range(9):
            v = j / 8
            points.append(put(root + lean * v * 1.2 - 0.5 * ears * v * v + (0.42 * v ** 4), -0.62 - tall * (v - 0.22 * v * v) + 0.55 * abs(ears) * v * v))
        for wide, step in ((1.0, 0), (0.74, 4 - n % 2), (0.3, 5)):
            for k, (p, q) in enumerate(zip(points, points[1:])):
                capsule(frame, *p, *q, max(r * 0.27 * wide * (1.0 - 0.3 * k / 8), 0.5), step, MAIN, alpha)
        for k in range(5, 8):
            capsule(frame, *points[k], *points[k + 1], max(r * 0.2, 0.6), 1, MAIN, alpha)
    # La testa.
    dx, dy = frame.px - x, frame.py - y
    u = (dx * ca + dy * sa) / rx
    v = (-dx * sa + dy * ca) * flip / ry
    d = np.hypot(u, v)
    turn = np.arctan2(v - 0.12, u + 0.1)
    wedge = np.abs(turn - 0.18 * open_) < 1.02 * open_ if open_ > 0.02 else np.zeros_like(d, dtype=bool)
    away = np.hypot(u + 0.1, v - 0.12)
    frame.fill((d <= 1.0 + 1.3 / r) & ~(wedge & (away > 0.55)), 0, MAIN, alpha)
    frame.fill((d <= 1.0) & ~wedge, 4, MAIN, alpha)
    frame.fill((np.hypot(u + 0.2, v + 0.34) <= 0.56) & ~wedge & (d <= 0.95), 5, MAIN, alpha)
    frame.fill((d <= 1.0) & (d >= 0.8) & (v > 0.3) & ~wedge, 3, MAIN, alpha)
    if open_ > 0.02:
        frame.fill(wedge & (d <= 0.94) & (away <= 0.9), 0, GREY, alpha)
        frame.fill(wedge & (away <= 0.45), 2, MAIN, alpha)
        for lip in (-1, 1):
            edge = 0.18 * open_ + lip * 1.02 * open_
            for k in range(3):
                far = 0.42 + 0.24 * k
                bx, by = -0.1 + math.cos(edge) * far, 0.12 + math.sin(edge) * far
                inward = edge - lip * 1.45
                p, q = (bx - math.cos(edge) * 0.13, by - math.sin(edge) * 0.13), (bx + math.cos(edge) * 0.13, by + math.sin(edge) * 0.13)
                tip = (bx + math.cos(inward) * 0.44 * min(open_ * 1.6, 1.0), by + math.sin(inward) * 0.44 * min(open_ * 1.6, 1.0))
                frame.tri(*put(*p), *put(*q), *put(*tip), 7, GREY, alpha)
    elif smile and r > 5:
        points = [put(0.36 + 0.2 * math.cos(b), 0.26 + 0.16 * math.sin(b)) for b in np.linspace(0.3, 2.8, 6)]
        for p, q in zip(points, points[1:]):
            capsule(frame, *p, *q, max(r * 0.045, 0.45), 0, MAIN, alpha)
    for ex, big in ((0.52, 0.17), (-0.04, 0.23)):
        ey = -0.2 - 0.36 * open_
        frame.disc(*put(ex - 0.26 * open_, ey), max(r * (big + 0.09), 1.3), 0, MAIN, alpha)
        frame.disc(*put(ex - 0.26 * open_, ey), max(r * big, 0.9), 7, MAIN, alpha)
        if r > 6:
            frame.disc(*put(ex + 0.06 * look - 0.26 * open_, ey + 0.02), max(r * big * 0.45, 0.6), 0, MAIN, alpha)


def flesh(frame, points, half, alpha=1.0, clock=0.0, knots=0.0):
    """Un cordone di carne molle e lucido, con le bolle che ci corrono dentro."""
    many = max(len(points) - 1, 1)
    for grow, step in ((1.0, 0), (0.8, 3), (0.5, 4)):
        for k, (p, q) in enumerate(zip(points, points[1:])):
            u = k / many
            swell = 1.0 + knots * max(math.sin(u * 15.0 - clock * 9.0), 0.0) ** 2
            thin = 0.62 + 0.38 * abs(2.0 * u - 1.0)
            capsule(frame, *p, *q, max(half * grow * swell * thin, 0.6), step, MAIN, alpha)
    for k in range(1, many, 2):
        p, q = points[k], points[k + 1] if k + 1 <= many else points[k]
        capsule(frame, p[0], p[1] - half * 0.28, q[0], q[1] - half * 0.28, max(half * 0.13, 0.45), 7, MAIN, alpha)


def frigate(frame, x, y, s, beat=0.0, alpha=1.0, dive=0.0, gape=0.0, tails=True):
    """La fregata di fianco che vola verso destra: nera, le ali lunghe ad angolo, il becco a uncino, la gola di brace, la coda a forbice col fuoco in punta. beat = -1 (ali distese) … 1 (ali su); dive = quanto è girata in giù."""
    c, si = math.cos(dive), math.sin(dive)
    put = lambda u, v: (x + (u * c - v * si) * s, y + (u * si + v * c) * s)

    def wing(back, up, near):
        # Una falce: esce dalla spalla, piega al polso e finisce in una punta lontana; dietro, le penne a scalini.
        def bend(a, b, c, w):
            return ((1 - w) ** 2 * a[0] + 2 * w * (1 - w) * b[0] + w * w * c[0], (1 - w) ** 2 * a[1] + 2 * w * (1 - w) * b[1] + w * w * c[1])
        tip = (-1.15 - back, -0.12 - 1.5 * up)
        front = [bend((0.3 - back, -0.12), (0.5 - back, -0.2 - 1.45 * up), tip, w) for w in np.linspace(0.0, 1.0, 15)]
        rear = [bend((-0.34 - back, 0.02), (-0.12 - back, -0.02 - 0.72 * up), tip, w) for w in np.linspace(0.0, 1.0, 15)]
        steps = [(px - 0.13 * (1.0 - n / 14), py + 0.13 * (1.0 - n / 14) * (0.4 + 0.6 * up)) if n % 2 else (px, py) for n, (px, py) in enumerate(rear)]
        for ring, step, ramp in (((0.05, 4 if near else 0, MAIN if near else GREY),) if near else ()) + ((0.0, 0 if near else 1, GREY),):
            for n in range(14):
                a, b, c_, d = front[n], front[n + 1], steps[n], steps[n + 1]
                cx, cy = (a[0] + d[0]) / 2, (a[1] + d[1]) / 2
                out = lambda q: put(q[0] + (ring if q[0] > cx else -ring) * 0.8, q[1] + (ring if q[1] > cy else -ring))
                frame.tri(*out(a), *out(b), *out(c_), step, ramp, alpha)
                frame.tri(*out(b), *out(d), *out(c_), step, ramp, alpha)
        # Il filo dell'osso davanti e due penne in luce.
        for n in range(14):
            capsule(frame, *put(*front[n]), *put(*front[n + 1]), max(s * 0.032 * (1.0 - n / 18), 0.6), 5 if near else 3, MAIN if near else GREY, alpha)
        if near:
            for share in (0.38, 0.68):
                line = [(f[0] + (r[0] - f[0]) * share, f[1] + (r[1] - f[1]) * share) for f, r in zip(front[1:11], rear[1:11])]
                for p, q in zip(line, line[1:]):
                    capsule(frame, *put(*p), *put(*q), max(s * 0.014, 0.5), 3, GREY, alpha)

    lift = 0.72 + 0.28 * beat
    wing(-0.14, 0.95 * lift - 0.05, False)
    if tails:
        for n, (dy, late) in enumerate(((-0.02, 0.0), (0.22, 0.8))):
            points = [put(-0.42 - 0.24 * j, 0.06 + dy * (0.4 + j * 0.5) + 0.05 * math.sin(j * 1.4 + beat * 2 + late)) for j in range(5)]
            stroke(frame, points, max(s * 0.09, 1.0), ((1.0, 0), (0.4, 2)), alpha, 0.5, GREY)
            (px, py), (qx, qy) = points[-2], points[-1]
            blaze(frame, qx, qy, math.atan2(qy - py, qx - px), s * 0.4, max(s * 0.1, 1.2), beat * 0.5 + late, n, alpha)
    for grow, step, ramp in ((1.0, 4, MAIN), (0.88, 0, GREY), (0.4, 2, GREY)):
        capsule(frame, *put(-0.42, 0.02), *put(0.3, -0.06), s * 0.2 * grow + (0.6 if step == 4 else 0.0), step, ramp, alpha)
        capsule(frame, *put(0.3, -0.06), *put(0.58, -0.14), s * 0.15 * grow + (0.6 if step == 4 else 0.0), step, ramp, alpha)
    wing(0.0, 1.05 * lift - 0.18, True)
    # La gola: una brace tonda sotto il becco.
    gx, gy = put(0.5, 0.1)
    for grow, step in ((1.0, 2), (0.82, 4), (0.5, 6), (0.24, 7)):
        frame.disc(gx, gy, s * 0.19 * grow, step, MAIN, alpha)
    frame.glow(gx, gy, s * 0.6, 0.35 * alpha)
    # Il becco: lungo e grosso, con l'uncino in fondo.
    for side in ((1, -1) if gape > 0.05 else (0,)):
        line = [put(0.62, -0.13 + side * 0.04), put(0.9, -0.12 + side * 0.13 * gape), put(1.16, -0.06 + side * 0.3 * gape), put(1.27, 0.03 + side * 0.34 * gape), put(1.24, 0.17 + side * 0.3 * gape)]
        for wide, step in ((1.0, 0), (0.66, 6), (0.3, 7)):
            for k, (p, q) in enumerate(zip(line, line[1:])):
                capsule(frame, *p, *q, max(s * (0.115 if side <= 0 else 0.08) * (1.0 - 0.17 * k) * wide, 0.5), step, WARM if step else GREY, alpha)
    frame.disc(*put(0.52, -0.2), max(s * 0.05, 0.7), 6, WARM, alpha)


def fountain(frame, x, y, tall, spread, clock, alpha=1.0, fall=0.0, jets=5):
    """Lo zampillo di un tuffo: getti larghi che escono da un punto solo, si aprono a ventaglio e ricadono in riccioli."""
    order = sorted(range(jets), key=lambda n: -abs(n - (jets - 1) / 2))
    for n in order:
        side = (n - (jets - 1) / 2) / ((jets - 1) / 2)
        high = tall * (1.0 - 0.42 * abs(side) ** 1.5) * (1.0 + 0.05 * math.sin(clock * 21 + n * 2))
        far = spread * side
        long = 1.0 + 0.42 * abs(side) + 0.3 * fall
        points = []
        for w in np.linspace(0.0, long, 22):
            points.append((x + far * w ** 1.25, y - high * (2.0 * w - w * w if w < 1.0 else 1.0 - 1.25 * (w - 1.0) ** 2) ** 0.92))
        wide = tall * (0.115 + 0.035 * (1.0 - abs(side)))
        for grow, step in ((1.0, 2), (0.76, 4), (0.42, 5 if n % 2 else 6), (0.16, 7)):
            for k, ((px, py), (qx, qy)) in enumerate(zip(points, points[1:])):
                w = k / (len(points) - 1)
                r = wide * (0.62 + 0.5 * math.sin(math.pi * min(w * 1.1, 1.0)) - 0.35 * w) * (1.0 - 0.35 * fall)
                capsule(frame, px, py, qx, qy, max(r * grow, 0.4), step, MAIN, alpha)
        # La goccia che si stacca in punta.
        ex, ey = points[-1]
        r = wide * 0.42
        ex, ey = ex + side * r * 2.4, ey + r * (4.4 * abs(side) - 3.2)
        frame.disc(ex, ey, r, 2, MAIN, alpha)
        frame.disc(ex, ey, r * 0.6, 6, MAIN, alpha)


def dome(frame, x, y, wide, tall, alpha=1.0, wob=0.0, clock=0.0, body=0.4, seams=5, deep=0.4):
    """La campana d'acqua: la volta lucida appoggiata a terra in (x, y), l'orlo a onde, le cuciture di seta che salgono fino al nodo in cima. Dentro si vede. deep = quanto il cerchio d'appoggio viene avanti (quanto la si guarda dall'alto)."""
    if wide < 2.0 or tall < 2.0:
        return
    u = (frame.px - x) / wide
    v = (y - frame.py) / tall
    sway = wob * np.clip(v, 0.0, 1.0) * 0.35
    u = u - sway
    # Una campana: quasi dritta in basso, tonda in cima, con l'orlo che si apre.
    v0 = np.clip(v, 0.0, 1.0)
    side = np.sqrt(np.clip(1.0 - v0 ** 2.6, 0.0, 1.0)) * (0.93 + 0.12 * np.clip(0.18 - v0, 0.0, 0.18) / 0.18)
    low = -deep * wide / tall * np.sqrt(np.clip(1.0 - np.clip(np.abs(u), 0.0, 1.0) ** 2, 0.0, 1.0)) - 0.02 * np.sin(u * 14.0 + clock * 8.0)
    here = (v >= low) & (v <= 1.0) & (np.abs(u) <= side)
    rim = max(1.6, wide * 0.055)
    inner = (v >= low + rim / tall) & (v <= 1.0 - rim / tall) & (np.abs(u) <= side - rim / wide)
    frame.fill(here, 3, MAIN, alpha * body)
    # L'orlo di dietro, che si vede attraverso.
    if deep > 0.2:
        far = np.abs(np.hypot(u, v * tall / (deep * wide)) - 1.0) * deep * wide
        frame.fill(here & (v > 0.0) & (far <= 1.0), 5, MAIN, alpha * 0.8)
    frame.fill(here & ~inner, 2, MAIN, alpha)
    rim2 = rim * 0.62
    inner2 = (v >= low + rim2 / tall) & (v <= 1.0 - rim2 / tall) & (np.abs(u) <= side - rim2 / wide)
    frame.fill(here & ~inner2, 6, MAIN, alpha)
    # Le cuciture.
    for n in range(seams):
        w = -0.8 + 1.6 * (n + 0.5) / seams
        frame.fill(inner & (np.abs(u - w * side) <= max(0.7, wide * 0.02) / wide), 5, MAIN, alpha * 0.8)
    # Il riflesso: una virgola larga in alto a sinistra e un tratto corto sotto.
    shine = np.abs(u + 0.62 * side) <= 0.07 * np.clip(1.0 - np.abs(v - 0.62) / 0.24, 0.0, 1.0) ** 0.5
    frame.fill(inner & shine, 7, MAIN, alpha)
    frame.fill(inner & (np.abs(u + 0.66 * side) <= 0.045) & (np.abs(v - 0.26) <= 0.06), 7, MAIN, alpha)
    # L'acqua che si muove in basso.
    frame.fill(inner & (v <= low + 0.16 + 0.03 * np.sin(u * 9.0 - clock * 7.0)), 4, MAIN, alpha * 0.75)
    kx = x + sway_at(wob) * wide
    for grow, step in ((1.0, 2), (0.6, 7)):
        frame.disc(kx, y - tall - wide * 0.03, max(wide * 0.09, 1.6) * grow, step, MAIN, alpha)


def sway_at(wob):
    return wob * 0.35


# ---------------------------------------------------------------------------
# La vespa nella partita
# ---------------------------------------------------------------------------

class WaspStab(Effect):
    """Stoccata: l'addome ce lo mette lei; l'ago entra, gli passa attraverso ed esce dall'altra parte con un punto di luce; poi si sfila, e il punto resta un attimo."""

    RADIUS = 0.6
    SIZE = (84, 56)
    ORIGIN = (44, 40)
    SECONDS = 0.34
    PREVIEW = "metal"

    def draw(self, frame):
        t = self.t
        go = clamp01(t / 0.07) ** 1.5
        back = clamp01((t - 0.13) / 0.1) ** 1.6
        a = 0.16
        reach = -34 + 50 * go - 60 * back
        y = -14 + reach * math.sin(a)
        if go < 1.0:
            for off in (-4, 4):
                capsule(frame, reach - 34, y - 8 + off, reach - 20, y - 5 + off, 0.7, 6)
        if back < 1.0:
            sting(frame, reach, y, a, 46, 3.6, 1.0 - clamp01((back - 0.7) / 0.3), -0.2, 0, 1 if 0.06 < t < 0.1 else 0)
        u = t - 0.07
        if u > 0.0:
            # Il foro: un anello scuro stretto con la luce dentro.
            k = clamp01((t - 0.2) / 0.14)
            oval(frame, 0, -14, 4.2 * (1.0 - 0.3 * k), 5.6 * (1.0 - 0.3 * k), 2.4, 0, MAIN, 1.0 - k)
            frame.disc(0, -14, 2.8 * (1.0 - 0.4 * k), 7, MAIN, 1.0 - k ** 2)
            # La luce che esce dall'altra parte.
            v = clamp01(u / 0.05)
            fade = clamp01((u - 0.07) / 0.09)
            for n, turn in enumerate((-0.34, 0.0, 0.34)):
                far = (13 if n == 1 else 8) * v
                capsule(frame, 16 + math.cos(turn) * 3, -11 + math.sin(turn) * 3, 16 + math.cos(turn) * far, -11 + math.sin(turn) * far, 1.0, 7, MAIN, 1.0 - fade)
        pop(frame, 0, -14, u, 9, 16.0, 0.07)


class WaspStab3D:
    """Stoccata: l'ago in piedi, poche scintille dall'altra parte."""

    RADIUS = WaspStab.RADIUS
    GROUND = None
    BODY = "wasp_stab3d_body"

    @staticmethod
    def particles():
        r = Rng(10001)
        out = Emitter()
        for _ in range(7):
            out.add(SPARK, (10, r.range(10, 14), r.range(-2, 2)), (r.range(60, 140), r.range(10, 60), r.range(-30, 30)), r.range(0.14, 0.26), 1, step=7, delay=0.07)
        return out


class LeadByTheNose(Effect):
    """Lead by the Nose: una puntura piccola in faccia, e al posto del buco resta un anello, come quello dei tori; il filo si tende e lo tira via per il naso."""

    RADIUS = 0.8
    SIZE = (100, 76)
    ORIGIN = (38, 60)
    SECONDS = 0.8
    PREVIEW = "metal"
    BITE = 0.1

    def draw(self, frame):
        t = self.t
        u = t - self.BITE
        gone = clamp01((t - 0.62) / 0.18)
        tug = 0.0
        for late in (0.14, 0.36):
            v = u - late
            if v > 0.0:
                tug += 6.0 * ease_out(clamp01(v / 0.06)) - 2.5 * clamp01((v - 0.08) / 0.12)
        nx, ny = 2 + tug, -21 + tug * 0.12
        # L'ago che punge e se ne va.
        go = clamp01(t / self.BITE) ** 1.4
        leave = clamp01((u - 0.04) / 0.1)
        if leave < 1.0:
            sting(frame, -26 + 28 * go - 30 * leave, -34 + 13 * go - 16 * leave, 0.42, 34, 2.8, 1.0 - leave ** 2, -0.16, 3, 1 if 0 < u < 0.05 else 0)
        if u > 0.02:
            grown = ease_out(clamp01((u - 0.02) / 0.09))
            r = 8.6 * grown
            # Il filo: esce dall'anello e va dove dice lei.
            pull = clamp01((u - 0.06) / 0.08)
            slack = 7.0 * (1.0 - clamp01((u - 0.14) / 0.05))
            hx, hy = 56, -33
            line = [(nx + r * 0.7 + (hx - nx) * w * pull, ny + r * 0.5 + (hy - ny) * w * pull + slack * math.sin(math.pi * w)) for w in np.linspace(0.0, 1.0, 12)]
            stroke(frame, line, 1.7, ((1.0, 0), (0.55, 6)), 1.0 - gone)
            for grow, step in ((3.8, 0), (2.4, 5), (1.0, 7)):
                oval(frame, nx, ny + r * 0.62, r * (0.92 - 0.12 * clamp01(tug / 8)), r, grow, step, MAIN, 1.0 - gone)
            frame.disc(nx, ny + r * 0.62 + r, 1.9, 7, MAIN, 1.0 - gone)
        pop(frame, 2, -21, u, 11, 20.0, 0.08)
        for late in (0.14, 0.36):
            v = u - late
            if 0.0 < v < 0.1:
                for off in (-7, 0, 7):
                    capsule(frame, nx - 13 - 40 * v, ny + 8 + off, nx - 7 - 20 * v, ny + 8 + off, 0.8, 6, MAIN, 1.0 - v / 0.1)


class LeadByTheNose3D:
    """Lead by the Nose: l'ago, l'anello e il filo in piedi."""

    RADIUS = LeadByTheNose.RADIUS
    GROUND = None
    BODY = "lead_by_the_nose3d_body"

    @staticmethod
    def particles():
        out = Emitter()
        burst(out, Rng(10011), SPARK, 7, 18, (30, 80), (0.14, 0.28), delay=LeadByTheNose.BITE, step=7)
        return out


class StraightToThePoint(Effect):
    """Straight to the Point: tutta punta. Una lancia d'acciaio con l'aria che le si apre davanti corre dritta fino in fondo, e dietro resta la fessura lucida che si richiude."""

    RADIUS = 16.0
    WIDTH = 1.3
    SIZE = (int(RADIUS * PPU) + 44, 52)
    ORIGIN = (14, 26)
    SECONDS = 0.86
    RUN = 0.5
    FLAT = True
    PREVIEW = "metal"

    def draw(self, frame):
        t = self.t
        length = self.RADIUS * PPU
        go = clamp01(t / self.RUN)
        head = length * go
        gone = clamp01((t - self.RUN) / 0.34)
        # La fessura: sottile, scura ai bordi e bianca in mezzo, a punta ai capi.
        tail = length * ease_out(clamp01((t - 0.3) / 0.54)) * 0.96
        x = frame.px
        if head - tail > 4:
            span = np.clip((x - tail) / max(head - tail, 1.0), 0.0, 1.0)
            half = 5.6 * np.sin(np.pi * np.clip(0.06 + 0.5 * span, 0.0, 1.0)) * (1.0 - 0.6 * gone)
            inside = (x >= tail) & (x <= head)
            away = np.abs(frame.py)
            for share, step in ((1.0, 1), (0.72, 5), (0.36, 7)):
                frame.fill(inside & (away <= half * share + 0.4), step, MAIN, 1.0 - gone ** 2)
        if t < self.RUN + 0.07:
            lit = 1.0 - clamp01((t - self.RUN) / 0.07)
            # La punta: la vespa le corre dietro, qui c'e' solo quello che ha davanti.
            sting(frame, head + 12, 0, 0.0, 78, 5.0, lit, 0.0, 0, 1)
            for side in (-1, 1):
                capsule(frame, head - 2, side * 8, head - 26, side * 13, 1.1, 6, MAIN, lit)
        if t > self.RUN - 0.02:
            pop(frame, length + 6, 0, t - self.RUN + 0.02, 15, 24.0, 0.1)


def straight_bits():
    r = Rng(10021)
    out = Emitter()
    length = StraightToThePoint.RADIUS * PPU
    for _ in range(30):
        x = r.range(6, length)
        out.add(SPARK, (x, r.range(8, 15), r.range(-3, 3)), (r.range(-20, 90), r.range(10, 80), r.sign() * r.range(40, 110)), r.range(0.16, 0.34), r.pick([1, 1, 2]), step=r.pick([6, 7]), delay=x / length * StraightToThePoint.RUN)
    return out


class ThroughAndOut(Effect):
    """Quello che esce dal foro: una punta di luce lunga e dritta che salta fuori dalla schiena, si stacca dal foro e vola via; dove è uscita resta un orlo rotto."""

    RADIUS = 6.0
    WIDTH = 1.8
    SIZE = (int(RADIUS * PPU) + 30, 44)
    ORIGIN = (12, 22)
    SECONDS = 0.42
    FLAT = True
    PREVIEW = "fire"

    def draw(self, frame):
        t = self.t
        length = self.RADIUS * PPU
        out = ease_out(clamp01(t / 0.1))
        gone = clamp01((t - 0.18) / 0.24)
        head = length * out + 6 * gone
        tail = length * 0.94 * gone ** 1.4
        if head - tail > 4:
            span = np.clip((frame.px - tail) / (head - tail), 0.0, 1.0)
            # Larga poco dopo il foro, poi una punta sola.
            shape = np.where(span < 0.2, 0.42 + 0.58 * np.sin(span / 0.2 * math.pi * 0.5), (1.0 - (span - 0.2) / 0.8) ** 0.8)
            inside = (frame.px >= tail) & (frame.px <= head)
            for share, step in ((1.0, 1), (0.84, 3), (0.62, 5), (0.34, 7)):
                frame.fill(inside & (np.abs(frame.py) <= (12.0 * (1.0 - 0.55 * gone)) * shape * share + 0.4), step, MAIN, 1.0 - gone ** 3)
            for side in (-1, 1):
                capsule(frame, tail + (head - tail) * 0.3, side * 15, tail + (head - tail) * 0.66, side * 9, 1.0, 6, MAIN, 1.0 - gone)
        # L'orlo rotto da cui è uscita.
        open_ = clamp01(t / 0.06) * (1.0 - clamp01((t - 0.2) / 0.2))
        for n in range(5):
            a = -1.25 + 0.625 * n
            frame.tri(math.cos(a + 0.24) * 6, math.sin(a + 0.24) * 8, math.cos(a - 0.24) * 6, math.sin(a - 0.24) * 8, math.cos(a) * 17 * open_, math.sin(a) * 20 * open_, 6, MAIN, open_)
        pop(frame, 1, 0, t, 17, 30.0, 0.08)


def through_bits():
    r = Rng(10031)
    out = Emitter()
    for _ in range(16):
        a = r.range(-0.6, 0.6)
        push = r.range(120, 260)
        out.add(SPARK, (6, r.range(8, 14), r.range(-3, 3)), (math.cos(a) * push, r.range(10, 70), math.sin(a) * push), r.range(0.14, 0.3), r.pick([1, 2]), step=r.pick([6, 7]))
    return out


# ---------------------------------------------------------------------------
# La planaria nella partita
# ---------------------------------------------------------------------------

class SoftHeadbutt(Effect):
    """Testata molle: la testa ce la mette lei; dove arriva, la carne si spiaccica in un cuscino solo che si gonfia, e tre onde molli escono dall'altra parte."""

    RADIUS = 0.75
    SIZE = (88, 68)
    ORIGIN = (34, 50)
    SECONDS = 0.4
    PREVIEW = "corruption"
    BITE = 0.05

    def draw(self, frame):
        u = self.t - self.BITE
        if u < 0.0:
            return
        gone = clamp01((u - 0.1) / 0.14)
        # Il cuscino: prima schiacciato contro di lui, poi torna tondo e trema.
        flat = math.cos(u * 34) * math.exp(-u * 11)
        wide, tall = 9.0 * (1.0 - 0.45 * flat), 13.0 * (1.0 + 0.3 * flat)
        away = np.sqrt(((frame.px - 1) / wide) ** 2 + ((frame.py + 15) / tall) ** 2)
        for share, step in ((1.0, 0), (0.88, 3), (0.66, 4)):
            frame.fill(away <= share, step, MAIN, 1.0 - gone)
        frame.disc(-2, -21 - 2 * flat, 2.4, 7, MAIN, 1.0 - gone)
        # Le onde molli: parentesi una dietro l'altra, sempre piu' grandi.
        for n in range(3):
            v = u - 0.035 * n
            if v <= 0.0:
                continue
            k = clamp01(v / 0.22)
            far, open_ = 9 + 7 * n + 8 * ease_out(k), 0.85 - 0.1 * n
            points = [(math.cos(a) * far, -15 + math.sin(a) * far * 1.15) for a in np.linspace(-open_, open_, 11)]
            for grow, step in ((1.0, 0), (0.0, 5 if n else 6)):
                for m, (p, q) in enumerate(zip(points, points[1:])):
                    capsule(frame, *p, *q, (2.6 - 0.5 * n) * (1.0 - 0.6 * k) * math.sin(math.pi * (m + 1) / 11) + grow, step, MAIN, 1.0 - k ** 3)
        pop(frame, 4, -15, u, 13, 22.0, 0.07)


class SoftHeadbutt3D:
    """Testata molle: il cuscino in piedi, qualche goccia di muco."""

    RADIUS = SoftHeadbutt.RADIUS
    GROUND = None
    BODY = "soft_headbutt3d_body"

    @staticmethod
    def particles():
        out = Emitter()
        burst(out, Rng(10101), GRIT, 7, 14, (30, 80), (0.2, 0.4), delay=SoftHeadbutt.BITE, step=5)
        return out


class JoinedAtTheHip(Effect):
    """Joined at the Hip: una goccia di carne cade in mezzo, si apre in tre colli con la testa che mordono, e di colpo li tira tutti in un corpo solo."""

    RADIUS = 3.7
    SIZE = (150, 130)
    ORIGIN = (75, 80)
    SECONDS = 0.78
    PREVIEW = "corruption"
    GRAB = 0.17
    SNAP = 0.34

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        gone = clamp01((t - 0.6) / 0.18)
        dashes(frame, reach, 20, 4, ease_out(clamp01(t / 0.1)) * (1.0 - clamp01((t - 0.5) / 0.15)))
        out = ease_out(clamp01((t - 0.05) / (self.GRAB - 0.05)))
        shut = clamp01((t - 0.26) / (self.SNAP - 0.26)) ** 2
        u = t - self.SNAP
        drop = clamp01(t / 0.07)
        cx, cy = 0, -14 - 30 * (1.0 - drop)
        far = reach * (0.72 * out - 0.5 * shut)
        ends = []
        for a in (-2.3, -0.62, 1.5):
            ends.append((math.cos(a) * far, math.sin(a) * far * GROUND - 11 * out - 2))
        for n in sorted(range(3), key=lambda k: ends[k][1]):
            ex, ey = ends[n]
            if out <= 0.03:
                continue
            arch = 13 * out * (1.0 - 0.8 * shut)
            points = [(cx + (ex - cx) * w, cy + (ey - cy) * w - arch * math.sin(math.pi * w)) for w in np.linspace(0.0, 1.0, 12)]
            flesh(frame, points, 4.0 + 1.2 * shut, 1.0 - gone, t, 0.2)
            for j in (3, 6, 9):
                (px, py), (qx, qy) = points[j], points[j + 1]
                long = math.hypot(qx - px, qy - py) or 1.0
                nx, ny = -(qy - py) / long * 2.6, (qx - px) / long * 2.6
                capsule(frame, px + nx, py + ny, px - nx * 0.4, py - ny * 0.4, 0.8, 0, MAIN, 1.0 - gone)
            # In punta la sua testa, a bocca aperta, che afferra e poi si lascia tirare in mezzo.
            worm(frame, ex, ey, 7.5 * out * (1.0 - 0.7 * shut), math.atan2(ey - cy, ex - cx), 0.8 * (1.0 - clamp01((t - self.GRAB) / 0.05)), 1.0 - gone, 0.0, 0.3)
        size = (6 + 2 * drop - 3.0 * out + 5.0 * shut) * (1.0 + 0.16 * math.sin(u * 32) * (1.0 - clamp01(u / 0.24)) if u > 0 else 1.0)
        for grow, step in ((1.0, 0), (0.86, 3), (0.64, 4)):
            frame.disc(cx, cy, size * grow + (0.6 if step == 0 else 0), step, MAIN, 1.0 - gone)
        frame.disc(cx - size * 0.3, cy - size * 0.36, size * 0.26, 6, MAIN, 1.0 - gone)
        if u > 0.0:
            k = clamp01(u / 0.2)
            oval(frame, cx, cy, 10 + 15 * ease_out(k), 8 + 12 * ease_out(k), 3.0 * (1.0 - k) + 0.6, 6, MAIN, 1.0 - k)
        pop(frame, cx, cy, u, 17, 30.0, 0.09)


class JoinedAtTheHip3D:
    """Joined at the Hip: i cordoni in piedi, il bordo a terra, gocce che saltano."""

    RADIUS = JoinedAtTheHip.RADIUS
    GROUND = "joined_at_the_hip3d_ground"
    BODY = "joined_at_the_hip3d_body"

    @staticmethod
    def particles():
        out = Emitter()
        burst(out, Rng(10111), GRIT, 14, 14, (40, 110), (0.25, 0.5), delay=JoinedAtTheHip.SNAP, step=5)
        return out


class OffWithHerHead(Effect):
    """Off with Her Head: una testa staccata cade a bocca spalancata, morde fino in fondo, mastica una volta e resta lì a guardarsi attorno."""

    RADIUS = 2.15
    SIZE = (96, 92)
    ORIGIN = (52, 74)
    SECONDS = 0.72
    PREVIEW = "corruption"
    BITE = 0.15

    def draw(self, frame):
        t = self.t
        go = clamp01(t / (self.BITE - 0.03)) ** 1.3
        u = t - self.BITE
        gone = clamp01((t - 0.56) / 0.16)
        shut = clamp01((t - self.BITE + 0.05) / 0.05) ** 2
        chew = 0.45 * math.sin(math.pi * clamp01((u - 0.12) / 0.14)) if u > 0.12 else 0.0
        x, y = -30 + 26 * go, -50 + 33 * go
        shake = 1.6 * math.sin(u * 80) * (1.0 - clamp01(u / 0.12)) if u > 0 else 0.0
        a = 0.95 - 0.65 * shut
        # Il moncone del collo che le va dietro, coi fili.
        neck = [(x - math.cos(a) * 15 * w - 2 * w, y - math.sin(a) * 15 * w + 1.5 * math.sin(t * 30 + w * 3)) for w in (0.35, 0.7, 1.0, 1.35)]
        if go < 1.0:
            for off in (-7, 0, 7):
                capsule(frame, x - 20 + off, y - 27 - off * 0.4, x - 11 + off, y - 14 - off * 0.4, 1.1, 6)
        worm(frame, x + shake, y, 15.5, a, max(1.0 - shut, chew), 1.0 - gone, 0.16 * math.sin(math.pi * clamp01(u / 0.12)) if u > 0 else 0.0, 0.7 * (1.0 - shut), neck)
        if u > 0.0:
            k = clamp01(u / 0.2)
            oval(frame, 5, -12, 11 + 14 * ease_out(k), 9 + 11 * ease_out(k), 3.0 * (1.0 - k) + 0.5, 6, MAIN, 1.0 - k)
        pop(frame, 7, -11, u, 18, 30.0, 0.09)


class OffWithHerHead3D:
    """Off with Her Head: la testa in piedi, gocce rosa dal morso."""

    RADIUS = OffWithHerHead.RADIUS
    GROUND = None
    BODY = "off_with_her_head3d_body"

    @staticmethod
    def particles():
        out = Emitter()
        burst(out, Rng(10121), GRIT, 13, 12, (40, 120), (0.25, 0.5), delay=OffWithHerHead.BITE, step=5)
        return out


# ---------------------------------------------------------------------------
# La fregata nella partita
# ---------------------------------------------------------------------------

class FrigateDive(Effect):
    """Picchiata: l'uccello e' lei; il disegno e' la strada del becco, una virgola di brace sola che cala, aggancia e risale dall'altra parte."""

    RADIUS = 1.45
    SIZE = (112, 84)
    ORIGIN = (54, 68)
    SECONDS = 0.42
    PREVIEW = "fire"
    BITE = 0.1

    def _spot(self, k):
        """La strada: una curva sola, giù fino al nemico e poi su."""
        return -46 + 92 * k, -13 - 46 * abs(2 * k - 1) ** 1.8

    def draw(self, frame):
        t = self.t
        go = clamp01(t / 0.2)
        gone = clamp01((t - 0.22) / 0.2)
        # La virgola di brace: sottile ai capi, larga dove morde.
        head = 0.02 + 0.98 * go
        tail = clamp01((t - 0.12) / 0.3) * 0.9
        points = [self._spot(k) for k in np.linspace(tail, max(head - 0.06, tail + 0.01), 16)]
        for wide, step in ((5.4, 2), (3.8, 4), (1.7, 6)):
            for k, (p, q) in enumerate(zip(points, points[1:])):
                capsule(frame, *p, *q, max(wide * math.sin(math.pi * (0.1 + 0.8 * k / 15)) * (1.0 - 0.4 * gone), 0.45), step, MAIN, 1.0 - gone)
        pop(frame, 0, -12, t - self.BITE, 14, 26.0, 0.08)


class FrigateDive3D:
    """Picchiata: la virgola in piedi, poche scintille."""

    RADIUS = FrigateDive.RADIUS
    GROUND = None
    BODY = "frigate_dive3d_body"

    @staticmethod
    def particles():
        r = Rng(10201)
        out = Emitter()
        for _ in range(9):
            out.add(EMBER, (r.range(-4, 6), r.range(8, 16), r.range(-3, 3)), (r.range(20, 90), r.range(20, 70), r.range(-30, 30)), r.range(0.25, 0.45), 1, step=r.pick([5, 6, 7]), delay=FrigateDive.BITE)
        return out


class DaylightRobbery(Effect):
    """Daylight Robbery: passa bassa e nera (l'uccello e' lei), con la gola accesa davanti; dietro di lei le scintille rubate si staccano da terra e la rincorrono in fila fin dentro il becco."""

    RADIUS = 13.0
    WIDTH = 1.8
    SIZE = (int(RADIUS * PPU) + 60, 72)
    ORIGIN = (24, 44)
    SECONDS = 0.78
    RUN = 0.5
    FLAT = True
    PREVIEW = "fire"

    def draw(self, frame):
        t = self.t
        length = self.RADIUS * PPU
        head = length * clamp01(t / self.RUN)
        gone = clamp01((t - 0.52) / 0.26)
        # L'aria tagliata dalle ali: un nastro nero sfrangiato, orlato di brace.
        x = frame.px
        tail = length * clamp01((t - 0.24) / 0.5)
        span = np.clip((x - tail) / max(head - tail, 1.0), 0.0, 1.0)
        half = (1.2 + 5.2 * span ** 1.4 * np.clip((1.0 - span) / 0.16, 0.0, 1.0) ** 0.5) * (1.0 + 0.18 * np.sin(x * 0.55)) * (1.0 - 0.5 * gone)
        inside = (x >= tail) & (x <= head - 6)
        away = np.abs(frame.py - 2 - 1.4 * np.sin(x * 0.07 + t * 5))
        if head - tail > 6:
            frame.fill(inside & (away <= half + 1.5), 3, MAIN, 1.0 - gone)
            frame.fill(inside & (away <= half), 0, GREY, 1.0 - gone)
            frame.fill(inside & (away <= half * 0.22), 1, MAIN, 1.0 - gone)
        # Le cose rubate: gemme accese che le corrono dietro.
        for n in range(6):
            born = 20 + length * 0.8 * n / 5
            v = t - self.RUN * born / length
            if v <= 0.0 or head <= born:
                continue
            chase = born + (head + 14 - born) * clamp01(v / 0.26) ** 1.7
            if t > self.RUN:
                chase = min(chase, length + 14)
            if clamp01(v / 0.26) >= 1.0:
                continue
            y = 2 - 12 * math.sin(math.pi * clamp01(v / 0.26)) * (1 if n % 2 else 0.6)
            capsule(frame, chase - 11 * clamp01(v / 0.1), y + 3, chase, y, 1.3, 5)
            star(frame, chase, y, 5)
            frame.disc(chase, y, 2.6, 7)
        if t < self.RUN + 0.1:
            # La gola aperta: un bagliore che le sta davanti e si gonfia a ogni cosa che inghiotte.
            lit = 1.0 - clamp01((t - self.RUN) / 0.1)
            swell = 1.0 + 0.22 * math.sin(t * 40)
            for size, step in ((7.0, 1), (5.4, 4), (3.2, 6), (1.4, 7)):
                frame.disc(head, 1, size * swell, step, MAIN, lit)


def robbery_bits():
    r = Rng(10211)
    out = Emitter()
    length = DaylightRobbery.RADIUS * PPU
    for _ in range(24):
        x = r.range(6, length)
        out.add(EMBER, (x, r.range(4, 18), r.range(-8, 8)), (r.range(60, 160), r.range(10, 50), r.range(-20, 20)), r.range(0.25, 0.5), 1, step=r.pick([5, 6, 7]), delay=x / length * DaylightRobbery.RUN)
    return out


class SpatGob(Effect):
    """Un boccone di fuoco di Cough It Up, rivolto a destra: una palla grassa che bolle, con la coda di fiamma. Si ripete."""

    SIZE = (52, 36)
    ORIGIN = (36, 18)
    SECONDS = 0.2
    FPS = 20
    RADIUS = 1.0
    PREVIEW = "fire"

    def draw(self, frame):
        n = int(self.t * self.FPS + 0.5) % 4
        for k, (off, long) in enumerate(((-6, 21), (6, 19), (0, 27))):
            blaze(frame, -2, off * 0.7, math.pi + 0.12 * (1 if off > 0 else -1 if off < 0 else 0), long, 5.0, n / 4 + k * 0.3, k)
        for grow, step, dx in ((10.5, 1, 0.0), (9.4, 3, 0.0), (7.4, 5, 0.8), (4.8, 6, 1.8), (2.6, 7, 2.6)):
            frame.disc(dx, 0.6 * math.sin(n * 1.6), grow + 0.5 * math.sin(n * 1.6 + grow), step)
        frame.glow(0, 0, 12, 0.3)


class CoughItUp(Effect):
    """Cough It Up, il foglio piatto (libreria): il soffio largo a lingue di fuoco che si apre a ventaglio e si spegne dal becco in là."""

    FLAT = True
    RADIUS = 7.0
    ANGLE = 75.0
    SIZE = (136, 156)
    ORIGIN = (12, 78)
    SECONDS = 0.7
    PREVIEW = "fire"

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        go = ease_out(clamp01(t / 0.24))
        gone = clamp01((t - 0.36) / 0.34)
        dist, a = frame.polar(0, 0)
        half = math.radians(self.ANGLE) * 0.5
        lick = 0.86 + 0.14 * np.cos(a * 17.0 + np.sin(dist * 0.12 - t * 20) * 0.9)
        edge = reach * go * lick
        near = reach * 0.9 * gone
        wide = half * (0.55 + 0.45 * np.clip(dist / reach * 1.6, 0.0, 1.0))
        for share, step, side in ((1.0, 1, 1.0), (0.93, 3, 0.95), (0.8, 4, 0.86), (0.62, 5, 0.72), (0.44, 6, 0.55), (0.26, 7, 0.36)):
            frame.fill((np.abs(a) <= wide * side) & (dist <= edge * share) & (dist >= near), step, MAIN, 1.0 - gone ** 2)


class CoughThroat(Effect):
    """La gola che si illumina dal basso e si vuota: un becco enorme di brace spalancato, solo per un attimo."""

    SIZE = (76, 64)
    ORIGIN = (38, 44)
    SECONDS = 0.4
    RADIUS = 7.0
    PREVIEW = "fire"

    def draw(self, frame):
        t = self.t
        full = ease_out(clamp01(t / 0.07)) * (1.0 - ease_out(clamp01((t - 0.1) / 0.2)))
        if full > 0.03:
            sunburst(frame, 0, -16, 24 * full, 11, t * 3, 1.0 - clamp01((t - 0.26) / 0.12), 0.62, ((1.0, 2), (0.82, 4), (0.6, 6), (0.34, 7)))
        frame.glow(0, -16, 30, 0.6 * full)


class CoughItUp3D:
    """Cough It Up: bocconi di fuoco grassi che escono a ondate e si aprono a ventaglio, ogni ondata più larga; brace e fumo dietro."""

    RADIUS = CoughItUp.RADIUS
    GROUND = None
    BODY = "cough_it_up3d_body"
    BEHIND = True
    SPOTS = [(0.0, 0.0, 0.7, 0.0, 0.0)]
    FLIER = "cough_it_up3d_one"
    FLIER_DRAG = 3.4
    FLIER_SHADOW = 8.0
    LIGHT = (1.0, 5.0, 0.08, 0.55)

    @staticmethod
    def fliers():
        r = Rng(10221)
        out = []
        for wave, (count, angle, far) in enumerate(((2, 26.0, 1.0), (3, 50.0, 0.96), (4, 72.0, 0.9))):
            late = 0.07 * wave
            out += fan(r, CoughItUp.RADIUS * PPU * far, angle, count, 0.46, CoughItUp3D.FLIER_DRAG, (11, 16), delay=(late, late + 0.02), far=(0.94, 1.0), size=(0.44, 0.6))
        return out

    @staticmethod
    def particles():
        r = Rng(10222)
        out = Emitter()
        reach = CoughItUp.RADIUS * PPU
        for _ in range(26):
            dx, dz, _ = cone_point(r, 75.0, reach)
            push = r.range(140, 330)
            out.add(FIRE, (4, r.range(8, 16), 0), (dx * push, r.range(0, 40), dz * push), r.range(0.3, 0.55), r.range(2.0, 3.6), delay=r.range(0.0, 0.18))
        for _ in range(16):
            dx, dz, away = cone_point(r, 75.0, reach, 0.3)
            out.add(EMBER, (dx * away, r.range(4, 14), dz * away), (dx * 40, r.range(20, 60), dz * 40), r.range(0.4, 0.7), 1, step=r.pick([5, 6, 7]), delay=0.1 + away / reach * 0.25)
        return out


# ---------------------------------------------------------------------------
# Il ragno palombaro nella partita
# ---------------------------------------------------------------------------

def lasso(frame, x, y, rx, ry, clock, alpha=1.0, thick=1.8, beads=7):
    """L'anello di filo d'acqua che si stringe: il filo lucido e le gocce infilate."""
    oval(frame, x, y, rx, ry, thick * 2.0, 2, MAIN, alpha)
    oval(frame, x, y, rx, ry, thick, 6, MAIN, alpha)
    for n in range(beads):
        a = clock + math.tau * n / beads
        frame.disc(x + math.cos(a) * rx, y + math.sin(a) * ry, thick * 0.95 + 0.4, 2, MAIN, alpha)
        frame.disc(x + math.cos(a) * rx, y + math.sin(a) * ry, thick * 0.95, 7, MAIN, alpha)


class SilkNet(Effect):
    """Retino: il filo d'acqua gli fa un cappio largo attorno, si stringe di colpo e lo tira su per la vita."""

    RADIUS = 0.6
    SIZE = (76, 64)
    ORIGIN = (38, 48)
    SECONDS = 0.36
    PREVIEW = "water"

    def draw(self, frame):
        t = self.t
        shut = clamp01((t - 0.05) / 0.07) ** 1.6
        u = t - 0.12
        gone = clamp01((t - 0.24) / 0.12)
        lift = 7 * ease_out(clamp01(u / 0.12)) if u > 0 else 0.0
        rx, ry = 23 - 14 * shut, 11 - 6.5 * shut
        y = -13 - lift
        # Il filo da cui pende.
        line = [(-rx * 0.72 - 30 * w, y - ry * 0.7 - 24 * w - 5 * math.sin(math.pi * w) * (1.0 - shut)) for w in np.linspace(0.0, 1.0, 9)]
        stroke(frame, line, 1.7, ((1.0, 2), (0.55, 7)), 1.0 - gone)
        for n in range(2 if shut > 0.4 else 1):
            lasso(frame, 0, y + 6 * n - 3 * shut, rx * (1.0 - 0.12 * n), ry, t * 9 + n, 1.0 - gone, 1.7)
        if u > 0.0:
            splash(frame, 0, y, 13 * (0.5 + 0.5 * ease_out(clamp01(u / 0.1))), 3.0, 7, clamp01(u / 0.14) * 0.95, 3.0, 1.0, 1.0 - clamp01((u - 0.06) / 0.1))


class SilkNet3D:
    """Retino: il cappio in piedi, gocce."""

    RADIUS = SilkNet.RADIUS
    GROUND = None
    BODY = "silk_net3d_body"

    @staticmethod
    def particles():
        out = Emitter()
        burst(out, Rng(10301), GRIT, 8, 14, (25, 75), (0.2, 0.4), delay=0.12, step=7)
        return out


class InOverYourHead(Effect):
    """In over Your Head: la campana cala dall'alto larga e tonda, si schiaccia a terra e una corona di spruzzi le salta tutto attorno; poi resta la campana vera."""

    RADIUS = 3.2
    SIZE = (164, 150)
    ORIGIN = (82, 104)
    SECONDS = 0.52
    PREVIEW = "water"
    LAND = 0.16

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        go = clamp01(t / self.LAND) ** 1.8
        u = t - self.LAND
        jolt = math.sin(u * 27) * math.exp(-u * 7) if u > 0 else 0.0
        flat = 0.3 * math.sin(math.pi * clamp01(u / 0.12)) if u > 0 else -0.12
        y = 5 - 62 * (1.0 - go)
        dashes(frame, reach, 18, 4, ease_out(clamp01(t / 0.08)) * (1.0 - clamp01(u / 0.1)))
        if u > 0.0:
            k = clamp01(u / 0.26)
            frame.ring(0, 0, reach * (0.95 + 0.35 * ease_out(k)), 3.6 * (1.0 - k) + 0.7, 6, MAIN, 1.0 - k ** 2)
            up = math.sin(math.pi * clamp01(u / 0.3))
            crown(frame, 0, 2, reach * (0.98 + 0.1 * k), 14 * up, 1.4, 12, 0.5, 1.0 - clamp01((u - 0.2) / 0.12))
        # Appena tocca terra resta la campana vera, che la disegna chi segue i suoi conti: questa se ne va.
        dome(frame, 0, y, reach * (0.95 + 0.3 * flat), 40 * (1.0 - flat), 1.0 - clamp01((u - 0.02) / 0.07), 0.25 * jolt, t, 0.3)
        if go < 1.0:
            for x in (-24, 0, 24):
                capsule(frame, x, y - 60 + abs(x) * 0.6, x, y - 48 + abs(x) * 0.6, 1.1, 6)


class InOverYourHead3D:
    """In over Your Head: la campana e la corona in piedi, il cerchio a terra, spruzzi."""

    RADIUS = InOverYourHead.RADIUS
    GROUND = "in_over_your_head3d_ground"
    BODY = "in_over_your_head3d_body"

    @staticmethod
    def particles():
        r = Rng(10311)
        out = Emitter()
        for n in range(22):
            a = math.tau * n / 22 + r.range(-0.1, 0.1)
            far = InOverYourHead.RADIUS * PPU
            out.add(GRIT, (math.cos(a) * far, 3, math.sin(a) * far), (math.cos(a) * r.range(20, 70), r.range(80, 170), math.sin(a) * r.range(20, 70)), r.range(0.35, 0.6), r.pick([1, 2]), step=r.pick([5, 6, 7]), delay=InOverYourHead.LAND)
        return out


class TakeThePlunge(Effect):
    """Take the Plunge: un tuffo a freccia dall'alto; dove entra si apre un buco nell'acqua e in mezzo sale una zampillo a ventaglio, che ricade."""

    RADIUS = 3.6
    SIZE = (172, 142)
    ORIGIN = (86, 102)
    SECONDS = 0.74
    PREVIEW = "water"
    LAND = 0.1

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        u = t - self.LAND
        go = clamp01(t / self.LAND) ** 1.4
        if u < 0.05:
            # La freccia del tuffo: una punta sola, dritta giù.
            y = -96 + 92 * go
            fade = 1.0 - clamp01(u / 0.05)
            for wide, step in ((12, 2), (8.5, 4), (4.6, 7)):
                frame.tri(-wide, y - 26, wide, y - 26, 0, y + 6 * wide / 12, step, MAIN, fade)
                frame.tri(-wide, y - 26, wide, y - 26, 0, y - 78, step, MAIN, fade * 0.9)
        if u <= 0.0:
            return
        gone = clamp01((u - 0.42) / 0.2)
        k = clamp01(u / 0.34)
        frame.ring(0, 0, reach * (0.4 + 0.72 * ease_out(k)), 4.4 * (1.0 - k) + 0.8, 6, MAIN, 1.0 - k ** 2)
        frame.ring(0, 0, reach * (0.25 + 0.5 * ease_out(clamp01((u - 0.07) / 0.34))), 2.6 * (1.0 - k) + 0.7, 5, MAIN, (1.0 - k ** 2) * (u > 0.07))
        up = math.sin(math.pi * clamp01(u / 0.4) ** 0.75)
        crown(frame, 0, 1, reach * (0.42 + 0.34 * ease_out(k)), 27 * up, 4.2, 8, 0.7, 1.0 - clamp01((u - 0.26) / 0.12))
        # Lo zampillo che sale in mezzo dopo il buco.
        rise = clamp01((u - 0.08) / 0.12)
        fall = clamp01((u - 0.3) / 0.28)
        tall = 66 * ease_out(rise) * (1.0 - 0.75 * fall ** 1.6)
        if tall > 3:
            fountain(frame, 0, 2, tall, 34 * (0.5 + 0.5 * rise) * (1.0 + 0.3 * fall), t, 1.0 - gone, fall)
        pop(frame, 0, -5, u, 20, 36.0, 0.08)


class TakeThePlunge3D:
    """Take the Plunge: lo zampillo e la corona in piedi, i cerchi a terra, spruzzi alti."""

    RADIUS = TakeThePlunge.RADIUS
    GROUND = "take_the_plunge3d_ground"
    BODY = "take_the_plunge3d_body"

    @staticmethod
    def particles():
        r = Rng(10321)
        out = Emitter()
        for _ in range(30):
            a = around(r)
            push = r.range(30, 110)
            out.add(GRIT, (math.cos(a) * 8, 6, math.sin(a) * 8), (math.cos(a) * push, r.range(110, 230), math.sin(a) * push), r.range(0.45, 0.8), r.pick([1, 2, 2]), step=r.pick([5, 6, 7]), delay=TakeThePlunge.LAND)
        dust_ring(out, r, 8, 6, (30, 60), (0.3, 0.5), (2.5, 4), delay=TakeThePlunge.LAND)
        return out


# ---------------------------------------------------------------------------
# La vespa nel duello
# ---------------------------------------------------------------------------

class LeadByTheNoseHit(Hit):
    """Lead by the Nose: una puntura in mezzo alla faccia, e gli resta un anello d'acciaio al naso; il filo si tende verso la squadra e gli tira giù la testa due volte."""

    PREVIEW = "metal"
    SIZE = (270, 190)
    ORIGIN = (160, 160)
    BITE = 0.14
    SECONDS = 1.2
    FADE = 0.24
    BEATS = (0.24, 0.54)
    NOSE = (-10.0, -84.0)

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        tug = 0.0
        for late in self.BEATS:
            v = u - late
            if v > 0.0:
                tug += 19 * ease_out(clamp01(v / 0.07)) - 11 * clamp01((v - 0.1) / 0.16)
        nx, ny = self.NOSE[0] - tug, self.NOSE[1] + tug * 0.7
        go = clamp01(t / self.BITE) ** 1.5
        leave = ease_out(clamp01((u - 0.05) / 0.14))
        if leave < 1.0:
            x = -118 + (self.NOSE[0] + 8 + 118) * go - 70 * leave
            y = -112 + (self.NOSE[1] + 112) * go - 34 * leave
            sting(frame, x, y, 0.27, 104, 7.0, alpha * (1.0 - leave ** 2), -0.12, 4, 1 if 0 < u < 0.06 else 0)
        if u > 0.03:
            r = 21 * ease_out(clamp01((u - 0.03) / 0.1))
            pull = clamp01((u - 0.1) / 0.1)
            slack = 26 * (1.0 - clamp01((u - self.BEATS[0]) / 0.05)) + 12 * math.sin(math.pi * clamp01((u - self.BEATS[0] - 0.12) / (self.BEATS[1] - self.BEATS[0] - 0.12)))
            ax, ay = nx - r * 0.72, ny + r * 1.25
            hx, hy = -152, -46
            line = [(ax + (hx - ax) * w * pull, ay + (hy - ay) * w * pull + slack * math.sin(math.pi * w)) for w in np.linspace(0.0, 1.0, 18)]
            stroke(frame, line, 3.0, ((1.0, 0), (0.62, 5), (0.24, 7)), alpha)
            # L'anello: grosso, con la luce che ci gira.
            for grow, step in ((9.6, 0), (6.8, 3), (4.6, 5), (1.8, 7)):
                oval(frame, nx, ny + r * 0.7, r * (0.9 - 0.004 * tug), r, grow, step, MAIN, alpha)
            shine = t * 7.0
            frame.disc(nx + math.cos(shine) * r * 0.9, ny + r * 0.7 + math.sin(shine) * r, 3.0, 7, MAIN, alpha)
        pop(frame, *self.NOSE, u, 26, 46.0, 0.1)
        for late in self.BEATS:
            v = u - late
            if 0.0 < v < 0.14:
                for off in (-14, 0, 14):
                    capsule(frame, nx + 24 + 90 * v, ny + 8 + off, nx + 44 + 170 * v, ny + 4 + off * 1.2, 1.8, 6, MAIN, alpha * (1.0 - v / 0.14))
            pop(frame, nx - 14, ny + 26, v, 15, 30.0, 0.08)

    @staticmethod
    def particles():
        return join(spray(10411, 12, -10, 84, (30, 110), (10, 90), LeadByTheNoseHit.BITE, life=(0.2, 0.4)),
                    *[spray(10412 + n, 8, -26, 64, (20, 80), (10, 80), LeadByTheNoseHit.BITE + late, side=-60.0, life=(0.2, 0.4)) for n, late in enumerate(LeadByTheNoseHit.BEATS)])


class StraightToThePointHit(Hit):
    """Straight to the Point: una lancia d'acciaio lunga quanto lui gli passa da parte a parte, si volta e ripassa, tre volte; a ogni passaggio resta un buco di luce."""

    PREVIEW = "metal"
    SIZE = (290, 180)
    ORIGIN = (145, 152)
    BITE = 0.12
    SECONDS = 1.15
    FADE = 0.24
    BEATS = (0.22, 0.44)
    PASSES = ((-1, -56, -2), (1, -82, 6), (-1, -30, 4))
    # Dove resta il buco, di traverso: non uno sopra l'altro.
    HOLES = (-13.0, 11.0, 5.0)

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        for n, (side, y, dip) in enumerate(self.PASSES):
            v = u - (0.0 if n == 0 else self.BEATS[n - 1])
            if v < -self.BITE:
                continue
            go = (v + self.BITE) / (self.BITE * 2.0)
            way = -side
            head = side * 145 + way * 290 * min(go, 1.0)
            slope = dip / 145.0 * way
            # La fessura che le resta dietro, da parte a parte.
            close = clamp01((v - 0.04) / 0.26)
            begin, end = side * 138, side * 138 + way * 276 * clamp01(go)
            if close < 1.0 and abs(end - begin) > 6:
                gash(frame, begin, y + slope * begin * way, end, y + slope * end * way, 13 * (1.0 - 0.8 * close), 0, 1.0, 0.92 * close ** 1.6, alpha, ((1.0, 1), (0.66, 5), (0.3, 7)))
            if go < 1.25:
                over = 145 * clamp01((go - 1.0) / 0.25)
                hx = head + way * over
                a = math.atan2(slope * way, way)
                for off in (-1, 1):
                    wings(frame, hx - way * 62, y + slope * (hx - way * 62) * way, a, 84, 17.0, off, alpha)
                sting(frame, hx, y + slope * hx * way, a, 126, 11.0, alpha, 0.0, 0, 1 if abs(v) < 0.05 else 0)
            spot = self.HOLES[n]
            if v > 0.0:
                # Il buco: scuro attorno, luce dentro.
                r = 9.5 * (1.0 - 0.2 * clamp01(v / 0.6))
                oval(frame, spot, y, r, r * 1.2, 6.0, 0, MAIN, alpha)
                frame.disc(spot, y, r * 0.8, 7, MAIN, alpha)
                k = clamp01(v / 0.2)
                oval(frame, spot, y, 14 + 30 * ease_out(k), 16 + 34 * ease_out(k), 4.6 * (1.0 - k) + 0.6, 6, MAIN, alpha * (1.0 - k))
                frame.glow(spot, y, 26, 0.4 * (1.0 - clamp01(v / 0.7)))
            pop(frame, spot, y, v, 30, 54.0, 0.1)

    @staticmethod
    def particles():
        return join(*[spray(10421 + n, 16, 2, -y, (30, 110), (10, 100), StraightToThePointHit.BITE + (0.0 if n == 0 else StraightToThePointHit.BEATS[n - 1]), side=-150.0 * side, life=(0.2, 0.42), size=(1, 2)) for n, (side, y, _dip) in enumerate(StraightToThePointHit.PASSES)])


# ---------------------------------------------------------------------------
# La planaria nel duello
# ---------------------------------------------------------------------------

class JoinedAtTheHipHit(Hit):
    """Joined at the Hip: tre cordoni di carne lunghi gli si attorcigliano attorno ai fianchi e si fondono in una cintura sola, che stringe e pulsa."""

    PREVIEW = "corruption"
    SIZE = (280, 180)
    ORIGIN = (166, 150)
    BITE = 0.16
    SECONDS = 1.3
    FADE = 0.28
    BEATS = (0.3, 0.58)
    HIP = -44.0

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        out = ease_out(clamp01(t / self.BITE))
        wrap = ease_out(clamp01(u / 0.22))
        squeeze = 0.0
        for late in self.BEATS:
            v = u - late
            if v > 0.0:
                squeeze = max(squeeze, math.sin(math.pi * clamp01(v / 0.24)))
        wide = 38 - 7 * squeeze
        # Il giro dietro, poi i cordoni che arrivano, poi il giro davanti.
        for front in (False, True):
            for n, off in enumerate((-15, 0, 14)):
                late = 0.05 * n
                turn = clamp01((u - late) / 0.2)
                if turn > 0.0:
                    points = []
                    for w in np.linspace(0.0, 1.0, 26):
                        a = math.pi + math.tau * w * turn
                        if (math.sin(a) >= 0.0) == (not front):
                            points.append((2 + math.cos(a) * wide * (1.0 + 0.06 * n), self.HIP + off * (1.0 - 0.45 * wrap) - math.sin(a) * 9 * -1.0 * (1 if front else -1) * (1 if front else -1)))
                        elif len(points) > 1:
                            flesh(frame, points, 8.4 + 2.2 * squeeze if front else 6.8, alpha, t, 0.3)
                            points = []
                        else:
                            points = []
                    if len(points) > 1:
                        flesh(frame, points, 8.4 + 2.2 * squeeze if front else 6.8, alpha, t, 0.3)
            if not front:
                for n, (sy, off) in enumerate(((-88, -15), (-46, 0), (-8, 14))):
                    late = 0.03 * n
                    k = ease_out(clamp01((t - late) / (self.BITE - 0.02)))
                    if k <= 0.03:
                        continue
                    ex, ey = 2 - wide, self.HIP + off * (1.0 - 0.45 * wrap)
                    sx = -160
                    points = []
                    for w in np.linspace(0.0, 1.0, 20):
                        q = w * k
                        points.append((sx + (ex - sx) * q, sy + (ey - sy) * q + (9 - 7 * squeeze) * math.sin(q * 8 - t * 12 + n * 2) * (1.0 - q)))
                    flesh(frame, points, 7.6 + 1.4 * squeeze, alpha, t + n, 0.5)
                    # Le fasce scure: e' il corpo della planaria, non una corda.
                    for j in range(2, len(points) - 1, 4):
                        (px, py), (qx, qy) = points[j], points[j + 1]
                        lx, ly = (qx - px), (qy - py)
                        long = math.hypot(lx, ly) or 1.0
                        capsule(frame, px - ly / long * 5, py + lx / long * 5, px + ly / long * 1.5, py - lx / long * 1.5, 1.5, 0, MAIN, alpha)
                    # In punta la sua testa, che arriva ridendo e poi sparisce dietro la schiena.
                    if u < 0.1:
                        (px, py), (qx, qy) = points[-3], points[-1]
                        worm(frame, qx, qy, 14.0 * (1.0 - clamp01((u - 0.02) / 0.08)), math.atan2(qy - py, qx - px), 0.7 if u < 0.0 else 0.2, alpha, 0.0, 0.4)
        if u > 0.16:
            # In mezzo rispunta una testa sola: si appoggia al suo petto e non si stacca piu'.
            r = 17 * ease_out(clamp01((u - 0.16) / 0.12)) * (1.0 + 0.12 * squeeze)
            x, y = -10, self.HIP + 3
            worm(frame, x, y, r, 0.1 + 0.12 * math.sin(t * 6), 0.0, alpha, -0.12 * squeeze, 0.15 * math.sin(t * 9))
        pop(frame, -30, self.HIP, u, 24, 44.0, 0.1)
        for late in self.BEATS:
            v = u - late
            if 0.0 < v < 0.26:
                k = v / 0.26
                oval(frame, 2, self.HIP, 44 + 30 * ease_out(k), 24 + 22 * ease_out(k), 4.6 * (1.0 - k) + 0.6, 6, MAIN, alpha * (1.0 - k))

    @staticmethod
    def particles():
        return join(spray(10431, 14, -26, 44, (30, 110), (10, 100), JoinedAtTheHipHit.BITE, kind=GRIT, steps=(4, 5, 7), life=(0.3, 0.55), size=(2, 2, 3)),
                    *[spray(10432 + n, 12, 0, 44, (40, 120), (10, 90), JoinedAtTheHipHit.BITE + late, kind=GRIT, steps=(4, 5, 7), life=(0.3, 0.55), size=(1, 2, 2)) for n, late in enumerate(JoinedAtTheHipHit.BEATS)])


class JoinedAtTheHipAnswer(Hit):
    """Il colpo del boss che gli torna addosso lungo il cordone: una bolla corre nella carne tesa e gli scoppia sul fianco."""

    PREVIEW = "corruption"
    SIZE = (240, 150)
    ORIGIN = (150, 122)
    BITE = 0.07
    SECONDS = 0.44
    FADE = 0.16

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        run = clamp01(t / self.BITE)
        shake = 5 * math.sin(u * 60) * (1.0 - clamp01(u / 0.25)) if u > 0 else 0.0
        points = [(-146 + 128 * w, -58 + 14 * w + shake * math.sin(math.pi * w)) for w in np.linspace(0.0, 1.0, 18)]
        flesh(frame, points, 8.0, alpha, t, 0.2)
        if u < 0.0:
            x, y = -146 + 128 * run, -58 + 14 * run
            for grow, step in ((19, 0), (17, 4), (11, 6), (5, 7)):
                frame.disc(x, y, grow, step, MAIN, alpha)
        else:
            k = clamp01(u / 0.2)
            splash(frame, -12, -46, 42 * (0.55 + 0.45 * ease_out(k)), 5.0, 8, clamp01((k - 0.2) / 0.8) * 0.96, 8 * k, 1.0, alpha * (1.0 - clamp01((k - 0.7) / 0.3)))
        pop(frame, -12, -46, u, 28, 50.0, 0.1)

    @staticmethod
    def particles():
        return spray(10441, 14, -12, 46, (50, 150), (10, 110), 0.07, kind=GRIT, steps=(4, 5, 7), life=(0.2, 0.4), size=(2, 2, 3))


class OffWithHerHeadHit(Hit):
    """Off with Her Head: tre teste staccate, grandi quanto il suo busto, gli arrivano addosso a bocca aperta una dopo l'altra e non mollano: spalla, fianco e in mezzo al petto."""

    PREVIEW = "corruption"
    SIZE = (290, 220)
    ORIGIN = (148, 178)
    BITE = 0.15
    SECONDS = 1.3
    FADE = 0.24
    BEATS = (0.2, 0.4)
    # Dove morde (la bocca), da che parte arriva, quanto è grande.
    HEADS = ((-6, -96, -1, 24.0, 0.3), (18, -50, 1, 27.0, -0.1), (-16, -36, -1, 31.0, 0.05))

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        for n, (mx, my, side, r, tilt) in enumerate(self.HEADS):
            v = u - (0.0 if n == 0 else self.BEATS[n - 1])
            if v < -self.BITE:
                continue
            go = clamp01((v + self.BITE) / (self.BITE - 0.02)) ** 1.4
            shut = clamp01((v + 0.05) / 0.05) ** 2
            chew = 0.0
            for late in (0.17, 0.38):
                if v > late:
                    chew = max(chew, 0.4 * math.sin(math.pi * clamp01((v - late) / 0.13)))
            shake = 3.0 * math.sin(v * 70) * (1.0 - clamp01(v / 0.16)) if v > 0 else 0.0
            # La testa sta fuori, i denti dentro.
            hx, hy = mx + side * r * 0.75, my
            x = hx + side * 118 * (1.0 - go) + shake
            y = hy - 46 * math.sin(math.pi * go * 0.5 + math.pi * 0.5) * (1.0 - go) - 26 * math.sin(math.pi * go)
            a = tilt if side < 0 else math.pi - tilt
            wag = math.sin(t * 16 + n)
            neck = [(x + side * r * (0.75 * w), y + r * (0.3 * w * w) + r * 0.22 * wag * w) for w in (0.8, 1.4, 2.0, 2.5)]
            if go < 1.0:
                for off in (-0.7, 0.0, 0.7):
                    capsule(frame, x + side * r * 1.6, y + off * r, x + side * r * 2.7, y + off * r * 1.1, 2.0, 6, MAIN, alpha)
            worm(frame, x, y, r, a, max(1.0 - shut, chew), alpha, 0.14 * math.sin(math.pi * clamp01(v / 0.14)) if v > 0 else 0.0, 0.8 * (1.0 - shut) + 0.12 * wag, neck)
            pop(frame, mx, my, v, 28, 50.0, 0.1)

    @staticmethod
    def particles():
        return join(*[spray(10451 + n, 15, mx, -my, (50, 150), (10, 120), OffWithHerHeadHit.BITE + (0.0 if n == 0 else OffWithHerHeadHit.BEATS[n - 1]), kind=GRIT, steps=(4, 5, 7), life=(0.3, 0.6), size=(2, 2, 3)) for n, (mx, my, _side, _r, _tilt) in enumerate(OffWithHerHeadHit.HEADS)])


# ---------------------------------------------------------------------------
# La fregata nel duello
# ---------------------------------------------------------------------------

def prize(frame, x, y, r, clock, alpha=1.0):
    """Quello che gli ha rubato: una fiamma viva, tonda, con la luce dentro."""
    blaze(frame, x, y, -math.pi / 2 + 0.2 * math.sin(clock * 9), r * 2.5, r * 0.74, clock * 2.2, 1, alpha)
    for grow, step in ((1.25, 0), (1.0, 4), (0.74, 6), (0.44, 7)):
        frame.disc(x, y, r * grow, step, MAIN, alpha)
    frame.glow(x, y, r * 4.0, 0.6 * alpha)


class DaylightRobberyHit(Hit):
    """Daylight Robbery: la fregata, larga quanto lui, gli passa davanti al petto e col becco gli strappa via una fiamma; se ne va in alto, e a lui resta la sagoma vuota."""

    PREVIEW = "fire"
    SIZE = (290, 210)
    ORIGIN = (146, 176)
    BITE = 0.16
    SECONDS = 1.1
    FADE = 0.24
    HEART = (0.0, -58.0)

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        hx, hy = self.HEART
        s = 58.0
        go = clamp01(t / self.BITE)
        away = clamp01(u / 0.36)
        # Lei: arriva bassa da sinistra, aggancia col becco e risale a destra.
        if u <= 0.0:
            x, y = -190 + (hx - s * 1.2 + 190) * go, hy + 2 - 34 * (1.0 - go) ** 2
            dive = 0.3 * (1.0 - go)
        else:
            k = away ** 1.25
            x, y = hx - s * 1.2 + 250 * k, hy + 2 - 92 * k ** 1.7
            dive = -0.5 * clamp01(k * 2.2)
        # Il posto vuoto: la sagoma della fiamma, nera, col bordo che si sbriciola.
        if u > 0.0:
            left = alpha * (1.0 - clamp01((u - 0.62) / 0.2))
            for grow, step, ramp in ((1.35, 5, MAIN), (1.1, 0, GREY)):
                r = 13.0 * grow
                frame.disc(hx, hy, r, step, ramp, left)
                frame.tri(hx - r * 0.86, hy - r * 0.5, hx + r * 0.86, hy - r * 0.5, hx + 3, hy - r * 2.5, step, ramp, left)
            for n in range(5):
                a = math.tau * n / 5 + 0.4
                capsule(frame, hx + math.cos(a) * 21, hy + math.sin(a) * 21, hx + math.cos(a) * (25 + 10 * clamp01(u / 0.15)), hy + math.sin(a) * (25 + 10 * clamp01(u / 0.15)), 1.8, 6, MAIN, left * (1.0 - clamp01((u - 0.1) / 0.2)))
            # Il filo di brace teso fra lui e quello che gli ha preso.
            if away < 1.0:
                bx, by = x + s * 1.24 * math.cos(dive), y + s * 1.24 * math.sin(dive)
                points = [(hx + (bx - hx) * w, hy + (by - hy) * w + 14 * math.sin(math.pi * w)) for w in np.linspace(0.0, 1.0, 14)]
                stroke(frame, points, 6.5 * (1.0 - away) + 1.0, ((1.0, 2), (0.66, 4), (0.3, 7)), alpha * (1.0 - away ** 3), -0.2)
        else:
            prize(frame, hx, hy, 9.0 * go, t, alpha * go)
        if away < 1.0:
            for off in (-26, -4, 18):
                capsule(frame, x - s * 1.5, y + off, x - s * 2.2, y + off * 1.1 - 40 * math.sin(dive), 2.2, 5, MAIN, alpha * (1.0 - clamp01((away - 0.7) / 0.3)))
            frigate(frame, x, y, s, math.sin(t * 22) * 0.75 + 0.15, alpha * (1.0 - clamp01((away - 0.86) / 0.14)), dive, 0.5)
            if u > 0.0:
                bx = x + s * (1.3 * math.cos(dive) - 0.08 * math.sin(dive))
                by = y + s * (1.3 * math.sin(dive) + 0.08 * math.cos(dive))
                prize(frame, bx, by, 13.0, t, alpha * (1.0 - clamp01((away - 0.86) / 0.14)))
        pop(frame, hx, hy, u, 32, 60.0, 0.11)

    @staticmethod
    def particles():
        return join(spray(10461, 20, 0, 58, (30, 120), (20, 120), DaylightRobberyHit.BITE, kind=EMBER, steps=(5, 6, 7), side=70.0, life=(0.3, 0.6)),
                    spray(10462, 14, 0, 60, (40, 140), (10, 110), DaylightRobberyHit.BITE, side=60.0, life=(0.2, 0.4), size=(1, 2)))


class CoughItUpHit(Hit):
    """Cough It Up: cinque bocconi di fuoco, sputati uno dietro l'altro e ognuno più grosso del primo, gli si spiaccicano addosso; l'ultimo lo avvolge tutto."""

    PREVIEW = "fire"
    SIZE = (290, 210)
    ORIGIN = (158, 174)
    BITE = 0.14
    SECONDS = 1.35
    FADE = 0.26
    BEATS = (0.15, 0.3, 0.45, 0.62)
    SPOTS = ((-8, -48, 11.0), (8, -76, 12.5), (-6, -30, 14.0), (6, -62, 16.0), (0, -50, 24.0))

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        # Le fiamme che gli restano addosso crescono a ogni boccone.
        for n, (x, y, r) in enumerate(self.SPOTS):
            v = u - (0.0 if n == 0 else self.BEATS[n - 1])
            if v > 0.0:
                burn = ease_out(clamp01(v / 0.1)) * (1.0 - 0.35 * clamp01((v - 0.3) / 0.5))
                many = 7 if n == 4 else 3
                for k in range(many):
                    off = (k - (many - 1) / 2) * r * (0.8 if n < 4 else 0.62)
                    tall = r * (2.3 - 0.9 * abs(k - (many - 1) / 2) / max((many - 1) / 2, 1)) * burn * (1.35 if n == 4 else 1.0)
                    blaze(frame, x + off, y + r * (0.7 if n < 4 else 1.5), -math.pi / 2 + off * 0.008, tall, r * 0.42, t * 2.4 + k * 0.37, k + n, alpha)
        for n, (x, y, r) in enumerate(self.SPOTS):
            v = u - (0.0 if n == 0 else self.BEATS[n - 1])
            if v < -self.BITE:
                continue
            if v < 0.0:
                go = (v + self.BITE) / self.BITE
                px = -150 + (x - 10 + 150) * go
                py = -70 + (y + 70) * go - 13 * math.sin(math.pi * go)
                a = math.pi + math.atan2(-(y + 70), x + 140)
                for k, off in enumerate((-0.55, 0.55, 0.0)):
                    blaze(frame, px - r * 0.2, py + off * r, a, r * (2.4 if off else 3.3), r * 0.55, t * 5 + k * 0.3, k, alpha)
                for grow, step, dx in ((1.0, 1, 0.0), (0.88, 3, 0.0), (0.7, 5, 0.1), (0.46, 6, 0.2), (0.25, 7, 0.28)):
                    frame.disc(px + dx * r, py, r * grow, step, MAIN, alpha)
                frame.glow(px, py, r * 2.6, 0.5)
            else:
                k = clamp01(v / 0.22)
                sunburst(frame, x, y, r * (2.5 + 0.5 * ease_out(k)) * (1.0 - 0.5 * k), 11, n * 0.7, alpha * (1.0 - clamp01((k - 0.45) / 0.4)), 0.56, ((1.0, 2), (0.84, 4), (0.62, 6), (0.36, 7)))
                pop(frame, x, y, v, 20 + 3 * n, 44.0 + 8 * n, 0.09)

    @staticmethod
    def particles():
        return join(*[spray(10471 + n, 10 + 5 * n, x, -y, (40, 130 + 15 * n), (10, 120), CoughItUpHit.BITE + (0.0 if n == 0 else CoughItUpHit.BEATS[n - 1]), side=50.0, kind=EMBER if n % 2 else SPARK, life=(0.25, 0.55), size=(1, 2)) for n, (x, y, _r) in enumerate(CoughItUpHit.SPOTS)])


# ---------------------------------------------------------------------------
# Il ragno palombaro nel duello
# ---------------------------------------------------------------------------

class InOverYourHeadHit(Hit):
    """In over Your Head: una campana d'acqua più alta di lui gli cala addosso e lo chiude dentro; gli balla attorno, e a terra si apre una corona di spruzzi."""

    PREVIEW = "water"
    SIZE = (240, 230)
    ORIGIN = (120, 194)
    BITE = 0.17
    SECONDS = 1.3
    FADE = 0.28

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        go = clamp01(t / self.BITE) ** 1.9
        flat = 0.17 * math.sin(math.pi * clamp01(u / 0.16)) if u > 0 else -0.06
        jolt = math.sin(u * 15) * math.exp(-u * 3.0) if u > 0 else 0.0
        y = 3 - 150 * (1.0 - go)
        if u > 0.0:
            up = math.sin(math.pi * clamp01(u / 0.42) ** 0.8)
            crown(frame, 0, 2, 76 + 14 * clamp01(u / 0.42), 34 * up, 2.4, 11, 0.42, alpha * (1.0 - clamp01((u - 0.32) / 0.12)), 0.3)
        dome(frame, 0, y, 66 * (1.0 + 0.5 * flat), 132 * (1.0 - flat), alpha, 0.4 * jolt, t, 0.3, 5, 0.12)
        # Le bolle d'aria che gli escono e salgono dentro la campana.
        if u > 0.1:
            for n in range(9):
                k = ((u - 0.1) * 1.5 + n * 0.19) % 1.0
                bx = (-26 + 52 * ((n * 0.618) % 1.0)) + 4 * math.sin(t * 8 + n)
                by = -20 - 88 * k
                r = 2.6 + 2.4 * ((n * 0.37) % 1.0)
                frame.disc(bx, by, r, 6, MAIN, alpha)
                frame.disc(bx, by, r - 1.3, 3, MAIN, alpha)
                frame.disc(bx - r * 0.3, by - r * 0.3, 0.9, 7, MAIN, alpha)
        if go < 1.0:
            for x in (-44, -15, 15, 44):
                capsule(frame, x, y - 150 + abs(x) * 0.6, x, y - 122 + abs(x) * 0.6, 2.2, 6, MAIN, alpha)
        pop(frame, -56, -4, u, 22, 40.0, 0.09)
        pop(frame, 56, -4, u, 22, 40.0, 0.09)

    @staticmethod
    def particles():
        r = Rng(10481)
        out = Emitter()
        for _ in range(34):
            side = r.sign()
            out.add(GRIT, (side * r.range(50, 74), 4, r.range(-20, 20)), (side * r.range(20, 120), r.range(90, 230), r.range(-60, 60)), r.range(0.4, 0.75), r.pick([2, 2, 3]), step=r.pick([5, 6, 7]), delay=InOverYourHeadHit.BITE)
        return out


class TakeThePlungeHit(Hit):
    """Take the Plunge: tre tuffi a freccia dall'alto, ognuno più in fondo: testa, petto, terra; all'ultimo l'acqua gli esplode attorno a ventaglio."""

    PREVIEW = "water"
    SIZE = (260, 232)
    ORIGIN = (130, 196)
    BITE = 0.13
    SECONDS = 1.35
    FADE = 0.26
    BEATS = (0.22, 0.46)
    DIVES = ((-12, -90, 0.8), (12, -58, 1.0), (0, -6, 1.45))

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        for n, (x, y, size) in enumerate(self.DIVES):
            v = u - (0.0 if n == 0 else self.BEATS[n - 1])
            if v < -self.BITE:
                continue
            last = n == 2
            if last and v > 0.0:
                # Lo zampillo: largo quanto lui, dietro la corona.
                rise = ease_out(clamp01(v / 0.12))
                fall = clamp01((v - 0.26) / 0.4)
                fountain(frame, 0, 2, 150 * rise * (1.0 - 0.6 * fall ** 1.7), 74 * (0.5 + 0.5 * rise) * (1.0 + 0.2 * fall), t, alpha, fall, 7)
                crown(frame, 0, 2, 52 + 34 * ease_out(clamp01(v / 0.4)), 52 * math.sin(math.pi * clamp01(v / 0.5) ** 0.75), 5.1, 9, 0.6, alpha * (1.0 - clamp01((v - 0.36) / 0.14)), 0.3)
            if v < 0.07:
                go = clamp01((v + self.BITE) / self.BITE) ** 1.3
                tip = -214 + (y + 214) * go
                fade = alpha * (1.0 - clamp01(v / 0.07))
                for wide, step in ((17, 1), (13, 3), (8.4, 5), (3.6, 7)):
                    wide *= size
                    frame.tri(x - wide, tip - 36 * size, x + wide, tip - 36 * size, x, tip + 5, step, MAIN, fade)
                    frame.tri(x - wide, tip - 36 * size, x + wide, tip - 36 * size, x, tip - 128 * size, step, MAIN, fade)
            if v > 0.0 and not last:
                k = clamp01(v / 0.3)
                splash(frame, x, y, 46 * size * (0.5 + 0.5 * ease_out(clamp01(v / 0.1))), 2.0 + n, 9, clamp01((k - 0.15) / 0.75) * 0.96, 12 * k, 1.0, alpha * (1.0 - clamp01((k - 0.7) / 0.3)))
            pop(frame, x, y, v, 28 + 6 * n, 54.0, 0.1)

    @staticmethod
    def particles():
        return join(*[spray(10491 + n, 16, x, -y, (40, 130), (40, 170), TakeThePlungeHit.BITE + (0.0 if n == 0 else TakeThePlungeHit.BEATS[n - 1]), kind=GRIT, steps=(5, 6, 7), life=(0.35, 0.65), size=(2, 2, 3)) for n, (x, y, _s) in enumerate(TakeThePlungeHit.DIVES)],
                    spray(10499, 28, 0, 20, (60, 190), (120, 280), TakeThePlungeHit.BITE + TakeThePlungeHit.BEATS[1], kind=GRIT, steps=(5, 6, 7), life=(0.5, 0.9), size=(2, 3, 3)))


# ---------------------------------------------------------------------------
# Le tabelle per il forno
# ---------------------------------------------------------------------------

TEN_SHEETS = (_parts("wasp_stab", WaspStab, False) | _parts("soft_headbutt", SoftHeadbutt, False) | _parts("frigate_dive", FrigateDive, False) | _parts("silk_net", SilkNet, False)
              | _parts("lead_by_the_nose", LeadByTheNose, False) | {"straight_to_the_point": StraightToThePoint, "through_and_out": ThroughAndOut}
              | _parts("joined_at_the_hip", JoinedAtTheHip) | _parts("off_with_her_head", OffWithHerHead, False)
              | {"daylight_robbery": DaylightRobbery, "cough_it_up": CoughItUp, "cough_it_up3d_body": CoughThroat, "cough_it_up3d_one": SpatGob}
              | _parts("in_over_your_head", InOverYourHead) | _parts("take_the_plunge", TakeThePlunge))
TEN_VOLUMES = {
    "wasp_stab3d": WaspStab3D, "soft_headbutt3d": SoftHeadbutt3D, "frigate_dive3d": FrigateDive3D, "silk_net3d": SilkNet3D,
    "lead_by_the_nose3d": LeadByTheNose3D,
    "straight_to_the_point3d": span_volume("StraightToThePoint3D", "Straight to the Point: la lancia a mezz'aria, lunga quanto il volo.", "straight_to_the_point", StraightToThePoint.RADIUS, 12.0, 6.0, straight_bits),
    "through_and_out3d": span_volume("ThroughAndOut3D", "Quello che esce dal foro: la punta di luce a mezz'aria.", "through_and_out", ThroughAndOut.RADIUS, 13.0, 5.0, through_bits),
    "joined_at_the_hip3d": JoinedAtTheHip3D, "off_with_her_head3d": OffWithHerHead3D,
    "daylight_robbery3d": span_volume("DaylightRobbery3D", "Daylight Robbery: il passaggio basso, in piedi lungo la strada.", "daylight_robbery", DaylightRobbery.RADIUS, 13.0, 9.0, robbery_bits),
    "cough_it_up3d": CoughItUp3D, "in_over_your_head3d": InOverYourHead3D, "take_the_plunge3d": TakeThePlunge3D,
}
TEN_LINKS = {"signatures/%s" % name: name for name in ("lead_by_the_nose", "straight_to_the_point", "joined_at_the_hip", "off_with_her_head", "daylight_robbery", "cough_it_up", "in_over_your_head", "take_the_plunge")}
TEN_EXTRA_LIBRARY = ["wasp_stab", "soft_headbutt", "frigate_dive", "silk_net", "through_and_out"]
TEN_HITS = {
    "signatures/lead_by_the_nose": ("lead_by_the_nose_hit", LeadByTheNoseHit, "PULL"),
    "signatures/straight_to_the_point": ("straight_to_the_point_hit", StraightToThePointHit, "TWIST"),
    "signatures/joined_at_the_hip": ("joined_at_the_hip_hit", JoinedAtTheHipHit, "SQUEEZE"),
    "signatures/off_with_her_head": ("off_with_her_head_hit", OffWithHerHeadHit, "TWIST"),
    "signatures/daylight_robbery": ("daylight_robbery_hit", DaylightRobberyHit, "TWIST"),
    "signatures/cough_it_up": ("cough_it_up_hit", CoughItUpHit, "PUSH"),
    "signatures/in_over_your_head": ("in_over_your_head_hit", InOverYourHeadHit, "TRIP"),
    "signatures/take_the_plunge": ("take_the_plunge_hit", TakeThePlungeHit, "PRESS"),
}
TEN_MOMENTS = {"answer_sheet": {"signatures/joined_at_the_hip": ("joined_at_the_hip_answer", JoinedAtTheHipAnswer, None)}}
