class_name HudCurtain
extends Node
## Tiene pulito lo schermo quando c'è qualcosa da guardare (chiesto da Davide il
## 2026-12-26): nel Focus e nella raffica fa svanire i pezzi dell'interfaccia che lì non
## servono, e li fa tornare quando la telecamera torna alla vista classica.
## Un pezzo dell'interfaccia (un CanvasLayer) si mette da sé, in _ready, nel gruppo
## IN_BURST (via nella raffica) e, se non serve nemmeno per scegliere, in IN_FOCUS.
## Chi ha solo una parte da nascondere (Hud, ZonesGiantHud, ReserveStrip) ci pensa da solo.
## Quando la pausa copre lo schermo se ne vanno tutti, anche quelli: stanno nel gruppo IN_MENU.

const IN_FOCUS: StringName = &"hidden_in_focus"
const IN_BURST: StringName = &"hidden_in_burst"
const IN_MENU: StringName = &"hidden_in_menu"
const FADE_SECONDS: float = 0.2

var _focus: bool = false
var _camera_busy: bool = false
var _menu: bool = false
var _pact: bool = false
var _prize: bool = false
var _tints: Dictionary[CanvasLayer, CanvasModulate] = {}


func _ready() -> void:
	set_process(false)


func _process(delta: float) -> void:
	var settled: bool = true
	for layer: CanvasLayer in _tints:
		var tint: CanvasModulate = _tints[layer]
		var goal: float = 0.0 if is_hidden(layer) else 1.0
		tint.color.a = move_toward(tint.color.a, goal, delta / FADE_SECONDS)
		layer.visible = tint.color.a > 0.0
		settled = settled and tint.color.a == goal
	if settled:
		set_process(false)


## Da collegare al segnale focus_changed del sistema Tempo.
func on_focus_changed(active: bool) -> void:
	_focus = active
	_start()
	if active or not _camera_busy:
		return
	# Chi nel Focus mostrava solo la riga della mira si spegne di colpo: svanendo farebbe
	# rivedere per un attimo i suoi cartelli fra il Focus e la raffica.
	for layer: CanvasLayer in _tints:
		if is_hidden(layer):
			_tints[layer].color.a = 0.0
			layer.visible = false


## Da collegare al segnale view_mode_changed della camera.
func on_view_mode_changed(mode: int) -> void:
	_camera_busy = mode != CameraRig.Mode.CLASSIC
	_start()


## Da collegare al segnale menu_shown_changed della pausa.
func on_menu_shown_changed(shown: bool) -> void:
	_menu = shown
	_start()


## Da collegare al segnale trial_changed di CardScene (la mossa da imparare provata sul campo).
func on_trial_changed(active: bool, _lasting: float, _pace: float) -> void:
	on_menu_shown_changed(active)


## Da collegare al segnale pact_changed del sistema Patto: la sua schermata copre tutto.
func on_pact_changed(active: bool) -> void:
	_pact = active
	_start()


## Da collegare al segnale prize_filmed_changed di CardScene: si guarda un premio.
func on_prize_filmed_changed(active: bool) -> void:
	_prize = active
	_start()


## Adesso questo pezzo deve stare via?
func is_hidden(layer: CanvasLayer) -> bool:
	if _menu or _pact or _prize:
		return true
	if _focus:
		return layer.is_in_group(IN_FOCUS)
	return _camera_busy and layer.is_in_group(IN_BURST)


# Ogni pezzo ha il suo CanvasModulate, che tinge solo lui: le sue trasparenze restano sue.
func _start() -> void:
	if not is_inside_tree():
		return
	for group: StringName in [IN_FOCUS, IN_BURST, IN_MENU]:
		for node: Node in get_tree().get_nodes_in_group(group):
			var layer: CanvasLayer = node as CanvasLayer
			if layer != null and not _tints.has(layer):
				var tint: CanvasModulate = CanvasModulate.new()
				layer.add_child(tint)
				_tints[layer] = tint
	set_process(true)
