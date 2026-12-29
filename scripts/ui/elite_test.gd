extends Node3D
## Prova degli élite (fase 3, passi E1 ed E2): scenes/tests/test_elite.tscn.
## Usa la scaletta vera della run (data/waves/fase_2.tres) e i sistemi veri
## (Run, Orda, Tempo, All-Out, HUD, barre degli élite). Solo in questa prova:
## - l'orologio della run va più veloce (il resto del gioco no), al massimo
##   di un secondo di gioco per frame, così annuncio e arrivo restano separati;
## - nessun nemico comune nasce dalla run (solo gli élite), così i controlli
##   non dipendono dalla folla;
## - i nemici non fanno danno al domatore (il colpo al domatore non è collegato).
## I colpi li dà la prova, come li darebbe il Combattimento (stesso segnale
## area_damage_requested, stessa funzione dei proiettili hit_first_enemy).
##
## Nel pannello Output: un "[ok]" o "[NO]" per controllo, poi la riga finale
## "Élite: tutto come previsto (N controlli)." oppure l'elenco di cosa non va.
## Opzioni (dopo "--"):
##   --quit-at-end   si chiude da sola alla fine
##   --fast=30       quante volte più veloce va l'orologio della run (1 = vero)
##   --pose=1        niente controlli: per guardarlo. Annuncio, arrivo del
##                   primo élite con qualche nemico attorno; quando è vicino
##                   al domatore, due colpi sulla debolezza (barra dello
##                   Squilibrio a 2 tacche su 3)
##   --pose=2        come 1, poi il terzo colpo: l'élite a terra

## Numeri della sola prova.
const DEFAULT_FAST: float = 30.0
## L'orologio della run non salta più di tanto in un frame.
const MAX_RUN_STEP: float = 1.0
## Danno dei colpi di prova: piccolo, l'élite non deve morire.
const PROBE_DAMAGE: float = 1.0
const DOWNED_PROBE_DAMAGE: float = 10.0
const TOLERANCE: float = 0.001
const POSE_CROWD: int = 60
## In posa i colpi partono quando l'élite è a questa distanza dal domatore
## (al massimo dopo tanti secondi).
const POSE_NEAR: float = 6.0
const POSE_WAIT_LIMIT: float = 15.0
## Secondi veri dopo cui un élite che non arriva conta come errore.
const ARRIVAL_TIMEOUT: float = 120.0
## Fine della run: l'élite in più arriva tanti secondi dopo la fine, e per
## quanti secondi veri si guarda che l'annuncio resti spento.
const LATE_ELITE_AFTER_END: float = 2.0
const END_WATCH_SECONDS: float = 1.0

@onready var _run: RunSystem = $RunSystem
@onready var _time: TimeSystem = $TimeSystem
@onready var _horde: Horde = $Horde
@onready var _all_out: AllOutSystem = $AllOutSystem
@onready var _bars: EliteBars = $EliteBars
@onready var _hud: Hud = $Hud

var _quit_at_end: bool = false
var _fast: float = DEFAULT_FAST
var _pose: int = 0
var _checks: int = 0
var _failures: PackedStringArray = PackedStringArray()

var _chart: TypeChart = load("res://data/types/chart.tres")
var _hunter: ClassData = load("res://data/classes/cacciatore.tres")
var _combat: CombatConfig = load("res://data/config/combat.tres")
var _time_config: TimeConfig = load("res://data/config/time.tres")

# Quello che arriva dai segnali.
var _clock: float = 0.0
var _wave_element: TypeData
var _announced: Array = []  # [élite, secondi, orologio, testo dell'HUD]
var _requested: Array = []  # [élite, orologio, elemento dell'ondata]
var _spawned: Array = []  # [numero, élite]
var _elites: Dictionary = {}  # numero -> {pos, hp, max_hp, stagger, max, downed, height}
var _elite_frames: int = 0
var _elite_knocks: int = 0
var _common_knocks: int = 0
# Per misurare quanto resta a terra: tempo di gioco dal knockdown.
var _down_watch: int = -1
var _down_time: float = 0.0
var _down_measured: float = -1.0
var _down_last_delta: float = 0.0
# Dopo l'ultimo arrivo l'orologio della run si ferma (così la run non finisce
# da sola mentre si prova lo Squilibrio), finché non lo riavvia la prova della
# fine della run.
var _hold_run: bool = false
var _run_ended: Array = []  # [vinta, orologio]


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--quit-at-end":
			_quit_at_end = true
		elif arg.begins_with("--fast="):
			_fast = maxf(arg.trim_prefix("--fast=").to_float(), 1.0)
		elif arg.begins_with("--pose="):
			_pose = arg.trim_prefix("--pose=").to_int()
	_run.run_clock_changed.connect(func(elapsed: float, _d: float) -> void: _clock = elapsed)
	_run.wave_changed.connect(func(element: TypeData, _s: float) -> void: _wave_element = element)
	_run.elite_announced.connect(_on_elite_announced)
	# Dopo tutti gli altri (anche l'HUD), così si legge quello che mostra.
	_run.elite_announced.connect(_after_elite_announced, CONNECT_DEFERRED)
	_run.elite_requested.connect(func(kind: EnemyData) -> void: _requested.append([kind, _clock, _wave_element]))
	_run.run_ended.connect(func(survived: bool, elapsed: float) -> void: _run_ended.append([survived, elapsed]))
	_horde.elite_spawned.connect(func(id: int, kind: EnemyData, _p: Vector2) -> void: _spawned.append([id, kind]))
	_horde.elites_changed.connect(_on_elites_changed)
	_horde.elite_knocked_down.connect(func(_id: int, _p: Vector2) -> void: _elite_knocks += 1)
	_horde.enemies_knocked_down.connect(func(count: int) -> void: _common_knocks += count)
	# Cacciatore: per il +20 dell'All-Out e per quanto resta a terra (3,5 s).
	_all_out.on_class_chosen(_hunter)
	_horde.on_class_chosen(_hunter)
	print("Élite: prova con l'orologio della run x%.0f%s" % [_fast, "" if _pose == 0 else ", posa %d" % _pose])
	if _pose > 0:
		_play_pose.call_deferred()
	else:
		_play.call_deferred()


func _process(delta: float) -> void:
	# L'orologio della run (solo lui) va più veloce, ma senza salti grandi.
	var speed: float = _fast if _fast <= 1.0 else minf(_fast, MAX_RUN_STEP / maxf(delta, 0.0001))
	if _pose > 0 and _clock >= 170.0:
		speed = 1.0  # in posa, l'annuncio si guarda col tempo vero
	if _hold_run:
		speed = 0.0
	_run.on_sim_speed_changed(speed)


func _on_elite_announced(kind: EnemyData, seconds: float) -> void:
	_announced.append([kind, seconds, _clock, ""])


func _after_elite_announced(_kind: EnemyData, _seconds: float) -> void:
	if not _announced.is_empty():
		_announced[_announced.size() - 1][3] = _hud.elite_announcement()


func _on_elites_changed(ids: PackedInt32Array, positions: PackedVector2Array, hps: PackedFloat32Array, max_hps: PackedFloat32Array, staggers: PackedInt32Array, stagger_maxes: PackedInt32Array, downed: PackedByteArray, heights: PackedFloat32Array, _held: PackedByteArray) -> void:
	_elite_frames += 1
	_elites.clear()
	for n: int in ids.size():
		_elites[ids[n]] = {"pos": positions[n], "hp": hps[n], "max_hp": max_hps[n], "stagger": staggers[n], "max": stagger_maxes[n], "downed": downed[n] == 1, "height": heights[n]}
	# Quanto resta a terra: il tempo di gioco dell'orda dal frame del knockdown
	# (compreso) a quello in cui si rialza.
	if _down_watch >= 0 and _elites.has(_down_watch):
		var frame: float = get_process_delta_time()
		_down_time += frame
		if not _elites[_down_watch]["downed"]:
			_down_measured = _down_time
			_down_last_delta = frame
			_down_watch = -1


# --- La prova -------------------------------------------------------------------

func _play() -> void:
	await _frames(2)
	await _arrivals()
	_hold_run = true
	if _spawned.is_empty():
		_finish()
		return
	await _stagger_test()
	await _never_random()
	await _run_end_test()
	_finish()


# E1: gli élite arrivano ai minuti giusti, con l'annuncio prima, e sono la
# creatura giusta allo stadio 3, grande e con tanta vita.
func _arrivals() -> void:
	var wave: WaveData = _run.wave
	var times: PackedFloat32Array = wave.elite_seconds
	_check("scaletta", "élite ai minuti 3, 5, 7 e 9", times == PackedFloat32Array([180.0, 300.0, 420.0, 540.0]), str(times))
	_check("scaletta", "ognuno degli 8 elementi ha il suo élite, e ogni linea il suo", _one_per_element(wave), "%d élite" % wave.elites.size())
	var biggest_common: float = 0.0
	var toughest_common: float = 0.0
	for kind: EnemyData in _horde.enemy_types:
		if not kind.elite:
			biggest_common = maxf(biggest_common, kind.sprite_size)
			toughest_common = maxf(toughest_common, kind.max_hp)
	for k: int in times.size():
		var target: float = times[k]
		var waited: float = 0.0
		while _requested.size() <= k and waited < ARRIVAL_TIMEOUT:
			await get_tree().process_frame
			waited += get_process_delta_time()
		if _requested.size() <= k:
			_check("minuto %d" % int(target / 60.0), "arriva", false, "nessun élite dopo %.0f s veri" % waited)
			return
		await _frames(2)
		var minute: String = "minuto %d" % int(target / 60.0)
		var request: Array = _requested[k]
		var kind: EnemyData = request[0]
		var clock: float = request[1]
		var element: TypeData = request[2]
		_check(minute, "arriva al momento giusto", clock >= target - TOLERANCE and clock <= target + MAX_RUN_STEP + TOLERANCE, "orologio %.2f s" % clock)
		var announce: Array = _announced[k] if k < _announced.size() else []
		_check(minute, "annunciato prima, con la stessa creatura", not announce.is_empty() and announce[0] == kind and announce[1] > wave.elite_announce_seconds - MAX_RUN_STEP - TOLERANCE and announce[1] <= wave.elite_announce_seconds + TOLERANCE,
				"annuncio a %.2f s, %.2f s prima" % [announce[2], announce[1]] if not announce.is_empty() else "nessun annuncio")
		var stage: StageData = kind.stage_data()
		var stage_name: String = stage.display_name if stage != null else "?"
		var banner: String = announce[3] if not announce.is_empty() else ""
		_check(minute, "l'annuncio è a schermo col nome della creatura", banner.contains("ÉLITE IN ARRIVO") and banner.contains(stage_name), "\"%s\"" % banner)
		if element != null:
			_check(minute, "è la creatura dell'elemento dominante (%s)" % element.display_name, kind.types.size() > 0 and kind.types[0] == element and kind.monster != null and kind.monster.primary_type == element, kind.display_name)
		else:
			_check(minute, "ondata mista: uno degli 8 élite", wave.elites.has(kind), kind.display_name)
		_check(minute, "stadio 3 della linea, sprite dello stadio 3", kind.elite and kind.stage == 3 and kind.monster != null and kind.monster.stages.size() >= 3 and kind.draw_sprite() == kind.monster.stages[2].sprite and kind.draw_sprite() != null, "%s, stadio %d" % [kind.display_name, kind.stage])
		# Gli élite nascono nell'ordine in cui la run li chiede.
		var id: int = _spawned[k][0] if _spawned.size() > k and _spawned[k][1] == kind else -1
		var info: Dictionary = _elites.get(id, {})
		_check(minute, "è nell'orda, con la vita dei dati", not info.is_empty() and _near(info["max_hp"], kind.max_hp) and info["hp"] > kind.max_hp - TOLERANCE, "vita %s" % (("%.1f / %.1f" % [info["hp"], info["max_hp"]]) if not info.is_empty() else "-"))
		_check(minute, "grande quanto dicono i dati, più dei nemici comuni, con molta più vita", not info.is_empty() and info["height"] >= kind.sprite_size - TOLERANCE and kind.sprite_size > biggest_common and kind.max_hp >= toughest_common * 5.0, "alto %.2f (comuni fino a %.2f), vita %.0f (comuni fino a %.0f)" % [info.get("height", 0.0), biggest_common, kind.max_hp, toughest_common])
		_check(minute, "Squilibrio da 3 colpi, vuoto all'arrivo", not info.is_empty() and info["max"] == 3 and info["stagger"] == 0 and kind.stagger_hits == 3, "%d/%d" % [info.get("stagger", -1), info.get("max", -1)])
		var bar: Dictionary = _bar_of(id)
		_check(minute, "ha la sua barra sopra", not bar.is_empty() and _near(bar["hp_fraction"], 1.0) and bar["stagger"] == 0 and bar["stagger_max"] == 3, str(bar))
		await _frames(1)
		var after: String = _hud.elite_announcement()
		_check(minute, "dopo l'arrivo l'annuncio dice che è arrivato", after.contains("arrivato") and after.contains(stage_name), "\"%s\"" % after)


# E2: lo Squilibrio. Colpi su un élite solo (il più vicino al punto mirato).
func _stagger_test() -> void:
	var id: int = _spawned[0][0]
	var kind: EnemyData = _spawned[0][1]
	var group: String = "Squilibrio (%s)" % kind.stage_data().display_name
	var weak: TypeData = null
	var neutral: TypeData = null
	for element: TypeData in _chart.elements():
		var matchup: int = _chart.matchup(element, kind.types)
		if matchup > 0 and weak == null:
			weak = element
		if matchup == 0 and neutral == null:
			neutral = element
	_check(group, "c'è un elemento debole e uno neutro", weak != null and neutral != null, "%s / %s" % [weak.display_name if weak else "-", neutral.display_name if neutral else "-"])
	if weak == null or neutral == null:
		return
	# Attacchi base sulla debolezza (area e proiettile): niente Squilibrio.
	_hit(id, _attack(weak, false, false))
	_hit(id, _attack(weak, false, false))
	_horde.hit_first_enemy(_elites[id]["pos"], 0.05, _attack(weak, false, false))
	await _frames(1)
	_check(group, "gli attacchi base sulla debolezza non lo riempiono", _elites[id]["stagger"] == 0 and not _elites[id]["downed"], "Squilibrio %d" % _elites[id]["stagger"])
	# Tecniche non sulla debolezza: niente.
	for n: int in 3:
		_hit(id, _attack(neutral, true, true))
	await _frames(1)
	_check(group, "3 tecniche non sulla debolezza (%s) non lo riempiono" % neutral.display_name, _elites[id]["stagger"] == 0 and not _elites[id]["downed"], "Squilibrio %d" % _elites[id]["stagger"])
	# Gli scatti di un'area che resta a terra (colpo di tecnica ma non di lancio): niente.
	for n: int in 3:
		_hit(id, _attack(weak, true, false))
	await _frames(1)
	_check(group, "gli scatti di un'area che resta a terra non lo riempiono", _elites[id]["stagger"] == 0 and not _elites[id]["downed"], "Squilibrio %d" % _elites[id]["stagger"])
	# Focus vuoto, per vedere la ricarica.
	_time.on_focus_granted(-_time_config.focus_max)
	# Due colpi di tecnica sulla debolezza: non basta.
	for n: int in 2:
		var before_focus: float = _time.focus
		_hit(id, _attack(weak, true, true))
		_check(group, "colpo %d di %s: nessuna ricarica del Focus" % [n + 1, weak.display_name], _near(_time.focus, before_focus), "%.2f -> %.2f" % [before_focus, _time.focus])
		await _frames(1)
		_check(group, "colpo %d sulla debolezza: Squilibrio %d/3, in piedi" % [n + 1, n + 1], _elites[id]["stagger"] == n + 1 and not _elites[id]["downed"], "Squilibrio %d, a terra %s" % [_elites[id]["stagger"], _elites[id]["downed"]])
	var bar: Dictionary = _bar_of(id)
	var info: Dictionary = _elites[id]
	_check(group, "la barra mostra vita e 2 tacche su 3", not bar.is_empty() and bar["stagger"] == 2 and bar["stagger_max"] == 3 and not bar["downed"] and _near(bar["hp_fraction"], info["hp"] / info["max_hp"]) and bar["hp_fraction"] < 1.0, str(bar))
	_check(group, "la barra sta sopra la sua testa", not bar.is_empty() and absf(bar["position"].x - info["pos"].x) < 0.01 and bar["position"].y > info["height"] * bar["up"].y, "barra a %s, élite a %s alto %.2f" % [bar.get("position"), info["pos"], info["height"]])
	# La barra segue l'inclinazione della camera.
	var tilt: float = _horde.camera_config.tilt_degrees
	var focus_tilt: float = tilt - 7.0
	_bars.on_camera_tilt_changed(focus_tilt)
	await _frames(1)
	bar = _bar_of(id)
	var expected_up: Vector3 = Basis(Vector3.RIGHT, deg_to_rad(-focus_tilt)).y
	_check(group, "la barra segue l'inclinazione della camera (%.0f°)" % focus_tilt, not bar.is_empty() and bar["up"].distance_to(expected_up) < 0.001, "su %s, atteso %s" % [bar.get("up"), expected_up])
	_bars.on_camera_tilt_changed(tilt)
	# Il terzo: a terra.
	var focus_before: float = _time.focus
	var charge_before: float = _all_out.charge
	var commons_before: int = _common_knocks
	_hit(id, _attack(weak, true, true))
	_check(group, "Focus +%.0f per il knockdown di un élite" % _time_config.focus_per_elite_knockdown, _near(_time.focus - focus_before, 25.0) and _near(_time_config.focus_per_elite_knockdown, 25.0), "%.2f -> %.2f" % [focus_before, _time.focus])
	_check(group, "Cacciatore: +20 All-Out per un élite a terra", _near(_all_out.charge - charge_before, 20.0), "%.2f -> %.2f" % [charge_before, _all_out.charge])
	_check(group, "non conta anche come nemico comune (niente +5 / +4 in più)", _common_knocks == commons_before and _elite_knocks == 1, "comuni %d, élite %d" % [_common_knocks - commons_before, _elite_knocks])
	_down_watch = id
	_down_time = 0.0
	_down_measured = -1.0
	await _frames(1)
	_check(group, "al terzo colpo va a terra, e lo Squilibrio si riazzera", _elites[id]["downed"] and _elites[id]["stagger"] == 0, "a terra %s, Squilibrio %d" % [_elites[id]["downed"], _elites[id]["stagger"]])
	bar = _bar_of(id)
	_check(group, "la barra lo mostra a terra", not bar.is_empty() and bar["downed"] and bar["stagger"] == 0, str(bar))
	# A terra: +25% di danno, e altri colpi sulla debolezza non riempiono la barra.
	var hp_before: float = _elites[id]["hp"]
	_hit(id, _attack(neutral, true, true, DOWNED_PROBE_DAMAGE))
	await _frames(1)
	var taken: float = hp_before - _elites[id]["hp"]
	_check(group, "a terra prende +25% di danno", _near(taken, DOWNED_PROBE_DAMAGE * _combat.downed_damage_taken) and _near(_combat.downed_damage_taken, 1.25), "colpo da %.1f, tolti %.2f" % [DOWNED_PROBE_DAMAGE, taken])
	_hit(id, _attack(weak, true, true))
	await _frames(1)
	_check(group, "a terra i colpi sulla debolezza non riempiono lo Squilibrio", _elites[id]["stagger"] == 0 and _elite_knocks == 1, "Squilibrio %d" % _elites[id]["stagger"])
	while _down_measured < 0.0 and _elites.has(id):
		await get_tree().process_frame
	var down_seconds: float = _hunter.knockdown_seconds
	_check(group, "resta a terra quanto dice la classe (Cacciatore %.1f s)" % down_seconds, _down_measured >= down_seconds - TOLERANCE and _down_measured - _down_last_delta < down_seconds + TOLERANCE, "%.2f s di gioco" % _down_measured)
	# Rialzato: servono di nuovo 3 colpi.
	for n: int in 2:
		_hit(id, _attack(weak, true, true))
	await _frames(1)
	_check(group, "rialzato, 2 colpi non bastano più (la barra era ripartita da zero)", _elites[id]["stagger"] == 2 and not _elites[id]["downed"] and _elite_knocks == 1, "Squilibrio %d, a terra %s" % [_elites[id]["stagger"], _elites[id]["downed"]])
	focus_before = _time.focus
	_hit(id, _attack(weak, true, true))
	var focus_gain: float = _time.focus - focus_before
	await _frames(1)
	_check(group, "il terzo lo rimanda a terra, Focus di nuovo +25", _elites[id]["downed"] and _elite_knocks == 2 and _near(focus_gain, 25.0), "a terra %s, Focus +%.2f" % [_elites[id]["downed"], focus_gain])


# La run finisce nei secondi dell'annuncio, prima che l'élite arrivi:
# l'annuncio si spegne e non torna, e l'élite non arriva. Solo qui la
# scaletta ha un élite in più, 2 s dopo la fine della run (che finisce a
# 10:00 con la vittoria, mentre l'annuncio è acceso).
func _run_end_test() -> void:
	var group: String = "fine della run"
	var wave: WaveData = _run.wave
	var end: float = wave.total_seconds()
	var times: PackedFloat32Array = wave.elite_seconds
	var extra: float = end + LATE_ELITE_AFTER_END
	times.append(extra)
	wave.elite_seconds = times
	var announced_before: int = _announced.size()
	var requested_before: int = _requested.size()
	_hold_run = false
	var waited: float = 0.0
	var seen: String = ""  # l'annuncio a schermo nell'ultimo frame prima della fine
	while _run_ended.is_empty() and waited < ARRIVAL_TIMEOUT:
		seen = _hud.elite_announcement()
		await get_tree().process_frame
		waited += get_process_delta_time()
	_check(group, "l'élite in più è annunciato prima della fine (a %.0f s)" % (extra - wave.elite_announce_seconds), _announced.size() == announced_before + 1 and String(_announced.back()[3]).contains("ÉLITE IN ARRIVO"), "%d annunci nuovi" % (_announced.size() - announced_before))
	_check(group, "la run finisce (vinta a %.0f s) mentre l'annuncio è acceso" % end, _run_ended.size() == 1 and _run_ended[0][0] and seen.contains("ÉLITE IN ARRIVO"), "%s, a schermo \"%s\"" % [_run_ended, seen])
	await _frames(1)
	_check(group, "finita la run, l'annuncio dell'élite si spegne", _hud.elite_announcement() == "", "\"%s\"" % _hud.elite_announcement())
	await _seconds(END_WATCH_SECONDS)
	_check(group, "e non torna, e l'élite non arriva", _hud.elite_announcement() == "" and _requested.size() == requested_before and _hud.elite_warning() == "", "\"%s\", %d élite nuovi" % [_hud.elite_announcement(), _requested.size() - requested_before])
	times.remove_at(times.size() - 1)
	wave.elite_seconds = times


# Gli élite non nascono mai a caso con l'orda.
func _never_random() -> void:
	var before: int = _spawned.size()
	_horde.spawn(200)
	await _frames(2)
	_check("orda", "200 nemici a caso: nessun élite fra loro", _spawned.size() == before, "%d élite nuovi" % (_spawned.size() - before))


func _finish() -> void:
	if _failures.is_empty():
		print("Élite: tutto come previsto (%d controlli)." % _checks)
	else:
		print("Élite: qualcosa non va (%d controlli su %d):" % [_failures.size(), _checks])
		for line: String in _failures:
			print("  - " + line)
	if _quit_at_end:
		get_tree().quit()


# --- Posa ------------------------------------------------------------------------

func _play_pose() -> void:
	while _requested.is_empty():
		await get_tree().process_frame
	_horde.spawn(POSE_CROWD)
	var id: int = _spawned[0][0]
	# Si aspetta che sia entrato bene nello schermo (il domatore sta al centro).
	var waited: float = 0.0
	while waited < POSE_WAIT_LIMIT and (not _elites.has(id) or (_elites[id]["pos"] as Vector2).length() > POSE_NEAR):
		await get_tree().process_frame
		waited += get_process_delta_time()
	var kind: EnemyData = _spawned[0][1]
	var weak: TypeData = null
	for element: TypeData in _chart.elements():
		if weak == null and _chart.matchup(element, kind.types) > 0:
			weak = element
	for n: int in 2:
		_hit(id, _attack(weak, true, true))
		await _seconds(0.6)
	if _pose >= 2:
		await _seconds(1.0)
		_hit(id, _attack(weak, true, true))
	await _frames(1)
	print("Élite: posa pronta (%s, Squilibrio %d/3)." % [kind.stage_data().display_name, _elites.get(id, {}).get("stagger", -1)])
	if _quit_at_end:
		await _seconds(2.0)
		get_tree().quit()


# --- Aiuti ------------------------------------------------------------------------

# Un colpo come quelli del Combattimento. technique: può mandare a terra;
# launch: è il colpo di lancio (quello che può fare reazione). Senza segno,
# così fra un colpo di prova e l'altro non scattano reazioni.
func _attack(element: TypeData, technique: bool, launch: bool, damage: float = PROBE_DAMAGE) -> AttackInfo:
	var attack: AttackInfo = AttackInfo.new(damage, element, technique)
	attack.can_react = launch
	attack.leaves_mark = false
	attack.single_target = true
	return attack


# Un colpo su un élite solo: il nemico più vicino al punto in cui è.
func _hit(id: int, attack: AttackInfo) -> void:
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _elites[id]["pos"], _elites[id]["pos"], 0.05, attack)


func _bar_of(id: int) -> Dictionary:
	for bar: Dictionary in _bars.shown_bars():
		if bar["id"] == id:
			return bar
	return {}


func _one_per_element(wave: WaveData) -> bool:
	var seen: Dictionary = {}
	for kind: EnemyData in wave.elites:
		if kind.types.is_empty() or not kind.elite:
			return false
		seen[kind.types[0]] = true
	return seen.size() == 8 and RosterLines.ROSTER.monsters.all(func(line: MonsterData) -> bool: return wave.elites.filter(func(kind: EnemyData) -> bool: return kind.monster == line).size() == 1)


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
	var left: float = seconds
	while left > 0.0:
		await get_tree().process_frame
		left -= get_process_delta_time()
