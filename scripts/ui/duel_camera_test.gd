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
	# Qui si prova la difesa di prima (parate e schivate); gli interventi li prova test_duel_interventions.
	(load("res://data/config/duel.tres") as DuelConfig).interventions = false
	(load("res://data/config/duel.tres") as DuelConfig).orders = false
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
	_step(CONFIG.creep_seconds)
	var off: float = 0.0
	for view: Vector2 in _views:
		off = maxf(off, absf(view.y - CONFIG.choice_shot.turn))
	_check("ondeggia quanto dicono i dati", off > CONFIG.sway_turn * 0.8 and off <= CONFIG.sway_turn + 0.01, "%.2f gradi" % off)
	# Intanto si avvicina piano, senza passare il segno.
	var full: float = CONFIG.choice_shot.distance
	var now: float = _camera.position.distance_to(CONFIG.choice_shot.look_at)
	_check("mentre si sceglie si avvicina piano", CONFIG.creep > 0.0 and is_equal_approx(now, full * (1.0 - CONFIG.creep)), "%.2f, da %.2f" % [now, full])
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
	# Alle spalle di ognuno: lui si vede dove si vedeva il primo, grande uguale
	# anche se è piccolo, e il boss resta dalla stessa parte.
	for plain: DuelShot in [CONFIG.choice_shot, CONFIG.defense_shot, CONFIG.confirm_shot]:
		var first: Vector2 = _seen(plain, CONFIG.front())
		var head: Vector2 = _seen(plain, CONFIG.front() + Vector3.UP * CONFIG.full_side)
		var boss: Vector2 = _seen(plain, CONFIG.boss_at)
		for place: Vector3 in CONFIG.places(4):
			for near: float in [1.0, CONFIG.nearest]:
				var side: float = CONFIG.full_side * near
				var shot: DuelShot = CONFIG.follow(plain, place, side)
				_check("alle spalle: si vede dove si vedeva il primo, piedi e testa", _seen(shot, place).distance_to(first) < 0.002 and _seen(shot, place + Vector3.UP * side).distance_to(head) < 0.002, str(_seen(shot, place)))
				_check("alle spalle: il boss resta davanti a lui", absf(_seen(shot, CONFIG.boss_at).x - boss.x) < 0.09, "%.2f, prima %.2f" % [_seen(shot, CONFIG.boss_at).x, boss.x])
				_check("alle spalle: sa da quale viene", shot.origin() == plain)
			_check("chi è minuscolo non si guarda da più vicino di così", is_equal_approx(CONFIG.follow(plain, place, 0.2).distance, plain.distance * CONFIG.nearest))


# Dove si vede un punto (da 0 a 1 sullo schermo) da un'inquadratura.
func _seen(shot: DuelShot, point: Vector3) -> Vector2:
	_camera.go(shot, 0.0)
	return _camera.project_at_arrival(point)


func _check_hold() -> void:
	_camera.setup(CONFIG)
	_camera.go(CONFIG.defense_shot, 0.5)
	_step(1.0)
	_camera.hold()
	_views.clear()
	var still: Transform3D = _camera.transform
	_camera.shake(1.0)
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
