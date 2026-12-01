class_name ReactionTester
extends CanvasLayer
## Solo per le scene di prova: fa vedere le reazioni una dopo l'altra, anche
## quelle che i mostri di adesso non possono far scattare.
## A ogni pressione del tasto T, attorno al cursore: prima un colpo che lascia
## il segno del primo elemento, poi una tecnica del secondo.

## I due colpi di prova, come li chiederebbe il combattimento.
signal area_damage_requested(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo)

## Da qui si leggono le reazioni da provare.
@export var type_chart: TypeChart
## Raggio dei due colpi di prova, in unità.
@export var test_radius: float = 0.0

@onready var _label: Label = %Hint

var _next: int = 0


func _ready() -> void:
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"debug_next_reaction") or type_chart.reactions.is_empty():
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	# Il punto del terreno sotto il cursore.
	var mouse: Vector2 = get_viewport().get_mouse_position()
	var from: Vector3 = camera.project_ray_origin(mouse)
	var direction: Vector3 = camera.project_ray_normal(mouse)
	if absf(direction.y) < 0.0001:
		return
	var hit: Vector3 = from - direction * (from.y / direction.y)
	var center: Vector2 = Vector2(hit.x, hit.z)
	var reaction: ReactionData = type_chart.reactions[_next]
	# Primo colpo: come un attacco base, lascia solo il segno.
	area_damage_requested.emit(TechniqueData.Shape.CIRCLE, center, center, test_radius, AttackInfo.new(0.0, reaction.element_a, false))
	# Secondo colpo: come il lancio di una tecnica, fa scattare la reazione.
	var technique: AttackInfo = AttackInfo.new(0.0, reaction.element_b, false)
	technique.can_react = true
	area_damage_requested.emit(TechniqueData.Shape.CIRCLE, center, center, test_radius, technique)
	_next = (_next + 1) % type_chart.reactions.size()
	_refresh()


func _refresh() -> void:
	if type_chart.reactions.is_empty():
		_label.text = "Nessuna reazione nei dati"
		return
	var reaction: ReactionData = type_chart.reactions[_next]
	_label.text = "T: prova una reazione attorno al cursore\nProssima: %s (%s + %s)" % [reaction.display_name, reaction.element_a.display_name, reaction.element_b.display_name]
