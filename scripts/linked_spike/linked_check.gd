extends Node
## PROVA DA BUTTARE: controlli automatici dei colpi legati (--check) e
## schermate (--shots=<cartella>), sulla scena test_linked_shots.

const Rules := preload("res://scripts/linked_spike/link_rules.gd")
const FAR: Vector2 = Vector2(9.0, 0.0)

var test: Node
var shots: String = ""

var _horde: Horde
var _links: Rules
var _failed: int = 0
var _heals: float = 0.0
var _grants: float = 0.0


func _ready() -> void:
	_horde = test.horde
	_links = test.links
	_horde.heal_requested.connect(func(fraction: float) -> void: _heals += fraction)
	_horde.focus_requested.connect(func(amount: float) -> void: _grants += amount)
	await _start()
	if shots == "fuzz":
		await _fuzz()
		get_tree().quit(1 if _failed > 0 else 0)
	elif shots == "":
		await _rules()
		_orders()
		await _whole_burst()
		await _fourth_and_recall()
		print("COLPI LEGATI: ", "tutto bene" if _failed == 0 else "%d controlli FALLITI" % _failed)
		get_tree().quit(1 if _failed > 0 else 0)
	else:
		await _pictures()
		get_tree().quit()


func _expect(what: String, ok: bool, detail: Variant = "") -> void:
	print("  ", "ok   " if ok else "FALLITO ", what, " ", detail)
	if not ok:
		_failed += 1


func _press(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await get_tree().process_frame
	await get_tree().process_frame


func _start() -> void:
	await get_tree().create_timer(0.6).timeout
	for code: Key in [KEY_1, KEY_2, KEY_3, KEY_Z, KEY_ENTER]:
		await _press(code)
		await get_tree().create_timer(0.3).timeout
	_expect("la partita è partita", test.squad._is_set_up and test.time.sim_speed > 0.0)


# count nemici fermi e fortissimi: 6 attorno a (3, 0), gli altri lontani a distanza 3.
func _stage(hp: float = 100000.0) -> void:
	_horde._hp.fill(0.0)
	_horde._dead_pending = _horde._count
	_horde._remove_dead()
	_horde.clear_links()
	_horde.spawn(12, 0)
	for i: int in 12:
		_horde._hp[i] = hp
		_horde._speed[i] = 0.0
		_horde._pos[i] = Vector2(3.0, 0.0) + Vector2.from_angle(TAU * i / 6.0) * 0.8 if i < 6 else FAR + Vector2(3.0 * (i - 6), 0.0)
	_links._shots.clear()
	_links.burst_running = true
	_links.last_attack = null


# Un colpo di una mossa finta della raffica. Risponde il colpo.
func _hit(at: Vector2, radius: float, traits: Array = [], gem: int = 0, damage: float = 10.0, type: TypeData = null, edit: Callable = Callable()) -> AttackInfo:
	var move: TechniqueData = TechniqueData.new()
	var attack: AttackInfo = AttackInfo.new(damage, type if type != null else _element(0), true)
	attack.can_react = true
	attack.technique = move
	attack.source = 0
	if edit.is_valid():
		edit.call(attack)
	var shot: Rules.Shot = Rules.Shot.new()
	for which: int in traits:
		shot.active[which] = true
	shot.gem = gem
	shot.previous = _links.last_attack
	_links._shots[move] = shot
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, at, at, radius, attack)
	return attack


func _element(k: int) -> TypeData:
	return _horde._type_index.keys()[k]


func _hurt(from: int, to: int) -> int:
	var count: int = 0
	for i: int in range(from, to):
		if _horde._hp[i] < 100000.0:
			count += 1
	return count


func _rules() -> void:
	var near: Vector2 = Vector2(3.0, 0.0)
	_stage()
	_hit(near, 1.2)
	_expect("un colpo largo lega i 6 vicini", _horde.linked_count() == 6, _horde.linked_count())
	var hp: float = _horde._hp[0]
	var small: Vector2 = _horde._pos[3]
	_hit(small, 0.05, [], 0, 10.0, null, func(attack: AttackInfo) -> void: attack.single_target = true)
	_expect("poi un colpo su uno solo arriva a tutti", _horde._hp[0] < hp, "%.1f -> %.1f" % [hp, _horde._hp[0]])
	_hit(FAR, 0.5)
	_expect("se tocca solo uno slegato la catena si spezza", _horde.linked_count() == 1 and _horde._link[6] == 1, _horde.linked_count())

	_stage()
	_hit(near, 1.2)
	hp = _horde._hp[0]
	_hit(FAR, 0.5, [Rules.Trait.HOOK])
	_expect("Gancio: arriva ai legati lo stesso e allunga la catena", _horde._hp[0] < hp and _horde.linked_count() == 7, _horde.linked_count())

	_stage()
	_hit(near, 1.2)
	_hit(FAR, 0.5, [Rules.Trait.HOOK])
	var before: float = _horde._pos[6].distance_to(near)
	_hit(near, 1.2, [Rules.Trait.PIVOT])
	await _seconds(0.5)
	_expect("Perno: trascina il legato lontano verso il centro", _horde._pos[6].distance_to(near) < before - 3.0, "%.1f -> %.1f" % [before, _horde._pos[6].distance_to(near)])

	_stage()
	_hit(near, 1.2, [Rules.Trait.ANCHOR, Rules.Trait.LEASH])
	_expect("Ancora: inchiodati", _horde._pin_left[0] > 2.0)
	_expect("Guinzaglio: non fanno danno", _horde._weaken_factor[0] == 0.0 and _horde._weaken_left[0] > 0.0)

	_stage()
	_hit(near, 1.2)
	_links.last_attack.terror_seconds = 4.0
	_hit(near, 1.2, [Rules.Trait.PASSER])
	_expect("Passamano: porta lo stato della mossa prima", _horde._terror_left[0] > 0.0, _horde._terror_left[0])

	_stage()
	_hit(near, 1.2)
	_horde._hp[0] = 1.0
	_hit(near, 1.2, [Rules.Trait.HEIR])
	_expect("Eredità: il filo del morto passa al più vicino", _horde._link[6] == 1 and _horde.linked_count() == 6, _horde.linked_count())

	_stage()
	_horde._pos[7] = near + Vector2(2.2, 0.0)
	_hit(near, 1.2)
	hp = _horde._hp[7]
	_hit(near, 1.2, [Rules.Trait.BLASTER])
	_expect("Detonatore: ferisce uno slegato vicino e i fili finiscono", _horde._hp[7] < hp and _horde.linked_count() == 0, "%.1f -> %.1f" % [hp, _horde._hp[7]])

	_stage()
	_heals = 0.0
	_grants = 0.0
	_hit(near, 1.2, [Rules.Trait.SAP])
	_expect("Linfa: cura per ogni preso", is_equal_approx(_heals, 6 * _links.config.sap_per_enemy), _heals)
	_horde._hp[0] = 1.0
	_horde._hp[1] = 1.0
	_hit(near, 1.2, [Rules.Trait.HARVEST])
	_expect("Raccolto: Focus per ogni morto", is_equal_approx(_grants, 2 * _links.config.harvest_focus), _grants)

	_stage()
	_hit(near, 1.2)
	_horde._status[0] |= Horde.STATUS_UNBALANCED
	_horde._unbalance_left[0] = 5.0
	var neutral: TypeData = _plain_element()
	_hit(_horde._pos[0], 0.05, [Rules.Trait.DOMINO], 0, 1.0, neutral)
	var down: int = 0
	for i: int in 6:
		down += 1 if _horde._state[i] == Horde.STATE_DOWNED else 0
	_expect("Domino: ne cade uno, cadono tutti", down == 6, down)

	_stage()
	var pair: Array = _reacting_pair()
	_hit(near, 1.2)
	for i: int in 6:
		_horde._mark[i] = 0
	_horde._set_mark(0, pair[0])
	var reacted: Array = [0]
	var count: Callable = func(_r: ReactionData, at: PackedVector2Array, _l: PackedVector2Array, _s: int) -> void: reacted[0] += at.size()
	_horde.reactions_triggered.connect(count)
	_hit(_horde._pos[0], 0.05, [Rules.Trait.FUSE], 0, 1.0, _element(pair[1] - 1), func(attack: AttackInfo) -> void: attack.single_target = true)
	_horde.reactions_triggered.disconnect(count)
	_expect("Miccia: reagisce uno, reagiscono tutti", reacted[0] >= 6, reacted[0])

	_stage()
	_horde._pos[7] = near + Vector2(3.0, 0.0)
	_hit(near, 1.2, [], Rules.Gem.LONG_THREAD)
	_expect("Filo lungo: lega anche il vicino", _horde._link[7] == 1)
	_hit(near, 1.2, [], Rules.Gem.LOAN)
	_expect("Prestito: dopo non resta nessun filo", _horde.linked_count() == 0)

	_stage()
	_hit(near, 1.2)
	_links.burst_running = false
	_links.closing = true
	_links.left = 5.0
	hp = _horde._hp[1]
	var base: AttackInfo = AttackInfo.new(7.0, neutral, false)
	base.source = 0
	_horde._grid.clear()
	await _seconds(0.1)
	hp = _horde._hp[1]
	_expect("Chiusura: un attacco base a segno", _horde.hit_first_enemy(_horde._pos[0], 0.05, base))
	_expect("Chiusura: arriva anche agli altri legati", _horde._hp[1] < hp, "%.1f -> %.1f" % [hp, _horde._hp[1]])
	_links.left = 0.05
	await _seconds(0.3)
	_expect("i fili scadono da soli", _horde.linked_count() == 0)


# Un elemento a cui la prima specie non è né debole né resistente.
func _plain_element() -> TypeData:
	for type: TypeData in _horde._type_index:
		var bit: int = _horde._type_bit[type]
		if _horde._kind_weak_bits[0] & bit == 0 and _horde._kind_resist_bits[0] & bit == 0:
			return type
	return _element(0)


func _reacting_pair() -> Array:
	for a: int in range(1, 9):
		for b: int in range(1, 9):
			if _horde._reaction_of[a * Horde.ELEMENT_SLOTS + b] != -1:
				return [a, b]
	return [1, 2]


func _seconds(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


# Tre mosse vere, dalla coda del Focus alla fine della raffica, con tutte le gemme.
func _whole_burst() -> void:
	var squad: Squad = test.squad
	var time: TimeSystem = test.time
	for round_index: int in 4:
		_stage()
		_links.burst_running = false
		squad._cooldown_left.fill(0.0)
		time.on_focus_granted(100.0)
		var slots: PackedInt32Array = PackedInt32Array()
		for monster: int in 3:
			slots.append(squad._technique_owner.find(monster))
		for slot: int in slots:
			_links.set_gem(squad._techniques[slot], [Rules.Gem.NONE, Rules.Gem.RELAY, Rules.Gem.LOAN, Rules.Gem.DOUBLE][round_index])
			_links.set_trait(squad._techniques[slot], [Rules.Trait.CHOIR, Rules.Trait.OPENER, Rules.Trait.SNOWBALL, Rules.Trait.HELPER][round_index])
		var radius: float = squad._techniques[slots[0]].radius
		var range_before: float = squad._techniques[slots[0]].attack_range
		await _seconds(1.2)
		time._set_focus_active(true)
		for slot: int in slots:
			var at: Vector2 = Vector2(3.0, 0.0)
			squad.on_technique_confirmed(slot, at, at)
		await _seconds(0.2)
		_expect("giro %d: tre mosse in coda, l'anteprima le legge" % round_index, squad._queue_slots.size() == 3 and test.view._preview.rows.size() == 3, "Focus %.0f" % time.focus)
		var spent: float = [25.0, 100.0, 100.0, 0.0][round_index]
		_expect("giro %d: il prezzo delle gemme" % round_index, absf(time.focus - spent) < 3.0, "%.0f, atteso %.0f" % [time.focus, spent])
		time._set_focus_active(false)
		if time._cut_in_left > 0.0:
			time._end_cut_in()
		for k: int in 80:
			await _seconds(0.1)
			if squad._queue_slots.is_empty() and not time._burst_lock:
				break
		_expect("giro %d: raffica finita" % round_index, squad._queue_slots.is_empty() and not _links.burst_running)
		_expect("giro %d: la mossa è tornata grande come prima" % round_index, is_equal_approx(radius, squad._techniques[slots[0]].radius) and is_equal_approx(range_before, squad._techniques[slots[0]].attack_range))
		if round_index == 0:
			_expect("Coro: tornate subito pronte", squad._cooldown_left[slots[0]] <= 0.0 and squad._cooldown_left[slots[2]] <= 0.0)



# I caratteri e le gemme che cambiano solo la grandezza, l'ordine o la ricarica.
func _orders() -> void:
	var a: TechniqueData = TechniqueData.new()
	var b: TechniqueData = TechniqueData.new()
	a.resource_path = "res://prova_a.tres"
	b.resource_path = "res://prova_b.tres"
	var moves: Array[TechniqueData] = [a, b]
	var who: PackedInt32Array = PackedInt32Array([0, 1])
	var rules: Resource = _links.config
	_links.set_trait(a, Rules.Trait.OPENER)
	_links.set_trait(b, Rules.Trait.OPENER)
	_expect("Apripista: grande solo se è la prima", is_equal_approx(_links.scale_at(moves, who, 0, 0), rules.opener_scale) and is_equal_approx(_links.scale_at(moves, who, 1, 0), 1.0))
	_links.set_gem(b, Rules.Gem.STUBBORN)
	_expect("Testarda: vale anche per seconda", is_equal_approx(_links.scale_at(moves, who, 1, 0), rules.opener_scale))
	_links.set_trait(b, Rules.Trait.SNOWBALL)
	_links.set_gem(b, Rules.Gem.MIRROR)
	_expect("Specchio + Valanga: i due caratteri si sommano", is_equal_approx(_links.scale_at(moves, who, 1, 10), rules.opener_scale * (1.0 + 10 * rules.snowball_per_link)))
	_links.set_trait(a, Rules.Trait.HELPER)
	_links.set_trait(b, Rules.Trait.SAP)
	_links.set_gem(b, Rules.Gem.NONE)
	_expect("Spalla: è grande quella dopo", is_equal_approx(_links.scale_at(moves, who, 1, 0), rules.helper_scale) and is_equal_approx(_links.scale_at(moves, who, 0, 0), 1.0))
	_links.set_trait(a, Rules.Trait.SOLO)
	var alone: Array[TechniqueData] = [a]
	_links.begin_shot(alone, PackedInt32Array([0]), 0, 0)
	_expect("Solista: mezza ricarica", is_equal_approx(_links.cooldown_scale(), rules.solo_cooldown))
	_links.set_gem(a, Rules.Gem.DOUBLE_KNOT)
	_links.begin_shot(moves, who, 0, 0)
	_links.begin_shot(moves, who, 1, 0)
	_expect("Nodo doppio: la mossa dopo colpisce due volte", (_links._shots[b] as Rules.Shot).double_hit and not (_links._shots[a] as Rules.Shot).double_hit)
	_links.forget()
	_links.burst_running = false


# Quarta corda: quattro mosse in coda; Richiamo in fondo: torna pronta.
func _fourth_and_recall() -> void:
	var squad: Squad = test.squad
	var time: TimeSystem = test.time
	_stage()
	_links.burst_running = false
	squad._cooldown_left.fill(0.0)
	time.config.focus_max = 300.0
	time.on_focus_granted(300.0)
	for slot: int in squad._techniques.size():
		_links.set_trait(squad._techniques[slot], Rules.Trait.CLOSER)
		_links.set_gem(squad._techniques[slot], Rules.Gem.NONE)
	_links.set_gem(squad._techniques[0], Rules.Gem.FOURTH)
	_links.set_gem(squad._techniques[3], Rules.Gem.RECALL)
	time._set_focus_active(true)
	for slot: int in 5:
		squad.on_technique_confirmed(slot, Vector2(3.0, 0.0), Vector2(3.0, 0.0))
	_expect("Quarta corda: quattro in coda, la quinta no", squad._queue_slots.size() == 4, squad._queue_slots.size())
	time._set_focus_active(false)
	time._end_cut_in()
	for k: int in 100:
		await _seconds(0.1)
		if squad._queue_slots.is_empty():
			break
	_expect("Richiamo: l'ultima è già pronta, le altre no", squad._cooldown_left[3] <= 0.0 and squad._cooldown_left[0] > 0.0)
	_expect("Chiusura: i fili restano dopo la raffica", _links.closing and _links.left > 5.0, _links.left)


# --- Schermate -------------------------------------------------------------------

func _snap(label: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(shots.path_join(label + ".png"))


func _point(at: Vector2) -> Vector2:
	return get_viewport().get_camera_3d().unproject_position(Vector3(at.x, 0.0, at.y))


func _mouse(at: Vector2, click: bool) -> void:
	var move: InputEventMouseMotion = InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	Input.parse_input_event(move)
	await _seconds(0.5)
	if not click:
		return
	for pressed: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = at
		event.global_position = at
		event.pressed = pressed
		Input.parse_input_event(event)
		await get_tree().process_frame


func _pictures() -> void:
	var squad: Squad = test.squad
	_horde.links_hit.connect(func(count: int, _at: Vector2) -> void: print("legati colpiti: ", count))
	_horde.links_broken.connect(func() -> void: print("catena spezzata"))
	_horde.links_burst.connect(func(points: PackedVector2Array, _r: float, _c: Color) -> void: print("scoppi: ", points.size()))
	_stage(400.0)
	_horde.spawn(30, 1)
	for i: int in _horde._count:
		_horde._speed[i] = 0.0
		_horde._hp[i] = 300.0
		var middle: Vector2 = Vector2(3.5, 1.0) if i % 2 == 0 else Vector2(-3.0, 3.5)
		_horde._pos[i] = squad._tamer_pos + middle + Vector2.from_angle(i * 2.4) * (0.4 + 0.1 * i)
	_links.burst_running = false
	_links.set_trait(squad._techniques[6], Rules.Trait.BLASTER)
	_links.set_gem(squad._techniques[3], Rules.Gem.MIRROR)
	for slot: int in squad._techniques.size():
		print(slot, " ", squad._technique_owner[slot], " ", squad._techniques[slot].display_name, " ", Rules.TRAITS[_links.trait_of(squad._techniques[slot])][0])
	await _press(KEY_G)
	await _seconds(0.4)
	await _snap("0_pannello")
	await _press(KEY_G)
	await _press(KEY_SPACE)
	await _seconds(1.2)
	await _snap("1_lista")
	for step: int in 3:
		await _press(KEY_Q)
		await _seconds(1.0)
		await _mouse(_point(squad._tamer_pos + [Vector2(3.5, 1.0), Vector2(3.5, 1.0), Vector2(3.0, 1.0)][step]), false)
		await _seconds(0.5)
		await _snap("%d_mira" % (step + 2))
		await _mouse(_point(squad._tamer_pos + [Vector2(3.5, 1.0), Vector2(3.5, 1.0), Vector2(3.0, 1.0)][step]), true)
		await _seconds(0.8)
	await _snap("5_coda")
	await _press(KEY_SPACE)
	await _seconds(0.4)
	test.time._end_cut_in()
	for k: int in 9:
		await _seconds(0.5)
		await _snap("6_raffica_%d" % k)


# Tante raffiche con squadre, caratteri, gemme e mire a caso in mezzo a una folla vera.
func _fuzz() -> void:
	var squad: Squad = test.squad
	var time: TimeSystem = test.time
	var tally: Dictionary = {"colpi": 0, "legati": 0, "spezzate": 0, "scoppi": 0, "piu": 0}
	_horde.links_hit.connect(func(count: int, _at: Vector2) -> void:
		tally.colpi += 1
		tally.legati += count
		tally.piu = maxi(tally.piu, count))
	_horde.links_broken.connect(func() -> void: tally.spezzate += 1)
	_horde.links_burst.connect(func(_p: PackedVector2Array, _r: float, _c: Color) -> void: tally.scoppi += 1)
	var all: Array[TechniqueData] = []
	for folder: String in ["signatures", "fire", "water", "earth", "nature", "air", "lightning", "metal", "corruption", "body"]:
		for file: String in DirAccess.get_files_at("res://data/moves/" + folder):
			if file.ends_with(".tres"):
				var move: TechniqueData = load("res://data/moves/%s/%s" % [folder, file]) as TechniqueData
				if move != null:
					all.append(move)
	print("mosse nel giro: ", all.size())
	# Livelli, evoluzioni e proposte di mosse non fermano il tempo in questo giro.
	for item: Array in [["ProgressionSystem", "level_up_changed"], ["EvolutionSystem", "evolution_changed"], ["MovesSystem", "learning_changed"]]:
		var from: Node = test.main.get_node(item[0])
		for link: Dictionary in from.get_signal_connection_list(item[1]):
			if (link.callable as Callable).get_object() == time:
				from.disconnect(item[1], link.callable)
	var bursts: int = 0
	for start: int in range(0, all.size(), 6):
		print("giro ", start, "  tempo x", time.sim_speed, "  raffica in corso ", time._burst_lock, "  pausa ", [time._paused, time._evolving, time._learning, time._run_over], "  nemici ", _horde._count, "  s ", Time.get_ticks_msec() / 1000)
		for monster: int in 3:
			var pair: Array[TechniqueData] = [all[(start + monster * 2) % all.size()], all[(start + monster * 2 + 1) % all.size()]]
			squad.set_start_moves(monster, pair)
		if _horde._count < 150:
			_horde.spawn(100)
		test.main.get_node("Tamer").on_heal_requested(1.0)
		for turn: int in 2:
			squad._cooldown_left.fill(0.0)
			time.on_focus_granted(300.0)
			for i: int in _horde._count:
				if i % 2 == 0 and _horde._elite_id[i] < 0:
					_horde._pos[i] = squad._tamer_pos + Vector2.from_angle(randf() * TAU) * randf_range(1.0, 7.0)
			for move: TechniqueData in squad._techniques:
				_links.set_trait(move, randi())
				_links.set_second(move, randi())
				_links.set_gem(move, randi())
			for k: int in 60:
				if time.sim_speed > 0.0 and not time._burst_lock:
					break
				if test.main.get_node("LevelUpScreen").visible:
					await _press(KEY_1)
				await _seconds(0.05)
			time._set_focus_active(true)
			var slots: Array = range(squad._techniques.size())
			slots.shuffle()
			for slot: int in slots:
				var at: Vector2 = squad._tamer_pos + Vector2.from_angle(randf() * TAU) * randf_range(1.0, 6.0)
				var move: TechniqueData = squad._techniques[slot]
				var from: Vector2 = squad._world_positions[squad._technique_owner[slot]]
				if move.shape == TechniqueData.Shape.CIRCLE:
					squad.on_technique_confirmed(slot, at, at)
				else:
					squad.on_technique_confirmed(slot, from, from + (at - from).normalized() * move.attack_range)
			await _seconds(0.1)
			time._set_focus_active(false)
			if time._cut_in_left > 0.0:
				time._end_cut_in()
			for k: int in 60:
				await _seconds(0.05)
				if squad._queue_slots.is_empty():
					break
			bursts += 1
			_expect("mai più legati del massimo", _horde.linked_count() <= _links.config.max_links) if _horde.linked_count() > _links.config.max_links else null
	print("raffiche ", bursts, ": ", tally, ", nemici ", _horde._count)
