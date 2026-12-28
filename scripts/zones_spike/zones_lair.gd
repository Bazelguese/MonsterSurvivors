class_name ZonesLair
extends Node
## La tana del boss (prova sulla brughiera, docs/PIANO_ZONE.md): chiusa finché non sono
## libere abbastanza roccaforti; poi, dal bordo, E chiede conferma e si scende dal
## gigante (ZonesGiant), che caduto chiama il duello. Tiene anche il conto di quanto è forte: cresce col tempo di gioco. Se non si entra,
## a tempo scaduto il boss lo chiama la partita (RunSystem); qui si avvisa.

signal opened
## Si può entrare adesso.
signal prompt_changed(active: bool)
signal told(what: String, more: String, color: Color)
## La conferma è aperta: il gioco si ferma.
signal choice_changed(active: bool)
## Per la schermata: vita e danno del boss adesso (parte del massimo), roccaforti ancora
## in piedi, premi accesi e non presi, altari dove non si è ancora scelto.
signal confirm_offered(life: float, damage: float, standing: int, prizes_left: int, altars_left: int)
## Confermato: si scende dal gigante.
signal descended
## Solo per provare (F7): il domatore davanti alla tana, già aperta.
signal brought(at: Vector2)
## Solo per provare (Maiusc+F7): mancano pochi secondi allo scadere del tempo.
signal clock_skipped(left: float)
signal strength_changed(life: float, damage: float)

@export var config: ZonesConfig

## Con Maiusc+F7 l'orologio salta qui, prima della fine.
const SKIP_LEAVES: float = 11.0
const COLOR: Color = Color(0.95, 0.3, 0.6)

var _freed: int = 0
var _open: bool = false
var _tamer: Vector2 = Vector2.ZERO
var _elapsed: float = 0.0
var _left: float = INF
var _prompt: bool = false
var _asking: bool = false
var _pact_near: bool = false
var _choosing: bool = false
var _scene: bool = false
var _over: bool = false
var _lit: int = 0
var _altars: int = 0
# Quanta vita gli resta con la vena del cuore spezzata.
var _heart: float = 1.0


func _process(_delta: float) -> void:
	var now: bool = _open and not _over and not _asking and not _choosing and not _scene and not _pact_near \
			and _tamer.distance_to(config.lair) <= config.lair_radius + config.lair_reach
	if now != _prompt:
		_prompt = now
		prompt_changed.emit(now)


func _unhandled_input(event: InputEvent) -> void:
	# Debug: la prima volta davanti alla tana aperta; una volta scesi, F7 va al duello.
	if event.is_action_pressed(&"debug_boss") and not _over and not _asking and not _choosing and not _scene and not config.code.is_empty():
		get_viewport().set_input_as_handled()
		if (event as InputEventKey).shift_pressed:
			clock_skipped.emit(SKIP_LEAVES)
			return
		_open_up()
		brought.emit(config.lair + config.lair.direction_to(config.middle) * (config.lair_radius + config.lair_reach * 0.9))
		return
	if _prompt and not _asking and event.is_action_pressed(&"pact"):
		get_viewport().set_input_as_handled()
		_asking = true
		choice_changed.emit(true)
		confirm_offered.emit(config.boss_life_at(_elapsed) * _heart, config.boss_damage_at(_elapsed), config.strongholds.size() - _freed, _lit, _altars)


func is_open() -> bool:
	return _open


# --- Collegamenti -----------------------------------------------------------------------

func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn
	_tell_strength()


func on_stronghold_freed(_index: int) -> void:
	_freed += 1
	if _freed >= config.lair_opens_at:
		_open_up()


## Da ZonesGiant: è sbucato lui, qui non si entra più.
func on_giant_surfaced(_center: Vector2) -> void:
	_over = true


## Ripresa dal Colosso: la tana, se è aperta, resta aperta.
func on_stronghold_retaken(_index: int, _size: int) -> void:
	_freed -= 1


func _open_up() -> void:
	if not _open:
		_open = true
		opened.emit()


func on_tamer_position_changed(at: Vector3) -> void:
	_tamer = Vector2(at.x, at.z)


func on_run_clock_changed(elapsed: float, duration: float) -> void:
	var grows: bool = _elapsed < config.boss_grows.x and elapsed >= config.boss_grows.x
	var before: float = _left
	_elapsed = elapsed
	_left = duration - elapsed
	_tell_strength()
	if _over:
		return
	if grows:
		told.emit("Il boss comincia a crescere", "Fino a ora aveva il %d%% della sua vita" % roundi(config.boss_life.x / config.boss_life.y * 100.0), COLOR)
	for warning: float in config.boss_warnings:
		if before > warning and _left <= warning and before != INF:
			told.emit("Il boss arriva tra %s" % _spoken(warning), "Ti trova ovunque tu sia, con tutta la sua forza", COLOR)


func on_prize_states_changed(states: PackedByteArray) -> void:
	_lit = states.count(ZonesPrizes.State.LIT)


func on_altars_changed(altars: Array[ZonesAltars.Altar]) -> void:
	_altars = ZonesAltars.left(altars)


## Da ZonesErrands: la vena del cuore è spezzata.
func on_heart_broken(life: float) -> void:
	_heart *= life
	_tell_strength()


func on_pact_prompt_changed(elite_id: int) -> void:
	_pact_near = elite_id >= 0


func on_choosing_changed(active: bool) -> void:
	_choosing = active


func on_scene_changed(active: bool) -> void:
	_scene = active


## Dalla schermata: si entra, o non ancora.
func on_entered() -> void:
	_close()
	_over = true
	descended.emit()


func on_left() -> void:
	_close()


func on_boss_requested(_at: float) -> void:
	_over = true


func on_run_ended(_survived: bool, _at: float) -> void:
	_over = true


func _close() -> void:
	_asking = false
	choice_changed.emit(false)


func _tell_strength() -> void:
	strength_changed.emit(config.boss_life_at(_elapsed) * _heart, config.boss_damage_at(_elapsed))


static func _spoken(seconds: float) -> String:
	if seconds < 60.0:
		return "%d secondi" % roundi(seconds)
	return "un minuto" if seconds < 120.0 else "%d minuti" % roundi(seconds / 60.0)
