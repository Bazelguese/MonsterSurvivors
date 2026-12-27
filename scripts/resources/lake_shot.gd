class_name LakeShot
extends Resource
## Un'inquadratura del lago delle domande: da dove a dove va la camera, che all'inizio si muove e poi quasi
## si ferma ad aspettare chi risponde, e dove stanno le scritte perché non coprano chi si vede.

@export var eye_from: Vector3 = Vector3(0.0, 1.0, 6.0)
@export var eye_to: Vector3 = Vector3(0.0, 1.0, 5.0)
@export var look_from: Vector3 = Vector3(0.0, 1.0, 0.0)
@export var look_to: Vector3 = Vector3(0.0, 1.0, 0.0)
@export_range(10.0, 90.0, 0.5, "degrees") var fov_from: float = 40.0
@export_range(10.0, 90.0, 0.5, "degrees") var fov_to: float = 40.0
## In quanto tempo fa quasi due terzi della strada.
@export var seconds: float = 6.0
## Quanto ci mette la scena a uscire dal buio.
@export var open_seconds: float = 0.7
## Quanto si guarda e basta, prima che arrivino le parole.
@export var words_after: float = 0.6
@export_group("Scritte")
## Il centro della frase (la prima riga) e quanto può essere larga.
@export var text_at: Vector2 = Vector2(960.0, 800.0)
@export var text_width: float = 900.0
## Il centro della riga delle risposte, e quanto stanno larghe al più.
@export var answers_at: Vector2 = Vector2(960.0, 1032.0)
@export var answers_width: float = 1780.0
