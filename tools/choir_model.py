"""Il forno del Coro, il boss fatto di maschere (docs/superpowers/specs/2026-12-27-boss-coro-design.md).

  python3 tools/choir_model.py                      scrive art/choir/ (poi va importato)
  python3 tools/choir_model.py --check              solo i controlli, non scrive
  python3 tools/choir_model.py --preview <cartella> due foto veloci, senza Godot

Due cose: la stoffa, un tubo dritto con le ossa in fila (BONES), e sei maschere (choir_faces.py), calchi
dello stesso volto con sei espressioni, che il gioco ripete quante volte vuole: ognuna con la mano che
la regge da dietro e il braccio (choir_limbs.py), che lo shader piega fino alla stoffa da cui esce. Come si dispongono e come si muovono lo decide
ChoirModel, coi numeri di data/config/choir_model.tres.
Misure a grandezza 1: nel gioco si moltiplicano.
"""
import io
import os
import sys

import numpy as np
from PIL import Image

import choir_faces
import choir_giant
import choir_limbs
from model_core import Model, hexes, noise, paint_model, ramp, snapshot, write_glb

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "art", "choir")

INK = hexes("020204 07080c 0e1118 191f2a 2a3442 465667")

# La stoffa: quante ossa, quanto è lunga, quanto è grossa lungo la strada (parte, raggio).
BONES = 30
LENGTH = 9.0
GIRTH = ([0, .10, .3, .55, .8, .93, 1], [.05, .30, .50, .52, .42, .34, .27])
RINGS, SIDES, RAGS = 46, 14, 46
# Le pieghe: quante attorno al corpo, quanto si avvitano lungo la strada, quanto sono profonde.
FOLDS, TWIST, DEPTH = 4, 1.15, .13
MAX_SHEATH = 1600


def base_of(t):
    """Quanto è chiaro ogni punto: riparo, luce dall'alto, un po' di rumore."""
    return .16 + .62 * t["ao"] ** 1.2 + .07 * t["n"][:, 1] + .16 * (noise(t["p"] * 28, 2) - .5) + .10 * (noise(t["p"] * 90, 1) - .5)


# --- La stoffa ------------------------------------------------------------------------------------
def girth(s):
    return np.interp(s, *GIRTH)


def fold(x, y, z):
    """Quanto è in cima (1) o in fondo (0) a una piega un punto del corpo: la stessa per la forma e per il colore."""
    a = np.arctan2(y, x) + TWIST * z + .5 * np.sin(z * 1.7)
    return (.5 + .5 * np.sin(a * FOLDS)) * .7 + .3 * (.5 + .5 * np.sin(a * 2 + z * 2.3))


def pull(point):
    """Quali ossa tirano questo punto: le due più vicine."""
    x = np.clip(point[2] / LENGTH * (BONES - 1), 0, BONES - 1)
    i = min(int(x), BONES - 2)
    return {"b%02d" % i: 1 - (x - i) + 1e-6, "b%02d" % (i + 1): x - i + 1e-6}


def paint_cloth(dark, seams):
    """Stoffa pesante che si avvita: scura in fondo alle pieghe, la trama, e i teli cuciti a punti larghi."""
    def f(t):
        x, y, z = t["p"].T
        q = np.stack([np.cos(np.arctan2(y, x) + TWIST * z) * 2, np.sin(np.arctan2(y, x) + TWIST * z) * 2, z * .7], 1)
        small = np.abs(np.sin(np.arctan2(y, x) * 7 + TWIST * 7 * z + 4 * noise(q + 5, 5))) ** .7
        value = base_of(t) * .45 - dark + .40 * fold(x, y, z) + .30 * small - .24 + .05 * (noise(t["p"] * np.array([26, 26, 9]), 8) - .5) + .08 * (noise(t["p"] * 70, 9) - .5)
        if seams:
            a = np.arctan2(y, x); apart = np.abs((z + .12 * np.sin(a * 2 + 1)) % 1.7 - .85)
            value = value - .16 * np.exp(-(apart / .016) ** 2) + .08 * np.exp(-((apart - .05) / .02) ** 2)
            value = np.where((apart < .036) & (np.sin(a * 30) > .72), .66, value)
        return ramp(INK, value, t["rows"], t["cols"], .7)
    return f


def make_sheath():
    m = Model([("b%02d" % i, None, (0, 0, LENGTH * i / (BONES - 1))) for i in range(BONES)], 150., 2048)
    m.reach = 4.8
    rng = np.random.default_rng(3)

    def sheet(name, grid, **more):
        grid = np.array(grid, float)
        m.sheet(name, grid, lambda r, c: pull(grid[r, c]), **more)

    rows = []
    for s in np.linspace(0, 1, RINGS):
        turn = 2 * np.pi * np.arange(SIDES) / SIDES
        r = girth(s) * (1 + DEPTH * 2 * (fold(np.cos(turn), np.sin(turn), s * LENGTH) - .5) + .05 * (rng.random(SIDES) - .5))
        rows.append(np.stack([np.cos(turn) * r, np.sin(turn) * r, np.full(SIDES, s * LENGTH)], 1))
    # In cima finisce strappata: pochi strappi, a caso, e i lembi che si piegano in dentro. Dentro è nera (shader).
    rows[-1][:, 2] += np.convolve(np.r_[(t := rng.uniform(-.16, .10, SIDES))[-1], t, t[0]], [.25, .5, .25], 'valid') - .12 * (np.arange(SIDES) % 5 == 2); rows[-1][:, :2] *= rng.uniform(.72, .92, SIDES)[:, None]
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
    return m, dict(sheath=paint_cloth(.0, True), rag=paint_cloth(.05, False)), []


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
    if m.amounts.sum(axis=1).min() < .999:
        wrong.append("punti senza ossa")
    return ["%s: %s" % (name, w) for w in wrong[:6]]


def main():
    preview = sys.argv[sys.argv.index("--preview") + 1] if "--preview" in sys.argv else None
    masks, skin = choir_faces.make_faces(), choir_faces.paint_atlas()
    limbs, flesh = choir_limbs.make()
    cells, looks = choir_giant.build()
    *robe_mesh, holds = choir_giant.shroud(looks)
    giant, robe = {"shroud": tuple(robe_mesh)}, choir_giant.paint_shroud()
    print("volto grande: %d maschere, %d triangoli di stoffa" % (len(cells), len(giant["shroud"][0]) // 3))
    m, painters, glows = make_sheath()
    image = paint_model(m, painters, glows)
    wrong = choir_faces.check_faces(masks, skin) + choir_limbs.check(limbs) + check("sheath", m, image, MAX_SHEATH)
    if preview:
        os.makedirs(preview, exist_ok=True)
        Image.fromarray(np.hstack([snapshot(m, image, {}, a, b, 460, 460, 9.6, 0) for a, b in [(90, 15), (60, 30)]])).save(os.path.join(preview, "sheath.png"))
        Image.fromarray(skin[..., :3]).save(os.path.join(preview, "masks.png"))
        Image.fromarray(flesh[..., :3]).save(os.path.join(preview, "limbs.png"))
        choir_limbs.look(os.path.join(preview, "hands.png"))
    for line in wrong:
        print("[NO]", line)
    if wrong:
        raise SystemExit("Non scrivo niente.")
    print("Controlli passati.")
    if "--check" in sys.argv or preview:
        return
    os.makedirs(OUT, exist_ok=True)
    Image.fromarray(image).save(os.path.join(OUT, "sheath.png"))
    write_glb(os.path.join(OUT, "sheath.glb"), m, png_of(image), {}, 24, "Choir", skinned=True)
    Image.fromarray(skin).save(os.path.join(OUT, "masks.png"))
    choir_faces.write(os.path.join(OUT, "masks.glb"), masks, png_of(skin))
    Image.fromarray(flesh).save(os.path.join(OUT, "limbs.png"))
    choir_faces.write(os.path.join(OUT, "limbs.glb"), limbs, png_of(flesh))
    Image.fromarray(robe).save(os.path.join(OUT, "shroud.png"))
    choir_faces.write(os.path.join(OUT, "shroud.glb"), giant, png_of(robe))
    choir_giant.write_places(os.path.join(os.path.dirname(os.path.dirname(OUT)), "data", "config", "choir_face.tres"), cells, looks, holds)
    print("Scritto in art/choir/. Ora va importato.")


if __name__ == "__main__":
    main()
