"""Forno delle mappe: scolpisce il terreno del gioco a partire da una ricetta.

Come il forno degli effetti (tools/vfx_bake.py) e quello dei suoni
(tools/sfx_bake.py), qui non c'e' niente di disegnato a mano: ogni mappa e' una
ricetta con ogni cosa al suo posto (tools/map_canyon.py: qui il torrente, qui
la parete, qui i guadi), e il forno la trasforma in altezze e ostacoli. La
mappa e' sempre uguale: stessa ricetta, stesso risultato.

Per spostare qualcosa si cambia la ricetta, si guarda la pianta (--preview) e
si rilancia --check, che dice se la mappa e' ancora buona da giocare: si
cammina dappertutto, niente salite ripide, i guadi si passano, la partenza e'
libera, e la camera che gira tutto attorno non entra nella roccia e non vede mai
dove finisce il terreno (tools/map_view.py).

Uso:
    python3 tools/map_bake.py canyon                  scrive la mappa nel gioco:
                                                      art/maps/canyon/ (altezze,
                                                      tetto di terreno e rocce, luce
                                                      cotta, materiali, forme
                                                      delle rocce, foglio degli
                                                      oggetti disegnati),
                                                      data/maps/canyon.tres coi
                                                      suoi tre pezzi (canyon_shape.tres,
                                                      canyon_look.tres e
                                                      canyon_limits.tres), i
                                                      materiali di terreno, acqua e
                                                      oggetti (canyon_terrain.tres,
                                                      canyon_water.tres,
                                                      canyon_props.tres e
                                                      canyon_prop_shadow.tres) e le
                                                      atmosfere in canyon_moods/
                                                      e il manifesto della sfornata
                                                      (bake_manifest.json). Prima fa i
                                                      controlli: se uno non passa non
                                                      scrive niente ed esce con codice 1
    python3 tools/map_bake.py canyon --force          scrive anche se un controllo non
                                                      passa, e lo dice
    python3 tools/map_bake.py canyon --check          i controlli, uno per riga; in piu',
                                                      se i file nel gioco e i programmi
                                                      sono quelli del manifesto
    python3 tools/map_bake.py canyon --preview DIR    in DIR la pianta (plan.png),
                                                      le pendenze (slope.png), la
                                                      luce cotta (light.png), i
                                                      materiali (mask.png) e gli
                                                      oggetti disegnati, ingranditi
                                                      su fondo scuro accanto a una
                                                      creatura (props.png) e come
                                                      li tinge ogni atmosfera
                                                      (props_moods.png)

Con --check o --preview non scrive niente nel gioco. La prima volta, dopo aver
scritto, va fatto importare il progetto a Godot (tools/godot.sh --headless
--path . --import) e va rilanciato il forno, che sistema il .import.

Serve Python 3 con numpy e Pillow. Due sfornate danno file identici solo con le
stesse versioni: quali, lo dice il manifesto.
"""

import argparse
import hashlib
import json
import math
import re
import sys
from dataclasses import astuple, dataclass, replace
from pathlib import Path

import numpy as np
import PIL
from PIL import Image, ImageDraw, ImageFont

import map_canyon
from map_core import (
    BLOCK_CELL, block_centers, blocked_at, blocked_grid, grid_points, height_at,
    inside_polygon, label_regions, polyline_distance, polyline_length, read_tres_numbers,
    rim_rocks, roof, slope_degrees, stop_line, tres_bool, tres_call, tres_color, tres_number,
    tres_points, window_drop, write_height_png, write_material, write_rgb_png, write_tres,
)
from map_rocks import place_points, rock_gaps, shape_vertices, write_rock_obj
from map_view import CameraChanged, World, eye, game_views, screen_rays, turn_name

ROOT = Path(__file__).resolve().parent.parent
RECIPES = {"canyon": map_canyon}

WALKER = {"rock", "water", "border"}  # cosa ferma chi cammina
FLOATER = {"rock", "border"}  # cosa ferma chi fluttua

# Come MapObstacle.Kind (scripts/resources/map_obstacle.gd).
KIND_NUMBERS = {"rock": 0, "water": 1, "border": 2}
PROBES = 64  # punti di controllo scritti nel file della mappa
# Le voci del .import delle immagini della mappa (altezze, tetto, luce, materiali): i
# pixel devono arrivare intatti.
MAP_IMPORT = {"compress/mode": "0", "mipmaps/generate": "false",
              "detect_3d/compress_to": "0"}
# E quelle delle rocce: le facce restano quelle scritte, coi loro spigoli precisi, a
# ogni distanza.
# Il foglio degli oggetti disegnati, come gli sprite delle creature (art/sprites/):
# niente compressione, e le copie ridotte per quando sono piccoli a schermo.
PROP_IMPORT = {"compress/mode": "0", "mipmaps/generate": "true", "process/fix_alpha_border": "true",
               "detect_3d/compress_to": "0"}
ROCK_IMPORT = {"generate_tangents": "false", "generate_lods": "false",
               "generate_shadow_mesh": "false", "generate_lightmap_uv2": "false",
               "force_disable_mesh_compression": "true"}
# Gli shader di terreno e acqua, per i materiali che il forno scrive per ogni mappa.
TERRAIN_SHADER = "res://shaders/map_terrain.gdshader"
WATER_SHADER = "res://shaders/map_water.gdshader"
PROP_SHADER = "res://shaders/map_prop.gdshader"
PROP_SHADOW_SHADER = "res://shaders/map_prop_shadow.gdshader"
MANIFEST = "bake_manifest.json"  # accanto alle immagini della mappa
FORD_SAMPLE = 0.05  # il passo con cui si misura la larghezza dei guadi
ROCK_SAMPLE = 0.05  # e quello con cui si guarda l'impronta delle rocce del bordo
GAP_REACH = 6.0  # la roccia del bordo si cerca fin qui, da dove ci si ferma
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
    side = np.arange(-reach, reach + FORD_SAMPLE / 2, FORD_SAMPLE)
    x, z = np.meshgrid(ford[0] + side, ford[1] + side)
    wet = blocked_at(build, {"water"}, x, z)
    labels, count = label_regions(wet)
    if count != 2:
        return 0.0
    # Bastano gli orli (l'acqua con l'asciutto accanto): il punto piu' vicino e' li'.
    around = np.pad(wet, 1, mode="edge")
    rim = wet & ~(around[:-2, 1:-1] & around[2:, 1:-1] & around[1:-1, :-2] & around[1:-1, 2:])
    first, second = (np.column_stack((x[rim & (labels == n)], z[rim & (labels == n)]))
                     for n in (1, 2))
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
             f"larghi {', '.join(f'{gap:.2f}' for gap in gaps) or '-'} nel punto piu' stretto "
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
        if not gorge.any() or rises[gorge].all():
            note("nord", False, "manca la gola da cui esce il torrente: la parete nord e' chiusa "
                 "da una parte all'altra" if rises.all() else
                 "manca la gola da cui esce il torrente, e la parete nord non arriva dappertutto "
                 f"12 sopra il campo (nel punto piu' basso {wall_top.min():.1f})")
        else:
            opening = float(np.ptp(wall_x[gorge])) + build.cell
            note("nord", bool(rises[~gorge].all()) and opening <= recipe.MAX_GORGE_WIDTH,
                 f"da x {wall_x[0]:.0f} a {wall_x[-1]:.0f}, entro 20 oltre il bordo, la parete arriva "
                 f"almeno a {wall_top[~gorge].min(initial=math.inf):.1f}, il campo al massimo a "
                 f"{high:.1f} (almeno 12 di piu'); esclusa la gola del torrente, da x "
                 f"{wall_x[gorge][0]:.1f} a {wall_x[gorge][-1]:.1f}: larga {opening:.1f} "
                 f"(al massimo {recipe.MAX_GORGE_WIDTH:.0f}), li' si scende fino a "
                 f"{wall_top.min():.1f}")
    else:
        note("sud", False, "manca il bordo")
        note("nord", False, "manca il bordo")

    for name, result in (("occhio fuori", check_eye), ("mondo chiuso", check_closed_world),
                         ("orlo sud", check_rim)):
        note(name, *result(build, recipe))

    half = recipe.FIELD / 2
    wanted = (-half - recipe.APRON_SIDE, -half - recipe.APRON_NORTH,
              recipe.FIELD + 2 * recipe.APRON_SIDE,
              recipe.FIELD + recipe.APRON_NORTH + recipe.APRON_SOUTH)
    note("contorno", tuple(build.rect) == wanted and build.height.shape == point_x.shape,
         f"terreno {tuple(build.rect)}, {build.height.shape[1]}x{build.height.shape[0]} altezze")

    again = recipe.build()
    note("ripetibile", np.array_equal(again.height, build.height)
         and again.obstacles == build.obstacles and again.props == build.props
         and np.array_equal(again.prop_sheet.image, build.prop_sheet.image),
         "due sfornate, stesse altezze, stessi ostacoli e stessi oggetti disegnati")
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
# I controlli della camera che gira: (passa?, cosa dire)


def rim_views(build, recipe):
    """Tutte le prove lungo il bordo, una vista e una direzione alla volta: (vista,
    girata, un occhio per ogni punto in cui ci si ferma). Restituisce anche i punti."""
    stops = stop_line(build, recipe.VIEW_STEP)
    ground = height_at(build.height, build.rect, build.cell, *stops.T)
    views = game_views(ROOT)
    turns = np.arange(recipe.VIEW_DIRECTIONS) * 360 / recipe.VIEW_DIRECTIONS
    probes = [(view, turn, eye(stops.T, ground, view, turn)) for view in views for turn in turns]
    told = (f"{len(stops)} punti dove ci si ferma lungo il bordo x {len(turns)} direzioni x "
            f"{len(views)} viste")
    return stops, ground, probes, told


def spot_name(point):
    return f"({point[0]:.1f}, {point[1]:.1f})"


def check_eye(build, recipe):
    """L'occhio della camera non entra mai nel terreno ne' nelle rocce del bordo."""
    if not of_kind(build, "border"):
        return False, "manca il bordo"
    try:
        stops, _, probes, told = rim_views(build, recipe)
    except CameraChanged as problem:
        return False, str(problem)
    if not len(stops):
        return False, "dentro il bordo non c'e' posto per nessuno"
    # Parete bassa e massi non contano: li' la camera la alza il gioco.
    rocks = rim_rocks(build)
    top = roof(build, rocks)
    tight, inside, worst, bad_stops = 0, 0, None, set()
    for view, turn, eyes in probes:
        room = eyes[:, 1] - height_at(top, build.rect, build.cell, eyes[:, 0], eyes[:, 2])
        bad = np.nonzero(room < recipe.EYE_MARGIN)[0]
        tight += len(bad)
        inside += int((room < 0).sum())
        bad_stops.update(bad.tolist())
        at = int(room.argmin())
        if worst is None or room[at] < worst[0]:
            worst = (float(room[at]), stops[at], view, turn, eyes[at])
    room, stop, view, turn, spot = worst
    missing = "" if rocks else "manca la roccia al bordo, si e' guardato solo il terreno; "
    return not tight and bool(rocks), (
        f"{missing}{len(probes) * len(stops)} prove ({told}), contro terreno e {len(rocks)} rocce "
        f"del bordo (non parete bassa e massi); troppo bassi {tight} occhi, {inside} proprio dentro, "
        f"da {len(bad_stops)} punti; margine peggiore {room:.2f} (almeno {recipe.EYE_MARGIN:.1f}) da "
        f"{spot_name(stop)}, girata {turn_name(turn)}, vista {view}, con l'occhio sopra "
        f"{spot_name(spot[[0, 2]])}")


def check_closed_world(build, recipe):
    """Da nessuna vista, su nessuno schermo, si vede dove finisce il terreno."""
    if not of_kind(build, "border"):
        return False, "manca il bordo"
    try:
        stops, ground, probes, told = rim_views(build, recipe)
    except CameraChanged as problem:
        return False, str(problem)
    if not len(stops):
        return False, "dentro il bordo non c'e' posto per nessuno"
    world = World(build.height, build.rect, build.cell)
    columns, rows = recipe.SCREEN_RAYS
    each = columns * rows
    lost, open_views, raised, worst = 0, 0, 0, (0,)
    toward = dict.fromkeys(("nord", "est", "sud", "ovest"), 0)
    for view, turn, eyes in probes:
        # Un occhio finito sotto terra il gioco lo rialza (camera_rig.gd, _apply).
        least = height_at(build.height, build.rect, build.cell, eyes[:, 0], eyes[:, 2]) + recipe.EYE_MARGIN
        raised += int((eyes[:, 1] < least).sum())
        eyes[:, 1] = np.maximum(eyes[:, 1], least)
        rays = np.vstack([screen_rays(view, turn, wide / tall, columns, rows).reshape(-1, 3)
                          for wide, tall in recipe.SCREENS])
        leaving = world.leaving(eyes, rays, float(ground.min()))
        if not leaving.any():
            continue
        for side, count in zip(toward, world.sides(eyes, rays, leaving)):
            toward[side] += count
        per_screen = leaving.reshape(len(stops), len(recipe.SCREENS), each).sum(axis=2)
        lost += int(per_screen.sum())
        open_views += int((per_screen > 0).sum())
        at, screen = np.unravel_index(per_screen.argmax(), per_screen.shape)
        if per_screen[at, screen] > worst[0]:
            worst = (int(per_screen[at, screen]), stops[at], view, turn, recipe.SCREENS[screen])
    count = len(probes) * len(stops) * len(recipe.SCREENS)
    screens = ", ".join(f"{wide}x{tall}" for wide, tall in recipe.SCREENS)
    detail = (f"{count} prove ({told} x {len(recipe.SCREENS)} schermi: {screens}), {columns}x{rows} "
              f"raggi l'una, contro il solo terreno; ")
    if not lost:
        detail += "nessun raggio esce dalla mappa"
    else:
        rays, stop, view, turn, (wide, tall) = worst
        detail += (f"{lost} raggi usciti in {open_views} prove (oltre il lato "
                   + ", ".join(f"{side} {number}" for side, number in toward.items())
                   + f"); la peggiore ne perde {rays} su {each}: da {spot_name(stop)}, girata "
                   f"{turn_name(turn)}, vista {view}, schermo {wide}x{tall}")
    if raised:
        detail += f"; {raised} occhi finivano sotto terra e sono stati rialzati, come fa il gioco"
    return not lost, detail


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
    """Lungo tutto il bordo, anche a sud dove il terreno scende, ci si ferma davanti a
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


def roof_probes(build, top):
    """I punti di controllo del tetto `top`, sempre gli stessi: meta' sulle rocce, meta'
    dove il tetto e' il terreno nudo."""
    rng = np.random.default_rng(RECIPES[build.name].SEED + 1)
    raised = top > build.height
    points = []
    for part in (raised, ~raised):
        rows, cols = np.nonzero(part)
        if not len(rows):  # nessuna roccia: tutti i punti sul terreno
            continue
        for at in rng.integers(len(rows), size=PROBES // 2 if raised.any() else PROBES):
            points.append((round(float(build.rect[0] + (cols[at] + rng.uniform(-0.5, 0.5)) * build.cell), 2),
                           round(float(build.rect[1] + (rows[at] + rng.uniform(-0.5, 0.5)) * build.cell), 2)))
    return points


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


@dataclass
class MapFiles:
    """I file che il forno scrive per una mappa. E' l'unico elenco: lo usano chi li
    scrive (write_map) e chi controlla che il manifesto li abbia tutti."""

    height: Path
    roof: Path
    light: Path
    mask: Path
    prop_sheet: Path
    shapes: list
    moods: list
    terrain: Path
    water: Path
    props: Path
    prop_shadow: Path
    shape: Path
    look: Path
    limits: Path
    data: Path

    def all(self):
        return [path for value in astuple(self)
                for path in (value if isinstance(value, list) else [value])]


def map_files(build):
    art = ROOT / "art/maps" / build.name
    data = ROOT / "data/maps"
    name = build.name
    return MapFiles(
        height=art / "height.png", roof=art / "roof.png", light=art / "light.png", mask=art / "mask.png",
        prop_sheet=art / "props.png",
        shapes=[art / f"rock_{number}.obj" for number in range(len(build.rock_shapes))],
        moods=[data / f"{name}_moods" / f"{mood['label']}.tres" for mood in build.moods],
        terrain=data / f"{name}_terrain.tres", water=data / f"{name}_water.tres",
        props=data / f"{name}_props.tres", prop_shadow=data / f"{name}_prop_shadow.tres",
        shape=data / f"{name}_shape.tres", look=data / f"{name}_look.tres",
        limits=data / f"{name}_limits.tres", data=data / f"{name}.tres")


def res(path):
    """Il percorso di un file del progetto come lo scrive Godot."""
    return "res://" + path.relative_to(ROOT).as_posix()


def write_moods(build, paths):
    """Scrive un file per atmosfera (MapMood), ognuno al suo percorso."""
    for mood, path in zip(build.moods, paths):
        path.parent.mkdir(parents=True, exist_ok=True)
        values = [("label", f'"{mood["label"]}"'), ("fog_density", tres_number(mood["fog_density"]))]
        values += [(name, tres_color(mood[name])) for name in MOOD_COLORS]
        write_tres(path, "MapMood",
                   [("script", "Script", "res://scripts/resources/map_mood.gd")], [], values)


def write_shape(build, files, height_span, top, roof_span):
    """Scrive la forma (MapShape): dove si sta, a che quota, e dove non si passa. `top` e'
    il tetto; le due coppie sono gli estremi di altezze e tetto, come sono finiti nelle
    immagini."""
    subs = [(f"obstacle_{number}", "obstacle", [
        ("kind", str(KIND_NUMBERS[o.kind])),
        ("points", tres_points(o.points)),
        ("radius", tres_number(o.radius)),
        ("height", tres_number(o.height)),
        ("closed", tres_bool(o.closed)),
        ("stops_shots", tres_bool(o.stops_shots)),
    ]) for number, o in enumerate(build.obstacles, 1)]
    obstacle_list = ", ".join(f'SubResource("{ident}")' for ident, _, _ in subs)
    field = walk_field(build)
    points = probes(build, field)
    heights = height_at(build.height, build.rect, build.cell, *np.array(points).T)
    roof_points = roof_probes(build, top)
    roof_heights = height_at(top, build.rect, build.cell, *np.array(roof_points).T)
    write_tres(
        files.shape, "MapShape",
        [("script", "Script", "res://scripts/resources/map_shape.gd"),
         ("obstacle", "Script", "res://scripts/resources/map_obstacle.gd"),
         ("height", "Texture2D", res(files.height)),
         ("roof", "Texture2D", res(files.roof))],
        subs,
        [("rect", tres_call("Rect2", build.rect)),
         ("cell", tres_number(build.cell)),
         ("field", tres_call("Rect2", field)),
         ("start", tres_call("Vector2", build.start)),
         ("height_image", 'ExtResource("height")'),
         ("height_min", tres_number(height_span[0])),
         ("height_max", tres_number(height_span[1])),
         ("roof_image", 'ExtResource("roof")'),
         ("roof_min", tres_number(roof_span[0])),
         ("roof_max", tres_number(roof_span[1])),
         ("obstacles", f'Array[ExtResource("obstacle")]([{obstacle_list}])'),
         ("fords", tres_points(build.fords)),
         ("ford_width", tres_number(build.ford_width)),
         ("ford_ramp", tres_number(build.water.ford_ramp)),
         ("probe_points", tres_points(points)),
         ("probe_heights", tres_call("PackedFloat32Array", heights)),
         ("roof_probe_points", tres_points(roof_points)),
         ("roof_probe_heights", tres_call("PackedFloat32Array", roof_heights))])


def write_look(build, files):
    """Scrive l'aspetto (MapLook): tutto cio' che serve solo a disegnare."""
    mood_list = ", ".join(f'ExtResource("mood_{number}")'
                          for number in range(1, len(files.moods) + 1))
    shape_list = ", ".join(f'ExtResource("rock_{number}")' for number in range(len(files.shapes)))
    write_tres(
        files.look, "MapLook",
        [("script", "Script", "res://scripts/resources/map_look.gd"),
         ("mood", "Script", "res://scripts/resources/map_mood.gd"),
         ("light", "Texture2D", res(files.light)),
         ("mask", "Texture2D", res(files.mask)),
         ("terrain", "ShaderMaterial", res(files.terrain)),
         ("water", "ShaderMaterial", res(files.water)),
         ("props", "Texture2D", res(files.prop_sheet)),
         ("prop_material", "ShaderMaterial", res(files.props)),
         ("prop_shadow", "ShaderMaterial", res(files.prop_shadow))]
        + [(f"mood_{number}", "Resource", res(path)) for number, path in enumerate(files.moods, 1)]
        + [(f"rock_{number}", "ArrayMesh", res(path)) for number, path in enumerate(files.shapes)],
        [],
        [("light_image", 'ExtResource("light")'),
         ("mask_image", 'ExtResource("mask")'),
         ("moods", f'Array[ExtResource("mood")]([{mood_list}])'),
         ("default_mood", str(build.default_mood)),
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
         ("rock_meshes", f"Array[Mesh]([{shape_list}])"),
         ("rocks", tres_call("PackedFloat32Array", [v for rock in build.rocks for v in rock])),
         ("prop_sheet", 'ExtResource("props")'),
         ("prop_cells", "Vector2i({}, {})".format(*build.prop_sheet.cells)),
         ("prop_cell_fill", tres_call("PackedFloat32Array", build.prop_sheet.fill)),
         ("prop_cell_sway", tres_call("PackedFloat32Array", [
             *build.prop_sway, *[0.0] * (len(build.prop_sheet.fill) - len(build.prop_sway))])),
         ("prop_material", 'ExtResource("prop_material")'),
         ("prop_shadow_material", 'ExtResource("prop_shadow")'),
         ("props", tres_call("PackedFloat32Array", [v for prop in build.props for v in prop]))])


def write_limits(build, path):
    """Scrive i limiti (MapLimits): i numeri che usano solo i controlli della vetrina."""
    recipe = RECIPES[build.name]
    write_tres(
        path, "MapLimits",
        [("script", "Script", "res://scripts/resources/map_limits.gd")], [],
        [("max_ground_luma", tres_number(build.max_ground_luma)),
         ("max_ground_saturation", tres_number(build.max_ground_saturation)),
         ("contrast_slack", tres_number(recipe.CONTRAST_SLACK)),
         ("max_prop_luma", tres_number(build.max_prop_luma)),
         ("max_prop_saturation", tres_number(build.max_prop_saturation)),
         ("prop_ink_luma", tres_number(build.prop_ink_luma)),
         ("max_walk_slope_degrees", tres_number(recipe.MAX_WALK_SLOPE)),
         ("max_screen_drop", tres_number(recipe.MAX_SCREEN_DROP)),
         ("max_field_obstacle_height", tres_number(recipe.MAX_FIELD_OBSTACLE)),
         ("max_decor_height", tres_number(recipe.MAX_DECOR)),
         ("view_clearance", tres_number(recipe.VIEW_CLEARANCE)),
         ("eye_margin", tres_number(recipe.EYE_MARGIN)),
         ("view_directions", str(recipe.VIEW_DIRECTIONS)),
         ("view_step", tres_number(recipe.VIEW_STEP)),
         ("max_border_gap", tres_number(recipe.MAX_BORDER_GAP)),
         ("border_check_step", tres_number(recipe.BORDER_CHECK_STEP)),
         ("border_fall_probe", tres_number(recipe.BORDER_FALL_PROBE)),
         ("border_fall", tres_number(recipe.BORDER_FALL)),
         ("border_water_margin", tres_number(recipe.BORDER_WATER_MARGIN)),
         ("max_mouth_width", tres_number(recipe.MAX_MOUTH_WIDTH))])


def write_bundle(build, files):
    """Scrive il file della mappa (MapData), il pacco che tiene insieme i tre pezzi."""
    pieces = ("shape", "look", "limits")
    write_tres(
        files.data, "MapData",
        [("script", "Script", "res://scripts/resources/map_data.gd")]
        + [(piece, "Resource", res(getattr(files, piece))) for piece in pieces],
        [],
        [("label", f'"{build.name}"')] + [(piece, f'ExtResource("{piece}")') for piece in pieces])


def write_map(build):
    """Scrive le immagini (altezze, tetto, luce, materiali), le atmosfere, i
    materiali di terreno, acqua e oggetti, il file della mappa coi suoi tre pezzi
    (MapData: MapShape, MapLook, MapLimits) e il manifesto."""
    recipe = RECIPES[build.name]
    files = map_files(build)
    image, top_image, light, mask, prop_sheet, shapes = (
        files.height, files.roof, files.light, files.mask, files.prop_sheet, files.shapes)
    # Quello che Godot importa: se cambia, va rifatta l'importazione.
    imported = (image, top_image, light, mask, prop_sheet, *shapes)
    before = {path: fingerprint(path) for path in imported if path.exists()}
    image.parent.mkdir(parents=True, exist_ok=True)
    files.data.parent.mkdir(parents=True, exist_ok=True)
    height_span = write_height_png(image, build.height)
    top = roof(build)
    roof_span = write_height_png(top_image, top)
    write_rgb_png(light, build.light)
    write_rgb_png(mask, build.mask)
    Image.fromarray(build.prop_sheet.image, "RGBA").save(prop_sheet)
    for path, blocks, (_, wanted) in zip(shapes, build.rock_shapes, recipe.ROCK_SHAPES):
        write_rock_obj(path, path.stem, blocks, [(block["rim"], block.get("sunny", False)) for block in wanted],
                       recipe.ROCK_FLAT_ABOVE, recipe.ROCK_STEEP_BELOW)
    write_moods(build, files.moods)
    write_material(files.terrain, TERRAIN_SHADER, build.look)
    write_material(files.water, WATER_SHADER, build.water.look)
    write_material(files.props, PROP_SHADER, build.prop_look)
    write_material(files.prop_shadow, PROP_SHADOW_SHADER, build.prop_shadow_look)
    write_shape(build, files, height_span, top, roof_span)
    write_look(build, files)
    write_limits(build, files.limits)
    write_bundle(build, files)
    for path in files.all():
        print(path.relative_to(ROOT))
    write_manifest(build.name, files.all())
    for paths, entries in (((image, top_image, light, mask), MAP_IMPORT), (shapes, ROCK_IMPORT),
                           ((prop_sheet,), PROP_IMPORT)):
        for path in paths:
            patch_import(path.with_name(path.name + ".import"), entries)
    if any(before.get(path) != fingerprint(path) for path in imported):
        print("Immagini o forme cambiate: ora lancia tools/godot.sh --headless --path . --import")


# ---------------------------------------------------------------------------
# Il manifesto: con quali programmi e' stata fatta l'ultima sfornata, e l'impronta di
# ogni file che ha scritto. Dice se una differenza viene dalla ricetta o dalla macchina.


def tool_versions():
    return {"python": "{}.{}".format(*sys.version_info), "numpy": np.__version__,
            "pillow": PIL.__version__}


def fingerprint(path):
    """L'impronta di un file. Nei file di testo gli "a capo" di Windows non contano."""
    content = path.read_bytes()
    if path.suffix != ".png":
        content = content.replace(b"\r\n", b"\n")
    return hashlib.sha256(content).hexdigest()


def read_manifest(name):
    """Il manifesto di una mappa, o None se non c'e' o non si legge."""
    path = ROOT / "art/maps" / name / MANIFEST
    try:
        manifest = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return None
    whole = isinstance(manifest, dict) and all(isinstance(manifest.get(key), dict)
                                               for key in ("versions", "files"))
    return manifest if whole else None


def write_manifest(name, files):
    path = ROOT / "art/maps" / name / MANIFEST
    prints = {file.relative_to(ROOT).as_posix(): fingerprint(file) for file in files}
    path.write_text(json.dumps({"versions": tool_versions(), "files": dict(sorted(prints.items()))},
                               indent=2) + "\n", encoding="utf-8", newline="\n")
    print(path.relative_to(ROOT))


def other_versions(manifest):
    """I programmi diversi da quelli del manifesto, uno per uno."""
    here = tool_versions()
    return [f"{tool} {here[tool]} (l'ultima sfornata: {then})"
            for tool, then in manifest["versions"].items() if here.get(tool) != then]


def check_manifest(build):
    """La riga di --check sul manifesto: elenca tutti i file che il forno scrive, e i
    programmi di qui e i file nel gioco sono quelli dell'ultima sfornata?"""
    manifest = read_manifest(build.name)
    if manifest is None:
        return f"[NO] manifesto: {MANIFEST} manca o non si legge, risforna la mappa"
    unlisted = [path.name for path in map_files(build).all()
                if path.relative_to(ROOT).as_posix() not in manifest["files"]]
    versions = other_versions(manifest)
    changed = [Path(file).name for file, was in manifest["files"].items()
               if not (ROOT / file).exists() or fingerprint(ROOT / file) != was]
    problems = []
    if unlisted:
        problems.append("non elenca file che il forno scrive: " + ", ".join(unlisted))
    if versions:
        problems.append("qui i programmi sono altri: " + ", ".join(versions) + "; risfornando i file "
                        "possono cambiare anche con la stessa ricetta")
    if changed:
        problems.append("file diversi da come li ha scritti il forno, o mancanti: " + ", ".join(changed))
    told = ", ".join(f"{tool} {version}" for tool, version in manifest["versions"].items())
    return (f"[NO] manifesto: {'; '.join(problems)}" if problems else
            f"[ok] manifesto: {len(manifest['files'])} file come li ha scritti il forno, con {told}")


# ---------------------------------------------------------------------------
# Le anteprime

PIXELS = 5  # pixel per unita' del mondo
# I punti degli oggetti disegnati sulla pianta: un colore per disegno, a giro.
PROP_DOTS = [(236, 214, 120), (200, 170, 90), (214, 150, 80), (150, 120, 96), (120, 100, 84),
             (150, 200, 130), (255, 255, 255), (230, 230, 230), (200, 200, 200)]
# Le anteprime degli oggetti: quante volte ingranditi, e accanto a che creatura (lo
# sprite, e il file da cui leggere quanto e' alta nel gioco).
PROP_ZOOM = 4
PROP_CREATURE = ("art/sprites/furetto_mascherato_1.png", "data/monsters/furetto_mascherato.tres")
# E le grandezze a cui si vedono nel gioco (pixel di schermo per unita', a 1080p: vista
# classica, Focus, rincorsa), ingrandite di tanto.
PROP_SCREENS = (80, 135, 212)
PROP_SCREEN_ZOOM = 2
KIND_COLORS = {"rock": (214, 128, 62), "water": (64, 132, 214), "border": (150, 70, 160)}


def camera_view(target):
    """Gli angoli del terreno che la camera inquadra guardando `target` verso nord,
    con l'inclinazione di partenza, su uno schermo 16:9. I numeri sono quelli di
    camera.tres; nella partita la camera gira tutto attorno (free_camera.tres)."""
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

    # Gli oggetti disegnati: un punto per ognuno, col colore del suo disegno.
    for x, z, kind, _tall, _mirror in build.props:
        sx, sy = px((x, z))
        draw.ellipse((sx - 2.5, sy - 2.5, sx + 2.5, sy + 2.5),
                     fill=PROP_DOTS[kind % len(PROP_DOTS)], outline=(0, 0, 0))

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


def prop_tints(build, mood):
    """Come un'atmosfera tinge gli oggetti, al sole e all'ombra, e il terreno che
    hanno sotto: [(luce, terreno), (luce, terreno)], colori fra 0 e 1. E' lo stesso
    conto di shaders/map_prop.gdshader, senza foschia e senza filtro."""
    as_color = lambda code: np.array([int(code[at:at + 2], 16) / 255 for at in (1, 3, 5)])
    light, mid, shade = (as_color(mood[name]) for name in ("light_color", "mid_color", "shade_color"))
    sun = light * build.prop_look["light_gain"] + mid * build.prop_look["fill_gain"]
    return [(sun, mid), (sun * shade / mid, shade)]


def tinted(drawing, tint):
    pixels = np.asarray(drawing, dtype=float)
    color = np.clip(pixels[..., :3] * tint, 0, 255)
    return Image.fromarray(np.rint(np.dstack((color, pixels[..., 3]))).astype(np.uint8), "RGBA")


def prop_drawings(build):
    """I disegni degli oggetti, ritagliati dal foglio, e i pixel per unita'."""
    recipe = RECIPES[build.name]
    side_x, side_y = recipe.PROP_STYLE["cell"]
    sheet = Image.fromarray(build.prop_sheet.image, "RGBA")
    drawings = []
    for number in range(len(build.prop_sway)):
        left, top = (number % build.prop_sheet.cells[0]) * side_x, (number // build.prop_sheet.cells[0]) * side_y
        cell = sheet.crop((left, top, left + side_x, top + side_y))
        drawings.append(cell.crop(cell.getchannel("A").point(lambda a: 255 * (a > 8)).getbbox()))
    return drawings, recipe.PROP_STYLE["pixels_per_unit"]


def line_up(pictures, zoom, ground, gap, resample):
    """Le figure in fila, coi piedi sulla stessa riga, ingrandite `zoom` volte."""
    pictures = [picture.resize((max(1, round(picture.width * zoom)), max(1, round(picture.height * zoom))),
                               resample) for picture in pictures]
    row = Image.new("RGB", (sum(picture.width + gap for picture in pictures) + gap,
                            max(picture.height for picture in pictures) + 2 * gap), ground)
    left = gap
    for picture in pictures:
        row.paste(picture, (left, row.height - gap - picture.height), picture)
        left += picture.width + gap
    return row


def stack(rows, ground):
    page = Image.new("RGB", (max(row.width for row in rows), sum(row.height for row in rows)), ground)
    top = 0
    for row in rows:
        page.paste(row, (0, top))
        top += row.height
    return page


def draw_props(build):
    """Gli oggetti disegnati accanto a una creatura con gli stessi pixel per unita',
    come li tinge l'atmosfera con cui si parte, sul tono di mezzo del suo terreno:
    ingranditi, e poi alle grandezze a cui si vedono nel gioco."""
    drawings, density = prop_drawings(build)
    tint, ground = prop_tints(build, build.moods[build.default_mood])[0]
    drawings = [tinted(drawing, tint) for drawing in drawings]
    ground = tuple(int(v) for v in np.rint(ground * 255))
    sprite, data = PROP_CREATURE
    creature = Image.open(ROOT / sprite).convert("RGBA")
    tall = read_tres_numbers(ROOT / data, "sprite_size")[0]
    side = round(density * tall)
    creature = creature.resize((side, side), Image.Resampling.LANCZOS)
    creature = creature.crop(creature.getbbox())
    half = (len(drawings) + 1) // 2
    rows = [line_up([creature] + group, PROP_ZOOM, ground, 10 * PROP_ZOOM, Image.Resampling.NEAREST)
            for group in (drawings[:half], drawings[half:])]
    for screen in PROP_SCREENS:
        row = line_up([creature] + drawings, screen / density, ground, 12, Image.Resampling.LANCZOS)
        rows.append(row.resize((row.width * PROP_SCREEN_ZOOM, row.height * PROP_SCREEN_ZOOM),
                               Image.Resampling.NEAREST))
    return stack(rows, ground)


def draw_prop_moods(build):
    """Gli oggetti come li tinge ogni atmosfera: una riga al sole e una all'ombra."""
    drawings, _ = prop_drawings(build)
    rows = []
    for mood in build.moods:
        for tint, ground in prop_tints(build, mood):
            rows.append(line_up([tinted(drawing, tint) for drawing in drawings], 2,
                                tuple(int(v) for v in np.rint(ground * 255)), 16,
                                Image.Resampling.NEAREST))
    return stack(rows, (0, 0, 0))


def write_previews(build, folder):
    folder.mkdir(parents=True, exist_ok=True)
    for name, picture in (("plan.png", draw_plan(build)), ("slope.png", draw_slope(build)),
                          ("light.png", draw_table(build.light)),
                          ("mask.png", draw_table(build.mask)),
                          ("props.png", draw_props(build)),
                          ("props_moods.png", draw_prop_moods(build))):
        picture.save(folder / name)
        print(folder / name)


# ---------------------------------------------------------------------------


def failures(lines):
    """I nomi dei controlli che non passano."""
    return [line[5:].split(":")[0] for line in lines if line.startswith("[NO]")]


def bake(build, force):
    """Scrive la mappa nel gioco, ma solo se passa i suoi controlli (o con --force)."""
    lines = check(build)
    failed = failures(lines)
    if failed:
        print("\n".join(line for line in lines if line.startswith("[NO]")))
        if not force:
            print(f"Forno delle mappe, {build.name}: NON SCRITTA, non va: {', '.join(failed)}. "
                  "Correggi la ricetta, o usa --force per scriverla lo stesso.")
            sys.exit(1)
        print(f"!!! --FORCE: la mappa {build.name} viene scritta nel gioco ANCHE SE non va: "
              f"{', '.join(failed)} !!!")
    manifest = read_manifest(build.name)
    versions = other_versions(manifest) if manifest is not None else []
    if versions:
        print(f"Attenzione, programmi diversi dall'ultima sfornata: {', '.join(versions)}. I file possono "
              "cambiare anche con la stessa ricetta.")
    write_map(build)


def main():
    parser = argparse.ArgumentParser(description="Forno delle mappe.")
    parser.add_argument("map", choices=sorted(RECIPES), help="quale mappa")
    parser.add_argument("--check", action="store_true", help="controlla la mappa")
    parser.add_argument("--preview", metavar="DIR", type=Path, help="scrive le anteprime in DIR")
    parser.add_argument("--force", action="store_true",
                        help="sforna anche se un controllo non passa")
    options = parser.parse_args()

    build = RECIPES[options.map].build()
    if not options.check and options.preview is None:
        bake(build, options.force)
    if options.preview is not None:
        write_previews(build, options.preview)
    if options.check:
        lines = check(build) + [check_manifest(build)]
        print("\n".join(lines))
        failed = failures(lines)
        if failed:
            print(f"Forno delle mappe, {build.name}: non va: {', '.join(failed)}.")
            sys.exit(1)
        print(f"Forno delle mappe, {build.name}: tutto come previsto ({len(lines)} controlli).")


if __name__ == "__main__":
    main()
