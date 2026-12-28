"""La Bardatura, la bestia da sella (docs/superpowers/specs/2026-12-28-bardatura-design.md): ossa, forme e
tessuto. La usa tools/bard_model.py.

Finimenti vuoti: ogni pezzo di ferro è rigido e sta su un osso solo. Dentro c'è la luce del mostro
("soul"): un corpo magro che si vede fra una piastra e l'altra. La luce non ha un colore: nel tessuto c'è
quanto è chiara (rosso), dove si trova lungo la corrente (verde) e un po' di caso (blu); il colore lo mette
lo shader con la scala dell'elemento. Alfa: LIT prende luce, GLOW è luce, VEIL è luce che in punta si
sfalda, EYES sono gli occhi della testiera.

Guarda verso +Z, la sua sinistra è +X, il terreno è a 0. La posa di riposo è in piedi, ferma.
"""
import numpy as np

from model_core import Model, axis_rot, hexes, noise, ramp, smooth

LIT, VEIL, GLOW, EYES = 255, 176, 128, 64

IRON = hexes("07080a 111418 1e2227 31363c 4b5259 727b84 a3adb4")
LINING = hexes("050506 0a0b0d 121417 1c1f23")
LEATHER = hexes("090504 180e09 2a1b11 41291a 5c3d28 7d5a3e")
WOOL = hexes("08090b 121418 1d2025 2b2f36 3d424a")
OCHRE = hexes("1c1006 3d260e 68441b 98702c c0923f")
BONE = hexes("241c17 4c3f34 7d6d5a aa987e")

V = lambda *a: np.array(a, float)
unit = lambda v: v / max(np.linalg.norm(v), 1e-9)

# --- Le ossa -------------------------------------------------------------------------------------
SEAT = V(0, 1.60, -.08)      # dove si siede il domatore
LEGS = dict(FL=[(.18, 1.36, .44), (.21, 1.00, .30), (.20, .57, .42), (.20, .17, .37)],
            BL=[(.16, 1.38, -.74), (.23, 1.00, -.54), (.21, .57, -.96), (.21, .17, -.86)])
NECK = [(0, 1.50, .54), (0, 1.66, .78), (0, 1.78, .96), (0, 1.88, 1.12)]
HEAD = 1.30                  # quanto è grande la testa rispetto a come è disegnata qui sotto
DRAWN = V(0, 2.08, 1.12)     # dove sta la sua giuntura nel disegno
TAIL = [(0, 1.44, -1.02), (0, 1.40, -1.26), (0, 1.34, -1.50), (0, 1.26, -1.74), (0, 1.18, -1.98)]


def H(x, y, z):
    """Un punto della testa: dal disegno al suo posto."""
    return V(*NECK[3]) + (V(x, y, z) - DRAWN) * HEAD


def bones():
    out = [("root", None, (0, 0, 0)), ("hips", "root", (0, 1.38, -.70)), ("spine", "hips", (0, 1.42, -.30)), ("chest", "spine", (0, 1.40, .16)),
           ("saddle", "spine", SEAT)]
    for k, p in enumerate(NECK[:3]):
        out.append(("neck%d" % k, "neck%d" % (k - 1) if k else "chest", p))
    out += [("head", "neck2", NECK[3]), ("earL", "head", H(.07, 2.19, 1.08)), ("earR", "head", H(-.07, 2.19, 1.08))]
    for leg, spots in LEGS.items():
        for side in "LR":
            s = 1 if side == "L" else -1
            name = leg[0] + side
            for k, p in enumerate(spots):
                out.append((name + "abch"[k], name + "abch"[k - 1] if k else ("chest" if leg[0] == "F" else "hips"), (p[0] * s, p[1], p[2])))
    # Le ossa del segno: crescono con lo stadio, e in movimento ondeggiano.
    out += [("crown", "head", H(0, 2.18, 1.08)), ("brow", "head", H(0, 2.05, 1.33)),
            ("mane0", "neck2", (0, 1.94, .92)), ("mane1", "neck1", (0, 1.86, .74)), ("mane2", "neck0", (0, 1.77, .54)),
            ("back", "hips", (0, 1.60, -.72)), ("sideL", "spine", (.24, 1.50, -.40)), ("sideR", "spine", (-.24, 1.50, -.40))]
    out += [("tail%d" % k, "tail%d" % (k - 1) if k else "hips", p) for k, p in enumerate(TAIL)]
    return out


SIGN_BONES = ["crown", "brow", "mane0", "mane1", "mane2", "back", "sideL", "sideR"] + ["tail%d" % k for k in range(len(TAIL))]


# --- Gli attrezzi --------------------------------------------------------------------------------
def curve(keys, count):
    """Una strada morbida che passa da questi punti (di qualunque dimensione)."""
    k = [np.array(x, float) for x in keys]
    k = [2 * k[0] - k[1]] + k + [2 * k[-1] - k[-2]]
    out = []
    for s in np.linspace(0, len(k) - 3 - 1e-6, count):
        i = int(s)
        f = s - i
        a, b, c, d = k[i:i + 4]
        out.append(0.5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f * f + (3 * b - a - 3 * c + d) * f ** 3))
    return np.array(out)


def chain(*stops):
    """Pesi lungo una strada: stops = (a che punto da 0 a 1, osso); fra uno e l'altro si passa piano."""
    at = [q[0] for q in stops]

    def of(s):
        if s <= at[0]:
            return {stops[0][1]: 1.0}
        for k in range(len(stops) - 1):
            if s <= at[k + 1]:
                f = float(smooth(0, 1, (s - at[k]) / (at[k + 1] - at[k])))
                a, b = stops[k][1], stops[k + 1][1]
                return {a: 1.0} if a == b else {a: 1 - f, b: f}
        return {stops[-1][1]: 1.0}
    return of


def tube(m, name, path, radii, weights, sides=6, flat=1.0, across=(1, 0, 0), paint=None, density=1.0, hard=False):
    """Un tubo lungo path. across = da che parte è largo, flat = quanto è sottile nell'altra. weights: un osso, o una
    funzione da 0 (inizio) a 1 (fine)."""
    path = np.array(path, float)
    radii = np.broadcast_to(np.array(radii, float), len(path))
    steps = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))])
    steps = steps / steps[-1]
    rows = []
    for p, d, r in zip(path, np.gradient(path, axis=0), radii):
        d = unit(d)
        s = V(*across)
        s = unit(s - d * (s @ d))
        o = np.cross(d, s)
        rows.append([p + (s * np.cos(a) + o * np.sin(a) * flat) * max(r, .002) for a in 2 * np.pi * (np.arange(sides) + .5) / sides])
    who = (lambda r, c: {weights: 1.0}) if isinstance(weights, str) else (lambda r, c: weights(steps[r]))
    m.sheet(name, rows, who, closed=True, paint=paint or name, density=density, hard=hard)


def plate(m, name, out, inn, bone, paint="iron", density=1.35, lining="lining"):
    """Una piastra col suo spessore: out e inn sono le due facce, l'orlo le unisce. Un osso solo. Il verso delle
    facce lo trova da sé."""
    out, inn = np.asarray(out, float), np.asarray(inn, float)
    rows, cols = out.shape[:2]
    who = lambda r, c: {bone: 1.0}
    n = np.zeros(3)
    for r in range(rows - 1):
        for c in range(cols - 1):
            f = np.cross(out[r + 1, c] - out[r, c], out[r, c + 1] - out[r, c]) + np.cross(out[r + 1, c + 1] - out[r + 1, c], out[r, c + 1] - out[r + 1, c + 1])
            n[0] += f @ ((out - inn)[r, c] + (out - inn)[r + 1, c + 1])
    flip = n[0] < 0
    m.sheet(name, out, who, False, flip, density=density, paint=paint, hard=True)
    m.sheet(name + "_in", inn, who, False, not flip, density=.45, paint=lining, hard=True)
    ring = [(r, 0) for r in range(rows)] + [(rows - 1, c) for c in range(1, cols)] + [(r, cols - 1) for r in range(rows - 2, -1, -1)] + [(0, c) for c in range(cols - 2, -1, -1)]
    m.sheet(name + "_rim", [[out[q] for q in ring], [inn[q] for q in ring]], who, False, flip, density=.9, paint="rim", hard=True)


def shell(m, name, rings, bone, half, n=5, thick=.022, ridge=0.0, **more):
    """Una lama curva attorno a una strada. rings = (centro, verso del mezzo, di lato, largo, alto); half = gradi da una parte e
    dall'altra (uno per anello, o uno solo); ridge = quanto si alza la costa in mezzo."""
    half = np.broadcast_to(half, len(rings))
    faces = []
    for less in (0, thick):
        rows = []
        for (c, up, side, w, h), arc in zip(rings, half):
            c, up, side = V(*c), unit(V(*up)), unit(V(*side))
            rows.append([c + side * np.sin(a) * (w - less) + up * np.cos(a) * (h - less + (ridge if abs(a) < .01 else 0)) for a in np.radians(np.linspace(-arc, arc, n))])
        faces.append(rows)
    plate(m, name, faces[0], faces[1], bone, **more)


def shield(m, name, at, out, up, rows, bone, n=5, thick=.022, ridge=0.0, **more):
    """Una piastra che guarda verso out. rows = (quota lungo up, mezza larghezza, quanto sporge, quanto piega ai lati)."""
    at, out = V(*at), unit(V(*out))
    up = unit(V(*up) - out * (V(*up) @ out))
    side = np.cross(up, out)
    faces = []
    for less in (0, thick):
        faces.append([[at + up * h + side * x * w + out * (o - bend * x * x + (ridge if abs(x) < .01 else 0) - less) for x in np.linspace(-1, 1, n)] for h, w, o, bend in rows])
    plate(m, name, faces[0], faces[1], bone, **more)


# --- La Bardatura --------------------------------------------------------------------------------
# Dentro: (z, y, largo, su, giù, osso). Dalla coda al petto, poi su per il collo.
SOUL = [(-1.04, 1.42, .070, .06, .07), (-.86, 1.40, .150, .13, .17), (-.60, 1.40, .165, .13, .20), (-.30, 1.40, .135, .10, .19), (.00, 1.38, .160, .11, .27),
        (.28, 1.36, .215, .15, .36), (.50, 1.42, .205, .18, .33), (.68, 1.56, .155, .16, .22), (.84, 1.68, .130, .13, .16), (1.00, 1.79, .115, .11, .13), (1.14, 1.87, .110, .09, .11)]


def soul(m):
    keys = curve(SOUL, 16)
    mid = np.stack([np.zeros(len(keys)), keys[:, 1], keys[:, 0]], 1)
    rows = []
    for p, d, (_z, _y, w, hu, hd) in zip(mid, np.gradient(mid, axis=0), keys):
        up = np.cross(unit(d), V(1, 0, 0))
        up = up if up[1] > 0 or up[2] < 0 and abs(up[1]) < .3 else -up
        rows.append([p + V(np.sin(a) * w, 0, 0) + up * np.cos(a) * (hu if np.cos(a) > 0 else hd) for a in 2 * np.pi * np.arange(8) / 8])
    rows = [[mid[0]] * 8] + rows + [[mid[-1]] * 8]
    way = chain((.0, "hips"), (.20, "hips"), (.36, "spine"), (.46, "spine"), (.58, "chest"), (.70, "chest"), (.78, "neck0"), (.88, "neck1"), (.95, "neck2"), (1.0, "head"))
    m.sheet("soul", rows, lambda r, c: way(r / (len(rows) - 1)), closed=True)
    # Il fiato nella testiera: finisce in punta, prima del naso.
    tube(m, "soul", curve([H(0, 2.06, 1.08), H(0, 2.02, 1.24), H(0, 1.90, 1.38), H(0, 1.80, 1.48)], 6), np.array([.075, .095, .078, .052, .036, .004]) * HEAD, "head", 7, .9)


def legs(m):
    for leg, spots in LEGS.items():
        for side in "LR":
            s = 1 if side == "L" else -1
            j = [V(p[0] * s, p[1], p[2]) for p in spots]
            name, front = leg[0] + side, leg[0] == "F"
            foot = V(j[3][0], .055, j[3][2] + .085)
            path = curve(j + [foot], 11)
            thick = np.interp(np.linspace(0, 1, 11), np.linspace(0, 1, 5), [.10, .092, .060, .048, .042] if front else [.105, .100, .056, .044, .038])
            tube(m, "soul", path, thick, chain((.06, name + "a"), (.22, name + "a"), (.28, name + "b"), (.47, name + "b"), (.53, name + "c"), (.78, name + "c"), (.86, name + "h")), 6)
            # Schinieri: coprono davanti e di fuori; dietro e nei nodi si vede la luce.
            for k, (a, b) in enumerate(((j[0], j[1]), (j[1], j[2]), (j[2], j[3]))):
                if k == 0:
                    continue
                d = unit(b - a)
                # Dietro, sotto il garretto, la lama sta di dietro: è la parte che vede chi gioca.
                z = 1 if front or k == 1 else -1
                face = unit(V(0, 0, z) - V(*d) * d[2] * z)
                big = ((.142, .110, .086), (.106, .078, .076))[k - 1] if front else ((.152, .102, .076), (.096, .068, .066))[k - 1]
                top, low = .02 if k == 1 else .06, .86 if k == 1 else .90
                rings = [(a + (b - a) * f + face * .012, face, (1, 0, 0), w, w * 1.18) for f, w in ((top, big[0] * .92), (.24, big[0]), (.58, big[1]), (low, big[2]))]
                shell(m, "greave", rings, name + "abc"[k], (62, 112, 116, 100), 5, .016, .018)
            # Lo zoccolo: ferro, largo in basso, spaccato davanti.
            f = V(0, 0, 1)
            c = V(j[3][0], 0, j[3][2] + .07)
            rows = [[c + V(np.sin(a) * w, y, z + np.cos(a) * l) for a in 2 * np.pi * (np.arange(6) + .5) / 6] for y, w, l, z in (((.165, .058, .064, -.05), (.125, .080, .090, -.02), (.03, .108, .130, .015), (.0, .102, .122, .015)) if front else ((.150, .052, .058, -.05), (.115, .070, .080, -.02), (.03, .092, .114, .01), (.0, .087, .108, .01)))]
            m.sheet("hoof", rows + [[c + (0, 0, .01)] * 6], lambda r, q: {name + "h": 1.0}, closed=True, paint="iron", hard=True, density=1.2)


def armor(m):
    # Collo: quattro lame, ognuna sopra quella dietro. La gola resta aperta.
    road = curve([(0, 1.48, .48)] + NECK[1:3] + [(0, 1.90, 1.12)], 7)
    for k, (w, h) in enumerate(((.262, .270), (.216, .226), (.182, .194))):
        a, b = road[2 * k], road[min(2 * k + 3, 6)]
        d = unit(b - a)
        up = unit(np.cross(d, V(1, 0, 0)))
        up = up if up[1] > 0 else -up
        low = V(0, -.05, .03) * (1 if k == 0 else .6)
        rings = [(a + low - d * .05, up, (1, 0, 0), w * 1.10, h * 1.10), (a + low + d * .07, up, (1, 0, 0), w, h), (b + low * .6 - d * .02, up, (1, 0, 0), w * .84, h * .86)]
        shell(m, "neck", rings, "neck%d" % k, (96, 112, 104), 5, .022, .040)
    # Petto: una piastra sola, con la costa in mezzo e la punta in basso.
    shield(m, "chest", (0, 1.30, .44), (0, .10, 1), (0, 1, 0), ((.22, .24, .19, .12), (.06, .34, .275, .25), (-.16, .27, .24, .24), (-.40, .07, .13, .03)), "chest", 5, .028, .050)
    for s in (1, -1):
        side = "L" if s > 0 else "R"
        # Spallacci e cosciali: grandi, tondi, col bordo; si muovono con la zampa.
        shield(m, "shoulder", (s * .275, 1.36, .34), (s, .16, .12), (0, 1, -.22), ((.30, .10, -.02, .03), (.13, .225, .060, .09), (-.08, .235, .075, .11), (-.40, .06, .010, .02)), "F%sa" % side, 5, .028, .035)
        shield(m, "haunch", (s * .245, 1.28, -.68), (s, .12, -.05), (0, 1, .20), ((.24, .13, -.02, .05), (.08, .230, .052, .10), (-.12, .205, .060, .10), (-.40, .05, .010, .02)), "B%sa" % side, 5, .026, .030)
        # Costole: ferro grosso, una sì e una no più corta.
        for k, z in enumerate((-.42, -.22, .00)):
            w, h = .205 + .020 * k, .36 + .055 * k
            low = 150 if k % 2 else 162
            path = [V(s * np.sin(a) * w, 1.51 - (1 - np.cos(a)) * h * .5, z + .05 * np.sin(a) + .04 * (1 - np.cos(a))) for a in np.radians(np.linspace(20, low, 6))]
            tube(m, "rib", path, [.034, .040, .040, .036, .028, .010], "spine" if k < 2 else "chest", 4, .55, (0, 0, 1), density=1.1, hard=True, paint="iron")
        # La guancia della testiera: tiene la cinghia.
        shield(m, "cheek", H(s * .105, 1.94, 1.24), (s, -.05, .10), (0, .62, -.55), ((.15, .06, .0, .01), (.02, .105, .016, .02), (-.23, .02, .0, .0)), "head", 3, .016)
        # Orecchie: due foglie di ferro.
        tilt = V(s * .42, .50, -.80)
        shield(m, "ear", H(s * .085, 2.15, 1.06), (s * .35, .60, .70), tilt, ((-.04, .036, .0, .012), (.09, .056, .008, .028), (.30, .004, -.012, .0)), "ear" + side, 3, .010)
    # Groppa: due lame, come tegole.
    for k, (z0, z1, w, h, y) in enumerate(((-1.10, -.76, .235, .185, 1.405), (-.84, -.46, .245, .195, 1.415))):
        rings = [(V(0, y - (.055 if k == 0 else .012), z0), (0, 1, -.30 if k == 0 else -.05), (1, 0, 0), w * (.70 if k == 0 else .97), h * (.80 if k == 0 else 1.0)),
                 (V(0, y, (z0 + z1) / 2), (0, 1, -.06), (1, 0, 0), w, h), (V(0, y + .004, z1), (0, 1, 0), (1, 0, 0), w * .97, h * .98)]
        shell(m, "croup", rings, "hips", (70, 92, 84), 5, .024, .035)
    # Garrese: la piastra davanti alla sella.
    shell(m, "withers", [(V(0, 1.40, .20), (0, 1, 0), (1, 0, 0), .225, .200), (V(0, 1.42, .36), (0, 1, .1), (1, 0, 0), .262, .260), (V(0, 1.44, .54), (0, 1, .25), (1, 0, 0), .255, .290)], "chest", (66, 80, 66), 5, .026, .055)
    # Testiera: una lastra piegata sul muso, vuota sotto. Gli occhi sono disegnati (paint_helm).
    shell(m, "helm", helm_rings(), "head", (92, 108, 104, 98, 88), 7, .016, .030, paint="helm", density=2.6)


def helm_rings(first=0, last=5, more=0.0):
    """La piega della testiera, anello per anello dalla nuca al naso. more = di quanto sta sopra (per una maschera)."""
    road = np.array([H(*q) for q in ((0, 2.17, 1.04), (0, 2.14, 1.19), (0, 2.01, 1.36), (0, 1.86, 1.50), (0, 1.77, 1.585))])
    wide = [(.095, .060), (.128, .085), (.122, .082), (.092, .070), (.076, .052)]
    rings = []
    for p, d, (w, h) in zip(road, np.gradient(road, axis=0), wide):
        up = np.cross(unit(d), V(1, 0, 0))
        up = up if up[1] > 0 or up[2] > 0 else -up
        rings.append((p - up * h * HEAD * .55, up, (1, 0, 0), w * HEAD + more, h * HEAD + more))
    return rings[first:last]


def tack(m):
    x, y, z = SEAT
    # Coperta logora: scende sui fianchi e finisce a brandelli.
    rows = []
    for k, zz in enumerate(np.linspace(-.30, .26, 7)):
        drop = (.07, .13, .06, .15, .08, .13, .05)[k]
        row = []
        for a in np.radians(np.linspace(0, 88, 4)):
            row.append(V(np.sin(a) * .238, 1.40 + np.cos(a) * .170, z + zz))
        row.append(row[-1] + V(.012, -drop, .02 * (-1) ** k))
        rows.append([p * (-1, 1, 1) for p in row[:0:-1]] + row)
    who = lambda r, c: {"spine": 1.0} if r < 5 else {"spine": .5, "chest": .5}
    m.sheet("blanket", rows, who, paint="wool", settled=True)
    m.sheet("blanket_in", np.array(rows) - (0, .008, 0), who, flip=True, paint="lining", density=.5, settled=True)
    # La sella: cuoio, bassa, col pomo davanti e la paletta dietro.
    rows = []
    for zz, w, up in ((-.265, .120, .105), (-.225, .160, .070), (-.12, .165, .012), (.04, .150, .010), (.15, .120, .045), (.20, .055, .125)):
        rows.append([V(np.sin(a) * w * 1.25, 1.40 + np.cos(a) * .185 + up * max(np.cos(a * 1.3), 0), z + zz) for a in np.radians(np.linspace(-66, 66, 7))])
    out = np.array(rows)
    plate(m, "saddle", out, out - (0, .030, 0), "saddle", "leather", 1.3, "leather")
    # Sottopancia.
    tube(m, "strap", [V(np.sin(a) * .222, 1.40 - (1 - np.cos(a)) * .20 + .16 * np.cos(a / 2), z + .02) for a in np.radians(np.linspace(70, 290, 9))], .026, "spine", 4, .3, (0, 0, 1), "leather")
    # Redini: dalla testiera alla mano del domatore.
    hand = V(.05, y + .115, z + .36)
    for s in (1, -1):
        path = curve([H(s * .080, 1.82, 1.46), (s * .235, 1.70, 1.10), (s * .285, 1.72, .74), (s * .16, 1.76, .46), hand], 9)
        tube(m, "rein", path, .013, chain((.02, "head"), (.16, "head"), (.36, "neck2"), (.50, "neck1"), (.66, "neck0"), (.84, "chest"), (1, "saddle")), 4, 1.0, (0, 1, 0), paint="ochre")
    # Lo straccio ocra, annodato alla base del collo: è di chi porta la sciarpa ocra.
    d = unit(V(0, .66, .75))
    up = V(0, .75, -.66)
    ring = [V(0, 1.52, .62) + V(np.sin(a) * .300, 0, 0) + up * np.cos(a) * .315 - up * .04 for a in np.radians(np.linspace(20, 380, 13))]
    tube(m, "rag", ring, .040, "neck0", 5, .75, tuple(d), "ochre")
    tube(m, "rag", curve([ring[2], ring[2] + (.07, -.10, -.06), ring[2] + (.09, -.30, -.12), ring[2] + (.06, -.47, -.16)], 5), [.030, .062, .072, .058, .012], chain((0, "neck0"), (1, "chest")), 4, .22, (0, .1, 1), "ochre")


def build(density=112.0, atlas=1024):
    m = Model(bones(), density, atlas)
    m.reach = 1.9
    for piece in (soul, legs, armor, tack):
        piece(m)
    m.finish()
    return m


# --- Il tessuto ----------------------------------------------------------------------------------
def base_of(t):
    """Quanto è chiaro ogni punto: riparo e luce dall'alto."""
    return -.02 + .56 * t["ao"] ** 1.15 + .17 * t["n"][:, 1] + .05 * t["n"][:, 2]


def edge_of(t):
    """Quanto dista dall'orlo della piastra (unità)."""
    return np.minimum(np.minimum(t["u"], 1 - t["u"]) * t["w"], np.minimum(t["v"], 1 - t["v"]) * t["h"])


def rusty(col, p, much=.50):
    big = .6 * noise(p * 4.2, 3) + .4 * noise(p * 11, 2)
    k = smooth(much, much + .16, big)[:, None]
    return col * (1 - k) + col * V(1.42, .88, .62) * k


def paint_iron(t):
    p, e = t["p"], edge_of(t)
    x = base_of(t) + .10 * (noise(p * 13, 4) - .5) + .05 * (noise(p * 60, 5) - .5)
    x += .26 * (e < .011) - .13 * ((e > .018) & (e < .030)) * (t["w"] > .16)   # orlo consumato, e il solco che lo segue
    x -= .16 * (np.abs(noise(p * 9, 9) - .5) < .014)                          # crepe
    # I chiodi agli angoli delle piastre grandi.
    if t["w"] > .20 and t["h"] > .14:
        a, b = np.minimum(t["u"], 1 - t["u"]) * t["w"], np.minimum(t["v"], 1 - t["v"]) * t["h"]
        d = np.hypot(a - .045, b - .040)
        x += .34 * (d < .011) - .16 * ((d >= .011) & (d < .020))
    return rusty(ramp(IRON, x, t["rows"], t["cols"], .55), p)


EYE = V(.098, 2.035, 1.315)


def eye_place(p):
    """Quanto un punto della testiera è dentro il foro dell'occhio (1 = sull'orlo): una mandorla inclinata verso il naso."""
    q = (p - V(*NECK[3])) / HEAD + DRAWN
    q = np.stack([np.abs(q[:, 0]), q[:, 1], q[:, 2]], 1) - EYE
    along = q @ unit(V(0, -.50, .87))
    over = q @ unit(V(0, .87, .50))
    return along, over


def paint_helm(t):
    col = paint_iron(t)
    p = (t["p"] - V(*NECK[3])) / HEAD + DRAWN
    # Una riga incisa lungo la costa e due sulle guance.
    x = np.abs(p[:, 0])
    line = ((np.abs(x - .030) < .005) & (p[:, 2] > 1.20) & (p[:, 2] < 1.60)) | (np.abs(p[:, 2] - 1.56 + x * .5) < .006)
    col = np.where(line[:, None], col * .45, col)
    along, over = eye_place(t["p"])
    hole = (np.abs(along) / .066) ** 1.4 + (np.abs(over) / .028) ** 1.4
    side = x > .05
    col = np.where((side & (hole < 1.75))[:, None], IRON[0], col)
    return col


def eyes_of(t):
    """Dove la testiera è accesa."""
    along, over = eye_place(t["p"])
    return (np.abs(t["p"][:, 0]) > .05) & ((np.abs(along) / .056) ** 1.2 + (np.abs(over) / .014) ** 1.2 < 1)


# I punti attorno a cui il ferro si è spaccato: le crepe corrono a metà strada fra due vicini, dritte e a spigoli.
SPLITS = np.random.default_rng(12).uniform((-.42, -.05, -1.5), (.42, 2.3, 1.75), (1500, 3))


def cracks_of(t):
    """Le crepe del ferro da cui esce la luce. Dà (dove, quanto è chiara)."""
    p = t["p"]
    gap, luck = np.empty(len(p)), np.empty(len(p))
    for a in range(0, len(p), 4000):
        d = np.sqrt(((p[a:a + 4000, None] - SPLITS[None]) ** 2).sum(axis=2))
        near = np.argpartition(d, 1, axis=1)[:, :2]
        two = np.sort(np.take_along_axis(d, near, 1), axis=1)
        gap[a:a + 4000] = two[:, 1] - two[:, 0]
        near = np.sort(near, axis=1)
        luck[a:a + 4000] = np.modf(np.abs(np.sin(near[:, 0] * 12.9898 + near[:, 1] * 78.233)) * 43758.5453)[0]
    # Larghe in mezzo alla zona rotta, poi si chiudono; un po' più di metà soltanto, se no è una rete.
    wide = .013 * smooth(.48, .74, noise(p * 3.1, 51)) * (luck < .56)
    return (gap < wide) & (edge_of(t) > .006) & (t["name"] != "hoof"), .95 - .45 * gap / np.maximum(wide, 1e-6)


def slits_of(t):
    """Le fessure del fiato sul muso della testiera, tre per parte, come in un elmo."""
    p = (t["p"] - V(*NECK[3])) / HEAD + DRAWN
    x, z = np.abs(p[:, 0]), p[:, 2]
    on = np.zeros(len(p), bool)
    for k in range(3):
        on |= (np.abs(z - (1.445 + .032 * k) - (x - .06) * .5) < .0058) & (x > .036) & (x < .078 - .006 * k)
    return on


def cloth_paint(scale, base, seed, weave, amount=.3):
    def paint(t):
        x = base_of(t) + base + amount * (noise(t["p"] * weave, seed) - .5) + .07 * (noise(t["p"] * 70, seed + 1) - .5)
        return ramp(scale, x, t["rows"], t["cols"], .7)
    return paint


def paint_wool(t):
    col = cloth_paint(WOOL, .06, 6, (30, 12, 30), .22)(t)
    y = t["p"][:, 1]
    band = (np.abs(y - 1.375) < .016) | (np.abs(y - 1.335) < .006)
    trim = ramp(OCHRE, base_of(t) - .08 + .3 * (noise(t["p"] * 24, 7) - .5), t["rows"], t["cols"], .7)
    worn = noise(t["p"] * 15, 8) > .34
    return np.where((band & worn)[:, None], trim, col)


def paint_leather(t):
    col = cloth_paint(LEATHER, .05, 11, (12, 12, 12), .24)(t)
    e = edge_of(t)
    stitch = (np.abs(e - .020) < .005) & ((t["rows"] + t["cols"]) % 4 < 2) & (t["w"] > .2)
    return np.where(stitch[:, None], OCHRE[3] * .8, col)


def paint_soul(t):
    """Non un colore: quanto è chiara, dove sta lungo la corrente, un po' di caso. Scura in mezzo, chiara dove si apre."""
    p = t["p"]
    flow = np.where(t["w"] > .75, (p[:, 2] + 1.1) / 2.6, 1.3 - p[:, 1])   # nel corpo dalla coda alla testa, nelle zampe dall'alto in basso
    veins = 1 - np.abs(noise(p * (9, 9, 4), 21) - .5) * 9
    x = .16 + .22 * t["ao"] + .10 * t["n"][:, 1] + .26 * np.clip(veins, 0, 1) + .10 * (noise(p * 6, 22) - .5)
    return np.stack([np.clip(x, 0, 1) * 255, np.clip(flow, 0, 1) * 255, noise(p * 7, 23) * 255], 1)


PAINTERS = dict(iron=paint_iron,
                helm=paint_helm, soul=paint_soul, leather=paint_leather, wool=paint_wool,
                rim=cloth_paint(IRON, .10, 14, (16, 16, 16), .2), lining=cloth_paint(LINING, -.10, 15, (14, 14, 14), .2), ochre=cloth_paint(OCHRE, .06, 16, (16, 34, 16), .34))
