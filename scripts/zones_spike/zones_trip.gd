class_name ZonesTrip
extends Node
## Il viaggio intero della prova sulla brughiera, coi tasti: si apre la brughiera vera,
## si liberano due roccaforti, si entra nella tana, si fa cadere il gigante, si apre il duello col boss alla
## forza di partenza, si esce e ci si ritrova nella brughiera con lo stesso primo mostro. Sta alla
## radice, così resta viva quando le scene cambiano: lo lancia ZonesChecks (--only=trip).

const MOOR: String = "res://scenes/moor.tscn"
const START_KEYS: Array[Key] = [KEY_Z, KEY_1, KEY_ENTER, KEY_ENTER, KEY_ENTER]
## Chi segue, due volte: la prima delle tre, con le mosse già segnate.
const OFFER_KEYS: Array[Key] = [KEY_1, KEY_ENTER]
const OFFER_PAUSE: int = 60
const LONGEST: int = 900

var _checks: int = 0
var _failures: int = 0


func _ready() -> void:
	_go.call_deferred()


func _go() -> void:
	get_tree().change_scene_to_file(MOOR)
	await _until(func() -> bool: return _now(MOOR))
	await _frames(5)
	for code: Key in START_KEYS:
		await _key(code)
	await _take_offers()
	var game: Node = get_tree().current_scene
	var config: ZonesConfig = (game.get_node("ZonesWar") as ZonesWar).config
	var squad: Array = (game.get_node("DuelGate") as DuelGate).snapshot().fighters.map(func(who: DuelFighter) -> MonsterData: return who.monster)
	(game.get_node("ZonesLair") as ZonesLair).on_stronghold_freed(0)
	(game.get_node("ZonesLair") as ZonesLair).on_stronghold_freed(1)
	var tamer: Tamer = game.get_node("Tamer")
	tamer.global_position = Vector3(config.lair.x, 0.0, config.lair.y)
	tamer.position_changed.emit(tamer.global_position)
	await _frames(5)
	await _key(KEY_E)
	await _frames(40)
	await _key(KEY_1)
	var giant: ZonesGiant = game.get_node("ZonesGiant")
	# La scena in cui esce si salta con Invio.
	await _frames(60)
	await _key(KEY_ENTER)
	await _until(func() -> bool: return giant.is_fighting())
	_check("nella tana si affronta il gigante", giant.is_fighting())
	giant._begin(ZonesGiant.Phase.STUCK, 3.0)
	giant._fall()
	await _until(func() -> bool: return get_tree().current_scene != null and get_tree().current_scene.has_node("BossDuel"))
	await _frames(10)
	var opened: bool = get_tree().current_scene.has_node("BossDuel")
	_check("dalla tana si apre il duello", opened)
	if opened:
		var duel: DuelSystem = get_tree().current_scene.get_node("BossDuel/DuelSystem")
		_check("il boss ha la vita di chi entra presto", duel._boss_max_hp == roundi(duel.boss.max_hp * config.boss_life.x), "%d" % duel._boss_max_hp)
		_check("e comincia a terra", duel._down and duel._setup.boss_starts_down)
		_check("con la squadra della brughiera", duel._setup.fighters.map(func(who: DuelFighter) -> MonsterData: return who.monster) == squad)
		(get_tree().current_scene.get_node("BossDuel/Ui/DuelHud") as DuelHud).exit_requested.emit()
		await _until(func() -> bool: return _now(MOOR))
		await _frames(20)
		await _take_offers()
		_check("finito il duello si torna nella brughiera", _now(MOOR))
		var again: Node = get_tree().current_scene
		var new_squad: Array = (again.get_node("DuelGate") as DuelGate).snapshot().fighters.map(func(who: DuelFighter) -> MonsterData: return who.monster)
		_check("e si riparte con lo stesso primo mostro, e due offerti", new_squad.size() == 3 and new_squad[0] == squad[0])
		_check("con la tana di nuovo chiusa", not (again.get_node("ZonesLair") as ZonesLair).is_open())
	print("PROVA BRUGHIERA: %d controlli, %d sbagliati" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 or _checks != 8 else 0)


# Il primo mostro è scelto: si prendono gli altri due fra quelli offerti.
func _take_offers() -> void:
	for place: int in 2:
		for code: Key in OFFER_KEYS:
			await _frames(OFFER_PAUSE)
			await _key(code)
	await _frames(5)


func _now(scene: String) -> bool:
	return get_tree().current_scene != null and get_tree().current_scene.scene_file_path == scene


func _until(done: Callable) -> void:
	for n: int in LONGEST:
		if done.call():
			return
		await get_tree().process_frame


func _frames(count: int) -> void:
	for n: int in count:
		await get_tree().process_frame


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)


func _check(what: String, good: bool, detail: String = "") -> void:
	_checks += 1
	_failures += 0 if good else 1
	print("%s %s%s" % ["ok  " if good else "NO  ", what, "" if detail.is_empty() else " (%s)" % detail])
