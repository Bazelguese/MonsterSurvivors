"""Le ossa e i movimenti del boss in 3D (docs/superpowers/specs/2026-12-26-boss-3d-design.md, "I momenti").

Lo usa tools/boss_model.py, che li sforna. Ogni movimento è una funzione del tempo che dice dove
stanno bacino, busto, testa e mani (Look); le braccia le trova il calcolo (Pose.arm_to), così una
mano a terra resta dov'è mentre il corpo si muove. Stoffa, sciarpa e vertebre che pendono le muove
un peso (dangle), e restano sopra il terreno.

Il carattere: lento e paziente, poi di scatto. Prima di colpire si ferma sempre un attimo.

Tre ossa senza forma portano notizie al gioco (scripts/systems/boss_model.gd): "target" sta nel
punto dove il movimento colpisce o indica, "aim" sale da 0 a 1 mentre la mano ci va (lì il gioco la
porta sul bersaglio vero), "glow" da 0 a 1 mentre la massa nella gabbia si accende.
"""
import numpy as np

from model_core import axis_rot, rot, smooth

FPS = 30
STRETCH = 1.25       # quanto può allungarsi un braccio

HUNCH = axis_rot((1, 0, 0), 13)
PIVOT = np.array([0, 1.15, -.1])


def V(*a):
    return np.array(a, float)


def T(*p):
    """Dal corpo dritto al corpo chino."""
    return HUNCH @ (V(*p) - PIVOT) + PIVOT


def unit(v):
    return v / max(np.linalg.norm(v), 1e-9)


# --- Le braccia: dove stanno a riposo ----------------------------------------------------------
def leg(s, e, w, f, u=(0, 1, 0), b=(26, -30, -74), spread=1.25):
    return dict(s=s, e=e, w=w, f=f, u=u, b=b, spread=spread)


# spalla (nel corpo dritto), gomito, polso, verso della mano, dorso, pieghe delle dita.
BIG = dict(FL=leg((.17, 1.53, .00), (.66, 1.86, .34), (.50, .21, .84), (.25, -.42, 1)),
           FR=leg((-.17, 1.53, .00), (-.74, 1.64, .36), (-.80, .21, .70), (-.45, -.42, 1)),
           BL=leg((.15, 1.52, -.10), (.94, 1.98, -.40), (1.16, .21, -.22), (.9, -.42, .5)),
           BR=leg((-.15, 1.52, -.10), (-.86, 2.10, -.40), (-1.24, .21, -.36), (-1, -.42, .35)))
SMALL = dict(SL=leg((.15, 1.52, .06), T(.40, 1.22, .16), T(.17, 1.015, .335), (-1, .12, .10), (0, .15, 1), (-8, -22, -30), 1.0),
             SR=leg((-.15, 1.52, .06), T(-.40, 1.16, .16), T(-.15, .915, .325), (1, .02, .06), (0, .15, 1), (-8, -22, -30), 1.0))
ARMS = {**BIG, **SMALL}
HAND = dict(big=1.55, small=.58)
SEGMENTS = (.115, .10, .105)
# Da che parte sta il pollice: a palmo in giù è verso il corpo, come nelle mani vere.
THUMB = dict(FL=-1, BL=-1, FR=1, BR=1, SL=-1, SR=1)
# Di quanti gradi il gomito di un braccio grande può spostarsi da dove starebbe da solo.
ELBOW_FREE = 30.

HEAD = T(0, 1.90, .24)
LOOK = rot(8, 0, 0)
HEAD_SIZE = 1.34
CAGE = T(0, 1.15, -.02)


def in_head(x, y, z):
    return HEAD + V(0, .02, 0) + LOOK @ V(x, y, z) * HEAD_SIZE


def mask_point(q, v):
    """Il volto: q dal naso (0) alla tempia (1), v dalla fronte (0) al mento (1)."""
    half = .074 * np.sqrt(max(0, 1 - ((v - .44) / .585) ** 2)) ** .8
    z = .052 * np.sqrt(max(0, 1 - q * q * .93)) - .03 * (v - .4) ** 2
    nose = max(0., 1 - q / .3) ** 2
    z += .016 * nose * smooth(.36, .60, v) * (1 - smooth(.60, .66, v))
    z -= .010 * np.exp(-((q - .45) / .22) ** 2 - ((v - .43) / .09) ** 2)
    z += .005 * np.exp(-(q / .35) ** 2 - ((v - .76) / .04) ** 2)
    return q * half, .098 - .205 * v, z


def finger_base(k, i):
    """Dove nasce un dito e il verso in cui va, nella posa di riposo."""
    a = ARMS[k]
    size = HAND["small" if k in SMALL else "big"]
    f = unit(V(*a["f"]))
    u = unit(V(*a["u"]) - f * (V(*a["u"]) @ f))
    s = np.cross(u, f)
    w = np.array(a["w"], float)
    thumb = THUMB[k]
    if i == 4:
        base, angle, long = w + f * .05 * size + s * .045 * thumb * size, 62 * thumb, .80
    else:
        q = (i - 1.5) / 1.5
        base, angle, long = w + f * (.135 - .02 * abs(q)) * size - s * .045 * q * thumb * size, -17 * q * thumb * a["spread"], [1., 1.14, 1.08, .86][i]
    d = axis_rot(u, angle) @ f
    return base, d, np.cross(d, u), long * size


def finger_points(k, i):
    base, d, axis, long = finger_base(k, i)
    out = [base]
    for length, bend in zip(SEGMENTS, ARMS[k]["b"]):
        out.append(out[-1] + axis_rot(axis, bend) @ d * length * long)
    out = np.array(out)
    if k in BIG:
        out[:, 1] = np.maximum(out[:, 1], .012)
    return out


# --- Lo scheletro ------------------------------------------------------------------------------
TRAIN = [T(0, 1.655, -.12), T(0, 1.10, -.40), T(0, .60, -.56)]
RIB_Y = (1.40, 1.15, .90)


def bones():
    out = [("root", None, V(0, 0, 0)), ("aim", "root", V(0, 0, 0)), ("glow", "root", V(0, 0, 0)), ("target", "root", V(0, 0, 0)), ("hold", "root", V(0, 0, 0)), ("hips", "root", T(0, 1.15, -.10)), ("spine", "hips", T(0, 1.32, -.16)), ("neck", "spine", T(0, 1.63, .0)), ("head", "neck", HEAD + V(0, -.09, -.05)),
           ("ring", "neck", HEAD + V(0, -.10, -.17)), ("cage", "spine", CAGE), ("low0", "hips", T(0, .92, -.18)), ("low1", "low0", T(0, .64, -.07))]
    for side, s in (("L", 1), ("R", -1)):
        out.append(("mask" + side, "head", in_head(s * .072, 0, -.005)))
        x, y, z = mask_point(.47, .442)
        out.append(("eye" + side, "mask" + side, in_head(s * x, y, z)))
        for g, y in enumerate(RIB_Y):
            out.append(("rib%s%d" % (side, g), "spine", T(s * .06, y, -.20)))
        out.append(("cape" + side, "spine", T(s * .14, 1.62, -.02)))
    for k, a in ARMS.items():
        out += [("arm" + k, "spine", T(*a["s"])), ("fore" + k, "arm" + k, a["e"]), ("hand" + k, "fore" + k, a["w"])]
        for i in range(5):
            p = finger_points(k, i)
            out.append(("f%s%da" % (k, i), "hand" + k, p[0]))
            if k in BIG:
                out.append(("f%s%db" % (k, i), "f%s%da" % (k, i), p[1]))
    out += [("train0", "spine", TRAIN[0]), ("train1", "train0", TRAIN[1]), ("train2", "train1", TRAIN[2])]
    knot = HEAD + V(.07, -.145, .0)
    return out + [("tail0", "neck", knot), ("tail1", "tail0", knot + V(.0, -.17, .05))]


# --- Una posa ---------------------------------------------------------------------------------
def frame_of(way, up):
    y = unit(np.asarray(way, float))
    x = unit(np.asarray(up, float) - y * (np.asarray(up, float) @ y))
    return np.stack([x, y, np.cross(x, y)], 1)


class Pose(dict):
    """Una posa: {osso: (rotazione, spostamento)}, come la vuole Model.posed."""

    def __init__(self, m):
        super().__init__()
        self.m = m
        self.pull = {}      # quanto si è allungato ogni braccio

    def turn(self, bone, matrix):
        old = self.get(bone, (np.eye(3), np.zeros(3)))
        self[bone] = (matrix @ old[0], old[1])
        return self

    def move(self, bone, by):
        old = self.get(bone, (np.eye(3), np.zeros(3)))
        self[bone] = (old[0], old[1] + np.asarray(by, float))
        return self

    def arm_to(self, k, wrist, elbow, way, up, bends=None, spread=None, oppose=0.0, broken=False):
        """Porta il polso su wrist col gomito verso elbow: due ossa che tengono la loro misura e si
        allungano solo se il punto è troppo lontano. Il corpo deve essere già al suo posto."""
        m, a = self.m, ARMS[k]
        names = ("arm" + k, "fore" + k, "hand" + k)
        s0, e0, w0 = (m.rest[m.index(b)] for b in names)
        rs, os_ = m.globals_of(self)
        chest = m.parents[m.index(names[0])]
        base = rs[chest]
        sh = os_[chest] + base @ (s0 - m.rest[chest])
        wrist = np.asarray(wrist, float)
        upper, fore = np.linalg.norm(e0 - s0), np.linalg.norm(w0 - e0)
        reach = np.linalg.norm(wrist - sh)
        pull = max(1.0, reach / ((upper + fore) * .995))
        self.pull[k] = pull
        upper, fore = upper * pull, fore * pull
        line = unit(wrist - sh)
        reach = max(reach, abs(upper - fore) * 1.02)
        cos = np.clip((upper ** 2 + reach ** 2 - fore ** 2) / (2 * upper * reach), -1, 1)
        pole = np.asarray(elbow, float) - sh
        pole = unit(pole - line * (pole @ line))
        if k in BIG and not broken:
            pole = self.unforced(k, pole, line, base)
        el = sh + line * cos * upper + pole * np.sqrt(1 - cos * cos) * upper
        # Il piano del gomito: lo stesso per le due ossa, se no un braccio molto piegato si ribalta.
        plane, plane0 = np.cross(pole, line), np.cross(e0 - s0, w0 - s0)
        turn_arm = frame_of(el - sh, plane) @ frame_of(e0 - s0, plane0).T
        turn_fore = frame_of(wrist - el, plane) @ frame_of(w0 - e0, plane0).T
        turn_hand = frame_of(way, up) @ frame_of(a["f"], a["u"]).T
        self[names[0]] = (base.T @ turn_arm, np.zeros(3))
        self[names[1]] = (turn_arm.T @ turn_fore, (e0 - s0) * (pull - 1))
        self[names[2]] = (turn_fore.T @ turn_hand, (w0 - e0) * (pull - 1))
        for i in range(5):
            self.finger(k, i, bends[i] if bends is not None and np.ndim(bends) == 2 else bends, spread, oppose)
        return self

    def unforced(self, k, pole, line, base):
        """Il gomito di un braccio grande sta in alto, in fuori e un po' indietro, come negli altri tre: da lì
        si sposta libero di ELBOW_FREE gradi e mai di più del doppio. Oltre sembra montato al contrario."""
        out = 1 if k[1] == "L" else -1
        own = unit(base @ V(out * .75, 0, 0) + V(0, .55, 0) - base @ V(0, 0, .45))
        own = unit(own - line * (own @ line))
        twist = np.degrees(np.arctan2(np.cross(own, pole) @ line, own @ pole))
        over = max(abs(twist) - ELBOW_FREE, 0)
        twist = np.sign(twist) * (min(abs(twist), ELBOW_FREE) + ELBOW_FREE * np.tanh(over / ELBOW_FREE))
        return axis_rot(line, twist) @ own

    def finger(self, k, i, bends, spread, oppose=0.0):
        a = ARMS[k]
        _base, d, axis, _long = finger_base(k, i)
        old = a["b"]
        new = old if bends is None else bends
        first = new[0] - old[0]
        turn = axis_rot(axis, first)
        if spread is not None and i < 4:
            f = unit(V(*a["f"]))
            u = unit(V(*a["u"]) - f * (V(*a["u"]) @ f))
            turn = axis_rot(u, -17 * (i - 1.5) / 1.5 * THUMB[k] * (spread - a["spread"])) @ turn
        if i == 4 and oppose:
            u = unit(V(*a["u"]) - unit(V(*a["f"])) * (V(*a["u"]) @ unit(V(*a["f"]))))
            turn = axis_rot(u, oppose * THUMB[k]) @ turn
        self["f%s%da" % (k, i)] = (turn, np.zeros(3))
        if k in BIG:
            self["f%s%db" % (k, i)] = (axis_rot(axis, ((new[1] + new[2]) - (old[1] + old[2])) / 2 - first), np.zeros(3))

    def open_face(self, share):
        for s, side in ((1, "L"), (-1, "R")):
            self["mask" + side] = (axis_rot(LOOK @ V(0, 1, 0), s * 34 * share), LOOK @ V(s * .050, -.006 * s, .036) * HEAD_SIZE * share)
        return self

    def open_cage(self, share, rattle=0.0):
        """share: 1 = spalancata; rattle: le costole che sbattono, ogni gruppo per conto suo."""
        for s, side in ((1, "L"), (-1, "R")):
            for g in range(3):
                self["rib%s%d" % (side, g)] = (axis_rot(HUNCH @ V(0, 0, 1), s * 9 * (1 - g) * share) @ axis_rot(HUNCH @ V(0, 1, 0), s * (50 + 4 * g) * (share + rattle * (1, .6, .8)[g])), np.zeros(3))
        return self


# --- Il tempo ----------------------------------------------------------------------------------
EASES = {
    "smooth": lambda s: s * s * (3 - 2 * s), "line": lambda s: s, "in": lambda s: s ** 2.6, "out": lambda s: 1 - (1 - s) ** 3,
    # Parte piano, passa a tutta velocità nel mezzo.
    "whip": lambda s: smooth(0, 1, smooth(0, 1, s)), "cut": lambda s: float(s >= 1),
}


def key(t, *keys):
    """Il valore al secondo t: ogni chiave è (secondo, valore) o (secondo, valore, come ci si arriva)."""
    if t <= keys[0][0]:
        return np.asarray(keys[0][1], float)
    for a, b in zip(keys, keys[1:]):
        if t <= b[0]:
            s = EASES[b[2] if len(b) > 2 else "smooth"]((t - a[0]) / (b[0] - a[0]))
            return np.asarray(a[1], float) * (1 - s) + np.asarray(b[1], float) * s
    return np.asarray(keys[-1][1], float)


def ring(t, speed=5.0, fade=7.0):
    """Il tremito dopo un urto: parte a 1 e si spegne in fretta."""
    return 0.0 if t < 0 else np.cos(t * speed * 2 * np.pi) * np.exp(-t * fade)


def shiver(t, seed=0):
    """Un tremito continuo, che si ripete ogni secondo: tre numeri fra -1 e 1."""
    return V(*[.6 * np.sin(2 * np.pi * (7 * t + .31 * k + seed)) + .4 * np.sin(2 * np.pi * (11 * t + .17 * k + 2 * seed)) for k in range(3)])


# --- Com'è messo in un istante -------------------------------------------------------------------
# Le dita: aperte ad artiglio, chiuse a pugno, l'indice che punta.
CLAW_OPEN, FIST = (40, 6, -10), (-34, -78, -82)
# Serrata del tutto, per i pugni.
CLENCH = (-80, -176, -220)
POINTING = [(4, 0, 0), (-138, 0, 0), (-142, 0, 0), (-146, 0, 0), (-60, 0, 0)]


class Hand:
    """Una mano: dove sta il polso, verso e dorso, da che parte va il gomito, le dita (una riga l'una).
    Le mani piccole sono contate dal busto (own), le grandi dal terreno."""

    def __init__(self, k):
        a = ARMS[k]
        self.at, self.way, self.up, self.elbow = (np.array(a[q], float) for q in ("w", "f", "u", "e"))
        self.bends = np.tile(np.array(a["b"], float), (5, 1))
        self.spread = float(a["spread"])
        self.broken = False     # un braccio spezzato: il gomito può rovesciarsi
        self.oppose = 0.0       # di quanti gradi il pollice gira dalla parte opposta alle dita
        self.own = k in SMALL
        self.limp = None        # (quanto, polso, verso, dorso, gomito): una mano piccola che cade a terra
        self.rest = np.array(a["b"], float)

    def curl(self, amount):
        """-1 = artigli aperti, 0 = a riposo, 1 = pugno."""
        end = np.array(FIST if amount > 0 else CLAW_OPEN, float)
        self.bends = np.tile(self.rest + (end - self.rest) * abs(float(amount)), (5, 1))
        return self


class Look:
    """Tutto il corpo in un istante; i giri sono in gradi (x avanti, y a sinistra, z sale il lato sinistro)."""

    def __init__(self):
        self.hips, self.hips_turn, self.chest, self.neck, self.head = (np.zeros(3) for _ in range(5))
        self.mass, self.mass_turn, self.ring = (np.zeros(3) for _ in range(3))
        self.face = self.cage = self.rattle = self.aim = self.glow = self.grip = 0.0
        self.target = V(0, 0, 2)
        self.hold = V(0, 0, 0)  # la presa: quanto è chiusa la mano, quanto preme in giù, quanto è rivolta a chi guarda
        self.hands = {k: Hand(k) for k in ARMS}


def build(m, look):
    """Dal Look alle ossa."""
    p = Pose(m)
    p.move("hips", look.hips).turn("hips", rot(*look.hips_turn)).turn("spine", rot(*look.chest))
    p.turn("neck", rot(*look.neck)).turn("head", rot(*look.head)).turn("ring", rot(*look.ring))
    p.open_face(look.face).open_cage(look.cage, look.rattle)
    p.move("cage", HUNCH @ look.mass).turn("cage", rot(*look.mass_turn))
    p.move("aim", V(look.grip, look.aim, 0)).move("glow", V(look.face, look.glow, 0)).move("target", look.target).move("hold", look.hold)
    rs, os_ = m.globals_of(p)
    s = m.index("spine")
    for k, h in look.hands.items():
        at, elbow, way, up = h.at, h.elbow + (0 if h.own else look.hips), h.way, h.up
        if h.own:
            at, elbow = (rs[s] @ (q - m.rest[s]) + os_[s] for q in (at, elbow))
            way, up = rs[s] @ way, rs[s] @ up
        if h.limp is not None:
            q = h.limp[0]
            at, way, up, elbow = (a * (1 - q) + b * q for a, b in zip((at, way, up, elbow), h.limp[1:]))
        p.arm_to(k, at, elbow, way, up, h.bends, h.spread, h.oppose, h.broken)
    return p


# --- Quello che pende --------------------------------------------------------------------------
# Catena, punta, quanto tira verso la sua forma, quanto frena, quanto segue il corpo che si piega (il resto pende).
CHAINS = [(("train0", "train1", "train2"), T(0, .14, -.70), 70, 9, .45), (("capeL",), T(.36, 1.20, -.10), 110, 10, .7), (("capeR",), T(-.36, 1.20, -.10), 110, 10, .7),
          (("low0", "low1"), T(0, .30, -.03), 90, 8, .4), (("tail0", "tail1"), HEAD + V(.10, -.52, .10), 80, 9, .25)]
FLOOR = .05


def between(a, b):
    """Il giro più corto da a verso b."""
    a, b = unit(a), unit(b)
    axis = np.cross(a, b)
    if np.linalg.norm(axis) < 1e-9:
        return np.eye(3)
    return axis_rot(unit(axis), np.degrees(np.arctan2(np.linalg.norm(axis), a @ b)))


def dangle(m, poses, loop, wind):
    """Dà a ogni posa il movimento di ciò che pende. wind: quanto lo spinge indietro la corsa."""
    chains = [(names, [m.rest[m.index(n)] for n in names] + [np.asarray(tip, float)], pull, brake, follow) for names, tip, pull, brake, follow in CHAINS]
    state = {}
    order = list(range(len(poses))) * (4 if loop else 1)
    warm = 0 if loop else 40        # chi parte da fermo parte già appeso
    order = [0] * warm + order
    for turn, i in enumerate(order):
        rs, os_ = m.globals_of(poses[i])
        for names, rest, pull, brake, follow in chains:
            parent = m.parents[m.index(names[0])]
            base, top = rs[parent], os_[parent] + rs[parent] @ (rest[0] - m.rest[parent])
            for j, name in enumerate(names):
                bone = rest[j + 1] - rest[j]
                long = np.linalg.norm(bone)
                want = top + unit((base @ bone) * follow + bone * (1 - follow)) * long
                at, speed, before = state.get(name, (want, np.zeros(3), top))
                # La parte da cui pende si porta dietro anche lei, in parte: se no la stoffa si rovescia.
                at = at + (top - before) * .6
                for _ in range(4):
                    dt = 1 / FPS / 4
                    speed = speed + ((want - at) * pull - speed * brake + V(0, .25, -1) * wind) * dt
                    speed = speed * min(1, 3.5 / max(np.linalg.norm(speed), 1e-6))
                    at = at + speed * dt
                way = unit(at - top)
                if top[1] + way[1] * long < FLOOR:
                    # Tocca terra: si stende, dalla parte in cui già andava.
                    drop = np.clip((FLOOR - top[1]) / long, -1, 1)
                    flat = V(way[0], 0, way[2] + (-.02 if rest[-1][2] < 0 else .02))
                    way = unit(flat) * np.sqrt(1 - drop * drop) + V(0, drop, 0)
                at = top + way * long
                state[name] = (at, speed, top)
                local = between(bone, base.T @ way)
                if turn >= len(order) - len(poses):
                    poses[i][name] = (local, np.zeros(3))
                base = base @ local
                top = at
    return poses


# Quando colpiscono, o succede la cosa grossa: sempre su un fotogramma intero. Li legge anche il
# gioco, da data/config/boss_model.tres (lo controlla la vetrina).
SLAM_AT, SWEEP_AT, SNAP_AT, CAST_AT, FALL_AT, SPLIT_AT, DIE_AT = (n / FPS for n in (29, 26, 24, 32, 24, 35, 99))
POUND_AT = 19 / FPS
GRAB_AT = 4.0       # qui lo schianta; lo afferra a SNAP_AT (config.grip_at)


# --- I movimenti -------------------------------------------------------------------------------
def rest_hand(look, k, t, *keys):
    """Dove va il polso di k rispetto al suo posto di riposo."""
    look.hands[k].at = look.hands[k].at + key(t, *keys)


def idle(t):
    """Aspetta: respira, dondola sulle braccia, le mani piccole accarezzano la gabbia."""
    q, a = 2 * np.pi / 6, Look()
    breath = np.sin(2 * q * t)
    a.hips = V(.050 * np.sin(q * t), .016 * breath - .01, .018 * np.sin(q * t + 1))
    a.hips_turn = V(1.0 * np.sin(2 * q * t + .6), 2.8 * np.sin(q * t + .5), -1.8 * np.sin(q * t))
    a.chest = V(-1.8 * np.sin(2 * q * t - .4), 0, 0)
    a.neck = V(1.2 * np.sin(2 * q * t - .9), -3 * np.sin(q * t - .3), 0)
    a.head = V(2 + 2 * np.sin(2 * q * t - 1.3), -7 * np.sin(q * t - .5), 5 + 7 * np.sin(q * t + 1.1))
    a.ring = V(0, 0, 2.5 * np.sin(q * t - 1.2))
    a.cage = .03 + .03 * breath
    a.mass = V(.012 * np.sin(3 * q * t), .012 * np.sin(2 * q * t + 2), .018 * np.sin(3 * q * t + 1))
    a.mass_turn = V(4 * np.sin(2 * q * t), 11 * np.sin(q * t + 2), 5 * np.sin(3 * q * t))
    for k, phase in (("SL", 0.0), ("SR", 2.2)):
        h, w = a.hands[k], q * t + phase
        # Scende piano lungo le costole, si stacca appena e torna su.
        h.at = h.at + V(0, .075 * np.cos(w), .020 * max(0, np.sin(w + np.pi)))
        for i in range(5):
            h.bends[i] += 11 * np.sin(3 * w - i * .9)
    for k in BIG:
        a.hands[k].bends[:, 0] += 1.5 * np.sin(q * t + BIG[k]["w"][0])
    return a


def twitch(t):
    """Ogni tanto, mentre aspetta: la testa scatta di lato e le dita tamburellano."""
    a, still = Look(), smooth(1.55, 1.9, t)
    a.head = key(t, (0, (2, 3, 11)), (.10, (4, 5, 12)), (.17, (5, -40, 19), "out"), (.70, (6, -42, 22)), (.83, (-3, 34, -24)), (1.30, (-4, 36, -27)), (1.9, (2, 3, 11)))
    a.head = a.head + 1.5 * shiver(t) * smooth(.17, .2, t) * (1 - still)
    a.neck = key(t, (0, 0), (.10, 0), (.17, 1, "out"), (.70, 1), (.83, -1), (1.3, -1), (1.9, 0)) * V(0, -12, 4)
    a.hips = V(0, -.01 * smooth(0, .2, t) * (1 - still), 0)
    a.cage = .03
    for i in range(5):
        for beat in (.36, .92):
            up = t - beat - .07 * (3 - i if i < 4 else 4)
            a.hands["FL"].bends[i, 0] += 30 * np.sin(np.pi * np.clip(up / .16, 0, 1))
    return a


def small_points(a, t, out, back, side="SR"):
    """La mano piccola lascia la gabbia e indica: out = quando è tesa, back = quando torna."""
    s = 1 if side == "SL" else -1
    h = a.hands[side]
    start, share = (h.at, h.way, h.up, h.elbow, h.bends), key(t, (0, 0), (out, 1, "whip"), (back, 1), (back + .5, 0))
    end = (T(s * .50, 1.84, .74), V(s * .02, .10, 1), V(0, 1, 0), T(s * .74, 1.40, .30), np.array(POINTING, float))
    h.at, h.way, h.up, h.elbow, h.bends = (p * (1 - share) + q * share for p, q in zip(start, end))
    # Passa in fuori, non attraverso le costole.
    h.at = h.at + V(s * .16, 0, .08) * np.sin(np.pi * share)
    a.target = V(s * .50, 1.75, 3.0)
    a.aim = share
    return share


def point(side):
    """Sceglie: una mano piccola indica chi colpirà, col gesto del domatore."""
    return lambda t: pointing(t, "S" + side, 1 if side == "R" else -1)


def pointing(t, k, m):
    a = Look()
    s = small_points(a, t, .75, 1.75, k)
    jab = key(t, (.75, 0), (.98, 0), (1.05, 1, "out"), (1.6, .8), (1.8, 0))
    a.hips = V(.03 * s * m, -.03 * s, .05 * s + .05 * jab)
    a.hips_turn = V(4 * s + 3 * jab, 7 * s * m, 0)
    a.head = key(t, (0, (2, 3, 11)), (.6, (9, -4, 20)), (.98, (10, -5, 23)), (1.05, (3, -3, -3), "out"), (1.7, (4, -3, -5)), (2.3, (2, 3, 11)))
    a.hands[k].at = a.hands[k].at + V(0, 0, .07 * jab)
    a.mass = V(0, 0, .04 * s)
    a.mass_turn = V(0, -14 * s * m, 0)
    return a


def flank(side):
    return (1, "FL") if side == "L" else (-1, "FR")


def struck(a, t, hit, heavy=1.0):
    """L'urto della mano a terra che torna su per il corpo."""
    r = ring(t - hit, 4.5, 8) * heavy
    a.hips = a.hips + V(0, -.05 * r, 0)
    a.head = a.head + V(9 * r, 0, 4 * ring(t - hit - .04, 5, 7) * heavy)
    a.rattle = .10 * abs(ring(t - hit - .03, 7, 7)) * heavy
    a.mass = a.mass + V(0, -.03 * r, .03 * r)


def slam(side):
    """Schiaccia: la mano enorme sale, aspetta, e cala."""
    s, k = flank(side)
    hit = SLAM_AT

    def go(t):
        a = Look()
        h = a.hands[k]
        home = h.at
        a.target = V(s * .38, .10, 2.45)
        on = a.target + V(-s * .02, .06, -.22)
        a.hips = key(t, (0, (0, 0, 0)), (.52, (-s * .07, .10, -.17)), (.83, (-s * .08, .13, -.20)), (hit, (s * .06, -.12, .70), "in"), (1.35, (s * .06, -.10, .67)), (2.0, (0, 0, 0)))
        a.hips_turn = key(t, (0, (0, 0, 0)), (.52, (-9, s * 11, s * 3)), (.83, (-11, s * 14, s * 4)), (hit, (25, -s * 15, -s * 5), "in"), (1.35, (24, -s * 14, -s * 5)), (2.0, (0, 0, 0)))
        a.chest = key(t, (0, 0), (.52, -7), (.83, -9), (hit, 11, "in"), (1.35, 10), (2.0, 0)) * V(1, 0, 0)
        a.head = key(t, (0, (2, 3, 11)), (.5, (12, -s * 9, s * 12)), (.83, (14, -s * 11, s * 17)), (hit, (-29, s * 9, -s * 4), "in"), (1.35, (-26, s * 8, -s * 9)), (2.0, (2, 3, 11)))
        h.at = key(t, (0, home), (.20, home + V(s * .10, .75, -.05), "in"), (.52, (s * 1.10, 2.42, .80), "out"), (.83, (s * 1.06, 2.60, .64)), (hit, on, "in"), (1.35, on),
                   (1.58, (s * .50, .60, 1.55)), (1.95, home))
        h.way = key(t, (0, h.way), (.52, (s * .05, -.25, 1)), (.83, (s * .05, .10, 1)), (hit, (s * .06, -.10, 1), "in"), (1.35, (s * .06, -.10, 1)), (1.58, (0, -.7, .8)), (1.95, h.way))
        h.up = key(t, (0, h.up), (.52, (0, .9, -.1)), (.83, (0, .9, -.25)), (hit, (0, 1, .1), "in"), (1.95, h.up))
        h.elbow = key(t, (0, h.elbow), (.5, (s * 1.35, 1.75, -.2)), (.83, (s * 1.35, 1.8, -.3)), (hit, (s * 1.6, 1.9, .5), "in"), (1.35, (s * 1.6, 1.9, .5)), (1.95, h.elbow))
        h.curl(key(t, (0, 0), (.45, -.8), (.83, -1), (hit, -.55, "in"), (1.05, .0, "out"), (1.35, .12), (1.55, .3), (1.95, 0)))
        h.spread = float(key(t, (0, h.spread), (.5, 1.9), (1.35, 1.7), (1.95, h.spread)))
        a.aim = float(key(t, (.55, 0), (hit, 1, "in"), (1.35, 1), (1.6, 0)))
        a.cage = .03
        a.mass = key(t, (0, 0), (.83, -.03), (hit, .07, "in"), (1.35, .05), (2, 0)) * V(0, 0, 1)
        struck(a, t, hit)
        return a
    return go


# Dove sta la mano prima di abbattersi: in cima al braccio disteso sopra di lui, il palmo verso terra.
OVERHEAD = V(.52, 3.42, .52)


def crush(side):
    """Si abbatte: il braccio è già disteso in alto, la mano sospesa col palmo in giù. Si inarca, la porta ancora più
    su e indietro, aspetta, e ci si butta sopra con tutto il corpo: la mano fa l'arco sopra la testa e cade di piatto."""
    s, k = flank(side)
    hit = SLAM_AT

    def go(t):
        a = overhead(side)(0)
        h = a.hands[k]
        a.target = V(s * .16, .10, 2.45)
        on, high = a.target + V(0, .06, -.24), V(s * .56, 3.72, .06)
        start = {part: np.array(getattr(a, part), float) for part in ("hips", "hips_turn", "chest", "head")}
        a.hips = key(t, (0, start["hips"]), (.50, (-s * .05, .20, -.26)), (.80, (-s * .05, .23, -.30)), (hit, (s * .06, -.14, .46), "in"), (1.35, (s * .06, -.12, .43)), (2.0, (0, 0, 0)))
        a.hips_turn = key(t, (0, start["hips_turn"]), (.50, (-15, s * 6, s * 2)), (.80, (-18, s * 7, s * 3)), (hit, (27, -s * 8, -s * 4), "in"), (1.35, (25, -s * 8, -s * 4)), (2.0, (0, 0, 0)))
        a.chest = key(t, (0, start["chest"][0]), (.50, -10), (.80, -13), (hit, 13, "in"), (1.35, 11), (2.0, 0)) * V(1, 0, 0)
        a.head = key(t, (0, start["head"]), (.50, (24, -s * 4, s * 8)), (.80, (28, -s * 4, s * 10)), (hit, (-38, s * 4, -s * 4), "in"), (1.35, (-34, s * 4, -s * 12)), (2.0, (2, 3, 11)))
        fall = float(key(t, (.80, 0), (hit, 1, "in")))
        h.at = key(t, (0, h.at), (.50, high), (.80, high + V(0, .05, -.05))) * (1 - fall) + on * fall + V(0, .30, .75) * np.sin(np.pi * fall)
        h.way = key(t, (0, h.way), (.50, (-s * .06, -.80, .60)), (.80, (-s * .04, -.76, .65)), (hit, (s * .04, -.16, 1), "in"), (1.4, (s * .04, -.10, 1)))
        h.up = key(t, (0, h.up), (.80, (0, .65, .76)), (hit, (0, 1, .16), "in"), (1.4, (0, 1, .1)))
        h.elbow = key(t, (0, h.elbow), (.80, (s * 1.5, 2.7, -.6)), (hit, (s * 1.5, 2.3, .8), "in"), (1.4, (s * 1.5, 2.2, .8)))
        h.curl(key(t, (0, .05), (.50, -.45), (.80, -.7), (hit, -.10, "in"), (1.10, .06, "out"), (1.40, .10)))
        h.spread = 1.9
        a.aim = float(key(t, (.55, 0), (hit, 1, "in"), (1.6, 1), (1.9, 0)))
        a.mass = key(t, (0, 0), (.80, -.04), (hit, .09, "in"), (1.35, .06), (2, 0)) * V(0, 0, 1)
        struck(a, t, hit, 1.5)
        return a
    return go


def overhead(side):
    """In agguato per abbattersi: un braccio disteso sopra di sé, la mano che pende dal polso, gli artigli puntati in giù su chi guarda."""
    s, k = flank(side)

    def go(t):
        a, q = looming(t), 2 * np.pi / 3
        h, sway = a.hands[k], np.sin(q * t)
        a.hips = a.hips + V(-s * .03, .12, -.22)
        a.hips_turn = a.hips_turn + V(-14, s * 3, s * 2)
        a.head = a.head + V(6, 0, -8)
        h.at = OVERHEAD * V(s, 1, 1) + V(0, .04 * sway, 0) + .010 * shiver(t)
        h.way, h.up, h.elbow = V(-s * .10, -.80, .60), V(0, .60, .80), V(s * 1.5, 2.7, -.4)
        slow_grasp(h, t, .45, -.35)
        h.spread = 1.9
        return a
    return go


def pound(side):
    """Un pugno a terra, di quelli dati uno dietro l'altro: si carica in fretta, tutto il corpo ci va dietro."""
    s, k = flank(side)
    hit = POUND_AT

    def go(t):
        a = Look()
        h = a.hands[k]
        home = h.at
        a.target = V(s * .38, .10, 2.45)
        on = a.target + V(-s * .02, .20, -.10)
        a.hips = key(t, (0, (0, 0, 0)), (.38, (-s * .10, .17, -.24)), (.48, (-s * .11, .19, -.26)), (hit, (s * .08, -.10, .70), "in"), (.92, (s * .08, -.08, .65)), (1.5, (0, 0, 0)))
        a.hips_turn = key(t, (0, (0, 0, 0)), (.38, (-14, s * 17, s * 7)), (.48, (-15, s * 19, s * 8)), (hit, (28, -s * 19, -s * 9), "in"), (.92, (26, -s * 17, -s * 8)), (1.5, (0, 0, 0)))
        a.chest = key(t, (0, 0), (.45, -10), (hit, 13, "in"), (.92, 11), (1.5, 0)) * V(1, 0, 0)
        a.head = key(t, (0, (2, 3, 11)), (.40, (18, -s * 14, s * 20)), (hit, (-32, s * 11, -s * 10), "in"), (.92, (-27, s * 9, -s * 14)), (1.5, (2, 3, 11)))
        h.at = key(t, (0, home), (.16, home + V(s * .10, .95, -.05), "in"), (.38, (s * 1.04, 2.46, .52), "out"), (.48, (s * 1.02, 2.58, .42)), (hit, on, "in"), (.92, on), (1.12, (s * .50, .62, 1.55)), (1.45, home))
        # Il pugno cala di martello: le nocche avanti, il dorso in su.
        h.way = key(t, (0, h.way), (.30, (s * .05, .85, .5)), (.48, (s * .05, .95, .3)), (hit, (s * .06, -.10, 1), "in"), (.92, (s * .06, -.10, 1)), (1.12, (0, -.6, .8)), (1.45, h.way))
        h.up = key(t, (0, h.up), (.30, (0, .4, -.9)), (.48, (0, .3, -1)), (hit, (0, 1, .15), "in"), (1.45, h.up))
        h.elbow = key(t, (0, h.elbow), (.38, (s * 1.45, 1.85, -.4)), (hit, (s * 1.6, 2.0, .5), "in"), (.92, (s * 1.6, 2.0, .5)), (1.45, h.elbow))
        shut = float(key(t, (0, 0), (.26, 1), (1.0, 1), (1.35, 0)))
        h.bends = h.bends * (1 - shut) + np.tile(np.array(CLENCH, float), (5, 1)) * shut
        h.spread = float(key(t, (0, h.spread), (.26, .4), (1.0, .4), (1.45, h.spread)))
        h.oppose = float(key(t, (0, 0), (.26, -38), (1.0, -38), (1.45, 0)))
        a.aim = float(key(t, (.40, 0), (hit, 1, "in"), (.92, 1), (1.12, 0)))
        a.cage = .03
        a.mass = key(t, (0, 0), (.48, -.03), (hit, .08, "in"), (.92, .05), (1.5, 0)) * V(0, 0, 1)
        struck(a, t, hit, 1.2)
        return a
    return go


def sweep(side):
    """Spazza: la mano va larga di fianco e passa raso terra davanti a sé."""
    s, k = flank(side)
    begins, hit, ends = SWEEP_AT - 5 / FPS, SWEEP_AT, SWEEP_AT + 5 / FPS

    def go(t):
        a = Look()
        h = a.hands[k]
        home, way, up, elbow = h.at, h.way, h.up, h.elbow
        a.target = V(s * .30, .40, 2.25)
        # Il giro: gradi dal davanti, dalla parte della mano.
        angle = np.radians(key(t, (0, 38), (.48, 88), (begins, 96), (hit, 9, "in"), (ends, -24, "out"), (1.14, -27), (1.5, -20), (1.9, 38)))
        far = key(t, (0, 1.0), (.48, 1.75), (begins, 1.8), (hit, 2.10), (1.14, 1.95), (1.9, 1.0))
        around = V(s * np.sin(angle) * far, 0, np.cos(angle) * far)
        high = key(t, (0, .21), (.22, .62), (.48, .72), (begins, .80), (hit, .36), (1.14, .42), (1.5, .75), (1.9, .21))
        mix = key(t, (0, 0), (.3, 1), (1.45, 1), (1.9, 0))
        h.at = home * (1 - mix) + (around + V(0, high, 0)) * mix
        out = V(s * np.sin(angle), -.12, np.cos(angle))
        h.way = way * (1 - mix) + out * mix
        # Il palmo guarda dove va: il dorso è dalla parte da cui viene.
        h.up = up * (1 - mix) + (V(s * np.cos(angle), 0, -np.sin(angle)) + V(0, .55, 0)) * mix
        h.elbow = elbow * (1 - mix) + (V(s * np.sin(angle + .35) * .9, 2.1, np.cos(angle + .35) * .8)) * mix
        h.curl(key(t, (0, 0), (.45, -.75), (begins, -.9), (hit, -.35), (1.2, .15), (1.9, 0)))
        h.spread = float(key(t, (0, h.spread), (.45, 1.8), (1.2, 1.6), (1.9, h.spread)))
        yaw = key(t, (0, 0), (.48, 15), (begins, 24), (ends, -27, "whip"), (1.14, -30, "out"), (1.95, 0))
        a.hips = key(t, (0, (0, 0, 0)), (.48, (s * .05, -.03, -.10)), (begins, (s * .06, -.05, -.12)), (hit, (0, -.15, .60), "in"), (ends, (-s * .05, -.17, .66), "out"), (1.95, (0, 0, 0)))
        a.hips_turn = V(float(key(t, (0, 0), (begins, 2), (ends, 13, "whip"), (1.95, 0))), s * yaw, s * yaw * .25)
        a.chest = V(3, s * yaw * .5, 0) * smooth(0, .3, t) * (1 - smooth(1.4, 1.95, t))
        a.head = key(t, (0, (2, 3, 11)), (.5, (8, -s * 20, s * 14)), (begins, (9, -s * 24, s * 18)), (ends, (-8, s * 20, -s * 16), "whip"), (1.3, (-6, s * 16, -s * 12)), (1.95, (2, 3, 11)))
        a.aim = float(key(t, (.55, 0), (hit, 1), (ends, 1), (1.4, 0)))
        a.cage = .03
        a.mass = V(-s * .04 * yaw / 20, 0, .03)
        a.rattle = .06 * abs(ring(t - 1.1, 6, 6))
        return a
    return go


def stuck(side):
    """Resta piantato: la mano è incastrata a terra, e lui tira per liberarla."""
    s, k = flank(side)

    def go(t):
        a, q = slam(side)(1.20), 2 * np.pi / 3
        pull = key(t, (0, 0), (.55, 1, "out"), (.75, .85), (1.0, 1), (1.45, 0), (1.95, 1, "out"), (2.2, .9), (2.55, 0), (3, 0))
        shake = shiver(t) * pull
        # Sempre un po' indietro: con la spalla troppo vicina il braccio spingerebbe via la mano piantata.
        a.hips = a.hips + V(0, .04, -.16) * (1 - pull) + V(-s * .07, .10, -.30) * pull + V(0, .012 * np.sin(2 * q * t), 0) + .008 * shake
        a.hips_turn = a.hips_turn + V(-9, -s * 7, -s * 3) * pull
        a.chest = a.chest + V(-6, 0, 0) * pull
        a.head = a.head + V(20, s * 14, -s * 20) * pull + 1.5 * shake
        a.mass = V(0, 0, .05) + V(0, .02, -.04) * pull
        a.rattle = .05 * abs(shake).max() * float(pull)
        a.hands[k].curl(.10 + .14 * float(pull))
        # Il gioco può dirgli dov'è incastrata.
        a.aim = 1.0
        a.target = V(s * .38, .10, 2.45)
        return a
    return go


def snap(side):
    """Si chiude come una mascella: la mano parte aperta, afferra e strattona."""
    s, k = flank(side)
    hit = SNAP_AT

    def go(t):
        a = Look()
        h = a.hands[k]
        home, way, up, elbow = h.at, h.way, h.up, h.elbow
        a.target = V(s * .30, .72, 2.45)
        on = a.target + V(0, .12, -.24)
        tug = shiver(t * .55, 1) * smooth(hit + .05, hit + .12, t) * (1 - smooth(1.25, 1.35, t))
        h.at = key(t, (0, home), (.42, (s * 1.12, 1.10, .96)), (.68, (s * 1.20, 1.16, .86)), (hit, on, "in"), (1.30, on + V(0, .10, -.16)), (1.55, (s * .6, .7, 1.3)), (1.9, home)) + V(.10, .05, .04) * tug
        h.way = key(t, (0, way), (.42, (s * -.05, .25, 1)), (.68, (-s * .05, .35, 1)), (hit, (0, -.10, 1), "in"), (1.3, (0, -.10, 1)), (1.9, way)) + V(.18, .10, 0) * tug
        h.up = key(t, (0, up), (.42, (-s * .2, 1, 0)), (1.9, up))
        h.elbow = key(t, (0, elbow), (.42, (s * 1.3, 2.0, -.1)), (.68, (s * 1.35, 2.05, -.1)), (hit, (s * .9, 2.1, .7), "in"), (1.3, (s * .9, 2.1, .6)), (1.9, elbow))
        h.curl(key(t, (0, 0), (.42, -1), (hit - .03, -1), (hit + .05, .85, "in"), (1.30, .9), (1.45, .2), (1.9, 0)))
        h.spread = float(key(t, (0, h.spread), (.42, 1.9), (hit, 1.7), (.9, .7), (1.9, h.spread)))
        a.hips = key(t, (0, (0, 0, 0)), (.42, (0, -.08, -.14)), (.68, (0, -.11, -.19)), (hit, (s * .04, -.10, .68), "in"), (1.3, (s * .04, -.04, .42)), (1.9, (0, 0, 0))) + V(.02, .01, .01) * tug
        a.hips_turn = key(t, (0, (0, 0, 0)), (.42, (3, s * 9, 0)), (.68, (4, s * 12, 0)), (hit, (20, -s * 14, 0), "in"), (1.3, (9, -s * 9, 0)), (1.9, (0, 0, 0))) + V(0, 3, 2) * tug
        a.chest = key(t, (0, 0), (.68, -4), (hit, 8, "in"), (1.3, 2), (1.9, 0)) * V(1, 0, 0)
        a.head = key(t, (0, (2, 3, 11)), (.42, (4, -s * 6, -s * 16)), (.68, (4, -s * 7, -s * 22)), (hit, (-22, s * 8, s * 6), "in"), (1.3, (-8, s * 6, s * 10)), (1.9, (2, 3, 11))) + V(4, 6, 8) * tug
        a.aim = float(key(t, (.5, 0), (hit, 1, "in"), (1.3, 1), (1.6, 0)))
        a.cage = .03
        a.rattle = .07 * abs(ring(t - hit, 7, 5))
        a.mass = V(0, 0, .05) * smooth(.6, hit, t) * (1 - smooth(1.3, 1.8, t))
        return a
    return go


def both(kind):
    """Lo stesso colpo con tutte e due le mani grandi, ai due lati del bersaglio: il corpo resta sulle altre due."""
    left, right = kind("L"), kind("R")

    def go(t):
        a, b = left(t), right(t)
        for part in ("hips", "hips_turn", "chest", "head", "mass"):
            setattr(a, part, (getattr(a, part) + getattr(b, part)) / 2)
        a.head = a.head + V(0, 3, 11) * (1 - smooth(0, .4, t))
        a.hands["FR"] = b.hands["FR"]
        a.target = (a.target + b.target) / 2
        return a
    return go


def maw(t):
    """La mascella: le due mani arrivano dai lati, palmo contro palmo, e si chiudono."""
    a, hit = both(snap)(t), SNAP_AT
    shut = key(t, (.30, 0), (.60, 1), (1.30, 1), (1.65, 0))
    for s, k in ((1, "FL"), (-1, "FR")):
        h = a.hands[k]
        wide = a.target + key(t, (.30, (s * 1.25, .60, -.70)), (.68, (s * 1.45, .75, -.75)), (hit, (s * .20, .05, -.24), "in"), (1.30, (s * .20, .12, -.30)))
        h.at = h.at * (1 - shut) + wide * shut
        h.up = h.up * (1 - shut) + V(s, .25, 0) * shut
    return a


# --- Il pugno che tiene ------------------------------------------------------------------------
# La mano di piatto dietro a chi tiene (palmo verso chi guarda, dita di lato): le quattro dita girano
# attorno a un fianco, il pollice attorno all'altro, e le punte si chiudono davanti. Si conta in un piano:
# x = verso delle dita dal polso, y = dal dorso al palmo.
THICK, SKIN_GAP = .045, .030         # metà spessore di chi è in mano, quanto le dita gli stanno lontane
NARROW, WIDE = (.075, .255), (-.045, .375)      # da dove a dove arriva il corpo più stretto e il più largo
BACK = .050                          # la schiena di chi è in mano: davanti al palmo


def held(u):
    """Chi è in mano: (centro, metà larghezza); u da 0 (stretto) a 1 (largo)."""
    near, far = (a * (1 - u) + b * u for a, b in zip(NARROW, WIDE))
    return (near + far) / 2, (far - near) / 2


def curl_around(base, along, long, u):
    """Le pieghe (gradi) che portano un dito attorno al corpo senza entrarci, con la punta davanti."""
    mid, half = held(u)
    size = [n * HAND["big"] * long for n in SEGMENTS]
    a, d = np.meshgrid(np.arange(30, -91, -3.), np.arange(0, -151, -3.), indexing="ij")
    at, points = np.stack([np.full_like(a, base[0]), np.full_like(a, base[1])]), []
    for length, angle in zip(size, (a, -30 + d, -74 + d)):
        step = np.stack([np.cos(np.radians(angle)) * along, -np.sin(np.radians(angle))]) * length
        points += [at + step * q for q in (.25, .5, .75, 1.)]
        at = at + step
    # Un rettangolo smussato: un corpo piatto visto dall'alto.
    gaps = []
    for x, y in points:
        q = np.stack([np.abs(x - mid) - half + .02, np.abs(y - BACK - THICK) - THICK + .02])
        gaps.append(np.hypot(*np.maximum(q, 0)) + np.minimum(q.max(0), 0) - .02)
    gaps = np.array(gaps)
    inside = np.maximum(SKIN_GAP - gaps, 0).sum(0)
    front = np.maximum(BACK + 2 * THICK + SKIN_GAP - at[1], 0)           # la punta davanti
    side = np.maximum((at[0] - (mid + along * half * .25)) * along, 0)     # e verso il mezzo
    cost = inside * 200 + front * 8 + side * 5 + gaps[[3, 7, 11]].sum(0)
    i = np.unravel_index(cost.argmin(), cost.shape)
    return V(a[i], -30 + d[i], -74 + d[i])


def fist(u):
    """Le pieghe di tutte le dita, e di quanto gira il pollice."""
    size, out = HAND["big"], []
    for i in range(4):
        q = (i - 1.5) / 1.5
        out.append(curl_around(((.135 - .02 * abs(q)) * size, 0), 1, [1., 1.14, 1.08, .86][i], u))
    out.append(curl_around((.05 * size, 0), -1, .80, u))
    return np.array(out)


FISTS = [fist(u) for u in np.linspace(0, 1, 5)]
OPPOSE = 100.
FIST_SPREAD = .55


def fist_at(u):
    q = np.clip(u, 0, 1) * (len(FISTS) - 1)
    i = min(int(q), len(FISTS) - 2)
    return FISTS[i] * (1 - q + i) + FISTS[i + 1] * (q - i)


def grip_point(s, u):
    """Dov'è il mezzo di chi è in mano rispetto al polso, a mano di piatto."""
    return V(-s * held(u)[0], 0, BACK + THICK)


def press_turn(press):
    return axis_rot((1, 0, 0), 84 * press)


TILT = 14           # la mano tiene un po' di traverso, le dita più in alto del polso


def clasp(h, s, share, press, closed, u=.5):
    """La mano di piatto dietro a chi tiene (share), che preme in giù (press) e si chiude (closed)."""
    turn = press_turn(press) @ axis_rot((0, 0, 1), -s * TILT)
    h.way = unit(h.way * (1 - share) + turn @ V(-s, 0, 0) * share)
    h.up = unit(h.up * (1 - share) + turn @ V(0, 0, -1) * share)
    h.bends = h.bends * (1 - closed) + fist_at(u) * closed
    h.spread = h.spread * (1 - closed) + FIST_SPREAD * closed
    h.oppose = OPPOSE * float(max(closed, share * .8))
    return turn


def fists(t):
    """Non si vede mai: le due mani di piatto, chiuse da stretto (0) a largo (1 secondo). Il gioco ne
    prende le dita e il punto in cui si tiene (BossModel)."""
    a = Look()
    for s, k in ((1, "FL"), (-1, "FR")):
        h = a.hands[k]
        h.at, h.elbow = V(s * .75, 1.1, .95), V(s * 1.3, 1.7, .5)
        h.way, h.up = V(-s, 0, 0), V(0, 0, -1)
        h.bends, h.spread, h.oppose = fist_at(t), FIST_SPREAD, OPPOSE
    a.target = a.hands["FL"].at + grip_point(1, t)
    a.hold = V(held(t)[1], THICK, 0)
    return a


def grab(side):
    """La presa: la mano arriva aperta alle spalle del bersaglio, si chiude attorno, se lo porta davanti al
    volto, lo guarda piegando la testa, apre e chiude la maschera, lo alza e lo schianta a terra dov'era,
    di piatto sotto il palmo. Da quando si chiude a quando si riapre mano e bersaglio sono un pezzo solo."""
    s, k = flank(side)
    took, up_at, high, hit = SNAP_AT, 1.20, 3.72, GRAB_AT
    opens = hit + .20

    def go(t):
        a = snap(side)(min(t, took))
        h, calm = a.hands[k], Hand(k)
        closed = float(key(t, (took - .06, 0), (took + .06, 1, "in"), (opens, 1), (opens + .14, 0, "out")))
        press = float(key(t, (3.36, 0), (high, -.30), (hit, 1, "in"), (4.75, 1), (5.1, 0)))
        share = float(key(t, (took - .34, 0), (took - .08, 1), (4.75, 1), (5.2, 0)))
        turn = press_turn(press) @ axis_rot((0, 0, 1), -s * TILT)
        wrist = lambda q: V(*q) - turn @ grip_point(s, .5)          # dal punto in cui tiene al polso
        catch, down = V(s * .30, .72, 2.45), V(s * .38, .12, 2.45)
        face, above = V(s * .70, 1.40, 1.16), V(s * .56, 2.75, .95)
        a.target = catch if t < 2.5 else down
        tremble = shiver(t * .6, 1) * smooth(took, 1.0, t) * (1 - smooth(1.5, 1.8, t))
        gaze = smooth(2.0, 2.35, t) * (1 - smooth(3.30, 3.50, t))
        if t <= took:
            h.at = h.at * (1 - share) + (h.at + wrist(catch) - snap(side)(took).hands[k].at) * share
            h.curl(-.55 * float(smooth(.2, .5, t)))
            h.spread = 1.6
        else:
            at = key(t, (took, catch), (up_at, catch + V(0, .16, -.10)), (1.95, face), (3.36, face + V(-s * .03, .05, -.06)), (high, above, "out"), (hit, down, "in"), (opens + .14, down), (4.80, (s * .5, .75, 1.75)))
            back = smooth(4.7, 5.2, t)
            h.at = wrist(at) * (1 - back) + calm.at * back + V(.05, .04, .03) * tremble + .012 * shiver(t) * gaze
            h.way, h.up, h.spread = calm.way, calm.up, 1.6 * (1 - back) + calm.spread * back
            h.curl(-.55 * float(1 - back))
            h.elbow = key(t, (took, (s * 1.0, 2.1, .7)), (2.10, (s * 1.55, 1.75, .25)), (3.36, (s * 1.6, 1.8, .2)), (high, (s * 1.35, 1.9, -.3)), (hit, (s * 1.6, 1.9, .5), "in"), (4.62, (s * 1.6, 1.9, .5)), (5.2, calm.elbow))
        clasp(h, s, share, press, closed)
        a.hold = V(closed, press, share)
        # Più avanti che negli altri colpi: la mano di piatto è più corta.
        a.hips = a.hips + V(0, 0, .24) * smooth(.5, took, min(t, took)) * (t <= took)
        a.hips = key(t, (took, a.hips if t <= took else a.hips + V(0, 0, .24)), (up_at, (s * .04, -.06, .62)), (2.10, (0, .02, .02)), (3.36, (0, .02, .10)), (high, (-s * .08, .13, -.20)), (hit, (s * .06, -.04, .94), "in"), (4.62, (s * .06, -.03, .90)), (5.2, (0, 0, 0)))
        a.hips_turn = key(t, (took, a.hips_turn), (up_at, (14, -s * 11, 0)), (2.10, (0, -s * 2, 0)), (3.36, (7, -s * 2, 0)), (high, (-11, s * 14, s * 4)), (hit, (25, -s * 15, -s * 5), "in"), (4.62, (24, -s * 14, -s * 5)), (5.2, (0, 0, 0)))
        a.chest = key(t, (took, a.chest), (2.10, (2, 0, 0)), (3.36, (7, 0, 0)), (high, (-9, 0, 0)), (hit, (11, 0, 0), "in"), (4.62, (10, 0, 0)), (5.2, (0, 0, 0)))
        # Lo studia: la testa si piega piano da una parte, poi di scatto dall'altra, e lì si apre.
        a.head = key(t, (took, a.head), (up_at, (-12, s * 7, s * 6)), (2.05, (4, s * 6, 4)), (2.50, (8, s * 9, s * 30)), (2.58, (8, s * 7, -s * 24), "in"), (3.30, (12, s * 8, -s * 27)), (high, (14, -s * 11, s * 17)),
                     (hit, (-29, s * 9, -s * 4), "in"), (4.62, (-26, s * 8, -s * 9)), (5.2, (2, 3, 11)))
        a.neck = key(t, (1.8, (0, 0, 0)), (2.4, (7, 0, 0)), (3.30, (12, 0, 0)), (high, (0, 0, 0))) * V(1, 1, 1)
        a.face = float(key(t, (2.62, 0), (2.98, 1, "out"), (3.20, .92), (3.28, 0, "in")))
        a.glow = .75 * float(key(t, (2.55, 0), (2.95, 1), (3.22, 1), (3.45, 0)))
        a.mass = V(0, 0, .06) * gaze + .010 * shiver(t) * gaze
        a.mass_turn = V(0, 0, 0)
        a.cage = .03
        a.rattle = .06 * abs(ring(t - took, 7, 5)) + .05 * abs(ring(t - 3.28, 9, 9))
        a.aim = float(key(t, (.5, 0), (took, 1, "in"), (up_at, 1), (1.75, 0), (high, 0), (hit, 1, "in"), (4.62, 1), (4.85, 0)))
        a.grip = float(key(t, (.5, 0), (took, 1, "in"), (4.62, 1), (4.85, 0)))
        struck(a, t, hit)
        return a
    return go


def cast(t):
    """Da lontano: indica, la massa si accende e il colpo parte da lì."""
    a, hit = Look(), CAST_AT
    small_points(a, t, .42, 1.40)
    a.target = V(-.50, 1.75, 3.0)
    load = key(t, (.30, 0), (hit - .06, 1, "in"), (hit, 1), (1.45, 0, "out"))
    kick = key(t, (hit - .05, 0), (hit + .04, 1, "out"), (1.9, 0))
    a.glow = float(load)
    a.cage = float(key(t, (0, .03), (.42, .06), (.90, .42), (hit - .05, .34), (hit + .04, .85, "out"), (1.35, .55), (1.46, .0, "in"), (2.1, .03)))
    a.rattle = .08 * abs(ring(t - 1.47, 7, 7))
    a.mass = V(0, 0, 1) * (-.03 * load + .16 * kick) + .012 * shiver(t) * load
    a.mass_turn = V(8, 14, 10) * shiver(t * .4, 1) * load
    a.hips = key(t, (0, (0, 0, 0)), (.90, (0, .08, -.10)), (hit - .05, (0, .10, -.13)), (hit + .05, (0, .02, .10), "out"), (1.4, (0, .02, .05)), (2.1, (0, 0, 0))) + .006 * shiver(t) * load
    a.hips_turn = key(t, (0, 0), (.95, -9), (hit - .05, -10), (hit + .05, 3, "out"), (2.1, 0)) * V(1, 0, 0) + V(0, 4, 0) * smooth(0, .4, t) * (1 - smooth(1.5, 2.1, t))
    a.head = key(t, (0, (2, 3, 11)), (.45, (8, -3, -8)), (.98, (-10, -4, -16)), (hit + .05, (10, -2, 4), "out"), (1.5, (6, -2, 6)), (2.1, (2, 3, 11)))
    rest_hand(a, "SL", t, (0, (0, 0, 0)), (.90, (.13, .05, .05)), (1.35, (.15, .05, .06)), (1.46, (0, 0, 0), "in"))
    return a


RUN_SECONDS, RUN_STRIDE = 16 / 30, 1.5


def run(t):
    """Corre sulle quattro mani, basso, con la testa ferma sul bersaglio."""
    a, p = Look(), t / RUN_SECONDS
    w = 2 * np.pi * p
    a.hips = V(.035 * np.sin(w), -.36 + .045 * np.sin(2 * w + .5), .06)
    a.hips_turn = V(13 + 2.5 * np.sin(2 * w), 5 * np.sin(w + .4), 5 * np.sin(w))
    a.chest = V(4, -4 * np.sin(w + .4), 0)
    a.neck = V(4, 0, 0)
    a.head = V(-17 - 2 * np.sin(2 * w), -2 * np.sin(w + .4), 9 - 5 * np.sin(w))
    a.ring = V(0, 0, 6 * np.sin(w + 1))
    a.cage, a.rattle = .02, .05 * abs(np.sin(2 * w))
    a.mass = V(.02 * np.sin(w), .02 * np.sin(2 * w), .03)
    # Le mani davanti passano larghe: sotto il corpo il gomito finirebbe dall'altra parte della testa.
    for k, x, z, phase in (("FL", 1.12, 1.22, 0), ("BR", -1.40, -.25, .08), ("FR", -1.12, 1.22, .5), ("BL", 1.36, -.25, .58)):
        h, q = a.hands[k], (p - phase) % 1.0
        if q < .5:
            step, lift = .5 - q / .5, 0.0
        else:
            u = (q - .5) / .5
            # In aria riparte e atterra alla velocità del terreno: la mano non striscia.
            step = -.5 - u + 2 * smooth(0, 1, u) * 1.0
            lift = np.sin(np.pi * u) ** 1.3
        h.at = V(x * (1 + .12 * lift), 0.21 + .52 * lift, z + step * RUN_STRIDE)
        h.elbow = V(x * 1.45, 2.3, z * .4 - .1 + step * .3)
        h.way = V(np.sign(x) * (.25 if k[0] == "F" else .5), -.42 - .45 * lift, 1)
        h.curl(.35 * lift)
    for k in SMALL:
        a.hands[k].curl(.45)
    return a


def looming(t):
    """Il corpo sospeso sopra il bersaglio: il volto vicino, trema appena."""
    a, q = Look(), 2 * np.pi / 3
    small = shiver(t)
    a.hips = V(.02 * np.sin(q * t), -.03 + .014 * np.sin(2 * q * t), .44) + .004 * small
    a.hips_turn = V(17 + np.sin(2 * q * t), -5 + 1.5 * np.sin(q * t), 2 * np.sin(q * t))
    a.chest = V(11 - 1.2 * np.sin(2 * q * t), 0, 0)
    a.neck = V(6, 0, 0)
    a.head = V(-15, 4 * np.sin(q * t), 14 + 9 * np.sin(q * t + .8)) + .8 * small
    a.cage = .10 + .05 * np.sin(2 * q * t)
    a.mass = V(.02 * np.sin(2 * q * t), 0, .06 + .02 * np.sin(q * t))
    a.mass_turn = V(0, 12 * np.sin(q * t), 0)
    for i in range(5):
        for k in SMALL:
            a.hands[k].bends[i] += 8 * np.sin(2 * q * t - i)
    a.target = V(-.38, .10, 2.45)
    return a


def loom(t):
    """Sospeso senza un attacco in arrivo: si affaccia e basta, le mani a terra."""
    return looming(t)


def slow_grasp(h, t, near, far, seed=0.0):
    """Le dita si aprono e si chiudono piano, una dopo l'altra."""
    for i in range(5):
        q = .5 + .5 * np.sin(4 * np.pi / 3 * t - i * .8 + seed)
        end = near * (1 - q) + far * q
        h.bends[i] = h.rest + (np.array(FIST if end > 0 else CLAW_OPEN, float) - h.rest) * abs(end)


def poised(kind, sides):
    """In agguato: lo stesso corpo di loom, col braccio (o le braccia) già carico per il colpo che sta per
    fare. Chi guarda deve capire cosa arriva e da che parte; il colpo riparte da qui. La mano sta lontana
    dalla spalla: l'avambraccio è molto più lungo del braccio, e da vicino il gomito finirebbe dall'altra
    parte del corpo. Il sinistro è più vicino alla telecamera: si alza all'indietro, se no esce dallo schermo."""
    def go(t):
        a, q = looming(t), 2 * np.pi / 3
        small, sway = .008 * shiver(t), np.sin(q * t)
        for side in sides:
            s, k = flank(side)
            h = a.hands[k]
            if kind == "slam":
                h.at = (V(1.25, 1.70, -.30) if s > 0 else V(-1.10, 2.20, .60)) + V(0, .04 * sway, 0) + small
                h.way, h.up, h.elbow = V(-s * .05, .75, .75), V(0, .75, -.75), V(s * 1.5, 2.1, -.9)
                slow_grasp(h, t, -.6, -1.)
                h.spread = 1.9
            elif kind == "pound":
                h.at = (V(1.16, 1.70, -.26) if s > 0 else V(-1.20, 1.96, .84)) + V(0, .04 * sway, 0) + 1.6 * small
                h.way, h.up, h.elbow = V(s * .05, .95, .3), V(0, .3, -1), V(s * 1.5, 2.1, -.9)
                h.bends, h.spread, h.oppose = np.tile(np.array(CLENCH, float), (5, 1)), .4, -38
            elif kind == "sweep":
                angle = np.radians(80 + 3 * sway)
                h.at = V(s * np.sin(angle) * 1.66, (.88 if s > 0 else 1.20) + .04 * sway, .44 + np.cos(angle) * 1.80) + small
                h.way, h.up = V(s * np.sin(angle), -.05, np.cos(angle)), V(s * np.cos(angle), .55, -np.sin(angle))
                h.elbow = V(s * .95, 2.2, .5)
                slow_grasp(h, t, -.5, -.95)
                h.spread = 1.8
            elif kind == "snap":
                wide = 1.30 if len(sides) == 2 else 1.10
                h.at = V(s * (wide - .02 + .04 * sway), .95 if s > 0 else 1.18, 1.32) + small
                h.way, h.up, h.elbow = V(-s * .10, .05, 1), V(s, .45, 0), V(s * 1.4, 2.2, .6)
                slow_grasp(h, t, -.75, -1.)
                h.spread = 1.8
            else:       # la presa: la mano sopra, che si apre e si chiude piano
                h.at = (V(.80, .84, 1.66) if s > 0 else V(-1.16, 1.38, 1.30)) + V(0, .03 * sway, 0) + small
                h.way, h.up, h.elbow = V(-s * .15, -.55, 1), V(0, 1, .55), V(s * 1.5, 2.3, .5)
                slow_grasp(h, t, .35, -.9)
                h.spread = 1.6
        return a
    return go


def poised_cast(t):
    """Il colpo da lontano in arrivo: indica, e la gabbia si apre sulla massa che si accende."""
    a, q = looming(t), 2 * np.pi / 3
    small_points(a, .42, .42, 1.40)
    a.target = V(-.50, 1.75, 3.0)
    a.cage = .30 + .05 * np.sin(2 * q * t)
    a.glow = .55 + .15 * np.sin(2 * q * t)
    a.mass = a.mass + .010 * shiver(t)
    return a


def hit(t):
    """Colpito: si piega, le costole sbattono."""
    a = Look()
    back = key(t, (0, 0), (.08, 1, "out"), (.22, .85), (.95, 0))
    fold = key(t, (0, 0), (.13, 1, "out"), (.30, .8), (.95, 0))
    shake = ring(t - .08, 4, 5)
    a.hips = V(-.05, -.15, -.40) * back + V(.02, .015, .02) * shake
    a.hips_turn = V(-19, 8, 6) * back + V(0, 3, 3) * shake
    a.chest = V(30, 0, 0) * fold
    a.neck = V(-16, 0, 0) * fold
    a.head = key(t, (0, (2, 3, 11)), (.07, (-34, 14, 8), "out"), (.22, (26, -12, -16)), (.40, (10, 4, 16)), (.95, (2, 3, 11)))
    a.cage = .03 + .50 * fold
    a.rattle = .30 * abs(ring(t - .06, 7, 4.5)) if t > .06 else 0.0
    a.mass = V(0, .02, -.05) * back + V(.03, .02, .02) * shake
    a.mass_turn = V(20, 26, 14) * shake
    for k, s in (("SL", 1), ("SR", -1)):
        a.hands[k].at = a.hands[k].at + V(s * .34, .24, .16) * key(t, (0, 0), (.12, 1, "out"), (.35, .7), (.85, 0))
        a.hands[k].curl(-.8 * float(fold))
    return a


# A terra: dove finiscono le mani, il verso, da che parte sta il gomito.
FALLEN = dict(FL=((1.22, .10, 1.12), (.5, -.06, 1), (.9, 3, .2)), FR=((-1.10, .10, 1.24), (-.3, -.06, 1), (-1.0, 3, .2)),
              BL=((1.86, .10, .22), (1, -.06, .3), (1.3, 3, -.8)), BR=((-1.90, .10, .26), (-1, -.06, .4), (-1.4, 3, -.8)))
LIMP = dict(SL=((.50, .47, .40), (.2, -1, .3), (0, .2, 1), (.9, .9, .1)), SR=((-.52, .44, .42), (-.2, -1, .3), (0, .2, 1), (-.9, .9, .1)))


def lying(a, share=1.0, limp=1.0):
    """Le mani come stanno a terra. share può essere uno per braccio."""
    for k, (at, way, elbow) in FALLEN.items():
        h, q = a.hands[k], float(share[k]) if isinstance(share, dict) else share
        h.elbow = (h.elbow + a.hips) * (1 - q) + V(*elbow) * q - a.hips
        h.at, h.way = h.at * (1 - q) + V(*at) * q, h.way * (1 - q) + V(*way) * q
        h.bends = h.bends * (1 - q) + np.tile(V(4, -8, -14), (5, 1)) * q
        h.spread += (1.1 - h.spread) * q
    for k, (at, way, up, elbow) in LIMP.items():
        # Contate dal terreno, non dal busto: pendono e toccano terra.
        a.hands[k].limp = (limp, V(*at), V(*way), V(*up), V(*elbow))
        a.hands[k].bends = a.hands[k].bends * (1 - limp) + np.tile(V(-4, -14, -20), (5, 1)) * limp
    return a


def fallen_body(a, share=1.0):
    a.hips = a.hips + V(0, -.66, .04) * share
    a.neck, a.head = a.neck + V(8, 0, 4) * share, a.head * (1 - share) + V(10, 14, 16) * share
    a.mass = a.mass + V(0, -.01, .09) * share


def fall(t):
    """Le braccia cedono una dopo l'altra, il corpo cade, la gabbia si spalanca."""
    a, hit = Look(), FALL_AT
    drop = key(t, (0, 0), (.10, .02), (.24, .26, "in"), (.42, .30), (.58, .55, "in"), (.66, .57), (hit, 1, "in"))
    bounce = ring(t - hit, 2.6, 6.5)
    fallen_body(a, float(drop))
    a.hips = a.hips + V(0, .07 * abs(bounce) * smooth(hit, hit + .04, t), 0)
    a.hips_turn = key(t, (0, (0, 0, 0)), (.24, (4, 6, -9), "in"), (.42, (3, 5, -8)), (.58, (6, -6, 8), "in"), (hit, (4, 0, 0), "in"), (1.1, (0, 0, 0)))
    a.head = key(t, (0, (2, 3, 11)), (.24, (-8, 10, 22), "in"), (.58, (-6, -10, -14), "in"), (hit, (-14, 4, 0), "in"), (hit + .10, (27, 14, 14), "out"), (1.5, (10, 14, 16)))
    gives = {k: key(t, (at, 0), (at + .24, 1, "in")) for k, at in (("FL", .06), ("BR", .20), ("FR", .38), ("BL", .52))}
    lying(a, gives, float(key(t, (.5, 0), (hit + .08, 1, "in"))))
    a.cage = float(key(t, (0, .03), (hit - .02, .10), (hit + .10, 1.22, "out"), (hit + .24, .92), (hit + .40, 1.0)))
    a.rattle = .10 * abs(ring(t - hit - .1, 6, 5))
    a.mass = a.mass + V(0, -.02, .05) * bounce
    a.chest = V(8, 0, 0) * bounce
    return a


def downed(t):
    """A terra: ansima, e la massa si affaccia a guardare."""
    a, q = Look(), 2 * np.pi / 3
    breath = np.sin(2 * q * t)
    fallen_body(a)
    lying(a)
    a.hips = a.hips + V(0, .016 * breath + .008, .008 * breath)
    a.chest = V(-2.4 * breath, 0, 0)
    a.head = a.head + V(3 * np.sin(2 * q * t - .7), 3 * np.sin(q * t), 3 * np.sin(q * t + 1))
    a.cage = 1.0 + .05 * breath
    a.mass = a.mass + V(.045 * np.sin(q * t), .02 * np.sin(2 * q * t + 1), .035 + .035 * np.sin(q * t + 1.4))
    a.mass_turn = V(6 * np.sin(2 * q * t), 24 * np.sin(q * t), 8 * np.sin(2 * q * t + 1))
    a.hands["SR"].bends[1:3, 0] += 14 * max(0, np.sin(3 * q * t)) ** 6
    a.hands["FL"].bends[0:2, 0] += 10 * max(0, np.sin(2 * q * t + 2)) ** 6
    return a


STIR_SECONDS = 6.0
STIR_AT = .35


def stir(t):
    """A terra, creduto finito: niente, poi uno scatto e il volto è su, dritto verso chi guarda. Resta così,
    poi torna a stare a terra. Due giri di `downed`, che lo segue senza un salto."""
    a = downed(t)
    up = float(key(t, (0, 0), (STIR_AT, 0), (STIR_AT + .10, 1.18, "out"), (STIR_AT + .26, .95), (STIR_AT + .40, 1), (3.0, 1), (4.4, 0)))
    still = float(key(t, (0, 0), (STIR_AT, 0), (STIR_AT + .3, 1)))
    # Finché è spento la testa pende e la gabbia non respira.
    a.head = a.head + V(16, -6, -10) * (1 - still) * (1 - up) + V(-22, -14, 16) * up
    a.neck = a.neck + V(-8, 0, 0) * up
    a.chest = a.chest * still
    a.hands["FL"].bends[0:3, 0] += 22 * float(key(t, (STIR_AT - .05, 0), (STIR_AT + .12, 1, "out"), (2.2, .7), (4.2, 0)))
    return a


def rise(t):
    """La gabbia si richiude di colpo, poi si tira su un braccio alla volta."""
    a, shut = Look(), .30
    down = float(key(t, (0, 1), (.35, 1), (1.15, -.09), (1.6, 0)))
    fallen_body(a, down)
    leaves = {k: key(t, (at, 1), (at + .26, 0)) for k, at in (("FR", .38), ("BL", .52), ("FL", .70), ("BR", .84))}
    lying(a, leaves, float(key(t, (.10, 1), (.55, 0))))
    for k, share in leaves.items():
        a.hands[k].at = a.hands[k].at + V(0, .34, 0) * np.sin(np.pi * share)
    a.cage = float(key(t, (0, 1), (.12, 1.12), (shut, 0, "in"), (1.6, .03)))
    a.rattle = .14 * abs(ring(t - shut, 7, 6))
    a.mass = a.mass + V(0, 0, -.13) * key(t, (.12, 0), (shut, 1, "in"), (.8, 0))
    a.hips_turn = key(t, (0, (0, 0, 0)), (.55, (6, -5, 5)), (.85, (4, 5, -4)), (1.15, (-5, 0, 0)), (1.6, (0, 0, 0)))
    a.head = key(t, (0, (10, 14, 16)), (.30, (16, 14, 18)), (.95, (24, 4, -6)), (1.12, (-6, 0, -12), "out"), (1.6, (2, 3, 11)))
    return a


def small_grabs(a, share, flung):
    """Le mani piccole sul volto (share), poi scagliate in fuori (flung)."""
    for k, s in (("SL", 1), ("SR", -1)):
        h = a.hands[k]
        face = (HEAD + V(s * .165, -.055, .13), V(-s * .75, .62, .10), V(s * .35, .10, 1), T(s * .50, 1.28, .30))
        wide = (T(s * .74, 1.72, .42), V(s * .6, .75, .3), V(0, .3, -1), T(s * .46, 1.30, .16))
        for name, on, off in zip(("at", "way", "up", "elbow"), face, wide):
            value = getattr(h, name) * (1 - share) + on * share
            setattr(h, name, value * (1 - flung) + off * flung)
        h.curl(-.25 * share * (1 - flung) - flung)
        h.at = h.at + V(s * .10, 0, .10) * np.sin(np.pi * share) * (1 - flung)


def split(t):
    """Sotto metà vita: si afferra il volto e se lo apre in due. Poi resta aperto."""
    a, rip = Look(), SPLIT_AT
    grab = float(key(t, (.05, 0), (.45, 1), (2.0, 1), (2.55, 0)))
    flung = float(key(t, (rip - .04, 0), (rip + .16, 1, "out"), (2.0, 1), (2.45, .0)))
    strain = float(smooth(.45, rip, t) * (1 - smooth(rip, rip + .06, t)))
    scream = float(smooth(rip, rip + .06, t) * (1 - smooth(1.95, 2.3, t)))
    small_grabs(a, grab, flung)
    a.face = float(key(t, (.55, 0), (.60, .07, "out"), (.82, .07), (.87, .15, "out"), (1.04, .15), (1.08, .22, "out"), (rip - .03, .24), (rip + .07, 1.25, "out"), (rip + .20, .95), (rip + .34, 1.0)))
    a.hips = key(t, (0, (0, 0, 0)), (.45, (0, -.10, -.06)), (rip - .04, (0, -.14, -.08)), (rip + .10, (0, .12, .02), "out"), (1.9, (0, .05, .12)), (2.6, (0, 0, 0)))
    a.hips_turn = key(t, (0, 0), (.45, 9), (rip - .04, 12), (rip + .10, -9, "out"), (1.9, 6), (2.6, 0)) * V(1, 0, 0)
    a.chest = key(t, (0, 0), (.45, 9), (rip - .04, 13), (rip + .10, -12, "out"), (1.9, 0), (2.6, 0)) * V(1, 0, 0)
    a.head = key(t, (0, (2, 3, 11)), (.45, (14, 0, 0)), (rip - .04, (18, 0, 0)), (rip + .10, (-26, 0, -4), "out"), (1.55, (-14, 5, 6)), (1.95, (4, -3, 9)), (2.6, (2, 3, 11)))
    a.head = a.head + V(3, 9, 5) * shiver(t) * strain + V(2.5, 3, 3) * shiver(t) * scream
    a.hips = a.hips + .010 * shiver(t) * (strain + scream)
    a.cage = float(key(t, (0, .03), (rip - .04, 0), (rip + .10, .50, "out"), (1.9, .35), (2.15, .0, "in"), (2.6, .03)))
    a.rattle = .06 * scream * abs(np.sin(2 * np.pi * 9 * t)) + .10 * abs(ring(t - 2.15, 7, 7))
    a.glow = scream
    a.mass = V(0, 0, .10) * scream + .01 * shiver(t, 1) * scream
    a.ring = V(0, 0, 14) * ring(t - rip, 2, 3)
    return a


# Spezzato: ogni mano scivola lontano e il gomito cade.
BROKEN = dict(FL=((1.62, .10, 1.72), (.6, .02, 1)), FR=((-1.52, .10, 1.86), (-.5, .02, 1)),
              BL=((2.30, .10, -.55), (1, .02, -.2)), BR=((-2.34, .10, -.60), (-1, .02, -.25)))


# Quando la massa comincia a uscire dalla gabbia.
OUT_AT = DIE_AT + .40


def die(t):
    """Vinto: le braccia si spezzano una alla volta, la gabbia resta aperta e la massa ne scivola
    fuori, a terra. Mentre lo fa si disfa: quello lo fa il gioco (BossModel)."""
    a, crash = Look(), DIE_AT
    cracks = (("BL", .40), ("BR", 1.00), ("FL", 1.65), ("FR", 3.06))
    a.hips = key(t, (0, (0, 0, 0)), (.12, (0, -.03, -.10), "out"), (.40, (0, -.02, -.06)), (.62, (.10, -.20, -.10), "in"), (1.00, (.09, -.17, -.08)), (1.22, (.0, -.38, -.18), "in"), (1.65, (.0, -.35, -.15)),
                 (1.88, (.10, -.52, .02), "in"), (2.9, (.02, -.43, .10)), (3.06, (.02, -.45, .10)), (crash, (0, -.70, .12), "in"))
    a.hips_turn = key(t, (0, (0, 0, 0)), (.12, (-7, 0, 0), "out"), (.40, (-4, 0, 0)), (.62, (-5, 4, -12), "in"), (1.0, (-4, 4, -10)), (1.22, (-14, 0, 1), "in"), (1.65, (-12, 0, 2)),
                      (1.88, (3, 9, -15), "in"), (2.9, (6, 4, -9)), (3.06, (6, 4, -9)), (crash, (9, 0, 1), "in"), (4.2, (7, 0, 1)))
    a.head = key(t, (0, (2, 3, 11)), (.12, (-22, 6, 0), "out"), (.40, (6, 0, 6)), (.62, (12, 14, 24), "in"), (1.0, (2, 6, 14)), (1.22, (-20, -8, -18), "in"), (1.65, (0, -4, -8)), (1.88, (20, 10, 20), "in"),
                 (2.65, (-14, 0, 4)), (3.06, (-16, 0, 2)), (crash, (-20, 0, 0), "in"), (crash + .12, (14, 4, 4), "out"), (3.9, (18, 16, 18)), (4.6, (24, 24, 26)))
    r = ring(t - crash, 2.4, 6)
    a.hips = a.hips + V(0, .06 * abs(r) * smooth(crash, crash + .04, t), 0)
    for name, at in cracks:
        h, (to, way) = a.hands[name], BROKEN[name]
        q, late = key(t, (at, 0), (at + .22, 1, "in")), key(t, (crash - .20, 0), (crash, 1, "in"))
        s = 1 if name[1] == "L" else -1
        h.broken = True
        # Il gomito si rovescia: da in alto passa di fianco e finisce sotto.
        # A corpo crollato non c'è più posto sotto: giace di lato.
        turn = np.radians((150 - 35 * float(late)) * float(key(t, (at, 0), (at + .30, 1))))
        along = V(to[0], 0, to[2] - .1)
        up = V(0, np.cos(turn), 0) + unit(np.cross(V(0, s, 0), along)) * np.sin(turn)
        h.elbow = (h.at * (1 - q) + V(*to) * q) * .5 + V(0, .7, 0) + up * 3 - a.hips
        h.at = h.at * (1 - q) + V(*to) * q
        h.way = h.way * (1 - q) + V(*way) * q
        # Muore col palmo in su.
        roll = np.radians(150 * float(key(t, (at + .05, 0), (at + .45, 1)))) * -s
        h.up = V(-np.sin(roll) * way[2], np.cos(roll), np.sin(roll) * way[0])
        limp = np.tile(V(-10, -34, -40), (5, 1))
        h.bends = h.bends * (1 - q) + limp * q
        # Mentre si rovescia le dita passano di taglio: serve posto.
        h.at = h.at + V(0, .17 * abs(np.sin(roll)) * float(q), 0)
        a.rattle += .10 * abs(ring(t - at - .18, 7, 6))
    shake = float(smooth(1.9, 2.4, t) * (1 - smooth(3.0, 3.06, t)))
    a.hips = a.hips + .010 * shiver(t) * shake
    a.head = a.head + 2 * shiver(t) * shake
    # L'ultimo ordine: la mano piccola si tende verso il domatore, e cade.
    h, reach = a.hands["SR"], float(key(t, (2.0, 0), (2.85, 1), (3.12, 1)))
    out = (T(-.34, 1.62, .74), V(.05, .35, 1), V(0, 1, -.3), T(-.55, 1.22, .20), np.tile(V(14, 2, -6), (5, 1)))
    h.at, h.way, h.up, h.elbow, h.bends = (p * (1 - reach) + q * reach for p, q in zip((h.at, h.way, h.up, h.elbow, h.bends), out))
    h.at = h.at + V(-.14, 0, .06) * np.sin(np.pi * reach) + .008 * shiver(t) * reach
    for k, at, start in (("SL", crash - .1, 0), ("SR", 3.12, 0)):
        to, way, up, elbow = LIMP[k]
        share = float(key(t, (at, 0), (at + (.30 if k == "SL" else .55), 1, "in")))
        a.hands[k].limp = (share, V(*to) + V(0, -.12, .12), V(*way) + V(0, .4, .5), V(*up), V(*elbow))
        a.hands[k].bends = a.hands[k].bends * (1 - share) + np.tile(V(-6, -22, -26), (5, 1)) * share
    a.hands["SR"].bends[1, 0] += 16 * np.sin(np.pi * np.clip((t - 4.25) / .22, 0, 1))
    a.cage = float(key(t, (0, .03), (.12, .2, "out"), (.4, .08), (1.22, .16, "in"), (1.88, .22, "in"), (crash - .02, .3), (crash + .12, 1.2, "out"), (crash + .3, .94), (crash + .5, 1.0)))
    a.rattle += .10 * abs(ring(t - crash - .1, 6, 5))
    a.mass = V(0, -.01, .09) * smooth(crash, crash + .3, t) + V(0, -.03, .05) * r
    a.mass = a.mass + key(t, (OUT_AT, (0, 0, 0)), (OUT_AT + .35, (.01, .03, .16)), (OUT_AT + .75, (.03, .07, .40)), (OUT_AT + 1.35, (.05, .15, .66), "out"))
    a.mass_turn = key(t, (OUT_AT, (0, 0, 0)), (OUT_AT + .4, (12, -16, 6)), (OUT_AT + .9, (30, 14, -8)), (OUT_AT + 1.35, (44, 6, 0), "out"))
    return a


# --- Nella tana ---------------------------------------------------------------------------------
WALK_SECONDS, WALK_STRIDE, WALK_DOWN = 1.6, .70, .72


def walk(t):
    """Si avvicina piano, una mano alla volta, alto sulle braccia: pesa. La testa resta sul bersaglio."""
    a, p = Look(), t / WALK_SECONDS
    w = 2 * np.pi * p
    a.hips = V(.075 * np.sin(w + .3), -.10 + .030 * np.sin(2 * w + .4), .03 + .02 * np.sin(2 * w))
    a.hips_turn = V(6 + 1.5 * np.sin(2 * w), 5 * np.sin(w), -5 * np.sin(w + .3))
    a.chest = V(3, -3 * np.sin(w), 0)
    a.head = V(-5 + 2 * np.sin(2 * w), -4 * np.sin(w), 10 + 6 * np.sin(w + .9))
    a.ring = V(0, 0, 3 * np.sin(w - .8))
    a.cage = .03
    a.mass = V(.018 * np.sin(w), .012 * np.sin(2 * w), .02)
    for k, wide, phase in (("BL", .02, 0), ("FL", .24, .25), ("BR", .02, .5), ("FR", .10, .75)):
        h, q = a.hands[k], (p - phase) % 1.0
        s = 1 if k[1] == "L" else -1
        if q < WALK_DOWN:
            step, lift = .5 - q / WALK_DOWN, 0.0
        else:
            u = (q - WALK_DOWN) / (1 - WALK_DOWN)
            step, lift = -.5 + float(smooth(0, 1, u)), np.sin(np.pi * u) ** 1.2
        # Davanti le mani si alzano di più, e ricadono con le dita aperte.
        h.at = h.at + V(s * (wide + .12 * lift), (.50 if k[0] == "F" else .34) * lift, step * WALK_STRIDE + (.10 if k[0] == "F" else 0))
        h.elbow = h.elbow + V(s * (wide + .25), .25, step * .3)
        h.way = h.way + V(0, -.5 * lift, 0)
        h.curl(-.55 * lift * float(smooth(.5, .8, (q - WALK_DOWN) / (1 - WALK_DOWN))) + .3 * lift * (1 - float(smooth(.5, .8, (q - WALK_DOWN) / (1 - WALK_DOWN)))))
    return a


# Dorme accucciato: le mani vicine, il corpo in mezzo, il mento sul petto.
ASLEEP = dict(FL=((.86, .10, 1.02), (-.35, -.06, 1), (1.35, 2.2, .1)), FR=((-.98, .10, .92), (.30, -.06, 1), (-1.45, 2.2, .0)),
              BL=((1.42, .10, -.10), (.9, -.06, .5), (1.4, 2.4, -.7)), BR=((-1.46, .10, -.20), (-.9, -.06, .4), (-1.4, 2.4, -.8)))


def curled(a, share):
    """Quanto è accucciato (share da 0 a 1; per le mani anche uno per braccio)."""
    each = share if isinstance(share, dict) else {}
    body = each.get("body", share) if each else share
    a.hips = a.hips + V(0, -.60, -.06) * body
    a.hips_turn = a.hips_turn + V(12, 0, 0) * body
    a.chest = a.chest + V(14, 0, 0) * body
    a.neck = a.neck + V(16, 0, 0) * body
    a.head = a.head * (1 - body) + V(24, 6, 12) * body
    for k, (at, way, elbow) in ASLEEP.items():
        h, q = a.hands[k], each.get(k, body)
        h.elbow = (h.elbow + a.hips) * (1 - q) + V(*elbow) * q - a.hips
        h.at, h.way = h.at * (1 - q) + V(*at) * q, h.way * (1 - q) + V(*way) * q
        h.bends = h.bends * (1 - q) + np.tile(V(10, -20, -34), (5, 1)) * q
    return a


def asleep(t):
    """Dorme nella tana: respira forte e piano, le mani piccole abbracciano la gabbia, e la massa dentro no: gira."""
    a, q = Look(), 2 * np.pi / 5
    breath = np.sin(q * t)
    curled(a, 1.0)
    a.hips = a.hips + V(0, .035 * breath, 0)
    a.chest = a.chest + V(-4 * breath, 0, 0)
    a.head = a.head + V(-3 * np.sin(q * t - .5), 0, 0)
    a.cage = .05 + .05 * breath
    a.mass = V(.02 * np.sin(q * t), .01 * np.sin(2 * q * t), .01)
    a.mass_turn = V(8 * np.sin(q * t), 20 * np.sin(q * t + 1), 0)
    a.glow = .18 + .14 * np.sin(2 * q * t)
    for i in range(5):
        a.hands["FL"].bends[i, 0] += 14 * max(0, np.sin(q * t * 2 + 1 - i * .4)) ** 8
    return a


def screams(a, t, begins, ends):
    """L'urlo della tana, a maschera chiusa (deciso da Davide il 2026-12-27: la prima volta che si apre è nel
    duello): trema tutto, le costole si spalancano e la massa si accende."""
    on = float(smooth(begins, begins + .08, t) * (1 - smooth(ends - .05, ends + .12, t)))
    shake = shiver(t) * on
    a.cage = max(a.cage, .85 * on)
    a.rattle = .07 * on * abs(np.sin(2 * np.pi * 9 * t)) + .10 * abs(ring(t - ends - .08, 7, 7))
    a.glow = on
    a.mass = a.mass + V(0, 0, .10) * on + .012 * shiver(t, 1) * on
    a.head = a.head + V(2.5, 3, 3) * shake
    a.hips = a.hips + .012 * shake
    a.ring = V(0, 0, 14) * ring(t - begins, 2, 3)
    return on


WAKE_SECONDS, WAKE_AT = 2.4, 26 / FPS


def wake(t):
    """Si sveglia: le dita graffiano, la testa scatta su, il corpo si tira in piedi di botto e urla."""
    a, up = Look(), WAKE_AT
    curled(a, dict(body=float(key(t, (.20, 1), (.34, 1.06), (.72, -.10, "in"), (up, 0))),
                   **{k: float(key(t, (at, 1), (at + .24, 0))) for k, at in (("FL", .36), ("BR", .42), ("FR", .52), ("BL", .58))}))
    for k, at in (("FL", .36), ("BR", .42), ("FR", .52), ("BL", .58)):
        a.hands[k].at = a.hands[k].at + V(0, .42, 0) * np.sin(np.pi * np.clip((t - at) / .24, 0, 1))
    snaps = float(key(t, (.04, 0), (.12, 1, "out"), (.50, 1), (.75, 0)))
    a.neck = a.neck + V(-26, 0, 0) * snaps
    a.head = a.head + V(-22, 10, 10) * snaps
    rears(a, t, up - .10, 1.85, 2.3)
    screams(a, t, up, 1.80)
    for i in range(5):
        a.hands["FL"].bends[i, 0] += 26 * np.sin(np.pi * np.clip((t - .02 * i) / .20, 0, 1))
    return a


def rears(a, t, begins, ends, rest):
    """Si erge e apre il petto."""
    a.hips = a.hips + key(t, (begins, (0, 0, 0)), (begins + .16, (0, .15, .03), "out"), (ends, (0, .10, .10)), (rest, (0, 0, 0)))
    a.hips_turn = a.hips_turn + key(t, (begins, 0), (begins + .16, -11, "out"), (ends, 2), (rest, 0)) * V(1, 0, 0)
    a.chest = a.chest + key(t, (begins, 0), (begins + .16, -13, "out"), (ends, -3), (rest, 0)) * V(1, 0, 0)
    a.head = a.head + key(t, (begins, (0, 0, 0)), (begins + .16, (-24, -3, -12), "out"), (ends, (-10, 2, -4)), (rest, (0, 0, 0)))


ROAR_SECONDS, ROAR_AT = 1.9, 15 / FPS


def roar(t):
    """Si arrabbia: si raccoglie, poi si impenna sulle braccia di dietro con le mani davanti spalancate, e urla."""
    a, up = Look(), ROAR_AT
    low = float(key(t, (0, 0), (.28, 1), (up - .06, 1), (up + .04, 0, "in")))
    high = float(key(t, (up - .20, 0), (up + .12, 1), (1.28, .94), (1.66, 0)))
    a.hips = V(0, -.20, -.06) * low + V(0, .10, -.10) * high
    a.hips_turn = V(9, 0, 0) * low + V(-17, 0, 0) * high
    a.chest = V(8, 0, 0) * low + V(-9, 0, 0) * high
    a.head = a.head + V(2, 3, 11) * (1 - high) + V(-16, -2, -8) * high + V(12, 0, 0) * low
    for k in ("FL", "FR"):
        s, _k = flank(k[1])
        h = a.hands[k]
        sway = shiver(t, 2 + s) * high
        h.at = h.at * (1 - high) + V(s * 1.28, 2.28, .72) * high + V(s * .20, .30, .10) * np.sin(np.pi * high) + .02 * sway
        h.way = h.way * (1 - high) + V(s * .25, .80, .50) * high
        h.up = h.up * (1 - high) + V(0, .50, -.80) * high
        h.elbow = h.elbow * (1 - high) + V(s * 1.45, 1.80, -.2) * high
        h.curl(-.95 * high)
        h.spread = h.spread * (1 - high) + 1.9 * high
    screams(a, t, up, 1.25)
    return a


# --- L'ingresso nella tana (docs/superpowers/specs/2026-12-27-ingresso-boss-design.md) --------------
# La mano che sale resta su fino a HELD_AT, poi si piantano tutte: qui, una alla volta.
ARISE_SECONDS, HELD_AT, RISEN_AT = 7.6, 3.0, 6.7
PLANTS = (("FR", HELD_AT, .34), ("FL", 3.62, .36), ("BR", 4.22, .34), ("BL", 4.62, .34))


def arise(t):
    """Esce dalla terra, piano: una mano sola che sale e si apre; poi si pianta, arrivano le altre, e il corpo
    si tira su a fatica, a strappi. La testa resta giù fino all'ultimo."""
    a = Look()
    deep = float(key(t, (0, 1), (4.70, 1), (5.15, .70), (5.42, .74), (5.95, .34), (6.22, .38), (6.85, -.03), (ARISE_SECONDS, 0)))
    pull = max(deep, 0)
    a.hips = V(0, -2.80, -.10) * deep
    a.hips_turn = V(16, 0, 0) * pull + V(0, 5, 5) * np.sin(3 * np.pi * np.clip((t - 4.7) / 2.2, 0, 1)) * pull
    a.chest = V(12, 0, 0) * pull
    # Ciondola, poi si alza per ultima.
    up = float(smooth(6.35, 7.3, t))
    a.neck = V(18, 0, 0) * (1 - up)
    a.head = V(26, 4, 20) * (1 - up) + V(2, 3, 11) * up + V(0, 0, 7) * np.sin(3 * np.pi * np.clip((t - 4.7) / 2.2, 0, 1)) * (1 - up)
    for k, at, takes in PLANTS:
        s, first = (1 if k[1] == "L" else -1), k == "FR"
        h, home = a.hands[k], Hand(k)
        below = V(home.at[0] * .95, -1.35, home.at[2] * .80)
        high = V(home.at[0] * 1.10, 1.62 if first else 1.20 if k[0] == "F" else .85, home.at[2] * .90)
        if first:
            # Sale così piano che chi le dà le spalle non se ne accorge.
            h.at = key(t, (.10, below), (1.20, below * .45 + high * .55 + V(0, .0, .04)), (2.50, high), (at, high + V(0, .06, -.04)), (at + takes, home.at, "in"))
        else:
            h.at = key(t, (at - .34, below), (at - .06, high, "out"), (at, high), (at + takes * .7, home.at, "in"))
        falls = float(smooth(at, at + takes * (1 if first else .7), t))
        h.way = home.way * falls + V(s * .10, 1, .30) * (1 - falls)
        h.up = home.up * falls + V(0, .35, -1) * (1 - falls)
        h.elbow = home.elbow + V(s * .3, .4, 0) * pull
        h.broken = deep > .02
        grip = float(key(t, (at + takes, 1), (6.5, .8), (7.2, 0)))
        if first:
            # Le dita escono raccolte e si aprono una alla volta.
            for i in range(5):
                open_ = float(key(t, (.9 + .16 * i, .75), (1.75 + .16 * i, -.95), (at, -1), (at + takes, .30, "in"), (5.9, .25), (6.6, 0)))
                end = np.array(FIST if open_ > 0 else CLAW_OPEN, float)
                h.bends[i] = h.rest + (end - h.rest) * abs(open_) + V(6, 0, 0) * np.sin(2 * t - i) * (t < at)
        else:
            h.curl(key(t, (at - .2, -.6), (at, -1), (at + takes * .7, .30, "in"), (5.9, .25), (6.6, 0)))
        h.spread = float(key(t, (at, 1.8), (6.6, 1.6), (7.3, home.spread)))
        # Ogni mano che si pianta scuote il resto.
        a.rattle += .05 * abs(ring(t - at - takes, 6, 6))
        a.hips = a.hips + .02 * grip * shiver(t, .3 * s) * (4.7 < t < 6.8)
    a.cage = .03 + .10 * float(smooth(6.5, 6.9, t) * (1 - smooth(6.9, 7.6, t)))
    a.glow = .35 * float(smooth(6.6, 7.2, t) * (1 - smooth(7.2, 7.6, t)))
    return a


BOW_SECONDS = 3.6


# Per abbassarsi le mani davanti fanno un passo in fuori, una alla volta: da vicino alla spalla il gomito
# finirebbe dall'altra parte. Mano: (di quanto si sposta, quando parte, quando arriva).
STEPS = {"FR": (V(-.36, 0, .12), .20, .70), "FL": (V(.48, 0, .34), .72, 1.25)}


def bowed(share, t, breath=None):
    """Quanto è chinato fino all'altezza di un uomo: le mani restano dov'erano, i gomiti gli salgono sopra."""
    a = Look()
    q = 2 * np.pi / 3.6
    b = t if breath is None else breath
    a.hips = V(.02 * np.sin(q * b), -.62 + .012 * np.sin(2 * q * b), .22) * share
    a.hips_turn = V(40, -4, 0) * share
    a.chest = V(14, 0, 0) * share
    a.neck = V(-14, 0, 0) * share
    a.head = V(2, 3, 11) * (1 - share) + V(-34, 0, 0) * share
    a.cage = .03 + .05 * share * (.5 + .5 * np.sin(2 * q * b))
    a.mass = V(0, 0, .07) * share
    for k in ("FL", "FR", "BL", "BR"):
        s = 1 if k[1] == "L" else -1
        h = a.hands[k]
        if k in STEPS:
            way, begins, ends = STEPS[k]
            h.at = h.at + way * float(smooth(begins, ends, t)) + V(0, .30, 0) * np.sin(np.pi * np.clip((t - begins) / (ends - begins), 0, 1))
        else:
            h.at = h.at + V(s * .10, 0, 0) * share
        h.elbow = h.elbow + V(s * 1.3, .45, -.30) * share
    # Le mani piccole tengono la gabbia da più in alto: sotto c'è la terra.
    for k, s in (("SL", 1), ("SR", -1)):
        a.hands[k].at = a.hands[k].at + V(s * .10, .20, .02) * share
    slow_grasp(a.hands["SL"], t, .3, .5)
    slow_grasp(a.hands["SR"], t, .3, .5, 1.5)
    return a


def bow(t):
    """Abbassa il volto fino a quello del domatore e lo guarda: la testa si piega piano da una parte, poi
    dall'altra. Non minaccia: lo riconosce."""
    share = float(key(t, (0, 0), (1.75, 1.04), (2.2, 1)))
    a = bowed(share, t)
    a.head = a.head + V(0, 0, 1) * key(t, (0, 0), (1.3, 6), (1.9, 6), (2.7, 24), (BOW_SECONDS, 26)) * share + V(0, 0, 0)
    return a


LEER_SECONDS = 7.5       # cinque giri delle mani piccole, due del respiro


def leer(t):
    """Chinato all'altezza di un uomo, non si muove più: respira, e piega piano la testa da una parte e dall'altra,
    come chi studia qualcosa. Comincia da dove finisce bow e gira in tondo."""
    a = bowed(1.0, BOW_SECONDS + t, t * 7.2 / LEER_SECONDS)
    a.head = a.head + V(0, 0, 1) * key(t, (0, 26), (1.4, 27), (3.3, -9), (4.6, -9), (LEER_SECONDS, 26)) + V(3, 0, 0) * np.sin(2 * np.pi * t / LEER_SECONDS)
    return a


COMMAND_SECONDS = 1.7


def command(t):
    """Dà l'ordine: si rialza, e una mano enorme sale fin sopra di lui, il palmo verso terra. Finisce pronta ad abbattersi."""
    k = float(key(t, (0, 0), (1.25, 1.03), (COMMAND_SECONDS, 1)))
    lift = float(key(t, (.30, 0), (1.30, 1.02), (COMMAND_SECONDS, 1)))
    low, high = bowed(1.0, BOW_SECONDS), READIES["ready_crushL"][0](0)
    low.head = low.head + V(0, 0, 26)
    a = Look()
    for name in ("hips", "hips_turn", "chest", "neck", "head", "mass", "mass_turn", "ring", "target"):
        setattr(a, name, getattr(low, name) * (1 - k) + getattr(high, name) * k)
    a.cage = low.cage * (1 - k) + high.cage * k
    for name, h in a.hands.items():
        q = lift if name == "FL" else k
        for part in ("at", "way", "up", "elbow", "bends"):
            setattr(h, part, getattr(low.hands[name], part) * (1 - q) + getattr(high.hands[name], part) * q)
        h.spread = low.hands[name].spread * (1 - q) + high.hands[name].spread * q
    # La mano gira larga: il gomito resta sempre in fuori.
    bump = np.sin(np.pi * np.clip(lift, 0, 1))
    a.hands["FL"].at = a.hands["FL"].at + V(.70, .05, .10) * bump
    a.hands["FL"].elbow = a.hands["FL"].elbow + V(1.2, .3, -.3) * bump
    return a


# In agguato prima di ogni colpo: "ready_" e il nome del colpo.
READIES = {"ready_" + kind + sides: (poised(kind, "LR" if sides == "B" else sides), 3.0, True, None)
           for kind, all_sides in (("slam", "LRB"), ("pound", "LR"), ("sweep", "LR"), ("snap", "LRB"), ("grab", "LR")) for sides in all_sides}
READIES["ready_crushL"] = (overhead("L"), 3.0, True, None)
READIES["ready_cast"] = (poised_cast, 3.0, True, None)

# Nome: (funzione, secondi, si ripete, dopo quanto colpisce).
CLIPS = {
    "idle": (idle, 6.0, True, None), "twitch": (twitch, 1.9, False, None), "point": (point("R"), 2.3, False, None), "pointL": (point("L"), 2.3, False, None),
    "crushL": (crush("L"), 2.0, False, SLAM_AT),
    "slamL": (slam("L"), 2.0, False, SLAM_AT), "slamR": (slam("R"), 2.0, False, SLAM_AT), "poundL": (pound("L"), 1.5, False, POUND_AT), "poundR": (pound("R"), 1.5, False, POUND_AT), "sweepL": (sweep("L"), 1.95, False, SWEEP_AT), "sweepR": (sweep("R"), 1.95, False, SWEEP_AT),
    "snapL": (snap("L"), 1.9, False, SNAP_AT), "snapR": (snap("R"), 1.9, False, SNAP_AT), "slamB": (both(slam), 2.0, False, SLAM_AT), "snapB": (maw, 1.9, False, SNAP_AT), "grabL": (grab("L"), 5.2, False, GRAB_AT), "grabR": (grab("R"), 5.2, False, GRAB_AT),
    "fists": (fists, 1.0, False, None),
    "cast": (cast, 2.1, False, CAST_AT), "stuck": (stuck("R"), 3.0, True, None), "stuckL": (stuck("L"), 3.0, True, None),
    "run": (run, RUN_SECONDS, True, None), "loom": (loom, 3.0, True, None), **READIES, "hit": (hit, .95, False, None),
    "fall": (fall, 1.6, False, FALL_AT), "downed": (downed, 3.0, True, None), "stir": (stir, STIR_SECONDS, False, None), "rise": (rise, 1.6, False, None), "split": (split, 2.6, False, SPLIT_AT), "die": (die, 5.0, False, DIE_AT),
    # Nella tana.
    "walk": (walk, WALK_SECONDS, True, None), "asleep": (asleep, 5.0, True, None), "wake": (wake, WAKE_SECONDS, False, WAKE_AT), "roar": (roar, ROAR_SECONDS, False, ROAR_AT),
    "arise": (arise, ARISE_SECONDS, False, None), "bow": (bow, BOW_SECONDS, False, None), "leer": (leer, LEER_SECONDS, True, None), "command": (command, COMMAND_SECONDS, False, None),
}


def make_clips(m, only=None):
    """{nome: (pose, si ripete)}, a FPS fotogrammi al secondo."""
    out = {}
    for name, (go, seconds, loop, _hit) in CLIPS.items():
        if only and name not in only:
            continue
        count = int(round(seconds * FPS)) + 1
        poses = [build(m, go(i / FPS)) for i in range(count)]
        dangle(m, poses[:-1] if loop else poses, loop, 6.0 if name == "run" else 0.0)
        if loop:
            poses[-1] = Pose(m)
            poses[-1].update(poses[0])
            poses[-1].pull = poses[0].pull
        out[name] = (poses, loop)
    return out
