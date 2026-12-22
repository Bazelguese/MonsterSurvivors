"""La ricetta del canyon: ogni cosa al suo posto, con i suoi numeri.

E' il fondo di un canyon (docs/PIANO_CANYON.md, sezione 5): un campo quasi tutto
aperto che sale e scende piano, tagliato in diagonale da un torrente con due
guadi. La camera gira tutto attorno al domatore, quindi la roccia chiude da ogni
parte: dove ci si ferma pietre alte al petto, dietro gradoni che salgono quanto la
camera permette, e piu' indietro le grandi pareti. A sud, oltre un orlo di roccia,
la gola in cui cade il torrente, e la parete di fronte.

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
    MapBuild, Obstacle, WaterBuild, bake_light, blur, grid_points, inside_polygon, noise, polyline_closeness,
    polyline_distance, read_tres_numbers, smooth_curve, smoothstep, soft_steps,
)
from map_props import PropLayout, draw_sheet, place_props
from map_rocks import RockLayout, RockRow, place_rocks, rock_blocks, shade_rocks, shape_vertices
from map_view import CameraChanged, eye_ceiling, eye_reach, game_views

# ---------------------------------------------------------------------------
# Misure e limiti

FIELD = 140.0  # lato del campo dove si gioca, circa (il bordo e' irregolare)
APRON_NORTH = APRON_SIDE = 80.0  # terreno disegnato oltre il campo, a nord e ai lati
APRON_SOUTH = 40.0  # e a sud: bastano per la gola, la parete di fronte e la sua cima
CELL = 0.5  # ogni quanto si scrive un'altezza
MAX_WALK_SLOPE = 10.0  # la salita piu' ripida su cui si cammina, in gradi
MAX_SCREEN_DROP = 2.0  # il dislivello piu' grande dentro una schermata
SCREEN_WINDOW = (28.0, 22.0)  # quanto e' grande quella schermata (larga, profonda)
MAX_FIELD_OBSTACLE = 2.5  # l'ostacolo piu' alto dentro il campo
MAX_DECOR = 0.4  # la decorazione piu' alta dentro il campo (non ferma nessuno)
VIEW_CLEARANCE = 1.0  # quanto la camera sta sopra terreno e rocce che ha sotto, almeno
FORD_WIDTH = 6.0  # quanto deve essere largo un guado, almeno
START_CLEARANCE = 8.0  # spazio libero attorno alla partenza
MIN_OPEN = 0.85  # quanta parte del campo deve restare libera
SEED = 20261222  # il caso, sempre lo stesso: la mappa non cambia mai

# Il bordo di roccia: chi cammina si ferma davanti a pietra vera, non al vuoto.
MAX_BORDER_GAP = 0.5  # fra dove ci si ferma e la roccia, al massimo
BORDER_CHECK_STEP = 0.5  # ogni quanto si guarda, lungo il bordo
# Dove invece roccia non ce n'e', apposta: le due bocche del torrente (l'acqua, e questo
# tanto di riva da ogni parte), larghe al massimo cosi'.
MAX_MOUTH_WIDTH = 14.0
BORDER_WATER_MARGIN = 1.6

# La camera gira tutto attorno: da ogni punto in cui ci si ferma lungo il bordo, in ogni
# direzione e in ogni vista (tools/map_view.py), l'occhio deve stare sopra terreno e
# rocce (dove sta basso lo alza il gioco, purche' sotto non ci sia niente di piu' alto di
# MAX_FIELD_OBSTACLE), e nessuno sguardo deve arrivare alla fine del terreno.
ROOT = Path(__file__).resolve().parent.parent
FREE_CAMERA = ROOT / "data/config/free_camera.tres"
# Il sole e' quello delle ombre che mostri e nemici fanno a terra: da sinistra e da dietro.
# La direzione si legge dal gioco, cosi' non puo' essere diversa.
SPRITE_SHADE = ROOT / "data/config/sprite_shade.tres"
SHADOW_REACH = read_tres_numbers(SPRITE_SHADE, "shadow_reach")  # di quanto si sposta un'ombra (x, z) per unita' di altezza
EYE_MARGIN = read_tres_numbers(FREE_CAMERA, "ground_margin")[0]  # quanto sopra: come nel gioco
VIEW_STEP = 1.0  # ogni quanto si prova, lungo il bordo
VIEW_DIRECTIONS = 36  # e in quante direzioni
SCREENS = ((1920, 1080), (2560, 1080), (1280, 1024))  # su che schermi si cerca la fine del mondo
SCREEN_RAYS = (17, 9)  # guardando in tanti punti dello schermo (per largo, per alto)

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
# L'acqua: quanto sta sotto le rive, di solito e ai guadi (dove resta un velo).
WATER_DROP = 0.12
FORD_WATER_DROP = 0.03
WATER_OVERLAP = 0.4  # l'orlo del nastro entra nella riva di tanto: non si vede mai
WATER_STEP = 0.3  # il nastro dell'acqua ha una fila di punti ogni tanto cosi'
WATER_SOURCE = 4.0  # in cima prosegue per tanto dentro la roccia: non si vede dove comincia
# Dove il fondo scende piu' di cosi' (unita' per unita') l'acqua comincia a cadere, e da
# quest'altra pendenza cade del tutto; al piede schiuma per tanto.
WATER_FALL_SLOPE = (0.5, 1.2)
WATER_FROTH = 1.6
WATER_FALL_SMOOTH = 0.9  # la cascata si stacca dal gradino in una curva larga cosi'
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

# Le forme, spaccate come la roccia del canyon: blocchi a facce piatte, gradone sopra
# gradone, con la cima quasi piana e un taglio obliquo verso il sole (da sinistra e
# da dietro) che prende luce. Le misure sono in unita', a scala 1; x e' il lato lungo.
# Gli angoli: 0 = est, 90 = sud (verso la camera), 180 = ovest, 270 = nord.
# Ogni blocco: "at" dove sta il centro; "top" la quota della cima; "sides" i fianchi
# (verso dove guarda, quanto dista dal centro a terra); "tilt" verso dove scende la
# cima e di quanti gradi; "cuts" gli spigoli smussati (verso dove guarda il taglio,
# quanto e' girato dalla verticale, quanto se ne mangia); "rim" quanto e' larga la riga
# di luce sul filo della cima (1 = tutta); con "sunny" la riga sta solo sugli spigoli
# che prendono il sole, e gli altri restano senza.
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
        {"at": (0.0, 0.0), "top": 0.24, "tilt": (214, 14), "cuts": [], "rim": 1.0, "sunny": True,
         "sides": [(112, 0.3), (48, 0.36), (338, 0.38), (258, 0.3), (186, 0.42)]},
    ]),
    # Una forma guida per ogni gruppo di massi (il primo ha il "masso" qui sopra).
    ("guglia", [
        {"at": (-0.2, -0.1), "top": 2.05, "tilt": (232, 16), "cuts": [(80, 60, 0.1)], "rim": 1.0,
         "sides": [(98, 0.6), (38, 0.66), (330, 0.6), (262, 0.58), (190, 0.7)]},
        {"at": (0.5, 0.12), "top": 1.4, "tilt": (28, 18), "cuts": [], "rim": 0.8,
         "sides": [(84, 0.62), (22, 0.62), (300, 0.6), (205, 0.6), (140, 0.66)]},
        {"at": (0.0, 0.32), "top": 0.62, "tilt": (110, 8), "cuts": [], "rim": 0.5,
         "sides": [(92, 0.7), (30, 1.1), (320, 0.9), (215, 0.96), (156, 1.02)]},
    ]),
    ("fungo", [  # un cappello di roccia dura su un piede consumato
        {"at": (0.0, 0.0), "top": 1.3, "tilt": (90, 2), "cuts": [], "rim": 0.0,
         "sides": [(100, 0.7), (44, 0.76), (340, 0.72), (262, 0.7), (186, 0.76)]},
        {"at": (-0.05, 0.0), "base": 1.15, "top": 1.78, "tilt": (238, 7), "cuts": [(SUN, 42, 0.26)],
         "rim": 1.0,
         "sides": [(76, 0.98), (28, 1.16), (336, 1.2), (278, 0.96), (214, 1.14), (134, 1.16)]},
        {"at": (0.4, 0.42), "top": 0.5, "tilt": (58, 14), "cuts": [], "rim": 0.5,
         "sides": [(96, 0.5), (30, 0.66), (310, 0.6), (200, 0.7), (146, 0.62)]},
    ]),
    ("masso spaccato", [  # due meta' che si sono aperte, con la fessura in mezzo
        {"at": (-0.55, -0.05), "top": 1.95, "tilt": (196, 15), "cuts": [(100, 58, 0.12)], "rim": 1.0,
         "sides": [(96, 0.92), (12, 0.46), (282, 0.9), (228, 0.86), (170, 0.72)]},
        {"at": (0.56, 0.06), "top": 1.6, "tilt": (18, 19), "cuts": [], "rim": 0.9,
         "sides": [(82, 0.86), (36, 0.82), (344, 0.74), (274, 0.9), (194, 0.44)]},
        {"at": (-0.1, 0.45), "top": 0.4, "tilt": (100, 9), "cuts": [], "rim": 0.4,
         "sides": [(94, 0.56), (28, 0.9), (330, 0.8), (205, 0.9), (150, 0.84)]},
    ]),
    ("libri", [  # strati ribaltati, uno appoggiato all'altro
        {"at": (-0.75, 0.08), "top": 0.72, "tilt": (184, 30), "cuts": [], "rim": 0.8,
         "sides": [(86, 0.78), (8, 0.42), (270, 0.8), (188, 0.5)]},
        {"at": (-0.05, -0.08), "top": 1.2, "tilt": (178, 27), "cuts": [], "rim": 0.9,
         "sides": [(98, 0.88), (4, 0.42), (276, 0.86), (182, 0.44)]},
        {"at": (0.66, 0.02), "top": 1.6, "tilt": (186, 32), "cuts": [], "rim": 1.0,
         "sides": [(84, 0.8), (22, 0.5), (344, 0.5), (266, 0.82), (180, 0.46)]},
    ]),
    # Il piede rotto delle pareti: qui il davanti (90) guarda il campo. Niente cime
    # piane: ogni blocco pende per conto suo.
    ("costone", [  # dietro alto, davanti a gradini rotti: basta da solo a chiudere il passo
        {"at": (-0.9, -0.42), "top": 2.2, "tilt": (138, 15), "cuts": [(20, 52, 0.12)], "rim": 1.1,
         "sunny": True, "sides": [(98, 0.6), (34, 0.68), (330, 0.6), (256, 0.62), (186, 0.62)]},
        {"at": (0.12, -0.5), "top": 1.76, "tilt": (42, 19), "cuts": [], "rim": 1.0, "sunny": True,
         "sides": [(82, 0.62), (16, 0.66), (292, 0.56), (208, 0.6), (150, 0.64)]},
        {"at": (1.1, -0.38), "top": 1.22, "tilt": (98, 13), "cuts": [], "rim": 0.0,
         "sides": [(104, 0.56), (40, 0.62), (338, 0.54), (262, 0.6), (180, 0.64)]},
        {"at": (-1.12, 0.36), "top": 1.12, "tilt": (172, 17), "cuts": [], "rim": 0.0,
         "sides": [(86, 0.54), (20, 0.5), (280, 0.6), (190, 0.48), (138, 0.58)]},
        {"at": (-0.2, 0.42), "top": 1.42, "tilt": (72, 14), "cuts": [(150, 54, 0.1)], "rim": 0.9,
         "sunny": True, "sides": [(96, 0.48), (28, 0.52), (310, 0.6), (188, 0.52)]},
        {"at": (0.7, 0.36), "top": 0.8, "tilt": (22, 21), "cuts": [], "rim": 0.0,
         "sides": [(84, 0.56), (24, 0.62), (290, 0.6), (184, 0.56)]},
        {"at": (1.42, 0.3), "top": 0.5, "tilt": (112, 12), "cuts": [], "rim": 0.0,
         "sides": [(94, 0.5), (22, 0.44), (270, 0.5), (178, 0.5)]},
    ]),
    ("costone gemello", [  # lo stesso mestiere, con le altezze girate e altri tagli
        {"at": (0.82, -0.44), "top": 2.15, "tilt": (28, 17), "cuts": [(160, 52, 0.12)], "rim": 1.1,
         "sunny": True, "sides": [(106, 0.6), (48, 0.62), (350, 0.62), (280, 0.58), (196, 0.64)]},
        {"at": (-0.22, -0.5), "top": 1.9, "tilt": (204, 12), "cuts": [], "rim": 1.0, "sunny": True,
         "sides": [(84, 0.6), (8, 0.62), (300, 0.62), (236, 0.6), (164, 0.6)]},
        {"at": (-1.18, -0.36), "top": 1.3, "tilt": (146, 21), "cuts": [], "rim": 0.0,
         "sides": [(92, 0.6), (24, 0.56), (286, 0.56), (198, 0.58), (146, 0.62)]},
        {"at": (0.92, 0.36), "top": 1.0, "tilt": (60, 19), "cuts": [], "rim": 0.8, "sunny": True,
         "sides": [(98, 0.52), (36, 0.6), (340, 0.56), (210, 0.62)]},
        {"at": (0.02, 0.4), "top": 0.7, "tilt": (110, 15), "cuts": [], "rim": 0.0,
         "sides": [(86, 0.52), (18, 0.6), (280, 0.56), (178, 0.6)]},
        {"at": (-0.76, 0.4), "top": 1.28, "tilt": (188, 18), "cuts": [(80, 56, 0.1)], "rim": 0.0,
         "sides": [(102, 0.5), (30, 0.5), (302, 0.6), (200, 0.52), (150, 0.54)]},
        {"at": (-1.42, 0.3), "top": 0.56, "tilt": (80, 16), "cuts": [], "rim": 0.0,
         "sides": [(90, 0.52), (10, 0.5), (274, 0.5), (196, 0.46)]},
    ]),
    ("spuntone", [
        {"at": (0.0, -0.1), "top": 1.7, "tilt": (62, 36), "cuts": [(190, 48, 0.22)], "rim": 1.5,
         "sunny": True, "sides": [(108, 0.8), (50, 0.86), (348, 0.76), (272, 0.72), (196, 0.84)]},
        {"at": (-0.55, 0.28), "top": 0.8, "tilt": (150, 30), "cuts": [], "rim": 1.2, "sunny": True,
         "sides": [(92, 0.6), (26, 0.7), (300, 0.66), (212, 0.62), (150, 0.6)]},
    ]),
    ("lastrone", [  # una lastra staccata, appoggiata di sbieco alla parete
        {"at": (0.0, 0.0), "top": 1.0, "tilt": (104, 40), "cuts": [], "rim": 1.2, "sunny": True,
         "sides": [(86, 0.82), (18, 1.2), (336, 1.05), (274, 0.72), (198, 1.0), (152, 1.12)]},
        {"at": (0.75, 0.42), "top": 0.5, "tilt": (30, 26), "cuts": [], "rim": 0.0,
         "sides": [(98, 0.44), (32, 0.6), (300, 0.5), (200, 0.6)]},
    ]),
    ("cuneo", [  # il davanti largo e dritto, la cima che scende di traverso
        {"at": (0.0, 0.0), "top": 1.0, "tilt": (38, 25), "cuts": [(112, 56, 0.12)], "rim": 1.0,
         "sunny": True,
         "sides": [(92, 0.72), (34, 1.12), (346, 1.0), (268, 0.7), (190, 1.05), (142, 1.1)]},
        {"at": (0.62, 0.22), "top": 0.58, "tilt": (128, 20), "cuts": [], "rim": 0.0,
         "sides": [(86, 0.5), (14, 0.62), (280, 0.5), (176, 0.6)]},
    ]),
    ("frana", [  # un mucchio di pezzi, dal piu' grosso al piu' piccolo
        {"at": (-0.5, -0.2), "top": 0.8, "tilt": (118, 30), "cuts": [], "rim": 1.2, "sunny": True,
         "sides": [(98, 0.5), (30, 0.54), (300, 0.5), (206, 0.56)]},
        {"at": (0.45, -0.1), "top": 0.6, "tilt": (24, 24), "cuts": [], "rim": 1.0, "sunny": True,
         "sides": [(110, 0.5), (38, 0.46), (320, 0.5), (230, 0.5), (168, 0.46)]},
        {"at": (-0.05, 0.42), "top": 0.5, "tilt": (196, 27), "cuts": [], "rim": 0.0,
         "sides": [(84, 0.34), (12, 0.42), (270, 0.4), (180, 0.4)]},
        {"at": (1.0, 0.34), "top": 0.42, "tilt": (80, 30), "cuts": [], "rim": 0.0,
         "sides": [(100, 0.28), (20, 0.32), (285, 0.34), (190, 0.34)]},
    ]),
]
(WALL_BLOCK, BROKEN_WALL, BOULDER, LEANING, SLAB, CHIP, SPIRE, HOODOO, SPLIT, TILTED,
 BUTTRESS_ROCK, BUTTRESS_TWIN, STUB, PLATE, WEDGE, RUBBLE) = range(16)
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
    [(SPIRE, 1.2, -0.45, -8, 2.3), (LEANING, 0.1, 0.05, 15, 1.4), (SLAB, 0.6, 0.35, -20, 0.6)],
    [(HOODOO, 0.05, 0.0, -14, 1.9), (LEANING, 0.7, 1.2, 70, 1.05)],
    [(SPLIT, 0.45, 0.4, -28, 2.1), (SLAB, 1.1, 1.0, 30, 0.7)],
    [(TILTED, 0.65, -0.2, 14, 1.7), (SLAB, -0.1, 0.15, 60, 0.7)],
]
# Le schegge ai piedi di parete e massi: basse, non fermano nessuno.
CHIP_EVERY = 1.9  # una ogni tanto, lungo il giro dell'ostacolo
CHIP_SHARE = 0.55  # quanti posti ne hanno una
CHIP_AWAY = (0.05, 0.75)  # quanto stanno fuori dall'ostacolo
CHIP_TALL = (0.12, 0.3)

# La roccia dove ci si ferma, tutto attorno: due file, col davanti verso il campo. Dietro,
# costoni mezzi dentro il primo banco, che ne spezzano la faccia. Davanti, i pezzi franati:
# camminando lungo il bordo, dove la roccia e' ancora troppo lontana se ne mette uno, spinto
# finche' il suo davanti tocca la linea dove ci si ferma, e si va avanti finche' il muro e'
# chiuso. Nessuna supera il limite della camera (eye_ceiling: MAX_FIELD_OBSTACLE sopra il
# terreno piu' basso li' attorno, non sopra i suoi piedi): chi non ci sta viene abbassata, e
# sotto BORDER_LEAST non si mette. Per ogni fila: di quanti gradi girano a caso; le forme:
# (forma, quante volte su uno, altezza).
BORDER_LEAST = 0.5
BORDER_BACK_EVERY, BORDER_BACK_TURN = (3.5, 7.5), 22.0
BORDER_BACK_AWAY = (0.7, 1.15)  # quanto oltre il bordo
BORDER_BACK_PROBE, BORDER_BACK_RISE = 2.4, 1.0  # solo dove a tanto dal bordo il banco sale almeno di tanto
BORDER_BACK = (
    (BUTTRESS_ROCK, 0.3, (1.7, 2.5)), (BUTTRESS_TWIN, 0.3, (1.7, 2.5)), (STUB, 0.4, (1.4, 2.3)))
BORDER_FRONT_TURN = 20.0
BORDER_FRONT_SLACK = (-0.12, 0.08)  # il davanti: oltre la linea dove ci si ferma (o appena prima)
BORDER_FRONT = (
    (BUTTRESS_ROCK, 0.09, (1.2, 2.5)), (BUTTRESS_TWIN, 0.09, (1.2, 2.5)), (STUB, 0.34, (1.1, 2.4)),
    (WEDGE, 0.22, (0.8, 1.4)), (PLATE, 0.1, (1.0, 1.5)), (RUBBLE, 0.16, (0.7, 1.0)))
# Lastrone e cuneo hanno una faccia larga e piana: girata verso il sole diventa una tavola
# chiara, come una cassa. Non si mettono dove il davanti (che guarda il campo) guarda anche
# il sole, cioe' sui lati est e sud; "verso il sole" e' da questo coseno in su.
BORDER_SLABS = (WEDGE, PLATE)
BORDER_SUN_FACING = 0.2
BORDER_FRONT_GAP = 0.4  # si chiude un po' piu' stretto di MAX_BORDER_GAP...
BORDER_FRONT_FAN = 9.0  # guardando dritto e di tanti gradi di qua e di la'...
BORDER_FRONT_STEP = 0.25  # ...guardando il bordo ogni tanto cosi'
BORDER_FRONT_TRIES = 7  # quanti pezzi si provano in ogni varco: resta quello che chiude meglio
BORDER_FRONT_AHEAD = (0.0, 1.5)  # e quanto piu' avanti del varco si prova a metterli
# I sassi che rotolano verso il campo: sempre meno e piu' piccoli allontanandosi.
TALUS_EVERY = (0.8, 5.0)
TALUS_AWAY, TALUS_AWAY_MAX = 0.6, 2.6  # quanto lontano, di solito e al massimo
# E le schegge sul ripiano del primo banco: una ogni tanto lungo il bordo, a queste distanze
# oltre il bordo, dove c'e' posto sotto il limite della camera.
SCREE_EVERY = (1.2, 4.0)
SCREE_AWAY = (2.4, 7.2)

ROCK_LAYOUT = RockLayout(
    seed=ROCK_SEED, wall=WALL_ROCKS, wall_sidestep=WALL_SIDESTEP, groups=BOULDER_ROCKS,
    chip=CHIP, chip_every=CHIP_EVERY, chip_share=CHIP_SHARE, chip_away=CHIP_AWAY,
    chip_tall=CHIP_TALL,
    back=RockRow(BORDER_BACK_EVERY, BORDER_BACK_TURN, BORDER_BACK_AWAY, BORDER_BACK),
    back_probe=BORDER_BACK_PROBE, back_rise=BORDER_BACK_RISE,
    front=RockRow((BORDER_FRONT_STEP, BORDER_FRONT_STEP), BORDER_FRONT_TURN, BORDER_FRONT_SLACK,
                  BORDER_FRONT),
    front_gap=BORDER_FRONT_GAP, front_fan=BORDER_FRONT_FAN,
    front_tries=BORDER_FRONT_TRIES, front_ahead=BORDER_FRONT_AHEAD,
    talus_every=TALUS_EVERY, talus_away=TALUS_AWAY, talus_away_max=TALUS_AWAY_MAX,
    scree_every=SCREE_EVERY, scree_away=SCREE_AWAY, low=MAX_DECOR,
    least=BORDER_LEAST, slabs=BORDER_SLABS, sun_facing=BORDER_SUN_FACING,
    sun=tuple(-reach / math.hypot(*SHADOW_REACH) for reach in SHADOW_REACH),
    water_margin=BORDER_WATER_MARGIN,
)
ROCK_RASTER = 3  # assaggi per lato di ogni casella, per ombre e angoli delle rocce

# ---------------------------------------------------------------------------
# Gli oggetti disegnati: ciuffi secchi, steli, sterpi, rami, ossa

# Come si disegnano: come le creature (docs/STYLE_BIBLE.md, R1 e R2). Le misure sono
# in unita' di gioco.
PROP_STYLE = {
    "pixels_per_unit": 200,  # come gli sprite delle creature: 256 pixel per 1,1-1,6 unita'
    "cell": (256, 256), "columns": 4,  # le caselle del foglio, in pixel
    "oversample": 4,  # si disegna tante volte piu' grande, poi si riduce
    "outline": 0.022,  # il contorno: 4-5 pixel, quasi 2 a schermo nella vista classica
    "line": 0.011,  # le righe interne, la meta'
    "ink": "#140c1c",  # il quasi nero dei contorni (art/palette.hex)
}
# I colori (ombra, base, luce), come si devono vedere al sole nell'atmosfera con cui si
# parte. Sul foglio il forno scrive il colore che l'oggetto ha sotto una luce bianca
# (questi, divisi per la luce di quell'atmosfera): nel gioco lo tinge l'atmosfera che
# c'e'. Sono sfondo: restano sotto MAX_PROP_LUMA e MAX_PROP_SATURATION in ogni atmosfera.
PROP_TONES = {
    "paglia": ("#423a2e", "#59503d", "#6d6350"),
    "spiga": ("#3b3029", "#4e4237", "#625447"),
    "legno": ("#352e27", "#4c4135", "#615545"),
    "salvia": ("#37372a", "#4c4c38", "#61614a"),
    "osso": ("#3e382c", "#544c3e", "#645c4a"),
    "corno": ("#393029", "#504739", "#635948"),
}
# Gli oggetti sono sfondo: piu' scuri e meno colorati delle creature. Per ogni disegno
# e ogni atmosfera, luminosita' e saturazione medie (pixel pieni, contorno escluso,
# tinti come al sole) restano sotto questi limiti; chi sono le creature che li
# fissano e' scritto accanto. Misurate sui 24 sprite delle 8 linee, allo stesso modo.
MAX_PROP_LUMA = 0.40  # sotto furetto_mascherato_2 e talpa_geode_3 (0.405)
MAX_PROP_SATURATION = 0.33  # sotto colibri_vortice_3 (0.331)
PROP_INK_LUMA = 0.12  # sotto questa luminosita' un pixel e' contorno, e non si conta
# Un disegno per tipo. Per tutti: "draw" chi lo disegna (tools/map_props.py), "box" il
# riquadro in cui sta (largo, alto), "sway" quanto si muove al vento (0-1), "mirror"
# se si puo' specchiare (non le cose con la luce disegnata su un fianco). Il resto sono
# i numeri del disegnatore: gradi dalla verticale, lunghezze in unita'.
PROP_KINDS = [
    {"name": "ciuffo", "draw": "tuft", "box": (0.56, 0.36), "sway": 1.0, "mirror": True,
     "color": "paglia", "tall": 0.35, "spread": 62, "root": 0.16, "width": 0.072,
     "blades": (6, 5, 2), "taper": 0.32, "arch": 0.55, "droop": 0.1, "foot": 0.32},
    {"name": "ciuffo piegato", "draw": "tuft", "box": (0.66, 0.3), "sway": 1.0, "mirror": True,
     "color": "paglia", "tall": 0.33, "spread": 44, "lean": 30, "root": 0.16, "width": 0.07,
     "blades": (5, 4, 2), "taper": 0.3, "arch": 0.7, "droop": 0.16, "foot": 0.3},
    {"name": "spighe", "draw": "stalks", "box": (0.44, 0.38), "sway": 1.0, "mirror": True,
     "color": "paglia", "head_color": "spiga", "tall": 0.275, "stalks": 4, "spread": 26,
     "root": 0.12, "width": 0.03, "taper": 0.25, "head": (0.03, 0.058),
     "head_rim": (0.012, 0.012), "foot": 0.34},
    {"name": "sterpo", "draw": "brush", "box": (0.7, 0.36), "sway": 0.35, "mirror": True,
     "color": "legno", "tall": 0.33, "spread": 66, "root": 0.12, "width": 0.05,
     "stems": (3, 3), "taper": 0.3, "knot": (0.085, 0.05)},
    {"name": "ramo", "draw": "twig", "box": (0.8, 0.24), "sway": 0.0, "mirror": False,
     "color": "legno", "long": 0.7, "width": 0.058, "bow": 0.035, "rise": 0.03,
     "rim": (0.016, 0.018),
     "limbs": [(0.3, -38, 0.07, 0.75), (0.56, 48, 0.2, 0.8), (0.8, -30, 0.08, 0.8)]},
    {"name": "agave", "draw": "rosette", "box": (0.66, 0.34), "sway": 0.0, "mirror": True,
     "color": "salvia", "long": 0.3, "width": 0.075, "root": 0.08, "lift": 0.05, "curl": 0.16,
     "leaves": [(-82, 1.0), (80, 0.95), (-56, 0.98), (58, 1.0), (-28, 0.92), (32, 0.86),
                (2, 0.74)]},
    {"name": "teschio", "draw": "skull", "box": (0.5, 0.34), "sway": 0.0, "mirror": False,
     "color": "osso", "horn_color": "corno", "size": 0.25, "teeth": 4,
     "rim": (0.018, 0.02), "horn_rim": (0.012, 0.014)},
    {"name": "osso", "draw": "bone", "box": (0.64, 0.24), "sway": 0.0, "mirror": False,
     "color": "osso", "center": (0.0, 0.075), "turn": 8, "long": 0.4, "width": 0.05,
     "heads": (0.036, 0.032), "rim": (0.014, 0.022), "pair": ((0.06, 0.1), -32, 0.62)},
    {"name": "costole", "draw": "ribs", "box": (0.7, 0.36), "sway": 0.0, "mirror": False,
     "color": "osso", "width": 0.046, "bulge": 0.26, "reach": 0.3, "rim": (0.013, 0.015),
     "ribs": [(-0.17, 0.2), (-0.075, 0.27), (0.025, 0.31), (0.125, 0.28), (0.215, 0.21)],
     "knob": (0.045, 0.034), "knobs": 5},
]
PROP_SEED = SEED + 40
(TUFT, BENT_TUFT, STALKS, BRUSH, TWIG, AGAVE, SKULL, BONE, RIBS) = range(9)

# Dove stanno. Pochi accenti, non un tappeto: macchie rade, e cosa cresce in ognuna
# dipende da dove sta. "riva": lungo il torrente, una ogni tanto su una sponda o
# sull'altra, appena fuori dal bagnato (fra queste due distanze dal filo dell'acqua):
# e' li' che cresce di piu'. Il resto del campo ha una macchia ogni tanto: "roccia" ai
# piedi di parete, massi e bordo (entro questa distanza), "sabbia" e "piana" dove il
# fondo e' sabbia o roccia. Per ognuna: quante volte su uno la macchia c'e', e cosa
# c'e' dentro: (disegno, da quanti, a quanti).
PROP_BANK = (1.4, 3.6)
PROP_BANK_EVERY = (6.0, 11.0)
PROP_FOOT = 3.5
PROP_HABITATS = {
    "riva": (0.85, [(TUFT, 1, 1), (STALKS, 0, 2), (BENT_TUFT, 0, 1)]),
    "roccia": (0.8, [(BRUSH, 1, 1), (TWIG, 0, 1), (TUFT, 0, 1)]),
    "sabbia": (0.6, [(BENT_TUFT, 1, 1), (TUFT, 0, 1), (STALKS, 0, 1)]),
    "piana": (0.5, [(AGAVE, 0, 1), (TWIG, 0, 1), (BENT_TUFT, 0, 1)]),
}
PROP_CLUMP_EVERY = 12.0  # una macchia ogni tanto, piu' o meno...
PROP_CLUMP_JITTER = 4.0  # ...spostata a caso di tanto
PROP_CLUMP_RADIUS = 2.2  # quanto e' larga
PROP_SPACING = 0.75  # fra due oggetti, almeno
PROP_WINDOW, PROP_MOST = 10.0, 5  # in un riquadro largo cosi', al piu' tanti
PROP_SCALE = (0.84, 1.0)  # ogni copia e' grande fra tanto e tutto il suo disegno
PROP_TRIES = 8  # quante volte si cerca un posto, prima di lasciar perdere
# Dove non stanno: attorno alla partenza e ai guadi (oltre il loro cerchio), a meno di
# tanto dal filo dell'acqua, dal fianco di parete e massi, da ogni altro sasso, dalla
# linea del bordo dove ci si ferma.
PROP_START_CLEAR = 7.0
PROP_FORD_CLEAR = 2.0
PROP_WATER_CLEAR = 1.2
PROP_ROCK_CLEAR = 0.45
PROP_STONE_CLEAR = 0.35
PROP_BORDER_CLEAR = 0.6
# I posti scritti a mano, dove e' successo qualcosa: (nome, dove, [(disegno, x e z da
# li', grandezza, specchiato)]).
PROP_SITES = [
    ("il primo incontro, a ovest della partenza", (-17.0, 8.0),
     [(SKULL, 0.0, 0.0, 1.0, 0), (BONE, 1.3, 0.9, 0.9, 0), (TUFT, -1.1, 0.5, 0.95, 0)]),
    ("la carcassa fra la sentinella e il guado nord", (-40.0, -24.5),
     [(RIBS, 0.0, 0.0, 1.0, 0), (SKULL, -1.4, 0.7, 1.0, 0), (BONE, 1.5, 0.9, 1.0, 0)]),
    ("sotto la parete bassa", (41.5, -9.5),
     [(RIBS, 0.0, 0.0, 0.95, 0), (BONE, -1.5, 0.6, 1.0, 0), (SKULL, 1.6, 0.8, 0.95, 0),
      (BRUSH, 0.4, -1.3, 1.0, 1)]),
    ("le ossa nella conca a sud-ovest", (-26.0, 43.5),
     [(BONE, 0.0, 0.0, 1.0, 0), (SKULL, 1.3, -1.0, 0.9, 0), (BONE, 2.2, 0.8, 0.85, 0)]),
    ("a est, vicino ai massi", (48.5, 17.0),
     [(RIBS, 0.0, 0.0, 0.9, 0), (BONE, 1.4, 0.7, 0.95, 0)]),
    ("sulla riva est del guado sud", (32.0, 21.5),
     [(SKULL, 0.0, 0.0, 0.95, 0), (STALKS, -1.0, -0.6, 1.0, 0)]),
]

# La luce che li tinge: quanto conta il tono in luce dell'atmosfera e quanto quello di
# mezzo (shaders/map_prop.gdshader).
PROP_LIGHT = {"light_gain": 0.7, "fill_gain": 1.0}
# Come si disegnano nel gioco: i numeri di shaders/map_prop.gdshader e della loro ombra
# (shaders/map_prop_shadow.gdshader), dove ognuno e' spiegato.
PROP_LOOK = {
    **PROP_LIGHT, "shade_bias": 0.05,
    "sway_reach": 0.022, "sway_tall": MAX_DECOR, "sway_beats": (46.0, 113.0),
    "sway_wind": (0.11, 0.06),
}
PROP_SHADOW_LOOK = {"shade_share": 0.4}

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
# Oltre il bordo: la roccia che chiude il campo da ogni parte

# La camera gira tutto attorno al domatore: fuori dal punto in cui ci si ferma la roccia sale
# quanto la camera permette e non di piu' ("roccia vicina", scelta di Davide). Il limite lo
# calcola eye_ceiling (tools/map_view.py), punto per punto, dalle viste vere del gioco: e' la
# regola del controllo "occhio fuori" letta al contrario. Ne esce questo, andando verso fuori:
# pietre alte al petto dove ci si ferma (vedi le rocce, piu' sotto), dietro di loro un banco
# rotto in scalini, poi la parete a gradoni, che sale fin dove arriva la camera piu' lontana,
# e li' le grandi pareti. Le distanze sono dal punto in cui ci si ferma (il bordo sta
# BORDER_RADIUS piu' in la'), le quote sono del mondo dove non e' detto altro.
CEILING_STEPS = 23  # in quante tappe si guarda ogni passaggio fra due viste, per fare il limite
CEILING_SLACK = 0.1  # il terreno resta questo tanto sotto il limite...
# ...e questo, da queste distanze in poi. Li' passa l'occhio che torna dalla raffica, e chi
# muove il mouse di scatto in quel momento lo porta piu' in basso di ogni vista normale (lo
# scatto dopo la raffica, in tools/map_view.py): la roccia gli resta sotto con questo spazio
# in piu' del margine, cosi' non dipende da come la camera del gioco trattera' quel caso. Per
# questo da qui in la' la parete a gradoni quasi smette di salire.
FAR_SLACK, FAR_SLACK_FROM = 1.5, (15.0, 16.0)

# Il banco, subito dietro le pietre: non corre parallelo al bordo e non e' alto uguale
# dappertutto. Comincia a salire fra queste due distanze oltre il bordo, secondo il posto (a
# macchie larghe circa cosi'). Su questa parte del bordo (a tratti larghi cosi') sale in due
# scalini: il primo arriva a questa parte della sua altezza, e il secondo viene dopo un
# ripiano largo fra tanto e tanto (macchie larghe l'ultimo numero); altrove sale tutto in una
# volta. Uno scalino sale in questo spazio. In cima il banco arriva dove il limite permette,
# al piu' BENCH_HEIGHT sul fondo, e sotto il limite lascia BENCH_ROOM (ci stanno le schegge).
BENCH_START, BENCH_START_WIDTH = (1.0, 2.6), 11.0
BENCH_LOW_SHARE, BENCH_LOW_WIDTH = 0.4, 12.0
BENCH_STEP = 0.65
BENCH_TREAD = (0.8, 2.2, 8.0)
BENCH_RISER = 0.8
BENCH_HEIGHT = 1.7
BENCH_ROOM = 0.35
# I suoi ripiani stanno a queste altezze sul fondo, una sopra l'altra (le alzate si ripetono
# in giro), e fra l'una e l'altra lo scalino e' netto: il limite della camera sale a
# scalini piccolissimi, e un banco che li seguisse avrebbe pendii appena accennati, che chi
# disegna rende come file di macchie tonde.
BENCH_RISES = (0.55, 0.45, 0.65)
# Nelle rientranze (le stesse della parete a gradoni, piu' sotto) il banco e' piu' basso di
# questa parte e comincia tanto piu' in la'; e ogni tanto cosi', lungo il bordo, una frana lo
# taglia quasi fino a terra (ne resta questa parte), larga questa parte del passo. I fianchi
# di rientranze, tratti bassi e frane sono scalini netti, larghi circa BENCH_EDGE: un pendio
# largo e dolce prenderebbe la luce come un'asse posata li'.
BAY_DROP, BAY_PUSH = 0.35, 1.0
BREACH, BREACH_EVERY = 0.3, 15.0
BREACH_SHARE = (0.66, 0.8)
BENCH_EDGE = 0.6
# Dietro il banco, la parete a gradoni: cenge strette a quote fisse, come gli strati della
# roccia, e fra una e l'altra un'alzata ripida. Da questa quota in su, una cengia ogni tanto
# (le alzate si ripetono in giro); un'alzata sale sempre in un paio di celle delle altezze,
# e la cengia e' larga quanto il limite della camera ci mette a salire alla quota dopo. Le
# quote ondeggiano di tanto, su questa larghezza.
TERRACE_FROM = -8.0
TERRACE_RISES = (1.8, 1.3, 2.3, 1.5, 2.0)
# Comincia dietro il banco, fra queste due distanze: prima, dove il limite e' ancora basso e
# quasi piano, un'alzata si stenderebbe in un pendio largo e dolce, che prende la luce come
# un'asse posata sul ripiano.
WALL_FROM = (6.5, 8.5)
TERRACE_WOBBLE, TERRACE_WOBBLE_WIDTH = 0.6, 38.0
# Rientranze e speroni: la parete non corre parallela al bordo. Nelle rientranze (larghe
# circa cosi') resta piu' bassa di tanto e il ripiano del banco si allunga; piu' in la' le
# recupera, e li' e' piu' ripida. Crescono fra le prime due distanze, si spengono fra le altre.
RECESS, RECESS_WIDTH = 2.4, 19.0
RECESS_SHARE = (0.15, 0.5, 0.33)  # da che punto a che punto del rumore c'e' la rientranza; e che parte del posto prende, per il banco
RECESS_FROM, RECESS_END = (6.5, 9.0), (11.5, 15.0)
# Le grandi pareti, oltre dove arriva la camera. Il loro piede sta questo tanto oltre la
# portata dell'occhio piu' lontano, e piu' in la' ancora di al piu' tanto, a macchie larghe
# cosi'; di li' la roccia sale in questo spazio fino alla prima quota, poi: (distanza oltre
# il piede, quota rispetto al fondo). Stanno piu' in alto di ogni occhio: nessuno sguardo le
# scavalca.
WALL_GAP = 0.6
BUTTRESS, BUTTRESS_WIDTH = 3.0, 17.0
WALL_RAMP = 2.0
GREAT_WALL = [(WALL_RAMP, 22.5), (6.0, 22.8), (9.0, 30.0), (22.0, 31.0)]
# Negli angoli restano almeno questo tanto fuori dal riquadro che contiene il campo: la
# vetrina guarda ogni punto del riquadro da sud, e una parete a piombo li' accanto lo coprirebbe.
WALL_BOX_CLEAR = 3.0
# Tutto attorno, da ogni punto in cui ci si ferma, allontanandosi dal centro del campo la
# roccia arriva WALL_RISE sopra il punto piu' alto del campo entro questa distanza (controllo
# "pareti"). E' tanta perche' dalla punta di uno sperone (il contrafforte a nord) le grandi
# pareti, che cominciano dove la camera non arriva piu', sono lontane.
WALLS_WITHIN = 52.0
WALL_RISE = 12.0
GORGE = (4.0, 8.0)  # la gola del torrente a nord: fondo piatto fin qui, parete piena da qui
MAX_GORGE_WIDTH = 24.0  # quanto puo' essere larga, al massimo, fra le sue due pareti

# A sud: la gola. Fra dove ci si ferma e il vuoto resta un orlo largo almeno LIP (piu' di
# quanto il Focus sposta lo sguardo: se guardasse nel vuoto, la camera scenderebbe con lui).
# La gola e' un canale lungo questa linea, da est a ovest: (x, z, mezza larghezza). Corre
# sotto il lato sud e ai due capi piega verso sud e si chiude stringendosi dentro i gradoni;
# resta tutta piu' a sud del riquadro del campo (i controlli della vetrina guardano ogni
# punto del riquadro).
LIP = 4.6
SOUTH_GORGE = [
    (76.0, 87.0, 1.4), (73.5, 82.5, 2.4), (69.0, 78.6, 3.4), (63.0, 77.0, 4.2), (56.0, 77.6, 4.8),
    (45.0, 78.6, 5.4), (31.0, 77.6, 5.4), (18.0, 81.2, 5.4), (4.0, 79.6, 5.4), (-7.0, 77.6, 5.2),
    (-20.0, 77.6, 5.2), (-33.0, 80.4, 5.4), (-46.0, 78.0, 5.2), (-56.0, 77.2, 4.6),
    (-62.5, 76.8, 4.0), (-68.0, 78.8, 3.2), (-72.0, 83.0, 2.4), (-74.0, 87.5, 1.4),
]
# Da li' il torrente esce verso sud per una gola sua, stretta, che si chiude oltre la sua fine.
SOUTH_EXIT = [(41.5, 74.0, 3.6), (43.0, 80.0, 3.6), (48.0, 92.0, 3.2), (50.0, 97.0, 2.0)]
# Gli orli serpeggiano di tanto, e quello verso il campo ha delle tacche: profonde al piu'
# tanto, larghe circa cosi'.
GORGE_WOBBLE, GORGE_WOBBLE_WIDTH = 0.6, 9.0
GORGE_NOTCH, GORGE_NOTCH_WIDTH = 0.7, 2.6
GORGE_NOTCH_SHARE = (0.55, 0.85)
SOUTH_DEPTH = 22.0  # quanto sta il fondo della gola sotto il fondo del canyon
# Le sue pareti: (quanto dentro dall'orlo, quanta parte della discesa e' fatta). Dalla parte
# del campo il primo salto e' largo, cosi' l'orlo non fa scalette; la parete di fronte invece
# e' a piombo: cosi' sta tutta in ombra, da qualunque parte giri.
GORGE_CLIFF = [(0.0, 0.0), (1.5, 0.22), (2.0, 0.26), (3.3, 0.92), (4.4, 1.0)]
GORGE_FAR_CLIFF = [(0.0, 0.0), (0.5, 0.72), (1.2, 0.78), (1.9, 1.0)]
# Dove cade il torrente il ciglio e' consumato: la discesa comincia tonda (scende di tanto
# per il quadrato della distanza dall'orlo, fino a questa distanza) e poi va giu' dritta.
# Cosi' fino a tanto dal filo del torrente; a quest'altra distanza la parete e' quella di sempre.
CHUTE_ROUND, CHUTE_ROUND_END = 1.8, 2.2
CHUTE_REACH = (3.6, 5.6)
# L'orlo, fra il campo e la gola: niente banco e niente gradoni, la roccia resta piana fino
# a questa distanza dalla gola (si deve vedere il vuoto), e da li' a quest'altra banco e
# gradoni tornano. Le pietre dove ci si ferma, li', sono basse: al piu' cosi'.
LIP_CLEAR = (9.0, 14.0)
LIP_ROCK_HEIGHT = 1.5

# Ogni quanto si spezzano le curve morbide (torrente e parete bassa, bordo).
CURVE_STEP = 2.5
BORDER_STEP = 3.0

# ---------------------------------------------------------------------------
# La luce cotta: il sole non si muove, quindi ombre e angoli si calcolano qui

# Il sole e' quello di SHADOW_REACH, in cima.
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
# "I dintorni" della sabbia non sono la roccia che si disegna attorno al campo, ma un rilievo
# suo, che non cambia quando si ritocca il contorno: e' quello della prima vetrina del canyon
# (pareti a nord e ai lati, il terreno che scende a sud), cosi' la sabbia del campo e' rimasta
# dov'era. (Distanza oltre il bordo, quota rispetto al fondo), e come quelle pareti finivano
# verso sud e si spostavano qua e la'.
SAND_WALL = [(0.8, 0.0), (2.2, 3.4), (5.8, 3.9), (8.2, 11.0), (11.3, 11.6), (13.8, 19.5),
             (21.0, 20.5), (25.0, 28.0), (38.0, 29.0), (60.0, 34.0)]
SAND_SIDE_WALL = 0.8
SAND_NORTH_WALL_FROM = (-25.0, -60.0)
SAND_UNEVEN = ((4.8, 21.0), (1.5, 8.0))
SAND_UNEVEN_FROM = (2.0, 14.0)
SAND_DESCENT = [(0.8, 0.0), (2.6, -4.6), (6.5, -5.1), (8.5, -9.5), (13.0, -10.0), (16.0, -16.0),
                (40.0, -19.0)]
SAND_WALLS_END, SAND_WALLS_END_FLARE, SAND_WALLS_END_WIDTH = 42.0, 0.3, 7.0
SAND_WALLS_END_WOBBLE, SAND_WALLS_END_WOBBLE_WIDTH = 9.0, 30.0
SAND_GORGE = (5.0, 10.0)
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
# Quanto sono scuri lo decide il controllo "risalto" della vetrina: le creature ci
# devono risaltare come sul pavimento della partita di oggi (CONTRAST_SLACK).

MOODS = [
    {  # crepuscolo rosso spento: luce bassa e calda, ombre e foschia fredde
        "label": "crepuscolo",
        "sky_color": "#18161b", "fog_color": "#343a47", "fog_density": 0.011,
        "light_color": "#795f4d", "mid_color": "#3c3538", "shade_color": "#262930",
        "rim_color": "#bf9469", "water_color": "#2e444c", "water_deep_color": "#18252c",
        "water_foam_color": "#78898b",
    },
    {  # notte con la luna: buio e quasi di un colore solo, ma dove batte la luna
        # la roccia e' chiara e i bordi sono d'argento; il fondo sparisce nel nero
        "label": "luna",
        "sky_color": "#10131a", "fog_color": "#1a1f28", "fog_density": 0.009,
        "light_color": "#70839e", "mid_color": "#303846", "shade_color": "#242934",
        "rim_color": "#a7bfd6", "water_color": "#2c4357", "water_deep_color": "#161d28",
        "water_foam_color": "#758fa7",
    },
    {  # cielo coperto prima del temporale: luce piatta, senza ombre forti, e una
        # foschia chiara che si mangia le pareti e il fondo
        "label": "temporale",
        "sky_color": "#1f2326", "fog_color": "#3c4347", "fog_density": 0.04,
        "light_color": "#494e4e", "mid_color": "#343938", "shade_color": "#2b2f33",
        "rim_color": "#7e8a86", "water_color": "#324548", "water_deep_color": "#1d292d",
        "water_foam_color": "#738280",
    },
]
# ---------------------------------------------------------------------------
# Come si disegna il terreno: i numeri di shaders/map_terrain.gdshader, dove ognuno
# e' spiegato. Il forno li scrive nel materiale della mappa. Le lunghezze sono
# in unita' di gioco, i toni moltiplicano il colore dell'atmosfera, le quote
# (0-1) dicono "quanta parte".

FOG_TOP = -3.0  # la foschia del fondo comincia sotto questa quota: sotto il campo
FLOOR_LOW, FLOOR_HIGH = -2.2, 2.4  # fra queste quote sta il campo: piu' in alto, piu' chiaro

# La ghiaia del letto (l'acqua ci fa attorno i suoi cerchi), e la foschia: da che
# distanza dalla camera, sotto che quota, quanto conta la profondita'.
GRAVEL = {"gravel_cell": 0.5, "gravel_share": 0.55, "gravel_size": 0.085}
FOG = {"fog_start": 26.0, "fog_top": FOG_TOP, "fog_depth_gain": 14.0}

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
    "edge_rim_width": 0.042, "edge_rim_least": 0.2, "edge_sun_from": 0.25, "edge_ink_width": 0.045,
    "side_from": -0.35, "side_tone": 1.28, "side_dark_below": -0.5, "side_dark_tone": 0.8,
    "top_tone": 0.1,
    # le crepe della roccia del piano
    "crack_cell": 3.2, "crack_width": 0.035, "crack_tone": 0.8, "crack_patch": 11.0,
    "crack_from": 0.5, "crack_wobble": 0.7, "crack_break": 0.34,
    # il bagnato, i sassolini, la ghiaia del torrente
    "wet_tint": (0.72, 0.76, 0.82),
    "pebble_cell": 1.3, "pebble_share": 0.2, "pebble_size": 0.07,
    "pebble_light": 1.2, "pebble_shadow": 0.65,
    **GRAVEL,
    **FOG,
}

# Come si disegna l'acqua: i numeri di shaders/map_water.gdshader, dove ognuno e'
# spiegato. Tempi in secondi di gioco.
WATER_LOOK = {
    "period": 120.0, "shore_lift": 0.2,
    # il filo della riva
    "shore_from": 0.04, "shore_wobble": 0.14, "shore_wobble_length": 1.7,
    "shore_line": 0.05, "lap": 0.45, "lap_length": 3.1, "lap_seconds": 2.4,
    # la vena scura in mezzo, e quanto copre l'acqua
    "core_width": 1.05, "core_wobble": 0.55, "core_wobble_length": 3.6,
    "core_wave": 0.07, "core_wave_length": 2.3, "core_wave_seconds": 1.5, "core_round": 0.6,
    "deep_cover": 0.97, "ford_cover": 0.52,
    # le strisce della corrente
    "flow_speed": 1.9, "streak_life": 2.4, "streak_cell": (6.6, 0.42), "streak_share": 0.8,
    "streak_length": 2.0, "streak_width": 0.05, "streak_bend": 0.12, "band_width": 0.12,
    "streak_shore": 0.45, "ford_streak": 0.6,
    # il ciglio dei guadi, i cerchi attorno ai sassi
    "lip_width": 0.1, "lip_wobble": 0.3, "lip_wobble_length": 1.1, "lip_gap": 0.3,
    "ring_from": 0.08, "ring_gap": 0.03, "ring_reach": 0.13, "ring_seconds": 1.6,
    "ring_line": 0.03, "ring_tone": 0.7, "wake_length": 0.3, "wake_stretch": 3.0,
    # la cascata: dove l'acqua lascia le rive, il ciglio, le strisce, la schiuma al piede
    "fall_lift": 1.4, "fall_loosen": 2.2, "fall_half_width": 1.8, "fall_core_gap": 0.7,
    "fall_speed": 5.0, "fall_life": 0.8, "fall_cell": (6.0, 0.12), "fall_share": 1.0,
    "fall_length": 2.6, "fall_width": 0.1, "froth_wobble": 0.2,
    **GRAVEL, **FOG,
}

# Il terreno si disegna a pezzi: quelli vicini al campo hanno tutte le altezze.
CHUNK_CELLS = 20  # lato di un pezzo, in celle delle altezze (10 unita')
FULL_DETAIL_MARGIN = 20.0  # fin qui dal campo: tutte le altezze
HALF_DETAIL_MARGIN = 55.0  # fin qui: una su due; oltre, una su quattro

DEFAULT_MOOD = 0  # il crepuscolo, quello del progetto (docs/PIANO_MAPPE.md, sezione 5)
# Lo sfondo non deve rubare la scena: luminosita' e saturazione medie a schermo. La
# luminosita' sta appena sopra la piu' alta misurata oggi (0.169, temporale).
MAX_GROUND_LUMA = 0.18
MAX_GROUND_SATURATION = 0.40
# Le creature risaltano almeno quanto sul pavimento della partita di oggi, meno tanto.
CONTRAST_SLACK = 0.02


def prop_colors():
    """I colori da scrivere sul foglio degli oggetti: quelli di PROP_TONES sotto una
    luce bianca, cioe' divisi per la luce dell'atmosfera con cui si parte."""
    channels = lambda code: np.array([int(code[at:at + 2], 16) for at in (1, 3, 5)]) / 255
    mood = MOODS[DEFAULT_MOOD]
    light = (channels(mood["light_color"]) * PROP_LIGHT["light_gain"]
             + channels(mood["mid_color"]) * PROP_LIGHT["fill_gain"])
    return {name: tuple("#" + "".join(f"{round(float(v) * 255):02x}"
                                      for v in np.clip(channels(tone) / light, 0.0, 1.0))
                        for tone in tones) for name, tones in PROP_TONES.items()}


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


def ceiling_views():
    """Le viste con cui si calcola fin dove puo' salire la roccia: quelle del gioco su ogni
    schermo, coi passaggi fitti."""
    try:
        return [view for wide, tall in SCREENS for view in game_views(ROOT, wide / tall, CEILING_STEPS)]
    except CameraChanged as problem:
        raise SystemExit(f"Forno delle mappe, canyon: {problem}.") from problem


def tube_depth(x, z, tube):
    """Quanto ogni punto sta dentro un canale (x, z, mezza larghezza), contando dall'orlo
    (negativo fuori); da che parte della sua linea sta (piu' di zero a destra di chi la
    percorre); e quanto e' largo li' il canale, a meta'."""
    depth, side, half = np.full(np.shape(x), -np.inf), np.zeros(np.shape(x)), np.zeros(np.shape(x))
    for (ax, az, a_wide), (bx, bz, b_wide) in zip(tube, tube[1:]):
        dx, dz = bx - ax, bz - az
        t = np.clip(((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz), 0.0, 1.0)
        wide = a_wide + (b_wide - a_wide) * t
        here = wide - np.hypot(x - ax - t * dx, z - az - t * dz)
        nearer = here > depth
        side = np.where(nearer, dx * (z - az) - dz * (x - ax), side)
        half = np.where(nearer, wide, half)
        depth = np.maximum(depth, here)
    return depth, side, half


def levels(rises, lowest):
    """Le quote dei ripiani: da `lowest` in su, distanti quanto dice `rises` (a giro)."""
    found = [lowest]
    while found[-1] < GREAT_WALL[-1][1] + 20.0:
        found.append(found[-1] + rises[(len(found) - 1) % len(rises)])
    return np.array(found)


def stepped(value, rises, lowest):
    """Una tabella di quote portata sui suoi gradoni (da `lowest` in su, alti `rises`, a
    giro): ogni punto scende alla cengia sotto di lui, e fra una cengia e l'altra l'alzata
    sale in un paio di celle, ovunque. Cosi' la
    roccia e' o piana o ripida: su una mezza costa larga chi disegna stenderebbe le fasce
    degli strati a macchie tonde. Mai piu' in alto delle quote date: prima di ammorbidire
    l'alzata ogni punto prende il piu' basso dei vicini."""
    steps = levels(rises, lowest)
    flat = steps[np.clip(np.searchsorted(steps, value, side="right") - 1, 0, len(steps) - 1)]
    for pick in (np.minimum.reduce, lambda near: np.mean(near, axis=0)):
        around = np.pad(flat, 1, mode="edge")
        flat = pick([around[1 + down:around.shape[0] - 1 + down, 1 + across:around.shape[1] - 1 + across]
                     for down in (-1, 0, 1) for across in (-1, 0, 1)])
    return flat


def patches(x, z, width, seed):
    """Macchie larghe circa `width`: un numero fra 0 e 1 per ogni punto."""
    return np.clip(0.5 + noise(x, z, width, seed), 0.0, 1.0)


def along_rim(x, z, every, share, seed):
    """Tacche che vanno dritte verso il centro del campo, una ogni `every` circa lungo il
    bordo: fra 0 e 1, piene dove il rumore supera `share`. Il rumore si legge su un cerchio
    largo quanto il campo."""
    ring = FIELD / 2 / np.maximum(np.hypot(x, z), 1.0)
    return smoothstep(*share, 0.5 + 0.5 * noise(x * ring, z * ring, every, seed))


def south_gorge(x, z, away, to_torrent):
    """La gola a sud: quanta parte della sua discesa e' fatta in ogni punto (0 fuori, 1 sul
    fondo), e quanto ogni punto sta sull'orlo fra il campo e la gola (da 0 a 1)."""
    wobble = GORGE_WOBBLE * noise(x, z, GORGE_WOBBLE_WIDTH, SEED + 10)
    notch = GORGE_NOTCH * smoothstep(*GORGE_NOTCH_SHARE, 0.5 + 0.5 * noise(x, z, GORGE_NOTCH_WIDTH, SEED + 13))
    main, side, half = tube_depth(x, z, SOUTH_GORGE)
    # La linea della gola va da est a ovest: il campo le sta a destra. Quanto si e' dentro,
    # contando dall'orlo verso il campo e da quello di fronte.
    north = side > 0.0
    near = np.minimum(np.where(north, main, 2.0 * half - main) + wobble + notch, away - LIP)
    far = np.where(north, 2.0 * half - main, main) + wobble
    way_out = np.minimum(tube_depth(x, z, SOUTH_EXIT)[0] + wobble, away - LIP)

    def cliff(inside):
        """La parete dalla parte del campo, col ciglio consumato dove cade il torrente."""
        inside = np.maximum(inside, 0.0)
        chute = np.minimum(inside, CHUTE_ROUND_END)
        chute = np.minimum(CHUTE_ROUND * chute * (chute + 2.0 * (inside - chute)) / SOUTH_DEPTH, 1.0)
        return chute + (soft_steps(GORGE_CLIFF, inside) - chute) * smoothstep(*CHUTE_REACH, to_torrent)

    carved = np.maximum(np.minimum(cliff(near), soft_steps(GORGE_FAR_CLIFF, far)),
                        soft_steps(GORGE_FAR_CLIFF, way_out))
    lip = (1.0 - smoothstep(*LIP_CLEAR, -(main + wobble))) * north
    return carved, lip


def stretches(x, z, width, share, seed):
    """Tratti larghi circa `width` che prendono la parte `share` del posto: 1 dentro, 0 fuori,
    col passaggio largo circa BENCH_EDGE."""
    edge = 0.5 * BENCH_EDGE / width
    return smoothstep(1.0 - share - edge, 1.0 - share + edge, patches(x, z, width, seed))


def bench(x, z, room, outside, bay):
    """Il banco dietro le pietre: quanto sale sul fondo in ogni punto, potendo salire al piu'
    `room`. `outside` e' la distanza oltre il bordo, `bay` dice dove sono le rientranze."""
    breach = along_rim(x, z, BREACH_EVERY, BREACH_SHARE, SEED + 14)
    full = (np.clip(room - BENCH_ROOM, 0.0, BENCH_HEIGHT) * (1.0 - BAY_DROP * bay)
            * (1.0 - (1.0 - BREACH) * breach))
    first = 1.0 - (1.0 - BENCH_STEP) * stretches(x, z, BENCH_LOW_WIDTH, BENCH_LOW_SHARE, SEED + 15)
    start = (BENCH_START[0] + (BENCH_START[1] - BENCH_START[0]) * patches(x, z, BENCH_START_WIDTH, SEED + 12)
             + BAY_PUSH * bay)
    least, most, width = BENCH_TREAD
    second = start + BENCH_RISER + least + (most - least) * patches(x, z, width, SEED + 16)
    return full * (first * smoothstep(start, start + BENCH_RISER, outside)
                   + (1.0 - first) * smoothstep(second, second + BENCH_RISER, outside))


def rim_relief(x, z, plain, ceiling, reach, to_torrent, outside, box):
    """Quanto la roccia attorno al campo sta sopra (o, nella gola a sud, sotto) il fondo
    `plain`: zero dentro il bordo. `ceiling` e' il limite della camera (eye_ceiling) e `reach`
    fin dove arriva; `outside` e' la distanza oltre il bordo, `box` quella dal riquadro che
    contiene il campo. Restituisce anche quanto ogni punto sta sull'orlo della gola a sud."""
    away = outside + BORDER_RADIUS
    carved, lip = south_gorge(x, z, away, to_torrent)
    # Fin dove si puo' salire: il limite della camera, meno lo spazio. Dove la camera non
    # arriva vale quello dei punti piu' vicini in cui arriva; sull'orlo della gola, niente.
    slack = CEILING_SLACK + (FAR_SLACK - CEILING_SLACK) * smoothstep(*FAR_SLACK_FROM, away)
    room = (spread_out(ceiling, math.ceil((WALL_GAP + BUTTRESS + WALL_RAMP) / CELL) + 2, plain + GREAT_WALL[0][1])
            - slack - plain) * (1.0 - lip)
    # La parete a gradoni: il limite, meno le rientranze, portato sulle cenge.
    bay = smoothstep(*RECESS_SHARE[:2], noise(x, z, RECESS_WIDTH, SEED + 2))
    sharp = stretches(x, z, RECESS_WIDTH, RECESS_SHARE[2], SEED + 2)
    recess = RECESS * bay * smoothstep(*RECESS_FROM, away) * (1.0 - smoothstep(*RECESS_END, away))
    wobble = TERRACE_WOBBLE * noise(x, z, TERRACE_WOBBLE_WIDTH, SEED + 11)
    held = BENCH_HEIGHT * (1.0 - smoothstep(*WALL_FROM, away))
    wall = stepped(plain + room - recess - wobble - held, TERRACE_RISES, TERRACE_FROM) + wobble
    rise = (np.maximum(wall - plain, stepped(bench(x, z, room, outside, sharp), BENCH_RISES, 0.0))
            * smoothstep(BENCH_START[0], BENCH_START[0] + BENCH_RISER, outside))
    # Le grandi pareti: dal loro piede la roccia sale, senza scalino, fino alle loro quote.
    buttress = BUTTRESS * patches(x, z, BUTTRESS_WIDTH, SEED + 1)
    past = np.minimum(away - reach - WALL_GAP, box - WALL_BOX_CLEAR) - buttress
    rise = rise + (soft_steps(GREAT_WALL, past) - rise) * smoothstep(0.0, WALL_RAMP, past)
    # La gola del torrente a nord: dove esce dalla parete il fondo resta piatto.
    rise = rise * np.where(z < 0.0, smoothstep(*GORGE, to_torrent), 1.0)
    # La gola a sud, scavata dentro tutto il resto.
    return rise * (1.0 - carved) - SOUTH_DEPTH * carved, lip


def spread_out(table, cells, rest):
    """La tabella con i suoi vuoti (infinito) riempiti dal piu' basso dei valori vicini, per
    `cells` celle tutt'attorno; cio' che resta vuoto piu' in la' vale `rest`."""
    filled = table.astype(float)
    for _ in range(cells):
        around = np.pad(filled, 1, constant_values=np.inf)
        near = np.minimum.reduce([around[1 + down:around.shape[0] - 1 + down, 1 + across:around.shape[1] - 1 + across]
                                  for down in (-1, 0, 1) for across in (-1, 0, 1)])
        filled = np.where(np.isfinite(filled), filled, near)
    return np.where(np.isfinite(filled), filled, rest)


def sand_surround(x, z, to_torrent, outside):
    """Il rilievo che la sabbia ha attorno al campo (vedi SAND_WALL): quanto sta sopra o sotto
    il fondo, zero dentro il bordo. Non e' quello che si disegna."""
    uneven = sum(size * noise(x, z, width, SEED + 1 + number) for number, (size, width) in enumerate(SAND_UNEVEN))
    reach = np.maximum(outside + uneven * smoothstep(*SAND_UNEVEN_FROM, outside), 0.0)
    wall = (soft_steps(SAND_WALL, reach)
            * (SAND_SIDE_WALL + (1.0 - SAND_SIDE_WALL) * smoothstep(*SAND_NORTH_WALL_FROM, z))
            * smoothstep(*SAND_GORGE, to_torrent))
    end = (SAND_WALLS_END + SAND_WALLS_END_FLARE * np.maximum(np.abs(x) - FIELD / 2, 0.0)
           + SAND_WALLS_END_WOBBLE * noise(x, z, SAND_WALLS_END_WOBBLE_WIDTH, SEED + 3))
    southern = smoothstep(end - SAND_WALLS_END_WIDTH / 2, end + SAND_WALLS_END_WIDTH / 2, z)
    return wall * (1.0 - southern) + soft_steps(SAND_DESCENT, reach) * southern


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
    # Il fondo senza niente attorno, e sopra la roccia che la camera permette.
    plain = floor_height(x, z, torrent) - torrent_bed(x, z, to_torrent, ford_width)
    to_border = polyline_distance(x, z, border, closed=True)
    inside = inside_polygon(x, z, border)
    # Chi viene inquadrato sta dentro la linea dove ci si ferma (e una cella piu' in la':
    # la linea passa fra un punto e l'altro delle altezze).
    standing = inside & (to_border >= BORDER_RADIUS - CELL * math.sqrt(0.5))
    views = ceiling_views()
    ceiling = eye_ceiling(plain, rect, CELL, standing, views, EYE_MARGIN, MAX_FIELD_OBSTACLE)
    west, north = np.min(border, axis=0)
    east, south = np.max(border, axis=0)
    box = np.hypot(np.maximum(np.maximum(west - x, x - east), 0.0),
                   np.maximum(np.maximum(north - z, z - south), 0.0))
    # L'occhio piu' lontano arriva fin li', contando da dove ci si ferma (e mezza cella in
    # piu': chi viene inquadrato puo' stare una cella oltre la linea).
    reach = eye_reach(views, CELL)[-1][0] + CELL
    relief, lip = rim_relief(x, z, plain, ceiling, reach, to_torrent, np.where(inside, 0.0, to_border), box)
    height = plain + relief

    obstacles = [
        Obstacle("border", border, BORDER_RADIUS, BORDER_HEIGHT, closed=True, stops_shots=True,
                 name="il bordo"),
        Obstacle("water", torrent, TORRENT_RADIUS, 0.0, closed=False, stops_shots=False,
                 name="il torrente"),
        Obstacle("rock", smooth_curve(LOW_WALL, CURVE_STEP), LOW_WALL_RADIUS, LOW_WALL_HEIGHT,
                 closed=False, stops_shots=True, role="wall", name="la parete bassa"),
    ]
    for name, points, radius, tall in BOULDERS:
        obstacles.append(Obstacle("rock", points, radius, tall, closed=False, stops_shots=True,
                                  role="boulders", name=name))

    height = height.astype(np.float32)
    rng = np.random.default_rng(ROCK_SEED)
    shapes = [rock_blocks(blocks, rng, ROCK_SINK, ROCK_LEAN, ROCK_JITTER)
              for _name, blocks in ROCK_SHAPES]
    # Le pietre del bordo stanno sotto il limite della camera, e sull'orlo della gola piu'
    # in basso ancora: li' si deve vedere il vuoto.
    rocks = place_rocks(ROCK_LAYOUT, shapes, height, rect, CELL, obstacles,
                        np.minimum(ceiling, np.where(lip > 0.5, plain + LIP_ROCK_HEIGHT, np.inf)))
    light = bake_light(height, rect, CELL, SHADOW_REACH, SHADOW_SOFT, SHADOW_SPREAD, CORNER_SPANS, CORNER_GAIN)
    light = shade_rocks(light, height, rect, CELL, LIGHT_DETAIL, shapes, rocks, ROCK_RASTER,
                        SHADOW_REACH, SHADOW_SOFT,
                        ROCK_CONTACT, ROCK_CONTACT_SPAN, SHADE_CEILING)
    # La sabbia non guarda la roccia che c'e' attorno al campo ma un rilievo suo, fisso:
    # cosi' quella del campo non cambia quando si ritocca il contorno.
    sandy = (plain + sand_surround(x, z, to_torrent, np.where(inside, 0.0, to_border))).astype(np.float32)
    mask = materials(x, z, sandy, torrent, to_torrent, border,
                     [o for o in obstacles if o.kind == "rock"])
    sheet = draw_sheet(PROP_KINDS, {**PROP_STYLE, "colors": prop_colors()}, PROP_SEED)
    reaches = [float(np.hypot(*shape_vertices(blocks)[:, (0, 2)].T).max()) for blocks in shapes]
    props = place_props(
        PropLayout(
            seed=PROP_SEED, scale=PROP_SCALE, mirror=[kind["mirror"] for kind in PROP_KINDS],
            low=MAX_DECOR, start_clear=PROP_START_CLEAR, ford_clear=PROP_FORD_CLEAR,
            water_clear=PROP_WATER_CLEAR, rock_clear=PROP_ROCK_CLEAR,
            stone_clear=PROP_STONE_CLEAR, border_clear=PROP_BORDER_CLEAR, spacing=PROP_SPACING,
            window=PROP_WINDOW, most=PROP_MOST, clump_every=PROP_CLUMP_EVERY,
            clump_jitter=PROP_CLUMP_JITTER, clump_radius=PROP_CLUMP_RADIUS, bank=PROP_BANK,
            bank_every=PROP_BANK_EVERY, foot=PROP_FOOT, habitats=PROP_HABITATS, sites=PROP_SITES, tries=PROP_TRIES),
        sheet.tall, height, rect, CELL, mask, obstacles, [GUADO_NORD, GUADO_SUD], ford_width,
        START, [(rock[0], rock[1], reaches[rock[4]] * rock[3]) for rock in rocks])

    return MapBuild(name="canyon", rect=rect, cell=CELL, height=height,
                    obstacles=obstacles, start=START, fords=[GUADO_NORD, GUADO_SUD],
                    ford_width=ford_width, rock_shapes=shapes, rocks=rocks, props=props,
                    prop_sheet=sheet, prop_sway=[kind["sway"] for kind in PROP_KINDS],
                    prop_look={**PROP_LOOK, "shade_ceiling": SHADE_CEILING, **FOG},
                    prop_shadow_look={**PROP_SHADOW_LOOK, **FOG}, light=light, mask=mask,
                    max_prop_luma=MAX_PROP_LUMA, max_prop_saturation=MAX_PROP_SATURATION,
                    prop_ink_luma=PROP_INK_LUMA,
                    moods=MOODS, default_mood=DEFAULT_MOOD, max_ground_luma=MAX_GROUND_LUMA,
                    max_ground_saturation=MAX_GROUND_SATURATION, look=TERRAIN_LOOK,
                    water=WaterBuild(
                        look=WATER_LOOK, bed=(TORRENT_DEPTH, FORD_DEPTH),
                        drop=(WATER_DROP, FORD_WATER_DROP), half_width=TORRENT_RADIUS + WATER_OVERLAP,
                        ford_ramp=FORD_RAMP, step=WATER_STEP, source=WATER_SOURCE,
                        fall_slope=WATER_FALL_SLOPE, froth=WATER_FROTH,
                        fall_smooth=WATER_FALL_SMOOTH),
                    chunk_cells=CHUNK_CELLS, full_detail_margin=FULL_DETAIL_MARGIN,
                    half_detail_margin=HALF_DETAIL_MARGIN)
