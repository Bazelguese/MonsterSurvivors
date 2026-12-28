extends "res://scripts/ui/duel_interlocks_test.gd"
## Prova delle 28 reazioni nel duello (docs/DESIGN.md, "Le reazioni nel duello"): scenes/tests/
## test_duel_reactions.tscn. Sistema vero, senza scena. Un gruppo per reazione: cosa fa, cosa
## dice la carta, il prezzo; più la stessa due volte, l'attacco speciale che nessuna tocca, e
## duelli a caso in cui la previsione di ogni intervento deve essere quella giusta.
## Opzioni dopo "--": --quit-at-end, --only=<inizio di un gruppo>.

const SET: DuelReactionSet = preload("res://data/config/duel_reactions.tres")
const CHART: TypeChart = preload("res://data/types/chart.tres")
const Kd := DuelReactionData.Kind
const TYPES: Array[TypeData] = [preload("res://data/types/fire.tres"), preload("res://data/types/water.tres"), preload("res://data/types/earth.tres"),
		preload("res://data/types/nature.tres"), preload("res://data/types/air.tres"), preload("res://data/types/lightning.tres"),
		preload("res://data/types/metal.tres"), preload("res://data/types/corruption.tres")]
const Fx := DuelMoveEffect.Kind

var _active: bool = true
var _metal: TypeData = load("res://data/types/metal.tres")


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
	_group("Dati", _check_reaction_data)
	_group("Fuoco", _check_fire)
	_group("Acqua", _check_water)
	_group("Terra", _check_earth)
	_group("Natura", _check_nature)
	_group("Aria", _check_air)
	_group("Corruzione", _check_corruption)
	_group("Due volte", _check_twice)
	_group("Speciale", _check_special)
	_group("Spente", _check_reactions_off)
	_group("Previsioni", _check_forecasts)
	_group("Duelli", _check_whole_duels)
	print("Reazioni nel duello: %s (%d controlli%s)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


# --- Attrezzi ---

func _data(kind: Kd) -> DuelReactionData:
	for data: DuelReactionData in SET.list:
		if data.kind == kind:
			return data
	return null


# Un duello in cui il boss ha il segno del primo elemento e il mostro 0 ha, alla voce 1, un colpo
# del secondo; more = le sue altre mosse. Il mostro 1 e il 2 hanno more_1 e more_2.
func _ready_for(kind: Kd, more: Array = [], more_1: Array = [], more_2: Array = [], swapped: bool = false) -> void:
	var on: bool = _active
	var reaction: ReactionData = _data(kind).reaction
	var first: TypeData = reaction.element_b if swapped else reaction.element_a
	var second: TypeData = reaction.element_a if swapped else reaction.element_b
	_play([_plain(TALPA, [_strike(second)] + more), _plain(LEMURE, more_1), _plain(FURETTO, more_2)], "stratega", [], func(config: DuelConfig) -> void:
		config.preparations = false
		config.class_rules = false
		config.interlocks = null
		if not on:
			config.reactions = null)
	_one_attack()
	_duel._set_mark(first, 1)


# Cosa dice la carta della voce choice del mostro who: [nome, cosa succede, prezzo].
func _told_card(who: int = 0, choice: int = 1) -> PackedStringArray:
	_duel._actor = who
	_duel._offer()
	return (_last("choice_reactions_offered")[0] as Array[PackedStringArray])[choice]


func _chips() -> String:
	return " | ".join(_duel._reactions.notes())


func _burst() -> int:
	return _duel.config.reaction_damage


# Quanto perde il boss facendo what.
func _loss(what: Callable) -> float:
	var before: int = _duel._boss_hp
	what.call()
	return before - _duel._boss_hp


func _share(kind: Kd, times: float = 1.0) -> int:
	return roundi(_duel._boss_max_hp * _data(kind).amount * times)


# Il danno di queste scritte ("Folgorite"...), dall'inizio.
func _named(title: String) -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	for args: Array in _events.get("boss_state_damage", []):
		if args[0] == title:
			out.append(args[1])
	return out


# Chi ha preso ogni attacco del boss, dall'inizio (-1 = il domatore).
func _targets() -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	for args: Array in _events.get("boss_target_changed", []):
		out.append(args[0])
	return out


# I danni di ogni colpo arrivato, dall'inizio; -1 = a vuoto.
func _blows() -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	for args: Array in _events.get("hit_resolved", []):
		out.append(-1 if args[1] == DuelSystem.Defense.LOST else args[2])
	return out


func _attacks(count: int) -> void:
	_duel.config.attacks_per_turn = count
	_duel.config.attacks_low_hp = count


# Una cosa che resta in campo, senza danno.
func _thing(kind: Fx = Fx.LINGER, turns: int = 3) -> TechniqueData:
	return _effect(kind, Callable(), turns)


# --- I dati ---

func _check_reaction_data() -> void:
	_same(SET.list.size(), CHART.reactions.size(), "una per reazione")
	var kinds: Dictionary[int, bool] = {}
	for data: DuelReactionData in SET.list:
		kinds[data.kind] = true
		var corrupts: bool = [data.reaction.element_a.element_state, data.reaction.element_b.element_state].has(S.CORRUPTED)
		if CHART.reactions.find(data.reaction) < 0 or data.text.is_empty() or data.told.is_empty() or data.sheet == null or data.element == null or corrupts != not data.price.is_empty():
			_check(false, "%s: manca qualcosa" % data.reaction.display_name)
	_same(kinds.size(), 28, "ognuna fa una cosa diversa")
	# Nei due versi, e la carta non lascia graffe.
	var wrong: PackedStringArray = []
	for data: DuelReactionData in SET.list:
		for swapped: bool in [false, true]:
			_ready_for(data.kind, [], [], [], swapped)
			var card: PackedStringArray = _told_card()
			if card.size() != 3 or card[0] != data.reaction.display_name or card[1].contains("{") or card[2].contains("{"):
				wrong.append("%s: %s" % [data.reaction.display_name, card])
			_act(0, 1)
			if _count("reaction_triggered") != 1:
				wrong.append("%s non scatta" % data.reaction.display_name)
	_same(wrong, PackedStringArray(), "le 28 si leggono e scattano, da tutti e due gli elementi")


# --- Fuoco ---

func _check_fire() -> void:
	# Incendio.
	_ready_for(Kd.FIRE_UP)
	_check(_told_card()[1].begins_with("In campo non avete niente"), "Incendio senza cose in campo: lo dice")
	_act(0, 1)
	_same([_duel._states.count(S.BURN), _count("reaction_worked")], [0, 0], "e fa solo lo scoppio")
	for count: int in [1, 2, 5]:
		_ready_for(Kd.FIRE_UP)
		for k: int in count:
			_duel._moves.placed.append(_put_thing())
		var strata: int = mini(count, 3)
		_same(_told_card()[1], "Prende fuoco quello che avete in campo: bruciatura ×%d." % strata, "Incendio, %d cose" % count)
		_act(0, 1)
		_same(_duel._states.count(S.BURN), strata, "strati")
	# Vampata.
	_ready_for(Kd.FLARE, [], [_strike(_water)], [_strike(_water)])
	_act(0, 1)
	_same(_duel._states.count(S.BURN), 0, "Vampata: la mossa che l'accende non brucia")
	_check(_chips().contains("vampata"), "si vede accanto al boss (%s)" % _chips())
	_act(1, 0)
	_same(_duel._states.count(S.BURN), 0, "un attacco base nemmeno")
	_act(2, 1)
	_same(_duel._states.count(S.BURN), 1, "ogni altra mossa sì")
	_pass_round()
	_check(not _chips().contains("vampata"), "a fine giro è finita")
	# Vapore.
	_ready_for(Kd.HIDE_TAMER)
	_duel.config.tamer_target_every = 1
	_act(0, 1)
	_check(_last("threat_changed")[0] != 0, "Vapore: nel mirino non c'è più il domatore")
	_pass_round()
	_check(_targets()[-1] >= 0 and _duel._tamer_hp == _duel._tamer_max_hp, "l'attacco va su un mostro")
	_pass_round()
	_same(_targets()[-1], -1, "quello dopo torna sul domatore")
	_ready_for(Kd.HIDE_TAMER)
	_duel.config.tamer_target_every = 1
	_attacks(2)
	_act(0, 1)
	_pass_round()
	_same([_targets()[0] >= 0, _targets()[1]], [true, -1], "due attacchi: solo il primo")
	# Fusione.
	for count: int in [1, 2, 3]:
		_ready_for(Kd.MERGE)
		_duel.config.tamer_target_every = 1
		_attacks(count)
		_act(0, 1)
		_pass_round()
		_same(_blows(), PackedInt32Array([10 if count == 1 else 15]), "Fusione con %d attacchi: uno solo%s" % [count, "" if count == 1 else ", più forte"])
		_pass_round()
		_same(_blows().size(), 1 + count, "e il turno dopo tornano")
	# Vetrificato.
	_ready_for(Kd.GLASS)
	_check(_told_card()[1].contains("perde %d vita" % _share(Kd.GLASS)), "Vetrificato: la carta dice quanto (%s)" % _told_card()[1])
	_act(0, 1)
	_same(_loss(_knock_down), float(_share(Kd.GLASS)), "cade: si crepa")
	_ready_for(Kd.GLASS)
	_act(0, 1)
	_pass_round()
	_check(_chips().contains("(1)"), "il giro dopo vale ancora (%s)" % _chips())
	_pass_round()
	_same([_chips(), _loss(_knock_down)], ["", 0.0], "poi non più")
	# Detonazione.
	_ready_for(Kd.BLAST)
	_same(_told_card()[1], "Non brucia: niente da far scoppiare. Solo lo scoppio.", "Detonazione senza fuoco")
	_duel._states.apply(S.BURN, 3)
	var fire: int = roundi(_duel.config.burn_state_damage * 3 * 2 * 1.5)
	_check(_told_card()[1].contains("%d danni" % fire), "tre strati per due turni, una volta e mezza (%s)" % _told_card()[1])
	_act(0, 1)
	_same([_named("Detonazione"), _duel._states.count(S.BURN)], [PackedInt32Array([fire]), 0], "scoppia, e si spegne")


func _put_thing(kind: Fx = Fx.LINGER, turns: int = 3) -> DuelMoves.Placed:
	var item: DuelMoves.Placed = DuelMoves.Placed.new()
	item.kind = kind
	item.effect = DuelMoveEffect.new()
	item.effect.kind = kind
	item.effect.turns = turns
	item.move = _strike(_fire)
	item.element = _fire
	item.turns = turns
	return item


# --- Acqua ---

func _check_water() -> void:
	# Ruggine.
	_ready_for(Kd.RUST)
	_check(_told_card()[1].begins_with("Non ha stati"), "Ruggine senza stati: lo dice")
	_give(S.BURN)
	_give(S.WEAKENED)
	var held: Array = [_duel._states.burn_turns, _duel._states.until[S.WEAKENED]]
	_act(0, 1)
	_same([_duel._states.burn_turns, _duel._states.until[S.WEAKENED]], [held[0] + 1, held[1] + 1], "Ruggine: un giro in più")
	# Corrente.
	_ready_for(Kd.POOL)
	_attacks(2)
	_act(0, 1)
	_same(_duel._moves.things_on_boss(), 1, "Corrente: la pozza è una cosa in campo")
	_pass_round()
	_same(_named("Corrente"), PackedInt32Array([_share(Kd.POOL), _share(Kd.POOL)]), "una scossa per attacco")
	_pass_round()
	_same([_named("Corrente").size(), _duel._reactions.things.size()], [4, 0], "due giri, poi finisce")
	# Sabbie mobili.
	_ready_for(Kd.SINK)
	_duel.config.tamer_target_every = 1
	_attacks(3)
	_act(0, 1)
	_pass_round()
	_same(_blows(), PackedInt32Array([9, 7, 6]), "Sabbie mobili: ogni attacco più debole di quello prima")
	_pass_round()
	_same(_blows().slice(3), PackedInt32Array([10, 10, 10]), "il turno dopo sono quelli di sempre")
	# Fioritura.
	var dear: TechniqueData = _strike(_metal, func(data: DuelMoveData) -> void: data.weight = DuelMoveData.Weight.MEDIUM)
	_ready_for(Kd.FLOWER, [], [dear])
	_act(0, 1)
	_duel._focus = 12.0
	_duel._actor = 1
	_duel._offer()
	_same((_last("choices_offered")[6] as PackedByteArray)[1], 1, "Fioritura: col Focus del fiore la mossa si può pagare")
	_act(1, 1)
	_same(_duel._focus, 2.0, "chi agisce lo raccoglie: 12 + 15 - 25")
	_act(2, 0)
	_check(_duel._focus < 15.0, "il fiore non c'è più")
	_ready_for(Kd.FLOWER)
	_act(0, 1)
	_duel._focus = 0.0
	_pass_round()
	_check(_chips().contains("un fiore"), "aspetta anche il giro dopo")
	# Risacca.
	_ready_for(Kd.TIDE)
	var hit: float = _loss(func() -> void: _act(0, 1)) - _burst()
	_check(" ".join(_duel._moves.waiting()).contains("torna al prossimo turno"), "Risacca: si vede che tornerà")
	_duel._mark = null
	var hp: int = _duel._boss_hp
	_pass_round()
	_same(float(hp - _duel._boss_hp), hit * 0.5, "torna a metà, all'inizio del turno dopo")
	_same(_duel._mark, _data(Kd.TIDE).reaction.element_b, "e lascia il suo segno")
	hp = _duel._boss_hp
	_pass_round()
	_same(hp - _duel._boss_hp, 0, "una volta sola")


# --- Terra ---

func _check_earth() -> void:
	# Radici.
	for who: int in [0, 2]:
		_ready_for(Kd.ROOT, [], [], [_strike(_data(Kd.ROOT).reaction.element_b)])
		_duel.config.tamer_target_every = 1
		_attacks(3)
		_act(who, 1)
		_same(_last("threat_changed")[0], who + 1, "Radici: nel mirino c'è chi l'ha fatta")
		_pass_round()
		_same(_targets(), PackedInt32Array([who, who, who]), "tutti gli attacchi su di lui")
		_pass_round()
		_same(_targets()[-1], -1, "poi torna a scegliere")
	# Tempesta di sabbia.
	for case: Array in [[2, [10, -1]], [3, [-1, 10, -1]], [4, [10, -1, 10, -1]]]:
		_ready_for(Kd.SAND)
		_one_attack(null, case[0])
		_duel.config.tamer_target_every = 1
		_act(0, 1)
		_pass_round()
		_same(Array(_blows()), case[1], "Tempesta di sabbia, %d colpi: metà a vuoto" % case[0])
		_pass_round()
		_check(not _blows().slice(case[0]).has(-1), "una volta sola")
	_ready_for(Kd.SAND)
	_duel.config.tamer_target_every = 1
	_act(0, 1)
	_pass_round()
	_same([Array(_blows()), _chips().contains("sabbia")], [[10], true], "un colpo solo arriva, e la sabbia resta per il prossimo")
	# Folgorite.
	_ready_for(Kd.PILLAR)
	_act(0, 1)
	_same(_duel._moves.things_on_boss(), 1, "Folgorite: il pilastro è una cosa in campo")
	for k: int in 4:
		_pass_round()
	_same(Array(_named("Folgorite")), [_share(Kd.PILLAR), _share(Kd.PILLAR), _share(Kd.PILLAR)], "colpisce per tre giri")
	# Filone.
	_ready_for(Kd.VEIN)
	_duel._lines.spend(0)
	_check(_told_card()[1].contains("+2 "), "Filone: la carta dice quante tacche (%s)" % _told_card()[1])
	var gained: int = _duel._lines.value(0)
	_act(0, 1)
	var plain: int = _duel._lines.line(0).gain_of(_duel._setup.fighters[0].moves[0])
	_same(_duel._lines.value(0) - gained, 2 + plain, "due tacche in più")
	_ready_for(Kd.VEIN)
	_duel._lines.gain(0, 99)
	_check(_told_card()[1].begins_with("Non ha tacche da riempire"), "se è piena lo dice")


# --- Natura ---

func _check_nature() -> void:
	# Polline.
	_ready_for(Kd.KEEP_MARK, [], [_strike(_water)])
	_act(0, 1)
	_check(_duel._mark != null and _duel._mark.element_state == S.WEAKENED, "Polline: resta il segno di Natura (%s)" % (_duel._mark.display_name if _duel._mark != null else "nessuno"))
	_same(_told_card(1, 1)[0], "Fioritura", "e un'altra mossa può farci subito una reazione")
	_act(1, 1)
	_same(_count("reaction_triggered"), 2, "due reazioni di fila")
	# Rigoglio.
	_ready_for(Kd.RENEW, ["metal/tripwire", "nature/taproot"])
	_check(_told_card()[1].begins_with("In campo non avete niente"), "Rigoglio senza niente in campo: lo dice")
	var lasting: DuelMoves.Placed = _put_thing()
	lasting.turns = 1
	var trap: DuelMoves.Placed = _put_thing(Fx.TRAP)
	trap.effect.damage = 20.0
	trap.effect.count = 2
	trap.count = 1
	trap.damage = 10.0
	trap.part = 0.5
	_duel._moves.placed.append_array([lasting, trap])
	_duel._reactions._leave(_data(Kd.POOL), 1.0)
	_duel._reactions.things[0].turns = 1
	_act(0, 1)
	_same([lasting.turns, trap.count, trap.damage, trap.part, _duel._reactions.things[0].turns], [3, 2, 20.0, 1.0, 2], "tutto ricomincia: durate, trappole, pozza")
	# Innesto.
	_ready_for(Kd.GRAFT)
	_act(0, 1)
	_check(_chips().contains("innesto"), "Innesto: si vede")
	_pass_round()
	_pass_round()
	_same(Array(_named("Innesto")), [_share(Kd.GRAFT)], "a fine turno si colpisce, una volta")


# --- Aria e Fulmine ---

func _check_air() -> void:
	# Affilatura.
	_ready_for(Kd.SHARPEN, [], [_strike(_water)])
	var cost: float = _cost(1)
	_act(0, 1)
	_same(cost - _cost(1), 8.0, "Affilatura: le mosse costano 8 in meno")
	_pass_round()
	_same(_cost(1), cost, "a fine giro no")
	# Calamita.
	_ready_for(Kd.MAGNET, [], [_strike(_water)])
	_check(_told_card()[1].begins_with("Nessun altro ha ancora agito"), "Calamita per prima: lo dice")
	_act(1, 0)
	_act(2, 0)
	_duel._set_mark(_data(Kd.MAGNET).reaction.element_a, 1)
	var told: String = _told_card()[1]
	var base: int = _duel._reactions._base_damage(_duel._setup.fighters[1]) + _duel._reactions._base_damage(_duel._setup.fighters[2])
	_check(told.contains("gratis: %d" % base), "la carta dice quanto (%s)" % told)
	var focus: float = _duel._focus - _cost(0)
	_events.erase("action_resolved")
	_act(0, 1)
	var who: Array = (_events["action_resolved"] as Array).map(func(args: Array) -> int: return args[0])
	_same(who, [0, 1, 2], "chi ha già agito colpisce ancora, in fila")
	_same([_duel._focus, _duel._actions_left], [focus, 0], "gratis: né Focus né azioni")
	_same(_duel._acted, PackedByteArray([1, 1, 1]), "e risultano tutti già passati")
	# Corrente ascensionale.
	_ready_for(Kd.LIFT)
	_act(0, 1)
	_same(_duel._stagger, 1, "Corrente ascensionale: un passo verso la caduta")
	_ready_for(Kd.LIFT)
	_knock_down()
	_check(_told_card()[1].begins_with("È già a terra"), "a terra non serve, e lo dice")


func _cost(who: int) -> float:
	_duel._actor = who
	return _duel._choice_cost(_duel._setup.fighters[who], 1)


# --- Corruzione ---

func _check_corruption() -> void:
	# Mutazione.
	_ready_for(Kd.MUTATE)
	_duel.config.tamer_target_every = 1
	_check(_told_card()[2].contains("30%"), "Mutazione: la carta dice il prezzo (%s)" % _told_card()[2])
	_act(0, 1)
	_pass_round()
	_same([Array(_blows()), Array(_named("Mutazione"))], [[13], [_share(Kd.MUTATE)]], "l'attacco è più forte, poi scoppia")
	_pass_round()
	_same([_blows()[-1], _named("Mutazione").size()], [10, 1], "una volta sola")
	# Oblio.
	_ready_for(Kd.OBLIVION)
	_check(_told_card()[1].begins_with("Non ha stati") and _told_card()[2].is_empty(), "Oblio senza stati: solo lo scoppio, e niente prezzo")
	for state: S in [S.BURN, S.WEAKENED, S.CHARGED]:
		_give(state)
	_check(_told_card()[1].contains(str(_share(Kd.OBLIVION, 3))), "tre stati: %s" % _told_card()[1])
	_duel._states.consume(S.CHARGED)
	_act(0, 1)
	_same([Array(_named("Oblio")), _duel._states.distinct()], [[_share(Kd.OBLIVION, 2)], 0], "perde vita per ognuno, e li perde")
	# Spolpato.
	_ready_for(Kd.FLAY, [], [_strike(_water, func(data: DuelMoveData) -> void: data.hits = 3)], [_strike(_water)])
	_act(0, 1)
	_same(_named("Spolpato").size(), 0, "Spolpato: il colpo che lo fa non conta")
	_act(1, 1)
	_same(Array(_named("Spolpato")), [_share(Kd.FLAY) * 3], "tre colpi, tre volte")
	_attacks(2)
	_pass()
	var could: Array = []
	for k: int in 3000:
		if _duel._state == State.INTERVENING:
			could.append([_duel._help.can(0), _duel._help.can(1), _duel._help.can(2)])
			_duel.on_action_chosen(0)
		if _turn() == DuelSystem.Side.PLAYER and _duel._state == State.CHOOSING:
			break
		_duel.advance(STEP)
	_same(could.slice(0, 2), [[false, false, true], [true, true, true]], "contro il primo attacco difende solo chi è rimasto fermo")
	_events.erase("boss_state_damage")
	_act(2, 0)
	_same(_named("Spolpato").size(), 1, "vale anche il giro dopo, coi colpi base")
	_pass_round()
	_check(not _chips().contains("spolpato"), "poi finisce")
	# Escrescenza.
	_ready_for(Kd.GROWTH)
	_act(0, 1)
	_duel.config.tamer_target_every = 0
	_duel._tamer_hp = _duel._tamer_max_hp
	for k: int in 4:
		_pass_round()
	_same(Array(_named("Escrescenza")), [_share(Kd.GROWTH), _share(Kd.GROWTH, 2), _share(Kd.GROWTH, 3)], "Escrescenza: tre giri, ogni volta di più")
	_same(_duel._tamer_max_hp - _duel._tamer_hp, 3 * roundi(_duel._tamer_max_hp * 0.03), "e punge il domatore ogni volta")
	# Ritorno.
	_ready_for(Kd.REWIND)
	_check(_told_card()[1].begins_with("In questo giro non ha perso stati") and _told_card()[2].is_empty(), "Ritorno senza niente da riprendere")
	_give(S.BURN, 3)
	_give(S.CHARGED, 2)
	_give(S.WEAKENED)
	var full: PackedStringArray = _duel._states.names()
	for state: S in [S.BURN, S.CHARGED, S.WEAKENED]:
		_duel._states.consume(state)
	_check(not _told_card()[2].is_empty(), "adesso serve, e dice il prezzo")
	_act(0, 1)
	_same(_duel._states.names(), full, "li riprende com'erano")
	_check(_chips().contains("riposa il giro dopo"), "si vede che riposerà")
	_pass_round()
	_same([_duel._can_act(0), _duel._can_act(1), _last("who_can_act_changed")[0][0]], [false, true, DuelSystem.TIRED], "chi l'ha fatta riposa un giro")
	_pass_round()
	_check(_duel._can_act(0), "poi torna")
	# Fermo immagine.
	_ready_for(Kd.FREEZE, [], [_strike(_water)])
	_duel.config.tamer_target_every = 1
	_attacks(2)
	_act(0, 1)
	_duel._mark = null
	_same(_loss(func() -> void: _act(1, 1)), 0.0, "Fermo immagine: fino a fine giro non lo ferisce niente")
	_same([_duel._mark, _last("action_resolved")[3]], [_water, 0], "ma il segno lo prende, e il danno scritto è zero")
	_duel._charge = _duel._charge_max()
	_same(_duel.all_out_damage(), 0, "nemmeno l'All-Out")
	_pass_round()
	_same(_blows().size(), 1, "perde un attacco")
	_check(_loss(func() -> void: _act(1, 1)) > 0.0, "il giro dopo si ferisce di nuovo")
	_ready_for(Kd.FREEZE)
	_duel._lost_last_turn = true
	_check(_told_card()[1].begins_with("Un attacco l'ha già perso") and _told_card()[2].is_empty(), "mai due turni di fila: lo dice, e non paga il prezzo")
	# Proiettile vivo.
	_ready_for(Kd.FLING)
	_check(_told_card()[1].begins_with("In campo non avete niente"), "Proiettile vivo senza niente in campo")
	for k: int in 7:
		_duel._moves.placed.append(_put_thing())
	_act(0, 1)
	_same([Array(_named("Proiettile vivo")), _duel._tamer_max_hp - _duel._tamer_hp], [[_share(Kd.FLING, 5)], roundi(_duel._tamer_max_hp * 0.05)], "danno per ogni cosa, al più cinque; e qualcosa rimbalza")


# --- Le regole di tutte ---

func _check_twice() -> void:
	_ready_for(Kd.LIFT, [], [_strike(_data(Kd.LIFT).reaction.element_b)])
	_act(0, 1)
	_duel._set_mark(_data(Kd.LIFT).reaction.element_a, 0)
	_same(_told_card(1, 1)[1], DuelReactions.DONE, "la stessa due volte nel giro: la carta lo dice")
	_act(1, 1)
	_same([_count("reaction_triggered"), _count("reaction_worked"), _duel._stagger], [2, 1, 1], "due scoppi, un effetto solo")
	_pass_round()
	_duel._set_mark(_data(Kd.LIFT).reaction.element_a, 0)
	_act(1, 1)
	_same(_duel._stagger, 2, "il giro dopo torna a valere")


# Fusione, Radici, Vapore, Sabbie, Mutazione e Fermo immagine non toccano l'attacco speciale.
func _check_special() -> void:
	for kind: Kd in [Kd.MERGE, Kd.ROOT, Kd.HIDE_TAMER, Kd.SINK, Kd.MUTATE, Kd.FREEZE, Kd.SAND]:
		_ready_for(kind)
		_attacks(1)
		var special: BossAttackData = (load("res://data/bosses/attacks/fauci.tres") as BossAttackData).duplicate() as BossAttackData
		_duel.boss.special = special
		_duel._special_round = _duel._round
		_duel._special_warned = true
		_act(0, 1)
		_pass()
		var hurt: Array = []
		for k: int in 5000:
			if _duel._state == State.INTERVENING:
				hurt = [_duel._target, _duel.hit_size(0, 1.0), _duel._reactions.missed_hits()]
				_duel.on_action_chosen(0)
			if _duel._state == State.BOSS_ATTACK and hurt.is_empty():
				hurt = [_duel._target, _duel.hit_size(0, 1.0), _duel._reactions.missed_hits()]
			if _turn() == DuelSystem.Side.PLAYER and _duel._state == State.CHOOSING:
				break
			_duel.advance(STEP)
		_same(hurt, [-1, roundi(_duel._tamer_max_hp * 0.5), 0], "%s: l'attacco speciale resta com'era" % _data(kind).reaction.display_name)


func _check_reactions_off() -> void:
	_active = false
	_ready_for(Kd.LIFT)
	_same(_told_card(), PackedStringArray(), "spente: la carta non dice niente")
	_act(0, 1)
	_same([_duel._stagger, _count("reaction_worked"), _count("reaction_triggered")], [0, 0, 1], "e resta l'effetto di prima")
	_active = true


# --- Con le mosse vere ---

const SQUADS: Array[PackedStringArray] = [
	["furetto_mascherato", "medusa_occhio", "talpa_geode", "lemure_fogliato"],
	["colibri_vortice", "lumaca_rovi", "tartaruga_cyborg", "tasso_occhi"],
	["furetto_mascherato", "tasso_occhi", "colibri_vortice"],
	["medusa_occhio", "tartaruga_cyborg"],
]


func _real(titles: PackedStringArray, dice: RandomNumberGenerator, boss: String) -> void:
	var fighters: Array = []
	for title: String in titles:
		if not ResourceLoader.exists("res://data/monsters/%s.tres" % title):
			continue
		var monster: MonsterData = load("res://data/monsters/%s.tres" % title)
		var moves: Array = []
		for folder: String in FOLDERS:
			for file: String in ResourceLoader.list_directory("res://data/moves/" + folder):
				moves.append("%s/%s" % [folder, file.get_basename()])
		var mine: Array = []
		while mine.size() < 4:
			var pick: String = moves[dice.randi_range(0, moves.size() - 1)]
			if not mine.has(pick):
				mine.append(pick)
		fighters.append(_plain(title, mine.map(func(name: String) -> TechniqueData: return (load("res://data/moves/%s.tres" % name) as TechniqueData).fitted_to(monster, 2))))
		(fighters[-1] as DuelFighter).max_life = 300.0
	_play(fighters, "stratega" if fighters.size() > 3 else "specialista" if fighters.size() == 3 else "cacciatore")
	var held: BossData = (load("res://data/bosses/%s.tres" % boss) as BossData).duplicate() as BossData
	held.max_hp = 6000.0
	_duel.boss = held


# Tanti duelli a caso: la previsione di ogni intervento scelto deve essere quella giusta.
func _check_forecasts() -> void:
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = 11
	var wrong: PackedStringArray = []
	var tried: int = 0
	var seen: Dictionary[String, int] = {}
	for game: int in 40:
		seed(100 + game)
		_real(SQUADS[game % SQUADS.size()], dice, ["rampasso", "lombrico", "squalo", "sfinge", "padrone"][game % 5])
		var told: DuelInterventions.Outcome = null
		var before: PackedFloat32Array = PackedFloat32Array()
		var about: String = ""
		for k: int in 9000:
			if _duel._state == State.ENDED or _duel._round > 7:
				break
			if told != null and _duel._state == State.BOSS_GAP and not _duel._scene_busy:
				var now: PackedFloat32Array = _duel._all_life()
				for target: int in now.size():
					var want: float = clampf(before[target] - told.losses.get(target, 0) + told.heals.get(target, 0), 0.0, INF)
					if absf(now[target] - want) > 3.0 and told.rescuer < 0 and not told.falls.has(target) and not _duel._stand_used:
						wrong.append("%s: %d ha %d, atteso %d" % [about, target, now[target], want])
				tried += 1
				told = null
			if _duel._state == State.INTERVENING:
				var rows: Array[DuelInterventions.Row] = _duel._help.rows(_duel._helper)
				var choice: int = dice.randi_range(0, rows.size() - 1)
				if not rows[choice].usable:
					choice = 0
				# Il miele di chi provoca cura tutti dopo, per conto suo.
				told = rows[choice].outcome if _duel._taunt_now == null or _duel._taunt_now.heal <= 0.0 else null
				before = _duel._all_life()
				about = "duello %d giro %d, %s, %s [%s]" % [game, _duel._round, _duel._attack.display_name, rows[choice].title, _chips()]
				# Quello che la reazione fa a fine attacco non è dell'intervento.
				for name: String in _duel._reactions.notes():
					seen[name.get_slice(":", 0).get_slice(" ", 0)] = seen.get(name.get_slice(":", 0).get_slice(" ", 0), 0) + 1
				_duel.on_action_chosen(choice)
			elif _duel._state == State.CHOOSING:
				_duel._focus = _duel._focus_max
				if _duel._mark == null:
					_duel._set_mark(TYPES[dice.randi_range(0, TYPES.size() - 1)], 0)
				_duel.on_action_chosen(_random_choice(dice))
			elif _duel._state == State.TARGETING:
				_duel.on_support_target_chosen(dice.randi_range(0, _duel._setup.fighters.size()))
			elif _duel._state == State.ORDERING:
				_pass()
			else:
				_duel.advance(STEP)
	_same(wrong.slice(0, 12), PackedStringArray(), "%d attacchi finiscono come promesso" % tried)
	_check(tried > 250, "abbastanza attacchi (%d)" % tried)
	print("      durante gli attacchi c'erano: %s" % seen)


func _random_choice(dice: RandomNumberGenerator) -> int:
	var affordable: PackedByteArray = _last("choices_offered")[6]
	var usable: Array[int] = []
	for k: int in affordable.size():
		if affordable[k] == 1:
			usable.append(k)
	return usable[dice.randi_range(0, usable.size() - 1)]


# Duelli interi: ognuna scatta davvero con le mosse vere, e il duello arriva sempre in fondo.
func _check_whole_duels() -> void:
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = 5
	var fired: Dictionary[String, int] = {}
	var stuck: int = 0
	for game: int in 160:
		seed(500 + game)
		_real(SQUADS[game % SQUADS.size()], dice, ["rampasso", "lombrico", "squalo", "sfinge", "padrone"][game % 5])
		for k: int in 12000:
			if _duel._state == State.ENDED or _duel._round > 9:
				break
			match _duel._state:
				State.INTERVENING:
					_duel.on_action_chosen(_first_usable(dice))
				State.CHOOSING:
					_duel._focus = _duel._focus_max
					_duel.on_action_chosen(_random_choice(dice))
				State.TARGETING:
					_duel.on_support_target_chosen(dice.randi_range(0, _duel._setup.fighters.size()))
				State.ORDERING:
					_pass()
				_:
					_duel.advance(STEP)
		if _duel._state != State.ENDED and _duel._round <= 9:
			stuck += 1
		for args: Array in _events.get("reaction_worked", []):
			if not args[2]:
				var name: String = (args[0] as DuelReactionData).reaction.display_name
				fired[name] = fired.get(name, 0) + 1
	_same(stuck, 0, "nessun duello si blocca")
	_same(SET.list.filter(func(data: DuelReactionData) -> bool: return not fired.has(data.reaction.display_name)).map(func(data: DuelReactionData) -> String: return data.reaction.display_name), [], "ognuna delle 28 scatta con le mosse vere")
	print("      quante volte: %s" % fired)


func _first_usable(dice: RandomNumberGenerator) -> int:
	var rows: Array[DuelInterventions.Row] = _duel._help.rows(_duel._helper)
	var choice: int = dice.randi_range(0, rows.size() - 1)
	return choice if rows[choice].usable else 0
