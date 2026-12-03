class_name VfxGallery
extends CanvasLayer
## Solo per la scena di prova: fa vedere tutti gli effetti uno alla volta.
## Freccia destra/sinistra: effetto dopo/prima. Freccia su/giù: elemento.
## Spazio: mette in pausa o riprende la ripetizione.
## Non disegna niente lei: chiede gli effetti al sistema AttackEffects.

## Da collegare a play_sheet di AttackEffects.
signal sheet_requested(sheet: VfxSheet, shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, color: Color, seconds: float, follow: bool)
## Da collegare a clear di AttackEffects: via l'effetto di prima.
signal clear_requested
## Da collegare a follow_target della camera: il punto da inquadrare.
signal view_requested(target: Vector3)

## Da qui si leggono i fogli da mostrare e gli elementi.
@export var config: AttackEffectsConfig
## Per quanti secondi si vedono gli effetti che restano (aree, scudi).
@export var lasting_seconds: float = 2.5
## Pausa tra una ripetizione e l'altra, in secondi.
@export var gap_seconds: float = 0.5

@onready var _label: Label = %Hint

var _sheets: Array[VfxSheet] = []
var _current: int = 0
var _element: int = 0
var _wait: float = 0.0
var _paused: bool = false


func _ready() -> void:
	_sheets = [config.slam, config.blast, config.spikes, config.flames, config.vortex, config.shield,
			config.heal, config.lure, config.mist, config.sweep, config.waves, config.beam, config.hit,
			config.dust, config.thud, config.poof]
	_sheets.append_array(config.library)
	# Si parte dai nuovi.
	_current = _sheets.size() - config.library.size()
	view_requested.emit(Vector3.ZERO)
	_refresh()


func _process(delta: float) -> void:
	if _paused:
		return
	_wait -= delta
	if _wait <= 0.0:
		_show()


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_RIGHT:
			_current = (_current + 1) % _sheets.size()
		KEY_LEFT:
			_current = (_current - 1 + _sheets.size()) % _sheets.size()
		KEY_UP:
			_element = (_element + 1) % config.ramps.types.size()
		KEY_DOWN:
			_element = (_element - 1 + config.ramps.types.size()) % config.ramps.types.size()
		KEY_SPACE:
			_paused = not _paused
		_:
			return
	_wait = 0.0
	_refresh()


# Fa partire l'effetto scelto, al centro dello schermo.
func _show() -> void:
	clear_requested.emit()
	var sheet: VfxSheet = _sheets[_current]
	var color: Color = config.ramps.types[_element].color
	var seconds: float = lasting_seconds if sheet.loop_frames > 0 else sheet.seconds()
	_wait = seconds + gap_seconds
	if sheet.flat:
		# Steso a terra: da sinistra verso destra, lungo quanto è disegnato.
		var from: Vector2 = Vector2(-sheet.radius * 0.5, 0.0)
		var to: Vector2 = from + Vector2(sheet.radius, 0.0)
		if sheet.angle_degrees > 0.0:
			sheet_requested.emit(sheet, TechniqueData.Shape.CONE, from, to, sheet.angle_degrees, color, seconds, false)
		else:
			sheet_requested.emit(sheet, TechniqueData.Shape.LINE, from, to, sheet.width, color, seconds, false)
	else:
		sheet_requested.emit(sheet, TechniqueData.Shape.CIRCLE, Vector2.ZERO, Vector2.ZERO, sheet.radius, color, seconds, false)


func _refresh() -> void:
	var sheet: VfxSheet = _sheets[_current]
	_label.text = "%s  (%d di %d)   elemento: %s%s\nfrecce destra/sinistra: effetto   frecce su/giù: elemento   spazio: pausa" % [
		sheet.resource_path.get_file().get_basename(), _current + 1, _sheets.size(),
		config.ramps.types[_element].resource_path.get_file().get_basename(),
		"   IN PAUSA" if _paused else ""]
