"""Gli strumenti di disegno del forno degli effetti (tools/vfx_bake.py).

Qui stanno il fotogramma a pixel (gradino della scala, copertura, luce), le
particelle e le piccole forme che servono a tutti gli effetti. Gli effetti
veri sono in vfx_bake.py (i primi) e in vfx_lines.py (quelli delle 8 linee di
mostri).
"""

import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SHEET_DIR = ROOT / "art" / "vfx"
DATA_DIR = ROOT / "data" / "vfx"

# Pixel per unita' del gioco, schiacciamento dei cerchi a terra, e quanti pixel
# vale un'unita' di altezza (un po' piu' del vero, perche' gli effetti si leggano).
PPU = 16
GROUND = 0.82
RISE = 0.75
# La simulazione avanza a passi piccoli e uguali, qualunque sia il numero di
# fotogrammi al secondo: cosi' il moto e' lo stesso a ogni velocita'.
SIM_HZ = 120
GRAVITY = 520.0  # pixel al secondo, ogni secondo

# Entro tanti pixel dal bordo del fotogramma la luce cala fino a spegnersi.
LIGHT_MARGIN = 28.0

MAIN = 0  # scala dell'elemento
GREY = 1  # scala neutra
WARM = 2  # scala del fuoco vero, uguale per tutti gli elementi

BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]], dtype=np.float32) / 16.0 + 1.0 / 32.0

# Scale di prova, solo per le anteprime: nel gioco valgono quelle dei dati.
PREVIEW_RAMPS = {
    "fire": ["#2a0d12", "#5c1414", "#9c2318", "#d8451a", "#f77a22", "#ffb23c", "#ffe584", "#fffbe0"],
    "water": ["#0a1634", "#10305e", "#185694", "#2280c6", "#40ace6", "#84d4f6", "#caf0ff", "#ffffff"],
    "nature": ["#0e1c10", "#18381a", "#265826", "#3a7c30", "#58a23a", "#86c84a", "#bce674", "#ecffba"],
    "earth": ["#1a120c", "#322418", "#523a22", "#765430", "#9c7440", "#c49a5c", "#e4c088", "#fff0cc"],
    "air": ["#0c1a2a", "#173450", "#24557a", "#3c7ea6", "#62a8cc", "#96cfe8", "#c8ecf8", "#ffffff"],
    "lightning": ["#261a08", "#5a3c0c", "#9c6a10", "#dca01a", "#ffcf38", "#ffec84", "#fff8c8", "#ffffff"],
    "metal": ["#0e1016", "#1e2430", "#323a4a", "#4e586a", "#727e92", "#9ea8ba", "#d2d8e4", "#ffffff"],
    "corruption": ["#1c0618", "#440c36", "#78185e", "#ae2a88", "#e444b4", "#ff84d6", "#ffc8ee", "#ffffff"],
    "plain": ["#1f1812", "#43352a", "#6e5a45", "#9a8263", "#c4aa82", "#e4cfa6", "#f6e8c8", "#fffaec"],
}
PREVIEW_GREY = ["#16141c", "#24212c", "#36323f", "#4c4756", "#676170", "#88818f", "#aea7b4", "#dcd6de"]


def hex_rgb(text):
    text = text.lstrip("#")
    return np.array([int(text[k:k + 2], 16) for k in (0, 2, 4)], dtype=np.float32)


class Rng:
    """Numeri a caso che si ripetono uguali a ogni infornata."""

    def __init__(self, seed):
        self.state = np.random.RandomState(seed)

    def range(self, low, high):
        return float(self.state.uniform(low, high))

    def chance(self, probability):
        return self.state.uniform() < probability

    def sign(self):
        return -1.0 if self.state.uniform() < 0.5 else 1.0

    def pick(self, items):
        return items[int(self.state.randint(len(items)))]


class Frame:
    """Un fotogramma: per ogni pixel gradino, scala, copertura e luce."""

    def __init__(self, width, height, origin):
        self.w = width
        self.h = height
        self.ox, self.oy = origin
        self.step = np.zeros((height, width), dtype=np.int16)
        self.ramp = np.zeros((height, width), dtype=np.int16)
        self.cover = np.zeros((height, width), dtype=np.float32)
        self.light = np.zeros((height, width), dtype=np.float32)
        ys, xs = np.mgrid[0:height, 0:width]
        # Centro di ogni pixel, nelle coordinate dell'effetto (0, 0 = punto d'appoggio).
        self.px = xs.astype(np.float32) + 0.5 - self.ox
        self.py = ys.astype(np.float32) + 0.5 - self.oy
        self.bayer = BAYER[ys % 4, xs % 4]

    # --- pixel singoli -----------------------------------------------------

    def put(self, x, y, step, ramp=MAIN, alpha=1.0):
        """Un pixel. Con alpha sotto 1 resta o cade secondo il disegno a scacchi."""
        ix = int(math.floor(x + self.ox))
        iy = int(math.floor(y + self.oy))
        if ix < 0 or iy < 0 or ix >= self.w or iy >= self.h:
            return
        if alpha < 1.0 and alpha <= self.bayer[iy, ix]:
            return
        self.step[iy, ix] = int(min(max(step, 0), 7))
        self.ramp[iy, ix] = ramp
        self.cover[iy, ix] = 1.0

    def line(self, x0, y0, x1, y1, step_at, ramp=MAIN, alpha=1.0):
        """Linea di un pixel. step_at(u) da' il gradino lungo la linea (u da 0 a 1)."""
        count = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
        for k in range(count + 1):
            u = k / max(count, 1)
            step = step_at(u) if callable(step_at) else step_at
            self.put(x0 + (x1 - x0) * u, y0 + (y1 - y0) * u, step, ramp, alpha)

    # --- forme piene --------------------------------------------------------

    def _stamp(self, mask, step, ramp, alpha):
        if alpha < 1.0:
            mask = mask & (self.bayer < alpha)
        self.step[mask] = np.clip(step[mask] if isinstance(step, np.ndarray) else step, 0, 7)
        self.ramp[mask] = ramp
        self.cover[mask] = 1.0

    def disc(self, cx, cy, radius, step, ramp=MAIN, alpha=1.0, squash=1.0):
        """Disco pieno (squash sotto 1 = ellisse schiacciata, come a terra)."""
        if radius <= 0.2:
            self.put(cx, cy, step, ramp, alpha)
            return
        d = np.hypot(self.px - cx, (self.py - cy) / squash)
        self._stamp(d <= radius, step, ramp, alpha)

    def soft_disc(self, cx, cy, radius, step, ramp, alpha):
        """Disco traslucido, per fumo e vapore: si posa sopra quello che c'e'."""
        if radius <= 0.3 or alpha <= 0.0:
            return
        d = np.hypot(self.px - cx, self.py - cy)
        mask = d <= radius
        stronger = mask & (alpha >= self.cover * 0.75)
        self.step[stronger] = int(min(max(step, 0), 7))
        self.ramp[stronger] = ramp
        self.cover[mask] = np.maximum(self.cover[mask], alpha)

    def ring(self, cx, cy, radius, thick, step, ramp=MAIN, alpha=1.0, squash=GROUND, half=None):
        """Anello a terra: un'ellisse. half = "back" o "front" ne disegna meta'."""
        d = np.hypot(self.px - cx, (self.py - cy) / squash)
        mask = np.abs(d - radius) <= thick * 0.5
        if half == "back":
            mask &= self.py < cy
        elif half == "front":
            mask &= self.py >= cy
        self._stamp(mask, step, ramp, alpha)

    def fill(self, mask, step, ramp=MAIN, alpha=1.0):
        self._stamp(mask, step, ramp, alpha)

    def tri(self, ax, ay, bx, by, cx, cy, step, ramp=MAIN, alpha=1.0):
        """Triangolo pieno. Ridotto a un punto non disegna niente (se no riempirebbe tutto il fotogramma)."""
        if max(abs(bx - ax), abs(by - ay), abs(cx - ax), abs(cy - ay)) < 1e-6:
            return
        def side(x0, y0, x1, y1):
            return (self.px - x0) * (y1 - y0) - (self.py - y0) * (x1 - x0)
        e0, e1, e2 = side(ax, ay, bx, by), side(bx, by, cx, cy), side(cx, cy, ax, ay)
        mask = ((e0 >= 0) & (e1 >= 0) & (e2 >= 0)) | ((e0 <= 0) & (e1 <= 0) & (e2 <= 0))
        self._stamp(mask, step, ramp, alpha)

    def polar(self, cx, cy, squash=1.0):
        """Distanza e angolo di ogni pixel da un punto (per archi e spirali)."""
        dx = self.px - cx
        dy = (self.py - cy) / squash
        return np.hypot(dx, dy), np.arctan2(dy, dx)

    # --- luce ---------------------------------------------------------------

    def glow(self, cx, cy, radius, strength, squash=1.0):
        """Luce morbida da sommare sopra tutto."""
        if radius <= 0.0 or strength <= 0.0:
            return
        d2 = (self.px - cx) ** 2 + ((self.py - cy) / squash) ** 2
        self.light += strength * np.exp(-d2 / (radius * radius * 0.5))

    # --- uscita -------------------------------------------------------------

    def encoded(self):
        out = np.zeros((self.h, self.w, 3), dtype=np.uint8)
        marker = np.where(self.ramp == GREY, 128, np.where(self.ramp == WARM, 8, 0))
        out[..., 0] = np.where(self.cover > 0.0, self.step * 16 + marker, 0)
        # La luce si spegne verso i bordi del fotogramma, altrimenti nel gioco
        # si vedrebbe tagliata in un rettangolo.
        ys, xs = np.mgrid[0:self.h, 0:self.w]
        edge = np.minimum(np.minimum(xs, self.w - 1 - xs), np.minimum(ys, self.h - 1 - ys)).astype(np.float32)
        margin = min(LIGHT_MARGIN, min(self.w, self.h) * 0.35)
        out[..., 1] = np.clip(self.light * np.clip(edge / margin, 0.0, 1.0) ** 2 * 255.0, 0, 255)
        out[..., 2] = np.clip(self.cover * 255.0, 0, 255)
        return out

    def preview(self, ramp, grey, warm, background):
        colors = np.stack([ramp, grey, warm])  # [scala, gradino, rgb]
        rgb = colors[self.ramp, self.step]
        cover = self.cover[..., None]
        image = background * (1.0 - cover) + rgb * cover
        image = image + ramp[5] * np.clip(self.light, 0.0, 2.0)[..., None]
        return np.clip(image, 0, 255).astype(np.uint8)


class PartFrame(Frame):
    """Un fotogramma che tiene una parte sola di un effetto disegnato alla
    vecchia maniera (tutto in un quadro, col terreno in finta prospettiva).

    Serve agli effetti a volume: lo stesso disegno viene rifatto due volte,
    una tenendo solo cio' che sta A TERRA (anelli, dischi e luci schiacciati
    con GROUND, le crepe) e raddrizzandolo come visto dall'alto, e una tenendo
    solo cio' che sta IN PIEDI. Con flat_all = True tutto il disegno e' preso
    come roba a terra (gli effetti bassi: onde, spirali, fruste).
    Le particelle non vengono disegnate: nel gioco volano davvero."""

    no_particles = True

    def __init__(self, width, height, origin, part, flat_all=False):
        super().__init__(width, height, origin)
        self.part = part
        self.flat_all = flat_all
        self.skip_flames = flat_all
        self._grounded = 0   # dentro begin_ground/end_ground: tutto e' a terra
        self._inner = 0      # dentro un disegno gia' accettato: non si filtra due volte

    def begin_ground(self):
        self._grounded += 1

    def end_ground(self):
        self._grounded -= 1

    def _is_ground(self, squash=None):
        return self.flat_all or self._grounded > 0 or squash == GROUND

    def _draw(self, is_ground, method, *args):
        """Disegna solo se la cosa appartiene alla parte tenuta."""
        if is_ground != (self.part == "ground"):
            return
        self._inner += 1
        try:
            method(*args)
        finally:
            self._inner -= 1

    def _y(self, y):
        """Raddrizza un'altezza disegnata in finta prospettiva."""
        return y / GROUND if self.part == "ground" else y

    def put(self, x, y, step, ramp=MAIN, alpha=1.0):
        if self._inner:
            return super().put(x, y, step, ramp, alpha)
        self._draw(self._is_ground(), super().put, x, self._y(y), step, ramp, alpha)

    def line(self, x0, y0, x1, y1, step_at, ramp=MAIN, alpha=1.0):
        if self._inner:
            return super().line(x0, y0, x1, y1, step_at, ramp, alpha)
        self._draw(self._is_ground(), super().line, x0, self._y(y0), x1, self._y(y1), step_at, ramp, alpha)

    def tri(self, ax, ay, bx, by, cx, cy, step, ramp=MAIN, alpha=1.0):
        if self._inner:
            return super().tri(ax, ay, bx, by, cx, cy, step, ramp, alpha)
        self._draw(self._is_ground(), super().tri, ax, self._y(ay), bx, self._y(by), cx, self._y(cy), step, ramp, alpha)

    def fill(self, mask, step, ramp=MAIN, alpha=1.0):
        if self._inner:
            return super().fill(mask, step, ramp, alpha)
        self._draw(self._is_ground(), super().fill, mask, step, ramp, alpha)

    def soft_disc(self, cx, cy, radius, step, ramp, alpha):
        if self._inner:
            return super().soft_disc(cx, cy, radius, step, ramp, alpha)
        self._draw(self._is_ground(), super().soft_disc, cx, self._y(cy), radius, step, ramp, alpha)

    def disc(self, cx, cy, radius, step, ramp=MAIN, alpha=1.0, squash=1.0):
        if self._inner:
            return super().disc(cx, cy, radius, step, ramp, alpha, squash)
        ground = self._is_ground(squash)
        self._draw(ground, super().disc, cx, self._y(cy) if ground else cy, radius, step, ramp, alpha, 1.0 if ground and self.part == "ground" else squash)

    def ring(self, cx, cy, radius, thick, step, ramp=MAIN, alpha=1.0, squash=GROUND, half=None):
        if self._inner:
            return super().ring(cx, cy, radius, thick, step, ramp, alpha, squash, half)
        ground = self._is_ground(squash)
        if ground and self.part == "ground":
            # Visto dall'alto l'anello e' intero e tondo: niente meta' davanti e dietro.
            self._draw(True, super().ring, cx, self._y(cy), radius, thick, step, ramp, alpha, 1.0, None)
        else:
            self._draw(ground, super().ring, cx, cy, radius, thick, step, ramp, alpha, squash, half)

    def polar(self, cx, cy, squash=1.0):
        if self.part == "ground" and self._is_ground(squash):
            return super().polar(cx, self._y(cy), 1.0)
        return super().polar(cx, cy, squash)

    def glow(self, cx, cy, radius, strength, squash=1.0):
        ground = self._is_ground(squash)
        if ground != (self.part == "ground"):
            return
        super().glow(cx, self._y(cy) if ground else cy, radius, strength, 1.0 if ground else squash)


# ---------------------------------------------------------------------------
# Particelle
# ---------------------------------------------------------------------------

SPARK, EMBER, FIRE, SMOKE, GRIT, STAR, DUST = range(7)


class Particle:
    __slots__ = ("kind", "x", "y", "vx", "vy", "life", "max", "size", "ramp", "step", "delay", "smokes", "px", "py", "floor", "back")


class Particles:
    """Le particelle di un effetto. floor = altezza del suolo (y = 0) o None."""

    def __init__(self, rng, floor=0.0):
        self.rng = rng
        self.floor = floor
        self.items = []

    def spawn(self, kind, x, y, vx, vy, life, size=1.0, ramp=MAIN, step=7, delay=0.0, smokes=False, floor=True, back=False):
        p = Particle()
        p.kind, p.x, p.y, p.vx, p.vy = kind, x, y, vx, vy
        p.life = p.max = life
        p.size, p.ramp, p.step, p.delay, p.smokes = size, ramp, step, delay, smokes
        p.px, p.py = x, y
        p.floor = floor
        p.back = back
        self.items.append(p)
        return p

    def update(self, dt):
        born = []
        for p in self.items:
            if p.delay > 0.0:
                p.delay -= dt
                continue
            p.px, p.py = p.x, p.y
            if p.kind == SPARK:
                p.vy += GRAVITY * dt
                p.vx *= 1.0 - 1.6 * dt
                p.vy *= 1.0 - 0.6 * dt
            elif p.kind == GRIT:
                p.vy += GRAVITY * dt
                p.vx *= 1.0 - 0.8 * dt
            elif p.kind == EMBER:
                p.vy += (-26.0 - p.vy) * 1.8 * dt
                p.vx += (self.rng.range(-40, 40) - p.vx) * 2.2 * dt
            elif p.kind == FIRE:
                p.vx *= 1.0 - 3.2 * dt
                p.vy += (-34.0 - p.vy) * 3.0 * dt
            elif p.kind in (SMOKE, DUST):
                p.vx *= 1.0 - 2.4 * dt
                p.vy += ((-16.0 if p.kind == SMOKE else -3.0) - p.vy) * 2.2 * dt
            p.x += p.vx * dt
            p.y += p.vy * dt
            # p.floor: True = il suolo dell'effetto, un numero = un suolo suo (piu' avanti o piu' indietro).
            ground = self.floor if isinstance(p.floor, bool) else p.floor
            if p.floor is not False and ground is not None and p.y > ground and p.kind in (SPARK, GRIT):
                # Rimbalza una volta e perde quasi tutta la spinta.
                p.y = ground
                p.vy = -abs(p.vy) * (0.35 if p.kind == SPARK else 0.25)
                p.vx *= 0.55
                if abs(p.vy) < 25.0:
                    p.vy = 0.0
                    p.vx *= 0.3
            p.life -= dt
            if p.life <= 0.0 and p.kind == FIRE and p.smokes:
                born.append((p.x, p.y, p.vx * 0.4, p.vy * 0.5, p.size))
        self.items = [p for p in self.items if p.life > 0.0]
        for x, y, vx, vy, size in born:
            self.spawn(SMOKE, x, y, vx, vy - 8.0, self.rng.range(0.5, 0.85), size * self.rng.range(0.6, 0.85), GREY)

    def draw(self, frame, layer="front"):
        if getattr(frame, "no_particles", False):
            return  # effetto a volume: le cose che volano le muove il gioco
        back = layer == "back"
        # Prima fumo e fiamme, poi le particelle piccole, che devono stare sopra.
        for p in sorted(self.items, key=lambda q: 0 if q.kind in (SMOKE, DUST) else 1 if q.kind == FIRE else 2):
            if p.delay > 0.0 or p.back != back:
                continue
            k = p.life / p.max  # da 1 (appena nata) a 0
            if p.kind == SPARK:
                # Una scia tanto piu' lunga quanto va veloce: testa chiara, coda scura.
                speed = math.hypot(p.vx, p.vy)
                stretch = min(speed * 0.022, 7.0) * (0.4 + 0.6 * k)
                if speed > 1.0:
                    tx, ty = p.x - p.vx / speed * stretch, p.y - p.vy / speed * stretch
                else:
                    tx, ty = p.x, p.y
                head = 7 if k > 0.5 else 6 if k > 0.25 else 5
                frame.line(tx, ty, p.x, p.y, lambda u, head=head: head - int((1.0 - u) * 3.0), p.ramp, min(1.0, k * 3.0))
                frame.glow(p.x, p.y, 2.5, 0.10 * k)
            elif p.kind == EMBER:
                frame.put(p.x, p.y, 3 + int(k * 3.9), p.ramp, min(1.0, k * 2.5))
                frame.glow(p.x, p.y, 2.0, 0.06 * k)
            elif p.kind == FIRE:
                # Una palla di fuoco che si raffredda scendendo la scala.
                age = 1.0 - k
                radius = p.size * (0.55 + 0.75 * min(age * 3.0, 1.0)) * (1.0 - 0.35 * age)
                hot = 7.2 - age * 5.2
                frame.disc(p.x, p.y, radius, int(hot) - 2, p.ramp)
                frame.disc(p.x - radius * 0.12, p.y - radius * 0.18, radius * 0.72, int(hot) - 1, p.ramp)
                frame.disc(p.x - radius * 0.2, p.y - radius * 0.28, radius * 0.4, int(hot), p.ramp)
                frame.glow(p.x, p.y, radius * 2.2, 0.16 * k)
            elif p.kind == SMOKE:
                # Tre dischi morbidi, piu' chiari in cima; cresce e si dirada.
                age = 1.0 - k
                radius = p.size * (0.7 + 0.6 * age)
                alpha = min(1.0, k * 1.3) ** 1.5 * 0.8
                base = 2 if p.ramp == GREY else p.step - 3
                frame.soft_disc(p.x, p.y, radius, base, p.ramp, alpha)
                frame.soft_disc(p.x - radius * 0.15, p.y - radius * 0.22, radius * 0.7, base + 1, p.ramp, alpha)
                frame.soft_disc(p.x - radius * 0.25, p.y - radius * 0.38, radius * 0.38, base + 2, p.ramp, alpha * 0.9)
            elif p.kind == DUST:
                age = 1.0 - k
                radius = p.size * (0.6 + 0.9 * age)
                alpha = min(1.0, k * 1.8) * 0.75
                frame.soft_disc(p.x, p.y, radius, 4, p.ramp, alpha)
                frame.soft_disc(p.x - radius * 0.2, p.y - radius * 0.3, radius * 0.6, 5, p.ramp, alpha)
            elif p.kind == GRIT:
                frame.put(p.x, p.y, p.step, p.ramp, min(1.0, k * 3.0))
                if p.size > 1.5:
                    frame.put(p.x + 1, p.y, p.step - 1, p.ramp, min(1.0, k * 3.0))
                    frame.put(p.x, p.y + 1, p.step - 2, p.ramp, min(1.0, k * 3.0))
            elif p.kind == STAR:
                # Una crocetta che pulsa.
                twinkle = 0.5 + 0.5 * math.sin(p.life * 22.0 + p.x)
                arm = int(p.size * (0.4 + 0.6 * twinkle) * min(1.0, k * 2.5))
                frame.put(p.x, p.y, 7, p.ramp)
                for a in range(1, arm + 1):
                    for dx, dy in ((a, 0), (-a, 0), (0, a), (0, -a)):
                        frame.put(p.x + dx, p.y + dy, 7 - a, p.ramp)
                frame.glow(p.x, p.y, 3.0, 0.10 * k)


def ease_out(t):
    t = min(max(t, 0.0), 1.0)
    return 1.0 - (1.0 - t) ** 3


def rays(frame, cx, cy, length, strength, rng_seed, count=10):
    """Raggi dal centro: il lampo dell'istante in cui il colpo parte."""
    state = np.random.RandomState(rng_seed)
    for k in range(count):
        angle = math.tau * k / count + state.uniform(-0.2, 0.2)
        reach = length * state.uniform(0.55, 1.0)
        frame.line(cx, cy, cx + math.cos(angle) * reach, cy + math.sin(angle) * reach * 0.8,
                   lambda u: 7 - int(u * 3.5), MAIN, strength)


def flame(frame, x, y, size, phase, heat=1.0, ramp=MAIN):
    """Una lingua di fuoco fatta di palle che salgono e si raffreddano.
    phase (0-1) la fa ribollire: e' una funzione del tempo, cosi' si puo' ripetere senza scatti."""
    if getattr(frame, "skip_flames", False):
        return  # effetto a volume: le fiamme sono figure a parte, in piedi
    count = 5
    for j in range(count):
        age = (phase + j / count) % 1.0
        sway = math.sin((phase + j * 0.37) * math.tau) * size * 0.28 * age
        radius = size * (1.0 - 0.75 * age) * heat
        if radius < 0.6:
            continue
        py = y - age * size * 3.2 * heat
        hot = 6.6 - age * 4.4
        frame.disc(x + sway, py, radius, int(hot) - 1, ramp)
        frame.disc(x + sway, py + radius * 0.18, radius * 0.62, int(hot), ramp)
        if age < 0.35:
            frame.disc(x + sway, py + radius * 0.3, radius * 0.32, 7, ramp)
    frame.glow(x, y - size * 1.2, size * 3.0, 0.14 * heat)
