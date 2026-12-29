class_name NeckMap
extends Resource
## Dove passa il cappio di "Al guinzaglio" nel disegno di ogni mostro, per ogni stadio: attorno al collo, o al punto
## più stretto di chi il collo non ce l'ha. Un file: data/config/necks.tres. Uno stadio nuovo deve averlo.

## Nome del disegno (senza .png) → dove sta il mezzo del cappio, da sinistra e dall'alto (parti del disegno), quanto è
## largo (parte del lato) e di quanti gradi è inclinato (0 = in piano, più di zero = scende a destra).
@export var necks: Dictionary[String, Vector4] = {}


func has_neck(picture: Texture2D) -> bool:
	return picture != null and necks.has(_name_of(picture))


func neck_of(picture: Texture2D) -> Vector4:
	return necks.get(_name_of(picture), Vector4(0.5, 0.5, 0.3, 0.0)) if picture != null else Vector4(0.5, 0.5, 0.3, 0.0)


func _name_of(picture: Texture2D) -> String:
	return picture.resource_path.get_file().get_basename()
