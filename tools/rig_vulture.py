"""Attrezzi degli avvoltoi grandi (gipeto, stadi 2 e 3): come si pesa un'ala aperta, fatta di un braccio di due ossa e delle penne lunghe a dita."""

import numpy as np

from rig_core import step


def feathers(w, x, y, chain, arms, knee=None, wide=6.0, grip=(0.0, 0.55)):
    """chain = [(penna, attacco, punta)]; arms = (osso della spalla, osso della mano); knee = (punto, punto): fra i due si passa dalla
    spalla alla mano. Ogni punto va con la penna piu' vicina, tanto piu' quanto e' verso la punta; il resto lo tiene il braccio. arms puo'
    anche essere una funzione che dice da se' quanto ne tiene ogni osso."""
    near, along = [], []
    for _, a, b in chain:
        a, b = np.array(a, float), np.array(b, float)
        long = np.hypot(*(b - a))
        way = (b - a) / long
        u = (x - a[0]) * way[0] + (y - a[1]) * way[1]
        v = np.clip(u, 0, long)
        near.append(np.hypot(x - a[0] - v * way[0], y - a[1] - v * way[1]))
        along.append(u / long)
    near, along = np.array(near), np.array(along)
    soft = np.exp(-(((near - near.min(0)) / wide) ** 2))
    out = soft / soft.sum(0) * step(grip[0], grip[1], along)
    for k, one in enumerate(chain):
        w.put(one[0], out[k])
    rest = np.clip(1 - out.sum(0), 0, 1)
    if callable(arms):
        for name, share in arms(x, y).items():
            w.put(name, rest * share)
        return
    a, b = np.array(knee[0], float), np.array(knee[1], float)
    u = ((x - a[0]) * (b - a)[0] + (y - a[1]) * (b - a)[1]) / np.dot(b - a, b - a)
    hand = step(0.0, 1.0, u)
    w.put(arms[0], rest * (1 - hand)).put(arms[1], rest * hand)


def _place(tracks, bone, point, name):
    """Dove finisce un punto attaccato a un osso, istante per istante (gli stessi conti di rig_float.off_ground)."""
    n = len(tracks["body.y"])
    get = lambda key: np.asarray(tracks[key], float) if key in tracks else np.zeros(n)
    x, y = np.full(n, float(point[0])), np.full(n, float(point[1]))
    while name is not None:
        up, a, b = bone[name]
        way = (b - a) / max(np.hypot(*(b - a)), 1e-6)
        dx, dy = x - a[0], y - a[1]
        along, side = (dx * way[0] + dy * way[1]) * (1 + get(f"{name}.lungo")), (dy * way[0] - dx * way[1]) * (1 + get(f"{name}.largo"))
        dx, dy = along * way[0] - side * way[1], along * way[1] + side * way[0]
        g = np.radians(get(f"{name}.giro"))
        x, y = a[0] + dx * np.cos(g) + dy * np.sin(g) - get(f"{name}.x"), a[1] - dx * np.sin(g) + dy * np.cos(g) - get(f"{name}.y")
        name = up
    return x, y


def on_ground(made, bones, tips, floor=249.0):
    """Le ali non passano sotto terra: dove una penna ci arriverebbe, l'ala si alza dalla spalla quanto basta, e li' resta appoggiata.
    tips = {osso della spalla: (verso in cui si alza, [(punto, osso)])}."""
    bone = {b[0]: (b[1], np.array(b[2], float), np.array(b[3], float)) for b in bones}
    for clip in made.values():
        t = clip["tracks"]
        n = len(t["body.y"])
        for shoulder, (way, points) in tips.items():
            key = f"{shoulder}.giro"
            start = np.asarray(t.get(key, np.zeros(n)), float)
            add = np.zeros(n)
            for _ in range(60):
                t[key] = start + way * add
                low = np.max([_place(t, bone, p, name)[1] for p, name in points], 0)
                if (low <= floor).all():
                    break
                add += np.where(low > floor, 1.5, 0.0)
            if add.any():
                wide = np.max(np.stack([np.roll(np.pad(add, 4, mode="edge"), k)[4:-4] for k in range(-2, 3)]), 0)
                t[key] = start + way * np.convolve(np.pad(wide, 3, mode="edge"), np.ones(7) / 7, "valid")
            else:
                t[key] = start
    return made


def _seen(tracks, bone, point, name):
    """Come _place, ma coi conti esatti del gioco: "lungo" e "largo" valgono in alto e di lato nel disegno, non lungo l'osso, e non passano ai figli."""
    n = len(tracks["body.y"])
    get = lambda key: np.asarray(tracks[key], float) if key in tracks else np.zeros(n)
    chain = []
    while name is not None:
        chain.insert(0, name)
        name = bone[name][0]
    at = bone[chain[0]][1][:, None] * np.ones(n)
    turn = np.zeros(n)
    for k, one in enumerate(chain):
        here = bone[one][1]
        at = at - np.array([get(f"{one}.x"), get(f"{one}.y")])
        turn = turn + np.radians(get(f"{one}.giro"))
        long = get(f"{one}.lungo")
        goal = bone[chain[k + 1]][1] if k + 1 < len(chain) else np.array(point, float)
        dx, dy = (goal - here)[0] * (1 - 0.4 * long + get(f"{one}.largo")), (goal - here)[1] * (1 + long)
        at = at + np.array([dx * np.cos(turn) + dy * np.sin(turn), dy * np.cos(turn) - dx * np.sin(turn)])
    return at[0], at[1]


def off_floor(made, bones, points, floor=251.0):
    """Come rig_float.off_ground, ma guarda solo i punti che gli si danno: chi ha le ali grandi ha le punte lontane da ogni altro osso, e di
    la' non si capisce di chi sono. Dove un punto finirebbe sotto terra si alza tutto il corpo, coi piedi che lo seguono quanto devono."""
    bone = {b[0]: (b[1], np.array(b[2], float), np.array(b[3], float)) for b in bones}
    for clip in made.values():
        t = clip["tracks"]
        need = np.maximum(np.max([_seen(t, bone, p, name)[1] for p, name in points], 0) - floor, 0.0)
        wide = np.max(np.stack([np.roll(np.pad(need, 3, mode="edge"), k)[3:-3] for k in (-2, -1, 0, 1, 2)]), 0)
        lift = np.convolve(np.pad(wide, 2, mode="edge"), np.ones(5) / 5, "valid")
        t["body.y"] = t["body.y"] + lift
        for foot, share in clip.get("carried", {}).items():
            t[f"{foot}.y"] = t[f"{foot}.y"] + share * lift
    return made
