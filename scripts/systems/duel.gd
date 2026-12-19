class_name DuelSystem
extends Node
## Il duello a turni col boss (docs/PIANO_BOSS.md): tiene le regole e
## l'orologio, non disegna niente. Le viste (DuelStage, DuelHud) lo ascoltano
## dai segnali e gli mandano le scelte del giocatore.
## Un giro: il turno del giocatore (i mostri agiscono uno alla volta: attacco
## base gratis oppure una mossa che costa Focus), poi il turno del boss (una
## serie di attacchi sul domatore, ogni colpo da schivare o parare a tempo).
## L'orologio va col tempo vero: non usa il sistema Tempo della partita né
## Engine.time_scale.

enum Side { PLAYER, BOSS }
## Com'è andato un colpo del boss.
enum Defense { PARRIED, DODGED, TAKEN }

enum _State { IDLE, CHOOSING, ACTING, BOSS_ATTACK, BOSS_GAP, ENDED }
## Lo stato di un colpo del boss: PENDING = si può ancora giocare; SPENT = il
## giocatore ha premuto fuori tempo, all'impatto fa danno; DONE = concluso.
enum _Hit { PENDING, SPENT, DONE }

const BASE_ATTACK_NAME: String = "Attacco base"

@export var config: DuelConfig
@export var chart: TypeChart
@export var boss: BossData

## Il duello è partito (o ripartito).
signal duel_started(setup: DuelSetup, boss: BossData)
## Di chi è il turno; round parte da 1.
signal turn_changed(side: Side, round: int)
## Tocca al mostro fighter: le sue voci. La voce 0 è l'attacco base, le altre
## le sue mosse. matchups: più di zero = debolezza del boss, meno = resiste.
## affordable: 1 se il Focus basta.
signal choices_offered(fighter: int, names: PackedStringArray, elements: Array[TypeData], costs: PackedFloat32Array, damages: PackedInt32Array, matchups: PackedInt32Array, affordable: PackedByteArray)
## Il mostro fighter ha colpito il boss con la voce choice.
signal action_resolved(fighter: int, choice: int, element: TypeData, damage: int, matchup: int)
signal boss_hp_changed(hp: int, max_hp: int)
signal tamer_hp_changed(hp: int, max_hp: int)
signal focus_changed(focus: float, maximum: float)
## Il boss comincia un attacco; index = quale attacco del turno, da 0.
signal boss_attack_started(attack: BossAttackData, index: int)
## L'anello del colpo hit dell'attacco in corso compare: al colpo mancano
## seconds secondi (veri).
signal hit_incoming(hit: int, seconds: float, color: Color)
## Il giocatore ha premuto fuori tempo sul colpo hit: quel colpo è sprecato e
## andrà a segno.
signal hit_wasted(hit: int)
## Com'è andato il colpo hit, e quanto danno ha fatto al domatore.
signal hit_resolved(hit: int, result: Defense, damage: int)
signal duel_ended(won: bool)

var _state: _State = _State.IDLE
var _setup: DuelSetup
var _round: int = 0
## Il mostro che deve agire (indice in DuelSetup.fighters).
var _actor: int = 0
var _boss_hp: int = 0
var _boss_max_hp: int = 0
var _tamer_hp: int = 0
var _tamer_max_hp: int = 0
var _focus: float = 0.0
## Secondi che restano all'azione in corso.
var _action_left: float = 0.0
## Quale attacco di boss.attacks tocca (a giro, da un turno all'altro).
var _attack_cursor: int = 0
## Attacchi che restano in questo turno del boss, e quanti ne ha già fatti.
var _attacks_left: int = 0
var _attacks_done: int = 0
var _attack: BossAttackData
## Secondi dall'inizio dell'attacco in corso.
var _attack_time: float = 0.0
## Per ogni colpo dell'attacco: quando colpisce, se l'anello è comparso, lo stato.
var _impacts: PackedFloat32Array = PackedFloat32Array()
var _ring_shown: PackedByteArray = PackedByteArray()
var _hits: PackedByteArray = PackedByteArray()
var _gap_left: float = 0.0
## Secondi in cui le pressioni non contano (dopo l'esito di un colpo).
var _lockout_left: float = 0.0


func _process(delta: float) -> void:
	advance(delta)


## Fa partire il duello con questa squadra (anche da capo).
func start(setup: DuelSetup) -> void:
	_setup = setup
	_round = 1
	_attack_cursor = 0
	_lockout_left = 0.0
	_boss_max_hp = roundi(boss.max_hp)
	_boss_hp = _boss_max_hp
	_tamer_max_hp = setup.tamer_max_hp
	var entry_hp: int = ceili(_tamer_max_hp * config.entry_min_hp_fraction)
	_tamer_hp = clampi(maxi(setup.tamer_hp, entry_hp), 0, _tamer_max_hp)
	_focus = clampf(setup.focus, 0.0, config.focus_max)
	duel_started.emit(setup, boss)
	boss_hp_changed.emit(_boss_hp, _boss_max_hp)
	tamer_hp_changed.emit(_tamer_hp, _tamer_max_hp)
	focus_changed.emit(_focus, config.focus_max)
	_begin_player_turn()


## Fa scorrere l'orologio del duello di delta secondi (veri).
func advance(delta: float) -> void:
	if config.max_frame_seconds > 0.0:
		delta = minf(delta, config.max_frame_seconds)
	_lockout_left = maxf(_lockout_left - delta, 0.0)
	match _state:
		_State.ACTING:
			_action_left -= delta
			if _action_left <= 0.0:
				_actor += 1
				_offer_or_pass()
		_State.BOSS_ATTACK:
			_attack_time += delta
			_advance_attack()
		_State.BOSS_GAP:
			_gap_left -= delta
			if _gap_left <= 0.0:
				if _attacks_left > 0:
					_begin_attack()
				else:
					_end_boss_turn()


## Da collegare al segnale action_chosen dell'interfaccia: la voce scelta per
## il mostro di turno (0 = attacco base, 1..N = le sue mosse).
func on_action_chosen(choice: int) -> void:
	if _state != _State.CHOOSING:
		return
	var fighter: DuelFighter = _setup.fighters[_actor]
	if choice < 0 or choice > fighter.moves.size():
		return
	var cost: float = _choice_cost(choice)
	if cost > _focus:
		return
	if cost > 0.0:
		_focus -= cost
		focus_changed.emit(_focus, config.focus_max)
	var element: TypeData = _choice_element(fighter, choice)
	var damage: int = _choice_damage(fighter, choice)
	_boss_hp = maxi(_boss_hp - damage, 0)
	action_resolved.emit(_actor, choice, element, damage, _matchup(element))
	boss_hp_changed.emit(_boss_hp, _boss_max_hp)
	if _boss_hp <= 0:
		_end(true)
		return
	_state = _State.ACTING
	_action_left = config.action_seconds


## Da collegare al segnale parry_pressed dell'interfaccia.
func on_parry_pressed() -> void:
	_defend(Defense.PARRIED, config.parry_window_seconds)


## Da collegare al segnale dodge_pressed dell'interfaccia.
func on_dodge_pressed() -> void:
	_defend(Defense.DODGED, config.dodge_window_seconds)


func _begin_player_turn() -> void:
	_actor = 0
	turn_changed.emit(Side.PLAYER, _round)
	_offer_or_pass()


# Offre le voci al mostro di turno; finiti i mostri, tocca al boss.
func _offer_or_pass() -> void:
	if _actor >= _setup.fighters.size():
		_begin_boss_turn()
		return
	_state = _State.CHOOSING
	var fighter: DuelFighter = _setup.fighters[_actor]
	var names: PackedStringArray = PackedStringArray()
	var elements: Array[TypeData] = []
	var costs: PackedFloat32Array = PackedFloat32Array()
	var damages: PackedInt32Array = PackedInt32Array()
	var matchups: PackedInt32Array = PackedInt32Array()
	var affordable: PackedByteArray = PackedByteArray()
	for choice: int in fighter.moves.size() + 1:
		var element: TypeData = _choice_element(fighter, choice)
		names.append(BASE_ATTACK_NAME if choice == 0 else fighter.moves[choice - 1].display_name)
		elements.append(element)
		costs.append(_choice_cost(choice))
		damages.append(_choice_damage(fighter, choice))
		matchups.append(_matchup(element))
		affordable.append(1 if _choice_cost(choice) <= _focus else 0)
	choices_offered.emit(_actor, names, elements, costs, damages, matchups, affordable)


func _begin_boss_turn() -> void:
	turn_changed.emit(Side.BOSS, _round)
	var low: bool = _boss_hp <= _boss_max_hp * config.low_hp_fraction
	_attacks_left = config.attacks_low_hp if low else config.attacks_per_turn
	_attacks_done = 0
	if _attacks_left <= 0 or boss.attacks.is_empty():
		_end_boss_turn()
		return
	_begin_attack()


func _begin_attack() -> void:
	_attack = boss.attacks[_attack_cursor % boss.attacks.size()]
	_attack_cursor += 1
	_attacks_left -= 1
	_attack_time = 0.0
	_impacts.clear()
	_ring_shown.clear()
	_hits.clear()
	var at: float = 0.0
	for delay: float in _attack.hit_delays:
		at += delay
		_impacts.append(at)
		_ring_shown.append(0)
		_hits.append(_Hit.PENDING)
	_state = _State.BOSS_ATTACK
	boss_attack_started.emit(_attack, _attacks_done)
	_attacks_done += 1
	_advance_attack()


# Fa comparire gli anelli e fa arrivare i colpi fino al momento di adesso.
func _advance_attack() -> void:
	for hit: int in _impacts.size():
		if _state != _State.BOSS_ATTACK:
			return
		var left: float = _impacts[hit] - _attack_time
		if _ring_shown[hit] == 0 and left <= _attack.ring_seconds:
			_ring_shown[hit] = 1
			hit_incoming.emit(hit, maxf(left, 0.0), _attack.type.color if _attack.type != null else Color.WHITE)
		if _hits[hit] == _Hit.SPENT and left <= 0.0:
			_take(hit)
		elif _hits[hit] == _Hit.PENDING and left <= -config.late_grace_seconds:
			_take(hit)
	if _state == _State.BOSS_ATTACK and not _hits.has(_Hit.PENDING) and not _hits.has(_Hit.SPENT):
		_state = _State.BOSS_GAP
		_gap_left = config.attack_gap_seconds


# Una pressione vale solo per il primo colpo non ancora concluso, e solo se
# il suo anello è a schermo: riesce dentro la sua finestra, altrimenti quel
# colpo è sprecato. Non passa mai al colpo dopo: finché il primo non è
# concluso (e per un attimo dopo) le altre pressioni non contano.
func _defend(result: Defense, window: float) -> void:
	if _state != _State.BOSS_ATTACK or _lockout_left > 0.0:
		return
	var hit: int = -1
	for k: int in _hits.size():
		if _hits[k] != _Hit.DONE:
			hit = k
			break
	if hit < 0 or _ring_shown[hit] == 0 or _hits[hit] == _Hit.SPENT:
		return
	var left: float = _impacts[hit] - _attack_time
	if left > window or left < -config.late_grace_seconds:
		_hits[hit] = _Hit.SPENT
		hit_wasted.emit(hit)
		return
	_hits[hit] = _Hit.DONE
	_lockout_left = config.press_lockout_seconds
	if result == Defense.PARRIED:
		_focus = minf(_focus + config.focus_per_parry, config.focus_max)
		focus_changed.emit(_focus, config.focus_max)
	hit_resolved.emit(hit, result, 0)
	_advance_attack()


# Il colpo hit va a segno sul domatore.
func _take(hit: int) -> void:
	_hits[hit] = _Hit.DONE
	_lockout_left = config.press_lockout_seconds
	var damage: int = roundi(_attack.damage_per_hit)
	_tamer_hp = maxi(_tamer_hp - damage, 0)
	hit_resolved.emit(hit, Defense.TAKEN, damage)
	tamer_hp_changed.emit(_tamer_hp, _tamer_max_hp)
	if _tamer_hp <= 0:
		_end(false)


func _end_boss_turn() -> void:
	_round += 1
	_focus = minf(_focus + config.focus_per_turn, config.focus_max)
	focus_changed.emit(_focus, config.focus_max)
	_begin_player_turn()


func _end(won: bool) -> void:
	_state = _State.ENDED
	duel_ended.emit(won)


func _choice_cost(choice: int) -> float:
	return 0.0 if choice == 0 else config.move_focus_cost


func _choice_element(fighter: DuelFighter, choice: int) -> TypeData:
	return fighter.monster.primary_type if choice == 0 else fighter.moves[choice - 1].type


func _choice_damage(fighter: DuelFighter, choice: int) -> int:
	var base: float = config.base_attack_damage if choice == 0 else config.strike_damage
	var score: int = _matchup(_choice_element(fighter, choice))
	var multiplier: float = 1.0
	if score > 0:
		multiplier = chart.weakness_multiplier
	elif score < 0:
		multiplier = chart.resistance_multiplier
	return roundi(base * fighter.power_multiplier * multiplier)


func _matchup(element: TypeData) -> int:
	return chart.matchup(element, boss.types)
