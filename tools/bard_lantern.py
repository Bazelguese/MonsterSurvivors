"""La lanterna del domatore (docs/superpowers/specs/2026-12-28-lanterna-design.md): il ferro della Bardatura quando lei
non c'è. Scendendo, qualche piastra gli vola in mano e si chiude attorno alla fiamma di chi l'ha portato.

  python3 tools/bard_lantern.py                      scrive art/bard/lantern.* (poi va importato)
  python3 tools/bard_lantern.py --check              solo i controlli
  python3 tools/bard_lantern.py --preview <file>     foto veloce, senza Godot

È scolpita grande (alta circa 1) perché ferro, chiodi e crepe abbiano la grana della bestia; la rimpicciolisce il gioco
(size in data/config/lantern.tres). Pende da zero in giù: zero è la mano. Ogni piastra sta su un osso suo (plate0, plate1,
...), nell'ordine in cui si chiudono: il gioco le fa comparire una per una. La fiamma è luce, il colore lo mette lo
shader bard_model col segno del tipo: un elemento nuovo non chiede niente qui.
"""
import sys

import numpy as np
from PIL import Image

import bard_body as bb
import bard_model
from bard_body import V, plate, tube, unit
from model_core import Model, snapshot

LOW, HIGH = -1.06, -.40          # dove comincia e finisce la gabbia
SIDES = 3
MOST = 750
MIDDLE = V(0, (LOW + HIGH) / 2, 0)


def turn(a, r, y):
    return V(np.sin(a) * r, y, np.cos(a) * r)


def names():
    return ["base"] + ["rod%d" % k for k in range(SIDES)] + ["shield%d" % k for k in range(SIDES)] + ["roof%d" % k for k in range(6)] + ["ring"]


def bones():
    where = {"base": V(0, LOW, 0), "ring": V(0, -.10, 0)}
    for k in range(SIDES):
        where["rod%d" % k] = turn(np.pi / 3 + k * 2 * np.pi / 3, .22, MIDDLE[1])
        where["shield%d" % k] = turn(k * 2 * np.pi / 3, .25, MIDDLE[1])
    for k in range(6):
        where["roof%d" % k] = turn(k * np.pi / 3, .17, HIGH + .09)
    return [("root", None, (0, 0, 0)), ("flame", "root", tuple(V(0, LOW + .10, 0)))] + [("plate%d" % k, "root", tuple(where[n])) for k, n in enumerate(names())]


def slab(m, name, bone, rows, thick, **more):
    """Una piastra curva: rows[riga] = (y, raggio, mezza larghezza in gradi), attorno all'asse; at = verso di mezzo."""
    at, cols = more.pop("at"), more.pop("cols", 5)
    out = np.array([[turn(at + np.radians(w) * q, r + .035 * (1 - abs(q)), y) for q in np.linspace(-1, 1, cols)] for y, r, w in rows])
    way = np.array([[turn(at + np.radians(w) * q, 1, 0) for q in np.linspace(-1, 1, cols)] for _y, _r, w in rows])
    plate(m, name, out, out - way * thick, bone, density=1.2, **more)


def build(density=150.0, atlas=512):
    m = Model(bones(), density, atlas)
    m.reach = 1.0
    bone = {n: "plate%d" % k for k, n in enumerate(names())}
    # Il fondo: un piattello rovesciato con la punta.
    ring = np.linspace(0, 2 * np.pi, 7)[:-1] + np.pi / 6
    rows = [[turn(a, r, y) for a in ring] for y, r in ((LOW + .06, .02), (LOW + .05, .25), (LOW - .03, .27), (LOW - .09, .13), (LOW - .19, .012))]
    m.sheet("dish", rows, lambda r, c: {bone["base"]: 1.0}, True, False, paint="lame", hard=True)
    for k in range(SIDES):
        a = np.pi / 3 + k * 2 * np.pi / 3
        tube(m, "rod", [turn(a, .235, LOW + .02), turn(a, .285, MIDDLE[1]), turn(a, .215, HIGH + .02)], .021, bone["rod%d" % k], 4, 1.0, (1, .1, .1), "lame", hard=True)
        # Lo scudo: la testiera in piccolo, larga in alto e a punta in basso.
        a = k * 2 * np.pi / 3
        slab(m, "peytral", bone["shield%d" % k], ((HIGH + .03, .215, 29), (HIGH - .13, .265, 31), (HIGH - .34, .265, 21), (LOW + .02, .235, 3)), .026, at=a)
    for k in range(6):
        # Il tetto: sei lame che si coprono, l'orlo in fuori.
        low = .030 * (k % 2)
        slab(m, "roof", bone["roof%d" % k], ((HIGH + .25, .05 + low * .4, 33), (HIGH + .12, .16 + low, 33), (HIGH - .02, .335 + low, 31)), .022, at=k * np.pi / 3, cols=3)
    tube(m, "stem", [(0, HIGH + .20, 0), (0, HIGH + .29, 0), (0, HIGH + .32, 0)], (.075, .055, .03), bone["ring"], 6, 1.0, (1, 0, 0), "lame", hard=True)
    a = np.linspace(-np.pi / 2, np.pi * 1.5, 9)
    tube(m, "ring", np.stack([np.cos(a) * .115, np.sin(a) * .115 - .0, a * 0], 1) + (0, .035, 0), .020, bone["ring"], 4, 1.0, (0, 0, 1), "lame", hard=True)
    # La fiamma: il cuore, e tre lingue che in punta si sfaldano.
    foot = LOW + .07
    tube(m, "soul", [(0, foot, 0), (0, foot + .10, 0), (.01, foot + .24, .01), (-.01, foot + .40, 0)], (.09, .155, .125, .02), "flame", 6, 1.0, paint="ember", hard=True)
    for k in range(3):
        a = k * 2 * np.pi / 3 + .5
        path = [turn(a, .06, foot + .04), turn(a + .2, .135, foot + .18), turn(a + .7, .10, foot + .36), turn(a + 1.3, .03, foot + .56)]
        tube(m, "flame", path, (.05, .075, .05, .004), "flame", 4, .6, turn(a + 1.5, 1, 0), "flame", hard=True)
    m.finish()
    return m


def paint_lame(t):
    """Il ferro delle parti piccole: come le piastre ma senza le crepe di luce."""
    return bb.paint_iron(t)


def slit(t):
    """Al posto delle crepe della bestia: una fessura nel mezzo di ogni scudo, da cui esce la luce."""
    off, v = np.abs(t["u"] - .5) * t["w"], t["v"]
    wide = .022 * np.sin(np.clip((v - .16) / .60, 0, 1) * np.pi) ** .6
    return (off < wide) & (t["name"] == "peytral"), .95 - .3 * off / np.maximum(wide, 1e-6)


def painters():
    return {**bard_model.bs.painters("neutral"), **bard_model.bard_armor.PAINTERS, "lame": paint_lame}


def check(m):
    wrong = []
    say = lambda good, text: None if good else wrong.append(text)
    say(len(m.tris) <= MOST, "%d triangoli, al massimo %d" % (len(m.tris), MOST))
    for k, n in enumerate(names()):
        say((m.joints[m.amounts > .5] == m.names.index("plate%d" % k)).any(), "%s non ha un pezzo" % n)
    flame = np.isin(m.part_of, [k for k, q in enumerate(m.parts) if q["name"] in ("soul", "flame")])
    say(np.hypot(m.pos[flame][:, 0], m.pos[flame][:, 2]).max() < .235, "la fiamma esce dalla gabbia")
    say(m.pos[flame][:, 1].max() < HIGH + .12, "la fiamma buca il tetto")
    return wrong


def main():
    m = build()
    bb.cracks_of = slit
    image = bard_model.bake(m, painters())
    print("lanterna: %d triangoli, tessuto usato fino a %d su %d" % (len(m.tris), m.used, m.atlas))
    if "--preview" in sys.argv:
        pose = {n: (np.eye(3), np.zeros(3)) for n in m.names}
        shown = [snapshot(m, bard_model.lit(image, bard_model.bs.scale(n)), pose, yaw, 14, 380, 560, 1.7, -.55, glow=True) for n, yaw in (("neutral", 0), ("fire", 35), ("water", 70), ("nature", 180))]
        Image.fromarray(np.concatenate(shown, 1).astype(np.uint8)).save(sys.argv[sys.argv.index("--preview") + 1])
        return
    wrong = check(m)
    for line in wrong:
        print("[NO]", line)
    if wrong:
        raise SystemExit("Non scrivo niente.")
    print("Controlli passati.")
    if "--check" not in sys.argv:
        bard_model.save("%s/lantern" % bard_model.ART, m, image, {})


if __name__ == "__main__":
    main()
