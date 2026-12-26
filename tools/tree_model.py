"""Gli alberi dei frutti in 3D, low-poly: PROVA, fuori dal gioco (chiesti da Davide il 2026-12-26,
"simili" ai frutti). Stessa regola dei frutti: alberi VERI, che si riconoscono; strano è il colore,
e qualche dettaglio. Uno per tipo, ed è l'albero di uno dei suoi frutti: chioma del colore del
tipo, frutti appesi più accesi, nella corteccia il disegno del tipo, un ramo a ricciolo.
In più gli alberi generici di tree_generic.py, coi frutti a parte.

    python3 tools/tree_model.py                       sforna modello, tessuto e foto in art/trees/
    python3 tools/tree_model.py --only palm           uno solo
    python3 tools/tree_model.py --preview <cartella>  anche un foglio di foto per ognuno
    python3 tools/tree_model.py --check               solo i controlli

La terra è a quota zero, il tronco sta nell'origine e il davanti è +Z; le radici sono un po'
sepolte. Misure in unità del gioco: il domatore è alto circa 1,8."""
import argparse
import hashlib
import io
import os
import sys

import numpy as np
from PIL import Image

from model_core import Model, edged, paint_model, rot, snapshot, write_glb
from relic_core import capped, curve, pipe
from tamer_model import EDGE
from tree_core import *
from tree_generic import GENERIC, ROOM, SHADES, in_sight

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
OUT = os.path.join(ROOT, "art", "trees")
DATA = os.path.join(ROOT, "data", "trees")
ATLAS = 1024
DENSITY = 64.0
MAX_TRIANGLES = 2400
HEIGHT = (2.8, 4.8)      # più in alto la telecamera del gioco taglia
PHOTO = 256


# --- Le ricette ------------------------------------------------------------------------------
def banana(m):
    k = "fire"
    way = trunk(m, [(0, -.12, 0), (.03, .6, .02), (-.02, 1.35, 0), (.02, 2.05, 0)], [.27, .22, .19, .14], k, 8, 9, rings=3.2, mark=1.6)
    top = way[-1]
    for a, high, long in ((-38, .70, 1.9), (42, .60, 1.8), (92, .85, 1.8), (140, .50, 1.9), (190, .80, 1.7), (238, .55, 1.95), (282, .90, 1.7), (330, 1.35, 1.35), (120, 1.50, 1.30)):
        o = out_of(np.radians(a))
        frond(m, [top - (0, .15, 0), top + o * long * .22 + (0, high * .75, 0), top + o * long * .58 + (0, high * .82, 0), top + o * long * .88 + (0, high * .25, 0), top + o * long + (0, -high * .35, 0)], .40, k, 9, .22, .30, swell=.55, tip=.10, paint="_broad", base=.12)
    # Una foglia secca che pende lungo il fusto.
    o = out_of(2.3)
    frond(m, [top - (0, .2, 0), top + o * .34 + (0, -.10, 0), top + o * .46 + (0, -.70, 0), top + o * .38 + (0, -1.25, 0)], .20, k, 6, .3, .5, paint="_broad")
    # Il casco: tre file di banane che guardano in su, e sotto il fiore.
    stalk = curve([top + (0, .1, 0), top + (.02, .30, .36), top + (.03, .02, .66), top + (.03, -.78, .70)], 7)
    put(m, "stalk", capped(pipe(stalk, np.linspace(.05, .035, 7), 5)), "husk")
    for row in range(3):
        c = stalk[4] + (0, .06 - row * .25, .0)
        for a in ring(7 - row, row * 27):
            o = out_of(a)
            put(m, "banana", pipe([c + o * .03, c + o * .20 + (0, -.05, 0), c + o * .32 + (0, .08, 0), c + o * .32 + (0, .26, 0)], [.030, .066, .062, .014], 4, 45), k + "_fruit", mark=0, tone=.14, density=1.2)
    hung(m, stalk[-1], .34, DROP, k, .0, 6, tone=-.22)
    curl(m, way[5] + (-.14, -.05, .10), .22, .17, .048, "husk", -1)


def apple(m):
    k = "water"
    way = trunk(m, [(0, -.15, 0), (.05, .45, .02), (-.06, .95, 0), (.04, 1.5, .02)], [.34, .22, .20, .20], k, 8, 8, mark=1.2, band=(.34, .66), spare=0)
    roots(m, k, 5, .62, .12, 20, 3)
    fork = way[-1] - (0, .12, 0)
    for to in ((-.75, 2.25, .15), (.78, 2.35, -.05), (.05, 2.6, -.35), (.12, 2.2, .62)):
        to = np.array(to)
        bough(m, [fork - (0, .1, 0), fork * .5 + to * .5 + (0, -.05, 0), to], .13, .06, k)
    for j, (at, size) in enumerate((((-.82, 2.42, .10), (.72, .58, .68)), ((.84, 2.50, -.08), (.74, .60, .70)), ((.02, 2.42, .66), (.70, .54, .60)), ((.0, 2.50, -.68), (.72, .56, .60)), ((.03, 3.02, .0), (.86, .66, .80)))):
        clump(m, at, size, k, 11 + j, leaves=10)
    for at in ((-.92, 2.12, .56), (-.30, 2.08, 1.02), (.42, 2.10, 1.02), (1.05, 2.18, .42), (1.18, 2.22, -.34), (-1.22, 2.14, -.20), (-.35, 2.12, -1.02), (.52, 2.14, -.98)):
        hung(m, at, .30, ROUND, k, .10)
    curl(m, way[4] + (.14, .02, .08), .16, .17, .050, "husk")


def fig(m):
    k = "earth"
    # Tre tronchi che si attorcigliano dalla stessa ceppaia: basso e largo.
    trunk(m, [(0, -.15, 0), (-.10, .35, .05), (-.42, .85, .0), (-.62, 1.45, .12)], [.34, .24, .19, .13], k, 7, 8)
    trunk(m, [(.05, -.15, -.02), (.18, .35, -.08), (.40, .80, .02), (.80, 1.25, -.05)], [.30, .22, .17, .12], k, 7, 8, shift=.4)
    trunk(m, [(0, -.1, .02), (.02, .5, -.10), (-.02, 1.0, -.35), (.10, 1.6, -.42)], [.26, .20, .16, .12], k, 6, 7, shift=.7)
    roots(m, k, 6, .80, .13, 0, 5)
    bough(m, [(-.40, .85, 0), (-.80, 1.10, .25), (-1.15, 1.35, .30)], .10, .05, k)
    bough(m, [(.42, .82, .02), (.55, 1.15, .40), (.40, 1.45, .75)], .10, .05, k)
    for j, (at, size) in enumerate((((-1.12, 1.58, .22), (.66, .42, .62)), ((-.48, 1.95, -.05), (.74, .48, .70)), ((.98, 1.50, -.12), (.72, .44, .68)), ((.34, 1.68, .72), (.68, .42, .58)), ((.10, 1.86, -.72), (.76, .46, .62)), ((.30, 2.34, -.04), (.76, .52, .68)))):
        clump(m, at, size, k, 31 + j, leaves=8, long=.44, hang=.6, leaf=.32, slim=.42)
    for at in ((-1.22, 1.30, .70), (-.74, 1.34, .66), (.12, 1.36, 1.08), (.62, 1.34, 1.04), (1.26, 1.22, .36), (1.38, 1.20, -.36), (-1.40, 1.28, -.18), (-.20, 1.46, -1.10), (.50, 1.48, -1.05)):
        hung(m, at, .30, DROP, k, .06)
    curl(m, (-.38, .60, .20), .14, .17, .050, "husk", -1)


def cherry(m):
    k = "nature"
    way = trunk(m, [(0, -.15, 0), (-.08, .5, 0), (.06, 1.05, .03), (.0, 1.6, 0)], [.32, .21, .18, .15], k, 7, 8)
    roots(m, k, 5, .60, .11, 50, 7)
    # Rami larghi, a piani: ogni piano è una nuvola piatta.
    plan = (((-1.15, 2.05, .18), (.78, .34, .62)), ((1.18, 2.30, .05), (.80, .34, .64)), ((.20, 2.12, .98), (.74, .32, .58)), ((-.15, 2.36, -.98), (.80, .34, .58)), ((-.42, 2.92, .10), (.82, .36, .70)), ((.50, 3.22, -.10), (.66, .34, .58)))
    for j, (at, size) in enumerate(plan):
        at = np.array(at)
        low = way[5 if j < 4 else 7]
        bough(m, [low, low * .45 + at * .55 + (0, -.10, 0), at], .11 if j < 4 else .13, .045, k)
        clump(m, at, size, k, 51 + j, 9, 6, leaves=9, long=.28, leaf=.17)
    for at in ((-1.42, 1.90, .60), (-.12, 1.98, 1.42), (.56, 1.98, 1.40), (1.42, 2.14, .52), (-.50, 2.20, -1.42), (.45, 2.22, -1.38), (-1.60, 1.90, -.10)):
        for s in (-1, 1):
            end = np.array(at) + (s * .11, -.26 - .03 * s, .02 * s)
            put(m, "stalk", capped(pipe([at, at + (end - at) * .5 + (s * .02, .02, 0), end], [.014, .013, .016], 3)), "husk")
            hung(m, end, .23, ROUND, k, .0, 6, tone=.20)
    curl(m, way[3] + (-.13, 0, .08), .15, .16, .046, "husk", -1)


def carambola(m):
    k = "air"
    way = trunk(m, [(0, -.15, 0), (.10, .55, .03), (-.06, 1.25, .0), (.05, 2.05, 0), (.0, 2.7, 0)], [.30, .20, .17, .14, .09], k, 7, 10, band=(.18, .52), spare=0)
    roots(m, k, 5, .55, .11, 10, 9)
    top = way[-1]
    for j, (at, size) in enumerate((((0, 3.05, 0), (.62, .42, .60)), ((-.52, 2.72, .15), (.50, .36, .48)), ((.52, 2.78, -.08), (.50, .36, .48)), ((.05, 2.68, .52), (.48, .34, .44)), ((-.02, 2.72, -.52), (.50, .34, .44)))):
        clump(m, at, size, k, 71 + j, 8, 5, leaves=6, leaf=.17)
    # I rami piangono: tralci che scendono tutto attorno.
    rng = np.random.default_rng(4)
    for j, a in enumerate(ring(15, 5)):
        o, r, low = out_of(a), rng.uniform(.95, 1.25), rng.uniform(.55, 1.25)
        frond(m, [top + o * .30 + (0, .25, 0), top + o * r * .78 + (0, .22, 0), top + o * r + (0, -.45, 0), o * r * 1.04 + (0, low, 0)], .19, k, 8, .50, .25, up=o + (0, .35, 0), swell=.5, tip=.05)
    for j, a in enumerate(ring(7, 22)):
        o = out_of(a)
        hung(m, o * 1.16 + (0, 2.0 - .28 * (j % 3), 0), .34, STAR, k, .10, 10, .36, hard=True, tone=.14)
    curl(m, way[3] + (.13, 0, .08), .15, .17, .046, "husk")


def cacao(m):
    k = "lightning"
    way = trunk(m, [(0, -.15, 0), (-.05, .6, .02), (.07, 1.3, 0), (.0, 2.1, 0)], [.28, .20, .18, .15], k, 7, 9)
    roots(m, k, 5, .52, .10, 30, 11)
    # Foglie grandi e lunghe che pendono dai rami, a ventaglio.
    fork = way[-1] - (0, .10, 0)
    for j, (at, size) in enumerate((((-.78, 2.42, .22), (.62, .46, .58)), ((.80, 2.36, .16), (.62, .46, .58)), ((.02, 2.38, -.80), (.64, .46, .58)), ((.05, 2.88, -.02), (.72, .56, .70)))):
        at = np.array(at)
        bough(m, [fork - (0, .1, 0), fork * .5 + at * .5 + (0, .02, 0), at], .11, .05, k)
        clump(m, at, size, k, 91 + j, 8, 6, leaves=0, leaf=.38, slim=.24)
        for a in ring(6, j * 31):
            o = out_of(a)
            base = at + o * size * .62 + (0, .10, 0)
            frond(m, [base, base + o * .30 + (0, .06, 0), base + o * .46 + (0, -.26, 0), base + o * .50 + (0, -.62, 0)], .17, k, 5, 0, .30, swell=.6, tip=.04, paint="_broad", base=.3)
    # Le cabosse crescono sul tronco: è così davvero.
    for y, a in ((.58, 25), (.92, 130), (.98, 262), (1.12, 68), (1.36, 190), (1.50, 350), (.72, 305)):
        o = out_of(np.radians(a))
        c = np.array([np.interp(y, way[:, 1], way[:, 0]), y, np.interp(y, way[:, 1], way[:, 2])]) + o * .16
        put(m, "stalk", capped(pipe([c - o * .04, c + o * .06], [.035, .026], 4)), "husk")
        hung(m, c + o * .08, .36, POD, k, .0, 10, .80, rot(x=0) @ lean_out(o, 24), hard=True)
    curl(m, way[-3] + (.13, .10, .08), .12, .16, .048, "husk")


def lean_out(o, degrees):
    """Inclina un frutto in fuori, dalla parte o."""
    a = np.radians(degrees)
    side = np.cross(o, (0, 1, 0))
    return np.outer(side, side) + np.outer(np.array([0, 1, 0]) * np.cos(a) - o * np.sin(a), (0, 1, 0)) + np.outer(o * np.cos(a) + np.array([0, 1, 0]) * np.sin(a), o)


def palm(m):
    k = "metal"
    way = trunk(m, [(-.05, -.15, 0), (.12, .7, .0), (.42, 1.7, .02), (.62, 2.7, .0), (.58, 3.45, 0)], [.32, .19, .16, .14, .16], k, 8, 13, rings=4.2, mark=1.9)
    roots(m, k, 7, .36, .09, 0, 13)
    top = way[-1] + (0, .02, 0)
    for j, a in enumerate(ring(11, 12)):
        o = out_of(a)
        high, long = (.62, 1.75) if j % 2 else (.26, 1.65)
        frond(m, [top, top + o * long * .32 + (0, high, 0), top + o * long * .70 + (0, high * .70, 0), top + o * long * .96 + (0, -.18 + high * .2, 0), top + o * long * 1.04 + (0, -.68, 0)], .30, k, 11, .50, .55, swell=.65, base=.2)
    for a in (40, 160, 280):
        o = out_of(np.radians(a))
        frond(m, [top, top + o * .16 + (0, .55, 0), top + o * .42 + (0, 1.0, 0), top + o * .78 + (0, 1.05, 0)], .20, k, 9, .50, .55, swell=.6)
    for j, a in enumerate(ring(6, 35)):
        o = out_of(a)
        hung(m, top + o * .31 + (0, -.05 - .16 * (j % 2), 0), .46, ROUND, k, .0, 8, tone=.22)
    curl(m, way[7] + (-.10, 0, .10), .16, .17, .046, "husk", -1)


def peach(m):
    k = "corruption"
    # Il pesco: rami aperti a coppa, storti; in mezzo si vede il legno.
    way = trunk(m, [(0, -.15, 0), (.14, .35, .0), (-.10, .80, .04), (.06, 1.20, 0)], [.36, .25, .22, .20], k, 8, 8, mark=1.4)
    roots(m, k, 6, .72, .12, 15, 15)
    fork = way[-1] - (0, .10, 0)
    plan = (((-1.10, 2.30, .25), (.62, .46, .56)), ((1.12, 2.15, .30), (.64, .46, .56)), ((.25, 2.45, -1.00), (.66, .46, .56)), ((.10, 2.02, 1.12), (.62, .42, .50)), ((-.62, 2.95, -.35), (.60, .44, .54)), ((.66, 2.92, -.25), (.60, .44, .54)))
    for j, (at, size) in enumerate(plan):
        at = np.array(at)
        knee = fork * .55 + at * .45 + (.12 * (-1) ** j, -.22, .10 * (-1) ** (j // 2))
        bough(m, [fork - (0, .12, 0), knee, at], .13, .05, k, count=6)
        clump(m, at, size, k, 111 + j, 8, 6, leaves=10, long=.34, hang=.7, leaf=.24, slim=.25)
    for at in ((-1.40, 2.02, .62), (-.92, 2.02, .70), (-.18, 1.80, 1.52), (.42, 1.80, 1.50), (1.20, 1.90, .82), (1.55, 1.92, .15), (.0, 2.18, -1.38), (.62, 2.20, -1.36)):
        hung(m, at, .31, ROUND, k, .08, lean=None, tone=.14)
    curl(m, way[4] + (.17, 0, .10), .15, .17, .050, "husk")


# Nome del file: (tipo, che albero è, ricetta, da che parte si fotografa).
TREES = {
    "banana": ("fire", "Banano", banana, 20),
    "apple": ("water", "Melo", apple, 20),
    "fig": ("earth", "Fico", fig, 15),
    "cherry": ("nature", "Ciliegio", cherry, 20),
    "carambola": ("air", "Carambolo", carambola, 20),
    "cacao": ("lightning", "Cacao", cacao, 20),
    "palm": ("metal", "Palma da cocco", palm, 10),
    "peach": ("corruption", "Pesco", peach, 20),
}


# --- Controlli e file ------------------------------------------------------------------------
def write_data(name, m):
    """Il file dell'albero generico: modello, punti dei frutti e tipi che può dare."""
    title, _recipe, _turn, _tall, kinds, (least, most) = GENERIC[name]
    out = ['[gd_resource type="Resource" script_class="TreeData" format=3]', "",
           '[ext_resource type="Script" path="res://scripts/resources/tree_data.gd" id="1"]',
           '[ext_resource type="Script" path="res://scripts/resources/type_data.gd" id="2"]',
           '[ext_resource type="PackedScene" path="res://art/trees/%s.glb" id="3"]' % name,
           '[ext_resource type="Texture2D" path="res://art/trees/%s_cloth.png" id="4"]' % name]
    out += ['[ext_resource type="Resource" path="res://data/types/%s.tres" id="%d"]' % (k, 5 + j) for j, k in enumerate(kinds)]
    out += ["", "[resource]", 'script = ExtResource("1")', 'display_name = "%s"' % title, 'model = ExtResource("3")', 'cloth = ExtResource("4")',
            "spots = PackedVector3Array(%s)" % ", ".join("%.3f" % x for p in m.spots for x in p),
            'types = Array[ExtResource("2")]([%s])' % ", ".join('ExtResource("%d")' % (5 + j) for j in range(len(kinds))),
            "fruits_least = %d" % least, "fruits_most = %d" % most, ""]
    os.makedirs(DATA, exist_ok=True)
    with open(os.path.join(DATA, name + ".tres"), "w") as f:
        f.write("\n".join(out))


def checks(name, m):
    bad = []
    say = lambda ok, text: (print(("[ok] " if ok else "[NO] ") + "%s: %s" % (name, text)), None if ok else bad.append(text))
    say(len(m.tris) <= MAX_TRIANGLES, "triangoli: %d (al massimo %d)" % (len(m.tris), MAX_TRIANGLES))
    inside = sorted({q["name"] for k, q in enumerate(m.parts) if q["closed"] and not q["settled"] and m.volume(k) < -1e-7})
    say(not inside, "le facce guardano in fuori %s" % ", ".join(inside))
    p = m.pos[m.tris]
    say(np.linalg.norm(np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]), axis=1).min() > 1e-8, "nessun triangolo vuoto")
    say(m.uv.min() >= 0 and m.uv.max() <= 1, "tessuto dentro il foglio (usate %d righe su %d)" % (m.used, m.atlas))
    high = m.pos[:, 1].max()
    room = GENERIC[name][3] if name in GENERIC else HEIGHT
    say(room[0] <= high <= room[1], "alto %.2f (fra %.1f e %.1f)" % ((high,) + room))
    say(m.pos[:, 1].min() < -.03, "piantato in terra (%.2f sotto)" % -m.pos[:, 1].min())
    # Un frutto appeso nel vuoto si vede: il suo picciolo deve toccare chioma, ramo o tronco.
    solid = np.concatenate([m.pos[m.tris[m.part_of[m.tris[:, 0]] == k]].mean(1) for k, q in enumerate(m.parts) if q["name"] in ("clump", "bough", "trunk", "frond", "stalk", "blade")])
    loose = [q["name"] for k, q in enumerate(m.parts) if q["name"] == "fruit" and np.linalg.norm(solid - m.pos[m.part_of == k][m.pos[m.part_of == k][:, 1].argmax()], axis=1).min() > .30]
    say(not loose, "nessun frutto nel vuoto (%d)" % len(loose))
    if name in GENERIC:
        spots, most = np.array(m.spots), GENERIC[name][5][1]
        say(len(spots) >= most + 2, "posti per i frutti: %d (al massimo %d frutti)" % (len(spots), most))
        away = [np.linalg.norm(solid - p, axis=1).min() for p in spots]
        say(max(away) < .32, "ogni posto tocca chioma o rami (il più lontano %.2f)" % max(away))
        near = min(np.linalg.norm(a - b) for k, a in enumerate(spots) for b in spots[:k])
        say(near > ROOM - .06, "i frutti non si toccano (i più vicini a %.2f)" % near)
        say(all(in_sight(m, p) for p in spots), "ogni frutto si vede dalla telecamera del gioco, dal suo lato")
        say(spots[:, 1].min() > .65, "nessun frutto per terra (il più basso a %.2f)" % spots[:, 1].min())
    return bad


def make(name, args):
    kind, recipe, turn = (None, *GENERIC[name][1:3]) if name in GENERIC else (TREES[name][0], *TREES[name][2:])
    m = Model([("root", None, (0, 0, 0))], DENSITY, ATLAS)
    m.reach = 2.9
    m.spots, m.clumps = [], []
    recipe(m)
    m.finish()
    bad = checks(name, m)
    if args.check:
        return not bad
    texture = paint_model(m, painters(SHADES), GLOW[kind] if kind else [])
    high = m.pos[:, 1].max()
    tall = max(high, np.hypot(m.pos[:, 0], m.pos[:, 2]).max() * 2) * 1.12
    if args.preview:
        os.makedirs(args.preview, exist_ok=True)
        tiles = [snapshot(m, texture, {}, a, tilt, 480, 480, tall, high / 2, glow=True) for a, tilt in ((turn, 12), (turn + 120, 12), (turn, 45), (turn + 180, 45))]
        Image.fromarray(np.concatenate(tiles, 1)).save(os.path.join(args.preview, name + ".png"))
    if bad:
        return False
    os.makedirs(OUT, exist_ok=True)
    big, empty = 3, (255, 0, 255)
    img = snapshot(m, texture, {}, turn, 12, PHOTO * big, PHOTO * big, tall, high / 2, back=empty, glow=True)
    Image.fromarray(edged(img, np.any(img != np.array(empty, np.uint8), 2), PHOTO, EDGE), "RGBA").save(os.path.join(OUT, name + "_photo.png"))
    data = io.BytesIO()
    Image.fromarray(texture).save(data, "PNG")
    with open(os.path.join(OUT, name + "_cloth.png"), "wb") as f:
        f.write(data.getvalue())
    path = os.path.join(OUT, name + ".glb")
    write_glb(path, m, data.getvalue(), {}, 1, name.capitalize())
    if name in GENERIC:
        write_data(name, m)
    print("Scritti art/trees/%s, impronta %s" % (name, hashlib.sha256(open(path, "rb").read()).hexdigest()[:12]))
    return True


if __name__ == "__main__":
    args = argparse.ArgumentParser()
    args.add_argument("--only", choices=[*TREES, *GENERIC])
    args.add_argument("--preview")
    args.add_argument("--check", action="store_true")
    args = args.parse_args()
    if not all([make(name, args) for name in ([args.only] if args.only else [*TREES, *GENERIC])]):
        sys.exit("Un controllo non passa: quello non è stato scritto.")
