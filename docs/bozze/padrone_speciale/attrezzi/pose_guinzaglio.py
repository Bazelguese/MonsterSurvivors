"""Usa e getta: le pose della tavola del guinzaglio."""
import sys
import pose_speciale as ps
from pose_speciale import *
# La mano destra: dove, il gomito, le dita, il dorso, quanto è chiusa.
def l1(t):
    """Chinato sopra di lui: due dita prendono la coda della sciarpa dietro la spalla."""
    a = bent(t, 1.0, 24, 28, -.15); a.neck1 = more(a.neck1, (-14, 0, 0)); a.jaw = 3
    put(a.hands["R"], ((-.62, 1.72, 3.0), (-1, .5, -.3), (.15, -.8, .6), (-.3, .5, .8), 40.))
    return gaze(a, 26, 0, -16)
def l2(t):
    """Fermo, la stoffa girata sul pugno, il braccio teso verso chi tiene."""
    a = bent(t, .15, 6, 6); put(a.hands["R"], ((-.35, 2.75, 3.15), (-1, -.4, -.5), (-.5, .05, .8), (.2, .9, .3), 66.)); a.jaw = 2
    return gaze(a, 20, 0, -10)
def l3(t):
    """Lo strattone: il busto torna indietro, il peso sui talloni, il pugno contro il fianco."""
    a = bent(t, .75, -8, -4, -.55); a.hips = (-4, -24, 0)
    put(a.hands["R"], ((-1.15, 2.7, 1.15), (-1, .1, -.8), (-.4, -.1, .9), (.2, .9, .3), 66.)); a.jaw = 8
    return gaze(a, 20, 0, 8)
def l4(t):
    """Il terzo: il pugno in alto, chi tiene è lì sotto."""
    a = bent(t, .55, 20, 22, -.1); a.neck1 = more(a.neck1, (-8, 0, 0)); a.jaw = 13
    put(a.hands["R"], ((-.25, 3.35, 2.55), (-1, .3, -.4), (-.6, .3, .6), (.1, .5, .8), 66.))
    return gaze(a, 34, 0, 10)
ps.NEW.update(dict(l1=still(l1), l2=still(l2), l3=still(l3), l4=still(l4)))
CLIPS["up"].update({k: ps.NEW[k] for k in ("l1", "l2", "l3", "l4")})
def k1(t):
    """A quattro zampe: la stoffa fra i denti, basso, fermo, che aspetta."""
    a = all_fours(rest_down(Act(), 0, .3)); a.move = a.move + V(0, -.60, -.15); a.neck1 = (16, 0, 0); a.neck2 = (8, 0, 0); a.head = (-6, 0, 0); a.jaw = -13
    return a
def k2(t):
    """La scrollata: il collo gira tutto da una parte e si porta dietro la testa."""
    a = all_fours(rest_down(Act(), 0, .3)); a.move = a.move + V(.22, -.72, -.7); a.spine = (0, 6, 4); a.neck1 = (6, 14, 4); a.neck2 = (2, 14, 8); a.head = (-4, 12, 30); a.jaw = -13
    return a
ps.NEW.update(dict(k1=still(k1), k2=still(k2)))
CLIPS["down"].update({k: ps.NEW[k] for k in ("k1", "k2")})
if __name__ == "__main__":
    from PIL import Image
    import padrone_model as pm, model_core as mc
    if sys.argv[1] == "write":
        pm.write(sys.argv[2], *pm.whole(sys.argv[2])); sys.exit()
    from padrone_rig import Rig
    from padrone_moves import make
    w = sys.argv[3]; m, sheet = pm.whole(w); r = Rig(m, w); rows = [[], []]
    for n in sys.argv[1].split(","):
        p = make(r, [n])[0][n][0][1]
        for k, ang in enumerate((40, 90)): rows[k].append(mc.snapshot(m, sheet, p, -ang, 4, 380, 380, 7.6, 3.3))
        print(n, r.solve(NEW[n][0](.03))[1])
    Image.fromarray(np.concatenate([np.concatenate(x, 1) for x in rows], 0)).save(sys.argv[2], quality=88)
