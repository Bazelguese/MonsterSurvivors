class_name DuelSystem
extends Node
## Il duello a turni col boss (docs/PIANO_BOSS.md): tiene le regole e
## l'orologio, non disegna niente. Le viste (DuelStage, DuelHud) lo ascoltano
## dai segnali e gli mandano le scelte del giocatore.
## Un giro: il turno del giocatore (i mostri agiscono uno alla volta: attacco
## base gratis oppure una mossa che costa Focus), poi il turno del boss (una
## serie di attacchi sul domatore, ogni colpo da schivare o parare a tempo).
## Regole degli elementi (passo D2): le mosse sulla debolezza riempiono lo
## Squilibrio e a barra piena il boss va a terra; ogni colpo lascia il segno
## del suo elemento e una mossa di un altro elemento fa scattare la reazione;
## chi para tutti i colpi di un attacco contrattacca; l'All-Out a carica piena.
## Vita dei mostri (passo V9): i mostri hanno vita e difese anche qui. Un
## attacco del boss su monster_target_every va sul mostro che gli ha fatto più
## danno (lo si schiva o para come per il domatore); il danno tiene conto di
## debolezze, resistenze e Difesa o Difesa magica. Un mostro KO resta KO e
## salta i suoi turni; tutti KO = sconfitta.
## L'orologio va col tempo vero: non usa il sistema Tempo della partita né
## Engine.time_scale.

enum Side { PLAYER, BOSS }
## Com'è andato un colpo del boss.
## BLOCKED: sarebbe andato a segno, ma lo scudo l'ha annullato.
## SELF (vita dei mostri, V10): il boss confuso ha colpito sé stesso.
enum Defense { PARRIED, DODGED, TAKEN, BLOCKED, SELF }

## TARGETING (V10): una mossa di Difesa aspetta il bersaglio (domatore o mostro).
enum _State { IDLE, CHOOSING, ACTING, BOSS_ATTACK, BOSS_GAP, ENDED, TARGETING }
## Lo stato di un colpo del boss: PENDING = si può ancora giocare; SPENT = il
## giocatore ha premuto fuori tempo, all'impatto fa danno; DONE = concluso.
enum _Hit { PENDING, SPENT, DONE }

const BASE_ATTACK_NAME: String = "Attacco base"

@export var config: DuelConfig
@export var chart: TypeChart
@export var boss: BossData
## I numeri dell'All-Out, gli stessi della partita.
@export var all_out: AllOutConfig

## Il duello è partito (o ripartito).
signal duel_started(setup: DuelSetup, boss: BossData)
## Di chi è il turno; round parte da 1.
signal turn_changed(side: Side, round: int)
## Tocca al mostro fighter: le sue voci. La voce 0 è l'attacco base, le altre
## le sue mosse. matchups: più di zero = debolezza del boss, meno = resiste.
## affordable: 1 se la voce si può usare (il Focus basta e non sarebbe
## sprecata: uno scudo con lo scudo già attivo, una cura a vita piena). reactions: il nome della reazione che la
## voce farebbe scattare adesso, o vuoto. notes: cosa fa in più la voce per
## la sua famiglia ("3 colpi", "frastorna il boss"...), o vuoto.
signal choices_offered(fighter: int, names: PackedStringArray, elements: Array[TypeData], costs: PackedFloat32Array, damages: PackedInt32Array, matchups: PackedInt32Array, affordable: PackedByteArray, reactions: PackedStringArray, notes: PackedStringArray)
## Il mostro fighter ha colpito il boss con la voce choice.
signal action_resolved(fighter: int, choice: int, element: TypeData, damage: int, matchup: int)
## Il colpo appena risolto era una Raffica: quanti colpi e quanto ognuno.
signal flurry_resolved(hits: int, damage_each: int)
## Il mostro fighter ha usato una mossa che non colpisce (Difesa o
## Potenziamento); family è la sua DuelConfig.Family.
signal support_resolved(fighter: int, choice: int, family: int)
## Il domatore è stato curato di amount.
signal tamer_healed(amount: int)
## Il domatore ha (o non ha più) lo scudo che annulla un colpo.
signal shield_changed(active: bool)
## La squadra è (o non è più) potenziata.
signal boost_changed(active: bool)
## Quante mosse "che restano" ha addosso il boss.
signal linger_changed(count: int)
## Una mossa che resta ha fatto danno all'inizio del turno del boss.
signal linger_ticked(damage: int, element: TypeData)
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
## La barra dello Squilibrio del boss.
signal stagger_changed(hits: int, maximum: int)
## Il boss va a terra (true) o si rialza (false).
signal boss_downed(down: bool)
## Il segno che il boss ha addosso (null = nessuno).
signal mark_changed(element: TypeData)
## È scattata una reazione: quanto danno ha fatto e che effetto lascia
## (DuelReactionRule.Effect).
signal reaction_triggered(reaction: ReactionData, damage: int, effect: int)
## Gli stati del boss: vulnerabile, turni di bruciatura che restano, frastornato.
signal boss_status_changed(vulnerable: bool, burn_turns: int, dazed: bool)
## La bruciatura ha fatto danno all'inizio del turno del boss.
signal burn_ticked(damage: int)
## Parati tutti i colpi di un attacco: il mostro fighter contrattacca.
signal counter_resolved(fighter: int, element: TypeData, damage: int, matchup: int)
signal all_out_changed(charge: float, maximum: float)
## La squadra ha lanciato l'All-Out.
signal all_out_resolved(damage: int)
signal duel_ended(won: bool)
## Vita dei mostri (V9): la vita del mostro fighter è cambiata.
signal fighter_life_changed(fighter: int, life: float, max_life: float)
## Il mostro fighter è KO: resta a terra e salta i suoi turni.
signal fighter_knocked_out(fighter: int)
## Il bersaglio dell'attacco che sta per partire: un mostro, o -1 = il domatore.
## Arriva prima di boss_attack_started.
signal boss_target_changed(fighter: int)
## Vita dei mostri (V10): una mossa di Difesa del mostro fighter aspetta il
## bersaglio. names: "Domatore", poi i mostri, poi "Indietro" (l'ultima voce
## annulla e torna alla lista delle mosse); usable: 1 se lì serve.
signal support_targets_offered(fighter: int, choice: int, names: PackedStringArray, usable: PackedByteArray)
## Una cura ha rialzato il mostro fighter, che era KO.
signal fighter_revived(fighter: int)
## Il mostro fighter ha (o non ha più) lo scudo che annulla un colpo.
signal fighter_shield_changed(fighter: int, active: bool)
## Gli stati degli elementi addosso al boss, in parole (per l'interfaccia).
signal boss_states_changed(names: PackedStringArray)
## Uno stato ha fatto danno al boss (kind: "bruciatura", "scarica", "si colpisce").
signal boss_state_damage(kind: String, damage: int)
## Il boss stordito o terrorizzato salta un attacco.
signal boss_attack_skipped
## La medusa pronta si è salvata (saved_tamer falso) o ha salvato il domatore:
## è tornata allo stadio 1 (fighter_stage_changed).
signal fighter_saved(fighter: int, saved_tamer: bool)
signal fighter_stage_changed(fighter: int, stage: int)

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
## Vero finché tutti i colpi conclusi dell'attacco in corso sono stati parati.
var _all_parried: bool = false
var _gap_left: float = 0.0
## Secondi in cui le pressioni non contano (dopo l'esito di un colpo).
var _lockout_left: float = 0.0
## Squilibrio: colpi presi e quanti ne servono.
var _stagger: int = 0
var _stagger_max: int = 0
var _down: bool = false
## Se è a terra: vero = caduto nel suo turno, si rialza quando tocca di nuovo
## a lui; falso = caduto nel turno del giocatore, salta il suo turno e si
## rialza all'inizio del turno del giocatore dopo.
var _rises_on_own_turn: bool = false
## Il segno addosso al boss e il giro alla fine del cui turno del giocatore scade.
var _mark: TypeData
var _mark_until_round: int = 0
## Stati dalle reazioni: vulnerabile fino alla fine di questo giro (0 = no),
## turni di bruciatura che restano, frastornato nel prossimo turno in cui attacca.
var _vulnerable_until_round: int = 0
var _burn_turns: int = 0
var _dazed: bool = false
## Vero durante un turno del boss giocato da frastornato.
var _dazed_now: bool = false
var _charge: float = 0.0
var _shield: bool = false
## La squadra è potenziata fino alla fine di questo giro (0 = no).
var _boost_until_round: int = 0
## Le mosse che restano sul boss: {turns, power, element}.
var _lingers: Array[Dictionary] = []
## Vita dei mostri (V9), per mostro: vita, vita massima, difese, se è KO, quanto
## danno ha fatto al boss; quanti attacchi ha fatto il boss e il bersaglio
## dell'attacco in corso (-1 = il domatore).
var _life: PackedFloat32Array = PackedFloat32Array()
var _max_life: PackedFloat32Array = PackedFloat32Array()
var _defense_cut: PackedFloat32Array = PackedFloat32Array()
var _magic_cut: PackedFloat32Array = PackedFloat32Array()
var _fighter_down: PackedByteArray = PackedByteArray()
var _dealt_by: PackedFloat32Array = PackedFloat32Array()
var _boss_attack_count: int = 0
var _target: int = -1
## Vita dei mostri (V10): lo scudo di ogni mostro, lo stadio di adesso (la
## medusa che salva torna allo stadio 1), il mostro che provoca il boss (-1 =
## nessuno), la mossa di Difesa che aspetta il bersaglio.
var _fighter_shield: PackedByteArray = PackedByteArray()
var _stage_now: PackedInt32Array = PackedInt32Array()
var _taunt: int = -1
var _pending_choice: int = -1
## Gli stati degli elementi sul boss (V10): strati e turni della bruciatura,
## sbilanciato, carico, attacchi da saltare (stordito/terrorizzato), confuso
## (per il prossimo attacco, e per quello in corso), e i giri fino alla cui
## fine durano indebolito, armatura rotta e corrotto (0 = no).
var _burn_stacks: int = 0
var _burn_state_turns: int = 0
var _unbalanced: bool = false
var _charged: bool = false
var _skip_attacks: int = 0
var _confused: bool = false
var _confused_now: bool = false
var _self_hits: PackedByteArray = PackedByteArray()
var _weakened_until_round: int = 0
var _armor_until_round: int = 0
var _corrupted_until_round: int = 0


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
	_stagger = 0
	_stagger_max = boss.stagger_hits
	_down = false
	_mark = null
	_vulnerable_until_round = 0
	_burn_turns = 0
	_dazed = false
	_dazed_now = false
	_charge = clampf(setup.all_out_charge, 0.0, _charge_max())
	_shield = false
	_boost_until_round = 0
	_lingers.clear()
	_burn_stacks = 0
	_burn_state_turns = 0
	_unbalanced = false
	_charged = false
	_skip_attacks = 0
	_confused = false
	_confused_now = false
	_weakened_until_round = 0
	_armor_until_round = 0
	_corrupted_until_round = 0
	_taunt = -1
	_pending_choice = -1
	_init_fighters(setup)
	duel_started.emit(setup, boss)
	for i: int in _life.size():
		fighter_life_changed.emit(i, _life[i], _max_life[i])
	boss_hp_changed.emit(_boss_hp, _boss_max_hp)
	tamer_hp_changed.emit(_tamer_hp, _tamer_max_hp)
	focus_changed.emit(_focus, config.focus_max)
	stagger_changed.emit(_stagger, _stagger_max)
	mark_changed.emit(_mark)
	_emit_status()
	all_out_changed.emit(_charge, _charge_max())
	shield_changed.emit(_shield)
	boost_changed.emit(false)
	linger_changed.emit(0)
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
	if not _usable(fighter, choice):
		return
	var family: DuelConfig.Family = _choice_family(fighter, choice)
	# Vita dei mostri (V10): una Difesa aspetta il bersaglio (si paga dopo).
	if family == DuelConfig.Family.DEFENSE:
		_pending_choice = choice
		_state = _State.TARGETING
		_offer_targets(fighter, choice)
		return
	var cost: float = _choice_cost(choice)
	if cost > 0.0:
		_add_focus(-cost)
	var is_move: bool = choice > 0
	if is_move:
		_add_charge(all_out.charge_per_technique if all_out != null else 0.0)
	if family == DuelConfig.Family.DEFENSE or family == DuelConfig.Family.BOOST:
		_support(fighter, choice, family)
		_state = _State.ACTING
		_action_left = config.action_seconds
		return
	var element: TypeData = _choice_element(fighter, choice)
	var matchup: int = _matchup(element)
	var damage: int = _choice_damage(fighter, choice)
	_boss_hp = maxi(_boss_hp - damage, 0)
	_dealt_by[_actor] += damage
	action_resolved.emit(_actor, choice, element, damage, matchup)
	# Carico (V10): il colpo dopo quello che l'ha caricato fa la scarica.
	if _charged:
		_charged = false
		var discharge: int = roundi(config.charged_discharge_damage * _downed_multiplier() * _vulnerable_multiplier() * _state_taken_multiplier())
		_boss_hp = maxi(_boss_hp - discharge, 0)
		boss_state_damage.emit("scarica", discharge)
		_emit_states()
	match family:
		DuelConfig.Family.FLURRY:
			var hits: int = _flurry_hits(fighter.moves[choice - 1])
			flurry_resolved.emit(hits, damage / hits)
		DuelConfig.Family.LINGER:
			_lingers.append({"turns": config.linger_turns, "power": fighter.power_multiplier * _move_factor(fighter, choice), "element": element})
			linger_changed.emit(_lingers.size())
		DuelConfig.Family.CONTROL:
			_dazed = true
			_emit_status()
	_mark_or_react(element, is_move)
	boss_hp_changed.emit(_boss_hp, _boss_max_hp)
	if _boss_hp <= 0:
		_end(true)
		return
	# Sbilanciato (V10): la mossa riempie lo Squilibrio anche senza debolezza.
	if is_move and (matchup > 0 or _unbalanced):
		if matchup <= 0:
			_unbalanced = false
			_emit_states()
		_add_stagger()
	if is_move:
		_after_move(fighter.moves[choice - 1], family)
	_state = _State.ACTING
	_action_left = config.action_seconds


## Da collegare al segnale all_out_pressed dell'interfaccia: a carica piena,
## nel turno del giocatore, tutta la squadra colpisce e il turno finisce.
func on_all_out_chosen() -> void:
	if _state != _State.CHOOSING or all_out == null or _charge < _charge_max():
		return
	var sum: float = 0.0
	for i: int in _setup.fighters.size():
		if not is_fighter_down(i):  # chi è KO non partecipa
			sum += config.base_attack_damage * _setup.fighters[i].power_multiplier
	var multiplier: float = all_out.damage_multiplier * _vulnerable_multiplier() * _boost_multiplier()
	if _down:
		multiplier *= all_out.downed_multiplier
	var damage: int = roundi(sum * multiplier)
	_charge = 0.0
	all_out_changed.emit(_charge, _charge_max())
	_boss_hp = maxi(_boss_hp - damage, 0)
	all_out_resolved.emit(damage)
	boss_hp_changed.emit(_boss_hp, _boss_max_hp)
	if _boss_hp <= 0:
		_end(true)
		return
	# Gli altri mostri non agiscono: dopo l'azione tocca al boss.
	_actor = _setup.fighters.size() - 1
	_state = _State.ACTING
	_action_left = config.action_seconds


## Da collegare al segnale parry_pressed dell'interfaccia.
func on_parry_pressed() -> void:
	_defend(Defense.PARRIED, config.parry_window_seconds)


## Da collegare al segnale dodge_pressed dell'interfaccia.
func on_dodge_pressed() -> void:
	_defend(Defense.DODGED, config.dodge_window_seconds)


# --- Turni ---

func _begin_player_turn() -> void:
	# Caduto nel turno del giocatore prima: ha saltato il suo, ora si rialza.
	if _down and not _rises_on_own_turn:
		_rise()
	_actor = 0
	turn_changed.emit(Side.PLAYER, _round)
	_offer_or_pass()


# Offre le voci al mostro di turno; finiti i mostri, tocca al boss.
func _offer_or_pass() -> void:
	# Vita dei mostri (V9): chi è KO salta il suo turno.
	while _actor < _setup.fighters.size() and is_fighter_down(_actor):
		_actor += 1
	if _actor >= _setup.fighters.size():
		_end_player_turn()
		return
	_state = _State.CHOOSING
	var fighter: DuelFighter = _setup.fighters[_actor]
	var names: PackedStringArray = PackedStringArray()
	var elements: Array[TypeData] = []
	var costs: PackedFloat32Array = PackedFloat32Array()
	var damages: PackedInt32Array = PackedInt32Array()
	var matchups: PackedInt32Array = PackedInt32Array()
	var affordable: PackedByteArray = PackedByteArray()
	var reactions: PackedStringArray = PackedStringArray()
	var notes: PackedStringArray = PackedStringArray()
	for choice: int in fighter.moves.size() + 1:
		var element: TypeData = _choice_element(fighter, choice)
		var hits_boss: bool = _hits_boss(_choice_family(fighter, choice))
		names.append(BASE_ATTACK_NAME if choice == 0 else fighter.moves[choice - 1].display_name)
		elements.append(element)
		costs.append(_choice_cost(choice))
		damages.append(_choice_damage(fighter, choice))
		matchups.append(_matchup(element) if hits_boss else 0)
		affordable.append(1 if _usable(fighter, choice) else 0)
		var reaction: ReactionData = _reaction_with_mark(element) if choice > 0 and hits_boss else null
		reactions.append(reaction.display_name if reaction != null else "")
		notes.append(_choice_note(fighter, choice))
	choices_offered.emit(_actor, names, elements, costs, damages, matchups, affordable, reactions, notes)


func _end_player_turn() -> void:
	# Il segno dura fino alla fine del turno del giocatore del giro dopo.
	if _mark != null and _round >= _mark_until_round:
		_mark = null
		mark_changed.emit(_mark)
	_begin_boss_turn()


func _begin_boss_turn() -> void:
	turn_changed.emit(Side.BOSS, _round)
	# Vita dei mostri (V10): la bruciatura dello stato del Fuoco.
	if _burn_state_turns > 0 and _burn_stacks > 0:
		_burn_state_turns -= 1
		var scorch: int = roundi(config.burn_state_damage * _burn_stacks * _downed_multiplier() * _vulnerable_multiplier() * _state_taken_multiplier())
		_boss_hp = maxi(_boss_hp - scorch, 0)
		boss_state_damage.emit("bruciatura", scorch)
		boss_hp_changed.emit(_boss_hp, _boss_max_hp)
		if _burn_state_turns <= 0:
			_burn_stacks = 0
		_emit_states()
		if _boss_hp <= 0:
			_end(true)
			return
	if _burn_turns > 0:
		_burn_turns -= 1
		var burn: int = roundi(config.burn_damage * _downed_multiplier() * _vulnerable_multiplier())
		_boss_hp = maxi(_boss_hp - burn, 0)
		burn_ticked.emit(burn)
		boss_hp_changed.emit(_boss_hp, _boss_max_hp)
		_emit_status()
		if _boss_hp <= 0:
			_end(true)
			return
	if not _tick_lingers():
		return
	_attacks_done = 0
	if _down and not _rises_on_own_turn:
		# A terra: salta il turno.
		_attacks_left = 0
		_state = _State.BOSS_GAP
		_gap_left = config.attack_gap_seconds
		return
	if _down:
		_rise()
	var low: bool = _boss_hp <= _boss_max_hp * config.low_hp_fraction
	_attacks_left = config.attacks_low_hp if low else config.attacks_per_turn
	# Stordito o terrorizzato (V10): salta un attacco.
	if _skip_attacks > 0:
		_attacks_left = maxi(_attacks_left - _skip_attacks, 0)
		_skip_attacks = 0
		boss_attack_skipped.emit()
		_emit_states()
	# Confuso (V10): vale per il primo attacco di questo turno.
	_confused_now = _confused
	_confused = false
	if _attacks_left <= 0 or boss.attacks.is_empty():
		_end_boss_turn()
		return
	_dazed_now = _dazed
	_begin_attack()


func _end_boss_turn() -> void:
	if _dazed_now:
		_dazed_now = false
		_dazed = false
		_emit_status()
	if _vulnerable_until_round > 0 and _round >= _vulnerable_until_round:
		_vulnerable_until_round = 0
		_emit_status()
	if _boost_until_round > 0 and _round >= _boost_until_round:
		_boost_until_round = 0
		boost_changed.emit(false)
	_expire_states()
	_round += 1
	_add_focus(config.focus_per_turn)
	_begin_player_turn()


func _end(won: bool) -> void:
	_state = _State.ENDED
	duel_ended.emit(won)


# --- Attacchi del boss ---

func _begin_attack() -> void:
	_attack = boss.attacks[_attack_cursor % boss.attacks.size()]
	_attack_cursor += 1
	_target = _choose_target()
	boss_target_changed.emit(_target)
	# Confuso (V10): metà dei colpi di questo attacco, arrotondata per eccesso
	# (il primo, il terzo...), colpisce lui: anche un attacco da un colpo solo.
	_self_hits.clear()
	for k: int in _attack.hit_delays.size():
		_self_hits.append(1 if _confused_now and k % 2 == 0 else 0)
	if _confused_now:
		_confused_now = false
		_emit_states()
	_attacks_left -= 1
	_attack_time = 0.0
	_impacts.clear()
	_ring_shown.clear()
	_hits.clear()
	_all_parried = true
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
	var ring_seconds: float = _attack.ring_seconds * _ease()
	for hit: int in _impacts.size():
		if _state != _State.BOSS_ATTACK:
			return
		var left: float = _impacts[hit] - _attack_time
		# Confuso (V10): questo colpo lo prende lui, senza anello né difesa.
		if hit < _self_hits.size() and _self_hits[hit] == 1:
			if _hits[hit] != _Hit.DONE and left <= 0.0:
				_hit_self(hit)
			continue
		if _ring_shown[hit] == 0 and left <= ring_seconds:
			_ring_shown[hit] = 1
			hit_incoming.emit(hit, maxf(left, 0.0), _attack.type.color if _attack.type != null else Color.WHITE)
		if _hits[hit] == _Hit.SPENT and left <= 0.0:
			_take(hit)
		elif _hits[hit] == _Hit.PENDING and left <= -config.late_grace_seconds:
			_take(hit)
	if _state == _State.BOSS_ATTACK and not _hits.has(_Hit.PENDING) and not _hits.has(_Hit.SPENT):
		_finish_attack()


# Tutti i colpi dell'attacco sono conclusi: contrattacco se sono stati parati
# tutti, poi la pausa.
func _finish_attack() -> void:
	_state = _State.BOSS_GAP
	_gap_left = config.attack_gap_seconds
	if _all_parried and not _hits.is_empty():
		_counter()


# Quanto è più facile difendersi adesso: più di 1 se il boss è frastornato
# (anelli che compaiono prima e finestre più larghe).
func _ease() -> float:
	return config.dazed_multiplier if _dazed_now and config.dazed_multiplier > 0.0 else 1.0


# Una pressione vale solo per il primo colpo non ancora concluso, e solo se
# il suo anello è a schermo: riesce dentro la sua finestra, altrimenti quel
# colpo è sprecato. Non passa mai al colpo dopo: finché il primo non è
# concluso (e per un attimo dopo) le altre pressioni non contano.
func _defend(result: Defense, window: float) -> void:
	if _state != _State.BOSS_ATTACK or _lockout_left > 0.0:
		return
	var hit: int = -1
	for k: int in _hits.size():
		if _hits[k] != _Hit.DONE and not (k < _self_hits.size() and _self_hits[k] == 1):
			hit = k
			break
	if hit < 0 or _ring_shown[hit] == 0 or _hits[hit] == _Hit.SPENT:
		return
	var left: float = _impacts[hit] - _attack_time
	if left > window * _ease() or left < -config.late_grace_seconds:
		_hits[hit] = _Hit.SPENT
		hit_wasted.emit(hit)
		return
	_hits[hit] = _Hit.DONE
	_lockout_left = config.press_lockout_seconds
	if result == Defense.PARRIED:
		_add_focus(config.focus_per_parry)
	else:
		_all_parried = false
	hit_resolved.emit(hit, result, 0)
	_advance_attack()


# Il colpo hit va a segno sul domatore.
func _take(hit: int) -> void:
	_hits[hit] = _Hit.DONE
	_all_parried = false
	_lockout_left = config.press_lockout_seconds
	if _target >= 0:
		_take_on_fighter(hit)
		return
	if _shield:
		# Lo scudo annulla questo colpo e si consuma.
		_shield = false
		shield_changed.emit(false)
		hit_resolved.emit(hit, Defense.BLOCKED, 0)
		return
	var damage: int = roundi(_attack.damage_per_hit * _boss_dealt_multiplier())
	# La medusa pronta (V10) salva il domatore dal colpo che lo ucciderebbe.
	var rescuer: int = _rescuer()
	if _tamer_hp - damage <= 0 and rescuer >= 0:
		_tamer_hp = maxi(ceili(_tamer_max_hp * _setup.fighters[rescuer].monster.rescue_hp_fraction), 1)
		hit_resolved.emit(hit, Defense.TAKEN, damage)
		tamer_hp_changed.emit(_tamer_hp, _tamer_max_hp)
		_revert_to_first_stage(rescuer, true)
		return
	_tamer_hp = maxi(_tamer_hp - damage, 0)
	hit_resolved.emit(hit, Defense.TAKEN, damage)
	tamer_hp_changed.emit(_tamer_hp, _tamer_max_hp)
	if _tamer_hp <= 0:
		_end(false)


# Il contrattacco: il primo mostro il cui elemento prende la debolezza del
# boss, altrimenti il primo. Vale un colpo di Squilibrio e lascia il segno.
func _counter() -> void:
	if _setup.fighters.is_empty():
		return
	# Vita dei mostri (V9): contrattacca solo chi è in piedi.
	var who: int = -1
	for i: int in _setup.fighters.size():
		if is_fighter_down(i):
			continue
		if who < 0:
			who = i
		if _matchup(_setup.fighters[i].monster.primary_type) > 0:
			who = i
			break
	if who < 0:
		return
	var fighter: DuelFighter = _setup.fighters[who]
	var element: TypeData = fighter.monster.primary_type
	var damage: int = _damage(config.base_attack_damage * config.counter_damage_multiplier, fighter.power_multiplier, element)
	_boss_hp = maxi(_boss_hp - damage, 0)
	_dealt_by[who] += damage
	counter_resolved.emit(who, element, damage, _matchup(element))
	_set_mark(element)
	boss_hp_changed.emit(_boss_hp, _boss_max_hp)
	if _boss_hp <= 0:
		_end(true)
		return
	_add_stagger()


# --- Vita dei mostri (passo V9) ---

## Vero se il mostro fighter è KO (anche per le viste e le prove).
func is_fighter_down(fighter: int) -> bool:
	return fighter >= 0 and fighter < _fighter_down.size() and _fighter_down[fighter] == 1


## Vita del mostro fighter (per le viste e le prove).
func fighter_life(fighter: int) -> float:
	return _life[fighter] if fighter >= 0 and fighter < _life.size() else 0.0


func fighter_max_life(fighter: int) -> float:
	return _max_life[fighter] if fighter >= 0 and fighter < _max_life.size() else 0.0


# Vita e difese dei mostri all'inizio del duello: quelle della partita (la
# fotografia), o, se la squadra è scritta a mano, quelle delle sue statistiche
# al suo stadio. Chi era KO entra con knocked_out_entry_share della vita.
func _init_fighters(setup: DuelSetup) -> void:
	var count: int = setup.fighters.size()
	_life.resize(count)
	_max_life.resize(count)
	_defense_cut.resize(count)
	_magic_cut.resize(count)
	_fighter_down.resize(count)
	_fighter_down.fill(0)
	_fighter_shield.resize(count)
	_fighter_shield.fill(0)
	_stage_now.resize(count)
	_dealt_by.resize(count)
	_dealt_by.fill(0.0)
	_boss_attack_count = 0
	_target = -1
	for i: int in count:
		var fighter: DuelFighter = setup.fighters[i]
		_stage_now[i] = fighter.stage
		var max_life: float = fighter.max_life
		var defense_cut: float = fighter.defense_cut
		var magic_cut: float = fighter.magic_cut
		if max_life <= 0.0 and config.monster_stats != null and fighter.monster != null:
			var stats: MonsterStatsConfig = config.monster_stats
			var growth: float = stats.evolution_jump * (fighter.stage - 1)
			max_life = stats.max_life(fighter.monster.life, growth)
			defense_cut = stats.defense_share(fighter.monster.defense, growth)
			magic_cut = stats.defense_share(fighter.monster.magic_defense, growth)
		_max_life[i] = maxf(max_life, 1.0)
		_defense_cut[i] = defense_cut
		_magic_cut[i] = magic_cut
		if fighter.life < 0.0:
			_life[i] = _max_life[i]
		elif fighter.life <= 0.0:
			_life[i] = _max_life[i] * config.knocked_out_entry_share
		else:
			_life[i] = minf(fighter.life, _max_life[i])


# Il bersaglio del prossimo attacco: un attacco su monster_target_every è il
# mostro in piedi che ha fatto più danno al boss; se nessuno gliene ha fatto,
# il domatore, e il turno del mostro passa all'attacco dopo.
func _choose_target() -> int:
	# Provocazione (V10): il prossimo attacco va su chi ha usato l'esca.
	if _taunt >= 0:
		var taunter: int = _taunt
		_taunt = -1
		if not is_fighter_down(taunter):
			return taunter
	var every: int = config.monster_target_every
	var target: int = -1
	if every > 0 and _boss_attack_count % every == every - 1:
		var best: float = 0.0
		for i: int in _dealt_by.size():
			if not is_fighter_down(i) and _dealt_by[i] > best:
				best = _dealt_by[i]
				target = i
		if target < 0:
			_boss_attack_count -= 1
	_boss_attack_count += 1
	return target


# Il colpo hit va a segno sul mostro mirato: debolezze e resistenze dei suoi
# elementi, poi Difesa o Difesa magica (secondo l'attacco). A zero è KO; se
# sono KO tutti, il duello è perso. Su un mostro già KO il colpo non fa niente.
func _take_on_fighter(hit: int) -> void:
	var i: int = _target
	if is_fighter_down(i):
		hit_resolved.emit(hit, Defense.TAKEN, 0)
		return
	if _fighter_shield[i] == 1:
		# Lo scudo del mostro (V10) annulla questo colpo e si consuma.
		_fighter_shield[i] = 0
		fighter_shield_changed.emit(i, false)
		hit_resolved.emit(hit, Defense.BLOCKED, 0)
		return
	var fighter: DuelFighter = _setup.fighters[i]
	var cut: float = _defense_cut[i] if _attack.physical else _magic_cut[i]
	var damage: int = roundi(MonsterStatsConfig.damage_to_monster(_attack.damage_per_hit * _boss_dealt_multiplier(), _attack.type, fighter.monster.elements(), cut, chart))
	# La medusa pronta (V10) a zero non va KO: salva sé stessa.
	if _life[i] - damage <= 0.0 and i == _rescuer():
		hit_resolved.emit(hit, Defense.TAKEN, damage)
		_revert_to_first_stage(i, false)
		return
	_life[i] = maxf(_life[i] - damage, 0.0)
	hit_resolved.emit(hit, Defense.TAKEN, damage)
	fighter_life_changed.emit(i, _life[i], _max_life[i])
	if _life[i] > 0.0:
		return
	_fighter_down[i] = 1
	fighter_knocked_out.emit(i)
	if not _fighter_down.has(0):
		_end(false)


# --- Famiglie delle mosse ---

# Una mossa che non colpisce il boss: Difesa (cura o scudo) o Potenziamento.
func _support(fighter: DuelFighter, choice: int, family: DuelConfig.Family) -> void:
	var move: TechniqueData = fighter.moves[choice - 1]
	if family == DuelConfig.Family.BOOST:
		_boost_until_round = _round + maxi(config.boost_rounds, 1) - 1
		boost_changed.emit(true)
	elif _heals(move):
		var before: int = _tamer_hp
		_tamer_hp = mini(_tamer_hp + roundi(_tamer_max_hp * config.defense_heal_fraction), _tamer_max_hp)
		tamer_healed.emit(_tamer_hp - before)
		tamer_hp_changed.emit(_tamer_hp, _tamer_max_hp)
	elif not _shield:
		_shield = true
		shield_changed.emit(true)
	support_resolved.emit(_actor, choice, family)


# Le mosse che restano fanno danno all'inizio del turno del boss. Falso se
# il boss è morto così (il duello è finito).
func _tick_lingers() -> bool:
	if _lingers.is_empty():
		return true
	for linger: Dictionary in _lingers:
		linger["turns"] -= 1
		var damage: int = _damage(config.linger_tick_damage, linger["power"], linger["element"])
		_boss_hp = maxi(_boss_hp - damage, 0)
		linger_ticked.emit(damage, linger["element"])
	_lingers = _lingers.filter(func(linger: Dictionary) -> bool: return linger["turns"] > 0)
	linger_changed.emit(_lingers.size())
	boss_hp_changed.emit(_boss_hp, _boss_max_hp)
	if _boss_hp <= 0:
		_end(true)
		return false
	return true


# --- Vita dei mostri: stati, bersagli della Difesa, medusa (passo V10) ---

## Da collegare al segnale target_chosen dell'interfaccia: il bersaglio della
## mossa di Difesa che aspetta (0 = domatore, 1..N = i mostri, l'ultima voce =
## indietro, torna alla lista delle mosse).
func on_support_target_chosen(target: int) -> void:
	if _state != _State.TARGETING:
		return
	var fighter: DuelFighter = _setup.fighters[_actor]
	var choice: int = _pending_choice
	var count: int = _setup.fighters.size()
	if target == count + 1:
		_pending_choice = -1
		_offer_or_pass()
		return
	if target < 0 or target > count or not _target_usable(fighter.moves[choice - 1], target):
		return
	_pending_choice = -1
	var cost: float = _choice_cost(choice)
	if cost > 0.0:
		_add_focus(-cost)
	_add_charge(all_out.charge_per_technique if all_out != null else 0.0)
	var move: TechniqueData = fighter.moves[choice - 1]
	if target == 0:
		_support(fighter, choice, DuelConfig.Family.DEFENSE)
	else:
		var i: int = target - 1
		if _heals(move):
			if is_fighter_down(i):
				_fighter_down[i] = 0
				_life[i] = _max_life[i] * config.revive_life_share
				fighter_revived.emit(i)
			else:
				_life[i] = minf(_life[i] + _max_life[i] * config.defense_heal_fraction, _max_life[i])
			fighter_life_changed.emit(i, _life[i], _max_life[i])
		else:
			_fighter_shield[i] = 1
			fighter_shield_changed.emit(i, true)
		support_resolved.emit(_actor, choice, DuelConfig.Family.DEFENSE)
	_state = _State.ACTING
	_action_left = config.action_seconds


# Le voci del bersaglio di una Difesa: il domatore, i mostri, indietro.
func _offer_targets(fighter: DuelFighter, choice: int) -> void:
	var move: TechniqueData = fighter.moves[choice - 1]
	var names: PackedStringArray = PackedStringArray(["Domatore"])
	var usable: PackedByteArray = PackedByteArray([1 if _target_usable(move, 0) else 0])
	for i: int in _setup.fighters.size():
		var other: DuelFighter = _setup.fighters[i]
		var label: String = other.monster.name_at(_stage_now[i] - 1)
		if is_fighter_down(i):
			label += " (KO)"
		names.append(label)
		usable.append(1 if _target_usable(move, i + 1) else 0)
	names.append("Indietro")
	usable.append(1)
	support_targets_offered.emit(_actor, choice, names, usable)


# Se la Difesa move serve sul bersaglio target (0 = domatore, i+1 = mostro i):
# una cura su chi non ha la vita piena (o è KO), uno scudo su chi non ce l'ha
# (e non è KO).
func _target_usable(move: TechniqueData, target: int) -> bool:
	if target == 0:
		return _tamer_hp < _tamer_max_hp if _heals(move) else not _shield
	var i: int = target - 1
	if i < 0 or i >= _life.size():
		return false
	if _heals(move):
		return is_fighter_down(i) or _life[i] < _max_life[i]
	return not is_fighter_down(i) and _fighter_shield[i] == 0


# Dopo una mossa che colpisce: lo stato del suo elemento (Colpo, Raffica,
# Resta), lo stordito o il terrore delle mosse di controllo, la provocazione
# delle mosse esca.
func _after_move(move: TechniqueData, family: DuelConfig.Family) -> void:
	if not config.element_states:
		return
	if family == DuelConfig.Family.STRIKE or family == DuelConfig.Family.FLURRY or family == DuelConfig.Family.LINGER:
		_apply_element_state(move.element_state())
	if move.stun_seconds > 0.0 or move.terror_seconds > 0.0 or move.effect == TechniqueData.Effect.STUN:
		_skip_attacks = 1
	if move.gesture == TechniqueData.Gesture.LURE:
		_taunt = _actor
	_emit_states()


# Lo stato di un elemento sul boss, a turni (tabella di PIANO_BOSS.md):
# dura fino alla fine del giro dopo.
func _apply_element_state(state: TypeData.ElementState) -> void:
	match state:
		TypeData.ElementState.BURN:
			_burn_stacks = mini(_burn_stacks + 1, maxi(config.burn_state_max_stacks, 1))
			_burn_state_turns = config.burn_state_turns
		TypeData.ElementState.SLOW:
			_dazed = true
			_emit_status()
		TypeData.ElementState.UNBALANCED:
			_unbalanced = true
		TypeData.ElementState.WEAKENED:
			_weakened_until_round = _round + 1
		TypeData.ElementState.CONFUSED:
			_confused = true
		TypeData.ElementState.CHARGED:
			_charged = true
		TypeData.ElementState.ARMOR_BROKEN:
			_armor_until_round = _round + 1
		TypeData.ElementState.CORRUPTED:
			_corrupted_until_round = _round + 1


# A fine giro: finiscono gli stati che duravano fino alla fine di questo giro.
func _expire_states() -> void:
	if _weakened_until_round > 0 and _round >= _weakened_until_round:
		_weakened_until_round = 0
	if _armor_until_round > 0 and _round >= _armor_until_round:
		_armor_until_round = 0
	if _corrupted_until_round > 0 and _round >= _corrupted_until_round:
		_corrupted_until_round = 0
	_emit_states()


func _emit_states() -> void:
	var names: PackedStringArray = PackedStringArray()
	if _burn_stacks > 0 and _burn_state_turns > 0:
		names.append("bruciatura ×%d" % _burn_stacks)
	if _unbalanced:
		names.append("sbilanciato")
	if _weakened_until_round > 0:
		names.append("indebolito")
	if _confused:
		names.append("confuso")
	if _charged:
		names.append("carico")
	if _armor_until_round > 0:
		names.append("armatura rotta")
	if _corrupted_until_round > 0:
		names.append("corrotto")
	if _skip_attacks > 0:
		names.append("stordito")
	boss_states_changed.emit(names)


# Confuso: il colpo hit dell'attacco lo prende lui.
func _hit_self(hit: int) -> void:
	_hits[hit] = _Hit.DONE
	var damage: int = roundi(_attack.damage_per_hit * config.confused_self_multiplier * _downed_multiplier() * _vulnerable_multiplier() * _state_taken_multiplier())
	_boss_hp = maxi(_boss_hp - damage, 0)
	hit_resolved.emit(hit, Defense.SELF, damage)
	boss_state_damage.emit("si colpisce", damage)
	boss_hp_changed.emit(_boss_hp, _boss_max_hp)
	if _boss_hp <= 0:
		_end(true)


# Quanto danno in più prende il boss dagli stati (armatura rotta, corrotto).
func _state_taken_multiplier() -> float:
	var multiplier: float = 1.0
	if _armor_until_round > 0:
		multiplier *= config.armor_broken_multiplier
	if _corrupted_until_round > 0:
		multiplier *= config.corrupted_taken_multiplier
	return multiplier


# Quanto danno fa il boss (indebolito: meno; corrotto: di più).
func _boss_dealt_multiplier() -> float:
	var multiplier: float = 1.0
	if _weakened_until_round > 0:
		multiplier *= config.weakened_multiplier
	if _corrupted_until_round > 0:
		multiplier *= config.corrupted_dealt_multiplier
	return multiplier


# Chi può salvare (sé stesso o il domatore) adesso: un mostro in piedi
# arrivato allo stadio da cui lo fa (la medusa allo stadio 3); -1 = nessuno.
func _rescuer() -> int:
	for i: int in _stage_now.size():
		var from_stage: int = _setup.fighters[i].monster.rescue_from_stage
		if from_stage > 0 and _stage_now[i] >= from_stage and not is_fighter_down(i):
			return i
	return -1


# La medusa torna allo stadio 1 (come nella partita): la vita massima perde il
# salto dell'evoluzione e torna piena. Il potere è consumato: nel duello non
# ricresce. Mosse e Potenza restano quelle di prima (semplificazione).
func _revert_to_first_stage(i: int, saved_tamer: bool) -> void:
	var fighter: DuelFighter = _setup.fighters[i]
	if config.monster_stats != null:
		var stats: MonsterStatsConfig = config.monster_stats
		var base: float = stats.max_life(fighter.monster.life, 0.0)
		_max_life[i] = maxf(_max_life[i] - base * stats.evolution_jump * (_stage_now[i] - 1), 1.0)
	_stage_now[i] = 1
	_life[i] = _max_life[i]
	fighter_stage_changed.emit(i, 1)
	fighter_life_changed.emit(i, _life[i], _max_life[i])
	fighter_saved.emit(i, saved_tamer)


## Lo stadio di adesso del mostro fighter (per le viste e le prove).
func fighter_stage(fighter: int) -> int:
	return _stage_now[fighter] if fighter >= 0 and fighter < _stage_now.size() else 1


# Vero se la voce si può usare adesso: il Focus basta, e non è uno scudo con
# lo scudo già attivo né una cura a vita piena (sarebbero Focus sprecato).
func _usable(fighter: DuelFighter, choice: int) -> bool:
	if _choice_cost(choice) > _focus:
		return false
	return _wasted_reason(fighter, choice).is_empty()


# Perché la voce sarebbe sprecata adesso (vuoto = non lo è).
func _wasted_reason(fighter: DuelFighter, choice: int) -> String:
	if choice == 0 or _choice_family(fighter, choice) != DuelConfig.Family.DEFENSE:
		return ""
	# Vita dei mostri (V10): serve se serve su almeno un bersaglio.
	var move: TechniqueData = fighter.moves[choice - 1]
	for target: int in _setup.fighters.size() + 1:
		if _target_usable(move, target):
			return ""
	return "nessuno da curare" if _heals(move) else "scudi già attivi"


func _choice_family(fighter: DuelFighter, choice: int) -> DuelConfig.Family:
	return DuelConfig.Family.STRIKE if choice == 0 else config.family_of(fighter.moves[choice - 1])


func _hits_boss(family: DuelConfig.Family) -> bool:
	return family != DuelConfig.Family.DEFENSE and family != DuelConfig.Family.BOOST


func _heals(move: TechniqueData) -> bool:
	return move.heal_fraction > 0.0 or move.effect == TechniqueData.Effect.REWIND


# In quanti colpi si divide una Raffica.
func _flurry_hits(move: TechniqueData) -> int:
	var hits: int = config.flurry_default_hits
	if move.hits > 1:
		hits = move.hits
	elif move.chain_jumps > 0:
		hits = move.chain_jumps + 1
	return clampi(hits, 1, maxi(config.flurry_max_hits, 1))


# Cosa fa in più la voce per la sua famiglia, in due parole.
func _choice_note(fighter: DuelFighter, choice: int) -> String:
	if choice == 0:
		return ""
	var move: TechniqueData = fighter.moves[choice - 1]
	match config.family_of(move):
		DuelConfig.Family.FLURRY:
			return "%d colpi" % _flurry_hits(move)
		DuelConfig.Family.LINGER:
			return "poi %d per %d turni" % [_damage(config.linger_tick_damage, fighter.power_multiplier * _move_factor(fighter, choice), move.type), config.linger_turns]
		DuelConfig.Family.CONTROL:
			return "frastorna il boss"
		DuelConfig.Family.DEFENSE:
			var wasted: String = _wasted_reason(fighter, choice)
			if not wasted.is_empty():
				return wasted
			if _heals(move):
				return "cura (scegli chi; rialza un KO)"
			return "scudo su chi scegli: annulla un colpo"
		DuelConfig.Family.BOOST:
			return "squadra +%d%% per %d giri" % [roundi((config.boost_multiplier - 1.0) * 100.0), config.boost_rounds]
	return ""


# --- Squilibrio e a terra ---

func _add_stagger() -> void:
	if _down or _stagger_max <= 0:
		return
	_stagger += 1
	if _stagger < _stagger_max:
		stagger_changed.emit(_stagger, _stagger_max)
		return
	_stagger = _stagger_max
	stagger_changed.emit(_stagger, _stagger_max)
	_down = true
	# Caduto nel suo turno: perde gli attacchi che restano e si rialza quando
	# tocca di nuovo a lui.
	_rises_on_own_turn = _state == _State.BOSS_ATTACK or _state == _State.BOSS_GAP
	if _rises_on_own_turn:
		_attacks_left = 0
	boss_downed.emit(true)
	_add_focus(config.focus_per_knockdown)


func _rise() -> void:
	_down = false
	_stagger = 0
	_stagger_max += boss.stagger_growth
	boss_downed.emit(false)
	stagger_changed.emit(_stagger, _stagger_max)


# --- Segni e reazioni ---

# Il colpo di elemento element: se è una mossa e il boss ha il segno di un
# altro elemento scatta la reazione (e il segno si consuma), altrimenti lascia
# il suo segno.
func _mark_or_react(element: TypeData, is_move: bool) -> void:
	var reaction: ReactionData = _reaction_with_mark(element) if is_move else null
	if reaction == null:
		_set_mark(element)
		return
	var damage: int = roundi(config.reaction_damage * _downed_multiplier() * _vulnerable_multiplier())
	_boss_hp = maxi(_boss_hp - damage, 0)
	_mark = null
	mark_changed.emit(_mark)
	var effect: DuelReactionRule.Effect = _reaction_effect(reaction)
	match effect:
		DuelReactionRule.Effect.VULNERABLE:
			_vulnerable_until_round = _round + 1
		DuelReactionRule.Effect.BURN:
			_burn_turns = config.burn_turns
		DuelReactionRule.Effect.DAZED:
			_dazed = true
	reaction_triggered.emit(reaction, damage, effect)
	if effect != DuelReactionRule.Effect.NONE:
		_emit_status()


func _set_mark(element: TypeData) -> void:
	if element == null:
		return
	_mark = element
	_mark_until_round = _round + 1
	mark_changed.emit(_mark)


# La reazione che un colpo di elemento element farebbe col segno di adesso.
func _reaction_with_mark(element: TypeData) -> ReactionData:
	if _mark == null or element == null or element == _mark:
		return null
	for reaction: ReactionData in chart.reactions:
		if (reaction.element_a == _mark and reaction.element_b == element) or (reaction.element_a == element and reaction.element_b == _mark):
			return reaction
	return null


func _reaction_effect(reaction: ReactionData) -> DuelReactionRule.Effect:
	for rule: DuelReactionRule in config.reaction_rules:
		if rule.reaction == reaction:
			return rule.effect
	return DuelReactionRule.Effect.NONE


func _emit_status() -> void:
	boss_status_changed.emit(_vulnerable_until_round > 0, _burn_turns, _dazed)


# --- Numeri ---

func _add_focus(amount: float) -> void:
	_focus = clampf(_focus + amount, 0.0, config.focus_max)
	focus_changed.emit(_focus, config.focus_max)


func _charge_max() -> float:
	return all_out.charge_max if all_out != null else 0.0


func _add_charge(amount: float) -> void:
	if all_out == null or amount <= 0.0:
		return
	_charge = minf(_charge + amount, _charge_max())
	all_out_changed.emit(_charge, _charge_max())


func _choice_cost(choice: int) -> float:
	return 0.0 if choice == 0 else config.move_focus_cost


func _choice_element(fighter: DuelFighter, choice: int) -> TypeData:
	return fighter.monster.primary_type if choice == 0 else fighter.moves[choice - 1].type


# Il danno che la voce fa subito al boss (zero per Difesa e Potenziamento).
func _choice_damage(fighter: DuelFighter, choice: int) -> int:
	var element: TypeData = _choice_element(fighter, choice)
	if choice == 0:
		return _damage(config.base_attack_damage, fighter.power_multiplier, element)
	# I potenziamenti sul danno presi in partita valgono in proporzione.
	var power: float = fighter.power_multiplier * _move_factor(fighter, choice)
	match _choice_family(fighter, choice):
		DuelConfig.Family.FLURRY:
			var hits: int = _flurry_hits(fighter.moves[choice - 1])
			return _damage(config.strike_damage / hits, power, element) * hits
		DuelConfig.Family.LINGER:
			return _damage(config.linger_damage, power, element)
		DuelConfig.Family.CONTROL:
			return _damage(config.control_damage, power, element)
		DuelConfig.Family.DEFENSE, DuelConfig.Family.BOOST:
			return 0
	return _damage(config.strike_damage, power, element)


# Di quanto i potenziamenti presi in partita alzano il danno della voce.
func _move_factor(fighter: DuelFighter, choice: int) -> float:
	if choice <= 0 or choice > fighter.move_damage_factors.size():
		return 1.0
	return maxf(fighter.move_damage_factors[choice - 1], 0.0)


# Il danno di un colpo sul boss com'è adesso (debolezza, a terra, vulnerabile).
func _damage(base: float, power: float, element: TypeData) -> int:
	var score: int = _matchup(element)
	var multiplier: float = 1.0
	if score > 0:
		multiplier = chart.weakness_multiplier
	elif score < 0:
		multiplier = chart.resistance_multiplier
	return roundi(base * power * multiplier * _boost_multiplier() * _downed_multiplier() * _vulnerable_multiplier() * _state_taken_multiplier())


func _boost_multiplier() -> float:
	return config.boost_multiplier if _boost_until_round > 0 else 1.0


func _downed_multiplier() -> float:
	return config.downed_damage_multiplier if _down else 1.0


func _vulnerable_multiplier() -> float:
	return config.vulnerable_multiplier if _vulnerable_until_round > 0 else 1.0


func _matchup(element: TypeData) -> int:
	return chart.matchup(element, boss.types)
