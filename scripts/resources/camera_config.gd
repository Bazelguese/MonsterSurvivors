class_name CameraConfig
extends Resource
## Impostazioni della camera: angolo e distanza stanno solo qui.
## I valori veri sono in data/config/camera.tres.

## Inclinazione verso il basso: 90 = dall'alto a piombo, 0 = orizzontale.
@export_range(10.0, 90.0, 0.5, "degrees") var tilt_degrees: float = 0.0
## Distanza della camera dal punto che guarda (i piedi del domatore).
@export_range(1.0, 100.0, 0.1) var distance: float = 0.0
## Apertura verticale dell'obiettivo: più è alta, più si vede.
@export_range(1.0, 120.0, 0.5, "degrees") var fov_degrees: float = 0.0
