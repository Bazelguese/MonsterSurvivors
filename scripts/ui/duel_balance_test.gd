extends Control
## L'equilibrio del duello col boss (docs/MOSSE_DUELLO.md, sezione 8):
## scenes/tests/test_duel_balance.tscn. Gioca tanti duelli senza schermo, con
## squadre e mosse a caso, e scrive quanti giri durano, quanti se ne vincono e
## qual è il colpo più grosso. Non ha un "giusto": serve a scegliere i numeri.
## Nel turno del boss: nessun intervento, interventi a caso, scelti bene.
## Opzioni dopo "--": --duels=N (per riga), --boss-hp=N, --power=X (Potenza di
## tutti, prima del moltiplicatore della classe, come nella partita), --seed=N, --squad=N (mostri in campo), --way=K (una riga sola, da 0),
## --no-orders (il domatore non dà ordini),
## --only-order=class|focus (dà solo quello, per confrontare quanto valgono),
## --class-order=X, --focus-order=X (quanto dà l'ordine: amount dei suoi dati),
## --boss-damage=X (quanta parte del suo danno fa il boss), --stage=N (lo stadio dei mostri), --moves=N (quante mosse),
## --hit=X (quanto più forte il boss colpisce i mostri, con questa squadra),
## --floored (il boss comincia a terra, come dopo la tana della brughiera), --notches=N (con
## tanti colpi di Squilibrio già presi, le roccaforti liberate),
## --veins=shell:nature,rage,sleep,eyes,heart (le vene spezzate della brughiera),
## --relics=comet,staff,... (i cimeli della brughiera, coi nomi dei file relic_*.tres),
## --setup=<file.tres> (una squadra vera, salvata da test_zones_autoplay con --save-setup;
## --life=X le dà un boss con X volte la vita; una di data/duel/ prende la classe da --squad, scritta dopo),
## --level=N (mostri veri di quel livello, con le loro dieci statistiche, al posto di --power),
## --no-stats (gli stessi mostri, ma contano solo Potenza, vita e difese: quanto pesano le altre),
## --team=furetto_mascherato:riposte+hot_breath;talpa_geode (questi mostri con queste mosse, coi
## nomi dei file; senza mosse, le sue a caso: così si vede quanto vale un modo di giocare),
## --plan=ball_lightning,needlestorm/stuzzica,flurry (con --team: le mosse da provare per prime, in
## ordine; "/" separa i giri, che ricominciano da capo; quando non si può, sceglie come al solito),
## --rest=N (N mostri fermi apposta a ogni giro, per misurare la guardia),
## --practice (la squadra del duello di prova, con mosse che si aprono fra loro),
## --rest-every=N (ma solo un giro ogni N),
## --no-class (senza le regole della classe nel duello),
## --road=1|2 (Stratega: chiude appena una chiusura è aperta, o cerca sempre la seconda
## preparazione, risparmiando il Focus per tutte e tre; senza, guarda i numeri),
## --combo=X (quanto il bot cerca di aprire le chiusure dei compagni, di norma 130),
## --bench=N (N mostri in riserva, che il bot fa entrare col cambio; al massimo quelli che
## avanzano delle otto linee), --no-swaps (la riserva c'è ma non entra),
## --passives=mix|0|1|2|any|none (le passive dei mostri: una delle due normali a caso, sempre la
## prima, la seconda o la nascosta, una qualunque delle tre, nessuna),
## --passive=glutton (solo questa, sul suo mostro che è sempre in squadra; gli altri senza: col
## nome in minuscolo di PassiveData.Effect. Con --passives=none lo stesso mostro senza),
## --set=nome:valore,... (numeri di duel.tres da provare), --quit-at-end.
## "Di colpo": quanti mostri cadono per duello con un attacco solo partendo
## quasi pieni (almeno nove decimi della vita).

const CONFIG: DuelConfig = preload("res://data/config/duel.tres")
const CHART: TypeChart = preload("res://data/types/chart.tres")
const ALL_OUT: AllOutConfig = preload("res://data/config/all_out.tres")
## Con --boss=<nome> un altro boss.
var _boss: BossData = DuelGate.practice_boss if DuelGate.practice_boss != null else preload("res://data/bosses/rampasso.tres")
## La classe di chi ha in campo 2, 3 o 4 mostri: decide il suo ordine.
const CLASSES: Array[ClassData] = [preload("res://data/classes/cacciatore.tres"), preload("res://data/classes/specialista.tres"), preload("res://data/classes/stratega.tres")]
static var LINES: PackedStringArray = RosterLines.files()
const STEP: float = 0.04
const MAX_ROUNDS: int = 40

var _duels: int = 60
var _floored: bool = false
var _notches: int = 0
var _saved: DuelSetup
## Con --team: "linea" o "linea:mossa+mossa", una per mostro.
var _team: PackedStringArray = PackedStringArray()
var _meals: Dictionary[String, Array] = {}
## Con --plan: per ogni giro, le mosse da provare per prime.
var _plan: PackedStringArray = PackedStringArray()
var _life: float = 1.0
var _passives: String = "mix"
var _passive: PassiveData
var _passive_line: String = ""
## Quante volte ogni passiva si è fatta sentire.
var _worked: Dictionary[String, int] = {}
var _veins: PackedStringArray = PackedStringArray()
var _relics: Array[RelicData] = []
var _boss_damage: float = 1.0
var _stage: int = 3
var _moves_each: int = 4
var _power: float = 2.0
var _level: int = 0
var _no_stats: bool = false
## Con --rule=X un'altra forza per la regola del boss (di norma quella dei suoi dati).
var _rule_amount: float = -1.0
var _boss_hp: float = _boss.max_hp
var _duel: DuelSystem
## L'ultima offerta.
var _fighter: int = 0
var _damages: PackedInt32Array = []
var _usable: PackedByteArray = []
var _costs: PackedFloat32Array = []
var _matchups: PackedInt32Array = []
var _best_matchup: int = 0
var _elements: Array[TypeData] = []
var _roles: PackedInt32Array = []
var _closes: PackedByteArray = []
## Le chiusure giocate, quante aperte da un compagno, e i duelli senza.
var _closings: int = 0
var _opened_closings: int = 0
var _opened_now: int = 0
var _never_opened: int = 0
## Quanto il bot tiene a preparare per un compagno (--combo=X: 20 = come una
## preparazione qualunque; di più = cerca sempre la combinazione).
var _combo_worth: float = 130.0
## Mostri tenuti fermi apposta a ogni giro (--rest=N), per vedere se conviene.
var _rest: int = 0
var _rest_every: int = 1
## Come gioca lo Stratega (--road=N, 0 = guarda i numeri), e quante chiusure ha
## fatto con due o più preparazioni.
var _road: int = 0
var _saved_round: int = -1
var _saving: bool = false
var _doubled: int = 0
## Il danno dato dalle regole della classe, su tutto quello fatto al boss.
var _class_damage: float = 0.0
var _all_damage: float = 0.0
var _rounds_played: int = 0
var _factor: float = 1.0
## Quante volte si è rientrati, e quanti colpi a boss a terra.
var _returns: int = 0
var _downed_hits: int = 0
## Duelli in cui è rimasto in piedi un mostro solo, e quanti vinti lo stesso.
var _left_alone: int = 0
var _alone_won: int = 0
var _was_alone: bool = false
var _targets: PackedByteArray = []
var _hp: int = 0
var _action_hp: int = 0
var _biggest: int = 0
var _biggest_name: String = ""
## Il colpo più grosso di ogni mossa, su tutti i duelli.
var _best_of: Dictionary = {}
var _uses_of: Dictionary = {}
var _names: PackedStringArray = []
var _count: int = 3
var _way: int = -1
## La scelta degli interventi, come la offre il duello.
var _helper: int = 0
var _rows: Array[DuelInterventions.Row] = []
## Il buio (--eyes=X): quante volte capisce chi sta puntando; chi crede; quante volte è stato buio e ha indovinato.
var _eyes: float = 0.7
var _believed: int = 0
var _darks: int = 0
var _guesses: Vector2i = Vector2i.ZERO
## Quante reazioni sono scoppiate, e quante volte ognuna ha fatto la sua cosa (--no-reactions
## rimette i tre effetti di prima).
var _bursts: int = 0
## Quante in difesa, e quante difese hanno lasciato il boss aperto (--no-defences le spegne).
var _help_bursts: int = 0
var _help_opened: int = 0
var _reacted: Dictionary[String, int] = {}
## Quante volte è scattato ogni incastro (--no-interlocks li spegne).
var _locked: Dictionary[String, int] = {}
var _can_help: PackedByteArray = []
var _knocked_out: int = 0
## Cadute con un attacco solo da quasi pieni, e la vita (in parte della massima)
## che ogni mostro aveva quando l'attacco è partito.
var _felled_at_once: int = 0
var _life_before: PackedFloat32Array = []
var _specials: int = 0
var _special_share: float = -1.0
var _stands: int = 0
## Il solo ordine che dà ("" = quello che gli pare meglio).
var _only_order: String = ""
## Quante volte una mossa ha usato l'ordine di classe, e quante azioni sono state
## attacchi base (su quante).
var _boosts: PackedStringArray = []
var _paid: int = 0
var _bases: int = 0
var _actions: int = 0
## Quanti mostri in riserva (--bench=N), quanti cambi e quanti al posto di chi era a terra.
var _bench: int = 0
var _swaps: int = 0
var _swaps_down: int = 0
var _orders_of: Dictionary[String, int] = {}
## Interventi: quante volte ogni mossa era fra le voci e quante è stata scelta,
## e le scelte per etichetta (Difende, Assiste, Devia, Soccorre).
var _helps_offered: Dictionary[String, int] = {}
var _helps_picked: Dictionary[String, int] = {}
var _styles_picked: Dictionary[String, int] = {}


func _ready() -> void:
	CONFIG.set(&"interventions", true)
	seed(1)
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--duels="):
			_duels = arg.trim_prefix("--duels=").to_int()
		elif arg.begins_with("--boss-hp="):
			_boss_hp = arg.trim_prefix("--boss-hp=").to_float()
		elif arg.begins_with("--boss-damage="):
			_boss_damage = arg.trim_prefix("--boss-damage=").to_float()
		elif arg.begins_with("--stage="):
			_stage = arg.trim_prefix("--stage=").to_int()
		elif arg.begins_with("--moves="):
			_moves_each = arg.trim_prefix("--moves=").to_int()
		elif arg.begins_with("--power="):
			_power = arg.trim_prefix("--power=").to_float()
		elif arg.begins_with("--level="):
			_level = arg.trim_prefix("--level=").to_int()
		elif arg == "--no-stats":
			_no_stats = true
		elif arg.begins_with("--seed="):
			seed(arg.trim_prefix("--seed=").to_int())
		elif arg.begins_with("--squad="):
			_count = arg.trim_prefix("--squad=").to_int()
		elif arg.begins_with("--eyes="):
			_eyes = arg.trim_prefix("--eyes=").to_float()
		elif arg.begins_with("--way="):
			_way = arg.trim_prefix("--way=").to_int()
		elif arg.begins_with("--relics="):
			for relic: String in arg.trim_prefix("--relics=").split(","):
				_relics.append(load("res://data/zones_spike/relic_%s.tres" % relic))
		elif arg.begins_with("--fruits="):
			# I frutti dell'attacco base: --fruits=doppianana+uvalanga* (a tutti) o mostro:frutti,...
			var wrong: PackedStringArray = PackedStringArray()
			_meals = FruitTally.parse(arg.trim_prefix("--fruits=").to_lower(), wrong)
			if not wrong.is_empty():
				printerr("[NO] FERMATA: %s" % "; ".join(wrong))
				get_tree().quit(1)
				return
		elif arg.begins_with("--veins="):
			_veins = arg.trim_prefix("--veins=").split(",")
		elif arg == "--floored":
			_floored = true
		elif arg.begins_with("--team="):
			_team = arg.trim_prefix("--team=").split(";")
			_count = _team.size()
		elif arg.begins_with("--plan="):
			_plan = arg.trim_prefix("--plan=").split("/")
		elif arg.begins_with("--setup="):
			_saved = load(arg.trim_prefix("--setup="))
			_count = _saved.fighters.size()
		elif arg == "--practice" or arg == "--commons":
			# --commons: la squadra di prova con le mosse comuni.
			_saved = (load("res://data/duel/%s.tres" % ("prova_classi" if arg == "--practice" else "prova_comuni")) as DuelSetup).for_class(CLASSES[_count - 2]).grown(CONFIG.wide_stats)
			_saved.focus = 60.0
			_saved.all_out_charge = 40.0
		elif arg.begins_with("--rule="):
			_rule_amount = arg.trim_prefix("--rule=").to_float()
		elif arg.begins_with("--life="):
			_life = arg.trim_prefix("--life=").to_float()
		elif arg.begins_with("--notches="):
			_notches = int(arg.trim_prefix("--notches="))
		elif arg.begins_with("--rest="):
			_rest = arg.trim_prefix("--rest=").to_int()
		elif arg.begins_with("--rest-every="):
			_rest_every = maxi(arg.trim_prefix("--rest-every=").to_int(), 1)
		elif arg == "--no-class":
			CONFIG.set(&"class_rules", false)
		elif arg.begins_with("--road="):
			_road = arg.trim_prefix("--road=").to_int()
		elif arg.begins_with("--combo="):
			_combo_worth = arg.trim_prefix("--combo=").to_float()
		elif arg.begins_with("--bench="):
			_bench = arg.trim_prefix("--bench=").to_int()
		elif arg.begins_with("--passives="):
			_passives = arg.trim_prefix("--passives=")
		elif arg.begins_with("--passive="):
			var wanted: int = PassiveData.Effect.keys().find(arg.trim_prefix("--passive=").to_upper())
			for line: String in LINES:
				for passive: PassiveData in (load("res://data/monsters/%s.tres" % line) as MonsterData).all_passives():
					if passive.effect == wanted:
						_passive = passive
						_passive_line = line
		elif arg == "--no-swaps":
			CONFIG.set(&"swaps", false)
		elif arg == "--no-orders":
			CONFIG.set(&"orders", false)
		elif arg.begins_with("--only-order="):
			_only_order = arg.trim_prefix("--only-order=")
		elif arg.begins_with("--class-order="):
			for data: ClassData in CLASSES:
				data.duel_order.amount = arg.trim_prefix("--class-order=").to_float()
		elif arg.begins_with("--focus-order="):
			for order: DuelOrderData in CONFIG.tamer_orders:
				if order.kind == DuelOrderData.Kind.FOCUS:
					order.amount = arg.trim_prefix("--focus-order=").to_float()
		elif arg.begins_with("--hit="):
			CONFIG.set(&"monster_hit_by_squad", PackedFloat32Array([arg.trim_prefix("--hit=").to_float()]))
		elif arg.begins_with("--set="):
			for pair: String in arg.trim_prefix("--set=").split(","):
				if pair.begins_with("special:"):
					_special_share = pair.get_slice(":", 1).to_float()
				else:
					CONFIG.set(pair.get_slice(":", 0), str_to_var(pair.get_slice(":", 1)))
	# Una squadra di prova (senza classe): la classe la dice --squad, come nel duello di prova.
	if _saved != null and _saved.tamer_class == null:
		_saved = _saved.for_class(CLASSES[clampi(_count, 2, 4) - 2]).grown(CONFIG.wide_stats)
		_saved.focus = 60.0
		_saved.all_out_charge = 40.0
	print("Equilibrio: boss %d di vita, Potenza %.2f, %d mostri, %d duelli per riga" % [roundi(_boss_hp), _power, _count, _duels])
	for way: int in 3:
		if _way < 0 or _way == way:
			_play_many(["non interviene mai", "interviene a caso", "sceglie bene"][way], way)
	var names: Array = _best_of.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return _best_of[a] > _best_of[b])
	print("Colpi più grossi (in parte della vita del boss):")
	for k: int in mini(12, names.size()):
		print("  %s: %d (%.0f%%)" % [names[k], _best_of[names[k]], 100.0 * _best_of[names[k]] / _boss_hp])
	_print_helps()
	print("Ordini dati: %s" % str(_orders_of))
	print("Cambi: %.2f per duello, %d%% al posto di chi era a terra" % [float(_swaps) / maxi(_duels * (3 if _way < 0 else 1), 1), roundi(100.0 * _swaps_down / maxi(_swaps, 1))])
	if not _worked.is_empty():
		print("Passive: %s" % str(_worked))
	print("Incastri per duello (senza sbilanciato e carico): %.2f %s" % [float(_locked.values().reduce(func(sum: int, each: int) -> int: return sum + each, 0)) / maxi(_duels * (3 if _way < 0 else 1), 1), _locked])
	var games: float = maxf(_duels * (3 if _way < 0 else 1), 1)
	print("Reazioni per duello: %.2f scoppi, %.2f con la loro cosa %s" % [_bursts / games, float(_reacted.values().reduce(func(sum: int, each: int) -> int: return sum + each, 0)) / games, _reacted])
	print("Difese per duello: %.2f reazioni, %.2f aperture" % [_help_bursts / games, _help_opened / games])
	print("Ordini di classe usati da una mossa: %d; attacchi base %d%% delle azioni" % [_paid, roundi(100.0 * _bases / maxi(_actions, 1))])
	print("Chiusure: %d, aperte da un compagno %d%%; duelli senza nemmeno una aperta: %d" % [_closings, roundi(100.0 * _opened_closings / maxi(_closings, 1)), _never_opened])
	print("Classe: chiusure con due preparazioni %d%%, rientri %d%% delle azioni, azioni col boss a terra %d%%, danno dato dalla classe %d%%" % [roundi(100.0 * _doubled / maxi(_closings, 1)), roundi(100.0 * _returns / maxi(_actions, 1)), roundi(100.0 * _downed_hits / maxi(_actions, 1)), roundi(100.0 * _class_damage / maxf(_all_damage, 1.0))])
	print("Danno al boss per giro: %.1f" % (_all_damage / maxi(_rounds_played, 1)))
	print("Rimasti con un mostro solo: %d duelli, vinti lo stesso %d%%" % [_left_alone, roundi(100.0 * _alone_won / maxi(_left_alone, 1))])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit()


# Serve a vedere se un intervento è sempre il migliore, o se uno non serve mai.
func _print_helps() -> void:
	var titles: Array = _helps_offered.keys().filter(func(title: String) -> bool: return _helps_offered[title] >= 15)
	var share: Callable = func(title: String) -> float: return float(_helps_picked.get(title, 0)) / _helps_offered[title]
	titles.sort_custom(func(a: String, b: String) -> bool: return share.call(a) > share.call(b))
	var lines: PackedStringArray = []
	for title: String in titles:
		lines.append("%s %d%%" % [title, roundi(100.0 * share.call(title))])
	print("Interventi scelti quando si potevano scegliere: %s" % ", ".join(lines))
	print("Interventi per etichetta: %s" % str(_styles_picked))


func _play_many(title: String, way: int) -> void:
	_knocked_out = 0
	_felled_at_once = 0
	_specials = 0
	_stands = 0
	var rounds: PackedInt32Array = []
	var lost_rounds: PackedInt32Array = []
	var wins: int = 0
	for k: int in _duels:
		var won: bool = _play(way)
		_rounds_played += _duel._round
		if won:
			wins += 1
			rounds.append(_duel._round)
		else:
			lost_rounds.append(_duel._round)
	rounds.sort()
	lost_rounds.sort()
	var total: float = 0.0
	for value: int in rounds:
		total += value
	print("  %s: vinti %d%%, media %.2f giri, giri per vincere %s, giri quando si perde %s, KO per duello %.2f (di colpo %.2f), speciali %.2f, ultime salvezze %.2f" % [title, roundi(100.0 * wins / _duels), total / maxi(rounds.size(), 1), _spread(rounds), _spread(lost_rounds), float(_knocked_out) / _duels, float(_felled_at_once) / _duels, float(_specials) / _duels, float(_stands) / _duels])
	if _darks > 0:
		print("    al buio %.2f volte per duello, indovinato %d%%" % [float(_darks) / _duels, roundi(100.0 * _guesses.x / maxi(_guesses.x + _guesses.y, 1))])
	_darks = 0
	_guesses = Vector2i.ZERO


# Il quarto più corto, il mezzo e il quarto più lungo.
func _spread(values: PackedInt32Array) -> String:
	if values.is_empty():
		return "-"
	return "%d / %d / %d" % [values[values.size() / 4], values[values.size() / 2], values[values.size() * 3 / 4]]


func _play(way: int) -> bool:
	if _duel != null:
		_duel.free()
	var boss: BossData = _boss.duplicate() as BossData
	boss.max_hp = _boss_hp
	if _rule_amount >= 0.0 and boss.rule != null:
		boss.rule = boss.rule.duplicate() as BossRuleData
		boss.rule.amount = _rule_amount
	if _special_share >= 0.0:
		boss.special = boss.special.duplicate() as BossAttackData
		boss.special.tamer_life_share = _special_share
	_duel = DuelSystem.new()
	_duel.config = CONFIG
	_duel.chart = CHART
	_duel.boss = boss
	_duel.all_out = ALL_OUT
	add_child(_duel)
	_duel.set_process(false)
	_duel.choice_marks_offered.connect(func(roles: PackedInt32Array, closes: PackedByteArray) -> void:
		_roles = roles
		_closes = closes)
	_duel.choices_offered.connect(func(fighter: int, names: PackedStringArray, elements: Array[TypeData], costs: PackedFloat32Array, damages: PackedInt32Array, matchups: PackedInt32Array, usable: PackedByteArray, _r: PackedStringArray, _n: PackedStringArray) -> void:
		_fighter = fighter
		_names = names
		_elements = elements
		_damages = damages
		_costs = costs
		_matchups = matchups
		_usable = usable)
	_duel.support_targets_offered.connect(func(_f: int, _c: int, _n: PackedStringArray, usable: PackedByteArray) -> void: _targets = usable)
	_duel.gaze_told.connect(func(over: PackedInt32Array, prey: int, _seconds: Vector2) -> void:
		_darks += 1
		over.remove_at(over.find(prey))
		_believed = prey if randf() < _eyes else over[randi() % over.size()])
	_duel.darkness_changed.connect(func(_on: bool, guess: int) -> void: _guesses += Vector2i(int(guess == 1), int(guess == 0)))
	_duel.interventions_offered.connect(func(fighter: int, rows: Array[DuelInterventions.Row]) -> void:
		_helper = fighter
		_rows = rows)
	_duel.interveners_changed.connect(func(can: PackedByteArray, _done: PackedByteArray, _current: int) -> void: _can_help = can)
	_duel.special_warned.connect(func(_attack: BossAttackData, active: bool) -> void: _specials += int(not active and _duel.is_special()))
	_duel.tamer_stood.connect(func() -> void: _stands += 1)
	_duel.boss_attack_started.connect(func(_attack: BossAttackData, _index: int) -> void:
		_life_before = []
		for k: int in _count:
			_life_before.append(_duel.fighter_life(k) / _duel.fighter_max_life(k)))
	_duel.fighter_knocked_out.connect(func(fighter: int) -> void:
		_knocked_out += 1
		_was_alone = _was_alone or range(_count).filter(func(k: int) -> bool: return not _duel.is_fighter_down(k)).size() == 1
		_felled_at_once += int(fighter < _life_before.size() and _life_before[fighter] >= 0.9))
	_duel.choice_boosts_offered.connect(func(texts: PackedStringArray) -> void: _boosts = texts.duplicate())
	_duel.action_confirmed.connect(func(who: int, choice: int, _e: TypeData, _h: bool) -> void:
		_actions += 1
		var data: DuelMoveData = _duel._version(_duel._setup.fighters[who], choice)
		if data != null and data.closes_with_companion():
			_closings += 1
			_opened_closings += int(_duel._moves.is_opened(who, data))
			_opened_now += int(_duel._moves.is_opened(who, data))
			_doubled += int(_duel._moves.is_opened(who, data) and _duel._class.extra_preparations(who) > 0)
		# Quanto di questo colpo viene dalla classe.
		_factor = (1.0 + _duel._class.return_bonus(who)) * _duel._class.downed_multiplier()
		if data != null and data.closes_with_companion() and _duel._moves.is_opened(who, data):
			_factor *= _closing_factor(who) / (1.0 + CONFIG.closing_bonus)
		_returns += int(_duel._class.return_bonus(who) > 0.0)
		_downed_hits += int(_duel._down)
		_bases += 1 if choice == 0 else 0
		if choice < _boosts.size() and not _boosts[choice].is_empty():
			_paid += 1)
	_duel.action_resolved.connect(func(who: int, choice: int, _e: TypeData, damage: int, _m: int) -> void:
		_class_damage += damage * (1.0 - 1.0 / _factor)
		var moves: Array[TechniqueData] = _duel._setup.fighters[who].moves
		if choice > 0 and choice <= moves.size():
			var title: String = moves[choice - 1].display_name
			_best_of[title] = maxi(_best_of.get(title, 0) as int, damage))
	_opened_now = 0
	_saved_round = -1
	_was_alone = false
	_duel.passive_worked.connect(func(_who: int, passive: PassiveData, _text: String) -> void:
		if passive != null:
			_worked[passive.display_name] = (_worked.get(passive.display_name, 0) as int) + 1)
	if OS.get_cmdline_user_args().has("--no-interlocks"):
		_duel.config.interlocks = null
	if OS.get_cmdline_user_args().has("--no-reactions"):
		_duel.config.reactions = null
	if OS.get_cmdline_user_args().has("--no-defences"):
		_duel.config.help_reacts = false
		_duel.config.help_openings = [] as Array[DuelOpeningData]
	_duel.reaction_triggered.connect(func(_reaction: ReactionData, _damage: int, _effect: int) -> void:
		_bursts += 1
		_help_bursts += int(_duel._help.in_boss_turn()))
	_duel.reaction_worked.connect(func(data: DuelReactionData, _text: String, again: bool) -> void:
		if not again:
			_reacted[data.reaction.display_name] = _reacted.get(data.reaction.display_name, 0) + 1)
	_duel.interlock_worked.connect(func(lock: InterlockData) -> void: _locked[lock.display_name] = _locked.get(lock.display_name, 0) + 1)
	_duel.start(_squad())
	var guard: int = 0
	while not _duel.is_over() and _duel._round <= MAX_ROUNDS:
		guard += 1
		if guard > 200000:
			push_error("Duello fermo: stato %d, giro %d, voci %s" % [_duel._state, _duel._round, _names])
			break
		match _duel._state:
			DuelSystem._State.CHOOSING:
				_choose()
			DuelSystem._State.ORDERING:
				# Hit and Run chiede chi entra: chi ha più vita.
				if _duel._swap_choice >= 0:
					_duel.on_action_chosen(_healthiest())
				else:
					_order()
			DuelSystem._State.INTERVENING:
				_intervene(way)
			DuelSystem._State.COVERING:
				for k: int in _duel._cover_rows.size():
					if _duel._cover_rows[k].cover == _believed or (way != 2 and k == 0):
						_duel.on_action_chosen(k)
						break
			DuelSystem._State.TARGETING:
				_duel.on_support_target_chosen(_target())
			_:
				_tick()
	_never_opened += int(_opened_now == 0)
	_left_alone += int(_was_alone)
	_alone_won += int(_was_alone and _duel._boss_hp <= 0)
	_all_damage += _duel._boss_max_hp - maxf(_duel._boss_hp, 0.0)
	return _duel._boss_hp <= 0


func _tick() -> void:
	_duel.advance(STEP)


# Nel turno del boss: 0 = incassa sempre, 1 = a caso, 2 = guarda cosa promettono
# le carte di tutti e prende la migliore.
func _intervene(way: int) -> void:
	if way == 0:
		_duel.on_action_chosen(0)
		return
	var picks: Array[Vector2i] = []
	var scores: PackedFloat32Array = []
	var first: int = _helper
	for k: int in _can_help.count(1):
		for choice: int in range(1, _rows.size()):
			if _rows[choice].usable:
				_helps_offered[_rows[choice].title] = _helps_offered.get(_rows[choice].title, 0) + 1
				picks.append(Vector2i(_helper, choice))
				scores.append(_worth(_rows[choice].outcome) + _worth_open(_rows[choice].opening))
		_duel.on_fighter_selected(1)
	var pick: Vector2i = Vector2i(first, 0)
	if way == 1 and not picks.is_empty():
		pick = picks.pick_random()
	elif way == 2:
		# Incassare lascia libero un mostro: conviene se restano attacchi e il
		# guadagno è poco.
		var best: float = _worth(_rows[0].outcome) + (8.0 if _duel._attacks_left > 0 and _can_help.count(1) == 1 else 0.0)
		for k: int in picks.size():
			if scores[k] > best:
				best = scores[k]
				pick = picks[k]
	for k: int in _count:
		if _helper != pick.x:
			_duel.on_fighter_selected(1)
	if pick.y > 0:
		_help_opened += int(_rows[pick.y].opening != null)
		var style: String = DuelIntervention.STYLE_NAMES[_rows[pick.y].style]
		_styles_picked[style] = _styles_picked.get(style, 0) + 1
		_helps_picked[_rows[pick.y].title] = _helps_picked.get(_rows[pick.y].title, 0) + 1
	_duel.on_action_chosen(pick.y)


# Lasciare il boss aperto conviene se un compagno ha una chiusura che lo vuole così.
func _worth_open(opening: DuelOpeningData) -> float:
	if opening == null or _duel._moves.guarded.has(opening):
		return 0.0
	for i: int in _count:
		if i != _helper and not _duel.is_fighter_down(i):
			for move: TechniqueData in _duel._setup.fighters[i].moves:
				if move.duel != null and move.duel.role == DuelMoveData.Role.CLOSE and move.duel.opening == opening:
					return 12.0
	return 0.0


# Quanto è buono un esito: vita persa in parte della massima, KO, danno.
func _worth(outcome: DuelInterventions.Outcome) -> float:
	outcome = outcome.cases.get(_believed, outcome)
	var worth: float = outcome.boss_damage * 0.25 + (25.0 if outcome.topples else 0.0)
	for target: int in _count + 1:
		var full: float = 100.0 if target == 0 else _duel.fighter_max_life(target - 1)
		var gain: int = (outcome.heals.get(target, 0) as int) - (outcome.losses.get(target, 0) as int)
		worth += (100.0 * gain + 50.0 * (outcome.shields.get(target, 0) as int)) / full
	for target: int in outcome.falls:
		# Chi si rialza a fine turno (Innesto) perde poco.
		worth -= 300.0 if target == 0 else 40.0 if target == outcome.regrows else 80.0
	return worth - (60.0 if outcome.rescuer >= 0 else 0.0)


# Linee a caso, allo stadio 3, con le loro mosse (quelle che nel gioco
# possono avere), Focus e carica di fine partita.
func _squad() -> DuelSetup:
	var out: DuelSetup = _any_squad()
	if _no_stats:
		var plain: Array[DuelFighter] = []
		for fighter: DuelFighter in out.fighters:
			var copy: DuelFighter = fighter.duplicate() as DuelFighter
			copy.values = PackedFloat32Array()
			plain.append(copy)
		out = out.duplicate() as DuelSetup
		out.fighters = plain
	return out


func _any_squad() -> DuelSetup:
	if _saved != null:
		var real: DuelSetup = _saved.duplicate() as DuelSetup
		real.boss = null
		real.boss_life_multiplier *= _life
		real.boss_damage_multiplier *= _boss_damage
		return real
	var setup: DuelSetup = DuelSetup.new()
	setup.boss_starts_down = _floored
	setup.boss_notches = _notches
	for vein: String in _veins:
		match vein.get_slice(":", 0):
			"shell":
				setup.boss_bare_to = load("res://data/types/%s.tres" % vein.get_slice(":", 1))
			"rage":
				setup.boss_stays_calm = true
			"sleep":
				setup.boss_sleeps = true
			"eyes":
				setup.special_ease = 1.35
			"heart":
				setup.boss_life_multiplier = 0.85
	setup.relics = _relics
	setup.relic_freed = _relics.size()
	setup.relic_pack = 6
	var pool: Array = Array(LINES)
	pool.shuffle()
	if _passive != null:
		pool.erase(_passive_line)
		pool.push_front(_passive_line)
	if not _team.is_empty():
		pool = Array(_team).map(func(row: String) -> String: return row.get_slice(":", 0))
	var fighters: Array[DuelFighter] = []
	for k: int in _count:
		var fighter: DuelFighter = _random_fighter(pool[k])
		if not _team.is_empty() and _team[k].contains(":"):
			fighter.moves = _named_moves(fighter.monster, _team[k].get_slice(":", 1))
		fighters.append(fighter)
	setup.fighters = fighters
	var bench: Array[DuelFighter] = []
	for k: int in range(_count, mini(_count + _bench, pool.size())):
		bench.append(_random_fighter(pool[k]))
	setup.reserve = bench
	setup.level = _level
	setup.tamer_hp = 100
	setup.tamer_max_hp = 100
	setup.focus = 60.0
	setup.all_out_charge = 40.0
	setup.tamer_class = _class()
	setup.boss_damage_multiplier = _boss_damage
	return setup.grown(CONFIG.wide_stats)


func _random_fighter(line: String) -> DuelFighter:
	var fighter: DuelFighter = DuelFighter.new()
	fighter.monster = load("res://data/monsters/%s.tres" % line)
	fighter.stage = _stage
	fighter.power_multiplier = _power * _class().monster_damage_multiplier
	fighter.line_share = randf_range(0.0, 0.6)
	fighter.moves = _moves_of(fighter.monster)
	fighter.passive = _passive_of(fighter.monster, line)
	for eaten: FruitRecipe.Eaten in FruitTally.of(_meals, fighter.monster):
		fighter.fruits.append(eaten.fruit)
		if eaten.ripe:
			fighter.ripe.append(eaten.fruit)
	return fighter


func _passive_of(monster: MonsterData, line: String) -> PassiveData:
	if _passives == "none":
		return null
	if _passive != null:
		return _passive if line == _passive_line else null
	match _passives:
		"mix":
			return monster.passives[randi() % monster.passives.size()]
		"any":
			return monster.all_passives().pick_random()
	return monster.all_passives()[int(_passives)]


# Le mosse chieste con --team, cercate in tutte le cartelle.
func _named_moves(monster: MonsterData, names: String) -> Array[TechniqueData]:
	var out: Array[TechniqueData] = []
	for title: String in names.split("+"):
		var found: TechniqueData = null
		for folder: String in DirAccess.get_directories_at("res://data/moves"):
			var path: String = "res://data/moves/%s/%s.tres" % [folder, title]
			if ResourceLoader.exists(path):
				found = load(path)
		if found == null:
			push_error("Mossa che non c'è: %s" % title)
			continue
		var held: TechniqueData = found.duplicate() as TechniqueData
		held.origin = found
		held.type = found.element_in(monster, _stage - 1)
		held.effect = found.effect_from(monster.zone)
		out.append(held)
	return out


func _moves_of(monster: MonsterData) -> Array[TechniqueData]:
	var pool: Array[TechniqueData] = []
	for entries: Variant in [monster.start_moves, monster.level_moves, monster.goal_moves]:
		for entry: MoveEntry in entries:
			if entry.move != null and not pool.has(entry.move):
				pool.append(entry.move)
	pool.shuffle()
	# Prima le firme, che nel gioco ci sono sempre e non si tolgono.
	var signatures: Array[TechniqueData] = monster.signature_moves_at(_stage - 1)
	pool = pool.filter(func(move: TechniqueData) -> bool: return not signatures.has(move))
	signatures.append_array(pool)
	pool = signatures
	var out: Array[TechniqueData] = []
	for move: TechniqueData in pool:
		if out.size() >= _moves_each:
			break
		var held: TechniqueData = move.duplicate() as TechniqueData
		held.origin = move
		held.type = move.element_in(monster, _stage - 1)
		held.effect = move.effect_from(monster.zone)
		out.append(held)
	return out


# Dà l'ordine del giro, se ce n'è uno che serve (kinds, dal più importante).
# Torna vero se l'ha dato.
func _give(kinds: Array[DuelOrderData.Kind]) -> bool:
	if not _duel._orders.can_order():
		return false
	var rows: Array[DuelOrders.Row] = _duel._orders.rows()
	# Un ordine solo (Soccorri e All-Out sempre).
	if not _only_order.is_empty():
		var barred: DuelOrderData.Kind = _class_kind() if _only_order == "focus" else DuelOrderData.Kind.FOCUS
		kinds = kinds.filter(func(kind: DuelOrderData.Kind) -> bool: return kind != barred)
	for kind: DuelOrderData.Kind in kinds:
		for k: int in rows.size():
			# Passare un elemento a cui il boss resiste non serve.
			if kind == DuelOrderData.Kind.SAME_ELEMENT and _duel._matchup(_duel._orders.last_element) < 0:
				continue
			if rows[k].usable and rows[k].order != null and rows[k].order.kind == kind:
				_duel.on_fighter_picked(_count)
				_duel.on_action_chosen(k)
				_orders_of[rows[k].title] = (_orders_of.get(rows[k].title, 0) as int) + 1
				return true
	return false


# --- Il cambio con la riserva ---

# Al posto di slot entra chi ha più vita, meglio se colpisce la debolezza. Vero se si è fatto.
func _swap(slot: int) -> bool:
	if not CONFIG.swaps or not _duel._orders.can_order():
		return false
	var best: int = -1
	var best_worth: float = _life_share(slot) if not _duel.is_fighter_down(slot) else 0.0
	for k: int in _duel._bench.ready():
		var seat: DuelBench.Seat = _duel._bench.seats[k]
		var worth: float = seat.life / seat.max_life + (0.2 if _duel._orders.hits_weakness(seat.fighter) else 0.0)
		if worth > best_worth:
			best_worth = worth
			best = k
	if best < 0:
		return false
	var rows: Array[DuelOrders.Row] = _duel._orders.rows()
	for k: int in rows.size():
		if rows[k].order != null and rows[k].order.kind == DuelOrderData.Kind.SWAP and rows[k].usable:
			_duel.on_fighter_picked(_count)
			_duel.on_action_chosen(k)
			if _duel._state == DuelSystem._State.ORDERING:
				_duel.on_action_chosen(best)
			_swaps += 1
			_swaps_down += int(_duel.is_fighter_down(slot))
			_duel.on_support_target_chosen(slot + 1)
			_orders_of[rows[k].title] = (_orders_of.get(rows[k].title, 0) as int) + 1
			return true
	return false


# Chi ha più vita fra chi può entrare dalla riserva.
func _healthiest() -> int:
	var ready: Array = Array(_duel._bench.ready())
	ready.sort_custom(func(a: int, b: int) -> bool: return _duel._bench.seats[a].life / _duel._bench.seats[a].max_life > _duel._bench.seats[b].life / _duel._bench.seats[b].max_life)
	return ready[0]


func _swap_fallen() -> bool:
	for i: int in _count:
		if _duel.is_fighter_down(i):
			return _swap(i)
	return false


func _weakest() -> int:
	var worst: int = 0
	for i: int in _count:
		if _life_share(i) < _life_share(worst):
			worst = i
	return worst


func _life_share(i: int) -> float:
	return _duel.fighter_life(i) / _duel.fighter_max_life(i)


# Vero se c'è un'azione che nessun mostro userebbe (o se non si contano).
func _spare() -> bool:
	if not CONFIG.counts_actions():
		return true
	var ready: int = 0
	for i: int in _count:
		ready += int(_duel._acted[i] == 0 and not _duel.is_fighter_down(i) and not _duel._passives.is_stuck(i))
	return _duel._actions_left > ready - _resting()


# I mostri hanno finito: un ordine se serve, altrimenti si passa.
func _order() -> void:
	if _duel.is_all_out_full() and CONFIG.counts_actions():
		_duel.on_all_out_chosen()
		return
	if _swap_fallen() or _give([DuelOrderData.Kind.ALL_OUT, DuelOrderData.Kind.RESCUE]):
		return
	# Un'azione avanza: chi entra adesso difende a forza piena.
	if _duel._focus >= 40.0 and _swap(_weakest()):
		return
	if not _give([DuelOrderData.Kind.FOCUS]) and not _swap(_weakest()):
		_duel.on_action_chosen(_duel._orders.rows().size() - 1)


# Come una persona attenta ma non perfetta: prima guarda se qualcuno chiude;
# poi spende il Focus, preparando chi può preparare.
# L'ordine di classe lo dà quando sa di usarlo; se non serve, si concentra.
func _choose() -> void:
	if _duel.is_all_out_full() and (CONFIG.counts_actions() or not _duel._orders.given):
		_duel.on_all_out_chosen()
		return
	if _swap_fallen() or _give([DuelOrderData.Kind.RESCUE]):
		return
	if _spare() and _life_share(_weakest()) < 0.35 and _swap(_weakest()):
		return
	if _rests_now():
		_pass()
		return
	var pick: Vector3i = _planned_pick()
	if pick.x < 0:
		pick = _best_pick(_duel._focus)
	# "Stesso elemento" paga la mossa: serve anche quando il Focus non basta.
	var spare: bool = _spare()
	if spare and _class_kind() == DuelOrderData.Kind.SAME_ELEMENT and _give([_class_kind()]):
		return
	if spare and _class_pays(pick) and _give([_class_kind()]):
		return
	if _duel._focus < 25.0 and _give([DuelOrderData.Kind.FOCUS]):
		return
	# Con "Tutti insieme" il colpo più forte si tiene per ultimo, col suo Focus.
	var active: DuelOrderData = _duel._orders.active
	if active != null and active.kind == DuelOrderData.Kind.LAST_BOOST and _duel._acted.count(0) > 1:
		var other: Vector3i = _best_pick(_duel._focus - pick.z, pick.x)
		if other.x >= 0:
			pick = other
	_duel.on_fighter_picked(pick.x)
	var title: String = _names[pick.y]
	_uses_of[title] = (_uses_of.get(title, 0) as int) + 1
	_duel.on_action_chosen(pick.y)


# Con --rest=N: hanno agito tutti quelli in piedi meno N (almeno uno agisce).
func _rests_now() -> bool:
	if _resting() <= 0:
		return false
	var standing: int = range(_count).filter(func(k: int) -> bool: return not _duel.is_fighter_down(k)).size()
	return _duel._acted.count(1) >= maxi(standing - _resting(), 1)


# Quanti mostri tiene fermi in questo giro.
func _resting() -> int:
	return _rest if _duel._round % _rest_every == 0 else 0


# Un ordine se serve, se no il turno passa al boss.
func _pass() -> void:
	if not _give([DuelOrderData.Kind.FOCUS]):
		_duel._end_player_turn()


# Vero se l'ordine di classe, dato adesso, lo userebbe la mossa che sta per fare.
func _class_pays(pick: Vector3i) -> bool:
	if pick.y == 0:
		return false
	match _class_kind():
		DuelOrderData.Kind.WEAK_NOTCHES:
			return _best_matchup > 0
		DuelOrderData.Kind.LAST_BOOST:
			return _duel._acted.count(1) == 0
	return true


# La prima mossa del piano di questo giro che un mostro può ancora fare; x = -1: nessuna.
func _planned_pick() -> Vector3i:
	if _plan.is_empty():
		return Vector3i(-1, 0, 0)
	for wanted: String in _plan[(maxi(_duel._round, 1) - 1) % _plan.size()].split(",", false):
		for k: int in _count:
			var moves: Array[TechniqueData] = _duel._setup.fighters[_fighter].moves
			for choice: int in range(1, mini(moves.size() + 1, _usable.size())):
				if _usable[choice] == 1 and _costs[choice] <= _duel._focus and moves[choice - 1].source_file().resource_path.get_file().get_basename() == wanted:
					_best_matchup = _matchups[choice]
					return Vector3i(_fighter, choice, roundi(_costs[choice]))
			_next_monster()
	return Vector3i(-1, 0, 0)


# La scelta migliore di tutti spendendo al massimo budget: (mostro, voce, costo).
# but = un mostro da saltare. x = -1: nessuna.
func _best_pick(budget: float, but: int = -1) -> Vector3i:
	var out: Vector3i = Vector3i(-1, 0, 0)
	var best: float = -INF
	if _saves_up():
		budget = 0.0
	for k: int in _count:
		for choice: int in _usable.size():
			if _usable[choice] == 0 or _fighter == but or _costs[choice] > maxf(budget, 0.0):
				continue
			var score: float = _damages[choice] + randf_range(0.0, 12.0)
			if choice > 0 and choice < _roles.size():
				if _closes[choice] == 1:
					score += -500.0 if _waits_for_more(choice, budget) else 60.0
				elif _roles[choice] == DuelMoveData.Role.PREPARE:
					score += _worth_of_preparing(choice, budget)
				elif _roles[choice] == DuelMoveData.Role.CLOSE:
					# Prima si guarda se un compagno può ancora aprirla.
					score -= 45.0 if _can_be_opened(choice) else 15.0
				score -= _worth_of_life(_fighter, choice)
				# L'enigma della Sfinge: la carta giusta lo dice.
				if not _duel._rule.boost_text(_elements[choice]).is_empty():
					score += 40.0
			# Chi rientra non spreca il premio con una mossa debole.
			var back: float = _duel._class.return_bonus(_fighter)
			if back > 0.0:
				score -= back / (1.0 + back) * (Array(_damages).max() - _damages[choice])
			if score > best:
				best = score
				out = Vector3i(_fighter, choice, roundi(_costs[choice]))
				_best_matchup = _matchups[choice]
		_next_monster()
	return out


# Quanto pesa la vita che la mossa si fa pagare (planaria): di più quando ne resta poca.
func _worth_of_life(fighter: int, choice: int) -> float:
	var price: float = _duel._troupe.price_of(fighter, _duel._version(_duel._setup.fighters[fighter], choice))
	if price <= 0.0:
		return 0.0
	return 250.0 * price / _duel.fighter_max_life(fighter) + (120.0 if _life_share(fighter) < 0.5 else 0.0)


# Con --road=2: vero se in questo round si va di attacchi base, perché il Focus
# non basta ancora per due preparazioni e la loro chiusura.
func _saves_up() -> bool:
	if _road != 2 or _duel._class.partner_step() <= 0.0:
		return false
	if _saved_round != _duel._round:
		_saved_round = _duel._round
		var price: float = _plan_price()
		_saving = price < INF and _duel._focus < price
	return _saving


# Quanto costano le due preparazioni e la chiusura meno care, di tre mostri diversi.
func _plan_price() -> float:
	var best: float = INF
	for i: int in _count:
		for k: int in range(1, _duel._setup.fighters[i].moves.size() + 1):
			var closing: DuelMoveData = _duel._version(_duel._setup.fighters[i], k)
			if closing == null or not closing.closes_with_companion() or not _duel._can_act(i) or _duel.is_resting(i, k):
				continue
			var right: float = INF
			var pairs: Array[Vector2] = []
			for j: int in _count:
				if j == i or not _duel._can_act(j):
					continue
				var good: float = INF
				var any: float = INF
				for n: int in range(1, _duel._setup.fighters[j].moves.size() + 1):
					var data: DuelMoveData = _duel._version(_duel._setup.fighters[j], n)
					if data != null and data.role == DuelMoveData.Role.PREPARE and not _duel.is_resting(j, n):
						var cost: float = _duel._choice_cost(_duel._setup.fighters[j], n)
						any = minf(any, cost)
						if data.opening == closing.opening:
							good = minf(good, cost)
				pairs.append(Vector2(good, any))
			for a: int in pairs.size():
				for b: int in pairs.size():
					if a != b:
						right = minf(right, pairs[a].x + pairs[b].y)
			best = minf(best, right + _duel._choice_cost(_duel._setup.fighters[i], k))
	return best


# Chi prepara vale di più se apre la chiusura di un compagno che la può pagare.
func _worth_of_preparing(choice: int, budget: float) -> float:
	if not CONFIG.preparations:
		return 35.0
	var move: DuelMoveData = _duel._version(_duel._setup.fighters[_fighter], choice)
	var payable: Callable = func(price: float) -> bool: return price <= budget - _costs[choice]
	if _duel._moves.opens(_fighter, move).values().any(payable):
		return _combo_worth
	# Una seconda preparazione, per lo Stratega: vale quello che aggiunge alla chiusura.
	if _road != 1 and _duel._class.partner_step() > 0.0 and _duel._moves.opens(_fighter, move, true).values().any(payable):
		return _combo_worth if _road == 2 else 20.0 + _duel._class.partner_step() * _open_worth(_fighter)
	return 20.0


# Il danno, senza il premio, della chiusura aperta più forte di un compagno.
func _open_worth(but: int) -> float:
	var best: float = 0.0
	for i: int in _count:
		if i == but or not _duel._can_act(i):
			continue
		for k: int in range(1, _duel._setup.fighters[i].moves.size() + 1):
			var data: DuelMoveData = _duel._version(_duel._setup.fighters[i], k)
			if data != null and data.closes_with_companion() and _duel._moves.is_opened(i, data) and not _duel.is_resting(i, k):
				best = maxf(best, _duel._moves.forecast(i, k, data).damage / _closing_factor(i))
	return best


func _closing_factor(fighter: int) -> float:
	return 1.0 + CONFIG.closing_bonus + _duel._class.partner_step() * _duel._class.extra_preparations(fighter)


# Vero se lo Stratega tiene questa chiusura, già aperta, per dopo un'altra
# preparazione: c'è chi la può fare, il Focus basta per tutte e due, e rende più
# di quello che farebbe l'altro.
func _waits_for_more(choice: int, budget: float) -> bool:
	if _road == 1 or _duel._class.partner_step() <= 0.0 or not _duel.has_actions(2):
		return false
	var gain: float = _duel._class.partner_step() * _damages[choice] / _closing_factor(_fighter)
	for i: int in _count:
		if i == _fighter or not _duel._can_act(i):
			continue
		var prepares: float = -INF
		var other: float = 0.0
		for k: int in range(1, _duel._setup.fighters[i].moves.size() + 1):
			var data: DuelMoveData = _duel._version(_duel._setup.fighters[i], k)
			if data == null or _duel.is_resting(i, k) or _duel._choice_cost(_duel._setup.fighters[i], k) > budget - _costs[choice]:
				continue
			var damage: float = _duel._moves.forecast(i, k, data).damage
			if data.role == DuelMoveData.Role.PREPARE:
				prepares = maxf(prepares, damage)
			other = maxf(other, damage)
		if prepares > -INF and (_road == 2 or prepares + gain > other):
			return true
	return false


# Vero se un compagno che deve ancora agire potrebbe aprire questa chiusura.
func _can_be_opened(choice: int) -> bool:
	if not CONFIG.preparations or not _duel.has_actions(2):
		return false
	var wanted: DuelMoveData = _duel._version(_duel._setup.fighters[_fighter], choice)
	for i: int in _count:
		if i == _fighter or not _duel._can_act(i):
			continue
		for k: int in range(1, _duel._setup.fighters[i].moves.size() + 1):
			var data: DuelMoveData = _duel._version(_duel._setup.fighters[i], k)
			if data != null and data.role == DuelMoveData.Role.PREPARE and data.opening == wanted.opening and not _duel.is_resting(i, k):
				return true
	return false


# Il prossimo mostro che deve agire, saltando il domatore.
func _next_monster() -> void:
	_duel.on_fighter_selected(1)
	if _duel._state == DuelSystem._State.ORDERING:
		_duel.on_fighter_selected(1)


func _class_kind() -> DuelOrderData.Kind:
	return _class().duel_order.kind


func _class() -> ClassData:
	return _saved.tamer_class if _saved != null else CLASSES[clampi(_count, 2, 4) - 2]


func _target() -> int:
	for i: int in range(1, _targets.size() - 1):
		if _targets[i] == 1 and _duel.is_fighter_down(i - 1):
			return i
	return maxi(_targets.find(1), 0)
