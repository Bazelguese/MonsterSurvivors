extends Node
## Registratore delle mosse per la "tabella delle mosse" (tools/wiki_mosse.py):
## scenes/tests/move_showcase.tscn. Non è una prova: per ogni mossa lancia
## quella vera, nella partita contro un gruppetto di nemici o nel duello
## contro il boss, e salva i fotogrammi.
## Opzioni (dopo "--"):
##   --data=file.json        scrive i dati di tutte le mosse e si chiude
##   --mode=horde|duel       dove registrare
##   --out=cartella          una sottocartella per mossa, coi fotogrammi JPG
##   --only=a,b              solo i file che contengono una di queste parole
##   --part=K/N              solo una mossa ogni N, a partire dalla K (da 0)

const MAIN: PackedScene = preload("res://scenes/main.tscn")
const DUEL: PackedScene = preload("res://scenes/boss_duel.tscn")
const ROSTER: RosterData = preload("res://data/config/roster.tres")
const UPGRADES: MoveUpgradesConfig = preload("res://data/config/move_upgrades.tres")
const DUEL_CONFIG: DuelConfig = preload("res://data/config/duel.tres")
const MOVES_DIR: String = "res://data/moves"
const GROUPS: PackedStringArray = ["fire", "water", "earth", "nature", "air", "lightning", "metal", "corruption", "body", "common", "signatures"]
const GESTURE_NAMES: PackedStringArray = ["", "colpo su un punto", "salto su un punto", "scatto in linea", "linea lunga", "cono", "onda attorno a sé", "colpo singolo forte", "area che resta", "pioggia", "catena", "risucchio", "trappola", "esca", "protezione del domatore", "potenziamento", "evocazione", "barriera"]
const PART_NAMES: PackedStringArray = ["", "morso", "artigli", "coda", "ali", "occhi", "guscio", "tentacoli", "corna", "voce", "becco", "pungiglione"]
const FRAME_SIZE: Vector2i = Vector2i(480, 270)
## Dov'è chi lancia rispetto al domatore, e quanto lontano mira al massimo.
const CASTER_AT: Vector2 = Vector2(2.4, 0.9)
const AIM_FAR: float = 5.0
## Dov'è il compagno rispetto a chi lancia, per le mosse che aiutano un mostro.
const MATE_AT: Vector2 = Vector2(2.6, -0.6)
## I nemici camminano piano: il gruppo resta dov'è la mossa.
const CROWD_PACE: float = 0.25
const CROWD: int = 16
const LEAD_SECONDS: float = 0.25

var _out: String = ""
var _mode: String = ""
var _frames: Array[Image] = []
## La squadra da tenere ferma mentre si filma (null = nessuna).
var _still: Node


func _ready() -> void:
	var only: PackedStringArray = []
	var part: int = 0
	var parts: int = 1
	var data_path: String = ""
	for arg: String in OS.get_cmdline_user_args():
		var value: String = arg.get_slice("=", 1)
		if arg.begins_with("--data="):
			data_path = value
		elif arg.begins_with("--mode="):
			_mode = value
		elif arg.begins_with("--out="):
			_out = value
		elif arg.begins_with("--only="):
			only = value.split(",")
		elif arg.begins_with("--part="):
			part = int(value.get_slice("/", 0))
			parts = int(value.get_slice("/", 1))
	if data_path != "":
		var file: FileAccess = FileAccess.open(data_path, FileAccess.WRITE)
		file.store_string(JSON.stringify(_all_data(), " "))
		file.close()
		get_tree().quit()
		return
	DuelStage.DEFAULT_CONFIG.set(&"entrance", false)
	var k: int = 0
	for path: String in _paths():
		var wanted: bool = only.is_empty()
		for word: String in only:
			wanted = wanted or path.contains(word)
		if not wanted:
			continue
		if k % parts == part:
			seed(7)
			if _mode == "horde":
				await _record_horde(path)
			else:
				await _record_duel(path)
			_save(path)
		k += 1
	get_tree().quit()


func _paths() -> PackedStringArray:
	var list: PackedStringArray = []
	for group: String in GROUPS:
		for file: String in ResourceLoader.list_directory("%s/%s" % [MOVES_DIR, group]):
			if file.ends_with(".tres"):
				list.append("%s/%s/%s" % [MOVES_DIR, group, file])
	return list


# --- I dati ------------------------------------------------------------------

func _all_data() -> Array:
	var list: Array = []
	for path: String in _paths():
		var move: TechniqueData = load(path)
		var duel: DuelMoveData = move.duel
		var learners: Array = _learners(move)
		var changes: Array = []
		for option: MoveAlterationData in UPGRADES.alteration_options_for(move, {}):
			changes.append({"name": option.short_name, "text": option.sentence(move.type)})
		var owner: MonsterData = _caster_of(move)
		list.append({
			"key": path.trim_prefix(MOVES_DIR + "/").trim_suffix(".tres"),
			"name": move.display_name,
			"element": move.type.display_name if move.type != null else "",
			"color": move.type.color.to_html(false) if move.type != null else "",
			"gesture": GESTURE_NAMES[move.gesture], "part": PART_NAMES[move.body_part],
			"facts": TechniqueInfo.describe(move),
			"damage": move.damage, "dps": move.damage_per_second, "cooldown": move.cooldown,
			"range": move.attack_range, "radius": move.radius, "width": move.width, "angle": move.angle_degrees,
			"duration": move.duration, "shape": TechniqueData.Shape.keys()[move.shape],
			"learners": learners, "alterations": changes,
			"clip_monster": owner.name_at(2),
			"duel": {"weight": duel.weight, "role": duel.role, "text": duel.text, "damage": duel.damage, "hits": duel.hits,
				"focus": DUEL_CONFIG.weight_costs[duel.weight], "closes": duel.role == DuelMoveData.Role.CLOSE},
		})
	return list


# Chi la può avere e come: {monster, file, how, when}.
func _learners(move: TechniqueData) -> Array:
	var list: Array = []
	for monster: MonsterData in ROSTER.monsters:
		var row: Dictionary = {"monster": monster.name_at(0), "last": monster.name_at(2), "file": monster.resource_path.get_file().get_basename()}
		for stage: int in monster.stages.size():
			if monster.stage_signature_moves(stage).has(move):
				list.append(row.merged({"how": "firma", "when": "stadio %d" % (stage + 1)}))
		for pair: Array in [["inizio", monster.start_moves], ["livello", monster.level_moves], ["stadio", monster.stage_moves], ["obiettivo", monster.goal_moves]]:
			for entry: MoveEntry in pair[1]:
				if entry.move == move:
					var when: String = ""
					if pair[0] == "livello":
						when = "livello %d" % entry.level
					elif pair[0] == "obiettivo":
						when = "%d %s" % [entry.goal_count, entry.goal_text] if entry.goal_count > 0 else entry.goal_text
					list.append(row.merged({"how": pair[0], "when": when}))
	return list


# Il mostro che la lancia nei filmati: il primo che la ha, meglio se dall'inizio.
func _caster_of(move: TechniqueData) -> MonsterData:
	for how: String in ["firma", "inizio", "livello", "obiettivo"]:
		for row: Dictionary in _learners(move):
			if row["how"] == how:
				for monster: MonsterData in ROSTER.monsters:
					if monster.resource_path.get_file().get_basename() == row["file"]:
						return monster
	return ROSTER.monsters[0]


# --- La partita ----------------------------------------------------------------

func _record_horde(path: String) -> void:
	var move: TechniqueData = load(path)
	var monster: MonsterData = _caster_of(move)
	var game: Node = MAIN.instantiate()
	(game.get_node("RunSystem") as Node).set("wave", null)
	var crowd: Node = game.get_node("Horde")
	var kinds: Array[EnemyData] = []
	for kind: EnemyData in crowd.get("enemy_types"):
		var slow: EnemyData = kind.duplicate() as EnemyData
		slow.move_speed *= CROWD_PACE
		kinds.append(slow)
	crowd.set("enemy_types", kinds)
	var extent: float = minf(move.attack_range, AIM_FAR) + move.radius if move.shape == TechniqueData.Shape.CIRCLE else maxf(move.attack_range, move.radius)
	var rig: Node = game.get_node("CameraRig")
	var view: CameraConfig = (rig.get("config") as CameraConfig).duplicate() as CameraConfig
	# Uno scatto lungo si inquadra fino in fondo, dove il mostro si ferma.
	var long_dash: bool = move.shape == TechniqueData.Shape.LINE and move.attack_range > 7.0 and TechniqueInfo.describe(move).contains("scatto")
	view.distance = clampf((extent + 4.5) / 1.15, 9.0, 17.0 if long_dash else 14.0)
	rig.set("config", view)
	add_child(game)
	await _frames_pass(2)
	var select: Node = game.get_node("SquadSelect")
	var team: Array[MonsterData] = [monster]
	var passives: Array[PassiveData] = [null]
	var starts: Array = [[move]]
	if move.ally_target == TechniqueData.AllyTarget.MATE:
		# Serve un compagno da aiutare.
		team.append(ROSTER.monsters[1])
		passives.append(null)
		starts.append([])
	select.emit_signal("class_chosen", ROSTER.classes[0])
	select.emit_signal("passives_chosen", passives)
	select.emit_signal("start_moves_chosen", starts)
	select.emit_signal("squad_chosen", team)
	_hide_ui(game)
	# I campioni che ShaderWarmup tiene davanti alla telecamera, qui senza la scelta della squadra che li copre.
	if game.has_node("ShaderWarmup"):
		game.get_node("ShaderWarmup").call("hurry", 40)
	while game.has_node("ShaderWarmup") and game.get_node("ShaderWarmup").is_processing():
		await _frames_pass(1)
	await _frames_pass(3)
	var squad: Node = game.get_node("Squad")
	var horde: Node = game.get_node("Horde")
	var tamer: Node3D = game.get_node("Tamer")
	squad.call("set_stage", 0, 2)
	await _frames_pass(2)
	var slot: int = -1
	var techniques: Array[TechniqueData] = squad.get("_techniques")
	for s: int in techniques.size():
		if techniques[s].display_name == move.display_name:
			slot = s
	if slot == -1:
		push_error("%s: %s non ce l'ha" % [path, monster.name_at(0)])
	var center: Vector2 = Vector2(tamer.global_position.x, tamer.global_position.z)
	var from: Vector2 = center + CASTER_AT
	# La camera guarda in mezzo fra chi lancia e il gruppo, e resta lì.
	tamer.disconnect("position_changed", Callable(rig, "follow_target"))
	var middle: float = 0.0 if move.shape == TechniqueData.Shape.NO_AIM else minf(extent * 0.45, 7.0 if long_dash else 4.0)
	rig.call("follow_target", Vector3(from.x + middle, 0.0, from.y))
	var live: TechniqueData = techniques[slot]
	var reach: float = minf(live.attack_range, AIM_FAR) if live.attack_range > 0.0 else 0.0
	var aim: Vector2 = from + Vector2(reach, 0.0)
	var a: Vector2 = from
	var b: Vector2 = from
	match live.shape:
		TechniqueData.Shape.CIRCLE:
			a = aim
			b = aim
		TechniqueData.Shape.LINE, TechniqueData.Shape.CONE:
			# La gittata dei dati, senza la Portata del mostro: resta inquadrata.
			b = from + Vector2(minf(live.attack_range, move.attack_range), 0.0)
	if live.helps_ally():
		# Un alleato: il compagno se la mossa vuole un mostro, se no il domatore.
		a = from + MATE_AT if live.ally_target == TechniqueData.AllyTarget.MATE else center
		b = a
	if live.lead_range > 0.0:
		# Si mira due volte: chi menare per il naso, e dove farlo andare.
		b = a + Vector2(1.0, -4.5)
	_crowd(horde, from + Vector2(clampf(reach * (1.0 if live.shape == TechniqueData.Shape.CIRCLE else 0.6), 1.6, 5.5), 0.0) if live.shape != TechniqueData.Shape.NO_AIM else from, center, live)
	# Fermo al suo posto e senza attacco base: nel filmato si vede solo la mossa.
	squad.set("_launch_timer", 0.0)
	_put(squad, from)
	_fill_line(squad, monster)
	if monster.gauge != null and (live.gauge_needs != 0 or live.gauge_spend != 0):
		# La riserva della linea piena: la firma che la spende si vede al meglio.
		squad._gauges._put(0, squad._gauges.maximum(0))
	_lay_things(squad, horde, live, from)
	await _frames_pass(3)
	_put(squad, from)
	await _grab(LEAD_SECONDS)
	_put(squad, from)
	_hold(squad, 0)
	_heal_needed(tamer)
	squad.call("on_technique_confirmed", slot, a, b)
	if (squad.get("_queue_slots") as PackedInt32Array).is_empty():
		push_error("%s: non è entrata in coda" % path)
	_still = squad
	await _grab(_seconds_of(live))
	_still = null
	game.queue_free()
	await _frames_pass(3)


## Le firme che colpiscono dove c'è qualcosa: le impronte dell'elefante, la cenere dell'upupa, chi è già segnato.
func _lay_things(squad: Node, horde: Node, move: TechniqueData, from: Vector2) -> void:
	for spot: Vector2 in [Vector2(2.6, 0.2), Vector2(4.4, -1.2), Vector2(4.2, 1.6), Vector2(-0.4, 2.4), Vector2(1.4, -2.4)]:
		if move.picks == TechniqueData.Picks.AROUND_PRINTS:
			var mark: PrintMark = PrintMark.new()
			mark.element = move.type
			mark.a = from + spot
			mark.b = mark.a
			mark.size = 1.2
			squad._prints._take(0, mark)
		elif move.picks == TechniqueData.Picks.AROUND_ASH:
			var pile: HordeAsh.Pile = HordeAsh.Pile.new()
			pile.at = from + spot
			pile.left = 20.0
			horde._ash.piles.append(pile)
			horde._ash._changed = true
	if move.effect == TechniqueData.Effect.STONES:
		# I sassi del casuario, sparsi attorno al bersaglio.
		for spot: Vector2 in [Vector2(1.2, 2.6), Vector2(1.4, -2.6), Vector2(7.4, 1.4), Vector2(7.2, -1.8)]:
			horde._stones.dig(0, from + spot, 6)
	if move.picks == TechniqueData.Picks.BUBBLED:
		# Le bolle della canocchia, alcune già colorate dai compagni.
		var colors: Array[TypeData] = [move.type, load("res://data/types/fire.tres"), load("res://data/types/lightning.tres")]
		squad._bubbles.advance(0.0)
		for i: int in mini(horde._count, 8):
			horde._bubbles.plant(i, 0, 1 + i % 2)
			for bubble: HordeBubbles.Bubble in horde._bubbles._sets[i]:
				bubble.element = colors[i % 3]
	if move.picks == TechniqueData.Picks.BEARING or move.effect == TechniqueData.Effect.CALL_HOME:
		# I figli del cactus, già addosso a qualcuno.
		squad._kids.advance(0.0)
		for i: int in [1, 4, 6]:
			if i < horde._count and horde._kids.homes.has(0):
				horde._kids._new_kid(0, from, i, null).state = HordeKids.State.HOLDING
	if move.effect == TechniqueData.Effect.STORM:
		# Tre scie del calamaro volante che si incrociano.
		for wind: Array in [[Vector2(1.0, -2.6), Vector2(8.0, 2.4)], [Vector2(1.0, 2.6), Vector2(8.0, -2.2)], [Vector2(5.6, -3.4), Vector2(5.0, 3.4)]]:
			squad._wakes._leave_wake(0, from + wind[0], from + wind[1], 1000.0)
	if move.effect == TechniqueData.Effect.ROLL:
		# Le piastre coperte, e i nudi da cui rimbalzare.
		squad._gauges._put(0, 5.0)
		for i: int in range(0, horde._count, 2):
			horde._scrapes.scrape(i, 0, 20)
	_lay_tricks(squad, horde, move, from)
	if move.wire_bonus > 0.0:
		for mate: int in range(1, squad.monsters.size()):
			squad._wires.used(mate)
	if move.butterfly_seconds > 0.0:
		# Cutting Edge apre i bozzoli del bruco: metà di quelli chiusi cade.
		for i: int in mini(horde._count, 8):
			var silk: AttackInfo = AttackInfo.new(0.0, null, false)
			silk.source = 0
			silk.leaves_mark = false
			silk.silk = squad._cocoons.gauge_of(0)
			silk.silk_needs = 1
			horde._cocoons.silked(i, silk)
			horde._hp[i] = 3.0 if i % 2 == 0 else horde._hp[i]
	if move.picks == TechniqueData.Picks.QUILLED or move.flings_fooled or move.picks == TechniqueData.Picks.DAZZLED:
		# Gli aculei dell'istrice, chi il cuculo ha già ingannato, chi la lucciola ha già abbagliato.
		for i: int in horde._count:
			if move.flings_fooled:
				horde._wiles._fool(i, 0, 6.0, false)
			elif i % 2 == 0 and move.picks == TechniqueData.Picks.QUILLED:
				horde._quills.plant(i, 0, 2)
			elif i % 2 == 0:
				horde._wiles._dazzle(i, 0, 6.0, false)


# Quello che trovano le firme del decimo gruppo: nemici già forati, la gola piena, la campana con dentro qualcuno.
func _lay_tricks(squad: Node, horde: Node, move: TechniqueData, from: Vector2) -> void:
	# Del dodicesimo: metà più e metà meno, sparsi.
	if move.picks == TechniqueData.Picks.POLED:
		squad._poles.advance(0.0)
		squad._gauges._put(0, 1.0)
		for i: int in mini(horde._count, 9):
			horde._poles.mark(i, 0, 1 if i % 2 == 0 else -1)
	# Dell'undicesimo: il castello già alto, e i rimbalzi già fatti.
	if move.throws_castle:
		squad._castle._tended[0] = true
		squad._castle._raise(0, squad._castle.gauge_of(0), from + Vector2(-1.6, 1.4))
		for n: int in 2:
			squad._castle.grow(0)
	if move.effect == TechniqueData.Effect.CIRCUIT:
		# Tre giri bastano, per vederlo.
		squad._gauges._put(0, 2.0)
	if move.restarts_row or move.keeps_row:
		squad._gauges._put(0, squad._gauges.usual(0))
	if move.holed_damage != 1.0:
		squad._holes.advance(0.0)
		for i: int in range(0, horde._count, 2):
			horde._holes._open(i, 0)
	if move.spits_states or move.steals_states:
		squad._pouch.advance(0.0)
		var types: Array[TypeData] = [load("res://data/types/water.tres"), load("res://data/types/lightning.tres"), load("res://data/types/nature.tres")]
		for k: int in types.size():
			if move.spits_states:
				horde._pouch.gulp(0, types[k])
			for i: int in range(k, horde._count, 3) if move.steals_states else range(0):
				var dose: AttackInfo = AttackInfo.new(0.0, types[k], false)
				dose.lend_state(types[k], 1.0)
				horde._apply_attack_states(i, dose)
	if move.seeks_bell or move.effect == TechniqueData.Effect.BELL:
		squad._bell.advance(0.0)
		horde._bell.moved(0, from + (Vector2(4.5, 0.0) if move.seeks_bell else Vector2(1.5, 3.0)), 2.6)


func _put(squad: Node, at: Vector2) -> void:
	for property: String in ["_world_positions", "_hold_position"]:
		var list: PackedVector2Array = squad.get(property)
		list[0] = at
		for k: int in range(1, list.size()):
			list[k] = at + MATE_AT
		squad.set(property, list)
	var timers: PackedFloat32Array = squad.get("_attack_timer")
	timers.fill(99.0)
	squad.set("_attack_timer", timers)
	_hold(squad, 1)


func _hold(squad: Node, value: int) -> void:
	var held: PackedByteArray = squad.get("_held")
	held[0] = value
	for k: int in range(1, held.size()):
		held[k] = 1
	squad.set("_held", held)


# Il domatore un po' ferito: le cure hanno qualcosa da curare.
func _heal_needed(tamer: Node) -> void:
	if tamer.get("_hp") != null:
		tamer.set("_hp", float(tamer.get("_hp")) * 0.6)


# Ardore, battito, carica, fame e batteria al massimo: le firme si vedono al meglio.
func _fill_line(squad: Node, monster: MonsterData) -> void:
	for pair: Array in [["_set_ardor", "ardor_max"], ["_set_heartbeat", "heartbeat_max"], ["_set_burrow_charge", "burrow_charge_max"], ["_set_hunger", "hunger_max"]]:
		var most: Variant = monster.get(pair[1])
		if most != null and float(most) > 0.0:
			squad.call(pair[0], 0, float(most))
	if monster.battery_sparks > 1:
		var battery: PackedInt32Array = squad.get("_battery")
		battery[0] = monster.battery_sparks - 1
		squad.set("_battery", battery)


func _seconds_of(move: TechniqueData) -> float:
	var tail: float = clampf(move.duration, 0.0, 2.4) + move.fuse_seconds + move.return_seconds + move.slam_seconds * 2.0
	return clampf(1.7 + tail, 1.7, 4.0)


# Un gruppetto attorno al punto colpito: stadio 1, elementi misti, metà robusti
# (restano in piedi e si vede lo stato) e metà deboli (si vede chi cade).
func _crowd(horde: Node, at: Vector2, tamer: Vector2, move: TechniqueData) -> void:
	for k: int in CROWD:
		var ring: float = 0.7 + 0.75 * sqrt(float(k)) + (0.9 if move.shape == TechniqueData.Shape.NO_AIM else 0.0)
		var place: Vector2 = at + Vector2.from_angle(k * 2.399) * ring
		if place.distance_to(tamer) < 1.6:
			place = tamer + (place - tamer).normalized() * 1.8
		horde.call("spawn", 1, k % 8)
		var i: int = int(horde.get("_count")) - 1
		var spots: PackedVector2Array = horde.get("_pos")
		spots[i] = place
		horde.set("_pos", spots)
		var life: PackedFloat32Array = horde.get("_hp")
		life[i] = 400.0 if k % 2 == 0 else maxf(move.damage * 0.8, 4.0)
		horde.set("_hp", life)
		# Fan the Flames e Flare: chi le prende brucia già, se no non si vede cosa fanno.
		if move.only_grows_burn or move.burning_focus > 0.0:
			life[i] = 400.0
			horde.set("_hp", life)
			horde.call("_apply_burn", i, 2.0, 6.0, false)


# --- Il duello --------------------------------------------------------------------

func _record_duel(path: String) -> void:
	# Qui si filma la mossa: nel turno del boss nessuno deve scegliere chi interviene.
	DUEL_CONFIG.set(&"interventions", false)
	DUEL_CONFIG.set(&"orders", false)
	var move: TechniqueData = load(path)
	var scene: Node = DUEL.instantiate()
	add_child(scene)
	var duel: DuelSystem = scene.get_node("DuelSystem")
	var setup: DuelSetup = DuelSetup.new()
	setup.fighters = [_fighter(_caster_of(move), move)]
	for other: MonsterData in ROSTER.monsters:
		if other != _caster_of(move) and setup.fighters.size() < 3:
			setup.fighters.append(_fighter(other, move))
	setup.tamer_hp = 55
	setup.tamer_max_hp = 100
	setup.focus = 100.0
	var started: Array = []
	duel.support_targets_offered.connect(func(_f: int, _c: int, _n: PackedStringArray, usable: PackedByteArray) -> void: started.append(usable))
	await _frames_pass(1)
	duel.start(setup)
	(scene.get_node("Ui") as CanvasLayer).visible = false
	await _frames_pass(50)
	await _grab(LEAD_SECONDS)
	if move.duel.effect_of(DuelMoveEffect.Kind.REWIND) != null:
		# Vita persa nell'ultimo turno del boss: domatore, poi i mostri.
		duel._life_lost = PackedFloat32Array([30.0, 25.0, 25.0, 25.0])
	if move.only_grows_burn:
		duel._states.apply(TypeData.ElementState.BURN)
		duel._offer()
	if move.duel.flower_hits:
		# Un prato, e un compagno che ha preparato: mordono tutti.
		duel._moves._set_flowers(4)
		duel._moves.prepared[1] = move.duel.opening
		duel._offer()
	duel.on_action_chosen(1)
	if not started.is_empty():
		duel.on_support_target_chosen(maxi((started[-1] as PackedByteArray).find(1), 0))
	if duel._state == DuelSystem._State.CHOOSING:
		push_error("%s: nel duello non parte (%s)" % [path, duel._wasted_reason(setup.fighters[0], 1)])
	# Le firme che consumano il contatore entrano con un taglio: il colpo arriva dopo.
	await _grab(2.7 if _enters_big(path) or move.duel.flower_hits else 1.6)
	if _waits_for_later(move.duel):
		await _play_until_it_fires(duel, move.duel)
	scene.queue_free()
	await _frames_pass(3)


# La mossa si vede davvero solo dopo (scoppi in ritardo e trappole).
func _waits_for_later(move: DuelMoveData) -> bool:
	return move.delayed or move.effect_of(DuelMoveEffect.Kind.TRAP) != null or move.effect_of(DuelMoveEffect.Kind.HIT_TOLL) != null or _strikes_again(move)


# Creature, mosse che restano e colpi che tornano, col loro disegno sul boss:
# si filma anche quando colpiscono di nuovo.
func _strikes_again(move: DuelMoveData) -> bool:
	return move.plants_seeds or move.hit_sheet != null and move.effects.any(func(effect: DuelMoveEffect) -> bool: return (effect.damage > 0.0 or effect.tick_state != TypeData.ElementState.NONE) and effect.kind in [DuelMoveEffect.Kind.CREATURES, DuelMoveEffect.Kind.LINGER, DuelMoveEffect.Kind.RETURN])


# Gli altri fanno l'attacco base e il boss attacca: si riprende a filmare
# quando la mossa scatta.
func _play_until_it_fires(duel: DuelSystem, move: DuelMoveData) -> void:
	var fired: Array = []
	if move.trigger_sheet != null:
		duel.traps_incoming.connect(func(_m: Array[TechniqueData]) -> void: fired.append(1))
	elif _strikes_again(move):
		duel.strikes_incoming.connect(func(_m: Array[TechniqueData], _g: PackedInt32Array) -> void: fired.append(1))
	elif move.delayed:
		duel.burst_incoming.connect(func(_f: int, _c: int, _e: TypeData) -> void: fired.append(1))
	else:
		duel.boss_state_damage.connect(func(_k: String, _d: int) -> void: fired.append(1))
	var waited: float = 0.0
	while fired.is_empty() and waited < 40.0:
		if duel._state == DuelSystem._State.CHOOSING:
			duel.on_action_chosen(0)
		await get_tree().process_frame
		waited += get_process_delta_time()
	if fired.is_empty():
		push_error("la mossa non è scattata")
	await _grab(1.8)


func _fighter(monster: MonsterData, move: TechniqueData) -> DuelFighter:
	var fighter: DuelFighter = DuelFighter.new()
	fighter.monster = monster
	fighter.stage = 3
	var held: TechniqueData = move.duplicate() as TechniqueData
	held.origin = move
	held.type = move.element_in(monster, 2)
	held.effect = move.effect_from(monster.zone)
	fighter.moves = [held]
	fighter.power_multiplier = 2.0
	# Col battito alto il colibrì aggiunge un attacco base: qui confonderebbe.
	fighter.line_share = 0.2 if monster.duel_line != null and monster.duel_line.free_attack_from > 0 and not move.resource_path.ends_with("heartpiercer.tres") else 1.0
	fighter.max_life = 100.0
	fighter.life = 60.0
	return fighter


# --- I fotogrammi -------------------------------------------------------------------

func _hide_ui(root: Node) -> void:
	for node: Node in root.find_children("*", "CanvasLayer", true, false):
		if node.name != &"Hd2dFilter" and node.name != &"Sparkles":
			(node as CanvasLayer).visible = false


func _frames_pass(count: int) -> void:
	RenderingServer.render_loop_enabled = false
	for k: int in count:
		await get_tree().process_frame


func _grab(seconds: float) -> void:
	var left: float = seconds
	while left > 0.0:
		# Si disegna solo mentre si filma: il resto passa molto più in fretta.
		RenderingServer.render_loop_enabled = true
		await RenderingServer.frame_post_draw
		_frames.append(get_viewport().get_texture().get_image())
		await get_tree().process_frame
		left -= get_process_delta_time()
		# Finita la mossa resta dov'è, invece di tornare al suo posto.
		if _still != null and (_still.get("_dashing") as PackedByteArray)[0] == 0:
			_hold(_still, 1)


func _save(path: String) -> void:
	var folder: String = "%s/%s/%s" % [_out, _mode, path.trim_prefix(MOVES_DIR + "/").trim_suffix(".tres").replace("/", "_")]
	DirAccess.make_dir_recursive_absolute(folder)
	for k: int in _frames.size():
		var image: Image = _frames[k]
		image.convert(Image.FORMAT_RGB8)
		if image.get_size() != FRAME_SIZE:
			image.resize(FRAME_SIZE.x, FRAME_SIZE.y, Image.INTERPOLATE_BILINEAR)
		image.save_jpg("%s/%03d.jpg" % [folder, k], 0.95)
	print("%s %s: %d fotogrammi" % [_mode, path.get_file(), _frames.size()])
	_frames.clear()


func _enters_big(path: String) -> bool:
	return path.get_file().get_basename() in ["blow_a_fuse", "fault_line", "fleche", "heartpiercer", "ravage", "undermine", "unfurl", "wing_frenzy"]
