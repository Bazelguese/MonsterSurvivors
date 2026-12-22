extends Node
## Prova dei momenti forti del duello (docs/PIANO_REGIA_DUELLO.md, passo G5):
## gli attrezzi (rallentatore, lampi, fogli a terra), l'entrata, CHIUDE!,
## All-Out, il turno del boss, metà vita, il finale, e duelli interi.
## Opzioni dopo "--": --quit-at-end (codice 1 se qualcosa non va),
## --only=<pezzo> una parte sola (tools, entrance, closing, allout, boss, rage,
## ending, whole).

const DUEL_SCENE: PackedScene = preload("res://scenes/boss_duel.tscn")
const SQUAD: DuelSetup = preload("res://data/duel/prova_famiglie.tres")
const FOURTH: MonsterData = preload("res://data/monsters/lemure.tres")
const CONFIG: DuelStageConfig = preload("res://data/config/duel_stage.tres")
const NEAR: float = 0.03
const FRAME: float = 0.035

var _scene: Node3D
var _duel: DuelSystem
var _stage: DuelStage
var _hud: DuelHud
var _camera: DuelCamera
## [nome del segnale, quando, argomenti], in ordine: del duello e della scena.
var _events: Array[Array] = []
var _clock: float = 0.0
## Quanto correva la scena a ogni fotogramma: [quando, velocità degli effetti].
var _pace: float = 1.0
var _only: String = ""
var _checks: int = 0
var _failures: int = 0


func _ready() -> void:
	for option: String in OS.get_cmdline_user_args():
		if option.begins_with("--only="):
			_only = option.trim_prefix("--only=")
	if _part("tools"):
		await _check_tools()
		await _check_ground_sheets()
	print("I momenti forti del duello: %s (%d controlli)." % ["tutto come previsto" if _failures == 0 else "%d ERRORI" % _failures, _checks])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failures == 0 else 1)


func _part(what: String) -> bool:
	return _only.is_empty() or _only == what


func _process(delta: float) -> void:
	_clock += delta


# --- Gli attrezzi ---

func _check_tools() -> void:
	await _open(3)
	_stage.slow(0.4)
	_check("rallentatore: gli effetti rallentano", is_equal_approx(_pace, CONFIG.slow_pace) and CONFIG.slow_pace < 0.5, "%.2f" % _pace)
	_check("rallentatore: camera, bagliori e figure con loro", _paces() == [CONFIG.slow_pace, CONFIG.slow_pace, CONFIG.slow_pace], str(_paces()))
	await _pause(0.3)
	_check("rallentatore: dura quanto si è chiesto", is_equal_approx(_pace, CONFIG.slow_pace))
	await _pause(0.15)
	_check("rallentatore: poi tutto torna normale", is_equal_approx(_pace, 1.0) and _paces() == [1.0, 1.0, 1.0], str(_paces()))
	_stage.slow(5.0)
	_stage.on_boss_attack_started(null, 0)
	_check("coi colpi del boss in arrivo niente rallentatore", is_equal_approx(_pace, 1.0))
	_stage.slow(5.0)
	_check("e non riparte finché arrivano", is_equal_approx(_pace, 1.0))
	_stage.on_boss_attack_finished()
	_stage.on_pace_changed(3.0)
	_stage.slow(0.6)
	_check("con Invio tenuto anche il rallentatore corre", is_equal_approx(_pace, 3.0 * CONFIG.slow_pace), "%.2f" % _pace)
	await _pause(0.25)
	_check("e finisce prima", is_equal_approx(_pace, 3.0), "%.2f" % _pace)
	_stage.on_pace_changed(1.0)
	# Spento nei dati.
	var numbers: DuelStageConfig = CONFIG.duplicate() as DuelStageConfig
	numbers.slow_strength = 0.0
	numbers.flash_strength = 0.0
	_stage.set("_numbers", numbers)
	_stage.slow(0.4)
	_check("forza zero: nessun rallentatore", is_equal_approx(_pace, 1.0))
	_events.clear()
	_stage.flash_screen(Color.WHITE)
	_check("forza zero: nessun lampo", _count("screen_flashed") == 0)
	_stage.set("_numbers", CONFIG)
	# Un lampo a tutto schermo ogni mezzo secondo, non di più.
	await _pause(0.6)
	_events.clear()
	_stage.flash_screen(Color.WHITE)
	await _pause(0.2)
	_stage.flash_screen(Color.WHITE)
	_check("due lampi vicini: se ne vede uno", _count("screen_flashed") == 1, "%d" % _count("screen_flashed"))
	await _pause(0.4)
	_stage.flash_screen(Color.WHITE)
	_check("dopo mezzo secondo se ne vede un altro", _count("screen_flashed") == 2 and CONFIG.flash_gap >= 0.5, "%d" % _count("screen_flashed"))
	# Un colpo che aspetta e poi scatta è già girato verso il bersaglio.
	var sparks: DuelSparks = _stage.sparks()
	sparks.clear()
	var from: Vector3 = Vector3(6.0, 4.0, -2.6)
	var to: Vector3 = Vector3(-0.6, 1.0, -0.2)
	sparks.fly(from, to, Color.RED, 1.0, 0.6, 0.0, true)
	var least: float = 1.0
	for k: int in 6:
		for node: MeshInstance3D in sparks.get_children():
			if node.visible:
				var view: Basis = sparks.get("_view")
				var flat: Vector3 = (to - from) - view.z * (to - from).dot(view.z)
				least = minf(least, node.basis.x.normalized().dot(flat.normalized()))
		await get_tree().process_frame
	_check("un colpo del boss nasce già girato verso chi colpisce", least > 0.99, "%.2f" % least)


# I fogli stesi: con la camera così bassa si alzano un po' verso chi guarda.
func _check_ground_sheets() -> void:
	await _open(3)
	for title: String in ["VolumeEffects", "AttackEffects"]:
		var effects: Node3D = _scene.get_node(NodePath(title)) as Node3D
		var rise: float = effects.get("flat_rise")
		_check("%s: nel duello i fogli a terra si alzano" % title, rise >= 10.0 and rise <= 30.0, "%.0f" % rise)
		var loose: Node3D = (load("res://scenes/%s.tscn" % title.to_snake_case()) as PackedScene).instantiate() as Node3D
		_check("%s: nella partita restano stesi" % title, is_zero_approx(loose.get("flat_rise")))
		loose.free()
	var view: Basis = CameraConfig.sprite_basis(4.0, -35.0)
	var lying: Array[Vector3] = [Vector3(1.0, 0.0, 0.0), Vector3(0.0, 0.0, -1.0), Vector3.UP]
	for axis: Vector3 in GroundShapes.raised(lying, view, 0.0):
		_check("rialzo zero: niente cambia", lying.has(axis))
	var raised: Array[Vector3] = GroundShapes.raised(lying, view, 16.0)
	var back: Vector3 = Vector3(-view.z.x, 0.0, -view.z.z).normalized()
	var far: float = raised[0].y * lying[0].dot(back) + raised[1].y * lying[1].dot(back)
	_check("il bordo lontano sale di quanto chiesto", is_equal_approx(far, sin(deg_to_rad(16.0))), "%.3f" % far)
	_check("il foglio resta quadrato", is_zero_approx(raised[0].dot(raised[1])) and is_equal_approx(raised[0].length(), 1.0) and raised[2].is_equal_approx(raised[0].cross(raised[1])))


# --- Il duello di prova ---

# Apre il duello con tanti mostri. entrance = si guarda anche l'entrata.
func _open(count: int, entrance: bool = false, change: Callable = Callable()) -> void:
	if _scene != null:
		_scene.queue_free()
		await get_tree().process_frame
	_scene = DUEL_SCENE.instantiate() as Node3D
	add_child(_scene)
	_duel = _scene.get_node(^"DuelSystem") as DuelSystem
	_stage = _scene.get_node(^"DuelStage") as DuelStage
	_hud = _scene.get_node(^"Ui/DuelHud") as DuelHud
	_duel.boss = _duel.boss.duplicate() as BossData
	_duel.boss.max_hp = 90000
	if change.is_valid():
		change.call()
	_events.clear()
	for source: Node in [_duel, _stage]:
		for info: Dictionary in source.get_script().get_script_signal_list():
			var title: String = info["name"]
			if title in ["anchors_changed", "front_anchor_changed", "tilt_changed"]:
				continue
			source.connect(title, func(...args: Array) -> void: _events.append([title, _clock, args]))
	_stage.effects_pace_changed.connect(func(pace: float) -> void: _pace = pace)
	_duel.start(_squad(count))
	_camera = _stage.get("_camera")
	if entrance:
		return
	await _wait_for("choices_offered")
	_duel.set("_focus", 999.0)
	await get_tree().process_frame


func _squad(count: int) -> DuelSetup:
	var setup: DuelSetup = SQUAD.duplicate(true) as DuelSetup
	var fighters: Array[DuelFighter] = []
	for i: int in count:
		var fighter: DuelFighter = SQUAD.fighters[i % SQUAD.fighters.size()].duplicate() as DuelFighter
		if i >= SQUAD.fighters.size():
			fighter.monster = FOURTH
		fighter.stage = 3
		fighters.append(fighter)
	setup.fighters = fighters
	return setup


# Quanto corrono camera, bagliori e la più lenta e la più svelta delle figure.
func _paces() -> Array:
	var all: Array = []
	for figure: DuelFigure in (_stage.get("_fighters") as Array) + [_stage.get("_tamer"), _stage.get("_boss")]:
		all.append(figure.speed)
	return [snappedf(_camera.speed, 0.001), snappedf(_stage.sparks().speed, 0.001), snappedf(all.min(), 0.001) if is_equal_approx(all.min(), all.max()) else -1.0]


func _count(what: String) -> int:
	return _events.filter(func(event: Array) -> bool: return event[0] == what).size()


## Quando è successo la prima volta (-1 = mai).
func _when(what: String) -> float:
	for event: Array in _events:
		if event[0] == what:
			return event[1]
	return -1.0


func _args(what: String) -> Array:
	for event: Array in _events:
		if event[0] == what:
			return event[2]
	return []


func _wait_for(what: String, count: int = 1, limit: float = 12.0) -> void:
	var from: float = _clock
	while _count(what) < count:
		if _clock - from > limit:
			_check("arriva %s" % what, false, "mai in %.0f s" % limit)
			return
		await get_tree().process_frame


func _pause(seconds: float) -> void:
	var from: float = _clock
	while _clock - from < seconds:
		await get_tree().process_frame


func _check(what: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	if not ok:
		_failures += 1
	print("[%s] %s%s" % ["ok" if ok else "NO", what, "" if ok or detail == "" else " — " + detail])
