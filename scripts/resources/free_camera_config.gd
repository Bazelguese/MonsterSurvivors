class_name FreeCameraConfig
extends Resource
## Numeri della telecamera libera (docs/PIANO_RILIEVO.md, passo C1).
## I valori veri sono in data/config/free_camera_wide.tres, per tutte le mappe: si guarda più in
## basso e più dall'alto (Davide: brughiera e arena il 2026-12-26, canyon il 2026-12-27). Lo legge
## anche il forno delle mappe; il contorno del canyon resta disegnato per 35-50 gradi
## (CONTOUR_TILTS in tools/map_view.py), e sotto i 28 circa contro il bordo la telecamera si alza.

## Gradi di rotazione per ogni pixel di mouse, di lato e in su/giù.
@export_range(0.01, 1.0, 0.01) var turn_per_pixel: float = 0.0
@export_range(0.01, 1.0, 0.01) var tilt_per_pixel: float = 0.0
## Inclinazione permessa (90 = dall'alto a piombo) e quella di partenza.
@export_range(10.0, 90.0, 0.5, "degrees") var tilt_min: float = 0.0
@export_range(10.0, 90.0, 0.5, "degrees") var tilt_max: float = 0.0
@export_range(10.0, 90.0, 0.5, "degrees") var tilt_start: float = 0.0
## Le inclinazioni fra cui lo schermo conta per le regole: dove nascono i nemici, chi prende
## l'All-Out, chi è inquadrato. Guardando più in basso o più dall'alto valgono questi limiti,
## così lo sguardo non rende la partita più facile o più difficile.
@export_range(10.0, 90.0, 0.5, "degrees") var rules_tilt_min: float = 10.0
@export_range(10.0, 90.0, 0.5, "degrees") var rules_tilt_max: float = 90.0
## Ogni quanti gradi si dice all'orda che cosa si inquadra.
@export_range(0.1, 45.0, 0.1, "degrees") var view_step: float = 0.0
## Se si parte girando solo col tasto destro premuto (T cambia maniera).
@export var hold_to_turn: bool = false
## Per quanti secondi resta la scritta che spiega i comandi.
@export var hint_seconds: float = 0.0

## Quanto in fretta si abbassa e si gira da sola quando c'è qualcosa da guardare più in là (al secondo).
@export var lead_speed: float = 1.8

@export_group("Colline")
## Quanto in fretta la camera segue la quota del terreno che guarda (al secondo).
@export var height_follow: float = 0.0
## Quanto sta almeno sopra il terreno, e sopra le rocce di una mappa, in unità.
@export var ground_margin: float = 0.0
## Quanto in fretta si alza e si abbassa quando passa sopra le rocce di una mappa (al secondo);
## 0 o meno = subito, senza dolcezza.
@export var roof_follow: float = 0.0
