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
const FEAT_NAMES: PackedStringArray = ["", "colpo finale a un élite", "nemici sconfitti con una tecnica", "nemici risucchiati", "batterie piene", "nemici terrorizzati", "nemici corrotti sconfitti", "presagi messi", "élite comparso", "volte la riserva piena", "nemici caduti mentre bruciano vicino", "nemici presi da una mossa", "enigmi risolti", "guadagnati nella riserva", "volte spesa la riserva piena", "armature rotte", "nemici corrotti a sorriso largo", "semi piantati", "fiori spuntati", "pezzi staccati", "cure al domatore", "colpi col secondo occhio", "nemici indeboliti nel giardino", "secondi a collare aperto", "impronte prese", "mucchietti di cenere", "prede cadute", "nemici ingannati", "ingannati con Big Mouth", "tuffi in un banco da 15", "aculei piantati", "nemici con cinque aculei", "abbagliati con la luce accesa", "nemici abbagliati", "volte che finisce il fiato", "prede cadute con una mossa", "secondi a riserva piena", "trofei addosso", "bozzoli chiusi coi fili", "nemici chiusi con una mossa", "incontri vinti", "bolle scoppiate", "bolle colorate dai compagni", "sassi calciati", "calci da sei nemici", "morsi alla testa finta", "colpi di élite alla testa finta", "figli attaccati", "nemici trascinati a casa", "traversate", "vortici nati da un incrocio", "nemici presi dal filo", "élite agganciati", "nemici messi a nudo", "nemici forati", "nemici presi da una mossa uscita da un foro", "pezzi staccati", "nemici caduti da legati", "stati rubati", "soffi con tre stati su cinque nemici", "nemici messi nella campana", "campane riempite", "volte che la marea gira con 5 nemici dentro", "nemici ammucchiati", "piani costruiti", "castelli finiti", "teste su cui rimbalza", "file lunghe quanto si può", "passaggi della perla", "volte la perla a carica piena", "coppie scontrate", "volte tante coppie insieme", "nemici mangiati", "regali lasciati"]
const GESTURE_NAMES: PackedStringArray = ["nessuno", "colpo su un punto", "salto su un punto", "scatto in linea", "linea lunga", "cono", "onda attorno a sé", "colpo singolo forte", "area che resta", "pioggia", "catena", "risucchio", "trappola", "esca", "protezione del domatore", "potenziamento", "evocazione", "barriera"]
const PART_NAMES: PackedStringArray = ["nessuna", "morso", "artigli e zampe", "coda", "ali", "occhi", "corpo e guscio", "tentacoli e appendici", "corna e zanne", "voce", "becco", "pungiglione"]
const PORTRAIT: float = 72.0

## Le firme di ogni linea come in docs/MOSTRI.md: nome, stadio (0 = il primo)
## e il file in data/moves/ ("" = non c'è ancora). La regola: 2 per linea.
const EXPECTED_SIGNATURES: Dictionary = {
	"furetto_mascherato.tres": [["Riposte", 0, "signatures/riposte"], ["Flèche", 2, "signatures/fleche"]],
	"medusa_ciclope.tres": [["Transfix", 0, "signatures/transfix"], ["Maelstrom", 1, "signatures/maelstrom"]],
	"talpa_geode.tres": [["Fault Line", 0, "signatures/fault_line"], ["Undermine", 1, "signatures/undermine"]],
	"lumaca_felce.tres": [["Unfurl", 0, "signatures/unfurl"], ["Frond Fan", 2, "signatures/frond_fan"]],
	"colibri_vortice.tres": [["Wing Frenzy", 0, "signatures/wing_frenzy"], ["Heartpiercer", 1, "signatures/heartpiercer"]],
	"lemure.tres": [["Blow a Fuse", 0, "signatures/blow_a_fuse"], ["Stormcatcher", 2, "signatures/stormcatcher"]],
	"tartaruga_cyborg.tres": [["Bear Trap", 0, "signatures/bear_trap"], ["Clamp Down", 0, "signatures/clamp_down"]],
	"tasso_occhi.tres": [["Third Eye", 0, "signatures/third_eye"], ["Ravage", 1, "signatures/ravage"]],
	"falena.tres": [["Doomlight", 0, "signatures/doomlight"], ["Harbinger", 2, "signatures/harbinger"]],
	"scarabeo.tres": [["Heatseeker", 0, "signatures/heatseeker"], ["Fire Lily", 2, "signatures/fire_lily"]],
	"barracuda.tres": [["Coil Shot", 0, "signatures/coil_shot"], ["Tide Cannon", 2, "signatures/tide_cannon"]],
	"sfinge.tres": [["Gatekeeper", 0, "signatures/gatekeeper"], ["Khamsin", 2, "signatures/khamsin"]],
	"squalo.tres": [["Pile Driver", 0, "signatures/pile_driver"], ["Full Throttle", 2, "signatures/full_throttle"]],
	"lombrico.tres": [["Buried Bolt", 0, "signatures/buried_bolt"], ["Glass Quake", 2, "signatures/glass_quake"]],
	"coniglio.tres": [["Peekaboo", 0, "signatures/peekaboo"], ["Last Laugh", 2, "signatures/last_laugh"]],
	"leone.tres": [["Make a Wish", 1, "signatures/make_a_wish"], ["Lion’s Tooth", 2, "signatures/lions_tooth"]],
	"agnello.tres": [["Hothead", 0, "signatures/hothead"], ["Hardheaded", 2, "signatures/hardheaded"]],
	"scorpione.tres": [["Ballast Drop", 0, "signatures/ballast_drop"], ["Lodestone", 1, "signatures/lodestone"]],
	"pipistrello.tres": [["Talon Drop", 0, "signatures/talon_drop"], ["Grim Visage", 2, "signatures/grim_visage"]],
	"axolotl.tres": [["Spare Gill", 0, "signatures/spare_gill"], ["Gill Tide", 1, "signatures/gill_tide"]],
	"cavalluccio.tres": [["Snout Shot", 0, "signatures/snout_shot"], ["Drifting Garden", 1, "signatures/drifting_garden"]],
	"cervo.tres": [["Velvet Rub", 0, "signatures/velvet_rub"], ["Shedding Bolt", 1, "signatures/shedding_bolt"]],
	"scoiattolo.tres": [["Hair Trigger", 0, "signatures/hair_trigger"], ["Updraft Glide", 1, "signatures/updraft_glide"]],
	"clamidosauro.tres": [["Frill Fright", 0, "signatures/frill_fright"], ["Corona Dash", 2, "signatures/corona_dash"]],
	"elefante.tres": [["Clay Cast", 0, "signatures/clay_cast"], ["Memory Lane", 2, "signatures/memory_lane"]],
	"pescepalla.tres": [["Puff Up", 0, "signatures/puff_up"], ["Hot Air", 1, "signatures/hot_air"]],
	"upupa.tres": [["Rekindle", 0, "signatures/rekindle"], ["Full Bloom", 2, "signatures/full_bloom"]],
	"formica.tres": [["Follow the Leader", 0, "signatures/follow_the_leader"], ["Crunch Time", 2, "signatures/crunch_time"]],
	"cuculo.tres": [["Big Mouth", 0, "signatures/big_mouth"], ["Empty Nest", 2, "signatures/empty_nest"]],
	"martin.tres": [["Deep Dive", 0, "signatures/deep_dive"], ["Hall of Mirrors", 2, "signatures/hall_of_mirrors"]],
	"istrice.tres": [["Pins and Needles", 0, "signatures/pins_and_needles"], ["Bolt from the Blue", 2, "signatures/bolt_from_the_blue"]],
	"lucciola.tres": [["Spotlight", 0, "signatures/spotlight"], ["Lights Out", 2, "signatures/lights_out"]],
	"ghepardo.tres": [["Hot Pursuit", 0, "signatures/hot_pursuit"], ["Burnout", 2, "signatures/burnout"]],
	"rana.tres": [["Deep Breath", 0, "signatures/deep_breath"], ["Eye of the Storm", 2, "signatures/eye_of_the_storm"]],
	"gipeto.tres": [["Bone to Pick", 0, "signatures/bone_to_pick"], ["Bare Bones", 2, "signatures/bare_bones"]],
	"bruco.tres": [["All Wrapped Up", 0, "signatures/all_wrapped_up"], ["Cutting Edge", 2, "signatures/cutting_edge"]],
	"grillo.tres": [["Ringside", 0, "signatures/ringside"], ["Face the Music", 2, "signatures/face_the_music"]],
	"canocchia.tres": [["Punch-Drunk", 0, "signatures/punch_drunk"], ["Burst Your Bubble", 2, "signatures/burst_your_bubble"]],
	"casuario.tres": [["Break New Ground", 0, "signatures/break_new_ground"], ["No Stone Unturned", 2, "signatures/no_stone_unturned"]],
	"diavolo.tres": [["Thorn in the Side", 0, "signatures/thorn_in_the_side"], ["Heads or Tails", 2, "signatures/heads_or_tails"]],
	"cactus.tres": [["Family Ties", 0, "signatures/family_ties"], ["Chip off the Old Block", 2, "signatures/chip_off_the_old_block"]],
	"calamaro.tres": [["Fly-by-Night", 0, "signatures/fly_by_night"], ["Perfect Storm", 2, "signatures/perfect_storm"]],
	"rana_pescatrice.tres": [["Hook, Line and Sinker", 0, "signatures/hook_line_and_sinker"], ["Bigger Fish to Fry", 2, "signatures/bigger_fish_to_fry"]],
	"chitone.tres": [["Scratch the Surface", 0, "signatures/scratch_the_surface"], ["Get the Ball Rolling", 2, "signatures/get_the_ball_rolling"]],
	"vespa.tres": [["Lead by the Nose", 0, "signatures/lead_by_the_nose"], ["Straight to the Point", 2, "signatures/straight_to_the_point"]],
	"planaria.tres": [["Joined at the Hip", 0, "signatures/joined_at_the_hip"], ["Off with Her Head", 2, "signatures/off_with_her_head"]],
	"fregata.tres": [["Daylight Robbery", 0, "signatures/daylight_robbery"], ["Cough It Up", 2, "signatures/cough_it_up"]],
	"ragno.tres": [["In over Your Head", 0, "signatures/in_over_your_head"], ["Take the Plunge", 2, "signatures/take_the_plunge"]],
	"megattera.tres": [["Turn the Tide", 0, "signatures/turn_the_tide"], ["Swallow Whole", 2, "signatures/swallow_whole"]],
	"granchio.tres": [["A Line in the Sand", 0, "signatures/a_line_in_the_sand"], ["Castles in the Air", 2, "signatures/castles_in_the_air"]],
	"ratto_canguro.tres": [["Bite the Dust", 0, "signatures/bite_the_dust"], ["By Leaps and Bounds", 2, "signatures/by_leaps_and_bounds"]],
	"geco.tres": [["High Five", 0, "signatures/high_five"], ["Opposites Attract", 2, "signatures/opposites_attract"]],
	"stella_canestro.tres": [["With Open Arms", 0, "signatures/with_open_arms"], ["Bite Off More Than You Can Chew", 2, "signatures/bite_off_more_than_you_can_chew"]],
	"serpente.tres": [["Pearls Before Swine", 0, "signatures/pearls_before_swine"], ["Come Full Circle", 2, "signatures/come_full_circle"]],
}
## Le mosse stanno in data/moves/: le firme in signatures/, il catalogo di un
## elemento nella cartella col nome del suo file in data/types/ (fire/...),
## il catalogo del corpo in body/, le tecniche di prova in test/.
const MOVES_DIR: String = "res://data/moves/"
const SIGNATURES_FOLDER: String = "signatures"
const BODY_FOLDER: String = "body"
const TEST_FOLDER: String = "test"
## I conti del piano (docs/PIANO_MOSSE.md, sezione 2.2): mosse di catalogo
## diverse nelle liste delle linee, quante ci sono già nel gioco.
const CATALOG_TOTAL: int = 98
const CATALOG_EXISTING: int = 98
## Mosse che dal passo N7 nessuna linea impara: aspettano i mostri che verranno (la carica con la baionetta è arrivata con lo squalo).
const WAITING: Array[String] = []
## Morbidi dappertutto, almeno all'inizio: niente che morda, graffi o sbatta.
const SOFT: PackedStringArray = ["rana.tres", "bruco.tres", "planaria.tres"]
const SIGNATURE_TOTAL: int = 108
const SIGNATURE_EXISTING: int = 108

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
	# Le passive (docs/PIANO_PASSIVE.md): tre diverse, con le due frasi e il loro effetto.
	var passives: Array[PassiveData] = data.all_passives()
	_check(who, "2 passive normali e una nascosta", data.passives.size() == 2 and data.hidden_passive != null and passives.size() == 3, "%d" % passives.size())
	for k in passives.size():
		var passive: PassiveData = passives[k]
		_check(who, "passiva %d: diversa dalle altre, con effetto e frasi per partita e duello" % (k + 1), passives.find(passive) == k and passive.effect != PassiveData.Effect.NONE and not passive.display_name.is_empty() and not passive.description.is_empty() and not passive.duel_text.is_empty(), passive.display_name)
	for k in data.stages.size():
		var stage: StageData = data.stages[k]
		_check(who, "stadio %d: nome e sprite" % (k + 1), not stage.display_name.is_empty() and stage.sprite != null, stage.display_name)
		_check(who, "stadio %d: evoluzione giusta" % (k + 1), (k == 0) == (stage.evolution == StageData.Evolution.NONE), "%d" % stage.evolution)
		# Dal passo M4 lo stadio non ha più tecniche fisse: porta solo le firme.
		_check(who, "stadio %d: niente più tecniche fisse dello stadio" % (k + 1), not "techniques" in stage, "")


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
		var file: String = "" if entry.move == null else _move_file(entry.move)
		_check(who, "%s: file %s" % [item[0], item[2] if item[2] != "" else "(non c'è ancora)"], file == item[2], file)
		if entry.move != null:
			_check(who, "%s è una firma, del suo elemento, col nome inglese nel file" % item[0], entry.move.move_kind == TechniqueData.MoveKind.SIGNATURE and elements.has(entry.move.type) and entry.move.display_name == item[0], "genere %d, %s, \"%s\"" % [entry.move.move_kind, entry.move.type.display_name, entry.move.display_name])
	# Parti del corpo: almeno una per stadio, una volta sola, dell'elemento del mostro.
	for k in data.stages.size():
		var parts: Array[BodyPartData] = data.body_parts_at(k)
		var seen: Array[int] = []
		var ok: bool = not parts.is_empty() or SOFT.has(data.resource_path.get_file())
		for part: BodyPartData in parts:
			ok = ok and part.part != TechniqueData.BodyPart.NONE and not seen.has(part.part) and elements.has(part.type)
			seen.append(part.part)
		_check(who, "stadio %d: parti del corpo giuste" % (k + 1), ok, ", ".join(_part_names(parts)))
	# Gruppo d'inizio: 2-4 mosse, senza livello né obiettivo (il coniglio ne ha due, più la firma).
	_check(who, "gruppo d'inizio di 2-4 mosse", data.start_moves.size() >= 2 and data.start_moves.size() <= 4, ", ".join(_names(data.start_moves)))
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


## Una mossa delle liste che c'è già: è di catalogo (non una firma), il file ha
## il nome inglese della riga e sta nella cartella del suo catalogo, è
## dell'elemento giusto e con un gesto di quell'elemento; se è del corpo, di
## una parte che il mostro ha, e in mano a lui prende l'elemento della parte.
func _check_catalog(data: MonsterData, entry: MoveEntry) -> void:
	var who: String = "%s, %s" % [_who(data), entry.planned_name]
	var move: TechniqueData = entry.move
	var file: String = _move_file(move)
	_check(who, "il file (%s) ha il nome della riga" % file, move.display_name == entry.planned_name, "\"%s\"" % move.display_name)
	match move.move_kind:
		TechniqueData.MoveKind.ELEMENT:
			var element: TypeData = move.type
			var folder: String = element.resource_path.get_file().get_basename() if element != null else "?"
			_check(who, "nella cartella del catalogo dell'elemento (%s/)" % folder, file.get_base_dir() == folder, file)
			_check(who, "catalogo di un suo elemento (%s), gesto di quell'elemento (%s)" % [element.display_name, GESTURE_NAMES[move.gesture]], data.elements().has(element) and move.gesture != TechniqueData.Gesture.NONE and element.gestures.has(move.gesture) and move.body_part == TechniqueData.BodyPart.NONE, "gesti di %s: %s" % [element.display_name, _gesture_list(element)])
		TechniqueData.MoveKind.BODY:
			_check(who, "nella cartella del catalogo del corpo (%s/)" % BODY_FOLDER, file.get_base_dir() == BODY_FOLDER, file)
			# Qualche mossa si accontenta di un'altra parte (Hit and Run: zampe o ali).
			var part_kind: TechniqueData.BodyPart = move.body_part
			if move.other_body_part != TechniqueData.BodyPart.NONE and _first_stage_with(data, part_kind) == -1:
				part_kind = move.other_body_part
			var stage: int = _first_stage_with(data, part_kind)
			var part_type: TypeData = null if stage == -1 else _part_at(data, stage, part_kind).type
			_check(who, "catalogo del corpo (%s, gesto %s): il mostro ha la parte" % [PART_NAMES[part_kind], GESTURE_NAMES[move.gesture]], move.body_part != TechniqueData.BodyPart.NONE and move.gesture != TechniqueData.Gesture.NONE and stage != -1 and data.elements().has(part_type), "dallo stadio %d, %s" % [stage + 1, part_type.display_name if part_type != null else "-"])
			# L'elemento viene dalla parte del corpo, a ogni stadio in cui c'è.
			var follows: bool = stage != -1
			var seen: PackedStringArray = PackedStringArray()
			for k: int in range(maxi(stage, 0), data.stages.size()):
				var part: BodyPartData = _part_at(data, k, part_kind)
				if part == null:
					continue
				var element: TypeData = move.element_in(data, k)
				follows = follows and element == part.type
				seen.append("stadio %d: %s" % [k + 1, element.display_name if element != null else "-"])
			_check(who, "in mano al mostro ha l'elemento della parte (%s)" % (part_type.display_name if part_type != null else "-"), follows, ", ".join(seen))
			# La riga che la descrive nelle proposte, nelle carte e nelle
			# scelte (prima di essere in campo) dice lo stato della parte, non
			# quello del file (passo M35: Tail Sweep del lemure diceva "brucia").
			if part_type != null and move.leaves_element_state:
				var parts: PackedStringArray = TechniqueInfo.describe(move, part_type).split(" · ")
				var want: String = TechniqueInfo.STATE_WORDS.get(part_type.element_state, "")
				var file_word: String = TechniqueInfo.STATE_WORDS.get(move.element_state(), "")
				var said_right: bool = want == "" or parts.has(want)
				if file_word != want and file_word != "":
					said_right = said_right and not parts.has(file_word)
				_check(who, "la descrizione dice lo stato della parte (%s)" % (want if want != "" else "nessuno"), said_right, " · ".join(parts))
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
		# Le mosse comuni sono di tutti: non stanno nelle liste delle linee.
		for entry: MoveEntry in data.common_moves.entries:
			if not listed_files.has(entry.move):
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
	# Le 32 tecniche di oggi, ora mosse in data/moves/, trovano tutte un posto,
	# ognuna col suo genere e (le firme) nella cartella delle firme.
	var files: PackedStringArray = _move_files("")
	var orphans: PackedStringArray = PackedStringArray()
	# Le mosse nuove (passo M3 e dopo) possono avere il file prima che le
	# righe dei mostri lo nominino: vanno bene se c'è una riga di catalogo
	# col loro nome ancora senza file ("pronte, da collegare").
	var ready: PackedStringArray = PackedStringArray()
	for file: String in files:
		var move: TechniqueData = load(MOVES_DIR + file) as TechniqueData
		if move != null and move.move_kind != TechniqueData.MoveKind.NONE and move.move_kind != TechniqueData.MoveKind.SIGNATURE and not listed_files.has(move) and catalog.has(move.display_name) and not catalog[move.display_name]:
			ready.append(file)
			continue
		if WAITING.has(file) and not listed_files.has(move):
			continue
		if move == null or move.move_kind == TechniqueData.MoveKind.NONE or not listed_files.has(move):
			orphans.append(file)
			continue
		var signature_folder: bool = file.get_base_dir() == SIGNATURES_FOLDER
		if signature_folder != (move.move_kind == TechniqueData.MoveKind.SIGNATURE):
			orphans.append(file + " (cartella)")
	_check("Mosse di oggi", "tutte le %d hanno un genere e stanno in una linea (o sono pronte per una riga)" % files.size(), files.size() == SIGNATURE_EXISTING + CATALOG_EXISTING + monsters[0].common_moves.entries.size() + ready.size() + WAITING.size() and orphans.is_empty(), ", ".join(orphans))
	if not ready.is_empty():
		print("Mosse col file ma non ancora nelle righe dei mostri (%d): %s" % [ready.size(), ", ".join(ready)])
	# Nessuna mossa ha più il nome italiano di prima: ogni file ha il nome
	# inglese della sua riga, in tutte le linee.
	var unnamed: PackedStringArray = PackedStringArray()
	for data: MonsterData in monsters:
		var entries: Array[MoveEntry] = _learnable(data)
		entries.append_array(data.signatures_at(2))
		for entry: MoveEntry in entries:
			if entry.move != null and entry.move.display_name != entry.planned_name:
				unnamed.append("%s/%s" % [entry.move.display_name, entry.planned_name])
	_check("Mosse di oggi", "ogni file ha il nome inglese della sua riga", unnamed.is_empty(), ", ".join(unnamed))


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


# Il file di una mossa dentro data/moves/, senza estensione (per esempio
# "fire/blaze_trail").
func _move_file(move: TechniqueData) -> String:
	return move.resource_path.trim_prefix(MOVES_DIR).get_basename()


# I file .tres delle mosse sotto data/moves/folder (anche nelle sottocartelle),
# senza le tecniche di prova; il percorso è relativo a data/moves/.
func _move_files(folder: String) -> PackedStringArray:
	var files: PackedStringArray = PackedStringArray()
	var path: String = MOVES_DIR + folder
	for file: String in DirAccess.get_files_at(path):
		if file.ends_with(".tres"):
			files.append(folder.path_join(file) if folder != "" else file)
	for sub: String in DirAccess.get_directories_at(path):
		var inner: String = folder.path_join(sub) if folder != "" else sub
		if inner != TEST_FOLDER:
			files.append_array(_move_files(inner))
	return files


# --- Cosa manca -----------------------------------------------------------------

func _print_missing() -> void:
	print("Mosse che mancano nel gioco, linea per linea:")
	var lines: int = 0
	var distinct: Array[String] = []
	var signatures: int = 0
	for data: MonsterData in monsters:
		var parts: PackedStringArray = PackedStringArray()
		var count: int = 0
		var groups: Array = [["firme", data.signatures_at(2)], ["gruppo d'inizio", data.start_moves], ["a livello", data.level_moves], ["da obiettivo", data.goal_moves], ["a stadio", data.stage_moves]]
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


## Le mosse delle liste (gruppo d'inizio, a livello, da obiettivo, a stadio).
func _learnable(data: MonsterData) -> Array[MoveEntry]:
	var list: Array[MoveEntry] = []
	list.append_array(data.start_moves)
	list.append_array(data.level_moves)
	list.append_array(data.goal_moves)
	list.append_array(data.stage_moves)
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
	info.add_child(_label("Cresce in: %s e %s" % [MonsterData.STAT_NAMES[data.growth_main_a], MonsterData.STAT_NAMES[data.growth_main_b]], 13, Color(1, 1, 1, 0.8)))
	info.add_child(_label("Parti: %s" % ", ".join(_part_names(data.body_parts_at(2))), 13, Color(1, 1, 1, 0.8)))
	for passive: PassiveData in data.all_passives():
		info.add_child(_label("Passiva: %s%s" % [passive.display_name, " (nascosta)" if passive == data.hidden_passive else ""], 13, Color(1, 1, 1, 0.8)))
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
