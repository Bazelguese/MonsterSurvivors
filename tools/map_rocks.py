"""Le rocce del forno delle mappe (tools/map_bake.py), buone per ogni mappa.

Una ricetta descrive le forme (blocchi coi loro fianchi e tagli) e dove stanno
(RockLayout); qui ci sono le facce, i posti, fin dove arrivano in alto, la loro ombra
nella luce cotta e il file OBJ per Godot. I numeri stanno tutti nella ricetta.
"""

import math
from dataclasses import dataclass

import numpy as np

from map_core import (
    blur, cast_shadow, grid_points, height_at, of_kind, polyline_distance,
    polyline_length, rocks_by_role, spot_name, stop_line, the_only, walk_polyline,
)

ROCK_SAMPLE = 0.05  # il passo con cui si guarda l'impronta delle rocce del bordo
GAP_REACH = 6.0  # la roccia del bordo si cerca fin qui, da dove ci si ferma


@dataclass
class RockRow:
    """Una fila di rocce lungo il bordo."""

    every: tuple[float, float]  # ogni quanto un posto
    turn: float  # di quanti gradi girano a caso
    away: tuple[float, float]  # quanto stanno verso fuori
    kinds: tuple  # (forma, quante volte su uno, altezza)


@dataclass
class RockLayout:
    """Dove stanno le rocce: i numeri, spiegati uno per uno nella ricetta."""

    seed: int
    wall: list[tuple]  # le rocce della parete bassa: (forma, girata, altezza)
    wall_sidestep: float
    groups: list[list]  # i gruppi di massi: (forma, x, z, girata, altezza)
    chip: int  # quale forma e' la scheggia
    chip_every: float
    chip_share: float
    chip_away: tuple[float, float]
    chip_tall: tuple[float, float]
    back: RockRow  # i costoni contro il primo banco del bordo
    back_probe: float  # il banco si misura a questa distanza oltre il bordo...
    back_rise: float  # ...e ci vuole se sale almeno di tanto
    front: RockRow  # i pezzi franati davanti
    front_gap: float
    front_fan: float
    front_tries: int
    front_ahead: tuple[float, float]
    talus_every: tuple[float, float]
    talus_away: float
    talus_away_max: float
    scree_every: tuple[float, float]  # le schegge sul ripiano oltre il bordo: ogni quanto...
    scree_away: tuple[float, float]  # ...e a che distanza dal bordo
    low: float  # fino a questa altezza una roccia e' decorazione, e non chiude niente
    least: float  # una roccia del bordo piu' bassa di cosi' non si mette
    slabs: tuple  # le forme a lastra: hanno una faccia larga, che al sole sembra una cassa...
    sun: tuple[float, float]  # ...quindi non si mettono col davanti verso il sole (x, z: da che parte sta)
    sun_facing: float  # "verso il sole": da questo coseno in su
    water_margin: float


# ---------------------------------------------------------------------------
# Le forme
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


def rock_blocks(blocks, rng, sink, lean, jitter):
    """Una forma della ricetta diventa blocchi: per ognuno i suoi tagli (block_faces).
    Continuano fino a `sink` sotto il terreno (o cominciano dalla loro "base"); il caso
    inclina i fianchi (gradi fra i due di `lean`) e li gira (al piu' `jitter` gradi)."""
    result = []
    for block in blocks:
        at_x, at_z = block["at"]
        top = block["top"]

        def spot(azimuth, distance, y):
            around = math.radians(azimuth)
            return at_x + distance * math.cos(around), y, at_z + distance * math.sin(around)

        planes = [cut_plane(0, 180, (0, block.get("base", -sink), 0)),
                  cut_plane(*block["tilt"], (at_x, top, at_z))]
        for azimuth, distance in block["sides"]:
            turned = azimuth + rng.uniform(-1, 1) * jitter
            planes.append(cut_plane(turned, 90 - rng.uniform(*lean), spot(turned, distance, 0)))
        for azimuth, from_up, bite in block["cuts"]:
            # Dal centro al filo della cima, in quel verso; il taglio ci passa piu' dentro.
            around = math.radians(azimuth)
            toward = np.array([math.cos(around), 0.0, math.sin(around)])
            rim = min((plane[3] - plane[:3] @ (at_x, top, at_z)) / (plane[:3] @ toward)
                      for plane in planes[2:] if plane[:3] @ toward > 1e-6)
            planes.append(cut_plane(azimuth, from_up, spot(azimuth, rim - bite, top)))
        result.append(np.array(planes))
    return result


# ---------------------------------------------------------------------------
# I posti


def place_rocks(layout, shapes, height, rect, cell, obstacles, ceiling):
    """Dove sta ogni roccia, secondo il progetto della ricetta (RockLayout): (x, z,
    girata, scala, forma). `ceiling` e' la quota che le rocce del bordo non superano, in
    ogni punto delle altezze (infinito dove non c'e' limite)."""
    rng = np.random.default_rng(layout.seed)
    tops = [shape_vertices(blocks)[:, 1].max() for blocks in shapes]
    ground = lambda x, z: float(height_at(height, rect, cell, x, z))
    rocks = []

    def put(shape, x, z, yaw, tall):
        # Arrotondate come nel file: cosi' ombre e controlli vedono le stesse rocce.
        rocks.append((round(float(x), 2), round(float(z), 2), round(math.radians(yaw), 3),
                      round(float(tall / tops[shape]), 3), int(shape)))

    def put_chips(obstacle):
        line = obstacle.points + obstacle.points[-2:0:-1]  # andata e ritorno: tutt'attorno
        for x, z, (along_x, along_z) in walk_polyline(line, layout.chip_every, closed=True):
            if rng.random() < layout.chip_share:
                away = obstacle.radius + rng.uniform(*layout.chip_away)
                put(layout.chip, x - along_z * away, z + along_x * away, rng.uniform(-90, 90),
                    rng.uniform(*layout.chip_tall))

    border, water = (the_only(obstacles, kind, what)
                     for kind, what in (("border", "il bordo"), ("water", "il torrente")))
    walls, groups = rocks_by_role(obstacles)
    # La parete bassa puo' non esserci, ma allora non deve avere nemmeno rocce.
    if len(walls) != (1 if layout.wall else 0):
        raise SystemExit(f"Parete bassa: {len(walls)} ostacoli per {len(layout.wall)} rocce scritte "
                         "nella ricetta (ne serve uno, o nessuno senza rocce).")
    if len(groups) != len(layout.groups):
        raise SystemExit(f"Massi: {len(groups)} gruppi fra gli ostacoli, {len(layout.groups)} fra le "
                         "rocce della ricetta: devono essere gli stessi, nello stesso ordine.")
    for wall in walls:
        every = polyline_length(wall.points) / (len(layout.wall) - 1)
        for (x, z, (along_x, along_z)), (shape, yaw, tall) in zip(walk_polyline(wall.points, every),
                                                                  layout.wall, strict=True):
            aside = rng.uniform(-layout.wall_sidestep, layout.wall_sidestep)
            put(shape, x - along_z * aside, z + along_x * aside,
                math.degrees(math.atan2(-along_z, along_x)) + yaw, tall)
        put_chips(wall)
    for group, stones in zip(groups, layout.groups, strict=True):
        first_x, first_z = group.points[0]
        for shape, dx, dz, yaw, tall in stones:
            put(shape, first_x + dx, first_z + dz, yaw, tall)
        put_chips(group)

    rocks += border_rocks(layout, shapes, tops, height, rect, cell, border, water, ceiling, rng)
    return rocks


def smooth_normals(points):
    """In ogni vertice della spezzata chiusa (in senso orario visto dall'alto), verso
    dove e' fuori."""
    line = np.array(points)
    along = np.roll(line, -1, axis=0) - line
    along /= np.linalg.norm(along, axis=1)[:, None]
    along = along + np.roll(along, 1, axis=0)
    along /= np.linalg.norm(along, axis=1)[:, None]
    return np.column_stack((along[:, 1], -along[:, 0]))


def border_rocks(layout, shapes, tops, height, rect, cell, border, water, ceiling, rng):
    """La roccia dove ci si ferma, lungo tutto il bordo: costoni dietro, contro il primo
    banco, pezzi franati davanti, e nessun varco fra loro (vedi la ricetta). Nessuna supera
    `ceiling`."""
    rocks = []
    ground = lambda x, z: height_at(height, rect, cell, x, z)
    line, normals = border.points + border.points[:1], smooth_normals(border.points)
    normals = np.vstack((normals, normals[:1]))
    marks = np.append(0.0, np.cumsum([math.dist(a, b) for a, b in zip(line, line[1:])]))
    # Di ogni forma, i vertici di cio' che spunta da terra e quelli della base.
    seen = [np.vstack([shape_vertices([np.vstack((planes, (0.0, -1.0, 0.0, 0.0)))])
                       for planes in blocks]) for blocks in shapes]
    bases = [v[v[:, 1] < v[:, 1].min() + 0.01] for v in map(shape_vertices, shapes)]

    def station(mark):
        """Il punto del bordo a `mark` dall'inizio, e verso dove e' fuori."""
        at = min(int(np.searchsorted(marks, mark, side="right")) - 1, len(line) - 2)
        t = (mark - marks[at]) / (marks[at + 1] - marks[at])
        out = normals[at] * (1 - t) + normals[at + 1] * t
        return np.array(line[at]) * (1 - t) + np.array(line[at + 1]) * t, out / np.hypot(*out)

    def rise(spot, out):
        beyond = spot + out * layout.back_probe
        return float(ground(*beyond) - ground(*spot))

    def walled(spot, out):
        """Falso dove roccia non ne serve: le bocche del torrente."""
        stop = spot - out * border.radius
        return polyline_distance(*stop, water.points) > water.radius + layout.water_margin

    def stands(row):
        mark = 0.0
        while mark < marks[-1]:
            spot, out = station(mark)
            if walled(spot, out):
                yield spot, out
            mark += rng.uniform(*row.every)

    def pick(row, out, shape=None):
        """(forma, altezza, girata) a caso, secondo la fila; la forma, se non e' data. Il
        davanti guarda il campo: dove quello e' il verso del sole, niente lastre."""
        if shape is None:
            sunny = -(out[0] * layout.sun[0] + out[1] * layout.sun[1]) > layout.sun_facing
            shares = np.array([0.0 if sunny and kind in layout.slabs else share for kind, share, _ in row.kinds])
            shape = row.kinds[rng.choice(len(row.kinds), p=shares / shares.sum())][0]
        low, high = next(tall for kind, _, tall in row.kinds if kind == shape)
        # Tante basse e poche alte.
        return (shape, low + (high - low) * rng.random() ** 1.3,
                math.degrees(math.atan2(-out[0], -out[1])) + rng.uniform(-row.turn, row.turn))

    def make(shape, tall, yaw, spot):
        yaw = (yaw + 180) % 360 - 180
        return (round(float(spot[0]), 2), round(float(spot[1]), 2), round(math.radians(yaw), 3),
                round(float(tall / tops[shape]), 3), int(shape))

    def sound(rock):
        """Vero se la base e' tutta interrata e la roccia non finisce nell'acqua."""
        base = place_points(rock, bases[rock[4]])
        buried = ground(base[:, 0], base[:, 2]) - ground(rock[0], rock[1]) - base[:, 1]
        dry = polyline_distance(base[:, 0], base[:, 2], water.points) > water.radius
        return bool(buried.min() > 0.05 and dry.all())

    edge_x, edge_z = np.array(border.points).T
    side_x, side_z = np.roll(edge_x, -1) - edge_x, np.roll(edge_z, -1) - edge_z
    side_long = np.maximum(side_x**2 + side_z**2, 1e-12)
    side_lean = side_x / np.where(side_z == 0.0, 1.0, side_z)

    def depth(x, z):
        """Quanto ogni punto sta dentro il bordo (negativo: fuori). Lo stesso conto di
        polyline_distance e inside_polygon, su tutti i lati insieme."""
        x, z = x[:, None], z[:, None]
        along = np.clip(((x - edge_x) * side_x + (z - edge_z) * side_z) / side_long, 0.0, 1.0)
        away = np.sqrt(((x - edge_x - along * side_x) ** 2 + (z - edge_z - along * side_z) ** 2).min(axis=1))
        crossed = (((edge_z > z) != (edge_z + side_z > z)) & (side_z != 0.0)
                   & (x < edge_x + (z - edge_z) * side_lean))
        return np.where(crossed.sum(axis=1) % 2 == 1, away, -away)

    def room(rock):
        """Quanto puo' essere alta questa roccia, li' dov'e': fino al limite piu' basso che
        trova sopra la sua impronta."""
        x, z = place_points(rock, seen[rock[4]])[:, (0, 2)].T
        columns, rows = ((np.array((math.floor(v.min()), math.ceil(v.max()))) + (-1, 1)).clip(0, most - 1)
                         for v, most in (((x - rect[0]) / cell, ceiling.shape[1]),
                                         ((z - rect[1]) / cell, ceiling.shape[0])))
        return float(ceiling[rows[0]:rows[1] + 1, columns[0]:columns[1] + 1].min()
                     - ground(rock[0], rock[1]))

    def lowered(shape, tall, yaw, spot):
        """La roccia, abbassata finche' sta sotto il limite; None se non ci sta."""
        for _ in range(4):
            rock = make(shape, tall, yaw, spot)
            most = room(rock)
            if tall <= most:
                return rock
            tall = most - 0.02
            if tall < layout.least:
                return None
        return None

    def fitted(shape, tall, yaw, spot, out, slack):
        """La roccia, spinta finche' il suo davanti sta `slack` oltre la linea dove ci
        si ferma, e abbassata sotto il limite; None se non ci sta."""
        for _ in range(4):
            rock = lowered(shape, tall, yaw, spot)
            if rock is None:
                return None
            tall = rock[3] * tops[shape]
            deepest = depth(*place_points(rock, seen[shape])[:, (0, 2)].T).max()
            spot = spot + out * (deepest - border.radius + slack)
        return lowered(shape, tall, yaw, spot)

    fan = [np.array([[math.cos(a), -math.sin(a)], [math.sin(a), math.cos(a)]])
           for a in map(math.radians, (-layout.front_fan, 0.0, layout.front_fan))]

    def closes(rock, spot, out):
        """Se da qui, guardando verso fuori (dritto, e un po' di qua e di la'), questa
        roccia comincia subito: vero o falso per ognuno dei tre sguardi."""
        stop = spot - out * border.radius
        if math.dist(rock[:2], stop) > 4.0:
            return np.zeros(len(fan), bool)
        far = np.arange(-0.5, layout.front_gap, 0.04)
        x, z = np.stack([stop[:, None] + (turned @ out)[:, None] * far for turned in fan], axis=1)
        wanted = float(ground(*stop)) + layout.low + 0.04 - float(ground(rock[0], rock[1]))
        dx, dz, cos, sin = x - rock[0], z - rock[1], math.cos(rock[2]), math.sin(rock[2])
        local = (dx * cos - dz * sin) / rock[3], (dx * sin + dz * cos) / rock[3]
        return np.any([(rock[3] * block_top(planes, *local) > wanted).any(axis=1)
                       for planes in shapes[rock[4]]], axis=0)

    for spot, out in stands(layout.back):
        shape, tall, yaw = pick(layout.back, out)
        rock = lowered(shape, tall, yaw, spot + out * rng.uniform(*layout.back.away))
        if rise(spot, out) >= layout.back_rise and rock is not None and sound(rock):
            rocks.append(rock)
    # Il davanti: dove manca roccia si provano piu' pezzi e resta quello che chiude di piu'.
    step = layout.front.every[0]
    places = [station(mark) for mark in np.arange(0.0, marks[-1], step)]
    closed = np.array([[not walled(*place)] * len(fan) for place in places])
    for rock in rocks:
        closed |= [closes(rock, *place) for place in places]
    for here in range(len(places)):
        rounds = 0
        while not closed[here].all():
            shape, _, _ = pick(layout.front, places[here][1])
            best = (0.0, None, None)
            for _ in range(layout.front_tries):
                there = places[(here + int(rng.uniform(*layout.front_ahead) / step)) % len(places)]
                _, tall, yaw = pick(layout.front, there[1], shape)
                rock = fitted(shape, tall, yaw, *there, rng.uniform(*layout.front.away))
                if rock is None:
                    continue
                shut = np.zeros_like(closed)
                for at in range(here - 3, here + round(5.0 / step)):
                    shut[at % len(places)] = closes(rock, *places[at % len(places)])
                worth = (shut & ~closed).sum() * rng.uniform(0.6, 1.0)
                if (shut & ~closed)[here].any() and worth > best[0] and sound(rock):
                    best = (worth, rock, shut)
            if best[1]:
                rocks.append(best[1])
                closed |= best[2]
            rounds += 1
            if rounds > 60:
                spot = places[here][0]
                raise SystemExit(f"Il bordo resta aperto in ({spot[0]:.1f}, {spot[1]:.1f}).")

    mark = 0.0  # i sassi rotolati verso il campo
    while mark < marks[-1]:
        spot, out = station(mark)
        away = rng.exponential(layout.talus_away)
        if walled(spot, out) and away < layout.talus_away_max:
            small = 1.0 - away / layout.talus_away_max  # lontano, solo i piu' piccoli
            low, high = layout.chip_tall
            rocks.append(make(layout.chip, low + (high - low) * small * rng.uniform(0.3, 1.0),
                              rng.uniform(-180, 180), spot - out * (border.radius + away)))
        mark += rng.uniform(*layout.talus_every)

    mark = 0.0  # e quelli rimasti sul ripiano, oltre il bordo
    while mark < marks[-1]:
        spot, out = station(mark)
        low, high = layout.chip_tall
        rock = make(layout.chip, rng.uniform(low, high), rng.uniform(-180, 180),
                    spot + out * rng.uniform(*layout.scree_away))
        # Su un gradino sporgerebbe piu' di una decorazione: li' non si mette.
        over = place_points(rock, seen[layout.chip])
        tall = float((ground(rock[0], rock[1]) + over[:, 1] - ground(over[:, 0], over[:, 2])).max())
        if walled(spot, out) and tall < layout.low and rock[3] * tops[layout.chip] <= room(rock) and sound(rock):
            rocks.append(rock)
        mark += rng.uniform(*layout.scree_every)
    return rocks


# ---------------------------------------------------------------------------
# Quanto sono alte, e fin dove arrivano


def highest_rock(height, rect, cell, shapes, rocks):
    """Per ogni cella delle altezze, il punto piu' alto che ci tocca una roccia (-inf dove
    non ce n'e'). E' il conto esatto sulle facce vere: dentro una cella il punto piu' alto
    di una faccia piana e' un suo vertice, o dove un suo spigolo attraversa il lato della
    cella, o un angolo della cella."""
    rows, cols = height.shape[0] - 1, height.shape[1] - 1
    tops = np.full((rows, cols), -np.inf)
    # Gli spigoli di ogni forma: da dove a dove.
    edges = []
    for blocks in shapes:
        sides = [(corners, np.roll(corners, -1, axis=0))
                 for planes in blocks for _, corners, _ in block_faces(planes)]
        edges.append([np.vstack(ends) for ends in zip(*sides)])
    for rock in rocks:
        x, z, yaw, scale, shape = rock
        base = float(height_at(height, rect, cell, x, z))
        # Tutto in celle: (colonna, quota, riga), con la virgola.
        start, end = (place_points(rock, ends) for ends in edges[shape])
        for ends in (start, end):
            ends[:, 0] = (ends[:, 0] - rect[0]) / cell
            ends[:, 1] += base
            ends[:, 2] = (ends[:, 2] - rect[1]) / cell
        found = [start]
        for axis in (0, 2):
            lines = np.arange(math.ceil(start[:, axis].min()), math.floor(start[:, axis].max()) + 1)
            run = end[:, axis] - start[:, axis]
            with np.errstate(divide="ignore", invalid="ignore"):
                share = (lines[:, None] - start[:, axis]) / run
            line, edge = np.nonzero((share > 0) & (share < 1))
            crossing = start[edge] + (end[edge] - start[edge]) * share[line, edge, None]
            crossing[:, axis] = lines[line]
            found.append(crossing)
        # Gli angoli delle celle: la cima della roccia proprio li'.
        column, row = (part.ravel() for part in np.meshgrid(*(
            np.arange(math.ceil(start[:, axis].min()), math.floor(start[:, axis].max()) + 1.0)
            for axis in (0, 2))))
        dx, dz = rect[0] + column * cell - x, rect[1] + row * cell - z
        cos, sin = math.cos(yaw), math.sin(yaw)
        local = (dx * cos - dz * sin) / scale, (dx * sin + dz * cos) / scale
        top = np.max([block_top(planes, *local) for planes in shapes[shape]], axis=0, initial=-np.inf)
        found.append(np.column_stack((column, base + top * scale, row)))
        column, top, row = np.vstack(found).T
        # Un punto sul lato fra due celle e' di tutte e due.
        for off_x in (-1e-6, 1e-6):
            for off_z in (-1e-6, 1e-6):
                at_col, at_row = (np.floor(v).astype(int) for v in (column + off_x, row + off_z))
                good = (at_col >= 0) & (at_col < cols) & (at_row >= 0) & (at_row < rows)
                np.maximum.at(tops, (at_row[good], at_col[good]), top[good])
    return tops


def rock_gaps(stops, floors, height, rect, cell, shapes, rocks, reach, sample):
    """Quanto dista da ogni punto di `stops` (x, z) la roccia piu' vicina che li' supera la
    quota `floors`: la sua impronta, guardata ogni `sample` unita'. `reach` se e' piu'
    lontana di cosi', o se non ce n'e'."""
    gaps = np.full(len(stops), float(reach))
    footprints = []
    for blocks in shapes:
        x, _, z = shape_vertices(blocks).T
        footprints.append((x.min(), x.max(), z.min(), z.max()))
    for x, z, yaw, scale, shape in rocks:
        west, east, north, south = footprints[shape]
        size = scale * max(math.hypot(px, pz) for px in (west, east) for pz in (north, south))
        near = np.nonzero(np.hypot(stops[:, 0] - x, stops[:, 1] - z) < reach + size)[0]
        if not len(near):
            continue
        px, pz = (part.ravel() for part in np.meshgrid(
            np.arange(west, east + sample / scale, sample / scale),
            np.arange(north, south + sample / scale, sample / scale)))
        top = np.max([block_top(planes, px, pz) for planes in shapes[shape]], axis=0)
        solid = np.isfinite(top)
        px, pz, top = px[solid] * scale, pz[solid] * scale, top[solid] * scale
        top += float(height_at(height, rect, cell, x, z))
        cos, sin = math.cos(yaw), math.sin(yaw)
        spot_x, spot_z = x + px * cos + pz * sin, z - px * sin + pz * cos
        for at in near:
            tall = top > floors[at]
            if tall.any():
                away = np.hypot(spot_x[tall] - stops[at, 0], spot_z[tall] - stops[at, 1]).min()
                gaps[at] = min(gaps[at], away)
    return gaps


# ---------------------------------------------------------------------------
# Il controllo del bordo: (passa?, cosa dire)


def stretches(flags):
    """I tratti di fila di una linea chiusa dove `flags` e' vero: i loro indici, in ordine."""
    count = len(flags)
    if flags.all():
        return [np.arange(count)]
    first = int(np.nonzero(~flags)[0][0])  # si comincia da un punto fuori: nessun tratto a cavallo
    order = np.roll(np.arange(count), -first)
    cuts = np.nonzero(np.diff(flags[order].astype(int)))[0] + 1
    return [part for part in np.split(order, cuts) if flags[part[0]]]


def check_rim(build, recipe):
    """Lungo tutto il bordo, anche a sud sull'orlo della gola, ci si ferma davanti a
    roccia vera; escluse solo le due bocche del torrente."""
    border, water = of_kind(build, "border"), of_kind(build, "water")
    for found, what in ((border, "manca il bordo"), (water, "manca il torrente, con le sue due bocche"),
                        (build.rocks, "manca la roccia: nella mappa non ce n'e' nessuna")):
        if not found:
            return False, what
    step = recipe.BORDER_CHECK_STEP
    stops = stop_line(build, step)
    if not len(stops):
        return False, "dentro il bordo non c'e' posto per nessuno"
    wet = np.min([polyline_distance(*stops.T, o.points) - o.radius for o in water],
                 axis=0) <= recipe.BORDER_WATER_MARGIN
    # Conta la roccia che spunta piu' di una decorazione sopra i piedi di chi si ferma.
    floors = height_at(build.height, build.rect, build.cell, *stops.T) + recipe.MAX_DECOR
    gaps = rock_gaps(stops, floors, build.height, build.rect, build.cell, build.rock_shapes,
                     build.rocks, GAP_REACH, ROCK_SAMPLE)
    told = lambda parts: ", ".join(f"{len(part) * step:.1f} unita' da {spot_name(stops[part[0]])} a "
                                   f"{spot_name(stops[part[-1]])}" for part in parts)
    mouths = stretches(wet)
    mouths_ok = len(mouths) == 2 and all(len(part) * step <= recipe.MAX_MOUTH_WIDTH for part in mouths)
    excluded = (f"escluse le bocche del torrente: {told(mouths) or 'nessuna'} (devono essere 2, larghe "
                f"al massimo {recipe.MAX_MOUTH_WIDTH:.0f})")
    if wet.all():
        return False, f"il torrente bagna tutto il bordo; {excluded}"
    gaps[wet] = 0.0
    bare = gaps > recipe.MAX_BORDER_GAP
    at = int(gaps.argmax())
    far = f"oltre {GAP_REACH:.0f}" if gaps[at] >= GAP_REACH else f"{gaps[at]:.2f}"
    return not bare.any() and mouths_ok, (
        f"{int((~wet).sum())} punti, uno ogni {step} unita' di bordo; la roccia piu' vicina sta al "
        f"massimo a {far} (limite {recipe.MAX_BORDER_GAP}), nel punto {spot_name(stops[at])}; "
        f"{int(bare.sum())} punti senza roccia davanti"
        + (f" ({told(stretches(bare))})" if bare.any() else "") + f"; {excluded}")


# ---------------------------------------------------------------------------
# Le ombre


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
# Il file per Godot


def write_rock_obj(path, name, blocks, rims, flat_above, steep_below):
    """Una forma in un file OBJ. Ogni faccia e' un ventaglio di triangoli attorno
    al suo centro, uno per lato, e ogni triangolo porta scritto nelle coordinate
    della trama cosa si disegna sul suo lato (u) e quanto ne dista ogni vertice
    (1 - v, in unita': Godot capovolge v). u: 0 niente; EDGE_INK una riga a
    inchiostro (spigolo fra due facce ripide); da li' a 1 una riga di luce, sempre
    piu' larga (spigolo fra una faccia che guarda in su, con la normale oltre
    `flat_above`, e una ripida, sotto `steep_below`; sta sulla prima). `rims` dice
    quanto e' larga, blocco per blocco (1 = tutta, 0 = niente), e se sta solo sugli
    spigoli al sole: allora u e' 1 piu' la larghezza."""
    vertices, details, normals, triangles = [], [], [], []
    for planes, (block_rim, sunny) in zip(blocks, rims, strict=True):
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
                    if sunny:
                        kind = 1.0 + block_rim
                    elif block_rim > 0:
                        kind = EDGE_INK + (1.0 - EDGE_INK) * block_rim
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
