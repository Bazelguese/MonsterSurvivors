"""I controlli della camera che gira, per il forno delle mappe (tools/map_bake.py).

Si prova chi sta fermo contro il bordo, in ogni direzione e in ogni vista del gioco
(tools/map_view.py): l'occhio fuori dalla roccia, e nessuno sguardo che arriva dove finisce
il terreno. Ogni controllo restituisce (passa?, cosa dire).
"""

import math
from pathlib import Path

import numpy as np

from map_core import height_at, of_kind, rim_rocks, roof, spot_name, stop_line
from map_view import CameraChanged, World, eye, game_views, looked_at, screen_rays, turn_name

ROOT = Path(__file__).resolve().parent.parent


class CannotLook(Exception):
    """Alla ricetta manca qualcosa, e le prove non si possono fare."""


def rim_views(build, recipe):
    """Tutte le prove lungo il bordo. Restituisce i punti in cui ci si ferma, le prove una
    vista e una direzione alla volta, (schermo, vista, girata, quota del terreno guardato,
    occhi), e come si raccontano."""
    if not of_kind(build, "border"):
        raise CannotLook("manca il bordo")
    stops = stop_line(build, recipe.VIEW_STEP)
    if not len(stops):
        raise CannotLook("dentro il bordo non c'e' posto per nessuno")
    ground = lambda x, z: height_at(build.height, build.rect, build.cell, x, z)
    feet = ground(*stops.T)
    turns = np.arange(recipe.VIEW_DIRECTIONS) * 360 / recipe.VIEW_DIRECTIONS
    probes = []
    for screen in recipe.SCREENS:
        try:
            views = game_views(ROOT, screen[0] / screen[1])
        except CameraChanged as problem:
            raise CannotLook(str(problem)) from problem
        for view in views:
            for turn in turns:
                look = looked_at(stops, view, turn)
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
    """L'occhio della camera non entra nel terreno ne' nelle rocce del bordo. Le viste alte,
    quelle che passano sopra qualunque cosa ci sia nel campo (MAX_FIELD_OBSTACLE piu'
    EYE_MARGIN), ci devono riuscire da sole. Quelle piu' basse il gioco le alza sopra il
    tetto: li' il tetto sotto l'occhio non deve superare MAX_FIELD_OBSTACLE sul terreno
    guardato, cosi' al bordo la camera non si alza piu' che accanto a un masso."""
    try:
        stops, probes, told = rim_views(build, recipe)
    except CannotLook as problem:
        return False, str(problem)
    # Parete bassa e massi non contano: li' la camera la alza il gioco.
    rocks = rim_rocks(build)
    top = roof(build, rocks)
    roofs = {shake: shaken(top, build.cell, shake) for shake in {view.shake for _, view, *_ in probes}}
    margin, tallest = recipe.EYE_MARGIN, recipe.MAX_FIELD_OBSTACLE
    # Per ogni famiglia: prove, sbagliate, e la peggiore (di quanto, e dove).
    count, bad, worst = {True: 0, False: 0}, {True: 0, False: 0}, {True: None, False: None}
    inside, lift, swing = 0, 0.0, 0.0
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
        if high:
            inside += int((room < 0).sum())
        else:
            most = max(float((margin - room).max()), 0.0)
            away = view.distance * math.cos(math.radians(view.tilt))
            lift = max(lift, most)
            swing = max(swing, math.degrees(math.atan2(view.height + most, away)) - view.tilt)
    lines = []
    if count[True]:
        lines.append(f"viste alte, {count[True]} prove: {bad[True]} occhi troppo bassi, {inside} proprio "
                     f"dentro, margine peggiore {worst[True][1]} (almeno {margin:.1f}) {worst[True][2]}")
    if count[False]:
        lines.append(f"viste basse, che il gioco alza, {count[False]} prove: {bad[False]} sopra qualcosa di "
                     f"troppo alto, al peggio {worst[False][1]} sul terreno guardato (al massimo "
                     f"{tallest:.1f}) {worst[False][2]}; la camera si alza al massimo di {lift:.2f}, e chi "
                     f"si inquadra scende di {swing:.1f} gradi")
    missing = "" if rocks else "manca la roccia al bordo, si e' guardato solo il terreno; "
    return not any(bad.values()) and bool(rocks), (
        f"{missing}{sum(count.values())} prove ({told}), contro terreno e {len(rocks)} rocce del bordo "
        f"(non parete bassa e massi); " + "; ".join(lines))


def check_closed_world(build, recipe):
    """Da nessuna vista, su nessuno schermo, si vede dove finisce il terreno."""
    try:
        stops, probes, told = rim_views(build, recipe)
    except CannotLook as problem:
        return False, str(problem)
    top = roof(build, rim_rocks(build))
    world = World(build.height, build.rect, build.cell)
    level = float(height_at(build.height, build.rect, build.cell, *stops.T).min())
    columns, rows = recipe.SCREEN_RAYS
    lost, open_views, raised, worst = 0, 0, 0, (0,)
    toward = dict.fromkeys(("nord", "est", "sud", "ovest"), 0)
    for screen, view, turn, _, eyes in probes:
        # Un occhio troppo vicino a terreno e rocce il gioco lo alza: per ora solo sul terreno
        # (camera_rig.gd, _apply), sul tetto dal passo K3 (docs/PIANO_CANYON.md).
        least = height_at(top, build.rect, build.cell, eyes[:, 0], eyes[:, 2]) + recipe.EYE_MARGIN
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
        detail += f"; {raised} occhi erano troppo vicini a terreno e rocce e sono stati alzati, come fara' il gioco"
    return not lost, detail
