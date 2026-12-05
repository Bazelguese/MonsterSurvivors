extends CanvasLayer
## Scena di prova del passo 21: livello ed esperienza di ogni mostro.
## Prima parte, senza squadra in campo: fa da combattimento e chiede all'orda
## colpi con un autore scelto (come farebbero squadra, combattimento e
## All-Out), e controlla che l'esperienza vada al mostro giusto: colpo finale
## normale (anche su nemici corrotti), reazione (al mostro della tecnica che
## l'ha fatta scattare), bruciatura (a chi l'ha messa, anche se dopo colpisce
## un altro), scarica del carico (a chi l'ha caricato), All-Out (divisa fra i tre), colpo che vola
## (al mostro che l'ha sparato).
## Seconda parte, con la squadra vera (furetto, talpa, tartaruga): fa salire
## i mostri di livello e misura prima e dopo danno, ricarica, area e portata,
## che devono crescere secondo il profilo di ogni mostro. Poi gioca da sola
## (attacchi base, tecniche lanciate a turno, un All-Out) e controlla che ogni
## uccisione abbia l'autore giusto e che l'esperienza arrivata a ogni mostro
## sia esattamente quella delle sue uccisioni.
## Alla fine scrive "Livelli dei mostri: tutto come previsto" oppure cosa no.
## Misura con i segnali di orda, squadra e Livelli dei mostri.

## I colpi di prova, come li chiederebbero combattimento e All-Out.
signal area_damage_requested(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo)
signal screen_damage_requested(attack: AttackInfo)

const TOLERANCE: float = 0.01
## Raggio dei colpi di prova: prende tutti i nemici in campo.
const EVERYWHERE: float = 1000.0

enum Phase { WAIT, HIT, REACTION, BURN, CHARGE, ALL_OUT, SHOT, GROWTH, FREE, DONE }
const PHASE_NAMES: PackedStringArray = ["attesa", "colpo finale", "reazione", "bruciatura", "scarica del carico", "All-Out", "colpo che vola", "crescita delle statistiche", "partita libera", "fatto"]

## I tre mostri della seconda parte (in quest'ordine: slot 0, 1, 2).
@export var squad_monsters: Array[MonsterData] = []
@export var squad: Squad
@export var horde: Horde
@export var tamer: Tamer
@export var monster_levels: MonsterLevels
@export var all_out: AllOutSystem
## I numeri della crescita (gli stessi della squadra).
@export var stats_config: MonsterStatsConfig
## Reazione di prova: il segno del primo elemento e la tecnica del secondo
## (Fuoco e Fulmine: Detonazione, che fa danno subito; dal passo M32
## Incendio brucia e basta).
@export var reaction_mark: TypeData
@export var reaction_trigger: TypeData
## L'elemento della Corruzione (per il segno dei corrotti).
@export var corruption: TypeData
## Quanti nemici per ogni prova della prima parte, e la loro vita.
@export var group_size: int = 6
@export var enemy_hp: float = 30.0
## Partita libera: quanto dura (secondi di gioco), nemici che arrivano, ogni
## quanto si lancia una tecnica e quando l'All-Out.
@export var free_seconds: float = 40.0
@export var spawn_every: float = 2.5
@export var spawn_amount: int = 25
@export var max_enemies: int = 120
@export var cast_every: float = 0.7
@export var all_out_at: float = 25.0
## Livelli dati nella prova della crescita, mostro per mostro (add_levels);
## al secondo mostro invece si dà l'esperienza per due livelli e un po'.
@export var growth_levels: PackedInt32Array = PackedInt32Array([4, 2, 9])

var _label: Label
var _phase: Phase = Phase.WAIT
var _step: int = 0
var _wait: float = 0.5  # secondi di gioco al prossimo passo
var _time: float = 0.0  # secondi di gioco dall'inizio della partita libera
var _failures: PackedStringArray = PackedStringArray()
var _lines: PackedStringArray = PackedStringArray()  # riassunto delle prove passate

# Livelli dei mostri, dai segnali.
var _level: PackedInt32Array = PackedInt32Array([1, 1, 1])
var _xp: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0])
var _level_ups: PackedInt32Array = PackedInt32Array([0, 0, 0])

# Uccisioni della prova in corso: [autore, tecnica, specie, corrotto, causa].
var _kills: Array = []
var _token_techniques: Array[TechniqueData] = []  # tecniche finte per le prove
var _xp_before: PackedFloat32Array = PackedFloat32Array()
var _unassigned_before: float = 0.0
var _all_out_kills: int = 0

# Seconda parte: la squadra vera.
var _techniques: Array[TechniqueData] = []
var _owner_slots: PackedInt32Array = PackedInt32Array()
var _positions: PackedVector2Array = PackedVector2Array()
var _base_damages: PackedFloat32Array = PackedFloat32Array()
var _cooldowns: PackedFloat32Array = PackedFloat32Array()
var _tamer_pos: Vector2 = Vector2.ZERO
var _enemy_count: int = 0
var _spawn_left: float = 0.0
var _cast_left: float = 0.0
var _next_slot: int = 0
var _all_out_done: bool = false
# Partita libera: esperienza attesa dalle uccisioni, e conti per mostro.
var _expected_xp: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0])
var _free_start_xp: PackedFloat32Array = PackedFloat32Array()
var _base_kills: PackedInt32Array = PackedInt32Array([0, 0, 0])
var _technique_kills: PackedInt32Array = PackedInt32Array([0, 0, 0])
var _over_time_kills: PackedInt32Array = PackedInt32Array([0, 0, 0])
var _reaction_kills: int = 0
var _squad_kills: int = 0
var _wrong_technique_source: int = 0
var _wrong_base_source: int = 0
var _base_attacks_seen: int = 0
var _base_attacks_by: PackedInt32Array = PackedInt32Array([0, 0, 0])  # attacchi base ad area per mostro
var _print_left: float = 5.0


func _ready() -> void:
	_label = Label.new()
	_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_label.position.x = 16.0
	_label.offset_bottom = -16.0
	_label.add_theme_font_size_override(&"font_size", 20)
	_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_label.add_theme_constant_override(&"outline_size", 6)
	add_child(_label)
	for k: int in 3:
		var token: TechniqueData = TechniqueData.new()
		token.display_name = "Tecnica di prova %d" % (k + 1)
		_token_techniques.append(token)
	horde.enemies_defeated_by.connect(_on_enemies_defeated_by)
	horde.enemy_count_changed.connect(func(count: int) -> void: _enemy_count = count)
	monster_levels.level_changed.connect(_on_level_changed)
	monster_levels.leveled_up.connect(func(monster: int, _level_reached: int) -> void: _level_ups[monster] += 1)
	squad.techniques_ready.connect(_on_techniques_ready)
	squad.base_damages_changed.connect(func(damages: PackedFloat32Array) -> void: _base_damages = damages)
	squad.monster_positions_changed.connect(func(positions: PackedVector2Array) -> void: _positions = positions)
	squad.technique_cooldowns_changed.connect(func(remaining: PackedFloat32Array) -> void: _cooldowns = remaining)
	squad.base_area_attack_fired.connect(_on_base_area_attack_fired)
	squad.trail_dropped.connect(func(_a: Vector2, _b: Vector2, _w: float, attack: AttackInfo, _s: float, _t: float) -> void: _check_base_source(attack))
	tamer.position_changed.connect(func(p: Vector3) -> void: _tamer_pos = Vector2(p.x, p.z))
	tamer.hp_changed.connect(_on_tamer_hp_changed)
	# Prima parte: nessuna squadra in campo, ma i Livelli dei mostri sanno che
	# ce ne sono tre (come se la squadra avesse annunciato le sue tecniche).
	monster_levels.on_techniques_ready([], [], PackedInt32Array([0, 1, 2]))
	print("Livelli dei mostri: esperienza per nemico %.1f, primo livello %.0f, +%.0f a livello; crescita +%d%% (profilo) e +%d%% (altre) a livello, sommate." % [
		monster_levels.config.xp_per_enemy, monster_levels.config.first_level_xp, monster_levels.config.xp_growth_per_level,
		roundi(stats_config.growth_main_per_level * 100.0), roundi(stats_config.growth_other_per_level * 100.0)])


func _process(delta: float) -> void:
	_update_label()
	if _phase == Phase.DONE:
		return
	if _phase == Phase.FREE:
		_update_free(delta)
		return
	_wait -= delta
	if _wait > 0.0:
		return
	match _phase:
		Phase.WAIT:
			_start(Phase.HIT)
		Phase.HIT:
			_run_hit()
		Phase.REACTION:
			_run_reaction()
		Phase.BURN:
			_run_burn()
		Phase.CHARGE:
			_run_charge()
		Phase.ALL_OUT:
			_run_all_out()
		Phase.SHOT:
			_run_shot()
		Phase.GROWTH:
			_run_growth()


# --- Prima parte: autori decisi dalla prova --------------------------------

func _start(phase: Phase) -> void:
	_phase = phase
	_step = 0
	_kills.clear()
	_xp_before = _total_xp_all()
	_unassigned_before = monster_levels.unassigned_xp
	if phase <= Phase.SHOT:
		horde.spawn(group_size, 0)
		_wait = 4.0 if phase == Phase.ALL_OUT else 0.6
	else:
		_wait = 0.2


# Colpo finale normale del mostro 0, su nemici corrotti (lo stato, col segno
# della Corruzione: dal passo M19 il solo segno non basta).
func _run_hit() -> void:
	match _step:
		0:
			var taint: AttackInfo = _attack(0.0, corruption, AttackInfo.SOURCE_NONE)
			taint.corrupt_seconds = corruption.state_seconds
			area_damage_requested.emit(TechniqueData.Shape.CIRCLE, _tamer_pos, _tamer_pos, EVERYWHERE, taint)
			_hit(EVERYWHERE, null, 0)
			_next(0.3)
		1:
			_expect_kills("colpo finale", 0, Horde.KILL_HIT, null)
			var all_corrupted: bool = _kills.all(func(kill: Array) -> bool: return kill[3] == 1)
			var right_kind: bool = _kills.all(func(kill: Array) -> bool: return kill[2] == horde.enemy_types[0])
			_expect(all_corrupted, "colpo finale: i nemici corrotti non risultano corrotti")
			_expect(right_kind, "colpo finale: la specie dei nemici sconfitti è sbagliata")
			_expect_xp_gain("colpo finale", [group_size, 0, 0])
			_start(Phase.REACTION)


# Reazione: il segno di Fuoco lo mette il mostro 2, la tecnica di Fulmine del
# mostro 1 fa scattare Detonazione, il cui scoppio uccide. L'esperienza è del
# mostro 1.
func _run_reaction() -> void:
	match _step:
		0:
			_hit(enemy_hp - 3.0, null, AttackInfo.SOURCE_NONE)
			_hit(0.0, reaction_mark, 2)
			var trigger: AttackInfo = _attack(0.5, reaction_trigger, 1)
			trigger.can_react = true
			trigger.technique = _token_techniques[1]
			area_damage_requested.emit(TechniqueData.Shape.CIRCLE, _tamer_pos, _tamer_pos, EVERYWHERE, trigger)
			_next(0.3)
		1:
			_expect_kills("reazione", 1, Horde.KILL_REACTION, _token_techniques[1])
			_expect_xp_gain("reazione", [0, group_size, 0])
			_start(Phase.BURN)


# Bruciatura del mostro 2; poi il mostro 0 colpisce senza uccidere. Muoiono
# per la bruciatura: l'esperienza è del mostro 2.
func _run_burn() -> void:
	match _step:
		0:
			var burn: AttackInfo = _attack(0.0, null, 2)
			burn.burn_damage_per_second = 10.0
			burn.burn_seconds = 10.0
			burn.technique = _token_techniques[2]
			area_damage_requested.emit(TechniqueData.Shape.CIRCLE, _tamer_pos, _tamer_pos, EVERYWHERE, burn)
			_next(0.5)
		1:
			_hit(1.0, null, 0)
			_next(enemy_hp / 10.0 + 0.5)
		2:
			_expect_kills("bruciatura", 2, Horde.KILL_OVER_TIME, _token_techniques[2])
			_expect_xp_gain("bruciatura", [0, 0, group_size])
			_start(Phase.CHARGE)


# Carico: il mostro 1 carica tutti (lasciandoli con 1 di vita), il mostro 2
# li colpisce senza ucciderli e fa scattare le scariche, che uccidono: il
# colpo finale è di chi li aveva caricati, il mostro 1 (KILL_STATE).
func _run_charge() -> void:
	match _step:
		0:
			_hit(enemy_hp - 1.0, null, AttackInfo.SOURCE_NONE)
			var charge: AttackInfo = _attack(0.0, null, 1)
			charge.leaves_mark = false
			charge.charge_seconds = 10.0
			charge.technique = _token_techniques[1]
			area_damage_requested.emit(TechniqueData.Shape.CIRCLE, _tamer_pos, _tamer_pos, EVERYWHERE, charge)
			_next(0.3)
		1:
			_hit(0.5, null, 2)
			_next(0.3)
		2:
			_expect_kills("scarica del carico", 1, Horde.KILL_STATE, _token_techniques[1])
			_expect_xp_gain("scarica del carico", [0, group_size, 0])
			_start(Phase.ALL_OUT)


# All-Out: l'esperienza dei nemici a schermo si divide fra i tre mostri.
func _run_all_out() -> void:
	match _step:
		0:
			screen_damage_requested.emit(_attack(EVERYWHERE, null, AttackInfo.SOURCE_SQUAD))
			_next(0.3)
		1:
			var hit: int = _kills.size()
			_expect(hit > 0, "All-Out: nessun nemico a schermo")
			_expect_kills("All-Out", AttackInfo.SOURCE_SQUAD, Horde.KILL_HIT, null)
			var share: float = hit / 3.0
			_expect_xp_gain("All-Out", [share, share, share])
			_all_out_kills = hit
			# Chi era fuori dallo schermo se ne va senza autore.
			_hit(EVERYWHERE, null, AttackInfo.SOURCE_NONE)
			_start(Phase.SHOT)


# Colpo che vola: l'orda sa chi l'ha sparato (dal 2026-12-03), l'esperienza
# va al mostro che spara (qui il secondo).
func _run_shot() -> void:
	match _step:
		0:
			# Via i resti della prova di prima (nemici fuori dallo schermo, senza autore).
			_kills.clear()
			_unassigned_before = monster_levels.unassigned_xp
			for n: int in group_size:
				var target: Vector2 = horde.nearest_enemy_position(_tamer_pos, EVERYWHERE)
				if target.is_finite():
					horde.hit_first_enemy(target, 0.2, _attack(EVERYWHERE, null, 1))
			_next(0.3)
		1:
			_expect_kills("colpo che vola", 1, Horde.KILL_HIT, null)
			_expect_xp_gain("colpo che vola", [0, group_size, 0])
			var lost: float = monster_levels.unassigned_xp - _unassigned_before
			_expect(absf(lost) < TOLERANCE, "colpo che vola: %.2f di esperienza senza mostro invece di 0" % lost)
			_print_levels("Fine della prima parte")
			_start(Phase.GROWTH)


# --- Seconda parte: la squadra vera ----------------------------------------

# Squadra in campo (tutti al livello 1): misure, poi livelli, poi misure.
func _run_growth() -> void:
	match _step:
		0:
			squad.on_squad_chosen(squad_monsters)
			_next(0.3)
		1:
			var before: Array = _measure()
			var needed_two: float = monster_levels.needed_for(1) + monster_levels.needed_for(2) + 1.0
			_level_ups.fill(0)
			monster_levels.add_levels(0, growth_levels[0])
			monster_levels.add_xp(1, needed_two)
			monster_levels.add_levels(2, growth_levels[2])
			var after: Array = _measure()
			_check_growth(before, after)
			_next(0.1)
		2:
			_free_start_xp = _total_xp_all()
			_phase = Phase.FREE
			_time = 0.0
			_spawn_left = 0.0
			_cast_left = cast_every
			print("Partita libera: %d secondi con la squadra vera." % int(free_seconds))


# Per ogni mostro: [danno dell'attacco base, ricarica, misura dell'area e
# gittata della sua prima tecnica con area e gittata].
func _measure() -> Array:
	var values: Array = []
	for monster: int in 3:
		var technique: TechniqueData = _first_technique(monster)
		var area: float = technique.radius if technique.shape == TechniqueData.Shape.CIRCLE else (technique.width if technique.shape == TechniqueData.Shape.LINE else technique.angle_degrees)
		values.append([_base_damages[monster], technique.cooldown, area, technique.attack_range])
	return values


func _check_growth(before: Array, after: Array) -> void:
	var stats: Array[MonsterData.Stat] = [MonsterData.Stat.POWER, MonsterData.Stat.COOLDOWN, MonsterData.Stat.AREA, MonsterData.Stat.REACH]
	var names: PackedStringArray = ["danno", "ricarica", "area", "portata"]
	var expected_levels: PackedInt32Array = PackedInt32Array([1 + growth_levels[0], 3, 1 + growth_levels[2]])
	for monster: int in 3:
		var data: MonsterData = squad_monsters[monster]
		_expect(_level[monster] == expected_levels[monster], "crescita: %s al livello %d invece di %d" % [data.display_name, _level[monster], expected_levels[monster]])
		var ups: int = expected_levels[monster] - 1
		_expect(_level_ups[monster] == ups, "crescita: %s ha avvisato %d salite di livello invece di %d" % [data.display_name, _level_ups[monster], ups])
		var parts: PackedStringArray = PackedStringArray()
		for k: int in stats.size():
			var main: bool = stats[k] == data.growth_main_a or stats[k] == data.growth_main_b
			var growth: float = 1.0 + (stats_config.growth_main_per_level if main else stats_config.growth_other_per_level) * (_level[monster] - 1)
			var old_value: float = before[monster][k]
			var new_value: float = after[monster][k]
			var ratio: float = new_value / old_value if old_value != 0.0 else 1.0
			# La ricarica si divide: più alta la statistica, prima torna la tecnica.
			var expected: float = 1.0 / growth if stats[k] == MonsterData.Stat.COOLDOWN else growth
			if stats[k] == MonsterData.Stat.AREA and new_value >= 360.0:
				expected = ratio  # un cono non apre oltre il giro intero
			_expect(absf(ratio - expected) < TOLERANCE, "crescita: %s, %s x%.3f invece di x%.3f" % [data.display_name, names[k], ratio, expected])
			parts.append("%s %.2f -> %.2f (x%.2f%s)" % [names[k], old_value, new_value, ratio, ", profilo" if main else ""])
		print("Crescita: %s al livello %d: %s." % [data.display_name, _level[monster], ", ".join(parts)])
	_lines.append("crescita delle statistiche secondo il profilo")


# Partita libera: nemici, tecniche a turno, un All-Out; si contano le uccisioni.
func _update_free(delta: float) -> void:
	_time += delta
	_spawn_left -= delta
	if _spawn_left <= 0.0:
		_spawn_left = spawn_every
		if _enemy_count < max_enemies:
			horde.spawn(spawn_amount)
	_cast_left -= delta
	if _cast_left <= 0.0 and not _techniques.is_empty():
		_cast_left = cast_every
		_cast_next()
	if not _all_out_done and _time >= all_out_at:
		_all_out_done = true
		_press(&"debug_fill_all_out")
		_press(&"all_out")
	_print_left -= delta
	if _print_left <= 0.0:
		_print_left = 5.0
		_print_levels("A %d s" % int(_time))
	if _time >= free_seconds:
		_finish_free()


func _cast_next() -> void:
	var slot: int = _next_slot
	_next_slot = (_next_slot + 1) % _techniques.size()
	if slot < _cooldowns.size() and _cooldowns[slot] > 0.0:
		return
	var technique: TechniqueData = _techniques[slot]
	var monster: int = _owner_slots[slot]
	var origin: Vector2 = _positions[monster] if monster < _positions.size() else _tamer_pos
	var nearest: Vector2 = horde.nearest_enemy_position(origin, EVERYWHERE)
	var toward: Vector2 = nearest if nearest.is_finite() else origin + Vector2.UP
	var a: Vector2 = origin
	var b: Vector2 = origin
	match technique.shape:
		TechniqueData.Shape.CIRCLE:
			a = origin + (toward - origin).limit_length(technique.attack_range)
			b = a
		TechniqueData.Shape.LINE, TechniqueData.Shape.CONE:
			var direction: Vector2 = toward - origin
			direction = direction.normalized() if direction.length_squared() > 0.0001 else Vector2.UP
			b = origin + direction * technique.attack_range
	# In coda a Focus chiuso: parte subito (il lancio diretto non c'è più).
	squad.on_technique_confirmed(slot, a, b)


func _finish_free() -> void:
	_phase = Phase.DONE
	var gained: PackedFloat32Array = _total_xp_all()
	for monster: int in 3:
		var name: String = squad_monsters[monster].display_name
		var got: float = gained[monster] - _free_start_xp[monster]
		_expect(absf(got - _expected_xp[monster]) < TOLERANCE, "partita libera: %s ha preso %.2f di esperienza, le sue uccisioni ne valgono %.2f" % [name, got, _expected_xp[monster]])
		_expect(_base_attacks_by[monster] > 0, "partita libera: %s non ha lanciato attacchi base col suo nome" % name)
		print("Partita libera: %s: %d colpi finali d'attacco base, %d di tecnica, %d col danno nel tempo; esperienza %.2f (attesa %.2f); livello %d." % [
			name, _base_kills[monster], _technique_kills[monster], _over_time_kills[monster], got, _expected_xp[monster], _level[monster]])
	print("Partita libera: %d uccisioni dell'All-Out (divise), %d da reazioni; %d attacchi base controllati." % [_squad_kills, _reaction_kills, _base_attacks_seen])
	_expect(_wrong_technique_source == 0, "partita libera: %d uccisioni di tecnica date al mostro sbagliato" % _wrong_technique_source)
	_expect(_wrong_base_source == 0, "partita libera: %d attacchi base con l'autore sbagliato" % _wrong_base_source)
	_expect(_base_kills[0] + _base_kills[1] + _base_kills[2] > 0, "partita libera: nessun colpo finale d'attacco base")
	_expect(_technique_kills[0] + _technique_kills[1] + _technique_kills[2] > 0, "partita libera: nessuna uccisione di tecnica")
	_expect(_over_time_kills[0] + _over_time_kills[2] > 0, "partita libera: nessuna uccisione col danno nel tempo (fuoco del furetto, tagliola)")
	_expect(_squad_kills > 0, "partita libera: l'All-Out non ha ucciso nessuno")
	_lines.append("partita libera: autori giusti ed esperienza uguale alle uccisioni")
	_report()


# --- Segnali ---------------------------------------------------------------

func _on_enemies_defeated_by(sources: PackedInt32Array, techniques: Array[TechniqueData], kinds: Array[EnemyData], corrupted: PackedByteArray, causes: PackedByteArray, _positions: PackedVector2Array) -> void:
	for k: int in sources.size():
		_kills.append([sources[k], techniques[k], kinds[k], corrupted[k], causes[k]])
		if _phase == Phase.FREE:
			_count_free_kill(sources[k], techniques[k], causes[k])


func _count_free_kill(source: int, technique: TechniqueData, cause: int) -> void:
	var xp: float = monster_levels.config.xp_per_enemy
	if source >= 0:
		_expected_xp[source] += xp
		if cause == Horde.KILL_OVER_TIME:
			_over_time_kills[source] += 1
		elif cause == Horde.KILL_REACTION:
			_reaction_kills += 1
		elif technique == null:
			_base_kills[source] += 1
		else:
			_technique_kills[source] += 1
		if technique != null:
			var slot: int = _techniques.find(technique)
			if slot == -1 or _owner_slots[slot] != source:
				_wrong_technique_source += 1
	elif source == AttackInfo.SOURCE_SQUAD:
		_squad_kills += 1
		for monster: int in 3:
			_expected_xp[monster] += xp / 3.0


func _on_level_changed(monster: int, level: int, xp: float, _needed: float) -> void:
	if monster < 3:
		_level[monster] = level
		_xp[monster] = xp


func _on_techniques_ready(techniques: Array[TechniqueData], _owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_techniques = techniques
	_owner_slots = owner_slots


# Ogni attacco base ad area porta come autore il mostro del suo elemento.
func _on_base_area_attack_fired(_shape: TechniqueData.Shape, _a: Vector2, _b: Vector2, _size: float, attack: AttackInfo) -> void:
	_check_base_source(attack)


func _check_base_source(attack: AttackInfo) -> void:
	_base_attacks_seen += 1
	var owner: int = -1
	for monster: int in squad_monsters.size():
		if squad_monsters[monster].primary_type == attack.attack_type:
			owner = monster
	if owner != attack.source or attack.technique != null:
		_wrong_base_source += 1
	elif owner >= 0:
		_base_attacks_by[owner] += 1


# Il domatore non deve morire: qui conta l'esperienza.
func _on_tamer_hp_changed(hp: int, max_hp: int) -> void:
	if hp * 2 < max_hp:
		tamer.on_heal_requested(1.0)


# --- Aiuti -----------------------------------------------------------------

func _attack(damage: float, element: TypeData, source: int) -> AttackInfo:
	var attack: AttackInfo = AttackInfo.new(damage, element, false)
	attack.source = source
	return attack


func _hit(damage: float, element: TypeData, source: int) -> void:
	area_damage_requested.emit(TechniqueData.Shape.CIRCLE, _tamer_pos, _tamer_pos, EVERYWHERE, _attack(damage, element, source))


func _next(seconds: float) -> void:
	_step += 1
	_wait = seconds


# Tutte le uccisioni della prova sono di source, con quella causa e tecnica.
func _expect_kills(what: String, source: int, cause: int, technique: TechniqueData) -> void:
	var expected: int = _kills.size() if source == AttackInfo.SOURCE_SQUAD else group_size
	_expect(_kills.size() == expected, "%s: %d nemici sconfitti invece di %d" % [what, _kills.size(), expected])
	var wrong: int = 0
	for kill: Array in _kills:
		if kill[0] != source or kill[4] != cause or kill[1] != technique:
			wrong += 1
	_expect(wrong == 0, "%s: %d uccisioni con autore, causa o tecnica sbagliati" % [what, wrong])
	if wrong == 0 and _kills.size() == expected:
		_lines.append("%s: %d uccisioni dell'autore giusto" % [what, _kills.size()])


# L'esperienza di ogni mostro è salita di tanti nemici quanti dice gained.
func _expect_xp_gain(what: String, gained: Array) -> void:
	var now: PackedFloat32Array = _total_xp_all()
	for monster: int in 3:
		var got: float = now[monster] - _xp_before[monster]
		var expected: float = float(gained[monster]) * monster_levels.config.xp_per_enemy
		_expect(absf(got - expected) < TOLERANCE, "%s: il mostro %d ha preso %.2f di esperienza invece di %.2f" % [what, monster, got, expected])
	print("Prova %s: esperienza presa %.2f, %.2f, %.2f." % [what, now[0] - _xp_before[0], now[1] - _xp_before[1], now[2] - _xp_before[2]])


# Esperienza presa in tutto da ogni mostro (livelli passati più quella in corso).
func _total_xp_all() -> PackedFloat32Array:
	var totals: PackedFloat32Array = PackedFloat32Array()
	for monster: int in 3:
		var total: float = _xp[monster]
		for level: int in range(1, _level[monster]):
			total += monster_levels.needed_for(level)
		totals.append(total)
	return totals


# La prima tecnica del mostro che ha sia un'area sia una gittata (le misure
# della crescita); dal passo M4 la prima del furetto è la firma Riposte, che
# torna dal domatore e non ha né l'una né l'altra. Senza: la prima che ha.
func _first_technique(monster: int) -> TechniqueData:
	var first: TechniqueData = null
	for slot: int in _techniques.size():
		if _owner_slots[slot] != monster:
			continue
		var technique: TechniqueData = _techniques[slot]
		if first == null:
			first = technique
		var area: float = technique.radius if technique.shape == TechniqueData.Shape.CIRCLE else (technique.width if technique.shape == TechniqueData.Shape.LINE else technique.angle_degrees)
		if area > 0.0 and technique.attack_range > 0.0:
			return technique
	return first


func _press(action: StringName) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)


func _print_levels(when: String) -> void:
	var parts: PackedStringArray = PackedStringArray()
	for monster: int in 3:
		var name: String = squad_monsters[monster].display_name if _phase >= Phase.GROWTH else "mostro %d" % monster
		parts.append("%s liv. %d (%.1f/%.0f)" % [name, _level[monster], _xp[monster], monster_levels.needed_for(_level[monster])])
	print("%s: %s." % [when, ", ".join(parts)])


func _expect(ok: bool, failure: String) -> void:
	if not ok:
		_failures.append(failure)
		print("  NO: " + failure)


func _report() -> void:
	for line: String in _lines:
		print("  ok: " + line)
	if _failures.is_empty():
		print("Livelli dei mostri: tutto come previsto")
	else:
		print("Livelli dei mostri: %d cose non vanno:" % _failures.size())
		for failure: String in _failures:
			print("  - " + failure)


func _update_label() -> void:
	var text: String = "Prova: %s" % PHASE_NAMES[_phase]
	if _phase == Phase.FREE:
		text += "  (%d / %d s)" % [int(_time), int(free_seconds)]
	for monster: int in 3:
		var name: String = squad_monsters[monster].display_name if _phase >= Phase.GROWTH else "Mostro %d" % (monster + 1)
		text += "\n%s: livello %d, esperienza %.1f / %.0f" % [name, _level[monster], _xp[monster], monster_levels.needed_for(_level[monster])]
	if _phase >= Phase.FREE:
		text += "\nUccisioni: attacco base %d/%d/%d, tecniche %d/%d/%d, nel tempo %d/%d/%d, All-Out %d" % [
			_base_kills[0], _base_kills[1], _base_kills[2], _technique_kills[0], _technique_kills[1], _technique_kills[2],
			_over_time_kills[0], _over_time_kills[1], _over_time_kills[2], _squad_kills]
	if _phase == Phase.DONE:
		text += "\n" + ("Tutto come previsto" if _failures.is_empty() else "%d cose non vanno (vedi Output)" % _failures.size())
	_label.text = text
