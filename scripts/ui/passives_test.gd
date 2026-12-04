extends CanvasLayer
## Scena di prova del passo 23: le 16 passive dello stadio 1 delle 8 linee.
## Mette in squadra tre mostri alla volta (tre gruppi, uno dopo l'altro: la
## scena si ricarica da sola col gruppo successivo; Tab salta al prossimo; da
## riga di comando -- --group=2 fa solo quel gruppo). Per ogni passiva dei tre
## mostri la sceglie da codice (set_passive della Squadra) e misura l'effetto
## senza e con, scrivendo ogni controllo nel pannello Output:
## "[ok]" oppure "[NO]". Alla fine: "Passive: tutto come previsto" oppure
## l'elenco di cosa non va. Con -- --quit-at-end si chiude da sola.
##
## Per i danni presi dai nemici usa dei colpi di prova piccolissimi chiesti
## all'orda (come farebbe il combattimento) e legge i numeri del danno che
## l'orda manda col segnale enemies_hit: due colpi di prova nello stesso
## frame, prima e dopo uno stato, dicono di quanto è cambiato il danno preso.
## Non legge i dati dell'orda.
## Dal passo M4 (quattro posti) a inizio run un mostro ha le firme del suo
## stadio 1 più le mosse d'inizio: la prova sceglie le mosse d'inizio
## (set_start_moves) che con le firme fanno le 2 tecniche dello stadio 1 di
## prima (OLD_STAGE_ONE), quelle con cui le 16 passive sono state pensate;
## "la tecnica numero 0 o 1" (_slot_of) è quella di quell'elenco.

## Le 2 tecniche dello stadio 1 di prima del passo M4, per linea, in ordine.
const OLD_STAGE_ONE: Dictionary = {
	"res://data/monsters/furetto_mascherato.tres": ["res://data/moves/fire/blaze_trail.tres", "res://data/moves/signatures/riposte.tres"],
	"res://data/monsters/medusa_ciclope.tres": ["res://data/moves/signatures/transfix.tres", "res://data/moves/water/bubble_guard.tres"],
	"res://data/monsters/talpa_geode.tres": ["res://data/moves/signatures/fault_line.tres", "res://data/moves/earth/boulder_toss.tres"],
	"res://data/monsters/lumaca_felce.tres": ["res://data/moves/air/second_wind.tres", "res://data/moves/signatures/unfurl.tres"],
	"res://data/monsters/colibri_vortice.tres": ["res://data/moves/body/feather_dart.tres", "res://data/moves/signatures/wing_frenzy.tres"],
	"res://data/monsters/lemure.tres": ["res://data/moves/lightning/skybolt.tres", "res://data/moves/lightning/forked_lightning.tres"],
	"res://data/monsters/tartaruga_cyborg.tres": ["res://data/moves/signatures/bear_trap.tres", "res://data/moves/signatures/clamp_down.tres"],
	"res://data/monsters/tasso_occhi.tres": ["res://data/moves/signatures/third_eye.tres", "res://data/moves/body/chomp.tres"],
}
## Danno dei colpi di prova: abbastanza piccolo da non uccidere e da
## riconoscerlo fra i numeri del danno (tutti gli altri colpi fanno di più).
const PROBE_DAMAGE: float = 0.001
const PROBE_LIMIT: float = 0.01
## Tolleranza relativa sui danni e sulle durate (secondi di gioco).
const DAMAGE_TOLERANCE: float = 0.01
const TIME_TOLERANCE: float = 0.3
## Le prove sui danni presi: cerchio interno (lo stato) ed esterno (i colpi di
## prova), attorno al domatore, dove si ammassano i nemici.
const INNER_RADIUS: float = 2.0
const OUTER_RADIUS: float = 6.0
## Quanto lontano mettere le tagliole della prova del massimo (nessun nemico).
const FAR_AWAY: Vector2 = Vector2(400.0, 400.0)
## Per quanti secondi di gioco aspettare al massimo una ricarica o una batteria.
const WAIT_LIMIT: float = 30.0

static var _group: int = 0
static var _single: bool = false
static var _quit_at_end: bool = false
static var _args_read: bool = false
static var _failures: PackedStringArray = PackedStringArray()
static var _tested: PackedStringArray = PackedStringArray()

## Le 8 linee a gruppi di tre, uno dopo l'altro.
@export var squads: Array[MonsterData] = []
@export var squad: Squad
@export var horde: Horde
@export var combat: CombatSystem
@export var tamer: Tamer
## Ogni quanti secondi arrivano altri nemici, e quanti; solo se in tutto sono
## meno di max_enemies.
@export var spawn_every: float = 2.0
@export var spawn_amount: int = 30
@export var max_enemies: int = 150
## Per quanti secondi di gioco si guarda un effetto che si ripete.
@export var measure_seconds: float = 8.0

var _monsters: Array[MonsterData] = []
var _techniques: Array[TechniqueData] = []  # quelle in campo, dalla squadra
var _owner_slots: PackedInt32Array = PackedInt32Array()
var _cooldowns: PackedFloat32Array = PackedFloat32Array()
var _positions: PackedVector2Array = PackedVector2Array()
var _tamer_pos: Vector2 = Vector2.ZERO
var _enemy_count: int = 0
var _time: float = 0.0
var _spawn_left: float = 0.0
var _label: Label
var _current: String = ""
var _enemy_radius: float = 0.4

# Quello che si registra mentre si prova.
var _launch_attacks: Dictionary = {}  # slot -> l'ultimo colpo di lancio
var _launch_cooldowns: Dictionary = {}  # slot -> ricarica appena lanciata
var _empowered: Array = []  # [slot, moltiplicatore]
var _tech_ticks: Dictionary = {}  # id del colpo -> [primo, ultimo, forma, a, b, tecnica]
var _watched: Dictionary = {}  # id del colpo -> [posato, ultimo scatto]
var _base_areas: Array = []  # [frame, tempo, forma, a, b, misura, colpo]
var _shots: Array = []  # [tempo, danno, elemento, gittata, rimbalzi, distanza del bersaglio, colpo]
var _trails: Array = []  # [tempo, colpo, secondi]
var _grounds: Array = []  # [tempo, forma, a, b, misura, colpo, scatto, secondi]
var _pulses: Array = []  # [tempo, nemici vicino al domatore]
var _pulse_watch: PassiveData
var _pulse_monster: int = -1
var _battery: Vector2i = Vector2i(-1, -1)
var _fills: int = 0
var _focus_gifts: Array = []  # [tempo, quanto]
var _traps_max: int = 0
var _probing: bool = false
var _probe_entries: Array = []  # [posizione, danno]


func _ready() -> void:
	if not _args_read:
		_args_read = true
		for arg: String in OS.get_cmdline_user_args():
			if arg.begins_with("--group="):
				_group = maxi(arg.trim_prefix("--group=").to_int() - 1, 0)
				_single = true
			elif arg == "--quit-at-end":
				_quit_at_end = true
	var groups: int = maxi(int(squads.size() / 3.0), 1)
	_group = _group % groups
	for k: int in 3:
		var data: MonsterData = squads[_group * 3 + k]
		_monsters.append(data)
		# Le mosse d'inizio: quelle di prima che non sono firme.
		var start: Array[TechniqueData] = []
		for move: TechniqueData in _old_moves(k):
			if not data.signature_moves_at(0).has(move):
				start.append(move)
		squad.set_start_moves(k, start)
	if not horde.enemy_types.is_empty():
		_enemy_radius = horde.enemy_types[0].radius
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
	squad.techniques_ready.connect(_on_techniques_ready)
	squad.technique_cooldowns_changed.connect(func(remaining: PackedFloat32Array) -> void: _cooldowns = remaining)
	squad.monster_positions_changed.connect(func(positions: PackedVector2Array) -> void: _positions = positions)
	squad.technique_launched.connect(_on_technique_launched)
	squad.technique_empowered.connect(func(slot: int, multiplier: float) -> void: _empowered.append([slot, multiplier]))
	squad.base_area_attack_fired.connect(_on_base_area_attack_fired)
	squad.base_attack_fired.connect(_on_base_attack_fired)
	squad.trail_dropped.connect(_on_trail_dropped)
	squad.ground_area_dropped.connect(_on_ground_area_dropped)
	squad.battery_changed.connect(func(_monster: int, charge: int, capacity: int) -> void: _battery = Vector2i(charge, capacity))
	squad.battery_filled.connect(func(_monster: int) -> void: _fills += 1)
	squad.focus_granted.connect(func(amount: float) -> void: _focus_gifts.append([_time, amount]))
	combat.area_damage_requested.connect(_on_area_damage_requested)
	combat.traps_changed.connect(func(count: int) -> void: _traps_max = maxi(_traps_max, count))
	horde.enemy_count_changed.connect(func(count: int) -> void: _enemy_count = count)
	horde.enemies_hit.connect(_on_enemies_hit)
	tamer.position_changed.connect(func(p: Vector3) -> void: _tamer_pos = Vector2(p.x, p.z))
	# Nessuna passiva scelta: le mette la prova, una alla volta.
	squad.on_squad_chosen(_monsters)
	horde.spawn(spawn_amount * 2)
	_spawn_left = spawn_every
	var names: PackedStringArray = PackedStringArray()
	for data: MonsterData in _monsters:
		names.append(data.name_at(0))
	print("Passive: gruppo %d di %d: %s." % [_group + 1, groups, ", ".join(names)])
	_run.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key != null and key.pressed and not key.echo and key.physical_keycode == KEY_TAB:
		_group += 1
		_single = true
		get_tree().reload_current_scene()


func _process(delta: float) -> void:
	_time += delta
	_spawn_left -= delta
	if _spawn_left <= 0.0:
		_spawn_left = spawn_every
		if _enemy_count < max_enemies:
			horde.spawn(spawn_amount)
	_label.text = "Prova delle passive, gruppo %d\n%s\nNemici: %d" % [_group + 1, _current, _enemy_count]


# --- Il giro delle prove --------------------------------------------------------

func _run() -> void:
	# Un attimo perché i nemici arrivino attorno al domatore.
	await _wait(4.0)
	for m: int in 3:
		for passive: PassiveData in _monsters[m].passives_at(0):
			_current = "%s: %s" % [_monsters[m].name_at(0), passive.display_name]
			print("%s (%s)" % [_current, PassiveData.Effect.keys()[passive.effect]])
			await _test_passive(m, passive)
			squad.set_passive(m, null)
			_tested.append(passive.display_name)
	# Alla fine ognuno con la sua prima passiva, per vederla nell'HUD.
	for m: int in 3:
		var options: Array[PassiveData] = _monsters[m].passives_at(0)
		if not options.is_empty():
			squad.set_passive(m, options[0])
	_current = "gruppo finito"
	var groups: int = maxi(int(squads.size() / 3.0), 1)
	if not _single and _group + 1 < groups:
		await _wait(1.0)
		_group += 1
		get_tree().reload_current_scene()
		return
	_report()


func _report() -> void:
	print("")
	# Il terzo gruppo ripete un mostro: le sue passive si contano una volta.
	var unique: PackedStringArray = PackedStringArray()
	for passive_name: String in _tested:
		if not unique.has(passive_name):
			unique.append(passive_name)
	if _failures.is_empty():
		print("Passive: tutto come previsto (%d passive provate: %s)." % [unique.size(), ", ".join(unique)])
	else:
		print("Passive: qualcosa non va (%d controlli):" % _failures.size())
		for line: String in _failures:
			print("  - " + line)
	_current = "finito: %s" % ("tutto come previsto" if _failures.is_empty() else "%d problemi" % _failures.size())
	if _quit_at_end:
		get_tree().quit()


func _test_passive(m: int, p: PassiveData) -> void:
	match p.effect:
		PassiveData.Effect.DUELIST:
			await _test_duelist(m, p)
		PassiveData.Effect.FIRE_STEPS:
			await _test_fire_steps(m, p)
		PassiveData.Effect.STUNNED_TAKE_MORE:
			await _test_stunned(m, p)
		PassiveData.Effect.CROWD_PULSE:
			await _test_crowd_pulse(m, p)
		PassiveData.Effect.CLUSTER_SPIKES:
			await _test_cluster(m, p)
		PassiveData.Effect.LOOSE_GROUND:
			await _test_loose_ground(m, p)
		PassiveData.Effect.WEAKENING_THORNS:
			await _test_thorns(m, p)
		PassiveData.Effect.LONG_TRAIL:
			await _test_long_trail(m, p)
		PassiveData.Effect.FAR_AIM:
			await _test_far_aim(m, p)
		PassiveData.Effect.PREY:
			await _test_prey(m, p)
		PassiveData.Effect.EXTRA_BOUNCE:
			await _test_extra_bounce(m, p)
		PassiveData.Effect.HIGH_VOLTAGE:
			await _test_high_voltage(m, p)
		PassiveData.Effect.MORE_TRAPS:
			await _test_more_traps(m, p)
		PassiveData.Effect.SPIKED_SHELL:
			await _test_spiked_shell(m, p)
		PassiveData.Effect.HUNGER:
			await _test_hunger(m, p)
		PassiveData.Effect.THRILL:
			await _test_thrill(m, p)
		_:
			_check(p, "effetto", false, "nessuna prova per questo effetto")


# --- Le prove, una per passiva --------------------------------------------------

# Duellista: la tecnica del furetto prima della raffica fa più danno; seconda
# della raffica, o senza la passiva, no.
func _test_duelist(m: int, p: PassiveData) -> void:
	var first: int = _slot_of(m, 0)
	var second: int = _slot_of(m, 1)
	var other: int = _other_damage_slot(m)
	squad.set_passive(m, p)
	await _wait_ready([first, other])
	var round_a: Dictionary = await _focus_round([first, other])
	_check_damage(p, "prima della raffica, con la passiva", round_a, first, _techniques[first].damage * (1.0 + p.bonus))
	_check_damage(p, "la tecnica di un altro mostro, seconda", round_a, other, _techniques[other].damage)
	await _wait_ready([second, other])
	var round_b: Dictionary = await _focus_round([other, second])
	_check_damage(p, "la tecnica di un altro mostro, prima: niente bonus", round_b, other, _techniques[other].damage)
	_check_damage(p, "seconda della raffica: niente bonus", round_b, second, _techniques[second].damage)
	squad.set_passive(m, null)
	await _wait_ready([first, other])
	var round_c: Dictionary = await _focus_round([first, other])
	_check_damage(p, "prima della raffica, senza la passiva", round_c, first, _techniques[first].damage)


# Passo ardente: lo scatto verso il domatore lascia una scia di fuoco lungo il
# percorso. Dal passo M12 il fuoco a terra delle tecniche dura come senza la
# passiva (prima durava il doppio: Davide l'ha tolto il 2026-12-04).
func _test_fire_steps(m: int, p: PassiveData) -> void:
	var line_slot: int = _slot_of(m, 0)
	var land_slot: int = _slot_of(m, 1)
	for with: bool in [false, true]:
		squad.set_passive(m, p if with else null)
		var tag: String = "con la passiva" if with else "senza"
		var mult: float = 1.0
		for slot: int in [line_slot, land_slot]:
			var technique: TechniqueData = _techniques[slot]
			await _wait_ready([slot])
			var start: float = _time
			var origin: Vector2 = _positions[m]
			_cast(slot)
			await _wait(technique.duration * mult + 1.0)
			var lines: Array = _tick_spans(technique, start, TechniqueData.Shape.LINE)
			var circles: Array = _tick_spans(technique, start, TechniqueData.Shape.CIRCLE)
			var expected: float = technique.duration * mult
			if technique.effect == TechniqueData.Effect.DASH_AND_BURN:
				_check(p, "%s, %s: linea di fuoco per %.1f s" % [technique.display_name, tag, expected], lines.size() == 1 and _near_time(lines[0][0], expected), "trovate %s" % _spans_text(lines))
			else:
				_check(p, "%s, %s: zona in fiamme per %.1f s" % [technique.display_name, tag, expected], circles.size() == 1 and _near_time(circles[0][0], expected), "trovate %s" % _spans_text(circles))
				if with:
					var ok: bool = lines.size() == 1 and _near_time(lines[0][0], expected) and (lines[0][1] as Vector2).distance_to(origin) < 0.5
					_check(p, "%s, %s: scia di fuoco dal punto di partenza per %.1f s" % [technique.display_name, tag, expected], ok, "trovate %s" % _spans_text(lines))
				else:
					_check(p, "%s, %s: nessuna scia lungo il percorso" % [technique.display_name, tag], lines.is_empty(), "trovate %d" % lines.size())


# Veleno urticante: i nemici storditi prendono più danno da tutto.
func _test_stunned(m: int, p: PassiveData) -> void:
	for with: bool in [false, true]:
		squad.set_passive(m, p if with else null)
		# Che sia finito lo stordimento della prova di prima.
		await _wait(1.0)
		var center: Vector2 = _tamer_pos
		var stun: AttackInfo = AttackInfo.new(0.0, null, false)
		stun.leaves_mark = false
		stun.stun_seconds = 0.5
		var probe: AttackInfo = _probe_attack()
		var by_pos: Dictionary = await _measure([_area(center, OUTER_RADIUS, probe), _area(center, INNER_RADIUS, stun), _area(center, OUTER_RADIUS, probe)])
		_check_ratios(p, "storditi, %s" % ("con la passiva" if with else "senza"), by_pos, center, 1.0 + p.bonus if with else 1.0, 1.0, 0.8)


# Occhio vigile: con tanti nemici vicino al domatore la Pulsazione parte più spesso.
func _test_crowd_pulse(m: int, p: PassiveData) -> void:
	var data: MonsterData = _monsters[m]
	var interval: float = data.base_attack_interval / squad.stats_config.scale_multipliers[data.attack_speed]
	_pulse_monster = m
	_pulse_watch = p
	for with: bool in [false, true]:
		squad.set_passive(m, p if with else null)
		_pulses.clear()
		await _wait(measure_seconds)
		var ratios: PackedFloat32Array = PackedFloat32Array()
		var crowd: float = 0.0
		for k: int in _pulses.size() - 1:
			var expected: float = interval / (1.0 + p.bonus * _pulses[k][1]) if with else interval
			ratios.append((_pulses[k + 1][0] - _pulses[k][0]) / expected)
			crowd += _pulses[k][1]
		var median: float = _median(ratios)
		crowd /= maxf(ratios.size(), 1.0)
		var tag: String = "con la passiva" if with else "senza"
		_check(p, "%s: pausa fra due Pulsazioni come prevista" % tag, ratios.size() >= 3 and absf(median - 1.0) < 0.08, "%d pulsazioni, misurata/prevista mediana %.3f, in media %.1f nemici vicino al domatore, pausa senza passiva %.2f s" % [ratios.size() + 1, median, crowd, interval])
		if with:
			_check(p, "con la passiva: ci sono nemici vicino al domatore", crowd >= 1.0, "in media %.1f" % crowd)
	_pulse_monster = -1


# Spuntoni a grappolo: ogni every Spuntoni, l'ultimo spunta sotto count nemici.
func _test_cluster(m: int, p: PassiveData) -> void:
	for with: bool in [false, true]:
		squad.set_passive(m, p if with else null)
		var from: int = _base_areas.size()
		await _wait(measure_seconds + 4.0)
		var events: Array = _attack_events(m, from)
		var wrong: int = 0
		var multi: int = 0
		for k: int in events.size():
			var count: int = (events[k] as Array).size()
			var should_be_multi: bool = with and (k + 1) % p.every == 0
			if count > 1:
				multi += 1
				if not _distinct(events[k]):
					wrong += 1
			if should_be_multi != (count > 1) or (should_be_multi and count != p.count):
				wrong += 1
		var tag: String = "con la passiva" if with else "senza"
		_check(p, "%s: Spuntoni sotto %d nemici ogni %d" % [tag, p.count, p.every] if with else "%s: sempre sotto un nemico solo" % tag, events.size() >= p.every and wrong == 0, "%d Spuntoni, %d a grappolo, %d fuori posto" % [events.size(), multi, wrong])


# Terreno franoso: dove colpisce lo Spuntone resta terra che rallenta.
func _test_loose_ground(m: int, p: PassiveData) -> void:
	for with: bool in [false, true]:
		squad.set_passive(m, p if with else null)
		var from: int = _base_areas.size()
		var start: float = _time
		_grounds.clear()
		await _wait(measure_seconds)
		var spikes: Array = []
		for event: Array in _attack_events(m, from):
			spikes.append_array(event)
		var tag: String = "con la passiva" if with else "senza"
		if not with:
			_check(p, "senza: niente terra smossa", _grounds.is_empty() and spikes.size() >= 3, "%d Spuntoni, %d aree a terra" % [spikes.size(), _grounds.size()])
			continue
		var matched: int = 0
		var right_numbers: int = 0
		for ground: Array in _grounds:
			var attack: AttackInfo = ground[5]
			if attack.damage == 0.0 and not attack.leaves_mark and is_equal_approx(attack.slow_fraction, p.slow_fraction) and is_equal_approx(attack.slow_seconds, p.slow_seconds) and is_equal_approx(ground[6], p.interval) and is_equal_approx(ground[7], p.seconds):
				right_numbers += 1
			for spike: Array in spikes:
				if (spike[3] as Vector2).is_equal_approx(ground[2]) and is_equal_approx(spike[5], ground[4]):
					matched += 1
					break
		_check(p, "%s: una terra smossa per ogni Spuntone, grande come lo Spuntone" % tag, spikes.size() >= 3 and _grounds.size() >= spikes.size() - 1 and matched == _grounds.size(), "%d Spuntoni, %d aree, %d nello stesso posto" % [spikes.size(), _grounds.size(), matched])
		_check(p, "%s: senza danno, rallenta del %d%% per %.1f s" % [tag, int(p.slow_fraction * 100.0), p.seconds], right_numbers == _grounds.size(), "%d aree giuste su %d" % [right_numbers, _grounds.size()])
		# Il combattimento la tiene a terra quanto deve.
		var spans: PackedFloat32Array = _watched_spans(start, _time - p.seconds - 0.3)
		_check(p, "%s: la terra resta %.1f s" % [tag, p.seconds], not spans.is_empty() and _near_time(_median(spans), p.seconds), "durate misurate: mediana %.2f s su %d" % [_median(spans), spans.size()])


# Spine velenose: chi è punto dai rovi resta indebolito.
func _test_thorns(m: int, p: PassiveData) -> void:
	var sample: AttackInfo
	for with: bool in [false, true]:
		squad.set_passive(m, p if with else null)
		_trails.clear()
		await _wait(2.0)
		var right: int = 0
		for trail: Array in _trails:
			var attack: AttackInfo = trail[1]
			if with and is_equal_approx(attack.weaken_fraction, p.bonus) and is_equal_approx(attack.weaken_seconds, p.seconds):
				right += 1
				sample = attack
			elif not with and attack.weaken_fraction == 0.0 and attack.weaken_seconds == 0.0:
				right += 1
		var tag: String = "con la passiva" if with else "senza"
		_check(p, "%s: i rovi della scia %s" % [tag, "indeboliscono (-%d%% di danno al domatore per %.1f s)" % [int(p.bonus * 100.0), p.seconds] if with else "non indeboliscono"], _trails.size() >= 2 and right == _trails.size(), "%d pezzi di scia, %d giusti" % [_trails.size(), right])
	# L'orda: chi è punto è indebolito (fa meno danno al domatore) e non prende
	# più danno. Senza la passiva in campo (così nessuno è già indebolito), si
	# chiede all'orda un colpo uguale ai rovi.
	squad.set_passive(m, null)
	if sample == null:
		_check(p, "l'orda indebolisce chi è punto", false, "nessun pezzo di scia da usare")
		return
	# Aspetta che spariscano i rovi posati con la passiva e che passi l'indebolimento.
	await _wait(_monsters[m].base_trail_seconds + p.seconds + 0.5)
	var sting: AttackInfo = sample.with_damage(0.0)
	sting.leaves_mark = false
	var center: Vector2 = _tamer_pos
	var probe: AttackInfo = _probe_attack()
	var by_pos: Dictionary = await _measure([_area(center, OUTER_RADIUS, probe), _area(center, INNER_RADIUS, sting), _area(center, OUTER_RADIUS, probe)])
	_check_ratios(p, "chi è punto non prende più danno (l'indebolito di prima non c'è più)", by_pos, center, 1.0, 1.0, 0.8)
	# Chi è punto è indebolito, col danno al domatore che gli resta; chi è fuori no.
	var inside_ok: int = 0
	var inside_count: int = 0
	var outside_ok: int = 0
	for i: int in horde._count:
		if horde._hp[i] <= 0.0:
			continue
		var weakened: bool = horde.status_of(i) & Horde.STATUS_WEAKENED != 0
		if horde._pos[i].distance_to(center) < INNER_RADIUS + _enemy_radius - 0.05:
			inside_count += 1
			if weakened and is_equal_approx(horde._weaken_factor[i], 1.0 - p.bonus) and absf(horde._weaken_left[i] - p.seconds) < 0.5:
				inside_ok += 1
		elif horde._pos[i].distance_to(center) > INNER_RADIUS + _enemy_radius + 0.05 and not weakened:
			outside_ok += 1
	_check(p, "chi è punto resta indebolito: fa x%.2f di danno al domatore per %.1f s" % [1.0 - p.bonus, p.seconds], inside_count >= 3 and inside_ok >= 0.8 * inside_count and outside_ok >= 1, "dentro %d su %d, fuori non indeboliti %d" % [inside_ok, inside_count, outside_ok])


# Scia lunga: i rovi della scia durano il doppio.
func _test_long_trail(m: int, p: PassiveData) -> void:
	var base: float = _monsters[m].base_trail_seconds
	for with: bool in [false, true]:
		squad.set_passive(m, p if with else null)
		_trails.clear()
		var start: float = _time
		var expected: float = base * (p.multiplier if with else 1.0)
		await _wait(expected + 2.0)
		var right: int = 0
		for trail: Array in _trails:
			if is_equal_approx(trail[2], expected):
				right += 1
		var tag: String = "con la passiva" if with else "senza"
		_check(p, "%s: ogni pezzo di scia dura %.1f s" % [tag, expected], _trails.size() >= 2 and right == _trails.size(), "%d pezzi, %d giusti" % [_trails.size(), right])
		# Quelli posati nel primo secondo sono già finiti: quanto hanno punto.
		var spans: PackedFloat32Array = _watched_spans(start, start + 1.0)
		_check(p, "%s: i rovi pungono per %.1f s" % [tag, expected], not spans.is_empty() and absf(_median(spans) - expected) <= 0.6, "mediana %.2f s su %d pezzi" % [_median(spans), spans.size()])


# Mira lontana: aghi e tecniche fanno più danno quanto più il nemico è lontano.
func _test_far_aim(m: int, p: PassiveData) -> void:
	var data: MonsterData = _monsters[m]
	var plain: float = data.base_damage * squad.stats_config.scale_multipliers[data.power]
	for with: bool in [false, true]:
		squad.set_passive(m, p if with else null)
		_shots.clear()
		await _wait(4.0)
		var right: int = 0
		var mine: int = 0
		var farthest: float = 0.0
		for shot: Array in _shots:
			if shot[2] != data.primary_type:
				continue
			mine += 1
			var expected: float = plain * (1.0 + p.bonus * minf(shot[5] / shot[3], 1.0)) if with else plain
			if _near(shot[1], expected):
				right += 1
			farthest = maxf(farthest, shot[5] / shot[3])
		var tag: String = "con la passiva" if with else "senza"
		_check(p, "%s: danno degli aghi secondo la distanza" % tag if with else "%s: danno degli aghi sempre uguale" % tag, mine >= 5 and right == mine, "%d aghi, %d giusti, il più lontano a %d%% della gittata" % [mine, right, int(farthest * 100.0)])
	# La tecnica: il colpo porta il bonus, e l'orda lo applica secondo la distanza.
	var slot: int = _damage_slot_of(m)
	await _wait_ready([slot])
	_cast(slot)
	await _wait(0.2)
	var attack: AttackInfo = _launch_attacks.get(slot)
	var origin: Vector2 = _positions[m]
	_check(p, "%s: il colpo porta il bonus fino a +%d%% a %.1f unità" % [_techniques[slot].display_name, int(p.bonus * 100.0), _techniques[slot].attack_range], attack != null and is_equal_approx(attack.distance_bonus, p.bonus) and is_equal_approx(attack.distance_full, _techniques[slot].attack_range), "colpo %s" % ("mancante" if attack == null else "bonus %.2f, distanza piena %.1f" % [attack.distance_bonus, attack.distance_full]))
	if attack == null:
		return
	origin = attack.distance_origin
	var copy: AttackInfo = attack.with_damage(PROBE_DAMAGE)
	copy.leaves_mark = false
	copy.can_knock_down = false
	var center: Vector2 = _tamer_pos
	var probe: AttackInfo = _probe_attack()
	var by_pos: Dictionary = await _measure([_area(center, OUTER_RADIUS, probe), _area(center, OUTER_RADIUS, copy)])
	var right: int = 0
	var total: int = 0
	for pos: Vector2 in by_pos:
		var amounts: Array = by_pos[pos]
		if amounts.size() != 2:
			continue
		total += 1
		var expected: float = 1.0 + p.bonus * minf(pos.distance_to(origin) / attack.distance_full, 1.0)
		if _near(amounts[1] / amounts[0], expected):
			right += 1
	_check(p, "l'orda: più danno ai nemici più lontani dal colibrì", total >= 3 and right == total, "%d nemici, %d giusti" % [total, right])


# Preda: gli aghi portano il bonus e il suo limite (senza la passiva no). Il
# conto colpo dopo colpo sullo stesso nemico lo prova test_shots_author.
func _test_prey(m: int, p: PassiveData) -> void:
	var data: MonsterData = _monsters[m]
	for with: bool in [false, true]:
		squad.set_passive(m, p if with else null)
		_shots.clear()
		await _wait(3.0)
		var mine: int = 0
		var right: int = 0
		for shot: Array in _shots:
			if shot[2] != data.primary_type:
				continue
			mine += 1
			var attack: AttackInfo = shot[6]
			var bonus: float = p.bonus if with else 0.0
			var count: int = p.count if with else 0
			if is_equal_approx(attack.prey_bonus, bonus) and attack.prey_count == count and attack.source == m:
				right += 1
		var tag: String = "con la passiva: gli aghi portano +%d%% a colpo, fino a %d volte" % [int(p.bonus * 100.0), p.count] if with else "senza: gli aghi non portano Preda"
		_check(p, tag, mine >= 3 and right == mine, "%d aghi, %d giusti (autore compreso)" % [mine, right])


# Salto in più: la scintilla rimbalza su un nemico in più.
func _test_extra_bounce(m: int, p: PassiveData) -> void:
	var data: MonsterData = _monsters[m]
	for with: bool in [false, true]:
		squad.set_passive(m, p if with else null)
		_shots.clear()
		await _wait(3.0)
		var expected: int = data.base_attack_bounces + (p.count if with else 0)
		var mine: int = 0
		var right: int = 0
		for shot: Array in _shots:
			if shot[2] == data.primary_type:
				mine += 1
				if shot[4] == expected:
					right += 1
		_check(p, "%s: %d rimbalzi" % ["con la passiva" if with else "senza", expected], mine >= 2 and right == mine, "%d scintille, %d giuste" % [mine, right])


# Voltaggio elevato: la batteria piena resta piena; la prossima tecnica la
# svuota, fa più danno e si ricarica più lentamente.
func _test_high_voltage(m: int, p: PassiveData) -> void:
	var data: MonsterData = _monsters[m]
	var slot: int = _slot_of(m, 0)
	var other: int = _slot_of(m, 1)
	for with: bool in [false, true]:
		squad.set_passive(m, p if with else null)
		var tag: String = "con la passiva" if with else "senza"
		var fills: int = _fills
		var gifts_before: int = _focus_gifts.size()
		var waited: float = 0.0
		while _fills == fills and waited < WAIT_LIMIT:
			await get_tree().process_frame
			waited += get_process_delta_time()
		await _wait(3.0)
		var gifts: int = _focus_gifts.size() - gifts_before
		if with:
			_check(p, "%s: la batteria piena dà il Focus una volta e resta piena" % tag, _fills == fills + 1 and gifts == 1 and _battery == Vector2i(data.battery_sparks, data.battery_sparks), "riempita %d volte, batteria %d/%d, Focus %d volte" % [_fills - fills, _battery.x, _battery.y, gifts])
		else:
			_check(p, "%s: la batteria piena dà il Focus e si svuota" % tag, _fills >= fills + 1 and _battery.x < data.battery_sparks, "riempita %d volte, batteria %d/%d" % [_fills - fills, _battery.x, _battery.y])
		await _wait_ready([slot])
		if with and _battery.x < data.battery_sparks:
			_check(p, "%s: la batteria è ancora piena quando la tecnica è pronta" % tag, false, "batteria %d/%d" % [_battery.x, _battery.y])
		_empowered.clear()
		_cast(slot)
		await _wait(0.2)
		var technique: TechniqueData = _techniques[slot]
		var bonus: float = 1.0 + p.bonus if with else 1.0
		var slowdown: float = 1.0 + p.cooldown_increase if with else 1.0
		var attack: AttackInfo = _launch_attacks.get(slot)
		_check(p, "%s: %s fa x%.2f di danno" % [tag, technique.display_name, bonus], attack != null and _near(attack.damage, technique.damage * bonus) and _empowered.size() == (1 if with else 0), "danno %s su %.2f" % ["?" if attack == null else "%.2f" % attack.damage, technique.damage])
		_check(p, "%s: ricarica x%.2f" % [tag, slowdown], _launch_cooldowns.has(slot) and _near(_launch_cooldowns[slot], technique.cooldown * slowdown), "%.2f s su %.2f" % [_launch_cooldowns.get(slot, -1.0), technique.cooldown])
		if with:
			_check(p, "%s: la tecnica svuota la batteria" % tag, _battery.x < data.battery_sparks, "batteria %d/%d" % [_battery.x, _battery.y])
			# La tecnica dopo, a batteria non piena: niente bonus.
			await _wait_ready([other])
			if _battery.x < data.battery_sparks:
				_cast(other)
				await _wait(0.2)
				var next: AttackInfo = _launch_attacks.get(other)
				_check(p, "%s: la tecnica dopo, a batteria scarica, fa il danno di sempre" % tag, next != null and _near(next.damage, _techniques[other].damage), "danno %s su %.2f" % ["?" if next == null else "%.2f" % next.damage, _techniques[other].damage])


# Più tagliole: a terra ne restano count in più.
func _test_more_traps(m: int, p: PassiveData) -> void:
	var slot: int = _trap_slot_of(m)
	await get_tree().process_frame
	for with: bool in [false, true]:
		squad.set_passive(m, p if with else null)
		var technique: TechniqueData = _techniques[slot]
		_traps_max = 0
		for k: int in 7:
			var far: Vector2 = FAR_AWAY + Vector2(k * 3.0, 0.0)
			combat.on_technique_launched(slot, technique, far, far, far)
		var expected: int = technique.source_file().max_active + (p.count if with else 0)
		_check(p, "%s: al massimo %d tagliole a terra" % ["con la passiva" if with else "senza", expected], _traps_max == expected and technique.max_active == expected, "posate 7, al massimo %d insieme" % _traps_max)


# Guscio a punte: chi la tocca prende danno, ogni tanto.
func _test_spiked_shell(m: int, p: PassiveData) -> void:
	var data: MonsterData = _monsters[m]
	var damage: float = p.damage * squad.stats_config.scale_multipliers[data.power]
	for with: bool in [false, true]:
		squad.set_passive(m, p if with else null)
		var from: int = _base_areas.size()
		await _wait(measure_seconds + 4.0)
		var shells: Array = []
		for k: int in range(from, _base_areas.size()):
			var area: Array = _base_areas[k]
			if (area[6] as AttackInfo).source == m and area[2] == TechniqueData.Shape.CIRCLE:
				shells.append(area)
		if not with:
			_check(p, "senza: nessun colpo del guscio", shells.is_empty(), "%d colpi" % shells.size())
			continue
		var right: int = 0
		var closest: float = INF
		for k: int in shells.size():
			var area: Array = shells[k]
			if is_equal_approx(area[5], p.radius) and _near((area[6] as AttackInfo).damage, damage):
				right += 1
			if k > 0:
				closest = minf(closest, area[1] - shells[k - 1][1])
		_check(p, "con la passiva: chi la tocca prende %.1f di danno, al massimo ogni %.1f s" % [damage, p.interval], shells.size() >= 2 and right == shells.size() and closest >= p.interval - 0.02, "%d colpi, %d giusti, pausa più corta %.2f s" % [shells.size(), right, closest])


# Fame: più danno ai corrotti, coi graffi e con le tecniche.
func _test_hunger(m: int, p: PassiveData) -> void:
	var slot: int = _corrupted_slot_of(m)
	for with: bool in [false, true]:
		squad.set_passive(m, p if with else null)
		var tag: String = "con la passiva" if with else "senza"
		var from: int = _base_areas.size()
		await _wait(1.5)
		var claws: Array = _claws_since(m, from)
		var expected: float = 1.0 + p.bonus if with else 1.0
		var right: int = 0
		for attack: AttackInfo in claws:
			if is_equal_approx(attack.corrupted_multiplier, expected):
				right += 1
		_check(p, "%s: i graffi fanno x%.2f ai corrotti" % [tag, expected], claws.size() >= 2 and right == claws.size(), "%d graffi, %d giusti" % [claws.size(), right])
		if slot != -1:
			await _wait_ready([slot])
			_cast(slot)
			await _wait(0.2)
			var attack: AttackInfo = _launch_attacks.get(slot)
			var technique: TechniqueData = _techniques[slot]
			# Dal passo M2 il danno in più di Chomp (su chi ha lo stato del suo
			# elemento: per il tasso il corrotto) è un numero suo;
			# Fame si aggiunge: sui corrotti x(Chomp) x(1 + bonus), come prima.
			var want: float = technique.state_damage_multiplier * expected
			_check(p, "%s: %s fa x%.2f ai corrotti (x%.0f del morso, x%.2f di Fame)" % [tag, technique.display_name, want, technique.state_damage_multiplier, expected], attack != null and is_equal_approx(attack.corrupted_multiplier, expected) and is_equal_approx(attack.state_multiplier, technique.state_damage_multiplier) and technique.type.element_state == TypeData.ElementState.CORRUPTED, "x%s" % ("?" if attack == null else "%.2f e x%.2f" % [attack.state_multiplier, attack.corrupted_multiplier]))
		# L'orda: un graffio su nemici appena corrotti vale x(1 + bonus) più di un colpo normale.
		if claws.is_empty():
			continue
		var copy: AttackInfo = (claws[0] as AttackInfo).with_damage(PROBE_DAMAGE)
		copy.leaves_mark = false
		# Corrotti: lo stato della Corruzione (un colpo senza danno né segno).
		var corrupt: AttackInfo = AttackInfo.new(0.0, null, false)
		corrupt.leaves_mark = false
		corrupt.corrupt_seconds = 4.0
		var center: Vector2 = _tamer_pos
		var by_pos: Dictionary = await _measure([_area(center, INNER_RADIUS, corrupt), _area(center, OUTER_RADIUS, _probe_attack()), _area(center, OUTER_RADIUS, copy)])
		_check_ratios(p, "%s: l'orda, graffio sui corrotti" % tag, by_pos, center, expected, -1.0, 0.9)


# Brivido: i graffi fanno più danno ai terrorizzati.
func _test_thrill(m: int, p: PassiveData) -> void:
	for with: bool in [false, true]:
		squad.set_passive(m, p if with else null)
		var tag: String = "con la passiva" if with else "senza"
		var from: int = _base_areas.size()
		await _wait(1.5)
		var claws: Array = _claws_since(m, from)
		var expected: float = 1.0 + p.bonus if with else 1.0
		var right: int = 0
		for attack: AttackInfo in claws:
			if is_equal_approx(attack.terrified_multiplier, expected):
				right += 1
		_check(p, "%s: i graffi fanno x%.2f ai terrorizzati" % [tag, expected], claws.size() >= 2 and right == claws.size(), "%d graffi, %d giusti" % [claws.size(), right])
		if claws.is_empty():
			continue
		var copy: AttackInfo = (claws[0] as AttackInfo).with_damage(PROBE_DAMAGE)
		copy.leaves_mark = false
		var terror: AttackInfo = AttackInfo.new(0.0, null, false)
		terror.leaves_mark = false
		# Breve: alla prova dopo deve essere già finito.
		terror.terror_seconds = 0.5
		var center: Vector2 = _tamer_pos
		var by_pos: Dictionary = await _measure([_area(center, INNER_RADIUS, terror), _area(center, OUTER_RADIUS, _probe_attack()), _area(center, OUTER_RADIUS, copy)])
		_check_ratios(p, "%s: l'orda, graffio sui terrorizzati" % tag, by_pos, center, expected, 1.0, 0.9)


# --- Segnali registrati --------------------------------------------------------

func _on_techniques_ready(techniques: Array[TechniqueData], _owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_techniques = techniques
	_owner_slots = owner_slots


func _on_technique_launched(slot: int, _technique: TechniqueData, _origin: Vector2, _a: Vector2, _b: Vector2) -> void:
	if slot < _cooldowns.size():
		_launch_cooldowns[slot] = _cooldowns[slot]


func _on_area_damage_requested(shape: TechniqueData.Shape, a: Vector2, b: Vector2, _size: float, attack: AttackInfo) -> void:
	var id: int = attack.get_instance_id()
	if _watched.has(id):
		_watched[id][1] = _time
	if attack.technique == null:
		return
	if attack.can_react:
		var slot: int = _techniques.find(attack.technique)
		if slot != -1:
			_launch_attacks[slot] = attack
	else:
		# Uno scatto di un'area che resta a terra (fuoco del furetto).
		if not _tech_ticks.has(id):
			_tech_ticks[id] = [_time, _time, shape, a, b, attack.technique]
		_tech_ticks[id][1] = _time


func _on_base_area_attack_fired(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo) -> void:
	_base_areas.append([Engine.get_process_frames(), _time, shape, a, b, size, attack])
	if _pulse_monster >= 0 and attack.source == _pulse_monster and _pulse_watch != null:
		_pulses.append([_time, _count_near(_tamer_pos, _pulse_watch.radius, _pulse_watch.count)])


func _on_base_attack_fired(origin: Vector2, _direction: Vector2, attack: AttackInfo, _homing: bool, max_range: float, bounces: int, _bounce_range: float) -> void:
	# Il bersaglio è il nemico più vicino a tiro: la squadra l'ha appena cercato.
	var target: Vector2 = horde.nearest_enemy_position(origin, max_range)
	var distance: float = origin.distance_to(target) if target.is_finite() else 0.0
	_shots.append([_time, attack.damage, attack.attack_type, max_range, bounces, distance, attack])


func _on_trail_dropped(_a: Vector2, _b: Vector2, _width: float, attack: AttackInfo, _sting_seconds: float, seconds: float) -> void:
	_trails.append([_time, attack, seconds])
	_watched[attack.get_instance_id()] = [_time, -1.0]


func _on_ground_area_dropped(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo, tick_seconds: float, seconds: float) -> void:
	_grounds.append([_time, shape, a, b, size, attack, tick_seconds, seconds])
	_watched[attack.get_instance_id()] = [_time, -1.0]


func _on_enemies_hit(positions: PackedVector2Array, amounts: PackedFloat32Array, _colors: PackedColorArray, _weak: PackedByteArray) -> void:
	if not _probing:
		return
	for k: int in positions.size():
		if amounts[k] > 0.0 and amounts[k] < PROBE_LIMIT:
			_probe_entries.append([positions[k], amounts[k]])


# --- Aiuti -----------------------------------------------------------------------

func _check(p: PassiveData, what: String, ok: bool, detail: String) -> void:
	print("  [%s] %s (%s)" % ["ok" if ok else "NO", what, detail])
	if not ok:
		_failures.append("%s: %s (%s)" % [p.display_name, what, detail])


func _check_damage(p: PassiveData, what: String, launches: Dictionary, slot: int, expected: float) -> void:
	var attack: AttackInfo = launches.get(slot)
	var ok: bool = attack != null and _near(attack.damage, expected)
	_check(p, "%s: %s fa %.2f" % [what, _techniques[slot].display_name, expected], ok, "lanciata: %s" % ("no" if attack == null else "%.2f" % attack.damage))


# Rapporto fra il secondo e il primo colpo di prova di ogni nemico: dentro il
# cerchio interno deve essere inside, fuori outside (negativo: non si guarda),
# almeno per la quota share dei nemici.
func _check_ratios(p: PassiveData, what: String, by_pos: Dictionary, center: Vector2, inside: float, outside: float, share: float) -> void:
	var inside_ok: int = 0
	var inside_count: int = 0
	var outside_ok: int = 0
	var outside_count: int = 0
	for pos: Vector2 in by_pos:
		var amounts: Array = by_pos[pos]
		if amounts.size() != 2:
			continue
		var ratio: float = amounts[1] / amounts[0]
		var distance: float = pos.distance_to(center)
		if distance < INNER_RADIUS + _enemy_radius - 0.05:
			inside_count += 1
			if _near(ratio, inside):
				inside_ok += 1
		elif distance > INNER_RADIUS + _enemy_radius + 0.05:
			outside_count += 1
			if _near(ratio, outside):
				outside_ok += 1
	var ok: bool = inside_count >= 3 and inside_ok >= share * inside_count
	if outside >= 0.0:
		ok = ok and outside_count >= 3 and outside_ok >= share * outside_count
	_check(p, "%s: x%.2f dentro%s" % [what, inside, ", x%.2f fuori" % outside if outside >= 0.0 else ""], ok, "dentro %d su %d, fuori %d su %d" % [inside_ok, inside_count, outside_ok, outside_count])


# Esegue le chiamate all'orda tutte nello stesso frame e aspetta i numeri del
# danno: per ogni posizione di nemico, i danni dei colpi di prova in ordine.
func _measure(calls: Array) -> Dictionary:
	_probe_entries.clear()
	_probing = true
	for request: Callable in calls:
		request.call()
	await horde.enemies_hit
	_probing = false
	var by_pos: Dictionary = {}
	for entry: Array in _probe_entries:
		if not by_pos.has(entry[0]):
			by_pos[entry[0]] = []
		(by_pos[entry[0]] as Array).append(entry[1])
	return by_pos


func _area(center: Vector2, radius: float, attack: AttackInfo) -> Callable:
	return horde.on_area_damage_requested.bind(TechniqueData.Shape.CIRCLE, center, center, radius, attack)


func _probe_attack() -> AttackInfo:
	var probe: AttackInfo = AttackInfo.new(PROBE_DAMAGE, null, false)
	probe.leaves_mark = false
	return probe


# Quanti nemici entro radius da point, al massimo count (come li conta la squadra).
func _count_near(point: Vector2, radius: float, count: int) -> int:
	var found: int = 0
	var skip: float = 0.0
	while found < count:
		var enemy: Vector2 = horde.nearest_enemy_position(point, radius, skip)
		if not enemy.is_finite():
			break
		found += 1
		skip = point.distance_to(enemy) + 0.001
	return found


# Gli attacchi base ad area del mostro registrati dal numero from in poi,
# raggruppati per frame: ogni voce è la lista dei cerchi di quell'attacco.
func _attack_events(m: int, from: int) -> Array:
	var events: Array = []
	var last_frame: int = -1
	for k: int in range(from, _base_areas.size()):
		var area: Array = _base_areas[k]
		if (area[6] as AttackInfo).source != m:
			continue
		if area[0] != last_frame:
			events.append([])
			last_frame = area[0]
		(events[events.size() - 1] as Array).append(area)
	return events


func _claws_since(m: int, from: int) -> Array:
	var claws: Array = []
	for k: int in range(from, _base_areas.size()):
		if (_base_areas[k][6] as AttackInfo).source == m:
			claws.append(_base_areas[k][6])
	return claws


func _distinct(event: Array) -> bool:
	for j: int in event.size():
		for k: int in range(j + 1, event.size()):
			if (event[j][3] as Vector2).is_equal_approx(event[k][3]):
				return false
	return true


# Le aree che restano a terra di una tecnica lanciata da start: per ognuna
# [quanto è durata, punto di partenza, punto d'arrivo].
func _tick_spans(technique: TechniqueData, start: float, shape: TechniqueData.Shape) -> Array:
	var spans: Array = []
	for id: int in _tech_ticks:
		var tick: Array = _tech_ticks[id]
		if tick[5] == technique and tick[2] == shape and tick[0] >= start:
			spans.append([tick[1] - start, tick[3], tick[4]])
	return spans


func _spans_text(spans: Array) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for span: Array in spans:
		parts.append("%.2f s" % span[0])
	return "%d (%s)" % [spans.size(), ", ".join(parts)]


# Quanto hanno punto le aree seguite (scia, terra smossa) posate fra from e to.
func _watched_spans(from: float, to: float = INF) -> PackedFloat32Array:
	var spans: PackedFloat32Array = PackedFloat32Array()
	for id: int in _watched:
		var entry: Array = _watched[id]
		if entry[0] >= from and entry[0] <= to and entry[1] >= 0.0:
			spans.append(entry[1] - entry[0])
	return spans


func _median(values: PackedFloat32Array) -> float:
	if values.is_empty():
		return 0.0
	var sorted: PackedFloat32Array = values.duplicate()
	sorted.sort()
	return sorted[int(sorted.size() / 2.0)]


func _near(value: float, expected: float) -> bool:
	return absf(value - expected) <= DAMAGE_TOLERANCE * maxf(absf(expected), 0.0001)


func _near_time(value: float, expected: float) -> bool:
	return absf(value - expected) <= TIME_TOLERANCE


func _wait(seconds: float) -> void:
	var end: float = _time + seconds
	while _time < end:
		await get_tree().process_frame


# Aspetta che le tecniche siano pronte e che i loro mostri siano liberi.
func _wait_ready(slots: Array) -> void:
	var waited: float = 0.0
	while waited < WAIT_LIMIT:
		var ready_now: bool = true
		for slot: int in slots:
			if slot >= 0 and slot < _cooldowns.size() and _cooldowns[slot] > 0.0:
				ready_now = false
		if ready_now:
			break
		await get_tree().process_frame
		waited += get_process_delta_time()
	await _wait(0.4)


# Apre il Focus, mette in coda le tecniche nell'ordine dato (mirando al nemico
# più vicino), lo chiude e aspetta che partano. Risponde slot -> colpo di lancio.
func _focus_round(slots: Array) -> Dictionary:
	_launch_attacks.clear()
	squad.on_focus_changed(true)
	combat.on_focus_changed(true)
	for slot: int in slots:
		var aim: Array = _aim(slot)
		squad.on_technique_confirmed(slot, aim[0], aim[1])
	await _wait(0.1)
	squad.on_focus_changed(false)
	combat.on_focus_changed(false)
	await _wait(squad.config.launch_interval * slots.size() + 0.5)
	return _launch_attacks.duplicate()


# Lancio verso il nemico più vicino: in coda a Focus chiuso, così parte subito
# (il lancio diretto non c'è più).
func _cast(slot: int) -> void:
	_launch_attacks.erase(slot)
	var aim: Array = _aim(slot)
	squad.on_technique_confirmed(slot, aim[0], aim[1])


func _aim(slot: int) -> Array:
	var technique: TechniqueData = _techniques[slot]
	var origin: Vector2 = _positions[_owner_slots[slot]]
	var nearest: Vector2 = horde.nearest_enemy_position(origin, 1000.0)
	var toward: Vector2 = nearest if nearest.is_finite() else origin + Vector2.UP
	match technique.shape:
		TechniqueData.Shape.CIRCLE:
			var center: Vector2 = origin + (toward - origin).limit_length(technique.attack_range)
			return [center, center]
		TechniqueData.Shape.LINE, TechniqueData.Shape.CONE:
			var direction: Vector2 = toward - origin
			direction = direction.normalized() if direction.length_squared() > 0.0001 else Vector2.UP
			return [origin, origin + direction * technique.attack_range]
	return [origin, origin]


# Lo slot della tecnica numero index (0 o 1) del mostro m, nell'ordine dello
# stadio 1 di prima (OLD_STAGE_ONE); -1 se non ce l'ha.
func _slot_of(m: int, index: int) -> int:
	var old: Array[TechniqueData] = _old_moves(m)
	if index >= old.size():
		return -1
	for slot: int in mini(_owner_slots.size(), _techniques.size()):
		if _owner_slots[slot] == m and _techniques[slot].source_file() == old[index]:
			return slot
	return -1


# Le 2 tecniche dello stadio 1 di prima del mostro m (i file, in ordine).
func _old_moves(m: int) -> Array[TechniqueData]:
	var list: Array[TechniqueData] = []
	for path: String in OLD_STAGE_ONE.get(_monsters[m].resource_path, []):
		list.append(load(path) as TechniqueData)
	return list


# Una tecnica di danno di un altro mostro (per la raffica del Duellista).
func _other_damage_slot(m: int) -> int:
	for slot: int in _techniques.size():
		if _owner_slots[slot] != m and _techniques[slot].effect == TechniqueData.Effect.DAMAGE and _techniques[slot].damage > 0.0:
			return slot
	return -1


func _damage_slot_of(m: int) -> int:
	for slot: int in _techniques.size():
		if _owner_slots[slot] == m and _techniques[slot].damage > 0.0:
			return slot
	return -1


func _trap_slot_of(m: int) -> int:
	for slot: int in _techniques.size():
		if _owner_slots[slot] == m and _techniques[slot].effect == TechniqueData.Effect.TRAP:
			return slot
	return -1


func _corrupted_slot_of(m: int) -> int:
	for slot: int in _techniques.size():
		if _owner_slots[slot] == m and _techniques[slot].state_damage_multiplier != 1.0:
			return slot
	return -1
