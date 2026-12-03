class_name EyeMap
extends Resource
## Gli occhi di tutti gli sprite dei mostri (uno SpriteEyes per sprite). Si
## cercano dall'immagine dello sprite, così valgono per qualunque nemico la
## usi: orda, élite e boss. I valori veri sono in data/config/eyes.tres.

@export var sprites: Array[SpriteEyes] = []


## Gli occhi di uno sprite (vuoto se non è segnato).
func eyes_for(texture: Texture2D) -> PackedVector3Array:
	if texture == null:
		return PackedVector3Array()
	for entry: SpriteEyes in sprites:
		if entry.sprite == texture or (entry.sprite != null and entry.sprite.resource_path == texture.resource_path):
			return entry.eyes
	return PackedVector3Array()
