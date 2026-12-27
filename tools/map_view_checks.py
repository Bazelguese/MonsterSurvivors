"""I controlli della camera che gira, per il forno delle mappe (tools/map_bake.py).

Si prova chi sta fermo contro il bordo, in ogni direzione e in ogni vista del gioco
(tools/map_view.py): l'occhio fuori dalla roccia, e nessuno sguardo che arriva dove finisce
il terreno. Ogni controllo restituisce (passa?, cosa dire).
"""

import math
from pathlib import Path

import numpy as np

from map_core import (
    eye_floor, height_at, nearest_on_line, of_kind, polygon_depth, read_tres_numbers, rim_rocks, roof,
    spot_name, stop_line,
)
from map_view import (
    CONTOUR_TILTS, FREE_CAMERA, CameraChanged, World, eye, game_views, largest_shake, looked_at, screen_rays,
    turn_name,
)

ROOT = Path(__file__).resolve().parent.parent


class CannotLook(Exception):
    """Alla ricetta manca qualcosa, e le prove non si possono fare."""


def keeper(line):
    """La funzione che riporta sulla linea su cui ci si ferma (`line`, i suoi punti in fila) i
    punti che la passano, come MapShape.nearest_inside."""
    depth = polygon_depth(line)

    def inside(points):
        points = points.copy()
        out = depth(*points.T) < 0.0
        if out.any():
            points[out] = nearest_on_line(points[out], line)
        return points

    return inside


def rim_views(build, recipe, tilts=None):
    """Tutte le prove lungo il bordo. Restituisce i punti in cui ci si ferma, le prove una
    vista e una direzione alla volta, (schermo, vista, girata, quota del terreno guardato,
    occhi), e come si raccontano. Con `tilts` la vista normale ha quei limiti invece di quelli
    del gioco (game_views)."""
    if not of_kind(build, "border"):
        raise CannotLook("manca il bordo")
    stops = stop_line(build, recipe.VIEW_STEP)
    if not len(stops):
        raise CannotLook("dentro il bordo non c'e' posto per nessuno")
    ground = lambda x, z: height_at(build.height, build.rect, build.cell, x, z)
    feet = ground(*stops.T)
    turns = np.arange(recipe.VIEW_DIRECTIONS) * 360 / recipe.VIEW_DIRECTIONS
    probes = []
    inside = keeper(stops)
    for screen in recipe.SCREENS:
        try:
            views = game_views(ROOT, screen[0] / screen[1], tilts=tilts)
        except CameraChanged as problem:
            raise CannotLook(str(problem)) from problem
        for view in views:
            for turn in turns:
                look = looked_at(stops, view, turn, inside)
                # La camera segue piano la quota del punto guardato (camera_rig.gd, _process):
                # vale la piu' bassa fra quella e i piedi di chi si inquadra.
                base = np.minimum(feet, ground(*look.T))
                probes.append((screen, view, turn, base, eye(look.T, base, view, turn)))
    told = (f"{len(stops)} punti dove ci si ferma lungo il bordo x {len(turns)} direzioni x "
            f"{len(views)} viste x {len(recipe.SCREENS)} schermi: "
            + ", ".join(f"{wide}x{tall}" for wide, tall in recipe.SCREENS))
    return stops, probes, told


def shaken(top, cell, shake):
    """Il tetto, largo quanto serve perche' valga anche per un occhio spostato di `shake`
    lungo ognuno dei due assi."""
    reach = math.ceil(shake / cell)
    for axis in (0, 1):
        pad = [(reach, reach) if a == axis else (0, 0) for a in (0, 1)]
        top = np.lib.stride_tricks.sliding_window_view(
            np.pad(top, pad, mode="edge"), 2 * reach + 1, axis=axis).max(axis=-1)
    return top


def check_eye(build, recipe):
    """L'occhio della camera non entra nel terreno ne' nelle rocce del bordo. Due prove.
    La prima e' quella con cui il contorno e' stato approvato, con la vista normale fra le
    inclinazioni per cui e' disegnato (CONTOUR_TILTS): le viste alte, quelle che passano sopra
    qualunque cosa ci sia nel campo (MAX_FIELD_OBSTACLE piu' EYE_MARGIN), ci devono riuscire da
    sole. Quelle piu' basse il gioco le alza EYE_MARGIN sopra il pavimento dell'occhio
    (camera_rig.gd, _apply), che non sta mai sotto il tetto: li' il tetto sotto l'occhio non deve
    superare MAX_FIELD_OBSTACLE sul terreno guardato, cosi' al bordo la camera non si alza piu'
    che accanto a un masso.
    La seconda e' per la camera di oggi, che il giocatore inclina anche di meno e di piu' (deciso
    da Davide il 2026-12-27, sapendo che contro il bordo la camera si alza): da ogni vista, dove
    il gioco alza l'occhio, da lassu' non deve guardare piu' ripido della vista normale piu'
    ripida del contorno. Per queste viste che l'occhio resti fuori dalla roccia non lo prova piu'
    il forno da solo: lo fa il gioco a ogni fotogramma (camera_rig.gd, _least_rise), e lo guardano
    i controlli del canyon ("l'occhio sta sempre sopra il tetto")."""
    try:
        stops, drawn, told = rim_views(build, recipe, CONTOUR_TILTS)
        _, played, _ = rim_views(build, recipe)
    except CannotLook as problem:
        return False, str(problem)
    rocks = rim_rocks(build)
    # Quanto si alza davvero lo dice il pavimento dell'occhio del gioco, con tutte le rocce.
    floor = eye_floor(roof(build), build.cell, recipe.EYE_FLOOR_FALL)
    drawn_ok, drawn_lines, count = _eye_as_drawn(build, recipe, stops, drawn, rocks, floor)
    played_ok, played_line = _eye_as_played(build, recipe, stops, played, floor)
    least, most = CONTOUR_TILTS["tilt_min"], CONTOUR_TILTS["tilt_max"]
    missing = "" if rocks else "manca la roccia al bordo, si e' guardato solo il terreno; "
    return drawn_ok and played_ok and bool(rocks), (
        f"{missing}{count} prove ({told}), contro terreno e {len(rocks)} rocce del bordo "
        f"(non parete bassa e massi), con la vista normale fra {least:g} e {most:g} gradi, quelli "
        f"per cui il contorno e' disegnato; " + "; ".join(drawn_lines + [played_line]))


def _eye_as_drawn(build, recipe, stops, probes, rocks, floor):
    """La prova con cui il contorno e' stato approvato (check_eye). Restituisce se passa, le
    righe da dire e quante prove ha fatto."""
    # Parete bassa e massi non contano: li' la camera la alza il gioco.
    top = roof(build, rocks)
    roofs = {shake: shaken(top, build.cell, shake) for shake in {view.shake for _, view, *_ in probes}}
    margin, tallest = recipe.EYE_MARGIN, recipe.MAX_FIELD_OBSTACLE
    # Per ogni famiglia: prove, sbagliate, e la peggiore (di quanto, e dove).
    count, bad, worst = {True: 0, False: 0}, {True: 0, False: 0}, {True: None, False: None}
    inside, lift, swing, eased = 0, 0.0, 0.0, 0
    for screen, view, turn, base, eyes in probes:
        under = height_at(roofs[view.shake], build.rect, build.cell, eyes[:, 0], eyes[:, 2])
        room = eyes[:, 1] - under
        high = view.height >= tallest + margin
        spare = room - margin if high else base + tallest - under
        count[high] += len(spare)
        bad[high] += int((spare < 0).sum())
        at = int(spare.argmin())
        if worst[high] is None or spare[at] < worst[high][0]:
            value = room[at] if high else under[at] - base[at]
            worst[high] = (float(spare[at]), f"{value:.2f}",
                           f"da {spot_name(stops[at])}, girata {turn_name(turn)}, vista {view}, schermo "
                           f"{screen[0]}x{screen[1]}, con l'occhio sopra {spot_name(eyes[at, [0, 2]])}")
        rise = margin + height_at(floor, build.rect, build.cell, eyes[:, 0], eyes[:, 2]) - eyes[:, 1]
        if high:
            inside += int((room < 0).sum())
            eased += int((rise > 0).sum())
        else:
            most = max(float(rise.max()), 0.0)
            away = view.distance * math.cos(math.radians(view.tilt))
            lift = max(lift, most)
            swing = max(swing, math.degrees(math.atan2(view.height + most, away)) - view.tilt)
    lines = []
    if count[True]:
        lines.append(f"viste alte, {count[True]} prove: {bad[True]} occhi troppo bassi, {inside} proprio "
                     f"dentro, margine peggiore {worst[True][1]} (almeno {margin:.1f}) {worst[True][2]}; "
                     f"{eased} le alza lo stesso la falda del pavimento dell'occhio")
    if count[False]:
        lines.append(f"viste basse, che il gioco alza, {count[False]} prove: {bad[False]} sopra qualcosa di "
                     f"troppo alto, al peggio {worst[False][1]} sul terreno guardato (al massimo "
                     f"{tallest:.1f}) {worst[False][2]}; la camera si alza al massimo di {lift:.2f}, e "
                     f"guarda lo stesso punto inclinata di {swing:.1f} gradi in piu'")
    return not any(bad.values()), lines, sum(count.values())


def _eye_as_played(build, recipe, stops, probes, floor):
    """La prova per la camera di oggi (check_eye): dove il gioco alza l'occhio sopra il pavimento
    dell'occhio, da lassu' guarda lo stesso punto con un'inclinazione che non passa quella della
    vista normale piu' ripida del contorno. Restituisce se passa e la riga da dire."""
    margin, steepest = recipe.EYE_MARGIN, CONTOUR_TILTS["tilt_max"]
    count, raised, bad, lift, worst = 0, 0, 0, 0.0, None
    for screen, view, turn, _, eyes in probes:
        rise = margin + height_at(floor, build.rect, build.cell, eyes[:, 0], eyes[:, 2]) - eyes[:, 1]
        count += len(rise)
        up = rise > 0
        if not up.any():
            continue
        away = view.distance * math.cos(math.radians(view.tilt))
        tilts = np.degrees(np.arctan2(view.height + np.maximum(rise, 0.0), away))
        raised += int(up.sum())
        bad += int((tilts[up] > steepest).sum())
        lift = max(lift, float(rise.max()))
        at = int(np.where(up, tilts, -np.inf).argmax())
        if worst is None or tilts[at] > worst[0]:
            worst = (float(tilts[at]),
                     f"da {spot_name(stops[at])}, girata {turn_name(turn)}, vista {view}, schermo "
                     f"{screen[0]}x{screen[1]}, con l'occhio sopra {spot_name(eyes[at, [0, 2]])}")
    least, most = (read_tres_numbers(ROOT / FREE_CAMERA, name)[0] for name in ("tilt_min", "tilt_max"))
    told = f"con la camera di oggi, vista normale fra {least:g} e {most:g} gradi, {count} prove: "
    if worst is None:
        return True, told + "il gioco non ne alza nessuna"
    return bad == 0, told + (
        f"{raised} le alza il gioco, al piu' di {lift:.2f}; da lassu' {bad} guardano troppo ripido, al peggio "
        f"{worst[0]:.1f} gradi (al massimo {steepest:g}, la vista normale piu' ripida del contorno) {worst[1]}")


def check_shake(build, recipe):
    """La scossa di un colpo non porta l'occhio nella roccia. Il gioco tiene l'occhio fermo
    EYE_MARGIN sopra il pavimento dell'occhio e lascia che il tremolio vada solo di lato
    (camera_rig.gd, _apply); il pavimento sale al piu' di EYE_FLOOR_FALL per unita', quindi quello
    che la scossa puo' togliere al margine e' falda per scossa. La scossa muove i due assi insieme
    (seno su uno, coseno a un'altra velocita' sull'altro): in diagonale vale radice di due."""
    shake, fall, margin = largest_shake(ROOT), recipe.EYE_FLOOR_FALL, recipe.EYE_MARGIN
    used = fall * shake * math.sqrt(2.0)
    return used < margin, (
        f"falda del pavimento dell'occhio {fall:g} (EYE_FLOOR_FALL) x scossa piu' forte {shake:g} per asse "
        f"(camera.tres, {shake * math.sqrt(2.0):.3f} in diagonale) = {used:.2f}, deve stare sotto il margine "
        f"{margin:g} (ground_margin, free_camera_wide.tres): sopra la roccia ne restano almeno {margin - used:.2f}")


def check_closed_world(build, recipe):
    """Da nessuna vista, su nessuno schermo, si vede dove finisce il terreno."""
    try:
        stops, probes, told = rim_views(build, recipe)
    except CannotLook as problem:
        return False, str(problem)
    floor = eye_floor(roof(build), build.cell, recipe.EYE_FLOOR_FALL)
    world = World(build.height, build.rect, build.cell)
    level = float(height_at(build.height, build.rect, build.cell, *stops.T).min())
    columns, rows = recipe.SCREEN_RAYS
    lost, open_views, raised, worst = 0, 0, 0, (0,)
    toward = dict.fromkeys(("nord", "est", "sud", "ovest"), 0)
    for screen, view, turn, _, eyes in probes:
        # Un occhio troppo vicino a terreno e rocce il gioco lo alza EYE_MARGIN sopra il
        # pavimento dell'occhio (camera_rig.gd, _apply). Il gioco da lassu' si inclina di piu',
        # per guardare lo stesso punto; qui no: con l'inclinazione della vista gli sguardi
        # restano piu' alti dei suoi, e il controllo e' piu' severo del vero.
        least = height_at(floor, build.rect, build.cell, eyes[:, 0], eyes[:, 2]) + recipe.EYE_MARGIN
        raised += int((eyes[:, 1] < least).sum())
        eyes[:, 1] = np.maximum(eyes[:, 1], least)
        rays = screen_rays(view, turn, screen[0] / screen[1], columns, rows).reshape(-1, 3)
        leaving = world.leaving(eyes, rays, level)
        if not leaving.any():
            continue
        for side, number in zip(toward, world.sides(eyes, rays, leaving)):
            toward[side] += number
        each = leaving.sum(axis=1)
        lost += int(each.sum())
        open_views += int((each > 0).sum())
        at = int(each.argmax())
        if each[at] > worst[0]:
            worst = (int(each[at]), stops[at], view, turn, screen)
    detail = (f"{len(probes) * len(stops)} prove ({told}), {columns}x{rows} raggi l'una, contro il solo "
              "terreno; ")
    if not lost:
        detail += "nessun raggio esce dalla mappa"
    else:
        most, stop, view, turn, (wide, tall) = worst
        detail += (f"{lost} raggi usciti in {open_views} prove (oltre il lato "
                   + ", ".join(f"{side} {number}" for side, number in toward.items())
                   + f"); la peggiore ne perde {most} su {columns * rows}: da {spot_name(stop)}, girata "
                   f"{turn_name(turn)}, vista {view}, schermo {wide}x{tall}")
    if raised:
        detail += f"; {raised} occhi erano troppo vicini a terreno e rocce e sono stati alzati, come fa il gioco"
    return not lost, detail
