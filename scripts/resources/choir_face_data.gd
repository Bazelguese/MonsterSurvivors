class_name ChoirFaceData
extends Resource
## Il volto grande del Coro: dove sta ogni maschera, quanto è in luce e chi si volta in ogni espressione
## (calmo, spalancato, sorride: gli elenchi le hanno in fila). Lo scrive tools/choir_model.py: non si
## ritocca a mano. Misure con il volto alto 1.

## Quanto è alta una maschera.
@export var size: float = 0.07
## Quante sono, e dove stanno (di lato e in alto).
@export var count: int = 0
@export var cells: PackedVector2Array = PackedVector2Array()
## Quanto è avanti, verso dove guarda la pelle in quel punto, quanta luce prende, e se mostra la faccia (1)
## o si volta e lascia il buio (0).
@export var depths: PackedFloat32Array = PackedFloat32Array()
@export var normals: PackedVector3Array = PackedVector3Array()
@export var lights: PackedFloat32Array = PackedFloat32Array()
@export var shown: PackedFloat32Array = PackedFloat32Array()
## Il centro di un occhio, e quanto è avanti.
@export var eye_at: Vector2 = Vector2(0.15, 0.08)
@export var eye_depth: float = 0.1
