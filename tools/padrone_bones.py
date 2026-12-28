"""Le ossa del Padrone, gli stessi nomi in piedi (up) e a quattro zampe (down), e a chi va ogni punto della pelle.
Le misure sono quelle della scultura (padrone_body.py): x di lato, y in alto, z avanti."""
import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from scipy.spatial import cKDTree

from sculpt_core import V, unit

# Osso: (da chi pende, dove sta in piedi, dove sta a quattro zampe). Le coppie hanno la L a x positiva.
SPINE = [
    ("hips", "root", (0, -2.40, -.58), (0, -1.10, -2.78)), ("spine", "hips", (0, -2.02, -.52), (0, -.92, -2.30)), ("chest", "spine", (0, -1.56, -.48), (0, -.96, -1.70)),
    ("neck1", "chest", (0, -1.08, -.42), (0, -.88, -1.14)), ("neck2", "neck1", (0, -.50, -.32), (0, -.40, -.88)), ("head", "neck2", (0, -.05, -.22), (0, .02, -.24)),
    ("tail1", "hips", (0, -2.44, -.66), (0, -1.12, -2.92)), ("tail2", "tail1", (0, -2.72, -.70), (0, -1.50, -2.99)), ("tail3", "tail2", (.02, -3.10, -.71), (.03, -1.90, -3.02)), ("tail4", "tail3", (.05, -3.42, -.60), (.07, -2.22, -3.01)),
    ("scarf1", "neck1", (.21, -.84, .04), (-.255, -.72, -.53)), ("scarf2", "scarf1", (.265, -1.12, .18), (-.35, -1.08, -.40)),
    ("flapB", "hips", (0, -2.42, -.78), (0, -1.12, -3.06)),
]
SIDES = [
    ("clav", "chest", (.12, -1.24, -.46), (.10, -1.00, -1.50)), ("arm", "clav", (.48, -1.36, -.42), (.30, -1.08, -1.40)), ("fore", "arm", (.70, -2.10, -.38), (.485, -1.80, -1.70)), ("hand", "fore", (.69, -2.88, -.03), (.455, -2.55, -1.47)),
    ("fingers", "hand", None, None), ("tips", "fingers", None, None), ("thumb", "hand", None, None),
    ("thigh", "hips", (.16, -2.40, -.56), (.17, -1.18, -2.78)), ("shin", "thigh", (.235, -3.10, -.20), (.30, -1.82, -2.38)), ("hock", "shin", (.21, -3.52, -.80), (.245, -2.13, -3.05)), ("foot", "hock", (.22, -4.095, -.60), (.25, -2.695, -2.88)),
    ("flapF", "hips", (.30, -2.44, -.36), (.36, -1.30, -2.10)), ("flapS", "hips", (.38, -2.44, -.62), (.36, -1.30, -2.66)),
]


def palm(pose, s):
    """La mano com'è scolpita: colonne = verso del pollice, dorso, dita; e quanto sono lunghe le dita."""
    if pose == "up":
        f = unit(V(-s * .05, -1, .22))
        b = unit(V(s, 0, .10) - f * (V(s, 0, .10) @ f))
        t = np.cross(b, f)
        return np.stack([t * np.sign(t[2]), b, f], 1), .40
    f = unit(V(s * .10, -.10, 1))
    b = unit(V(0, 1, 0) - f * f[1])
    t = np.cross(b, f)
    return np.stack([t * -np.sign(t[0]) * s, b, f], 1), .36


def skeleton(pose, jaws, face_at):
    """names, parents (numeri), rest: nell'ordine del modello, il padre sempre prima."""
    up = pose == "up"
    at = {"root": V(0, 0, 0)}
    parent = {}
    for name, dad, a, b in SPINE:
        parent[name], at[name] = dad, V(*(a if up else b))
    for s, side in ((1, "L"), (-1, "R")):
        for name, dad, a, b in SIDES:
            parent[name + side] = dad + (side if dad not in ("chest", "hips") else "")
            if a is not None:
                at[name + side] = V(*(a if up else b)) * V(s, 1, 1)
        m, long = palm(pose, s)
        for name, x, y, z in (("fingers", 0, 0, .15), ("tips", 0, -.02, .16 + long * .40), ("thumb", .06, -.01, .06)):
            at[name + side] = at["hand" + side] + m @ V(x, y, z)
        parent["jaw" + side], at["jaw" + side] = "head", jaws[0 if s > 0 else 1][0]
    parent["face"], at["face"] = ("head" if up else "neck1"), face_at
    order = ["root"]
    while len(order) < len(at):
        order += [n for n in at if n not in order and parent[n] in order]
    return order, [-1] + [order.index(parent[n]) for n in order[1:]], np.array([at[n] for n in order])


def away(p, a, b):
    """Distanza da un segmento."""
    d = b - a
    t = np.clip((p - a) @ d / max(d @ d, 1e-12), 0, 1)
    return np.linalg.norm(p - a - t[:, None] * d, axis=1)


def along(p, base, way, bend, long):
    """Distanza da un dito, com'è scolpito (finger di padrone_body.py)."""
    way, bend, a, far = unit(way), unit(bend), 0., []
    for k, part in enumerate((.40, .33, .27, .12)):
        a += (8, 22, 26, 0)[k]
        end = base + (way * np.cos(np.radians(a)) + bend * np.sin(np.radians(a))) * long * part
        far.append(away(p, base, end))
        base = end
    return np.min(far, 0)


def step(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


class Skin:
    """I pesi di un pezzo: prima per distanza dalle ossa (in raggi), poi lisciati lungo la pelle."""

    def __init__(self, form, at, bones):
        self.p, self.f, self.at, self.bones = form["v"], form["f"], at, bones
        self.w = np.zeros((len(self.p), len(bones)))

    def near(self, segments, power=5., where=None):
        """segments: {osso: (da, a, raggio)}; where: solo questi punti."""
        where = np.ones(len(self.p), bool) if where is None else where
        far = np.stack([away(self.p[where], np.asarray(a, float), np.asarray(b, float)) / r for a, b, r in segments.values()], 1)
        near = 1. / np.maximum(far, .05) ** power
        self.w[where] = 0
        self.w[np.ix_(where, [self.bones.index(b) for b in segments])] = near / near.sum(1, keepdims=True)

    def only(self, where, bone):
        self.w[where] = 0
        self.w[where, self.bones.index(bone)] = 1

    def toward(self, bone, share):
        """share (0-1) di ogni punto passa a quest'osso."""
        self.w *= (1 - share)[:, None]
        self.w[:, self.bones.index(bone)] += share

    def elbows(self, where=None):
        """Il gomito piega nello stesso modo per la pelle e per la manica, se no una buca l'altra."""
        for side in "LR":
            a, b, c = (self.at[n + side] for n in ("arm", "fore", "hand"))
            bend = unit(unit(b - a) + unit(c - b))
            i, j = self.bones.index("arm" + side), self.bones.index("fore" + side)
            both = self.w[:, i] + self.w[:, j]
            low = both * step((self.p - b) @ bend, -.15, .15)
            keep = np.ones(len(self.p), bool) if where is None else where
            self.w[keep, i], self.w[keep, j] = (both - low)[keep], low[keep]

    def pieces(self, where):
        """I pezzi staccati fra loro, guardando solo questi punti."""
        same = np.unique(np.round(self.p * 1e5).astype(np.int64), axis=0, return_inverse=True)[1].ravel()
        n = same.max() + 1
        inside = np.zeros(n, bool)
        inside[same[where]] = True
        t = same[self.f]
        t = t[inside[t].all(1)]
        _, lab = connected_components(coo_matrix((np.ones(2 * len(t)), (np.r_[t[:, 0], t[:, 1]], np.r_[t[:, 1], t[:, 2]])), shape=(n, n)), directed=False)
        lab = np.where(inside, lab, -1)[same]
        return [np.nonzero(lab == k)[0] for k in np.unique(lab[lab >= 0])]

    def smooth(self, rounds):
        same = np.unique(np.round(self.p * 1e5).astype(np.int64), axis=0, return_inverse=True)[1].ravel()
        n = same.max() + 1
        count = np.bincount(same, minlength=n)
        w = np.zeros((n, self.w.shape[1]))
        np.add.at(w, same, self.w)
        w /= count[:, None]
        edges = np.unique(np.sort(np.concatenate([same[self.f[:, [0, 1]]], same[self.f[:, [1, 2]]], same[self.f[:, [2, 0]]]]), axis=1), axis=0)
        for _ in range(rounds):
            total, k = w.copy(), np.ones(n)
            np.add.at(total, edges[:, 0], w[edges[:, 1]])
            np.add.at(total, edges[:, 1], w[edges[:, 0]])
            np.add.at(k, edges[:, 0], 1)
            np.add.at(k, edges[:, 1], 1)
            w = total / k[:, None]
        self.w = w[same]

    def four(self):
        """Al massimo quattro ossa per punto."""
        order = np.argsort(-self.w, axis=1, kind="stable")[:, :4]
        amount = np.take_along_axis(self.w, order, 1)
        amount[amount < .02] = 0
        return order, amount / amount.sum(1, keepdims=True)


# I punti di un triangolo guardati fitti (quanto pesa ogni angolo).
SPOTS = np.array([(i, j, 12 - i - j) for i in range(13) for j in range(13 - i)]) / 12.


def beast_skin(form, clay, at, bones):
    s = Skin(form, at, bones)
    place, turn, size = clay.frame
    snout = place + turn @ V(0, 0, 1.05) * size
    s.near(dict(chest=(at["chest"], at["neck1"], .16), neck1=(at["neck1"], at["neck2"], .16), neck2=(at["neck2"], at["head"], .16), head=(at["head"], snout, .15), jawL=(*clay.jaws[0], .075), jawR=(*clay.jaws[1], .075)), 6.)
    q = (s.p - place) @ turn / size
    s.only((q[:, 2] > -.02) & (q[:, 1] > -.10), "head")
    tooth = form["tooth"] >= 0
    s.smooth(2)
    # Un dente è duro, e segue la sua gengiva: tutti i suoi punti si muovono come il punto di gengiva in cui sta.
    gum = form["f"][(~tooth)[form["f"]].all(1)]
    mine, share = np.zeros_like(s.w), np.zeros(len(s.p))
    for k, (root, _turn, wide, *_rest) in enumerate(clay.teeth):
        near = gum[np.argsort(np.linalg.norm(s.p[gum].mean(1) - root, axis=1))[:24]]
        spots = np.einsum("kw,twx->tkx", SPOTS, s.p[near])
        t, i = np.unravel_index(np.linalg.norm(spots - root, axis=2).argmin(), spots.shape[:2])
        whole = SPOTS[i] @ s.w[near[t]]
        s.w[form["tooth"] == k] = whole
        close = np.where(tooth, 0., np.clip(2. - np.linalg.norm(s.p - root, axis=1) / wide, 0, 1))
        mine += close[:, None] * whole
        share += close
    # E la gengiva attorno a lui sta ferma con lui.
    held = share > 0
    keep = np.minimum(share, 1.)[held, None]
    s.w[held] = s.w[held] * (1 - keep) + mine[held] / share[held, None] * keep
    assert tooth.any()
    return s


def face_skin(form, clay, at, bones, pose):
    s = Skin(form, at, bones)
    s.only(np.ones(len(s.p), bool), "face")
    if pose == "down":      # i lacci: legati alla sciarpa da una parte, alla faccia dall'altra
        high = np.where(form["kind"] == 3, step(s.p[:, 1], -.86, -.60), 0.)
        s.toward("neck1", high)
    return s


# Entro quanto dalla gamba la stoffa la segue del tutto, e oltre quanto per niente.
CLOSE = dict(up=(.05, .20), down=(.05, .20))


def cloth_skin(form, clay, at, bones, pose, legs):
    s = Skin(form, at, bones)
    up = pose == "up"
    p, group = s.p, np.array(clay.groups)[form["group"]]
    x, y, z = p.T
    parts = dict(hips=(at["hips"], at["spine"], .34), spine=(at["spine"], at["chest"], .34), chest=(at["chest"], at["neck1"], .40))
    for side in "LR":
        parts["arm" + side] = (at["arm" + side], at["fore" + side], .17)
        parts["fore" + side] = (at["fore" + side], at["hand" + side], .15)
    s.near(parts, 5.)
    s.smooth(4)
    # sotto l'ascella la manica e il fianco sono due pezzi staccati: ognuno con le ossa sue, anche se si sfiorano
    arms = [bones.index(n) for n in ("armL", "armR", "foreL", "foreR")]
    axis = np.min([away(p, at["fore" + q], at["hand" + q]) for q in "LR"], axis=0)
    for cut in np.arange(1.50, 2.20, .03):      # quanto in basso bisogna andare perché siano staccati
        parts = s.pieces(y < -cut)
        sleeves = [np.median(axis[mine]) < .20 for mine in parts]
        if sum(sleeves) == 2:
            break
    else:
        raise SystemExit("%s: una manica è attaccata al fianco fino in fondo." % pose)
    for mine, sleeve in zip(parts, sleeves):
        keep = arms if sleeve else [k for k in range(len(bones)) if k not in arms]
        rest = np.zeros(len(bones), bool)
        rest[keep] = True
        s.w[np.ix_(mine, np.nonzero(~rest)[0])] = 0
        total = s.w[mine].sum(1)
        if not sleeve:
            s.w[mine, bones.index("hips")] += total < 1e-6
        s.w[mine] /= np.maximum(s.w[mine].sum(1), 1e-9)[:, None]
    if up:
        low = step(-y, 2.40, 3.00) * (np.abs(x) < .55)
        turn = np.arctan2(x, z + .52)
        shares = {"flapFL": np.clip(1 - np.abs(turn - 1.0) / .9, 0, 1), "flapFR": np.clip(1 - np.abs(turn + 1.0) / .9, 0, 1), "flapSL": np.clip(1 - np.abs(turn - 1.9) / .9, 0, 1), "flapSR": np.clip(1 - np.abs(turn + 1.9) / .9, 0, 1), "flapB": np.clip(1 - (np.pi - np.abs(turn)) / 1.24, 0, 1)}
    else:
        side = np.abs(x) > .22
        reach = np.min([away(p, at["arm" + q], at["fore" + q]) for q in "LR"] + [away(p, at["fore" + q], at["hand" + q]) for q in "LR"], axis=0)
        low = step(-y, 1.0, 1.4) * np.where(z < -2.98, 1., side * step(reach, .20, .32))
        shares = {"flapB": step(-z, 2.92, 3.04)}
        for q, sign in (("L", 1), ("R", -1)):
            shares["flapF" + q] = (x * sign > 0) * (1 - step(-z, 2.25, 2.55))
            shares["flapS" + q] = (x * sign > 0) * step(-z, 2.25, 2.55) * (1 - step(-z, 2.92, 3.04))
    total = np.maximum(sum(shares.values()), 1e-6)
    flap = np.zeros_like(s.w)
    for name, share in shares.items():
        flap[:, bones.index(name)] = share / total
    low = low * (sum(shares.values()) > 1e-5)
    if up:
        shoulders(s, at, bones)
    coat = group == "coat"
    if not up:      # sotto l'ascella la stoffa cede piano: a quattro zampe il braccio tira molto
        s.smooth(4)
    s.w = np.where(coat[:, None], s.w * (1 - low)[:, None] + flap * low[:, None], s.w)
    # dove il cappotto sta appoggiato alle cosce si muove con loro: così non lo bucano
    leg = [bones.index(n + q) for n in ("thigh", "shin") for q in "LR"]
    below = legs.w[:, leg].sum(1) > .25
    far, who = cKDTree(legs.p[below]).query(p, 6)
    close = (1 - step(far[:, 0], *CLOSE[pose])) * coat * (axis > .24)
    near = 1 / np.maximum(far, .01)
    under = (legs.w[below][who] * near[:, :, None]).sum(1) / near.sum(1, keepdims=True)
    s.w = s.w * (1 - close)[:, None] + under * close[:, None]
    s.smooth(3)
    s.elbows()
    # il cappuccio: sulla testa va con lei, attorno al collo col collo
    hood = group == "hood"
    if up:
        s.only(hood, "neck1")
        lift = np.where(hood, step(y, -.78, -.34), 0.)
        s.toward("head", lift)
        s.w[hood] = s.w[hood] * (1 - .8 * step(-y, .80, 1.15))[hood, None] + np.eye(len(bones))[bones.index("chest")] * (.8 * step(-y, .80, 1.15))[hood, None]
    else:
        s.only(hood, "chest")
    scarf = group == "scarf"
    s.only(scarf, "neck1")
    if not up:      # in alto cede col collo che si piega
        s.toward("neck2", np.where(scarf, .45 * step(y + .5 * z, -1.02, -.62), 0.))
    s.toward("scarf1", np.where(scarf, step(-y, .84, .98) if up else step(-y, .74, .92) * step(-x, .12, .22), 0.))
    s.toward("scarf2", np.where(scarf, step(-y, 1.05, 1.25) if up else step(-y, 1.0, 1.2) * step(-x, .12, .22), 0.))
    return s


def shoulders(s, at, bones):
    """La spalla della giacca va con la scapola: sta fra il busto e il braccio, e così il braccio alzato non la strizza."""
    for q in "LR":
        arm, fore = at["arm" + q], at["fore" + q]
        clav, upper, chest = (bones.index(n) for n in ("clav" + q, "arm" + q, "chest"))
        along = (s.p - arm) @ unit(fore - arm)
        gone = s.w[:, upper] * (1 - step(along, -.12, .34))
        near = (1 - step(np.linalg.norm(s.p - arm, axis=1), .14, .46)) * step(s.p[:, 0] * np.sign(arm[0]), .10, .34)
        lent = s.w[:, chest] * near * .75
        s.w[:, upper] -= gone
        s.w[:, chest] -= lent
        s.w[:, clav] += gone + lent


def limbs_skin(form, clay, at, bones, pose):
    s = Skin(form, at, bones)
    p = s.p
    trunk = dict(hips=(at["hips"], at["spine"], .20), tail1=(at["tail1"], at["tail2"], .05), tail2=(at["tail2"], at["tail3"], .04), tail3=(at["tail3"], at["tail4"], .035), tail4=(at["tail4"], at["tail4"] + (at["tail4"] - at["tail3"]) * V(1, .3, 1) + V(0, 0, .3), .03))
    if pose == "down":
        trunk.update(spine=(at["spine"], at["chest"], .26), chest=(at["chest"], at["neck1"], .30))
    for sign, side in ((1, "L"), (-1, "R")):
        foot = at["foot" + side]
        legs = {"thigh" + side: (at["thigh" + side], at["shin" + side], .15), "shin" + side: (at["shin" + side], at["hock" + side], .065), "hock" + side: (at["hock" + side], foot, .055), "foot" + side: (foot, foot + V(0, 0, .28), .08)}
        s.near({**trunk, **legs}, 5., p[:, 0] * sign >= 0)
    hand = {}
    for sign, side in ((1, "L"), (-1, "R")):
        m, long = palm(pose, sign)
        q = (p - at["hand" + side]) @ m
        reach = np.minimum(away(p, at["fore" + side], at["hand" + side]), away(p, at["hand" + side], at["hand" + side] + m @ V(0, 0, .60)))
        mine = (reach < .36) & (p[:, 0] * sign > (.30 if pose == "up" else .12)) & (p[:, 1] < at["fore" + side][1] + .2)
        if pose == "down":
            mine &= p[:, 2] > at["fore" + side][2] - .2
        hand[side] = mine, q, long
        s.near({"fore" + side: (at["fore" + side], at["hand" + side], .06), "hand" + side: (at["hand" + side], at["hand" + side] + m @ V(0, 0, .12), .06)}, 5., mine)
    s.smooth(3)
    s.elbows()
    for side, (mine, q, long) in hand.items():      # le dita: per quanto sono avanti, e il pollice da parte
        first = along(q, V(.062, .004, .150), V(.161, .10, 1), V(0, -1, .1), long * .92)
        thumb = mine & (q[:, 2] > .03) & (q[:, 0] > .068) & (along(q, V(.070, -.010, .060), V(.95, -.25, .75), V(-.2, -1, .3), long * .72) < first)
        way = V(.95, -.25, .75) / np.linalg.norm(V(.95, -.25, .75))
        out = np.where(thumb, step((q - V(.070, -.010, .060)) @ way, -.01, .06), 0.)
        s.toward("thumb" + side, out)
        fingers = np.where(mine & ~thumb, step(q[:, 2], .12, .19), 0.)
        s.toward("fingers" + side, fingers)
        s.toward("tips" + side, np.where(mine & ~thumb, step(q[:, 2], .16 + long * .33, .16 + long * .47), 0.))
    return s
