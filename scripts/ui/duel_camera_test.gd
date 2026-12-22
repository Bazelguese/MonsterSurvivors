extends Node3D
## Prova della camera del duello (docs/PIANO_REGIA_DUELLO.md, passo G2): nella
## scelta non è mai ferma, coi colpi in arrivo lo è del tutto.
## Opzione dopo "--": --quit-at-end (codice 1 se qualcosa non va).

const CONFIG: DuelStageConfig = preload("res://data/config/duel_stage.tres")

var _camera: DuelCamera
var _views: Array[Vector2] = []
var _checks: int = 0
var _failures: int = 0


func _ready() -> void:
	# Niente entrata del boss: la guarda test_duel_moments.
	DuelStage.DEFAULT_CONFIG.set(&"entrance", false)
	_camera = DuelCamera.new()
	add_child(_camera)
	_camera.view_changed.connect(func(tilt: float, turn: float) -> void: _views.append(Vector2(tilt, turn)))
	_camera.set_process(false)  # l'orologio lo muove la prova
	_check_choice()
	_check_moves()
	_check_hold()
	_check_strength()
	_check_speed()
	print("La camera del duello: %s (%d controlli)." % ["tutto come previsto" if _failures == 0 else "%d ERRORI" % _failures, _checks])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failures == 0 else 1)


func _step(seconds: float) -> void:
	for k: int in roundi(seconds * 60.0):
		_camera.advance(1.0 / 60.0)


func _check_choice() -> void:
	_camera.setup(CONFIG)
	_camera.go(CONFIG.choice_shot, 0.4, 1.0)
	_step(2.0)
	_views.clear()
	var stills: int = 0
	var widest: float = 0.0
	var last: Transform3D = _camera.transform
	for k: int in 600:
		_step(1.0 / 60.0)
		if _camera.transform.is_equal_approx(last):
			stills += 1
		last = _camera.transform
		var seen: Vector2 = _camera.unproject_position(CONFIG.choice_shot.look_at) - get_viewport().get_visible_rect().size * 0.5
		widest = maxf(widest, seen.length())
	_check("nella scelta la camera non è mai ferma", stills == 0, "%d fotogrammi fermi su 600" % stills)
	_check("ma il centro della scena resta al centro", widest < 2.0, "%.1f pixel" % widest)
	var off: float = 0.0
	for view: Vector2 in _views:
		off = maxf(off, absf(view.y - CONFIG.choice_shot.turn))
	_check("ondeggia quanto dicono i dati", off > CONFIG.sway_turn * 0.8 and off <= CONFIG.sway_turn + 0.01, "%.2f gradi" % off)
	_check("e dice a tutti com'è girata", _views.size() > 300, "%d volte" % _views.size())


func _check_moves() -> void:
	_camera.setup(CONFIG)
	_camera.go(CONFIG.strike_shot, 0.3)
	_check("sa dove arriverà", _camera.aim() == CONFIG.strike_shot)
	var early: Vector2 = _camera.project_at_arrival(CONFIG.boss_at)
	_step(0.15)
	_check("a metà strada è in mezzo", not _camera.position.is_equal_approx(CONFIG.strike_shot.eye()) and not _camera.position.is_equal_approx(CONFIG.wide_shot.eye()))
	_step(0.4)
	_check("arriva sull'inquadratura", _camera.position.is_equal_approx(CONFIG.strike_shot.eye()) and is_equal_approx(_camera.fov, CONFIG.strike_shot.fov))
	var size: Vector2 = get_viewport().get_visible_rect().size
	# La pendenza dell'orizzonte non è contata: pochi pixel.
	_check("i punti previsti sono quelli veri", (_camera.unproject_position(CONFIG.boss_at) / size).distance_to(early) < 0.03, str(early))
	var before: float = _camera.position.distance_to(CONFIG.front())
	_camera.push(CONFIG.front())
	_step(CONFIG.push_seconds * 0.5)
	_check("la spinta va verso la punta", before - _camera.position.distance_to(CONFIG.front()) > CONFIG.push_distance * 0.7)
	_step(CONFIG.push_seconds)
	_check("e torna da sola", _camera.position.is_equal_approx(CONFIG.strike_shot.eye()))
	# A / D a raffica: le spinte si sommano senza scatti. Il passo più lungo
	# fra due fotogrammi resta quello di una spinta sola.
	var single: float = _longest_step([0.0])
	for gap: float in [0.1, 0.2, 0.3, 0.45]:
		var burst: float = _longest_step([0.0, gap, gap, gap])
		_check("spinte ogni %.2f s: nessuno scatto" % gap, burst < single * 1.6, "%.3f contro %.3f" % [burst, single])


# Una spinta dopo ognuna di queste attese, alternando il punto: il passo più lungo.
func _longest_step(gaps: Array) -> float:
	var longest: float = 0.0
	var last: Vector3 = _camera.position
	for k: int in gaps.size() + 1:
		var wait: float = gaps[k] if k < gaps.size() else 1.0
		for frame: int in roundi(wait * 60.0):
			_step(1.0 / 60.0)
			longest = maxf(longest, _camera.position.distance_to(last))
			last = _camera.position
		if k < gaps.size():
			_camera.push(CONFIG.front())
	return longest


func _check_hold() -> void:
	_camera.setup(CONFIG)
	_camera.go(CONFIG.defense_shot, 0.5)
	_step(1.0)
	_camera.hold()
	_views.clear()
	var still: Transform3D = _camera.transform
	_camera.shake(1.0)
	_camera.push(CONFIG.front())
	_camera.go(CONFIG.close_shot, 0.2)
	var moved: bool = false
	for k: int in 120:
		_step(1.0 / 60.0)
		moved = moved or _camera.transform != still
	_check("coi colpi in arrivo è ferma, qualunque cosa le si chieda", not moved and _views.is_empty())
	_camera.release()
	_step(0.5)
	_check("poi va dove le era stato chiesto", _camera.position.is_equal_approx(CONFIG.close_shot.eye()))
	# Fermata a metà strada (non dovrebbe succedere): sta già sull'inquadratura.
	_camera.go(CONFIG.defense_shot, 1.0)
	_step(0.2)
	_camera.hold()
	_check("fermata per strada: è già arrivata", _camera.position.is_equal_approx(CONFIG.defense_shot.eye()))
	# Anche se stava ondeggiando.
	_camera.release()
	_camera.go(CONFIG.choice_shot, 0.1, 1.0)
	_step(1.0)
	_camera.hold()
	still = _camera.transform
	_step(0.5)
	_check("ferma anche se stava ondeggiando", _camera.transform == still)
	_camera.setup(CONFIG)
	_check("ricominciare la libera", not _camera.is_held())


func _check_strength() -> void:
	var calm: DuelStageConfig = CONFIG.duplicate() as DuelStageConfig
	for strength: float in [1.0, 0.0]:
		calm.shake_strength = strength
		_camera.setup(calm)
		_camera.shake(0.3)
		var far: float = 0.0
		for k: int in 30:
			_step(1.0 / 60.0)
			far = maxf(far, _camera.position.distance_to(calm.wide_shot.eye()))
		_check("scossa con forza %.0f" % strength, far > 0.1 if strength > 0.0 else far < 0.0001, "%.3f" % far)
		_step(1.0)
		_check("dopo la scossa torna al suo posto (forza %.0f)" % strength, _camera.position.is_equal_approx(calm.wide_shot.eye()))


func _check_speed() -> void:
	_camera.setup(CONFIG)
	_camera.speed = 3.0
	_camera.go(CONFIG.choice_shot, 0.9)
	_step(0.32)
	_check("con Invio tenuto arriva in un terzo del tempo", _camera.position.is_equal_approx(CONFIG.choice_shot.eye()))
	_camera.speed = 1.0


func _check(what: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	if not ok:
		_failures += 1
	print("[%s] %s%s" % ["ok" if ok else "NO", what, "" if ok or detail == "" else " — " + detail])
