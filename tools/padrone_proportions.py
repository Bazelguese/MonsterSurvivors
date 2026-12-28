"""Le proporzioni del Padrone: la scultura (padrone_body.py) resta quella, ma ogni osso si sposta, si allunga e si ingrossa, e la
pelle lo segue. Il corpo è altissimo e magro, le braccia arrivano quasi a terra, e la testa è troppo grossa per lui: deciso da
Davide il 2026-12-27 ("lunghissimo, e poi aumenta la dimensione della testa... purché resti inquietante"). Misure del modello, dal
terreno: x di lato (L positiva), y in alto, z avanti."""
import copy

import numpy as np

from sculpt_core import V, unit

HEAD = 1.5      # quanto è grossa la testa (tutta: muso, mandibola, cappuccio e la faccia di lui, che resta grossa anche appesa)
HAND = 1.5      # la mano cresce come la testa: così le carezze e la presa sulla faccia tornano giuste

# L'osso che ognuno ha in fondo: verso di lui si allunga.
NEXT = dict(hips="spine", spine="chest", chest="neck1", neck1="neck2", neck2="head", tail1="tail2", tail2="tail3", tail3="tail4", scarf1="scarf2")
PAIRS = (("arm", "fore"), ("fore", "hand"), ("thigh", "shin"), ("shin", "hock"), ("hock", "foot"), ("hand", "fingers"), ("fingers", "tips"))
NEXT.update({a + s: b + s for s in "LR" for a, b in PAIRS})
# Chi cresce insieme alla testa.
WITH_HEAD = ("head", "jawL", "jawR", "eyeL", "eyeR", "muzzle", "face")


def between(a, b):
    """La rotazione più corta che porta a su b."""
    a, b = unit(a), unit(b)
    v, c = np.cross(a, b), a @ b
    if c < -.9999:
        side = unit(np.cross(a, V(1, 0, 0) if abs(a[0]) < .9 else V(0, 1, 0)))
        return 2 * np.outer(side, side) - np.eye(3)
    k = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]])
    return np.eye(3) + k + k @ k / (1 + c)


def sides(**places):
    return {n + s: (x * k, y, z) for n, (x, y, z) in places.items() for s, k in (("L", 1), ("R", -1))}


def both(**fat):
    return {n + s: v for n, v in fat.items() for s in "LR"}


LEGS = both(thigh=1.26, shin=1.2, hock=1.2, foot=1.38)
HANDS = both(hand=HAND, fingers=HAND, tips=HAND, thumb=HAND)
# Dove va ogni osso, e quanto si ingrossa (un numero, o di lato, in alto e avanti). Chi non è scritto segue quello da cui pende.
PLACES = dict(
    up=dict(hips=(0, 3.05, -.45), spine=(0, 3.65, -.42), chest=(0, 4.35, -.22), neck1=(0, 4.90, .30), neck2=(0, 4.80, .92), head=(0, 4.50, 1.42), tail1=(0, 2.98, -.6),
            **sides(clav=(.20, 4.92, -.06)),
            scarf1=(.58, 4.24, .92), scarf2=(.76, 3.60, .92), flapB=(0, 3.0, -.72),
            **sides(arm=(.72, 4.72, 0), fore=(1.10, 2.95, -.10), hand=(1.02, 1.20, .50), thigh=(.24, 3.05, -.42), shin=(.42, 1.85, .28), hock=(.36, 1.12, -.62), foot=(.38, .07, -.38), flapF=(.42, 3.0, -.05), flapS=(.52, 3.0, -.40))),
    down=dict(hips=(0, 3.05, -1.72), spine=(0, 3.38, -.92), chest=(0, 3.35, .2), neck1=(0, 3.25, .95), neck2=(0, 3.02, 1.60), head=(0, 2.72, 2.30), tail1=(0, 3.0, -1.92), flapB=(0, 2.98, -2.04),
              scarf1=(-.30, 2.80, 1.62), scarf2=(-.44, 2.2, 1.70), face=(.05, 2.34, 1.66),
              **sides(arm=(.50, 3.05, .55), fore=(.98, 1.85, .05), hand=(.86, .30, .85), thigh=(.28, 2.95, -1.67), shin=(.60, 1.85, -.90), hock=(.48, 1.2, -2.02), foot=(.52, .08, -1.72), flapF=(.55, 2.8, -.1), flapS=(.55, 2.8, -1.25))),
)
FAT = dict(
    up=dict(hips=(1.42, 1.2, 1.45), spine=(1.36, 1, 1.35), chest=(1.5, 1.2, 1.4), neck1=(1.25, 1.2, 1.2), neck2=1.25, scarf1=1.2, scarf2=1.2, flapB=(1.2, 1.5, 1.1), **both(clav=1.27, arm=1.27, fore=1.34, flapF=(1.2, 1.5, 1.2), flapS=(1.2, 1.5, 1.2)), **HANDS, **LEGS),
    down=dict(hips=(1.48, 1.3, 1.45), spine=(1.36, 1.35, 1.4), chest=(1.4, 1.4, 1.4), neck1=(1.3, 1.3, 1.3), neck2=1.35, scarf1=1.2, scarf2=1.2, flapB=(1.2, 1.4, 1.3), **both(clav=1.24, arm=1.24, fore=1.52, flapF=(1.2, 1.4, 1.4), flapS=(1.2, 1.4, 1.4)), **HANDS, **LEGS),
)


# Quello che sta sotto la stoffa è più magro della stoffa, se no muovendosi la buca: {osso: quanto}, per la bestia e per braccia e gambe.
UNDER = dict(up=dict(beast=dict(neck1=.42, neck2=.42, chest=.70), limbs=dict(hips=.62, thigh=.68, fore=.80)), down=dict(beast=dict(neck1=.80, chest=.85), limbs=dict(hips=.76, spine=.78, chest=.80, thigh=.78, arm=.72, fore=.70)))


def grow(m, pose):
    """Il modello con le proporzioni sue. m.carry(osso, punto) porta un punto della scultura dove lo porta quell'osso."""
    m, new, fat = copy.copy(m), PLACES[pose], dict(FAT[pose], **{n: HEAD for n in WITH_HEAD})
    was = dict(zip(m.names, m.rest))
    dad = {n: m.names[p] if p >= 0 else None for n, p in zip(m.names, m.parents)}
    thick = {n: np.ones(3) * fat.get(n, 1.) for n in m.names}
    now, bent = {}, {}
    for n in m.names:       # il padre viene sempre prima
        now[n] = V(*new[n]) if n in new else was[n] if dad[n] in (None, "root") else now[dad[n]] + thick[dad[n]] * (was[n] - was[dad[n]])
    for n in m.names:
        bent[n] = np.diag(thick[n])
        if n in NEXT:       # lungo l'osso conta quanto è lungo adesso, di lato quanto è grosso
            a, b = was[NEXT[n]] - was[n], now[NEXT[n]] - now[n]
            u = a / np.linalg.norm(a)
            on, off = np.outer(u, u), np.eye(3) - np.outer(u, u)
            bent[n] = between(a, b) @ (on * np.linalg.norm(b) / np.linalg.norm(a) + off @ np.diag(thick[n]) @ off)
    pos = np.zeros_like(m.pos)
    for k in range(m.joints.shape[1]):
        for i, n in enumerate(m.names):
            for part in range(4):
                mine = (m.joints[:, k] == i) & (m.part_of == part)
                thin = UNDER[pose].get({0: "beast", 3: "limbs"}.get(part), {}).get(n.rstrip("LR"), 1.)
                pos[mine] += m.amounts[mine, k][:, None] * (now[n] + (m.pos[mine] - was[n]) @ (slim(bent[n], was, n, thin)).T)
    floor = pos[:, 1].min()
    m.pos, m.rest = pos - V(0, floor, 0), np.array([now[n] - V(0, floor, 0) if dad[n] else now[n] for n in m.names])
    m.normal = normals(m)
    m.carried = {n: (was[n], now[n] - V(0, floor, 0), bent[n]) for n in m.names}
    return m


def slim(bent, was, n, thin):
    """Più magro attorno all'osso, lungo uguale."""
    if thin == 1. or n not in NEXT:
        return bent
    u = was[NEXT[n]] - was[n]
    on = np.outer(u, u) / (u @ u)
    return bent @ (on + (np.eye(3) - on) * thin)


def carry(m, bone, point):
    """Dov'è adesso un punto della scultura che segue quell'osso."""
    was, now, bent = m.carried[bone]
    return now + bent @ (V(*point) - was)


def normals(m):
    """Rifatte sulla forma nuova; restano divise dove lo erano (gli spigoli netti)."""
    a, b, c = (m.pos[m.tris[:, k]] for k in range(3))
    face, out = np.cross(b - a, c - a), np.zeros_like(m.pos)
    for k in range(3):
        np.add.at(out, m.tris[:, k], face)
    same = np.unique(np.c_[m.pos.round(4), m.normal.round(2)], axis=0, return_inverse=True)[1].ravel()
    whole = np.zeros((same.max() + 1, 3))
    np.add.at(whole, same, out)
    return whole[same] / np.maximum(np.linalg.norm(whole[same], axis=1, keepdims=True), 1e-9)
