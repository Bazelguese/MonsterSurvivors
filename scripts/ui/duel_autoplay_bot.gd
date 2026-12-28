extends Node
## Il bot del duello della partita automatica (scenes/tests/test_autoplay.tscn
## con --duel, passo V11 della vita dei mostri). Lo aggiunge la partita
## automatica alla radice dell'albero, così resta vivo quando si apre la scena
## del duello (scenes/boss_duel_run.tscn). Lì gioca coi tasti, come una persona:
## - nella vista generale guarda i mostri che devono ancora agire (D): se uno ha
##   una riga accesa ("CHIUDE!") gli va addosso (Invio) e usa quella;
## - altrimenti sceglie coi tasti 1-6: l'All-Out (Q) quando è pieno; poi la mossa
##   pagabile col confronto migliore (debole > neutro > resiste), a parità prima
##   chi prepara, poi chi spinge, e cambiando mossa ogni volta; l'attacco base
##   se non può pagare niente;
## - quando tocca al domatore dà un ordine: Soccorri se qualcuno è a terra, quello
##   della classe, Concentrati; "Passa al boss" se non ne serve nessuno;
## - nella lista "su chi?" di una Difesa sceglie un mostro a terra (la cura lo
##   rialza), altrimenti il primo bersaglio dove serve; se non serve a nessuno,
##   Indietro e attacco base;
## - quando il boss annuncia un attacco fa intervenire il mostro e la mossa che
##   salvano di più (guarda tutti con D), coi tasti 1-5;
## - all'anello sul domatore preme Spazio poco prima che si chiuda; con miss_every
##   a N lascia passare un intervento e un anello ogni N (per vedere feriti e KO).
## Scrive nel pannello Output cosa succede: "[duello bot 12.3 s] ...".
## Solo per le prove: non è nel gioco.
class_name DuelAutoplayBot

## Quanto aspetta prima di scegliere (secondi), perché nel video si veda la lista.
const THINK_SECONDS: float = 1.1
## Quanto manca al colpo quando para (dentro la finestra della parata).
const PARRY_AT: float = 0.04
## Secondi dopo la fine del duello prima di chiudere (con quit_at_end).
const AFTER_END_SECONDS: float = 4.0
const PICK_KEYS: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6]

var quit_at_end: bool = false
## Un colpo del boss ogni tanti non lo para (0 = para sempre).
var miss_every: int = 0

var _duel: DuelSystem
var _elapsed: float = 0.0
var _choose_at: float = -1.0
var _target_at: float = -1.0
## Interventi: quando scegliere, le voci di ogni mostro già guardato, chi è scelto.
var _help_at: float = -1.0
## Al buio: chi crede che il boss stia puntando, e le voci di chi si può coprire.
var _believed: int = 0
var _covers: Array[DuelInterventions.Row] = []
var _help_rows: Dictionary = {}
var _helper: int = -1
var _help_count: int = 0
var _helps_asked: int = 0
var _helps_done: int = 0
var _presses: PackedFloat32Array = PackedFloat32Array()
var _offers: int = 0
var _rings: int = 0
var _affordable: PackedByteArray = PackedByteArray()
var _matchups: PackedInt32Array = PackedInt32Array()
var _names: PackedStringArray = PackedStringArray()
var _target_usable: PackedByteArray = PackedByteArray()
var _charge_full: bool = false
## Gli ordini del domatore: le voci offerte (vuote = tocca a un mostro), se in
## questo giro si può ancora darne uno, e quanti ne ha dati.
var _order_rows: Array[DuelOrders.Row] = []
var _can_order: bool = false
## L'elenco dei bersagli che arriva è "al posto di chi?".
var _swapping: bool = false
var _orders: PackedStringArray = PackedStringArray()
var _swaps: PackedStringArray = PackedStringArray()
## Ruoli e righe accese dell'ultima offerta, chi può agire, chi è già stato guardato.
var _roles: PackedInt32Array = PackedInt32Array()
var _closes: PackedByteArray = PackedByteArray()
var _notes: PackedStringArray = PackedStringArray()
var _can_act: int = 0
## Le azioni che restano nel round, su quante (0 = non si contano).
var _actions_left: int = 0
var _actions_total: int = 0
var _looked: int = 0
## Una chiusura accesa che può ancora crescere (Stratega) è stata lasciata per
## cercare chi la rinforza, e la ricerca è finita.
var _left_lit: bool = false
var _searched: bool = false
## Dopo un "Indietro" dalla lista dei bersagli: la prossima scelta è l'attacco base.
var _force_base: bool = false
var _ended_at: float = -1.0
var _round: int = 1
var _fighter_names: PackedStringArray = PackedStringArray()
# Il resoconto.
var _parried: int = 0
var _dodged: int = 0
var _taken: int = 0
var _blocked: int = 0
var _self_hits: int = 0
var _moves_used: int = 0
var _base_attacks: int = 0
var _all_outs: int = 0
var _closed: int = 0
var _monster_hits: int = 0
var _knockouts: PackedStringArray = PackedStringArray()
var _revives: PackedStringArray = PackedStringArray()
var _saves: PackedStringArray = PackedStringArray()
var _states_seen: Dictionary = {}


func _ready() -> void:
	# Ci si collega appena il duello entra nell'albero, prima che parta (la
	# scena lo fa partire nel suo _ready, con la prima scelta già offerta).
	get_tree().node_added.connect(func(node: Node) -> void:
		if _duel == null and node is DuelSystem:
			_hook(node as DuelSystem))


func _process(delta: float) -> void:
	_elapsed += delta
	if _duel == null:
		return
	if _ended_at >= 0.0:
		if quit_at_end and _elapsed >= _ended_at + AFTER_END_SECONDS:
			var end: EndScreen = get_tree().current_scene.get_node_or_null(^"EndScreen") as EndScreen
			if end != null and end.is_open():
				_log("RACCONTO DELLA PARTITA: " + end.story().told(end.config.most_steps))
			_ended_at = INF
			get_tree().quit()
		return
	if _choose_at >= 0.0 and _elapsed >= _choose_at:
		_choose_at = -1.0
		_choose()
	if _target_at >= 0.0 and _elapsed >= _target_at:
		_target_at = -1.0
		_choose_target()
	if _help_at >= 0.0 and _elapsed >= _help_at:
		_help_at = -1.0
		_choose_help()
	while not _presses.is_empty() and _presses[0] <= _elapsed:
		_presses.remove_at(0)
		_tap(KEY_SPACE)


func _hook(duel: DuelSystem) -> void:
	_duel = duel
	_duel.duel_started.connect(_on_duel_started)
	_duel.turn_changed.connect(func(side: int, round_number: int) -> void:
		_round = round_number
		if side == DuelSystem.Side.BOSS:
			_log("giro %d: tocca al boss" % round_number))
	_duel.who_can_act_changed.connect(func(can_act: PackedByteArray, _current: int) -> void: 
		var count: int = _duel.fighter_count()
		_can_act = can_act.slice(0, count).count(1)
		_can_order = can_act.size() > count and can_act[count] == 1)
	_duel.actions_changed.connect(func(left: int, total: int) -> void:
		_actions_left = left
		_actions_total = total)
	_duel.orders_offered.connect(func(rows: Array[DuelOrders.Row]) -> void:
		_order_rows = rows
		_choose_at = _elapsed + THINK_SECONDS)
	_duel.order_given.connect(func(order: DuelOrderData, target: int, _element: TypeData) -> void:
		_orders.append("%s al giro %d" % [order.display_name, _round])
		_log("ORDINE: %s%s" % [order.display_name, " su %s" % _name(target - 1) if target > 0 else ""]))
	_duel.fighter_swapped.connect(func(slot: int, comer: DuelFighter, stage: int) -> void:
		var title: String = comer.monster.name_at(stage - 1)
		_swaps.append("%s al posto di %s al giro %d" % [title, _name(slot), _round])
		_log("CAMBIO: entra %s, esce %s" % [title, _name(slot)])
		_fighter_names[slot] = title)
	_duel.order_active_changed.connect(func(text: String) -> void: _log("ordine attivo: %s" % (text if not text.is_empty() else "nessuno")))
	_duel.choice_marks_offered.connect(func(roles: PackedInt32Array, closes: PackedByteArray) -> void:
		_roles = roles
		_closes = closes)
	_duel.move_closed.connect(func(fighter: int, _choice: int, text: String) -> void:
		_closed += 1
		_log("%s: %s" % [_name(fighter), text]))
	_duel.choices_offered.connect(_on_choices_offered)
	_duel.support_targets_offered.connect(_on_targets_offered)
	_duel.all_out_changed.connect(func(charge: float, maximum: float) -> void: _charge_full = charge >= maximum)
	_duel.interveners_changed.connect(func(can: PackedByteArray, _done: PackedByteArray, _current: int) -> void: _help_count = can.count(1))
	_duel.interventions_offered.connect(func(fighter: int, rows: Array[DuelInterventions.Row]) -> void:
		_helper = fighter
		_help_rows[fighter] = rows
		_help_at = _elapsed + (THINK_SECONDS if _help_rows.size() == 1 else THINK_SECONDS * 0.4))
	_duel.gaze_told.connect(func(over: PackedInt32Array, prey: int, _seconds: Vector2) -> void:
		# Una volta su quattro guarda male.
		_believed = prey if _helps_asked % 4 != 3 else over[(over.find(prey) + 1) % over.size()]
		_log("IL BUIO: punta %d, crede %d" % [prey, _believed]))
	_duel.covers_offered.connect(func(_f: int, _c: int, rows: Array[DuelInterventions.Row]) -> void:
		_covers = rows
		_help_at = _elapsed + THINK_SECONDS * 0.4)
	_duel.intervention_confirmed.connect(func(fighter: int, choice: int, _style: int, _e: TypeData, _aimed: int) -> void:
		if fighter >= 0:
			_helps_done += 1
			_log("INTERVIENE %s: %s" % [_name(fighter), (_help_rows[fighter][choice] as DuelInterventions.Row).title])
		else:
			_log("nessuno interviene")
		_help_rows.clear())
	_duel.special_warned.connect(func(attack: BossAttackData, active: bool) -> void: _log("attacco speciale %s: %s" % [attack.display_name, "si carica" if active else "passato o perso"]))
	_duel.tamer_ring_ended.connect(func(ring: int, on_time: bool) -> void: _log("anello sul domatore (%s): %s" % ["ultima salvezza" if ring == DuelSystem.Ring.LAST_STAND else "speciale", "a tempo" if on_time else "fuori tempo"]))
	_duel.tamer_ring_started.connect(func(_ring: int, seconds: float, _c: Color) -> void:
		_rings += 1
		if miss_every <= 0 or _rings % miss_every != 0:
			_presses.append(_elapsed + maxf(seconds - PARRY_AT, 0.0)))
	_duel.hit_resolved.connect(_on_hit_resolved)
	_duel.boss_target_changed.connect(func(fighter: int) -> void:
		if fighter >= 0:
			_monster_hits += 1
			_log("il boss mira a %s" % _name(fighter)))
	_duel.boss_attack_started.connect(func(attack: BossAttackData, _i: int) -> void: _log("il boss attacca: %s" % attack.display_name))
	_duel.action_resolved.connect(func(fighter: int, choice: int, _e: TypeData, damage: int, matchup: int) -> void:
		_log("%s: %s, %d di danno%s" % [_name(fighter), _names[choice] if choice < _names.size() else "?", damage,
				" (debole!)" if matchup > 0 else (" (resiste)" if matchup < 0 else "")]))
	_duel.support_resolved.connect(func(fighter: int, choice: int, _f: int) -> void:
		_log("%s: %s (Difesa o Potenziamento)" % [_name(fighter), _names[choice] if choice < _names.size() else "?"]))
	_duel.all_out_resolved.connect(func(damage: int) -> void:
		_all_outs += 1
		_log("ALL-OUT: %d di danno" % damage))
	_duel.fighter_life_changed.connect(func(fighter: int, life: float, max_life: float) -> void:
		_log("vita di %s: %.0f/%.0f" % [_name(fighter), life, max_life]))
	_duel.fighter_knocked_out.connect(func(fighter: int) -> void:
		_knockouts.append("%s al giro %d" % [_name(fighter), _round])
		_log("%s KO" % _name(fighter)))
	_duel.fighter_revived.connect(func(fighter: int) -> void:
		_revives.append("%s al giro %d" % [_name(fighter), _round])
		_log("%s rialzato dalla cura" % _name(fighter)))
	_duel.fighter_saved.connect(func(fighter: int, saved_tamer: bool) -> void:
		_saves.append("%s %s al giro %d" % [_name(fighter), "salva il domatore" if saved_tamer else "salva sé stessa", _round])
		_log("MEDUSA: %s %s" % [_name(fighter), "salva il domatore" if saved_tamer else "si salva"]))
	_duel.boss_states_changed.connect(func(names: PackedStringArray) -> void:
		for state: String in names:
			_states_seen[state.get_slice(" ", 0)] = true
		_log("stati del boss: %s" % (", ".join(names) if not names.is_empty() else "nessuno")))
	_duel.boss_state_damage.connect(func(kind: String, damage: int) -> void: _log("%s: %d di danno" % [kind, damage]))
	_duel.boss_attack_skipped.connect(func() -> void: _log("il boss perde un attacco"))
	_duel.boss_downed.connect(func(down: bool) -> void:
		if down:
			_log("BOSS A TERRA"))
	_duel.boss_hp_changed.connect(func(hp: int, max_hp: int) -> void: _log("vita del boss %d/%d" % [hp, max_hp]))
	_duel.tamer_hp_changed.connect(func(hp: int, max_hp: int) -> void: _log("vita del domatore %d/%d" % [hp, max_hp]))
	_duel.duel_ended.connect(_on_duel_ended)
	_log("collegato al duello")


func _on_duel_started(setup: DuelSetup, _boss: BossData) -> void:
	_fighter_names = PackedStringArray()
	var lines: PackedStringArray = PackedStringArray()
	for i: int in setup.fighters.size():
		var fighter: DuelFighter = setup.fighters[i]
		var stage_name: String = fighter.monster.name_at(fighter.stage - 1)
		_fighter_names.append(stage_name)
		lines.append("%s stadio %d, vita %.0f/%.0f%s, %d mosse" % [stage_name, fighter.stage, _duel.fighter_life(i), _duel.fighter_max_life(i),
				" (KO)" if _duel.is_fighter_down(i) else "", fighter.moves.size()])
	_log("SQUADRA NEL DUELLO: %s; domatore %d/%d, Focus %.0f, All-Out %.0f" % ["; ".join(lines), setup.tamer_hp, setup.tamer_max_hp, setup.focus, setup.all_out_charge])


# Dalla vista generale si va addosso al mostro scelto, come farebbe una persona.
func _go_near() -> void:
	var huds: Array[Node] = get_tree().root.find_children("*", "DuelHud", true, false)
	if not huds.is_empty() and (huds[0] as DuelHud).state.picks_who():
		_tap(KEY_ENTER)


func _on_choices_offered(_fighter: int, names: PackedStringArray, _el: Array[TypeData], _costs: PackedFloat32Array, _dmg: PackedInt32Array, matchups: PackedInt32Array, affordable: PackedByteArray, _r: PackedStringArray, notes: PackedStringArray) -> void:
	_offers += 1
	_notes = notes
	_names = names
	_matchups = matchups
	_affordable = affordable
	_order_rows = []
	_choose_at = _elapsed + THINK_SECONDS


func _on_targets_offered(_fighter: int, _choice: int, _names_now: PackedStringArray, usable: PackedByteArray) -> void:
	_target_usable = usable
	_target_at = _elapsed + THINK_SECONDS * 0.7


func _choose() -> void:
	# L'All-Out è gratis; se non si contano le azioni è l'ordine del giro, e aspetta.
	if _charge_full and (_can_order or _actions_total > 0 or not _duel.config.orders):
		_tap(KEY_Q)
		return
	if not _order_rows.is_empty():
		_choose_order()
		return
	var best: int = 0
	var lit: int = _closes.find(1)
	var grows: bool = lit > 0 and lit < _notes.size() and _notes[lit].contains("se prepara un altro")
	if not _force_base and lit > 0 and (not grows or _searched):
		_use(lit)
		return
	# Chi rinforza la chiusura di un compagno lo dice sulla carta.
	if not _force_base:
		for j: int in range(1, mini(_notes.size(), _affordable.size())):
			if _affordable[j] == 1 and (" " + _notes[j]).contains(" rinforza ") and not _notes[j].contains("ma poi manc"):
				_use(j)
				return
	_left_lit = _left_lit or grows
	# Nessuna chiusura qui: guarda gli altri prima di decidere.
	_looked += 1
	if not _force_base and _looked <= _can_act + int(_can_order) and _can_act + int(_can_order) > 1:
		_tap(KEY_D)
		return
	if _left_lit and not _force_base and _looked <= 3 * (_can_act + 1):
		# Nessuno la rinforza: si torna da chi chiude.
		_searched = true
		_tap(KEY_D)
		return
	_looked = 0
	_left_lit = false
	_searched = false
	_go_near()
	if _force_base:
		_force_base = false
		_base_attacks += 1
		_tap(PICK_KEYS[0])
		return
	var best_score: int = -100
	var count: int = _affordable.size()
	for step: int in range(1, count):
		# A parità di confronto, ogni volta da una mossa diversa.
		var j: int = 1 + ((step - 1 + _offers) % maxi(count - 1, 1))
		if _affordable[j] != 1:
			continue
		var score: int = 10 * (_matchups[j] if j < _matchups.size() else 0) - (_roles[j] if j < _roles.size() else 0)
		# Chi apre la chiusura di un compagno lo dice sulla carta ("riapre" è di Rend).
		if j < _notes.size() and (" " + _notes[j]).contains(" apre ") and not _notes[j].contains("ma poi manc"):
			score += 15
		if score > best_score:
			best_score = score
			best = j
	if best == 0:
		_base_attacks += 1
	else:
		_moves_used += 1
	_tap(PICK_KEYS[mini(best, PICK_KEYS.size() - 1)])


func _use(choice: int) -> void:
	_looked = 0
	_left_lit = false
	_searched = false
	_moves_used += 1
	_go_near()
	_tap(PICK_KEYS[mini(choice, PICK_KEYS.size() - 1)])


# Un ordine da persona: prima chi è a terra, poi quello della classe se serve
# adesso; Concentrati quando il Focus manca, o se i mostri hanno finito.
func _choose_order() -> void:
	var pick: int = -1
	var best: int = 0
	for k: int in _order_rows.size():
		var row: DuelOrders.Row = _order_rows[k]
		# Si passa al boss solo quando i mostri hanno finito.
		# Chi entra dopo una mossa che fa uscire (Hit and Run) non è un ordine: le righe non ne hanno uno.
		var enters: bool = row.entrant >= 0 and _order_rows[-1].goes_back
		if not row.usable or (row.order == null and _can_act > 0 and not enters):
			continue
		var score: int = 1
		if row.goes_back:
			score = 0
		elif enters:
			# Chi entra: chi ha più vita.
			score = 1 + roundi(_duel._bench.seats[row.entrant].life)
		elif row.order != null:
			match row.order.kind:
				DuelOrderData.Kind.SWAP:
					score = _swap_score()
				DuelOrderData.Kind.RESCUE:
					score = 5
				DuelOrderData.Kind.PROTECT:
					# Gratis, e resta offerto: la medusa protegge già il domatore.
					score = 0
				DuelOrderData.Kind.FOCUS:
					score = 4 if _duel._focus < 30.0 else (2 if _can_act == 0 else 0)
				_:
					score = 3 if _actions_total == 0 or _actions_left > _can_act else 0
		if score > best:
			best = score
			pick = k
	_swapping = pick >= 0 and _order_rows[pick].order != null and _order_rows[pick].order.kind == DuelOrderData.Kind.SWAP
	_order_rows = []
	if pick < 0:
		# Adesso non serve: si torna ai mostri.
		_tap(KEY_D)
		return
	_go_near()
	_tap(PICK_KEYS[mini(pick, PICK_KEYS.size() - 1)])


# Il cambio con la riserva: per primo se uno è a terra, poi se uno sta per cadere e
# un'azione avanza, o quando i mostri hanno finito.
func _swap_score() -> int:
	var weakest: int = _weakest()
	if _duel.is_fighter_down(weakest):
		return 6
	if _duel.fighter_life(weakest) < _duel.fighter_max_life(weakest) * 0.35 and _actions_left > _can_act:
		return 4
	return 3 if _can_act == 0 else 0


# Il mostro in campo messo peggio.
func _weakest() -> int:
	var worst: int = 0
	for i: int in _duel.fighter_count():
		if _duel.fighter_life(i) / _duel.fighter_max_life(i) < _duel.fighter_life(worst) / _duel.fighter_max_life(worst):
			worst = i
	return worst


# Guarda le voci di tutti quelli che possono intervenire, poi va da chi ha la
# migliore e la sceglie.
func _choose_help() -> void:
	if not _covers.is_empty():
		var on: int = 0
		for k: int in _covers.size():
			if _covers[k].cover == _believed:
				on = k
		_covers = []
		_tap(PICK_KEYS[on])
		return
	if _help_rows.size() < _help_count:
		_tap(KEY_D)
		return
	_helps_asked += 1
	if miss_every > 0 and _helps_asked % miss_every == 0:
		_tap(PICK_KEYS[0])
		return
	var best: Vector2i = Vector2i(_helper, 0)
	var best_score: float = -INF
	for fighter: int in _help_rows:
		var rows: Array[DuelInterventions.Row] = _help_rows[fighter]
		for k: int in rows.size():
			if rows[k].usable and _worth(rows[k].outcome) > best_score:
				best_score = _worth(rows[k].outcome)
				best = Vector2i(fighter, k)
	if best.x != _helper:
		# Le voci restano quelle: al giro dopo si è un passo più vicini.
		_helps_asked -= 1
		_tap(KEY_D)
		return
	_tap(PICK_KEYS[best.y])


func _worth(end: DuelInterventions.Outcome) -> float:
	end = end.cases.get(_believed, end)
	var out: float = end.boss_damage * 0.5 - end.falls.size() * 200.0
	for who: int in end.losses:
		out -= end.losses[who] * (1.5 if who == 0 else 1.0)
	for who: int in end.shields:
		out += end.shields[who] * 0.5
	for who: int in end.heals:
		out += end.heals[who] * 0.7
	return out


# Bersaglio della Difesa: un mostro a terra, poi il primo dove serve.
func _choose_target() -> void:
	var count: int = _target_usable.size()
	var pick: int = _weakest() + 1 if _swapping else -1
	_swapping = false
	for i: int in range(1, count - 1):
		if _target_usable[i] == 1 and _duel.is_fighter_down(i - 1):
			pick = i
			break
	if pick == -1:
		pick = _target_usable.find(1)
	if pick == -1 or pick >= count - 1:
		# Non serve a nessuno: Indietro (le voci tornano), poi l'attacco base.
		_force_base = true
		_moves_used -= 1
		_tap(PICK_KEYS[mini(count - 1, PICK_KEYS.size() - 1)])
		return
	_tap(PICK_KEYS[mini(pick, PICK_KEYS.size() - 1)])


func _on_hit_resolved(_hit: int, result: DuelSystem.Defense, damage: int) -> void:
	match result:
		DuelSystem.Defense.PARRIED:
			_parried += 1
		DuelSystem.Defense.DODGED:
			_dodged += 1
		DuelSystem.Defense.BLOCKED:
			_blocked += 1
		DuelSystem.Defense.SELF:
			_self_hits += 1
			_log("il boss confuso si colpisce: %d" % damage)
		_:
			_taken += 1


func _on_duel_ended(won: bool) -> void:
	_ended_at = _elapsed
	_log("DUELLO FINITO: %s al giro %d" % ["VITTORIA" if won else "sconfitta", _round])
	_log("colpi del boss: %d parati, %d schivati, %d presi, %d annullati da uno scudo, %d su sé stesso; attacchi sui mostri %d" % [_parried, _dodged, _taken, _blocked, _self_hits, _monster_hits])
	_log("interventi: %d su %d attacchi" % [_helps_done, _helps_asked])
	_log("mosse %d (%d chiudono), attacchi base %d, All-Out %d; stati visti: %s" % [_moves_used, _closed, _base_attacks, _all_outs, ", ".join(_states_seen.keys()) if not _states_seen.is_empty() else "nessuno"])
	_log("ordini: %s" % ("; ".join(_orders) if not _orders.is_empty() else "nessuno"))
	_log("cambi: %s" % ("; ".join(_swaps) if not _swaps.is_empty() else "nessuno"))
	_log("KO: %s; rialzi: %s; medusa: %s" % ["; ".join(_knockouts) if not _knockouts.is_empty() else "nessuno",
			"; ".join(_revives) if not _revives.is_empty() else "nessuno", "; ".join(_saves) if not _saves.is_empty() else "niente"])


func _name(fighter: int) -> String:
	return _fighter_names[fighter] if fighter >= 0 and fighter < _fighter_names.size() else "mostro %d" % (fighter + 1)


func _tap(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)


func _log(text: String) -> void:
	print("[duello bot %.1f s] %s" % [_elapsed, text])
