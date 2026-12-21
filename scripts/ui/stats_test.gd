extends CanvasLayer
## Scena di prova del passo 15: le statistiche dei mostri in azione.
## Ascolta i segnali della squadra e misura, per ogni mostro, danno e
## intervallo dell'attacco base, gittata e area dei colpi, velocità di
## movimento e i numeri delle tecniche in campo (gli stessi che vedono mira e
## ruota). Li confronta con quelli attesi (numero del file per il moltiplicatore
## della statistica) e scrive OK o DIVERSO a schermo e nel pannello Output.
## Dopo card_after secondi applica le carte di prova, per vedere che una carta
## e una statistica sulla stessa tecnica si sommano senza ripetersi: carte di
## un numero preciso e potenziamenti veri (passo M9: la crescita del
## potenziamento si somma sul numero del file, +20% e +20% = +40%), mescolati.

## Per far arrivare le carte di prova alla squadra.
signal card_applied(card: CardData)

const STAT_SHORT: PackedStringArray = ["Pot", "VelA", "Ric", "Area", "Port", "Mov"]
## Scarto ammesso sui numeri. L'intervallo può sgarrare di un frame: lo
## scarto ammesso è il frame più lungo visto, più questo margine.
const NUMBER_TOLERANCE: float = 0.01
const INTERVAL_MARGIN: float = 0.005
## Velocità: scarto relativo ammesso, e sotto quale velocità il mostro è fermo.
const SPEED_TOLERANCE: float = 0.03
const STILL_SPEED: float = 0.5
## Un mostro è "sul bordo dell'Attorno" se ne dista meno di tanto (unità).
const EDGE_TOLERANCE: float = 0.02
## I primi secondi non si misura la velocità: i mostri si piazzano.
const SPEED_WARMUP: float = 0.5
const LABEL_REFRESH: float = 0.5

## Come le statistiche diventano numeri: lo stesso file della squadra.
@export var stats_config: MonsterStatsConfig
## La gittata dei colpi che volano (PROJECTILE e BOUNCING).
@export var projectile_config: ProjectileConfig
## Le carte da provare, applicate in ordine dopo card_after secondi di gioco.
@export var cards: Array[CardData] = []
@export var card_after: float = 2.0
## I tipi di potenziamento, per i numeri attesi delle carte di potenziamento.
@export var move_upgrades: MoveUpgradesConfig
## Dopo quanti secondi di gioco scrivere il resoconto nel pannello Output.
@export var report_after: float = 15.0

@onready var _label: Label = %Report

var _clock: float = 0.0
var _sim_speed: float = 1.0
var _cards_done: bool = false
var _reported: bool = false
var _label_timer: float = 0.0
var _mismatches: int = 0
var _longest_frame: float = 0.0  # in secondi di gioco

# La squadra, uno per slot, e le sue tecniche in campo.
var _monsters: Array[MonsterData] = []
var _techniques: Array[TechniqueData] = []
var _owner_slots: PackedInt32Array = PackedInt32Array()
var _applied: Array[CardData] = []
# Misure dell'attacco base, una voce per slot.
var _last_fire: PackedFloat32Array = PackedFloat32Array()
var _min_interval: PackedFloat32Array = PackedFloat32Array()
var _shots: PackedInt32Array = PackedInt32Array()
var _damage: PackedFloat32Array = PackedFloat32Array()
var _reach: PackedFloat32Array = PackedFloat32Array()  # quanto arriva il colpo
var _size: PackedFloat32Array = PackedFloat32Array()  # quanto è grande l'area (0 = nessuna)
var _speeds: Array[PackedFloat32Array] = []
# La velocità dell'ultimo frame, che si conta solo se nel frame dopo il mostro
# si muove ancora: nel frame in cui arriva fa solo il pezzo di strada che
# manca, e con i frame lunghi (macchina carica) quei pezzi abbassavano la
# mediana dei mostri lenti che camminano a tratti (-1 = nessuna).
var _pending_speeds: PackedFloat32Array = PackedFloat32Array()
# Frame non contati perché il mostro scivolava sul bordo dell'Attorno.
var _edge_frames: int = 0
# La squadra della scena (solo per sapere chi scivola sul bordo dell'Attorno).
@onready var _squad: Squad = get_node_or_null("../Squad") as Squad
var _last_positions: PackedVector2Array = PackedVector2Array()
var _base_damages: PackedFloat32Array = PackedFloat32Array()


func _process(delta: float) -> void:
	_clock += delta * _sim_speed
	_longest_frame = maxf(_longest_frame, delta * _sim_speed)
	if not _cards_done and _clock >= card_after:
		_cards_done = true
		for card: CardData in cards:
			_applied.append(card)
			card_applied.emit(card)
	_label_timer -= delta
	if _label_timer <= 0.0:
		_label_timer = LABEL_REFRESH
		_label.text = _report()
	if not _reported and _clock >= report_after:
		_reported = true
		_label.text = _report()
		print(_label.text)
		if _mismatches == 0:
			print("Statistiche: tutto come previsto.")
		else:
			push_error("Statistiche: %d valori diversi dal previsto." % _mismatches)


## Da collegare al segnale techniques_ready della squadra.
func on_techniques_ready(techniques: Array[TechniqueData], owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_techniques = techniques
	_owner_slots = owner_slots
	_monsters.clear()
	for k: int in owners.size():
		var slot: int = owner_slots[k]
		while _monsters.size() <= slot:
			_monsters.append(null)
		_monsters[slot] = owners[k]
	var count: int = _monsters.size()
	_last_fire.resize(count)
	_last_fire.fill(-1.0)
	_min_interval.resize(count)
	_min_interval.fill(INF)
	_shots.resize(count)
	_shots.fill(0)
	_damage.resize(count)
	_reach.resize(count)
	_size.resize(count)
	_speeds.clear()
	for i: int in count:
		_speeds.append(PackedFloat32Array())
	_pending_speeds.resize(count)
	_pending_speeds.fill(-1.0)


## Da collegare al segnale base_damages_changed della squadra.
## Vita dei mostri (passo V3): vita massima e difese che la squadra manda a
## MonsterHealth, per mostro: [vita, difesa, difesa magica, elementi].
var _vitals: Dictionary = {}


func on_monster_vitals_changed(monster: int, max_life: float, defense_cut: float, magic_cut: float, elements: Array[TypeData]) -> void:
	_vitals[monster] = [max_life, defense_cut, magic_cut, elements]


func on_base_damages_changed(damages: PackedFloat32Array) -> void:
	_base_damages = damages


## Da collegare al segnale base_attack_fired della squadra.
func on_base_attack_fired(_origin: Vector2, _direction: Vector2, attack: AttackInfo, homing: bool, max_range: float, bounces: int, _bounce_range: float) -> void:
	var kind: MonsterData.BaseAttack = MonsterData.BaseAttack.PROJECTILE
	if homing:
		kind = MonsterData.BaseAttack.HOMING
	elif bounces > 0:
		kind = MonsterData.BaseAttack.BOUNCING
	_record(_slot_with(kind), attack.damage, max_range, 0.0)


## Da collegare al segnale base_area_attack_fired della squadra.
func on_base_area_attack_fired(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo) -> void:
	match shape:
		TechniqueData.Shape.CONE:
			_record(_slot_with(MonsterData.BaseAttack.CONE), attack.damage, a.distance_to(b), size)
		TechniqueData.Shape.LINE:
			_record(_slot_with(MonsterData.BaseAttack.JET), attack.damage, a.distance_to(b), size)
		_:
			# Un cerchio: colpo a terra o radice, se la misura torna; se no è
			# un altro colpo (per esempio di una passiva), che qui non si misura.
			for kind: MonsterData.BaseAttack in [MonsterData.BaseAttack.GROUND_SLAM, MonsterData.BaseAttack.ROOT]:
				var slot: int = _slot_with(kind)
				if slot != -1 and absf(size - _expected_size(slot)) < NUMBER_TOLERANCE:
					_record(slot, attack.damage, 0.0, size)


## Da collegare al segnale monster_positions_changed della squadra.
func on_monster_positions_changed(positions: PackedVector2Array) -> void:
	var sim_delta: float = get_process_delta_time() * _sim_speed
	if _last_positions.size() == positions.size() and sim_delta > 0.0 and _clock > SPEED_WARMUP:
		for i: int in mini(positions.size(), _speeds.size()):
			var speed: float = positions[i].distance_to(_last_positions[i]) / sim_delta
			if _on_around_edge(i):
				# Scivola lungo il bordo dell'Attorno (il gruppo di nemici è
				# addosso al domatore): il passo viene riportato sul cerchio ed
				# è più corto. Non è la sua velocità: non si conta.
				_edge_frames += 1
				_pending_speeds[i] = -1.0
			elif speed > STILL_SPEED:
				if _pending_speeds[i] >= 0.0:
					_speeds[i].append(_pending_speeds[i])
				_pending_speeds[i] = speed
			else:
				_pending_speeds[i] = -1.0
	_last_positions = positions.duplicate()


# Se il mostro i è sul bordo del cerchio dell'Attorno che i mostri del Campo
# non attraversano (come in Squad._step_around_circle).
func _on_around_edge(i: int) -> bool:
	if _squad == null or i >= _squad.monsters.size() or i >= _squad._offsets.size():
		return false
	var keep_out: float = _squad._around_radius + _squad.monsters[i].radius
	return absf(_squad._offsets[i].length() - keep_out) < EDGE_TOLERANCE


## Da collegare al segnale sim_speed_changed del sistema Tempo.
func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


# --- Misure ----------------------------------------------------------------

func _record(slot: int, damage: float, reach: float, size: float) -> void:
	if slot == -1:
		return
	if _last_fire[slot] >= 0.0:
		_min_interval[slot] = minf(_min_interval[slot], _clock - _last_fire[slot])
	_last_fire[slot] = _clock
	_shots[slot] += 1
	_damage[slot] = damage
	_reach[slot] = reach
	_size[slot] = size


func _slot_with(kind: MonsterData.BaseAttack) -> int:
	for i: int in _monsters.size():
		if _monsters[i] != null and _monsters[i].base_attack_kind == kind:
			return i
	return -1


func _mult(slot: int, stat: MonsterData.Stat) -> float:
	return stats_config.scale_multipliers[_monsters[slot].stat_value(stat)]


# Quanto arriva il colpo dell'attacco base, se lo si misura (0 = no).
func _expected_reach(slot: int) -> float:
	var data: MonsterData = _monsters[slot]
	var reach: float = _mult(slot, MonsterData.Stat.REACH)
	match data.base_attack_kind:
		MonsterData.BaseAttack.CONE, MonsterData.BaseAttack.JET, MonsterData.BaseAttack.HOMING:
			return data.base_attack_range * reach
		MonsterData.BaseAttack.PROJECTILE, MonsterData.BaseAttack.BOUNCING:
			return projectile_config.attack_range * reach
	return 0.0


# Quanto è grande l'area dell'attacco base (0 = non ha area).
func _expected_size(slot: int) -> float:
	var data: MonsterData = _monsters[slot]
	var area: float = _mult(slot, MonsterData.Stat.AREA)
	match data.base_attack_kind:
		MonsterData.BaseAttack.GROUND_SLAM:
			return data.base_attack_range * area
		MonsterData.BaseAttack.CONE:
			return minf(data.base_attack_angle_degrees * area, 360.0)
		MonsterData.BaseAttack.JET:
			return data.base_attack_width * area
		MonsterData.BaseAttack.ROOT:
			return data.base_attack_radius * area
	return 0.0


# --- Resoconto -------------------------------------------------------------

func _report() -> String:
	_mismatches = 0
	var lines: PackedStringArray = PackedStringArray()
	for slot: int in _monsters.size():
		var data: MonsterData = _monsters[slot]
		if data == null:
			continue
		var stats: PackedStringArray = PackedStringArray()
		for stat: int in STAT_SHORT.size():
			stats.append("%s %d" % [STAT_SHORT[stat], data.stat_value(stat as MonsterData.Stat)])
		lines.append("%s   (%s)" % [data.display_name, " · ".join(stats)])
		var parts: PackedStringArray = PackedStringArray()
		if _shots[slot] == 0:
			parts.append("nessun colpo ancora")
		else:
			parts.append(_check("danno", _damage[slot], data.base_damage * _mult(slot, MonsterData.Stat.POWER), NUMBER_TOLERANCE))
			if _shots[slot] > 1:
				parts.append(_check("intervallo", _min_interval[slot], data.base_attack_interval / _mult(slot, MonsterData.Stat.ATTACK_SPEED), _longest_frame + INTERVAL_MARGIN))
			if _expected_reach(slot) > 0.0:
				parts.append(_check("portata", _reach[slot], _expected_reach(slot), NUMBER_TOLERANCE))
			if _expected_size(slot) > 0.0:
				parts.append(_check("area", _size[slot], _expected_size(slot), NUMBER_TOLERANCE))
		lines.append("  attacco base: " + ", ".join(parts))
		var speed_expected: float = data.move_speed * _mult(slot, MonsterData.Stat.MOVE_SPEED)
		if _speeds[slot].is_empty():
			lines.append("  movimento: non si è ancora mosso (atteso %.2f)" % speed_expected)
		else:
			var sorted: PackedFloat32Array = _speeds[slot].duplicate()
			sorted.sort()
			var median: float = sorted[floori(sorted.size() / 2.0)]
			lines.append("  movimento: " + _check("velocità", median, speed_expected, speed_expected * SPEED_TOLERANCE))
		for k: int in _techniques.size():
			if _owner_slots[k] == slot:
				lines.append("  " + _technique_line(k, slot))
		# Vita dei mostri: livello 1, stadio 1, nessuna carta su Vita e difese.
		if not _vitals.has(slot):
			_mismatches += 1
			lines.append("  vita e difese: la squadra non le ha mandate (DIVERSO)")
		else:
			var v: Array = _vitals[slot]
			var vparts: PackedStringArray = PackedStringArray()
			vparts.append(_check("vita", v[0], stats_config.max_life(data.life), NUMBER_TOLERANCE))
			vparts.append(_check("difesa", v[1], stats_config.defense_share(data.defense), NUMBER_TOLERANCE))
			vparts.append(_check("difesa magica", v[2], stats_config.defense_share(data.magic_defense), NUMBER_TOLERANCE))
			vparts.append(_check("elementi", (v[3] as Array).size(), data.elements().size(), 0.0))
			lines.append("  vita e difese: " + ", ".join(vparts))
	if not _base_damages.is_empty():
		var total: float = 0.0
		var expected: float = 0.0
		for slot: int in _monsters.size():
			total += _base_damages[slot]
			expected += _monsters[slot].base_damage * _mult(slot, MonsterData.Stat.POWER)
		lines.append("All-Out: " + _check("somma degli attacchi base", total, expected, NUMBER_TOLERANCE))
	var cards_text: String = "carte applicate: %d" % _applied.size() if _cards_done else "carte dopo %.0f s" % card_after
	lines.append("%s · tempo di gioco %.1f s · frame sul bordo dell'Attorno non contati: %d · valori diversi: %d" % [cards_text, _clock, _edge_frames, _mismatches])
	return "\n".join(lines)


# Una tecnica in campo: ogni numero toccato da una statistica (o da una carta)
# confrontato con quello del file, carte e moltiplicatore.
func _technique_line(k: int, slot: int) -> String:
	var live: TechniqueData = _techniques[k]
	# Il file da cui viene la copia in campo (dal passo M4 le mosse stanno nei
	# posti della squadra, non più negli stadi).
	var source: TechniqueData = live.source_file()
	var power: float = _mult(slot, MonsterData.Stat.POWER)
	var area: float = _mult(slot, MonsterData.Stat.AREA)
	var parts: PackedStringArray = PackedStringArray()
	if source.damage > 0.0:
		parts.append(_check("danno", live.damage, _with_cards(source, &"damage") * power, NUMBER_TOLERANCE))
	if source.damage_per_second > 0.0:
		parts.append(_check("danno/s", live.damage_per_second, _with_cards(source, &"damage_per_second") * power, NUMBER_TOLERANCE))
	parts.append(_check("ricarica", live.cooldown, _with_cards(source, &"cooldown") / _mult(slot, MonsterData.Stat.COOLDOWN), NUMBER_TOLERANCE))
	if source.shape != TechniqueData.Shape.NO_AIM:
		parts.append(_check("gittata", live.attack_range, _with_cards(source, &"attack_range") * _mult(slot, MonsterData.Stat.REACH), NUMBER_TOLERANCE))
	match source.shape:
		TechniqueData.Shape.CIRCLE:
			parts.append(_check("raggio", live.radius, _with_cards(source, &"radius") * area, NUMBER_TOLERANCE))
		TechniqueData.Shape.LINE:
			parts.append(_check("larghezza", live.width, _with_cards(source, &"width") * area, NUMBER_TOLERANCE))
		TechniqueData.Shape.CONE:
			parts.append(_check("apertura", live.angle_degrees, minf(_with_cards(source, &"angle_degrees") * area, 360.0), NUMBER_TOLERANCE))
		TechniqueData.Shape.NO_AIM:
			if source.radius > 0.0:
				parts.append(_check("raggio", live.radius, _with_cards(source, &"radius") * area, NUMBER_TOLERANCE))
	if source.effect in [TechniqueData.Effect.DASH, TechniqueData.Effect.DASH_AND_BURN, TechniqueData.Effect.DASH_TO_TAMER]:
		parts.append(_check("scatto", live.dash_speed, _with_cards(source, &"dash_speed") * _mult(slot, MonsterData.Stat.MOVE_SPEED), NUMBER_TOLERANCE))
	if source.duration > 0.0:
		# La durata non è una statistica: cambia solo con le carte.
		parts.append(_check("durata", live.duration, _with_cards(source, &"duration"), NUMBER_TOLERANCE))
	return "%s: %s" % [source.display_name, ", ".join(parts)]


# Il numero del file dopo le carte già applicate a quella tecnica: le carte di
# un numero lo moltiplicano, i potenziamenti (contati per tipo) lo portano a
# (1 + step x volte) volte.
func _with_cards(source: TechniqueData, property: StringName) -> float:
	var value: float = source.get(property)
	var times: Dictionary = {}
	for card: CardData in _applied:
		if card.technique != source:
			continue
		if card.kind == CardData.Kind.UPGRADE:
			times[card.upgrade] = int(times.get(card.upgrade, 0)) + 1
		elif card.property == property:
			value = card.apply_to(value)
	for id: StringName in times.keys():
		var kind: MoveUpgradeData = move_upgrades.kind(id)
		if kind.properties.has(String(property)):
			value *= kind.factor(times[id])
	return value


func _check(what: String, measured: float, expected: float, tolerance: float) -> String:
	if absf(measured - expected) <= tolerance:
		return "%s %.2f OK" % [what, measured]
	_mismatches += 1
	return "%s %.2f DIVERSO (atteso %.2f)" % [what, measured, expected]
