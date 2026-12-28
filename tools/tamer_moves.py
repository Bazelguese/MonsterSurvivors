"""I movimenti del domatore in 3D (docs/superpowers/specs/2026-12-26-animazioni-domatore-design.md).

Lo usa tools/tamer_model.py, che li sforna. Il carattere è serio e minaccioso, "come se provasse
ad avere la situazione sotto controllo" (Davide, 2026-12-26, dopo aver visto "teso e pronto", che
sembrava intimorito): dritto, spalle aperte, mento basso, si muove piano; la corsa è quella di un uomo vero.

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


# --- Il cappotto sotto la vita ----------------------------------------------------------------
# Righe: quota, larghezza, profondità, centro in z, apertura davanti (gradi), spacco dietro (gradi).
# Dalla cintura scende sul fianco quasi dritto (Davide, 2026-12-26: "non scende in maniera naturale").
COAT_SKIRT = [(0.98, .158, .125, 0, 28, 0), (0.905, .188, .142, -.003, 31, 0), (0.82, .205, .156, -.006, 35, 0), (0.725, .219, .170, -.010, 38, 0), (0.63, .232, .183, -.014, 41, 1),
              (0.53, .245, .197, -.018, 43, 3), (0.425, .260, .212, -.022, 44, 5), (0.32, .276, .228, -.026, 46, 7), (0.21, .294, .245, -.030, 47, 9)]
CHAINS, LINKS = 4, 4
COAT_JOINTS = (0, 2, 4, 6)     # a che riga comincia ogni pezzo; l'ultimo finisce all'orlo


def skirt_point(row, t):
    """Un punto liscio del cappotto (lato sinistro): t va dal bordo davanti (0) allo spacco dietro (1)."""
    y, rx, rz, cz, opening, slit = COAT_SKIRT[row]
    a = np.radians(opening + (180 - slit - opening) * t)
    s, c = np.sin(a), np.cos(a)
    return np.array((rx * np.abs(s) ** .86, y, cz + rz * np.sign(c) * np.abs(c) ** .92))


def coat_joint(chain, link):
    return skirt_point(COAT_JOINTS[link], chain / (CHAINS - 1))


def mirror(p):
    return np.asarray(p, float) * (-1, 1, 1)


def bones():
    out = [("hips", None, (0, 0.92, 0)), ("spine", "hips", (0, 1.02, 0)), ("chest", "spine", (0, 1.17, 0)),
           ("neck", "chest", (0, 1.41, -0.01)), ("head", "neck", (0, 1.475, 0))]
    for side, f in (("L", lambda p: np.asarray(p, float)), ("R", mirror)):
        out += [("arm" + side, "chest", f(SHOULDER)), ("fore" + side, "arm" + side, f(ELBOW)), ("hand" + side, "fore" + side, f(WRIST)),
                ("thigh" + side, "hips", f((0.095, 0.88, 0))), ("shin" + side, "thigh" + side, f((0.105, 0.475, 0.01))),
                ("foot" + side, "shin" + side, f((0.110, 0.095, -0.015)))]
        # Il cappotto: quattro file per lato, da davanti (0) a dietro (3), ognuna di quattro pezzi.
        for chain in range(CHAINS):
            for link in range(LINKS):
                name = "coat%s%d%d" % (side, chain, link)
                out.append((name, "spine" if link == 0 else name[:-1] + str(link - 1), f(coat_joint(chain, link))))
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
            for chain in range(CHAINS):
                k = chain / (CHAINS - 1)
                swing, wide = front + (back - front) * k, side * s * (1.4 - .4 * k)
                self["coat%s%d0" % (name, chain)] = (rot(swing + twist * s, 0, wide), np.zeros(3))
                for link in range(1, LINKS):
                    part = low / (LINKS - 1)
                    self["coat%s%d%d" % (name, chain, link)] = (rot(swing * part + twist * s * .3 * k, 0, side * s * part), np.zeros(3))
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
    va a prendere il guantone; hold = dove sta la mano sinistra (x, y, z) e quanto ci sta (0-1);
    knees = da che parte piegano le ginocchia: 0 davanti, 90 verso terra (chi è steso)."""

    def __init__(self, **parts):
        super().__init__({k: np.array(v, float) for k, v in {"hold": (.1, 1.2, .5, 0), "knees": (0,), "tails": (0,), "reach": (0,), **parts}.items()})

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
        knee = rot(0, b["foot" + side][3] * s * .8 + b["hips_turn"][1] * .3, 0) @ rot(b["knees"][0]) @ np.array((s * .12, 0, 1))
        shin = limb(p, "thigh" + side, "shin" + side, "foot" + side, spot, knee, (0, 0, 1))
        p["foot" + side] = (shin.T @ r, np.zeros(3))
        p.arm(side, *b["arm" + side])
    if b["hold"][3] > 0:
        free = {n: p[n] for n in ("armL", "foreL", "handL")}
        limb(p, "armL", "foreL", "handL", b["hold"][:3], (.7, -.6, -.3), (0, 0, -1))
        for n in ("armL", "foreL"):
            p[n] = (slerp(free[n][0], p[n][0], float(np.clip(b["hold"][3], 0, 1))), np.zeros(3))
        p["handL"] = free["handL"]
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
    for name in ("coat%s%d0" % (side_, k) for side_ in "LR" for k in range(CHAINS)):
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


def through(s, keys):
    """Da una posa all'altra senza fermarsi: keys = [(secondo, Body)]."""
    names = list(keys[0][1])
    sizes = [len(keys[0][1][n]) for n in names]
    flat = spline(s, [(when, np.concatenate([b[n] for n in names])) for when, b in keys])
    return Body(**dict(zip(names, np.split(flat, np.cumsum(sizes)[:-1]))))


def curve(t, keys):
    """Passaggi morbidi fra i momenti: keys = [(quando, valore)]."""
    for (t0, a), (t1, b) in zip(keys, keys[1:]):
        if t <= t1:
            return a + (b - a) * smooth(t0, t1, t)
    return keys[-1][1]


# --- Fermo: in guardia ------------------------------------------------------------------------
# Il peso sta sulla gamba dietro, piede e guantone un po' avanti, le braccia vicine al corpo: all'erta ma composto.
# Le gambe larghe e le braccia aperte di prima lo facevano sembrare un uomo grosso (Davide, 2026-12-28: né maschio né femmina).
GUARD = Body(hips=(-.020, .897, -.010), hips_turn=(0, -20, 3.2), spine=(1, 6, -2.3), chest=(-3, 10, -1.4), neck=(6, 3, .5), head=(6, 1, 0),
             footL=(.078, .115, 0, 6, 0), footR=(-.080, -.050, 0, 22, 0), armL=(10, 17, 34, 20, 10), armR=(-6, 21, 16, 8, 12),
             cloth=(3, -3, 3), tails=(-15,), reach=(0,))
IDLE_SECONDS = 6.4


def idle_body(t):
    s = t * IDLE_SECONDS
    a = t * 2 * np.pi
    breath, late = np.sin(2 * a), np.sin(2 * a - .8)
    # Passa in rassegna il campo: gira la testa piano, si ferma, passa all'altro lato. Mai a scatti.
    look = curve(s, [(0, 0), (.5, 0), (1.5, 30), (2.5, 30), (4.0, -32), (5.1, -32), (6.2, 0)])
    # Il peso va piano da una gamba all'altra, dopo lo sguardo.
    follow = curve(s, [(0, 0), (.9, 0), (2.3, 1), (3.0, 1), (4.7, -1), (5.3, -1), (6.4, 0)])
    return GUARD.plus(hips=(.040 * follow, -.004 * breath - .006 * follow ** 2, .010 * follow), hips_turn=(.6 * late, 2 * follow, -2.0 * follow),
                      spine=(.8 * breath, 2 * follow, 1.6 * follow), chest=(-2.6 * breath, 4 * follow, 1.0 * follow),
                      neck=(1.4 * breath, look * .40, 0), head=(.8 * late, look * .60, -look * .05),
                      armL=(1.6 * breath + 1.5 * follow, 1.8 * breath, 2.5 * late, 0, 2 * late),
                      armR=(1.6 * late - 1.5 * follow, 1.8 * breath, 2.5 * late, 0, 3 * late))


def idle(t):
    return solve(idle_body(t))


GLANCE_SECONDS = 2.8


def glance(t):
    """Ogni tanto: si sistema il guantone con uno strattone solo, poi alza lo sguardo davanti a sé."""
    b = idle_body(0)
    hold = curve(t, [(0, 0), (.24, 1), (.60, 1), (.92, 0), (1, 0)])
    grip = curve(t, [(0, 0), (.06, 0), (.28, 1), (.54, 1), (.76, 0), (1, 0)])
    tug = curve(t, [(0, 0), (.34, 0), (.41, 1), (.52, 0), (1, 0)])
    down = curve(t, [(0, 0), (.20, 1), (.44, 1), (.60, 0), (1, 0)])
    stare = curve(t, [(0, 0), (.46, 0), (.62, 1), (.80, 1), (1, 0)])
    b = b.plus(hips=(.012 * hold, -.006 * hold, 0), hips_turn=(0, 3 * hold - 2 * tug, 0), spine=(1.5 * down, 0, 0),
               chest=(3 * down - 3 * stare, 4 * hold - 5 * tug, 2 * tug), neck=(7 * down - 3 * stare, -3 * down, 0),
               head=(11 * down - 3 * stare, -5 * down + 3 * stare, 0), armL=(20 * hold - 5 * tug, -4 * hold, 58 * hold - 8 * tug, 24 * hold, 8 * tug))
    return solve(b.but(reach=(grip,)))


# --- Corsa: quella di un uomo vero -----------------------------------------------------------
# I tempi di chi corre davvero a questa velocità (fonte nel diario): circa 200 passi al minuto, il
# piede a terra per 0,16 secondi, un attimo in volo fra un passo e l'altro, busto avanti di una ventina di gradi.
# Più fitta sembra che zampetti, più molleggiata "la pantera rosa" (Davide, 2026-12-26).
RUN_SPEED = 6.0             # la stessa di run_speed in data/config/tamer_model.tres
RUN_SECONDS = 18 / 30
GROUND_SHARE = .27          # quanta parte del giro un piede resta a terra
LAND = .32                  # quanto davanti al bacino tocca
RUN_HIPS = .838
# In volo: quando, coscia (gradi, avanti +), ginocchio, caviglia (punta in su +).
SWING = [(.36, -20, 58, -22), (.45, -2, 98, -14), (.55, 24, 112, -6), (.65, 45, 98, 0), (.75, 54, 72, 2), (.85, 49, 40, 4), (.93, 40, 22, 4)]


def in_the_air(thigh, knee, foot):
    """Dagli angoli della gamba a come la vuole Body: (avanti, punta in su, staccato da terra)."""
    upper, lower = (np.linalg.norm(REST[NAMES.index(b)] - REST[NAMES.index(a)]) for a, b in (("thighL", "shinL"), ("shinL", "footL")))
    a, b = np.radians(thigh), np.radians(thigh - knee)
    pitch = thigh - knee + foot
    spot, _ = ankle("L", np.array((0, 0, pitch, 0, 0), float))
    high = RUN_HIPS - .04 - upper * np.cos(a) - lower * np.cos(b)
    return np.array((upper * np.sin(a) + lower * np.sin(b) - spot[2], pitch, high - spot[1]))


def run_foot(t):
    """Il piede sinistro lungo il giro: (avanti, punta in su, staccato da terra)."""
    t = t % 1.0
    pace = RUN_SPEED * RUN_SECONDS
    if t <= GROUND_SHARE:
        k = t / GROUND_SHARE
        # Prende terra quasi di pianta, poi il tallone si alza e la punta spinge.
        return np.array((LAND - pace * t, 7 * (1 - smooth(0, .25, k)) - 58 * smooth(.38, 1.0, k), 0))
    leave = LAND - pace * GROUND_SHARE
    # Vicino a terra il piede va ancora alla velocità del terreno.
    keys = [(0, (LAND, 7, 0)), (.03, (LAND - pace * .03, 5, 0)), (GROUND_SHARE - .03, (leave + pace * .03, -48, 0)), (GROUND_SHARE, (leave, -58, 0))]
    return spline(t, keys + [(when, in_the_air(*angles)) for when, *angles in SWING], 1.0)


def run_body(t):
    a = t * 2 * np.pi
    # Il più basso a metà appoggio, il più alto a metà volo.
    beat = np.cos(2 * (a - np.pi * GROUND_SHARE))
    step = np.cos(a - .20)      # +1: gamba sinistra avanti
    late = np.cos(a - .50)
    load = np.sin(a + .75)      # +1: il peso è sulla sinistra
    feet = {}
    for side, phase in (("L", 0), ("R", .5)):
        z, pitch, lift = run_foot(t + phase)
        feet["foot" + side] = ((.070 if side == "L" else -.070), z, pitch, 3, lift)
    return Body(hips=(.010 * load, RUN_HIPS - .026 * beat, 0), hips_turn=(10, -8 * step, 2.5 * load),
                spine=(10 + 1.5 * beat, 7 * step, -2 * load), chest=(8 + 1.0 * beat, 11 * late, -1.5 * load),
                # La testa sta ferma e guarda dove va: è il corpo che le si muove sotto.
                neck=(-7, -5 * late, 0), head=(-10 - 1.5 * beat, -5 * late, 1.0 * load),
                # Gomiti piegati e chiusi: spingono indietro, non remano davanti.
                armL=(-18 - 27 * step, 10, 88 - 14 * step, 14, 60), armR=(-20 + 32 * step, 10, 88 + 16 * step, 14, 60),
                cloth=(4, 8, 1), tails=(0,), reach=(0,), **feet)


def run(t):
    return solve(run_body(t))


# --- Cammina piano: solo nella scena d'ingresso della tana ---------------------------------------
WALK_SECONDS = 1.24
WALK_SPEED = 1.15           # la stessa di walk_speed in data/config/tamer_model.tres
WALK_SHARE = .62            # quanta parte del giro un piede resta a terra: due piedi insieme, mai in volo
WALK_LAND = .34


def walk_foot(t):
    """Il piede sinistro lungo il giro: (avanti, punta in su, staccato da terra)."""
    t = t % 1.0
    pace = WALK_SPEED * WALK_SECONDS
    if t <= WALK_SHARE:
        k = t / WALK_SHARE
        return np.array((WALK_LAND - pace * t, 14 * (1 - smooth(0, .20, k)) - 38 * smooth(.62, 1.0, k), 0))
    k = (t - WALK_SHARE) / (1 - WALK_SHARE)
    leave = WALK_LAND - pace * WALK_SHARE
    return np.array((leave + (WALK_LAND - leave) * smooth(-.06, 1.02, k), -38 + 52 * smooth(0, .85, k), .055 * np.sin(np.pi * k) ** 1.2))


def walk(t):
    """Avanza a passi lunghi e lenti, il guantone pronto: guarda avanti, non si volta."""
    a = t * 2 * np.pi
    beat = np.cos(2 * (a - np.pi * WALK_SHARE))
    step, late, load = np.cos(a - .15), np.cos(a - .55), np.sin(a + .5)
    feet = {}
    for side, phase in (("L", 0), ("R", .5)):
        z, pitch, lift = walk_foot(t + phase)
        feet["foot" + side] = ((.095 if side == "L" else -.095), z, pitch, 8, lift)
    return solve(Body(hips=(.022 * load, .866 - .012 * beat, 0), hips_turn=(2, -5 * step, 2.4 * load), spine=(3, 4 * step, -2 * load), chest=(1, 6 * late, -1.2 * load),
                      neck=(4, -3 * late, 0), head=(4 - .8 * beat, -2 * late, .8 * load), armL=(4 - 11 * step, 7, 30 - 5 * step, 18, 10), armR=(-3 + 13 * step, 6, 20 + 5 * step, 8, 12),
                      cloth=(4, 0, 3), tails=(-12,), reach=(0,), **feet))


# --- Verso la sciarpa ---------------------------------------------------------------------------
STOOP_SECONDS = 3.4
SNATCHED_AT = 1.75          # qui gliela strappano via; lo sa anche data/config/zones_entrance.tres


def stoop(t):
    """Si china e allunga il guantone verso la stoffa; quella sparisce di colpo, lui ritrae la mano e resta
    chinato a guardare la terra. Poi si raddrizza piano."""
    s = t * STOOP_SECONDS
    guard = idle_body(0)
    lean = guard.but(hips=(-.010, .700, .010), hips_turn=(12, -14, 0), spine=(17, 5, 0), chest=(13, 6, 0), neck=(4, 2, 0), head=(10, 1, 0),
                     footL=(.110, .260, 0, 6, 0), footR=(-.115, -.210, -26, 24, 0), armL=(46, 2, 22, 14, 0), armR=(-10, 6, 34, 8, 12), hold=(.075, .70, .60, .9))
    near = lean.but(hips=(-.005, .672, .045), spine=(20, 4, 0), hold=(.055, .60, .70, 1))
    back = guard.but(hips=(-.020, .742, -.060), hips_turn=(4, -12, 1), spine=(7, 6, 1), chest=(4, 10, 1), neck=(9, 0, 0), head=(17, -2, 0),
                     footL=(.110, .260, 0, 6, 0), footR=(-.115, -.210, -14, 24, 0), armL=(30, 4, 86, 30, 12), armR=(-12, 8, 40, 8, 12))
    b = through(s, [(0, guard), (.75, lean), (1.45, near), (SNATCHED_AT, near.plus(hips=(0, -.004, .012))), (SNATCHED_AT + .16, back), (SNATCHED_AT + .28, back.plus(hips=(0, -.006, -.008))),
                    (2.65, back.plus(hips=(0, .010, .010), head=(3, 0, 0))), (STOOP_SECONDS, guard)])
    b["hold"][3] = float(np.clip(b["hold"][3], 0, 1))
    b["footL"][4] = .035 * np.sin(np.pi * np.clip((s - .10) / .45, 0, 1)) + .030 * np.sin(np.pi * np.clip((s - 2.80) / .45, 0, 1))
    b["footR"][4] = .030 * np.sin(np.pi * np.clip((s - .30) / .40, 0, 1)) + .025 * np.sin(np.pi * np.clip((s - 2.95) / .40, 0, 1))
    return solve(b)


# --- Frenata ----------------------------------------------------------------------------------
STOP_SECONDS = .50


def stop(t):
    """Smette di correre: un passo corto che si pianta, il busto si raddrizza, le braccia scendono.
    Mai il busto all'indietro o le braccia aperte: sembra che lo abbiano colpito (Davide, 2026-12-26)."""
    s = t * STOP_SECONDS
    halt = Body(hips=(0, .828, .015), hips_turn=(5, -12, 0), spine=(5, 4, 0), chest=(3, 5, 0), neck=(-1, 4, 0), head=(1, 2, 0),
                footL=(.090, .235, 0, 6, 0), footR=(-.095, -.140, -16, 20, 0), armL=(18, 14, 50, 18, 8), armR=(-14, 15, 36, 8, 12),
                cloth=(5, -1, 4), tails=(-10,), reach=(0,))
    k = curve(s, [(0, 1), (.10, 1), (.46, 0), (.50, 0)])
    b = idle_body(0).to(halt, k)
    # Il piede avanti rientra con un passetto, non strisciando.
    b["footL"][4] = .035 * np.sin(np.pi * np.clip((s - .14) / .24, 0, 1))
    b["footR"][4] = .015 * np.sin(np.pi * np.clip((s - .20) / .24, 0, 1))
    return solve(b)


# --- Ordine -----------------------------------------------------------------------------------
ORDER_SECONDS = 1.15


def order(t):
    """Tira indietro il guantone e lo stende davanti a sé: "là". Un gesto solo, poi sta fermo: comanda, non
    si agita. Gli occhi non lasciano mai il bersaglio (i giri di bacino, busto e testa fanno zero)."""
    s = t * ORDER_SECONDS
    guard = idle_body(0)
    draw = guard.but(hips=(-.015, .858, -.035), hips_turn=(-1, -2, 0), spine=(1, 7, 0), chest=(-3, 13, 0), neck=(5, -9, 0), head=(6, -9, 0),
                     footL=(.078, .120, 0, 6, 0), armL=(-16, 14, 98, 24, 6), armR=(4, 16, 30, 12, 12))
    # Il braccio segue le spalle: il guantone va avanti perché avanti va la spalla.
    # Il passo è corto apposta: più lungo, ogni tanto la falda del Fornaciaio ricade sul ginocchio e la gamba la buca.
    aim = guard.but(hips=(.010, .826, .045), hips_turn=(4, -32, 1), spine=(5, -7, 0), chest=(0, -13, -1), neck=(1, 21, 0), head=(4, 31, 0),
                    footL=(.150, .225, 0, 6, 0), footR=(-.090, -.080, -14, 28, 0), armL=(84, -14, 4, 10, 0), armR=(-20, 14, 34, 8, 12),
                    hold=(.13, 1.16, 3.0, 1))
    still = aim.plus(hips=(0, .006, -.010), chest=(-1, 1, 0))
    b = through(s, [(0, guard), (.19, draw), (.31, aim), (.42, still), (.80, still.plus(hips=(0, -.004, .004))), (ORDER_SECONDS, guard)])
    b["hold"] = np.array((*aim["hold"][:3], curve(s, [(0, 0), (.20, 0), (.30, 1), (.82, 1), (1.08, 0)])))
    b["footL"][4] = .045 * np.sin(np.pi * np.clip((s - .17) / .13, 0, 1)) + .030 * np.sin(np.pi * np.clip((s - .86) / .22, 0, 1))
    return solve(b)


# --- Colpito ----------------------------------------------------------------------------------
HIT_SECONDS = .60


def hit(t):
    """Incassa: la spalla del guantone va indietro col colpo, un piede si pianta dietro, il mento resta
    basso. Lo sguardo torna davanti prima del corpo. Mai le braccia al cielo: non è spaventato."""
    s = t * HIT_SECONDS
    guard = idle_body(0)
    take = guard.but(hips=(-.030, .824, -.085), hips_turn=(-5, 6, 3), spine=(-5, 9, 2), chest=(-9, 17, 5), neck=(7, -9, -3), head=(12, -8, -11),
                     footR=(-.115, -.225, -8, 32, 0), armL=(20, 2, 74, 34, 14), armR=(-22, 0, 44, 10, 14))
    set_ = guard.but(hips=(-.015, .820, -.070), hips_turn=(3, -6, 0), spine=(7, 5, 0), chest=(4, 7, 0), neck=(2, -3, 0), head=(0, -3, 0),
                     footR=(-.115, -.225, -4, 32, 0), armL=(22, 6, 62, 26, 12), armR=(-12, 6, 40, 10, 14))
    b = through(s, [(0, guard), (.07, take), (.13, take.plus(hips=(0, -.006, -.010))), (.29, set_), (.36, set_), (HIT_SECONDS, guard)])
    b["footR"][4] = .030 * np.sin(np.pi * np.clip(s / .07, 0, 1)) + .030 * np.sin(np.pi * np.clip((s - .40) / .17, 0, 1))
    return solve(b)


# --- Caduta -----------------------------------------------------------------------------------
DOWN_SECONDS = 1.7


def down(t):
    """Non crolla: cede su un ginocchio, il guantone sull'altro per tenersi su, alza lo sguardo
    un'ultima volta, poi le forze finiscono e va giù in avanti."""
    s = t * DOWN_SECONDS
    guard = idle_body(0)
    shock = guard.but(hips=(-.02, .800, -.05), hips_turn=(4, -8, 2), spine=(8, 6, 1), chest=(8, 10, 2), neck=(8, -4, 0), head=(14, -4, -4),
                      armL=(26, 6, 66, 26, 10), armR=(4, 4, 34, 10, 12), footR=(-.150, -.200, -20, 24, 0))
    knee = guard.but(hips=(-.010, .480, -.060), hips_turn=(12, -8, 1), spine=(14, 4, 0), chest=(14, 6, 0), neck=(8, 0, 0), head=(16, -2, 0), knees=(5,),
                     footL=(.150, .270, 0, 8, 0), footR=(-.130, -.390, -64, 8, 0), armL=(40, 6, 60, 10, 0), armR=(6, 2, 22, 8, 8), hold=(.165, .565, .330, 1), cloth=(6, 6, 6))
    look = knee.but(hips=(-.010, .492, -.055), spine=(9, 3, 0), chest=(6, 4, 0), neck=(-6, 0, 0), head=(-12, 0, 0))
    spent = knee.but(hips=(0, .455, -.010), hips_turn=(26, -6, 3), spine=(18, 2, 2), chest=(16, 0, 2), neck=(12, 4, 0), head=(20, 6, 0), knees=(5,),
                     hold=(.18, .50, .36, .4))
    fall = knee.but(hips=(.010, .270, .060), hips_turn=(62, 2, 5), spine=(10, 2, 2), chest=(6, 0, 2), neck=(4, 14, 0), head=(4, 24, 0), knees=(50,),
                    footL=(.170, -.560, -84, 12, 0), footR=(-.130, -.740, -96, 8, 0), armL=(96, -6, 40, 10, 0), armR=(-8, 0, 22, 8, 8), hold=(.2, .4, .6, 0))
    flat = fall.but(hips=(.020, .172, .100), hips_turn=(90, 4, 3), spine=(-2, 3, 1), chest=(-2, 3, 1), neck=(-4, 28, 0), head=(-2, 44, 0), knees=(90,),
                    footL=(.260, -1.000, -150, 24, 0), footR=(-.120, -1.050, -158, 14, 0), armL=(142, -26, 14, 8, 0), armR=(-10, -10, 6, 0, 4), hold=(.2, .4, .6, 0))
    b = through(s, [(0, guard), (.11, shock), (.40, knee), (.50, knee), (.72, look), (.88, look), (1.03, spent), (1.24, fall), (1.40, flat),
                    (1.48, flat.plus(hips=(0, .010, 0), chest=(-2, 0, 0))), (1.58, flat), (DOWN_SECONDS, flat)])
    b["footL"][4] += .04 * np.sin(np.pi * np.clip((s - .12) / .22, 0, 1))
    b["footR"][4] += .03 * np.sin(np.pi * np.clip(s / .12, 0, 1))
    return solve(b)


# --- In sella ---------------------------------------------------------------------------------
RIDE_SECONDS = .62


# Seduto: le cosce abbracciano il dorso, le ginocchia avanti, i talloni sotto. Il punto con cui poggia è
# alto SADDLE (seated_hips in data/config/tamer_model.tres). Il guantone stringe la presa davanti.
SADDLE = .79
SEATED = Body(hips=(0, .860, 0), hips_turn=(-4, 0, 0), spine=(6, 0, 0), chest=(4, 0, 0), neck=(2, 0, 0), head=(4, 0, 0),
              footL=(.290, .130, 4, 16, .270), footR=(-.290, .130, 4, 16, .270),
              armL=(44, 14, 42, 8, 0), armR=(2, 6, 58, 16, 10), hold=(.060, .905, .330, 1), cloth=(16, 34, 14), tails=(-10,))
SADDLED_SECONDS = 4.8


def ride(t):
    """Al galoppo: proteso in avanti, il bacino asseconda il dorso, la testa resta ferma sull'orizzonte."""
    a = t * 2 * np.pi
    rise, late, push = np.sin(a), np.sin(a - .9), np.cos(a)
    return solve(SEATED.plus(hips=(0, .012 * rise, -.030 + .014 * push), hips_turn=(12 + 4 * push, 0, 0), spine=(7 - 3 * push + 2 * late, 0, 0), chest=(7 - 3 * late, 0, 0),
                             neck=(-11 + 1.5 * late, 0, 0), head=(-14 + 1.5 * push, 0, 0), footL=(0, -.075, -3 * rise, 0, .012 * rise), footR=(0, -.075, -3 * rise, 0, .012 * rise),
                             armR=(-30 + 6 * late, 0, -8 - 6 * rise, 0, 4), hold=(0, .010 * rise, .060, 0), cloth=(14, 6, 2)))


def saddled(t):
    """Fermo in sella: dritto, padrone della bestia. Respira e passa in rassegna il campo, piano."""
    a = t * 2 * np.pi
    breath, late = np.sin(2 * a), np.sin(2 * a - .8)
    look = curve(t * SADDLED_SECONDS, [(0, 0), (.6, 0), (1.5, 26), (2.3, 26), (3.4, -24), (4.0, -24), (4.8, 0)])
    return solve(SEATED.plus(hips=(0, -.003 * breath, 0), spine=(.8 * breath, .06 * look, 0), chest=(-2.4 * breath, .10 * look, 0), neck=(1.2 * breath, .36 * look, 0),
                             head=(.8 * late, .48 * look, 0), armR=(1.2 * late, 1.4 * breath, 1.5 * late, 0, 0)))


# --- Nel duello --------------------------------------------------------------------------------
# Lì ha un nemico solo: lo sguardo non lo lascia mai. Più basso, il guantone alzato davanti, l'altra mano
# indietro. In ogni posa i giri di bacino, busto, collo e testa fanno zero: guarda il boss.
FACING = GUARD.but(hips=(-.010, .826, -.020), hips_turn=(3, -30, 0), spine=(4, 7, 0), chest=(1, 9, 0), neck=(3, 6, 0), head=(3, 8, 0),
                   footL=(.150, .200, 0, 6, 0), footR=(-.165, -.185, -5, 40, 0), armL=(38, 4, 66, 26, 12), armR=(-20, 10, 40, 6, 14), tails=(-12,))
FACING_SECONDS = 5.0


def facing_body(t):
    a = t * 2 * np.pi
    breath, late = np.sin(2 * a), np.sin(2 * a - .8)
    # Il peso va piano verso il boss e torna, il guantone lo segue un attimo dopo: lo misura.
    rock, after = np.sin(a), np.sin(a - .7)
    return FACING.plus(hips=(.010 * rock, -.006 * breath - .010 * rock ** 2, .032 * rock), hips_turn=(1.2 * rock, -3 * rock, 0),
                       spine=(.8 * breath, 1 * rock, 0), chest=(-2.4 * breath, 2 * after, .8 * rock), neck=(1.0 * breath - .8 * rock, 1 * rock - 1 * after, 0),
                       head=(.8 * late - .6 * rock, 1 * rock - 1 * after, -1.2 * after),
                       armL=(5 * after + 1.6 * breath, 1.5 * breath, 5 * after + 2 * late, 2 * after, 4 * late), armR=(-3 * after + 1.4 * late, 1.6 * breath, 3 * late, 0, 3 * late))


def facing(t):
    return solve(facing_body(t))


READY_SECONDS = 2.2


def ready(t):
    """Ogni tanto, nel duello: si stringe il guantone con uno strattone e si abbassa un po'. Gli occhi
    restano sul boss."""
    b = facing_body(0)
    hold = curve(t, [(0, 0), (.26, 1), (.62, 1), (1, 0)])
    grip = curve(t, [(0, 0), (.06, 0), (.30, 1), (.55, 1), (.78, 0), (1, 0)])
    tug = curve(t, [(0, 0), (.36, 0), (.44, 1), (.56, 0), (1, 0)])
    b = b.plus(hips=(0, -.022 * hold - .010 * tug, -.012 * hold), hips_turn=(1.5 * hold, 4 * hold - 3 * tug, 0), spine=(2 * hold, 1 * hold, 0),
               chest=(2 * hold - 2 * tug, 5 * hold - 6 * tug, 2 * tug), neck=(-1 * hold, -4 * hold + 4 * tug, 0), head=(-1 * hold, -6 * hold + 5 * tug, 0),
               armL=(-6 * hold - 5 * tug, 6 * hold, 22 * hold - 8 * tug, 4 * hold, 8 * tug))
    return solve(b.but(reach=(grip,)))


# --- Ha vinto ------------------------------------------------------------------------------------
# Si volta di spalle a quello che resta del boss, da questa parte (la telecamera è alla sua destra).
AWAY = -58
AFTER = GUARD.but(hips=(.015, .886, .010), hips_turn=(-1, AWAY, -2), spine=(0, -5, 1), chest=(-5, -9, 1), neck=(5, -14, 0), head=(9, -22, -2),
                  footL=(.110, -.030, 0, AWAY + 14, 0), footR=(-.120, .115, 0, -AWAY + 16, 0), armL=(2, 8, 18, 14, 8), armR=(-5, 6, 16, 6, 10), tails=(-10,))
AFTER_SECONDS = 5.6


def after_body(t):
    a = t * 2 * np.pi
    breath, late, sway = np.sin(2 * a), np.sin(2 * a - .8), np.sin(a)
    return AFTER.plus(hips=(.012 * sway, -.004 * breath, .004 * sway), hips_turn=(0, 1.0 * sway, -.8 * sway), spine=(.8 * breath, 0, .8 * sway),
                      chest=(-2.6 * breath, 0, .4 * sway), neck=(1.4 * breath, 1.5 * sway, 0), head=(.9 * late, 2.5 * sway, 0),
                      armL=(1.6 * breath, 1.6 * breath, 2 * late, 0, 2 * late), armR=(1.4 * late, 1.6 * breath, 2 * late, 0, 3 * late))


def after(t):
    return solve(after_body(t))


WIN_SECONDS = 2.4


def win(t):
    """Vinto: guarda il boss sparire, si raddrizza, scuote via il colpo dal guantone con un gesto secco e
    gli volta le spalle. Lo sguardo passa per ultimo. Non esulta: lo sapeva."""
    s = t * WIN_SECONDS
    start = facing_body(0)
    tall = FACING.but(hips=(0, .872, .010), hips_turn=(0, -20, 0), spine=(0, 5, 0), chest=(-4, 6, 0), neck=(5, 4, 0), head=(7, 5, 0),
                      footL=(.140, .150, 0, 8, 0), footR=(-.150, -.120, 0, 36, 0), armL=(30, 6, 78, 34, 10), armR=(-8, 8, 24, 6, 12))
    lift = tall.but(hips_turn=(-1, -15, 0), chest=(-6, 12, 1), neck=(6, -1, 0), head=(8, 3, 0), armL=(26, 12, 104, 48, 14))
    flick = tall.but(hips=(.005, .862, .020), hips_turn=(2, -28, -1), spine=(2, 2, 0), chest=(0, 0, -2), neck=(4, 12, 0), head=(6, 13, 0), armL=(14, -20, 6, -6, -14))
    leave = AFTER.but(hips_turn=(0, -44, -1), chest=(-3, -4, 0), neck=(4, 14, 0), head=(8, 26, 0), armL=(8, -4, 12, 4, 0))
    b = through(s, [(0, start), (.42, tall), (.72, lift), (.86, flick), (1.02, flick.plus(armL=(-2, 2, 4, 2, 6))), (1.52, leave), (2.10, after_body(0)), (WIN_SECONDS, after_body(0))])
    step = lambda a, z, high: high * np.sin(np.pi * np.clip((s - a) / (z - a), 0, 1))
    b["footR"][4] = step(1.04, 1.36, .055)
    b["footL"][4] = step(1.36, 1.70, .050)
    # Un piede alla volta: chi non è alzato resta dov'è.
    for side, a, z in (("R", 1.04, 1.36), ("L", 1.36, 1.70)):
        k = smooth(a, z, s)
        early = through(min(s, 1.02), [(0, start), (.42, tall), (1.02, tall)])["foot" + side]
        lift_ = b["foot" + side][4]
        b["foot" + side] = early + (AFTER["foot" + side] - early) * k
        b["foot" + side][4] = lift_
    return solve(b)


LATE = np.sin(.9)


def portrait_pose():
    """La posa dei ritratti: dritto, di tre quarti. Non è un movimento."""
    p = Pose()
    p.turn("hips", 0, -14, -2).turn("spine", 2, 5, 2).turn("chest", -3, 7, 1).turn("neck", 7).turn("head", 4 - LATE, 4 - 2 * LATE)
    p.leg("L", 11, 9, 3, 7).leg("R", -7, 7, 1, 6).arm("L", 6, 8, 34, 6, 8).arm("R", -4, 13, 22, 0, 10)
    return p.cloth(3 - 1.6 * LATE, -2 + LATE, 2).tails(9, 5, 0, 5)


# --- Si volta ----------------------------------------------------------------------------------
PIVOT_SECONDS = 1.25


def pivot(t):
    """Si gira sul posto: abbassa il peso, sposta un piede, poi l'altro, e si ritrova in guardia. Di quanto gira
    lo decide chi la gioca; la testa ci arriva prima, perché guarda già."""
    s = t * PIVOT_SECONDS
    guard, low = idle_body(0), facing_body(0)
    drop = guard.but(hips=(.030, .800, 0), hips_turn=(4, -20, -2), spine=(6, 6, 0), chest=(4, 8, 0), armL=(24, 6, 60, 26, 10), armR=(-14, 6, 34, 6, 12))
    over = low.but(hips=(-.030, .806, -.010), footL=(.155, .160, 0, 8, 0), footR=(-.165, -.160, -6, 40, 0))
    b = through(s, [(0, guard), (.22, drop), (.62, over), (1.0, low), (PIVOT_SECONDS, low)])
    # Un piede alla volta: chi non è alzato resta dov'è.
    for side, start in (("L", .14), ("R", .48)):
        b["foot" + side] = guard["foot" + side] + (low["foot" + side] - guard["foot" + side]) * smooth(start, start + .36, s)
    b["footL"][4] = .055 * np.sin(np.pi * np.clip((s - .14) / .36, 0, 1))
    b["footR"][4] = .050 * np.sin(np.pi * np.clip((s - .48) / .36, 0, 1))
    return solve(b)


# --- Schivata ---------------------------------------------------------------------------------
DODGE_SECONDS = 4.6


def dodge(t):
    """All'ultimo istante, con tutto quello che ha: si strappa via dalla parte del guantone e si tuffa lungo disteso,
    l'urto lo prende in volo e lo sbatte a terra; striscia sul fianco, pianta il guantone per fermarsi, e resta lì
    su un ginocchio a riprendere fiato, senza mai staccare gli occhi da chi ha colpito. Poi si tira su a fatica.
    Non ha paura: gli è costata. Lo spostamento lo fa chi la gioca; quanto sta staccato da terra lo dice dodge_air."""
    s = t * DODGE_SECONDS
    low = facing_body(0)
    # Un sussulto: le ginocchia cedono, il peso tutto sulla gamba lontana, le braccia si aprono.
    jolt = low.but(hips=(-.090, .640, -.050), hips_turn=(16, 10, 8), spine=(16, 6, 4), chest=(10, 8, 2), neck=(-10, 0, 0), head=(-22, 0, 0),
                   footL=(.120, .130, -10, 10, 0), footR=(-.190, -.120, -24, 34, 0), armL=(52, 30, 58, 20, 0), armR=(26, 34, 44, -10, 6), tails=(-6,), knees=(10,))
    leap = low.but(hips=(.180, .640, .060), hips_turn=(26, 44, -44), spine=(-4, 6, -8), chest=(-8, 6, -8), neck=(-6, -8, 6), head=(-14, -14, 8),
                   footL=(-.080, .020, -40, 20, .200), footR=(-.420, -.200, -62, 30, .020), armL=(128, 20, 14, 0, -20), armR=(70, 50, 30, -10, 10), tails=(20,), knees=(20,))
    fly = leap.but(hips=(.260, .420, .050), hips_turn=(44, 62, -58), spine=(-8, 6, -4), chest=(-10, 4, -4), neck=(-8, -14, 6), head=(-16, -22, 10),
                   footL=(-.440, .000, -80, 20, .330), footR=(-.620, -.160, -90, 24, .240), armL=(150, 14, 10, 0, -30), armR=(112, 40, 36, 0, 10), hold=(.86, .330, .160, .45), tails=(36,), knees=(50,))
    crash = fly.but(hips=(.200, .250, .020), hips_turn=(40, 66, -66), spine=(12, 4, 4), chest=(16, 2, 6), neck=(14, -10, 8), head=(22, -10, 12),
                    footL=(-.380, .160, -60, 30, .160), footR=(-.560, -.140, -84, 30, .080), armL=(112, 24, 72, 0, -20), armR=(80, 26, 66, 10, 10), hold=(.74, .110, .120, 1), tails=(4,), knees=(50,))
    skid = crash.but(hips=(.080, .260, .000), hips_turn=(30, 48, -56), spine=(8, 4, 12), chest=(6, 0, 12), neck=(-4, -16, 12), head=(-8, -30, 14),
                     footL=(-.340, .260, -20, 40, .020), footR=(-.620, -.020, -70, 40, .010), armL=(84, 40, 34, 0, -10), armR=(50, 36, 60, 0, 10), hold=(.560, .100, .240, 1), knees=(30,))
    brake = skid.but(hips=(-.020, .330, -.040), hips_turn=(30, 26, -34), spine=(12, 2, 10), chest=(8, -2, 8), neck=(-8, -12, 6), head=(-14, -22, 8),
                     footL=(-.060, .260, 0, 24, 0), footR=(-.420, -.260, -56, 30, 0), armL=(70, 34, 20, 0, 0), armR=(30, 30, 40, 0, 10), hold=(.420, .110, .300, 1), knees=(15,))
    knee = low.but(hips=(-.010, .420, -.060), hips_turn=(30, -8, -8), spine=(18, 2, 2), chest=(12, 2, 2), neck=(-14, 0, 0), head=(-24, 2, 0),
                   footL=(.190, .250, 0, 14, 0), footR=(-.170, -.340, -62, 12, 0), armL=(62, 20, 16, 0, 0), armR=(24, 6, 74, 14, 6), hold=(.330, .125, .330, 1), knees=(5,), cloth=(6, 6, 6), tails=(-10,))
    spent = knee.plus(hips=(0, -.020, .010), spine=(5, 0, 0), chest=(7, 0, 0), neck=(4, 0, 0), head=(4, 0, 0))
    push = low.but(hips=(-.030, .560, -.020), hips_turn=(26, -14, 2), spine=(18, 4, 0), chest=(10, 4, 0), neck=(-10, 0, 0), head=(-18, 0, 0),
                   footL=(.200, .220, 0, 16, 0), footR=(-.180, -.250, -30, 30, 0), armL=(38, 10, 40, 14, 4), armR=(22, 10, 52, 10, 8), hold=(.250, .600, .330, .75))
    sway = low.but(hips=(-.070, .770, .010), hips_turn=(12, -22, -5), spine=(12, 6, -3), chest=(6, 6, -2), neck=(-4, 2, 2), head=(-10, 2, 3),
                   footL=(.200, .200, 0, 18, 0), armL=(30, 8, 50, 20, 6), armR=(4, 12, 34, 6, 10))
    b = through(s, [(0, low), (.10, jolt), (.17, jolt.plus(hips=(-.010, -.020, 0))), (.30, leap), (.44, fly), (.60, crash), (.70, crash.plus(hips=(-.03, -.010, 0), head=(-10, -6, 0))), (.98, skid), (1.28, brake),
                    (1.62, knee), (1.98, spent), (2.32, knee), (2.70, spent), (3.02, knee), (3.42, push), (3.86, sway), (4.24, low), (DODGE_SECONDS, low)])
    for side in "LR":
        b["foot" + side][4] = max(b["foot" + side][4], 0)
    b["hold"][3] = np.clip(b["hold"][3], 0, 1)
    b["footR"][4] += .05 * np.sin(np.pi * np.clip((s - 3.30) / .40, 0, 1))
    return solve(b)


def dodge_air(t):
    """Quanto è staccato da terra il suo punto più basso, mentre vola."""
    s = t * DODGE_SECONDS
    return .20 * np.sin(np.pi * np.clip((s - .24) / .34, 0, 1)) ** 1.0 + .035 * np.sin(np.pi * np.clip((s - .62) / .16, 0, 1))


# nome: (funzione, secondi, si ripete, va appoggiato a terra: sì, no, o quanto ne sta staccato a ogni momento)
CLIPS = {"idle": (idle, IDLE_SECONDS, True, False), "glance": (glance, GLANCE_SECONDS, False, False), "run": (run, RUN_SECONDS, True, False),
         "stop": (stop, STOP_SECONDS, False, False), "order": (order, ORDER_SECONDS, False, False), "hit": (hit, HIT_SECONDS, False, False),
         "down": (down, DOWN_SECONDS, False, True), "ride": (ride, RIDE_SECONDS, True, False), "saddled": (saddled, SADDLED_SECONDS, True, False),
         "guard": (facing, FACING_SECONDS, True, False), "ready": (ready, READY_SECONDS, False, False), "win": (win, WIN_SECONDS, False, False),
         "after": (after, AFTER_SECONDS, True, False),
         # Nella scena d'ingresso della tana.
         "walk": (walk, WALK_SECONDS, True, False), "stoop": (stoop, STOOP_SECONDS, False, False), "dodge": (dodge, DODGE_SECONDS, False, dodge_air),
         "pivot": (pivot, PIVOT_SECONDS, False, False)}
