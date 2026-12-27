"""Gli effetti delle 8 linee di mostri (docs/MOSTRI.md), per il forno.

Ogni classe e' un effetto pensato per una mossa precisa: il nome della mossa
e' nella prima riga. Come per gli altri effetti, i colori non sono scritti
qui: il gioco li mette con la scala dell'elemento del colpo.

Gli effetti con FLAT = True sono visti dall'alto e rivolti a destra: il gioco
li stende a terra e li gira nella direzione del colpo. Gli altri stanno in
piedi davanti alla camera, appoggiati nel punto colpito.
"""

import math

import numpy as np

from vfx_core import *  # noqa: F401,F403 - gli strumenti di disegno


# ---------------------------------------------------------------------------
# Pezzi di disegno usati da piu' effetti
# ---------------------------------------------------------------------------

def star(frame, x, y, arm, step=7, ramp=MAIN, alpha=1.0):
    """Crocetta a quattro punte, piu' scura verso le punte."""
    frame.put(x, y, step, ramp, alpha)
    for a in range(1, int(arm) + 1):
        for dx, dy in ((a, 0), (-a, 0), (0, a), (0, -a)):
            frame.put(x + dx, y + dy, step - (a * 3) // max(int(arm), 1), ramp, alpha)


def capsule(frame, x0, y0, x1, y1, half, step, ramp=MAIN, alpha=1.0):
    """Linea spessa con le punte tonde."""
    dx, dy = x1 - x0, y1 - y0
    length2 = dx * dx + dy * dy
    if length2 < 0.0001:
        frame.disc(x0, y0, half, step, ramp, alpha)
        return
    u = np.clip(((frame.px - x0) * dx + (frame.py - y0) * dy) / length2, 0.0, 1.0)
    d = np.hypot(frame.px - (x0 + u * dx), frame.py - (y0 + u * dy))
    frame.fill(d <= half, step, ramp, alpha)


def zigzag(seed, x0, y0, x1, y1, jag, parts):
    """I punti di una linea spezzata tra due punti, sempre uguale per lo stesso seme."""
    state = np.random.RandomState(seed)
    dx, dy = x1 - x0, y1 - y0
    length = math.hypot(dx, dy) or 1.0
    nx, ny = -dy / length, dx / length
    points = [(x0, y0)]
    for k in range(1, parts):
        u = k / parts
        off = state.uniform(-jag, jag)
        points.append((x0 + dx * u + nx * off, y0 + dy * u + ny * off))
    points.append((x1, y1))
    return points


def bolt(frame, points, core=7, halo=5, ramp=MAIN, alpha=1.0, thick=1.2):
    """Un fulmine lungo una linea spezzata: alone colorato e anima chiara."""
    for (ax, ay), (bx, by) in zip(points, points[1:]):
        capsule(frame, ax, ay, bx, by, thick, halo, ramp, alpha)
    for (ax, ay), (bx, by) in zip(points, points[1:]):
        frame.line(ax, ay, bx, by, core, ramp, alpha)


def arc(frame, cx, cy, radius, start, sweep, thick, step, ramp=MAIN, alpha=1.0, squash=1.0):
    """Un pezzo di anello: da "start" per "sweep" radianti."""
    dist, angle = frame.polar(cx, cy, squash)
    turn = np.mod(angle - start, math.tau)
    frame.fill((np.abs(dist - radius) <= thick * 0.5) & (turn <= sweep), step, ramp, alpha)


def cracks(frame, seed, reach, count, alpha, ramp=GREY, bright=2):
    """Crepe a raggiera sul terreno, attorno al punto d'appoggio."""
    state = np.random.RandomState(seed)
    # Per gli effetti a volume: le crepe sono roba a terra (vedi PartFrame).
    grounded = hasattr(frame, "begin_ground")
    if grounded:
        frame.begin_ground()
    for _ in range(count):
        angle = state.uniform(0, math.tau)
        length = reach * state.uniform(0.45, 0.95)
        frame.line(0, 0, math.cos(angle) * length, math.sin(angle) * length * GROUND, lambda u: bright - int(u * 2), ramp, alpha)
    if grounded:
        frame.end_ground()


def spike(frame, x, y, height, width, lean, alpha=1.0, ramp=MAIN):
    """Uno spuntone a due facce: una in ombra, una in luce, con la cresta chiara."""
    half = width * 0.5
    tipx, tipy = x + lean, y - height
    frame.tri(x - half, y, x, y + 1, tipx, tipy, 3, ramp, alpha)
    frame.tri(x, y + 1, x + half, y, tipx, tipy, 5, ramp, alpha)
    frame.line(x - half, y, tipx, tipy, 2, ramp, alpha)
    frame.line(x, y + 1, tipx, tipy, lambda u: 6 + int(u > 0.6), ramp, alpha)


def quad(frame, a, b, c, d, step, ramp=MAIN, alpha=1.0):
    """Quadrilatero pieno, dai quattro angoli in giro."""
    frame.tri(a[0], a[1], b[0], b[1], c[0], c[1], step, ramp, alpha)
    frame.tri(a[0], a[1], c[0], c[1], d[0], d[1], step, ramp, alpha)


def rock(frame, x, y, size, turn=0.0, alpha=1.0, ramp=MAIN, seed=7):
    """Un masso: sagoma irregolare a spigoli, fatta di facce piatte. Quelle
    girate verso la luce (in alto a sinistra) sono chiare, le altre in ombra."""
    state = np.random.RandomState(seed)
    count = 8
    angles = [math.tau * k / count + state.uniform(-0.28, 0.28) for k in range(count)]
    radii = [size * state.uniform(0.7, 1.08) for _ in range(count)]
    points = [(x + math.cos(a + turn) * r, y + math.sin(a + turn) * r) for a, r in zip(angles, radii)]
    # Il punto dove si incontrano le facce: spostato, cosi' sono tutte diverse.
    hub = (x + math.cos(turn + 0.9) * size * 0.22, y + math.sin(turn + 0.9) * size * 0.22)
    for k in range(count):
        a, b = points[k], points[(k + 1) % count]
        mid = math.atan2((a[1] + b[1]) * 0.5 - y, (a[0] + b[0]) * 0.5 - x)
        lit = -math.cos(mid) * 0.55 - math.sin(mid) * 0.83
        frame.tri(hub[0], hub[1], a[0], a[1], b[0], b[1], int(round(3.2 + lit * 2.2)), ramp, alpha)
    for k in range(count):
        a, b = points[k], points[(k + 1) % count]
        mid = math.atan2((a[1] + b[1]) * 0.5 - y, (a[0] + b[0]) * 0.5 - x)
        lit = -math.cos(mid) * 0.55 - math.sin(mid) * 0.83
        frame.line(a[0], a[1], b[0], b[1], 6 if lit > 0.75 else 1, ramp, alpha)   # il contorno, chiaro in cima
        if size >= 6 and k % 3 == 0:
            frame.line(hub[0], hub[1], a[0], a[1], 1, ramp, alpha)                 # una spaccatura
    if size >= 6:
        frame.put(hub[0] - size * 0.35, hub[1] - size * 0.45, 7, ramp, alpha)


def crystal(frame, x, y, height, width, lean=0.0, alpha=1.0, ramp=MAIN, both=False):
    """Un cristallo: un prisma a facce lisce con la punta a piramide. Una
    faccia in ombra, una in luce, la punta quasi bianca e un riflesso lungo
    lo spigolo. both = con la punta anche sotto (quando e' in volo)."""
    half = width * 0.5
    shoulder = height * 0.6
    ridge = -half * 0.25                       # lo spigolo tra le due facce, un po' a sinistra
    bl, bm, br = (x - half * 0.8, y), (x + ridge, y + 1.0), (x + half * 0.8, y)
    sx = x + lean * 0.6
    sl, sm, sr = (sx - half, y - shoulder), (sx + ridge, y - shoulder + 1.5), (sx + half, y - shoulder)
    tip = (x + lean, y - height)
    if both:
        low = (x - lean * 0.4, y + height * 0.3)
        frame.tri(bl[0], bl[1], bm[0], bm[1], low[0], low[1], 2, ramp, alpha)
        frame.tri(bm[0], bm[1], br[0], br[1], low[0], low[1], 4, ramp, alpha)
    quad(frame, bl, bm, sm, sl, 3, ramp, alpha)                # faccia in ombra
    quad(frame, bm, br, sr, sm, 5, ramp, alpha)                # faccia in luce
    frame.tri(sl[0], sl[1], sm[0], sm[1], tip[0], tip[1], 4, ramp, alpha)
    frame.tri(sm[0], sm[1], sr[0], sr[1], tip[0], tip[1], 6, ramp, alpha)
    frame.line(bl[0], bl[1], sl[0], sl[1], 2, ramp, alpha)
    frame.line(sl[0], sl[1], tip[0], tip[1], 3, ramp, alpha)
    frame.line(br[0], br[1], sr[0], sr[1], 4, ramp, alpha)
    frame.line(sr[0], sr[1], tip[0], tip[1], 7, ramp, alpha)
    frame.line(sl[0], sl[1], sm[0], sm[1], 5, ramp, alpha)     # lo scalino sotto la punta
    frame.line(sm[0], sm[1], sr[0], sr[1], 7, ramp, alpha)
    frame.line(bm[0], bm[1], sm[0], sm[1], 6, ramp, alpha)     # lo spigolo
    frame.line(sm[0], sm[1], tip[0], tip[1], 7, ramp, alpha)
    # Il riflesso: una riga bianca corta sulla faccia in luce.
    gx = (bm[0] + br[0]) * 0.5 + 0.5
    frame.line(gx + lean * 0.15, y - shoulder * 0.3, gx + lean * 0.45, y - shoulder * 0.8, 7, ramp, alpha)


def crag(frame, x, y, height, width, lean, alpha=1.0, ramp=MAIN):
    """Uno spuntone di roccia: una scheggia storta, con i bordi a tacche, una
    faccia in ombra e una in luce divise da uno spigolo, e le venature della pietra."""
    if height < 1.0:
        return
    up = (y - frame.py) / height                       # 0 a terra, 1 in punta
    half = width * 0.5
    across = frame.px - x - lean * up
    # I due bordi e lo spigolo, a tratti: le tacche sono dove il bordo rientra di colpo.
    left = -half * np.interp(up, [0.0, 0.3, 0.34, 0.62, 0.66, 1.0], [1.0, 0.82, 0.6, 0.42, 0.27, 0.0])
    right = half * np.interp(up, [0.0, 0.45, 0.5, 0.8, 0.84, 1.0], [1.0, 0.74, 0.52, 0.27, 0.14, 0.0])
    ridge = -half * np.interp(up, [0.0, 0.5, 1.0], [0.25, 0.1, 0.0])
    inside = (up >= 0.0) & (up <= 1.0) & (across >= left) & (across <= right)
    shade = inside & (across < ridge)
    sunny = inside & (across >= ridge)
    frame.fill(shade, 2, ramp, alpha)
    frame.fill(sunny, 4, ramp, alpha)
    frame.fill(sunny & (across > right - 1.6) & (up < 0.9), 5, ramp, alpha)
    # Venature: righe scure oblique, rade.
    veins = np.mod(frame.py * 1.0 + across * 0.45, 8.0) < 1.0
    frame.fill(shade & veins, 1, ramp, alpha)
    frame.fill(sunny & veins, 3, ramp, alpha)
    frame.fill(inside & (np.abs(across - ridge) <= 0.6), 6, ramp, alpha)   # lo spigolo
    frame.fill(inside & (across < left + 1.0), 1, ramp, alpha)             # il contorno in ombra
    frame.fill(inside & (up > 0.9), 6, ramp, alpha)
    frame.put(x + lean, y - height, 7, ramp, alpha)


def leaf_shape(frame, cx, cy, ux, uy, length, wide, alpha=1.0, ramp=MAIN):
    """Una foglia vista dall'alto: ovale a punta, con la nervatura chiara e il picciolo."""
    along = (frame.px - cx) * ux + (frame.py - cy) * uy
    across = -(frame.px - cx) * uy + (frame.py - cy) * ux
    v = np.clip(along / (length * 0.5), -1.0, 1.0)
    # Piu' panciuta verso il picciolo, a punta davanti.
    belly = wide * (1.0 - v * v) * (1.0 - 0.35 * v)
    body = (np.abs(along) <= length * 0.5) & (np.abs(across) <= belly)
    frame.fill(body, 3, ramp, alpha)
    frame.fill(body & (np.abs(across) <= belly - 0.9) & (across < 0), 5, ramp, alpha)
    frame.fill(body & (np.abs(across) <= belly - 0.9) & (across >= 0), 4, ramp, alpha)
    if wide > 2.0:
        # Le venature: righine oblique a intervalli.
        veins = np.mod(along - np.abs(across) * 1.2, 3.5) < 0.9
        frame.fill(body & veins & (np.abs(across) <= belly - 0.9), 6, ramp, alpha)
    half = length * 0.5
    frame.line(cx - ux * (half + 2.5), cy - uy * (half + 2.5), cx + ux * half, cy + uy * half, 7, ramp, alpha)


def plume(frame, tip, y, length, wide, alpha=1.0, ramp=MAIN):
    """Una piuma rivolta a destra: il calamo nudo dietro, le barbe che si
    allargano e si chiudono a punta, la costola chiara e un paio di spacchi."""
    start = tip - length
    u = np.clip((frame.px - start) / length, 0.0, 1.0)      # 0 al calamo, 1 in punta
    across = frame.py - y
    # Larga verso il fondo, affusolata davanti; sopra un po' piu' larga che sotto.
    vane = wide * np.clip((u - 0.16) / 0.2, 0.0, 1.0) ** 0.6 * (1.0 - u ** 2.4) ** 0.7
    vane = np.where(across < 0, vane, vane * 0.8)
    body = (u > 0.16) & (frame.px <= tip) & (np.abs(across) <= vane)
    # Due spacchi tra le barbe, obliqui all'indietro.
    split = np.zeros_like(body)
    for at in (0.42, 0.68):
        split |= (np.abs(frame.px - (start + length * at) + np.abs(across) * 1.3) < 0.7) & (np.abs(across) > 1.2)
    body &= ~split
    frame.fill(body, 3, ramp, alpha)
    frame.fill(body & (np.abs(across) <= vane - 0.9) & (across < 0), 6, ramp, alpha)
    frame.fill(body & (np.abs(across) <= vane - 0.9) & (across >= 0), 5, ramp, alpha)
    # Le barbe: righine oblique appena piu' scure.
    barbs = np.mod(frame.px + np.abs(across) * 1.3, 6.0) < 1.0
    frame.fill(body & barbs & (np.abs(across) <= vane - 0.9) & (np.abs(across) > 1.5), 4, ramp, alpha)
    frame.line(start - 2, y, tip + 1, y, 7, ramp, alpha)    # il calamo e la costola


class Flecks:
    """Scintille viste dall'alto: non cadono, rallentano e si spengono."""

    def __init__(self):
        self.items = []

    def add(self, x, y, vx, vy, life, delay=0.0, step=7, ramp=MAIN):
        self.items.append([x, y, vx, vy, life, life, delay, step, ramp])

    def update(self, dt):
        for p in self.items:
            if p[6] > 0.0:
                p[6] -= dt
                continue
            p[2] *= 1.0 - 3.0 * dt
            p[3] *= 1.0 - 3.0 * dt
            p[0] += p[2] * dt
            p[1] += p[3] * dt
            p[4] -= dt
        self.items = [p for p in self.items if p[4] > 0.0]

    def draw(self, frame):
        if getattr(frame, "no_particles", False):
            return
        for x, y, vx, vy, life, total, delay, step, ramp in self.items:
            if delay > 0.0:
                continue
            k = life / total
            frame.put(x, y, step - 3 + int(k * 3.9), ramp, min(1.0, k * 2.5))
            frame.put(x - vx * 0.012, y - vy * 0.012, step - 4 + int(k * 2.9), ramp, min(1.0, k * 2.0))


class Effect:
    """La base comune: tiene il tempo e, se ci sono, fa avanzare le particelle."""

    FPS = 30
    RADIUS = 1.0

    def __init__(self):
        self.t = 0.0
        self.ps = None
        self.flecks = None
        self.setup()

    def setup(self):
        pass

    def step(self, dt):
        pass

    def update(self, dt):
        self.t += dt
        if self.ps is not None:
            self.ps.update(dt)
        if self.flecks is not None:
            self.flecks.update(dt)
        self.step(dt)


# ---------------------------------------------------------------------------
# Fuoco - furetto mascherato
# ---------------------------------------------------------------------------

class Thrust(Effect):
    """Stoccata: un affondo sottile e velocissimo, con le scintille che partono di lato."""

    SIZE = (72, 32)
    ORIGIN = (8, 16)
    SECONDS = 0.3
    RADIUS = 3.0  # lunghezza
    WIDTH = 1.0
    FLAT = True

    def setup(self):
        r = Rng(201)
        self.flecks = Flecks()
        for _ in range(16):
            x = r.range(6, 44)
            self.flecks.add(x, r.range(-2, 2), r.range(60, 160), r.sign() * r.range(30, 110), r.range(0.1, 0.22), x / 480.0)

    def draw(self, frame):
        t = self.t
        length = self.RADIUS * PPU
        tip = length * ease_out(t / 0.09)
        fade = 1.0 if t < 0.1 else max(0.0, 1.0 - (t - 0.1) / 0.2)
        half = 5.5 * (0.35 + 0.65 * fade)
        # La lama: larga alla base, a punta in fondo.
        frame.tri(0, -half, 0, half, tip, 0, 4, MAIN, min(1.0, fade * 1.2))
        frame.tri(2, -half * 0.6, 2, half * 0.6, tip, 0, 6, MAIN, min(1.0, fade * 1.5))
        frame.tri(4, -half * 0.25, 4, half * 0.25, tip, 0, 7, MAIN, min(1.0, fade * 2.0))
        # Strisce d'aria ai lati.
        for k, off in enumerate((-8, 8, -11, 11)):
            start = tip * (0.15 + 0.1 * k)
            frame.line(start, off, min(tip * 0.85, start + 20), off, lambda u: 5 - int(u * 3), MAIN, 0.8 * fade)
        self.flecks.draw(frame)
        if t < 0.14:
            star(frame, tip, 0, 5 if t > 0.09 else 3)
            frame.glow(tip, 0, 12.0, 0.6)
        frame.glow(tip * 0.5, 0, tip * 0.5 + 4, 0.25 * fade, 0.3)


class TailWhip(Effect):
    """Frustata di coda: una mezzaluna di fuoco fa tutto il giro e lascia un anello che brucia."""

    SIZE = (128, 96)
    ORIGIN = (64, 60)
    SECONDS = 0.75
    RADIUS = 2.5

    def setup(self):
        self.rng = Rng(202)
        self.ps = Particles(self.rng)
        self.spawned = 0

    def head(self):
        return -math.pi * 0.5 + math.tau * ease_out(self.t / 0.3)

    def step(self, dt):
        # Braci che schizzano via dal punto dove sta passando la coda.
        reach = self.RADIUS * PPU * 0.85
        while self.spawned < 40 and self.spawned / 40.0 <= min(self.t / 0.3, 1.0):
            a = -math.pi * 0.5 + math.tau * ease_out(self.spawned / 40.0)
            r = self.rng
            self.ps.spawn(SPARK, math.cos(a) * reach, math.sin(a) * reach * GROUND - 2, math.cos(a) * r.range(60, 190), math.sin(a) * r.range(40, 120) - r.range(20, 90), r.range(0.15, 0.4), floor=False)
            self.spawned += 1

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU * 0.85
        head = self.head()
        dist, angle = frame.polar(0, 0, GROUND)
        behind = np.mod(head - angle, math.tau)
        swept = min(t / 0.3, 1.0) * math.tau
        burn = max(0.0, 1.0 - max(t - 0.3, 0.0) / 0.4)
        # L'anello lasciato dalla coda: piu' caldo dove e' appena passata.
        trail = (behind <= swept) & (np.abs(dist - reach) <= 3.0)
        frame.fill(trail, 3, MAIN, 0.8 * burn)
        frame.fill(trail & (behind < 2.6) & (np.abs(dist - reach) <= 2.0), 5, MAIN, burn)
        if t < 0.34:
            # La mezzaluna: larga in testa, sottile in coda.
            thick = 9.0 * (1.0 - behind / 1.6)
            moon = (behind < 1.6) & (np.abs(dist - reach) <= thick * 0.5)
            frame.fill(moon, 5, MAIN)
            frame.fill(moon & (behind < 1.0) & (np.abs(dist - reach) <= thick * 0.32), 6, MAIN)
            frame.fill(moon & (behind < 0.45) & (np.abs(dist - reach) <= thick * 0.2), 7, MAIN)
            frame.glow(math.cos(head) * reach, math.sin(head) * reach * GROUND, 16.0, 0.55)
        for k in range(12):
            a = math.tau * k / 12 - math.pi * 0.5
            passed = np.mod(head - a, math.tau) <= swept
            if passed and burn > 0.1:
                flame(frame, math.cos(a) * reach, math.sin(a) * reach * GROUND, 3.4, (t * 2.3 + k * 0.37) % 1.0, burn)
        self.ps.draw(frame, "front")
        frame.glow(0, 0, reach * 1.2, 0.22 * burn, GROUND)


class Leap(Effect):
    """Balzo fiammante: una cometa di fuoco piomba dall'alto, poi l'impatto."""

    SIZE = (144, 144)
    ORIGIN = (72, 112)
    SECONDS = 0.95
    RADIUS = 2.5
    FALL = 0.16

    def setup(self):
        self.rng = Rng(203)
        self.ps = Particles(self.rng)
        self.landed = False

    def step(self, dt):
        if self.t >= self.FALL and not self.landed:
            self.landed = True
            r = self.rng
            reach = self.RADIUS * PPU
            for _ in range(12):
                a = r.range(-math.pi, 0)
                self.ps.spawn(FIRE, math.cos(a) * r.range(0, reach * 0.35), -5 + math.sin(a) * 6, math.cos(a) * r.range(20, 80), -r.range(10, 50), r.range(0.3, 0.6), r.range(reach * 0.1, reach * 0.2), WARM, smokes=r.chance(0.5))
            for _ in range(46):
                a = r.range(0, math.tau)
                s = r.range(110, 330)
                self.ps.spawn(SPARK, 0, -5, math.cos(a) * s, math.sin(a) * s * 0.7 - 60, r.range(0.2, 0.5), floor=r.range(-reach, reach) * 0.5)
            for k in range(16):
                a = math.tau * k / 16
                self.ps.spawn(DUST, math.cos(a) * 6, math.sin(a) * 5, math.cos(a) * r.range(70, 110), math.sin(a) * 80 * GROUND - 5, r.range(0.4, 0.6), r.range(3, 4.5), GREY, back=math.sin(a) < 0, floor=False)

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        if t < self.FALL:
            # La cometa scende di traverso, lasciandosi dietro la coda.
            k = (t / self.FALL) ** 1.6
            x, y = -46 * (1.0 - k), -104 * (1.0 - k) - 6
            for j in range(8):
                back = j / 7.0
                frame.disc(x - 9 * back * 1.6, y - 20 * back * 1.6, 6.5 * (1.0 - back * 0.8), 5 - int(back * 3), MAIN, 1.0 - back * 0.5)
            frame.disc(x, y, 6, 6, MAIN)
            frame.disc(x, y, 4, 7, MAIN)
            frame.glow(x, y, 18.0, 0.6)
            frame.disc(0, 0, reach * 0.3 * k + 2, 0, GREY, 0.4 + 0.3 * k, GROUND)  # l'ombra
            return
        u = t - self.FALL
        scorch = 1.0 - min(max((u - 0.4) / 0.35, 0.0), 1.0)
        frame.disc(0, 0, reach * 0.5, 1, GREY, 0.7 * scorch, GROUND)
        cracks(frame, 23, reach * 0.8, 7, scorch)
        k = u / 0.4
        if k < 1.0:
            radius = reach * (0.25 + 0.8 * ease_out(k))
            thick = max(1.0, 6.0 * (1.0 - k))
            frame.ring(0, 0, radius, thick, 6 if k < 0.4 else 4, MAIN, min(1.0, (1.0 - k) * 1.7), half="back")
        self.ps.draw(frame, "back")
        self.ps.draw(frame, "front")
        if k < 1.0:
            frame.ring(0, 0, radius, thick, 6 if k < 0.4 else 4, MAIN, min(1.0, (1.0 - k) * 1.7), half="front")
        if u < 0.05:
            frame.disc(0, -6, reach * 0.5, 7, MAIN, 1.0, 0.8)
            frame.glow(0, -6, reach * 1.5, 0.9)
        elif u < 0.2:
            rays(frame, 0, -6, reach * (1.0 - (u - 0.05) / 0.15) + 5, 1.0 - (u - 0.05) / 0.15, 9, 11)
        frame.glow(0, 0, reach * 1.1, 0.3 * max(0.0, 1.0 - u / 0.5), GROUND)


# ---------------------------------------------------------------------------
# Acqua - medusa-ciclope
# ---------------------------------------------------------------------------

class Pulse(Effect):
    """Pulsazione: due onde d'acqua si allargano attorno, con le gocce che saltano."""

    SIZE = (112, 80)
    ORIGIN = (56, 48)
    SECONDS = 0.7
    RADIUS = 2.2
    PREVIEW = "water"

    def setup(self):
        r = Rng(211)
        self.ps = Particles(r)
        for k in range(22):
            a = math.tau * k / 22 + r.range(-0.1, 0.1)
            self.ps.spawn(GRIT, math.cos(a) * 8, math.sin(a) * 8 * GROUND, math.cos(a) * r.range(60, 120), math.sin(a) * 80 * GROUND - r.range(60, 150), r.range(0.3, 0.55), r.pick([1, 1, 2]), MAIN, step=r.pick([6, 7, 7]), back=math.sin(a) < 0, floor=math.sin(a) * 30 * GROUND)

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        fade = max(0.0, 1.0 - t / 0.6)
        frame.disc(0, 0, reach * min(1.0, t / 0.25 + 0.2), 2, MAIN, 0.35 * fade, GROUND)
        self.ps.draw(frame, "back")
        for start, strong in ((0.0, 1.0), (0.13, 0.7)):
            k = (t - start) / 0.5
            if 0.0 <= k < 1.0:
                radius = reach * (0.15 + 0.85 * ease_out(k))
                frame.ring(0, 0, radius, 3.5 * (1.0 - k) + 1.0, 4, MAIN, min(1.0, (1.0 - k) * 1.6) * strong)
                frame.ring(0, 0, radius, 1.5 * (1.0 - k) + 0.6, 7 if k < 0.5 else 6, MAIN, min(1.0, (1.0 - k) * 2.0) * strong)
                # Schiuma: puntini chiari sulla cresta dell'onda.
                for j in range(14):
                    a = math.tau * j / 14 + start * 9.0
                    frame.put(math.cos(a) * radius, math.sin(a) * radius * GROUND - 1, 7, MAIN, min(1.0, (1.0 - k) * 2.0))
        self.ps.draw(frame, "front")
        if t < 0.05:
            frame.disc(0, -2, 6, 7, MAIN, 1.0, 0.8)
        frame.glow(0, 0, reach * 0.9, 0.28 * fade, GROUND)


class Gaze(Effect):
    """Sguardo paralizzante: archi sottili che corrono nel cono, e scariche che immobilizzano."""

    SIZE = (104, 96)
    ORIGIN = (8, 48)
    SECONDS = 0.65
    RADIUS = 5.0
    ANGLE = 70.0
    FLAT = True
    PREVIEW = "water"

    def setup(self):
        r = Rng(212)
        half = math.radians(self.ANGLE) * 0.5
        self.jolts = [{"a": r.range(-half * 0.85, half * 0.85), "d": r.range(0.3, 0.95), "when": r.range(0.12, 0.45), "seed": k} for k in range(9)]

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        half = math.radians(self.ANGLE) * 0.5
        dist, angle = frame.polar(0, 0)
        cone = np.abs(angle) <= half
        for n in range(4):
            k = (t - n * 0.08) / 0.36
            if 0.0 < k < 1.0:
                radius = reach * ease_out(k)
                fade = min(1.0, (1.0 - k) * 1.8)
                frame.fill(cone & (np.abs(dist - radius) <= 2.2), 4, MAIN, 0.8 * fade)
                frame.fill(cone & (np.abs(dist - radius - 0.8) <= 0.9), 7 if k < 0.6 else 6, MAIN, fade)
        # Le scariche della paralisi: piccoli lampi che compaiono dove gli archi sono passati.
        for jolt in self.jolts:
            age = (t - jolt["when"]) / 0.14
            if 0.0 < age < 1.0:
                x, y = math.cos(jolt["a"]) * reach * jolt["d"], math.sin(jolt["a"]) * reach * jolt["d"]
                pts = zigzag(jolt["seed"] * 7 + int(age * 3), x - 5, y - 4, x + 5, y + 4, 2.5, 4)
                bolt(frame, pts, 7, 5, MAIN, 1.0 - age * 0.5, 0.8)
        if t < 0.3:
            # L'occhio che si spalanca, alla punta del cono.
            open_ = min(t / 0.06, 1.0) * (1.0 - max(t - 0.2, 0.0) / 0.1)
            frame.disc(3, 0, 6 * open_, 6, MAIN, 1.0, 0.75)
            frame.disc(4, 0, 3 * open_, 7, MAIN)
            frame.glow(4, 0, 16.0, 0.6 * open_)
        frame.glow(reach * 0.5, 0, reach * 0.45, 0.14 * max(0.0, 1.0 - t / 0.5))


class Bubble(Effect):
    """Bolla sul domatore: una sfera d'acqua con il riflesso; alla fine scoppia in gocce."""

    SIZE = (80, 80)
    ORIGIN = (40, 58)
    INTRO = 0.2
    LOOP = 0.8
    SECONDS = 1.3
    RADIUS = 1.4
    PREVIEW = "water"

    def setup(self):
        self.rng = Rng(213)
        self.ps = Particles(self.rng)
        self.popped = False
        self.small = [{"x": self.rng.range(-12, 12), "phase": self.rng.range(0, 1), "size": self.rng.pick([1, 1, 2])} for _ in range(6)]

    def step(self, dt):
        if self.t >= self.INTRO + self.LOOP and not self.popped:
            self.popped = True
            r = self.rng
            for k in range(24):
                a = math.tau * k / 24
                self.ps.spawn(GRIT, math.cos(a) * 22, -18 + math.sin(a) * 22, math.cos(a) * r.range(50, 130), math.sin(a) * r.range(50, 130) - 30, r.range(0.2, 0.4), r.pick([1, 2]), MAIN, step=r.pick([6, 7]))

    def draw(self, frame):
        t = self.t
        out_at = self.INTRO + self.LOOP
        gone = min(max((t - out_at) / 0.1, 0.0), 1.0)
        pop = ease_out(t / self.INTRO)
        size = (0.5 + 0.5 * pop + 0.14 * math.sin(min(t / self.INTRO, 1.0) * math.pi)) * (1.0 + 0.25 * gone)
        alpha = 1.0 - gone
        phase = ((t - self.INTRO) % self.LOOP) / self.LOOP
        cy, radius = -18.0, 23.0 * size
        dist, angle = frame.polar(0, cy)
        # La pelle della bolla ondeggia appena.
        skin = radius + np.sin(angle * 3.0 + phase * math.tau) * 0.9
        frame.ring(0, 0, radius * 0.8, 1.5, 3, MAIN, 0.7 * alpha, half="back")
        frame.fill(dist <= skin, 2, MAIN, 0.22 * alpha)
        frame.fill((dist <= skin) & (dist > skin - 3.5), 4, MAIN, 0.55 * alpha)
        frame.fill(np.abs(dist - skin) <= 0.9, 6, MAIN, alpha)
        # Il riflesso in alto a sinistra e uno piu' piccolo in basso a destra.
        shine = np.mod(angle + 2.7, math.tau)
        frame.fill((np.abs(dist - radius * 0.76) <= 1.6) & (shine < 0.9), 7, MAIN, alpha)
        frame.fill((np.abs(dist - radius * 0.8) <= 1.0) & (np.mod(angle - 0.5, math.tau) < 0.45), 6, MAIN, alpha)
        if gone == 0.0:
            for b in self.small:
                age = (phase + b["phase"]) % 1.0
                frame.disc(b["x"] + math.sin(age * 9.0) * 2, cy + radius * 0.6 - age * radius * 1.2, b["size"], 6, MAIN, 1.0 - age * 0.6)
        frame.ring(0, 0, radius * 0.8, 1.5, 4, MAIN, 0.8 * alpha, half="front")
        self.ps.draw(frame, "front")
        frame.glow(0, cy, radius * 1.3, 0.18 * alpha + 0.5 * max(0.0, 1.0 - t / 0.12))


class Rain(Effect):
    """Downpour: una nuvoletta sopra un nemico, la pioggia che cade sotto e il bordo bagnato a terra, con pochi schizzi."""

    SIZE = (116, 116)
    ORIGIN = (58, 82)
    # Il combattimento la ridisegna ogni 0,4 secondi, dov'è arrivato il nemico: un giro
    # dura altrettanto, così le gocce non saltano.
    INTRO = 0.1
    LOOP = 0.4
    SECONDS = 0.6
    RADIUS = 3.0
    PREVIEW = "water"
    HIGH = 36.0
    PUFFS = ((-15, 2, 7.0), (-7, -3, 9.0), (4, -5, 10.0), (14, 0, 8.0), (1, 3, 9.0))

    def setup(self):
        r = Rng(214)
        reach = self.RADIUS * PPU
        self.drops = []
        for _ in range(16):
            a, d = r.range(0, math.tau), math.sqrt(r.range(0, 1)) * reach * 0.5
            self.drops.append({"x": math.cos(a) * d, "y": math.sin(a) * d * GROUND, "phase": r.range(0, 1)})

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        show = min(1.0, (t + 0.03) / self.INTRO) * (1.0 - min(max((t - self.INTRO - self.LOOP) / 0.1, 0.0), 1.0))
        if show <= 0.0:
            return
        phase = ((t - self.INTRO) % self.LOOP) / self.LOOP
        grounded = hasattr(frame, "begin_ground")
        if grounded:
            frame.begin_ground()
        # Il bordo: un filo a tratti, non un lago.
        for n in range(16):
            arc(frame, 0, 0, reach, n * math.tau / 16, 0.26, 1.2, 5 if n % 4 == 0 else 3, MAIN, 0.85 * show, GROUND)
        if grounded:
            frame.end_ground()
        # Gli schizzi: goccioline che saltano dove la pioggia arriva.
        for drop in self.drops:
            age = (phase + drop["phase"]) % 1.0
            if age >= 0.5:
                k = (age - 0.5) / 0.5
                for side, tall in ((-1, 5.0), (1, 4.0)):
                    frame.put(drop["x"] + side * (1 + 3.5 * k), drop["y"] - math.sin(k * math.pi) * tall, 7 - int(k * 2), MAIN, (1.0 - k * 0.7) * show)
        for drop in self.drops:
            age = (phase + drop["phase"]) % 1.0
            if age < 0.5:
                # Dalla nuvola a terra: una riga corta che si apre appena.
                k = age / 0.5
                x = drop["x"] * (0.55 + 0.45 * k)
                y = -self.HIGH + 8 + (self.HIGH - 8 + drop["y"]) * k
                frame.line(x, y - 6, x, y, lambda u: 4 + int(u * 3.4), MAIN, show)
        for grow, step in ((1.6, 1), (0.0, 3)):
            for x, y, size in self.PUFFS:
                frame.disc(x, -self.HIGH + y, size + grow, step, MAIN, show, 0.8)
        for x, y, size in self.PUFFS[:4]:
            frame.disc(x - 1.5, -self.HIGH + y - size * 0.3, size * 0.55, 5, MAIN, show, 0.7)


# ---------------------------------------------------------------------------
# Terra - talpa-geode
# ---------------------------------------------------------------------------

class RockSpike(Effect):
    """Spuntone: una punta di pietra esce di scatto da sotto il nemico, poi si sbriciola."""

    SIZE = (72, 88)
    ORIGIN = (36, 64)
    SECONDS = 0.75
    RADIUS = 1.0
    PREVIEW = "earth"

    def setup(self):
        self.rng = Rng(221)
        self.ps = Particles(self.rng)
        r = self.rng
        for _ in range(18):
            self.ps.spawn(GRIT, r.range(-8, 8), -1, r.range(-90, 90), -r.range(70, 210), r.range(0.3, 0.6), r.pick([1, 2]), MAIN, step=r.pick([3, 4, 5]))
        for k in range(8):
            a = math.tau * k / 8
            self.ps.spawn(DUST, math.cos(a) * 5, math.sin(a) * 4, math.cos(a) * 50, math.sin(a) * 30 - 6, r.range(0.3, 0.5), r.range(2.5, 4), GREY, back=math.sin(a) < 0, floor=False)
        self.crumbled = False

    def step(self, dt):
        if self.t >= 0.48 and not self.crumbled:
            self.crumbled = True
            r = self.rng
            for _ in range(22):
                self.ps.spawn(GRIT, r.range(-8, 8), -r.range(2, 36), r.range(-50, 50), -r.range(0, 60), r.range(0.2, 0.4), r.pick([1, 2]), MAIN, step=r.pick([3, 4, 5]))

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        gone = min(max((t - 0.48) / 0.16, 0.0), 1.0)
        show = min(1.0, t / 0.06) * (1.0 - gone)
        frame.disc(0, 0, reach * 1.1, 1, GREY, 0.6 * show, GROUND)
        cracks(frame, 31, reach * 1.5, 7, show)
        self.ps.draw(frame, "back")
        up = min(t / 0.1, 1.0)
        grow = (1.0 + 0.3 * math.sin(up * math.pi) - (1.0 - up) ** 2) * (1.0 - 0.5 * gone)
        alpha = 1.0 - gone
        crag(frame, -10, 1, 15 * grow, 10, -3, alpha)
        crag(frame, 11, 2, 11 * grow, 9, 3, alpha)
        crag(frame, 0, 3, 42 * grow, 20, 2.0, alpha)
        self.ps.draw(frame, "front")
        if t < 0.1:
            frame.glow(0, -8, reach * 1.6, 0.6 * (1.0 - t / 0.1))
            star(frame, 2.0, 3 - 42 * grow, 3)


class Crack(Effect):
    """Colpo d'artigli: una crepa corre a zig-zag lungo la linea e sputa schegge ai lati."""

    SIZE = (120, 40)
    ORIGIN = (8, 20)
    SECONDS = 0.7
    RADIUS = 6.0
    WIDTH = 1.2
    FLAT = True
    PREVIEW = "earth"

    def setup(self):
        r = Rng(222)
        length = self.RADIUS * PPU
        self.path = zigzag(5, 0, 0, length, 0, 4.5, 13)
        self.branches = []
        for k in (3, 6, 8, 11):
            x, y = self.path[k]
            side = r.sign()
            self.branches.append((k, zigzag(k, x, y, x + r.range(4, 9), y + side * r.range(6, 11), 1.5, 3)))
        self.flecks = Flecks()
        for _ in range(26):
            x = r.range(0, length)
            self.flecks.add(x, r.range(-2, 2), r.range(-20, 40), r.sign() * r.range(40, 120), r.range(0.15, 0.35), x / length * 0.2, r.pick([5, 6, 7]))

    def draw(self, frame):
        t = self.t
        length = self.RADIUS * PPU
        head = length * ease_out(t / 0.2)
        fade = 1.0 - min(max((t - 0.45) / 0.25, 0.0), 1.0)
        hot = max(0.0, 1.0 - t / 0.3)
        seen = [p for p in self.path if p[0] <= head]
        if len(seen) >= 2:
            for (ax, ay), (bx, by) in zip(seen, seen[1:]):
                capsule(frame, ax, ay, bx, by, 3.2, 3, MAIN, 0.9 * fade)   # i bordi sollevati
            for (ax, ay), (bx, by) in zip(seen, seen[1:]):
                capsule(frame, ax, ay, bx, by, 1.6, 0, GREY, fade)          # il buio della fessura
            if hot > 0.0:
                for (ax, ay), (bx, by) in zip(seen, seen[1:]):
                    frame.line(ax, ay, bx, by, 7 if hot > 0.5 else 6, MAIN, hot)
        for k, pts in self.branches:
            if self.path[k][0] <= head:
                bolt(frame, pts, 0, 2, GREY, fade, 0.8)
        self.flecks.draw(frame)
        if t < 0.22:
            star(frame, head, seen[-1][1] if seen else 0, 3)
            frame.glow(head, 0, 12.0, 0.5)
        frame.glow(head * 0.5, 0, head * 0.5 + 4, 0.25 * hot, 0.3)


class Boulder(Effect):
    """Sasso lanciato: un masso cade dall'alto, si spacca a terra e solleva polvere."""

    SIZE = (128, 152)
    ORIGIN = (64, 116)
    SECONDS = 1.0
    RADIUS = 2.5
    FALL = 0.22
    PREVIEW = "earth"

    def setup(self):
        self.rng = Rng(223)
        self.ps = Particles(self.rng)
        self.landed = False
        self.chunks = []

    def step(self, dt):
        # I pezzi del masso: saltano via, rimbalzano una volta e restano a terra.
        for c in self.chunks:
            c["vy"] += GRAVITY * dt
            c["x"] += c["vx"] * dt
            c["y"] += c["vy"] * dt
            c["turn"] += c["spin"] * dt
            if c["y"] > c["ground"]:
                c["y"] = c["ground"]
                c["vy"] = -abs(c["vy"]) * 0.3 if abs(c["vy"]) > 60 else 0.0
                c["vx"] *= 0.45
                c["spin"] *= 0.3
        if self.t >= self.FALL and not self.landed:
            self.landed = True
            r = self.rng
            reach = self.RADIUS * PPU
            for k in range(6):
                a = -math.pi / 2 + (k - 2.5) * 0.5 + r.range(-0.15, 0.15)
                speed = r.range(110, 190)
                self.chunks.append({"x": r.range(-5, 5), "y": -8.0, "vx": math.cos(a) * speed, "vy": math.sin(a) * speed, "size": r.range(4.0, 7.5), "turn": r.range(0, 6), "spin": r.sign() * r.range(5, 12), "ground": r.range(-reach, reach) * 0.4, "seed": 20 + k})
            for _ in range(34):
                a = -math.pi / 2 + r.range(-1.4, 1.4)
                s = r.range(90, 260)
                self.ps.spawn(GRIT, r.range(-8, 8), -3, math.cos(a) * s, math.sin(a) * s, r.range(0.5, 0.9), 2, MAIN, step=r.pick([3, 4, 5, 6]), floor=r.range(-reach, reach) * 0.6)
            for k in range(20):
                a = math.tau * k / 20
                self.ps.spawn(DUST, math.cos(a) * 8, math.sin(a) * 6, math.cos(a) * r.range(80, 120), math.sin(a) * 90 * GROUND - 6, r.range(0.45, 0.75), r.range(3.5, 5.5), GREY, back=math.sin(a) < 0, floor=False)
            for _ in range(8):
                self.ps.spawn(DUST, r.range(-reach * 0.3, reach * 0.3), -4, r.range(-15, 15), -r.range(30, 70), r.range(0.5, 0.8), r.range(4, 6), GREY, floor=False)

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        if t < self.FALL:
            k = (t / self.FALL) ** 2
            y = -130 * (1.0 - k) - 10
            frame.disc(0, 0, reach * 0.25 + reach * 0.25 * k, 0, GREY, 0.35 + 0.4 * k, GROUND)   # l'ombra che cresce
            for off in (-7, 1, 8):
                frame.line(off, y - 44 - abs(off), off, y - 18, lambda u: 1 + int(u * 2.5), MAIN, 0.7)
            rock(frame, 0, y, 17, t * 7.0)
            return
        u = t - self.FALL
        crater = 1.0 - min(max((u - 0.45) / 0.3, 0.0), 1.0)
        frame.disc(0, 0, reach * 0.55, 1, GREY, 0.7 * crater, GROUND)
        frame.disc(0, 0, reach * 0.32, 0, GREY, 0.85 * crater, GROUND)
        cracks(frame, 41, reach * 0.95, 9, crater)
        k = u / 0.4
        if k < 1.0:
            radius = reach * (0.2 + 0.85 * ease_out(k))
            frame.ring(0, 0, radius, max(1.0, 5.0 * (1.0 - k)), 5 if k < 0.4 else 3, MAIN, min(1.0, (1.0 - k) * 1.6), half="back")
        self.ps.draw(frame, "back")
        for c in sorted(self.chunks, key=lambda q: q["ground"]):
            rock(frame, c["x"], c["y"] - c["size"] * 0.6, c["size"], c["turn"], crater, MAIN, c["seed"])
        self.ps.draw(frame, "front")
        if k < 1.0:
            frame.ring(0, 0, radius, max(1.0, 5.0 * (1.0 - k)), 5 if k < 0.4 else 3, MAIN, min(1.0, (1.0 - k) * 1.6), half="front")
        if u < 0.05:
            frame.disc(0, -4, reach * 0.4, 7, MAIN, 1.0, 0.75)
            frame.glow(0, -4, reach * 1.3, 0.7)
        frame.glow(0, 0, reach, 0.25 * max(0.0, 1.0 - u / 0.4), GROUND)


class Drill(Effect):
    """Trivella: il terreno si gonfia, poi una colonna di terra e sassi esplode verso l'alto, avvitandosi."""

    SIZE = (128, 152)
    ORIGIN = (64, 120)
    SECONDS = 0.95
    RADIUS = 2.5
    RISE_AT = 0.15
    PREVIEW = "earth"

    def setup(self):
        self.rng = Rng(224)
        self.ps = Particles(self.rng)
        self.out = False

    def step(self, dt):
        if self.t >= self.RISE_AT and not self.out:
            self.out = True
            r = self.rng
            for _ in range(60):
                a = -math.pi / 2 + r.range(-0.5, 0.5)
                s = r.range(180, 420)
                self.ps.spawn(GRIT, r.range(-8, 8), -2, math.cos(a) * s, math.sin(a) * s, r.range(0.5, 0.95), r.pick([1, 2, 2]), MAIN, step=r.pick([2, 3, 4, 5]), delay=r.range(0, 0.12))
            for _ in range(12):
                self.ps.spawn(DUST, r.range(-10, 10), -r.range(2, 20), r.range(-30, 30), -r.range(40, 120), r.range(0.4, 0.7), r.range(4, 6.5), GREY, delay=r.range(0, 0.1), floor=False)
            for k in range(14):
                a = math.tau * k / 14
                self.ps.spawn(DUST, math.cos(a) * 8, math.sin(a) * 6, math.cos(a) * 85, math.sin(a) * 65 - 5, r.range(0.4, 0.6), r.range(3, 4.5), GREY, back=math.sin(a) < 0, floor=False)

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        hold = 1.0 - min(max((t - 0.6) / 0.3, 0.0), 1.0)
        swell = min(t / self.RISE_AT, 1.0)
        frame.disc(0, 0, reach * 0.6 * swell, 1, GREY, 0.7 * hold, GROUND)
        frame.disc(0, 0, reach * 0.3 * swell, 0, GREY, 0.85 * hold, GROUND)
        cracks(frame, 51, reach * (0.4 + 0.6 * swell), 9, hold)
        self.ps.draw(frame, "back")
        u = t - self.RISE_AT
        if 0.0 <= u < 0.5:
            # La punta della trivella: un cono di roccia che esce girando, con le scanalature che scorrono.
            out = ease_out(u / 0.12)
            back = min(max((u - 0.3) / 0.2, 0.0), 1.0)
            tall = 78.0 * out * (1.0 - back)
            wide = 15.0
            if tall > 2.0:
                up = -frame.py / tall                      # 0 alla base, 1 in punta
                half = wide * (1.0 - up)
                cone = (up >= 0.0) & (up <= 1.0) & (np.abs(frame.px) <= half)
                side = frame.px / np.maximum(half, 0.5)    # da -1 a 1 attraverso il cono
                frame.fill(cone, 3, MAIN)
                frame.fill(cone & (side > -0.2), 4, MAIN)
                frame.fill(cone & (side > 0.45), 5, MAIN)
                groove = np.mod(frame.py * 0.55 - side * 5.0 + u * 90.0, 9.0)
                frame.fill(cone & (groove < 2.2), 1, MAIN)
                frame.fill(cone & (groove >= 2.2) & (groove < 3.6), 6, MAIN)
                frame.fill(cone & (np.abs(np.abs(frame.px) - half) <= 0.8), 2, MAIN)
                star(frame, 0, -tall, 3 if u < 0.2 else 1)
                frame.glow(0, -tall * 0.5, 22.0, 0.25 * (1.0 - back))
        self.ps.draw(frame, "front")
        if 0.0 <= u < 0.05:
            frame.disc(0, -4, reach * 0.45, 7, MAIN, 1.0, 0.75)
            frame.glow(0, -10, reach * 1.4, 0.8)
        frame.glow(0, 0, reach, 0.25 * swell * hold, GROUND)


class CrystalRain(Effect):
    """Pioggia di cristalli: tanti cristalli cadono uno dopo l'altro, si piantano e vanno in pezzi."""

    SIZE = (152, 164)
    ORIGIN = (76, 110)
    SECONDS = 1.5
    RADIUS = 3.5
    PREVIEW = "earth"

    def setup(self):
        self.rng = Rng(225)
        self.ps = Particles(self.rng)
        r = self.rng
        reach = self.RADIUS * PPU
        self.shards = []
        for n in range(11):
            a, d = n * 2.39996, reach * 0.9 * math.sqrt((n + 0.5) / 11)
            self.shards.append({"x": math.cos(a) * d, "y": math.sin(a) * d * GROUND, "at": 0.08 * n, "h": r.range(19, 28), "w": r.range(8.5, 11.5), "lean": r.range(-2, 2), "hit": False, "broke": False})

    def step(self, dt):
        r = self.rng
        for s in self.shards:
            if self.t >= s["at"] + 0.13 and not s["hit"]:
                s["hit"] = True
                for _ in range(5):
                    a = r.range(0, math.tau)
                    self.ps.spawn(SPARK, s["x"], s["y"] - 2, math.cos(a) * r.range(50, 130), -r.range(40, 120), r.range(0.12, 0.28), floor=s["y"] + 2)
            if self.t >= s["at"] + 0.55 and not s["broke"]:
                s["broke"] = True
                for _ in range(6):
                    self.ps.spawn(GRIT, s["x"] + r.range(-2, 2), s["y"] - r.range(2, s["h"]), r.range(-60, 60), -r.range(10, 80), r.range(0.2, 0.4), 1, MAIN, step=r.pick([5, 6, 7]), floor=s["y"] + 2)

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        show = min(1.0, t / 0.1) * (1.0 - min(max((t - 1.25) / 0.25, 0.0), 1.0))
        frame.ring(0, 0, reach, 1.5, 3, MAIN, 0.7 * show)
        frame.disc(0, 0, reach, 1, GREY, 0.3 * show, GROUND)
        for s in sorted(self.shards, key=lambda q: q["y"]):
            u = t - s["at"]
            if u < 0.0:
                continue
            if u < 0.13:
                # In caduta: il cristallo intero, di traverso, con la scia.
                k = u / 0.13
                x, y = s["x"] - 26 * (1.0 - k), s["y"] - 96 * (1.0 - k)
                frame.line(x - 7, y - s["h"] - 22, x - 1, y - s["h"], lambda v: 2 + int(v * 3.5), MAIN, 0.8)
                crystal(frame, x, y, s["h"], s["w"], -s["h"] * 0.27, 1.0, MAIN, both=True)
                frame.glow(x, y - s["h"] * 0.5, 7.0, 0.3)
            elif u < 0.6:
                gone = min(max((u - 0.55) / 0.05, 0.0), 1.0)
                # Piantato: quello grande e uno piccolo che gli spunta di fianco.
                side = 1 if s["lean"] >= 0 else -1
                crystal(frame, s["x"] - side * s["w"] * 0.7, s["y"] + 1, s["h"] * 0.45, s["w"] * 0.7, -side * 3.0, 1.0 - gone)
                crystal(frame, s["x"], s["y"], s["h"], s["w"], s["lean"], 1.0 - gone)
                if u < 0.2:
                    star(frame, s["x"] + s["lean"], s["y"] - s["h"], 3)
                    frame.glow(s["x"], s["y"] - 4, 9.0, 0.5)
                    frame.ring(s["x"], s["y"], 2 + (u - 0.13) * 90, 1.0, 6, MAIN, 1.0 - (u - 0.13) / 0.07)
                elif int((u + s["at"]) * 14) % 5 == 0:
                    # Ogni tanto luccica.
                    star(frame, s["x"] + s["lean"] * 0.5 + 1, s["y"] - s["h"] * 0.7, 1)
        self.ps.draw(frame, "front")
        frame.glow(0, 0, reach, 0.12 * show, GROUND)


# ---------------------------------------------------------------------------
# Natura - lumaca-felce
# ---------------------------------------------------------------------------

class Brambles(Effect):
    """Rovi: tralci spinosi che crescono da terra, ondeggiano finche' durano e poi appassiscono."""

    SIZE = (64, 56)
    ORIGIN = (32, 42)
    INTRO = 0.35
    LOOP = 0.6
    SECONDS = 1.3
    FPS = 20
    RADIUS = 1.0
    PREVIEW = "nature"

    def setup(self):
        r = Rng(231)
        self.vines = [{"x": r.range(-13, 13), "y": r.range(-5, 5), "h": r.range(16, 30), "curl": r.range(1.6, 2.8), "lean": r.range(-7, 7), "phase": r.range(0, 1), "side": r.sign()} for _ in range(6)]
        self.vines.sort(key=lambda v: v["y"])

    def draw(self, frame):
        t = self.t
        out_at = self.INTRO + self.LOOP
        gone = min(max((t - out_at) / 0.35, 0.0), 1.0)
        grown = ease_out(t / self.INTRO) * (1.0 - gone * 0.6)
        phase = ((t - self.INTRO) % self.LOOP) / self.LOOP if t >= self.INTRO else 0.0
        alpha = 1.0 - gone
        frame.disc(0, 0, 17, 1, GREY, 0.5 * min(1.0, t / 0.1) * alpha, GROUND)
        for vine in self.vines:
            sway = math.sin((phase + vine["phase"]) * math.tau) * 1.6
            last = None
            parts = 16
            for k in range(parts + 1):
                s = k / parts * grown
                x = vine["x"] + math.sin(s * vine["curl"] * 2.2 + vine["phase"] * 6.0) * 5.0 * s + (vine["lean"] + sway) * s * s
                y = vine["y"] - s * vine["h"]
                if last is not None:
                    capsule(frame, last[0], last[1], x, y, 1.4 * (1.0 - s * 0.55), 2, MAIN, alpha)
                    frame.line(last[0] + vine["side"] * 0.8, last[1], x + vine["side"] * 0.8, y, 4, MAIN, alpha)
                    if k % 3 == 0:
                        # Una spina, a destra e a sinistra alternate.
                        way = vine["side"] * (1 if (k // 3) % 2 == 0 else -1)
                        frame.put(x + way * 2, y - 1, 5, MAIN, alpha)
                        frame.put(x + way * 3, y - 2, 6, MAIN, alpha)
                last = (x, y)
            if last is not None and grown > 0.5:
                frame.put(last[0], last[1] - 1, 6, MAIN, alpha)


class ThornFlower(Effect):
    """Fiori di spine: un fiore che sboccia sui rovi cresciuti al massimo, ondeggia finche' resta e poi appassisce.

    Gambo e foglie con la scala dell'elemento; i petali con quella del fuoco
    vero (WARM), perche' si distinguano dai rovi verdi."""

    SIZE = (28, 34)
    ORIGIN = (14, 30)
    INTRO = 0.3
    LOOP = 0.8
    SECONDS = 1.45
    FPS = 20
    RADIUS = 0.6
    PREVIEW = "nature"

    def draw(self, frame):
        t = self.t
        out_at = self.INTRO + self.LOOP
        gone = min(max((t - out_at) / 0.35, 0.0), 1.0)
        grown = ease_out(min(t / self.INTRO, 1.0))
        phase = ((t - self.INTRO) % self.LOOP) / self.LOOP if t >= self.INTRO else 0.0
        alpha = 1.0 - gone
        sway = math.sin(phase * math.tau) * 1.2
        height = 16.0 * grown * (1.0 - 0.4 * gone)
        top_x = sway * grown + gone * 3.0
        top_y = -height
        frame.disc(0, 0, 5, 1, GREY, 0.45 * alpha, GROUND)
        # Il gambo, con due foglie.
        frame.line(0, 0, top_x, top_y, lambda u: 3 + int(u * 2), MAIN, alpha)
        for side, at in ((-1, 0.35), (1, 0.6)):
            lx, ly = top_x * at, top_y * at
            frame.line(lx, ly, lx + side * 4 * grown, ly - 2 * grown, 4, MAIN, alpha)
            frame.put(lx + side * 2 * grown, ly - 2 * grown, 5, MAIN, alpha)
        if grown < 0.4:
            return
        # La corolla: cinque petali e il cuore, piu' piccola mentre appassisce.
        open_k = min((grown - 0.4) / 0.6, 1.0) * (1.0 - 0.5 * gone)
        petal = 3.2 * open_k
        for k in range(5):
            a = math.tau * k / 5 + phase * 0.6
            px = top_x + math.cos(a) * petal
            py = top_y + math.sin(a) * petal * 0.8
            frame.disc(px, py, 1.9 * open_k + 0.4, 5 if k % 2 == 0 else 4, WARM, alpha)
        frame.disc(top_x, top_y, 1.3 * open_k + 0.3, 7, WARM, alpha)
        # Le spine attorno alla corolla.
        for k in range(5):
            a = math.tau * (k + 0.5) / 5
            frame.put(top_x + math.cos(a) * (petal + 2.6), top_y + math.sin(a) * (petal + 2.0), 6, MAIN, alpha)


class Unfurl(Effect):
    """Srotolata: la felce si srotola di colpo tutto attorno, come una frusta a spirale, e spinge via."""

    SIZE = (128, 96)
    ORIGIN = (64, 60)
    SECONDS = 0.7
    RADIUS = 2.5
    PREVIEW = "nature"

    def setup(self):
        self.rng = Rng(232)
        self.ps = Particles(self.rng, floor=None)
        self.burst = False

    def step(self, dt):
        if self.t >= 0.26 and not self.burst:
            self.burst = True
            r = self.rng
            reach = self.RADIUS * PPU
            for k in range(22):
                a = math.tau * k / 22
                self.ps.spawn(EMBER, math.cos(a) * reach * 0.9, math.sin(a) * reach * 0.9 * GROUND - 3, math.cos(a) * r.range(40, 110), math.sin(a) * 60 - r.range(10, 50), r.range(0.25, 0.45), step=6, floor=False)

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        turns = 2.4 * math.pi
        k = ease_out(t / 0.26)
        fade = 1.0 - min(max((t - 0.4) / 0.3, 0.0), 1.0)
        spin = t * 9.0
        last = None
        parts = 70
        for n in range(int(parts * k) + 1):
            v = n / parts
            a = v * turns + spin
            radius = reach * v
            x, y = math.cos(a) * radius, math.sin(a) * radius * GROUND - 3 - 5 * math.sin(v * math.pi)
            if last is not None:
                capsule(frame, last[0], last[1], x, y, 1.6 + 1.2 * v, 3, MAIN, fade)
                frame.line(last[0], last[1] - 1, x, y - 1, 5, MAIN, fade)
                if n % 3 == 0:
                    # Le foglioline ai lati dello stelo.
                    leaf = 2.5 + 4.5 * v
                    frame.line(x, y, x + math.cos(a) * leaf, y + math.sin(a) * leaf * GROUND - 1, lambda u: 6 - int(u * 2), MAIN, fade)
                    frame.line(x, y, x - math.cos(a) * leaf * 0.6, y - math.sin(a) * leaf * 0.6 * GROUND, 4, MAIN, fade)
            last = (x, y)
        if last is not None and k < 1.0:
            frame.disc(last[0], last[1], 3, 7, MAIN)
            frame.glow(last[0], last[1], 10.0, 0.5)
        u = (t - 0.24) / 0.3
        if 0.0 < u < 1.0:
            frame.ring(0, 0, reach * (0.85 + 0.25 * ease_out(u)), 3.0 * (1.0 - u) + 1, 6 if u < 0.4 else 4, MAIN, min(1.0, (1.0 - u) * 1.8))
        self.ps.draw(frame, "front")
        frame.glow(0, 0, reach, 0.2 * fade, GROUND)


class LeafFan(Effect):
    """Ventaglio di foglie: foglie taglienti partono a ventaglio nel cono, girando su se stesse."""

    SIZE = (120, 104)
    ORIGIN = (8, 52)
    SECONDS = 0.6
    RADIUS = 6.0
    ANGLE = 60.0
    FLAT = True
    PREVIEW = "nature"

    def setup(self):
        r = Rng(233)
        half = math.radians(self.ANGLE) * 0.5
        self.leaves = [{"a": -half * 0.9 + half * 1.8 * k / 8, "delay": r.range(0, 0.08), "spin": r.range(0, 1), "reach": r.range(0.88, 1.0)} for k in range(9)]

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        for leaf in self.leaves:
            k = (t - leaf["delay"]) / 0.42
            if k <= 0.0 or k >= 1.0:
                continue
            d = reach * leaf["reach"] * ease_out(k)
            fade = min(1.0, (1.0 - k) * 2.2)
            cx, cy = math.cos(leaf["a"]) * d, math.sin(leaf["a"]) * d
            ux, uy = math.cos(leaf["a"]), math.sin(leaf["a"])
            # La scia tratteggiata dietro la foglia.
            for j in range(1, 9):
                if j % 2 == 0:
                    frame.put(cx - ux * j * 2.6, cy - uy * j * 2.6, 4 - j // 3, MAIN, fade * (1.0 - j / 9.0))
            # La foglia gira su se stessa: di piatto, di tre quarti, di taglio.
            wide = (3.6, 2.4, 1.0, 2.4)[int(t * 18 + leaf["spin"] * 4) % 4]
            leaf_shape(frame, cx, cy, ux, uy, 13.0, wide, fade)
            frame.glow(cx, cy, 5.0, 0.18 * fade)
        if t < 0.1:
            frame.disc(3, 0, 4 * (1.0 - t / 0.1) + 2, 7, MAIN)
            frame.glow(4, 0, 16.0, 0.5)


# ---------------------------------------------------------------------------
# Aria - colibri'-vortice
# ---------------------------------------------------------------------------

class Needle(Effect):
    """Ago d'aria (proiettile, rivolto a destra): sottile e chiaro, con gli anelli d'aria che lascia dietro. Si ripete."""

    SIZE = (40, 16)
    ORIGIN = (32, 8)
    INTRO = 0.0
    LOOP = 0.3
    SECONDS = 0.3
    FPS = 20
    RADIUS = 1.0
    PREVIEW = "water"

    def draw(self, frame):
        phase = (self.t % self.LOOP) / self.LOOP
        for k in range(3):
            age = (phase + k / 3.0) % 1.0
            x = -6 - age * 20
            # Un anello d'aria visto di taglio: un ovale stretto e alto.
            dist = np.hypot((frame.px - x) / 0.45, frame.py)
            frame.fill(np.abs(dist - (2.0 + age * 4.0)) <= 0.8, 5 - int(age * 3), MAIN, 1.0 - age)
        frame.line(-16, 0, 3, 0, lambda u: 4 + int(u * 3.9), MAIN)
        frame.line(-6, -1, 2, -1, 6, MAIN)
        frame.put(4, 0, 7, MAIN)
        frame.put(5, 0, 7, MAIN)
        frame.glow(0, 0, 6.0, 0.4)


class Feather(Effect):
    """Piuma tagliente: una lama a forma di piuma attraversa la linea lasciando lunghe strisce d'aria."""

    SIZE = (176, 40)
    ORIGIN = (12, 20)
    SECONDS = 0.45
    RADIUS = 9.0
    WIDTH = 0.8
    FLAT = True
    PREVIEW = "water"

    def setup(self):
        r = Rng(242)
        length = self.RADIUS * PPU
        self.curls = [{"x": r.range(10, length - 10), "side": r.sign(), "size": r.range(3, 6)} for _ in range(9)]

    def draw(self, frame):
        t = self.t
        length = self.RADIUS * PPU
        head = length * min(t / 0.16, 1.0)
        fade = 1.0 if t < 0.16 else max(0.0, 1.0 - (t - 0.16) / 0.29)
        # Le strisce d'aria: lunghe, sottili, piu' chiare verso la piuma.
        for off, back, top in ((0, 110, 7), (-3, 70, 6), (3, 70, 6), (-6, 40, 4), (6, 40, 4)):
            start = max(0.0, head - back * (0.4 + 0.6 * fade))
            # Finche' c'e' la piuma, le strisce le stanno dietro.
            end = head - 30 if t < 0.2 else head
            if end > start:
                frame.line(start, off, end, off, lambda u, top=top: top - 4 + int(u * 4.9), MAIN, min(1.0, fade * 1.4))
        for curl in self.curls:
            if curl["x"] < head:
                # Riccioli d'aria che si staccano dove la piuma e' gia' passata.
                age = min((head - curl["x"]) / 60.0 + (0.0 if t < 0.16 else (t - 0.16) / 0.2), 1.0)
                arc(frame, curl["x"], curl["side"] * (6 + age * 5), curl["size"] * (0.5 + age), 1.0 + age * 3.0, 3.6, 1.0, 5 - int(age * 3), MAIN, (1.0 - age) * 0.9)
        if t < 0.2:
            # La piuma: un rombo allungato con la costola chiara.
            plume(frame, head + 6, 0, 40.0, 6.5)
            frame.glow(head - 14, 0, 14.0, 0.22)
        frame.glow(head * 0.6, 0, head * 0.4 + 4, 0.18 * fade, 0.25)


class Pierce(Effect):
    """Colpo al cuore: un mirino si stringe sul bersaglio, poi un solo colpo d'ago lo trapassa."""

    SIZE = (72, 72)
    ORIGIN = (36, 46)
    SECONDS = 0.55
    RADIUS = 1.0
    PREVIEW = "water"

    def setup(self):
        r = Rng(243)
        self.ps = Particles(r, floor=None)
        self.rng = r
        self.struck = False

    def step(self, dt):
        if self.t >= 0.14 and not self.struck:
            self.struck = True
            r = self.rng
            for _ in range(18):
                way = r.sign()
                self.ps.spawn(SPARK, 0, -12, way * r.range(80, 240) * 0.85, -way * r.range(80, 240) * 0.5 + r.range(-40, 40), r.range(0.12, 0.3), floor=False)

    def draw(self, frame):
        t = self.t
        cy = -12.0
        if t < 0.14:
            k = t / 0.14
            radius = 24.0 - 17.0 * ease_out(k)
            frame.ring(0, cy, radius, 1.2, 5, MAIN, 0.9, squash=1.0)
            for a in (0.0, math.pi * 0.5, math.pi, math.pi * 1.5):
                a2 = a + k * 0.8
                frame.line(math.cos(a2) * (radius + 2), cy + math.sin(a2) * (radius + 2), math.cos(a2) * (radius + 8), cy + math.sin(a2) * (radius + 8), 7, MAIN)
            return
        u = t - 0.14
        fade = max(0.0, 1.0 - u / 0.3)
        # L'ago: una riga sola, lunghissima, di traverso.
        if u < 0.09:
            frame.line(-32, cy + 19, 32, cy - 19, 7, MAIN)
            frame.line(-30, cy + 19, 30, cy - 17, 6, MAIN)
            frame.line(-30, cy + 17, 30, cy - 19, 6, MAIN)
        else:
            frame.line(-32, cy + 19, 32, cy - 19, 4, MAIN, fade)
        if u < 0.12:
            star(frame, 0, cy, 11 if u < 0.05 else 7)
            frame.disc(0, cy, 3.5 if u < 0.05 else 2.2, 7, MAIN)
            frame.glow(0, cy, 18.0, 0.8)
        k = u / 0.3
        if k < 1.0:
            frame.ring(0, cy, 5 + 20 * ease_out(k), 2.0 * (1.0 - k) + 0.8, 6 if k < 0.4 else 4, MAIN, min(1.0, (1.0 - k) * 1.7), squash=1.0)
        self.ps.draw(frame, "front")
        frame.glow(0, cy, 12.0, 0.3 * fade)


# ---------------------------------------------------------------------------
# Fulmine - lemure catta
# ---------------------------------------------------------------------------

class SparkArc(Effect):
    """Scintilla a catena: un arco elettrico tra due punti, che cambia forma a ogni istante."""

    SIZE = (64, 32)
    ORIGIN = (8, 16)
    SECONDS = 0.27
    RADIUS = 3.0
    WIDTH = 1.0
    FLAT = True
    PREVIEW = "fire"

    def draw(self, frame):
        t = self.t
        length = self.RADIUS * PPU
        shape = int(t * 22)
        fade = 1.0 if t < 0.15 else max(0.0, 1.0 - (t - 0.15) / 0.12)
        pts = zigzag(100 + shape, 0, 0, length, 0, 5.0, 8)
        bolt(frame, pts, 7, 5, MAIN, fade, 1.3)
        # Due rami piu' corti che si staccano.
        for k, seed in ((2, 7), (5, 9)):
            x, y = pts[k]
            way = 1 if (shape + k) % 2 == 0 else -1
            bolt(frame, zigzag(seed + shape, x, y, x + 9, y + way * 9, 2.5, 3), 6, 4, MAIN, fade * 0.9, 0.7)
        for x in (0, length):
            star(frame, x, 0, 3 if shape % 2 == 0 else 2, 7, MAIN, fade)
            frame.glow(x, 0, 8.0, 0.5 * fade)
        frame.glow(length * 0.5, 0, length * 0.5, 0.3 * fade, 0.3)


class Thunder(Effect):
    """Fulmine mirato: una saetta cade dal cielo in due lampi, e le scariche corrono sul terreno."""

    SIZE = (112, 184)
    ORIGIN = (56, 156)
    SECONDS = 0.65
    RADIUS = 2.2
    PREVIEW = "fire"

    def setup(self):
        self.rng = Rng(252)
        self.ps = Particles(self.rng)
        r = self.rng
        for _ in range(34):
            a = r.range(0, math.tau)
            s = r.range(90, 280)
            self.ps.spawn(SPARK, 0, -3, math.cos(a) * s, math.sin(a) * s * 0.6 - 60, r.range(0.15, 0.4), floor=r.range(-18, 18))

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        scorch = 1.0 - min(max((t - 0.35) / 0.3, 0.0), 1.0)
        frame.disc(0, 0, reach * 0.4, 0, GREY, 0.8 * scorch, GROUND)
        frame.disc(0, 0, reach * 0.65, 1, GREY, 0.5 * scorch, GROUND)
        k = t / 0.35
        if k < 1.0:
            radius = reach * (0.2 + 0.85 * ease_out(k))
            frame.ring(0, 0, radius, max(1.0, 5.0 * (1.0 - k)), 6 if k < 0.4 else 4, MAIN, min(1.0, (1.0 - k) * 1.7))
        # Le scariche che corrono a terra, a raggiera.
        if t < 0.3:
            for n in range(6):
                a = math.tau * n / 6 + 0.4
                far = reach * (0.5 + 0.5 * min(t / 0.12, 1.0))
                pts = zigzag(300 + n * 5 + int(t * 20), 0, 0, math.cos(a) * far, math.sin(a) * far * GROUND, 3.0, 5)
                bolt(frame, pts, 7, 5, MAIN, 1.0 - t / 0.3, 0.7)
        strike = t < 0.07 or 0.11 <= t < 0.19
        after = (0.07 <= t < 0.11) or (0.19 <= t < 0.3)
        if strike or after:
            shape = 0 if t < 0.11 else 1
            top = (-14 if shape == 0 else 12, -150)
            pts = zigzag(400 + shape, top[0], top[1], 0, -2, 9.0, 11)
            if strike:
                bolt(frame, pts, 7, 5, MAIN, 1.0, 2.2)
                bolt(frame, pts, 7, 7, MAIN, 1.0, 0.9)
                for at, seed in ((3, 1), (6, 2)):
                    x, y = pts[at]
                    way = 1 if (seed + shape) % 2 == 0 else -1
                    bolt(frame, zigzag(410 + seed + shape, x, y, x + way * 22, y + 26, 4.0, 4), 6, 4, MAIN, 1.0, 0.8)
                frame.disc(0, -3, reach * 0.42, 7, MAIN, 1.0, 0.75)
                frame.glow(0, -6, reach * 1.6, 0.9)
                frame.glow(0, -80, 46.0, 0.4)
            else:
                # Tra un lampo e l'altro resta l'ombra chiara della saetta.
                bolt(frame, pts, 4, 3, MAIN, 0.6, 0.8)
        self.ps.draw(frame, "front")
        frame.glow(0, 0, reach * 1.1, 0.3 * max(0.0, 1.0 - t / 0.45), GROUND)


class Surge(Effect):
    """Scintilla a tutti: scariche che risalgono attorno a un alleato e lo caricano."""

    SIZE = (64, 88)
    ORIGIN = (32, 66)
    SECONDS = 0.8
    RADIUS = 1.2
    PREVIEW = "fire"

    def setup(self):
        r = Rng(253)
        self.ps = Particles(r, floor=None)
        for _ in range(12):
            self.ps.spawn(STAR, r.range(-16, 16), -r.range(0, 12), r.range(-5, 5), -r.range(35, 70), r.range(0.4, 0.75), r.pick([1, 2, 2]), delay=r.range(0, 0.4))

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        fade = max(0.0, 1.0 - max(t - 0.5, 0.0) / 0.3)
        for start in (0.0, 0.2, 0.4):
            k = (t - start) / 0.4
            if 0.0 <= k < 1.0:
                frame.ring(0, 0, reach * (0.3 + 0.8 * ease_out(k)), 2.5 * (1.0 - k) + 0.8, 6 if k < 0.4 else 4, MAIN, min(1.0, (1.0 - k) * 1.7))
        # Tre scariche che salgono, cambiando forma di continuo.
        climb = min(t / 0.3, 1.0)
        shape = int(t * 18)
        for n, x in enumerate((-13, 0, 13)):
            top = -58.0 * climb * (0.8 + 0.2 * ((n + shape) % 2))
            low = top * 0.45 if t > 0.3 else 0.0
            pts = zigzag(500 + n * 11 + shape, x, low, x + (n - 1) * 3, top, 4.0, 6)
            bolt(frame, pts, 7, 5, MAIN, fade, 0.9)
        self.ps.draw(frame, "front")
        frame.glow(0, -24, 26.0, 0.35 * fade)
        frame.glow(0, 0, reach, 0.2 * fade, GROUND)


# ---------------------------------------------------------------------------
# Metallo - tartaruga alligatore cyborg
# ---------------------------------------------------------------------------

class Bite(Effect):
    """Morso: due file di denti si chiudono di scatto davanti al mostro, con una scintilla dove battono."""

    SIZE = (64, 88)
    ORIGIN = (8, 44)
    SECONDS = 0.38
    RADIUS = 2.5
    ANGLE = 110.0
    FLAT = True
    SNAP = 0.11
    PREVIEW = "water"

    def setup(self):
        r = Rng(261)
        self.flecks = Flecks()
        for _ in range(18):
            self.flecks.add(r.range(8, 38), 0, r.range(-60, 120), r.sign() * r.range(40, 150), r.range(0.1, 0.24), self.SNAP)

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        shut = min(t / self.SNAP, 1.0) ** 2.2
        gap = 30.0 * (1.0 - shut)
        fade = 1.0 if t < 0.2 else max(0.0, 1.0 - (t - 0.2) / 0.18)
        for side in (-1, 1):
            # La gengiva: un arco; sotto, i denti a punta verso il centro.
            for k in range(6):
                x = 6 + k * (reach - 8) / 5.0
                bow = math.sin(k / 5.0 * math.pi) * 7.0
                base = side * (gap + 6 + bow)
                tip = side * (gap + bow * 0.25)
                tall = 4.2 if k % 2 == 0 else 3.2
                frame.tri(x - tall, base, x + tall, base, x, tip, 5, MAIN, fade)
                frame.tri(x - tall * 0.45, base, x + tall, base, x, tip, 7, MAIN, fade)
                frame.line(x - tall, base, x + tall, base, 3, MAIN, fade)
            arc(frame, reach * 0.5, side * (gap + 6), reach * 0.52, math.pi if side < 0 else 0.0, math.pi, 2.4, 4, MAIN, fade, 0.3)
        if self.SNAP <= t < self.SNAP + 0.08:
            frame.line(2, 0, reach + 4, 0, 7, MAIN)
            frame.line(4, -1, reach, -1, 6, MAIN)
            frame.line(4, 1, reach, 1, 6, MAIN)
            star(frame, reach * 0.5, 0, 6)
            frame.glow(reach * 0.5, 0, reach * 0.7, 0.7)
        self.flecks.draw(frame)
        frame.glow(reach * 0.5, 0, reach * 0.5, 0.2 * fade)


class Trap(Effect):
    """Tagliola: cade a terra aperta, luccica in attesa, e alla fine scatta e si chiude."""

    SIZE = (56, 56)
    ORIGIN = (28, 38)
    INTRO = 0.2
    LOOP = 0.6
    SECONDS = 1.15
    FPS = 20
    RADIUS = 0.8
    PREVIEW = "water"

    def setup(self):
        self.rng = Rng(262)
        self.ps = Particles(self.rng)
        self.shut = False

    def step(self, dt):
        if self.t >= self.INTRO + self.LOOP and not self.shut:
            self.shut = True
            r = self.rng
            for _ in range(14):
                a = r.range(-math.pi, 0)
                self.ps.spawn(SPARK, 0, -10, math.cos(a) * r.range(60, 170), math.sin(a) * r.range(60, 170), r.range(0.12, 0.28))

    def draw(self, frame):
        t = self.t
        out_at = self.INTRO + self.LOOP
        phase = ((t - self.INTRO) % self.LOOP) / self.LOOP if t >= self.INTRO else 0.0
        drop = 1.0 - min(t / 0.1, 1.0)
        bounce = math.sin(min(max(t - 0.1, 0.0) / 0.1, 1.0) * math.pi) * 2.0
        lift = -drop * 26.0 - bounce
        closing = min(max((t - out_at) / 0.06, 0.0), 1.0)
        gone = min(max((t - out_at - 0.15) / 0.2, 0.0), 1.0)
        alpha = 1.0 - gone
        rx = 15.0
        frame.disc(0, 0, rx * 0.9, 0, GREY, 0.45 * alpha * (1.0 - drop), GROUND)   # l'ombra
        frame.disc(0, lift, 5, 2, GREY, alpha, 0.6)                                # il piattello
        frame.disc(0, lift, 3, 4, GREY, alpha, 0.6)
        if closing < 1.0:
            # Aperta: un anello di ferro steso a terra, con i denti in su.
            frame.ring(0, lift, rx, 2.2, 3, MAIN, alpha, 0.5)
            frame.ring(0, lift - 1, rx, 1.0, 5, MAIN, alpha, 0.5)
            for k in range(12):
                a = math.tau * k / 12
                x, y = math.cos(a) * rx, lift + math.sin(a) * rx * 0.5
                tall = 5.0 * (1.0 - closing)
                frame.tri(x - 1.6, y, x + 1.6, y, x, y - tall, 6, MAIN, alpha)
                frame.put(x, y - tall, 7, MAIN, alpha)
            glint = phase * math.tau
            frame.put(math.cos(glint) * rx, lift + math.sin(glint) * rx * 0.5 - 1, 7, MAIN, alpha)
            frame.put(math.cos(glint) * rx + 1, lift + math.sin(glint) * rx * 0.5 - 1, 7, MAIN, alpha)
        else:
            # Chiusa: le ganasce in piedi formano un arco, coi denti incastrati verso il centro.
            arc(frame, 0, lift, rx - 2, math.pi, math.pi, 3.0, 3, MAIN, alpha)
            arc(frame, 0, lift, rx - 1, math.pi, math.pi, 1.0, 5, MAIN, alpha)
            for k in range(7):
                a = math.pi + math.pi * (k + 0.5) / 7
                x, y = math.cos(a) * (rx - 3), lift + math.sin(a) * (rx - 3)
                tip = 0.45 if k % 2 == 0 else 0.6
                frame.tri(x - 1.8, y, x + 1.8, y, x * tip, lift + (y - lift) * tip, 6, MAIN, alpha)
                frame.put(x * tip, lift + (y - lift) * tip, 7, MAIN, alpha)
            frame.line(-rx + 1, lift, rx - 1, lift, 2, MAIN, alpha)
            if t < out_at + 0.14:
                star(frame, 0, lift - 7, 6)
                frame.glow(0, lift - 7, 16.0, 0.7)
        self.ps.draw(frame, "front")
        if 0.1 <= t < 0.16:
            frame.ring(0, 0, 8 + (t - 0.1) * 160, 1.5, 4, GREY, 0.8)


# ---------------------------------------------------------------------------
# Corruzione - tasso degli occhi
# ---------------------------------------------------------------------------

class Claws(Effect):
    """Graffi: tre unghiate una dopo l'altra, che restano un attimo nell'aria."""

    SIZE = (72, 72)
    ORIGIN = (36, 46)
    SECONDS = 0.42
    RADIUS = 1.0
    PREVIEW = "fire"

    def setup(self):
        r = Rng(271)
        self.ps = Particles(r, floor=None)
        for n in range(3):
            for _ in range(5):
                self.ps.spawn(SPARK, -13 + n * 9, -4, -r.range(40, 140), r.range(20, 120), r.range(0.1, 0.22), delay=0.05 * n + 0.06, floor=False)

    def draw(self, frame):
        t = self.t
        for n in range(3):
            u = t - 0.05 * n
            if u <= 0.0:
                continue
            drawn = min(u / 0.06, 1.0)
            fade = 1.0 if u < 0.1 else max(0.0, 1.0 - (u - 0.1) / 0.24)
            off = -11 + n * 11
            last = None
            parts = 12
            for k in range(int(parts * drawn) + 1):
                v = k / parts
                # Dall'alto a destra al basso a sinistra, con la pancia in fuori.
                x = 15 + off * 0.7 - 30 * v + math.sin(v * math.pi) * 6
                y = -34 + 32 * v + math.sin(v * math.pi) * 3 + n * 2
                if last is not None:
                    thick = 0.5 + 2.6 * math.sin(v * math.pi)
                    capsule(frame, last[0], last[1], x, y, thick, 5, MAIN, fade)
                    capsule(frame, last[0], last[1], x, y, thick * 0.5, 7 if u < 0.12 else 6, MAIN, min(1.0, fade * 1.5))
                last = (x, y)
            if u < 0.08 and last is not None:
                frame.glow(last[0], last[1], 9.0, 0.5)
        self.ps.draw(frame, "front")
        frame.glow(0, -16, 20.0, 0.25 * max(0.0, 1.0 - t / 0.3))


class Eye(Effect):
    """L'occhio si apre: un grande occhio si spalanca, pulsa e si richiude."""

    SIZE = (88, 64)
    ORIGIN = (44, 46)
    SECONDS = 0.85
    RADIUS = 2.6
    PREVIEW = "fire"

    def draw(self, frame):
        t = self.t
        cy = -18.0
        opened = ease_out(t / 0.14) if t < 0.6 else max(0.0, 1.0 - (t - 0.6) / 0.14)
        wide, tall = 30.0, 13.0 * opened
        x, y = frame.px, frame.py - cy
        lid = tall * (1.0 - (x / wide) ** 2)
        inside = (np.abs(x) < wide) & (np.abs(y) <= np.maximum(lid, 0.0))
        for start in (0.14, 0.3, 0.46):
            k = (t - start) / 0.36
            if 0.0 < k < 1.0:
                frame.ring(0, cy, 20 + 21 * ease_out(k), 2.0 * (1.0 - k) + 0.8, 5 if k < 0.5 else 3, MAIN, min(1.0, (1.0 - k) * 1.6), 0.55)
        if opened > 0.05:
            frame.fill((np.abs(x) < wide + 2) & (np.abs(y) <= np.maximum(lid, 0.0) + 2.0), 1, MAIN)     # le palpebre
            frame.fill(inside, 6, MAIN)                                                                # il bianco
            frame.fill(inside & (np.abs(y) > np.maximum(lid, 0.0) - 2.0), 4, MAIN)
            iris = np.hypot(x, y)
            frame.fill(inside & (iris <= 10.5), 2, MAIN)
            frame.fill(inside & (iris <= 9.0), 4, MAIN)
            frame.fill(inside & (iris <= 6.5), 5, MAIN)
            # La pupilla: una fessura verticale che si stringe.
            slit = 2.6 - 1.4 * min(t / 0.3, 1.0)
            frame.fill(inside & (np.abs(x) <= slit * (1.0 - (y / 9.5) ** 2)) & (np.abs(y) <= 9.5), 0, GREY)
            frame.fill(inside & (np.hypot(x + 3.5, y + 3.5) <= 1.6), 7, MAIN)
        else:
            frame.line(-wide, cy, wide, cy, 3, MAIN, 0.9 if t < 0.8 else 0.4)
        frame.glow(0, cy, 34.0, 0.45 * opened)


class Pillar(Effect):
    """Raggio dal sottosuolo: il terreno si accende, poi una colonna di energia sale fino al cielo."""

    SIZE = (112, 184)
    ORIGIN = (56, 156)
    SECONDS = 1.05
    RADIUS = 2.0
    RISE_AT = 0.2
    PREVIEW = "fire"

    def setup(self):
        r = Rng(273)
        self.ps = Particles(r, floor=None)
        reach = self.RADIUS * PPU
        for _ in range(26):
            a = r.range(0, math.tau)
            d = r.range(0.2, 0.95) * reach
            self.ps.spawn(EMBER, math.cos(a) * d, math.sin(a) * d * GROUND, 0, -r.range(40, 120), r.range(0.4, 0.8), step=6, delay=r.range(0, 0.6), floor=False)
        self.noise = np.random.RandomState(9).uniform(-1.0, 1.0, size=256)

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        warm = min(t / self.RISE_AT, 1.0)
        fade = 1.0 - min(max((t - 0.8) / 0.25, 0.0), 1.0)
        frame.disc(0, 0, reach, 1, GREY, 0.5 * warm * fade, GROUND)
        frame.disc(0, 0, reach * 0.8 * warm, 3, MAIN, 0.5 * fade, GROUND)
        frame.disc(0, 0, reach * 0.5 * warm, 5, MAIN, 0.6 * fade, GROUND)
        cracks(frame, 61, reach * warm, 9, fade, MAIN, 6)
        frame.ring(0, 0, reach, 1.5, 4, MAIN, 0.9 * warm * fade)
        u = t - self.RISE_AT
        if u >= 0.0:
            top = 150.0 * ease_out(u / 0.1)
            thin = 1.0 if u < 0.5 else max(0.0, 1.0 - (u - 0.5) / 0.3)
            half = reach * 0.55 * thin * (0.6 + 0.4 * min(u / 0.08, 1.0))
            if half > 0.4:
                rows = np.clip((-frame.py).astype(int), 0, 255)
                # I bordi tremano: scorrono verso l'alto col tempo.
                edge = self.noise[(rows + int(u * 220)) % 256] * 2.2
                column = (frame.py <= 0) & (frame.py >= -top)
                across = np.abs(frame.px) + edge
                frame.fill(column & (across <= half + 2.5), 3, MAIN, 0.75 * thin)
                frame.fill(column & (across <= half), 5, MAIN, min(1.0, thin * 1.5))
                frame.fill(column & (across <= half * 0.6), 6, MAIN, min(1.0, thin * 1.8))
                frame.fill(column & (np.abs(frame.px) <= half * 0.28), 7, MAIN, min(1.0, thin * 2.2))
                # Anelli che salgono lungo la colonna.
                for n in range(4):
                    y = -((u * 240 + n * 42) % 150)
                    if -y <= top:
                        frame.ring(0, y, half + 4, 1.2, 7, MAIN, thin, 0.35)
                frame.disc(0, 0, half * 1.5, 7, MAIN, thin, GROUND)   # la pozza di luce a terra
                frame.glow(0, -70, 50.0, 0.3 * thin)
            k = u / 0.35
            if k < 1.0:
                frame.ring(0, 0, reach * (0.6 + 0.7 * ease_out(k)), max(1.0, 5.0 * (1.0 - k)), 6 if k < 0.4 else 4, MAIN, min(1.0, (1.0 - k) * 1.7))
            if u < 0.05:
                frame.glow(0, -8, reach * 1.8, 0.9)
        self.ps.draw(frame, "front")
        frame.glow(0, 0, reach * 1.1, 0.3 * warm * fade, GROUND)


# ---------------------------------------------------------------------------
# Movimenti di mostri e nemici
# ---------------------------------------------------------------------------

class Dust(Effect):
    """Passo: lo sbuffo di polvere di chi tocca terra correndo."""

    SIZE = (40, 28)
    ORIGIN = (20, 20)
    SECONDS = 0.4
    RADIUS = 0.5

    def setup(self):
        r = Rng(301)
        self.ps = Particles(r)
        for side in (-1, 1):
            for k in range(3):
                self.ps.spawn(DUST, side * (2 + k), -1, side * r.range(18, 46), -r.range(4, 16), r.range(0.22, 0.38), r.range(1.8, 3.2), GREY, floor=False)
        for _ in range(4):
            self.ps.spawn(GRIT, r.range(-3, 3), -1, r.range(-40, 40), -r.range(30, 70), r.range(0.15, 0.3), 1, GREY, step=r.pick([4, 5, 6]))

    def draw(self, frame):
        self.ps.draw(frame, "front")


class Thud(Effect):
    """Caduta: il nemico va a terra. Un tonfo di polvere, e le stelline che gli girano sulla testa."""

    SIZE = (64, 64)
    ORIGIN = (32, 44)
    SECONDS = 1.1
    FPS = 20
    RADIUS = 1.0   # l'altezza del nemico: le stelline girano appena sopra
    PREVIEW = "fire"

    def setup(self):
        r = Rng(302)
        self.ps = Particles(r)
        for k in range(10):
            a = math.tau * k / 10
            self.ps.spawn(DUST, math.cos(a) * 4, math.sin(a) * 3, math.cos(a) * r.range(40, 70), math.sin(a) * 40 * GROUND - 4, r.range(0.3, 0.5), r.range(2.5, 4), GREY, back=math.sin(a) < 0, floor=False)

    def draw(self, frame):
        t = self.t
        k = t / 0.3
        if k < 1.0:
            frame.ring(0, 0, 4 + 13 * ease_out(k), 2.0 * (1.0 - k) + 0.8, 4, GREY, min(1.0, (1.0 - k) * 1.6))
        self.ps.draw(frame, "back")
        self.ps.draw(frame, "front")
        # Le stelline: compaiono dopo il tonfo, fanno un giro e mezzo e si spengono.
        u = (t - 0.15) / 0.95
        if 0.0 < u < 1.0:
            cy = -self.RADIUS * PPU * 0.78
            fade = min(1.0, u * 6.0) * min(1.0, (1.0 - u) * 4.0)
            stars = []
            for n in range(3):
                a = math.tau * (u * 1.5 + n / 3.0)
                stars.append((math.sin(a), math.cos(a) * 11.0, cy + math.sin(a) * 3.5))
            for depth, x, y in sorted(stars):
                arm = 2 if depth > -0.2 else 1      # piu' piccole quando passano dietro
                star(frame, x, y, arm, 7 if depth > 0 else 5, MAIN, fade)
                frame.glow(x, y, 4.0, 0.2 * fade)


class Poof(Effect):
    """Nemico eliminato: sparisce in uno sbuffo, con un lampo, scintille del suo colore e fumo che sale."""

    SIZE = (72, 72)
    ORIGIN = (36, 52)
    SECONDS = 0.55
    RADIUS = 1.0   # l'altezza del nemico
    PREVIEW = "nature"

    def setup(self):
        r = Rng(303)
        self.ps = Particles(r, floor=None)
        cy = -self.RADIUS * PPU * 0.4
        for k in range(8):
            a = math.tau * k / 8 + r.range(-0.2, 0.2)
            self.ps.spawn(SMOKE, math.cos(a) * 3, cy + math.sin(a) * 3, math.cos(a) * r.range(45, 85), math.sin(a) * r.range(35, 65) - 10, r.range(0.3, 0.5), r.range(3.5, 5.5), GREY)
        for _ in range(12):
            a = r.range(0, math.tau)
            s = r.range(70, 190)
            self.ps.spawn(SPARK, 0, cy, math.cos(a) * s, math.sin(a) * s - 30, r.range(0.15, 0.35), floor=False)
        for _ in range(4):
            self.ps.spawn(STAR, r.range(-8, 8), cy + r.range(-6, 4), r.range(-8, 8), -r.range(25, 55), r.range(0.3, 0.5), 2, delay=r.range(0.05, 0.2))

    def draw(self, frame):
        t = self.t
        cy = -self.RADIUS * PPU * 0.4
        self.ps.draw(frame, "front")
        if t < 0.06:
            frame.disc(0, cy, 8, 7, MAIN, 1.0, 0.9)
            frame.glow(0, cy, 22.0, 0.8)
        elif t < 0.16:
            rays(frame, 0, cy, 16 * (1.0 - (t - 0.06) / 0.1) + 4, 1.0 - (t - 0.06) / 0.1, 5, 8)
        k = t / 0.3
        if k < 1.0:
            frame.ring(0, cy, 5 + 15 * ease_out(k), 2.5 * (1.0 - k) + 0.8, 6 if k < 0.4 else 4, MAIN, min(1.0, (1.0 - k) * 1.7), 1.0)
        frame.glow(0, cy, 14.0, 0.3 * max(0.0, 1.0 - t / 0.3))


LINE_EFFECTS = {
    "thrust": Thrust,
    "tail_whip": TailWhip,
    "leap": Leap,
    "pulse": Pulse,
    "gaze": Gaze,
    "bubble": Bubble,
    "rain": Rain,
    "rock_spike": RockSpike,
    "crack": Crack,
    "boulder": Boulder,
    "drill": Drill,
    "crystal_rain": CrystalRain,
    "brambles": Brambles,
    "thorn_flower": ThornFlower,
    "unfurl": Unfurl,
    "leaf_fan": LeafFan,
    "needle": Needle,
    "feather": Feather,
    "pierce": Pierce,
    "spark_arc": SparkArc,
    "thunder": Thunder,
    "surge": Surge,
    "bite": Bite,
    "trap": Trap,
    "claws": Claws,
    "eye": Eye,
    "pillar": Pillar,
    "dust": Dust,
    "thud": Thud,
    "poof": Poof,
}
