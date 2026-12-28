"""Il forno della Bardatura, la bestia da sella (docs/superpowers/specs/2026-12-28-bardatura-design.md).

  python3 tools/bard_model.py                        scrive art/bard/ e data/bard/ (poi va importato)
  python3 tools/bard_model.py --check                solo i controlli
  python3 tools/bard_model.py --preview <cartella>   foto veloci, senza Godot (--only=neutral,fire)

Sono modelli separati con le stesse ossa, che stanno anche da soli: lo spirito (bard_spirit.py), una bestia di luce; i
finimenti (bard_armor.py), l'armatura vuota modellata addosso a lui; e i segni (bard_signs.py), uno per elemento più il
neutro, che sono la criniera e la coda dello spirito. Spirito e finimenti hanno ognuno i suoi movimenti
(bard_moves.py). Se un controllo non passa non scrive niente.
Vuole: pip install numba scikit-image fast-simplification xatlas scipy pillow
"""
import colorsys
import io
import os
import sys
from multiprocessing import Pool

import numpy as np
from PIL import Image

import bard_armor
import bard_body as bb
import bard_moves
import bard_signs as bs
import bard_spirit
from model_core import Texels, noise, snapshot, write_glb
from tamer_wardrobe import HOME, GLB_IMPORT, PNG_IMPORT, write, write_new

ART, DATA = "art/bard", "data/bard"
MOST = 7500          # spirito, finimenti e segno insieme
BITE = .012           # di quanto una piastra può sfiorare la pelle dello spirito
SADDLE_WIDTH = .275  # mezza larghezza sotto le cosce del domatore
SOFT = {"blanket", "blanket_in", "rein", "rag"}  # tutto il resto è ferro o cuoio: un osso solo

SIGN = """[gd_resource type="Resource" script_class="BardSignData" format=3]

[ext_resource type="Script" path="res://scripts/resources/bard_sign_data.gd" id="1"]
[ext_resource type="PackedScene" path="res://%(stem)s.glb" id="2"]
[ext_resource type="Texture2D" path="res://%(stem)s.png" id="3"]
%(ext)s
[resource]
script = ExtResource("1")
title = "%(title)s"
%(element)smodel = ExtResource("2")
cloth = ExtResource("3")
light = PackedColorArray(%(light)s)
flow_speed = %(speed)s
flow_waves = %(waves)s
growth = Vector3(%(growth)s)
"""


def bake(m, painters):
    """Il tessuto: colori, e nell'alfa che cosa è luce."""
    tx = Texels(m)
    tx.occlusion(64, 200)
    img = np.zeros((m.atlas, m.atlas, 4))
    img[:, :, 3] = bb.LIT
    for k, part in enumerate(m.parts):
        rows, cols = np.where(tx.part == k)
        if len(rows) == 0:
            continue
        t = dict(p=tx.p[rows, cols], n=tx.n[rows, cols], u=tx.u[rows, cols], v=tx.v[rows, cols], ao=tx.ao[rows, cols], rows=rows, cols=cols, w=part["w"], h=part["h"], name=part["name"])
        out = painters[part["paint"]](t)
        img[rows, cols, :3] = out
        if part["paint"] in bs.LIGHTS | bs.VEILS:
            img[rows, cols, 3] = bb.VEIL if part["paint"] in bs.VEILS else bb.GLOW
        if part["paint"] in ("iron", "helm", "stone"):
            on, x = bb.cracks_of(t)
            img[rows[on], cols[on]] = np.stack([x[on] * 255, noise(t["p"][on] * 3, 52) * 255, np.full(on.sum(), 128.), np.full(on.sum(), bb.GLOW)], 1)
        if part["paint"] == "blade":
            on = bs.blade_edge(t)
            img[rows[on], cols[on]] = np.stack([(.62 + .3 * t["v"][on]) * 255, t["v"][on] * 255, np.full(on.sum(), 128.), np.full(on.sum(), bb.GLOW)], 1)
        if part["paint"] == "helm":
            on = bb.slits_of(t)
            img[rows[on], cols[on]] = (215, 128, 128, bb.GLOW)
            on = bb.eyes_of(t)
            img[rows[on], cols[on]] = (255, 128, 128, bb.EYES)
    return np.clip(np.round(img), 0, 255).astype(np.uint8)


def make(which):
    if which == "spirit":
        return bard_spirit.build()
    m = bard_armor.build() if which == "armor" else bs.build(which)
    return m, bake(m, bard_armor.PAINTERS if which == "armor" else bs.painters(which))


def lit(image, scale):
    """Come lo vedrà lo shader, senza movimento: la luce prende la scala dell'elemento."""
    out = image.copy()
    on = image[:, :, 3] < 200
    x = image[:, :, 0] / 255 * (len(scale) - 1)
    a = np.floor(x).astype(int).clip(0, len(scale) - 2)
    f = (x - a)[:, :, None]
    out[on, :3] = (scale[a] * (1 - f) + scale[a + 1] * f)[on]
    return out


def joined(*parts):
    """Più modelli in uno solo, per le foto veloci. parts = (modello, tessuto)."""
    first, side = parts[0][0], 1024
    both = object.__new__(type(first))
    both.names, both.parents, both.rest = first.names, first.parents, first.rest
    sheet = np.zeros((side * 2, side * 2, 4), np.uint8)
    pile = dict(pos=[], normal=[], uv=[], joints=[], amounts=[], tris=[])
    count = 0
    for k, (m, image) in enumerate(parts):
        x, y, n = k % 2 * side, k // 2 * side, m.atlas
        sheet[y:y + n, x:x + n] = image
        for name in ("pos", "normal", "joints", "amounts"):
            pile[name].append(getattr(m, name))
        pile["uv"].append((m.uv * n + (x, y)) / (2 * side))
        pile["tris"].append(m.tris + count)
        count += len(m.pos)
    for name, rows in pile.items():
        setattr(both, name, np.concatenate(rows))
    return both, sheet


def look(armor, spirit, sign, scale):
    """Insieme, lo spirito da solo, i finimenti da soli."""
    clips = bard_moves.clips()
    views = [(-90, 6), (-40, 12), (212, 26)]
    glow = lambda q: (q[0], lit(q[1], scale))
    rows = []
    for parts, p, k in (((glow(armor), glow(spirit), glow(sign)), "stand", 0), ((glow(armor), glow(spirit), glow(sign)), "gallop", 11), ((glow(spirit), glow(sign)), "gallop", 11), (((armor[0], lit(armor[1], np.zeros((5, 3)) + 6)),), "hollow", 0)):
        m, sheet = joined(*parts)
        rows.append(np.hstack([snapshot(m, sheet, clips[p][0][k], a, b, 620, 500, 3.1, 1.15, glow=True) for a, b in views]))
    return np.vstack(rows)


def main():
    args = {a.split("=")[0]: a.split("=")[-1] for a in sys.argv[1:]}
    preview = sys.argv[sys.argv.index("--preview") + 1] if "--preview" in sys.argv else None
    only = args["--only"].split(",") if "--only" in args else list(bs.SIGNS)
    # Quattro alla volta: ognuno fa i suoi conti da solo.
    with Pool(4) as pool:
        armor, spirit, *done = pool.map(make, ["armor", "spirit"] + only, 1)
    both = len(armor[0].tris) + len(spirit[0].tris)
    for title, (m, _image) in (("finimenti", armor), ("spirito", spirit)):
        print("%s: %d triangoli, tessuto usato fino a %d su %d" % (title, len(m.tris), m.used, m.atlas))
    signs = dict(zip(only, done))
    for name, (m, _image) in signs.items():
        print("%s: %d triangoli (in tutto %d), tessuto %d su %d" % (name, len(m.tris), len(m.tris) + both, m.used, m.atlas))
    if preview:
        os.makedirs(preview, exist_ok=True)
        for name, (m, image) in signs.items():
            Image.fromarray(look(armor, spirit, (m, image), bs.scale(name))).save(os.path.join(preview, name + ".png"))
        return
    wrong = check_armor(armor[0]) + check_spirit(*spirit) + [w for name, (m, _i) in signs.items() for w in check_sign(name, m, both)]
    clips = bard_moves.clips()
    wrong += bard_moves.trials(clips, {name: m for name, (m, _i) in signs.items()})
    for line in wrong:
        print("[NO]", line)
    if wrong:
        raise SystemExit("Non scrivo niente.")
    print("Controlli passati.")
    if "--check" in sys.argv:
        return
    save("%s/armor" % ART, *armor, clips)
    save("%s/spirit" % ART, *spirit, clips)
    for name, (m, image) in signs.items():
        stem = "%s/sign_%s" % (ART, name)
        save(stem, m, image, {})
        title, element, _scale, speed, waves = bs.SIGNS[name]
        light = ", ".join("%.4g, %.4g, %.4g, 1" % tuple(c / 255) for c in bs.scale(name))
        ext = '[ext_resource type="Resource" path="res://data/types/%s.tres" id="4"]\n' % element if element else ""
        write("%s/%s.tres" % (DATA, name), (SIGN % dict(stem=stem, ext=ext, title=title, element='element = ExtResource("4")\n' if element else "", light=light, speed=speed, waves=waves, growth="%g, %g, %g" % bs.GROWTH)).encode())
    print("Scritto in %s/ e %s/. Ora va importato." % (ART, DATA))


def save(stem, m, image, clips):
    out = io.BytesIO()
    Image.fromarray(image).save(out, "PNG")
    blank = io.BytesIO()
    Image.new("RGB", (1, 1)).save(blank, "PNG")
    write(stem + ".png", out.getvalue())
    write_new(stem + ".png.import", PNG_IMPORT)
    write_glb(os.path.join(HOME, stem + ".glb"), m, blank.getvalue(), clips, bard_moves.FPS, "Bard", True, True)
    write_new(stem + ".glb.import", GLB_IMPORT)


def points(m, *names):
    """I punti dei pezzi con questi nomi."""
    return m.pos[np.isin(m.part_of, [k for k, q in enumerate(m.parts) if q["name"] in names])]


def check_armor(m):
    wrong = []
    say = lambda good, text: None if good else wrong.append("finimenti: " + text)
    for k, part in enumerate(m.parts):
        mine = m.part_of == k
        if part["name"] not in SOFT:
            say(len({m.names[j] for j in np.unique(m.joints[mine][m.amounts[mine] > 1e-6])}) == 1, "%s non è rigido" % part["name"])
    say(abs(points(m, "hoof")[:, 1].min()) < .004, "gli zoccoli non poggiano a zero")
    say(m.pos[:, 1].min() > -.004, "qualcosa finisce sotto terra")
    x, y, z = bb.SEAT
    under = m.pos[(np.abs(m.pos[:, 2] - z) < .22) & (m.pos[:, 1] > 1.36)]
    say(np.abs(under[:, 0]).max() <= SADDLE_WIDTH, "larga %.3f sotto il domatore" % np.abs(under[:, 0]).max())
    seat = points(m, "saddle")
    middle = seat[(np.abs(seat[:, 2] - z) < .10) & (np.abs(seat[:, 0]) < .05)][:, 1].max()
    say(abs(middle - y) < .03, "la sella è alta %.3f, il domatore si siede a %.3f" % (middle, y))
    # Le piastre stanno fuori dalla pelle dello spirito: se no, insieme, la luce le bucherebbe.
    for deep, name in bard_armor.bites(m):
        if name.split("_")[0] not in SOFT | {"strap"} and deep < -BITE:
            say(False, "%s entra di %.3f nello spirito" % (name, -deep))
    # Il verso delle facce: quello che si vede da fuori non deve essere nel buio dal lato sbagliato.
    face = np.cross(m.pos[m.tris[:, 1]] - m.pos[m.tris[:, 0]], m.pos[m.tris[:, 2]] - m.pos[m.tris[:, 0]])
    back = np.einsum("ij,ij->i", face, m.normal[m.tris[:, 0]]) <= 0
    say(not back.any(), "facce e luce non vanno d'accordo: %s" % sorted({m.parts[k]["name"] for k in m.part_of[m.tris[back][:, 0]]}))
    say(np.isfinite(m.pos).all() and m.amounts.sum(axis=1).min() > .999, "punti senza posto o senza osso")
    return wrong


def check_spirit(m, image):
    wrong = []
    say = lambda good, text: None if good else wrong.append("spirito: " + text)
    say(-.03 < m.pos[:, 1].min() < .05, "gli zoccoli sono a %.3f da terra" % m.pos[:, 1].min())
    say(np.isfinite(m.pos).all() and abs(m.amounts.sum(axis=1) - 1).max() < .001, "punti senza posto o senza osso")
    # Una zampa non deve tirare la pelle dell'altra.
    for s, sign in ((1, "L"), (-1, "R")):
        legs = [m.names.index(k + sign + q) for k in "FB" for q in "abch"]
        mine = (np.isin(m.joints, legs) * m.amounts).sum(axis=1)
        say(not (mine[m.pos[:, 0] * s < -.03] > .01).any(), "una zampa muove la pelle dell'altra parte")
    say((image[:, :, 3] == bb.EYES).sum() > 40, "non ha gli occhi")
    return wrong


def check_sign(name, m, body):
    wrong = []
    say = lambda good, text: None if good else wrong.append("%s: %s" % (name, text))
    say(len(m.tris) + body <= MOST, "%d triangoli in tutto (al massimo %d)" % (len(m.tris) + body, MOST))
    used = {m.names[j] for j in np.unique(m.joints[m.amounts > 1e-6])}
    fixed = {leg + side + k for leg, side, k in (("F", "L", "b"), ("F", "R", "b"), ("F", "L", "c"), ("F", "R", "c"), ("B", "L", "c"), ("B", "R", "c"))}
    say(used <= set(bb.SIGN_BONES) | fixed, "usa ossa non sue: %s" % sorted(used - set(bb.SIGN_BONES) - fixed))
    x, y, z = bb.SEAT
    room = (np.abs(m.pos[:, 0]) < .34) & (m.pos[:, 1] > y + .30) & (m.pos[:, 2] > z - .35) & (m.pos[:, 2] < z + .35)
    say(not room.any(), "%d punti dove sta il domatore" % room.sum())
    say(m.pos[:, 1].min() > .25, "tocca terra")
    # Niente corna: sopra la testiera, davanti, non sporge niente.
    top = bb.H(0, 2.19, 1.08)
    say(not ((m.pos[:, 2] > top[2]) & (m.pos[:, 1] > top[1] + .06)).any(), "qualcosa sulla fronte sembra un corno")
    for c in bs.scale(name)[1:]:
        hue = colorsys.rgb_to_hsv(*(c / 255))
        say(not (hue[1] > .25 and .70 < hue[0] < .88), "un viola nella luce")
    r, g, b = bs.scale(name)[-1] / 255
    say(min(g, b) > .55, "gli occhi sembrano rossi")
    return wrong


if __name__ == "__main__":
    main()
