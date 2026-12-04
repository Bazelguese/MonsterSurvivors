class_name VolumeGallery
extends CanvasLayer
## Solo per la scena di prova degli effetti a volume: li fa partire uno alla
## volta al centro. Freccia destra/sinistra: effetto. Freccia su/giù: elemento.
## Spazio: pausa. Non disegna niente lei: li chiede al sistema VolumeEffects.

## Da collegare a play di VolumeEffects.
signal volume_requested(volume: VfxVolume, at: Vector2, size: float, color: Color, seconds: float, follow: bool, delay: float, direction: Vector2, across: float, strength: float)

## Da qui si leggono gli effetti da mostrare e gli elementi.
@export var config: VolumeEffectsConfig
## Pausa tra una ripetizione e l'altra, in secondi.
@export var gap_seconds: float = 1.8
## Per quanti secondi si vedono gli effetti che restano (fiamme, scudo, gorgo).
@export var lasting_seconds: float = 3.0
## Dove farli partire (x = X, y = Z del mondo).
@export var spot: Vector2 = Vector2.ZERO

@onready var _label: Label = %Hint

var _current: int = 0
var _element: int = 0
var _wait: float = 0.5
var _paused: bool = false


func _ready() -> void:
	_refresh()


func _process(delta: float) -> void:
	if _paused:
		return
	_wait -= delta
	if _wait <= 0.0:
		var volume: VfxVolume = config.volumes[_current]
		# Resta, se ha un foglio con un pezzo che si ripete o cose che ripartono.
		var lasts: bool = volume.repeat_seconds > 0.0 \
				or (volume.ground != null and volume.ground.loop_frames > 0) or (volume.body != null and volume.body.loop_frames > 0)
		var seconds: float = lasting_seconds if lasts else 0.0
		_wait = gap_seconds + seconds
		# Coni e linee partono da sinistra e vanno verso destra, centrati sul punto.
		var directed: bool = volume.flier != null or (volume.ground != null and volume.ground.flat and (volume.ground.angle_degrees > 0.0 or volume.ground.width > 0.0))
		var from: Vector2 = spot - Vector2(volume.radius * 0.5, 0.0) if directed else spot
		volume_requested.emit(volume, from, volume.radius, config.ramps.types[_element].color, seconds, false, 0.0, Vector2.RIGHT, 0.0, 1.0)


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_RIGHT:
			_current = (_current + 1) % config.volumes.size()
		KEY_LEFT:
			_current = (_current - 1 + config.volumes.size()) % config.volumes.size()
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


func _refresh() -> void:
	_label.text = "%s  (%d di %d)   elemento: %s%s\nfrecce destra/sinistra: effetto   su/giù: elemento   spazio: pausa\nA D: gira la camera   W S: inclina   Q E: vicino/lontano   R: gira da sola" % [
		config.volumes[_current].resource_path.get_file().get_basename(), _current + 1, config.volumes.size(),
		config.ramps.types[_element].resource_path.get_file().get_basename(),
		"   IN PAUSA" if _paused else ""]
