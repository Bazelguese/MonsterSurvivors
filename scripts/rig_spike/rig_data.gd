class_name RigData
extends Resource
## PROVA: un mostro con lo scheletro. I pezzi del disegno, le ossa, quanto ogni punto segue
## ogni osso, e i movimenti. Lo scrive tools/rig_bake.py: non si ritocca a mano.
## Le misure sono in pixel dello sprite di partenza (x a destra, y in giù).

@export var atlas: Texture2D
## Lato dello sprite di partenza: diventa alto quanto la figura.
@export var picture_size: float = 256.0
@export var bone_names: PackedStringArray
## Da chi dipende ogni osso (-1 = da nessuno; viene sempre prima di chi dipende da lui).
@export var bone_parents: PackedInt32Array
## Per ogni osso: dove gira e dove finisce.
@export var bone_pivots: PackedVector2Array
## Quattro numeri per zampa: coscia, gamba, piede, e da che parte piega il ginocchio (+1 = verso il muso).
@export var legs: PackedInt32Array
## Quattro numeri per osso morbido: quale, quanto resta indietro, molla, freno.
@export var loose: PackedFloat32Array
## I punti: x, y e a che strato stanno (0 = il più lontano).
@export var points: PackedVector3Array
@export var uvs: PackedVector2Array
@export var point_bones: PackedInt32Array
@export var point_weights: PackedFloat32Array
@export var triangles: PackedInt32Array
## Quale movimento per ogni momento: stand, go, hit, hurt e, per chi ce l'ha, run.
@export var roles: Dictionary
## Sta sospeso da terra.
@export var floats: bool = false
## nome -> {seconds, loop, stride (pixel a ciclo), beats (solo l'attacco: quando scatta, quando
## colpisce, quando si stacca, quando e' tornato; altezza del salto di andata e di ritorno), tracks: {"osso.canale": valori a passo costante}}.
@export var clips: Dictionary
