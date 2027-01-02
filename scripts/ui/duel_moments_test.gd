extends Node
## Prova dei momenti forti del duello (docs/PIANO_REGIA_DUELLO.md, passo G5):
## gli attrezzi (rallentatore, lampi, fogli a terra), l'entrata, CHIUDE!,
## All-Out, il turno del boss, metà vita, il finale, e duelli interi.
## --film=<cartella> non controlla niente: fotografa i momenti, per guardarli
## (serve uno schermo; con --only un momento solo).
## Con --only=orders anche --kind=<genere> e --with=<mostri>.
## Opzioni dopo "--": --quit-at-end (codice 1 se qualcosa non va),
## --only=<pezzo> una parte sola (tools, entrance, closing, allout, boss, rage,
## ending, orders, whole: per whole anche --count=N, da lanciare insieme).

const DUEL_SCENE: PackedScene = preload("res://scenes/boss_duel.tscn")
const SQUAD: DuelSetup = preload("res://data/duel/prova_famiglie.tres")
const FOURTH: MonsterData = preload("res://data/monsters/lemure.tres")
const COMER: MonsterData = preload("res://data/monsters/talpa_geode.tres")
const CONFIG: DuelStageConfig = preload("res://data/config/duel_stage.tres")
const KEG: TechniqueData = preload("res://data/moves/fire/powder_keg.tres")
const CALTROPS: TechniqueData = preload("res://data/moves/metal/caltrops.tres")
const RAMPASSO: BossData = preload("res://data/bosses/rampasso.tres")
const CONFIG_DUEL: DuelConfig = preload("res://data/config/duel.tres")
const NEAR: float = 0.03
const FRAME: float = 0.035

var _scene: Node3D
var _duel: DuelSystem
var _stage: DuelStage
var _hud: DuelHud
var _camera: DuelCamera
## [nome del segnale, quando, argomenti], in ordine: del duello e della scena.
var _events: Array[Array] = []
var _clock: float = 0.0
## Quanto correva la scena a ogni fotogramma: [quando, velocità degli effetti].
var _pace: float = 1.0
var _only: String = ""
## Con --only=whole: con quanti mostri (--count=N; senza, tutti).
var _counts: Array[int] = [1, 2, 3, 4]
var _film: String = ""
var _floored: bool = false  # il boss comincia a terra (dopo la tana della brughiera)
## Con --only=orders: un ordine solo (il suo genere) e quanti mostri (0 = tutti).
var _kind: int = -1
var _with: int = 0
## Il duello che si apre ha un mostro in riserva.
var _benched: bool = false
## Vero mentre si apre un duello con la medusa che protegge.
var _angelic: bool = false
## Si gioca con la squadra del duello di prova (tasto B), com'è: per il video.
var _real_squad: bool = false
var _checks: int = 0
var _failures: int = 0


func _ready() -> void:
	# Qui si prova la difesa di prima (parate e schivate); gli interventi li prova test_duel_interventions.
	(load("res://data/config/duel.tres") as DuelConfig).interventions = false
	(load("res://data/config/duel.tres") as DuelConfig).orders = false
	for option: String in OS.get_cmdline_user_args():
		if option.begins_with("--only="):
			_only = option.trim_prefix("--only=")
		elif option.begins_with("--count="):
			_counts = [int(option.trim_prefix("--count="))]
		elif option.begins_with("--film="):
			_film = option.trim_prefix("--film=")
		elif option.begins_with("--kind="):
			_kind = option.trim_prefix("--kind=").to_int()
		elif option.begins_with("--with="):
			_with = option.trim_prefix("--with=").to_int()
	if OS.get_cmdline_user_args().has("--tour"):
		await _tour()
		get_tree().quit()
		return
	if not _film.is_empty():
		await _film_all()
		get_tree().quit()
		return
	if _part("tools"):
		await _check_tools()
		await _check_ground_sheets()
	if _part("entrance"):
		await _check_entrance()
	if _part("floored"):
		await _check_floored()
	if _part("closing"):
		await _check_closing()
	if _part("allout"):
		await _check_all_out()
	if _part("boss"):
		await _check_parry()
		await _check_fallen()
		await _check_saved()
		await _check_downed()
	if _part("rage"):
		await _check_rage()
	if _part("ending"):
		await _check_ending()
	if _part("orders"):
		await _check_orders()
	if _part("whole"):
		for count: int in _counts:
			for hurried: bool in [false, true]:
				await _play_whole(count, hurried)
	print("I momenti forti del duello: %s (%d controlli)." % ["tutto come previsto" if _failures == 0 else "%d ERRORI" % _failures, _checks])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failures == 0 else 1)


func _part(what: String) -> bool:
	return _only.is_empty() or _only == what


func _process(delta: float) -> void:
	_clock += delta


# --- Gli attrezzi ---

func _check_tools() -> void:
	await _open(3)
	# I numeri con cui si gioca; la camera non rallenta: intanto gira attorno (duel_flow.tres).
	var slowest: float = CONFIG.played().slow_pace
	_stage.slow(0.4)
	_check("rallentatore: gli effetti rallentano", is_equal_approx(_pace, slowest) and slowest < 0.5, "%.2f" % _pace)
	_check("rallentatore: bagliori e figure con loro, la camera no", _paces() == [1.0, snappedf(slowest, 0.001), snappedf(slowest, 0.001)], str(_paces()))
	await _pause(0.3)
	_check("rallentatore: dura quanto si è chiesto", is_equal_approx(_pace, slowest))
	await _pause(0.15)
	_check("rallentatore: poi tutto torna normale", is_equal_approx(_pace, 1.0) and _paces() == [1.0, 1.0, 1.0], str(_paces()))
	_stage.slow(5.0)
	_stage.on_boss_attack_started(null, 0)
	_check("coi colpi del boss in arrivo niente rallentatore", is_equal_approx(_pace, 1.0))
	_stage.slow(5.0)
	_check("e non riparte finché arrivano", is_equal_approx(_pace, 1.0))
	_stage.on_boss_attack_finished()
	_stage.on_pace_changed(3.0)
	_stage.slow(0.6)
	_check("con Invio tenuto anche il rallentatore corre", is_equal_approx(_pace, 3.0 * slowest), "%.2f" % _pace)
	await _pause(0.25)
	_check("e finisce prima", is_equal_approx(_pace, 3.0), "%.2f" % _pace)
	_stage.on_pace_changed(1.0)
	# Spento nei dati.
	var numbers: DuelStageConfig = CONFIG.duplicate() as DuelStageConfig
	numbers.slow_strength = 0.0
	numbers.flash_strength = 0.0
	_stage.set("_numbers", numbers)
	_stage.slow(0.4)
	_check("forza zero: nessun rallentatore", is_equal_approx(_pace, 1.0))
	_events.clear()
	_stage.flash_screen(Color.WHITE)
	_check("forza zero: nessun lampo", _count("screen_flashed") == 0)
	_stage.set("_numbers", CONFIG)
	# Un lampo a tutto schermo ogni mezzo secondo, non di più.
	await _pause(0.6)
	_events.clear()
	_stage.flash_screen(Color.WHITE)
	await _pause(0.2)
	_stage.flash_screen(Color.WHITE)
	_check("due lampi vicini: se ne vede uno", _count("screen_flashed") == 1, "%d" % _count("screen_flashed"))
	await _pause(0.4)
	_stage.flash_screen(Color.WHITE)
	_check("dopo mezzo secondo se ne vede un altro", _count("screen_flashed") == 2 and CONFIG.flash_gap >= 0.5, "%d" % _count("screen_flashed"))
	# Un colpo che aspetta e poi scatta è già girato verso il bersaglio.
	var sparks: DuelSparks = _stage.sparks()
	sparks.clear()
	var from: Vector3 = Vector3(6.0, 4.0, -2.6)
	var to: Vector3 = Vector3(-0.6, 1.0, -0.2)
	sparks.fly(from, to, Color.RED, 1.0, 0.6, 0.0, true)
	var least: float = 1.0
	for k: int in 6:
		for node: MeshInstance3D in sparks.get_children():
			if node.visible:
				var view: Basis = sparks.get("_view")
				var flat: Vector3 = (to - from) - view.z * (to - from).dot(view.z)
				least = minf(least, node.basis.x.normalized().dot(flat.normalized()))
		await get_tree().process_frame
	_check("un colpo del boss nasce già girato verso chi colpisce", least > 0.99, "%.2f" % least)


# I fogli stesi: con la camera così bassa si alzano un po' verso chi guarda.
func _check_ground_sheets() -> void:
	await _open(3)
	for title: String in ["VolumeEffects", "AttackEffects"]:
		var effects: Node3D = _scene.get_node(NodePath(title)) as Node3D
		var rise: float = effects.get("flat_rise")
		_check("%s: nel duello i fogli a terra si alzano" % title, rise >= 10.0 and rise <= 30.0, "%.0f" % rise)
		var loose: Node3D = (load("res://scenes/%s.tscn" % title.to_snake_case()) as PackedScene).instantiate() as Node3D
		_check("%s: nella partita restano stesi" % title, is_zero_approx(loose.get("flat_rise")))
		loose.free()
	var view: Basis = CameraConfig.sprite_basis(4.0, -35.0)
	var lying: Array[Vector3] = [Vector3(1.0, 0.0, 0.0), Vector3(0.0, 0.0, -1.0), Vector3.UP]
	for axis: Vector3 in GroundShapes.raised(lying, view, 0.0):
		_check("rialzo zero: niente cambia", lying.has(axis))
	var raised: Array[Vector3] = GroundShapes.raised(lying, view, 16.0)
	var back: Vector3 = Vector3(-view.z.x, 0.0, -view.z.z).normalized()
	var far: float = raised[0].y * lying[0].dot(back) + raised[1].y * lying[1].dot(back)
	_check("il bordo lontano sale di quanto chiesto", is_equal_approx(far, sin(deg_to_rad(16.0))), "%.3f" % far)
	# Uno grande si alza di meno: al centro, dove sta il boss, mai oltre le caviglie.
	for half: float in [0.8, 2.6, 4.5]:
		var axes: Array[Vector3] = GroundShapes.raised(lying, view, 16.0, Vector3.ZERO, half)
		var middle: float = GroundShapes.raised_center(axes, Vector2.ONE * half * 2.0)
		_check("foglio largo %.1f: il centro resta basso" % (half * 2.0), middle <= 0.5 and middle >= 0.15, "%.2f" % middle)
	_check("il foglio resta quadrato", is_zero_approx(raised[0].dot(raised[1])) and is_equal_approx(raised[0].length(), 1.0) and raised[2].is_equal_approx(raised[0].cross(raised[1])))


# --- L'entrata ---

func _check_entrance() -> void:
	for count: int in [2, 4]:
		await _open(count, true)
		var from: float = _clock
		_check("entrata: la schermata lascia vedere il boss", _hud.state.entering and _cut().darkness() > 0.9, "%.2f" % _cut().darkness())
		await _pause(0.45)
		_check("entrata: poi si vede la scena", _cut().darkness() < 0.01, "%.2f" % _cut().darkness())
		var eyes: Vector2 = _camera.unproject_position(_stage.eyes_point()) / get_viewport().get_visible_rect().size
		_check("entrata: comincia dagli occhi del boss", eyes.distance_to(Vector2(0.5, 0.5)) < 0.15 and _camera.aim().distance < 6.0, str(eyes))
		await _wait_for("boss_roared")
		_check("entrata: ruggisce e si legge il suo nome", _count("title_shown") == 1 and _args("title_shown")[0] == _duel.boss.title() and _cut().shown_title() == _duel.boss.title())
		_check("entrata: intanto non si sceglie", _count("choices_offered") == 0)
		await _wait_for("choices_offered")
		var seconds: float = _clock - from
		_check("entrata: dura al massimo 3 secondi", seconds <= 3.0 + FRAME and seconds > 2.0, "%.2f s" % seconds)
		_check("entrata: il nome una volta sola", _count("title_shown") == 1 and _count("boss_roared") == 1)
		_check("entrata: arretra fino alla vista generale", _camera.aim().origin() == CONFIG.wide_shot and not _hud.state.entering and _cut().is_clear())
		await _pause(0.4)
		_check("entrata: tutti al loro posto", _settled(), _who_is_out())
	# Invio la salta: subito, e a metà ruggito.
	for wait: float in [0.1, 1.2]:
		await _open(3, true)
		await _pause(wait)
		var pressed: float = _clock
		_press(&"focus_accept")
		await _wait_for("choices_offered")
		_check("Invio dopo %.1f s: si sceglie quasi subito" % wait, _clock - pressed < 0.6, "%.2f s" % (_clock - pressed))
		await _pause(0.7)
		_check("Invio non sceglie anche la mossa", _count("action_confirmed") == 0 and _hud.state.is_choosing())
		_check("saltata: niente resta a metà", _cut().is_clear() and _camera.aim().origin() == CONFIG.wide_shot and _settled(), _who_is_out())
		_check("saltata: il ruggito non arriva dopo", _count("boss_roared") == (1 if wait > 1.0 else 0))
	# Senza aspettare la scena si sceglie subito.
	await _open(3, true, func() -> void: _duel.waits_for_scene = false)
	_check("senza attese si sceglie subito", _count("choices_offered") == 1)
	await _pause(2.0)
	_check("e l'entrata non disturba", _count("boss_roared") == 0 and _cut().is_clear() and _settled(), _who_is_out())
	# Ricominciare a metà: riparte pulita.
	await _open(3, true)
	await _pause(1.3)
	_events.clear()
	_duel.start(_squad(3))
	await _wait_for("choices_offered")
	_check("ricominciare a metà entrata: una sola entrata", _count("boss_roared") == 1 and _count("choices_offered") == 1)


# --- CHIUDE! ---

func _check_closing() -> void:
	# Una mossa che non chiude: nessun taglio.
	await _open(3)
	_events.clear()
	_duel.on_action_chosen(1)
	await _wait_for("choices_offered")
	# Con la camera sempre in movimento rallenta anche il colpo buono (DuelFlow).
	_check("una mossa normale: nessun taglio e nessun rallentatore", _count("cut_shown") == 0 and (CONFIG.flow != null or _slowest() > 0.5 * CONFIG.hit_stop_pace), "%d" % _count("cut_shown"))
	for hurried: bool in [false, true]:
		await _open(3)
		_mark_closing(1)
		_events.clear()
		var from: float = _clock
		if hurried:
			Input.action_press(&"focus_accept")
		_duel.on_action_chosen(1)
		await _wait_for("cut_shown")
		var faces: Array = _args("cut_shown")[0]
		var fighter: DuelFighter = _duel._setup.fighters[0]
		_check("CHIUDE!: il muso di chi colpisce a tutto schermo", faces.size() == 1 and faces[0]["face"] == fighter.monster.sprite_at(fighter.stage - 1))
		_check("CHIUDE!: col nome della mossa", _args("cut_shown")[1] == fighter.moves[0].display_name and _cut().shown_title() == fighter.moves[0].display_name)
		_check("CHIUDE!: prima si carica, poi il taglio", _count("action_resolved") == 0 and _clock - from > 0.05)
		await _wait_for("action_resolved")
		_check("CHIUDE!: il colpo arriva finito il taglio", _cut().shown_title().is_empty())
		_check("CHIUDE!: all'impatto il rallentatore", _slowest() <= CONFIG.slow_pace * 3.0, "%.2f" % _slowest())
		await _wait_for("choices_offered")
		var seconds: float = _clock - from
		_check("CHIUDE!: la scena intera entro 4 secondi", seconds <= 4.0 and (hurried or seconds >= 2.0), "%.2f" % seconds)
		if hurried:
			_check("CHIUDE! con Invio tenuto: più svelta", seconds < 1.7, "%.2f" % seconds)
			Input.action_release(&"focus_accept")
		else:
			await _pause(0.6)
			_check("CHIUDE!: poi tutti al loro posto", _settled(), _who_is_out())
	# Powder Keg si posa adesso e scoppia il giro dopo: il taglio non è suo.
	await _open(3)
	_teach(KEG)
	_mark_closing(1)
	_events.clear()
	_duel.on_action_chosen(1)
	var bands: bool = _hud.get("_cinema")
	await _wait_for("choices_offered")
	_check("una mossa che si posa e scoppia dopo: nessun taglio, niente bande", _count("action_confirmed") == 1 and _count("cut_shown") == 0 and not bands)
	# La mossa doppia: il taglio si vede una volta sola.
	await _open(3)
	_mark_closing(1)
	_events.clear()
	_duel.on_action_chosen(1)
	_duel._repeats = 1
	await _wait_for("action_resolved", 2)
	_check("mossa doppia: un taglio solo", _count("cut_shown") == 1, "%d" % _count("cut_shown"))


# Fa dire al duello che la voce choice di chi ha la parola adesso chiude.
func _mark_closing(choice: int) -> void:
	var closes: PackedByteArray = PackedByteArray()
	closes.resize(6)
	closes[choice] = 1
	_duel.choice_marks_offered.emit(PackedInt32Array([0, 0, 0, 0, 0, 0]), closes)


# La prima mossa del primo mostro diventa move (solo in questo duello).
func _teach(move: TechniqueData) -> void:
	var fighter: DuelFighter = _duel._setup.fighters[0]
	fighter.moves = fighter.moves.duplicate()
	fighter.moves[0] = move


# --- L'All-Out ---

func _check_all_out() -> void:
	for count: int in [1, 2, 3, 4]:
		await _open(count)
		var fallen: int = count - 1 if count > 2 else -1
		if fallen >= 0:
			_knock_out(fallen)
		_duel._charge = _duel._charge_max()
		_events.clear()
		var hp: int = _duel._boss_hp
		var from: float = _clock
		_duel.on_all_out_chosen()
		_check("All-Out in %d: la vita non scende prima del colpo" % count, _duel._boss_hp == hp and _count("all_out_resolved") == 0)
		await _wait_for("cut_shown")
		var faces: Array = _args("cut_shown")[0]
		_check("All-Out in %d: nel taglio chi partecipa, e solo loro" % count, faces.size() == (count - 1 if fallen >= 0 else count), "%d" % faces.size())
		await _wait_for("all_out_resolved")
		_check("All-Out in %d: il danno arriva coi mostri" % count, _near_boss() >= 1 and _cut().shown_title().is_empty() and _duel._boss_hp < hp, "%d vicini" % _near_boss())
		_check("All-Out in %d: il lampo è sul colpo di tutti" % count, _count("screen_flashed") == 1 and absf(_when("screen_flashed") - _when("all_out_resolved")) < FRAME, "%d" % _count("screen_flashed"))
		_check("All-Out in %d: rallentatore" % count, _slowest() <= CONFIG.slow_pace)
		await _wait_for("turn_changed")
		var seconds: float = _clock - from
		_check("All-Out in %d: entro 4 secondi" % count, seconds <= 4.0 and seconds >= 2.0, "%.2f" % seconds)
		_check("All-Out in %d: poi tutti al loro posto" % count, _settled(), _who_is_out())
		if fallen >= 0:
			_check("All-Out in %d: chi è KO resta steso" % count, is_equal_approx(_stage.figure_of(fallen).fallen, 1.0))
	# La talpa sottoterra esce, corre con gli altri e torna sotto.
	await _open(3)
	_stage.on_fighter_dug(0, true)
	await _pause(0.5)
	_duel._charge = _duel._charge_max()
	_events.clear()
	_duel.on_all_out_chosen()
	await _wait_for("all_out_resolved")
	_check("All-Out con la talpa sottoterra: corre e si vede", _stage.figure_of(0).visible and _stage.figure_of(0).depth == 0.0, "%.2f" % _stage.figure_of(0).depth)
	await _wait_for("turn_changed")
	await _pause(0.5)
	_check("All-Out con la talpa sottoterra: poi torna sotto", not _stage.figure_of(0).visible and (_stage.get("_mounds")[0] as DuelFigure).visible)
	# Senza attese il danno è immediato, come sempre.
	await _open(3, true, func() -> void: _duel.waits_for_scene = false)
	_duel._charge = _duel._charge_max()
	_duel.on_all_out_chosen()
	_check("All-Out senza attese: danno subito", _count("all_out_resolved") == 1)
	for count: int in [3, 4]:
		await _check_all_out_between(count)


# Con le azioni contate l'All-Out è gratis: si lancia fra un mostro e l'altro, e
# dopo si sceglie ancora.
func _check_all_out_between(count: int) -> void:
	var who: String = "All-Out a metà round in %d" % count
	CONFIG_DUEL.set(&"orders", true)
	await _open(count)
	_stage.on_fighter_dug(0, true)
	_duel.on_fighter_picked(1)
	# Anche scegliere chi agisce riporta le voci: si aspettano quelle dopo.
	_events.clear()
	_duel.on_action_chosen(0)
	await _wait_for("choices_offered")
	await _pause(0.6)
	_duel._charge = _duel._charge_max()
	_events.clear()
	var from: float = _clock
	_duel.on_all_out_chosen()
	await _wait_for("choices_offered")
	var seconds: float = _clock - from
	_check("%s: tocca ancora al giocatore" % who, _count("turn_changed") == 0 and _count("all_out_resolved") == 1)
	_check("%s: fra 2 e 4 secondi" % who, seconds <= 4.0 and seconds >= 2.0, "%.2f" % seconds)
	await _pause(0.8)
	_check("%s: poi tutti al loro posto" % who, _settled(), _who_is_out())
	_check("%s: la talpa torna sotto" % who, not _stage.figure_of(0).visible and (_stage.get("_mounds")[0] as DuelFigure).visible)
	_check("%s: niente bande né rallentatore rimasti" % who, _hud.bands() == 0.0 and is_equal_approx(_pace, 1.0), "%.2f, %.2f" % [_hud.bands(), _pace])
	_events.clear()
	_duel.on_fighter_picked(2)
	_duel.on_action_chosen(0)
	await _wait_for("action_resolved")
	_check("%s: poi un mostro agisce come sempre" % who, _count("action_resolved") == 1)
	CONFIG_DUEL.set(&"orders", false)


func _knock_out(fighter: int) -> void:
	_duel._life[fighter] = 0.0
	_duel.fighter_life_changed.emit(fighter, 0.0, _duel._max_life[fighter])
	_duel.fighter_knocked_out.emit(fighter)


# Quanti mostri sono addosso al boss.
func _near_boss() -> int:
	return (_stage.get("_fighters") as Array).filter(func(figure: DuelFigure) -> bool: return figure.feet.distance_to(CONFIG.boss_at) < CONFIG.reach_before_boss + 1.2).size()


# Quanto è andata piano la scena, al minimo, dall'ultimo _events.clear().
func _slowest() -> float:
	var least: float = 1.0
	for event: Array in _events:
		if event[0] == "effects_pace_changed":
			least = minf(least, event[2][0])
	return least


# --- Il turno del boss ---

func _check_parry() -> void:
	await _open(3)
	await _attack("PPP")
	var sizes: Array = _popup_sizes("PARATA!")
	_check("parata: in mezzo alla serie scritte piccole, l'ultima grande", sizes.size() == 3 and sizes[0] <= 40 and sizes[1] <= 40 and sizes[2] >= 90, str(sizes))
	_check("parata: nessun rallentatore coi colpi in arrivo, poi sì", _slowest_until("boss_attack_finished") >= 1.0 and _slowest() <= CONFIG.slow_pace, "%.2f e %.2f" % [_slowest_until("boss_attack_finished"), _slowest()])
	_check("contrattacco: niente suggerimenti di parata", _hud.state.is_playing() or _hud.state.away)
	_check("contrattacco: annunciato, i numeri aspettano", _count("counter_incoming") == 1 and _count("counter_resolved") == 0)
	var hp: int = _duel._boss_hp
	var from: float = _clock
	await _wait_for("counter_resolved")
	_check("contrattacco: il danno arriva col mostro", _near_boss() == 1 and _duel._boss_hp < hp, "%d vicini" % _near_boss())
	_events.clear()
	await _wait_for("boss_preparing")
	_check("e col prossimo attacco tornano", not _hud.state.is_playing())
	_check("contrattacco: tutto entro 2 secondi e mezzo", _clock - from <= 2.5, "%.2f" % (_clock - from))
	# I chiodi fanno danno al boss che viene parato: grande resta la parata.
	await _open(3)
	_teach(CALTROPS)
	_duel.on_action_chosen(1)
	await _wait_for("choices_offered", 2)
	await _attack("PPP")
	sizes = _popup_sizes("PARATA!")
	var others: Array = (_hud.get("_popups") as Array).filter(func(popup: Dictionary) -> bool: return popup["text"] != "PARATA!").map(func(popup: Dictionary) -> int: return popup["size"])
	_check("parata coi chiodi in campo: grande è PARATA!, non il loro danno", not sizes.is_empty() and sizes[-1] >= 90 and not others.is_empty() and others.max() < 90, "%s, altre %s" % [sizes, others])
	# Parata solo l'ultimo: grande, ma niente contrattacco.
	await _open(3)
	await _attack("TTP")
	sizes = _popup_sizes("PARATA!")
	_check("solo l'ultimo parato: grande, senza contrattacco", sizes.size() == 1 and sizes[0] >= 90 and _count("counter_incoming") == 0, str(sizes))
	# L'ultimo preso: nessun rallentatore.
	await _open(3)
	await _attack("PPT")
	await _pause(0.3)
	# La mano del corpo in 3D, quando arriva, ferma tutto un attimo: è un colpo secco, non il rallentatore.
	var stopped: bool = _stage.boss_figure().hits_by_hand() and is_equal_approx(_slowest(), _stage.config.hit_stop_pace)
	_check("ultimo colpo preso: nessun rallentatore, niente PARATA grande", (_slowest() >= 1.0 or stopped) and _popup_sizes("PARATA!").max() <= 40, "%.2f" % _slowest())
	# Senza attese il contrattacco è immediato e il ritmo resta quello.
	await _open(3, true, func() -> void: _duel.waits_for_scene = false)
	await _attack("PPP")
	_check("senza attese il contrattacco è nello stesso istante", _count("counter_resolved") == 1 and is_equal_approx(_when("counter_resolved"), _when("boss_attack_finished")))


func _check_fallen() -> void:
	await _open(3)
	await _attack("TPP", 1, func() -> void: _duel._life[1] = 1.0)
	_check("KO: cade subito, al suo colpo", _when("fighter_knocked_out") < _when("boss_attack_finished") - 0.2 and is_equal_approx(_stage.figure_of(1).fallen, 1.0))
	# Con la camera sempre in movimento il nome compare quando è quasi su di lui.
	await _wait_for("title_shown")
	var title: Array = _args("title_shown")
	_check("KO: la sua scena dopo l'ultimo colpo, col suo nome", _count("title_shown") == 1 and _when("title_shown") >= _when("boss_attack_finished") and title[0] == _name_of(1), str(title))
	await _pause(0.6)
	var low: float = _camera.unproject_position(_stage.figure_of(1).home).y
	_check("KO: la fascia non lo copre", low < _cut().title_rect().position.y + 12.0, "piedi %.0f, fascia %.0f" % [low, _cut().title_rect().position.y])
	_check("KO: la camera va su di lui", _camera.aim().origin() == CONFIG.fallen_shot and _camera.aim().look_at.distance_to(_stage.place_of(1)) < 1.5)
	_events.clear()
	await _wait_for("boss_preparing")
	_check("KO: il cerchio è passato a un altro", _stage.speaker() != 1)
	await _pause(0.5)
	_check("KO: steso dov'era", _stage.figure_of(1).feet.distance_to(CONFIG.places(3)[1]) < NEAR and is_equal_approx(_stage.figure_of(1).fallen, 1.0))


	await _open(3)
	await _attack("TTT", 1, func() -> void: _duel._life[1] = 1.0)
	var texts: Array = (_hud.get("_popups") as Array).map(func(popup: Dictionary) -> String: return popup["text"])
	_check("KO: chi è già a terra non prende numeri", not texts.any(func(text: String) -> bool: return text.trim_prefix("-").trim_prefix("−") == "0"), str(texts))


func _check_saved() -> void:
	# La medusa allo stadio 3, pronta: a zero torna alla prima forma.
	await _open(3)
	await _attack("TPP", 0, func() -> void: _duel._life[0] = 1.0)
	_check("medusa: cambia forma subito", _count("fighter_saved") == 1 and _when("fighter_saved") < _when("boss_attack_finished") - 0.2)
	await _wait_for("title_shown")
	_check("medusa: la sua scena dopo l'ultimo colpo", _count("title_shown") == 1 and _when("title_shown") >= _when("boss_attack_finished") and _args("title_shown")[0] == _name_of(0), str(_args("title_shown")))
	_events.clear()
	await _wait_for("boss_preparing")
	_check("medusa: resta in piedi", is_zero_approx(_stage.figure_of(0).fallen))


func _check_downed() -> void:
	await _open(3)
	_duel._stagger = _duel._stagger_max - 1
	_duel._mark = null
	_events.clear()
	_duel.on_action_chosen(1)
	await _wait_for("boss_downed")
	_check("a terra: rallentatore mentre cade", _slowest() <= CONFIG.slow_pace)
	_check("a terra: scritta grande", _popup_sizes("A TERRA!").max() >= 90, str(_popup_sizes("A TERRA!")))
	var down_at: float = _clock
	await _wait_for("ground_kicked", _count("ground_kicked") + 1)
	_check("a terra: la polvere quando tocca terra", _clock - down_at > 0.1 and _clock - down_at < 1.3, "%.2f" % (_clock - down_at))
	await _wait_for("choices_offered")
	_check("a terra: la scena non dura troppo", _clock - _when("action_confirmed") <= 2.6, "%.2f" % (_clock - _when("action_confirmed")))


# --- Metà vita ---

func _check_rage() -> void:
	await _open(3)
	_check("sopra metà vita il cielo è quello di sempre", is_zero_approx(_rage()))
	await _attack("PPP")
	_check("sopra metà vita: rosso, ma meno, mentre attacca", is_equal_approx(_rage(), CONFIG.attack_rage), "%.2f" % _rage())
	await _finish_boss_turn()
	_check("e nella scelta torna quello di sempre", is_zero_approx(_rage()) and _count("boss_enraged") == 0, "%.2f" % _rage())
	# Il colpo che lo porta sotto metà vita.
	_duel._boss_hp = roundi(_duel._boss_max_hp * CONFIG_DUEL.low_hp_fraction) - 1
	# Le parate di prima non devono farlo cadere a metà (la Sfinge regge meno colpi).
	_duel._stagger = 0
	_events.clear()
	_duel._end_player_turn()
	await _wait_for("boss_enraged")
	_check("metà vita: dice quanti attacchi fa", _args("boss_enraged") == [CONFIG_DUEL.attacks_low_hp])
	_check("metà vita: niente suggerimenti di parata mentre ruggisce", _hud.state.is_playing() or _hud.state.away)
	_check("metà vita: prima apre la faccia", _count("title_shown") == 0)
	await _wait_for("boss_roared")
	_check("metà vita: ruggisce, col titolo", _count("boss_roared") == 1 and "%d volte" % CONFIG_DUEL.attacks_low_hp in str(_args("title_shown")), str(_args("title_shown")))
	await _wait_for("boss_preparing")
	_check("metà vita: gli attacchi aspettano il ruggito", _when("boss_preparing") - _when("boss_enraged") > 0.8 and _when("boss_preparing") - _when("boss_roared") < 2.0, "%.2f" % (_when("boss_preparing") - _when("boss_enraged")))
	await _finish_boss_turn()
	_check("metà vita: fa tre attacchi", _count("boss_attack_started") == CONFIG_DUEL.attacks_low_hp, "%d" % _count("boss_attack_started"))
	_check("metà vita: il cielo resta rosso anche nella scelta", is_equal_approx(_rage(), 1.0), "%.2f" % _rage())
	_events.clear()
	_duel._end_player_turn()
	await _finish_boss_turn()
	_check("metà vita: si infuria una volta sola", _count("boss_enraged") == 0 and is_equal_approx(_rage(), 1.0))
	_duel.start(_squad(3))
	_check("duello nuovo: il cielo è quello di sempre", is_zero_approx(_rage()))
	# Le vene spezzate della brughiera: senza collera, e il sonno.
	var setup: DuelSetup = _squad(3)
	setup.boss_stays_calm = true
	setup.boss_sleeps = true
	_duel.start(setup)
	await _wait_for("choices_offered")
	_events.clear()
	_duel._end_player_turn()
	await _wait_for("boss_slept")
	_check("sonno: la scena e la scritta", _duel._scene_busy and _hud.state.sleeping and not _hud.state.sleepy, "")
	await _finish_boss_turn()
	_check("sonno: nessun attacco, e tocca di nuovo alla squadra", _count("boss_attack_started") == 0 and not _hud.state.sleeping, "")
	_duel._boss_hp = roundi(_duel._boss_max_hp * CONFIG_DUEL.low_hp_fraction) - 1
	_events.clear()
	_duel._end_player_turn()
	await _wait_for("boss_enraged")
	await _wait_for("boss_roared")
	_check("senza collera: ruggisce, ma dice due attacchi", "ancora 2 attacchi" in str(_args("title_shown")), str(_args("title_shown")))
	await _finish_boss_turn()
	_check("senza collera: ne fa due", _count("boss_attack_started") == CONFIG_DUEL.attacks_per_turn, "%d" % _count("boss_attack_started"))


# Il resto del turno del boss, parando tutto, fino alla scelta.
func _finish_boss_turn() -> void:
	var from: float = _clock
	var turns: int = _count("choices_offered")
	while _count("choices_offered") == turns and _clock - from < 30.0:
		if _duel._state == DuelSystem._State.BOSS_ATTACK:
			var hit: int = _duel._hits.find(DuelSystem._Hit.PENDING)
			if hit >= 0 and _duel._impacts[hit] - _duel._attack_time < 0.03:
				_duel.on_parry_pressed()
		await get_tree().process_frame
	await _pause(CONFIG.rage_seconds + 0.1)


func _rage() -> float:
	return (_stage.get("_scenery") as DuelScenery).rage()


# --- Il finale ---

func _check_ending() -> void:
	await _open(3)
	_duel._boss_hp = 1
	_duel.on_action_chosen(1)
	await _check_won("con una mossa", "action_resolved")
	# Un duello nuovo riparte pulito.
	_duel.start(_squad(3))
	await _pause(0.1)
	_check("duello nuovo: il boss è intero, il domatore in piedi", _stage.boss_figure().visible and is_zero_approx(_gone()) and is_zero_approx(_stage.figure_of(DuelStage.TAMER).fallen))
	await _open(3)
	_duel._boss_hp = 1
	_duel._charge = _duel._charge_max()
	_stage.on_shield_changed(true)
	_stage.on_fighter_shield_changed(1, true)
	_stage.on_fighter_dug(2, true)
	await _pause(0.5)
	_events.clear()
	_duel.on_all_out_chosen()
	await _check_won("con l'All-Out", "all_out_resolved")
	_check("vinto: anche la talpa sottoterra esce a vedere", _stage.figure_of(2).visible and _stage.figure_of(2).depth == 0.0)
	_check("vinto con l'All-Out: gli scudi si spengono, il lampo c'è", not (_stage.get("_shield_ring") as MeshInstance3D).visible and (_stage.get("_monster_shields") as Dictionary).values().all(func(ring: MeshInstance3D) -> bool: return not ring.visible) and _flashes() == 1, "%d lampi" % _flashes())
	await _open(3)
	await _attack("PPP", 0, func() -> void: _duel._boss_hp = 1)
	await _check_won("col contrattacco", "counter_resolved")
	# Un effetto che parte da solo (la bruciatura) all'inizio del suo turno.
	await _open(3)
	_duel._boss_hp = 1
	_duel._burn_turns = 2
	_events.clear()
	_duel._end_player_turn()
	await _check_won("con la bruciatura", "burn_ticked")
	# Perso: il domatore, poi tutti i mostri.
	await _open(3)
	_duel._dealt_by.fill(0)
	_duel._tamer_hp = 1
	# La medusa allo stadio 3 lo salverebbe.
	_duel._stage_now.fill(1)
	_events.clear()
	_duel._end_player_turn()
	await _check_lost("domatore a terra", "tamer_hp_changed")
	await _open(3)
	_duel._life[1] = 1.0
	for i: int in [0, 2]:
		_duel._life[i] = 0.0
		_duel._fighter_down[i] = 1
		_stage.on_fighter_knocked_out(i)
	_duel._dealt_by[1] = 5000
	_duel._boss_attack_count = _duel.config.monster_target_every - 1
	_events.clear()
	_duel._end_player_turn()
	await _check_lost("tutti i mostri a terra", "fighter_knocked_out")
	# Senza attese il risultato è immediato.
	await _open(3, true, func() -> void: _duel.waits_for_scene = false)
	_duel._boss_hp = 1
	_duel.on_action_chosen(1)
	_check("senza attese il risultato è immediato", _count("duel_ended") == 1)
	await _pause(0.2)


func _check_won(how: String, blow: String) -> void:
	await _wait_for("duel_ending")
	_check("vinto %s: annunciato una volta, il risultato aspetta" % how, _args("duel_ending") == [true] and _count("duel_ended") == 0)
	_check("vinto %s: sull'ultimo colpo" % how, _when(blow) >= 0.0 and absf(_when("duel_ending") - _when(blow)) < 0.1)
	var eyes_last: bool = false
	var closer: bool = false
	while _count("duel_ended") == 0 and _clock - _when("duel_ending") < _finale() + 0.5:
		closer = closer or (_camera.aim() == CONFIG.win_shot and _stage.figure_of(DuelStage.TAMER).shown == 1.0)
		eyes_last = eyes_last or (_gone() > 0.0 and _gone() < 1.0 and _eyes_lit())
		await get_tree().process_frame
	var seconds: float = _clock - _when("duel_ending")
	_check("vinto %s: la scena dura il giusto" % how, seconds > 1.8 and seconds <= _finale(), "%.2f" % seconds)
	_check("vinto %s: rallentatore, il boss si dissolve con gli occhi accesi" % how, _slowest() <= CONFIG.slow_pace and is_equal_approx(_gone(), 1.0) and eyes_last)
	_check("vinto %s: prima da vicino sul domatore" % how, closer)
	_check("vinto %s: la camera è sulla squadra, il cielo si calma" % how, _camera.aim() == CONFIG.victory_shot and is_zero_approx(_rage()))
	await _pause(1.0)
	_check("vinto %s: un risultato solo, camera ferma lì" % how, _count("duel_ended") == 1 and _count("duel_ending") == 1 and _camera.aim() == CONFIG.victory_shot)


func _check_lost(how: String, blow: String) -> void:
	await _wait_for("duel_ending", 1, 30.0)
	_check("perso, %s: niente suggerimenti di parata nella scena" % how, _hud.state.is_playing() or _hud.state.away)
	_check("perso, %s: annunciato una volta, il risultato aspetta" % how, _args("duel_ending") == [false] and _count("duel_ended") == 0 and _when(blow) >= 0.0)
	await _wait_for("ground_kicked", _count("ground_kicked") + 1)
	_check("perso, %s: la polvere quando tocca terra" % how, _stage.figure_of(DuelStage.TAMER).fallen > 0.9, "%.2f" % _stage.figure_of(DuelStage.TAMER).fallen)
	await _wait_for("duel_ended")
	var seconds: float = _clock - _when("duel_ending")
	_check("perso, %s: la scena dura il giusto" % how, seconds > 1.2 and seconds <= 4.0, "%.2f" % seconds)
	var lying: Vector2 = _camera.unproject_position(_stage.figure_of(DuelStage.TAMER).home) / get_viewport().get_visible_rect().size
	_check("perso, %s: la camera è sul domatore a terra" % how, absf(lying.x - 0.5) < 0.12 and lying.y > 0.5 and lying.y < 0.8 and is_equal_approx(_stage.figure_of(DuelStage.TAMER).fallen, 1.0))
	await _pause(1.0)
	_check("perso, %s: il boss resta, un risultato solo" % how, _count("duel_ended") == 1 and is_zero_approx(_gone()))


# Un duello intero: mosse a caso (a seme fisso), quasi tutte le parate, qualche
# colpo preso. Conta quanto dura ogni scena e se qualcuna resta bloccata.
func _play_whole(count: int, hurried: bool) -> void:
	var title: String = "duello intero in %d%s" % [count, ", Invio tenuto" if hurried else ""]
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = count * 10 + int(hurried)
	await _open(count, false, func() -> void: _duel.boss.max_hp = 1100)
	_duel.on_hurry_changed(hurried)
	var split_long: float = _stage.get("_boss").model().split_seconds()
	var left: Dictionary = {}
	var stuck: int = 0
	var longest: float = 0.0
	var busy: float = 0.0
	# A metà vita chi cambia corpo si strappa la faccia, una volta sola: è la scena da guardare, col suo limite.
	var change: float = 0.0
	var rages: int = 0
	var from: float = _clock
	var heard: int = 0
	while _count("duel_ended") == 0 and _clock - from < 240.0:
		# Il finale di un corpo è più lungo: lo guarda la prova della vittoria.
		if _duel._scene_busy and _count("duel_ending") == 0:
			busy += get_process_delta_time()
			if _count("boss_enraged") > rages:
				change = maxf(change, busy)
			else:
				longest = maxf(longest, busy)
			if _duel._scene_left < CONFIG_DUEL.scene_grace_seconds * 0.5:
				stuck += 1
		else:
			busy = 0.0
			rages = _count("boss_enraged")
		if _duel._state == DuelSystem._State.CHOOSING and _count("choices_offered") > heard:
			heard = _count("choices_offered")
			if _duel._charge >= _duel._charge_max():
				_duel.on_all_out_chosen()
			else:
				_duel.on_action_chosen(dice.randi_range(0, 4))
				# Una mossa che riposa o non si può pagare non parte: attacco base.
				if _duel._state == DuelSystem._State.CHOOSING:
					_duel.on_action_chosen(0)
		elif _duel._state == DuelSystem._State.TARGETING:
			# Il primo a cui serve davvero.
			var usable: PackedByteArray = _events.filter(func(event: Array) -> bool: return event[0] == "support_targets_offered")[-1][2][3]
			_duel.on_support_target_chosen(maxi(usable.find(1), 0))
		elif _duel._state == DuelSystem._State.BOSS_ATTACK:
			var hit: int = _duel._hits.find(DuelSystem._Hit.PENDING)
			if hit >= 0 and _duel._impacts[hit] - _duel._attack_time < 0.03 and not left.has(hit):
				left[hit] = true
				if dice.randf() < 0.8:
					_duel.on_parry_pressed()
		else:
			left.clear()
		await get_tree().process_frame
	_check("%s: finisce" % title, _count("duel_ended") == 1, "stato %s, %.0f s, %d azioni, %d attacchi" % [DuelSystem._State.keys()[_duel._state], _clock - from, _count("action_confirmed"), _count("boss_attack_started")])
	_check("%s: nessuna scena bloccata" % title, stuck == 0, "%d fotogrammi oltre il massimo" % stuck)
	_check("%s: nessuna attesa oltre 4 secondi e mezzo" % title, longest <= 4.5, "%.2f" % longest)
	# Il corpo che cambia, e quello che c'è attorno: la mossa che lo ha portato lì, la caduta a terra insieme.
	# Chi si rialza piano ci mette quel che ci mette.
	var most: float = maxf(4.5, split_long + maxf(4.0, _stage.get("_boss").model().length_of(BossModel.RISE) + 2.5))
	_check("%s: la scena di metà vita non dura oltre il corpo che cambia e si rialza" % title, change <= most, "%.2f su %.2f" % [change, most])
	await _pause(1.0)
	_check("%s: alla fine tutti al loro posto" % title, _settled(), _who_is_out())


# Quanti lampi a tutto schermo si sono visti (due nello stesso istante sono uno).
func _flashes() -> int:
	var times: Dictionary = {}
	for event: Array in _events:
		if event[0] == "screen_flashed":
			times[event[1]] = true
	return times.size()


# Quanto può durare la scena di quando si vince.
func _finale() -> float:
	return CONFIG.finale_slow + DuelBoss.longest(_duel.boss.body) + CONFIG.victory_seconds + 0.1


# Mentre finisce, gli occhi sono gli ultimi a spegnersi.
func _eyes_lit() -> bool:
	return _stage.boss_figure().model().eyes_out() < 9.0


# Quanto è sparito: si disfa quello che ha dentro.
func _gone() -> float:
	return _stage.boss_figure().model().cage_gone()


# Fa partire un attacco del boss da tre colpi su target e lo gioca: una lettera
# a colpo, P = parato, T = preso. Finisce con l'ultimo colpo.
func _attack(plan: String, target: int = 0, before: Callable = Callable()) -> void:
	for k: int in _duel.boss.attacks.size():
		if _duel.boss.attacks[k].hit_delays.size() == plan.length():
			_duel._attack_cursor = k
			break
	_duel._dealt_by.fill(0)
	_duel._dealt_by[target] = 5000
	_duel._boss_attack_count = _duel.config.monster_target_every - 1
	if before.is_valid():
		before.call()
	_events.clear()
	_duel._end_player_turn()
	var from: float = _clock
	while _count("boss_attack_finished") == 0 and _clock - from < 12.0:
		if _duel._state == DuelSystem._State.BOSS_ATTACK:
			for hit: int in _duel._hits.size():
				if _duel._hits[hit] == DuelSystem._Hit.PENDING:
					if plan[hit] == "P" and _duel._impacts[hit] - _duel._attack_time < 0.03:
						_duel.on_parry_pressed()
					break
		await get_tree().process_frame


func _name_of(fighter: int) -> String:
	var one: DuelFighter = _duel._setup.fighters[fighter]
	return one.monster.name_at(one.stage - 1)


func _popup_sizes(text: String) -> Array:
	return (_hud.get("_popups") as Array).filter(func(popup: Dictionary) -> bool: return popup["text"] == text).map(func(popup: Dictionary) -> int: return popup["size"])


func _slowest_until(what: String) -> float:
	var least: float = 1.0
	for event: Array in _events:
		if event[1] >= _when(what):
			break
		if event[0] == "effects_pace_changed":
			least = minf(least, event[2][0])
	return least


# Dopo la tana della brughiera: niente ruggito, il boss resta steso per tutto il primo turno.
func _check_floored() -> void:
	_floored = true
	await _open(3, true)
	var from: float = _clock
	await _wait_for("choices_offered")
	_check("già a terra: si legge, e non ruggisce", _args("title_shown")[0] == "È A TERRA!" and _count("boss_roared") == 0)
	_check("già a terra: dura al massimo 3 secondi", _clock - from <= 3.0 + FRAME, "%.2f s" % (_clock - from))
	await _pause(0.6)
	_check("già a terra: quando si sceglie lo è ancora", _duel.get("_down") and _hud.state.is_choosing() and _cut().is_clear())
	_check("già a terra: le caselle lo dicono una volta sola", _count("boss_downed") == 1)
	_floored = false


# --- Le foto ---

func _film_all() -> void:
	DirAccess.make_dir_recursive_absolute(_film)
	if _part("entrance"):
		await _open(3, true)
		await _shoot("entrance", [0.12, 0.6, 1.12, 1.3, 1.7, 2.3, 3.0])
	if _part("floored"):
		_floored = true
		await _open(3, true)
		await _shoot("floored", [0.6, 1.4, 2.4, 3.6])
		_floored = false
	if _part("closing"):
		await _open(3)
		_mark_closing(1)
		_duel.on_action_chosen(1)
		await _shoot("closing", [0.1, 0.3, 0.42, 0.6, 0.9, 1.1, 1.25, 1.35, 1.5, 1.7, 2.0, 2.4])
	if _part("allout"):
		for count: int in [3, 4]:
			await _open(count)
			_duel._charge = _duel._charge_max()
			_duel.on_all_out_chosen()
			await _shoot("allout%d" % count, [0.2, 0.4, 0.6, 0.9, 1.15, 1.3, 1.4, 1.5, 1.7, 2.1])
	if _part("boss"):
		await _open(3)
		await _attack("PPP")
		await _shoot("boss1_parry", [0.03, 0.2, 0.4, 0.6, 0.75, 0.95, 1.3])
		await _open(3)
		await _attack("TTT", 1, func() -> void: _duel._life[1] = 1.0)
		await _shoot("boss2_fallen", [0.05, 0.3, 0.8, 1.5])
		await _open(3)
		await _attack("TTT", 0, func() -> void: _duel._life[0] = 1.0)
		await _shoot("boss3_saved", [0.05, 0.3, 0.8, 1.5])
		await _open(3)
		_duel._stagger = _duel._stagger_max - 1
		_duel.on_action_chosen(1)
		await _wait_for("boss_downed")
		await _shoot("boss4_down", [0.05, 0.2, 0.36, 0.5, 0.8])
	if _part("rage"):
		await _open(3)
		await _attack("PPP")
		await _shoot("rage1", [0.0])
		await _finish_boss_turn()
		_duel._boss_hp = roundi(_duel._boss_max_hp * CONFIG_DUEL.low_hp_fraction) - 1
		_duel._end_player_turn()
		_events.clear()
		await _wait_for("boss_enraged")
		await _shoot("rage2", [0.05, 0.3, 0.7, 1.2])
		await _finish_boss_turn()
		await _shoot("rage3", [0.1])
	if _part("ending"):
		await _open(3)
		_duel._boss_hp = 1
		_duel.on_action_chosen(1)
		await _wait_for("duel_ending")
		await _shoot("ending1_won", [0.05, 0.4, 0.8, 1.1, 1.4, 1.7, 2.0, 2.5, 3.6])
		await _open(3)
		_duel._dealt_by.fill(0)
		_duel._tamer_hp = 1
		_duel._stage_now.fill(1)
		_duel._end_player_turn()
		await _wait_for("duel_ending", 1, 30.0)
		await _shoot("ending2_lost", [0.05, 0.4, 0.9, 1.4, 2.0, 3.0])


	if _part("orders"):
		for order: DuelOrderData in _all_orders():
			for count: int in [1, 2, 3, 4]:
				if _with > 0 and count != _with or not _suits(order, count):
					continue
				await _give(order, count)
				await _shoot("order%d_%d" % [order.kind, count], [0.15, 0.38, 0.65, 0.95, 1.25, 1.55, 1.85])


# --- Le scene degli ordini (docs/PIANO_ORDINI_DOMATORE.md, passo O3) ---

# Tutti gli ordini che hanno una scena loro: quelli comuni e quelli delle classi.
func _all_orders() -> Array[DuelOrderData]:
	var out: Array[DuelOrderData] = []
	out.assign(CONFIG_DUEL.tamer_orders)
	for title: String in ["cacciatore", "specialista", "stratega"]:
		out.append((load("res://data/classes/%s.tres" % title) as ClassData).duel_order)
	out.append(CONFIG_DUEL.protect_order)
	return out.filter(func(order: DuelOrderData) -> bool: return order.kind != DuelOrderData.Kind.ALL_OUT and (_kind < 0 or order.kind == _kind))


# Quanti mostri ci vogliono: rialzare, ripetere un elemento e farsi proteggere vogliono un compagno.
func _suits(order: DuelOrderData, count: int) -> bool:
	return count > 1 or order.kind not in [DuelOrderData.Kind.RESCUE, DuelOrderData.Kind.SAME_ELEMENT, DuelOrderData.Kind.PROTECT]


# Apre un duello dove l'ordine serve, e lo dà.
func _give(order: DuelOrderData, count: int) -> void:
	CONFIG_DUEL.set(&"orders", true)
	_benched = order.kind == DuelOrderData.Kind.SWAP
	_angelic = order.kind == DuelOrderData.Kind.PROTECT
	await _open(count)
	_benched = false
	_angelic = false
	CONFIG_DUEL.set(&"orders", false)
	_duel._orders.list = [order] as Array[DuelOrderData]
	_duel._orders.begin_turn()
	_duel.set("_focus", 40.0)
	match order.kind:
		DuelOrderData.Kind.RESCUE:
			_duel._life[1] = 0.0
			_duel._fighter_down[1] = 1
			_stage.on_fighter_knocked_out(1)
			await _pause(0.5)
		DuelOrderData.Kind.SAME_ELEMENT:
			_events.clear()
			_duel.on_action_chosen(0)
			await _wait_for("choices_offered")
			await _pause(0.6)
	_events.clear()
	_duel.on_fighter_picked(count)
	await _wait_for("orders_offered")
	_hud.call("_set_overview", false)
	await _pause(0.5)
	if _film.is_empty():
		_check("%s, %d: scegliendo l'ordine si vedono tutti" % [order.display_name, count], _nobody_fades(count))
	_duel.on_action_chosen(0)
	if order.kind == DuelOrderData.Kind.SWAP:
		# Chi entra, poi al posto di chi: il secondo (da solo, l'unico).
		await _pause(0.3)
		_duel.on_action_chosen(0)
		await _pause(0.3)
		if _film.is_empty():
			_check("Cambia, %d: anche scegliendo chi esce si vedono tutti" % count, _nobody_fades(count))
		_duel.on_support_target_chosen(mini(2, count))
	if order.kind == DuelOrderData.Kind.PROTECT:
		await _pause(0.3)
		if _film.is_empty():
			_check("Angelo custode, %d: scegliendo chi protegge si vedono tutti" % count, _nobody_fades(count))
		_duel.on_support_target_chosen(2)


# Una foto a ogni istante di times (secondi da adesso).
func _shoot(title: String, times: Array) -> void:
	var from: float = _clock
	for time: float in times:
		while _clock - from < time:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s_%03d.png" % [_film, title, roundi(time * 100.0)])


func _check_orders() -> void:
	for order: DuelOrderData in _all_orders():
		var title: String = order.display_name
		for count: int in [1, 2, 3, 4]:
			if not _suits(order, count):
				continue
			await _give(order, count)
			var from: float = _when("order_given")
			_check("%s, %d mostri: l'ordine è dato" % [title, count], from >= 0.0)
			if from < 0.0:
				continue
			var places: Array = _homes()
			_check("%s: niente sfere in volo" % title, not _stage.sparks().flying())
			var focus: float = _duel._focus
			await _pause(0.3)
			_check("%s, %d: chiama da vicino" % [title, count], _camera.aim().origin() == CONFIG.order_shot if CONFIG.flow == null else _camera.place().eye().distance_to(CONFIG.order_shot.eye()) < 1.5, "%.1f" % _camera.place().eye().distance_to(CONFIG.order_shot.eye()))
			_check("%s, %d: nella chiamata nessuno sparisce" % [title, count], _nobody_fades(count))
			_check("%s: gli effetti arrivano con la scena, non prima" % title, is_equal_approx(focus, _duel._focus) and not _duel._orders.given)
			await _pause(0.4)
			_check("%s: c'è una luce" % title, _stage.sparks().lit() > 0)
			_check("%s: la camera è andata dove serve" % title, (_camera.aim().origin() == CONFIG.order_shot) == (order.kind == DuelOrderData.Kind.FOCUS))
			_check("%s, %d: e nemmeno dopo" % [title, count], _nobody_fades(count, mini(1, count - 1) if order.kind == DuelOrderData.Kind.SWAP else DuelStage.EVERYONE))
			await _wait_for("choices_offered", 1, 4.0)
			var lasted: float = _when("choices_offered") - from
			_check("%s, %d: dura %.2f s, al massimo 2" % [title, count, lasted], lasted > 0.8 and lasted <= 2.0)
			# Chi protegge non è l'ordine del giro: resta da dare.
			_check("%s: l'effetto c'è" % title, _duel._orders.given if order.kind != DuelOrderData.Kind.PROTECT else _duel._passives.guarded() == 2)
			_check("%s: nessuno ha cambiato posto" % title, _homes() == places)
			if order.kind == DuelOrderData.Kind.RESCUE:
				_check("Soccorri, %d: si è rialzato prima di tornare a scegliere" % count, _count("fighter_revived") == 1 and _stage.knocked_out_fighters().is_empty() and _stage.figure_of(1).fallen < 0.05, "%.2f" % _stage.figure_of(1).fallen)
			if order.kind == DuelOrderData.Kind.SWAP:
				_check_swapped(count)
			await _pause(0.8)
			_check("%s, %d: dopo stanno tutti dritti al loro posto" % [title, count], _settled(), _who_is_out())
			_check("%s, %d: dopo si vedono tutti" % [title, count], _stage.standing().size() == count + 1 and Array(_stage.standing()).all(func(who: int) -> bool: return _stage.is_seen(who)))
	# Con Invio tenuto la scena corre, e la mossa che usa l'ordine lo dice.
	var boost: DuelOrderData = (load("res://data/classes/specialista.tres") as ClassData).duel_order
	await _give(boost, 3)
	await _wait_for("choices_offered")
	var texts: PackedStringArray = _args("choice_boosts_offered")[0]
	var with_order: int = -1
	for k: int in texts.size():
		# Con la Sfinge anche "enigma +1" sta fra queste scritte.
		if texts[k].contains("ordine"):
			with_order = k
	_check("dopo l'ordine una mossa ne approfitta", with_order > 0, str(texts))
	_events.clear()
	_hud.get("_popups").clear()
	_duel.on_action_chosen(with_order)
	await _wait_for("action_resolved")
	var said: Array = (_hud.get("_popups") as Array).map(func(popup: Dictionary) -> String: return popup["text"])
	_check("all'impatto si legge cosa ha dato l'ordine", said.has(texts[with_order]), str(said))


# Il secondo posto è di chi è entrato: corpo, disegno, tacche della sua linea e vita sua.
func _check_swapped(count: int) -> void:
	var slot: int = mini(1, count - 1)
	var figure: RigFigure = _stage.figure_of(slot) as RigFigure
	var who: String = "Cambia, %d" % count
	_check("%s: il cambio è avvisato, poi fatto, una volta sola" % who, _count("swap_incoming") == 1 and _count("fighter_swapped") == 1 and _when("swap_incoming") <= _when("order_given") and _when("fighter_swapped") > _when("order_given") + 1.0)
	_check("%s: si vede chi è entrato, con le sue ossa" % who, (figure.material_override as ShaderMaterial).get_shader_parameter(&"sprite") == COMER.sprite_at(2) and figure.body != null and figure.body.data == COMER.rig_at(2))
	_check("%s: la casella è sua" % who, _hud.state.fighter_name(slot) == COMER.name_at(2) and is_equal_approx(_hud.state.life[slot].x, _duel._life[slot]), "%s, %s" % [_hud.state.fighter_name(slot), _hud.state.life])
	_check("%s: in riserva c'è chi è uscito" % who, _hud.state.bench.size() == 1 and _hud.state.bench[0].fighter.monster == SQUAD.fighters[slot].monster)


# Il domatore e tutti i mostri si vedono per intero.
func _nobody_fades(count: int, but: int = DuelStage.EVERYONE) -> bool:
	for who: int in range(DuelStage.TAMER, count):
		if who == but:
			continue
		if not _stage.is_seen(who) or _stage.figure_of(who).shown < 0.99:
			return false
	return true


func _homes() -> Array:
	return (_stage.get("_fighters") as Array).map(func(figure: DuelFigure) -> Vector3: return figure.home) + [_stage.figure_of(DuelStage.TAMER).home]


# --- Il cambio coi tasti, da filmare (--tour, con --write-movie) ---

func _tour() -> void:
	(load("res://data/config/duel.tres") as DuelConfig).interventions = true
	CONFIG_DUEL.set(&"orders", true)
	_real_squad = true
	for down: bool in [false, true]:
		await _open(3)
		if down:
			_duel._life[2] = 0.0
			_duel._fighter_down[2] = 1
			for node: Node in [_stage, _hud]:
				node.call(&"on_fighter_life_changed", 2, 0.0, _duel._max_life[2])
				node.call(&"on_fighter_knocked_out", 2)
		await _pause(1.6)
		_press(&"move_left")
		await _pause(1.0)
		_press(&"focus_accept")
		await _pause(1.2)
		while _hud.state.names[_hud.state.cursor] != "Cambia":
			_press(&"move_down")
			await _pause(0.45)
		await _pause(1.4)
		_press(&"focus_accept")
		await _pause(1.6)
		if _hud.state.asks_who_enters():
			_press(&"focus_accept")
			await _pause(1.4)
		for step: int in (2 if down else 0):
			_press(&"move_down")
			await _pause(0.5)
		await _pause(0.7)
		_press(&"focus_accept")
		await _wait_for("fighter_swapped")
		await _pause(1.6)
		_press(&"focus_accept")
		await _pause(1.3)
		_press(&"move_down")
		await _pause(1.0)
		_press(&"focus_accept")
		await _pause(3.2)
	_real_squad = false


# --- Il duello di prova ---

# Apre il duello con tanti mostri. entrance = si guarda anche l'entrata.
func _open(count: int, entrance: bool = false, change: Callable = Callable()) -> void:
	if _scene != null:
		_scene.queue_free()
		await get_tree().process_frame
	_scene = DUEL_SCENE.instantiate() as Node3D
	add_child(_scene)
	_duel = _scene.get_node(^"DuelSystem") as DuelSystem
	if DuelGate.practice_boss != null:
		_duel.boss = DuelGate.practice_boss
	_stage = _scene.get_node(^"DuelStage") as DuelStage
	_hud = _scene.get_node(^"Ui/DuelHud") as DuelHud
	_duel.boss = _duel.boss.duplicate() as BossData
	if not _real_squad:
		_duel.boss.max_hp = 90000
	# Qui si guarda la scena, non le debolezze: la squadra della prova è fatta per Rampasso, e
	# parate e KO vogliono un attacco da tre colpi.
	_duel.boss.types = RAMPASSO.types
	# La regola del boss ha le sue prove (test_duel_boss_rules, test_duel_boss_attacks): qui i tempi di tutti.
	_duel.boss.rule = null
	if not _duel.boss.attacks.any(func(attack: BossAttackData) -> bool: return attack.hit_delays.size() == 3):
		_duel.boss.attacks = _duel.boss.attacks.duplicate()
		_duel.boss.attacks[1] = _duel.boss.attacks[1].duplicate() as BossAttackData
		_duel.boss.attacks[1].hit_delays = RAMPASSO.attacks[1].hit_delays
	if change.is_valid():
		change.call()
	_events.clear()
	for source: Node in [_duel, _stage]:
		for info: Dictionary in source.get_script().get_script_signal_list():
			var title: String = info["name"]
			if title in ["anchors_changed", "front_anchor_changed", "tilt_changed"] or (source == _stage and title == "turn_changed"):
				continue
			source.connect(title, func(...args: Array) -> void: _events.append([title, _clock, args]))
	_stage.effects_pace_changed.connect(func(pace: float) -> void: _pace = pace)
	_duel.start(_squad(count))
	_camera = _stage.get("_camera")
	if entrance:
		return
	_press(&"focus_accept")
	await _wait_for("choices_offered")
	if not _real_squad:
		_duel.set("_focus", 999.0)
	await get_tree().process_frame


func _squad(count: int) -> DuelSetup:
	if _real_squad:
		var tamer: ClassData = load("res://data/classes/specialista.tres")
		return (load("res://data/duel/prova_classi.tres") as DuelSetup).for_class(tamer).grown(CONFIG_DUEL.wide_stats)
	var setup: DuelSetup = SQUAD.duplicate(true) as DuelSetup
	setup.boss_starts_down = _floored
	var fighters: Array[DuelFighter] = []
	for i: int in count:
		var fighter: DuelFighter = SQUAD.fighters[i % SQUAD.fighters.size()].duplicate() as DuelFighter
		if i >= SQUAD.fighters.size():
			fighter.monster = FOURTH
		fighter.stage = 3
		fighters.append(fighter)
	setup.fighters = fighters
	if _angelic:
		fighters[0].monster = load("res://data/monsters/medusa_ciclope.tres")
		fighters[0].passive = fighters[0].monster.passives[0]
	# La riserva, per l'ordine "Cambia".
	if _benched:
		var comer: DuelFighter = SQUAD.fighters[0].duplicate() as DuelFighter
		comer.monster = COMER
		comer.stage = 3
		setup.reserve = [comer] as Array[DuelFighter]
	return setup


# Quanto corrono camera, bagliori e la più lenta e la più svelta delle figure.
func _paces() -> Array:
	var all: Array = []
	for figure: DuelFigure in (_stage.get("_fighters") as Array) + [_stage.get("_tamer"), _stage.get("_boss")]:
		all.append(figure.speed)
	return [snappedf(_camera.speed, 0.001), snappedf(_stage.sparks().speed, 0.001), snappedf(all.min(), 0.001) if is_equal_approx(all.min(), all.max()) else -1.0]


func _cut() -> DuelCut:
	return _scene.get_node(^"Ui/DuelCut") as DuelCut


func _press(action: StringName) -> void:
	for down: bool in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = action
		event.pressed = down
		Input.parse_input_event(event)


# Tutti al loro posto, dritti (chi è KO no) e nessuna corsa a metà.
func _settled() -> bool:
	return _who_is_out().is_empty()


func _who_is_out() -> String:
	var out: PackedStringArray = PackedStringArray()
	for figure: DuelFigure in (_stage.get("_fighters") as Array) + [_stage.get("_tamer"), _stage.get("_boss")]:
		if figure.feet.distance_to(figure.home) > NEAR or figure.lift > NEAR or figure.knock.length() > NEAR or not figure.squash.is_equal_approx(Vector2.ONE) or absf(figure.lean) > 0.1:
			out.append(figure.name)
	return ", ".join(out)


func _count(what: String) -> int:
	return _events.filter(func(event: Array) -> bool: return event[0] == what).size()


## Quando è successo la prima volta (-1 = mai).
func _when(what: String) -> float:
	for event: Array in _events:
		if event[0] == what:
			return event[1]
	return -1.0


func _args(what: String) -> Array:
	for event: Array in _events:
		if event[0] == what:
			return event[2]
	return []


func _wait_for(what: String, count: int = 1, limit: float = 12.0) -> void:
	var from: float = _clock
	while _count(what) < count:
		if _clock - from > limit:
			_check("arriva %s" % what, false, "mai in %.0f s" % limit)
			return
		await get_tree().process_frame


func _pause(seconds: float) -> void:
	var from: float = _clock
	while _clock - from < seconds:
		await get_tree().process_frame


func _check(what: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	if not ok:
		_failures += 1
	print("[%s] %s%s" % ["ok" if ok else "NO", what, "" if ok or detail == "" else " — " + detail])
