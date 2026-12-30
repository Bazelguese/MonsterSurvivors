"""I ratti canguro, la parte comune ai tre stadi: qui c'e' solo come e' fatto uno che sta tutto nelle gambe e nella coda. I piedi lunghi
si comandano dalla punta (spingono con le dita, si posano di tacco), la coda va per pose come un timone, chi si gira di spalle
si gira davvero (lo specchio), e la sabbia e' una forma sola e grande. I gesti stanno in un file per carattere: rig_hopper_scamp,
rig_hopper_spring, rig_hopper_fighter."""

import numpy as np

import rig_cut

from rig_core import Part, near_to, over, smooth_shape
from rig_four import TAU, WHEN, act, curve
from rig_moves import RATE, keys, smooth
from rig_spines import lowest, spun, stood

SAND, PALE, WARM, DUST, DARK = (236, 196, 120), (255, 236, 180), (206, 150, 78), (170, 112, 56), (92, 54, 30)


# --- I pezzi ---

def disc(x, y, r, rx=1.0):
    return [(x + r * rx * np.cos(a), y + r * np.sin(a)) for a in np.linspace(0, TAU, 40)]


def joint(part, x, y, r, color, line=3.6, rx=1.0):
    """Il tondo su cui gira un pezzo, nascosto sotto quello davanti."""
    ring = disc(x, y, r, rx)
    part.fill(ring, color)
    part.stroke(ring, line)
    return part


def limb(part, points, color, line=3.6, *shades):
    """Una forma chiusa coi bordi tondi e la sua riga; shades = [(punti, colore)] le ombre, sotto la riga."""
    shape = smooth_shape(points)
    part.fill(shape, color)
    for spots, tone in shades:
        part.fill(smooth_shape(spots), tone)
    part.stroke(shape, line)
    return part


def shaded(image, much=(0.7, 0.66, 0.68)):
    """La gamba lontana: la stessa di quella vicina, in ombra."""
    out = image.copy()
    out[..., :3] = out[..., :3] * np.array(much)
    return out


# --- I piedi ---

class Foot:
    """Un piede lungo: heel = la caviglia, toe = la punta delle dita, sole = dove il tallone tocca terra (punti del disegno)."""

    def __init__(self, heel, toe, sole):
        self.heel, self.toe, self.sole = (np.array(p, float) for p in (heel, toe, sole))

    def track(self, x, y, g):
        """Dalla punta (x avanti, y in su, g = gradi, + = tallone in alto) alla caviglia, come la vuole il gioco."""
        x, y, g = np.broadcast_arrays(np.asarray(x, float), np.asarray(y, float), np.asarray(g, float))
        pivot = np.where((g >= 0)[:, None], self.toe, self.sole)
        v = (self.heel - pivot) * (1, -1)
        a = np.radians(g)
        rx, ry = v[:, 0] * np.cos(a) - v[:, 1] * np.sin(a), v[:, 0] * np.sin(a) + v[:, 1] * np.cos(a)
        return x - (rx - v[:, 0]), y + ry - v[:, 1], g


def tread(s, start, ground, reach, high, push=55.0, land=-14.0, fold=70.0, ahead=0.0, flat=0.55, late=1.0):
    """Un piede che gira in tondo: a terra va indietro dritto e finisce sulle dita (push), in aria si raccoglie (fold) e arriva di tacco
    (land). Torna x, y e gradi della punta. flat = per quanta parte dell'appoggio resta piatto."""
    n = int(round(s * RATE)) + 1
    x, y, g = np.zeros(n), np.zeros(n), np.zeros(n)
    for k, p in enumerate(np.linspace(0, 1, n)):
        q = (p - start) % 1.0
        if q < ground:
            u = q / ground
            x[k], g[k] = reach * (0.5 - u), land * (1 - smooth(u / 0.16)) + push * smooth((u - flat) / (1 - flat)) ** 1.3
        else:
            u = (q - ground) / (1 - ground)
            x[k], y[k] = reach * (smooth(u) - 0.5), high * np.sin(np.pi * u ** late)
            g[k] = push + (fold - push) * smooth(u * 3.5) if u < 0.3 else fold + (land - fold) * smooth((u - 0.3) / 0.6)
    return x + ahead, y, g


# --- La coda ---

class Tail:
    """La coda per pose: shapes = {nome: "gradi dalla radice alla punta"}, contati dal mondo: 0 = indietro, 90 = in su, 180 = in avanti
    (sopra la testa), 270 = giu' davanti, -90 = in giu'. names = le sue ossa; up = le ossa che la portano."""

    def __init__(self, bones, names, shapes, up=("body", "hips"), high=None):
        table = {b[0]: b for b in bones}
        way = np.array([np.subtract(table[n][3], table[n][2]) for n in names], float) * (1, -1)
        self.names, self.up = list(names), up
        self.rest = np.degrees(np.unwrap(np.arctan2(way[:, 1], way[:, 0])))
        self.long = np.hypot(way[:, 0], way[:, 1])
        self.along = (way / self.long[:, None]) ** 2
        self.high = high or [9.0] * len(self.names)       # quanto e' grossa: a terra il suo mezzo sta cosi' alto
        self.shapes = {"disegno": self.rest}
        for name, text in shapes.items():
            marks = np.array([float(v) for v in text.split()])
            self.shapes[name] = np.interp(np.linspace(0, 1, len(self.names)), np.linspace(0, 1, len(marks)), marks)

    def shape(self, name):
        """Una posa; "alta*.4+avanti*.6" le mescola; "alta^12" la gira tutta di 12 gradi."""
        name, _, turn = name.partition("^")
        total, share = 0.0, 0.0
        for one in name.split("+"):
            word, _, much = one.partition("*")
            total, share = total + self.shapes[word] * float(much or 1), share + float(much or 1)
        return total / share + float(turn or 0)

    def go(self, s, text, lag=0.014, quiver=()):
        """text = "0:disegno .3:molla 1.1:disegno". quiver = [(da, a, gradi, volte al secondo)]: trema, di piu' in punta."""
        marks = [(float(w.split(":")[0]), self.shape(w.split(":")[1])) for w in text.split()]
        if marks[0][0] > 0:
            marks.insert(0, (0.0, self.rest))
        if marks[-1][0] < s:
            marks.append((s, marks[-1][1]))
        n = int(round(s * RATE)) + 1
        whole = np.zeros((len(self.names), n))
        for k in range(len(self.names)):
            whole[k] = keys(s, [(t + lag * k * min(1.0, 4.0 * (s - t) / s) if 0 < t < s else t, v[k]) for t, v in marks])[:n]
        t = np.arange(n) / RATE
        share = np.linspace(0.15, 1, len(self.names))[:, None]
        for start, end, much, fast in quiver:
            on = np.clip((t - start) / 0.05, 0, 1) * np.clip((end - t) / 0.05, 0, 1)
            whole += on * much * share * np.sin(TAU * fast * t[None] - 2.4 * share)
        return whole

    def sway(self, s, name, much, times=1, waves=0.45, late=0.0, more=()):
        """In tondo: una posa e un'onda che la percorre. more = [(posa, quota del giro -> quanto)]."""
        n = int(round(s * RATE)) + 1
        p = np.linspace(0, 1, n)
        k = np.linspace(0, 1, len(self.names))
        whole = self.shape(name)[:, None] + much * (0.25 + 0.75 * k[:, None]) * np.sin(TAU * (times * p[None] - waves * k[:, None] - late))
        for other, how in more:
            whole = whole + (self.shape(other) - self.shape(name))[:, None] * np.array([[how((x - 0.05 * j) % 1.0) for x in p] for j in k])
        return whole


# --- I movimenti ---

def line(s, how, loop=False):
    return np.asarray(curve(s, how, loop), float)


def flat_tail(tail, whole, base, floor=1.0):
    """La coda non entra nel terreno: l'osso che ci finirebbe si stende. base = dove comincia (alto da terra), a ogni fotogramma."""
    y = base.copy()
    out = whole.copy()
    for k in range(len(tail.names)):
        reach = y - tail.high[k] - floor
        a = np.radians(out[k])
        low = y + tail.long[k] * np.sin(a) < tail.high[k] + floor
        dip = np.arcsin(np.clip(reach / tail.long[k], -0.45, 1))
        side = np.cos(a) >= 0
        turns = np.round((out[k] - np.where(side, 0.0, 180.0)) / 360.0) * 360.0
        out[k] = np.where(low, np.where(side, -np.degrees(dip), 180.0 + np.degrees(dip)) + turns, out[k])
        y = y + tail.long[k] * np.sin(np.radians(out[k]))
    return out


def unsnapped(whole, most=40.0, wide=4.0):
    """Dove un osso steso a terra passa di colpo dall'altra parte (piu' di most gradi in un fotogramma) il giro se lo prende in piu' tempo."""
    out = np.degrees(np.unwrap(np.radians(whole), axis=1))
    out += whole[:, :1] - out[:, :1]
    n = out.shape[1]
    bell = np.exp(-0.5 * (np.arange(-12, 13) / wide) ** 2)
    for row in out:
        for k in np.flatnonzero(np.abs(np.diff(row)) > most):
            soft = np.convolve(np.pad(row, 12, mode="edge"), bell / bell.sum(), "valid")
            share = np.clip(1.5 - np.abs(np.arange(n) - k - 0.5) / 8.0, 0, 1) * np.clip(np.minimum(np.arange(n), np.arange(n)[::-1]) / 4.0, 0, 1)
            row += (soft - row) * share
    return out


class Hopper:
    """Le misure di uno di loro. r = Four; tails = {nome: Tail}; feet = {"hn": Foot, "hf": Foot}; turns = le ossa che si specchiano quando si
    gira di spalle (tutte tranne quelle delle gambe)."""

    def __init__(self, r, bones, tails, feet, calm=None):
        self.r, self.bones, self.tails, self.feet, self.calm = r, bones, tails, feet, calm or {}
        self.made, self.wants = {}, {}

    def do(self, title, s=None, loop=False, turned=None, hn=None, hf=None, sink=None, **how):
        """Un momento. hn, hf = i piedi, dalla punta: ("riga x", "riga y", "riga gradi") o gia' fatti con tread; back = quanto seguono il corpo.
        Le code si danno col loro nome: tail=("posa", dict) o gia' fatte. turned = [(da, a)] quando sta girato di spalle (si gira in fretta,
        a meta' dei due istanti); x conta sempre dal mondo."""
        seconds, beats = WHEN.get(title, (s, None))
        seconds = s or seconds
        whips = {}
        for name, tail in self.tails.items():
            want = how.pop(name, None)
            if want is None:
                want = tail.sway(seconds, "disegno", 0.0) if loop else "0:disegno"
            if isinstance(want, str):
                want = tail.go(seconds, want)
            elif isinstance(want, tuple):
                want = tail.go(seconds, want[0], **want[1])
            # La coda non frusta da un estremo all'altro a ogni gesto: dove non lo regge da terra se ne tiene una parte sola.
            much = self.calm.get(title, 1.0)
            whips[name] = tail.rest[:, None] + much * (want - tail.rest[:, None])
        ahead = line(seconds, how.get("x", 0.0), loop)
        clip = act(self.r, seconds, beats, loop, **how)
        t = clip["tracks"]
        for foot, want in (("hn", hn), ("hf", hf)):
            if want is not None and foot in self.feet:
                x, y, g = self.feet[foot].track(*(line(seconds, v, loop) for v in want))
                for what, v in (("x", x), ("y", y), ("giro", g)):
                    t[f"{foot}.{what}"] = t[f"{foot}.{what}"] + v
        self.wants[title] = (whips, turned, ahead)
        clip["sink"] = sink
        self.made[title] = clip
        return clip

    def finish(self, edge, floor=1.0):
        """Il corpo non finisce sotto terra (edge = [(punto, osso)] quelli che possono toccarla); le code passano dalle pose ai giri, senza
        entrare in terra; poi chi si gira di spalle si specchia."""
        for title, clip in self.made.items():
            t = clip["tracks"]
            lift = np.maximum(floor - lowest(self.bones, t, edge), 0.0)
            wide = np.max([np.roll(np.pad(lift, 2, mode="edge"), k)[2:-2] for k in (-1, 0, 1)], 0)
            lift = np.convolve(np.pad(wide, 1, mode="edge"), np.ones(3) / 3, "valid")
            t["body.y"] = t["body.y"] + lift
            for foot, share in clip["carried"].items():
                t[f"{foot}.y"] = t[f"{foot}.y"] + share * lift
            if title not in self.wants:
                continue
            whips, turned, ahead = self.wants[title]
            self.lay_tails(clip, whips, title)
            if turned:
                self.mirror(clip, turned, ahead)
        return self.made

    def lay_tails(self, clip, whips, title=""):
        t = clip["tracks"]
        for name, whole in whips.items():
            tail = self.tails[name]
            up = sum(np.asarray(t.get(f"{b}.giro", 0.0), float) for b in tail.up)
            whole = np.asarray(whole, float)[:, :len(t["body.y"])]
            pivot, at, turn, big = stood(self.bones, t)
            first = tail.names[0]
            host = tail.up[-1]
            root = at[host] + spun((pivot[first] - pivot[host]) * big[host], turn[host])
            whole = flat_tail(tail, whole, root[:, 1])
            if title != "posa":      # li' batte la sabbia: i colpi sono secchi
                whole = unsnapped(whole)
            off = whole - tail.rest[:, None]
            for k, bone in enumerate(tail.names):
                t[f"{bone}.giro"] = off[k] - (off[k - 1] if k else up)
        return clip

    def mirror(self, clip, spans, ahead, quick=0.05):
        """Si gira di spalle: ogni osso (tranne quelli delle gambe) si stringe, passa dall'altra parte e guarda indietro. Le gambe restano dove
        le ha messe il gesto."""
        t = clip["tracks"]
        n = len(t["body.y"])
        at = np.linspace(0, clip["seconds"], n)
        wide = np.ones(n)
        for a, b in spans:
            for edge, way in ((a, -1.0), (b, 1.0)):
                u = np.clip((at - edge) / quick + 0.5, 0, 1)
                wide = np.where(at >= edge - quick, np.where(way < 0, 1 - 2 * u, 2 * u - 1), wide)
        wide = np.where(np.abs(wide) < 0.12, 0.12, wide)
        legs = {f + k for f in ("hn", "hf", "fn", "ff") for k in "123" if f + "1" in self.r.names}
        back = wide < 0
        for name in self.r.names:
            if name in legs:
                continue
            get = lambda what: np.broadcast_to(np.asarray(t.get(f"{name}.{what}", 0.0), float), (n,)).copy()
            long, fat = get("lungo"), get("largo")
            if name.startswith("lid"):
                t[f"{name}.largo"] = wide * (1 + fat) - 1
            else:
                t[f"{name}.largo"] = wide * (1 - 0.4 * long + fat) - 1 + 0.4 * long
            t[f"{name}.giro"] = np.where(back, -get("giro"), get("giro"))
            if name == "body":
                t["body.x"] = ahead + wide * (get("x") - ahead)
            else:
                t[f"{name}.x"] = wide * get("x")
        return clip


def rise(h, title, s, leave=(0.14, 0.5), tails=None, **how):
    """Si rialza dall'ultima posa di "cade" (che dev'essere gia' scritta)."""
    lying = h.made["cade"]
    whips = {name: h.wants["cade"][0][name][:, -1] for name in h.tails}
    clip = h.do(title, s, **how)
    for name, values in lying["tracks"].items():
        v = float(np.asarray(values).reshape(-1)[-1])
        if abs(v) > 1e-6:
            clip["tracks"][name] = clip["tracks"].get(name, 0.0) + keys(s, [(0, v), (leave[0], v), (leave[1], 0.06 * v), (leave[1] + 0.12, 0), (s, 0)])
    for name, end in whips.items():
        marks = (tails or {}).get(name, f"{leave[0]}:- {leave[1] + 0.2}:disegno")
        rows = []
        tail = h.tails[name]
        for w in marks.split():
            when, _, shape = w.partition(":")
            rows.append((float(when), end if shape == "-" else tail.shape(shape)))
        rows = [(0.0, end)] + [r for r in rows if r[0] > 0] + ([(s, tail.rest)] if rows[-1][0] < s else [])
        n = int(round(s * RATE)) + 1
        h.wants[title][0][name] = np.stack([keys(s, [(a, v[k]) for a, v in rows])[:n] for k in range(len(tail.names))])
    # Finche' e' a terra le gambe seguono il corpo come quando e' caduto.
    clip["leave"] = leave
    return clip


# --- La sabbia ---

class Brush:
    """Un effetto si dipinge in piccolo in un angolo vuoto in alto, e il suo osso lo riporta alla misura vera (vedi put). I punti si danno alla
    misura vera, contati dal suo perno (x a destra, y in giu'); to = dove sta il perno nell'angolo, size = quanto e' piu' piccolo."""

    def __init__(self, part, to, size):
        self.part, self.to, self.size = part, to, size

    def _at(self, points):
        return [(self.to[0] + x * self.size, self.to[1] + y * self.size) for x, y in points]

    def fill(self, points, color, line=0.0, ink=DARK):
        self.part.fill(self._at(points), color)
        if line:
            self.stroke(list(points) + list(points[:2]), line, ink)
        return self

    def soft(self, points, color, line=0.0, ink=DARK):
        return self.fill(smooth_shape(points), color, line, ink)

    def stroke(self, points, thick, color=DARK):
        self.part.stroke(self._at(points), thick * self.size, color)
        return self

    def ribbon(self, points, thick, color):
        """Una pennellata a punta ai due capi."""
        row = np.array(smooth_line(points))
        way = np.gradient(row, axis=0)
        side = np.stack([-way[:, 1], way[:, 0]], 1) / np.maximum(np.hypot(way[:, 0], way[:, 1]), 1e-6)[:, None]
        w = thick / 2 * np.sin(np.pi * np.linspace(0, 1, len(row))) ** 0.7
        return self.fill([tuple(p) for p in row + side * w[:, None]] + [tuple(p) for p in (row - side * w[:, None])[::-1]], color)


def smooth_line(points):
    from rig_core import curve as through
    return through(points, 12)


def still(made, bones):
    """L'osso "still" sta dov'e' il corpo ma non gira e non si schiaccia mai: gli effetti, che da fermi stanno lontani fuori dal foglio, appesi a
    lui non sbandano fra un fotogramma e l'altro quando il corpo fa una capriola."""
    for clip in made.values():
        clip["tracks"]["still.giro"] = -stood(bones, clip["tracks"])[2]["body"]


def put(clip, bones, name, size, span, x, y, turn=0.0, big="0:1", tall=None):
    """Dove sta un effetto e quanto e' grande, contato dal mondo: x = quanti pixel del disegno dal bordo sinistro, y = alto da terra, turn = gradi,
    big = grandezza (1 = quella vera), tall = quanto e' alto in piu' (1 = giusto). span = (da, a) quando si vede."""
    t, s = clip["tracks"], clip["seconds"]
    pivot, at, spin, wide = stood(bones, t)
    up = next(b[1] for b in bones if b[0] == name)
    n = len(at[up])
    row = lambda how: np.broadcast_to(line(s, constant(how, s)), (n,))
    home = at[up] + spun((pivot[name] - pivot[up]) * wide[up], spin[up])
    now = np.linspace(0, s, n)
    on = (now >= span[0] - 1e-6) & (now <= span[1] + 1e-6)
    px, py = np.where(on, row(x), home[:, 0]), np.where(on, row(y), home[:, 1])
    t[f"{name}.x"], t[f"{name}.y"] = home[:, 0] - px, py - home[:, 1]
    t[f"{name}.giro"] = row(turn) - spin[up]
    k = row(big)
    up_, side = k * (row(tall) if tall is not None else 1.0) / size, k / size
    t[f"{name}.lungo"] = up_ - 1
    t[f"{name}.largo"] = side - 1 + 0.4 * (up_ - 1)
    t[f"{name}.via"] = np.where(on, 0.0, 1.0)
    return clip


def shadow(clip, bones, chains):
    """Un pezzo ricalcato sta esattamente dove sta l'originale: chains = [(ossa, le loro copie)] in fila; la prima copia e' figlia di "body"."""
    t = clip["tracks"]
    pivot, at, spin, wide = stood(bones, t)
    for sources, copies in chains:
        home = at["body"] + spun((pivot[copies[0]] - pivot["body"]) * wide["body"], spin["body"])
        first = at[sources[0]]
        t[f"{copies[0]}.x"], t[f"{copies[0]}.y"] = home[:, 0] - first[:, 0], first[:, 1] - home[:, 1]
        turn = spin[sources[0]] - spin["body"]
        t[f"{copies[0]}.giro"] = turn - 360.0 * np.round(turn[-1] / 360.0)
        for source, copy in zip(sources[1:], copies[1:]):
            t[f"{copy}.giro"] = t[f"{source}.giro"]
    return clip


def constant(how, s):
    """Una riga che comincia e finisce coi suoi valori, non a zero."""
    if not isinstance(how, str):
        return how
    words = how.split()
    if float(words[0].split(":")[0].strip("^")) > 0:
        words.insert(0, "0:" + words[0].split(":")[1])
    if float(words[-1].split(":")[0].strip("^")) < s:
        words.append(f"{s}:" + words[-1].split(":")[1])
    return " ".join(words)


def hidden_effects(made, names, bones):
    """Dove un gesto non li usa, gli effetti restano spenti, chiusi dentro al corpo (se no in una capriola il loro perno finirebbe sotto terra)."""
    parent = {b[0]: b[1] for b in bones}
    for clip in made.values():
        t = clip["tracks"]
        off = [name for name in names if f"{name}.via" not in t]
        if not off:
            continue
        pivot, at, spin, wide = stood(bones, t)
        for name in off:
            n = len(t["body.y"])
            t[f"{name}.via"], t[f"{name}.lungo"], t[f"{name}.largo"] = np.ones(n), np.full(n, -0.98), np.full(n, -0.98)
            if not parent[name].startswith("over"):      # il primo di una catena si tira dietro gli altri
                away = spun((pivot[name] - pivot[parent[name]]) * wide[parent[name]], spin[parent[name]])
                t[f"{name}.x"], t[f"{name}.y"] = np.broadcast_to(away[:, 0], n).copy(), np.broadcast_to(-away[:, 1], n).copy()
    return made


def hem(name, bones, part, src, ink, block, wide=3.3, color=(38, 18, 12)):
    """L'orlo che nel disegno non c'e': dove un pezzo si fonde col vicino senza riga (la coscia nel fianco, lo stinco nella coscia) ne ha una
    dietro, che si vede solo quando si spostano. Va messo dietro al vicino."""
    mine = part.real[..., 3] > 0.5
    whole = src[..., 3] > 0.5
    rim = near_to(mine & ~ink, wide) & ~mine & whole
    out = np.zeros_like(src)
    out[..., :3] = np.array(color) / 255.0
    out[..., 3] = rim
    made = Part("show_hem_" + name, bones, block)
    made.under = out
    return made


def double(name, bones, part, block, much=(0.7, 0.66, 0.68)):
    """La gamba che nel disegno non si vede, perche' sta proprio dietro a quella vicina: lo stesso pezzo, intero e in ombra."""
    made = Part("show_" + name, bones, block)
    whole = over(part.painted(), part.real)
    for crumb in rig_cut.patches(whole[..., 3] > 0.5)[1:]:
        if crumb.sum() < 60:
            whole[crumb] = 0.0
    made.under = shaded(whole, much)
    return made
