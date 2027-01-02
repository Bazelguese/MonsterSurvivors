extends Node
## Prova delle coreografie del duello (docs/PIANO_REGIA_DUELLO.md, passo G4):
## quale usa ogni mossa, i pezzi con cui si giocano (bagliori, colpi in volo,
## figure), tutte le mosse con la scena vera entro la loro durata massima, gli
## effetti che partono da soli, i colpi del boss.
## Opzioni dopo "--": --quit-at-end (codice 1 se qualcosa non va),
## --only=<pezzo> una parte sola (data, sparks, figure, moves, ways, lone, boss, hits, traps);
## --who=0..3: chi lancia la mossa fotografata; --only=hits si divide con --part=k/n.
## --film=<cartella> niente controlli: fotografa le mosse (in volo, all'impatto,
## poco dopo e quando la camera ha finito di girare; vuole lo schermo), con --names=fire/flare,... solo quelle, con
## --part=k/n una fetta dell'elenco e --way=1..3 il modo di riprenderla.

const DUEL_SCENE: PackedScene = preload("res://scenes/boss_duel.tscn")
const SQUAD: DuelSetup = preload("res://data/duel/prova_famiglie.tres")
const FOURTH: MonsterData = preload("res://data/monsters/lemure.tres")
const Act = DuelMoveData.Act
const Gesture = TechniqueData.Gesture
const LONE_MAX: float = 0.6
## I limiti della camera sempre in movimento (sezione 4 del suo progetto), e quanto
## può passare vicino a una figura.
const RUN_MAX: float = 30.0
const TURN_MAX: float = 150.0
const CLOSEST: float = 1.6
## Per quanti fotogrammi chi corre può sfiorare il bordo dello schermo.
const GLIMPSE: int = 3
## E per quanti chi ha appena colpito, tornando indietro, può passare davanti a occhi bassi (Il Padrone a
## quattro zampe ha il muso alla sua altezza).
const BLINK: int = 1
## Gli occhi del boss dietro a chi si carica: almeno a questa parte dello schermo dall'alto.
const FACE_TOP: float = 0.02
const FRAME: float = 0.035
const NEAR: float = 0.03
## La tabella della sezione 5.
const TABLE: Dictionary = {
	Gesture.SINGLE_STRIKE: Act.ASSAULT, Gesture.POINT_STRIKE: Act.ASSAULT, Gesture.DASH: Act.ASSAULT,
	Gesture.LEAP: Act.LEAP,
	Gesture.LONG_LINE: Act.SHOT, Gesture.CONE: Act.SHOT, Gesture.CHAIN: Act.SHOT, Gesture.PULL: Act.SHOT,
	Gesture.RAIN: Act.SKY, Gesture.RING: Act.SKY, Gesture.LINGERING_AREA: Act.SKY,
	Gesture.TRAP: Act.PLACE, Gesture.LURE: Act.PLACE, Gesture.BARRIER: Act.PLACE, Gesture.SUMMON: Act.PLACE,
	Gesture.BOOST: Act.SUPPORT, Gesture.TAMER_GUARD: Act.SUPPORT,
}
## Le mosse che ne usano un'altra, e le firme (che non hanno un gesto).
const OWN: Dictionary = {
	"earth/boulder_toss": Act.SKY, "lightning/skybolt": Act.SKY, "air/needlestorm": Act.SHOT, "body/evil_eye": Act.SHOT,
	"fire/powder_keg": Act.PLACE, "body/tail_sweep": Act.ASSAULT, "body/rend": Act.ASSAULT,
	"signatures/bear_trap": Act.PLACE, "signatures/blow_a_fuse": Act.ASSAULT, "signatures/clamp_down": Act.ASSAULT,
	"signatures/fleche": Act.ASSAULT, "signatures/heartpiercer": Act.ASSAULT, "signatures/ravage": Act.ASSAULT,
	"signatures/riposte": Act.ASSAULT, "signatures/undermine": Act.LEAP, "signatures/fault_line": Act.SHOT,
	"signatures/doomlight": Act.SHOT, "signatures/harbinger": Act.SHOT,
	"signatures/frond_fan": Act.SHOT, "signatures/third_eye": Act.SHOT, "signatures/transfix": Act.SHOT,
	"signatures/unfurl": Act.SHOT, "signatures/maelstrom": Act.SKY, "signatures/stormcatcher": Act.SKY,
	"signatures/wing_frenzy": Act.SUPPORT, "body/feast": Act.ASSAULT,
	# Le comuni non hanno un gesto; Assalto dal file (non in mano a un mostro) tira.
	"common/assalto": Act.SHOT, "common/stuzzica": Act.SHOT, "common/spallata": Act.ASSAULT, "common/buca": Act.PLACE,
	"common/incoraggia": Act.SUPPORT, "common/lecca_ferite": Act.SUPPORT, "common/riparo": Act.SUPPORT,
	# Le mosse a due scheletri che non seguono il loro gesto.
	"metal/whetstone": Act.ASSAULT, "nature/taproot": Act.SHOT, "corruption/bloodletting": Act.ASSAULT,
	"fire/backdraft": Act.SHOT, "earth/mud_pack": Act.SUPPORT, "air/crosswind": Act.SUPPORT, "lightning/jump_start": Act.SUPPORT,
	"metal/shrapnel": Act.SHOT, "corruption/scapegoat": Act.SUPPORT,
}

static var CONFIG: DuelStageConfig = (load("res://data/config/duel_stage.tres") as DuelStageConfig).played()
## Le durate massime (secondi): con la camera sempre in movimento sono quelle di
## docs/superpowers/specs/2026-12-28-camera-duello-design.md, sezione 5; con
## --old-camera quelle del piano di prima, sezione 6.
static var FLOWS: bool = CONFIG.flow != null
static var BASE_MAX: float = 1.4 if FLOWS else 0.9
static var MOVE_MAX: float = 1.7 if FLOWS else 1.3
static var GOOD_MAX: float = 2.45 if FLOWS else 1.8

var _scene: Node3D
var _duel: DuelSystem
## Chi lancia la mossa in prova.
var _holder: int = 0
var _stage: DuelStage
var _camera: DuelCamera
## [nome del segnale, quando, argomenti], in ordine.
var _events: Array[Array] = []
var _clock: float = 0.0
var _only: String = ""
var _checks: int = 0
var _failures: int = 0


func _ready() -> void:
	# Qui si prova la difesa di prima (parate e schivate); gli interventi li prova test_duel_interventions.
	(load("res://data/config/duel.tres") as DuelConfig).interventions = false
	(load("res://data/config/duel.tres") as DuelConfig).orders = false
	# Niente entrata del boss: la guarda test_duel_moments.
	DuelStage.DEFAULT_CONFIG.set(&"entrance", false)
	var film: String = ""
	for option: String in OS.get_cmdline_user_args():
		if option.begins_with("--film="):
			film = option.trim_prefix("--film=")
		if option.begins_with("--only="):
			_only = option.trim_prefix("--only=")
	if not film.is_empty():
		for option: String in OS.get_cmdline_user_args():
			if option.begins_with("--who="):
				_holder = option.trim_prefix("--who=").to_int()
		if OS.get_cmdline_user_args().has("--reactions"):
			await _film_reactions(film)
		else:
			await _film(film)
		get_tree().quit()
		return
	if _part("data"):
		_check_data()
	if _part("sparks"):
		_check_sparks()
	if _part("figure"):
		_check_figure()
	if _part("moves"):
		await _check_moves()
		await _check_weight()
		await _check_base()
		await _check_light()
		await _check_repeat()
	if _part("ways") and FLOWS:
		await _check_ways()
	if _part("lone"):
		await _check_lone()
		await _check_burst()
	if _part("hits"):
		await _check_hits()
	if _part("reactions"):
		await _check_reactions()
	if _part("traps"):
		await _check_traps()
	if _part("boss"):
		await _check_boss_hits()
		await _check_popups()
	print("Le coreografie del duello: %s (%d controlli)." % ["tutto come previsto" if _failures == 0 else "%d ERRORI" % _failures, _checks])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failures == 0 else 1)


func _part(what: String) -> bool:
	return _only.is_empty() or _only == what


func _process(delta: float) -> void:
	_clock += delta


## Tutte le mosse con una versione da duello: nome ("fire/flare") → mossa.
static func all_moves() -> Dictionary:
	var found: Dictionary = {}
	for folder: String in DirAccess.get_directories_at("res://data/moves"):
		for file: String in DirAccess.get_files_at("res://data/moves/%s" % folder):
			var move: TechniqueData = load("res://data/moves/%s/%s" % [folder, file.trim_suffix(".remap")]) as TechniqueData
			if move != null and move.duel != null:
				found["%s/%s" % [folder, file.get_basename()]] = move
	return found


# --- Quale coreografia usa ogni mossa ---

func _check_data() -> void:
	var moves: Dictionary = all_moves()
	_check("le mosse con una versione da duello sono 213", moves.size() == 213, "%d" % moves.size())
	for title: String in moves:
		var move: TechniqueData = moves[title]
		# Una mossa che dice da sé la sua coreografia vince sul gesto; una firma senza gesto deve dirla.
		var told: Act = move.duel.act
		var expected: Act = OWN[title] if OWN.has(title) else told if told != Act.BY_GESTURE else TABLE.get(move.gesture, Act.BY_GESTURE)
		_check("%s: una coreografia c'è" % title, expected != Act.BY_GESTURE)
		_check("%s: la sua coreografia" % title, CONFIG.act_of(move) == expected, "%s invece di %s" % [Act.find_key(CONFIG.act_of(move)), Act.find_key(expected)])
		if move.gesture == Gesture.NONE:
			_check("%s: senza gesto, la dicono i dati" % title, move.duel.act != Act.BY_GESTURE)
	_check("attacco base: assalto", CONFIG.act_of(null) == Act.ASSAULT)
	# In partita le mosse sono copie del file.
	var copy: TechniqueData = (moves["earth/boulder_toss"] as TechniqueData).duplicate() as TechniqueData
	copy.duel = null
	copy.origin = moves["earth/boulder_toss"]
	_check("la copia di una mossa usa la coreografia del suo file", CONFIG.act_of(copy) == Act.SKY)
	var base: DuelAct = CONFIG.numbers_of(Act.ASSAULT, true)
	_check("attacco base: sta in %.1f s" % BASE_MAX, base.seconds() > 0.0 and base.seconds() <= BASE_MAX, "%.2f" % base.seconds())
	for act: Act in [Act.ASSAULT, Act.LEAP, Act.SHOT, Act.SKY, Act.PLACE, Act.SUPPORT]:
		var numbers: DuelAct = CONFIG.numbers_of(act)
		_check("%s: normale in %.1f s" % [Act.find_key(act), MOVE_MAX], numbers.seconds() > 0.0 and numbers.seconds() <= MOVE_MAX, "%.2f" % numbers.seconds())
		_check("%s: buona in %.1f s" % [Act.find_key(act), GOOD_MAX], numbers.seconds() + CONFIG.good_seconds <= GOOD_MAX and CONFIG.good_seconds > 0.0, "%.2f" % (numbers.seconds() + CONFIG.good_seconds))
		_check("%s: ha la sua inquadratura" % Act.find_key(act), numbers.shot != null)


# --- Bagliori e colpi in volo ---

func _check_sparks() -> void:
	var sparks: DuelSparks = DuelSparks.new()
	add_child(sparks)
	sparks.set_process(false)
	sparks.setup(CONFIG)
	var nodes: int = sparks.get_child_count()
	_check("i quadrati ci sono già tutti all'avvio", nodes == CONFIG.spark_pool and nodes > 0, "%d" % nodes)
	var from: Vector3 = Vector3(0.0, 1.0, 0.0)
	var to: Vector3 = Vector3(6.0, 2.0, -2.0)
	var id: int = sparks.fly(from, to, Color.RED, 0.8, 0.5)
	_check("un colpo parte da dove deve", sparks.where(id).distance_to(from) < NEAR and sparks.alive() == 1)
	sparks.advance(0.49)
	_check("e quando il tempo è finito è arrivato", sparks.where(id).distance_to(to) < 0.4, "%.2f" % sparks.where(id).distance_to(to))
	sparks.advance(0.02)
	_check("poi sparisce", sparks.alive() == 0)
	id = sparks.fly(from, to, Color.RED, 0.8, 1.0, 3.0)
	sparks.advance(0.5)
	_check("un colpo ad arco passa in alto", sparks.where(id).y > 1.5 + 2.5, "%.1f" % sparks.where(id).y)
	sparks.stop(id)
	_check("fermato: sparisce subito", sparks.alive() == 0)
	id = sparks.fly(from, to, Color.RED, 0.8, 1.0, 0.0, true)
	sparks.advance(0.4)
	_check("chi aspetta parte piano", sparks.where(id).distance_to(from) < from.distance_to(to) * 0.3)
	sparks.clear()
	sparks.speed = 3.0
	sparks.fly(from, to, Color.RED, 0.8, 0.6)
	sparks.advance(0.21)
	_check("con Invio tenuto arriva in un terzo del tempo", sparks.alive() == 0)
	sparks.speed = 1.0
	sparks.flash(DuelSparks.Kind.STAR, to, Color.WHITE, 2.0, 0.2, 0.3)
	sparks.advance(0.1)
	_check("un bagliore rimandato non si vede ancora", sparks.lit() == 0 and sparks.alive() == 1)
	sparks.advance(0.25)
	_check("poi si accende", sparks.lit() == 1)
	sparks.advance(0.3)
	_check("e si spegne", sparks.alive() == 0)
	for k: int in CONFIG.spark_pool + 5:
		sparks.flash(DuelSparks.Kind.HALO, to, Color.WHITE, 1.0, 1.0)
	_check("troppi bagliori: i più vecchi lasciano il posto, niente nodi nuovi", sparks.alive() == CONFIG.spark_pool and sparks.get_child_count() == nodes)
	id = sparks.fly(from, to, Color.RED, 0.8, 0.5)
	_check("e un colpo trova sempre posto", sparks.where(id).distance_to(from) < NEAR)
	sparks.clear()
	_check("ripulito", sparks.alive() == 0)
	sparks.queue_free()


# --- Le figure sono vive ---

func _check_figure() -> void:
	var figure: DuelFigure = DuelFigure.new()
	add_child(figure)
	figure.set_process(false)
	var home: Vector3 = Vector3(-1.0, 0.0, 0.5)
	figure.setup(preload("res://art/duel/mound.png"), 2.0, home, false, CONFIG)
	figure.face(5.0, -35.0)
	var heights: Array[float] = []
	var off: float = 0.0
	for k: int in 60:
		_move(figure, CONFIG.breath_seconds / 60.0)
		heights.append(figure.basis.get_scale().y)
		off = maxf(off, _foot(figure).distance_to(home))
	_check("respira", heights.max() - heights.min() > CONFIG.breath_amount * 1.5 and CONFIG.breath_amount > 0.0, "%.3f" % (heights.max() - heights.min()))
	_check("respirando i piedi restano a terra", off < 0.001, "%.4f" % off)
	# Il salto addosso al boss.
	var reach: Vector3 = Vector3(5.0, 0.0, -2.0)
	figure.leap(reach, 0.2, 0.36, 3.0, 0.3)
	var top: float = 0.0
	for k: int in 28:
		_move(figure, 0.02)
		top = maxf(top, figure.lift)
	_check("salto: vola alto", top > 3.0 * 0.9, "%.2f" % top)
	_check("salto: cade dove deve", figure.feet.distance_to(reach) < 0.05 and figure.lift < 0.1, "%s alto %.2f" % [figure.feet, figure.lift])
	_settle(figure)
	_check("salto: torna a posto", _rests(figure, home), _pose_text(figure))
	# Il contraccolpo si somma a quello che sta facendo.
	figure.recoil(Vector3(-0.4, 0.0, 0.1))
	_move(figure, 0.05)
	_check("contraccolpo: va indietro", figure.knock.length() > 0.2 and _foot(figure).distance_to(home) > 0.2)
	_settle(figure)
	_check("contraccolpo: torna a posto", _rests(figure, home), _pose_text(figure))
	for motion: String in ["cast", "look_up", "gather"]:
		if motion == "cast":
			figure.cast(Vector3(1.0, 0.0, 0.0), 0.25, 0.3)
		elif motion == "gather":
			figure.gather(0.25, 0.3)
		else:
			figure.look_up(0.25, 0.3)
		_move(figure, 0.15)
		_check("%s: si muove" % motion, absf(figure.lean) > 2.0 or figure.squash != Vector2.ONE)
		_settle(figure)
		_check("%s: torna a posto" % motion, _rests(figure, home), _pose_text(figure))
	figure.strike(reach, 0.2, 0.14, 0.3)
	_move(figure, 0.2)
	_move(figure, 0.1)
	_check("corsa: si allunga", figure.squash.x > 1.08, str(figure.squash))
	_settle(figure)
	_check("corsa: torna a posto", _rests(figure, home), _pose_text(figure))
	figure.fall()
	_settle(figure)
	var lying: Transform3D = figure.transform
	_move(figure, 0.7)
	_check("chi è KO non respira", figure.transform.is_equal_approx(lying))
	figure.queue_free()


# Fa passare il tempo per una figura e i suoi movimenti.
func _move(figure: DuelFigure, seconds: float) -> void:
	for tween: Tween in figure.get("_tweens") as Array[Tween]:
		if tween.is_valid():
			tween.custom_step(seconds)
	figure.advance(seconds)


func _settle(figure: DuelFigure) -> void:
	for k: int in 80:
		_move(figure, 0.02)


func _foot(figure: DuelFigure) -> Vector3:
	return figure.global_transform * Vector3(0.0, -figure.side * 0.5, 0.0)


func _rests(figure: DuelFigure, home: Vector3) -> bool:
	return figure.feet.distance_to(home) < 0.01 and figure.lift < 0.01 and absf(figure.lean) < 0.1 and figure.squash.is_equal_approx(Vector2.ONE) and figure.knock.length() < 0.001


func _pose_text(figure: DuelFigure) -> String:
	return "piedi %s alto %.2f piega %.1f forma %s spinta %s" % [figure.feet, figure.lift, figure.lean, figure.squash, figure.knock]


# --- Tutte le mosse, con la scena vera ---

# Ogni mossa, con 2, 3 e 4 mostri a rotazione e ogni volta da un altro: arriva
# in fondo entro la sua durata massima, il numero nasce all'impatto, chi deve
# correre corre e gli altri restano al loro posto, poi tutti sono al loro posto.
func _check_moves() -> void:
	var moves: Dictionary = all_moves()
	var titles: Array = moves.keys()
	for k: int in titles.size():
		var title: String = titles[k]
		var move: TechniqueData = moves[title]
		var act: Act = CONFIG.act_of(move)
		var numbers: DuelAct = CONFIG.numbers_of(act)
		var count: int = [2, 3, 4][k % 3]
		_holder = (k / 3) % count
		await _open(count, move)
		var from: float = _clock
		_play(1)
		if _count("action_confirmed") == 0:
			_check("%s: si può lanciare" % title, false)
			continue
		var balls: bool = false
		while _count("action_resolved") + _count("support_resolved") == 0 and _clock - from < 4.0:
			await get_tree().process_frame
			balls = balls or _stage.sparks().flying()
		var impact: float = _clock - from
		var actor: DuelFigure = _stage.figure_of(_holder)
		var gap: float = actor.feet.distance_to((_stage.get("_boss") as DuelFigure).home)
		if act == Act.ASSAULT or act == Act.LEAP:
			_check("%s: all'impatto è dal boss" % title, gap < 4.5 and actor.lift < 0.8, "%.1f, alto %.1f" % [gap, actor.lift])
		else:
			_check("%s: all'impatto è al suo posto" % title, actor.feet.distance_to(actor.home) < 1.2, "%.1f" % actor.feet.distance_to(actor.home))
		# Davide, 2026-12-23: colpisce il disegno della mossa, non una sfera in più.
		_check("%s: niente sfera che vola" % title, not balls)
		_check_drawing(title, move, act)
		_check("%s: il numero nasce all'impatto" % title, absf(impact - numbers.impact()) <= FRAME, "%.2f, atteso %.2f" % [impact, numbers.impact()])
		while _count("choices_offered") == 0 and _count("duel_ended") == 0 and _clock - from < 6.0:
			await get_tree().process_frame
		var took: float = _clock - from
		var good: bool = _is_good()
		_check("%s: sta in %.1f s" % [title, GOOD_MAX if good else MOVE_MAX], took <= (GOOD_MAX if good else MOVE_MAX) + FRAME and took >= numbers.seconds() - FRAME, "%.2f" % took)
		_check("%s: la scena non è mai rimasta bloccata" % title, _count("duel_ended") == 0 and _stage.get("_busy_left") as float <= 0.0)
		if k % 9 == 0:
			await _pause(0.6)
			_check("%s: poi tutti al loro posto" % title, _all_home())
	_holder = 0


# La camera sempre in movimento, con ogni mossa come si gioca davvero (da vicino, poi
# la conferma): da ogni posto, con 1, 2, 3 e 4 mostri, nei tre modi di riprenderla.
# --part=k/n una fetta dell'elenco; --case=<cartella/file> una mossa sola; --tell scrive i numeri di ognuna.
func _check_ways() -> void:
	var moves: Dictionary = all_moves()
	var titles: Array = moves.keys()
	var seats: Array[Vector2i] = []
	for count: int in [1, 2, 3, 4]:
		for who: int in count:
			seats.append(Vector2i(count, who))
	var cases: Array[Array] = []
	for k: int in titles.size():
		cases.append([titles[k], moves[titles[k]], seats[k % seats.size()], k])
	# Una mossa per coreografia, da ogni posto e in ogni modo; e l'attacco base.
	for title: String in ["", "metal/whetstone", "earth/boulder_toss", "water/water_jet", "water/hot_spring", "fire/powder_keg", "signatures/undermine"]:
		for seat: Vector2i in seats:
			for way: int in CONFIG.flow.ways.size():
				cases.append([title, moves.get(title), seat, way])
	var part: PackedStringArray = PackedStringArray(["1", "1"])
	var tells: bool = OS.get_cmdline_user_args().has("--tell")
	for option: String in OS.get_cmdline_user_args():
		if option.begins_with("--part="):
			part = option.trim_prefix("--part=").split("/")
		if option.begins_with("--case="):
			cases = cases.filter(func(one: Array) -> bool: return one[0] == option.trim_prefix("--case="))
	for n: int in cases.size():
		if n % part[1].to_int() != part[0].to_int() - 1:
			continue
		var case: Array = cases[n]
		var seat: Vector2i = case[2]
		_holder = seat.y
		await _open(seat.x, case[1])
		# Da vicino, come quando si è scelta la mossa: ci si mette subito.
		_stage.on_overview_changed(false)
		_camera.go(_camera.aim(), 0.0, 1.0)
		await _pause(0.1)
		_events.clear()
		var acts: DuelActs = _stage.get("_acts")
		acts.set("_way", (case[3] as int) - 1)
		var hud: DuelHud = _scene.get_node(^"Ui/DuelHud") as DuelHud
		var watch: DuelCameraWatch = DuelCameraWatch.new(_stage, (hud.part_rects()["boss"] as Rect2).end.y)
		_play(0 if case[1] == null else 1)
		# Una mossa di sostegno guarda anche lei da lì.
		var face: float = _stage.eyes_seen(acts.call("_first_view", _holder), _stage.boss_place(), 0.0).position.y
		var landed: float = INF
		var from: float = _clock
		# Da soli dopo la mossa tocca al boss, e lì la camera deve stare ferma: ci si ferma prima.
		while _count("choices_offered") + _count("turn_changed") == 0 and _clock - from < 6.0:
			await get_tree().process_frame
			if landed == INF and _count("action_resolved") + _count("support_resolved") > 0:
				landed = _clock
			var helps: bool = CONFIG.act_of(case[1]) == Act.SUPPORT
			watch.step(get_process_delta_time(), _holder if landed == INF else -2, landed < _clock - 0.1 and not helps)
		var called: String = "%s in %d, il %d, modo %d" % [case[0] if case[0] != "" else "attacco base", seat.x, seat.y + 1, (case[3] as int) % 3 + 1]
		if tells:
			print("%s: %s %s" % [called, watch.text(), watch.where])
		_check("%s: mentre si carica, dietro il boss ha il volto nello schermo" % called, face > FACE_TOP, "%.2f" % face)
		_check("%s: la camera non corre" % called, watch.fastest <= RUN_MAX, "%.0f %s" % [watch.fastest, watch.where.get(&"fastest")])
		_check("%s: e non gira di scatto" % called, watch.fastest_turn <= TURN_MAX, "%.0f %s" % [watch.fastest_turn, watch.where.get(&"fastest_turn")])
		_check("%s: non è mai ferma" % called, watch.still == 0, "%d su %d" % [watch.still, watch.frames])
		_check("%s: nessuno stacco" % called, watch.cuts == 0, "%d" % watch.cuts)
		_check("%s: non passa addosso a nessuno" % called, watch.nearest > CLOSEST, "%.1f da %d" % [watch.nearest, watch.nearest_who])
		_check("%s: dopo il colpo si vedono gli occhi del boss" % called, watch.eyes_out == 0 and watch.eyes_covered <= BLINK, "fuori %d, coperti %d %s" % [watch.eyes_out, watch.eyes_covered, watch.where.get(&"eyes_out")])
		_check("%s: chi agisce resta nello schermo fino al colpo" % called, watch.actor_out <= GLIMPSE, "%d fotogrammi %s" % [watch.actor_out, watch.where.get(&"actor_out")])
	_holder = 0


# Da dove parte il disegno: un colpo dato da vicino sta fra il mostro e il boss,
# non dal posto da cui il mostro è partito; una carica parte da lì ma insieme a
# lui; chi resta in punta deve avere qualcosa che arriva fino al boss.
func _check_drawing(title: String, move: TechniqueData, act: Act) -> void:
	var boss: Vector3 = (_stage.get("_boss") as DuelFigure).home
	var boss_at: Vector2 = Vector2(boss.x, boss.z)
	var close: bool = act == Act.ASSAULT or act == Act.LEAP
	var arrives: bool = false
	for event: Array in _events:
		var name_of: String = event[0]
		if name_of != "technique_shown" and name_of != "area_shown":
			continue
		var values: Array = event[2]
		var shape: TechniqueData.Shape = (values[1] as TechniqueData).shape if name_of == "technique_shown" else values[0]
		var a: Vector2 = values[3] if name_of == "technique_shown" else values[1]
		var b: Vector2 = values[4] if name_of == "technique_shown" else values[2]
		arrives = arrives or b.distance_to(boss_at) < 3.2
		# Il colpo disegnato per il duello sta addosso al boss: lo guarda _check_hits.
		if not close or (move.duel.hit_sheet != null and name_of == "area_shown") or (shape != TechniqueData.Shape.LINE and shape != TechniqueData.Shape.CONE):
			continue
		if DuelStageConfig.is_dash(move):
			var resolved: float = _events.filter(func(other: Array) -> bool: return other[0] == "action_resolved" or other[0] == "support_resolved")[0][1]
			_check("%s: la scia parte col mostro" % title, resolved - (event[1] as float) > CONFIG.numbers_of(act).travel * 0.5, "%.2f prima" % (resolved - (event[1] as float)))
		else:
			_check("%s: il disegno sta fra il mostro e il boss" % title, a.distance_to(boss_at) < 4.5, "%.1f" % a.distance_to(boss_at))
	if (move.grab_count > 0 and move.duel.hit_sheet == null) or (move.effect == TechniqueData.Effect.NEEDLE_STORM and move.duel.hit_sheet == null):
		_check("%s: qualcosa va dal mostro al boss" % title, _events.any(func(event: Array) -> bool:
			return event[0] == "area_shown" and event[2][0] != TechniqueData.Shape.CIRCLE and (event[2][1] as Vector2).distance_to(boss_at) > 6.0))
	var lead: float = CONFIG.lead_of(move)
	# Chi scoppia un giro dopo, al lancio mostra solo quello che posa (_check_burst).
	if lead > 0.0 and not move.duel.delayed:
		var hit: VfxSheet = move.duel.hit_sheet
		var shown: Array[Array] = _events.filter(func(event: Array) -> bool: return event[0] == "technique_shown" if hit == null else event[0] == "area_shown" and event[2][6] == hit)
		_check("%s: il disegno batte all'impatto, e parte una volta sola" % title, shown.size() == 1 and absf(_clock - (shown[0][1] as float) - lead) <= FRAME, "%d volte" % shown.size())
	if act == Act.SHOT:
		_check("%s: il suo disegno arriva al boss" % title, arrives)


# Il peso: la mossa buona stringe la camera e si ferma un attimo sull'impatto.
func _check_weight() -> void:
	var moves: Dictionary = all_moves()
	# Il boss di prova teme l'Acqua e non teme il Fuoco.
	for case: Array in [["water/water_jet", true], ["fire/flame_lance", false]]:
		await _open(3, moves[case[0]])
		_play(1)
		await _wait_for("action_resolved")
		await get_tree().process_frame
		var good: bool = case[1]
		_check("%s: è %s" % [case[0], "buona" if good else "normale"], _is_good() == good)
		_check("%s: la camera %s" % [case[0], "stringe sul boss" if good else "resta dov'era"], (_camera.aim().origin() == CONFIG.impact_shot) == good)
		_check("%s: le figure %s" % [case[0], "si fermano sull'impatto" if good else "non si fermano"], (_stage.figure_of(0).speed < 0.5) == good, "%.2f" % _stage.figure_of(0).speed)
		# Dopo il fermo, sul colpo buono, c'è il rallentatore.
		await _pause(CONFIG.hit_stop_seconds + 0.05 + (CONFIG.flow.slow_seconds if FLOWS and good else 0.0))
		_check("%s: poi si muovono di nuovo" % case[0], _stage.figure_of(0).speed == 1.0)
	# Il fermo con Invio tenuto, e R proprio in quel momento.
	await _open(3, moves["water/water_jet"])
	var paces: Array[float] = []
	_stage.effects_pace_changed.connect(func(pace: float) -> void: paces.append(pace))
	_play(1)
	await _wait_for("action_resolved")
	await get_tree().process_frame
	_stage.on_pace_changed(3.0)
	_check("Invio tenuto nel fermo: resta fermo", _stage.figure_of(0).speed < 0.5 and paces[-1] < 0.5)
	await _pause(CONFIG.hit_stop_seconds + 0.05)
	_check("poi corre a tre volte tanto, anche gli effetti", _stage.figure_of(0).speed == 3.0 and paces[-1] == 3.0, str(paces))
	_stage.on_pace_changed(1.0)
	await _open(3, moves["water/water_jet"])
	_play(1)
	await _wait_for("action_resolved")
	await get_tree().process_frame
	# Un boss con una regola la annuncia subito con un bagliore suo: qui si cerca quello di prima.
	_duel.boss.rule = null
	_duel.start(_squad(3, null))
	await get_tree().process_frame
	_check("R nel fermo: si riparte alla velocità giusta", _stage.figure_of(0).speed == 1.0 and (_stage.get("_boss") as DuelFigure).speed == 1.0)
	_check("R: niente bagliori della scena di prima", (_stage.get("_sparks") as DuelSparks).alive() == 0)


# L'attacco base su una debolezza: si ferma sull'impatto, ma resta corto.
func _check_base() -> void:
	await _open(3, null)
	for i: int in 3:
		_events.clear()
		var from: float = _clock
		_duel.on_action_chosen(0)
		await _wait_for("action_resolved")
		if i == 2:
			break
		await _wait_for("choices_offered")
		_check("attacco base %d: sta in %.1f s" % [i, BASE_MAX], _clock - from <= BASE_MAX + FRAME, "%.2f" % (_clock - from))
	# Una mossa di sostegno che "incassa" non scuote il boss.
	await _open(3, all_moves()["water/ebb_tide"])
	_play(1)
	await _wait_for("support_resolved")
	await _pause(0.06)
	_check("sostegno che incassa: la camera resta sulla squadra", _camera.aim().origin() == CONFIG.squad_shot and _stage.figure_of(0).speed == 1.0)


# Il sostegno: la luce va su chi lo riceve.
func _check_light() -> void:
	var moves: Dictionary = all_moves()
	var everyone: Array[int] = [-1, 0, 1, 2]
	for case: Array in [["water/bubble_guard", 0, [-1]], ["water/bubble_guard", 2, [1]], ["corruption/bloodlust", -1, everyone], ["water/hot_spring", -1, everyone], ["signatures/wing_frenzy", -1, [0]]]:
		await _open(3, moves[case[0]])
		_play(1, case[1])
		await _wait_for("support_resolved")
		var lit: Array = Array((_stage.get("_acts") as DuelActs).receivers())
		lit.sort()
		_check("%s: la luce va su %s" % [case[0], case[2]], lit == case[2], str(lit))
	# Uno scudo o una cura su un mostro si disegna su di lui, non sul domatore.
	for title: String in ["water/bubble_guard", "metal/ironclad", "common/lecca_ferite"]:
		for who: int in [0, 2]:
			await _open(3, moves[title])
			var drawn: Array[Vector2] = []
			var volumes: Node = _scene.get_node(^"AttackEffects")
			volumes.connect("volume_requested", func(...args: Array) -> void: drawn.append(args[1]))
			var life: PackedFloat32Array = (_duel.get("_life") as PackedFloat32Array).duplicate()
			life[1] = 5.0
			_duel.set("_life", life)
			_play(1, who)
			await _wait_for("support_resolved")
			await get_tree().process_frame
			var figure: DuelFigure = _stage.figure_of(who - 1)
			var there: Vector2 = Vector2(figure.home.x, figure.home.z)
			_check("%s su %d: il disegno sta su chi lo riceve" % [title, who], not drawn.is_empty() and drawn[0].distance_to(there) < 0.5 and drawn[-1].distance_to(there) < 0.5, "%s, doveva %s" % [drawn, there])


# Mossa doppia e attacco base gratis: la seconda parte mentre torna dalla prima.
func _check_repeat() -> void:
	await _open(3, all_moves()["fire/flare"])
	(_duel.get("_moves") as DuelMoves).repeat_ready = true
	(_duel.get("_moves") as DuelMoves).second_wind_until = 99
	_play(1)
	await _wait_for("choices_offered")
	_check("mossa doppia più attacco gratis: tre azioni", _count("action_confirmed") == 3 and _count("action_resolved") == 3, "%d" % _count("action_confirmed"))
	await _pause(0.7)
	_check("e alla fine tutti al loro posto", _all_home())


# Le foto delle mosse: tre momenti ognuna, in un file solo messi di fianco.
func _film(folder: String) -> void:
	var titles: Array = all_moves().keys()
	for option: String in OS.get_cmdline_user_args():
		if option.begins_with("--names="):
			titles = Array(option.trim_prefix("--names=").split(","))
		elif option.begins_with("--part="):
			var part: PackedStringArray = option.trim_prefix("--part=").split("/")
			var all: Array = titles
			titles = range(part[0].to_int(), all.size(), part[1].to_int()).map(func(k: int) -> String: return all[k])
	RenderingServer.render_loop_enabled = false
	for title: String in titles:
		var move: TechniqueData = all_moves().get(title)
		await _open(maxi(_holder + 1, 3), move)
		_stage.on_overview_changed(false)
		_camera.go(_camera.aim(), 0.0, 1.0)
		for option: String in OS.get_cmdline_user_args():
			if option.begins_with("--way="):
				(_stage.get("_acts") as DuelActs).set("_way", option.trim_prefix("--way=").to_int() - 2)
		for k: int in 3:
			await get_tree().process_frame
		var numbers: DuelAct = CONFIG.numbers_of(CONFIG.act_of(move), move == null)
		var from: float = _clock
		_play(1 if move != null else 0)
		var strip: Image = null
		for moment: float in [numbers.charge + numbers.travel * 0.6, numbers.impact() + 0.07, numbers.impact() + 0.32, numbers.impact() + 0.95]:
			# Si disegnano solo gli ultimi fotogrammi prima della foto: così fa in fretta. Vuole
			# --fixed-fps 60, e va tolto se il gioco avrà particelle fatte dalla scheda video.
			while _clock - from < moment:
				RenderingServer.render_loop_enabled = _clock - from > moment - 0.09
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var photo: Image = get_viewport().get_texture().get_image()
			RenderingServer.render_loop_enabled = false
			photo.resize(800, 450, Image.INTERPOLATE_BILINEAR)
			if strip == null:
				strip = Image.create_empty(3200, 450, false, photo.get_format())
			strip.blit_rect(photo, Rect2i(0, 0, 800, 450), Vector2i(800 * roundi(strip.get_meta(&"count", 0)), 0))
			strip.set_meta(&"count", (strip.get_meta(&"count", 0) as int) + 1)
		strip.save_png("%s/%s.png" % [folder, title.replace("/", "-")])


# --- Le reazioni: ognuna col suo disegno, un attimo dopo il colpo ---

func _reactions() -> Array:
	var all: Array = (load("res://data/config/duel_reactions.tres") as DuelReactionSet).list
	for option: String in OS.get_cmdline_user_args():
		if option.begins_with("--part="):
			var part: PackedStringArray = option.trim_prefix("--part=").split("/")
			return range(part[0].to_int(), all.size(), part[1].to_int()).map(func(k: int) -> DuelReactionData: return all[k])
	return all


# Il boss ha il segno e tutto quello che serve perché la reazione abbia senso.
func _open_reaction(data: DuelReactionData, count: int) -> void:
	# Per il Filone serve chi ha delle tacche.
	_holder = 1 if data.kind == DuelReactionData.Kind.VEIN else 0
	var move: TechniqueData = (all_moves()["fire/flare"] as TechniqueData).duplicate() as TechniqueData
	move.type = data.reaction.element_b
	await _open(count, move)
	if data.kind == DuelReactionData.Kind.MAGNET:
		_duel.on_fighter_selected(1)
		_duel.on_action_chosen(0)
		await _wait_for("choices_offered", 2)
		while _duel._actor != _holder:
			_duel.on_fighter_selected(1)
	_duel._lines.spend(_holder)
	for state: TypeData.ElementState in [TypeData.ElementState.BURN, TypeData.ElementState.WEAKENED]:
		_duel._states.apply(state)
	if data.kind == DuelReactionData.Kind.REWIND:
		_duel._states.consume(TypeData.ElementState.BURN)
	for k: int in 2:
		var item: DuelMoves.Placed = DuelMoves.Placed.new()
		item.kind = DuelMoveEffect.Kind.LINGER
		item.effect = DuelMoveEffect.new()
		item.move = all_moves()["fire/burnt_offering"] if all_moves().has("fire/burnt_offering") else move
		item.element = move.type
		item.turns = 1
		_duel._moves.placed.append(item)
	_duel._set_mark(data.reaction.element_a, 0)
	_duel._offer()
	await get_tree().process_frame
	_events.clear()


func _check_reactions() -> void:
	for data: DuelReactionData in _reactions():
		var title: String = data.reaction.display_name
		var count: int = [2, 3, 4][data.kind % 3]
		await _open_reaction(data, count)
		var from: float = _clock
		_play(1)
		while _count("choices_offered") == 0 and _count("duel_ended") == 0 and _clock - from < 8.0:
			await get_tree().process_frame
		var hit: Array = _events.filter(func(event: Array) -> bool: return event[0] == "reaction_triggered")
		var drawn: Array = _events.filter(func(event: Array) -> bool: return event[0] == "area_shown" and event[2].has(data.sheet))
		_check("%s: scatta" % title, hit.size() == 1, "%d" % hit.size())
		if hit.is_empty():
			continue
		_check("%s: il suo disegno, una volta" % title, drawn.size() == 1, "%d" % drawn.size())
		if not drawn.is_empty():
			_check("%s: un attimo dopo il colpo" % title, drawn[0][1] - hit[0][1] > 0.2 and drawn[0][1] - hit[0][1] < 0.6, "%.2f" % (drawn[0][1] - hit[0][1]))
			_check("%s: del suo colore" % title, drawn[0][2].has(data.element.color))
		# Calamita fa colpire anche un altro: due mosse di fila.
		var most: float = GOOD_MAX + CONFIG.reaction_after + CONFIG.reaction_seconds + (MOVE_MAX if data.kind == DuelReactionData.Kind.MAGNET else 0.0)
		_check("%s: sta in %.1f s" % [title, most], _clock - from <= most + FRAME, "%.2f" % (_clock - from))
		await _pause(0.6)
		_check("%s: poi tutti al loro posto" % title, _all_home())
		_check("%s: la scena non è rimasta bloccata" % title, _stage.get("_busy_left") as float <= 0.0)


# Tre momenti: il colpo, il disegno della reazione, e com'è finita.
func _film_reactions(folder: String) -> void:
	for data: DuelReactionData in _reactions():
		await _open_reaction(data, maxi(_holder + 1, 3))
		var numbers: DuelAct = CONFIG.numbers_of(CONFIG.act_of(all_moves()["fire/flare"]))
		var from: float = _clock
		_play(1)
		var strip: Image = Image.create_empty(2400, 450, false, Image.FORMAT_RGB8)
		var moments: Array[float] = [numbers.impact() + 0.1, numbers.impact() + CONFIG.reaction_after + 0.25, numbers.impact() + CONFIG.reaction_after + 0.6]
		for k: int in 3:
			while _clock - from < moments[k]:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var photo: Image = get_viewport().get_texture().get_image()
			photo.resize(800, 450, Image.INTERPOLATE_BILINEAR)
			photo.convert(Image.FORMAT_RGB8)
			strip.blit_rect(photo, Rect2i(0, 0, 800, 450), Vector2i(800 * k, 0))
		strip.save_png("%s/%02d_%s.png" % [folder, data.kind, data.reaction.display_name.replace(" ", "_")])


# --- Gli effetti che partono da soli ---

func _check_lone() -> void:
	var moves: Dictionary = all_moves()
	await _open(3, moves["water/water_jet"])
	_add_lone_effects(moves)
	var front: int = -9
	var from: int = 0
	_play(0)
	# I tre mostri usano l'attacco base, poi tocca al boss.
	for k: int in 2:
		await _wait_for("choices_offered", k + 1)
		_duel.on_action_chosen(0)
	await _wait_for("turn_changed")
	front = _stage.speaker()
	await _wait_for("lone_moment_started")
	from = _events.size()
	var began: float = _clock
	await get_tree().process_frame
	var ticks: int = _count("linger_ticked") + _count("burn_ticked") + _count("boss_state_damage")
	_check("creature, bruciatura e mosse che restano scattano insieme", ticks >= 4 and _events.slice(from).all(func(event: Array) -> bool: return event[1] - began <= FRAME), "%d scatti" % ticks)
	var sparks: DuelSparks = _stage.get("_sparks")
	_check("un lampo per ognuno", sparks.alive() >= ticks, "%d lampi per %d scatti" % [sparks.alive(), ticks])
	_check("il cerchio resta dov'era", _stage.speaker() == front)
	await _pause(0.25)
	_check("nessuno corre", _all_home(false))
	await _wait_for("boss_target_changed")
	_check("poi il boss attacca, entro %.1f s" % LONE_MAX, _clock - began <= LONE_MAX + FRAME and _clock - began >= 0.3, "%.2f" % (_clock - began))
	await _wait_for("turn_changed", 2)
	await _wait_for("lone_moment_started", 2)
	began = _clock
	await _wait_for("choices_offered", 3)
	_check("colpi che tornano e cure: insieme, entro %.1f s" % LONE_MAX, _clock - began <= LONE_MAX + FRAME and _clock - began >= 0.3, "%.2f" % (_clock - began))
	_check("al massimo due momenti a giro", _count("lone_moment_started") == 2, "%d" % _count("lone_moment_started"))
	# Il boss muore per uno di questi: un risultato solo, dopo la scena.
	await _open(3, null)
	_add_lone_effects(moves)
	_play(0)
	for k: int in 2:
		await _wait_for("choices_offered", k + 1)
		_duel.on_action_chosen(0)
	await _wait_for("action_resolved", 3)
	_duel.set("_boss_hp", 1)
	await _wait_for("lone_moment_started")
	began = _clock
	_check("il boss muore da solo: il risultato aspetta la scena", _count("duel_ended") == 0)
	await _wait_for("duel_ended", 1, maxf(12.0, _finale() + 2.0))
	_check("poi arriva", _clock - began >= 0.3 and _clock - began <= LONE_MAX + _finale() + FRAME, "%.2f" % (_clock - began))
	await _pause(1.0)
	_check("una volta sola", _count("duel_ended") == 1 and _count("boss_attack_started") == 0)
	# Anche se a finirlo è una trappola, a scena ferma: prima si vede il colpo.
	# Una trappola che ferisce: la Buca no.
	await _open(3, null)
	for title: String in moves:
		for effect: DuelMoveEffect in (moves[title] as TechniqueData).duel.effects:
			if effect.kind == DuelMoveEffect.Kind.TRAP and effect.damage > 0.0 and (_duel.get("_moves") as DuelMoves).placed.is_empty():
				_place(moves[title], effect)
				(_duel.get("_moves") as DuelMoves).placed[0].damage = effect.damage
	_play(0)
	for k: int in 2:
		await _wait_for("choices_offered", k + 1)
		_duel.on_action_chosen(0)
	await _wait_for("action_resolved", 3)
	_duel.set("_boss_hp", 1)
	await _wait_for("boss_state_damage")
	began = _clock
	await _wait_for("duel_ended", 1, maxf(12.0, _finale() + 2.0))
	_check("boss finito da una trappola: il risultato aspetta che si veda", _clock - began >= 0.3 and _clock - began <= LONE_MAX + _finale() + FRAME, "%.2f" % (_clock - began))


# Quanto dura la scena finale (passo G5).
func _finale() -> float:
	return DuelStage.DEFAULT_CONFIG.finale_slow + DuelBoss.longest(_duel.boss.body) + DuelStage.DEFAULT_CONFIG.victory_seconds


# Creature, bruciatura, due mosse che restano, un colpo che torna e una cura.
func _add_lone_effects(moves: Dictionary) -> void:
	var wanted: Array[DuelMoveEffect.Kind] = [DuelMoveEffect.Kind.CREATURES, DuelMoveEffect.Kind.LINGER, DuelMoveEffect.Kind.LINGER, DuelMoveEffect.Kind.RETURN, DuelMoveEffect.Kind.HEAL_LATER]
	for title: String in moves:
		for effect: DuelMoveEffect in (moves[title] as TechniqueData).duel.effects:
			if not wanted.has(effect.kind):
				continue
			wanted.erase(effect.kind)
			var move: TechniqueData = moves[title]
			# Una mossa col suo disegno si rivede, in una scena più lunga: la
			# guarda _check_again. Qui si provano i lampi piccoli.
			move = move.duplicate()
			move.duel = move.duel.duplicate()
			move.duel.hit_sheet = null
			move.duel.again_sheet = null
			_place(move, effect)
	(_duel.get("_states") as DuelStates).apply(TypeData.ElementState.BURN)
	_check("ci sono tutti gli effetti da provare", wanted.is_empty(), str(wanted))


func _place(move: TechniqueData, effect: DuelMoveEffect) -> void:
	var item: DuelMoves.Placed = DuelMoves.Placed.new()
	item.effect = effect
	item.kind = effect.kind
	item.move = move
	item.element = move.type
	item.owner = 0
	item.choice = 1
	item.turns = 3
	item.count = maxi(item.count, 1)
	item.power = 1.0
	(_duel.get("_moves") as DuelMoves).placed.append(item)


# Powder Keg: scoppia il giro dopo, anche se chi l'ha lanciata è KO.
func _check_burst() -> void:
	for down: bool in [false, true]:
		await _open(3, all_moves()["fire/powder_keg"])
		_play(1)
		await _wait_for("choices_offered", 1)
		var keg: DuelMoveData = all_moves()["fire/powder_keg"].duel
		_check("Powder Keg si posa: il barile si vede, senza fiamme", _shown_sizes(keg.lay_sheet).size() == 1 and _count("technique_shown") + _count("area_shown") == 1, "%d disegni" % (_count("technique_shown") + _count("area_shown")))
		for k: int in 2:
			await _wait_for("choices_offered", k + 1)
			_duel.on_action_chosen(0)
		await _wait_for("boss_attack_finished")
		if down:
			(_duel.get("_life") as PackedFloat32Array)[0] = 0.0
			var fallen: PackedByteArray = _duel.get("_fighter_down")
			fallen[0] = 1
			_duel.set("_fighter_down", fallen)
			_duel.fighter_knocked_out.emit(0)
			await _pause(0.5)
		await _wait_for("burst_incoming")
		var began: float = _clock
		var resolved: int = _count("action_resolved")
		_check("scoppio: prima la miccia, e non cade nessuna sfera", resolved == 3 - 1 and not _stage.sparks().flying(), "%d" % resolved)
		var most: float = 0.0
		var figure: DuelFigure = _stage.figure_of(0)
		var at: Vector3 = figure.feet
		while _count("action_resolved") == resolved and _clock - began < 2.0:
			await get_tree().process_frame
			most = maxf(most, figure.feet.distance_to(at))
		_check("scoppio: il numero nasce quando il barile esplode", _clock - began >= 0.2 and _clock - began <= 0.6, "%.2f" % (_clock - began))
		await _wait_for("choices_offered", 3)
		_check("Powder Keg: esplode una volta, col suo disegno", _shown_sizes(keg.hit_sheet).size() == 1 and _count("technique_shown") == 0)
		most = maxf(most, figure.feet.distance_to(at)) if down else most
		_check("scoppio: nessuno corre%s" % (", neanche chi è KO" if down else ""), most < 0.4 if not down else most < 0.001, "%.2f" % most)
		_check("scoppio: sta in %.1f s" % GOOD_MAX, _clock - began <= GOOD_MAX + FRAME, "%.2f" % (_clock - began))


# --- Le trappole scattano: prima si vede il morso, poi i numeri ---

# I colpi disegnati per il duello: in scala col boss e addosso a lui, senza il
# lampo bianco che li copre, e il boss incassa ognuno a modo suo.
## Le mosse che non fanno danno ma hanno il loro disegno sul boss.
const MOTH: MonsterData = preload("res://data/monsters/falena.tres")
const LION: MonsterData = preload("res://data/monsters/leone.tres")
const ANSWERS_ELSEWHERE: Array[String] = ["signatures/joined_at_the_hip"]
const NO_DAMAGE: Array[String] = ["signatures/family_ties", "signatures/ringside", "signatures/break_new_ground", "signatures/thorn_in_the_side", "signatures/deep_breath", "signatures/bare_bones", "signatures/all_wrapped_up", "signatures/big_mouth", "signatures/hall_of_mirrors", "signatures/spotlight", "signatures/clay_cast", "signatures/puff_up", "signatures/full_bloom", "signatures/follow_the_leader", "signatures/drifting_garden", "signatures/velvet_rub", "signatures/frill_fright", "signatures/updraft_glide", "body/hoist", "signatures/gill_tide", "signatures/full_throttle", "signatures/make_a_wish", "signatures/grim_visage", "body/shriek", "signatures/lodestone", "signatures/hardheaded", "signatures/peekaboo", "signatures/khamsin", "body/wing_buffet", "body/evil_eye", "body/tangle", "body/latch_on", "body/grapple", "common/spallata", "common/stuzzica", "water/sea_spray", "signatures/third_eye", "signatures/transfix", "corruption/shadow_brood", "nature/sproutlings", "nature/fairy_ring", "metal/caltrops", "signatures/joined_at_the_hip", "signatures/in_over_your_head", "signatures/turn_the_tide", "signatures/pearls_before_swine", "signatures/high_five", "signatures/with_open_arms"]


func _check_hits() -> void:
	var moves: Dictionary = all_moves()
	var found: int = 0
	# "--part=k/n" ne fa una fetta (le due code nell'ultima).
	var part: PackedStringArray = PackedStringArray(["1", "1"])
	for option: String in OS.get_cmdline_user_args():
		if option.begins_with("--part="):
			part = option.trim_prefix("--part=").split("/")
	_check("una reazione per ogni voce dell'elenco", CONFIG.reactions.size() == DuelMoveData.Reaction.size())
	for title: String in moves:
		var move: TechniqueData = moves[title]
		var data: DuelMoveData = move.duel
		if data.hit_sheet == null:
			continue
		found += 1
		# Scoppia un giro dopo: la guarda _check_burst.
		if data.delayed or found % part[1].to_int() != part[0].to_int() - 1:
			continue
		_check("%s: il colpo ha la sua rincorsa" % title, CONFIG.sheet_leads.has(data.hit_sheet) and CONFIG.lead_of(move) < CONFIG.numbers_of(CONFIG.act_of(move)).impact())
		var tall: float = data.hit_sheet.frame_size.y / data.hit_sheet.pixels_per_unit
		await _open([2, 3, 4][found % 3], move)
		var boss: DuelFigure = _stage.boss_figure()
		_check("%s: è grande come il boss, non come un mostro" % title, tall > boss.side * 0.4, "%.1f contro %.1f" % [tall, boss.side])
		_play(1)
		await _wait_for("support_resolved" if title in NO_DAMAGE or data.leaves_mark or title == "fire/fan_the_flames" else "action_resolved")
		var shown: Array = _events.filter(func(event: Array) -> bool: return event[0] == "area_shown" and event[2][6] == data.hit_sheet)
		_check("%s: si vede una volta, addosso al boss" % title, shown.size() == 1 and (shown[0][2][1] as Vector2).distance_to(Vector2(boss.home.x, boss.home.z)) < 1.6, "%d volte" % shown.size())
		_check("%s: il disegno della partita non c'è più, salvo la scia" % title, _count("technique_shown") == (1 if DuelStageConfig.is_dash(move) and CONFIG.act_of(move) == DuelMoveData.Act.ASSAULT else 0), "%d" % _count("technique_shown"))
		var white: float = 0.0
		var moved: float = 0.0
		var from: float = _clock
		var longest: float = 0.0
		for beat: float in data.hit_beats:
			longest = maxf(longest, beat)
		while _clock - from < longest + 0.35:
			await get_tree().process_frame
			var glow: Variant = (boss.material_override as ShaderMaterial).get_shader_parameter(&"flash")
			white = maxf(white, glow if glow != null else 0.0)
			moved = maxf(moved, maxf(maxf(boss.knock.length(), absf(boss.jolt)), maxf(absf(boss.bend) * 0.05, (boss.crush - Vector2.ONE).length() * 3.0)))
		_check("%s: niente lampo bianco sopra il colpo" % title, white == 0.0, "%.2f" % white)
		_check("%s: il boss lo sente" % title, moved > 0.3, "%.2f" % moved)
		await _pause(0.9)
		_check("%s: poi il boss torna com'era" % title, boss.knock.length() < 0.01 and absf(boss.bend) < 0.1 and boss.crush.is_equal_approx(Vector2.ONE), "%s %.1f %s" % [boss.knock, boss.bend, boss.crush])
	_check("i colpi disegnati per il duello sono 181", found == 181, "%d" % found)
	if part[0] != part[1]:
		return
	await _check_swarm(moves["corruption/shadow_brood"])
	await _check_swarm(moves["nature/sproutlings"])
	await _check_two_swarms(moves)
	await _check_again(moves)
	await _check_answers(moves)
	await _check_wounds(moves)


# Le creature di Shadow Brood: lo sciame arriva prima, i numeri col morso.
func _check_swarm(move: TechniqueData) -> void:
	await _open(3, move)
	_play(1)
	for k: int in 2:
		await _wait_for("choices_offered", k + 1)
		_duel.on_action_chosen(0)
	await _wait_for("strikes_incoming")
	var began: float = _clock
	var sheet: VfxSheet = move.duel.hit_sheet
	var swarms: Callable = func(event: Array) -> bool: return event[0] == "area_shown" and event[2][6] == sheet
	_check("lo sciame: una volta al lancio e una quando le creature attaccano", _events.filter(swarms).size() == 2, "%d" % _events.filter(swarms).size())
	_check("lo sciame: il danno aspetta il morso", _count("boss_state_damage") == 0)
	await _wait_for("boss_state_damage")
	_check("lo sciame: i numeri arrivano col primo morso", absf(_clock - began - CONFIG.lead_of(move)) <= FRAME * 2.0, "%.2f" % (_clock - began))
	var bites: float = 0.0
	var from: float = _clock
	while _clock - from < 0.7:
		await get_tree().process_frame
		if _clock - from > 0.4:
			bites = maxf(bites, absf(_stage.boss_figure().jolt))
	_check("lo sciame: il boss si scuote anche per gli ultimi morsi", bites > 0.05, "%.2f" % bites)
	_check("lo sciame: il boss aspetta che finisca", _count("boss_attack_started") == 0)
	await _wait_for("boss_target_changed")
	_check("lo sciame: poi attacca", _clock - from < 1.6, "%.2f" % (_clock - from))


# Shadow Brood e Sproutlings in campo insieme: due sciami, un momento solo.
func _check_two_swarms(moves: Dictionary) -> void:
	await _open(3, null)
	for title: String in ["corruption/shadow_brood", "nature/sproutlings"]:
		for effect: DuelMoveEffect in (moves[title] as TechniqueData).duel.effects:
			if effect.kind == DuelMoveEffect.Kind.CREATURES:
				_place(moves[title], effect)
	_play(0)
	for k: int in 2:
		await _wait_for("choices_offered", k + 1)
		_duel.on_action_chosen(0)
	await _wait_for("boss_state_damage", 2)
	for title: String in ["corruption/shadow_brood", "nature/sproutlings"]:
		var sheet: VfxSheet = (moves[title] as TechniqueData).duel.hit_sheet
		_check("due sciami: si vede anche %s" % title, _events.filter(func(event: Array) -> bool: return event[0] == "area_shown" and event[2][6] == sheet).size() == 1)
	var times: Array = _events.filter(func(event: Array) -> bool: return event[0] == "boss_state_damage").map(func(event: Array) -> float: return event[1])
	_check("due sciami: mordono insieme", times[1] - times[0] <= FRAME, "%.2f" % (times[1] - times[0]))


# Le mosse che restano e quelle che tornano: il disegno si rivede a ogni turno,
# e danno e scossa arrivano al colpo.
func _check_again(moves: Dictionary) -> void:
	var found: int = 0
	for title: String in moves:
		var move: TechniqueData = moves[title]
		if move.duel.hit_sheet == null:
			continue
		for effect: DuelMoveEffect in move.duel.effects:
			if (effect.damage <= 0.0 and effect.tick_state == TypeData.ElementState.NONE) or not effect.kind in [DuelMoveEffect.Kind.LINGER, DuelMoveEffect.Kind.RETURN]:
				continue
			found += 1
			await _check_strikes_again(title, move, effect)
	_check("le mosse che si rivedono nei turni dopo sono 15", found == 15, "%d" % found)
	# Una mossa che cresce si allarga ogni volta.
	var wildfire: TechniqueData = moves["fire/wildfire"]
	await _open(3, null)
	_place(wildfire, wildfire.duel.effect_of(DuelMoveEffect.Kind.LINGER))
	_play(0)
	await _pass_turns(2)
	var sizes: Array = _shown_sizes(wildfire.duel.hit_sheet)
	_check("Wildfire si allarga a ogni turno", sizes.size() == 2 and is_equal_approx(sizes[1] / sizes[0], 1.0 + CONFIG.again_growth), str(sizes))
	# Tre insieme: un colpo solo, tutte visibili; due uguali si vedono una volta.
	await _open(3, null)
	var together: Array[String] = ["fire/wildfire", "nature/bramble_patch", "earth/sinkhole", "fire/wildfire"]
	for title: String in together:
		_place(moves[title], (moves[title] as TechniqueData).duel.effect_of(DuelMoveEffect.Kind.LINGER))
	_play(0)
	await _pass_turns(1)
	for title: String in ["fire/wildfire", "nature/bramble_patch", "earth/sinkhole"]:
		_check("insieme: %s si vede una volta" % title, _shown_sizes((moves[title] as TechniqueData).duel.hit_sheet).size() == 1)
	# Solo le aree: anche gli attacchi base di chi passa il turno hanno il loro disegno.
	var areas: Array = ["fire/wildfire", "nature/bramble_patch", "earth/sinkhole"].map(func(title: String) -> VfxSheet: return (moves[title] as TechniqueData).duel.hit_sheet)
	var spots: Array = _events.filter(func(event: Array) -> bool: return event[0] == "area_shown" and event[2][6] in areas).map(func(event: Array) -> Vector2: return event[2][1])
	_check("insieme: sono affiancate", spots.size() == 3 and spots[0].distance_to(spots[1]) > 0.3 and spots[1].distance_to(spots[2]) > 0.3, str(spots))
	_check("insieme: più piccole che da sole", _shown_sizes(wildfire.duel.hit_sheet)[0] < sizes[0] * 0.75)
	var times: Array = _times_of("linger_ticked")
	_check("insieme: quattro danni nello stesso momento", times.size() == 4 and times[3] - times[0] <= FRAME, str(times))
	# Il boss muore per un'area: il risultato aspetta che si veda.
	await _open(3, null)
	_place(wildfire, wildfire.duel.effect_of(DuelMoveEffect.Kind.LINGER))
	_play(0)
	await _wait_for("strikes_incoming", 1, 20.0, true)
	_duel.set("_boss_hp", 1)
	await _wait_for("linger_ticked")
	var began: float = _clock
	await _wait_for("duel_ended", 1, maxf(12.0, _finale() + 2.0))
	_check("boss finito da un'area: il risultato aspetta che si veda", _clock - began >= 0.5 and _count("boss_attack_started") == 0, "%.2f" % (_clock - began))


func _check_strikes_again(title: String, move: TechniqueData, effect: DuelMoveEffect) -> void:
	var returns: bool = effect.kind == DuelMoveEffect.Kind.RETURN
	var ticked: String = "linger_ticked"
	if returns:
		ticked = "boss_state_damage" if effect.damage > 0.0 else "move_struck"
	await _open(3, null)
	_place(move, effect)
	_play(0)
	await _wait_for("strikes_incoming", 1, 20.0, true)
	var began: float = _clock
	var sheet: VfxSheet = DuelStageConfig.again_sheet_of(move)
	_check("%s si rivede: il danno aspetta il colpo" % title, _count(ticked) == 0)
	await _wait_for(ticked)
	_check("%s si rivede: una volta, addosso al boss" % title, _shown_sizes(sheet).size() == 1, "%d" % _shown_sizes(sheet).size())
	_check("%s si rivede: il numero arriva col colpo" % title, absf(_clock - began - CONFIG.lead_of_sheet(sheet)) <= FRAME * 2.0, "%.2f" % (_clock - began))
	var from: float = _clock
	var jolt: float = 0.0
	var next: String = "choices_offered" if returns else "boss_target_changed"
	var before: int = _count(next)
	while _count(next) == before and _clock - from < 4.0:
		await get_tree().process_frame
		jolt = maxf(jolt, absf(_stage.boss_figure().jolt))
	_check("%s si rivede: il boss incassa" % title, jolt > 0.02, "%.2f" % jolt)
	_check("%s si rivede: poi si va avanti" % title, _clock - from >= 0.6 and _clock - from < 1.6, "%.2f" % (_clock - from))


# Una mossa che risponde in mezzo all'attacco del boss: si vede col suo disegno
# nello stesso momento del danno, e gli anelli non aspettano.
func _check_answers(moves: Dictionary) -> void:
	var found: int = 0
	for title: String in moves:
		var move: TechniqueData = moves[title]
		if move.duel.answer_sheet == null:
			continue
		found += 1
		# Joined at the Hip risponde quando il boss ferisce un mostro legato: lo prova la
		# scena delle regole di quel gruppo.
		if title in ANSWERS_ELSEWHERE:
			_check("%s: il disegno batte quasi subito" % title, CONFIG.lead_of_sheet(move.duel.answer_sheet) <= 0.12)
			continue
		# Abbocca non risponde al boss: la sua scossa scatta quando un compagno lo colpisce.
		if move.duel.effect_of(DuelMoveEffect.Kind.SNAG) != null:
			_check("%s: la scossa batte quasi subito" % title, CONFIG.lead_of_sheet(move.duel.answer_sheet) <= 0.12)
			continue
		var toll: DuelMoveEffect = move.duel.effect_of(DuelMoveEffect.Kind.HIT_TOLL)
		if toll == null and move.duel.effect_of(DuelMoveEffect.Kind.TAMER_RIPOSTE) == null:
			await _check_soft_answer(title, move)
			continue
		await _open(3, null)
		_place(move, toll if toll != null else move.duel.effect_of(DuelMoveEffect.Kind.TAMER_RIPOSTE))
		_play(0)
		# Nessuno para: il primo attacco passa e il domatore è colpito.
		await _wait_for("move_struck", 1, 30.0, true)
		_check("%s risponde: il disegno e il danno insieme" % title, _shown_sizes(move.duel.answer_sheet).size() == 1 and _count("boss_state_damage") == 1, "%d e %d" % [_shown_sizes(move.duel.answer_sheet).size(), _count("boss_state_damage")])
		_check("%s risponde: il disegno batte quasi subito" % title, CONFIG.lead_of_sheet(move.duel.answer_sheet) <= 0.12)
		_check("%s risponde: la scena non ferma gli anelli" % title, float(_stage.get("_busy_left")) <= 0.0)
		await _wait_for("boss_attack_finished")
		if toll != null:
			_check("%s: una puntura per colpo tirato" % title, _count("move_struck") == _count("hit_resolved"), "%d su %d" % [_count("move_struck"), _count("hit_resolved")])
	_check("le mosse che rispondono sono 8", found == 8, "%d" % found)


# Chi risponde lasciando uno stato, senza danno: Mud Pack, Crosswind e Scapegoat quando
# arriva l'attacco, Jump Start quando prende le cariche del boss.
func _check_soft_answer(title: String, move: TechniqueData) -> void:
	await _open(3, move)
	var charges: bool = move.duel.effect_of(DuelMoveEffect.Kind.TAKE_CHARGES) != null
	if charges:
		_duel._states.apply(TypeData.ElementState.CHARGED, 3)
	_duel._life.fill(1000.0)
	_play(1)
	await _wait_for("move_struck", 1, 30.0, true)
	_check("%s risponde: il disegno si vede una volta, senza danno" % title, _shown_sizes(move.duel.answer_sheet).size() == 1 and _count("boss_state_damage") == 0, "%d e %d" % [_shown_sizes(move.duel.answer_sheet).size(), _count("boss_state_damage")])
	_check("%s risponde: il disegno batte quasi subito" % title, CONFIG.lead_of_sheet(move.duel.answer_sheet) <= 0.12)
	if not charges:
		_check("%s risponde: la scena non ferma gli attacchi" % title, float(_stage.get("_busy_left")) <= 0.0)


# Fa passare questi inizi di turno del boss, con soli attacchi base.
func _pass_turns(turns: int) -> void:
	await _wait_for("linger_ticked", turns, 40.0, true)


# Rend riapre le ferite: le mosse che restano si rivedono col loro disegno e
# battono insieme agli artigli, anche quando prima c'è il taglio di CHIUDE!.
func _check_wounds(moves: Dictionary) -> void:
	var rend: TechniqueData = moves["body/rend"]
	var areas: Array[String] = ["fire/wildfire", "nature/bramble_patch"]
	for closing: bool in [false, true]:
		var how: String = "Rend che chiude" if closing else "Rend"
		await _open(3, rend)
		for title: String in areas:
			_place(moves[title], (moves[title] as TechniqueData).duel.effect_of(DuelMoveEffect.Kind.LINGER))
		if closing:
			_stage.set("_closes", PackedByteArray([0, 1]))
		_play(1)
		await _wait_for("action_resolved")
		var hit_at: float = _times_of("action_resolved")[0]
		var charged: float = hit_at - _times_of("action_confirmed")[0]
		_check("%s: il taglio c'è solo se chiude" % how, (charged > CONFIG.cut_seconds + 0.3) == closing, "%.2f" % charged)
		_check("%s: le ferite sono annunciate una volta" % how, _count("wounds_incoming") == 1 and _count("strikes_incoming") == 0)
		for title: String in areas + (["body/rend"] as Array[String]):
			var sheet: VfxSheet = (moves[title] as TechniqueData).duel.hit_sheet
			var starts: Array = _events.filter(func(event: Array) -> bool: return event[0] == "area_shown" and event[2][6] == sheet).map(func(event: Array) -> float: return event[1])
			_check("%s: %s si vede una volta" % [how, title], starts.size() == 1, str(starts))
			if starts.size() == 1:
				var off: float = starts[0] + CONFIG.lead_of_sheet(sheet) - hit_at
				_check("%s: %s batte col colpo" % [how, title], absf(off) <= FRAME * 2.0, "%.3f" % off)
		var ticks: Array = _times_of("linger_ticked")
		_check("%s: i danni delle aree arrivano col colpo" % how, ticks.size() == 2 and absf(ticks[0] - hit_at) <= FRAME, str(ticks))
		_check("%s: nessun lampo piccolo" % how, int(_stage.get("_lone_count")) == 0)
		_check("%s: la scena aspetta che si vedano" % how, float(_stage.get("_busy_left")) >= CONFIG.again_after - FRAME * 2.0, "%.2f" % float(_stage.get("_busy_left")))
	# Senza niente in campo Rend è un colpo e basta.
	await _open(3, rend)
	_play(1)
	await _wait_for("action_resolved")
	_check("Rend da sola: niente ferite", _count("wounds_incoming") == 0 and _count("lone_moment_started") == 0 and _shown_sizes(rend.duel.hit_sheet).size() == 1)


func _times_of(what: String) -> Array:
	return _events.filter(func(event: Array) -> bool: return event[0] == what).map(func(event: Array) -> float: return event[1])


# Quanto era grande questo disegno, ogni volta che si è visto.
func _shown_sizes(sheet: VfxSheet) -> Array:
	return _events.filter(func(event: Array) -> bool: return event[0] == "area_shown" and event[2][6] == sheet).map(func(event: Array) -> float: return event[2][3])


func _check_traps() -> void:
	var moves: Dictionary = all_moves()
	var found: int = 0
	for title: String in moves:
		var move: TechniqueData = moves[title]
		var effect: DuelMoveEffect = move.duel.effect_of(DuelMoveEffect.Kind.TRAP)
		if effect == null:
			continue
		found += 1
		var sheet: VfxSheet = move.duel.trigger_sheet
		_check("%s: ha il disegno di quando scatta" % title, sheet != null)
		if sheet == null:
			continue
		var lead: float = CONFIG.sheet_leads.get(sheet, 0.0)
		_check("%s: il morso ha la sua rincorsa" % title, lead > 0.2)
		await _open(3, null)
		_place(move, effect)
		var item: DuelMoves.Placed = (_duel.get("_moves") as DuelMoves).placed[0]
		item.damage = effect.damage
		item.stops = effect.stops
		_play(0)
		for k: int in 2:
			await _wait_for("choices_offered", k + 1)
			_duel.on_action_chosen(0)
		await _wait_for("traps_incoming")
		var began: float = _clock
		var hp: int = _duel.get("_boss_hp")
		var shown: Array = _events.filter(func(event: Array) -> bool: return event[0] == "area_shown" and event[2][6] == sheet)
		_check("%s: la trappola si vede ai piedi del boss" % title, shown.size() == 1 and (shown[0][2][1] as Vector2).distance_to(Vector2(CONFIG.boss_at.x, CONFIG.boss_at.z)) < 2.2, "%d disegni" % shown.size())
		var boss: DuelFigure = _stage.boss_figure()
		var step: float = 0.0
		if is_zero_approx(effect.damage):
			# Buca non fa danno: resta sotto gli occhi, poi l'attacco parte più debole.
			while _count("boss_target_changed") == 0 and _clock - began < 2.6:
				await get_tree().process_frame
				step = maxf(step, boss.feet.distance_to(boss.home))
			_check("%s: il boss ci mette il piede" % title, step > CONFIG.trap_step * 0.7, "%.2f" % step)
			_check("%s: si vede tutta, poi si va avanti, senza danno" % title, _clock - began >= lead + CONFIG.trap_after - FRAME and _clock - began <= 2.6 and _duel.get("_boss_hp") == hp, "%.2f" % (_clock - began))
			_check("%s: si vede una volta sola" % title, _count("traps_incoming") == 1)
			continue
		while _count("boss_state_damage") == 0 and _clock - began < 2.0:
			await get_tree().process_frame
			step = maxf(step, boss.feet.distance_to(boss.home))
		_check("%s: il danno arriva col morso" % title, absf(_clock - began - lead) <= 2.0 * FRAME and _duel.get("_boss_hp") < hp, "%.2f invece di %.2f" % [_clock - began, lead])
		_check("%s: il boss ci mette il piede" % title, step > CONFIG.trap_step * 0.7, "%.2f" % step)
		_check("%s: non è ancora partito l'attacco" % title, _count("boss_target_changed") + _count("boss_attack_started") == 0)
		var bitten: float = _clock
		await _wait_for("boss_target_changed")
		_check("%s: il morso resta sotto gli occhi, poi si va avanti" % title, _clock - bitten >= CONFIG.trap_after - FRAME and _clock - began <= 2.6, "%.2f" % (_clock - bitten))
		_check("%s: si vede una volta sola" % title, _count("traps_incoming") == 1)
	_check("le trappole sono dodici", found == 12, "%d" % found)


# --- I colpi del boss volano ---

func _check_boss_hits() -> void:
	await _open(3, null)
	_play(0)
	for k: int in 2:
		await _wait_for("choices_offered", k + 1)
		_duel.on_action_chosen(0)
	var sparks: DuelSparks = _stage.get("_sparks")
	for attack: int in 2:
		await _wait_for("boss_attack_started", attack + 1)
		await _wait_for("hit_incoming", _count("hit_resolved") + 1)
		var view: Transform3D = _camera.transform
		var began: float = _clock
		var target: DuelFigure = _stage.figure_of(_stage.get("_target") as int)
		var gap: float = -1.0
		var moved: float = 0.0
		var missing: int = 0
		var hits: int = 0
		while _count("boss_attack_finished") <= attack:
			for ring: Dictionary in _stage.get("_rings") as Array[Dictionary]:
				var at: Vector3 = sparks.where(ring["bolt"])
				if at == Vector3.INF:
					missing += 1
				elif (ring["left"] as float) < 0.03:
					gap = maxf(gap, at.distance_to(target.middle()))
					hits += 1
			# La camera sempre in movimento ci mette un attimo a fermarsi.
			if CONFIG.flow != null and _clock - began < CONFIG.flow.still_seconds * 2.0:
				view = _camera.transform
			moved = maxf(moved, _camera.position.distance_to(view.origin))
			await get_tree().process_frame
		_check("attacco %d: ogni anello ha il suo colpo in volo" % attack, missing == 0 and hits > 0, "%d senza, %d arrivati" % [missing, hits])
		_check("attacco %d: il colpo arriva insieme all'anello" % attack, gap >= 0.0 and gap < 1.6, "%.2f" % gap)
		_check("attacco %d: la camera non si muove" % attack, moved < 0.0001, "%.4f" % moved)
		_check("attacco %d: finiti gli anelli non vola più niente" % attack, (_stage.get("_rings") as Array).is_empty() and not sparks.flying())


# Le scritte restano su chi le ha fatte nascere anche se la camera cambia.
func _check_popups() -> void:
	await _open(3, null)
	var hud: DuelHud = _scene.get_node(^"Ui/DuelHud") as DuelHud
	_duel.set_process(false)
	_stage.on_boss_target_changed(1)
	hud.on_boss_target_changed(1)
	_stage.look(_stage.shot_on(CONFIG.defense_shot, 1), 0.0)
	await _pause(0.5)
	hud.call("_add_popup", "PARATA!", Color.WHITE, hud.call("_hit_popup"), 48, DuelHud.On.TARGET)
	hud.call("_add_popup", "27", Color.WHITE, hud.get("_boss_popup"), 64)
	await get_tree().process_frame
	var before: Array[Rect2] = hud.popup_rects()
	_stage.look(_stage.shot_on(CONFIG.choice_shot, 1), 0.3)
	await _pause(0.6)
	var after: Array[Rect2] = hud.popup_rects()
	var view: Vector2 = get_viewport().get_visible_rect().size
	var head: Vector2 = _camera.unproject_position(_stage.figure_of(1).home + Vector3.UP * _stage.figure_of(1).side * 0.6)
	var boss: DuelFigure = _stage.get("_boss")
	var eyes: Vector2 = _camera.unproject_position(boss.middle() + _camera.basis.y * boss.side * 0.3)
	_check("la scritta sul bersaglio si sposta con lui", after[0].get_center().distance_to(before[0].get_center()) > 10.0 and absf(after[0].get_center().x - head.x) < view.x * 0.06, "a %.0f px" % absf(after[0].get_center().x - head.x))
	_check("e non finisce sul muso del boss", not after[0].grow(20.0).has_point(eyes))
	_check("quella sul boss resta sul boss", after[1].get_center().distance_to(eyes) < view.y * 0.35, "a %.0f px" % after[1].get_center().distance_to(eyes))
	# All'impatto della mossa buona il muso è in alto: il numero gli sta di fianco.
	_stage.look(CONFIG.impact_shot, 0.0)
	await _pause(0.4)
	hud.call("_add_popup", "108", Color.WHITE, hud.get("_boss_popup"), 64)
	await get_tree().process_frame
	# A destra c'è la luna, dove non si leggerebbe: sta a sinistra, sul buio.
	eyes = _camera.unproject_position(boss.middle() + _camera.basis.y * boss.side * 0.3)
	_check("mossa buona: il numero sta a sinistra degli occhi", hud.popup_rects()[-1].end.x < eyes.x - view.x * 0.08, "%.0f, occhi %.0f" % [hud.popup_rects()[-1].end.x, eyes.x])
	hud.on_move_closed(0, 1, "CHIUDE!")
	await get_tree().process_frame
	_check("neanche \"x4 colpi\"", _popup_ends_before(hud, func() -> void: hud.on_flurry_resolved(4, 10), eyes.x - view.x * 0.05))
	_check("e CHIUDE! anche", hud.popup_rects()[-1].end.x < eyes.x - view.x * 0.05, "%.0f" % hud.popup_rects()[-1].end.x)


	# Le scritte larghe si fermano prima del muso, in ogni inquadratura vicina.
	for shot: DuelShot in [CONFIG.impact_shot, CONFIG.strike_shot]:
		_stage.look(shot, 0.0)
		await _pause(1.2)
		eyes = _camera.unproject_position(boss.middle() + _camera.basis.y * boss.side * 0.3)
		var before_eyes: bool = _popup_ends_before(hud, func() -> void: hud.on_counter_resolved(0, null, 97, 0), eyes.x - view.x * 0.05)
		# Chi ha la testa molto più in alto del solito: la scritta può passarle sotto, mai sopra.
		var seen: Array = Array((boss as DuelBoss).model().eyes()).map(func(eye: Vector3) -> Vector2: return _camera.unproject_position(eye))
		_check("CONTRATTACCO! non arriva al muso", before_eyes or seen.all(func(eye: Vector2) -> bool: return eye.y < hud.popup_rects()[-1].position.y - view.y * 0.05), "%.0f, occhi %.0f (%s, scritta %s)" % [hud.popup_rects()[-1].end.x, eyes.x, seen, hud.popup_rects()[-1]])
	# Parata, contrattacco e boss a terra insieme: tre scritte, tutte leggibili.
	for who: int in [0, 1, 2]:
		await _pause(1.2)
		_stage.look(CONFIG.defense_shot, 0.0)
		_stage.on_boss_target_changed(who)
		hud.on_boss_target_changed(who)
		await _pause(0.6)
		hud.on_hit_resolved(0, DuelSystem.Defense.PARRIED, 0)
		# Nello stesso ordine della scena vera: prima la schermata, poi il regista.
		hud.on_counter_resolved(0, null, 97, 0)
		_stage.on_counter_resolved(0, null, 97, 0)
		hud.on_boss_downed(true)
		_stage.on_boss_downed(true)
		var clear: bool = true
		for k: int in 5:
			await _pause(0.12)
			var rects: Array[Rect2] = hud.popup_rects()
			for i: int in rects.size():
				for j: int in i:
					clear = clear and not rects[i].intersects(rects[j])
		_check("parata, contrattacco e a terra su %d: non si coprono" % who, clear, str(hud.popup_rects()))
		hud.on_boss_downed(false)
		_stage.on_boss_downed(false)
	# Una cura che incassa: la scritta sta su chi la riceve.
	_stage.look(CONFIG.squad_shot, 0.0)
	await _pause(0.4)
	hud.on_action_confirmed(0, 1, null, false)
	hud.on_move_closed(0, 1, "CHIUDE!")
	await get_tree().process_frame
	var tamer: Vector2 = _camera.unproject_position(_stage.figure_of(-1).middle())
	_check("CHIUDE! di una cura: sopra il domatore", absf(hud.popup_rects()[-1].get_center().x - tamer.x) < view.x * 0.08, "%.0f, domatore %.0f" % [hud.popup_rects()[-1].get_center().x, tamer.x])
	# I cristalli cadono piccoli, non uno solo grande quanto la zona.
	var sizes: Array[float] = []
	_stage.area_shown.connect(func(_shape: int, _a: Vector2, _b: Vector2, size: float, _color: Color, _vfx: int, _sheet: VfxSheet) -> void: sizes.append(size))
	(_stage.get("_setup") as DuelSetup).fighters[0].moves.assign([all_moves()["earth/crystal_shower"]])
	_stage.show_move(0, 1)
	await _pause(0.5)
	_check("Crystal Shower: tanti cristalli piccoli", sizes.size() >= 3 and sizes.max() <= 1.3, str(sizes))
	# Le zone sono pensate per l'orda: qui il disegno sta sotto al boss, che è uno.
	var widest: Array[float] = [0.0]
	var which: Array[String] = [""]
	var measure: Callable = func(size: float, what: String) -> void:
		if size > widest[0]:
			widest[0] = size
			which[0] = what
	_stage.area_shown.connect(func(_shape: int, _a: Vector2, _b: Vector2, size: float, _color: Color, _vfx: int, _sheet: VfxSheet) -> void: measure.call(size, "area"))
	_stage.technique_shown.connect(func(_slot: int, move: TechniqueData, _origin: Vector2, _a: Vector2, _b: Vector2) -> void: measure.call(move.radius, move.display_name))
	var all: Dictionary = all_moves()
	var radius_before: float = all["water/downpour"].radius
	for title: String in all:
		(_stage.get("_setup") as DuelSetup).fighters[0].moves.assign([all[title]])
		_stage.show_move(0, 1)
	_check("nessun disegno è più largo del boss", widest[0] <= _duel.boss.body.height * 0.5, "%s: %.1f" % [which[0], widest[0]])
	_check("la mossa vera non cambia", all["water/downpour"].radius == radius_before)


func _popup_ends_before(hud: DuelHud, what: Callable, x: float) -> bool:
	what.call()
	return hud.popup_rects()[-1].end.x < x


# Apre il duello con tanti mostri; il primo ha solo questa mossa. Il boss non
# muore e il Focus basta per tutto.
func _open(count: int, move: TechniqueData) -> void:
	if _scene != null:
		_scene.queue_free()
		await get_tree().process_frame
	_scene = DUEL_SCENE.instantiate() as Node3D
	add_child(_scene)
	_duel = _scene.get_node(^"DuelSystem") as DuelSystem
	if DuelGate.practice_boss != null:
		_duel.boss = DuelGate.practice_boss
	_stage = _scene.get_node(^"DuelStage") as DuelStage
	_duel.boss = _duel.boss.duplicate() as BossData
	_duel.boss.max_hp = 90000
	# La regola del boss ha le sue prove (test_duel_boss_rules, test_duel_boss_attacks): qui i tempi di tutti.
	_duel.boss.rule = null
	# Qui si guarda la scena, non le debolezze: "la mossa buona" è scelta per Rampasso.
	_duel.boss.types = (load("res://data/bosses/rampasso.tres") as BossData).types
	for signal_name: String in ["choices_offered", "action_confirmed", "action_resolved", "support_resolved", "reaction_triggered", "move_closed", "turn_changed", "boss_target_changed", "boss_attack_started", "boss_state_damage", "linger_ticked", "burn_ticked", "hit_incoming", "hit_resolved", "boss_attack_finished", "lone_moment_started", "burst_incoming", "traps_incoming", "strikes_incoming", "wounds_incoming", "move_struck", "duel_ended"]:
		_duel.connect(signal_name, func(...args: Array) -> void: _events.append([signal_name, _clock, args]))
	for signal_name: String in ["technique_shown", "area_shown"]:
		_stage.connect(signal_name, func(...args: Array) -> void: _events.append([signal_name, _clock, args]))
	_duel.start(_squad(count, move))
	_camera = _stage.get("_camera")
	while _duel.get("_actor") as int != _holder:
		_duel.on_fighter_selected(1)
	_duel.set("_focus", 999.0)
	# Qualcosa da curare e da riprendere, così ogni mossa serve.
	_duel.set("_tamer_hp", 40)
	var lost: PackedFloat32Array = PackedFloat32Array()
	lost.resize(count + 1)
	lost.fill(5.0)
	_duel.set("_life_lost", lost)
	# Doomlight vuole dei presagi e Coil Shot un anello: si prestano quelli della falena.
	if move != null and (move.fulfils_omens or move.duel != null and move.duel.notch_needs > 0):
		_duel._lines.hold(_holder, [LION.duel_line if move.duel.plants_seeds else MOTH.duel_line, 3, 0, 0, 0])
		_duel._offer()
	# Lion's Tooth morde coi denti di leone che ci sono.
	if move != null and move.duel != null and move.duel.flower_hits:
		_duel._moves._set_flowers(3)
		_duel._offer()
	# Fan the Flames fa solo crescere il fuoco che c'è già.
	if move != null and move.only_grows_burn:
		_duel._states.apply(TypeData.ElementState.BURN)
		_duel._offer()
	await get_tree().process_frame
	_events.clear()


func _squad(count: int, move: TechniqueData) -> DuelSetup:
	var setup: DuelSetup = SQUAD.duplicate(true) as DuelSetup
	var fighters: Array[DuelFighter] = []
	for i: int in count:
		var fighter: DuelFighter = SQUAD.fighters[i % SQUAD.fighters.size()].duplicate() as DuelFighter
		if i >= SQUAD.fighters.size():
			fighter.monster = FOURTH
		fighter.stage = 3
		if i == _holder and move != null:
			var own: Array[TechniqueData] = [move]
			fighter.moves = own
		fighters.append(fighter)
	setup.fighters = fighters
	return setup


# Lancia una voce; se chiede su chi, su target (o sul primo che va bene).
func _play(choice: int, target: int = -1) -> void:
	_duel.on_action_chosen(choice)
	for k: int in 6:
		if _count("action_confirmed") == 0:
			_duel.on_support_target_chosen(target if target >= 0 else k)


func _is_good() -> bool:
	for event: Array in _events:
		if event[0] == "move_closed" and _count("action_resolved") > 0:
			return true
		if event[0] == "reaction_triggered" or (event[0] == "action_resolved" and event[2][4] as int > 0):
			return true
	return false


func _count(what: String) -> int:
	return _events.filter(func(event: Array) -> bool: return event[0] == what).size()


func _wait_for(what: String, count: int = 1, limit: float = 12.0, plays: bool = false) -> void:
	var from: float = _clock
	while _count(what) < count:
		# Con plays la squadra intanto usa gli attacchi base.
		if plays and _duel.get("_state") == DuelSystem._State.CHOOSING:
			_duel.on_action_chosen(0)
		if _clock - from > limit:
			_check("arriva %s" % what, false, "mai in %.0f s" % limit)
			return
		await get_tree().process_frame


func _all_home(settled: bool = true) -> bool:
	for i: int in range(-1, (_stage.get("_fighters") as Array).size()):
		var figure: DuelFigure = _stage.figure_of(i)
		if figure.feet.distance_to(figure.home) > NEAR or figure.lift > NEAR or (settled and (figure.knock.length() > NEAR or not figure.squash.is_equal_approx(Vector2.ONE))):
			return false
	return true


# --- Attrezzi ---

func _pause(seconds: float) -> void:
	var from: float = _clock
	while _clock - from < seconds:
		await get_tree().process_frame


func _check(what: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	if not ok:
		_failures += 1
	print("[%s] %s%s" % ["ok" if ok else "NO", what, "" if ok or detail == "" else " — " + detail])
