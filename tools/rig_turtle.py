"""Le tartarughe. Il corpo e' un guscio: non si piega, si alza e si abbassa tutto intero. Quello che scatta e' il collo, che
rientra e parte da solo, e la mascella, una tagliola. La bocca nel disegno e' aperta: shut = 1 e' chiusa, sotto zero e' piu'
aperta del disegno. Che cosa fa ognuna sta in rig_turtle_cub (Ferruga), rig_turtle_machine (Elmuga) e rig_turtle_fort (Fortezzuga)."""

import numpy as np

import rig_four
from rig_core import step


class Shell(rig_four.Four):
    """bite = di quanti gradi gira la mascella per chiudersi; gape = i gradi per ogni unita' di apertura oltre il disegno
    (senza, gli stessi di bite); snout = quanto si abbassa intanto il muso; wide = fin dove si puo' aprire oltre il disegno."""

    def __init__(self, bones, bite, snout=0.0, wide=1.0, gape=None, **how):
        super().__init__(bones, **how)
        self.bite, self.snout, self.wide, self.gape = bite, snout, wide, bite if gape is None else gape


def pillar(w, names, wide=20.0):
    """Le zampe a colonna: dietro e davanti alla caviglia il fondo della gamba va col piede. Se girasse con la gamba, il suo
    spigolo finirebbe piu' in basso del piede: una punta sotto il tallone, o un taglio dritto sopra le unghie."""
    w.leg(names, -5.0, 1.0)
    ankle = w.bones[w.index[names[2]]][2]
    held = step(ankle[0], ankle[0] + wide, w.x) * step(ankle[1] - 32.0, ankle[1] - 7.0, w.y)
    held = np.maximum(held, step(ankle[0] + 2.0, ankle[0] - 10.0, w.x) * step(ankle[1] - 22.0, ankle[1] - 8.0, w.y))
    w.w *= (1 - held)[:, None]
    return w.add(names[2], held)


def _mouth(r, s, how, loop):
    shut = how.pop("shut", None)
    if shut is not None:
        much = np.maximum(rig_four.curve(s, shut, loop), -r.wide)
        how["jaw"] = -np.where(much > 0, r.bite, r.gape) * much
        if r.snout:
            how["snout"] = r.snout * much
    return how


def act(r, s, beats=None, loop=False, **how):
    return rig_four.act(r, s, beats, loop, **_mouth(r, s, how, loop))


def gait(r, s, *step, **how):
    return rig_four.gait(r, s, *step, **_mouth(r, s, how, True))


def rise(r, lying, s, leave=(0.14, 0.5), **how):
    return rig_four.rise(r, lying, s, leave, **_mouth(r, s, how, False))
