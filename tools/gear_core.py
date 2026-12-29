"""Gli attrezzi dell'equipaggiamento a pezzi del domatore: dove sta il corpo base, cinghie, lastre, tasche, materiali.

Un pezzo sta sopra il corpo base (tamer_base.py) e non lo sostituisce: attorno il corpo si vede. I pezzi stanno
in un file per famiglia (gear_street.py, gear_beasts.py); li mette insieme tools/tamer_gear.py.
I materiali sono quelli di sempre del domatore: pixel grossi, retino, macchie e consumo (`shade` qui sotto).
A tinte piatte e righe pulite sembrano un cartone animato (Davide, 2026-12-28).
"""
import numpy as np

import tamer_base as tb
import tamer_model as tm
import wardrobe_core as wc
from model_core import axis_rot, hexes, noise, smooth
from tamer_model import BODY, INWARD, LEATHER, blend, line, ring, sided
from tamer_moves import ARM



def shade(t, scale, value, dither=None):
    """La tinta di un materiale: sporca e consumata, col retino fra un tono e l'altro. Quello che le ricette
    chiedono (dither) non conta: qui niente è liscio, tranne la pelle, che ha il suo pittore."""
    p = t["p"]
    grit = (noise(p * 34, 977) - .5) * .26 + (noise(p * 12, 978) - .5) * .24
    return tm.shade(t, scale, value - .05 - tm.wear(t) * .30 + grit, .60)


STEEL = hexes("0a0c0e 1b2023 333a3e 586166 8f9899")
WAX = hexes("0a0b0a 181a18 292b28 403f39 5e5b50")
QUILT = hexes("0b0a0b 1a181b 2b292d 424046 605e63")
ROPE = hexes("1a140d 3a2e1e 65523a 927b59 b7a27c")
GLASS = hexes("4a2508 a4560f ec9a2c ffd27a")
RUST = hexes("120805 2c150c 4f2716 7a4024 a05c38")
GLOWS = list(GLASS[1:])      # quello che brilla da solo

# --- Dove sta il corpo -----------------------------------------------------------------------
TORSO = np.array(((1.424, .070, .050, .076, 1), (1.404, .104, .060, .084, 1), (1.380, .146, .070, .092, .95), (1.345, .164, .084, .099, .92), (1.280, .152, .098, .104, .9), (1.210, .145, .101, .101, .92),
                  (1.120, .140, .101, .097, .94), (1.050, .149, .109, .104, .95), (.990, .150, .110, .110, .94), (.945, .152, .109, .112, .92), (.880, .150, .104, .113, .9), (.825, .150, .098, .110, .9)))


def on(y, degrees, out=0.0):
    """Un punto sul busto: quota, da che parte (0 davanti, 90 a sinistra), staccato di out."""
    w, f, b, q = (np.interp(-y, -TORSO[:, 0], TORSO[:, k]) for k in (1, 2, 3, 4))
    a = np.radians(degrees)
    s, c = np.sin(a), np.cos(a)
    return np.array(((w + out) * np.sign(s) * abs(s) ** q, y, ((f if c > 0 else b) + out) * np.sign(c) * abs(c) ** q))


def body(p):
    """I pesi di un punto sul busto: la spalla segue un poco il braccio, il fianco un poco la coscia."""
    x, y = abs(p[0]), p[1]
    side = "L" if p[0] > 0 else "R"
    if y < .99:
        return blend([(.80, {"hips": .72, "thigh" + side: .28}), (.92, {"hips": 1}), (.99, {"hips": .5, "spine": .5})], y)
    w = dict(blend(BODY, y))
    pull = .38 * float(smooth(.08, .15, x)) * float(smooth(1.18, 1.30, y))
    w = {k: v * (1 - pull) for k, v in w.items()}
    w["arm" + side] = pull
    return w


OVER = [0.0]      # quanto staccare cinghie e spallacci se sotto c'è già un gilet o una corazza


def strap(m, spots, half, paint="strap", thick=.007, out=.004, weights=None):
    """Una cinghia che segue il corpo: spots = (quota, gradi, quanto in più è staccata)."""
    p = np.array([on(y, d, out + more) for y, d, more in spots])
    away = np.array([on(y, d, out + more + .02) - on(y, d, out + more) for y, d, more in spots])
    ribbon(m, p, away, half, paint, thick, weights or body)


def ribbon(m, p, away, half, paint, thick, weights):
    p, away = np.asarray(p, float), np.asarray(away, float)
    ways = np.gradient(p, axis=0)
    rows = []
    for q, o, w in zip(p, away, ways):
        o = o / np.linalg.norm(o)
        side = np.cross(w, o)
        side /= np.linalg.norm(side)
        rows.append([q - side * half, q - side * half + o * thick, q + side * half + o * thick, q + side * half])
    m.sheet("strap", rows, lambda r, c: weights(p[r]), True, density=1.5, paint=paint, hard=False)


def buckle(m, p, away, up, size, weights):
    p, away, up = (np.asarray(v, float) for v in (p, away, up))
    away = away / np.linalg.norm(away)
    up = up - away * (up @ away)
    up /= np.linalg.norm(up)
    side = np.cross(up, away)
    g = []
    for d, k in ((0, 1), (.010, 1), (.010, .55), (.004, .55)):
        g.append([p + away * d + (side * a + up * b) * size * k for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
    m.sheet("buckle", g, lambda r, c: weights, True, density=1.4, paint="brass", hard=True)


def inner(m, name, grid, weights, paint="dark", density=.6):
    """La faccia di dentro di una cosa cava (elmo, collare): guarda verso il suo mezzo, e nessuno la rivolta."""
    g = np.asarray(grid, float)
    g = np.concatenate([g, g[:, :1]], axis=1)
    a, b, c, d = (q - g.mean(axis=(0, 1)) for q in (g[:-1, :-1], g[1:, :-1], g[1:, 1:], g[:-1, 1:]))
    turned = (np.cross(b - a, c - a) * a).sum() + (np.cross(c - a, d - a) * a).sum() > 0
    m.sheet(name, grid, weights, True, turned, density=density, paint=paint, settled=True)


def lame(m, grid, inside, weights, paint, flip=False, density=1.5):
    """Una lastra coi suoi due lati e lo spessore."""
    wc.slab(m, "lame", grid, inside, weights, paint, "dark", "edge", flip, density)


def body_plate(m, levels, span, paint, weights=body, thick=.014, n=9, density=1.5, curve=None):
    """Una lastra sul busto: levels = (quota, staccata, quanto sporge in mezzo)."""
    a = np.linspace(span[0], span[1], n)
    mid = (span[0] + span[1]) / 2
    ridge = lambda d: max(1 - abs(d - mid) / (span[1] - mid), 0) ** 1.4
    # curve(riga, quanto è in fuori da 0 a 1) = di quanto sale lì l'orlo: scollo, giro delle braccia, punta sulla pancia.
    ys = np.array([[y + (curve(k, abs(d - mid) / (span[1] - mid)) if curve else 0) for d in a] for k, (y, _o, _r) in enumerate(levels)])
    out = np.array([[on(ys[k, c], d, o + r * ridge(d)) for c, d in enumerate(a)] for k, (_y, o, r) in enumerate(levels)])
    inn = np.array([[on(ys[k, c], d, o + r * ridge(d) - thick) for c, d in enumerate(a)] for k, (_y, o, r) in enumerate(levels)])
    lame(m, out, inn, lambda r, c: weights(out[r, c]), paint, density=density)


def arm_plate(m, side, spots, half, weights, paint="steel", mid=90, n=8, thick=.012, peak=0.0):
    """Una lastra a tegola attorno al braccio: spots = (quanto lontano dalla spalla, largo, spesso)."""
    f = sided(side)
    a = np.radians(np.linspace(mid - half, mid + half, n))
    ridge = lambda t: peak * max(1 - abs(np.degrees(t) - mid) / half, 0) ** 1.2
    g = [np.array([[f(tm.along(d) - INWARD * (w - less + ridge(t)) * np.sin(t) + np.array((0, 0, 1)) * (z - less + ridge(t) * .5) * np.cos(t)) for t in a] for d, w, z in spots]) for less in (0, thick)]
    lame(m, g[0], g[1], (lambda r, c: weights(spots[r][0])) if callable(weights) else (lambda r, c: weights), paint, side == "R")


def pouch(m, p, degrees, half, weights, paint="pouch"):
    """Una tasca di cuoio con la patta: un sacchetto smussato, girato in fuori."""
    a = np.radians(degrees)
    out, side, up = np.array((np.sin(a), 0, np.cos(a))), np.array((np.cos(a), 0, -np.sin(a))), np.array((0, 1.0, 0))
    w, h, d = half
    rows = []
    for z, k in ((-d, .96), (d * .55, 1), (d, .84)):
        rows.append([p + out * z + side * w * x * k + up * h * y * k for x, y in ((-.8, -1), (.8, -1), (1, -.75), (1, 1), (-1, 1), (-1, -.75))])
    rows = np.array(rows)
    rows = np.concatenate([rows, np.repeat(rows[-1].mean(axis=0)[None, None], 6, 1)])
    m.sheet("pouch", rows, lambda r, c: weights, True, density=1.6, paint=paint)
    flap = np.array([[p + out * z + side * w * x * 1.08 + up * h * y for x in (-1, -.35, .35, 1)] for z, y in ((-d, 1.06), (d * .9, 1.08), (d * 1.22, .75), (d * 1.24, .10))])
    flap[-1, 1:3] -= up * h * .22
    m.sheet("flap", flap, lambda r, c: weights, False, False, density=1.6, paint="flap")
    m.sheet("flap", flap - out * .004, lambda r, c: weights, False, True, density=.6, paint="dark")


def leg_plate(m, side, spots, half, weights, paint="steel", peak=.010, thick=.012, n=7):
    """Una lastra davanti alla gamba: spots = (quota, centro x, centro z, largo, spesso)."""
    f = sided(side)
    a = np.radians(np.linspace(-half, half, n))
    ridge = lambda t: peak * max(1 - abs(np.degrees(t)) / half, 0) ** 1.2
    g = [np.array([[f(np.array((x + (w - less) * np.sin(t), y, z + (d - less + ridge(t)) * np.cos(t)))) for t in a] for y, x, z, w, d in spots]) for less in (0, thick)]
    lame(m, g[0], g[1], lambda r, c: weights(spots[r][0]) if callable(weights) else weights, paint, side == "R")


def on_head(y, degrees, out):
    p, away = tb.on_skull(y, degrees)
    return p + away * out


# --- I materiali: toni pieni, segni disegnati, mai macchie --------------------------------------
def near_edge(t):
    return np.minimum(np.minimum(t["u"], 1 - t["u"]) * t["w"], np.minimum(t["v"], 1 - t["v"]) * t["h"])


def scratches(t, seed, many=7, long=.10):
    """Graffi: pochi, lunghi, ognuno al suo posto."""
    rng = np.random.default_rng(seed + int(abs(t["p"][:, 1].mean()) * 1000))
    x, y = t["u"] * t["w"], t["v"] * t["h"]
    out = np.zeros(len(x))
    for _ in range(many):
        a = np.array((rng.uniform(0, t["w"]), rng.uniform(0, t["h"])))
        q = rng.uniform(-.9, .9)
        d = np.array((np.cos(q), np.sin(q)))
        s = (x - a[0]) * d[0] + (y - a[1]) * d[1]
        off = np.abs((x - a[0]) * d[1] - (y - a[1]) * d[0])
        out = np.where((off < .0034) & (s > 0) & (s < rng.uniform(.4, 1) * long), 1, out)
    return out


def paint_steel(big=False):
    def go(t):
        v = .22 + t["lit"] * .62 + (noise(t["p"] * 7, 301) - .5) * .20
        out = shade(t, STEEL, v, 0)
        out = line(STEEL[4], out, scratches(t, 7, 9 if big else 4) > 0, .45)
        e = near_edge(t)
        out = line(STEEL[0], out, (e > .010) & (e < .0155), .55)
        out = line(STEEL[4], out, e < .0062, .75)
        # La ruggine cola dai ribattini, uno per angolo.
        x, y = np.minimum(t["u"], 1 - t["u"]) * t["w"], np.minimum(t["v"], 1 - t["v"]) * t["h"]
        streak = (np.abs(x - .024) < .007) & (t["v"] * t["h"] > .024) & (t["v"] * t["h"] < .070)
        out = line(RUST[2], out, streak, .55)
        out = line(STEEL[0], out, np.hypot(x - .024, y - .024) < .0110)
        return line(STEEL[4], out, np.hypot(x - .024, y - .026) < .0070)
    return go


def paint_rod(t):
    return shade(t, STEEL, .30 + t["lit"] * .70 + (noise(t["p"] * 20, 303) - .5) * .25, 0)


def paint_edge(t):
    return shade(t, STEEL, .62 + t["lit"] * .35, 0)


def paint_dark(t):
    return shade(t, STEEL, .02 + t["lit"] * .12, 0)


def paint_strap(t):
    out = shade(t, LEATHER, .30 + t["lit"] * .62 + (noise(t["p"] * 18, 311) - .5) * .16, 0)
    k = np.mod(t["v"] * t["h"], .034)
    return line(LEATHER[0], out, (np.abs(k - .017) < .0045) & (np.abs(t["u"] - np.round(t["u"] * 2) / 2) < .02), .8)


def paint_brass(t):
    return shade(t, tm.BRASS, .42 + t["lit"] * .60, 0)


def paint_wax(t):
    """Tela cerata: larghe pieghe che cadono dalla spalla, una luce lungo ogni costa."""
    fold = np.sin(np.radians(t["u"] * 243 * 5.2 - 38 * 5.2))
    v = .26 + t["lit"] * .50 + fold * .16 * smooth(.10, .5, t["v"]) + (noise(t["p"] * 4, 321) - .5) * .16
    out = shade(t, WAX, v, 0)
    d = (1 - t["v"]) * t["h"]
    out = line(WAX[0], out, np.abs(d - .030) < .0045, .6)
    out = line(WAX[4], out, (np.abs(d - .021) < .003) & (np.mod(t["u"] * t["w"], .022) < .013), .5)
    # La cucitura sulla spalla.
    return line(WAX[0], out, np.abs(t["u"] - .53) < .004, .6)


def paint_yoke(t):
    out = shade(t, WAX, .34 + t["lit"] * .54, 0)
    d = (1 - t["v"]) * t["h"]
    out = line(WAX[0], out, np.abs(d - .020) < .0040, .7)
    return line(WAX[4], out, (np.abs(d - .012) < .003) & (np.mod(t["u"] * t["w"], .022) < .013), .5)


def paint_wader(t):
    """Gomma e tela: pieghe che si ammucchiano dietro il ginocchio e alla caviglia."""
    y, x = t["p"][:, 1], np.abs(t["p"][:, 0])
    around = t["u"] * .50
    lines = [((a, y0), (a + .10, y0 - .030), 1) for a, y0 in ((.02, .560), (.16, .520), (.30, .555), (.40, .505), (.05, .455), (.24, .440), (.04, .215), (.20, .235), (.34, .205), (.12, .160), (.30, .165))]
    v = .26 + t["lit"] * .54 + (noise(t["p"] * 6, 411) - .5) * .16 + tb.strokes(around, y, lines, .0075)
    out = shade(t, WAX, v, 0)
    fold = y > .630
    out = np.where(fold[:, None] & (t["v"] < .5)[:, None], shade(t, LEATHER, .34 + t["lit"] * .56, 0), out)
    return line(LEATHER[0], out, np.abs(y - .645) < .0045, .6)


def paint_toecap(t):
    out = shade(t, STEEL, .16 + t["lit"] * .34, 0)
    return line(STEEL[3], out, scratches(t, 31, 4, .05) > 0, .5)


def paint_waxin(t):
    return shade(t, tm.LINING, .20 + t["lit"] * .50, 0)


def paint_waxrim(t):
    return shade(t, WAX, .55 + t["lit"] * .3, 0)


def paint_hide(t):
    """Cuoio pesante: rigido, segnato di traverso, scurito all'orlo."""
    v = .24 + t["lit"] * .56 + (noise(t["p"] * (5, 3, 5), 331) - .5) * .20 - .22 * smooth(.72, 1, t["v"])
    out = shade(t, LEATHER, v, 0)
    out = line(LEATHER[4], out, scratches(t, 21, 8, .12) > 0, .40)
    e = np.minimum(t["u"], 1 - t["u"]) * t["w"]
    low = (1 - t["v"]) * t["h"]
    e = np.minimum(e, low)
    out = line(LEATHER[0], out, np.abs(e - .020) < .0045, .7)
    return line(ROPE[2], out, (np.abs(e - .013) < .0032) & (np.mod((t["u"] * t["w"] + t["v"] * t["h"]), .024) < .013), .55)


def paint_hiderim(t):
    return shade(t, LEATHER, .55 + t["lit"] * .35, 0)


def paint_quilt(t):
    """L'imbottitura: canne verticali, gonfie in mezzo e scure nella cucitura."""
    k = t["u"] * 26
    puff = np.abs(np.mod(k, 1) - .5) * 2
    v = .30 + t["lit"] * .52 + (.5 - puff) * .30 + (noise(t["p"] * 5, 341) - .5) * .14
    out = shade(t, QUILT, v, 0)
    out = line(QUILT[0], out, puff > .86, .75)
    d = t["v"] * t["h"]
    yoke = d < .115
    out = np.where(yoke[:, None], shade(t, LEATHER, .30 + t["lit"] * .56, 0), out)
    out = line(LEATHER[0], out, np.abs(d - .115) < .005, .8)
    low = (1 - t["v"]) * t["h"]
    out = np.where((low < .040)[:, None], shade(t, LEATHER, .30 + t["lit"] * .56, 0), out)
    return line(LEATHER[0], out, (np.abs(low - .040) < .004) | (np.minimum(t["u"], 1 - t["u"]) * t["w"] < .012), .8)


def paint_trim(t):
    return shade(t, LEATHER, .32 + t["lit"] * .60, 0)


def paint_pouch(t):
    return shade(t, LEATHER, .24 + t["lit"] * .60 + (noise(t["p"] * 15, 351) - .5) * .16, 0)


def paint_flap(t):
    out = shade(t, LEATHER, .38 + t["lit"] * .58, 0)
    e = np.minimum(t["u"], 1 - t["u"]) * t["w"]
    low = (1 - t["v"]) * t["h"]
    out = line(LEATHER[0], out, (np.abs(e - .009) < .003) | (np.abs(low - .009) < .003), .65)
    return line(tm.BRASS[3], out, np.hypot((t["u"] - .5) * t["w"], low - .022) < .0085)


def paint_vial(t):
    out = shade(t, hexes("0d1512 1d2f28 35564a 5b8573"), .30 + t["lit"] * .70, 0)
    return np.where((t["v"] < .28)[:, None], shade(t, ROPE, .35 + t["lit"] * .5, 0), out)


def paint_thick(t):
    v = .24 + t["lit"] * .60 + (noise(t["p"] * 11, 361) - .5) * .18
    out = shade(t, LEATHER, v, 0)
    d = t["v"] * t["h"]
    out = line(LEATHER[4], out, d < .024, .35)
    crease = np.abs(np.mod(d + np.sin(t["u"] * 12.6) * .006, .055) - .027) < .0034
    return line(LEATHER[0], out, crease & (np.abs(np.mod(t["u"] * 3, 1) - .5) < .30), .7)


def paint_thickhand(t):
    out = shade(t, LEATHER, .26 + t["lit"] * .62, 0)
    if t["name"].startswith("hand"):
        out = line(LEATHER[0], out, (t["v"] > .50) & (np.abs(np.mod(t["p"][:, 2] / .026 + .5, 1) - .5) < .13), .75)
    return out


def paint_rope(scale):
    def go(t):
        twist = np.mod(t["v"] * t["h"] / .020 + t["u"], 1)
        out = shade(t, scale, .34 + t["lit"] * .56, 0)
        return line(scale[0], out, twist < .24, .7)
    return go


def paint_wide(t):
    out = shade(t, LEATHER, .30 + t["lit"] * .60 + (noise(t["p"] * 12, 371) - .5) * .16, 0)
    y = t["p"][:, 1]
    out = line(LEATHER[0], out, np.abs(np.abs(y - .979) - .027) < .0036, .7)
    return line(tm.BRASS[3], out, (np.abs(np.mod(t["u"] * 22, 1) - .5) * t["w"] / 22 < .0062) & (np.abs(y - .979) < .0062) & (np.abs(t["p"][:, 0]) > .07))


def paint_glass(t):
    return GLASS[np.clip(np.round(3.2 - np.abs(t["v"] - .5) * 5), 0, 3).astype(int)]


def paint_lens(t):
    out = shade(t, STEEL, .30 + t["lit"] * .62, 0)
    inner = t["v"] > .80
    shine = np.sin(t["u"] * 2 * np.pi + .9) > .55
    return np.where(inner[:, None], np.where(shine[:, None], np.array((96, 108, 96.)), np.array((22, 30, 28.))), out)


def paint_pack(t):
    v = .28 + t["lit"] * .54 + (noise(t["p"] * 6, 381) - .5) * .18
    out = shade(t, WAX, v, 0)
    x, y = np.abs(t["p"][:, 0]), t["p"][:, 1]
    out = line(WAX[0], out, (np.abs(x - .070) < .0035) & (t["n"][:, 2] < -.4), .6)
    return line(WAX[0], out, np.abs(y - 1.150) < .0045, .6)


def paint_lid(t):
    out = shade(t, LEATHER, .32 + t["lit"] * .56 + (noise(t["p"] * 9, 383) - .5) * .16, 0)
    x = np.abs(t["p"][:, 0])
    out = line(LEATHER[0], out, (np.abs(x - .070) > .013) & (np.abs(x - .070) < .017), .7)
    e = np.minimum(np.minimum(t["u"], 1 - t["u"]) * t["w"], (1 - t["v"]) * t["h"])
    out = line(LEATHER[0], out, np.abs(e - .012) < .0035, .6)
    return line(tm.BRASS[3], out, (np.abs(x - .070) < .014) & (np.abs((1 - t["v"]) * t["h"] - .040) < .011))


def paint_roll2(t):
    """La coperta: righe lungo il rotolo, la chiocciola sui due capi."""
    out = shade(t, RUST, .26 + t["lit"] * .60, 0)
    side = np.abs(t["p"][:, 0]) > .1985
    r = np.hypot(t["p"][:, 1] - 1.03, t["p"][:, 2] + .19)
    out = line(RUST[0], out, side & (np.mod(r / .013 + t["u"], 1) < .3), .7)
    return line(ROPE[3], out, ~side & (np.abs(np.abs(t["p"][:, 0]) - .165) < .006), .45)


def paint_wood(t):
    return shade(t, hexes("120d09 2a1e14 463322 684e34 8a6b49"), .30 + t["lit"] * .55 + (noise(t["p"] * (60, 4, 60), 391) - .5) * .4, 0)


def paint_grip(t):
    out = shade(t, LEATHER, .30 + t["lit"] * .6, 0)
    return line(tm.BRASS[2], out, np.mod(t["v"] * 7 + t["u"], 1) < .25, .7)


def paint_hood2(t):
    p = t["p"]
    v = .26 + t["lit"] * .56 + (noise(p * (7, 5, 7), 401) - .5) * .22
    out = shade(t, WAX, v, 0)
    out = line(WAX[0], out, np.abs(np.abs(p[:, 0]) - .040) < .0036, .65)
    return line(WAX[4], out, (np.abs(np.abs(p[:, 0]) - .047) < .0026) & (np.mod(p[:, 1] + p[:, 2], .020) < .011), .5)


PAINTERS = dict(steel=paint_steel(), steelbig=paint_steel(True), steelrod=paint_rod, edge=paint_edge, dark=paint_dark, strap=paint_strap, brass=paint_brass, wax=paint_wax, waxin=paint_waxin, yoke=paint_yoke, wader=paint_wader, toecap=paint_toecap, waxrim=paint_waxrim,
                hide=paint_hide, hiderim=paint_hiderim, quilt=paint_quilt, trim=paint_trim, pouch=paint_pouch, flap=paint_flap, vial=paint_vial, thick=paint_thick, thickhand=paint_thickhand, rope=paint_rope(ROPE),
                whip=paint_rope(LEATHER), wide=paint_wide, glass=paint_glass, lens=paint_lens, pack=paint_pack, lid=paint_lid, roll2=paint_roll2, wood=paint_wood, grip=paint_grip, hood2=paint_hood2)
