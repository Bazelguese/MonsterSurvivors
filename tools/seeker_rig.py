"""Come sta e si muove il Cercatore: una posa riempie un Act (dove stanno bacino, piedi e mani, che strada fanno collo e guinzaglio,
quanto è aperta la pancia) e Rig.solve trova le ossa. Mai angoli di gambe e braccia a mano. Misure del modello, dal terreno."""
import numpy as np

import seeker_body as body
import seeker_bones as bones
import seeker_parts as parts
from padrone_proportions import between
from padrone_rig import frame, mix, spin_about, turn, twist
from sculpt_core import V, curve, unit

FPS = 30
SIDES = bones.SIDES
SHARED = .5         # quanto del giro della mano lo fa già il gomito
STRETCH = 1.15      # quanto può allungarsi un avambraccio, se serve
REST_BENDS = (8, 26)


class Hand:
    """at: il polso; way: dove puntano le dita; back: verso del dorso; pole: da che parte sta il gomito (dal mezzo del braccio).
    bends: quanto piega ogni dito (base, punta), uno per tutti o quattro; spread: quanto sono larghe; thumb: verso del pollice
    nella mano (verso il pollice, dorso, dita), e quanto si chiude."""

    def __init__(self, at, way, back, pole, bends=REST_BENDS, spread=1.35, thumb=(.85, -.22, .50), close=0.):
        self.at, self.way, self.back, self.pole = V(*at), V(*way), V(*back), V(*pole)
        self.bends = [bends] * 4 if np.ndim(bends) == 1 else list(bends)
        self.spread, self.thumb, self.close = spread, V(*thumb), close


class Foot:
    """at: la caviglia (None = dov'è scolpita); yaw: girato in fuori; pitch: la punta in giù; grip: quanto stringe la terra."""

    def __init__(self, at=None, yaw=0., pitch=0., grip=0.):
        self.at, self.yaw, self.pitch, self.grip = at, yaw, pitch, grip


class Act:
    def __init__(self):
        self.move, self.hips, self.waist, self.chest, self.upper = V(0, 0, 0), (0, 0, 0), (0, 0, 0), (0, 0, 0), (0, 0, 0)
        self.neck = None            # la strada del collo: punti nel mondo, dopo il primo (che è alla base)
        self.roll = 0.              # di quanto si avvita, da metà in su
        self.head = None            # com'è girata la testa nel mondo (None = segue il collo)
        self.jaw = 0.
        self.hers = None            # com'è girato il collare di lei (None = segue la testa)
        self.hands, self.feet = {}, {"L": Foot(), "R": Foot()}
        self.open = 0.              # la pancia: 0 chiusa dalle costole, 1 spalancata
        self.claws = {}             # una costola per conto suo: {nome: quanto è aperta}
        self.leash = []             # la strada del guinzaglio, dopo il polso
        self.held = False           # se finisce legato al collare di lei, dovunque sia
        self.beasts = {}            # dove guarda ogni muso: {numero: (giù, di lato)}
        self.capes = {}             # i teli: {osso: angoli}


class Rig:
    def __init__(self, m, clay, center):
        """center: di quanto il modello è spostato dalla scultura. Qui si ragiona nelle misure della scultura."""
        self.m, self.c = m, clay
        self.rest = {n: p + (center if n != "root" else 0) for n, p in zip(m.names, m.rest)}
        self.dad = {n: m.names[p] for n, p in zip(m.names, m.parents) if p >= 0}
        self.missed, self.stretched = 0., 1.

    def solve(self, act):
        """La posa: {osso: (rotazione, spostamento)}."""
        r, turns, places, out = self.rest, {"root": np.eye(3)}, {"root": V(0, 0, 0)}, {}
        self.missed, self.stretched = 0., 1.

        def put(name, world, at=None):
            dad = self.dad[name]
            usual = places[dad] + turns[dad] @ (r[name] - r[dad])
            at = usual if at is None else at
            turns[name], places[name] = world, at
            out[name] = (turns[dad].T @ world, turns[dad].T @ (at - usual))

        local = lambda name, angles: put(name, turns[self.dad[name]] @ turn(*angles))
        put("hips", turn(*act.hips), r["hips"] + act.move)
        for name in ("waist", "chest", "upper"):
            local(name, getattr(act, name))
        self.neck(act, put, turns, places)
        self.tags(put, turns, places)
        self.gut(act, put, turns, places)
        for q, s in SIDES:
            self.leg(act.feet[q], q, s, put, turns, places)
            self.arm(act.hands[q], q, s, put, turns, places)
        for name, angles in act.capes.items():
            local(name, angles)
        self.cord(act, put, turns, places)
        return out

    def neck(self, act, put, turns, places):
        n, t0 = body.JOINTS, body.NECK_WAY
        up0 = self.c.neck[3]
        base = places["upper"] + turns["upper"] @ (self.rest["neck1"] - self.rest["upper"])
        road = curve(np.vstack([base[None], np.array(act.neck, float)]), 240)
        s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(road, axis=0), axis=1))]
        at = np.stack([np.interp(np.linspace(0, s[-1], n + 1), s, road[:, k]) for k in range(3)], 1)
        self.neck_long = s[-1]
        up, before = turns["upper"] @ up0, turns["upper"] @ t0
        for k in range(n):
            t = unit(at[k + 1] - at[k])
            up = between(before, t) @ up
            up, before = unit(up - t * (up @ t)), t
            share = np.clip((k + 1) / n * 2 - 1, 0, 1)
            u = spin_about(t, act.roll * share) @ up
            put("neck%d" % (k + 1), np.stack([t, u, np.cross(t, u)], 1) @ np.stack([t0, up0, np.cross(t0, up0)], 1).T, at[k])
        M = self.c.head[1]
        put("head", turns["neck%d" % n] if act.head is None else act.head @ M.T, at[n])
        put("jaw", turns["head"] @ spin_about(M[:, 0], act.jaw))
        if act.hers is not None:
            put("hers", act.hers @ self.c.hers[1].T)
        else:
            put("hers", turns["head"])

    def tags(self, put, turns, places):
        """Ogni medaglietta scivola sul punto più basso del suo collare, e da lì pende verso terra."""
        down, t0, d0 = V(0, -1, 0), body.NECK_WAY, -self.c.neck[3]
        x0 = np.cross(t0, d0)
        for name, (_n, mid, belt, low) in parts.tags(self.c).items():
            hold = [(k, w[0]) for k, w in parts.along_neck(mid[None]) if w[0] > 0]
            lift = self.rest["neck1"] - body.NECK_FROM      # di quanto il modello è spostato dalla scultura
            at = sum(w * (places[k] + turns[k] @ (mid + lift - self.rest[k])) for k, w in hold)
            T = turns[max(hold, key=lambda h: h[1])[0]]
            t, under = T @ t0, T @ d0
            d = down - t * (down @ t)
            d = unit(d + .15 * under)       # dove il collo sale dritto, un lato più basso non c'è: resta il suo
            # quanto è largo il collare da quella parte
            to = T.T @ d
            ways = belt - mid
            ways = ways - np.outer(ways @ t0, t0)
            wide = np.linalg.norm(ways, axis=1)
            near = np.exp(8 * ((ways / wide[:, None]) @ to))
            out = (wide * near).sum() / near.sum()
            fall = unit(down + .22 * d)
            x = unit(np.cross(t, d))
            fall = unit(fall - x * (fall @ x))
            world = np.stack([x, fall, np.cross(x, fall)], 1) @ np.stack([x0, d0, np.cross(x0, d0)], 1).T
            put(name, world, at + d * (out + .010))

    def gut(self, act, put, turns, places):
        """Aprendosi le costole girano in fuori e si portano dietro il bordo."""
        M, w = body.GUT_TURN, turns["waist"]
        for k, (b, s, _l) in enumerate(self.c.claws):
            row, q = k // 2 + 1, "L" if s > 0 else "R"
            name = "claw%d%s" % (row, q)
            o = act.claws.get(name, act.open)
            tucked = row in (4, 5)          # da chiusa, la pancia ha meno costole: queste due paia stanno ripiegate dentro
            way = V(np.sin(b) * .070, np.cos(b) * .165, .02 * abs(np.sin(b)))
            back = V(s * .10, 0, -.34) * (1 - min(o * 1.6, 1)) if tucked else 0
            usual = places["waist"] + w @ (self.rest[name] - self.rest["waist"])
            swing = (-165 * (1 - min(o * 1.6, 1)) if tucked else 0) + 62 * max(o, 0) + 30 * min(o, 0)
            fan = np.cos(b) * 26 * o        # quelle alte salgono, quelle basse scendono
            put(name, w @ M @ turn(-fan, s * swing, 0) @ M.T, usual + w @ M @ (way * o + back))
        for name, b in (("lipT", 0.), ("lipB", np.pi)):
            usual = places["waist"] + w @ (self.rest[name] - self.rest["waist"])
            put(name, w, usual + w @ M @ V(0, np.cos(b) * .165, 0) * act.open)
        for k, (down, side) in act.beasts.items():
            put("beast%d" % k, w @ M @ turn(down, side, 0) @ M.T)

    def bend(self, a, b, l1, l2, pole):
        """Il gomito (o il ginocchio) fra a e b dalla parte di pole; l'osso sotto può allungarsi un po'."""
        d = b - a
        far = np.linalg.norm(d)
        longer = np.clip((far - l1 + .03) / l2, 1., STRETCH)
        self.stretched = max(self.stretched, longer)
        l2 = l2 * longer
        near = np.clip(far, abs(l1 - l2) + .03, l1 + l2 - .004)
        self.missed = max(self.missed, abs(near - far))
        u = d / far
        x = (l1 * l1 - l2 * l2 + near * near) / (2 * near)
        h = np.sqrt(max(l1 * l1 - x * x, 0))
        return a + u * x + unit(pole - u * (pole @ u)) * h, a + u * near

    def leg(self, foot, q, s, put, turns, places):
        r = self.rest
        thigh, shin, ankle = (r[n + q] for n in ("thigh", "shin", "foot"))
        at = ankle if foot.at is None else V(*foot.at)
        hip = places["hips"] + turns["hips"] @ (thigh - r["hips"])
        flat = unit(ankle - thigh)
        bent = (shin - thigh) - flat * ((shin - thigh) @ flat)
        spin = turn(0, foot.yaw * s, 0)
        knee, at = self.bend(hip, at, np.linalg.norm(shin - thigh), np.linalg.norm(ankle - shin), spin @ bent)
        n0, n1 = np.cross(shin - thigh, ankle - shin), np.cross(knee - hip, at - knee)
        put("thigh" + q, frame(knee - hip, n1) @ frame(shin - thigh, n0).T)
        put("shin" + q, frame(at - knee, n1) @ frame(ankle - shin, n0).T, knee)
        put("foot" + q, spin @ turn(foot.pitch), at)
        h = self.c.hands["foot" + q]
        axis = turns["foot" + q] @ np.cross(h["y"], h["z"])
        put("toes" + q, spin_about(axis, foot.grip) @ turns["foot" + q])
        put("toeTips" + q, spin_about(axis, foot.grip * 1.4) @ turns["toes" + q])

    def arm(self, hand, q, s, put, turns, places):
        r = self.rest
        clav, arm, fore, wrist = (r[n + q] for n in ("clav", "arm", "fore", "hand"))
        h = self.c.hands["hand" + q]
        z = unit(hand.way)
        y = unit(hand.back - z * (hand.back @ z))
        goal = np.stack([np.cross(y, z) * -s, y, z], 1)
        held = goal @ np.stack([h["x"], h["y"], h["z"]], 1).T
        l1, l2, up = np.linalg.norm(fore - arm), np.linalg.norm(wrist - fore), turns["upper"]
        blade = np.eye(3)
        for _ in range(3):      # la scapola segue un po' il gomito
            top = places["upper"] + up @ (clav - r["upper"] + blade @ (arm - clav))
            elbow, end = self.bend(top, hand.at, l1, l2, hand.pole)
            whole = between(fore - arm, up.T @ (elbow - top))
            angle = np.degrees(np.arccos(np.clip((np.trace(whole) - 1) / 2, -1, 1)))
            blade = mix(np.eye(3), whole, min(.25, 22 / max(angle, 1e-6)))
        n0, n1 = np.cross(fore - arm, wrist - fore), np.cross(elbow - top, end - elbow)
        upper = frame(elbow - top, n1) @ frame(fore - arm, n0).T
        lower = frame(end - elbow, n1) @ frame(wrist - fore, n0).T
        self.twists = getattr(self, "twists", {})
        self.twists[q] = twist((up @ blade).T @ upper, unit(fore - arm)), twist(lower.T @ held, unit(wrist - fore))
        lower = lower @ spin_about(unit(wrist - fore), self.twists[q][1] * SHARED)
        put("clav" + q, up @ blade)
        put("arm" + q, upper)
        put("fore" + q, lower, elbow)
        put("hand" + q, held, end)
        axis, x = np.cross(y, z), goal[:, 0]
        for k, name in enumerate(bones.FINGERS):
            a = (.098, .035, -.030, -.092)[k] * 2.1
            aside = np.degrees(np.arctan(a * hand.spread) - np.arctan(a * 1.35))
            first, second = hand.bends[k]
            put(name + q, spin_about(axis, first - REST_BENDS[0]) @ spin_about(unit(np.cross(z, x)), aside) @ held)
            put(name + "Tip" + q, spin_about(axis, second - REST_BENDS[1]) @ turns[name + q])
        rest = goal @ unit(V(.85, -.22, .50))
        to = goal @ unit(hand.thumb)
        put("thumb" + q, between(rest, to) @ held)
        put("thumbTip" + q, spin_about(unit(np.cross(to, -y)), hand.close) @ turns["thumb" + q])

    def cord(self, act, put, turns, places):
        """Il guinzaglio, da dove esce dai giri del polso a dove gli si dice."""
        n = parts.LEASH_BONES
        start = places["foreR"] + turns["foreR"] @ (self.c.leash_from - self.rest["foreR"])
        road = [start] + [V(*p) for p in act.leash]
        if act.held:
            at, Z, r = self.c.hers
            road.append(places["hers"] + turns["hers"] @ (Z @ V(-.05, .02 - 2 * r, .03)))
        road = curve(road, 160)
        s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(road, axis=0), axis=1))]
        at = np.stack([np.interp(np.linspace(0, s[-1], n + 1), s, road[:, k]) for k in range(3)], 1)
        self.leash_long = s[-1]
        world = np.eye(3)
        for k in range(n + 1):
            t = unit(at[min(k + 1, n)] - at[min(k + 1, n) - 1])
            world = between(world @ V(1, 0, 0), t) @ world
            put("leash%d" % (k + 1), world, at[k])


BREATH = 3.2        # quanto dura un respiro


def wave(t, phase=0., times=1): return np.sin(2 * np.pi * (t * times / BREATH + phase))


def glances(a, t, far):
    """I musi non guardano tutti insieme: ognuno si volta quando gli va."""
    for k in range(1, len(body.BEASTS) + 1):
        a.beasts[k] = far * .5 * wave(t, k * .37), far * wave(t, k * .61)


# I teli di lato stanno un po' indietro, se no le cosce li bucano.
SPREAD = ("cape1", "cape2", "cape4", "cape5")


def calm(t=0.):
    """Prima di metà vita: una mano tiene aperta la pancia, l'altra si spinge il collo dentro. Il collo non smette mai di spingere."""
    a = Act()
    push, breath = wave(t, 0., 2), wave(t)
    a.waist, a.chest, a.upper = (.8 * breath, 0, .5 * push), (-1.2 * breath, 0, 0), (.8 * breath, 0, -.6 * push)
    a.neck = [(-.04, 3.27, .50), (.24, 3.18, .90), (.66, 2.80, 1.08), (.84, 2.30, 1.02), (.72, 1.94, .78), (.45, 1.77, .42), (.22, 1.77, .02), (.12, 1.83, -.42), (.02, 1.85, -.95)]
    sway = [(0, 0, 0), (.01, .02, .01), (.02, .035, 0), (.01, .03, -.02), (-.03, 0, -.035), (-.03, 0, -.045), (-.02, 0, -.05), (0, .01, -.05), (0, 0, -.05)]
    a.neck = [V(*p) + V(*q) * push for p, q in zip(a.neck, sway)]
    shove = V(-.03, .01, -.035) * push
    # la presa è stata cercata per tentativi, perché le dita tocchino il collo senza entrarci
    grip = .6 * push
    a.hands["L"] = Hand(V(1.094, 2.001, 1.117) + shove, (-.996, .08, -.041), (-.10, .146, .983), (.86, -.02, .11), [(9, 65 + grip), (19, 38 + grip), (18, 36 + grip), (15, 44 + grip)], 1.43, (.84, -.47, .23), 20.6)
    a.hands["R"] = Hand((-.92 - .012 * breath, 1.815, .02), (.86, -.02, -.34), (-.20, .16, 1), (-.94, -.23, .50), [(4, 34), (6, 34), (8, 36), (6, 32)], .60, (.85, -.05, .50))
    a.open = .05 + .05 * breath
    a.claws = {"claw6L": .30 + .05 * breath, "claw3L": .42 + .05 * breath, "claw3R": .48 + .05 * breath, "claw6R": .55 + .05 * breath}
    a.leash = [(-.66, 1.66 + .012 * push, .16), (-.42, 1.50 + .02 * push, .16), (-.20, 1.60, -.10), (-.10, 1.78, -.60)]
    a.capes = {k: (14, 0, 0) for k in SPREAD}
    glances(a, t, 11)
    return a


def out(t=0.):
    """Dopo metà vita: la testa è fuori, col collare di lei fra i denti; una mano a terra, l'altra tiene il guinzaglio."""
    a = Act()
    breath, late = wave(t), wave(t, -.14)
    a.waist, a.chest, a.upper = (.8 * breath, 0, -2), (-9 - 1.2 * breath, 0, -2), (-6, 0, 0)
    a.move = V(.04, -.20 + .012 * breath, .05)
    a.neck = [(.12, 3.62, .30), (.26, 4.12, .46), (.32, 4.54, .80), (.18, 4.52, 1.24), (-.02, 4.04, 1.42), (-.08, 3.62, 1.32)]
    a.neck = [V(*p) + V(.05 * late, .02 * breath, .02 * late) * k / 5 for k, p in enumerate(a.neck)]
    a.head = turn(1.5 * breath, 3 * late, 2 * late) @ parts.HEAD_AFTER
    a.jaw = .6 * wave(t, 0., 6)     # il collare trema fra i denti
    a.open = 1. + .07 * breath
    a.hands["L"] = Hand((2.0, .25, .45), (.22, -.12, 1), (0, 1, .12), (.9, .1, -.5), (-14, 12), 1.35, (.95, .12, .42))
    a.hands["R"] = Hand((-.98 + .02 * late, 2.02 + .015 * breath, 1.40), (.62, .42, .55), (-.35, .10, .90), (-.9, -.2, -.4), (30, 62), 1.0, (.6, -.7, .4), 30)
    a.leash, a.held = [(-.92, 2.02, 1.46), (-.80, 2.11, 1.64), (-.50, 2.12, 1.70)], True
    a.capes = {k: (22, 0, 0) for k in SPREAD}
    glances(a, t, 16)
    return a


# Nome: (posa nel tempo, quanto dura, se gira in tondo).
CLIPS = dict(calm=(calm, BREATH, True), out=(out, BREATH, True))


def make(rig, name):
    """Le pose di un movimento, e cosa non torna: quanto manca alle mani e ai piedi, quanto si stirano."""
    act, long, _loop = CLIPS[name]
    poses, missed, stretched = [], 0., 1.
    for i in range(int(round(long * FPS)) + 1):
        poses.append(rig.solve(act(i / FPS)))
        missed, stretched = max(missed, rig.missed), max(stretched, rig.stretched)
    return poses, missed, stretched
