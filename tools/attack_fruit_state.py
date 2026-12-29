"""I frutti che dicono cosa lasciano addosso, come fermano e cosa resta (pagine 5 e 6 del pannello)."""
import types

from attack_fruit_core import *


def pomodorosso(m):
    # Spaccato dal calore: dentro le crepe c'è la brace.
    p = round_([(.17, 0), (.245, .10), (.255, .22), (.12, .37), (-.08, .385), (-.25, .27), (-.31, .12), (-.29, 0)], 12)

    def lobes(q, k):
        a = np.arctan2(q[0], q[2])
        s = 1 + .055 * np.cos(a * 6) * smooth(-.30, .15, q[1])
        return q * (s, 1, s)
    put(m, "body", lathe(p, 18, lobes), "burst", mottle=.18, dip=.06, density=1.25)
    for a in ring(5, 12):
        o = out_of(a)
        plate(m, o * .02 + (0, .262, 0), o + (0, .20, 0), (0, 1, 0), .32, .058, "leaf", flare=-.30, keel=.25, shape=((0, .7), (.35, 1), (1, .03)), thick=.004)
    stem(m, [(0, .20, 0), (.01, .32, 0), (.06, .42, 0)], .036, "leaf")


def burst(t):
    out = peel("pomodoro")(t)
    # Le crepe si aprono sul davanti e sui fianchi, e attorno la buccia è bruciata.
    p = t["p"] @ rot(y=205)      # la spaccatura più bella davanti
    open_ = smooth(.40, .62, noise(p * 2.6, 861)) * smooth(.24, .10, p[:, 1])
    k = cracks(p, 3.3, 3.1, .26) * open_
    out = line((44, 12, 10), out, k > .04, .72)
    return np.where((k > .46)[:, None], ember({**t, "part": {"heat": .05}}), out)


def corazzucca(m):
    # Una zucca corazzata: ogni costola è una piastra di ferro coi rivetti.
    p = round_([(.20, 0), (.26, .13), (.22, .30), (.03, .415), (-.17, .37), (-.29, .21), (-.27, 0)], 9)
    n = 8

    def lobe(a):
        return 1 - .15 * np.abs(np.cos(a * n / 2)) ** 6
    rows = lathe(p, n * 3, lambda q, k: q * (lobe(np.arctan2(q[0], q[2])), 1, lobe(np.arctan2(q[0], q[2]))))
    put(m, "body", rows, "zucca", mottle=.2, dip=.12, tone=.04)
    ys = np.array([.262, .20, .06, -.09, -.22])
    for a in ring(n, 180 / n):
        half = np.radians(360 / n / 2 * .66)
        band = np.array([[out_of(a + x) * (girth(p, y) * (1 - abs(x) / half * .03) + .030) + (0, y, 0) for x in (-half, 0, half)] for y in ys])
        put(m, "armor", band, "riveted", False)
        # Lo spessore della piastra, ai due lati.
        for col, flip in ((0, True), (-1, False)):
            edge = band[:, col]
            put(m, "side", np.stack([edge, edge * (.90, 1, .90)], 1), "metal", False, flip=flip, settled=True)
        for row, flip in ((0, True), (-1, False)):
            edge = band[row]
            put(m, "lip", np.stack([edge, edge * (.90, .985, .90)]), "metal", False, flip=flip, settled=True)
    stem(m, [(0, .19, 0), (.01, .30, 0), (.07, .40, .02)], .062, "husk", 6)


def languria(m):
    # Una fetta d'anguria così stanca che si piega e cola.
    tall, wide, thick = .92, .34, .080

    def bend(x, y, z):
        """y da 0 (la buccia) a 1 (la punta): la punta si affloscia di lato e in avanti."""
        k = max(y - .30, 0) / .70
        a = k * 2.7
        r = .70 * tall / 2.7
        side = r * (1 - np.cos(a))
        up = min(y, .30) * tall + r * np.sin(a)
        return np.array([side + x * np.cos(a), up - x * np.sin(a) * 1.0 - .30, z + .10 * k * k])
    rows = 9
    ys = np.linspace(1, 0, rows)
    front, back, left, right = [], [], [], []
    for y in ys:
        w = wide * (1 - y) ** .92 + .012
        # Il bordo della buccia è tondo: in mezzo scende di più.
        line_ = [bend(x * w, y - .15 * (1 - y) * (1 - x * x), 0) for x in (-1, -.5, 0, .5, 1)]
        f = np.array(line_) + (0, 0, thick)
        b = np.array(line_) - (0, 0, thick)
        front.append(f), back.append(b[::-1]), left.append([b[0], f[0]]), right.append([f[-1], b[-1]])
    put(m, "front", np.array(front), "slice", False, settled=True)
    put(m, "back", np.array(back), "slice", False, settled=True)
    put(m, "left", np.array(left), "slice", False, settled=True)
    put(m, "right", np.array(right), "slice", False, settled=True)
    put(m, "nose", np.array([back[0][::-1], front[0]]), "slice", False, settled=True)
    under = np.array([front[-1], back[-1][::-1]])
    put(m, "rind", under, "anguria", False, settled=True, melon=7)
    # Le gocce: colano dalla punta, e da sotto la buccia.
    for x, y, z, long, fat in ((.415, .035, .10, .20, .036), (.33, .10, .16, .13, .030), (-.20, -.40, .06, .11, .030), (.02, -.45, .07, .16, .038), (.23, -.39, .05, .08, .026)):
        put(m, "drop", lathe([(0, .006), (-long * .55, fat * .35), (-long * .86, fat), (-long, 0)], 6) + (x, y, z), "polpa_rossa", tone=.22)


def slice_(t):
    """Una fetta: v = 1 alla buccia. Polpa coi semi, poi il bianco, poi il verde."""
    v, u, p = t["v"], t["u"], t["p"]
    out = shade(t, natural("polpa_rossa"), .66 + t["lit"] * .22 + (noise(p * 22, 851) - .5) * .30)
    if t["part"]["w"] > .3:
        a, b = u * 5.0, v * 8.0
        a = a + .5 * (np.floor(b) % 2)
        seed = np.hypot((np.mod(a, 1) - .5) * .9, (np.mod(b, 1) - .5) * .55) < .155
        out = np.where((seed & (v > .22) & (v < .80))[:, None], HUSK[0], out)
    out = np.where((v > .87)[:, None], shade(t, CREAM, .80 + t["lit"] * .15), out)
    return np.where((v > .935)[:, None], shade(t, natural("anguria"), .45 + t["lit"] * .3), out)


FAMILY = types.SimpleNamespace(PAINTERS=painters(burst=burst, slice=slice_))
FRUITS = {"pomodorosso": (pomodorosso, 0, 14, EMBER), "corazzucca": (corazzucca, 12, 14, ()), "languria": (languria, -8, 4, ())}
