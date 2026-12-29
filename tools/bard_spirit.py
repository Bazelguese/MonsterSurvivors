"""Lo spirito della Bardatura (docs/superpowers/specs/2026-12-28-bardatura-design.md): una bestia intera fatta di luce.

È un modello a sé: sta in piedi, corre e si guarda anche senza i finimenti (bard_armor.py), che gli sono modellati
addosso. È scolpito con gli attrezzi di sculpt_core.py: una pelle sola, ridotta a pochi piani, e nel tessuto i muscoli,
le costole e le fessure presi dalla scultura fine. Il tessuto non ha colori: vedi bard_body.py. Gli zoccoli in basso si
sfaldano. Niente bocca e niente corna.
"""
import numpy as np

from bard_body import EYES, GLOW, H, HEAD, LEGS, NECK, VEIL, bones
from model_core import Model, noise, smooth
from padrone_shape import corners
from sculpt_core import Clay, V, bake, curve, islands, light, many, mesh, rot, unwrap

TRIS = 1750
SHEET = 512
LOW, HIGH = (-.46, -.02, -1.30), (.46, 2.56, 1.98)


# I solchi da cui esce la luce: costole, e fra un muscolo e l'altro. (Strada, quanto è largo.)
GROOVES = [([(.12, 1.49, z + .03), (.20, 1.37, z - .02), (.205, 1.22, z - .06), (.15, 1.09 + .010 * j, z - .08)], .0135 - .0008 * j) for j, z in enumerate(np.linspace(.22, -.36, 7))] + [
    ([(.08, 1.58, .14), (.18, 1.36, .30), (.23, 1.10, .22)], .010), ([(.10, 1.54, .42), (.18, 1.34, .58), (.13, 1.13, .60)], .010),
    ([(.29, 1.04, .38), (.27, .88, .37), (.245, .68, .41)], .010), ([(.25, .52, .44), (.24, .36, .43), (.24, .22, .40)], .006),
    ([(.09, 1.54, -.50), (.20, 1.34, -.50), (.27, 1.06, -.48)], .011), ([(.14, 1.50, -.88), (.24, 1.24, -.80), (.27, 1.02, -.72), (.27, .82, -.74)], .011),
    ([(.29, 1.02, -.60), (.28, .82, -.76), (.25, .64, -.90)], .009), ([(.25, .52, -.94), (.24, .36, -.92), (.24, .22, -.88)], .006),
    ([(.16, 1.34, .60), (.14, 1.54, .82), (.11, 1.74, 1.01)], .010), ([(.13, 1.60, .46), (.12, 1.74, .74), (.09, 1.90, .97)], .008), ([(.18, 1.44, .52), (.14, 1.62, .78), (.11, 1.80, .99)], .006),
    ([H(.075, 2.02, 1.18), H(.07, 1.94, 1.22), H(.05, 1.90, 1.32)], .008), ([H(.06, 1.985, 1.36), H(.05, 1.92, 1.44), H(.045, 1.87, 1.49)], .007)]


def side(p, s):
    return V(p[0] * s, p[1], p[2])


def clay(fine=True):
    """La scultura. fine = anche quello che si vede solo nel tessuto (costole, solchi fra i muscoli)."""
    c = Clay(["skin", "eye"])
    c.blend = {"eye": .001}
    skin = lambda *a, **k: c.tube("skin", *a, **k)
    # Tronco: cassa profonda, pancia che risale, reni magre.
    c.ball("skin", (0, 1.285, .16), (.205, .295, .38))
    c.ball("skin", (0, 1.31, -.22), (.180, .225, .40), k=.12)
    c.ball("skin", (0, 1.395, -.72), (.180, .150, .30), k=.12)
    skin([(0, 1.43, .20), (0, 1.445, -.10), (0, 1.445, -.45), (0, 1.47, -.72), (0, 1.40, -.98)], [.075, .070, .072, .080, .050], k=.08)
    c.ball("skin", (0, 1.50, .28), (.060, .105, .20), k=.09)
    # Collo: largo alla base, la cresta in alto.
    skin([(0, 1.36, .40), (0, 1.53, .66), (0, 1.70, .90), (0, 1.86, 1.09)], [.235, .185, .140, .115], k=.10, flat=((1, 0, 0), 1.42))
    skin([(0, 1.55, .34), (0, 1.72, .60), (0, 1.88, .84), (0, 1.99, 1.03)], [.050, .055, .050, .045], k=.07)
    # Petto: due muscoli e il solco in mezzo.
    c.ball("skin", (.092, 1.24, .53), (.098, .150, .125), rot(12, 14, 0), k=.05, both=True)
    # Zampe davanti.
    a, b, k, f = (V(*q) for q in LEGS["FL"])
    skin([(.105, 1.52, .26), (.165, 1.32, .44), (.185, 1.18, .50)], [.050, .085, .088], k=.07, both=True)
    skin([(.185, 1.18, .49), (.205, 1.05, .33)], [.095, .088], k=.06, both=True)
    skin([b + (0, .06, .01), b + (.004, -.10, .035), (.203, .74, .39), k + (0, .04, 0)], [.080, .082, .054, .042], k=.04, both=True)
    skin([b + (0, .03, -.05), b + (0, -.05, -.05)], [.040, .030], k=.04, both=True)
    c.ball("skin", k + (0, 0, .006), (.046, .062, .048), k=.03, both=True)
    skin([k, (.20, .40, .405), f + (0, .03, 0)], [.036, .030, .032], k=.03, both=True)
    skin([k + (0, -.05, -.030), f + (0, .03, -.026)], [.016, .018], k=.018, both=True)
    c.ball("skin", f, (.040, .044, .046), k=.025, both=True)
    skin([f, (.20, .10, .43)], [.032, .040], k=.02, both=True)
    skin([(.20, .120, .430), (.20, .050, .450)], [.040, .058], k=.012, both=True)
    # Cosce e zampe dietro.
    a, b, k, f = (V(*q) for q in LEGS["BL"])
    c.ball("skin", (.120, 1.30, -.76), (.105, .235, .215), rot(-14, 0, 0), k=.09, both=True)
    skin([(.135, 1.38, -.70), (.190, 1.16, -.62), b + (-.010, .02, -.02)], [.110, .112, .082], k=.07, both=True)
    skin([(.130, 1.30, -.93), (.185, 1.06, -.88), (.205, .86, -.80)], [.085, .066, .036], k=.07, both=True)
    skin([b + (-.006, .02, -.01), (.225, .84, -.68), k + (0, .08, .05)], [.080, .070, .038], k=.05, both=True)
    c.ball("skin", k + (0, .02, -.004), (.036, .058, .056), rot(-24, 0, 0), k=.035, both=True)
    skin([k, (.21, .37, -.915), f + (0, .03, 0)], [.036, .030, .031], k=.03, both=True)
    skin([k + (0, -.03, -.040), f + (0, .03, -.028)], [.016, .018], k=.018, both=True)
    c.ball("skin", f, (.038, .042, .045), k=.025, both=True)
    skin([f, (.21, .10, -.80)], [.031, .038], k=.02, both=True)
    skin([(.21, .115, -.805), (.21, .050, -.785)], [.038, .052], k=.012, both=True)
    # Testa: un teschio lungo, asciutto. Fronte larga, guancia tonda, canna stretta.
    c.place(at=V(*NECK[3]) - V(0, 2.08, 1.12) * HEAD, size=HEAD)
    c.ball("skin", (0, 2.075, 1.150), (.068, .075, .095), k=.03)
    skin([(0, 2.065, 1.20), (0, 1.965, 1.37), (0, 1.845, 1.515)], [.066, .050, .038], k=.03)
    skin([(0, 2.120, 1.22), (0, 2.000, 1.395), (0, 1.880, 1.535)], [.022, .018, .015], k=.03)
    c.ball("skin", (.034, 1.975, 1.195), (.026, .078, .080), rot(20, 0, 0), k=.03, both=True)
    skin([(.026, 1.93, 1.24), (.017, 1.835, 1.44)], [.026, .024], k=.025, both=True)
    c.ball("skin", (0, 1.822, 1.525), (.040, .040, .044), k=.02)
    skin([(.040, 2.115, 1.255), (.069, 2.080, 1.320), (.058, 2.020, 1.375)], [.013, .016, .010], k=.02, both=True)
    skin([(.050, 2.020, 1.335), (.040, 1.945, 1.440)], [.012, .008], k=.02, both=True)
    c.ball("skin", (.078, 2.045, 1.312), (.030, .019, .036), rot(35, 0, 0), k=.012, cut=1, both=True)
    c.ball("eye", (.054, 2.044, 1.310), (.016, .0125, .024), rot(35, 0, 0), both=True)
    c.ball("skin", (.034, 1.842, 1.552), (.012, .020, .010), rot(40, 20, 0), k=.008, cut=1, both=True)
    skin([(.040, 2.115, 1.085), (.060, 2.200, 1.062), (.066, 2.285, 1.050), (.060, 2.345, 1.066)], [.026, .030, .019, .002], k=.02, both=True)
    c.ball("skin", (.066, 2.225, 1.090), (.012, .058, .012), rot(-4, 0, -4), k=.01, cut=1, both=True)
    c.place()
    if fine:
        base = clay(False)
        first = len(c.ops)
        for road, wide in GROOVES:
            # Appoggiati sulla pelle, così restano solchi e non diventano buchi sparsi.
            on = base.rest("skin", curve(road, 9), -.003)
            c.tube("skin", on, np.interp(np.linspace(0, 1, 9), (0, .3, .7, 1), (.004, wide, wide, .003)), k=.012, cut=1, both=True, count=17)
        for q in c.ops[first:]:
            q[5] = 1
    return c


# --- A quale osso va ogni punto --------------------------------------------------------------------
def shares(p):
    """Pesi: ogni osso è un tratto con la sua grossezza; conta di più chi è vicino in proporzione."""
    at = {b[0]: V(*b[2]) for b in bones()}
    runs = [("hips", (0, 1.38, -1.05), (0, 1.38, -.52), .19), ("spine", (0, 1.33, -.40), (0, 1.33, -.06), .21), ("chest", (0, 1.32, .10), (0, 1.36, .40), .23),
            ("neck0", at["neck0"], at["neck1"], .14), ("neck1", at["neck1"], at["neck2"], .12), ("neck2", at["neck2"], at["head"], .11), ("head", H(0, 2.10, 1.13), H(0, 1.80, 1.55), .075)]
    out = {name: np.maximum(far(p, V(*a), V(*b)) / r, .02) for name, a, b, r in runs}
    for leg, spots in LEGS.items():
        for sign, s in (("L", 1), ("R", -1)):
            q = [side(x, s) for x in spots] + [V(spots[3][0] * s, .02, spots[3][2] + .10)]
            for k, r in enumerate((.115, .070, .042, .046)):
                d = np.maximum(far(p, q[k], q[k + 1]) / r, .02)
                # Mai a cavallo fra una zampa e l'altra.
                out[leg[0] + sign + "abch"[k]] = np.where(p[:, 0] * s < -.02, 99, d + np.maximum(0, .05 - p[:, 0] * s) * 20)
    for sign, s in (("L", 1), ("R", -1)):
        d = far(p, at["ear" + sign] + (0, .03, 0), H(.062 * s, 2.34, 1.06)) / .036
        out["ear" + sign] = np.where(p[:, 1] < H(0, 2.150, 0)[1], 99, d * .5)
    names = list(out)
    w = np.stack([1 / out[n] ** 4.5 for n in names], 1)
    return names, w / w.sum(1, keepdims=True)


def far(p, a, b):
    d = b - a
    t = np.clip((p - a) @ d / (d @ d), 0, 1)
    return np.linalg.norm(p - a - t[:, None] * d, axis=1)


# --- Dal gesso al modello --------------------------------------------------------------------------
def build():
    """Il modello e il suo tessuto."""
    rough, whole = clay(False), clay(True)
    v, f = mesh(rough, LOW, HIGH, .012)
    lab = islands(v, f)
    f = f[np.bincount(lab[f[:, 0]])[lab[f[:, 0]]] > 300]
    use, inv = np.unique(f, return_inverse=True)
    v, f = light(v[use], inv.reshape(f.shape), TRIS)
    v, n, f = corners(v, f, 22)
    m, f, uv, _atlas = unwrap(v, f, SHEET, n, 2)
    v, n = v[m], n[m]
    uv = uv / max(uv.max(), 1.0)
    b = bake(whole, v, n, f, uv, SHEET, SHEET, .05)
    out = object.__new__(Model)
    skeleton = bones()
    out.names = [q[0] for q in skeleton]
    out.parents = [out.names.index(q[1]) if q[1] else -1 for q in skeleton]
    out.rest = np.array([q[2] for q in skeleton], float)
    out.atlas, out.used = SHEET, int(uv[:, 1].max() * SHEET)
    out.pos, out.normal, out.uv, out.tris = v, n, uv, f
    out.parts, out.part_of = [dict(name="soul", paint="soul")], np.zeros(len(v), int)
    names, w = shares(v)
    best = np.argsort(-w, axis=1)[:, :4]
    amounts = np.take_along_axis(w, best, 1)
    amounts[amounts < .04] = 0
    out.joints = np.array([out.names.index(q) for q in names])[best]
    out.amounts = amounts / amounts.sum(1, keepdims=True)
    ops, blend = rough.done()
    b["deep"] = -many(b["p"], ops, blend, 0, 2)[1][:, 0]
    return out, paint(b)


def paint(b):
    """Il corpo è luce spenta; quella viva esce dai solchi (deep = quanto si è sotto la pelle) e corre nelle vene."""
    p = b["p"]
    ao, sn = np.clip(b["ao"], 0, 1), b["sn"]
    leg = p[:, 1] < 1.02
    flow = np.where(leg, 1.3 - p[:, 1], (p[:, 2] + 1.1) / 2.9)
    vein = np.clip(1 - np.abs(noise(p * (8, 8, 3.5), 21) - .5) * 12, 0, 1) * smooth(.40, .60, noise(p * 2.3, 24))
    crack = smooth(.002, .009, b["deep"])
    # Attorno al solco la pelle è più scura: così la luce si stacca.
    x = .01 + .21 * ao + .17 * sn[:, 1] + .06 * sn[:, 2] + .16 * vein + .08 * (noise(p * 6, 22) - .5)
    x = x * (1 - crack) + (.90 + .1 * noise(p * 9, 25)) * crack
    img = np.zeros((SHEET, SHEET, 4))
    img[:, :, 3] = GLOW
    here = np.stack([np.clip(x, .03, .94) * 255, np.clip(flow, 0, 1) * 255, noise(p * 7, 23) * 255, np.full(len(p), float(GLOW))], 1)
    # Gli zoccoli, dal nodo in giù, si sfaldano: lì il verde dice quanto si è lontani dalla radice.
    low = p[:, 1] < .19
    here[low, 1] = np.clip((.19 - p[low, 1]) / .19, 0, 1) * 215
    here[low, 3] = VEIL
    here[b["mat"] == 1] = (255, 128, 128, EYES)
    img[b["r"], b["c"]] = here
    # Attorno alle isole, il colore di chi è vicino.
    from padrone_paint import fill
    return np.clip(np.round(fill(img, b["tri"] >= 0)), 0, 255).astype(np.uint8)
