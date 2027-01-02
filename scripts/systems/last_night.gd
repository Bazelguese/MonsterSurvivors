class_name LastNight
extends RefCounted
## Cosa resta di una partita persa nella brughiera: chi c'era in campo, com'era vestito il domatore e dove è
## caduto. Nella partita dopo torna (evento "La notte scorsa": ZonesHaunt). Una sconfitta nuova prende il posto
## della vecchia; vinta una partita, o battuto l'evento, si cancella. Un file che manca o è rovinato = nessuno.

## Uno dei suoi mostri: il nome del suo file, e a che stadio era (0 = il primo).
class Member:
	var line: String = ""
	var stage: int = 0


class Night:
	var members: Array[Member] = []
	var families: Array[StringName] = []
	var scarf: String = ""
	var tamer_class: String = ""
	## Dove lo presero ("alla Fonte calda"; vuoto = non si sa).
	var where: String = ""


const MEMBERS: String = "mostri"
const LINE: String = "linea"
const STAGE: String = "stadio"
const FAMILIES: String = "vestiti"
const SCARF: String = "sciarpa"
const CLASS: String = "classe"
const WHERE: String = "dove"
## Si scrive qui e poi si cambia nome: se il gioco si chiude a metà, il file di prima resta buono.
const HALFWAY: String = ".nuovo"
const MOST: int = 4

## Dove si salva. Le prove lo cambiano (LastNightSandbox): la notte vera non si tocca.
static var file: String = "user://notte_scorsa.json"
## Le prove che ne parlano: vale anche se il gioco è dentro un'altra scena.
static var on_trial: bool = false


## Se questa è una partita vera. Una scena di prova che contiene il gioco non legge e non scrive niente.
static func counts(game: Node) -> bool:
	return on_trial or (game.is_inside_tree() and (game.owner == game.get_tree().current_scene or game == game.get_tree().current_scene))


## Com'è finita: persa si ricorda, vinta si dimentica.
static func settle(story: RunStory) -> void:
	if story.won:
		forget()
	else:
		keep(story)


static func keep(story: RunStory) -> void:
	var members: Array = []
	for member: RunStory.Member in story.squad.slice(0, mini(story.fielded, MOST)):
		members.append({LINE: name_of(member.monster), STAGE: member.stage})
	if members.is_empty():
		return
	var look: TamerLook = story.look if story.look != null else TamerLook.new()
	_write({MEMBERS: members, FAMILIES: look.families.map(func(one: StringName) -> String: return String(one)),
			SCARF: look.own_scarf.resource_path if look.own_scarf != null else "",
			CLASS: story.tamer_class.resource_path if story.tamer_class != null else "", WHERE: story.fell_at})


static func forget() -> void:
	for path: String in [file, file + HALFWAY]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


## Chi aspetta (null = nessuno). Legge solo il file: se quei mostri ci sono ancora lo guarda chi li usa.
static func read() -> Night:
	var from: String = file if FileAccess.file_exists(file) else file + HALFWAY
	if not FileAccess.file_exists(from):
		return null
	# Non con ConfigFile: un file rovinato lì scrive un errore del motore.
	var reader: JSON = JSON.new()
	if reader.parse(FileAccess.get_file_as_string(from)) != OK or not reader.data is Dictionary:
		return null
	var saved: Dictionary = reader.data
	if not saved.get(MEMBERS) is Array:
		return null
	var night: Night = Night.new()
	for one: Variant in (saved[MEMBERS] as Array).slice(0, MOST):
		if not one is Dictionary or not one.get(LINE) is String:
			return null
		var member: Member = Member.new()
		member.line = one[LINE]
		member.stage = clampi(int(one.get(STAGE)), 0, 2) if one.get(STAGE) is float else 0
		night.members.append(member)
	if night.members.is_empty():
		return null
	if saved.get(FAMILIES) is Array:
		for family: Variant in saved[FAMILIES]:
			night.families.append(StringName(family) if family is String else &"")
	night.scarf = saved[SCARF] if saved.get(SCARF) is String else ""
	night.tamer_class = saved[CLASS] if saved.get(CLASS) is String else ""
	night.where = saved[WHERE] if saved.get(WHERE) is String else ""
	return night


## Chi erano, fra gli élite di questa mappa (uno per linea). Vuoto se anche uno solo non c'è più.
static func kinds_of(night: Night, guardians: Array[EnemyData]) -> Array[EnemyData]:
	var found: Array[EnemyData] = []
	for member: Member in night.members if night != null else ([] as Array[Member]):
		for kind: EnemyData in guardians:
			if kind.monster != null and name_of(kind.monster) == member.line:
				found.append(kind)
				break
	return found if night != null and found.size() == night.members.size() else ([] as Array[EnemyData])


## Com'era vestito. Un pezzo che non c'è più è quello della classe.
static func look_of(night: Night, wardrobe: GearWardrobeData) -> TamerLook:
	var look: TamerLook = TamerLook.new()
	for slot: int in mini(night.families.size(), look.families.size()):
		if night.families[slot] != &"" and wardrobe.pieces.any(func(piece: GearPieceData) -> bool: return piece.slot == slot and piece.family == night.families[slot]):
			look.families[slot] = night.families[slot]
	look.own_scarf = _saved(night.scarf) as Texture2D
	return look


static func class_of(night: Night) -> ClassData:
	return _saved(night.tamer_class) as ClassData


static func name_of(thing: Resource) -> String:
	return thing.resource_path.get_file().get_basename() if thing != null else ""


static func _saved(path: String) -> Resource:
	return load(path) if path.begins_with("res://") and ResourceLoader.exists(path) else null


static func _write(what: Dictionary) -> void:
	var out: FileAccess = FileAccess.open(file + HALFWAY, FileAccess.WRITE)
	var is_written: bool = false
	if out != null:
		is_written = out.store_string(JSON.stringify(what, "\t"))
		out.close()
	if not is_written or DirAccess.rename_absolute(file + HALFWAY, file) != OK:
		push_warning("La notte scorsa non si salva in %s" % file)
