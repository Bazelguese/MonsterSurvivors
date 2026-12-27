class_name LakeSound
extends RefCounted
## Musica e suoni delle domande dell'inizio: un pezzo di QuestionsScreen, che gli dice quando si volta pagina,
## si guarda e si risponde. Il resto lo segue guardando il lago (vento, paura, lampi, passi, chi compare nel
## riflesso), così quello che si sente è sempre quello che si vede, con qualunque tempo di chi gioca.
## Non suona niente da sé: chiede al sistema dei suoni, che è uno solo. Numeri: LakeSoundConfig.

## Per SoundSystem.play e SoundSystem.hold.
signal sound_wanted(sound: SoundData, pitch: float, quieter: float)
signal level_wanted(sound: SoundData, level: float)

## Il vento della scena (0-2) per cui quello basso è pieno, e fra quali valori sale quello che sibila.
const FULL_WIND: float = 1.2
const WHISTLE: Vector2 = Vector2(0.75, 1.8)
## Sotto questo vento il lago è muto.
const STILL: float = 0.08

var config: LakeSoundConfig
var lake: LakeConfig

var _state: QuestionsState = QuestionsState.new()
var _stage: LakeStage
var _shot: LakeShot
var _clock: float = 0.0
var _is_open: bool = false
# Quello che si tiene acceso: quanto si sente e dove deve arrivare.
var _levels: Dictionary[SoundData, float] = {}
var _bed: SoundData
var _bed_level: float = 1.0
# Quello che deve ancora suonare: quando, cosa, tono, dB; is_note = si butta se intanto si risponde.
var _later: Array[Dictionary] = []
var _has_spoken: bool = false
var _drop_wait: float = 0.0
var _heart_wait: float = 0.0
var _scared: float = 0.0
var _saw_lost: bool = false
var _arrived: int = 0
# I casi suoi: quelli del gioco non se ne accorgono.
var _dice: RandomNumberGenerator = RandomNumberGenerator.new()


func setup(stage: LakeStage) -> void:
	_stage = stage
	_dice.randomize()
	stage.flashed.connect(_on_flashed)
	stage.monsters().stepped.connect(_on_stepped)


## Si comincia, al buio.
func open(state: QuestionsState) -> void:
	_state = state
	_clock = 0.0
	_is_open = true
	_later.clear()
	_shot = lake.open_shot
	_bed = null
	_scared = 0.0
	_saw_lost = false
	_arrived = 0
	_has_spoken = true
	_drop_wait = config.drop_every.x
	_after(0.2, config.opening)


## Una pagina nuova, con la sua inquadratura.
func turn_page(shot: LakeShot) -> void:
	# Si capovolge a metà del viaggio.
	if absf(wrapf(shot.roll - _shot.roll, -180.0, 180.0)) > 90.0:
		_after(shot.wait, config.turning)
	_shot = shot
	_bed = shot.bed
	_bed_level = db_to_linear(shot.bed_db + (config.alone_bed_db if _state.is_alone else 0.0))
	_has_spoken = false
	_arrived = 0
	if _state.kind != QuestionsState.Kind.SCARVES:
		return
	if _state.is_alone:
		_play_notes(config.alone_notes, lake.alone_unroll_after, lake.alone_unroll_seconds * 0.6)
	else:
		_play_notes(config.scarf_notes, lake.unroll_after + 0.25, lake.unroll_gap, config.scarf_db)


## Si guarda un'altra voce: la sua nota.
func look() -> void:
	var notes: PackedInt32Array = config.look_notes
	if _state.kind == QuestionsState.Kind.SCARVES:
		notes = config.scarf_notes
	elif _state.kind == QuestionsState.Kind.MONSTERS:
		notes = config.monster_look_notes
	_note(notes[_state.looked % notes.size()], 0.0, config.look_db)


## Ha risposto.
func answer() -> void:
	_later = _later.filter(func(one: Dictionary) -> bool: return not one.is_note)
	match _state.kind:
		QuestionsState.Kind.SCARVES:
			_wrap()
		QuestionsState.Kind.MONSTERS:
			_bed = null
			_after(0.0, config.reply)
			_after(0.0, config.ending)
		_:
			_after(0.0, config.reply)
			if _state.is_alone and _state.scarf == null:
				# Da qui il silenzio.
				_after(config.moon_out_after, config.moon_out)
			else:
				_play_notes(_shot.reply_notes, 0.12, config.harp_gap * 0.5)


## Fuori dal lago tutto si spegne piano (advance va chiamato finché serve).
func close() -> void:
	_is_open = false
	_bed = null
	_later.clear()


func advance(delta: float) -> void:
	_clock += delta
	for one: Dictionary in _later:
		if one.at <= _clock:
			sound_wanted.emit(one.sound, one.pitch, one.quieter)
	_later = _later.filter(func(one: Dictionary) -> bool: return one.at > _clock)
	if _is_open:
		_speak()
		_drip(delta)
		_beat(delta)
		_watch()
	_follow(delta)


## Quanto si sente adesso un suono tenuto (0-1), per le prove.
func level(sound: SoundData) -> float:
	return _levels.get(sound, 0.0)


# --- Quello che si tiene acceso --------------------------------------------------------------

func _follow(delta: float) -> void:
	var wind: float = _stage.wind_now() if _is_open else 0.0
	# Dal buio il vento arriva piano.
	var fade_in: float = smoothstep(0.0, 3.0, _clock)
	_hold(config.wind_low, pow(clampf((wind - STILL) / FULL_WIND, 0.0, 1.0), 0.8) * fade_in, delta, 0.5)
	_hold(config.wind_high, smoothstep(WHISTLE.x, WHISTLE.y, wind) * fade_in, delta, 0.5)
	if _bed != null and not _levels.has(_bed):
		_levels[_bed] = 0.0
	for sound: SoundData in _levels.keys():
		if sound != config.wind_low and sound != config.wind_high:
			_hold(sound, _bed_level if sound == _bed else 0.0, delta, config.bed_in if sound == _bed else config.bed_out)


# Va verso questo livello in tanti secondi al più, e lo dice solo se cambia.
func _hold(sound: SoundData, goal: float, delta: float, seconds: float) -> void:
	if sound == null:
		return
	var before: float = _levels.get(sound, 0.0)
	var now: float = move_toward(before, goal, delta / (seconds if _is_open else minf(seconds, config.close_seconds)))
	_levels[sound] = now
	if now != before:
		level_wanted.emit(sound, now)


# --- Quello che parte da solo ----------------------------------------------------------------

# Le note della domanda arrivano con la prima parola.
func _speak() -> void:
	if _has_spoken or (_state.beat == QuestionsState.Beat.SAYING and _state.time < _shot.words_after - 0.1):
		return
	_has_spoken = true
	_play_notes(_shot.notes, 0.0, config.harp_gap)


func _drip(delta: float) -> void:
	_drop_wait -= delta
	if _drop_wait > 0.0:
		return
	_drop_wait = _dice.randf_range(config.drop_every.x, config.drop_every.y)
	if _stage.wind_now() > STILL:
		sound_wanted.emit(config.drop, _dice.randf_range(0.75, 1.3), _dice.randf_range(-7.0, 0.0))


# Il cuore batte con la luna rossa: prima piano, poi sempre più in fretta finché non risponde.
func _beat(delta: float) -> void:
	var fear: float = _stage.fear_now()
	_heart_wait -= delta
	if fear < 0.12:
		_scared = 0.0
		return
	_scared += delta if _shot.fear > 0.0 and _state.beat < QuestionsState.Beat.ANSWERED else -delta * 3.0
	if _heart_wait > 0.0:
		return
	_heart_wait = lerpf(config.heart_every.x, config.heart_every.y, clampf(_scared / config.heart_seconds, 0.0, 1.0))
	var quieter: float = linear_to_db(fear)
	sound_wanted.emit(config.heart, 1.0, quieter)
	_after(config.heart_second.x, config.heart, config.heart_second.y, quieter + config.heart_second.z)


# Chi compare nel riflesso, e chi è arrivato.
func _watch() -> void:
	var sees_lost: bool = _stage.lost_now() > 0.0
	if sees_lost and not _saw_lost:
		sound_wanted.emit(config.lost, 1.0, 0.0)
	_saw_lost = sees_lost
	if _state.kind != QuestionsState.Kind.MONSTERS or _state.beat >= QuestionsState.Beat.ANSWERED:
		return
	while _arrived < _stage.monsters().count() and _stage.monsters().is_here(_arrived):
		_note(config.monster_notes[_arrived % config.monster_notes.size()], 0.0, 0.0)
		_arrived += 1


func _on_flashed() -> void:
	if _is_open:
		_after(config.thunder_after, config.thunder, _dice.randf_range(0.85, 1.1))


func _on_stepped(_at: Vector3, strength: float) -> void:
	if _is_open:
		sound_wanted.emit(config.step, _dice.randf_range(0.85, 1.2), linear_to_db(strength / 1.5))


# --- La sciarpa ------------------------------------------------------------------------------

# Il violino parte con la scelta e ha già i tempi del volo; la stoffa li prende da LakeConfig.
func _wrap() -> void:
	_bed = null
	_after(0.0, config.violin_alone if _state.is_alone else config.violin)
	_after(lake.leave_seconds, config.cloth)
	for k: int in config.swish_at.size():
		_after(lerpf(lake.flight_seconds, lake.wound_seconds, config.swish_at[k]), config.swish, 0.9 + 0.12 * k, -3.0 + 1.5 * k)
	# Il colpo della stretta è a 0,15 secondi dall'inizio del suono.
	_after(lake.tug_seconds - 0.15, config.tug)


# --- Attrezzi --------------------------------------------------------------------------------

func _after(seconds: float, sound: SoundData, pitch: float = 1.0, quieter: float = 0.0, is_note: bool = false) -> void:
	if sound != null:
		_later.append({"at": _clock + seconds, "sound": sound, "pitch": pitch, "quieter": quieter, "is_note": is_note})


func _play_notes(notes: PackedInt32Array, wait: float, gap: float, quieter: float = 0.0) -> void:
	for k: int in notes.size():
		_note(notes[k], wait + k * gap, quieter)


func _note(midi: int, wait: float, quieter: float) -> void:
	var is_low_voice: bool = _state.is_alone and _state.kind == QuestionsState.Kind.ANSWERS
	var own: int = midi + (config.alone_shift if is_low_voice else 0)
	var is_high: bool = own >= config.harp_high_from
	var pitch: float = pow(2.0, (own - (config.harp_high_note if is_high else config.harp_note)) / 12.0)
	_after(wait, config.harp_high if is_high else config.harp, pitch, quieter, true)
