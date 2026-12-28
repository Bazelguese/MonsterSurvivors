"""Le falci di Pipiferro usate come stampelle (stadio 1, che ancora non vola): ognuna resta dritta e rigida, la punta sta a
terra e la spalla le gira sopra."""

import numpy as np


def clean_rim(src, ink, wide=3):
    """L'orlo bianco rimasto dal ritaglio (la carta attorno al disegno) torna del nero del contorno: quando un pezzo passa sopra
    un altro si vedrebbe come una fila di puntini bianchi."""
    full = src[..., 3] > 0.05
    inside = full.copy()
    for dy in range(-wide, wide + 1):
        for dx in range(-wide, wide + 1):
            inside &= np.roll(np.roll(full, dy, 0), dx, 1)
    pale = full & ~inside & (src[..., :3].min(-1) > 0.22) & (src[..., :3].max(-1) - src[..., :3].min(-1) < 0.2)
    src[pale, :3] = np.array(ink) / 255.0
    return src


def open_eyes(made):
    """A occhi aperti la palpebra si stringe anche di lato: se no resta una riga di puntini in mezzo all'occhio."""
    for clip in made.values():
        for name in [name for name in clip["tracks"] if name.startswith("lid") and name.endswith(".lungo")]:
            clip["tracks"][name[:-5] + "largo"] = np.clip(np.asarray(clip["tracks"][name]) * 12.0, 0.0, 1.0) * 0.98 - 0.98
    return made


def stilts(made, blades, pivot, body="body"):
    """blades = {zampa: (osso, spalla, punta)}: la falce non si stira mai. Se la spalla si abbassa la punta scivola in fuori.
    Quando la falce non e' piu' una stampella (taglia, vola, resta a terra) la muove il suo osso: blade_near = gradi rispetto al
    corpo (meno = in avanti e in su), blade_near_largo = quanto comanda lui (0-1) al posto della punta."""
    for clip in made.values():
        t = clip["tracks"]
        n = len(np.asarray(t[f"{body}.y"]))
        get = lambda name: np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(v)), v) if len(v := np.atleast_1d(np.asarray(t.get(name, 0.0), float))) else None
        turn = np.radians(get(f"{body}.giro"))
        tall, wide = 1 + get(f"{body}.lungo"), 1 + get(f"{body}.largo")
        for foot, (bone, (sx, sy), (tx, ty)) in blades.items():
            fore, up = (pivot[0] - sx) * wide, (pivot[1] - sy) * tall
            x = fore * np.cos(turn) + up * np.sin(turn) + get(f"{body}.x")
            y = -fore * np.sin(turn) + up * np.cos(turn) + get(f"{body}.y")
            long = np.hypot(tx - sx, ty - sy)
            dx, dy = (pivot[0] - tx) + get(f"{foot}.x") - x, (pivot[1] - ty) + get(f"{foot}.y") - y
            far = np.hypot(dx, dy)
            side = np.where(dx >= 0, 1.0, -1.0)
            dx = np.where(far < long, side * np.sqrt(np.maximum(long ** 2 - dy ** 2, 0.0)), dx)
            # Dalla direzione di sempre a quella che serve; il segno: positivo = quello che sta davanti va giu'.
            now, rest = np.arctan2(-dx, -dy), np.arctan2(-(sx - tx), -(sy - ty))
            lean = np.degrees(np.unwrap(now - rest)) - np.degrees(turn)
            free = np.clip(get(f"{bone}.largo"), 0.0, 1.0)
            t[f"{bone}.giro"] = (1 - free) * lean + free * get(f"{bone}.giro")
            t.pop(f"{bone}.largo", None)
            for what in ("x", "y", "giro"):
                t.pop(f"{foot}.{what}", None)
    return made


def wings_up(made, body, tail, points, bone="tail1", low=0.0):
    """Quando il corpo si schiaccia o si tira su le punte delle ali chiuse finirebbero sotto terra: si alzano quanto basta, piano.
    body, tail = i due perni; points = le punte piu' basse."""
    for clip in made.values():
        t = clip["tracks"]
        n = len(np.asarray(t["body.y"]))
        get = lambda name: np.asarray(t[name], float) if name in t else np.zeros(n)
        turn, tall = np.radians(get("body.giro")), 1 + get("body.lungo")
        wide = 1 + get("body.largo")

        def lowest(more):
            deep = np.full(n, 1e9)
            a = np.radians(get(f"{bone}.giro") + more)
            for px, py in points:
                x, y = float(px - tail[0]), float(tail[1] - py)
                # Il corpo schiacciato sposta il perno, ma le ali restano della loro misura.
                x, y = x * np.cos(a) - y * np.sin(a) + (tail[0] - body[0]) * wide, x * np.sin(a) + y * np.cos(a) + (body[1] - tail[1]) * tall
                deep = np.minimum(deep, x * np.sin(turn) + y * np.cos(turn) + 256.0 - body[1] + get("body.y"))
            return deep

        small, big = np.zeros(n), np.full(n, 60.0)
        fine = lowest(small) >= low
        for _ in range(12):
            half = (small + big) / 2
            ok = lowest(half) >= low
            small, big = np.where(ok, small, half), np.where(ok, half, big)
        lift = np.where(fine, 0.0, big)
        # Prima il piu' alto li' attorno, poi la media: sale e scende senza scatti.
        edge = "wrap" if clip["loop"] else "edge"
        most = np.max(np.stack([np.pad(lift, 4, mode=edge)[k:k + n] for k in range(9)]), 0)
        t[f"{bone}.giro"] = get(f"{bone}.giro") + np.convolve(np.pad(most, 4, mode=edge), np.ones(9) / 9, "valid")
    return made
