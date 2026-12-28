"""La scena dell'evoluzione, le lumache: la felce le chiude, e loro si fanno piccole dentro.

Germolo ritira gli occhi uno per volta e gira il guscio finche' e' stretto. Uncinella si china sotto la sua felce, che le si
arrotola sopra. Esce srotolandosi piano dal basso, e rimbalza. Selvalla esce chiusa come un bocciolo e poi apre tutto il ventaglio."""

from rig_ferret_evolve import EMERGE, GATHER
from rig_snail import act


def tuck(sn):
    """Germolo: guarda a destra e a sinistra, un occhio dentro, l'altro dentro, e il guscio si stringe di un giro."""
    s = 1.0
    return act(sn, s, (), eyes=[(0, 0), (0.14, 0.3), (0.3, 0.2), (0.52, -0.62), (0.7, -0.7), (s, -0.7)], look=[(0, 0), (0.14, -14), (0.3, 10), (0.56, 14), (s, 13)], lids=[(0, 0), (0.4, 0.2), (0.58, 1), (s, 1)], bend=[(0, 0), (0.14, -4), (0.56, 4), (s, 4)],
               sink=[(0, 0), (0.5, 0), (0.7, 3), (s, 3)], bunch=[(0, 0), (0.14, -0.5), (0.58, 1.15), (0.72, 1.0), (s, 1.0)], whip=[(0, 0), (0.16, -14), (0.6, 22), (0.74, 17), (s, 18)], curl=[(0, 0), (0.2, -20), (0.8, 110), (s, 112)],
               open_=[(0, 0), (0.2, 0.3), (0.62, -0.55), (s, -0.5)], nod=[(0, 0), (0.14, -6), (0.58, 9), (s, 8)], pupils=([(0, 0), (0.12, -0.9), (0.26, 0.9), (0.5, 0), (s, 0)], [(0, 0), (s, 0)]))


def bow_under(sn):
    """Uncinella: la felce va indietro, poi le si china sopra e si arrotola; lei ci si accuccia sotto."""
    s = 1.0
    return act(sn, s, (), eyes=[(0, 0), (0.16, 0.35), (0.5, -0.4), (0.7, -0.62), (s, -0.6)], look=[(0, 0), (0.18, -18), (0.6, 16), (s, 14)], lids=[(0, 0), (0.42, 0), (0.66, 1), (s, 1)], bend=[(0, 0), (0.18, -5), (0.6, 4), (s, 3)],
               sink=[(0, 0), (0.4, 0), (0.66, 5), (s, 5)], bunch=[(0, 0), (0.18, -0.5), (0.62, 1.0), (s, 0.95)], whip=[(0, 0), (0.2, -34), (0.34, -30), (0.72, 92), (0.84, 84), (s, 86)], curl=[(0, 0), (0.22, -34), (0.74, 58), (s, 60)],
               open_=[(0, 0), (0.24, 0.5), (0.7, -0.5), (s, -0.4)], nod=[(0, 0), (0.18, -7), (0.62, 9), (s, 8)], pupils=([(0, 0), (s, 0)], [(0, 0), (0.12, 0), (0.24, 0.9), (0.5, 0.9), (0.66, 0), (s, 0)]))


def unroll(sn):
    """Uncinella esce: la felce sale un pezzo per volta, la cima si srotola per ultima e la tira su; un occhio, poi l'altro."""
    s = 1.15
    return act(sn, s, (), eyes=[(0, -0.6), (0.4, -0.6), (0.62, 0.45), (0.78, 0.1), (0.94, 0.12), (s, 0)], look=[(0, 14), (0.4, 14), (0.62, -14), (0.84, 6), (s, 0)], lids=[(0, 1), (0.5, 1), (0.62, 0), (0.86, 0), (0.92, 1), (0.97, 1), (1.06, 0), (s, 0)],
               bend=[(0, 4), (0.36, 4), (0.58, -6), (0.8, 2), (s, 0)], sink=[(0, 5), (0.34, 5), (0.52, -4), (0.66, 2), (0.8, 0), (s, 0)], bunch=[(0, 1.0), (0.36, 1.1), (0.56, -0.7), (0.74, 0.3), (0.92, 0), (s, 0)],
               whip=[(0, 88), (0.14, 86), (0.5, -26), (0.66, 14), (0.82, -9), (0.98, 4), (s, 0)], curl=[(0, 64), (0.24, 60), (0.6, -44), (0.78, 16), (0.94, -7), (s, 0)], open_=[(0, -0.4), (0.4, -0.3), (0.62, 1.0), (0.84, 0.3), (s, 0)], nod=[(0, 8), (0.38, 8), (0.58, -8), (0.8, 2), (s, 0)])


def bloom_out(sn):
    """Selvalla esce: un bocciolo chiuso che trema, poi il ventaglio si apre una fronda dopo l'altra; gli occhi per ultimi."""
    s = 1.3
    quake = [(0.12 + 0.06 * i, 13 + (3 if i % 2 else -3)) for i in range(6)]
    return act(sn, s, (), eyes=[(0, -0.62), (0.7, -0.62), (0.9, 0.42), (1.08, 0.05), (s, 0)], look=[(0, 14), (0.68, 14), (0.9, -13), (1.1, 4), (s, 0)], lids=[(0, 1), (0.8, 1), (0.92, 0), (s, 0)], bend=[(0, 4), (0.5, 5), (0.72, -6), (0.94, 2), (s, 0)],
               sink=[(0, 5), (0.5, 6), (0.68, -3), (0.84, 2), (1.0, 0), (s, 0)], bunch=[(0, 1.0), (0.5, 1.15), (0.7, -0.6), (0.9, 0.25), (1.08, 0), (s, 0)], whip=[(0, 12), *quake, (0.5, 20), (0.7, -22), (0.88, 10), (1.05, -5), (s, 0)],
               curl=[(0, 40), (0.5, 46), (0.74, -34), (0.94, 10), (1.12, -3), (s, 0)], open_=[(0, -0.85), (0.48, -0.95), (0.76, 1.15), (0.94, 0.55), (1.1, 0.3), (s, 0)], nod=[(0, 9), (0.6, 9), (0.8, -8), (1.02, 2), (s, 0)])
