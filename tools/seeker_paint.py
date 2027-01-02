"""I colori del Cercatore, pixel per pixel del foglio: pelle grigia e secca con le fibre in vista, rossa dove l'osso la buca, terra
alle mani; il cappotto da domatore infangato; cuoio, ottone e osso. Toni a gradini, poco retino. Alfa 0 = occhio acceso."""
import numpy as np
from scipy.spatial import cKDTree

import seeker_body as body
from padrone_paint import BAYER, PAL as PADRONE, fbs, scale
from sculpt_core import V, curve, unit

PAL = dict(
    skin=scale("0b0b09 1c1c17 37372c 5a5a47 838068 aaa386 d0c6a6"), tight=scale("100e0f 2b2422 564a44 83766a aa9d88 c6bca0 dcd6bb"), earth=scale("070706 131310 25241c 3b392d 575240 777058"),
    raw=scale("0e0807 2a1512 54302a 7f5045 a87565 c59c86"), cold=scale("0a080b 1e1720 3b2f3c 5f4e5b 877480 ab9a9d"), rag=scale("060608 101116 1d1f27 2e313b 444853 626671"), nail=PADRONE["horn"], tooth=PADRONE["tooth"],
    dark=scale("020203 040305 080609 0e0a0d"), bone=scale("120e0a 33291c 5f4f37 8f7c59 b9a67d dccda4 f0e6c6"), brass=scale("0f0a05 2e2010 58401f 846232 b18f51 dcc38a"), leather=scale("0b0605 1e0f0a 3a1d0f 592e17 784423 9a6638"),
    coat=scale("050709 0c1216 162127 22333a 32484e 4a6263 6c8078"), beast=scale("050308 0c0813 171021 251a33 362747"))
LEATHERS = [scale(x) for x in ("0a0505 1f0f0d 3d1c17 5f2f27 7f4838 a06f55", "06080a 10181f 1e2d38 314552 4d636d 768a8e", "0a0804 211a0d 41331a 65502a 877045 ab966a", "060606 141314 262426 3d3a3b 5a5553 7d766f", "060806 121a10 243122 3b4a35 596850 818c70")]


class Brush:
    """Tutti i pixel da dipingere: dove stanno, quanto sono riparati (ao) e quanto sporgono (cv)."""

    def __init__(self, b):
        self.p, self.r, self.c, self.n = b["p"], b["r"], b["c"], b["sn"]
        self.ao, self.cv = b["ao"], np.clip(b["cv"] / 60, -1, 1)
        self.dot = BAYER[self.r % 4, self.c % 4]
        self.big, self.mid = fbs(self.p, 2.2, 2.2, 2.2, 1.), fbs(self.p, 9., 9., 9., 5.)
        self.out = np.zeros((len(self.p), 4))
        self.out[:, 3] = 255

    def tone(self, name, v, k, dither=.26):
        P = PAL[name] if isinstance(name, str) else name
        return P[np.clip(np.round(np.clip(v, 0, 1) * (len(P) - 1) + (self.dot[k] - .47) * dither), 0, len(P) - 1).astype(int)]

    def set(self, k, name, v):
        """Dipinge i pixel k; v è un valore per ognuno di tutti i pixel, o uno solo."""
        self.out[k, :3] = self.tone(name, v[k] if np.ndim(v) else np.full(k.sum(), v), k)


def strokes(line, low=.16, high=.55): return .08 * (line > high) - .20 * (line < low)


def skin(c, b, sk):
    """La pelle del corpo."""
    p, cv, ao, by, big, mid = b.p, b.cv, b.ao, b.dot, b.big, b.mid
    v = .60 + .10 * big + .04 * mid + .34 * np.clip(cv, -.8, .8) - .72 * (1 - ao)
    for a, e, w in c.fibres:      # le fibre, per il lungo di ogni osso
        long = np.linalg.norm(e - a)
        if long < .3:
            continue
        ax = unit(e - a)
        s = (p - a) @ ax
        t, off = s / long, p - a - s[:, None] * ax
        k = (t > .02) & (t < .98) & (np.linalg.norm(off, axis=1) < w * 1.15)
        x = unit(np.cross(ax, V(.2, .1, 1)))
        g = np.arctan2(off @ np.cross(ax, x), off @ x)
        v += k * np.sin(np.pi * np.clip(t, 0, 1)) ** .5 * strokes(np.abs(np.sin(g * 2.5 + 4.8 * fbs(p, 2., 2., 2., w * 40) + t * 1.1)))
    # le costole prendono luce, in mezzo è scuro
    d = np.full(len(p), 9.)
    low = sk & (p[:, 1] > 1.2) & (p[:, 2] < .5)
    d[low] = cKDTree(np.concatenate([curve(q, 40) for q in c.cage])).query(p[low])[0]
    v += np.where(d < .052, .13 * np.clip(1 - (d / .052) ** 2, 0, 1), 0) - .20 * np.exp(-((d - .078) / .024) ** 2) * (d < .2)
    b.set(sk, "skin", v)
    mixed = lambda m: sk & (m > by * .16 + .42)
    b.set(mixed(np.clip(-b.n[:, 2] * .30 + .30 * big + .25 * np.clip(-b.n[:, 1], 0, 1), 0, 1)), "cold", v)
    j = np.min([np.linalg.norm(p - q, axis=1) / w for q, w in c.red], 0)
    b.set(mixed(np.clip(1.10 - j, 0, 1) * (.7 + .5 * mid) * np.clip(cv * 1.5 + .75, 0, 1)), "raw", v + .04)
    for at, way, r, _long in c.spurs:       # la pelle strappata attorno all'osso
        g = np.clip(1.15 - np.linalg.norm(p - at - way * .05, axis=1) / (r * 1.6) + .25 * mid, 0, 1)
        b.set(sk & (g > .10 + .55 * by), "raw", v - .10 - .30 * g)
    for a, e in c.ends:                     # mani e piedi sporchi di terra
        t = ((p - a) @ (e - a)) / ((e - a) @ (e - a))
        o = np.linalg.norm(p - a - np.clip(t, 0, 1)[:, None] * (e - a), axis=1)
        hand = (o < .24) | ((t > 1) & (np.linalg.norm(p - e, axis=1) < .62))
        b.set(mixed(hand * np.clip((np.clip(t, 0, 1.3) - .55) * 1.25 + .12 * mid, 0, .97)), "earth", v + .10)
    vein = np.abs(fbs(p, 4., 4., 4., 11.))
    k = sk & (vein < .006) & (ao > .75) & (big > 0)
    b.out[k, :3] *= [.74, .74, .86]
    throat(c, b, sk, v)
    gut(c, b, sk, v)
    face(c, b, sk, v)


def throat(c, b, sk, v):
    """Il collo: tendini per il lungo, pieghe di traverso."""
    q, R, x, up = c.neck
    l = (b.p - q[0]) @ body.NECK_WAY / body.NECK_LONG
    o = b.p - q[0] - (l * body.NECK_LONG)[:, None] * body.NECK_WAY
    near = sk & (np.linalg.norm(o, axis=1) < np.interp(l, np.linspace(0, 1, len(R)), R) + .06) & (l > -.02) & (l < 1.02)
    g = np.arctan2(o @ x, o @ up)
    line = np.abs(np.sin(g * 3.5 + 1.8 * np.sin(l * 7.4) + .5 * b.mid))
    b.set(near, "skin", v + .02 + strokes(line, .16, .6) - .10 * (np.abs(np.sin(l * 41)) < .15))


def gut(c, b, sk, v):
    """La pancia: dentro è buio, il bordo è secco e rossastro, e attorno i segni di tutte le volte che l'ha ricucita."""
    M, p, by, mid = body.GUT_TURN, b.p, b.dot, b.mid
    l = (p - body.GUT) @ M
    front = sk & (np.abs(l[:, 0]) < .75) & (np.abs(l[:, 1]) < .95) & (p[:, 2] < .15)
    d = np.linalg.norm((l - V(0, 0, .02)) / (body.GUT_SIZE * 1.06), axis=1)
    deep = (l[:, 2] < .06) & (np.hypot(l[:, 0] / body.GUT_SIZE[0], l[:, 1] / body.GUT_SIZE[1]) < .99)
    k = front & ((d < 1.02 - .08 * by) | deep)
    b.set(k, "dark", v - .15)
    far = cKDTree(c.ring).query(p)[0]
    turn = np.arctan2(l[:, 0], l[:, 1])
    b.set(front & (far < .075 + .02 * mid), "raw", v - .10 - .15 * (np.abs(np.sin(turn * 26 + 3 * mid)) < .28))
    n = turn * 13 / np.pi
    near = np.abs(n - np.round(n)) * np.pi / 13 * .5
    b.set(front & (far > .07) & (far < .17 + .05 * np.sin(np.round(n) * 2.7)) & (near < .011) & (l[:, 2] > -.25), "raw", v - .42)
    b.set(front & (np.hypot(near, far - .13) < .020) & (l[:, 2] > -.25), "dark", v - .2)
    low = body.GUT[1] - np.max(np.abs(c.ring[:, 1] - body.GUT[1]))      # e giù una cucitura che tiene ancora
    bent = .012 * np.sin(p[:, 1] * 30)
    line = sk & (p[:, 1] < low + .03) & (p[:, 1] > .9) & (p[:, 2] > -.75) & (np.abs(p[:, 0]) < .14)
    b.set(line & (np.abs(p[:, 0] - bent) < .008), "dark", v - .1)
    y = p[:, 1] * 17
    b.set(line & (np.abs(p[:, 0] - bent) < .062) & (np.abs(y - np.round(y)) < .13), "leather", v - .05)


def face(c, b, sk, v):
    at, M, s = c.head
    u = (b.p - at) @ M / s
    x, y, z = u.T
    ax, mid, by = np.abs(x), b.mid, b.dot
    near = sk & (np.linalg.norm(u - V(0, .02, 0), axis=1) < .36) & (y > -.30)
    b.set(near, "tight", v - .02)
    b.set(near & (z < -.05 + .10 * by), "skin", v + .05)
    hole = np.hypot((ax - .083) / .062, (y - .017) / .050)      # le occhiaie, e il buio attorno all'occhio
    b.set(near & (z > .08) & (hole < 1.35 + .2 * mid), "cold", v - .10)
    b.set(near & (z > .08) & (hole < .80), "dark", .2)
    red = np.exp(-((ax - .083) / .05) ** 2 - ((y + .035) / .016) ** 2) + .8 * np.exp(-(x / .03) ** 2 - ((y + .055) / .03) ** 2) * (z > .2)
    b.set(near & (red > .35 + .5 * by), "raw", v + .02)
    for cy, t in ((.135, .0045), (.165, .0045), (.195, .004)):      # le rughe della fronte
        b.set(near & (z > .02) & (np.abs(y - cy - .02 * np.cos(x * 26) + .010 * mid) < t) & (ax < .11), "tight", v - .30)
    b.set(near & (y < -.105) & (y > -.24) & (np.linalg.norm((u - V(0, -.17, .10)) / V(.082, .070, .115), axis=1) < 1.), "dark", .15)
    for x0, x1, y1 in ((-.115, -.165, .02), (-.075, -.150, .07), (.10, .160, .05), (.135, .178, -.02)):      # poche ciocche, appiccicate alle tempie
        t = np.clip((.36 - y) / (.36 - y1), 0, 1)
        line = np.abs(x - (x0 + (x1 - x0) * t ** 1.3) - .005 * np.sin(y * 40))
        b.set(near & (z > -.06) & (y > y1) & (line < .0060 * (1.1 - .7 * t)), "earth", .22)


def coat(b, k):
    """Panno pesante: orlo di fango, cuciture, un rammendo."""
    p = b.p
    v = .57 + .40 * np.clip(b.cv, -.9, .7) - .60 * (1 - b.ao) + .05 * fbs(p, 3., 3., 3., 4.) + .05 * (np.sin((p[:, 0] + p[:, 1]) * 210) > .6) - .10 * np.clip((.9 - p[:, 1]) / .7, 0, 1)
    a = np.arctan2(p[:, 0], -p[:, 2] - .3)
    seams = (0., .85, -.85)
    v -= .22 * (np.min([np.abs(a - z) for z in seams], 0) < .012)
    v += .16 * (np.min([np.abs(a - z - .035) for z in seams], 0) < .009) * (np.sin(p[:, 1] * 95) > 0)
    x, y = np.abs(p[:, 0] - .30), np.abs(p[:, 1] - 1.42)
    patch = (x < .17) & (y < .20) & (p[:, 2] < -.9)
    v += .12 * patch - .25 * (patch & ((np.abs(x - .15) < .012) | (np.abs(y - .18) < .012)) & (np.sin((p[:, 0] + p[:, 1]) * 150) > 0))
    b.set(k, "coat", v)
    mud = np.clip((1.00 - p[:, 1] + .30 * fbs(p, 6., 2., 6., 5.)) / .55, 0, 1)
    b.set(k & (mud > .30 + .65 * b.dot), "earth", .40 + .2 * b.cv - .3 * (1 - b.ao))


EYE_STEP = 5        # nel tessuto l'alfa di un occhio dice il suo turno


def paint(c, baked, kinds, pieces, which):
    """kinds: la materia di ogni pixel; pieces e which: i pezzi fatti a mano, e di quale è ogni pixel (-1 = della scultura)."""
    b = Brush(baked)
    p, v = b.p, .62 + .30 * np.clip(b.cv, -.8, .8) - .62 * (1 - b.ao) + .05 * b.mid
    skin(c, b, kinds == "skin")
    b.set(kinds == "nail", "nail", v + .10 * fbs(p, 40., 6., 40., 2.))
    b.set(kinds == "rag", "rag", v - .04 + .16 * fbs(p, 14., 1.5, 14., 2.))
    coat(b, kinds == "coat")
    light = .22 * np.clip(b.n[:, 1], -1, 1)
    order = 0           # gli occhi si spengono in quest'ordine: prima quelli dentro, i suoi per ultimi (EYE_STEP, nello shader)
    for i, one in enumerate(pieces):
        k = which == i
        if not k.any():
            continue
        q = p[k]
        if one.kind == "bone":      # sporco alla radice, chiaro in punta
            where, root = one.tag
            d = np.linalg.norm(q - root, axis=1)
            w = .74 + .10 * fbs(q, 30., 8., 30., 2.) - .50 * np.clip(1 - d / (.15 if where == "lip" else .12), 0, 1) - .45 * (1 - b.ao[k])
            b.out[k, :3] = b.tone("bone", w, k)
        elif one.kind == "tooth":
            b.out[k, :3] = b.tone("tooth", .66 - .5 * (1 - b.ao[k]) + .1 * fbs(q, 30., 30., 30., 2.), k)
        elif one.kind in ("collar", "hers", "leash", "belt"):
            w = .58 + light[k] - .50 * (1 - b.ao[k]) + .16 * fbs(q, 9., 9., 9., 2.)
            b.out[k, :3] = b.tone(LEATHERS[one.tag] if one.kind == "collar" else "leather", w, k)
        elif one.kind == "brass":
            b.out[k, :3] = b.tone("brass", .60 + light[k] - .35 * (1 - b.ao[k]), k)
        elif one.kind == "medal":   # incise e consumate: un segno diverso per ognuna
            at, r, M, n = one.tag
            x, y, _z = ((q - at) @ M / r).T
            mark = (np.abs(y + .25 * (n % 3) - .2) < .09) & (np.abs(x) < .55) | (np.abs(y + .45) < .08) & (np.abs(x) < .35)
            b.out[k, :3] = b.tone("brass", .70 + .10 * y - .30 * (np.hypot(x, y) > .84) - .34 * mark - .10 * fbs(q, 20., 20., 20., 3.), k)
        elif one.kind == "beast":
            b.out[k, :3] = b.tone("beast", .30 + .30 * np.clip(b.n[k][:, 1], -1, 1) + .25 * np.clip(b.n[k][:, 2], 0, 1), k)
        elif one.kind == "eye":
            at, r = one.tag
            b.out[k, :3] = np.where((np.linalg.norm(q - at, axis=1) / r > .92)[:, None], (190, 22, 14), (255, 58, 30))
            b.out[k, 3] = order * EYE_STEP
            order += 1
    return b.out
