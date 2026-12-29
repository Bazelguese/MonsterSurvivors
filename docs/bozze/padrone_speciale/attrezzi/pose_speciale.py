"""Usa e getta: le pose delle tavole dell'attacco speciale."""
import sys, numpy as np
from padrone_master import *
from padrone_master import V
from padrone_lair import CLIPS
from padrone_moves import more, BOTH, key
def bent(t, low, spine, chest, z=0.):
    a = stand(t)
    a.move = a.move + V(0, -low, z)
    a.spine, a.chest = more(a.spine, (spine, 0, 0)), more(a.chest, (chest, 0, 0))
    for q, s in BOTH: a.feet[q].knee = .25
    return a
def b1(t): return gaze(stand(t), 42, 0, 0)
def b2(t):
    a = bent(t, .9, 26, 30, -.3); a.neck1 = more(a.neck1, (-12, 0, 0)); a.jaw = 3
    return gaze(a, 22, 0, -22)
def palm(y, z, x=0.): return (x, y, z), (-1, .7, -.3), (.15, -.25, 1), (0, 1, .25), 14.
def b3(t):
    a = b2(t); put(a.hands["R"], palm(2.02, 2.42, -.05)); return a
def b4(t):
    a = bent(t, 1.7, 34, 38, -.2); a.neck1 = more(a.neck1, (-20, 0, 0)); a.neck2 = more(a.neck2, (-12, 0, 0)); a.jaw = 15
    put(a.hands["R"], palm(1.42, 2.55, -.05)); a.hands["R"].curl = 34
    return gaze(a, 24, 0, 14)
FIST = lambda x, y, z, s: ((x, y, z), (s, -.3, -.5), (-s * .7, .1, .5), (s * .3, .8, .5), 62.)
def g1(t):
    a = bent(t, .1, 5, 5); put(a.hands["R"], FIST(-.5, 3.4, 3.2, -1)); return gaze(a, 18, 0, -8)
def g2(t):
    a = bent(t, .7, -10, -6, -.7); a.hips = (-6, -22, 0)
    put(a.hands["R"], FIST(-1.5, 3.5, .5, -1)); put(a.hands["L"], FIST(.2, 3.1, 3.0, 1)); a.jaw = 12
    return gaze(a, 14, 0, 16)
def m1(t):
    a = bent(t, 1.9, 30, 30, .4); a.neck1 = more(a.neck1, (-26, 0, 0)); a.neck2 = more(a.neck2, (-26, 0, 0)); a.jaw, a.part = 17, 8
    for q, s in BOTH: put(a.hands[q], CLAW(s))
    gaze(a, -38, 0, 0); return a
def still(f): return (f, .1, False)
NEW = dict(b1=still(b1), b2=still(b2), b3=still(b3), b4=still(b4), g1=still(g1), g2=still(g2), m1=still(m1))
CLIPS["up"].update(NEW)
from padrone_strikes import again_down, all_fours, lurking_down
from padrone_moves import rest_down, Act
def m2(t): return again_down(.4333 + t * .1)
def m3(t):
    a = m2(t); a.jaw, a.part = 12, 4; return a
def m4(t):
    a = m2(t); a.jaw, a.part = 0, 0; return a
def d1(t):
    a = all_fours(rest_down(Act(), 0, .3)); a.move = a.move + V(0, -.55, -.35); a.neck1 = (10, 0, 0); a.neck2 = (6, 0, 0); a.head = (8, 0, 0); a.jaw = 3
    return a
def d2(t):
    a = all_fours(rest_down(Act(), 0, .3)); a.move = a.move + V(.2, -.75, -.8); a.neck1 = (4, 9, 0); a.neck2 = (2, 9, 6); a.head = (2, 8, 26); a.jaw = 3
    return a
from padrone_strikes import REST_HANDS, paw
def over(t, y=1.72, z=3.35, drop=-.18, ahead=.55, neck=(-16, -8), head=(24, 0, -14), jaw=4, curl=16, x=-.1):
    """La zampa destra posata sulla testa, l'altra a terra piu' avanti; il collo sopra, la faccia che pende li' accanto."""
    a = rest_down(Act(), 0, .3)
    a.move = a.move + V(0, drop, ahead)
    a.spine, a.chest = (-2, 0, 0), (2, -6, 5)
    a.neck1, a.neck2, a.head, a.jaw = (neck[0], 8, 0), (neck[1], 8, 0), head, jaw
    paw(a, "L", REST_HANDS["L"] + V(0, 0, .75))
    a.hands["R"].reach(1., V(x, y, z), V(-.9, .75, -.5), V(.12, -.34, 1), V(0, 1, .35))
    a.hands["R"].curl = a.hands["R"].tips = curl
    return a
def d3(t): return over(t)
def d5(t): return over(t, 1.25, 3.4, -.5, .7, (-26, -16), (52, 0, -10), 10, 34)
def d6(t):
    a = over(t, 1.3, 3.4, -.45, .3, (-10, -8), (10, 0, 0), 22, 34); a.part = 6; return a
DOWN = dict(m2=still(m2), m3=still(m3), m4=still(m4), d1=still(d1), d2=still(d2), d3=still(d3), d5=still(d5), d6=still(d6))
CLIPS["down"].update(DOWN); NEW.update(DOWN)
if __name__ == "__main__":
    from PIL import Image
    if sys.argv[1] == 'write':
        import padrone_model as pm
        pm.write(sys.argv[2], *pm.whole(sys.argv[2])); sys.exit()
    import padrone_model as pm, model_core as mc
    from padrone_rig import Rig
    from padrone_moves import make
    names = sys.argv[1].split(","); w = sys.argv[3] if len(sys.argv) > 3 else "up"; m, sheet = pm.whole(w); r = Rig(m, w)
    rows = [[], []]
    for n in names:
        (poses, _) = make(r, [n])[0][n]; p = poses[1]
        q = m.where(p) if hasattr(m, "where") else None
        for k, ang in enumerate((40, 90)): rows[k].append(mc.snapshot(m, sheet, p, -ang, 4, 380, 380, 7.6, 3.3))
        print(n, r.solve(NEW[n][0](.03))[1])
    Image.fromarray(np.concatenate([np.concatenate(x, 1) for x in rows], 0)).save(sys.argv[2], quality=88)
