extends CanvasLayer
## Scena di prova del passo 17: gli attacchi base delle 8 linee.
## Mette in squadra tre mostri (Tab passa alla squadra successiva), fa
## arrivare nemici a ondate e conta, mostro per mostro, attacchi lanciati,
## colpi andati a segno e danno inflitto (dal colore dell'elemento dei colpi:
## le 8 linee hanno 8 elementi diversi). A sinistra in basso c'è la batteria
## del lemure. Dopo report_after secondi controlla che ogni attacco faccia
## quello che deve (raffica di 3 aghi, graffi ripetuti, scia che punge,
## batteria che regala Focus, Pulsazione che rallenta, statistiche applicate)
## e scrive "Attacchi base delle linee: tutto come previsto" oppure cosa no.

const KIND_NAMES: PackedStringArray = ["colpo dritto", "colpo a terra", "cono", "colpo che insegue", "colpo che rimbalza", "radice", "getto", "raffica", "graffi rapidi", "scia"]
## Due colpi della stessa raffica sono più vicini di così (secondi di gioco):
## oltre, è un attacco nuovo.
const BURST_SPLIT_SECONDS: float = 0.4
## Tolleranza sui numeri attesi (le statistiche moltiplicano dei float).
const TOLERANCE: float = 0.01

# La squadra scelta resta tra un ricaricamento della scena e l'altro. Da riga
# di comando si può partire da un'altra: -- --group=2 (la prima è la 1).
static var _group: int = 0
static var _args_read: bool = false

## Le squadre da provare, tre mostri alla volta, una dopo l'altra.
@export var squads: Array[MonsterData] = []
@export var squad: Squad
@export var tamer: Tamer
@export var horde: Horde
@export var time_system: TimeSystem
## Ogni quanti secondi arrivano altri nemici, e quanti; solo se in tutto
## sono meno di max_enemies.
@export var spawn_every: float = 3.0
@export var spawn_amount: int = 25
@export var max_enemies: int = 120
## Dopo quanti secondi di gioco scrivere il resoconto dei controlli (0 = mai).
@export var report_after: float = 25.0

var _monsters: Array[MonsterData] = []
var _label: Label
var _time: float = 0.0  # secondi di gioco
var _sim_speed: float = 1.0
var _spawn_left: float = 0.0
var _print_left: float = 1.0
var _reported: bool = false
var _enemy_count: int = 0
var _focus: float = 0.0
var _focus_start: float = -1.0

# Misure, una voce per mostro (stesso ordine della squadra).
var _attacks: PackedInt32Array = PackedInt32Array([0, 0, 0])  # colpi lanciati (aghi, graffi, getti...)
var _hits: PackedInt32Array = PackedInt32Array([0, 0, 0])  # nemici colpiti
var _damage: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0])
var _last_shot: PackedFloat32Array = PackedFloat32Array([-INF, -INF, -INF])
var _series_now: PackedInt32Array = PackedInt32Array([0, 0, 0])  # colpi dell'attacco a più colpi in corso
var _series_sizes: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]
var _min_gap: PackedFloat32Array = PackedFloat32Array([INF, INF, INF])  # fra due colpi della stessa raffica
# Il colpo più in anticipo rispetto alla distanza attesa in quel momento (la
# Velocità d'attacco e, per il colibrì, il battito: passo M13): quanto prima,
# la distanza vista e quella attesa.
var _gap_margin: PackedFloat32Array = PackedFloat32Array([INF, INF, INF])
var _gap_seen: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0])
var _gap_expected: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0])
var _sizes: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0])  # misura dell'area (raggio, larghezza...)
var _lengths: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0])  # lunghezza di getti e coni
var _slow_ok: PackedByteArray = PackedByteArray([1, 1, 1])  # i colpi ad area rallentano come dicono i dati
var _trail_pieces: PackedInt32Array = PackedInt32Array([0, 0, 0])
var _trail_sting: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0])
var _battery: PackedInt32Array = PackedInt32Array([0, 0, 0])
var _battery_capacity: PackedInt32Array = PackedInt32Array([0, 0, 0])
var _battery_fills: PackedInt32Array = PackedInt32Array([0, 0, 0])
var _focus_gifts: PackedFloat32Array = PackedFloat32Array()


func _ready() -> void:
	if not _args_read:
		_args_read = true
		for arg: String in OS.get_cmdline_user_args():
			if arg.begins_with("--group="):
				_group = maxi(arg.trim_prefix("--group=").to_int() - 1, 0)
	var groups: int = maxi(int(squads.size() / 3.0), 1)
	_group = _group % groups
	for k: int in 3:
		_monsters.append(squads[_group * 3 + k])
	_label = Label.new()
	# In basso a sinistra: in alto c'è il pannello di debug.
	_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_label.position.x = 16.0
	_label.offset_bottom = -16.0
	_label.add_theme_font_size_override(&"font_size", 22)
	_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_label.add_theme_constant_override(&"outline_size", 6)
	add_child(_label)
	tamer.hp_changed.connect(_on_tamer_hp_changed)
	horde.enemy_count_changed.connect(func(count: int) -> void: _enemy_count = count)
	horde.enemies_hit.connect(_on_enemies_hit)
	squad.base_attack_fired.connect(_on_base_attack_fired)
	squad.base_area_attack_fired.connect(_on_base_area_attack_fired)
	squad.trail_dropped.connect(_on_trail_dropped)
	squad.battery_changed.connect(_on_battery_changed)
	squad.battery_filled.connect(func(monster: int) -> void: _battery_fills[monster] += 1)
	squad.focus_granted.connect(func(amount: float) -> void: _focus_gifts.append(amount))
	time_system.sim_speed_changed.connect(func(speed: float) -> void: _sim_speed = speed)
	time_system.focus_amount_changed.connect(_on_focus_amount_changed)
	_focus = time_system.focus
	_focus_start = _focus
	squad.on_squad_chosen(_monsters)
	_spawn_left = spawn_every
	var names: PackedStringArray = PackedStringArray()
	for data: MonsterData in _monsters:
		names.append("%s (%s)" % [data.display_name, KIND_NAMES[data.base_attack_kind]])
	print("Attacchi base: squadra %d di %d: %s." % [_group + 1, groups, ", ".join(names)])
	_update_label()


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key != null and key.pressed and not key.echo and key.physical_keycode == KEY_TAB:
		_group += 1
		get_tree().reload_current_scene()


func _process(delta: float) -> void:
	_time += delta * _sim_speed
	_spawn_left -= delta * _sim_speed
	if _spawn_left <= 0.0:
		_spawn_left = spawn_every
		if _enemy_count < max_enemies:
			horde.spawn(spawn_amount)
	_print_left -= delta
	if _print_left <= 0.0:
		_print_left = 1.0
		_print_totals()
	_update_label()
	if report_after > 0.0 and not _reported and _time >= report_after:
		_reported = true
		_report()


# Il domatore non deve morire: qui conta vedere gli attacchi.
func _on_tamer_hp_changed(hp: int, max_hp: int) -> void:
	if hp * 2 < max_hp:
		tamer.on_heal_requested(1.0)


func _on_focus_amount_changed(amount: float, _maximum: float) -> void:
	_focus = amount


# Il mostro che ha lanciato un colpo, dal suo elemento (-1 = nessuno dei tre).
func _owner_of(attack_type: TypeData) -> int:
	for k: int in 3:
		if _monsters[k].primary_type == attack_type:
			return k
	return -1


func _owner_of_color(color: Color) -> int:
	for k: int in 3:
		if _monsters[k].primary_type.color.is_equal_approx(color):
			return k
	return -1


func _on_base_attack_fired(_origin: Vector2, _direction: Vector2, attack: AttackInfo, _homing: bool, _max_range: float, _bounces: int, _bounce_range: float) -> void:
	var k: int = _owner_of(attack.attack_type)
	if k != -1:
		_count_shot(k)


func _on_base_area_attack_fired(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo) -> void:
	var k: int = _owner_of(attack.attack_type)
	if k == -1:
		return
	_count_shot(k)
	_sizes[k] = size
	if shape != TechniqueData.Shape.CIRCLE:
		_lengths[k] = a.distance_to(b)
	var data: MonsterData = _monsters[k]
	if not is_equal_approx(attack.slow_fraction, data.base_slow_fraction) or not is_equal_approx(attack.slow_seconds, data.base_slow_seconds):
		_slow_ok[k] = 0


# Conta un colpo e lo mette nella sua raffica (colpi più vicini di
# BURST_SPLIT_SECONDS sono dello stesso attacco).
func _count_shot(k: int) -> void:
	_attacks[k] += 1
	var gap: float = _time - _last_shot[k]
	if gap < BURST_SPLIT_SECONDS:
		_series_now[k] += 1
		_min_gap[k] = minf(_min_gap[k], gap)
		# La distanza più corta possibile adesso: dentro una raffica il battito
		# del colibrì sale (gli aghi a segno), quindi quella di adesso è la più
		# corta fra i due colpi.
		var beat: float = squad._heartbeat_speed(k, MonsterData.Stat.ATTACK_SPEED)
		var expected: float = _monsters[k].base_hit_gap / (_multiplier(k, MonsterData.Stat.ATTACK_SPEED) * beat)
		if gap - expected < _gap_margin[k]:
			_gap_margin[k] = gap - expected
			_gap_seen[k] = gap
			_gap_expected[k] = expected
	else:
		if _series_now[k] > 0:
			_series_sizes[k].append(_series_now[k])
		_series_now[k] = 1
	_last_shot[k] = _time


func _on_trail_dropped(_a: Vector2, _b: Vector2, width: float, attack: AttackInfo, sting_seconds: float, _seconds: float) -> void:
	var k: int = _owner_of(attack.attack_type)
	if k == -1:
		return
	_trail_pieces[k] += 1
	_sizes[k] = width
	_trail_sting[k] = sting_seconds


func _on_battery_changed(monster: int, charge: int, capacity: int) -> void:
	_battery[monster] = charge
	_battery_capacity[monster] = capacity
	if charge == capacity:
		print("t=%4.1f s, batteria di %s piena: +%.0f Focus." % [_time, _monsters[monster].display_name, _monsters[monster].battery_focus])


func _on_enemies_hit(_positions: PackedVector2Array, amounts: PackedFloat32Array, colors: PackedColorArray, _weak: PackedByteArray) -> void:
	for n: int in amounts.size():
		var k: int = _owner_of_color(colors[n])
		if k != -1:
			_hits[k] += 1
			_damage[k] += amounts[n]


func _print_totals() -> void:
	var parts: PackedStringArray = PackedStringArray()
	for k: int in 3:
		var text: String = "%s: %d colpi, %d a segno, %.0f danno" % [_monsters[k].display_name, _attacks[k], _hits[k], _damage[k]]
		if _monsters[k].base_attack_kind == MonsterData.BaseAttack.TRAIL:
			text = "%s: %d pezzi di scia, %d punture, %.0f danno" % [_monsters[k].display_name, _trail_pieces[k], _hits[k], _damage[k]]
		if _battery_capacity[k] > 0:
			text += ", batteria %d/%d" % [_battery[k], _battery_capacity[k]]
		parts.append(text)
	print("t=%4.1f s, nemici %d | %s" % [_time, _enemy_count, " | ".join(parts)])


# Il moltiplicatore della statistica stat del mostro k, come lo calcola la
# Squadra allo stadio 1 (solo la scala da 1 a 5).
func _multiplier(k: int, stat: MonsterData.Stat) -> float:
	var config: MonsterStatsConfig = squad.stats_config
	if config == null:
		return 1.0
	return config.scale_multipliers[_monsters[k].stat_value(stat)]


func _report() -> void:
	var problems: PackedStringArray = PackedStringArray()
	for k: int in 3:
		var data: MonsterData = _monsters[k]
		var who: String = data.display_name
		if _series_now[k] > 0:
			_series_sizes[k].append(_series_now[k])
			_series_now[k] = 0
		print("%s (%s): %d colpi, %d nemici colpiti, %.1f danno." % [who, KIND_NAMES[data.base_attack_kind], _attacks[k], _hits[k], _damage[k]])
		if _hits[k] == 0 or _damage[k] <= 0.0:
			problems.append("%s non ha colpito nessuno." % who)
		var area: float = _multiplier(k, MonsterData.Stat.AREA)
		var speed: float = _multiplier(k, MonsterData.Stat.ATTACK_SPEED)
		var reach: float = _multiplier(k, MonsterData.Stat.REACH)
		match data.base_attack_kind:
			MonsterData.BaseAttack.BURST, MonsterData.BaseAttack.CLAWS:
				var full: int = 0
				var too_many: int = 0
				for size: int in _series_sizes[k]:
					if size == data.base_attack_hits:
						full += 1
					elif size > data.base_attack_hits:
						too_many += 1
				var gap: float = data.base_hit_gap / speed
				print("  attacchi da %d colpi: %d su %d; distanza minima fra due colpi %.3f s (attesa %.3f senza battito); il colpo più in anticipo: %.3f s, atteso %.3f col battito di quel momento." % [data.base_attack_hits, full, _series_sizes[k].size(), _min_gap[k], gap, _gap_seen[k], _gap_expected[k]])
				if full == 0 or too_many > 0:
					problems.append("%s non fa attacchi da %d colpi (%s)." % [who, data.base_attack_hits, str(_series_sizes[k])])
				if _gap_margin[k] < -TOLERANCE:
					problems.append("%s: colpi troppo vicini (%.3f s invece di %.3f)." % [who, _gap_seen[k], _gap_expected[k]])
				# Senza battito (tutti tranne il colibrì) la distanza è sempre quella.
				if data.heartbeat_max <= 0.0 and _min_gap[k] < gap - TOLERANCE:
					problems.append("%s: colpi troppo vicini (%.3f s invece di %.3f)." % [who, _min_gap[k], gap])
				if data.base_attack_kind == MonsterData.BaseAttack.CLAWS and not is_equal_approx(_sizes[k], data.base_attack_radius * area):
					problems.append("%s: graffio di raggio %.2f invece di %.2f." % [who, _sizes[k], data.base_attack_radius * area])
			MonsterData.BaseAttack.TRAIL:
				print("  scia: %d pezzi, larga %.2f (attesa %.2f), punge ogni %.2f s (atteso %.2f)." % [_trail_pieces[k], _sizes[k], data.base_attack_width * area, _trail_sting[k], data.base_attack_interval / speed])
				if _trail_pieces[k] == 0:
					problems.append("%s non lascia la scia." % who)
				if not is_equal_approx(_sizes[k], data.base_attack_width * area) or not is_equal_approx(_trail_sting[k], data.base_attack_interval / speed):
					problems.append("%s: la scia non segue Area e Velocità d'attacco." % who)
				if _attacks[k] > 0:
					problems.append("%s attacca anche in altro modo (%d colpi)." % [who, _attacks[k]])
			MonsterData.BaseAttack.GROUND_SLAM:
				print("  onda di raggio %.2f (atteso %.2f), rallenta del %d%% per %.1f s: %s." % [_sizes[k], data.base_attack_range * area, int(data.base_slow_fraction * 100.0), data.base_slow_seconds, "sì" if _slow_ok[k] == 1 else "no"])
				if not is_equal_approx(_sizes[k], data.base_attack_range * area):
					problems.append("%s: onda di raggio %.2f invece di %.2f." % [who, _sizes[k], data.base_attack_range * area])
				if _slow_ok[k] == 0 or data.base_slow_seconds <= 0.0:
					problems.append("%s: la Pulsazione non rallenta." % who)
			MonsterData.BaseAttack.JET:
				print("  getto lungo %.2f (atteso %.2f), largo %.2f (atteso %.2f)." % [_lengths[k], data.base_attack_range * reach, _sizes[k], data.base_attack_width * area])
				if not is_equal_approx(_lengths[k], data.base_attack_range * reach):
					problems.append("%s: getto lungo %.2f invece di %.2f." % [who, _lengths[k], data.base_attack_range * reach])
			MonsterData.BaseAttack.CONE:
				print("  cono lungo %.2f (atteso %.2f), aperto %.0f gradi (attesi %.0f)." % [_lengths[k], data.base_attack_range * reach, _sizes[k], minf(data.base_attack_angle_degrees * area, 360.0)])
				if not is_equal_approx(_lengths[k], data.base_attack_range * reach):
					problems.append("%s: cono lungo %.2f invece di %.2f." % [who, _lengths[k], data.base_attack_range * reach])
			MonsterData.BaseAttack.ROOT:
				print("  spuntone di raggio %.2f (atteso %.2f), rallenta: %s." % [_sizes[k], data.base_attack_radius * area, "no" if data.base_slow_seconds <= 0.0 else "sì"])
				if not is_equal_approx(_sizes[k], data.base_attack_radius * area):
					problems.append("%s: spuntone di raggio %.2f invece di %.2f." % [who, _sizes[k], data.base_attack_radius * area])
		if data.battery_sparks > 0:
			var expected_fills: int = int(_attacks[k] / float(data.battery_sparks))
			var gifts: float = 0.0
			for amount: float in _focus_gifts:
				gifts += amount
			print("  batteria: %d scintille, piena %d volte (attese %d), ora %d/%d; Focus regalato %.0f, barra del Focus da %.0f a %.0f." % [_attacks[k], _battery_fills[k], expected_fills, _battery[k], _battery_capacity[k], gifts, _focus_start, _focus])
			if _battery_fills[k] == 0 or _battery_fills[k] != expected_fills or _battery[k] != _attacks[k] % data.battery_sparks:
				problems.append("%s: la batteria non conta le scintille." % who)
			if not is_equal_approx(gifts, _battery_fills[k] * data.battery_focus) or _focus < _focus_start + gifts - TOLERANCE:
				problems.append("%s: la batteria piena non riempie il Focus (regalato %.0f, barra a %.0f)." % [who, gifts, _focus])
	if problems.is_empty():
		print("Attacchi base delle linee: tutto come previsto.")
	else:
		for problem: String in problems:
			push_error(problem)


func _update_label() -> void:
	var lines: PackedStringArray = PackedStringArray()
	for k: int in 3:
		var data: MonsterData = _monsters[k]
		var text: String = "%s - %s: %d a segno, %.0f danno" % [data.display_name, KIND_NAMES[data.base_attack_kind], _hits[k], _damage[k]]
		if _battery_capacity[k] > 0:
			# La batteria a tacche: piene quelle già caricate.
			var bar: String = "■".repeat(_battery[k]) + "□".repeat(_battery_capacity[k] - _battery[k])
			text += "   batteria %s %d/%d" % [bar, _battery[k], _battery_capacity[k]]
		lines.append(text)
	lines.append("Focus %.0f" % _focus)
	lines.append("")
	lines.append("Tab: altra squadra   Spazio: Focus   F2: altri nemici   WASD: muovi il domatore")
	_label.text = "\n".join(lines)
