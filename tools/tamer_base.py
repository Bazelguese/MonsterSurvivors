"""Il corpo base del domatore: chi c'è sotto l'equipaggiamento (Davide, 2026-12-28: "Fai il corpo base").

    python3 tools/tamer_base.py                     sforna modello, tessuto e ritratto in art/tamer/base/
    python3 tools/tamer_base.py --preview <file>    anche un foglio di foto da guardare
    python3 tools/tamer_base.py --check             solo i controlli

Maglia con le maniche arrotolate, avambracci e mani nudi, pantaloni, stivali semplici; viso, sciarpa, ossa
e movimenti sono quelli di sempre (tools/tamer_model.py, tamer_moves.py). Un corpo intero, chiuso da ogni
parte: ci si può mettere sopra un pezzo solo e il resto si vede.
Y in alto, guarda verso +Z, la sinistra è +X.
"""
import argparse
import io
import os
import sys

import numpy as np
from PIL import Image

import tamer_model as tm
from model_core import Model, hexes, noise, smooth, snapshot, write_glb
from tamer_model import BODY, FORE, INWARD, LEATHER, SKIN, UPPER, blend, folds, line, ring, shade, sided, tube
from tamer_moves import ARM, bones, learn_soles
from tamer_wardrobe import GLB_IMPORT, PNG_IMPORT, write_new
from wardrobe_core import snake

OUT = os.path.join(tm.OUT, "base")
MOST = 3600          # triangoli: in scena ce n'è uno solo, e un set intero arriva a più di così
SHIRT = hexes("090909 161514 262422 3a3632 534d46")
TROUSERS = hexes("090807 15120f 25201a 393229 51493c")
WRAP = hexes("1a1613 3d362e 6b6153 978b78 b8ad98")


def girdle(levels, n=12):
    """Giri attorno al corpo: quota, mezza larghezza, quanto sporge davanti, quanto dietro, quanto è squadrato."""
    a = np.arange(n) * 2 * np.pi / n + np.pi / n
    s, c = np.sin(a), np.cos(a)
    return np.array([np.stack([wide * np.sign(s) * np.abs(s) ** square, np.full(n, y), np.where(c > 0, front, back) * np.abs(c) ** square * np.sign(c)], 1)
                     for y, wide, front, back, square in levels])


def torso(m):
    # Il busto: dal collo alla cintura, con petto, scapole e vita.
    rows = girdle([(1.437, .060, .046, .072, 1), (1.412, .088, .054, .080, 1), (1.384, .140, .068, .092, .95), (1.345, .172, .088, .102, .9), (1.285, .174, .106, .108, .85),
                   (1.215, .160, .104, .104, .88), (1.120, .138, .090, .088, .92), (1.050, .141, .101, .100, .95), (1.008, .145, .106, .105, .95), (.985, .132, .093, .093, .95)])

    def weigh(r, c):
        x, y = abs(rows[r][c][0]), rows[r][c][1]
        w = dict(blend(BODY, y))
        # La spalla segue un poco il braccio, se no alzandolo si apre un buco.
        pull = .38 * float(smooth(.09, .17, x)) * float(smooth(1.18, 1.30, y))
        w = {k: v * (1 - pull) for k, v in w.items()}
        w["arm" + ("L" if rows[r][c][0] > 0 else "R")] = pull
        return w

    m.sheet("shirt", rows, weigh, True, density=1.05, paint="shirt")
    # Lo scollo: un giro di stoffa attorno al collo, aperto in tre bottoni.
    band = [ring((0, 1.446, -.010), .068, .066, 12, 15), ring((0, 1.452, -.010), .076, .074, 12, 15), ring((0, 1.418, -.008), .090, .076, 12, 15)]
    m.sheet("neckband", band, lambda r, c: {"chest": .7, "neck": .3}, True, paint="band")
    hips = girdle([(.990, .128, .088, .088, .95), (.945, .144, .100, .104, .92), (.880, .154, .104, .118, .9), (.825, .142, .094, .114, .9), (.785, .098, .066, .084, .9), (.772, .030, .030, .040, 1)])
    m.sheet("hips", hips, lambda r, c: blend([(.76, {"hips": .6, "thighL": .2, "thighR": .2}), (.90, {"hips": 1}), (.99, {"hips": .5, "spine": .5})], hips[r][c][1])
            if abs(hips[r][c][0]) < .05 else mixed_hip(hips[r][c]), True, paint="trousers")
    belt = girdle([(.992, .134, .094, .094, .94), (.990, .143, .102, .103, .94), (.948, .150, .107, .110, .93), (.946, .142, .099, .102, .93)])
    m.sheet("belt", belt, lambda r, c: {"hips": .7, "spine": .3}, True, paint="belt")
    tm.box(m, (0, .969, .108), (.024, .025, .009), {"hips": .7, "spine": .3}, "buckle", density=1.8)


def mixed_hip(p):
    side = "L" if p[0] > 0 else "R"
    return blend([(.77, {"hips": .45, "thigh" + side: .55}), (.90, {"hips": .92, "thigh" + side: .08}), (.99, {"hips": .5, "spine": .5})], p[1])


def legs(m):
    for side in "LR":
        f, flip = sided(side), side == "R"
        # Coscia, ginocchio, e i pantaloni che si gonfiano appena dove entrano nello stivale.
        rows = [ring((.070, .915, -.004), .068, .090, 10, 18), ring((.080, .835, -.002), .080, .096, 10, 18), ring((.091, .740, .004), .079, .092, 10, 18), ring((.100, .630, .008), .071, .083, 10, 18),
                ring((.105, .555, .018), .066, .078, 10, 18), ring((.107, .505, .014), .061, .072, 10, 18), ring((.108, .455, .002), .071, .079, 10, 18), ring((.110, .395, -.002), .083, .088, 10, 18), ring((.110, .350, -.002), .078, .083, 10, 18), ring((.110, .338, -.002), .056, .060, 10, 18)]
        g = np.array([f(r) for r in rows])
        w = [(.42, {"shin" + side: 1}), (.49, {"shin" + side: .55, "thigh" + side: .45}), (.56, {"thigh" + side: 1}), (.80, {"thigh" + side: 1}), (.93, {"hips": .6, "thigh" + side: .4})]
        m.sheet("leg" + side, g, lambda r, c, g=g, w=w: blend(w, g[r, c, 1]), True, flip, paint="trousers")
        boot = [ring((.110, .358, .000), .060, .064, 10, 18), ring((.110, .310, -.004), .069, .075, 10, 18), ring((.110, .240, -.010), .063, .074, 10, 18), ring((.110, .165, -.012), .054, .066, 10, 18), ring((.111, .110, -.008), .056, .068, 10, 18)]
        g = np.array([f(r) for r in boot])
        m.sheet("boot" + side, g, lambda r, c, g=g: blend([(.09, {"foot" + side: .6, "shin" + side: .4}), (.16, {"shin" + side: 1})], g[r, c, 1]), True, flip, 1.7, paint="boot")
        tm.foot(m, side)


def arms(m):
    for side in "LR":
        # La manica: dalla spalla a sopra il gomito, con due giri di stoffa arrotolata.
        up = [(-.045, {"chest": .75, "arm" + side: .25}), (.03, {"chest": .2, "arm" + side: .8}), (.07, {"arm" + side: 1}), (UPPER - .04, {"arm" + side: 1}), (UPPER + .05, {"fore" + side: 1})]
        tm.cuffed(m, "sleeve" + side, side, [(-.060, .028, .046), (-.024, .050, .068), (.018, .060, .073), (.075, .058, .068), (.145, .052, .060), (.205, .053, .060)], lambda d: blend(up, d), "sleeve", n=10)
        tm.cuffed(m, "roll" + side, side, [(.200, .050, .056), (.192, .060, .066), (.210, .063, .069), (.230, .059, .065), (.234, .063, .069), (.256, .060, .065), (.260, .042, .046)], lambda d: blend(up, d), "roll", n=10)
        # Il braccio nudo: gomito, muscolo dell'avambraccio, polso.
        tm.cuffed(m, "bare" + side, side, [(.170, .044, .048), (.225, .043, .047), (.265, .041, .045), (.305, .045, .049), (.345, .044, .049), (.400, .037, .043), (.460, .030, .037), (.505, .0265, .036), (.535, .027, .040)],
                  lambda d: blend(up + [(UPPER + FORE - .03, {"fore" + side: 1}), (UPPER + FORE + .012, {"fore" + side: .25, "hand" + side: .75})], d), "bare", 1.7, 10)
        hand(m, side)
    # Il polso destro è fasciato: morsi vecchi e nuovi.
    tm.cuffed(m, "wrap", "R", [(.418, .034, .040), (.416, .040, .046), (.450, .037, .043), (.480, .035, .042), (.508, .032, .042), (.510, .025, .034)], lambda d: {"foreR": 1}, "wrap", 1.6, 10)


def hand(m, side):
    """La mano nuda: palmo, quattro dita e pollice, ognuno per conto suo."""
    f, w, flip = sided(side), {"hand" + side: 1}, side == "R"
    at = UPPER + FORE
    palm = [(at - .012, .026, .037, 0), (at + .018, .027, .043, 0), (at + .055, .027, .050, .002), (at + .090, .024, .050, .005), (at + .108, .016, .044, .009), (at + .110, .003, .004, .009)]
    g = tube(ARM, [(tm.along(d) + INWARD * b, x, y) for d, x, y, b in palm], 8, 22.5)
    m.sheet("palm" + side, [[f(p) for p in r] for r in g], lambda r, c: w, True, flip, density=1.5, paint="palm")
    for k, z in enumerate((-.036, -.012, .012, .035)):
        long = (.070, .086, .090, .076)[k]
        root = tm.along(at + .096) + INWARD * .006 + (0, 0, z)
        path = [root + ARM * long * t + INWARD * .052 * t * t for t in (0, .42, .78, 1)]
        snake(m, "finger", [f(p) for p in path], [.0125, .0125, .0108, .006], 5, lambda q: w, "finger", density=1.4)
    way = ARM * .78 + np.array((0, 0, .58)) + INWARD * .38
    root = tm.along(at + .012) + (0, 0, .028)
    snake(m, "thumb", [f(root + way * t) for t in (0, .036, .072, .094)], [.0165, .0155, .0125, .006], 5, lambda q: w, "finger", density=1.4)


def neck(m):
    rows = [ring((0, 1.520, -.014), .050, .054, 10), ring((0, 1.470, -.014), .049, .053, 10), ring((0, 1.430, -.014), .055, .058, 10), ring((0, 1.390, -.014), .074, .062, 10)]
    m.sheet("neck", rows, lambda r, c: ({"head": .7, "neck": .3}, {"neck": 1}, {"neck": .7, "chest": .3}, {"chest": 1})[r], True, paint="neck")


# --- Il tessuto ------------------------------------------------------------------------------
def paint_shirt(t):
    x, y, z = t["p"].T
    # Pieghe tese dalle ascelle e raccolte in vita, dove entra nei pantaloni.
    gather = folds(np.stack([x, y * .35, z], 1), np.array((22, 9, 22)), 61) * smooth(1.10, .98, y)
    v = .24 + t["lit"] * .66 + folds(t["p"], np.array((7, 5, 7)), 63) * .46 + gather * .7
    v += .10 * np.exp(-((y - 1.265) / .05) ** 2) * (z > 0)
    out = shade(t, SHIRT, v, .10)
    front = z > 0
    placket = front & (y > 1.27)
    out = line(SHIRT[0], out, placket & (np.abs(np.abs(x) - .016) < .0045), .7)
    out = line(SHIRT[0], out, front & (np.abs(y - 1.268) < .005) & (np.abs(x) < .018), .7)
    for at in (1.385, 1.340, 1.295):
        out = line(tm.BRASS[2], out, front & (np.hypot(x, y - at) < .0085))
    # Le cuciture: fianchi e schiena.
    out = line(SHIRT[0], out, (np.abs(z) < .006) & (y < 1.22), .5)
    # Uno strappo ricucito sul fianco.
    along = (x + .085) * .6 + (y - 1.13) * .8
    cut = front & (np.abs((x + .085) * .8 - (y - 1.13) * .6) < .005) & (np.abs(along) < .042)
    stitch = front & (np.abs((x + .085) * .8 - (y - 1.13) * .6) < .013) & (np.abs(along) < .040) & (np.mod(along, .018) < .006)
    return line(WRAP[2], line(SHIRT[0], out, cut, .8), stitch, .7)


def paint_band(t):
    return shade(t, SHIRT, .42 + t["lit"] * .55, .1)


def paint_sleeve(t):
    crush = folds(np.stack([t["u"] * 4, t["v"] * 3.2, t["p"][:, 2] * 7], 1), np.ones(3), 67)
    return shade(t, SHIRT, .26 + t["lit"] * .68 + crush * .46, .10)


def paint_roll(t):
    v = .34 + t["lit"] * .62 + folds(np.stack([t["u"] * 9, t["v"] * 1.5, np.zeros(len(t["u"]))], 1), np.ones(3), 69) * .30
    return line(SHIRT[0], shade(t, SHIRT, v, .10), np.abs(t["v"] - .62) < .05, .6)


def flesh(t, base=.10):
    return base + t["lit"] * .74 + (noise(t["p"] * 26, 71) - .5) * .05


def paint_bare(t):
    # Muscoli e tendini accennati; tre graffi lunghi sul sinistro, un morso ad arco sul destro.
    v = flesh(t) - .16 * np.exp(-((t["v"] - .20) / .07) ** 2) * (np.abs(t["n"][:, 2]) < .6)
    out = shade(t, SKIN, v, .06)
    side = 1 if t["name"].endswith("L") else -1
    d = (t["p"] * (side, 1, 1) - tm.SHOULDER) @ ARM
    z = t["p"][:, 2]
    outer = t["n"][:, 0] * side > .1
    if side > 0:
        for k in range(3):
            slope = z + .016 - k * .018 - (d - .37) * .20
            out = line((104, 62, 50), out, outer & (np.abs(slope) < .0040) & (np.abs(d - .365 - k * .012) < .058 - k * .008), .70)
    else:
        for k in range(6):
            q = np.radians(200 + k * 28)
            out = line((118, 72, 58), out, outer & (np.hypot(z - np.cos(q) * .026, d - .355 - np.sin(q) * .020) < .0056), .7)
    return out


def paint_palm(t):
    # Le nocche, e le righe fra un dito e l'altro.
    out = shade(t, SKIN, flesh(t) - .06, .06)
    gap = (t["v"] > .62) & (np.abs(np.mod(t["p"][:, 2] / .024 + .5, 1) - .5) < .10)
    return line(SKIN[1], out, gap, .6)


def paint_finger(t):
    d = t["v"]
    v = flesh(t) - .04 + .10 * np.exp(-((d - .46) / .06) ** 2)
    out = shade(t, SKIN, v, .06)
    return line(SKIN[1], out, np.abs(d - .52) < .035, .35)


def paint_neck(t):
    y = t["p"][:, 1]
    x, z = t["p"][:, 0], t["p"][:, 2]
    v = flesh(t, .06) - .20 * smooth(1.47, 1.51, y)
    # I due tendini che scendono alla fossetta.
    v += .16 * np.exp(-((np.abs(x) - (y - 1.40) * .36 - .006) / .007) ** 2) * (z > 0)
    return shade(t, SKIN, v, .06)


def paint_trousers(t):
    x, y, z = np.abs(t["p"][:, 0]), t["p"][:, 1], t["p"][:, 2]
    long = folds(t["p"], np.array((9, 3.5, 9)), 41)
    bunch = np.exp(-((y - .39) / .06) ** 2) + .7 * np.exp(-((y - .50) / .05) ** 2) * (z < .01)
    v = .22 + t["lit"] * .62 + long * .42 + folds(t["p"], np.array((8, 20, 8)), 43) * .70 * np.clip(bunch, 0, 1)
    out = shade(t, TROUSERS, v, .10)
    if t["name"] == "hips":
        out = line(TROUSERS[0], out, (x < .005) & (y < .95), .6)
        return line(TROUSERS[0], out, (np.abs(y - .925 + (x - .09) * .7) < .0045) & (x > .060) & (x < .135) & (z > 0), .7)
    # La tasca grande, di fianco sulla coscia.
    outside = t["n"][:, 0] * np.sign(t["p"][:, 0]) > .35
    in_pocket = np.maximum(np.abs(z - .012) / .046, np.abs(y - .690) / .058)
    out = line(TROUSERS[0], out, outside & (np.abs(in_pocket - 1) < .075), .7)
    out = np.where((outside & (in_pocket < .93) & (y > .722))[:, None], shade(t, TROUSERS, v + .12, .1), out)
    out = line(TROUSERS[0], out, outside & (in_pocket < 1) & (np.abs(y - .720) < .0045), .7)
    out = line(tm.BRASS[2], out, outside & (np.hypot(z - .012, y - .734) < .0075))
    # Una toppa sul ginocchio, cucita.
    here = np.maximum(np.abs(x - .104) / .042, np.abs(y - .520) / .052)
    patch = (here < 1) & (z > .02)
    out = np.where(patch[:, None], shade(t, LEATHER, .22 + t["lit"] * .62 + long * .15, .1), out)
    edge = (np.abs(here - 1) < .07) & (z > .02)
    out = line(TROUSERS[0], out, edge, .7)
    out = line(WRAP[2], out, (np.abs(here - .84) < .06) & (z > .02) & (np.mod((x + y) * 1, .016) < .007), .55)
    # La cucitura di fianco.
    return line(TROUSERS[0], out, (np.abs(z - .004) < .0045) & (t["n"][:, 0] * np.sign(t["p"][:, 0]) > .3), .55)


def paint_boot(t):
    y, z = t["p"][:, 1], t["p"][:, 2]
    x = np.abs(t["p"][:, 0]) - .110
    out = shade(t, LEATHER, .20 + t["lit"] * .60 + folds(t["p"], np.array((9, 20, 9)), 51) * .30 * np.exp(-((y - .15) / .05) ** 2) + 0, .10)
    # I lacci, sul davanti.
    lane = (z > .02) & (y > .12) & (y < .325)
    out = line(LEATHER[0], out, lane & (np.abs(x) < .026), .75)
    rung = np.mod(y - x * .35, .034) < .0095
    return line(WRAP[1], out, lane & rung & (np.abs(x) < .021), .85)


def paint_belt(t):
    y = t["p"][:, 1]
    out = shade(t, LEATHER, .26 + t["lit"] * .60, .1)
    out = line(LEATHER[4], out, np.abs(np.abs(y - .969) - .015) < .0028, .45)
    return out


def paint_wrap(t):
    turn = np.mod(t["v"] * 3.4 + t["u"], 1)
    out = shade(t, WRAP, .30 + t["lit"] * .60 - .30 * noise(t["p"] * 30, 81) + .15 * turn, .1)
    return line(WRAP[0], out, turn < .20, .6)


def paint_face(t):
    """Il viso di sempre, con la bocca: la sciarpa la copre, ma sotto c'è."""
    # I capelli gli fanno ombra, ma non fino a sembrare lividi.
    t = dict(t, dark=.55 + .45 * t["dark"])
    out = tm.paint_face(t)
    base = np.array((0, 1.452, -.005))
    x, y, z = ((t["p"] - base) / tm.HEAD_SCALE + base).T
    ax, front = np.abs(x), z > .05
    # Il mento tutto di un tono: qualche puntino chiaro sembrava un pizzetto.
    chin = front & (ax < .034) & (y > 1.500) & (y < 1.5300)
    out[chin] = SKIN[2]
    # Dritta, gli angoli appena in giù: serio, mai un sorriso.
    parting = 1.5350 - np.maximum(ax - .012, 0) * .22
    out = line(SKIN[1], out, front & (ax < .018) & (y > parting - .0110 + ax * .2) & (y < parting + .0080 - ax * .14), .34)
    out = line(SKIN[0], out, front & (ax < .024) & (np.abs(y - parting) < .0029), .8)
    return line(SKIN[1], out, front & (ax < .012) & (np.abs(y - 1.5190) < .0026), .30)


PAINTERS = dict(shirt=paint_shirt, band=paint_band, sleeve=paint_sleeve, roll=paint_roll, bare=paint_bare, palm=paint_palm, finger=paint_finger, neck=paint_neck,
                trousers=paint_trousers, boot=paint_boot, belt=paint_belt, wrap=paint_wrap, face=paint_face)


def build(scarf=True):
    tm.LOOK, tm.MAX_TRIANGLES, tm.JAW, tm.TEMPLE = "bare", MOST, 0, .08
    m = Model(bones(), tm.DENSITY, tm.ATLAS)
    torso(m)
    legs(m)
    arms(m)
    neck(m)
    if scarf:
        tm.scarf(m)
    tm.face(m)
    tm.ears(m)
    tm.hair(m)
    m.finish()
    m.solid = None
    learn_soles(m)
    return m


def bake(name, scarf, args):
    m = build(scarf)
    clips = tm.bake_clips(m)
    bad = tm.checks(m, clips)
    if bad or args.check:
        return not bad
    kept = dict(tm.PAINTERS)
    tm.PAINTERS.update(PAINTERS)
    texture = tm.paint(m, 20 if args.quick else 72)
    tm.PAINTERS.clear()
    tm.PAINTERS.update(kept)
    if args.preview:
        stem, end = os.path.splitext(args.preview)
        tm.sheet_of(m, texture, "%s_%s%s" % (stem, name, end))
        Image.fromarray(texture[:, :, :3]).save("%s_%s_tessuto%s" % (stem, name, end))
        return True
    os.makedirs(OUT, exist_ok=True)
    data = io.BytesIO()
    Image.fromarray(texture).save(data, "PNG")
    open(os.path.join(OUT, name + ".png"), "wb").write(data.getvalue())
    write_glb(os.path.join(OUT, name + ".glb"), m, data.getvalue(), clips, tm.FPS)
    write_new("art/tamer/base/%s.glb.import" % name, GLB_IMPORT)
    write_new("art/tamer/base/%s.png.import" % name, PNG_IMPORT)
    print("Scritto art/tamer/base/%s" % name)
    return True


def main():
    args = argparse.ArgumentParser()
    args.add_argument("--preview")
    args.add_argument("--check", action="store_true")
    args.add_argument("--quick", action="store_true", help="angoli riparati alla buona: per provare le forme in fretta")
    args.add_argument("--only", choices=("base", "base_no_scarf"))
    args = args.parse_args()
    # Due: con la sciarpa, come starà nel gioco, e senza, per vedere che sotto non manca niente.
    if not all([bake(name, scarf, args) for name, scarf in (("base", True), ("base_no_scarf", False)) if args.only in (None, name)]):
        sys.exit("Un controllo non passa.")


if __name__ == "__main__":
    main()
