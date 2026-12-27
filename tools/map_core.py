"""Strumenti del forno delle mappe (tools/map_bake.py), buoni per ogni mappa.

Qui non c'e' nessuna mappa: ci sono le due schede che una ricetta riempie
(Obstacle e MapBuild) e gli attrezzi per scriverla e controllarla: rumore,
curve morbide, distanze, punti vietati, pendenze, regioni collegate, altezze
in un punto, la linea dove ci si ferma, la griglia di dove si puo' stare, quella
delle strade, il tetto di terreno e rocce, il pavimento dell'occhio della camera, luce cotta del
rilievo, scrittura dei file per Godot (PNG delle altezze, PNG a tre canali e
.tres).
Le rocce sono in map_rocks.py.

Assi: x cresce verso est, z verso sud (verso la camera). Le altezze sono una
tabella: una riga per z, una colonna per x, estremi compresi.
"""

import math
import re
from collections import deque
from dataclasses import dataclass, field, replace

import numpy as np
from PIL import Image

# Lato di una casella della griglia dei punti vietati (come la griglia dell'orda).
BLOCK_CELL = 1.0
STOP_SAMPLE = 0.05  # quanto e' fitta la linea dove ci si ferma, prima di prenderne i punti
# I valori della griglia di dove si puo' stare (walk.png), come in MapShape. "rock" e' anche
# l'orlo del bordo.
WALK_OUTSIDE = 1
WALK_MARKS = {"rock": 2, "water": 3}
MARK_SLACK = 0.001  # quanto si allargano ancora i segni: gli arrotondamenti del gioco
# I bit della griglia delle strade (routes.png), come in MapShape.
ROUTE_NO_WALK = 1  # chiusa per chi cammina
ROUTE_NO_FLOAT = 2  # chiusa per chi fluttua


# ---------------------------------------------------------------------------
# Le schede


@dataclass
class Obstacle:
    """Una forma che non si attraversa: una spezzata con uno spessore."""

    kind: str  # "rock" | "water" | "border"
    points: list[tuple[float, float]]  # spezzata, in unita' del mondo (x, z)
    radius: float  # meta' spessore
    height: float  # quanto sporge dal terreno (0 per l'acqua)
    closed: bool  # la spezzata si richiude (il bordo)
    stops_shots: bool  # ferma i proiettili (roccia e bordo si', acqua no)
    role: str = ""  # per una roccia, cos'e': "wall" (la parete bassa) | "boulders"
    name: str = ""  # come la chiama la ricetta, per i messaggi


def of_kind(build, kind):
    return [o for o in build.obstacles if o.kind == kind]


def spot_name(point):
    """Un punto (x, z) scritto nei messaggi."""
    return f"({point[0]:.1f}, {point[1]:.1f})"


def the_only(obstacles, kind, what):
    """L'unico ostacolo di un tipo ("border" | "water"). Se manca, o se sono di piu',
    il forno si ferma e dice `what` non trova."""
    found = [obstacle for obstacle in obstacles if obstacle.kind == kind]
    if len(found) != 1:
        raise SystemExit(f"La ricetta ha {len(found)} ostacoli \"{kind}\" ({what}): ne serve uno.")
    return found[0]


def rocks_by_role(obstacles):
    """Le rocce della ricetta: ([la parete bassa, se c'e'], [i gruppi di massi])."""
    rocks = [obstacle for obstacle in obstacles if obstacle.kind == "rock"]
    walls = [rock for rock in rocks if rock.role == "wall"]
    groups = [rock for rock in rocks if rock.role == "boulders"]
    lost = [rock.name or f"in {rock.points[0]}" for rock in rocks if rock not in walls + groups]
    if lost:
        raise SystemExit(f"Rocce senza ruolo (role = \"wall\" o \"boulders\"): {', '.join(lost)}.")
    return walls, groups


@dataclass
class WaterBuild:
    """Il nastro dell'acqua sopra l'ostacolo "water". Le coppie: (di solito, ai guadi)."""

    look: dict  # i numeri dello shader dell'acqua
    bed: tuple[float, float]  # quanto e' scavato il letto
    drop: tuple[float, float]  # quanto l'acqua sta sotto le rive
    half_width: float  # mezza larghezza del nastro: gli orli finiscono dentro le rive
    ford_ramp: float  # in quanto spazio, oltre il guado, il letto torna profondo
    step: float  # ogni quanto una fila di punti
    source: float  # di quanto prosegue a monte, dentro la roccia
    fall_slope: tuple[float, float]  # da che pendenza comincia a cadere, da quale cade
    froth: float  # quanto e' lunga la schiuma al piede di una cascata
    fall_smooth: float  # su quanto spazio si smussano i gradini su cui cade


@dataclass
class MapBuild:
    """Una mappa sfornata, prima di diventare file."""

    name: str
    # Tutto il terreno disegnato: x e z dell'angolo nord-ovest, larghezza, profondita'.
    rect: tuple[float, float, float, float]
    cell: float  # lato di una cella delle altezze
    height: np.ndarray  # float32 [righe z, colonne x], in unita'
    obstacles: list[Obstacle]
    start: tuple[float, float]
    # I guadi: l'acqua resta un ostacolo solo, ma non ferma chi sta entro
    # ford_width / 2 dal centro di un guado.
    fords: list[tuple[float, float]] = field(default_factory=list)
    ford_width: float = 0.0
    # Quanto spazio si tiene chi cammina o fluttua oltre lo spessore di un ostacolo, per
    # tipo ("rock", "water"). Il bordo non c'e': il suo spessore lo comprende gia'.
    rooms: dict[str, float] = field(default_factory=dict)
    route_cell: float = BLOCK_CELL  # lato di una casella della griglia delle strade
    rock_shapes: list[list] = field(default_factory=list)  # una lista di blocchi per forma
    rocks: list[tuple] = field(default_factory=list)  # (x, z, yaw, scale, mesh_index)
    # Gli oggetti disegnati (map_props.py): il foglio coi disegni (PropSheet), quanto si
    # muove al vento ogni disegno (0-1), dove sta ogni oggetto, i numeri dei loro shader.
    prop_sheet: object | None = None
    prop_sway: list[float] = field(default_factory=list)
    props: list[tuple] = field(default_factory=list)  # (x, z, cell_index, height, mirror)
    prop_look: dict = field(default_factory=dict)
    prop_shadow_look: dict = field(default_factory=dict)
    # Sono sfondo: i limiti di luminosita' e saturazione medie di ogni disegno, in ogni
    # atmosfera; sotto prop_ink_luma un pixel e' contorno e non si conta.
    max_prop_luma: float = 0.0
    max_prop_saturation: float = 0.0
    prop_ink_luma: float = 0.0
    # La luce cotta e i materiali: tabelle [righe z, colonne x, 3] fra 0 e 1; i
    # materiali un punto per ogni altezza, la luce piu' fitta (cosa c'e' in ogni
    # canale: MapLook, in Godot).
    light: np.ndarray | None = None
    mask: np.ndarray | None = None
    # Le atmosfere: un dizionario per ognuna, coi campi di MapMood (i colori
    # come "#rrggbb"), e quella con cui si parte.
    moods: list[dict] = field(default_factory=list)
    default_mood: int = 0
    # I limiti dello sfondo a schermo (luminosita' e saturazione medie).
    max_ground_luma: float = 0.0
    max_ground_saturation: float = 0.0
    # Come si disegna il terreno: i numeri dello shader (nome -> numero, o gruppo
    # di numeri), e come si divide in pezzi (lato di un pezzo in celle; fin dove,
    # dal campo, ha tutte le altezze e fin dove una su due).
    look: dict = field(default_factory=dict)
    water: WaterBuild | None = None
    chunk_cells: int = 0
    full_detail_margin: float = 0.0
    half_detail_margin: float = 0.0


def grid_points(rect, cell):
    """Le x e le z di ogni punto delle altezze, come due tabelle."""
    x0, z0, width, depth = rect
    xs = x0 + np.arange(round(width / cell) + 1) * cell
    zs = z0 + np.arange(round(depth / cell) + 1) * cell
    return np.meshgrid(xs, zs)


def block_centers(rect, cell=BLOCK_CELL):
    """Le x e le z del centro di ogni casella dei punti vietati."""
    x0, z0, width, depth = rect
    xs = x0 + (np.arange(round(width / cell)) + 0.5) * cell
    zs = z0 + (np.arange(round(depth / cell)) + 0.5) * cell
    return np.meshgrid(xs, zs)


# ---------------------------------------------------------------------------
# Curve e rumore


def smoothstep(start, end, value):
    """Da 0 (a `start`) a 1 (a `end`), partendo e arrivando piano."""
    t = np.clip((value - start) / (end - start), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def soft_steps(profile, value):
    """Una scalinata morbida: passa per i punti (distanza, altezza) di `profile`,
    piatta in ognuno, e resta ferma prima del primo e dopo l'ultimo."""
    result = np.full(np.shape(value), float(profile[0][1]))
    for (start, low), (end, high) in zip(profile, profile[1:]):
        result = result + (high - low) * smoothstep(start, end, value)
    return result


def smooth_curve(points, step, closed=False):
    """Una curva morbida che passa per i punti dati (Catmull-Rom), spezzata in
    tratti lunghi circa `step`. Coordinate al centesimo: cosi' i controlli
    vedono gli stessi numeri che finiscono nei file."""
    count = len(points)
    pins = np.array(points, dtype=float)
    curve = []
    for i in range(count if closed else count - 1):
        if closed:
            a, b, c, d = (pins[(i + k) % count] for k in (-1, 0, 1, 2))
        else:
            b, c = pins[i], pins[i + 1]
            a = pins[i - 1] if i > 0 else 2 * b - c
            d = pins[i + 2] if i + 2 < count else 2 * c - b
        pieces = max(1, round(math.dist(b, c) / step))
        for t in np.arange(pieces) / pieces:
            curve.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t**2
                                + (3 * b - a - 3 * c + d) * t**3))
    if not closed:
        curve.append(pins[-1])
    return [(round(float(x), 2), round(float(z), 2)) for x, z in curve]


def noise(x, z, wavelength, seed):
    """Rumore morbido fra -1 e 1 circa: colline larghe circa `wavelength`."""
    rng = np.random.default_rng(seed)
    size = 256
    angles = rng.random((size, size)) * 2 * math.pi
    grad_x, grad_z = np.cos(angles), np.sin(angles)
    u, v = x / wavelength, z / wavelength
    col, row = np.floor(u).astype(int), np.floor(v).astype(int)
    fu, fv = u - col, v - row
    ease_u = fu**3 * (fu * (6 * fu - 15) + 10)
    ease_v = fv**3 * (fv * (6 * fv - 15) + 10)

    def corner(dc, dr):
        c, r = (col + dc) % size, (row + dr) % size
        return grad_x[r, c] * (fu - dc) + grad_z[r, c] * (fv - dr)

    top = corner(0, 0) * (1 - ease_u) + corner(1, 0) * ease_u
    bottom = corner(0, 1) * (1 - ease_u) + corner(1, 1) * ease_u
    return (top * (1 - ease_v) + bottom * ease_v) * math.sqrt(2)


# ---------------------------------------------------------------------------
# Distanze e punti vietati


def polyline_distance(x, z, points, closed=False):
    """Quanto dista ogni punto (x, z) dalla spezzata."""
    ends = list(points) + [points[0]] if closed else list(points)
    if len(ends) == 1:
        return np.hypot(x - ends[0][0], z - ends[0][1])
    best = np.full(np.shape(x), np.inf)
    for (ax, az), (bx, bz) in zip(ends, ends[1:]):
        dx, dz = bx - ax, bz - az
        length2 = dx * dx + dz * dz
        t = np.clip(((x - ax) * dx + (z - az) * dz) / length2, 0.0, 1.0) if length2 else 0.0
        best = np.minimum(best, (x - ax - t * dx) ** 2 + (z - az - t * dz) ** 2)
    return np.sqrt(best)


def polyline_closeness(x, z, points, width):
    """Quanto e' vicina la spezzata: circa 1 sopra di essa, quasi 0 oltre due
    volte `width`. A differenza della distanza non ha spigoli nelle anse, quindi
    il terreno modellato con questa resta liscio."""
    total = np.zeros(np.shape(x))
    for (ax, az), (bx, bz) in zip(points, points[1:]):
        near = np.exp(-((x - (ax + bx) / 2) ** 2 + (z - (az + bz) / 2) ** 2) / width**2)
        total += near * math.dist((ax, az), (bx, bz))
    total /= width * math.sqrt(math.pi)
    return np.tanh(1.6 * total) / math.tanh(1.6)


def polyline_length(points):
    return sum(math.dist(a, b) for a, b in zip(points, points[1:]))


def walk_polyline(points, every, closed=False, rng=None):
    """Camminando lungo la spezzata, un posto ogni `every` unita' (o ogni tanto, a
    caso fra le due misure di `every`): x, z e la direzione in cui si va. Se e'
    aperta il passo si aggiusta perche' un posto cada su ognuno dei due capi."""
    ends = list(points) + [points[0]] if closed else list(points)
    length = polyline_length(ends)
    if rng is None:
        count = max(1, round(length / every))
        marks = np.arange(count + (not closed)) * length / count
    else:
        marks = [0.0]
        while marks[-1] < length:
            marks.append(marks[-1] + rng.uniform(*every))
        marks.pop()
    places, start = [], 0.0
    legs = [(a, b, math.dist(a, b)) for a, b in zip(ends, ends[1:])]
    at = 0
    for mark in marks:
        while at < len(legs) - 1 and mark > start + legs[at][2]:
            start += legs[at][2]
            at += 1
        (ax, az), (bx, bz), long = legs[at]
        along_x, along_z = (bx - ax) / long, (bz - az) / long
        places.append((ax + along_x * (mark - start), az + along_z * (mark - start),
                       (along_x, along_z)))
    return places


def inside_polygon(x, z, points):
    """Vero per i punti dentro la spezzata chiusa."""
    inside = np.zeros(np.shape(x), dtype=bool)
    for (ax, az), (bx, bz) in zip(points, points[1:] + points[:1]):
        if az != bz:
            crosses = (az > z) != (bz > z)
            inside ^= crosses & (x < ax + (z - az) * (bx - ax) / (bz - az))
    return inside


def polygon_depth(points):
    """Per una spezzata chiusa, la funzione che dice quanto ogni punto (x e z in fila) le sta
    dentro: la distanza dal suo filo, negativa fuori. E' lo stesso conto di polyline_distance
    (chiusa) e di inside_polygon, fatto su tutti i lati insieme: serve dove i punti sono
    pochi e le domande tantissime (le pietre del bordo). Chi cambia quelle due cambia anche
    questa."""
    edge_x, edge_z = np.array(points).T
    side_x, side_z = np.roll(edge_x, -1) - edge_x, np.roll(edge_z, -1) - edge_z
    side_long = np.maximum(side_x**2 + side_z**2, 1e-12)
    side_lean = side_x / np.where(side_z == 0.0, 1.0, side_z)

    def depth(x, z):
        x, z = x[:, None], z[:, None]
        along = np.clip(((x - edge_x) * side_x + (z - edge_z) * side_z) / side_long, 0.0, 1.0)
        away = np.sqrt(((x - edge_x - along * side_x) ** 2 + (z - edge_z - along * side_z) ** 2).min(axis=1))
        crossed = (((edge_z > z) != (edge_z + side_z > z)) & (side_z != 0.0)
                   & (x < edge_x + (z - edge_z) * side_lean))
        return np.where(crossed.sum(axis=1) % 2 == 1, away, -away)

    return depth


def nearest_on_line(points, line):
    """Il punto di una spezzata chiusa piu' vicino a ognuno dei `points` [n, 2]."""
    line = np.asarray(line, dtype=float)
    side = np.roll(line, -1, axis=0) - line
    long = np.maximum((side**2).sum(axis=1), 1e-12)
    along = np.clip(((points[:, None] - line) * side).sum(axis=2) / long, 0.0, 1.0)
    near = line + along[..., None] * side
    best = ((points[:, None] - near) ** 2).sum(axis=2).argmin(axis=1)
    return near[np.arange(len(points)), best]


def blocked_at(build, kinds, x, z, rooms=None):
    """Vero dove (x, z) sta dentro un ostacolo di uno dei tipi dati.
    Il bordo vieta la sua fascia e tutto quello che c'e' fuori; l'acqua non
    vieta i guadi. Con `rooms` (tipo -> spazio, come build.rooms) ogni ostacolo e' piu'
    largo di tanto; il cerchio di un guado resta com'e'. E' la regola di is_free in
    scripts/resources/map_shape.gd: chi cambia questa cambia anche quella."""
    rooms = rooms or {}
    blocked = np.zeros(np.shape(x), dtype=bool)
    for obstacle in build.obstacles:
        if obstacle.kind not in kinds:
            continue
        hit = polyline_distance(x, z, obstacle.points, obstacle.closed) <= obstacle.radius + rooms.get(obstacle.kind, 0.0)
        if obstacle.kind == "border":
            hit |= ~inside_polygon(x, z, obstacle.points)
        elif obstacle.kind == "water":
            for ford_x, ford_z in build.fords:
                hit &= np.hypot(x - ford_x, z - ford_z) > build.ford_width / 2
        blocked |= hit
    return blocked


def blocked_grid(build, kinds, rooms=None):
    """La griglia dei punti vietati: una casella ogni unita', giudicata al centro."""
    return blocked_at(build, kinds, *block_centers(build.rect), rooms)


def stop_line(build, step):
    """I punti dove si ferma chi cammina, lungo tutto il bordo: la sua spezzata portata
    in dentro di un raggio (il limite di blocked_at), un punto ogni `step` unita' circa.
    Una riga (x, z) per punto; nessuna se il bordo non c'e' o non lascia spazio."""
    borders = [obstacle for obstacle in build.obstacles if obstacle.kind == "border"]
    if not borders:
        return np.empty((0, 2))
    border = borders[0]
    pins, radius = np.array(border.points, dtype=float), border.radius
    pins = pins[np.hypot(*(np.roll(pins, -1, axis=0) - pins).T) > 0]
    after = np.roll(pins, -1, axis=0)
    along = (after - pins) / np.hypot(*(after - pins).T)[:, None]
    inward = np.column_stack((-along[:, 1], along[:, 0]))
    x, z = pins.T
    if np.sum(x * np.roll(z, -1) - np.roll(x, -1) * z) < 0:
        inward = -inward  # il giro e' al contrario
    found = []
    for here, to, side, side_before in zip(pins, after, inward, np.roll(inward, 1, axis=0)):
        # Attorno a ogni vertice un arco, poi il lato; cio' che finisce troppo vicino al
        # bordo (i vertici che sporgono) si butta.
        turn = math.atan2(side_before[0] * side[1] - side_before[1] * side[0], side_before @ side)
        start = math.atan2(side_before[1], side_before[0])
        angles = start + turn * np.linspace(0, 1, max(2, math.ceil(abs(turn) * radius / STOP_SAMPLE)))
        found.append(here + radius * np.column_stack((np.cos(angles), np.sin(angles))))
        pieces = max(1, math.ceil(math.dist(here, to) / STOP_SAMPLE))
        found.append(here + side * radius + (to - here) * (np.arange(pieces + 1) / pieces)[:, None])
    found = np.vstack(found)
    good = (polyline_distance(*found.T, border.points, closed=True) >= radius - 1e-6)
    good &= inside_polygon(*found.T, border.points)
    line = found[good]
    line = line[np.hypot(*(np.roll(line, -1, axis=0) - line).T) > 1e-9]
    if len(line) < 3:
        return np.empty((0, 2))
    return np.array([place[:2] for place in walk_polyline(list(map(tuple, line)), step, closed=True)])


def walk_grid(build):
    """Dove si puo' stare, un byte per ognuna delle altezze: 1 oltre la linea dove ci si
    ferma (o sopra); dentro, 2 dove una roccia o il bordo sono vicini, 3 dove lo e' l'acqua
    (la roccia vince: ferma anche chi fluttua), 0 dove si passa. I segni 2 e 3 sono larghi
    (near_blocked): in una cella con 0 ogni punto e' libero, non solo il centro."""
    x, z = grid_points(build.rect, build.cell)
    grid = np.zeros(x.shape, dtype=np.uint8)
    line = stop_line(build, build.cell)
    if len(line):
        depth = polygon_depth(line)
        for row in range(len(grid)):  # una riga alla volta: tutte insieme non stanno in memoria
            grid[row] = depth(x[row], z[row]) <= 0.0
    inside = grid != WALK_OUTSIDE
    grid[inside & near_blocked(build, {"water"}, x, z)] = WALK_MARKS["water"]
    grid[inside & near_blocked(build, {"rock", "border"}, x, z)] = WALK_MARKS["rock"]
    return grid


def near_blocked(build, kinds, x, z):
    """Vero dove entro mezza diagonale di una cella delle altezze da (x, z) c'e' un punto
    vietato da uno dei tipi dati, spazio di chi cammina compreso. E' blocked_at con gli
    ostacoli piu' larghi di tanto e i guadi piu' stretti di altrettanto: mai meno del
    giusto, un filo di piu' solo negli spigoli fra acqua e guado."""
    wide = build.cell * math.sqrt(0.5) + MARK_SLACK
    rooms = {kind: build.rooms.get(kind, 0.0) + wide for kind in kinds}
    return blocked_at(replace(build, ford_width=build.ford_width - 2 * wide), kinds, x, z, rooms)


def route_grid(build):
    """La griglia delle strade, per chi cerca la via: un byte per casella di `route_cell`,
    giudicata al centro come blocked_grid con lo spazio di chi cammina. ROUTE_NO_WALK dove
    non si cammina, ROUTE_NO_FLOAT dove non si fluttua."""
    x, z = block_centers(build.rect, build.route_cell)
    solid = blocked_at(build, {"rock", "border"}, x, z, build.rooms)
    wet = blocked_at(build, {"water"}, x, z, build.rooms)
    return ((solid | wet) * ROUTE_NO_WALK + solid * ROUTE_NO_FLOAT).astype(np.uint8)


# ---------------------------------------------------------------------------
# Il tetto: terreno e rocce insieme


def rim_rocks(build):
    """Le rocce del bordo: ogni roccia e' dell'ostacolo a cui e' piu' vicina, e le altre
    sono della parete bassa e dei massi dentro il campo."""
    if not build.rocks:
        return []
    x, z = np.array([rock[:2] for rock in build.rocks]).T
    nearest = {"border": np.full(len(x), np.inf), "rock": np.full(len(x), np.inf)}
    for obstacle in build.obstacles:
        if obstacle.kind in nearest:
            away = polyline_distance(x, z, obstacle.points, obstacle.closed) - obstacle.radius
            nearest[obstacle.kind] = np.minimum(nearest[obstacle.kind], away)
    return [rock for rock, own in zip(build.rocks, nearest["border"] <= nearest["rock"]) if own]


def roof(build, rocks=None):
    """Il tetto: una tabella sul passo delle altezze, il piu' alto fra il terreno e la
    cima delle rocce (tutte, o solo quelle di `rocks`). Ogni cella prende il suo punto di
    roccia piu' alto e lo da' ai suoi quattro angoli: cosi', mediando fra i vicini, il
    tetto non sta mai sotto la pietra vera."""
    # Qui dentro e non in cima: map_rocks usa gia' gli attrezzi di questo file.
    from map_rocks import highest_rock

    rocks = build.rocks if rocks is None else rocks
    cells = highest_rock(build.height, build.rect, build.cell, build.rock_shapes, rocks)
    around = np.pad(cells, 1, constant_values=-np.inf)
    corners = np.maximum.reduce([around[:-1, :-1], around[1:, :-1], around[:-1, 1:], around[1:, 1:]])
    return np.maximum(build.height, corners).astype(np.float32)


def eye_floor(top, cell, fall):
    """Il pavimento dell'occhio: `top` (il tetto) con una falda che attorno a ogni cosa alta
    scende di `fall` per unita'. In ogni punto e' il massimo, su tutti i punti q, di
    top[q] - fall * distanza(q, p): il conto esatto, non un'approssimazione. Percio' non sta
    mai sotto `top`, e fra due punti non cambia mai piu' di `fall` per la loro distanza."""
    # La tabella si fa scorrere di ogni passo possibile. Oltre `reach` celle anche il punto
    # piu' alto, scendendo, e' gia' sotto il piu' basso.
    reach = float(top.max() - top.min()) / (fall * cell)
    rows, cols = top.shape
    down, right = (min(int(reach), side - 1) for side in top.shape)
    level = top.copy()
    for dr in range(-down, down + 1):
        for dc in range(-right, right + 1):
            away = math.hypot(dr, dc)
            if 0.0 < away <= reach:
                here = level[max(dr, 0):rows + min(dr, 0), max(dc, 0):cols + min(dc, 0)]
                there = top[max(-dr, 0):rows + min(-dr, 0), max(-dc, 0):cols + min(-dc, 0)]
                np.maximum(here, there - top.dtype.type(fall * cell * away), out=here)
    return level


# ---------------------------------------------------------------------------
# Misure


def slope_degrees(height, cell):
    """La pendenza in ogni punto, in gradi."""
    along_z, along_x = np.gradient(height.astype(float), cell)
    return np.degrees(np.arctan(np.hypot(along_x, along_z)))


def label_regions(free):
    """Numera le regioni di caselle vere che si toccano per un lato.
    Restituisce la tabella dei numeri (0 = casella falsa) e quante sono."""
    labels = np.zeros(free.shape, dtype=int)
    rows, cols = free.shape
    count = 0
    for seed in zip(*np.nonzero(free)):
        if labels[seed]:
            continue
        count += 1
        labels[seed] = count
        queue = deque([seed])
        while queue:
            r, c = queue.popleft()
            for near in ((r - 1, c), (r + 1, c), (r, c - 1), (r, c + 1)):
                if (0 <= near[0] < rows and 0 <= near[1] < cols
                        and free[near] and not labels[near]):
                    labels[near] = count
                    queue.append(near)
    return labels, count


def window_drop(height, use, columns, rows):
    """Per ogni finestra di rows x columns punti, il dislivello fra il punto
    piu' alto e il piu' basso, contando solo i punti dove `use` e' vero."""
    def slide(table, pick):
        view = np.lib.stride_tricks.sliding_window_view
        table = pick(view(table, columns, axis=1), axis=-1)
        return pick(view(table, rows, axis=0), axis=-1)

    drop = (slide(np.where(use, height, -np.inf), np.max)
            - slide(np.where(use, height, np.inf), np.min))
    return np.maximum(drop, 0.0)  # le finestre senza punti buoni valgono 0


def height_at(height, rect, cell, x, z):
    """L'altezza nei punti (x, z), mediata fra le quattro vicine (come
    MapShape.height_at nel gioco). Fuori vale il bordo."""
    rows, cols = height.shape
    column = np.clip((np.asarray(x) - rect[0]) / cell, 0, cols - 1)
    row = np.clip((np.asarray(z) - rect[1]) / cell, 0, rows - 1)
    left = np.minimum(column.astype(int), cols - 2)
    top = np.minimum(row.astype(int), rows - 2)
    u, v = column - left, row - top
    upper = height[top, left] * (1 - u) + height[top, left + 1] * u
    lower = height[top + 1, left] * (1 - u) + height[top + 1, left + 1] * u
    return upper * (1 - v) + lower * v


# ---------------------------------------------------------------------------
# La luce cotta

SHADOW_STRIDE = 0.5  # il raggio verso il sole avanza di mezza cella alla volta
SHADOW_SMOOTH = 0.8  # e l'ombra trovata si sfoca di questo tanto, in celle


def blur(table, radius):
    """La tabella sfocata: ogni punto diventa la media dei vicini entro circa
    `radius` punti (campana di Gauss; oltre il bordo vale il bordo)."""
    reach = max(1, math.ceil(radius * 3))
    weights = np.exp(-0.5 * (np.arange(-reach, reach + 1) / radius) ** 2)
    weights /= weights.sum()
    result = table.astype(float)
    for axis in (0, 1):
        pad = [(reach, reach) if a == axis else (0, 0) for a in (0, 1)]
        padded = np.pad(result, pad, mode="edge")
        result = np.zeros_like(result)
        for shift, weight in enumerate(weights):
            piece = [slice(None), slice(None)]
            piece[axis] = slice(shift, shift + table.shape[axis])
            result += weight * padded[tuple(piece)]
    return result


def cast_shadow(ground, casters, rect, cell, shadow_reach, soft, spread, tallest):
    """Dove arriva il sole sul terreno `ground`, quando a fare ombra sono le altezze
    `casters` (lo stesso terreno, o il terreno con sopra le rocce), alte al piu'
    `tallest` piu' di chi la riceve. `shadow_reach` e' di quanto si sposta un'ombra a
    terra (x, z) per ogni unita' di altezza di chi la fa: il sole sta dalla parte
    opposta. Restituisce due tabelle. La prima, fra 0 e 1, vale 0.5 proprio sul filo
    dell'ombra, di piu' al sole e di meno all'ombra: chi disegna taglia a meta' e il
    filo resta netto a ogni ingrandimento. `soft` e' di quante unita' di altezza un
    ostacolo deve superare il raggio perche' l'ombra sia piena; `spread` di quanto
    questo cresce per ogni unita' di distanza dall'ostacolo (le ombre lunghe hanno il
    bordo piu' largo). La seconda dice fin dove l'ombra arriva in alto, in unita'
    sopra il terreno: serve a chi al terreno non sta raso, cioe' le rocce."""
    x, z = grid_points(rect, cell)
    length = math.hypot(*shadow_reach)
    stride = cell * SHADOW_STRIDE  # quanto avanza il raggio verso il sole a ogni passo
    step_x, step_z = (-shadow_reach[0] / length * stride, -shadow_reach[1] / length * stride)
    rise = stride / length  # e quanto sale
    over = np.full(ground.shape, -np.inf)
    ceiling = np.zeros(ground.shape)
    for step in range(1, math.ceil(tallest / rise) + 2):
        above = (height_at(casters, rect, cell, x + step * step_x, z + step * step_z)
                 - ground - step * rise)
        over = np.maximum(over, above / (soft + spread * step * stride))
        ceiling = np.maximum(ceiling, above)
    # Un filo di sfocatura toglie la scaletta che il raggio a passi lascia sul bordo.
    return blur(np.clip(0.5 - 0.5 * over, 0.0, 1.0), SHADOW_SMOOTH), ceiling


def corners(height, cell, spans, gain):
    """Angoli chiusi e spigoli: quanto ogni punto sta sotto (meno di 0.5) o
    sopra (piu' di 0.5) la media dei suoi dintorni. `spans` sono le larghezze
    dei dintorni, in unita'; `gain` quanto conta un'unita' di dislivello."""
    above = sum(height - blur(height, span / cell) for span in spans) / len(spans)
    return np.clip(0.5 + gain * above, 0.0, 1.0)


def bake_light(height, rect, cell, shadow_reach, soft, spread, corner_spans, corner_gain):
    """La luce cotta del terreno nudo, [righe, colonne, 3]: rosso = sole/ombra, blu =
    fin dove arriva in alto l'ombra, in unita' (cast_shadow); verde = angoli chiusi e
    spigoli (corners)."""
    ground = height.astype(float)
    sun, ceiling = cast_shadow(ground, ground, rect, cell, shadow_reach, soft, spread,
                               float(np.ptp(ground)))
    return np.dstack((sun, corners(ground, cell, corner_spans, corner_gain), ceiling))


# ---------------------------------------------------------------------------
# I file per Godot


def write_height_png(path, height):
    """Le altezze in un PNG a 16 bit: rosso = byte alto, verde = byte basso,
    fra la piu' bassa e la piu' alta, che restituisce."""
    low = math.floor(float(height.min()) * 1000) / 1000
    high = math.ceil(float(height.max()) * 1000) / 1000
    code = np.rint((height.astype(float) - low) / (high - low) * 65535).astype(np.uint16)
    pixels = np.dstack((code >> 8, code & 255, np.zeros_like(code))).astype(np.uint8)
    Image.fromarray(pixels).save(path)
    return low, high


def read_height_png(path, low, high):
    """Le altezze scritte da write_height_png, fra gli estremi che aveva restituito."""
    with Image.open(path) as image:
        pixels = np.array(image.convert("RGB")).astype(float)
    return low + (pixels[..., 0] * 256 + pixels[..., 1]) * height_step(low, high)


def height_step(low, high):
    """Quanto vale uno scalino di quelle immagini: arrotondando si sbaglia al piu' di mezzo."""
    return (high - low) / 65535


def read_tres_numbers(path, name):
    """I numeri di una voce di un file .tres del gioco, per esempio quelli di
    "shadow_reach = Vector2(0.4, 0.7)": il forno legge dal gioco invece di
    ricopiare."""
    found = re.search(rf"^{re.escape(name)} = (?:\w+\()?([-\d., e]+)\)?$",
                      path.read_text(encoding="utf-8"), re.M)
    if not found:
        raise SystemExit(f"{path.name}: manca la voce {name}.")
    return tuple(float(number) for number in found.group(1).split(","))


def write_rgb_png(path, table):
    """Una tabella [righe, colonne, 3] fra 0 e 1 in un PNG a 8 bit per canale."""
    Image.fromarray(np.rint(np.clip(table, 0.0, 1.0) * 255).astype(np.uint8)).save(path)


def tres_number(value):
    return str(round(float(value), 4))


def tres_bool(value):
    return "true" if value else "false"


def tres_call(kind, values):
    """Un valore come Vector2(...), Rect2(...) o PackedFloat32Array(...)."""
    return f"{kind}({', '.join(tres_number(v) for v in values)})"


def tres_color(code):
    """Un colore scritto "#rrggbb" come Color(r, g, b, 1)."""
    red, green, blue = (int(code[at:at + 2], 16) / 255 for at in (1, 3, 5))
    return tres_call("Color", (red, green, blue, 1.0))


def tres_value(value):
    """Un numero, o un gruppo di due o tre numeri come Vector2 o Vector3."""
    if isinstance(value, (tuple, list)):
        return tres_call(f"Vector{len(value)}", value)
    return tres_number(value)


def tres_points(points):
    return tres_call("PackedVector2Array", [v for point in points for v in point])


def write_tres(path, script_class, ext_resources, sub_resources, properties):
    """Scrive una Resource di Godot.
    ext_resources: (id, tipo, percorso res://); sub_resources: (id, id dello
    script, proprieta'); proprieta': (nome, valore gia' scritto alla Godot).
    L'id "script" e' lo script della Resource principale."""
    lines = [f'[gd_resource type="Resource" script_class="{script_class}" format=3]', ""]
    lines += [f'[ext_resource type="{kind}" path="{where}" id="{ident}"]'
              for ident, kind, where in ext_resources]

    def block(header, script, values):
        lines.extend(["", header, f'script = ExtResource("{script}")'])
        lines.extend(f"{name} = {value}" for name, value in values)

    for ident, script, values in sub_resources:
        block(f'[sub_resource type="Resource" id="{ident}"]', script, values)
    block("[resource]", "script", properties)
    path.write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")


def write_material(path, shader, parameters):
    """Scrive un materiale di Godot (ShaderMaterial): lo shader, al suo percorso
    res://, e i suoi numeri (nome -> numero o gruppo di numeri)."""
    lines = ['[gd_resource type="ShaderMaterial" format=3]', "",
             f'[ext_resource type="Shader" path="{shader}" id="shader"]', "",
             "[resource]", 'shader = ExtResource("shader")']
    lines += [f"shader_parameter/{name} = {tres_value(value)}" for name, value in parameters.items()]
    path.write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")
