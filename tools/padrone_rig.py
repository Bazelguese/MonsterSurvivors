"""Come si muove il Padrone: un movimento riempie un Act (dove stanno bacino, busto, testa, piedi e mani) e solve() trova le
gambe e le braccia; poi hang() lascia pendere quello che pende (falde, sciarpa, coda, la faccia di lui). Mai angoli delle
gambe a mano: i piedi pattinerebbero. Misure del modello, dal terreno: x di lato (L positiva), y in alto, z avanti."""
import numpy as np

from padrone_bones import palm
from padrone_proportions import between, carry
from sculpt_core import V, unit

FPS = 30
# Quanto sta sul terreno il polso di una mano di piatto, e quanto sono lunghe le dita.
PALM, FINGERS = .39, .95
SIDES = (("L", 1), ("R", -1))
# Quanto del braccio fa la scapola, e al più quanti gradi; quanto del giro della mano lo fa già il gomito.
BLADE, BLADE_MOST, SHARED = .34, 34., .5


def turn(x, y=0., z=0.):
    """In gradi: x piega avanti, y gira, z inclina di lato."""
    a, b, c = np.radians([x, y, z])
    rx = np.array([[1, 0, 0], [0, np.cos(a), -np.sin(a)], [0, np.sin(a), np.cos(a)]])
    ry = np.array([[np.cos(b), 0, np.sin(b)], [0, 1, 0], [-np.sin(b), 0, np.cos(b)]])
    rz = np.array([[np.cos(c), -np.sin(c), 0], [np.sin(c), np.cos(c), 0], [0, 0, 1]])
    return ry @ rx @ rz


def key(t, *v):
    """key(t, t0, v0, t1, v1, ...): da un valore all'altro senza scatti. I valori possono essere elenchi."""
    out = np.asarray(v[1], float)
    for i in range(2, len(v), 2):
        if t >= v[i - 2]:
            a, b = np.asarray(v[i - 1], float), np.asarray(v[i + 1], float)
            x = np.clip((t - v[i - 2]) / max(v[i] - v[i - 2], 1e-6), 0, 1)
            out = a + (b - a) * x * x * (3 - 2 * x)
    return out if out.ndim else float(out)


def mix(a, b, k):
    """A metà strada fra due rotazioni."""
    if k <= 0:
        return a
    if k >= 1:
        return b
    r = a.T @ b
    angle = np.arccos(np.clip((np.trace(r) - 1) / 2, -1, 1))
    if angle < 1e-6:
        return a
    w, v = np.linalg.eig(r)
    if angle > 3.1:
        n = np.real(v[:, np.argmin(np.abs(w - 1))])
    else:
        n = V(r[2, 1] - r[1, 2], r[0, 2] - r[2, 0], r[1, 0] - r[0, 1])
    n, angle = unit(n), angle * k
    q = np.array([[0, -n[2], n[1]], [n[2], 0, -n[0]], [-n[1], n[0], 0]])
    return a @ (np.eye(3) + np.sin(angle) * q + (1 - np.cos(angle)) * q @ q)


def frame(way, side):
    """Colonne: lungo l'osso, di lato, il terzo."""
    w = unit(way)
    s = unit(side - w * (side @ w))
    return np.stack([w, s, np.cross(w, s)], 1)


class Foot:
    """at: dove poggia (l'osso foot); lean: quanto il garretto si piega avanti; pitch: la punta in giù; yaw: girato in fuori."""

    def __init__(self):
        self.at, self.lean, self.pitch, self.yaw, self.knee = None, 0., 0., 0., 0.


class Hand:
    """Pende dal busto con tre angoli (arm, fore, hand), oppure va dove le si dice (reach), o a metà fra le due."""

    def __init__(self):
        self.arm, self.fore, self.hand = (0, 0, 0), (0, 0, 0), (0, 0, 0)
        self.k, self.at, self.pole, self.fingers, self.back = 0., None, None, None, None
        self.curl, self.tips, self.thumb = 0., 0., 0.
        self.on = "head"       # su cosa è presa: la testa, o la faccia di lui che si scolla
        self.head = 0.      # quanto il posto è preso sulla testa (com'è da ferma) e la segue
        self.next = None    # verso che altro si gira: (quanto, dita, dorso)

    def reach(self, k, at, pole, fingers, back):
        """k: quanto ci va (0-1); at: il polso; pole: da che parte sta il gomito; fingers e back: verso delle dita e del dorso."""
        self.k, self.at, self.pole, self.fingers, self.back = k, V(*at), V(*pole), V(*fingers), V(*back)


class Act:
    def __init__(self):
        self.move, self.hips, self.spine, self.chest = V(0, 0, 0), (0, 0, 0), (0, 0, 0), (0, 0, 0)
        self.neck1, self.neck2, self.head = (0, 0, 0), (0, 0, 0), (0, 0, 0)
        self.jaw, self.part, self.chatter = 0., 0., 0.        # quanto si apre, quanto si allargano le due metà, il tremito
        self.feet = {q: Foot() for q, _ in SIDES}
        self.hands = {q: Hand() for q, _ in SIDES}
        self.free = {}              # ossa che pendono, mosse apposta: {osso: angoli}
        self.face = None            # la faccia di lui dove si vuole: (quanto, posto, angoli nel mondo)
        self.peel = None            # la faccia di lui che si scolla dalla testa: (di quanto, angoli), nel verso della testa
        self.shake = 0.             # quanto si scrolla: solo per dirlo a chi pende


class Rig:
    """Il corpo di una posizione (up, down): trova le ossa di un Act."""

    def __init__(self, m, pose):
        self.m, self.pose, self.rest = m, pose, dict(zip(m.names, m.rest))
        self.dad = {n: m.names[p] for n, p in zip(m.names, m.parents) if p >= 0}
        self.missed = 0.
        # Le punte di chi pende stanno scritte come nella scultura: qui sono dove le portano le proporzioni nuove.
        self.hanging = [(names, carry(m, names[-1], tip), *how) for names, tip, *how in HANGING[pose]]

    def bend(self, a, b, l1, l2, pole, firm=True):
        """Il ginocchio (o il gomito) fra a e b, dalla parte di pole; e quanto manca per arrivarci."""
        d = b - a
        far = np.linalg.norm(d)
        near = np.clip(far, abs(l1 - l2) + .03, l1 + l2 - .004)
        if firm:        # per aria un braccio può restare corto
            self.missed = max(self.missed, abs(near - far))
        u = d / far
        x = (l1 * l1 - l2 * l2 + near * near) / (2 * near)
        h = np.sqrt(max(l1 * l1 - x * x, 0))
        return a + u * x + unit(pole - u * (pole @ u)) * h, a + u * near

    def solve(self, act):
        """La posa: {osso: (rotazione, spostamento)}, e quanto manca ai piedi e alle mani per arrivare dove devono."""
        r, turns, places = self.rest, {"root": np.eye(3)}, {"root": V(0, 0, 0)}
        out = {}
        self.missed = 0.

        def put(name, world, move=V(0, 0, 0)):
            dad = self.dad[name]
            turns[name] = world
            places[name] = places[dad] + turns[dad] @ (r[name] - r[dad] + move)
            out[name] = (turns[dad].T @ world, move)

        def local(name, angles, move=V(0, 0, 0)):
            put(name, turns[self.dad[name]] @ (angles if isinstance(angles, np.ndarray) and angles.ndim == 2 else turn(*angles)), move)

        local("hips", act.hips, act.move)
        for name in ("spine", "chest", "neck1", "neck2", "head"):
            local(name, getattr(act, name))
        if act.peel:
            local("face", act.peel[1], V(*act.peel[0]))
        for q, s in SIDES:
            local("jaw" + q, (act.jaw + act.chatter * (1 if s > 0 else -.8), act.part * s, 0))
            self.leg(act.feet[q], q, s, put, turns, places)
            self.arm(act.hands[q], q, s, put, local, turns, places)
        if act.face:
            k, at, angles = act.face
            dad = turns[self.dad["face"]]
            move = dad.T @ (V(*at) - places[self.dad["face"]]) - (r["face"] - r[self.dad["face"]])
            put("face", mix(dad, turn(*angles), k), move * k)
        for name, angles in act.free.items():
            local(name, angles)
        return out, self.missed

    def leg(self, foot, q, s, put, turns, places):
        r = self.rest
        thigh, shin, hock, ball = (r[n + q] for n in ("thigh", "shin", "hock", "foot"))
        at = ball if foot.at is None else V(*foot.at)
        spin = turn(0, foot.yaw * s, 0)
        up = spin @ turn(foot.lean) @ (hock - ball)
        hip = places["hips"] + turns["hips"] @ (thigh - r["hips"])
        ankle = at + up
        side = turns["hips"] @ V(1, 0, 0)
        # il ginocchio: avanti e un po' in fuori, com'è scolpito
        flat = unit(hock - thigh)
        bent = (shin - thigh) - flat * ((shin - thigh) @ flat)
        pole = spin @ turns["hips"] @ (unit(bent) + V(s * foot.knee, 0, 0))
        knee, ankle = self.bend(hip, ankle, np.linalg.norm(shin - thigh), np.linalg.norm(hock - shin), pole)
        n0 = np.cross(shin - thigh, hock - shin)
        n1 = np.cross(knee - hip, ankle - knee)
        n1 = n1 * np.sign(n1 @ side) if np.linalg.norm(n1) > 1e-6 else side
        n0 = n0 * np.sign(n0[0])
        put("thigh" + q, frame(knee - hip, n1) @ frame(shin - thigh, n0).T)
        put("shin" + q, frame(ankle - knee, n1) @ frame(hock - shin, n0).T)
        put("hock" + q, frame(at - ankle, spin @ V(1, 0, 0)) @ frame(ball - hock, V(1, 0, 0)).T)
        put("foot" + q, spin @ turn(foot.pitch))

    def arm(self, hand, q, s, put, local, turns, places):
        r = self.rest
        arm, fore, wrist = (r[n + q] for n in ("arm", "fore", "hand"))
        local("clav" + q, (0, 0, 0))
        for name, angles in (("arm", hand.arm), ("fore", hand.fore), ("hand", hand.hand)):
            local(name + q, V(*angles) * V(1, s, s))
        base, _long = palm(self.pose, s)
        low = places["hand" + q][1] + min((turns["hand" + q] @ base[:, 2])[1], 0) * FINGERS < 0       # le dita entrerebbero nella terra
        if hand.k > 0 or low:
            k = hand.k
            goal_at, f, b = (hand.at, unit(hand.fingers), hand.back) if k > 0 else (places["hand" + q], turns["hand" + q] @ base[:, 2], turns["hand" + q] @ base[:, 1])
            if hand.head > 0:
                h, w = turns[hand.on], hand.head
                goal_at = goal_at * (1 - w) + (places[hand.on] + h @ (goal_at - r[hand.on])) * w
                f, b = unit(f * (1 - w) + h @ f * w), unit(b * (1 - w) + h @ b * w)
            goal = facing(f, b, base)
            if hand.next:
                goal = mix(goal, facing(unit(V(*hand.next[1])), V(*hand.next[2]), base), hand.next[0])
            shoulder = places["arm" + q]
            elbow, at, held = places["fore" + q], places["hand" + q], turns["hand" + q]
            mid = (shoulder + at) / 2
            pole = unit(unit(elbow - mid) * (1 - k) + unit(hand.pole if k > 0 else elbow - mid) * k)
            l1, l2 = np.linalg.norm(fore - arm), np.linalg.norm(wrist - fore)
            now, at = mix(held, goal, k), at * (1 - k) + goal_at * k
            at[1] = max(at[1], PALM + max(-(now @ base[:, 2])[1] - .12, 0) * FINGERS)      # le dita non entrano nella terra
            if self.pose == "up":
                self.loose_arm(q, at, pole, now, k > .98, put, turns, places)
                return self.close(hand, q, base, put, turns)
            elbow, at = self.bend(shoulder, at, l1, l2, pole, k > .98)
            n0, n1 = np.cross(fore - arm, wrist - fore), np.cross(elbow - shoulder, at - elbow)
            put("arm" + q, frame(elbow - shoulder, n1) @ frame(fore - arm, n0).T)
            put("fore" + q, frame(at - elbow, n1) @ frame(wrist - fore, n0).T)
            put("hand" + q, now)
        self.close(hand, q, base, put, turns)

    def loose_arm(self, q, at, pole, held, firm, put, turns, places):
        """Il braccio di un corpo vero: la scapola lo accompagna, la spalla non si avvita su se stessa, e il giro della mano se lo
        dividono gomito e polso. held: com'è girata la mano."""
        r = self.rest
        clav, arm, fore, wrist = (r[n + q] for n in ("clav", "arm", "fore", "hand"))
        l1, l2, chest = np.linalg.norm(fore - arm), np.linalg.norm(wrist - fore), turns["chest"]
        blade, elbow = np.eye(3), None
        for _ in range(3):      # la scapola segue il gomito, e muovendosi lo sposta: tre giri bastano
            top = places["chest"] + chest @ (clav - r["chest"] + blade @ (arm - clav))
            elbow, end = self.bend(top, at, l1, l2, pole, False)
            blade = partly(between(fore - arm, chest.T @ (elbow - top)), BLADE, BLADE_MOST)
        elbow, end = self.bend(top, at, l1, l2, pole, firm)
        upper = chest @ between(fore - arm, chest.T @ (elbow - top))
        lower = between(upper @ (wrist - fore), end - elbow) @ upper
        lower = lower @ spin_about(unit(wrist - fore), twist(lower.T @ held, unit(wrist - fore)) * SHARED)
        put("clav" + q, chest @ blade)
        put("arm" + q, upper)
        put("fore" + q, lower)
        put("hand" + q, held)

    def close(self, hand, q, base, put, turns):
        # le dita si chiudono verso il palmo: attorno al lato della mano
        axis = base[:, 0]
        way = np.sign(np.cross(axis, base[:, 2]) @ -base[:, 1])
        for name, angle in (("fingers", hand.curl), ("tips", hand.tips or hand.curl * .9), ("thumb", hand.thumb)):
            put(name + q, turns[self.dad[name + q]] @ spin_about(axis * way, angle))


def twist(turned, axis):
    """Di quanti gradi una rotazione gira attorno a un asse."""
    w = 1 + np.trace(turned)
    side = V(turned[2, 1] - turned[1, 2], turned[0, 2] - turned[2, 0], turned[1, 0] - turned[0, 1]) @ axis
    angle = np.degrees(2 * np.arctan2(side, w))
    return (angle + 180) % 360 - 180


def partly(turned, share, most):
    """Una parte di una rotazione, al più di tanti gradi."""
    angle = np.degrees(np.arccos(np.clip((np.trace(turned) - 1) / 2, -1, 1)))
    if angle < 1e-3:
        return np.eye(3)
    want = most * np.tanh(angle * share / most)
    return mix(np.eye(3), turned, want / angle)


def facing(f, b, base):
    """La mano con le dita verso f e il dorso verso b; base: com'è scolpita."""
    b = unit(b - f * (b @ f))
    return np.stack([np.cross(b, f) * np.sign(np.linalg.det(base)), b, f], 1) @ base.T


def spin_about(n, degrees):
    a = np.radians(degrees)
    q = np.array([[0, -n[2], n[1]], [n[2], 0, -n[0]], [-n[1], n[0], 0]])
    return np.eye(3) + np.sin(a) * q + (1 - np.cos(a)) * q @ q


# Chi pende: ossa in fila, punta dell'ultima (misure della scultura), richiamo, freno, quanto segue il corpo (1) o la terra (0).
HANGING = dict(
    up=[(("tail1", "tail2", "tail3", "tail4"), (.05, .45, .10), 90, 9, .75), (("scarf1", "scarf2"), (.28, 2.70, .70), 70, 7, .55),
        (("flapB",), (0, .75, -.42), 60, 8, .45), (("flapFL",), (.36, .75, .16), 60, 8, .45), (("flapFR",), (-.36, .75, .16), 60, 8, .45), (("flapSL",), (.52, .75, -.17), 60, 8, .45), (("flapSR",), (-.52, .75, -.17), 60, 8, .45)],
    down=[(("tail1", "tail2", "tail3", "tail4"), (.10, .15, -.70), 90, 9, .75), (("scarf1", "scarf2"), (-.40, 1.25, 1.75), 60, 6, .35), (("face",), (.05, 1.25, 1.72), 55, 3.2, .25),
          (("flapB",), (0, .70, -1.10), 60, 8, .45), (("flapFL",), (.44, .70, 0), 60, 8, .45), (("flapFR",), (-.44, .70, 0), 60, 8, .45), (("flapSL",), (.46, .70, -.56), 60, 8, .45), (("flapSR",), (-.46, .70, -.56), 60, 8, .45)],
)
# Le falde: da che parte si aprono e chi le spinge.
FLAPS = dict(
    up=dict(flapB=((0, 0, -1), "LR", ("shin", "hock")), flapFL=((.70, 0, .72), "L", ("shin", "hock")), flapFR=((-.70, 0, .72), "R", ("shin", "hock")), flapSL=((1, 0, -.15), "L", ("shin", "hock")), flapSR=((-1, 0, -.15), "R", ("shin", "hock"))),
    down=dict(flapB=((0, 0, -1), "LR", ("shin", "hock")), flapFL=((1, 0, 0), "L", ("shin", "fore")), flapFR=((-1, 0, 0), "R", ("shin", "fore")), flapSL=((1, 0, 0), "L", ("shin", "hock")), flapSR=((-1, 0, 0), "R", ("shin", "hock"))),
)
FLOOR = .05
ASIDE = .32     # quanto la sciarpa sta scostata di lato
PUSH = 2.2      # quanto una gamba spinge la falda, oltre a quanto si sposta


def pushed(rig, name, rs, os_, tip, state):
    """Di quanto le gambe spingono in fuori una falda: la tangente dell'angolo."""
    m = rig.m
    out, sides, joints = FLAPS[rig.pose][name]
    out = unit(V(*out))
    hips = m.index("hips")
    hinge = rig.rest[name]
    most = 0.
    for q in sides:
        for bone in joints:
            for share in (.55, 1.):
                k, dad = m.index(bone + q), m.parents[m.index(bone + q)]
                was = m.rest[dad] * (1 - share) + m.rest[k] * share
                now = rs[hips].T @ (os_[dad] * (1 - share) + os_[k] * share - os_[hips]) + m.rest[hips]
                deep = hinge[1] - now[1]
                if deep > .20 and now[1] > tip[1] - .25:
                    most = max(most, ((now - was) @ out) / max(deep, .5))
    if name == "flapB":     # sotto c'è anche la coda
        for bone, end in (("tail2", "tail3"), ("tail3", "tail4"), ("tail4", None)):
            now = rs[hips].T @ (state[bone][0] - os_[hips]) + m.rest[hips]
            if hinge[1] - now[1] > .20:
                most = max(most, ((now - (rig.rest[end] if end else carry(m, "tail4", HANGING[rig.pose][0][1]))) @ out) / max(hinge[1] - now[1], .5))
    return out, most * PUSH + (.06 if most > .05 else 0.)


def hang(rig, poses, loop, wind=0., held=None):
    """Dà a ogni posa il movimento di ciò che pende. wind: quanto lo spinge indietro la corsa.
    held(numero del fotogramma, osso): quanto un osso è già messo a mano (0-1)."""
    m = rig.m
    state = {}
    once = list(range(len(poses) - 1 if loop else len(poses)))       # in un giro l'ultimo fotogramma è il primo
    warm = [0] * (0 if loop else 45) + once * (4 if loop else 1)
    last = len(warm) - len(once)
    for step, i in enumerate(warm):
        rs, os_ = m.globals_of(poses[i])
        for names, tip, pull, brake, follow in rig.hanging:
            line = [rig.rest[n] for n in names] + [V(*tip)]
            dad = m.parents[m.index(names[0])]
            base, top = rs[dad], os_[dad] + rs[dad] @ (line[0] - m.rest[dad])
            for j, name in enumerate(names):
                bone = line[j + 1] - line[j]
                long = np.linalg.norm(bone)
                want = top + unit((base @ bone) * follow + bone * (1 - follow)) * long
                at, speed, before = state.get(name, (want, V(0, 0, 0), top))
                at = at + (top - before) * .72      # chi lo regge se lo porta dietro
                for _ in range(4):
                    speed = speed + ((want - at) * pull - speed * brake + V(0, .3, -1) * wind * (.35 if name[:4] in ("scar", "face") else 1)) / FPS / 4
                    speed = speed * min(1, 5. / max(np.linalg.norm(speed), 1e-6))
                    at = at + speed / FPS / 4
                way = unit(at - top)
                if name in FLAPS[rig.pose]:
                    out, tan = pushed(rig, name, rs, os_, line[-1], state)
                    out, down = base @ out, -(base @ V(0, 1, 0))
                    way = opened(way, out, down, tan)
                if rig.pose == "up" and name[:5] == "scarf":      # pende dalla sua parte: non passa davanti alla gola
                    way = opened(way, base @ V(1, 0, 0), -(base @ V(0, 1, 0)), ASIDE)
                if top[1] + way[1] * long < FLOOR:      # tocca terra: si stende dalla parte in cui andava
                    drop = np.clip((FLOOR - top[1]) / long, -1, 1)
                    flat = way * V(1, 0, 1)
                    if name in FLAPS[rig.pose]:
                        flat = flat + out * V(1, 0, 1) * .5
                    way = unit(flat + (V(-.6, 0, .5) if name[:5] == "scarf" else V(0, 0, -.02))) * np.sqrt(1 - drop * drop) + V(0, drop, 0)
                at = top + way * long
                state[name] = (at, speed, top)
                local = between(bone, base.T @ way)
                by_hand = held(i, name) if held else 0.
                if step >= last and by_hand < 1:
                    mine = poses[i].get(name, (np.eye(3), V(0, 0, 0)))
                    poses[i][name] = (mix(local, mine[0], by_hand), mine[1])
                base = base @ local
                top = at
    return poses


def opened(way, out, down, tan):
    """La falda aperta almeno di tanto verso out."""
    now = (way @ out) / max(way @ down, .2)
    if now >= tan:
        return way
    side = np.cross(out, down)
    return unit(down + out * tan + side * (way @ side))
