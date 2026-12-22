"""La ricetta del canyon: ogni cosa al suo posto, con i suoi numeri.

E' il fondo di un canyon (docs/PIANO_MAPPE.md, sezione 5): un campo quasi tutto
aperto che sale e scende piano, tagliato in diagonale da un torrente con due
guadi. A nord, est e ovest sale la roccia; a sud, verso la camera, il terreno
scende, perche' una parete da quel lato coprirebbe il gioco.

Come si legge: x va da ovest (-) a est (+), z da nord (-, lontano dalla camera)
a sud (+, verso la camera); il centro del campo e' (0, 0). Le misure sono in
unita' di gioco (un mostro e' alto 1-1,5; il domatore fa 6 unita' al secondo).
Per spostare una cosa si cambiano le sue coordinate qui sotto e si rilancia
    python3 tools/map_bake.py canyon --check --preview <cartella>
"""

import math

import numpy as np

from map_core import (
    MapBuild, Obstacle, grid_points, inside_polygon, noise, polyline_closeness,
    polyline_distance, smooth_curve, smoothstep, soft_steps,
)

# ---------------------------------------------------------------------------
# Misure e limiti

FIELD = 140.0  # lato del campo dove si gioca, circa (il bordo e' irregolare)
APRON_NORTH = APRON_SIDE = 80.0  # terreno disegnato oltre il campo, a nord e ai lati
APRON_SOUTH = 40.0  # e a sud, dove la camera vede meno lontano
CELL = 0.5  # ogni quanto si scrive un'altezza
MAX_WALK_SLOPE = 10.0  # la salita piu' ripida su cui si cammina, in gradi
MAX_SCREEN_DROP = 2.0  # il dislivello piu' grande dentro una schermata
SCREEN_WINDOW = (28.0, 22.0)  # quanto e' grande quella schermata (larga, profonda)
MAX_FIELD_OBSTACLE = 2.5  # l'ostacolo piu' alto dentro il campo
MAX_DECOR = 0.4  # la decorazione piu' alta dentro il campo (non ferma nessuno)
FORD_WIDTH = 6.0  # quanto deve essere largo un guado, almeno
START_CLEARANCE = 8.0  # spazio libero attorno alla partenza
MIN_OPEN = 0.85  # quanta parte del campo deve restare libera
SEED = 20261222  # il caso, sempre lo stesso: la mappa non cambia mai

# ---------------------------------------------------------------------------
# Dove stanno le cose

START = (-8.0, 14.0)  # la partenza, sulla riva sud-ovest

GUADO_NORD = (-31.0, -27.0)
GUADO_SUD = (25.0, 27.0)

# Il torrente, da dove esce dalla parete a dove cade oltre l'orlo.
TORRENT = [
    (-2.0, -106.0),  # la sorgente, in fondo alla gola
    (-13.0, -92.0),
    (-9.0, -78.0),  # esce dalla parete nord
    (-14.0, -62.0),
    (-28.0, -49.0),  # ansa larga verso ovest
    (-35.0, -38.0),
    GUADO_NORD,
    (-19.0, -20.0),
    (-6.0, -17.0),  # passa sopra la partenza
    (7.0, -13.0),
    (16.0, -3.0),
    (18.5, 9.0),  # e le gira attorno a est
    (19.5, 19.0),
    GUADO_SUD,
    (35.0, 33.0),
    (41.0, 44.0),
    (38.0, 57.0),  # ultima ansa
    (40.0, 68.0),
    (43.0, 80.0),  # cade oltre l'orlo sud
    (48.0, 92.0),
]
TORRENT_RADIUS = 2.4  # meta' larghezza dell'acqua
TORRENT_DEPTH = 0.9  # quanto e' scavato il letto
FORD_DEPTH = 0.1  # e quanto ai guadi: un velo d'acqua
FORD_MARGIN = 0.6  # il varco vero e' un po' piu' largo di FORD_WIDTH
FORD_RAMP = 4.0  # in quanto spazio il letto risale verso il guado
# La sponda: lo scavo comincia questo tanto dentro il filo dell'acqua, cosi' la riva
# dove si cammina e' piana, e tocca il fondo a quest'altra distanza dal filo.
BANK_START = 0.3
BANK_END = 1.4
VALLEY_DEPTH = 0.55  # il terreno cala piano verso il torrente...
VALLEY_WIDTH = 13.0  # ...da questa distanza circa

# La parete bassa: un gradone sull'altra riva, a nord-est della partenza.
LOW_WALL = [(33.0, -11.0), (39.0, -14.5), (45.5, -15.5), (51.0, -13.5)]
LOW_WALL_RADIUS = 1.3
LOW_WALL_HEIGHT = 2.3

# I gruppi di massi: (nome, punti, meta' spessore, altezza).
BOULDERS = [
    ("la sentinella del guado nord", [(-46.0, -21.0), (-44.9, -20.2)], 1.2, 2.2),
    ("nord-est, sotto la parete", [(22.0, -46.0), (23.4, -46.5)], 1.2, 2.3),
    ("est, a valle della parete bassa", [(52.0, 14.0), (52.6, 15.2)], 1.2, 1.9),
    ("sud-ovest", [(-43.0, 27.0), (-42.0, 27.9)], 1.25, 2.1),
    ("sud, sulla strada del guado sud", [(4.0, 48.0), (5.2, 47.6)], 1.1, 1.7),
]

# Il bordo: il contorno del campo, in senso orario da nord-ovest.
BORDER = [
    (-57.0, -60.0), (-44.0, -70.0), (-30.0, -69.0),
    (-20.0, -67.0), (-9.0, -73.0),  # la gola del torrente
    (4.0, -67.0), (15.0, -58.0), (24.0, -57.0),  # il contrafforte che sporge a nord
    (33.0, -67.0), (46.0, -72.0), (58.0, -64.0),  # l'insenatura a nord-est
    (62.0, -50.0), (56.0, -37.0), (57.0, -28.0),  # lo sperone a est
    (68.0, -17.0), (74.0, -3.0), (72.0, 12.0), (66.0, 22.0),
    (70.0, 35.0), (66.0, 48.0),  # da qui in giu' il terreno scende
    (57.0, 57.0), (45.0, 68.0), (31.0, 67.0), (18.0, 72.0), (4.0, 70.0),
    (-7.0, 63.0), (-20.0, 65.0), (-33.0, 71.0), (-46.0, 66.0), (-55.0, 54.0),
    (-66.0, 45.0), (-70.0, 32.0),
    (-64.0, 20.0), (-68.0, 8.0), (-73.0, -5.0), (-67.0, -17.0),
    (-57.0, -26.0), (-57.0, -36.0),  # lo sperone a ovest
    (-66.0, -46.0),
]
BORDER_RADIUS = 1.5
BORDER_HEIGHT = 12.0  # ferma i proiettili a qualunque altezza volino

# ---------------------------------------------------------------------------
# Il fondo: dislivelli larghi e dolci

# Tutto il canyon cala verso sud-est, dove va l'acqua: di quanto, per unita'.
TILT = (-0.009, -0.018)

# Dossi (altezza positiva) e conche (negativa): (x, z, larghezza, altezza).
HILLS = [
    (-48.0, -54.0, 15.0, 0.75),  # rialzo sotto l'angolo nord-ovest
    (-52.0, 2.0, 15.0, 0.85),  # il dosso a ovest
    (-22.0, 42.0, 14.0, -0.65),  # la conca a sud-ovest
    (-56.0, 50.0, 13.0, 1.0),  # gobba nell'angolo sud-ovest
    (8.0, 58.0, 12.0, 0.85),  # dosso sull'orlo sud
    (10.0, -40.0, 14.0, -0.8),  # la conca a nord
    (46.0, -52.0, 15.0, 0.8),  # dosso a nord-est
    (46.0, -2.0, 13.0, -0.9),  # la conca sotto la parete bassa
    (56.0, 28.0, 14.0, 1.1),  # il dosso a est
]
RIPPLE = 0.35  # irregolarita' fra un dosso e l'altro, perche' non sembrino cupole
RIPPLE_WIDTH = 26.0
SWELL = 0.22  # onde piu' corte: dentro una schermata si vede salire e scendere
SWELL_WIDTH = 13.0

# ---------------------------------------------------------------------------
# Oltre il bordo: (distanza dal bordo, quota rispetto al fondo)

# La camera guarda in basso: di una parete si vedono i primi metri. Per questo
# il primo gradone e' basso e ha un ripiano: e' lui il bordo di roccia che si
# legge a schermo; la parete grande comincia dietro.
WALL_STEPS = [(0.8, 0.0), (3.2, 3.4), (5.5, 3.9), (9.0, 11.0), (11.5, 11.7), (16.0, 19.5),
              (21.0, 20.5), (30.0, 28.0), (38.0, 29.0), (60.0, 34.0)]
SIDE_WALL = 0.8  # le pareti ai lati sono un po' piu' basse di quella a nord
NORTH_WALL_FROM = (-25.0, -60.0)  # da questa z cominciano ad alzarsi, a questa sono piene
# Rientranze e contrafforti: i gradoni non corrono paralleli al bordo. Per ognuno, di
# quanto si spostano e ogni quanto; vicino al bordo niente, poi crescono fra le due distanze.
BUTTRESS, BUTTRESS_WIDTH = 4.8, 21.0  # quelli grandi
NOTCH, NOTCH_WIDTH = 1.5, 8.0  # le tacche piu' piccole
UNEVEN_FROM = (2.0, 14.0)
SOUTH_STEPS = [(0.8, 0.0), (4.0, -4.6), (6.5, -5.1), (10.0, -9.5), (13.0, -10.0), (20.0, -16.0),
               (40.0, -19.0)]
WALLS_END = 42.0  # a questa z le pareti laterali finiscono e comincia la discesa
WALLS_END_FLARE = 0.3  # allontanandosi dal campo la fine piega verso sud: il canyon si apre
WALLS_END_WIDTH = 7.0  # con uno stacco breve, da promontorio
WALLS_END_WOBBLE, WALLS_END_WOBBLE_WIDTH = 9.0, 30.0  # e una linea che serpeggia
GORGE = (5.0, 10.0)  # la gola del torrente: fondo piatto fin qui, parete piena da qui
MAX_GORGE_WIDTH = 24.0  # quanto puo' essere larga, al massimo, l'interruzione della parete nord

# Ogni quanto si spezzano le curve morbide (torrente e parete bassa, bordo).
CURVE_STEP = 2.5
BORDER_STEP = 3.0


def floor_height(x, z, torrent):
    """Il fondo del canyon, senza il letto del torrente."""
    # Vicino all'acqua dossi e conche si spengono: li' il terreno segue solo la
    # pendenza generale, cosi' il torrente scende sempre e non risale mai.
    away = 1.0 - polyline_closeness(x, z, torrent, VALLEY_WIDTH)
    rolling = RIPPLE * noise(x, z, RIPPLE_WIDTH, SEED) + SWELL * noise(x, z, SWELL_WIDTH, SEED + 4)
    for hill_x, hill_z, width, height in HILLS:
        rolling = rolling + height * np.exp(-((x - hill_x) ** 2 + (z - hill_z) ** 2)
                                            / (2 * width**2))
    return TILT[0] * x + TILT[1] * z + VALLEY_DEPTH * (away - 1.0) + away * rolling


def torrent_bed(x, z, to_torrent, ford_width):
    """Quanto scavare per il letto, che ai guadi risale quasi alle rive."""
    to_ford = np.minimum(*(np.hypot(x - fx, z - fz) for fx, fz in (GUADO_NORD, GUADO_SUD)))
    deep = smoothstep(ford_width / 2, ford_width / 2 + FORD_RAMP, to_ford)
    depth = FORD_DEPTH + (TORRENT_DEPTH - FORD_DEPTH) * deep
    return depth * smoothstep(TORRENT_RADIUS - BANK_START, TORRENT_RADIUS - BANK_END, to_torrent)


def rim_relief(x, z, to_torrent, border):
    """Pareti e discesa: zero dentro il bordo, crescono allontanandosi."""
    outside = np.where(inside_polygon(x, z, border), 0.0,
                       polyline_distance(x, z, border, closed=True))
    uneven = (BUTTRESS * noise(x, z, BUTTRESS_WIDTH, SEED + 1)
              + NOTCH * noise(x, z, NOTCH_WIDTH, SEED + 2))
    reach = np.maximum(outside + uneven * smoothstep(*UNEVEN_FROM, outside), 0.0)

    north = smoothstep(*NORTH_WALL_FROM, z)
    wall = soft_steps(WALL_STEPS, reach) * (SIDE_WALL + (1.0 - SIDE_WALL) * north)
    wall = wall * smoothstep(*GORGE, to_torrent)
    descent = soft_steps(SOUTH_STEPS, reach)
    end = (WALLS_END + WALLS_END_FLARE * np.maximum(np.abs(x) - FIELD / 2, 0.0)
           + WALLS_END_WOBBLE * noise(x, z, WALLS_END_WOBBLE_WIDTH, SEED + 3))
    southern = smoothstep(end - WALLS_END_WIDTH / 2, end + WALLS_END_WIDTH / 2, z)
    return wall * (1.0 - southern) + descent * southern


def build():
    """Il canyon, pronto da controllare e da scrivere."""
    half = FIELD / 2
    rect = (-half - APRON_SIDE, -half - APRON_NORTH,
            FIELD + 2 * APRON_SIDE, FIELD + APRON_NORTH + APRON_SOUTH)
    torrent = smooth_curve(TORRENT, CURVE_STEP)
    border = smooth_curve(BORDER, BORDER_STEP, closed=True)
    # Il guado e' un cerchio che interrompe l'acqua: sulle rive il varco e' piu'
    # stretto che in mezzo, e deve bastare anche li' (con FORD_MARGIN in piu').
    ford_width = round(2 * math.hypot((FORD_WIDTH + FORD_MARGIN) / 2, TORRENT_RADIUS), 2)

    x, z = grid_points(rect, CELL)
    to_torrent = polyline_distance(x, z, torrent)
    height = (floor_height(x, z, torrent)
              - torrent_bed(x, z, to_torrent, ford_width)
              + rim_relief(x, z, to_torrent, border))

    obstacles = [
        Obstacle("border", border, BORDER_RADIUS, BORDER_HEIGHT, closed=True, stops_shots=True),
        Obstacle("water", torrent, TORRENT_RADIUS, 0.0, closed=False, stops_shots=False),
        Obstacle("rock", smooth_curve(LOW_WALL, CURVE_STEP), LOW_WALL_RADIUS, LOW_WALL_HEIGHT,
                 closed=False, stops_shots=True),
    ]
    for _name, points, radius, tall in BOULDERS:
        obstacles.append(Obstacle("rock", points, radius, tall, closed=False, stops_shots=True))

    return MapBuild(name="canyon", rect=rect, cell=CELL, height=height.astype(np.float32),
                    obstacles=obstacles, start=START, fords=[GUADO_NORD, GUADO_SUD],
                    ford_width=ford_width)
