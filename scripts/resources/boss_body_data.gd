class_name BossBodyData
extends Resource
## Il corpo in 3D di un boss, col suo nome e il suo ritratto: chi è, mentre BossData dice quanto è
## forte. Più boss possono avere lo stesso corpo. Un file .tres per corpo in data/bosses/bodies/.

@export var display_name: String = ""
## Il nome in mezzo a una frase ("Il boss è l'ultimo domatore").
@export var name_inside: String = ""
## La scena col suo BossModel, per il duello.
@export var duel_scene: PackedScene
## Quanto è alto, in unità: la misura per inquadrature, anelli e scritte.
@export var height: float = 6.4
## Intero, senza sfondo.
@export var portrait: Texture2D
## Quanto si schiaccia, si piega e viene spinto rispetto a uno sprite (0 = mai).
@export_range(0.0, 1.0, 0.05) var give: float = 0.35
## Un colpo nuovo lo piega di nuovo solo se dall'ultimo sono passati tanti secondi.
@export var hit_rest_seconds: float = 0.4

@export_group("La sua fine")
## Quanto dura, da quando comincia a cadere a quando si spengono gli occhi del volto.
@export var end_seconds: float = 5.9
## Quando ogni braccio cede e batte a terra.
@export var end_beats: PackedFloat32Array = PackedFloat32Array()


var _silhouette: Texture2D


## Il ritratto di chi non si sa ancora chi è: tutto nero.
func silhouette() -> Texture2D:
	if _silhouette == null and portrait != null:
		var image: Image = portrait.get_image()
		image.convert(Image.FORMAT_RGBA8)
		for y: int in image.get_height():
			for x: int in image.get_width():
				image.set_pixel(x, y, Color(0.0, 0.0, 0.0, image.get_pixel(x, y).a))
		_silhouette = ImageTexture.create_from_image(image)
	return _silhouette
