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
dove finisce il terreno (tools/map_view_checks.py).

Uso:
    python3 tools/map_bake.py canyon                  scrive la mappa nel gioco:
                                                      art/maps/canyon/ (altezze,
                                                      tetto di terreno e rocce,
                                                      pavimento dell'occhio, dove
                                                      si puo' stare, griglia delle
                                                      strade, luce cotta,
                                                      materiali, forme delle rocce,
                                                      foglio degli oggetti disegnati),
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
    BLOCK_CELL, ROUTE_NO_FLOAT, ROUTE_NO_WALK, WALK_MARKS, WALK_OUTSIDE, block_centers, blocked_at,
    blocked_grid, eye_floor, grid_points, height_at, height_step,
    inside_polygon, label_regions, of_kind, polyline_distance, polyline_length,
    read_height_png, read_tres_numbers, roof, route_grid, slope_degrees, spot_name, stop_line, tres_bool, tres_call,
    tres_color, tres_number, tres_points, walk_grid, window_drop, write_height_png, write_material, write_rgb_png, write_tres,
)
from map_rocks import check_rim, place_points, shape_vertices, stretches, write_rock_obj
from map_view_checks import check_closed_world, check_eye, check_shake

ROOT = Path(__file__).resolve().parent.parent
RECIPES = {"canyon": map_canyon}

WALKER = {"rock", "water", "border"}  # cosa ferma chi cammina
FLOATER = {"rock", "border"}  # cosa ferma chi fluttua

# Come MapObstacle.Kind (scripts/resources/map_obstacle.gd).
KIND_NUMBERS = {"rock": 0, "water": 1, "border": 2}
PROBES = 64  # punti di controllo scritti nel file della mappa
# Le voci del .import delle immagini della mappa (altezze, tetto, pavimento
# dell'occhio, dove si puo' stare, strade, luce, materiali): i pixel devono arrivare intatti.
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
EYE_FLOOR_SAMPLES = 300  # in quanti punti il pavimento dell'occhio si rifa' a mano
FORD_SAMPLE = 0.05  # il passo con cui si misura la larghezza dei guadi
# I campi di MapMood che sono colori (scripts/resources/map_mood.gd).
MOOD_COLORS = ("sky_color", "fog_color", "light_color", "mid_color", "shade_color", "rim_color",
               "water_color", "water_deep_color", "water_foam_color")


# ---------------------------------------------------------------------------
# I controlli


def span(obstacle):
    """Quanto e' lungo in tutto un ostacolo, spessore compreso."""
    far = max(math.dist(a, b) for a in obstacle.points for b in obstacle.points)
    return far + 2 * obstacle.radius


def split_rocks(build):
    """(pareti, gruppi di massi): e' parete cio' che e' lungo piu' di 8 unita'."""
    rocks = of_kind(build, "rock")
    return [o for o in rocks if span(o) > 8.0], [o for o in rocks if span(o) <= 8.0]


def ford_passage(build, water, ford, rooms=None):
    """Quanto e' larga la strettoia di un guado: la distanza piu' corta fra
    l'acqua che sta a monte e quella che sta a valle (con lo spazio di `rooms` in piu',
    come in blocked_at)."""
    reach = build.ford_width / 2 + 2 * (water.radius + (rooms or {}).get("water", 0.0))
    side = np.arange(-reach, reach + FORD_SAMPLE / 2, FORD_SAMPLE)
    x, z = np.meshgrid(ford[0] + side, ford[1] + side)
    wet = blocked_at(build, {"water"}, x, z, rooms)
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
        passages = [ford_passage(build, water[0], ford, build.rooms) for ford in build.fords]
        parts = [label_regions(~blocked_grid(build, kinds, build.rooms))[1] for kinds in (WALKER, FLOATER)]
        note("stanza", parts == [1, 1] and min(passages, default=0.0) >= recipe.FORD_WALK_WIDTH,
             f"tenendosi a {build.rooms['rock']} dalle rocce e a {build.rooms['water']} dall'acqua il campo resta "
             f"in {parts[0]} pezzo/i per chi cammina e {parts[1]} per chi fluttua (1 e 1), e ai guadi il passaggio "
             f"piu' stretto e' {', '.join(f'{passage:.2f}' for passage in passages) or '-'} "
             f"(almeno {recipe.FORD_WALK_WIDTH:.0f})")
    else:
        note("torrente", False, f"{len(water)} ostacoli d'acqua (ne serve 1)")
        note("guadi", False, "nessun torrente, nessun guado")
        note("stanza", False, "senza torrente non si misura")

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
        south_mean = south_fall(build, border[0])
        note("sud", south_mean <= low - 3,
             f"oltre il bordo il terreno sta in media a {south_mean:.1f}, "
             f"il campo non scende sotto {low:.1f} (almeno 3 di meno)")
        note("pareti", *check_walls(build, recipe, high))
    else:
        note("sud", False, "manca il bordo")
        note("pareti", False, "manca il bordo")

    for name, result in (("occhio fuori", check_eye), ("scossa", check_shake), ("mondo chiuso", check_closed_world),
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


def south_fall(build, border):
    """La quota media del terreno nelle 10 unita' a sud del bordo, colonna per colonna e
    senza gli angoli del campo."""
    x, z = grid_points(build.rect, build.cell)
    inside = inside_polygon(x, z, border.points)
    south_rows = round(10 / build.cell)
    reach = max(abs(px) for px, _ in border.points) - 20
    south = []
    for col in np.nonzero(np.abs(x[0]) <= reach)[0]:
        last = np.nonzero(inside[:, col])[0][-1]
        south.append(build.height[last + 1:last + 1 + south_rows, col].mean())
    return float(np.mean(south))


def check_walls(build, recipe, high):
    """Le grandi pareti chiudono il canyon da ogni parte: da ogni punto in cui ci si ferma
    (fuori dalle due bocche del torrente), allontanandosi dritti dal centro del campo, entro
    WALLS_WITHIN la roccia arriva WALL_RISE sopra il punto piu' alto del campo (`high`). A sud
    e' la parete oltre la gola. La parete e' interrotta solo dalla gola da cui il torrente
    entra: ci dev'essere, e fra le sue due sponde ci sono al piu' MAX_GORGE_WIDTH.
    Restituisce (passa?, cosa dire)."""
    border, water = of_kind(build, "border")[0], of_kind(build, "water")
    within, needed = recipe.WALLS_WITHIN, high + recipe.WALL_RISE
    ground = lambda x, z: height_at(build.height, build.rect, build.cell, x, z)
    stops = stop_line(build, recipe.VIEW_STEP)
    if not len(stops):
        return False, "dentro il bordo non c'e' posto per nessuno"
    if not water:
        return False, "manca il torrente, con la gola da cui entra"
    # Verso fuori: via dal centro del campo. Andando verso il punto piu' vicino del bordo, dai
    # fianchi di uno sperone si attraverserebbe lo sperone, che e' tutto alla portata della
    # camera e quindi basso.
    out = stops - np.mean(border.points, axis=0)
    out /= np.hypot(*out.T)[:, None]
    far = np.arange(0.0, within + build.cell / 4, build.cell / 2)
    tall = ground(stops[:, :1] + out[:, :1] * far, stops[:, 1:] + out[:, 1:] * far) >= needed
    reached = np.where(tall.any(axis=1), far[tall.argmax(axis=1)], np.inf)
    wet = np.min([polyline_distance(*stops.T, o.points) - o.radius for o in water],
                 axis=0) <= recipe.BORDER_WATER_MARGIN
    problems = []
    lost = stretches(~np.isfinite(reached) & ~wet)
    if lost:
        problems.append("senza parete " + ", ".join(
            f"{len(part) * recipe.VIEW_STEP:.0f} unita' da {spot_name(stops[part[0]])} a {spot_name(stops[part[-1]])}"
            for part in lost))
    # Dove la parete e' piu' lontana, lato per lato (da che parte e' "fuori").
    worst = []
    for name, facing in (("nord", (0, -1)), ("est", (1, 0)), ("sud", (0, 1)), ("ovest", (-1, 0))):
        own = np.nonzero((out @ np.array(facing) >= math.sqrt(0.5) - 1e-9) & np.isfinite(reached) & ~wet)[0]
        at = own[reached[own].argmax()] if len(own) else None
        worst.append(f"{name} mai" if at is None else f"{name} a {reached[at]:.1f} da {spot_name(stops[at])}")
    # La gola da cui il torrente entra: lungo il suo corso, dalla sorgente al bordo, la roccia
    # non lo chiude mai; e dove ai suoi lati ci sono le pareti, fra una e l'altra c'e' poco.
    course = np.array(water[0].points)
    inlet = course[:int(np.argmax(inside_polygon(*course.T, border.points)))]
    gorge = "manca"
    if not len(inlet) or (ground(*inlet.T) >= needed).any():
        problems.append("manca la gola da cui entra il torrente: la parete e' chiusa da una parte all'altra")
    else:
        way = np.gradient(inlet, axis=0)
        across = np.column_stack((-way[:, 1], way[:, 0])) / np.hypot(*way.T)[:, None]
        aside = np.arange(0.0, recipe.MAX_GORGE_WIDTH + build.cell / 4, build.cell / 2)
        banks = []
        for sign in (-1.0, 1.0):
            wall = ground(inlet[:, :1] + sign * across[:, :1] * aside, inlet[:, 1:] + sign * across[:, 1:] * aside) >= needed
            banks.append(np.where(wall.any(axis=1), aside[wall.argmax(axis=1)], np.inf))
        wide = banks[0] + banks[1]
        if not np.isfinite(wide).any():
            problems.append("la gola da cui entra il torrente non ha pareti ai lati")
        else:
            widest = float(wide[np.isfinite(wide)].max())
            gorge = f"larga al piu' {widest:.1f} fra le sue pareti (al massimo {recipe.MAX_GORGE_WIDTH:.0f})"
            if widest > recipe.MAX_GORGE_WIDTH:
                problems.append("la gola da cui entra il torrente e' troppo larga")
    return not problems, (
        f"da {int((~wet).sum())} punti dove ci si ferma, allontanandosi dal centro del campo, la roccia arriva "
        f"a {needed:.1f} ({recipe.WALL_RISE:.0f} sopra il punto piu' alto del campo, {high:.1f}) entro {within:.0f}; "
        f"al piu' tardi: {', '.join(worst)}; la gola da cui entra il torrente: {gorge}"
        + ("; " + "; ".join(problems) if problems else ""))


def read_grid(path):
    """Una griglia di byte (dove si puo' stare, le strade) come sta nel gioco, o None se
    manca o non si legge."""
    try:
        with Image.open(path) as image:
            return np.array(image)
    except OSError:
        return None


def check_walk(build, grid):
    """La riga di controllo della griglia di dove si puo' stare (`grid`: quella che si sta
    per scrivere, o quella nel gioco). A piu' di una cella dalla linea su cui ci si ferma
    ogni byte dice dentro o fuori (1) come il bordo vero, misurato col limite di blocked_at
    e non con la linea da cui la griglia e' fatta. I segni di roccia (2) e acqua (3) non sono
    mai ottimisti: dove mancano, al centro della cella e nei suoi quattro angoli non c'e'
    niente di vietato; e a piu' di una cella da ogni cosa vietata non ce ne sono."""
    if grid is None:
        return "[NO] griglia: walk.png manca o non si legge, risforna la mappa"
    x, z = grid_points(build.rect, build.cell)
    if grid.shape != x.shape or grid.dtype != np.uint8:
        return (f"[NO] griglia: {grid.dtype} di misura {grid.shape}, serve un byte per ognuna "
                f"delle {x.shape[1]}x{x.shape[0]} altezze")
    line = stop_line(build, build.cell)
    if not len(line):
        return "[NO] griglia: dentro il bordo non c'e' posto per nessuno"
    outside = blocked_at(build, {"border"}, x, z)
    far = polyline_distance(x, z, list(map(tuple, line)), closed=True) > build.cell
    unknown = int((~np.isin(grid, (0, WALK_OUTSIDE, *WALK_MARKS.values()))).sum())
    beyond = grid == WALK_OUTSIDE
    shut, open_ = int((far & ~outside & beyond).sum()), int((far & outside & ~beyond).sum())
    x0, z0, width, depth = build.rect
    half = build.cell / 2
    corner_x, corner_z = grid_points((x0 - half, z0 - half, width + build.cell, depth + build.cell), build.cell)
    around = {"rock": {"rock", "border"}, "water": {"water"}}
    # Tutto piu' largo di una cella, e i guadi piu' stretti: oltre, un segno e' di troppo.
    wide = {kind: build.rooms.get(kind, 0.0) + build.cell for kind in WALKER}
    grown = replace(build, ford_width=build.ford_width - 2 * build.cell)
    missing = needless = 0
    marks = []
    for kind, own in around.items():
        # Chi cammina e' fermato da tutti e due i segni, chi fluttua solo da quello di roccia.
        told = beyond | (grid == WALK_MARKS["rock"]) | ((grid == WALK_MARKS["water"]) & (kind == "water"))
        corners = blocked_at(build, own, corner_x, corner_z, build.rooms)
        touched = (blocked_at(build, own, x, z, build.rooms) | corners[:-1, :-1] | corners[1:, :-1]
                   | corners[:-1, 1:] | corners[1:, 1:])
        missing += int((touched & ~told).sum())
        own_marks = grid == WALK_MARKS[kind]
        needless += int((own_marks & ~blocked_at(grown, own, x, z, wide)).sum())
        marks.append(int(own_marks.sum()))
    good = not (unknown or shut or open_ or missing or needless) and min(marks) > 0
    return (f"[{'ok' if good else 'NO'}] griglia: {grid.shape[1]}x{grid.shape[0]} celle, "
            f"{(grid == 0).mean():.1%} dove si passa; delle {int(far.sum())} a piu' di {build.cell} dalla linea "
            f"su cui ci si ferma, {shut} dentro date per fuori e {open_} fuori date per dentro; segnate {marks[0]} per "
            f"roccia e bordo e {marks[1]} per l'acqua: {missing} segni mancano e {needless} sono di troppo; "
            f"{unknown} con un valore che non e' 0, 1, 2 o 3")


def ford_route_cells(build, routes, water, ford):
    """Quante caselle aperte in fila ha un guado sulla griglia delle strade, nel punto piu'
    stretto: quelle che servono, passando anche in diagonale, per unire l'acqua a monte con
    quella a valle, cioe' quante bisognerebbe chiuderne perche' non si passi piu'."""
    reach = build.ford_width / 2 + 2 * (water.radius + build.rooms.get("water", 0.0))
    x, z = block_centers(build.rect, build.route_cell)
    near = (np.abs(x - ford[0]) <= reach) & (np.abs(z - ford[1]) <= reach)
    labels, count = label_regions(near & ((routes & ROUTE_NO_WALK) != 0))
    if count != 2:
        return 0
    first, second = (np.argwhere(labels == number) for number in (1, 2))
    return int(np.abs(first[:, None] - second[None]).max(axis=2).min()) - 1


def check_routes(build, routes):
    """La riga di controllo della griglia delle strade (`routes`: quella che si sta per
    scrivere, o quella nel gioco): e' quella della ricetta, il campo e' un pezzo solo per chi
    cammina e per chi fluttua, e dai guadi si passa larghi."""
    if routes is None:
        return "[NO] strade: routes.png manca o non si legge, risforna la mappa"
    wanted = route_grid(build)
    if routes.shape != wanted.shape or routes.dtype != np.uint8:
        return (f"[NO] strade: {routes.dtype} di misura {routes.shape}, serve un byte per ognuna "
                f"delle {wanted.shape[1]}x{wanted.shape[0]} caselle")
    other = int((routes != wanted).sum())
    opened = [(routes & bit) == 0 for bit in (ROUTE_NO_WALK, ROUTE_NO_FLOAT)]
    parts = [label_regions(cells)[1] for cells in opened]
    water = of_kind(build, "water")
    fords = [ford_route_cells(build, routes, water[0], ford) for ford in build.fords] if len(water) == 1 else []
    least = RECIPES[build.name].FORD_ROUTE_CELLS
    good = other == 0 and parts == [1, 1] and min(fords, default=0) >= least
    return (f"[{'ok' if good else 'NO'}] strade: {routes.shape[1]}x{routes.shape[0]} caselle da {build.route_cell}, "
            f"aperte {int(opened[0].sum())} per chi cammina in {parts[0]} pezzo/i e {int(opened[1].sum())} per chi "
            f"fluttua in {parts[1]} (1 e 1); ai guadi {', '.join(map(str, fords)) or '-'} caselle aperte in fila "
            f"(almeno {least}); {other} diverse da quelle della ricetta")


def read_eye_floor(files):
    """Il pavimento dell'occhio come sta nel gioco e quanto ci si sbaglia arrotondando, o
    (None, 0) se manca o non si legge."""
    try:
        low, high = (read_tres_numbers(files.shape, f"eye_floor_{end}")[0] for end in ("min", "max"))
        return read_height_png(files.eye_floor, low, high), height_step(low, high) / 2
    except (OSError, SystemExit):  # manca l'immagine, o la forma non ne sa niente
        return None, 0.0


def check_eye_floor(build, top, table, rounding=0.0):
    """La riga di controllo del pavimento dell'occhio (`table`: quello che si sta per
    scrivere, o quello nel gioco, che sbaglia fino a `rounding`). `top` e' il tetto."""
    name = "pavimento dell'occhio"
    if table is None:
        return f"[NO] {name}: eye_floor.png manca o non si legge, risforna la mappa"
    if table.shape != top.shape:
        return f"[NO] {name}: misura {table.shape}, serve un punto per ognuna delle {top.shape} altezze"
    recipe = RECIPES[build.name]
    fall, top, table = recipe.EYE_FLOOR_FALL, top.astype(float), table.astype(float)
    slack = rounding + 1e-4  # i conti sono a 32 bit
    under = float((top - table).max())
    steepest = max(float(np.abs(np.diff(table, axis=axis)).max()) for axis in (0, 1))
    # Lontano da ogni roccia vale il terreno. Le rocce di dentro sporgono al piu' di
    # MAX_FIELD_OBSTACLE, da un terreno che li' attorno cambia al piu' di MAX_SCREEN_DROP; il
    # contorno puo' salire fino al punto piu' alto della mappa.
    x, z = grid_points(build.rect, build.cell)
    inside = np.ones(x.shape, dtype=bool)
    for obstacle in build.obstacles:
        if obstacle.kind == "water":
            continue
        rise = (top.max() - build.height if obstacle.kind == "border"
                else recipe.MAX_FIELD_OBSTACLE + recipe.MAX_SCREEN_DROP)
        away = polyline_distance(x, z, obstacle.points, obstacle.closed) - obstacle.radius
        inside &= away > recipe.WALK_ROOM_ROCK + rise / fall
        if obstacle.kind == "border":
            inside &= inside_polygon(x, z, obstacle.points)
    bare = float(np.abs(table - build.height)[inside].max()) if inside.any() else math.inf
    # E in qualche punto a caso, sempre gli stessi, la regola rifatta su tutta la mappa.
    rng = np.random.default_rng(recipe.SEED + 2)
    wrong = 0.0
    for row, col in zip(*(rng.integers(side, size=EYE_FLOOR_SAMPLES) for side in top.shape)):
        exact = (top - fall * np.hypot(x - x[row, col], z - z[row, col])).max()
        wrong = max(wrong, abs(float(table[row, col] - exact)))
    good = (under <= slack and steepest <= fall * build.cell + 2 * slack and bare <= slack and wrong <= slack)
    return (f"[{'ok' if good else 'NO'}] {name}: sotto il tetto al piu' di {max(under, 0.0):.4f}, fra due punti "
            f"vicini cambia al piu' di {steepest:.4f} (la falda ne concede {fall * build.cell:.1f}); in "
            f"{int(inside.sum())} punti lontani dalle rocce differisce dal terreno al piu' di {bare:.4f}, e in "
            f"{EYE_FLOOR_SAMPLES} punti a caso dalla regola rifatta su tutta la mappa al piu' di {wrong:.4f} "
            f"(l'arrotondamento e' {rounding:.4f})")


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
    eye_floor: Path
    walk: Path
    routes: Path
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
        height=art / "height.png", roof=art / "roof.png", eye_floor=art / "eye_floor.png",
        walk=art / "walk.png", routes=art / "routes.png", light=art / "light.png", mask=art / "mask.png",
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


def write_shape(build, files, height_span, top, roof_span, floor_span):
    """Scrive la forma (MapShape): dove si sta, a che quota, e dove non si passa. `top` e'
    il tetto; le tre coppie sono gli estremi di altezze, tetto e pavimento dell'occhio, come
    sono finiti nelle immagini."""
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
         ("roof", "Texture2D", res(files.roof)),
         ("eye_floor", "Texture2D", res(files.eye_floor)),
         ("walk", "Texture2D", res(files.walk)),
         ("routes", "Texture2D", res(files.routes))],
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
         ("eye_floor_image", 'ExtResource("eye_floor")'),
         ("eye_floor_min", tres_number(floor_span[0])),
         ("eye_floor_max", tres_number(floor_span[1])),
         ("walk_image", 'ExtResource("walk")'),
         ("route_image", 'ExtResource("routes")'),
         ("route_side", tres_number(build.route_cell)),
         ("obstacles", f'Array[ExtResource("obstacle")]([{obstacle_list}])'),
         ("fords", tres_points(build.fords)),
         ("ford_width", tres_number(build.ford_width)),
         ("ford_ramp", tres_number(build.water.ford_ramp)),
         ("rock_room", tres_number(build.rooms["rock"])),
         ("water_room", tres_number(build.rooms["water"])),
         ("probe_points", tres_points(points)),
         ("probe_heights", tres_call("PackedFloat32Array", heights)),
         ("roof_probe_points", tres_points(roof_points)),
         ("roof_probe_heights", tres_call("PackedFloat32Array", roof_heights))])


def write_look(build, files):
    """Scrive l'aspetto (MapLook): tutto cio' che serve solo a disegnare."""
    recipe = RECIPES[build.name]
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
         ("props", tres_call("PackedFloat32Array", [v for prop in build.props for v in prop])),
         ("silhouette_ally", tres_color(recipe.SILHOUETTE_ALLY)),
         ("silhouette_enemy", tres_color(recipe.SILHOUETTE_ENEMY)),
         ("silhouette_alpha", tres_number(recipe.SILHOUETTE_ALPHA)),
         ("silhouette_margin", tres_number(recipe.SILHOUETTE_MARGIN))])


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


def write_map(build, walk, routes, top, floor):
    """Scrive le immagini (altezze, tetto, pavimento dell'occhio, dove si puo' stare, strade,
    luce, materiali), le atmosfere, i materiali di terreno, acqua e oggetti, il file della mappa
    coi suoi tre pezzi (MapData: MapShape, MapLook, MapLimits) e il manifesto. `walk` e' la
    griglia di dove si puo' stare, `routes` quella delle strade, `top` il tetto e `floor` il pavimento dell'occhio, gia'
    controllati."""
    recipe = RECIPES[build.name]
    files = map_files(build)
    image, top_image, light, mask, prop_sheet, shapes = (
        files.height, files.roof, files.light, files.mask, files.prop_sheet, files.shapes)
    # Quello che Godot importa: se cambia, va rifatta l'importazione.
    imported = (image, top_image, files.eye_floor, files.walk, files.routes, light, mask, prop_sheet, *shapes)
    before = {path: fingerprint(path) for path in imported if path.exists()}
    image.parent.mkdir(parents=True, exist_ok=True)
    files.data.parent.mkdir(parents=True, exist_ok=True)
    height_span = write_height_png(image, build.height)
    roof_span = write_height_png(top_image, top)
    floor_span = write_height_png(files.eye_floor, floor)
    Image.fromarray(walk).save(files.walk)  # un canale solo: il valore e' il byte
    Image.fromarray(routes).save(files.routes)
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
    write_shape(build, files, height_span, top, roof_span, floor_span)
    write_look(build, files)
    write_limits(build, files.limits)
    write_bundle(build, files)
    for path in files.all():
        print(path.relative_to(ROOT))
    write_manifest(build.name, files.all())
    for paths, entries in (((image, top_image, files.eye_floor, files.walk, files.routes, light, mask), MAP_IMPORT),
                           (shapes, ROCK_IMPORT), ((prop_sheet,), PROP_IMPORT)):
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
    camera.tres; nella partita la camera gira tutto attorno (free_camera_wide.tres)."""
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
    walk, routes = walk_grid(build), route_grid(build)
    top = roof(build)
    floor = eye_floor(top, build.cell, RECIPES[build.name].EYE_FLOOR_FALL)
    lines = check(build) + [check_walk(build, walk), check_routes(build, routes), check_eye_floor(build, top, floor)]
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
    write_map(build, walk, routes, top, floor)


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
        files = map_files(build)
        lines = check(build) + [check_walk(build, read_grid(files.walk)),
                                check_routes(build, read_grid(files.routes)),
                                check_eye_floor(build, roof(build), *read_eye_floor(files)),
                                check_manifest(build)]
        print("\n".join(lines))
        failed = failures(lines)
        if failed:
            print(f"Forno delle mappe, {build.name}: non va: {', '.join(failed)}.")
            sys.exit(1)
        print(f"Forno delle mappe, {build.name}: tutto come previsto ({len(lines)} controlli).")


if __name__ == "__main__":
    main()
