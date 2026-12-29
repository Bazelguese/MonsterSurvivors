# Bozza (non è nel gioco): il secondo giro di volti proposti a Davide il 2026-12-28. python3 docs/bozze/coro/volti_secondo_giro.py <file.png>
import sys
sys.path.insert(0, "tools")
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


def bocca(top, low, teeth=(1, 1), lips=(1.2, 1.3), at=(0, 0), turn=0., rows=1):
    return dict(top=top, low=low, teeth=teeth, lips=lips, at=np.array(at, float), turn=np.radians(turn), rows=rows)

def giro(w, h, n=9):
    a = np.linspace(np.pi, 0, n); return [(w * np.cos(k), h * np.sin(k)) for k in a], [(w * np.cos(k), -h * np.sin(k)) for k in a]

mandorla = lambda w, u, d: ([(-w, 0), (-w * .5, u * .8), (0, u), (w * .5, u * .8), (w, 0)], [(-w, 0), (-w * .5, -d * .8), (0, -d), (w * .5, -d * .8), (w, 0)])
F = lambda name, eyes, mouths, brows=(), noses=(), folds=(), cheeks=(), jaw=1., tip=.06: dict(name=name, eyes=eyes, mouths=mouths, brows=list(brows), noses=list(noses), folds=list(folds), cheeks=list(cheeks), jaw=jaw, tip=tip)
O = [(-.148, .105, .092, .086), (.148, .105, .092, .086)]      # le orbite di Fisso
def due(y, w=.092, h=.086, x=.148, pupil=.42): return [eye(-x, y, w, h, pupil=pupil), eye(x, y, w, h, pupil=pupil)]
DENTI = lambda y=0.: bocca([(-.250, -.205 + y), (-.15, -.212 + y), (0, -.216 + y), (.15, -.212 + y), (.250, -.205 + y)], [(-.250, -.205 + y), (-.18, -.318 + y), (0, -.330 + y), (.18, -.318 + y), (.250, -.205 + y)])
NASO = [[(0, .06), (0, .0), (0, -.075)]]
LOOKS = [
 # la mascella si è sganciata: orbite di Fisso, denti sopra e sotto, e ai lati la guancia tirata
 F("1A  FAUCI, sganciata", due(.215, .090, .084, .143), [bocca([(-.165, -.17), (-.150, -.03), (-.10, .010), (0, .020), (.10, .010), (.150, -.03), (.165, -.17)], [(-.165, -.17), (-.170, -.33), (-.12, -.425), (0, -.445), (.12, -.425), (.170, -.33), (.165, -.17)], rows=1) | dict(side=.125)], noses=[[(0, .19), (0, .13), (0, .095)]], jaw=1.0, tip=.03) | dict(hollow=1),
 # è Fisso che si apre: la fila di sopra resta dov'è, quella di sotto cade
 F("1B  FAUCI, Fisso che si apre", due(.165), [bocca([(-.255, -.20), (-.250, -.120), (-.15, -.105), (0, -.100), (.15, -.105), (.250, -.120), (.255, -.20)], [(-.255, -.20), (-.235, -.365), (-.13, -.430), (0, -.445), (.13, -.430), (.235, -.365), (.255, -.20)], rows=2) | dict(side=.215)], noses=[[(0, .12), (0, .05), (0, -.015)]], jaw=1.12, tip=.03) | dict(hollow=0),
 # aperta nel buio: si vedono solo i denti davanti, e in fondo qualcuno guarda
 F("1C  FAUCI, con qualcuno in fondo", [eye(-.150, .255, .078, .066, pupil=0), eye(.150, .255, .078, .066, pupil=0), eye(-.052, -.150, .02, .02, pupil=.42), eye(.052, -.150, .02, .02, pupil=.42)], [bocca([(-.225, -.15), (-.20, .03), (-.11, .115), (0, .135), (.11, .115), (.20, .03), (.225, -.15)], [(-.225, -.15), (-.215, -.31), (-.14, -.42), (0, -.445), (.14, -.42), (.215, -.31), (.225, -.15)], rows=2)], jaw=1.16) | dict(hollow=0),
 # un occhio solo, dove deve stare; l'altra orbita è chiusa
 F("6A  VUOTO, un occhio solo", [eye(-.148, .105, .092, .086, pupil=.42)], [], noses=NASO, tip=.03) | dict(sock=O, hollow=1, line=1),
 # due buchi neri e nient'altro
 F("6B  VUOTO, nessuno dentro", due(.105, pupil=0), [], noses=NASO, tip=.03) | dict(hollow=1, line=0),
 # dove ci sono gli occhi, pelle liscia; tutti i denti
 F("6C  VUOTO, senza occhi", [], [DENTI()], noses=NASO, tip=.03) | dict(sock=[], hollow=0),
]


def outline(y, f):
    w = np.asarray(width(np.clip(y, -.5, .5)), float); return w * (1 + (f["jaw"] - 1) * ease(.0, -.3, y))


def in_eye(x, y, e, grow=0.):
    c, s = np.cos(e["tilt"]), np.sin(e["tilt"]); X, Y = x - e["at"][0], y - e["at"][1]; u, v = X * c + Y * s, -X * s + Y * c
    q = (np.abs(u) / (e["half"][0] + grow)) ** 2.2 + (np.abs(v) / (e["half"][1] + grow)) ** 2.0
    if e["cut"]:       # l'occhio che ride: la guancia lo spinge da sotto
        q = np.maximum(q, 2 - ((u / (e["half"][0] * 1.15)) ** 2 + ((v + e["half"][1] * 1.05) / (e["half"][1] * (1 + e["cut"]) - grow)) ** 2))
    return q


def local(m, x, y):
    c, s = np.cos(m["turn"]), np.sin(m["turn"]); X, Y = x - m["at"][0], y - m["at"][1]; return X * c + Y * s, -X * s + Y * c

def world(m, p):
    c, s = np.cos(m["turn"]), np.sin(m["turn"]); return np.stack([p[:, 0] * c - p[:, 1] * s, p[:, 0] * s + p[:, 1] * c], 1) + m["at"]

def in_mouth(x, y, f, grow=0.):
    out = np.zeros(np.shape(x), bool)
    for m in f["mouths"]:
        u, v = local(m, x, y); t, l = curve(*m["top"]), curve(*m["low"]); a, b = m["top"][0][0], m["top"][-1][0]; U = np.clip(u, a, b)
        out |= (u > a - grow) & (u < b + grow) & (v < t(U) + grow) & (v > l(U) - grow)
    return out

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
    out = []
    def off(c, sign, k):
        g = np.gradient(c, axis=0); n = np.stack([-g[:, 1], g[:, 0]], 1); n /= np.linalg.norm(n, axis=1, keepdims=True); return c + n * sign * STEP * k
    for m in f["mouths"]:
        a, b = m["top"][0][0], m["top"][-1][0]; xs = (a + b) / 2 - np.cos(np.linspace(0, np.pi, 90)) * (b - a) / 2
        up = world(m, np.stack([xs, curve(*m["top"])(xs)], 1)); dn = world(m, np.stack([xs, curve(*m["low"])(xs)], 1))
        cut = lambda c, k: c[k:-k] if k else c
        full = cut; cut = lambda c, k: full(c, k)[np.abs(local(m, *full(c, k).T)[0]) < m.get("side", 9)]
        for r in range(m["rows"]):
            if m["teeth"][0]: out.append((cut(off(up, -1, .50 + 1.12 * r), 9 if m["rows"] == 1 else 2 + 6 * r), "tooth%d" % r))
            if m["teeth"][1]: out.append((cut(off(dn, 1, .50 + 1.12 * r), 9 if m["rows"] == 1 else 2 + 6 * r), "tooth%d" % r))
        out.append((off(up, 1, .55), "lip")); out.append((full(off(dn, -1, .55), 5), "low"))
    for w in f["brows"]: out.append((w, "brow"))
    for w in f["noses"]: out.append((w, "nose"))
    for e in f["eyes"]:
        if not in_mouth(np.array([e["at"][0]]), np.array([e["at"][1]]), f)[0]: out.append((rim(e), "rim"))
    return out


def place(f):
    """Dove stanno le maschere e che pezzo sono: prima i tratti, poi la pelle, che si spinge finché è fitta uguale."""
    fixed = np.zeros((0, 2)); kind = []
    for pts, what in lines(f):
        q = along(pts, .98)
        for p in q:
            if len(fixed) == 0 or np.min(np.linalg.norm((fixed - p) / STEP, axis=1)) > .74:
                fixed = np.vstack([fixed, p]); kind.append(what)
    bad = lambda p, g: (np.min([in_eye(p[:, 0], p[:, 1], e, g) for e in f["eyes"]] + [np.full(len(p), 9.)], 0) < 1) | in_mouth(p[:, 0], p[:, 1], f, g) | (np.abs(p[:, 0]) > outline(p[:, 1], f) - SIZE * .25) | (np.abs(p[:, 1]) > .5 - .01) | (np.max([np.zeros(len(p))], 0) > .5)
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
    e = np.clip(np.sqrt(x * x + .0004) / np.maximum(outline(y, f), .02), 0, 1); tall = np.clip(1 - np.abs(y / .5) ** 3.2, 0, 1)
    z = .30 * (1 - e ** 2.3) ** .75 * tall ** .55
    G = lambda cx, cy, sx, sy: np.exp(-((x - cx) / sx) ** 2 - ((y - cy) / sy) ** 2)
    up = 1
    sockets = f.get("sock", [e["at"] + e["half"] for e in f["eyes"] if e["half"][0] > .03])
    for cx, cy, w, h in sockets:
        big = min(w / .085, 1.2)
        z -= .075 * big * G(cx, cy, w * 1.25, h * 1.6); z += .055 * big * G(cx, cy + up * h * 2.1, w * 1.5, .030)
        if len(sockets) <= 3: z += .050 * G(cx + .07 * np.sign(cx), cy - up * (h + .075), .075, .045)
    for q in f["noses"]: z += .085 * near(x, y, q, .030) + .040 * np.exp(-((x - q[-1][0]) ** 2 + (y - q[-1][1]) ** 2) / f["tip"] ** 2)
    if f.get("hollow"): z -= .060 * (G(-.215, -.165 * up, .070, .10) + G(.215, -.165 * up, .070, .10))
    if f.get("line"): z -= .060 * G(0, -.262, .14, .026); z += .02 * G(0, -.225, .12, .025) + .025 * G(0, -.305, .11, .03)
    for pts, what in lines(f):
        if what in ("lip", "low"): z += .028 * near(x, y, pts, .030)
    return z

def light(p, kind, f):
    x, y = p.T; h = .004
    gx = (height(x + h, y, f) - height(x - h, y, f)) / (2 * h); gy = (height(x, y + h, f) - height(x, y - h, f)) / (2 * h)
    n = np.stack([-gx, -gy, np.ones_like(x)], 1); n /= np.linalg.norm(n, axis=1, keepdims=True)
    v = .03 + 1.05 * np.clip(n @ LOW, 0, 1) ** 1.8 + .10 * np.clip(n @ np.array([.55, .55, .5]), 0, 1)
    v *= 1 - .60 * ease(-.05, .5, y)        # viene dal basso: la fronte resta al buio
    v *= 1 - .5 * ease(.75, 1.0, np.abs(x) / outline(y, f))
    v = np.where(kind == "rim", v * .55, v)
    return np.clip(np.select([kind == "tooth0", kind == "tooth1", kind == "tooth2"], [1.0, .42, .13], v), .02, 1.0), n
LOW = np.array([-.28, -.62, .66]); LOW /= np.linalg.norm(LOW)


from PIL import Image, ImageDraw, ImageFilter
import choir_faces as cf
S = 760; at = Image.open("art/choir/masks.png").convert("RGBA")
def tile(k):
    ys, xs = np.mgrid[.5:-.5:104j, -.39:.39:80j]; uv = cf.tile_uv(k, xs, ys); uv = np.stack(uv, -1) if isinstance(uv, tuple) else uv
    a = np.asarray(at); im = a[np.clip((uv[..., 1] * a.shape[0]).astype(int), 0, a.shape[0] - 1), np.clip((uv[..., 0] * a.shape[1]).astype(int), 0, a.shape[1] - 1)].copy()
    im[..., 3] = np.where(np.abs(xs) < width(ys), np.where(im[..., 3] < 50, 0, 255), 0); return im
T = [tile(k) for k in range(6)]; rng = np.random.default_rng(2)
def draw(f, p, kind, v, z):
    im = Image.new("RGB", (int(S * .98), int(S * 1.12)), (3, 2, 6)); X = lambda x: S * .49 + x * S; Y = lambda y: S * .56 - y * S; todo = [(z[i], p[i], v[i], kind[i], 1.) for i in range(len(p))]
    for e in f["eyes"]: e["pupil"] and todo.append((9, np.array(e["at"]), 1, "pupil", 1.4 * e["pupil"]))
    for _z, q, l, k, big in sorted(todo, key=lambda r: r[0]):
        t = T[0 if k == "pupil" else rng.integers(6)].astype(float).copy(); c = t[..., :3]
        if k == "pupil": c = c.mean(-1, keepdims=True) / 150 * np.array([255, 26, 14.])
        elif k[:5] == "tooth": c = c.mean(-1, keepdims=True) / 170 * np.array([214, 200, 165.]) * l
        else: c = c * (np.array([.10, .07, .16]) * (1 - l) + np.array([1, .95, .9]) * l) * .95
        t[..., :3] = np.clip(c, 0, 255); w, h = SIZE * .78 * S * big, SIZE * S * big; m = Image.fromarray(t.astype(np.uint8)).resize((int(w), int(h)), Image.BILINEAR); im.paste(m, (int(X(q[0]) - w / 2), int(Y(q[1]) - h / 2)), m)
    return Image.blend(im, im.filter(ImageFilter.GaussianBlur(5)), .15)
ims = []
for f in LOOKS:
    p, k = place(f); v, n = light(p, k, f); z = height(p[:, 0], p[:, 1], f); print(f["name"], len(p)); ims.append(draw(f, p, k, v, z))
from PIL import ImageFont
W, H = ims[0].size; out = Image.new('RGB', (W * 3, H * 2)); font = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', 32)
N = [f['name'] for f in LOOKS]
for i, im in enumerate(ims): ImageDraw.Draw(im).text((24, 20), N[i], font=font, fill=(200, 190, 215)); out.paste(im, (i % 3 * W, i // 3 * H))
out.save(sys.argv[1])
