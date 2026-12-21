extends Node3D
## Prova della minimappa a radar (passo H3 del "Piano: HUD a striscia e
## radar" in docs/DIARIO.md), con l'orda, il domatore e la camera veri.
## Niente al caso: i nemici si fanno nascere e poi si mettono a mano dove
## serve, inchiodati. Controlla il segnale nuovo dell'orda (solo i nemici
## comuni entro il raggio, mai gli élite, mai più del massimo, niente senza il
## file del radar) e quello che il radar mostra: puntini, élite dentro e fuori
## raggio, corpi a terra, conteggio, riquadro della camera.
## Scena: scenes/tests/test_minimap.tscn.
## Opzioni dopo "--": --quit-at-end (si chiude da sola, esce con 1 se
## qualcosa non torna); --pose=1 per la fotografia (orda attorno, un élite
## vicino, uno lontano, un corpo a terra, il bordo dell'arena).

const COMMON: int = 0
const ELITE: int = 1
const KILL_DAMAGE: float = 10000000.0
## Secondi (veri) di attesa massima per un evento.
const WAIT_LIMIT: float = 5.0

@onready var _horde: Horde = $Horde
@onready var _tamer: Node3D = $Tamer
@onready var _map: Minimap = $Minimap

var _config: MinimapConfig
var _reports: int = 0
var _last_center: Vector2 = Vector2.INF
var _last_positions: PackedVector2Array = PackedVector2Array()
var _checks: int = 0
var _failed: int = 0


func _ready() -> void:
	var pose: int = 0
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pose="):
			pose = int(arg.trim_prefix("--pose="))
	_config = _map.config
	_horde.radar_changed.connect(func(center: Vector2, positions: PackedVector2Array) -> void:
		_reports += 1
		_last_center = center
		_last_positions = positions)
	await _frames(3)
	print("Prova della minimappa a radar")
	if pose > 0:
		await _pose()
		return
	await _check_signal()
	await _check_thinning()
	await _check_elites()
	await _check_view()
	await _check_off()
	print("Minimappa: %s (%d controlli%s)." % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON TORNA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failed += 1
	print("  %s %s" % ["ok" if ok else "NO", what])


func _frames(count: int) -> void:
	for n: int in count:
		await get_tree().process_frame


# Aspetta il prossimo radar_changed (falso se non arriva in tempo).
func _next_report() -> bool:
	var before: int = _reports
	var waited: float = 0.0
	while _reports == before and waited < WAIT_LIMIT:
		await get_tree().process_frame
		waited += get_process_delta_time()
	return _reports > before


func _tamer_pos() -> Vector2:
	return Vector2(_tamer.global_position.x, _tamer.global_position.z)


func _move_tamer(at: Vector2) -> void:
	_tamer.global_position = Vector3(at.x, _tamer.global_position.y, at.y)
	_tamer.position_changed.emit(_tamer.global_position)
	await _frames(2)


# Fa nascere nemici comuni e li mette, fermi, in quei punti.
func _place_commons(points: PackedVector2Array) -> void:
	var first: int = _horde._count
	_horde.spawn(points.size(), COMMON)
	for k: int in points.size():
		_pin(first + k, points[k])


func _spawn_elite(at: Vector2) -> int:
	_horde.on_elite_requested(_horde.enemy_types[ELITE])
	var i: int = _horde._count - 1
	_pin(i, at)
	await _frames(2)
	return _horde._elite_id[i]


func _pin(i: int, at: Vector2) -> void:
	_horde._pos[i] = at
	_horde._knock[i] = Vector2.ZERO
	_horde._pin_left[i] = INF


func _move_elite(id: int, at: Vector2) -> void:
	for i: int in _horde._count:
		if _horde._elite_id[i] == id:
			_horde._pos[i] = at
	await _frames(2)


func _kill_at(at: Vector2) -> void:
	var attack: AttackInfo = AttackInfo.new(KILL_DAMAGE, null, false)
	attack.leaves_mark = false
	attack.single_target = true
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, at, at, 0.3, attack)
	await _frames(3)


func _check_signal() -> void:
	_check(_horde.radar == _config and _config != null and _config.radius > 0.0, "l'orda e il radar leggono lo stesso file (raggio %.0f)" % _config.radius)
	var came: bool = await _next_report()
	_check(came and _last_positions.is_empty() and _map.dot_count() == 0, "senza nemici il segnale arriva vuoto e il radar non ha puntini")
	var center: Vector2 = _tamer_pos()
	var near: PackedVector2Array = PackedVector2Array([center + Vector2(4.0, 0.0), center + Vector2(-10.0, 6.0), center + Vector2(0.0, -20.0),
			center + Vector2(15.0, 15.0), center + Vector2(-_config.radius + 2.0, 0.0)])
	var far: PackedVector2Array = PackedVector2Array([center + Vector2(_config.radius + 3.0, 0.0), center + Vector2(0.0, -_config.radius - 8.0),
			center + Vector2(40.0, 40.0)])
	_place_commons(near)
	_place_commons(far)
	await _next_report()
	await _next_report()
	var inside: bool = true
	for point: Vector2 in _last_positions:
		inside = inside and point.distance_to(center) <= _config.radius + 0.01
	_check(_last_positions.size() == near.size() and inside, "8 nemici, 5 nel raggio: il segnale ne porta %d, tutti nel raggio" % _last_positions.size())
	_check(_last_center.is_equal_approx(center), "e dice dov'è il domatore")
	await _frames(1)
	_check(_map.dot_count() == near.size(), "il radar mostra %d puntini" % _map.dot_count())
	_check(_map.count_text() == "NEMICI  8", "sotto il cerchio il conteggio di tutti (\"%s\")" % _map.count_text())
	# Il tempo fra due invii è quello del file (tempo vero).
	var start: int = Time.get_ticks_msec()
	await _next_report()
	await _next_report()
	await _next_report()
	var each: float = (Time.get_ticks_msec() - start) / 3000.0
	_check(each > _config.interval * 0.6 and each < _config.interval * 2.5, "un invio ogni %.2f s circa (nel file %.2f)" % [each, _config.interval])
	# Il domatore si sposta: il centro lo segue.
	await _move_tamer(center + Vector2(6.0, 0.0))
	await _next_report()
	_check(_last_center.is_equal_approx(center + Vector2(6.0, 0.0)), "spostato il domatore, il centro del radar lo segue")
	await _move_tamer(center)


func _check_thinning() -> void:
	var center: Vector2 = _tamer_pos()
	var crowd: PackedVector2Array = PackedVector2Array()
	var many: int = _config.max_points + 150
	for k: int in many:
		var angle: float = TAU * k / many
		crowd.append(center + Vector2(cos(angle), sin(angle)) * (8.0 + 20.0 * (k % 7) / 7.0))
	_place_commons(crowd)
	await _next_report()
	await _next_report()
	await _frames(1)
	_check(_last_positions.size() <= _config.max_points and _last_positions.size() > _config.max_points / 3, "%d nemici nel raggio: il segnale ne porta %d (massimo %d)" % [many + 5, _last_positions.size(), _config.max_points])
	_check(_map.dot_count() == _last_positions.size(), "e il radar ne mostra altrettanti")
	_check(_map.count_text() == "NEMICI  %d" % (many + 8), "il conteggio resta quello vero (\"%s\")" % _map.count_text())


func _check_elites() -> void:
	var center: Vector2 = _tamer_pos()
	var commons: int = _last_positions.size()
	var id: int = await _spawn_elite(center + Vector2(10.0, 0.0))
	await _next_report()
	await _frames(1)
	var zoom: float = _config.diameter * 0.5 / _config.radius
	_check(_map.elite_count() == 1 and not _map.is_outside(center + Vector2(10.0, 0.0)), "un élite vicino: il radar ne mostra uno, dentro il cerchio")
	_check(_map.mark_at(center + Vector2(10.0, 0.0)).is_equal_approx(Vector2(10.0 * zoom, 0.0)), "al suo posto: a destra del centro, %.0f pixel" % (10.0 * zoom))
	_check(_last_positions.size() == commons, "l'élite non è fra i puntini dell'orda (%d come prima)" % _last_positions.size())
	_check(_map.count_text().ends_with("ÉLITE  1"), "il conteggio lo dice (\"%s\")" % _map.count_text())
	# Lontano: una freccia sul bordo, nella sua direzione.
	var far: Vector2 = center + Vector2(0.0, -_config.radius - 24.0)
	await _move_elite(id, far)
	var mark: Vector2 = _map.mark_at(far)
	_check(_map.is_outside(far) and is_equal_approx(mark.length(), _config.diameter * 0.5) and mark.y < 0.0 and absf(mark.x) < 0.01, "più lontano del raggio: sul bordo, in alto (%.0f, %.0f)" % [mark.x, mark.y])
	# Sconfitto: sparisce dai vivi e compare come corpo del patto.
	var body: Vector2 = center + Vector2(-8.0, 5.0)
	await _move_elite(id, body)
	await _kill_at(body)
	_check(_map.elite_count() == 0 and _map.corpse_count() == 1, "sconfitto: non è più fra i vivi, c'è un corpo a terra (%d, %d)" % [_map.elite_count(), _map.corpse_count()])
	_check(not _map.count_text().contains("ÉLITE"), "e il conteggio non lo conta più (\"%s\")" % _map.count_text())


func _check_view() -> void:
	await _frames(2)
	var view: PackedVector2Array = _map.get("_view")
	_check(view.size() == 4, "il riquadro della camera ha quattro angoli")
	if view.size() == 4:
		_check(view[0].y < 0.0 and view[1].y < 0.0 and view[2].y > view[0].y and view[3].y > view[1].y, "il lato lontano è in alto (nord in alto)")
		_check(view[1].x - view[0].x > view[2].x - view[3].x, "ed è più largo di quello vicino (%.0f contro %.0f pixel)" % [view[1].x - view[0].x, view[2].x - view[3].x])
		var rim: float = _config.diameter * 0.5
		_check(view[0].length() < rim and view[1].length() < rim, "tutto lo schermo sta dentro il cerchio: il radar vede più lontano dello schermo")


func _check_off() -> void:
	_horde.radar = null
	var before: int = _reports
	await get_tree().create_timer(_config.interval * 3.0).timeout
	_check(_reports == before, "senza il file del radar l'orda non manda niente")
	_horde.radar = _config


# Per la fotografia: orda a gruppi, un élite vicino, uno lontano, un corpo, il bordo dell'arena.
func _pose() -> void:
	var half: float = _map.arena.size * 0.5
	await _move_tamer(Vector2(half - 22.0, 0.0))
	var center: Vector2 = _tamer_pos()
	var crowd: PackedVector2Array = PackedVector2Array()
	var seed_value: int = 7
	for group: Vector3 in [Vector3(-12.0, -20.0, 60.0), Vector3(14.0, -6.0, 45.0), Vector3(-4.0, 12.0, 80.0), Vector3(-26.0, 4.0, 28.0), Vector3(6.0, 26.0, 30.0)]:
		for k: int in int(group.z):
			seed_value = (seed_value * 16807) % 2147483647
			var angle: float = TAU * float(seed_value % 1000) / 1000.0
			seed_value = (seed_value * 16807) % 2147483647
			var away: float = sqrt(float(seed_value % 1000) / 1000.0) * 8.0
			crowd.append(center + Vector2(group.x, group.y) + Vector2(cos(angle), sin(angle)) * away)
	_place_commons(crowd)
	await _spawn_elite(center + Vector2(-16.0, -14.0))
	var body: Vector2 = center + Vector2(-9.0, 7.0)
	await _spawn_elite(body)
	await _kill_at(body)
	await _spawn_elite(center + Vector2(-60.0, -40.0))
