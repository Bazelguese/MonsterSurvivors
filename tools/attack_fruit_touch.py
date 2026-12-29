"""I frutti che dicono cosa succede quando un colpo tocca (pagina 4 del pannello)."""
import types

from attack_fruit_core import *
from fruit_model import wedge_ball


def melagranata(m):
    # Una melagrana con la spoletta di una bomba a mano al posto del picciolo.
    wedge_ball(m, (.35, .34, .35), 62, "melagrana", "cream", 11, 8, .82, dip=.10, mottle=.24)
    rng = np.random.default_rng(12)
    for y, count in ((.20, 2), (.10, 3), (0, 3), (-.10, 3), (-.20, 2)):
        for k in range(count):
            a = np.radians((k - (count - 1) / 2) * 20 + rng.uniform(-4, 4))
            r = np.sqrt(max(.33 ** 2 - y * y, 0)) * .82
            orb(m, (np.sin(a) * r, y, np.cos(a) * r), .058, "chicco", 5, 4, tone=.16)
    for a in ring(6, 30):
        plate(m, out_of(a) * .070 + (0, .300, 0), out_of(a) * .75 + (0, 1, 0), out_of(a), .13, .055, "melagrana", flare=.45, tip=.3, thick=.006)
    put(m, "fuse", lathe([(.545, 0), (.545, .052), (.475, .056), (.465, .086), (.405, .086), (.395, .062), (.29, .062)], 8), "metal", hard=True)
    # La leva: parte da sopra e scende lungo il fianco.
    lever = curve([(.0, .555, 0), (-.12, .545, 0), (-.25, .43, 0), (-.375, .22, 0), (-.405, .02, 0)], 8)
    side = np.array([0, 0, .042])
    along = np.gradient(lever, axis=0)
    out = np.stack([along[:, 1], -along[:, 0], 0 * along[:, 0]], 1)
    out /= np.linalg.norm(out, axis=1, keepdims=True)
    out *= np.sign((out * (-1, .6, 0)).sum(axis=1, keepdims=True))
    box = np.stack([lever - side, lever + side, lever + side + out * .020, lever - side + out * .020], 1)
    put(m, "lever", capped(box), "metal", hard=True)
    ring_of(m, "ring", (.150, .425, .02), .072, .013, "brass", rot(x=78, y=18), 10, 4)
    tube(m, "pin", [(-.09, .435, 0), (.0, .435, 0), (.10, .435, 0)], .012, "brass", 4)


def brass(t):
    return shade(t, BRASS, .30 + t["lit"] * .70 + (noise(t["p"] * 30, 841) - .5) * .3)


FAMILY = types.SimpleNamespace(PAINTERS=painters(brass=brass))
FRUITS = {"melagranata": (melagranata, -14, 8, ())}
