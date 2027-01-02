"""Le ossa del Cercatore e a chi va ogni punto della pelle e della stoffa. Coppie: L = x positiva."""
import numpy as np

import seeker_body as body
import seeker_parts as parts
from padrone_bones import Skin, away, step
from sculpt_core import V, unit

CAPES = 5           # i teli del cappotto, da destra a sinistra, ognuno di due ossa
CAPE_TOP, CAPE_LOW = 2.05, 1.10
SIDES = (("L", 1), ("R", -1))
FINGERS = ("first", "middle", "ring", "little")


def cape_at(k):
    """L'angolo del telo k, da dietro: -90 (R) .. 90 (L)."""
    return np.radians(np.linspace(-90, 90, CAPES)[k])


def skeleton(c):
    """names, parents, rest: il padre sempre prima."""
    at, dad = {"root": V(0, 0, 0)}, {}

    def bone(name, parent, place):
        at[name], dad[name] = np.asarray(place, float), parent

    bone("hips", "root", (0, .80, -.72))
    bone("waist", "hips", (0, 1.24, -.84))
    bone("chest", "waist", (-.03, 2.36, -.82))
    bone("upper", "chest", (-.08, 2.82, -.56))
    for k in range(body.JOINTS):
        bone("neck%d" % (k + 1), "neck%d" % k if k else "upper", body.NECK_FROM + body.NECK_WAY * body.NECK_LONG * k / body.JOINTS)
        # pelle e collari stanno su questo, che si ingrossa quando passa un boccone senza ingrossare il resto del collo
        bone("fat%d" % (k + 1), "neck%d" % (k + 1), body.NECK_FROM + body.NECK_WAY * body.NECK_LONG * (k + .5) / body.JOINTS)
    for name, (_n, mid, _belt, low) in parts.tags(c).items():
        bone(name, "fat%d" % (1 + min(int((mid - body.NECK_FROM) @ body.NECK_WAY / body.NECK_LONG * body.JOINTS), body.JOINTS - 1)), low)
    bone("head", "neck%d" % body.JOINTS, body.NECK_FROM + body.NECK_WAY * body.NECK_LONG)
    bone("jaw", "head", c.jaw[0])
    bone("hers", "head", c.hers[0])
    for side in "LR":                       # le due metà del collare, che si aprono
        bone("hers" + side, "hers", c.hinge)
    bone("unwind", "root", (0, 0, 0))       # senza pelle: dice quando il collo si rimette dritto di un giro
    bone("prey", "root", (0, 0, 0))         # senza pelle: dove sta chi ha preso
    for p, _r, _M, side in [(*c.sight[0], "L"), (*c.sight[1], "R")]:
        bone("eye" + side, "head", p)       # non muove pelle: dice dove sono i suoi occhi
    bone("gut", "waist", body.GUT)          # nemmeno questo: dice dov'è la pancia, per il buio
    for k, (b, s, _l) in enumerate(c.claws):
        bone("claw%d%s" % (k // 2 + 1, "L" if s > 0 else "R"), "waist", c.lip(b))
    bone("lipT", "waist", c.lip(0))
    bone("lipB", "waist", c.lip(np.pi))
    for k, (x, y, z, *_rest) in enumerate(body.BEASTS):
        bone("beast%d" % (k + 1), "waist", body.GUT + body.GUT_TURN @ V(x * body.GUT_SIZE[0], y * body.GUT_SIZE[1], z - .05))
    for q, s in SIDES:
        sh = c.joints["arm" + q]
        bone("clav" + q, "upper", sh * V(.28, 1, 1) + V(0, .02, .10))
        bone("arm" + q, "clav" + q, sh)
        bone("fore" + q, "arm" + q, c.joints["fore" + q])
        bone("hand" + q, "fore" + q, c.joints["hand" + q])
        for name, pts in zip(FINGERS + ("thumb",), c.hands["hand" + q]["fingers"]):
            bone(name + q, "hand" + q, pts[0])
            bone(name + "Tip" + q, name + q, pts[1])
        bone("thigh" + q, "hips", c.joints["thigh" + q])
        bone("shin" + q, "thigh" + q, c.joints["shin" + q])
        bone("foot" + q, "shin" + q, c.joints["foot" + q])
        h = c.hands["foot" + q]
        bone("toes" + q, "foot" + q, np.mean([p[0] for p in h["fingers"][:4]], 0))
        bone("toeTips" + q, "toes" + q, np.mean([p[1] for p in h["fingers"][:4]], 0))
        bone("toeThumb" + q, "foot" + q, h["fingers"][4][0])
    o, _up, fw = c.spine(.56)
    for k in range(CAPES):
        a = cape_at(k)
        out = o + V(np.sin(a) * c.spine.w(.56) * 1.1, 0, 0) - fw * np.cos(a) * c.spine.d(.56) * 1.15
        bone("cape%d" % (k + 1), "chest", out * V(1, 0, 1) + V(0, CAPE_TOP, 0))
        bone("hem%d" % (k + 1), "cape%d" % (k + 1), out * V(1.15, 0, 1) + V(0, CAPE_LOW, -.12 * np.cos(a)))
    for name, x, z in (("ragF", 0, -.44), ("ragB", 0, -1.0), ("ragL", .38, -.71), ("ragR", -.38, -.71)):
        bone(name, "hips", (x, .68, z))
    for k in range(parts.LEASH_BONES + 1):
        bone("leash%d" % (k + 1), "leash%d" % k if k else "root", parts.LEASH_FROM + V(1, 0, 0) * parts.LEASH_LONG * k / parts.LEASH_BONES)
    names = list(at)
    return names, [-1] + [names.index(dad[n]) for n in names[1:]], np.array([at[n] for n in names])


def rim(s, c, near, far, only=None):
    """Il bordo della pancia segue le costole che lo tengono, così può aprirsi."""
    M = body.GUT_TURN
    q = (s.p - body.GUT) @ M
    # l'angolo sul bordo, contato sulle mezze misure: 0 in alto, verso L
    b = np.arctan2(q[:, 0] / body.GUT_SIZE[0], q[:, 1] / body.GUT_SIZE[1]) % (2 * np.pi)
    who = sorted([(a % (2 * np.pi), "claw%d%s" % (k // 2 + 1, "L" if side > 0 else "R")) for k, (a, side, _l) in enumerate(c.claws)] + [(0., "lipT"), (np.pi, "lipB")])
    who.append((2 * np.pi, "lipT"))
    dist = np.min(np.linalg.norm(s.p[:, None] - c.ring[None], axis=2), 1)
    share = 1 - step(dist, near, far)
    if only is not None:
        share = share * only
    mine = np.zeros_like(s.w)
    for (a, n1), (e, n2) in zip(who[:-1], who[1:]):
        k = (b >= a) & (b < e + 1e-9)
        t = (b[k] - a) / (e - a)
        mine[k, s.bones.index(n1)] += 1 - t
        mine[k, s.bones.index(n2)] += t
    mine /= np.maximum(mine.sum(1, keepdims=True), 1e-9)
    s.w = s.w * (1 - share)[:, None] + mine * share[:, None]


def skin(form, c, at, bones):
    s = Skin(form, at, bones)
    p = s.p
    far_ = body.NECK_FROM + body.NECK_WAY * body.NECK_LONG
    seg = dict(hips=(at["hips"] - V(0, .15, 0), at["waist"], .30), waist=(at["waist"], at["chest"], .30), chest=(at["chest"], at["upper"], .44), upper=(at["upper"], at["neck1"], .40))
    for k in range(body.JOINTS):
        a = at["neck%d" % (k + 1)]
        seg["neck%d" % (k + 1)] = (a, a + body.NECK_WAY * body.NECK_LONG / body.JOINTS * .98, .13)
    seg["head"] = (far_ + body.NECK_WAY * .12, c.head[0], .18)
    for q, _s in SIDES:
        sh, el, wr = (at[n + q] for n in ("arm", "fore", "hand"))
        seg.update({"clav" + q: (at["clav" + q], sh, .12), "arm" + q: (sh, el, .10), "fore" + q: (el, wr, .07), "thigh" + q: (at["thigh" + q], at["shin" + q], .12), "shin" + q: (at["shin" + q], at["foot" + q], .07)})
    s.near(seg, 6.)
    s.smooth(3)
    s.elbows()
    # il collo: ogni punto fra il suo osso e il prossimo, e nessun altro
    l = (p - body.NECK_FROM) @ body.NECK_WAY
    off = np.linalg.norm(p - body.NECK_FROM - l[:, None] * body.NECK_WAY, axis=1)
    here = np.clip(l / body.NECK_LONG * body.JOINTS - .5, 0, body.JOINTS - 1)
    chain = np.zeros_like(s.w)
    for k in range(body.JOINTS):
        chain[:, bones.index("neck%d" % (k + 1))] = np.clip(1 - np.abs(here - k), 0, 1)
    share = step(l, .0, .30) * (off < .32) * (l < body.NECK_LONG + .05)
    s.w = s.w * (1 - share)[:, None] + chain * share[:, None]
    # dove esce dalle spalle la pelle passa piano dall'uno alle altre: se no, alzandosi, si tira in un foglio
    before = s.w.copy()
    s.smooth(4)
    root = step(-np.abs(l - .12), -.62, -.34) * step(-off, -.66, -.42)
    s.w = before * (1 - root)[:, None] + s.w * root[:, None]
    for q, _s in SIDES:
        knees(s, at, q)
        palm_skin(s, c, at, q)
    rim(s, c, .05, .17, (p[:, 2] < .1) * (np.abs(p[:, 0]) < .62))
    # la mandibola: tutto ciò che sta sotto la bocca e davanti al cardine
    o, M, size = c.head
    u = (p - o) @ M / size
    skull = (np.linalg.norm(u, axis=1) < .42) & (l > body.NECK_LONG - .20)
    full = np.where((off < .24) & (u[:, 2] < .02), step(l, body.NECK_LONG - .16, body.NECK_LONG + .16), 1.)     # la nuca piega piano
    s.toward("head", np.where(skull, full, 0.))
    near = np.linalg.norm(u, axis=1) < .36
    line = -.050 - .78 * np.clip(u[:, 2] + .02, 0, 1) * np.tan(np.radians(36))
    low = near * step(-(u[:, 1] - line), .0, .045) * step(u[:, 2], -.06, .03)
    s.toward("jaw", low)
    for k in range(1, body.JOINTS + 1):
        a, b = bones.index("neck%d" % k), bones.index("fat%d" % k)
        s.w[:, b], s.w[:, a] = s.w[:, a].copy(), 0.
    return s


def knees(s, at, q):
    """Il ginocchio piega sulla sua bisettrice."""
    a, b, c = (at[n + q] for n in ("thigh", "shin", "foot"))
    bend = unit(unit(b - a) + unit(c - b))
    i, j = s.bones.index("thigh" + q), s.bones.index("shin" + q)
    both = s.w[:, i] + s.w[:, j]
    low = both * step((s.p - b) @ bend, -.15, .15)
    s.w[:, i], s.w[:, j] = both - low, low


def palm_skin(s, c, at, q):
    """Dita e piedi: ogni dito per conto suo."""
    for limb, root, names in (("hand", "fore", [(n, n + "Tip") for n in FINGERS + ("thumb",)]), ("foot", "shin", [("toes", "toeTips")] * 4 + [("toeThumb", "toeThumb")])):
        h = c.hands[limb + q]
        o, size = h["wrist"], h["size"]
        e = (s.p - o) @ np.stack([h["x"], h["y"], h["z"]], 1)
        reach = np.min([away(s.p, *np.array(pts)[[k, k + 1]]) for pts in h["fingers"] for k in range(3)] + [away(s.p, o, o + h["z"] * .26 * size)], 0)
        mine = (reach < .17) & (np.linalg.norm(s.p - o, axis=1) < .85 * size)
        hold = {root + q: (at[root + q], o, .055), limb + q: (o, o + h["z"] * .24 * size, .085 * size)}
        far, way = [], []
        for (a, b), pts in zip(names, h["fingers"]):
            far.append(np.min([away(s.p, pts[k], pts[k + 1]) for k in range(3)], 0))
            d1, d2 = unit(pts[1] - pts[0]), unit(unit(pts[1] - pts[0]) + unit(pts[2] - pts[1]))
            first = step((s.p - pts[0]) @ d1, -.045 * size, .045 * size)
            second = step((s.p - pts[1]) @ d2, -.035 * size, .035 * size)
            way.append((first, second))
        who = np.argmin(far, 0)
        s.near(hold, 5., mine)
        # il polso
        i, j = s.bones.index(root + q), s.bones.index(limb + q)
        u = unit(unit(o - at[root + q]) + h["z"])
        both, low = s.w[:, i] + s.w[:, j], step((s.p - o) @ u, -.08, .10)
        s.w[mine, i], s.w[mine, j] = (both * (1 - low))[mine], (both * low)[mine]
        for k, (a, b) in enumerate(names):
            on = mine & (who == k) & (e[:, 2] > (.17 if k < 4 else .03) * size)
            if k == 4:
                on &= far[4] < .075 * size
            s.toward(a + q, np.where(on, way[k][0], 0.))
            if b != a:
                s.toward(b + q, np.where(on, way[k][1], 0.))


def cloth(form, c, at, bones):
    """Cappotto e calzoni."""
    s = Skin(form, at, bones)
    p, rag = s.p, form["low"]
    seg = dict(waist=(at["waist"], at["chest"], .34), chest=(at["chest"], at["upper"], .46), upper=(at["upper"], at["neck1"] - V(0, 0, .15), .40))
    for q, _s in SIDES:
        seg.update({"clav" + q: (at["clav" + q], at["arm" + q], .16), "arm" + q: (at["arm" + q] + (at["fore" + q] - at["arm" + q]) * .12, at["fore" + q], .16)})
    s.near(seg, 5.)
    sleeve = np.min([away(p, at["arm" + q], at["fore" + q]) for q in "LR"], 0)
    hang = step(-p[:, 1], -CAPE_TOP - .25, -CAPE_TOP + .15) * step(sleeve, .24, .34)
    hang *= 1 - np.maximum(step(-p[:, 1], -1.35, -1.15) * step(p[:, 2], -.75, -.50) * step(-np.abs(p[:, 0]), -.50, -.34), step(-p[:, 1], -.90, -.75) * step(p[:, 2], -.98, -.86) * step(-np.abs(p[:, 0]), -.56, -.48))       # il cavallo dei calzoni non è cappotto
    a = np.arctan2(p[:, 0], -(p[:, 2] + .72))
    to = np.stack([np.clip(1 - np.abs(np.clip(a, -np.pi / 2, np.pi / 2) - cape_at(k)) / (np.pi / (CAPES - 1)), 0, 1) for k in range(CAPES)], 1)
    to /= to.sum(1, keepdims=True)
    low = step(-p[:, 1], -CAPE_LOW - .25, -CAPE_LOW + .25)
    mine = np.zeros_like(s.w)
    for k in range(CAPES):
        mine[:, bones.index("cape%d" % (k + 1))] = to[:, k] * (1 - low)
        mine[:, bones.index("hem%d" % (k + 1))] = to[:, k] * low
    s.w = s.w * (1 - hang)[:, None] + mine * hang[:, None]
    s.only(rag, "hips")
    x, z = p[:, 0], p[:, 2] + .71
    turn = np.arctan2(x, z)
    shares = {"ragF": np.abs(turn), "ragB": np.pi - np.abs(turn), "ragL": np.abs(turn - np.pi / 2), "ragR": np.abs(turn + np.pi / 2)}
    shares = {n: np.clip(1 - g / (np.pi / 2), 0, 1) for n, g in shares.items()}
    down = np.where(rag, step(-p[:, 1], -.72, -.45), 0.)
    flap = np.zeros_like(s.w)
    for n, g in shares.items():
        flap[:, bones.index(n)] = g
    flap /= np.maximum(flap.sum(1, keepdims=True), 1e-9)
    s.w = s.w * (1 - down)[:, None] + flap * down[:, None]
    s.smooth(2)
    return s


def direct(piece, bones):
    w = np.zeros((len(piece.v), len(bones)))
    for name, amount in piece.weights:
        w[:, bones.index(name)] += amount
    return w
