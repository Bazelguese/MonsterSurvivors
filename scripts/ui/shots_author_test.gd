extends CanvasLayer
## Scena di prova del passo 26-bis: le tre decisioni di Davide del 2026-12-03.
## Squadra: colibrì, tasso, tartaruga. Gioca da sola e scrive ogni controllo
## nel pannello Output ("[ok]" oppure "[NO]"):
## 1. un ago del colibrì che uccide dà l'esperienza al colibrì (i colpi che
##    volano sanno chi li ha sparati: hit_first_enemy riceve il colpo intero);
## 2. Preda: colpo dopo colpo sullo stesso nemico il danno cresce fino al
##    limite, su un altro nemico riparte da zero; gli aghi veri la portano;
## 3. un colpo che vola con degli stati (terrore e bruciatura) li mette, a nome
##    del mostro che l'ha sparato, e il terrore conta per l'impresa del tasso;
## 4. il tasso evolve allo stadio 2 al livello 6 senza l'impresa (non al 5);
## 5. il nemico preso dalla tagliola della tartaruga resta inchiodato: la folla
##    che passa e una spinta forte non lo spostano; finita la tagliola riparte.
## Alla fine: "Colpi con l'autore: tutto come previsto" oppure l'elenco di cosa
## non va. Con -- --quit-at-end si chiude da sola.

## Colibrì, tasso, tartaruga: i loro slot.
const HUMMINGBIRD: int = 0
const BADGER: int = 1
const TURTLE: int = 2
## Tentativi della prova 5 se la folla non arriva attorno alla tagliola.
const TRAP_ATTEMPTS: int = 3
## Le specie dei nemici di prova (in enemy_types dell'orda).
const TARGET: int = 0
const FRAGILE: int = 1
## Colpi di prova piccolissimi: il numero del danno si riconosce dagli altri.
const PROBE_DAMAGE: float = 0.01
const PROBE_LIMIT: float = 0.1
const TOLERANCE: float = 0.001
const EVERYWHERE: float = 1000.0
## Per quanti secondi di gioco aspettare al massimo una ricarica.
const WAIT_LIMIT: float = 30.0

static var _quit_at_end: bool = false

## Colibrì, tasso, tartaruga.
@export var squad_members: Array[MonsterData] = []
@export var squad: Squad
@export var horde: Horde
@export var combat: CombatSystem
@export var projectiles: Projectiles
@export var monster_levels: MonsterLevels
@export var evolution: EvolutionSystem
@export var tamer: Tamer

var _failures: PackedStringArray = PackedStringArray()
var _checks: int = 0
var _techniques: Array[TechniqueData] = []
var _owner_slots: PackedInt32Array = PackedInt32Array()
var _cooldowns: PackedFloat32Array = PackedFloat32Array()
var _names: PackedStringArray = PackedStringArray()
var _tamer_pos: Vector2 = Vector2.ZERO
var _enemy_count: int = 0
var _time: float = 0.0
var _label: Label
var _current: String = ""

# Quello che si registra mentre si prova.
var _kills: PackedInt32Array = PackedInt32Array([0, 0, 0])  # colpi finali per mostro
var _kills_with_technique: int = 0
var _level: PackedInt32Array = PackedInt32Array([1, 1, 1])
var _xp: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0])
var _shots: Array[AttackInfo] = []
var _probing: bool = false
var _probe_entries: Array = []  # [posizione, danno]
var _terrified_by: PackedInt32Array = PackedInt32Array([0, 0, 0])
var _burn_ends: Array = []  # [posizione, autore]
var _offers: Array = []  # [mostro, da stadio, a stadio, come]
var _sprung: Array = []  # [tempo, punto]


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--quit-at-end":
			_quit_at_end = true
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
	squad.technique_cooldowns_changed.connect(func(remaining: PackedFloat32Array) -> void: _cooldowns = remaining)
	squad.monster_names_changed.connect(func(names: PackedStringArray) -> void: _names = names)
	squad.base_attack_fired.connect(_on_base_attack_fired)
	horde.enemy_count_changed.connect(func(count: int) -> void: _enemy_count = count)
	horde.enemies_defeated_by.connect(_on_enemies_defeated_by)
	horde.enemies_hit.connect(_on_enemies_hit)
	horde.enemies_terrified.connect(_on_enemies_terrified)
	horde.burns_ended.connect(_on_burns_ended)
	monster_levels.level_changed.connect(_on_level_changed)
	evolution.evolution_offered.connect(_on_evolution_offered)
	combat.trap_sprung.connect(func(point: Vector2) -> void: _sprung.append([_time, point]))
	tamer.position_changed.connect(func(p: Vector3) -> void: _tamer_pos = Vector2(p.x, p.z))
	# Nessuna passiva all'inizio: Preda la mette la prova.
	squad.on_squad_chosen(squad_members)
	_run.call_deferred()


func _process(delta: float) -> void:
	_time += delta
	var shown: String = ", ".join(_names)
	_label.text = "Colpi con l'autore: %s\n%s\nNemici: %d" % [shown, _current, _enemy_count]


# --- Il giro delle prove ------------------------------------------------------

func _run() -> void:
	print("Colpi con l'autore: squadra %s, %s, %s." % [squad_members[0].name_at(0), squad_members[1].name_at(0), squad_members[2].name_at(0)])
	await _wait(0.5)
	await _test_needle_xp()
	await _test_prey()
	await _test_shot_states()
	await _test_badger_fallback()
	# La folla attorno alla tagliola dipende da dove passa la corrente di
	# nemici: se non arriva, la prova si ripete (al massimo TRAP_ATTEMPTS volte).
	for attempt: int in TRAP_ATTEMPTS:
		if await _test_trap_pin(attempt == TRAP_ATTEMPTS - 1):
			break
	_report()


func _report() -> void:
	print("")
	if _failures.is_empty():
		print("Colpi con l'autore: tutto come previsto (%d controlli)." % _checks)
	else:
		print("Colpi con l'autore: qualcosa non va (%d controlli su %d):" % [_failures.size(), _checks])
		for line: String in _failures:
			print("  - " + line)
	_current = "finito: %s" % ("tutto come previsto" if _failures.is_empty() else "%d problemi" % _failures.size())
	if _quit_at_end:
		get_tree().quit()


# 1. Nemici fragili: chi li uccide con gli aghi è il colibrì, e l'esperienza è sua.
func _test_needle_xp() -> void:
	_current = "1. aghi che uccidono"
	print("1. Gli aghi del colibrì che uccidono danno esperienza al colibrì")
	_kills.fill(0)
	_kills_with_technique = 0
	var unassigned_before: float = monster_levels.unassigned_xp
	var xp_before: float = _total_xp(HUMMINGBIRD)
	horde.spawn(40, FRAGILE)
	await _wait(6.0)
	var gained: float = _total_xp(HUMMINGBIRD) - xp_before
	var per_enemy: float = monster_levels.config.xp_per_enemy
	_check("1", "il colibrì dà dei colpi finali con gli aghi", _kills[HUMMINGBIRD] > 0, "%d uccisioni del colibrì, %d del tasso, %d della tartaruga" % [_kills[HUMMINGBIRD], _kills[BADGER], _kills[TURTLE]])
	_check("1", "l'esperienza del colibrì è quella delle sue uccisioni", absf(gained - _kills[HUMMINGBIRD] * per_enemy) < TOLERANCE, "presa %.2f, attesa %.2f (livello %d)" % [gained, _kills[HUMMINGBIRD] * per_enemy, _level[HUMMINGBIRD]])
	_check("1", "nessuna uccisione senza autore", absf(monster_levels.unassigned_xp - unassigned_before) < TOLERANCE, "esperienza senza mostro %.2f" % (monster_levels.unassigned_xp - unassigned_before))
	_check("1", "nessuna tecnica lanciata (solo attacchi base)", _kills_with_technique == 0, "%d uccisioni di tecnica" % _kills_with_technique)
	await _clear_horde()


# 2. Preda: colpi di prova sullo stesso nemico nello stesso frame.
func _test_prey() -> void:
	_current = "2. Preda"
	var prey: PassiveData = squad_members[HUMMINGBIRD].stages[0].passives[1]
	print("2. Preda (+%d%% a colpo, fino a %d volte)" % [int(prey.bonus * 100.0), prey.count])
	# Gli aghi veri senza Preda non toccano il conto dei nemici.
	squad.set_passive(HUMMINGBIRD, null)
	horde.spawn(12, TARGET)
	await _wait(0.6)
	var first: Vector2 = horde.nearest_enemy_position(_tamer_pos, EVERYWHERE)
	var second: Vector2 = horde.nearest_enemy_position(_tamer_pos, EVERYWHERE, _tamer_pos.distance_to(first) + 0.01)
	var probe: AttackInfo = AttackInfo.new(PROBE_DAMAGE, null, false)
	probe.leaves_mark = false
	probe.source = HUMMINGBIRD
	probe.prey_bonus = prey.bonus
	probe.prey_count = prey.count
	var hits_on_first: int = prey.count + 3
	_probe_entries.clear()
	_probing = true
	for n: int in hits_on_first:
		horde.hit_first_enemy(first, 0.01, probe)
	horde.hit_first_enemy(second, 0.01, probe)
	await horde.enemies_hit
	_probing = false
	var on_first: Array = []
	var on_second: Array = []
	for entry: Array in _probe_entries:
		if entry[0] == first:
			on_first.append(entry[1])
		elif entry[0] == second:
			on_second.append(entry[1])
	var right: int = 0
	var seen: PackedStringArray = PackedStringArray()
	for k: int in on_first.size():
		var expected: float = 1.0 + prey.bonus * mini(k, prey.count)
		var ratio: float = on_first[k] / PROBE_DAMAGE
		seen.append("%.2f" % ratio)
		if absf(ratio - expected) < 0.001:
			right += 1
	_check("2", "stesso nemico: x1, x%.2f, x%.2f... fino a x%.2f e poi fermo" % [1.0 + prey.bonus, 1.0 + prey.bonus * 2.0, 1.0 + prey.bonus * prey.count], on_first.size() == hits_on_first and right == hits_on_first, "%d colpi: %s" % [on_first.size(), " ".join(seen)])
	_check("2", "un altro nemico riparte da x1", on_second.size() == 1 and absf(on_second[0] / PROBE_DAMAGE - 1.0) < 0.001, "colpi: %s" % str(on_second))
	# Con la passiva gli aghi veri portano il bonus, col colibrì come autore.
	squad.set_passive(HUMMINGBIRD, prey)
	_shots.clear()
	await _wait(2.5)
	var mine: int = 0
	var carrying: int = 0
	for attack: AttackInfo in _shots:
		if attack.source == HUMMINGBIRD:
			mine += 1
			if is_equal_approx(attack.prey_bonus, prey.bonus) and attack.prey_count == prey.count:
				carrying += 1
	_check("2", "gli aghi veri portano Preda", mine >= 3 and carrying == mine, "%d aghi, %d con Preda" % [mine, carrying])
	squad.set_passive(HUMMINGBIRD, null)
	await _clear_horde()


# 3. Un colpo che vola (dal pool dei proiettili) con terrore e bruciatura, a
# nome del tasso: li mette, e il terrore conta per la sua impresa.
func _test_shot_states() -> void:
	_current = "3. stati dei colpi che volano"
	print("3. Un colpo che vola mette i suoi stati")
	horde.spawn(10, TARGET)
	await _wait(0.6)
	var target: Vector2 = horde.nearest_enemy_position(_tamer_pos, EVERYWHERE)
	var attack: AttackInfo = AttackInfo.new(1.0, null, false)
	attack.leaves_mark = false
	attack.source = BADGER
	attack.terror_seconds = 2.0
	attack.burn_damage_per_second = 1.0
	attack.burn_seconds = 0.6
	var terrified_before: int = _terrified_by[BADGER]
	_burn_ends.clear()
	projectiles.on_base_attack_fired(_tamer_pos, (target - _tamer_pos).normalized(), attack, false, _tamer_pos.distance_to(target) + 2.0, 0, 0.0)
	await _wait(2.0)
	var terrified: int = _terrified_by[BADGER] - terrified_before
	_check("3", "il colpo terrorizza a nome del tasso", terrified == 1, "%d terrorizzati dal tasso" % terrified)
	var burns: int = 0
	for entry: Array in _burn_ends:
		if entry[1] == BADGER:
			burns += 1
	_check("3", "il colpo mette la bruciatura del tasso (finisce dopo 0,6 s)", burns == 1, "%d bruciature finite del tasso su %d" % [burns, _burn_ends.size()])
	var text: String = evolution.progress_text(BADGER)
	_check("3", "il terrore conta per l'impresa del tasso", text.begins_with("Evolve: Terrore %d/50" % _terrified_by[BADGER]), "HUD: \"%s\"" % text)
	await _clear_horde()


# 4. Il tasso evolve allo stadio 2 al livello 6, senza i 50 terrorizzati.
func _test_badger_fallback() -> void:
	_current = "4. riserva del tasso"
	print("4. Il tasso evolve al livello 6 senza l'impresa")
	var stage_2: StageData = squad_members[BADGER].stages[1]
	_check("4", "nei dati: impresa dei %d terrorizzati, riserva al livello 6" % stage_2.evolution_count, stage_2.evolution == StageData.Evolution.FEAT and stage_2.evolution_feat == StageData.Feat.ENEMIES_TERRIFIED and stage_2.fallback_level == 6, "riserva %d" % stage_2.fallback_level)
	_offers.clear()
	monster_levels.add_levels(BADGER, 5 - monster_levels.level_of(BADGER))
	await _wait(0.6)
	var at_five: int = _offers.filter(func(o: Array) -> bool: return o[0] == BADGER).size()
	_check("4", "al livello 5 non evolve", monster_levels.level_of(BADGER) == 5 and at_five == 0 and _names[BADGER] == squad_members[BADGER].name_at(0), "livello %d, %s, offerte %d" % [monster_levels.level_of(BADGER), _names[BADGER], at_five])
	monster_levels.add_levels(BADGER, 1)
	await _wait(0.6)
	var offer: Array = []
	for o: Array in _offers:
		if o[0] == BADGER:
			offer = o
	_check("4", "al livello 6 evolve (riserva)", not offer.is_empty() and offer[2] == 1 and String(offer[3]) == "riserva: livello 6", "offerta: %s" % str(offer))
	_check("4", "si chiama %s" % stage_2.display_name, _names[BADGER] == stage_2.display_name, "nome: %s" % _names[BADGER])


# 5. La tagliola della tartaruga: il nemico preso resta dov'è, anche con la
# folla che passa e con una spinta forte; finita la tagliola cammina di nuovo.
## Ritorna false (senza controlli) se la folla non è arrivata e si può ripetere.
func _test_trap_pin(last_attempt: bool) -> bool:
	_current = "5. tagliola"
	print("5. Il nemico nella tagliola resta inchiodato")
	var slot: int = -1
	for k: int in _techniques.size():
		if _owner_slots[k] == TURTLE and _techniques[k].effect == TechniqueData.Effect.TRAP:
			slot = k
	if slot == -1:
		_check("5", "la tartaruga ha la tagliola", false, "nessuna tecnica TRAP")
		return true
	var pin_seconds: float = _techniques[slot].stun_seconds
	# Una folla che arriva da tutte le parti e si stringe attorno al domatore.
	for n: int in 4:
		horde.spawn(60, TARGET)
		await _wait(1.0)
	await _wait(2.0)
	await _wait_ready(slot)
	# La tagliola a 2,5 unità dal domatore, verso il nemico più vicino: in mezzo
	# alla corrente di nemici che vanno verso di lui.
	var nearest: Vector2 = horde.nearest_enemy_position(_tamer_pos, EVERYWHERE)
	var toward: Vector2 = (nearest - _tamer_pos).normalized() if nearest.is_finite() else Vector2.UP
	var spot: Vector2 = _tamer_pos + toward * 2.5
	_sprung.clear()
	squad.on_technique_confirmed(slot, spot, spot)
	var waited: float = 0.0
	while _sprung.is_empty() and waited < 5.0:
		await get_tree().process_frame
		waited += get_process_delta_time()
	if _sprung.is_empty():
		_check("5", "la tagliola scatta", false, "nessun nemico l'ha calpestata in 5 s")
		return true
	var point: Vector2 = _sprung[0][1]
	var start: float = _sprung[0][0]
	print("  la tagliola è scattata in (%.2f, %.2f), il nemico resta preso %.1f s" % [point.x, point.y, pin_seconds])
	var frames: int = 0
	var still: int = 0
	var crowded: int = 0
	var crowd_most: int = 0
	var frames_before_push: int = 0
	var pushed: bool = false
	var near_before: int = 0
	var near_after: int = -1
	while _time - start < pin_seconds - 0.15:
		await get_tree().process_frame
		frames += 1
		if horde.nearest_enemy_position(point, 0.0005).is_finite():
			still += 1
		# Prima della spinta: quante volte ha altri nemici attaccati.
		if not pushed:
			var around: int = _count_near(point, 1.0) - 1
			if around > 0:
				crowded += 1
			crowd_most = maxi(crowd_most, around)
			frames_before_push += 1
		# A metà: una spinta forte da una tecnica qui sopra (respinge di 5).
		if not pushed and _time - start > pin_seconds * 0.4:
			pushed = true
			near_before = _count_near(point, 3.0) - 1
			var blast: AttackInfo = AttackInfo.new(PROBE_DAMAGE, null, false)
			blast.leaves_mark = false
			blast.knockback = 5.0
			horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, point, point, 3.0, blast)
		elif pushed and near_after < 0 and _time - start > pin_seconds * 0.4 + 0.35:
			near_after = _count_near(point, 3.0) - 1
	if crowded < frames_before_push / 2 and not last_attempt:
		print("  la folla non è arrivata attorno alla tagliola (%d frame su %d): ripeto" % [crowded, frames_before_push])
		await _wait(1.0)
		return false
	_check("5", "il nemico preso non si sposta mai", frames > 10 and still == frames, "fermo in %d frame su %d" % [still, frames])
	_check("5", "con la folla attaccata (altri nemici entro 1 unità, prima della spinta)", crowded >= frames_before_push / 2, "in %d frame su %d, fino a %d insieme" % [crowded, frames_before_push, crowd_most])
	_check("5", "la spinta allontana gli altri, non lui", near_after >= 0 and near_after < near_before, "entro 3 unità: %d prima, %d dopo" % [near_before, near_after])
	await _wait(1.0)
	_check("5", "finita la tagliola, cammina di nuovo", not horde.nearest_enemy_position(point, 0.0005).is_finite(), "%s" % ("ancora lì" if horde.nearest_enemy_position(point, 0.0005).is_finite() else "si è spostato"))
	return true


# --- Segnali --------------------------------------------------------------------

func _on_techniques(techniques: Array[TechniqueData], _owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_techniques = techniques
	_owner_slots = owner_slots


func _on_base_attack_fired(_origin: Vector2, _direction: Vector2, attack: AttackInfo, _homing: bool, _max_range: float, _bounces: int, _bounce_range: float) -> void:
	_shots.append(attack)


func _on_enemies_defeated_by(sources: PackedInt32Array, techniques: Array[TechniqueData], _kinds: Array[EnemyData], _corrupted: PackedByteArray, _causes: PackedByteArray, _positions: PackedVector2Array) -> void:
	for k: int in sources.size():
		if sources[k] >= 0 and sources[k] < 3:
			_kills[sources[k]] += 1
			if techniques[k] != null:
				_kills_with_technique += 1


func _on_enemies_hit(positions: PackedVector2Array, amounts: PackedFloat32Array, _colors: PackedColorArray, _weak: PackedByteArray) -> void:
	if not _probing:
		return
	for k: int in positions.size():
		if amounts[k] > 0.0 and amounts[k] < PROBE_LIMIT:
			_probe_entries.append([positions[k], amounts[k]])


func _on_enemies_terrified(count: int, source: int) -> void:
	if source >= 0 and source < 3:
		_terrified_by[source] += count


func _on_burns_ended(positions: PackedVector2Array, _max_hps: PackedFloat32Array, _died: PackedByteArray, sources: PackedInt32Array, _elites: PackedByteArray) -> void:
	for k: int in positions.size():
		_burn_ends.append([positions[k], sources[k]])


func _on_level_changed(monster: int, level: int, xp: float, _needed: float) -> void:
	if monster >= 0 and monster < 3:
		_level[monster] = level
		_xp[monster] = xp


# Come la schermata dell'evoluzione: sceglie la prima passiva.
func _on_evolution_offered(monster: int, _data: MonsterData, from_stage: int, to_stage: int, how: String) -> void:
	_offers.append([monster, from_stage, to_stage, how])
	evolution.on_passive_picked.call_deferred(0)


# --- Aiuti -----------------------------------------------------------------------

func _check(group: String, what: String, ok: bool, detail: String) -> void:
	_checks += 1
	print("  [%s] %s (%s)" % ["ok" if ok else "NO", what, detail])
	if not ok:
		_failures.append("%s. %s (%s)" % [group, what, detail])


# Tutta l'esperienza presa dal mostro dall'inizio.
func _total_xp(monster: int) -> float:
	var total: float = _xp[monster]
	for level: int in range(1, _level[monster]):
		total += monster_levels.needed_for(level)
	return total


# Toglie di mezzo tutti i nemici (colpo senza autore).
func _clear_horde() -> void:
	var wipe: AttackInfo = AttackInfo.new(1.0e9, null, false)
	wipe.leaves_mark = false
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _tamer_pos, _tamer_pos, EVERYWHERE, wipe)
	await _wait(0.3)


# Quanti nemici entro radius da point.
func _count_near(point: Vector2, radius: float) -> int:
	var found: int = 0
	var skip: float = 0.0
	while true:
		var enemy: Vector2 = horde.nearest_enemy_position(point, radius, skip)
		if not enemy.is_finite():
			break
		found += 1
		skip = point.distance_to(enemy) + 0.0001
	return found


func _wait(seconds: float) -> void:
	var end: float = _time + seconds
	while _time < end:
		await get_tree().process_frame


func _wait_ready(slot: int) -> void:
	var waited: float = 0.0
	while waited < WAIT_LIMIT and slot < _cooldowns.size() and _cooldowns[slot] > 0.0:
		await get_tree().process_frame
		waited += get_process_delta_time()
	await _wait(0.2)
