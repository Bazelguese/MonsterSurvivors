"""Forno delle mappe: scolpisce il terreno del gioco a partire da una ricetta.

Come il forno degli effetti (tools/vfx_bake.py) e quello dei suoni
(tools/sfx_bake.py), qui non c'e' niente di disegnato a mano: ogni mappa e' una
ricetta con ogni cosa al suo posto (tools/map_canyon.py: qui il torrente, qui
la parete, qui i guadi), e il forno la trasforma in altezze e ostacoli. La
mappa e' sempre uguale: stessa ricetta, stesso risultato.

Per spostare qualcosa si cambia la ricetta, si guarda la pianta (--preview) e
si rilancia --check, che dice se la mappa e' ancora buona da giocare: si
cammina dappertutto, niente salite ripide, i guadi si passano, la partenza e'
libera.

Uso:
    python3 tools/map_bake.py canyon                  scrive la mappa nel gioco:
                                                      art/maps/canyon/ (altezze,
                                                      luce cotta, materiali, forme
                                                      delle rocce),
                                                      data/maps/canyon.tres, i
                                                      materiali di terreno e acqua
                                                      (canyon_terrain.tres,
                                                      canyon_water.tres) e le
                                                      atmosfere in canyon_moods/
    python3 tools/map_bake.py canyon --check          i controlli, uno per riga
    python3 tools/map_bake.py canyon --preview DIR    in DIR la pianta (plan.png),
                                                      le pendenze (slope.png), la
                                                      luce cotta (light.png) e i
                                                      materiali (mask.png)

Con --check o --preview non scrive niente nel gioco. La prima volta, dopo aver
scritto, va fatto importare il progetto a Godot (tools/godot.sh --headless
--path . --import) e va rilanciato il forno, che sistema il .import.

Serve Python 3 con numpy e Pillow.
"""

import argparse
import math
import re
import sys
from dataclasses import replace
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

import map_canyon
from map_core import (
    BLOCK_CELL, block_centers, blocked_at, blocked_grid, grid_points, height_at,
    inside_polygon, label_regions, polyline_distance, polyline_length, slope_degrees,
    tres_bool, tres_call, tres_color, tres_number, tres_points,
    window_drop, write_height_png, write_material, write_rgb_png, write_tres,
)
from map_rocks import place_points, shape_vertices, write_rock_obj

ROOT = Path(__file__).resolve().parent.parent
RECIPES = {"canyon": map_canyon}

WALKER = {"rock", "water", "border"}  # cosa ferma chi cammina
FLOATER = {"rock", "border"}  # cosa ferma chi fluttua

# Come MapObstacle.Kind (scripts/resources/map_obstacle.gd).
KIND_NUMBERS = {"rock": 0, "water": 1, "border": 2}
PROBES = 64  # punti di controllo scritti nel file della mappa
# Le voci del .import delle immagini della mappa (altezze, luce, materiali): i
# pixel devono arrivare intatti.
MAP_IMPORT = {"compress/mode": "0", "mipmaps/generate": "false",
              "detect_3d/compress_to": "0"}
# E quelle delle rocce: le facce restano quelle scritte, coi loro spigoli precisi, a
# ogni distanza.
ROCK_IMPORT = {"generate_tangents": "false", "generate_lods": "false",
               "generate_shadow_mesh": "false", "generate_lightmap_uv2": "false",
               "force_disable_mesh_compression": "true"}
# Gli shader di terreno e acqua, per i materiali che il forno scrive per ogni mappa.
TERRAIN_SHADER = "res://shaders/terrain.gdshader"
WATER_SHADER = "res://shaders/map_water.gdshader"
# I campi di MapMood che sono colori (scripts/resources/map_mood.gd).
MOOD_COLORS = ("sky_color", "fog_color", "light_color", "mid_color", "shade_color", "rim_color",
               "water_color", "water_deep_color", "water_foam_color")


# ---------------------------------------------------------------------------
# I controlli


def of_kind(build, kind):
    return [o for o in build.obstacles if o.kind == kind]


def span(obstacle):
    """Quanto e' lungo in tutto un ostacolo, spessore compreso."""
    far = max(math.dist(a, b) for a in obstacle.points for b in obstacle.points)
    return far + 2 * obstacle.radius


def split_rocks(build):
    """(pareti, gruppi di massi): e' parete cio' che e' lungo piu' di 8 unita'."""
    rocks = of_kind(build, "rock")
    return [o for o in rocks if span(o) > 8.0], [o for o in rocks if span(o) <= 8.0]


def ford_passage(build, water, ford):
    """Quanto e' larga la strettoia di un guado: la distanza piu' corta fra
    l'acqua che sta a monte e quella che sta a valle."""
    reach = build.ford_width / 2 + 2 * water.radius
    side = np.arange(-reach, reach + 0.05, 0.2)
    x, z = np.meshgrid(ford[0] + side, ford[1] + side)
    wet = blocked_at(build, {"water"}, x, z)
    labels, count = label_regions(wet)
    if count != 2:
        return 0.0
    first, second = (np.column_stack((x[labels == n], z[labels == n])) for n in (1, 2))
    gaps = first[:, None, :] - second[None, :, :]
    return float(np.hypot(gaps[..., 0], gaps[..., 1]).min())


def ford_room(build, ford):
    """Quanto dista dal centro di un guado la roccia (o il bordo) piu' vicina."""
    return min((float(polyline_distance(*ford, o.points, o.closed)) - o.radius
                for o in build.obstacles if o.kind != "water"), default=math.inf)


def check(build):
    """Controlla la mappa. Restituisce una riga per controllo, [ok] o [NO]."""
    recipe = RECIPES[build.name]
    lines = []

    def note(name, passed, detail):
        lines.append(f"[{'ok' if passed else 'NO'}] {name}: {detail}")

    border = of_kind(build, "border")
    water = of_kind(build, "water")
    walls, boulders = split_rocks(build)
    center_x, center_z = block_centers(build.rect)
    point_x, point_z = grid_points(build.rect, build.cell)

    free = ~blocked_grid(build, WALKER)
    # Pendenze e dislivelli si guardano su ogni punto delle altezze, piu' fitti
    # delle caselle: due per unita'.
    open_points = ~blocked_at(build, WALKER, point_x, point_z)
    low = float(build.height[open_points].min())
    high = float(build.height[open_points].max())

    width = float(np.ptp(center_x[free])) + BLOCK_CELL
    depth = float(np.ptp(center_z[free])) + BLOCK_CELL
    note("campo", 130 <= width <= 150 and 130 <= depth <= 150,
         f"largo {width:.0f} e profondo {depth:.0f} (fra 130 e 150)")

    steepest = float(slope_degrees(build.height, build.cell)[open_points].max())
    note("pendenza", steepest <= recipe.MAX_WALK_SLOPE,
         f"al massimo {steepest:.1f} gradi (limite {recipe.MAX_WALK_SLOPE:.0f})")

    columns, rows = (round(side / build.cell) + 1 for side in recipe.SCREEN_WINDOW)
    drop = float(window_drop(build.height, open_points, columns, rows).max())
    note("dislivello", drop <= recipe.MAX_SCREEN_DROP,
         f"al massimo {drop:.2f} in una schermata (limite {recipe.MAX_SCREEN_DROP:.1f})")

    note("rilievo", high - low >= 4.0,
         f"{high - low:.2f} fra il punto piu' basso e il piu' alto (almeno 4)")

    inside = (inside_polygon(center_x, center_z, border[0].points) if border
              else np.ones(free.shape, dtype=bool))
    share = free.sum() / inside.sum()
    note("aperto", share >= recipe.MIN_OPEN,
         f"{share:.1%} del campo e' libero (almeno {recipe.MIN_OPEN:.0%})")

    start_cell = (int((build.start[1] - build.rect[1]) / BLOCK_CELL),
                  int((build.start[0] - build.rect[0]) / BLOCK_CELL))
    for name, open_cells in (("unito a piedi", free),
                             ("unito in volo", ~blocked_grid(build, FLOATER))):
        _, regions = label_regions(open_cells)
        note(name, regions == 1 and bool(open_cells[start_cell]),
             f"{regions} regione/i, partenza {'libera' if open_cells[start_cell] else 'VIETATA'}")

    if len(water) == 1:
        labels, banks = label_regions(~blocked_grid(replace(build, fords=[]), {"water", "border"}))
        sizes = [float((labels == n).sum() / inside.sum()) for n in range(1, banks + 1)]
        note("torrente", banks == 2 and min(sizes) >= 0.2,
             f"senza guadi taglia il campo in {banks} rive "
             f"({', '.join(f'{size:.0%}' for size in sizes)} del campo)")
        # I varchi si contano sull'acqua, non sull'elenco dei guadi: due interruzioni
        # vere lasciano tre pezzi di torrente dentro il campo.
        field_points = (inside_polygon(point_x, point_z, border[0].points) if border
                        else np.ones(point_x.shape, dtype=bool))
        _, pieces = label_regions(field_points & blocked_at(build, {"water"}, point_x, point_z))
        gaps = [ford_passage(build, water[0], ford) for ford in build.fords]
        # Sgombro il guado e, sulle due rive, lo spazio per entrarci.
        room = min((ford_room(build, ford) for ford in build.fords), default=0.0)
        note("guadi", len(gaps) == 2 and pieces == 3 and min(gaps) >= recipe.FORD_WIDTH
             and room >= build.ford_width,
             f"{pieces - 1} varchi nell'acqua per {len(gaps)} guadi (2 e 2), "
             f"larghi {', '.join(f'{gap:.1f}' for gap in gaps) or '-'} nel punto piu' stretto "
             f"(almeno {recipe.FORD_WIDTH:.0f}), roccia piu' vicina a {room:.1f} dal centro "
             f"(almeno {build.ford_width:.1f})")
    else:
        note("torrente", False, f"{len(water)} ostacoli d'acqua (ne serve 1)")
        note("guadi", False, "nessun torrente, nessun guado")

    note("parete",
         len(walls) == 1 and 18 <= polyline_length(walls[0].points) + 2 * walls[0].radius <= 24
         and 2.0 <= walls[0].height <= 2.5,
         ", ".join(f"lunga {polyline_length(o.points) + 2 * o.radius:.1f}, alta {o.height}"
                   for o in walls) or "nessuna parete")

    note("massi", len(boulders) in (4, 5) and all(2 <= span(o) <= 4 for o in boulders),
         f"{len(boulders)} gruppi, larghi {', '.join(f'{span(o):.1f}' for o in boulders) or '-'}")

    tallest = max((o.height for o in build.obstacles if o.kind != "border"), default=0.0)
    note("altezze", tallest <= recipe.MAX_FIELD_OBSTACLE,
         f"l'ostacolo piu' alto dentro il campo e' {tallest} (limite {recipe.MAX_FIELD_OBSTACLE})")

    clearance = min((float(polyline_distance(*build.start, o.points, o.closed)) - o.radius
                     for o in build.obstacles), default=math.inf)
    note("partenza", bool(free[start_cell]) and clearance >= recipe.START_CLEARANCE,
         f"l'ostacolo piu' vicino e' a {clearance:.1f} (almeno {recipe.START_CLEARANCE:.0f})")

    if border:
        south_mean, wall_top, wall_x, gorge = rim_heights(build, border[0], water, recipe)
        note("sud", south_mean <= low - 3,
             f"oltre il bordo il terreno sta in media a {south_mean:.1f}, "
             f"il campo non scende sotto {low:.1f} (almeno 3 di meno)")
        rises = wall_top >= high + 12
        opening = float(np.ptp(wall_x[gorge])) + build.cell if gorge.any() else 0.0
        where = (f"da x {wall_x[gorge][0]:.1f} a {wall_x[gorge][-1]:.1f}" if gorge.any()
                 else "nessuna")
        note("nord", bool(rises[~gorge].all()) and opening <= recipe.MAX_GORGE_WIDTH,
             f"da x {wall_x[0]:.0f} a {wall_x[-1]:.0f}, entro 20 oltre il bordo, la parete arriva "
             f"almeno a {wall_top[~gorge].min():.1f}, il campo al massimo a {high:.1f} (almeno 12 "
             f"di piu'); esclusa la gola del torrente, {where}: larga {opening:.1f} "
             f"(al massimo {recipe.MAX_GORGE_WIDTH:.0f}), li' si scende fino a "
             f"{wall_top.min():.1f}")
    else:
        note("sud", False, "manca il bordo")
        note("nord", False, "manca il bordo")

    half = recipe.FIELD / 2
    wanted = (-half - recipe.APRON_SIDE, -half - recipe.APRON_NORTH,
              recipe.FIELD + 2 * recipe.APRON_SIDE,
              recipe.FIELD + recipe.APRON_NORTH + recipe.APRON_SOUTH)
    note("contorno", tuple(build.rect) == wanted and build.height.shape == point_x.shape,
         f"terreno {tuple(build.rect)}, {build.height.shape[1]}x{build.height.shape[0]} altezze")

    again = recipe.build()
    note("ripetibile", np.array_equal(again.height, build.height)
         and again.obstacles == build.obstacles,
         "due sfornate, stesse altezze e stessi ostacoli")
    return lines


def rim_heights(build, border, water, recipe):
    """Cosa c'e' oltre il bordo, colonna per colonna e senza gli angoli del campo.
    Restituisce la quota media nelle 10 unita' a sud; per ogni colonna, la cima che
    la parete tocca nelle 20 unita' a nord e la sua x; e quali colonne sono la gola
    da cui esce il torrente, dove la parete manca apposta: quelle che in quelle 20
    unita' passano dove la gola e' scavata almeno a meta'."""
    x, z = grid_points(build.rect, build.cell)
    inside = inside_polygon(x, z, border.points)
    to_water = np.min([polyline_distance(x, z, o.points) for o in water]
                      or [np.full(x.shape, np.inf)], axis=0)
    half_gorge = sum(recipe.GORGE) / 2
    south_rows, north_rows = round(10 / build.cell), round(20 / build.cell)
    reach = max(abs(px) for px, _ in border.points) - 20
    south, north, gorge = [], [], []
    columns = np.nonzero(np.abs(x[0]) <= reach)[0]
    for col in columns:
        rows = np.nonzero(inside[:, col])[0]
        south.append(build.height[rows[-1] + 1:rows[-1] + 1 + south_rows, col].mean())
        beyond = slice(rows[0] - north_rows, rows[0])
        north.append(build.height[beyond, col].max())
        gorge.append(to_water[beyond, col].min() <= half_gorge)
    return float(np.mean(south)), np.array(north), x[0, columns], np.array(gorge)


# ---------------------------------------------------------------------------
# I file del gioco


def walk_field(build):
    """Il riquadro (x, z, larghezza, profondita') delle caselle dove si cammina."""
    x, z = block_centers(build.rect)
    free = ~blocked_grid(build, WALKER)
    west, north = x[free].min() - BLOCK_CELL / 2, z[free].min() - BLOCK_CELL / 2
    east, south = x[free].max() + BLOCK_CELL / 2, z[free].max() + BLOCK_CELL / 2
    return west, north, east - west, south - north


def probes(build, field):
    """I punti di controllo, sempre gli stessi: meta' dentro il riquadro del
    campo, meta' fuori."""
    rng = np.random.default_rng(RECIPES[build.name].SEED)
    x0, z0, width, depth = build.rect
    found = {True: [], False: []}
    while min(len(points) for points in found.values()) < PROBES // 2:
        x = round(float(x0 + rng.random() * width), 2)
        z = round(float(z0 + rng.random() * depth), 2)
        within = field[0] <= x < field[0] + field[2] and field[1] <= z < field[1] + field[3]
        if len(found[within]) < PROBES // 2:
            found[within].append((x, z))
    return found[True] + found[False]


def patch_import(path, entries):
    """Mette nel .import di un file della mappa le voci che servono."""
    if not path.exists():
        print(f"Manca {path.name}: importa il progetto (tools/godot.sh --headless --path . "
              "--import) e rilancia il forno.")
        return
    old = path.read_text(encoding="utf-8")
    new = old
    for key, value in entries.items():
        new, found = re.subn(rf"^{re.escape(key)}=.*$", f"{key}={value}", new, flags=re.M)
        if not found:
            sys.exit(f"{path.name}: manca la voce {key}.")
    if new != old:
        path.write_text(new, encoding="utf-8", newline="\n")
        print(f"Sistemato {path.name}: ora rifai l'importazione.")


def write_moods(build):
    """Scrive un file per atmosfera (MapMood) e restituisce i loro percorsi."""
    folder = ROOT / "data/maps" / f"{build.name}_moods"
    folder.mkdir(parents=True, exist_ok=True)
    paths = []
    for mood in build.moods:
        values = [("label", f'"{mood["label"]}"'), ("fog_density", tres_number(mood["fog_density"]))]
        values += [(name, tres_color(mood[name])) for name in MOOD_COLORS]
        paths.append(folder / f"{mood['label']}.tres")
        write_tres(paths[-1], "MapMood",
                   [("script", "Script", "res://scripts/resources/map_mood.gd")], [], values)
    return paths


def write_map(build):
    """Scrive le immagini (altezze, luce, materiali), le atmosfere, i
    materiali di terreno e acqua e il file della mappa (MapData)."""
    recipe = RECIPES[build.name]
    art = ROOT / "art/maps" / build.name
    image, light, mask = art / "height.png", art / "light.png", art / "mask.png"
    data = ROOT / "data/maps" / f"{build.name}.tres"
    material = ROOT / "data/maps" / f"{build.name}_terrain.tres"
    water_material = ROOT / "data/maps" / f"{build.name}_water.tres"
    shapes = [art / f"rock_{number}.obj" for number in range(len(build.rock_shapes))]
    art.mkdir(parents=True, exist_ok=True)
    data.parent.mkdir(parents=True, exist_ok=True)
    low, high = write_height_png(image, build.height)
    write_rgb_png(light, build.light)
    write_rgb_png(mask, build.mask)
    for path, blocks, (_, wanted) in zip(shapes, build.rock_shapes, recipe.ROCK_SHAPES):
        write_rock_obj(path, path.stem, blocks, [(block["rim"], block.get("sunny", False)) for block in wanted],
                       recipe.ROCK_FLAT_ABOVE, recipe.ROCK_STEEP_BELOW)
    moods = write_moods(build)
    write_material(material, TERRAIN_SHADER, build.look)
    write_material(water_material, WATER_SHADER, build.water.look)
    res = lambda path: "res://" + path.relative_to(ROOT).as_posix()

    subs = [(f"obstacle_{number}", "obstacle", [
        ("kind", str(KIND_NUMBERS[o.kind])),
        ("points", tres_points(o.points)),
        ("radius", tres_number(o.radius)),
        ("height", tres_number(o.height)),
        ("closed", tres_bool(o.closed)),
        ("stops_shots", tres_bool(o.stops_shots)),
    ]) for number, o in enumerate(build.obstacles, 1)]
    field = walk_field(build)
    points = probes(build, field)
    heights = height_at(build.height, build.rect, build.cell, *np.array(points).T)
    obstacle_list = ", ".join(f'SubResource("{ident}")' for ident, _, _ in subs)
    mood_list = ", ".join(f'ExtResource("mood_{number}")' for number in range(1, len(moods) + 1))
    shape_list = ", ".join(f'ExtResource("rock_{number}")' for number in range(len(shapes)))
    write_tres(
        data, "MapData",
        [("script", "Script", "res://scripts/resources/map_data.gd"),
         ("obstacle", "Script", "res://scripts/resources/map_obstacle.gd"),
         ("mood", "Script", "res://scripts/resources/map_mood.gd"),
         ("height", "Texture2D", res(image)),
         ("light", "Texture2D", res(light)),
         ("mask", "Texture2D", res(mask)),
         ("terrain", "ShaderMaterial", res(material)),
         ("water", "ShaderMaterial", res(water_material))]
        + [(f"mood_{number}", "Resource", res(path)) for number, path in enumerate(moods, 1)]
        + [(f"rock_{number}", "ArrayMesh", res(path)) for number, path in enumerate(shapes)],
        subs,
        [("label", f'"{build.name}"'),
         ("rect", tres_call("Rect2", build.rect)),
         ("cell", tres_number(build.cell)),
         ("field", tres_call("Rect2", field)),
         ("start", tres_call("Vector2", build.start)),
         ("height_image", 'ExtResource("height")'),
         ("height_min", tres_number(low)),
         ("height_max", tres_number(high)),
         ("light_image", 'ExtResource("light")'),
         ("mask_image", 'ExtResource("mask")'),
         ("moods", f'Array[ExtResource("mood")]([{mood_list}])'),
         ("default_mood", str(build.default_mood)),
         ("max_ground_luma", tres_number(build.max_ground_luma)),
         ("max_ground_saturation", tres_number(build.max_ground_saturation)),
         ("terrain_material", 'ExtResource("terrain")'),
         ("terrain_chunk_cells", str(build.chunk_cells)),
         ("terrain_full_detail_margin", tres_number(build.full_detail_margin)),
         ("terrain_half_detail_margin", tres_number(build.half_detail_margin)),
         ("water_material", 'ExtResource("water")'),
         ("water_bed", tres_call("Vector2", build.water.bed)),
         ("water_drop", tres_call("Vector2", build.water.drop)),
         ("water_half_width", tres_number(build.water.half_width)),
         ("water_step", tres_number(build.water.step)),
         ("water_source", tres_number(build.water.source)),
         ("water_fall_slope", tres_call("Vector2", build.water.fall_slope)),
         ("water_froth", tres_number(build.water.froth)),
         ("water_fall_smooth", tres_number(build.water.fall_smooth)),
         ("obstacles", f'Array[ExtResource("obstacle")]([{obstacle_list}])'),
         ("rock_meshes", f"Array[Mesh]([{shape_list}])"),
         ("rocks", tres_call("PackedFloat32Array", [v for rock in build.rocks for v in rock])),
         ("fords", tres_points(build.fords)),
         ("ford_width", tres_number(build.ford_width)),
         ("ford_ramp", tres_number(build.water.ford_ramp)),
         ("max_walk_slope_degrees", tres_number(recipe.MAX_WALK_SLOPE)),
         ("max_screen_drop", tres_number(recipe.MAX_SCREEN_DROP)),
         ("max_field_obstacle_height", tres_number(recipe.MAX_FIELD_OBSTACLE)),
         ("max_decor_height", tres_number(recipe.MAX_DECOR)),
         ("max_border_gap", tres_number(recipe.MAX_BORDER_GAP)),
         ("border_check_step", tres_number(recipe.BORDER_CHECK_STEP)),
         ("border_fall_probe", tres_number(recipe.BORDER_FALL_PROBE)),
         ("border_fall", tres_number(recipe.BORDER_FALL)),
         ("border_water_margin", tres_number(recipe.BORDER_WATER_MARGIN)),
         ("max_mouth_width", tres_number(recipe.MAX_MOUTH_WIDTH)),
         ("probe_points", tres_points(points)),
         ("probe_heights", tres_call("PackedFloat32Array", heights))])
    for path in (image, light, mask, *shapes, *moods, material, water_material, data):
        print(path.relative_to(ROOT))
    for paths, entries in (((image, light, mask), MAP_IMPORT), (shapes, ROCK_IMPORT)):
        for path in paths:
            patch_import(path.with_name(path.name + ".import"), entries)


# ---------------------------------------------------------------------------
# Le anteprime

PIXELS = 5  # pixel per unita' del mondo
KIND_COLORS = {"rock": (214, 128, 62), "water": (64, 132, 214), "border": (150, 70, 160)}


def camera_view(target):
    """Gli angoli del terreno che la camera della partita inquadra guardando
    `target`, su uno schermo 16:9. I numeri sono quelli di camera.tres."""
    text = (ROOT / "data/config/camera.tres").read_text()
    tilt, distance, fov = (float(re.search(rf"^{key} = ([\d.]+)", text, re.M).group(1))
                           for key in ("tilt_degrees", "distance", "fov_degrees"))
    tilt, half = math.radians(tilt), math.radians(fov / 2)
    eye_y, eye_z = distance * math.sin(tilt), distance * math.cos(tilt)
    corners = []
    for angle, sides in ((tilt - half, (-1, 1)), (tilt + half, (1, -1))):
        ray = eye_y / math.sin(angle)  # dall'occhio al terreno
        wide = ray * math.cos(half) * math.tan(half) * 16 / 9
        corners += [(target[0] + side * wide, target[1] + eye_z - eye_y / math.tan(angle))
                    for side in sides]
    return corners


def outline(points):
    """Il contorno (inviluppo convesso) di un gruppo di punti, in giro."""
    points = sorted(map(tuple, points))
    sides = []
    for line in (points, points[::-1]):
        side = []
        for point in line:
            while len(side) > 1:
                (ax, az), (bx, bz) = side[-2:]
                if (bx - ax) * (point[1] - bz) > (bz - az) * (point[0] - bx):
                    break
                side.pop()
            side.append(point)
        sides += side[:-1]
    return sides


def draw_plan(build):
    """La pianta dall'alto. Il campo usa tutta la scala dei grigi; fuori, dove i
    dislivelli sono dieci volte tanto, la scala e' un'altra e tende al viola."""
    x0, z0, width, depth = build.rect
    size = (round(width * PIXELS), round(depth * PIXELS))
    px = lambda p: ((p[0] - x0) * PIXELS, (p[1] - z0) * PIXELS)
    height = np.asarray(Image.fromarray(build.height).resize(size, Image.Resampling.BICUBIC))
    x, z = np.meshgrid(x0 + (np.arange(size[0]) + 0.5) / PIXELS,
                       z0 + (np.arange(size[1]) + 0.5) / PIXELS)
    borders = of_kind(build, "border")
    inside = inside_polygon(x, z, borders[0].points) if borders else np.ones(x.shape, bool)

    def grey(part, low_tone, high_tone):
        low, high = height[part].min(), height[part].max()
        return low_tone + (height - low) / max(high - low, 0.01) * (high_tone - low_tone)

    tone = grey(inside, 60, 235)
    image = np.repeat(tone[..., None], 3, axis=2)
    if not inside.all():
        image[~inside] = (grey(~inside, 15, 170)[..., None] * (0.95, 0.85, 1.0))[~inside]
    # Curve di livello: ogni mezza unita' nel campo, ogni 2 fuori.
    level = np.floor(np.where(inside, height / 0.5, height / 2.0))
    line = np.zeros(level.shape, bool)
    line[1:] |= level[1:] != level[:-1]
    line[:, 1:] |= level[:, 1:] != level[:, :-1]
    image[line] *= 0.72
    for kind, color in KIND_COLORS.items():
        shape = blocked_at(build, {kind}, x, z)
        if kind == "border":  # solo la sua fascia, non tutto il fuori
            shape &= inside
        image[shape] = image[shape] * 0.25 + np.array(color) * 0.75

    picture = Image.fromarray(np.clip(image, 0, 255).astype(np.uint8))
    draw = ImageDraw.Draw(picture)
    font = ImageFont.load_default(18)

    def label(point, text, color):
        spot = px(point)
        draw.text((spot[0] + 12, spot[1] - 10), text, fill=color, font=font,
                  stroke_width=3, stroke_fill=(0, 0, 0))

    # Le rocce, ognuna col contorno che ha a terra.
    for rock in build.rocks:
        foot = shape_vertices(build.rock_shapes[rock[4]])
        spots = place_points(rock, foot)
        draw.polygon([px(spot) for spot in outline(spots[:, (0, 2)])], outline=(255, 214, 150))

    half = build.ford_width / 2
    for number, (fx, fz) in enumerate(build.fords, 1):
        draw.ellipse(px((fx - half, fz - half)) + px((fx + half, fz + half)),
                     outline=(120, 255, 160), width=3)
        label((fx + half, fz), f"guado {number}", (120, 255, 160))
    view = [px(corner) for corner in camera_view(build.start)]
    draw.line(view + view[:1], fill=(255, 230, 90), width=3)
    sx, sy = px(build.start)
    draw.ellipse((sx - 7, sy - 7, sx + 7, sy + 7), fill=(255, 255, 255), outline=(0, 0, 0))
    label(build.start, "partenza", (255, 255, 255))
    # In un angolo: quanto e' lungo un passo di 20 unita', e il nord in alto.
    draw.line((20, 40, 20 + 20 * PIXELS, 40), fill=(255, 255, 255), width=4)
    draw.text((20, 12), "20 unita'   (nord in alto)", fill=(255, 255, 255), font=font)
    return picture


def draw_slope(build):
    """Le pendenze: piu' chiaro = piu' ripido; in rosso dove si cammina e si
    superano gli 8 gradi."""
    slope = slope_degrees(build.height, build.cell)
    walkable = ~blocked_at(build, WALKER, *grid_points(build.rect, build.cell))
    grey = np.where(walkable, slope * 18 + 40, np.minimum(slope * 1.6, 110))
    image = np.repeat(np.clip(grey, 0, 255)[..., None], 3, axis=2)
    image[~walkable] *= (0.8, 0.75, 1.0)
    image[walkable & (slope > 8)] = (230, 40, 40)
    picture = Image.fromarray(image.astype(np.uint8))
    return picture.resize((picture.width * 2, picture.height * 2), Image.Resampling.NEAREST)


def draw_table(table):
    """Una tabella a tre canali (luce cotta, materiali) cosi' com'e', ingrandita."""
    picture = Image.fromarray(np.rint(np.clip(table, 0.0, 1.0) * 255).astype(np.uint8))
    return picture.resize((picture.width * 2, picture.height * 2), Image.Resampling.BILINEAR)


def write_previews(build, folder):
    folder.mkdir(parents=True, exist_ok=True)
    for name, picture in (("plan.png", draw_plan(build)), ("slope.png", draw_slope(build)),
                          ("light.png", draw_table(build.light)),
                          ("mask.png", draw_table(build.mask))):
        picture.save(folder / name)
        print(folder / name)


# ---------------------------------------------------------------------------


def main():
    parser = argparse.ArgumentParser(description="Forno delle mappe.")
    parser.add_argument("map", choices=sorted(RECIPES), help="quale mappa")
    parser.add_argument("--check", action="store_true", help="controlla la mappa")
    parser.add_argument("--preview", metavar="DIR", type=Path, help="scrive le anteprime in DIR")
    options = parser.parse_args()

    build = RECIPES[options.map].build()
    if not options.check and options.preview is None:
        write_map(build)
    if options.preview is not None:
        write_previews(build, options.preview)
    if options.check:
        lines = check(build)
        print("\n".join(lines))
        failed = [line[5:].split(":")[0] for line in lines if line.startswith("[NO]")]
        if failed:
            print(f"Forno delle mappe, {build.name}: non va: {', '.join(failed)}.")
            sys.exit(1)
        print(f"Forno delle mappe, {build.name}: tutto come previsto ({len(lines)} controlli).")


if __name__ == "__main__":
    main()
