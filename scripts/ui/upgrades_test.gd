extends CanvasLayer
## Scena di prova dei potenziamenti di numeri delle mosse (passo M9 del piano
## delle mosse; scenes/tests/test_upgrades.tscn). Squadra: talpa (Ciottolo:
## Fault Line, Boulder Toss, Tremor), medusa (Gocciolo), lemure (Scintilla).
## Niente al caso: nessun nemico (salvo quelli messi a mano), nessuna
## esperienza, le carte le manda la prova (o la progressione, quando lo dice).
## Scrive ogni controllo nel pannello Output ("[ok]" oppure "[NO]").
##
## 1. I dati: cinque tipi (danno, area, gittata, ricarica, durata) in
##    data/config/move_upgrades.tres, al massimo 3 tipi per mossa e 3 volte
##    per tipo; quali tipi ha ogni mossa (solo i numeri che ha; la durata non
##    per le raffiche che si spartiscono la durata); ogni mossa ha almeno la ricarica.
## 2. Danno 3 volte su Boulder Toss: +20%, +40%, +60% del file (si somma, non
##    si moltiplica), niente altro cambia (né le altre mosse né gli altri
##    numeri); la quarta volta la Squadra la rifiuta e la progressione non la
##    propone più.
## 3. Tre tipi: con danno, area e ricarica la gittata non entra più; area e
##    ricarica fino a 3 volte (raggio +60%, ricarica -36%).
## 4. Statistiche una volta sola: una carta Potenza dopo i potenziamenti, e
##    un potenziamento dopo la Potenza: in campo sempre file x potenziamento x
##    statistica.
## 5. In gioco: Boulder Toss lanciato prima e dopo, il colpo del combattimento
##    grande quanto la mossa e col danno cresciuto come lei.
## 6. Durata (Bubble Guard, Transfix) e firme (Fault Line) prendono i numeri.
## 7. Le offerte della progressione (solo carte di potenziamento): mai un
##    tipo che la mossa non ha o non può più prendere, la volta giusta, tutte
##    quelle possibili escono, un mostro con tutto preso non le riceve; una
##    carta vera scelta dalla schermata.
## 8. Pallini: HUD e lista del Focus (righe e riga in fondo) dicono quelli presi.
## 9. Persi se la mossa è sostituita (nello stesso posto, mossa nuova senza
##    potenziamenti; quella vecchia che torna riparte dal file), gli altri restano.
## Alla fine: "Potenziamenti: tutto come previsto (N controlli)." Con
## -- --quit-at-end si chiude da sola. Pose (niente controlli dopo, la scena
## resta ferma lì): --pose=1 la lista del Focus e l'HUD coi pallini; --pose=2
## le carte di potenziamento del level-up.

## Le carte mandate direttamente alla squadra (come farebbe la progressione).
signal card_applied(card: CardData)

const TALPA: int = 0
const MEDUSA: int = 1
const LEMURE: int = 2
const FAULT_LINE: TechniqueData = preload("res://data/moves/signatures/fault_line.tres")
const BOULDER: TechniqueData = preload("res://data/moves/earth/boulder_toss.tres")
const TREMOR: TechniqueData = preload("res://data/moves/earth/tremor.tres")
const SINKHOLE: TechniqueData = preload("res://data/moves/earth/sinkhole.tres")
const FLURRY: TechniqueData = preload("res://data/moves/body/flurry.tres")
const BUBBLE_GUARD: TechniqueData = preload("res://data/moves/water/bubble_guard.tres")
const RIPPLE: TechniqueData = preload("res://data/moves/water/ripple.tres")
const SKYBOLT: TechniqueData = preload("res://data/moves/lightning/skybolt.tres")
const QUICK_CHARGE: TechniqueData = preload("res://data/moves/lightning/quick_charge.tres")
## Quali tipi ci si aspetta per alcune mosse (scritti a mano dalle schede).
const EXPECTED_KINDS: Dictionary = {
	"res://data/moves/fire/flare.tres": ["damage", "area", "range", "cooldown"],
	"res://data/moves/air/second_wind.tres": ["cooldown", "duration"],
	"res://data/moves/signatures/third_eye.tres": ["area", "range", "cooldown", "duration"],
	"res://data/moves/lightning/thunderhead.tres": ["damage", "area", "cooldown"],
	"res://data/moves/body/flurry.tres": ["damage", "area", "range", "cooldown"],
	"res://data/moves/water/bubble_guard.tres": ["cooldown", "duration"],
	"res://data/moves/signatures/transfix.tres": ["area", "range", "cooldown", "duration"],
	"res://data/moves/lightning/forked_lightning.tres": ["damage", "area", "range", "cooldown"],
	"res://data/moves/earth/tremor.tres": ["damage", "area", "cooldown"],
	"res://data/moves/earth/boulder_toss.tres": ["damage", "area", "range", "cooldown"],
	"res://data/moves/lightning/quick_charge.tres": ["cooldown", "duration"],
	"res://data/moves/air/needlestorm.tres": ["damage", "area", "range", "cooldown"],
	"res://data/moves/earth/sinkhole.tres": ["damage", "area", "range", "cooldown", "duration"],
	"res://data/moves/signatures/maelstrom.tres": ["area", "range", "cooldown", "duration"],
}
## I numeri confrontati prima e dopo una carta.
const NUMBERS: PackedStringArray = ["damage", "damage_per_second", "cooldown", "attack_range", "radius", "width", "angle_degrees", "hit_radius", "chain_range", "duration", "stun_seconds", "terror_seconds", "burst_radius"]
## Offerte simulate nella parte 7.
const SIMULATED_OFFERS: int = 1500
const NUMBER_TOLERANCE: float = 0.0005
const WAIT_LIMIT: float = 10.0
const TAMER_HP: int = 100000
## Dove cade Boulder Toss rispetto alla talpa (dentro la gittata).
const BOULDER_AIM: Vector2 = Vector2(3.0, 0.0)

@export var squad_members: Array[MonsterData] = []
@export var squad: Squad
@export var combat: CombatSystem
@export var tamer: Tamer
@export var hud: Hud
@export var wheel: TechniqueWheel
@export var progression: ProgressionSystem
## La carta statistica da cui fare le copie della parte 4.
@export var stat_card: CardData

var _quit_at_end: bool = false
var _pose: int = 0
var _checks: int = 0
var _failures: PackedStringArray = PackedStringArray()
var _time: float = 0.0
var _label: Label

var _techniques: Array[TechniqueData] = []
var _owner_slots: PackedInt32Array = PackedInt32Array()
var _upgrades: Array = []  # dall'ultimo technique_upgrades_changed
var _upgrade_signals: int = 0
var _launches: Dictionary = {}  # slot -> frame
var _areas: Array = []  # [frame, forma, punto, grandezza, colpo]
var _offers: Array = []  # le carte dell'ultimo cards_offered


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--quit-at-end":
			_quit_at_end = true
		elif arg.begins_with("--pose="):
			_pose = arg.trim_prefix("--pose=").to_int()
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
	squad.technique_upgrades_changed.connect(func(upgrades: Array) -> void:
		_upgrades = upgrades
		_upgrade_signals += 1)
	squad.technique_launched.connect(func(slot: int, _technique: TechniqueData, _origin: Vector2, _a: Vector2, _b: Vector2) -> void:
		_launches[slot] = Engine.get_process_frames())
	combat.area_damage_requested.connect(func(shape: TechniqueData.Shape, a: Vector2, _b: Vector2, size: float, attack: AttackInfo) -> void:
		_areas.append([Engine.get_process_frames(), shape, a, size, attack]))
	progression.cards_offered.connect(func(_level: int, cards: Array[CardData], _targets: PackedStringArray, _rerolls: int) -> void:
		_offers = cards.duplicate())
	tamer.data.max_hp = TAMER_HP
	tamer.on_heal_requested(1.0)
	# Solo carte di potenziamento, e nessuna esperienza dai nemici.
	var config: ProgressionConfig = progression.config.duplicate() as ProgressionConfig
	config.xp_per_enemy = 0.0
	config.monster_share = 1.0
	config.reaction_share = 0.0
	config.tamer_share = 0.0
	config.monster_new_move_share = 0.0
	config.monster_upgrade_share = 1.0
	config.monster_stat_share = 0.0
	config.monster_level_share = 0.0
	config.monster_xp_share = 0.0
	progression.config = config
	squad.set_start_moves(TALPA, [BOULDER, TREMOR] as Array[TechniqueData])
	squad.set_start_moves(MEDUSA, [BUBBLE_GUARD, RIPPLE] as Array[TechniqueData])
	squad.set_start_moves(LEMURE, [SKYBOLT, QUICK_CHARGE] as Array[TechniqueData])
	squad.on_squad_chosen(squad_members)
	_run.call_deferred()


func _process(delta: float) -> void:
	_time += delta
	if tamer.hp > 0 and tamer.hp * 2 < tamer.data.max_hp:
		tamer.on_heal_requested(1.0)


func _run() -> void:
	print("Potenziamenti: prova%s" % ("" if _pose == 0 else " (posa %d)" % _pose))
	await _wait(0.5)
	for m: int in squad_members.size():
		squad.set_passive(m, null)
	await _wait(0.3)
	if _pose == 1:
		_pose_focus_list()
		return
	if _pose == 2:
		_pose_cards()
		return
	_test_data()
	_test_start()
	await _test_damage_three_times()
	_test_three_kinds()
	_test_stats_once()
	await _test_in_play()
	_test_duration_and_signatures()
	_test_offers()
	_test_real_card()
	_test_dots()
	_test_replaced()
	_report()


# --- 1. I dati ---------------------------------------------------------------

func _test_data() -> void:
	var group: String = "dati"
	var rules: MoveUpgradesConfig = _rules()
	var ids: PackedStringArray = PackedStringArray()
	for kind: MoveUpgradeData in rules.kinds:
		ids.append(kind.id)
	_check(group, "cinque tipi: danno, area, gittata, ricarica, durata (%s)" % ", ".join(ids), ids == PackedStringArray(["damage", "area", "range", "cooldown", "duration"]), "")
	var ok: bool = rules.max_kinds_per_move == 3
	for kind: MoveUpgradeData in rules.kinds:
		ok = ok and kind.max_times == 3 and not is_zero_approx(kind.step) and not kind.properties.is_empty() and kind.display_name != "" and kind.card_name != ""
	_check(group, "al massimo 3 tipi per mossa, ogni tipo 3 volte, ognuno coi suoi numeri", ok, "")
	_check(group, "la ricarica si accorcia, gli altri crescono", rules.kind(&"cooldown").step < 0.0 and rules.kind(&"damage").step > 0.0 and rules.kind(&"area").step > 0.0 and rules.kind(&"range").step > 0.0 and rules.kind(&"duration").step > 0.0, "")
	_check(group, "Squadra, progressione, HUD e lista del Focus leggono lo stesso file", progression.squad_config.move_upgrades == rules and hud.move_upgrades == rules and wheel.move_upgrades == rules, "")
	var wrong: PackedStringArray = PackedStringArray()
	for path: String in EXPECTED_KINDS.keys():
		var move: TechniqueData = load(path) as TechniqueData
		var got: PackedStringArray = PackedStringArray()
		for kind: MoveUpgradeData in rules.options_for(move, {}):
			got.append(kind.id)
		var expected: PackedStringArray = PackedStringArray(EXPECTED_KINDS[path])
		if got != expected:
			wrong.append("%s: %s invece di %s" % [move.display_name, ", ".join(got), ", ".join(expected)])
	_check(group, "quali tipi per %d mosse (solo i numeri che hanno; niente durata per le raffiche che la spartiscono)" % EXPECTED_KINDS.size(), wrong.is_empty(), "; ".join(wrong))
	var without_cooldown: PackedStringArray = PackedStringArray()
	var count: int = 0
	for move: TechniqueData in _all_move_files():
		count += 1
		var got: Array[MoveUpgradeData] = rules.options_for(move, {})
		if not got.has(rules.kind(&"cooldown")):
			without_cooldown.append(move.display_name)
	_check(group, "tutte le %d mosse di data/moves si possono potenziare almeno nella ricarica" % count, without_cooldown.is_empty() and count > 40, ", ".join(without_cooldown))


# --- Inizio -------------------------------------------------------------------

func _test_start() -> void:
	var group: String = "inizio"
	var moves: Array[TechniqueData] = squad.moves_of(TALPA)
	_check(group, "Ciottolo ha Fault Line, Boulder Toss e Tremor", moves == ([FAULT_LINE, BOULDER, TREMOR] as Array[TechniqueData]), _names(moves))
	var empty: bool = _upgrade_signals > 0 and _upgrades.size() == _techniques.size()
	for taken: Dictionary in _upgrades:
		empty = empty and taken.is_empty()
	_check(group, "la squadra dice che nessuna mossa ha potenziamenti (%d mosse)" % _upgrades.size(), empty, str(_upgrades))
	var dots: PackedStringArray = PackedStringArray()
	for k: int in _techniques.size():
		dots.append(hud.shown_upgrades(k))
	_check(group, "nell'HUD nessun pallino", "".join(dots) == "", str(dots))
	var options: Array = progression.upgrade_options_of(TALPA)
	var numbers: Array = options.filter(func(o: Array) -> bool: return o[1] is MoveUpgradeData)
	_check(group, "la progressione propone a Ciottolo %d potenziamenti di numeri (4 + 4 + 3)" % numbers.size(), numbers.size() == 11, _options_text(numbers))
	# Le alterazioni (passo M10, prova test_alterations): dal passo M22 Boulder
	# Toss e Tremor hanno tutte e 3 le loro nel gioco; Fault Line (firma) nessuna.
	_check(group, "e %d alterazioni (Boulder Toss 3, Tremor 3, la firma nessuna)" % (options.size() - numbers.size()), options.size() - numbers.size() == 6, _options_text(options))


# --- 2. Danno 3 volte ---------------------------------------------------------

func _test_damage_three_times() -> void:
	var group: String = "danno 3 volte"
	var slot: int = _slot_of(TALPA, BOULDER)
	var file_damage: float = BOULDER.damage
	var power: float = squad._stat_multiplier(TALPA, MonsterData.Stat.POWER)
	var kind: MoveUpgradeData = _rules().kind(&"damage")
	for n: int in range(1, 4):
		var before: Dictionary = _snapshot()
		var signals: int = _upgrade_signals
		_send(BOULDER, &"damage", TALPA)
		var expected: float = file_damage * kind.factor(n) * power
		var live: float = _techniques[slot].damage
		_check(group, "volta %d: danno %.3f (file %.1f, %s, Potenza x%.3f)" % [n, live, file_damage, kind.percent_text(n), power], _near(live, expected), "atteso %.3f" % expected)
		_check(group, "volta %d: cambia solo il danno di Boulder Toss" % n, _changed(before, _snapshot()) == PackedStringArray(["%d/damage" % slot]), ", ".join(_changed(before, _snapshot())))
		_check(group, "volta %d: la squadra lo dice (danno %d)" % [n, n], _upgrade_signals == signals + 1 and _taken(slot) == {&"damage": n}, str(_taken(slot)))
	_check(group, "+60% del file, non +72.8% (la crescita si somma)", _near(_techniques[slot].damage, file_damage * 1.6 * power), "%.3f" % _techniques[slot].damage)
	var options: Array = progression.upgrade_options_of(TALPA).filter(func(o: Array) -> bool: return o[0] == BOULDER)
	_check(group, "la progressione non propone più il danno a Boulder Toss (%s)" % _options_text(options), not options.any(func(o: Array) -> bool: return _option_id(o) == &"damage"), "")
	var before_fourth: Dictionary = _snapshot()
	_send(BOULDER, &"damage", TALPA)
	_check(group, "una quarta carta del danno non cambia niente", _changed(before_fourth, _snapshot()).is_empty() and _taken(slot) == {&"damage": 3}, str(_taken(slot)))
	await _wait(0.1)


# --- 3. Tre tipi ----------------------------------------------------------------

func _test_three_kinds() -> void:
	var group: String = "tre tipi"
	var slot: int = _slot_of(TALPA, BOULDER)
	var area: float = squad._stat_multiplier(TALPA, MonsterData.Stat.AREA)
	var cooldown_stat: float = squad._stat_multiplier(TALPA, MonsterData.Stat.COOLDOWN)
	_send(BOULDER, &"area", TALPA)
	_send(BOULDER, &"cooldown", TALPA)
	_check(group, "Boulder Toss ha danno 3, area 1, ricarica 1", _taken(slot) == {&"damage": 3, &"area": 1, &"cooldown": 1}, str(_taken(slot)))
	var options: Array = progression.upgrade_options_of(TALPA).filter(func(o: Array) -> bool: return o[0] == BOULDER)
	var ids: PackedStringArray = PackedStringArray()
	for option: Array in options:
		ids.append(_option_id(option))
	_check(group, "la progressione propone solo area e ricarica, niente alterazioni (%s)" % ", ".join(ids), ids == PackedStringArray(["area", "cooldown"]), "")
	var before: Dictionary = _snapshot()
	_send(BOULDER, &"range", TALPA)
	_check(group, "un quarto tipo (gittata) non entra: niente cambia", _changed(before, _snapshot()).is_empty() and _taken(slot).size() == 3, str(_taken(slot)))
	_send(BOULDER, &"area", TALPA)
	_send(BOULDER, &"area", TALPA)
	_send(BOULDER, &"cooldown", TALPA)
	_send(BOULDER, &"cooldown", TALPA)
	var live: TechniqueData = _techniques[slot]
	_check(group, "raggio +60%% del file: %.3f" % live.radius, _near(live.radius, BOULDER.radius * 1.6 * area), "atteso %.3f" % (BOULDER.radius * 1.6 * area))
	_check(group, "ricarica -36%% del file: %.3f" % live.cooldown, _near(live.cooldown, BOULDER.cooldown * 0.64 / cooldown_stat), "atteso %.3f" % (BOULDER.cooldown * 0.64 / cooldown_stat))
	_check(group, "la gittata resta quella del file", _near(live.attack_range, BOULDER.attack_range * squad._stat_multiplier(TALPA, MonsterData.Stat.REACH)), "%.3f" % live.attack_range)
	_check(group, "tutto preso: la progressione non propone più niente per Boulder Toss", progression.upgrade_options_of(TALPA).filter(func(o: Array) -> bool: return o[0] == BOULDER).is_empty(), "")
	_check(group, "Tremor e Fault Line ancora senza potenziamenti", _taken(_slot_of(TALPA, TREMOR)).is_empty() and _taken(_slot_of(TALPA, FAULT_LINE)).is_empty(), "")


# --- 4. Statistiche una volta sola ------------------------------------------------

func _test_stats_once() -> void:
	var group: String = "statistiche una volta sola"
	var boulder: int = _slot_of(TALPA, BOULDER)
	var tremor: int = _slot_of(TALPA, TREMOR)
	var card: CardData = stat_card.make_offer(TALPA, "Ciottolo", null, 1)
	card.stat = MonsterData.Stat.POWER
	card_applied.emit(card)
	var power: float = squad._stat_multiplier(TALPA, MonsterData.Stat.POWER)
	_check(group, "dopo la Potenza +%d%%: Boulder Toss = file x 1.6 x Potenza (%.3f)" % [roundi(card.stat_bonus * 100.0), _techniques[boulder].damage], _near(_techniques[boulder].damage, BOULDER.damage * 1.6 * power), "atteso %.3f" % (BOULDER.damage * 1.6 * power))
	_send(TREMOR, &"damage", TALPA)
	_check(group, "un potenziamento dopo la Potenza: Tremor = file x 1.2 x Potenza (%.3f)" % _techniques[tremor].damage, _near(_techniques[tremor].damage, TREMOR.damage * 1.2 * power), "atteso %.3f" % (TREMOR.damage * 1.2 * power))
	card_applied.emit(card)
	var power_two: float = squad._stat_multiplier(TALPA, MonsterData.Stat.POWER)
	_check(group, "un'altra Potenza: tutti e due seguono (%.3f, %.3f)" % [_techniques[boulder].damage, _techniques[tremor].damage], _near(_techniques[boulder].damage, BOULDER.damage * 1.6 * power_two) and _near(_techniques[tremor].damage, TREMOR.damage * 1.2 * power_two), "")


# --- 5. In gioco ---------------------------------------------------------------------

# Boulder Toss lanciato adesso (tutto preso) e il colpo del combattimento:
# grande quanto la mossa in campo e col danno della mossa in campo, nello
# stesso rapporto col file per tutti e due i lanci (uno con la copia di prima).
func _test_in_play() -> void:
	var group: String = "in gioco"
	var slot: int = _slot_of(TALPA, BOULDER)
	var live: TechniqueData = _techniques[slot]
	var hit: Array = await _cast_and_catch(slot)
	if hit.is_empty():
		_check(group, "Boulder Toss parte e colpisce", false, "")
		return
	var attack: AttackInfo = hit[4]
	_check(group, "il colpo è grande quanto la mossa: %.3f (file %.1f)" % [hit[3], BOULDER.radius], _near(hit[3], live.radius), "mossa %.3f" % live.radius)
	_check(group, "il colpo ha il danno della mossa: %.3f (file %.1f)" % [attack.damage, BOULDER.damage], _near(attack.damage, live.damage), "mossa %.3f" % live.damage)
	_check(group, "la ricarica che riparte è quella della mossa (%.3f)" % squad._cooldown_left[slot], squad._cooldown_left[slot] <= live.cooldown + 0.0001 and squad._cooldown_left[slot] > live.cooldown - 0.5, "mossa %.3f" % live.cooldown)


# --- 6. Durata e firme --------------------------------------------------------------

func _test_duration_and_signatures() -> void:
	var group: String = "durata e firme"
	var guard: int = _slot_of(MEDUSA, BUBBLE_GUARD)
	var kind: MoveUpgradeData = _rules().kind(&"duration")
	_send(BUBBLE_GUARD, &"duration", MEDUSA)
	_send(BUBBLE_GUARD, &"duration", MEDUSA)
	_check(group, "Bubble Guard: lo scudo dura %.2f s (file %.1f, %s)" % [_techniques[guard].duration, BUBBLE_GUARD.duration, kind.percent_text(2)], _near(_techniques[guard].duration, BUBBLE_GUARD.duration * kind.factor(2)), "")
	var before: Dictionary = _snapshot()
	_send(BUBBLE_GUARD, &"damage", MEDUSA)
	_check(group, "Bubble Guard non ha danno: la carta del danno non cambia niente", _changed(before, _snapshot()).is_empty() and _taken(guard) == {&"duration": 2}, str(_taken(guard)))
	var medusa_moves: Array[TechniqueData] = squad.signatures_of(MEDUSA)
	var stunner: TechniqueData = null
	for move: TechniqueData in medusa_moves:
		if move.stun_seconds > 0.0 or move.terror_seconds > 0.0:
			stunner = move
	if stunner != null:
		var k: int = _slot_of(MEDUSA, stunner)
		_send(stunner, &"duration", MEDUSA)
		var seconds: float = maxf(_techniques[k].stun_seconds, _techniques[k].terror_seconds)
		var file_seconds: float = maxf(stunner.stun_seconds, stunner.terror_seconds)
		_check(group, "%s (firma): il controllo dura %.2f s (file %.1f)" % [stunner.display_name, seconds, file_seconds], _near(seconds, file_seconds * kind.factor(1)), "")
	var fault: int = _slot_of(TALPA, FAULT_LINE)
	_send(FAULT_LINE, &"range", TALPA)
	var reach: float = squad._stat_multiplier(TALPA, MonsterData.Stat.REACH)
	_check(group, "Fault Line (firma) prende la gittata: %.3f (file %.1f)" % [_techniques[fault].attack_range, FAULT_LINE.attack_range], _near(_techniques[fault].attack_range, FAULT_LINE.attack_range * 1.2 * reach), "")
	var quick: int = _slot_of(LEMURE, QUICK_CHARGE)
	before = _snapshot()
	_send(QUICK_CHARGE, &"area", LEMURE)
	_check(group, "Quick Charge non ha area: la carta dell'area non cambia niente", _changed(before, _snapshot()).is_empty() and _taken(quick).is_empty(), "")


# --- 7. Offerte -------------------------------------------------------------------------

func _test_offers() -> void:
	var group: String = "offerte"
	var rules: MoveUpgradesConfig = _rules()
	var bad: PackedStringArray = PackedStringArray()
	var seen: Dictionary = {}
	var per_offer_dupes: int = 0
	var kinds: Dictionary = {}
	for n: int in SIMULATED_OFFERS:
		var offer: Array[CardData] = progression._draw([])
		var monsters: Array[int] = []
		for card: CardData in offer:
			kinds[card.kind] = true
			if card.kind != CardData.Kind.UPGRADE:
				continue
			if monsters.has(card.monster):
				per_offer_dupes += 1
			monsters.append(card.monster)
			var k: int = _slot_of(card.monster, card.technique)
			var kind: MoveUpgradeData = rules.kind(card.upgrade)
			var taken: Dictionary = _taken(k)
			var ok: bool = false
			if kind != null:
				ok = k != -1 and kind.applies_to(card.technique) and rules.can_take(taken, kind.id, kind.max_times) and card.upgrade_times == int(taken.get(kind.id, 0)) + 1
				ok = ok and card.display_name == "%s: %s" % [card.technique.display_name, kind.card_name] and card.description.contains("volta %d di %d" % [card.upgrade_times, kind.max_times])
			else:
				# Un'alterazione (passo M10): della mossa, nel gioco, non ancora presa.
				var alteration: MoveAlterationData = rules.alteration_of(card.technique, card.upgrade)
				ok = k != -1 and alteration != null and alteration == card.alteration and rules.alterations.is_in_game(alteration, card.technique) and rules.can_take(taken, alteration.id, 1) and card.upgrade_times == 1
				ok = ok and card.display_name == "%s: %s" % [card.technique.display_name, alteration.short_name] and progression._target_text(card).contains("alterazione")
			if not ok and bad.size() < 5:
				bad.append("%s %s %s %d" % [card.monster_name, card.technique.display_name, card.upgrade, card.upgrade_times])
			seen["%d|%s|%s" % [card.monster, card.technique.resource_path, card.upgrade]] = true
	_check(group, "%d offerte: solo carte di potenziamento" % SIMULATED_OFFERS, kinds.keys() == [CardData.Kind.UPGRADE], str(kinds.keys()))
	_check(group, "ogni carta: una mossa del mostro, un tipo che ha e può prendere, la volta giusta, e lo dice", bad.is_empty(), ", ".join(bad))
	_check(group, "un potenziamento per mostro al massimo in un'offerta", per_offer_dupes == 0, "%d" % per_offer_dupes)
	var missing: PackedStringArray = PackedStringArray()
	for m: int in squad_members.size():
		for option: Array in progression.upgrade_options_of(m):
			var key: String = "%d|%s|%s" % [m, (option[0] as TechniqueData).resource_path, _option_id(option)]
			if not seen.has(key):
				missing.append("%s %s" % [(option[0] as TechniqueData).display_name, _option_id(option)])
	_check(group, "escono tutti i potenziamenti possibili", missing.is_empty(), ", ".join(missing))
	# Ciottolo con tutto preso (la progressione crede così): non ne riceve più.
	var full: Array = []
	for k: int in _techniques.size():
		var taken: Dictionary = (_upgrades[k] as Dictionary).duplicate()
		if _owner_slots[k] == TALPA:
			taken = {&"damage": 3, &"area": 3, &"cooldown": 3}
		full.append(taken)
	progression.on_technique_upgrades_changed(full)
	var talpa_cards: int = 0
	var others: int = 0
	for n: int in 300:
		for card: CardData in progression._draw([]):
			if card.monster == TALPA:
				talpa_cards += 1
			else:
				others += 1
	_check(group, "Ciottolo con tutto preso non riceve carte (gli altri sì: %d)" % others, talpa_cards == 0 and others > 0, "%d" % talpa_cards)
	progression.on_technique_upgrades_changed(_upgrades)
	_check(group, "tornato come prima: Ciottolo ha di nuovo potenziamenti possibili", not progression.upgrade_options_of(TALPA).is_empty(), "")


# Una carta vera: un livello del giocatore, le carte proposte dalla
# progressione, la prima scelta come dalla schermata.
func _test_real_card() -> void:
	var group: String = "carta vera"
	_offers.clear()
	progression._gain(progression._needed() - progression.xp)
	_check(group, "il livello apre 3 carte di potenziamento (%s)" % ", ".join(_offers.map(func(c: CardData) -> String: return c.log_name())), _offers.size() == 3 and _offers.all(func(c: CardData) -> bool: return c.kind == CardData.Kind.UPGRADE), "")
	if _offers.is_empty():
		return
	var card: CardData = _offers[0]
	var k: int = _slot_of(card.monster, card.technique)
	var before: int = int(_taken(k).get(card.upgrade, 0))
	progression.on_card_picked(0)
	_check(group, "scelta %s: la mossa ha il tipo una volta in più (%d → %d)" % [card.log_name(), before, int(_taken(k).get(card.upgrade, 0))], int(_taken(k).get(card.upgrade, 0)) == before + 1, str(_taken(k)))
	var text: String = progression._target_text(card)
	_check(group, "la carta dice mostro, mossa, tipo e volte (\"%s\" / \"%s\" / \"%s\")" % [card.display_name, text, card.description.replace("\n", " ")], text.contains(card.monster_name) and (text.contains("potenziamento") or text.contains("alterazione")) and card.display_name.begins_with(card.technique.display_name), "")


# --- 8. Pallini -----------------------------------------------------------------------

func _test_dots() -> void:
	var group: String = "pallini"
	var wrong: PackedStringArray = PackedStringArray()
	for k: int in _techniques.size():
		var expected: String = MoveUpgradesConfig.dots_text(_taken(k))
		if hud.shown_upgrades(k) != expected:
			wrong.append("%s: \"%s\" invece di \"%s\"" % [_techniques[k].display_name, hud.shown_upgrades(k), expected])
	_check(group, "HUD: sotto ogni mossa i pallini presi (Boulder Toss \"%s\")" % hud.shown_upgrades(_slot_of(TALPA, BOULDER)), wrong.is_empty() and hud.shown_upgrades(_slot_of(TALPA, BOULDER)) == "3 3 3", ", ".join(wrong))
	wheel.on_focus_changed(true)
	wheel._current = TALPA
	var boulder_row: int = squad.moves_of(TALPA).find(BOULDER)
	wheel._cursor = boulder_row
	var shown: Dictionary = wheel.shown()
	var rows: PackedStringArray = shown.upgrades
	var expected_rows: PackedStringArray = PackedStringArray()
	for move: TechniqueData in squad.moves_of(TALPA):
		expected_rows.append(MoveUpgradesConfig.dots_text(_taken(_slot_of(TALPA, move))))
	_check(group, "lista del Focus: i pallini di ogni riga di Ciottolo (%s)" % str(rows), rows == expected_rows, str(expected_rows))
	_check(group, "lista del Focus: in fondo i potenziamenti di Boulder Toss (\"%s\")" % shown.footer, (shown.footer as String).contains("Danno 3/3") and (shown.footer as String).contains("Area 3/3") and (shown.footer as String).contains("Ricarica 3/3"), "")
	wheel._cursor = squad.moves_of(TALPA).find(FAULT_LINE)
	# Una volta l'ha presa la prova; la carta scelta a caso può averne data un'altra.
	var range_text: String = "Gittata %d/3" % int(_taken(_slot_of(TALPA, FAULT_LINE)).get(&"range", 0))
	_check(group, "lista del Focus: Fault Line dice %s (\"%s\")" % [range_text, wheel.shown().footer], range_text != "Gittata 0/3" and (wheel.shown().footer as String).contains(range_text), "")
	wheel.on_focus_changed(false)


# --- 9. Persi se la mossa è sostituita ------------------------------------------------

func _test_replaced() -> void:
	var group: String = "mossa sostituita"
	squad.on_move_learned(TALPA, SINKHOLE, null)
	_check(group, "Ciottolo impara Sinkhole nel quarto posto", squad.moves_of(TALPA) == ([FAULT_LINE, BOULDER, TREMOR, SINKHOLE] as Array[TechniqueData]), _names(squad.moves_of(TALPA)))
	var tremor_before: Dictionary = _taken(_slot_of(TALPA, TREMOR))
	var fault_before: Dictionary = _taken(_slot_of(TALPA, FAULT_LINE))
	squad.on_move_learned(TALPA, FLURRY, BOULDER)
	var flurry: int = _slot_of(TALPA, FLURRY)
	var power: float = squad._stat_multiplier(TALPA, MonsterData.Stat.POWER)
	_check(group, "Flurry prende il posto di Boulder Toss", squad.moves_of(TALPA) == ([FAULT_LINE, FLURRY, TREMOR, SINKHOLE] as Array[TechniqueData]), _names(squad.moves_of(TALPA)))
	_check(group, "Flurry senza potenziamenti, coi numeri del file", flurry != -1 and _taken(flurry).is_empty() and _near(_techniques[flurry].damage, FLURRY.damage * power) and hud.shown_upgrades(flurry) == "", str(_taken(flurry)))
	_check(group, "Tremor e Fault Line tengono i loro (%s, %s)" % [str(tremor_before), str(fault_before)], _taken(_slot_of(TALPA, TREMOR)) == tremor_before and _taken(_slot_of(TALPA, FAULT_LINE)) == fault_before and not tremor_before.is_empty(), "")
	var options: Array = progression.upgrade_options_of(TALPA).filter(func(o: Array) -> bool: return o[0] == FLURRY)
	# Dal passo M22 Flurry ha nel gioco anche le 2 alterazioni del suo gesto.
	_check(group, "la progressione propone a Flurry tutti i suoi tipi e le sue 3 alterazioni (%s)" % _options_text(options), options.size() == 7 and options.filter(func(o: Array) -> bool: return o[1] is MoveAlterationData).size() == 3, "")
	squad.on_move_learned(TALPA, BOULDER, FLURRY)
	var boulder: int = _slot_of(TALPA, BOULDER)
	var live: TechniqueData = _techniques[boulder] if boulder != -1 else null
	_check(group, "Boulder Toss che torna riparte dal file (danno %.3f, raggio %.3f, ricarica %.3f)" % [live.damage if live else 0.0, live.radius if live else 0.0, live.cooldown if live else 0.0], live != null and _taken(boulder).is_empty() and _near(live.damage, BOULDER.damage * power) and _near(live.radius, BOULDER.radius * squad._stat_multiplier(TALPA, MonsterData.Stat.AREA)) and _near(live.cooldown, BOULDER.cooldown / squad._stat_multiplier(TALPA, MonsterData.Stat.COOLDOWN)), str(_taken(boulder)))


# --- Pose ------------------------------------------------------------------------------

func _pose_focus_list() -> void:
	for n: int in 3:
		_send(BOULDER, &"damage", TALPA)
	_send(BOULDER, &"area", TALPA)
	_send(BOULDER, &"cooldown", TALPA)
	_send(BOULDER, &"cooldown", TALPA)
	_send(TREMOR, &"area", TALPA)
	_send(FAULT_LINE, &"range", TALPA)
	_send(BUBBLE_GUARD, &"duration", MEDUSA)
	wheel.on_focus_changed(true)
	wheel._current = TALPA
	wheel._cursor = squad.moves_of(TALPA).find(BOULDER)
	wheel._canvas.queue_redraw()
	_label.text = "Potenziamenti: pallini nella lista del Focus e nell'HUD"


func _pose_cards() -> void:
	_send(BOULDER, &"damage", TALPA)
	_send(BOULDER, &"damage", TALPA)
	_send(BOULDER, &"area", TALPA)
	progression._gain(progression._needed() - progression.xp)
	_label.text = "Potenziamenti: le carte del level-up"


# --- Segnali e aiuti ---------------------------------------------------------------------

func _on_techniques(techniques: Array[TechniqueData], _owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_techniques = techniques
	_owner_slots = owner_slots


func _rules() -> MoveUpgradesConfig:
	return squad.config.move_upgrades


# Una carta di potenziamento mandata alla squadra.
func _send(move: TechniqueData, id: StringName, monster: int) -> void:
	card_applied.emit(CardData.upgrade_card(move, id, monster))


# Il lancio di una tecnica (in coda a Focus chiuso, pronta subito) e il colpo
# che il combattimento chiede per lei: [frame, forma, punto, grandezza, colpo].
func _cast_and_catch(slot: int) -> Array:
	await _wait_free(_owner_slots[slot])
	squad._cooldown_left[slot] = 0.0
	var origin: Vector2 = squad._world_positions[_owner_slots[slot]]
	_launches.erase(slot)
	_areas.clear()
	squad.on_technique_confirmed(slot, origin, origin + BOULDER_AIM)
	var waited: float = 0.0
	while waited < WAIT_LIMIT:
		for area: Array in _areas:
			if (area[4] as AttackInfo).technique == _techniques[slot]:
				return area
		await get_tree().process_frame
		waited += get_process_delta_time()
	return []


func _wait_free(monster: int) -> void:
	var waited: float = 0.0
	while waited < WAIT_LIMIT and squad._held[monster] == 1:
		await get_tree().process_frame
		waited += get_process_delta_time()


func _slot_of(monster: int, move: TechniqueData) -> int:
	for k: int in mini(_owner_slots.size(), _techniques.size()):
		if _owner_slots[k] == monster and _techniques[k].source_file() == move:
			return k
	return -1


func _taken(k: int) -> Dictionary:
	return _upgrades[k] if k >= 0 and k < _upgrades.size() else {}


# Tutti i numeri delle tecniche in campo, "slot/numero" -> valore.
func _snapshot() -> Dictionary:
	var numbers: Dictionary = {}
	for k: int in _techniques.size():
		for property: String in NUMBERS:
			numbers["%d/%s" % [k, property]] = float(_techniques[k].get(property))
	return numbers


func _changed(before: Dictionary, after: Dictionary) -> PackedStringArray:
	var list: PackedStringArray = PackedStringArray()
	for key: String in before.keys():
		if not _near(after.get(key, INF), before[key]):
			list.append(key)
	return list


func _all_move_files() -> Array[TechniqueData]:
	var list: Array[TechniqueData] = []
	for folder: String in DirAccess.get_directories_at("res://data/moves"):
		if folder == "test":
			continue
		for file: String in DirAccess.get_files_at("res://data/moves/" + folder):
			if file.ends_with(".tres"):
				var move: TechniqueData = load("res://data/moves/%s/%s" % [folder, file]) as TechniqueData
				if move != null:
					list.append(move)
	return list


func _options_text(options: Array) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for option: Array in options:
		parts.append("%s %s" % [(option[0] as TechniqueData).display_name, _option_id(option)])
	return ", ".join(parts)


# La chiave di un potenziamento proposto: il tipo di numeri o l'alterazione.
func _option_id(option: Array) -> StringName:
	if option[1] is MoveUpgradeData:
		return (option[1] as MoveUpgradeData).id
	if option[1] is MoveAlterationData:
		return (option[1] as MoveAlterationData).id
	return &""


func _names(moves: Array[TechniqueData]) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for move: TechniqueData in moves:
		parts.append(move.display_name)
	return ", ".join(parts)


func _near(value: float, expected: float) -> bool:
	return absf(value - expected) <= NUMBER_TOLERANCE * maxf(absf(expected), 0.0001)


func _wait(seconds: float) -> void:
	var end: float = _time + seconds
	while _time < end:
		await get_tree().process_frame


func _check(group: String, what: String, ok: bool, detail: String) -> void:
	_checks += 1
	print("  [%s] %s: %s (%s)" % ["ok" if ok else "NO", group, what, detail])
	if not ok:
		_failures.append("%s: %s (%s)" % [group, what, detail])


func _report() -> void:
	print("")
	if _failures.is_empty():
		print("Potenziamenti: tutto come previsto (%d controlli)." % _checks)
	else:
		print("Potenziamenti: qualcosa non va (%d controlli su %d):" % [_failures.size(), _checks])
		for line: String in _failures:
			print("  - " + line)
	_label.text = "Potenziamenti: %s" % ("tutto come previsto" if _failures.is_empty() else "%d problemi" % _failures.size())
	if _quit_at_end:
		get_tree().quit()
