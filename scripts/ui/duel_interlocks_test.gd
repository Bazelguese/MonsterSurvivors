extends "res://scripts/ui/duel_passives_test.gd"
## Prova degli incastri nel duello (docs/DESIGN.md, "Gli incastri"): scenes/tests/
## test_duel_interlocks.tscn. Sistema vero, senza scena. Gli otto in attacco e in difesa, la
## carta che lo dice prima, una volta per giro; più tutte le mosse vere con tutti gli stati, e
## duelli a caso in cui la previsione di ogni intervento deve essere quella giusta.
## Opzioni dopo "--": --quit-at-end, --only=<inizio di un gruppo>.

const LOCKS: InterlockConfig = preload("res://data/config/interlocks.tres")
const Sk := TechniqueData.Skeleton
const FOLDERS: PackedStringArray = ["air", "body", "common", "corruption", "earth", "fire", "lightning", "metal", "nature", "signatures", "water"]

var _on: bool = true


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
	_group("Bruciatura", _check_burn)
	_group("Rallentato", _check_slow)
	_group("Sbilanciato", _check_unbalanced)
	_group("Indebolito", _check_weakened)
	_group("Confuso", _check_confused)
	_group("Carico", _check_charged)
	_group("Armatura", _check_armor)
	_group("Corrotto", _check_corrupted)
	_group("Una volta", _check_once)
	_group("Spenti", _check_off)
	_group("Tutte le mosse", _check_every_move)
	_group("Difese", _check_every_help)
	print("Incastri nel duello: %s (%d controlli%s)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


# --- Attrezzi ---

# Un duello senza preparazioni, classi e reazioni: contano solo stati e mosse.
func _with_moves(moves: Array, others: Array = [], types: Array[TypeData] = []) -> void:
	var on: bool = _on
	var talpa: MonsterData = load("res://data/monsters/%s.tres" % TALPA)
	var fitted: Array = moves.map(func(move: Variant) -> TechniqueData: return move if move is TechniqueData else (load("res://data/moves/%s.tres" % move) as TechniqueData).fitted_to(talpa, 2))
	_play([_plain(TALPA, fitted), _plain(LEMURE, others), _plain(FURETTO)], "stratega", [], func(config: DuelConfig) -> void:
		config.preparations = false
		config.class_rules = false
		if not on:
			config.interlocks = null, types)
	_duel.chart = _duel.chart.duplicate() as TypeChart
	_duel.chart.reactions = []


func _skill(skeletons: int, tweak: Callable = Callable(), element: TypeData = _water) -> TechniqueData:
	var move: TechniqueData = _strike(element, tweak)
	move.skeletons = skeletons
	return move


# Una mossa che lascia solo un effetto.
func _leaving(skeletons: int, kind: DuelMoveEffect.Kind, tweak: Callable = Callable(), turns: int = 2) -> TechniqueData:
	var move: TechniqueData = _effect(kind, tweak, turns)
	move.skeletons = skeletons
	return move


func _give(state: S, amount: int = 1) -> void:
	_duel._states.apply(state, amount)


func _boss_states() -> DuelStates:
	return _duel._states


# La nota sulla carta della voce choice del mostro who.
func _note(who: int, choice: int) -> String:
	_duel._actor = who
	_duel._offer()
	return (_last("choices_offered")[8] as PackedStringArray)[choice]


func _locked(note: String) -> String:
	for part: String in note.split(" · "):
		if part.contains("Incastro: "):
			return part.substr(part.find("Incastro: ") + 10)
	return ""


# Quante volte è scattato l'incastro dello stato.
func _fired(state: S) -> int:
	return (_events.get("interlock_worked", []) as Array).filter(func(args: Array) -> bool: return (args[0] as InterlockData).state == state).size()


# Con lo stato la carta dice l'incastro, senza no.
func _says(state: S, text: String, what: String, amount: int = 1) -> void:
	_same(_locked(_note(0, 1)), "", "%s: senza stato la carta non dice niente" % what)
	_give(state, amount)
	_same(_locked(_note(0, 1)), text, "%s: con lo stato lo dice" % what)


# Il boss attacca il domatore (o target) e qualcuno deve intervenire: la voce di who.
func _wait_help(who: int, target: int = 0) -> Array[DuelInterventions.Row]:
	_to_attack()
	_duel._target = target - 1
	_duel._help.begin_attack(target)
	_duel.on_fighter_picked(who)
	_duel._actor = who
	_duel._offer_help() if _duel.has_method("_offer_help") else null
	return _duel._help.rows(who)


func _step_in(choice: int) -> void:
	_duel.on_action_chosen(choice)
	for k: int in 3000:
		if _duel._state == State.INTERVENING or (_turn() == DuelSystem.Side.PLAYER and _duel._state in [State.CHOOSING, State.ORDERING]):
			return
		_duel.advance(STEP)


func _helping(style: DuelIntervention.Style, kinds: Array, tweak: Callable = Callable()) -> Callable:
	return func(data: DuelMoveData) -> void:
		var help: DuelIntervention = DuelIntervention.new()
		help.style = style
		help.text = "Prova."
		for kind: int in kinds:
			var part: DuelInterventionPart = DuelInterventionPart.new()
			part.kind = kind
			part.amount = 0.2
			if tweak.is_valid():
				tweak.call(part)
			help.parts.append(part)
		data.intervention = help


# --- Gli otto ---

func _check_burn() -> void:
	_with_moves([_skill(Sk.MOVE), _skill(Sk.STRIKE)])
	_says(S.BURN, "uno strato di bruciatura in più", "Movimento")
	_same(_locked(_note(0, 2)), "", "un Colpo no")
	_act(0, 1)
	_same([_boss_states().count(S.BURN), _fired(S.BURN)], [2, 1], "uno strato in più, una volta")
	_with_moves([_skill(Sk.MOVE)])
	_give(S.BURN, 9)
	_same(_locked(_note(0, 1)), "", "già al massimo: niente")
	# In difesa.
	_with_moves([_skill(Sk.MOVE, _helping(DuelIntervention.Style.DEFLECTS, [DuelInterventionPart.Kind.CUT]))])
	_one_attack()
	_give(S.BURN)
	var rows: Array[DuelInterventions.Row] = _wait_help(0)
	_check(rows[1].text.ends_with("Incastro: uno strato di bruciatura in più."), "in difesa la voce lo dice (%s)" % rows[1].text)
	var before: int = _boss_states().count(S.BURN)
	_duel.on_action_chosen(1)
	for k: int in 3000:
		if _fired(S.BURN) > 0 and _boss_states().count(S.BURN) > before or _turn() == DuelSystem.Side.PLAYER:
			break
		_duel.advance(STEP)
	_same(_boss_states().count(S.BURN), before + 1, "e lo strato arriva")


func _check_slow() -> void:
	for kind: DuelMoveEffect.Kind in [DuelMoveEffect.Kind.LINGER, DuelMoveEffect.Kind.RETURN, DuelMoveEffect.Kind.CREATURES, DuelMoveEffect.Kind.HEAL_LATER]:
		_with_moves([_leaving(Sk.FIELD, kind)])
		_says(S.SLOW, "resta in campo un giro in più", DuelMoveEffect.Kind.find_key(kind))
		_act(0, 1)
		_same(_duel._moves.placed[0].turns, 3, "e resta tre giri invece di due")
	_with_moves(["metal/tripwire"])
	_says(S.SLOW, "si riapre per il turno dopo, a metà", "trappola")
	_act(0, 1)
	var trap: DuelMoves.Placed = _duel._moves.placed[0]
	var damage: float = trap.damage
	_pass_round()
	_check(_duel._moves.placed.has(trap) and is_equal_approx(trap.damage, damage * 0.5) and not trap.stops, "scattata si riapre, vale la metà e non ferma")
	_pass_round()
	_check(not _duel._moves.placed.has(trap), "la seconda volta è finita")
	_with_moves(["metal/caltrops"])
	_give(S.SLOW)
	_act(0, 1)
	trap = _duel._moves.placed[0]
	_pass_round()
	_check(_duel._moves.placed.has(trap) and trap.part == 0.5, "anche i triboli")
	_pass_round()
	_check(not _duel._moves.placed.has(trap), "e poi finiscono")
	_with_moves(["lightning/live_wire"])
	_says(S.SLOW, "resta in campo un giro in più", "Live Wire")
	_act(0, 1)
	_same(_duel._moves.placed[0].count, 3, "il filo dura tre turni")
	_with_moves(["air/headwind"])
	_give(S.SLOW)
	_same(_locked(_note(0, 1)), "", "un Campo che non lascia niente in campo: niente")
	# In difesa: due trappole nello stesso attacco.
	for slow: bool in [false, true]:
		_with_moves(["metal/tripwire"], ["metal/tripwire"])
		_one_attack()
		_act(0, 1)
		_act(1, 1)
		if slow:
			_give(S.SLOW)
		_same(_duel._moves.traps_ready().size(), 2 if slow else 1, "boss %s: trappole pronte" % ("lento" if slow else "svelto"))
		_events.erase("interlock_worked")
		_pass_round()
		_same([_duel._moves.placed.size(), _fired(S.SLOW)], [0, 1] if slow else [1, 0], "e scattate in un attacco solo")


func _check_unbalanced() -> void:
	_with_moves([_skill(Sk.STRIKE), _skill(Sk.HARM)])
	_says(S.UNBALANCED, "lo avvicina alla caduta", "Colpo")
	_same(_locked(_note(0, 2)), "", "un Disturbo non lo dice")
	_act(0, 1)
	_same([_duel._stagger, _boss_states().count(S.UNBALANCED)], [1, 0], "una tacca, e lo sbilanciato è speso")
	_with_moves([_skill(Sk.STRIKE)], [], [_water] as Array[TypeData])
	_duel.boss.types = [load("res://data/types/fire.tres")] as Array[TypeData]
	_give(S.UNBALANCED)
	if _duel._matchup(_water) > 0:
		_same(_locked(_note(0, 1)), "", "con la debolezza ci pensa già lei")
	# In difesa.
	_with_moves([_skill(Sk.STRIKE, _helping(DuelIntervention.Style.ASSISTS, [DuelInterventionPart.Kind.DAMAGE], func(part: DuelInterventionPart) -> void: part.amount = 10.0))])
	_one_attack()
	_give(S.UNBALANCED)
	var rows: Array[DuelInterventions.Row] = _wait_help(0)
	_check(rows[1].text.ends_with("Incastro: il colpo lo avvicina alla caduta."), "in difesa lo dice")
	_step_in(1)
	_same([_duel._stagger, _boss_states().count(S.UNBALANCED)], [1, 0], "e il colpo in difesa usa lo sbilanciato")


func _check_weakened() -> void:
	for case: Array in [[DuelMoveEffect.Kind.HEAL, "bersaglio"], [DuelMoveEffect.Kind.HEAL_LATER, "dopo"], [DuelMoveEffect.Kind.FEED, "banchetto"]]:
		var given: PackedFloat32Array = []
		for weak: bool in [false, true]:
			_with_moves([_leaving(Sk.HEAL, case[0], func(effect: DuelMoveEffect) -> void: effect.amount = 0.2)])
			_duel._life[1] = 100.0
			_duel._life[0] = 100.0
			if weak:
				_give(S.WEAKENED)
				_same(_locked(_note(0, 1)), "la cura vale il 50% in più", "%s: la carta lo dice" % case[1])
			_duel._down = case[0] == DuelMoveEffect.Kind.FEED
			var target: int = 1 if case[0] == DuelMoveEffect.Kind.FEED else 2
			_duel.on_fighter_picked(0)
			_duel.on_action_chosen(1)
			if _duel._state == State.TARGETING:
				_duel.on_support_target_chosen(target)
			_settle()
			if case[0] == DuelMoveEffect.Kind.HEAL_LATER:
				given.append(_duel._moves.placed[0].life)
			else:
				given.append(_duel._life[target - 1] - 100.0)
		_check(given[0] > 0.0 and is_equal_approx(given[1], given[0] * 1.5), "%s: la cura vale la metà in più (%s)" % [case[1], given])
	_with_moves(["common/lecca_ferite"])
	_duel._life[1] = 100.0
	var plain: String = _note(0, 1)
	_give(S.WEAKENED)
	_check(_note(0, 1).get_slice("%", 0) != plain.get_slice("%", 0) or _note(0, 1).contains("Incastro"), "la nota porta il numero nuovo (%s / %s)" % [plain, _note(0, 1)])
	# In difesa: Ebb Tide riprende di più.
	for weak: bool in [false, true]:
		_with_moves([_skill(Sk.HEAL, _helping(DuelIntervention.Style.RESCUES, [DuelInterventionPart.Kind.TURN_BACK], func(part: DuelInterventionPart) -> void: part.amount = 0.5))])
		_one_attack(null, 1, 40)
		if weak:
			_give(S.WEAKENED)
		var rows: Array[DuelInterventions.Row] = _wait_help(0)
		var promised: Dictionary = rows[1].outcome.heals
		_events.erase("interlock_worked")
		_step_in(1)
		var got: int = _last("tamer_healed")[0]
		_same(got, promised[0], "in difesa ridà quello che aveva promesso, boss %s" % ("indebolito" if weak else "no"))
		if weak:
			_check(rows[1].text.ends_with("Incastro: la cura vale il 50% in più."), "e lo dice")


func _check_confused() -> void:
	for kind: DuelMoveEffect.Kind in [DuelMoveEffect.Kind.BARRIER, DuelMoveEffect.Kind.SOAK, DuelMoveEffect.Kind.GUARD, DuelMoveEffect.Kind.SHIELD]:
		_with_moves([_leaving(Sk.GUARD, kind, func(effect: DuelMoveEffect) -> void: effect.amount = 500.0 if kind == DuelMoveEffect.Kind.BARRIER else 0.5)])
		_one_attack(null, 2)
		_says(S.CONFUSED, "se ferma un colpo, resta confuso", DuelMoveEffect.Kind.find_key(kind))
		_duel.on_fighter_picked(0)
		_duel.on_action_chosen(1)
		if _duel._state == State.TARGETING:
			_duel.on_support_target_chosen(0)
		_settle()
		_to_attack()
		_duel._target = -1
		_duel._help.begin_attack(0)
		_duel._blows.aim(_duel._attack, -1, true, 2)
		_step_in(0)
		_same([_boss_states().is_waiting(S.CONFUSED), _fired(S.CONFUSED)], [true, 1], "ferma un colpo: il prossimo attacco è ancora confuso")
	_with_moves([_leaving(Sk.GUARD, DuelMoveEffect.Kind.BARRIER, func(effect: DuelMoveEffect) -> void: effect.amount = 500.0)])
	_one_attack(null, 2)
	_act(0, 1)
	_give(S.CONFUSED)
	_pass_round()
	_same(_boss_states().is_waiting(S.CONFUSED), false, "messa prima che fosse confuso: niente")
	# In difesa.
	_with_moves(["earth/rampart"])
	_one_attack(null, 2)
	_give(S.CONFUSED)
	var rows: Array[DuelInterventions.Row] = _wait_help(0)
	_check(rows[1].text.ends_with("Incastro: resta confuso per un altro attacco."), "in difesa lo dice")
	_step_in(1)
	_same([_boss_states().is_waiting(S.CONFUSED), _fired(S.CONFUSED)], [true, 1], "e il prossimo attacco è confuso")


func _check_charged() -> void:
	_with_moves([_skill(Sk.STRIKE), "lightning/skybolt"])
	_same(_locked(_note(0, 1)), "", "senza carico niente")
	_give(S.CHARGED, 2)
	_same(_locked(_note(0, 1)), "fa la scarica: %d danni" % _duel._moves.next_discharge(), "Colpo: dice quanto farà la scarica")
	_same(_locked(_note(0, 2)), "", "Skybolt, che lo conta già, lo racconta da sé")
	# In difesa.
	_with_moves([_skill(Sk.STRIKE, _helping(DuelIntervention.Style.ASSISTS, [DuelInterventionPart.Kind.DAMAGE], func(part: DuelInterventionPart) -> void: part.amount = 10.0))])
	_one_attack()
	_give(S.CHARGED, 2)
	var rows: Array[DuelInterventions.Row] = _wait_help(0)
	var shock: int = _duel._moves.next_discharge()
	_check(rows[1].text.ends_with("Incastro: fa anche la scarica: %d danni." % shock), "in difesa lo dice")
	var before: int = _duel._boss_hp
	_step_in(1)
	_same([_boss_states().count(S.CHARGED), before - _duel._boss_hp], [1, rows[1].outcome.boss_damage], "e una carica scatta, con il danno promesso")


func _check_armor() -> void:
	_with_moves([_skill(Sk.HARM, func(data: DuelMoveData) -> void: data.leaves_state = true, _wind())])
	_says(S.ARMOR_BROKEN, "lo stato dura un giro in più", "Disturbo che colpisce")
	_act(0, 1)
	_same(_boss_states().uses[S.CONFUSED], 2, "il confuso vale per due attacchi")
	_with_moves(["common/stuzzica"])
	_says(S.ARMOR_BROKEN, "lo stato dura un giro in più", "Stuzzica")
	_with_moves(["metal/can_opener"])
	_give(S.ARMOR_BROKEN)
	_same(_locked(_note(0, 1)), "", "chi rompe l'armatura non allunga sé stesso")
	_with_moves(["body/latch_on"])
	_give(S.ARMOR_BROKEN)
	_same(_locked(_note(0, 1)), "", "chi non lascia stati: niente")
	# In difesa.
	_with_moves([_skill(Sk.HARM, _helping(DuelIntervention.Style.ASSISTS, [DuelInterventionPart.Kind.STATE]), _wind())])
	_one_attack()
	_give(S.ARMOR_BROKEN)
	var rows: Array[DuelInterventions.Row] = _wait_help(0)
	_check(rows[1].text.ends_with("Incastro: lo stato dura un giro in più."), "in difesa lo dice")
	_step_in(1)
	_same(_boss_states().uses[S.CONFUSED], 2, "e lo stato vale per due attacchi")


func _wind() -> TypeData:
	return load("res://data/types/air.tres")


func _check_corrupted() -> void:
	_with_moves([_leaving(Sk.BOOST, DuelMoveEffect.Kind.BOOST, func(effect: DuelMoveEffect) -> void:
		effect.amount = 0.5
		effect.price = 0.2)])
	_says(S.CORRUPTED, "dura un giro in più", "squadra potenziata")
	_act(0, 1)
	_same([_duel._boost_until_round, _duel._moves.tamer_price_until], [_duel._round + 2, _duel._round + 2], "tre giri invece di due, e anche il prezzo")
	_with_moves(["lightning/quick_charge"])
	_give(S.CORRUPTED)
	var turns: int = (load("res://data/moves/lightning/quick_charge.tres") as TechniqueData).duel.effect_of(DuelMoveEffect.Kind.DISCOUNT).turns
	_act(0, 1)
	_same(_duel._moves.discount_until, _duel._round + turns, "lo sconto un giro in più")
	# Chi vale per una mossa vale per due.
	for boosted: bool in [false, true]:
		_with_moves([_leaving(Sk.BOOST, DuelMoveEffect.Kind.CHEER, func(effect: DuelMoveEffect) -> void: effect.amount = 0.5)], [_skill(Sk.STRIKE)])
		if boosted:
			_says(S.CORRUPTED, "vale per una mossa in più", "incoraggiare")
		_duel.on_fighter_picked(0)
		_duel.on_action_chosen(1)
		_duel.on_support_target_chosen(2)
		_settle()
		_act(1, 1)
		_same(_duel._moves.cheers[1] > 0.0, boosted, "dopo una mossa %s" % ("vale ancora" if boosted else "è finito"))
		if boosted:
			_pass_round()
			_act(1, 1)
			_same(_duel._moves.cheers[1], 0.0, "dopo due è finito")
	for name: String in ["metal/whetstone", "fire/pass_the_torch", "signatures/wing_frenzy"]:
		_with_moves([name], [_skill(Sk.STRIKE)])
		_duel._lines.gain(0, 3)
		_give(S.CORRUPTED)
		_same(_locked(_note(0, 1)), "vale per una mossa in più", name)
		_duel.on_fighter_picked(0)
		_duel.on_action_chosen(1)
		if _duel._state == State.TARGETING:
			_duel.on_support_target_chosen(2)
		_settle()
		var left: int = _duel._moves.honed[1] if name.ends_with("whetstone") else _duel._moves.torch.count if name.ends_with("torch") else _duel._moves.keeps[0]
		_same(left, 2 if not name.ends_with("torch") else (load("res://data/moves/%s.tres" % name) as TechniqueData).duel.effect_of(DuelMoveEffect.Kind.PASS_STATE).count + 1, "%s: una mossa in più" % name)
	# In difesa: Bloodlust rende più forte per due turni.
	for corrupted: bool in [false, true]:
		_with_moves([_skill(Sk.BOOST, _helping(DuelIntervention.Style.RESCUES, [DuelInterventionPart.Kind.STRONGER]))])
		_one_attack()
		if corrupted:
			_give(S.CORRUPTED)
		var rows: Array[DuelInterventions.Row] = _wait_help(0, 2)
		_same(rows[1].text.ends_with("Incastro: vale per due mosse."), corrupted, "in difesa lo dice solo se serve")
		_step_in(1)
		var first: bool = _duel._help.stronger[1] > 0.0
		_pass_round()
		_same([first, _duel._help.stronger[1] > 0.0], [true, corrupted], "più forte per %s" % ("due turni" if corrupted else "un turno"))


# --- Le regole ---

func _check_once() -> void:
	_with_moves([_skill(Sk.MOVE)], [_skill(Sk.MOVE)])
	_give(S.BURN)
	_act(0, 1)
	_same(_locked(_note(1, 1)), "", "nello stesso giro il secondo Movimento non lo rifà, e la carta non lo promette")
	_act(1, 1)
	_same([_boss_states().count(S.BURN), _fired(S.BURN)], [2, 1], "uno strato solo")
	_one_attack()
	_pass_round()
	_check(_boss_states().has(S.BURN) and not _locked(_note(0, 1)).is_empty(), "il giro dopo può di nuovo")
	# Attacco e difesa contano insieme.
	_with_moves([_skill(Sk.MOVE)], [_skill(Sk.MOVE, _helping(DuelIntervention.Style.DEFLECTS, [DuelInterventionPart.Kind.CUT]))])
	_one_attack()
	_give(S.BURN)
	_act(0, 1)
	_same(_wait_help(1)[1].text.contains("Incastro"), false, "usato in attacco, in difesa nello stesso giro non c'è")
	# Una mista ne fa due.
	_with_moves([_skill(Sk.MOVE | Sk.STRIKE)])
	_give(S.BURN)
	_give(S.UNBALANCED)
	_same(_note(0, 1).count("Incastro: "), 2, "una mossa a due scheletri può fare due incastri")


func _check_off() -> void:
	_on = false
	_with_moves([_skill(Sk.MOVE)])
	_give(S.BURN)
	_same(_locked(_note(0, 1)), "", "senza configurazione la carta tace")
	_act(0, 1)
	_same([_boss_states().count(S.BURN), _count("interlock_worked")], [1, 0], "e non succede niente")
	_on = true


# Tutte le mosse vere, con tutti gli stati addosso: partono, e quello che la carta dice succede.
func _check_every_move() -> void:
	var done: int = 0
	var told: Dictionary[int, int] = {}
	var wrong: PackedStringArray = []
	for folder: String in FOLDERS:
		for file: String in ResourceLoader.list_directory("res://data/moves/" + folder):
			var name: String = "%s/%s" % [folder, file.get_basename()]
			_with_moves([name])
			_duel._lines.gain(0, 1)  # Coil Shot vuole un anello.
			_duel._moves.flowers = 1  # Lion's Tooth un dente di leone.
			_duel._life[1] = 100.0
			_duel._tamer_hp = 50
			_duel._life_lost.resize(4)
			_duel._life_lost.fill(20.0)
			for state: int in range(1, 9):
				_give(state)
			var launch: DuelMoves.Launch = _duel._moves.launch_now(0, _duel._moves.version_of(_duel._setup.fighters[0].moves[0]))
			_same(_note(0, 1).count("Incastro: "), launch.locks.size(), "%s: la carta li dice tutti (%d)" % [name, launch.locks.size()]) if launch.locks.size() > 0 else null
			_events.erase("interlock_worked")
			_duel.on_fighter_picked(0)
			_duel.on_action_chosen(1)
			if _duel._state == State.TARGETING:
				_duel.on_support_target_chosen(2)
			_settle()
			done += 1
			for lock: InterlockData in launch.locks:
				told[lock.state] = told.get(lock.state, 0) + 1
				if lock.state not in [S.UNBALANCED, S.CHARGED, S.CONFUSED] and _fired(lock.state) != 1:
					wrong.append("%s:%s" % [name, lock.display_name])
	_same(done, 185, "le mosse vere partono tutte")
	_same(wrong, PackedStringArray(), "e ogni incastro promesso scatta")
	_check(range(1, 9).all(func(state: int) -> bool: return told.has(state)), "ogni stato ne ha qualcuna (%s)" % told)


# Tutte le difese vere, con tutti gli stati addosso: finisce come aveva detto la voce.
func _check_every_help() -> void:
	var told: Dictionary[int, int] = {}
	var wrong: PackedStringArray = []
	var tried: int = 0
	for folder: String in FOLDERS:
		for file: String in ResourceLoader.list_directory("res://data/moves/" + folder):
			var name: String = "%s/%s" % [folder, file.get_basename()]
			if (load("res://data/moves/%s.tres" % name) as TechniqueData).duel.attack_only:
				continue
			_with_moves([name])
			_duel._lines.gain(0, 1)
			_one_attack(null, 2, 10)
			_duel._life[1] = 500.0
			for state: int in range(1, 9):
				if state != S.CONFUSED:
					_give(state)
			var rows: Array[DuelInterventions.Row] = _wait_help(0, 2)
			var plan: DuelInterventions.Plan = _duel._help.plan_of(0, 1)
			for lock: InterlockData in plan.locks:
				told[lock.state] = told.get(lock.state, 0) + 1
			if rows[1].text.count("Incastro: ") != plan.locks.size():
				wrong.append("%s non lo dice" % name)
			var before: Array = [_duel._life[1], _duel._life[0], _duel._boss_hp]
			_duel.on_action_chosen(1)
			for k: int in 3000:
				if _count("boss_attack_finished") > 0:
					break
				_duel.advance(STEP)
			tried += 1
			var out: DuelInterventions.Outcome = rows[1].outcome
			var life: float = before[0] - out.losses.get(2, 0) + out.heals.get(2, 0)
			if absf(_duel._life[1] - life) > 1.5 or absi(before[2] - _duel._boss_hp - out.boss_damage) > 2:
				wrong.append("%s: vita %s contro %s, boss %s contro %s" % [name, _duel._life[1], life, before[2] - _duel._boss_hp, out.boss_damage])
	_same(wrong, PackedStringArray(), "%d difese finiscono come promesso" % tried)
	print("      difese con un incastro, per stato: %s" % told)
