"""Le canocchie: i conti che servono a tutte e tre, e nessun gesto. La bolla che scoppia davanti alla clava (bubble), le zampette
che si raccolgono col corpo quando si chiude o si rovescia (tuck), il braccio detto coi suoi angoli veri (arm)."""

import numpy as np

from rig_ant import TALL, droop, soft, touch
from rig_core import RES, creep, ellipse, find_line, moved, near_to, nearest, over, poly_mask, spread
from rig_four import curve, later, scaled

FOAM, WATER, SPRAY = (240, 252, 255), (120, 214, 240), (40, 122, 168)


def lift_shade(src, ink_max, low=0.15, high=0.285, to=0.3, wide=2.4):
    """Le macchie d'ombra larghe, scure quasi come una riga (sopra le zampe, sotto il muso), diventano appena piu' chiare: cosi' il
    taglio le tratta da pelle e non da contorno."""
    light = src[..., :3].max(-1)
    dim = (src[..., 3] > 0.5) & (light > low) & (light < high)
    blob = creep(spread(~spread(~dim, wide), wide), dim, 3) & dim
    src[..., :3] = np.where(blob[..., None], src[..., :3] * (to / np.maximum(light, 1e-3))[..., None], src[..., :3])


def slid(src, shape, far, down, ink_max=0.22):
    """La stessa piastra continuata sotto quella davanti, riga per riga coi suoi colori: quando si aprono si vede altra corazza, non un buco."""
    mask = (poly_mask(shape) > 0.5) & (src[..., 3] > 0.5)
    skin = mask & ~spread(find_line(src, mask, ink_max), 2.0)
    rows = np.nonzero(skin.any(1))[0]
    tones = np.array([np.median(src[y][skin[y]][:, :3], axis=0) for y in rows])
    tall = 5
    steps = np.array([tones[max(k - tall, 0):k + tall + 1].mean(0) for k in range(0, len(rows), tall)])
    band = src.copy()
    band[..., :3] = steps[np.clip((np.arange(len(src)) - rows[0]) // tall, 0, len(steps) - 1)][:, None]
    band[..., 3] = mask
    made = np.zeros_like(src)
    count = int(max(abs(far), abs(down)))
    for k in range(count, 0, -1):
        made = over(made, moved(band, far * k / count, down * k / count))
    return made


def fanned(src, shape, pivot, wide=40.0, low=8.0, ink_max=0.22):
    """La piastra continuata ad arco attorno alla sua giuntura, sotto quella davanti: quando il corpo si chiude a palla il dorso resta
    tondo. Sopra la giuntura e' un ventaglio (i colori vanno col raggio), sotto e' la piastra spostata di low."""
    mask = (poly_mask(shape) > 0.5) & (src[..., 3] > 0.5)
    ys, xs = np.mgrid[0:len(src), 0:len(src)] / float(RES)
    left, up = pivot[0] - xs, pivot[1] - ys
    far, turn = np.hypot(left, up), np.degrees(np.arctan2(left, up))
    high = mask & (up > 10)
    front = float(np.percentile(turn[high], 98))
    most = np.zeros(181)
    for k in range(181):
        a = np.radians(k - 60.0)
        for r in np.arange(4.0, 120.0, 0.5):
            x, y = int((pivot[0] - r * np.sin(a)) * RES), int((pivot[1] - r * np.cos(a)) * RES)
            if not (0 <= x < len(src) and 0 <= y < len(src)) or src[y, x, 3] < 0.5:
                break
            most[k] = r
    own = most[int(np.clip(front - 4 + 60, 0, 180))]
    edge = np.minimum(most - 1.2, own)[np.clip(np.rint(turn + 60), 0, 180).astype(int)]
    fan = (turn > front - 14) & (turn < front + wide) & (far < edge) & (up > -6)
    skin = high & ~spread(find_line(src, mask, ink_max), 2.0)
    rings = np.arange(0, own + 4, 4.0)
    near = [np.median(src[skin & (abs(far - r) < 4)][:, :3], axis=0) if (skin & (abs(far - r) < 4)).sum() > 30 else None for r in rings]
    good = [k for k, c in enumerate(near) if c is not None]
    tones = np.array([near[min(good, key=lambda g: abs(g - k))] for k in range(len(rings))])
    made = slid(src, shape, -low, 1.0, ink_max)
    made[ys < pivot[1] - 4] = 0
    made[fan, :3] = tones[np.clip(far[fan] / 4.0, 0, len(rings) - 1).astype(int)]
    made[fan, 3] = 1.0
    return made


def round_lids(clip, lids):
    """Una palpebra appena calata copre solo la calotta in cima all'occhio: si stringe quanto e' larga la palla a quell'altezza."""
    for lid in lids:
        down = np.clip(np.asarray(clip["tracks"].get(f"{lid}.lungo", np.zeros(2)), float), 0.0, 1.0)
        f = np.minimum(down, 0.5)
        clip["tracks"][f"{lid}.largo"] = np.maximum(np.sqrt(np.maximum(1.0 - (1.0 - 2.0 * f) ** 2, 0.0)), 0.02) - 1.0
    return clip


def hand_over(giver, taker, shape):
    """I pixel di un pezzo dentro una forma passano a un altro (gli angoli fra due righe che il taglio divide male)."""
    spot = (poly_mask(shape) > 0.5) & (giver.real[..., 3] > 0.5)
    taker.real[spot] = giver.real[spot]
    giver.real[spot, 3] = 0.0


def clean_rim(src, part, ink_max, wide=1.4):
    """Il filo chiaro rimasto fuori dalla riga di un pezzo che si muove da solo: prende il colore della riga."""
    mine = part.real[..., 3] > 0.5
    ink = mine & (src[..., :3].max(-1) < ink_max)
    rim = mine & ~ink & near_to(~mine, wide) & near_to(ink, 1.5)
    dy, dx, _ = nearest(ink)
    ys, xs = np.nonzero(rim)
    part.real[ys, xs, :3] = src[ys, xs, :3] = src[ys + dy[ys, xs], xs + dx[ys, xs], :3]


def bubble(new, name, x, y, small, big):
    """Tre disegni di ricambio, uno per volta: la bolla piccola, la bolla gonfia, lo scoppio (una corona di schizzi attaccata al centro)."""
    made = []
    for k, r in ((1, small), (2, big)):
        part = new(f"{name}{k}", [f"{name}{k}"])
        part.fill(ellipse(x, y, r + 1.6, r + 1.6), SPRAY)
        part.fill(ellipse(x, y, r, r), FOAM)
        part.fill(ellipse(x + 0.6, y + 0.8, r - 2.2, r - 2.2), WATER)
        part.fill(ellipse(x - 0.36 * r, y - 0.4 * r, 0.3 * r, 0.24 * r), FOAM)
        made.append(part)
    burst = new(f"{name}3", [f"{name}3"])
    for size, color in ((big * 1.55, SPRAY), (big * 1.36, FOAM), (big * 0.86, WATER), (big * 0.56, FOAM)):
        star = []
        for i in range(18):
            a = np.pi * i / 9 + 0.17
            r = size * ((1.0 if i % 4 == 0 else 0.84) if i % 2 == 0 else 0.52)
            star.append((x + r * np.cos(a), y + r * np.sin(a)))
        burst.fill(star, color)
    return made + [burst]


def pop(name, at, swell=0.05, burst=0.06):
    """La bolla di una clava: at = quando nasce (il colpo), poi si gonfia e scoppia (il secondo colpo)."""
    on = lambda a, b: f"0:0 {a - 0.004:.3f}:0 {a:.3f}:1 {b - 0.004:.3f}:1 {b:.3f}:0"
    first = at + 0.034
    return {f"{name}1_lungo": on(at, first), f"{name}2_lungo": on(first, first + swell), f"{name}3_lungo": on(first + swell, first + swell + burst)}


def pops(name, *times, swell=0.034, burst=0.05):
    """Piu' bolle, una dopo l'altra, sulla stessa clava."""
    made = {}
    for at in times:
        for bone, line in pop(name, at, swell, burst).items():
            made.setdefault(bone, []).append(line)
    return made


def later_any(how, much):
    """La stessa riga, o la stessa funzione del giro, un attimo dopo."""
    if callable(how):
        return lambda p: how(p - much)
    if isinstance(how, list):
        return [later_any(one, much) for one in how]
    return later(how, much) if isinstance(how, str) else how


def arm(side, upper, club, **how):
    """Un braccio coi suoi angoli visti dal busto: upper = il braccio (+ = si stende in avanti), club = la clava (- = in avanti, + = ripiegata
    indietro). La clava e' rigida e gira sul gomito: il suo giro si conta a partire dal braccio."""
    lines = club if isinstance(club, list) else [club]
    uppers = upper if isinstance(upper, list) else [upper]
    less = [scaled(u, -1.0) if isinstance(u, str) else (lambda p, f=u: -f(p)) if callable(u) else -u for u in uppers]
    return {f"arm_{side}": uppers, f"club_{side}": lines + less, **{f"arm_{side}_{k}": v for k, v in how.items()}}


def tuck(shell, clip, hangs, share, pull=0.0):
    """Le zampe seguono il guscio a cui sono attaccate, di quanto dice share (0 = piantate, 1 = rigide con lui); pull = quanto si tirano su verso l'anca."""
    t = clip["tracks"]
    n = len(np.asarray(t["body.y"]))
    much = np.clip(curve(clip["seconds"], share, clip["loop"]), 0, 1)
    done = shell.pose(clip)
    for foot, bone in hangs.items():
        rest = shell.at[foot + "3"]
        hip = shell.at[foot + "1"]
        point = rest + pull * (hip - rest)
        x, y = shell.where(done, bone, (point[0], TALL - point[1]))
        turn = done[bone][2]
        for axis, goal in (("x", rest[0] - x), ("y", y - rest[1]), ("giro", turn)):
            old = np.asarray(t.get(f"{foot}.{axis}", np.zeros(n)), float)
            t[f"{foot}.{axis}"] = old * (1 - much) + much * goal
    clip["carried"] = {foot: much for foot in hangs}
    return clip


def settle_feet(clip, hangs, floor=0.0):
    """Nessun piede sotto terra."""
    for foot in hangs:
        clip["tracks"][f"{foot}.y"] = np.maximum(np.asarray(clip["tracks"][f"{foot}.y"], float), floor)
    return clip


def tie(shell, clip, legs, most=1.25, top=1.36):
    """Nessuna zampa si tira troppo: il piede rimasto lontano torna dritto verso l'anca, dolcemente oltre most e di sicuro entro top."""
    t = clip["tracks"]
    n = len(np.asarray(t["body.y"]))
    done = shell.pose(clip)
    for upper, lower, end, *_ in legs:
        foot = upper[:-1]
        a, b, c = shell.at[upper], shell.at[lower], shell.at[end]
        long = np.hypot(*(b - a)) + np.hypot(*(c - b))
        hx, hy = shell.where(done, shell.parent[upper], (a[0], TALL - a[1]))
        x, y = (np.asarray(t.get(f"{foot}.{axis}", np.zeros(n)), float) for axis in "xy")
        for limit, gentle in ((most, True), (top, False)):
            dx, dy = c[0] - x - hx, c[1] + y - hy
            far = np.maximum(np.hypot(dx, dy), 1.0)
            less = np.maximum(1.0 - limit * long / far, 0.0)
            back, up = dx * less, -dy * less
            if gentle:
                back, up = soft(back, 1.2, clip["loop"]), soft(up, 1.2, clip["loop"])
            x, y = x + back, y + up
        t[f"{foot}.x"], t[f"{foot}.y"] = x, y
    return clip


def ground(shell, clip, hull, hangs, legs, feelers, lids, when=None, above=None, most=1.22, top=1.34, floor=2.0, room=4.0):
    """Gli ultimi conti di ogni momento: i gusci a terra e non sotto (when, above: vedi touch), antenne e zampe a posto, palpebre tonde.
    above = dei momenti (secondi, quanto sta su)."""
    t = clip["tracks"]
    n = len(np.asarray(t["body.y"]))
    high = None if above is None else np.interp(np.linspace(0, clip["seconds"], n), *zip(*above))
    touch(shell, clip, hull, when, floor=floor, above=high)
    droop(shell, clip, feelers, room=room)
    settle_feet(clip, hangs)
    tie(shell, clip, legs, most, top)
    return round_lids(clip, lids)
