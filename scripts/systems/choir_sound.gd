class_name ChoirSound
extends RefCounted
## Le voci del Coro, un pezzo di ChoirFighter: è la stessa voce copiata tante volte, senza parole, e una arriva
## dopo. Ascolta il corpo (che movimento fa, a che punto è, quanto striscia, se una porta l'enigma) e chiede i
## suoni: non suona da sé. Così valgono uguali nel duello, nella tana e in qualunque scena. Numeri e tabelle:
## ChoirSoundConfig.

## Un suono da far partire, con che tono, quanto più piano (dB) e da che suo secondo.
signal wanted(sound: SoundData, pitch: float, quieter: float, from: float)
## Un suono che si ripete, forte tanto (0 = spento).
signal held(sound: SoundData, level: float)

var config: ChoirSoundConfig
## Quanto ci mette il colpo ad arrivare, da quando scatta.
var flight: float = 0.0
var _choir: ChoirModel
var _movement: StringName
var _at: float = 0.0
var _murmur: float = 0.0
var _whisper: float = 0.0
var _drag: float = 0.0
## Quanto ha strisciato da quando è stato chiesto l'ultima volta.
var _crept: float = 0.0
## Quelli legati al colpo già partiti in questo movimento.
var _tied: Array[ChoirCue] = []
var _by_move: Dictionary[StringName, Array] = {}


func _init(choir: ChoirModel, numbers: ChoirSoundConfig) -> void:
	_choir = choir
	config = numbers
	for cue: ChoirCue in config.cues:
		if not _by_move.has(cue.movement):
			_by_move[cue.movement] = []
		_by_move[cue.movement].append(cue)


## Ha strisciato di tanto (unità).
func crept(far: float) -> void:
	_crept += far


## Parte un colpo del Canone, il numero beat.
func sing(beat: int) -> void:
	if not config.songs.is_empty():
		wanted.emit(config.songs[beat % config.songs.size()], _pitch(), 0.0, 0.0)


## Il movimento è andato avanti: partono i suoni che ha passato.
func follow() -> void:
	var movement: StringName = _choir.current_movement()
	var at: float = _choir.position_in_movement()
	if movement != _movement or at < _at:
		_movement = movement
		_at = -INF
		_tied.clear()
	for cue: ChoirCue in _cues_of(movement):
		if cue.lands >= 0.0:
			_beat_with(cue)
			continue
		if cue.at > _at and cue.at <= at and at - cue.at < config.stale:
			wanted.emit(cue.sound, _pitch(), cue.quieter, 0.0)
	_at = at


# Parte quando manca al colpo quanto manca al suo colpo; se è già più tardi, da più avanti.
func _beat_with(cue: ChoirCue) -> void:
	var left: float = (_choir.next_hit_in() + (flight if cue.arrives else 0.0)) * _pitch()
	if _tied.has(cue) or left > cue.lands:
		return
	_tied.append(cue)
	wanted.emit(cue.sound, _pitch(), cue.quieter, cue.lands - left)


## Quelli che si ripetono, col tempo vero. awake = falso: il gioco è fermo o lui non c'è, tacciono tutti. mute = a
## bocca aperta, senza voce.
func breathe(seconds: float, awake: bool, mute: bool = false) -> void:
	if seconds <= 0.0:
		return
	var goal: float = float(config.murmurs.get(_plain(_movement), 1.0)) if awake and not mute else 0.0
	_murmur = move_toward(_murmur, goal, seconds / (config.murmur_in if goal > _murmur else config.murmur_out))
	# Dove tacciono tutte tace anche quella dell'enigma.
	var tells: bool = _choir.is_marked() and goal > 0.0
	_whisper = move_toward(_whisper, float(tells), seconds / (config.whisper_seconds if tells else config.murmur_out))
	var dragging: float = clampf(_crept / seconds / config.drag_speed, 0.0, 1.0) if awake else 0.0
	_drag = lerpf(_drag, dragging, 1.0 - exp(-seconds / config.drag_seconds))
	if _drag < 0.01:
		_drag = 0.0
	_crept = 0.0
	held.emit(config.murmur, _murmur * _murmur)
	held.emit(config.whisper, _whisper)
	held.emit(config.drag, _drag)


## Di colpo, zitto.
func hush() -> void:
	_murmur = 0.0
	_whisper = 0.0
	_drag = 0.0
	for sound: SoundData in [config.murmur, config.whisper, config.drag]:
		held.emit(sound, 0.0)


func murmuring() -> float:
	return _murmur


func _cues_of(movement: StringName) -> Array:
	return _by_move.get(movement, _by_move.get(_plain(movement), []))


func _plain(movement: StringName) -> StringName:
	return StringName(String(movement).trim_suffix(ChoirModel.OF_FACE))


func _pitch() -> float:
	return config.face_pitch if _choir.form == ChoirModel.Form.FACE else 1.0
