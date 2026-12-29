"""Cose comuni ai tre elefanti d'argilla: la pulizia del disegno, l'ombra nera dietro un braccio, e la mano che si posa a terra."""

import numpy as np

LONGEST = 1.22


def unblue(src):
    """Le lineette blu rimaste nelle ombre dell'argilla prendono il marrone che hanno accanto."""
    from rig_core import nearest
    rgb = src[..., :3]
    whole = src[..., 3] > 0.05
    blue = whole & (rgb[..., 2] > rgb[..., 0] * 0.42) & (rgb.max(-1) > 0.1) & (rgb.max(-1) < 0.6)
    clean = whole & ~blue & (rgb[..., 0] > 0.3)
    dy, dx, _ = nearest(clean)
    ys, xs = np.nonzero(blue)
    src[ys, xs, :3] = rgb[ys + dy[ys, xs], xs + dx[ys, xs]]


def wider(points, much):
    """Una forma allargata: serve al bordo nero dietro un braccio, che si vede solo quando il braccio esce dal corpo."""
    p = np.array(points, float)
    before, after = np.roll(p, 1, 0), np.roll(p, -1, 0)
    way = (after - before) / np.maximum(np.hypot(*(after - before).T), 1e-6)[:, None]
    out = np.stack([way[:, 1], -way[:, 0]], 1)
    area = np.sum(p[:, 0] * after[:, 1] - after[:, 0] * p[:, 1])
    return [tuple(q) for q in p + out * much * np.sign(area)]


def rim(name, bones, *shapes, ink=(3, 1, 0)):
    """Una sagoma tutta nera che sta dietro: da fermo non si vede, e quando un pezzo si scosta da un altro il bordo c'e' gia', tondo e grosso."""
    from rig_core import Part
    part = Part(name, bones, 1.0, ink).reach(outlined=False)
    for shape in shapes:
        part.fill(shape, ink)
    return part


def give(src, giver, taker, points, dark=None):
    """Dentro una forma, i pixel di un pezzo passano a un altro (dark = solo quelli piu' scuri di cosi')."""
    from rig_core import poly_mask
    spot = (poly_mask(points) > 0.5) & (giver.real[..., 3] > 0.5)
    if dark is not None:
        spot &= src[..., :3].max(-1) < dark
    giver.real[..., 3] *= ~spot
    taker.take_mask(src, spot)


def same_turn(clip, other, bone):
    """Un braccio che ha fatto un giro intero cadendo si rialza da li', senza rifarlo all'indietro."""
    track = f"{bone}.giro"
    turns = 360.0 * np.round(np.asarray(other["tracks"][track])[-1] / 360.0)
    lead = np.asarray(clip["tracks"][track], float)
    clip["tracks"][track] = lead - turns * np.clip(lead / np.asarray(other["tracks"][track])[-1], 0, 1)


def carried(tracks, bones, name, point):
    """Dove finisce un punto portato da un osso, e di quanto e' girato quell'osso, a ogni istante (coordinate del disegno).
    Gli stessi conti di RigBody: chi si allunga sposta da dove partono le ossa sue, ma non le allunga."""
    bone = {b[0]: (b[1], np.array(b[2], float)) for b in bones}
    n = len(tracks["body.y"])
    get = lambda key: np.asarray(tracks[key], float) if key in tracks else np.zeros(n)
    chain = [name]
    while bone[chain[0]][0] is not None:
        chain.insert(0, bone[chain[0]][0])
    x, y, turn = np.full(n, bone[chain[0]][1][0]), np.full(n, bone[chain[0]][1][1]), np.zeros(n)
    for k, one in enumerate(chain):
        x, y, turn = x - get(f"{one}.x"), y - get(f"{one}.y"), turn + get(f"{one}.giro")
        to = np.array(point, float) if one == name else bone[chain[k + 1]][1]
        dx = (to[0] - bone[one][1][0]) * (1 - 0.4 * get(f"{one}.lungo") + get(f"{one}.largo"))
        dy = (to[1] - bone[one][1][1]) * (1 + get(f"{one}.lungo"))
        g = np.radians(turn)
        x, y = x + dx * np.cos(g) + dy * np.sin(g), y - dx * np.sin(g) + dy * np.cos(g)
    return x, y, turn


def plant(clip, bones, arm, fore, high, hold=1.0, floor=231.0, elbow=1.0, tilt=0.0):
    """La mano dove serve, comunque si muova il corpo: arm = le tre ossa del braccio; fore = quanto sta piu' avanti che nel disegno;
    high = quanto sta alta da terra (0 = nocche a terra); hold = quanto comanda la mano (0 = il braccio fa quello che dicono i suoi giri);
    floor = dov'e' il polso quando le nocche toccano terra; elbow = da che parte piega il gomito; tilt = il giro della mano.
    Tutti possono essere una riga di momenti, un numero o una funzione del giro. Se la mano e' lontana il braccio si allunga un po', e oltre LONGEST si stacca da terra."""
    from rig_four import curve
    t, s, loop = clip["tracks"], clip["seconds"], clip["loop"]
    bone = {b[0]: (b[1], np.array(b[2], float), np.array(b[3], float)) for b in bones}
    n = len(t["body.y"])
    fore, high, hold, tilt = (np.resize(curve(s, v, loop), n) for v in (fore, high, hold, tilt))
    first, second, hand = (bone[name][1] for name in arm)
    sx, sy, turn = carried(t, bones, bone[arm[0]][0], first)
    wx, wy = hand[0] - fore, floor - high
    a, b = np.hypot(*(second - first)), np.hypot(*(hand - second))
    far = np.maximum(np.hypot(wx - sx, wy - sy), 12.0)
    longer = np.clip(far / ((a + b) * 0.985), 1.0, LONGEST)
    a, b = a * longer, b * longer
    far = np.minimum(far, (a + b) * 0.999)
    far = np.maximum(far, np.abs(a - b) + 1.0)
    bend = np.arccos(np.clip((a * a + far * far - b * b) / (2 * a * far), -1, 1))
    angle = lambda dx, dy: np.arctan2(-dy, dx)
    to = angle(wx - sx, wy - sy) + elbow * bend
    ex, ey = sx + a * np.cos(to), sy - a * np.sin(to)
    down = angle(wx - ex, wy - ey)
    near = lambda v, aim: aim + (v - aim + 180.0) % 360.0 - 180.0
    get = lambda key: np.asarray(t[key], float) if key in t else np.zeros(n)
    was = [get(f"{name}.giro") for name in arm]
    one = near(np.degrees(to - angle(*(second - first))) - turn, 0.0 * was[0] - 30.0)
    two = near(np.degrees(down - angle(*(hand - second))) - turn - one, 0.0)
    three = near(tilt - turn - one - two, 0.0)
    for name, old, new in zip(arm, was, (one, two, three)):
        t[f"{name}.giro"] = old * (1 - hold) + new * hold
    for name in arm[:2]:
        t[f"{name}.lungo"] = get(f"{name}.lungo") * (1 - hold) + (longer - 1) * hold
    return clip


def settle(clip, bones, points, bone="seat", floor=246.0):
    """Chi si rovescia resta appoggiato: l'osso che porta la figura sale o scende finche' il punto piu' basso tocca (points = [(osso, punto)])."""
    t = clip["tracks"]
    low = np.max([carried(t, bones, name, p)[1] for name, p in points], 0)
    need = np.maximum(low - floor, 0.0)
    need = np.convolve(np.pad(need, 2, mode="edge"), np.ones(5) / 5, "valid")
    t[f"{bone}.y"] = np.asarray(t.get(f"{bone}.y", np.zeros(len(low))), float) + need
    return clip
