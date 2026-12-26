extends Node3D
## Prova di quello che aspettava gli élite (fase 3, passo E4):
## scenes/tests/test_elite_hooks.tscn.
## Sistemi veri: Orda, Squadra (furetto, talpa, colibrì), Combattimento,
## Evoluzione, Attacchi degli élite, anteprima della mira e HUD. Controlla:
## 1. il furetto che dà il colpo finale a un élite evolve allo stadio 3 (e
##    l'HUD mostra l'impresa); un nemico comune o un élite finito dalla talpa no;
## 2. il Colpo al cuore fa il doppio sull'élite, non sui comuni;
## 3. Punizione: 5% della vita massima se chi bruciava è un élite, 10% se no;
## 4. Occhi aperti: lo Spuntone fa +50% sull'élite;
## 5. l'élite stordito o terrorizzato non attacca (il colpo in carica si perde);
## 6. l'anteprima della mira mostra lo Squilibrio dell'élite, non "a terra";
## 7. le icone sopra l'élite restano grandi quasi come quelle dei comuni.
## Per non lasciare niente al caso, solo in questa prova:
## - i nemici li mette la prova in posti precisi e li tiene fermi
##   (inchiodati come dalla tagliola), lontani fra loro;
## - degli attacchi base della squadra arrivano al Combattimento solo gli
##   Spuntoni della talpa, e solo durante la prova di Occhi aperti;
## - il colpo dei nemici al domatore non è collegato;
## - per la prova degli stati il giro di attacco dell'élite scende a 0,5 s.
##
## Nel pannello Output: un "[ok]" o "[NO]" per controllo, poi la riga finale
## "Élite, agganci: tutto come previsto (N controlli)." oppure l'elenco di
## cosa non va.
## Opzioni (dopo "--"):
##   --quit-at-end   si chiude da sola alla fine
##   --pose=1        niente controlli: un élite in mezzo a nemici comuni, con
##                   il segno dell'Acqua, uno terrorizzato, e la mira del
##                   Sasso lanciato sopra di loro (Squilibrio a 1 su 3), per guardare
##                   le icone e l'anteprima

const FURETTO: int = 0
const TALPA: int = 1
const COLIBRI: int = 2
## I tipi di nemico della scena (enemy_types dell'orda).
const FIRE: int = 0
const FIRE_2: int = 1
const FIRE_ELITE: int = 2
const EARTH_ELITE: int = 3
## Un colpo che uccide di sicuro.
const KILL_DAMAGE: float = 10000000.0
const TOLERANCE: float = 0.002
## Secondi (veri) di attesa massima per un evento.
const WAIT_LIMIT: float = 10.0
## Prova degli stati: giro di attacco, durata di stordimento e terrore.
const TEST_INTERVAL: float = 0.5
const HOLD_SECONDS: float = 2.0
## Quanto si muove al massimo un élite stordito (unità).
const STILL_SLACK: float = 0.05
## Un terrorizzato si allontana dal domatore almeno di tanto (unità).
const FLEE_MIN: float = 1.0
## Le icone sull'élite: al massimo tante volte quelle dei comuni più grandi.
const ICON_MAX_RATIO: float = 1.3

@export var squad_members: Array[MonsterData] = []

@onready var _horde: Horde = $Horde
@onready var _squad: Squad = $Squad
@onready var _combat: CombatSystem = $CombatSystem
@onready var _evolution: EvolutionSystem = $EvolutionSystem
@onready var _attacks: EliteAttacks = $EliteAttacks
@onready var _aim: AimPreview = $AimPreview
@onready var _hud: Hud = $Hud
@onready var _tamer: Tamer = $Tamer

var _quit_at_end: bool = false
var _pose: int = 0
var _checks: int = 0
var _failures: PackedStringArray = PackedStringArray()
var _chart: TypeChart = load("res://data/types/chart.tres")
var _heart: TechniqueData = load("res://data/moves/signatures/heartpiercer.tres")
var _rock: TechniqueData = load("res://data/moves/earth/boulder_toss.tres")
var _horde_config: HordeConfig = load("res://data/config/horde.tres")

# Tempo di gioco (la prova è la radice: passa prima dei sistemi).
var _time: float = 0.0
var _tamer_pos: Vector2 = Vector2.ZERO
var _positions: PackedVector2Array = PackedVector2Array()  # dei mostri
var _techniques: Array[TechniqueData] = []
var _owner_slots: PackedInt32Array = PackedInt32Array()
# Quello che arriva dai segnali.
var _offers: Array = []  # [mostro, da, a, come]
var _evolved: Array = []  # [mostro, stadio, come]
var _hits: Array = []  # [tempo, punto, danno]
var _requests: Array = []  # colpi chiesti dal combattimento: [tempo, a, colpo]
var _elites: Dictionary = {}  # numero -> {pos, hp, max_hp, stagger, downed, held}
var _spawned: Array = []  # [numero, élite]
var _telegraphs: Array = []  # [attacco, élite, tempo]
var _landed: Dictionary = {}  # attacco -> tempo
var _cancelled: Dictionary = {}  # attacco -> tempo
# Gli Spuntoni della talpa: si passano al combattimento solo quando serve.
var _forward_spikes: bool = false
var _spikes: Array = []  # [tempo, punto, colpo]
# Prova degli stati: cosa fare al prossimo attacco segnato (stordire o terrorizzare).
var _hold_next: String = ""
var _hold_time: float = -1.0
var _hold_attack: int = -1


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--quit-at-end":
			_quit_at_end = true
		elif arg.begins_with("--pose="):
			_pose = arg.trim_prefix("--pose=").to_int()
	_tamer.position_changed.connect(func(p: Vector3) -> void: _tamer_pos = Vector2(p.x, p.z))
	_tamer.data.max_hp = 100000
	_tamer.on_heal_requested(1.0)
	_squad.techniques_ready.connect(_on_techniques)
	_squad.techniques_changed.connect(_on_techniques)
	_squad.monster_positions_changed.connect(func(p: PackedVector2Array) -> void: _positions = p)
	_squad.base_area_attack_fired.connect(_on_base_area)
	_evolution.evolution_offered.connect(func(monster: int, _d: MonsterData, from: int, to: int, how: String) -> void: _offers.append([monster, from, to, how]))
	_evolution.evolved.connect(func(monster: int, stage: int, _old: String, _new: String, how: String) -> void: _evolved.append([monster, stage, how]))
	_horde.enemies_hit.connect(_on_enemies_hit)
	_horde.elites_changed.connect(_on_elites_changed)
	_horde.elite_spawned.connect(func(id: int, kind: EnemyData, _p: Vector2) -> void: _spawned.append([id, kind]))
	_combat.area_damage_requested.connect(func(_s: TechniqueData.Shape, a: Vector2, _b: Vector2, _size: float, attack: AttackInfo) -> void: _requests.append([_time, a, attack]))
	_attacks.attack_telegraphed.connect(_on_telegraphed)
	_attacks.attack_landed.connect(func(attack: int, _e: int, _t: TechniqueData, _s: TechniqueData.Shape, _a: PackedVector2Array, _b: PackedVector2Array, _size: float, _c: Color, _hit: bool) -> void: _landed[attack] = _time)
	_attacks.attack_cancelled.connect(func(attack: int, _e: int) -> void: _cancelled[attack] = _time)
	# L'anteprima mira due tecniche date dalla prova: il Sasso lanciato (Terra,
	# cerchio) e il Colpo al cuore (Aria, cerchio, doppio sugli élite).
	_aim.on_techniques_ready(Array([_rock, _heart], TYPE_OBJECT, &"Resource", TechniqueData), Array([squad_members[TALPA], squad_members[COLIBRI]], TYPE_OBJECT, &"Resource", MonsterData), PackedInt32Array([TALPA, COLIBRI]))
	_squad.on_squad_chosen(squad_members)
	print("Élite, agganci: prova%s" % ("" if _pose == 0 else " (posa %d)" % _pose))
	if _pose > 0:
		_play_pose.call_deferred()
	else:
		_play.call_deferred()


func _process(delta: float) -> void:
	_time += delta


func _on_techniques(techniques: Array[TechniqueData], _owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_techniques = techniques
	_owner_slots = owner_slots


func _on_enemies_hit(positions: PackedVector2Array, amounts: PackedFloat32Array, _colors: PackedColorArray, _weak: PackedByteArray) -> void:
	for k: int in positions.size():
		_hits.append([_time, positions[k], amounts[k]])


func _on_elites_changed(ids: PackedInt32Array, positions: PackedVector2Array, hps: PackedFloat32Array, max_hps: PackedFloat32Array, staggers: PackedInt32Array, _stagger_maxes: PackedInt32Array, downed: PackedByteArray, _heights: PackedFloat32Array, held: PackedByteArray) -> void:
	_elites.clear()
	for n: int in ids.size():
		_elites[ids[n]] = {"pos": positions[n], "hp": hps[n], "max_hp": max_hps[n], "stagger": staggers[n], "downed": downed[n] == 1, "held": held[n] == 1}


# Gli attacchi base della squadra: al combattimento arrivano solo gli Spuntoni
# della talpa, e solo quando la prova li vuole.
func _on_base_area(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo) -> void:
	if not _forward_spikes or attack.source != TALPA:
		return
	_spikes.append([_time, a, attack])
	_combat.on_base_area_attack_fired(shape, a, b, size, attack)


# Un attacco segnato: se la prova lo chiede, l'élite viene stordito o
# terrorizzato in quello stesso momento (mentre carica).
func _on_telegraphed(attack: int, elite: int, _t: TechniqueData, _s: TechniqueData.Shape, _a: PackedVector2Array, _b: PackedVector2Array, _size: float, _seconds: float) -> void:
	_telegraphs.append([attack, elite, _time])
	if _hold_next == "" or not _elites.has(elite):
		return
	var hold: AttackInfo = AttackInfo.new(0.0, null, false)
	hold.leaves_mark = false
	hold.single_target = true
	if _hold_next == "stun":
		# Su un élite dura metà: così regge HOLD_SECONDS.
		hold.stun_seconds = HOLD_SECONDS / _horde.states_config.elite_effect_share
	else:
		hold.terror_seconds = HOLD_SECONDS / _horde.states_config.elite_effect_share
	_hold_next = ""
	_hold_time = _time
	_hold_attack = attack
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _elites[elite]["pos"], _elites[elite]["pos"], 0.3, hold)


# --- La prova -------------------------------------------------------------------

func _play() -> void:
	await _frames(3)
	await _test_feat()
	await _test_heart()
	await _test_punishment()
	await _test_open_eyes()
	await _test_states()
	await _test_aim()
	_test_icons()
	_finish()


# 1. Impresa del furetto: colpo finale a un élite.
func _test_feat() -> void:
	var group: String = "Impresa del furetto"
	var furetto: MonsterData = squad_members[FURETTO]
	var stage_3: StageData = furetto.stages[2]
	_check(group, "lo stadio 3 arriva col colpo finale a un élite (nei dati)", stage_3.evolution == StageData.Evolution.FEAT and stage_3.evolution_feat == StageData.Feat.ELITE_FINAL_BLOW, "")
	# Allo stadio 2 col livello giusto (come farebbero i Livelli dei mostri).
	_evolution.on_monster_level_changed(FURETTO, furetto.stages[1].evolution_level, 0.0, 1.0)
	await _until(func() -> bool: return not _offers.is_empty())
	_evolution.on_passive_picked(0)
	await _frames(2)
	var expected: String = "Evolve: Colpo finale a un élite 0/%d  ·  o Liv. %d" % [stage_3.evolution_count, stage_3.fallback_level]
	_check(group, "allo stadio 2 il testo dice l'impresa", _evolution.progress_text(FURETTO) == expected, _evolution.progress_text(FURETTO))
	_check(group, "l'HUD mostra l'impresa", _hud._evolution_texts.get(FURETTO, "") == expected, _hud._evolution_texts.get(FURETTO, ""))
	var offers_before: int = _offers.size()
	# Un nemico comune finito dal furetto: niente.
	var common: Vector2 = _tamer_pos + Vector2(-6.0, 3.0)
	await _spawn_common(FIRE, common)
	_kill_at(common, FURETTO)
	await _frames(4)
	_check(group, "un nemico comune finito dal furetto non conta", _offers.size() == offers_before and _evolution.progress_text(FURETTO) == expected, _evolution.progress_text(FURETTO))
	# Un élite finito dalla talpa: il furetto non evolve (e la talpa neanche).
	var spot: Vector2 = _tamer_pos + Vector2(6.0, 3.0)
	await _spawn_elite(FIRE_ELITE, spot)
	_kill_at(spot, TALPA)
	await _frames(4)
	_check(group, "un élite finito dalla talpa: nessuno evolve", _offers.size() == offers_before and _evolution.progress_text(FURETTO) == expected and _elites.is_empty(), "%d offerte, %s" % [_offers.size() - offers_before, _evolution.progress_text(FURETTO)])
	# Un élite finito dal furetto: evolve.
	await _spawn_elite(FIRE_ELITE, spot)
	_kill_at(spot, FURETTO)
	await _until(func() -> bool: return _offers.size() > offers_before)
	var offer: Array = _offers[_offers.size() - 1] if _offers.size() > offers_before else []
	_check(group, "un élite finito dal furetto: evolve allo stadio 3 con l'impresa", not offer.is_empty() and offer[0] == FURETTO and offer[1] == 1 and offer[2] == 2 and String(offer[3]).begins_with("impresa"), "%s" % [offer])
	_evolution.on_passive_picked(0)
	await _frames(2)
	var done: bool = not _evolved.is_empty() and _evolved[_evolved.size() - 1][0] == FURETTO and _evolved[_evolved.size() - 1][1] == 2
	_check(group, "il furetto è %s (stadio 3)" % furetto.name_at(2), done and _squad._stage[FURETTO] == 2, "stadio %d" % _squad._stage[FURETTO])


# 2. Colpo al cuore: doppio sull'élite, normale sui comuni.
func _test_heart() -> void:
	var group: String = "Colpo al cuore"
	var slot: int = _slot_of(COLIBRI)
	var elite_spot: Vector2 = _tamer_pos + Vector2(6.0, -3.0)
	var common_spot: Vector2 = _tamer_pos + Vector2(-6.0, -3.0)
	await _spawn_elite(FIRE_ELITE, elite_spot)
	await _spawn_common(FIRE, common_spot)
	var factor: float = _factor(_heart.type, _horde.enemy_types[FIRE])
	_check(group, "élite e comune hanno lo stesso elemento (stessa debolezza)", is_equal_approx(factor, _factor(_heart.type, _horde.enemy_types[FIRE_ELITE])), "")
	var on_common: float = await _hit_with(slot, common_spot)
	var on_elite: float = await _hit_with(slot, elite_spot)
	var request: Array = _requests[_requests.size() - 1] if not _requests.is_empty() else []
	_check(group, "il colpo porta x%.0f sugli élite (dalla tecnica)" % _heart.elite_damage_multiplier, not request.is_empty() and _near((request[2] as AttackInfo).elite_multiplier, _heart.elite_damage_multiplier), "")
	_check(group, "sul comune fa %.1f (danno normale)" % (_heart.damage * factor), _near(on_common, _heart.damage * factor), "%.2f" % on_common)
	_check(group, "sull'élite fa %.1f (il doppio)" % (_heart.damage * factor * 2.0), _near(on_elite, _heart.damage * factor * 2.0), "%.2f" % on_elite)
	_kill_at(elite_spot, AttackInfo.SOURCE_NONE)
	_kill_at(common_spot, AttackInfo.SOURCE_NONE)
	await _frames(3)


# 3. Punizione: 5% della vita massima sull'élite, 10% sui comuni.
func _test_punishment() -> void:
	var group: String = "Punizione"
	var punishment: PassiveData = null
	for p: PassiveData in squad_members[FURETTO].passives_at(2):
		if p.effect == PassiveData.Effect.PUNISHMENT:
			punishment = p
	_check(group, "la passiva è nei dati, con il 5% sugli élite", punishment != null and _near(punishment.elite_bonus, 0.05) and _near(punishment.bonus, 0.1), "")
	if punishment == null:
		return
	_squad.set_passive(FURETTO, punishment)
	var elite_spot: Vector2 = _tamer_pos + Vector2(7.0, 0.0)
	var common_spot: Vector2 = _tamer_pos + Vector2(-7.0, 0.0)
	await _spawn_elite(FIRE_ELITE, elite_spot)
	await _spawn_common(FIRE, common_spot)
	var start: float = _time
	for spot: Vector2 in [elite_spot, common_spot]:
		var burn: AttackInfo = AttackInfo.new(0.0, null, false)
		burn.leaves_mark = false
		burn.single_target = true
		burn.burn_damage_per_second = 0.01
		burn.burn_seconds = 0.3
		burn.source = FURETTO
		_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, spot, spot, 0.3, burn)
	await _seconds(1.0)
	var elite_max: float = _horde.enemy_types[FIRE_ELITE].max_hp
	var common_max: float = _horde.enemy_types[FIRE].max_hp
	var elite_blast: float = _request_damage(elite_spot, start)
	var common_blast: float = _request_damage(common_spot, start)
	_check(group, "bruciatura finita sull'élite: colpo del 5%% della sua vita (%.1f)" % (elite_max * 0.05), _near(elite_blast, elite_max * punishment.elite_bonus), "%.2f" % elite_blast)
	_check(group, "l'élite lo prende tutto (%.1f)" % (elite_max * 0.05), _near(_hit_at(elite_spot, start), elite_max * punishment.elite_bonus), "%.2f" % _hit_at(elite_spot, start))
	_check(group, "bruciatura finita sul comune: 10%% della sua vita (%.1f)" % (common_max * 0.1), _near(common_blast, common_max * punishment.bonus), "%.2f" % common_blast)
	_squad.set_passive(FURETTO, null)
	_kill_at(elite_spot, AttackInfo.SOURCE_NONE)
	_kill_at(common_spot, AttackInfo.SOURCE_NONE)
	await _frames(3)


# 4. Occhi aperti: lo Spuntone della talpa fa di più sull'élite.
func _test_open_eyes() -> void:
	var group: String = "Occhi aperti"
	var eyes: PassiveData = null
	for p: PassiveData in squad_members[TALPA].passives_at(2):
		if p.effect == PassiveData.Effect.OPEN_EYES:
			eyes = p
	_check(group, "la passiva è nei dati, con +%.0f%% sugli élite" % ((eyes.bonus if eyes != null else 0.0) * 100.0), eyes != null and eyes.bonus > 0.0, "")
	if eyes == null:
		return
	var factor: float = _factor(squad_members[TALPA].primary_type, _horde.enemy_types[FIRE_ELITE])
	for with: bool in [false, true]:
		_squad.set_passive(TALPA, eyes if with else null)
		var tag: String = "con la passiva" if with else "senza"
		# L'élite accanto alla talpa, solo lui: è il più vicino e il più forte.
		var spot: Vector2 = _positions[TALPA] + Vector2(0.8, 0.0)
		await _spawn_elite(FIRE_ELITE, spot)
		var start: float = _time
		_forward_spikes = true
		await _until(func() -> bool: return _spikes.any(func(s: Array) -> bool: return s[0] >= start))
		_forward_spikes = false
		await _frames(3)
		var spike: Array = []
		for s: Array in _spikes:
			if s[0] >= start:
				spike = s
				break
		if spike.is_empty():
			_check(group, "%s: lo Spuntone parte" % tag, false, "")
			continue
		var attack: AttackInfo = spike[2]
		var multiplier: float = 1.0 + eyes.bonus if with else 1.0
		var dealt: float = _hit_at(spot, start)
		_check(group, "%s: lo Spuntone va sotto l'élite" % tag, (spike[1] as Vector2).distance_to(spot) < 0.05, "a %.2f" % (spike[1] as Vector2).distance_to(spot))
		_check(group, "%s: il colpo porta x%.1f sugli élite" % [tag, multiplier], _near(attack.elite_multiplier, multiplier), "x%.2f" % attack.elite_multiplier)
		_check(group, "%s: l'élite prende %.2f" % [tag, attack.damage * multiplier * factor], _near(dealt, attack.damage * multiplier * factor), "%.2f" % dealt)
		_kill_at(spot, AttackInfo.SOURCE_NONE)
		await _frames(3)
	_squad.set_passive(TALPA, null)


# 5. Stordito o terrorizzato, l'élite non attacca: il colpo in carica si perde.
func _test_states() -> void:
	var group: String = "Stati sull'élite"
	var kind: EnemyData = _horde.enemy_types[EARTH_ELITE]
	var interval_before: float = kind.elite_attack_interval
	kind.elite_attack_interval = TEST_INTERVAL
	await _spawn_elite(EARTH_ELITE, _tamer_pos + Vector2(3.0, 0.0), false)
	var id: int = _spawned[_spawned.size() - 1][0]
	for state: String in ["stun", "terror"]:
		var word: String = "stordito" if state == "stun" else "terrorizzato"
		_hold_time = -1.0
		_hold_next = state
		await _until(func() -> bool: return _hold_time >= 0.0)
		if _hold_time < 0.0:
			_check(group, "%s: l'élite attacca" % word, false, "")
			continue
		var attack: int = _hold_attack
		var start_pos: Vector2 = _elites.get(id, {}).get("pos", Vector2.INF)
		var start_distance: float = start_pos.distance_to(_tamer_pos)
		await _frames(3)
		_check(group, "%s mentre carica: il colpo si perde" % word, _cancelled.has(attack) and not _landed.has(attack), "perso: %s, partito: %s" % [_cancelled.has(attack), _landed.has(attack)])
		_check(group, "%s: l'orda lo dice (held)" % word, _elites.has(id) and _elites[id]["held"], "")
		var telegraphs_before: int = _telegraphs.size()
		var farthest: float = start_distance
		var moved: float = 0.0
		while _time < _hold_time + HOLD_SECONDS - 0.2:
			await _frames(1)
			if _elites.has(id):
				farthest = maxf(farthest, (_elites[id]["pos"] as Vector2).distance_to(_tamer_pos))
				moved = maxf(moved, (_elites[id]["pos"] as Vector2).distance_to(start_pos))
		_check(group, "%s per %.0f s: nessun attacco (con un giro di %.1f s)" % [word, HOLD_SECONDS, TEST_INTERVAL], _telegraphs.size() == telegraphs_before, "%d attacchi" % (_telegraphs.size() - telegraphs_before))
		if state == "stun":
			_check(group, "stordito: sta fermo", moved <= STILL_SLACK, "si è mosso di %.3f" % moved)
		else:
			_check(group, "terrorizzato: scappa dal domatore", farthest >= start_distance + FLEE_MIN, "da %.2f a %.2f" % [start_distance, farthest])
		# Finito lo stato, torna ad attaccare (dopo un giro intero).
		var resumed_from: int = _telegraphs.size()
		await _until(func() -> bool: return _telegraphs.size() > resumed_from, WAIT_LIMIT)
		_check(group, "%s: finito lo stato, torna ad attaccare" % word, _telegraphs.size() > resumed_from, "")
		_hold_next = ""
		await _frames(2)
	kind.elite_attack_interval = interval_before
	if _elites.has(id):
		var pos: Vector2 = _elites[id]["pos"]
		_kill_at(pos, AttackInfo.SOURCE_NONE)
	await _frames(3)


# 6. Anteprima della mira: per un élite lo Squilibrio, non "a terra".
func _test_aim() -> void:
	var group: String = "Anteprima della mira"
	var center: Vector2 = _tamer_pos + Vector2(0.0, -6.0)
	var elite_spot: Vector2 = center + Vector2(1.2, 0.0)
	var common_spot: Vector2 = center + Vector2(-1.2, 0.0)
	await _spawn_elite(FIRE_ELITE, elite_spot)
	await _spawn_common(FIRE, common_spot)
	var weak_to: TypeData = _rock.type
	_check(group, "il Sasso lanciato prende la debolezza di élite e comune", _chart.hits_weakness(weak_to, _horde.enemy_types[FIRE_ELITE].types) and _chart.hits_weakness(weak_to, _horde.enemy_types[FIRE].types), "")
	_aim.on_technique_chosen(0)
	_horde.on_aim_area_changed(true, TechniqueData.Shape.CIRCLE, center, center, 3.0, weak_to)
	await _frames(4)
	var text: String = _aim.elite_preview_text()
	_check(group, "il comune debole conta come \"a terra\", l'élite no", _aim._weak_count == 1 and _aim._weak_marks.size() == 1 and (_aim._weak_marks[0] as Vector2).distance_to(common_spot) < 0.05, "%d a terra" % _aim._weak_count)
	_check(group, "l'élite mostra lo Squilibrio: 0/3 → 1/3", text.contains("◆ Squilibrio 0/3 → 1/3"), text)
	_check(group, "i rombi sotto l'élite: 0 presi su 3, questo colpo ne aggiunge uno", _aim._elite_staggers.size() == 1 and _aim._elite_staggers[0] == 0 and _aim._elite_maxes[0] == 3 and _aim._elite_weak[0] == 1, "")
	# Due colpi di tecnica sulla debolezza: Squilibrio a 2 su 3.
	for n: int in 2:
		var hit: AttackInfo = AttackInfo.new(1.0, weak_to, true)
		hit.can_react = true
		hit.single_target = true
		_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, elite_spot, elite_spot, 0.3, hit)
	await _frames(3)
	text = _aim.elite_preview_text()
	_check(group, "a 2 su 3: \"Squilibrio 2/3 → a terra!\"", text.contains("◆ Squilibrio 2/3 → a terra!"), text)
	# Il Colpo al cuore (Aria): non è la sua debolezza, ma fa il doppio.
	_aim.on_technique_chosen(1)
	_horde.on_aim_area_changed(true, TechniqueData.Shape.CIRCLE, center, center, 3.0, _heart.type)
	await _frames(4)
	text = _aim.elite_preview_text()
	_check(group, "Colpo al cuore: \"Squilibrio 2/3: non debole\"", text.contains("◇ Squilibrio 2/3: non debole"), text)
	_check(group, "Colpo al cuore: \"Danno x2 sull'élite\"", text.contains("Danno x2 sull'élite"), text)
	_check(group, "Colpo al cuore: la riga dei dati dice \"x2 sugli élite\"", _aim._detail_of(_heart).contains("x2 sugli élite"), _aim._detail_of(_heart))
	# Fuori dall'area: niente.
	_horde.on_aim_area_changed(true, TechniqueData.Shape.CIRCLE, center + Vector2(0.0, 30.0), center + Vector2(0.0, 30.0), 3.0, weak_to)
	await _frames(3)
	_check(group, "senza élite nell'area: nessuna riga", _aim.elite_preview_text() == "", _aim.elite_preview_text())
	_aim.on_choice_cancelled()
	_horde.on_aim_area_changed(false, TechniqueData.Shape.NO_AIM, Vector2.ZERO, Vector2.ZERO, 0.0, null)
	_kill_at(elite_spot, AttackInfo.SOURCE_NONE)
	_kill_at(common_spot, AttackInfo.SOURCE_NONE)
	await _frames(3)


# 7. Le icone sull'élite: grandi quasi come quelle dei comuni.
func _test_icons() -> void:
	var group: String = "Icona dell'elemento"
	var material: ShaderMaterial = (_horde._multimesh.mesh as PrimitiveMesh).material as ShaderMaterial
	var cap: float = material.get_shader_parameter(&"icon_size_cap")
	_check(group, "il limite viene dai dati (%.2f)" % _horde_config.icon_sprite_size_cap, _horde_config.icon_sprite_size_cap > 0.0 and is_equal_approx(cap, _horde_config.icon_sprite_size_cap), "%.2f" % cap)
	# Come lo shader: l'icona cresce col riquadro fino al limite.
	var biggest_common: float = 0.0
	var elite_size: float = 0.0
	for kind: EnemyData in _horde.enemy_types:
		if kind.elite:
			elite_size = maxf(elite_size, kind.sprite_size)
		else:
			biggest_common = maxf(biggest_common, kind.sprite_size)
	var elite_icon: float = minf(elite_size, cap)
	var common_icon: float = minf(biggest_common, cap)
	_check(group, "sui comuni non cambia niente (%.2f, sotto il limite)" % biggest_common, biggest_common <= cap, "")
	_check(group, "sull'élite (%.1f) l'icona è al massimo %.1f volte quella dei comuni" % [elite_size, ICON_MAX_RATIO], elite_icon / common_icon >= 1.0 and elite_icon / common_icon <= ICON_MAX_RATIO, "x%.2f (senza limite x%.2f)" % [elite_icon / common_icon, elite_size / biggest_common])


func _finish() -> void:
	if _failures.is_empty():
		print("Élite, agganci: tutto come previsto (%d controlli)." % _checks)
	else:
		print("Élite, agganci: qualcosa non va (%d controlli su %d):" % [_failures.size(), _checks])
		for line: String in _failures:
			print("  - " + line)
	if _quit_at_end:
		get_tree().quit()


# --- Posa -----------------------------------------------------------------------

func _play_pose() -> void:
	await _frames(3)
	var center: Vector2 = _tamer_pos + Vector2(0.0, -3.5)
	await _spawn_elite(FIRE_ELITE, center)
	var spots: Array[Vector2] = [center + Vector2(-2.6, 0.4), center + Vector2(2.6, 0.4), center + Vector2(-1.6, 2.2), center + Vector2(1.6, 2.2)]
	for k: int in spots.size():
		await _spawn_common(FIRE if k % 2 == 0 else FIRE_2, spots[k])
	# Un colpo di Terra sulla debolezza: Squilibrio 1 su 3.
	var hit: AttackInfo = AttackInfo.new(1.0, _rock.type, true)
	hit.can_react = true
	hit.single_target = true
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, center, center, 0.3, hit)
	# Il segno dell'Acqua su tutti (il rombo in alto a destra), dopo: così
	# non reagisce con la Terra.
	var mark: AttackInfo = AttackInfo.new(0.01, load("res://data/types/water.tres"), false)
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, center, center, 6.0, mark)
	# Due terrorizzati, l'élite e un comune (il punto esclamativo); restano
	# fermi perché inchiodati.
	for at: Vector2 in [center, spots[1]]:
		var fear: AttackInfo = AttackInfo.new(0.0, null, false)
		fear.leaves_mark = false
		fear.single_target = true
		fear.terror_seconds = 1000.0
		_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, at, at, 0.3, fear)
	_aim.on_technique_chosen(0)
	while true:
		_horde.on_aim_area_changed(true, TechniqueData.Shape.CIRCLE, center, center, 3.5, _rock.type)
		await _frames(1)


# --- Aiuti ----------------------------------------------------------------------

# Un nemico comune di quel tipo, messo in quel punto e tenuto fermo.
func _spawn_common(kind: int, at: Vector2) -> void:
	_horde.spawn(1, kind)
	var i: int = _horde._count - 1
	_place(i, at, true)
	await _frames(2)


# Un élite di quel tipo (come lo chiederebbe la run), messo in quel punto e,
# se pinned, tenuto fermo.
func _spawn_elite(kind: int, at: Vector2, pinned: bool = true) -> void:
	_horde.on_elite_requested(_horde.enemy_types[kind])
	var i: int = _horde._count - 1
	_place(i, at, pinned)
	await _frames(2)


func _place(i: int, at: Vector2, pinned: bool) -> void:
	_horde._pos[i] = at
	_horde._knock[i] = Vector2.ZERO
	if pinned:
		_horde._pin_left[i] = INF


# Un colpo che uccide il nemico più vicino al punto, con quell'autore.
func _kill_at(at: Vector2, source: int) -> void:
	var kill: AttackInfo = AttackInfo.new(KILL_DAMAGE, null, false)
	kill.leaves_mark = false
	kill.single_target = true
	kill.source = source
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, at, at, 0.3, kill)


# Il Colpo al cuore lanciato dal colibrì sul punto: quanto danno ha fatto lì.
func _hit_with(slot: int, at: Vector2) -> float:
	var start: float = _time
	_combat.on_technique_launched(slot, _heart, _positions[COLIBRI], at, at)
	await _frames(3)
	return _hit_at(at, start)


# Il danno arrivato al nemico in quel punto dal tempo start (-1 se niente).
func _hit_at(at: Vector2, start: float) -> float:
	var total: float = -1.0
	for hit: Array in _hits:
		if hit[0] >= start and (hit[1] as Vector2).distance_to(at) < 0.05:
			total = maxf(total, 0.0) + hit[2]
	return total


# Il danno del colpo che il combattimento ha chiesto su quel punto dal tempo start.
func _request_damage(at: Vector2, start: float) -> float:
	for request: Array in _requests:
		if request[0] >= start and (request[1] as Vector2).distance_to(at) < 0.05:
			return (request[2] as AttackInfo).damage
	return -1.0


# Quanto vale un colpo di quell'elemento sul nemico: debolezza, resistenza o niente.
func _factor(attack: TypeData, kind: EnemyData) -> float:
	if _chart.hits_weakness(attack, kind.types):
		return _chart.weakness_multiplier
	if _chart.is_resisted(attack, kind.types):
		return _chart.resistance_multiplier
	return 1.0


# Lo slot della prima tecnica del mostro m.
func _slot_of(m: int) -> int:
	for slot: int in _owner_slots.size():
		if _owner_slots[slot] == m:
			return slot
	return -1


func _check(group: String, what: String, ok: bool, detail: String) -> void:
	_checks += 1
	print("  [%s] %s: %s (%s)" % ["ok" if ok else "NO", group, what, detail])
	if not ok:
		_failures.append("%s: %s (%s)" % [group, what, detail])


func _near(value: float, expected: float) -> bool:
	return absf(value - expected) <= TOLERANCE * maxf(absf(expected), 1.0)


func _frames(count: int) -> void:
	for n: int in count:
		await get_tree().process_frame


func _seconds(seconds: float) -> void:
	var end: float = _time + seconds
	while _time < end:
		await get_tree().process_frame


func _until(done: Callable, limit: float = WAIT_LIMIT) -> void:
	var end: float = _time + limit
	while not done.call() and _time < end:
		await get_tree().process_frame
