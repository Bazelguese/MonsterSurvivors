"""Come sta e si muove il Cercatore: una posa riempie un Act (dove stanno bacino, piedi e mani, che strada fanno collo e guinzaglio,
quanto è aperta la pancia) e Rig.solve trova le ossa. Mai angoli di gambe e braccia a mano. Misure del modello, dal terreno."""
import copy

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
CAPE_BACK = (14, 14, 0, 14, 14)     # i teli di lato stanno un po' indietro, se no le cosce li bucano
STRETCH = 1.15      # quanto può allungarsi un avambraccio, se serve
TWISTED = 235.      # di quanti gradi può avvitarsi il collo da un capo all'altro
LOOSE = .10         # di quanto scende la mandibola quando si sgancia
GULP = .085         # quanto collo ingrossa un boccone, in parte della sua lunghezza
TIGHT, EASED = .42, 160         # il raggio della curva più stretta che il collo sa fare; quante volte la si distende
OUTSIDE, SHOULDERS = .95, .56       # da quanto lontano dalla pancia la testa è fuori; quanto sono grosse le spalle col cappotto
JOINT_TURN, CLOTH_TURN = 11., 13.        # di quanti gradi al più gira in un fotogramma un ginocchio, o un telo
CAPE_LONG, HEM_LONG, LEG_FAT = .95, .85, .36       # quanto sono lunghi i teli, e a quanto stanno dal mezzo di una gamba
RAG_LONG = .64      # quanto sono lunghi i brandelli ai fianchi
SPIKE = .29         # quanto deve stare alto un gomito o un ginocchio: lì ha una spina
REST_BENDS = (8, 26)


def between_roads(a, b, k):
    """Un collo a metà fra due strade: ogni tratto gira da un verso all'altro. Mescolando i punti passerebbe piegato in due su se stesso."""
    if k <= 0 or k >= 1:
        return b if k >= 1 else a
    da, db = np.diff(a, axis=0), np.diff(b, axis=0)
    la, lb = np.linalg.norm(da, axis=1), np.linalg.norm(db, axis=1)
    ua, ub = da / la[:, None], db / lb[:, None]
    wide = np.arccos(np.clip((ua * ub).sum(1), -.985, 1))
    s = np.maximum(np.sin(wide), 1e-4)
    way = (ua * np.sin((1 - k) * wide)[:, None] + ub * np.sin(k * wide)[:, None]) / s[:, None]
    way = np.where(wide[:, None] < .02, ua * (1 - k) + ub * k, way)
    way /= np.maximum(np.linalg.norm(way, axis=1), 1e-6)[:, None]
    out = np.vstack([np.zeros(3), np.cumsum(way * (la * (1 - k) + lb * k)[:, None], 0)]) + a[0] * (1 - k) + b[0] * k
    share = np.linspace(0, 1, len(out))[:, None]
    return out + (a[-1] * (1 - k) + b[-1] * k - out[-1]) * share * share * (3 - 2 * share)


def supple(fine):
    """Un collo non si piega a spigolo: dove la curva è più stretta di TIGHT si distende, e il collo si accorcia (rientra nel bavero)."""
    p, n = fine.copy(), len(fine)
    free = np.clip(np.minimum((np.arange(n) - 2) / 4., (n - 1 - np.arange(n)) / 2.), 0, 1)[1:-1, None]      # il bavero lo tiene, la nuca no
    for _ in range(EASED):
        step = np.linalg.norm(np.diff(p, axis=0), axis=1)
        bow = p[2:] - 2 * p[1:-1] + p[:-2]
        h = np.maximum((step[1:] + step[:-1]) / 2, 1e-4)
        tight = np.clip(np.linalg.norm(bow, axis=1) / (h * h) * TIGHT - .8, 0, 1)
        tight = np.convolve(np.pad(tight, 3, "edge"), np.hanning(9)[1:-1] / np.hanning(9).sum(), "valid")
        p[1:-1] += .45 * tight[:, None] * free * bow
    return p


class Mix:
    """A metà fra due cose dello stesso genere (due mani, due strade del collo...), ognuna risolta per conto suo."""

    def __init__(self, a, b, k): self.a, self.b, self.k = a, b, k


def settled(one, act):
    """Certe strade del collo si decidono solo quando si sa com'è messo il busto: sono funzioni della posa."""
    if isinstance(one, Mix):
        return Mix(settled(one.a, act), settled(one.b, act), one.k)
    if isinstance(one, Wave):
        return Wave([(s, settled(n, act)) for s, n in one.parts])
    return one(act) if callable(one) else one


def blend(a, b, k):
    return a if k <= 0 or a is b else b if k >= 1 else Mix(a, b, k)


class Wave:
    """Il collo non si muove tutto insieme: la base comincia, e la testa arriva per ultima. parts: [(a che punto del collo, com'è lì)]."""

    def __init__(self, parts): self.parts = parts


class Hand:
    """at: il polso; way: dove puntano le dita; back: verso del dorso; pole: da che parte sta il gomito (dal mezzo del braccio).
    bends: quanto piega ogni dito (base, punta), uno per tutti o quattro; spread: quanto sono larghe; thumb: verso del pollice
    nella mano (verso il pollice, dorso, dita), e quanto si chiude."""

    def __init__(self, at, way, back, pole, bends=REST_BENDS, spread=1.35, thumb=(.85, -.22, .50), close=0.):
        self.at, self.way, self.back, self.pole = V(*at), V(*way), V(*back), V(*pole)
        self.bends = [bends] * 4 if np.ndim(bends) == 1 else list(bends)
        self.spread, self.thumb, self.close = spread, V(*thumb), close
        self.ride, self.ref = None, None

    def tied(self, ride, ref=None):
        """Segue il busto: 0 le spalle, 1 la pancia. I suoi punti sono scritti com'erano col busto di ref (None = dritto)."""
        self.ride, self.ref = ride, ref
        return self


class Foot:
    """at: la caviglia (None = dov'è scolpita); yaw: girato in fuori; pitch: la punta in giù; grip: quanto stringe la terra;
    knee: da che parte sta il ginocchio (None = com'è scolpito)."""

    def __init__(self, at=None, yaw=0., pitch=0., grip=0., knee=None):
        self.at, self.yaw, self.pitch, self.grip, self.knee = at, yaw, pitch, grip, knee


class Neck:
    """La strada del collo: punti dopo la base. ride: quanto ognuno segue la pancia (1) o le spalle (0); None = fermi nel mondo.
    head: com'è girata la testa (None = segue il collo); free: la testa è girata nel mondo anche se il collo segue il busto."""

    def __init__(self, points, ride=None, ref=None, head=None, free=False):
        self.points, self.ride, self.ref, self.head, self.free = [V(*p) for p in points], ride, ref, head, free


class Cord:
    """Il guinzaglio. points: la strada dopo il polso, che segue la pancia (ride) o no; end: dove finisce ("hers" = il collare di
    lei, o un punto); slack: quanto pende fra l'ultimo punto e la fine."""

    def __init__(self, points=(), ride=None, ref=None, end=None, slack=1.):
        self.points, self.ride, self.ref, self.end, self.slack = [V(*p) for p in points], ride, ref, end, slack


class Ring:
    """Il collare di lei. on: "teeth" (fra i denti), "L"/"R" (in una mano), "neck" (attorno al collo, a che punto: along),
    "world". at e turned: rispetto a chi lo porta; open: di quanti gradi è aperta ogni metà. taken: (posa, collare), per una mano:
    lo tiene com'era in quella posa, quando l'ha preso."""

    def __init__(self, on="teeth", at=(0, 0, 0), turned=None, open=0., along=.3, taken=None):
        self.taken = taken
        self.on, self.at, self.turned, self.open, self.along = on, V(*at), np.eye(3) if turned is None else turned, open, along


class Prey:
    """Chi ha preso: un osso senza pelle, a cui il gioco attacca il mostro. on: "world", "L", "waist" o "head" (nella bocca); size: quanto è grande (si
    strizza per passare dalla bocca, e nel collo non si vede)."""

    def __init__(self, on="world", at=(0, 0, 0), turned=None, size=1.):
        self.on, self.at, self.turned, self.size = on, V(*at), np.eye(3) if turned is None else turned, size


class Act:
    def __init__(self):
        self.move, self.hips, self.waist, self.chest, self.upper = V(0, 0, 0), (0, 0, 0), (0, 0, 0), (0, 0, 0), (0, 0, 0)
        self.neck = None            # un Neck
        self.roll = 0.              # di quanto si avvita, da metà in su
        self.jaw = 0.
        self.gulps = []             # i bocconi nel collo: [(a che punto, 0 le spalle e 1 la bocca; quanto lo ingrossano)]
        self.hers = Ring()
        self.prey = Prey()
        self.hands, self.feet = {}, {"L": Foot(), "R": Foot()}
        self.open = 0.              # la pancia: 0 chiusa dalle costole, 1 spalancata
        self.swell = 0.             # quanto si gonfia in fuori
        self.claws = {}             # una costola per conto suo: {nome: quanto è aperta}
        self.leash = Cord()
        self.beasts = {}            # dove guarda ogni muso: {numero: (giù, di lato)}
        self.turned = None          # dove guarda la testa, sopra a tutto il resto (rotazione nel mondo)


TRUNK = ("hips", "waist", "chest", "upper")


class Rig:
    def __init__(self, m, clay, center):
        """center: di quanto il modello è spostato dalla scultura. Qui si ragiona nelle misure della scultura."""
        self.m, self.c = m, clay
        self.rest = {n: p + (center if n != "root" else 0) for n, p in zip(m.names, m.rest)}
        self.dad = {n: m.names[p] for n, p in zip(m.names, m.parents) if p >= 0}
        self.missed, self.stretched = 0., 1.
        self.refs = {}
        self.unwound = False    # vero se in questa posa il collo si è rimesso dritto di un giro: lo dice al gioco l'osso unwind
        self.flow = None        # come si stanno muovendo le cose che pendono; None = ferme dove devono stare

    def trunk(self, act):
        """Bacino e busto di una posa: (rotazioni, posti). None = dritto, com'è scolpito."""
        r, turns, places = self.rest, {}, {}
        for dad, name in zip((None,) + TRUNK, TRUNK):
            own = turn(*getattr(act, name)) if act is not None else np.eye(3)
            turns[name] = own if dad is None else turns[dad] @ own
            places[name] = r[name] + (act.move if act is not None else 0) if dad is None else places[dad] + turns[dad] @ (r[name] - r[dad])
        return turns, places

    def carried(self, p, ride, ref, turns, places):
        """Un punto che segue il busto, e di quanto gira con lui."""
        if id(ref) not in self.refs:
            self.refs[id(ref)] = ref, self.trunk(ref)
        t0, p0 = self.refs[id(ref)][1]
        ends = [(places[n] + turns[n] @ t0[n].T @ (p - p0[n]), turns[n] @ t0[n].T) for n in ("upper", "waist")]
        return ends[0][0] * (1 - ride) + ends[1][0] * ride, mix(ends[0][1], ends[1][1], ride)

    def road(self, neck, turns, places):
        """I punti del collo, nel mondo."""
        if isinstance(neck, Wave):
            roads, at = [self.road(n, turns, places) for _s, n in neck.parts], [s for s, _n in neck.parts]
            along = np.linspace(0, 1, len(roads[0]))
            return sum(np.interp(along, at, np.eye(len(at))[k])[:, None] * r for k, r in enumerate(roads))
        if isinstance(neck, Mix):
            a, b = self.road(neck.a, turns, places), self.road(neck.b, turns, places)
            return between_roads(a, b, neck.k)
        base = places["upper"] + turns["upper"] @ (self.rest["neck1"] - self.rest["upper"])
        pts = neck.points if neck.ride is None else [self.carried(p, w, neck.ref, turns, places)[0] for p, w in zip(neck.points, neck.ride)]
        fine = curve(np.vstack([base[None], np.array(pts, float)]), 240)
        fine = self.clear(fine, turns, places)
        s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(fine, axis=0), axis=1))]
        return np.stack([np.interp(np.linspace(0, s[-1], body.JOINTS * 4 + 1), s, fine[:, k]) for k in range(3)], 1)

    def clear(self, fine, turns, places):
        """Il collo che è fuori gira attorno alle spalle e al bavero, e la testa ancora più larga: mai attraverso."""
        if np.linalg.norm(fine[-1] - places["waist"] - turns["waist"] @ (self.rest["gut"] - self.rest["waist"])) < OUTSIDE:
            return fine
        a, b = places["chest"], fine[0] + turns["upper"] @ body.NECK_WAY * .34      # fin dove arriva il bavero
        for _ in range(2):
            x = np.clip((fine - a) @ (b - a) / ((b - a) @ (b - a)), 0, 1)[:, None]
            gap = fine - a - (b - a) * x
            far = np.linalg.norm(gap, axis=1)
            along = np.linspace(0, 1, len(fine))
            wide = np.interp(along, (.30, .50, .86, 1.), (0., SHOULDERS, SHOULDERS, SHOULDERS + .30))
            push = np.maximum(wide - far, 0)
            push = np.convolve(np.pad(push, 24, "edge"), np.hanning(49) / np.hanning(49).sum(), "valid")
            fine = fine + gap / np.maximum(far, 1e-6)[:, None] * push[:, None]
        return fine

    def faced(self, neck, usual, turns, places):
        """Com'è girata la testa."""
        if isinstance(neck, Wave):
            return self.faced(neck.parts[-1][1], usual, turns, places)
        if isinstance(neck, Mix):
            return mix(self.faced(neck.a, usual, turns, places), self.faced(neck.b, usual, turns, places), neck.k)
        if neck.head is None:
            return usual
        return neck.head if neck.free or neck.ride is None else self.carried(V(0, 0, 0), neck.ride[-1], neck.ref, turns, places)[1] @ neck.head

    def gripped(self, hand, s, turns, places):
        """Una mano, nel mondo: (polso, com'è girata, gomito, dita, quanto larghe, pollice, quanto chiuso)."""
        if isinstance(hand, Mix):
            a, b, k = self.gripped(hand.a, s, turns, places), self.gripped(hand.b, s, turns, places), hand.k
            mid = [x * (1 - k) + y * k for x, y in zip(a, b)]
            mid[1] = mix(a[1], b[1], k)
            mid[2] = unit(mid[2])
            return mid
        at, T = (hand.at, np.eye(3)) if hand.ride is None else self.carried(hand.at, hand.ride, hand.ref, turns, places)
        z = unit(T @ hand.way)
        back = T @ hand.back
        y = unit(back - z * (back @ z))
        return [at, np.stack([np.cross(y, z) * -s, y, z], 1), unit(T @ hand.pole), np.array(hand.bends, float), hand.spread, hand.thumb, hand.close]

    def solve(self, act):
        """La posa: {osso: (rotazione, spostamento)}."""
        r, out = self.rest, {}
        self.missed, self.stretched = 0., 1.
        turns, places = {"root": np.eye(3)}, {"root": V(0, 0, 0)}

        def put(name, world, at=None):
            dad = self.dad[name]
            usual = places[dad] + turns[dad] @ (r[name] - r[dad])
            at = usual if at is None else at
            turns[name], places[name] = world, at
            back = np.linalg.inv(turns[dad]) if dad[:3] == "fat" else turns[dad].T
            out[name] = (back @ world, back @ (at - usual))

        t, p = self.trunk(act)
        for name in TRUNK:
            put(name, t[name], p[name])
        self.neck(act, put, turns, places)
        self.tags(put, turns, places)
        self.gut(act, put, turns, places)
        for q, s in SIDES:
            self.leg(act.feet[q], q, s, put, turns, places)
            self.arm(self.gripped(act.hands[q], s, turns, places), q, s, put, turns, places)
        self.collar(act.hers, put, turns, places)
        self.held(act.prey, put, turns, places)
        out["unwind"] = np.eye(3), V(float(self.unwound and self.flow is not None), 0, 0)
        self.drape(put, turns, places)
        self.cord(act, put, turns, places)
        self.turns, self.places = turns, places
        return out

    def neck(self, act, put, turns, places):
        n, t0 = body.JOINTS, body.NECK_WAY
        up0 = self.c.neck[3]
        act.neck = settled(act.neck, act)
        way = self.road(act.neck, turns, places)
        fine = supple(way)
        s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(fine, axis=0), axis=1))]
        at = np.stack([np.interp(np.linspace(0, s[-1], n + 1), s, fine[:, k]) for k in range(3)], 1)
        self.neck_long = s[-1]
        M = self.c.head[1]
        R0 = np.stack([t0, up0, np.cross(t0, up0)], 1)
        ways = [unit(at[k + 1] - at[k]) for k in range(n)]
        up, before = turns["upper"] @ up0, turns["upper"] @ t0
        for t in ways:
            up = between(before, t) @ up
            up, before = unit(up - t * (up @ t)), t
        end = np.stack([t, up, np.cross(t, up)], 1) @ R0.T
        face = self.faced(act.neck, end @ M, turns, places)
        face = face if act.turned is None else act.turned @ face
        roll = act.roll + twist(end.T @ face @ M.T, t0)     # la testa girata si porta dietro il collo, un po' per osso
        if self.flow is not None:       # mezzo giro da una parte o dall'altra è lo stesso per la testa, ma non per il collo: resta da dov'era
            roll += 360 * np.round((self.flow.get("roll", roll) - roll) / 360)
            # attorcigliato più di così si rimette dritto in un fotogramma, mentre la testa corre: lì non si vede
            runs = np.linalg.norm(at[n] - self.flow.get("head", at[n]))
            self.unwound = abs(roll) > TWISTED and runs > .07 or abs(roll) > TWISTED + 90
            if self.unwound:
                roll -= 360 * np.sign(roll)
            self.flow["roll"], self.flow["head"] = roll, at[n]
        up, before = turns["upper"] @ up0, turns["upper"] @ t0
        for k in range(n):
            t = unit(at[k + 1] - at[k])
            up = between(before, t) @ up
            up, before = unit(up - t * (up @ t)), t
            u = spin_about(t, roll * np.clip((k + 1 - n * .25) / (n * .75), 0, 1)) @ up
            put("neck%d" % (k + 1), np.stack([t, u, np.cross(t, u)], 1) @ R0.T, at[k])
            put("fat%d" % (k + 1), turns["neck%d" % (k + 1)] * self.fatter(act, k))
        put("head", face @ M.T, at[n])
        # spalancandosi la mandibola si sgancia, e scende
        usual = at[n] + turns["head"] @ (self.rest["jaw"] - self.rest["head"])
        put("jaw", turns["head"] @ spin_about(M[:, 0], act.jaw), usual - turns["head"] @ M @ V(0, 1, -.35) * LOOSE * np.clip((act.jaw - 14) / 30, 0, 1))

    def fatter(self, act, k):
        """Di quante volte è più grosso il collo in quel pezzo, per i bocconi che ci passano."""
        here = (k + .5) / body.JOINTS
        room = np.clip((here - .03) / .16, 0, 1)        # sotto il bavero non c'è posto
        return 1 + max([size * np.exp(-((here - at) / GULP) ** 2) for at, size in act.gulps] + [0.]) * room

    def collar(self, ring, put, turns, places):
        """Il collare di lei, dovunque sia."""
        at, T, wide = self.worn(ring, turns, places)
        r = self.c.hers[2]
        # se tocca terra si corica in avanti, appeso al suo punto in alto
        low = lambda a: min((at - (spin_about(T[:, 0], -a) @ T)[:, 1] * (2 * r + more))[1] for more in (.02, .24)) - .035
        if low(0.) < 0:
            a, b = 0., 115.
            for _ in range(14):
                mid = (a + b) / 2
                a, b = (mid, b) if low(mid) < 0 else (a, mid)
            T = spin_about(T[:, 0], -b) @ T
            at = at + V(0, max(-low(0.), 0) if b > 114 else 0, 0)
        put("hers", T @ self.c.hers[1].T, at)
        z = T[:, 2]
        for q, s in SIDES:
            put("hers" + q, spin_about(z, -s * wide) @ turns["hers"])

    def worn(self, ring, turns, places):
        """(il suo punto in alto, com'è girato, quanto è aperto)"""
        if isinstance(ring, Mix):
            a, b, k = self.worn(ring.a, turns, places), self.worn(ring.b, turns, places), ring.k
            return a[0] * (1 - k) + b[0] * k, mix(a[1], b[1], k), a[2] * (1 - k) + b[2] * k
        Z = self.c.hers[1]
        if ring.on == "teeth":
            usual = places["head"] + turns["head"] @ (self.rest["hers"] - self.rest["head"])
            return usual + ring.at, turns["head"] @ Z @ ring.turned, ring.open
        if ring.on in ("L", "R"):
            T = self.palm(ring.on, turns)
            if ring.taken is not None:
                return self.gripping(ring, T, places)
            return places["hand" + ring.on] + T @ ring.at, T @ ring.turned, ring.open
        if ring.on == "neck":
            k = ring.along * body.JOINTS
            i, f = int(k), k - int(k)
            here = places["neck%d" % (i + 1)] * (1 - f) + places["neck%d" % (i + 2)] * f
            return here + ring.at, ring.turned, ring.open
        return ring.at, ring.turned, ring.open

    def gripping(self, ring, T, places):
        if id(ring) not in self.refs:
            then = copy.copy(self)
            then.flow = None
            pose = copy.copy(ring.taken[0])
            pose.hers = ring.taken[1]
            then.solve(pose)
            H, h, (at, R, _o) = then.palm(ring.on, then.turns), then.places["hand" + ring.on], then.worn(pose.hers, then.turns, then.places)
            self.refs[id(ring)] = ring, (H.T @ (at - h), H.T @ R)
        at, R = self.refs[id(ring)][1]
        return places["hand" + ring.on] + T @ at, T @ R, ring.open

    def held(self, prey, put, turns, places):
        at, T, size = self.where(prey, turns, places)
        put("prey", T * max(size, .02), at)

    def where(self, prey, turns, places):
        if isinstance(prey, Mix):
            a, b = self.where(prey.a, turns, places), self.where(prey.b, turns, places)
            return a[0] * (1 - prey.k) + b[0] * prey.k, mix(a[1], b[1], prey.k), a[2] * (1 - prey.k) + b[2] * prey.k
        if prey.on == "world":
            return prey.at, prey.turned, prey.size
        if prey.on in ("L", "R"):
            T = self.palm(prey.on, turns)
            M = T @ prey.turned
            if np.linalg.det(M) < 0:      # il palmo della sinistra è specchiato: chi è in mano no
                M = M * np.array([-1, 1, 1])
            return places["hand" + prey.on] + T @ prey.at, M, prey.size
        if prey.on == "head":       # contato dalla bocca
            at, M, size = self.c.head
            return places["head"] + turns["head"] @ (at + M @ (V(0, -.15, .16) * size + prey.at) + self.rest["neck1"] - body.NECK_FROM - self.rest["head"]), np.eye(3), prey.size
        return places[prey.on] + turns[prey.on] @ (prey.at - self.rest[prey.on]), turns[prey.on] @ prey.turned, prey.size

    def palm(self, q, turns):
        """Le misure di una mano: verso il pollice, il dorso, le dita."""
        h = self.c.hands["hand" + q]
        return turns["hand" + q] @ np.stack([h["x"], h["y"], h["z"]], 1)

    def drape(self, put, turns, places):
        """I teli del cappotto e il perizoma pendono verso terra, e si appoggiano alla schiena quando lui si piega. Ci arrivano in
        ritardo: sono stoffa."""
        down, chest, low = V(0, -1, 0), turns["chest"], mix(turns["waist"], turns["hips"], .5)
        # sopra si appoggia alla schiena; da lì in giù non ha più niente sotto, e cade
        for kind, body_, more, speed, long in (("cape", mix(chest, turns["waist"], .5), 1., 9., CAPE_LONG), ("hem", low, .25, 6., HEM_LONG)):
            hung = []
            for k in range(bones.CAPES):
                a = bones.cape_at(k)
                n0 = V(np.sin(a), 0, -np.cos(a))
                rest = unit(self.rest["hem%d" % (k + 1)] - self.rest["cape%d" % (k + 1)])
                name, n = "%s%d" % (kind, k + 1), body_ @ n0
                d = unit(down * .9 + (body_ @ rest) * (.25 if more == 1. else .08))
                least = (rest @ n0) * more - (0 if more == 1. else .35)
                if d @ n < least:
                    d = unit(d + n * (least - d @ n))
                top = places[self.dad[name]] + turns[self.dad[name]] @ (self.rest[name] - self.rest[self.dad[name]])
                hung.append(self.over_legs(top, self.lazy(name, d, speed), long, n, places))
            # è un cappotto solo: un telo scostato si porta dietro i vicini
            pulled = [unit(hung[k] + .45 * sum(hung[j] for j in (k - 1, k + 1) if 0 <= j < bones.CAPES)) for k in range(bones.CAPES)]
            for k in range(bones.CAPES):
                name = "%s%d" % (kind, k + 1)
                rest = unit(self.rest["hem%d" % (k + 1)] - self.rest["cape%d" % (k + 1)])
                d = self.eased("over " + name, pulled[k], CLOTH_TURN)
                put(name, between(chest @ rest, d) @ chest @ turn(CAPE_BACK[k], 0, 0))
        for name in ("ragF", "ragB", "ragL", "ragR"):
            d = self.lazy(name, unit(down + .18 * (turns["hips"] @ down)), 9.)
            # seduto in basso, i brandelli si adagiano in fuori invece di entrare nella terra
            dad = self.dad[name]
            high = (places[dad] + turns[dad] @ (self.rest[name] - self.rest[dad]))[1]
            most = np.clip((high - .05) / RAG_LONG, .05, 1)
            if -d[1] > most:
                side = turns["hips"] @ dict(F=V(0, 0, 1), B=V(0, 0, -1), L=V(1, 0, 0), R=V(-1, 0, 0))[name[3]] + V(d[0], 0, d[2])
                d = V(0, -most, 0) + unit(side * (1, 0, 1)) * np.sqrt(1 - most ** 2)
            put(name, between(turns["hips"] @ down, d) @ turns["hips"])

    def over_legs(self, top, d, long, out, places):
        """Un telo passa sopra le gambe, mai attraverso: dove le incontra si scosta in fuori."""
        for _ in range(2):
            for q, _s in SIDES:
                for a, b in (("thigh", "shin"), ("shin", "foot")):
                    a, b = places[a + q], places[b + q]
                    for far in (.3, .55, .8, 1.):
                        p = top + d * long * far
                        x = np.clip((p - a) @ (b - a) / ((b - a) @ (b - a)), 0, 1)
                        gap = p - a - (b - a) * x
                        side = gap @ out
                        wide = np.linalg.norm(gap - out * side)
                        if wide < LEG_FAT:
                            need = np.sqrt(LEG_FAT ** 2 - wide ** 2) - side
                            if need > 0 and side > -LEG_FAT * 3:
                                d = unit(d * long * far + out * need)
        return d

    def lazy(self, name, d, speed):
        """Insegue d come una cosa che pende."""
        if self.flow is None:
            return d
        was, v = self.flow.get(name, (d, V(0, 0, 0)))
        h = 1. / FPS / 4
        for _ in range(4):
            v = v + ((d - was) * speed * speed - v * 1.1 * speed) * h
            was = was + v * h
        was = unit(was)
        self.flow[name] = was, v
        return was

    def tags(self, put, turns, places):
        """Ogni medaglietta scivola sul punto più basso del suo collare, e da lì pende verso terra."""
        down, t0, d0 = V(0, -1, 0), body.NECK_WAY, -self.c.neck[3]
        x0 = np.cross(t0, d0)
        for name, (_n, mid, belt, low) in parts.tags(self.c).items():
            hold = [(k, w[0]) for k, w in parts.along_neck(mid[None]) if w[0] > 0]
            lift = self.rest["neck1"] - body.NECK_FROM      # di quanto il modello è spostato dalla scultura
            at = sum(w * (places[k] + turns[k] @ (mid + lift - self.rest[k])) for k, w in hold)
            T = turns[max(hold, key=lambda h: h[1])[0]]
            big = np.cbrt(np.linalg.det(T))
            T = T / big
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
            put(name, world, at + d * (out * big + .010))

    def gut(self, act, put, turns, places):
        """Aprendosi le costole girano in fuori e si portano dietro il bordo."""
        M, w = body.GUT_TURN, turns["waist"]
        for k, (b, s, _l) in enumerate(self.c.claws):
            row, q = k // 2 + 1, "L" if s > 0 else "R"
            name = "claw%d%s" % (row, q)
            o = act.claws.get(name, act.open)
            tucked = row in (4, 5)
            o = max(o, 0) if tucked else o  # da chiusa, la pancia ha meno costole: queste due paia stanno ripiegate dentro
            way = V(np.sin(b) * .070, np.cos(b) * .165, .02 * abs(np.sin(b)))
            big = V(np.sin(b) * .03, np.cos(b) * .03, .11) * act.swell
            back = V(s * .10, 0, -.34) * (1 - min(o * 1.6, 1)) if tucked else 0
            usual = places["waist"] + w @ (self.rest[name] - self.rest["waist"])
            swing = (-165 * (1 - min(o * 1.6, 1)) if tucked else 0) + 62 * max(o, 0) + 30 * min(o, 0)
            fan = np.cos(b) * 26 * o        # quelle alte salgono, quelle basse scendono
            put(name, w @ M @ turn(-fan, s * swing, 0) @ M.T, usual + w @ M @ (way * o + back + big))
        for name, b in (("lipT", 0.), ("lipB", np.pi)):
            usual = places["waist"] + w @ (self.rest[name] - self.rest["waist"])
            put(name, w, usual + w @ M @ (V(0, np.cos(b) * .165, 0) * max(act.open, 0) + V(0, np.cos(b) * .03, .11) * act.swell))
        for k, (down, side) in act.beasts.items():
            put("beast%d" % k, w @ M @ turn(down, side, 0) @ M.T)

    def eased(self, name, way, most, u=None):
        """Una direzione che cambia in fretta ci arriva in più fotogrammi, al più `most` gradi l'uno: niente scatti."""
        if self.flow is None:
            return way
        was = self.flow.get(name, way)
        if u is not None:
            was = unit(was - u * (was @ u))
        angle = np.degrees(np.arccos(np.clip(was @ way, -1, 1)))
        if angle > 1e-3:
            axis = np.cross(was, way)
            if np.linalg.norm(axis) < .02:      # dalla parte opposta: una strada vale l'altra
                axis = u if u is not None else np.cross(was, V(1, 0, 0))
            way = spin_about(unit(axis), min(angle, most)) @ was
        self.flow[name] = way
        return way

    def bend(self, a, b, l1, l2, pole, name=None):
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
        across = lambda way: unit(way - u * (way @ u))
        pole = across(pole)
        if name:
            pole = self.eased(name, pole, JOINT_TURN, u)
        out = lambda more: a + u * x + across(pole + V(0, more, 0)) * h
        # la spina del gomito (o del ginocchio) non entra nella terra: si alza quanto basta
        low, high = 0., 6.
        if out(0.)[1] < SPIKE:
            for _ in range(14):
                mid = (low + high) / 2
                low, high = (mid, high) if out(mid)[1] < SPIKE else (low, mid)
            low = high
        return out(low), a + u * near

    def leg(self, foot, q, s, put, turns, places):
        r = self.rest
        thigh, shin, ankle = (r[n + q] for n in ("thigh", "shin", "foot"))
        at = ankle if foot.at is None else V(*foot.at)
        if foot.knee is not None:       # in ginocchio il piede si rovescia: a metà strada le dita guardano in giù, e ci vuole posto
            at = at + V(0, .74 * np.sin(np.radians(np.clip(foot.pitch, 0, 180))) ** .55, 0)
        hip = places["hips"] + turns["hips"] @ (thigh - r["hips"])
        flat = unit(ankle - thigh)
        bent = (shin - thigh) - flat * ((shin - thigh) @ flat)
        bent = unit(bent)
        if foot.knee is not None:
            bent = V(*foot.knee)
        # chinandosi il petto scende fra le cosce: le ginocchia gli fanno posto
        bent = bent + V(s * 1.1 * max(1 - turns["chest"][1, 1] - .10, 0), 0, 0)
        spin = turn(0, foot.yaw * s, 0)
        knee, at = self.bend(hip, at, np.linalg.norm(shin - thigh), np.linalg.norm(ankle - shin), spin @ bent, "knee" + q)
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
        want, goal, pole, bends_, spread, thumb, close = hand
        x, y, z = goal.T
        held = goal @ np.stack([h["x"], h["y"], h["z"]], 1).T
        l1, l2, up = np.linalg.norm(fore - arm), np.linalg.norm(wrist - fore), turns["upper"]
        blade = np.eye(3)
        for _ in range(3):      # la scapola segue un po' il gomito
            top = places["upper"] + up @ (clav - r["upper"] + blade @ (arm - clav))
            elbow, end = self.bend(top, want, l1, l2, pole)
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
        axis = np.cross(y, z)
        for k, name in enumerate(bones.FINGERS):
            a = (.098, .035, -.030, -.092)[k] * 2.1
            aside = np.degrees(np.arctan(a * spread) - np.arctan(a * 1.35))
            first, second = bends_[k]
            put(name + q, spin_about(axis, first - REST_BENDS[0]) @ spin_about(unit(np.cross(z, x)), aside) @ held)
            put(name + "Tip" + q, spin_about(axis, second - REST_BENDS[1]) @ turns[name + q])
        rest = goal @ unit(V(.85, -.22, .50))
        to = goal @ unit(thumb)
        put("thumb" + q, between(rest, to) @ held)
        put("thumbTip" + q, spin_about(unit(np.cross(to, -y)), close) @ turns["thumb" + q])

    def cord(self, act, put, turns, places):
        """Il guinzaglio, da dove esce dai giri del polso a dove gli si dice."""
        n = parts.LEASH_BONES
        road = self.line(act.leash, turns, places)
        s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(road, axis=0), axis=1))]
        at = np.stack([np.interp(np.linspace(0, s[-1], n + 1), s, road[:, k]) for k in range(3)], 1)
        self.leash_long = s[-1]
        world = np.eye(3)
        for k in range(n + 1):
            t = unit(at[min(k + 1, n)] - at[min(k + 1, n) - 1])
            world = between(world @ V(1, 0, 0), t) @ world
            put("leash%d" % (k + 1), world, at[k])


    def line(self, cord, turns, places):
        if isinstance(cord, Mix):
            return self.line(cord.a, turns, places) * (1 - cord.k) + self.line(cord.b, turns, places) * cord.k
        road = [places["foreR"] + turns["foreR"] @ (self.c.leash_from - self.rest["foreR"])]
        road += [p if cord.ride is None else turns["handR"] @ p + places["handR"] if cord.ride == "R" else self.carried(p, cord.ride, cord.ref, turns, places)[0] for p in cord.points]
        if cord.end is not None:
            _at, Z, r = self.c.hers
            end = places["hers"] + turns["hers"] @ (Z @ V(-.05, .02 - 2 * r, .03)) if cord.end == "hers" else V(*cord.end)
            a = road[-1]
            far = np.linalg.norm(end - a)
            left = max(parts.LEASH_LONG - np.linalg.norm(np.diff(np.array(road), axis=0), axis=1).sum(), far)
            sag = .5 * np.sqrt(max(left ** 2 - far ** 2, 0)) * cord.slack
            road += [a + (end - a) * x - V(0, sag * 4 * x * (1 - x), 0) for x in (.25, .5, .75)] + [end]
        road = curve(road, 160)
        road[:, 1] = np.maximum(road[:, 1], .03)
        return road
