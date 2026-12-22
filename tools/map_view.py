"""La camera del gioco per il forno delle mappe (tools/map_bake.py).

Da dove guarda la camera, in tutte le viste che puo' prendere: i numeri si leggono dai
file del gioco (data/config/camera.tres e free_camera.tres) e le distanze estreme si
calcolano come fa lei (scripts/systems/camera_rig.gd). Qui ci sono le viste, l'occhio,
i raggi dello schermo e quali raggi escono dalla mappa senza toccare il terreno.

Le girate sono quelle di camera_rig.gd: 0 guarda a nord, 90 a ovest, 180 a sud.
"""

import math
from dataclasses import dataclass
from pathlib import Path

import numpy as np

from map_core import height_at, read_tres_numbers

CAMERA = "data/config/camera.tres"
FREE_CAMERA = "data/config/free_camera.tres"
RIG = "scripts/systems/camera_rig.gd"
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
    "CameraConfig.eye_offset_for(_tilt, _distance * (1.0 - _punch))",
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

    def __str__(self):
        return f"{self.name} ({self.tilt:.1f} gradi, {self.distance:.2f})"


def game_views(root: Path) -> list[View]:
    """Tutte le viste del gioco, agli estremi che possono raggiungere, e i passaggi."""
    rig = " ".join((root / RIG).read_text(encoding="utf-8").split())
    lost = [formula for formula in RIG_FORMULAS if formula not in rig]
    if lost:
        raise CameraChanged(f"{RIG} non fa piu' questo conto: \"{lost[0]}\"; "
                            "vanno riviste le viste di tools/map_view.py")
    camera = lambda name: read_tres_numbers(root / CAMERA, name)[0]
    free = lambda name: read_tres_numbers(root / FREE_CAMERA, name)[0]
    fov, normal, near = camera("fov_degrees"), camera("distance"), camera("focus_distance")
    aim, burst, windup = (camera(f"{name}_tilt_degrees") for name in ("aim", "burst", "windup"))
    # Il colpo di camera piu' forte (di quanto si accorcia la distanza, in parti).
    punch = max(camera("punch"), camera("finale_punch"))
    start = camera("windup_distance")
    view = lambda name, tilt, distance: View(name, tilt, distance, fov)

    low = view("normale", free("tilt_min"), normal)
    focus = view("focus", camera("focus_tilt_degrees"), near)
    far_burst = view("raffica", burst, camera("burst_max_distance"))
    far_windup = view("rincorsa", windup, start)
    views = [
        low, view("normale", free("tilt_max"), normal), focus,
        view("mira", aim, near), view("mira", aim, camera("aim_max_distance")),
        view("raffica", burst, near * (1.0 - punch)), far_burst,
        # La rincorsa: da dove comincia a dove arriva, finita la spinta e col colpo finale.
        far_windup, view("rincorsa", windup, start * (1.0 - camera("windup_push")) * (1.0 - punch)),
    ]
    # I passaggi: inclinazione e distanza cambiano insieme (camera_rig.gd, _process). Si
    # parte dall'inclinazione piu' bassa, che a parita' di distanza dal punto guardato
    # tiene l'occhio piu' in basso. Il ritorno dalla raffica copre le distanze oltre la
    # vista normale: li' e' la strada piu' bassa che l'occhio fa.
    for other in (far_windup, focus, far_burst):
        for step in range(1, PASSAGE_STEPS + 1):
            share = step / (PASSAGE_STEPS + 1)
            views.append(view(f"fra normale e {other.name}",
                              low.tilt + (other.tilt - low.tilt) * share,
                              low.distance + (other.distance - low.distance) * share))
    return views


def turn_name(turn_deg):
    """Una girata a parole: "90 (guarda a ovest)"."""
    return f"{turn_deg:.0f} (guarda a {COMPASS[round(turn_deg / 45) % 8]})"


def eye(look_at_xz, ground_y, view: View, turn_deg: float) -> np.ndarray:
    """Dove sta l'occhio, nel mondo (come camera_rig.gd, _apply). Con piu' punti guardati
    (due tabelle x e z, e le loro quote) una riga per ognuno."""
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
