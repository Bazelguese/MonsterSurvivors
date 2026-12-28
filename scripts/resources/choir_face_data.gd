class_name ChoirFaceData
extends Resource
## Il volto grande del Coro: dove sta ogni maschera, quanto è in luce e chi si volta in ogni volto
## (ChoirModel.Look, nello stesso ordine: gli elenchi le hanno in fila; le disegna tools/choir_looks.py). Lo scrive tools/choir_model.py: non si
## ritocca a mano. Misure con il volto alto 1.

## La misura di riferimento, e quante volte tanto è alta ognuna: grandi sulla pelle, piccole lungo i tratti.
@export var size: float = 0.07
@export var sizes: PackedFloat32Array = PackedFloat32Array()
## Quanto è avanti il piano su cui è disegnato il volto: da lì si contano gli spostamenti verso chi guarda.
@export var middle: float = 0.17
## Quante sono, e dove stanno (di lato e in alto).
@export var count: int = 0
@export var cells: PackedVector2Array = PackedVector2Array()
## Quanto è avanti, verso dove guarda la pelle in quel punto, quanta luce prende (sopra 1 è un dente: 1 + quanto è
## chiaro), e se mostra la faccia (1)
## o si volta e lascia il buio (0).
@export var depths: PackedFloat32Array = PackedFloat32Array()
@export var normals: PackedVector3Array = PackedVector3Array()
@export var lights: PackedFloat32Array = PackedFloat32Array()
@export var shown: PackedFloat32Array = PackedFloat32Array()
## Quanto scende ognuna quando la mandibola cade (0-1).
@export var jaws: PackedFloat32Array = PackedFloat32Array()
## Gli occhi, due per volto: dove sta la pupilla e quanto è avanti, mezza larghezza e altezza del buco (zero = non ne ha), e
## quanto è grande la pupilla.
@export var eyes: PackedVector3Array = PackedVector3Array()
@export var eye_halves: PackedVector2Array = PackedVector2Array()
@export var pupils: PackedFloat32Array = PackedFloat32Array()
## Dove le mani si aggrappano all'orlo del cappuccio, da dentro: a due a due, la cresta e la stoffa appena dentro.
@export var holds: PackedVector3Array = PackedVector3Array()
