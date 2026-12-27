extends Node
## Prova del furetto con le ossa nella partita (scenes/tests/test_field_bones.tscn, passo SK5 di
## docs/PIANO_SCHELETRI.md): la brughiera vera, con la squadra furetto, medusa e talpa.
## Dopo --: --stage=0|1|2 lo stadio del furetto, --quit-at-end; con lo schermo finto
## --shots=<cartella> fotografa i momenti, --tour gira il filmato (con --write-movie; --no-bones lo
## gira col disegno intero, per confrontare; --part=0|1|2 un pezzo solo: corre, combatte, sella e caduta), --bench misura quanto costano. Con --fixed-fps 60.

const FERRET: int = 0
const STEP: float = 1.0 / 60.0

@onready var _tamer: Tamer = $Main/Tamer
@onready var _squad: Squad = $Main/Squad
@onready var _ride: ZonesRide = $Main/ZonesRide
@onready var _draw: ZonesDraw = $Main/ZonesDraw
@onready var _horde: Horde = $Main/Horde
@onready var _health: MonsterHealth = $Main/MonsterHealth

var _stage: int = 0
var _shots: String = ""
var _tour: bool = false
var _checks: int = 0
var _wrong: int = 0
var _steps: int = 0
var _errors: ScriptErrors = ScriptErrors.new()


func _enter_tree() -> void:
	OS.add_logger(_errors)
	($Main/SquadSelect as ZonesSquadSelect).offers = false


func _ready() -> void:
	seed(7)
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--stage="):
			_stage = int(arg.trim_prefix("--stage="))
		elif arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
	_tour = _has("--tour")
	_run.call_deferred()


func _run() -> void:
	_draw.code = "PROVA2"
	_draw.with_events = false
	_draw.with_storm = false
	_draw.with_quarter = false
	# Con lo schermo finto disegnare è lento: si disegna solo quando si fotografa.
	RenderingServer.render_loop_enabled = false
	await _frames(5)
	for code: Key in [KEY_Z, KEY_1, KEY_2, KEY_3, KEY_ENTER] as Array[Key]:
		await _key(code)
	await _frames(20)
	var ferret: int = -1
	for i: int in _squad.monsters.size():
		if _squad.monsters[i].bones_on_field:
			ferret = i
	if ferret != FERRET:
		_squad.replace_monster(FERRET, load("res://data/monsters/furetto_mascherato.tres") as MonsterData, 1, null)
	_squad.set_stage(FERRET, _stage)
	_squad._arrive(FERRET, Vector2.INF)
	await _frames(20)
	if _has("--no-bones"):
		_squad.on_bones_toggled()
	if _tour:
		for layer: Node in get_tree().get_nodes_in_group(HudCurtain.IN_BURST):
			layer.set(&"visible", false)
		RenderingServer.render_loop_enabled = true
		get_tree().process_frame.connect(_tell_place)
		await _film()
	elif _has("--bench"):
		await _bench()
	else:
		# Niente nemici: se no un livello salito ferma il gioco a metà di un controllo.
		($Main/ZonesWar as Node).process_mode = Node.PROCESS_MODE_DISABLED
		_horde._count = 0
		await _look_checks()
		await _step_checks()
		await _attack_checks()
		await _saddle_checks()
		await _life_checks()
		await _switch_checks()
	OS.remove_logger(_errors)
	if not _tour:
		_check("nessun errore in tutta la prova, di script o del motore", _errors.count == 0 and _errors.engine == 0, _errors.told_all())
	print("OSSA IN PARTITA, stadio %d: %d controlli, %d sbagliati" % [_stage + 1, _checks, _wrong])
	if _has("--quit-at-end"):
		get_tree().quit(1 if _wrong > 0 else 0)


# --- Controlli ---

func _look_checks() -> void:
	var bones: FieldBones = _bones()
	_check("il furetto ha il corpo a ossa del suo stadio", bones != null and bones.body.data == _squad.monsters[FERRET].rig_at(_stage))
	_check("il disegno intero, la sua ombra e il suo contorno non si disegnano", _sprite().layers == 0 and _squad._shadows[FERRET].layers == 0 and _squad._glows[FERRET].layers == 0)
	_check("ma i suoi bagliori sì", _squad._ardor_glows[FERRET].layers == 1)
	var others: bool = true
	for i: int in range(1, _squad.monsters.size()):
		others = others and _squad._bones_of(i) == null and _squad._view_sprites[i].layers == 1
	_check("gli altri mostri restano come prima", others)
	var tall: float = bones.body.global_basis.y.length()
	_check("è alto come il disegno", absf(tall - _squad._sprite_size(FERRET)) < 0.01, "%.2f" % tall)
	_check("l'ombra conosce le colline", float(bones._shade.get_shader_parameter(&"terrain_size")) > 0.0)
	await _shot("1_fermo")


func _step_checks() -> void:
	var bones: FieldBones = _bones()
	# Si muove solo dove lo porta il domatore.
	_alone()
	await _frames(60)
	_check("fermo respira", bones.body.clip == &"fermo", bones.body.clip)
	_squad.monster_stepped.connect(func(_at: Vector2) -> void: _steps += 1)
	for way: StringName in [&"move_right", &"move_left"]:
		Input.action_press(way)
		await _frames(50)
		var slips: PackedFloat32Array = PackedFloat32Array()
		var used: Dictionary = {}
		var feet: PackedInt32Array = bones.body.feet_bones()
		# A terra è dove il piede arriva più in basso.
		var ground: Dictionary = {}
		for foot: int in feet:
			ground[foot] = INF
		for n: int in 60:
			await _frames(1)
			for foot: int in feet:
				ground[foot] = minf(ground[foot], _foot(foot).z)
		for n: int in 90:
			var before: Dictionary = {}
			for foot: int in feet:
				before[foot] = _foot(foot)
			await _frames(1)
			used[bones.body.clip] = int(used.get(bones.body.clip, 0)) + 1
			for foot: int in feet:
				var now: Vector3 = _foot(foot)
				if (before[foot] as Vector3).z < ground[foot] + 0.004 and now.z < ground[foot] + 0.004 and bones.body._fade_left <= 0.0:
					slips.append(Vector2(now.x - (before[foot] as Vector3).x, now.y - (before[foot] as Vector3).y).length() / STEP)
			if n == 40:
				await _shot("2_corre_%s" % way)
		slips.sort()
		# Sta a terra due o tre fotogrammi: gli altri sono quelli in cui sta già salendo.
		var middle: float = slips[slips.size() / 4] if not slips.is_empty() else INF
		_check("%s: va al passo, non resta fermo" % way, not used.has(&"fermo"), str(used))
		_check("%s: guarda dove va" % way, (bones.body.scale.x < 0.0) == (way == &"move_right"))
		_check("%s: il piede a terra non pattina" % way, middle < _speed() * 0.35, "%.2f unità al secondo, mentre va a %.1f" % [middle, _speed()])
		Input.action_release(way)
		await _frames(30)
	_check("i passi alzano la polvere", _steps > 4, str(_steps))


func _attack_checks() -> void:
	var bones: FieldBones = _bones()
	await _frames(40)
	_squad._start_attack_pose(FERRET, _squad.monsters[FERRET], Vector2(2.0, 0.0))
	_check("l'attacco base è un morso, già a colpo partito", bones.body.clip == &"morde" and bones.body.clip_time >= 0.3, "%s %.2f" % [bones.body.clip, bones.body.clip_time])
	await _frames(5)
	_check("e arriva subito", bones.body.clip_time >= 0.45, "%.2f" % bones.body.clip_time)
	await _shot("3_morde")
	await _frames(40)
	_check("poi torna fermo", bones.body.clip == &"fermo", bones.body.clip)
	var roles: Dictionary = {}
	for slot: int in _squad._techniques.size():
		if _squad._technique_owner[slot] != FERRET:
			continue
		var at: Vector2 = _squad._world_positions[FERRET]
		_squad._cooldown_left[slot] = 0.0
		_squad.on_technique_confirmed(slot, at + Vector2(3.0, 0.0), at + Vector2(3.0, 0.0))
		var seen: Dictionary = {}
		for n: int in 100:
			await _frames(1)
			seen[bones.body.clip] = true
		var wanted: String = _squad.bones_config.role_of(_squad._techniques[slot])
		roles[wanted] = true
		_check("%s: la lancia col suo gesto (%s)" % [_squad._techniques[slot].display_name, wanted], seen.has(bones._clip(wanted)), str(seen.keys()))
	# Il bagliore della maschera sta sulla testa, anche mentre si muove.
	_squad._set_ardor(FERRET, _squad.monsters[FERRET].ardor_max)
	await _frames(2)
	var glow: MeshInstance3D = _squad._ardor_glows[FERRET]
	var head: Vector3 = bones.body.global_transform * bones.body.bone_line(bones.body.data.bone_names.find("head"))[0]
	_check("il bagliore dell'ardore è sulla testa", glow.visible and glow.global_position.distance_to(head) < _squad._sprite_size(FERRET) * 0.35, "%.2f" % glow.global_position.distance_to(head))
	_squad.on_spotlight_changed(FERRET, 0.0)
	await _frames(30)
	_check("nel Focus si accende il contorno che segue la posa", bones._glow_views.size() == FieldBones.GLOW_COPIES and bones._glow_views[0].visible)
	await _shot("4_contorno")
	_squad.on_spotlight_changed(-1, 0.0)
	await _frames(60)
	_check("e poi si spegne", not bones._glow_views[0].visible)


func _saddle_checks() -> void:
	var bones: FieldBones = _bones()
	var seats: PackedFloat32Array = PackedFloat32Array()
	var heard: Callable = func(seat: Transform3D, _side: float) -> void: seats.append(seat.origin.y)
	_squad.saddle_changed.connect(heard)
	_ride._mount(FERRET)
	Input.action_press(&"move_right")
	await _frames(70)
	_check("in sella galoppa o corre", bones.body.clip in [&"galoppa", &"corre"], bones.body.clip)
	seats.clear()
	await _frames(40)
	var low: float = Array(seats).min()
	var high: float = Array(seats).max()
	_check("e il domatore sale e scende con la schiena, senza saltare via", high - low > 0.02 and high - low < _squad._sprite_size(FERRET) * 0.4, "%.2f-%.2f" % [low, high])
	await _shot("5_sella")
	Input.action_release(&"move_right")
	_ride.dismount()
	_squad.saddle_changed.disconnect(heard)
	# Chi l'ha portato si fa da parte camminando.
	await _frames(100)


func _life_checks() -> void:
	var bones: FieldBones = _bones()
	_health.on_monster_struck(FERRET, 1.0, null, true)
	await _frames(1)
	_check("colpito, trasale", bones.body.clip == &"colpito", bones.body.clip)
	await _frames(70)
	_squad.on_monster_life_changed(FERRET, 10.0, 100.0)
	await _frames(20)
	_check("con poca vita è stanco", bones.body.moods.any(func(mood: Array) -> bool: return mood[0] == &"stanco"), "%s %s %.2f" % [bones.body.clip, bones.body.moods, bones._speed])
	await _shot("6_stanco")
	_squad.on_monster_life_changed(FERRET, 100.0, 100.0)
	_health.on_monster_struck(FERRET, 100000.0, null, true)
	await _frames(70)
	_check("a terra è caduto da sé, non girato di lato", bones.is_down() and bones.body.clip == &"cade" and _sprite().rotation.z == 0.0)
	_check("ed è spento", (bones._skin.get_shader_parameter(&"tint") as Color).is_equal_approx(_squad.config.knocked_out_tint))
	await _shot("7_a_terra")
	_squad.on_monster_revived(FERRET, false)
	await _frames(2)
	_check("rialzato, si tira su", bones.body.clip == &"si_rialza" and (bones._skin.get_shader_parameter(&"tint") as Color).r > 0.95, bones.body.clip)
	await _frames(90)
	_check("e riprende", not bones.is_down() and not bones._acting, "%s %.2f" % [bones.body.clip, bones.body.clip_time])


func _switch_checks() -> void:
	await _key(KEY_F6)
	_check("F6 rimette il disegno intero", _bones() == null and _sprite().layers == 1 and _squad._shadows[FERRET].layers == 1)
	await _frames(5)
	await _key(KEY_F6)
	_check("e poi le ossa", _bones() != null and _sprite().layers == 0)
	var next: int = (_stage + 1) % 3
	_squad.set_stage(FERRET, next)
	await _frames(5)
	_check("cambiando stadio cambia corpo", _bones().body.data == _squad.monsters[FERRET].rig_at(next))
	_squad.replace_monster(FERRET, load("res://data/monsters/lemure.tres") as MonsterData, 1, null)
	_squad._arrive(FERRET, Vector2.INF)
	await _frames(5)
	_check("al suo posto un mostro senza ossa si vede intero", _bones() == null and _sprite().layers == 1)


# --- Filmato e misure ---

# I nemici della brughiera restano fuori: i suoi li fa nascere lui, uguali a ogni giro.
func _film() -> void:
	($Main/ZonesWar as Node).process_mode = Node.PROCESS_MODE_DISABLED
	_horde._count = 0
	var part: int = -1
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--part="):
			part = int(arg.trim_prefix("--part="))
	for k: int in 3:
		if part < 0 or part == k:
			await [_film_run, _film_fight, _film_ride][k].call()


# Per il montaggio: a ogni fotogramma, dov'è il furetto sullo schermo.
func _tell_place() -> void:
	var at: Vector2 = get_viewport().get_camera_3d().unproject_position(_sprite().global_position + Vector3.UP * _squad._sprite_size(FERRET) * 0.4)
	print("DOVE %d %.0f %.0f" % [Engine.get_process_frames(), at.x, at.y])


func _film_run() -> void:
	await _wait(1.2)
	for way: Array in [[&"move_right", 1.6], [&"move_left", 1.4], [&"move_down", 0.8], [&"move_right", 1.0]]:
		Input.action_press(way[0])
		await _wait(way[1])
		Input.action_release(way[0])
		await _wait(0.4)


func _film_fight() -> void:
	seed(11)
	_horde.spawn(45)
	await _wait(6.5)
	_horde._count = 0


func _film_ride() -> void:
	_ride._mount(FERRET)
	for way: StringName in [&"move_right", &"move_left"]:
		Input.action_press(way)
		await _wait(1.6)
		Input.action_release(way)
	_ride.dismount()
	await _wait(0.8)
	_health.on_monster_struck(FERRET, 100000.0, null, true)
	await _wait(1.6)
	_health._revive(FERRET, false)
	await _wait(1.6)


func _wait(seconds: float) -> void:
	var left: float = seconds
	while left > 0.0:
		await get_tree().process_frame
		left -= get_process_delta_time()


# Quanto costa: i conti della Squadra con le ossa e senza, e quanto ci vuole a mettere un corpo.
func _bench() -> void:
	var costs: PackedFloat32Array = PackedFloat32Array()
	Input.action_press(&"move_right")
	for shown: bool in [true, false]:
		if (_bones() != null) != shown:
			_squad.on_bones_toggled()
		var spent: PackedInt64Array = PackedInt64Array()
		for n: int in 400:
			var began: int = Time.get_ticks_usec()
			_squad._process(STEP)
			spent.append(Time.get_ticks_usec() - began)
			if n % 20 == 0:
				await _frames(1)
		spent.sort()
		costs.append(spent[spent.size() / 2])
	_squad.on_bones_toggled()
	print("CONTI della Squadra a fotogramma: %d microsecondi con le ossa, %d senza" % [costs[0], costs[1]])
	for level: int in 3:
		await _frames(60)  # lo stadio dopo si legge in sottofondo
		var began: int = Time.get_ticks_usec()
		_squad.monsters[FERRET].rig_at(level)
		var read: int = Time.get_ticks_usec() - began
		began = Time.get_ticks_usec()
		_squad.set_stage(FERRET, level)
		print("Stadio %d: %d ms a leggerlo, %d ms a metterlo" % [level + 1, read / 1000, (Time.get_ticks_usec() - began) / 1000])
	Input.action_release(&"move_right")


# --- Attrezzi ---

# Il furetto resta accanto al domatore, senza andare a caccia.
func _alone() -> void:
	_squad.config = _squad.config.duplicate() as SquadConfig
	_held_behavior = _squad.monsters[FERRET].stages[_stage].behavior
	_squad.monsters[FERRET].stages[_stage].behavior = MonsterData.Behavior.GUARD


var _held_behavior: MonsterData.Behavior


func _free() -> void:
	_squad.monsters[FERRET].stages[_stage].behavior = _held_behavior


func _bones() -> FieldBones:
	return _squad._bones_of(FERRET)


func _sprite() -> Sprite3D:
	return _squad._view_sprites[FERRET]


func _speed() -> float:
	return _bones()._speed


# Dov'è un piede: x e z del mondo lungo lo sguardo dello schermo, e quanto è alto sul suo appoggio.
func _foot(bone: int) -> Vector3:
	var body: RigBody = _bones().body
	var at: Vector3 = body.global_transform * (body.bone_line(bone)[0] as Vector3)
	return Vector3(at.x, 0.0, body.moved(bone).y / body.data.picture_size)


func _has(option: String) -> bool:
	return option in OS.get_cmdline_user_args()


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)


func _frames(count: int) -> void:
	for n: int in count:
		await get_tree().process_frame


func _shot(called: String) -> void:
	if _shots.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(_shots)
	RenderingServer.render_loop_enabled = true
	for n: int in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%d_%s.png" % [_shots, _stage, called])
	RenderingServer.render_loop_enabled = false


func _check(what: String, good: bool, detail: String = "") -> void:
	_checks += 1
	if not good:
		_wrong += 1
	print("%s %s%s" % ["ok  " if good else "[NO]", what, "" if detail.is_empty() else " (%s)" % detail])
