"""I gesti di Folgoverme, la colonna: enorme e lento a partire, si muove dal basso verso l'alto un anello dopo l'altro, e quando la
colonna viene giu' trema la terra. Non salta: si accorcia, si allunga, si abbatte. I nove raggi attorno alla bocca dicono come sta:
si chiudono a bocciolo, si spalancano, si drizzano prima della scarica, cadono molli. La luce gli corre lungo la schiena dalla
coda alla bocca, e gli unghioni di pietra lo tengono piantato.

Qui c'e' anche come sta in piedi: chi scrive un gesto dice come si piega, e a posarlo per terra ci pensa act."""

import zlib

import numpy as np

from rig_core import Weights
from rig_four import CHANNELS, TAU, curve
from rig_moods import FLINCH, JOY, TRIUMPH
from rig_moves import RATE, paw

FLOOR = 256.0
LOW = 246.5         # dove poggia la pancia (gli unghioni davanti, piu' vicini a chi guarda, stanno piu' in basso)
WHEN = {"testata": (1.2, (0.34, 0.46, 0.76, 1.06)), "piomba": (1.4, (0.3, 0.68, 0.88, 1.18)), "sparge": (1.2, (0.24, 0.34, 0.5, 0.95)), "posa": (1.2, (0.24, 0.34, 0.5, 0.95)),
        "chiama": (1.35, (0.28, 0.86, 1.1)), "sboccia": (1.5, (0.2, 0.55)), "colpito": (0.72, None), "schiva": (0.58, (0.13, 0.36)), "balza": (0.72, (0.42,)), "cade": (1.0, (0.35,)), "si_rialza": (1.15, ()),
        "esulta": (JOY, None), "trionfa": (TRIUMPH, None), "sussulta": (FLINCH, None)}
ROLES = {"stand": "fermo", "go": "striscia", "run": "scivola", "hit": "testata", "leap": "piomba", "cast": "sparge", "place": "posa", "call": "chiama", "help": "sboccia", "hurt": "colpito",
         "dodge": "schiva", "hop": "balza", "fall": "cade", "rise": "si_rialza", "tired": "stanco", "scared": "teme", "ready": "pronto", "joy": "esulta", "triumph": "trionfa", "flinch": "sussulta", "gallop": "balzella"}
COLUMN = ["c1", "c2", "c3", "c4", "c5", "c6"]
TAIL = ["t1", "t2", "t3", "t4", "t5"]
NECK = (0.12, 0.17, 0.18, 0.18, 0.18, 0.17)     # come si divide una piega della colonna
sin = lambda p, times=1, shift=0.0: np.sin(TAU * (p * times - shift))


def along(w, spine, torso):
    """Il corpo e' una fila di pezzi: ogni punto segue i due piu' vicini lungo la spina, sfumando piano, e la piega viene tonda."""
    p, line = np.stack([w.x, w.y], 1), np.array(spine, float)
    ways, at, run = [], [], 0.0
    ends = [0.0]
    for a, b in zip(line[:-1], line[1:]):
        long = np.hypot(*(b - a))
        t = np.clip((p - a) @ (b - a) / long ** 2, 0, 1)
        ways.append(1.0 / (np.hypot(*(p - a - t[:, None] * (b - a)).T) + 3.0) ** 5)
        at.append(run + t * long)
        run += long
        ends.append(run)
    ways, at = np.array(ways), np.array(at)
    s = (ways * at).sum(0) / ways.sum(0)
    middle = (np.array(ends[:-1]) + ends[1:]) / 2
    s = np.clip(s, middle[0], middle[-1])
    k = np.clip(np.searchsorted(middle, s, side="right") - 1, 0, len(middle) - 2)
    f = (s - middle[k]) / (middle[k + 1] - middle[k])
    f = 0.6 * f + 0.4 * f * f * (3 - 2 * f)
    for i, bone in enumerate(torso):
        w.add(bone, np.where(k == i, 1 - f, 0.0) + np.where(k + 1 == i, f, 0.0))


def later(values, seconds, s, loop):
    """La stessa curva, un attimo dopo; se non gira in tondo gli ultimi istanti arrivano insieme."""
    at = np.arange(len(values)) / RATE
    if loop:
        return np.interp((at - seconds) % s, at, values)
    out = np.interp(np.maximum(at - seconds, 0.0), at, values)
    k = np.clip((at - (s - 0.12)) / 0.12, 0, 1)
    return out * (1 - k) + values * k


def soft(values, loop, room=2):
    pad = np.concatenate([values[-1 - room:-1], values, values[1:1 + room]]) if loop else np.pad(values, room, mode="edge")
    return np.convolve(pad, np.ones(2 * room + 1) / (2 * room + 1), "valid")


def turn(x, y, degrees):
    a = np.radians(degrees)
    return x * np.cos(a) - y * np.sin(a), x * np.sin(a) + y * np.cos(a)


def wrap(degrees):
    return (np.asarray(degrees) + 180.0) % 360.0 - 180.0


class Tower:
    """Le misure prese dalla ricetta. I conti sono in pixel, x a destra e y in su, da terra."""

    def __init__(self, r):
        self.names = [b[0] for b in r.BONES]
        self.up = {b[0]: b[1] for b in r.BONES}
        flip = lambda p: np.array([p[0], FLOOR - p[1]], float)
        self.at, self.end = ({b[0]: flip(b[k]) for b in r.BONES} for k in (2, 3))
        self.torso, self.claws, self.teeth, self.bolts = r.TORSO, list(r.CLAWS), list(r.TEETH), list(r.BOLTS)
        self.sparks, self.shows, self.between = list(r.SPARKS), list(r.MORE), r.BETWEEN
        self.rays = {n: [f"{n}{'abcd'[k]}" for k in range(len(line) - 1)] for n, line in r.RAYS.items()}
        self.mouth, self.middle = flip(r.MOUTH), flip(r.DISC[:2])
        # L'orlo del corpo, per sapere dove poggia: i punti a mezza larghezza da una parte e dall'altra della spina.
        half = {"t5": 17, "t4": 24, "t3": 25, "t2": 27, "t1": 27, "body": 30, "c1": 36, "c2": 36, "c3": 35, "c4": 33, "c5": 31, "c6": 29}
        edge = []
        for name in self.torso:
            a, b = self.at[name], self.end[name]
            side = np.array([-(b - a)[1], (b - a)[0]]) / np.hypot(*(b - a)) * half[name]
            edge += [a + (b - a) * f + side * k for f in (0.0, 0.5, 1.0) for k in (-1, 1)]
        edge += [flip(p) for p in ((95, 238), (110, 245), (130, 246.5), (160, 243), (250, 222), (246, 232), (90, 200), (88, 170))]
        self.edge = np.array([p for p in edge if p[1] >= FLOOR - LOW - 0.1])
        self.load = self.loads(r, self.edge)
        self.ball = np.array([self.middle + 29.0 * np.array([np.cos(a), np.sin(a)]) for a in np.linspace(0, TAU, 24, endpoint=False)])
        self.after, self.last, self.tips = {"si_rialza": "cade"}, {}, {}
        self.held = {n: self.loads(r, self.at[n][None]) for n in self.claws + self.bolts}

    def loads(self, r, points):
        w = Weights(r.BONES, np.stack([points[:, 0], FLOOR - points[:, 1]], 1))
        along(w, r.SPINE, r.TORSO)
        full = w.done()
        return {bone: full[:, self.names.index(bone)] for bone in self.torso}

    def stand(self, t, n):
        """Dove sta e come e' girato ogni osso del corpo, la testa compresa (gli stessi conti di RigBody)."""
        get = lambda bone, what: np.asarray(t.get(f"{bone}.{what}", 0.0)) * np.ones(n)
        self.now, self.spin, self.size = {}, {}, {}
        for bone in self.names:
            if bone in self.torso or bone == "head":
                self.lay(bone, get)

    def lay(self, bone, get):
        up, moved = self.up[bone], np.stack([-get(bone, "x"), get(bone, "y")])
        self.size[bone] = np.stack([1 - 0.4 * get(bone, "lungo") + get(bone, "largo"), 1 + get(bone, "lungo")])
        if up is None:
            self.now[bone], self.spin[bone] = self.at[bone][:, None] + moved, get(bone, "giro")
        else:
            far = (self.at[bone] - self.at[up])[:, None] * self.size[up]
            self.now[bone] = self.now[up] + np.stack(turn(far[0], far[1], self.spin[up])) + moved
            self.spin[bone] = self.spin[up] + get(bone, "giro")

    def carried(self, points, load):
        """Dove finiscono dei punti del corpo: (x, y) per istante e punto, e di quanto girano."""
        gone, spun = 0.0, 0.0
        for bone, share in load.items():
            if share.any():
                r = (points - self.at[bone]).T[:, None] * self.size[bone][:, :, None]
                x, y = turn(r[0], r[1], self.spin[bone][:, None])
                gone = gone + share * (np.stack([x, y]) + self.now[bone][:, :, None])
                spun = spun + share * self.spin[bone][:, None]
        return gone, spun


def seed(*words):
    return np.random.default_rng(zlib.crc32(" ".join(str(w) for w in words).encode()))


def act(w, title, s, beats=None, loop=False, steps=None, **how):
    """Il corpo: x = avanti, y = per aria, tilt = tutto intero; neck = la colonna si piega (gradi in tutto, + = in avanti e in giu'),
    lag = di quanto ogni anello arriva dopo quello sotto (sotto zero: comincia la cima); tall = la colonna si allunga, tail = la coda
    in su, long = la coda si allunga, squash = tutto schiacciato; head = la testa (+ = la bocca in giu').
    La bocca: bite = 1 stretta coi denti al centro, -1 spalancata; flash = il lampo in gola; dead = la gola spenta.
    I raggi: shut = arrotolati sulla bocca, fan = dritti e larghi, droop = molli, fling = buttati da una parte (gradi, + = in giu' se
    guardano avanti), alive = quanto ondeggiano, shake = quanto tremano.
    La luce: light = quanto sono accese le saette, waves = [(quando parte dalla coda, passo, quanto, quanto e' larga)], swell = quanto
    la scarica gonfia gli anelli; sparks = [(da, a)] i momenti in cui le scariche fra i raggi crepitano, calm = quante ce n'e' altrimenti.
    Gli unghioni: grip = 1 piantati, 0 portati dal corpo; f1_x, f1_y, f1_giro... Ogni altro nome e' un osso, come in rig_four."""
    c = lambda name, base=0.0: curve(s, how.pop(name, base), loop)
    n = len(c("_"))
    at, u = np.arange(n) / RATE, np.linspace(0, 1, n)
    t = {}

    def add(key, values):
        t[key] = t.get(key, 0.0) + np.asarray(values, float) * np.ones(n)
    air = c("y")
    add("body.x", c("x")), add("body.giro", c("tilt")), add("body.y", np.zeros(n))
    neck, tall, tail, long, squash, lag = c("neck"), c("tall"), c("tail"), c("long"), c("squash"), how.pop("lag", 0.03)
    for k, bone in enumerate(COLUMN):
        after = lag * k if lag >= 0 else -lag * (5 - k)
        add(f"{bone}.giro", NECK[k] * later(neck, after, s, loop))
        add(f"{bone}.lungo", later(tall, after * 0.7, s, loop) - 0.6 * squash), add(f"{bone}.largo", 0.35 * squash)
    for k, bone in enumerate(TAIL):
        add(f"{bone}.giro", 0.2 * later(tail, 0.03 * k, s, loop))
        add(f"{bone}.largo", later(long, 0.02 * k, s, loop) * 0.84), add(f"{bone}.lungo", -0.4 * later(long, 0.02 * k, s, loop) - squash)
    add("body.lungo", -squash), add("body.largo", 0.1 * squash)
    add("head.giro", c("head"))

    # La luce lungo la schiena, e gli anelli che si gonfiano mentre passa.
    if isinstance(how.get("light"), str):       # se non e' detto altro comincia e finisce accesa
        words = how["light"].split()
        how["light"] = " ".join(([] if words[0].startswith("0:") else ["0:1"]) + words + ([f"{s}:1"] if float(words[-1].split(":")[0]) < s else []))
    level, swell, luck = c("light", 1.0), how.pop("swell", 0.07), seed(title, "luce")
    glow = {}
    for k, bolt in enumerate(w.bolts):
        times = max(round(s * luck.uniform(1.3, 2.6)), 1) if loop else s * luck.uniform(1.3, 2.6)
        glow[bolt] = level * (1 + 0.07 * sin(u, times, luck.uniform()) + 0.04 * sin(u, times * 3 if loop else times * 2.7, luck.uniform()))
    rings = list(reversed(TAIL)) + ["body"] + COLUMN
    for start, pace, much, *wide in how.pop("waves", ()):
        wide = wide[0] if wide else 0.05
        for k, (bolt, bone) in enumerate(zip(w.bolts, rings)):
            far = at - start - (pace * k if pace > 0 else -pace * (11 - k))
            far = (far + s / 2) % s - s / 2 if loop else far
            bump = np.exp(-(far / wide) ** 2)
            glow[bolt] = glow[bolt] + much * bump
            add(f"{bone}.{'lungo' if bone in TAIL else 'largo'}", swell * min(abs(much) * 2, 1.0) * bump)
    for name in list(how):
        bone, _, channel = name.rpartition("_")
        key = f"{bone}.{channel}" if channel in CHANNELS + ("via",) and bone in w.names else f"{name}.giro"
        if key.split(".")[0] in w.torso + ["head"]:
            add(key, c(name))

    # Per terra: il punto piu' basso del corpo o della testa tocca, piu' quanto sta per aria.
    w.stand(t, n)
    body, _ = w.carried(w.edge, w.load)
    size = 1.0 + c("head_size")
    ball = (w.ball - w.at["head"]).T[:, None]
    bx, by = turn(ball[0], ball[1], w.spin["head"][:, None])
    low = np.minimum(body[1].min(1), (by + w.now["head"][1][:, None]).min(1))
    rise = FLOOR - LOW - low
    if not steps:
        smooth = soft(rise, loop)
        rise = np.maximum(smooth, rise - 1.5)
    add("body.y", rise + air)
    w.stand(t, n)

    # Gli unghioni: piantati, o portati via dal pezzo di corpo che hanno accanto.
    grip = np.clip(c("grip", 1.0) - (0 if steps else np.clip(air / 7.0, 0, 1)), 0, 1)
    for k, claw in enumerate(w.claws):
        own = {what: c(f"{claw}_{what}") for what in ("x", "y", "giro")}
        hold = np.clip(grip + c(f"{claw}_grip"), 0, 1)
        gone, spun = w.carried(w.at[claw][None], w.held[claw])
        dx, dy = w.at[claw][0] - gone[0][:, 0], gone[1][:, 0] - w.at[claw][1]
        x, y, g = (1 - hold) * dx, (1 - hold) * dy, (1 - hold) * spun[:, 0]
        if steps:
            x, y, g = x + own["x"] + steps[claw]["x"], y + own["y"] + steps[claw]["y"], g + own["giro"] + steps[claw]["giro"]
        else:       # piantati si', ma se il corpo scivola o si alza lo seguono: se no restano staccati e si montano addosso
            room = 7.0 if loop else 1.5
            x, y = np.clip(x, dx - room, dx + room), np.maximum(y, dy - room)
            x, y, g = x + own["x"], y + own["y"], g + own["giro"]
            if claw == "f0":        # quello lontano spunta appena da dietro
                x, y = np.minimum(x, dx + 1.5), np.maximum(y, dy - 1.5)
        wide = 17.0 if claw in ("f0", "f1") else 12.0
        add(f"{claw}.x", x), add(f"{claw}.y", np.maximum(y, np.minimum(wide * np.abs(np.sin(np.radians(g))) * 0.7, 9.0) * (np.abs(y) > 0.01))), add(f"{claw}.giro", g)

    # La bocca: la gola si stringe, e i denti vanno verso il suo centro.
    bite, spin = c("bite"), w.spin["head"]
    hole = 1 - 0.66 * np.clip(bite, 0, 1.2) + 0.16 * np.clip(-bite, 0, 1.5) + c("gulp")
    for name in ("gola", "show_buio"):
        add(f"{name}.lungo", hole - 1 if name == "gola" else (c("dead") > 0.5) * 1.0)
        if name == "gola":
            add(f"{name}.largo", 1.4 * (hole - 1))
    add("show_lampo.lungo", (c("flash") > 0.5) * 1.0), add("show_lampo.giro", 24.0 * np.floor(at * 20) % 51)
    much = {"d1": 9.5, "d2": 9, "d3": 9.5, "d4": 10, "d5": 10, "d6": 9, "d7": 8.5, "d8": 9, "d9": 9.5, "d10": 10, "d11": 10.5}
    for k, tooth in enumerate(w.teeth):
        way = w.mouth - w.at[tooth]
        way = way / np.hypot(*way)
        far = much[tooth] * np.clip(bite, 0, 1.2) - 3.6 * np.clip(-bite, 0, 1.5)
        dx, dy = turn(way[0] * far, way[1] * far, spin)
        add(f"{tooth}.x", -dx), add(f"{tooth}.y", dy)
        add(f"{tooth}.giro", 7.0 * np.clip(bite, -1, 1) * (-1) ** k)
    lid = np.clip(c("lid"), 0, 1)
    add("lid_near.lungo", lid), add("lid_far.lungo", np.clip(lid + c("lid_far"), 0, 1))
    how.pop("lid_near", None)

    rays(w, title, s, loop, t, add, c, u, n)

    # Le saette stanno sul loro anello, anche quando la schiena si piega.
    for bolt, value in glow.items():
        value = np.clip(value, 0.0, 1.24)
        gone, spun = w.carried(w.at[bolt][None], w.held[bolt])
        up = w.up[bolt]
        far = (w.at[bolt] - w.at[up])[:, None] * w.size[up]
        rx, ry = turn(far[0], far[1], w.spin[up])
        add(f"{bolt}.x", -(gone[0][:, 0] - w.now[up][0] - rx)), add(f"{bolt}.y", gone[1][:, 0] - w.now[up][1] - ry), add(f"{bolt}.giro", spun[:, 0] - w.spin[up])
        ring = np.sqrt(np.clip(w.size[up][0] * w.size[up][1], 0.3, 1.2))
        add(f"{bolt}.lungo", value * ring - 1), add(f"{bolt}.largo", 1.4 * (value * ring - 1)), add(f"{bolt}.via", value < 0.3)
    crackle(w, title, s, loop, add, at, how.pop("sparks", ()), how.pop("calm", 0.3))
    assert all(name.split("_")[0] in w.names for name in how), f"non so cosa sono: {[k for k in how if k.split('_')[0] not in w.names]}"
    clip = {"seconds": s, "loop": loop, "tracks": {k: v for k, v in t.items() if np.abs(v).max() > 1e-4 or k.split(".")[0] in ("body", "head")}}
    if beats is not None:
        clip["beats"] = beats
    return clip


def rays(w, title, s, loop, t, add, c, u, n):
    """I raggi: ognuno ondeggia coi suoi tempi; poi quello che dice il gesto; e quelli che toccano terra ci si stendono sopra."""
    shut, fan, droop, fling, alive, shake, grow = c("shut"), c("fan"), np.clip(c("droop"), 0, 1), c("fling"), c("alive", 1.0), c("shake"), c("ray_size")
    fade = np.ones(n) if loop else np.clip(np.minimum(u * s / 0.1, (1 - u) * s / 0.14), 0, 1)
    for k, (name, bones) in enumerate(w.rays.items()):
        luck = seed("raggi", name)
        out = np.degrees(np.arctan2(*(w.end[bones[-1]] - w.middle)[::-1]))
        if name == "r4":
            out = 25.0
        # Chiuso: la radice resta in fuori e il resto si arrotola sulla bocca, tutti dalla stessa parte, come un'anemone di mare.
        close = (58.0, 142.0, 188.0, 212.0) if name != "r4" else (24.0, 36.0)
        own = c(f"{name}_giro")
        slow = luck.uniform(0.55, 0.95)
        times = max(round(s * slow), 1) if loop else s * slow
        fast = [18, 17, 19, 21, 18, 20, 16, 19, 17][k] if not loop else round(s * [18, 17, 19, 21, 18, 20, 16, 19, 17][k])
        parent = w.up[bones[0]]
        spin, here = w.spin[parent], w.now[parent] + np.stack(turn(*((w.at[bones[0]] - w.at[parent])[:, None] * w.size[parent]), w.spin[parent]))
        # Da che parte cade, quando si affloscia: sempre la stessa, quella verso cui gia' pende.
        most = int(np.argmax(droop))
        falls = -1 if np.cos(np.radians(out + spin[most])) > 0 else 1
        size, turned, angles, longs = 1 + grow, [], [], []
        for j, bone in enumerate(bones):
            rest = w.end[bone] - w.at[bone]
            angle = np.degrees(np.arctan2(rest[1], rest[0]))
            wave = alive * fade * ((5.0, 9.0, 12.0, 13.0)[j] * sin(u, times, k * 0.29 + 0.17 * j) + (1.6, 3.0, 4.0, 4.5)[j] * sin(u, times * 2 if loop else times * 1.9, k * 0.41 + 0.2 * j))
            lean = (close[j] + wrap(out - angle)) * shut + (0.6, 1.0, 1.25, 1.4)[j] * fling * np.cos(np.radians(out - 180 if name != "r4" else 90)) \
                + (0.6, 1.0, 1.25, 1.4)[j] * c(f"{name}_curl") + own + shake * (1.5, 3.0, 4.0, 5.0)[j] * sin(u, fast, k * 0.37)
            straight = np.clip(fan, -1, 1.2) * 0.86 * wrap(out - angle)
            world = angle + spin + wave + lean + straight * (1 - np.clip(np.abs(shut), 0, 1))
            if name == "r4":        # quello della nuca si posa sulla schiena, verso la coda
                world = world + droop * wrap(spin + (2.0, -48.0)[j] - world)
            else:
                down = wrap(-90 - world)
                down = np.where(down * falls < -70, down + 360 * falls, down)
                world = world + droop * (0.45, 0.76, 0.93, 1.0)[j] * down
            # La punta arriva sempre un attimo dopo la radice.
            world = soft(later(world, 0.014 * j, s, loop), loop, (1, 2, 3, 3)[j])
            turned.append(world), angles.append(angle), longs.append(rest)
        for _ in range(2):      # due volte: si stende, si ammorbidisce, e si ristende dove e' tornata sotto
            at = here
            for j in range(len(bones)):
                turned[j] = on_ground(turned[j], at[1], np.hypot(*longs[j]) * size, 12.0 if j < len(bones) - 1 else 13.0, falls)
                if loop or not _:
                    turned[j] = soft(turned[j], loop, 1 if _ else 3)
                at = at + np.stack(turn(longs[j][0] * size, longs[j][1] * size, turned[j] - angles[j]))
        prior = spin
        w.tips[name] = (at - np.stack(turn(longs[-1][0] * size, longs[-1][1] * size, turned[-1] - angles[-1])), at)      # l'ultima giuntura e la punta
        for j, bone in enumerate(bones):
            now = turned[j] - angles[j]     # di quanto e' girato rispetto al disegno
            own = unroll(wrap(now - prior))
            if title in w.after:    # comincia proprio da com'era alla fine del gesto prima
                was = w.last[w.after[title]][bone]
                own = own + 360.0 * np.round((was - own[0]) / 360.0)
                own = own + (was - own[0]) * (1 - np.clip(np.arange(n) / RATE / 0.35, 0, 1)) ** 2 * (1 + 2 * np.clip(np.arange(n) / RATE / 0.35, 0, 1))
            w.last.setdefault(title, {})[bone] = own[-1]
            add(f"{bone}.giro", own)
            add(f"{bone}.lungo", size - 1), add(f"{bone}.largo", 1.4 * (size - 1))
            prior = now


def on_ground(world, high, long, room, falls):
    """Un pezzo di raggio la cui punta finirebbe sotto terra si stende per terra, dalla parte dove gia' andava (falls: + = a sinistra)."""
    least = np.clip((room - high) / long, -1, 0.9)
    tip = np.sin(np.radians(world))
    flat = np.degrees(np.arcsin(least))
    lean = np.cos(np.radians(world)) - 0.4 * falls
    side = np.zeros(len(lean), bool)
    side[0] = lean[0] < 0
    for k in range(1, len(lean)):       # cambia parte solo se ci pende davvero, se no sbatte avanti e indietro
        side[k] = lean[k] < (0.25 if side[k - 1] else -0.25)
    lifted = np.where(side, 180 - flat, flat)
    return np.where(tip < least, world + wrap(lifted - world), world)


def unroll(degrees):
    return np.degrees(np.unwrap(np.radians(degrees)))


def crackle(w, title, s, loop, add, at, bursts, calm):
    """Le scariche fra i raggi: si accendono e spariscono, mai tutte insieme; nei momenti di bursts crepitano fitte."""
    luck = seed(title, "scariche")
    for k, spark in enumerate(w.sparks + w.shows):
        lit, tilt, edges = np.zeros(len(at)), np.zeros(len(at)), []
        now = luck.uniform(0, 0.25)
        while now < s:
            busy = any(a <= now <= b for a, b in bursts)
            on = luck.uniform(0.05, 0.09) if busy else luck.uniform(0.07, 0.15)
            if busy or luck.uniform() < calm:
                here = np.flatnonzero((at >= now) & (at < now + on))
                if len(here):
                    lit[here] = 1
                    edges.append((here[0], here[-1] + 1))
                    tilt[max(here[0] - 2, 0):here[-1] + 3] = luck.uniform(-12, 12)
            now += on + (luck.uniform(0.03, 0.09) if busy else luck.uniform(0.12, 0.4))
        if loop:
            lit[-1] = lit[0] = 0
        # Salta fra due raggi: va dove sono loro adesso; se si sono chiusi, incrociati o sono per terra non c'e'.
        a, b = w.between[spark]
        middle = (w.tips[a][0] + w.tips[b][0]) / 2
        way, rest = w.tips[b][0] - w.tips[a][0], w.at[w.rays[b][-1]] - w.at[w.rays[a][-1]]
        long = np.hypot(*way) / np.hypot(*rest)
        turned = np.degrees(np.arctan2(way[1], way[0]) - np.arctan2(rest[1], rest[0]))
        place = middle + np.stack(turn(*(w.at[spark] - (w.at[w.rays[a][-1]] + w.at[w.rays[b][-1]]) / 2)[:, None], turned))
        good = (long > 0.62) & (long < 1.5) & (place[1] > 20) & (np.hypot(*(place - w.now["head"])) > 34)
        for a, b in edges:      # o c'e' per tutto il suo istante o non c'e'
            if not good[a:b].all():
                lit[a:b] = 0
        head = w.now["head"] + np.stack(turn(*(w.at[spark] - w.at["head"])[:, None], w.spin["head"]))
        # Da spenta va a stare dietro la testa: rimpicciolita a un punto, in aria si vedrebbe ancora un granello.
        awake = np.convolve(np.pad(lit, 2, mode="wrap" if loop else "edge"), np.ones(5), "valid") > 0
        home = turn(*(w.middle - w.at[spark])[:, None], w.spin["head"])
        add(f"{spark}.x", np.where(awake, head[0] - place[0], -home[0])), add(f"{spark}.y", np.where(awake, place[1] - head[1], home[1]))
        add(f"{spark}.giro", np.where(awake, wrap(turned - w.spin["head"]) + tilt, 0.0))
        if spark in w.shows:
            add(f"{spark}.lungo", lit)
        else:
            add(f"{spark}.via", 1 - lit)


def clips(r):
    w = Tower(r)
    made = {}

    def do(title, s=None, loop=False, **how):
        seconds, beats = WHEN.get(title, (s, None))
        made[title] = act(w, title, s or seconds, beats, loop, **how)

    def gait(title, s, starts, ground, stride, high, curl=14.0, late=0.8, **how):
        """Un passo in tondo: gli unghioni si strappano, vanno avanti e si ripiantano, ognuno al suo momento."""
        steps = {claw: paw(s, start, ground, stride, high[0] if claw[0] == "f" else high[1], curl, late) for claw, start in starts.items()}
        made[title] = act(w, title, s, None, True, steps, **how)
        made[title]["stride"] = stride / ground
    # La colonna oscilla come un albero, dal basso; ogni tanto una carica gli corre dalla coda alla bocca, e la bocca la inghiotte.
    do("fermo", 3.8, loop=True, neck=lambda p: 9 * sin(p), lag=0.09, head=[lambda p: -5 * sin(p, 1, 0.14), "1.0:0 1.12:-5 1.28:4 1.45:0 2.9:0 3.02:-6 3.18:4 3.35:0 3.8:0"], tall=lambda p: 0.018 * sin(p, 2, 0.1), tail=lambda p: 3.5 * sin(p, 2, 0.3), long=lambda p: 0.03 * sin(p, 2, 0.55),
       waves=[(0.25, 0.065, 0.42, 0.07), (2.15, 0.065, 0.45, 0.07)], swell=0.06, bite=[lambda p: 0.08 + 0.08 * sin(p, 2, 0.2), "0.95:0 1.12:-.5 1.3:.45 1.5:0 2.85:0 3.02:-.55 3.2:.5 3.4:0 3.8:0"], fan="0.95:0 1.12:.35 1.4:0 2.85:0 3.02:.4 3.35:0 3.8:0", lid="1.14:0 1.2:1 1.3:0 3.8:0", sparks=[(1.05, 1.35), (2.95, 3.25)], calm=0.45)
    # Striscia: la colonna cade in avanti e si trascina dietro il resto; un'onda gli corre lungo la coda, che si accorcia e si allunga.
    wave = lambda much, at, step=0.09: {f"t{k}_giro": (lambda p, k=k: much * (1 if k % 2 else -1) * (0.5 + 0.5 * sin(p, 1, at - step * k))) for k in range(1, 6)}
    roll = lambda much, at, step=0.09: {f"t{k}_largo": (lambda p, k=k: much * sin(p, 1, at - step * k)) for k in range(1, 6)} | {f"t{k}_lungo": (lambda p, k=k: -0.75 * much * sin(p, 1, at - step * k)) for k in range(1, 6)}
    gait("striscia", 0.95, {"f1": 0.0, "f0": 0.14, "g1": 0.84, "g2": 0.7, "g3": 0.56, "g4": 0.42}, 0.5, 19.35, (14.0, 9.0), curl=20.0, g4_x=3, f0_x=-3, neck=lambda p: 12 + 17 * sin(p, 1, 0.75), lag=0.045, head=lambda p: -12 - 13 * sin(p, 1, 0.9), tall=lambda p: 0.02 + 0.08 * sin(p, 1, 0.72), x=lambda p: 5 * sin(p, 1, 0.78), tilt=lambda p: 2.5 * sin(p, 1, 0.62),
         **roll(0.13, 0.55), **wave(7, 0.6), y=lambda p: 1.5 + 1.5 * sin(p, 1, 0.4), shut=lambda p: 0.1 + 0.14 * sin(p, 1, 0.1), fling=lambda p: -10 - 12 * sin(p, 1, 0.95), alive=0.7, bite=lambda p: 0.2 + 0.2 * sin(p, 1, 0.1), waves=[(0.1, 0.05, 0.3, 0.06)], swell=0.05, calm=0.4)
    gait("scivola", 0.52, {"f1": 0.0, "f0": 0.14, "g1": 0.84, "g2": 0.7, "g3": 0.56, "g4": 0.42}, 0.4, 20.8, (18.0, 11.0), curl=26.0, g4_x=5, g3_x=2, f0_x=-5, neck=lambda p: 40 + 16 * sin(p, 1, 0.75), lag=0.03, head=lambda p: -36 - 12 * sin(p, 1, 0.9), tall=lambda p: 0.03 + 0.1 * sin(p, 1, 0.72), x=lambda p: 6 * sin(p, 1, 0.78), tilt=lambda p: 4 * sin(p, 1, 0.62),
         **roll(0.17, 0.55), **wave(10, 0.6), y=lambda p: 2.5 + 2.5 * sin(p, 1, 0.35), shut=lambda p: -0.05 + 0.1 * sin(p, 1, 0.1), fling=lambda p: -34 - 14 * sin(p, 1, 0.95), alive=0.55, bite=lambda p: 0.1 + 0.4 * sin(p, 1, 0.2), waves=[(0.0, 0.03, 0.35, 0.05)], swell=0.05, calm=0.5)
    # In carica: la colonna bassa come un ariete, la bocca spalancata davanti, e a ogni slancio gli unghioni si strappano da terra.
    gait("balzella", 0.355, {"f1": 0.36, "f0": 0.46, "g1": 0.6, "g2": 0.7, "g3": 0.8, "g4": 0.9}, 0.22, 36.0, (26.0, 18.0), curl=34.0, g4_x=6, g3_x=3, f0_x=-9, neck=lambda p: 66 + 22 * sin(p, 1, 0.33), lag=0.025, head=lambda p: -58 - 16 * sin(p, 1, 0.48), tall=lambda p: 0.03 + 0.12 * sin(p, 1, 0.3), x=lambda p: 7 * sin(p, 1, 0.3), tilt=lambda p: -2 + 8 * sin(p, 1, 0.3),
         **roll(0.2, 0.2), **wave(14, 0.2), tail=lambda p: 8 + 16 * sin(p, 1, 0.7), y=lambda p: 5 + 5.5 * sin(p, 1, 0.1), fling=lambda p: -50 - 14 * sin(p, 1, 0.6), fan=0.25, alive=0.4, bite=lambda p: -0.45 + 0.35 * sin(p, 1, 0.3), waves=[(0.0, 0.03, 0.4, 0.05)], swell=0.05, calm=0.7)
    # Martello: la colonna va tutta indietro coi raggi raccolti, sta li' un attimo, e crolla lunga distesa a bocca spalancata; i denti
    # si chiudono sul bersaglio, lo strattona e lo morde ancora.
    do("testata", neck=".12:12 .28:-55 .33:-56 .46:106 .54:104 .62:92 .7:108 .78:100 1.06:-5", lag=0.012, head=".12:4 .3:24 .34:30 .48:-46 .54:-60 .62:-30 .7:-54 .8:-50 1.06:4", tall=".1:-.06 .3:.02 .37:-.08 .455:.14 .56:.02 .64:-.06 .7:.08 .85:0", x=".12:-4 .34:-13 .38:-12 .46:15 .62:6 .7:14 .84:9", tilt=".3:-5 .37:-6 .46:7 .62:2 .7:6 .9:0",
       tail=".14:-12 .34:24 .46:-20 .55:26 .64:4 .72:22 .9:-6", squash=".44:0 .49:.09 .58:.01 .7:.06 .84:0", bite=".12:.2 .3:.6 .36:.4 .43:-1.2 .475:1 .56:.85 .62:.5 .665:-.7 .7:1 .82:.9 1.0:.1", shut=".12:.2 .3:.75 .37:.8 .44:-.1 .47:.62 .6:.45 .66:.05 .7:.6 .84:.4 1.04:0", fan=".38:0 .44:1 .5:0", fling=".38:0 .45:-40 .52:10 .7:-16 .84:6 1.0:0",
       lid=".12:0 .2:.5 .36:.5 .42:0 .465:1 .56:.5 .66:.4 .7:1 .82:.5 .92:0", waves=[(0.06, 0.03, 0.4, 0.05), (0.47, -0.022, 0.55, 0.05)], sparks=[(0.44, 0.62), (0.69, 0.8)], light=".3:.75 .44:1.15 .9:1", f0_x=".12:0 .3:-9 .38:-9 .46:3 .9:0", f1_y=".3:0 .34:5 .4:0", f1_giro=".3:0 .35:-9 .42:0")
    # Terremoto: si schiaccia su se stesso come una molla, si strappa da terra tutto intero, dritto come un palo, e ricade a piombo:
    # gli unghioni si ripiantano, la botta gli risale anello per anello e i raggi si spalancano.
    do("piomba", tall=".22:-.3 .3:-.26 .38:.2 .55:.16 .66:.12 .72:-.34 .82:-.06 .9:-.2 1.02:.05 1.16:0", lag=0.02, y=".29:0 .46:54 .54:51 .68:0", squash=".2:.13 .3:.1 .36:-.04 .66:-.02 .71:.24 .8:.03 .89:.12 1.02:0", neck=".2:20 .3:24 .42:-14 .54:-6 .66:10 .74:30 .84:6 .92:18 1.08:-6", head=".2:12 .3:10 .42:-24 .56:-6 .67:14 .75:26 .85:4 .93:14 1.1:-6",
       tilt=".3:0 .46:-6 .6:4 .68:0", tail=".2:10 .32:-10 .46:-34 .6:6 .67:30 .74:-22 .84:20 .94:-8", long=".22:-.12 .4:.12 .6:.08 .71:-.1 .86:0", bite=".2:.9 .3:1 .36:-.9 .56:-.5 .67:-1.2 .71:1 .84:.6 1.0:.1", shut=".2:.75 .3:.9 .38:0 .64:-.05 .71:.0 1.18:0", fan=".32:0 .4:.8 .6:.6 .68:.4 .73:1.1 .86:.7 1.05:0", fling=".3:0 .4:0 .56:0 1.0:0", droop=".32:0 .4:.55 .5:.3 .62:0", shake=".68:0 .74:1.6 .95:.4 1.1:0",
       lid=".18:.6 .28:.4 .36:0 .64:0 .69:1 .82:.6 .89:1 1:0", waves=[(0.0, 0.022, 0.4, 0.06), (0.70, 0.026, 0.6, 0.06), (0.88, 0.02, 0.3, 0.05)], swell=0.12, sparks=[(0.68, 1.0)], f1_giro=".3:0 .44:26 .56:18 .67:-4 .7:0", f0_giro=".3:0 .44:-24 .56:-16 .67:4 .7:0", f1_x=".3:0 .46:-6 .67:0", f0_x=".3:0 .46:8 .67:0")
    # Scarica: la luce parte dalla coda e sale gonfiando gli anelli, i raggi si drizzano, la bocca stretta la tiene; poi la spara, e il
    # contraccolpo lo butta indietro: resta spento un attimo, coi raggi che fumano molli.
    do("sparge", waves=[(0.0, 0.0205, 0.75, 0.05), (0.07, 0.0205, 0.6, 0.05)], swell=0.16, light=".1:.7 .24:.9 .3:1.2 .335:1.35 .4:.55 .5:.25 .66:.3 .85:.9 1.0:1.1 1.1:1", neck=".1:-6 .24:-26 .3:-30 .345:16 .42:-22 .5:-26 .66:-8 .85:3 1.0:0", lag=0.016, head=".1:-2 .24:-10 .3:-6 .345:-6 .42:-26 .5:-22 .7:4 .9:0", tall=".2:-.08 .3:-.12 .345:.14 .44:.02 .6:-.05 .85:0",
       x=".28:-8 .345:9 .42:-7 .52:-9 .8:0", tail=".2:16 .3:22 .36:-20 .46:14 .6:-6", squash=".24:.05 .3:.07 .345:-.02 .42:.05 .6:0", bite=".12:.6 .24:1 .3:1.1 .335:-1.5 .46:-1.1 .56:-.6 .75:.2 .95:0", gulp=".3:0 .34:.14 .46:0", flash=".318:0 .325:1 .42:1 .425:0", fan=".1:.3 .24:1.05 .33:1.1 .4:.9 .5:.1 .7:-.1 .9:0", shut=".24:0 .3:.16 .345:-.18 .46:0", shake=".12:0 .24:1.2 .32:2 .42:1.2 .5:0", droop=".42:0 .56:.55 .7:.5 .95:0",
       fling=".33:0 .37:-34 .46:-20 .6:0", lid=".2:0 .27:.75 .32:.3 .36:1 .45:.8 .6:.3 .75:0", ray_size=".24:0 .33:.08 .42:.05 .6:0", sparks=[(0.14, 0.52)], calm=0.15)
    # Pianta: strappa da terra i due unghioni davanti, si solleva, e li ripianta fino in fondo; la luce gli scende dalla bocca nella terra,
    # e la testa si china a guardare dove l'ha messa.
    do("posa", tilt=".1:3 .25:-15 .275:-16 .345:4 .42:0 .6:2 .9:0", neck=".1:16 .24:-20 .27:-23 .355:42 .44:58 .56:62 .7:48 .9:-3 1.05:0", lag=0.014, head=".1:4 .24:16 .29:18 .36:-4 .5:-8 .62:-14 .78:-12 .96:2", tall=".24:.05 .345:-.16 .46:-.05 .55:-.12 .7:-.02 .9:0", x=".24:-6 .345:6 .6:8 .9:0", squash=".3:0 .35:.13 .44:.04 .54:.07 .7:0",
       f1_y=".08:0 .2:26 .28:34 .34:-1 .36:0", f0_y=".08:0 .2:22 .28:30 .34:0", f1_giro=".08:0 .2:30 .28:36 .34:-6 .4:0", f0_giro=".08:0 .2:-22 .28:-28 .34:6 .4:0", f1_x=".08:0 .24:12 .34:5 .7:4 .9:0", f0_x=".08:0 .24:10 .34:6 .7:5 .9:0", grip=".08:1 .14:.55 .28:.55 .34:1",
       tail=".12:-10 .26:-16 .36:26 .5:8 .66:14 .84:-6", bite=".2:-.5 .3:-.8 .35:.9 .5:.7 .56:1 .66:.5 .9:0", shut=".24:-.12 .345:.2 .44:.42 .6:.5 .76:.3 .96:0", fling=".26:14 .35:-40 .46:8 .6:0", waves=[(0.33, -0.024, 0.7, 0.05), (0.45, -0.024, 0.45, 0.05)], swell=0.1, lid=".18:0 .28:.4 .345:1 .4:.55 .6:.6 .72:0", sparks=[(0.32, 0.6)])
    # Chiama: la colonna sale piu' in alto che puo', la testa si rovescia al cielo e i raggi si aprono dritti come un sole che trema.
    do("chiama", neck=".12:26 .28:-30 .4:-36 .86:-34 1.08:8", lag=0.025, head=".12:14 .28:-36 .4:-46 .86:-43 1.08:6", tall=".12:-.2 .3:.17 .42:.15 .6:.18 .86:.16 1.02:-.06 1.18:0", tail=".12:-12 .28:30 .5:20 .7:32 .86:24 1.05:-8", x=".12:4 .3:-3 .86:-3 1.1:0", squash=".12:.1 .28:-.02 .9:0 1.04:.05 1.2:0", bite=".12:.9 .26:-1.3 .5:-1.5 .84:-1.3 1.0:.6 1.18:0", gulp=".26~.84:.05:.06:.05",
       shut=".12:.7 .24:0 1.0:0 1.06:.25 1.2:0", fan=".14:0 .28:1.1 .86:1.1 1.06:0", shake=".26:0 .34:2 .84:2.4 .96:0", ray_size=".14:0 .3:.12 .86:.12 1.05:0", lid=".1:.6 .2:0 .5:0 .58:.7 .84:.7 .9:0", waves=[(0.12, 0.022, 0.5, 0.05), (0.38, 0.022, 0.5, 0.05), (0.62, 0.022, 0.5, 0.05)], swell=0.09, light=".28:1.15 .86:1.2 1.1:1", sparks=[(0.26, 0.92)])
    # Incita: si chiude come un fiore di notte, stretto nella colonna corta; poi sboccia, tutto in una volta, e la luce fa il giro.
    do("sboccia", neck=".2:44 .34:52 .46:50 .58:-24 .72:-20 .9:-26 1.1:-14 1.34:4", lag=0.03, head=".2:-4 .34:4 .46:2 .58:-26 .72:-18 .9:-24 1.1:-14 1.34:3", tall=".2:-.26 .34:-.34 .48:-.32 .6:.17 .74:.1 .92:.14 1.12:.08 1.36:-.03", squash=".2:.05 .46:.08 .58:-.04 .8:0", tail=".2:14 .46:20 .58:-20 .72:14 .9:-4 1.1:8", x=".3:6 .48:5 .58:-5 .9:-4 1.2:0",
       shut=".18:.8 .3:1.05 .48:1.05 .56:0", bite=".18:.9 .3:1.1 .48:1.1 .55:-1.3 .72:-.7 .92:-1.1 1.15:-.3 1.35:.1", fan=".48:0 .57:1.15 .7:.8 .92:1.1 1.15:.5 1.38:0", ray_size=".48:0 .58:.16 .74:.08 .92:.13 1.2:0", shake=".28:0 .34:.7 .46:1.4 .5:0", lid=".16:0 .24:1 .48:1 .54:0 .7:0 .78:.8 .88:0", light=".2:.6 .46:.45 .52:.7 .6:1.25 .9:1.15 1.3:1", waves=[(0.4, 0.014, 0.6, 0.05), (0.72, 0.02, 0.5, 0.06)], swell=0.09, sparks=[(0.54, 1.05)], calm=0.0)
    # Colpito: la testa schizza via per prima e la colonna le va dietro dalla cima in giu', poi il rimbalzo; la luce salta.
    do("colpito", neck=".09:-58 .2:-44 .33:24 .46:-8 .6:2", lag=-0.022, head=".06:-34 .15:20 .28:30 .42:-8 .58:3", tall=".07:.07 .19:-.17 .34:.03 .5:0", x=".08:-14 .2:-18 .38:-8 .6:0", tilt=".1:-5 .24:-6 .4:2 .56:0", squash=".06:-.02 .18:.1 .34:.02 .5:0", tail=".08:-24 .19:22 .33:-14 .48:6", fling=".05:44 .13:-52 .27:26 .42:-10 .58:0", bite=".05:-1.4 .14:-.6 .24:.7 .42:.4 .58:0",
       lid=".04:1 .4:1 .52:0", light=".04:1.5 .1:.2 .16:.7 .22:.15 .3:.8 .38:.5 .56:1", sparks=[(0.03, 0.14)], calm=0.1)
    # Schiva: si ritira in se stesso come un verme nel buco, tutti gli anelli uno nell'altro e i raggi chiusi; il colpo passa sopra.
    do("schiva", tall=".04:.05 .13:-.42 .26:-.45 .36:-.4 .44:.12 .52:-.03", lag=0.006, neck=".04:-6 .13:20 .3:26 .42:-12 .52:3", head=".04:-4 .13:-4 .3:-8 .42:-12 .52:3", squash=".13:.16 .32:.17 .42:-.03 .5:0", long=".13:-.1 .32:-.1 .43:.04", shut=".04:-.1 .12:1.1 .34:1.1 .42:0", fan=".36:0 .43:.8 .54:0", bite=".04:-.4 .12:1.1 .34:1.1 .42:-.8 .54:0", tail=".13:16 .3:10 .43:-10",
       lid=".07:0 .12:1 .33:1 .39:0", light=".12:.5 .34:.5 .43:1.3 .55:1", waves=[(0.34, 0.01, 0.4, 0.04)], sparks=[(0.4, 0.54)], calm=0.0)
    # Indietreggia: troppo pesante per saltare: butta la colonna all'indietro, il peso strappa gli unghioni da terra, e ricade di schianto piu' in la'.
    do("balza", neck=".1:34 .24:-62 .33:-48 .42:18 .5:32 .62:-4", lag=0.016, head=".1:8 .22:26 .33:20 .43:-6 .5:12 .62:-3", tilt=".08:4 .24:-17 .33:-10 .42:3 .5:0", y=".1:0 .22:13 .28:16 .34:12 .415:0", tall=".1:-.12 .22:.12 .34:.04 .43:-.22 .54:.03", squash=".1:.07 .2:-.02 .4:0 .44:.17 .55:0", tail=".1:10 .22:-6 .34:28 .43:-14 .54:10",
       f1_giro=".08:0 .2:30 .32:16 .41:0", f0_giro=".08:0 .2:-14 .32:-8 .41:0", f1_y=".08:0 .2:10 .32:4 .4:0", f0_y=".08:0 .2:12 .32:5 .4:0", g1_giro=".14:0 .24:14 .38:0", g2_giro=".16:0 .26:12 .38:0", g3_giro=".18:0 .28:10 .38:0", fling=".08:-20 .22:46 .34:18 .43:-44 .52:16 .64:0", droop=".4:0 .45:.3 .6:0", bite=".1:.5 .24:-.4 .4:-.2 .43:1 .56:.2 .68:0", lid=".4:0 .435:1 .52:0", waves=[(0.42, 0.01, 0.4, 0.05)], swell=0.12, sparks=[(0.41, 0.52)])
    # Cade: la luce salta, la colonna oscilla indietro, cede dalla base e si abbatte per intero; un rimbalzo, i raggi si afflosciano per terra.
    down = "{0}:0 {1}:{4} {2}:{5} {3}:{6} 1:{6}"
    do("cade", c1=".1:-6 .2:-9 .25:0 .41:49 .47:46 .54:49 1:48", c2=".1:-6 .2:-8 .26:2 .42:46 .48:42 .55:46 1:45", c3=".1:-5 .2:-7 .28:8 .43:14 .49:15 .57:13 1:13", c4=".1:-4 .2:-6 .29:12 .44:-19 .5:-14 .58:-18 1:-17", c5=".1:-4 .2:-5 .3:10 .45:-34 .51:-27 .59:-34 1:-33", c6=".1:-3 .2:-5 .31:8 .46:-42 .52:-31 .6:-39 1:-38",
       head=".08:-12 .2:4 .34:-16 .45:8 .52:-4 .6:20 .68:16 1:17", x=".1:-4 .22:-5 .34:-10 .42:-24 .5:-22 1:-22", tail=".1:14 .2:12 .36:-12 .44:20 .54:-4 .62:0 1:0", c1_lungo=".24:0 .4:-.26 1:-.26", c2_lungo=".24:0 .4:-.22 1:-.22", c1_largo=".24:0 .4:-.16 1:-.16", c2_largo=".24:0 .4:-.12 1:-.12", body_lungo=".24:0 .4:-.1 1:-.1", c3_lungo=".24:0 .42:-.12 .5:-.04 .57:-.12 1:-.12", c4_lungo=".26:0 .42:-.1 .5:-.02 .57:-.1 1:-.1",
       droop=".1:.1 .24:.35 .38:.2 .46:.7 .6:1 1:1", fling=".08:30 .2:-10 .34:30 .42:-20 .5:0 1:0", alive=".1:1 .3:.3 .55:0 1:0", bite=".06:-1.2 .2:-.4 .4:-.8 .44:.5 .55:-.25 1:-.25", dead=".28:0 .29:1 1:1", light=".04:1.5 .09:.3 .13:.8 .18:.2 .22:.55 .3:.12 1:0", lid=".05:0 .1:.9 .16:.4 .24:1 1:1", sparks=[(0.02, 0.2)], calm=0.0, grip="0:1 .26:1 .4:0 1:0")
    # Si rialza: prima torna un filo di luce, poi la base si riempie e la colonna risale anello dopo anello; la testa per ultima.
    rising(w, made, "si_rialza", 1.15, leave={"": (0.34, 0.76), "c1": (0.3, 0.7), "c2": (0.36, 0.78), "c3": (0.42, 0.84), "c4": (0.5, 0.9), "c5": (0.54, 0.94), "c6": (0.58, 0.98), "head": (0.6, 1.0)}, c1=".2:4 .32:-6 .7:-8 .95:0", c4=".3:8 .5:12 .8:-4 1:0", c5=".34:12 .56:16 .84:-6 1.02:0", c6=".38:8 .6:14 .88:-8 1.05:0", head=".14:-6 .24:0 .6:18 .84:10 1.0:-8 1.08:2", tail=".14:12 .3:-6 .56:20 .82:-6 1:0",
           tall=".2:-.05 .4:.02 .7:-.06 .92:.05 1.08:0", x=".3:4 .6:-8 .85:-4 1.05:0", waves=[(0.06, 0.03, 0.8, 0.05), (0.5, 0.03, 0.7, 0.05)], swell=0.1, alive="0:0 .3:0 .8:1 1.15:1", light="0:0 .3:.05 .5:.4 .7:.7 .95:1.1 1.1:1 1.15:1", droop="0:1 .4:.95 .7:.5 .92:0 1.15:0", fan=".78:0 .95:.6 1.1:0", dead="0:1 .43:1 .44:0 1.15:0", bite="0:-.25 .4:-.1 .6:.7 .85:.6 .96:-.5 1.1:0 1.15:0", lid="0:1 .2:1 .28:.4 .36:1 .5:.5 .7:.3 .96:0 1.01:.8 1.07:0", sparks=[(0.44, 0.5), (0.9, 1.06)], calm=0.0)
    # Stanco: la colonna si e' piegata a uncino, la testa pende e i raggi pendono con lei; la luce va e viene, il fiato e' grosso.
    do("stanco", 1.6, loop=True, c1=lambda p: 4 + 2 * sin(p), c2=lambda p: 14 + 3 * sin(p, 1, 0.05), c3=lambda p: 21 + 3 * sin(p, 1, 0.1), c4=lambda p: 26 + 4 * sin(p, 1, 0.15), c5=lambda p: 22 + 4 * sin(p, 1, 0.2), c6=lambda p: 8 + 4 * sin(p, 1, 0.25), head=lambda p: -34 + 6 * sin(p, 1, 0.32), tall=lambda p: -0.15 + 0.055 * sin(p, 1, 0.5), squash=lambda p: 0.07 - 0.035 * sin(p), tail=lambda p: -6 + 5 * sin(p, 1, 0.3),
       droop=lambda p: 0.78 + 0.06 * sin(p, 1, 0.4), alive=0.4, bite=lambda p: -0.25 - 0.5 * sin(p, 1, 0.55), light=lambda p: 0.42 + 0.16 * sin(p) + 0.12 * sin(p, 3, 0.2), lid=lambda p: 0.62 + 0.16 * sin(p, 1, 0.5), calm=0.06, x=2)
    # Teme: si ritira corto e storto all'indietro, i raggi stretti sulla bocca chiusa, e batte i denti.
    do("teme", 1.2, loop=True, f0_x=-7, neck=lambda p: -26 + 2.4 * sin(p) + 1.4 * sin(p, 12), lag=0.02, head=lambda p: 34 + 2 * sin(p) + 2.2 * sin(p, 12, 0.3), tall=lambda p: -0.27 + 0.02 * sin(p, 2), x=lambda p: -8 + 1.1 * sin(p, 12), squash=lambda p: 0.05 + 0.02 * sin(p, 2, 0.2), tail=lambda p: -4 + 5 * sin(p, 12, 0.2), long=-0.08, shut=lambda p: 0.98 + 0.05 * sin(p, 2), shake=0.9, alive=0.25, bite=lambda p: 0.88 + 0.2 * sin(p, 14),
       light=lambda p: 0.5 + 0.13 * sin(p, 5) + 0.1 * sin(p, 9, 0.3), lid="0:.15 .3:.15 .36:1 .44:1 .5:.1 .84:.1 .9:1 .96:.15 1.2:.15", calm=0.05)
    # Pronto: la colonna caricata a esse, la testa bassa che fissa, i raggi dritti che vibrano e la luce che sale e sale.
    do("pronto", 0.6, loop=True, c1=lambda p: -13 + 2 * sin(p), c2=lambda p: -11.5 + 2 * sin(p, 1, 0.06), c3=lambda p: 4 + 2 * sin(p, 1, 0.12), c4=lambda p: 18 + 3 * sin(p, 1, 0.18), c5=lambda p: 18.5 + 3 * sin(p, 1, 0.24), c6=lambda p: 12 + 3 * sin(p, 1, 0.3), head=lambda p: -28 - 5 * sin(p, 1, 0.36), tall=lambda p: -0.06 + 0.03 * sin(p, 1, 0.5), x=lambda p: 2.5 * sin(p, 1, 0.5), tail=lambda p: 8 + 12 * sin(p, 1, 0.35),
       fan=lambda p: 0.75 + 0.2 * sin(p, 1, 0.4), shake=1.1, alive=0.3, bite=lambda p: 0.15 + 0.5 * sin(p, 1, 0.45), waves=[(0.0, 0.05, 0.45, 0.06)], swell=0.07, light=1.05, calm=0.6)
    # Esulta: uno schiocco di frusta verso l'alto, e i raggi scoppiano aperti due volte come fuochi.
    do("esulta", neck=".1:42 .22:-34 .32:-10 .42:22 .56:-5", lag=0.02, head=".1:12 .22:-26 .32:2 .42:10 .56:-4", tall=".1:-.24 .21:.2 .32:.08 .43:-.14 .56:.02", y=".1:0 .22:22 .28:24 .34:16 .42:0", squash=".1:.09 .2:-.04 .4:0 .45:.13 .56:0", tail=".1:16 .22:-28 .34:24 .45:-12 .56:8", shut=".09:.8 .16:0 .3:0 .36:.45 .42:0", fan=".12:0 .2:1.15 .3:.3 .36:0 .44:1.1 .6:0", ray_size=".12:0 .21:.16 .32:0 .45:.12 .6:0",
       bite=".09:.9 .18:-1.2 .32:.4 .43:-1 .58:0", lid=".12:0 .18:.9 .34:.9 .42:0", waves=[(0.05, 0.011, 0.6, 0.04), (0.3, 0.012, 0.5, 0.04)], swell=0.1, sparks=[(0.16, 0.6)], f1_giro=".12:0 .24:22 .4:0", f0_giro=".12:0 .24:-22 .4:0")
    # Trionfa: due colpi di maglio, uno per parte di unghioni, e poi su, dritto e lunghissimo, col sole spalancato al cielo.
    do("trionfa", neck=".09:-22 .22:64 .28:58 .4:-24 .52:70 .58:62 .74:-30 .9:-26 1.04:3", lag=0.014, head=".09:6 .22:-20 .28:-26 .4:10 .52:-22 .58:-26 .74:-38 .9:-34 1.04:4", tilt=".1:-9 .22:5 .4:-10 .52:5 .7:0", tall=".1:.05 .22:-.1 .4:.05 .52:-.12 .72:.2 .9:.18 1.04:0", squash=".2:0 .25:.1 .36:0 .5:0 .55:.12 .66:-.02 .9:-.02 1.0:0", tail=".09:14 .22:-18 .3:22 .42:16 .52:-18 .6:26 .74:-10 .9:10 1.04:0",
       f1_y=".03:0 .12:15 .21:0", f1_x=".03:0 .12:12 .21:0", f1_giro=".03:0 .12:28 .21:0", f0_y=".33:0 .42:26 .51:0", f0_giro=".33:0 .42:-26 .51:0", shut=".1:.5 .2:.1 .28:.35 .42:.6 .52:.1 .6:0", fan=".6:0 .74:1.15 .92:1.1 1.06:0", ray_size=".6:0 .75:.15 .92:.13 1.06:0", shake=".68:0 .76:1.6 .92:1.8 1.0:0", fling=".18:-10 .24:-30 .34:10 .53:-34 .62:0", bite=".1:.3 .18:-1 .23:1 .4:.2 .48:-1 .53:1 .68:-1.4 .92:-1.3 1.05:0",
       lid=".2:0 .23:1 .32:0 .5:0 .53:1 .62:0 .74:0 .8:.8 .94:.8 1.02:0", waves=[(0.22, -0.012, 0.5, 0.05), (0.52, 0.018, 0.75, 0.05), (0.72, 0.015, 0.6, 0.05)], swell=0.1, light=".6:1 .75:1.25 .92:1.2 1.06:1", sparks=[(0.21, 0.3), (0.5, 0.95)])
    # Sussulta: i raggi si chiudono di scatto, la testa rientra e la colonna la segue in ritardo; poi si riaprono uno alla volta, a sbirciare.
    do("sussulta", f0_x=".08:-4 .26:-6 .48:0", neck=".09:-30 .22:-26 .36:8 .5:0", lag=-0.02, head=".05:-16 .14:22 .32:14 .46:-4", tall=".07:.04 .16:-.2 .3:-.14 .46:.03", x=".08:-7 .26:-9 .48:-1", shut=".04:-.15 .1:1.1 .24:1.05 .34:.7 .46:0", bite=".04:-.8 .1:1 .28:.8 .44:0", tail=".06:26 .18:-16 .32:8 .48:-3", lid=".08:0 .12:1 .22:1 .3:.4 .42:0", light=".05:1.4 .12:.4 .26:.5 .44:1", r9_curl=".2:0 .28:40 .4:0", r2_curl=".22:0 .3:-50 .42:0", sparks=[(0.03, 0.1)], calm=0.0)
    return made


def rising(w, made, title, s, leave, **how):
    """Si rialza da com'era steso: ogni pezzo lascia la posa della caduta ai suoi secondi (leave, "": gli altri), e ci si somma il gesto."""
    lying = made["cade"]["tracks"]
    keep = {}
    for key, values in lying.items():
        bone, what = key.split(".")
        if bone in w.torso + ["head"] and key != "body.y":
            a, b = leave.get(bone, leave[""])
            u = np.clip((np.arange(int(round(s * RATE)) + 1) / RATE - a) / (b - a), 0, 1)
            keep[f"{bone}_{what}"] = float(np.asarray(values).ravel()[-1]) * (1 - u * u * (3 - 2 * u))
    for name in list(how):
        full = {"head": "head_giro", "x": "body_x"}.get(name, f"{name}_giro" if name in w.torso else name)
        if full in keep:
            keep[full] = keep[full] + curve(s, how.pop(name))
    how["grip"] = f"0:0 .3:0 .6:1 {s}:1"
    made[title] = act(w, title, s, (), False, **how, **keep)
