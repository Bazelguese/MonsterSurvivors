extends Control
## Prova del passo V3 della vita dei mostri: i colpi degli élite feriscono i
## mostri che stanno nell'area. Sistemi veri: EliteAttacks (coi dati veri
## degli élite) e MonsterHealth, collegati come in main.tscn; l'élite, il
## domatore e i mostri li mette la prova (fa la parte di orda e squadra).
## Opzioni dopo "--":
##   --quit-at-end   si chiude dopo i controlli (codice 1 se qualcosa non va)

const STATS: MonsterStatsConfig = preload("res://data/config/monster_stats.tres")
const HEALTH: MonsterHealthConfig = preload("res://data/config/monster_health.tres")
const ELITE_CONFIG: EliteAttacksConfig = preload("res://data/config/elite_attacks.tres")
const CHART: TypeChart = preload("res://data/types/chart.tres")
const FIRE_ELITE: EnemyData = preload("res://data/enemies/fire_elite.tres")
const WATER_ELITE: EnemyData = preload("res://data/enemies/water_elite.tres")
const FURETTO: MonsterData = preload("res://data/monsters/furetto_mascherato.tres")
const MEDUSA: MonsterData = preload("res://data/monsters/medusa_ciclope.tres")
const TARTARUGA: MonsterData = preload("res://data/monsters/tartaruga_cyborg.tres")
const MARKS_SCENE: PackedScene = preload("res://scenes/target_marks.tscn")
## Vicino all'élite (che sta in 0, 0), alla portata di Flèche.
const NEAR: Array = [Vector2(3, 3), Vector2(-3, 3), Vector2(0, -4)]
const ELITE_ID: int = 7
const STEP: float = 0.05
const FAR: Vector2 = Vector2(40, 40)
const TOLERANCE: float = 0.01

var _checks: int = 0
var _failed: int = 0
var _lines: PackedStringArray = []
var _elite: EliteAttacks
var _health: MonsterHealth
var _squad: Array[MonsterData] = [FURETTO, MEDUSA, TARTARUGA]
var _telegraph: Dictionary = {}
var _landed: int = 0
var _tamer_hits: int = 0
var _struck: Array = []  # [mostro, danno, elemento, fisico]
var _targeted: Array = []  # [mostro, attacco, acceso]
var _marks: TargetMarks


func _ready() -> void:
	_check_fire_elite()
	_check_water_elite()
	_check_underground()
	_check_corrupted()
	_check_target_rhythm()
	_check_target_choice()
	_check_target_reach()
	_check_marks_follow_camera()
	var summary: String = "Élite contro i mostri: %s (%d controlli%s)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed]
	print(summary)
	var label := Label.new()
	label.text = summary + "\n\n" + "\n".join(_lines)
	label.position = Vector2(24, 24)
	label.add_theme_font_size_override("font_size", 15)
	add_child(label)
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failed += 1
	var line: String = ("[ok] " if ok else "[NO] ") + what
	print(line)
	_lines.append(line)


# Élite e vita dei mostri nuovi, collegati come in main.tscn.
func _fresh(kind: EnemyData) -> void:
	if _elite != null:
		_elite.queue_free()
		_health.queue_free()
	_elite = EliteAttacks.new()
	_elite.config = ELITE_CONFIG
	add_child(_elite)
	_elite.set_process(false)  # dopo add_child: entrando nella scena Godot lo riaccende
	_health = MonsterHealth.new()
	_health.config = HEALTH
	add_child(_health)
	_health.set_process(false)
	_elite.monster_struck.connect(_health.on_monster_struck)
	_elite.monster_struck.connect(func(m: int, damage: float, element: TypeData, physical: bool) -> void: _struck.append([m, damage, element, physical]))
	_elite.attack_telegraphed.connect(func(_attack: int, _id: int, technique: TechniqueData, shape: TechniqueData.Shape, a: PackedVector2Array, b: PackedVector2Array, size: float, _seconds: float) -> void:
		_telegraph = {"technique": technique, "shape": shape, "a": a, "b": b, "size": size})
	_elite.attack_landed.connect(func(_attack: int, _id: int, _t: TechniqueData, _s: TechniqueData.Shape, _a: PackedVector2Array, _b: PackedVector2Array, _size: float, _color: Color, _hit: bool) -> void: _landed += 1)
	_elite.tamer_hit.connect(func(_damage: float) -> void: _tamer_hits += 1)
	_elite.monster_targeted.connect(func(m: int, attack: int, active: bool) -> void: _targeted.append([m, attack, active]))
	if _marks != null:
		_marks.queue_free()
	_marks = MARKS_SCENE.instantiate()
	add_child(_marks)
	_elite.monster_targeted.connect(_marks.on_monster_targeted)
	_targeted.clear()
	for i: int in _squad.size():
		var data: MonsterData = _squad[i]
		_health.on_vitals_changed(i, STATS.max_life(data.life), STATS.defense_share(data.defense), STATS.defense_share(data.magic_defense), data.elements())
	_telegraph = {}
	_landed = 0
	_tamer_hits = 0
	_struck.clear()
	_set_tamer(Vector2(2, 0))
	_elite.on_elite_spawned(ELITE_ID, kind, Vector2.ZERO)
	_elite.on_elites_changed(PackedInt32Array([ELITE_ID]), PackedVector2Array([Vector2.ZERO]), PackedFloat32Array([100.0]), PackedFloat32Array([100.0]), PackedInt32Array([0]), PackedInt32Array([3]), PackedByteArray([0]), PackedFloat32Array([0.0]), PackedByteArray([0]))
	_place([FAR, FAR + Vector2(3, 0), FAR + Vector2(6, 0)])


func _set_tamer(at: Vector2) -> void:
	_elite.on_tamer_position_changed(Vector3(at.x, 0.0, at.y))
	_health.on_tamer_position_changed(Vector3(at.x, 0.0, at.y))


func _place(positions: Array) -> void:
	var packed := PackedVector2Array()
	for p: Vector2 in positions:
		packed.append(p)
	_elite.on_monster_positions_changed(packed)
	_health.on_monster_positions_changed(packed)
	if _marks != null:
		_marks.on_monster_positions_changed(packed)


# Fa andare il tempo finché l'élite segna un'area (al massimo "limit" secondi).
func _until_telegraph(limit: float = 10.0) -> bool:
	_telegraph = {}
	var t: float = 0.0
	while _telegraph.is_empty() and t < limit:
		_elite._process(STEP)
		t += STEP
	return not _telegraph.is_empty()


# Fa andare il tempo finché il colpo segnato parte.
func _until_landed(limit: float = 5.0) -> bool:
	var before: int = _landed
	var t: float = 0.0
	while _landed == before and t < limit:
		_elite._process(STEP)
		t += STEP
	return _landed > before


# Un punto dentro la prima area segnata.
func _inside_point() -> Vector2:
	var a: Vector2 = (_telegraph["a"] as PackedVector2Array)[0]
	var b: Vector2 = (_telegraph["b"] as PackedVector2Array)[0]
	return a if _telegraph["shape"] == TechniqueData.Shape.CIRCLE else a.lerp(b, 0.5)


func _expected(damage: float, element: TypeData, data: MonsterData, physical: bool) -> float:
	var cut: float = STATS.defense_share(data.defense if physical else data.magic_defense)
	return MonsterStatsConfig.damage_to_monster(damage, element, data.elements(), cut, CHART)


func _check_fire_elite() -> void:
	_fresh(FIRE_ELITE)
	_check(_until_telegraph(), "l'élite di Fuoco segna un'area per attaccare il domatore")
	var technique: TechniqueData = _telegraph["technique"]
	var inside: Vector2 = _inside_point()
	# Medusa e tartaruga dentro l'area, il furetto lontano.
	_place([FAR, inside + Vector2(0.2, 0.0), inside - Vector2(0.2, 0.0)])
	_check(_until_landed(), "il colpo (%s) parte" % technique.display_name)
	var hit: PackedInt32Array = PackedInt32Array()
	for s: Array in _struck:
		hit.append(s[0])
	_check(hit.has(1) and hit.has(2) and not hit.has(0), "prende i due mostri dentro l'area (medusa e tartaruga), non il furetto lontano")
	_check(_tamer_hits == 1, "e prende anche il domatore, che era dentro")
	var damage: float = FIRE_ELITE.elite_attack_damage
	_check(_struck.size() > 0 and is_equal_approx(_struck[0][1], damage) and _struck[0][2] == technique.type and _struck[0][3] == technique.is_physical(), "il colpo porta il danno dell'élite (%.0f), l'elemento della mossa e se è fisica (%s: %s)" % [damage, technique.display_name, "fisica" if technique.is_physical() else "magica"])
	var medusa_lost: float = _max_life_of(MEDUSA) - _health.life_of(1)
	var turtle_lost: float = _max_life_of(TARTARUGA) - _health.life_of(2)
	var medusa_want: float = _expected(damage, technique.type, MEDUSA, technique.is_physical())
	var turtle_want: float = _expected(damage, technique.type, TARTARUGA, technique.is_physical())
	_check(absf(medusa_lost - medusa_want) <= TOLERANCE, "la medusa (Acqua, resiste al Fuoco) perde %.2f (attesi %.2f)" % [medusa_lost, medusa_want])
	_check(absf(turtle_lost - turtle_want) <= TOLERANCE, "la tartaruga (Metallo, debole al Fuoco, Difesa 5) perde %.2f (attesi %.2f)" % [turtle_lost, turtle_want])
	_check(is_equal_approx(_health.life_of(0), _max_life_of(FURETTO)), "il furetto lontano ha la vita piena")
	# Secondo colpo con il domatore fuori dall'area: i mostri dentro lo prendono lo stesso.
	_struck.clear()
	_check(_until_telegraph(), "l'élite segna un secondo attacco")
	var second: Vector2 = _inside_point()
	_place([second, FAR, FAR + Vector2(3, 0)])
	_set_tamer(FAR + Vector2(-5, 0))
	_until_landed()
	_check(_struck.size() == 1 and _struck[0][0] == 0, "se il domatore scappa, il mostro rimasto nell'area (il furetto) prende il colpo lo stesso")


func _check_water_elite() -> void:
	_fresh(WATER_ELITE)
	_check(_until_telegraph(), "l'élite d'Acqua segna un'area")
	var technique: TechniqueData = _telegraph["technique"]
	_place([FAR, FAR + Vector2(3, 0), _inside_point()])
	_until_landed()
	var lost: float = _max_life_of(TARTARUGA) - _health.life_of(2)
	var magic: float = _expected(WATER_ELITE.elite_attack_damage, technique.type, TARTARUGA, false)
	var physical: float = _expected(WATER_ELITE.elite_attack_damage, technique.type, TARTARUGA, true)
	_check(not technique.is_physical() and absf(lost - magic) <= TOLERANCE and absf(magic - physical) > 1.0, "%s è magica: sulla tartaruga conta la Difesa magica (2) e non la Difesa (5): perde %.2f, non %.2f" % [technique.display_name, lost, physical])


func _check_underground() -> void:
	_fresh(FIRE_ELITE)
	_until_telegraph()
	_place([_inside_point(), FAR, FAR + Vector2(3, 0)])
	_elite.on_burrow_changed(0, true, _inside_point())
	_until_landed()
	_check(_struck.is_empty(), "un mostro sotto terra (la talpa che scava) non viene preso")
	_elite.on_burrow_changed(0, false, _inside_point())
	_until_telegraph()
	_place([_inside_point(), FAR, FAR + Vector2(3, 0)])
	_until_landed()
	_check(_struck.size() == 1, "tornato fuori, sì")


func _check_corrupted() -> void:
	_fresh(FIRE_ELITE)
	_elite.on_elites_dealt_changed(PackedInt32Array([ELITE_ID]), PackedFloat32Array([1.5]))
	_until_telegraph()
	_place([FAR, FAR + Vector2(3, 0), _inside_point()])
	_until_landed()
	_check(_struck.size() == 1 and is_equal_approx(_struck[0][1], FIRE_ELITE.elite_attack_damage * 1.5), "un élite corrotto (danno x1,5) colpisce più forte anche i mostri")


static func _max_life_of(data: MonsterData) -> float:
	return STATS.max_life(data.life)


# --- Passo V4: il bersaglio scelto ------------------------------------------

# Un attacco intero: segnato e partito. Il mostro mirato (-1 = il domatore).
func _one_attack() -> int:
	var before: int = _targeted.size()
	_until_telegraph()
	var target: int = -1
	for k: int in range(before, _targeted.size()):
		if _targeted[k][2]:
			target = _targeted[k][0]
	_until_landed()
	return target


func _near_positions() -> Array:
	return [NEAR[0], NEAR[1], NEAR[2]]


func _check_target_rhythm() -> void:
	_fresh(FIRE_ELITE)
	_place(_near_positions())
	var targets: Array = []
	for k: int in 3:
		targets.append(_one_attack())
	_check(targets == [-1, -1, -1], "se nessun mostro gli ha fatto danno, l'élite attacca sempre il domatore")
	_fresh(FIRE_ELITE)
	_place(_near_positions())
	_elite.on_elite_damaged_by(ELITE_ID, 2, 50.0)
	_elite.on_elite_damaged_by(ELITE_ID, 1, 10.0)
	targets.clear()
	for k: int in 6:
		targets.append(_one_attack())
	_check(targets == [-1, -1, 2, -1, -1, 2], "un attacco su tre (il terzo, il sesto) va sul mostro che gli ha fatto più danno, la tartaruga (%s)" % str(targets))


func _check_target_choice() -> void:
	_fresh(FIRE_ELITE)
	_place(_near_positions())
	_elite.on_elite_damaged_by(ELITE_ID, 2, 50.0)
	_elite.on_elite_damaged_by(ELITE_ID, 1, 10.0)
	_one_attack()
	_one_attack()
	# Il terzo: segnato sulla tartaruga.
	_until_telegraph()
	var turtle: Vector2 = NEAR[2]
	_check(EliteAttacks.inside(_telegraph["shape"], _telegraph["a"], _telegraph["b"], _telegraph["size"], turtle), "l'area del terzo attacco è sulla tartaruga")
	var shown: Array[Dictionary] = _marks.shown_marks()
	_check(shown.size() == 1 and shown[0]["monster"] == 2, "sopra la tartaruga compare il segno del bersaglio, e solo lì")
	if shown.size() == 1:
		var mark: Vector3 = shown[0]["position"]
		_check(Vector2(mark.x, mark.z).distance_to(turtle) < 2.0 and mark.y > 1.0, "il segno sta sopra la sua testa (%.1f, %.1f, %.1f)" % [mark.x, mark.y, mark.z])
	_struck.clear()
	_until_landed()
	_check(_marks.shown_marks().is_empty(), "quando il colpo parte il segno sparisce")
	_check(_struck.size() == 1 and _struck[0][0] == 2, "e il colpo prende la tartaruga (che non schiva da sola)")
	# A terra non si mira: tocca a chi viene dopo (il secondo per danno).
	_elite.on_monster_knocked_out(2)
	_one_attack()
	_one_attack()
	_check(_one_attack() == 1, "con la tartaruga a terra, il terzo attacco va sulla medusa (la seconda per danno)")
	_elite.on_monster_revived(2, false)
	_elite.on_burrow_changed(2, true, NEAR[2])
	_one_attack()
	_one_attack()
	_check(_one_attack() == 1, "nemmeno un mostro sotto terra si mira")


func _check_target_reach() -> void:
	_fresh(FIRE_ELITE)
	_place([FAR, NEAR[1], NEAR[2]])
	_elite.on_elite_damaged_by(ELITE_ID, 0, 80.0)
	_one_attack()
	_one_attack()
	_check(_one_attack() == -1, "se nessuna mossa arriva fino al mostro (il furetto lontano), l'élite attacca il domatore")
	_place(_near_positions())
	_check(_one_attack() == 0, "e all'attacco dopo, col furetto di nuovo vicino, tocca a lui")
	_check(_one_attack() == -1, "poi si riparte: altri due sul domatore")


func _check_marks_follow_camera() -> void:
	_fresh(FIRE_ELITE)
	_place(_near_positions())
	_marks.on_monster_targeted(1, 99, true)
	for tilt_turn: Vector2 in [Vector2(55, 0), Vector2(30, 20), Vector2(30, -20)]:
		_marks.on_camera_tilt_changed(tilt_turn.x)
		_marks.on_camera_turn_changed(tilt_turn.y)
		var want: Basis = CameraConfig.sprite_basis(tilt_turn.x, tilt_turn.y)
		var shown: Array[Dictionary] = _marks.shown_marks()
		_check(shown.size() == 1 and (shown[0]["up"] as Vector3).is_equal_approx(want.y.normalized()) and (shown[0]["normal"] as Vector3).is_equal_approx(want.z.normalized()), "il segno segue la camera (inclinazione %d°, rotazione %d°), come gli sprite" % [tilt_turn.x, tilt_turn.y])
	_marks.on_monster_targeted(1, 99, false)
	_check(_marks.shown_marks().is_empty(), "finito l'attacco, il segno si spegne")
