"""I volti grandi del Coro (metà vita), scelti da Davide il 2026-12-28: grotteschi, non smorfie. Luce dal basso e fronte
al buio; il sbagliato è il volto, non l'espressione. Ognuno è un disegno: occhi, bocche, denti, naso, orbite. Le maschere
si dispongono prima lungo i tratti, poi a riempire la pelle: i denti sono file di facce. Misure con il volto alto 1; un
tratto è largo una maschera. Lo usa choir_giant.py. Per un volto nuovo si aggiunge una voce a LOOKS, il suo nome a
ChoirModel.Look, e si risforna."""
import numpy as np
from scipy.interpolate import PchipInterpolator
from choir_faces import ease, width

SIZE = .0640                        # la misura di riferimento (ChoirFaceData.size); ognuna ha la sua, qui sotto
ROOM = np.array([.79, 1.07])        # quanto posto vuole una maschera alta 1 (è larga .78, e a bocca aperta il mento scende): di più di così, si taglierebbero
CORNER = 2.6                        # un ovale squadrato: la fronte è larga
# Quanto sono alte secondo che pezzo sono; la pelle va dalle più grandi alle più piccole, che riempiono i vuoti.
TALL = dict(tooth=.053, nose=.056, rim=.048, lip=.047, low=.048)
SKIN = [.056, .052, .048, .045, .042, .039]
# Da dove viene la luce, e quanto è chiara ogni fila di denti (quella dietro è in ombra).
LOW = np.array([-.28, -.62, .66]); LOW /= np.linalg.norm(LOW)
TEETH = (1., .50, .2)
curve = lambda *p: PchipInterpolator(*np.array(sorted(p)).T, extrapolate=True)


def eye(x, y, w=.092, h=.086, pupil=.42):
    """Dove sta, mezza larghezza e altezza dell'orbita, e la sua pupilla."""
    return dict(at=(x, y), half=(w, h), tilt=0., cut=0., pupil=pupil)


def two(y, w=.092, h=.086, x=.148):
    return [eye(-x, y, w, h), eye(x, y, w, h)]


def mouth(top, low, rows=(1, 1), side=9.):
    """Le due labbra (punti x, y), quante file di denti sopra e sotto, e fin dove arrivano di lato (oltre c'è la guancia tirata)."""
    return dict(top=top, low=low, at=np.zeros(2), turn=0., rows=rows, side=side)


def look(name, eyes, jaws, nose, jaw=1., hollow=0, sock=None):
    """hollow = guance scavate; sock = dove la carne affonda come in un'orbita, se non è dove sono gli occhi."""
    out = dict(name=name, eyes=eyes, mouths=[jaws], noses=[nose], brows=[], jaw=jaw, tip=.03, hollow=hollow)
    return out if sock is None else out | dict(sock=sock)


SHUT = mouth([(-.262, -.196), (-.15, -.200), (0, -.202), (.15, -.200), (.262, -.196)], [(-.262, -.196), (-.235, -.306), (-.12, -.322), (0, -.326), (.12, -.322), (.235, -.306), (.262, -.196)])
LOOKS = [
    # Orbite enormi, pupille piccolissime, tutti i denti scoperti: resta così a fissarti.
    look("fisso", two(.105), SHUT, [(0, .06), (0, .0), (0, -.075)]),
    # È lui che si apre: la fila di sopra resta dov'è, quella di sotto cade, e dietro ce n'è un'altra.
    look("aperto", two(.165), mouth([(-.255, -.20), (-.250, -.120), (-.15, -.105), (0, -.100), (.15, -.105), (.250, -.120), (.255, -.20)],
        [(-.255, -.20), (-.235, -.340), (-.13, -.386), (0, -.396), (.13, -.386), (.235, -.340), (.255, -.20)], (2, 1), .215), [(0, .12), (0, .05), (0, -.015)], jaw=1.12),
    # La mascella si è sganciata: la bocca è un buco fino al mento.
    look("sganciato", two(.215, .090, .084, .143), mouth([(-.165, -.17), (-.150, -.03), (-.10, .010), (0, .020), (.10, .010), (.150, -.03), (.165, -.17)],
        [(-.165, -.17), (-.170, -.31), (-.12, -.390), (0, -.402), (.12, -.390), (.170, -.31), (.165, -.17)], (1, 1), .125), [(0, .19), (0, .13), (0, .095)], hollow=1),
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

def along(points, n=700):
    """La stessa curva, fitta."""
    p = np.array(points, float); p = p[np.r_[True, np.linalg.norm(np.diff(p, axis=0), axis=1) > 1e-6]]; s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]; u = np.linspace(0, s[-1], n)
    return np.stack([PchipInterpolator(s, p[:, k])(u) for k in (0, 1)], 1)


def walk(q, tall, first=0):
    """Maschere in fila lungo la curva q, ognuna addosso a quella prima. Torna dove stanno e quanto avanza in fondo."""
    out = [first]; d = np.zeros(1)
    while True:
        rest = q[out[-1]:]; d = apart(rest, np.full(len(rest), tall), q[out[-1]][None], np.array([tall]))[:, 0]; far = np.flatnonzero(d >= 1.)
        if not len(far): return q[out], d[-1]
        out.append(out[-1] + far[0])


def fitted(q, tall, closed=False):
    """La fila che riempie meglio la curva, cambiando di poco la grandezza. Se è chiusa, l'ultima tocca la prima; se
    no q parte da metà (x = 0) e va da una parte: la fila comincia con una in mezzo o con due affiancate."""
    best = None
    for k in np.linspace(.88, 1.12, 25):
        size = tall * k; starts = [0] if closed else [0, int(np.argmax(np.abs(q[:, 0]) >= size * ROOM[0] * .5))]
        for first in starts:
            p, left = walk(q, size, first)
            if closed:
                left = apart(p[-1:], np.array([size]), p[:1], np.array([size]))[0, 0]
                if left < 1: p = p[:-1]; left = apart(p[-1:], np.array([size]), p[:1], np.array([size]))[0, 0]
                left -= 1
            cost = left + 1.2 * abs(k - 1)
            if best is None or cost < best[0]: best = (cost, p, size)
    return best[1], best[2]


def apart(p, s, q, r):
    """Quanto sono lontane le maschere p (alte s) dalle q (alte r): 1 = si toccano."""
    d = np.abs(p[:, None] - q[None]) / ((s[:, None] + r[None])[..., None] * .5 * ROOM); return np.sum(d ** CORNER, 2) ** (1 / CORNER)


def near(x, y, points, w):
    p = along(points, 60); return np.exp(-np.min(((x[:, None] - p[None, :, 0]) ** 2 + (y[:, None] - p[None, :, 1]) ** 2), 1) / w ** 2)


def rim(e, k=.55):
    """Il giro della palpebra, appena fuori dal buco."""
    c, s = np.cos(e["tilt"]), np.sin(e["tilt"]); v0 = e["half"][1] * (.5 if e["cut"] else 0); o = np.array(e["at"]) + [-s * v0, c * v0]; out = []
    for a in np.linspace(0, 2 * np.pi, 73):
        d = np.array([np.cos(a), np.sin(a)]); r = np.linspace(.002, .2, 200); q = in_eye(o[0] + d[0] * r, o[1] + d[1] * r, e); i = np.argmax(q >= 1); out.append(o + d * (r[i] + np.linalg.norm(d * TALL["rim"] * ROOM) * k))
    return np.array(out)


def lines(f):
    """I tratti del volto, solo la metà destra (l'altra è uguale): la curva, che pezzo è, se è chiusa."""
    out = []; m = f["mouths"][0]
    def off(c, sign, k, tall=TALL["tooth"]):
        g = np.gradient(c, axis=0); n = np.stack([-g[:, 1], g[:, 0]], 1); n /= np.linalg.norm(n, axis=1, keepdims=True); return c + n * sign * tall * ROOM * k
    b = m["top"][-1][0]; xs = b * np.sin(np.linspace(0, np.pi / 2, 200)); up, dn = (np.stack([xs, curve(*m[w])(xs)], 1) for w in ("top", "low"))
    for sign, c, rows in ((-1, up, m["rows"][0]), (1, dn, m["rows"][1])):
        for r in range(rows):
            q = off(c, sign, .54 + 1.08 * r); q = q[(q[:, 0] < min(m["side"], b - TALL["tooth"] * ROOM[0] * (.3 + .3 * r)))]
            out.append((q, "tooth%d" % r, False))
    out.append((off(up, 1, .53, TALL["lip"]), "lip", False)); out.append((off(dn, -1, .53, TALL["low"]), "low", False))
    for w in f["noses"]: out.append((w, "nose", False))
    for e in f["eyes"]:
        if e["at"][0] > 0: out.append((rim(e), "rim", True))
    return out


_PLACED = {}


def place(f):
    """La disposizione più fitta fra quelle provate: la pelle si può riempire in più modi."""
    if f["name"] not in _PLACED:
        tried = [filled(f, many, step, side) for many in (2, 3, 4) for step in (0., .0035) for side in (0., .4)]
        _PLACED[f["name"]] = max(tried, key=lambda one: np.sum(one[1] ** 2) + .0012 * len(one[1]))
    return _PLACED[f["name"]]


def filled(f, many, step, side):
    """many = quante vicine contano nel mettersi addosso, step = da dove parte la griglia, side = quanto comincia dai lati.
    Dove stanno le maschere, quanto sono grandi e che pezzo sono: prima i tratti, poi la pelle, dalle più grandi
    alle più piccole, ognuna addosso alle vicine. Nessuna ne copre un'altra, e le due metà sono uguali."""
    p, s, kind = np.zeros((0, 2)), np.zeros(0), []

    def put(q, tall, what, slack=1.):
        nonlocal p, s
        both = np.array([q]) if abs(q[0]) < 1e-6 else np.array([q, (-q[0], q[1])]); size = np.full(len(both), tall)
        # Il bordo del cappuccio la taglierebbe.
        if what != "skin" and abs(q[0]) + (.50 if what == "lip" else .30) * tall > outline(q[1] - .2 * tall, f): return
        if len(p) and apart(both, size, p, s).min() < slack or len(both) == 2 and apart(both[:1], size[:1], both[1:], size[1:]).min() < slack: return
        p, s = np.vstack([p, both]), np.r_[s, size]; kind.extend([what] * len(both))
    order = {"tooth": 0, "nose": 1, "rim": 2, "low": 3, "lip": 4}
    for pts, what, closed in sorted(lines(f), key=lambda l: order[l[1].rstrip("012")]):
        tall = TALL[what.rstrip("012")]; q = along(pts); row, size = (walk(q, tall)[0], tall) if what == "nose" else fitted(q, tall, closed)
        for one in row: put(one if abs(one[0]) > .004 else np.array([0, one[1]]), size, what, .97)
    grid = np.array([(x, y) for y in np.arange(-.49 + step, .491, .007) for x in np.arange(0, .421, .007)])
    for tall in SKIN:
        x, y = grid.T; edge = np.min([outline(np.clip(y + k * tall, -.5, .5), f) for k in (-.32, 0, .32)], 0)
        ok = (np.abs(x) + .50 * tall + .010 < edge) & (y + .47 * tall < .5) & (y - .55 * tall > -.47) & ~in_mouth(x, y, f, .40 * tall) & ((x == 0) | (x > tall * ROOM[0] * .5))
        for e in f["eyes"]: ok &= in_eye(x, y, e, .40 * tall) >= 1
        g = grid[ok]
        while len(g):
            d = apart(g, np.full(len(g), tall), p, s); near = d.min(1) >= 1; g, d = g[near], d[near]
            if not len(g): break
            # Quella che sta più addosso alle vicine: così restano meno vuoti.
            put(g[np.argmin(np.sort(d, 1)[:, :many].sum(1) - side * np.abs(g[:, 0]))], tall, "skin", .999)
    return p, s, np.array(kind)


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
    for pts, what, _closed in lines(f):
        if what in ("lip", "low"): z += .028 * near(np.abs(x), y, pts, .030)
    return z

def light(p, tall, kind, f):
    """Quanta luce prende ogni maschera (sopra 1: è un dente, 1 + quanto è chiaro), e verso dove guarda la pelle lì sotto."""
    x, y = p.T; h = .004; n = 0
    # La pelle si guarda in tutta la larghezza della maschera, se no una sola, su una gobba, si accende a caso.
    for a, b in [(0, 0), (-.8, 0), (.8, 0), (0, -.8), (0, .8), (-.5, -.5), (.5, .5), (-.5, .5), (.5, -.5)]:
        X, Y = x + a * tall, y + b * tall
        gx = (height(X + h, Y, f) - height(X - h, Y, f)) / (2 * h); gy = (height(X, Y + h, f) - height(X, Y - h, f)) / (2 * h); n = n + np.stack([-gx, -gy, np.ones_like(x)], 1)
    n = n / np.linalg.norm(n, axis=1, keepdims=True)
    v = .03 + 1.05 * np.clip(n @ LOW, 0, 1) ** 1.8 + .10 * np.clip(n @ np.array([.55, .55, .5]), 0, 1)
    v *= 1 - .58 * ease(-.05, .42, y)        # viene dal basso: la fronte resta al buio
    v *= 1 - .5 * ease(.75, 1.0, np.abs(x) / outline(y, f))
    v = np.where(kind == "rim", v * .55, v)
    v = np.clip(.26 + 1.15 * v, .0, 1.0)
    for row, bright in enumerate(TEETH): v = np.where(kind == "tooth%d" % row, 1 + bright, v)     # sopra 1 è un dente
    return v, n


DROP = .05         # di quanto scende la mandibola (face_jaw di choir_model.tres, e un filo di più)


def jaw(p, s, f):
    """Quanto scende ogni maschera quando la mandibola cade (0-1): sotto la bocca tutto, sopra niente."""
    m = f["mouths"][0]; t, l = curve(*m["top"]), curve(*m["low"]); x = np.clip(p[:, 0], m["top"][0][0] + .02, m["top"][-1][0] - .02)
    up, low = t(x), l(x); far = np.maximum(up - low, .03) * .5; out = ease(0, 1, ((up + low) / 2 + far - p[:, 1]) / (2 * far))
    # Chi sta sotto scende almeno quanto chi ha sopra, se no quella le finisce addosso.
    for _ in range(12):
        for a in (.25, .5, .75, 1.):
            q = p - np.stack([np.zeros(len(p)), DROP * a * out], 1); near = apart(q, s, q, s)
            for i, j in np.argwhere((near < 1.05) & (p[:, None, 1] > p[None, :, 1]) & (out[:, None] > out[None])): out[j] = max(out[j], out[i])
    return out
