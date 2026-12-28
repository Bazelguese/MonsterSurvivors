"""Guarda i movimenti dei mostri con lo scheletro osso per osso e dice cosa non torna: scatti (un osso salta da un
fotogramma all'altro), giri che non si chiudono, movimenti in cui il mostro quasi non si muove, ossa sempre ferme.
Non sa se un gesto e' bello: dice dove andare a guardare.
Prima: tools/godot.sh --headless --fixed-fps 60 --path . res://scenes/tests/test_rig.tscn -- --who=<scheletro> --trace=<cartella>
Uso: python3 tools/rig_feel.py <cartella> [scheletro...]"""

import json
import sys
from pathlib import Path

import numpy as np

JUMP = 0.045        # quanto puo' cambiare passo la punta di un osso in un fotogramma, in altezze della figura
STRIKE = 0.11       # lo stesso nei gesti che battono (un colpo deve arrivare secco)
SEAM = 0.012        # quanto puo' mancare alla chiusura di un giro
STILL = 0.03        # sotto questo il gesto non si vede
LOOPS = ("stand", "go", "run", "gallop", "tired", "scared", "ready", "dig", "slide")


def look(path):
    data = json.loads(path.read_text())
    bones = data["bones"]
    keep = [i for i, name in enumerate(bones) if not name.startswith(("lid", "show"))]
    rest = np.array(data["moves"]["stand"]["frames"][0]).reshape(-1, 2, 2)[keep]
    tall = float(np.ptp(rest[..., 1])) or 1.0
    turned, lines = np.zeros(len(keep)), []
    for role, move in data["moves"].items():
        at = np.array(move["frames"]).reshape(len(move["frames"]), -1, 2, 2)[:, keep] / tall
        tips = at[:, :, 1]
        step = np.diff(tips, axis=0)
        long = np.linalg.norm(at[:, :, 1] - at[:, :, 0], axis=-1)
        alive = np.minimum(long[1:], long[:-1]) > 0.02
        # Lo scatto: quanto cambia la velocita' da un fotogramma all'altro.
        shock = np.linalg.norm(np.diff(step, axis=0), axis=-1) * alive[1:]
        most = JUMP if role in LOOPS else STRIKE
        if shock.size and shock.max() > most:
            worst = {}
            for f, b in np.argwhere(shock > most):
                worst[b] = max(worst.get(b, (0, 0)), (shock[f, b], f + 1))
            names = ", ".join(f"{bones[keep[b]]} a {f / (len(tips) - 1):.2f} ({s:.2f})" for b, (s, f) in sorted(worst.items(), key=lambda w: -w[1][0])[:4])
            lines.append(f"  {role}: scatto di {names}" + (f" e altre {len(worst) - 4}" if len(worst) > 4 else ""))
        if move["loop"]:
            gap = np.linalg.norm(tips[-1] - tips[0], axis=-1)
            if gap.max() > SEAM:
                lines.append(f"  {role}: il giro non si chiude, {bones[keep[int(gap.argmax())]]} manca di {gap.max():.3f}")
        span = np.linalg.norm(np.ptp(tips, axis=0), axis=-1)
        if role not in LOOPS and span.max() < STILL * 3 or span.max() < STILL * 0.6:
            lines.append(f"  {role}: quasi fermo (al massimo {span.max():.3f} altezze)")
        way = at[:, :, 1] - at[:, :, 0]
        angle = np.unwrap(np.arctan2(way[..., 1], way[..., 0]), axis=0)
        turned = np.maximum(turned, np.ptp(angle, axis=0) * (long.max(0) > 0.02))
    stiff = [bones[keep[i]] for i in np.nonzero(turned < np.deg2rad(4))[0]]
    if stiff:
        lines.append("  ossa che non girano mai: " + ", ".join(stiff))
    print(f"{path.stem}: " + ("niente da segnalare" if not lines else f"{len(lines)} cose"))
    print("\n".join(lines) + ("\n" if lines else ""), end="")


for file in sorted(Path(sys.argv[1]).glob("*.json")):
    if len(sys.argv) < 3 or file.stem in sys.argv[2:]:
        look(file)
