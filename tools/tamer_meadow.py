#!/usr/bin/env python3
"""I movimenti del domatore nella conca di "Chi ti segue?": si china davanti alla creatura che ha scelto, le
tende il guantone (greet), e resta giù con la mano su di lei, respirando piano (crouch, che gira in tondo).

    python3 tools/tamer_meadow.py            # controlla e scrive art/tamer/meadow_moves.glb
    python3 tools/tamer_meadow.py --preview foto.png

Come per il lago (tamer_lake.py) è un file a parte, coi soli movimenti: glieli insegna OfferStage
(TamerModel.learn), così i modelli della partita restano quelli. Parte dalla posa da fermo: chi cambia quella
risforna anche questo.
"""
import argparse
import io
import os

import numpy as np
from PIL import Image

import tamer_model as tm
import tamer_moves as mv
from model_core import snapshot, write_glb

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art", "tamer", "meadow_moves.glb")
GREET, CROUCH = 1.7, 4.2


def low():
    """Chinato: un ginocchio piegato davanti, il guantone teso all'altezza di una creatura, la testa su di lei."""
    return mv.idle_body(0).but(
        hips=(-.010, .690, .015), hips_turn=(10, -12, 0), spine=(14, 4, 0), chest=(9, 5, 0), neck=(-2, 2, 0), head=(-4, 1, 0),
        footL=(.110, .260, 0, 6, 0), footR=(-.115, -.210, -26, 24, 0), armL=(46, 2, 22, 14, 0), armR=(-6, 6, 30, 8, 12), hold=(.085, .82, .60, .9))


def crouch(t):
    a = t * 2 * np.pi
    breath, stroke = np.sin(a), np.sin(2 * a)
    b = low().plus(hips=(0, .005 * breath, 0), chest=(-1.4 * breath, 0, 0), head=(1.2 * np.sin(a - .7), 1.5 * np.sin(a), 1.6 * np.sin(a - .4)))
    # La mano scorre avanti e indietro, appena.
    return mv.solve(b.plus(hold=(.012 * np.cos(a) - .012, .022 * stroke, .018 * stroke, 0)))


def greet(t):
    s = t * GREET
    guard, down = mv.idle_body(0), low()
    # Prima va giù, a mano ancora raccolta; poi la tende piano.
    half = down.but(hold=(.10, .84, .40, .75)).plus(chest=(4, 0, 0), head=(4, 0, 0))
    b = mv.through(s, [(0, guard), (.85, half), (GREET, down)])
    b["hold"][3] = float(np.clip(b["hold"][3], 0, 1))
    b["footL"][4] = .035 * np.sin(np.pi * np.clip((s - .10) / .50, 0, 1))
    b["footR"][4] = .030 * np.sin(np.pi * np.clip((s - .32) / .45, 0, 1))
    return mv.solve(b)


def main():
    args = argparse.ArgumentParser()
    args.add_argument("--preview")
    args = args.parse_args()
    m = tm.build()
    clips = {}
    for name, move, seconds, loop in (("greet", greet, GREET, False), ("crouch", crouch, CROUCH, True)):
        count = round(seconds * tm.FPS)
        clips[name] = ([move(k / count) for k in range(count + 1)], loop)
    bad = []
    say = lambda ok, text: (print(("[ok] " if ok else "[NO] ") + text), None if ok else bad.append(text))
    points = {name: [m.posed(p) for p in poses] for name, (poses, _) in clips.items()}
    gap = lambda a, b: np.abs(a - b).max()
    say(gap(points["greet"][0], m.posed(mv.idle(0))) < 1e-3, "comincia nella posa di chi sta fermo")
    say(gap(points["greet"][-1], points["crouch"][0]) < 2e-2, "e finisce dove comincia quello che gira in tondo (%.3f)" % gap(points["greet"][-1], points["crouch"][0]))
    say(gap(points["crouch"][0], points["crouch"][-1]) < 1e-3, "il giro si chiude")
    # Il cappotto no: nel gioco lo muove la stoffa (TamerCloth), qui sta nella sua posa di riposo.
    shoes = np.isin(m.joints[:, 0], [m.index("footL"), m.index("footR")]) & (m.amounts[:, 0] > .9)
    for name, frames in points.items():
        most = max(gap(a, b) for a, b in zip(frames, frames[1:]))
        say(most < .08, "%s: nessuno scatto (al più %.3f a fotogramma)" % (name, most))
        low_most = min(p[shoes][:, 1].min() for p in frames)
        say(low_most > -.03, "%s: le scarpe non vanno sotto terra (%.3f)" % (name, low_most))
    say(max(gap(p[shoes], points["crouch"][0][shoes]) for p in points["crouch"]) < .004, "da chinato i piedi restano piantati")
    if args.preview:
        texture = tm.paint(m, 16)
        tiles = [snapshot(m, texture, poses[round(share * (len(poses) - 1))], turn, 6, 330, 420, 2.1, .95)
                 for turn in (25, 90) for poses, share in ((clips["greet"][0], .0), (clips["greet"][0], .3), (clips["greet"][0], .6), (clips["greet"][0], 1.), (clips["crouch"][0], .3), (clips["crouch"][0], .7))]
        Image.fromarray(np.concatenate([np.concatenate(tiles[k:k + 6], 1) for k in (0, 6)])).save(args.preview)
    if bad:
        raise SystemExit("Un controllo non passa: non è stato scritto niente.")
    if not args.preview:
        blank = io.BytesIO()
        Image.new("RGB", (1, 1)).save(blank, "PNG")
        write_glb(OUT, m, blank.getvalue(), clips, tm.FPS)
        print("Scritto art/tamer/meadow_moves.glb")


if __name__ == "__main__":
    main()
