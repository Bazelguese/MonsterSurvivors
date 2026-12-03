"""Forno degli effetti: disegna gli effetti di colpi e tecniche come pixel art.

Ogni effetto e' una piccola simulazione scritta qui sotto (particelle, fiamme,
fumo, anelli, luce). Lo script la fa girare, la disegna a bassa risoluzione
fotogramma per fotogramma e salva un foglio di fotogrammi in art/vfx/, piu' un
file .tres in data/vfx/ che dice al gioco come riprodurlo. Nel gioco non gira
nessuna simulazione: si mostrano i fotogrammi gia' pronti.

La ricetta e' quella di pixelfx (github.com/patch-gg/pixelfx, metodo di Hugo
Duprez), indicata da Davide come riferimento; il codice qui e' nostro:
- le particelle si muovono e scattano su pixel interi;
- ogni pixel prende il colore da una scala corta, dallo scuro al chiaro;
- per sparire i pixel cadono via secondo un disegno, invece di sfumare;
- sopra si somma uno strato di luce.

I fogli non contengono colori veri: ogni pixel dice "che gradino della scala"
e "quanta luce". Il colore lo mette il gioco, con la scala dell'elemento del
colpo (data/config/vfx_ramps.tres), cosi' ogni effetto vale per gli 8 elementi.

Come sono scritti i pixel nel PNG (senza trasparenza, per non farli toccare
dall'importazione di Godot):
- rosso: gradino della scala (0-7) per 16, piu' 128 se la scala e' quella
  neutra (fumo, polvere, pietra) o piu' 8 se e' quella del fuoco vero,
  invece di quella dell'elemento;
- verde: luce da sommare (0-255);
- blu: quanto e' coperto il pixel (0 = vuoto, 255 = pieno).

La camera del gioco guarda dall'alto a 55 gradi: un cerchio a terra si vede
come un'ellisse schiacciata a 0,82, e l'altezza conta meno della larghezza.

Uso:
    python3 tools/vfx_bake.py                  tutti gli effetti
    python3 tools/vfx_bake.py blast spikes     solo quelli nominati
    python3 tools/vfx_bake.py --preview DIR    in piu', anteprime colorate in DIR
    python3 tools/vfx_bake.py blast --preview DIR --as water    anteprima con un altro elemento

Serve Python 3 con Pillow e numpy.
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
}
PREVIEW_GREY = ["#16141c", "#24212c", "#36323f", "#4c4756", "#676170", "#88818f", "#aea7b4", "#dcd6de"]


# Per le anteprime: con --as si forza l'elemento con cui colorarle.
PREVIEW_AS = None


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
        """Triangolo pieno."""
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
            if p.floor and self.floor is not None and p.y > self.floor and p.kind in (SPARK, GRIT):
                # Rimbalza una volta e perde quasi tutta la spinta.
                p.y = self.floor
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


# ---------------------------------------------------------------------------
# Effetti. Ognuno e' una classe con: SIZE e ORIGIN (pixel), SECONDS, FPS,
# RADIUS (unita' di gioco per cui e' disegnato), update(dt) e draw(frame).
# ---------------------------------------------------------------------------

class Blast:
    """Scoppio: lampo bianco, palle di fuoco che diventano fumo, scintille, braci, anello a terra.
    Fuoco e fumo sono veri per ogni elemento; lampo, raggi, scintille e anello hanno il colore dell'elemento."""

    SIZE = (176, 144)
    ORIGIN = (88, 112)
    SECONDS = 1.8
    FPS = 30
    RADIUS = 2.5

    def __init__(self):
        self.rng = Rng(11)
        self.ps = Particles(self.rng)
        self.t = 0.0
        r = self.rng
        reach = self.RADIUS * PPU
        cy = -8.0
        for _ in range(6):
            self.ps.spawn(FIRE, r.range(-3, 3), cy + r.range(-3, 3), r.range(-10, 10), r.range(-18, -4), r.range(0.2, 0.32), r.range(reach * 0.26, reach * 0.34), WARM)
        for _ in range(26):
            angle = r.range(-math.pi - 0.3, 0.3)
            # La nuvola resta dentro il cerchio colpito e non sale troppo.
            away = r.range(0, reach * 0.4)
            speed = r.range(20, 90)
            self.ps.spawn(FIRE, math.cos(angle) * away, cy + math.sin(angle) * away * 0.6, math.cos(angle) * speed, math.sin(angle) * speed * 0.55 - 12,
                          r.range(0.4, 0.8), r.range(reach * 0.13, reach * 0.25), WARM, smokes=r.chance(0.6))
        for _ in range(70):
            angle = r.range(0, math.tau)
            speed = r.range(120, 380)
            self.ps.spawn(SPARK, 0, cy, math.cos(angle) * speed, math.sin(angle) * speed * 0.8 - 60, r.range(0.2, 0.6))
        for _ in range(26):
            angle = r.range(0, math.tau)
            speed = r.range(20, 110)
            self.ps.spawn(EMBER, math.cos(angle) * reach * 0.3, cy + math.sin(angle) * reach * 0.25, math.cos(angle) * speed, math.sin(angle) * speed - 60,
                          r.range(0.8, 1.5), step=5, floor=False)
        for _ in range(14):
            side = r.sign()
            self.ps.spawn(DUST, side * r.range(0, reach * 0.5), -r.range(1, 5), side * r.range(40, 150), -r.range(2, 12), r.range(0.6, 1.1), r.range(4, 7), GREY, back=r.chance(0.5))
        for _ in range(34):
            angle = -math.pi / 2 + r.range(-1.2, 1.2)
            speed = r.range(110, 300)
            self.ps.spawn(GRIT, r.range(-6, 6), -1, math.cos(angle) * speed, math.sin(angle) * speed, r.range(0.6, 1.2), r.pick([1, 1, 2]), GREY, step=r.pick([3, 4, 5]))

    def update(self, dt):
        self.t += dt
        self.ps.update(dt)

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        # Bruciatura a terra, che resta e poi cade via a scacchi.
        scorch = 1.0 - min(max((t - 1.0) / 0.7, 0.0), 1.0)
        if t > 0.05:
            frame.disc(0, 0, reach * 0.55, 1, GREY, 0.75 * scorch, GROUND)
            frame.disc(0, 0, reach * 0.3, 0, GREY, 0.9 * scorch, GROUND)
        # L'anello che corre a terra: la meta' lontana sta dietro a tutto.
        k = t / 0.45
        if k < 1.0:
            radius = reach * (0.3 + 0.75 * ease_out(k))
            thick = max(1.0, 5.0 * (1.0 - k))
            frame.ring(0, 0, radius, thick, 6 if k < 0.35 else 5 if k < 0.7 else 3, MAIN, min(1.0, (1.0 - k) * 1.8), half="back")
        self.ps.draw(frame, "back")
        self.ps.draw(frame, "front")
        if k < 1.0:
            frame.ring(0, 0, radius, thick, 6 if k < 0.35 else 5 if k < 0.7 else 3, MAIN, min(1.0, (1.0 - k) * 1.8), half="front")
        # Il primo istante: un fotogramma quasi tutto bianco, poi i raggi.
        if t < 0.05:
            frame.disc(0, -10, reach * 0.62, 6, MAIN)
            frame.disc(0, -10, reach * 0.5, 7, MAIN)
            frame.glow(0, -12, reach * 1.6, 0.9)
        elif t < 0.11:
            shrink = 1.0 - (t - 0.05) / 0.06
            frame.disc(0, -10, reach * 0.42 * shrink + 2, 7, MAIN, 0.5 + 0.5 * shrink)
        if t < 0.22:
            rays(frame, 0, -10, reach * 1.25 * (1.0 - t / 0.22) ** 0.6 + 6, 1.0 - t / 0.22, 5, 12)
        # Luce: un lampo breve e una pozza calda che si spegne piano.
        frame.glow(0, -12, reach * 1.3, 0.55 * max(0.0, 1.0 - t / 0.5) ** 2)
        frame.glow(0, 0, reach * 1.1, 0.22 * max(0.0, 1.0 - t / 1.1), GROUND)



def flame(frame, x, y, size, phase, heat=1.0, ramp=MAIN):
    """Una lingua di fuoco fatta di palle che salgono e si raffreddano.
    phase (0-1) la fa ribollire: e' una funzione del tempo, cosi' si puo' ripetere senza scatti."""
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


class Slam:
    """Colpo a terra: un lampo corto, un anello di polvere che corre, sassolini che saltano."""

    SIZE = (128, 88)
    ORIGIN = (64, 56)
    SECONDS = 0.8
    FPS = 30
    RADIUS = 2.2

    def __init__(self):
        self.rng = Rng(3)
        self.ps = Particles(self.rng)
        self.t = 0.0
        r = self.rng
        reach = self.RADIUS * PPU
        for k in range(22):
            angle = math.tau * k / 22 + r.range(-0.1, 0.1)
            speed = r.range(70, 110)
            self.ps.spawn(DUST, math.cos(angle) * 5, math.sin(angle) * 5 * GROUND, math.cos(angle) * speed, math.sin(angle) * speed * GROUND - 6,
                          r.range(0.4, 0.7), r.range(3, 5), GREY, back=math.sin(angle) < 0, floor=False)
        for _ in range(26):
            angle = -math.pi / 2 + r.range(-1.3, 1.3)
            speed = r.range(90, 230)
            self.ps.spawn(GRIT, r.range(-reach * 0.4, reach * 0.4), -1, math.cos(angle) * speed, math.sin(angle) * speed, r.range(0.4, 0.75), r.pick([1, 1, 2]), MAIN, step=r.pick([3, 4, 6]))
        for _ in range(16):
            angle = r.range(0, math.tau)
            speed = r.range(90, 220)
            self.ps.spawn(SPARK, 0, -3, math.cos(angle) * speed, math.sin(angle) * speed * 0.6 - 50, r.range(0.15, 0.35))

    def update(self, dt):
        self.t += dt
        self.ps.update(dt)

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        k = t / 0.4
        radius = reach * (0.2 + 0.85 * ease_out(k))
        if k < 1.0:
            thick = max(1.0, 6.0 * (1.0 - k))
            frame.ring(0, 0, radius, thick + 2, 3, MAIN, min(1.0, (1.0 - k) * 1.5), half="back")
            frame.ring(0, 0, radius, thick, 6 if k < 0.4 else 5, MAIN, min(1.0, (1.0 - k) * 1.8), half="back")
        self.ps.draw(frame, "back")
        # Crepe a terra che restano un attimo.
        crack = 1.0 - min(max((t - 0.4) / 0.35, 0.0), 1.0)
        state = np.random.RandomState(5)
        for _ in range(7):
            angle = state.uniform(0, math.tau)
            length = reach * state.uniform(0.35, 0.7) * min(1.0, t / 0.08)
            frame.line(0, 0, math.cos(angle) * length, math.sin(angle) * length * GROUND, lambda u: 2 - int(u * 2), GREY, crack)
        self.ps.draw(frame, "front")
        if k < 1.0:
            frame.ring(0, 0, radius, thick + 2, 3, MAIN, min(1.0, (1.0 - k) * 1.5), half="front")
            frame.ring(0, 0, radius, thick, 6 if k < 0.4 else 5, MAIN, min(1.0, (1.0 - k) * 1.8), half="front")
        if t < 0.04:
            frame.disc(0, -2, reach * 0.4, 7, MAIN, 1.0, 0.7)
            frame.glow(0, -2, reach * 1.2, 0.7)
        elif t < 0.14:
            rays(frame, 0, -3, reach * 0.9 * (1.0 - (t - 0.04) / 0.1) + 4, 1.0 - (t - 0.04) / 0.1, 9, 9)
        frame.glow(0, 0, reach * 1.1, 0.3 * max(0.0, 1.0 - t / 0.4), GROUND)


class Spikes:
    """Spuntoni: escono a scatto uno dopo l'altro, restano fuori luccicando, poi si sbriciolano."""

    SIZE = (112, 96)
    ORIGIN = (56, 64)
    INTRO = 0.4
    LOOP = 0.6
    SECONDS = 1.4
    FPS = 30
    RADIUS = 1.8
    PREVIEW = "nature"

    def __init__(self):
        self.rng = Rng(21)
        self.ps = Particles(self.rng)
        self.t = 0.0
        self.crumbled = False
        r = self.rng
        reach = self.RADIUS * PPU
        self.spikes = []
        for n in range(9):
            away = reach * 0.82 * math.sqrt((n + 0.5) / 9)
            angle = n * 2.39996 + 0.6
            x, y = math.cos(angle) * away, math.sin(angle) * away * GROUND
            self.spikes.append({"x": x, "y": y, "h": r.range(16, 30) * (1.15 - 0.3 * away / reach), "w": r.range(7, 11), "lean": r.range(-3.5, 3.5), "delay": 0.03 * n, "glint": r.range(0, 1)})
        self.spikes.sort(key=lambda s: s["y"])
        for spike in self.spikes:
            for _ in range(5):
                self.ps.spawn(GRIT, spike["x"] + r.range(-3, 3), spike["y"] - 1, r.range(-70, 70), -r.range(60, 170), r.range(0.3, 0.6), r.pick([1, 2]), GREY, step=r.pick([3, 4, 5]), delay=spike["delay"])
            self.ps.spawn(DUST, spike["x"], spike["y"] - 1, r.range(-25, 25), -r.range(4, 14), r.range(0.3, 0.5), r.range(2.5, 4), GREY, delay=spike["delay"], floor=False)

    def update(self, dt):
        self.t += dt
        self.ps.update(dt)
        out_at = self.INTRO + self.LOOP
        if self.t >= out_at and not self.crumbled:
            self.crumbled = True
            r = self.rng
            for spike in self.spikes:
                for _ in range(9):
                    self.ps.spawn(GRIT, spike["x"] + r.range(-3, 3), spike["y"] - r.range(2, spike["h"]), r.range(-45, 45), -r.range(10, 80), r.range(0.3, 0.55), r.pick([1, 2]), MAIN, step=r.pick([3, 4, 5]))
                self.ps.spawn(DUST, spike["x"], spike["y"] - 2, r.range(-20, 20), -r.range(4, 12), r.range(0.3, 0.5), r.range(3, 4.5), GREY, floor=False)

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        out_at = self.INTRO + self.LOOP
        gone = min(max((t - out_at) / 0.18, 0.0), 1.0)
        show = min(1.0, t / 0.1) * (1.0 - gone)
        # Terra smossa sotto, con le crepe accese.
        frame.disc(0, 0, reach * 0.95, 1, GREY, 0.55 * show, GROUND)
        frame.disc(0, 0, reach * 0.6, 0, GREY, 0.7 * show, GROUND)
        state = np.random.RandomState(8)
        for _ in range(8):
            angle = state.uniform(0, math.tau)
            length = reach * state.uniform(0.5, 0.95)
            frame.line(0, 0, math.cos(angle) * length, math.sin(angle) * length * GROUND, lambda u: 5 - int(u * 3), MAIN, 0.85 * show)
        frame.glow(0, 0, reach * 1.0, 0.22 * show, GROUND)
        self.ps.draw(frame, "back")
        loop_phase = ((t - self.INTRO) % self.LOOP) / self.LOOP if t >= self.INTRO else 0.0
        for spike in self.spikes:
            local = t - spike["delay"]
            if local <= 0.0:
                continue
            up = min(local / 0.12, 1.0)
            grow = 1.0 + 0.3 * math.sin(up * math.pi) - (1.0 - up) ** 2
            if gone > 0.0:
                grow *= 1.0 - gone * 0.55
            height = spike["h"] * max(grow, 0.0)
            if height < 1.0:
                continue
            x, y, half = spike["x"], spike["y"], spike["w"] * 0.5
            tipx, tipy = x + spike["lean"], y - height
            alpha = 1.0 - gone
            frame.tri(x - half, y, x, y + 1, tipx, tipy, 3, MAIN, alpha)       # lato in ombra
            frame.tri(x, y + 1, x + half, y, tipx, tipy, 5, MAIN, alpha)       # lato in luce
            frame.line(x - half, y, tipx, tipy, 2, MAIN, alpha)                # bordo scuro
            frame.line(x, y + 1, tipx, tipy, lambda u: 6 + int(u > 0.6), MAIN, alpha)  # cresta chiara
            # Un luccichio che passa sulla punta.
            glint = (loop_phase + spike["glint"]) % 1.0
            if t >= spike["delay"] + 0.12 and glint < 0.18 and gone == 0.0:
                frame.put(tipx, tipy, 7, MAIN)
                frame.put(tipx + 1, tipy, 7, MAIN)
                frame.put(tipx - 1, tipy, 7, MAIN)
                frame.put(tipx, tipy - 1, 7, MAIN)
                frame.put(tipx, tipy + 1, 7, MAIN)
                frame.glow(tipx, tipy, 4.0, 0.25)
        self.ps.draw(frame, "front")
        if t < 0.1:
            frame.glow(0, -4, reach * 1.2, 0.5 * (1.0 - t / 0.1))


class Flames:
    """Area che brucia: si accende con una vampata, ribolle finche' dura, si spegne in fumo."""

    SIZE = (128, 112)
    ORIGIN = (64, 80)
    INTRO = 0.3
    LOOP = 0.8
    SECONDS = 1.7
    FPS = 30
    RADIUS = 2.5

    def __init__(self):
        self.rng = Rng(31)
        self.ps = Particles(self.rng, floor=None)
        self.t = 0.0
        self.smoked = False
        r = self.rng
        reach = self.RADIUS * PPU
        self.sources = []
        for n in range(11):
            away = reach * 0.8 * math.sqrt((n + 0.5) / 11)
            angle = n * 2.39996 + 1.1
            self.sources.append({"x": math.cos(angle) * away, "y": math.sin(angle) * away * GROUND, "size": r.range(4.0, 6.5) * (1.1 - 0.35 * away / reach), "phase": r.range(0, 1), "speed": r.pick([1, 1, 2])})
        self.sources.sort(key=lambda s: s["y"])
        self.embers = [{"x": r.range(-reach * 0.8, reach * 0.8), "y": r.range(-reach * 0.5, reach * 0.5) * GROUND, "phase": r.range(0, 1), "sway": r.range(2, 6), "rise": r.range(26, 44)} for _ in range(16)]

    def update(self, dt):
        self.t += dt
        self.ps.update(dt)
        if self.t >= self.INTRO + self.LOOP and not self.smoked:
            self.smoked = True
            r = self.rng
            for source in self.sources:
                self.ps.spawn(SMOKE, source["x"], source["y"] - source["size"], r.range(-8, 8), -r.range(14, 30), r.range(0.35, 0.55), source["size"] * 0.9, GREY, delay=r.range(0, 0.12))

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        out_at = self.INTRO + self.LOOP
        dying = min(max((t - out_at) / 0.3, 0.0), 1.0)
        heat = min(1.0, t / self.INTRO * 1.25) * (1.0 - dying)
        phase = ((t - self.INTRO) % self.LOOP) / self.LOOP
        # Terra bruciata e brace sotto le fiamme.
        frame.disc(0, 0, reach * 0.98, 1, GREY, 0.6 * min(1.0, t / 0.1) * (1.0 - dying), GROUND)
        frame.disc(0, 0, reach * 0.9, 2, MAIN, 0.5 * heat, GROUND)
        frame.disc(0, 0, reach * 0.6, 3, MAIN, 0.45 * heat, GROUND)
        frame.ring(0, 0, reach * 0.97, 1.5, 4, MAIN, 0.8 * heat)
        frame.glow(0, 0, reach * 1.15, 0.26 * heat, GROUND)
        if heat > 0.05:
            for source in self.sources:
                flame(frame, source["x"], source["y"], source["size"], (phase * source["speed"] + source["phase"]) % 1.0, heat)
            for ember in self.embers:
                age = (phase + ember["phase"]) % 1.0
                x = ember["x"] + math.sin(age * math.tau + ember["phase"] * 9.0) * ember["sway"]
                y = ember["y"] - 4 - age * ember["rise"]
                frame.put(x, y, 7 - int(age * 3.5), MAIN, min(1.0, (1.0 - age) * 2.0) * heat)
                frame.glow(x, y, 2.0, 0.05 * (1.0 - age) * heat)
        self.ps.draw(frame, "front")
        if t < 0.06:
            frame.disc(0, -6, reach * 0.55, 7, MAIN, 1.0, 0.8)
            frame.glow(0, -6, reach * 1.4, 0.7)
        elif t < 0.2:
            rays(frame, 0, -6, reach * (1.0 - (t - 0.06) / 0.14) + 5, 1.0 - (t - 0.06) / 0.14, 4, 10)


class Vortex:
    """Gorgo: bracci a spirale che girano verso il centro, gocce che vengono risucchiate."""

    SIZE = (144, 112)
    ORIGIN = (72, 64)
    INTRO = 0.25
    LOOP = 0.8
    SECONDS = 1.4
    FPS = 30
    RADIUS = 3.5
    PREVIEW = "water"

    def __init__(self):
        self.t = 0.0
        r = Rng(41)
        self.drops = [{"angle": r.range(0, math.tau), "phase": r.range(0, 1), "lift": r.range(2, 12)} for _ in range(22)]

    def update(self, dt):
        self.t += dt

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        out_at = self.INTRO + self.LOOP
        closing = min(max((t - out_at) / 0.35, 0.0), 1.0)
        size = ease_out(t / self.INTRO) * (1.0 - closing)
        if size <= 0.02:
            return
        phase = ((t - self.INTRO) % self.LOOP) / self.LOOP
        turn = phase * math.tau / 3.0  # tre bracci uguali: dopo un terzo di giro e' identico
        radius, angle = frame.polar(0, 0, GROUND)
        r = radius / (reach * size)
        inside = r <= 1.0
        frame.fill(inside & (r > 0.25), 1, MAIN, 0.55)
        frame.fill(r <= 0.55, 2, MAIN, 0.6)
        # I bracci: piu' chiari e piu' stretti verso il centro.
        swirl = np.sin(3.0 * (angle - turn) + r * 7.0)
        frame.fill(inside & (swirl > 0.35), 3, MAIN)
        frame.fill(inside & (swirl > 0.7) & (r < 0.85), 5, MAIN)
        frame.fill(inside & (swirl > 0.9) & (r < 0.6), 6, MAIN)
        frame.fill(r <= 0.16, 6, MAIN)
        frame.fill(r <= 0.09, 7, MAIN)
        frame.ring(0, 0, reach * size, 1.5, 4, MAIN, 0.9)
        # Schiuma sul bordo, che gira col gorgo.
        for k in range(18):
            a = math.tau * k / 18 + turn
            frame.put(math.cos(a) * reach * size, math.sin(a) * reach * size * GROUND - 1, 7, MAIN)
        # Gocce che girano e scendono verso il centro.
        for drop in self.drops:
            age = (phase + drop["phase"]) % 1.0
            away = reach * size * (1.0 - age * 0.9)
            a = drop["angle"] + age * 4.0 + turn
            x, y = math.cos(a) * away, math.sin(a) * away * GROUND - drop["lift"] * (1.0 - age)
            frame.put(x, y, 7 if age < 0.6 else 6, MAIN, min(1.0, age * 5.0))
            frame.put(x - math.sin(a) * 1.5, y + math.cos(a) * 1.5 * GROUND, 5, MAIN, min(1.0, age * 5.0) * 0.8)
        frame.glow(0, 0, reach * size * 0.5, 0.35, GROUND)
        frame.glow(0, 0, reach * size * 1.1, 0.15, GROUND)


class Shield:
    """Scudo: una cupola attorno al domatore, con un riflesso che la percorre."""

    SIZE = (80, 72)
    ORIGIN = (40, 52)
    INTRO = 0.2
    LOOP = 0.8
    SECONDS = 1.3
    FPS = 30
    RADIUS = 1.4
    PREVIEW = "nature"

    def __init__(self):
        self.t = 0.0
        self.rng = Rng(51)
        self.ps = Particles(self.rng, floor=None)
        self.broken = False

    def update(self, dt):
        self.t += dt
        self.ps.update(dt)
        if self.t >= self.INTRO + self.LOOP and not self.broken:
            self.broken = True
            r = self.rng
            reach = self.RADIUS * PPU
            for _ in range(26):
                a = r.range(-math.pi, 0)
                self.ps.spawn(SPARK, math.cos(a) * reach, -8 + math.sin(a) * reach * 1.1, math.cos(a) * r.range(40, 120), math.sin(a) * r.range(40, 120), r.range(0.15, 0.3), floor=False)

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        out_at = self.INTRO + self.LOOP
        gone = min(max((t - out_at) / 0.12, 0.0), 1.0)
        pop = ease_out(t / self.INTRO)
        size = (0.6 + 0.4 * pop + 0.12 * math.sin(min(t / self.INTRO, 1.0) * math.pi)) * (1.0 + 0.2 * gone)
        alpha = 1.0 - gone
        phase = ((t - self.INTRO) % self.LOOP) / self.LOOP
        rx, ry = reach * size, reach * size * 1.25
        cy = 0.0
        # La cupola: mezzo ovale in piedi, piu' l'anello dove tocca terra.
        dx = frame.px / rx
        dy = (frame.py - cy) / ry
        d = np.hypot(dx, dy)
        dome = (frame.py <= cy)
        frame.ring(0, 0, rx, 1.6, 4, MAIN, 0.9 * alpha, half="back")
        frame.fill(dome & (d <= 1.0), 2, MAIN, 0.3 * alpha)
        frame.fill(dome & (d <= 1.0) & (d > 0.86), 4, MAIN, 0.75 * alpha)
        frame.fill(dome & (np.abs(d - 1.0) <= 0.045), 6, MAIN, alpha)
        # Il riflesso: una fascia chiara che scorre da sinistra a destra.
        sweep = -1.4 + phase * 2.8
        band = np.abs(dx + dy * 0.5 - sweep) < 0.16
        frame.fill(dome & (d <= 1.0) & band, 5, MAIN, 0.8 * alpha)
        frame.fill(dome & (np.abs(d - 1.0) <= 0.06) & band, 7, MAIN, alpha)
        frame.ring(0, 0, rx, 1.6, 5, MAIN, alpha, half="front")
        # Luccichii sulla cupola.
        state = np.random.RandomState(4)
        for _ in range(5):
            a = state.uniform(-math.pi * 0.9, -math.pi * 0.1)
            when = state.uniform(0, 1)
            near = (phase - when) % 1.0
            if near < 0.2 and gone == 0.0:
                x, y = math.cos(a) * rx * 0.8, cy + math.sin(a) * ry * 0.8
                for ox, oy in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):
                    frame.put(x + ox, y + oy, 7, MAIN)
        self.ps.draw(frame, "front")
        frame.glow(0, -ry * 0.4, rx * 1.3, 0.2 * alpha + 0.5 * max(0.0, 1.0 - t / 0.12))


class Heal:
    """Cura: anelli morbidi a terra, crocette e luci che salgono."""

    SIZE = (96, 96)
    ORIGIN = (48, 68)
    SECONDS = 1.1
    FPS = 30
    RADIUS = 2.1
    PREVIEW = "nature"

    def __init__(self):
        self.t = 0.0
        self.rng = Rng(61)
        self.ps = Particles(self.rng, floor=None)
        r = self.rng
        reach = self.RADIUS * PPU
        for _ in range(16):
            a = r.range(0, math.tau)
            away = r.range(0.2, 0.95) * reach
            self.ps.spawn(STAR, math.cos(a) * away, math.sin(a) * away * GROUND - 2, r.range(-4, 4), -r.range(22, 46), r.range(0.5, 0.95), r.pick([1, 2, 2, 3]), delay=r.range(0, 0.35))
        for _ in range(18):
            a = r.range(0, math.tau)
            away = r.range(0.1, 0.9) * reach
            self.ps.spawn(EMBER, math.cos(a) * away, math.sin(a) * away * GROUND, 0, -r.range(30, 60), r.range(0.4, 0.8), step=6, delay=r.range(0, 0.4))

    def update(self, dt):
        self.t += dt
        self.ps.update(dt)

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        for start in (0.0, 0.18, 0.36):
            k = (t - start) / 0.5
            if 0.0 <= k < 1.0:
                frame.ring(0, 0, reach * (0.15 + 0.85 * ease_out(k)), max(1.0, 3.0 * (1.0 - k)), 6 if k < 0.4 else 4, MAIN, min(1.0, (1.0 - k) * 1.6))
        fade = max(0.0, 1.0 - t / 0.9)
        frame.disc(0, 0, reach * 0.9, 3, MAIN, 0.3 * fade, GROUND)
        # Fasci di luce verticali, sottili.
        state = np.random.RandomState(6)
        for _ in range(7):
            x = state.uniform(-reach * 0.8, reach * 0.8)
            start = state.uniform(0, 0.3)
            k = (t - start) / 0.5
            if 0.0 < k < 1.0:
                top = -k * 44
                frame.line(x, top + 12, x, top, lambda u: 4 + int(u * 3), MAIN, 1.0 - k)
        self.ps.draw(frame, "front")
        frame.glow(0, -8, reach * 1.2, 0.4 * fade)
        frame.glow(0, 0, reach, 0.25 * fade, GROUND)


class Lure:
    """Esca: un faro che pulsa al centro e cerchi a terra che corrono verso di lui."""

    SIZE = (128, 104)
    ORIGIN = (64, 64)
    INTRO = 0.25
    LOOP = 0.8
    SECONDS = 1.35
    FPS = 30
    RADIUS = 3.0
    PREVIEW = "nature"

    def __init__(self):
        self.t = 0.0
        r = Rng(71)
        self.stars = [{"a": r.range(0, math.tau), "d": r.range(0.3, 0.95), "phase": r.range(0, 1)} for _ in range(9)]

    def update(self, dt):
        self.t += dt

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        out_at = self.INTRO + self.LOOP
        show = min(1.0, t / self.INTRO) * (1.0 - min(max((t - out_at) / 0.3, 0.0), 1.0))
        if show <= 0.0:
            return
        phase = ((t - self.INTRO) % self.LOOP) / self.LOOP
        frame.ring(0, 0, reach, 1.5, 4, MAIN, 0.85 * show)
        for k in range(3):
            age = (phase + k / 3.0) % 1.0
            frame.ring(0, 0, reach * (1.0 - age * 0.9), 1.0 + age, 3 + int(age * 3.9), MAIN, min(1.0, age * 3.0) * (1.0 - age * 0.3) * show)
        for star in self.stars:
            twinkle = (phase + star["phase"]) % 1.0
            if twinkle < 0.35:
                x, y = math.cos(star["a"]) * reach * star["d"], math.sin(star["a"]) * reach * star["d"] * GROUND
                size = 1 + int(twinkle < 0.18)
                frame.put(x, y, 7, MAIN, show)
                for a in range(1, size + 1):
                    for ox, oy in ((a, 0), (-a, 0), (0, a), (0, -a)):
                        frame.put(x + ox, y + oy, 6, MAIN, show)
        # Il faro: una stella a quattro punte che pulsa, sospesa sopra il centro.
        pulse = 0.75 + 0.25 * math.sin(phase * math.tau * 2.0)
        cy = -14 - 2 * math.sin(phase * math.tau)
        arm = 9 * pulse * show
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            frame.line(0, cy, dx * arm, cy + dy * arm, lambda u: 7 - int(u * 3), MAIN)
        frame.disc(0, cy, 3.2 * pulse * show, 6, MAIN)
        frame.disc(0, cy, 2.0 * pulse * show, 7, MAIN)
        frame.line(0, cy + 4, 0, -1, lambda u: 5 - int(u * 3), MAIN, 0.7 * show)
        frame.glow(0, cy, 14.0, 0.45 * show * pulse)
        frame.glow(0, 0, reach * 0.9, 0.12 * show, GROUND)


class Mist:
    """Sbuffo di nebbia: dischi morbidi che si gonfiano e ondeggiano. Se ne usano tanti insieme."""

    SIZE = (64, 48)
    ORIGIN = (32, 34)
    INTRO = 0.3
    LOOP = 1.2
    SECONDS = 1.9
    FPS = 20
    RADIUS = 1.3
    PREVIEW = "water"

    def __init__(self):
        self.t = 0.0
        r = Rng(81)
        reach = self.RADIUS * PPU
        self.puffs = [{"x": r.range(-reach * 0.7, reach * 0.7), "y": r.range(-10, 2), "size": r.range(5, 9), "phase": r.range(0, 1), "step": r.pick([4, 5, 5, 6])} for _ in range(9)]
        self.puffs.sort(key=lambda p: p["y"])

    def update(self, dt):
        self.t += dt

    def draw(self, frame):
        t = self.t
        out_at = self.INTRO + self.LOOP
        show = min(1.0, t / self.INTRO) * (1.0 - min(max((t - out_at) / 0.4, 0.0), 1.0))
        if show <= 0.0:
            return
        phase = ((t - self.INTRO) % self.LOOP) / self.LOOP
        for puff in self.puffs:
            wave = math.sin((phase + puff["phase"]) * math.tau)
            x = puff["x"] + wave * 2.5
            y = puff["y"] + math.cos((phase + puff["phase"]) * math.tau) * 1.5
            size = puff["size"] * (0.9 + 0.12 * wave) * (0.6 + 0.4 * show)
            alpha = 0.62 * show
            frame.soft_disc(x, y, size, puff["step"] - 1, MAIN, alpha)
            frame.soft_disc(x - size * 0.2, y - size * 0.25, size * 0.65, puff["step"], MAIN, alpha)
            frame.soft_disc(x - size * 0.3, y - size * 0.4, size * 0.3, puff["step"] + 1, MAIN, alpha * 0.9)
        frame.glow(0, -6, 22, 0.1 * show)


class Sweep:
    """Ventata, vista dall'alto e rivolta a destra: un fronte a mezzaluna che avanza nel cono.
    Sta stesa a terra e il gioco la gira nella direzione del colpo."""

    SIZE = (104, 96)
    ORIGIN = (8, 48)
    SECONDS = 0.5
    FPS = 30
    RADIUS = 5.0  # lunghezza del cono
    ANGLE = 70.0
    FLAT = True
    FRONTS = 1

    def __init__(self):
        self.t = 0.0
        self.rng = Rng(91)
        self.ps = Particles(self.rng, floor=None)
        r = self.rng
        half = math.radians(self.ANGLE) * 0.5
        for _ in range(34):
            a = r.range(-half, half)
            speed = r.range(150, 330)
            self.ps.spawn(EMBER, 2, 0, math.cos(a) * speed, math.sin(a) * speed, r.range(0.2, 0.45), step=6, delay=r.range(0, 0.12 * self.FRONTS))

    def update(self, dt):
        self.t += dt
        for p in self.ps.items:
            if p.delay <= 0.0:
                # Viste dall'alto le scintille non cadono: rallentano e basta.
                p.vx *= 1.0 - 3.0 * dt
                p.vy *= 1.0 - 3.0 * dt
                p.x += p.vx * dt
                p.y += p.vy * dt
                p.life -= dt
            else:
                p.delay -= dt
        self.ps.items = [p for p in self.ps.items if p.life > 0.0]

    def draw(self, frame):
        t = self.t
        reach = self.RADIUS * PPU
        half = math.radians(self.ANGLE) * 0.5
        radius, angle = frame.polar(0, 0)
        cone = np.abs(angle) <= half
        state = np.random.RandomState(12)
        notch = state.uniform(-0.06, 0.06, size=64)
        wobble = notch[np.clip(((angle + half) / (2 * half) * 63).astype(int), 0, 63)]
        for n in range(self.FRONTS):
            k = (t - n * 0.11) / (self.SECONDS - 0.11 * (self.FRONTS - 1))
            if k <= 0.0 or k >= 1.0:
                continue
            front = reach * (ease_out(k) * 0.95 + wobble)
            fade = (1.0 - k) ** 0.7
            behind = front - radius
            # Dal bordo davanti all'indietro: bianco, chiaro, colore, scia a scacchi.
            thick = 2.0 + 6.0 * (1.0 - k)
            frame.fill(cone & (behind >= 0) & (behind < thick * 3.2), 3, MAIN, 0.75 * fade)
            frame.fill(cone & (behind >= 0) & (behind < thick * 2.0), 4, MAIN, fade)
            frame.fill(cone & (behind >= 0) & (behind < thick * 1.2), 5, MAIN, min(1.0, fade * 1.3))
            frame.fill(cone & (behind >= 0) & (behind < thick * 0.6), 6, MAIN, min(1.0, fade * 1.6))
            frame.fill(cone & (behind >= 0) & (behind < 1.5), 7, MAIN, min(1.0, fade * 2.0))
            # Strisce che il fronte si lascia dietro.
            streaks = np.sin(angle * 23.0 + n * 2.0) > 0.55
            frame.fill(cone & streaks & (behind >= thick * 2.0) & (behind < thick * 2.0 + 16.0 * fade), 2, MAIN, 0.6 * fade)
            mid = reach * ease_out(k) * 0.9
            frame.glow(mid, 0, 26.0, 0.3 * fade)
        for p in self.ps.items:
            if p.delay > 0.0:
                continue
            k = p.life / p.max
            frame.put(p.x, p.y, 4 + int(k * 3.9), MAIN, min(1.0, k * 2.5))
            frame.put(p.x - p.vx * 0.01, p.y - p.vy * 0.01, 3 + int(k * 2.9), MAIN, min(1.0, k * 2.0))
        if t < 0.08:
            frame.disc(3, 0, 4 * (1.0 - t / 0.08) + 2, 7, MAIN)
            frame.glow(4, 0, 18, 0.5)


class Waves(Sweep):
    """Tre fronti uno dietro l'altro, per le respinte."""

    SECONDS = 0.85
    RADIUS = 6.0
    ANGLE = 80.0
    FRONTS = 3
    PREVIEW = "water"


class Beam:
    """Getto, visto dall'alto e rivolto a destra: la punta corre fino in fondo, poi si stringe.
    Sta steso a terra; il gioco lo gira e lo allunga quanto serve."""

    SIZE = (128, 40)
    ORIGIN = (8, 20)
    SECONDS = 0.45
    FPS = 30
    RADIUS = 7.0  # lunghezza
    WIDTH = 1.0
    FLAT = True
    PREVIEW = "water"

    def __init__(self):
        self.t = 0.0
        r = Rng(101)
        self.flecks = [{"x": r.range(0, 1), "side": r.sign(), "speed": r.range(20, 70), "when": r.range(0, 0.3), "life": r.range(0.12, 0.25)} for _ in range(40)]

    def update(self, dt):
        self.t += dt

    def draw(self, frame):
        t = self.t
        length = self.RADIUS * PPU
        head_time = self.SECONDS * 0.3
        head = min(t / head_time, 1.0) * length
        tail = 1.0 if t < head_time else 1.0 - (t - head_time) / (self.SECONDS - head_time)
        half = self.WIDTH * PPU * 0.5 * (0.25 + 0.75 * tail)
        state = np.random.RandomState(14)
        edge = state.uniform(-1.2, 1.2, size=160)
        column = np.clip(frame.px.astype(int) + 8, 0, 159)
        # Il bordo trema: scorre lungo il getto col tempo.
        shake = edge[(column + int(t * 240)) % 160]
        across = np.abs(frame.py) + shake * tail
        along = (frame.px >= 0) & (frame.px <= head)
        frame.fill(along & (across <= half + 2.0), 3, MAIN, 0.7 * tail)
        frame.fill(along & (across <= half), 5, MAIN, min(1.0, tail * 1.4))
        frame.fill(along & (across <= half * 0.6), 6, MAIN, min(1.0, tail * 1.6))
        frame.fill(along & (np.abs(frame.py) <= max(half * 0.25, 0.8)), 7, MAIN, min(1.0, tail * 2.0))
        if t < head_time:
            frame.disc(head, 0, half + 3.0, 6, MAIN)
            frame.disc(head, 0, half + 1.0, 7, MAIN)
            frame.glow(head, 0, 16.0, 0.6)
        else:
            # In fondo, dove arriva, uno schizzo.
            k = (t - head_time) / 0.15
            if k < 1.0:
                rays(frame, length, 0, 14 * (1.0 - k) + 3, 1.0 - k, 16, 9)
        for fleck in self.flecks:
            age = (t - fleck["when"]) / fleck["life"]
            if 0.0 < age < 1.0 and fleck["x"] * length <= head:
                frame.put(fleck["x"] * length + age * 6, fleck["side"] * (half + 1 + age * fleck["speed"] * fleck["life"]), 7 - int(age * 3), MAIN, 1.0 - age)
        frame.glow(head * 0.5, 0, head * 0.6 + 4, 0.22 * tail, 0.25)


class Hit:
    """Colpo che va a segno: una stella bianca di un fotogramma, un anellino, scintille che schizzano e cadono."""

    SIZE = (64, 56)
    ORIGIN = (32, 40)
    SECONDS = 0.4
    FPS = 30
    RADIUS = 1.0

    def __init__(self):
        self.rng = Rng(111)
        self.ps = Particles(self.rng)
        self.t = 0.0
        r = self.rng
        for _ in range(14):
            angle = r.range(0, math.tau)
            speed = r.range(90, 230)
            self.ps.spawn(SPARK, 0, -9, math.cos(angle) * speed, math.sin(angle) * speed * 0.85 - 40, r.range(0.14, 0.34))
        for _ in range(5):
            self.ps.spawn(EMBER, r.range(-3, 3), -9 + r.range(-3, 3), r.range(-40, 40), -r.range(10, 50), r.range(0.2, 0.36), step=6, floor=False)

    def update(self, dt):
        self.t += dt
        self.ps.update(dt)

    def draw(self, frame):
        t = self.t
        cy = -9
        k = t / 0.2
        if k < 1.0:
            frame.ring(0, cy, 4 + 9 * ease_out(k), max(1.0, 2.5 * (1.0 - k)), 6 if k < 0.4 else 4, MAIN, min(1.0, (1.0 - k) * 1.6), squash=1.0)
        self.ps.draw(frame, "front")
        if t < 0.07:
            # La stella dell'impatto: quattro punte lunghe e quattro corte.
            arm = 11 if t < 0.035 else 7
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                frame.line(0, cy, dx * arm, cy + dy * arm, lambda u: 7 - int(u * 2.5), MAIN)
            for dx, dy in ((1, 1), (-1, 1), (1, -1), (-1, -1)):
                frame.line(0, cy, dx * arm * 0.45, cy + dy * arm * 0.45, 6, MAIN)
            frame.disc(0, cy, 3.4 if t < 0.035 else 2.2, 7, MAIN)
            frame.glow(0, cy, 14.0, 0.7)
        frame.glow(0, cy, 10.0, 0.3 * max(0.0, 1.0 - t / 0.25))


class Bolt:
    """Proiettile, rivolto a destra: una testa accesa e una coda di fuoco che tremola. Si ripete."""

    SIZE = (40, 16)
    ORIGIN = (30, 8)
    INTRO = 0.0
    LOOP = 0.4
    SECONDS = 0.4
    FPS = 20
    RADIUS = 1.0

    def __init__(self):
        self.t = 0.0
        r = Rng(121)
        self.sparks = [{"phase": r.range(0, 1), "y": r.range(-3, 3), "speed": r.range(14, 26)} for _ in range(7)]

    def update(self, dt):
        self.t += dt

    def draw(self, frame):
        phase = (self.t % self.LOOP) / self.LOOP
        # La coda: palle sempre piu' piccole e fredde, che ondeggiano.
        for j in range(7):
            back = j / 6.0
            wave = math.sin((phase + back * 0.9) * math.tau) * 1.4 * back
            x = -3.0 - back * 19.0
            radius = 3.4 * (1.0 - back * 0.8)
            frame.disc(x, wave, radius, 5 - int(back * 3.5), MAIN, 1.0 - back * 0.45)
            frame.disc(x + 1, wave, radius * 0.55, 6 - int(back * 3.0), MAIN, 1.0 - back * 0.5)
        for spark in self.sparks:
            age = (phase + spark["phase"]) % 1.0
            frame.put(-4 - age * spark["speed"], spark["y"] * (1.0 + age), 7 - int(age * 3.5), MAIN, 1.0 - age)
        frame.disc(0, 0, 4.0, 5, MAIN)
        frame.disc(0, 0, 3.0, 6, MAIN)
        frame.disc(0.5, 0, 2.0, 7, MAIN)
        frame.glow(-2, 0, 9.0, 0.45)


# Le cifre dei numeri del danno: 5 x 7 pixel, piu' il contorno scuro.
DIGITS = [
    ["01110", "10001", "10011", "10101", "11001", "10001", "01110"],
    ["00100", "01100", "00100", "00100", "00100", "00100", "01110"],
    ["01110", "10001", "00001", "00010", "00100", "01000", "11111"],
    ["11110", "00001", "00001", "01110", "00001", "00001", "11110"],
    ["00010", "00110", "01010", "10010", "11111", "00010", "00010"],
    ["11111", "10000", "11110", "00001", "00001", "10001", "01110"],
    ["00110", "01000", "10000", "11110", "10001", "10001", "01110"],
    ["11111", "00001", "00010", "00100", "01000", "01000", "01000"],
    ["01110", "10001", "10001", "01110", "10001", "10001", "01110"],
    ["01110", "10001", "10001", "01111", "00001", "00010", "01100"],
]


class Digits:
    """Le dieci cifre, una per fotogramma: chiare sopra, piu' scure sotto, con il contorno."""

    SIZE = (8, 10)
    ORIGIN = (4, 9)
    SECONDS = 10.0
    FPS = 1
    RADIUS = 1.0

    def __init__(self):
        self.digit = 0
        self.t = 0.0

    def update(self, dt):
        self.t += dt
        self.digit = min(int(self.t + 0.5), 9)

    def draw(self, frame):
        rows = DIGITS[self.digit]
        cells = [(x, y) for y in range(7) for x in range(5) if rows[y][x] == "1"]
        for x, y in cells:
            for dx in (-1, 0, 1):
                for dy in (-1, 0, 1):
                    frame.put(x - 2.5 + dx, y - 7.5 + dy, 0, GREY)
        for x, y in cells:
            frame.put(x - 2.5, y - 7.5, 6 if y < 2 else 5 if y < 5 else 4, MAIN)


EFFECTS = {
    "blast": Blast,
    "slam": Slam,
    "spikes": Spikes,
    "flames": Flames,
    "vortex": Vortex,
    "shield": Shield,
    "heal": Heal,
    "lure": Lure,
    "mist": Mist,
    "sweep": Sweep,
    "waves": Waves,
    "beam": Beam,
    "hit": Hit,
    "bolt": Bolt,
    "digits": Digits,
}


def bake(name, effect_class):
    """Fa girare un effetto e ne restituisce i fotogrammi."""
    effect = effect_class()
    width, height = effect_class.SIZE
    count = int(round(effect_class.SECONDS * effect_class.FPS))
    steps_per_frame = SIM_HZ // effect_class.FPS
    frames = []
    for _ in range(count):
        frame = Frame(width, height, effect_class.ORIGIN)
        effect.draw(frame)
        frames.append(frame)
        for _ in range(steps_per_frame):
            effect.update(1.0 / SIM_HZ)
    return frames


def save_sheet(name, effect_class, frames):
    width, height = effect_class.SIZE
    columns = min(len(frames), max(1, 2048 // width))
    rows = (len(frames) + columns - 1) // columns
    sheet = np.zeros((rows * height, columns * width, 3), dtype=np.uint8)
    for k, frame in enumerate(frames):
        x, y = (k % columns) * width, (k // columns) * height
        sheet[y:y + height, x:x + width] = frame.encoded()
    SHEET_DIR.mkdir(parents=True, exist_ok=True)
    Image.fromarray(sheet, "RGB").save(SHEET_DIR / f"{name}.png")
    write_import(name)
    write_data(name, effect_class, len(frames), columns)
    return columns


def write_import(name):
    """Le impostazioni con cui Godot importa il foglio: i pixel devono restare
    esattamente quelli scritti (niente compressione, niente sfumature)."""
    path = SHEET_DIR / f"{name}.png.import"
    if path.exists():
        return
    path.write_text(
        '[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\n'
        "compress/mode=0\nmipmaps/generate=false\nprocess/fix_alpha_border=false\n"
        "process/premult_alpha=false\ndetect_3d/compress_to=0\n")


def write_data(name, effect_class, count, columns):
    """Il file che dice al gioco come riprodurre il foglio."""
    fps = effect_class.FPS
    intro = int(round(getattr(effect_class, "INTRO", 0.0) * fps))
    loop = int(round(getattr(effect_class, "LOOP", 0.0) * fps))
    width, height = effect_class.SIZE
    lines = [
        '[gd_resource type="Resource" script_class="VfxSheet" format=3]',
        "",
        '[ext_resource type="Script" path="res://scripts/resources/vfx_sheet.gd" id="1"]',
        f'[ext_resource type="Texture2D" path="res://art/vfx/{name}.png" id="2"]',
        "",
        "[resource]",
        'script = ExtResource("1")',
        'texture = ExtResource("2")',
        f"frame_size = Vector2i({width}, {height})",
        f"columns = {columns}",
        f"frame_count = {count}",
        f"fps = {float(fps)}",
        f"origin = Vector2({effect_class.ORIGIN[0]}, {effect_class.ORIGIN[1]})",
        f"pixels_per_unit = {float(PPU)}",
        f"intro_frames = {intro}",
        f"loop_frames = {loop}",
        f"radius = {float(effect_class.RADIUS)}",
        f"flat = {'true' if getattr(effect_class, 'FLAT', False) else 'false'}",
        f"angle_degrees = {float(getattr(effect_class, 'ANGLE', 0.0))}",
        f"width = {float(getattr(effect_class, 'WIDTH', 0.0))}",
        "",
    ]
    DATA_DIR.mkdir(parents=True, exist_ok=True)
    (DATA_DIR / f"{name}.tres").write_text("\n".join(lines))


def save_preview(directory, name, effect_class, frames):
    """Anteprime colorate: una striscia di fotogrammi ingranditi e una GIF."""
    directory = Path(directory)
    directory.mkdir(parents=True, exist_ok=True)
    ramp = np.stack([hex_rgb(c) for c in PREVIEW_RAMPS[PREVIEW_AS or getattr(effect_class, "PREVIEW", "fire")]])
    warm = np.stack([hex_rgb(c) for c in PREVIEW_RAMPS["fire"]])
    grey = np.stack([hex_rgb(c) for c in PREVIEW_GREY])
    background = np.array([28, 32, 41], dtype=np.float32)
    images = [Image.fromarray(frame.preview(ramp, grey, warm, background), "RGB") for frame in frames]
    width, height = effect_class.SIZE
    picked = [images[int(k * (len(images) - 1) / 11)] for k in range(12)]
    strip = Image.new("RGB", (width * 4 * 2, height * 3 * 2))
    for k, image in enumerate(picked):
        strip.paste(image.resize((width * 2, height * 2), Image.NEAREST), ((k % 4) * width * 2, (k // 4) * height * 2))
    strip.save(directory / f"{name}.png")
    big = [image.resize((width * 3, height * 3), Image.NEAREST) for image in images]
    big[0].save(directory / f"{name}.gif", save_all=True, append_images=big[1:], duration=int(1000 / effect_class.FPS), loop=0)


def main(argv):
    preview = None
    names = []
    k = 0
    while k < len(argv):
        if argv[k] == "--preview":
            preview = argv[k + 1]
            k += 2
        elif argv[k] == "--as":
            global PREVIEW_AS
            PREVIEW_AS = argv[k + 1]
            k += 2
        else:
            names.append(argv[k])
            k += 1
    for name in names or list(EFFECTS):
        effect_class = EFFECTS[name]
        frames = bake(name, effect_class)
        columns = save_sheet(name, effect_class, frames)
        if preview:
            save_preview(preview, name, effect_class, frames)
        print(f"{name}: {len(frames)} fotogrammi, {columns} colonne")


if __name__ == "__main__":
    main(sys.argv[1:])
