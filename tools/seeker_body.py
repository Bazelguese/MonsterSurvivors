"""Il corpo del Cercatore, scolpito una volta sola in una posa di lavoro: braccia aperte, collo teso in avanti, dita stese.
Così niente si tocca e ogni pezzo ha la sua pelle; come sta davvero lo decidono le ossa (seeker_rig.py). Nasce dalla tavola
approvata da Davide (docs/bozze/cercatore/corpo.jpg). Y in alto, davanti +Z, terreno a 0, lato L = x positiva.
sculpt() torna la creta, con sopra tutto quello che serve agli altri file: dove sono ossa, costole, bordo della pancia."""
import numpy as np

from sculpt_core import Clay, V, curve, rot, unit

GROUPS = ["skin", "nail", "coat", "rag"]
# Di ogni braccio e gamba: spalla, gomito, polso / anca, ginocchio, caviglia.
SHOULDER = {1: V(.50, 2.90, -.32), -1: V(-.68, 3.02, -.28)}
UPPER, FORE = 1.45, 1.42
WAY_UP, WAY_LOW = V(.80, -.40, .45), V(.10, -.62, .78)
HIP = {1: V(.27, .86, -.58), -1: V(-.27, .86, -.58)}
KNEE = {1: V(1.24, 1.40, .10), -1: V(-1.18, 1.62, .32)}
ANKLE = {1: V(1.14, .205, .20), -1: V(-1.12, .205, .50)}
# La schiena: punti, larghezze, spessori.
SPINE = [(0, .68, -.70), (0, 1.08, -.80), (-.01, 1.62, -.90), (-.03, 2.18, -.88), (-.09, 2.90, -.52), (-.10, 3.26, .06), (-.06, 3.18, .46)]
WIDE, DEEP = [.37, .33, .30, .41, .62, .55, .22], [.29, .27, .25, .34, .42, .36, .19]
# La pancia aperta: centro, verso, mezze misure.
GUT, GUT_TURN, GUT_SIZE = V(0, 1.84, -.56), rot(6, 0, 0), V(.42, .47, .36)
# Le costole che si chiudono come dita: a che altezza del bordo (-1..1) e quanto sono lunghe.
CLAWS = [(.90, .90), (.66, 1.05), (.38, 1.12), (.10, 1.12), (-.18, 1.08), (-.46, 1.05), (-.74, .90)]
# Gli occhi dentro, a coppie: dove (in mezze misure della pancia), quanto lontani, quanto grandi, che orecchie ha il muso (-1 = solo occhi).
BEASTS = [(-.38, .435, -.05, .14, .050, 0), (.31, .585, -.12, .11, .038, 2), (-.61, .01, -.09, .09, .036, 1), (.14, .19, -.16, .12, .044, -1), (-.42, -.415, -.10, .14, .046, 1),
          (-.05, .78, -.12, .07, .026, -1), (-.13, -.025, -.22, .07, .024, -1), (.51, .29, -.20, .07, .024, -1), (-.345, .22, -.24, .055, .021, -1), (.36, -.52, -.12, .11, .036, 2)]
# Il collo: da dove parte, verso, quanto è lungo, e i raggi.
NECK_FROM, NECK_WAY, NECK_LONG = V(-.06, 3.20, .10), unit(V(.02, .30, .95)), 3.50
NECK_FAT = [.200, .165, .145, .132, .126, .124, .124, .128, .132, .130, .126]
JOINTS = 14
HEAD_SIZE = 1.30
TILT = 51.          # di quanto il viso guarda in su rispetto al terreno, nella posa di lavoro


def between(a, b, t): return np.asarray(a, float) + (np.asarray(b, float) - np.asarray(a, float)) * t


def digit(c, p, r, back):
    """Un dito: nocche, falangi, l'unghia sul dorso."""
    n = len(p)
    road = np.vstack([np.linspace(p[i], p[i + 1], 5)[:-1] for i in range(n - 1)] + [p[-1][None]])
    s = np.linspace(0, n - 1, len(road))
    c.tube("skin", road, r * (1 - .13 * np.sin(np.pi * (s % 1)) ** 2) * np.interp(s, range(n), np.linspace(1.12, .72, n)), k=r * .55, count=len(road))
    for i in range(1, n - 1):
        c.ball("skin", p[i], r * (1.16 - .08 * i), k=r * .5)
    c.red += [(x, r * 2.2) for x in p[:-1]]
    c.fibres += [(p[i], p[i + 1], r * 1.35) for i in range(n - 1)]
    d = unit(p[-1] - p[-2])
    b = unit(back - d * (back @ d))
    c.tube("nail", [p[-1] - d * r * .7 + b * r * .35, p[-1] + d * r * .5 + b * r * .38, p[-1] + d * r * 1.5 + b * r * .05], [r * .46, r * .50, r * .12], k=0, count=5, flat=(b, 1.5))


def hand(c, name, wrist, way, back, s, size, bends, spread, thumb, longer):
    """Una mano da persona, ma lunga: way = dove puntano le dita, back = il dorso, s = da che parte sta il pollice.
    Si segna le articolazioni: servono alle ossa."""
    z = unit(way)
    y = unit(back - z * (back @ z))
    x = np.cross(y, z) * s
    q = lambda a, b, e: wrist + (x * a + y * b + z * e) * size
    c.fibres.append((q(0, .02, 0), q(0, .02, .28), .125 * size))
    side = x if np.linalg.det(np.stack([x, y, z], 1)) > 0 else -x
    c.ball("skin", q(0, .0, .15), (.125 * size, .055 * size, .165 * size), np.stack([side, y, z], 1), k=.05 * size)
    fingers = []
    for i, (a, l) in enumerate(zip((.098, .035, -.030, -.092), longer)):
        out, base = a * 2.1 * spread, q(a, .006, .27 - .018 * abs(i - 1.3))
        pts, ang = [base], 0.
        for k, seg in enumerate((.17, .125, .095)):
            ang += np.radians(bends[k] + (i - 1.5) * 3)
            pts.append(pts[-1] + (x * out * np.cos(ang) + z * np.cos(ang) - y * np.sin(ang)) * seg * l * size)
        digit(c, pts, .036 * size, y)
        c.tube("skin", [q(a * .4, .035, .04), q(a * .9, .040, .16), base + y * .018 * size], [.012 * size, .015 * size, .018 * size], k=.022 * size)
        fingers.append(pts)
    t = x * thumb[0] + y * thumb[1] + z * thumb[2]
    u, b = unit(t), q(.10, -.015, .07)
    v = unit(u + z * .7 - y * .25)
    pts = [b, b + u * .15 * size, b + u * .15 * size + v * .125 * size, b + u * .15 * size + v * .125 * size + unit(v - y * .3) * .085 * size]
    digit(c, pts, .041 * size, y)
    c.hands[name] = dict(wrist=wrist, x=x, y=y, z=z, size=size, fingers=fingers + [pts])


def limb(c, a, b, e, fat):
    """Due ossa lunghe con poca pelle e i tendini tirati."""
    u, f = unit(b - a), unit(e - b)
    out, side = unit(u - f), unit(np.cross(u, f))
    c.red += [(b, .26), (e, .16)]
    c.ends.append((b, e + f * .35))
    c.fibres += [(a, b, .16), (b, e, .14)]
    tube = lambda pts, r, k: c.tube("skin", pts, np.array(r) * fat, k=k)
    tube([a, between(a, b, .22) + out * .02, between(a, b, .55), between(a, b, .86), b], [.140, .112, .078, .062, .086], .07)
    tube([b, between(b, e, .10), between(b, e, .30) + out * .015, between(b, e, .72), e], [.092, .064, .070, .040, .054], .05)
    tube([between(a, b, .12) - out * .07 * fat, between(a, b, .42) - out * .095 * fat, between(a, b, .80) - out * .05 * fat], [.050, .064, .022], .022)
    tube([between(a, b, .10) + out * .06 * fat, between(a, b, .38) + out * .080 * fat, between(a, b, .84) + out * .05 * fat], [.040, .050, .020], .020)
    for q in (-1, 1):
        tube([between(b, e, .02) + side * q * .050 * fat, between(b, e, .22) + side * q * .066 * fat - out * .02 * q, between(b, e, .55) + side * q * .048 * fat, between(b, e, .97) + side * q * .036 * fat], [.034, .044, .030, .022], .016)
    tube([between(b, e, .05) - out * .05 * fat, between(b, e, .5) - out * .062 * fat, between(b, e, .95) - out * .035 * fat], [.026, .020, .013], .026)
    c.ball("skin", e + side * .030 * fat, .040 * fat, k=.03)
    # la pelle si alza attorno all'osso che la buca
    at, way = b + out * .06 * fat, unit(out + .15 * u)
    r = .081 * fat
    c.tube("skin", [at - way * .06, at + way * .06], [r * 1.25, r * .96], k=.06)
    c.spurs.append((at, way, r, .38))


def torso(c):
    """Il busto a fette ovali. Torna spine(t) -> (centro, su, davanti), con spine.w e spine.d mezze misure."""
    q = curve(SPINE, 60)
    w, d = curve([[x] for x in WIDE], 60)[:, 0], curve([[x] for x in DEEP], 60)[:, 0]
    t = np.gradient(q, axis=0)
    t /= np.linalg.norm(t, axis=1, keepdims=True)
    at = lambda x: int(round(x * 59))

    def spine(x):
        up = t[at(x)]
        return q[at(x)], up, unit(np.cross(V(1, 0, 0), up))

    for i in np.linspace(0, 59, 21).round().astype(int):
        o, up, fw = spine(i / 59)
        h = np.linalg.norm(q[min(i + 4, 59)] - q[max(i - 4, 0)]) * .55
        c.ball("skin", o, (w[i], h, d[i]), np.stack([V(1, 0, 0), up, fw], 1), k=.10)
    spine.w, spine.d = (lambda x: w[at(x)]), (lambda x: d[at(x)])
    return spine


def cage(c, S):
    """Il torace: costole staccate, con la pelle che ci cade in mezzo; davanti lasciano un solco."""
    rows = [(.8833, 1.02, 1.04, 128, .02), (.8208, 1.03, 1.05, 140, .05), (.7583, 1.03, 1.06, 146, .07), (.7, 1.04, 1.07, 146, .08), (.6417, 1.05, 1.08, 142, .09), (.5875, 1.06, 1.08, 134, .10), (.5375, 1.07, 1.08, 122, .10)]
    todo = []
    for t, w, d, end, drop in rows:
        o, up, fw = S(t)
        for s in (1, -1):
            a = np.radians(np.linspace(14, end + 26, 11))[:, None]
            todo.append(o + V(1, 0, 0) * s * np.sin(a) * S.w(t) * w - fw * np.cos(a) * S.d(t) * d - up * drop * (np.degrees(a) / 90) ** 1.3)
    flat = c.rest("skin", np.concatenate(todo), .006).reshape(len(todo), 11, 3)
    for p in flat:
        c.tube("skin", p, .047 * np.array([.8, 1., 1.05, 1.08, 1.10, 1.10, 1.06, 1., .95, .85, .55]), k=.018, count=31)
    for i in range(len(todo) - 2):
        m = (flat[i] + flat[i + 2]) / 2
        c.tube("skin", c.rest("skin", m[1:-1], .012), [.012, .030, .034, .034, .034, .034, .034, .030, .012], k=.030, cut=1)
    c.cage = list(flat)


def vertebrae(c, S):
    """La schiena: vertebre che bucano la pelle, più lunghe in alto."""
    for x in np.linspace(.10, .95, 14):
        o, up, fw = S(x)
        M, p = np.stack([V(1, 0, 0), up, fw], 1), o - fw * S.d(x) * .96
        c.ball("skin", p, (.075, .055, .055), M, k=.05)
        if x > .55:
            long = .07 + .15 * np.exp(-((x - .84) / .16) ** 2)
            c.thorns.append((p + fw * .02, unit(-fw * long - up * .05), .050, long + .02))
        else:
            c.ball("skin", p - fw * .035, (.060, .050, .060), M, k=.035)


def belly(c):
    """La pancia aperta: il bordo secco e arricciato, e il buio dietro. Le costole e gli occhi li fa seeker_parts.py."""
    M, (rx, ry, rz) = GUT_TURN, GUT_SIZE
    q = lambda x, y, z: GUT + M @ V(x, y, z)
    c.ball("skin", q(0, 0, -.06), (rx + .085, ry + .10, rz + .02), M, k=.10)
    c.ball("skin", q(0, 0, .06), (rx, ry, rz), M, k=.03, cut=1)
    c.ball("skin", q(0, 0, .30), (rx * .97, ry * .96, .30), M, k=.03, cut=1)

    def lip(b):
        """Il punto del bordo a tanti radianti dall'alto, verso L."""
        return q(np.sin(b) * (rx + .015), np.cos(b) * (ry + .02), .13 - .10 * np.cos(b) ** 2 + .035 * np.sin(b) ** 2)

    n, rng = 26, np.random.default_rng(5)
    for i in range(n):
        a, e = 2 * np.pi * i / n, 2 * np.pi * (i + 1) / n
        m = (a + e) / 2
        curl = lip(m) + M @ V(np.sin(m) * .02, np.cos(m) * .02, .030 * rng.uniform(-.2, 1.2))
        c.tube("skin", [lip(a), curl, lip(e)], [.034, .034 + .016 * rng.random(), .034], k=.022, count=5)
    c.lip = lip
    c.ring = np.array([lip(a) for a in np.linspace(0, 2 * np.pi, 61)[:-1]])
    for f, long in CLAWS:
        for s in (1, -1):
            b = np.arccos(f) * s
            c.ball("skin", lip(b), .052, k=.03)
            c.claws.append((b, s, long))


def neck(c):
    """Il collo lunghissimo: vertebre sul dorso, la gola sotto, tendini che vanno di traverso."""
    n = 46
    t = NECK_WAY
    q = NECK_FROM + np.linspace(0, NECK_LONG, n)[:, None] * t
    R = curve([[r] for r in NECK_FAT], n)[:, 0]
    up = unit(V(0, 1, -.2) - t * (t @ V(0, 1, -.2)))
    x = np.cross(t, up)
    at = lambda i, a, m: q[i] + (np.sin(np.radians(a)) * x + np.cos(np.radians(a)) * up) * R[i] * m
    c.tube("skin", np.r_[[V(-.06, 3.16, -.25)], q], np.r_[.22, R * .90], k=.09, count=n + 1)
    rng = np.random.default_rng(n)
    for i0 in range(0, n - 8, 5):
        i1 = min(i0 + rng.integers(12, 20), n - 1)
        a0, r = rng.choice((-1, 1)) * rng.uniform(70, 100), rng.uniform(.20, .30)
        a1, m = np.sign(a0) * rng.uniform(125, 160), np.linspace(0, 1, 6)
        c.tube("skin", [at(int(round(i0 + (i1 - i0) * u)), a0 + (a1 - a0) * u, .87 - .10 * abs(2 * u - 1) ** 3) for u in m], [r * R[i0] * w for w in (.4, .9, 1., 1., .9, .4)], k=.03)
    under = list(range(0, n - 1, 3)) + [n - 1]
    c.tube("skin", [at(i, 180, .84) for i in under], [.34 * R[i] for i in under], k=.04)
    l = .10
    while l < NECK_LONG - .05:
        i = int(round(l / NECK_LONG * (n - 1)))
        r, o = R[i] * rng.uniform(.85, 1.15), rng.uniform(-7, 7)
        c.tube("skin", [at(i, o - 38, .82), at(i, o, .95), at(i, o + 38, .82)], [r * .14, r * .24, r * .14], k=.035, count=7)
        c.ball("skin", at(i, o, .98) - t * r * .1, (r * .19,) * 3, k=.045)
        l += rng.uniform(.13, .185)
    c.neck = q, R, x, up


def face(c):
    """La testa di chi è rimasto dentro tanto: viso da persona, consumato, le sopracciglia di chi supplica, la bocca aperta quanto
    basta a stringere un collare. I denti li fa seeker_parts.py."""
    M = rot(-TILT, 0, 0)
    end = NECK_FROM + NECK_WAY * NECK_LONG
    at, size = end - M @ V(0, .10, -.17) * HEAD_SIZE, HEAD_SIZE
    q = lambda x, y, z: at + M @ V(x, y, z) * size
    B = lambda p, r, k=.05, T=None, cut=0: c.ball("skin", q(*p), tuple(np.array(r) * size), M if T is None else M @ T, k=k * size, cut=cut)
    T = lambda p, r, k=.03: c.tube("skin", [q(*a) for a in p], np.array(r) * size, k=k * size)
    c.tube("skin", [end - NECK_WAY * .15, end, q(0, .06, -.06)], [NECK_FAT[-1], NECK_FAT[-1] * 1.02, .15], k=.08)
    B((0, .15, -.06), (.200, .235, .255), .08)
    B((0, .04, .02), (.168, .20, .190), .08)
    B((0, -.08, .07), (.110, .12, .125), .07)
    T([(-.180, .020, .11), (-.125, .072, .190), (-.050, .094, .212), (0, .080, .214), (.050, .094, .212), (.125, .072, .190), (.180, .020, .11)], [.024, .026, .026, .020, .026, .026, .024], .035)
    T([(0, .085, .205), (0, .020, .232), (0, -.042, .262), (0, -.062, .262)], [.016, .015, .020, .018], .030)
    for s in (1, -1):
        B((s * .082, .016, .232), (.058, .050, .066), .028, cut=1)
        T([(s * .185, -.015, .05), (s * .162, -.036, .135), (s * .092, -.048, .186)], [.024, .028, .016], .035)
        B((s * .130, -.115, .160), (.040, .066, .050), .05, cut=1)
        B((s * .020, -.058, .248), (.014, .013, .018), .015)
        T([(s * .134, .030, .165), (s * .085, .054, .200), (s * .036, .040, .200)], [.010, .013, .010], .012)      # le palpebre
        T([(s * .130, .004, .165), (s * .084, -.020, .194), (s * .036, .000, .194)], [.008, .011, .008], .012)
        B((s * .198, .000, -.035), (.014, .060, .036), .012, rot(0, s * 22, 0))
        B((s * .212, .004, -.022), (.010, .036, .020), .006, rot(0, s * 22, 0), cut=1)
        B((s * .210, .11, .09), (.035, .07, .07), .05, cut=1)
        c.sight.append((q(s * .083, .017, .166), .032 * size, M))
        T([(s * .032, -.075, .235), (s * .078, -.120, .195), (s * .092, -.180, .150)], [.007, .010, .006], .024)
    B((0, -.085, .150), (.082, .050, .066), .04)
    j, hinge = rot(24, 0, 0), V(0, -.05, -.02)
    J = lambda x, y, z: tuple(hinge + j @ (V(x, y, z) - hinge))
    T([(-.092, -.142, .135), (-.056, -.118, .198), (0, -.108, .216), (.056, -.118, .198), (.092, -.142, .135)], [.015] * 5, .022)      # il labbro tirato su
    T([J(-.155, -.02, -.01), J(-.140, -.13, .02), J(-.088, -.190, .125), J(0, -.212, .178), J(.088, -.190, .125), J(.140, -.13, .02), J(.155, -.02, -.01)], [.026, .028, .030, .036, .030, .028, .026], .03)
    T([J(-.076, -.150, .140), J(0, -.158, .194), J(.076, -.150, .140)], [.014, .016, .014], .02)
    B(J(0, -.19, .05), (.095, .035, .10), .05)
    for s in (1, -1):
        T([(s * .108, -.100, .095), (s * .104, -.160, .100), J(s * .096, -.150, .105)], [.022, .015, .022], .03)      # la pelle tesa agli angoli
    B((0, -.168, .150), (.076, .036, .110), .010, cut=1)
    c.head = at, M, size
    c.jaw = at + M @ hinge * size, j


def mantle(c, S):
    """Il suo cappotto da domatore, che gli è rimasto sulle spalle: aperto davanti, sfondato dalle vertebre, strappato in fondo."""
    rng = np.random.default_rng(2)
    for n, a in enumerate(np.radians(np.linspace(-98, 98, 17))):
        p, k0 = [], 1.11 + (.03 if n % 3 == 1 else 0) + rng.uniform(0, .015)
        for x in (.965, .91, .84, .76, .68, .60):
            o, up, fw = S(x)
            p.append(o + V(np.sin(a) * S.w(x) * k0, 0, 0) - fw * np.cos(a) * S.d(x) * (k0 + .05))
        low = .42 + (.36 * abs(np.sin(n * 1.9)) ** 1.5 if n not in (0, 16) else .35)
        e = p[-1]
        out, sway = V(e[0], 0, -.25 * np.cos(a)), V(rng.uniform(-.05, .05), 0, rng.uniform(-.04, .03))
        for t in (.25, .5, .75, 1.):
            p.append(V(e[0], e[1] + (low - e[1]) * t, e[2] - .17 * max(np.cos(a), 0) * min(t * 3.2, 1)) + out * .24 * t ** 1.4 + sway * np.sin(t * 5 + n))
        c.tube("coat", p, [.058, .070, .082, .086, .084, .080, .084, .094, .092, .050], k=.085, count=28)
    # il bavero rialzato: lascia libera la gola, perché il collo possa alzarsi
    o, up, fw = S(.955)
    for dd, uu, wob, k in ((0, -.02, 0, 1.), (.045, .07, .01, .85), (.10, .15, .03, .62)):
        ring = []
        for a in np.radians(np.linspace(-122, 122, 13)):
            flat = V(np.sin(a), 0, 0) - fw * np.cos(a)
            ring.append(o + V(np.sin(a) * S.w(.955) * 1.15, 0, 0) - fw * np.cos(a) * S.d(.955) * 1.2 + unit(flat) * dd + up * (uu + wob * np.sin(a * 2.3 + 1)))
        c.tube("coat", ring, np.array([.04, .075] + [.085] * 9 + [.075, .04]) * k, k=.06, count=30)
    for s, w in ((1, .56), (-1, .60)):      # le maniche, rotte prima del gomito
        sh, el = SHOULDER[s], c.joints["fore" + "LR"[s < 0]]
        u = unit(el - sh)
        x = unit(np.cross(u, V(0, .2, 1)))
        y, e = np.cross(u, x), between(sh, el, w)
        c.tube("coat", [sh - u * .10, between(sh, el, .16), between(sh, el, .38), e], [.215, .205, .170, .175], k=.07)
        for n in range(8):
            g = 2 * np.pi * n / 8 + .3
            d, l = x * np.cos(g) + y * np.sin(g), rng.uniform(.10, .30)
            c.tube("coat", [e - u * .08 + d * .135, e + u * l * .5 + d * .150 + V(0, -.02, 0), e + u * l + d * .13 + V(0, -.07 - l * .15, 0)], [.050, .042, .010], k=.03, flat=(d, 1.5))


def breeches(c, S):
    """Quel che resta dei calzoni, e dove passa la cintura. Sopra restano le ossa delle anche e il basso ventre, chiuso."""
    ring = lambda t, k: [S(t)[0] + V(np.sin(a) * S.w(t) * k, 0, np.cos(a) * S.d(t) * k * 1.04) for a in np.linspace(0, 2 * np.pi, 17)[:-1]]
    top, low = ring(.115, 1.05), ring(.02, 1.10)
    for p, q in zip(top, low):
        c.tube("rag", [p, (p + q) / 2, q], [.050, .060, .065], k=.04)
    c.tube("rag", low + [low[0]], [.060] * 17, k=.03)
    rng = np.random.default_rng(4)
    for p in low:
        l, m = .44 * rng.uniform(.55, 1.05), unit(V(p[0], 0, p[2] - low[0][2] * 0))
        c.tube("rag", [p, p + V(0, -l * .5, 0) + m * .05, p + V(0, -l, 0) + m * (.04 + .05 * rng.random())], [.12, .10, .035], k=.05, flat=(m, 2.6))
    c.belt = np.array([S(.125)[0] + V(np.sin(a) * S.w(.125) * 1.20, 0, np.cos(a) * S.d(.125) * 1.28) for a in np.linspace(0, 2 * np.pi, 15)[:-1]])
    for s in (1, -1):
        bone = c.rest("skin", [S(.20)[0] + V(s * .34, .02, -.02), S(.20)[0] + V(s * .30, 0, .16), S(.165)[0] + V(s * .15, -.03, .28)], .004)
        c.tube("skin", bone, [.050, .046, .022], k=.045)


def sculpt():
    c = Clay(GROUPS)
    c.blend.update(nail=.004, coat=.004, rag=.004)
    c.red, c.fibres, c.ends, c.spurs, c.thorns, c.claws, c.sight, c.hands, c.joints = [], [], [], [], [], [], [], {}, {}
    S = torso(c)
    cage(c, S)
    vertebrae(c, S)
    t = [S(x)[0] + S(x)[2] * S.d(x) * k for x, k in ((.8833, .98), (.7833, 1.), (.6833, .96))]
    c.tube("skin", t, [.050, .045, .030], k=.04)      # lo sterno
    belly(c)
    neck(c)
    for s, side in ((1, "L"), (-1, "R")):
        sh = SHOULDER[s]
        el = sh + unit(WAY_UP * V(s, 1, 1)) * UPPER
        wr = el + unit(WAY_LOW * V(s, 1, 1)) * FORE
        c.joints.update({"arm" + side: sh, "fore" + side: el, "hand" + side: wr, "thigh" + side: HIP[s], "shin" + side: KNEE[s], "foot" + side: ANKLE[s]})
        c.ball("skin", sh, (.19, .17, .19), k=.10)
        limb(c, sh, el, wr, 1.)
        o, _up, fw = S(.9)
        b = o - fw * S.d(.9) * .8 + V(s * .14, 0, 0)
        c.tube("skin", [sh - V(0, 0, .08), between(sh, b, .5) + V(0, .06, -.06), b], [.07, .075, .04], k=.06)
        c.tube("skin", [sh + V(0, .06, .10), S(.9333)[0] + V(s * .10, -.02, .14)], [.05, .035], k=.05)
        f = unit(wr - el)
        hand(c, "hand" + side, wr, f, unit(np.cross(f, V(1, 0, 0))), -s, 1.17, (8, 26, 30), 1.35, (.85, -.22, .50), (1.07, 1.22, 1.16, .97))
        kn, an = KNEE[s], ANKLE[s]
        limb(c, HIP[s], kn, an, 1.12)
        z = unit(V(s * .30, 0, 1))      # il piede è una mano, appoggiata a terra
        hand(c, "foot" + side, an, unit(z + V(0, -.10, 0)), V(0, 1, .12), -s, 1.22, (-8, 22, 26), 1.35, (.95, .12, .42), (1.02, 1.18, 1.10, .92))
        c.ball("skin", an - z * .07 - V(0, .03, 0), (.075, .070, .10), k=.05)
        c.tube("skin", [an + V(0, .10, 0) + z * .05, an + z * .22 + V(0, .035, 0)], [.05, .035], k=.05)
    face(c)
    mantle(c, S)
    breeches(c, S)
    c.noise("skin", .010, 5.)
    c.noise("skin", .0030, 30., fine=1)
    c.veins("skin", .0050, 7., fine=1, sharp=24.)
    c.noise("rag", .010, 12.)
    c.noise("rag", .003, 40., fine=1)
    c.spine = S
    return c
