class_name FreeCameraConfig
extends Resource
## Numeri della telecamera libera di prova (docs/PIANO_MAPPA3D.md, passo T1).
## I valori veri sono in data/config/free_camera.tres.

## Gradi di rotazione per ogni pixel di mouse, di lato e in su/giù.
@export_range(0.01, 1.0, 0.01) var turn_per_pixel: float = 0.0
@export_range(0.01, 1.0, 0.01) var tilt_per_pixel: float = 0.0
## Inclinazione permessa (90 = dall'alto a piombo) e quella di partenza.
@export_range(10.0, 90.0, 0.5, "degrees") var tilt_min: float = 0.0
@export_range(10.0, 90.0, 0.5, "degrees") var tilt_max: float = 0.0
@export_range(10.0, 90.0, 0.5, "degrees") var tilt_start: float = 0.0
## Ogni quanti gradi si dice all'orda che cosa si inquadra.
@export_range(0.1, 45.0, 0.1, "degrees") var view_step: float = 0.0
