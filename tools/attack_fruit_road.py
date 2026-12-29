"""I frutti che dicono che strada fanno i colpi (pagina 3 del pannello)."""
import types

from attack_fruit_core import *


def trottoliva(m):
    # Un'oliva con la punta di ferro di una trottola, e lo spago avvolto in vita.
    p = round_([(.31, 0), (.29, .10), (.19, .215), (.02, .262), (-.14, .225), (-.26, .12), (-.29, 0)], 11)
    lean = rot(z=-14)
    put(m, "body", lathe(p, 12) @ lean.T, "oliva", mottle=.20, dip=.12, dots=11)
    put(m, "tip", lathe([(-.215, .150), (-.255, .150), (-.30, .085), (-.40, .030), (-.47, 0)], 8) @ lean.T, "metal", hard=True)
    for k, y in enumerate((.105, .055, .005, -.045)):
        ring_of(m, "turn", lean @ (0, y, 0), girth(p, y) + .012, .028, "twine", lean @ rot(z=4 * (-1) ** k), 11, 3)
    # Il capo libero: scende di lato e finisce con un nodo.
    end = curve([(.24, .10, .06), (.37, .07, .10), (.41, -.07, .10), (.35, -.20, .08), (.40, -.31, .06)], 9)
    tube(m, "loose", end, .017, "twine", 4)
    orb(m, end[-1], .036, "twine", 5, 4)
    stem(m, [lean @ (0, .28, 0), lean @ (0, .35, 0), lean @ (.01, .42, 0)], .034)
    leaf(m, lean @ (0, .36, 0), (-.9, .30, .3), .30, .075, -.35)


FAMILY = types.SimpleNamespace(PAINTERS=painters())
FRUITS = {"trottoliva": (trottoliva, 0, 6, ())}
