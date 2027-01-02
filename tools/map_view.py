"""La camera del gioco per il forno delle mappe (tools/map_bake.py).

Da dove guarda la camera, in tutte le viste che puo' prendere: i numeri si leggono dai
file del gioco (data/config/camera.tres e free_camera_wide.tres) e le distanze estreme si
calcolano come fa lei (scripts/systems/camera_rig.gd). Qui ci sono le viste, l'occhio,
i raggi dello schermo e quali raggi escono dalla mappa senza toccare il terreno.

Le girate sono quelle di camera_rig.gd: 0 guarda a nord, 90 a ovest, 180 a sud.
"""

import math
import re
from dataclasses import dataclass, replace
from pathlib import Path

import numpy as np

from map_core import height_at, read_tres_numbers

CAMERA = "data/config/camera.tres"
FREE_CAMERA = "data/config/free_camera_wide.tres"
# Le inclinazioni della vista normale per cui e' stato disegnato il contorno approvato da
# Davide: quelle che il giocatore poteva prendere nel canyon fino al 2026-12-27. Da allora
# puo' scendere e salire di piu' (FREE_CAMERA), ma il contorno si fa ancora con queste: se
# seguissero il file, alla prossima sfornata le pareti si sposterebbero.
CONTOUR_TILTS = {"tilt_min": 35.0, "tilt_max": 50.0}
# E quanto poteva cadere lontano un colpo allora (la mossa piu' lunga, 16, da un mostro sul
# perimetro): dopo sono arrivate mosse che vanno dovunque (gittata 60, Hot Pursuit), e per quelle
# vale la prova della camera di oggi, che il gioco alza.
CONTOUR_SHOT = 25.0
RIG = "scripts/systems/camera_rig.gd"
ZONES = "data/config/zones_round.tres"
MOVES = "data/moves"
PASSAGE_STEPS = 5  # le inclinazioni e distanze di mezzo, in ogni passaggio
COMPASS = ("nord", "nord-ovest", "ovest", "sud-ovest", "sud", "sud-est", "est", "nord-est")

# I conti di camera_rig.gd da cui game_views ricava le distanze estreme. Se uno sparisce
# la camera non fa piu' quei conti: game_views si ferma e lo dice, invece di dare viste
# vecchie.
RIG_FORMULAS = (
    # _target: la vista normale, inclinata come vuole il giocatore, e il Focus
    "return [Vector2.ZERO, _look_tilt, config.distance]",
    "clampf(_look_tilt + pixels.y * free_config.tilt_per_pixel, free_config.tilt_min, free_config.tilt_max)",
    "config.focus_tilt_degrees, config.focus_distance]",
    # _target e _burst_target: mira e raffica si allontanano dalla distanza del Focus in su
    "config.aim_tilt_degrees, config.focus_distance, config.aim_max_distance)",
    "config.burst_tilt_degrees, config.focus_distance, config.burst_max_distance)",
    # _burst_target: la rincorsa si avvicina ancora, di windup_push
    "config.windup_distance * (1.0 - config.windup_push * push)",
    # on_technique_launched e _apply: il colpo di camera accorcia la distanza che c'e'
    "_punch = config.finale_punch if finale else config.punch",
    # (tutto, o accanto a una roccia una parte, che dopo il colpo puo' solo calare: qui si conta
    # sempre tutto, e le parti in mezzo sono le stesse di uno scatto intero che si spegne)
    "var punch: float = minf(_fitted_punch, _punch) if _stays_above_rocks() else _punch",
    "fits = minf(move_toward(_fitted_punch, minf(fits, _fitted_punch), delta * config.punch_recovery), _punch)",
    "CameraConfig.eye_offset_for(_tilt, _distance * (1.0 - punch))",
    # Dove guarda, rispetto a chi inquadra. _target: il Focus guarda un po' alla destra
    # dello schermo, secondo quanto e' larga
    "var width: float = 2.0 * config.focus_distance * tan(deg_to_rad(config.fov_degrees) * 0.5) * _aspect()",
    "* width * (0.5 - config.focus_subject_screen_x)",
    # _frame: mira e raffica tengono il bersaglio al centro del terreno che si vede
    "var look_z: float = (low.y + high.y) * 0.5 - (far.y + near.y) * 0.5",
    # _burst_target: la rincorsa guarda un po' dietro i piedi del mostro
    "CameraConfig.turn_ground(Vector2(0.0, -WINDUP_LIFT), _look_turn)",
    # on_technique_launched, on_enemies_knocked_down e _apply: la scossa
    "_shake = minf(_shake + count * config.shake_per_knockdown, config.shake_max)",
    "look += Vector3(sin(_shake_time * 61.0), 0.0, cos(_shake_time * 47.0)) * amount",
    # on_looked: il mouse vale solo nella vista normale, e li' sposta l'inclinazione subito,
    # anche a meta' di un ritorno, ma non oltre la vista a cui la camera torna: ne' sotto (il
    # mouse dopo la raffica, in game_views) ne' sopra
    "if _mode != Mode.CLASSIC or free_config == null:",
    "_tilt = clampf(_tilt + _look_tilt - before, minf(_tilt, _look_tilt), maxf(_tilt, _look_tilt))",
    # _process e on_technique_launched: dopo l'ultimo colpo la raffica resta ferma per
    # finale_hold_seconds, e intanto colpo di camera e scossa si spengono
    "_finale_left = config.finale_hold_seconds",
    "if _finale_left > 0.0:",
    "_punch = move_toward(_punch, 0.0, delta * config.punch_recovery)",
    "_shake_left = config.shake_seconds * (2.0 if finale else 1.0)",
    # _process: finita la raffica la camera torna alla vista normale, o va a quella del Focus se
    # intanto e' stato riaperto (il passaggio dalla raffica al Focus, in game_views)
    "if (_queue_size == 0 or _spotlight != -1) and _landing <= 0.0:",
    "_set_mode(Mode.CLASSIC if _spotlight == -1 else Mode.FOCUS)",
    # _process: punto guardato, inclinazione e distanza vanno verso la vista nuova tutti con
    # la stessa parte (share) a ogni fotogramma. Per questo un passaggio fra due viste e' una
    # linea dritta dall'una all'altra, e game_views lo guarda a tappe uguali
    "_offset = _offset.lerp(target_offset, share)",
    "_tilt = lerpf(_tilt, target_tilt, share)",
    "_distance = lerpf(_distance, target_distance, share)",
    # _target, _burst_target e _held: mira, raffica e rincorsa non guardano oltre la linea su cui
    # ci si ferma (View.kept, looked_at)
    "return [_held(framed[0] - _tamer), config.aim_tilt_degrees, framed[1]]",
    "var close_view: Array = [_held(subject - _tamer), config.windup_tilt_degrees, close_distance]",
    "var wide_view: Array = [_held(wide[0] - _tamer), config.burst_tilt_degrees, wide[1]]",
    "return [_held((close_view[0] as Vector2).lerp(wide_view[0], share)),",
    "var inside: Vector2 = map_shape.nearest_inside(at)",
    # _eye_at, _least_rise, _follow_rise e _apply: l'occhio sta sempre sopra il pavimento dell'occhio
    # piu' ground_margin (scossa esclusa: quella usa una parte del margine, controllo "scossa"),
    # la salita va con dolcezza ma non e' mai meno di cosi', e da lassu' guarda lo stesso punto
    # (i controlli "occhio fuori" e "mondo chiuso")
    "return maxf(map_shape.eye_floor_at(Vector2(eye.x, eye.z)) + free_config.ground_margin - eye.y, 0.0)",
    "return Vector3(at.x, _lift, at.y) + Basis(Vector3.UP, deg_to_rad(turn)) * CameraConfig.eye_offset_for(tilt, distance)",
    "_follow_rise(_eye_at(target_offset, target_tilt, target_turn, target_distance)",
    "_rise = lerpf(_rise, wanted, share)",
    "_rise = maxf(_rise, _least_rise(_eye_at(_offset, _tilt, _turn, _distance * (1.0 - punch))))",
    "global_position.y += _rise",
    "_eye_tilt = rad_to_deg(atan2(above.y, Vector2(above.x, above.z).length()))",
    "rotation_degrees = Vector3(-_eye_tilt, _turn, 0.0)",
)


class CameraChanged(Exception):
    """La camera del gioco non e' piu' quella che il forno conosce."""


@dataclass
class View:
    """Una vista della camera."""

    name: str
    tilt: float  # gradi sotto l'orizzonte
    distance: float  # dal punto guardato all'occhio
    fov: float  # apertura verticale, gradi
    # Il punto guardato non sta proprio su chi si inquadra: di quanto e' spostato verso la
    # destra dello schermo e verso la camera, e di quanto lo scuote al piu' ogni colpo,
    # lungo ognuno dei due assi del mondo.
    aside: float = 0.0
    back: float = 0.0
    shake: float = 0.0
    # Mira, raffica e rincorsa: quel punto non passa la linea su cui ci si ferma. In un
    # passaggio e' la parte di strada gia' fatta verso di loro; 0 = lo sguardo e' libero.
    kept: float = 0.0

    @property
    def height(self):
        """Quanto sta l'occhio sopra il terreno guardato, prima che il gioco lo alzi sopra il
        pavimento dell'occhio (camera_rig.gd, _apply)."""
        return self.distance * math.sin(math.radians(self.tilt))

    def __str__(self):
        return f"{self.name} ({self.tilt:.1f} gradi, {self.distance:.2f})"


def framing_back(tilt, distance, fov, bands):
    """Di quanto mira e raffica guardano piu' vicino alla camera del loro bersaglio, perche'
    stia al centro del terreno fra le bande nere (camera_rig.gd, _frame, col conto di
    CameraConfig.ground_point_for)."""
    tilt, half = math.radians(tilt), math.tan(math.radians(fov) / 2)
    seen = []
    for down in (bands[0], 1.0 - bands[1]):
        up = (1.0 - 2.0 * down) * half
        reach = distance * math.sin(tilt) / (math.sin(tilt) - up * math.cos(tilt))
        seen.append(distance * math.cos(tilt) - (math.cos(tilt) + up * math.sin(tilt)) * reach)
    return -sum(seen) / 2


def game_views(root: Path, aspect: float = 16 / 9, steps: int = PASSAGE_STEPS, tilts=None) -> list[View]:
    """Tutte le viste del gioco su uno schermo largo `aspect` volte la sua altezza, agli
    estremi che possono raggiungere, e i passaggi, ognuno in `steps` tappe. Con `tilts`
    (come CONTOUR_TILTS) la vista normale ha quei limiti invece di quelli del gioco."""
    # Il mouse dopo la raffica, il Focus o la mira. Finita la raffica (o chiuso il Focus) la
    # camera torna alla vista normale, e intanto il mouse vale di nuovo: on_looked sposta
    # l'inclinazione subito. Chi alza lo sguardo di colpo fino in fondo si trova con
    # l'inclinazione normale piu' bassa mentre la distanza e' ancora quella di prima; piu' giu'
    # il gioco non lo lascia andare.
    lowest = tilts["tilt_min"] if tilts else read_tres_numbers(root / FREE_CAMERA, "tilt_min")[0]
    views = _views(root, aspect, steps, "mouse dopo la raffica", lowest, tilts)
    for after in [view for view in views if view.name in ("focus", "mira")]:
        swiped = replace(after, name=f"mouse dopo {after.name}", tilt=lowest)
        views += [swiped, *_passage(views[0], swiped, steps)]
    # Il Focus riaperto subito dopo la raffica: dall'ultimo colpo la camera va dritta sul mostro
    # scelto. Nel Focus lo sguardo e' libero, quindi lungo la strada si conta libero.
    # Altri tre passaggi possibili non hanno viste loro. Dalla vista normale alla mira la camera si
    # fa piu' inclinata e piu' vicina: provato col mostro a 9 dal domatore, partendo da 35 gradi
    # l'occhio resta almeno 4,5 sopra la roccia, contro 1,5 di margine; partendo da 20 il gioco lo
    # alza, al piu' di 1,76, e non guarda piu' ripido di 28 gradi. Dalla raffica alla mira (46 gradi):
    # alle stesse distanze sta sempre piu' in alto e piu' inclinata del mouse dopo la raffica e
    # dopo la mira, che si guardano gia'. Dalla rincorsa al Focus non si va: se la mossa si perde
    # prima di partire il Focus si riapre dopo focus_reopen_delay (0,9 s), quando la sosta della
    # raffica (burst_hold_seconds, 0,55 s) e' finita e la camera e' gia' verso la vista normale.
    far = max((view for view in views if view.name == "raffica"), key=lambda view: view.distance)
    focus = next(view for view in views if view.name == "focus")
    views += _passage(replace(far, kept=0.0), focus, steps)
    # Il ritorno da un colpo caduto lontano dal domatore. Qui sopra chi si inquadra e il domatore
    # sono nello stesso punto; nel gioco fra il colpo e lui ci puo' essere shot_reach, e la camera
    # torna dritta dall'uno all'altro (kept: solo il colpo sta dentro la linea su cui ci si
    # ferma), tagliando le rientranze del bordo. Il colpo sta di sbieco rispetto allo sguardo,
    # nei quattro versi: e' dove l'occhio arriva piu' vicino alla roccia, e con le girate si
    # fanno tutte le direzioni. Come sopra, senza e con il mouse alzato di colpo.
    swiped = next(view for view in views if view.name == "mouse dopo la raffica")
    reach, move = (CONTOUR_SHOT, f"gittata {CONTOUR_SHOT:g}") if tilts else shot_reach(root)
    slant = reach * math.sqrt(0.5)
    for shot in (far, swiped):
        for right, near in ((1, 1), (1, -1), (-1, 1), (-1, -1)):
            views += _passage(views[0], replace(shot, name=f"{shot.name} lontana con {move}", aside=shot.aside + slant * right,
                                                back=shot.back + slant * near), steps)
    return views


def largest_shake(root: Path) -> float:
    """La scossa piu' forte (unita'), lungo ognuno dei due assi del mondo."""
    return max(read_tres_numbers(root / CAMERA, name)[0] for name in ("shake", "finale_shake", "shake_max"))


def shot_reach(root: Path) -> tuple[float, str]:
    """Quanto puo' stare lontano dal domatore il centro di un colpo, al piu': la gittata piu'
    lunga fra tutte le mosse (`attack_range` in data/moves), da un mostro che sta sul perimetro
    della squadra (`perimeter_radius` in data/config/zones_round.tres). Per le linee e' piu' del
    vero, perche' la camera ne guarda la meta'. Dice anche di quale mossa e' e la sua gittata: finisce
    nel nome delle viste, cosi' se una mossa nuova fa fallire un controllo si legge quale.
    Le carte del level-up che allungano la gittata non sono contate. Misurato: con la carta "Gittata"
    presa tre volte si arriva a 31,4, e nelle viste di sbieco qui sopra il margine peggiore scende a
    1,30 contro 1,5, con nessun occhio dentro la roccia e nessuno sguardo che esce dalla mappa; e nel
    gioco li' la camera si alza da sola."""
    moves = [path for path in sorted((root / MOVES).rglob("*.tres"))
             if "\nattack_range = " in path.read_text(encoding="utf-8")]
    longest, move = max((read_tres_numbers(path, "attack_range")[0], path.stem) for path in moves)
    return longest + read_tres_numbers(root / ZONES, "perimeter_radius")[0], f"{move}, gittata {longest:g}"


def contour_views(root: Path, aspect: float, steps: int) -> list[View]:
    """Le viste che danno forma al contorno (map_rim.py, ceiling_views): quelle del gioco, ma
    col vecchio "scatto dopo la raffica" al posto del mouse di oggi. Fino al 2026-12-24 un
    colpo di mouse sul ritorno toglieva all'inclinazione della raffica tutta la corsa del
    mouse, e la portava piu' in basso di ogni vista normale. Il gioco non lo fa piu' e i
    controlli non lo guardano, ma qui resta apposta: Davide ha approvato il contorno fatto con
    queste viste, e senza lo scatto alla prossima sfornata le grandi pareti verrebbero piu'
    vicine di circa 3 unita'."""
    burst = read_tres_numbers(root / CAMERA, "burst_tilt_degrees")[0]
    swing = CONTOUR_TILTS["tilt_max"] - CONTOUR_TILTS["tilt_min"]
    views = _views(root, aspect, steps, "scatto dopo la raffica", burst - swing, CONTOUR_TILTS)
    # E il punto guardato libero di passare il bordo, com'era allora.
    return [replace(view, kept=0.0) for view in views]


def _views(root, aspect, steps, swipe, swipe_tilt, tilts=None):
    """Le viste e i passaggi. `swipe` e `swipe_tilt` sono nome e inclinazione della vista di chi
    alza lo sguardo di colpo mentre la camera torna dalla raffica. `tilts`: i limiti della
    vista normale, se non sono quelli del gioco."""
    rig_text = (root / RIG).read_text(encoding="utf-8")
    rig = " ".join(rig_text.split())
    lost = [formula for formula in RIG_FORMULAS if formula not in rig]
    lift = re.search(r"^const WINDUP_LIFT: float = ([\d.]+)$", rig_text, re.M)
    if lost or not lift:
        raise CameraChanged(f"{RIG} non fa piu' questo conto: \"{(lost or ['WINDUP_LIFT'])[0]}\"; "
                            "vanno riviste le viste di tools/map_view.py")
    camera = lambda name: read_tres_numbers(root / CAMERA, name)[0]
    free = lambda name: tilts[name] if tilts else read_tres_numbers(root / FREE_CAMERA, name)[0]
    fov, normal, near = camera("fov_degrees"), camera("distance"), camera("focus_distance")
    bands = camera("band_screen_top"), camera("band_screen_bottom")
    # Il colpo di camera piu' forte (di quanto si accorcia la distanza, in parti) e la
    # scossa piu' forte.
    punch = max(camera("punch"), camera("finale_punch"))
    shake = largest_shake(root)

    def framed(name, tilt, distance, shake=0.0, closer=0.0):
        """Mira o raffica; il colpo di camera (`closer`) avvicina senza spostare lo sguardo."""
        return View(name, tilt, distance * (1.0 - closer), fov,
                    back=framing_back(tilt, distance, fov, bands), shake=shake, kept=1.0)

    def windup(distance):
        return View("rincorsa", camera("windup_tilt_degrees"), distance, fov,
                    back=-float(lift.group(1)), shake=shake, kept=1.0)

    low = View("normale", free("tilt_min"), normal, fov)
    width = 2.0 * near * math.tan(math.radians(fov) / 2) * aspect
    focus = View("focus", camera("focus_tilt_degrees"), near, fov,
                 aside=width * (0.5 - camera("focus_subject_screen_x")))
    aim, burst = camera("aim_tilt_degrees"), camera("burst_tilt_degrees")
    far_burst = framed("raffica", burst, camera("burst_max_distance"), shake)
    start = camera("windup_distance")
    far_windup = windup(start)
    views = [
        low, View("normale", free("tilt_max"), normal, fov), focus,
        framed("mira", aim, near), framed("mira", aim, camera("aim_max_distance")),
        framed("raffica", burst, near, shake, punch), far_burst,
        # La rincorsa: da dove comincia a dove arriva, finita la spinta e col colpo finale.
        far_windup, windup(start * (1.0 - camera("windup_push")) * (1.0 - punch)),
    ]
    # Chi muove il mouse di colpo mentre la camera torna dalla raffica: di li' torna alla vista
    # piu' bassa come in ogni passaggio. Quel che resta del colpo di camera e della scossa
    # dell'ultimo colpo, dopo la sosta sul finale, conta ancora (oggi niente: la sosta e' piu'
    # lunga).
    held = camera("finale_hold_seconds")
    left = max(camera("finale_punch") - camera("punch_recovery") * held, 0.0)
    flick = framed(swipe, swipe_tilt, camera("burst_max_distance"),
                   shake if 2.0 * camera("shake_seconds") > held else 0.0, left)
    flick.back = far_burst.back  # il punto guardato e' ancora quello della raffica
    views.append(flick)
    # I passaggi: inclinazione, distanza e punto guardato cambiano insieme (camera_rig.gd,
    # _process). Si parte dall'inclinazione piu' bassa, che a parita' di distanza dal punto
    # guardato tiene l'occhio piu' in basso. Il ritorno dalla raffica copre le distanze
    # oltre la vista normale: li' e' la strada piu' bassa che l'occhio fa. La scossa resta
    # intera: cosi' valgono anche per il viaggio dalla rincorsa alla raffica, piu' alto.
    for other in (far_windup, focus, far_burst, flick):
        views += _passage(low, other, steps)
    return views


def _passage(low, other, steps):
    """Il passaggio dalla vista `low` (di solito la normale) a un'altra, in `steps` tappe."""
    views = []
    for step in range(1, steps + 1):
        between = lambda one, two: one + (two - one) * step / (steps + 1)
        views.append(View(f"fra {low.name} e {other.name}", between(low.tilt, other.tilt),
                          between(low.distance, other.distance), low.fov, between(low.aside, other.aside),
                          between(low.back, other.back), max(low.shake, other.shake),
                          between(low.kept, other.kept)))
    return views


def looked_at(subjects, view: View, turn_deg: float, inside=None) -> np.ndarray:
    """Il punto guardato, quando si inquadra chi sta in ognuno dei punti [n, 2] (x, z).
    `inside` porta sulla linea su cui ci si ferma i punti che la passano, come fa il gioco
    (_held, in camera_rig.gd); senza, lo sguardo e' libero."""
    turn = math.radians(turn_deg)
    right, toward = np.array((math.cos(turn), -math.sin(turn))), np.array((math.sin(turn), math.cos(turn)))
    away = right * view.aside + toward * view.back
    if inside is None or not view.kept:
        return subjects + away
    # In un passaggio si va dritti verso il punto dove la vista si fermera'.
    return subjects + (inside(subjects + away / view.kept) - subjects) * view.kept


def turn_name(turn_deg):
    """Una girata a parole: "90 (guarda a ovest)"."""
    return f"{turn_deg:.0f} (guarda a {COMPASS[round(turn_deg / 45) % 8]})"


def eye(look_at_xz, ground_y, view: View, turn_deg: float) -> np.ndarray:
    """Dove sta l'occhio, nel mondo, se niente lo alza (come camera_rig.gd, _eye_at). Con piu'
    punti guardati (due tabelle x e z, e le loro quote) una riga per ognuno."""
    tilt, turn = math.radians(view.tilt), math.radians(turn_deg)
    x, z = look_at_xz
    back = view.distance * math.cos(tilt)
    return np.stack(np.broadcast_arrays(x + math.sin(turn) * back,
                                        ground_y + view.distance * math.sin(tilt),
                                        z + math.cos(turn) * back), axis=-1)


def screen_rays(view: View, turn_deg: float, aspect: float, columns: int, rows: int) -> np.ndarray:
    """Verso dove guardano i punti dello schermo, angoli compresi: [righe, colonne, 3],
    dall'alto a sinistra (come CameraConfig.ground_point_for)."""
    tilt, turn = math.radians(view.tilt), math.radians(turn_deg)
    half = math.tan(math.radians(view.fov) / 2)
    side, up = np.meshgrid(np.linspace(-1, 1, columns) * half * aspect,
                           np.linspace(1, -1, rows) * half)
    # Come se guardasse a nord, poi si gira.
    x, y = side, up * math.cos(tilt) - math.sin(tilt)
    z = -math.cos(tilt) - up * math.sin(tilt)
    rays = np.stack((x * math.cos(turn) + z * math.sin(turn), y,
                     z * math.cos(turn) - x * math.sin(turn)), axis=-1)
    return rays / np.linalg.norm(rays, axis=-1, keepdims=True)


def eye_reach(views, cell):
    """Fin dove arriva l'occhio di ogni vista, contando da chi viene inquadrato, e fin dove un
    punto del terreno conta ancora per lei: [(distanza, vista)], dalla piu' vicina. Oltre
    all'occhio contano la scossa e le celle fra cui il controllo "occhio fuori" media."""
    reaches = []
    for view in views:
        away = math.hypot(view.aside, view.back + view.distance * math.cos(math.radians(view.tilt)))
        loose = (math.ceil(view.shake / cell) + 1) * cell * math.sqrt(2.0)
        reaches.append((away + loose, view))
    return sorted(reaches, key=lambda reach: reach[0])


def eye_ceiling(ground, rect, cell, standing, views, margin, tallest):
    """Fin dove possono arrivare in alto terreno e rocce, in ogni punto delle altezze, perche'
    l'occhio della camera ne resti fuori: e' la regola del controllo "occhio fuori"
    (tools/map_view_checks.py) letta al contrario. `ground` e' il terreno senza niente
    attorno al campo, `standing` dice in quali punti puo' stare chi viene inquadrato, `views`
    sono le viste. Una vista alta vuole l'occhio `margin` sopra il tetto; una piu' bassa di
    `tallest` + `margin` la alza il gioco, e li' il tetto non supera `tallest` sul terreno
    guardato. Restituisce quote del mondo; infinito dove nessun occhio arriva."""
    rows, cols = ground.shape
    diagonal = math.sqrt(2.0)
    # Il terreno guardato: il piu' basso attorno a chi si inquadra, fin dove arriva lo sguardo.
    look = max(math.hypot(view.aside, view.back) for view in views) + cell * diagonal
    base = _least_around(ground, look / cell)
    # Il limite di ogni vista, e fin dove vale.
    limits = [(reach, view.height - margin if view.height >= tallest + margin else tallest)
              for reach, view in eye_reach(views, cell)]
    far = limits[-1][0]
    # A ogni distanza vale il limite piu' basso fra le viste che arrivano almeno li'.
    reaches = np.array([reach for reach, _ in limits])
    lowest = np.minimum.accumulate(np.array([limit for _, limit in limits])[::-1])[::-1]
    reach = math.ceil(far / cell)
    held = np.full((rows + 2 * reach, cols + 2 * reach), np.inf, dtype=np.float32)
    held[reach:-reach, reach:-reach] = np.where(standing, base, np.inf)
    # Servono solo i punti a portata d'occhio.
    near = standing
    for axis in (0, 1):
        pad = [(reach, reach) if a == axis else (0, 0) for a in (0, 1)]
        near = np.lib.stride_tricks.sliding_window_view(
            np.pad(near, pad), 2 * reach + 1, axis=axis).any(axis=-1)
    row, column = np.nonzero(near)
    spot = (row + reach) * held.shape[1] + column + reach
    flat = held.ravel()
    least = np.full(len(spot), np.inf, dtype=np.float32)
    for down in range(-reach, reach + 1):
        for across in range(-reach, reach + 1):
            away = math.hypot(down, across) * cell
            if away <= far:
                limit = lowest[min(int(np.searchsorted(reaches, away)), len(lowest) - 1)]
                np.minimum(least, flat[spot + down * held.shape[1] + across] + np.float32(limit), out=least)
    ceiling = np.full(ground.shape, np.inf, dtype=np.float32)
    ceiling[row, column] = least
    return ceiling


def _least_around(table, reach):
    """Di ogni punto, il valore piu' basso entro `reach` celle."""
    span = math.ceil(reach)
    around = np.pad(table.astype(np.float32), span, mode="edge")
    least = np.full(table.shape, np.inf, dtype=np.float32)
    for down in range(-span, span + 1):
        for across in range(-span, span + 1):
            if math.hypot(down, across) <= reach:
                np.minimum(least, around[span + down:span + down + table.shape[0],
                                         span + across:span + across + table.shape[1]], out=least)
    return least


class World:
    """Il terreno di una mappa, visto da chi segue un raggio fino alla fine del mondo."""

    STRIDE = 8.0  # un raggio avanza di tanto (unita')
    FINE = 16  # e dove passa vicino al terreno si guarda in tanti punti per passo

    def __init__(self, height, rect, cell):
        self.height, self.rect, self.cell = height.astype(np.float32), rect, cell
        corners = [self.height[:-1, :-1], self.height[1:, :-1], self.height[:-1, 1:],
                   self.height[1:, 1:]]
        # Di ogni cella la quota piu' bassa: chi sta sotto quella sta sotto il terreno.
        self.low = np.minimum.reduce(corners)
        # E la piu' alta entro mezzo passo (e un po'): chi sta sopra non tocca niente.
        reach = math.ceil(self.STRIDE / 2 / cell) + 1
        high = np.maximum.reduce(corners)
        for axis in (0, 1):
            pad = [(reach, reach) if a == axis else (0, 0) for a in (0, 1)]
            high = np.lib.stride_tricks.sliding_window_view(
                np.pad(high, pad, mode="edge"), 2 * reach + 1, axis=axis).max(axis=-1)
        self.high = high
        self.lowest = float(self.height.min())

    def _pick(self, table, x, z):
        """Il valore della cella in cui cade ogni punto."""
        column = np.clip(((x - self.rect[0]) / self.cell).astype(np.int32), 0, table.shape[1] - 1)
        row = np.clip(((z - self.rect[1]) / self.cell).astype(np.int32), 0, table.shape[0] - 1)
        return table.take(row * table.shape[1] + column)

    def _edges(self, eyes, way_x, way_z):
        """Quanta strada (in pianta) c'e' da ogni occhio alla fine del mondo, lungo ogni
        raggio: verso est o ovest, e verso nord o sud."""
        x0, z0, width, depth = self.rect
        return (np.where(way_x > 0, x0 + width - eyes[:, :1], x0 - eyes[:, :1])
                / np.where(way_x == 0, np.float32(-1e-9), way_x),
                np.where(way_z > 0, z0 + depth - eyes[:, 2:], z0 - eyes[:, 2:])
                / np.where(way_z == 0, np.float32(-1e-9), way_z))

    def sides(self, eyes, rays, leaving):
        """Quanti raggi usciti (`leaving`) passano da ogni lato: nord, est, sud, ovest."""
        flat = np.hypot(rays[:, 0], rays[:, 2])
        across, along = self._edges(eyes, rays[:, 0] / flat, rays[:, 2] / flat)
        beside = across < along
        east, south = rays[:, 0] > 0, rays[:, 2] > 0
        return [int((leaving & part).sum()) for part in
                (~beside & ~south, beside & east, ~beside & south, beside & ~east)]

    def leaving(self, eyes, rays, level):
        """Quali raggi escono dal rettangolo senza aver toccato il terreno: [occhi, raggi],
        vero o falso. Gli occhi [n, 3] stanno sopra il terreno, i raggi [m, 3] guardano in
        basso. `level` e' una quota sotto cui quasi ovunque c'e' gia' terreno: con quella
        la maggior parte dei raggi si chiude subito."""
        eyes, rays = eyes.astype(np.float32), rays.astype(np.float32)
        flat = np.hypot(rays[:, 0], rays[:, 2])
        way_x, way_z, fall = rays[:, 0] / flat, rays[:, 2] / flat, rays[:, 1] / flat
        width, depth = self.rect[2:]
        edge = np.minimum(*self._edges(eyes, way_x, way_z))
        # Chi alla fine del mondo sarebbe sotto il punto piu' basso, il terreno l'ha toccato.
        open_ray = eyes[:, 1:2] + fall * edge > self.lowest
        falling = np.where(fall < 0, fall, np.float32(-1e-9))
        at = np.where(fall < 0, (level - eyes[:, 1:2]) / falling, np.inf)
        reached = (at > 0) & (at < edge)
        at = np.where(reached, at, 0)
        under = self._pick(self.low, eyes[:, :1] + way_x * at, eyes[:, 2:] + way_z * at)
        open_ray &= ~(reached & (under >= level))

        who, ray = np.nonzero(open_ray)
        x, y, z = eyes[who].T
        far, dx, dz, dy = edge[who, ray], way_x[ray], way_z[ray], fall[ray]
        alive = np.arange(len(who))
        # Prima solo i passi lunghi: chi dopo un passo sta sotto terra ha gia' toccato.
        for step in range(1, math.ceil(math.hypot(width, depth) / self.STRIDE) + 1):
            if not len(alive):
                break
            going = np.minimum(step * self.STRIDE, far[alive])
            above = (y[alive] + dy[alive] * going
                     > self._pick(self.low, x[alive] + dx[alive] * going, z[alive] + dz[alive] * going))
            open_ray[who[alive[~above]], ray[alive[~above]]] = False
            alive = alive[above & (going < far[alive])]
        # Poi, per chi resta, passo per passo: dove passa vicino al terreno si guarda fitto.
        alive = np.nonzero(open_ray[who, ray])[0]
        for step in range(math.ceil(math.hypot(width, depth) / self.STRIDE) + 1):
            alive = alive[step * self.STRIDE < far[alive]]
            if not len(alive):
                break
            start = np.float32(step * self.STRIDE)
            end = np.minimum(start + self.STRIDE, far[alive])
            middle = (start + end) / 2
            near = alive[y[alive] + dy[alive] * np.where(dy[alive] < 0, end, start)
                         <= self._pick(self.high, x[alive] + dx[alive] * middle,
                                       z[alive] + dz[alive] * middle)]
            along = start + (np.minimum(start + self.STRIDE, far[near]) - start)[:, None] * (
                np.arange(1, self.FINE + 1, dtype=np.float32) / self.FINE)
            ground = height_at(self.height, self.rect, self.cell, x[near, None] + dx[near, None] * along,
                               z[near, None] + dz[near, None] * along)
            touched = near[(y[near, None] + dy[near, None] * along <= ground).any(axis=1)]
            open_ray[who[touched], ray[touched]] = False
            alive = alive[open_ray[who[alive], ray[alive]]]
        return open_ray
