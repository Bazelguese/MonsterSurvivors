"""I movimenti del domatore in 3D (docs/superpowers/specs/2026-12-26-animazioni-domatore-design.md).

Lo usa tools/tamer_model.py, che li sforna. Il carattere è "teso e pronto" (Davide, 2026-12-26):
ginocchia piegate, testa che scatta a controllare i lati, corsa bassa e veloce.

Fermo, gesto, corsa e frenata sono scritti come `Body`: dove sta il bacino, dove poggia ogni piede,
come sono messi busto e braccia. Gambe e mani le trova il calcolo (`solve`), così un piede a terra
resta dov'è. Gli altri sono ancora scritti osso per osso (`Pose`).
Cappotto e sciarpa qui hanno solo la posa di riposo: li muove il gioco (scripts/systems/tamer_cloth.gd).
"""
import numpy as np

from model_core import axis_rot, quat, rot, smooth

# --- Lo scheletro ----------------------------------------------------------------------------
ARM = np.array([0.60, -0.80, 0.0])
SHOULDER = np.array([0.176, 1.314, -0.005])
UPPER, FORE = 0.27, 0.25
ELBOW = SHOULDER + ARM * UPPER
WRIST = ELBOW + ARM * FORE
TAIL_TOP = np.array([0.100, 1.440, -0.105])
TAIL_WAY = np.array([0.50, -0.80, -0.40]) / np.linalg.norm([0.50, -0.80, -0.40])
TAIL_STEP = 0.17
SHORT_TOP = np.array([0.082, 1.425, -0.112])
SHORT_WAY = np.array([0.40, -0.86, -0.22]) / np.linalg.norm([0.40, -0.86, -0.22])


def mirror(p):
    return np.asarray(p, float) * (-1, 1, 1)


def bones():
    out = [("hips", None, (0, 0.92, 0)), ("spine", "hips", (0, 1.02, 0)), ("chest", "spine", (0, 1.17, 0)),
           ("neck", "chest", (0, 1.41, -0.01)), ("head", "neck", (0, 1.475, 0))]
    for side, f in (("L", lambda p: np.asarray(p, float)), ("R", mirror)):
        out += [("arm" + side, "chest", f(SHOULDER)), ("fore" + side, "arm" + side, f(ELBOW)), ("hand" + side, "fore" + side, f(WRIST)),
                ("thigh" + side, "hips", f((0.095, 0.88, 0))), ("shin" + side, "thigh" + side, f((0.105, 0.475, 0.01))),
                ("foot" + side, "shin" + side, f((0.110, 0.095, -0.015))),
                ("back" + side, "spine", f((0.09, 0.98, -0.11))), ("backlow" + side, "back" + side, f((0.13, 0.70, -0.20))),
                ("front" + side, "spine", f((0.15, 0.98, 0.05))), ("frontlow" + side, "front" + side, f((0.21, 0.70, 0.09)))]
    parent = "chest"
    for k in range(4):
        out.append(("tail%d" % k, parent, TAIL_TOP + TAIL_WAY * TAIL_STEP * k))
        parent = "tail%d" % k
    parent = "chest"
    for k in range(2):
        out.append(("short%d" % k, parent, SHORT_TOP + SHORT_WAY * TAIL_STEP * k))
        parent = "short%d" % k
    return out


# --- Le pose osso per osso -------------------------------------------------------------------
ELBOW_L = np.cross(ARM, (0, 0, 1))
ELBOW_R = np.cross(mirror(ARM), (0, 0, 1))


class Pose(dict):
    """Una posa: turn(osso, x, y, z) in gradi, gli arti con le loro scorciatoie."""

    def turn(self, bone, x=0.0, y=0.0, z=0.0):
        old = self.get(bone, (np.eye(3), np.zeros(3)))
        self[bone] = (rot(x, y, z) @ old[0], old[1])
        return self

    def move(self, bone, x=0.0, y=0.0, z=0.0):
        old = self.get(bone, (np.eye(3), np.zeros(3)))
        self[bone] = (old[0], old[1] + (x, y, z))
        return self

    def arm(self, side, swing=0.0, close=22.0, bend=12.0, roll=0.0, wrist=0.0):
        """swing: avanti (+) o indietro; close: quanto è vicino al corpo; bend: gomito; roll: verso il petto."""
        s = 1 if side == "L" else -1
        self["arm" + side] = (axis_rot((0, 1, 0), -roll * s) @ rot(-swing, 0, -close * s), np.zeros(3))
        self["fore" + side] = (axis_rot(ELBOW_L if side == "L" else ELBOW_R, bend), np.zeros(3))
        self["hand" + side] = (axis_rot(ELBOW_L if side == "L" else ELBOW_R, wrist), np.zeros(3))
        return self

    def leg(self, side, swing=0.0, bend=0.0, foot=0.0, out=0.0):
        """swing: coscia avanti (+); bend: ginocchio; foot: punta in su (+); out: gambe larghe."""
        s = 1 if side == "L" else -1
        self["thigh" + side] = (rot(-swing, 0, out * s), np.zeros(3))
        self["shin" + side] = (rot(bend), np.zeros(3))
        self["foot" + side] = (rot(-foot, 0, -out * s), np.zeros(3))
        return self

    def cloth(self, back=0.0, front=0.0, side=0.0, low=0.5, twist=0.0):
        """Le falde: back = quella dietro si alza, front = quella davanti si apre in fuori."""
        for s, name in ((1, "L"), (-1, "R")):
            self["back" + name] = (rot(back + twist * s, 0, side * s), np.zeros(3))
            self["backlow" + name] = (rot(back * low + twist * s * .6, 0, side * s * low), np.zeros(3))
            self["front" + name] = (rot(front + twist * s, 0, side * s * 1.4), np.zeros(3))
            self["frontlow" + name] = (rot(front * low, 0, side * s * low), np.zeros(3))
        return self

    def tails(self, lift=0.0, wave=0.0, phase=0.0, sway=0.0, lag=.9):
        """La sciarpa: lift = quanto si alza dietro, wave = l'onda che la percorre."""
        for k in range(4):
            self["tail%d" % k] = (rot(lift * (.62 if k == 0 else .20) + wave * np.sin(phase - k * lag), 0, sway * np.sin(phase * 1.0 - k * lag + 1)), np.zeros(3))
        for k in range(2):
            self["short%d" % k] = (rot(lift * (.50 if k == 0 else .24) + wave * np.sin(phase + 1.3 - k * lag), 0, -sway * np.sin(phase - k * lag)), np.zeros(3))
        return self

# --- Gambe e braccia per calcolo --------------------------------------------------------------
NAMES = [b[0] for b in bones()]
PARENTS = [NAMES.index(b[1]) if b[1] else -1 for b in bones()]
REST = np.array([b[2] for b in bones()], float)
SOLES = {}          # i punti di ogni piede, rispetto alla caviglia: li dà learn_soles
BALL = .165         # la punta dello stivale: è lì che gira quando spinge
HEEL = -.050


def learn_soles(m):
    for side in "LR":
        k = NAMES.index("foot" + side)
        SOLES[side] = m.pos[(m.joints[:, 0] == k) & (m.amounts[:, 0] > .6)] - REST[k]


def place(p, bone):
    """Dove sta e come è girato un osso, nel mondo."""
    k = NAMES.index(bone)
    r, move = p.get(bone, (np.eye(3), np.zeros(3)))
    if PARENTS[k] < 0:
        return r, REST[k] + move
    pr, po = place(p, NAMES[PARENTS[k]])
    return pr @ r, po + pr @ (REST[k] - REST[PARENTS[k]] + move)


def frame(way, pole):
    way = way / np.linalg.norm(way)
    pole = pole - way * (pole @ way)
    pole = pole / np.linalg.norm(pole)
    return np.stack([np.cross(way, pole), way, pole], 1)


def limb(p, upper, lower, end, target, pole, rest_pole):
    """Due ossa che arrivano a un punto, col ginocchio (o il gomito) dalla parte di pole."""
    a, b, c = (REST[NAMES.index(n)] for n in (upper, lower, end))
    parent, _ = place(p, NAMES[PARENTS[NAMES.index(upper)]])
    p.pop(upper, None)
    start = place(p, upper)[1]
    one, two = np.linalg.norm(b - a), np.linalg.norm(c - b)
    way = target - start
    far = np.linalg.norm(way)
    way = way / far
    far = min(far, (one + two) * .998)
    along = (one ** 2 - two ** 2 + far ** 2) / (2 * far)
    pole = np.asarray(pole, float)
    side = pole - way * (pole @ way)
    side = side / np.linalg.norm(side)
    joint = start + way * along + side * np.sqrt(max(one ** 2 - along ** 2, 0))
    tip = start + way * far
    rest_pole = np.asarray(rest_pole, float)
    first = frame(joint - start, side) @ frame(b - a, rest_pole).T
    second = frame(tip - joint, side) @ frame(c - b, rest_pole).T
    p[upper] = (parent.T @ first, np.zeros(3))
    p[lower] = (first.T @ second, np.zeros(3))
    return second


def slerp(a, b, k):
    p, q = quat(a), quat(b)
    if p @ q < 0:
        q = -q
    w = p + (q - p) * k
    x, y, z, s = w / np.linalg.norm(w)
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * s), 2 * (x * z + y * s)],
                     [2 * (x * y + z * s), 1 - 2 * (x * x + z * z), 2 * (y * z - x * s)],
                     [2 * (x * z - y * s), 2 * (y * z + x * s), 1 - 2 * (x * x + y * y)]])


class Body(dict):
    """hips = (destra-sinistra, quota, avanti); hips_turn, spine, chest, neck, head = gradi (x, y, z);
    footL/R = (x, z, punta in su, girato in fuori, staccato da terra); armL/R = come Pose.arm;
    cloth = (dietro, davanti, larghe); tails = quanto si alza la sciarpa; reach = quanto la mano destra
    va a prendere il guantone."""

    def __init__(self, **parts):
        super().__init__({k: np.array(v, float) for k, v in parts.items()})

    def but(self, **parts):
        return Body(**{**self, **parts})

    def plus(self, **parts):
        return Body(**{**self, **{k: self[k] + np.array(v, float) for k, v in parts.items()}})

    def to(self, other, k):
        return Body(**{n: v + (other[n] - v) * k for n, v in self.items()})


def ankle(side, foot):
    """Dove sta la caviglia: il piede gira sulla punta o sul tacco, mai sotto terra."""
    s = 1 if side == "L" else -1
    x, z, pitch, out, lift = foot
    r = rot(-pitch, out * s, 0)
    pivot = np.array((0, -.095, BALL if pitch < 0 else HEEL))
    shift = rot(0, out * s, 0) @ pivot - r @ pivot
    low = (SOLES[side] @ r.T)[:, 1].min()
    return np.array((x + shift[0], -low + lift, z + shift[2])), r


def solve(b):
    p = Pose()
    p.turn("hips", *b["hips_turn"]).move("hips", *(b["hips"] - REST[0]))
    for bone in ("spine", "chest", "neck", "head"):
        p.turn(bone, *b[bone])
    for side in "LR":
        s = 1 if side == "L" else -1
        spot, r = ankle(side, b["foot" + side])
        knee = rot(0, b["foot" + side][3] * s * .8 + b["hips_turn"][1] * .3, 0) @ np.array((s * .12, 0, 1))
        shin = limb(p, "thigh" + side, "shin" + side, "foot" + side, spot, knee, (0, 0, 1))
        p["foot" + side] = (shin.T @ r, np.zeros(3))
        p.arm(side, *b["arm" + side])
    grip = float(b["reach"][0])
    if grip > 0:
        free = {n: p[n] for n in ("armR", "foreR", "handR")}
        turned, wrist = place(p, "handL")
        target = wrist + turned @ np.array((-.035, .015, .065))
        fore = limb(p, "armR", "foreR", "handR", target, (-.6, -.7, -.35), (0, 0, -1))
        p["handR"] = (np.eye(3), np.zeros(3))
        for n in free:
            p[n] = (slerp(free[n][0], p[n][0], grip), np.zeros(3))
    hang(p, *b["cloth"])
    return p.tails(b["tails"][0], 0, 0, 0)


def hang(p, back, front, side):
    """Le falde pendono verso terra anche se il busto è piegato."""
    p.cloth(back, front, side)
    turned = place(p, "spine")[0]
    level = turned.T @ rot(0, np.degrees(np.arctan2(turned[0, 2], turned[2, 2])), 0)
    down = slerp(np.eye(3), level, .8)
    for name in ("backL", "backR", "frontL", "frontR"):
        p[name] = (down @ p[name][0], np.zeros(3))


def mix(a, b, k):
    """Da una posa all'altra, osso per osso."""
    out = Pose()
    for n in NAMES:
        (ra, ma), (rb, mb) = (q.get(n, (np.eye(3), np.zeros(3))) for q in (a, b))
        out[n] = (slerp(ra, rb, k), ma + (mb - ma) * k)
    return out


def spline(t, keys, period=None):
    """Una curva morbida per i momenti dati: keys = [(quando, valore o elenco)]. Con period si chiude."""
    ts = np.array([k[0] for k in keys], float)
    vs = np.array([np.atleast_1d(k[1]) for k in keys], float)
    if period:
        t = (t - ts[0]) % period + ts[0]
        ts = np.concatenate([[ts[-1] - period], ts, [ts[0] + period, ts[1] + period]])
        vs = np.concatenate([vs[-1:], vs, vs[:2]])
    k = int(np.clip(np.searchsorted(ts, t, "right") - 1, 0, len(ts) - 2))
    if t >= ts[-1]:
        return vs[-1]
    slope = lambda j: (vs[min(j + 1, len(ts) - 1)] - vs[max(j - 1, 0)]) / (ts[min(j + 1, len(ts) - 1)] - ts[max(j - 1, 0)]) * (0 < j < len(ts) - 1)
    h = ts[k + 1] - ts[k]
    u = (t - ts[k]) / h
    return (vs[k] * (1 + 2 * u) * (1 - u) ** 2 + slope(k) * h * u * (1 - u) ** 2 + vs[k + 1] * u * u * (3 - 2 * u) + slope(k + 1) * h * u * u * (u - 1))


def curve(t, keys):
    """Passaggi morbidi fra i momenti: keys = [(quando, valore)]."""
    for (t0, a), (t1, b) in zip(keys, keys[1:]):
        if t <= t1:
            return a + (b - a) * smooth(t0, t1, t)
    return keys[-1][1]


# --- Fermo: in guardia ------------------------------------------------------------------------
GUARD = Body(hips=(0, .825, -.01), hips_turn=(8, -24, 0), spine=(9, 6, 0), chest=(8, 8, 0), neck=(-8, 6, 0), head=(-10, 6, 0),
             footL=(.125, .185, 0, 8, 0), footR=(-.135, -.200, 0, 38, 0), armL=(26, 20, 82, 26, 6), armR=(-14, 6, 48, 8, 14),
             cloth=(3, -3, 3), tails=(-15,), reach=(0,))
IDLE_SECONDS = 4.8


def snap(t, keys):
    """Tiene fermo e scatta: keys = [(quando parte, quanto ci mette, valore)]; il primo vale da zero."""
    value = keys[-1][2]
    for start, seconds, goal in keys:
        if t < start:
            break
        k = min((t - start) / seconds, 1.0)
        # Arriva di slancio e si assesta.
        value = value + (goal - value) * (smooth(0, .62, k) * 1.09 - smooth(.62, 1, k) * .09)
    return value


def idle_body(t):
    s = t * IDLE_SECONDS
    a = t * 2 * np.pi
    breath, late = np.sin(3 * a), np.sin(3 * a - .8)
    # Guarda avanti, scatta a sinistra, poi a destra, poi torna: spalle e peso seguono in ritardo.
    look = snap(s, [(.55, .20, 44), (1.75, .24, -50), (3.05, .16, -32), (3.75, .24, 4)])
    follow = snap(s, [(.65, .55, 1), (1.88, .65, -1), (3.90, .75, .1)])
    duck = sum(np.exp(-((s - when) / .16) ** 2) for when in (.68, 1.90, 3.90))
    return GUARD.plus(hips=(.036 * follow, -.007 * breath - .014 * duck, .022 * follow), hips_turn=(1.0 * late, 4 * follow, -1.6 * follow),
                      spine=(1.0 * breath, 4 * follow, 1.4 * follow), chest=(-2.4 * breath, 6 * follow, .8 * follow),
                      neck=(1.2 * breath + 2 * duck, look * .38, 0), head=(1.0 * late + 3 * duck, look * .62, -look * .07),
                      armL=(2.2 * breath + 3 * follow, 1.4 * breath, 3 * late - 5 * follow, 3 * follow, 3 * late),
                      armR=(2.0 * late - 4 * follow, 2.0 * breath, 4 * late + 4 * follow, 0, 5 * late))


def idle(t):
    return solve(idle_body(t))


def glance(t):
    """Ogni tanto: si stringe il guantone e si guarda alle spalle."""
    b = idle_body(0)
    hold = float(spline(t, [(0, 0), (.20, 1), (.62, 1), (.82, 0), (1, 0)])[0])
    tug = float(spline(t, [(0, 0), (.24, 0), (.31, 1), (.38, .15), (.46, 1), (.56, 0), (1, 0)])[0])
    behind = float(spline(t, [(0, 0), (.42, 0), (.52, 1.05), (.58, 1), (.80, 1), (.92, 0), (1, 0)])[0])
    down = hold * (1 - min(behind, 1))
    b = b.plus(hips=(.03 * behind, -.022 * hold, -.015 * tug), hips_turn=(2 * hold, 10 * behind, 0), spine=(4 * hold, 9 * behind, 0),
               chest=(5 * hold - 3 * behind, 14 * behind - 5 * tug, 3 * tug), neck=(9 * down, 20 * behind - 4 * down, 0),
               head=(13 * down - 3 * behind, 34 * behind - 6 * down, -4 * behind), armL=(10 * hold - 5 * tug, 6 * hold, 22 * hold - 8 * tug, 20 * hold, 8 * tug))
    return solve(b.but(reach=(min(hold, 1),)))


# --- Corsa: bassa e veloce --------------------------------------------------------------------
RUN_SPEED = 6.0             # la stessa di run_speed in data/config/tamer_model.tres
RUN_SECONDS = 16 / 30
GROUND_SHARE = .26          # quanta parte del giro un piede resta a terra
LAND = .34                  # quanto davanti al bacino tocca


def run_foot(t):
    """Il piede sinistro lungo il giro: (avanti, punta in su, staccato da terra)."""
    t = t % 1.0
    pace = RUN_SPEED * RUN_SECONDS
    leave = LAND - pace * GROUND_SHARE
    if t <= GROUND_SHARE:
        k = t / GROUND_SHARE
        # Prende terra di tacco e pianta, poi il tallone si alza e la punta spinge.
        return np.array((LAND - pace * t, 7 * (1 - smooth(0, .22, k)) - 52 * smooth(.42, 1.0, k), 0))
    keys = [(0, (LAND, 7, 0)), (.04, (LAND - pace * .04, 2, 0)), (GROUND_SHARE - .04, (leave + pace * .04, -38, 0)), (GROUND_SHARE, (leave, -52, 0)),
            (.36, (leave - .14, -84, .20)), (.50, (-.34, -92, .38)), (.64, (.06, -46, .33)), (.80, (.44, -4, .22)), (.92, (.46, 10, .085))]
    return spline(t, keys, 1.0)


def run_body(t):
    a = t * 2 * np.pi
    # Il più basso a metà appoggio, il più alto a metà volo.
    beat = np.cos(2 * (a - 2 * np.pi * GROUND_SHARE / 2))
    step = np.cos(a - .25)      # +1: gamba sinistra avanti
    late = np.cos(a - .75)
    feet = {}
    for side, phase in (("L", 0), ("R", .5)):
        z, pitch, lift = run_foot(t + phase)
        feet["foot" + side] = ((.075 if side == "L" else -.075), z, pitch, 3, lift)
    return Body(hips=(-.018 * np.sin(a + .6), .800 - .036 * beat, 0), hips_turn=(17 - 2 * beat, -11 * step, 4 * np.sin(a + .6)),
                spine=(11 + 2 * beat, 9 * step, -2 * np.sin(a + .6)), chest=(9 + 2 * beat, 17 * late, -2 * np.sin(a + .6)),
                neck=(-13, -7 * late, 0), head=(-15 - 2 * beat, -8 * late, 0),
                # Il guantone resta alto davanti al petto, come uno scudo; l'altro braccio pompa.
                armL=(20 - 30 * step, 14, 92 - 10 * step, 16, 6), armR=(-6 + 52 * step, 12, 82 + 20 * step, 8, 6),
                cloth=(17, 6, 4), tails=(0,), reach=(0,), **feet)


def run(t):
    return solve(run_body(t))


# --- Frenata ----------------------------------------------------------------------------------
STOP_SECONDS = .60


def stop(t):
    """Punta il piede avanti, il peso resta indietro, le braccia si aprono; poi torna in guardia."""
    s = t * STOP_SECONDS
    skid = Body(hips=(.01, .700, -.13), hips_turn=(-7, -34, 0), spine=(-3, 8, 0), chest=(6, 12, 0), neck=(2, 8, 0), head=(-2, 8, 0),
                footL=(.10, .330, 9, 6, 0), footR=(-.13, -.250, -24, 40, 0), armL=(48, 0, 62, 14, 0), armR=(-38, -26, 44, 0, 20),
                cloth=(3, -3, 5), tails=(-15,), reach=(0,))
    k = curve(s, [(0, .75), (.09, 1), (.20, .96), (.44, -.07), (.60, 0)])
    b = idle_body(0).to(skid, k)
    # Il piede avanti rientra con un passetto, non strisciando.
    b["footL"][4] = .055 * np.sin(np.pi * np.clip((s - .20) / .22, 0, 1))
    return solve(b)


# --- Gesti e cadute (da rifare al passo A2: per ora partono e finiscono in guardia) --------------
def order(t):
    """Si raccoglie e punta il guantone: 'là!'."""
    wind = curve(t, [(0, 0), (.22, 1), (.36, 0), (1, 0)])
    hit = curve(t, [(0, 0), (.22, 0), (.36, 1.08), (.46, 1), (.80, 1), (1, 0)])
    calm = 1 - min(1.0, max(wind, hit))
    shake = np.sin(t * 34) * hit * max(0, .60 - t) * 5
    rest, calm = calm, 0.0      # quanto è ancora in guardia: lo mette mix, in fondo
    p = Pose()
    p.turn("hips", 3 * hit, -14 * calm - 34 * wind + 24 * hit * -1, -2 * calm)
    p.turn("spine", 2 + 5 * hit - 5 * wind, 5 * calm - 12 * wind - 6 * hit).turn("chest", -3 + 3 * hit - 5 * wind, 7 * calm - 16 * wind - 10 * hit)
    p.turn("neck", 0, 14 * wind + 14 * hit).turn("head", -2 - 2 * hit, 4 * calm + 34 * wind + 26 * hit)
    p.leg("L", 11 * calm + 4 * wind + 36 * hit, 9 * calm + 20 * wind + 38 * hit, 3 * calm - 2 * hit, 7 + 3 * hit)
    p.leg("R", -7 * calm - 10 * wind - 31 * hit, 7 * calm + 26 * wind + 8 * hit, 1 + -14 * wind * .3 + 20 * hit, 6 + 3 * hit)
    p.arm("L", 6 * calm - 20 * wind + 86 * hit + shake, 8 * calm + 2 * wind - 20 * hit, 34 * calm + 104 * wind + 3 * hit, 6 * calm + 10 * wind + 14 * hit, 8 * calm - 10 * hit)
    p.arm("R", -4 * calm + 20 * wind - 34 * hit, 13 * calm + 6 * wind - 4 * hit, 22 * calm + 40 * wind + 50 * hit, 0, 10)
    blow = curve(t, [(0, 0), (.24, -.25), (.42, 1), (.62, .55), (.80, .35), (1, 0)])
    ripple = np.sin(t * 20) * blow
    p.cloth(3 + 34 * blow + 5 * ripple, -2 + 10 * blow, 2 + 7 * blow, .5, 4 * ripple)
    return mix(p.tails(9 + 48 * blow, 0), idle(0), rest)


def hit(t):
    """Colpito: si piega all'indietro e torna."""
    k = curve(t, [(0, 0), (.24, 1), (.42, .82), (1, 0)])
    c = 0.0
    p = Pose()
    p.turn("hips", -11 * k, -14 * c + 16 * k, -2 * c)
    p.turn("spine", 2 * c - 13 * k, 5 * c + 8 * k).turn("chest", -3 * c - 12 * k, 7 * c + 14 * k, 6 * k).turn("neck", 14 * k).turn("head", 16 * k - 2, 4 * c - 18 * k, -8 * k)
    p.leg("L", 11 * c + 34 * k, 9 * c + 12 * k, 3 + 8 * k, 7).leg("R", -7 * c - 4 * k, 7 * c + 40 * k, 1 + 6 * k, 6 + 3 * k)
    p.arm("L", 6 * c + 42 * k, 8 * c - 14 * k, 34 * c + 54 * k, 6 + 20 * k, 8).arm("R", -4 * c - 20 * k, 13 * c - 46 * k, 22 * c + 38 * k, 0, 10)
    p.cloth(3 * c - 6 * k, -2 * c - 24 * k, 2 + 9 * k, .7)
    return mix(p.tails(-14 * k), idle(0), 1 - k)


def down(t):
    """A terra: cede sulle ginocchia, poi cade in avanti su un braccio."""
    knees = curve(t, [(0, 0), (.42, 1), (1, 1)])
    fall = curve(t, [(0, 0), (.40, .12), (.78, 1.03), (.88, 1), (1, 1)])
    c = 0.0
    p = Pose()
    p.turn("hips", 6 * knees * (1 - fall) + 84 * fall, -14 * c + 12 * fall, -2 * c + 8 * fall)
    p.turn("spine", 10 * knees - 6 * fall, 5 * c).turn("chest", 10 * knees - 10 * fall, 7 * c + 6 * fall).turn("neck", 14 * knees - 26 * fall).turn("head", 10 * knees - 18 * fall, 4 * c + 52 * fall)
    p.leg("L", 11 * c + 10 * knees * (1 - fall) + 7 * fall, 9 * c + 104 * knees * (1 - fall) + 16 * fall, -40 * knees, 7 + 9 * fall)
    p.leg("R", -7 * c - 6 * knees * (1 - fall) - 2 * fall, 7 * c + 92 * knees * (1 - fall) + 12 * fall, -44 * knees, 6)
    p.arm("L", 6 * c + 16 * knees + 122 * fall, 8 * c - 20 * fall, 34 * c + 30 * knees * (1 - fall) + 46 * fall, 6, 8)
    p.arm("R", -4 * c - 27 * fall, 13 * c - 42 * fall, 22 * c + 20 * knees * (1 - fall) + 24 * fall, 0, 10)
    up = np.sin(np.clip((t - .30) / .55, 0, 1) * np.pi)
    # Il cappotto si gonfia cadendo, poi si affloscia: dietro si posa sulle gambe, davanti si
    # allarga sul terreno.
    lie = curve(t, [(0, 0), (.62, 0), (.96, 1.06), (1, 1)])
    p.cloth(3 * c + 34 * up * (1 - lie) - 17 * lie, (-2 + 12 * knees * (1 - fall)) * (1 - lie) + 17 * lie, 2 + 9 * fall - 8 * lie, .5)
    return mix(p.tails(66 * up - 58 * fall), idle(0), 1 - min(max(knees, fall), 1))


def ride(t):
    """In sella: seduto, piegato in avanti, una mano alla presa e il cappotto al vento."""
    a = t * 2 * np.pi
    bounce = np.sin(a)
    late = np.sin(a - 1.0)
    p = Pose()
    p.move("hips", 0, .018 * bounce).turn("hips", 6 + 3 * late)
    p.turn("spine", 12 + 2 * late).turn("chest", 8 - 2 * bounce, -8).turn("neck", -10).turn("head", -10 + 2 * late, 6)
    p.leg("L", 74, 78, 8, 24).leg("R", 74, 78, 8, 24)
    p.arm("L", 44 + 3 * late, 14, 42, 8, 0).arm("R", -14 + 6 * late, -2, 58, 0, 10)
    p.cloth(36 + 7 * np.sin(2 * a), 62, 16 + 3 * late, .35, 3 * bounce)
    return p.tails(36)


LATE = np.sin(.9)


def portrait_pose():
    """La posa dei ritratti: dritto, di tre quarti. Non è un movimento."""
    p = Pose()
    p.turn("hips", 0, -14, -2).turn("spine", 2, 5, 2).turn("chest", -3, 7, 1).turn("neck", 7).turn("head", 4 - LATE, 4 - 2 * LATE)
    p.leg("L", 11, 9, 3, 7).leg("R", -7, 7, 1, 6).arm("L", 6, 8, 34, 6, 8).arm("R", -4, 13, 22, 0, 10)
    return p.cloth(3 - 1.6 * LATE, -2 + LATE, 2).tails(9, 5, 0, 5)


# nome: (funzione, secondi, si ripete, va appoggiato a terra: quelli per calcolo ci sono già)
CLIPS = {"idle": (idle, IDLE_SECONDS, True, False), "glance": (glance, 2.4, False, False), "run": (run, RUN_SECONDS, True, False),
         "stop": (stop, STOP_SECONDS, False, False), "order": (order, 1.15, False, True), "hit": (hit, 0.5, False, True),
         "down": (down, 1.1, False, True), "ride": (ride, 0.62, True, False)}
