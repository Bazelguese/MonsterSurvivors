"""I movimenti della Bardatura (docs/superpowers/specs/2026-12-28-bardatura-design.md, passo BD2).

Un movimento è una funzione del tempo che riempie un Act: bacino, schiena, collo, testa, e per ogni zampa dove sta
la PUNTA dello zoccolo e com'è girato. Le articolazioni le trova leg(), mai angoli delle zampe a mano: se no gli
zoccoli pattinano. Lo controlla trials(), chiamato dal forno.

I passi (trot, canter, gallop) sono un giro solo, lungo un secondo nel file: quanto dura davvero lo decide la velocità,
in scripts/systems/bard_motion.gd, con le lunghezze di STRIDES. Canter e gallop appoggiano le zampe negli stessi
momenti, così si possono mescolare. Coda e criniera qui hanno solo la posa: il resto lo fanno le molle del gioco.

Il segno degli angoli attorno a x: positivo = la punta va in giù e avanti per il corpo, all'indietro per le zampe.
"""
import numpy as np

import bard_body as bb
from model_core import rot, smooth

FPS = 30
V = lambda *a: np.array(a, float)
deg = np.degrees

NAMES = [b[0] for b in bb.bones()]
PARENT = {b[0]: b[1] for b in bb.bones()}
REST = {b[0]: V(*b[2]) for b in bb.bones()}
# La punta e il tacco dello zoccolo, contati dal nodo (y, z): le misure di legs() in bard_body.py.
TOE = {"F": .215, "B": .188}
HEEL = {"F": -.045, "B": -.028}
LEGS = ("FL", "FR", "BL", "BR")

# Quanto è lungo un giro (unità): il gioco li riceve dal forno.
STRIDES = {"trot": 2.60, "canter": 3.50, "gallop": 4.70}


def place(pose):
    """Dove sono e come sono girate tutte le ossa in questa posa."""
    out = {}
    for name in NAMES:
        r, move = pose.get(name, (np.eye(3), np.zeros(3)))
        up = PARENT[name]
        if up is None:
            out[name] = (r, REST[name] + move)
        else:
            pr, po = out[up]
            out[name] = (pr @ r, po + pr @ (REST[name] - REST[up] + move))
    return out


def keys(t, *points, loop=False):
    """Una curva morbida che passa da questi punti: (quando, valore...)."""
    at = np.array([p[0] for p in points], float)
    v = np.array([p[1:] for p in points], float)
    if loop:
        t = t % 1.0
        at, v = np.concatenate([at[-2:] - 1, at, at[:2] + 1]), np.concatenate([v[-2:], v, v[:2]])
    t = np.clip(t, at[0], at[-1])
    k = int(np.clip(np.searchsorted(at, t, "right") - 1, 0, len(at) - 2))
    slope = lambda i: (v[i + 1] - v[i - 1]) / (at[i + 1] - at[i - 1]) if 0 < i < len(at) - 1 else np.zeros(v.shape[1])
    h = at[k + 1] - at[k]
    s = (t - at[k]) / h
    out = (2 * s ** 3 - 3 * s ** 2 + 1) * v[k] + (s ** 3 - 2 * s * s + s) * h * slope(k) + (-2 * s ** 3 + 3 * s * s) * v[k + 1] + (s ** 3 - s * s) * h * slope(k + 1)
    return out if len(out) > 1 else float(out[0])


# --- Le zampe ------------------------------------------------------------------------------------
way = lambda a: V(-np.cos(np.radians(a)), -np.sin(np.radians(a)))     # (y, z) di chi pende girato di a gradi
turn_of = lambda y, z: deg(np.arctan2(-z, -y))


def leg(out, name, foot, missed):
    """Mette la zampa sullo zoccolo. foot = (punta z, quanto è alto il punto più basso, giro dello zoccolo, piega
    dello stinco rispetto alla linea della zampa, di lato). Aggiunge a missed di quanto non ci arriva."""
    z, lift, pitch, fold, side = foot
    kind, s = name[0], 1 if name[1] == "L" else -1
    a, b, c, h = (name + k for k in "abch")
    root_r, root_o = out["_"][PARENT[a]]
    # Lo zoccolo gira attorno alla punta se il tacco è su, attorno al tacco se è su la punta.
    r = rot(pitch)
    toe, heel = V(0, -REST[h][1], TOE[kind]), V(0, -REST[h][1], HEEL[kind])
    lowest = min((r @ toe)[1], (r @ heel)[1])
    spot = V(REST[h][0] + side, lift - lowest, z - (r @ toe)[2])      # il nodo, nel mondo
    local = root_r.T @ (spot - root_o) + REST[PARENT[a]]
    tilt = turn_of(*(root_r @ V(0, -1, 0))[1:])                       # quanto è già girato chi la porta
    hip = REST[a]
    # Di lato: tutta la zampa si apre dall'anca.
    drop = hip[1] - local[1]
    open_ = np.arctan2(local[0] - REST[h][0], drop)
    fall = np.hypot(local[0] - REST[h][0], drop)
    A, H = V(hip[1], hip[2]), V(hip[1] - fall, local[2])
    segs = [REST[b] - REST[a], REST[c] - REST[b], REST[h] - REST[c]]
    long = [np.hypot(q[1], q[2]) for q in segs]
    own = [turn_of(q[1], q[2]) for q in segs]
    line = turn_of(*(H - A))
    bend = -1 if kind == "F" else 1            # il gomito sta dietro, la grassella davanti
    best = None
    for off in sorted(np.arange(-80, 81, 2.0), key=abs):
        shin = line + fold + off
        C = H - way(shin) * long[2]
        d = np.linalg.norm(C - A)
        if not abs(long[0] - long[1]) + .02 < d < (long[0] + long[1]) * .998:
            continue
        up = np.arccos(np.clip((long[0] ** 2 + d * d - long[1] ** 2) / (2 * long[0] * d), -1, 1))
        first = turn_of(*(C - A)) - bend * deg(up)
        B = A + way(first) * long[0]
        second = turn_of(*(C - B))
        knee = shin - second
        if (kind == "F" and knee < -6) or (kind == "B" and knee > -8):
            continue
        best = (first, second, shin)
        break
    if best is None:
        missed.append(name)
        best = (line, line, line)
    first, second, shin = (q - o for q, o in zip(best, own))
    out[a] = (rot(0, 0, deg(open_)) @ rot(first), np.zeros(3))
    out[b] = (rot(second - first), np.zeros(3))
    out[c] = (rot(shin - second), np.zeros(3))
    out[h] = (rot(pitch - tilt - shin), np.zeros(3))


class Act(dict):
    """Una posa detta a parole. Gli angoli sono (x, y, z) gradi; hips_at è di quanto si sposta il bacino."""
    BLANK = dict(hips_at=(0, 0, 0), hips=(0, 0, 0), spine=(0, 0, 0), chest=(0, 0, 0), neck0=(0, 0, 0), neck1=(0, 0, 0), neck2=(0, 0, 0), head=(0, 0, 0),
                 earL=(0, 0, 0), earR=(0, 0, 0), tail0=(0, 0, 0), tail1=(0, 0, 0), tail2=(0, 0, 0), tail3=(0, 0, 0), mane0=(0, 0, 0), mane1=(0, 0, 0), mane2=(0, 0, 0), crown=(0, 0, 0))

    def __init__(self, **more):
        super().__init__(self.BLANK)
        for q in LEGS:
            self[q] = stood(q)
        self.update(more)

    def plus(self, **more):
        out = Act(**self)
        for k, v in more.items():
            out[k] = tuple(np.array(out[k], float) + v)
        return out


def stood(name):
    """Lo zoccolo dov'è da ferma. La piega è quella dello stinco nella posa di riposo."""
    kind = name[0]
    h, a = REST[name + "h"], REST[name + "a"]
    c = REST[name + "c"]
    return (h[2] + TOE[kind], 0.0, 0.0, turn_of(*(h - c)[1:]) - turn_of(*(h - a)[1:]), 0.0)


def mixed(a, b, k):
    return Act(**{q: tuple(np.array(a[q], float) * (1 - k) + np.array(b[q], float) * k) for q in a})


def solve(act, missed=None):
    missed = [] if missed is None else missed
    pose = {"hips": (rot(*act["hips"]), V(*act["hips_at"]))}
    for k in ("spine", "chest", "neck0", "neck1", "neck2", "head", "earL", "earR", "tail0", "tail1", "tail2", "tail3", "mane0", "mane1", "mane2", "crown"):
        pose[k] = (rot(*act[k]), np.zeros(3))
    pose["_"] = place(pose)
    for q in LEGS:
        leg(pose, q, act[q], missed)
    del pose["_"]
    return pose


# --- I passi -------------------------------------------------------------------------------------
def step(t, down, duty, stride, front, rear, high, fold, name):
    """Una zampa in un passo. Tocca al momento down e resta giù per duty del giro, con la punta che va indietro
    alla velocità del terreno, da front in poi; poi si piega e torna avanti. high = quanto si alza."""
    kind = name[0]
    base = REST[name + "h"][2] + TOE[kind]
    # Dietro passano di fuori, davanti di dentro: se no in corsa si toccano.
    side = (.055 if kind == "B" else -.045) * (1 if name[1] == "L" else -1) * min(stride / 4.7, 1)
    u = (t - down) % 1.0
    rest = stood(name)[3]
    if u <= duty:
        s = u / duty
        z = base + front - stride * u
        # In fondo all'appoggio il tacco si alza e la zampa si distende dietro.
        roll = 48 * smooth(.55, 1.0, s)
        return (z, 0.0, roll, rest + (6 if kind == "F" else 18) * smooth(.4, 1.0, s), side)
    s = (u - duty) / (1 - duty)
    z0, z1 = base + front - stride * duty, base + front
    speed = -stride * (1 - duty)
    # Stacca e atterra già con la velocità del terreno.
    k0, k1 = .55 * speed, .40 * speed
    z = (2 * s ** 3 - 3 * s * s + 1) * z0 + (s ** 3 - 2 * s * s + s) * k0 + (3 * s * s - 2 * s ** 3) * z1 + (s ** 3 - s * s) * k1
    if kind == "F":
        lift = keys(s, (0, 0), (.16, .45 * high), (.42, high), (.68, .72 * high), (.88, .22 * high), (1, 0))
        roll = keys(s, (0, 48), (.18, 92), (.42, 108), (.66, 58), (.86, 2), (1, 0))
        knee = keys(s, (0, 6), (.20, .75 * fold), (.44, fold), (.68, .45 * fold), (.88, 0), (1, 0))
    else:
        lift = keys(s, (0, 0), (.18, .55 * high), (.42, high), (.68, .70 * high), (.88, .20 * high), (1, 0))
        roll = keys(s, (0, 48), (.18, 80), (.42, 62), (.68, 22), (.88, -4), (1, 0))
        knee = keys(s, (0, 18), (.18, 14), (.44, -.45 * fold), (.70, -.30 * fold), (.90, 0), (1, 0))
    return (z, max(lift, 0.0), roll, rest + knee, side)


def gallop_like(t, stride, reach, much):
    """Dietro una dopo l'altra, un attimo disteso, davanti una dopo l'altra, poi raccolta per aria. much = 0 piccolo
    galoppo, 1 a slancio pieno."""
    duty = .26
    a = 2 * np.pi * t
    wave = lambda at: np.cos(a - 2 * np.pi * at)
    # Alta quando è raccolta per aria, giù quando il peso è sulle zampe davanti.
    up = -.095 - .045 * much + (.048 + .026 * much) * wave(.88) - .012 * np.cos(2 * a - 4 * np.pi * .16)
    nose = (5.0 + 2.6 * much) * wave(.20)                 # muso in su mentre spinge dietro
    curl = (5.5 + 4.5 * much) * wave(.90)                 # la schiena si chiude quando è raccolta
    act = Act(hips_at=(0, up, .03 * wave(.62)), hips=(2 - nose - .9 * curl, 0, 1.2 * wave(.05)), spine=(.9 * curl, 0, 0), chest=(.55 * curl, 0, -1.2 * wave(.05)),
              neck0=(8 + 15 * much + .55 * nose - .5 * curl, 0, 0), neck1=(3 + 5 * much + 3.0 * wave(.60), 0, 0), neck2=(2 * much + 2.0 * wave(.66), 0, 0),
              head=(-10 - 19 * much - 3.0 * wave(.64) + .3 * nose, 0, 0), earL=(-14 - 14 * much + 3 * wave(.7), 0, 0), earR=(-14 - 14 * much + 3 * wave(.75), 0, 0),
              tail0=(8 + 10 * much + 6 * wave(.95), 0, 0), tail1=(2 + 5 * wave(.05), 0, 0), tail2=(-4 + 5 * wave(.17), 0, 0), tail3=(-6 + 5 * wave(.29), 0, 0),
              mane0=(4 * wave(.80), 0, 0), mane1=(4 * wave(.84), 0, 0), mane2=(4 * wave(.88), 0, 0), crown=(5 * wave(.78), 0, 0))
    high, fold = .34 + .08 * much, 62 + 10 * much
    act["BR"] = step(t, .00, duty, stride, reach[1], 0, high * .80, fold, "BR")
    act["BL"] = step(t, .10, duty, stride, reach[1] + .04, 0, high * .80, fold, "BL")
    act["FR"] = step(t, .37, duty, stride, reach[0], 0, high, fold, "FR")
    act["FL"] = step(t, .49, duty, stride, reach[0] + .05, 0, high, fold, "FL")
    return act


def canter(t):
    return gallop_like(t, STRIDES["canter"], (.40, .52), 0.0)


def gallop(t):
    return gallop_like(t, STRIDES["gallop"], (.58, .66), 1.0)


def trot(t):
    """Le zampe in croce, due alla volta: corto, rigido, da ferro. Per quando va piano (il fango)."""
    a = 2 * np.pi * t
    beat, late = np.cos(2 * a - .9), np.cos(2 * a - 1.7)
    sway = np.cos(a)
    act = Act(hips_at=(0, -.035 + .026 * beat, 0), hips=(1.0 * beat, 0, 2.0 * sway), spine=(0, 0, -.8 * sway), chest=(-1.0 * beat, 0, -1.6 * sway),
              neck0=(2 + 2.2 * late, 0, .6 * sway), neck1=(1.4 * late, 0, 0), head=(-3 - 2.4 * late, 0, 0), earL=(-6 + 4 * beat, 0, 0), earR=(-6 + 4 * late, 0, 0),
              tail0=(4 + 3 * late, 5 * sway, 0), tail1=(2 * beat, 5 * np.cos(a - .5), 0), tail2=(2 * late, 5 * np.cos(a - 1.0), 0), tail3=(0, 5 * np.cos(a - 1.5), 0))
    stride, duty = STRIDES["trot"], .34
    for name, down in (("FL", 0), ("BR", .01), ("FR", .5), ("BL", .51)):
        act[name] = step(t, down, duty, stride, .40 if name[0] == "F" else .46, 0, .26 if name[0] == "F" else .20, 54, name)
    return act


# --- Da ferma ------------------------------------------------------------------------------------
STAND_SECONDS, PAW_SECONDS, SHAKE_SECONDS, BRAKE_SECONDS, SHY_SECONDS, HOLLOW_SECONDS = 5.0, 2.4, 1.7, .95, .80, 6.0


def stand(t):
    """Viva ma ferma: sposta il peso, gira un orecchio, la testa cala e risale piano."""
    a = 2 * np.pi * t / STAND_SECONDS
    breath, sway = np.sin(2 * a), np.sin(a)
    ear = keys(t, (0, 0), (1.0, 0), (1.25, 34), (1.9, 34), (2.2, 0), (5, 0))
    other = keys(t, (0, 0), (3.1, 0), (3.3, 26), (3.7, 26), (4.0, 0), (5, 0))
    return Act(hips_at=(.022 * sway, -.012 + .006 * breath, .008 * breath), hips=(.4 * breath, 0, -1.4 * sway), spine=(-.3 * breath, 0, .6 * sway), chest=(-.5 * breath, 0, .8 * sway),
               neck0=(1.2 * np.sin(2 * a - .6) + 1.5, 2.0 * np.sin(a - .8), 0), neck1=(1.2 * np.sin(2 * a - .9), 2.4 * np.sin(a - 1.0), 0), head=(-1.6 * np.sin(2 * a - 1.2), 3.0 * np.sin(a - 1.2), 1.4 * np.sin(a - .6)),
               earL=(0, ear, -.3 * ear), earR=(0, -other, .3 * other), tail0=(-6, 4 * np.sin(a - .4), 0), tail1=(-3 + 1.5 * breath, 5 * np.sin(a - .9), 0), tail2=(1.5 * breath, 5 * np.sin(a - 1.4), 0), tail3=(0, 5 * np.sin(a - 1.9), 0))


def paw(t):
    """Gratta il terreno con lo zoccolo destro, due volte: ha fretta."""
    act = stand(0)
    on = keys(t, (0, 0), (.35, 1), (1.85, 1), (2.4, 0))
    base = stood("FR")
    # Avanti basso, giù, e raschia indietro.
    z, lift, roll, fold = keys(t, (0, 0, 0, 0, 0), (.30, .02, .14, 34, 30), (.52, .30, .10, 4, 8), (.64, .34, .0, 0, 0), (.92, -.16, .0, 26, 6), (1.06, -.08, .15, 46, 36), (1.26, .28, .10, 4, 8), (1.38, .33, .0, 0, 0), (1.68, -.18, .0, 28, 6), (1.88, -.06, .10, 34, 22), (2.12, .0, .0, 0, 0), (2.4, 0, 0, 0, 0))
    act = act.plus(hips_at=(.045 * on, -.012 * on, -.05 * on), hips=(0, 0, -1.6 * on), chest=(1.5 * on, 0, 1.0 * on), neck0=(12 * on, 0, 0), neck1=(7 * on, -2 * on, 0), neck2=(3 * on, 0, 0),
                   head=(-6 * on + 5 * keys(t, (0, 0), (.64, 0), (.92, 1), (1.3, 0), (1.68, 1), (2.1, 0), (2.4, 0)), -4 * on, 0), earL=(-18 * on, 0, 0), earR=(-18 * on, 0, 0), tail0=(4 * on, 0, 0))
    act["FR"] = (base[0] + z, max(lift, 0), roll, base[3] + fold, 0)
    return act


def shake(t):
    """Scuote la testa: i pezzi del collo battono uno sull'altro."""
    act = stand(0)
    on = keys(t, (0, 0), (.25, 1), (1.05, .8), (1.7, 0))
    w = lambda late: np.sin(2 * np.pi * 3.4 * max(t - .15 - late, 0)) * keys(t - late, (0, 0), (.15, 0), (.35, 1), (.8, .7), (1.25, 0), (1.7, 0))
    return act.plus(hips_at=(0, -.01 * on, -.02 * on), chest=(0, 0, 1.2 * w(.12)), neck0=(4 * on, 3 * w(.10), 5 * w(.10)), neck1=(2 * on, 3 * w(.05), 8 * w(.05)), neck2=(0, 2 * w(.02), 9 * w(.02)), head=(-2 * on, 4 * w(0), 15 * w(0)),
                    earL=(-10 * on, 0, 16 * w(.07)), earR=(-10 * on, 0, 16 * w(.07)), mane0=(0, 0, 14 * w(.10)), mane1=(0, 0, 12 * w(.14)), mane2=(0, 0, 9 * w(.18)), crown=(0, 0, 16 * w(.10)), tail0=(0, 8 * w(.2), 0), tail1=(0, 8 * w(.27), 0), tail2=(0, 8 * w(.34), 0))


def brake(t):
    """Punta le zampe davanti, la groppa va giù e il peso le passa sopra; poi si rimette dritta."""
    # quanto è seduta, quanto è ancora indietro, quanto oscilla in avanti alla fine
    low, back = keys(t, (0, .30, .02), (.13, 1, -.20), (.32, .94, -.25), (.54, .38, -.02), (.70, 0, .040), (.95, 0, 0))
    act = stand(0).plus(hips_at=(0, -.27 * low, back), hips=(-15 * low, 0, 0), spine=(5 * low, 0, 0), chest=(6 * low, 0, 0), neck0=(-9 * low + 260 * max(back, 0), 0, 0), neck1=(-7 * low, 0, 0), neck2=(-3 * low, 0, 0),
                        head=(22 * low - 120 * max(back, 0), 0, 0), earL=(-26 * low, 0, 0), earR=(-26 * low, 0, 0), tail0=(20 * low, 0, 0), tail1=(12 * low, 0, 0), crown=(22 * low, 0, 0), mane0=(16 * low, 0, 0), mane1=(12 * low, 0, 0))
    # Davanti piantate lontano, dietro sotto la pancia; poi una alla volta tornano al loro posto.
    for name, far, late in (("FL", .30, .50), ("FR", .20, .60), ("BL", .34, .56), ("BR", .24, .68)):
        base = stood(name)
        home = smooth(late, late + .20, t)
        up = np.sin(np.pi * np.clip((t - late) / .20, 0, 1))
        act[name] = (base[0] + far * (1 - home), .07 * up, 14 * up - (5 if name[0] == "F" else 0) * (1 - home) * smooth(.30, .0, t), base[3] + 14 * up * (1 if name[0] == "F" else -1), 0)
    return act


def shy(t):
    """Lo scarto: un passo di lato, la testa via dal colpo; i pezzi tremano (quello lo fa il gioco)."""
    go = keys(t, (0, 0), (.14, 1), (.34, .85), (.62, .12), (.80, 0))
    act = stand(0).plus(hips_at=(-.13 * go, -.05 * go, -.03 * go), hips=(-2 * go, 0, 5 * go), spine=(0, 0, -1.5 * go), chest=(-3 * go, 0, -2 * go), neck0=(-3 * go, -8 * go, 0), neck1=(-2 * go, -9 * go, 0), head=(9 * go, -10 * go, -9 * go),
                        earL=(-30 * go, 0, 0), earR=(-30 * go, 0, 0), tail0=(12 * go, 12 * go, 0), tail1=(4 * go, 8 * go, 0), crown=(12 * go, 0, 0))
    for name, late in (("FR", .02), ("BR", .06), ("FL", .20), ("BL", .24)):
        base = stood(name)
        out = smooth(late, late + .12, t) * (1 - smooth(late + .38, late + .52, t))
        up = np.sin(np.pi * np.clip((t - late) / .12, 0, 1)) + np.sin(np.pi * np.clip((t - late - .38) / .14, 0, 1))
        act[name] = (base[0], .07 * up, 10 * up, base[3] + 14 * up * (1 if name[0] == "F" else -1), -.12 * out)
    return act


def hollow(t):
    """I finimenti senza nessuno dentro: in piedi per abitudine, la testiera che pende e dondola appena."""
    a = 2 * np.pi * t / HOLLOW_SECONDS
    sway = np.sin(a)
    act = stand(0)
    return act.plus(hips_at=(.010 * sway, -.075, -.03), hips=(-3, 0, -1.2 * sway), spine=(2, 0, .5 * sway), chest=(5, 0, .8 * np.sin(a - .4)), neck0=(20 + .8 * np.sin(a - .5), 1.5 * np.sin(a - .6), 1.5 * np.sin(a - .6)),
                    neck1=(16 + 1.0 * np.sin(a - .9), 2 * np.sin(a - .9), 2 * np.sin(a - .9)), neck2=(12, 2 * np.sin(a - 1.2), 2 * np.sin(a - 1.2)), head=(12 + 2.0 * np.sin(a - 1.4), 2 * np.sin(a - 1.5), 4 * np.sin(a - 1.5)),
                    earL=(-34, 0, 14), earR=(-30, 0, -20))


# nome: (funzione, secondi nel file, si ripete)
MOVES = {"trot": (trot, 1.0, True), "canter": (canter, 1.0, True), "gallop": (gallop, 1.0, True), "stand": (stand, STAND_SECONDS, True),
         "paw": (paw, PAW_SECONDS, False), "shake": (shake, SHAKE_SECONDS, False), "brake": (brake, BRAKE_SECONDS, False), "shy": (shy, SHY_SECONDS, False), "hollow": (hollow, HOLLOW_SECONDS, True)}


# --- I controlli ---------------------------------------------------------------------------------
def between(poses, x):
    """La posa a metà fra due fotogrammi, come la vede il gioco (che va dritto fra uno e l'altro)."""
    k = min(int(x), len(poses) - 2)
    f = x - k
    out = {}
    for b in NAMES:
        (ra, ma), (rb, mb) = (p.get(b, (np.eye(3), np.zeros(3))) for p in (poses[k], poses[k + 1]))
        u, _s, v = np.linalg.svd(ra * (1 - f) + rb * f)
        out[b] = (u @ v, ma * (1 - f) + mb * f)
    return out


def sole(at, name):
    """Punta e tacco dello zoccolo, nel mondo."""
    r, o = at[name + "h"]
    kind = name[0]
    return [o + r @ (V(0, -REST[name + "h"][1], q)) for q in (TOE[kind], HEEL[kind])]


def trials(done, signs):
    """Cosa non va nei movimenti (vuoto = tutto bene). signs = i punti e i pesi dei segni, per lo spazio del domatore."""
    wrong = []
    phases = {"canter": {"BR": (0, .26), "BL": (.10, .26), "FR": (.37, .26), "FL": (.49, .26)}, "trot": {"FL": (0, .34), "BR": (.01, .34), "FR": (.5, .34), "BL": (.51, .34)}}
    phases["gallop"] = phases["canter"]
    for name, (what, seconds, loop) in MOVES.items():
        missed = []
        for t in np.linspace(0, seconds, 120):
            solve(what(t), missed)
        if missed:
            wrong.append("%s: la zampa non arriva dove deve (%s, %d volte su 120)" % (name, sorted(set(missed)), len(missed)))
        poses = done[name][0]
        slip = under = 0.0
        near = 9.0
        for x in np.linspace(0, len(poses) - 1, 150):
            t = x / (len(poses) - 1)
            at = place(between(poses, x))
            soles = {q: sole(at, q) for q in LEGS}
            under = min(under, min(p[1] for q in soles.values() for p in q))
            for s in "LR":
                a, b = np.mean(soles["F" + s], axis=0), np.mean(soles["B" + s], axis=0)
                near = min(near, np.linalg.norm(a - b))
            for q, (down, duty) in phases.get(name, {}).items():
                u = (t - down) % 1.0
                if .02 < u < duty - .02:
                    plan = what(t)[q][0]
                    slip = max(slip, abs(soles[q][0][2] - plan), abs(min(p[1] for p in soles[q])))
        if slip > .025:
            wrong.append("%s: uno zoccolo a terra scivola di %.3f" % (name, slip))
        if under < -.02:
            wrong.append("%s: uno zoccolo va sotto terra di %.3f" % (name, -under))
        if near < .20:
            wrong.append("%s: due zoccoli si toccano (%.3f)" % (name, near))
        if loop and max(np.abs(poses[0][b][0] - poses[-1][b][0]).max() for b in poses[0]) > .02:
            wrong.append("%s: il giro non si chiude" % name)
        jump = max(deg(np.arccos(np.clip((np.trace(a[b][0].T @ c[b][0]) - 1) / 2, -1, 1))) for a, c in zip(poses, poses[1:]) for b in a)
        if jump > 34:
            wrong.append("%s: uno scatto di %.0f gradi in un fotogramma" % (name, jump))
        # Criniera, coda e testa non devono finire addosso a chi sta in sella.
        x, y, z = bb.SEAT
        for k in range(0, len(poses), 3):
            for who, m in signs.items():
                p = m.posed(poses[k])
                r, o = place(poses[k])["saddle"]
                q = (p - o) @ r + bb.SEAT
                inside = (np.abs(q[:, 0]) < .28) & (q[:, 1] > y + .30) & (q[:, 2] > z - .30) & (q[:, 2] < z + .28)
                if inside.sum() > 0:
                    wrong.append("%s: %s, %d punti addosso al domatore al fotogramma %d" % (name, who, inside.sum(), k))
                    break
    return wrong


def clips():
    out = {}
    for name, (what, seconds, loop) in MOVES.items():
        n = int(round(seconds * FPS))
        out[name] = ([solve(what(k / FPS)) for k in range(n + 1)], loop)
    return out
