"""I gesti solo di Lampuro: la coda di lampadine e' il suo stendardo. La sventola quando vince, gli ciondola spenta davanti
quando e' stanco, gli fa da puntello quando si piega all'indietro. I nomi dei gesti sono quelli di rig_lemur."""

import numpy as np

from rig_lemur import act
from rig_moods import JOY, TRIUMPH, looped
from rig_moves import RATE

# Dove punta ogni pezzo di coda da steso (gradi, 0 = dritto indietro, + = in su): il bulbo posa per ultimo.
FLAT = (28, 9, -1, 3, 6, 2)


def own(body):
    return {"schiva": limbo(body), "stanco": weary(body), "esulta": fist(body), "trionfa": banner(body)}


def limbo(body):
    """Si piega tutto all'indietro, la coda lo regge, e il colpo gli passa sopra."""
    s = 0.56
    return act(body, s, (0.13, 0.36), crouch=[(0, 0), (0.04, -2), (0.14, 8), (0.24, 8), (0.37, -5), (0.47, 2), (s, 0)], ahead=[(0, 0), (0.13, -12), (0.24, -10), (0.38, 2), (s, 0)], lean=[(0, 0), (0.13, -14), (0.24, -13), (0.38, 7), (0.48, -1), (s, 0)],
               trunk=[(0, 0), (0.04, 4), (0.14, -52), (0.24, -48), (0.38, 11), (0.48, -2), (s, 0)], head=[(0, 0), (0.14, 24), (0.24, 26), (0.38, -8), (0.48, 2), (s, 0)], arms=[(0, 0), (0.05, -10), (0.15, 34), (0.25, 28), (0.39, -14), (0.49, 3), (s, 0)],
               tail=[(0, 0), (0.05, 8), (0.16, -46), (0.25, -40), (0.41, 18), (0.51, -2), (s, 0)], curl=[(0, 0), (0.17, 20), (0.27, 10), (0.43, -12), (s, 0)], ears=[(0, 0), (0.13, 24), (0.26, 10), (0.4, -8), (s, 0)], lids=[(0, 0), (0.07, 0.4), (0.24, 0.3), (0.35, 0), (s, 0)])


def weary(body):
    """La coda e' troppo pesante da tenere su: il bulbo gli ciondola davanti, e lui curvo dietro."""
    s = 2.6
    made = looped(lambda s, r: act(body, s, (), crouch=r([(0, 9), (0.65, 6), (1.3, 12), (2.0, 7), (2.6, 9)]), lean=r([(0, 6), (1.3, 9), (2.6, 6)]), trunk=r([(0, 17), (0.65, 12), (1.3, 22), (2.0, 14), (2.6, 17)]), head=r([(0, 20), (0.65, 13), (1.35, 27), (2.05, 15), (2.6, 20)]),
                                   arms=r([(0, -34), (0.7, -29), (1.4, -40), (2.6, -34)]), tail=r([(0, 60), (0.7, 54), (1.4, 68), (2.1, 58), (2.6, 60)]), curl=r([(0, 26), (0.5, 16), (1.1, 30), (1.7, 34), (2.2, 22), (2.6, 26)]), ears=r([(0, 24), (0.65, 20), (1.3, 28), (2.6, 24)]),
                                   lids=r([(0, 0.55), (0.9, 0.6), (1.2, 1.0), (1.5, 1.0), (1.75, 0.5), (2.6, 0.55)])), s)
    made.pop("beats", None)
    return made


def fist(body):
    """Esulta alzando un pugno solo, con la coda che gli scatta dritta sopra la testa."""
    s = JOY
    raised = [(0, 0), (0.1, -14), (0.22, 48), (0.31, 34), (0.4, 50), (0.56, 0), (s, 0)]
    return act(body, s, (), {"an1.giro": [(at, -v * 0.5) for at, v in raised], "af1.giro": [(at, -0.55 * v) for at, v in raised]}, crouch=[(0, 0), (0.1, 10), (0.22, -7), (0.31, -1), (0.4, -6), (0.54, 5), (s, 0)], lean=[(0, 0), (0.1, 3), (0.22, -5), (0.4, -4), (s, 0)],
               trunk=[(0, 0), (0.1, 10), (0.22, -12), (0.4, -10), (0.56, 2), (s, 0)], head=[(0, 0), (0.1, 9), (0.22, -18), (0.4, -16), (0.56, 3), (s, 0)], arms=[(0, 0), (0.1, -18), (0.22, 22), (0.4, 20), (0.56, -4), (s, 0)], tail=[(0, 0), (0.1, 22), (0.24, -32), (0.42, -26), (0.58, 4), (s, 0)],
               curl=[(0, 0), (0.12, 18), (0.26, -30), (0.44, -18), (0.6, 4), (s, 0)], ears=[(0, 0), (0.1, 12), (0.24, -12), (0.56, 8), (s, 0)], lids=[(0, 0), (0.12, 0.6), (0.18, 0), (s, 0)])


def banner(body):
    """Trionfa: braccia al cielo, e la coda sventola come una bandiera di luce, da dietro a davanti."""
    s = TRIUMPH
    return act(body, s, (), crouch=[(0, 0), (0.1, 11), (0.22, -8), (0.4, 1), (0.52, -6), (0.68, 2), (0.8, -7), (0.95, 8), (1.05, -1), (s, 0)], lean=[(0, 0), (0.22, 5), (0.46, -7), (0.72, 6), (0.95, 0), (s, 0)], trunk=[(0, 0), (0.1, 10), (0.24, -4), (0.48, -14), (0.72, -3), (0.96, 5), (s, 0)],
               head=[(0, 0), (0.1, 10), (0.24, -18), (0.48, -10), (0.72, -20), (0.96, 5), (s, 0)], arms=[(0, 0), (0.1, -28), (0.24, 64), (0.36, 50), (0.48, 66), (0.6, 52), (0.76, 66), (0.96, -8), (1.06, 2), (s, 0)], tail=[(0, 0), (0.1, 16), (0.28, -66), (0.52, 52), (0.76, -60), (0.98, 10), (s, 0)],
               curl=[(0, 0), (0.16, 22), (0.34, -34), (0.58, 34), (0.82, -30), (1.02, 6), (s, 0)], ears=[(0, 0), (0.1, 14), (0.24, -14), (0.96, 12), (s, 0)], lids=[(0, 0), (0.12, 0.6), (0.2, 0), (0.44, 0), (0.5, 1), (0.8, 1), (0.9, 0), (s, 0)])


def laid(clip, bones):
    """Da steso la coda e' tutta per terra dietro di lui, posata un pezzo dopo l'altro."""
    t = clip["tracks"]
    at = np.arange(len(t["body.y"])) / RATE
    before = float(t["body.giro"][-1])
    # La mano da vicino si appoggia sulla coda: quel braccio scende di piu' dell'altro.
    t["an1.giro"] = t["an1.giro"] * 1.9
    for i, (_, (x0, y0), (x1, y1)) in enumerate(bones):
        drawn = np.degrees(np.arctan2(y0 - y1, x1 - x0))
        turn = (FLAT[i] - drawn - before + 180) % 360 - 180
        before += turn
        down = np.clip((at - 0.16 - 0.035 * i) / 0.34, 0, 1)
        down = down * down * (3 - 2 * down) + 0.05 * np.sin(np.pi * np.clip((at - 0.52 - 0.035 * i) / 0.2, 0, 1)) * -1.0
        name = f"t{i + 1}.giro"
        t[name] = t[name] * (1 - np.clip(at / 0.3, 0, 1)) + turn * down
    return clip
