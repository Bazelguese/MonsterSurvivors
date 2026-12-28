class_name HabitatConfig
extends Resource
## "Chi ti segue?" negli habitat (HabitatStage): dove vive ogni elemento, come la telecamera va a trovare le tre
## creature e come le guarda provare le mosse. I posti stanno in data/habitats/ (tools/habitat_days.py).

@export var places: Array[HabitatData] = []
@export_group("Le creature")
@export var tall: float = 1.25
## Di quanto affondano nel terreno, in parti della figura.
@export var sunk: float = 0.02
## Quanto si inclinano con la telecamera, che guarda in giù (0 = dritte).
@export_range(0.0, 1.0, 0.01) var lean_back: float = 0.3
## Ognuna delle tre la si trova a un altro punto della giornata: quanti bocconi dopo il sonno.
@export var found_at: PackedInt32Array = PackedInt32Array([0, 1, 2])
## Scelta, corre dove proverà le mosse: a che passo, e al massimo in quanto.
@export var run_speed: float = 4.5
@export var run_most: float = 1.3
@export_group("La ripresa")
## Dove sta la creatura nello schermo, in parti: mentre vive, e mentre prova (la telecamera cambia lato a ogni mossa).
@export var living_at: Vector2 = Vector2(0.24, 0.51)
@export var trying_left: Vector2 = Vector2(0.17, 0.46)
@export var trying_right: Vector2 = Vector2(0.44, 0.46)
@export var living_fov: float = 42.0
@export var trying_fov: float = 44.0
## Di quanti gradi oscilla mentre la segue, in quanti secondi, e di quanto gira da una mossa all'altra.
@export var drift_degrees: float = 7.0
@export var drift_seconds: float = 17.0
@export var side_degrees: float = 16.0
## Quanto è svelta a raggiungere quello che guarda: arrivando, seguendo, cambiando lato.
@export var arrive_pace: float = 1.5
@export var follow_pace: float = 5.2
## Di quanti secondi guarda avanti a chi si muove.
@export var look_ahead: float = 0.24
@export var side_pace: float = 5.0
@export var arrive_seconds: float = 2.4
## Non sta mai più in basso di così sopra il terreno.
@export var lowest: float = 0.3
@export_group("La frustata")
## Da un habitat all'altro la telecamera gira di scatto: in quanto esce, in quanto entra, di quanti gradi.
@export var whip_out: float = 0.15
@export var whip_in: float = 0.3
@export var whip_degrees: float = 34.0
## Arrivando, quanto è più lontana di dove si fermerà (1 = già lì).
@export var whip_far: float = 1.55
@export_group("Le mosse")
## Una prova ogni tanto; quando parte il disegno; quanto è grande al massimo e al minimo.
@export var try_seconds: float = 2.7
@export var try_after: float = 0.24
@export var try_scale: Vector2 = Vector2(0.45, 0.95)
## Quanto schermo ha davanti, in parti, e quanto sta lontana la telecamera.
@export var try_room: float = 0.36
@export var try_near: float = 5.2
@export var try_rise: float = 1.1
## Quanto ci mette ad arrivare dove la porta una mossa, e quanto si alza.
@export var jump_seconds: float = 0.28
@export var jump_height: float = 0.5
@export var joy: DuelGesture
@export_group("La veste")
@export var fade_seconds: float = 0.5
@export_range(0.0, 1.0, 0.01) var shade: float = 0.45
@export var night: Color = Color(0.93, 0.92, 0.9)
@export var rim: Color = Color(0.45, 0.55, 0.58)
## Quanto si aspetta prima che entrino le scritte: la prima volta, e quando ne arrivano altre tre.
@export var words_after: Vector2 = Vector2(2.2, 0.35)


## Il posto di quell'elemento (null = non ce n'è ancora uno).
func place_of(element: TypeData) -> HabitatData:
	for one: HabitatData in places:
		if one.element == element:
			return one
	return null
