"""Chi ha sei zampe: scarabei, formiche, lucciole. Cammina a tre zampe per volta (davanti e dietro da una parte, quella
di mezzo dall'altra), col corpo rigido e basso; gli altri gesti sono quelli dei pesanti a quattro zampe (rig_heavy), e le
zampe di mezzo fanno quello che fanno quelle dietro, un attimo prima.

Ossa: body, chest, hips, head, ear_near ed ear_far (le antenne); fn, ff, mn, mf, hn, hf le zampe (vicine e lontane).
Chi e' una palla sola, senza testa ne' busto, li somma tutti nel corpo (ball) e si schiaccia come una palla."""

import numpy as np

import rig_heavy
from rig_moves import ROLES as FOUR, RATE, cycle, paw, wave

ROLES = dict(FOUR)
# Chi si posa insieme: tre zampe per volta.
TRIPOD = {"fn": 0.0, "mf": 0.04, "hn": 0.08, "ff": 0.5, "mn": 0.54, "hf": 0.58}


def walk(seconds, stride, high=10.0, ground=0.58, sway=1.0, curl=12.0, flight=0.0, lean=0.0):
    """Il passo a tre zampe: il corpo resta quasi fermo, le antenne tastano davanti."""
    c = lambda f: cycle(seconds, f)
    up = lambda p: flight * np.sin(np.pi * min(max(((p * 2) % 1.0 - 2 * ground) / (1 - 2 * ground), 0.0), 1.0)) if flight else 0.0
    t = {"body.y": c(wave(1.4 * sway, 0.1, 2, 0.6)) + c(up), "body.giro": c(wave(1.3 * sway, 0.0, 1, lean)), "body.x": c(wave(1.2, 0.3, 2)), "chest.giro": c(wave(1.2 * sway, 0.15, 1)), "hips.giro": c(wave(1.2 * sway, 0.6, 1)),
         "head.giro": c(wave(3.0 * sway, 0.2, 2, -0.6 * lean)), "head.y": c(wave(1.4, 0.15, 2)), "head.x": c(wave(1.2, 0.35, 2)),
         "ear_near.giro": c(wave(7.0, 0.1, 1)), "ear_far.giro": c(wave(7.0, 0.6, 1)), "tail1.giro": c(wave(3.0, 0.1, 1)), "tail2.giro": c(wave(4.0, 0.25, 1))}
    for name, start in TRIPOD.items():
        for what, values in paw(seconds, start, ground, stride, high, curl).items():
            t[f"{name}.{what}"] = values
    return {"seconds": seconds, "loop": True, "stride": stride / ground, "tracks": t}


def middle_legs(made, share=1.0):
    """Le zampe di mezzo, dove il gesto non le conosce: quelle dietro, un attimo prima."""
    for title, clip in made.items():
        t = clip["tracks"]
        for mid, back in (("mn", "hn"), ("mf", "hf")):
            for what in ("x", "y", "giro"):
                if f"{mid}.{what}" in t or f"{back}.{what}" not in t:
                    continue
                v = np.asarray(t[f"{back}.{what}"], float)
                if not clip["loop"] and len(v) > 4:
                    at = np.arange(len(v))
                    v = np.interp(at + 0.02 * RATE, at, v)
                t[f"{mid}.{what}"] = share * v
    return made


def ball(made, head=0.4, tall=0.006):
    """Un corpo solo: quello che farebbero testa, petto e bacino lo fa lui, e si schiaccia e si allunga."""
    for title, clip in made.items():
        t = clip["tracks"]
        n = len(np.asarray(t["body.y"]))
        def get(name):
            v = np.asarray(t.get(name, np.zeros(n)), float)
            return np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(v)), v)
        t["body.giro"] = get("body.giro") + head * get("head.giro") + 0.4 * get("chest.giro")
        t["body.x"] = get("body.x") + 0.6 * get("head.x")
        up = get("body.y")
        t["body.lungo"] = np.clip(tall * up, -0.16, 0.12)
        t["body.largo"] = -0.6 * t["body.lungo"]
        # Schiacciandosi scende gia' da se': il resto lo fa la meta' del movimento.
        t["body.y"] = np.where(up < 0, 0.45 * up, up)
    return made


def clips(steps, run, gallop, down, nod=8.0, chin=8.0, turn=0.6, out=30.0, gains=None, times=0.9):
    """steps, run e gallop = i tre passi (walk), down = di quanto cala il corpo quando cade; times = quanto e' svelto (sotto 1 = scattante)."""
    made = rig_heavy.clips(down=down, nod=nod, chin=chin, rump=0.0, walk=steps, turn=turn, out=out, gains=gains)
    gains = {**rig_heavy.STIFF, **(gains or {})}
    for title, clip in (("corre", run), ("galoppa", gallop)):
        made[title] = clip
    rig_heavy.slower(made, **{title: times for title in ("fermo", "colpito", "si_rialza", "stanco", "esulta", "trionfa") if title in made})
    # Le antenne: una segue l'altra in ritardo.
    for clip in made.values():
        t = clip["tracks"]
        if "ear_near.giro" in t and "ear_far.giro" not in t:
            v = np.asarray(t["ear_near.giro"], float)
            t["ear_far.giro"] = 0.8 * np.interp(np.arange(len(v)) - 3, np.arange(len(v)), v)
    return middle_legs(made)


def leash(made, roots, most, bone="body", pivot=(128, 226)):
    """I piedini corti non si stirano: se il corpo se ne va piu' di most pixel dal suo piede, il piede gli va dietro.
    roots = {zampa: dove e' attaccata}, pivot = il perno del corpo."""
    for clip in made.values():
        t = clip["tracks"]
        n = len(np.asarray(t[f"{bone}.y"]))
        get = lambda name: np.asarray(t[name], float) if name in t and len(np.asarray(t[name])) == n else np.zeros(n)
        a = np.radians(get(f"{bone}.giro"))
        tall, wide = 1 + get(f"{bone}.lungo"), 1 + get(f"{bone}.largo")
        for foot, (x, y) in roots.items():
            # In avanti e in su, dal perno; il muso che scende gira il davanti verso il basso.
            fore, up = (pivot[0] - x) * wide, (pivot[1] - y) * tall
            dx = fore * np.cos(a) + up * np.sin(a) - (pivot[0] - x) + get(f"{bone}.x")
            dy = -fore * np.sin(a) + up * np.cos(a) - (pivot[1] - y) + get(f"{bone}.y")
            fx, fy = get(f"{foot}.x"), get(f"{foot}.y")
            gap = np.hypot(dx - fx, dy - fy)
            pull = np.where(gap > most, 1 - most / np.maximum(gap, 1e-6), 0.0)
            t[f"{foot}.x"], t[f"{foot}.y"] = fx + (dx - fx) * pull, np.maximum(fy + (dy - fy) * pull, 0.0)
    return made
