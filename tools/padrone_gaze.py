"""Lo sguardo del Padrone sommato ai movimenti: nel gioco collo e testa si girano verso il bersaglio sopra al movimento
(PadroneFighter), e lì il cappuccio può bucarsi anche dove il forno dice che va bene. Qui si prova con gli angoli veri.
Prima le prove del duello scrivono gli angoli, poi questo li legge (qualche minuto):
  tools/godot.sh --headless --fixed-fps 60 --path . res://scenes/tests/test_duel_boss_attacks.tscn -- --quit-at-end --boss=padrone --only=gaze --bends > a.log
  python3 tools/padrone_gaze.py a.log b.log ...      (anche con --boss-torn, e con --only=times --part=1/6 ... 6/6)"""
import sys
from collections import defaultdict
from multiprocessing import Pool

import numpy as np

import padrone_checks as pc
import padrone_model as pm
from model_core import axis_rot
from padrone_rig import FPS, Rig

SHARES = dict(neck1=.24, neck2=.31, head=.45)      # come gaze_shares di padrone_fighter_config.gd
STEP = .1                                           # ogni quanti secondi di movimento
MIXED = .06                                         # appena cambiato movimento la posa è mista con quella di prima: qui non si può rifare
BODIES = {}


def gazed(m, pose, turn, tilt):
    """La posa con lo sguardo sopra, come fa _look di PadroneFighter."""
    pose = dict(pose)
    for bone, share in SHARES.items():
        i = m.index(bone)
        dad = m.globals_of(pose)[0][m.parents[i]]
        old = pose.get(bone, (np.eye(3), 0))
        pose[bone] = dad.T @ axis_rot((0, 1, 0), turn * share) @ axis_rot((1, 0, 0), tilt * share) @ dad @ old[0], old[1]
    return pose


def check(job):
    form, name, looks = job
    m, sheet = BODIES[form]
    poses = pc.make(Rig(m, form), [name])[0][name][0]
    touch, bad = pc.Touch(m, sheet), []
    for at, turn, tilt in looks:
        for a, b, where, before in touch.of(m.posed(gazed(m, poses[int(round(at * FPS)) % len(poses)], turn, tilt))):
            if len(where) > max(pc.PRESSED.get((name, a, b), 0), pc.DARK.get((a, b), pc.LEAST)):
                bad.append("%s, %s, secondo %.2f, girato di %d e piegato di %d: %s buca %s in %d punti (da fermo %s)" % (form, name, at, turn, tilt, a, b, len(where), np.round(before.mean(0), 2).tolist()))
    return bad


def main():
    seen = defaultdict(set)
    for path in sys.argv[1:]:
        for line in open(path, errors="ignore"):
            if line.startswith("SGUARDO"):
                _, form, name, at, turn, tilt = line.split()
                if float(at) < MIXED:
                    continue
                seen[("up", "down")[int(form)], name, round(float(at) / STEP)].add((round(float(turn) / 4) * 4, round(float(tilt) / 4) * 4))
    for form in ("up", "down"):
        BODIES[form] = pm.whole(form)
    jobs = []
    for (form, name, k), looks in seen.items():
        if name in pc.CLIPS[form]:      # i colpi a due mani sono fatti con quelli di una
            ways = [(np.cos(a), np.sin(a)) for a in np.radians(range(0, 360, 45))]
            jobs.append((form, name, [(k * STEP, *q) for q in {max(looks, key=lambda q: q[0] * d[0] + q[1] * d[1]) for d in ways}]))
    with Pool() as pool:
        bad = [b for found in pool.imap_unordered(check, jobs) for b in found]
    print("\n".join(sorted(bad)))
    print("Sguardo del Padrone: %d pose, %d sbagliate" % (sum(len(j[2]) for j in jobs), len(bad)))
    sys.exit(bool(bad))


if __name__ == "__main__":
    main()
