"""I frutti che cambiano cos'è il colpo (pagina 7 del pannello)."""
import types

from attack_fruit_core import *


def susinferno(m):
    # Una susina che si apre davanti come la bocca di un forno, col fuoco dentro.
    size = np.array([.33, .37, .33])
    n = 16
    at = ring(n)

    def arch(a):
        """La bocca del forno: piatta sotto, ad arco sopra."""
        x, y = np.sin(a) * .56, np.cos(a) * .58
        return np.array([x * (1.0 if y < 0 else .96), max(y, -.40) + .0, 0])
    edge = np.array([arch(a) for a in at])
    edge[:, 2] = np.sqrt(np.maximum(1 - edge[:, 0] ** 2 - edge[:, 1] ** 2, 0))
    rows = [edge]
    for t in (.22, .45, .68, .88):
        lat = np.radians(38 + (180 - 38) * t)
        full = np.array([(np.sin(a) * np.sin(lat), np.cos(a) * np.sin(lat), np.cos(lat)) for a in at])
        k = smooth(0, .5, t)
        mix = edge * (1 - k) + full * k
        rows.append(mix / np.linalg.norm(mix, axis=1, keepdims=True))
    rows.append(np.repeat([[0, 0, -1.0]], n, 0))
    body = np.array(rows) * size
    body[..., 1] += .035 * smooth(.6, 1, body[..., 1] / size[1])
    put(m, "body", body, "susina", mottle=.30, tone=.03)
    rim = edge * size
    lip = rim * (1.10, 1.10, 1) + (0, 0, .040)
    put(m, "lip", np.array([rim * (1.16, 1.14, .92), lip, rim * (.90, .90, 1) + (0, 0, .036), rim * (.86, .86, .70)]), "iron", settled=True, flip=True)
    put(m, "inside", np.array([rim * (.86, .86, .70), rim * (.80, .80, .10), rim * (.40, .40, -.45), rim * (.001, .001, -.45)]), "ember", settled=True, flip=True, heat=.0)
    # Le lingue di fuoco escono e salgono.
    rng = np.random.default_rng(5)
    for x, z, long, wide, heat in ((-.095, .20, .23, .052, -.05), (.0, .25, .31, .066, .20), (.095, .20, .25, .054, .0), (-.045, .15, .33, .055, .05), (.055, .14, .30, .055, -.05)):
        way = curve([(x, -.155, z), (x * 1.1, -.155 + long * .4, z + .035), (x * .8 + rng.uniform(-.03, .03), -.155 + long * .75, z + .02), (x * 1.2, -.155 + long, z + .05)], 5)
        put(m, "flame", pipe(way, np.array([.6, 1, .8, .45, .02]) * wide, 5), "ember", heat=heat)
    stem(m, [(0, .36, -.03), (.0, .44, -.03), (.04, .50, -.02)], .030)
    leaf(m, (0, .42, -.03), (.9, .25, .05), .28, .085, -.45)


def cast_iron(t):
    return metal(t, hexes("060607 111214 1f2125 34373d 545960"), .12)


FAMILY = types.SimpleNamespace(PAINTERS=painters(iron=cast_iron))
FRUITS = {"susinferno": (susinferno, 14, 6, EMBER)}
