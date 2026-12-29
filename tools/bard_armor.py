"""I finimenti della Bardatura (docs/superpowers/specs/2026-12-28-bardatura-design.md): un'armatura da bestia vuota.

È un modello a sé, con le sue ossa: sta in piedi e si muove anche senza lo spirito (bard_spirit.py), e allora crepe e
occhi sono spenti. Ogni piastra però è modellata ADDOSSO a lui: hug() ne appoggia i punti sulla sua pelle e lascia un po'
d'aria in mezzo, quindi messi insieme combaciano. Ogni piastra è rigida e sta su un osso solo; le lame si coprono come
tegole, e dove una giuntura si apre si vede chi c'è dentro.
"""
import numpy as np

import bard_body as bb
from bard_body import H, HEAD, IRON, LEGS, LINING, NECK, OCHRE, SEAT, V, chain, cloth_paint, curve, paint_iron, paint_leather, paint_wool, plate, tube, unit
from bard_spirit import clay
from model_core import Model
from sculpt_core import many

SKIN = clay(False)
OPS, BLEND = SKIN.done()


def unit_all(v):
    return v / np.maximum(np.linalg.norm(v, axis=1, keepdims=True), 1e-9)


def lay(points, lift):
    """I punti appoggiati sulla pelle e poi staccati di lift, col loro verso."""
    p = np.asarray(points, float)
    # Come Clay.rest, ma anche da lontano: lì many() di suo direbbe solo "lontano".
    on, tips = p.reshape(-1, 3).copy(), np.array([[1, -1, -1], [-1, -1, 1], [-1, 1, -1], [1, 1, 1.]])
    d = lambda q: many(q, OPS, BLEND, 0, 2, 1.0, 9.0)[0]
    way = lambda q, e: unit_all(sum(k * d(q + e * k)[:, None] for k in tips))
    for _ in range(16):
        on = on - way(on, .006) * d(on)[:, None] * .8
    n = way(on, .014)
    return (on + n * np.broadcast_to(lift, p.shape[:2]).reshape(-1)[:, None]).reshape(p.shape), n.reshape(p.shape)


def hug(m, name, bone, points, lift=.014, thick=.016, ridge=0.0, **more):
    """Una piastra sulla pelle dello spirito. points[riga][colonna], a occhio, da fuori; lift = quanta aria, anche una per
    riga (così le lame si coprono); ridge = quanto si alza la costa in mezzo."""
    p = np.array(points, float)
    lift = np.array(lift, float)
    if lift.ndim == 1:
        lift = lift[:, None]
    inn, n = lay(p, lift)
    # Una piastra è a piani dritti e la pelle è tonda: dove il piano ci entrerebbe, i suoi angoli si alzano.
    for _ in range(6):
        short = np.zeros(inn.shape[:2])
        for (r0, c0), (r1, c1) in (((0, 0), (1, 1)), ((1, 0), (0, 1)), ((0, 0), (0, 1)), ((0, 0), (1, 0))):
            rows, cols = inn.shape[0] - max(r0, r1), inn.shape[1] - max(c0, c1)
            a, b = np.s_[r0:r0 + rows, c0:c0 + cols], np.s_[r1:r1 + rows, c1:c1 + cols]
            for k in (.3, .5, .7):
                q = inn[a] * (1 - k) + inn[b] * k
                need = np.maximum(.004 - many(q.reshape(-1, 3), OPS, BLEND, 0, 2, 1.0, 9.0)[0].reshape(q.shape[:2]), 0)
                short[a], short[b] = np.maximum(short[a], need), np.maximum(short[b], need)
        if short.max() <= 0:
            break
        inn = inn + n * short[:, :, None]
    cols = p.shape[1]
    peak = np.maximum(1 - np.abs(np.linspace(-1, 1, cols)) * (cols - 1) / 2, 0)[None, :, None]
    out = inn + n * (thick + ridge * peak)
    plate(m, name, out, inn + n * ridge * peak * .6, bone, **more)


def around(a, b, stops, angles, front=(0, 0, 1), far=.085):
    """Punti attorno a una strada dritta da a a b: stops = a che punto, angles = gradi contati da front (positivi = verso +x)."""
    a, b = V(*a), V(*b)
    d = unit(b - a)
    f = unit(V(*front) - d * (V(*front) @ d))
    s = np.cross(d, f)
    s = s if s[0] > 0 else -s
    return np.array([[a + (b - a) * t + (f * np.cos(q) + s * np.sin(q)) * far for q in np.radians(angles)] for t in stops])


def flip(points, s):
    return np.array(points) * (s, 1, 1)


def strap(m, bone, points, wide=.022, paint="leather", lift=.012, sides=3):
    """Una cinghia appoggiata sulla pelle."""
    on, n = lay(np.array(points, float)[None], lift)
    across = unit(np.cross(n[0][len(n[0]) // 2], on[0][-1] - on[0][0]))
    tube(m, "strap", on[0], wide, bone, sides, .34, across, paint, hard=True)


# --- I pezzi -------------------------------------------------------------------------------------
def neck(m):
    """Collo: cinque lame staccate, e in mezzo si vede la luce. La gola resta aperta, la chiudono le cinghie."""
    road = curve([(0, 1.44, .46)] + NECK[1:3] + [(0, 1.90, 1.13)], 11)
    for k in range(5):
        # L'ultima è più corta: lì cominciano le orecchie.
        long = .70 if k < 4 else .05
        a, b = road[2 * k], road[2 * k + 1] * (1 - long) + road[2 * k + 2] * long
        d = unit(b - a)
        up = np.cross(d, V(1, 0, 0))
        up = up if up[1] > 0 else -up
        bone = "neck%d" % (0, 0, 1, 1, 2)[k]
        wide = (118, 112, 108, 104, 100)[k]
        turn = np.linspace(-wide, wide, 7)
        points = around(a, b, (0, .5, 1), turn, up, .26)
        # L'orlo di dietro scende a punta sui lati.
        points[0] -= np.abs(np.linspace(-1, 1, 7))[:, None] ** 2 * d * .05
        hug(m, "crinet", bone, points, (.048, .038, .032), .017, .026)
        if k in (0, 2, 4):
            strap(m, bone, around(a, b, (.45,), np.linspace(wide - 8, 360 - wide + 8, 6), up, .26)[0], .024)


def front(m):
    """Petto: la piastra grande con la costa, e sotto tre linguette."""
    rows = []
    for y, w in ((1.37, .13), (1.27, .19), (1.15, .18), (1.05, .09)):
        rows.append([(x * w, y - .03 * x * x, .80 - .30 * abs(x) ** 2) for x in np.linspace(-1, 1, 7)])
    hug(m, "peytral", "chest", rows, (.060, .060, .050, .046), .020, .034)
    for x in (-1, 0, 1):
        rows = [[(x * .085 + q * .036, y, .66 - .10 * abs(x)) for q in (-1, 0, 1)] for y in (1.09, 1.02)]
        on, n = lay(rows, .026)
        low = [on[1] + (0, -.075, -.012), np.repeat(on[1][1:2] + (0, -.125, -.030), 3, 0) + np.array([(-.010, 0, 0), (0, 0, 0), (.010, 0, 0)])]
        out = np.concatenate([on, low])
        plate(m, "tasset", out + (0, 0, .012), out, "chest")
    # Garrese: davanti alla sella.
    rows = [[(np.sin(q) * .30, 1.34 + np.cos(q) * .40, z) for q in np.radians(np.linspace(-68, 68, 5))] for z in (.20, .32, .46)]
    hug(m, "withers", "chest", rows, (.034, .030, .026), .018, .040)


def shoulders(m, s, side):
    """Spalla: tre lame che scendono, la prima grande e tonda."""
    a, b = V(.15, 1.56, .30), V(.20, .98, .40)
    for name, rows, wide, lift in (("shoulder", (.02, .20, .42), 86, (.026, .034, .050)), ("shoulder", (.47, .58, .70), 76, (.022, .028, .038)), ("lame", (.75, .84, .95), 68, (.018, .022, .030))):
        p = around(a, b, rows, np.linspace(-wide, wide, 5), (1, 0, .30), .24)
        # L'orlo di sotto fa la punta.
        p[2] -= (1 - np.abs(np.linspace(-1, 1, 5)))[:, None] * V(0, .045, 0)
        hug(m, name, "F%sa" % side, flip(p, s), lift, .019, .020)


def limbs(m, s, side):
    for leg in ("F", "B"):
        fore = leg == "F"
        a, b, c, h = (V(*q) for q in LEGS[leg + "L"])
        name = leg + side
        # Avambraccio, o gamba: davanti e di fuori; dietro due cinghie.
        turn = np.linspace(-62, 118, 6) if fore else np.linspace(-40, 135, 6)
        hug(m, "guard", name + "b", flip(around(b, c, (.12, .42, .74) if fore else (.16, .48, .74), turn), s), (.022, .015, .020), .015)
        for t in (.26, .60):
            strap(m, name + "b", flip(around(b, c, (t,), np.linspace(turn[-1] - 12, turn[0] + 372, 4))[0], s), .017, lift=.014)
        # Ginocchio, e la punta del garretto: una coppa con l'ala di fuori.
        if fore:
            p = around(c + (0, .085, -.01), c - (0, .085, .0), (0, .5, 1), np.linspace(-75, 105, 5))
            p[1, -1] += V(.03, 0, -.02)
            hug(m, "knee", name + "c", flip(p, s), (.022, .030, .020), .016, .022)
        else:
            p = around(c + (0, .100, .02), c - (0, .090, -.01), (0, .5, 1), np.linspace(-80, 80, 5), (0, .2, -1))
            hug(m, "knee", name + "c", flip(p, s), (.018, .026, .018), .016, .024)
            # La grassella.
            hug(m, "knee", name + "b", flip(around(b + (0, .11, .02), b - (0, .10, .0), (0, .5, 1), np.linspace(-60, 80, 5), (.45, .1, 1)), s), (.022, .030, .022), .017, .022)
        # Stinco: chiuso quasi tutto attorno, con la fessura dietro.
        hug(m, "greave", name + "c", flip(around(c, h, (.24, .55, .90), np.linspace(-158, 158, 8)), s), (.017, .013, .019), .013)
        hoof(m, name, V(h[0] * s, h[1], h[2]), fore)


def hoof(m, name, h, fore):
    """Lo zoccolo di ferro: un collare, la campana, la suola larga."""
    k = 1.0 if fore else .90
    c = V(h[0], 0, h[2] + (.085 if fore else .080))
    rows = []
    for y, w, l, z in ((.172, .066, .070, -.050), (.150, .078, .080, -.044), (.112, .076, .082, -.022), (.040, .106 * k, .124 * k, .008), (.026, .116 * k, .134 * k, .008), (.0, .112 * k, .130 * k, .008)):
        rows.append([c + V(np.sin(q) * w, y, z + np.cos(q) * l) for q in 2 * np.pi * (np.arange(7) + .5) / 7])
    m.sheet("hoof", rows + [[c + (0, 0, .01)] * 7], lambda r, q: {name + "h": 1.0}, closed=True, paint="iron", hard=True, density=1.1)


def back(m):
    """Groppa: tre lame come tegole, e di fianco la coscia in due pezzi."""
    for k, (z0, z1, wide) in enumerate(((-1.02, -.86, 66), (-.82, -.66, 70), (-.62, -.46, 66))):
        rows = [[(np.sin(q) * .34, 1.32 + np.cos(q) * .36, z) for q in np.radians(np.linspace(-wide, wide, 7))] for z in (z0, (z0 + z1) / 2, z1)]
        for i in range(7):
            rows[0][i] = tuple(V(*rows[0][i]) - (0, 0, .045 * (1 - abs(i - 3) / 3)))
        hug(m, "croup", "hips", rows, (.036, .024, .014), .018, .022)
    for s, side in ((1, "L"), (-1, "R")):
        a, b = V(.13, 1.52, -.76), V(.22, .92, -.68)
        for rows, wide, lift in (((.08, .28, .50), 78, (.030, .036, .050)), ((.57, .70, .84), 68, (.024, .028, .040))):
            p = around(a, b, rows, np.linspace(-wide, wide, 5), (1, 0, -.18), .30)
            p[2] -= (1 - np.abs(np.linspace(-1, 1, 5)))[:, None] * V(0, .045, 0)
            hug(m, "haunch", "B%sa" % side, flip(p, s), lift, .019, .022)


def flanks(m):
    """Fianchi: tre costole di ferro per parte, larghe in alto e a punta; in mezzo si vede la luce."""
    for s in (1, -1):
        for z, low, bone in ((-.42, 1.13, "spine"), (-.245, 1.06, "spine"), (-.07, 1.02, "chest")):
            rows = [[(.34, y, z + lean + q * w) for q in (-1, 0, 1)] for y, w, lean in ((1.36, .062, .02), (1.22, .060, .0), (1.09, .046, -.025))]
            rows.append([(.24, low - .02, z - .05 + q * .012) for q in (-1, 0, 1)])
            hug(m, "rib", bone, flip(rows, s), (.012, .016, .018, .024), .016, .014)
    ring = [(np.sin(q) * .32, 1.28 - np.cos(q) * .40, .085) for q in np.radians(np.linspace(-108, 108, 9))]
    strap(m, "chest", ring, .030, lift=.016)


def helmet(m):
    """Testiera: canna e fronte, sopracciglia, guance, orecchie, e le cinghie che la tengono."""
    stops = (H(0, 2.105, 1.085), H(0, 2.085, 1.19), H(0, 2.045, 1.285), H(0, 1.965, 1.385), H(0, 1.885, 1.475), H(0, 1.835, 1.545))
    rows = []
    for k, (c, wide) in enumerate(zip(stops, (92, 112, 116, 112, 104, 92))):
        d = unit(stops[min(k + 1, 5)] - stops[max(k - 1, 0)])
        up = unit(V(0, 1, 0) - d * d[1])
        rows.append([c + (up * np.cos(q) + V(1, 0, 0) * np.sin(q)) * .20 for q in np.radians(np.linspace(-wide, wide, 9))])
    # Quasi liscia sugli occhi: quelli sono disegnati, e dietro ci sono i suoi.
    hug(m, "helm", "head", rows, (.024, .022, .026, .020, .016, .020), .013, .026, paint="helm", density=2.3)
    for s, side in ((1, "L"), (-1, "R")):
        # Il sopracciglio: una visiera corta sopra l'occhio.
        p = np.array([H(*q) for q in ((.030, 2.160, 1.235), (.085, 2.125, 1.275), (.095, 2.070, 1.355), (.066, 2.020, 1.410))])
        on, n = lay(p[None], .030)
        edge = on[0] + n[0] * .020 + np.array([(0, .0, .006), (.004, -.012, .006), (.006, -.016, .004), (.002, -.006, .002)])
        face = np.stack([on[0] + (0, .012, -.022), edge]) * (s, 1, 1)
        plate(m, "brow", face + (0, .010, 0), face, "head", density=1.8)
        # La guancia, col perno.
        rows = [[H(.16, y + q * .03, z + q * w) for q in (-1, 0, 1)] for y, z, w in ((2.055, 1.155, .034), (1.985, 1.190, .062), (1.925, 1.220, .048), (1.885, 1.260, .010))]
        hug(m, "cheek", "head", flip(rows, s), (.022, .026, .024, .018), .012, .010, density=1.8)
        # L'orecchio: una foglia di ferro dietro e di fuori.
        p = around(H(.054, 2.165, 1.070), H(.060, 2.350, 1.062), (0, .45, 1), np.linspace(-20, 175, 4), (1, 0, .2), .10)
        p[2] = H(.064, 2.405, 1.050)
        inn, n = lay(p[:2], .022)
        inn = np.concatenate([inn, [p[2] + np.array([(.004, 0, .004), (.006, 0, 0), (.002, 0, -.006), (-.004, 0, -.004)])]])
        out = inn + np.concatenate([n, n[1:]]) * .011
        plate(m, "ear", flip(out, s), flip(inn, s), "ear" + side, density=1.6)
    for at, d in ((H(0, 1.905, 1.440), V(0, -.62, .78)), (H(0, 2.015, 1.150), V(0, .10, 1))):
        up = unit(V(0, 1, 0) - unit(d) * unit(d)[1])
        strap(m, "head", [at + (up * np.cos(q) + V(1, 0, 0) * np.sin(q)) * .20 for q in np.radians(np.linspace(96, 264, 6))], .020, lift=.012)


def tack(m):
    x, y, z = SEAT
    # Coperta logora, appoggiata sulla schiena; sui fianchi pende e finisce a brandelli.
    rows = []
    for k, zz in enumerate(np.linspace(-.34, .27, 8)):
        drop = (.06, .13, .05, .15, .07, .14, .05, .10)[k]
        top, _n = lay([[(np.sin(q) * .34, 1.32 + np.cos(q) * .34, z + zz) for q in np.radians((0, 34, 64, 88))]], .013)
        row = list(top[0]) + [top[0][-1] + V(.006, -drop, .02 * (-1) ** k)]
        rows.append([p * (-1, 1, 1) for p in row[:0:-1]] + row)
    who = lambda r, c: {"spine": 1.0} if r < 5 else {"spine": .5, "chest": .5}
    m.sheet("blanket", rows, who, paint="wool", settled=True)
    m.sheet("blanket_in", np.array(rows) - (0, .006, 0), who, flip=True, paint="lining", density=.5, settled=True)
    # La sella: bassa in mezzo, il pomo davanti, la paletta alta dietro col bordo di ferro.
    rows = []
    for zz, wide, up in ((-.300, 34, .125), (-.262, 48, .100), (-.205, 57, .034), (-.10, 57, .006), (.04, 53, .004), (.140, 44, .034), (.190, 26, .085), (.218, 12, .092)):
        turn = np.radians(np.linspace(-wide, wide, 7))
        on, _n = lay([[(np.sin(q) * .34, 1.30 + np.cos(q) * .36, z + zz) for q in turn]], .054)
        rows.append(on[0] + np.stack([turn * 0, up * np.maximum(np.cos(turn * 1.3), 0), turn * 0], 1))
    out = np.array(rows)
    plate(m, "saddle", out, out - (0, .028, 0), "saddle", "leather", 1.3, "leather")
    tube(m, "cantle", out[0] + (0, .004, -.006), .015, "saddle", 5, paint="iron")
    for s in (1, -1):
        # Il quartiere: cuoio che scende sotto la gamba.
        face, _n = lay(flip([[(.34, yy, z + zz + q * w) for q in (-1, 0, 1)] for yy, zz, w in ((1.46, -.02, .150), (1.32, .00, .145), (1.17, .03, .095))], s), .028)
        plate(m, "skirt", face + V(s * .010, 0, 0), face, "spine", "leather", 1.0, "leather")
        # L'anello del morso, e le redini fino alla mano del domatore.
        ring, _n = lay([[(s * .16, *H(0, 1.880, 1.465)[1:])]], .034)
        q = ring[0, 0]
        tube(m, "ring", [q + V(0, np.sin(k), np.cos(k)) * .030 for k in np.linspace(0, 2 * np.pi, 7)], .009, "head", 3, 1.0, (1, 0, 0), paint="iron", hard=True)
        path = curve([q + V(s * .004, 0, -.020), (s * .235, 1.73, 1.12), (s * .275, 1.74, .76), (s * .16, 1.77, .46), V(.05, y + .115, z + .36)], 9)
        tube(m, "rein", path, .012, chain((.02, "head"), (.16, "head"), (.36, "neck2"), (.50, "neck1"), (.66, "neck0"), (.84, "chest"), (1, "saddle")), 4, 1.0, (0, 1, 0), paint="ochre")
    # Lo straccio ocra, annodato alla base del collo: è di chi porta la sciarpa ocra.
    a, b = V(0, 1.44, .52), V(0, 1.62, .72)
    d = unit(b - a)
    on, _n = lay(around(a, b, (.35,), np.linspace(20, 380, 14), np.cross(d, V(-1, 0, 0)), .34), .058)
    tube(m, "rag", on[0], .040, "neck0", 5, .75, tuple(d), "ochre")
    knot = on[0][3]
    tube(m, "rag", curve([knot, knot + (.065, -.10, -.04), knot + (.085, -.29, -.09), knot + (.055, -.46, -.12)], 5), [.032, .062, .074, .058, .012], chain((0, "neck0"), (1, "chest")), 4, .22, (0, .1, 1), "ochre")


def build(density=118.0, atlas=1024):
    m = Model(bb.bones(), density, atlas)
    m.reach = 1.9
    neck(m)
    front(m)
    back(m)
    flanks(m)
    for s, side in ((1, "L"), (-1, "R")):
        shoulders(m, s, side)
        limbs(m, s, side)
    helmet(m)
    tack(m)
    m.finish()
    return m


# --- Il tessuto ----------------------------------------------------------------------------------
def paint_helm(t):
    col = paint_iron(t)
    p = (t["p"] - V(*NECK[3])) / HEAD + bb.DRAWN
    x = np.abs(p[:, 0])
    line = ((np.abs(x - .024) < .004) & (p[:, 2] > 1.16) & (p[:, 2] < 1.56))
    col = np.where(line[:, None], col * .45, col)
    along, over = bb.eye_place(t["p"])
    hole = (np.abs(along) / .070) ** 1.4 + (np.abs(over) / .032) ** 1.4
    return np.where(((x > .045) & (hole < 1.6))[:, None], IRON[0], col)


PAINTERS = dict(iron=paint_iron, helm=paint_helm, leather=paint_leather, wool=paint_wool, rim=cloth_paint(IRON, .16, 14, (16, 16, 16), .2),
                lining=cloth_paint(LINING, -.10, 15, (14, 14, 14), .2), ochre=cloth_paint(OCHRE, .06, 16, (16, 34, 16), .34))


def bites(m):
    """Quanto una piastra entra nella pelle dello spirito, da fermi: (nome, quanto) dei casi peggiori."""
    out = {}
    q = m.pos[m.tris]
    for w in ((.34, .33, .33), (.5, .5, 0), (0, .5, .5), (.5, 0, .5)):
        p = np.einsum("j,ijk->ik", V(*w), q)
        d = many(p, OPS, BLEND, 0, 2)[0]
        for k, x in zip(m.part_of[m.tris[:, 0]], d):
            name = m.parts[k]["name"]
            out[name] = min(out.get(name, 9), x)
    return sorted(((round(float(x), 4), n) for n, x in out.items() if x < 0))
