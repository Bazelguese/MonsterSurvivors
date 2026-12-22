class_name MapLimits
extends Resource
## I limiti della mappa: i numeri che usano solo i controlli della vetrina
## (scripts/ui/map_checks_*.gd) e la sua camera. Il gioco non li legge. I valori li
## scrive il forno delle mappe (tools/map_bake.py) in data/maps/<mappa>_limits.tres.

## Lo sfondo non deve rubare la scena: i limiti di luminosità e di
## saturazione medie del terreno a schermo, senza figure.
@export var max_ground_luma: float = 0.0
@export var max_ground_saturation: float = 0.0
## Quanto le creature possono risaltare di meno che sul pavimento della partita di oggi
## (scenes/arena.tscn): differenza di luminosità col terreno, da 0 a 1.
@export var contrast_slack: float = 0.0
## Sono sfondo, più scuri e meno colorati delle creature: per ogni disegno e ogni
## atmosfera, luminosità e saturazione medie (pixel pieni, tinti come al sole) restano
## sotto questi limiti. Un pixel più scuro di prop_ink_luma è contorno e non si conta.
@export var max_prop_luma: float = 0.0
@export var max_prop_saturation: float = 0.0
@export var prop_ink_luma: float = 0.0
## Le misure della ricetta con cui la mappa è stata sfornata.
@export var max_walk_slope_degrees: float = 0.0
@export var max_screen_drop: float = 0.0
@export var max_field_obstacle_height: float = 0.0
@export var max_decor_height: float = 0.0
## Quanto la camera sta sopra il terreno e le rocce che ha sotto, almeno (unità).
@export var view_clearance: float = 0.0
## La camera della partita, che gira tutto attorno: da ogni punto in cui ci si ferma
## lungo il bordo (uno ogni view_step unità), in view_directions direzioni e in ogni
## vista, l'occhio sta almeno eye_margin sopra terreno e rocce del bordo. Dove sta più
## basso di max_field_obstacle_height + eye_margin lo alza il gioco, e lì terreno e rocce
## non superano max_field_obstacle_height. Lo prova il forno (tools/map_view_checks.py); eye_margin è il ground_margin di data/config/free_camera.tres.
@export var eye_margin: float = 0.0
@export var view_directions: int = 0
@export var view_step: float = 0.0
## Il bordo di roccia: fra dove ci si ferma e la roccia al massimo questo spazio,
## guardando ogni border_check_step unità di bordo.
@export var max_border_gap: float = 0.0
@export var border_check_step: float = 0.0
## Dove il bordo non è roccia, apposta: l'orlo in cui il terreno cade (a
## border_fall_probe unità oltre il bordo è più basso di almeno border_fall), e le
## due bocche del torrente, dove entra e dove esce (l'acqua, e border_water_margin unità da ogni parte).
@export var border_fall_probe: float = 0.0
@export var border_fall: float = 0.0
@export var border_water_margin: float = 0.0
## Quanto può essere larga, al massimo, una bocca del torrente.
@export var max_mouth_width: float = 0.0
