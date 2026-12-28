"""Quello che i tre furetti hanno in comune quando si rialzano: si parte dall'ultima posa di chi e' caduto e la si scioglie. Come
cadono e come tornano su e' di ognuno (rig_furetto, rig_mascardo, rig_fioretto)."""

from rig_moves import keys


def back_up(lying, more, leave=0.12, there=0.46):
    """lying = la caduta; more = quello che fa di suo mentre si rialza; leave, there = quando lascia la terra e quando e' quasi in piedi."""
    s = 1.05
    tracks = {}
    for name, values in lying["tracks"].items():
        v = float(values[-1])
        if abs(v) > 1e-6:
            tracks[name] = keys(s, [(0, v), (leave, v), (there, 0.1 * v), (there + 0.13, 0), (s, 0)])
    for name, points in more.items():
        tracks[name] = tracks.get(name, 0.0) + keys(s, [(0, 0)] + points + [(s, 0)])
    return {"seconds": s, "loop": False, "beats": (), "tracks": tracks}
