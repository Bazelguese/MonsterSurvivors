"""Quello che le tre tartarughe hanno in comune: la mascella che scatta. La bocca nel disegno e'
aperta: qui si spalanca e poi si chiude di colpo (jaw.giro e snout.giro sotto zero = chiusa)."""

import rig_heavy
import rig_moods
from rig_heavy import heavy_walk, more


def clips(shut, wide=1.0, snout=0.0, **how):
    """shut = di quanti gradi gira la mascella per chiudersi; wide = quanto si spalanca oltre il disegno;
    snout = quanto si abbassa intanto il muso (per chi ha la bocca gia' spalancata)."""
    gains = {"jaw.giro": 0.45 * wide, "soffia:jaw.giro": 0.5 * wide, "body.x": 0.7, "head.x": 0.9, **how.pop("gains", {})}
    made = rig_heavy.clips(walk=heavy_walk(1.15, 24.0, 8.0, 0.68, 0.8), gains=gains, **how)
    # Dove si chiude: (movimento, momenti). Il valore e' la parte di chiusura.
    bites = {
        "fermo": [(0, 0), (1.1, 0.25), (2.2, 0), (3.2, 0.25), (4.32, 0)],
        "cammina": [(0, 0.2), (0.3, 0.45), (0.6, 0.2), (0.85, 0.45), (1.15, 0.2)],
        "morde": [(0, 0), (0.2, 0.35), (0.34, 0.1), (0.41, 0), (0.45, 0), (0.48, 1), (0.7, 1), (0.86, 0.3), (1.0, 0), (1.15, 0)],
        "piomba": [(0, 0), (0.28, 0.5), (0.45, 0.1), (0.62, 0), (0.67, 0), (0.7, 1), (0.88, 1), (1.02, 0.2), (1.2, 0), (1.4, 0)],
        "soffia": [(0, 0), (0.12, 0.5), (0.25, 0.9), (0.3, 0.6), (0.34, 0), (0.6, 0), (0.72, 0.7), (0.95, 0), (1.15, 0)],
        "posa": [(0, 0), (0.2, 0.6), (0.6, 0.7), (0.9, 0), (1.15, 0)],
        "chiama": [(0, 0), (0.12, 0.8), (0.28, 0), (0.84, 0), (1.0, 0.5), (1.3, 0)],
        "incita": [(0, 0), (0.2, 0.9), (0.55, 0.95), (0.66, 0), (0.74, 0.7), (0.83, 0), (0.93, 0.7), (1.1, 0), (1.5, 0)],
        "colpito": [(0, 0), (0.06, 0), (0.2, 0.2), (0.32, 0.9), (0.46, 0.5), (0.68, 0)],
        "schiva": [(0, 0), (0.1, 0.8), (0.3, 0.6), (0.55, 0)],
        "cade": [(0, 0), (0.4, 0), (0.62, 0.3), (0.74, 0.8), (1.0, 0.7)],
        "si_rialza": [(0, 0.7), (0.2, 0.7), (0.6, 0.1), (0.75, 0.5), (0.95, 0), (1.26, 0)],
    }
    for title in rig_moods.jaws(1.0):
        bites[title] = rig_moods.jaws(made[title]["seconds"])[title]
    for title, points in bites.items():
        more(made, title, jaw_giro=[(t, -v * shut) for t, v in points])
        if snout:
            more(made, title, snout_giro=[(t, v * snout) for t, v in points])
    return made
