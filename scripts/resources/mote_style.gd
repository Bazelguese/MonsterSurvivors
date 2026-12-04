class_name MoteStyle
extends Resource
## Come sono le particelle che salgono attorno al mostro scelto in Focus, per
## un elemento (chiesto da Davide il 2026-12-03): braci per il Fuoco, bolle per
## l'Acqua, sassolini per la Terra, foglie per la Natura... Vive dentro
## data/config/sparkles.tres.

enum Shape { DOT, EMBER, BUBBLE, PEBBLE, LEAF, WISP, SPARK, GLINT, SMOKE }

## L'elemento a cui vale questo stile.
@export var type: TypeData
@export var shape: Shape = Shape.DOT
@export var color: Color = Color.WHITE
## Grandezza in pixel.
@export_range(0.5, 30.0, 0.1) var size: float = 4.0
## Quanto salgono al secondo (unità; sotto zero scendono) e quanto ondeggiano
## di lato (unità) e quante volte al secondo.
@export_range(-5.0, 5.0, 0.01) var rise: float = 0.3
@export_range(0.0, 3.0, 0.01) var sway: float = 0.0
@export_range(0.0, 5.0, 0.05) var sway_hz: float = 0.5
## Quanto vive ognuna (secondi veri) e quanto gira su se stessa (giri al secondo).
@export_range(0.2, 10.0, 0.1) var lifetime: float = 2.0
@export_range(0.0, 5.0, 0.05) var spin: float = 0.0
