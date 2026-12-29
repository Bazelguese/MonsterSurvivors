extends Node3D
## Prova dell'élite sconfitto (fase 3, passo E5): scenes/tests/test_elite_defeat.tscn.
## Sistemi veri: Orda, Tempo, Squadra (furetto, talpa, colibrì), Combattimento,
## Livelli dei mostri, Evoluzione, Attacchi degli élite, barre degli élite,
## anteprima della mira, effetti. Controlla:
## 1. i numeri nei dati (8 s a terra, esperienza, ricarica del Focus);
## 2. a vita zero l'élite resta a terra, sdraiato, con il segno "SCONFITTO" e
##    i secondi che restano al posto della barra; il Focus sale del numero dei
##    dati; il mostro del colpo finale prende l'esperienza dei dati; l'impresa
##    del furetto conta una volta; elite_defeated parte una volta;
## 3. a terra non attacca (né tecniche né contatto), non si muove, non prende
##    danno (aree, colpi che volano, All-Out, tecniche vere), non blocca né
##    spinge, e le tecniche, la mira e l'anteprima lo ignorano;
## 4. in Focus i secondi a terra rallentano con sim_speed, e il segno segue
##    l'inclinazione della camera;
## 5. dopo 8 s di gioco sparisce con lo sbuffo; elite_removed parte una volta,
##    e niente si conta una seconda volta (esperienza, Focus, impresa, uccisioni);
## 6. finito dall'All-Out ("tutta la squadra"), l'esperienza si divide fra i mostri;
## 7. un élite già a terra per lo Squilibrio, finito lì, resta a terra 8 s
##    (non si rialza, non ricade);
## 8. un nemico comune sparisce subito, come prima.
## Per non lasciare niente al caso, solo in questa prova:
## - i nemici li mette la prova in posti precisi; gli attacchi base della
##   squadra non arrivano al Combattimento;
## - il Focus non si ricarica da solo (per misurare la ricarica esatta);
## - il giro di attacco dell'élite di Fuoco scende a 0,5 s (così si vede
##   subito che, vivo, attacca).
##
## Nel pannello Output: un "[ok]" o "[NO]" per controllo, poi la riga finale
## "Élite sconfitto: tutto come previsto (N controlli)." oppure l'elenco di
## cosa non va.
## Opzioni (dopo "--"):
##   --quit-at-end   si chiude da sola alla fine
##   --pose=1        niente controlli: un élite sconfitto a terra fra nemici
##                   comuni, con il segno e i secondi che restano, per guardarlo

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
## Prova degli attacchi: giro di attacco dell'élite (solo qui).
const TEST_INTERVAL: float = 0.5
## L'élite vale almeno tanti nemici comuni in esperienza.
const XP_WORTH_MIN: float = 30.0
## Distanze (unità): "non si è mosso" e "è stato spinto".
const STILL_SLACK: float = 0.01
const PUSHED_MIN: float = 0.15
## In Focus: per quanti secondi veri si guarda il tempo a terra.
const FOCUS_SECONDS: float = 1.0

@export var squad_members: Array[MonsterData] = []

@onready var _horde: Horde = $Horde
@onready var _time_system: TimeSystem = $TimeSystem
@onready var _squad: Squad = $Squad
@onready var _combat: CombatSystem = $CombatSystem
@onready var _levels: MonsterLevels = $MonsterLevels
@onready var _evolution: EvolutionSystem = $EvolutionSystem
@onready var _attacks: EliteAttacks = $EliteAttacks
@onready var _bars: EliteBars = $EliteBars
@onready var _aim: AimPreview = $AimPreview
@onready var _tamer: Tamer = $Tamer
@onready var _camera: CameraRig = $CameraRig
@onready var _overlay: DebugOverlay = $DebugOverlay

var _quit_at_end: bool = false
var _pose: int = 0
var _checks: int = 0
var _failures: PackedStringArray = PackedStringArray()
var _chart: TypeChart = load("res://data/types/chart.tres")
var _heart: TechniqueData = load("res://data/moves/signatures/heartpiercer.tres")
var _rock: TechniqueData = load("res://data/moves/earth/boulder_toss.tres")
var _time_config: TimeConfig = load("res://data/config/time.tres")
var _levels_config: MonsterLevelsConfig = load("res://data/config/monster_levels.tres")

# Tempo vero e tempo di gioco (la prova è la radice: passa prima dei sistemi).
var _time: float = 0.0
var _game: float = 0.0
var _max_game_step: float = 0.0  # il passo di gioco più lungo visto (tolleranza)
var _tamer_pos: Vector2 = Vector2.ZERO
var _positions: PackedVector2Array = PackedVector2Array()  # dei mostri
var _owner_slots: PackedInt32Array = PackedInt32Array()
var _tilt: float = 0.0
# Quello che arriva dai segnali.
var _offers: Array = []  # [mostro, da, a, come]
var _hits: Array = []  # [tempo, punto, danno]
var _defeats: Array = []  # [tempo di gioco, numero, punto, creatura, autore, secondi]
var _removals: Array = []  # [tempo di gioco, numero, punto]
var _kills: Array = []  # [tempo, autore, creatura]
var _defeated_total: int = 0
var _enemy_count: int = -1  # dal segnale enemy_count_changed (i vivi)
var _died: Array = []  # [tempo di gioco, punto]
var _fell: Array = []  # [tempo, punto]
var _alive_elites: Dictionary = {}  # numero -> punto
var _lying: Dictionary = {}  # numero -> {pos, height, left, total}
var _telegraphs: Array = []  # [tempo, élite]
var _cancelled: Array = []  # [tempo, élite]
var _contact: Array = []  # [tempo, danno] dei nemici a contatto col domatore
var _threat: Array = [false, Vector2.ZERO, Vector2.ZERO]  # ci sono nemici, il più vicino, il più forte
var _aim_count: int = -1
var _aim_elites: int = -1


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--quit-at-end":
			_quit_at_end = true
		elif arg.begins_with("--pose="):
			_pose = arg.trim_prefix("--pose=").to_int()
	_tamer.position_changed.connect(func(p: Vector3) -> void: _tamer_pos = Vector2(p.x, p.z))
	_tamer.data.max_hp = 100000
	_tamer.on_heal_requested(1.0)
	_camera.tilt_changed.connect(func(tilt: float) -> void: _tilt = tilt)
	_tilt = _horde.camera_config.tilt_degrees
	# Solo in questa prova: il Focus non si ricarica da solo (la copia del sistema).
	_time_system.config.focus_regen_per_second = 0.0
	_squad.techniques_ready.connect(_on_techniques)
	_squad.techniques_changed.connect(_on_techniques)
	_squad.monster_positions_changed.connect(func(p: PackedVector2Array) -> void: _positions = p)
	_evolution.evolution_offered.connect(func(monster: int, _d: MonsterData, from: int, to: int, how: String) -> void: _offers.append([monster, from, to, how]))
	_horde.enemies_hit.connect(_on_enemies_hit)
	_horde.elites_changed.connect(_on_elites_changed)
	_horde.defeated_elites_changed.connect(_on_defeated_elites_changed)
	_horde.elite_defeated.connect(func(id: int, p: Vector2, kind: EnemyData, source: int, seconds: float) -> void: _defeats.append([_game, id, p, kind, source, seconds]))
	_horde.elite_removed.connect(func(id: int, p: Vector2) -> void: _removals.append([_game, id, p]))
	_horde.enemies_defeated_by.connect(_on_defeated_by)
	_horde.enemies_defeated.connect(func(total: int) -> void: _defeated_total = total)
	_horde.enemy_count_changed.connect(func(count: int) -> void: _enemy_count = count)
	_horde.enemies_died.connect(func(positions: PackedVector2Array, _h: PackedFloat32Array, _c: PackedColorArray) -> void:
		for p: Vector2 in positions:
			_died.append([_game, p]))
	_horde.enemies_fell.connect(func(positions: PackedVector2Array, _h: PackedFloat32Array, _s: float) -> void:
		for p: Vector2 in positions:
			_fell.append([_time, p]))
	_horde.tamer_hit.connect(func(damage: float) -> void: _contact.append([_time, damage]))
	_horde.threat_updated.connect(func(has: bool, nearest: Vector2, _sides: PackedInt32Array, strongest: Vector2, _densest: Vector2) -> void: _threat = [has, nearest, strongest])
	_horde.aim_preview_count_changed.connect(func(count: int, _w: int, _r: int, _re: int) -> void: _aim_count = count)
	_horde.aim_elites_changed.connect(func(positions: PackedVector2Array, _h: PackedFloat32Array, _s: PackedInt32Array, _m: PackedInt32Array, _w: PackedByteArray) -> void: _aim_elites = positions.size())
	_attacks.attack_telegraphed.connect(func(_attack: int, elite: int, _t: TechniqueData, _s: TechniqueData.Shape, _a: PackedVector2Array, _b: PackedVector2Array, _size: float, _seconds: float) -> void: _telegraphs.append([_time, elite]))
	_attacks.attack_cancelled.connect(func(_attack: int, elite: int) -> void: _cancelled.append([_time, elite]))
	# L'anteprima mira il Sasso lanciato (Terra: la debolezza del Fuoco).
	_aim.on_techniques_ready(Array([_rock], TYPE_OBJECT, &"Resource", TechniqueData), Array([squad_members[TALPA]], TYPE_OBJECT, &"Resource", MonsterData), PackedInt32Array([TALPA]))
	_squad.on_squad_chosen(squad_members)
	print("Élite sconfitto: prova%s" % ("" if _pose == 0 else " (posa %d)" % _pose))
	if _pose > 0:
		_play_pose.call_deferred()
	else:
		_play.call_deferred()


func _process(delta: float) -> void:
	_time += delta
	var step: float = delta * _time_system.sim_speed
	_game += step
	_max_game_step = maxf(_max_game_step, step)


func _on_techniques(_techniques: Array[TechniqueData], _owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_owner_slots = owner_slots


func _on_enemies_hit(positions: PackedVector2Array, amounts: PackedFloat32Array, _colors: PackedColorArray, _weak: PackedByteArray) -> void:
	for k: int in positions.size():
		_hits.append([_time, positions[k], amounts[k]])


func _on_elites_changed(ids: PackedInt32Array, positions: PackedVector2Array, _hps: PackedFloat32Array, _max_hps: PackedFloat32Array, _staggers: PackedInt32Array, _stagger_maxes: PackedInt32Array, _downed: PackedByteArray, _heights: PackedFloat32Array, _held: PackedByteArray) -> void:
	_alive_elites.clear()
	for n: int in ids.size():
		_alive_elites[ids[n]] = positions[n]


func _on_defeated_elites_changed(ids: PackedInt32Array, positions: PackedVector2Array, heights: PackedFloat32Array, left: PackedFloat32Array, total: PackedFloat32Array) -> void:
	_lying.clear()
	for n: int in ids.size():
		_lying[ids[n]] = {"pos": positions[n], "height": heights[n], "left": left[n], "total": total[n]}


func _on_defeated_by(sources: PackedInt32Array, _techniques: Array[TechniqueData], kinds: Array[EnemyData], _corrupted: PackedByteArray, _causes: PackedByteArray, _positions: PackedVector2Array) -> void:
	for k: int in sources.size():
		_kills.append([_time, sources[k], kinds[k]])


# --- La prova -------------------------------------------------------------------

func _play() -> void:
	await _frames(3)
	_test_data()
	await _test_defeat()
	await _test_all_out()
	await _test_downed_then_defeated()
	await _test_common()
	_finish()


# 1. I numeri nei dati.
func _test_data() -> void:
	var group: String = "Dati"
	var elites: Array[EnemyData] = []
	for file: String in DirAccess.get_files_at("res://data/enemies"):
		if file.ends_with("_elite.tres"):
			elites.append(load("res://data/enemies/" + file) as EnemyData)
	_check(group, "un élite per ogni linea", elites.size() == RosterLines.files().size(), "%d" % elites.size())
	var seconds_ok: bool = elites.all(func(e: EnemyData) -> bool: return e.elite and is_equal_approx(e.defeated_seconds, 8.0))
	_check(group, "ognuno resta a terra 8 s (defeated_seconds)", seconds_ok, "")
	var xp_ok: bool = elites.all(func(e: EnemyData) -> bool: return e.xp_worth >= XP_WORTH_MIN)
	_check(group, "ognuno vale almeno %.0f nemici comuni in esperienza (xp_worth = %.0f)" % [XP_WORTH_MIN, elites[0].xp_worth if not elites.is_empty() else 0.0], xp_ok, "")
	var commons_ok: bool = true
	for kind: EnemyData in _horde.enemy_types:
		if not kind.elite and (not is_equal_approx(kind.xp_worth, 1.0) or kind.defeated_seconds > 0.0):
			commons_ok = false
	_check(group, "i nemici comuni valgono 1 e spariscono subito", commons_ok, "")
	_check(group, "ricarica del Focus per un élite sconfitto: %.0f (time.tres)" % _time_config.focus_per_elite_defeat, _time_config.focus_per_elite_defeat > 0.0, "")


# 2-5. L'élite di Fuoco finito dal furetto: a terra 8 s, poi sparisce.
func _test_defeat() -> void:
	var group: String = "Sconfitto"
	var kind: EnemyData = _horde.enemy_types[FIRE_ELITE]
	var furetto: MonsterData = squad_members[FURETTO]
	# Il furetto allo stadio 2: così l'impresa (colpo finale a un élite) conta.
	_evolution.on_monster_level_changed(FURETTO, furetto.stages[1].evolution_level, 0.0, 1.0)
	await _until(func() -> bool: return not _offers.is_empty())
	_evolution.on_confirmed()
	await _frames(2)
	var interval_before: float = kind.elite_attack_interval
	kind.elite_attack_interval = TEST_INTERVAL
	# L'élite accanto al domatore, a contatto (così, vivo, lo colpisce).
	await _spawn_elite(FIRE_ELITE, _tamer_pos + Vector2(1.0, 0.0))
	var id: int = _last_elite_id()
	var spawned_at: float = _time
	var feet: Vector2 = _feet(id)
	# Controllo di partenza: da vivo spinge un nemico che gli sta addosso.
	var common_at: Vector2 = feet + Vector2(0.3, 0.0)
	await _spawn_common(FIRE, common_at, false, true)
	await _frames(10)
	var pushed: float = _common_moved(common_at)
	_check(group, "da vivo l'élite spinge via un nemico che gli sta addosso (prova di partenza)", pushed >= PUSHED_MIN, "spinto di %.3f" % pushed)
	_kill_at(_nearest_common(common_at), AttackInfo.SOURCE_NONE)
	await _frames(3)
	# Controllo di partenza: da vivo attacca (tecniche e contatto).
	await _until(func() -> bool: return _telegraphs.any(func(t: Array) -> bool: return t[1] == id and t[0] >= spawned_at) and _contact.any(func(c: Array) -> bool: return c[0] >= spawned_at))
	_check(group, "da vivo l'élite attacca con le tecniche e a contatto (prova di partenza)", _telegraphs.any(func(t: Array) -> bool: return t[1] == id) and _contact.any(func(c: Array) -> bool: return c[0] >= spawned_at), "")
	# Il colpo finale del furetto, mentre carica un attacco.
	_time_system.on_focus_granted(-_time_system.focus + 20.0)
	var charging_from: int = _telegraphs.size()
	await _until(func() -> bool: return _telegraphs.slice(charging_from).any(func(t: Array) -> bool: return t[1] == id))
	var focus_before: float = _time_system.focus
	var xp_before: PackedFloat32Array = _all_xp()
	var defeated_before: int = _defeated_total
	var offers_before: int = _offers.size()
	var kills_before: int = _kills.size()
	var fell_before: int = _fell.size()
	feet = _feet(id)
	var killed_at: float = _time
	var killed_game: float = _game
	_kill_at(feet, FURETTO)
	await _frames(3)
	await _until(func() -> bool: return _offers.size() > offers_before, 2.0)
	var defeats: Array = _defeats.filter(func(d: Array) -> bool: return d[1] == id)
	_check(group, "elite_defeated parte una volta, col colpo finale del furetto", defeats.size() == 1 and defeats[0][4] == FURETTO and defeats[0][3] == kind and (defeats[0][2] as Vector2).distance_to(feet) < 0.05, "%s" % [defeats])
	_check(group, "dice che resta a terra %.0f s" % kind.defeated_seconds, defeats.size() == 1 and is_equal_approx(defeats[0][5], kind.defeated_seconds), "")
	_check(group, "il Focus sale di %.0f" % _time_system.config.focus_per_elite_defeat, _near(_time_system.focus - focus_before, _time_config.focus_per_elite_defeat), "da %.1f a %.1f" % [focus_before, _time_system.focus])
	var xp_after: PackedFloat32Array = _all_xp()
	var expected_xp: float = _levels_config.xp_per_enemy * kind.xp_worth
	_check(group, "il furetto prende %.0f di esperienza (%.0f nemici comuni)" % [expected_xp, kind.xp_worth], _near(xp_after[FURETTO] - xp_before[FURETTO], expected_xp), "%.2f" % (xp_after[FURETTO] - xp_before[FURETTO]))
	_check(group, "talpa e colibrì non prendono niente", _near(xp_after[TALPA], xp_before[TALPA]) and _near(xp_after[COLIBRI], xp_before[COLIBRI]), "")
	var elite_kills: Array = _kills.slice(kills_before).filter(func(k: Array) -> bool: return k[2] != null and (k[2] as EnemyData).elite)
	_check(group, "un'uccisione sola nel conto (enemies_defeated_by), del furetto", elite_kills.size() == 1 and elite_kills[0][1] == FURETTO, "%d" % elite_kills.size())
	_check(group, "i nemici sconfitti salgono di 1", _defeated_total == defeated_before + 1, "%d → %d" % [defeated_before, _defeated_total])
	_check(group, "l'impresa del furetto conta 1 (e il furetto evolve)", _offers.size() == offers_before + 1 and _evolution._progress[FURETTO] == 1, "%d offerte, impresa %d" % [_offers.size() - offers_before, _evolution._progress[FURETTO]])
	_check(group, "il colpo che stava caricando si perde", _cancelled.any(func(c: Array) -> bool: return c[1] == id and c[0] >= killed_at), "")
	_check(group, "non è più fra gli élite vivi (la barra e gli attacchi lo lasciano)", not _alive_elites.has(id), "")
	_check(group, "cade a terra (l'effetto della caduta)", _fell.slice(fell_before).any(func(f: Array) -> bool: return (f[1] as Vector2).distance_to(feet) < 0.05), "")
	var lying: Dictionary = _lying.get(id, {})
	_check(group, "è fra gli sconfitti a terra, con %.0f s davanti" % kind.defeated_seconds, not lying.is_empty() and lying["left"] <= kind.defeated_seconds and lying["left"] > kind.defeated_seconds - 0.5 and is_equal_approx(lying["total"], kind.defeated_seconds), "%s" % [lying])
	var index: int = _index_of(id)
	_check(group, "è sdraiato (a terra) e non più inchiodato", index != -1 and _horde._state[index] == Horde.STATE_DOWNED and _horde._pin_left[index] <= 0.0, "")
	var sign: Dictionary = _sign_of(id)
	_check(group, "sopra di lui il segno \"SCONFITTO\" con i secondi (%s)" % sign.get("text", ""), not sign.is_empty() and String(sign["text"]).begins_with(EliteBars.DEFEATED_WORD) and String(sign["text"]).ends_with("%d s" % ceili(lying.get("left", 0.0))), "%s" % [sign.get("text", "nessuno")])
	var above: float = -1.0
	if not sign.is_empty() and not lying.is_empty():
		var body_3d: Vector3 = Vector3((lying["pos"] as Vector2).x, 0.0, (lying["pos"] as Vector2).y)
		above = ((sign["position"] as Vector3) - body_3d).dot(sign["up"] as Vector3)
	_check(group, "il segno sta sopra il corpo sdraiato", not sign.is_empty() and absf((sign["position"] as Vector3).x - (lying["pos"] as Vector2).x) < 0.01 and above > lying["height"], "%.2f sopra, corpo alto %.2f" % [above, lying.get("height", 0.0)])
	var bars_alive: int = _bars.shown_bars().filter(func(b: Dictionary) -> bool: return not b["defeated"]).size()
	_check(group, "la barra della vita non c'è più", bars_alive == 0, "%d barre" % bars_alive)
	# Il conto dei nemici vivi (overlay di debug) non lo conta più, anche se
	# il suo corpo è ancora negli array dell'orda.
	_check(group, "i nemici vivi non contano l'élite a terra (%d vivi su %d negli array)" % [_enemy_count, _horde._count], index != -1 and _enemy_count == _horde._count - 1, "")
	_check(group, "l'overlay di debug scrive i vivi senza di lui", _overlay._enemy_count == _horde._count - 1, "overlay %d" % _overlay._enemy_count)

	# 3. A terra: niente attacchi, niente danno, niente mira.
	var group_3: String = "A terra"
	var calm_from: float = _time
	_kill_at(feet, TALPA)
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, feet, feet, 2.0, _attack(TALPA, 50.0))
	var flew: bool = _horde.hit_first_enemy(feet, 1.0, _attack(COLIBRI, 50.0))
	_horde.on_screen_damage_requested(_attack(AttackInfo.SOURCE_SQUAD, 50.0))
	var heart_slot: int = _slot_of(COLIBRI)
	_combat.on_technique_launched(heart_slot, _heart, _positions[COLIBRI], feet, feet)
	await _frames(4)
	_check(group_3, "le aree, l'All-Out e una tecnica vera non lo colpiscono", not _hits.any(func(h: Array) -> bool: return h[0] >= calm_from and (h[1] as Vector2).distance_to(feet) < 1.0), "")
	_check(group_3, "un colpo che vola non lo trova", not flew, "")
	_check(group_3, "nessuna uccisione nuova, nessun elite_defeated nuovo", _defeated_total == defeated_before + 1 and _defeats.filter(func(d: Array) -> bool: return d[1] == id).size() == 1, "")
	_check(group_3, "le tecniche non lo trovano: nessun nemico vicino", not _horde.nearest_enemy_position(feet, 3.0).is_finite(), "")
	_check(group_3, "la squadra non lo vede: nessun nemico, nessun più forte", not _threat[0] and not (_threat[2] as Vector2).is_finite(), "%s" % [_threat])
	# L'anteprima del Sasso lanciato sopra di lui.
	_aim.on_technique_chosen(0)
	_horde.on_aim_area_changed(true, TechniqueData.Shape.CIRCLE, feet, feet, 3.0, _rock.type)
	await _frames(4)
	_check(group_3, "l'anteprima della mira lo ignora (0 nemici, nessun élite, nessuna riga)", _aim_count == 0 and _aim_elites == 0 and _aim.elite_preview_text() == "", "%d nemici, %d élite, \"%s\"" % [_aim_count, _aim_elites, _aim.elite_preview_text()])
	_aim.on_choice_cancelled()
	_horde.on_aim_area_changed(false, TechniqueData.Shape.NO_AIM, Vector2.ZERO, Vector2.ZERO, 0.0, null)
	# Non blocca e non spinge: un nemico stordito che gli sta addosso resta dov'è.
	var overlap: Vector2 = feet + Vector2(0.3, 0.0)
	await _spawn_common(FIRE, overlap, false, true)
	await _frames(10)
	var moved: float = _common_moved(overlap)
	_check(group_3, "non spinge e non blocca: un nemico che gli sta addosso non si sposta", moved <= STILL_SLACK, "spostato di %.3f" % moved)
	_kill_at(_nearest_common(overlap), AttackInfo.SOURCE_NONE)
	await _frames(3)

	# 4. In Focus il tempo a terra rallenta.
	var group_4: String = "In Focus"
	var left_before: float = _lying.get(id, {}).get("left", 0.0)
	var game_before: float = _game
	var real_before: float = _time
	_time_system._set_focus_active(true)
	# In Focus la camera si abbassa: qui lo dice la prova, col segnale della camera.
	var tilt_before: float = _tilt
	_camera.tilt_changed.emit(_horde.camera_config.focus_tilt_degrees)
	while _time < real_before + FOCUS_SECONDS:
		await _frames(1)
	var left_after: float = _lying.get(id, {}).get("left", 0.0)
	var game_spent: float = _game - game_before
	var real_spent: float = _time - real_before
	_check(group_4, "in %.1f s veri passano %.2f s di gioco (sim_speed %.2f)" % [real_spent, game_spent, _time_config.focus_speed], _near_loose(game_spent, real_spent * _time_config.focus_speed, _max_game_step), "")
	_check(group_4, "il tempo a terra scende di quanto il tempo di gioco (%.2f), non di quello vero" % game_spent, absf((left_before - left_after) - game_spent) <= _max_game_step + 0.005 and left_before - left_after < real_spent * 0.5, "da %.2f a %.2f" % [left_before, left_after])
	sign = _sign_of(id)
	var expected_up: Vector3 = Basis(Vector3.RIGHT, deg_to_rad(-_tilt)).y
	_check(group_4, "il segno segue l'inclinazione della camera (%.0f° → %.0f°)" % [tilt_before, _tilt], not sign.is_empty() and not is_equal_approx(_tilt, tilt_before) and (sign["up"] as Vector3).distance_to(expected_up) < 0.001, "su %s, atteso %s" % [sign.get("up"), expected_up])
	_time_system._set_focus_active(false)
	_camera.tilt_changed.emit(tilt_before)

	# 5. Dopo 8 s di gioco sparisce, senza contare niente due volte.
	var group_5: String = "Sparisce"
	var focus_lying: float = _time_system.focus
	var body: Vector2 = _lying.get(id, {}).get("pos", feet)
	var feet_late: Vector2 = _feet(id)
	var died_before: int = _died.size()
	await _until(func() -> bool: return _removals.any(func(r: Array) -> bool: return r[1] == id), kind.defeated_seconds + WAIT_LIMIT)
	var removals: Array = _removals.filter(func(r: Array) -> bool: return r[1] == id)
	var spent: float = (removals[0][0] - killed_game) if not removals.is_empty() else -1.0
	_check(group_5, "sparisce dopo %.0f s di gioco a terra" % kind.defeated_seconds, spent >= kind.defeated_seconds - 0.001 and spent <= kind.defeated_seconds + _max_game_step + 0.005, "%.3f s (passo più lungo %.3f)" % [spent, _max_game_step])
	var poof: Array = _died.slice(died_before).filter(func(d: Array) -> bool: return (d[1] as Vector2).distance_to(body) < 0.05)
	_check(group_5, "con lo sbuffo, dove stava sdraiato, nello stesso momento", poof.size() == 1 and not removals.is_empty() and is_equal_approx(poof[0][0], removals[0][0]), "%d sbuffi" % poof.size())
	await _frames(3)
	_check(group_5, "non è più a terra, né il suo segno", not _lying.has(id) and _sign_of(id).is_empty(), "")
	_check(group_5, "non è più nell'orda", _index_of(id) == -1, "")
	_check(group_5, "il conto dei vivi resta giusto quando sparisce (%d)" % _enemy_count, _enemy_count == _horde._count, "%d negli array" % _horde._count)
	_check(group_5, "elite_removed parte una volta (ed elite_defeated è ancora una volta)", _removals.filter(func(r: Array) -> bool: return r[1] == id).size() == 1 and _defeats.filter(func(d: Array) -> bool: return d[1] == id).size() == 1, "")
	var xp_end: PackedFloat32Array = _all_xp()
	_check(group_5, "nessuna esperienza in più quando sparisce", _near(xp_end[FURETTO], xp_after[FURETTO]) and _near(xp_end[TALPA], xp_after[TALPA]) and _near(xp_end[COLIBRI], xp_after[COLIBRI]), "")
	_check(group_5, "il Focus non sale una seconda volta", _near(_time_system.focus, focus_lying), "%.1f → %.1f" % [focus_lying, _time_system.focus])
	elite_kills = _kills.slice(kills_before).filter(func(k: Array) -> bool: return k[2] != null and (k[2] as EnemyData).elite)
	_check(group_5, "l'élite è ancora contato una volta sola fra le uccisioni", elite_kills.size() == 1, "%d" % elite_kills.size())
	_check(group_5, "l'impresa del furetto è ancora 1 (nessuna offerta nuova)", _offers.size() == offers_before + 1 and _evolution._progress[FURETTO] == 1, "impresa %d" % _evolution._progress[FURETTO])
	var attacked: bool = _telegraphs.any(func(t: Array) -> bool: return t[1] == id and t[0] > killed_at)
	var touched: float = 0.0
	for c: Array in _contact:
		if c[0] > killed_at:
			touched += c[1]
	_check(group_3, "in tutti gli 8 s non ha attaccato: né tecniche né contatto", not attacked and is_zero_approx(touched), "tecniche %s, contatto %.1f" % [attacked, touched])
	_check(group_3, "a terra non si è mosso, anche se non è inchiodato", feet_late.distance_to(feet) <= STILL_SLACK and body.distance_to(lying.get("pos", Vector2.INF)) <= STILL_SLACK, "da %s a %s" % [feet, feet_late])
	kind.elite_attack_interval = interval_before
	_evolution.on_confirmed()
	await _frames(2)


# 6. Finito dall'All-Out: l'esperienza si divide fra i tre mostri.
func _test_all_out() -> void:
	var group: String = "All-Out"
	var kind: EnemyData = _horde.enemy_types[EARTH_ELITE]
	var spot: Vector2 = _tamer_pos + Vector2(-6.0, 3.0)
	await _spawn_elite(EARTH_ELITE, spot)
	var id: int = _last_elite_id()
	var xp_before: PackedFloat32Array = _all_xp()
	_kill_at(_feet(id), AttackInfo.SOURCE_SQUAD)
	await _frames(3)
	var xp_after: PackedFloat32Array = _all_xp()
	var share: float = _levels_config.xp_per_enemy * kind.xp_worth / 3.0
	var split: bool = true
	for m: int in 3:
		split = split and _near(xp_after[m] - xp_before[m], share)
	_check(group, "ogni mostro prende %.2f (%.0f diviso 3)" % [share, kind.xp_worth], split, "%s" % [xp_after])
	var defeats: Array = _defeats.filter(func(d: Array) -> bool: return d[1] == id)
	_check(group, "elite_defeated dice \"tutta la squadra\"", defeats.size() == 1 and defeats[0][4] == AttackInfo.SOURCE_SQUAD, "")
	_check(group, "anche lui resta a terra", _lying.has(id), "")


# 7. Già a terra per lo Squilibrio e finito lì: resta a terra 8 s.
func _test_downed_then_defeated() -> void:
	var group: String = "A terra e poi sconfitto"
	var kind: EnemyData = _horde.enemy_types[FIRE_ELITE]
	var spot: Vector2 = _tamer_pos + Vector2(6.0, -3.0)
	await _spawn_elite(FIRE_ELITE, spot)
	var id: int = _last_elite_id()
	var feet: Vector2 = _feet(id)
	for n: int in kind.stagger_hits:
		var hit: AttackInfo = AttackInfo.new(1.0, _rock.type, true)
		hit.can_react = true
		hit.single_target = true
		_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, feet, feet, 0.3, hit)
	await _frames(20)
	var index: int = _index_of(id)
	_check(group, "lo Squilibrio pieno lo manda a terra", index != -1 and _horde._state[index] == Horde.STATE_DOWNED, "")
	var fell_before: int = _fell.size()
	var killed_game: float = _game
	_kill_at(feet, TALPA)
	await _frames(3)
	_check(group, "finito a terra non cade una seconda volta", not _fell.slice(fell_before).any(func(f: Array) -> bool: return (f[1] as Vector2).distance_to(feet) < 0.05), "")
	var knockdown: float = _horde._knockdown_seconds
	await _until(func() -> bool: return _game > killed_game + knockdown + 1.0, knockdown + WAIT_LIMIT)
	index = _index_of(id)
	_check(group, "dopo il tempo del knockdown (%.1f s) è ancora a terra, sdraiato" % knockdown, index != -1 and _horde._state[index] == Horde.STATE_DOWNED and _horde._rise_left[index] <= 0.0 and _lying.has(id), "")
	await _until(func() -> bool: return _removals.any(func(r: Array) -> bool: return r[1] == id), kind.defeated_seconds + WAIT_LIMIT)
	var removals: Array = _removals.filter(func(r: Array) -> bool: return r[1] == id)
	var spent: float = (removals[0][0] - killed_game) if not removals.is_empty() else -1.0
	_check(group, "sparisce dopo %.0f s dal colpo finale (non dalla caduta)" % kind.defeated_seconds, spent >= kind.defeated_seconds - 0.001 and spent <= kind.defeated_seconds + _max_game_step + 0.005, "%.3f s" % spent)


# 8. Un nemico comune sparisce subito, come prima.
func _test_common() -> void:
	var group: String = "Nemico comune"
	var spot: Vector2 = _tamer_pos + Vector2(-5.0, -3.0)
	await _spawn_common(FIRE, spot, true)
	var died_before: int = _died.size()
	var count_before: int = _horde._count
	_kill_at(spot, FURETTO)
	await _frames(3)
	_check(group, "sparisce subito, con lo sbuffo", _horde._count == count_before - 1 and _died.slice(died_before).any(func(d: Array) -> bool: return (d[1] as Vector2).distance_to(spot) < 0.05), "")
	_check(group, "nessun segnale degli élite", _defeats.filter(func(d: Array) -> bool: return d[0] > _game - 1.0).is_empty(), "")


func _finish() -> void:
	if _failures.is_empty():
		print("Élite sconfitto: tutto come previsto (%d controlli)." % _checks)
	else:
		print("Élite sconfitto: qualcosa non va (%d controlli su %d):" % [_failures.size(), _checks])
		for line: String in _failures:
			print("  - " + line)
	if _quit_at_end:
		get_tree().quit()


# --- Posa -----------------------------------------------------------------------

func _play_pose() -> void:
	await _frames(3)
	var center: Vector2 = _tamer_pos + Vector2(0.0, -3.5)
	await _spawn_elite(FIRE_ELITE, center)
	var spots: Array[Vector2] = [center + Vector2(-2.8, 0.4), center + Vector2(3.0, 0.4), center + Vector2(-1.8, 2.2), center + Vector2(1.8, 2.4)]
	for k: int in spots.size():
		await _spawn_common(FIRE if k % 2 == 0 else FIRE_2, spots[k], true)
	_kill_at(_feet(_last_elite_id()), FURETTO)


# --- Aiuti ----------------------------------------------------------------------

# Un nemico comune di quel tipo, messo in quel punto e, se pinned, tenuto
# fermo; se stunned, stordito subito (non cammina, ma si lascia spingere).
func _spawn_common(kind: int, at: Vector2, pinned: bool, stunned: bool = false) -> void:
	_horde.spawn(1, kind)
	var i: int = _horde._count - 1
	_place(i, at, pinned)
	if stunned:
		_stun_at(at)
	await _frames(2)


# Un élite di quel tipo (come lo chiederebbe la run), messo in quel punto e
# tenuto fermo (il colpo finale lo libera: lì si vede che non si muove da solo).
func _spawn_elite(kind: int, at: Vector2) -> void:
	_horde.on_elite_requested(_horde.enemy_types[kind])
	var i: int = _horde._count - 1
	_place(i, at, true)
	await _frames(2)


func _place(i: int, at: Vector2, pinned: bool) -> void:
	_horde._pos[i] = at
	_horde._knock[i] = Vector2.ZERO
	if pinned:
		_horde._pin_left[i] = INF


func _last_elite_id() -> int:
	return _horde._elite_serial - 1


# Dove sta nell'orda l'élite con quel numero (-1 se non c'è più).
func _index_of(id: int) -> int:
	for i: int in _horde._count:
		if _horde._elite_id[i] == id:
			return i
	return -1


# Dove ha i piedi l'élite con quel numero.
func _feet(id: int) -> Vector2:
	var i: int = _index_of(id)
	return _horde._pos[i] if i != -1 else Vector2.INF


# Il nemico comune vivo più vicino al punto.
func _nearest_common(at: Vector2) -> Vector2:
	var best: Vector2 = Vector2.INF
	for i: int in _horde._count:
		if _horde._elite_id[i] < 0 and _horde._hp[i] > 0.0 and _horde._pos[i].distance_to(at) < best.distance_to(at):
			best = _horde._pos[i]
	return best


# Di quanto si è spostato il nemico comune messo in quel punto.
func _common_moved(at: Vector2) -> float:
	return _nearest_common(at).distance_to(at)


# Stordisce a lungo il nemico in quel punto (non si muove da solo, ma si
# lascia spingere).
func _stun_at(at: Vector2) -> void:
	var stun: AttackInfo = AttackInfo.new(0.0, null, false)
	stun.leaves_mark = false
	stun.single_target = true
	stun.stun_seconds = 100.0
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, at, at, 0.2, stun)


# Un colpo che uccide il nemico più vicino al punto, con quell'autore.
func _kill_at(at: Vector2, source: int) -> void:
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, at, at, 0.3, _attack(source, KILL_DAMAGE, true))


# Un colpo con quell'autore e quel danno, senza elemento.
func _attack(source: int, damage: float, single: bool = false) -> AttackInfo:
	var attack: AttackInfo = AttackInfo.new(damage, null, false)
	attack.leaves_mark = false
	attack.single_target = single
	attack.source = source
	return attack


# L'esperienza di ogni mostro, contando anche i livelli già fatti.
func _all_xp() -> PackedFloat32Array:
	var totals: PackedFloat32Array = PackedFloat32Array()
	for m: int in 3:
		var total: float = _levels._xp[m] if m < _levels._xp.size() else 0.0
		for level: int in range(1, _levels.level_of(m)):
			total += _levels.needed_for(level)
		totals.append(total)
	return totals


# Il segno sopra l'élite sconfitto con quel numero (vuoto se non c'è).
func _sign_of(id: int) -> Dictionary:
	for bar: Dictionary in _bars.shown_bars():
		if bar["id"] == id and bar["defeated"]:
			return bar
	return {}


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


# Uguali a meno di un passo di gioco (e un po' di margine).
func _near_loose(value: float, expected: float, step: float) -> bool:
	return absf(value - expected) <= step + 0.01


func _frames(count: int) -> void:
	for n: int in count:
		await get_tree().process_frame


func _until(done: Callable, limit: float = WAIT_LIMIT) -> void:
	var end: float = _time + limit
	while not done.call() and _time < end:
		await get_tree().process_frame
