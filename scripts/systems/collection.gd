class_name CollectionSystem
extends Node
## La collezione: le linee prese col patto e la sciarpa delle domande, che restano da una partita
## all'altra (docs/superpowers/specs/2026-12-27-collezione-e-domande-design.md, sezioni 5 e 6). Resta la
## linea, non la forza. Si salva appena il patto è stretto; un file che manca o è rovinato vale come la
## prima volta. Per ora c'è solo nella prova "partire da soli" (scenes/moor_solo.tscn).

## Tutto quello che c'è: le linee nell'ordine della fila, l'ultima presa con cui non si è ancora partiti
## (null = nessuna) e la sciarpa (null = le domande sono da fare). All'avvio e a ogni cambio.
signal collection_told(kept: Array[MonsterData], newest: MonsterData, scarf: Texture2D)
## Una linea che prima non c'era.
signal line_kept(monster: MonsterData)

const LINES: String = "linee"
const SCARF: String = "sciarpa"
const NEWEST: String = "nuova"
## Si scrive qui e poi si cambia nome: se il gioco si chiude a metà, il file di prima resta buono.
const HALFWAY: String = ".nuovo"

## Dove si salva. Le prove lo cambiano prima che la scena sia pronta: la collezione vera non si tocca.
static var file: String = "user://collezione.json"

# Letta dal disco una volta sola: ricaricando la scena vale questa, anche se il disco non si può scrivere.
# Mostri e sciarpe col nome del loro file.
static var _lines: PackedStringArray = PackedStringArray()
static var _scarf: String = ""
static var _newest: String = ""
static var _is_read: bool = false

@export var roster: RosterData
@export var questions: QuestionsConfig


func _ready() -> void:
	if not _is_read:
		_load()
	# Quando la scena è pronta tutta, così ascoltano anche i nodi che vengono dopo.
	tell.call_deferred()


## Dimentica quello che si è letto, come chiudendo il gioco (per le prove). Il file resta.
static func forget() -> void:
	_is_read = false


func tell() -> void:
	var kept: Array[MonsterData] = roster.monsters.filter(func(data: MonsterData) -> bool: return _lines.has(_name_of(data)))
	var newest: MonsterData = null
	for data: MonsterData in kept:
		if _name_of(data) == _newest:
			newest = data
	collection_told.emit(kept, newest, _cloth() if not kept.is_empty() else null)


## Da collegare al segnale answered delle domande.
func on_questions_answered(first: MonsterData, scarf: Texture2D) -> void:
	if not _lines.has(_name_of(first)):
		_lines.append(_name_of(first))
	_scarf = _name_of(scarf)
	_save()
	tell()


## Da collegare al segnale pact_accepted del patto.
func on_pact_accepted(_elite_id: int, kind: EnemyData, _offer: PactOfferData, _slot: int) -> void:
	if kind == null or kind.monster == null or _lines.has(_name_of(kind.monster)):
		return
	_lines.append(_name_of(kind.monster))
	_newest = _name_of(kind.monster)
	_save()
	tell()
	line_kept.emit(kind.monster)


## Da collegare al segnale squad_chosen: chi parte non è più nuovo.
func on_squad_chosen(monsters: Array[MonsterData]) -> void:
	if _newest == "" or not monsters.any(func(data: MonsterData) -> bool: return _name_of(data) == _newest):
		return
	_newest = ""
	_save()
	tell()


## Comando di prova: via tutto, si torna alle domande.
func on_start_over_wanted() -> void:
	_lines = PackedStringArray()
	_scarf = ""
	_newest = ""
	_save()
	tell()


func _cloth() -> Texture2D:
	for one: ScarfColorData in questions.scarves + [questions.alone_scarf]:
		if one != null and _name_of(one.cloth) == _scarf:
			return one.cloth
	return null


static func _name_of(thing: Resource) -> String:
	return thing.resource_path.get_file().get_basename() if thing != null else ""


# --- Il file -------------------------------------------------------------------------------

func _load() -> void:
	_is_read = true
	_lines = PackedStringArray()
	_scarf = ""
	_newest = ""
	# Se il gioco si è chiuso proprio mentre si cambiava il file, quello nuovo è ancora accanto.
	var from: String = file if FileAccess.file_exists(file) else file + HALFWAY
	if not FileAccess.file_exists(from):
		return
	# Non con ConfigFile: un file rovinato lì scrive un errore del motore.
	var reader: JSON = JSON.new()
	if reader.parse(FileAccess.get_file_as_string(from)) != OK or not reader.data is Dictionary:
		return
	var saved: Dictionary = reader.data
	if saved.get(LINES) is Array:
		for line: Variant in saved[LINES]:
			if line is String and not _lines.has(line):
				_lines.append(line)
	if saved.get(SCARF) is String:
		_scarf = saved[SCARF]
	if saved.get(NEWEST) is String:
		_newest = saved[NEWEST]


func _save() -> void:
	var out: FileAccess = FileAccess.open(file + HALFWAY, FileAccess.WRITE)
	var is_written: bool = false
	if out != null:
		is_written = out.store_string(JSON.stringify({LINES: Array(_lines), SCARF: _scarf, NEWEST: _newest}, "\t"))
		out.close()
	if not is_written or DirAccess.rename_absolute(file + HALFWAY, file) != OK:
		push_warning("La collezione non si salva in %s: vale finché il gioco è aperto" % file)
