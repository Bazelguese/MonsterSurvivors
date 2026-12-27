extends Node3D
## Prova degli attacchi telegrafati degli élite (fase 3, passo E3):
## scenes/tests/test_elite_attacks.tscn.
## Sistemi veri: Orda, Tempo, Domatore, EliteAttacks, EliteTelegraphs,
## AttackEffects, VolumeEffects, barre degli élite e HUD. Gli élite arrivano
## uno alla volta (le 8 linee, come li chiederebbe la run), con 40 nemici
## comuni attorno. Solo in questa prova:
## - il colpo dei nemici comuni al domatore non è collegato (conta solo quello
##   degli élite) e il domatore viene curato prima dei colpi che deve prendere;
## - dopo aver misurato sul primo élite il giro vero fra un attacco e l'altro
##   (4 s), il giro si accorcia a 0,5 s per far prima, o a 10 frame se i frame
##   sono lunghi (durata dell'area segnata e danno restano quelli dei dati);
## - il domatore lo sposta la prova: messo a 2 unità dall'élite, poi fermo
##   (deve prendere il colpo) o a piedi, alla sua velocità, fino al punto
##   sicuro più vicino (deve schivarlo).
## Passo M29 delle mosse: le 2 mosse di ogni élite sono quelle di prima col
## nome nuovo (risposta 4 di Davide), con l'area dei loro dati a ogni attacco.
## "A turno" segue la regola del gioco: a turno, ma l'élite salta la mossa che
## da dov'è non arriva fino al domatore (con la folla attorno, a volte il
## domatore gli finisce più lontano di quanto arriva la mossa corta: per
## questo la prova calcola la mossa attesa da dove sono tutti e due quando
## l'attacco parte). In più, per ogni élite, una parte col domatore tenuto a
## ogni frame alla distanza giusta: vicino le due mosse si alternano; dove una
## mossa arriva molto meno lontano dell'altra, fuori dalla sua portata l'élite
## usa due volte di fila l'altra e, di nuovo vicino, torna quella saltata.
##
## Nel pannello Output: un "[ok]" o "[NO]" per controllo, poi la riga finale
## "Attacchi degli élite: tutto come previsto (N controlli)." oppure l'elenco
## di cosa non va.
## Opzioni (dopo "--"):
##   --quit-at-end   si chiude da sola alla fine
##   --pose=N        niente controlli: per guardarlo. Arriva l'élite della linea
##                   N (1 furetto, 2 medusa, 3 talpa, 4 lumaca, 5 colibrì,
##                   6 lemure, 7 tartaruga, 8 tasso) con dei nemici attorno, e
##                   attacca il domatore (un attacco ogni 2 s); fra un colpo e
##                   l'altro il domatore gli resta a 5 unità, mentre l'area è
##                   segnata sta fermo

## Numeri della sola prova.
const TEST_INTERVAL: float = 0.5
## Il giro accorciato non scende sotto questi frame: fra un colpo e l'altro la
## prova fa i suoi controlli (fino a 5 frame) e rimette a posto il domatore.
## Se l'élite attaccasse prima, la prova perderebbe quell'attacco e il
## domatore non sarebbe dove deve (succede quando i frame sono lunghi).
const TEST_INTERVAL_FRAMES: int = 10
## Su quanti frame recenti si guarda il più lungo.
const RECENT_FRAMES: int = 30
const POSE_INTERVAL: float = 2.0
const POSE_SECONDS: float = 14.0
## In posa il domatore sta più lontano, così balzo e carica si vedono.
const POSE_TAMER_DISTANCE: float = 5.0
## In posa, per quanti secondi dopo un colpo il domatore resta dov'è.
const POSE_STILL_AFTER_HIT: float = 0.8
const CROWD: int = 40
const POSE_CROWD: int = 20
## A che distanza dall'élite si mette il domatore.
const TAMER_DISTANCE: float = 2.0
## Il punto sicuro: almeno così fuori dal bordo, e raggiungibile in questa
## parte della durata dell'area.
const SAFE_MARGIN: float = 0.3
const SAFE_SHARE: float = 0.8
## Strada del domatore che schiva: lontana almeno tanto dal centro dell'élite
## (o, se ci parte più vicino, senza avvicinarsi).
const ELITE_CLEARANCE: float = 1.4
## Secondi veri di attesa massima per un attacco.
const WAIT_LIMIT: float = 12.0
## In Focus si aspetta tanto, in secondi veri.
const FOCUS_WAIT: float = 1.5
const TOLERANCE: float = 0.001
const BIG_DAMAGE: float = 100000.0
## Balzo e carica: in che parte dell'area segnata l'élite deve stare ancora
## fermo, di quanto può scostarsi dall'arco del balzo in un frame, tolleranza
## sul punto d'arrivo, e di quanto può spostarsi nei frame dopo il colpo oltre
## ai passi che fa alla sua velocità: la folla non lo spinge via
## (elite_landing_hold in data/config/horde.tres).
const EARLY_SHARE: float = 0.5
const ARC_TOLERANCE: float = 0.01
const MOTION_TOLERANCE: float = 0.05
const STAY_SLACK: float = 0.05
## In che parte della carica l'area deve essersi vista a metà riempimento.
const FILL_FROM: float = 0.4
const FILL_TO: float = 0.9
## Quante volte al massimo prova a finire un élite.
const KILL_TRIES: int = 10

@onready var _time: TimeSystem = $TimeSystem
@onready var _horde: Horde = $Horde
@onready var _tamer: Tamer = $Tamer
@onready var _attacks: EliteAttacks = $EliteAttacks
@onready var _telegraphs: EliteTelegraphs = $EliteTelegraphs
@onready var _effects: AttackEffects = $AttackEffects
@onready var _volumes: VolumeEffects = $VolumeEffects
@onready var _camera: CameraRig = $CameraRig
@onready var _hud: Hud = $Hud

const ELITES: Array[String] = ["fire", "water", "earth", "nature", "air", "lightning", "metal", "corruption"]
## Le 2 mosse di ogni élite (passo M29, risposta 4 di Davide del 2026-12-04:
## quelle di prima, col nome nuovo), nello stesso ordine di ELITES.
const ELITE_MOVES: Array = [
	["res://data/moves/signatures/fleche.tres", "res://data/moves/body/tail_sweep.tres"],
	["res://data/moves/signatures/maelstrom.tres", "res://data/moves/water/downpour.tres"],
	["res://data/moves/signatures/undermine.tres", "res://data/moves/earth/crystal_shower.tres"],
	["res://data/moves/nature/bramble_patch.tres", "res://data/moves/signatures/frond_fan.tres"],
	["res://data/moves/body/feather_dart.tres", "res://data/moves/signatures/heartpiercer.tres"],
	["res://data/moves/lightning/skybolt.tres", "res://data/moves/lightning/thunderhead.tres"],
	["res://data/moves/body/battering_ram.tres", "res://data/moves/metal/hedgehog.tres"],
	["res://data/moves/signatures/ravage.tres", "res://data/moves/corruption/grave_burst.tres"],
]
const ELITE_MOVE_NAMES: Array = [
	["Flèche", "Tail Sweep"], ["Maelstrom", "Downpour"], ["Undermine", "Crystal Shower"], ["Bramble Patch", "Frond Fan"],
	["Feather Dart", "Heartpiercer"], ["Skybolt", "Thunderhead"], ["Battering Ram", "Hedgehog"], ["Ravage", "Grave Burst"],
]
## A turno e fuori portata: vicino il domatore sta a questa parte della
## portata della mossa corta (non oltre TAMER_DISTANCE, non addosso all'élite);
## fuori portata a metà fra le due portate, e solo se sono lontane almeno
## FAR_GAP (fra un frame e l'altro l'élite si sposta un poco: così c'è margine).
const NEAR_SHARE: float = 0.5
const FAR_GAP: float = 3.0

var _quit_at_end: bool = false
var _pose: int = 0
var _checks: int = 0
var _failures: PackedStringArray = PackedStringArray()
var _chart: TypeChart = load("res://data/types/chart.tres")

# Tempo di gioco passato (lo somma la prova a ogni frame, prima dei sistemi),
# e quanto ne è passato nel frame di adesso. I sistemi agiscono solo a ogni
# frame: un colpo parte nel primo frame in cui il suo tempo è passato, quindi
# in ritardo di meno di un frame. Sul PC di Davide un frame è 1/60 s; qui, col
# disegno fatto dal processore (llvmpipe), anche 0,1-0,2 s. Le misure dei
# tempi usano quindi il frame in cui succede la cosa, non un margine fisso.
var _game_time: float = 0.0
var _step: float = 0.0
var _recent_steps: PackedFloat32Array = PackedFloat32Array()
# Gli attacchi la cui area si è vista a metà riempimento (guardata a ogni frame).
var _half_filled: Dictionary = {}
# Quello che arriva dai segnali.
var _telegraphs_seen: Array[Dictionary] = []
var _landings: Dictionary = {}  # attacco -> {hit, time, effects}
var _cancels: Dictionary = {}  # attacco -> tempo
var _elite_damage: PackedFloat32Array = PackedFloat32Array()
var _elites: Dictionary = {}  # numero -> {pos, hp, downed, height}
# Balzo e carica: per ogni attacco in carica, quanto si è spostato l'élite
# nella prima metà dell'area segnata, quanto è salito sopra la sua altezza, e
# nel balzo quanto si è scostato dall'arco e in quanti frame era in volo.
var _motion: Dictionary = {}  # attacco -> {elite, start, base, time, seconds, travel, leap, early, peak, arc_error, flying}
var _spawned: Array = []  # [numero, élite, tempo di gioco all'arrivo]
var _probing: bool = false  # i colpi di prova (knockdown, uccisione) non contano
var _stray_hits: int = 0  # nemici colpiti fuori dai colpi di prova
var _stray_deaths: int = 0
var _crowd_inside: int = 0  # colpi partiti con nemici comuni dentro l'area
# Le tecniche usate da ogni élite.
var _used: Dictionary = {}  # numero dell'élite -> Array[TechniqueData]
# La regola "a turno" rifatta qui: di chi è ogni élite, e quale mossa
# tocca adesso (l'indice nella sua lista).
var _kind_of: Dictionary = {}  # numero dell'élite -> EnemyData
var _turn_next: Dictionary = {}  # numero dell'élite -> indice
# Effetti dei colpi: quanti a volume sono stati chiesti, e i conti a inizio frame.
var _volume_requests: int = 0
var _frame_volume_requests: int = 0
var _frame_flat_effects: int = 0


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--quit-at-end":
			_quit_at_end = true
		elif arg.begins_with("--pose="):
			_pose = clampi(arg.trim_prefix("--pose=").to_int(), 0, ELITES.size())
	_attacks.attack_telegraphed.connect(_on_telegraphed)
	_attacks.attack_landed.connect(_on_landed)
	_attacks.attack_cancelled.connect(func(attack: int, _elite: int) -> void: _cancels[attack] = _game_time)
	_attacks.tamer_hit.connect(func(damage: float) -> void: _elite_damage.append(damage))
	_horde.elite_spawned.connect(func(id: int, kind: EnemyData, _p: Vector2) -> void:
		_spawned.append([id, kind, _game_time])
		_kind_of[id] = kind)
	_horde.elites_changed.connect(_on_elites_changed)
	_effects.volume_requested.connect(func(_v: VfxVolume, _at: Vector2, _s: float, _c: Color, _sec: float, _f: bool, _d: float, _dir: Vector2, _ac: float) -> void: _volume_requests += 1)
	_horde.enemies_hit.connect(func(positions: PackedVector2Array, _a: PackedFloat32Array, _c: PackedColorArray, _w: PackedByteArray) -> void:
		if not _probing:
			_stray_hits += positions.size())
	_horde.enemies_defeated.connect(func(_total: int) -> void:
		if not _probing:
			_stray_deaths += 1)
	print("Attacchi degli élite: prova%s" % ("" if _pose == 0 else " (posa %d)" % _pose))
	if _pose > 0:
		_play_pose.call_deferred()
	else:
		_play.call_deferred()


func _process(delta: float) -> void:
	# La prova è la radice: passa prima dei sistemi, quindi questo è il tempo
	# di gioco di tutto il frame.
	_step = delta * _time.sim_speed
	_game_time += _step
	_recent_steps.append(_step)
	if _recent_steps.size() > RECENT_FRAMES:
		_recent_steps.remove_at(0)
	# Le aree come le ha lasciate il frame prima: così si vede ogni frame,
	# anche quelli in cui la prova sta spostando il domatore.
	for area: Dictionary in _telegraphs.shown_areas():
		if area["progress"] > FILL_FROM and area["progress"] < FILL_TO:
			_half_filled[area["attack"]] = true
	_frame_volume_requests = _volume_requests
	_frame_flat_effects = _effects.active_count()


func _on_telegraphed(attack: int, elite: int, technique: TechniqueData, shape: TechniqueData.Shape, a: PackedVector2Array, b: PackedVector2Array, size: float, seconds: float) -> void:
	# La mossa che la regola vuole, da dove sono adesso domatore ed élite
	# (gli stessi dati che ha avuto il sistema per scegliere); poi la regola
	# riparte dalla mossa usata davvero, così un errore non si trascina.
	var elite_pos: Vector2 = _elites.get(elite, {}).get("pos", Vector2.INF)
	var expected: Dictionary = _expected_move(elite, elite_pos.distance_to(_tamer_flat()))
	if _kind_of.has(elite):
		var moves: Array[TechniqueData] = (_kind_of[elite] as EnemyData).elite_techniques
		if moves.has(technique):
			_turn_next[elite] = (moves.find(technique) + 1) % moves.size()
	_telegraphs_seen.append({"attack": attack, "elite": elite, "technique": technique, "shape": shape, "a": a, "b": b, "size": size, "seconds": seconds, "time": _game_time, "step": _step,
			"tamer": _tamer_flat(), "elite_pos": elite_pos, "elite_hp": _elites.get(elite, {}).get("hp", -1.0), "expected": expected})
	var used: Array = _used.get(elite, [])
	used.append(technique)
	_used[elite] = used
	if _elites.has(elite):
		# Il balzo: dopo l'attesa vola fino al centro del cerchio alla velocità
		# della tecnica e ci arriva quando il colpo parte (come nell'orda).
		var start: Vector2 = _elites[elite]["pos"]
		var leap: float = technique.leap_height if technique.effect == TechniqueData.Effect.LEAP_AND_BURN and not a.is_empty() else 0.0
		var travel: float = minf(start.distance_to(a[0]) / technique.dash_speed, seconds) if leap > 0.0 and technique.dash_speed > 0.0 else 0.0
		_motion[attack] = {"elite": elite, "start": start, "base": _elites[elite]["height"], "time": _game_time, "seconds": seconds, "travel": travel, "leap": leap,
				"early": 0.0, "peak": 0.0, "arc_error": 0.0, "flying": 0}


func _on_landed(attack: int, elite: int, _technique: TechniqueData, shape: TechniqueData.Shape, a: PackedVector2Array, _b: PackedVector2Array, size: float, _color: Color, hit_tamer: bool) -> void:
	# Gli effetti partiti in questo frame (AttackEffects ha già disegnato il colpo).
	var effects: int = _volume_requests - _frame_volume_requests + _effects.active_count() - _frame_flat_effects
	# Nemici comuni dentro l'area quando il colpo parte (il più vicino al
	# centro, se non è l'élite stesso).
	if shape == TechniqueData.Shape.CIRCLE and not a.is_empty():
		var nearest: Vector2 = _horde.nearest_enemy_position(a[0], size)
		var elite_pos: Vector2 = _elites.get(elite, {}).get("pos", Vector2.INF)
		if nearest != Horde.NO_ENEMY and nearest.distance_to(elite_pos) > 0.01:
			_crowd_inside += 1
	_landings[attack] = {"hit": hit_tamer, "time": _game_time, "step": _step, "effects": effects, "elite_pos": _elites.get(elite, {}).get("pos", Vector2.INF)}


func _on_elites_changed(ids: PackedInt32Array, positions: PackedVector2Array, hps: PackedFloat32Array, _max_hps: PackedFloat32Array, _staggers: PackedInt32Array, _stagger_maxes: PackedInt32Array, downed: PackedByteArray, heights: PackedFloat32Array, _held: PackedByteArray) -> void:
	_elites.clear()
	for n: int in ids.size():
		_elites[ids[n]] = {"pos": positions[n], "hp": hps[n], "downed": downed[n] == 1, "height": heights[n]}
	for attack: int in _motion.keys():
		var motion: Dictionary = _motion[attack]
		if _landings.has(attack) or _cancels.has(attack) or not _elites.has(motion["elite"]):
			continue
		var elite: Dictionary = _elites[motion["elite"]]
		if _game_time - motion["time"] < motion["seconds"] * EARLY_SHARE:
			motion["early"] = maxf(motion["early"], (elite["pos"] as Vector2).distance_to(motion["start"]))
		motion["peak"] = maxf(motion["peak"], elite["height"] - motion["base"])
		# Nel balzo: l'altezza che l'arco ha in questo momento (tempo di gioco
		# dall'inizio della carica), da confrontare con quella vera.
		var expected: float = _arc_height(motion, _game_time - motion["time"])
		if expected > 0.0:
			motion["flying"] += 1
		motion["arc_error"] = maxf(motion["arc_error"], absf(elite["height"] - motion["base"] - expected))


# --- La prova -------------------------------------------------------------------

func _play() -> void:
	await _frames(3)
	_horde.spawn(CROWD, 0)
	var kinds: Array[EnemyData] = _kinds()
	_check("dati", "8 élite, ognuno con 2 tecniche della sua linea o del suo elemento", _all_have_two(kinds), "")
	for n: int in kinds.size():
		var files: PackedStringArray = PackedStringArray()
		var names: PackedStringArray = PackedStringArray()
		for technique: TechniqueData in kinds[n].elite_techniques:
			files.append(technique.resource_path)
			names.append(technique.display_name)
		_check("dati", "%s: le 2 mosse di prima col nome nuovo (risposta 4 di Davide): %s" % [kinds[n].stage_data().display_name, " e ".join(PackedStringArray(ELITE_MOVE_NAMES[n]))],
				files == PackedStringArray(ELITE_MOVES[n]) and names == PackedStringArray(ELITE_MOVE_NAMES[n]), ", ".join(files))
	for n: int in kinds.size():
		await _line_test(n, kinds[n])
	_check("nemici", "i colpi degli élite non toccano i nemici (né comuni né l'élite)", _stray_hits == 0 and _stray_deaths == 0, "%d colpiti, %d sconfitti fuori dai colpi di prova" % [_stray_hits, _stray_deaths])
	_check("nemici", "più volte il colpo è partito con nemici comuni dentro l'area", _crowd_inside >= 3, "%d colpi" % _crowd_inside)
	_finish()


# Una linea: arrivo, 2 colpi presi e 2 schivati, poi i casi speciali.
func _line_test(n: int, kind: EnemyData) -> void:
	var group: String = kind.stage_data().display_name
	var id: int = await _bring(kind)
	if id < 0:
		_check(group, "arriva", false, "nessun élite")
		return
	var techniques: Array[TechniqueData] = kind.elite_techniques
	# Il primo élite: il giro vero fra un attacco e l'altro, dall'arrivo.
	var real_interval: bool = n == 0
	var spawn_time: float = _spawned[_spawned.size() - 1][2]
	for turn: int in 4:
		var dodge: bool = turn >= 2
		if not (real_interval and turn == 0):
			kind.elite_attack_interval = _test_interval()
		_tamer.on_heal_requested(1.0)
		var t: Dictionary = await _next_telegraph(id)
		if t.is_empty():
			_check(group, "attacco %d" % (turn + 1), false, "nessun attacco in %.0f s veri" % WAIT_LIMIT)
			return
		var technique: TechniqueData = t["technique"]
		var what: String = "attacco %d (%s, %s)" % [turn + 1, technique.display_name, "schivato" if dodge else "preso"]
		if real_interval and turn == 0:
			_check(group, "primo attacco %.1f s di gioco dopo l'arrivo (dati), nel primo frame in cui sono passati" % kind.elite_attack_interval, _on_time(t["time"] - spawn_time, kind.elite_attack_interval, t["step"]), _timing(t["time"] - spawn_time, t["step"]))
		_check(group, "%s: è una delle sue 2 tecniche" % what, techniques.has(technique), technique.display_name)
		_check_turn(group, what, t)
		_check(group, "%s: l'area è quella della mossa (%s)" % [what, _area_words(technique)], _area_matches(t), _area_detail(t))
		await _frames(1)
		var shown: Dictionary = _shown(t["attack"])
		_check(group, "%s: l'area è segnata a terra prima del colpo" % what, not shown.is_empty() and shown["progress"] < 0.5 and not _landings.has(t["attack"]), str(shown.get("progress", "-")))
		_check(group, "%s: l'HUD dice \"Attenzione\"" % what, _hud.elite_warning().contains("ATTENZIONE") and _hud.elite_warning().contains(technique.display_name), "\"%s\"" % _hud.elite_warning())
		var hp_before: int = _tamer.hp
		var damage_before: int = _elite_damage.size()
		if dodge:
			var safe: Vector2 = _safe_point(t)
			_check(group, "%s: c'è un punto sicuro raggiungibile in tempo" % what, safe != Vector2.INF, "da %s" % _tamer_flat())
			if safe != Vector2.INF:
				await _walk_to(safe, t["attack"])
		else:
			_check(group, "%s: il domatore è dentro l'area" % what, EliteAttacks.inside(t["shape"], t["a"], t["b"], t["size"], _tamer_flat()), "domatore %s" % _tamer_flat())
		while not _landings.has(t["attack"]) and not _cancels.has(t["attack"]):
			await get_tree().process_frame
		if not _landings.has(t["attack"]):
			_check(group, "%s: il colpo parte" % what, false, "annullato")
			continue
		var landing: Dictionary = _landings[t["attack"]]
		var waited: float = landing["time"] - t["time"]
		_check(group, "%s: il colpo parte dopo %.1f s di gioco (dati), nel primo frame in cui sono passati" % [what, kind.elite_telegraph_seconds], _on_time(waited, kind.elite_telegraph_seconds, landing["step"]), _timing(waited, landing["step"]))
		_check(group, "%s: l'area si riempie mentre carica" % what, _half_filled.has(t["attack"]), "")
		var moves: bool = _moves(technique)
		if not moves:
			_check(group, "%s: mentre carica l'élite sta fermo" % what, (landing["elite_pos"] as Vector2).distance_to(t["elite_pos"]) < 0.01, "%s -> %s" % [t["elite_pos"], landing["elite_pos"]])
		await _frames(1)
		_check(group, "%s: partito il colpo, l'area sparisce" % what, _shown(t["attack"]).is_empty() and _hud.elite_warning() == "", "")
		if moves:
			await _check_motion(group, what, t, landing, kind)
		_check(group, "%s: si vede l'effetto della tecnica" % what, landing["effects"] > 0, "%d effetti" % landing["effects"])
		if dodge:
			_check(group, "%s: uscito in tempo, niente danno" % what, not landing["hit"] and _tamer.hp == hp_before and _elite_damage.size() == damage_before, "vita %d -> %d" % [hp_before, _tamer.hp])
		else:
			_check(group, "%s: dentro l'area prende %.0f di danno (dati)" % [what, kind.elite_attack_damage], landing["hit"] and hp_before - _tamer.hp == int(kind.elite_attack_damage) and _elite_damage.size() == damage_before + 1, "vita %d -> %d" % [hp_before, _tamer.hp])
		_check(group, "%s: l'élite non si fa danno da solo" % what, _elites.has(id) and _near(_elites[id]["hp"], t["elite_hp"]), "%.1f -> %.1f" % [t["elite_hp"], _elites.get(id, {}).get("hp", -1.0)])
		if real_interval and turn == 0:
			var next: Dictionary = await _next_telegraph(id)
			if not next.is_empty():
				_check(group, "attacco dopo %.1f s di gioco (dati), nel primo frame in cui sono passati" % kind.elite_attack_interval, _on_time(next["time"] - landing["time"], kind.elite_attack_interval, next["step"]), _timing(next["time"] - landing["time"], next["step"]))
				await _until_over(next["attack"])
			kind.elite_attack_interval = _test_interval()
		_place_tamer(id)
	var used: Array = _used.get(id, [])
	_check(group, "ha usato solo le sue 2 tecniche, tutte e due", _only_and_both(used, techniques), _names(used))
	await _rotation_test(group, id, kind)
	# Casi speciali, uno per linea quanto basta.
	match n:
		0:
			await _downed_test(group, id, kind)
		1:
			await _focus_test(group, id, kind)
		2:
			await _tilt_test(group, id)
	# Ucciso mentre carica (l'ultimo), altrimenti dopo il colpo.
	if n == ELITES.size() - 1:
		await _death_test(group, id)
	else:
		await _kill(id)
	_reset_tamer()
	await _frames(3)


# A terra non attacca: il colpo in carica si perde, e finché è a terra niente.
func _downed_test(group: String, id: int, kind: EnemyData) -> void:
	_place_tamer(id)
	var t: Dictionary = await _next_telegraph(id)
	if t.is_empty():
		_check(group, "a terra: un attacco da interrompere", false, "")
		return
	var hp_before: int = _tamer.hp
	await _knock_down(id, kind)
	await _frames(2)
	_check(group, "a terra: l'attacco in carica si perde", _cancels.has(t["attack"]) and not _landings.has(t["attack"]) and _shown(t["attack"]).is_empty(), "")
	var down_seen: float = 0.0
	var count: int = _telegraphs_seen.size()
	while _elites.has(id) and _elites[id]["downed"]:
		await get_tree().process_frame
		down_seen += get_process_delta_time()
	_check(group, "a terra: nessun attacco per %.1f s" % down_seen, _telegraphs_seen.size() == count and down_seen > 1.0 and _tamer.hp == hp_before, "%d attacchi" % (_telegraphs_seen.size() - count))
	var again: Dictionary = await _next_telegraph(id)
	_check(group, "rialzato, attacca di nuovo", not again.is_empty(), "")
	if not again.is_empty():
		await _until_over(again["attack"])


# In Focus l'area resta segnata più a lungo (in secondi veri): la carica
# scorre in secondi di gioco.
func _focus_test(group: String, id: int, kind: EnemyData) -> void:
	_place_tamer(id)
	var t: Dictionary = await _next_telegraph(id)
	if t.is_empty():
		_check(group, "Focus: un attacco da rallentare", false, "")
		return
	_press_focus()
	await _frames(2)
	_check(group, "Focus acceso (velocità %.2f)" % _time.sim_speed, _time.focus_active and _time.sim_speed < 0.5, "")
	var real: float = 0.0
	while real < FOCUS_WAIT and not _landings.has(t["attack"]):
		await get_tree().process_frame
		real += get_process_delta_time()
	var shown: Dictionary = _shown(t["attack"])
	_check(group, "Focus: dopo %.1f s veri il colpo non è ancora partito (fuori Focus sì)" % real, not _landings.has(t["attack"]) and real > kind.elite_telegraph_seconds, "")
	_check(group, "Focus: la carica va piano (%.0f%%)" % (shown.get("progress", 0.0) * 100.0), not shown.is_empty() and shown["progress"] < 0.6, "")
	_press_focus()
	await _until_over(t["attack"])
	var landing: Dictionary = _landings.get(t["attack"], {})
	var waited: float = landing.get("time", INF) - t["time"]
	_check(group, "Focus: in tempo di gioco il colpo parte sempre dopo %.1f s, nel primo frame in cui sono passati" % kind.elite_telegraph_seconds, _on_time(waited, kind.elite_telegraph_seconds, landing.get("step", 0.0)), _timing(waited, landing.get("step", 0.0)))


# La camera si abbassa mentre l'area è segnata: l'area resta a terra, al suo
# posto, e il colpo si disegna coi sistemi che seguono l'inclinazione.
func _tilt_test(group: String, id: int) -> void:
	_place_tamer(id)
	var t: Dictionary = await _next_telegraph(id)
	if t.is_empty():
		_check(group, "camera: un attacco da guardare", false, "")
		return
	await _frames(1)
	var tilt: float = _horde.camera_config.tilt_degrees
	var low: float = tilt - 12.0
	_camera.tilt_changed.emit(low)
	await _frames(2)
	var points: PackedVector3Array = _telegraphs.drawn_points()
	var on_ground: bool = not points.is_empty()
	for p: Vector3 in points:
		if absf(p.y - GroundShapes.HEIGHT) > TOLERANCE:
			on_ground = false
	var shown: Dictionary = _shown(t["attack"])
	_check(group, "camera abbassata (%.0f°): l'area resta stesa a terra, allo stesso posto" % low, on_ground and not shown.is_empty() and (shown["a"] as PackedVector2Array) == t["a"], "%d punti" % points.size())
	var follows: bool = _camera.tilt_changed.is_connected(_effects.on_camera_tilt_changed) and _camera.tilt_changed.is_connected(_volumes.on_camera_tilt_changed) and _camera.tilt_changed.is_connected(_horde.on_camera_tilt_changed)
	await _until_over(t["attack"])
	_check(group, "camera abbassata: il colpo parte, disegnato dai sistemi che seguono la camera", follows and _landings.has(t["attack"]) and _landings[t["attack"]]["effects"] > 0, "")
	_camera.tilt_changed.emit(tilt)


# Ucciso mentre carica: il colpo si perde e non attacca più.
func _death_test(group: String, id: int) -> void:
	_place_tamer(id)
	var t: Dictionary = await _next_telegraph(id)
	if t.is_empty():
		_check(group, "morto: un attacco da interrompere", false, "")
		return
	var hp_before: int = _tamer.hp
	var count: int = _telegraphs_seen.size()
	await _kill(id)
	var waited: float = 0.0
	while waited < 2.0:
		await get_tree().process_frame
		waited += get_process_delta_time()
	_check(group, "morto mentre carica: il colpo si perde, e non attacca più", _cancels.has(t["attack"]) and not _landings.has(t["attack"]) and _telegraphs_seen.size() == count and _tamer.hp == hp_before and _attacks.charging_count() == 0, "")


# A turno e fuori portata, col domatore tenuto a ogni frame alla distanza
# voluta (la folla non lo sposta): vicino, dove arrivano tutte e due, le due
# mosse si alternano; se una arriva molto meno lontano dell'altra, fuori dalla
# sua portata l'élite usa due volte di fila l'altra (una delle due volte
# salta il turno di quella corta), e di nuovo vicino tocca a quella saltata.
func _rotation_test(group: String, id: int, kind: EnemyData) -> void:
	var moves: Array[TechniqueData] = kind.elite_techniques
	var short: int = 0 if _move_reach(moves[0]) <= _move_reach(moves[1]) else 1
	var long: int = 1 - short
	var short_reach: float = _move_reach(moves[short])
	var long_reach: float = _move_reach(moves[long])
	var near: float = clampf(short_reach * NEAR_SHARE, kind.radius + _tamer.data.radius, TAMER_DISTANCE)
	kind.elite_attack_interval = _test_interval()
	var first: Dictionary = await _held_telegraph(id, near)
	var second: Dictionary = await _held_telegraph(id, near)
	var alternate: bool = not first.is_empty() and not second.is_empty() and moves.has(first["technique"]) and moves.has(second["technique"]) \
			and first["technique"] != second["technique"]
	_check(group, "vicino (a %.1f, arrivano tutte e due): le due mosse a turno" % near, alternate, "%s, poi %s" % [_name_of(first), _name_of(second)])
	if long_reach - short_reach < FAR_GAP:
		return
	var far: float = (short_reach + long_reach) * 0.5
	var x: Dictionary = await _held_telegraph(id, far)
	var y: Dictionary = await _held_telegraph(id, far)
	var skips: bool = not x.is_empty() and not y.is_empty() and x["technique"] == moves[long] and y["technique"] == moves[long]
	_check(group, "fuori portata di %s (a %.1f, arriva a %.1f): due volte di fila %s (arriva a %.1f)" % [moves[short].display_name, far, short_reach, moves[long].display_name, long_reach],
			skips, "%s, poi %s" % [_name_of(x), _name_of(y)])
	var back: Dictionary = await _held_telegraph(id, near)
	_check(group, "di nuovo vicino (a %.1f): tocca a %s, saltata prima" % [near, moves[short].display_name], not back.is_empty() and back["technique"] == moves[short], _name_of(back))


# Tiene il domatore a "distance" dall'élite, a ogni frame, finché arriva il
# prossimo attacco di questo élite e il suo colpo parte (o si perde). Ridà
# l'attacco, o {} se non arriva.
func _held_telegraph(id: int, distance: float) -> Dictionary:
	var start: int = _telegraphs_seen.size()
	var found: Dictionary = {}
	var waited: float = 0.0
	_tamer.on_heal_requested(1.0)
	while waited < WAIT_LIMIT and _elites.has(id):
		if found.is_empty():
			for k: int in range(start, _telegraphs_seen.size()):
				if _telegraphs_seen[k]["elite"] == id:
					found = _telegraphs_seen[k]
					break
		if not found.is_empty() and (_landings.has(found["attack"]) or _cancels.has(found["attack"])):
			return found
		_place_tamer(id, distance)
		await get_tree().process_frame
		waited += get_process_delta_time()
	return found


# "A turno", con la regola del gioco: la mossa a cui tocca, o se da lì non
# arriva fino al domatore la prossima che ci arriva.
func _check_turn(group: String, what: String, t: Dictionary) -> void:
	var expected: Dictionary = t["expected"]
	var technique: TechniqueData = t["technique"]
	if not expected.has("move"):
		_check(group, "%s: a turno" % what, false, "per la regola nessuna mossa arriva fino al domatore (a %.2f)" % expected.get("distance", -1.0))
		return
	var label: String = "%s: a turno, la tecnica %d" % [what, expected["index"] + 1]
	if expected["skipped"]:
		label = "%s: a turno toccava alla tecnica %d, che non arriva fino al domatore (a %.1f, arriva a %.1f): la %d" % [what, expected["turn"] + 1, expected["distance"], expected["turn_reach"], expected["index"] + 1]
	_check(group, label, technique == expected["move"], "%s, domatore a %.2f" % [technique.display_name, expected["distance"]])


# La regola del gioco (EliteAttacks), rifatta qui: a turno, ma se la mossa a
# cui tocca non arriva fino al domatore, la prossima che ci arriva.
func _expected_move(id: int, distance: float) -> Dictionary:
	if not _kind_of.has(id):
		return {"distance": distance}
	var moves: Array[TechniqueData] = (_kind_of[id] as EnemyData).elite_techniques
	var turn: int = _turn_next.get(id, 0)
	for step: int in moves.size():
		var index: int = (turn + step) % moves.size()
		if moves[index] != null and distance <= _move_reach(moves[index]):
			return {"move": moves[index], "index": index, "skipped": step > 0, "turn": turn, "turn_reach": _move_reach(moves[turn]), "distance": distance}
	return {"distance": distance}


# Fin dove arriva una mossa dall'élite: la gittata se si mira, il raggio
# attorno a sé se non si mira.
func _move_reach(technique: TechniqueData) -> float:
	return technique.radius if technique.shape == TechniqueData.Shape.NO_AIM else technique.attack_range


# Se la mossa fa piovere colpi piccoli sparsi (Thunderhead, Crystal Shower).
func _scattered(technique: TechniqueData) -> bool:
	return _attacks.config.scatter_strikes > 1 and technique.hit_radius > 0.0 \
			and technique.effect in [TechniqueData.Effect.BOLT_RAIN, TechniqueData.Effect.CRYSTAL_RAIN]


# L'area dell'attacco è quella dei dati della mossa ("numeri e aree come
# oggi", passo M29): forma, grandezza, gittata, e da dove parte.
func _area_matches(t: Dictionary) -> bool:
	var technique: TechniqueData = t["technique"]
	var a: PackedVector2Array = t["a"]
	var b: PackedVector2Array = t["b"]
	var from: Vector2 = t["elite_pos"]
	if a.is_empty() or a.size() != b.size():
		return false
	match technique.shape:
		TechniqueData.Shape.LINE, TechniqueData.Shape.CONE:
			var size: float = technique.width if technique.shape == TechniqueData.Shape.LINE else technique.angle_degrees
			return t["shape"] == technique.shape and a.size() == 1 and a[0].distance_to(from) <= TOLERANCE \
					and absf(a[0].distance_to(b[0]) - technique.attack_range) <= TOLERANCE and _near(t["size"], size)
	if t["shape"] != TechniqueData.Shape.CIRCLE:
		return false
	var center: Vector2 = a[0]
	if technique.shape == TechniqueData.Shape.CIRCLE:
		if center.distance_to(from) > technique.attack_range + TOLERANCE:
			return false
	elif technique.effect == TechniqueData.Effect.BOLT_RAIN:
		# Cade dove va il domatore (dov'è, più il pezzo di strada che fa nel
		# tempo della mira).
		var lead: float = (_kind_of[t["elite"]] as EnemyData).elite_aim_lead_seconds if _kind_of.has(t["elite"]) else 0.0
		if center.distance_to(t["tamer"]) > _tamer.data.move_speed * lead + TOLERANCE:
			return false
	elif center.distance_to(from) > TOLERANCE:
		return false
	if not _scattered(technique):
		return a.size() == 1 and _near(t["size"], technique.radius)
	if a.size() != _attacks.config.scatter_strikes or not _near(t["size"], technique.hit_radius):
		return false
	for point: Vector2 in a:
		if point.distance_to(center) > technique.radius - technique.hit_radius + TOLERANCE:
			return false
	return true


func _area_words(technique: TechniqueData) -> String:
	match technique.shape:
		TechniqueData.Shape.LINE:
			return "linea lunga %.1f, larga %.1f" % [technique.attack_range, technique.width]
		TechniqueData.Shape.CONE:
			return "cono lungo %.1f, aperto %.0f°" % [technique.attack_range, technique.angle_degrees]
	var where: String = "entro %.1f" % technique.attack_range
	if technique.shape == TechniqueData.Shape.NO_AIM:
		where = "attorno al domatore" if technique.effect == TechniqueData.Effect.BOLT_RAIN else "attorno a sé"
	if _scattered(technique):
		return "%d cerchi di raggio %.1f sparsi in %.1f, %s" % [_attacks.config.scatter_strikes, technique.hit_radius, technique.radius, where]
	return "cerchio di raggio %.1f, %s" % [technique.radius, where]


func _area_detail(t: Dictionary) -> String:
	var a: PackedVector2Array = t["a"]
	var b: PackedVector2Array = t["b"]
	if a.is_empty():
		return "nessuna area"
	return "%d aree, grandezza %.2f, da %.2f dall'élite, lunga %.2f" % [a.size(), t["size"], a[0].distance_to(t["elite_pos"]), a[0].distance_to(b[0])]


func _name_of(t: Dictionary) -> String:
	return (t["technique"] as TechniqueData).display_name if not t.is_empty() else "nessun attacco"


# --- Posa ------------------------------------------------------------------------

func _play_pose() -> void:
	await _frames(3)
	var kind: EnemyData = _kinds()[_pose - 1]
	kind.elite_attack_interval = POSE_INTERVAL
	_horde.spawn(POSE_CROWD, 0)
	var id: int = await _bring(kind)
	var left: float = POSE_SECONDS
	var landed_seen: int = 0
	var still_left: float = 0.0  # dopo un colpo il domatore resta fermo un attimo
	while left > 0.0:
		if _landings.size() > landed_seen:
			landed_seen = _landings.size()
			still_left = POSE_STILL_AFTER_HIT
		# Finché l'élite non carica un colpo il domatore gli resta a qualche
		# passo: così il balzo e la carica si vedono per intero.
		if _attacks.charging_count() == 0 and still_left <= 0.0:
			_place_tamer(id, POSE_TAMER_DISTANCE)
		await get_tree().process_frame
		left -= get_process_delta_time()
		still_left -= get_process_delta_time()
		_tamer.on_heal_requested(1.0)
	print("Attacchi degli élite: posa finita (%s, %d attacchi)." % [kind.stage_data().display_name, _used.get(id, []).size()])
	if _quit_at_end:
		get_tree().quit()


# --- Aiuti ------------------------------------------------------------------------

func _kinds() -> Array[EnemyData]:
	var kinds: Array[EnemyData] = []
	for element: String in ELITES:
		kinds.append(load("res://data/enemies/%s_elite.tres" % element) as EnemyData)
	return kinds


func _all_have_two(kinds: Array[EnemyData]) -> bool:
	for kind: EnemyData in kinds:
		if kind.elite_techniques.size() != 2 or kind.elite_attack_interval <= 0.0 or kind.elite_telegraph_seconds <= 0.0 or kind.elite_attack_damage <= 0.0:
			return false
		# Le tecniche sono della sua linea: le sue firme o le mosse delle sue
		# liste (dal passo M4 gli stadi non hanno più tecniche fisse).
		var own: Array[TechniqueData] = kind.monster.signature_moves_at(kind.monster.stages.size() - 1)
		var entries: Array[MoveEntry] = []
		entries.append_array(kind.monster.start_moves)
		entries.append_array(kind.monster.level_moves)
		entries.append_array(kind.monster.goal_moves)
		entries.append_array(kind.monster.stage_moves)
		for entry: MoveEntry in entries:
			if entry.exists():
				own.append(entry.move)
		for technique: TechniqueData in kind.elite_techniques:
			# Thunderhead è dell'élite di Fulmine anche se dal passo N7 il lemure non la impara più.
			if not own.has(technique) and not (technique.move_kind == TechniqueData.MoveKind.ELEMENT and kind.types.has(technique.type)):
				return false
	return true


# Fa arrivare l'élite e ci mette accanto il domatore.
func _bring(kind: EnemyData) -> int:
	var before: int = _spawned.size()
	_horde.on_elite_requested(kind)
	await _frames(2)
	if _spawned.size() == before:
		return -1
	var id: int = _spawned[before][0]
	_place_tamer(id)
	await _frames(2)
	return id


# Il domatore a distance (TAMER_DISTANCE se non si dice) dall'élite, dalla
# parte del centro dell'arena.
func _place_tamer(id: int, distance: float = TAMER_DISTANCE) -> void:
	if not _elites.has(id):
		return
	var elite_pos: Vector2 = _elites[id]["pos"]
	var toward: Vector2 = (-elite_pos).normalized() if elite_pos.length() > 0.1 else Vector2.RIGHT
	_set_tamer(elite_pos + toward * distance)


func _reset_tamer() -> void:
	_set_tamer(Vector2.ZERO)


func _set_tamer(at: Vector2) -> void:
	_tamer.global_position = Vector3(at.x, 0.0, at.y)
	_tamer.position_changed.emit(_tamer.global_position)


func _tamer_flat() -> Vector2:
	return Vector2(_tamer.global_position.x, _tamer.global_position.z)


# Il prossimo attacco di questo élite (dopo quelli già visti).
func _next_telegraph(id: int) -> Dictionary:
	var start: int = _telegraphs_seen.size()
	var waited: float = 0.0
	while waited < WAIT_LIMIT:
		for k: int in range(start, _telegraphs_seen.size()):
			if _telegraphs_seen[k]["elite"] == id:
				return _telegraphs_seen[k]
		await get_tree().process_frame
		waited += get_process_delta_time()
	return {}


func _until_over(attack: int) -> void:
	var waited: float = 0.0
	while not _landings.has(attack) and not _cancels.has(attack) and waited < WAIT_LIMIT:
		await get_tree().process_frame
		waited += get_process_delta_time()


func _shown(attack: int) -> Dictionary:
	for area: Dictionary in _telegraphs.shown_areas():
		if area["attack"] == attack:
			return area
	return {}


# Il punto fuori da tutte le aree più vicino al domatore, se ci arriva a piedi
# in tempo; altrimenti Vector2.INF.
func _safe_point(t: Dictionary) -> Vector2:
	var from: Vector2 = _tamer_flat()
	var budget: float = t["seconds"] * _tamer.data.move_speed * SAFE_SHARE
	var distance: float = 0.25
	while distance <= budget:
		for k: int in 32:
			var q: Vector2 = from + Vector2.from_angle(TAU * k / 32.0) * distance
			var safe: bool = true
			for side: int in 9:
				var probe: Vector2 = q + (Vector2.from_angle(TAU * side / 8.0) * SAFE_MARGIN if side < 8 else Vector2.ZERO)
				if EliteAttacks.inside(t["shape"], t["a"], t["b"], t["size"], probe):
					safe = false
					break
			# Senza passare addosso all'élite (il domatore lo sposterebbe).
			var elite_pos: Vector2 = t["elite_pos"]
			var closest: Vector2 = Geometry2D.get_closest_point_to_segment(elite_pos, from, q)
			if safe and closest.distance_to(elite_pos) >= minf(ELITE_CLEARANCE, from.distance_to(elite_pos) - 0.01):
				return q
		distance += 0.25
	return Vector2.INF


# Il domatore cammina fino al punto, alla sua velocità (in tempo di gioco).
func _walk_to(target: Vector2, attack: int) -> void:
	while not _landings.has(attack) and not _cancels.has(attack):
		var at: Vector2 = _tamer_flat()
		if at.distance_to(target) < 0.001:
			return
		var step: float = _tamer.data.move_speed * get_process_delta_time() * _time.sim_speed
		_set_tamer(at.move_toward(target, step))
		await get_tree().process_frame


# Se la tecnica sposta l'élite (Flèche, Battering Ram).
func _moves(technique: TechniqueData) -> bool:
	return technique.dash_speed > 0.0 and technique.effect in [TechniqueData.Effect.LEAP_AND_BURN, TechniqueData.Effect.DASH, TechniqueData.Effect.DASH_AND_BURN]


# Balzo e carica: prima l'élite resta fermo a guardare l'area, poi va fino al
# punto del colpo (il centro del cerchio del balzo, la fine della linea della
# carica) e ci arriva quando il colpo parte; nel balzo sale ad arco, nella
# carica resta a terra; dopo il colpo resta lì. Il punto d'arrivo è dove
# l'orda lo dice nel frame in cui parte il colpo (dopo, riprende a camminare);
# "resta lì" si guarda come prima, dal primo frame dopo il colpo.
func _check_motion(group: String, what: String, t: Dictionary, landing: Dictionary, kind: EnemyData) -> void:
	var technique: TechniqueData = t["technique"]
	var motion: Dictionary = _motion.get(t["attack"], {})
	var id: int = t["elite"]
	if motion.is_empty() or not _elites.has(id):
		_check(group, "%s: si vede come si muove l'élite" % what, false, "")
		return
	var leap: bool = technique.effect == TechniqueData.Effect.LEAP_AND_BURN
	var goal: Vector2 = (t["a"] as PackedVector2Array)[0] if leap else (t["b"] as PackedVector2Array)[0]
	# Sul domatore l'élite non ci entra: si ferma a contatto.
	var slack: float = kind.radius + _tamer.data.radius + MOTION_TOLERANCE if leap else MOTION_TOLERANCE
	var landed_at: Vector2 = landing["elite_pos"]
	var settled: Vector2 = _elites[id]["pos"]
	var settled_time: float = _game_time
	_check(group, "%s: nella prima metà dell'area segnata l'élite sta fermo" % what, motion["early"] < 0.01, "spostato di %.3f" % motion["early"])
	_check(group, "%s: %s fino al punto del colpo (da %.1f di distanza)" % [what, "salta" if leap else "carica", (t["elite_pos"] as Vector2).distance_to(goal)], landed_at.distance_to(goal) <= slack and (t["elite_pos"] as Vector2).distance_to(goal) > 1.0, "a %.2f dal punto (al massimo %.2f)" % [landed_at.distance_to(goal), slack])
	if leap:
		# Il volo dura poco (distanza / velocità della tecnica: 0,05-0,1 s di
		# gioco): sul PC di Davide sono 3-6 frame, qui col disegno fatto dal
		# processore anche nessuno. In ogni frame che cade nel volo l'élite
		# deve essere all'altezza dell'arco, e mai più su della cima.
		_check(group, "%s: salta ad arco (fino a %.1f più in alto, dai dati della tecnica): in ogni frame all'altezza dell'arco" % [what, technique.leap_height], motion["arc_error"] <= ARC_TOLERANCE and motion["peak"] <= technique.leap_height + MOTION_TOLERANCE,
				"volo di %.3f s, %d frame in volo, su di %.2f al massimo, scarto dall'arco %.3f" % [motion["travel"], motion["flying"], motion["peak"], motion["arc_error"]])
	else:
		_check(group, "%s: carica a terra, senza saltare" % what, motion["peak"] <= MOTION_TOLERANCE, "su di %.2f" % motion["peak"])
	await _frames(3)
	var after: Vector2 = _elites[id]["pos"] if _elites.has(id) else Vector2.INF
	# Riprende a camminare (alla sua velocità, per il tempo di gioco passato
	# dal colpo), ma la folla non lo spinge via e non torna indietro.
	var walked: float = kind.move_speed * (_game_time - settled_time)
	_check(group, "%s: dopo il colpo resta lì, a terra" % what, after.distance_to(settled) < walked + STAY_SLACK and after.distance_to(settled) < after.distance_to(t["elite_pos"]) and _elites[id]["height"] <= motion["base"] + MOTION_TOLERANCE, "%s -> %s, spostato di %.2f (al massimo %.2f)" % [settled, after, after.distance_to(settled), walked + STAY_SLACK])


# L'altezza dell'arco del balzo dopo "elapsed" secondi di gioco dall'inizio
# della carica: a terra durante l'attesa, poi mezzo seno fino alla cima
# (leap_height) e giù, in "travel" secondi che finiscono quando parte il colpo.
func _arc_height(motion: Dictionary, elapsed: float) -> float:
	if motion["leap"] <= 0.0 or motion["travel"] <= 0.0:
		return 0.0
	var flown: float = elapsed - (motion["seconds"] - motion["travel"])
	if flown <= 0.0:
		return 0.0
	return sin(PI * clampf(flown / motion["travel"], 0.0, 1.0)) * motion["leap"]


func _knock_down(id: int, kind: EnemyData) -> void:
	var weak: TypeData = null
	for element: TypeData in _chart.elements():
		if weak == null and _chart.matchup(element, kind.types) > 0:
			weak = element
	_probing = true
	for n: int in 3:
		var attack: AttackInfo = AttackInfo.new(1.0, weak, true)
		attack.can_react = true
		attack.leaves_mark = false
		attack.single_target = true
		_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _elites[id]["pos"], _elites[id]["pos"], 0.05, attack)
	await _frames(2)
	_probing = false


func _kill(id: int) -> void:
	if not _elites.has(id):
		return
	_probing = true
	# Ancora qualche frame se il colpo va a vuoto: l'élite può essere in
	# mezzo a un balzo o a una carica (si sposta di molto in un frame).
	for tries: int in KILL_TRIES:
		var attack: AttackInfo = AttackInfo.new(BIG_DAMAGE, _chart.elements()[0], false)
		attack.leaves_mark = false
		attack.single_target = true
		_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _elites[id]["pos"], _elites[id]["pos"], 0.05, attack)
		await _frames(3)
		if not _elites.has(id):
			break
	_probing = false


func _press_focus() -> void:
	var press: InputEventAction = InputEventAction.new()
	press.action = &"focus"
	press.pressed = true
	Input.parse_input_event(press)
	var release: InputEventAction = InputEventAction.new()
	release.action = &"focus"
	release.pressed = false
	Input.parse_input_event(release)


func _only_and_both(used: Array, techniques: Array[TechniqueData]) -> bool:
	for technique: TechniqueData in used:
		if not techniques.has(technique):
			return false
	for technique: TechniqueData in techniques:
		if not used.has(technique):
			return false
	return true


func _names(used: Array) -> String:
	var names: PackedStringArray = PackedStringArray()
	for technique: TechniqueData in used:
		if not names.has(technique.display_name):
			names.append(technique.display_name)
	return ", ".join(names)


func _finish() -> void:
	if _failures.is_empty():
		print("Attacchi degli élite: tutto come previsto (%d controlli)." % _checks)
	else:
		print("Attacchi degli élite: qualcosa non va (%d controlli su %d):" % [_failures.size(), _checks])
		for line: String in _failures:
			print("  - " + line)
	if _quit_at_end:
		get_tree().quit()


func _check(group: String, what: String, ok: bool, detail: String) -> void:
	_checks += 1
	print("  [%s] %s: %s (%s)" % ["ok" if ok else "NO", group, what, detail])
	if not ok:
		_failures.append("%s: %s (%s)" % [group, what, detail])


# Il giro accorciato della prova: TEST_INTERVAL, ma almeno TEST_INTERVAL_FRAMES
# frame lunghi come il più lungo degli ultimi (in tempo di gioco).
func _test_interval() -> float:
	var longest: float = 0.0
	for step: float in _recent_steps:
		longest = maxf(longest, step)
	return maxf(TEST_INTERVAL, TEST_INTERVAL_FRAMES * longest)


# Un tempo misurato è giusto se la cosa è successa nel primo frame in cui
# erano passati "expected" secondi di gioco: non prima, e nel frame prima
# (waited - step) non ci si era ancora arrivati.
func _on_time(waited: float, expected: float, step: float) -> bool:
	return waited >= expected - TOLERANCE and waited - step < expected + TOLERANCE


func _timing(waited: float, step: float) -> String:
	return "%.3f s, nel frame di %.3f s" % [waited, step]


func _near(value: float, expected: float) -> bool:
	return absf(value - expected) <= TOLERANCE * maxf(absf(expected), 1.0)


func _frames(count: int) -> void:
	for n: int in count:
		await get_tree().process_frame
