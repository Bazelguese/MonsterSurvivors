"""Quello che hanno in comune le tre rane pescatrici (pesci abissali, non rane): le esche. Un'esca e' una fila di ossa lunga e molle;
qui si dice come la pelle la segue senza spezzarsi, come si scrive una sua posa (il verso di ogni tratto, dalla radice alla punta),
e come si disegnano fulmini, scintille e la goccia spenta. Il carattere sta nel file di ognuna."""

import numpy as np

from rig_core import curve as smooth_line, poly_mask, smooth_shape
from rig_float import EVEN
from rig_four import curve

GONE = -0.985


def strand_weights(w, names, joints):
    """Un'esca: ogni punto si misura lungo la strada dell'esca (joints = dove si piega, punta compresa) e sta fra i due tratti che ha accanto,
    in proporzione: cosi' la piega si spalma su tutta la lunghezza e non fa gobbe ai giunti."""
    line = np.array(smooth_line(joints, 12))
    along = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(line, axis=0).T))])
    far = (w.x[:, None] - line[None, :, 0]) ** 2 + (w.y[:, None] - line[None, :, 1]) ** 2
    s = along[far.argmin(1)]
    marks = along[::12]
    middle = (marks[1:] + marks[:-1]) / 2
    for k, name in enumerate(names):
        flat = np.zeros(len(names))
        flat[k] = 1.0
        w.add(name, np.interp(s, middle, flat))
    return w


class Lure:
    """Un'esca da muovere. Una posa e' il verso dei suoi tratti dalla radice alla punta, in gradi: 180 = avanti, 90 = in su,
    0 = indietro, 270 = in giu' (se i numeri sono meno dei tratti, quelli in mezzo si trovano da se'). None = com'e' disegnata."""

    def __init__(self, names, joints, lag=0.012):
        self.names, self.lag = list(names), lag * 6 / (len(names) - 1)
        p = np.array(joints, float)
        d = np.diff(p, axis=0)
        self.rest = np.degrees(np.unwrap(np.arctan2(-d[:, 1], d[:, 0])))
        if self.rest[0] < -60:
            self.rest += 360

    def turns(self, pose, tilt=0.0):
        """I giri di ogni osso, uno sull'altro, per stare in quella posa col corpo girato di tilt."""
        n = len(self.names)
        want = self.rest if pose is None else np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(pose)), pose) - tilt
        off = want - self.rest
        return np.diff(off, prepend=0.0)

    def to(self, s, moments, loop=False, tilt=None, lag=None, sway=None):
        """moments = [(secondi, posa)]; comincia e finisce com'e' disegnata, se non si dice altro. tilt = la riga del giro del corpo: allora le
        pose sono contate dal terreno. sway = funzione (giro, numero del tratto) sommata sopra. Torna le tracce, gia' un valore per fotogramma."""
        lag = self.lag if lag is None else lag * 6 / (len(self.names) - 1)      # il ritardo e' scritto come se i tratti fossero sette
        roll = curve(s, tilt, loop) if tilt is not None else None
        at = lambda t: 0.0 if roll is None else float(np.interp(t, np.linspace(0, s, len(roll)), roll))
        moments = list(moments)
        if moments[0][0] > 0:
            moments.insert(0, (0.0, None))
        if moments[-1][0] < s:
            moments.append((s, moments[0][1] if loop else None))
        rows = np.array([self.turns(pose, 0.0 if pose is None else at(t)) for t, pose in moments])
        made = {}
        for k, name in enumerate(self.names):
            values = curve(s, " ".join(f"{t:.4f}:{v:.3f}" for (t, _), v in zip(moments, rows[:, k])), loop)
            now = np.linspace(0, s, len(values))
            if loop:
                values = np.interp((now - lag * k) % s, now, values)
            else:
                late = lag * k * np.clip((s - now) / 0.2, 0, 1) * np.clip(now / 0.05, 0, 1)
                values = np.interp(now - late, now, values)
            if sway is not None:
                values = values + np.array([sway(u, k) for u in np.linspace(0, 1, len(values))])
            made[name] = values
        return made


def spin(angle, v):
    """Il punto v girato di un angolo per ogni istante (y in su)."""
    return np.stack([v[..., 0] * np.cos(angle) - v[..., 1] * np.sin(angle), v[..., 0] * np.sin(angle) + v[..., 1] * np.cos(angle)], -1)


def placer(tracks, bones, n):
    """Una funzione che dice, per ogni osso, (giro, dove sta il perno) lungo tutto il movimento, e l'albero delle ossa."""
    tree = {b[0]: (b[1], np.array([b[2][0], -b[2][1]], float)) for b in bones}
    get = lambda key: np.asarray(tracks.get(key, np.zeros(n)), float) * np.ones(n)

    def place(bone):
        up, pivot = tree[bone]
        moved = np.stack([-get(f"{bone}.x"), get(f"{bone}.y")], -1)
        if up is None:
            return np.radians(get(f"{bone}.giro")), pivot + moved
        angle, at = place(up)
        return angle + np.radians(get(f"{bone}.giro")), at + spin(angle, pivot - tree[up][1]) + moved
    return place, tree


def ride(tracks, bones, name, target, hidden):
    """Un fulmine che segue l'esca piegandosi con lei, e che spento sparisce davvero: le sue ossa partono tutte dallo stesso punto e dallo stesso
    tratto (il loro genitore), e qui si calcola come girarle e spostarle perche' ognuna faccia quello che fa il tratto target. Spente (hidden)
    tornano tutte in quel punto: con le ossa vere dell'esca resterebbe un filo da una all'altra."""
    place, tree = placer(tracks, bones, len(hidden))
    base, pivot = tree[name]
    (base_turn, base_at), (turn, at) = place(base), place(target)
    off = at + spin(turn, pivot - tree[target][1]) - base_at - spin(base_turn, pivot - tree[base][1])
    seen = 1.0 - np.asarray(hidden, float)
    tracks[f"{name}.giro"] = np.degrees(turn - base_turn)
    tracks[f"{name}.x"], tracks[f"{name}.y"] = -off[:, 0] * seen, off[:, 1] * seen
    tracks[f"{name}.via"] = 1.0 - seen


def span(tracks, bones, first, second, bulge=0.0):
    """Un arco teso fra due punte: i suoi due capi (first e second, ognuno figlio della sua punta) guardano sempre uno verso l'altro.
    bulge = di quanti gradi si gonfia da un lato."""
    n = len(tracks["body.giro"])
    place, tree = placer(tracks, bones, n)
    (_, a), (_, b) = place(first), place(second)
    way, rest = b - a, tree[second][1] - tree[first][1]
    turn = np.arctan2(way[:, 1], way[:, 0]) - np.arctan2(rest[1], rest[0])
    for name, sign in ((first, 1.0), (second, -1.0)):
        up = place(tree[name][0])[0]
        tracks[f"{name}.giro"] = (np.degrees(turn - up) + 180.0) % 360.0 - 180.0 + sign * bulge


def tie(tracks, bones, first, second, ends, bulge=0.0):
    """Come span, per un arco disegnato altrove: porta ogni suo capo (first e second, figli dello stesso osso) sul punto che gli tocca.
    ends = [(osso, punto del disegno)] dei due capi."""
    n = len(tracks["body.giro"])
    place, tree = placer(tracks, bones, n)
    spots = []
    for bone, point in ends:
        turn, at = place(bone)
        spots.append(at + spin(turn, np.array([point[0], -point[1]], float) - tree[bone][1]))
    way, rest = spots[1] - spots[0], tree[second][1] - tree[first][1]
    turn = np.degrees(np.arctan2(way[:, 1], way[:, 0]) - np.arctan2(rest[1], rest[0]))
    for name, spot, sign in ((first, spots[0], 1.0), (second, spots[1], -1.0)):
        pin(tracks, place, tree, name, spot)
        tracks[f"{name}.giro"] = (turn - np.degrees(place(tree[name][0])[0]) + 180.0) % 360.0 - 180.0 + sign * bulge


def pin(tracks, place, tree, name, spot):
    """Sposta l'osso name perche' il suo perno stia in spot (contato dal terreno), qualunque cosa faccia chi lo porta."""
    base, pivot = tree[name]
    turn, at = place(base)
    off = spot - at - spin(turn, pivot - tree[base][1])
    tracks[f"{name}.x"], tracks[f"{name}.y"] = -off[:, 0], off[:, 1]


def bring(tracks, bones, name, bone, point, x=0.0, y=0.0):
    """Porta l'osso name sul punto del disegno point, attaccato a bone, e lo gira con lui; name deve essere figlio del corpo, non di bone: una
    punta che molleggia per conto suo (LOOSE) lo sbalzerebbe lontano. Le luci si disegnano in cima al foglio e si portano al loro posto cosi',
    perche' la vetrina scurisce cio' che nel disegno sta in basso: una scarica disegnata giu' sarebbe grigia."""
    place, tree = placer(tracks, bones, len(tracks["body.giro"]))
    turn, at = place(bone)
    tracks[f"{name}.giro"] = tracks.get(f"{name}.giro", 0.0) + np.degrees(turn - place(tree[name][0])[0])
    pin(tracks, place, tree, name, at + spin(turn, np.array([point[0], -point[1]], float) - tree[bone][1]) + np.array([-x, y]))


def lights(s, text, loop=False):
    """Acceso o spento, senza mezze misure: "0:0 .3:1 .5:0" = acceso da 0,3 a 0,5 secondi."""
    words = [w.split(":") for w in text.split()]
    ts, vs = [float(w[0]) for w in words], [float(w[1]) for w in words]
    if ts[0] > 0:
        ts, vs = [0.0] + ts, [vs[-1] if loop else 0.0] + vs
    now = np.linspace(0, s, len(curve(s, 0.0, loop)))
    return np.array(vs)[np.clip(np.searchsorted(ts, now + 1e-6, side="right") - 1, 0, len(vs) - 1)]


def flicker(values, *beats):
    """Un fulmine non sta mai fermo: dove c'e' (sopra GONE), trema fra le misure date, una per fotogramma o quasi."""
    v = np.asarray(values, float).copy()
    k = (np.arange(len(v)) // 3) % len(beats)
    return np.where(v > GONE + 0.05, v + np.array(beats)[k], v)


GOLDS = ((238, 160, 22), (255, 222, 96), (255, 253, 236))      # un fulmine: fuori oro, dentro bianco


def ribbon(points, wide, ends):
    """Una striscia lungo una riga spezzata, coi gomiti vivi: ends = quanto e' larga lungo la strada, da 0 a 1 ([posti], [larghezze])."""
    p = np.array(points, float)
    way = np.diff(p, axis=0)
    long = np.hypot(*way.T)
    marks = np.unique(np.concatenate([[0], np.cumsum(long) / long.sum(), ends[0]]))
    path = np.stack([np.interp(marks, np.concatenate([[0], np.cumsum(long)]) / long.sum(), p[:, k]) for k in (0, 1)], -1)
    way = np.diff(path, axis=0)
    way /= np.maximum(np.hypot(*way.T), 1e-6)[:, None]
    side = np.stack([-way[:, 1], way[:, 0]], -1)
    mean = np.vstack([side[:1], (side[1:] + side[:-1]) / 2, side[-1:]])
    mean /= np.maximum((mean * mean).sum(-1, keepdims=True), 0.45)      # ai gomiti non si assottiglia
    half = (wide(marks) if callable(wide) else wide * np.interp(marks, *ends))[:, None] / 2
    return [tuple(v) for v in np.vstack([path + mean * half, (path - mean * half)[::-1]])]


def spark(part, points, wide=2.6):
    """Un arco: largo uguale per tutta la strada e a punta ai due capi."""
    for color, more in zip(GOLDS, (3.4, 1.6, 0.0)):
        for k, line in enumerate(points if isinstance(points[0], list) else [points]):
            part.fill(ribbon(line, wide + more, ([0, 0.1, 0.9, 1], [0.12, 1, 1, 0.12]) if k == 0 else ([0, 1], [1, 0.1])), color)
    return part


def bolt_shape(part, line, wide, branches=()):
    """Una saetta piena coi gomiti vivi: nasce a punta, e' larga verso il primo terzo e finisce a punta. branches = rametti piu' sottili
    [(punti, larghezza)], che nascono larghi dentro la saetta e finiscono a punta. Mai un'estremita' tagliata dritta."""
    for color, more in zip(GOLDS, (5.4, 2.8, 0.0)):
        for points, first, whole in [(line, wide, True)] + [(b, w, False) for b, w in branches]:
            if whole:
                width = lambda t, first=first: first * np.interp(t, [0, 0.3, 1], [0, 1, 0]) + more * np.interp(t, [0, 0.15, 0.8, 1], [0.1, 1, 0.8, 0.1])
            else:
                width = lambda t, first=first: first * (1 - t) + more * np.interp(t, [0, 0.6, 1], [1, 0.8, 0.1])
            part.fill(ribbon(points, width, ([0, 1], [1, 1])), color)
    return part


def star(center, long, short, count=4, turn=0.0):
    """Le punte di un luccichio."""
    out = []
    for k in range(count * 2):
        a, r = np.pi * k / count + np.radians(turn), long if k % 2 == 0 else short
        out.append((center[0] + r * np.sin(a), center[1] - r * np.cos(a)))
    return out


def tinted(src, points, how):
    """Un pezzo del disegno ricolorato (la goccia spenta, o abbagliante): how(rgb) torna i colori nuovi."""
    img = src.copy()
    img[..., 3] *= poly_mask(points) > 0.5
    rgb = img[..., :3]
    ink = rgb.max(-1, keepdims=True) < 0.24
    img[..., :3] = np.where(ink, rgb, np.clip(how(rgb), 0, 1))
    return img


def healed(src, holes, skin):
    """Il disegno coi pixel holes rifatti copiando il pezzetto di pelle (skin) piu' vicino: quello che c'era sotto un fulmine."""
    out = src.copy()
    y, x = np.nonzero(holes)
    ky, kx = np.nonzero(skin)
    if len(y) and len(ky):
        for a in range(0, len(y), 400):
            near = ((ky[None] - y[a:a + 400, None]) ** 2 + (kx[None] - x[a:a + 400, None]) ** 2).argmin(1)
            out[y[a:a + 400], x[a:a + 400], :3] = src[ky[near], kx[near], :3]
        out[y, x, 3] = 1.0
    return out


def limb(part, shape, base, tones, ink=7.0):
    """Un'appendice o un'esca dipinta tutta a mano: contorno solo ai lati, colore di base e le sue fasce di luce e d'ombra [(colore, forma)]
    che corrono intere da un capo all'altro. Del disegno resta solo la punta che si illumina: i fulmini ci passavano sopra, e ricucire i
    pezzetti rimasti lasciava scalini e macchie."""
    part.reach(keeps=True, outlined=False, grow=0.0, exact=True).fill(shape, base, ink).fill(shape, base)
    for color, points in tones:
        part.fill(smooth_shape(points), color)
    return part


def repaint(part, src, old, kept, over):
    """Mette l'appendice dipinta nel disegno al posto di quella vera: old = dove stava, kept = la punta che resta quella del disegno,
    over = i fulmini, che sono pezzi loro."""
    new = part.painted()
    here = old & ~over & ~kept
    src[here] = new[here]
    part.take_mask(src, (here | (kept & ~over)) & (src[..., 3] > 0.5))


def switched_off(rgb):
    light = rgb @ np.array([0.35, 0.5, 0.15], np.float32)
    return light[..., None] * np.array([0.60, 0.56, 0.66]) + np.array([0.02, 0.01, 0.05])


def blazing(rgb):
    light = rgb @ np.array([0.35, 0.5, 0.15], np.float32)
    return np.stack([np.ones_like(light), 0.74 + 0.34 * light, 0.2 + 0.95 * light], -1)


def with_the_head(tracks, names=("pupil", "eye_far"), by=("body",)):
    """Lo spostamento di un osso e' contato dal terreno, non dalla testa: a pancia all'aria "in avanti" sarebbe dietro. Qui gli occhi
    lo riprendono col giro della testa (by = le ossa che la girano)."""
    n = len(next(iter(tracks.values())))
    turn = np.radians(sum(np.asarray(tracks.get(f"{b}.giro", np.zeros(n)), float) for b in by))
    for name in names:
        x, y = (np.asarray(tracks.get(f"{name}.{c}", np.zeros(n)), float) for c in "xy")
        tracks[f"{name}.x"], tracks[f"{name}.y"] = x * np.cos(turn) + y * np.sin(turn), y * np.cos(turn) - x * np.sin(turn)
