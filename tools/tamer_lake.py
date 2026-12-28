#!/usr/bin/env python3
"""Il movimento del domatore sul lago delle domande: guarda la sciarpa che si stacca dal ramo, la segue
mentre gli gira attorno, se la stringe al collo con la mano sinistra e ci affonda il mento.

    python3 tools/tamer_lake.py            # controlla e scrive art/tamer/lake_moves.glb
    python3 tools/tamer_lake.py --preview foto.png

È un file a parte, coi soli movimenti: glielo insegna LakeStage (TamerModel.learn), così i modelli della
partita restano quelli. I tempi sono gli stessi della sciarpa (LakeConfig, "Il volo e il giro"): il volo
finisce a FLIGHT, i giri a WOUND, lo strattone è a TUG. Chi li cambia qui li cambia anche lì.
"""
import argparse
import io
import os

import numpy as np
from PIL import Image

import tamer_model as tm
import tamer_moves as mv
from model_core import snapshot, write_glb

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art", "tamer", "lake_moves.glb")
FLIGHT, WOUND, TUG = 2.2, 5.0, 5.35
SECONDS = 8.6


def scarf(t):
    s = t * SECONDS
    b = mv.idle_body(0)
    key = lambda *keys: mv.curve(s, [(0, 0), *keys, (SECONDS, 0)])
    # Alza gli occhi al ramo, che è alto davanti a lui e un po' a destra.
    up = key((.15, 0), (.95, 1), (1.45, 1), (2.3, 0))
    # La segue mentre gli scende accanto, a sinistra; poi lascia fare, a mento alto.
    aside = key((1.35, 0), (2.25, 1), (2.6, 1), (3.3, 0))
    still = key((2.4, 0), (3.2, 1), (4.5, 1), (5.2, 0))
    # Il respiro che si riempie mentre la stoffa gli gira attorno, e che esce dopo lo strattone.
    breath = key((2.3, 0), (4.6, 1), (5.2, 1), (6.3, -.5), (7.6, 0))
    # La mano sinistra: sale al petto, prende la stoffa, tira, resta lì, scende.
    hand = key((3.9, 0), (4.95, 1), (7.0, 1), (8.2, 0))
    pull = key((TUG - .22, 0), (TUG, 1), (TUG + .35, .55), (6.9, .45), (7.5, 0))
    jolt = key((TUG - .10, 0), (TUG + .05, 1), (TUG + .5, 0))
    # Affonda il mento, e solo alla fine rialza lo sguardo.
    sink = key((TUG + .05, 0), (6.35, 1), (7.0, 1), (8.3, 0))
    b = b.plus(hips=(.006 * hand, .006 * breath - .006 * sink, -.008 * up), hips_turn=(-1.5 * up, 3 * aside - 2 * jolt, 0),
               spine=(-2 * up + 2 * sink, 4 * aside, 0), chest=(-3.5 * up - 4 * breath + 3 * sink + 2 * jolt, 5 * aside + 3 * hand - 4 * jolt, 1.5 * hand),
               neck=(-8 * up - 5 * still + 6 * sink + 3 * jolt, -7 * up + 14 * aside, 0), head=(-11 * up + 3 * aside - 6 * still + 11 * sink, -9 * up + 20 * aside - 3 * sink, -3 * sink),
               armL=(2 * still, 4 * still, 26 * hand, 10 * hand, 4 * hand), armR=(-2 * still, 5 * still, 4 * hand, 0, 0))
    spot = np.array((.077, 1.364, .197)) + np.array((.045, -.085, .045)) * pull + np.array((0, .006, 0)) * breath
    return mv.solve(b.but(hold=(*spot, hand)))


def main():
    args = argparse.ArgumentParser()
    args.add_argument("--preview")
    args = args.parse_args()
    m = tm.build()
    count = round(SECONDS * tm.FPS)
    poses = [scarf(k / count) for k in range(count + 1)]
    bad = []
    say = lambda ok, text: (print(("[ok] " if ok else "[NO] ") + text), None if ok else bad.append(text))
    points = [m.posed(p) for p in poses]
    rest = m.posed(mv.idle(0))
    say(max(np.abs(points[0] - rest).max(), np.abs(points[-1] - rest).max()) < 1e-3, "comincia e finisce nella posa di chi sta fermo")
    say(max(np.abs(b - a).max() for a, b in zip(points, points[1:])) < .06, "nessuno scatto (al più %.3f a fotogramma)" % max(np.abs(b - a).max() for a, b in zip(points, points[1:])))
    shoes = np.isin(m.joints[:, 0], [m.index("footL"), m.index("footR")]) & (m.amounts[:, 0] > .9)
    say(max(np.abs(p[shoes] - points[0][shoes]).max() for p in points) < .004, "i piedi restano piantati")
    # La mano prende la stoffa davanti al collo, senza entrare nel collo.
    hand = np.isin(m.joints[:, 0], [m.index("handL")]) & (m.amounts[:, 0] > .9)
    grip = points[round(WOUND * tm.FPS)][hand]
    far = np.hypot(grip[:, 0], grip[:, 2] + .004)
    say(.07 < far.min() < .20 and 1.25 < grip[:, 1].max() < 1.50, "la mano arriva alla sciarpa (a %.2f dal collo, alta %.2f)" % (far.min(), grip[:, 1].max()))
    if args.preview:
        texture = tm.paint(m, 16)
        whens = (0, .95, 1.8, 2.5, 3.6, 4.6, 5.0, 5.35, 5.7, 6.4, 7.0, 7.8)
        tiles = [snapshot(m, texture, poses[round(w * tm.FPS)], 25, 6, 330, 420, 1.25, 1.35) for w in whens]
        Image.fromarray(np.concatenate([np.concatenate(tiles[k:k + 6], 1) for k in (0, 6)])).save(args.preview)
    if bad:
        raise SystemExit("Un controllo non passa: non è stato scritto niente.")
    if not args.preview:
        blank = io.BytesIO()
        Image.new("RGB", (1, 1)).save(blank, "PNG")
        write_glb(OUT, m, blank.getvalue(), {"scarf": (poses, False)}, tm.FPS)
        print("Scritto art/tamer/lake_moves.glb")


if __name__ == "__main__":
    main()
