class_name ZonesErrands
extends Node
## Le attività sparse per la brughiera (docs/PIANO_ZONE.md, pezzo C4): il branco inseguito,
## l'élite che vaga, la vena della tana, la pietra che dorme. Qui ci sono regole e orologi
## (secondi di gioco) e le chiamate, una alla volta; le guardie le tiene ZonesWar, il branco
## ZonesPack, élite e reazione della pietra l'orda; disegnano ZonesErrandView e ZonesErrandHud.

signal told(what: String, more: String, color: Color)
## Quali sono finite (1), dove sono adesso, e quella che chiama (-1 = nessuna).
signal states_changed(done: PackedByteArray)
signal spots_changed(spots: PackedVector2Array)
signal call_changed(errand: int)
signal finished(errand: int)
## Mentre si mira a una vena o a una pietra: cosa farebbe la mossa ("" = niente).
signal aim_told(at: Vector2, text: String, good: bool)
signal vein_struck(errand: int, hits: int, most: int)

## Per ZonesWar: il gruppo di guardia si sposta, o non serve più.
signal guard_moved(errand: int, center: Vector2)
signal guards_dismissed(errand: int)
## Per l'orda: l'élite vagante (ZonesHorde) e la pietra.
signal roamer_wanted(errand: int, kind: EnemyData, at: Vector2, life: float, share: float)
signal roamer_moved(errand: int, center: Vector2, hunts: bool)
signal roamer_worn(errand: int, share: float)
signal stone_woken(at: Vector2, radius: float, element: TypeData, attack: AttackInfo)
## Per ZonesPack: il branco c'è, dove corre, è salvo.
signal pack_wanted(errand: int, monster: MonsterData, at: Vector2)
signal pack_led(errand: int, at: Vector2)
signal pack_freed(errand: int)
## Per il boss: quanta vita gli resta, e con gli occhi spezzati quanto più a lungo avvisa e quanto è più debole lo speciale.
signal heart_broken(life: float)
signal eyes_broken(ease_more: float)
## Le altre vene: a cosa non resiste più, niente terzo attacco, un turno di sonno.
signal shell_broken(element: TypeData)
signal rage_broken
signal sleep_broken
## Una vena qualunque (per la conferma della tana).
signal vein_broken(called: String)
## Un élite vagante del quarto infestato: livelli a tutta la squadra.
signal levels_shared(levels: float)
signal strike_shown(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, color: Color, vfx: TechniqueData.Vfx, sheet: VfxSheet)
signal sound_wanted(sound: SoundData)
signal shaken(amount: float)

@export var config: ZonesConfig
@export var chart: TypeChart
@export var hit_sound: SoundData
@export var break_sound: SoundData

const TELL_EVERY: float = 0.25
## Una chiamata è raccolta quando ci si avvicina tanto.
const CALL_REACHED: float = 24.0
const BRAWL_SHOW_EVERY: float = 0.7
const BRAWL_SHOW_SIZE: float = 1.6
const FREE_COLOR: Color = Color(0.45, 0.92, 0.55)
const SIDES: PackedStringArray = ["a est", "a sud-est", "a sud", "a sud-ovest", "a ovest", "a nord-ovest", "a nord", "a nord-est"]


# Come sta un'attività.
class Task:
	var errand: ZonesErrandData
	var is_done: bool = false
	var is_alerted: bool = false
	var center: Vector2 = Vector2.ZERO
	# Il branco: a che punto del cerchio è.
	var angle: float = 0.0
	# L'élite: verso quale posto va, quanta vita ha, se è in campo, la tregua dopo una zuffa.
	var stop: int = 0
	var step: int = 1
	var life: float = 1.0
	var is_out: bool = false
	var rest: float = 0.0
	# La vena.
	var hits: int = 0


var _tasks: Array[Task] = []
var _techniques: Array[TechniqueData] = []
var _started: bool = false
var _sim_speed: float = 1.0
var _tamer: Vector2 = Vector2.ZERO
var _inside: bool = false
var _freed: int = 0
var _tell_left: float = 0.0
var _call: int = -1
var _call_left: float = 0.0
var _next_call: float = 0.0
var _called: Dictionary[int, bool] = {}
var _fits: Dictionary[int, bool] = {}
var _event: bool = false
var _brawling: bool = false
var _brawl_show: float = 0.0
# Partendo da soli: finché c'è una prima creatura gli élite vaganti non si muovono.
var _roamers_held: bool = false
# Le pietre del quarto infestato scoppiano ancora: quale, con cosa, e fra quanto.
var _again: Array[Array] = []


func _process(delta: float) -> void:
	if not _started or _sim_speed <= 0.0:
		return
	var sim_delta: float = delta * _sim_speed
	var elites: Array[int] = []
	for k: int in _tasks.size():
		if _tasks[k].is_done:
			continue
		match _tasks[k].errand.kind:
			ZonesErrandData.Kind.PACK:
				_run_pack(k, sim_delta)
			ZonesErrandData.Kind.ELITE:
				elites.append(k)
	_walk_elites(elites, sim_delta)
	_burst_again(sim_delta)
	_update_call(sim_delta)
	_tell_left -= sim_delta
	if _tell_left <= 0.0:
		_tell_left = TELL_EVERY
		spots_changed.emit(spots())


## Dove sono adesso, una per attività.
func spots() -> PackedVector2Array:
	var found: PackedVector2Array = PackedVector2Array()
	for task: Task in _tasks:
		found.append(task.center)
	return found


func is_done(errand: int) -> bool:
	return _tasks[errand].is_done


## Quale chiama adesso (-1 = nessuna).
func calling() -> int:
	return _call


## La vita di un élite vagante, come parte della sua (per le prove).
func life_of(errand: int) -> float:
	return _tasks[errand].life


# --- Collegamenti -----------------------------------------------------------------------

func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn
	_tasks.clear()
	for errand: ZonesErrandData in config.errands:
		var task: Task = Task.new()
		task.errand = errand
		task.center = errand.at
		task.stop = mini(1, errand.stops.size() - 1)
		_tasks.append(task)
	_next_call = config.call_first
	_tell_states()
	spots_changed.emit(spots())


func on_squad_chosen(_monsters: Array[MonsterData]) -> void:
	_started = true
	for k: int in _tasks.size():
		if _tasks[k].errand.kind == ZonesErrandData.Kind.PACK:
			pack_wanted.emit(k, _tasks[k].errand.monster, _tasks[k].errand.at)


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


func on_tamer_position_changed(at: Vector3) -> void:
	_tamer = Vector2(at.x, at.z)


func on_stronghold_entered(_index: int) -> void:
	_inside = true


func on_stronghold_left(_index: int) -> void:
	_inside = false


func on_stronghold_freed(_index: int) -> void:
	_freed += 1


func on_stronghold_retaken(_index: int, _size: int) -> void:
	_freed -= 1


func on_techniques_changed(techniques: Array[TechniqueData], _owners: Array[MonsterData], _slots: PackedInt32Array) -> void:
	_techniques = techniques


func on_run_ended(_survived: bool, _elapsed: float) -> void:
	_stop()


func on_boss_requested(_elapsed: float) -> void:
	_stop()


## Chiusi col gigante: fuori non succede più niente.
func on_arena_entered(_index: int) -> void:
	_stop()


## Da ZonesEvents: durante un evento qui non chiama nessuno.
func on_event_changed(active: bool) -> void:
	_event = active
	if active:
		_end_call()


## Da ZonesFirst.
func on_roamers_held(held: bool) -> void:
	_roamers_held = held


## Da ZonesWar.
func on_guards_alerted(errand: int, active: bool) -> void:
	_tasks[errand].is_alerted = active


func on_guards_changed(errand: int, left: int) -> void:
	var task: Task = _tasks[errand]
	if task.errand.kind == ZonesErrandData.Kind.PACK and not task.is_done and left <= roundi(task.errand.guards * config.pack_left):
		_finish(errand, "Il branco è salvo!", "Ora combatte con te finché cade")
		guards_dismissed.emit(errand)
		pack_freed.emit(errand)


## Dall'orda: l'élite è sparito perché lontano, con questa parte della vita; non è più in
## campo (se non è sparito, è stato battuto).
func on_roamer_left(errand: int, share: float) -> void:
	_tasks[errand].life = minf(_tasks[errand].life, share)
	_tasks[errand].is_out = false


func on_roamer_gone(errand: int) -> void:
	if not _tasks[errand].is_out:
		return
	_tasks[errand].is_out = false
	var is_double: bool = _tasks[errand].errand.is_double
	_finish(errand, "Élite vagante battuto!", "Avvicinati: puoi stringere il patto%s" % (". E un livello a tutta la squadra" if is_double else ""))
	if is_double:
		levels_shared.emit(config.infested_levels)
	guards_dismissed.emit(errand)


## Da ZonesPassages: i passaggi che la squadra sa fare; gli altri non chiamano.
func on_fits_changed(fits: PackedByteArray) -> void:
	_fits.clear()
	for k: int in fits.size():
		if fits[k] == 1:
			_fits[k] = true


## Da ZonesPassages: chi era andato è tornato col premio.
func on_passage_done(errand: int, called: String) -> void:
	if _tasks[errand].is_done:
		return
	_finish(errand, "%s è tornato!" % called, "Ha trovato: %s" % _tasks[errand].errand.gift().to_lower())
	guards_dismissed.emit(errand)
	if _tasks[errand].errand.is_double:
		levels_shared.emit(config.infested_levels)


## Mentre si mira (slot sotto zero = non si mira più).
func on_aim_moved(slot: int, a: Vector2, b: Vector2) -> void:
	var technique: TechniqueData = _techniques[slot] if slot >= 0 and slot < _techniques.size() else null
	var k: int = _touched(technique, a, a, b) if technique != null else -1
	if k < 0:
		aim_told.emit(Vector2.ZERO, "", false)
		return
	var task: Task = _tasks[k]
	if task.errand.kind == ZonesErrandData.Kind.VEIN:
		aim_told.emit(task.center, "Prende la vena: %d su %d" % [task.hits + 1, config.vein_hits], true)
		return
	var reaction: ReactionData = reaction_of(task.errand.element, technique.type)
	aim_told.emit(task.center, "Sveglia la pietra: %s!" % reaction.display_name if reaction != null else "Stesso elemento: non si sveglia", reaction != null)


## Da collegare al segnale shot_landed del Tempo: una mossa che tocca una vena o una pietra.
func on_shot_landed(_slot: int, technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2) -> void:
	if not _started or technique == null:
		return
	var k: int = _touched(technique, origin, a, b)
	if k < 0:
		return
	if _tasks[k].errand.kind == ZonesErrandData.Kind.VEIN:
		_strike_vein(k)
	else:
		_wake_stone(k, technique)


## La reazione fra due elementi (null = nessuna).
func reaction_of(one: TypeData, other: TypeData) -> ReactionData:
	for reaction: ReactionData in chart.reactions:
		if one != other and ((reaction.element_a == one and reaction.element_b == other) or (reaction.element_a == other and reaction.element_b == one)):
			return reaction
	return null


# --- Le quattro attività ------------------------------------------------------------------

# Il branco corre in cerchio con gli inseguitori dietro; se se la prendono col domatore,
# si ferma ad aspettare.
func _run_pack(k: int, sim_delta: float) -> void:
	var task: Task = _tasks[k]
	if not task.is_alerted:
		task.angle = fposmod(task.angle + config.pack_speed / config.pack_circle * sim_delta, TAU)
		guard_moved.emit(k, task.errand.at + Vector2.from_angle(task.angle - deg_to_rad(config.pack_lag)) * config.pack_circle)
	pack_led.emit(k, task.errand.at + Vector2.from_angle(task.angle) * config.pack_circle)


# Gli élite camminano fra i loro posti; due vicini si cercano e si azzuffano.
func _walk_elites(elites: Array[int], sim_delta: float) -> void:
	var one: int = -1
	var other: int = -1
	var best: float = config.brawl_sees if not _roamers_held else -1.0
	for i: int in elites.size():
		_tasks[elites[i]].rest = maxf(_tasks[elites[i]].rest - sim_delta, 0.0)
		for j: int in range(i + 1, elites.size()):
			var far: float = _tasks[elites[i]].center.distance_to(_tasks[elites[j]].center)
			if far < best and _can_brawl(elites[i]) and _can_brawl(elites[j]):
				best = far
				one = elites[i]
				other = elites[j]
	var fights: bool = one >= 0 and best <= config.brawl_near
	if fights != _brawling:
		_brawling = fights
		if fights and _call < 0 and not _event and not _inside and _tamer.distance_to(_tasks[one].center) > CALL_REACHED:
			told.emit("Due élite si azzuffano %s" % side_of(_tamer, _tasks[one].center), "Arriva adesso: sono già feriti", _tasks[one].errand.color)
	if fights:
		_brawl(one, other, sim_delta)
	for k: int in elites:
		var task: Task = _tasks[k]
		if not task.is_alerted and not (fights and (k == one or k == other)):
			if not _roamers_held:
				var goal: Vector2 = task.errand.stops[task.stop]
				if k == one or k == other:
					goal = _tasks[other if k == one else one].center
				task.center = task.center.move_toward(goal, config.march_speed * sim_delta)
				if goal == task.errand.stops[task.stop] and task.center.distance_to(goal) < 0.1:
					_next_stop(task)
			guard_moved.emit(k, task.center)
		if not task.is_out and _tamer.distance_to(task.center) < config.elite_wake:
			task.is_out = true
			roamer_wanted.emit(k, task.errand.elite, task.center, config.guardian_life[mini(_freed, config.guardian_life.size() - 1)], task.life)
		if task.is_out:
			roamer_moved.emit(k, task.center, task.is_alerted)


# Avanti e indietro lungo il giro.
func _next_stop(task: Task) -> void:
	if task.errand.stops.size() < 2:
		return
	if task.stop + task.step < 0 or task.stop + task.step >= task.errand.stops.size():
		task.step = -task.step
	task.stop += task.step


func _can_brawl(k: int) -> bool:
	return not _tasks[k].is_alerted and _tasks[k].rest <= 0.0 and _tasks[k].life > config.brawl_floor


func _brawl(one: int, other: int, sim_delta: float) -> void:
	for k: int in [one, other]:
		_tasks[k].life = maxf(_tasks[k].life - config.brawl_loss * sim_delta, config.brawl_floor)
		if _tasks[k].is_out:
			roamer_worn.emit(k, _tasks[k].life)
	if _tasks[one].life <= config.brawl_floor or _tasks[other].life <= config.brawl_floor:
		for k: int in [one, other]:
			_tasks[k].rest = config.brawl_rest
	_brawl_show -= sim_delta
	if _brawl_show <= 0.0 and _tasks[one].is_out:
		_brawl_show = BRAWL_SHOW_EVERY
		var from: Task = _tasks[one if randf() < 0.5 else other]
		var middle: Vector2 = _tasks[one].center.lerp(_tasks[other].center, randf_range(0.3, 0.7))
		strike_shown.emit(TechniqueData.Shape.CIRCLE, middle, middle, BRAWL_SHOW_SIZE, from.errand.element.color, TechniqueData.Vfx.BURST, null)


func _strike_vein(k: int) -> void:
	var task: Task = _tasks[k]
	task.hits += 1
	vein_struck.emit(k, task.hits, config.vein_hits)
	sound_wanted.emit(hit_sound)
	if task.hits < config.vein_hits:
		return
	var heart: float = config.vein_life * (config.vein_life if task.errand.is_double else 1.0)
	_finish(k, "%s spezzata!" % task.errand.title(), "Il boss perde il %d%% della vita" % roundi((1.0 - heart) * 100.0) if task.errand.vein == ZonesErrandData.Vein.HEART else task.errand.gift())
	guards_dismissed.emit(k)
	strike_shown.emit(TechniqueData.Shape.CIRCLE, task.center, task.center, config.vein_width * 2.5, task.errand.color, TechniqueData.Vfx.SHOCKWAVE, null)
	sound_wanted.emit(break_sound)
	shaken.emit(config.giant_shake.x)
	vein_broken.emit(task.errand.vein_name())
	match task.errand.vein:
		ZonesErrandData.Vein.HEART:
			heart_broken.emit(heart)
		ZonesErrandData.Vein.EYES:
			eyes_broken.emit(config.vein_ease)
		ZonesErrandData.Vein.SHELL:
			shell_broken.emit(task.errand.shell)
		ZonesErrandData.Vein.RAGE:
			rage_broken.emit()
		ZonesErrandData.Vein.SLEEP:
			sleep_broken.emit()
	if task.errand.is_double and task.errand.vein != ZonesErrandData.Vein.HEART:
		heart_broken.emit(config.infested_vein)


func _wake_stone(k: int, technique: TechniqueData) -> void:
	var task: Task = _tasks[k]
	var reaction: ReactionData = reaction_of(task.errand.element, technique.type)
	if reaction == null:
		told.emit("La pietra dorme ancora", "Ci vuole una mossa che non sia di %s" % task.errand.element.display_name, task.errand.shade())
		return
	_finish(k, "%s!" % reaction.display_name, "La pietra si è svegliata: %s e %s" % [task.errand.element.display_name, technique.type.display_name])
	var attack: AttackInfo = AttackInfo.new(config.stone_damage, technique.type, true)
	attack.can_react = true
	if task.errand.is_double:
		_again.append([k, attack, config.infested_again])
	_burst(k, attack)


func _burst_again(sim_delta: float) -> void:
	for n: int in range(_again.size() - 1, -1, -1):
		_again[n][2] -= sim_delta
		if _again[n][2] <= 0.0:
			var item: Array = _again.pop_at(n)
			_burst(item[0], item[1])


func _burst(k: int, attack: AttackInfo) -> void:
	var task: Task = _tasks[k]
	stone_woken.emit(task.center, config.stone_radius, task.errand.element, attack)
	# Fin dove arriva lo dicono le reazioni sui nemici: qui solo lo scoppio della pietra.
	strike_shown.emit(TechniqueData.Shape.CIRCLE, task.center, task.center, config.stone_width * 2.5, attack.attack_type.color, TechniqueData.Vfx.SHOCKWAVE, null)
	sound_wanted.emit(break_sound)
	shaken.emit(config.giant_shake.x)


# La vena o la pietra ancora da finire che questa mossa prende (-1 = nessuna).
func _touched(technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2) -> int:
	for k: int in _tasks.size():
		var task: Task = _tasks[k]
		if task.is_done or not task.errand.kind in [ZonesErrandData.Kind.VEIN, ZonesErrandData.Kind.STONE]:
			continue
		var width: float = config.vein_width if task.errand.kind == ZonesErrandData.Kind.VEIN else config.stone_width
		if ZonesGiant.reaches(technique, origin, a, b, task.center, width):
			return k
	return -1


func _finish(k: int, what: String, more: String) -> void:
	_tasks[k].is_done = true
	_tell_states()
	finished.emit(k)
	told.emit(what, more, FREE_COLOR)
	if _call == k:
		_end_call()


func _tell_states() -> void:
	var done: PackedByteArray = PackedByteArray()
	for task: Task in _tasks:
		done.append(1 if task.is_done else 0)
	states_changed.emit(done)


func _stop() -> void:
	_started = false
	_end_call()


# --- Le chiamate --------------------------------------------------------------------------

func _update_call(sim_delta: float) -> void:
	if _call >= 0:
		_call_left -= sim_delta
		if _call_left <= 0.0 or _tamer.distance_to(_tasks[_call].center) < CALL_REACHED:
			_end_call()
		return
	_next_call -= sim_delta
	if _next_call > 0.0 or _inside or _event:
		return
	var best: int = -1
	for k: int in _tasks.size():
		if not _tasks[k].is_done and not _called.has(k) and (_tasks[k].errand.passage == null or _fits.has(k)) and _tamer.distance_to(_tasks[k].center) > config.call_beyond \
				and (best < 0 or _tamer.distance_to(_tasks[k].center) < _tamer.distance_to(_tasks[best].center)):
			best = k
	_next_call = config.call_every
	if best < 0:
		return
	_call = best
	_call_left = config.call_seconds
	_called[best] = true
	var errand: ZonesErrandData = _tasks[best].errand
	told.emit("%s %s" % [errand.call, side_of(_tamer, _tasks[best].center)], errand.gift(), errand.shade())
	call_changed.emit(best)


func _end_call() -> void:
	if _call >= 0:
		_call = -1
		_next_call = config.call_every
		call_changed.emit(-1)


# Da che parte è, guardando la mappa: il nord è in alto.
static func side_of(from: Vector2, at: Vector2) -> String:
	return SIDES[posmod(roundi(from.angle_to_point(at) / (TAU / 8.0)), 8)]
