"""I volti grandi del Coro (metà vita), scelti da Davide il 2026-12-28: grotteschi, non smorfie. Luce dal basso e fronte
al buio; il sbagliato è il volto, non l'espressione. Ognuno è un disegno: occhi, bocche, denti, naso, orbite. Le maschere
si dispongono prima lungo i tratti, poi a riempire la pelle: i denti sono file di facce. Misure con il volto alto 1; un
tratto è largo una maschera. Lo usa choir_giant.py. Per un volto nuovo si aggiunge una voce a LOOKS, il suo nome a
ChoirModel.Look, e si risforna."""
import numpy as np
from scipy.interpolate import PchipInterpolator
from choir_faces import ease, width

STEP = np.array([.0480, .0555])      # ogni quanto sta una maschera
SIZE = .0640                        # quanto è alta una maschera
# Da dove viene la luce, e quanto è chiara ogni fila di denti (quella dietro è in ombra).
LOW = np.array([-.28, -.62, .66]); LOW /= np.linalg.norm(LOW)
TEETH = (1., .42, .13)
curve = lambda *p: PchipInterpolator(*np.array(sorted(p)).T, extrapolate=True)


def eye(x, y, w=.092, h=.086, pupil=.42):
    """Dove sta, mezza larghezza e altezza dell'orbita, e la sua pupilla."""
    return dict(at=(x, y), half=(w, h), tilt=0., cut=0., pupil=pupil)


def two(y, w=.092, h=.086, x=.148):
    return [eye(-x, y, w, h), eye(x, y, w, h)]


def mouth(top, low, rows=1, side=9.):
    """Le due labbra (punti x, y), quante file di denti, e fin dove arrivano di lato (oltre c'è la guancia tirata)."""
    return dict(top=top, low=low, teeth=(1, 1), at=np.zeros(2), turn=0., rows=rows, side=side)


def look(name, eyes, jaws, nose, jaw=1., hollow=0, sock=None):
    """hollow = guance scavate; sock = dove la carne affonda come in un'orbita, se non è dove sono gli occhi."""
    out = dict(name=name, eyes=eyes, mouths=[jaws], noses=[nose], brows=[], jaw=jaw, tip=.03, hollow=hollow)
    return out if sock is None else out | dict(sock=sock)


SHUT = mouth([(-.250, -.205), (-.15, -.212), (0, -.216), (.15, -.212), (.250, -.205)], [(-.250, -.205), (-.18, -.318), (0, -.330), (.18, -.318), (.250, -.205)])
LOOKS = [
    # Orbite enormi, pupille piccolissime, tutti i denti scoperti: resta così a fissarti.
    look("fisso", two(.105), SHUT, [(0, .06), (0, .0), (0, -.075)]),
    # È lui che si apre: la fila di sopra resta dov'è, quella di sotto cade, e dietro ce n'è un'altra.
    look("aperto", two(.165), mouth([(-.255, -.20), (-.250, -.120), (-.15, -.105), (0, -.100), (.15, -.105), (.250, -.120), (.255, -.20)],
        [(-.255, -.20), (-.235, -.365), (-.13, -.430), (0, -.445), (.13, -.430), (.235, -.365), (.255, -.20)], 2, .215), [(0, .12), (0, .05), (0, -.015)], jaw=1.12),
    # La mascella si è sganciata: la bocca è un buco fino al mento.
    look("sganciato", two(.215, .090, .084, .143), mouth([(-.165, -.17), (-.150, -.03), (-.10, .010), (0, .020), (.10, .010), (.150, -.03), (.165, -.17)],
        [(-.165, -.17), (-.170, -.33), (-.12, -.425), (0, -.445), (.12, -.425), (.170, -.33), (.165, -.17)], 1, .125), [(0, .19), (0, .13), (0, .095)], hollow=1),
    # Dove ci sono gli occhi, pelle liscia. I denti sono gli stessi.
    look("senza occhi", [], SHUT, [(0, .06), (0, .0), (0, -.075)], sock=[]),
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
        full = cut; cut = lambda c, k: full(c, k)[np.abs(local(m, *full(c, k).T)[0]) < m["side"]]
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
    """Quanto è avanti il volto in un punto."""
    e = np.clip(np.sqrt(x * x + .0004) / np.maximum(outline(y, f), .02), 0, 1); tall = np.clip(1 - np.abs(y / .5) ** 3.2, 0, 1)
    z = .30 * (1 - e ** 2.3) ** .75 * tall ** .55
    G = lambda cx, cy, sx, sy: np.exp(-((x - cx) / sx) ** 2 - ((y - cy) / sy) ** 2)
    sockets = f.get("sock", [e["at"] + e["half"] for e in f["eyes"] if e["half"][0] > .03])
    for cx, cy, w, h in sockets:
        big = min(w / .085, 1.2)
        z -= .075 * big * G(cx, cy, w * 1.25, h * 1.6); z += .055 * big * G(cx, cy + h * 2.1, w * 1.5, .030)
        if len(sockets) <= 3: z += .050 * G(cx + .07 * np.sign(cx), cy - (h + .075), .075, .045)
    for q in f["noses"]: z += .085 * near(x, y, q, .030) + .040 * np.exp(-((x - q[-1][0]) ** 2 + (y - q[-1][1]) ** 2) / f["tip"] ** 2)
    if f.get("hollow"): z -= .060 * (G(-.215, -.165, .070, .10) + G(.215, -.165, .070, .10))
    for pts, what in lines(f):
        if what in ("lip", "low"): z += .028 * near(x, y, pts, .030)
    return z

def light(p, kind, f):
    """Quanta luce prende ogni maschera (sopra 1: è un dente, 1 + quanto è chiaro), e verso dove guarda la pelle lì sotto."""
    x, y = p.T; h = .004
    gx = (height(x + h, y, f) - height(x - h, y, f)) / (2 * h); gy = (height(x, y + h, f) - height(x, y - h, f)) / (2 * h)
    n = np.stack([-gx, -gy, np.ones_like(x)], 1); n /= np.linalg.norm(n, axis=1, keepdims=True)
    v = .03 + 1.05 * np.clip(n @ LOW, 0, 1) ** 1.8 + .10 * np.clip(n @ np.array([.55, .55, .5]), 0, 1)
    v *= 1 - .60 * ease(-.05, .5, y)        # viene dal basso: la fronte resta al buio
    v *= 1 - .5 * ease(.75, 1.0, np.abs(x) / outline(y, f))
    v = np.where(kind == "rim", v * .55, v)
    v = np.clip(v, .02, 1.0)
    for row, bright in enumerate(TEETH): v = np.where(kind == "tooth%d" % row, 1 + bright, v)     # sopra 1 è un dente
    return v, n


def jaw(p, f):
    """Quanto scende ogni maschera quando la mandibola cade (0-1): sotto la bocca tutto, sopra niente."""
    m = f["mouths"][0]; t, l = curve(*m["top"]), curve(*m["low"]); x = np.clip(p[:, 0], m["top"][0][0] + .02, m["top"][-1][0] - .02)
    up, low = t(x), l(x); far = np.maximum(up - low, .03) * .5; return ease(0, 1, ((up + low) / 2 + far - p[:, 1]) / (2 * far))
