extends CanvasLayer
## Scena di prova del passo 26f: gli stadi 2 e 3 della linea del lemure catta
## (Voltino → Ampero → Lampuro). Squadra: il lemure, il furetto e la talpa
## (servono "gli altri mostri" di Scintilla a tutti, Carica condivisa e Occhio
## della tempesta).
## Porta il lemure allo stadio 2 con l'impresa vera (la batteria piena 10
## volte) col sistema Evoluzione vero; controlla nome, tecniche e movimento;
## lancia Scintilla a tutti e prova Carica condivisa e Pelo statico. Poi lo
## porta allo stadio 3 (primo All-Out dopo il livello 10), controlla che si
## sieda accanto al domatore e lo raggiunga a balzi, lancia il Temporale (con e
## senza nemici, col domatore fermo e che cammina) e prova Occhio della
## tempesta e Scarico continuo, senza e con. Alla fine le 2 carte nuove.
## Ogni controllo nel pannello Output: "[ok]" oppure "[NO]". Alla fine:
## "Lemure stadi 2-3: tutto come previsto" oppure l'elenco di cosa non va.
## Con -- --quit-at-end si chiude da sola.
## Dal passo M4 (quattro posti) la prova gli dà a inizio run Quick Charge e
## Thunderhead (set_start_moves). Dal passo M11 ci sono le sue firme: parte
## con Blow a Fuse, allo stadio 2 non arriva niente, allo stadio 3 arriva
## Stormcatcher; Occhio della tempesta è legata alla batteria piena (non più
## a Thunderhead). Le firme e la batteria si provano a fondo in
## test_lemure_battery.
##
## Per avere situazioni sicure (non lasciate al caso) la prova:
## - usa nemici di prova robusti (300 HP), che i colpi non uccidono;
## - ferma i nemici con uno stordimento senza autore quando conta dove sono
##   (Pelo statico, Temporale, Scarico continuo);
## - toglie tutti i nemici quando servono "nessun nemico" (Temporale a vuoto,
##   Scarico continuo che parte lo stesso);
## - porta la batteria a un passo dal pieno, così si riempie alla prossima
##   scintilla vera (impresa, Carica condivisa);
## - per non aspettare le ricariche le azzera lei (le tecniche le lancia
##   comunque la squadra, dalla coda);
## - muove il domatore coi tasti veri (move_right, move_left).
##
## -- --pose=1 (Scintilla a tutti), --pose=2 (Temporale), --pose=3 (Lampuro
## seduto: il domatore cammina avanti e indietro) o --pose=4 (Scarico
## continuo): niente prove, solo quella cosa ripetuta, per guardarla.

## Tolleranza relativa sui numeri; tolleranza sui tempi (secondi di gioco).
const NUMBER_TOLERANCE: float = 0.01
const TIME_TOLERANCE: float = 0.15
## Per quanti secondi di gioco aspettare al massimo una ricarica o un evento.
const WAIT_LIMIT: float = 30.0
## I mostri della squadra.
const LEMURE: int = 0
## Le mosse che la prova usa (i file).
const QUICK_CHARGE: TechniqueData = preload("res://data/moves/lightning/quick_charge.tres")
const THUNDERHEAD: TechniqueData = preload("res://data/moves/lightning/thunderhead.tres")
const BLOW_A_FUSE: TechniqueData = preload("res://data/moves/signatures/blow_a_fuse.tres")
const STORMCATCHER: TechniqueData = preload("res://data/moves/signatures/stormcatcher.tres")
const BLAZE_TRAIL: TechniqueData = preload("res://data/moves/fire/blaze_trail.tres")
const FAULT_LINE: TechniqueData = preload("res://data/moves/signatures/fault_line.tres")
const FURETTO: int = 1
const TALPA: int = 2
## Il raggio dei nemici di prova (nei dati della scena).
const ENEMY_RADIUS: float = 0.4
## Lo stordimento senza autore che ferma i nemici.
const FREEZE_SECONDS: float = 7.0
## Quanti nemici almeno nel cerchio del Temporale prima di lanciarlo, e
## attorno al lemure per Pelo statico.
const STORM_MIN_IN_AREA: int = 12
const FUR_MIN_NEAR: int = 6
## Un punto "è lì" se dista meno di tanto (unità).
const SAME_POINT: float = 0.1
## Thunderhead cade attorno al lemure: il combattimento sa dov'è dal segnale
## della squadra, che può essere di un frame prima (mentre salta) (unità).
const LEMURE_SAME_SPOT: float = 0.6
## Gli HP del domatore durante le prove.
const TAMER_HP: int = 100000
## Un colpo che uccide di sicuro (nessun autore).
const KILL_DAMAGE: float = 10000000.0
## Quanto cammina il domatore per far balzare il lemure (secondi di gioco).
const WALK_SECONDS: float = 3.0

static var _quit_at_end: bool = false
static var _pose: int = 0

## Lemure, furetto, talpa.
@export var squad_members: Array[MonsterData] = []
@export var squad: Squad
@export var horde: Horde
@export var combat: CombatSystem
@export var tamer: Tamer
@export var evolution: EvolutionSystem
@export var effects: AttackEffects
## Ogni quanti secondi arrivano altri nemici di prova, e quanti; solo se in
## tutto sono meno di max_enemies.
@export var spawn_every: float = 2.0
@export var spawn_amount: int = 30
@export var max_enemies: int = 150

var _failures: PackedStringArray = PackedStringArray()
var _checks: int = 0
var _data: MonsterData
var _techniques: Array[TechniqueData] = []  # quelle in campo, dalla squadra
var _owner_slots: PackedInt32Array = PackedInt32Array()
var _cooldowns: PackedFloat32Array = PackedFloat32Array()
var _names: PackedStringArray = PackedStringArray()
var _passives: Array[PassiveData] = []
var _tamer_pos: Vector2 = Vector2.ZERO
var _enemy_count: int = 0
var _time: float = 0.0
var _spawn_left: float = 0.0
var _spawning: bool = true
var _label: Label
var _current: String = ""
var _offered: bool = false
var _offered_how: String = ""

# Quello che si registra mentre si prova.
var _launches: Dictionary = {}  # slot -> [tempo, origine, a, b, frame]
var _area_hits: Array = []  # dal combattimento: [tempo, forma, a, misura, colpo, frame]
var _base_areas: Array = []  # dalla squadra: [tempo, forma, a, misura, colpo, frame, dov'era il lemure]
var _shots: Array = []  # colpi che volano del lemure: [tempo, frame]
var _boost_events: Array = []  # [tempo, frame, mostro, statistica, moltiplicatore]
var _bolts: Array = []  # [tempo, frame, punto, su un nemico, centro, raggio, domatore, lemure]
var _fills: Array = []  # batteria piena del lemure: [tempo, frame]
var _steps: Array = []  # polvere dei passi: [tempo, frame, punto]
var _reported: Array = []  # [frame, punto, danno] dall'orda
# Lampuro seduto: un campione per frame mentre si registra. [tempo, frame,
# dov'è il lemure, domatore, balza, quanto è sollevato, fase del saltello,
# dove atterrerà].
var _sit_samples: Array = []
var _sit_recording: bool = false


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--quit-at-end":
			_quit_at_end = true
		elif arg.begins_with("--pose="):
			_pose = arg.trim_prefix("--pose=").to_int()
	_data = squad_members[LEMURE]
	_label = Label.new()
	_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_label.offset_right = -16.0
	_label.offset_top = 16.0
	_label.add_theme_font_size_override(&"font_size", 22)
	_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_label.add_theme_constant_override(&"outline_size", 6)
	add_child(_label)
	squad.techniques_ready.connect(_on_techniques)
	squad.techniques_changed.connect(_on_techniques)
	squad.technique_cooldowns_changed.connect(func(remaining: PackedFloat32Array) -> void: _cooldowns = remaining.duplicate())
	squad.monster_names_changed.connect(func(names: PackedStringArray) -> void: _names = names)
	squad.passives_changed.connect(func(passives: Array[PassiveData]) -> void: _passives = passives.duplicate())
	squad.technique_launched.connect(func(slot: int, _technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2) -> void:
		_launches[slot] = [_time, origin, a, b, Engine.get_process_frames()])
	squad.base_attack_fired.connect(func(_origin: Vector2, _direction: Vector2, attack: AttackInfo, _homing: bool, _range: float, _bounces: int, _bounce_range: float) -> void:
		if attack.source == LEMURE and attack.technique == null:
			_shots.append([_time, Engine.get_process_frames()]))
	squad.base_area_attack_fired.connect(func(shape: TechniqueData.Shape, a: Vector2, _b: Vector2, size: float, attack: AttackInfo) -> void:
		_base_areas.append([_time, shape, a, size, attack, Engine.get_process_frames(), squad._world_positions[LEMURE]]))
	squad.boost_changed.connect(func(monster: int, stat: MonsterData.Stat, multiplier: float) -> void:
		_boost_events.append([_time, Engine.get_process_frames(), monster, stat, multiplier]))
	squad.battery_filled.connect(func(monster: int) -> void:
		if monster == LEMURE:
			_fills.append([_time, Engine.get_process_frames()]))
	squad.monster_stepped.connect(func(point: Vector2) -> void: _steps.append([_time, Engine.get_process_frames(), point]))
	combat.area_damage_requested.connect(func(shape: TechniqueData.Shape, a: Vector2, _b: Vector2, size: float, attack: AttackInfo) -> void:
		_area_hits.append([_time, shape, a, size, attack, Engine.get_process_frames()]))
	combat.bolt_fell.connect(func(point: Vector2, on_enemy: bool, center: Vector2, radius: float) -> void:
		_bolts.append([_time, Engine.get_process_frames(), point, on_enemy, center, radius, _tamer_pos, squad._world_positions[LEMURE]]))
	horde.enemy_count_changed.connect(func(count: int) -> void: _enemy_count = count)
	horde.enemies_hit.connect(_on_enemies_hit)
	evolution.evolution_offered.connect(func(_monster: int, _monster_data: MonsterData, _from: int, _to: int, how: String) -> void:
		_offered = true
		_offered_how = how)
	tamer.position_changed.connect(func(p: Vector3) -> void: _tamer_pos = Vector2(p.x, p.z))
	# Il domatore non deve morire durante le prove.
	tamer.data.max_hp = TAMER_HP
	tamer.on_heal_requested(1.0)
	# Nessuna passiva scelta all'inizio: le mette la prova, una alla volta.
	# Le mosse d'inizio del lemure: Quick Charge e Thunderhead (vedi sopra).
	squad.set_start_moves(LEMURE, [QUICK_CHARGE, THUNDERHEAD] as Array[TechniqueData])
	squad.on_squad_chosen(squad_members)
	horde.spawn(spawn_amount * 2, 0)
	_spawn_left = spawn_every
	if _pose > 0:
		_show_pose.call_deferred()
	else:
		_run.call_deferred()


func _process(delta: float) -> void:
	_time += delta
	_spawn_left -= delta
	if _spawn_left <= 0.0:
		_spawn_left = spawn_every
		if _spawning and _enemy_count < max_enemies:
			horde.spawn(spawn_amount, 0)
	if tamer.hp > 0 and tamer.hp * 2 < tamer.data.max_hp:
		tamer.on_heal_requested(1.0)
	if _sit_recording:
		_sit_samples.append([_time, Engine.get_process_frames(), _lemure_world(), _tamer_pos, squad._sit_leap[LEMURE] == 1, squad._leap_lift[LEMURE], squad._hop_phase[LEMURE], squad._sit_to[LEMURE]])
	var shown: String = _names[LEMURE] if _names.size() > LEMURE else ""
	_label.text = "Lemure, stadi 2 e 3: %s\n%s\n%s\nNemici: %d" % [shown, _current, evolution.progress_text(LEMURE), _enemy_count]


# --- Il giro delle prove ------------------------------------------------------

func _run() -> void:
	print("Lemure stadi 2-3: squadra %s, %s, %s." % [_data.name_at(0), squad_members[FURETTO].name_at(0), squad_members[TALPA].name_at(0)])
	await _wait(3.0)
	var stage_2: StageData = _data.stages[1]
	var stage_3: StageData = _data.stages[2]
	_check("stadio 1", "gira attorno al domatore (ORBIT)", squad._behavior(LEMURE) == MonsterData.Behavior.ORBIT, "movimento %d" % squad._behavior(LEMURE))
	var start: Array[TechniqueData] = [BLOW_A_FUSE, QUICK_CHARGE, THUNDERHEAD]
	_check("stadio 1", "parte con %s (la firma Blow a Fuse e le 2 mosse date)" % _names_of(start), _has_moves(LEMURE, start) and _data.signature_moves_at(0) == ([BLOW_A_FUSE] as Array[TechniqueData]), "mosse: %s" % _moves_text(LEMURE))
	var feat_text: String = "Evolve: Batteria piena 0/%d  ·  o Liv. %d" % [stage_2.evolution_count, stage_2.fallback_level]
	_check("stadio 1", "l'HUD mostra l'impresa: %s" % feat_text, evolution.progress_text(LEMURE) == feat_text, evolution.progress_text(LEMURE))

	_current = "stadio 2"
	print("Stadio 2: %s (con l'impresa)" % stage_2.display_name)
	await _test_battery_feat(stage_2)
	await _evolve(1, 0)
	_check("stadio 2", "evolve con l'impresa (batteria piena %d volte), non con la riserva" % stage_2.evolution_count, _offered_how == "impresa: batteria piena %d" % stage_2.evolution_count, _offered_how)
	var spark: int = _slot_of_move(LEMURE, QUICK_CHARGE)
	_check("stadio 2", "nessuna mossa nuova (nessuna firma allo stadio 2): %s" % _names_of(start), _has_moves(LEMURE, start) and _data.stage_signature_moves(1).is_empty(), "mosse: %s" % _moves_text(LEMURE))
	_check("stadio 2", "si chiama %s" % stage_2.display_name, _names.size() > LEMURE and _names[LEMURE] == stage_2.display_name, "nome: %s" % (_names[LEMURE] if _names.size() > LEMURE else "?"))
	_check("stadio 2", "gira ancora attorno al domatore (ORBIT)", squad._behavior(LEMURE) == MonsterData.Behavior.ORBIT, "movimento %d" % squad._behavior(LEMURE))
	var all_out_text: String = "Evolve: All-Out dal Liv. %d" % stage_3.evolution_level
	_check("stadio 2", "l'HUD dice %s" % all_out_text, evolution.progress_text(LEMURE) == all_out_text, evolution.progress_text(LEMURE))
	if spark == -1:
		_report()
		return
	await _test_spark(spark)
	await _test_shared_charge(stage_2.passives[0])
	await _test_static_fur(stage_2.passives[1])

	_current = "stadio 3"
	print("Stadio 3: %s (primo All-Out dopo il livello %d)" % [stage_3.display_name, stage_3.evolution_level])
	squad.set_passive(LEMURE, null)
	await _test_all_out_trigger(stage_3)
	await _evolve(2, 0)
	var storm: int = _slot_of_move(LEMURE, THUNDERHEAD)
	var with_storm: Array[TechniqueData] = start.duplicate()
	with_storm.append(STORMCATCHER)
	_check("stadio 3", "arriva la firma Stormcatcher nel quarto posto: %s" % _names_of(with_storm), _has_moves(LEMURE, with_storm) and _data.stage_signature_moves(2) == ([STORMCATCHER] as Array[TechniqueData]), "mosse: %s" % _moves_text(LEMURE))
	_check("stadio 3", "si chiama %s" % stage_3.display_name, _names.size() > LEMURE and _names[LEMURE] == stage_3.display_name, "nome: %s" % (_names[LEMURE] if _names.size() > LEMURE else "?"))
	_check("stadio 3", "si siede accanto al domatore (SIT_BESIDE)", squad._behavior(LEMURE) == MonsterData.Behavior.SIT_BESIDE, "movimento %d" % squad._behavior(LEMURE))
	_check("stadio 3", "l'HUD non dice più niente (stadio finale)", evolution.progress_text(LEMURE) == "", evolution.progress_text(LEMURE))
	if storm == -1:
		_report()
		return
	squad.set_passive(LEMURE, null)
	await _test_sitting()
	await _test_bolt_rain(storm)
	await _test_bolt_rain_empty(storm)
	await _test_storm_eye(storm, stage_3.passives[1], false)
	await _test_storm_eye(storm, stage_3.passives[1], true)
	await _test_discharge(stage_3.passives[0], false)
	await _test_discharge(stage_3.passives[0], true)
	_test_cards(spark, storm)
	# Alla fine con la prima passiva dello stadio 3, per vederla nell'HUD.
	squad.set_passive(LEMURE, stage_3.passives[0])
	_report()


func _report() -> void:
	print("")
	if _failures.is_empty():
		print("Lemure stadi 2-3: tutto come previsto (%d controlli)." % _checks)
	else:
		print("Lemure stadi 2-3: qualcosa non va (%d controlli su %d):" % [_failures.size(), _checks])
		for line: String in _failures:
			print("  - " + line)
	_current = "finito: %s" % ("tutto come previsto" if _failures.is_empty() else "%d problemi" % _failures.size())
	if _quit_at_end:
		get_tree().quit()


# Come nel gioco: il sistema Evoluzione apre l'evoluzione (qui si aspetta che
# la offra) e si sceglie la passiva numero pick; la Squadra cambia stadio.
func _evolve(stage: int, pick: int) -> void:
	await _wait_offered()
	_check("stadio %d" % (stage + 1), "l'evoluzione parte", _offered, "")
	_offered = false
	evolution.on_passive_picked(pick)
	await _wait(0.2)
	var passive: PassiveData = _data.stages[stage].passives[pick]
	_check("stadio %d" % (stage + 1), "passiva attiva %s" % passive.display_name, _passives.size() > LEMURE and _passives[LEMURE] == passive, "attiva: %s" % (_passives[LEMURE].display_name if _passives.size() > LEMURE and _passives[LEMURE] != null else "nessuna"))


func _wait_offered(limit: float = 3.0) -> void:
	var waited: float = 0.0
	while not _offered and waited < limit:
		await _wait(0.05)
		waited += 0.05


# Per guardare: Scintilla a tutti, il Temporale, Lampuro seduto o Scarico
# continuo, ripetuti. Anche qui il lemure evolve col sistema Evoluzione (allo
# stadio 2 con la riserva, allo stadio 3 con l'All-Out dopo il livello 10).
func _show_pose() -> void:
	evolution.on_monster_level_changed(LEMURE, _data.stages[1].fallback_level, 0.0, 1.0)
	await _wait_offered()
	_offered = false
	evolution.on_passive_picked(0)
	await _wait(0.2)
	if _pose >= 2:
		evolution.on_monster_level_changed(LEMURE, _data.stages[2].evolution_level, 0.0, 1.0)
		evolution.on_all_out_hit()
		await _wait_offered()
		_offered = false
		evolution.on_passive_picked(0 if _pose == 4 else 1)
		await _wait(0.2)
	if _pose == 3:
		squad.set_passive(LEMURE, null)
	# Un po' di attesa: i nemici arrivano vicino al domatore (si vedono a schermo).
	await _wait(5.0)
	var slot: int = _slot_of_move(LEMURE, THUNDERHEAD if _pose == 2 else QUICK_CHARGE)
	match _pose:
		1, 2:
			_current = "posa: %s" % _techniques[slot].display_name
		3:
			_current = "posa: Lampuro seduto (il domatore cammina)"
		_:
			_current = "posa: Scarico continuo"
	var right: bool = true
	while true:
		match _pose:
			1, 2:
				_ready_now(slot)
				await _wait_free([LEMURE])
				_cast(slot)
				print("posa: lancio al frame %d" % Engine.get_process_frames())
				await _wait(6.0 if _pose == 2 else 3.0)
			3:
				var action: StringName = &"move_right" if right else &"move_left"
				Input.action_press(action)
				await _wait(2.5)
				Input.action_release(action)
				print("posa: il domatore si ferma al frame %d" % Engine.get_process_frames())
				await _wait(1.5)
				right = not right
			_:
				await _wait(4.0)


# --- Stadio 2: l'impresa della batteria -------------------------------------------

# La batteria si riempie con le scintille vere: la prova la porta a un passo
# dal pieno e aspetta la scintilla successiva. A metà l'HUD dice a che punto è.
func _test_battery_feat(stage_2: StageData) -> void:
	var group: String = "impresa dello stadio 2"
	_current = group
	for n: int in stage_2.evolution_count:
		await _fill_battery()
		if n == 2:
			var expected: String = "Evolve: Batteria piena 3/%d  ·  o Liv. %d" % [stage_2.evolution_count, stage_2.fallback_level]
			_check(group, "la batteria piena conta: %s" % expected, evolution.progress_text(LEMURE) == expected, evolution.progress_text(LEMURE))
	_check(group, "la batteria si è riempita %d volte (con le scintille vere)" % stage_2.evolution_count, _fills.size() >= stage_2.evolution_count, "%d volte" % _fills.size())


# Porta la batteria a un passo dal pieno e aspetta che la scintilla vera la
# riempia. Risponde il frame in cui si è riempita (-1 se non succede).
func _fill_battery() -> int:
	var before: int = _fills.size()
	squad._battery[LEMURE] = _data.battery_sparks - 1
	var waited: float = 0.0
	while _fills.size() == before and waited < 10.0:
		await _wait(0.02)
		waited += 0.02
	return _fills[_fills.size() - 1][1] if _fills.size() > before else -1


# --- Quick Charge ----------------------------------------------------------------

# Senza mira: per duration secondi le ricariche delle tecniche di tutti i
# mostri (lui compreso) scorrono recharge_speed volte più in fretta; poi tutto
# torna com'era. Dal passo M2 solo le ricariche: nessuno attacca o si muove
# più in fretta (quello è di Second Wind, dell'Aria).
func _test_spark(slot: int) -> void:
	var group: String = "Quick Charge"
	_current = group
	squad.set_passive(LEMURE, null)
	var technique: TechniqueData = _techniques[slot]
	var source: TechniqueData = technique.source_file()
	var stat: MonsterData.Stat = source.boost_stat
	await _wait_free([LEMURE, FURETTO, TALPA])
	await _wait_crowd_around(_tamer_pos, 4.0, FUR_MIN_NEAR)
	var before: Array = _stats(stat)
	var attack_before: Array = _stats(MonsterData.Stat.ATTACK_SPEED)
	var move_before: Array = _stats(MonsterData.Stat.MOVE_SPEED)
	var flame: int = _slot_of_move(FURETTO, BLAZE_TRAIL)
	var rock: int = _slot_of_move(TALPA, FAULT_LINE)
	_ready_now(slot)
	_cast(slot)
	await _wait(0.1)
	var launch: Array = _launches.get(slot, [])
	_check(group, "parte senza mira, dal lemure", not launch.is_empty() and (launch[2] as Vector2).distance_to(launch[1]) < 0.001, "")
	if launch.is_empty():
		return
	var attack_during: Array = _stats(MonsterData.Stat.ATTACK_SPEED)
	var move_during: Array = _stats(MonsterData.Stat.MOVE_SPEED)
	var detail: String = "attacco x%.3f, x%.3f, x%.3f; movimento x%.3f, x%.3f, x%.3f" % [attack_during[0] / attack_before[0], attack_during[1] / attack_before[1], attack_during[2] / attack_before[2], move_during[0] / move_before[0], move_during[1] / move_before[1], move_during[2] / move_before[2]]
	_check(group, "solo le ricariche: nessuno dei tre attacca o si muove più in fretta", is_equal_approx(source.boost_multiplier, 1.0) and is_equal_approx(source.second_boost_multiplier, 1.0) and _same_stats(attack_during, attack_before) and _same_stats(move_during, move_before), detail)
	var started: Array = _boost_events.filter(func(e: Array) -> bool: return e[1] == launch[4] and e[3] == stat and _near(e[4], 1.0))
	_check(group, "la squadra lo avvisa per tutti e tre nel frame del lancio", started.size() == 3, "%d avvisi" % started.size())
	# Le ricariche: tre tecniche in ricarica (una per mostro), misurate per 1 s.
	var measured: Array = [slot, flame, rock]
	for k: int in measured:
		squad._cooldown_left[k] = 6.0
	var t0: float = _time
	var c0: Array = measured.map(func(k: int) -> float: return squad._cooldown_left[k])
	await _wait(1.0)
	var elapsed: float = _time - t0
	var drops: Array = []
	for n: int in measured.size():
		drops.append((c0[n] as float) - squad._cooldown_left[measured[n]])
	var drop_ok: bool = true
	for n: int in drops.size():
		# Quick Charge non accelera sé stessa.
		drop_ok = drop_ok and absf(drops[n] - elapsed * (source.recharge_speed if n > 0 else 1.0)) <= 0.05
	_check(group, "le ricariche scorrono x%.1f, tranne la sua: in %.2f s calano di %.2f (lemure, furetto, talpa)" % [source.recharge_speed, elapsed, elapsed * source.recharge_speed], drop_ok, "calate di %.3f, %.3f, %.3f" % drops)
	# L'attacco base del lemure, mentre dura, parte più spesso.
	var speed_now: float = squad._stat_multiplier(LEMURE, MonsterData.Stat.ATTACK_SPEED)
	var expected_gap: float = _data.base_attack_interval / speed_now
	var end: float = launch[0] + technique.duration
	while _time < end + 0.3:
		await _wait(0.05)
	var gaps: Array = []
	var shots: Array = _shots.filter(func(s: Array) -> bool: return s[0] > launch[0] + 0.2 and s[0] < end - 0.1)
	for n: int in range(1, shots.size()):
		gaps.append(shots[n][0] - shots[n - 1][0])
	gaps.sort()
	var median: float = gaps[gaps.size() / 2] if not gaps.is_empty() else -1.0
	_check(group, "mentre dura la scintilla del lemure parte ogni %.2f s, come prima (%.2f s)" % [expected_gap, _data.base_attack_interval / attack_before[LEMURE]], gaps.size() >= 3 and absf(median - expected_gap) <= expected_gap * 0.1 + 0.04 and _near(expected_gap, _data.base_attack_interval / attack_before[LEMURE]), "%d intervalli, mediana %.3f s" % [gaps.size(), median])
	var ended: Array = _boost_events.filter(func(e: Array) -> bool: return e[0] > launch[0] and e[3] == stat and _near(e[4], 1.0))
	var end_ok: bool = ended.size() == 3
	for e: Array in ended:
		end_ok = end_ok and absf(e[0] - launch[0] - technique.duration) <= TIME_TOLERANCE
	_check(group, "dura %.1f s, poi torna tutto com'era" % technique.duration, end_ok and _same_stats(_stats(stat), before), "%d fine" % ended.size())
	# Dopo, le ricariche scorrono di nuovo normali.
	for k: int in measured:
		squad._cooldown_left[k] = 6.0
	t0 = _time
	await _wait(1.0)
	elapsed = _time - t0
	var normal: bool = true
	for k: int in measured:
		normal = normal and absf(6.0 - squad._cooldown_left[k] - elapsed) <= 0.05
	_check(group, "finita, le ricariche scorrono di nuovo normali", normal, "")
	_check(group, "si vede col foglio della carica (surge), che AttackEffects ha nella libreria", source.vfx_sheet != null and source.vfx_sheet.resource_path.ends_with("surge.tres") and effects.config.library.has(source.vfx_sheet), source.vfx_sheet.resource_path if source.vfx_sheet != null else "nessun foglio")
	for k: int in measured:
		squad._cooldown_left[k] = 0.0


# --- Carica condivisa -----------------------------------------------------------

# Quando la batteria si svuota (piena, con la scintilla vera), furetto e talpa
# fanno +bonus di danno (la loro Potenza) per seconds secondi; il lemure no.
# Senza la passiva non cambia niente.
func _test_shared_charge(p: PassiveData) -> void:
	var flame: int = _slot_of_move(FURETTO, BLAZE_TRAIL)
	for with: bool in [false, true]:
		var group: String = p.display_name + (" (con la passiva)" if with else " (senza)")
		_current = group
		squad.set_passive(LEMURE, p if with else null)
		await _wait(0.3)
		var before: Array = _stats(MonsterData.Stat.POWER)
		var damage_before: float = _techniques[flame].damage
		var base_before: Array = [squad._base_damage(FURETTO), squad._base_damage(TALPA)]
		var frame: int = await _fill_battery()
		_check(group, "la batteria si riempie e si svuota", frame != -1 and squad._battery[LEMURE] < _data.battery_sparks, "")
		if frame == -1:
			continue
		var fill_time: float = _fills[_fills.size() - 1][0]
		await _wait(0.05)
		var during: Array = _stats(MonsterData.Stat.POWER)
		var started: Array = _boost_events.filter(func(e: Array) -> bool: return e[1] == frame and e[3] == MonsterData.Stat.POWER)
		if not with:
			_check(group, "nessuno fa più danno", _same_stats(during, before) and started.is_empty(), "%d avvisi" % started.size())
			continue
		var detail: String = "lemure x%.3f, furetto x%.3f, talpa x%.3f" % [during[0] / before[0], during[1] / before[1], during[2] / before[2]]
		_check(group, "nel frame in cui si svuota, furetto e talpa +%.0f%% di Potenza, il lemure no" % (p.bonus * 100.0), _near(during[0], before[0]) and _near(during[1], before[1] * (1.0 + p.bonus)) and _near(during[2], before[2] * (1.0 + p.bonus)) and started.size() == 2, detail + ", %d avvisi" % started.size())
		_check(group, "anche le tecniche del furetto: danno %.2f → %.2f" % [damage_before, damage_before * (1.0 + p.bonus)], _near(_techniques[flame].damage, damage_before * (1.0 + p.bonus)), "%.2f" % _techniques[flame].damage)
		# Gli attacchi base di furetto e talpa, mentre dura, fanno più danno.
		await _wait(p.seconds - 0.6)
		var boosted: Array = _base_areas.filter(func(h: Array) -> bool: return h[0] > fill_time + 0.05 and h[0] < fill_time + p.seconds - 0.1 and ((h[4] as AttackInfo).source == FURETTO or (h[4] as AttackInfo).source == TALPA) and (h[4] as AttackInfo).technique == null)
		var hits_ok: bool = not boosted.is_empty()
		for h: Array in boosted:
			var attack: AttackInfo = h[4]
			var expected: float = (base_before[0] if attack.source == FURETTO else base_before[1]) * (1.0 + p.bonus)
			hits_ok = hits_ok and _near(attack.damage, expected)
		_check(group, "gli attacchi base di furetto e talpa fanno x%.2f" % (1.0 + p.bonus), hits_ok, "%d attacchi" % boosted.size())
		await _wait(1.0)
		var ended: Array = _boost_events.filter(func(e: Array) -> bool: return e[0] > fill_time and e[3] == MonsterData.Stat.POWER and _near(e[4], 1.0))
		var end_ok: bool = ended.size() == 2
		for e: Array in ended:
			end_ok = end_ok and absf(e[0] - fill_time - p.seconds) <= TIME_TOLERANCE
		_check(group, "dura %.1f s, poi torna normale" % p.seconds, end_ok and _same_stats(_stats(MonsterData.Stat.POWER), before), "%d fine" % ended.size())
	squad.set_passive(LEMURE, null)


# --- Pelo statico ---------------------------------------------------------------

# Nemici fermi attorno al domatore (il lemure gira lì attorno): ogni interval
# secondi quelli entro radius dal lemure prendono una scossa di damage (con la
# Potenza). Senza la passiva niente scosse.
func _test_static_fur(p: PassiveData) -> void:
	for with: bool in [false, true]:
		var group: String = p.display_name + (" (con la passiva)" if with else " (senza)")
		_current = group
		squad.set_passive(LEMURE, null)
		await _wait_crowd_around(_tamer_pos, 3.0, FUR_MIN_NEAR * 2)
		_freeze()
		await _wait(0.1)
		squad.set_passive(LEMURE, p if with else null)
		var start: float = _time
		await _wait(p.interval * 3.0 + 0.6)
		var shocks: Array = _base_areas.filter(func(h: Array) -> bool: return h[0] >= start and (h[4] as AttackInfo).source == LEMURE)
		if not with:
			_check(group, "niente scosse", shocks.is_empty(), "%d scosse" % shocks.size())
			continue
		var damage: float = p.damage * squad._stat_multiplier(LEMURE, MonsterData.Stat.POWER)
		var shape_ok: bool = shocks.size() >= 3
		var gaps_ok: bool = true
		var reported_ok: bool = true
		for n: int in shocks.size():
			var h: Array = shocks[n]
			var attack: AttackInfo = h[4]
			shape_ok = shape_ok and h[1] == TechniqueData.Shape.CIRCLE and (h[2] as Vector2).distance_to(h[6]) < 0.001 and _near(h[3], p.radius) and _near(attack.damage, damage) and attack.attack_type == _data.primary_type and attack.vfx == p.vfx and not attack.can_react
			if n > 0:
				gaps_ok = gaps_ok and absf(h[0] - shocks[n - 1][0] - p.interval) <= TIME_TOLERANCE
			var felt: Array = _reported.filter(func(r: Array) -> bool: return (r[0] == h[5] or r[0] == h[5] + 1) and _near(r[2], damage) and (r[1] as Vector2).distance_to(h[2]) <= p.radius + ENEMY_RADIUS + 0.01)
			reported_ok = reported_ok and not felt.is_empty()
		_check(group, "scosse di %.2f di Fulmine nel cerchio di raggio %.1f attorno al lemure, che si vedono a scoppio" % [damage, p.radius], shape_ok, "%d scosse" % shocks.size())
		_check(group, "una ogni %.1f s" % p.interval, gaps_ok and shocks.size() >= 3, "tempi %s" % str(shocks.map(func(h: Array) -> String: return "%.2f" % (h[0] - start))))
		_check(group, "l'orda toglie %.2f ai nemici vicini a ogni scossa" % damage, reported_ok, "")
	squad.set_passive(LEMURE, null)


# --- Stadio 3: il primo All-Out dopo il livello 10 ------------------------------------

func _test_all_out_trigger(stage_3: StageData) -> void:
	var group: String = "evoluzione allo stadio 3"
	_current = group
	_offered = false
	evolution.on_monster_level_changed(LEMURE, stage_3.evolution_level - 1, 0.0, 1.0)
	evolution.on_all_out_hit()
	await _wait(0.5)
	_check(group, "un All-Out al livello %d non basta" % (stage_3.evolution_level - 1), not _offered and evolution.progress_text(LEMURE) == "Evolve: All-Out dal Liv. %d" % stage_3.evolution_level, evolution.progress_text(LEMURE))
	evolution.on_monster_level_changed(LEMURE, stage_3.evolution_level, 0.0, 1.0)
	await _wait(0.5)
	_check(group, "il livello %d da solo non basta: l'HUD dice di lanciare un All-Out" % stage_3.evolution_level, not _offered and evolution.progress_text(LEMURE) == "Evolve: lancia un All-Out!", evolution.progress_text(LEMURE))
	evolution.on_all_out_hit()
	await _wait_offered()
	_check(group, "il primo All-Out dopo il livello %d lo fa evolvere" % stage_3.evolution_level, _offered and _offered_how == "All-Out al livello %d" % stage_3.evolution_level, _offered_how)


# --- Lampuro seduto -------------------------------------------------------------

# Fermo il domatore, il lemure resta seduto (non si muove). Il domatore
# cammina: il lemure lo raggiunge a balzi ad arco (fino al suo posto accanto,
# alla sua velocità, senza saltelli, polvere quando atterra) e fra un balzo e
# l'altro sta seduto, fermo. Il domatore si ferma: il lemure si risiede accanto.
func _test_sitting() -> void:
	var group: String = "Lampuro seduto"
	_current = group
	await _wait(1.0)
	var guard: float = _data.guard_distance
	var slack: float = _data.hop_slack
	var p0: Vector2 = _lemure_world()
	await _wait(1.5)
	var still: float = _lemure_world().distance_to(p0)
	_check(group, "col domatore fermo sta seduto: non si muove, accanto a lui (entro %.1f)" % (guard + slack), still < 0.001 and squad._sit_leap[LEMURE] == 0 and _lemure_world().distance_to(_tamer_pos) <= guard + slack + 0.01, "spostato di %.4f, a %.2f dal domatore" % [still, _lemure_world().distance_to(_tamer_pos)])
	_sit_samples.clear()
	var steps_from: int = _steps.size()
	var walk_from: Vector2 = _tamer_pos
	_sit_recording = true
	Input.action_press(&"move_right")
	await _wait(WALK_SECONDS)
	Input.action_release(&"move_right")
	await _wait(1.5)
	_sit_recording = false
	_check(group, "il domatore ha camminato (%.1f unità)" % _tamer_pos.distance_to(walk_from), _tamer_pos.distance_to(walk_from) > WALK_SECONDS * tamer.data.move_speed * 0.8, "")
	# I balzi: tratti di campioni con "balza".
	var leaps: Array = []  # [primo campione, ultimo campione]
	var n: int = 0
	while n < _sit_samples.size():
		if _sit_samples[n][4]:
			var first: int = n
			while n < _sit_samples.size() and _sit_samples[n][4]:
				n += 1
			leaps.append([first, n - 1])
		else:
			n += 1
	var speed: float = _data.leap_speed * squad._stat_multiplier(LEMURE, MonsterData.Stat.MOVE_SPEED)
	var arc_ok: bool = true
	var spot_ok: bool = true
	var landing_ok: bool = true
	var dust_ok: bool = true
	var hop_ok: bool = true
	var time_ok: bool = true
	var arcs: PackedStringArray = PackedStringArray()
	# Quanto dura un frame, in media (i tempi dei balzi si misurano a frame).
	var frame_time: float = (_sit_samples[_sit_samples.size() - 1][0] - _sit_samples[0][0]) / maxf(_sit_samples.size() - 1, 1.0)
	for leap: Array in leaps:
		var a: int = leap[0]
		var b: int = leap[1]
		if b + 1 >= _sit_samples.size() or a == 0:
			continue
		var top: float = 0.0
		for k: int in range(a, b + 1):
			top = maxf(top, _sit_samples[k][5])
			hop_ok = hop_ok and is_zero_approx(_sit_samples[k][6])
		arcs.append("%.2f" % top)
		arc_ok = arc_ok and top <= _data.leap_height + 0.001 and top >= _data.leap_height * 0.6
		# Il punto d'arrivo: il suo posto accanto al domatore quando è partito.
		# Il balzo parte nel frame del campione a (il lemure non si è ancora
		# mosso): lì il domatore è dove lo vedeva la squadra.
		var start_sample: Array = _sit_samples[a]
		var to: Vector2 = start_sample[7]
		var from: Vector2 = start_sample[2]
		var tamer_then: Vector2 = start_sample[3]
		spot_ok = spot_ok and absf(to.distance_to(tamer_then) - guard) <= 0.05
		var landed: Array = _sit_samples[b + 1]
		landing_ok = landing_ok and (landed[2] as Vector2).distance_to(to) < 0.001 and is_zero_approx(landed[5])
		var flight: float = landed[0] - start_sample[0]
		time_ok = time_ok and absf(flight - from.distance_to(to) / speed) <= 0.03 + 2.5 * frame_time
		var dust: Array = _steps.slice(steps_from).filter(func(s: Array) -> bool: return s[1] == landed[1] and (s[2] as Vector2).distance_to(to) < 0.001)
		dust_ok = dust_ok and not dust.is_empty()
	_check(group, "il domatore cammina: lo raggiunge a balzi (almeno 3)", leaps.size() >= 3, "%d balzi" % leaps.size())
	_check(group, "ogni balzo è un arco alto %.1f (lo sprite sale e scende)" % _data.leap_height, arc_ok, "cime %s" % ", ".join(arcs))
	_check(group, "ogni balzo va al suo posto accanto al domatore (a %.1f da dov'era lui alla partenza)" % guard, spot_ok and landing_ok, "")
	_check(group, "alla velocità del balzo (%.1f)" % speed, time_ok, "")
	_check(group, "in volo non saltella; quando atterra alza la polvere", hop_ok and dust_ok, "")
	# Fra un balzo e l'altro sta seduto: fermo nel mondo.
	var sit_ok: bool = true
	var far: float = 0.0
	for k: int in range(1, _sit_samples.size()):
		far = maxf(far, (_sit_samples[k][2] as Vector2).distance_to(_sit_samples[k][3]))
		if not _sit_samples[k][4] and not _sit_samples[k - 1][4]:
			sit_ok = sit_ok and (_sit_samples[k][2] as Vector2).distance_to(_sit_samples[k - 1][2]) < 0.001
	_check(group, "fra un balzo e l'altro sta seduto, fermo", sit_ok, "")
	_check(group, "non resta indietro: mai più lontano di %.1f dal domatore" % (guard + slack + 2.0), far <= guard + slack + 2.0, "al massimo %.2f" % far)
	var last: Array = _sit_samples[_sit_samples.size() - 1]
	_check(group, "il domatore si ferma: si risiede accanto a lui", not last[4] and (last[2] as Vector2).distance_to(last[3]) <= guard + slack + 0.01, "a %.2f" % (last[2] as Vector2).distance_to(last[3]))


# --- Thunderhead -----------------------------------------------------------------

# Nemici fermi attorno al lemure: per duration secondi cadono hits fulmini,
# uno ogni duration / hits (il primo subito), ognuno su un nemico dentro il
# cerchio di raggio radius attorno al lemure (dal passo M2, come nel
# catalogo; prima attorno al domatore), a caso; ogni fulmine colpisce un
# piccolo cerchio. Solo il primo fa reagire.
func _test_bolt_rain(slot: int) -> void:
	var group: String = "Thunderhead"
	_current = group
	squad.set_passive(LEMURE, null)
	var technique: TechniqueData = _techniques[slot]
	var source: TechniqueData = technique.source_file()
	var area: float = squad._stat_multiplier(LEMURE, MonsterData.Stat.AREA)
	await _wait_crowd_around(squad._world_positions[LEMURE], technique.radius * 0.8, STORM_MIN_IN_AREA)
	_spawning = false
	_freeze()
	await _wait_free([LEMURE])
	await _wait(0.3)
	var in_area: int = _enemies_within(squad._world_positions[LEMURE], technique.radius).size()
	var start: float = _time
	_ready_now(slot)
	_cast(slot)
	await _wait(technique.duration + 0.5)
	var launch: Array = _launches.get(slot, [])
	var bolts: Array = _bolts.filter(func(b: Array) -> bool: return b[0] >= start)
	_check(group, "parte senza mira, dal lemure", not launch.is_empty() and (launch[2] as Vector2).distance_to(launch[1]) < 0.001, "")
	if launch.is_empty() or bolts.is_empty():
		_check(group, "cadono fulmini", false, "%d fulmini" % bolts.size())
		_spawning = true
		return
	var interval: float = technique.duration / technique.hits
	var span: float = bolts[bolts.size() - 1][0] - bolts[0][0]
	_check(group, "cadono %d fulmini in %.1f s (uno ogni %.2f s), il primo subito" % [technique.hits, technique.duration, interval], bolts.size() == technique.hits and bolts[0][1] == launch[4] and absf(span - interval * (technique.hits - 1)) <= TIME_TOLERANCE, "%d fulmini in %.2f s, il primo %d frame dopo il lancio" % [bolts.size(), span, bolts[0][1] - launch[4]])
	_check(group, "cerchio attorno al lemure di raggio %.2f (base %.1f per l'Area), fulmini di raggio %.2f (base %.1f per l'Area)" % [technique.radius, source.radius, technique.hit_radius, source.hit_radius], _near(technique.radius, source.radius * area) and _near(technique.hit_radius, source.hit_radius * area), "")
	var inside_ok: bool = true
	var points: PackedVector2Array = PackedVector2Array()
	for b: Array in bolts:
		var point: Vector2 = b[2]
		inside_ok = inside_ok and b[3] and (b[4] as Vector2).distance_to(b[7]) <= LEMURE_SAME_SPOT and point.distance_to(b[4]) <= technique.radius + 0.001 and _near(b[5], technique.radius)
		var known: bool = false
		for q: Vector2 in points:
			known = known or q.distance_to(point) < SAME_POINT
		if not known:
			points.append(point)
	_check(group, "ognuno cade su un nemico dentro il cerchio attorno al lemure (nel cerchio ce n'erano %d)" % in_area, inside_ok and in_area >= STORM_MIN_IN_AREA, "")
	_check(group, "a caso: su nemici diversi (non sempre lo stesso)", points.size() >= 3, "%d nemici diversi" % points.size())
	var hits: Array = _area_hits.filter(func(h: Array) -> bool: return h[0] >= start and (h[4] as AttackInfo).technique == technique)
	var hits_ok: bool = hits.size() == bolts.size()
	var reacting: int = 0
	for k: int in mini(hits.size(), bolts.size()):
		var h: Array = hits[k]
		var attack: AttackInfo = h[4]
		hits_ok = hits_ok and h[5] == bolts[k][1] and h[1] == TechniqueData.Shape.CIRCLE and (h[2] as Vector2).distance_to(bolts[k][2]) < 0.001 and _near(h[3], technique.hit_radius) and _near(attack.damage, technique.damage) and attack.attack_type == source.type and attack.source == LEMURE and attack.can_knock_down
		if attack.can_react:
			reacting += 1
	_check(group, "ogni fulmine: un cerchio di %.2f di Fulmine del lemure con Thunderhead, può mandare a terra; solo il primo fa reagire" % technique.damage, hits_ok and reacting == 1 and (hits[0][4] as AttackInfo).can_react, "%d colpi, %d fanno reagire" % [hits.size(), reacting])
	var felt_ok: bool = true
	for b: Array in bolts:
		var felt: Array = _reported.filter(func(r: Array) -> bool: return (r[0] == b[1] or r[0] == b[1] + 1) and _near(r[2], technique.damage) and (r[1] as Vector2).distance_to(b[2]) <= technique.hit_radius + ENEMY_RADIUS + 0.01)
		felt_ok = felt_ok and not felt.is_empty()
	_check(group, "l'orda toglie %.2f sotto ogni fulmine" % technique.damage, felt_ok, "")
	_check(group, "si vede col foglio del fulmine (thunder), che AttackEffects ha nella libreria", source.vfx_sheet != null and source.vfx_sheet.resource_path.ends_with("thunder.tres") and effects.config.library.has(source.vfx_sheet), source.vfx_sheet.resource_path if source.vfx_sheet != null else "nessun foglio")
	_spawning = true


# Senza nemici, e col domatore che cammina: i fulmini cadono lo stesso, a caso
# nel cerchio attorno a dov'è il lemure in quel momento (lo segue, mentre lui
# va dietro al domatore a balzi).
func _test_bolt_rain_empty(slot: int) -> void:
	var group: String = "Thunderhead senza nemici, col domatore che cammina"
	_current = group
	var technique: TechniqueData = _techniques[slot]
	_spawning = false
	_kill_all()
	await _wait(0.3)
	await _wait_free([LEMURE])
	var walk_from: Vector2 = _tamer_pos
	var start: float = _time
	_ready_now(slot)
	_cast(slot)
	Input.action_press(&"move_left")
	await _wait(technique.duration + 0.3)
	Input.action_release(&"move_left")
	var bolts: Array = _bolts.filter(func(b: Array) -> bool: return b[0] >= start)
	var ok: bool = bolts.size() == technique.hits
	var points: PackedVector2Array = PackedVector2Array()
	for b: Array in bolts:
		ok = ok and not b[3] and (b[4] as Vector2).distance_to(b[7]) <= LEMURE_SAME_SPOT and (b[2] as Vector2).distance_to(b[4]) <= technique.radius + 0.001
		points.append(b[2])
	var spread: float = 0.0
	for q: Vector2 in points:
		spread = maxf(spread, q.distance_to(points[0]))
	var moved: float = (bolts[bolts.size() - 1][4] as Vector2).distance_to(bolts[0][4]) if not bolts.is_empty() else 0.0
	var walked: float = _tamer_pos.distance_to(walk_from)
	_check(group, "cadono tutti e %d, a caso nel cerchio attorno al lemure" % technique.hits, ok and spread > 1.0, "%d fulmini, sparsi fino a %.2f" % [bolts.size(), spread])
	_check(group, "il cerchio segue il lemure, che segue il domatore (si è spostato di %.1f, il domatore di %.1f)" % [moved, walked], moved > walked * 0.5 and walked > technique.duration * tamer.data.move_speed * 0.7, "")
	_spawning = true
	horde.spawn(spawn_amount * 2, 0)


# --- Occhio della tempesta ----------------------------------------------------------

# Dal passo M11 la passiva è legata alla batteria piena, non più a Thunderhead:
# Thunderhead non fa attaccare più in fretta nessuno. Con la passiva la
# batteria piena (con la scintilla vera) resta piena e furetto e talpa
# attaccano +bonus più in fretta (il lemure no), finché Blow a Fuse non la
# svuota; allora tutto torna com'era. Senza la passiva la batteria piena si
# svuota subito e nessuno attacca più in fretta.
func _test_storm_eye(slot: int, p: PassiveData, with: bool) -> void:
	var group: String = p.display_name + (" (con la passiva)" if with else " (senza)")
	_current = group
	squad.set_passive(LEMURE, p if with else null)
	var technique: TechniqueData = _techniques[slot]
	var stat: MonsterData.Stat = MonsterData.Stat.ATTACK_SPEED
	await _wait_free([LEMURE])
	await _wait(0.3)
	var before: Array = _stats(stat)
	_ready_now(slot)
	_cast(slot)
	await _wait(0.2)
	var launch: Array = _launches.get(slot, [])
	if launch.is_empty():
		_check(group, "Thunderhead parte", false, "")
		return
	var started: Array = _boost_events.filter(func(e: Array) -> bool: return e[1] == launch[4] and e[3] == stat)
	_check(group, "Thunderhead non fa attaccare più in fretta nessuno (la passiva non è più sua)", _same_stats(_stats(stat), before) and started.is_empty(), "%d avvisi" % started.size())
	await _wait(technique.duration)
	var fills: int = _fills.size()
	var frame: int = await _fill_battery()
	await _wait(0.1)
	var during: Array = _stats(stat)
	var detail: String = "lemure x%.3f, furetto x%.3f, talpa x%.3f" % [during[0] / before[0], during[1] / before[1], during[2] / before[2]]
	var at_fill: Array = _boost_events.filter(func(e: Array) -> bool: return e[1] == frame and e[3] == stat)
	if not with:
		_check(group, "la batteria piena si svuota subito e nessuno attacca più in fretta", frame != -1 and squad._battery[LEMURE] < _data.battery_sparks and _same_stats(during, before) and at_fill.is_empty(), detail + ", batteria %d/%d" % [squad._battery[LEMURE], _data.battery_sparks])
		return
	_check(group, "la batteria piena resta piena; nel frame in cui si riempie furetto e talpa attaccano +%.0f%% più in fretta, il lemure no" % (p.bonus * 100.0), frame != -1 and squad._battery[LEMURE] == _data.battery_sparks and _near(during[0], before[0]) and _near(during[1], before[1] * (1.0 + p.bonus)) and _near(during[2], before[2] * (1.0 + p.bonus)) and at_fill.size() == 2, detail + ", %d avvisi" % at_fill.size())
	# Le scintille vere continuano, ma la batteria resta piena e il potenziamento non scade.
	await _wait(3.0)
	_check(group, "3 s dopo è ancora piena (senza riempirsi di nuovo) e furetto e talpa sono ancora più veloci", squad._battery[LEMURE] == _data.battery_sparks and _fills.size() == fills + 1 and _same_stats(_stats(stat), during), "batteria %d/%d, riempita %d volte" % [squad._battery[LEMURE], _data.battery_sparks, _fills.size() - fills])
	var fuse: int = _slot_of_move(LEMURE, BLOW_A_FUSE)
	await _wait_free([LEMURE])
	_ready_now(fuse)
	_cast(fuse)
	await _wait(0.2)
	var fuse_launch: Array = _launches.get(fuse, [])
	var ended: Array = _boost_events.filter(func(e: Array) -> bool: return not fuse_launch.is_empty() and e[1] == fuse_launch[4] and e[3] == stat and _near(e[4], 1.0))
	_check(group, "Blow a Fuse la svuota: nel frame del lancio furetto e talpa tornano come prima", not fuse_launch.is_empty() and squad._battery[LEMURE] < _data.battery_sparks and ended.size() == 2 and _same_stats(_stats(stat), before), "batteria %d/%d, %d fine" % [squad._battery[LEMURE], _data.battery_sparks, ended.size()])


# --- Scarico continuo -------------------------------------------------------------

# Ogni interval secondi un cerchio di energia attorno al lemure (raggio con
# l'Area, danno con la Potenza), anche senza nessuno vicino; con i nemici
# vicini, l'orda toglie loro il danno. Senza la passiva niente cerchi.
func _test_discharge(p: PassiveData, with: bool) -> void:
	var group: String = p.display_name + (" (con la passiva)" if with else " (senza)")
	_current = group
	squad.set_passive(LEMURE, null)
	_spawning = false
	_kill_all()
	await _wait(0.3)
	var start: float = _time
	squad.set_passive(LEMURE, p if with else null)
	await _wait(p.interval * 2.0 + 0.5)
	var rings: Array = _base_areas.filter(func(h: Array) -> bool: return h[0] >= start and (h[4] as AttackInfo).source == LEMURE)
	if not with:
		_check(group, "niente cerchi", rings.is_empty(), "%d cerchi" % rings.size())
		_spawning = true
		horde.spawn(spawn_amount * 2, 0)
		return
	var radius: float = p.radius * squad._stat_multiplier(LEMURE, MonsterData.Stat.AREA)
	var damage: float = p.damage * squad._stat_multiplier(LEMURE, MonsterData.Stat.POWER)
	var ok: bool = rings.size() == 3 and rings[0][0] - start <= 0.1
	for n: int in rings.size():
		var h: Array = rings[n]
		var attack: AttackInfo = h[4]
		ok = ok and h[1] == TechniqueData.Shape.CIRCLE and (h[2] as Vector2).distance_to(h[6]) < 0.001 and _near(h[3], radius) and _near(attack.damage, damage) and attack.vfx_sheet == p.vfx_sheet and not attack.can_react
		if n > 0:
			ok = ok and absf(h[0] - rings[n - 1][0] - p.interval) <= TIME_TOLERANCE
	_check(group, "senza nemici vicini: un cerchio di raggio %.2f e %.2f di danno attorno al lemure subito, poi ogni %.1f s" % [radius, damage, p.interval], ok, "tempi %s" % str(rings.map(func(h: Array) -> String: return "%.2f" % (h[0] - start))))
	_check(group, "si vede col foglio della pulsazione, che AttackEffects ha nella libreria", p.vfx_sheet != null and effects.config.library.has(p.vfx_sheet), "")
	# Coi nemici vicini: l'orda toglie il danno a chi è nel cerchio.
	_spawning = true
	horde.spawn(spawn_amount * 2, 0)
	await _wait_crowd_around(_lemure_world(), radius, FUR_MIN_NEAR)
	_freeze()
	var from: float = _time
	await _wait(p.interval + 0.3)
	var later: Array = _base_areas.filter(func(h: Array) -> bool: return h[0] >= from and (h[4] as AttackInfo).source == LEMURE)
	var felt_ok: bool = not later.is_empty()
	for h: Array in later:
		var felt: Array = _reported.filter(func(r: Array) -> bool: return (r[0] == h[5] or r[0] == h[5] + 1) and _near(r[2], damage) and (r[1] as Vector2).distance_to(h[2]) <= radius + ENEMY_RADIUS + 0.01)
		felt_ok = felt_ok and felt.size() >= 1
	_check(group, "coi nemici vicini l'orda toglie %.2f a chi è nel cerchio" % damage, felt_ok, "%d cerchi" % later.size())


# --- Le carte nuove --------------------------------------------------------------

func _test_cards(spark: int, storm: int) -> void:
	var group: String = "carte"
	var progression: ProgressionConfig = load("res://data/config/progression.tres") as ProgressionConfig
	var longer: CardData = CardData.technique_card(load("res://data/moves/lightning/quick_charge.tres") as TechniqueData, &"duration", 1.5, 0.0, "Scintilla lunga")
	var thick: CardData = CardData.technique_card(load("res://data/moves/lightning/thunderhead.tres") as TechniqueData, &"hits", 1.0, 5.0, "Temporale fitto")
	# Le carte di tecnica sono state tolte col passo M8 (arrivano i potenziamenti, M9):
	# queste due sono fatte dal codice e passano per la stessa strada.
	_check(group, "nessuna carta di tecnica fra le carte del level-up (%s e %s sono di prova)" % [longer.display_name, thick.display_name], progression.cards.all(func(c: CardData) -> bool: return c.kind != CardData.Kind.TECHNIQUE), "")
	_check(group, "%s è di Quick Charge, %s di Thunderhead" % [longer.display_name, thick.display_name], longer.technique == _techniques[spark].source_file() and thick.technique == _techniques[storm].source_file(), "")
	var duration_before: float = _techniques[spark].duration
	var hits_before: int = _techniques[storm].hits
	squad.on_card_applied(longer)
	squad.on_card_applied(thick)
	_check(group, "%s: Quick Charge dura %.1f → %.1f s" % [longer.display_name, duration_before, duration_before * longer.multiplier], _near(_techniques[spark].duration, duration_before * longer.multiplier), "%.2f" % _techniques[spark].duration)
	_check(group, "%s: fulmini di Thunderhead %d → %d" % [thick.display_name, hits_before, hits_before + int(thick.add)], _techniques[storm].hits == hits_before + int(thick.add), "%d" % _techniques[storm].hits)


# --- Segnali registrati --------------------------------------------------------

func _on_techniques(techniques: Array[TechniqueData], _owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_techniques = techniques
	_owner_slots = owner_slots


func _on_enemies_hit(positions: PackedVector2Array, amounts: PackedFloat32Array, _colors: PackedColorArray, _weak: PackedByteArray) -> void:
	var frame: int = Engine.get_process_frames()
	for k: int in positions.size():
		_reported.append([frame, positions[k], amounts[k]])
	# Si tengono solo i numeri recenti.
	if _reported.size() > 20000:
		_reported = _reported.slice(10000)


# --- Aiuti -----------------------------------------------------------------------

func _check(group: String, what: String, ok: bool, detail: String) -> void:
	_checks += 1
	print("  [%s] %s: %s (%s)" % ["ok" if ok else "NO", group, what, detail])
	if not ok:
		_failures.append("%s: %s (%s)" % [group, what, detail])


func _lemure_world() -> Vector2:
	return squad._world_positions[LEMURE]


# Il moltiplicatore della statistica stat dei tre mostri, adesso.
func _stats(stat: MonsterData.Stat) -> Array:
	return [squad._stat_multiplier(LEMURE, stat), squad._stat_multiplier(FURETTO, stat), squad._stat_multiplier(TALPA, stat)]


func _same_stats(a: Array, b: Array) -> bool:
	for k: int in a.size():
		if not _near(a[k], b[k]):
			return false
	return true


# Ferma tutti i nemici: uno stordimento senza autore, senza danno né segno.
func _freeze() -> void:
	var hold: AttackInfo = AttackInfo.new(0.0, null, false)
	hold.leaves_mark = false
	hold.stun_seconds = FREEZE_SECONDS
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _tamer_pos, _tamer_pos, 1000.0, hold)


# Aspetta che entro radius da point ci siano almeno count nemici.
func _wait_crowd_around(point: Vector2, radius: float, count: int) -> void:
	var waited: float = 0.0
	while waited < WAIT_LIMIT and _enemies_within(point, radius).size() < count:
		await _wait(0.1)
		waited += 0.1


# I punti dei nemici entro radius da point (come li cerca la squadra).
func _enemies_within(point: Vector2, radius: float) -> PackedVector2Array:
	var found: PackedVector2Array = PackedVector2Array()
	var skip: float = 0.0
	while found.size() < 500:
		var enemy: Vector2 = horde.nearest_enemy_position(point, radius, skip)
		if not enemy.is_finite():
			break
		found.append(enemy)
		skip = point.distance_to(enemy) + 0.0001
	return found


# Toglie tutti i nemici (un colpo enorme senza autore attorno al domatore).
func _kill_all() -> void:
	var kill: AttackInfo = AttackInfo.new(KILL_DAMAGE, null, false)
	kill.leaves_mark = false
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _tamer_pos, _tamer_pos, 1000.0, kill)


func _near(value: float, expected: float) -> bool:
	return absf(value - expected) <= NUMBER_TOLERANCE * maxf(absf(expected), 0.0001)


func _wait(seconds: float) -> void:
	var end: float = _time + seconds
	while _time < end:
		await get_tree().process_frame


# Per non aspettare la ricarica: la tecnica torna pronta subito (la lancia
# comunque la squadra, dalla coda).
func _ready_now(slot: int) -> void:
	if slot >= 0 and slot < squad._cooldown_left.size():
		squad._cooldown_left[slot] = 0.0


# Aspetta che i mostri dati non abbiano tecniche in coda e non stiano scattando.
func _wait_free(members: Array) -> void:
	var waited: float = 0.0
	while waited < WAIT_LIMIT:
		var free: bool = true
		for m: int in members:
			if squad._held[m] == 1:
				free = false
		if free:
			return
		await get_tree().process_frame
		waited += get_process_delta_time()


# Lancio senza mira: in coda a Focus chiuso, così parte subito.
func _cast(slot: int) -> void:
	var origin: Vector2 = squad._world_positions[_owner_slots[slot]]
	_launches.erase(slot)
	squad.on_technique_confirmed(slot, origin, origin)


# Lo slot della mossa move (il file) del mostro m (-1 se non ce l'ha).
func _slot_of_move(m: int, move: TechniqueData) -> int:
	for slot: int in mini(_owner_slots.size(), _techniques.size()):
		if _owner_slots[slot] == m and _techniques[slot].source_file() == move:
			return slot
	return -1


# Se il mostro m ha nei suoi posti proprio le mosse expected (i file), in
# quest'ordine e nessun'altra.
func _has_moves(m: int, expected: Array[TechniqueData]) -> bool:
	var moves: Array[TechniqueData] = []
	for slot: int in mini(_owner_slots.size(), _techniques.size()):
		if _owner_slots[slot] == m:
			moves.append(_techniques[slot].source_file())
	return moves == expected


# Le mosse del mostro m, in parole (per i controlli).
func _moves_text(m: int) -> String:
	var names: PackedStringArray = PackedStringArray()
	for slot: int in mini(_owner_slots.size(), _techniques.size()):
		if _owner_slots[slot] == m:
			names.append(_techniques[slot].display_name)
	return ", ".join(names) if not names.is_empty() else "nessuna"


# I nomi delle mosse expected, per la frase del controllo.
func _names_of(expected: Array[TechniqueData]) -> String:
	var names: PackedStringArray = PackedStringArray()
	for move: TechniqueData in expected:
		names.append(move.display_name)
	return ", ".join(names)
