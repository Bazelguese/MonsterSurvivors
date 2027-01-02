class_name SettingsSystem
extends Node
## Sistema Opzioni: i valori scelti dal giocatore, che restano salvati da una partita
## all'altra. Dice agli altri cosa cambia, solo a segnali; lo schermo intero lo applica lui.
## Sta nella partita e nel duello. Le voci: data/config/settings.tres.

const MUSIC: StringName = &"music"
const EFFECTS: StringName = &"effects"
const SHAKE: StringName = &"shake"
const FULLSCREEN: StringName = &"fullscreen"
const LOOK_SPEED: StringName = &"look_speed"
const LOOK_HOLD: StringName = &"look_hold"
const NOTICES: StringName = &"notices"
const EVENT_SCENES: StringName = &"event_scenes"
const SECTION: String = "opzioni"
const MUTE_DB: float = -80.0

## Decibel in più (o in meno) rispetto ai volumi del gioco.
signal volumes_changed(music_db: float, effects_db: float)
## Quanta scossa resta alla telecamera (0-1).
signal shake_share_changed(share: float)
## Quanto il mouse gira più in fretta (1 = com'è nei dati).
signal look_speed_changed(factor: float)
## true = la telecamera gira solo col tasto destro premuto.
signal look_hold_changed(hold: bool)
## Gli avvisi nuovi si aprono da soli (se no arrivano chiusi in una linguetta).
signal notices_open_changed(opens: bool)
## Gli eventi grossi della brughiera cominciano con un'inquadratura (o subito).
signal event_scenes_changed(plays: bool)
## Tutti i valori, per chi li scrive a schermo.
signal settings_changed(values: Dictionary[StringName, int])

@export var config: SettingsConfig

var _values: Dictionary[StringName, int] = {}


func _ready() -> void:
	_load()
	# Quando la scena è pronta tutta, così ascoltano anche i nodi che vengono dopo.
	_tell_all.call_deferred()


func value(id: StringName) -> int:
	return _values[id]


## Da collegare al segnale setting_wanted della pausa. Fuori dai limiti si ferma al limite.
func on_setting_wanted(id: StringName, wanted: int) -> void:
	var setting: SettingData = config.find(id)
	if setting == null:
		return
	var kept: int = clampi(wanted, setting.lowest, setting.highest)
	if kept == _values[id]:
		return
	_values[id] = kept
	_save()
	_tell(id)
	settings_changed.emit(_values.duplicate())


## Da collegare al segnale defaults_wanted della pausa.
func on_defaults_wanted() -> void:
	for setting: SettingData in config.settings:
		on_setting_wanted(setting.id, setting.start)


## Da collegare al segnale style_changed di CameraLook: il tasto T vale come l'opzione.
func on_style_changed(hold: bool) -> void:
	on_setting_wanted(LOOK_HOLD, int(hold))


## Lo schermo intero si può chiedere solo se il gioco ha una finestra sua: dentro la
## scheda "Gioco" dell'editor di Godot, no.
static func has_own_window() -> bool:
	return DisplayServer.get_name() != "headless" and not Engine.is_embedded_in_editor()


func _load() -> void:
	var file: ConfigFile = ConfigFile.new()
	# Un file che manca o è rovinato vale come nessuna scelta.
	var readable: bool = FileAccess.file_exists(config.path) and file.load(config.path) == OK
	for setting: SettingData in config.settings:
		var saved: Variant = file.get_value(SECTION, setting.id, setting.start) if readable else setting.start
		var fits: bool = saved is int and saved >= setting.lowest and saved <= setting.highest
		_values[setting.id] = saved if fits else setting.start


func _save() -> void:
	var file: ConfigFile = ConfigFile.new()
	for id: StringName in _values:
		file.set_value(SECTION, id, _values[id])
	if file.save(config.path) != OK:
		push_warning("Le opzioni non si salvano in %s" % config.path)


func _tell_all() -> void:
	for id: StringName in _values:
		_tell(id)
	settings_changed.emit(_values.duplicate())


func _tell(id: StringName) -> void:
	match id:
		MUSIC, EFFECTS:
			volumes_changed.emit(_volume(MUSIC), _volume(EFFECTS))
		SHAKE:
			shake_share_changed.emit(config.find(SHAKE).share(_values[SHAKE]))
		LOOK_SPEED:
			look_speed_changed.emit(float(_values[LOOK_SPEED]) / config.find(LOOK_SPEED).start)
		LOOK_HOLD:
			look_hold_changed.emit(_values[LOOK_HOLD] == 1)
		NOTICES:
			notices_open_changed.emit(_values[NOTICES] == 1)
		EVENT_SCENES:
			event_scenes_changed.emit(_values[EVENT_SCENES] == 1)
		FULLSCREEN:
			_apply_fullscreen(_values[FULLSCREEN] == 1)


func _volume(id: StringName) -> float:
	var now: int = _values[id]
	if now <= 0:
		return MUTE_DB
	return config.volume_curve * log(float(now) / config.find(id).start) / log(10.0)


func _apply_fullscreen(wanted: bool) -> void:
	if not has_own_window():
		return
	var full: bool = DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
	if full != wanted:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if wanted else DisplayServer.WINDOW_MODE_WINDOWED)
