"""I granchi scultori: gli attrezzi che servono a tutti e tre, e nessun gesto. Un granchio e' un guscio rigido su zampe a segmenti, due chele
che sono mani (braccio a gomito, mano, dito che si apre) e due occhi sui peduncoli. Qui: come si dipinge un segmento nascosto (limb), come lo
segue la maglia senza ammorbidirsi (rigid), la sabbia lavorata fra le chele (ball, sit) e gli ultimi conti (finish)."""

import numpy as np

import rig_ant
import rig_mantis
from rig_core import ellipse, smooth_shape, step
from rig_four import TAU, curve, layers, later, scaled
from rig_moves import keys
from rig_spines import spun, stood

SAND, PALE, OCHRE, UMBER, DUSK = (222, 184, 112), (246, 222, 164), (184, 132, 66), (128, 84, 46), (84, 54, 34)
RUST = (178, 84, 46)
EVEN = 1.4      # chi cresce restando delle stesse proporzioni: largo = EVEN x lungo


# --- Il taglio ---

def capsule(a, b, ra, rb, count=14):
    """Un segmento di zampa: tondo ai due capi, grosso ra in a e rb in b."""
    a, b = np.array(a, float), np.array(b, float)
    way = np.arctan2(*(b - a)[::-1])
    one = [(a[0] + ra * np.cos(t), a[1] + ra * np.sin(t)) for t in np.linspace(way + np.pi / 2, way + 1.5 * np.pi, count)]
    two = [(b[0] + rb * np.cos(t), b[1] + rb * np.sin(t)) for t in np.linspace(way - np.pi / 2, way + np.pi / 2, count)]
    return one + two


def limb(part, a, b, ra, rb, tones, line=2.6):
    """Un segmento nascosto, intero e liscio: contorno, colore, ombra sotto e un filo di luce sopra. tones = (ombra, colore, luce)."""
    a, b = np.array(a, float), np.array(b, float)
    part.fill(capsule(a, b, ra + line * 0.5, rb + line * 0.5), part.ink)
    part.fill(capsule(a, b, ra - line * 0.5, rb - line * 0.5), tones[0])
    way = (b - a) / max(np.hypot(*(b - a)), 1e-6)
    side = np.array([way[1], -way[0]])
    side = side if side[1] < 0 else -side      # la luce viene da sopra
    part.fill(capsule(a + side * 0.16 * ra, b + side * 0.16 * rb, 0.62 * ra, 0.6 * rb), tones[1])
    part.fill(capsule(a + side * 0.4 * ra + way * ra * 0.4, b + side * 0.4 * rb - way * rb * 0.4, 0.16 * ra, 0.14 * rb), tones[2])
    return part


def plate(part, a, b, ra, rb, tones, ring=None, out=1, spike=0.0, line=2.6):
    """Un segmento di braccio o di zampa come quelli del disegno: stretto in a, largo in b, a spigoli, con la faccia in luce, quella in ombra e il
    filo chiaro sullo spigolo. ring = il colore dell'anello all'articolazione; out = da che parte sta l'ombra (e la punta del gomito, spike)."""
    a, b = np.array(a, float), np.array(b, float)
    long = max(np.hypot(*(b - a)), 1e-6)
    way = (b - a) / long
    side = out * np.array([-way[1], way[0]])
    at = lambda s, t: tuple(a + way * s + side * t)

    def body(k):
        return [at(-0.75 * ra + k, -0.5 * ra), at(-0.1 * ra + k * 0.5, -ra + k), at(0.3 * long, -0.94 * ra + k), at(0.72 * long, -0.9 * rb + k), at(long + 0.1 * rb, -rb + k), at(long + 0.6 * rb - k, -0.55 * rb + 0.3 * k),
                at(long + 0.62 * rb - k, 0.4 * rb), at(long + 0.5 * rb - k, rb + spike - k), at(long - 0.3 * rb, rb + 0.2 * spike - k), at(0.62 * long, 0.86 * rb - k), at(0.28 * long, 0.94 * ra - k), at(-0.1 * ra + k * 0.5, ra - k), at(-0.75 * ra + k, 0.5 * ra)]
    part.fill(body(0.0), part.ink)
    part.fill(body(line), tones[0])
    part.fill([at(-0.4 * ra, -ra + line), at(0.3 * long, -0.94 * ra + line), at(0.72 * long, -0.9 * rb + line), at(long, -rb + line), at(long + 0.2 * rb, 0.1 * rb), at(0.5 * long, 0.3 * rb), at(-0.4 * ra, 0.2 * ra)], tones[1])
    part.fill([at(0.12 * long, -ra + line), at(0.3 * long, -0.94 * ra + line), at(0.72 * long, -0.9 * rb + line), at(long - 1.0, -rb + line), at(long - 2.0, -0.42 * rb), at(0.6 * long, -0.5 * rb), at(0.2 * long, -0.55 * ra)], tones[2])
    if ring is not None:
        part.fill([at(long - 0.2 * rb, -rb + line), at(long + 0.1 * rb, -rb + line), at(long + 0.6 * rb - line, -0.55 * rb + 0.8), at(long + 0.62 * rb - line, 0.4 * rb), at(long + 0.5 * rb - line, rb + spike - line), at(long + 0.05 * rb, rb + 0.7 * spike - line), at(long + 0.16 * rb, 0.3 * rb), at(long + 0.1 * rb, -0.4 * rb)], ring)
        part.stroke([at(long - 0.2 * rb, -rb + line), at(long + 0.08 * rb, -0.4 * rb), at(long + 0.14 * rb, 0.3 * rb), at(long, rb + 0.5 * spike - line)], 0.6 * line, tones[0])
    return part


def talon(part, a, b, ra, tones, bow=0.16, out=1, line=2.6):
    """L'ultimo segmento di una zampa: un artiglio che si stringe fino alla punta e si curva (bow, verso out)."""
    a, b = np.array(a, float), np.array(b, float)
    long = np.hypot(*(b - a))
    way = (b - a) / long
    side = out * np.array([-way[1], way[0]])
    mid = lambda s: a + way * s * long + side * bow * long * 4 * s * (1 - s)

    def body(k):
        wide = lambda s: max(ra * (1 - s) ** 0.75 + 0.7 - k, 0.15)
        up = [tuple(mid(s) + side * wide(s)) for s in np.linspace(0, 1, 14)]
        down = [tuple(mid(s) - side * wide(s)) for s in np.linspace(1, 0, 14)]
        return [tuple(mid(0) - way * (0.7 * ra - k) + side * 0.4 * ra)] + up + down + [tuple(mid(0) - way * (0.7 * ra - k) - side * 0.4 * ra)]
    part.fill(body(0.0), part.ink)
    part.fill(body(line * 0.85), tones[0])
    lit = [tuple(mid(s) + side * max(ra * (1 - s) ** 0.75 - line, 0.1)) for s in np.linspace(0.0, 0.8, 10)]
    part.fill(lit + [tuple(mid(s)) for s in np.linspace(0.8, 0.0, 10)], tones[1])
    part.fill(lit[:8] + [tuple(mid(s) + side * 0.45 * ra * (1 - s)) for s in np.linspace(0.62, 0.0, 8)], tones[2])
    return part


def rigid(part, w, joints, soft=1.6):
    """Segmenti duri: ogni punto e' di un osso solo, e si piega soltanto sulla riga della giuntura.
    joints = [(punto della giuntura, verso in cui continua la zampa)], una in meno delle ossa."""
    left = np.ones(len(w.x))
    for bone, joint in zip(part.bones, list(joints) + [None]):
        if joint is None:
            w.put(bone, left)
            break
        (x, y), (dx, dy) = joint
        past = step(-soft, soft, ((w.x - x) * dx + (w.y - y) * dy) / np.hypot(dx, dy))
        w.put(bone, left * (1 - past))
        left = left * past
    return w


def eyelid(part, x, y, wide, tall, tones, at=0.62, line=2.4, ink=(14, 8, 6)):
    """La palpebra: la pelle del peduncolo, tonda come l'occhio, piu' scura in basso; chiusa lascia una riga sola, quasi dritta."""
    part.fill(ellipse(x, y, wide, tall), tones[0])
    part.fill(ellipse(x - 0.06 * wide, y - 0.14 * tall, 0.86 * wide, 0.8 * tall), tones[1])
    part.fill(ellipse(x - 0.2 * wide, y - 0.42 * tall, 0.46 * wide, 0.32 * tall), tones[2])
    low = y - tall + 2 * tall * at
    half = wide * np.sqrt(max(1 - ((low - y) / tall) ** 2, 0.0)) * 0.84
    part.stroke([(x - half, low - 0.3), (x, low + 0.5), (x + half, low - 0.3)], line, ink)
    return part


# --- I gesti ---

def eyes(near, far=None, late=0.0, bend=1.0):
    """I due occhi, ognuno col suo peduncolo: + = in avanti. bend = quanto la palla va oltre lo stelo."""
    far = near if far is None else far
    made = {}
    for side, how in (("near", near), ("far", far)):
        how = rig_mantis.later_any(how, late) if side == "far" and late else how
        made[f"eye_{side}"] = how
        made[f"ball_{side}"] = [times(one, bend) for one in how] if isinstance(how, list) else times(how, bend)
    return made


def times(how, much):
    """Una riga, una funzione del giro o un numero, piu' forte o al contrario."""
    if isinstance(how, list):
        return [times(one, much) for one in how]
    if callable(how):
        return lambda p: much * how(p)
    return scaled(how, much) if isinstance(how, str) else how * much


def shy(how):
    """Gli occhi che rientrano nel guscio: 1 = il peduncolo e' tutto dentro, resta fuori la palla."""
    return {f"eye_{side}_lungo": times(how, -0.5) for side in ("near", "far")}


def paw(foot, x="0:0", y="0:0", g="0:0", grip=None):
    """Una chela: dove va (x avanti, y in su, dal posto del disegno), quanto e' girata (- = le dita vanno in avanti e in su, + = indietro)
    e quanto e' aperta (grip, gradi: 0 = come nel disegno, - = piu' chiusa). Il dito vicino si apre in avanti, quello lontano dall'altra parte."""
    made = {f"{foot}_x": x, f"{foot}_y": y, f"{foot}_g": g}
    if grip is not None:
        made["nip_near" if foot == "fn" else "nip_far"] = times(grip, -1.0 if foot == "fn" else 1.0)
    return made


def lines(clip, how):
    """Una riga di momenti, tenuta ferma prima e dopo (non torna a zero da se')."""
    n = len(np.asarray(clip["tracks"]["body.y"]))
    if isinstance(how, np.ndarray):
        return how
    points = [tuple(float(v) for v in word.split(":")) for word in how.split()]
    s = clip["seconds"]
    if points[0][0] > 0:
        points.insert(0, (0.0, points[0][1]))
    if points[-1][0] < s:
        points.append((s, points[-1][1]))
    return keys(s, points)[:n]


def settle(clip, bones, name, x, y, giro="0:0", size="0:1", shown=None, scale=1.0):
    """Una cosa di sabbia nel mondo, non attaccata al corpo: x, y = dove sta il suo perno (come nel disegno: x a destra, y in giu'), giro =
    i gradi, size = quanto e' grande (1 = la sua misura vera), scale = quanto e' stata dipinta piu' piccola, shown = [(da, a)] quando si vede."""
    t = clip["tracks"]
    n = len(np.asarray(t["body.y"]))
    X, Y, G, S = (lines(clip, how) for how in (x, y, giro, size))
    pivot, at, turn, big = stood([b for b in bones if b[0] in ("body", name)], {k: v for k, v in t.items() if k.split(".")[0] == "body"})
    home = at["body"] + spun((pivot[name] - pivot["body"]) * big["body"], turn["body"])
    t[f"{name}.x"], t[f"{name}.y"] = home[:, 0] - X, (256.0 - Y) - home[:, 1]
    t[f"{name}.giro"] = G - turn["body"]
    real = np.maximum(S, 0.02) / scale
    t[f"{name}.lungo"], t[f"{name}.largo"] = real - 1, EVEN * (real - 1)
    sec = np.linspace(0, clip["seconds"], n)
    on = np.zeros(n, bool)
    for a, b in shown or [(-1.0, clip["seconds"] + 1)]:
        on |= (sec >= a - 1e-6) & (sec <= b + 1e-6)
    t[f"{name}.via"] = np.where(on, 0.0, 1.0)
    return clip


def stretched(clip, name, long=None, wide=None):
    """Dopo settle: la schiaccia o la allunga (quanto in piu', riga di momenti)."""
    t = clip["tracks"]
    a, b = 1 + t[f"{name}.lungo"], 1 - 0.4 * t[f"{name}.lungo"] + t[f"{name}.largo"]
    a = a * (1 + (lines(clip, long) if long else 0.0))
    b = b * (1 + (lines(clip, wide) if wide else 0.0))
    t[f"{name}.lungo"], t[f"{name}.largo"] = a - 1, b - 1 + 0.4 * (a - 1)
    return clip


def put_away(made, bones, names):
    """Dove non servono, le cose di sabbia sono spente; e restano ferme in mezzo, perche' anche spente contano come punti della figura."""
    for clip in made.values():
        for name in names:
            if f"{name}.via" not in clip["tracks"]:
                settle(clip, bones, name, "0:128", "0:190", size="0:.02", shown=[(-2.0, -1.0)])
    return made


def sinking(write, say):
    """Chi scrive i momenti (vedi rig_ant.say) e si segna quanto scendono le chele: nel disegno stanno ritte sulle dita, e per posarle stese la
    mano deve andare piu' giu' di dove sta un piede, cosa che chi scrive le zampe non lascia fare. Ritorna (do, segnati)."""
    sinks = {}

    def do(title, *parts, **how):
        for part in parts:
            for key, line in (part.items() if isinstance(part, dict) else ()):
                if key in ("fn_y", "ff_y") and isinstance(line, str) and ":-" in line:
                    sinks.setdefault(title, {})[key[:2]] = line
        say(write, title, *parts, **how)
    return do, sinks


def carried(shell, clip, foot, point):
    """Dove sta adesso un punto della mano (dato nel disegno): x del disegno, e quota da terra."""
    t = clip["tracks"]
    P = shell.at[f"{foot}3"]
    spin = np.radians(np.asarray(t[f"{foot}.giro"], float))
    dx, dy = point[0] - P[0], 256.0 - point[1] - P[1]
    return P[0] - np.asarray(t[f"{foot}.x"], float) + dx * np.cos(spin) - dy * np.sin(spin), P[1] + np.asarray(t[f"{foot}.y"], float) + dx * np.sin(spin) + dy * np.cos(spin)


def in_front(shell, clip, foot, rim, front, soften=(5.0, 20.0)):
    """La chela alzata non va mai sopra il guscio: il braccio esce da sotto l'orlo, e il polso deve restarne fuori, davanti. rim = due punti dell'orlo
    (davanti, dietro) nel disegno; front = il polso non sale sopra questa riga. Chi la alza la porta percio' avanti, sopra il muso."""
    t = clip["tracks"]
    bx, by, turn, _ = shell.pose(clip)["body"]
    P, C = shell.at[f"{foot}3"], shell.at["body"]
    spin = np.radians(-turn)
    dx, dy = P[0] - np.asarray(t[f"{foot}.x"], float) - bx, P[1] + np.asarray(t[f"{foot}.y"], float) - by
    x, y = C[0] + dx * np.cos(spin) - dy * np.sin(spin), 256.0 - (C[1] + dx * np.sin(spin) + dy * np.cos(spin))
    much = step(*soften, (256.0 - P[1]) - y)
    (ax, ay), (cx, cy) = rim
    long = np.hypot(cx - ax, cy - ay)
    nx, ny = -(cy - ay) / long, (cx - ax) / long      # verso fuori: avanti e in giu'
    less = np.maximum(7.0 - ((x - ax) * nx + (y - ay) * ny), 0.0) * much
    push = less / (nx * -0.97 + ny * 0.24)
    x2, y2 = x - 0.97 * push, y + 0.24 * push
    y2 = y2 + much * np.maximum(front - y2, 0.0)
    mx, my = x2 - x, -(y2 - y)
    spin = np.radians(turn)
    t[f"{foot}.x"] = np.asarray(t[f"{foot}.x"], float) - rig_mantis.soft(mx * np.cos(spin) - my * np.sin(spin), 1.0, clip["loop"])
    t[f"{foot}.y"] = np.asarray(t[f"{foot}.y"], float) + rig_mantis.soft(mx * np.sin(spin) + my * np.cos(spin), 1.0, clip["loop"])
    return clip


def finish(clip, shell, hull, legs, lids, when=None, above=None, most=1.2, top=1.34, floor=2.0, sinks=None, rim=None, front=0.0, tips=None, bent=None, clear=-1.0):
    """Gli ultimi conti di ogni momento: il guscio non finisce sotto terra (when = 1 dove ci poggia sopra), nessun piede sotto terra ne' tirato
    troppo, palpebre tonde. above = quanto sta su da terra dove when e' 1."""
    t = clip["tracks"]
    n = len(np.asarray(t["body.y"]))
    high = None if above is None else np.interp(np.linspace(0, clip["seconds"], n), *zip(*above))
    rig_ant.touch(shell, clip, hull, when, floor=floor, above=high)
    for upper, *_ in legs:
        foot = upper[:-1]
        t[f"{foot}.y"] = np.maximum(np.asarray(t[f"{foot}.y"], float), 0.0)
        if sinks and foot in sinks:
            t[f"{foot}.y"] = t[f"{foot}.y"] + np.minimum(lines(clip, sinks[foot]), 0.0)
    if rim is not None:
        in_front(shell, clip, "fn", rim, front)
    rig_mantis.tie(shell, clip, [one for one in legs if bent is None or one[0] not in ("fn1", "ff1")], most, top)
    for foot, much in zip(("fn1", "ff1"), bent or ()):
        rig_mantis.tie(shell, clip, [one for one in legs if one[0] == foot], much, much + 0.05)      # le braccia non si allungano, restano piegate: per alzarle di piu' si alza il corpo
    for foot, points in (tips or {}).items():      # le dita non entrano nel terreno
        for _ in range(3):      # piu' volte: la sfumatura mangia la punta di ogni correzione
            low = np.min([carried(shell, clip, foot, p)[1] for p in points], axis=0)
            t[f"{foot}.y"] = np.asarray(t[f"{foot}.y"], float) + rig_mantis.soft(np.maximum(clear - low, 0.0), 0.8, clip["loop"])
    return rig_mantis.round_lids(clip, lids)


# --- La sabbia ---

def ball(part, x, y, r, ink=(70, 42, 26)):
    """La palla di sabbia: soda, coi toni a bande e la spirale dello scultore."""
    part.fill(ellipse(x, y, r, r), ink)
    inside = max(0.9 * r, r - 2.2)      # il contorno resta di un quadretto anche nella palla grande
    part.fill(ellipse(x, y, inside, inside), OCHRE)
    part.fill(ellipse(x - 0.09 * r, y - 0.11 * r, 0.77 * r, 0.76 * r), SAND)
    part.fill(ellipse(x - 0.3 * r, y - 0.38 * r, 0.34 * r, 0.27 * r), PALE)
    if r > 24:      # da vicino si vedono gli strati
        for k in (0.34, 0.6):
            part.stroke([(x + r * u, y + r * (k + 0.12 * np.sin(4 * u + 9 * k))) for u in np.linspace(-0.82 + 0.5 * (k > 0.5), 0.8 - 0.42 * (k > 0.5), 24)], 0.05 * r, OCHRE)
    spiral(part, x - 0.02 * r, y + 0.06 * r, 0.56 * r, 0.17 * r if r <= 24 else 0.13 * r, RUST)
    return part


def spiral(part, x, y, r, thick, color, turns=1.75, start=0.4):
    part.stroke([(x + r * u * np.cos(TAU * turns * u + start), y + r * u * np.sin(TAU * turns * u + start)) for u in np.linspace(0.12, 1, 60)], thick, color)
    return part


def heap(part, x, y, wide, tall, ink=(70, 42, 26)):
    """Il mucchietto ancora da lavorare: basso e a gobbe."""
    hump = lambda k: smooth_shape([(x - 0.66 * k * wide, y + 0.9 * k * tall), (x - 0.98 * k * wide, y + 0.5 * k * tall), (x - 0.86 * k * wide, y - 0.1 * k * tall), (x - 0.4 * k * wide, y - 0.84 * k * tall), (x + 0.12 * k * wide, y - 0.96 * k * tall), (x + 0.6 * k * wide, y - 0.62 * k * tall), (x + 0.94 * k * wide, y + 0.2 * k * tall), (x + 0.94 * k * wide, y + 0.6 * k * tall), (x + 0.62 * k * wide, y + 0.94 * k * tall), (x, y + 1.06 * k * tall)])
    part.fill(hump(1.0), ink)
    part.fill(hump(0.85 if tall < 15 else 1 - 2.2 / tall), OCHRE)
    part.fill([(a - 0.07 * wide, b - 0.06 * tall) for a, b in hump(0.62)], SAND)
    part.fill(ellipse(x - 0.14 * wide, y + 0.02 * tall, 0.24 * wide, 0.2 * tall), PALE)
    if tall >= 15:
        spiral(part, x + 0.14 * wide, y + 0.2 * tall, 0.46 * tall, 0.13 * tall, RUST)
    return part


def cloud(part, x, y, r, ink=UMBER):
    """Lo sbuffo di polvere: una nuvola sola, bassa e larga."""
    lobes = [(-0.62, 0.22, 0.38), (-0.26, -0.12, 0.46), (0.2, -0.2, 0.48), (0.62, 0.16, 0.4), (0.0, 0.26, 0.5)]
    for k, color in ((1.0, ink), (0.8 if r < 30 else 1 - 2.0 / (0.46 * r), OCHRE), (0.6 if r < 30 else 0.72, SAND)):
        for dx, dy, s in lobes:
            part.fill(ellipse(x + dx * r - (1 - k) * 0.2 * r, y + dy * r - (1 - k) * 0.24 * r, s * r * k, s * r * k), color)
    part.fill(ellipse(x - 0.2 * r, y - 0.28 * r, 0.24 * r, 0.16 * r), PALE)
    if r >= 30:      # i riccioli della polvere
        for dx, dy, s, way in ((-0.62, 0.2, 0.2, 1), (0.24, -0.2, 0.26, -1), (0.64, 0.16, 0.19, 1), (-0.08, 0.3, 0.2, -1)):
            part.stroke([(x + r * (dx + way * s * u * np.cos(TAU * 1.2 * u)), y + r * (dy + s * u * np.sin(TAU * 1.2 * u))) for u in np.linspace(0.15, 1, 40)], 1.8, OCHRE)
    return part


def spurt(part, x, y, wide, tall, ink=UMBER):
    """Lo schizzo: una forma sola, un'ondata di sabbia che nasce in (x, y), a terra, e si butta in avanti (a sinistra) col ricciolo in cima."""
    at = lambda points: [(x - wide * u, y - tall * v) for u, v in points]
    wave = [(-0.1, 0.0), (-0.12, 0.2), (0.0, 0.46), (0.16, 0.72), (0.38, 0.93), (0.62, 1.0), (0.82, 0.92), (0.95, 0.74), (0.97, 0.56), (0.9, 0.42), (0.86, 0.56), (0.76, 0.66), (0.64, 0.66), (0.56, 0.56), (0.55, 0.42), (0.64, 0.28), (0.8, 0.18), (1.0, 0.13), (1.06, 0.05), (0.96, -0.01), (0.5, -0.03)]
    inner = [(-0.07, 0.03), (-0.08, 0.2), (0.03, 0.44), (0.19, 0.69), (0.4, 0.885), (0.62, 0.95), (0.8, 0.875), (0.91, 0.73), (0.93, 0.62), (0.87, 0.66), (0.77, 0.72), (0.62, 0.72), (0.52, 0.6), (0.5, 0.42), (0.6, 0.24), (0.77, 0.13), (0.94, 0.08), (0.9, 0.035), (0.5, 0.01)]
    sunny = [(-0.02, 0.24), (0.06, 0.44), (0.22, 0.66), (0.42, 0.83), (0.62, 0.89), (0.78, 0.83), (0.62, 0.8), (0.46, 0.68), (0.4, 0.5), (0.42, 0.34), (0.5, 0.2), (0.62, 0.11), (0.4, 0.07), (0.14, 0.07), (0.0, 0.12)]
    part.fill(smooth_shape(at(wave)), ink)
    part.fill(smooth_shape(at(inner)), OCHRE)
    part.fill(smooth_shape(at(sunny)), SAND)
    part.stroke(at([(0.08, 0.4), (0.22, 0.61), (0.4, 0.77), (0.58, 0.845)]), 4.4, PALE)
    part.stroke(at([(0.08, 0.14), (0.16, 0.34), (0.3, 0.5)]), 2.2, OCHRE)
    part.stroke(at([(0.22, 0.12), (0.28, 0.26), (0.37, 0.38)]), 2.2, OCHRE)
    return part


def brick(part, x, y, wide, tall, ink=(70, 42, 26)):
    """Il mattone di sabbia pressata: un blocco squadrato con gli spigoli mangiati, la luce sopra e il segno dello scultore."""
    def slab(dx, dy, up=0.0):
        return [(x - wide + dx + 2.4, y - tall + dy + up), (x + wide - dx - 3.2, y - tall + dy + up), (x + wide - dx, y - tall + dy + 3.0 + up), (x + wide - dx, y + tall - dy - 2.4), (x + wide - dx - 2.6, y + tall - dy), (x - wide + dx + 3.4, y + tall - dy), (x - wide + dx, y + tall - dy - 3.0), (x - wide + dx, y - tall + dy + 2.6 + up)]
    part.fill(slab(0, 0), ink)
    part.fill(slab(2.4, 2.4), OCHRE)
    part.fill([(a - 0.6, b - 1.2) for a, b in slab(4.0, 4.4)], SAND)
    part.fill([(x - wide + 4, y - tall + 2.6), (x + wide - 5, y - tall + 2.6), (x + wide - 8, y - tall + 5.8), (x - wide + 5, y - tall + 5.8)], PALE)
    spiral(part, x, y + 1.0, 0.6 * tall, 0.2 * tall, RUST)
    return part


def carry(clip, foot, x, y, g, grip=None):
    """In un passo (vedi gait) una chela non cammina: sta per aria dove le si dice. Righe, numeri o funzioni del giro."""
    t = clip["tracks"]
    n = len(np.asarray(t["body.y"]))

    def read(how):
        if isinstance(how, list):
            return sum(read(one) for one in how)
        if callable(how):
            return np.asarray(how(np.linspace(0, 1, n)), float)
        return lines(clip, how) if isinstance(how, str) else np.full(n, float(how))
    t[f"{foot}.x"], t[f"{foot}.y"], t[f"{foot}.giro"] = read(x), np.maximum(read(y), 0.0), read(g)
    if grip is not None:
        t["nip_near.giro" if foot == "fn" else "nip_far.giro"] = read(grip) * (-1.0 if foot == "fn" else 1.0)
    return clip
