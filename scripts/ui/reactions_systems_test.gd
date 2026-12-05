extends CanvasLayer
## Scena di prova delle reazioni del passo M33b: le 7 coppie che passano da
## altri sistemi (DESIGN.md, "Reazioni"). Vampata e Risacca (il combattimento
## rifà l'area della tecnica), Fioritura (fiori negli Oggetti a terra che danno
## Focus), Filone (zona dove l'esperienza vale il doppio, per Progressione e
## Livelli dei mostri), Rigoglio (aree, trappole ed evocazioni che ripartono),
## Affilatura (le tecniche costano meno Focus, sistema Tempo e ruota),
## Calamita (i proiettili curvano sul nemico-magnete).
## Come test_reactions: fa da squadra, chiede all'orda i colpi (il segno di un
## elemento con un attacco base, poi il colpo di lancio di una tecnica
## dell'altro) su nemici fermi messi a mano, niente lasciato al caso. Gli
## altri sistemi sono quelli veri, collegati come nel gioco.
## Alla fine il tempo a frame con 300 nemici e tutte e 7 le reazioni insieme.
## Nel pannello Output un "[ok]" o "[NO]" per controllo, poi
## "Reazioni (sistemi): tutto come previsto (N controlli)."
## Da riga di comando: -- --quit-at-end chiude alla fine; -- --pose=N (1-7:
## Vampata, Fioritura, Risacca, Filone, Rigoglio, Affilatura, Calamita) fa
## scattare la reazione N ogni 3 secondi, per guardarla.

const STATIC: int = 0
## Le reazioni di questo passo, nell'ordine delle pose, con la loro coppia.
const REACTIONS: Array = [
	["Vampata", "Fuoco", "Aria"],
	["Fioritura", "Acqua", "Natura"],
	["Risacca", "Acqua", "Aria"],
	["Filone", "Terra", "Metallo"],
	["Rigoglio", "Natura", "Fulmine"],
	["Affilatura", "Aria", "Metallo"],
	["Calamita", "Fulmine", "Metallo"],
]
const SOURCE: int = 1
const TOLERANCE: float = 0.001
const KILL_DAMAGE: float = 10000000.0
const ONE_RADIUS: float = 0.05
## Il danno del colpo di lancio nelle prove di Vampata e Risacca.
const LAUNCH_DAMAGE: float = 10.0
const LAUNCH_RADIUS: float = 1.0
## Dove stanno i nemici, rispetto al domatore.
const TARGET: Vector2 = Vector2(0.0, -6.0)
const NEAR: Vector2 = Vector2(1.5, -6.0)
const FAR: Vector2 = Vector2(5.5, -6.0)
const POSE_SECONDS: float = 3.0
## Il tempo a frame: quanti nemici, quanti proiettili, quanti giri a blocco,
## quanti blocchi, quanto possono costare in più (ms) le reazioni a ogni frame
## e quanto il colpo che le fa scattare tutte e 7 insieme.
const PERF_ENEMIES: int = 300
const PERF_SHOTS: int = 60
const PERF_ROUNDS: int = 15
const PERF_BLOCKS: int = 6
const PERF_MAX_EXTRA_MS: float = 1.0
const PERF_MAX_TRIGGER_MS: float = 60.0

@export var horde: Horde
@export var combat: CombatSystem
@export var time_system: TimeSystem
@export var pickups: Pickups
@export var projectiles: Projectiles
@export var summons: SummonSystem
@export var progression: ProgressionSystem
@export var levels: MonsterLevels
@export var wheel: TechniqueWheel
@export var type_chart: TypeChart
## Un'evocazione vera per il Rigoglio (Sproutlings).
@export var summon_move: TechniqueData

static var _quit_at_end: bool = false
static var _pose: int = 0

var _label: Label
var _time: float = 0.0
var _checks: int = 0
var _failures: PackedStringArray = PackedStringArray()
var _elements: Dictionary = {}  # nome -> TypeData
var _fired: Array = []  # [reazione, posizioni, autore]
var _echoed: Array = []  # [reazione, forma, a, b, misura, colpo]
var _shown: Array = []  # [forma, a, b, misura, colore, variante] (hit_area_shown)
var _areas: Array = []  # [centro, raggio, secondi, colore, variante] (ground_area_started)
var _zones: Array = []  # [centri, raggi, moltiplicatori] (xp_zones_changed)
var _magnets: Array = []  # [posizioni, raggi] (magnets_changed)
var _costs: PackedFloat32Array = PackedFloat32Array()  # focus_cost_changed


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--quit-at-end":
			_quit_at_end = true
		elif arg.begins_with("--pose="):
			_pose = clampi(arg.trim_prefix("--pose=").to_int(), 0, REACTIONS.size())
	_label = Label.new()
	_label.position = Vector2(16.0, 820.0)
	_label.add_theme_font_size_override(&"font_size", 22)
	_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_label.add_theme_constant_override(&"outline_size", 6)
	add_child(_label)
	for element: TypeData in type_chart.elements():
		_elements[element.display_name] = element
	horde.reactions_triggered.connect(func(reaction: ReactionData, positions: PackedVector2Array, _links: PackedVector2Array, source: int) -> void: _fired.append([reaction, positions, source]))
	horde.reaction_area_echoed.connect(func(reaction: ReactionData, shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo) -> void: _echoed.append([reaction, shape, a, b, size, attack]))
	horde.magnets_changed.connect(func(positions: PackedVector2Array, radii: PackedFloat32Array, _turns: PackedFloat32Array) -> void: _magnets.append([positions, radii]))
	combat.hit_area_shown.connect(func(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, color: Color, vfx: TechniqueData.Vfx, _sheet: VfxSheet) -> void: _shown.append([shape, a, b, size, color, vfx]))
	combat.ground_area_started.connect(func(_shape: TechniqueData.Shape, a: Vector2, _b: Vector2, size: float, seconds: float, color: Color, vfx: TechniqueData.Vfx, _sheet: VfxSheet) -> void: _areas.append([a, size, seconds, color, vfx]))
	combat.xp_zones_changed.connect(func(centers: PackedVector2Array, radii: PackedFloat32Array, multipliers: PackedFloat32Array) -> void: _zones.append([centers, radii, multipliers]))
	time_system.focus_cost_changed.connect(func(cost: float) -> void: _costs.append(cost))
	# Niente livelli che si aprono durante la prova: l'esperienza si conta e basta.
	progression.config = progression.config.duplicate() as ProgressionConfig
	progression.config.first_level_xp = 1000000000.0
	levels.config = levels.config.duplicate() as MonsterLevelsConfig
	levels.config.first_level_xp = 1000000000.0
	levels.on_techniques_ready([] as Array[TechniqueData], [] as Array[MonsterData], PackedInt32Array([0, 1, 2]))
	# Il Focus non si ricarica da solo: si vede solo quello dei fiori.
	time_system.config.focus_regen_per_second = 0.0
	# Gli oggetti a terra sanno dov'è il domatore solo da qui (la prova lo sposta).
	pickups.on_tamer_position_changed(Vector3.ZERO)
	print("Reazioni (sistemi): prova%s" % ("" if _pose == 0 else " (posa %d)" % _pose))
	if _pose > 0:
		_play_pose.call_deferred()
	else:
		_play.call_deferred()


func _process(delta: float) -> void:
	_time += delta


func _play() -> void:
	await _wait_ready()
	_label.text = "Reazioni (sistemi): prova in corso..."
	_test_data()
	await _test_vampata()
	await _test_risacca()
	await _test_fioritura()
	await _test_filone()
	await _test_rigoglio()
	await _test_affilatura()
	await _test_calamita()
	await _test_time()
	_finish()


# --- I dati ------------------------------------------------------------------

func _test_data() -> void:
	var group: String = "Dati"
	for entry: Array in REACTIONS:
		var reaction: ReactionData = _reaction(entry[0])
		var ok: bool = reaction != null
		if ok:
			var a: String = reaction.element_a.display_name
			var b: String = reaction.element_b.display_name
			ok = ((a == entry[1] and b == entry[2]) or (a == entry[2] and b == entry[1])) and not reaction.description.is_empty()
			var one: int = horde._type_index[reaction.element_a]
			var other: int = horde._type_index[reaction.element_b]
			var forward: int = horde._reaction_of[one * Horde.ELEMENT_SLOTS + other]
			ok = ok and forward != -1 and forward == horde._reaction_of[other * Horde.ELEMENT_SLOTS + one] and horde._reactions[forward].display_name == entry[0]
		_check(group, "%s: coppia %s + %s, nella tabella, la stessa nei due ordini" % [entry[0], entry[1], entry[2]], ok, reaction.description if reaction != null else "manca")
	# Una carta per reazione, che cambia un numero che c'è.
	var bad: PackedStringArray = PackedStringArray()
	for entry: Array in REACTIONS:
		var reaction: ReactionData = _reaction(entry[0])
		var cards: Array = progression.config.cards.filter(func(card: CardData) -> bool: return card.kind == CardData.Kind.REACTION and card.reaction == reaction)
		if cards.size() != 1:
			bad.append("%s: %d carte" % [entry[0], cards.size()])
			continue
		var card: CardData = cards[0]
		var value: float = reaction.get(card.property) if card.property in reaction else 0.0
		if value <= 0.0 or is_equal_approx(card.apply_to(value), value):
			bad.append("%s: %s" % [card.display_name, card.property])
	_check(group, "una carta del level-up per ognuna delle 7, che cambia un loro numero", bad.is_empty(), ", ".join(bad))
	# Le carte cambiano la copia della run, e i sistemi la ricevono col segnale.
	var blaze: ReactionData = horde._reactions[type_chart.reactions.find(_reaction("Vampata"))]
	_check(group, "l'orda lavora su copie (le carte non toccano i file)", not is_same(blaze, _reaction("Vampata")), "")


# --- Vampata ---------------------------------------------------------------------

func _test_vampata() -> void:
	var reaction: ReactionData = _reaction("Vampata")
	var live: ReactionData = _live(reaction)
	var fire: TypeData = _elements["Fuoco"]
	var air: TypeData = _elements["Aria"]
	for order: int in 2:
		var group: String = "Vampata%s" % _order_text(reaction, order)
		await _clear()
		var first: TypeData = fire if order == 0 else air
		var second: TypeData = air if order == 0 else fire
		# Lui al centro, uno appena fuori dal cerchio (dentro l'anello più
		# grande), uno lontano. Quello dell'anello porta il segno giusto per
		# reagire: il colpo della Vampata non deve farlo reagire.
		var ring_spot: Vector2 = TARGET + Vector2(LAUNCH_RADIUS * (1.0 + live.blaze_area_bonus) + 0.2, 0.0)
		var ids: PackedInt32Array = _place(STATIC, [_at(TARGET), _at(ring_spot), _at(FAR + Vector2(1.0, 0.0))])
		_mark(ids[0], first)
		_mark(ids[1], first)
		var before: PackedFloat32Array = _hps(ids)
		_clear_logs()
		_launch(TechniqueData.Shape.CIRCLE, _at(TARGET), _at(TARGET), LAUNCH_RADIUS, second, LAUNCH_DAMAGE)
		var lost: PackedFloat32Array = _lost(ids, before)
		_check(group, "scatta una volta, dell'autore della tecnica, e passa l'area al combattimento", _fired.size() == 1 and (_fired[0][0] as ReactionData).display_name == "Vampata" and _fired[0][2] == SOURCE and _echoed.size() == 1 and _echoed[0][1] == TechniqueData.Shape.CIRCLE and _near(_echoed[0][4], LAUNCH_RADIUS) and _near((_echoed[0][5] as AttackInfo).damage, LAUNCH_DAMAGE), "%d reazioni, %d aree" % [_fired.size(), _echoed.size()])
		_check(group, "subito l'area si allarga del %d%%: chi è nell'anello nuovo prende il colpo (%s), lui no un'altra volta, il lontano niente" % [roundi(live.blaze_area_bonus * 100.0), _num(LAUNCH_DAMAGE * live.blaze_damage_share)], _near(lost[0], LAUNCH_DAMAGE) and _near(lost[1], LAUNCH_DAMAGE * live.blaze_damage_share) and is_zero_approx(lost[2]), "persi %s" % str(lost))
		_check(group, "il colpo della Vampata non fa reagire: quello dell'anello aveva il segno di %s e ora ha quello di %s" % [first.display_name, second.display_name], _fired.size() == 1 and horde._mark[ids[1]] == horde._type_index[second], _mark_text(ids[1]))
		var shown_ok: bool = _shown.size() == 1 and _near(_shown[0][3], LAUNCH_RADIUS * (1.0 + live.blaze_area_bonus)) and _shown[0][4] == fire.color
		_check(group, "si vede l'area più grande, del colore del Fuoco", shown_ok, str(_shown))
	# Una linea: si allunga (e si allarga) e colpisce di nuovo tutta l'area.
	var group_line: String = "Vampata su una linea"
	await _clear()
	var start: Vector2 = TARGET + Vector2(-2.0, 0.0)
	var length: float = 3.0
	var beyond: float = length * (1.0 + live.blaze_area_bonus) - 0.2
	var line_ids: PackedInt32Array = _place(STATIC, [_at(start + Vector2(1.5, 0.0)), _at(start + Vector2(0.6, 0.0)), _at(start + Vector2(beyond, 0.0)), _at(start + Vector2(1.5, 3.0))])
	_mark(line_ids[0], fire)
	var line_before: PackedFloat32Array = _hps(line_ids)
	_clear_logs()
	_launch(TechniqueData.Shape.LINE, _at(start), _at(start + Vector2(length, 0.0)), 0.6, air, LAUNCH_DAMAGE)
	var line_lost: PackedFloat32Array = _lost(line_ids, line_before)
	var twice: float = LAUNCH_DAMAGE * (1.0 + live.blaze_damage_share)
	_check(group_line, "la linea lunga %s diventa lunga %s: chi era dentro prende due colpi (%s), chi è solo nel pezzo nuovo uno, chi è fuori niente" % [_num(length), _num(length * (1.0 + live.blaze_area_bonus)), _num(twice)], _fired.size() == 1 and _near(line_lost[0], twice) and _near(line_lost[1], twice) and _near(line_lost[2], LAUNCH_DAMAGE * live.blaze_damage_share) and is_zero_approx(line_lost[3]), "persi %s" % str(line_lost))


# --- Risacca ---------------------------------------------------------------------

func _test_risacca() -> void:
	var reaction: ReactionData = _reaction("Risacca")
	var live: ReactionData = _live(reaction)
	var water: TypeData = _elements["Acqua"]
	var air: TypeData = _elements["Aria"]
	for order: int in 2:
		var group: String = "Risacca%s" % _order_text(reaction, order)
		await _clear()
		var first: TypeData = water if order == 0 else air
		var second: TypeData = air if order == 0 else water
		var ids: PackedInt32Array = _place(STATIC, [_at(TARGET), _at(TARGET + Vector2(0.8, 0.0)), _at(FAR)])
		_mark(ids[0], first)
		var before: PackedFloat32Array = _hps(ids)
		_clear_logs()
		_launch(TechniqueData.Shape.CIRCLE, _at(TARGET), _at(TARGET), LAUNCH_RADIUS, second, LAUNCH_DAMAGE)
		_check(group, "scatta una volta e passa l'area al combattimento", _fired.size() == 1 and (_fired[0][0] as ReactionData).display_name == "Risacca" and _echoed.size() == 1, "%d reazioni, %d aree" % [_fired.size(), _echoed.size()])
		# Il vicino ora porta il segno giusto per reagire: il colpo che torna non deve farlo.
		_mark(ids[1], first)
		await _wait(live.echo_delay_seconds * 0.25)
		var half: PackedFloat32Array = _lost(ids, before)
		_check(group, "prima di %s s la tecnica non è ancora tornata: un colpo solo" % _num(live.echo_delay_seconds), _near(half[0], LAUNCH_DAMAGE) and _near(half[1], LAUNCH_DAMAGE) and _shown.is_empty(), "persi %s" % str(half))
		await _wait(live.echo_delay_seconds * 0.75 + 0.3)
		var lost: PackedFloat32Array = _lost(ids, before)
		var again: float = LAUNCH_DAMAGE * live.echo_damage_share
		_check(group, "dopo %s s la tecnica torna nello stesso punto, gratis: lui e il vicino prendono %s di nuovo, il lontano niente" % [_num(live.echo_delay_seconds), _num(again)], _near(lost[0], LAUNCH_DAMAGE + again) and _near(lost[1], LAUNCH_DAMAGE + again) and is_zero_approx(lost[2]), "persi %s" % str(lost))
		var shown_ok: bool = _shown.size() == 1 and (_shown[0][1] as Vector2).distance_to(_at(TARGET)) <= TOLERANCE and _near(_shown[0][3], LAUNCH_RADIUS) and _shown[0][4] == second.color
		_check(group, "torna una volta sola, si vede, e non fa reagire (il vicino aveva il segno di %s e ora ha quello della tecnica)" % first.display_name, shown_ok and _fired.size() == 1 and horde._mark[ids[1]] == horde._type_index[second], "%d volte, %d reazioni, %s" % [_shown.size(), _fired.size(), _mark_text(ids[1])])
		await _wait(live.echo_delay_seconds + 0.2)
		_check(group, "e non torna più", _near(_lost(ids, before)[0], LAUNCH_DAMAGE + again) and combat._echoes.is_empty(), "")


# --- Fioritura -------------------------------------------------------------------

func _test_fioritura() -> void:
	var reaction: ReactionData = _reaction("Fioritura")
	var live: ReactionData = _live(reaction)
	for order: int in 2:
		var group: String = "Fioritura%s" % _order_text(reaction, order)
		await _clear()
		var ids: PackedInt32Array = _place(STATIC, [_at(TARGET), _at(FAR)])
		_clear_logs()
		_react(ids[0], reaction, order)
		_check_fired(group, reaction)
		var flowers: PackedVector2Array = pickups.flower_positions()
		var inside: bool = flowers.size() == live.flower_count
		for point: Vector2 in flowers:
			inside = inside and point.distance_to(_at(TARGET)) <= live.flower_spread + TOLERANCE
		_check(group, "spuntano %d fiori attorno a lui (entro %s)" % [live.flower_count, _num(live.flower_spread)], inside and flowers[0].distance_to(_at(TARGET)) <= TOLERANCE, str(flowers))
		# Il domatore passa sopra l'ultimo (il più lontano dagli altri): raccoglie il Focus.
		time_system.on_focus_granted(-time_system.focus)
		time_system.on_focus_granted(20.0)
		await _frames(2)
		_check(group, "finché il domatore è lontano nessun fiore si raccoglie", pickups.flower_positions().size() == live.flower_count and _near(time_system.focus, 20.0), "Focus %.2f" % time_system.focus)
		pickups.on_tamer_position_changed(Vector3(flowers[flowers.size() - 1].x, 0.0, flowers[flowers.size() - 1].y))
		await _frames(2)
		pickups.on_tamer_position_changed(Vector3(horde._tamer_pos.x, 0.0, horde._tamer_pos.y))
		_check(group, "il domatore ci passa sopra: raccoglie %s di Focus e il fiore sparisce" % _num(live.flower_focus), pickups.flower_positions().size() == live.flower_count - 1 and _near(time_system.focus, 20.0 + live.flower_focus), "Focus %.2f, %d fiori" % [time_system.focus, pickups.flower_positions().size()])
		await _wait(live.flower_seconds + 0.3)
		_check(group, "dopo %s s gli altri appassiscono" % _num(live.flower_seconds), pickups.flower_positions().is_empty() and _near(time_system.focus, 20.0 + live.flower_focus), "%d fiori" % pickups.flower_positions().size())
	# Non oltre il massimo.
	var group_max: String = "Fioritura, tanti fiori"
	await _clear()
	var many: int = ceili(float(pickups.config.max_flowers) / live.flower_count) + 1
	for k: int in many:
		var spot: Vector2 = TARGET + Vector2(-6.0 + 2.0 * k, -3.0)
		var one: PackedInt32Array = _place(STATIC, [_at(spot)])
		_react(one[0], reaction, 0)
	_check(group_max, "al massimo %d fiori a terra (spariscono i più vecchi)" % pickups.config.max_flowers, pickups.flower_positions().size() == pickups.config.max_flowers, "%d fiori" % pickups.flower_positions().size())


# --- Filone ------------------------------------------------------------------------

func _test_filone() -> void:
	var reaction: ReactionData = _reaction("Filone")
	var live: ReactionData = _live(reaction)
	for order: int in 2:
		var group: String = "Filone%s" % _order_text(reaction, order)
		await _clear()
		var ids: PackedInt32Array = _place(STATIC, [_at(TARGET), _at(NEAR), _at(FAR), _at(TARGET + Vector2(0.0, 1.0))])
		_clear_logs()
		_react(ids[0], reaction, order)
		_check_fired(group, reaction)
		var color: Color = reaction.area_color_element.color
		var zone_ok: bool = _zones.size() == 1 and (_zones[0][0] as PackedVector2Array).size() == 1 and (_zones[0][0][0] as Vector2).distance_to(_at(TARGET)) <= TOLERANCE and _near(_zones[0][1][0], live.xp_zone_radius) and _near(_zones[0][2][0], live.xp_zone_multiplier)
		_check(group, "nasce una zona sotto di lui: raggio %s, l'esperienza vale %s volte" % [_num(live.xp_zone_radius), _num(live.xp_zone_multiplier)], zone_ok, str(_zones))
		_check(group, "si vede per %s s, del colore del Metallo" % _num(live.xp_zone_seconds), _areas.size() == 1 and _near(_areas[0][1], live.xp_zone_radius) and _near(_areas[0][2], live.xp_zone_seconds) and _areas[0][3] == color, str(_areas))
		# Muoiono il vicino (dentro) e il lontano (fuori), per mano del mostro SOURCE.
		var player_before: float = progression.xp
		var monster_before: float = levels._xp[SOURCE]
		_kill([ids[1], ids[2]])
		await _frames(3)
		var per_enemy: float = progression.config.xp_per_enemy
		var per_monster: float = levels.config.xp_per_enemy
		var expected_player: float = per_enemy * (1.0 + live.xp_zone_multiplier)
		var expected_monster: float = per_monster * (1.0 + live.xp_zone_multiplier)
		_check(group, "chi muore dentro vale %s volte, chi muore fuori una: il giocatore prende %s, il mostro %s" % [_num(live.xp_zone_multiplier), _num(expected_player), _num(expected_monster)], _near(progression.xp - player_before, expected_player) and _near(levels._xp[SOURCE] - monster_before, expected_monster), "giocatore +%.2f, mostro +%.2f" % [progression.xp - player_before, levels._xp[SOURCE] - monster_before])
		await _wait(live.xp_zone_seconds + 0.3)
		_check(group, "dopo %s s la zona non c'è più" % _num(live.xp_zone_seconds), combat._xp_zones.is_empty() and _zones.size() == 2 and (_zones[1][0] as PackedVector2Array).is_empty(), str(_zones.size()))
		player_before = progression.xp
		monster_before = levels._xp[SOURCE]
		_kill([_index_at(_at(TARGET + Vector2(0.0, 1.0)))])
		await _frames(3)
		_check(group, "dopo, chi muore lì vale come sempre", _near(progression.xp - player_before, per_enemy) and _near(levels._xp[SOURCE] - monster_before, per_monster), "giocatore +%.2f, mostro +%.2f" % [progression.xp - player_before, levels._xp[SOURCE] - monster_before])


# --- Rigoglio ------------------------------------------------------------------------

func _test_rigoglio() -> void:
	var reaction: ReactionData = _reaction("Rigoglio")
	var live: ReactionData = _live(reaction)
	var nature: TypeData = _elements["Natura"]
	for order: int in 2:
		var group: String = "Rigoglio%s" % _order_text(reaction, order)
		await _clear()
		var ids: PackedInt32Array = _place(STATIC, [_at(TARGET), _at(FAR + Vector2(4.0, 0.0))])
		# Attorno a lui: un'area a terra, un'area che cresce, una trappola,
		# un'evocazione (tutte entro il raggio del Rigoglio); lontano un'area e
		# un'evocazione che non devono cambiare. Nessuna tocca un nemico.
		var near_burn: Array = _add_burn(_at(TARGET + Vector2(3.0, 0.0)), 1.0, 3.0)
		var far_burn: Array = _add_burn(_at(TARGET + Vector2(-12.0, -6.0)), 1.0, 3.0)
		var living: CombatSystem.LivingArea = combat._add_living(_living_move(nature, 4.0), TechniqueData.Shape.CIRCLE, _at(TARGET + Vector2(-3.0, 0.0)), _at(TARGET + Vector2(-3.0, 0.0)), 1.0, _quiet(), 4.0, -1, _at(TARGET))
		var trap_move: TechniqueData = _trap_move(nature, 5.0)
		combat._place_trap(_at(TARGET + Vector2(0.0, 3.5)), 0.4, trap_move, _quiet())
		var near_summon: SummonSystem.SummonGroup = _summon(_at(TARGET + Vector2(2.5, 2.5)))
		var far_summon: SummonSystem.SummonGroup = _summon(_at(TARGET + Vector2(-12.0, 4.0)))
		await _wait(1.5)
		var aged: Array = [near_burn[4], far_burn[4], living.left, combat._traps[0][3], near_summon.seconds_left, far_summon.seconds_left]
		_clear_logs()
		_react(ids[0], reaction, order)
		_check_fired(group, reaction)
		_check(group, "l'area a terra vicina riparte con la durata piena (%s s), quella lontana no" % _num(near_burn[9]), _near(near_burn[4], near_burn[9]) and _near(far_burn[4], aged[1]) and aged[0] < near_burn[9] - 1.0, "vicina %.2f (era %.2f), lontana %.2f" % [near_burn[4], aged[0], far_burn[4]])
		_check(group, "l'area che cresce riparte da capo (%s s)" % _num(living.total), _near(living.left, living.total) and aged[2] < living.total - 1.0, "%.2f (era %.2f)" % [living.left, aged[2]])
		_check(group, "la trappola vicina riparte (%s s)" % _num(trap_move.duration), combat._traps.size() == 1 and _near(combat._traps[0][3], trap_move.duration) and aged[3] < trap_move.duration - 1.0, "%.2f (era %.2f)" % [combat._traps[0][3] if not combat._traps.is_empty() else -1.0, aged[3]])
		_check(group, "l'evocazione vicina riparte (%s s), quella lontana no" % _num(summon_move.duration), _near(near_summon.seconds_left, summon_move.duration) and _near(far_summon.seconds_left, aged[5]) and aged[4] < summon_move.duration - 1.0, "vicina %.2f (era %.2f), lontana %.2f" % [near_summon.seconds_left, aged[4], far_summon.seconds_left])
		var renewed: int = _areas.filter(func(area: Array) -> bool: return (area[0] as Vector2).distance_to(_at(TARGET)) < live.renew_radius + 1.5).size()
		_check(group, "si vede: l'onda attorno a lui (raggio %s) e le aree rinnovate" % _num(live.renew_radius), _shown.size() == 1 and _near(_shown[0][3], live.renew_radius) and renewed == 2, "%d onde, %d aree" % [_shown.size(), renewed])
		summons.clear()
		combat._traps.clear()
		combat._living.clear()


# --- Affilatura ----------------------------------------------------------------------

func _test_affilatura() -> void:
	var reaction: ReactionData = _reaction("Affilatura")
	var live: ReactionData = _live(reaction)
	var full: float = time_system.config.focus_cost_per_technique
	var cheap: float = full * (1.0 - live.focus_discount_share)
	for order: int in 2:
		var group: String = "Affilatura%s" % _order_text(reaction, order)
		await _clear()
		var ids: PackedInt32Array = _place(STATIC, [_at(TARGET)])
		_clear_logs()
		_check(group, "prima una tecnica costa %s Focus (anche per la ruota)" % _num(full), _near(time_system.focus_cost(), full) and _near(wheel._cost(), full), "%.2f / %.2f" % [time_system.focus_cost(), wheel._cost()])
		_react(ids[0], reaction, order)
		_check_fired(group, reaction)
		_check(group, "per %s s le tecniche costano il %d%% in meno: %s (lo sa anche la ruota)" % [_num(live.focus_discount_seconds), roundi(live.focus_discount_share * 100.0), _num(cheap)], _near(time_system.focus_cost(), cheap) and _near(wheel._cost(), cheap) and _costs.size() == 1 and _near(_costs[0], cheap), "%.2f / %.2f" % [time_system.focus_cost(), wheel._cost()])
		# Nel Focus il tempo di gioco va piano: lo sconto dura di più in secondi
		# veri (coda vuota: chiudere il Focus non fa partire una raffica).
		var left: float = time_system.focus_discount_left()
		time_system._set_focus_active(true)
		await _wait(1.0)
		var spent: float = left - time_system.focus_discount_left()
		time_system._set_focus_active(false)
		_check(group, "nel Focus lo sconto scorre col tempo di gioco (in 1 s vero ne passano %.2f)" % spent, spent > 0.0 and spent < 0.3, "")
		# In coda con lo sconto: si paga meno, e se torna indietro si riprende quello.
		time_system.on_focus_granted(time_system.config.focus_max)
		var focus_full: float = time_system.focus
		time_system.on_technique_queued()
		time_system.on_technique_queue_changed(PackedInt32Array([0]))
		_check(group, "una tecnica messa in coda adesso costa %s" % _num(cheap), _near(focus_full - time_system.focus, cheap), "Focus da %.2f a %.2f" % [focus_full, time_system.focus])
		await _wait(time_system.focus_discount_left() + 0.3)
		_check(group, "finito lo sconto si torna a %s (anche la ruota)" % _num(full), _near(time_system.focus_cost(), full) and _near(wheel._cost(), full) and _costs.size() == 2 and _near(_costs[1], full), "%.2f / %.2f" % [time_system.focus_cost(), wheel._cost()])
		var before_back: float = time_system.focus
		time_system.on_technique_unqueued()
		time_system.on_technique_queue_changed(PackedInt32Array())
		_check(group, "la tecnica tolta dalla coda dopo restituisce quello che era costata (%s, non %s)" % [_num(cheap), _num(full)], _near(time_system.focus - before_back, cheap), "Focus da %.2f a %.2f" % [before_back, time_system.focus])
		var at_full: float = time_system.focus
		time_system.on_technique_queued()
		time_system.on_technique_queue_changed(PackedInt32Array([0]))
		time_system.on_technique_unqueued()
		time_system.on_technique_queue_changed(PackedInt32Array())
		_check(group, "senza sconto si paga e si riprende %s" % _num(full), _near(time_system.focus, at_full), "%.2f" % time_system.focus)


# --- Calamita ------------------------------------------------------------------------

func _test_calamita() -> void:
	var reaction: ReactionData = _reaction("Calamita")
	var live: ReactionData = _live(reaction)
	for order: int in 2:
		var group: String = "Calamita%s" % _order_text(reaction, order)
		await _clear()
		var ids: PackedInt32Array = _place(STATIC, [_at(TARGET), _at(TARGET + Vector2(0.0, -8.0))])
		_clear_logs()
		_react(ids[0], reaction, order)
		_check_fired(group, reaction)
		await _frames(2)
		var last: Array = _magnets.back() if not _magnets.is_empty() else [PackedVector2Array(), PackedFloat32Array()]
		_check(group, "diventa un magnete per %s s (raggio %s), lui solo" % [_num(live.magnet_seconds), _num(live.magnet_radius)], horde.magnet_left_of(ids[0]) > live.magnet_seconds - 0.5 and is_zero_approx(horde.magnet_left_of(ids[1])) and (last[0] as PackedVector2Array).size() == 1 and _near(last[1][0], live.magnet_radius), "%.2f s, %d magneti" % [horde.magnet_left_of(ids[0]), (last[0] as PackedVector2Array).size()])
		# Un proiettile che senza magnete gli passerebbe accanto (a 1,5).
		var before: PackedFloat32Array = _hps(ids)
		_shoot()
		await _wait(1.2)
		_check(group, "un proiettile che gli passava accanto curva su di lui e lo colpisce", _near(_lost(ids, before)[0], 5.0) and projectiles._active == 0, "persi %s, %d proiettili in volo" % [str(_lost(ids, before)), projectiles._active])
		await _wait(horde.magnet_left_of(ids[0]) + 0.3)
		last = _magnets.back()
		_check(group, "dopo %s s non è più un magnete (l'orda lo dice una volta, con gli elenchi vuoti)" % _num(live.magnet_seconds), is_zero_approx(horde.magnet_left_of(ids[0])) and (last[0] as PackedVector2Array).is_empty() and not horde._magnets_on, "")
		before = _hps(ids)
		_shoot()
		await _wait(1.2)
		_check(group, "senza magnete lo stesso proiettile gli passa accanto", is_zero_approx(_lost(ids, before)[0]), "persi %s" % str(_lost(ids, before)))
	# Un magnete che muore smette subito.
	var group_dead: String = "Calamita, il magnete muore"
	await _clear()
	var one: PackedInt32Array = _place(STATIC, [_at(TARGET)])
	_react(one[0], reaction, 0)
	await _frames(2)
	_kill([one[0]])
	await _frames(3)
	_check(group_dead, "i proiettili non hanno più magneti", projectiles._magnet_pos.is_empty() and not horde._magnets_on, "%d" % projectiles._magnet_pos.size())


# --- Il tempo a frame ------------------------------------------------------------------

# 300 nemici in 7 gruppi, uno per reazione: il segno, poi il colpo di lancio
# su tutti e 7 insieme. Si misura quanto costa quel colpo, e poi quanto
# costano a ogni frame le cose che le reazioni lasciano (magneti con i
# proiettili in volo, fiori, zone, tecniche che tornano, sconto).
func _test_time() -> void:
	var group: String = "Tempo a frame"
	await _clear()
	var t: Vector2 = horde._tamer_pos
	var centers: Array[Vector2] = []
	var per_group: int = ceili(float(PERF_ENEMIES) / REACTIONS.size())
	var points: Array[Vector2] = []
	for g: int in REACTIONS.size():
		var center: Vector2 = t + Vector2.from_angle(TAU * g / REACTIONS.size()) * 9.0
		centers.append(center)
		for k: int in per_group:
			points.append(center + Vector2.from_angle(2.39996323 * k) * 2.2 * sqrt((k + 0.5) / per_group))
	points.resize(PERF_ENEMIES)
	_place(STATIC, points)
	for g: int in REACTIONS.size():
		var reaction: ReactionData = _reaction(REACTIONS[g][0])
		horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, centers[g], centers[g], 2.8, AttackInfo.new(0.0, reaction.element_a, false))
	_clear_logs()
	var start: int = Time.get_ticks_usec()
	for g: int in REACTIONS.size():
		var reaction: ReactionData = _reaction(REACTIONS[g][0])
		var launch: AttackInfo = AttackInfo.new(1.0, reaction.element_b, false)
		launch.can_react = true
		launch.source = SOURCE
		horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, centers[g], centers[g], 2.8, launch)
	var trigger_ms: float = (Time.get_ticks_usec() - start) / 1000.0
	var reacted: int = 0
	for fired: Array in _fired:
		reacted += (fired[1] as PackedVector2Array).size()
	print("  il colpo che fa scattare le 7 reazioni su %d nemici: %.2f ms" % [reacted, trigger_ms])
	_check(group, "con %d nemici le 7 reazioni scattano insieme (%d nemici reagiscono) in meno di %d ms" % [horde._count, reacted, int(PERF_MAX_TRIGGER_MS)], horde._count >= PERF_ENEMIES and _fired.size() == REACTIONS.size() and reacted >= PERF_ENEMIES - 10 and trigger_ms < PERF_MAX_TRIGGER_MS, "%d reazioni, %.2f ms" % [_fired.size(), trigger_ms])
	await _frames(2)
	for k: int in PERF_SHOTS:
		projectiles.on_base_attack_fired(t + Vector2.from_angle(TAU * k / PERF_SHOTS) * 1.0, Vector2.from_angle(TAU * k / PERF_SHOTS), AttackInfo.new(0.0, null, false), false, 100.0, 0, 0.0)
	var magnets: int = projectiles._magnet_pos.size()
	# A blocchi alternati: l'orda con quello che le reazioni lasciano, e l'orda
	# da sola (il tempo di gioco non scorre): vale il blocco migliore di ognuno.
	var with_ms: float = INF
	var without_ms: float = INF
	for block: int in PERF_BLOCKS:
		start = Time.get_ticks_usec()
		for k: int in PERF_ROUNDS:
			_frame_work()
		with_ms = minf(with_ms, (Time.get_ticks_usec() - start) / 1000.0 / PERF_ROUNDS)
		start = Time.get_ticks_usec()
		for k: int in PERF_ROUNDS:
			horde._update_enemies(0.0)
		without_ms = minf(without_ms, (Time.get_ticks_usec() - start) / 1000.0 / PERF_ROUNDS)
	print("  a ogni frame: %.3f ms con %d magneti, %d proiettili, %d fiori, %d tecniche che tornano; %.3f ms senza" % [with_ms, magnets, projectiles._active, pickups.flower_positions().size(), combat._echoes.size(), without_ms])
	_check(group, "a ogni frame costano meno di %.1f ms in più (%d magneti, %d proiettili in volo)" % [PERF_MAX_EXTRA_MS, magnets, projectiles._active], magnets >= 30 and projectiles._active >= PERF_SHOTS - 5 and with_ms - without_ms < PERF_MAX_EXTRA_MS, "%.3f ms con, %.3f senza" % [with_ms, without_ms])


# Il lavoro di un frame dell'orda e dei pezzi di M33b (tempo di gioco fermo).
func _frame_work() -> void:
	horde._update_enemies(0.0)
	horde._update_magnets(0.0)
	for i: int in projectiles._active:
		if not projectiles._magnet_pos.is_empty():
			projectiles._steer_to_magnet(i, 0.0)
	combat._update_m33b(0.0)
	pickups._update_flowers(0.0)
	time_system._update_discount(0.0)


# --- Le pose -----------------------------------------------------------------------

func _play_pose() -> void:
	await _wait_ready()
	var entry: Array = REACTIONS[_pose - 1]
	var reaction: ReactionData = _reaction(entry[0])
	_label.text = "%s (%s + %s): %s" % [reaction.display_name, reaction.element_a.display_name, reaction.element_b.display_name, reaction.description]
	var center: Vector2 = _at(Vector2(0.0, -5.0))
	while true:
		await _clear(false)
		var points: Array[Vector2] = [center]
		for k: int in 6:
			points.append(center + Vector2.from_angle(TAU * k / 6.0) * 1.3)
		points.append(center + Vector2(4.5, 0.0))
		points.append(center + Vector2(-4.5, 0.0))
		var ids: PackedInt32Array = _place(STATIC, points)
		if reaction.display_name == "Rigoglio":
			_add_burn(center + Vector2(3.0, 2.0), 1.2, 2.0)
		horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, center, center, 1.6, AttackInfo.new(0.0, reaction.element_a, false))
		await _wait(0.4)
		_launch(TechniqueData.Shape.CIRCLE, center, center, 1.6, reaction.element_b, 1.0)
		if reaction.display_name == "Affilatura":
			_label.text = "%s: una tecnica costa %s Focus invece di %s" % [reaction.display_name, _num(time_system.focus_cost()), _num(time_system.config.focus_cost_per_technique)]
		if reaction.display_name == "Filone":
			await _wait(0.8)
			_kill([ids[1], ids[2], ids[7]])
		if reaction.display_name == "Calamita":
			for k: int in 8:
				var from: Vector2 = _at(Vector2(-6.0, -5.0 - 1.8 + 0.45 * k))
				projectiles.on_base_attack_fired(from, Vector2.RIGHT, AttackInfo.new(1.0, null, false), false, 12.0, 0, 0.0)
				await _wait(0.2)
		await _wait(POSE_SECONDS)


# --- Aiuti -----------------------------------------------------------------------

# La copia della run della reazione (quella che usano l'orda e i sistemi).
func _live(reaction: ReactionData) -> ReactionData:
	return horde._reactions[type_chart.reactions.find(reaction)]


func _react(i: int, reaction: ReactionData, order: int) -> void:
	_mark(i, reaction.element_a if order == 0 else reaction.element_b)
	var attack: AttackInfo = AttackInfo.new(0.0, reaction.element_b if order == 0 else reaction.element_a, false)
	attack.can_react = true
	attack.source = SOURCE
	attack.single_target = true
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, horde._pos[i], horde._pos[i], ONE_RADIUS, attack)


func _mark(i: int, element: TypeData) -> void:
	var attack: AttackInfo = AttackInfo.new(0.0, element, false)
	attack.single_target = true
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, horde._pos[i], horde._pos[i], ONE_RADIUS, attack)


# Il colpo di lancio di una tecnica (senza tecnica vera: autore SOURCE), che
# non manda a terra.
func _launch(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, element: TypeData, damage: float) -> void:
	var attack: AttackInfo = AttackInfo.new(damage, element, false)
	attack.can_react = true
	attack.source = SOURCE
	horde.on_area_damage_requested(shape, a, b, size, attack)


func _kill(ids: Array) -> void:
	for i: int in ids:
		var kill: AttackInfo = AttackInfo.new(KILL_DAMAGE, null, false)
		kill.leaves_mark = false
		kill.single_target = true
		kill.source = SOURCE
		horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, horde._pos[i], horde._pos[i], ONE_RADIUS, kill)


# Un proiettile del mostro SOURCE da sinistra verso destra, che passa a 1,5
# dal nemico in TARGET.
func _shoot() -> void:
	var attack: AttackInfo = AttackInfo.new(5.0, null, false)
	attack.leaves_mark = false
	attack.source = SOURCE
	projectiles.on_base_attack_fired(_at(TARGET + Vector2(-5.0, 1.5)), Vector2.RIGHT, attack, false, 10.0, 0, 0.0)


# Un colpo che non fa niente (per le aree e le trappole del Rigoglio).
func _quiet() -> AttackInfo:
	var attack: AttackInfo = AttackInfo.new(0.0, null, false)
	attack.leaves_mark = false
	return attack


func _add_burn(center: Vector2, radius: float, seconds: float) -> Array:
	var burn: Array = [center, center, radius, _quiet(), seconds, 0.0, _elements["Natura"], TechniqueData.Shape.CIRCLE, CombatSystem.BURN_TICK]
	combat._add_burn(burn, TechniqueData.Vfx.AUTO)
	return burn


func _living_move(element: TypeData, seconds: float) -> TechniqueData:
	var move: TechniqueData = TechniqueData.new()
	move.type = element
	move.duration = seconds
	move.area_growth = 0.5
	return move


func _trap_move(element: TypeData, seconds: float) -> TechniqueData:
	var move: TechniqueData = TechniqueData.new()
	move.type = element
	move.duration = seconds
	return move


func _summon(home: Vector2) -> SummonSystem.SummonGroup:
	var attack: AttackInfo = AttackInfo.new(0.0, summon_move.type, false)
	attack.leaves_mark = false
	summons.on_summon_requested(summon_move, attack, SOURCE, home, home, 0.5)
	return summons._groups.back()


func _check_fired(group: String, reaction: ReactionData) -> void:
	var ok: bool = _fired.size() == 1 and (_fired[0][0] as ReactionData).display_name == reaction.display_name and _fired[0][2] == SOURCE
	_check(group, "scatta %s, una volta, dell'autore della tecnica" % reaction.display_name, ok, str(_fired.map(func(f: Array) -> String: return (f[0] as ReactionData).display_name)))


func _clear_logs() -> void:
	_fired.clear()
	_echoed.clear()
	_shown.clear()
	_areas.clear()
	_zones.clear()
	_magnets.clear()
	_costs.clear()


func _reaction(display_name: String) -> ReactionData:
	for reaction: ReactionData in type_chart.reactions:
		if reaction.display_name == display_name:
			return reaction
	push_error("Reazione %s non trovata nella tabella." % display_name)
	return null


func _order_text(reaction: ReactionData, order: int) -> String:
	var first: TypeData = reaction.element_a if order == 0 else reaction.element_b
	var second: TypeData = reaction.element_b if order == 0 else reaction.element_a
	return " (segno di %s, tecnica di %s)" % [first.display_name, second.display_name]


func _mark_text(i: int) -> String:
	var mark: int = horde._mark[i]
	for element: TypeData in type_chart.elements():
		if horde._type_index[element] == mark:
			return "segno di %s" % element.display_name
	return "nessun segno"


# Il posto negli array del nemico vivo in point (i posti cambiano quando
# qualcuno muore).
func _index_at(point: Vector2) -> int:
	for i: int in horde._count:
		if horde._hp[i] > 0.0 and horde._pos[i].distance_to(point) <= 0.01:
			return i
	push_error("Nessun nemico in %s." % str(point))
	return 0


func _at(offset: Vector2) -> Vector2:
	return horde._tamer_pos + offset


func _place(kind: int, points: Array[Vector2]) -> PackedInt32Array:
	var first: int = horde._count
	horde.spawn(points.size(), kind)
	var ids: PackedInt32Array = PackedInt32Array()
	for k: int in points.size():
		horde._pos[first + k] = points[k]
		ids.append(first + k)
	return ids


# Toglie tutti i nemici, i fiori, i proiettili e quello che le reazioni hanno
# lasciato, e aspetta che le aree del combattimento siano finite.
func _clear(checked: bool = true) -> void:
	var waited: int = 0
	while (not combat._burns.is_empty() or not combat._echoes.is_empty() or not combat._xp_zones.is_empty()) and waited < 900:
		await _frames(1)
		waited += 1
	var tamer: Vector2 = horde._tamer_pos
	var kill: AttackInfo = AttackInfo.new(KILL_DAMAGE, null, false)
	kill.leaves_mark = false
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, tamer, tamer, 1000.0, kill)
	while not pickups.flower_positions().is_empty():
		pickups._remove_flower(0)
	while projectiles._active > 0:
		projectiles._release(0)
	await _frames(3)
	if checked:
		_check("Pulizia", "nessun nemico, area, fiore, magnete o proiettile rimasto", horde._count == 0 and combat._burns.is_empty() and pickups.flower_positions().is_empty() and not horde._magnets_on and projectiles._active == 0, "%d nemici, %d aree" % [horde._count, combat._burns.size()])


func _hps(ids: PackedInt32Array) -> PackedFloat32Array:
	var hp: PackedFloat32Array = PackedFloat32Array()
	for i: int in ids:
		hp.append(horde._hp[i])
	return hp


func _lost(ids: PackedInt32Array, before: PackedFloat32Array) -> PackedFloat32Array:
	var lost: PackedFloat32Array = PackedFloat32Array()
	for k: int in ids.size():
		lost.append(snappedf(before[k] - horde._hp[ids[k]], 0.0001))
	return lost


func _num(value: float) -> String:
	return str(snappedf(value, 0.01))


func _wait_ready() -> void:
	var waited: int = 0
	while horde._spawn_outline.is_empty() and waited < 300:
		await _frames(1)
		waited += 1


func _wait(seconds: float) -> void:
	var end: float = _time + seconds
	while _time < end:
		await get_tree().process_frame


func _frames(count: int) -> void:
	for n: int in count:
		await get_tree().process_frame


func _near(value: float, expected: float) -> bool:
	return absf(value - expected) <= TOLERANCE * maxf(absf(expected), 1.0)


func _check(group: String, what: String, ok: bool, detail: String) -> void:
	_checks += 1
	print("  [%s] %s: %s (%s)" % ["ok" if ok else "NO", group, what, detail])
	if not ok:
		_failures.append("%s: %s (%s)" % [group, what, detail])


func _finish() -> void:
	var title: String = "Reazioni (sistemi)"
	if _failures.is_empty():
		print("%s: tutto come previsto (%d controlli)." % [title, _checks])
		_label.text = "%s: tutto come previsto (%d controlli)." % [title, _checks]
	else:
		print("%s: qualcosa non va (%d controlli su %d):" % [title, _failures.size(), _checks])
		for line: String in _failures:
			print("  - " + line)
		_label.text = "%s: %d controlli non vanno (vedi Output)" % [title, _failures.size()]
	if _quit_at_end:
		get_tree().quit()
