class_name TamerModelConfig
extends Resource
## Il domatore in 3D: come si muove, come prende luce, com'è fatta la sua ombra.
## I valori veri sono in data/config/tamer_model.tres. Forme, tessuto e movimenti
## stanno invece nel forno (tools/tamer_model.py).

@export_group("Movimenti")
## I movimenti che si ripetono; gli altri si fermano sull'ultima posa.
@export var looping: Array[StringName] = []
## Quelli che, finiti, lasciano il posto a fermo o corsa ("a terra" no: ci resta).
@export var passing: Array[StringName] = []
## La corsa è disegnata per questa velocità: più piano, passi più lenti.
@export var run_speed: float = 6.0
@export var run_slowest: float = 0.55
## Sotto questa velocità sta fermo.
@export var still_speed: float = 0.4
## Secondi per passare da un movimento all'altro; il colpo entra di scatto.
@export var blend_seconds: float = 0.14
@export var hit_blend_seconds: float = 0.03
## Quanto in fretta si gira verso dove cammina (gradi al secondo).
@export var turn_degrees_per_second: float = 720.0

@export_group("Luce")
## Da dove arriva, vista da chi guarda: x destra, y alto, z verso la camera.
@export var light_from: Vector3 = Vector3(-0.45, 0.75, 0.5)
## Tre toni: colore di ognuno, dove si passa al successivo (0-1) e quanto è
## morbido il passaggio (poco = cartone animato).
@export var tone_dark: Color = Color.WHITE
@export var tone_middle: Color = Color.WHITE
@export var tone_light: Color = Color.WHITE
@export_range(0.0, 1.0, 0.01) var step_low: float = 0.4
@export_range(0.0, 1.0, 0.01) var step_high: float = 0.7
@export_range(0.01, 0.5, 0.01) var step_soft: float = 0.02
## Luce di bordo: il filo chiaro che stacca la figura dal fondo.
@export var rim_color: Color = Color.WHITE
@export_range(0.0, 2.0, 0.01) var rim_strength: float = 0.0
@export_range(0.0, 1.0, 0.01) var rim_from: float = 0.7
@export var rim_direction: Vector3 = Vector3(0.5, 0.8, -0.2)
@export var hit_color: Color = Color.WHITE
@export var hit_flash_seconds: float = 0.12

@export_group("Contorno")
@export var outline_color: Color = Color.BLACK
## In pixel dello schermo; 0 = niente contorno.
@export_range(0.0, 6.0, 0.1) var outline_pixels: float = 0.0
