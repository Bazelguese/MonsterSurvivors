extends Node
## I controlli della prova "partire da soli" (docs/superpowers/plans/2026-12-27-collezione-q1-partire-da-soli.md):
## la creatura vicino alla partenza, dal sorteggio al patto. Gira in scenes/moor_solo.tscn.
## tools/godot.sh --headless --fixed-fps 60 --path . scenes/tests/test_zones_solo.tscn -- --quit-at-end
## A pezzi, da lanciare insieme: --only=draw|meet|leave. Con --shots=<cartella> e lo schermo finto fotografa i momenti e basta.

const EXPECTED: int = 56
const CODES: int = 30

@onready var _tamer: Tamer = $Main/Tamer
@onready var _horde: ZonesHorde = $Main/Horde
@onready var _first: ZonesFirst = $Main/ZonesFirst
@onready var _hud: ZonesFirstHud = $Main/ZonesFirstHud
@onready var _draw: ZonesDraw = $Main/ZonesDraw
@onready var _squad: Squad = $Main/Squad
@onready var _reserve: ReserveSystem = $Main/Reserve
@onready var _pact: PactSystem = $Main/PactSystem
@onready var _pact_screen: PactScreen = $Main/PactScreen
@onready var _time: TimeSystem = $Main/TimeSystem
@onready var _ride: ZonesRide = $Main/ZonesRide
@onready var _notices: HudNotices = ($Main/Hud as Hud).piece(HudMessage.Zone.NOTICE)

var _config: ZonesConfig
var _field: PackedInt32Array = PackedInt32Array()
var _radar: PackedVector2Array = PackedVector2Array()
var _shots: String = ""
var _only: String = ""
var _checks: int = 0
var _failures: int = 0
var _errors: ScriptErrors = ScriptErrors.new()


func _enter_tree() -> void:
	OS.add_logger(_errors)
	CollectionSandbox.enter()
	# Le domande hanno la loro prova (test_questions.tscn).
	($Main/SquadSelect as ZonesSquadSelect).questions_first = false
	var draw: ZonesDraw = $Main/ZonesDraw
	draw.with_events = false
	draw.with_storm = false
	draw.with_quarter = false


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
			RenderingServer.render_loop_enabled = false
	_run.call_deferred()


func _run() -> void:
	_tamer.hp_changed.connect(func(hp: int, max_hp: int) -> void:
		if hp < max_hp * 0.6:
			_tamer.on_heal_requested.call_deferred(1.0))
	($Main/ZonesHud as ZonesHud).landmarks_changed.connect(func(spots: PackedVector2Array, _colors: PackedColorArray, _sizes: PackedFloat32Array) -> void: _radar = spots)
	($Main/ProgressionSystem as ProgressionSystem).on_xp_scaled(0.0)
	($Main/MonsterLevels as MonsterLevels).on_xp_scaled(0.0)
	_reserve.field_changed.connect(func(field: PackedInt32Array, _out: PackedInt32Array) -> void: _field = field)
	_draw.code = "PROVA2"
	await _frames(5)
	for code: Key in [KEY_1, KEY_Z, KEY_ENTER]:
		await _key(code)
	await _frames(5)
	_config = ($Main/ZonesWar as ZonesWar).config
	if not _shots.is_empty():
		await _photograph()
		get_tree().quit()
		return
	# I colpi veri della squadra la batterebbero prima del tempo.
	for wire: Signal in [_squad.base_attack_fired, _squad.base_area_attack_fired]:
		for link: Dictionary in wire.get_connections():
			wire.disconnect(link["callable"])
	var groups: Dictionary[String, Callable] = {"draw": _draw_checks, "meet": _meet_and_pact, "leave": _decline_and_leave}
	for group: String in groups:
		if _only.is_empty() or _only == group:
			await groups[group].call()
	OS.remove_logger(_errors)
	CollectionSandbox.leave()
	_check("nessun errore in tutta la prova, di script o del motore", _errors.count == 0 and _errors.engine == 0, _errors.told_all())
	if _only.is_empty() and _checks != EXPECTED:
		_check("i controlli sono tutti", false, "%d su %d" % [_checks, EXPECTED])
	print("DA SOLI, LA PRIMA CREATURA: %d controlli, %d sbagliati" % [_checks, _failures])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failures == 0 else 1)


func _meet_and_pact() -> void:
	await _meet_checks()
	await _pact_checks()


func _decline_and_leave() -> void:
	await _decline_checks()
	await _leave_checks()


# --- Il sorteggio -------------------------------------------------------------------------

func _draw_checks() -> void:
	var lines: Array[MonsterData] = []
	for kind: EnemyData in _draw.config.guardians:
		if not lines.has(kind.monster):
			lines.append(kind.monster)
	var solo: ZonesSoloConfig = _draw.solo
	var wrong: Dictionary[String, int] = {}
	for told: String in ["number", "own", "hard", "cover", "new", "apart", "far", "tight", "same", "changed", "plain"]:
		wrong[told] = 0
	var seen: Dictionary[MonsterData, bool] = {}
	var new_first: int = 0
	var tried: int = 0
	for first: int in lines.size():
		var one: MonsterData = lines[first]
		var fair: Array[MonsterData] = lines.filter(func(line: MonsterData) -> bool: return line != one and not _draw.chart.is_resisted(one.primary_type, line.elements()))
		for n: int in CODES:
			var code: String = "SOLO%02d" % n
			var tamer_class: ClassData = ($Main/SquadSelect as SquadSelect).roster.classes[n % 3]
			_draw.solo = null
			var plain: ZonesConfig = _drawn(code, [one], tamer_class)
			_draw.solo = solo
			wrong["plain"] += 0 if plain.first_kinds.is_empty() and plain.first_spots.is_empty() else 1
			for count: int in [0, 1, 4, 7, 8]:
				var kept: Array[MonsterData] = []
				for k: int in count:
					kept.append(lines[(first + k * (1 + 2 * (n % 2))) % lines.size()])
				_draw.on_collection_told(kept, null, null)
				var drawn: ZonesConfig = _drawn(code, [one], tamer_class)
				tried += 1
				var three: Array[MonsterData] = []
				for kind: EnemyData in drawn.first_kinds:
					three.append(kind.monster)
					seen[kind.monster] = true
				if three.size() != solo.tracks or drawn.first_spots.size() != solo.tracks or three.any(func(line: MonsterData) -> bool: return three.count(line) > 1):
					wrong["number"] += 1
					continue
				wrong["own"] += 1 if three.has(one) else 0
				wrong["hard"] += 1 if three.any(func(line: MonsterData) -> bool: return not fair.has(line)) else 0
				var covers: Callable = func(line: MonsterData) -> bool: return ZonesOffers.covers(_draw.chart, one, line)
				wrong["cover"] += 1 if fair.any(covers) and not three.any(covers) else 0
				var lacks: Callable = func(line: MonsterData) -> bool: return not kept.has(line)
				wrong["new"] += 1 if fair.any(lacks) and not three.any(lacks) else 0
				new_first += 1 if count == 7 and lacks.call(three[0]) else 0
				for k: int in three.size():
					var spot: Vector2 = drawn.first_spots[k]
					for other: int in k:
						var turn: float = (spot - drawn.start).angle_to(drawn.first_spots[other] - drawn.start)
						wrong["apart"] += 1 if absf(rad_to_deg(turn)) < solo.tracks_apart - 0.1 else 0
					var away: float = spot.distance_to(drawn.start)
					wrong["far"] += 1 if away < solo.creature_far.x - 0.1 or away > solo.creature_far.y + 0.1 else 0
					wrong["tight"] += 1 if _room(drawn, spot) < solo.creature_clear - 0.1 or maxf(absf(spot.x), absf(spot.y)) > 225.0 else 0
				if n % 5 == 0:
					var again: ZonesConfig = _drawn(code, [one], tamer_class)
					wrong["same"] += 0 if again.first_kinds == drawn.first_kinds and again.first_spots == drawn.first_spots else 1
				wrong["changed"] += 1 if _told(plain) != _told(drawn) else 0
	_draw.on_collection_told([], null, null)
	print("%d partite sorteggiate" % tried)
	_check("ogni volta tre creature di linee diverse", wrong["number"] == 0, str(wrong["number"]))
	_check("mai la linea che si ha già in squadra", wrong["own"] == 0, str(wrong["own"]))
	_check("nessuna resiste ai suoi colpi", wrong["hard"] == 0, str(wrong["hard"]))
	_check("almeno una copre una debolezza del primo", wrong["cover"] == 0, str(wrong["cover"]))
	_check("almeno una manca alla collezione, finché ce n'è una adatta", wrong["new"] == 0, str(wrong["new"]))
	_check("e non sta sempre nella stessa direzione", new_first > 0 and new_first < lines.size() * CODES * 0.7, str(new_first))
	_check("escono tutte le linee", seen.size() == lines.size(), str(seen.size()))
	_check("in tre direzioni ben diverse", wrong["apart"] == 0, str(wrong["apart"]))
	_check("a poca strada dalla partenza", wrong["far"] == 0, str(wrong["far"]))
	_check("fuori da luoghi, tana e attività, e dentro la mappa", wrong["tight"] == 0, str(wrong["tight"]))
	_check("con lo stesso codice sono le stesse, negli stessi posti", wrong["same"] == 0, str(wrong["same"]))
	_check("il resto della partita è quello di sempre", wrong["changed"] == 0, str(wrong["changed"]))
	_check("e nella partita di sempre non ci sono", wrong["plain"] == 0, str(wrong["plain"]))


func _drawn(code: String, team: Array[MonsterData], tamer_class: ClassData) -> ZonesConfig:
	_draw.on_class_chosen(tamer_class)
	return _draw.draw(code, team)


# Tutto quello che il sorteggio decide, a parole.
func _told(drawn: ZonesConfig) -> String:
	var parts: Array = [drawn.start, drawn.lair, drawn.boss.resource_path if drawn.boss != null else ""]
	for place: StrongholdData in drawn.strongholds:
		parts.append([place.display_name, place.center, place.army, place.element.display_name if place.element != null else "", place.guardian.resource_path if place.guardian != null else "", place.prize.resource_path if place.prize != null else ""])
	for errand: ZonesErrandData in drawn.errands:
		parts.append([errand.kind, errand.at, errand.stops])
	for relic: RelicData in drawn.relics:
		parts.append(relic.resource_path)
	return str(parts)


func _room(drawn: ZonesConfig, spot: Vector2) -> float:
	var room: float = spot.distance_to(drawn.lair) - drawn.lair_radius
	for place: StrongholdData in drawn.places:
		room = minf(room, place.depth(spot))
	for errand: ZonesErrandData in drawn.errands:
		room = minf(room, spot.distance_to(errand.at))
	return room


# --- L'incontro ----------------------------------------------------------------------------

func _meet_checks() -> void:
	var kind: EnemyData = _config.first_kinds[0]
	await _put(_config.start)
	await _frames(20)
	_check("all'inizio lo si legge, e la freccia la indica", _reads("Una creatura qui vicino") and _hud.points(), _titles())
	_check("è un punto sul radar", _radar.has(_first.at()))
	await _seconds(11.0)
	_check("dopo dieci secondi resta la freccia", not _reads("Una creatura qui vicino") and _hud.points() and _first.state() == ZonesFirst.State.WAITING and _creature() < 0, _titles())
	await _put(_first.at() + Vector2(25.0, 0.0))
	await _until(func() -> bool: return _creature() >= 0)
	var i: int = _creature()
	var own: EnemyData = _horde.enemy_types[_horde._type[i]]
	_check("vicina è in campo: piccola, della sua linea, una mossa sola", own.monster == kind.monster and own.stage == 1 and own.elite_techniques.size() == 1 and is_equal_approx(own.sprite_size, _draw.solo.creature_size))
	_check("con la vita dei suoi numeri", absf(_horde._hp[i] - _draw.solo.creature_life) < 0.1, "%.0f" % _horde._hp[i])
	_check("ha il suo disegno", not _horde._kind_is_sprite.has(0))
	_check("da vicino si rilegge cosa fare", _reads("Una creatura qui vicino"), _titles())
	var at: Vector2 = _horde._pos[i]
	await _seconds(2.0)
	_check("se ne sta al suo posto finché non si arriva", at.distance_to(_horde._pos[_creature()]) < 1.0, "%.1f" % at.distance_to(_horde._pos[_creature()]))
	await _key(KEY_1)
	await _seconds(1.0)
	var rode: bool = _ride.mounted() == 0
	await _put(_first.at() + Vector2(10.0, 0.0))
	await _seconds(2.0)
	_check("in sella si scende da soli: chi porta non combatte", rode and _ride.mounted() < 0, str(rode))
	_check("poi viene addosso", _horde._pos[_creature()].distance_to(_at()) < 9.0, "%.1f" % _horde._pos[_creature()].distance_to(_at()))
	# Persa di vista a metà.
	_wound(_draw.solo.creature_life * 0.5)
	await _frames(3)
	at = _horde._pos[_creature()]
	await _put(at + Vector2(0.0, 90.0))
	await _frames(20)
	_check("lontana non è più in campo, e la si può ritrovare", _creature() < 0 and _first.state() == ZonesFirst.State.WAITING and _first.at().distance_to(at) < 3.0 and _hud.points())
	await _put(_first.at() + Vector2(0.0, 20.0))
	await _until(func() -> bool: return _creature() >= 0)
	_check("ritrovata ha la vita di prima", absf(_horde._hp[_creature()] / _draw.solo.creature_life - 0.5) < 0.05, "%.0f" % _horde._hp[_creature()])


# --- Il patto --------------------------------------------------------------------------------

func _pact_checks() -> void:
	_wound(1000.0)
	await _frames(5)
	_check("a zero va a terra, e resta lì", _first.state() == ZonesFirst.State.DOWN and _reads("%s è a terra" % _config.first_kinds[0].monster.name_at(0)), _titles())
	var down: Vector2 = _first.at()
	_check("e lo si legge anche se si è appena andati via", _hud._open_left > 0.0)
	await _put(down + Vector2(0.0, 80.0))
	await _seconds(30.0)
	var signs: Array = ($Main/EliteBars as EliteBars).shown_bars().map(func(bar: Dictionary) -> String: return str(bar.get("text", "")))
	_check("senza un conto alla rovescia", signs == [EliteBars.DEFEATED_WORD], str(signs))
	_check("aspetta anche se ci si allontana", _first.state() == ZonesFirst.State.DOWN and _pact._kinds.size() == 1 and _hud.points() and _radar.has(down), str(_first.state()))
	_check("dopo un po' da lontano resta solo la freccia", not _reads("%s è a terra" % _config.first_kinds[0].monster.name_at(0)), _titles())
	await _put(_body())
	await _until(func() -> bool: return _pact.prompt_id() >= 0)
	await _key(KEY_E)
	await _frames(25)
	_check("E apre il patto", _pact.is_open() and _time.sim_speed == 0.0, _pact_screen.shown_page())
	_check("e dice che entra in campo", _pact_screen.poster().shown_info().contains("entra in campo") and _pact_screen.poster().shown_detail().ends_with(PactScreen.FIELD_TEXT), _pact_screen.poster().shown_info())
	_pact_screen._pick(0)
	await _frames(3)
	_check("con un posto libero non si lascia nessuno", _pact._step in [PactSystem.Step.MOVES, PactSystem.Step.CLOSED], _pact_screen.shown_page())
	if _pact._step == PactSystem.Step.MOVES:
		_pact.on_moves_picked(_pact_screen.picked_moves())
	await _frames(5)
	_check("è in squadra, in campo, allo stadio 1", _squad.monsters.size() == 2 and _squad.monsters[1] == _config.first_kinds[0].monster and _field.has(1), str(_squad.monsters.size()))
	_check("e non la si cerca più", _first.state() == ZonesFirst.State.TAKEN and not _hud.points() and not _radar.has(down))
	var kept_name: String = "%s è con te per sempre" % _config.first_kinds[0].monster.name_at(0)
	_check("resta nella collezione, e lo si legge", _reads(kept_name) and ($Main/StoryKeeper as StoryKeeper).story().kept == [_config.first_kinds[0].monster], _titles())
	await _seconds(2.0)
	_check("la partita va avanti", _time.sim_speed == 1.0 and _squad._world_positions[1].distance_to(_at()) < 12.0, "%.1f" % _squad._world_positions[1].distance_to(_at()))
	($Main/ZonesWar as ZonesWar).stronghold_freed.emit(0)
	await _frames(3)
	_pact.pact_accepted.emit(77, _config.first_kinds[0], null, 1)
	await _frames(3)
	_check("un secondo patto con la stessa linea non annuncia niente", ($Main/StoryKeeper as StoryKeeper).story().kept.size() == 1)
	_check("la prima roccaforte non cambia niente per chi l'ha presa", _first.state() == ZonesFirst.State.TAKEN)


func _decline_checks() -> void:
	await _again()
	await _put(_first.at() + Vector2(12.0, 0.0))
	await _until(func() -> bool: return _creature() >= 0)
	_wound(1000.0)
	await _frames(5)
	await _put(_body())
	await _until(func() -> bool: return _pact.prompt_id() >= 0)
	await _key(KEY_E)
	await _frames(5)
	_pact.on_declined()
	await _frames(5)
	_check("rifiutata resta a terra ancora un momento", _first.state() == ZonesFirst.State.DOWN and _pact._kinds.size() == 1)
	await _put(_first.at() + Vector2(6.0, 0.0))
	await _seconds(_draw.solo.creature_leaves + 1.0)
	_check("poi se ne va, e lo si legge", _first.state() == ZonesFirst.State.GONE and _pact._kinds.is_empty() and _reads("La creatura se n'è andata") and not _hud.points(), _titles())


func _leave_checks() -> void:
	# Mai vista.
	await _again()
	await _put(_config.start)
	($Main/ZonesWar as ZonesWar).stronghold_freed.emit(0)
	await _frames(3)
	_check("caduta la prima roccaforte, quella mai cercata non c'è più", _first.state() == ZonesFirst.State.GONE and not _hud.points())
	# In campo.
	await _again()
	await _put(_first.at() + Vector2(12.0, 0.0))
	await _until(func() -> bool: return _creature() >= 0)
	await _seconds(1.0)
	var near: float = _horde._pos[_creature()].distance_to(_at())
	($Main/ZonesWar as ZonesWar).stronghold_freed.emit(0)
	await _seconds(3.0)
	_check("quella in campo scappa", _creature() >= 0 and _horde._pos[_creature()].distance_to(_at()) > near + 5.0, "%.1f" % near)
	await _until(func() -> bool: return _creature() < 0)
	_check("e sparisce senza patto", _first.state() == ZonesFirst.State.GONE and _pact._kinds.is_empty())
	# A terra: ci si pensa quando si vuole.
	await _again()
	await _put(_first.at() + Vector2(12.0, 0.0))
	await _until(func() -> bool: return _creature() >= 0)
	_wound(1000.0)
	await _frames(5)
	($Main/ZonesWar as ZonesWar).stronghold_freed.emit(0)
	await _seconds(10.0)
	_check("a terra aspetta anche dopo la roccaforte", _first.state() == ZonesFirst.State.DOWN and _pact._kinds.size() == 1)
	await _put(_body())
	await _until(func() -> bool: return _pact.prompt_id() >= 0)
	_check("e il patto si può ancora fare", _pact.prompt_id() >= 0)
	# Colpita mentre scappa.
	await _again()
	await _put(_first.at() + Vector2(12.0, 0.0))
	await _until(func() -> bool: return _creature() >= 0)
	($Main/ZonesWar as ZonesWar).stronghold_freed.emit(0)
	await _seconds(1.0)
	_wound(1000.0)
	await _frames(5)
	_check("mandata a terra mentre scappa si può ancora prendere", _first.state() == ZonesFirst.State.DOWN)
	await _again()
	await _put(_first.at() + Vector2(12.0, 0.0))
	await _until(func() -> bool: return _creature() >= 0)
	($Main/ZonesGiant as ZonesGiant).arena_entered.emit(-1)
	await _frames(3)
	_check("scesi nella tana non c'è più", _first.state() == ZonesFirst.State.GONE)
	# Colpita da lontano mentre si passa in sella.
	await _again()
	await _put(_first.at() + Vector2(25.0, 0.0))
	await _until(func() -> bool: return _creature() >= 0)
	await _key(KEY_1)
	await _seconds(1.0)
	_wound(5.0)
	await _frames(3)
	_check("colpita da lontano non fa scendere di sella", _ride.mounted() == 0)
	await _seconds(8.0)
	_check("si scende quando arriva", _ride.mounted() < 0, "a %.0f" % _horde._pos[_creature()].distance_to(_at()))
	_wound(1000.0)
	await _frames(5)
	($Main/ZonesGiant as ZonesGiant).arena_entered.emit(-1)
	await _frames(3)
	_check("scesi nella tana con lei a terra, le scritte spariscono", _first.state() == ZonesFirst.State.GONE and not _hud.points() and not _radar.has(_first.at()))
	await _put(_at() + Vector2(150.0, 0.0))
	await _seconds(1.0)
	_check("nessuna roccaforte è stata liberata davvero", ($Main/ZonesWar as ZonesWar)._freed.count(1) == 0)


# Una partita nuova, con la stessa mappa: la creatura di nuovo al suo posto.
func _again() -> void:
	for i: int in _horde._count:
		if _horde._elite_id[i] >= 0 and _horde._defeat_left[i] > 0.0:
			_horde._defeat_left[i] = 0.01
	await _put(_config.start)
	await _until(func() -> bool: return _creature() < 0 and _pact._kinds.is_empty())
	_first.on_run_drawn(_config)
	await _frames(3)


# --- Le foto ----------------------------------------------------------------------------------

func _photograph() -> void:
	await _put(_config.start)
	await _seconds(2.0)
	await _shot("1_partenza")
	for tilt: float in [20.0, 45.0, 70.0]:
		($Main/CameraRig as CameraRig)._look_tilt = tilt
		await _put(_first.at() + Vector2(6.0, 9.0))
		await _until(func() -> bool: return _creature() >= 0)
		await _frames(20)
		await _shot("2_vicina_%d" % roundi(tilt))
	_wound(1000.0)
	await _seconds(1.0)
	await _put(_body() + Vector2(1.0, 1.0))
	await _frames(30)
	await _shot("3_a_terra")
	await _key(KEY_E)
	await _frames(60)
	await _shot("4_patto")
	_pact_screen._pick(0)
	await _frames(60)
	await _shot("5_mosse")
	if _pact._step == PactSystem.Step.MOVES:
		_pact.on_moves_picked(_pact_screen.picked_moves())
	await _seconds(3.0)
	await _shot("6_in_due")


func _shot(what: String) -> void:
	RenderingServer.render_loop_enabled = true
	await _frames(3)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_shots, what])
	RenderingServer.render_loop_enabled = false


# --- Attrezzi ----------------------------------------------------------------------------------

func _creature() -> int:
	for i: int in _horde._count:
		if _horde._first >= 0 and _horde._elite_id[i] == _horde._first and _horde._hp[i] > 0.0:
			return i
	return -1


# Dov'è il corpo di quella a terra.
func _body() -> Vector2:
	return _pact._bodies[_first._elite]


func _wound(damage: float) -> void:
	_horde._set_hitter(AttackInfo.SOURCE_SQUAD, null)
	_horde._apply_damage(_creature(), damage, 0, false, 1.0, false)


func _reads(title: String) -> bool:
	return _notices.shown().any(func(message: HudMessage) -> bool: return message.title == title) or _notices.waiting_titles().has(title)


func _titles() -> String:
	return str(_notices.shown().map(func(message: HudMessage) -> String: return message.title))


func _at() -> Vector2:
	return Vector2(_tamer.global_position.x, _tamer.global_position.z)


func _put(at: Vector2) -> void:
	_tamer.global_position = Vector3(at.x, 0.0, at.y)
	_tamer._stand_on_ground()
	_tamer.position_changed.emit(_tamer.global_position)
	await _frames(2)


func _until(done: Callable) -> void:
	for n: int in 1800:
		if done.call():
			return
		await _frames(1)


func _seconds(count: float) -> void:
	await _frames(roundi(count * 60.0))


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		await _frames(2)


func _frames(count: int) -> void:
	for k: int in count:
		await get_tree().process_frame


func _check(what: String, right: bool, detail: String = "") -> void:
	_checks += 1
	_failures += 0 if right else 1
	print("%s %s%s" % ["[ok]" if right else "[NO]", what, "" if detail.is_empty() else " (%s)" % detail])
