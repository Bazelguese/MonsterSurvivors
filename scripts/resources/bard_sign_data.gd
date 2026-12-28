class_name BardSignData
extends Resource
## Il segno di una linea di mostri sulla Bardatura, la bestia da sella: testa, criniera, dorso e coda, e il
## colore della luce che la riempie. Lo scrive tools/bard_model.py in data/bard/ (non si ritocca a mano).

## Il nome del file del mostro in data/monsters/, senza .tres.
@export var line: StringName = &""
@export var title: String = ""
@export var model: PackedScene
@export var cloth: Texture2D
## La luce, dal buio al chiaro (cinque colori).
@export var light: PackedColorArray = PackedColorArray()
## Quanto sono accesi gli occhi della testiera (0 = spenti: la medusa ha il suo).
@export_range(0.0, 1.0) var eyes: float = 1.0
## Quanto è grande nei tre stadi del mostro.
@export var growth: Vector3 = Vector3(0.62, 0.8, 1.0)
