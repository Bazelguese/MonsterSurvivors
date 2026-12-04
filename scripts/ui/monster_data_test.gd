extends Control
## Scena di prova del passo 14, allargata col passo M1 del piano delle mosse:
## le 8 linee coi loro 3 stadi, statistiche, crescita, evoluzione e passive,
## e ora anche le mosse (firme, parti del corpo, gruppo d'inizio, lista a
## livello e lista da obiettivo), lette dai file di data/monsters/.
## Nel pannello Output: un "[ok]" o "[NO]" per controllo, l'elenco delle mosse
## che mancano ancora nel gioco, linea per linea, poi la riga finale
## "Dati dei mostri: tutto come previsto (N controlli)."
## Da riga di comando: -- --quit-at-end chiude la scena alla fine.

const ZONE_NAMES: PackedStringArray = ["Attorno", "Campo", "Perimetro"]
const STAT_NAMES: PackedStringArray = ["Potenza", "Vel. d'attacco", "Ricarica", "Area", "Portata", "Vel. di movimento"]
const FEAT_NAMES: PackedStringArray = ["", "colpo finale a un élite", "nemici sconfitti con una tecnica", "nemici risucchiati", "batterie piene", "nemici terrorizzati", "nemici corrotti sconfitti"]
const GESTURE_NAMES: PackedStringArray = ["nessuno", "colpo su un punto", "salto su un punto", "scatto in linea", "linea lunga", "cono", "onda attorno a sé", "colpo singolo forte", "area che resta", "pioggia", "catena", "risucchio", "trappola", "esca", "protezione del domatore", "potenziamento", "evocazione", "barriera"]
const PART_NAMES: PackedStringArray = ["nessuna", "morso", "artigli e zampe", "coda", "ali", "occhi", "corpo e guscio", "tentacoli e appendici"]
const PORTRAIT: float = 72.0

## Le firme di ogni linea come in docs/MOSTRI.md: nome, stadio (0 = il primo)
## e il file di oggi ("" = non c'è ancora). La regola: 2 per linea.
const EXPECTED_SIGNATURES: Dictionary = {
	"furetto_mascherato.tres": [["Riposte", 0, "scatto_in_difesa"], ["Flèche", 2, "balzo_fiammante"]],
	"medusa_ciclope.tres": [["Transfix", 0, "sguardo_paralizzante"], ["Maelstrom", 1, "gorgo"]],
	"talpa_geode.tres": [["Fault Line", 0, "colpo_d_artigli"], ["Undermine", 1, "trivella"]],
	"lumaca_felce.tres": [["Unfurl", 0, "srotolata"], ["Frond Fan", 2, "ventaglio_di_foglie"]],
	"colibri_vortice.tres": [["Wing Frenzy", 0, "frenesia_d_ali"], ["Heartpiercer", 1, "colpo_al_cuore"]],
	"lemure.tres": [["Blow a Fuse", 0, ""], ["Stormcatcher", 2, ""]],
	"tartaruga_cyborg.tres": [["Bear Trap", 0, "tagliola"], ["Clamp Down", 0, "azzannata"]],
	"tasso_occhi.tres": [["Third Eye", 0, "occhio_si_apre"], ["Ravage", 1, "artigliata"]],
}
## Le 18 tecniche di oggi che diventano mosse di catalogo, col nome nuovo
## (docs/MOSSE.md, sezione 7, e docs/PIANO_MOSSE.md, sezione 2).
const CATALOG_NAMES: Dictionary = {
	"scatto_fiammante": "Blaze Trail", "frustata_di_coda": "Tail Sweep", "bolla_sul_domatore": "Bubble Guard",
	"diluvio": "Downpour", "sasso_lanciato": "Boulder Toss", "pioggia_di_cristalli": "Crystal Shower",
	"campo_di_rovi": "Bramble Patch", "slancio": "Second Wind", "piuma_tagliente": "Feather Dart",
	"tempesta_di_aghi": "Needlestorm", "fulmine_mirato": "Skybolt", "lampo_a_catena": "Forked Lightning",
	"scintilla_a_tutti": "Quick Charge", "temporale": "Thunderhead", "carica_d_acciaio": "Battering Ram",
	"dominio_minerale": "Hedgehog", "morso_sul_corrotto": "Chomp", "raggio_dal_sottosuolo": "Grave Burst",
}
## Mosse di catalogo il cui file ha ancora l'elemento di prima: l'elemento del
## catalogo giusto, che il passo M2 scriverà nel file. Second Wind (lo Slancio)
## passa dalla Natura all'Aria; cambiarlo adesso cambierebbe il gioco (colore e
## serie dell'All-Out).
const PENDING_ELEMENT: Dictionary = {
	"res://data/techniques/slancio.tres": "res://data/types/air.tres",
}
## I conti del piano (docs/PIANO_MOSSE.md, sezione 2.2): mosse di catalogo
## diverse nelle liste delle 8 linee, quante ci sono già nel gioco.
const CATALOG_TOTAL: int = 74
const CATALOG_EXISTING: int = 18
const SIGNATURE_TOTAL: int = 16
const SIGNATURE_EXISTING: int = 14
const TECHNIQUES_DIR: String = "res://data/techniques/"

## Le 8 linee da mostrare, nell'ordine degli elementi.
@export var monsters: Array[MonsterData] = []

var _checks: int = 0
var _failures: PackedStringArray = PackedStringArray()
var _quit_at_end: bool = false

@onready var _list: VBoxContainer = %List


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--quit-at-end":
			_quit_at_end = true
	for data: MonsterData in monsters:
		_check_line(data)
		_check_moves(data)
		_list.add_child(_row(data))
	_check_all_lines()
	_check_elements()
	_print_missing()
	_finish()


# --- La linea (passo 14) --------------------------------------------------------

func _check_line(data: MonsterData) -> void:
	var who: String = _who(data)
	_check(who, "ha un elemento", data.primary_type != null, "")
	_check(who, "ha 3 stadi", data.stages.size() == 3, "%d" % data.stages.size())
	for k in data.stages.size():
		var stage: StageData = data.stages[k]
		_check(who, "stadio %d: nome e sprite" % (k + 1), not stage.display_name.is_empty() and stage.sprite != null, stage.display_name)
		_check(who, "stadio %d: 2 passive" % (k + 1), stage.passives.size() == 2, "%d" % stage.passives.size())
		_check(who, "stadio %d: evoluzione giusta" % (k + 1), (k == 0) == (stage.evolution == StageData.Evolution.NONE), "%d" % stage.evolution)
		# I campi vecchi restano: il gioco usa ancora le tecniche degli stadi (fino a M4).
		_check(who, "stadio %d: le tecniche di oggi ci sono ancora" % (k + 1), stage.techniques.size() == (2 if k == 0 else 1), "%d" % stage.techniques.size())


# --- Le mosse (passo M1) --------------------------------------------------------

func _check_moves(data: MonsterData) -> void:
	var who: String = _who(data)
	var elements: Array[TypeData] = data.elements()
	# Firme: 2, allo stadio di MOSTRI.md, coi file di oggi.
	var expected: Array = EXPECTED_SIGNATURES.get(data.resource_path.get_file(), [])
	_check(who, "la scheda delle firme è nella prova", not expected.is_empty(), data.resource_path.get_file())
	var signatures: Array[MoveEntry] = data.signatures_at(2)
	_check(who, "2 firme", signatures.size() == 2, ", ".join(_names(signatures)))
	for item: Array in expected:
		var stage: int = _signature_stage(data, item[0])
		_check(who, "%s arriva allo stadio %d" % [item[0], item[1] + 1], stage == item[1], "stadio %d" % (stage + 1))
		var entry: MoveEntry = _entry_named(signatures, item[0])
		if entry == null:
			continue
		var file: String = "" if entry.move == null else entry.move.resource_path.get_file().get_basename()
		_check(who, "%s: file di oggi %s" % [item[0], item[2] if item[2] != "" else "(non c'è ancora)"], file == item[2], file)
		if entry.move != null:
			_check(who, "%s è una firma, del suo elemento" % item[0], entry.move.move_kind == TechniqueData.MoveKind.SIGNATURE and elements.has(entry.move.type), "genere %d, %s" % [entry.move.move_kind, entry.move.type.display_name])
	# Parti del corpo: almeno una per stadio, una volta sola, dell'elemento del mostro.
	for k in data.stages.size():
		var parts: Array[BodyPartData] = data.body_parts_at(k)
		var seen: Array[int] = []
		var ok: bool = not parts.is_empty()
		for part: BodyPartData in parts:
			ok = ok and part.part != TechniqueData.BodyPart.NONE and not seen.has(part.part) and elements.has(part.type)
			seen.append(part.part)
		_check(who, "stadio %d: parti del corpo giuste" % (k + 1), ok, ", ".join(_part_names(parts)))
	# Gruppo d'inizio: 3-4 mosse, senza livello né obiettivo.
	_check(who, "gruppo d'inizio di 3-4 mosse", data.start_moves.size() >= 3 and data.start_moves.size() <= 4, ", ".join(_names(data.start_moves)))
	var plain: bool = true
	for entry: MoveEntry in data.start_moves:
		plain = plain and entry.level == 0 and entry.goal == MoveEntry.Goal.NONE
	_check(who, "il gruppo d'inizio non ha livelli né obiettivi", plain, "")
	# Lista a livello: livelli crescenti, senza obiettivi.
	var levels: PackedStringArray = PackedStringArray()
	var rising: bool = not data.level_moves.is_empty()
	var last: int = 0
	for entry: MoveEntry in data.level_moves:
		levels.append("%d %s" % [entry.level, entry.planned_name])
		rising = rising and entry.level > last and entry.goal == MoveEntry.Goal.NONE
		last = entry.level
	_check(who, "lista a livello coi livelli crescenti", rising, ", ".join(levels))
	# Lista da obiettivo: ognuna col suo obiettivo, quante volte e le parole.
	var goals: PackedStringArray = PackedStringArray()
	var complete: bool = not data.goal_moves.is_empty()
	for entry: MoveEntry in data.goal_moves:
		goals.append("%d %s → %s" % [entry.goal_count, entry.goal_text, entry.planned_name])
		complete = complete and entry.goal != MoveEntry.Goal.NONE and entry.goal_count > 0 and not entry.goal_text.is_empty() and entry.level == 0
	_check(who, "lista da obiettivo con obiettivo e conto", complete, "; ".join(goals))
	# Nessuna mossa due volte nella stessa linea.
	var all: Array[MoveEntry] = _learnable(data)
	all.append_array(signatures)
	var names: Array[String] = []
	var twice: PackedStringArray = PackedStringArray()
	for entry: MoveEntry in all:
		if names.has(entry.planned_name):
			twice.append(entry.planned_name)
		names.append(entry.planned_name)
	_check(who, "nessuna mossa due volte", twice.is_empty() and not names.has(""), ", ".join(twice))
	# Ogni mossa che c'è già è nel suo catalogo.
	for entry: MoveEntry in _learnable(data):
		if entry.move != null:
			_check_catalog(data, entry)


## Una mossa delle liste che c'è già: è di catalogo (non una firma), col nome
## nuovo giusto, dell'elemento giusto e con un gesto di quell'elemento; se è del
## corpo, di una parte che il mostro ha.
func _check_catalog(data: MonsterData, entry: MoveEntry) -> void:
	var who: String = "%s, %s" % [_who(data), entry.planned_name]
	var move: TechniqueData = entry.move
	var file: String = move.resource_path.get_file().get_basename()
	_check(who, "è la tecnica di oggi giusta (%s)" % file, CATALOG_NAMES.get(file, "") == entry.planned_name, CATALOG_NAMES.get(file, "non è di catalogo"))
	match move.move_kind:
		TechniqueData.MoveKind.ELEMENT:
			var element: TypeData = move.type
			var note: String = ""
			if PENDING_ELEMENT.has(move.resource_path):
				element = load(PENDING_ELEMENT[move.resource_path]) as TypeData
				if element != move.type:
					note = "; il file dice ancora %s, lo cambia M2" % move.type.display_name
			_check(who, "catalogo di un suo elemento (%s), gesto di quell'elemento (%s)" % [element.display_name, GESTURE_NAMES[move.gesture]], data.elements().has(element) and move.gesture != TechniqueData.Gesture.NONE and element.gestures.has(move.gesture) and move.body_part == TechniqueData.BodyPart.NONE, "gesti di %s: %s%s" % [element.display_name, _gesture_list(element), note])
		TechniqueData.MoveKind.BODY:
			var stage: int = _first_stage_with(data, move.body_part)
			var part_type: TypeData = null if stage == -1 else _part_at(data, stage, move.body_part).type
			_check(who, "catalogo del corpo (%s, gesto %s): il mostro ha la parte" % [PART_NAMES[move.body_part], GESTURE_NAMES[move.gesture]], move.body_part != TechniqueData.BodyPart.NONE and move.gesture != TechniqueData.Gesture.NONE and stage != -1 and data.elements().has(part_type), "dallo stadio %d, %s" % [stage + 1, part_type.display_name if part_type != null else "-"])
		_:
			_check(who, "è una mossa di catalogo", false, "genere %d" % move.move_kind)


# --- Tutte le linee insieme -----------------------------------------------------

func _check_all_lines() -> void:
	var owners: Dictionary = {}  # nome della firma -> linee
	var signature_files: Array[TechniqueData] = []
	var catalog: Dictionary = {}  # nome della mossa di catalogo -> c'è il file
	var listed_files: Array[TechniqueData] = []
	for data: MonsterData in monsters:
		for entry: MoveEntry in data.signatures_at(2):
			var lines: Array = owners.get(entry.planned_name, [])
			lines.append(_who(data))
			owners[entry.planned_name] = lines
			if entry.move != null:
				signature_files.append(entry.move)
				listed_files.append(entry.move)
		for entry: MoveEntry in _learnable(data):
			catalog[entry.planned_name] = catalog.get(entry.planned_name, false) or entry.move != null
			if entry.move != null:
				listed_files.append(entry.move)
	# Ogni firma è di una linea sola, e nessuna linea la impara dalle liste.
	for signature: String in owners:
		_check("Firme", "%s è di una linea sola" % signature, (owners[signature] as Array).size() == 1 and not catalog.has(signature), ", ".join(owners[signature]))
	var shared: PackedStringArray = PackedStringArray()
	for move: TechniqueData in signature_files:
		if signature_files.count(move) > 1:
			shared.append(move.resource_path.get_file())
	_check("Firme", "nessun file di firma in due linee", shared.is_empty(), ", ".join(shared))
	var existing_signatures: int = 0
	for entry: MoveEntry in _signatures_of_all():
		if entry.move != null:
			existing_signatures += 1
	_check("Firme", "%d firme in tutto, %d già nel gioco" % [SIGNATURE_TOTAL, SIGNATURE_EXISTING], owners.size() == SIGNATURE_TOTAL and existing_signatures == SIGNATURE_EXISTING, "%d, %d" % [owners.size(), existing_signatures])
	var existing: int = 0
	for name: String in catalog:
		if catalog[name]:
			existing += 1
	_check("Cataloghi", "%d mosse di catalogo diverse nelle liste, %d già nel gioco" % [CATALOG_TOTAL, CATALOG_EXISTING], catalog.size() == CATALOG_TOTAL and existing == CATALOG_EXISTING, "%d, %d" % [catalog.size(), existing])
	# Le 32 tecniche di oggi trovano tutte un posto, ognuna col suo genere.
	var files: PackedStringArray = PackedStringArray()
	for file: String in DirAccess.get_files_at(TECHNIQUES_DIR):
		if file.ends_with(".tres"):
			files.append(file)
	var orphans: PackedStringArray = PackedStringArray()
	for file: String in files:
		var move: TechniqueData = load(TECHNIQUES_DIR + file) as TechniqueData
		if move == null or move.move_kind == TechniqueData.MoveKind.NONE or not listed_files.has(move):
			orphans.append(file)
	_check("Tecniche di oggi", "tutte le %d hanno un genere e stanno in una linea" % files.size(), files.size() == SIGNATURE_EXISTING + CATALOG_EXISTING and orphans.is_empty(), ", ".join(orphans))


## I gesti degli 8 elementi (MOSSE.md, sezione 4): 6-8 per elemento, ogni gesto
## in almeno due elementi.
func _check_elements() -> void:
	var types: Array[TypeData] = []
	for data: MonsterData in monsters:
		for element: TypeData in data.elements():
			if not types.has(element):
				types.append(element)
	_check("Elementi", "8 elementi nelle linee", types.size() == 8, "%d" % types.size())
	var count: Array[int] = []
	count.resize(GESTURE_NAMES.size())
	for element: TypeData in types:
		var unique: bool = true
		for gesture: int in element.gestures:
			unique = unique and element.gestures.count(gesture) == 1 and gesture > 0 and gesture < GESTURE_NAMES.size()
			if gesture > 0 and gesture < GESTURE_NAMES.size():
				count[gesture] += 1
		_check("Elementi", "%s ha 6-8 gesti" % element.display_name, unique and element.gestures.size() >= 6 and element.gestures.size() <= 8, _gesture_list(element))
	var rare: PackedStringArray = PackedStringArray()
	for gesture: int in range(1, GESTURE_NAMES.size()):
		if count[gesture] < 2:
			rare.append("%s (%d)" % [GESTURE_NAMES[gesture], count[gesture]])
	_check("Elementi", "ogni gesto è in almeno due elementi", rare.is_empty(), ", ".join(rare))


# --- Cosa manca -----------------------------------------------------------------

func _print_missing() -> void:
	print("Mosse che mancano nel gioco, linea per linea:")
	var lines: int = 0
	var distinct: Array[String] = []
	var signatures: int = 0
	for data: MonsterData in monsters:
		var parts: PackedStringArray = PackedStringArray()
		var count: int = 0
		var groups: Array = [["firme", data.signatures_at(2)], ["gruppo d'inizio", data.start_moves], ["a livello", data.level_moves], ["da obiettivo", data.goal_moves]]
		for group: Array in groups:
			var missing: PackedStringArray = PackedStringArray()
			for entry: MoveEntry in group[1]:
				if entry.move != null:
					continue
				count += 1
				if not distinct.has(entry.planned_name):
					distinct.append(entry.planned_name)
					if group[0] == "firme":
						signatures += 1
				if entry.level > 0:
					missing.append("%s (livello %d)" % [entry.planned_name, entry.level])
				elif entry.goal != MoveEntry.Goal.NONE:
					missing.append("%s (%d %s)" % [entry.planned_name, entry.goal_count, entry.goal_text])
				else:
					missing.append(entry.planned_name)
			if not missing.is_empty():
				parts.append("%s: %s" % [group[0], ", ".join(missing)])
		lines += count
		print("  %s: %d. %s" % [_who(data), count, "; ".join(parts)])
	print("  In tutto: %d righe, %d mosse diverse (%d firme e %d di catalogo)." % [lines, distinct.size(), signatures, distinct.size() - signatures])
	_check("Cosa manca", "mancano le %d firme nuove e le %d mosse di catalogo del piano" % [SIGNATURE_TOTAL - SIGNATURE_EXISTING, CATALOG_TOTAL - CATALOG_EXISTING], signatures == SIGNATURE_TOTAL - SIGNATURE_EXISTING and distinct.size() - signatures == CATALOG_TOTAL - CATALOG_EXISTING, "%d e %d" % [signatures, distinct.size() - signatures])


func _finish() -> void:
	if _failures.is_empty():
		print("Dati dei mostri: tutto come previsto (%d controlli)." % _checks)
	else:
		print("Dati dei mostri: qualcosa non va (%d controlli su %d):" % [_failures.size(), _checks])
		for line: String in _failures:
			print("  - " + line)
			push_error(line)
	if _quit_at_end:
		get_tree().quit()


# --- Aiuti ----------------------------------------------------------------------

func _check(group: String, what: String, ok: bool, detail: String) -> void:
	_checks += 1
	print("  [%s] %s: %s (%s)" % ["ok" if ok else "NO", group, what, detail])
	if not ok:
		_failures.append("%s: %s (%s)" % [group, what, detail])


func _who(data: MonsterData) -> String:
	return data.name_at(0)


## Le mosse delle tre liste (gruppo d'inizio, a livello, da obiettivo).
func _learnable(data: MonsterData) -> Array[MoveEntry]:
	var list: Array[MoveEntry] = []
	list.append_array(data.start_moves)
	list.append_array(data.level_moves)
	list.append_array(data.goal_moves)
	return list


func _signatures_of_all() -> Array[MoveEntry]:
	var list: Array[MoveEntry] = []
	for data: MonsterData in monsters:
		list.append_array(data.signatures_at(2))
	return list


func _signature_stage(data: MonsterData, name: String) -> int:
	for k in data.stages.size():
		if _entry_named(data.stages[k].signatures, name) != null:
			return k
	return -1


func _entry_named(list: Array[MoveEntry], name: String) -> MoveEntry:
	for entry: MoveEntry in list:
		if entry.planned_name == name:
			return entry
	return null


func _first_stage_with(data: MonsterData, part: TechniqueData.BodyPart) -> int:
	for k in data.stages.size():
		if _part_at(data, k, part) != null:
			return k
	return -1


func _part_at(data: MonsterData, stage: int, part: TechniqueData.BodyPart) -> BodyPartData:
	for item: BodyPartData in data.body_parts_at(stage):
		if item.part == part:
			return item
	return null


func _names(list: Array[MoveEntry]) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for entry: MoveEntry in list:
		out.append(entry.planned_name)
	return out


func _part_names(parts: Array[BodyPartData]) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for part: BodyPartData in parts:
		out.append("%s (%s)" % [PART_NAMES[part.part], part.type.display_name if part.type != null else "?"])
	return out


func _gesture_list(element: TypeData) -> String:
	var out: PackedStringArray = PackedStringArray()
	for gesture: int in element.gestures:
		out.append(GESTURE_NAMES[gesture] if gesture >= 0 and gesture < GESTURE_NAMES.size() else "?")
	return ", ".join(out)


# --- Da guardare ----------------------------------------------------------------

func _row(data: MonsterData) -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	var info: VBoxContainer = VBoxContainer.new()
	info.custom_minimum_size.x = 330.0
	var color: Color = data.primary_type.color if data.primary_type != null else Color.WHITE
	info.add_child(_label("%s  ·  %s" % [data.primary_type.display_name if data.primary_type != null else "?", data.role], 18, color))
	info.add_child(_label("Zona: %s" % ZONE_NAMES[data.zone], 14, Color(1, 1, 1, 0.8)))
	var stats: PackedStringArray = PackedStringArray()
	for s in STAT_NAMES.size():
		stats.append("%s %d" % [STAT_NAMES[s], data.stat_value(s as MonsterData.Stat)])
	info.add_child(_label(" · ".join(stats), 13, Color(1, 1, 1, 0.8)))
	info.add_child(_label("Cresce in: %s e %s" % [STAT_NAMES[data.growth_main_a], STAT_NAMES[data.growth_main_b]], 13, Color(1, 1, 1, 0.8)))
	info.add_child(_label("Parti: %s" % ", ".join(_part_names(data.body_parts_at(2))), 13, Color(1, 1, 1, 0.8)))
	row.add_child(info)
	for k in data.stages.size():
		row.add_child(_stage_box(data.stages[k], k))
	row.add_child(_moves_box(data))
	return row


func _stage_box(stage: StageData, index: int) -> Control:
	var box: VBoxContainer = VBoxContainer.new()
	box.custom_minimum_size.x = 250.0
	if stage.sprite != null:
		var picture: TextureRect = TextureRect.new()
		picture.texture = stage.sprite
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		# Più grande a ogni stadio, in proporzione alla grandezza nel gioco.
		picture.custom_minimum_size = Vector2.ONE * PORTRAIT * stage.sprite_size / 1.6
		box.add_child(picture)
	box.add_child(_label("%d. %s" % [index + 1, stage.display_name], 18, Color.WHITE))
	box.add_child(_label(_evolution_text(stage), 12, Color(1, 0.9, 0.6)))
	for entry: MoveEntry in stage.signatures:
		box.add_child(_move_label("Firma: ", entry, ""))
	for passive: PassiveData in stage.passives:
		box.add_child(_label("• " + passive.display_name, 12, Color(1, 1, 1, 0.75)))
	return box


## Le liste di apprendimento: in grigio le mosse che non ci sono ancora.
func _moves_box(data: MonsterData) -> Control:
	var box: VBoxContainer = VBoxContainer.new()
	box.custom_minimum_size.x = 330.0
	box.add_child(_label("Gruppo d'inizio", 13, Color(1, 0.9, 0.6)))
	for entry: MoveEntry in data.start_moves:
		box.add_child(_move_label("• ", entry, ""))
	box.add_child(_label("A livello", 13, Color(1, 0.9, 0.6)))
	for entry: MoveEntry in data.level_moves:
		box.add_child(_move_label("%d  " % entry.level, entry, ""))
	box.add_child(_label("Da obiettivo", 13, Color(1, 0.9, 0.6)))
	for entry: MoveEntry in data.goal_moves:
		box.add_child(_move_label("• ", entry, "  (%d %s)" % [entry.goal_count, entry.goal_text]))
	return box


func _move_label(prefix: String, entry: MoveEntry, suffix: String) -> Label:
	if entry.move == null:
		return _label(prefix + entry.planned_name + suffix + "  — manca", 12, Color(1, 1, 1, 0.35))
	return _label(prefix + entry.planned_name + suffix, 12, entry.move.type.color.lightened(0.35))


func _evolution_text(stage: StageData) -> String:
	var fallback: String = "" if stage.fallback_level <= 0 else ", o al livello %d" % stage.fallback_level
	match stage.evolution:
		StageData.Evolution.LEVEL:
			return "Evolve al livello %d" % stage.evolution_level
		StageData.Evolution.FEAT:
			return "Evolve: %d %s%s" % [stage.evolution_count, FEAT_NAMES[stage.evolution_feat], fallback]
		StageData.Evolution.ITEMS:
			return "Evolve: %d %s%s" % [stage.evolution_count, stage.item_name, fallback]
		StageData.Evolution.ALL_OUT_AFTER_LEVEL:
			return "Evolve al primo All-Out dopo il livello %d" % stage.evolution_level
		_:
			return "Stadio di partenza"


func _label(text: String, size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label
