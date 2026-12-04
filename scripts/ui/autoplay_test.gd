extends Node
## Scena di prova che gioca da sola una partita vera, per i video generali.
## Apre la scena di gioco (scenes/main.tscn) e preme i tasti e fa i clic come
## farebbe il giocatore (Input.parse_input_event e push_input, nessun numero
## del gioco cambiato):
## - sceglie squadra e classe nella schermata di scelta (tasti 1-8, Z X C, Invio);
## - ogni tanto apre il Focus (Spazio), per ogni mostro sceglie una tecnica
##   pronta (la più nuova) cliccando sulla ruota e la mira sui nemici, poi
##   chiude il Focus e la coda parte;
## - lancia l'All-Out (Q) quando è pieno;
## - sceglie sempre la prima carta del level-up e la prima passiva
##   dell'evoluzione (tasto 1), dopo averle lasciate a schermo un attimo;
## - il domatore cammina un po' (WASD): va a prendere i frammenti a terra,
##   altrimenti gira piano attorno al centro.
## Solo in questa prova: il domatore non muore (quando scende sotto metà vita
## viene curato del tutto, con la stessa cura che usano le tecniche).
##
## Opzioni da riga di comando (dopo "--"):
##   --squad=scintillo,gocciolo,ciottolo   i 3 mostri: nome di uno stadio o del
##                                         file (furetto, medusa, talpa, ...)
##   --class=stratega                      specialista, stratega o cacciatore
##   --fast-levels[=4]                     ogni tot secondi di gioco ogni mostro
##                                         prende l'esperienza di un livello
##                                         (come la carta "Lezione", ma intera),
##                                         così si vedono gli stadi 2 e 3
##   --focus-every=7                       secondi fra un Focus e l'altro
##   --crowd=150                           se i nemici vivi sono meno di così,
##                                         preme F2 (il tasto di debug che
##                                         aggiunge nemici): nel primo minuto di
##                                         una run vera i nemici sono pochi
##   --mortal                              il domatore può morire
##   --seconds=90 --quit-at-end            si chiude da sola dopo tanti secondi
## Nel pannello Output scrive cosa fa, col secondo: "[autoplay 23.4 s] ...".

## Numeri della sola prova (non del gioco).
const DEFAULT_SQUAD: PackedStringArray = ["furetto", "medusa", "talpa"]
const DEFAULT_CLASS: String = "stratega"
## Secondi di gioco fra un livello regalato e l'altro, con --fast-levels.
const FAST_LEVEL_SECONDS: float = 4.0
## Secondi fra un Focus e l'altro (se c'è Focus e una tecnica pronta).
const FOCUS_EVERY: float = 7.0
const DEFAULT_SECONDS: float = 90.0
## Quanto restano a schermo le schermate prima della scelta (secondi reali).
const CARD_SHOW_SECONDS: float = 0.9
const EVOLUTION_SHOW_SECONDS: float = 1.8
## Pause fra un passo e l'altro dentro il Focus, perché nel video si veda.
const STEP_SECONDS: float = 0.3
## Con --crowd, secondi fra un F2 e l'altro.
const CROWD_EVERY: float = 3.0
## Sotto questa quota di vita il domatore viene curato (solo in questa prova).
const HEAL_BELOW: float = 0.5
## Il domatore va a prendere i frammenti entro questa distanza.
const PICKUP_REACH: float = 14.0
## Giro lento attorno al centro quando non ci sono frammenti.
const WANDER_RADIUS: float = 4.0
const WANDER_SPEED: float = 0.25  # radianti al secondo
## Dove si può cliccare per mirare (pixel di 1920x1080): a sinistra c'è il
## pannello di debug e in basso le caselle dell'HUD, che si prenderebbero il clic.
const AIM_SCREEN_MIN: Vector2 = Vector2(500.0, 120.0)
const AIM_SCREEN_MAX: Vector2 = Vector2(1840.0, 780.0)

@onready var _time: TimeSystem = $Main/TimeSystem
@onready var _tamer: Tamer = $Main/Tamer
@onready var _horde: Horde = $Main/Horde
@onready var _elite_attacks: EliteAttacks = $Main/EliteAttacks
@onready var _squad: Squad = $Main/Squad
@onready var _all_out: AllOutSystem = $Main/AllOutSystem
@onready var _progression: ProgressionSystem = $Main/ProgressionSystem
@onready var _levels: MonsterLevels = $Main/MonsterLevels
@onready var _evolution: EvolutionSystem = $Main/EvolutionSystem
@onready var _pickups: Pickups = $Main/Pickups
@onready var _wheel: TechniqueWheel = $Main/TechniqueWheel
@onready var _run: RunSystem = $Main/RunSystem
@onready var _select: SquadSelect = $Main/SquadSelect

var _squad_names: PackedStringArray = DEFAULT_SQUAD
var _class_name: String = DEFAULT_CLASS
var _fast_levels: float = 0.0  # 0 = spento
var _focus_every: float = FOCUS_EVERY
var _mortal: bool = false
var _crowd: int = 0  # 0 = spento
var _seconds: float = DEFAULT_SECONDS
var _quit_at_end: bool = false

var _elapsed: float = 0.0  # secondi reali dall'avvio
var _run_clock: float = 0.0
var _started: bool = false
var _sim_speed: float = 0.0
var _focus: float = 0.0
var _focus_active: bool = false
var _charge: float = 0.0
var _charge_max: float = 1.0
var _level_up_open: bool = false
var _evolution_open: bool = false
var _run_over: bool = false
var _techniques: Array[TechniqueData] = []
var _owner_slots: PackedInt32Array = PackedInt32Array()
var _cooldowns: PackedFloat32Array = PackedFloat32Array()
var _queue: PackedInt32Array = PackedInt32Array()
var _positions: PackedVector2Array = PackedVector2Array()
var _names: PackedStringArray = PackedStringArray()
var _densest: Vector2 = Vector2.ZERO
var _has_enemies: bool = false
var _items: PackedVector2Array = PackedVector2Array()
var _tamer_pos: Vector2 = Vector2.ZERO
var _held: Dictionary = {}  # tasto -> premuto
var _busy: bool = false  # dentro il Focus o una schermata
# Il primo Focus arriva poco dopo l'inizio.
var _since_focus: float = FOCUS_EVERY - 3.0
var _fast_clock: float = 0.0
var _crowd_clock: float = CROWD_EVERY
var _enemy_count: int = 0
var _crowd_presses: int = 0
var _wander_angle: float = 0.0
# Il resoconto finale.
var _focus_count: int = 0
var _queued_count: int = 0
var _all_out_count: int = 0
var _cards_count: int = 0
var _heals: int = 0
var _evolutions: PackedStringArray = PackedStringArray()
var _monster_level: Dictionary = {}


func _ready() -> void:
	_read_args()
	# I sistemi della scena di gioco sono già pronti e hanno già mandato i
	# primi segnali: i valori di partenza si leggono una volta qui.
	_sim_speed = _time.sim_speed
	_focus = _time.focus
	_charge = _all_out.charge
	_charge_max = _all_out.config.charge_max
	_time.sim_speed_changed.connect(func(speed: float) -> void: _sim_speed = speed)
	_time.focus_changed.connect(func(active: bool) -> void: _focus_active = active)
	_time.focus_amount_changed.connect(func(amount: float, _maximum: float) -> void: _focus = amount)
	_all_out.charge_changed.connect(func(charge: float, maximum: float, _m: float) -> void:
		_charge = charge
		_charge_max = maximum)
	_all_out.all_out_hit.connect(_on_all_out_hit)
	_progression.level_up_changed.connect(func(active: bool) -> void: _level_up_open = active)
	_evolution.evolution_changed.connect(func(active: bool) -> void: _evolution_open = active)
	_evolution.evolved.connect(_on_evolved)
	_levels.level_changed.connect(_on_monster_level_changed)
	_squad.techniques_ready.connect(_on_techniques)
	_squad.techniques_changed.connect(_on_techniques)
	_squad.technique_cooldowns_changed.connect(func(left: PackedFloat32Array) -> void: _cooldowns = left)
	_squad.technique_queue_changed.connect(func(slots: PackedInt32Array) -> void: _queue = slots)
	_squad.monster_positions_changed.connect(func(positions: PackedVector2Array) -> void: _positions = positions)
	_squad.monster_names_changed.connect(func(names: PackedStringArray) -> void: _names = names)
	_horde.threat_updated.connect(_on_threat_updated)
	_horde.enemy_count_changed.connect(func(count: int) -> void: _enemy_count = count)
	_pickups.items_changed.connect(func(positions: PackedVector2Array, _m: PackedInt32Array) -> void: _items = positions)
	_tamer.position_changed.connect(func(p: Vector3) -> void: _tamer_pos = Vector2(p.x, p.z))
	_tamer.hp_changed.connect(_on_hp_changed)
	_run.run_clock_changed.connect(func(elapsed: float, _d: float) -> void: _run_clock = elapsed)
	_run.run_ended.connect(_on_run_ended)
	# Élite: quando è annunciato, quando arriva e quando va a terra.
	_run.elite_announced.connect(func(kind: EnemyData, seconds: float) -> void: _log("élite annunciato: %s, tra %.1f s" % [kind.display_name, seconds]))
	_run.elite_requested.connect(func(kind: EnemyData) -> void: _log("élite arrivato: %s a %.1f s di run" % [kind.display_name, _run_clock]))
	_horde.elite_knocked_down.connect(func(id: int, _p: Vector2) -> void: _log("élite %d a terra (Squilibrio pieno)" % id))
	_horde.elite_defeated.connect(func(id: int, _p: Vector2, kind: EnemyData, source: int, seconds: float) -> void:
		_log("élite %d sconfitto (%s), colpo finale di %d, resta a terra %.0f s" % [id, kind.display_name, source, seconds]))
	_horde.elite_removed.connect(func(id: int, _p: Vector2) -> void: _log("élite %d sparito" % id))
	# Attacchi degli élite: l'area segnata, poi il colpo (preso o schivato).
	_elite_attacks.attack_telegraphed.connect(func(_attack: int, id: int, technique: TechniqueData, _s: TechniqueData.Shape, _a: PackedVector2Array, _b: PackedVector2Array, _z: float, seconds: float) -> void:
		_log("élite %d: %s segnato a terra per %.1f s" % [id, technique.display_name, seconds]))
	_elite_attacks.attack_landed.connect(func(_attack: int, id: int, technique: TechniqueData, _s: TechniqueData.Shape, _a: PackedVector2Array, _b: PackedVector2Array, _z: float, _c: Color, hit: bool) -> void:
		_log("élite %d: %s %s" % [id, technique.display_name, "ha preso il domatore" if hit else "a vuoto"]))
	_log("squadra %s, classe %s, livelli veloci %s, Focus ogni %.0f s, nemici %s, %s" % [
		", ".join(_squad_names), _class_name,
		("ogni %.1f s" % _fast_levels) if _fast_levels > 0.0 else "no", _focus_every,
		("almeno %d (F2)" % _crowd) if _crowd > 0 else "della run",
		"mortale" if _mortal else "immortale (solo in questa prova)"])
	_play.call_deferred()


func _read_args() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--squad="):
			_squad_names = arg.trim_prefix("--squad=").to_lower().split(",", false)
		elif arg.begins_with("--class="):
			_class_name = arg.trim_prefix("--class=").to_lower()
		elif arg == "--fast-levels":
			_fast_levels = FAST_LEVEL_SECONDS
		elif arg.begins_with("--fast-levels="):
			_fast_levels = maxf(arg.trim_prefix("--fast-levels=").to_float(), 0.5)
		elif arg.begins_with("--focus-every="):
			_focus_every = maxf(arg.trim_prefix("--focus-every=").to_float(), 1.0)
		elif arg.begins_with("--crowd="):
			_crowd = maxi(arg.trim_prefix("--crowd=").to_int(), 0)
		elif arg == "--mortal":
			_mortal = true
		elif arg.begins_with("--seconds="):
			_seconds = maxf(arg.trim_prefix("--seconds=").to_float(), 1.0)
		elif arg == "--quit-at-end":
			_quit_at_end = true


func _process(delta: float) -> void:
	_elapsed += delta
	if _quit_at_end and _elapsed >= _seconds:
		_finish()
		return
	if not _started or _run_over:
		return
	var running: bool = _sim_speed > 0.0 and not _focus_active
	if running:
		_since_focus += delta
		if _fast_levels > 0.0:
			_fast_clock += delta
			if _fast_clock >= _fast_levels:
				_fast_clock -= _fast_levels
				_give_levels()
		_crowd_clock += delta
		if _crowd > 0 and not _busy and _enemy_count < _crowd and _crowd_clock >= CROWD_EVERY:
			_crowd_clock = 0.0
			_crowd_presses += 1
			_tap(KEY_F2)
	_walk(delta, running and not _busy)


# --- La partita -----------------------------------------------------------------

func _play() -> void:
	await _wait(1.0)
	await _choose_squad()
	_started = true
	while not _run_over:
		await _wait(0.1)
		if _level_up_open or _evolution_open:
			await _handle_screens()
		elif _charge >= _charge_max and not _focus_active and _sim_speed > 0.0:
			_release_moves()
			await _key(KEY_Q)
		elif _since_focus >= _focus_every and _sim_speed > 0.0 and _can_queue_something():
			await _focus_round()


func _choose_squad() -> void:
	var roster: RosterData = _select.roster
	var picked: Array[int] = []
	for wanted: String in _squad_names:
		var index: int = _roster_index(roster, wanted.strip_edges())
		if index == -1:
			push_warning("Autoplay: mostro '%s' non trovato nel roster" % wanted)
		elif not picked.has(index):
			picked.append(index)
	# Se ne mancano, i primi del roster.
	var k: int = 0
	while picked.size() < roster.squad_size and k < roster.monsters.size():
		if not picked.has(k):
			picked.append(k)
		k += 1
	for index: int in picked:
		await _key(KEY_1 + index)
		await _wait(0.35)
	var class_index: int = 0
	for c: int in roster.classes.size():
		var data: ClassData = roster.classes[c]
		if data.display_name.to_lower() == _class_name or data.resource_path.get_file().get_basename() == _class_name:
			class_index = c
	await _key([KEY_Z, KEY_X, KEY_C][class_index])
	await _wait(0.8)
	await _key(KEY_ENTER)
	var chosen: PackedStringArray = PackedStringArray()
	for index: int in picked:
		chosen.append(roster.monsters[index].name_at(0))
	_log("scelti %s, classe %s" % [", ".join(chosen), roster.classes[class_index].display_name])


# Il mostro del roster che si chiama così (un suo stadio, o il nome del file).
func _roster_index(roster: RosterData, wanted: String) -> int:
	for k: int in roster.monsters.size():
		var data: MonsterData = roster.monsters[k]
		if data.resource_path.get_file().get_basename().begins_with(wanted):
			return k
		for stage: int in data.stages.size():
			if data.name_at(stage).to_lower() == wanted:
				return k
	return -1


# Carte del level-up e passive dell'evoluzione: un attimo a schermo, poi la prima.
func _handle_screens() -> void:
	_busy = true
	_release_moves()
	while _level_up_open or _evolution_open:
		if _evolution_open:
			await _wait(EVOLUTION_SHOW_SECONDS)
			if _evolution_open:
				await _key(KEY_1)
		elif _level_up_open:
			await _wait(CARD_SHOW_SECONDS)
			if _level_up_open:
				_cards_count += 1
				await _key(KEY_1)
		await _wait(0.2)
	_busy = false


# Un Focus: per ogni mostro la tecnica pronta più nuova, mirata sui nemici.
func _focus_round() -> void:
	_busy = true
	_release_moves()
	await _wait(0.1)
	await _key(KEY_SPACE)
	await _wait(STEP_SECONDS)
	if not _focus_active:
		_busy = false
		return
	_focus_count += 1
	_since_focus = 0.0
	_log("Focus n. %d aperto" % _focus_count)
	var queued: PackedStringArray = PackedStringArray()
	# Si parte ogni volta da un mostro diverso: col Focus che basta per una o
	# due tecniche, così tocca a tutti.
	var count: int = _monster_count()
	for step: int in count:
		var monster: int = (_focus_count - 1 + step) % count
		if _level_up_open or _evolution_open:
			await _handle_screens()
			_busy = true
		if _focus < _time.config.focus_cost_per_technique or not _focus_active:
			break
		await _key(KEY_1 + monster)
		await _wait(STEP_SECONDS)
		var shown: Dictionary = _wheel.shown()
		if shown["level"] != "techniques":
			continue
		var available: Array = shown["available"]
		var pick: int = -1
		for j: int in range(available.size() - 1, -1, -1):
			if available[j]:
				pick = j
				break
		if pick == -1:
			queued.append("%s: niente (%s)" % [_name_of(monster), ", ".join(shown["status"])])
			continue
		var slot: int = _slots_of(monster)[pick]
		await _click(_wheel.sector_center(pick))
		await _wait(STEP_SECONDS)
		if _wheel.shown()["level"] != "aiming":
			continue
		var before: int = _queue.size()
		var aim: Vector2 = _aim_screen_point(slot)
		await _move_mouse(aim)
		await _wait(STEP_SECONDS)
		await _click(aim)
		await _wait(STEP_SECONDS)
		if _queue.size() > before:
			_queued_count += 1
			queued.append("%s: %s" % [_name_of(monster), _techniques[slot].display_name])
		elif _wheel.shown()["level"] == "aiming":
			# Il clic non è arrivato alla mira: si torna indietro.
			queued.append("%s: mira non confermata in %s" % [_name_of(monster), aim])
			await _click(aim, MOUSE_BUTTON_RIGHT)
	if _focus_active:
		await _key(KEY_SPACE)
	_log("Focus n. %d chiuso: %s" % [_focus_count, ", ".join(queued) if not queued.is_empty() else "niente in coda"])
	_busy = false


# C'è almeno una tecnica pronta e abbastanza Focus per pagarla?
func _can_queue_something() -> bool:
	if _focus < _time.config.focus_cost_per_technique:
		return false
	for slot: int in _techniques.size():
		if slot >= _cooldowns.size() or _cooldowns[slot] <= 0.0:
			return true
	return false


# Il punto dello schermo dove mirare la tecnica slot: il gruppo più fitto se
# è a tiro, altrimenti il nemico più vicino al mostro.
func _aim_screen_point(slot: int) -> Vector2:
	var technique: TechniqueData = _techniques[slot]
	var monster: int = _owner_slots[slot]
	var from: Vector2 = _positions[monster] if monster < _positions.size() else _tamer_pos
	# Il gruppo più fitto a schermo (può non esserci: NO_ENEMY, infinito).
	var target: Vector2 = _densest if _has_enemies and is_finite(_densest.x) else from + Vector2(3.0, 0.0)
	var reach: float = technique.attack_range + technique.radius
	if technique.shape == TechniqueData.Shape.NO_AIM:
		target = from
	elif from.distance_to(target) > reach:
		var nearest: Vector2 = _horde.nearest_enemy_position(from, maxf(reach, 6.0))
		if is_finite(nearest.x):
			target = nearest
	var camera: Camera3D = get_viewport().get_camera_3d()
	var on_screen: Vector2 = camera.unproject_position(Vector3(target.x, 0.0, target.y))
	if not on_screen.is_finite():
		on_screen = (AIM_SCREEN_MIN + AIM_SCREEN_MAX) * 0.5
	return on_screen.clamp(AIM_SCREEN_MIN, AIM_SCREEN_MAX)


# --- Il domatore ------------------------------------------------------------------

# Va verso il frammento più vicino, altrimenti gira piano attorno al centro.
func _walk(delta: float, can_move: bool) -> void:
	if not can_move:
		_release_moves()
		return
	var goal: Vector2 = Vector2.ZERO
	var best: float = PICKUP_REACH
	var found: bool = false
	for item: Vector2 in _items:
		var d: float = item.distance_to(_tamer_pos)
		if d < best:
			best = d
			goal = item
			found = true
	if not found:
		_wander_angle += WANDER_SPEED * delta
		goal = Vector2(cos(_wander_angle), sin(_wander_angle)) * WANDER_RADIUS
	var to_goal: Vector2 = goal - _tamer_pos
	_hold_key(KEY_D, to_goal.x > 0.3)
	_hold_key(KEY_A, to_goal.x < -0.3)
	_hold_key(KEY_S, to_goal.y > 0.3)
	_hold_key(KEY_W, to_goal.y < -0.3)


func _hold_key(code: Key, pressed: bool) -> void:
	if _held.get(code, false) == pressed:
		return
	_held[code] = pressed
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)


func _release_moves() -> void:
	for code: Key in [KEY_W, KEY_A, KEY_S, KEY_D]:
		_hold_key(code, false)


# --- Segnali ------------------------------------------------------------------------

func _on_techniques(techniques: Array[TechniqueData], _owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_techniques = techniques
	_owner_slots = owner_slots


func _on_threat_updated(has_enemies: bool, _nearest: Vector2, _sides: PackedInt32Array, _strongest: Vector2, densest: Vector2) -> void:
	_has_enemies = has_enemies
	_densest = densest


# Solo in questa prova: sotto metà vita il domatore torna pieno.
func _on_hp_changed(hp: int, max_hp: int) -> void:
	if _mortal or not _started or hp <= 0:
		return
	if float(hp) < float(max_hp) * HEAL_BELOW:
		_heals += 1
		_tamer.on_heal_requested.call_deferred(1.0)


func _on_monster_level_changed(monster: int, level: int, _xp: float, _needed: float) -> void:
	if _monster_level.get(monster, 1) != level and _started:
		_log("%s al livello %d" % [_name_of(monster), level])
	_monster_level[monster] = level


func _on_evolved(_monster: int, stage: int, old_name: String, new_name: String, how: String) -> void:
	var line: String = "%s -> %s (stadio %d, %s)" % [old_name, new_name, stage + 1, how]
	_evolutions.append("%s a %.1f s" % [line, _elapsed])
	_log("EVOLUZIONE " + line)


func _on_all_out_hit() -> void:
	_all_out_count += 1
	_log("All-Out n. %d" % _all_out_count)


func _on_run_ended(survived: bool, elapsed: float) -> void:
	_run_over = true
	_release_moves()
	_log("run finita: %s a %.1f s di run" % ["sopravvissuto" if survived else "sconfitto", elapsed])


# Con --fast-levels: ogni mostro prende l'esperienza di un livello intero.
func _give_levels() -> void:
	for monster: int in _monster_count():
		_levels.add_xp(monster, _levels.needed_for(_levels.level_of(monster)))


# --- Aiuti --------------------------------------------------------------------------

func _monster_count() -> int:
	var count: int = 0
	for who: int in _owner_slots:
		count = maxi(count, who + 1)
	return count


func _slots_of(monster: int) -> PackedInt32Array:
	var slots: PackedInt32Array = PackedInt32Array()
	for slot: int in _owner_slots.size():
		if _owner_slots[slot] == monster:
			slots.append(slot)
	return slots


func _name_of(monster: int) -> String:
	return _names[monster] if monster < _names.size() else "mostro %d" % (monster + 1)


func _finish() -> void:
	set_process(false)
	var levels: PackedStringArray = PackedStringArray()
	for monster: int in _monster_count():
		levels.append("%s liv. %d" % [_name_of(monster), _monster_level.get(monster, 1)])
	_log("FINE dopo %.1f s (run %.1f s): Focus %d, tecniche in coda %d, All-Out %d, carte %d, cure del domatore %d, F2 %d" % [
		_elapsed, _run_clock, _focus_count, _queued_count, _all_out_count, _cards_count, _heals, _crowd_presses])
	_log("mostri: %s" % ", ".join(levels))
	_log("evoluzioni: %s" % ("; ".join(_evolutions) if not _evolutions.is_empty() else "nessuna"))
	get_tree().quit()


func _log(text: String) -> void:
	print("[autoplay %.1f s] %s" % [_elapsed, text])


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)


# Un tasto premuto e lasciato subito, senza aspettare (si può usare in _process).
func _tap(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)


func _move_mouse(at: Vector2) -> void:
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	get_viewport().push_input(motion, true)
	await _frames(1)


func _click(at: Vector2, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	await _move_mouse(at)
	for pressed: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = button
		event.pressed = pressed
		event.position = at
		event.global_position = at
		get_viewport().push_input(event, true)
		await _frames(2)


func _frames(count: int) -> void:
	for k: int in count:
		await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
