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
from pathlib import Path

import numpy as np

from map_core import (
    MapBuild, Obstacle, bake_light, blur, cut_plane, grid_points, height_at,
    inside_polygon, noise, polyline_closeness, polyline_distance, polyline_length,
    read_tres_numbers,
    shade_rocks, shape_vertices, smooth_curve, smoothstep, soft_steps, walk_polyline,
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
# Le rocce: la pietra che si vede dove non si passa

# Sei forme, spaccate come la roccia del canyon: blocchi a facce piatte, gradone sopra
# gradone, con la cima quasi piana e un taglio obliquo verso il sole (da sinistra e
# da dietro) che prende luce. Le misure sono in unita', a scala 1; x e' il lato lungo.
# Gli angoli: 0 = est, 90 = sud (verso la camera), 180 = ovest, 270 = nord.
# Ogni blocco: "at" dove sta il centro; "top" la quota della cima; "sides" i fianchi
# (verso dove guarda, quanto dista dal centro a terra); "tilt" verso dove scende la
# cima e di quanti gradi; "cuts" gli spigoli smussati (verso dove guarda il taglio,
# quanto e' girato dalla verticale, quanto se ne mangia); "rim" quanto e' larga la riga
# di luce sul filo della cima (1 = tutta).
SUN = 212  # il taglio verso il sole che dalla camera si vede ancora: ovest-nord-ovest
ROCK_SHAPES = [
    ("muro", [
        # il gradone in basso, spezzato in due
        {"at": (-0.55, 0.02), "top": 0.92, "tilt": (100, 5), "cuts": [(60, 58, 0.12)], "rim": 0.6,
         "sides": [(84, 1.12), (30, 1.2), (350, 1.3), (270, 1.05), (184, 1.2), (128, 1.42)]},
        {"at": (0.85, -0.05), "top": 0.68, "tilt": (70, 6), "cuts": [], "rim": 0.5,
         "sides": [(97, 1.02), (46, 1.2), (4, 0.98), (276, 0.95), (182, 1.1)]},
        # la cresta: due blocchi di altezza diversa, e una spalla davanti
        {"at": (-0.45, -0.2), "top": 2.2, "tilt": (255, 4), "cuts": [(SUN, 40, 0.36), (48, 56, 0.1)],
         "rim": 1.0,
         "sides": [(101, 0.82), (58, 1.0), (352, 1.02), (274, 0.66), (186, 1.2), (134, 1.12)]},
        {"at": (0.78, -0.26), "top": 1.92, "tilt": (20, 7), "cuts": [(80, 52, 0.12)], "rim": 0.9,
         "sides": [(86, 0.8), (36, 0.92), (355, 0.86), (300, 0.8), (262, 0.58), (180, 0.9)]},
        {"at": (0.2, 0.36), "top": 1.42, "tilt": (115, 9), "cuts": [], "rim": 0.6,
         "sides": [(94, 0.42), (30, 0.6), (330, 0.7), (210, 0.7), (152, 0.55)]},
    ]),
    ("muro spezzato", [
        {"at": (0.1, 0.05), "top": 0.62, "tilt": (100, 5), "cuts": [], "rim": 0.5,
         "sides": [(92, 1.06), (40, 1.5), (356, 1.62), (268, 0.95), (180, 1.6), (120, 1.3)]},
        {"at": (-0.78, -0.12), "top": 2.25, "tilt": (232, 6), "cuts": [(SUN, 40, 0.3), (100, 60, 0.1)],
         "rim": 1.0,
         "sides": [(76, 0.94), (18, 0.76), (320, 0.82), (266, 0.68), (180, 0.9), (138, 1.06)]},
        {"at": (0.0, -0.3), "top": 1.62, "tilt": (300, 6), "cuts": [], "rim": 0.8,
         "sides": [(104, 0.74), (45, 0.86), (0, 0.8), (272, 0.5), (190, 0.8)]},
        {"at": (0.88, 0.04), "top": 1.25, "tilt": (52, 9), "cuts": [(140, 54, 0.12)], "rim": 0.8,
         "sides": [(84, 0.9), (30, 0.92), (342, 0.88), (285, 0.78), (192, 0.82), (128, 0.98)]},
    ]),
    ("masso", [
        {"at": (-0.05, -0.12), "top": 2.1, "tilt": (246, 6), "cuts": [(SUN, 41, 0.44), (88, 57, 0.12)],
         "rim": 1.0,
         "sides": [(108, 0.9), (52, 0.98), (4, 0.9), (300, 0.92), (244, 0.9), (174, 1.0)]},
        {"at": (0.42, 0.18), "top": 1.38, "tilt": (38, 9), "cuts": [(110, 52, 0.12)], "rim": 0.8,
         "sides": [(82, 0.8), (26, 0.78), (330, 0.8), (262, 0.7), (180, 0.8), (132, 0.86)]},
        {"at": (-0.32, 0.34), "top": 0.74, "tilt": (128, 9), "cuts": [], "rim": 0.55,
         "sides": [(98, 0.72), (34, 0.98), (312, 0.8), (206, 0.86), (152, 0.88)]},
    ]),
    ("masso inclinato", [
        {"at": (0.0, 0.0), "top": 1.35, "tilt": (204, 19), "cuts": [(74, 56, 0.12)], "rim": 1.0,
         "sides": [(112, 0.84), (52, 0.98), (350, 0.96), (282, 0.84), (196, 1.12)]},
        {"at": (-0.42, 0.3), "top": 0.5, "tilt": (125, 10), "cuts": [], "rim": 0.5,
         "sides": [(98, 0.66), (30, 0.95), (300, 0.8), (215, 0.8), (158, 0.76)]},
    ]),
    ("lastra", [
        {"at": (-0.1, -0.08), "top": 0.82, "tilt": (222, 11), "cuts": [(60, 58, 0.1)], "rim": 0.9,
         "sides": [(108, 0.7), (40, 0.86), (338, 0.98), (280, 0.72), (200, 0.98)]},
        {"at": (0.42, 0.3), "top": 0.4, "tilt": (66, 9), "cuts": [], "rim": 0.4,
         "sides": [(88, 0.5), (24, 0.72), (320, 0.6), (190, 0.8), (140, 0.7)]},
    ]),
    ("scheggia", [
        {"at": (0.0, 0.0), "top": 0.24, "tilt": (214, 14), "cuts": [], "rim": 0.0,
         "sides": [(112, 0.3), (48, 0.36), (338, 0.38), (258, 0.3), (186, 0.42)]},
    ]),
]
WALL_BLOCK, BROKEN_WALL, BOULDER, LEANING, SLAB, CHIP = range(6)
ROCK_SINK = 0.7  # quanto ogni forma continua sotto il terreno, a scala 1
ROCK_LEAN = (4.0, 11.0)  # di quanti gradi i fianchi rientrano salendo
ROCK_JITTER = 5.0  # e di quanti gradi il caso li gira
ROCK_FLAT_ABOVE, ROCK_STEEP_BELOW = 0.72, 0.62  # cima e fianco, per le righe sugli spigoli
ROCK_SEED = SEED + 20

# La parete bassa, da ovest a est: blocchi accavallati a distanza uguale lungo la sua
# linea. (forma, girata in gradi oltre alla direzione della parete, altezza): un blocco
# girato di 180 ha la cresta davanti e il gradone dietro.
WALL_ROCKS = [
    (BOULDER, -12, 2.0), (WALL_BLOCK, 0, 2.3), (BROKEN_WALL, 184, 2.1), (WALL_BLOCK, 176, 2.25),
    (BROKEN_WALL, 0, 2.4), (WALL_BLOCK, 4, 2.15), (BOULDER, 16, 2.35), (BROKEN_WALL, 180, 2.2),
    (WALL_BLOCK, -5, 2.35), (BOULDER, 34, 2.05),
]
WALL_SIDESTEP = 0.15  # quanto escono dalla fila, di qua e di la'

# I gruppi di massi, nell'ordine di BOULDERS: (forma, x e z dal primo punto del
# gruppo, girata in gradi, altezza).
BOULDER_ROCKS = [
    [(BOULDER, 0.0, 0.0, 10, 2.2), (LEANING, 1.35, 0.95, -15, 1.35), (SLAB, 0.35, 1.0, 20, 0.6)],
    [(LEANING, 0.1, 0.05, 15, 1.4), (BOULDER, 1.25, -0.5, 64, 2.3), (SLAB, 0.6, 0.35, -20, 0.6)],
    [(BOULDER, 0.05, -0.05, -46, 1.9), (LEANING, 0.7, 1.2, 70, 1.2)],
    [(SLAB, -0.1, 0.3, -10, 0.8), (BOULDER, 0.8, 0.65, 196, 2.1), (LEANING, 0.15, -0.1, -8, 1.4)],
    [(BOULDER, 1.05, -0.35, -84, 1.7), (LEANING, 0.0, 0.1, 24, 1.15), (SLAB, 0.6, 0.35, 0, 0.5)],
]
# Le schegge ai piedi di parete e massi: basse, non fermano nessuno.
CHIP_EVERY = 1.9  # una ogni tanto, lungo il giro dell'ostacolo
CHIP_SHARE = 0.55  # quanti posti ne hanno una
CHIP_AWAY = (0.05, 0.75)  # quanto stanno fuori dall'ostacolo
CHIP_TALL = (0.12, 0.3)

# Il piede delle pareti del bordo: due file. Dietro, speroni di roccia mezzi dentro la
# parete, che ne spezzano la faccia fino al primo ripiano; davanti, i macigni franati,
# che riempiono lo spazio fra dove ci si ferma e dove la parete comincia a salire.
# Per ogni fila: ogni quanto un posto; quanto lontano dal bordo (meno = verso il campo);
# di quanti gradi girano a caso; se l'altezza e' in parti di quella della parete che
# hanno alle spalle (se no, in unita'); le forme: (forma, quante volte su uno, altezza).
FOOT_ROWS = (
    ((2.2, 3.6), (0.75, 1.1), 12.0, True,
     ((WALL_BLOCK, 0.44, (0.66, 1.0)), (BROKEN_WALL, 0.44, (0.7, 1.04)), (BOULDER, 0.12, (0.6, 0.9)))),
    ((1.6, 3.1), (-0.6, 0.0), 55.0, False,
     ((LEANING, 0.46, (0.7, 1.5)), (SLAB, 0.42, (0.5, 1.0)), (BOULDER, 0.12, (1.3, 1.9)))),
)
FOOT_PROBE = 3.0  # qui fuori dal bordo si guarda se c'e' una parete...
FOOT_RISE = 2.0  # ...cioe' se il terreno e' salito almeno di tanto
FOOT_WATER = 1.6  # quanto stanno lontane dall'acqua
ROCK_RASTER = 3  # assaggi per lato di ogni casella, per ombre e angoli delle rocce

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
# legge a schermo; la parete grande comincia dietro. Le alzate sono strette
# (quasi a piombo) e i ripiani larghi: cosi' a schermo sono roccia, con le sue
# facce in ombra e i ripiani che prendono luce, e non un pendio.
WALL_STEPS = [(0.8, 0.0), (2.2, 3.4), (5.8, 3.9), (8.2, 11.0), (11.3, 11.6), (13.8, 19.5),
              (21.0, 20.5), (25.0, 28.0), (38.0, 29.0), (60.0, 34.0)]
SIDE_WALL = 0.8  # le pareti ai lati sono un po' piu' basse di quella a nord
NORTH_WALL_FROM = (-25.0, -60.0)  # da questa z cominciano ad alzarsi, a questa sono piene
# Rientranze e contrafforti: i gradoni non corrono paralleli al bordo. Per ognuno, di
# quanto si spostano e ogni quanto; vicino al bordo niente, poi crescono fra le due distanze.
BUTTRESS, BUTTRESS_WIDTH = 4.8, 21.0  # quelli grandi
NOTCH, NOTCH_WIDTH = 1.5, 8.0  # le tacche piu' piccole
UNEVEN_FROM = (2.0, 14.0)
SOUTH_STEPS = [(0.8, 0.0), (2.6, -4.6), (6.5, -5.1), (8.5, -9.5), (13.0, -10.0), (16.0, -16.0),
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

# ---------------------------------------------------------------------------
# La luce cotta: il sole non si muove, quindi ombre e angoli si calcolano qui

# Il sole e' quello delle ombre che mostri e nemici fanno a terra: da sinistra e
# da dietro. La direzione si legge dal gioco, cosi' non puo' essere diversa.
SPRITE_SHADE = Path(__file__).resolve().parent.parent / "data/config/sprite_shade.tres"
SHADOW_SOFT = 1.5  # di quanto un ostacolo deve superare il raggio per fare ombra piena
SHADOW_SPREAD = 0.02  # e quanto si allarga il bordo dell'ombra allontanandosi
CORNER_SPANS = (1.5,)  # angoli e spigoli si cercano su questa larghezza: quella di un'alzata
CORNER_GAIN = 0.35  # quanto conta un'unita' di dislivello dai dintorni
# Le ombre delle rocce hanno forme piu' minute di quelle delle pareti: la luce cotta ha
# questo tanto di punti in piu' delle altezze, per lato.
LIGHT_DETAIL = 2
# Ai piedi delle rocce il terreno va in ombra: quanto conta un'unita' di roccia, e entro
# che distanza.
ROCK_CONTACT, ROCK_CONTACT_SPAN = 0.42, 0.4
# Fin dove arriva in alto l'ombra, per le rocce: al piu' questo tanto sopra il terreno.
SHADE_CEILING = 5.0

# ---------------------------------------------------------------------------
# I materiali: dove c'e' roccia, dove sabbia, dove e' bagnato

# Oltre il bordo e' tutta roccia: comincia poco fuori, con un confine che serpeggia.
ROCK_EDGE = 0.2  # a questa distanza oltre il bordo
ROCK_EDGE_WOBBLE, ROCK_EDGE_WOBBLE_WIDTH = 1.1, 7.0
ROCK_BLEND = 1.0  # in quanto spazio si passa da sabbia a roccia (chi disegna taglia a meta')
ROCK_APRON = 0.7  # attorno a parete bassa e massi la roccia affiora per questo tanto
# Il fondo e' roccia a gradini; la sabbia si ferma dove il terreno e' piu' basso
# dei dintorni (le conche, la valle del torrente) e in qualche lingua portata
# dal vento. Quanto conta ogni cosa, e da che punteggio in su e' sabbia.
SAND_HOLLOW_SPAN = 9.0  # "piu' basso dei dintorni" si misura su questa larghezza
SAND_HOLLOW_GAIN = 2.2  # per ogni unita' sotto la media dei dintorni
SAND_VALLEY = 0.55  # vicino al torrente
SAND_DRIFT, SAND_DRIFT_WIDTH = 0.55, 19.0  # le lingue portate dal vento
SAND_RAGGED, SAND_RAGGED_WIDTH = 0.12, 5.0  # il bordo irregolare
SAND_FROM, SAND_BLEND = 0.42, 0.16  # da che punteggio e' sabbia, e in quanto ci si arriva
# Il bagnato: il letto del torrente e una striscia di riva, dal bordo irregolare.
WET_REACH = 1.0  # fin qui oltre il filo dell'acqua
WET_BLEND = 1.4  # in quanto spazio si passa da bagnato ad asciutto
WET_WOBBLE, WET_WOBBLE_WIDTH = 0.5, 3.5
# La variazione larga: onde grandi e piccole che fanno ondeggiare gli strati
# sulle pareti, perche' non corrano dritti come righe tirate.
PATCH = ((0.75, 34.0), (0.35, 11.0))  # (quanto conta, larghezza)

# ---------------------------------------------------------------------------
# Le atmosfere: stessa forma e stesso sole, colori diversi. I tre toni sono
# quelli del fondo del canyon (in luce, di mezzo, in ombra); la roccia delle
# pareti li scurisce. Il filtro HD-2D del gioco scalda e contrasta: questi sono
# i colori prima del filtro. Davide ne sceglie una guardandole nella vetrina.

MOODS = [
    {  # crepuscolo rosso spento: luce bassa e calda, ombre e foschia fredde
        "label": "crepuscolo",
        "sky_color": "#232028", "fog_color": "#4c5569", "fog_density": 0.011,
        "light_color": "#a38068", "mid_color": "#61565a", "shade_color": "#373a45",
        "rim_color": "#d9a877", "water_color": "#3f6f7c",
    },
    {  # notte con la luna: buio e quasi di un colore solo, ma dove batte la luna
        # la roccia e' chiara e i bordi sono d'argento; il fondo sparisce nel nero
        "label": "luna",
        "sky_color": "#11151f", "fog_color": "#1a212e", "fog_density": 0.009,
        "light_color": "#88a0c1", "mid_color": "#374153", "shade_color": "#282f3e",
        "rim_color": "#b4cde6", "water_color": "#3f7e96",
    },
    {  # cielo coperto prima del temporale: luce piatta, senza ombre forti, e una
        # foschia chiara che si mangia le pareti e il fondo
        "label": "temporale",
        "sky_color": "#2d3338", "fog_color": "#586368", "fog_density": 0.04,
        "light_color": "#656d6d", "mid_color": "#525a59", "shade_color": "#42494e",
        "rim_color": "#92a19c", "water_color": "#4d6b6a",
    },
]
# ---------------------------------------------------------------------------
# Come si disegna il terreno: i numeri di shaders/terrain.gdshader, dove ognuno
# e' spiegato. Il forno li scrive nel materiale della mappa. Le lunghezze sono
# in unita' di gioco, i toni moltiplicano il colore dell'atmosfera, le quote
# (0-1) dicono "quanta parte".

FOG_TOP = -3.0  # la foschia del fondo comincia sotto questa quota: sotto il campo
FLOOR_LOW, FLOOR_HIGH = -2.2, 2.4  # fra queste quote sta il campo: piu' in alto, piu' chiaro

TERRAIN_LOOK = {
    # i tre toni: da quanto una faccia guarda il sole, e gli angoli chiusi
    "light_from": 0.84, "shade_below": 0.7, "corner_shade_below": 0.2,
    # la riga di luce sugli spigoli in alto
    "rim_slope": 0.075, "rim_width": 0.1, "rim_corner_from": 0.62, "rim_corner_to": 0.9,
    # gli strati, e da che pendenza il terreno e' parete
    "strata_thickness": 0.66, "strata_wobble": 1.2,
    "wall_slope_from": 0.1, "wall_slope_to": 0.3,
    # le righe a inchiostro delle pareti
    "line_width": 0.05, "line_break": 0.3, "line_break_length": 3.0,
    "bed_line_share": 0.45, "inner_line_share": 0.08, "line_tone": 0.68,
    # la roccia: fasce di tre toni, cenge, giunture
    "rock_slope_from": 0.12, "rock_tint": (0.88, 0.84, 0.82),
    "strata_tones": (0.82, 0.96, 1.1), "band_share": 0.4, "band_line": 2.0,
    "ledge_share": 0.34, "notch_share": 0.26, "ledge_size": 0.4,
    "joint_spacing": 3.2, "joint_share": 0.35, "joint_wobble": 0.35,
    # il piano: i gradini bassi coi loro nastri, il tono che sale con la quota
    "step_width": 0.34, "step_slope_from": 0.012, "step_shade": 0.72, "step_rim": 0.3,
    "floor_low": FLOOR_LOW, "floor_high": FLOOR_HIGH,
    "floor_low_tone": 0.88, "floor_high_tone": 1.1, "floor_step_tone": 0.035,
    # le rocce
    "shade_ceiling": SHADE_CEILING, "shade_bias": 0.12,
    "edge_rim_width": 0.042, "edge_rim_least": 0.2, "edge_ink_width": 0.045,
    "side_from": -0.35, "side_tone": 1.28, "side_dark_below": -0.5, "side_dark_tone": 0.8,
    "top_tone": 0.1,
    # le crepe della roccia del piano
    "crack_cell": 3.2, "crack_width": 0.035, "crack_tone": 0.8, "crack_patch": 11.0,
    "crack_from": 0.5, "crack_wobble": 0.7, "crack_break": 0.34,
    # il bagnato, i sassolini, la ghiaia del torrente
    "wet_tint": (0.72, 0.76, 0.82),
    "pebble_cell": 1.3, "pebble_share": 0.2, "pebble_size": 0.07,
    "pebble_light": 1.2, "pebble_shadow": 0.65,
    "gravel_cell": 0.5, "gravel_share": 0.55, "gravel_size": 0.085,
    # la foschia: da che distanza dalla camera, sotto che quota, quanto conta la profondita'
    "fog_start": 26.0, "fog_top": FOG_TOP, "fog_depth_gain": 14.0,
}

# Il terreno si disegna a pezzi: quelli vicini al campo hanno tutte le altezze.
CHUNK_CELLS = 20  # lato di un pezzo, in celle delle altezze (10 unita')
FULL_DETAIL_MARGIN = 20.0  # fin qui dal campo: tutte le altezze
HALF_DETAIL_MARGIN = 55.0  # fin qui: una su due; oltre, una su quattro

DEFAULT_MOOD = 0  # il crepuscolo, quello del progetto (docs/PIANO_MAPPE.md, sezione 5)
# Lo sfondo non deve rubare la scena: luminosita' e saturazione medie a schermo.
MAX_GROUND_LUMA = 0.30
MAX_GROUND_SATURATION = 0.40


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


def materials(x, z, height, torrent, to_torrent, border, rocks):
    """Roccia, bagnato e variazione larga: [righe, colonne, 3] fra 0 e 1. La
    roccia e il bagnato valgono 0.5 proprio sul confine, che chi disegna taglia
    netto."""
    outside = polyline_distance(x, z, border, closed=True)
    outside = np.where(inside_polygon(x, z, border), -outside, outside)
    edge = ROCK_EDGE + ROCK_EDGE_WOBBLE * noise(x, z, ROCK_EDGE_WOBBLE_WIDTH, SEED + 5)
    rock = 0.5 + (outside - edge) / (2 * ROCK_BLEND)
    for obstacle in rocks:
        apron = polyline_distance(x, z, obstacle.points) - obstacle.radius - ROCK_APRON
        rock = np.maximum(rock, 0.5 - (apron + edge - ROCK_EDGE) / (2 * ROCK_BLEND))
    sand = (SAND_HOLLOW_GAIN * (blur(height, SAND_HOLLOW_SPAN / CELL) - height)
            + SAND_VALLEY * polyline_closeness(x, z, torrent, VALLEY_WIDTH)
            + SAND_DRIFT * noise(x, z, SAND_DRIFT_WIDTH, SEED + 6)
            + SAND_RAGGED * noise(x, z, SAND_RAGGED_WIDTH, SEED + 7))
    rock = np.maximum(rock, 0.5 - (sand - SAND_FROM) / (2 * SAND_BLEND))

    shore = to_torrent - TORRENT_RADIUS + WET_WOBBLE * noise(x, z, WET_WOBBLE_WIDTH, SEED + 8)
    wet = 0.5 - (shore - WET_REACH) / (2 * WET_BLEND)

    patch = sum(weight * noise(x, z, width, SEED + 9 + number)
                for number, (weight, width) in enumerate(PATCH))
    return np.clip(np.dstack((rock, wet, 0.5 + 0.5 * patch)), 0.0, 1.0)


def rock_blocks(blocks, rng):
    """Una forma della ricetta diventa blocchi: per ognuno i suoi tagli (block_faces)."""
    result = []
    for block in blocks:
        at_x, at_z = block["at"]
        top = block["top"]

        def spot(azimuth, distance, y):
            around = math.radians(azimuth)
            return at_x + distance * math.cos(around), y, at_z + distance * math.sin(around)

        planes = [cut_plane(0, 180, (0, -ROCK_SINK, 0)),
                  cut_plane(*block["tilt"], (at_x, top, at_z))]
        for azimuth, distance in block["sides"]:
            turned = azimuth + rng.uniform(-1, 1) * ROCK_JITTER
            planes.append(cut_plane(turned, 90 - rng.uniform(*ROCK_LEAN), spot(turned, distance, 0)))
        for azimuth, from_up, bite in block["cuts"]:
            # Dal centro al filo della cima, in quel verso; il taglio ci passa piu' dentro.
            around = math.radians(azimuth)
            toward = np.array([math.cos(around), 0.0, math.sin(around)])
            rim = min((plane[3] - plane[:3] @ (at_x, top, at_z)) / (plane[:3] @ toward)
                      for plane in planes[2:] if plane[:3] @ toward > 1e-6)
            planes.append(cut_plane(azimuth, from_up, spot(azimuth, rim - bite, top)))
        result.append(np.array(planes))
    return result


def place_rocks(shapes, height, rect, obstacles, torrent):
    """Dove sta ogni roccia: (x, z, girata, scala, forma)."""
    rng = np.random.default_rng(ROCK_SEED)
    tops = [shape_vertices(blocks)[:, 1].max() for blocks in shapes]
    ground = lambda x, z: float(height_at(height, rect, CELL, x, z))
    rocks = []

    def put(shape, x, z, yaw, tall):
        # Arrotondate come nel file: cosi' ombre e controlli vedono le stesse rocce.
        rocks.append((round(float(x), 2), round(float(z), 2), round(math.radians(yaw), 3),
                      round(float(tall / tops[shape]), 3), int(shape)))

    def put_chips(obstacle):
        line = obstacle.points + obstacle.points[-2:0:-1]  # andata e ritorno: tutt'attorno
        for x, z, (along_x, along_z) in walk_polyline(line, CHIP_EVERY, closed=True):
            if rng.random() < CHIP_SHARE:
                away = obstacle.radius + rng.uniform(*CHIP_AWAY)
                put(CHIP, x - along_z * away, z + along_x * away, rng.uniform(-90, 90),
                    rng.uniform(*CHIP_TALL))

    border, _water, wall, *groups = obstacles
    every = polyline_length(wall.points) / (len(WALL_ROCKS) - 1)
    for (x, z, (along_x, along_z)), (shape, yaw, tall) in zip(walk_polyline(wall.points, every),
                                                              WALL_ROCKS, strict=True):
        aside = rng.uniform(-WALL_SIDESTEP, WALL_SIDESTEP)
        put(shape, x - along_z * aside, z + along_x * aside,
            math.degrees(math.atan2(-along_z, along_x)) + yaw, tall)
    put_chips(wall)
    for group, stones in zip(groups, BOULDER_ROCKS):
        first_x, first_z = group.points[0]
        for shape, dx, dz, yaw, tall in stones:
            put(shape, first_x + dx, first_z + dz, yaw, tall)
        put_chips(group)

    for every, away, loose, as_wall, kinds in FOOT_ROWS:
        shares = np.array([share for _, share, _ in kinds])
        for x, z, (along_x, along_z) in walk_polyline(border.points, every, closed=True, rng=rng):
            # Il bordo gira in senso orario visto dall'alto: fuori e' a sinistra di chi va.
            out_x, out_z = along_z, -along_x
            shape, _, tall = kinds[rng.choice(len(kinds), p=shares / shares.sum())]
            out, high, turn = rng.uniform(*away), rng.uniform(*tall), rng.uniform(-loose, loose)
            rise = ground(x + out_x * FOOT_PROBE, z + out_z * FOOT_PROBE) - ground(x, z)
            if (rise < FOOT_RISE
                    or polyline_distance(x, z, torrent) < TORRENT_RADIUS + FOOT_WATER):
                continue
            if shape in (WALL_BLOCK, BROKEN_WALL):  # il davanti guarda il campo
                turn += math.degrees(math.atan2(-out_x, -out_z))
            put(shape, x + out_x * out, z + out_z * out, turn, high * rise if as_wall else high)
    return rocks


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

    height = height.astype(np.float32)
    rng = np.random.default_rng(ROCK_SEED)
    shapes = [rock_blocks(blocks, rng) for _name, blocks in ROCK_SHAPES]
    rocks = place_rocks(shapes, height, rect, obstacles, torrent)
    light = bake_light(height, rect, CELL, read_tres_numbers(SPRITE_SHADE, "shadow_reach"),
                       SHADOW_SOFT, SHADOW_SPREAD, CORNER_SPANS, CORNER_GAIN)
    light = shade_rocks(light, height, rect, CELL, LIGHT_DETAIL, shapes, rocks, ROCK_RASTER,
                        read_tres_numbers(SPRITE_SHADE, "shadow_reach"), SHADOW_SOFT,
                        ROCK_CONTACT, ROCK_CONTACT_SPAN, SHADE_CEILING)
    mask = materials(x, z, height, torrent, to_torrent, border,
                     [o for o in obstacles if o.kind == "rock"])

    return MapBuild(name="canyon", rect=rect, cell=CELL, height=height,
                    obstacles=obstacles, start=START, fords=[GUADO_NORD, GUADO_SUD],
                    ford_width=ford_width, rock_shapes=shapes, rocks=rocks, light=light, mask=mask,
                    moods=MOODS, default_mood=DEFAULT_MOOD, max_ground_luma=MAX_GROUND_LUMA,
                    max_ground_saturation=MAX_GROUND_SATURATION, look=TERRAIN_LOOK,
                    chunk_cells=CHUNK_CELLS, full_detail_margin=FULL_DETAIL_MARGIN,
                    half_detail_margin=HALF_DETAIL_MARGIN)
