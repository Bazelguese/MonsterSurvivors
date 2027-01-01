"""I disegni della megattera, del granchio scultore, del ratto canguro e del serpente delle correnti
(tools/line_data.py), per il forno.

Stesse regole di tools/vfx_new_lines.py, che in fondo prende le tabelle di qui: niente di
gigante nella partita, ogni cosa in proporzione ai mostri; poi i colpi del duello, in scala
col boss. Riva della marea, castello, riga nella sabbia, rimbalzi e perla, che restano sul campo,
li disegna tools/sign_sprites.py.
"""

import math
from contextlib import contextmanager

import numpy as np

from vfx_core import *  # noqa: F401,F403 - gli strumenti di disegno
from vfx_duel import CHEST, Hit, clamp01, gash, join, oval, pop, spray
from vfx_group_eight import bubble, burst_bubble, sunburst
from vfx_group_five import _parts, puff
from vfx_group_four import dashes, stroke, swirl
from vfx_group_one import crown, facet, petal, splash
from vfx_group_three import boulder
from vfx_line_volumes import burst, cone_point, dust_ring, fan, grit_up
from vfx_lines import Effect, capsule, star
from vfx_moves import span_volume
from vfx_volume import Emitter, around


# ---------------------------------------------------------------------------
# Pezzi
# ---------------------------------------------------------------------------

@contextmanager
def laid(frame):
    """Quello che si disegna qui dentro è steso a terra. Dà la funzione che porta una profondità nel disegno."""
    top = hasattr(frame, "begin_ground")
    if top:
        frame.begin_ground()
    flat = top and frame.part == "ground"
    yield (lambda y: y) if flat else (lambda y: y * GROUND)
    if top:
        frame.end_ground()


def smooth(k):
    k = clamp01(k)
    return k * k * (3.0 - 2.0 * k)


def foam(frame, points, half, alpha=1.0, seed=0, gap=3):
    """La schiuma: palline bianche di misura diversa lungo una linea, con l'ombra sotto."""
    for grow, step, down in ((1.35, 4, 0.8), (1.0, 7, 0.0)):
        for k, (x, y) in enumerate(points):
            if k % gap == 0:
                frame.disc(x, y + down, max(half * (0.6 + 0.4 * abs(math.sin(k * 1.7 + seed))) * grow, 0.6), step, MAIN, alpha)


def breaker(frame, x, tall, way, clock, alpha=1.0, tail=110.0, foot=6.0, curl=1.0):
    """Un'onda di profilo che corre verso way: la schiena lunga, la faccia ripida, la cresta che si arriccia in avanti."""
    if tall < 3.0:
        return
    s = (frame.px - x) * way
    back = np.clip(1.0 + s / tail, 0.0, 1.0) ** 1.7
    face = np.clip(1.0 - (s / (tall * 0.34)) ** 2, 0.0, 1.0)
    h = tall * np.where(s < 0.0, back, face * 0.9 + 0.1 * (s < tall * 0.34)) * (s < tall * 0.34) * (s > -tail)
    up = -(frame.py - foot)
    here = (up >= 0.0) & (up <= h + foot) & (s > -tail) & (s < tall * 0.34)
    frame.fill(here, 2, MAIN, alpha)
    frame.fill(here & (up <= (h + foot) * 0.9), 3, MAIN, alpha)
    # Le vene d'acqua che salgono lungo la schiena.
    vein = np.abs(np.mod(up / np.maximum(h + foot, 1.0) * 4.0 + 0.5 * np.sin(s * 0.05), 1.0) - 0.5)
    frame.fill(here & (vein < 0.16) & (up <= (h + foot) * 0.86), 4, MAIN, alpha)
    frame.fill(here & (s > -tall * 0.55) & (up > (h + foot) * 0.34), 4, MAIN, alpha)
    frame.fill(here & (s > -tall * 0.24) & (up > (h + foot) * 0.5), 5, MAIN, alpha)
    # La cresta: una lingua che si piega in avanti e si chiude a ricciolo, come le pinne di lei.
    r = tall * 0.3 * curl
    cx, cy = x + way * r * 0.72, foot - tall + r * 0.72
    line = []
    for k in range(20):
        u = k / 19
        a = math.pi * (1.02 + 1.55 * u)
        q = r * (1.28 - 0.86 * u)
        line.append((cx + way * math.cos(a) * q, cy + math.sin(a) * q))
    stroke(frame, line, tall * 0.13, ((1.0, 2), (0.74, 5), (0.34, 7)), alpha, 0.45)
    ridge = [(x - way * tail * v, foot - tall * (1.0 - v) ** 1.7 - foot * 0.2) for v in np.linspace(0.0, 0.9, 26)]
    foam(frame, ridge, tall * 0.052, alpha, clock * 9.0, 2)


def bucket(frame, x, y, size, turn=0.0, alpha=1.0, hot=0, door=True, slim=1.0, merlons=3):
    """Un piano del castello, come esce dal secchiello: più largo sotto, i merli in cima, la porta. (x, y) = il suo centro; size = mezza larghezza di base."""
    if size < 1.5:
        return
    c, s = math.cos(turn), math.sin(turn)
    put = lambda u, v: (x + (u * c - v * s) * size, y + (u * s + v * c) * size)
    low, high, top, down = 1.0 * slim, 0.8 * slim, -0.52, 0.6
    teeth = []
    for n in range(merlons):
        w = 2.0 * high / (merlons * 2 - 1)
        left = -high + 2 * n * w
        teeth.append((left, left + w))
    edge = 1.5 / size
    # Il bordo scuro, tutto d'un pezzo.
    facet(frame, [put(-low - edge, down + edge), put(-high - edge, top - edge), put(high + edge, top - edge), put(low + edge, down + edge)], 0, MAIN, alpha)
    for left, right in teeth:
        facet(frame, [put(left - edge, top + 0.1), put(left - edge, top - 0.3 - edge), put(right + edge, top - 0.3 - edge), put(right + edge, top + 0.1)], 0, MAIN, alpha)
    # La sabbia: in luce a sinistra, in ombra a destra.
    facet(frame, [put(-low, down), put(-high, top), put(high, top), put(low, down)], min(4 + hot, 7), MAIN, alpha)
    facet(frame, [put(low * 0.42, down), put(high * 0.42, top), put(high, top), put(low, down)], min(3 + hot, 7), MAIN, alpha)
    facet(frame, [put(-low, down), put(-high, top), put(-high * 0.62, top), put(-low * 0.66, down)], min(5 + hot, 7), MAIN, alpha)
    for n, (left, right) in enumerate(teeth):
        facet(frame, [put(left, top), put(left, top - 0.3), put(right, top - 0.3), put(right, top)], min((5 if n < merlons - 1 else 4) + hot, 7), MAIN, alpha)
        a, b = put(left, top - 0.27), put(right, top - 0.27)
        capsule(frame, *a, *b, max(size * 0.045, 0.5), min(6 + hot, 7), MAIN, alpha)
    a, b = put(-high, top + 0.1), put(high, top + 0.1)
    capsule(frame, *a, *b, max(size * 0.05, 0.5), 2, MAIN, alpha)
    a, b = put(-low, down - 0.06), put(low, down - 0.06)
    capsule(frame, *a, *b, max(size * 0.05, 0.5), 2, MAIN, alpha)
    if door and size > 6.0:
        for wide, step in ((0.27, 1), (0.18, 0)):
            capsule(frame, *put(0.0, down - 0.06), *put(0.0, 0.16), size * wide, step, MAIN, alpha)


def rubble(frame, x, y, reach, k, seed, alpha=1.0, count=9, size=5.0, drop=18.0):
    """Un piano che si rompe: pezzi quadrati di muro che volano in fuori girando, sopra uno sbuffo di sabbia a creste."""
    grown = ease_out(k)
    splash(frame, x, y, reach * (0.5 + 0.55 * grown), seed * 1.3, 8, clamp01((k - 0.3) / 0.65) * 0.96, drop * k * k, 0.9, alpha * (1.0 - clamp01((k - 0.68) / 0.32)))
    for n in range(count):
        a = math.tau * n / count + 0.5 * math.sin(n * 2.3 + seed)
        far = reach * (0.7 + 0.5 * abs(math.sin(n * 1.9 + seed))) * grown
        px, py = x + math.cos(a) * far, y + math.sin(a) * far * 0.8 + drop * 1.6 * k * k
        r = size * (0.7 + 0.5 * abs(math.cos(n * 1.3 + seed))) * (1.0 - 0.45 * k)
        turn = n + k * 5.0 * (1 if n % 2 else -1)
        corners = [(px + math.cos(turn + math.pi * (0.25 + 0.5 * j)) * r, py + math.sin(turn + math.pi * (0.25 + 0.5 * j)) * r) for j in range(4)]
        outer = [(px + (cx - px) * (1.0 + 1.5 / max(r, 1.0)), py + (cy - py) * (1.0 + 1.5 / max(r, 1.0))) for cx, cy in corners]
        facet(frame, outer, 0, MAIN, alpha)
        facet(frame, corners, 4, MAIN, alpha)
        facet(frame, [corners[0], corners[1], (px, py)], 6, MAIN, alpha)
        facet(frame, [corners[2], corners[3], (px, py)], 3, MAIN, alpha)


def dune(frame, x, y, wide, tall, alpha=1.0):
    """Un mucchio di sabbia: in luce a sinistra, in ombra a destra, con le righe del vento."""
    if tall < 1.5 or wide < 2.0:
        return
    u = (frame.px - x) / wide
    h = tall * np.clip(1.0 - np.abs(u) ** 1.7, 0.0, 1.0) * (0.94 + 0.06 * np.sin(u * 14.0))
    up = y - frame.py
    inside = (np.abs(u) <= 1.0) & (up >= -1.5)
    frame.fill(inside & (up <= h + 1.6), 0, MAIN, alpha)
    frame.fill(inside & (up <= h), 4, MAIN, alpha)
    frame.fill(inside & (up <= h) & (u > 0.12 + 0.25 * up / max(tall, 1.0)), 3, MAIN, alpha)
    frame.fill(inside & (up <= h) & (up >= h - 2.2) & (u < 0.3), 6, MAIN, alpha)
    for share in (0.3, 0.58):
        frame.fill(inside & (np.abs(up - h * share - 1.4 * np.sin(u * 9.0)) <= 0.7), 2, MAIN, alpha)


def grains(frame, density, seed, alpha=1.0, hot=0):
    """Sabbia in volo: dove è fitta è piena, verso il bordo si sgrana. density = 0-1 per pixel."""
    ix, iy = np.floor(frame.px).astype(np.int64), np.floor(frame.py).astype(np.int64)
    noise = np.mod(np.sin(ix * 12.9898 + iy * 78.233 + seed * 3.17) * 43758.5453, 1.0)
    lump = 0.16 * np.sin(frame.px * 0.31 + seed) * np.sin(frame.py * 0.37 - seed * 1.7)
    d = density + lump * (density > 0.0)
    here = (density > 0.0) & (d * 2.1 > noise)
    frame.fill(here, 2, MAIN, alpha)
    frame.fill(here & (d > 0.26 + 0.2 * noise), 3, MAIN, alpha)
    frame.fill(here & (d > 0.42 + 0.2 * noise), min(4 + hot, 7), MAIN, alpha)
    frame.fill(here & (d > 0.66 + 0.24 * noise), min(5 + hot, 7), MAIN, alpha)
    frame.fill(here & (d > 0.2) & (noise > 0.965), 7, MAIN, alpha)
    frame.fill(here & (d > 0.3) & (noise < 0.035), 1, MAIN, alpha)


def cloud(frame, balls):
    """Quanto è fitta una nuvola fatta di palle (x, y, raggio)."""
    density = np.zeros_like(frame.px, dtype=float)
    for x, y, r in balls:
        density = np.maximum(density, 1.0 - np.hypot(frame.px - x, frame.py - y) / max(r, 0.5))
    return np.clip(density, 0.0, 1.0)


def jet(frame, points, wides):
    """Quanto è fitto un getto lungo una linea, coi suoi spessori."""
    density = np.zeros_like(frame.px, dtype=float)
    for (x, y), w in zip(points, wides):
        density = np.maximum(density, 1.0 - np.hypot(frame.px - x, frame.py - y) / max(w, 0.5))
    return np.clip(density, 0.0, 1.0)


def sand_gust(frame, x, y, size, seed, alpha=1.0, hot=0):
    """Una ventata di sabbia: una nuvola che si sgrana ai bordi, coi riccioli."""
    balls = [(x, y, size)]
    for n in range(6):
        a = math.tau * n / 6 + seed
        balls.append((x + math.cos(a) * size * 0.55, y + math.sin(a) * size * 0.42, size * (0.6 + 0.14 * math.sin(n * 2.1 + seed))))
    grains(frame, cloud(frame, balls), seed, alpha, hot)


def sheaf(frame, x, y, a0, a1, reach, inner, seed, alpha=1.0, teeth=5, squash=1.0):
    """Un ventaglio di sabbia che salta via da un punto, di taglio: il bordo a punte, le righe che partono dal piede, e si stacca da terra (inner)."""
    if reach - inner < 2.0:
        return
    d, a = frame.polar(x, y, squash)
    u = np.mod(a - a0, math.tau) / (a1 - a0)
    inside = (u >= 0.0) & (u <= 1.0)
    jag = 0.83 + 0.17 * np.abs(np.sin(u * math.pi * teeth + seed)) ** 0.8 * np.where(np.sin(u * 9.0 + seed * 3.0) > 0.0, 1.0, 0.45)
    top = reach * jag * np.sin(math.pi * np.clip(u * 0.84 + 0.1, 0.0, 1.0)) ** 0.5
    low = inner * (0.9 + 0.25 * np.sin(u * 17.0 + seed))
    frame.fill(inside & (d <= top + 1.6) & (d >= low - 1.2), 0, MAIN, alpha)
    body = inside & (d <= top) & (d >= low)
    frame.fill(body, 3, MAIN, alpha)
    # Le righe seguono il salto: sottili, di misura diversa.
    streak = np.sin(u * math.pi * teeth * 2.6 + seed * 2.0 + 0.9 * np.sin(u * 11.0))
    frame.fill(body & (streak > -0.1), 4, MAIN, alpha)
    frame.fill(body & (streak > 0.72) & (d > low + (top - low) * 0.25), 5, MAIN, alpha)
    frame.fill(body & (d >= top - 2.8), 6, MAIN, alpha)
    frame.fill(body & (d >= top - 1.3), 7, MAIN, alpha)


def claw(frame, x, y, size, turn, alpha=1.0, open_=0.3):
    """La chela del granchio: il palmo grosso e due dita, la più lunga con la punta in (x, y). turn = da che parte sta il braccio."""
    c, s = math.cos(turn), math.sin(turn)
    put = lambda u, v: (x + (u * c - v * s) * size, y + (u * s + v * c) * size)
    long = [put(u, 0.34 * math.sin(math.pi * u * 0.62) * 0.9) for u in np.linspace(0.0, 1.0, 12)]
    short = [put(0.3 + 0.62 * u, -0.34 - open_ * (1.0 - u) + 0.2 * math.sin(math.pi * u * 0.8)) for u in np.linspace(0.0, 1.0, 10)]
    for grow, step in ((1.0, 0), (0.8, 3), (0.52, 5), (0.2, 7)):
        edge = 0.0 if step else 0.5
        for line, wide in ((long, 0.2), (short, 0.15)):
            many = len(line) - 1
            for k, (p, q) in enumerate(zip(line, line[1:])):
                capsule(frame, *p, *q, max((0.02 + wide * (k / many) ** 0.7) * size * grow + edge, 0.5), step, MAIN, alpha)
        frame.disc(*put(1.12, 0.06), 0.36 * size * grow + edge, step if step != 7 else 6, MAIN, alpha)
    # I dentini sul taglio.
    for k in range(3, 9):
        px, py = long[k]
        frame.disc(px + (s * 0.1) * size, py - (c * 0.1) * size, max(size * 0.035, 0.6), 7, MAIN, alpha)


def sole(frame, x, y, a, long, alpha=1.0, lit=0):
    """La pianta di un piede lunghissimo, vista da sotto: il bordo scuro, la pelle chiara, i cuscinetti."""
    ca, sa = math.cos(a), math.sin(a)
    put = lambda u, v: (x + (u * ca - v * sa) * long, y + (u * sa + v * ca) * long)
    parts = ((-0.5, 0.0, 0.2, 0.0, 0.095), (0.1, 0.0, 0.26, 0.0, 0.135), (0.24, -0.1, 0.46, -0.15, 0.052), (0.28, -0.04, 0.57, -0.055, 0.058), (0.28, 0.045, 0.57, 0.055, 0.058), (0.24, 0.1, 0.44, 0.15, 0.052))
    for grow, step in ((1.02, 0), (0.86, 3), (0.66, 4)):
        for u0, v0, u1, v1, r in parts:
            capsule(frame, *put(u0, v0), *put(u1, v1), max(r * long * grow, 0.5), min(step + (lit if step else 0), 7), MAIN, alpha)
    for u0, u1, r in ((-0.48, -0.4, 0.056), (0.1, 0.26, 0.08)):
        capsule(frame, *put(u0, 0.0), *put(u1, 0.0), r * long, min(6 + lit, 7), MAIN, alpha)
    for u, v in ((0.47, -0.15), (0.58, -0.055), (0.58, 0.055), (0.45, 0.15)):
        frame.disc(*put(u, v), 0.036 * long, 7, MAIN, alpha)


def longfoot(frame, x, y, a, long, gy, alpha=1.0, lit=0):
    """L'orma lunga del ratto canguro vista da sopra: la pianta stretta e quattro dita."""
    ca, sa = math.cos(a), math.sin(a)
    put = lambda u, v: (x + (u * ca - v * sa) * long, gy(y + (u * sa + v * ca) * long))
    for grow, step in ((1.9, 5 + lit), (0.0, 0), (-1.3, 1)):
        for u0, v0, u1, v1, r in ((-0.46, 0.0, 0.2, 0.0, 0.13), (0.1, 0.0, 0.24, 0.0, 0.18), (0.26, -0.13, 0.5, -0.2, 0.062), (0.28, -0.045, 0.6, -0.07, 0.07), (0.28, 0.05, 0.6, 0.07, 0.07), (0.26, 0.13, 0.48, 0.2, 0.062)):
            capsule(frame, *put(u0, v0), *put(u1, v1), max(r * long + grow, 0.4), min(step, 7), MAIN, alpha)


def pearl(frame, x, y, r, alpha=1.0, lit=1.0, clock=0.0):
    """La perla: tonda e lattea, l'ombra a mezzaluna in basso, il riflesso in alto e l'iride che le gira dentro; lit = quanto brilla."""
    if r < 1.0:
        return
    if lit > 0.0:
        frame.glow(x, y, r * 2.2, 0.22 * lit * alpha)
    frame.disc(x, y, r + 1.0, 0, MAIN, alpha)
    frame.disc(x, y, r, 3, MAIN, alpha)
    frame.disc(x - r * 0.1, y - r * 0.12, r * 0.88, 5, MAIN, alpha)
    frame.disc(x - r * 0.16, y - r * 0.2, r * 0.7, 6, MAIN, alpha)
    if r > 5.0:
        d, a = frame.polar(x, y)
        for far, off in ((0.62, 0.0), (0.38, 2.2)):
            frame.fill((np.abs(d - r * far) <= max(r * 0.055, 0.55)) & (np.cos(a - 0.9 - off - clock * 3.0) > 0.35), 4, MAIN, alpha)
    frame.disc(x - r * 0.34, y - r * 0.38, max(r * 0.24, 0.7), 7, MAIN, alpha)


def breeze(frame, points, half, alpha=1.0, thin=0.0):
    """Un nastro d'aria: il filo chiaro davanti, il corpo azzurro, sottile ai capi."""
    many = max(len(points) - 1, 1)
    for wide, step in ((1.0, 2), (0.74, 4), (0.4, 6), (0.16, 7)):
        for k, (p, q) in enumerate(zip(points, points[1:])):
            u = (k + 0.5) / many
            w = half * (math.sin(math.pi * min(u * 0.5 + 0.5 * u * u + 0.03, 1.0)) ** 0.8) * (1.0 - thin)
            if w * wide > 0.35:
                capsule(frame, *p, *q, w * wide, step, MAIN, alpha)


# ---------------------------------------------------------------------------
# La megattera nella partita
# ---------------------------------------------------------------------------

class TailFinSlap(Effect):
    """Pinnata: batte la pinna sull'acqua e parte un'onda sola, larga quanto il ventaglio, coi due capi arricciati come le sue pinne."""

    FLAT = True
    RADIUS = 4.6
    ANGLE = 120.0
    SIZE = (104, 168)
    ORIGIN = (14, 84)
    SECONDS = 0.5
    PREVIEW = "water"

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        go = ease_out(clamp01(t / 0.3))
        gone = clamp01((t - 0.28) / 0.22)
        far = 12 + (reach - 16) * go
        half = math.radians(52)
        dist, a = frame.polar(0, 0)
        side = np.clip(np.abs(a) / half, 0.0, 1.0)
        # Il fronte: spesso in mezzo, con la schiuma a smerli davanti.
        edge = far + 2.4 * np.abs(np.sin(a * 9.0)) - 5.0 * side ** 2
        thick = (15.0 * (1.0 - 0.45 * gone)) * (1.0 - 0.55 * side ** 2)
        inside = np.abs(a) <= half
        behind = edge - dist
        for share, step, see in ((1.5, 2, 0.55), (1.0, 3, 1.0), (0.72, 4, 1.0), (0.42, 5, 1.0)):
            frame.fill(inside & (behind >= 0.0) & (behind <= thick * share), step, MAIN, (1.0 - gone ** 2) * see)
        frame.fill(inside & (behind >= -1.0) & (behind <= 3.4 * (1.0 - 0.4 * gone)), 7, MAIN, 1.0 - gone ** 2)
        frame.fill(inside & (np.abs(behind - thick * 0.66 - 1.5 * np.sin(a * 14.0)) <= 0.9), 6, MAIN, 1.0 - gone)
        # I riccioli ai due capi.
        for way in (-1, 1):
            b = way * half
            cx, cy = math.cos(b) * (far - 13), math.sin(b) * (far - 13) + way * 1.0
            swirl(frame, cx, cy, 9.0, b - way * 0.3 if way < 0 else b + 0.3, way * 5.0, 3.0, 1.0 - gone ** 2, 1.0, ((1.0, 2), (0.7, 5), (0.34, 7)))
        # Lo schiaffo.
        if t < 0.16:
            k = t / 0.16
            splash(frame, 9, 0, 20 * (0.6 + 0.4 * ease_out(k)), 1.3, 8, clamp01((k - 0.25) / 0.7) * 0.95, 0.0, 1.0, 1.0 - clamp01((k - 0.7) / 0.3))


class TailFinSlap3D:
    """Pinnata: l'onda a terra, gli spruzzi che saltano sul fronte."""

    RADIUS = TailFinSlap.RADIUS
    GROUND = "tail_fin_slap"
    BODY = None

    @staticmethod
    def particles():
        r = Rng(11001)
        out = Emitter()
        for _ in range(8):
            turn, push = r.range(-1.0, 1.0), r.range(40, 120)
            out.add(GRIT, (10, 4, r.range(-4, 4)), (math.cos(turn) * push, r.range(50, 130), math.sin(turn) * push), r.range(0.25, 0.45), r.pick([1, 2, 2]), step=r.pick([5, 6, 7]))
        for _ in range(16):
            turn, far = r.range(-0.9, 0.9), r.range(0.45, 0.95)
            out.add(GRIT, (math.cos(turn) * far * 70, 3, math.sin(turn) * far * 70), (math.cos(turn) * 60, r.range(40, 95), math.sin(turn) * 60), r.range(0.22, 0.4), r.pick([1, 2]), step=r.pick([5, 6, 7]), delay=0.3 * far * far)
        return out


class TurnTheTide(Effect):
    """Turn the Tide: un colpo di coda, e tre correnti larghe girano da una parte; si fermano di schianto, e girano tutte dall'altra."""

    RADIUS = 8.0
    SIZE = (288, 250)
    ORIGIN = (144, 130)
    SECONDS = 0.95
    FPS = 24
    PREVIEW = "water"
    FLIP = 0.36

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        out = ease_out(clamp01(t / 0.3))
        gone = clamp01((t - 0.72) / 0.22)
        # Prima da una parte; poi il verso si rovescia di colpo.
        turned = smooth((t - self.FLIP) / 0.13)
        bend = 1.0 - 2.0 * turned
        spin = 0.95 * ease_out(clamp01(t / self.FLIP)) - 2.0 * ease_out(clamp01((t - self.FLIP - 0.03) / 0.5))
        with laid(frame) as gy:
            dist, a = frame.polar(0, 0, GROUND)
            edge = reach * 0.985 + 1.4 * np.sin(a * 22.0)
            frame.fill(np.abs(dist - edge) <= 1.7, 5, MAIN, clamp01(t / 0.1) * (1.0 - gone))
            for n in range(3):
                points = []
                for v in np.linspace(0.0, 1.0, 26):
                    b = spin + math.tau * n / 3 + bend * 1.35 * v ** 1.15
                    far = reach * (0.2 + 0.7 * out * v)
                    points.append((math.cos(b) * far, gy(math.sin(b) * far)))
                for wide, step in ((13.5, 2), (10.8, 3), (7.2, 4), (3.6, 5)):
                    for k, (p, q) in enumerate(zip(points, points[1:])):
                        w = math.sin(math.pi * min((k + 1) / 27, 1.0) ** 0.75) ** 0.8
                        capsule(frame, *p, *q, max(wide * w * (1.0 - 0.5 * gone), 0.5), step, MAIN, 1.0 - gone ** 2)
                # La schiuma corre sul fianco che va avanti.
                crest = []
                for k in range(3, 25):
                    (px, py), (qx, qy) = points[k - 1], points[k + 1]
                    long = math.hypot(qx - px, qy - py) or 1.0
                    w = 10.5 * math.sin(math.pi * (k + 1) / 27) ** 0.8 * (1.0 - 0.5 * gone)
                    way = -1.0 if turned < 0.5 else 1.0
                    crest.append((points[k][0] + way * (qy - py) / long * w * -1.0, points[k][1] - way * (qx - px) / long * w * -1.0))
                foam(frame, crest, 2.6, 1.0 - gone ** 2, n + t * 8, 1)
            # Lo schianto del verso che cambia: un anello di schiuma che salta fuori.
            u = t - self.FLIP
            if 0.0 < u < 0.22:
                k = u / 0.22
                frame.fill(np.abs(dist - reach * (0.25 + 0.62 * ease_out(k))) <= 3.6 * (1.0 - k) + 0.6, 7, MAIN, 1.0 - k)
        # Il colpo di coda: l'acqua salta attorno a lei, due volte, una per verso.
        for start, size in ((0.0, 1.0), (self.FLIP, 1.25)):
            k = clamp01((t - start) / 0.34)
            if 0.0 < k < 1.0:
                crown(frame, 0, 2, (17 + 13 * ease_out(k)) * size, 24 * size * math.sin(math.pi * k ** 0.7), 1.4 + start * 9, 9, 0.55, 1.0 - clamp01((k - 0.68) / 0.32))


class TurnTheTide3D:
    """Turn the Tide: le correnti a terra, i due getti del colpo di coda, le gocce che saltano quando si girano."""

    RADIUS = TurnTheTide.RADIUS
    GROUND = "turn_the_tide3d_ground"
    BODY = "turn_the_tide3d_body"

    @staticmethod
    def particles():
        r = Rng(11011)
        out = Emitter()
        burst(out, r, GRIT, 14, 6, (60, 150), (0.3, 0.55), lift=(0.7, 1.3), step=6, size=2)
        for n in range(30):
            a = math.tau * n / 30
            far = r.range(30, 112)
            out.add(GRIT, (math.cos(a) * far, 3, math.sin(a) * far), (-math.sin(a) * 70, r.range(50, 110), math.cos(a) * 70), r.range(0.3, 0.5), r.pick([1, 2, 2]), step=r.pick([5, 6, 7]), delay=TurnTheTide.FLIP + r.range(0, 0.06))
        return out


def maw(frame, x, y, tall, open_, alpha=1.0, wide=1.0):
    """La bocca che sale da sotto, fatta d'acqua: due labbra lunghe che si aprono in alto come un fiore, coi fanoni bianchi dentro e le pieghe della gola fuori. open_ = 0 chiusa."""
    if tall < 4.0:
        return
    lips = []
    for way in (-1, 1):
        lean = 0.1 + 0.72 * open_
        spine = []
        for v in np.linspace(0.0, 1.0, 22):
            out = tall * wide * (0.3 * math.sin(math.pi * v) * (0.72 + 0.28 * open_) + lean * 0.52 * v ** 1.4 * open_ + 0.015)
            spine.append((x + way * out, y - tall * v * (1.0 - 0.1 * open_)))
        lips.append((way, spine, [tall * 0.17 * (1.0 - 0.72 * (k / 21) ** 1.5) for k in range(22)]))
    # Il labbro, grosso in basso e a punta in cima: le due metà insieme, così la gola è una sola.
    for part, step in ((1.0, 0), (0.86, 3), (0.6, 4)):
        for way, spine, fat in lips:
            for k, (p, q) in enumerate(zip(spine, spine[1:])):
                r = fat[k] * part
                capsule(frame, p[0] + way * r * 0.1, p[1], q[0] + way * r * 0.1, q[1], max(r, 0.6), step, MAIN, alpha)
    for way, spine, fat in lips:
        # Le pieghe della gola, che si riuniscono in fondo.
        for off in (-0.15, 0.3, 0.72):
            line = [(px + way * fat[k] * off * (0.35 + 0.65 * min(k / 5, 1.0)), py) for k, (px, py) in enumerate(spine[:19 if off > 0 else 7])]
            stroke(frame, line, max(tall * 0.014, 0.6), ((1.0, 2),), alpha)
        # I fanoni: una frangia bianca sul bordo di dentro.
        for k in range(5, 21, 1):
            px, py = spine[k]
            inner = px - way * fat[k] * 0.7
            long = tall * 0.12 * (0.35 + 0.65 * open_) * math.sin(math.pi * clamp01((k - 4) / 18))
            capsule(frame, inner, py, inner - way * long, py + long * 0.35, max(tall * 0.014, 0.55), 7 if k % 2 else 6, MAIN, alpha)


class SwallowWhole(Effect):
    """Swallow Whole: un cerchio di bolle si stringe, e da sotto sale una bocca d'acqua coi fanoni bianchi: si chiude di colpo e torna giù."""

    RADIUS = 2.6
    SIZE = (124, 118)
    ORIGIN = (62, 90)
    SECONDS = 0.78
    PREVIEW = "water"
    BITE = 0.2

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        u = t - self.BITE
        gone = clamp01((t - 0.6) / 0.18)
        with laid(frame):
            dist, _a = frame.polar(0, 0, GROUND)
            pool = reach * 0.66 * ease_out(clamp01(t / 0.14)) * (1.0 - 0.3 * gone)
            frame.fill(dist <= pool, 1, MAIN, 0.9 * (1.0 - gone))
            frame.fill(np.abs(dist - pool) <= 1.8, 6, MAIN, 1.0 - gone)
            if u > 0.0:
                k = clamp01(u / 0.34)
                frame.fill(np.abs(dist - reach * (0.5 + 0.5 * ease_out(k))) <= 3.2 * (1.0 - k) + 0.6, 7, MAIN, 1.0 - k)
        near = clamp01(t / 0.16)
        bubbles = []
        if u < 0.02:
            for n in range(9):
                a = math.tau * n / 9 + t * 5
                far = reach * (1.0 - 0.5 * near)
                bubbles.append((math.cos(a) * far, math.sin(a) * far * GROUND - 3 - 5 * abs(math.sin(n * 1.9)), 4.6 + 1.4 * math.sin(n * 2.7)))
        for x, y, r in bubbles:
            if y < -2:
                bubble(frame, x, y, r)
        up = ease_out(clamp01((t - 0.05) / 0.11)) * (1.0 - smooth((t - 0.42) / 0.2))
        shut = clamp01((t - 0.14) / 0.06) ** 2
        chew = 0.16 * math.sin(math.pi * clamp01((u - 0.08) / 0.14)) if u > 0.08 else 0.0
        maw(frame, 0, 4, 76 * up, max(1.0 - shut, chew), 1.0 - gone)
        for x, y, r in bubbles:
            if y >= -2:
                bubble(frame, x, y, r)
        if u > 0.0:
            crown(frame, 0, 4, 22 + 10 * clamp01(u / 0.3), 15 * math.sin(math.pi * clamp01(u / 0.34) ** 0.7), 1.7, 9, 0.5, 1.0 - clamp01((u - 0.24) / 0.12))
        pop(frame, 0, -62, u, 16, 28.0, 0.09)


class SwallowWhole3D:
    """Swallow Whole: la pozza a terra, la bocca in piedi, l'acqua che ricade."""

    RADIUS = SwallowWhole.RADIUS
    GROUND = "swallow_whole3d_ground"
    BODY = "swallow_whole3d_body"

    @staticmethod
    def particles():
        r = Rng(11021)
        out = Emitter()
        burst(out, r, GRIT, 18, 30, (50, 130), (0.35, 0.65), lift=(0.3, 1.3), delay=SwallowWhole.BITE, step=6, size=2)
        burst(out, r, GRIT, 12, 6, (60, 130), (0.3, 0.5), lift=(0.7, 1.2), delay=SwallowWhole.BITE, step=7)
        return out


# ---------------------------------------------------------------------------
# Il granchio nella partita
# ---------------------------------------------------------------------------

class SandPellet(Effect):
    """Pallina: si spiaccica e si apre in un disegno a raggi di palline più piccole, come quelle che lascia sulla spiaggia."""

    RADIUS = 0.9
    SIZE = (64, 56)
    ORIGIN = (32, 38)
    SECONDS = 0.44
    PREVIEW = "earth"

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        k = clamp01(t / 0.3)
        gone = clamp01((t - 0.26) / 0.18)
        if k < 0.9:
            splash(frame, 0, -7, 15 * (0.6 + 0.4 * ease_out(k * 2)), 2.2, 7, clamp01((k - 0.2) / 0.7) * 0.95, 5 * k * k, 0.86, 1.0 - clamp01((k - 0.6) / 0.3))
        for n in range(8):
            a = math.tau * n / 8 + 0.2
            for m, (far, size) in enumerate(((1.25, 3.5), (0.74, 2.6))):
                v = clamp01((t - 0.03 * m) / 0.2)
                x, y = math.cos(a) * reach * far * ease_out(v), math.sin(a) * reach * far * GROUND * ease_out(v) - 8 * (1.0 - v) - 7 * math.sin(math.pi * v)
                r = size * (1.0 - 0.5 * gone)
                frame.disc(x, y, r + 1, 0, MAIN, 1.0 - gone ** 2)
                frame.disc(x, y, r, 4, MAIN, 1.0 - gone ** 2)
                frame.disc(x - 0.8, y - 0.9, r * 0.5, 6, MAIN, 1.0 - gone ** 2)
        pop(frame, 0, -7, t, 10, 18.0, 0.07)


class SandPellet3D:
    """Pallina: le palline in piedi, un velo di polvere."""

    RADIUS = SandPellet.RADIUS
    GROUND = None
    BODY = "sand_pellet3d_body"

    @staticmethod
    def particles():
        out = Emitter()
        grit_up(out, Rng(11101), 8, 4, (40, 90), (0.2, 0.4), steps=(4, 5, 6))
        return out


class ALineInTheSand(Effect):
    """A Line in the Sand: la punta della chela si pianta, e la sabbia salta ai due lati come l'acqua davanti a una barca. La riga che resta la disegna il segno a terra."""

    RADIUS = 4.5
    SIZE = (100, 84)
    ORIGIN = (50, 66)
    SECONDS = 0.5
    PREVIEW = "earth"
    DIG = 0.08

    def draw(self, frame):
        t = self.t
        u = t - self.DIG
        down = clamp01(t / self.DIG) ** 1.6
        up = clamp01((t - 0.22) / 0.14)
        if u > 0.0:
            k = clamp01(u / 0.34)
            for a0, a1 in ((-0.42, -1.5), (math.pi + 0.42, math.pi + 1.5)):
                sheaf(frame, 0, 3, min(a0, a1), max(a0, a1), 34 * math.sin(math.pi * (0.16 + 0.84 * k) ** 0.8) + 8 * k, 26 * k ** 2, 1.0, 1.0 - clamp01((k - 0.62) / 0.38), 4)
        # La punta della chela che si pianta.
        if up < 1.0:
            claw(frame, 9 * (1.0 - down) + 3 * up, 4 - 24 * (1.0 - down) - 20 * up ** 1.4, 30, -1.1, 1.0 - up, 0.3)
        pop(frame, 0, 1, u, 12, 22.0, 0.08)


class ALineInTheSand3D:
    """A Line in the Sand: la punta e i due spruzzi in piedi, i granelli che volano."""

    RADIUS = ALineInTheSand.RADIUS
    GROUND = None
    BODY = "a_line_in_the_sand3d_body"

    @staticmethod
    def particles():
        out = Emitter()
        grit_up(out, Rng(11111), 16, 6, (50, 130), (0.3, 0.5), delay=ALineInTheSand.DIG, steps=(4, 5, 6))
        return out


class CastlesInTheAir(Effect):
    """Castles in the Air: il castello cade di punta e si sfascia: i muri volano in fuori a pezzi quadrati e la sabbia si alza tutta attorno."""

    RADIUS = 1.8
    SIZE = (124, 104)
    ORIGIN = (62, 74)
    SECONDS = 0.74
    PREVIEW = "earth"
    FALL = 0.05

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        u = t - self.FALL
        gone = clamp01((t - 0.52) / 0.22)
        with laid(frame):
            dist, a = frame.polar(0, 0, GROUND)
            if u > 0.0:
                rim = reach * (0.5 + 0.5 * ease_out(clamp01(u / 0.14))) * (1.0 + 0.06 * np.sin(a * 11.0))
                frame.fill(dist <= rim, 1, MAIN, 0.85 * (1.0 - gone))
                frame.fill((dist <= rim) & (dist >= rim - 3.6), 5, MAIN, 1.0 - gone)
        if u <= 0.0:
            for n, (size, y) in enumerate(((20, -12), (15, -32), (10, -47))):
                bucket(frame, 0, y - 20 * (1.0 - t / self.FALL), size, 0.0)
            return
        k = clamp01(u / 0.48)
        crown(frame, 0, 2, 17 + 14 * ease_out(k), 30 * math.sin(math.pi * clamp01(k * 1.15) ** 0.65), 2.9, 8, 0.6, 1.0 - clamp01((k - 0.62) / 0.24))
        rubble(frame, 0, -16, 31, k, 3.0, 1.0 - gone, 9, 6.0, 20.0)
        pop(frame, 0, -14, u, 20, 34.0, 0.09)


class CastlesInTheAir3D:
    """Castles in the Air: i muri che volano in piedi, la buca a terra, sassi e polvere."""

    RADIUS = CastlesInTheAir.RADIUS
    GROUND = "castles_in_the_air3d_ground"
    BODY = "castles_in_the_air3d_body"

    @staticmethod
    def particles():
        out = Emitter()
        r = Rng(11121)
        grit_up(out, r, 22, 10, (70, 170), (0.4, 0.7), delay=CastlesInTheAir.FALL, steps=(3, 4, 5, 6))
        dust_ring(out, r, 10, 14, (70, 120), (0.3, 0.5), (2.4, 4.0), delay=CastlesInTheAir.FALL)
        return out


# ---------------------------------------------------------------------------
# Il ratto canguro nella partita
# ---------------------------------------------------------------------------

class HeadStomp(Effect):
    """Testa per testa: due archi a molla che si schiacciano e scattano in su, e uno schizzo di sabbia ai lati."""

    RADIUS = 0.5
    SIZE = (64, 60)
    ORIGIN = (32, 46)
    SECONDS = 0.34
    PREVIEW = "earth"

    def draw(self, frame):
        t = self.t
        k = clamp01(t / 0.3)
        for n in range(3):
            v = clamp01((t - 0.03 * n) / 0.24)
            if v <= 0.0:
                continue
            y = -13 - (5 + 8 * n) * ease_out(v)
            wide = 15 - 3.4 * n
            points = [(wide * w, y + 4.6 * w * w * (1.0 - v)) for w in np.linspace(-1.0, 1.0, 11)]
            for grow, step in ((1.1, 0), (0.0, 6 if n else 7)):
                for m, (p, q) in enumerate(zip(points, points[1:])):
                    capsule(frame, *p, *q, (2.2 - 0.4 * n) * (1.0 - 0.5 * v) * math.sin(math.pi * (m + 1) / 11) + grow, step, MAIN, 1.0 - v ** 3)
        for way in (-1, 1):
            line = [(way * (5 + 17 * ease_out(k) * v), -12 - 7 * math.sin(v * 2.6) * math.sin(math.pi * k ** 0.6)) for v in np.linspace(0.0, 1.0, 9)]
            stroke(frame, line, 3.8 * (1.0 - 0.5 * k), ((1.0, 1), (0.7, 4), (0.3, 6)), 1.0 - k ** 2, 0.6)
        pop(frame, 0, -12, t, 12, 22.0, 0.08)


class HeadStomp3D:
    """Testa per testa: la molla in piedi, i granelli."""

    RADIUS = HeadStomp.RADIUS
    GROUND = None
    BODY = "head_stomp3d_body"

    @staticmethod
    def particles():
        out = Emitter()
        burst(out, Rng(11201), GRIT, 8, 12, (40, 100), (0.2, 0.36), step=5)
        return out


class BiteTheDust(Effect):
    """Bite the Dust, il foglio piatto (libreria): la ventata di sabbia vista da sopra, una nuvola sola che si apre a ventaglio."""

    FLAT = True
    RADIUS = 6.5
    ANGLE = 80.0
    SIZE = (128, 156)
    ORIGIN = (12, 78)
    SECONDS = 0.7
    PREVIEW = "earth"

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        go = ease_out(clamp01(t / 0.3))
        gone = clamp01((t - 0.36) / 0.34)
        balls = []
        for m, (far, half) in enumerate(((0.3, 0.3), (0.58, 0.5), (0.84, 0.58))):
            for n in range(2 + m):
                a = -half + 2 * half * n / (1 + m)
                size = (11 + 5 * m) * (0.5 + 0.5 * go)
                balls.append((math.cos(a) * reach * far * go, math.sin(a) * reach * far * go, size * 1.5))
        grains(frame, cloud(frame, balls), 2.0, 1.0 - gone)


class BiteTheDustOne(Effect):
    """Uno sbuffo della ventata di sabbia, rivolto a destra: una nuvola densa che ribolle, con la coda di granelli. Si ripete."""

    SIZE = (60, 44)
    ORIGIN = (38, 23)
    SECONDS = 0.2
    FPS = 20
    RADIUS = 1.0
    PREVIEW = "earth"

    def draw(self, frame):
        n = int(self.t * self.FPS + 0.5) % 4
        # Una lingua di sabbia: la testa densa, e dietro si apre e si sgrana.
        balls = [(8, 0, 13.5)]
        for k in range(5):
            a = math.tau * k / 5 + n * 0.5
            balls.append((6 + 7 * math.cos(a), 6 * math.sin(a), 8.5 + 1.4 * math.sin(k * 2.0 + n)))
        for k, off in enumerate((-9, 0, 9)):
            for v in np.linspace(0.0, 1.0, 9):
                balls.append((-30 * v, off * (1.0 - 0.1 * v) + 2.2 * math.sin(v * 6 + n * 1.57 + k * 2), 7.0 * (1.0 - 0.7 * v)))
        grains(frame, cloud(frame, balls), 1.0 + n)


class DustKick(Effect):
    """Lo scalcio: la sabbia esce da sotto il piede in un ricciolo grosso."""

    SIZE = (72, 60)
    ORIGIN = (30, 44)
    SECONDS = 0.4
    RADIUS = 1.0
    PREVIEW = "earth"

    def draw(self, frame):
        t = self.t
        k = clamp01(t / 0.32)
        gone = clamp01((t - 0.2) / 0.2)
        crown(frame, 2, 2, 11 + 9 * ease_out(k), 23 * math.sin(math.pi * clamp01(k * 1.1) ** 0.65), 1.1, 7, 0.7, 1.0 - gone)
        pop(frame, 4, -8, t, 14, 26.0, 0.08)


class BiteTheDust3D:
    """Bite the Dust: la sabbia scalciata esce a ondate e si apre a ventaglio, fitta; i granelli le corrono davanti."""

    RADIUS = BiteTheDust.RADIUS
    GROUND = None
    BODY = "bite_the_dust3d_body"
    BEHIND = True
    SPOTS = [(0.0, 0.0, 0.8, 0.0, 0.0)]
    FLIER = "bite_the_dust3d_one"
    FLIER_DRAG = 3.6
    FLIER_SHADOW = 9.0

    @staticmethod
    def fliers():
        r = Rng(11211)
        out = []
        for wave, (count, angle, far) in enumerate(((2, 30.0, 1.0), (3, 54.0, 0.97), (4, 78.0, 0.9), (3, 60.0, 0.6))):
            late = 0.05 * wave
            out += fan(r, BiteTheDust.RADIUS * PPU * far, angle, count, 0.52, BiteTheDust3D.FLIER_DRAG, (10, 16), delay=(late, late + 0.02), far=(0.92, 1.0), size=(0.62, 0.84))
        return out

    @staticmethod
    def particles():
        r = Rng(11212)
        out = Emitter()
        reach = BiteTheDust.RADIUS * PPU
        for _ in range(36):
            dx, dz, _ = cone_point(r, 80.0, reach)
            push = r.range(150, 340)
            out.add(GRIT, (4, r.range(6, 14), 0), (dx * push, r.range(20, 110), dz * push), r.range(0.3, 0.55), r.pick([1, 1, 2]), step=r.pick([4, 5, 6, 7]), delay=r.range(0.0, 0.14))
        return out


class ByLeapsAndBounds(Effect):
    """By Leaps and Bounds: atterra a piedi uniti: due orme lunghissime stampate nella terra, e la sabbia che si apre attorno come un petalo solo."""

    RADIUS = 2.2
    SIZE = (116, 116)
    ORIGIN = (58, 84)
    SECONDS = 0.8
    PREVIEW = "earth"
    LAND = 0.07

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        u = t - self.LAND
        gone = clamp01((t - 0.58) / 0.22)
        if u <= 0.0:
            # Cade: la riga dritta che lo precede.
            for x in (-7, 7):
                capsule(frame, x, -82 + 46 * t / self.LAND, x, -44 + 46 * t / self.LAND, 2.4, 5)
                capsule(frame, x, -70 + 46 * t / self.LAND, x, -44 + 46 * t / self.LAND, 1.2, 7)
            return
        with laid(frame) as gy:
            dist, a = frame.polar(0, 0, GROUND)
            rim = reach * (0.55 + 0.45 * ease_out(clamp01(u / 0.14))) * (1.0 + 0.05 * np.sin(a * 13.0))
            frame.fill(dist <= rim, 2, MAIN, 0.75 * (1.0 - gone))
            frame.fill((dist <= rim) & (dist >= rim - 3.2), 5, MAIN, 1.0 - gone)
            longfoot(frame, -10, 2, -math.pi / 2 - 0.13, 42, gy, 1.0 - gone)
            longfoot(frame, 10, 2, -math.pi / 2 + 0.13, 42, gy, 1.0 - gone)
        k = clamp01(u / 0.42)
        fade = 1.0 - clamp01((k - 0.62) / 0.38)
        size = math.sin(math.pi * (0.14 + 0.86 * clamp01(k)) ** 0.8)
        for a0, a1, big in ((-1.42, -0.5, 1.0), (-0.62, 0.06, 0.8), (math.pi + 0.5, math.pi + 1.42, 1.0), (math.pi - 0.06, math.pi + 0.62, 0.8)):
            sheaf(frame, 8 if a0 < 1.0 else -8, 4, a0, a1, (46 * size + 9 * k) * big, 12 + 34 * k ** 1.6, a1 * 2.0, fade, 3)
        pop(frame, 0, -4, u, 20, 36.0, 0.09)


class ByLeapsAndBounds3D:
    """By Leaps and Bounds: le orme a terra, i petali di sabbia in piedi, la polvere che corre."""

    RADIUS = ByLeapsAndBounds.RADIUS
    GROUND = "by_leaps_and_bounds3d_ground"
    BODY = "by_leaps_and_bounds3d_body"

    @staticmethod
    def particles():
        r = Rng(11221)
        out = Emitter()
        grit_up(out, r, 24, 12, (80, 190), (0.4, 0.7), delay=ByLeapsAndBounds.LAND, steps=(3, 4, 5, 6))
        dust_ring(out, r, 12, 14, (90, 150), (0.3, 0.5), (2.6, 4.2), delay=ByLeapsAndBounds.LAND)
        return out


# ---------------------------------------------------------------------------
# Il serpente nella partita
# ---------------------------------------------------------------------------

def hoop(reach, squash, start, sweep, lift=0.0, grow=0.0, many=26):
    """I punti di un giro attorno al centro, visto di tre quarti: da start per sweep, che sale di lift e si allarga di grow."""
    return [(math.cos(start + sweep * v) * reach * (1.0 + grow * v), math.sin(start + sweep * v) * reach * squash * (1.0 + grow * v) - lift * v) for v in np.linspace(0.0, 1.0, many)]


class AirCoil(Effect):
    """Spira: una lama d'aria sola fa il giro stretto tutto attorno, con la coda che si assottiglia dietro."""

    RADIUS = 2.6
    SIZE = (116, 100)
    ORIGIN = (58, 58)
    SECONDS = 0.44
    PREVIEW = "air"

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU * 0.94
        go = smooth(t / 0.3)
        gone = clamp01((t - 0.24) / 0.2)
        head = math.pi * 0.75 + math.tau * 1.08 * go
        long = 3.9 * math.sin(math.pi * (0.12 + 0.76 * go)) * (1.0 - 0.35 * gone)
        points = [(x, y - 10) for x, y in hoop(reach, 0.72, head - long, long, 0.0, 0.0, 34)]
        many = len(points) - 1
        for wide, step in ((6.8, 2), (5.0, 4), (2.9, 6), (1.2, 7)):
            for k, (p, q) in enumerate(zip(points, points[1:])):
                w = (k / many) ** 0.9 * (1.0 if k < many - 3 else (many - k) / 3.0)
                if wide * w > 0.3:
                    capsule(frame, *p, *q, wide * w * (1.0 - 0.5 * gone), step, MAIN, 1.0 - gone ** 2)
        if t < 0.3:
            x, y = points[-4]
            frame.disc(x, y, 2.2, 7, MAIN, 1.0)


class AirCoil3D:
    """Spira: la lama d'aria in piedi, qualche filo di vento che se ne va."""

    RADIUS = AirCoil.RADIUS
    GROUND = None
    BODY = "air_coil3d_body"

    @staticmethod
    def particles():
        r = Rng(11301)
        out = Emitter()
        reach = AirCoil.RADIUS * PPU * 0.94
        for n in range(12):
            a = math.pi * 0.75 + math.tau * n / 12
            out.add(SPARK, (math.cos(a) * reach, r.range(6, 14), math.sin(a) * reach), (-math.sin(a) * 110 + math.cos(a) * 40, r.range(0, 30), math.cos(a) * 110 + math.sin(a) * 40), r.range(0.14, 0.26), 1, step=r.pick([6, 7]), delay=0.28 * n / 12)
        return out


class PearlsBeforeSwine(Effect):
    """Pearls Before Swine: la perla cade in mezzo, rimbalza una volta e resta lì a brillare; l'aria comincia a girarle attorno in tre nastri."""

    RADIUS = 3.0
    SIZE = (132, 124)
    ORIGIN = (66, 80)
    SECONDS = 0.85
    PREVIEW = "air"
    LAND = 0.12

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        u = t - self.LAND
        gone = clamp01((t - 0.62) / 0.23)
        if u > 0.0:
            with laid(frame):
                dist, _a = frame.polar(0, 0, GROUND)
                for late in (0.0, 0.12):
                    k = clamp01((u - late) / 0.34)
                    if 0.0 < k < 1.0:
                        frame.fill(np.abs(dist - reach * (0.12 + 0.86 * ease_out(k))) <= 2.4 * (1.0 - k) + 0.7, 7 if late == 0.0 else 5, MAIN, 1.0 - k)
        hop = abs(math.sin(math.pi * clamp01(u / 0.26))) * 14 if u > 0 else 0.0
        y = -9 - hop if u > 0 else -9 - 64 * (1.0 - clamp01(t / self.LAND) ** 1.5)
        for front in (False, True):
            if u > 0.06:
                open_ = ease_out(clamp01((u - 0.06) / 0.2))
                for n in range(3):
                    start = math.tau * n / 3 + 8.5 * u
                    line = [(x, q - 8 - 5 * n) for x, q in hoop(reach * (0.5 + 0.2 * n) * open_, 0.62, start, 2.1, 7.0, 0.16, 20)]
                    mid = math.sin(start + 1.05)
                    if (mid > 0.0) == front:
                        breeze(frame, line, 4.4 * open_, 1.0 - gone)
            if not front:
                if u <= 0.0:
                    capsule(frame, 0, y - 30, 0, y - 6, 2.0, 5), capsule(frame, 0, y - 20, 0, y - 6, 1.0, 7)
                pearl(frame, 0, y, 6.6, 1.0 - gone ** 3, 1.0, t)
        pop(frame, 0, -6, u, 16, 30.0, 0.09)


class PearlsBeforeSwine3D:
    """Pearls Before Swine: gli anelli a terra, la perla e i nastri in piedi, le scintille."""

    RADIUS = PearlsBeforeSwine.RADIUS
    GROUND = "pearls_before_swine3d_ground"
    BODY = "pearls_before_swine3d_body"

    @staticmethod
    def particles():
        r = Rng(11311)
        out = Emitter()
        burst(out, r, SPARK, 12, 8, (50, 130), (0.2, 0.4), lift=(0.2, 1.2), delay=PearlsBeforeSwine.LAND, step=7)
        return out


class ComeFullCircle(Effect):
    """Come Full Circle: un tratto della strada della perla: due fili d'aria che si intrecciano dietro di lei, e poi si sciolgono."""

    FLAT = True
    RADIUS = 6.0
    WIDTH = 1.4
    SIZE = (int(RADIUS * PPU) + 24, 40)
    ORIGIN = (12, 20)
    SECONDS = 0.5
    RUN = 0.14
    PREVIEW = "air"

    def draw(self, frame):
        t = self.t
        length = self.RADIUS * PPU
        head = length * clamp01(t / self.RUN)
        tail = length * ease_out(clamp01((t - 0.2) / 0.3)) * 0.9
        gone = clamp01((t - 0.24) / 0.26)
        if head - tail > 3:
            xs = np.linspace(tail, head, 30)
            lines = []
            for way in (-1, 1):
                lines.append([(x, way * 6.4 * (1.0 + 0.5 * gone) * math.sin(x / length * math.tau * 1.5 + 0.4) * clamp01((x - tail) / 14 + 0.2)) for x in xs])
            for n in range(29):
                order = (0, 1) if math.cos(xs[n] / length * math.tau * 1.5) > 0 else (1, 0)
                for m in order:
                    p, q = lines[m][n], lines[m][n + 1]
                    w = 3.4 * (0.3 + 0.7 * n / 29) * (1.0 - 0.6 * gone)
                    for share, step in ((1.0, 2), (0.66, 5 if m else 6), (0.28, 7)):
                        capsule(frame, *p, *q, max(w * share, 0.4), step, MAIN, 1.0 - gone ** 2)
        if t < self.RUN + 0.06:
            lit = 1.0 - clamp01((t - self.RUN) / 0.06)
            petal(frame, head - 34, 0, head + 9, 0, 11, ((1.0, 2), (0.7, 5), (0.4, 7)), lit, MAIN, 0.8)


def circle_bits():
    r = Rng(11321)
    out = Emitter()
    length = ComeFullCircle.RADIUS * PPU
    for _ in range(12):
        x = r.range(6, length)
        out.add(STAR if r.chance(0.4) else SPARK, (x, r.range(8, 16), r.range(-4, 4)), (r.range(-20, 60), r.range(0, 40), r.range(-40, 40)), r.range(0.2, 0.4), r.pick([1, 2]), step=7, delay=x / length * ComeFullCircle.RUN)
    return out


# ---------------------------------------------------------------------------
# La megattera nel duello
# ---------------------------------------------------------------------------

class TurnTheTideHit(Hit):
    """Turn the Tide: un'onda gli passa fra le gambe e va oltre; poi l'acqua cambia idea, si alza il doppio dall'altra parte e torna a spazzargli via i piedi."""

    PREVIEW = "water"
    SIZE = (330, 190)
    ORIGIN = (165, 164)
    BITE = 0.52
    SECONDS = 1.3
    FADE = 0.26

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        if t < 0.4:
            # Passa: bassa, da sinistra a destra.
            k = smooth(t / 0.34)
            x = -170 + 262 * k
            breaker(frame, x, 46 * clamp01(t / 0.08) * (1.0 - 0.35 * clamp01((t - 0.3) / 0.1)), 1, t, alpha * (1.0 - clamp01((t - 0.34) / 0.06)), 130)
        if t > 0.3:
            # Torna: si alza a destra, si ferma un istante e gli piomba addosso.
            rise = ease_out(clamp01((t - 0.3) / 0.12))
            k = clamp01((t - 0.4) / 0.34)
            x = 104 - 222 * k ** 1.15
            fall = clamp01((t - 0.74) / 0.26)
            breaker(frame, x, 96 * rise * (1.0 - 0.9 * fall), -1, t, alpha, 150, 6.0, 1.0 - 0.4 * fall)
        if u > 0.0:
            # L'acqua che gli salta addosso dove gli porta via i piedi.
            k = clamp01(u / 0.44)
            splash(frame, 4, -22, 58 * (0.5 + 0.5 * ease_out(clamp01(u / 0.1))), 3.0, 10, clamp01((k - 0.2) / 0.7) * 0.96, 26 * k * k, 0.84, alpha * (1.0 - clamp01((k - 0.7) / 0.3)))
        pop(frame, 6, -20, u, 28, 54.0, 0.1)

    @staticmethod
    def particles():
        return join(spray(11401, 14, -20, 16, (30, 110), (40, 120), 0.18, kind=GRIT, steps=(5, 6, 7), side=90.0, life=(0.3, 0.5), size=(2, 2, 3)),
                    spray(11402, 30, 0, 22, (50, 150), (70, 210), TurnTheTideHit.BITE, kind=GRIT, steps=(5, 6, 7), side=-90.0, life=(0.4, 0.75), size=(2, 2, 3)))


class SwallowWholeHit(Hit):
    """Swallow Whole: una rete di bolle grosse gli si stringe ai fianchi e scoppia; poi da sotto sale una bocca più alta di lui, coi fanoni bianchi, e gli si chiude attorno."""

    PREVIEW = "water"
    SIZE = (300, 250)
    ORIGIN = (150, 214)
    BITE = 0.24
    SECONDS = 1.45
    FADE = 0.26
    BEATS = (0.34, 0.62)
    WAIST = -42.0

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        near = smooth(t / self.BITE)
        for n in range(11):
            a = math.tau * n / 11 + t * 4.2
            far = 112 - 66 * near
            x, y = math.cos(a) * far, self.WAIST + math.sin(a) * far * 0.3 + 5 * math.sin(n * 2.1)
            r = 10.5 + 3.5 * math.sin(n * 2.7)
            if u < 0.0:
                if math.sin(a) > -0.1 or abs(x) > 26:
                    bubble(frame, x, y, r * clamp01(t / 0.06), alpha, 0.35, 0.06 * math.sin(t * 30 + n))
            else:
                burst_bubble(frame, x, y, r, u - 0.012 * (n % 4), alpha, 0.26, 7)
        v = u - self.BEATS[0]
        if v > -0.24:
            up = ease_out(clamp01((v + 0.24) / 0.2))
            shut = clamp01((v + 0.07) / 0.07) ** 2
            w = u - self.BEATS[1]
            chew = 0.3 * math.sin(math.pi * clamp01((w + 0.16) / 0.16)) if w < 0.0 else 0.0
            squeeze = math.sin(math.pi * clamp01(w / 0.2)) if w > 0.0 else 0.0
            sink = smooth((w - 0.16) / 0.32)
            maw(frame, 0, 8 + 130 * sink, 176 * up, max(1.0 - shut, chew if v > 0.05 else 0.0), alpha * (1.0 - clamp01((sink - 0.7) / 0.3)), 0.92 - 0.14 * squeeze)
            k = clamp01((v + 0.24) / 0.5)
            crown(frame, 0, 4, 52 + 26 * k, 40 * math.sin(math.pi * k ** 0.7), 1.7, 10, 0.5, alpha * (1.0 - clamp01((k - 0.7) / 0.3)), 0.3)
            pop(frame, 0, -146, v, 30, 54.0, 0.1)
            pop(frame, 0, -60, w, 30, 54.0, 0.1)
        pop(frame, -42, self.WAIST, u, 20, 40.0, 0.09)
        pop(frame, 42, self.WAIST, u, 20, 40.0, 0.09)

    @staticmethod
    def particles():
        return join(spray(11411, 18, 0, 42, (60, 140), (10, 110), SwallowWholeHit.BITE, kind=GRIT, steps=(5, 6, 7), life=(0.3, 0.5), size=(2, 2, 3)),
                    spray(11412, 26, 0, 120, (40, 130), (40, 150), SwallowWholeHit.BITE + SwallowWholeHit.BEATS[0], kind=GRIT, steps=(5, 6, 7), life=(0.5, 0.9), size=(2, 2, 3)))


# ---------------------------------------------------------------------------
# Il granchio nel duello
# ---------------------------------------------------------------------------

def furrow(frame, x0, x1, y, high, alpha=1.0, seed=0.0, lit=0.0):
    """La riga nella sabbia vista quasi da terra: il solco scuro e davanti l'argine rialzato, chiaro in cima."""
    if x1 - x0 < 3.0:
        return
    x = frame.px
    inside = (x >= x0) & (x <= x1)
    ends = np.clip(np.minimum(x - x0, x1 - x) / 16.0, 0.0, 1.0) ** 0.6
    top = high * ends * (0.78 + 0.22 * np.abs(np.sin(x * 0.13 + seed)))
    for off, size, steps in ((-high * 0.72, 0.72, (0, 3, 4)), (high * 0.1, 1.0, (0, 4, 6))):
        up = y + off - frame.py
        frame.fill(inside & (up >= -1.6) & (up <= top * size + 1.6), steps[0], MAIN, alpha)
        frame.fill(inside & (up >= 0.0) & (up <= top * size), steps[1], MAIN, alpha)
        frame.fill(inside & (up >= top * size - 2.4) & (up <= top * size), steps[2], MAIN, alpha)
        if off < 0:
            frame.fill(inside & (np.abs(frame.py - y + high * 0.3) <= high * 0.3 * ends), 0, MAIN, alpha)
            if lit > 0.0:
                frame.fill(inside & (np.abs(frame.py - y + high * 0.3) <= high * 0.14 * ends * lit), 7, MAIN, alpha)


class LineLay(Hit):
    """A Line in the Sand, mentre la traccia: la punta di una chela enorme ara il terreno davanti ai suoi piedi, da una parte all'altra, e la riga resta."""

    PREVIEW = "earth"
    SIZE = (260, 120)
    ORIGIN = (130, 88)
    BITE = 0.14
    SECONDS = 1.0
    FADE = 0.24
    DRAW = 0.5

    def draw(self, frame):
        t, alpha = self.t, self.shown()
        k = smooth((t - self.BITE) / self.DRAW)
        tip = -104 + 208 * k
        furrow(frame, -108, tip, 8, 13.0, alpha, 0.0, 1.0 - clamp01((t - 0.5) / 0.3))
        down = clamp01(t / self.BITE) ** 1.5
        up = clamp01((t - self.BITE - self.DRAW) / 0.16)
        if up < 1.0:
            x, y = tip, 9 - 70 * (1.0 - down) - 60 * up ** 1.5
            # La sabbia che si apre davanti alla punta.
            if 0.0 < k < 1.0:
                throb = 1.0 + 0.1 * math.sin(t * 60)
                sheaf(frame, x, 12, -1.45, -0.3, 44 * throb, 0.0, t * 20, alpha, 4)
                sheaf(frame, x, 12, math.pi + 0.5, math.pi + 1.45, 26 * throb, 0.0, t * 23, alpha, 3)
            claw(frame, x, y + 2, 46, -math.pi + 0.95, alpha * (1.0 - up), 0.3)
        pop(frame, -104, 8, t - self.BITE, 20, 36.0, 0.09)

    @staticmethod
    def particles():
        r = Rng(11421)
        out = Emitter()
        for _ in range(26):
            k = r.range(0, 1)
            out.add(GRIT, (-104 + 208 * smooth(k), 4, 2), (r.range(-20, 90), r.range(60, 140), r.range(-50, 50)), r.range(0.3, 0.5), r.pick([2, 2, 3]), step=r.pick([4, 5, 6]), delay=LineLay.BITE + LineLay.DRAW * k)
        return out


class LineSnap(Hit):
    """A Line in the Sand, quando la passa: la riga si accende e si alza tutta insieme come una cresta di denti di sabbia, che gli afferra le gambe fino alla vita."""

    PREVIEW = "earth"
    SIZE = (270, 170)
    ORIGIN = (135, 142)
    BITE = 0.16
    SECONDS = 1.05
    FADE = 0.26

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        furrow(frame, -112, 112, 10, 13.0, alpha, 0.0, clamp01(t / 0.1))
        if t > 0.1:
            order = sorted(range(9), key=lambda n: -abs(n - 4))
            for n in order:
                off = (n - 4) / 4.0
                late = 0.02 * abs(n - 4)
                up = ease_out(clamp01((t - 0.1 - late) / 0.1)) * (1.0 - smooth((u - 0.5) / 0.3))
                tall = (86 - 50 * abs(off) ** 1.3) * up * (1.0 + 0.06 * math.sin(t * 22 + n))
                x = off * 96
                bend = -off * tall * 0.34
                if tall < 4:
                    continue
                wide = 17.0 - 4.0 * abs(off)
                tip, left, right = (x + bend, 9 - tall), (x - wide, 11), (x + wide, 11)
                mid, elbow = (x + wide * 0.1, 13), (x + bend * 0.3 - wide * 0.1, 9 - tall * 0.5)
                facet(frame, [(tip[0], tip[1] - 3), (left[0] - 2, 12), (right[0] + 2, 12)], 0, MAIN, alpha)
                facet(frame, [tip, left, mid, elbow], 5, MAIN, alpha)
                facet(frame, [tip, elbow, mid, right], 3, MAIN, alpha)
                facet(frame, [tip, (left[0] + wide * 0.3, 11), left], 6, MAIN, alpha)
                for v in (0.3, 0.55):
                    w = wide * (1.0 - v) * 0.9
                    capsule(frame, x + bend * v - w, 9 - tall * v + 2, x + bend * v + w * 0.9, 9 - tall * v - 1, 0.7, 2, MAIN, alpha)
        for x in (-34, 0, 34):
            pop(frame, x, -24, u - 0.02 * (x == 0), 22 if x == 0 else 15, 46.0, 0.09)

    @staticmethod
    def particles():
        r = Rng(11422)
        out = Emitter()
        for _ in range(40):
            x = r.range(-104, 104)
            out.add(GRIT, (x, 6, r.range(-4, 6)), (r.range(-50, 50), r.range(90, 230), r.range(-50, 50)), r.range(0.4, 0.8), r.pick([2, 2, 3]), step=r.pick([4, 5, 6, 7]), delay=0.11 + 0.0006 * abs(x))
        return out


class CastlesInTheAirHit(Hit):
    """Castles in the Air: i piani del castello gli piovono addosso uno dopo l'altro, sempre più grossi, e si sfasciano; l'ultimo è la base intera, in testa. La sabbia gli si ammucchia ai piedi."""

    PREVIEW = "earth"
    SIZE = (300, 250)
    ORIGIN = (150, 218)
    BITE = 0.18
    SECONDS = 1.6
    FADE = 0.28
    BEATS = (0.18, 0.36, 0.54, 0.76)
    # Dove batte, mezza larghezza, da che parte arriva.
    FLOORS = ((-18, -66, 17.0, -1), (20, -44, 20.0, -1), (-12, -36, 23.0, -1), (14, -76, 27.0, -1), (0, -104, 40.0, 0))

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        beats = (0.0,) + self.BEATS
        pile = sum(ease_out(clamp01((u - beat - 0.1) / 0.3)) * (0.13 if n < 4 else 0.48) for n, beat in enumerate(beats))
        dune(frame, 0, 8, 60 + 46 * pile, 46 * pile, alpha)
        for n, (x, y, size, side) in enumerate(self.FLOORS):
            v = u - beats[n]
            if v < -self.BITE:
                continue
            if v < 0.0:
                go = (v + self.BITE) / self.BITE
                if side:
                    px, py = -168 + (x + 168) * go, -70 + (y + 70) * go - 62 * math.sin(math.pi * go) * (1.0 - 0.35 * go)
                    turn = -2.2 * (1.0 - go)
                else:
                    px, py, turn = x, y - 26 - 130 * (1.0 - go ** 1.7), 0.0
                    for off in (-30, 0, 30):
                        capsule(frame, off, py - size * 1.7, off, py - size * 1.0, 2.4, 5, MAIN, alpha)
                bucket(frame, px, py, size, turn, alpha, 0, True, 1.0, 3 if n < 4 else 4)
            else:
                k = clamp01(v / (0.36 if n < 4 else 0.5))
                if k < 1.0:
                    rubble(frame, x, y, size * (2.0 if n < 4 else 2.2), k, 2.0 + n, alpha, 8 if n < 4 else 13, size * 0.34, 34.0 if n < 4 else 62.0)
            pop(frame, x, y, v, 22 + (14 if n == 4 else 0), 44.0 + (26 if n == 4 else 0), 0.1)

    @staticmethod
    def particles():
        beats = (0.0,) + CastlesInTheAirHit.BEATS
        return join(*[spray(11431 + n, 10 if n < 4 else 26, x, -y, (40, 140), (20, 150), CastlesInTheAirHit.BITE + beats[n], kind=GRIT, steps=(3, 4, 5, 6), life=(0.4, 0.8), size=(2, 3, 3)) for n, (x, y, _s, _w) in enumerate(CastlesInTheAirHit.FLOORS)])


# ---------------------------------------------------------------------------
# Il ratto canguro nel duello
# ---------------------------------------------------------------------------

class BiteTheDustHit(Hit):
    """Bite the Dust: un getto di sabbia parte da terra e gli sale dritto in faccia; la nuvola gli si chiude attorno agli occhi e non se ne va."""

    PREVIEW = "earth"
    SIZE = (280, 220)
    ORIGIN = (172, 184)
    BITE = 0.16
    SECONDS = 1.25
    FADE = 0.3
    EYES = (0.0, -94.0)

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        ex, ey = self.EYES
        # Il getto: grosso e sfrangiato in punta, si svuota da dietro.
        head, tail = clamp01(t / self.BITE), clamp01((t - 0.3) / 0.22)
        if tail < 1.0:
            spot = lambda v: (-160 + (ex + 160) * v, 2 + (ey - 2) * v - 34 * math.sin(math.pi * v) * (1.0 - 0.3 * v))
            points = [spot(v) for v in np.linspace(tail, max(head, tail + 0.01), 26)]
            wides = []
            for k in range(26):
                v = tail + (head - tail) * k / 25
                wides.append((9 + 22 * v) * (1.0 + 0.16 * math.sin(k * 1.9 - t * 50)))
            grains(frame, jet(frame, points, wides), math.floor(t * 30), alpha)
        if u > 0.0:
            grown = ease_out(clamp01(u / 0.14))
            # La nuvola a fascia davanti agli occhi: gira piano e perde sabbia.
            drip = clamp01((u - 0.2) / 0.5)
            for n in range(5):
                x = ex + (n - 2) * 17 * (0.7 + 0.3 * grown)
                long = (26 + 20 * abs(math.sin(n * 2.3))) * drip
                line = [(x + 2 * math.sin(v * 6 + t * 8 + n), ey + 10 + long * v) for v in np.linspace(0.0, 1.0, 9)]
                stroke(frame, line, 4.6, ((1.0, 1), (0.66, 4), (0.3, 6)), alpha, 0.7)
            balls = []
            for n in range(7):
                a = u * 3.4 + n * 1.3
                balls.append((ex + (n - 3) * 14 * grown + 3 * math.sin(a), ey + 5 * math.cos(a * 1.3) + 1.6 * abs(n - 3), (25 - 3.0 * abs(n - 3)) * grown))
            grains(frame, cloud(frame, balls), 3.0 + math.floor(t * 12), alpha, 1 if u < 0.06 else 0)
        pop(frame, ex - 8, ey, u, 28, 52.0, 0.1)

    @staticmethod
    def particles():
        r = Rng(11441)
        out = Emitter()
        for _ in range(26):
            out.add(GRIT, (-4 + r.range(-10, 10), 94 + r.range(-10, 10), 4), (r.range(-60, 150), r.range(-20, 130), r.range(-60, 60)), r.range(0.3, 0.6), r.pick([2, 2, 3]), step=r.pick([4, 5, 6, 7]), delay=BiteTheDustHit.BITE + r.range(0, 0.08))
        for _ in range(24):
            out.add(GRIT, (r.range(-38, 38), 86, 4), (r.range(-12, 12), r.range(-10, 10), 0), r.range(0.4, 0.7), r.pick([1, 2, 2]), step=r.pick([4, 5, 6]), delay=BiteTheDustHit.BITE + r.range(0.2, 0.7))
        return out


class ByLeapsAndBoundsHit(Hit):
    """By Leaps and Bounds: dal cielo due piedi lunghissimi di sabbia gli calano in testa; il colpo gli corre giù per il corpo, e la terra si apre ai due lati."""

    PREVIEW = "earth"
    SIZE = (310, 262)
    ORIGIN = (155, 224)
    BITE = 0.17
    SECONDS = 1.15
    FADE = 0.28
    HEAD = -104.0

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        go = clamp01(t / self.BITE) ** 1.5
        push = ease_out(clamp01(u / 0.1))
        if u > 0.0:
            # Il colpo che scende: anelli schiacciati, uno dopo l'altro, fino a terra.
            for n in range(4):
                v = u - 0.035 * n
                if 0.0 < v < 0.24:
                    k = v / 0.24
                    oval(frame, 0, self.HEAD + 32 * (n + 0.4), 40 + 44 * ease_out(k), 8 + 7 * k, 5.4 * (1.0 - k) + 0.8, 6 if n % 2 else 7, MAIN, alpha * (1.0 - k))
            w = u - 0.1
            if w > 0.0:
                k = clamp01(w / 0.6)
                up = math.sin(math.pi * clamp01(k * 1.08) ** 0.6)
                size = math.sin(math.pi * (0.12 + 0.88 * k) ** 0.8)
                fade = alpha * (1.0 - clamp01((k - 0.66) / 0.34))
                for a0, a1, big in ((-1.44, -0.78, 1.0), (-0.9, -0.1, 0.82), (math.pi + 0.78, math.pi + 1.44, 1.0), (math.pi + 0.1, math.pi + 0.9, 0.82)):
                    sheaf(frame, 20 if a0 < 1.0 else -20, 10, a0, a1, (124 * size + 14 * k) * big, 20 + 96 * k ** 1.7, a1 * 2.0, fade, 3)
                dune(frame, 0, 10, 92 * ease_out(k), 15 * ease_out(k), alpha)
        # Le due piante lunghissime: cadono, gli si stampano addosso, restano un attimo e svaniscono.
        gone = clamp01((u - 0.2) / 0.16)
        if gone < 1.0:
            y = -236 + (self.HEAD + 20 + 236) * go + 12 * push
            long = 116 * (1.0 + 0.1 * math.sin(math.pi * clamp01(u / 0.12)))
            if u < 0.0:
                for x in (-46, -22, 22, 46):
                    capsule(frame, x, y - 110, x, y - 52, 2.6, 5, MAIN, alpha)
            for way in (-1, 1):
                sole(frame, way * 24, y, -math.pi / 2 + way * 0.1, long, alpha * (1.0 - gone), 1 if 0.0 <= u < 0.06 else 0)
        pop(frame, 0, self.HEAD, u, 40, 74.0, 0.11)
        pop(frame, 0, 0, u - 0.1, 30, 60.0, 0.1)

    @staticmethod
    def particles():
        return join(spray(11451, 16, 0, 104, (60, 150), (10, 110), ByLeapsAndBoundsHit.BITE, kind=GRIT, steps=(4, 5, 6, 7), life=(0.3, 0.6), size=(2, 2, 3)),
                    spray(11452, 36, 0, 8, (70, 200), (110, 270), ByLeapsAndBoundsHit.BITE + 0.1, kind=GRIT, steps=(3, 4, 5, 6), life=(0.5, 0.95), size=(2, 3, 3)))


# ---------------------------------------------------------------------------
# Il serpente nel duello
# ---------------------------------------------------------------------------

class PearlsBeforeSwineHit(Hit):
    """Pearls Before Swine: una perla grande come la sua testa gli gira davanti agli occhi, avanti e indietro, e si lascia dietro un nastro d'aria: lui non può fare a meno di guardarla."""

    PREVIEW = "air"
    SIZE = (270, 190)
    ORIGIN = (135, 178)
    BITE = 0.18
    SECONDS = 1.5
    FADE = 0.28

    def _spot(self, t):
        # Un otto sdraiato davanti alla faccia.
        a = (t - self.BITE) * 7.4 + math.pi * 0.5
        k = smooth(t / self.BITE)
        x, y = math.cos(a) * 66, -96 + math.sin(a * 2.0) * 17
        return -150 + (x + 150) * k, -40 + (y + 40) * k - 26 * math.sin(math.pi * k)

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        long = min(t, 0.46)
        points = [self._spot(t - long + long * v) for v in np.linspace(0.0, 1.0, 34)]
        for wide, step in ((9.5, 2), (7.0, 4), (4.0, 6), (1.6, 7)):
            for k, (p, q) in enumerate(zip(points, points[1:])):
                w = (k / 33) ** 1.2
                if wide * w > 0.4:
                    capsule(frame, *p, *q, wide * w, step, MAIN, alpha)
        x, y = points[-1]
        pearl(frame, x, y, 18.0, alpha, 1.0, t)
        pop(frame, x, y, u, 34, 60.0, 0.11)

    @staticmethod
    def particles():
        r = Rng(11461)
        out = Emitter()
        for _ in range(26):
            a = r.range(0, math.tau)
            out.add(STAR, (math.cos(a) * r.range(20, 74), 96 + math.sin(a) * 24, 4), (r.range(-20, 20), r.range(-24, 24), 0), r.range(0.3, 0.55), r.pick([2, 3, 3]), step=7, delay=PearlsBeforeSwineHit.BITE + r.range(0, 0.9), bounce=False)
        return out


class ComeFullCircleHit(Hit):
    """Come Full Circle: la perla gli corre attorno dai piedi alla testa, un giro per colpo, e ogni giro resta acceso; all'ultimo i cerchi si stringono tutti insieme e lo tirano su."""

    PREVIEW = "air"
    SIZE = (290, 240)
    ORIGIN = (145, 208)
    BITE = 0.16
    SECONDS = 1.6
    FADE = 0.28
    BEATS = (0.17, 0.34, 0.51, 0.74)
    LAPS = 5

    def draw(self, frame):
        t, u, alpha = self.t, self.after(), self.shown()
        beats = (0.0,) + self.BEATS
        last = u - beats[-1]
        tight = ease_out(clamp01(last / 0.12)) if last > 0 else 0.0
        lift = 30 * ease_out(clamp01((last - 0.06) / 0.3)) if last > 0 else 0.0

        def ring(n, go, thick, hot):
            # Davanti a lui il nastro è pieno; passando dietro si assottiglia e sparisce.
            y = -14 - 23 * n
            wide = (70 - 5 * abs(n - 1.6)) * (1.0 - 0.3 * tight)
            line, fat = [], []
            for v in np.linspace(-0.07, min(go, 0.57), 30):
                a = math.pi + math.tau * v
                line.append((math.cos(a) * wide, y - 20.7 * v - math.sin(a) * 17 - lift))
                fat.append(math.sin(math.pi * clamp01((v + 0.07) / 0.64)) ** 0.55)
            lines.append((line, fat, thick, hot))

        lines = []
        head = None
        for n in range(self.LAPS):
            begin = (beats[n - 1] if n else -self.BITE) + 0.0
            go = clamp01((u - begin) / (beats[n] - begin))
            if go <= 0.0:
                break
            fresh = 1.0 - clamp01((u - beats[n]) / 0.16)
            flash = math.sin(math.pi * clamp01(last / 0.2)) if last > 0 else 0.0
            ring(n, go, 5.4 + 2.6 * fresh + 2.4 * flash, 1 if fresh > 0.3 or flash > 0.3 else 0)
            if go < 1.0 or n == self.LAPS - 1:
                a = math.pi + math.tau * go
                head = (math.cos(a) * (70 - 5 * abs(n - 1.6)) * (1.0 - 0.3 * tight), -14 - 23 * n - 20.7 * go - math.sin(a) * 17 - lift, -math.sin(a))
        for line, fat, thick, hot in lines:
            for wide, step in ((1.0, 2), (0.72, 4 + hot), (0.4, 6 + hot), (0.15, 7)):
                for k, (p, q) in enumerate(zip(line, line[1:])):
                    if thick * wide * fat[k] > 0.3:
                        capsule(frame, *p, *q, thick * wide * fat[k], min(step, 7), MAIN, alpha)
        if head is not None and (head[2] >= 0.0 or abs(head[0]) >= 30):
            pearl(frame, head[0], head[1], 11.5, alpha * (1.0 - clamp01((last - 0.3) / 0.2)), 1.0, t)
        for n, beat in enumerate(beats):
            pop(frame, -58 if n < 4 else 0, -18 - 23 * n if n < 4 else CHEST - 10, u - beat, 20 if n < 4 else 36, 40.0 if n < 4 else 72.0, 0.1)
        if last > 0.05:
            # L'aria che lo solleva: lame dritte ai due lati.
            for n in range(6):
                v = clamp01((last - 0.05 - 0.02 * n) / 0.36)
                if 0.0 < v < 1.0:
                    x = (-1 if n % 2 else 1) * (30 + 15 * (n // 2))
                    y = 6 - 150 * ease_out(v)
                    petal(frame, x, y + 62 * (1.0 - v), x, y, 11, ((1.0, 3), (0.55, 6), (0.3, 7)), alpha * (1.0 - v ** 2), MAIN, 0.7)

    @staticmethod
    def particles():
        beats = (0.0,) + ComeFullCircleHit.BEATS
        return join(*[spray(11471 + n, 7 if n < 4 else 24, -40 if n < 4 else 0, 18 + 23 * n if n < 4 else 50, (40, 140), (10, 90 if n < 4 else 220), ComeFullCircleHit.BITE + beats[n], life=(0.2, 0.45), size=(1, 2)) for n in range(5)])


# ---------------------------------------------------------------------------
# Le tabelle per il forno
# ---------------------------------------------------------------------------

ELEVEN_SHEETS = ({"tail_fin_slap": TailFinSlap} | _parts("sand_pellet", SandPellet, False) | _parts("head_stomp", HeadStomp, False) | _parts("air_coil", AirCoil, False)
                 | _parts("turn_the_tide", TurnTheTide) | _parts("swallow_whole", SwallowWhole)
                 | _parts("a_line_in_the_sand", ALineInTheSand, False) | _parts("castles_in_the_air", CastlesInTheAir)
                 | {"bite_the_dust": BiteTheDust, "bite_the_dust3d_body": DustKick, "bite_the_dust3d_one": BiteTheDustOne}
                 | _parts("by_leaps_and_bounds", ByLeapsAndBounds) | _parts("pearls_before_swine", PearlsBeforeSwine) | {"come_full_circle": ComeFullCircle})
ELEVEN_VOLUMES = {
    "tail_fin_slap3d": TailFinSlap3D, "sand_pellet3d": SandPellet3D, "head_stomp3d": HeadStomp3D, "air_coil3d": AirCoil3D,
    "turn_the_tide3d": TurnTheTide3D, "swallow_whole3d": SwallowWhole3D, "a_line_in_the_sand3d": ALineInTheSand3D, "castles_in_the_air3d": CastlesInTheAir3D,
    "bite_the_dust3d": BiteTheDust3D, "by_leaps_and_bounds3d": ByLeapsAndBounds3D, "pearls_before_swine3d": PearlsBeforeSwine3D,
    "come_full_circle3d": span_volume("ComeFullCircle3D", "Come Full Circle: la strada della perla a mezz'aria, lunga quanto il tratto.", "come_full_circle", ComeFullCircle.RADIUS, 13.0, 5.0, circle_bits),
}
ELEVEN_LINKS = {"signatures/%s" % name: name for name in ("turn_the_tide", "swallow_whole", "a_line_in_the_sand", "castles_in_the_air", "bite_the_dust", "by_leaps_and_bounds", "pearls_before_swine", "come_full_circle")}
ELEVEN_EXTRA_LIBRARY = ["tail_fin_slap", "sand_pellet", "head_stomp", "air_coil"]
ELEVEN_HITS = {
    "signatures/turn_the_tide": ("turn_the_tide_hit", TurnTheTideHit, "TRIP"),
    "signatures/swallow_whole": ("swallow_whole_hit", SwallowWholeHit, "SQUEEZE"),
    "signatures/castles_in_the_air": ("castles_in_the_air_hit", CastlesInTheAirHit, "PRESS"),
    "signatures/bite_the_dust": ("bite_the_dust_hit", BiteTheDustHit, "PUSH"),
    "signatures/by_leaps_and_bounds": ("by_leaps_and_bounds_hit", ByLeapsAndBoundsHit, "PRESS"),
    "signatures/pearls_before_swine": ("pearls_before_swine_hit", PearlsBeforeSwineHit, "TWIST"),
    "signatures/come_full_circle": ("come_full_circle_hit", ComeFullCircleHit, "TWIST"),
}
ELEVEN_MOMENTS = {"lay_sheet": {"signatures/a_line_in_the_sand": ("a_line_in_the_sand_lay", LineLay, None)},
                  "trigger_sheet": {"signatures/a_line_in_the_sand": ("a_line_in_the_sand_snap", LineSnap, None)}}
