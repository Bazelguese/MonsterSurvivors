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

@export_group("I suoi attacchi")
## Quelli che ha solo lui, dopo quelli della creatura che c'è nei numeri.
@export var attacks: Array[BossAttackData] = []
## Una spazzata prende tutti, domatore e mostri: che parte del danno fa a ognuno, con 1, 2, 3... mostri
## in campo all'inizio del duello (oltre l'ultimo vale l'ultimo; vuoto = va solo sul bersaglio).
@export var sweep_shares: PackedFloat32Array = PackedFloat32Array()
## In quanto la sua mano passa dal primo all'ultimo, e quanta strada (unità) la fa già il gesto.
@export var sweep_seconds: float = 0.17
@export var sweep_carry: float = 3.0
## Come incassa chi viene colpito, per ogni gesto (vuoto = come sempre).
@export var victims: Array[DuelReaction] = []
## Le schegge che saltano da terra: quante per un colpo, di che colore.
@export var rubble_count: int = 16
@export var rubble_color: Color = Color(0.3, 0.22, 0.45)
## La presa: quanto si stringe chi è in mano.
@export var squeeze: Vector2 = Vector2(0.8, 1.08)
## A che altezza arriva la mano, per ogni gesto (BossAttackData.Gesture).
@export var blow_heights: PackedFloat32Array = PackedFloat32Array()
## Quanto resta giù una mano prima che parta l'altra, in una raffica.
@export var blow_hold: float = 0.06
## Da lontano, in che parte del volo (dalla fine) il colpo scatta via.
@export_range(0.0, 1.0, 0.05) var cast_share: float = 0.5
## Per quanto resta con la mano a terra, finito l'attacco, prima di tornare al suo posto.
## Con alarm_back di duel_stage.tres deve stare in prepare_seconds: il duello non lo aspetta.
@export var recover_seconds: float = 0.22
## Quanto resta accesa la massa mentre si carica (0-1).
@export_range(0.0, 1.0, 0.05) var charged_glow: float = 0.7

@export_group("La sua fine")
## Quanto dura, da quando comincia a cadere a quando si spengono gli occhi del volto.
@export var end_seconds: float = 5.9
## Quando ogni braccio cede e batte a terra.
@export var end_beats: PackedFloat32Array = PackedFloat32Array()


var _silhouette: Texture2D


## Che parte del danno fa una spazzata a ognuno, con tanti mostri.
func sweep_share(monsters: int) -> float:
	return sweep_shares[clampi(monsters, 1, sweep_shares.size()) - 1] if not sweep_shares.is_empty() else 0.0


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
