class_name RigData
extends Resource
## Lo scheletro di un mostro. I pezzi del disegno, le ossa, quanto ogni punto segue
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
## Quale movimento per ogni momento: stand, go, run (fermo e in cammino), hit, leap, cast, place,
## call, help (le coreografie del duello), hurt, dodge, hop, fall, rise. Chi non ne ha uno usa gli altri.
## Per la partita: gallop (il passo veloce), dig (segue il domatore mezzo sepolto), slide (scivolando lascia la bava).
@export var roles: Dictionary
## Il disegno guarda a destra: le ossa sono scritte allo specchio, col muso a sinistra come tutte.
@export var flipped: bool = false
## Sta sospeso da terra.
@export var floats: bool = false
## nome -> {seconds, loop, stride (pixel a ciclo), beats, tracks: {"osso.canale": valori a passo costante}}.
## beats = i passaggi del movimento, in secondi, che chi lo usa stira sui tempi del duello. hit, leap,
## cast e place: carico, colpisce, si stacca, e' tornato; call: e' su, comincia a scendere; help:
## raccolto, si raddrizza; dodge: e' via, e' tornato; hop e fall: tocca terra.
@export var clips: Dictionary
