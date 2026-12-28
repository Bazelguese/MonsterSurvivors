extends Control
## Prova degli ordini del domatore nel duello (docs/PIANO_ORDINI_DOMATORE.md,
## passo O2) e delle tre azioni a round (docs/PIANO_CLASSI.md, passo S1):
## scenes/tests/test_duel_orders.tscn. Sistema vero, senza scena.
## Gioca da sola: nel pannello Output un "[ok]" o "[NO]" per controllo.
## Opzioni dopo "--": --quit-at-end, --only=<inizio del nome di un gruppo>.

const STEP: float = 0.02
const Kind = DuelOrderData.Kind
const State = DuelSystem._State
const CLASSES: PackedStringArray = ["cacciatore", "stratega", "specialista"]
const MEDUSA: String = "medusa_ciclope"
const TALPA: String = "talpa_geode"
const LUMACA: String = "lumaca_felce"
const LEMURE: String = "lemure"

var _checks: int = 0
var _failed: int = 0
var _only: String = ""
var _duel: DuelSystem
var _events: Dictionary = {}
## Azioni a round dei duelli di prova (0 = non si contano, come prima di S1).
var _actions: int = 3
var _fire: TypeData = load("res://data/types/fire.tres")
var _water: TypeData = load("res://data/types/water.tres")
var _corruption: TypeData = load("res://data/types/corruption.tres")


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
	_group("Dati", _check_data)
	_group("Giro", _check_round)
	_group("Azioni", _check_actions)
	_group("Focus", _check_focus)
	_group("Soccorri", _check_rescue)
	_group("Da solo", _check_alone)
	_group("All-Out", _check_all_out)
	_group("Debole", _check_weak)
	_group("Insieme", _with_actions.bind(0, _check_together))
	# Con una quarta azione tre mostri e un ordine stanno nello stesso round.
	_group("Elemento", _with_actions.bind(4, _check_same_element))
	_group("Senza conto", _with_actions.bind(0, _check_uncounted))
	_group("Spento", _check_off)
	print("Ordini del domatore: %s (%d controlli%s)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


func _group(title: String, checks: Callable) -> void:
	if _only.is_empty() or title.begins_with(_only):
		print("--- ", title)
		checks.call()


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failed += 1
	print(("[ok] " if ok else "[NO] ") + what)


func _same(got: Variant, want: Variant, what: String) -> void:
	var ok: bool = is_equal_approx(got, want) if (got is float or want is float) else got == want
	_check(ok, "%s: %s%s" % [what, str(got), "" if ok else " (atteso %s)" % str(want)])


# --- Attrezzi ---

func _class(title: String) -> ClassData:
	return load("res://data/classes/%s.tres" % title) as ClassData


func _fighter(monster: String, moves: Array = []) -> DuelFighter:
	var fighter: DuelFighter = DuelFighter.new()
	fighter.monster = load("res://data/monsters/%s.tres" % monster)
	fighter.stage = 1
	fighter.max_life = 100.0
	var list: Array[TechniqueData] = []
	for move: Variant in moves:
		list.append(move if move is TechniqueData else load("res://data/moves/%s.tres" % move) as TechniqueData)
	fighter.moves = list
	return fighter


# Una mossa semplice: un colpo da 100 di questo elemento, senza altro.
func _strike(element: TypeData, tweak: Callable = Callable()) -> TechniqueData:
	var move: TechniqueData = TechniqueData.new()
	move.display_name = "Colpo %s" % element.display_name
	move.type = element
	move.duel = DuelMoveData.new()
	move.duel.damage = 100.0
	move.duel.leaves_state = false
	if tweak.is_valid():
		tweak.call(move.duel)
	return move


# Un duello contro un boss debole a types con tanta vita, senza meccaniche delle
# linee nei conti (Potenza 1). Si ferma alla prima scelta.
func _new_duel(fighters: Array, tamer_class: String = "stratega", types: Array[TypeData] = [], charge: float = 0.0, tweak: Callable = Callable()) -> void:
	if _duel != null:
		_duel.free()
	var boss: BossData = (load("res://data/bosses/rampasso.tres") as BossData).duplicate() as BossData
	boss.types = types
	boss.max_hp = 100000.0
	_duel = DuelSystem.new()
	_duel.config = (load("res://data/config/duel.tres") as DuelConfig).duplicate() as DuelConfig
	_duel.chart = load("res://data/types/chart.tres")
	_duel.boss = boss
	_duel.all_out = load("res://data/config/all_out.tres")
	_duel.config.actions_per_round = _actions
	if tweak.is_valid():
		tweak.call(_duel.config)
	add_child(_duel)
	_duel.set_process(false)
	_events.clear()
	for info: Dictionary in (_duel.get_script() as Script).get_script_signal_list():
		_duel.connect(info["name"], _record.bind(info["name"]))
	var setup: DuelSetup = DuelSetup.new()
	var list: Array[DuelFighter] = []
	list.assign(fighters)
	setup.fighters = list
	setup.tamer_hp = 100
	setup.tamer_max_hp = 100
	setup.focus = 50.0
	setup.all_out_charge = charge
	setup.tamer_class = _class(tamer_class) if not tamer_class.is_empty() else null
	_fill(setup)
	_duel.start(setup)


# Per le prove che partono da questa (duel_relics_test.gd): il resto della fotografia.
func _fill(_setup: DuelSetup) -> void:
	pass


func _record(...args: Array) -> void:
	var title: String = args.pop_back()
	if not _events.has(title):
		_events[title] = []
	(_events[title] as Array).append(args.duplicate())


func _count(title: String) -> int:
	return (_events.get(title, []) as Array).size()


func _last(title: String) -> Array:
	var all: Array = _events.get(title, [])
	return all[-1] if not all.is_empty() else []


# L'orologio va fino alla prossima scelta (o al turno del boss).
func _settle() -> void:
	for k: int in 500:
		if _duel._state in [State.CHOOSING, State.ORDERING, State.TARGETING, State.INTERVENING, State.ENDED] or _turn() == DuelSystem.Side.BOSS:
			return
		_duel.advance(STEP)
	_check(false, "il duello è fermo nello stato %d" % _duel._state)


func _turn() -> int:
	return _last("turn_changed")[0]


# Il turno del boss, incassando tutto, fino al prossimo turno del giocatore.
func _next_round() -> void:
	for k: int in 5000:
		if _turn() == DuelSystem.Side.PLAYER and _duel._state in [State.CHOOSING, State.ORDERING]:
			return
		if _duel._state == State.INTERVENING:
			_duel.on_action_chosen(0)
		_duel.advance(STEP)
	_check(false, "il turno del boss non finisce")


func _act(who: int, choice: int) -> void:
	_duel.on_fighter_picked(who)
	_duel.on_action_chosen(choice)
	_settle()


func _tamer() -> int:
	return _duel._setup.fighters.size()


func _rows() -> Array[DuelOrders.Row]:
	return _duel._orders.rows()


func _index(kind: Kind) -> int:
	var rows: Array[DuelOrders.Row] = _rows()
	for k: int in rows.size():
		if rows[k].order != null and rows[k].order.kind == kind:
			return k
	return -1


func _row(kind: Kind) -> DuelOrders.Row:
	return _rows()[_index(kind)]


func _order(kind: Kind) -> void:
	_duel.on_fighter_picked(_tamer())
	_duel.on_action_chosen(_index(kind))
	_settle()


func _kill(who: int) -> void:
	_duel._fighter_down[who] = 1
	_duel._life[who] = 0.0


# Il danno scritto sulla carta della voce choice del mostro who.
func _card(who: int, choice: int = 1) -> int:
	if _duel._state == State.CHOOSING and _duel._actor == who:
		_duel._offer()
	else:
		_duel.on_fighter_picked(who)
	return (_last("choices_offered")[4] as PackedInt32Array)[choice]


func _boost(choice: int = 1) -> String:
	return (_last("choice_boosts_offered")[0] as PackedStringArray)[choice]


# --- I controlli ---

func _check_data() -> void:
	var config: DuelConfig = load("res://data/config/duel.tres")
	_check(config.orders and config.default_class == _class("stratega"), "nel gioco gli ordini sono accesi, e senza classe vale lo Stratega")
	var kinds: Array[Kind] = [Kind.WEAK_NOTCHES, Kind.LAST_BOOST, Kind.SAME_ELEMENT]
	for k: int in CLASSES.size():
		var own: DuelOrderData = _class(CLASSES[k]).duel_order
		_check(own != null and own.kind == kinds[k] and own.amount > 0.0 and not own.active_text.is_empty(), "%s: ha il suo ordine" % CLASSES[k])
		_new_duel([_fighter(TALPA), _fighter(LEMURE)], CLASSES[k])
		_same(_rows().map(func(row: DuelOrders.Row) -> String: return row.title), ["All-Out", "Concentrati", "Soccorri", DuelOrders.PASS_TITLE] if own.needs_everyone else ["All-Out", own.display_name, "Concentrati", "Soccorri", DuelOrders.PASS_TITLE], "%s: le voci" % CLASSES[k])
		for row: DuelOrders.Row in _rows():
			_check(not row.text.is_empty() and not row.text.contains("{") and (row.order == null or not row.usable or row.damage > 0 or not row.effect.is_empty()), "%s: %s dice cosa fa e cosa succederà" % [CLASSES[k], row.title])
		for row: DuelOrders.Row in _rows():
			if row.order != null:
				_check(row.text.contains("Non costa azioni") if row.order.kind == Kind.ALL_OUT else row.text.contains("Costa 1 azione"), "%s: %s dice quanto costa" % [CLASSES[k], row.title])
	_same(config.actions_per_round, 3, "nel gioco le azioni a round sono")
	_new_duel([_fighter(TALPA)], "")
	_check(_index(Kind.LAST_BOOST) == -1, "contando le azioni, un ordine che chiede a tutti di agire non c'è")


func _check_round() -> void:
	for count: int in [1, 2, 3, 4]:
		var squad: Array = []
		for name_now: String in [TALPA, LEMURE, MEDUSA, LUMACA].slice(0, count):
			squad.append(_fighter(name_now))
		_new_duel(squad)
		var can: PackedByteArray = _last("who_can_act_changed")[0]
		_check(can.size() == count + 1 and can.count(1) == count + 1, "%d mostri: si può scegliere anche il domatore" % count)
		_check(_duel._state == State.CHOOSING and _duel._actor == 0, "%d mostri: si parte dal primo mostro" % count)
		for k: int in count:
			_duel.on_fighter_selected(1)
		_check(_duel._state == State.ORDERING and _count("orders_offered") == 1, "%d mostri: D arriva al domatore dopo l'ultimo mostro" % count)
		_duel.on_fighter_selected(1)
		_check(_duel._state == State.CHOOSING and _duel._actor == 0, "%d mostri: e poi torna al primo" % count)
		_duel.on_fighter_selected(-1)
		_check(_duel._state == State.ORDERING, "%d mostri: A torna indietro sul domatore" % count)
	# Un ordine in mezzo costa un'azione, e poi tocca a chi era scelto.
	_new_duel([_fighter(TALPA), _fighter(LEMURE), _fighter(MEDUSA)])
	_act(0, 0)
	_duel.on_fighter_picked(2)
	var charge: float = _duel._charge
	var mark: TypeData = _duel._mark
	_order(Kind.FOCUS)
	_check(_duel._state == State.CHOOSING and _duel._actor == 2, "dopo l'ordine tocca ancora a chi era scelto")
	_check(_duel._charge == charge and _duel._mark == mark, "l'ordine non riempie la carica e non tocca il segno")
	_same(_last("who_can_act_changed")[0], PackedByteArray([0, 1, 1, 1]), "restano i due mostri, e il domatore si può ancora scegliere (per passare)")
	_same(_row(Kind.FOCUS).reason, "un ordine a round", "un solo ordine a round, e si dice")
	_act(2, 0)
	_same(_turn(), DuelSystem.Side.BOSS, "un ordine e due mostri: il terzo resta fuori")
	_same(_count("orders_offered"), 1, "nel turno del boss niente ordini")
	_next_round()
	_check(_duel._orders.can_order(), "il giro dopo l'ordine torna")
	# Azioni rimaste e nessuno che possa agire: tocca al domatore.
	_new_duel([_fighter(TALPA), _fighter(LEMURE)])
	_act(0, 0)
	_act(1, 0)
	_check(_duel._state == State.ORDERING and _turn() == DuelSystem.Side.PLAYER, "due mostri, un'azione rimasta: tocca al domatore")
	var rows: Array[DuelOrders.Row] = _rows()
	_check(rows[-1].order == null and rows[-1].title == DuelOrders.PASS_TITLE and rows[-1].usable, "in fondo c'è \"Passa al boss\"")
	_duel.on_action_chosen(rows.size() - 1)
	_same(_turn(), DuelSystem.Side.BOSS, "\"Passa al boss\" passa")
	_next_round()
	_act(0, 0)
	_act(1, 0)
	_duel._focus = 10.0
	_order(Kind.FOCUS)
	_same(_turn(), DuelSystem.Side.BOSS, "ordine dato per ultimo: poi tocca al boss")
	# Se nessun ordine serve, non si aspetta per niente.
	_new_duel([_fighter(TALPA)])
	_duel._focus = _duel.config.focus_max
	_act(0, 0)
	_same(_turn(), DuelSystem.Side.BOSS, "nessun ordine utile: tocca al boss da solo")


# Le tre azioni a round (docs/PIANO_CLASSI.md, sezione 2).
func _check_actions() -> void:
	var four: Callable = func() -> Array: return [_fighter(TALPA), _fighter(LEMURE), _fighter(MEDUSA), _fighter(LUMACA)]
	var three: Callable = func() -> Array: return four.call().slice(0, 3)
	_new_duel(four.call())
	_same(_last("actions_changed"), [3, 3], "si parte con tre azioni")
	_check(not _duel.is_last_action(0), "la prima mossa non è l'ultima")
	_act(0, 0)
	_act(1, 0)
	_same(_last("actions_changed"), [1, 3], "dopo due mostri ne resta una")
	_check(_duel.is_last_action(2), "con un'azione sola la mossa è l'ultima, anche se altri potrebbero agire")
	_act(2, 0)
	_same(_turn(), DuelSystem.Side.BOSS, "azioni finite: tocca al boss anche se il quarto non ha agito")
	_next_round()
	_same(_last("actions_changed"), [3, 3], "il round dopo tornano tre")
	# Chiudere prima: il domatore ha sempre "Passa al boss".
	_same(_rows()[-1].text, "Restano 3 azioni: si perdono.", "passare dice cosa si perde")
	_act(0, 0)
	_act(1, 0)
	_same(_rows()[-1].text, "Resta 1 azione: si perde.", "e lo dice anche con una sola")
	_duel.on_fighter_picked(_tamer())
	_duel.on_action_chosen(_rows().size() - 1)
	_settle()
	_same(_turn(), DuelSystem.Side.BOSS, "si può chiudere prima, con azioni avanzate")
	# L'All-Out non costa niente.
	_new_duel(three.call(), "stratega", [], 100.0)
	_act(0, 0)
	_duel.on_fighter_picked(2)
	_duel.on_all_out_chosen()
	_settle()
	_same(_count("all_out_resolved"), 1, "All-Out lanciato a metà round")
	_same(_last("actions_changed"), [2, 3], "l'All-Out non costa azioni")
	_check(_duel._can_act(1) and _duel._can_act(2) and not _duel._can_act(0), "e non toglie il turno a nessuno")
	_check(not _duel._orders.given and _row(Kind.FOCUS).usable, "né l'ordine")
	_check(_duel._state == State.CHOOSING and _turn() == DuelSystem.Side.PLAYER and _duel._actor == 2, "si continua a scegliere, da chi era scelto")
	_order(Kind.FOCUS)
	_duel._charge = 100.0
	_duel.on_all_out_chosen()
	_settle()
	_same(_count("all_out_resolved"), 2, "e si può lanciare anche dopo un ordine")
	# Azioni finite, e la terza mossa riempie l'All-Out: si aspetta.
	var full: Callable = func() -> void:
		_new_duel(four.call(), "stratega", [], 100.0)
		for k: int in 3:
			_act(k, 0)
	full.call()
	_check(_duel._state == State.ORDERING and _turn() == DuelSystem.Side.PLAYER and _row(Kind.ALL_OUT).usable, "azioni finite e All-Out pronto: si aspetta")
	_same(_row(Kind.FOCUS).reason, "azioni finite", "gli ordini no")
	_same((_last("who_can_act_changed")[0] as PackedByteArray), PackedByteArray([0, 0, 0, DuelSystem.NO_ACTIONS, 1]), "il quarto mostro è fermo, non ha agito")
	_same(_rows()[-1].text, "Nessuna azione rimasta.", "passare non fa perdere niente")
	_duel.on_fighter_picked(3)
	_check(_duel._state == State.ORDERING, "il quarto non si può scegliere")
	_order(Kind.ALL_OUT)
	_check(_count("all_out_resolved") == 1 and _turn() == DuelSystem.Side.BOSS, "lanciato l'All-Out tocca al boss da solo")
	full.call()
	_duel.on_action_chosen(_rows().size() - 1)
	_check(_turn() == DuelSystem.Side.BOSS and _duel._charge == 100.0, "passando, la carica resta")
	# Soccorri con l'ultima azione: si rialza ma non agisce.
	_new_duel(three.call())
	_act(0, 0)
	_kill(2)
	_check(not _row(Kind.RESCUE).effect.contains("non agisce"), "Soccorri con due azioni: %s" % _row(Kind.RESCUE).effect)
	_act(1, 0)
	_check(_row(Kind.RESCUE).effect.ends_with(", ma in questo round non agisce"), "Soccorri con l'ultima azione lo dice: %s" % _row(Kind.RESCUE).effect)
	_order(Kind.RESCUE)
	_check(not _duel.is_fighter_down(2) and _turn() == DuelSystem.Side.BOSS, "si rialza, e tocca al boss")
	# Un ordine che aspetta una mossa, con un'azione sola, non serve.
	var weak: Array[TypeData] = [_fire]
	var waits: Dictionary[String, Kind] = {"cacciatore": Kind.WEAK_NOTCHES, "specialista": Kind.SAME_ELEMENT}
	for title: String in waits:
		_new_duel([_fighter(TALPA), _fighter(LEMURE), _fighter(MEDUSA, [_strike(_water)])], title, weak)
		_act(0, 0)
		_check(_row(waits[title]).usable, "%s: con due azioni il suo ordine serve" % title)
		_act(1, 0)
		_same(_row(waits[title]).reason, "serve un'azione anche per la mossa", "%s: da solo no" % title)
	# Battuto dall'All-Out a metà round.
	_new_duel(three.call(), "stratega", [], 100.0)
	_act(0, 0)
	_duel._boss_hp = 1
	var offers: int = _count("choices_offered")
	_duel.on_all_out_chosen()
	_settle()
	for k: int in 100:
		_duel.advance(STEP)
	_check(_duel.is_over() and _count("choices_offered") == offers and _count("orders_offered") == 0, "vinto con l'All-Out: nessuna scelta dopo")


func _with_actions(actions: int, checks: Callable) -> void:
	_actions = actions
	checks.call()
	_actions = 3


# Le regole di prima di S1 (actions_per_round a 0): un ordine in più rispetto ai
# mostri, e l'All-Out chiude il turno.
func _check_uncounted() -> void:
	_new_duel([_fighter(TALPA), _fighter(LEMURE), _fighter(MEDUSA), _fighter(LUMACA)])
	_same(_last("actions_changed"), [0, 0], "le azioni non si contano")
	_order(Kind.FOCUS)
	_duel.on_fighter_picked(_tamer())
	_check(_duel._state == State.CHOOSING, "un solo ordine per giro: il domatore non si può più scegliere")
	for k: int in 4:
		_check(_turn() == DuelSystem.Side.PLAYER, "il mostro %d agisce" % (k + 1))
		_act(k, 0)
	_same(_turn(), DuelSystem.Side.BOSS, "ordine dato e mostri finiti: tocca al boss")
	_new_duel([_fighter(TALPA), _fighter(LEMURE)], "stratega", [], 100.0)
	_order(Kind.ALL_OUT)
	_same(_turn(), DuelSystem.Side.BOSS, "l'All-Out chiude il turno")


func _check_focus() -> void:
	_new_duel([_fighter(TALPA), _fighter(LEMURE)])
	_same(_row(Kind.FOCUS).effect, "Focus 50 → 70", "la carta dice quanto Focus torna")
	_order(Kind.FOCUS)
	_same(_duel._focus, 70.0, "Concentrati: +20 Focus")
	_same((_last("order_given")[0] as DuelOrderData).kind, Kind.FOCUS, "l'ordine è annunciato")
	_new_duel([_fighter(TALPA)])
	_duel._focus = _duel.config.focus_max - 5.0
	_same(_row(Kind.FOCUS).effect, "Focus %d → %d" % [roundi(_duel.config.focus_max) - 5, roundi(_duel.config.focus_max)], "vicino al pieno dice quello vero")
	_duel._focus = _duel.config.focus_max
	_check(not _row(Kind.FOCUS).usable and _row(Kind.FOCUS).reason == "Focus già pieno", "Focus pieno: non si può dare, e si dice perché")


func _check_rescue() -> void:
	_new_duel([_fighter(TALPA), _fighter(LEMURE), _fighter(MEDUSA)])
	_same(_row(Kind.RESCUE).reason, "nessuno è a terra", "nessun KO: Soccorri non serve")
	_kill(1)
	var row: DuelOrders.Row = _row(Kind.RESCUE)
	_check(row.usable and row.aim == 2 and row.effect == "%s in piedi con 25 di vita" % _duel._orders._name(1), "la carta dice chi e con quanta vita: %s" % row.effect)
	_act(0, 0)
	_order(Kind.RESCUE)
	_check(not _duel.is_fighter_down(1) and _duel.fighter_life(1) == 25.0, "si rialza con un quarto della vita")
	_check(_duel._state == State.CHOOSING and _duel._actor == 1, "e può agire subito")
	_act(1, 0)
	_same(_turn(), DuelSystem.Side.BOSS, "poi tocca al boss")
	_next_round()
	_kill(1)
	_same(_row(Kind.RESCUE).reason, "già dato in questo duello", "una volta per duello")
	# Due a terra: si sceglie.
	_new_duel([_fighter(TALPA), _fighter(LEMURE), _fighter(MEDUSA)])
	_kill(0)
	_kill(2)
	_duel.on_fighter_picked(1)
	_order(Kind.RESCUE)
	_check(_duel._state == State.TARGETING, "due a terra: chiede chi")
	var asked: Array = _last("support_targets_offered")
	_same(asked[3], PackedByteArray([0, 1, 0, 1, 1]), "si possono scegliere solo quelli a terra, e Indietro")
	_duel.on_support_target_chosen(0)
	_check(_duel._state == State.TARGETING, "il domatore non si può scegliere")
	_duel.on_support_target_chosen(4)
	_check(_duel._state == State.ORDERING and not _duel._orders.given, "Indietro: tornano gli ordini, niente è speso")
	_order(Kind.RESCUE)
	_duel.on_support_target_chosen(3)
	_settle()
	_check(not _duel.is_fighter_down(2) and _duel.is_fighter_down(0) and _duel._actor == 2, "si rialza quello scelto, e tocca a lui")
	# Dopo, una cura chiede ancora il suo bersaglio.
	_check(_duel._pending_order == null, "la scelta di Soccorri non resta in sospeso")


# Un mostro solo per tutto il duello: niente blocchi, e quando va a terra è finita.
func _check_alone() -> void:
	_new_duel([_fighter(LEMURE)])
	_duel._focus = 10.0
	_act(0, 0)
	_check(_duel._state == State.ORDERING and _turn() == DuelSystem.Side.PLAYER, "da solo: dopo la sua mossa tocca al domatore")
	_same(_last("actions_changed")[0], 2, "da solo: con due azioni avanzate")
	var rescue: DuelOrders.Row = _row(Kind.RESCUE)
	_check(not rescue.usable and rescue.reason == "nessuno è a terra", "da solo: Soccorri non si può dare, e dice perché")
	_order(Kind.FOCUS)
	_same(_turn(), DuelSystem.Side.BOSS, "da solo: dato l'ordine l'azione che avanza non blocca")
	_next_round()
	_check(_duel._state == State.CHOOSING and _duel._actor == 0, "da solo: il giro dopo tocca ancora a lui")
	_duel.on_fighter_picked(1)
	_duel.on_action_chosen(_rows().size() - 1)
	_settle()
	_same(_turn(), DuelSystem.Side.BOSS, "da solo: si può passare senza farlo agire")
	_duel.hurt_fighter(0, 100000)
	_check(_count("duel_ended") == 1 and _last("duel_ended")[0] == false, "da solo: a terra lui, è finita")
	var medusa: DuelFighter = _fighter(MEDUSA)
	medusa.stage = 3
	_new_duel([medusa])
	_duel.hurt_fighter(0, 100000)
	_check(_count("duel_ended") == 0 and not _duel.is_fighter_down(0) and _duel.fighter_stage(0) == 1, "da solo: la medusa pronta si salva, e il duello continua")
	_duel.hurt_fighter(0, 100000)
	_check(_count("duel_ended") == 1, "da solo: la seconda volta no")
	var mole: DuelFighter = _fighter(TALPA)
	mole.stage = 2
	_new_duel([mole])
	var dig: int = (_last("choices_offered")[1] as PackedStringArray).find("Scava")
	_act(0, dig)
	_check(dig > 0 and not _duel._targetable(0), "da solo: la talpa scava, e il boss non la trova")
	if _duel._state == State.ORDERING:
		_duel.on_action_chosen(_rows().size() - 1)
	var hp: int = _duel._tamer_hp
	var life: float = _duel.fighter_life(0)
	_next_round()
	_check(_duel._tamer_hp < hp and _duel.fighter_life(0) == life and _count("duel_ended") == 0, "da solo: con la talpa sottoterra i colpi li prende il domatore (%d → %d)" % [hp, _duel._tamer_hp])


func _check_all_out() -> void:
	_new_duel([_fighter(TALPA), _fighter(LEMURE)], "stratega", [], 60.0)
	_same(_row(Kind.ALL_OUT).reason, "carica 60 / 100", "carica a metà: dice quanto manca")
	_new_duel([_fighter(TALPA), _fighter(LEMURE)], "stratega", [], 100.0)
	var told: int = _row(Kind.ALL_OUT).damage
	_order(Kind.ALL_OUT)
	_same(_last("all_out_resolved")[0], told, "fa il danno scritto sulla carta")
	_same(_turn(), DuelSystem.Side.PLAYER, "il turno continua")
	_same(_duel._charge, 0.0, "la carica è spesa")
	_new_duel([_fighter(TALPA), _fighter(LEMURE)], "stratega", [], 100.0)
	_duel.on_all_out_chosen()
	_settle()
	_same(_count("all_out_resolved"), 1, "Q lo lancia anche dalla lista di un mostro")
	_new_duel([_fighter(TALPA), _fighter(LEMURE)], "stratega", [], 100.0)
	_duel.on_fighter_picked(_tamer())
	_duel.on_all_out_chosen()
	_settle()
	_same(_count("all_out_resolved"), 1, "e da quella del domatore")


func _check_weak() -> void:
	var weak: Array[TypeData] = [_fire]
	var squad: Callable = func() -> Array: return [_fighter(MEDUSA, [_strike(_water)]), _fighter(LEMURE, [_strike(_water), _strike(_fire)])]
	_new_duel(squad.call(), "cacciatore", weak)
	_check(_duel._matchup(_water) > 0 and _duel._matchup(_fire) <= 0, "il boss di prova è debole all'Acqua")
	_check(_row(Kind.WEAK_NOTCHES).effect.begins_with("vale per "), "la carta dice per chi vale: %s" % _row(Kind.WEAK_NOTCHES).effect)
	_order(Kind.WEAK_NOTCHES)
	_same(_last("order_active_changed")[0], "Punta il debole", "la scritta dice che è attivo")
	_card(1, 1)
	_check(_boost(1) == "+1 Squilibrio" and _boost(2) == "" and _boost(0) == "", "il cartellino sta solo sulla mossa giusta")
	_act(1, 2)
	_check(_duel._stagger == 0 and _duel._orders.active != null, "una mossa non debole non lo consuma")
	_act(0, 1)
	_same(_duel._stagger, 2, "la mossa sulla debolezza riempie due tacche")
	_same(_last("order_active_changed")[0], "", "e l'ordine è consumato")
	# La Corruzione non riempie lo Squilibrio, nemmeno così.
	var rotten: Array[TypeData] = []
	for type_name: String in ["fire", "water", "earth", "nature", "air", "lightning", "metal", "corruption"]:
		var type: TypeData = load("res://data/types/%s.tres" % type_name)
		if (load("res://data/types/chart.tres") as TypeChart).matchup(_corruption, [type] as Array[TypeData]) > 0:
			rotten = [type]
	if not rotten.is_empty():
		_new_duel([_fighter(MEDUSA, [_strike(_corruption)]), _fighter(LEMURE)], "cacciatore", rotten)
		_same(_row(Kind.WEAK_NOTCHES).reason, "nessuno può colpire una debolezza", "solo Corruzione: l'ordine non serve")
	_new_duel(squad.call(), "cacciatore", [])
	_check(not _row(Kind.WEAK_NOTCHES).usable, "senza debolezze l'ordine non si può dare")
	_new_duel(squad.call(), "cacciatore", weak)
	_duel._down = true
	_same(_row(Kind.WEAK_NOTCHES).reason, "il boss è già a terra", "boss a terra: si dice")
	# Non usato: finisce col turno.
	_new_duel(squad.call(), "cacciatore", weak)
	_order(Kind.WEAK_NOTCHES)
	_act(0, 0)
	_act(1, 0)
	_check(_duel._stagger == 0 and _duel._orders.active == null and _last("order_active_changed")[0] == "", "attacchi base: non lo usano, e finisce col turno")


func _check_together() -> void:
	var squad: Callable = func() -> Array: return [_fighter(MEDUSA, [_strike(_water)]), _fighter(LEMURE, [_strike(_water)]), _fighter(TALPA, [_strike(_water)])]
	_new_duel(squad.call())
	var plain: int = _card(2)
	_order(Kind.LAST_BOOST)
	_check(_card(2) == plain and _boost() == "", "finché restano altri la mossa non cambia")
	_act(0, 1)
	_check(_card(1) == plain and _boost() == "", "nemmeno la seconda")
	_act(1, 1)
	_same(_card(2), roundi(plain * 1.5), "l'ultima fa +50%, e la carta lo dice")
	_same(_boost(), "ordine: +50%", "col suo cartellino")
	_act(2, 1)
	_same(_last("action_resolved")[3], roundi(plain * 1.5), "e lo fa davvero")
	# Dato per ultimo, quando ne resta uno.
	_new_duel(squad.call())
	_act(0, 0)
	_act(1, 0)
	_check(_row(Kind.LAST_BOOST).effect.contains(_duel._orders._name(2)) and _row(Kind.LAST_BOOST).aim == 3, "ne resta uno: la carta dice chi (%s)" % _row(Kind.LAST_BOOST).effect)
	_order(Kind.LAST_BOOST)
	_same(_card(2), roundi(plain * 1.5), "vale subito")
	# Chi è KO non conta.
	_new_duel(squad.call())
	_kill(1)
	_order(Kind.LAST_BOOST)
	_act(0, 1)
	_same(_card(2), roundi(plain * 1.5), "un KO non impedisce il bonus")
	# Dentro il tetto dei bonus aperti.
	_new_duel(squad.call())
	_act(0, 0)
	_act(1, 0)
	_duel._boost_bonus = 0.9
	_duel._boost_until_round = 5
	_order(Kind.LAST_BOOST)
	_same(_card(2), roundi(plain * (1.0 + _duel.config.open_bonus_cap)), "sommato agli altri bonus non passa il tetto")
	_act(2, 0)
	_new_duel(squad.call())
	for k: int in 3:
		_act(k, 0)
	_same(_row(Kind.LAST_BOOST).reason, "hanno già agito tutti", "mostri finiti: non serve più")


func _check_same_element() -> void:
	var weak: Array[TypeData] = [_fire]
	var squad: Callable = func() -> Array: return [_fighter(MEDUSA, [_strike(_water)]), _fighter(LEMURE, [_strike(_fire), _strike(_fire, func(data: DuelMoveData) -> void: data.delayed = true)]), _fighter(TALPA, [_strike(_fire)])]
	_new_duel(squad.call(), "specialista", weak)
	_same(_row(Kind.SAME_ELEMENT).reason, "prima deve agire un mostro", "a inizio giro non si può")
	var resisted: int = _card(1)
	var strong: int = _card(0)
	_act(0, 1)
	_check(_row(Kind.SAME_ELEMENT).usable and _row(Kind.SAME_ELEMENT).effect.contains(_water.display_name), "la carta dice l'elemento: %s" % _row(Kind.SAME_ELEMENT).effect)
	_check(_duel._reaction_with_mark(_fire) != null, "il segno d'Acqua col Fuoco farebbe una reazione")
	_order(Kind.SAME_ELEMENT)
	_same(_last("order_active_changed")[0], "Stesso elemento: %s" % _water.display_name, "la scritta dice l'elemento")
	var damage: int = _card(1)
	var costs: PackedFloat32Array = _last("choices_offered")[3]
	_same([costs[1], costs[2] > 0.0], [0.0, true], "la mossa che lo usa è gratis, quella in ritardo no")
	_same(_boost(1), "ordine: gratis, +20%", "e il cartellino lo dice")
	_duel._focus = 0.0
	_same(damage, roundi(strong / 1.0 * 1.2), "la carta: danno d'Acqua sulla debolezza, +20%")
	_check(damage > resisted, "più di prima (%d)" % resisted)
	var offer: Array = _last("choices_offered")
	_check((offer[2] as Array)[1] == _water and (offer[5] as PackedInt32Array)[1] > 0 and (offer[7] as PackedStringArray)[1] == "", "la carta: Acqua, debole, nessuna reazione")
	_check((offer[2] as Array)[2] == _fire and _boost(2) == "", "una mossa che scoppia dopo resta com'è")
	_check((offer[2] as Array)[0] == _duel._setup.fighters[1].monster.primary_type, "l'attacco base resta del suo elemento")
	var reactions: int = _count("reaction_triggered")
	_act(1, 1)
	_check(_duel._focus >= 0.0 and _count("reaction_triggered") == reactions and _last("action_resolved")[0] == 1, "si gioca anche senza Focus")
	_check(_last("action_resolved")[2] == _water and _last("action_resolved")[3] == damage, "il colpo è d'Acqua e fa quel danno")
	_same(_count("reaction_triggered"), reactions, "non scatta la reazione")
	_same(_duel._stagger, 2, "e riempie lo Squilibrio come una debolezza")
	_check(_duel._orders.active == null, "l'ordine è consumato")
	_card(2)
	_same((_last("choices_offered")[2] as Array)[1], _fire, "la mossa dopo torna del suo elemento")
	# L'attacco base e una mossa in ritardo non lo consumano.
	_new_duel(squad.call(), "specialista", weak)
	_act(0, 0)
	_order(Kind.SAME_ELEMENT)
	_act(1, 2)
	_check(_duel._orders.active != null, "una mossa in ritardo non lo consuma")
	_act(2, 0)
	_check(_duel._orders.active == null and _turn() == DuelSystem.Side.BOSS, "finito il turno non resta niente")
	_next_round()
	_same(_last("action_resolved")[2], _fire, "lo scoppio del giro dopo è del suo elemento")


func _check_off() -> void:
	_new_duel([_fighter(TALPA), _fighter(LEMURE)], "cacciatore", [], 100.0, func(config: DuelConfig) -> void: config.orders = false)
	_same((_last("who_can_act_changed")[0] as PackedByteArray).size(), 2, "ordini spenti: il domatore non si può scegliere")
	_act(0, 0)
	_act(1, 0)
	_check(_turn() == DuelSystem.Side.BOSS and _count("orders_offered") == 0, "il turno passa da solo")
	_next_round()
	_duel.on_all_out_chosen()
	_settle()
	_same(_count("all_out_resolved"), 1, "Q lancia l'All-Out come prima")
