"""Le planarie, la parte comune ai tre stadi. Sono tutte pelle: niente giunture, il corpo e' un pezzo solo che si tira e si schiaccia come
gomma, e sotto ha una pianta fatta di tante ossa in fila (le suole) che restano dov'e' il terreno mentre lui si muove, o ci fanno
correre un'onda. Qui stanno i tagli, gli occhi, la pianta e il conto che tiene tutto sopra terra. I gesti stanno in un file a testa."""

import numpy as np

import rig_squid
from rig_core import RES, SIDE, Part, Weights, creep, curve as through, ellipse, grid, near_to, nearest, poly_mask, spread, step
from rig_four import TAU, Four, act, curve, follow, layers
from rig_moves import RATE, keys, paw
from rig_spines import spun, stood

times = rig_squid.times


# --- I pezzi ---

def own(name, bones, ink=(0, 0, 0), block=1.0):
    """Un pezzo che si prende solo quello che dice la ricetta; la parte nascosta e' un disegno pronto (under)."""
    return Part(name, bones, block, ink).reach(keeps=True, grow=0.0, outlined=False)


def fill_from(src, hole, good=None, soft=1.5):
    """Il disegno con una zona rifatta: ogni punto prende il colore pulito piu' vicino, poi si smussa un poco."""
    out = src.copy()
    clean = (src[..., 3] > 0.5) & ~hole if good is None else good & ~hole
    dy, dx, _ = nearest(clean)
    ys, xs = np.nonzero(hole)
    out[ys, xs, :3] = src[ys + dy[ys, xs], xs + dx[ys, xs], :3]
    for _ in range(int(soft * RES * 2)):
        wide = sum(np.roll(out[..., :3], s, a) for s, a in ((1, 0), (-1, 0), (1, 1), (-1, 1))) / 4
        out[hole, :3] = wide[hole]
    out[hole, 3] = 1.0
    return out


def blend(src, hole, rows=True):
    """Una zona rifatta sfumando da un bordo all'altro, colonna per colonna (rows) o riga per riga."""
    out = src.copy()
    a = out if rows else out.transpose(1, 0, 2)
    h = hole if rows else hole.T
    for x in np.nonzero(h.any(0))[0]:
        ys = np.nonzero(h[:, x])[0]
        for run in np.split(ys, np.nonzero(np.diff(ys) > 1)[0] + 1):
            p, q = max(run[0] - 1, 0), min(run[-1] + 1, SIDE - 1)
            t = ((run - p) / (q - p))[:, None]
            t = np.round(t * 5) / 5
            a[run, x, :3] = a[p, x, :3] * (1 - t) + a[q, x, :3] * t
    out[hole, 3] = 1.0
    return out


def under(part, image, mask):
    part.under = image.copy()
    part.under[..., 3] = mask.astype(np.float32)
    return part


def inside(points):
    return poly_mask(points) > 0.5


def disc(cx, cy, rx, ry=None):
    x, y = grid()
    return np.hypot((x - cx) / rx, (y - cy) / (ry or rx)) <= 1.0


def green(src):
    rgb = src[..., :3]
    return (rgb[..., 1] > 0.34) & (rgb[..., 1] > rgb[..., 0] * 1.12) & (src[..., 3] > 0.5)


def closed(name, cx, cy, rx, ry, meet, top, low, ink, light=None, line=3.4, sag=1.2, cheek=None):
    """La palpebra in due pezzi, tonda come l'occhio: quella di sopra scende con la sua riga quasi dritta (a quota meet), quella di
    sotto le va incontro. top e low = i colori; light = un riflesso; cheek = una fascia piu' scura sotto la riga di sotto."""
    up = Part(f"lid_{name}", [f"lid_{name}"], 1.0, ink)
    up.fill(rig_squid.cap(cx, cy, rx, ry, meet), top)
    if light:
        up.fill(ellipse(cx - rx * 0.25, cy - ry * 0.52, rx * 0.42, ry * 0.17), light)
    half = rx * np.sqrt(max(1 - ((meet - cy) / ry) ** 2, 0.05)) - 1.0
    up.stroke(through([(cx - half, meet - sag), (cx - half * 0.5, meet - sag * 0.2), (cx, meet), (cx + half * 0.5, meet - sag * 0.2), (cx + half, meet - sag)], 6), line)
    down = Part(f"lid_low_{name}", [f"lid_low_{name}"], 1.0, ink)
    down.fill(rig_squid.cup(cx, cy, rx, ry, meet - 2.0), low)
    if cheek:
        down.fill(rig_squid.cup(cx, cy, rx, ry, cy + ry * 0.62), cheek)
    return down, up


def lid_bones(name, parent, cx, cy, ry, meet):
    return [(f"lid_{name}", parent, (cx, cy - ry), (cx, meet)), (f"lid_low_{name}", parent, (cx, cy + ry), (cx, meet - 2))]


def bubble(part, cx, cy, r, skin, light, dark, ink):
    """Una bolla sola, gommosa: contorno, mezzaluna scura sotto, riflesso grande e uno piccolo."""
    part.fill(ellipse(cx, cy, r, r), dark, line=4.6)
    part.fill(ellipse(cx - r * 0.08, cy - r * 0.1, r * 0.84, r * 0.83), skin)
    part.fill(ellipse(cx - r * 0.36, cy - r * 0.42, r * 0.3, r * 0.2), light)
    part.fill(ellipse(cx + r * 0.36, cy + r * 0.4, r * 0.12, r * 0.09), light)
    return part


def surge(part, cx, cy, radius, thick, half, ink, mid, light, dark, bend=0.72):
    """Un'ondata sola, a falce: grossa in mezzo, sottile alle punte, con la pancia verso il muso. half = mezza apertura in gradi."""
    a, u = np.radians(np.linspace(180 - half, 180 + half, 60)), np.linspace(-1, 1, 60)

    def arc(share):
        d = thick * share * (1 - u ** 4)
        return [(cx + (radius - k) * bend * np.cos(t), cy + (radius - 0.25 * k) * np.sin(t)) for t, k in zip(a, d)]
    part.fill(arc(0.0) + arc(1.8)[::-1], dark, line=5.0)
    part.fill(arc(0.14)[5:55] + arc(1.25)[5:55][::-1], mid)
    part.fill(arc(0.3)[9:51] + arc(0.62)[9:51][::-1], light)
    return part


# --- La pianta ---

class Worm(Four):
    """soles = {suola: dove sta (x, y)}; middle = il mezzo attorno a cui rotola; hip = il perno di dietro (rear), shoulder = quello davanti (dive)."""

    def __init__(self, bones, middle, hip, shoulder, **how):
        super().__init__(bones, middle=middle, hip=hip, shoulder=shoulder, **how)
        self.soles = {b[0]: np.array(b[2], float) for b in bones if b[0].startswith("sole")}
        self.all = bones


def do_with(r, made, when):
    """Dove si scrivono i momenti: come rig_four.book, ma con la pianta. carry = quanto le suole seguono il corpo (0 = piantate, 1 = in aria con lui)."""
    def do(title, s=None, loop=False, carry=0.0, soles=None, **how):
        seconds, beats = when.get(title, (s, None))
        clip = act(r, s or seconds, beats, loop, **how)
        clip["carry"] = np.clip(curve(clip["seconds"], carry, loop), 0, 1)
        made[title] = clip
        for name, tracks in (soles or {}).items():
            for what, line in tracks.items():
                key = f"{name}.{what}"
                clip["tracks"][key] = clip["tracks"].get(key, 0.0) + curve(clip["seconds"], line, loop)
        return clip
    return do


def ripple(r, much, turns, lengths, lift=0.0, slide=0.0):
    """Un'onda che corre lungo la pianta, da davanti a dietro: much = quanto si alza, turns = quante ne passano in un giro, lengths = quante ce ne
    stanno sotto di lui; slide = quanto ogni suola va avanti e indietro. Torna le tracce delle suole."""
    xs = [p[0] for p in r.soles.values()]
    a, b = min(xs), max(xs)
    made = {}
    for name, p in r.soles.items():
        u = (p[0] - a) / (b - a) * lengths
        made[name] = {"y": lambda q, u=u: lift + much * (0.5 - 0.5 * np.cos(TAU * (turns * q - u))), "x": lambda q, u=u: slide * np.sin(TAU * (turns * q - u))}
    return made


def paws(r, clip, starts, ground, stride_, high, curl=10.0, late=0.8, ahead=0.0):
    """Le suole che fanno un passo a testa: a terra vanno indietro quanto il corpo avanza."""
    s = clip["seconds"]
    for name, at in starts.items():
        for what, values in paw(s, at, ground, stride_, high if np.isscalar(high) else high[name], curl, late).items():
            key = f"{name}.{what}"
            clip["tracks"][key] = clip["tracks"].get(key, 0.0) + values + (ahead if what == "x" else 0.0)
    clip["stride"] = stride_ / ground
    return clip


def planted(r, made, firm=("fermo", "cammina", "incede", "corre", "galoppa")):
    """Le suole seguono il corpo per quanto dice carry; e quando lui si allarga o si stringe, si allargano anche da piantate."""
    for title, clip in made.items():
        t = clip["tracks"]
        n = len(t["body.y"])
        pivot, at, turn, big = stood(r.all, t)
        share = np.broadcast_to(np.asarray(clip.get("carry", 0.0), float), (n,))
        for name in r.soles:
            rest = pivot[name]
            there = at["body"] + spun((rest - pivot["body"]) * big["body"], turn["body"]) - rest
            wide = 0.0 if title in firm else (rest[0] - pivot["body"][0]) * (big["body"][:, 0] - 1.0)
            t[f"{name}.x"] = np.asarray(t.get(f"{name}.x", 0.0) + np.zeros(n), float) - (share * there[:, 0] + (1 - share) * 0.9 * wide)
            t[f"{name}.y"] = np.asarray(t.get(f"{name}.y", 0.0) + np.zeros(n), float) + share * there[:, 1]
            t[f"{name}.giro"] = np.asarray(t.get(f"{name}.giro", 0.0) + np.zeros(n), float) + share * turn["body"]
    return made


def smoothed(values, loop, wide=2):
    mode = "wrap" if loop else "edge"
    top = np.max(np.stack([np.pad(values, wide, mode=mode)[k:len(values) + k] for k in range(2 * wide + 1)]), 0)
    return np.convolve(np.pad(top, wide, mode=mode), np.ones(2 * wide + 1) / (2 * wide + 1), "valid")


def cloud(recipe, parts, every=4):
    """Punti sparsi su tutti i pezzi che si vedono, ognuno coi suoi pesi: quello che non deve finire sotto terra."""
    points, weights = [], []
    for part in parts:
        if part.real is None or part.name.startswith(("lid", "show", "iris", "pupil", "mouth")):
            continue
        ys, xs = np.nonzero(part.real[::every * RES, ::every * RES, 3] > 0.5)
        pts = np.stack([xs * every + 0.5, ys * every + 0.5], 1).astype(float)
        w = Weights(recipe.BONES, pts)
        if len(part.bones) == 1:
            w.put(part.bones[0], 1.0)
        else:
            recipe.weigh(part, w)
        points.append(pts)
        weights.append(w.done())
    return np.concatenate(points), np.concatenate(weights)


def heights(bones, tracks, points, weights):
    """Quanto sta alto ogni punto a ogni fotogramma (punti x fotogrammi)."""
    pivot, at, turn, big = stood(bones, tracks)
    y = 0.0
    for k, b in enumerate(bones):
        w = weights[:, k]
        if w.max() <= 1e-6:
            continue
        rest = np.stack([points[:, 0], 256.0 - points[:, 1]], 1) - pivot[b[0]]
        a = np.radians(turn[b[0]])
        y = y + w[:, None] * (at[b[0]][:, 1] + rest[:, :1] * big[b[0]][:, 0] * np.sin(a) + rest[:, 1:] * big[b[0]][:, 1] * np.cos(a))
    return y


def above(r, made, points, weights, floor=0.0, lies=None):
    """Niente finisce sotto terra: il corpo si alza quanto serve, e le suole con lui per quanto lo seguono. lies = {momento: quota di chi e' steso}."""
    index = [b[0] for b in r.all]
    feet = [index.index(n) for n in r.soles]
    mine = weights[:, feet].sum(1)
    for title, clip in made.items():
        t, low = clip["tracks"], (lies or {}).get(title, floor)
        body = mine < 0.35
        for _ in range(3):
            high = heights(r.all, t, points[body], weights[body])
            need = np.maximum(low - high.min(0), 0.0)
            if need.max() < 0.3:
                break
            need = smoothed(need, clip["loop"])
            t["body.y"] = t["body.y"] + need
            for name in r.soles:
                t[f"{name}.y"] = t[f"{name}.y"] + need * clip["carry"]
        for name, k in zip(r.soles, feet):
            part = weights[:, k] > 0.45
            if part.any():
                need = np.maximum(-1.0 - heights(r.all, t, points[part], weights[part]).min(0), 0.0)
                if need.max() > 0.2:
                    t[f"{name}.y"] = t[f"{name}.y"] + smoothed(need, clip["loop"], 1) * 1.15
    return made


def laid(r, made, chains, floor=0.0):
    """Un braccio che arriva a terra ci si stende sopra, invece di passarci dentro o di alzare il corpo: chains = [[(osso, mezza grossezza in
    punta)...]], dalla base; l'osso che bucherebbe si raddrizza quanto basta e quello dopo tiene la sua inclinazione, finche' puo'."""
    ends = {b[0]: np.array([b[3][0], 256.0 - b[3][1]], float) for b in r.all}
    for clip in made.values():
        t = clip["tracks"]
        for chain in chains:
            for i, (bone, thick) in enumerate(chain):
                pivot, at, turn, big = stood(r.all, t)
                tip = pivot[chain[i + 1][0]] if i + 1 < len(chain) else ends[bone]
                v = spun((tip - pivot[bone]) * big[bone], turn[bone])
                long = np.hypot(v[:, 0], v[:, 1])
                need = floor + thick - at[bone][:, 1]
                low = v[:, 1] < need
                if not low.any():
                    continue
                up = np.degrees(np.arcsin(np.clip(need / long, -1, 1)))
                now = np.degrees(np.arctan2(v[:, 1], np.abs(v[:, 0])))
                fix = np.where(low, (up - now) * np.where(v[:, 0] >= 0, 1.0, -1.0), 0.0)
                t[f"{bone}.giro"] = t[f"{bone}.giro"] + fix
                if i + 1 < len(chain):
                    after = chain[i + 1][0]
                    t[f"{after}.giro"] = t.get(f"{after}.giro", 0.0) - fix
    return made


def rest_on(r, made, points, weights, title="cade", back="si_rialza"):
    """Chi e' svenuto poggia: se resta sospeso, l'ultimo tratto lo fa scendere fino a terra."""
    t = made[title]["tracks"]
    gap = heights(r.all, t, points, weights).min(0)
    n = len(gap)
    u = np.clip((np.linspace(0, 1, n) - 0.55) / 0.3, 0, 1)
    down = max(gap[-1] - 0.5, 0.0)
    for name in ["body"] + (list(r.soles) if made[title]["carry"][-1] > 0.5 else []):
        t[f"{name}.y"] = t[f"{name}.y"] - down * u * u * (3 - 2 * u)
    if back in made and down > 0:
        t = made[back]["tracks"]
        u = np.clip(np.linspace(0, 1, len(t["body.y"])) / 0.3, 0, 1)
        for name in ["body"] + (list(r.soles) if made[title]["carry"][-1] > 0.5 else []):
            t[f"{name}.y"] = t[f"{name}.y"] - down * (1 - u * u * (3 - 2 * u))
    return made


# --- Gli occhi ---

def rising(r, made, lying, s, stay, up, **how):
    """Si rialza: parte dall'ultima posa di chi e' caduto; stay = fino a quando resta giu', up = quando e' di nuovo su."""
    clip = act(r, s, (), **how)
    for name, values in lying["tracks"].items():
        v = float(np.asarray(values).reshape(-1)[-1])
        if abs(v) > 1e-6 and not name.startswith("lid"):
            clip["tracks"][name] = clip["tracks"].get(name, 0.0) + keys(s, [(0, v), (stay, v), (up, 0.04 * v), (up + 0.12, 0), (s, 0)])
    share = float(lying["carry"][-1])
    clip["carry"] = keys(s, [(0, share), (stay, share), (up, 0), (s, 0)])
    return clip


def eyes_follow(made, eyes, lids):
    """Iride e palpebre si stirano con la testa (o col rigonfiamento) che le porta: eyes = {palpebra: (chi la porta, [iride e pupilla])}."""
    for clip in made.values():
        t = clip["tracks"]
        for lid, (up, balls) in eyes.items():
            long, wide = (np.asarray(t.get(f"{up}.{w}", 0.0), float) for w in ("lungo", "largo"))
            x, y = 1 - 0.4 * long + wide, 1 + long
            for ball in balls:
                t[f"{ball}.lungo"] = t.get(f"{ball}.lungo", 0.0) + long
                t[f"{ball}.largo"] = t.get(f"{ball}.largo", 0.0) + wide
            rx, ry, fall, _ = lids[lid]
            for name, high in ((f"lid_{lid}", -fall), (f"lid_low_{lid}", 2 * ry - fall)):
                if f"{name}.lungo" in t:
                    # Una palpebra non puo' crescere oltre il suo disegno: se l'occhio e' gonfio, le due si avvicinano.
                    t[f"{name}.y"] = t.get(f"{name}.y", 0.0) + np.maximum(y - 1, 0.0) * high * np.clip(t[f"{name}.lungo"], 0, 1)
                    t[f"{name}.lungo"] = np.clip(t[f"{name}.lungo"] * y, 0, 1)
                    t[f"{name}.largo"] = (1 + t[f"{name}.largo"]) * x - 1
    return made


def only(made, bones, shown):
    """I disegni che si vedono solo quando servono: shown = {momento: {osso: [(da, a)]}}."""
    return rig_squid.puffs(made, bones, shown)


def turned_with(made, bones):
    """Gli spostamenti di petto, sedere e testa seguono il verso del corpo: a testa in giu' "avanti" e' dall'altra parte."""
    for clip in made.values():
        t = clip["tracks"]
        a = np.radians(np.asarray(t["body.giro"], float))
        if np.abs(a).max() < 0.02:
            continue
        for bone in bones:
            x, y = (np.asarray(t.get(f"{bone}.{w}", 0.0), float) + np.zeros(len(a)) for w in "xy")
            t[f"{bone}.x"], t[f"{bone}.y"] = x * np.cos(a) + y * np.sin(a), y * np.cos(a) - x * np.sin(a)
    return made


def chins(r, made, head, chest, bone="chin", hide=6.0, far=46.0, never=()):
    """Il bordo del mento sta nascosto dietro la testa, e scende quanto lei si china sul petto."""
    for title, clip in made.items():
        t = clip["tracks"]
        pivot, at, _, _ = stood(r.all, t)
        near = (pivot[head] - pivot[chest])[1] - (at[head] - at[chest])[:, 1]
        away = np.abs((at[head] - at[chest])[:, 0] - (pivot[head] - pivot[chest])[0])
        show = np.clip((near - 5.0) / 4.0, 0, 1) * np.clip((far - away) / 8.0, 0, 1)
        t[f"{bone}.y"] = hide * (1 - show * (title not in never))
    return made


def evened(made):
    """Ogni traccia lunga quanto il momento, anche quelle con un numero solo."""
    for clip in made.values():
        n = len(clip["tracks"]["body.y"])
        clip["tracks"] = {k: np.array(np.broadcast_to(np.asarray(v, float), (n,))) for k, v in clip["tracks"].items()}
    return made


def folded(r, made, head, neck, bone="chin", hide=6.0, start=16.0, never=()):
    """Il bordo del mento per chi ha il collo: spunta quando la testa si piega sul collo (gradi)."""
    for title, clip in made.items():
        t = clip["tracks"]
        _, _, turn, _ = stood(r.all, t)
        fold = turn[head] - turn[neck] if not isinstance(neck, (list, tuple)) else turn[head] - sum(turn[n] for n in neck) / len(neck)
        t[f"{bone}.y"] = hide * (1 - np.clip((fold - start) / 7.0, 0, 1) * (title not in never))
    return made


def tidy(made):
    """Via quello che non e' una traccia."""
    for clip in made.values():
        for key in ("carry", "carried"):
            clip.pop(key, None)
        n = len(clip["tracks"]["body.y"])
        clip["tracks"] = {k: np.broadcast_to(np.asarray(v, float), (n,)) for k, v in clip["tracks"].items()}
    return made
