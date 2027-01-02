"""Il Cercatore, quello della prima tavola, scolpito per bene. p = prima di metà vita, q = dopo."""
from corpo import *
import corpo as K0
GR = ["skin", "nail", "rag", "belt", "eye", "bone", "brass", "coat", "collar", "beast", "skin2"]
COL.update(bone=(206, 190, 158), brass=(170, 120, 50), coat=(58, 76, 82), collar=(140, 70, 50), beast=(50, 40, 62), skin2=(158, 156, 128))


def new():
    c = Clay(GR); c.blend.update(nail=.004, rag=.004, belt=.003, eye=0., bone=.010, brass=.002, coat=.004, collar=.002, beast=.02, skin2=.003); c.eyes = []; c.hollow = []; c.joints = []; c.limbs = []; c.bones = []; c.palms = []; c.knobs = []; c.spurs = []; c.lips = []; c.cage = []; c.rings = []; c.tags = []; return c


def spur(c, at, way, r=.085, long=.30, bend=(0, -.05, 0)):
    """L'osso che buca la pelle al gomito e al ginocchio."""
    at, w = np.array(at, float), unit(way); b = np.array(bend, float); c.tube("skin", [at - w * .06, at + w * .06], [r * 1.25, r * .96], k=.06)
    c.tube("bone", [at, at + w * long * .45 + b * .3, at + w * long + b], [r * .86, r * .52, r * .07], k=0, count=7); c.spurs.append((at + w * .05, r * 1.6))


def limb(c, sh, el, wr, fat=1., tip=(.082, .40)):
    """Braccio o gamba: due ossa lunghe con poca pelle, i tendini tirati, lo sperone al gomito."""
    sh, el, wr = (np.array(x, float) for x in (sh, el, wr)); u, f = unit(el - sh), unit(wr - el); out = unit(u - f); side = unit(np.cross(u, f)); c.joints += [(el, .26), (wr, .16)]; c.limbs.append((el, wr + f * .35)); c.bones += [(sh, el, .16), (el, wr, .14)]
    c.tube("skin", [sh, L(sh, el, .22) + out * .02, L(sh, el, .55), L(sh, el, .86), el], np.array([.140, .112, .078, .062, .086]) * fat, k=.07)
    c.tube("skin", [el, L(el, wr, .10), L(el, wr, .30) + out * .015, L(el, wr, .72), wr], np.array([.092, .064, .070, .040, .054]) * fat, k=.05)
    c.tube("skin", [L(sh, el, .12) - out * .07 * fat, L(sh, el, .42) - out * .095 * fat, L(sh, el, .80) - out * .05 * fat], np.array([.050, .064, .022]) * fat, k=.022); c.tube("skin", [L(sh, el, .10) + out * .06 * fat, L(sh, el, .38) + out * .080 * fat, L(sh, el, .84) + out * .05 * fat], np.array([.040, .050, .020]) * fat, k=.020)
    for q in (-1, 1): c.tube("skin", [L(el, wr, .02) + side * q * .050 * fat, L(el, wr, .22) + side * q * .066 * fat - out * .02 * q, L(el, wr, .55) + side * q * .048 * fat, L(el, wr, .97) + side * q * .036 * fat], np.array([.034, .044, .030, .022]) * fat, k=.016)
    c.tube("skin", [L(el, wr, .05) - out * .05 * fat, L(el, wr, .5) - out * .062 * fat, L(el, wr, .95) - out * .035 * fat], np.array([.026, .020, .013]) * fat, k=.026); c.ball("skin", wr + side * .030 * fat, .040 * fat, k=.03)
    spur(c, el + out * .06 * fat, unit(out + .15 * u), tip[0] * fat, tip[1])


def paw(c, an, s, turn=.35, size=1.):
    """Il piede: dita da mano, appoggiate a terra, col dorso alto."""
    an = np.array(an, float); z = unit(V(s * turn, 0, 1)); hand(c, an + V(0, .0, 0), unit(z + V(0, -.10, 0)), V(0, 1, .12), -s, 1.22 * size, (-8, 26, 30), 1.35, thumb=(.95, -.12, .42), longer=(1.02, 1.18, 1.10, .92)); c.ball("skin", an - z * .07 - V(0, .03, 0), (.075, .070, .10), k=.05); c.tube("skin", [an + V(0, .10, 0) + z * .05, an + z * .22 * size + V(0, .035, 0)], [.05, .035], k=.05)


def cage(c, S, rows, r=.047):
    """Il torace: costole vere, staccate, con la pelle che ci cade in mezzo; davanti si fermano e lasciano un solco."""
    todo = []
    for t, w, d, end, drop in rows:
        o, up, fw = S(t); W_, D_ = S.w(t) * w, S.d(t) * d
        for s in (1, -1):
            p = [o + V(1, 0, 0) * s * np.sin(np.radians(a)) * W_ - fw * np.cos(np.radians(a)) * D_ - up * drop * (a / 90) ** 1.3 for a in np.linspace(14, end + 26, 11)]
            todo.append(p)
    c.cage = []; flat = c.rest("skin", [x for p in todo for x in p], .006).reshape(len(todo), 11, 3)
    for p in flat: c.tube("skin", p, r * np.array([.8, 1., 1.05, 1.08, 1.10, 1.10, 1.06, 1., .95, .85, .55]), k=.018, count=31)
    for i in range(0, len(todo) - 2, 2):      # in mezzo la pelle cade dentro
        for s in (0, 1): m = (flat[i + s] + flat[i + s + 2]) / 2; c.tube("skin", c.rest("skin", m[1:-1], .012), [.012, .030, .034, .034, .034, .034, .034, .030, .012], k=.030, cut=1)
    for p in flat:
        for s in (1,):
            c.cage.append((np.array(p), r))


def mouthful(c, at, M, R, teeth, eyes, hold=(.0, .0), out=.0):
    """La pancia aperta: bordo secco e arricciato, le ultime costole che si chiudono come dita, il buio, gli occhi."""
    at = np.array(at, float); q = lambda x, y, z: at + M @ V(x, y, z); Rx, Ry, Rz = R
    c.ball("skin", q(0, 0, -.06), (Rx + .085, Ry + .10, Rz + .02), M, k=.10); c.ball("skin", q(0, 0, .06), (Rx, Ry, Rz), M, k=.03, cut=1); c.ball("skin", q(0, 0, .30), (Rx * .97, Ry * .96, .30), M, k=.03, cut=1); c.hollow.append((q(0, 0, .02), V(Rx, Ry, Rz) * 1.06, M))
    lip = lambda B: q(np.sin(B) * (Rx + .015 + hold[0] * np.exp(-((np.cos(B) - hold[1]) / .30) ** 2)), np.cos(B) * (Ry + .02), .13 - .10 * np.cos(B) ** 2 + .035 * np.sin(B) ** 2)
    N = 26; rng = np.random.default_rng(5)
    for i in range(N): a, b = 2 * np.pi * i / N, 2 * np.pi * (i + 1) / N; m = (a + b) / 2; c.tube("skin", [lip(a), lip(m) + M @ V(np.sin(m) * .02, np.cos(m) * .02, .030 * rng.uniform(-.2, 1.2)), lip(b)], [.034, .034 + .016 * rng.random(), .034], k=.022, count=5)
    c.lips.append((lip, at, M))
    for s in (1, -1):
        for f, l in teeth:      # f = altezza sul bordo (-1..1), l = quanto è lunga
            B = np.arccos(np.clip(f, -1, 1)) * s; b = lip(B); o = unit(V(np.sin(B), 0, 0)); side = M @ V(s, 0, 0); dn = M @ V(0, -1, 0); w = M @ V(0, 0, 1)
            if out > .5: p = [b - w * .06 - side * .02, b + w * .10 * l + side * .10 * l, b + w * .26 * l + side * .20 * l + dn * .02, b + w * .44 * l + side * .17 * l + dn * .07, b + w * .56 * l + side * .04 * l + dn * .12]
            else: p = [b - w * .06 + side * .03, b + w * .10 * l + side * .045, b + w * .21 * l + side * .0 + dn * .015, b + w * .27 * l - side * .11 * l + dn * .05, b + w * .27 * l - side * .23 * l + dn * .09]
            c.tube("bone", p, [.040, .040, .034, .026, .006], k=0, count=13); c.ball("skin", b, .052, k=.03)
    for x, y, z, r in eyes: p = q(x * Rx, y * Ry, z); c.eyes.append((p, r, M))


def trunk(c, K, W, D): return torso(c, K, W, D, 21)


def back(c, S, a, b, n):
    """La schiena: vertebre che bucano la pelle, più lunghe in alto."""
    for i, x in enumerate(np.linspace(a, b, n)):
        o, up, fw = S(x); p = o - fw * S.d(x) * .96; h = .07 + .15 * np.exp(-((x - .84) / .16) ** 2); c.ball("skin", p, (.075, .055, .055), np.stack([V(1, 0, 0), up, fw], 1), k=.05); (c.tube("bone", [p, p - fw * h * .6 + up * .01, p - fw * h - up * .05], [.044, .028, .005], k=0, count=5) if x > .55 else c.ball("skin", p - fw * .035, (.060, .050, .060), np.stack([V(1, 0, 0), up, fw], 1), k=.035)); c.knobs.append((p - fw * .03, .06))


def apart(c, n0):
    """Quello che è stato aggiunto da n0 in poi è pelle di un altro pezzo: tocca, ma non si fonde."""
    for o in c.ops[n0:]:
        if o[1] == 0: o[1] = c.groups.index("skin2")


def mantle(c, S, arms, seed=2, hem=.22, side=98):
    """Il suo cappotto da domatore, che gli è rimasto sulle spalle: aperto davanti, sfondato dalle vertebre, strappato in fondo."""
    rng = np.random.default_rng(seed); A = np.linspace(-side, side, 17)
    for n, a in enumerate(A):
        A_ = np.radians(a); p = []; k0 = 1.11 + (.03 if n % 3 == 1 else 0) + rng.uniform(0, .015)
        for x in (.965, .91, .84, .76, .68, .60): o, up, fw = S(x); p.append(o + V(np.sin(A_) * S.w(x) * k0, 0, 0) - fw * np.cos(A_) * S.d(x) * (k0 + .05))
        y1 = hem + (.40 * abs(np.sin(n * 1.9)) ** 1.5 if n not in (0, 16) else .35) ; e = p[-1]; out = V(e[0], 0, -.25 * np.cos(A_)); sw = V(rng.uniform(-.05, .05), 0, rng.uniform(-.04, .03))
        for t in (.25, .5, .75, 1.): p.append(V(e[0], e[1] + (y1 - e[1]) * t, e[2] - .17 * max(np.cos(A_), 0) * min(t * 3.2, 1)) + out * .24 * t ** 1.4 + sw * np.sin(t * 5 + n))
        c.tube("coat", p, [.058, .070, .082, .086, .084, .080, .084, .094, .092, .050], k=.085, count=28)
    o, up, fw = S(.955)      # il bavero rialzato
    arc = lambda dd, uu, wob: [o + V(np.sin(A_) * S.w(.955) * 1.15, 0, 0) - fw * np.cos(A_) * S.d(.955) * 1.2 + unit(V(np.sin(A_), 0, 0) - fw * np.cos(A_)) * dd + up * (uu + wob * np.sin(A_ * 2.3 + 1)) for A_ in np.radians(np.linspace(-122, 122, 13))]
    r = np.array([.04, .075, .085, .085, .085, .085, .085, .085, .085, .085, .085, .075, .04])
    for dd, uu, wob, k in ((0, -.02, 0, 1.), (.045, .07, .01, .85), (.10, .15, .03, .62)): c.tube("coat", arc(dd, uu, wob), r * k, k=.06, count=30)
    for sh, el, w in arms:      # le maniche, rotte prima del gomito
        sh, el = np.array(sh, float), np.array(el, float); u = unit(el - sh); x = unit(np.cross(u, V(0, .2, 1))); y = np.cross(u, x); c.tube("coat", [sh - u * .10, L(sh, el, .16), L(sh, el, .38), L(sh, el, w)], [.215, .205, .170, .175], k=.07); e = L(sh, el, w)
        for n in range(8): g = 2 * np.pi * n / 8 + .3; d = x * np.cos(g) + y * np.sin(g); l = rng.uniform(.10, .30); c.tube("coat", [e - u * .08 + d * .135, e + u * l * .5 + d * .150 + V(0, -.02, 0), e + u * l + d * .13 + V(0, -.07 - l * .15, 0)], [.050, .042, .010], k=.03, flat=(d, 1.5))


def collars(c, q, R, t, places, kinds):
    """I collari delle creature in cui ha cercato: se li è messi lui, uno dopo l'altro. Ognuno con la sua medaglietta."""
    for n, (i, k) in enumerate(zip(places, kinds)):
        x = unit(np.cross(t[i], V(.1, 1, .2))); y = np.cross(t[i], x); r = R[i] * 1.16 + .012; tilt = t[i] * .035 * (1 if n % 2 else -1); ring = [q[i] + (x * np.cos(a) + y * np.sin(a)) * r + tilt * np.sin(a + n) for a in np.linspace(0, 2 * np.pi, 13)]
        c.tube("collar", ring, [.026] * 13, k=0, flat=(t[i], .50), count=25); c.rings.append((q[i], k)); low = min(ring, key=lambda p: p[1] - .4 * p[2])
        if k >= 0 and n % 4 != 3: c.tube("brass", [low + V(0, .01, 0), low + V(0, -.070, .012)], [.017, .017], k=0); c.tags.append((low + V(0, -.110, .014), .056 if n % 3 else .046, rot(0, 25 * np.sin(n * 2.1), 12 * np.sin(n * 1.3))))


def wrap(c, a, b, turns, r=.075, group="belt"):
    """Il guinzaglio girato attorno all'avambraccio."""
    a, b = np.array(a, float), np.array(b, float); u = unit(b - a); x = unit(np.cross(u, V(.2, 1, .1))); y = np.cross(u, x); g = np.linspace(0, turns * 2 * np.pi, int(turns * 9)); c.tube(group, [a + (b - a) * (k / g[-1]) + (x * np.cos(k) + y * np.sin(k)) * r for k in g], [.022] * len(g), k=0, count=len(g) * 2); return a + (b - a) + (x * np.cos(g[-1]) + y * np.sin(g[-1])) * r


def beasts(c, at, M, R, pairs):
    """Chi c'è dentro: musi appena visibili dietro gli occhi più grandi."""
    for (x0, y, z, r), (x1, _, _, _), ear in pairs:
        o = np.array(at, float) + M @ V((x0 + x1) / 2 * R[0], y * R[1], z - .055); h = abs(x1 - x0) * R[0]; B = lambda p, q: c.ball("beast", o + M @ (V(*p) * h), tuple(np.array(q) * h), M, k=h * .35)
        B((0, .15, -.55), (1.05, .85, .70)); B((0, -.55, .15), (.50, .36, .62)); B((0, -.40, .62), (.17, .13, .12))
        for s in (1, -1):
            if ear == 0: c.tube("beast", [o + M @ (V(s * .60, .75, -.5) * h), o + M @ (V(s * .95, 1.75, -.6) * h)], [h * .36, h * .06], k=h * .2)
            elif ear == 1: c.tube("beast", [o + M @ (V(s * .85, .55, -.4) * h), o + M @ (V(s * 1.35, .15, -.2) * h), o + M @ (V(s * 1.35, -.55, -.1) * h)], [h * .32, h * .34, h * .14], k=h * .2)
            else: c.tube("beast", [o + M @ (V(s * .45, .85, -.5) * h), o + M @ (V(s * .85, 1.55, -.7) * h), o + M @ (V(s * .60, 2.15, -.5) * h)], [h * .20, h * .15, h * .03], k=h * .15)


e4 = lambda *a: tuple(a)
EYES_P = [(e4(-.52, .42, -.05, .05), e4(-.24, .45, -.05, .05), 0), (e4(-.70, .02, -.08, 0), e4(-.52, .0, -.08, 0), 1), (e4(-.56, -.40, -.10, 0), e4(-.28, -.43, -.10, 0), 1), (e4(.20, .60, -.12, 0), e4(.42, .57, -.12, 0), 2)]
EYES_Q = [(e4(-.45, .60, -.04, 0), e4(-.16, .63, -.04, 0), 0), (e4(.30, .42, -.08, 0), e4(.55, .39, -.08, 0), 2), (e4(-.10, .10, -.14, 0), e4(.22, .08, -.14, 0), 1), (e4(.34, -.24, -.10, 0), e4(.56, -.26, -.10, 0), 0), (e4(-.52, -.38, -.08, 0), e4(-.22, -.41, -.08, 0), 2), (e4(.12, -.60, -.10, 0), e4(.32, -.61, -.10, 0), 1)]


def calm():
    c = new(); S = trunk(c, [(0, .68, -.70), (0, 1.08, -.80), (-.01, 1.62, -.90), (-.03, 2.18, -.88), (-.09, 2.90, -.52), (-.10, 3.26, .06), (-.06, 3.18, .46)], [.37, .33, .30, .41, .62, .55, .22], [.29, .27, .25, .34, .42, .36, .19])
    cage(c, S, [(0.8833, 1.02, 1.04, 128, .02), (0.8208, 1.03, 1.05, 140, .05), (0.7583, 1.03, 1.06, 146, .07), (0.7, 1.04, 1.07, 146, .08), (0.6417, 1.05, 1.08, 142, .09), (0.5875, 1.06, 1.08, 134, .10), (0.5375, 1.07, 1.08, 122, .10)]); back(c, S, .10, .95, 14)
    o, up, fw = S(0.75); c.tube("skin", [S(0.8833)[0] + S(0.8833)[2] * S.d(0.8833) * .98, S(0.7833)[0] + S(0.7833)[2] * S.d(0.7833) * 1.0, S(0.6833)[0] + S(0.6833)[2] * S.d(0.6833) * .96], [.050, .045, .030], k=.04)
    M = rot(6, 0, 0); mouthful(c, (0, 1.84, -.56), M, (.42, .47, .36), [(.90, .9), (.64, 1.05), (.34, 1.1), (-.40, 1.05), (-.72, .9)],
        [(-.52, .42, -.05, .050), (-.24, .45, -.05, .050), (.20, .60, -.12, .038), (.42, .57, -.12, .038), (-.70, .02, -.08, .036), (-.52, .00, -.10, .036), (.02, .20, -.16, .044), (.26, .18, -.16, .044), (-.56, -.40, -.10, .046), (-.28, -.43, -.10, .046), (-.12, .78, -.12, .026), (.02, .78, -.12, .026), (-.20, -.02, -.22, .024), (-.06, -.03, -.22, .024), (.44, .30, -.20, .024), (.58, .28, -.20, .024), (-.40, .22, -.24, .020), (-.29, .22, -.24, .020), (-.10, -.24, -.24, .022), (.03, -.24, -.24, .022)], hold=(.075, 0.))
    nq, nR, nt = neck(c, [(-.06, 3.17, .10), (-.04, 3.26, .50), (.24, 3.17, .90), (.66, 2.80, 1.08), (.84, 2.30, 1.02), (.72, 1.94, .78), (.45, 1.77, .42), (.22, 1.77, .02), (.12, 1.84, -.42), (.06, 1.92, -.98)], [.20, .165, .140, .128, .124, .124, .132, .140, .145, .145], 50, (0, 1, -.2))
    SH = {1: V(.50, 2.90, -.32), -1: V(-.68, 3.02, -.28)}; EL = {1: V(1.66, 2.42, .52), -1: V(-1.72, 2.22, .36)}; WR = {1: V(1.10, 1.98, 1.14), -1: V(-.88, 1.88, -.02)}
    for s in (1, -1):
        n0 = len(c.ops); sh = SH[s]; c.ball("skin", sh, (.19, .17, .19), k=.10); limb(c, sh, EL[s], WR[s]); apart(c, n0) if s > 0 else 0; b = S(.9)[0] - S(.9)[2] * S.d(.9) * .8 + V(s * .14, 0, 0); c.tube("skin", [sh - V(0, 0, .08), L(sh, b, .5) + V(0, .06, -.06), b], [.07, .075, .04], k=.06); c.tube("skin", [sh + V(0, .06, .10), S(.9333)[0] + V(s * .10, -.02, .14)], [.05, .035], k=.05)
    hand(c, WR[-1], V(.86, -.02, -.34), V(-.20, .16, 1), 1, 1.12, (6, 34, 46), 1.45, thumb=(.85, -.05, .50), longer=(1.05, 1.2, 1.14, .95))
    n0 = len(c.ops); hand(c, WR[1], V(-.93, -.10, -.14), V(-.10, .22, .97), -1, 1.22, (22, 44, 44), 1.65, thumb=(.85, -.30, .45), longer=(1.10, 1.25, 1.2, 1.0)); apart(c, n0)      # l'altra stringe il suo stesso collo, e spinge
    for s, kn, an in ((1, (1.24, 1.40, .10), (1.14, .15, .20)), (-1, (-1.18, 1.62, .32), (-1.12, .15, .50))): limb(c, (s * .27, .86, -.58), kn, an, 1.12, (.080, .36)); paw(c, V(*an) - V(0, .02, 0), s, .30)
    collars(c, nq, nR, nt, (5, 8, 10, 13, 16, 18, 21, 24), (0, 1, 2, 0, 3, 4, 1, 2)); mantle(c, S, [(SH[1], EL[1], .56), (SH[-1], EL[-1], .60)])
    e = wrap(c, L(EL[-1], WR[-1], .55), L(EL[-1], WR[-1], .93), 4.5); c.tube("belt", [e, e + V(.10, -.24, .16), V(-.42, 1.50, .16), V(-.20, 1.60, -.10), V(-.10, 1.78, -.60)], [.020] * 5, k=0, count=24)      # il guinzaglio: ce l'ha al polso, e va dentro
    beasts(c, (0, 1.84, -.56), M, (.42, .47, .36), EYES_P)
    loin(c, S); c.view = ((0, 1.8, 0), 3.2); return finish(c)


def loin(c, S, drop=.62):
    """I calzoni: coprono i fianchi e pendono a strisce. Sopra restano le ossa delle anche e il basso ventre, chiuso."""
    ring = lambda t, k: [S(t)[0] + V(np.sin(a) * S.w(t) * k, 0, np.cos(a) * S.d(t) * k * 1.04) for a in np.linspace(0, 2 * np.pi, 17)[:-1]]
    top, low = ring(.115, 1.05), ring(.02, 1.10)
    for p, q in zip(top, low): c.tube("rag", [p, (p + q) / 2, q], [.050, .060, .065], k=.04)
    skirt(c, low, drop, 4, .040); bl = ring(.125, 1.17); c.tube("belt", bl + [bl[0]], [.044] * 17, k=0, flat=(V(0, 1, 0), .55))
    for s in (1, -1): c.tube("skin", c.rest("skin", [S(.20)[0] + V(s * .34, .02, -.02), S(.20)[0] + V(s * .30, 0, .16), S(.165)[0] + V(s * .15, -.03, .28)], .004), [.050, .046, .022], k=.045)      # le anche


def split():
    c = new(); S = trunk(c, [(0, .72, -.70), (0, 1.12, -.82), (0, 1.72, -.96), (.02, 2.34, -1.00), (.08, 3.12, -.82), (.10, 3.58, -.40), (.06, 3.70, -.04)], [.37, .33, .31, .42, .64, .56, .22], [.29, .27, .26, .34, .42, .36, .19])
    cage(c, S, [(0.8917, 1.02, 1.04, 128, .02), (0.8333, 1.03, 1.05, 142, .05), (0.775, 1.03, 1.06, 150, .07), (0.7208, 1.04, 1.07, 152, .08), (0.6667, 1.05, 1.08, 148, .09), (0.6167, 1.06, 1.08, 140, .10), (0.5708, 1.07, 1.08, 128, .10)]); back(c, S, .10, .95, 14)
    c.tube("skin", [S(0.8833)[0] + S(0.8833)[2] * S.d(0.8833) * .98, S(0.8)[0] + S(0.8)[2] * S.d(0.8) * 1.0, S(0.7167)[0] + S(0.7167)[2] * S.d(0.7167) * .96], [.050, .045, .030], k=.04)
    M = rot(-2, 0, 0); mouthful(c, (0, 2.04, -.68), M, (.49, .64, .38), [(.90, .9), (.70, 1.05), (.44, 1.15), (.14, 1.2), (-.16, 1.15), (-.45, 1.05), (-.72, .9)],
        [(-.45, .60, -.04, .052), (-.16, .63, -.04, .052), (.30, .42, -.08, .046), (.55, .39, -.08, .046), (-.10, .10, -.14, .060), (.22, .08, -.14, .060), (-.66, .06, -.10, .034), (-.47, .04, -.12, .034), (.34, -.24, -.10, .040), (.56, -.26, -.10, .040), (-.52, -.38, -.08, .050), (-.22, -.41, -.08, .050), (.12, -.60, -.10, .036), (.32, -.61, -.10, .036), (.22, .74, -.12, .028), (.36, .73, -.12, .028), (-.12, .38, -.20, .024), (.02, .38, -.20, .024), (-.10, -.18, -.20, .026), (.04, -.19, -.20, .026)], out=1.)
    H = V(-.12, 3.50, 1.40); R = rot(12, -6, -15); nq, nR, nt = neck(c, [(.06, 3.62, -.22), (.08, 3.88, .10), (.12, 4.30, .42), (.16, 4.52, .84), (.04, 4.36, 1.16), tuple(H + R @ V(0, .10, -.18))], [.20, .165, .140, .128, .122, .125], 40, (0, 1, -.3)); head(c, H, R, 1.30)
    SH = {1: V(.66, 3.18, -.58), -1: V(-.50, 3.30, -.56)}; EL = {1: V(1.86, 2.60, .10), -1: V(-1.70, 2.66, .16)}; WR = {1: V(1.90, .17, 1.02), -1: V(-1.00, 2.14, 1.30)}
    for s in (1, -1):
        sh = SH[s]; c.ball("skin", sh, (.19, .17, .19), k=.10); limb(c, sh, EL[s], WR[s], 1.04 if s > 0 else 1.); b = S(.9)[0] - S(.9)[2] * S.d(.9) * .8 + V(s * .14, 0, 0); c.tube("skin", [sh - V(0, 0, .08), L(sh, b, .5) + V(0, .06, -.06), b], [.07, .075, .04], k=.06); c.tube("skin", [sh + V(0, .06, .10), S(.9333)[0] + V(s * .10, -.02, .14)], [.05, .035], k=.05)
    paw(c, WR[1] - V(0, .03, 0), 1, .10, 1.10); hand(c, WR[-1], V(.62, .42, .55), V(-.35, .10, .90), 1, 1.16, (30, 62, 58), 1.0, thumb=(.6, -.7, .4))
    for s, kn, an in ((1, (1.30, 1.56, .10), (1.12, .15, .26)), (-1, (-1.28, 1.74, .22), (-1.08, .15, .44))): limb(c, (s * .27, .90, -.58), kn, an, 1.12, (.080, .36)); paw(c, V(*an) - V(0, .02, 0), s, .30)
    collars(c, nq, nR, nt, (4, 7, 9, 12, 15, 18, 21, 24, 27), (0, 1, 2, 0, 3, 4, 1, 0, 2)); mantle(c, S, [(SH[1], EL[1], .56), (SH[-1], EL[-1], .60)], hem=.26)
    e = wrap(c, L(EL[-1], WR[-1], .55), L(EL[-1], WR[-1], .92), 4.5); g = WR[-1] + V(.16, .10, .22); c.tube("belt", [e, L(e, g, .5) + V(0, -.05, .05), g, L(g, c.strap[0] + V(-.10, -.02, 0), .5) + V(0, -.20, .05), c.strap[0] + V(-.08, -c.strap[1] * .95, 0)], [.020] * 5, k=0, count=24)
    beasts(c, (0, 2.04, -.68), M, (.49, .64, .38), EYES_Q)
    loin(c, S); c.view = ((0, 2.25, 0), 4.0); return finish(c)


def head(c, at, M, size, jaw=24.):
    """La testa di chi è rimasto dentro tanto: viso da persona, consumato, le sopracciglia di chi supplica, il collare stretto fra i denti."""
    c.face_at = (np.array(at, float), M, size); q = lambda x, y, z: np.array(at, float) + M @ V(x, y, z) * size; B = lambda g, p, r, kk=.05, T=None, **o: c.ball(g, q(*p), tuple(np.array(r) * size), M if T is None else M @ T, k=kk * size, **o); T = lambda g, p, r, kk=.03, **o: c.tube(g, [q(*a) for a in p], np.array(r) * size, k=kk * size, **o)
    B("skin", (0, .15, -.06), (.200, .235, .255), .08); B("skin", (0, .04, .02), (.168, .20, .190), .08); B("skin", (0, -.08, .07), (.110, .12, .125), .07)
    T("skin", [(-.180, .020, .11), (-.125, .072, .190), (-.050, .094, .212), (0, .080, .214), (.050, .094, .212), (.125, .072, .190), (.180, .020, .11)], [.024, .026, .026, .020, .026, .026, .024], .035)
    T("skin", [(0, .085, .205), (0, .020, .232), (0, -.042, .262), (0, -.062, .262)], [.016, .015, .020, .018], .030)
    for s in (1, -1):
        B("skin", (s * .082, .016, .232), (.058, .050, .066), .028, cut=1); T("skin", [(s * .185, -.015, .05), (s * .162, -.036, .135), (s * .092, -.048, .186)], [.024, .028, .016], .035); B("skin", (s * .130, -.115, .160), (.040, .066, .050), .05, cut=1); B("skin", (s * .020, -.058, .248), (.014, .013, .018), .015)
        T("skin", [(s * .134, .030, .165), (s * .085, .054, .200), (s * .036, .040, .200)], [.010, .013, .010], .012); T("skin", [(s * .130, .004, .165), (s * .084, -.020, .194), (s * .036, .000, .194)], [.008, .011, .008], .012)      # le palpebre
        B("skin", (s * .198, .000, -.035), (.014, .060, .036), .012, rot(0, s * 22, 0)); B("skin", (s * .212, .004, -.022), (.010, .036, .020), .006, rot(0, s * 22, 0), cut=1); B("skin", (s * .210, .11, .09), (.035, .07, .07), .05, cut=1)
        c.eyes.append((q(s * .083, .017, .166), .032 * size, M)); T("skin", [(s * .032, -.075, .235), (s * .078, -.120, .195), (s * .092, -.180, .150)], [.007, .010, .006], .024)
    B("skin", (0, -.085, .150), (.082, .050, .066), .04)
    j = rot(jaw, 0, 0); hinge = V(0, -.05, -.02); J = lambda x, y, z: tuple(hinge + j @ (V(x, y, z) - hinge))
    T("skin", [(-.092, -.142, .135), (-.056, -.118, .198), (0, -.108, .216), (.056, -.118, .198), (.092, -.142, .135)], [.015, .015, .015, .015, .015], .022)      # il labbro tirato su
    T("skin", [J(-.155, -.02, -.01), J(-.140, -.13, .02), J(-.088, -.190, .125), J(0, -.212, .178), J(.088, -.190, .125), J(.140, -.13, .02), J(.155, -.02, -.01)], [.026, .028, .030, .036, .030, .028, .026], .03); T("skin", [J(-.076, -.150, .140), J(0, -.158, .194), J(.076, -.150, .140)], [.014, .016, .014], .02); B("skin", J(0, -.19, .05), (.095, .035, .10), .05)
    for s in (1, -1): T("skin", [(s * .108, -.100, .095), (s * .104, -.160, .100), J(s * .096, -.150, .105)], [.022, .015, .022], .03)      # la pelle tesa agli angoli
    B("skin", (0, -.168, .150), (.076, .036, .110), .010, cut=1); c.maw = (q(0, -.168, .14), .088 * size)
    T("skin", [(-.070, -.124, .135), (0, -.120, .196), (.070, -.124, .135)], [.013, .013, .013], .008); T("skin", [J(-.066, -.158, .128), J(0, -.162, .180), J(.066, -.158, .128)], [.013, .013, .013], .008)
    for i in range(8):
        a = np.radians((i - 3.5) * 19); x, z = .070 * np.sin(a), .088 + .112 * np.cos(a); p = rot(0, np.degrees(a), 0); c.box("bone", q(x, -.143 - .004 * (i % 3 == 1), z), tuple(V(.0108, .021, .008) * size), M @ p @ rot(180, 0, 0), round_=.003 * size, taper=.2, k=0)
        w = J(x * .95, -.142 + .003 * (i % 2), z - .014); c.box("bone", q(*w), tuple(V(.0100, .017, .008) * size), M @ j @ p, round_=.003 * size, taper=.2, k=0)
    k = q(0, -.176, .235); N = 17; r = .215 * size; Z = rot(0, np.degrees(np.arctan2(M[0, 2], M[2, 2])), 0) @ rot(0, 6, 0); ring = [k + Z @ V(np.sin(a) * r, -r + np.cos(a) * r, .03 - .03 * np.cos(a)) for a in np.linspace(0, 2 * np.pi, N)]      # il collare: cuoio, fibbia, medaglietta
    c.tube("belt", ring, [.020 * size] * N, k=0, flat=(Z @ V(0, 0, 1), .32), count=33); c.strap = (k + Z @ V(0, -r, .03), r); b = ring[8]; c.tube("brass", [b + V(np.sin(a) * .048, -.040 + np.cos(a) * .048, 0) for a in np.linspace(0, 2 * np.pi, 9)], [.019] * 9, k=0); c.tags.append((b + V(0, -.155, 0), .085, Z)); c.box("brass", ring[5], (.012 * size, .036 * size, .066 * size), Z @ rot(0, 0, -112), round_=.006, k=0)


K0.BODIES.update(p=calm, q=split)
if __name__ == "__main__":
    from PIL import Image
    for n in sys.argv[2:]:
        ang = ((24, 0), (0, 0), (-24, 0), (82, 4), (165, 10)); c = BODIES[n]()
        for p, r, M in c.eyes: c.ball("eye", p, r, k=0)
        BODIES["t"] = lambda: c; Image.fromarray(look("t", float(sys.argv[1]), eyes=ang, size=520)).save("/tmp/claude-0/s/012365472080/scratchpad/cer/%s.jpg" % n, quality=88)
