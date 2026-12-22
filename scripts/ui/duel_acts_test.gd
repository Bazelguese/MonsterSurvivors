extends Node
## Prova delle coreografie del duello (docs/PIANO_REGIA_DUELLO.md, passo G4):
## quale usa ogni mossa, i pezzi con cui si giocano (bagliori, colpi in volo,
## figure), tutte le mosse con la scena vera entro la loro durata massima, gli
## effetti che partono da soli, i colpi del boss.
## Opzioni dopo "--": --quit-at-end (codice 1 se qualcosa non va),
## --only=<pezzo> una parte sola (data, sparks, figure, moves, lone, boss).

const CONFIG: DuelStageConfig = preload("res://data/config/duel_stage.tres")
const Act = DuelMoveData.Act
const Gesture = TechniqueData.Gesture
## Le durate massime della sezione 6 del piano (secondi).
const BASE_MAX: float = 0.9
const MOVE_MAX: float = 1.3
const GOOD_MAX: float = 1.8
const LONE_MAX: float = 0.6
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
	"signatures/frond_fan": Act.SHOT, "signatures/third_eye": Act.SHOT, "signatures/transfix": Act.SHOT,
	"signatures/unfurl": Act.SHOT, "signatures/maelstrom": Act.SKY, "signatures/stormcatcher": Act.SKY,
	"signatures/wing_frenzy": Act.SUPPORT,
}

var _clock: float = 0.0
var _only: String = ""
var _checks: int = 0
var _failures: int = 0


func _ready() -> void:
	for option: String in OS.get_cmdline_user_args():
		if option.begins_with("--only="):
			_only = option.trim_prefix("--only=")
	if _part("data"):
		_check_data()
	if _part("sparks"):
		_check_sparks()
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
	_check("le mosse con una versione da duello sono 90", moves.size() == 90, "%d" % moves.size())
	for title: String in moves:
		var move: TechniqueData = moves[title]
		var expected: Act = OWN[title] if OWN.has(title) else TABLE[move.gesture]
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
