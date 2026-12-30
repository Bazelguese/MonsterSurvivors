"""I ragni palombari: quello che serve a tutti e tre, e nessun gesto. Otto zampe che si alternano, l'acqua che resta in piano mentre
il corpo gira, le bollicine che salgono, gli effetti d'acqua dipinti in piccolo in un angolo e portati al loro posto. I gesti stanno in
rig_spider_diver (stadio 1), rig_spider_angler (2) e rig_spider_weaver (3)."""

import numpy as np

import rig_ant
import rig_mantis
from rig_core import RES, SIDE, grid, smooth_shape
from rig_four import TAU, Four, curve, follow, later, layers
from rig_spines import spun, stood

FEET = ("fn", "ff", "gn", "gf", "mn", "mf", "hn", "hf")
# Quattro zampe per volta: chi e' a terra insieme (la seconda squadra mezzo giro dopo).
SQUAD = {"fn": 0.0, "mf": 0.05, "gf": 0.03, "hn": 0.09, "mn": 0.55, "ff": 0.5, "gn": 0.53, "hf": 0.6}
FOAM, SKY, BLUE, DEEP, NIGHT = (236, 252, 255), (126, 214, 232), (74, 146, 214), (36, 86, 158), (14, 28, 62)


class Spider(Four):
    """Come Four, con tutte le zampe che ha."""

    def __init__(self, bones, hip, shoulder, middle, **how):
        super().__init__(bones, hip=hip, shoulder=shoulder, middle=middle, **how)
        at = {b[0]: np.array(b[2], float) for b in bones}
        self.bones = bones
        self.feet = [f for f in FEET if f + "3" in at]
        self.legs = knees(bones, self.feet)
        self.soles = {f: at[f + "3"] for f in self.feet}
        self.joints = {f: at[f + "1"] for f in self.feet}
        self.starts = [SQUAD[f] for f in self.feet]


def knees(bones, feet):
    """Ogni zampa piega il ginocchio dalla parte in cui e' disegnato."""
    at = {b[0]: np.array(b[2], float) for b in bones}
    legs = []
    for f in feet:
        way, knee = at[f + "3"] - at[f + "1"], at[f + "2"] - at[f + "1"]
        legs.append((f + "1", f + "2", f + "3", 1 if way[0] * knee[1] - way[1] * knee[0] > 0 else -1))
    return legs


class Shell(rig_ant.Shell):
    """I gusci senza le zampe, neanche quelle della quarta coppia."""

    def __init__(self, bones):
        super().__init__(bones)
        self.bones = [b for b in self.bones if not (b[0][:2] in FEET and b[0][-1] in "123")]


def every(feet, **how):
    """La stessa riga per piu' piedi: every(("fn", "mn"), x=..., y=...)."""
    return {f"{foot}_{what}": line for foot in feet for what, line in how.items()}


def boil(s, much, seed=0.0, slow=1.0):
    """Quattro punti del pelo dell'acqua che ballano ognuno per conto suo: much = quanto (una riga o un numero)."""
    out = {}
    at = np.linspace(0, 1, int(round(s * 60)) + 1)
    tall = np.asarray(curve(s, much), float) if isinstance(much, str) else np.full(len(at), float(much))
    for k in range(4):
        a, b = max(round(slow * s * (2.6 + 0.7 * k)), 1), max(round(slow * s * (4.3 - 0.5 * k)), 1)
        out[f"w{k + 1}_y"] = tall * (0.62 * np.sin(TAU * (a * at + 0.31 * k + seed)) + 0.38 * np.sin(TAU * (b * at + 0.57 * k + seed)))
    return out


def on_water(made, water="water", up="bubble", shine=None, swing=16.0):
    """L'acqua resta in piano comunque giri il corpo (quello che la scuote lo aggiunge il movimento). Si schiaccia col suo vetro, e non ne
    esce mai: dove il vetro e' schiacciato di sbieco si stringe quanto basta. swing = i gradi di dondolio lasciati alla molla."""
    ways = np.linspace(0, np.pi, 24, endpoint=False)[:, None]
    for clip in made.values():
        t = clip["tracks"]
        n = len(t["body.y"])
        get = lambda name: np.asarray(t.get(name, np.zeros(n)), float)
        level = -(get("body.giro") + get(f"{up}.giro"))
        tall = 1 + get(f"{up}.lungo")
        wide = 1 - 0.4 * get(f"{up}.lungo") + get(f"{up}.largo")
        radius = lambda a: 1.0 / np.sqrt((np.cos(a) / wide) ** 2 + (np.sin(a) / tall) ** 2)       # quanto e' largo il vetro in quel verso
        for bone, loose in ((water, swing),) + (((shine, 0.0),) if shine else ()):
            own = get(f"{bone}.giro") + level
            t[f"{bone}.giro"] = own
            turn = np.radians(own)
            sx, sy = radius(turn), radius(turn + np.pi / 2)
            fits = np.ones(n)
            for more in (-loose, 0.0, loose) if loose else (0.0,):
                mine = 1.0 / np.sqrt((np.cos(ways) / sx) ** 2 + (np.sin(ways) / sy) ** 2)
                fits = np.minimum(fits, (radius(ways + turn + np.radians(more)) / mine).min(0))
            sx, sy = sx * fits, sy * fits
            t[f"{bone}.lungo"] = get(f"{bone}.lungo") + sy - 1
            t[f"{bone}.largo"] = get(f"{bone}.largo") + sx - 1 + 0.4 * (sy - 1)
    return made


def same_size(made, child, up):
    """Un pezzo che si allarga e si schiaccia con quello a cui e' attaccato."""
    for clip in made.values():
        t = clip["tracks"]
        n = len(t["body.y"])
        for what in ("lungo", "largo"):
            t[f"{child}.{what}"] = np.asarray(t.get(f"{child}.{what}", np.zeros(n)), float) + np.asarray(t.get(f"{up}.{what}", np.zeros(n)), float)
    return made


def carry(clip, bones, name, on, point, dx=0.0, dy=0.0, still=False, level=True, turn=0.0, pose=None):
    """Porta un effetto su un punto del disegno tenuto da un osso: dx, dy = quanto piu' avanti e piu' in su; still = un secondo: resta
    dov'era in quel momento; level = non gira col corpo."""
    t = clip["tracks"]
    pivot, at, spin, big = pose or stood(bones, t)
    x, y = point
    spot = at[on] + spun((np.array([x, 256.0 - y]) - pivot[on]) * big[on], spin[on])
    if still is not False:
        k = int(round(still * 60))
        spot = np.repeat(spot[min(k, len(spot) - 1)][None], len(spot), 0)
    spot = spot + np.stack([-np.asarray(dx) * np.ones(len(spot)), np.asarray(dy) * np.ones(len(spot))], 1)
    up = next(b[1] for b in bones if b[0] == name)
    home = at[up] + spun((pivot[name] - pivot[up]) * big[up], spin[up])
    t[f"{name}.x"], t[f"{name}.y"] = home[:, 0] - spot[:, 0], spot[:, 1] - home[:, 1]
    t[f"{name}.giro"] = np.asarray(turn) - (spin[up] if level else 0.0)
    return clip


def put(clip, bones, name, x, y, turn=0.0):
    """Un effetto fermo in un punto della scena: x come nel disegno, y = quota da terra (numeri o una riga per fotogramma)."""
    t = clip["tracks"]
    pivot, at, spin, size = stood(bones, t)
    up = next(b[1] for b in bones if b[0] == name)
    home = at[up] + spun((pivot[name] - pivot[up]) * size[up], spin[up])
    t[f"{name}.x"], t[f"{name}.y"], t[f"{name}.giro"] = home[:, 0] - x, y - home[:, 1], turn - spin[up]
    return clip


def big(clip, name, tall, wide=None):
    """Quante volte e' grande un effetto (dipinto a grandezza 1): in alto e di lato, contando che chi si allunga si assottiglia."""
    n = len(clip["tracks"]["body.y"])
    tall = np.asarray(curve(clip["seconds"], tall, clip["loop"]), float)[:n] * np.ones(n)
    wide = tall if wide is None else np.asarray(curve(clip["seconds"], wide, clip["loop"]), float)[:n] * np.ones(n)
    clip["tracks"][f"{name}.lungo"], clip["tracks"][f"{name}.largo"] = tall - 1.0, wide - 1.0 + 0.4 * (tall - 1.0)
    return clip


def shown(made, name, spans):
    """L'effetto si vede solo in quei movimenti, fra quei secondi: spans = {movimento: (da, a)}."""
    for title, clip in made.items():
        n = len(clip["tracks"]["body.y"])
        at = np.linspace(0, clip["seconds"], n)
        a, b = spans.get(title, (-1.0, -1.0))
        clip["tracks"][f"{name}.via"] = np.where((at >= a - 1e-6) & (at <= b + 1e-6), 0.0, 1.0)
    return made


def rising(made, bones, names, on, center, radius, surface, busy, calm=0.5, up_speed=0.7):
    """Le bollicine: nascono in fondo, salgono dondolando e spariscono al pelo dell'acqua, sempre dritte in su. center, radius = la bolla nel
    disegno; surface = quanto sopra il centro sta il pelo; busy = {movimento: quanto piu' svelte (1 = come da fermo)}."""
    for title, clip in made.items():
        t = clip["tracks"]
        n = len(t["body.y"])
        pose = stood(bones, t)
        size = pose[3][on]
        for k, name in enumerate(names):
            turns = clip["seconds"] * up_speed * calm * busy.get(title, 1.0) * (1.0 + 0.23 * k)
            turns = max(round(turns), 1) if clip["loop"] else turns
            u = (np.linspace(0, 1, n) * turns + 0.37 * k + 0.11) % 1.0
            side = radius * 0.62 * np.sin(2.4 * k + 0.8)
            low = -np.sqrt(max((0.86 * radius) ** 2 - side ** 2, 0.0))
            x = side + 3.0 * np.sin(TAU * (2.0 * u + 0.3 * k))
            y = low + (surface - 6.0 - low) * u
            carry(clip, bones, name, on, center, dx=-x * size[:, 0], dy=y * size[:, 1], pose=pose)
            grow = np.clip(u / 0.12, 0, 1) * (0.55 + 0.6 * u) * (1.0 - 0.18 * (k % 3))
            t[f"{name}.lungo"], t[f"{name}.largo"] = grow - 1.0, 1.4 * (grow - 1.0)
            t[f"{name}.via"] = np.where((u < 0.03) | (u > 0.965), 1.0, 0.0)
    return made


def gathered(r, shell, clip, share, pull=0.0, on="body"):
    """Le zampe seguono il corpo invece di restare piantate, di quanto dice share (0-1); pull = quanto si raccolgono verso l'anca. Quello che
    ogni piede fa per conto suo (calcia, annaspa) ci si somma."""
    t, s = clip["tracks"], clip["seconds"]
    n = len(t["body.y"])
    much, near = np.clip(curve(s, share, clip["loop"]), 0, 1), curve(s, pull, clip["loop"])
    done = shell.pose(clip)
    for foot in r.feet:
        rest, hip = shell.at[foot + "3"], shell.at[foot + "1"]
        far = shell.where(done, on, (rest[0], 256.0 - rest[1]))
        close = shell.where(done, on, (hip[0], 256.0 - hip[1]))
        for axis, k, side in (("x", 0, -1.0), ("y", 1, 1.0)):
            goal = side * (far[k] + near * (close[k] - far[k]) - rest[k])
            t[f"{foot}.{axis}"] = np.asarray(t.get(f"{foot}.{axis}", np.zeros(n)), float) + much * goal
        t[f"{foot}.giro"] = np.asarray(t.get(f"{foot}.giro", np.zeros(n)), float) + much * np.asarray(t["body.giro"], float)
    clip["carried"] = {foot: much for foot in r.feet}
    return clip


def ground(r, shell, hull, clip, tuck=None, pull=0.0, when=None, above=None, most=1.2, top=1.34, floor=2.0, tips=None, lie=None):
    """Gli ultimi conti: le zampe raccolte (tuck), i gusci appoggiati per terra (when, above: vedi rig_ant.touch), nessun piede sotto terra o stirato."""
    if tuck:
        gathered(r, shell, clip, tuck, pull)
    n = len(clip["tracks"]["body.y"])
    high = None if above is None else np.interp(np.linspace(0, clip["seconds"], n), *zip(*above))
    rig_ant.touch(shell, clip, hull, when, floor=floor, above=high)
    if tips is None:
        rig_mantis.settle_feet(clip, r.feet)
    rig_mantis.tie(shell, clip, r.legs, most, top)
    return rig_mantis.settle_feet(clip, r.feet) if tips is None else claws(r, clip, tips, lie=lie)


def claws(r, clip, tips, floor=0.0, lie=None):
    """Gli artigli non bucano il terreno: dove la punta ci finirebbe dentro, la zampa sale. tips = {piede: la punta nel disegno}; lie = quanto
    (0-1) la zampa si affloscia: l'artiglio, comunque sia girato, si posa a terra."""
    much = 0.0 if lie is None else np.clip(curve(clip["seconds"], lie, clip["loop"]), 0, 1)
    t = clip["tracks"]
    n = len(t["body.y"])
    for foot, (x, y) in tips.items():
        ax, ay = r.soles[foot]
        a = np.radians(np.asarray(t.get(f"{foot}.giro", np.zeros(n)), float))
        low = 256.0 - ay + (x - ax) * np.sin(a) + (ay - y) * np.cos(a)
        need = min(floor, 256.0 - y) - low
        flat = np.maximum(13.0 - low, 15.0 - (256.0 - ay))                # la punta a terra, e anche l'attacco dell'artiglio
        y_ = np.asarray(t[f"{foot}.y"], float)
        t[f"{foot}.y"] = np.maximum((1 - much) * y_ + much * np.minimum(y_, flat), need)
    return clip


def level(clip, water, up, most=11.0, share=0.8):
    """L'acqua di una cupola che non e' tonda: resta in piano solo di quanto ci sta dentro, e di poco oltre ci arriva dolcemente."""
    t = clip["tracks"]
    n = len(t["body.y"])
    get = lambda name: np.asarray(t.get(name, np.zeros(n)), float)
    want = get(f"{water}.giro") - share * (get("body.giro") + get(f"{up}.giro"))
    t[f"{water}.giro"] = most * np.tanh(want / most)
    return clip


def arm(name, base, curl, lag=0.03, bones=6, extra=None):
    """Un braccio lungo a sei ossa: base = quanto si gira alla radice, curl = quanto si arriccia (+) o si distende (-), la punta sempre dopo."""
    parts = [follow({f"{name}1": 0.62, f"{name}2": 0.38}, base, lag), follow({f"{name}{k}": 1.0 / (bones - 2) for k in range(3, bones + 1)}, later(curl, 2 * lag) if isinstance(curl, str) else curl, lag)]
    return layers(*parts, *([extra] if extra else []))


def limp(shell, clip, names, room=5.0):
    """Un braccio non buca il terreno: osso dopo osso, dove la punta ci finirebbe dentro si raddrizza quanto basta e ci si posa sopra."""
    t = clip["tracks"]
    n = len(t["body.y"])
    get = lambda key: np.asarray(t.get(key, np.zeros(n)), float)
    done = shell.pose(clip)
    a, b = shell.at[names[0]], shell.tip[names[0]]
    foot = np.asarray(shell.where(done, names[0], (a[0], 256.0 - a[1])))
    end = np.asarray(shell.where(done, names[0], (b[0], 256.0 - b[1])))
    spin = np.degrees(np.unwrap(np.arctan2(end[1] - foot[1], end[0] - foot[0]))) - np.degrees(np.arctan2(b[1] - a[1], b[0] - a[0])) - get(f"{names[0]}.giro")
    high, before = foot[1] * np.ones(n), spin                       # quanto e' girato chi lo regge
    for name in names:
        a, b = shell.at[name], shell.tip[name]
        rest, long = np.degrees(np.arctan2(b[1] - a[1], b[0] - a[0])), np.hypot(b[0] - a[0], b[1] - a[1])
        way = rest + before + get(f"{name}.giro")
        least = np.degrees(np.arcsin(np.clip((room - high) / long, -1.0, 0.97)))
        turns = np.floor((way + 90.0) / 360.0) * 360.0
        near = way - turns                                          # fra -90 e 270
        good = np.where(near < 90.0, np.maximum(near, least), np.minimum(near, 180.0 - least)) + turns
        t[f"{name}.giro"] = good - rest - before
        high, before = high + long * np.sin(np.radians(good)), good - rest
    return clip


def leg_pose(bones, clip, foot, longest=1.5, pose=None):
    """Una zampa in posa come la mette il gioco (rig_body.gd): anca, ginocchio, caviglia, il giro dell'artiglio e le due ossa (giro, misure)."""
    t = clip["tracks"]
    pivot, at, spin, size = pose or stood(bones, t)
    n = len(t["body.y"])
    get = lambda what: np.asarray(t.get(f"{foot}.{what}", np.zeros(n)), float)
    up, low, paw = (pivot[foot + k] for k in "123")
    hip = at["body"] + spun((up - pivot["body"]) * size["body"], spin["body"])
    goal = paw + np.stack([-get("x"), get("y")], 1)
    thigh, shin = low - up, paw - low
    a, b = np.hypot(*thigh), np.hypot(*shin)
    line = goal - hip
    far = np.maximum(np.hypot(line[:, 0], line[:, 1]), 1.0)
    reach = (a + b) * 0.9995
    much = np.minimum(1.0, reach * longest / far)
    goal, far = hip + line * much[:, None], far * much
    longer = np.maximum(far / reach, 1.0)
    a, b = a * longer, b * longer
    far = np.maximum(far, np.abs(a - b) + 0.5)
    bend = np.degrees(np.arccos(np.clip((a * a + far * far - b * b) / (2 * a * far), -1, 1)))
    way = (goal - hip) / np.maximum(np.hypot(*(goal - hip).T), 1e-6)[:, None]
    side = knees(bones, [foot])[0][3]
    knee = hip + spun(way * a[:, None], -bend * side)
    laid = []
    for start, end, rest in ((hip, knee, thigh), (knee, goal, shin)):
        d = end - start
        tall = abs(rest[1]) >= abs(rest[0])
        long = np.sqrt(np.maximum((d ** 2).sum(1) - rest[0 if tall else 1] ** 2, 1.0)) / abs(rest[1 if tall else 0])
        big_ = np.stack([np.ones(n), long] if tall else [long, np.ones(n)], 1)
        bent = rest * big_
        laid.append((np.degrees(np.arctan2(d[:, 1], d[:, 0]) - np.arctan2(bent[:, 1], bent[:, 0])), big_))
    return hip, knee, goal, get("giro"), laid


def lay(clip, name, spot, angle, size, pose, up="body"):
    """Mette un osso figlio del corpo in un punto della scena, girato e grande quanto si dice."""
    t = clip["tracks"]
    pivot, at, spin, big_ = pose
    home = at[up] + spun((pivot[name] - pivot[up]) * big_[up], spin[up])
    t[f"{name}.x"], t[f"{name}.y"] = home[:, 0] - spot[:, 0], spot[:, 1] - home[:, 1]
    t[f"{name}.giro"] = (np.asarray(angle) - spin[up] + 180.0) % 360.0 - 180.0
    t[f"{name}.giro"] = np.degrees(np.unwrap(np.radians(t[f"{name}.giro"])))
    t[f"{name}.lungo"], t[f"{name}.largo"] = size[:, 1] - 1.0, size[:, 0] - 1.0 + 0.4 * (size[:, 1] - 1.0)


def drape(made, bones, upper, lower, fold, ribs, claw, opened):
    """Un telo fra due zampe, in due disegni: quello chiuso (fold: le sue ossa copiano stinco e artiglio delle due zampe) e quello dipinto gia'
    aperto (ribs: quattro stecche di due ossa, la prima lungo upper e l'ultima lungo lower, le altre in mezzo). claw = {zampa: fin dove arriva
    lungo l'artiglio, dal suo attacco}; opened = {movimento: (da, a)} quando si vede quello aperto."""
    for title, clip in made.items():
        t = clip["tracks"]
        n = len(t["body.y"])
        at = np.linspace(0, clip["seconds"], n)
        a, b = opened.get(title, (-1.0, -1.0))
        wide = (at >= a - 1e-6) & (at <= b + 1e-6)
        pose = stood(bones, t)
        pivot = pose[0]
        legs = {f: leg_pose(bones, clip, f, pose=pose) for f in (upper, lower)}
        for (shin, paw), foot in zip(fold, (upper, lower)):
            _, knee, goal, turn, laid = legs[foot]
            lay(clip, shin, knee, laid[1][0], laid[1][1], pose)
            lay(clip, paw, goal, turn, np.ones((n, 2)), pose)
            t[f"{shin}.via"] = t[f"{paw}.via"] = np.where(wide, 1.0, 0.0)
        ends = {}
        for foot in (upper, lower):
            hip, knee, goal, turn, _ = legs[foot]
            ends[foot] = (hip, knee, goal + spun(np.repeat(np.array(claw[foot], float)[None], n, 0), turn))
        top = 0.5 * (ends[upper][0] + ends[lower][0])
        polar = {}
        for foot in (upper, lower):
            for k in (1, 2):
                d = ends[foot][k] - top
                polar[foot, k] = np.degrees(np.arctan2(d[:, 1], d[:, 0])), np.hypot(d[:, 0], d[:, 1])
        for j, (first, second) in enumerate(ribs):
            u = j / (len(ribs) - 1)
            spots = [top]
            for k in (1, 2):
                (a0, r0), (a1, r1) = polar[upper, k], polar[lower, k]
                turn = (a1 - a0 + 180.0) % 360.0 - 180.0
                a, long = np.radians(a0 + u * turn), (1 - u) * r0 + u * r1
                spots.append(top + np.stack([np.cos(a), np.sin(a)], 1) * long[:, None])
            tip = pivot[second] + rib_end(bones, second)
            for bone, p, q, rest in ((first, spots[0], spots[1], pivot[second] - pivot[first]), (second, spots[1], spots[2], tip - pivot[second])):
                d = q - p
                size = np.maximum(np.hypot(d[:, 0], d[:, 1]) / np.hypot(*rest), 0.05)
                lay(clip, bone, p, np.degrees(np.arctan2(d[:, 1], d[:, 0]) - np.arctan2(rest[1], rest[0])), np.stack([size, size], 1), pose)
                t[f"{bone}.via"] = np.where(wide, 0.0, 1.0)
    return made


def rib_end(bones, name):
    b = next(b for b in bones if b[0] == name)
    return np.array([b[3][0] - b[2][0], b[2][1] - b[3][1]], float)


def low_knees(made, bones, feet, room=4.0):
    """Per chi scrive i gesti: dove un ginocchio finisce sotto l'anca e la caviglia (la zampa sembra mozza)."""
    for title, clip in made.items():
        pose = stood(bones, clip["tracks"])
        for foot in feet:
            hip, knee, goal, _, _ = leg_pose(bones, clip, foot, pose=pose)
            under = np.minimum(hip[:, 1] + 10.0, goal[:, 1]) - knee[:, 1]
            if under.max() > room:
                k = int(under.argmax())
                print(f"  ginocchio basso: {title} {foot} {under[k]:.0f} px a {k / 60:.2f}, per {int((under > room).sum())} fotogrammi")


# --- Disegno ---

def foot_foam(part, x0, x1, y, r, ink, line, seed=3, spikes=((-0.02, 150, 1.5), (0.16, 112, 1.2), (0.5, 90, 0.8), (0.86, 66, 1.3), (1.02, 28, 1.6))):
    """La schiuma ai piedi di un'onda: palle di spuma una accanto all'altra, di grandezze diverse, e qualche lingua che schizza; niente base dritta.
    spikes = (dove, verso cosa in gradi, quanto lunga)."""
    ball = lambda a, b, c: [(a + c * np.cos(q), b + c * np.sin(q)) for q in np.linspace(0, TAU, 28)]
    dice = np.random.RandomState(seed)
    n = max(int((x1 - x0) / (1.05 * r)), 4)
    balls = [(x0 + (x1 - x0) * (k + 0.5) / n + dice.uniform(-0.2, 0.2) * r, y - r * (0.75 + 0.55 * np.sin(np.pi * (k + 0.5) / n) * dice.uniform(0.4, 1.0)), r * dice.uniform(0.72, 1.12)) for k in range(n)]
    tongues = []
    for u, way, long in spikes:
        q = np.radians(way)
        root = np.array([x0 + (x1 - x0) * u, y - 0.8 * r])
        d, side = np.array([np.cos(q), -np.sin(q)]), np.array([np.sin(q), np.cos(q)])
        tip = root + d * 2.0 * r * long
        tongues.append(([tuple(root + side * 0.6 * r), tuple(root + d * r * long + side * 0.32 * r), tuple(tip), tuple(root + d * r * long - side * 0.32 * r), tuple(root - side * 0.6 * r)], tip + d * 0.55 * r))
    for more, color in ((line, ink), (0.0, FOAM)):
        for shape, dot in tongues:
            part.fill(shape, color)
            if more:
                part.stroke(shape, 2 * more, color)
            part.fill(ball(*dot, 0.24 * r + more), color)
        for a, b, c in balls:
            part.fill(ball(a, b, c + more), color)
    for a, b, c in balls:
        part.fill(ball(a + 0.1 * c, b + 0.34 * c, 0.6 * c), (178, 228, 244))
        part.fill(ball(a - 0.12 * c, b - 0.08 * c, 0.62 * c), FOAM)
    return part


def billow(part, x, y, wide, tall, ink=NIGHT, line=2.2):
    """L'ONDA: una sola, con la cresta che si arriccia verso sinistra e i piedi nella schiuma. x, y = l'angolo in basso a sinistra."""
    at = lambda pts: [(x + u * wide, y - tall + v * tall) for u, v in pts]
    body = smooth_shape(at([(1.02, 0.95), (0.95, 0.72), (0.84, 0.44), (0.66, 0.18), (0.44, 0.03), (0.22, 0.03), (0.06, 0.15), (0.0, 0.34), (0.05, 0.47), (0.13, 0.37), (0.24, 0.31), (0.34, 0.38), (0.38, 0.54), (0.33, 0.74), (0.2, 0.87), (0.02, 0.95), (0.5, 0.97)]))
    part.fill(body, ink)
    part.stroke(body + body[:2], 2 * line, ink)
    part.fill(body, BLUE)
    part.fill(smooth_shape(at([(0.97, 0.94), (0.9, 0.7), (0.78, 0.44), (0.62, 0.24), (0.56, 0.42), (0.6, 0.66), (0.54, 0.86), (0.4, 0.94)])), DEEP)
    part.fill(smooth_shape(at([(0.3, 0.3), (0.42, 0.36), (0.46, 0.54), (0.41, 0.76), (0.26, 0.92), (0.36, 0.93), (0.52, 0.78), (0.56, 0.52), (0.48, 0.28), (0.36, 0.2)])), SKY)
    for shift in (0.0, 0.1, 0.19):                                 # i fili d'acqua che salgono lungo la schiena
        pts = [(0.62 + shift, 0.86 - 0.05 * shift), (0.7 + shift * 0.9, 0.66), (0.66 + shift * 0.8, 0.46), (0.58 + shift * 0.6, 0.3 + shift * 0.4)]
        part.stroke(smooth_shape(at(pts + pts[::-1][1:-1]))[:30], 1.6, BLUE if shift else SKY)
    part.fill(smooth_shape(at([(0.62, 0.17), (0.44, 0.03), (0.22, 0.03), (0.06, 0.15), (0.0, 0.34), (0.05, 0.47), (0.12, 0.33), (0.15, 0.24), (0.24, 0.23), (0.28, 0.14), (0.38, 0.17), (0.46, 0.11)])), FOAM)
    for u, v, r in ((0.07, 0.6, 0.028), (0.15, 0.52, 0.02)):
        part.fill([(x + u * wide + r * tall * np.cos(q), y - tall + v * tall + r * tall * np.sin(q)) for q in np.linspace(0, TAU, 14)], FOAM)
    return foot_foam(part, x + 0.0 * wide, x + 1.04 * wide, y, 0.075 * tall, ink, line)


def cascade(part, x, y, tall, ink=NIGHT, line=2.4):
    """La lama d'acqua che si abbatte: parte sottile da destra in alto, si inarca e casca a sinistra, larga, nella schiuma. x, y = dove batte a terra."""
    k = tall / 110.0
    at = lambda pts: [(x + u * k, y - v * k) for u, v in pts]
    outer = at([(92, 58), (84, 88), (60, 107), (26, 108), (-6, 92), (-27, 60), (-35, 28), (-37, 6)])
    inner = at([(27, 6), (20, 30), (21, 52), (32, 70), (52, 80), (74, 76), (92, 58)])
    curved = lambda pts: smooth_line(pts)
    body = curved(outer) + curved(inner)
    # Le lingue che si staccano dal filo della lama, nel verso in cui cade.
    tongues = [at(t) for t in ([(-4, 93), (-24, 80), (-38, 58), (-30, 62), (-20, 66)], [(-24, 66), (-42, 48), (-52, 24), (-42, 32), (-32, 36)], [(28, 108), (2, 106), (-22, 92), (-10, 90), (8, 90)], [(22, 44), (13, 30), (10, 12), (18, 20), (26, 22)])]
    part.fill(body, ink)
    part.stroke(body + body[:2], 2 * line, ink)
    for t in tongues:
        part.fill(t, ink)
        part.stroke(t + t[:2], 2 * line, ink)
    for k_, t in enumerate(tongues):
        part.fill(t, BLUE if k_ == 3 else FOAM)
    part.fill(body, BLUE)
    a, b = np.array(curved(outer)), np.array(curved(inner))[::-1]
    even = np.linspace(0, 1, 60)
    a, b = (np.stack([np.interp(even, np.linspace(0, 1, len(p)), p[:, i]) for i in (0, 1)], 1) for p in (a, b))
    lane = lambda u: a * (1 - u) + b * u
    band = lambda u0, u1, i, j: [tuple(p) for p in lane(u0)[i:j]] + [tuple(p) for p in lane(u1)[i:j][::-1]]
    part.fill(band(0.7, 1.0, 4, 60), DEEP)
    part.fill(band(0.3, 0.52, 6, 60), SKY)
    part.fill(band(0.0, 0.2, 10, 40), FOAM)
    for u, i, j, w, color in ((0.27, 34, 58, 2.2, FOAM), (0.4, 12, 34, 1.8, FOAM), (0.46, 42, 58, 1.6, FOAM), (0.6, 16, 46, 1.8, SKY), (0.78, 24, 56, 1.8, BLUE), (0.88, 10, 30, 1.6, BLUE), (0.1, 42, 56, 1.8, SKY)):
        part.stroke([tuple(p) for p in lane(u)[i:j]], w * k, color)
    return foot_foam(part, x - 50 * k, x + 38 * k, y + 1, 9.5 * k, ink, line, seed=5, spikes=((-0.04, 158, 1.7), (0.1, 128, 2.0), (0.9, 52, 1.9), (1.04, 22, 1.6)))


def smooth_line(points, count=10):
    from rig_core import curve as bent
    return bent(points, count)


def splash(part, x, y, wide, tall, ink=NIGHT, line=2.2, tips=((-78, 0.6), (-60, 0.84), (-38, 0.9), (-22, 0.84), (-4, 1.0), (17, 0.9), (31, 0.97), (52, 0.8), (74, 0.66))):
    """Un ventaglio d'acqua che si apre da un punto: una lamina sola, orlo a festoni bassi, in cima a ogni punta una goccia ancora attaccata.
    x, y = il punto da cui esce."""
    spot = lambda way, r: (x + wide * r * np.sin(np.radians(way)), y - tall * r * np.cos(np.radians(way)))
    ball = lambda p, r: [(p[0] + r * np.cos(q), p[1] + r * np.sin(q)) for q in np.linspace(0, TAU, 24)]
    rim = []
    for k, (way, r) in enumerate(tips):
        if k:
            before, old = tips[k - 1]
            rim.append(spot(0.5 * (before + way), 0.83 * 0.5 * (r + old)))
        rim += [spot(way - 3.4, r * 0.86), spot(way, r * 0.95), spot(way + 3.4, r * 0.86)]
    body = smooth_shape([spot(-86, 0.2)] + rim + [spot(86, 0.2), (x, y + 0.07 * tall)], 6)
    dots = [(spot(way, r), (0.036 if k % 2 else 0.027) * tall) for k, (way, r) in enumerate(tips)]
    part.fill(body, ink)
    part.stroke(body + body[:2], 2 * line, ink)
    for p, r in dots:
        part.fill(ball(p, r + line), ink)
    part.fill(body, BLUE)
    for p, r in dots:
        part.fill(ball(p, r), SKY)
        part.fill(ball((p[0] - 0.3 * r, p[1] - 0.3 * r), 0.4 * r), FOAM)
    part.fill(smooth_shape([(x + 0.72 * (a - x), y + 0.72 * (b - y)) for a, b in body[::6]], 5), DEEP)
    for k, (way, r) in enumerate(tips):                             # le pieghe della lamina, dal punto verso ogni punta
        part.fill([spot(way - 5.5, 0.16), spot(way - 2.6, 0.5 * r), spot(way, 0.88 * r), spot(way + 2.6, 0.5 * r), spot(way + 5.5, 0.16)], SKY)
        if k % 2:
            part.fill([spot(way - 1.6, 0.3), spot(way, 0.8 * r), spot(way + 1.6, 0.3)], FOAM)
    part.fill(smooth_shape([spot(w, r) for w, r in ((-84, 0.2), (-50, 0.3), (-20, 0.24), (10, 0.31), (48, 0.25), (84, 0.2))] + [(x, y + 0.04 * tall)]), FOAM)
    return part


def fan(part, top, ends, skin, low, deep, foam, line=2.2, sag=0.8, seed=2):
    """Una membrana d'acqua gia' aperta: top = da dove partono le stecche, ends = le loro punte. L'orlo libero fa un festone concavo fra una punta e
    l'altra; le onde bianche corrono in tondo come nel telo dietro. deep = il colore vicino all'attacco."""
    top = np.array(top, float)
    ends = [np.array(e, float) for e in ends]

    def edge(share):
        pts = []
        for a, b in zip(ends, ends[1:]):
            mid = top + (0.5 * (a + b) - top) * (2 * sag - 1.0) * 1.0
            for u in np.linspace(0, 1, 14, endpoint=False):
                pts.append((1 - u) ** 2 * a + 2 * u * (1 - u) * (mid + 0.5 * (0.5 * (a + b) - mid)) + u * u * b)
        pts.append(ends[-1])
        return [tuple(top + (p - top) * share) for p in pts]
    whole = [tuple(top)] + edge(1.0)
    part.fill(whole, low)
    part.stroke(whole + whole[:2], 2 * line, low)
    part.fill([tuple(top)] + edge(0.985), skin)
    part.fill([tuple(top)] + edge(0.32), deep)
    dice = np.random.RandomState(seed)
    for k, share in enumerate((0.3, 0.42, 0.53, 0.62, 0.7, 0.78, 0.86, 0.93)):
        pts = edge(share)
        i = dice.randint(0, 6)
        while i < len(pts) - 4:
            long = dice.randint(4, 11)
            piece = pts[i:i + long]
            if len(piece) > 3:
                slip = np.linspace(0, 1, len(piece))[:, None] * (top - np.array(piece[0])) * dice.uniform(-0.07, 0.07)
                part.stroke([tuple(p) for p in np.array(piece) + slip], dice.choice([1.2, 1.8, 2.6]), foam if dice.rand() < 0.6 else tuple(int(0.5 * (f + v)) for f, v in zip(foam, skin)))
            i += long + dice.randint(3, 9)
    for e in ends[1:-1]:                                            # le pieghe lungo le stecche di mezzo
        part.stroke([tuple(top + (e - top) * u) for u in np.linspace(0.15, 0.97, 8)], 1.4, tuple(int(0.55 * v + 0.45 * d) for v, d in zip(skin, low)))
    return part


def hoop(part, x, y, r, thick=4.0, ink=NIGHT):
    """Un cerchio d'acqua, piu' grosso da una parte."""
    ring = [(x + r * np.cos(a), y + r * np.sin(a)) for a in np.linspace(0, TAU, 48)]
    part.stroke(ring, thick + 3.6, ink)
    part.stroke(ring, thick, BLUE)
    part.stroke(ring[22:40], thick * 0.55, FOAM)
    part.stroke(ring[2:14], thick * 0.5, SKY)
    return part


def blocky(paint, side):
    """Un disegno a quadretti: paint(x, y) -> (colori 0-1, dove c'e')."""
    n = SIDE // side
    at = (np.arange(n) + 0.5) * side / RES
    x, y = np.meshgrid(at, at)
    rgb, on = paint(x, y)
    out = np.zeros((n, n, 4), np.float32)
    out[..., :3], out[..., 3] = rgb, on
    whole = np.zeros((SIDE, SIDE, 4), np.float32)
    whole[:n * side, :n * side] = np.repeat(np.repeat(out, side, 0), side, 1)
    return whole


def eyelid(src, cx, cy, rx, ry, ink=(10, 8, 26), line=0.16, side=5, thick=1.8, skin=None):
    """La palpebra: tonda, della pelle che c'e' attorno all'occhio (piu' chiara in alto da una parte, piu' scura sotto), e una riga sola quasi
    dritta. line = quanto sotto il mezzo; skin = il colore, se attorno c'e' poca pelle."""
    x, y = grid()
    if skin is None:
        near = ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2
        rgb = src[..., :3] * 255
        good = (near > 1.1) & (near < 2.4) & (src[..., 3] > 0.5) & (rgb.max(-1) > 110) & (rgb[..., 2] > rgb[..., 0] + 25)
        skin = np.median(rgb[good], 0)
    skin = np.array(skin, float)

    def paint(x, y):
        u, v = (x - cx) / rx, (y - cy) / ry
        rgb = np.ones(x.shape + (3,)) * skin
        rgb[v > 0.42 - 0.15 * u] = skin * 0.84
        rgb[(u + 0.25) ** 2 + ((v + 0.52) / 0.6) ** 2 < 0.22] = np.minimum(skin * 1.12 + 6, 255)
        rgb[(np.abs(y - cy - line * ry) < thick * 0.5 + 0.3) & (np.abs(u) < 0.78)] = ink
        return rgb / 255.0, u ** 2 + v ** 2 <= 1.0
    return blocky(paint, side)


def drop(part, x, y, r, ink=NIGHT, line=2.6):
    """Una palla d'acqua: orlo scuro, luce in alto, il fondo piu' cupo, due riflessi."""
    ring = lambda a, b, c, d=None: [(a + c * np.cos(q), b + (d or c) * np.sin(q)) for q in np.linspace(0, TAU, 48)]
    part.fill(ring(x, y, r), ink)
    part.fill(ring(x, y, r - line), DEEP)
    part.fill(ring(x - 0.05 * r, y - 0.12 * r, 0.82 * r - 0.4 * line), BLUE)
    part.fill(ring(x - 0.12 * r, y - 0.3 * r, 0.56 * r, 0.42 * r), SKY)
    part.fill(ring(x - 0.36 * r, y - 0.42 * r, 0.22 * r, 0.16 * r), FOAM)
    part.fill(ring(x + 0.42 * r, y + 0.36 * r, 0.1 * r), SKY)
    return part


TONGUES = ((-68, 0.62, 0.15), (-44, 0.86, 0.17), (-20, 0.8, 0.15), (4, 1.0, 0.19), (27, 0.74, 0.15), (49, 0.9, 0.17), (71, 0.58, 0.14))


def crown(part, x, y, wide, tall, ink=NIGHT, line=2.2, tongues=TONGUES):
    """Uno schizzo: lingue d'acqua che si aprono a ventaglio da una pozza, con la punta a goccia; una forma sola. x, y = il mezzo della base."""
    ring = lambda a, b, c, d: [(a + c * np.cos(q), b + d * np.sin(q)) for q in np.linspace(0, TAU, 32)]

    def shape(more, color, share=1.0):
        part.fill(ring(x, y - 0.07 * tall, 0.72 * wide * share + more, 0.13 * tall * share + more), color)
        for way, long, thick in tongues:
            a = np.radians(way)
            tip = np.array([x + wide * long * np.sin(a) * 1.02, y - tall * long * (0.35 + 0.65 * np.cos(a))])
            root = np.array([x + 0.42 * wide * np.sin(a), y - 0.06 * tall])
            bend = np.array([root[0] + 0.25 * (tip[0] - root[0]), root[1] + 0.62 * (tip[1] - root[1])])
            r = thick * tall * share
            left, right = [], []
            for u in np.linspace(0, 1, 14):
                p = (1 - u) ** 2 * root + 2 * u * (1 - u) * bend + u * u * tip
                d = 2 * (1 - u) * (bend - root) + 2 * u * (tip - bend)
                d = d / max(np.hypot(*d), 1e-6)
                w = r * (1.0 - 0.62 * np.sin(np.pi * min(u * 0.72 + 0.12, 1.0)) ** 1.0) + more
                left.append(tuple(p + w * np.array([d[1], -d[0]])))
                right.append(tuple(p - w * np.array([d[1], -d[0]])))
            part.fill(left + right[::-1], color)
            part.fill(ring(tip[0], tip[1], 0.62 * r + more, 0.7 * r + more), color)
    shape(line, ink)
    shape(0.0, BLUE)
    shape(-0.8, SKY, 0.62)
    part.fill(ring(x, y - 0.08 * tall, 0.36 * wide, 0.06 * tall), FOAM)
    return part
