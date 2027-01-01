class_name LinkFocusTest
extends LinksTest
## Prova del passo L6 dei colpi legati: cosa si vede e si sente
## (scenes/tests/test_link_focus.tscn), nella partita vera con lo Stratega,
## quattro mostri in campo e due in riserva. Opzioni, dopo "--":
##   --quit-at-end      fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --seed=<numero>    altre code a caso
##   --bench            scrive quanto costano un'anteprima e un fotogramma
##                      dell'orda con 300 nemici, e si chiude
##   --shots=<cartella> fa le schermate e si chiude (serve uno schermo, anche
##                      finto: xvfb-run -a -s "-screen 0 1920x1080x24")
## Senza opzioni si gioca come sempre coi colpi legati accesi.

const FOUR_KEYS: Array[Key] = [KEY_X, KEY_1, KEY_2, KEY_3, KEY_6, KEY_ENTER, KEY_ENTER, KEY_ENTER]
const GEM: Dictionary = MoveGemData.Id
const TRAIT: Dictionary = MoveCharacterData.Id
const FORKED: TechniqueData = preload("res://data/moves/lightning/forked_lightning.tres")
const FROND_FAN: TechniqueData = preload("res://data/moves/signatures/frond_fan.tres")
const RAILSHOT: TechniqueData = preload("res://data/moves/metal/railshot.tres")
const FAN_FLAMES: TechniqueData = preload("res://data/moves/fire/fan_the_flames.tres")
const COUP: TechniqueData = preload("res://data/moves/metal/coup_de_grace.tres")
const TREMOR: TechniqueData = preload("res://data/moves/earth/tremor.tres")
const LAVA_FLOW: TechniqueData = preload("res://data/moves/fire/lava_flow.tres")
const BEAR_TRAP: TechniqueData = preload("res://data/moves/signatures/bear_trap.tres")
const HEDGEHOG: TechniqueData = preload("res://data/moves/metal/hedgehog.tres")
const HONEYPOT: TechniqueData = preload("res://data/moves/nature/honeypot.tres")
const SINKHOLE: TechniqueData = preload("res://data/moves/earth/sinkhole.tres")
const EVIL_EYE: TechniqueData = preload("res://data/moves/body/evil_eye.tres")
## Mosse che colpiscono a caso: il loro numero è una stima. Le prime quattro
## le esclude il progetto; Stormcatcher è come Thunderhead: ogni fulmine
## sceglie da sé, tirando a caso, chi colpire.
const BY_CHANCE: PackedStringArray = ["thunderhead", "downpour", "crystal_shower", "needlestorm", "stormcatcher"]
## Le cose che restano in campo dopo il lancio, elenco per elenco (CombatSystem).
const LEFTOVERS: PackedStringArray = ["_burns", "_vortices", "_rains", "_traps", "_living", "_brambles", "_springs", "_end_bursts", "_pull_bursts", "_lures", "_wires", "_clouds", "_storms", "_growing_areas", "_echoes", "_wards"]
const SEED: int = 20261222
## Quanti secondi veri si aspetta il momento di una schermata.
const SHOT_LIMIT: float = 60.0
const RANDOM_QUEUES: int = 20
const RANDOM_ALTERATIONS: int = 40
## Quanti controlli deve fare: se uno script si rompe a metà gruppo, ne mancano.
const EXPECTED: int = 75

var _wheel: TechniqueWheel
var _aim: AimPreview
var _cut_in: FocusCutIn
var _reserve: ReserveSystem
var _sounds: SoundSystem
var _view: Node
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

## L'ultima risposta dell'orda: reach, broken, scales, linked.
var _answer: Dictionary = {}
var _asked: int = 0
var _area: Dictionary = {}
var _played: Array[SoundData] = []
## Chi hanno preso davvero i colpi di lancio di ogni mossa, e chi ha spezzato.
var _struck: Dictionary = {}
var _broke: Dictionary = {}
## Le pause vere della raffica, che _hurry accorcia: [numero, valore].
var _pauses: Dictionary = {}
## A quale mostro la prova ha dato ogni mossa.
var _given: Dictionary = {}
## L'ultima rotolata di Get the Ball Rolling.
var _roll: HordeScrapes.Roll
## Chi hanno trascinato i figli dell'ultima Family Ties.
var _haul: HordeKids.Haul
## Con --moves=<file>,... solo queste mosse, e solo la prova una per una.
var _only: PackedStringArray = PackedStringArray()
## Le schermate non riuscite.
var _missed: int = 0


## L'orda vera, che in più segna chi prende ogni mossa della raffica.
class ListeningHorde extends HordeLinks:
	signal shot_struck(shot: LinkShot, who: PackedInt32Array)
	signal shot_broke(shot: LinkShot)

	func _after_strike(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo, center: Vector2) -> void:
		var strike: Strike = _strike_now
		var counts: bool = strike.shot != null and strike.launch and (attack.can_react or not strike.shot.closed)
		super(shape, a, b, size, attack, center)
		if counts:
			shot_struck.emit(strike.shot, PackedInt32Array(strike.struck.keys()))

	func _close(shot: LinkShot) -> void:
		var before: int = _breaks
		super(shot)
		if _breaks > before:
			shot_broke.emit(shot)

	var _breaks: int = 0

	func _ready() -> void:
		super()
		links_broken.connect(func() -> void: _breaks += 1)


func _ready() -> void:
	process_priority = 200
	_game = GAME.instantiate()
	_listen_to(_game.get_node("Horde"))
	turn_on(_game, CONFIG)
	add_child(_game)
	if OS.get_cmdline_user_args().has("--quit-at-end") or OS.get_cmdline_user_args().has("--bench"):
		_run.call_deferred()
	elif _shots_folder() != "":
		_shoot.call_deferred()


# Mette l'orda che ascolta al posto di quella del gioco, coi suoi stessi dati.
func _listen_to(horde: Node) -> void:
	var values: Dictionary = {}
	for property: Dictionary in horde.get_property_list():
		if property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and property.usage & PROPERTY_USAGE_STORAGE:
			values[property.name] = horde.get(property.name)
	horde.set_script(ListeningHorde)
	for key: String in values:
		horde.set(key, values[key])


func _shots_folder() -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			return arg.trim_prefix("--shots=")
	return ""


func _meet() -> void:
	_wheel = _game.get_node("TechniqueWheel")
	_aim = _game.get_node("AimPreview")
	_cut_in = _game.get_node("FocusCutIn")
	_reserve = _game.get_node("Reserve")
	_sounds = _game.get_node("Sounds")
	_view = _game.get_node_or_null("LinkView")


func _run() -> void:
	await _prepare(FOUR_KEYS)
	_meet()
	print("Colpi legati, cosa si vede e si sente")
	_check(_view != null and _horde.has_signal("link_preview_changed"), "la scena di gioco ha i fili da vedere e l'orda sa fare l'anteprima")
	if _view == null:
		_finish("Colpi legati, i fili nel Focus", EXPECTED)
		return
	for k: int in 2:
		await _key(KEY_F8)
	_no_evolution()
	for pause: String in ["hit_stop_seconds", "finale_hit_stop_seconds", "windup_seconds", "focus_reopen_delay"]:
		_pauses[pause] = _time.config.get(pause)
	_hurry()
	_time.config.focus_regen_per_second = 0.0
	_time.config.focus_max = 1000.0
	_rng.seed = SEED
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--moves="):
			_only = arg.trim_prefix("--moves=").split(",")
		if arg.begins_with("--seed="):
			_rng.seed = int(arg.trim_prefix("--seed="))
	_horde.connect("link_preview_changed", func(reach: PackedInt32Array, broken: PackedByteArray, scales: PackedFloat32Array, linked: PackedVector2Array) -> void:
		_answer = {reach = reach, broken = broken, scales = scales, linked = linked})
	_view.connect("link_preview_requested", func(_moves: Array[TechniqueData], _gems: Array[MoveGemData], _aims: PackedVector2Array) -> void: _asked += 1)
	_horde.connect("shot_struck", func(shot: LinkShot, who: PackedInt32Array) -> void:
		var seen: Dictionary = _struck.get_or_add(_squad._technique_sources[_squad._techniques.find(shot.technique)], {})
		for i: int in who:
			seen[i] = true)
	# I rimbalzi di Hot Air che arrivano a fili già spenti colpiscono lo stesso: si contano anche quelli.
	_horde.connect("balloon_bounced", func(at: Vector2, attack: AttackInfo) -> void:
		var seen: Dictionary = _struck.get_or_add(_squad._technique_sources[_squad._techniques.find(attack.technique.source_file() if _squad._techniques.find(attack.technique) < 0 else attack.technique)], {})
		for i: int in _horde._count:
			if _horde._pos[i].distance_to(at) < 0.01:
				seen[i] = true)
	_combat.roll_wanted.connect(func(_monster: int, _move: TechniqueData, _attack: AttackInfo, _from: Vector2, _to: Vector2, _wide: float) -> void: _roll = _horde._scrapes._rolls[-1])
	_combat.home_called.connect(func(_monster: int, _attack: AttackInfo, _at: Vector2, _size: float) -> void:
		_haul = _horde._kids.kids[0].haul if not _horde._kids.kids.is_empty() else HordeKids.Haul.new())
	_horde.connect("shot_broke", func(shot: LinkShot) -> void: _broke[_squad._technique_sources[_squad._techniques.find(shot.technique)]] = true)
	_squad.link_shot_started.connect(func(_shot: LinkShot) -> void: _only_launches())
	_aim.aim_area_changed.connect(func(active: bool, shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, _type: TypeData) -> void:
		if active:
			_area = {shape = shape, a = a, b = b, size = size})
	_sounds.sound_played.connect(func(sound: SoundData, _pitch: float) -> void: _played.append(sound))
	if OS.get_cmdline_user_args().has("--bench"):
		await _bench()
		return
	await _check_every_move()
	if not _only.is_empty():
		if OS.get_cmdline_user_args().has("--queues"):
			await _check_random_queues()
		_finish("Colpi legati, mosse scelte", 5 if OS.get_cmdline_user_args().has("--queues") else 3)
		return
	await _check_random_queues()
	_check_fast_leaves()
	await _check_not_striking()
	await _check_threads_now()
	await _check_first_removed()
	await _check_aimed_size()
	await _check_marks()
	await _check_fits()
	await _check_presentation()
	await _check_same_number()
	await _check_order()
	await _check_burst_view()
	await _check_closer()
	await _check_alterations()
	await _check_off()
	_finish("Colpi legati, i fili nel Focus", EXPECTED)


# Tutte queste mosse riempirebbero i traguardi: nessuno deve evolvere a metà prova.
func _no_evolution() -> void:
	for link: Dictionary in _game.get_node("EvolutionSystem").get_incoming_connections():
		(link["signal"] as Signal).disconnect(link["callable"])


# --- Preparare --------------------------------------------------------------------

# L'anteprima conta i colpi di lancio. Quello che una mossa lascia in campo (fuoco,
# evocazioni, trappole) e le reazioni fra gli elementi legano anche dopo, secondo
# il momento in cui scattano: non si può prevedere. Per confrontare lancio con
# lancio, prima di ogni mossa qui spariscono.
func _only_launches() -> void:
	for list: String in LEFTOVERS:
		_combat.get(list).clear()
	(_game.get_node("Summons") as SummonSystem).clear()
	_horde._mark.fill(0)


# Lo slot di una mossa di chi è in campo: può averla anche chi sta in riserva.
func _give(monster: int, moves: Array[TechniqueData]) -> void:
	_all_back()
	super(monster, moves)
	for move: TechniqueData in moves:
		_given[move] = monster


# Senza i gorghi e le barriere rimasti dalle prove prima, che trascinerebbero o
# fermerebbero questi nemici.
func _enemies(points: PackedVector2Array) -> void:
	_horde._pulls.clear()
	_combat._barriers.clear()
	_combat._emit_barriers()
	super(points)


# La mossa del mostro a cui l'ha data la prova: un altro può averla di suo.
func _slot(move: TechniqueData) -> int:
	for slot: int in _squad._technique_sources.size():
		if _given.has(move) and _squad._technique_owner[slot] != _given[move]:
			continue
		if _squad._technique_sources[slot] == move and not _squad._is_out(_squad._technique_owner[slot]):
			return slot
	return -1


func _gem_file(id: MoveGemData.Id) -> MoveGemData:
	for gem: MoveGemData in CONFIG.gems:
		if gem.id == id:
			return gem
	return null


func _gem(move: TechniqueData, id: MoveGemData.Id) -> void:
	_squad.set_gem(_slot(move), _gem_file(id))


# Tutte le mosse del gioco, senza quelle che colpiscono a caso.
func _catalog() -> Array[TechniqueData]:
	var moves: Array[TechniqueData] = []
	for folder: String in ["air", "body", "corruption", "earth", "fire", "lightning", "metal", "nature", "signatures", "water"]:
		for file: String in ResourceLoader.list_directory("res://data/moves/" + folder):
			if file.ends_with(".tres") and not BY_CHANCE.has(file.get_basename()):
				var move: TechniqueData = load("res://data/moves/%s/%s" % [folder, file])
				# Hit and Run fa uscire dal campo chi la usa: i controlli dopo non troverebbero più il mostro.
				if not move.swaps_out and (_only.is_empty() or _only.has(file.get_basename())):
					moves.append(move)
	return moves


# Il Focus aperto a coda vuota, con tutto pronto; coi mostri attorno al domatore,
# o (roaming) dove li ha lasciati la raffica di prima.
func _open(roaming: bool = false) -> void:
	await _until(func() -> bool: return not _time._burst_lock and _squad._queue_slots.is_empty())
	await _until(func() -> bool: return _squad._arriving.count(1) == 0)
	_forget()
	_struck.clear()
	_broke.clear()
	_squad._cooldown_left.fill(0.0)
	_squad._held.fill(0)
	# Gli attacchi base caricano la batteria mentre la raffica va: qui stanno zitti.
	_squad._attack_timer.fill(INF)
	_squad._dashing.fill(0)
	_time.focus = _time.config.focus_max
	if not roaming:
		for monster: int in _squad._offsets.size():
			_squad._offsets[monster] = Vector2.from_angle(TAU * monster / 4.0) * 1.3
			# Anche chi una mossa di prima ha lasciato lontano, e ancora non è tornato.
			_squad._world_positions[monster] = _horde._tamer_pos + _squad._offsets[monster]
			_squad._hold_position[monster] = _squad._world_positions[monster]
	if not _time.focus_active:
		_time._set_focus_active(true)
	await _frames(2)


# Chi è uscito con Hit and Run rientra: le prove danno le mosse ai primi quattro.
func _all_back() -> void:
	var reserve: ReserveSystem = _game.get_node("Reserve")
	for monster: int in 4:
		if reserve.reserve().has(monster):
			var guests: Array = Array(reserve.field()).filter(func(other: int) -> bool: return other >= 4)
			reserve.swap(guests[0], monster)


# Mette in coda [mossa, punto] e aspetta che l'anteprima risponda.
func _line_up(aims: Array) -> void:
	for aim: Array in aims:
		var slot: int = _slot(aim[0])
		var live: TechniqueData = _squad._techniques[slot]
		var a: Vector2 = aim[1]
		var b: Vector2 = aim[1]
		if live.shape == TechniqueData.Shape.LINE or live.shape == TechniqueData.Shape.CONE:
			a = _squad._world_positions[_squad._technique_owner[slot]]
			b = a + (b - a).normalized() * live.attack_range
		elif live.shape == TechniqueData.Shape.CIRCLE:
			var from: Vector2 = _squad._world_positions[_squad._technique_owner[slot]]
			a = from + (a - from).limit_length(live.attack_range)
			b = a
		_squad.on_technique_confirmed(slot, a, b)
	await _fresh()


# Aspetta un'anteprima nuova.
func _fresh() -> void:
	var before: int = _asked
	await _until(func() -> bool: return _asked > before, 1.0)


# Chiude il Focus e aspetta la raffica intera, con tutti i colpi arrivati.
func _fire(count: int, after: float = 0.05) -> void:
	_time._set_focus_active(false)
	if _time._cut_in_left > 0.0:
		_time._end_cut_in()
	await _until(func() -> bool: return _launches.size() >= count and _shots.all(func(shot: LinkShot) -> bool: return shot.closed or not shot.strikes) and _combat._rings.is_empty())
	await _game_seconds(after)


func _empty() -> void:
	while not _squad._queue_slots.is_empty():
		_squad.on_unqueue_requested()
	_time._set_focus_active(false)


# Nemici sparsi, inchiodati dove sono: né spinte né tirate li spostano.
func _scatter(count: int, reach: float) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	for k: int in count:
		points.append(_at(0.0) + Vector2.from_angle(_rng.randf() * TAU) * reach * sqrt(_rng.randf()))
	_enemies(points)
	_still()


func _still() -> void:
	for i: int in _horde._count:
		_horde._pin_left[i] = INF


# Heatseeker va da sola su chi brucia: qui brucia solo il nemico i, senza spegnersi.
func _set_fire(i: int) -> Vector2:
	_horde._status[i] |= Horde.STATUS_BURN
	_horde._burn_left[i] = INF
	_horde._burn_steps[i] = 1
	await _frames(10)
	return _horde._pos[i]


# Crunch Time va da sola sulla preda della formica: qui la preda è il nemico più vicino a chi la usa.
func _hunt(monster: int) -> Vector2:
	var i: int = 0
	for k: int in _horde._count:
		if _horde._pos[k].distance_to(_squad._world_positions[monster]) < _horde._pos[i].distance_to(_squad._world_positions[monster]):
			i = k
	_squad._scent._prey[monster] = _horde._pos[i]
	await _frames(2)
	return _horde._pos[i]


# Deep Dive e Hall of Mirrors vanno sul banco del martin pescatore: qui se ne finge uno, attorno a un nemico.
func _shoal(monster: int) -> Vector2:
	var at: Vector2 = _horde._pos[_rng.randi_range(0, _horde._count - 1)]
	_squad._shoal._at[monster] = at
	await _frames(2)
	return at


# Lion's Tooth vuole un dente di leone, No Stone Unturned dei sassi: finti, dove sta chi la usa.
func _plant(move: TechniqueData, at: Vector2, monster: int = 1) -> void:
	_horde._stones.stones.clear()
	if move.effect == TechniqueData.Effect.STONES:
		for k: int in 3:
			_horde._stones.dig(monster, at + Vector2(1.5 * k - 1.5, 2.0), 3)
		return
	if move.picks != TechniqueData.Picks.AROUND_FLOWERS or move.effect != TechniqueData.Effect.SCATTER:
		return
	_horde._sowing.flowers.clear()
	var flower: HordeSeeds.Flower = HordeSeeds.Flower.new()
	flower.at = at
	flower.left = 1000.0
	_horde._sowing.flowers.append(flower)
	_squad._gauges.flowers = PackedVector2Array([at])


# Figli del cactus (due sulla coda, due già addosso a qualcuno) e scie del calamaro: finti, di chi usa la mossa.
func _plant_kin(move: TechniqueData, monster: int) -> void:
	_horde._kids.clear()
	_horde._wakes.wakes.clear()
	if move.effect == TechniqueData.Effect.CALL_HOME or move.picks == TechniqueData.Picks.BEARING and move.effect == TechniqueData.Effect.SCATTER:
		var home: HordeKids.Home = HordeKids.Home.new()
		home.at = _squad._world_positions[monster]
		home.tail = 4
		home.gauge = (load("res://data/monsters/cactus.tres") as MonsterData).gauge
		home.element = move.type
		_horde._kids.placed(monster, home)
		for i: int in [0, 1]:
			_horde._kids._new_kid(monster, home.at, i, null).state = HordeKids.State.HOLDING
			_horde._kids.kids[-1].at = _horde._pos[i]
			_horde._kids.kids[-1].left = 1000.0
	if move.effect == TechniqueData.Effect.STORM:
		for k: int in 2:
			var wake: HordeWakes.Wake = HordeWakes.Wake.new()
			wake.owner = monster
			wake.a = _horde._tamer_pos + Vector2(-5.0, 2.0 * k - 1.0)
			wake.b = _horde._tamer_pos + Vector2(5.0, 1.0 - 2.0 * k)
			wake.way = wake.a.direction_to(wake.b)
			wake.tip = 100.0
			wake.left = 1000.0
			_horde._wakes.wakes.append(wake)


# Un punto a cui mirare: vicino a un nemico a caso.
func _some_target() -> Vector2:
	return _horde._pos[_rng.randi_range(0, _horde._count - 1)] + Vector2(_rng.randf_range(-0.6, 0.6), _rng.randf_range(-0.6, 0.6))


# Confronta l'anteprima con quello che è successo: [] se tutto uguale.
func _differences(moves: Array, said: Dictionary) -> Array:
	var wrong: Array = []
	for place: int in moves.size():
		var move: TechniqueData = moves[place]
		var real: int = (_struck.get(move, {}) as Dictionary).size()
		var broke: bool = _broke.has(move)
		if place >= said.reach.size() or said.reach[place] != real or (said.broken[place] == LinkRules.Chain.BREAKS) != broke:
			wrong.append("%d %s: detto %s, vero %d%s" % [place + 1, move.display_name, [said.reach[place], said.broken[place]] if place < said.reach.size() else "niente", real, " (spezza)" if broke else ""])
	return wrong


# --- I controlli: l'anteprima e i colpi veri -----------------------------------------

# Ogni mossa da sola: prende quelli che dice.
func _check_every_move() -> void:
	var wrong: Array = []
	var few: PackedStringArray = PackedStringArray()
	var tried: int = 0
	for move: TechniqueData in _catalog():
		# Prima di mirare, non solo prima del colpo: Thorn Volley ha una spina in più per
		# ogni cosa in campo, e l'anteprima conterebbe quelle che il lancio non trova più.
		_only_launches()
		_scatter(40, 7.0)
		_give(tried % 4, [move])
		await _open(true)
		var target: Vector2 = _some_target()
		if move.seeks_burning > 0.0:
			target = await _set_fire(0)
		if move.seeks_prey:
			target = await _hunt(tried % 4)
		_squad._shoal._at.clear()
		if move.seeks_shoal:
			target = await _shoal(tried % 4)
		if move.effect == TechniqueData.Effect.STONES:
			_plant(move, _horde._tamer_pos, tried % 4)
		_plant_kin(move, tried % 4)
		await _line_up([[move, target]])
		var said: Dictionary = _answer
		var whole: PackedFloat32Array = _horde._hp.duplicate()
		await _fire(1)
		if move.effect == TechniqueData.Effect.CALL_HOME:
			# Chi arriva al mucchio a fili già spenti è preso lo stesso.
			await _game_seconds(1.0)
			for uid: int in _haul.taken:
				_struck.get_or_add(move, {})[_horde._uid.find(uid)] = true
		if move.effect == TechniqueData.Effect.ROLL:
			# Lo stesso chi è travolto dopo un rimbalzo.
			await _game_seconds(1.0)
			for uid: int in _roll.struck:
				_struck.get_or_add(move, {})[_horde._uid.find(uid)] = true
		if move.effect == TechniqueData.Effect.CIRCUIT:
			# E chi la figura solleva e sbatte giù.
			await _game_seconds(move.slam_seconds + 2.0)
			for i: int in _horde._count:
				if _horde._hp[i] < whole[i]:
					_struck.get_or_add(move, {})[i] = true
		if move.effect in [TechniqueData.Effect.CALL_HOME, TechniqueData.Effect.STORM] or move.picks == TechniqueData.Picks.BEARING:
			if said.reach[0] < 3:
				few.append("%s %d" % [move.display_name, said.reach[0]])
			_horde._kids.forget(tried % 4)
			_horde._wakes.wakes.clear()
		if move.effect == TechniqueData.Effect.STONES:
			# Come i rimbalzi di Hot Air: i sassi che arrivano a fili già spenti travolgono lo stesso.
			for uid: int in _horde._stones.stones[0].shared:
				_struck.get_or_add(move, {})[_horde._uid.find(uid)] = true
		wrong.append_array(_differences([move], said))
		tried += 1
		if move == FROND_FAN:
			# Pungono dopo un quarto di secondo, proprio quando la mossa si chiude.
			var stings: Array = _combat._burns.filter(func(burn: Array) -> bool: return (burn[3] as AttackInfo).technique == _shots[0].technique)
			_check(not stings.is_empty() and stings.all(func(burn: Array) -> bool: return not _horde._launches(_shots[0], burn[3])), "Frond Fan: i rovi legano, ma non valgono come il lancio", stings.size())
	_check(few.is_empty(), "coi figli o le scie in campo le loro mosse ne prendono più di due", few)
	_check((tried == 200 or not _only.is_empty()) and wrong.is_empty(), "le %d mosse una per una: presi quelli detti" % tried, wrong)


# Code a caso, con gemme a caso: ogni mossa prende quelli che dice.
func _check_random_queues() -> void:
	# Senza Heatseeker: in mezzo a una coda va dove le mosse prima hanno acceso il fuoco, e mirando non si sa ancora.
	# Senza Crunch Time: va sulla preda, che le mosse prima possono spostare o far cadere. Lo stesso chi va sul banco.
	var pool: Array[TechniqueData] = _catalog().filter(func(move: TechniqueData) -> bool: return (move.character == null or move.character.id != TRAIT.PIVOT) and move.seeks_burning <= 0.0 and not move.goes_to_eye())
	var wrong: Array = []
	var ran: int = 0
	var broke: int = 0
	var grown: int = 0
	for n: int in RANDOM_QUEUES:
		_scatter(45, 8.0)
		var moves: Array[TechniqueData] = []
		while moves.size() < (4 if n % 2 == 0 else 3):
			var move: TechniqueData = pool[_rng.randi_range(0, pool.size() - 1)]
			if not moves.has(move):
				moves.append(move)
		# Un mostro per mossa; ogni tanto la seconda è dello stesso mostro.
		var owners: Array = [0, 1, 2, 3]
		if n % 5 == 4:
			owners = [0, 1, 0, 2]
		for monster: int in 4:
			var own: Array[TechniqueData] = []
			for k: int in moves.size():
				if owners[k] == monster:
					own.append(moves[k])
			if not own.is_empty():
				_give(monster, own)
		for move: TechniqueData in moves:
			var gems: Array[MoveGemData] = LinkRules.useful_gems(move, CONFIG)
			var gem: MoveGemData = gems[_rng.randi_range(0, gems.size() - 1)]
			if gem.id == GEM.DOUBLE:
				gem = gem.duplicate()
				var seconds: Array[MoveCharacterData] = LinkRules.second_characters(move, CONFIG).filter(func(c: MoveCharacterData) -> bool: return c.id != TRAIT.PIVOT)
				gem.second = seconds[_rng.randi_range(0, seconds.size() - 1)]
			_squad.set_gem(_slot(move), gem)
		if moves.size() == 4:
			_gem(moves[0], GEM.FOURTH)
		await _open(true)
		var aims: Array = []
		for move: TechniqueData in moves:
			aims.append([move, _some_target()])
		await _line_up(aims)
		var said: Dictionary = _answer
		ran += Array(said.broken).count(LinkRules.Chain.RUNS)
		broke += Array(said.broken).count(LinkRules.Chain.BREAKS)
		grown += Array(said.scales).filter(func(scale: float) -> bool: return scale > 1.0).size()
		await _fire(moves.size())
		var differences: Array = _differences(moves, said)
		if not differences.is_empty() or _launches.size() != moves.size():
			wrong.append("coda %d (%s): %s" % [n, ", ".join(moves.map(func(m: TechniqueData) -> String: return m.display_name + ("+" + _squad._gem_of(_slot(m)).display_name if _squad._gem_of(_slot(m)) != null else ""))), differences])
	_check(wrong.is_empty(), "%d code a caso: ogni mossa prende quelli detti, e spezza quando è detto" % RANDOM_QUEUES, wrong)
	_check(ran > 5 and broke > 5 and grown > 5, "fra quelle ce ne sono che corrono, che spezzano e cresciute", [ran, broke, grown])


# Le alterazioni cambiano chi si prende (triangoli, ventagli, secondi bersagli,
# Raffica): anche con loro il numero è giusto.
func _check_alterations() -> void:
	var rules: MoveUpgradesConfig = _squad.config.move_upgrades
	var pairs: Array = []
	for move: TechniqueData in _catalog():
		if not move.strikes_at_launch():
			continue
		for alteration: MoveAlterationData in rules.alteration_options_for(move, {}):
			pairs.append([move, alteration])
	var wrong: Array = []
	for n: int in RANDOM_ALTERATIONS:
		var pair: Array = pairs[_rng.randi_range(0, pairs.size() - 1)]
		var move: TechniqueData = pair[0]
		_scatter(40, 7.0)
		_give(n % 4, [move])
		var card: CardData = CardData.new()
		card.kind = CardData.Kind.UPGRADE
		card.technique = move
		card.monster = n % 4
		card.upgrade = pair[1].id
		_squad.on_card_applied(card)
		await _open(true)
		await _line_up([[move, _some_target()]])
		var said: Dictionary = _answer
		await _fire(1)
		for difference: String in _differences([move], said):
			wrong.append("%s con %s" % [difference, pair[1].id])
	_check(wrong.is_empty(), "%d mosse con un'alterazione a caso: presi quelli detti" % RANDOM_ALTERATIONS, wrong)


# L'anteprima cerca i nemici delle foglie solo lungo la loro strada: deve trovare
# gli stessi, nello stesso ordine, della domanda all'orda che fa il colpo vero.
func _check_fast_leaves() -> void:
	_scatter(300, 12.0)
	var wrong: Array = []
	var found: int = 0
	var nothing: Callable = func(_enemy: Vector2, _place: int) -> void: pass
	for n: int in 60:
		var start: Vector2 = _at(_rng.randf_range(-4.0, 4.0), _rng.randf_range(-4.0, 4.0))
		var direction: Vector2 = Vector2.from_angle(_rng.randf() * TAU)
		var length: float = _rng.randf_range(2.0, 9.0)
		var slow: PackedVector2Array = CombatSystem.leaf_path(_horde.nearest_enemy_position, start, direction, length, FROND_FAN, nothing)
		var near: PackedInt32Array = _horde._along(start, start + direction * length, FROND_FAN.hit_radius)
		var fast: PackedVector2Array = CombatSystem.leaf_path(_horde._nearest_among.bind(near), start, direction, length, FROND_FAN, nothing)
		found += slow.size()
		if slow != fast:
			wrong.append([slow, fast])
	_check(wrong.is_empty() and found > 60, "60 foglie fra 300 nemici: la ricerca veloce trova gli stessi", [found, wrong])


# Le mosse che non colpiscono non legano, ma i loro caratteri agiscono sui legati
# che ci sono: Perno li tira al punto mirato, e la mossa dopo li aspetta lì, anche
# se vengono da lontano; Linfa e Chiusura non li toccano. Qui i nemici non sono
# inchiodati (solo fermi) e le pause sono quelle vere.
func _check_not_striking() -> void:
	for pause: String in _pauses:
		_time.config.set(pause, _pauses[pause])
	for move: TechniqueData in [BEAR_TRAP, HEDGEHOG, HONEYPOT, SECOND_WIND]:
		# Hedgehog alza un muro attorno al mostro, che spinge via chi sta lì.
		if move != HEDGEHOG:
			await _check_pull(move, FLARE, 1, 7)
		await _check_pull(move, FLARE, 0, 6)
	# Tirati da lontano: la mossa dopo parte quando sono arrivati.
	await _check_pull(HONEYPOT, FLARE, 1, 7, _at(-2.5, 2.0))
	await _check_striking_pull()
	await _check_pull_waits()
	# Le pause vere non cambiano l'attesa, che è in tempo di gioco: qui sono corte
	# solo per non metterci minuti.
	_hurry()
	await _check_every_pull()
	for pause: String in _pauses:
		_time.config.set(pause, _pauses[pause])
	# Chi è inchiodato da Ancora non si fa tirare.
	await _check_pull(BEAR_TRAP, EVIL_EYE, 1, 1)
	for second: MoveCharacterData.Id in [TRAIT.SAP, TRAIT.CLOSER]:
		var last: bool = second == TRAIT.CLOSER
		var moves: Array = [FLARE, BALL, SECOND_WIND] if last else [FLARE, SECOND_WIND, BALL]
		_give(0, [FLARE])
		_give(1, [SECOND_WIND])
		_give(2, [BALL])
		_give_second(SECOND_WIND, second)
		_enemies(_ring(_at(5.0), 6))
		await _open()
		await _line_up(moves.map(func(move: TechniqueData) -> Array: return [move, _at(5.0)]))
		var said: Dictionary = _answer
		await _fire(3)
		var wrong: Array = _differences(moves, said)
		_check(wrong.is_empty() and _shots[1 if not last else 2].active.has(second) and said.reach[moves.find(BALL)] == 6 and said.linked.size() == 6 and _horde._linked().size() == 6, "%s su Second Wind: i legati restano quelli detti" % ("Chiusura" if last else "Linfa"), [wrong, said])
	_squad.set_gem(_slot(SECOND_WIND), null)
	_hurry()


# opener su 6 nemici, poi move lontano da loro, poi Ball Lightning dove li tira,
# con strays slegati già lì: ne deve prendere expected, detti e veri.
func _check_pull(move: TechniqueData, opener: TechniqueData, strays: int, expected: int, aim: Vector2 = _at(1.0, 1.0)) -> void:
	_give(0, [opener])
	_give(1, [move])
	_give(2, [BALL])
	if move.character.id != TRAIT.PIVOT:
		_give_second(move, TRAIT.PIVOT)
	var group: PackedVector2Array = _ring(_at(6.0), 6)
	_enemies(group)
	await _open()
	await _line_up([[opener, _at(6.0)], [move, aim]])
	var place: Vector2 = _squad._world_positions[1] if move.shape == TechniqueData.Shape.NO_AIM else _squad._queue_a[1]
	_enemies(group + _ring(place, strays, 0.0))
	await _line_up([[BALL, place]])
	var said: Dictionary = _answer
	await _fire(3)
	var wrong: Array = _differences([opener, move, BALL], said)
	_check(wrong.is_empty() and _shots[1].active.has(TRAIT.PIVOT) and _shots[1].strikes == move.strikes_at_launch() and said.reach[2] == expected, "%s con Perno dopo %s, %d slegati: Ball Lightning ne prende %d, come detto" % [move.display_name, opener.display_name, strays, expected], [wrong, said.reach, said.broken])


# Perno su una mossa che colpisce: la prossima parte quando ha finito di tirare,
# e trova i legati attorno al suo centro.
func _check_striking_pull() -> void:
	_give(0, [FLARE])
	_give(1, [SINKHOLE])
	_give(2, [BALL])
	_enemies(_ring(_at(5.0), 6))
	await _open()
	await _line_up([[FLARE, _at(5.0)], [SINKHOLE, _at(2.9)], [BALL, _at(0.2)]])
	var said: Dictionary = _answer
	await _fire(3)
	var wrong: Array = _differences([FLARE, SINKHOLE, BALL], said)
	_check(wrong.is_empty() and _shots[1].active.has(TRAIT.PIVOT) and said.reach == PackedInt32Array([6, 6, 6]), "Sinkhole tira: la mossa dopo li trova arrivati", [wrong, said.reach, said.broken])
	_check(_waits.size() == 1 and _near(_waits[0], CONFIG.settle_seconds + CONFIG.pull_seconds), "e parte quando la tirata è finita", _waits)


# Quando si aspetta e quando no.
func _check_pull_waits() -> void:
	for moves: Array in [[SINKHOLE, FLARE, BALL], [FLARE, BALL, SINKHOLE]]:
		await _fire_three(moves)
		_check(_waits.is_empty(), "Sinkhole %s: nessuna attesa in più" % ("per prima" if moves[0] == SINKHOLE else "per ultima"), _waits)
	await _fire_three([FLARE, HONEYPOT, BALL])
	_check(_waits.size() == 1 and _near(_waits[0], CONFIG.pull_seconds), "Honeypot: si aspetta solo la tirata", _waits)
	# Un colpo lento con Perno: la somma si ferma al massimo.
	await _fire_three([FLARE, POWDER_KEG, BALL], true)
	_check(_shots[1].active.has(TRAIT.PIVOT) and _waits.size() == 1 and _near(_waits[0], CONFIG.landing_wait_max), "Powder Keg con Perno: mai più del massimo", _waits)
	_squad.set_gem(_slot(POWDER_KEG), null)
	turn_on(_game, null)
	await _fire_three([FLARE, SINKHOLE, BALL])
	_check(_waits.is_empty() and _launches.size() == 3 and _near(_launches[2].clock - _launches[1].clock, _squad.config.launch_interval, 0.06), "spenti: nessuna attesa dopo Sinkhole", _waits)
	turn_on(_game, CONFIG)


func _fire_three(moves: Array, pivot: bool = false) -> void:
	for k: int in 3:
		_give(k, [moves[k]])
	if pivot:
		_give_second(moves[1], TRAIT.PIVOT)
	_enemies(_ring(_at(5.0), 6))
	await _open()
	for move: TechniqueData in moves:
		_squad.on_technique_confirmed(_slot(move), _at(5.0), _at(5.0))
	await _fire(3)


# Ogni mossa che può avere Perno, anche quelle in più pezzi: quando parte la
# prossima si è chiusa e nessuno è ancora in viaggio, nemmeno chi viene da lontano.
func _check_every_pull() -> void:
	var late: Array = []
	var hits: int = 0
	var capped: PackedStringArray = PackedStringArray()
	for move: TechniqueData in _catalog():
		if move == FLARE or move == BALL:
			continue
		var own: bool = move.character != null and move.character.id == TRAIT.PIVOT
		if not own and not LinkRules.second_characters(move, CONFIG).any(func(c: MoveCharacterData) -> bool: return c.id == TRAIT.PIVOT):
			continue
		_give(0, [FLARE])
		_give(1, [move])
		_give(2, [BALL])
		if not own:
			_give_second(move, TRAIT.PIVOT)
		var home: Vector2 = _squad._world_positions[1]
		_enemies(_ring(home + Vector2(1.0, 0.0), 6) + _ring(home + Vector2(9.0, 0.0), 4))
		await _open()
		# Tutti già legati, anche i lontani.
		for i: int in _horde._count:
			_horde._link[i] = 1
		_horde._link_order = 1
		_horde._links_left = CONFIG.grace_seconds
		if move.seeks_burning > 0.0:
			await _set_fire(0)
		if move.seeks_prey:
			await _hunt(1)
		_squad._shoal._at.clear()
		if move.seeks_shoal:
			_squad._shoal._at[1] = home + Vector2(1.0, 0.0)
			await _frames(2)
		_plant(move, home)
		await _line_up([[FLARE, home + Vector2(1.0, 0.0)], [move, home + Vector2(1.0, 0.0)], [BALL, home + Vector2(1.0, 0.0)]])
		await _fire(3)
		_squad.set_gem(_slot(move), null)
		var full: float = _shots[1].landing + (CONFIG.settle_seconds if move.strikes_at_launch() else 0.0) + CONFIG.pull_seconds
		if full > CONFIG.landing_wait_max:
			capped.append(move.display_name)
		elif _shots[1].hit or not move.strikes_at_launch():
			hits += 1
			if _launches[2].moving > 0:
				late.append([move.display_name, _launches[2].moving])
		# Inseguimenti e rotolate che durano più della tirata rinnovano l'attesa, un decimo alla volta.
		while _waits.size() > 1 and _near(_waits[-1], 0.1) and move.effect in [TechniqueData.Effect.ROLL, TechniqueData.Effect.CHASE]:
			_waits.remove_at(_waits.size() - 1)
		if _waits.size() != 1 or not _near(_waits[0], minf(full, CONFIG.landing_wait_max)):
			late.append([move.display_name, "attesa", _waits.duplicate()])
	_check(hits > 40 and late.is_empty(), "Perno su ogni mossa: la prossima parte a tirata finita (%d mosse; oltre il massimo: %s)" % [hits, ", ".join(capped)], late)


# Quanti nemici sono ancora in viaggio quando parte ogni mossa.
func _on_launched(slot: int, technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2) -> void:
	super(slot, technique, origin, a, b)
	_launches[-1].moving = Array(_horde._knock.slice(0, _horde._count)).filter(func(knock: Vector2) -> bool: return knock != Vector2.ZERO).size()


func _give_second(move: TechniqueData, second: MoveCharacterData.Id) -> void:
	var gem: MoveGemData = _gem_file(GEM.DOUBLE).duplicate()
	gem.second = CONFIG.characters.filter(func(c: MoveCharacterData) -> bool: return c.id == second)[0]
	_squad.set_gem(_slot(move), gem)


# A coda vuota l'anteprima dice i fili che ci sono; con una coda quelli che ci
# saranno. Non più spesso di quanto dicono i dati.
func _check_threads_now() -> void:
	_give(0, [FLARE])
	_give(1, [SKYBOLT])
	_give(2, [BALL])
	_give(3, [SIROCCO])
	_enemies(_ring(_at(5.0), 5) + _ring(_at(-5.0), 3))
	_still()
	await _open()
	await _line_up([[FLARE, _at(5.0)]])
	_check(_answer.linked.size() == 5 and _answer.reach == PackedInt32Array([5]) and _horde._linked().is_empty(), "nel Focus i fili sono quelli che ci saranno, senza legare davvero", _answer)
	_check((_view.call("threads") as PackedVector2Array).size() == 5, "e sono quelli disegnati", _view.call("threads"))
	await _fire(1, 0.0)
	await _open()
	await _fresh()
	_check(_answer.reach.is_empty() and _answer.linked.size() == 5, "riaperto a coda vuota: i fili che ci sono davvero", _answer)
	await _line_up([[BALL, _at(-5.0)]])
	_check(_answer.broken == PackedByteArray([LinkRules.Chain.BREAKS]) and _answer.linked.size() == _answer.reach[0], "una mossa lontana dai legati spezza: restano i suoi", _answer)
	_squad.on_unqueue_requested()
	await _line_up([[BALL, _at(5.0)]])
	_check(_answer.broken == PackedByteArray([LinkRules.Chain.RUNS]) and _answer.reach == PackedInt32Array([5]), "una sui legati corre", _answer)
	_squad.on_unqueue_requested()
	# Valanga vale se non è la prima: davanti una mossa a vuoto, che non lega.
	await _line_up([[SKYBOLT, _at(0.0, -8.0)], [BALL, _at(5.0)]])
	_check(_answer.reach == PackedInt32Array([0, 5]) and is_equal_approx(_answer.scales[1], 1.0 + CONFIG.snowball_per_link * 5), "e Valanga, al secondo posto, conta i 5 fili che ci sono", _answer)
	var from: int = _asked
	var start: float = _view.get("_clock")
	await _until(func() -> bool: return _view.get("_clock") > start + 1.5)
	var per_second: float = (_asked - from) / (_view.get("_clock") - start)
	_check(per_second > 4.0 and per_second <= 1.0 / CONFIG.preview_seconds, "al massimo una domanda ogni 0,08 secondi", per_second)
	_empty()
	from = _asked
	await _frames(30)
	_check(_asked == from, "fuori dal Focus non si chiede niente")


# Tolta la prima mossa (il suo mostro va a terra) le altre si rifanno.
func _check_first_removed() -> void:
	_give(0, [FLARE])
	_give(1, [SIROCCO])
	_give(2, [BALL])
	_enemies(_ring(_at(4.0), 6))
	_still()
	await _open()
	await _line_up([[FLARE, _at(4.0)], [SIROCCO, _at(4.0)], [BALL, _at(4.0)]])
	var before: Dictionary = _answer
	var dim: Dictionary = _wheel.queue_marks(1)
	_squad.on_monster_knocked_out(0)
	await _fresh()
	var lit: Dictionary = _wheel.queue_marks(0)
	_check(before.scales.size() == 3 and before.scales[1] == 1.0 and _answer.scales.size() == 2 and is_equal_approx(_answer.scales[0], CONFIG.opener_scale), "tolta la prima, Apripista diventa prima e cresce", [before.scales, _answer.scales])
	_check(dim.characters == [["Apripista", false]] and lit.characters == [["Apripista", true]], "e il suo carattere si accende", [dim, lit])
	_check(before.broken[1] == LinkRules.Chain.RUNS and _answer.broken[0] == LinkRules.Chain.STARTS and lit.text.begins_with("prende "), "ora è lei a cominciare la catena", [_answer.broken, lit.text])
	_squad.on_monster_revived(0, true)
	_empty()


# --- I controlli: l'area che si mira -------------------------------------------------

# Sceglie la mossa come farebbe la lista e porta il mouse sul punto.
func _aim_at(move: TechniqueData, at: Vector2) -> void:
	var slot: int = _slot(move)
	_wheel._current = _squad._technique_owner[slot]
	_wheel._choose_row(Array(_wheel._monster_techniques[_wheel._current]).find(slot))
	await _frames(2)
	_point_at(at)
	await _fresh()
	await _frames(2)


func _point_at(at: Vector2) -> void:
	var camera: Camera3D = _game.get_viewport().get_camera_3d()
	_aim._mouse_position = camera.unproject_position(TerrainData.ground(_aim.terrain, at))


func _click() -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = &"focus_confirm"
	event.pressed = true
	_aim._unhandled_input(event)


# Cerchio, cono, linea e attorno al mostro: prima Apripista o Spalla, poi lei.
# L'area disegnata è quella del colpo; i punti confermati sono quelli di sempre.
func _check_aimed_size() -> void:
	var confirmed: Array = []
	_aim.technique_confirmed.connect(func(slot: int, a: Vector2, b: Vector2) -> void: confirmed.append([slot, a, b]))
	for move: TechniqueData in [COUP, FAN_FLAMES, RAILSHOT, SKYBOLT]:
		_give(0, [CAN_OPENER])
		_give(1, [move])
		_enemies(_ring(_at(3.0), 6))
		_still()
		await _open()
		await _line_up([[CAN_OPENER, _at(3.0)]])
		await _aim_at(move, _at(3.5, 1.0))
		var live: TechniqueData = _live(move)
		var drawn: Dictionary = _area.duplicate()
		confirmed.clear()
		_click()
		var length: float = (confirmed[0][1] as Vector2).distance_to(confirmed[0][2])
		_check(move.shape == TechniqueData.Shape.CIRCLE and length == 0.0 or _near(length, live.attack_range, 0.01), "%s: alla conferma i punti non sono allargati" % move.display_name, length)
		await _fire(2)
		var hit: Dictionary = _first_hit(live)
		var plain: float = {TechniqueData.Shape.CIRCLE: live.radius, TechniqueData.Shape.CONE: live.angle_degrees}.get(move.shape, live.width)
		_check(drawn.size > plain * 1.2 and _near(drawn.size, hit.size, 0.01) and drawn.a.distance_to(hit.a) < 0.05 and drawn.b.distance_to(_launches[1].b) < 0.05, "%s dopo Spalla: disegnata grande come il colpo" % move.display_name, [plain, drawn, hit.size, _launches[1].b])
	# Attorno al mostro: niente area da mirare, ma i cerchi hanno la misura vera.
	_give(1, [TREMOR])
	await _open()
	await _line_up([[CAN_OPENER, _at(3.0)]])
	await _aim_at(TREMOR, _at(3.0))
	_check(_near(_aim.drawn_move(_slot(TREMOR)).radius, _live(TREMOR).radius * CONFIG.helper_scale, 0.01), "Tremor, attorno al mostro: anelli grandi quanto il colpo", _aim.drawn_move(_slot(TREMOR)).radius)
	_wheel._cancel_choice()
	# Tolta Spalla dalla coda la misura torna quella di sempre.
	_squad.on_unqueue_requested()
	await _aim_at(TREMOR, _at(3.0))
	_check(_near(_aim.drawn_move(_slot(TREMOR)).radius, _live(TREMOR).radius), "senza Spalla prima, la misura di sempre")
	_wheel._cancel_choice()
	_empty()


# --- I controlli: le scritte ----------------------------------------------------------

# Caratteri accesi o spenti come dicono le regole, in tutte le code possibili.
func _check_marks() -> void:
	var moves: Array[TechniqueData] = [SIROCCO, CAN_OPENER, BALL, COUP]
	for monster: int in 4:
		_give(monster, [moves[monster]])
	_enemies(_ring(_at(4.0), 6))
	_still()
	var wrong: Array = []
	var cases: Array = [[], [GEM.FOURTH, GEM.MIRROR, GEM.STUBBORN, GEM.MIRROR], [GEM.DOUBLE, GEM.FOURTH, GEM.DOUBLE, GEM.STUBBORN]]
	for gems: Array in cases:
		for k: int in 4:
			var gem: MoveGemData = _gem_file(gems[k]) if not gems.is_empty() else null
			if gem != null and gem.id == GEM.DOUBLE:
				gem = gem.duplicate()
				gem.second = CONFIG.characters[(k + 3) % CONFIG.characters.size()]
			_squad.set_gem(_slot(moves[k]), gem)
		for turn: int in 4:
			var order: Array[TechniqueData] = []
			for k: int in (3 if gems.is_empty() else 4):
				order.append(moves[(k + turn) % 4])
			await _open()
			await _line_up(order.map(func(move: TechniqueData) -> Array: return [move, _at(4.0)]))
			var list: Array[MoveGemData] = []
			for move: TechniqueData in order:
				list.append(_squad._gem_of(_slot(move)))
			for place: int in order.size():
				var on: Array = _wheel.queue_marks(place).characters.filter(func(mark: Array) -> bool: return mark[1]).map(func(mark: Array) -> String: return mark[0])
				var active: Array = LinkRules.active_at(order, list, place).map(func(id: MoveCharacterData.Id) -> String: return CONFIG.characters.filter(func(c: MoveCharacterData) -> bool: return c.id == id)[0].display_name)
				if on != active or _wheel.queue_marks(place).characters.is_empty():
					wrong.append([order[place].display_name, place, on, active])
			_empty()
	_check(wrong.is_empty(), "caratteri accesi e spenti secondo le regole", wrong)
	# Le frasi: comincia, corre, spezza, e niente per chi non colpisce.
	for move: TechniqueData in moves:
		_squad.set_gem(_slot(move), null)
	_give(3, [SECOND_WIND])
	_enemies(_ring(_at(4.0), 6) + _ring(_at(-4.0), 2))
	_still()
	await _open()
	await _line_up([[CAN_OPENER, _at(4.0)], [BALL, _at(4.0)], [SECOND_WIND, _at(0.0)]])
	var texts: Array = [0, 1, 2].map(func(place: int) -> String: return _wheel.queue_marks(place).text)
	_check(texts[0] == "prende 1" and texts[1] == "arriva a 6" and texts[2] == "", "chi comincia prende, chi corre arriva, chi non colpisce tace", texts)
	_empty()
	await _open()
	await _line_up([[BALL, _at(4.0)], [CAN_OPENER, _at(-4.0)]])
	var broken: Dictionary = _wheel.queue_marks(1)
	_check(broken.text == "si spezza" and broken.broken, "lontano dai legati: si spezza", broken)
	# La mossa che si mira sta nel posto dopo la coda.
	_give(3, [SIROCCO])
	await _aim_at(SIROCCO, _at(4.0))
	_check(_wheel.queue_marks(2).characters == [["Apripista", false]] and _wheel.queue_marks(2).text != "", "la mossa che si mira è scritta nel suo posto", _wheel.queue_marks(2))
	_wheel._cancel_choice()
	_empty()


# Le scritte stanno nei riquadri e non si toccano, coi nomi più lunghi, quattro
# mosse, due caratteri e la gemma.
func _check_fits() -> void:
	var longest: Array[TechniqueData] = []
	for move: TechniqueData in _catalog():
		if move.strikes_at_launch():
			longest.append(move)
	longest.sort_custom(func(x: TechniqueData, y: TechniqueData) -> bool: return x.display_name.length() > y.display_name.length())
	longest = longest.slice(0, 4)
	for monster: int in 4:
		_give(monster, [longest[monster]])
		var gem: MoveGemData = _gem_file(GEM.DOUBLE).duplicate()
		gem.second = CONFIG.characters.filter(func(c: MoveCharacterData) -> bool: return c.id == TRAIT.BLASTER)[0]
		_squad.set_gem(_slot(longest[monster]), gem if monster > 0 else _gem_file(GEM.FOURTH))
	_enemies(_ring(_at(4.0), 6))
	_still()
	await _open()
	await _line_up(longest.map(func(move: TechniqueData) -> Array: return [move, _at(4.0)]))
	var wrong: Array = []
	for place: int in 4:
		wrong.append_array(_out_of(_wheel.queue_piece().rect(place), _wheel.queue_piece().texts(place), "coda %d" % (place + 1)))
	_check(_squad._queue_slots.size() == 4 and _wheel.queue_places() == 4 and wrong.is_empty(), "coda di quattro: ogni scritta nel suo riquadro", wrong)
	_check(_wheel.queue_piece().rect(3).end.y <= AimCard.TOP - 22.0, "e la quarta riga sta sopra il riquadro della mira", _wheel.queue_piece().rect(3))
	wrong.clear()
	var pieces: Array[Array] = []
	for monster: int in 4:
		_wheel._current = monster
		var row: int = Array(_wheel._monster_techniques[monster]).find(_slot(longest[monster]))
		_wheel._cursor = row
		_wheel._tell()
		pieces = _wheel.moves_piece().texts(row)
		wrong.append_array(_out_of(_wheel.moves_piece().row_rect(row), pieces, longest[monster].display_name))
	_check(wrong.is_empty() and _wheel.moves_piece()._rows[_wheel._cursor].has_gem and " ".join(_wheel.footer_lines().map(func(line: Array) -> String: return line[0])).contains("Doppia natura"), "lista: il nome e la gemma nella riga, che gemma è sotto", [wrong, _wheel.footer_lines()])
	# La presentazione con quattro mosse.
	_time._set_focus_active(false)
	await _frames(1)
	var rects: Array[Rect2] = _cut_in.card_rects()
	var apart: bool = rects.size() == 4 and rects[0].position.x > 0.0 and rects[3].end.x < _cut_in._canvas.size.x
	for k: int in range(1, rects.size()):
		apart = apart and rects[k].position.x >= rects[k - 1].end.x
	# La scheda più in alto non tocca il totale della raffica.
	apart = apart and rects[-1].position.y >= FocusCutIn.HEAD_END
	_check(apart, "presentazione con quattro mosse: schede staccate e dentro lo schermo", rects)
	if _time._cut_in_left > 0.0:
		_time._end_cut_in()
	await _until(func() -> bool: return _launches.size() >= 4)


# I pezzi [scritta, grandezza, sinistra, base] fuori dal riquadro, o uno sull'altro.
func _out_of(rect: Rect2, pieces: Array, what: String) -> Array:
	var wrong: Array = []
	var boxes: Array[Rect2] = []
	for piece: Array in pieces:
		var box: Rect2 = Rect2(piece[2], piece[3] - piece[1] * 0.62, Enamel.wide(piece[0], piece[1]), piece[1] * 0.66)
		if box.position.x < rect.position.x or box.end.x > rect.end.x or box.position.y < rect.position.y or box.end.y > rect.end.y:
			wrong.append("%s: \"%s\" esce" % [what, piece[0]])
		for other: Rect2 in boxes:
			if box.intersects(other):
				wrong.append("%s: \"%s\" ne tocca un'altra" % [what, piece[0]])
		boxes.append(box)
	return wrong


# Quanti nemici prende una mossa è lo stesso numero dappertutto: riquadro della
# mira, coda, scheda della presentazione e totale.
func _check_same_number() -> void:
	_give(0, [FLARE])
	_give(1, [SKYBOLT])
	_give(2, [HONEYPOT])
	_enemies(PackedVector2Array([_at(3.0), _at(3.2, 0.4), _at(5.6), _at(5.7, 0.4)]))
	_still()
	await _open()
	await _line_up([[FLARE, _at(4.3)]])
	await _aim_at(SKYBOLT, _at(1.8))
	await _game_view(1.0)  # la camera gira verso chi mira
	_point_at(_at(1.8))
	await _fresh()
	await _frames(2)
	var lines: Array = _aim.card_lines().map(func(line: Array) -> String: return line[0])
	_check(_wheel.queue_marks(1).text == "arriva a 4" and lines.has("4 colpiti") and lines.has("2 nell'area"), "riquadro della mira e coda dicono lo stesso numero; quelli nell'area sono scritti a parte", [lines, _wheel.queue_marks(1).text])
	_click()
	await _aim_at(HONEYPOT, _at(4.3))
	await _game_view(1.0)
	_point_at(_at(4.3))
	await _fresh()
	_click()
	await _fresh()
	_time._set_focus_active(false)
	await _frames(1)
	var hits: Array = [0, 1, 2].map(func(k: int) -> int: return _cut_in.shown_numbers(k).hits)
	_check(hits[0] == 4 and hits[1] == 4 and _cut_in.shown_marks(1).text == "arriva a 4" and _cut_in.shown_total().ends_with(" %d COLPITI" % (hits[0] + hits[1] + maxi(hits[2], 0))), "schede e totale della presentazione anche", [hits, _cut_in.shown_total()])
	if _time._cut_in_left > 0.0:
		_time._end_cut_in()
	await _until(func() -> bool: return _launches.size() >= 3)


# Chi legge l'anteprima non deve dipendere dall'ordine dei collegamenti nella
# scena: qui LinkView riceve la previsione della squadra prima di tutti.
func _check_order() -> void:
	for listener: Node in [_aim, _wheel, _cut_in]:
		var heard: Callable = Callable(listener, "on_link_forecast_changed")
		_squad.link_forecast_changed.disconnect(heard)
		_squad.link_forecast_changed.connect(heard)
	_give(0, [CAN_OPENER])
	_give(1, [BALL])
	_enemies(_ring(_at(4.0), 6))
	_still()
	await _open()
	await _line_up([[CAN_OPENER, _at(4.0)], [BALL, _at(4.0)]])
	var texts: Array = [0, 1].map(func(place: int) -> String: return _wheel.queue_marks(place).text)
	_check(texts == ["prende 1", "arriva a 6"] and _aim.drawn_move(_slot(BALL)).radius > _live(BALL).radius * 1.2, "l'ordine dei collegamenti non conta", [texts, _aim.drawn_move(_slot(BALL)).radius])
	_empty()


# La presentazione: caratteri, a quanti arriva, e il danno col prezzo di Testarda.
func _check_presentation() -> void:
	_give(0, [CAN_OPENER])
	_give(1, [SKYBOLT])
	_give(2, [BALL])
	_gem(SKYBOLT, GEM.STUBBORN)
	_enemies(_ring(_at(4.0), 6))
	_still()
	await _open()
	await _line_up([[CAN_OPENER, _at(4.0)], [SKYBOLT, _at(4.0)], [BALL, _at(4.0)]])
	_time._set_focus_active(false)
	await _frames(1)
	var gem: MoveGemData = _gem_file(GEM.STUBBORN)
	_check(_cut_in._active and _near(_cut_in.shown_numbers(1).damage, _live(SKYBOLT).damage * gem.damage_multiplier) and _near(_cut_in.shown_numbers(0).damage, _live(CAN_OPENER).damage), "presentazione: il danno col prezzo di Testarda", [_cut_in.shown_numbers(1), _live(SKYBOLT).damage])
	_check(_cut_in.shown_marks(0).characters == [["Spalla", true]] and _cut_in.shown_marks(1).text == "arriva a 6" and _cut_in.shown_marks(1).characters == [["Detonatore", true]], "presentazione: carattere e a quanti arriva", [_cut_in.shown_marks(0), _cut_in.shown_marks(1)])
	if _time._cut_in_left > 0.0:
		_time._end_cut_in()
	await _until(func() -> bool: return _launches.size() >= 3)
	await _game_seconds(0.4)
	_squad.set_gem(_slot(SKYBOLT), null)


# --- I controlli: la raffica -----------------------------------------------------------

# I fili veri, il lampo, "N legati", i due suoni e gli scoppi.
func _check_burst_view() -> void:
	_give(0, [FLARE])
	_give(1, [SKYBOLT])
	_give(2, [BALL])
	_enemies(_ring(_at(4.0), 6) + _ring(_at(-4.0), 2))
	_still()
	var run: SoundData = _sounds.config.get("link_run")
	var snap: SoundData = _sounds.config.get("link_snap")
	_check(run != null and snap != null and run.stream != null and snap.stream != null, "i due suoni ci sono")
	await _open()
	await _line_up([[FLARE, _at(4.0)], [BALL, _at(4.0)]])
	_played.clear()
	_view.call("clear")
	await _fire(1, 0.0)
	await _until(func() -> bool: return _launches.size() >= 2)
	await _frames(3)
	_check((_view.call("threads") as PackedVector2Array).size() == 6, "nella raffica i fili veri", (_view.call("threads") as PackedVector2Array).size())
	_check(_view.call("pop_text") == "6 legati" and _view.call("flash_age") >= 0.0, "il colpo corre lungo i fili: \"6 legati\" e il lampo", [_view.call("pop_text"), _view.call("flash_age")])
	_check(_played.count(run) == 1 and not _played.has(snap), "col suo suono, una volta", _played.count(run))
	await _until(func() -> bool: return _view.call("pop_text") == "" and _horde._linked().is_empty(), 5.0)
	_check(_view.call("pop_text") == "" and (_view.call("threads") as PackedVector2Array).is_empty() and not _view.call("is_drawing"), "poi scritta e fili spariscono, e non si disegna più")
	# La catena che si spezza.
	await _open()
	await _line_up([[FLARE, _at(4.0)], [BALL, _at(-4.0)]])
	_played.clear()
	await _fire(2)
	_check(_played.count(snap) == 1 and not _played.has(run) and _view.call("pop_text") == "catena spezzata", "catena spezzata: scritta e suono suoi", [_played.count(snap), _view.call("pop_text")])
	# Detonatore: gli scoppi.
	await _open()
	await _line_up([[FLARE, _at(4.0)], [SKYBOLT, _at(4.0)]])
	await _fire(2, 0.0)
	await _until(func() -> bool: return _view.call("blast_count") > 0, 2.0)
	_check(_view.call("blast_count") == 6, "Detonatore: uno scoppio per legato", _view.call("blast_count"))
	await _game_seconds(1.0)


# Chiusura: gli attacchi base corrono spesso; né scritte né una pioggia di suoni.
func _check_closer() -> void:
	_give(0, [LAVA_FLOW])
	_enemies(_ring(_at(4.0), 6))
	_still()
	await _open()
	await _line_up([[LAVA_FLOW, _at(4.0)]])
	await _fire(1)
	_view.call("clear")
	_played.clear()
	var before: float = _view.get("_clock")
	for n: int in 60:
		_horde.links_hit.emit(6, _at(4.0))
		await _frames(1)
	var seconds: float = float(_view.get("_clock")) - before
	var most: int = ceili(seconds / _sounds.config.get("link_run").min_interval) + 1
	_check(_view.call("pop_text") == "", "dopo Chiusura gli attacchi base non scrivono niente")
	_check(_played.count(_sounds.config.get("link_run")) <= most and _sounds.config.get("link_run").min_interval >= 0.2, "e il suono è rado", [_played.count(_sounds.config.get("link_run")), most])
	await _game_seconds(0.5)


# Senza colpi legati: come prima, muto e invisibile.
func _check_off() -> void:
	_squad.set_gem(_slot(LAVA_FLOW), null)
	turn_on(_game, null)
	_horde._end_threads()
	_give(0, [CAN_OPENER])
	_give(1, [SKYBOLT])
	_give(2, [BALL])
	_enemies(_ring(_at(4.0), 6))
	_still()
	await _open()
	_asked = 0
	_answer = {}
	_played.clear()
	await _until(func() -> bool: return false, 0.4)
	for aim: Array in [[CAN_OPENER, _at(4.0)], [SKYBOLT, _at(4.0)]]:
		_squad.on_technique_confirmed(_slot(aim[0]), aim[1], aim[1])
	await _until(func() -> bool: return false, 0.4)
	_check(_asked == 0 and _answer.is_empty() and not _view.call("is_drawing"), "spenti: nessuna domanda e niente da disegnare")
	_check(_wheel.queue_marks(0).is_empty() and _wheel.queue_places() == 3 and _wheel.queue_piece()._places[0].characters.is_empty() and _wheel.moves_piece()._rows.all(func(row: FocusMoves.Row) -> bool: return row.note == "" and not row.has_gem), "spenti: lista e coda senza caratteri né gemme", _wheel.queue_marks(0))
	await _until(func() -> bool: return false, 0.2)
	await _aim_plain()
	_time._set_focus_active(false)
	await _frames(1)
	_check(_cut_in.shown_marks(0).is_empty(), "spenti: la presentazione è quella di prima")
	if _time._cut_in_left > 0.0:
		_time._end_cut_in()
	await _until(func() -> bool: return _launches.size() >= 2)
	await _game_seconds(0.3)
	_check(not _played.has(_sounds.config.get("link_run")) and not _played.has(_sounds.config.get("link_snap")) and _view.call("pop_text") == "", "spenti: niente suoni e niente scritte")


func _aim_plain() -> void:
	var slot: int = _slot(BALL)
	_wheel._current = 2
	_wheel._choose_row(Array(_wheel._monster_techniques[2]).find(slot))
	await _frames(2)
	_point_at(_at(4.0))
	await _frames(3)
	_check(_near(_area.size, _live(BALL).radius) and _aim.drawn_move(slot) == _live(BALL), "spenti: l'area della mira è quella di prima", _area)
	_wheel._cancel_choice()


# --- Il costo -----------------------------------------------------------------------------

# --bench: un fotogramma dell'orda con 300 nemici che camminano e hits attacchi
# base, coi colpi legati spenti, accesi senza fili e con 20 legati. Ogni giro
# ripete la stessa scena: di ogni fotogramma si tiene il tempo migliore, così il
# computer che rallenta per conto suo non conta.
func _bench_frames(hits: int) -> void:
	_horde.set_process(false)
	var best: Array[PackedFloat32Array] = []
	for mode: int in 3:
		best.append(PackedFloat32Array())
		best[mode].resize(400)
		best[mode].fill(INF)
	for turn: int in 30:
		for step: int in 3:
			# L'ordine gira: nessuno dei tre corre sempre per primo.
			var mode: int = (turn + step) % 3
			_horde.links_config = null if mode == 0 else CONFIG
			_empty()
			_rng.seed = SEED
			seed(SEED)
			_scatter(300, 14.0)
			_horde._pin_left.fill(0.0)
			_horde._speed.fill(2.0)
			if mode == 2:
				for i: int in CONFIG.max_links:
					_horde._link[i * 15] = 1
				_horde._link_order = 1
				_horde._links_left = 1000.0
			for frame: int in 400:
				var at: Vector2 = Vector2.from_angle(frame * 0.7) * 5.0
				var from: int = Time.get_ticks_usec()
				_horde._process(1.0 / 60.0)
				for n: int in hits:
					var hit: AttackInfo = AttackInfo.new(0.1, null, false)
					hit.source = 0
					_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, at, at, 1.5, hit)
				best[mode][frame] = minf(best[mode][frame], (Time.get_ticks_usec() - from) * 0.001)
			if (mode == 2) != (_horde._linked().size() == CONFIG.max_links):
				push_error("Prova di velocità: legati %d" % _horde._linked().size())
	var usual: float = 0.0
	for mode: int in 3:
		best[mode].sort()
		if mode == 0:
			usual = best[0][200]
		print("orda, 300 nemici, %d colpi per fotogramma, %s: mediana %.3f ms (%+.1f%%), picco (1 su 100) %.3f" % [hits, ["spenti", "accesi", "20 legati"][mode], best[mode][200], (best[mode][200] / usual - 1.0) * 100.0, best[mode][396]])
	_empty()
	_horde.links_config = CONFIG
	_horde.set_process(true)


# --bench: una domanda intera (squadra, orda e chi legge) con 300 nemici sparsi.
func _bench() -> void:
	_bench_frames(0)
	_bench_frames(2)
	for moves: Array in [[FROND_FAN], [FLARE], [FROND_FAN, BALL, SKYBOLT], [FROND_FAN, BALL, SKYBOLT, SIROCCO]]:
		_scatter(300, 14.0)
		for k: int in moves.size():
			_give(k, [moves[k]])
		if moves.size() == 4:
			_gem(moves[0], GEM.FOURTH)
		await _open()
		await _line_up(moves.map(func(move: TechniqueData) -> Array: return [move, _at(5.0)]))
		var times: Array[float] = []
		for n: int in 200:
			var from: int = Time.get_ticks_usec()
			_view.call("_ask")
			times.append((Time.get_ticks_usec() - from) * 0.001)
			if n % 20 == 0:
				await _frames(1)
		times.sort()
		print("%s: media %.2f ms, mediana %.2f, massimo %.2f, reach %s" % [", ".join(moves.map(func(move: TechniqueData) -> String: return move.display_name)), times.reduce(func(sum: float, time: float) -> float: return sum + time, 0.0) / times.size(), times[100], times[-1], _answer.reach])
		_empty()
	get_tree().quit()


# --- Le schermate -----------------------------------------------------------------------

# --shots=<cartella>, con --team=4, 3 o 2 mostri. Nella cartella il numero dice
# la squadra; con quattro mostri anche la collina e la camera girata.
func _shoot() -> void:
	var team: int = 4
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--team="):
			team = int(arg.trim_prefix("--team="))
	var keys: Array[Key] = FOUR_KEYS
	if team == 3:
		keys = [KEY_Z, KEY_1, KEY_2, KEY_3, KEY_ENTER, KEY_ENTER, KEY_ENTER]
	elif team == 2:
		keys = [KEY_C, KEY_1, KEY_2, KEY_ENTER, KEY_ENTER, KEY_ENTER]
	await _prepare(keys)
	_meet()
	_rng.seed = SEED
	for k: int in 2:
		await _key(KEY_F8)
	_no_evolution()
	_time.config.focus_max = 1000.0
	var longest: Array[TechniqueData] = [FAN_FLAMES, BALL, SKYBOLT, SIROCCO]
	for k: int in 4:
		if k < team:
			var own: Array[TechniqueData] = [longest[k]]
			if team == 2 and k == 0:
				own.append(longest[2])
			_give(k, own)
	if team == 4:
		_gem(FAN_FLAMES, GEM.FOURTH)
	_gem(BALL, GEM.STUBBORN)
	var moves: Array[TechniqueData] = longest.slice(0, maxi(team, 3))
	await _scene("%d" % team, moves, _at(0.0))
	if team == 4:
		# Sulla collina, con la camera girata.
		var hill: Vector4 = _aim.terrain.hills[0]
		_tamer.global_position = TerrainData.ground(_aim.terrain, Vector2(hill.x + 5.0, hill.y + 3.0))
		await _game_seconds(3.0)
		(_game.get_node("CameraRig") as CameraRig).on_looked(Vector2(520.0, 0.0))
		await _game_seconds(1.0)
		await _scene("4_collina", moves, _at(0.0))
	get_tree().quit(1 if _missed > 0 else 0)


# Un giro: Focus con una mossa, con tutte meno una e l'ultima mirata, con tutte,
# la presentazione, la raffica col lampo e la scritta, la catena spezzata.
func _scene(title: String, moves: Array[TechniqueData], around: Vector2) -> void:
	_crowd(around)
	var center: Vector2 = around + Vector2(4.0, -1.0)
	await _open()
	await _game_view(1.2)
	await _line_up([[moves[0], center]])
	await _game_view(0.8)
	await _photo(title + "_coda_1")
	for k: int in range(1, moves.size() - 1):
		await _line_up([[moves[k], center]])
	await _game_view(0.8)
	await _photo(title + "_coda_%d" % (moves.size() - 1))
	await _aim_at(moves[-1], center)
	await _game_view(1.4)
	_point_at(center)
	await _game_view(0.6)
	await _photo(title + "_mira")
	_click()
	await _game_view(1.0)
	await _photo(title + "_coda_%d" % moves.size())
	_time._set_focus_active(false)
	await _game_view(0.95)
	await _photo(title + "_presentazione")
	await _photo_when(title + "_raffica", func() -> bool: return _view.call("flash_age") >= 0.05)
	# Gli scoppi li fa l'ultima mossa, se è un Detonatore; se no il finale e basta.
	if moves[-1].character.id == TRAIT.BLASTER:
		await _photo_when(title + "_scoppi", func() -> bool: return _view.call("blast_count") > 0, 0.12)
	await _game_seconds(1.5)
	# Lontano dai legati: la catena si spezza.
	_crowd(around)
	await _open()
	await _line_up([[moves[2], center]])
	await _aim_at(moves[1], around + Vector2(-4.5, 1.5))
	await _game_view(1.4)
	_point_at(around + Vector2(-4.5, 1.5))
	await _game_view(0.6)
	await _photo(title + "_spezzata_mira")
	_click()
	_time._set_focus_active(false)
	await _photo_when(title + "_spezzata", func() -> bool: return _view.call("pop_text") == "catena spezzata", 0.25)
	await _game_seconds(1.5)


# Un gruppo a destra, uno a sinistra e qualcuno sparso.
func _crowd(around: Vector2) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	for k: int in 26:
		var center: Vector2 = around + (Vector2(4.0, -1.0) if k < 14 else Vector2(-4.5, 1.5))
		points.append(center + Vector2.from_angle(_rng.randf() * TAU) * (3.0 if k < 14 else 2.0) * sqrt(_rng.randf()))
	_enemies(points)
	_still()


func _game_view(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


# La schermata di un momento preciso, dopo secondi veri da quando comincia. Con lo
# schermo finto la raffica è lentissima, quindi si aspetta tanto; se il momento non
# arriva lo si dice e la schermata non si fa.
func _photo_when(title: String, ready: Callable, after: float = 0.0) -> void:
	var from: int = Time.get_ticks_msec()
	if not await _until(ready, SHOT_LIMIT):
		_missed += 1
		printerr("[NO] schermata %s: il momento non è arrivato in %d secondi" % [title, SHOT_LIMIT])
		return
	print("  (dopo %.1f s)" % ((Time.get_ticks_msec() - from) * 0.001))
	await _game_view(after)
	await _photo(title)


func _photo(title: String) -> void:
	await RenderingServer.frame_post_draw
	var folder: String = _shots_folder()
	DirAccess.make_dir_recursive_absolute(folder)
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [folder, title])
	print("schermata ", title)
