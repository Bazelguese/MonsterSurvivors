extends Control
## Prova del passo L1 dei colpi legati: i dati. I 12 caratteri, le 9 gemme, i
## numeri di data/config/links.tres e il carattere di ognuna delle 90 mosse.
## Dal passo L9 anche: nella partita vera sono accesi in tutti i nodi.
## Opzioni dopo "--":
##   --quit-at-end   si chiude da sola dopo i controlli (codice 1 se qualcosa non va)

const CONFIG_PATH: String = "res://data/config/links.tres"
const GAME: PackedScene = preload("res://scenes/main.tscn")
const ALTERATIONS: MoveAlterationsConfig = preload("res://data/config/move_alterations.tres")
const MOVE_FOLDERS: Array[String] = ["signatures", "fire", "water", "earth", "nature", "air", "lightning", "metal", "corruption", "body", "common"]
const MONSTERS: Array[String] = [
	"res://data/monsters/furetto_mascherato.tres",
	"res://data/monsters/medusa_ciclope.tres",
	"res://data/monsters/talpa_geode.tres",
	"res://data/monsters/lumaca_felce.tres",
	"res://data/monsters/colibri_vortice.tres",
	"res://data/monsters/lemure.tres",
	"res://data/monsters/tartaruga_cyborg.tres",
	"res://data/monsters/tasso_occhi.tres",
]
## Quante mosse hanno ogni carattere (progetto dei colpi legati, parte 2).
const COUNTS: Dictionary = {
	"Apripista": 23, "Ancora": 10, "Spalla": 36, "Perno": 17, "Valanga": 19, "Linfa": 13,
	"Miccia": 5, "Chiusura": 19, "Detonatore": 18, "Raccolto": 16, "Gancio": 17, "Domino": 16,
}
## Quando vale ogni carattere.
const WHENS: Dictionary = {
	"Apripista": MoveCharacterData.When.FIRST, "Ancora": MoveCharacterData.When.FIRST,
	"Spalla": MoveCharacterData.When.NOT_LAST, "Perno": MoveCharacterData.When.MIDDLE,
	"Valanga": MoveCharacterData.When.NOT_FIRST, "Linfa": MoveCharacterData.When.NOT_FIRST,
	"Miccia": MoveCharacterData.When.NOT_FIRST, "Chiusura": MoveCharacterData.When.LAST,
	"Detonatore": MoveCharacterData.When.LAST, "Raccolto": MoveCharacterData.When.LAST,
	"Gancio": MoveCharacterData.When.ALWAYS, "Domino": MoveCharacterData.When.ALWAYS,
}
## I soli caratteri che funzionano anche se la mossa non colpisce al lancio.
const FOR_NEUTRAL: Array[String] = ["Spalla", "Chiusura", "Perno", "Linfa"]
const TOLERANCE: float = 0.001

var _checks: int = 0
var _failed: int = 0
var _lines: PackedStringArray = []
## [percorso, mossa] di tutte le mosse.
var _moves: Array[Array] = []


func _ready() -> void:
	_load_moves()
	_check_config()
	_check_moves()
	_check_alterations()
	_check_start_moves()
	_check_gems()
	_check_words()
	_check_switched_on()
	var summary: String = "Colpi legati, dati: %s (%d controlli%s)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed]
	print(summary)
	_show(summary)
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failed += 1
	var line: String = ("[ok] " if ok else "[NO] ") + what
	print(line)
	_lines.append(line)


func _near(a: float, b: float) -> bool:
	return absf(a - b) <= TOLERANCE


func _load_moves() -> void:
	for folder: String in MOVE_FOLDERS:
		var path: String = "res://data/moves/" + folder
		for file: String in DirAccess.get_files_at(path):
			if file.ends_with(".tres"):
				var full: String = path.path_join(file)
				var move: TechniqueData = load(full) as TechniqueData
				_check(move != null, "%s si carica" % full)
				if move != null:
					_moves.append([full, move])


func _check_config() -> void:
	var config: LinksConfig = load(CONFIG_PATH)
	_check(config.characters.size() == 12, "i caratteri sono 12 (%d)" % config.characters.size())
	var ids: Dictionary = {}
	for character: MoveCharacterData in config.characters:
		ids[character.id] = true
		_check(WHENS.get(character.display_name, -1) == character.when, "%s vale al posto giusto" % character.display_name)
		_check(not character.when_text.is_empty() and not character.text.is_empty(), "%s ha le sue frasi" % character.display_name)
	_check(ids.size() == 12 and not ids.has(MoveCharacterData.Id.NONE), "12 chiavi diverse, nessuna vuota")
	_check(config.max_links == 20 and _near(config.heir_radius, 6.0), "massimo 20 legati, filo di chi muore entro 6")
	_check(_near(config.grace_seconds, 2.0) and _near(config.close_seconds, 8.0), "fili 2 s, 8 s con Chiusura")
	_check(_near(config.anchor_seconds, 3.0) and _near(config.sap_max, 0.15) and _near(config.harvest_max, 40.0), "Ancora 3 s, Linfa al massimo 15%, Raccolto al massimo 40 Focus")
	_check(_near(config.growth_cap, 2.2) and _near(config.landing_wait_max, 1.0) and _near(config.settle_seconds, 0.25), "tetto 2,2, attesa al massimo 1 s, assestamento 0,25 s")
	_check(config.pull_seconds * Horde.KNOCKBACK_SPEED > config.pull_max and config.settle_seconds + config.pull_seconds <= config.landing_wait_max, "la tirata più lunga di Perno finisce entro la sua attesa, che sta nel massimo")
	_check(config.linked_focus_max == 25 and config.linked_charge_max == 20, "cadute lungo i fili: 25 Focus e 20 di carica")


func _check_moves() -> void:
	_check(_moves.size() == 209, "le mosse sono 209 (%d)" % _moves.size())
	var known: Array[MoveCharacterData] = (load(CONFIG_PATH) as LinksConfig).characters
	var counts: Dictionary = {}
	var without: PackedStringArray = []
	var wrong: PackedStringArray = []
	var neutral: int = 0
	for item: Array in _moves:
		var move: TechniqueData = item[1]
		if move.character == null or not known.has(move.character):
			without.append(move.display_name)
			continue
		var name: String = move.character.display_name
		counts[name] = counts.get(name, 0) + 1
		if not move.strikes_at_launch():
			neutral += 1
			if not FOR_NEUTRAL.has(name):
				wrong.append("%s (%s)" % [move.display_name, name])
	_check(without.is_empty(), "ogni mossa ha un carattere (senza: %s)" % ", ".join(without))
	for name: String in COUNTS:
		_check(counts.get(name, 0) == COUNTS[name], "%s: %d mosse (%d)" % [name, COUNTS[name], counts.get(name, 0)])
	_check(neutral > 0 and wrong.is_empty(), "le %d mosse che non colpiscono hanno solo Spalla, Chiusura, Perno o Linfa (fuori: %s)" % [neutral, ", ".join(wrong)])
	for pair: Array in [["signatures/bear_trap", false], ["signatures/unfurl", true], ["earth/rampart", false], ["nature/sproutlings", false], ["water/bubble_guard", false], ["fire/flare", true]]:
		var move: TechniqueData = load("res://data/moves/%s.tres" % pair[0])
		_check(move.strikes_at_launch() == pair[1], "%s %s al lancio" % [move.display_name, "colpisce" if pair[1] else "non colpisce"])


# Un carattere da primo posto non sta su una mossa che può avere una Raffica
# da ultima, e al contrario.
func _check_alterations() -> void:
	var against_first: Array = [MoveCharacterData.When.LAST, MoveCharacterData.When.NOT_FIRST, MoveCharacterData.When.MIDDLE]
	var against_last: Array = [MoveCharacterData.When.FIRST, MoveCharacterData.When.NOT_LAST, MoveCharacterData.When.MIDDLE]
	var clashes: PackedStringArray = []
	var seen: int = 0
	for item: Array in _moves:
		var move: TechniqueData = item[1]
		if move.character == null:
			continue
		for alteration: MoveAlterationData in ALTERATIONS.alterations_for(move):
			var first: bool = alteration.burst == MoveAlterationData.Burst.FIRST
			var last: bool = alteration.burst == MoveAlterationData.Burst.LAST
			seen += int(first or last)
			if (first and against_first.has(move.character.when)) or (last and against_last.has(move.character.when)):
				clashes.append("%s (%s, %s)" % [move.display_name, move.character.display_name, alteration.id])
	_check(seen > 0 and clashes.is_empty(), "nessun carattere contraddice le %d Raffiche prima/ultima (contro: %s)" % [seen, ", ".join(clashes)])


func _check_start_moves() -> void:
	for path: String in MONSTERS:
		var monster: MonsterData = load(path)
		var names: Dictionary = {}
		var total: int = 0
		for entry: MoveEntry in monster.start_moves:
			if entry.exists() and entry.move.character != null:
				total += 1
				names[entry.move.character.display_name] = true
		_check(total == 4 and names.size() == 4, "%s: le quattro mosse d'inizio hanno quattro caratteri (%s)" % [monster.display_name, ", ".join(names.keys())])


func _check_gems() -> void:
	var gems: Array[MoveGemData] = (load(CONFIG_PATH) as LinksConfig).gems
	_check(gems.size() == 9, "le gemme sono 9 (%d)" % gems.size())
	var by_id: Dictionary = {}
	for gem: MoveGemData in gems:
		by_id[gem.id] = gem
		_check(not gem.display_name.is_empty() and not gem.text.is_empty() and not gem.price_text.is_empty(), "%s ha nome, frase e prezzo" % gem.display_name)
		_check(gem.second == null, "%s: il secondo carattere non sta nel file" % gem.display_name)
	_check(by_id.size() == 9 and not by_id.has(MoveGemData.Id.NONE), "9 chiavi diverse, nessuna vuota")
	# Chiave -> [Focus in più, ricarica, danno].
	var prices: Dictionary = {
		MoveGemData.Id.DOUBLE: [10.0, 1.0, 1.0], MoveGemData.Id.MIRROR: [10.0, 1.0, 1.0],
		MoveGemData.Id.RECALL: [10.0, 1.0, 1.0], MoveGemData.Id.STUBBORN: [0.0, 1.0, 0.75],
		MoveGemData.Id.RELAY: [0.0, 1.0, 0.5], MoveGemData.Id.FOURTH: [0.0, 1.5, 1.0],
		MoveGemData.Id.LONG_THREAD: [0.0, 1.5, 1.0], MoveGemData.Id.DOUBLE_KNOT: [0.0, 1.5, 1.0],
		MoveGemData.Id.LOAN: [0.0, 1.0, 1.0],
	}
	for id: int in prices:
		var gem: MoveGemData = by_id.get(id)
		var got: Array = [] if gem == null else [gem.focus_cost, gem.cooldown_multiplier, gem.damage_multiplier]
		_check(got == prices[id], "gemma %s: Focus, ricarica, danno %s (%s)" % [MoveGemData.Id.keys()[id], prices[id], got])


func _check_words() -> void:
	var move: TechniqueData = load("res://data/moves/signatures/blow_a_fuse.tres")
	var line: String = TechniqueInfo.character_line(move)
	_check(line.begins_with("Detonatore · se è l'ultima, ogni legato scoppia") and not line.contains("\n"), "la riga del carattere: %s" % line)
	var config: LinksConfig = load(CONFIG_PATH)
	var recall: MoveGemData = null
	var double: MoveGemData = null
	for gem: MoveGemData in config.gems:
		if gem.id == MoveGemData.Id.RECALL:
			recall = gem
		elif gem.id == MoveGemData.Id.DOUBLE:
			double = gem.duplicate()
	var with_gem: PackedStringArray = TechniqueInfo.character_line(move, recall).split("\n")
	_check(with_gem.size() == 2 and with_gem[1].contains(recall.display_name) and with_gem[1].contains(recall.price_text), "con la gemma, seconda riga col prezzo: %s" % " / ".join(with_gem))
	for character: MoveCharacterData in config.characters:
		if character.id == MoveCharacterData.Id.DOMINO:
			double.second = character
	_check(TechniqueInfo.character_line(move, double).contains("Domino"), "Doppia natura dice il secondo carattere")
	var notes: PackedStringArray = TechniqueInfo.notes(move, recall).split("\n")
	_check(notes.size() == 3 and notes[2] == TechniqueInfo.duel_line(move), "le note finiscono con la frase del duello")


# Passo L9: nella partita vera i colpi legati sono accesi dappertutto, e
# LinksTest conosce tutti quelli da accendere e spegnere.
func _check_switched_on() -> void:
	var game: Node = GAME.instantiate()
	_check(_with_links(game, null).is_empty(), "nella partita nessuno ha links_config vuoto: %s" % [_with_links(game, null)])
	LinksTest.turn_off(game)
	_check(_with_links(game, load(CONFIG_PATH)).is_empty(), "LinksTest.turn_off li spegne tutti: restano %s" % [_with_links(game, load(CONFIG_PATH))])
	game.free()


# I nodi della partita che hanno quel links_config (null = vuoto).
func _with_links(game: Node, links: LinksConfig) -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray()
	for node: Node in game.find_children("*", "", true, false):
		if &"links_config" in node and node.get(&"links_config") == links:
			names.append(node.name)
	return names


func _show(summary: String) -> void:
	var label := Label.new()
	label.text = summary + "\n\n" + "\n".join(_lines)
	label.position = Vector2(24, 24)
	label.add_theme_font_size_override("font_size", 15)
	add_child(label)
