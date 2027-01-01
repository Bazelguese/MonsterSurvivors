class_name DuskConfig
extends Resource
## Il tramonto dietro al titolo e al caricamento (DuskBackdrop): dov'è il terreno e quali sagome ci stanno.

## Dove poggia il terreno.
@export var ground: float = 0.0
@export var props: Array[Texture2D] = []
## Quale disegno, dove (centro e piedi) e quanto è alto.
@export var prop_kinds: PackedInt32Array = PackedInt32Array()
@export var prop_places: PackedVector3Array = PackedVector3Array()
