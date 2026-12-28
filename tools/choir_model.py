"""Il forno del Coro, il boss fatto di maschere (docs/superpowers/specs/2026-12-27-boss-coro-design.md).

  python3 tools/choir_model.py                      scrive art/choir/ (poi va importato)
  python3 tools/choir_model.py --check              solo i controlli, non scrive
  python3 tools/choir_model.py --preview <cartella> due foto veloci, senza Godot

Due cose sole: la stoffa, un tubo dritto con le ossa in fila (BONES), e una maschera, che il gioco
ripete quante volte vuole. Come si dispongono e come si muovono lo decide ChoirModel, coi numeri di
data/config/choir_model.tres. La bocca non è nel tessuto: la disegna lo shader, perché si apra piano.
Misure a grandezza 1: nel gioco si moltiplicano.
"""
import io
import os
import sys

import numpy as np
from PIL import Image

from model_core import Model, hexes, noise, paint_model, ramp, smooth, snapshot, write_glb

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "art", "choir")

PORCELAIN = hexes("26242b 4f4c56 85818a b8b3b6 dedad6 f5f2ea")
HOLLOW = hexes("08080a 131318 24242b 3a3942 545159")
INK = hexes("020204 07080c 0e1118 191f2a 2a3442 465667")
RED = (255, 44, 26)

# La stoffa: quante ossa, quanto è lunga, quanto è grossa lungo la strada (parte, raggio).
BONES = 30
LENGTH = 9.0
GIRTH = ([0, .10, .5, .8, .95, 1], [.04, .24, .34, .32, .25, .10])
RINGS, SIDES, RAGS = 40, 10, 110
# La maschera: le righe dall'alto in basso e le colonne da un orecchio all'altro.
ROWS = [0, 0.04, 0.08, 0.24, 0.44, 0.72, 0.92, 1]
COLUMNS = [-1, -.5, 0, .5, 1]
MAX_MASK, MAX_SHEATH = 72, 1500


def base_of(t):
    """Quanto è chiaro ogni punto: riparo, luce dall'alto, un po' di rumore."""
    return .16 + .62 * t["ao"] ** 1.2 + .07 * t["n"][:, 1] + .16 * (noise(t["p"] * 28, 2) - .5) + .10 * (noise(t["p"] * 90, 1) - .5)


# --- La maschera ----------------------------------------------------------------------------------
def width(v):
    """Mezza larghezza del volto a quest'altezza (0 = fronte, 1 = mento)."""
    e = (v - .44) / (.445 if v < .44 else .57)
    return np.sqrt(max(1 - e * e, 0)) * .37 * (1 - .20 * v ** 3) + .012


def bulge(u, v, nose=True):
    """Quanto il volto sporge in avanti."""
    z = .20 * (1 - u * u) ** .8 * np.sin(np.pi * np.clip(v * .92 + .05, 0, 1)) ** .7
    return z + (.055 * np.exp(-(u / .22) ** 2 - ((v - .55) / .10) ** 2) if nose else 0)


def paint_face(t):
    u, v = t["u"] - .5, t["v"]
    col = ramp(PORCELAIN, base_of(t) * .60 + .27 + .10 * smooth(.3, 0, np.abs(u)), t["rows"], t["cols"])
    crack = np.abs(noise(np.stack([u * 9 + 3.1, v * 9, v * 0], 1), 21) - .5) < .006
    col = np.where(crack[:, None], col * .45, col)
    side = np.abs(u) - .185
    col = col * (1 - .45 * np.exp(-((side / .15) ** 2 + ((v - .41) / .10) ** 2) * 1.1))[:, None]
    col = np.where(((side / .098) ** 2 + ((v - .425) / .064) ** 2 < 1)[:, None], (5, 4, 8), col)
    col = col * (1 - .35 * np.exp(-(u / .05) ** 2 - ((v - .60) / .022) ** 2))[:, None]
    return np.where(((side / .023) ** 2 + ((v - .43) / .018) ** 2 < 1)[:, None], RED, col)


def paint_hollow(t):
    """Il retro: sembra cavo, col bordo che prende luce e il fondo nero. Nel volto grande fa gli occhi e
    la bocca."""
    v = .5 - t["p"][:, 1]
    e = np.hypot(t["p"][:, 0] / .37, (v - .5) / .5)
    deep = smooth(.92, .55, e) * (.75 + .25 * smooth(.75, .2, v))
    return ramp(HOLLOW, base_of(t) * .30 + .34 - .52 * deep, t["rows"], t["cols"])


def make_mask():
    m = Model([("root", None, (0, 0, 0))], 210., 360)
    m.reach = .8
    one = lambda r, c: {"root": 1.0}
    front = [[(u * width(v), .5 - v, bulge(u, v)) for u in COLUMNS] for v in ROWS]
    back = [[(u * width(v), .5 - v, 0) for u in (-1, 1)] for v in ROWS]  # piatto: a farlo cavo è il tessuto
    m.sheet("face", front, one, settled=True)
    m.sheet("hollow", back, one, flip=True, settled=True, density=.8)
    m.finish()
    return m, dict(face=paint_face, hollow=paint_hollow), [RED]


# --- La stoffa ------------------------------------------------------------------------------------
def girth(s):
    return np.interp(s, *GIRTH)


def pull(point):
    """Quali ossa tirano questo punto: le due più vicine."""
    x = np.clip(point[2] / LENGTH * (BONES - 1), 0, BONES - 1)
    i = min(int(x), BONES - 2)
    return {"b%02d" % i: 1 - (x - i) + 1e-6, "b%02d" % (i + 1): x - i + 1e-6}


def paint_cloth(dark, red):
    def f(t):
        fibre = noise(t["p"] * np.array(red[:3]), 5)
        value = base_of(t) * .80 - dark + .34 * (fibre - .5) + .04
        return ramp(INK, value, t["rows"], t["cols"])
    return f


def make_sheath():
    m = Model([("b%02d" % i, None, (0, 0, LENGTH * i / (BONES - 1))) for i in range(BONES)], 62., 780)
    m.reach = 4.8
    rng = np.random.default_rng(3)

    def sheet(name, grid, **more):
        grid = np.array(grid, float)
        m.sheet(name, grid, lambda r, c: pull(grid[r, c]), **more)

    rows = []
    for s in np.linspace(0, 1, RINGS):
        turn = 2 * np.pi * np.arange(SIDES) / SIDES
        r = girth(s) * (1 + .10 * (rng.random(SIDES) - .5) * 2)
        rows.append(np.stack([np.cos(turn) * r, np.sin(turn) * r, np.full(SIDES, s * LENGTH)], 1))
    sheet("sheath", rows, closed=True)
    # Gli stracci: strisce sottili che pendono verso la coda. Lo shader le mostra da tutte e due le parti.
    for _ in range(RAGS):
        s = rng.uniform(.03, .97)
        a = rng.uniform(0, 2 * np.pi)
        out = np.array([np.cos(a), np.sin(a), 0])
        root = out * girth(s) * .93 + (0, 0, s * LENGTH)
        side = np.array([-np.sin(a), np.cos(a), 0]) * rng.uniform(.06, .11)
        long = rng.uniform(.22, .48)
        fall = np.array([0, 0, -1.0]) + out * .16  # quasi stesi: lì sopra scivolano le maschere
        fall /= np.linalg.norm(fall)
        middle, tip = root + out * .03 + fall * long * .5, root + fall * long
        sheet("rag", [[root - side, root + side], [middle - side * .9, middle + side * .9], [tip - side * .12, tip + side * .12]], settled=True)
    m.finish()
    return m, dict(sheath=paint_cloth(.0, (34, 34, 6)), rag=paint_cloth(.05, (50, 50, 6))), []


# --- Il forno -------------------------------------------------------------------------------------
def png_of(image):
    out = io.BytesIO()
    Image.fromarray(image).save(out, "PNG")
    return out.getvalue()


def check(name, m, image, most):
    wrong = []
    print("%s: %d triangoli (al massimo %d), tessuto usato fino a %d su %d" % (name, len(m.tris), most, m.used, m.atlas))
    if len(m.tris) > most:
        wrong.append("troppi triangoli")
    if not np.isfinite(m.pos).all():
        wrong.append("punti senza posto")
    if name == "mask":
        face = [t for t in m.tris if m.parts[m.part_of[t[0]]]["name"] == "face"]
        # Il retro è piatto: la faccia gli sta sempre davanti.
        if min(m.pos[j][2] for t in face for j in t) < -1e-6:
            wrong.append("la faccia passa dietro il suo retro")
        normal = m.normal[np.unique(face)]
        if normal[:, 2].min() < -.05:
            wrong.append("la faccia ha un pezzo girato indietro")
        if not (image[:, :, 3] == 128).any():
            wrong.append("senza occhi rossi")
    else:
        if m.amounts.sum(axis=1).min() < .999:
            wrong.append("punti senza ossa")
    return ["%s: %s" % (name, w) for w in wrong[:6]]


def main():
    preview = sys.argv[sys.argv.index("--preview") + 1] if "--preview" in sys.argv else None
    wrong, done = [], []
    for name, make, most in (("mask", make_mask, MAX_MASK), ("sheath", make_sheath, MAX_SHEATH)):
        m, painters, glows = make()
        image = paint_model(m, painters, glows)
        wrong += check(name, m, image, most)
        done.append((name, m, image))
        if preview:
            os.makedirs(preview, exist_ok=True)
            shots = [(0, 0), (40, 0), (180, 0), (0, 30)] if name == "mask" else [(90, 15), (60, 30)]
            tall, middle = (1.2, 0) if name == "mask" else (9.6, 0)
            Image.fromarray(np.hstack([snapshot(m, image, {}, a, b, 460, 460, tall, middle, glow=True) for a, b in shots])).save(os.path.join(preview, name + ".png"))
    for line in wrong:
        print("[NO]", line)
    if wrong:
        raise SystemExit("Non scrivo niente.")
    print("Controlli passati.")
    if "--check" in sys.argv or preview:
        return
    os.makedirs(OUT, exist_ok=True)
    for name, m, image in done:
        Image.fromarray(image).save(os.path.join(OUT, name + ".png"))
        write_glb(os.path.join(OUT, name + ".glb"), m, png_of(image), {}, 24, "Choir", name == "sheath")
    print("Scritto in art/choir/. Ora va importato.")


if __name__ == "__main__":
    main()
