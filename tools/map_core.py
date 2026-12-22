"""Strumenti del forno delle mappe (tools/map_bake.py), buoni per ogni mappa.

Qui non c'e' nessuna mappa: ci sono le due schede che una ricetta riempie
(Obstacle e MapBuild) e gli attrezzi per scriverla e controllarla: rumore,
curve morbide, distanze, punti vietati, pendenze, regioni collegate, altezze
in un punto, rocce a facce piatte, luce cotta del rilievo, scrittura dei file
per Godot (PNG delle altezze, PNG a tre canali, OBJ delle rocce e .tres).

Assi: x cresce verso est, z verso sud (verso la camera). Le altezze sono una
tabella: una riga per z, una colonna per x, estremi compresi.
"""

import math
import re
from collections import deque
from dataclasses import dataclass, field

import numpy as np
from PIL import Image

# Lato di una casella della griglia dei punti vietati (come la griglia dell'orda).
BLOCK_CELL = 1.0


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
    rock_shapes: list[list] = field(default_factory=list)  # una lista di blocchi per forma
    rocks: list[tuple] = field(default_factory=list)  # (x, z, yaw, scale, mesh_index)
    props: list[tuple] = field(default_factory=list)  # (x, z, cell_index, height, mirror)
    # La luce cotta e i materiali: tabelle [righe z, colonne x, 3] fra 0 e 1; i
    # materiali un punto per ogni altezza, la luce piu' fitta (cosa c'e' in ogni
    # canale: MapData, in Godot).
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
    chunk_cells: int = 0
    full_detail_margin: float = 0.0
    half_detail_margin: float = 0.0


def grid_points(rect, cell):
    """Le x e le z di ogni punto delle altezze, come due tabelle."""
    x0, z0, width, depth = rect
    xs = x0 + np.arange(round(width / cell) + 1) * cell
    zs = z0 + np.arange(round(depth / cell) + 1) * cell
    return np.meshgrid(xs, zs)


def block_centers(rect):
    """Le x e le z del centro di ogni casella dei punti vietati."""
    x0, z0, width, depth = rect
    xs = x0 + (np.arange(round(width / BLOCK_CELL)) + 0.5) * BLOCK_CELL
    zs = z0 + (np.arange(round(depth / BLOCK_CELL)) + 0.5) * BLOCK_CELL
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


def blocked_at(build, kinds, x, z):
    """Vero dove (x, z) sta dentro un ostacolo di uno dei tipi dati.
    Il bordo vieta la sua fascia e tutto quello che c'e' fuori; l'acqua non
    vieta i guadi."""
    blocked = np.zeros(np.shape(x), dtype=bool)
    for obstacle in build.obstacles:
        if obstacle.kind not in kinds:
            continue
        hit = polyline_distance(x, z, obstacle.points, obstacle.closed) <= obstacle.radius
        if obstacle.kind == "border":
            hit |= ~inside_polygon(x, z, obstacle.points)
        elif obstacle.kind == "water":
            for ford_x, ford_z in build.fords:
                hit &= np.hypot(x - ford_x, z - ford_z) > build.ford_width / 2
        blocked |= hit
    return blocked


def blocked_grid(build, kinds):
    """La griglia dei punti vietati: una casella ogni unita', giudicata al centro."""
    return blocked_at(build, kinds, *block_centers(build.rect))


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
    MapData.height_at nel gioco). Fuori vale il bordo."""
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
# Le rocce
#
# Una roccia e' fatta di blocchi, e un blocco e' cio' che resta fra tanti tagli
# piani: ogni riga (nx, ny, nz, d) tiene i punti dove n . p <= d. Cosi' le facce
# sono piatte e gli spigoli netti, come pietra spaccata. La quota 0 e' il terreno.

EDGE_PLAIN, EDGE_INK = 0.0, 0.5  # cosa si disegna su uno spigolo; oltre, riga di luce


def cut_plane(azimuth, from_up, through):
    """Un taglio che guarda verso `azimuth` (gradi: 0 = est, 90 = sud), girato di
    `from_up` gradi dalla verticale (0 = guarda in su, 90 = di lato), per il punto
    `through`."""
    around, up = math.radians(azimuth), math.radians(from_up)
    normal = np.array([math.cos(around) * math.sin(up), math.cos(up),
                       math.sin(around) * math.sin(up)])
    return np.append(normal, normal @ np.asarray(through, dtype=float))


def block_faces(planes):
    """Le facce di un blocco: (taglio, vertici in giro, taglio che sta oltre ogni lato)."""
    faces = []
    for own, plane in enumerate(planes):
        normal = plane[:3]
        side = np.cross(normal, (1.0, 0.0, 0.0) if abs(normal[0]) < 0.7 else (0.0, 0.0, 1.0))
        side /= np.linalg.norm(side)
        other = np.cross(normal, side)
        center = normal * plane[3]
        corners = [center + 100.0 * (a * side + b * other)
                   for a, b in ((1, 1), (-1, 1), (-1, -1), (1, -1))]
        beyond = [None] * 4  # beyond[i]: il taglio oltre il lato da corners[i] al prossimo
        for number, knife in enumerate(planes):
            if number == own:
                continue
            depth = [float(knife[:3] @ corner - knife[3]) for corner in corners]
            kept, kept_beyond = [], []
            for i, (corner, d) in enumerate(zip(corners, depth)):
                after, d_after = corners[(i + 1) % len(corners)], depth[(i + 1) % len(corners)]
                if d <= 0:
                    kept.append(corner)
                    kept_beyond.append(beyond[i])
                if (d <= 0) != (d_after <= 0):
                    kept.append(corner + (after - corner) * (d / (d - d_after)))
                    # Uscendo si segue il coltello; rientrando, il lato di prima.
                    kept_beyond.append(number if d <= 0 else beyond[i])
            corners, beyond = kept, kept_beyond
            if len(corners) < 3:
                break
        if len(corners) >= 3:
            faces.append((own, np.array(corners), beyond))
    return faces


def block_top(planes, x, z):
    """La quota della cima di un blocco in ogni punto (x, z); -inf dove non c'e'."""
    top, bottom = np.full(np.shape(x), np.inf), np.full(np.shape(x), -np.inf)
    for nx, ny, nz, d in planes:
        if ny > 1e-9:
            top = np.minimum(top, (d - nx * x - nz * z) / ny)
        elif ny < -1e-9:
            bottom = np.maximum(bottom, (d - nx * x - nz * z) / ny)
        else:
            top = np.where(nx * x + nz * z <= d, top, -np.inf)
    return np.where(top > bottom, top, -np.inf)


def shape_vertices(blocks):
    return np.vstack([corners for planes in blocks for _, corners, _ in block_faces(planes)])


def place_points(rock, points):
    """I punti (x, y, z) di una forma, nel mondo: y resta contata dal terreno.
    La girata e' quella di Basis(Vector3.UP, yaw) in Godot."""
    x, z, yaw, scale, _ = rock
    cos, sin = math.cos(yaw), math.sin(yaw)
    px, py, pz = (points * scale).T
    return np.column_stack((x + px * cos + pz * sin, py, z - px * sin + pz * cos))


def rocks_over(ground, rect, cell, height_of, shapes, rocks, samples):
    """Le altezze `ground` con sopra le rocce: ogni punto e' la media di `samples` x
    `samples` assaggi attorno a lui, perche' il filo delle rocce non faccia scalette.
    `height_of(x, z)` e' la quota del terreno su cui ogni roccia sta appoggiata."""
    result = ground.copy()
    shift = ((np.arange(samples) + 0.5) / samples - 0.5) * cell
    reaches = [float(np.hypot(*shape_vertices(blocks)[:, (0, 2)].T).max()) for blocks in shapes]
    for x, z, yaw, scale, shape in rocks:
        reach = reaches[shape] * scale + cell
        rows, cols = (slice(max(int((center - reach - start) / cell), 0),
                            int((center + reach - start) / cell) + 2)
                      for center, start in ((z, rect[1]), (x, rect[0])))
        patch = result[rows, cols]
        dz = rect[1] + (rows.start + np.arange(patch.shape[0])) * cell - z
        dx = rect[0] + (cols.start + np.arange(patch.shape[1])) * cell - x
        dz, dx, sub_z, sub_x = np.meshgrid(dz, dx, shift, shift, indexing="ij")
        dx, dz = dx + sub_x, dz + sub_z
        cos, sin = math.cos(yaw), math.sin(yaw)
        local_x, local_z = (dx * cos - dz * sin) / scale, (dx * sin + dz * cos) / scale
        top = np.max([block_top(planes, local_x, local_z) for planes in shapes[shape]], axis=0)
        top = np.maximum(float(height_of(x, z)) + top * scale, patch[..., None, None])
        result[rows, cols] = np.maximum(patch, top.mean(axis=(2, 3)))
    return result


def write_rock_obj(path, name, blocks, rims, flat_above, steep_below):
    """Una forma in un file OBJ. Ogni faccia e' un ventaglio di triangoli attorno
    al suo centro, uno per lato, e ogni triangolo porta scritto nelle coordinate
    della trama cosa si disegna sul suo lato (u) e quanto ne dista ogni vertice
    (1 - v, in unita': Godot capovolge v). u: 0 niente; EDGE_INK una riga a
    inchiostro (spigolo fra due facce ripide); da li' a 1 una riga di luce, sempre
    piu' larga (spigolo fra una faccia che guarda in su, con la normale oltre
    `flat_above`, e una ripida, sotto `steep_below`; sta sulla prima). `rims` dice
    quanto e' larga, blocco per blocco (1 = tutta, 0 = niente)."""
    vertices, details, normals, triangles = [], [], [], []
    for planes, block_rim in zip(blocks, rims):
        for own, corners, beyond in block_faces(planes):
            normal = planes[own][:3]
            if normal[1] < -0.5:
                continue  # il fondo e' sotto terra: non si vede mai
            normals.append(normal)
            center = corners.mean(axis=0)
            # In senso antiorario visto da fuori, come vuole il formato.
            turn = np.cross(corners[1] - corners[0], corners[2] - corners[0]) @ normal
            for i, other in enumerate(beyond):
                a, b = corners[i], corners[(i + 1) % len(corners)]
                side = b - a
                length = float(np.linalg.norm(side))
                if length < 1e-4:
                    continue
                away = float(np.linalg.norm(np.cross(side, center - a))) / length
                near = planes[other][1]
                kind = EDGE_PLAIN
                if normal[1] >= flat_above and -0.5 < near < steep_below:
                    kind = EDGE_INK + (1.0 - EDGE_INK) * block_rim if block_rim > 0 else EDGE_PLAIN
                elif max(normal[1], near) < flat_above and near > -0.5:
                    kind = EDGE_INK
                first = len(vertices) + 1
                vertices += [center, a, b] if turn > 0 else [center, b, a]
                details += [(kind, 1.0 - away), (kind, 1.0), (kind, 1.0)]
                triangles.append((first, len(normals)))
    number = lambda values: " ".join(f"{value + 0.0:.4f}" for value in values)
    lines = ["# Fatta dal forno delle mappe (tools/map_bake.py): non si ritocca a mano.", f"o {name}"]
    lines += [f"v {number(vertex)}" for vertex in vertices]
    lines += [f"vt {number(detail)}" for detail in details]
    lines += [f"vn {number(normal)}" for normal in normals]
    lines += ["f " + " ".join(f"{first + k}/{first + k}/{normal}" for k in range(3))
              for first, normal in triangles]
    path.write_text("\n".join(lines).replace("-0.0000", "0.0000") + "\n", encoding="utf-8",
                    newline="\n")
    return len(triangles)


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


def shade_rocks(light, height, rect, cell, detail, shapes, rocks, samples, shadow_reach, soft,
                contact, contact_span, ceiling_span):
    """Aggiunge le rocce alla luce cotta del terreno (bake_light), su una griglia
    `detail` volte piu' fitta: la loro ombra, e il buio ai loro piedi (`contact` per
    ogni unita' di roccia nei dintorni, larghi `contact_span`). Il blu esce fra 0 e 1
    (1 = `ceiling_span` unita' sopra il terreno, o piu')."""
    fine = cell / detail
    x, z = grid_points(rect, fine)
    sun, corner, ceiling = (height_at(light[..., n], rect, cell, x, z) for n in range(3))
    ground = height_at(height.astype(float), rect, cell, x, z)
    foot_of = lambda at_x, at_z: height_at(height, rect, cell, at_x, at_z)
    covered = rocks_over(ground, rect, fine, foot_of, shapes, rocks, samples)
    rock_sun, rock_ceiling = cast_shadow(ground, covered, rect, fine, shadow_reach, soft, 0.0,
                                         float((covered - ground).max()))
    foot = contact * blur(covered - ground, contact_span / fine)
    return np.dstack((np.minimum(sun, rock_sun), np.clip(corner - foot, 0.0, 1.0),
                      np.clip(np.maximum(ceiling, rock_ceiling) / ceiling_span, 0.0, 1.0)))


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
