"""Le rocce del forno delle mappe (tools/map_bake.py), buone per ogni mappa.

Una ricetta descrive le forme (blocchi coi loro fianchi e tagli) e dove stanno
(RockLayout); qui ci sono le facce, i posti, la loro ombra nella luce cotta e il
file OBJ per Godot. I numeri stanno tutti nella ricetta.
"""

import math
from dataclasses import dataclass

import numpy as np

from map_core import (
    blur, cast_shadow, grid_points, height_at, polyline_distance, polyline_length, walk_polyline,
)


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
    foot_rows: tuple  # le file al piede delle pareti del bordo
    foot_probe: float
    foot_rise: float
    foot_water: float
    long_shapes: tuple[int, ...]  # le forme lunghe, che stanno lungo la parete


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
    Continuano fino a `sink` sotto il terreno; il caso inclina i fianchi (gradi fra i due
    di `lean`) e li gira (al piu' `jitter` gradi)."""
    result = []
    for block in blocks:
        at_x, at_z = block["at"]
        top = block["top"]

        def spot(azimuth, distance, y):
            around = math.radians(azimuth)
            return at_x + distance * math.cos(around), y, at_z + distance * math.sin(around)

        planes = [cut_plane(0, 180, (0, -sink, 0)),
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


def place_rocks(layout, shapes, height, rect, cell, obstacles):
    """Dove sta ogni roccia, secondo il progetto della ricetta (RockLayout): (x, z,
    girata, scala, forma)."""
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

    border, water, wall, *groups = obstacles
    every = polyline_length(wall.points) / (len(layout.wall) - 1)
    for (x, z, (along_x, along_z)), (shape, yaw, tall) in zip(walk_polyline(wall.points, every),
                                                              layout.wall, strict=True):
        aside = rng.uniform(-layout.wall_sidestep, layout.wall_sidestep)
        put(shape, x - along_z * aside, z + along_x * aside,
            math.degrees(math.atan2(-along_z, along_x)) + yaw, tall)
    put_chips(wall)
    for group, stones in zip(groups, layout.groups):
        first_x, first_z = group.points[0]
        for shape, dx, dz, yaw, tall in stones:
            put(shape, first_x + dx, first_z + dz, yaw, tall)
        put_chips(group)

    for every, away, loose, as_wall, kinds in layout.foot_rows:
        shares = np.array([share for _, share, _ in kinds])
        for x, z, (along_x, along_z) in walk_polyline(border.points, every, closed=True, rng=rng):
            # Il bordo gira in senso orario visto dall'alto: fuori e' a sinistra di chi va.
            out_x, out_z = along_z, -along_x
            shape, _, tall = kinds[rng.choice(len(kinds), p=shares / shares.sum())]
            out, high, turn = rng.uniform(*away), rng.uniform(*tall), rng.uniform(-loose, loose)
            rise = (ground(x + out_x * layout.foot_probe, z + out_z * layout.foot_probe)
                    - ground(x, z))
            if (rise < layout.foot_rise
                    or polyline_distance(x, z, water.points) < water.radius + layout.foot_water):
                continue
            if shape in layout.long_shapes:  # il davanti guarda il campo
                turn += math.degrees(math.atan2(-out_x, -out_z))
            put(shape, x + out_x * out, z + out_z * out, turn, high * rise if as_wall else high)
    return rocks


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
