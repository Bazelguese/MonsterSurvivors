"""Le tartarughe. Il corpo e' un guscio: non si piega, si alza e si abbassa tutto intero. Quello che scatta e' il collo, che
rientra e parte da solo, e la mascella, una tagliola. La bocca nel disegno e' aperta: shut = 1 e' chiusa, sotto zero e' piu'
aperta del disegno. Che cosa fa ognuna sta in rig_turtle_cub (Ferruga), rig_turtle_machine (Elmuga) e rig_turtle_fort (Fortezzuga)."""

import numpy as np

import rig_four


class Shell(rig_four.Four):
    """bite = di quanti gradi gira la mascella per chiudersi; snout = quanto si abbassa intanto il muso; wide = fin dove si puo'
    aprire oltre il disegno (di piu' e in fondo alla bocca si vede attraverso)."""

    def __init__(self, bones, bite, snout=0.0, wide=1.0, **how):
        super().__init__(bones, **how)
        self.bite, self.snout, self.wide = bite, snout, wide


def _mouth(r, s, how, loop):
    shut = how.pop("shut", None)
    if shut is not None:
        much = np.maximum(rig_four.curve(s, shut, loop), -r.wide)
        how["jaw"] = -r.bite * much
        if r.snout:
            how["snout"] = r.snout * much
    return how


def act(r, s, beats=None, loop=False, **how):
    return rig_four.act(r, s, beats, loop, **_mouth(r, s, how, loop))


def gait(r, s, *step, **how):
    return rig_four.gait(r, s, *step, **_mouth(r, s, how, True))


def rise(r, lying, s, leave=(0.14, 0.5), **how):
    return rig_four.rise(r, lying, s, leave, **_mouth(r, s, how, False))
