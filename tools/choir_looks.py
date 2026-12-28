"""Le smorfie del volto grande del Coro (metà vita). Ognuna è un disegno: contorno, occhi, bocca, denti,
sopracciglia, naso, pieghe. Le maschere si dispongono prima lungo i tratti, poi a riempire la pelle: per questo un
ghigno ha due file di denti fatte di facce. Misure con il volto alto 1; un tratto è largo una maschera.
La usa choir_giant.py. Per una smorfia nuova si aggiunge una voce a LOOKS, il suo nome a ChoirModel.Look, e si risforna."""
import numpy as np
from scipy.interpolate import PchipInterpolator
from choir_faces import ease, width

STEP = np.array([.0480, .0555])      # ogni quanto sta una maschera
SIZE = .0640                        # quanto è alta una maschera
TOOTH = 1.25                        # quanta luce prende un dente
curve = lambda *p: PchipInterpolator(*np.array(sorted(p)).T, extrapolate=True)


def eye(x, y, w, h, tilt=0., cut=0., pupil=1.):
    """Dove sta, mezza larghezza e altezza, quanto è storto, quanto lo spinge la guancia da sotto, e la sua pupilla."""
    return dict(at=(x, y), half=(w, h), tilt=np.radians(tilt), cut=cut, pupil=pupil)


# bocca: top e low sono le due labbra (punti x, y); denti: quante file sopra e sotto.
LOOKS = [
 dict(name="sdegno", eyes=[eye(-.158, .110, .098, .068, 8), eye(.150, .062, .082, .036, -10, 0, .75)],
      brows=[[(-.30, .205), (-.22, .275), (-.13, .270), (-.04, .195)], [(.03, .105), (.12, .128), (.21, .150), (.30, .128)]],
      top=[(-.205, -.335), (-.12, -.262), (-.02, -.240), (.08, -.252), (.20, -.212)], low=[(-.205, -.335), (-.12, -.285), (-.02, -.268), (.08, -.272), (.20, -.212)], teeth=(0, 0), lips=(1.2, 1.7),
      nose=[(.0, .13), (.012, .02), (-.012, -.06), (-.005, -.125)], tip=.068, folds=[[(-.09, -.09), (-.17, -.17), (-.235, -.30)], [(.09, -.08), (.17, -.12), (.255, -.20)]], cheeks=[(-.24, -.06, .5), (.235, .0, .9)], jaw=1.0),
 dict(name="urlo", eyes=[eye(-.150, .180, .070, .105, 14), eye(.150, .180, .070, .105, -14)],
      brows=[[(-.27, .235), (-.20, .330), (-.12, .375), (-.045, .390)], [(.27, .235), (.20, .330), (.12, .375), (.045, .390)]],
      top=[(-.150, -.26), (-.125, -.13), (-.06, -.065), (0, -.05), (.06, -.065), (.125, -.13), (.150, -.26)], low=[(-.150, -.26), (-.125, -.385), (-.06, -.44), (0, -.455), (.06, -.44), (.125, -.385), (.150, -.26)], teeth=(1, 0), lips=(1.3, 1.3),
      nose=[(0, .12), (0, .06), (0, .025)], tip=.050, folds=[[(-.10, .02), (-.19, -.10), (-.215, -.30)], [(.10, .02), (.19, -.10), (.215, -.30)]], cheeks=[(-.25, .02, .8), (.25, .02, .8)], jaw=.82),
 dict(name="ghigno", eyes=[eye(-.170, .118, .118, .088, -20, .40, .85), eye(.170, .118, .118, .088, 20, .40, .85)],
      brows=[[(-.32, .325), (-.23, .295), (-.13, .225), (-.035, .125)], [(.32, .325), (.23, .295), (.13, .225), (.035, .125)]],
      top=[(-.315, .030), (-.24, -.115), (-.12, -.165), (0, -.175), (.12, -.165), (.24, -.115), (.315, .030)], low=[(-.315, .030), (-.24, -.225), (-.12, -.345), (0, -.375), (.12, -.345), (.24, -.225), (.315, .030)], teeth=(1, 1), lips=(1.1, 1.4),
      nose=[(0, .06), (0, .0), (0, -.075)], tip=.066, folds=[], cheeks=[(-.215, -.005, 1.3), (.215, -.005, 1.3)], jaw=1.08),
 dict(name="pianto", eyes=[eye(-.165, .100, .108, .060, 32), eye(.165, .100, .108, .060, -32)],
      brows=[[(-.31, .135), (-.22, .215), (-.13, .290), (-.05, .345)], [(.31, .135), (.22, .215), (.13, .290), (.05, .345)]],
      top=[(-.235, -.405), (-.17, -.265), (-.08, -.200), (0, -.185), (.08, -.200), (.17, -.265), (.235, -.405)], low=[(-.235, -.405), (-.17, -.345), (-.08, -.300), (0, -.290), (.08, -.300), (.17, -.345), (.235, -.405)], teeth=(0, 1), lips=(1.2, 1.5),
      nose=[(0, .12), (0, .0), (0, -.09)], tip=.060, folds=[], tears=[[(-.215, -.03), (-.235, -.12), (-.245, -.24)], [(.215, -.03), (.235, -.12), (.245, -.24)]], cheeks=[(-.16, -.09, .8), (.16, -.09, .8)], jaw=1.05),
 dict(name="furia", eyes=[eye(-.160, .115, .110, .100, pupil=.9), eye(.165, .085, .085, .026, 16, 0, .62)],
      brows=[[(-.31, .265), (-.22, .285), (-.12, .255), (-.05, .165)], [(.31, .180), (.22, .150), (.12, .108), (.04, .070)]],
      top=[(-.165, -.330), (-.08, -.265), (.02, -.205), (.12, -.120), (.22, -.035), (.300, -.030)], low=[(-.165, -.330), (-.08, -.330), (.02, -.330), (.12, -.310), (.22, -.250), (.300, -.030)], teeth=(1, 1), lips=(1.2, 1.4),
      nose=[(.01, .12), (.03, .02), (.0, -.055), (-.03, -.10)], tip=.064, folds=[[(-.10, -.07), (-.17, -.16), (-.20, -.28)]], cheeks=[(-.25, -.07, .5), (.255, .035, 1.0)], jaw=1.0),
 dict(name="zitto", eyes=[eye(-.160, .130, .115, .118, 0, pupil=.7), eye(.160, .130, .115, .118, 0, pupil=.7)],
      brows=[[(-.28, .315), (-.20, .365), (-.12, .375), (-.05, .350)], [(.28, .315), (.20, .365), (.12, .375), (.05, .350)]],
      top=[(-.030, -.300), (0, -.285), (.030, -.300)], low=[(-.030, -.300), (0, -.318), (.030, -.300)], teeth=(0, 0), lips=(1.7, 1.7), pucker=1,
      nose=[(0, .10), (0, .0), (0, -.10)], tip=.050, folds=[], cheeks=[(-.225, -.09, .4), (.225, -.09, .4)], jaw=.9),
]


def outline(y, f):
    w = np.asarray(width(np.clip(y, -.5, .5)), float); return w * (1 + (f["jaw"] - 1) * ease(.0, -.3, y))


def in_eye(x, y, e, grow=0.):
    c, s = np.cos(e["tilt"]), np.sin(e["tilt"]); X, Y = x - e["at"][0], y - e["at"][1]; u, v = X * c + Y * s, -X * s + Y * c
    q = (np.abs(u) / (e["half"][0] + grow)) ** 2.2 + (np.abs(v) / (e["half"][1] + grow)) ** 2.0
    if e["cut"]:       # l'occhio che ride: la guancia lo spinge da sotto
        q = np.maximum(q, 2 - ((u / (e["half"][0] * 1.15)) ** 2 + ((v + e["half"][1] * 1.05) / (e["half"][1] * (1 + e["cut"]) - grow)) ** 2))
    return q


def mouth(f):
    t, l = curve(*f["top"]), curve(*f["low"]); a, b = f["top"][0][0], f["top"][-1][0]
    return t, l, a, b


def in_mouth(x, y, f, grow=0.):
    t, l, a, b = mouth(f); X = np.clip(x, a, b); return (x > a - grow) & (x < b + grow) & (y < t(X) + grow) & (y > l(X) - grow)


def along(points, step=1., start=0.):
    """Punti lungo una curva, uno ogni passo (misurato nella misura di una maschera)."""
    p = np.array(points, float); p = p[np.r_[True, np.linalg.norm(np.diff(p, axis=0), axis=1) > 1e-6]]; s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]; u = np.linspace(0, s[-1], 300)
    q = np.stack([PchipInterpolator(s, p[:, k])(u) for k in (0, 1)], 1); d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(q, axis=0) / STEP, axis=1))]
    n = max(int(round((d[-1] - 2 * start) / step)), 1); at = np.linspace(start, d[-1] - start, n + 1); return np.stack([np.interp(at, d, q[:, k]) for k in (0, 1)], 1)


def near(x, y, points, w):
    p = along(points, .15); return np.exp(-np.min(((x[:, None] - p[None, :, 0]) ** 2 + (y[:, None] - p[None, :, 1]) ** 2), 1) / w ** 2)


def rim(e, k=.55):
    """Il giro della palpebra, appena fuori dal buco."""
    c, s = np.cos(e["tilt"]), np.sin(e["tilt"]); v0 = e["half"][1] * (.5 if e["cut"] else 0); o = np.array(e["at"]) + [-s * v0, c * v0]; out = []
    for a in np.linspace(0, 2 * np.pi, 73):
        d = np.array([np.cos(a), np.sin(a)]); r = np.linspace(.002, .2, 200); q = in_eye(o[0] + d[0] * r, o[1] + d[1] * r, e); i = np.argmax(q >= 1); out.append(o + d * (r[i] + np.linalg.norm(d * STEP) * k))
    return np.array(out)


def lines(f):
    """I tratti: (punti, che cos'è)."""
    out = []; t, l, a, b = mouth(f)
    xs = np.linspace(a, b, 60); gap = .62
    big = np.max(t(xs) - l(xs)) > .03
    up = np.stack([xs, t(xs)], 1); dn = np.stack([xs, l(xs)], 1)
    def off(c, sign, k):
        g = np.gradient(c, axis=0); n = np.stack([-g[:, 1], g[:, 0]], 1); n /= np.linalg.norm(n, axis=1, keepdims=True); return c + n * sign * STEP * k
    if f["teeth"][0]: out.append((off(up, -1, .50)[5:-5], "tooth"))
    if f["teeth"][1]: out.append((off(dn, 1, .50)[5:-5], "tooth"))
    out.append((off(up, 1, .55), "lip")); out.append((off(dn, -1, .55)[4:-4], "low"))
    for w in f["brows"]: out.append((w, "brow"))
    out.append((f["nose"], "nose"))
    for e in f["eyes"]: out.append((rim(e), "rim"))
    return out


def place(f):
    """Dove stanno le maschere e che pezzo sono: prima i tratti, poi la pelle, che si spinge finché è fitta uguale."""
    fixed = np.zeros((0, 2)); kind = []
    for pts, what in lines(f):
        q = along(pts, .98)
        for p in q:
            if len(fixed) == 0 or np.min(np.linalg.norm((fixed - p) / STEP, axis=1)) > .74:
                fixed = np.vstack([fixed, p]); kind.append(what)
    bad = lambda p, g: (np.min([in_eye(p[:, 0], p[:, 1], e, g) for e in f["eyes"]], 0) < 1) | in_mouth(p[:, 0], p[:, 1], f, g) | (np.abs(p[:, 0]) > outline(p[:, 1], f) - SIZE * .25) | (np.abs(p[:, 1]) > .5 - .01) | (np.max([near(p[:, 0], p[:, 1], t, .030) for t in f.get("tears", [])] or [np.zeros(len(p))], 0) > .5)
    rows = np.arange(-12, 13); g = np.array([((c + .5 * (r % 2)) * STEP[0], r * STEP[1]) for r in rows for c in range(-12, 13)])
    g = g[~bad(g, .006)]; g = g[np.min(np.linalg.norm((g[:, None] - fixed[None]) / STEP, axis=2), 1) > .62]
    dense = np.array([(x, y) for y in np.arange(-.49, .5, .012) for x in np.arange(-.42, .43, .012)]); dense = dense[~bad(dense, .004)]
    for k in range(260):
        if k in (90, 130, 170, 205):          # dove resta un vuoto ne entra un'altra
            for q in dense:
                if np.min(np.linalg.norm((np.vstack([fixed, g]) - q) / STEP, axis=1)) > (.80 if k < 200 else .84): g = np.vstack([g, q])
        allp = np.vstack([fixed, g]); d = g[:, None] - allp[None]; m = d / STEP; r = np.linalg.norm(m, axis=2); r[r < 1e-9] = 9
        push = np.where(r < 1.06, (1.06 - r) / r, 0)[..., None] * m; g2 = g + np.clip(push.sum(1) * .22, -.2, .2) * STEP
        ok = ~bad(g2, .004); g = np.where(ok[:, None], g2, g)
    keep = np.ones(len(g), bool)
    for i in range(len(g)):           # chi non ha trovato posto se ne va
        o = np.vstack([fixed, g[keep & (np.arange(len(g)) != i)]])
        if np.min(np.linalg.norm((o - g[i]) / STEP, axis=1)) < .74: keep[i] = False
    g = g[keep]; return np.vstack([fixed, g]), np.array(kind + ["skin"] * len(g))


def height(x, y, f):
    """Quanto è avanti il volto in un punto."""
    e = np.clip(np.sqrt(x * x + .0004) / np.maximum(outline(y, f), .02), 0, 1); tall = np.clip(1 - np.abs(y / .5) ** 3.2, 0, 1)
    z = .235 * (1 - e ** 2.5) ** .72 * tall ** .55
    for b in f["brows"]: z += .050 * near(x, y, b, .042)
    z += .085 * near(x, y, f["nose"], .036) + .050 * np.exp(-((x - f["nose"][-1][0]) ** 2 + (y - f["nose"][-1][1]) ** 2) / f["tip"] ** 2)
    for cx, cy, k in f["cheeks"]: z += .045 * k * np.exp(-((x - cx) / .075) ** 2 - ((y - cy) / .060) ** 2)
    for q in f["folds"]: z -= .030 * near(x, y, q, .026)
    for pts, what in lines(f):
        if what in ("lip", "low"): z += .030 * f["lips"][what == "low"] * near(x, y, pts, .032)
    for v in f["eyes"]: z -= .055 * np.exp(-np.maximum(in_eye(x, y, v, .03) - 1, 0) * 1.5)
    if f.get("pucker"): z += .05 * np.exp(-(x / .10) ** 2 - ((y + .295) / .09) ** 2)
    return z


def light(p, kind, f):
    """Quanta luce prende ogni maschera, e verso dove guarda la pelle lì sotto."""
    x, y = p.T; h = .004
    gx = (height(x + h, y, f) - height(x - h, y, f)) / (2 * h); gy = (height(x, y + h, f) - height(x, y - h, f)) / (2 * h)
    n = np.stack([-gx, -gy, np.ones_like(x)], 1); n /= np.linalg.norm(n, axis=1, keepdims=True); v = .10 + .82 * np.clip(n @ np.array([-.38, .66, .62]), 0, 1) ** 1.3
    for q in f["folds"]: v *= 1 - .75 * near(x, y, q, .026)
    for b in f["brows"]: v *= 1 - .55 * near(x, y, np.array(b) - [0, .062], .030)
    for e in f["eyes"]: v *= 1 - .45 * np.exp(-np.maximum(in_eye(x, y, e, .016) - 1, 0) * 2.2)
    for cx, cy, k in f["cheeks"]: v += .30 * k * np.exp(-((x - cx) / .055) ** 2 - ((y - cy - .012) / .045) ** 2)
    if f.get("pucker"):
        a = np.arctan2(y + .295, x); r = np.hypot(x / 1., y + .295); v *= 1 - .55 * (np.sin(a * 7) > .1) * (r > .05) * (r < .15)
    v *= 1 - .55 * ease(.70, 1.0, np.abs(x) / outline(y, f));
    v = np.where(kind == "brow", np.maximum(v, .80), v); v = np.where(kind == "lip", np.maximum(v * .9, .52), v); v = np.where(kind == "low", np.maximum(v, .78), v); v = np.where(kind == "nose", np.maximum(v, .72), v)
    under = np.max([ease(.01, -.03, y - e["at"][1]) * (np.hypot(x - e["at"][0], (y - e["at"][1])) < .16) for e in f["eyes"]], 0)
    v = np.where(kind == "rim", .16 + .58 * under, v)
    return np.clip(np.where(kind == "tooth", TOOTH, v), .04, 1.3), n


def jaw(p, f):
    """Quanto scende ogni maschera quando la mandibola cade (0-1): sotto la bocca tutto, sopra niente."""
    t, l, a, b = mouth(f); x = np.clip(p[:, 0], a + .02, b - .02); up, low = t(x), l(x); mid = (up + low) / 2; far = np.maximum(up - low, .03) * .5
    return ease(0, 1, (mid + far - p[:, 1]) / (2 * far))
