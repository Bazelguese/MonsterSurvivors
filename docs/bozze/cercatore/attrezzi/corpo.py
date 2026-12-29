"""Tre corpi per Il Cercatore, scolpiti. Y in alto, davanti +Z, terreno a 0."""
import sys
sys.path.insert(0, "/home/user/MonsterSurvivors/tools")
from sculpt_core import *
G = ["skin", "nail", "rag", "belt", "eye", "tooth"]
COL = dict(skin=(158, 156, 128), nail=(70, 58, 44), rag=(62, 60, 66), belt=(110, 74, 40), eye=(255, 40, 24), tooth=(210, 196, 160))
F2 = np.diag([-1., 1, 1])
L = lambda a, b, t: np.asarray(a, float) + (np.asarray(b, float) - np.asarray(a, float)) * t


def new():
    c = Clay(G); c.blend.update(nail=.004, rag=.004, belt=.003, eye=0., tooth=.004); c.eyes = []; c.hollow = []; c.joints = []; c.limbs = []; c.bones = []; c.palms = []; return c


def digit(c, p, r, nail=True, back=None):
    """Un dito: passa dai punti dati, con le nocche; l'unghia sul dorso."""
    p = [np.array(x, float) for x in p]; n = len(p); road = np.vstack([np.linspace(p[i], p[i + 1], 5)[:-1] for i in range(n - 1)] + [p[-1][None]]); s = np.linspace(0, n - 1, len(road))
    c.tube("skin", road, r * (1 - .13 * np.sin(np.pi * (s % 1)) ** 2) * np.interp(s, range(n), np.linspace(1.12, .72, n)), k=r * .55, count=len(road))
    for i in range(1, n - 1): c.ball("skin", p[i], r * (1.16 - .08 * i), k=r * .5)
    c.joints += [(x, r * 2.2) for x in p[:-1]]; c.bones += [(p[i], p[i + 1], r * 1.35) for i in range(n - 1)]; d = unit(p[-1] - p[-2]); b = V(0, 1, 0) if back is None else np.array(back, float); b = unit(b - d * (b @ d))
    if nail: c.tube("nail", [p[-1] - d * r * .7 + b * r * .35, p[-1] + d * r * .5 + b * r * .38, p[-1] + d * r * 1.5 + b * r * .05], [r * .46, r * .50, r * .12], k=0, count=5, flat=(b, 1.5))


def hand(c, wrist, way, back, s, size=1., bends=(10, 34, 44), spread=1., thumb=(.75, -.25, .55), longer=(1.0, 1.12, 1.06, .86)):
    """Una mano da persona, ma lunga: way = dove puntano le dita, back = il dorso, s = destra o sinistra."""
    z = unit(way); y = unit(np.array(back, float) - z * (np.array(back, float) @ z)); x = np.cross(y, z) * s; q = lambda a, b, e: np.array(wrist, float) + (x * a + y * b + z * e) * size
    c.palms.append(q(0, 0, .2)); c.bones.append((q(0, .02, 0), q(0, .02, .28), .125 * size)); c.ball("skin", q(0, .0, .15), (.125 * size, .055 * size, .165 * size), np.stack([x, y, z], 1) if np.linalg.det(np.stack([x, y, z], 1)) > 0 else np.stack([-x, y, z], 1), k=.05 * size)
    for i, (a, l) in enumerate(zip((.098, .035, -.030, -.092), longer)):
        o = (a * 2.1 * spread) ; base = q(a, .006, .27 - .018 * abs(i - 1.3)); pts, ang = [base], 0.
        for k, seg in enumerate((.17, .125, .095)): ang += np.radians(bends[k] + (i - 1.5) * 3); pts.append(pts[-1] + (x * o * np.cos(ang) + z * np.cos(ang) - y * np.sin(ang)) * seg * l * size)
        digit(c, pts, .036 * size, back=y); c.tube("skin", [q(a * .4, .035, .04), q(a * .9, .040, .16), base + y * .018 * size], [.012 * size, .015 * size, .018 * size], k=.022 * size)
    t = x * thumb[0] + y * thumb[1] + z * thumb[2]; b = q(.10, -.015, .07); u = unit(t); v = unit(unit(t) + z * .7 - y * .25); digit(c, [b, b + u * .15 * size, b + u * .15 * size + v * .125 * size, b + u * .15 * size + v * .125 * size + unit(v - y * .3) * .085 * size], .041 * size, back=y)


def foot(c, ankle, way, s, size=1.):
    z = unit(V(way[0], 0, way[2])); x = np.cross(V(0, 1, 0), z) * s; a = np.array(ankle, float); g = V(a[0], 0, a[2]); q = lambda u, v, w: g + (x * u + z * w) * size + V(0, v * size, 0)
    c.tube("skin", [a, q(0, .10, .02), q(0, .085, .18), q(0, .055, .34)], [.075 * size, .085 * size, .072 * size, .060 * size], k=.05 * size, flat=(V(0, 1, 0), 1.25)); c.ball("skin", q(0, .055, -.10), (.062 * size, .055 * size, .075 * size), k=.05 * size)
    for i, (u, l) in enumerate(((-.095, 1.15), (-.040, 1.05), (.012, 1.), (.060, .9), (.102, .75))): digit(c, [q(u, .055, .34 - .02 * i), q(u * 1.35, .085, .34 + .12 * l), q(u * 1.5, .030, .34 + .23 * l)], (.040 if i == 0 else .030) * size); c.tube("skin", [q(u * .3, .125, .10), q(u * .9, .075, .33)], [.012 * size, .016 * size], k=.02 * size)


def arm(c, sh, el, wr, fat=1.):
    """Braccio magro: si contano ossa e tendini."""
    sh, el, wr = (np.array(x, float) for x in (sh, el, wr)); c.joints += [(el, .24), (wr, .15), (sh, .22)]; c.limbs.append((el, wr + unit(wr - el) * .35)); c.bones += [(sh, el, .17), (el, wr, .15)]; u, f = unit(el - sh), unit(wr - el); out = unit(u - f)
    c.ball("skin", sh, .165 * fat, k=.12); c.tube("skin", [sh, L(sh, el, .35), L(sh, el, .75), el], [.135 * fat, .112 * fat, .078 * fat, .082 * fat], k=.09)
    c.ball("skin", el + out * .035, .078 * fat, k=.045); c.tube("skin", [el, L(el, wr, .28), L(el, wr, .7), wr], [.080 * fat, .098 * fat, .060 * fat, .052 * fat], k=.06)
    side = unit(np.cross(u, f)) if np.linalg.norm(np.cross(u, f)) > .05 else V(1, 0, 0)
    c.tube("skin", [L(sh, el, .15) - out * .05, L(sh, el, .5) - out * .075, L(sh, el, .9) - out * .03], [.05 * fat, .062 * fat, .024], k=.05)      # il muscolo
    for q in (-1, 1): c.tube("skin", [L(el, wr, .35) + side * q * .045 * fat, L(el, wr, .97) + side * q * .032 * fat], [.030, .017], k=.035)
    c.ball("skin", wr + side * .035, .036, k=.03)


def leg(c, hip, kn, an, fat=1.):
    hip, kn, an = (np.array(x, float) for x in (hip, kn, an)); c.joints += [(kn, .26), (an, .14)]; c.limbs.append((kn, an + unit(an - kn) * .1)); c.bones += [(hip, kn, .20), (kn, an, .16)]; u, f = unit(kn - hip), unit(an - kn); out = unit(u - f)
    c.tube("skin", [hip, L(hip, kn, .35), L(hip, kn, .78), kn], [.20 * fat, .175 * fat, .112 * fat, .105 * fat], k=.10); c.ball("skin", kn + out * .055, (.092, .092, .092), k=.045)
    c.tube("skin", [kn, L(kn, an, .3) - out * .045, L(kn, an, .72), an], [.100 * fat, .108 * fat, .066 * fat, .060 * fat], k=.07); c.tube("skin", [L(kn, an, .06) + out * .055, L(kn, an, .5) + out * .055, L(kn, an, .95) + out * .035], [.034, .024, .02], k=.035)
    c.tube("skin", [L(hip, kn, .3) + out * .09, L(hip, kn, .92) + out * .05], [.045, .025], k=.06)


def neck(c, pts, radii, n=40, ridge=None, fold=True):
    """Il collo lunghissimo: vertebre sul dorso della curva, tendini, pelle a pieghe dove si piega."""
    q = curve(pts, n); R = curve([[r] for r in radii], n)[:, 0]; t = np.gradient(q, axis=0); t /= np.linalg.norm(t, axis=1, keepdims=True)
    up = np.zeros_like(q); w = np.array(ridge if ridge is not None else (0, 1, -.3), float)
    for i in range(n): w = unit(w - t[i] * (w @ t[i])); up[i] = w
    c.tube("skin", q, R * .90, k=.09, count=n); x = np.cross(t, up); at = lambda i, a, m: q[i] + (np.sin(np.radians(a)) * x[i] + np.cos(np.radians(a)) * up[i]) * R[i] * m
    rng = np.random.default_rng(n)
    # i tendini: corrono di traverso, compaiono e spariscono; la gola sta sotto
    for i0, i1, a0, a1, r in [(i, min(i + rng.integers(12, 20), n - 1), rng.choice((-1, 1)) * rng.uniform(70, 100), 0, rng.uniform(.20, .30)) for i in range(0, n - 8, 5)]:
        a1 = np.sign(a0) * rng.uniform(125, 160); m = np.linspace(0, 1, 6); c.tube("skin", [at(int(round(i0 + (i1 - i0) * u)), a0 + (a1 - a0) * u, .87 - .10 * abs(2 * u - 1) ** 3) for u in m], [r * R[i0] * w for w in (.4, .9, 1., 1., .9, .4)], k=.03)
    c.tube("skin", [at(i, 180, .84) for i in list(range(0, n - 1, 3)) + [n - 1]], [.34 * R[i] for i in list(range(0, n - 1, 3)) + [n - 1]], k=.04)
    d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]; l = .10; c.knobs = getattr(c, "knobs", [])
    while l < d[-1] - .05:      # le vertebre: una spina bassa e due ali, mai uguali
        i = int(np.searchsorted(d, l)); r = R[i] * rng.uniform(.85, 1.15); o = rng.uniform(-7, 7); c.tube("skin", [at(i, o - 38, .82), at(i, o, .95), at(i, o + 38, .82)], [r * .14, r * .24, r * .14], k=.035, count=7); c.ball("skin", at(i, o, .98) - t[i] * r * .1, (r * .19,) * 3, k=.045); c.knobs.append((at(i, o, 1.06), r * .30)); l += rng.uniform(.13, .185)
    c.necks = getattr(c, "necks", []) + [(q, R)]
    if fold:
        for i in range(4, n - 2, 6):
            if np.linalg.norm(t[min(i + 2, n - 1)] - t[max(i - 2, 0)]) > .22: c.waves("skin", .0045, t[i], .075, at(i, 180, .8), R[i] * 1.6, .5, .7)
    return q, R, t


def face(c, at, M, size, mouth=1.):
    """Il volto che spinge da dentro: ossa sotto un telo di pelle tirata. Zigomi e arcate sporgono, il resto si incava."""
    q = lambda x, y, z: np.array(at, float) + M @ V(x, y, z) * size; B = lambda p, r, kk=.09, **o: c.ball("skin", q(*p), tuple(np.array(r) * size), M, k=kk * size, **o); T = lambda p, r, kk=.06, **o: c.tube("skin", [q(*a) for a in p], np.array(r) * size, k=kk * size, **o)
    B((0, .12, .0), (.29, .34, .29), .14); B((0, -.24, .02), (.205, .24, .25), .12)
    T([(-.235, .060, .14), (-.17, .125, .235), (-.07, .118, .290), (0, .098, .292), (.07, .118, .290), (.17, .125, .235), (.235, .060, .14)], [.030, .042, .044, .040, .044, .042, .030])
    T([(0, .10, .275), (0, .02, .305), (0, -.055, .335), (0, -.085, .325)], [.028, .026, .032, .030], .05); B((0, -.080, .295), (.052, .026, .035), .035)
    for s in (1, -1):
        T([(s * .245, .02, .08), (s * .205, -.045, .195), (s * .115, -.075, .245)], [.034, .046, .026]); T([(s * .235, -.12, .05), (s * .195, -.30, .09), (s * .105, -.435, .165), (0, -.462, .185)], [.030, .040, .042, .046])
        B((s * .165, -.19, .290), (.050, .110, .070), .10, cut=1); B((s * .112, .030, .318), (.080, .056, .064), .05, cut=1); B((s * .055, -.02, .33), (.022, .05, .03), .04, cut=1)
    B((0, -.255, .330), (.092, .120 * mouth, .092), .06, cut=1)
    T([(-.098, -.255, .222), (-.066, -.150, .262), (0, -.122, .276), (.066, -.150, .262), (.098, -.255, .222)], [.017, .021, .022, .021, .017], .035); T([(-.098, -.255, .222), (-.068, -.375, .228), (0, -.408, .232), (.068, -.375, .228), (.098, -.255, .222)], [.017, .022, .024, .022, .017], .035)
    for i in range(6): x = -.062 + .025 * i; T([(x, -.158 - .02 * abs(i - 2.5) / 2.5, .225 - 1.6 * x * x), (x, -.205, .214 - 1.6 * x * x)], [.014, .010], .012)      # i denti, che si indovinano
    T([(.0, -.215, .200), (.02, -.30, .205), (.0, -.36, .20)], [.010, .008, .008], .03)
    return q


def skirt(c, ring, drop, seed=3, r=.055):
    """Quel che resta dei calzoni: una fascia attorno ai fianchi e lembi che pendono, strappati."""
    rng = np.random.default_rng(seed); ring = [np.array(p, float) for p in ring]; n = len(ring); c.tube("rag", ring + [ring[0]], [r * 1.5] * (n + 1), k=.03)
    for i, p in enumerate(ring):
        l = drop * rng.uniform(.55, 1.05); m = unit(V(p[0], 0, p[2] - ring[0][2] * 0)); c.tube("rag", [p, p + V(0, -l * .5, 0) + m * .05, p + V(0, -l, 0) + m * (.04 + .05 * rng.random())], [.12, .10, .035], k=.05, flat=(m, 2.6))


def finish(c, veins=()):
    c.noise("skin", .010, 5.); c.noise("skin", .0030, 30., fine=1); c.veins("skin", .0050, 7., fine=1, sharp=24.); c.noise("rag", .010, 12.); c.noise("rag", .003, 40., fine=1); return c


def ribs(c, spine, wide, deep, rows, side_from=10, reach=150, r=.034, front=1.):
    """Le costole di una gabbia lungo la schiena data: spine(t) -> (centro, su, davanti)."""
    for t, w, d, end in rows:
        o, up, fw = spine(t); w, d = w * spine.w(t) * .955, d * spine.d(t) * .95
        for s in (1, -1):
            pts = []
            for a in np.linspace(side_from, end, 8): A = np.radians(a); pts.append(o + V(1, 0, 0) * s * np.sin(A) * w * wide - fw * np.cos(A) * d * deep - up * .13 * (a / 90) ** 1.2 * front)
            c.tube("skin", pts, [r * .7, r, r * 1.05, r * 1.05, r, r, r * .8, r * .4], k=.045)


def torso(c, S, W, D, n=17):
    """Il busto: tante fette ovali lungo la schiena. S punti, W larghezze, D spessori. Torna spine(t)."""
    q = curve(S, 60); w, d = curve([[x] for x in W], 60)[:, 0], curve([[x] for x in D], 60)[:, 0]; t = np.gradient(q, axis=0); t /= np.linalg.norm(t, axis=1, keepdims=True)
    for i in np.linspace(0, 59, n).round().astype(int):
        up = t[i]; fw = unit(np.cross(V(1, 0, 0), up)); M = np.stack([V(1, 0, 0), up, fw], 1); h = np.linalg.norm(q[min(i + 4, 59)] - q[max(i - 4, 0)]) * .55; c.ball("skin", q[i], (w[i], h, d[i]), M, k=.10)
    def spine(x): i = int(round(x * 59)); up = t[i]; return q[i], up, unit(np.cross(V(1, 0, 0), up))
    spine.w, spine.d = (lambda x: w[int(round(x * 59))]), (lambda x: d[int(round(x * 59))]); return spine


def backbone(c, spine, a, b, n, r=.055, out=.95):
    for x in np.linspace(a, b, n): o, up, fw = spine(x); p = o - fw * spine.d(x) * out; c.tube("skin", [p - up * .02, p - fw * .055 - up * .035], [r, r * .55], k=.05, count=4); c.knobs = getattr(c, "knobs", []) + [(p - fw * .07 - up * .035, r)]


def shoulders(c, spine, x, sh, r=.05):
    """Scapole e clavicole: le ossa che tengono le braccia."""
    o, up, fw = spine(x)
    for s in (1, -1):
        S = np.array(sh, float) * [s, 1, 1]; c.tube("skin", [o + fw * spine.d(x) * .9, L(o + fw * spine.d(x) * .9, S, .5) + fw * .06 + up * .03, S + fw * .05], [r * .7, r * .8, r], k=.05)
        a = o - fw * spine.d(x) * .82 + V(s * .16, 0, 0); c.tube("skin", [S - fw * .06, a + up * .06 + V(s * .10, 0, 0), a - up * .40], [r * 1.1, r * 1.2, r * .7], k=.06); c.ball("skin", L(S, a - up * .2, .55), (.16, .16, .07), np.stack([V(1, 0, 0), up, fw], 1), k=.07)


def accucciato():
    """A: in ginocchio su sé stesso, le mani tengono aperta la pancia e il collo ci scompare dentro."""
    c = new(); S = torso(c, [(0, .80, -.50), (0, 1.22, -.72), (0, 1.75, -.86), (0, 2.35, -.74), (0, 2.80, -.36), (0, 2.92, .02)], [.33, .27, .40, .56, .52, .25], [.27, .21, .33, .42, .36, .20])
    ribs(c, S, 1.0, 1.02, [(.84, .90, .95, 150), (.76, 1., 1., 158), (.68, 1., 1., 160), (.60, 1.02, 1.02, 156), (.52, 1.05, 1.04, 148), (.45, 1.08, 1.05, 134), (.385, 1.12, 1.05, 116)]); backbone(c, S, .06, .97, 15)
    shoulders(c, S, .86, (.60, 2.74, -.30)); o, up, fw = S(.27); b = V(0, 1.30, -.42)
    c.tube("skin", [(0, .86, -.22), (0, 1.02, -.18), (0, 1.62, -.34)], [.24, .26, .20], k=.12, flat=(V(1, 0, 0), .8))
    M = rot(8, 0, 0); hole = V(0, 1.32, -.10); R = V(.33, .47, .34); c.ball("skin", hole, tuple(R + [.075, .09, .02]), M, k=.09); c.ball("skin", hole + V(0, 0, .10), tuple(R), M, k=.05, cut=1); c.hollow.append((hole + V(0, 0, .02), R * 1.10, M))
    c.ball("skin", hole + V(0, 0, .30), (.28, .41, .25), M, k=.04, cut=1)
    for a in np.linspace(0, 360, 17)[:-1]:      # il labbro: pelle secca arricciata, tirata in fuori dove la tengono le dita
        A = np.radians(a); A2 = np.radians(a + 22.5); e = lambda B: hole + M @ V(np.sin(B) * (.350 + .06 * abs(np.sin(B)) ** 3), np.cos(B) * .490, .13 - .07 * np.cos(B) ** 2 + .07 * abs(np.sin(B)) ** 6); c.tube("skin", [e(A), e((A + A2) / 2) + V(0, 0, .018 * np.sin(a * 3.1)), e(A2)], [.040, .050 + .010 * np.sin(a * 1.7), .040], k=.03, count=5)
    neck(c, [(0, 2.80, -.10), (0, 2.96, .22), (.10, 2.92, .60), (.34, 2.52, .92), (.42, 1.92, .98), (.27, 1.40, .84), (.09, 1.17, .42), (.02, 1.18, -.08)], [.21, .185, .165, .155, .150, .150, .160, .17], 42, (0, 1, -.2))
    for s in (1, -1):
        leg(c, (s * .24, .86, -.46), (s * 1.12, 1.34, .42), (s * .92, .13, .12)); foot(c, (s * .92, .13, .12), (s * .35, 0, 1), s, 1.05)
        w = V(s * .71, 1.44, .28); arm(c, (s * .60, 2.72, -.28), (s * 1.42, 2.12, -.10), w); hand(c, w, V(-s * .80, -.10, -.42), V(s * .30, .10, 1), -s, .95, (4, 26, 40), 1.25, thumb=(.8, -.1, .55))
    skirt(c, [(np.sin(a) * .37, .74 + .03 * np.cos(a), -.42 + np.cos(a) * .33) for a in np.linspace(0, 2 * np.pi, 13)[:-1]], .55)
    c.tube("belt", [(np.sin(a) * .40, .80 + .03 * np.cos(a), -.42 + np.cos(a) * .36) for a in np.linspace(0, 2 * np.pi, 15)], [.040] * 15, k=0, flat=(V(0, 1, 0), .6)); c.view = ((0, 1.6, 0), 3.0)
    for s in (1, -1): c.ball("eye", hole + M @ V(s * .095 - .07, .185, -.10), .042, k=0); c.eyes.append(hole + M @ V(s * .095 - .07, .185, -.10))
    return finish(c)


def pieno():
    """B: seduto, abbraccia una pancia enorme e chiusa; da dentro il suo volto spinge contro la pelle."""
    c = new(); S = torso(c, [(0, .42, -.50), (0, .85, -.80), (0, 1.45, -.98), (0, 2.05, -.84), (0, 2.48, -.42), (0, 2.58, -.04)], [.36, .32, .38, .50, .48, .24], [.30, .28, .33, .40, .34, .20])
    ribs(c, S, 1.0, 1.02, [(.84, .9, .95, 140), (.75, 1., 1., 142), (.66, 1., 1., 136), (.57, 1.02, 1.02, 126), (.48, 1.05, 1.04, 112), (.40, 1.08, 1.05, 96)]); backbone(c, S, .06, .97, 14); shoulders(c, S, .86, (.56, 2.42, -.34))
    c.ball("skin", (.02, 1.10, -.02), (.70, .76, .70), rot(8, 0, -6), k=.18); c.ball("skin", (-.02, .62, .14), (.84, .56, .74), rot(0, 0, 4), k=.20); c.ball("skin", (.30, 1.36, .06), (.40, .42, .42), k=.16); c.ball("skin", (-.40, .40, .20), (.50, .34, .52), k=.16); c.ball("skin", (.38, .34, .22), (.46, .29, .50), k=.16); c.tube("skin", [(0, 1.75, -.42), (0, 1.55, -.05)], [.40, .42], k=.2)
    F = rot(2, 6, -9); f = V(.0, 1.02, .50); K = 1.36; face(c, f, F, K, 1.25); c.face_at = (f, F, K)
    for a, l in ((200, .34), (232, .42), (128, .36), (160, .30), (262, .36), (98, .34), (290, .3), (70, .3)):      # le pieghe della pelle tirata attorno al volto
        A = np.radians(a); d = V(np.sin(A), np.cos(A), 0); p0 = f + V(d[0] * .42, d[1] * .60, .30); p1 = f + V(d[0] * (.42 + l), d[1] * (.60 + l * .8), .30 - l * .9); pts = c.rest("skin", [L(p0, p1, t) for t in np.linspace(0, 1, 5)], -.004); c.tube("skin", pts, [.012, .022, .020, .014, .006], k=.035)
    for y, z, a, l in ((.30, .70, .010, .095), (1.62, .30, .008, .080)): c.waves("skin", a, (0, 1, .15), l, (0, y, z), .55, .5, .6)
    m = V(0, 1.72, .36); w = unit(V(0, .55, .85)); c.ball("skin", m + V(0, -.02, -.02), (.27, .13, .25), rot(-25, 0, 0), k=.09); c.ball("skin", m + w * .10, (.185, .20, .185), k=.05, cut=1); c.hollow.append((m + w * .06, V(.20, .19, .20), np.eye(3)))
    neck(c, [(0, 2.46, -.18), (0, 2.66, .14), (.04, 2.74, .56), (.10, 2.52, .90), (.08, 2.16, .88), (.02, 1.86, .58), (0, 1.66, .30), (0, 1.48, .16)], [.20, .175, .158, .150, .150, .158, .165, .17], 38, (0, 1, -.2))
    for a in np.linspace(0, 360, 15)[:-1]: A, B = np.radians(a), np.radians(a + 25.7); e = lambda q: m + rot(-33, 0, 0) @ V(np.sin(q) * .235, .02, np.cos(q) * .215); c.tube("skin", [e(A), e((A + B) / 2) + w * .018 * np.sin(a * 2.3), e(B)], [.034, .044, .034], k=.03, count=5)
    for s in (1, -1):
        leg(c, (s * .34, .46, -.30), (s * 1.18, 1.06, .52), (s * .74, .13, 1.02), 1.0); foot(c, (s * .74, .13, 1.02), (s * .30, 0, 1), s, 1.05)
    arm(c, (.56, 2.42, -.34), (1.34, 1.72, -.02), (.98, 1.05, .46)); hand(c, (.98, 1.05, .46), V(-.72, .10, .52), V(.62, .05, .75), -1, .98, (12, 24, 24), 1.2, thumb=(.8, -.05, .5))
    arm(c, (-.56, 2.42, -.34), (-1.36, 1.62, .0), (-.94, .70, .52)); hand(c, (-.94, .70, .52), V(.80, -.22, .42), V(-.55, -.1, .80), 1, .98, (12, 24, 24), 1.2, thumb=(.8, -.05, .5))
    skirt(c, [(np.sin(a) * .58, .36, -.18 + np.cos(a) * .46) for a in np.linspace(0, 2 * np.pi, 15)[:-1]], .30); c.view = ((0, 1.35, 0), 2.9)
    for s in (1, -1): p = f + F @ V(s * .112, .026, .238) * K; c.ball("eye", p, (.040, .022, .030), F, k=0); c.eyes.append(p)
    return finish(c)


def cappio():
    """C: in piedi, altissimo; il collo gli fa un giro attorno alla vita, come un cappio, prima di rientrare."""
    c = new(); S = torso(c, [(0, 2.02, -.10), (0, 2.42, -.24), (0, 2.90, -.34), (0, 3.42, -.20), (0, 3.80, .14), (0, 3.86, .46)], [.27, .20, .30, .43, .42, .21], [.22, .165, .26, .33, .29, .17])
    ribs(c, S, 1.0, 1.02, [(.85, .9, .95, 150), (.77, 1., 1., 158), (.69, 1., 1., 158), (.61, 1.02, 1.02, 150), (.53, 1.05, 1.04, 140), (.46, 1.08, 1.05, 124)], r=.030); backbone(c, S, .06, .97, 15, .046); shoulders(c, S, .87, (.50, 3.72, .16), .042)
    m = V(0, 2.44, .02); M = rot(4, 0, 0); c.ball("skin", m, (.255, .39, .20), M, k=.09); c.ball("skin", m + V(0, 0, .15), (.180, .295, .20), M, k=.04, cut=1); c.hollow.append((m + V(0, 0, .10), V(.195, .31, .20), M))
    for a in np.linspace(0, 360, 15)[:-1]: A, B = np.radians(a), np.radians(a + 25.7); e = lambda q: m + M @ V(np.sin(q) * .210, np.cos(q) * .330, .165 - .03 * np.cos(q) ** 2); c.tube("skin", [e(A), e((A + B) / 2) + V(0, 0, .014 * np.sin(a * 2.3)), e(B)], [.028, .037, .028], k=.024, count=5)
    neck(c, [(0, 3.76, .34), (.03, 3.90, .70), (.34, 3.72, .98), (.70, 3.20, .84), (.80, 2.74, .22), (.58, 2.52, -.50), (0, 2.42, -.80), (-.58, 2.32, -.56), (-.80, 2.14, .02), (-.62, 1.98, .56), (-.14, 1.98, .78), (.05, 2.22, .52), (0, 2.34, -.04)], [.19, .165, .155, .150, .145, .142, .142, .142, .142, .142, .145, .145, .15], 70, (0, 1, -.2))
    for s in (1, -1):
        kn = V(s * .34, 1.12, .26); an = V(s * .30, .13, -.10 if s > 0 else -.02); leg(c, (s * .20, 2.02, -.10), kn, an, .82); foot(c, an, (s * .22, 0, 1), s, .98)
    arm(c, (.50, 3.72, .16), (.94, 2.52, -.02), (.92, 1.18, .42), .86); hand(c, (.92, 1.18, .42), V(.05, -1, .22), V(.55, .1, -.8), 1, 1.12, (6, 14, 18), 1.3, longer=(1.2, 1.35, 1.28, 1.05))
    arm(c, (-.50, 3.72, .16), (-1.02, 2.62, .30), (-.96, 1.60, 1.10), .86); hand(c, (-.96, 1.60, 1.10), V(.05, -.35, 1), V(0, 1, .3), -1, 1.12, (-4, 16, 22), 1.45, longer=(1.2, 1.35, 1.28, 1.05))
    skirt(c, [(np.sin(a) * .29, 2.02, -.10 + np.cos(a) * .25) for a in np.linspace(0, 2 * np.pi, 12)[:-1]], .78, r=.045); c.tube("belt", [(np.sin(a) * .315, 2.09, -.10 + np.cos(a) * .265) for a in np.linspace(0, 2 * np.pi, 15)], [.034] * 15, k=0, flat=(V(0, 1, 0), .6)); c.view = ((0, 1.95, 0), 4.0)
    for s in (1, -1): p = m + M @ V(s * .062, .185, .02); c.ball("eye", p, .032, k=0); c.eyes.append(p)
    return finish(c)


BODIES = dict(a=accucciato, b=pieno, c=cappio)


def look(name, step=.026, target=None, size=430, eyes=((25, 8), (0, 4), (78, 6), (155, 12))):
    c = BODIES[name](); v, f = mesh(c, (-2.4, -.15, -1.7), (2.4, 4.6, 2.3), step)
    if target: v, f = light(v, f, target)
    form = dressed(c, (v, f)); at, h = c.view; at = np.array(at, float); row = []
    for a, e in eyes: A, E = np.radians(a), np.radians(e); row.append(together([c], [form], at + V(np.sin(A) * np.cos(E), np.sin(E), np.cos(A) * np.cos(E)) * h * 2.9, at, size, int(size * 1.15), 24, COL))
    return np.hstack(row)


if __name__ == "__main__":
    from PIL import Image
    for n in sys.argv[2:]: Image.fromarray(look(n, float(sys.argv[1]))).save("/tmp/claude-0/s/012365472080/scratchpad/cer/%s.jpg" % n, quality=88)
