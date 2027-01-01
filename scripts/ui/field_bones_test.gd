extends Node
## Prova dei mostri con le ossa nella partita (scenes/tests/test_field_bones.tscn, passi SK5 e SK6 di
## docs/PIANO_SCHELETRI.md): la brughiera vera, con al primo posto il mostro da provare.
## Dopo --: --line=<una di LINES> (di norma il furetto), --stage=0|1|2 il suo stadio, --quit-at-end; con lo schermo finto
## --shots=<cartella> fotografa i momenti, --strip=<cartella> il passo da vicino in otto fotogrammi, --tour gira il filmato (con --write-movie; --no-bones lo
## gira col disegno intero, per confrontare; --part=0|1|2 un pezzo solo: corre, combatte, sella e caduta), --bench misura quanto costano. Con --fixed-fps 60.

const LINES: Dictionary[String, String] = {
	"furetto": "furetto_mascherato", "talpa": "talpa_geode", "tartaruga": "tartaruga_cyborg", "tasso": "tasso_occhi",
	"medusa": "medusa_ciclope", "colibri": "colibri_vortice", "lumaca": "lumaca_felce", "lemure": "lemure",
	"falena": "falena", "scarabeo": "scarabeo", "barracuda": "barracuda", "sfinge": "sfinge", "squalo": "squalo", "lombrico": "lombrico", "coniglio": "coniglio", "leone": "leone", "agnello": "agnello", "scorpione": "scorpione", "pipistrello": "pipistrello", "axolotl": "axolotl",
	"cavalluccio": "cavalluccio", "cervo": "cervo", "scoiattolo": "scoiattolo", "clamidosauro": "clamidosauro",
	"elefante": "elefante", "pescepalla": "pescepalla", "upupa": "upupa", "formica": "formica",
	"cuculo": "cuculo", "martin": "martin", "istrice": "istrice", "lucciola": "lucciola", "ghepardo": "ghepardo", "rana": "rana", "gipeto": "gipeto", "bruco": "bruco",
	"grillo": "grillo", "canocchia": "canocchia", "casuario": "casuario", "diavolo": "diavolo",
	"cactus": "cactus", "calamaro": "calamaro", "rana_pescatrice": "rana_pescatrice", "chitone": "chitone",
	"vespa": "vespa", "planaria": "planaria", "fregata": "fregata", "ragno": "ragno",
	"megattera": "megattera", "granchio": "granchio", "ratto_canguro": "ratto_canguro", "serpente": "serpente",
	"geco": "geco", "stella_canestro": "stella_canestro",
}
## Chi non ha piedi che posano a terra: striscia, vola, galleggia, rimbalza sulla coda.
const NO_FEET: Array[String] = ["colibri", "lumaca"]
# Chi salta sulla base (il lemure piccolo, il bozzolo) o plana (Erosfinge): non c'è un piede da misurare.
const HOPS: Dictionary[String, int] = {"lemure": 0, "falena": 1, "sfinge": 2}
## Il mostro da provare sta sempre al primo posto.
const WHO: int = 0
const STEP: float = 1.0 / 60.0

@onready var _tamer: Tamer = $Main/Tamer
@onready var _squad: Squad = $Main/Squad
@onready var _ride: ZonesRide = $Main/ZonesRide
@onready var _draw: ZonesDraw = $Main/ZonesDraw
@onready var _horde: Horde = $Main/Horde
@onready var _health: MonsterHealth = $Main/MonsterHealth

var _stage: int = 0
var _line: String = "furetto"
var _shots: String = ""
var _strip: String = ""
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
		elif arg.begins_with("--line="):
			_line = arg.trim_prefix("--line=")
		elif arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
		elif arg.begins_with("--strip="):
			_strip = arg.trim_prefix("--strip=")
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
	for code: Key in [KEY_Z, KEY_1, KEY_2, KEY_3, KEY_ENTER, KEY_ENTER, KEY_ENTER] as Array[Key]:
		await _key(code)
	await _frames(20)
	var wanted: MonsterData = load("res://data/monsters/%s.tres" % LINES[_line]) as MonsterData
	var there: int = _squad.monsters.find(wanted)
	if there > 0:
		# Era già in squadra, in un altro posto: lì ci va il furetto.
		_squad.replace_monster(there, load("res://data/monsters/furetto_mascherato.tres") as MonsterData, 1, null)
	if there != WHO:
		_squad.replace_monster(WHO, wanted, 1, null)
	_squad.set_stage(WHO, _stage)
	_squad._arrive(WHO, Vector2.INF)
	await _frames(20)
	if _has("--no-bones"):
		_squad.on_bones_toggled()
	if _tour:
		for layer: Node in get_tree().get_nodes_in_group(HudCurtain.IN_BURST):
			layer.set(&"visible", false)
		RenderingServer.render_loop_enabled = true
		get_tree().process_frame.connect(_tell_place)
		await _film()
	elif not _strip.is_empty():
		($Main/ZonesWar as Node).process_mode = Node.PROCESS_MODE_DISABLED
		_horde._count = 0
		await _film_strip()
	elif _has("--bench"):
		await _bench()
	else:
		# Niente nemici: se no un livello salito ferma il gioco a metà di un controllo.
		($Main/ZonesWar as Node).process_mode = Node.PROCESS_MODE_DISABLED
		_horde._count = 0
		await _look_checks()
		await _step_checks()
		await _own_checks()
		await _attack_checks()
		await _saddle_checks()
		await _life_checks()
		await _switch_checks()
	OS.remove_logger(_errors)
	if not _tour:
		_check("nessun errore in tutta la prova, di script o del motore", _errors.count == 0 and _errors.engine == 0, _errors.told_all())
	print("OSSA IN PARTITA, %s stadio %d: %d controlli, %d sbagliati" % [_line, _stage + 1, _checks, _wrong])
	if _has("--quit-at-end"):
		get_tree().quit(1 if _wrong > 0 else 0)


# --- Controlli ---

func _look_checks() -> void:
	var bones: FieldBones = _bones()
	_check("ha il corpo a ossa del suo stadio", bones != null and bones.body.data == _squad.monsters[WHO].rig_at(_stage))
	_check("il disegno intero, la sua ombra e il suo contorno non si disegnano", _sprite().layers == 0 and _squad._shadows[WHO].layers == 0 and _squad._glows[WHO].layers == 0)
	if _line == "furetto":
		_check("ma i suoi bagliori sì", _squad._ardor_glows[WHO].layers == 1)
	var others: bool = true
	for i: int in range(1, _squad.monsters.size()):
		others = others and (_squad._bones_of(i) != null) == (_squad._view_sprites[i].layers == 0) and _squad._bones_of(i) != null
	_check("anche gli altri mostri della squadra hanno le loro", others)
	var tall: float = bones.body.global_basis.y.length()
	_check("è alto come il disegno", absf(tall - _squad._sprite_size(WHO)) < 0.01, "%.2f" % tall)
	_check("l'ombra conosce le colline", float(bones._shade.get_shader_parameter(&"terrain_size")) > 0.0)
	await _shot("1_fermo")


func _step_checks() -> void:
	var bones: FieldBones = _bones()
	# Si muove solo dove lo porta il domatore.
	_alone()
	await _settle()
	_check("fermo respira", bones.body.clip == bones._clip("stand"), bones.body.clip)
	var standing: Dictionary = {}
	for foot: int in bones.body.feet_bones():
		standing[foot] = _foot(foot).z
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
		# Una zampa che non tocca mai terra non può pattinare: il piccolo pipistrello, di corsa, vola basso.
		feet = PackedInt32Array(Array(feet).filter(func(foot: int) -> bool: return ground[foot] < standing[foot] + 0.03))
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
		_check("%s: va al passo, non resta fermo" % way, not used.has(bones._clip("stand")), str(used))
		_check("%s: e tiene il ritmo del domatore" % way, bones.body.pace < bones.config.pace_max - 0.01, "%.2f, il passo da solo fa %.2f" % [bones.body.pace, bones._gait_speeds[2]])
		_check("%s: guarda dove va" % way, (bones.body.scale.x < 0.0) == (way == &"move_right"))
		if feet.is_empty():
			_check("%s: vola basso, nessuna zampa tocca terra" % way, slips.is_empty())
		elif _has_feet():
			_check("%s: il piede a terra non pattina" % way, middle < _speed() * 0.35, "%.2f unità al secondo, mentre va a %.1f" % [middle, _speed()])
		Input.action_release(way)
		await _frames(30)
	if not _squad._floats(WHO) and not bones._digs and _line != "lumaca":
		_check("i passi alzano la polvere", _steps > 4, str(_steps))


# Quello che ha solo questa linea.
func _own_checks() -> void:
	var bones: FieldBones = _bones()
	if bones._digs:
		Input.action_press(&"move_right")
		await _frames(60)
		_check("segue mezzo sepolto, scavando", bones.buried == 1.0 and bones.body.clip == bones._clip("dig"), "%.2f %s" % [bones.buried, bones.body.clip])
		_check("sta più in basso", _sprite().global_position.y < _ground() - _squad._sprite_size(WHO) * 0.2)
		await _shot("2_scava")
		_check("e attorno saltano le zolle", _squad._clods.multimesh.visible_instance_count >= 12, str(_squad._clods.multimesh.visible_instance_count))
		Input.action_release(&"move_right")
		await _frames(50)
		_check("fermo, esce", bones.buried == 0.0 and absf(_sprite().global_position.y - _ground()) < 0.02, "%.2f" % bones.buried)
		await _frames(40)
		_check("e le zolle ricadono", _squad._clods.multimesh.visible_instance_count == 0)
	elif _line == "lumaca":
		Input.action_press(&"move_right")
		await _frames(60)
		_check("scivola e lascia la bava", bones.body.clip == bones._clip("gallop") and _squad._dirt.size() >= 6, "%s %d" % [bones.body.clip, _squad._dirt.size()])
		await _shot("2_bava")
		Input.action_release(&"move_right")
		await _frames(70)
		_check("che si asciuga", _squad._dirt.is_empty(), str(_squad._dirt.size()))
	elif _squad._floats(WHO):
		await _frames(30)
		var lift: float = _sprite().global_position.y - _ground()
		_check("sta sospeso, non troppo in alto", lift > 0.03 and lift < _squad._sprite_size(WHO) * 0.3, "%.2f" % lift)
	if _line == "medusa" and _stage == 0 or _line == "lemure" and _stage == 2:
		# Il polipo va a balzi; il lemure cambia posto con un balzo.
		_free()
		var seen: Dictionary = {}
		var highest: float = 0.0
		Input.action_press(&"move_left")
		for n: int in 260:
			await _frames(1)
			seen[bones.body.clip] = true
			highest = maxf(highest, _sprite().global_position.y - _ground())
			if n == 130:
				Input.action_release(&"move_left")
				Input.action_press(&"move_right")
		Input.action_release(&"move_right")
		_check("si sposta balzando, col suo balzo", seen.has(bones._clip("hop")) and highest > 0.12, "%s %.2f" % [seen.keys(), highest])
		_alone()
		await _frames(90)


func _attack_checks() -> void:
	var bones: FieldBones = _bones()
	await _frames(40)
	_squad._start_attack_pose(WHO, _squad.monsters[WHO], Vector2(2.0, 0.0))
	var loaded: float = bones.body.data.clips[bones._clip("hit")]["beats"][0]
	_check("l'attacco base è il suo colpo, già partito", bones.body.clip == bones._clip("hit") and bones.body.clip_time >= loaded, "%s %.2f" % [bones.body.clip, bones.body.clip_time])
	await _frames(5)
	_check("e arriva subito", bones.body.clip_time >= bones.body.data.clips[bones._clip("hit")]["beats"][1] - 0.01, "%.2f" % bones.body.clip_time)
	await _shot("3_morde")
	await _frames(40)
	_check("poi torna fermo", bones.body.clip == bones._clip("stand"), bones.body.clip)
	var roles: Dictionary = {}
	for slot: int in _squad._techniques.size():
		if _squad._technique_owner[slot] != WHO:
			continue
		var at: Vector2 = _squad._world_positions[WHO]
		_squad._cooldown_left[slot] = 0.0
		# Finita quella di prima: chi resta fermo dov'è atterrato (Heatseeker) non ne lancia altre.
		_horde._count = 0
		for n: int in 500:
			if _squad._held[WHO] == 0:
				break
			await _frames(1)
		at = _squad._world_positions[WHO]
		await _make_possible(_squad._techniques[slot], at + Vector2(3.0, 0.0))
		_squad.on_technique_confirmed(slot, at + Vector2(3.0, 0.0), at + Vector2(3.0, 0.0))
		var seen: Dictionary = {}
		for n: int in 100:
			await _frames(1)
			seen[bones.body.clip] = true
		var wanted: String = _squad.bones_config.role_of(_squad._techniques[slot])
		roles[wanted] = true
		_check("%s: la lancia col suo gesto (%s)" % [_squad._techniques[slot].display_name, wanted], seen.has(bones._clip(wanted)), str(seen.keys()))
	_horde._count = 0
	await _frames(30)
	# Il bagliore della maschera sta sulla testa, anche mentre si muove.
	if _line == "furetto":
		await _ardor_checks(bones)
	_squad.on_spotlight_changed(WHO, 0.0)
	await _frames(30)
	_check("nel Focus si accende il contorno che segue la posa", bones._glow_views.size() == FieldBones.GLOW_COPIES and bones._glow_views[0].visible)
	await _shot("4_contorno")
	_squad.on_spotlight_changed(-1, 0.0)
	await _frames(60)
	_check("e poi si spegne", not bones._glow_views[0].visible)


# Quello che la mossa chiede per partire: la riserva piena, o qualcuno che brucia.
func _make_possible(move: TechniqueData, at: Vector2) -> void:
	if move.gauge_needs > 0:
		_squad._gauges._put(WHO, float(move.gauge_needs))
	if move.seeks_shoal:
		# Il martin pescatore si tuffa dove i nemici sono fitti.
		_horde._spawn_many(6, 0, null, 0.0, 1.0, 0.0)
		for k: int in 6:
			var one: int = _horde._count - 1 - k
			_horde._pos[one] = at + Vector2.from_angle(TAU * k / 6.0) * 0.7
			_horde._hp[one] = 1.0e6
			_horde._speed[one] = 0.0
		await _frames(30)
	if move.seeks_burning > 0.0:
		_horde._spawn_many(1, 0, null, 0.0, 1.0, 0.0)
		var i: int = _horde._count - 1
		_horde._pos[i] = at
		_horde._hp[i] = 1.0e6
		_horde._speed[i] = 0.0
		_horde._apply_burn(i, 0.01, 30.0, false)
		await _frames(15)


func _ardor_checks(bones: FieldBones) -> void:
	_squad._set_ardor(WHO, _squad.monsters[WHO].ardor_max)
	await _frames(2)
	var glow: MeshInstance3D = _squad._ardor_glows[WHO]
	var head: Vector3 = bones.body.global_transform * bones.body.bone_line(bones.body.data.bone_names.find("head"))[0]
	_check("il bagliore dell'ardore è sulla testa", glow.visible and glow.global_position.distance_to(head) < _squad._sprite_size(WHO) * 0.35, "%.2f" % glow.global_position.distance_to(head))


func _saddle_checks() -> void:
	# Chi rotola, o non porta nessuno, non ha una sella da guardare.
	if not _squad.monsters[WHO].stages[_stage].can_carry:
		return
	var bones: FieldBones = _bones()
	var seats: PackedFloat32Array = PackedFloat32Array()
	var heard: Callable = func(seat: Transform3D, _side: float) -> void: seats.append(seat.origin.y)
	_squad.saddle_changed.connect(heard)
	_ride._mount(WHO)
	Input.action_press(&"move_right")
	await _frames(70)
	_check("in sella corre col suo passo veloce, fuori dalla terra", bones.body.clip in [bones._clip("gallop"), bones._clip("run")] and bones.buried == 0.0, bones.body.clip)
	seats.clear()
	await _frames(40)
	var low: float = Array(seats).min()
	var high: float = Array(seats).max()
	_check("e il domatore sale e scende con la schiena, senza saltare via", (high - low > 0.02 or _line in ["lumaca", "colibri"]) and high - low < _squad._sprite_size(WHO) * 0.4, "%.2f-%.2f" % [low, high])
	await _shot("5_sella")
	Input.action_release(&"move_right")
	_ride.dismount()
	_squad.saddle_changed.disconnect(heard)
	# Chi l'ha portato si fa da parte camminando.
	await _settle()


func _life_checks() -> void:
	var bones: FieldBones = _bones()
	_health.on_monster_struck(WHO, 1.0, null, true)
	await _frames(1)
	_check("colpito, trasale", bones.body.clip == bones._clip("hurt"), bones.body.clip)
	await _frames(70)
	_squad.on_monster_life_changed(WHO, 10.0, 100.0)
	await _frames(20)
	_check("con poca vita è stanco", bones.body.moods.any(func(mood: Array) -> bool: return mood[0] == bones._clip("tired")), "%s %s %.2f" % [bones.body.clip, bones.body.moods, bones._speed])
	await _shot("6_stanco")
	_squad.on_monster_life_changed(WHO, 100.0, 100.0)
	_health.on_monster_struck(WHO, 100000.0, null, true)
	await _frames(70)
	_check("a terra è caduto da sé, non girato di lato", bones.is_down() and bones.body.clip == bones._clip("fall") and _sprite().rotation.z == 0.0)
	_check("e poggia a terra", absf(_sprite().global_position.y - _ground()) < 0.03, "%.2f" % (_sprite().global_position.y - _ground()))
	_check("ed è spento", (bones._skin.get_shader_parameter(&"tint") as Color).is_equal_approx(_squad.config.knocked_out_tint))
	await _shot("7_a_terra")
	_squad.on_monster_revived(WHO, false)
	await _frames(2)
	_check("rialzato, si tira su", bones.body.clip == bones._clip("rise") and (bones._skin.get_shader_parameter(&"tint") as Color).r > 0.95, bones.body.clip)
	await _frames(maxi(90, ceili((bones.body.clip_seconds(bones._clip("rise")) + 0.15) / STEP)))
	_check("e riprende", not bones.is_down() and not bones._acting, "%s %.2f" % [bones.body.clip, bones.body.clip_time])


func _switch_checks() -> void:
	await _key(KEY_F6)
	_check("F6 rimette il disegno intero", _bones() == null and _sprite().layers == 1 and _squad._shadows[WHO].layers == 1)
	await _frames(5)
	await _key(KEY_F6)
	_check("e poi le ossa", _bones() != null and _sprite().layers == 0)
	var next: int = (_stage + 1) % 3
	_squad.set_stage(WHO, next)
	await _frames(5)
	_check("cambiando stadio cambia corpo", _bones().body.data == _squad.monsters[WHO].rig_at(next))
	var other: MonsterData = load("res://data/monsters/%s.tres" % ("lemure" if _line != "lemure" else "tasso_occhi")) as MonsterData
	_squad.replace_monster(WHO, other, 1, null)
	_squad._arrive(WHO, Vector2.INF)
	await _frames(5)
	_check("un altro mostro al suo posto ha le sue ossa", _bones() != null and _bones().body.data == other.rig_at(0) and _sprite().layers == 0)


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


# Per il montaggio: a ogni fotogramma, dov'è il mostro sullo schermo.
func _tell_place() -> void:
	var at: Vector2 = get_viewport().get_camera_3d().unproject_position(_sprite().global_position + Vector3.UP * _squad._sprite_size(WHO) * 0.4)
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
	_ride._mount(WHO)
	for way: StringName in [&"move_right", &"move_left"]:
		Input.action_press(way)
		await _wait(1.6)
		Input.action_release(way)
	_ride.dismount()
	await _wait(0.8)
	_health.on_monster_struck(WHO, 100000.0, null, true)
	await _wait(1.6)
	_health._revive(WHO, false)
	await _wait(1.6)


# Il passo da vicino, senza domatore davanti: otto fotogrammi di corsa, poi quando si ferma.
func _film_strip() -> void:
	_alone()
	_squad.monsters[WHO].base_trail_step = 1000.0
	_tamer._body.visible = false
	for plants: Node in ($Main/Moor as Node).find_children("*", "MultiMeshInstance3D", true, false):
		(plants as MultiMeshInstance3D).visible = false
	for layer: Node in get_tree().get_nodes_in_group(HudCurtain.IN_BURST):
		layer.set(&"visible", false)
	await _settle()
	var look: Camera3D = Camera3D.new()
	add_child(look)
	look.fov = 22.0
	var game_view: Camera3D = get_viewport().get_camera_3d()
	look.make_current()
	Input.action_press(&"move_right")
	await _frames(70)
	var sheet: Image
	const CUT: int = 440
	for n: int in 12:
		if n == 8:
			Input.action_release(&"move_right")
		await _frames(3)
		look.global_basis = game_view.global_basis
		look.global_position = _squad._views[WHO].global_position + Vector3.UP * 0.8 + game_view.global_basis.z * 7.5
		RenderingServer.render_loop_enabled = true
		for k: int in 2:
			await RenderingServer.frame_post_draw
		var image: Image = get_viewport().get_texture().get_image()
		RenderingServer.render_loop_enabled = false
		image.convert(Image.FORMAT_RGB8)
		if sheet == null:
			sheet = Image.create(CUT * 4, CUT * 3, false, Image.FORMAT_RGB8)
		var side: int = mini(image.get_height(), CUT * 2)
		var cut: Image = image.get_region(Rect2i((image.get_size() - Vector2i.ONE * side) / 2, Vector2i.ONE * side))
		cut.resize(CUT, CUT, Image.INTERPOLATE_BILINEAR)
		sheet.blit_rect(cut, Rect2i(Vector2i.ZERO, cut.get_size()), Vector2i(n % 4, n / 4) * CUT)
	DirAccess.make_dir_recursive_absolute(_strip)
	sheet.save_png("%s/%s_%d.png" % [_strip, _line, _stage + 1])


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
		_squad.monsters[WHO].rig_at(level)
		var read: int = Time.get_ticks_usec() - began
		began = Time.get_ticks_usec()
		_squad.set_stage(WHO, level)
		print("Stadio %d: %d ms a leggerlo, %d ms a metterlo" % [level + 1, read / 1000, (Time.get_ticks_usec() - began) / 1000])
	Input.action_release(&"move_right")


# --- Attrezzi ---

# Aspetta che sia tornato al suo posto: i lenti ci mettono di più.
func _settle() -> void:
	var still: int = 0
	for n: int in 600:
		await _frames(1)
		still = still + 1 if _bones()._gait == -1 and not _bones()._acting else 0
		if still > 30:
			return


# Resta accanto al domatore, senza andare a caccia.
func _alone() -> void:
	_squad.config = _squad.config.duplicate() as SquadConfig
	_held_behavior = _squad.monsters[WHO].stages[_stage].behavior
	_squad.monsters[WHO].stages[_stage].behavior = MonsterData.Behavior.GUARD
	# Un balzo cominciato col comportamento di prima non lo finirebbe più nessuno (il lemure): resterebbe in aria.
	_squad._cancel_sit_leap(WHO)


var _held_behavior: MonsterData.Behavior


func _free() -> void:
	_squad.monsters[WHO].stages[_stage].behavior = _held_behavior


# Chi posa davvero i piedi mentre segue il domatore.
func _has_feet() -> bool:
	return not (_line in NO_FEET or _squad._floats(WHO) or _bones()._digs or HOPS.get(_line, -1) == _stage)


# La quota del terreno sotto di lui.
func _ground() -> float:
	return _squad._views[WHO].global_position.y


func _bones() -> FieldBones:
	return _squad._bones_of(WHO)


func _sprite() -> Sprite3D:
	return _squad._view_sprites[WHO]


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
