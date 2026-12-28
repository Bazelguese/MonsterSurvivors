extends Node
## La collezione (docs/superpowers/plans/2026-12-27-collezione-q3-i-mostri-restano.md): cosa si salva,
## quando, e cosa succede se il file manca o è rovinato.
## tools/godot.sh --headless --fixed-fps 60 --path . scenes/tests/test_collection.tscn -- --quit-at-end

const FILE: String = "user://collezione_prova.json"
const ROSTER: RosterData = preload("res://data/config/roster.tres")
const QUESTIONS: QuestionsConfig = preload("res://data/config/questions.tres")
const FERRET: MonsterData = preload("res://data/monsters/furetto_mascherato.tres")
const SNAIL: MonsterData = preload("res://data/monsters/lumaca_felce.tres")
const SNAIL_ELITE: EnemyData = preload("res://data/enemies/nature_elite.tres")

var _checks: int = 0
var _failures: int = 0
var _errors: ScriptErrors = ScriptErrors.new()
# L'ultima cosa detta dalla collezione, e le linee annunciate.
var _kept: Array[MonsterData] = []
var _newest: MonsterData
var _scarf: Texture2D
var _told: int = 0
var _lines: Array[MonsterData] = []


func _ready() -> void:
	OS.add_logger(_errors)
	CollectionSystem.file = FILE
	_clean()
	_save_checks()
	_broken_checks()
	_clean()
	_check(_errors.told_all() == "", "nessun errore in tutta la prova", _errors.told_all())
	OS.remove_logger(_errors)
	print("LA COLLEZIONE: %d controlli, %d sbagliati" % [_checks, _failures])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(1 if _failures > 0 else 0)


func _save_checks() -> void:
	var ochre: Texture2D = QUESTIONS.scarves[0].cloth
	var one: CollectionSystem = _open(true)
	_check(_scarf == null and _kept.is_empty() and _newest == null, "senza file le domande sono da fare")
	one.on_questions_answered(FERRET, ochre)
	_check(_kept == [FERRET] and _scarf == ochre, "risposto alle domande: il primo mostro e la sciarpa")
	_check(_lines.is_empty() and _newest == null, "il primo non si annuncia come preso")
	one = _open(true)
	_check(_kept == [FERRET] and _scarf == ochre, "chiuso e riaperto il gioco ci sono ancora")
	_check(SNAIL_ELITE.monster == SNAIL and SNAIL_ELITE.stage == 3, "la creatura del patto è allo stadio 3")
	one.on_pact_accepted(7, SNAIL_ELITE, null, 1)
	_check(_lines == [SNAIL], "una linea nuova si annuncia")
	_check(_kept == [FERRET, SNAIL] or _kept == [SNAIL, FERRET], "e si ha")
	_check(_kept == ROSTER.monsters.filter(func(data: MonsterData) -> bool: return data in [FERRET, SNAIL]), "nell'ordine della fila")
	one = _open(true)
	_check(_kept.has(SNAIL) and _newest == SNAIL, "è salvata subito, ed è quella nuova")
	var told: int = _told
	one.on_pact_accepted(8, SNAIL_ELITE, null, 1)
	_check(_lines.is_empty() and _told == told, "la stessa linea una seconda volta non dice niente")
	one.on_squad_chosen([FERRET] as Array[MonsterData])
	_check(_newest == SNAIL, "partendo con un altro resta nuova")
	one.on_squad_chosen([SNAIL] as Array[MonsterData])
	_check(_newest == null, "partendo con lei non lo è più")
	_open(true)
	_check(_newest == null and _kept.size() == 2, "nemmeno riaprendo il gioco")
	one.on_start_over_wanted()
	_check(_kept.is_empty() and _scarf == null, "da capo: niente mostri e niente sciarpa")
	_open(true)
	_check(_kept.is_empty() and _scarf == null, "nemmeno riaprendo il gioco")
	one = _open(true)
	one.on_questions_answered(SNAIL, QUESTIONS.alone_scarf.cloth)
	_open(true)
	_check(_scarf == QUESTIONS.alone_scarf.cloth, "anche la sciarpa nera si ricorda")


func _broken_checks() -> void:
	for words: String in ["ciao", "", "[1, 2]", "{\"linee\": 4, \"sciarpa\": [], \"nuova\": 1}"]:
		_write(FILE, words)
		_open(true)
		_check(_kept.is_empty() and _scarf == null, "un file rovinato vale come nessun file: '%s'" % words)
	_write(FILE, "{\"linee\": [\"mostro_che_non_esiste\", \"lumaca_felce\"], \"sciarpa\": \"scarf_ochre\", \"nuova\": \"mostro_che_non_esiste\"}")
	_open(true)
	_check(_kept == [SNAIL] and _scarf != null and _newest == null, "un mostro che non c'è più si salta")
	_write(FILE, "{\"linee\": [\"mostro_che_non_esiste\"], \"sciarpa\": \"scarf_ochre\"}")
	_open(true)
	_check(_kept.is_empty() and _scarf == null, "se non ne resta nessuno si rifanno le domande")
	# Il gioco si è chiuso mentre salvava.
	_write(FILE, "{\"linee\": [\"lumaca_felce\"], \"sciarpa\": \"scarf_ochre\"}")
	_write(FILE + ".nuovo", "{\"linee\": [\"lum")
	_open(true)
	_check(_kept == [SNAIL], "una scrittura lasciata a metà non rovina quella buona")
	# Il disco non si può scrivere.
	CollectionSystem.file = "user://cartella_che_non_c_e/collezione.json"
	var one: CollectionSystem = _open(true)
	one.on_questions_answered(FERRET, QUESTIONS.scarves[1].cloth)
	one.on_pact_accepted(1, SNAIL_ELITE, null, 1)
	_open(false)
	_check(_kept.size() == 2 and _scarf == QUESTIONS.scarves[1].cloth, "se non si può salvare vale finché il gioco è aperto")
	CollectionSystem.file = FILE


# Un nodo nuovo, come ricaricando la scena; from_disk = come riaprendo il gioco.
func _open(from_disk: bool) -> CollectionSystem:
	for old: Node in get_children():
		remove_child(old)
		old.queue_free()
	if from_disk:
		CollectionSystem.forget()
	var one: CollectionSystem = CollectionSystem.new()
	one.roster = ROSTER
	one.questions = QUESTIONS
	_kept = []
	_newest = null
	_scarf = null
	_lines = []
	one.collection_told.connect(func(kept: Array[MonsterData], newest: MonsterData, scarf: Texture2D) -> void:
		_told += 1
		_kept = kept
		_newest = newest
		_scarf = scarf)
	one.line_kept.connect(func(monster: MonsterData) -> void: _lines.append(monster))
	add_child(one)
	one.tell()
	return one


func _write(path: String, words: String) -> void:
	var out: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	out.store_string(words)
	out.close()


func _clean() -> void:
	for path: String in [FILE, FILE + ".nuovo"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func _check(ok: bool, what: String, told: String = "") -> void:
	_checks += 1
	if not ok:
		_failures += 1
	print("%s %s%s" % ["[ok]" if ok else "[NO]", what, "" if told.is_empty() else ": " + told])
