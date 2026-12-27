"""Quello che i tre montoni hanno in comune: si attacca di testa (tira indietro il muso, abbassa la fronte e carica con
tutto il corpo) e il fuoco sulla fronte non sta mai fermo."""

import rig_heavy
from rig_heavy import heavy_walk, more
from rig_worm import flicker


def clips(walk, down, gallop=1.1, turn=0.6, out=26.0, gains=None, flame=("flame1", "flame2"), butt=1.0, low=0.55):
    """butt = quanto e' decisa la testata; low = di quanto cala il fuoco quando cade."""
    made = rig_heavy.clips(down=down, nod=7.0, chin=6.0, rump=0.0, walk=heavy_walk(*walk), turn=turn, out=out, gallop=gallop, gains={"head.giro": 0.75, "tail1.giro": 1.6, **(gains or {})})
    more(made, "morde", head_giro=[(0, 0), (0.28, -9 * butt), (0.36, -10 * butt), (0.45, 15 * butt), (0.7, 11 * butt), (1.0, 0), (1.15, 0)], body_x=[(0, 0), (0.3, -7 * butt), (0.36, -7 * butt), (0.46, 7 * butt), (0.7, 5 * butt), (1.0, 0), (1.15, 0)])
    more(made, "piomba", head_giro=[(0, 0), (0.4, -6 * butt), (0.68, 12 * butt), (0.9, 6 * butt), (1.15, 0), (1.4, 0)])
    return flicker(made, flame, low=low)
