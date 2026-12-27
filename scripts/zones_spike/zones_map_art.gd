class_name ZonesMapArt
extends Resource
## Le miniature dei luoghi, per la strada della fine della partita (EndRoad): le scrive tools/moor_map.py, non si ritoccano a mano.

@export var lair: Texture2D
## I luoghi, nell'ordine di StrongholdData.Landmark: dei nemici, e liberi.
@export var held: Array[Texture2D] = []
@export var free: Array[Texture2D] = []
## Per ognuno: il centro della zolla nell'immagine (x, y) e quanto è larga la zolla (z).
@export var lair_middle: Vector3 = Vector3.ONE
@export var middles: PackedVector3Array = PackedVector3Array()
