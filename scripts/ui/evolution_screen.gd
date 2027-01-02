class_name EvolutionScreen
extends CanvasLayer
## La schermata dell'evoluzione: il gioco è fermo, si vede il mostro che
## cambia (sprite e nome vecchio → nuovo, come ci è arrivato, la tecnica nuova
## e il salto delle statistiche) e si sceglie la strada, con il clic o coi
## tasti 1-3 (se non ce ne sono, una fascia sola: "Continua"). Se la firma del
## nuovo stadio arriva coi posti pieni (piano delle mosse, M6), una seconda
## pagina chiede quale mossa le lascia il posto (tasti 1-4 o clic; Esc torna
## alla strada). La passiva non cambia. Finché è aperta ferma
## tutti i tasti del gioco. Gira a tempo reale.
## Nella veste smalto dal passo S5 (2026-12-28), e a tutto schermo: a sinistra il mostro nuovo enorme sui raggi
## del suo elemento, quello di prima piccolo, il nome a lettere ritagliate (EvolutionBoard); a destra di quanto
## cresce, le strade (ChoiceBlock) e la firma nuova. La pagina della firma ha le mosse in colonna (MoveSlab),
## con quello che si perde. Si guarda col mouse, con W/S o le frecce; Invio prende.

## Il giocatore ha scelto tutto: il mostro evolve.
signal confirmed
## Firma coi posti pieni (piano delle mosse, M6): la firma signature che sta
## arrivando al mostro monster prenderà il posto della mossa di catalogo
## dropped. Arriva prima di confirmed.
signal signature_drop_picked(monster: int, signature: TechniqueData, dropped: TechniqueData)
## Sistema nuovo della crescita: la strada scelta (la sua posizione fra quelle
## offerte). Arriva prima di confirmed.
signal path_picked(index: int)
## Una scelta che non si può fare (una firma nella pagina della firma): per il suono.
signal choice_refused

## Per tanti secondi dopo l'apertura i tasti e i clic non scelgono (un tasto
## premuto per la schermata di prima non sceglie per sbaglio).
const ACCEPT_DELAY: float = 0.35
## Le strade: dove comincia la prima e fin dove possono arrivare; larghezza e spazio.
const PATHS_AT: Vector2 = Vector2(1200.0, 232.0)
const PATHS_END: float = 912.0
const PATH_WIDE: float = 670.0
const PATH_GAP: float = 26.0
const PATH_TURNS: PackedFloat32Array = [0.008, -0.012, 0.006]
## Le mosse, nella pagina della firma: quanto stanno sotto le righe della domanda.
const SLOTS_X: float = 892.0
const SLOTS_DOWN: float = 44.0
const SLOTS_ABOVE_KEYS: float = 20.0
const SLOTS_LEAST_GAP: float = 20.0
## I comandi della pagina della firma, in fondo.
const KEEP_AT: Vector2 = Vector2(884.0, 984.0)
const RIGHT: float = 1890.0
## Pagina della strada: cosa vuol dire.
const PATH_TEXT: String = "Scegli la strada: due statistiche in più, per sempre."
const ONLY_CHANGE_TEXT: String = "Cresce di nuovo: la sua strada e la sua passiva restano quelle."
const WARNING_TEXT: String = "La mossa che lasci perde ricarica e potenziamenti."
## Ritardo fra l'entrata di una fascia e la successiva (secondi).
const CARD_STAGGER: float = 0.07

## Per scrivere di quanto salgono le statistiche.
@export var stats_config: MonsterStatsConfig
## I posti delle mosse (move_slots): con una firma che arriva coi posti pieni,
## si sceglie quale mossa di catalogo lascia il posto. Vuoto,
## o senza i segnali delle mosse della squadra: nessuna scelta (la Squadra
## toglie l'ultima).
@export var squad_config: SquadConfig

## Colpi legati: sulle mosse si legge il carattere. Vuoto: i testi di sempre.
@export var links_config: LinksConfig

var _open: bool = false
var _count: int = 0
var _open_seconds: float = 0.0
var _page_seconds: float = 0.0  # secondi dall'ultima pagina mostrata (per ACCEPT_DELAY)
var _screen: Control
var _board: EvolutionBoard
var _list: ChoiceList
var _back_button: ChoiceKey
# Pagina della firma: "Tieni queste", la firma nuova non entra.
var _keep_button: ChoiceKey
# I nomi e le righe di prima ("Come: …", "Firma nuova: …", "Statistiche
# +20%"): li leggono le prove; a schermo le stesse cose stanno sul poster.
var _old_name: Label
var _new_name: Label
var _lines: Label
var _page_title: Label
# Le mosse di ogni slot della squadra (i file, in ordine), dai segnali della
# squadra; vuoto finché non arrivano.
var _squad_moves: Dictionary = {}
var _moves_known: bool = false
# I potenziamenti presi da ogni mossa in campo (per le carte perse).
var _squad_files: Array[TechniqueData] = []
var _squad_owner_slots: PackedInt32Array = PackedInt32Array()
var _squad_upgrades: Array = []
var _squad_gems: Array[MoveGemData] = []
# L'evoluzione aperta: il mostro, la linea, lo stadio di prima e quello nuovo.
var _monster: int = -1
var _data: MonsterData
var _from_stage: int = 0
var _to_stage: int = 0
var _how: String = ""
# Pagina della strada, se ce ne sono: quelle offerte, quella scelta e
# i valori di adesso di ogni mostro (monster_values_changed della squadra).
var _path_page: bool = false
var _paths: Array[GrowthPathData] = []
var _path_index: int = 0
var _values: Dictionary[int, PackedFloat32Array] = {}
# Pagina della firma: le firme che non entrano (in ordine)
# e le mosse scelte per lasciare il posto.
var _signature_page: bool = false
var _waiting_signatures: Array[TechniqueData] = []
var _drops: Array[TechniqueData] = []
var _slot_moves: Array[TechniqueData] = []
# Il testo di ogni fascia a schermo, com'era sulle carte di prima (per le prove).
var _card_texts: PackedStringArray = PackedStringArray()
# La firma nuova coi suoi numeri: [testo, colore].
var _news: Array[Array] = []


func _ready() -> void:
	layer = 116
	_build()
	_screen.visible = false


func _process(delta: float) -> void:
	if not _open:
		return
	_open_seconds += delta
	_page_seconds += delta


func _input(event: InputEvent) -> void:
	if not _open or not event is InputEventKey:
		return
	if _page_seconds >= ACCEPT_DELAY:
		var done: bool = false
		for k: int in maxi(_count, 1):
			if event.is_action_pressed(StringName("pick_%d" % (k + 1))):
				_pick(k)
				done = true
				break
		if not done and event.is_action_pressed(&"pact_back"):
			_go_back()
		elif not done:
			_list.press(event)
	# Mentre si sceglie, nessun tasto arriva al gioco.
	get_viewport().set_input_as_handled()


## Da collegare ai segnali techniques_ready e techniques_changed della
## squadra: le mosse di ogni mostro, per sapere se la firma nuova entra.
func on_techniques_ready(techniques: Array[TechniqueData], _owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_squad_moves.clear()
	_squad_files.clear()
	_squad_owner_slots = owner_slots.duplicate()
	_moves_known = true
	for k: int in owner_slots.size():
		if not _squad_moves.has(owner_slots[k]):
			var none: Array[TechniqueData] = []
			_squad_moves[owner_slots[k]] = none
		if k < techniques.size() and techniques[k] != null:
			(_squad_moves[owner_slots[k]] as Array[TechniqueData]).append(techniques[k].source_file())
	for technique: TechniqueData in techniques:
		_squad_files.append(technique.source_file() if technique != null else null)


## Da collegare al segnale trial_changed di CardScene: sopra c'è una mossa da imparare provata sul campo, e si deve
## vedere il campo.
func on_trial_changed(active: bool, _lasting: float, _pace: float) -> void:
	_screen.modulate.a = 0.0 if active else 1.0


## Da collegare al segnale technique_upgrades_changed della squadra: per dire
## quante carte si perdono lasciando una mossa.
func on_technique_upgrades_changed(upgrades: Array) -> void:
	_squad_upgrades = upgrades.duplicate(true)


## Da collegare al segnale technique_gems_changed della squadra (solo coi colpi
## legati): la gemma di ogni mossa, nello stesso ordine.
func on_technique_gems_changed(gems: Array[MoveGemData]) -> void:
	_squad_gems = gems.duplicate()


## Da collegare al segnale paths_offered dell'evoluzione, che arriva prima di evolution_offered.
func on_paths_offered(paths: Array[GrowthPathData]) -> void:
	_paths = paths


## Da collegare al segnale monster_values_changed della squadra: i valori di
## adesso, per dire "da quanto a quanto".
func on_monster_values_changed(monster: int, values: PackedFloat32Array) -> void:
	_values[monster] = values


## Per le prove e la partita automatica: la pagina aperta ("strada",
## "continua", "firma" o "").
func shown_page() -> String:
	if not _open:
		return ""
	if _path_page:
		return "strada"
	return "firma" if _signature_page else "continua"


## Per le prove e la partita automatica: nella pagina della firma, i posti che
## si possono scegliere (0 = il primo): anche la firma di prima.
func signature_choices() -> PackedInt32Array:
	var list: PackedInt32Array = PackedInt32Array()
	if not _signature_page:
		return list
	for k: int in _slot_moves.size():
		if not _drops.has(_slot_moves[k]):
			list.append(k)
	return list


## Per le prove: il titolo sopra le carte e il testo di ogni carta (le righe
## unite da " | ").
func shown_cards() -> PackedStringArray:
	var texts: PackedStringArray = PackedStringArray([_page_title.text])
	texts.append_array(_card_texts)
	return texts


## Per le prove: le lastre a schermo, nell'ordine; quale si guarda, e guardarne un'altra.
func slabs() -> Array[ChoiceSlab]:
	return _list.slabs()


func look() -> int:
	return _list.cursor()


func look_at_choice(k: int) -> void:
	_list.point(k)


## Per le prove: i numeri del cambio ([etichetta, valore]): stadio,
## statistiche, firma nuova.
func info_rows() -> Array[PackedStringArray]:
	var rows: Array[PackedStringArray] = []
	if _data == null:
		return rows
	rows.append(PackedStringArray(["STADIO", "%d → %d" % [_from_stage + 1, _to_stage + 1]]))
	if _stats_text() != "":
		rows.append(PackedStringArray(["STATISTICHE", _stats_text()]))
	var signatures: Array[TechniqueData] = _new_signatures()
	if _new_element() != null:
		rows.append(PackedStringArray(["ELEMENTO", "anche %s" % _new_element().display_name]))
	if signatures.is_empty():
		rows.append(PackedStringArray(["FIRMA NUOVA", "nessuna a questo stadio"]))
	for technique: TechniqueData in signatures:
		var numbers: String = MoveChoice.numbers_line(technique).to_lower()
		rows.append(PackedStringArray(["FIRMA NUOVA", technique.display_name + (" · " + numbers if numbers != "" else "")]))
	return rows


# L'elemento che prende con questo cambio (null = nessuno).
func _new_element() -> TypeData:
	return _data.secondary_type if _data.has_two_elements(_to_stage) and not _data.has_two_elements(_from_stage) else null


# Di quanto salgono le statistiche con questo cambio ("" = non si sa).
func _stats_text() -> String:
	if stats_config == null:
		return ""
	return stats_config.evolution_text(_to_stage - _from_stage)


## Per le prove: lo sfondo con le scritte.
func board() -> EvolutionBoard:
	return _board


## Per le prove: dove cliccare la lastra k della pagina aperta (-1: "Esc", nella
## pagina della firma).
func click_point(k: int) -> Vector2:
	if k < 0:
		return _back_button.get_global_rect().get_center()
	return _list.place_of(k) + _list.slabs()[k].size * 0.5


## Da collegare al segnale evolution_offered dell'evoluzione.
func on_evolution_offered(monster: int, data: MonsterData, from_stage: int, to_stage: int, how: String) -> void:
	_monster = monster
	_data = data
	_from_stage = from_stage
	_to_stage = to_stage
	_how = how
	_old_name.text = data.name_at(from_stage)
	_new_name.text = data.name_at(to_stage)
	var lines: PackedStringArray = PackedStringArray()
	lines.append("Come: %s" % how)
	# Arrivano solo le firme dello stadio (le altre mosse si imparano).
	var signatures: Array[TechniqueData] = _new_signatures()
	if signatures.is_empty():
		lines.append("Firma nuova: nessuna a questo stadio")
	for technique: TechniqueData in signatures:
		var element: TypeData = technique.element_in(data, to_stage)
		lines.append("Firma nuova: %s (%s)" % [technique.display_name, element.display_name if element != null else "senza elemento"])
	if _stats_text() != "":
		lines.append("Statistiche %s" % _stats_text())
	_lines.text = "\n".join(lines)
	var restart: bool = not _open
	_open = true
	_open_seconds = 0.0
	_screen.visible = true
	_news = []
	if _new_element() != null:
		_news.append(["Adesso è anche di %s" % _new_element().display_name, Enamel.element(_new_element()).tones[4]])
	if signatures.is_empty():
		_news.append(["Nessuna firma nuova a questo stadio", Enamel.CONFIG.paper])
	for technique: TechniqueData in signatures:
		var numbers: String = MoveChoice.numbers_line(technique).to_lower()
		# Coi colpi legati, il loro carattere; con due firme insieme (chi salta uno stadio) c'è posto solo per il nome.
		var character: String = MoveChoice.character_line(technique, links_config)
		var is_many: bool = signatures.size() > 1
		if is_many and character != "":
			numbers += (" · " if numbers != "" else "") + technique.character.display_name
		_news.append(["Firma nuova: %s%s" % [technique.display_name, " · " + numbers if numbers != "" else ""], Enamel.CONFIG.bright])
		if character != "" and not is_many:
			_news.append([character, Enamel.CONFIG.paper])
	_board.set_change(data.name_at(from_stage), data.sprite_at(from_stage), data.name_at(to_stage), data.sprite_at(to_stage), _tones(), to_stage + 1, data.stages.size(), "Come ci è arrivato: %s" % how, _stats_text().split(" ")[0])
	_path_index = 0
	if _paths.is_empty():
		_show_only_change(restart)
	else:
		_show_paths(restart)


## Da collegare al segnale evolution_changed dell'evoluzione.
func on_evolution_changed(active: bool) -> void:
	if not active:
		_open = false
		_signature_page = false
		_path_page = false
		_screen.visible = false


func _pick(index: int) -> void:
	if not _open or _page_seconds < ACCEPT_DELAY:
		return
	if _path_page:
		if index >= _paths.size():
			return
		_path_index = index
	if not _signature_page:
		_drops.clear()
		_waiting_signatures = _signatures_without_room()
		if not _waiting_signatures.is_empty():
			_show_signature_page()
			return
		_finish()
		return
	# Pagina della firma: una mossa lascia il posto, o la firma nuova non entra.
	var refuses: bool = index == _slot_moves.size() and _can_refuse()
	if index < 0 or index >= _slot_moves.size() + int(refuses) or (not refuses and _drops.has(_slot_moves[index])):
		choice_refused.emit()
		return
	_drops.append(_waiting_signatures[_drops.size()] if refuses else _slot_moves[index])
	if _drops.size() < _waiting_signatures.size():
		_show_signature_page()
		return
	_finish()


# Manda le mosse scelte per le firme (se ce ne sono) e la strada, poi conferma.
func _finish() -> void:
	for k: int in _drops.size():
		signature_drop_picked.emit(_monster, _waiting_signatures[k], _drops[k])
	if not _paths.is_empty():
		path_picked.emit(_path_index)
	confirmed.emit()


# Le firme del nuovo stadio che non trovano un posto libero (in ordine): per
# ognuna si sceglie quale mossa lascia il posto. Senza posti o
# senza le mosse della squadra: nessuna.
func _signatures_without_room() -> Array[TechniqueData]:
	var list: Array[TechniqueData] = []
	if squad_config == null or squad_config.move_slots <= 0 or not _moves_known or _data == null:
		return list
	var owned: Array[TechniqueData] = _owned_moves()
	var free: int = squad_config.move_slots - owned.size()
	for move: TechniqueData in _new_signatures():
		if owned.has(move):
			continue
		if free > 0:
			free -= 1
		else:
			list.append(move)
	return list


# Le firme che arrivano: dello stadio nuovo, e di quelli saltati (il patto col Colosso).
func _new_signatures() -> Array[TechniqueData]:
	var list: Array[TechniqueData] = []
	for stage: int in range(_from_stage + 1, _to_stage + 1):
		list.append_array(_data.stage_signature_moves(stage))
	return list


# Le mosse che il mostro dell'evoluzione ha adesso (i file, in ordine).
func _owned_moves() -> Array[TechniqueData]:
	var list: Array[TechniqueData] = []
	if _squad_moves.has(_monster):
		list.assign(_squad_moves[_monster])
	return list


# I potenziamenti presi dalla mossa del mostro che evolve ({tipo: volte}).
func _taken(move: TechniqueData) -> Dictionary:
	var k: int = MoveChoice.index_of(move, _monster, _squad_files, _squad_owner_slots)
	return _squad_upgrades[k] if k >= 0 and k < _squad_upgrades.size() else {}


# La gemma della mossa del mostro che evolve (null se non ne ha, o coi colpi
# legati spenti).
func _gem(move: TechniqueData) -> MoveGemData:
	var k: int = MoveChoice.index_of(move, _monster, _squad_files, _squad_owner_slots)
	return _squad_gems[k] if links_config != null and k >= 0 and k < _squad_gems.size() else null


func _upgrades() -> MoveUpgradesConfig:
	return squad_config.move_upgrades if squad_config != null else null


# Esc: dalla firma alla pagina di prima.
func _go_back() -> void:
	if _page_seconds < ACCEPT_DELAY:
		return
	if _signature_page and not _paths.is_empty():
		_show_paths()
	elif _signature_page:
		_show_only_change()


# La pagina della strada: una lastra per strada, coi valori prima e dopo.
func _show_paths(restart: bool = false) -> void:
	_path_page = true
	_signature_page = false
	_card_texts.clear()
	_count = _paths.size()
	var all: Array[ChoiceSlab] = []
	for k: int in _paths.size():
		all.append(_path_slab(k))
		_card_texts.append("[%d] | %s | %s" % [k + 1, _paths[k].display_name, _paths[k].stats_text()])
	_page_title.text = "Scegli la strada"
	_open_page(all)
	_board.show_change(PATH_TEXT, _news, restart)


func _path_slab(k: int) -> ChoiceBlock:
	var path: GrowthPathData = _paths[k]
	var facts: ChoiceFacts = ChoiceFacts.new()
	facts.title = path.display_name
	facts.sentence = path.sentence
	var values: PackedFloat32Array = _values.get(_monster, PackedFloat32Array())
	for stat: int in [path.stat_a, path.stat_b]:
		var before: float = values[stat] if stat < values.size() else stats_config.start_value(_data, stat as MonsterData.Stat)
		var after: float = before + stats_config.stage_points * (_to_stage - _from_stage) + stats_config.path_points
		facts.add_row(MonsterData.STAT_SHORT[stat].to_upper(), str(roundi(before)), str(roundi(after)))
	return _block(str(k + 1), facts)


func _block(key: String, facts: ChoiceFacts) -> ChoiceBlock:
	var block: ChoiceBlock = ChoiceBlock.new()
	block.key_text = key
	block.tones = _tones()
	block.facts = facts
	block.wide = PATH_WIDE
	block.line = 28
	block.short_tall = block.needed_tall()
	return block


# Senza strade (la medusa che ricresce): si guarda il cambio e si va avanti.
func _show_only_change(restart: bool = false) -> void:
	_path_page = false
	_signature_page = false
	_drops.clear()
	_card_texts.clear()
	_count = 1
	var facts: ChoiceFacts = ChoiceFacts.new()
	facts.title = "Continua"
	facts.sentence = ONLY_CHANGE_TEXT
	var all: Array[ChoiceSlab] = [_block("1", facts)]
	_card_texts.append("[1] | Continua | %s" % ONLY_CHANGE_TEXT)
	_page_title.text = "Continua"
	_open_page(all)
	_board.show_change("", _news, restart)


# Le strade (o "Continua") in colonna, a metà del loro posto.
func _open_page(all: Array[ChoiceSlab]) -> void:
	_page_seconds = 0.0
	_back_button.visible = false
	_keep_button.visible = false
	var tall: float = PATH_GAP * (all.size() - 1)
	for slab: ChoiceSlab in all:
		tall += slab.short_tall
	_list.gap = PATH_GAP
	_list.turns = PATH_TURNS
	_list.fill(all, Vector2(PATHS_AT.x, PATHS_AT.y + maxf(PATHS_END - PATHS_AT.y - tall, 0.0) * 0.5), 0, CARD_STAGGER)


func _tones() -> EnamelTones:
	return Enamel.element(_data.primary_type) if _data != null and _data.primary_type != null else Enamel.CONFIG.charge


# Vero se la firma nuova può restare fuori: solo se di firme gliene resta una.
func _can_refuse() -> bool:
	return _slot_moves.any(func(move: TechniqueData) -> bool: return _data.is_signature(move) and not _drops.has(move))


# La pagina della firma: i posti sono pieni, quale mossa lascia il posto alla
# firma? Una lastra per posto, e sotto "Tieni queste": la firma non entra.
func _show_signature_page() -> void:
	_signature_page = true
	_path_page = false
	var signature: TechniqueData = _waiting_signatures[_drops.size()]
	_card_texts.clear()
	_slot_moves = _owned_moves()
	_count = _slot_moves.size()
	var all: Array[ChoiceSlab] = []
	var first: int = -1
	for k: int in _slot_moves.size():
		var move: TechniqueData = _slot_moves[k]
		var element: TypeData = move.element_in(_data, _to_stage)
		var element_name: String = element.display_name if element != null else ""
		var blocked: String = ""
		var shown_name: String = ("◆ %s" if _data.is_signature(move) else "%s") % move.display_name
		if _drops.has(move):
			blocked = "Già scelta per un'altra firma"
			_card_texts.append("[%d] | %s | %s · Già scelta per un'altra firma" % [k + 1, shown_name, element_name])
		else:
			first = k if first == -1 else first
			_card_texts.append("\n".join(PackedStringArray(["[%d] | %s | %s · %s · Lascia il posto" % [k + 1, shown_name, element_name, TechniqueInfo.describe(move, element, _gem(move))], MoveChoice.notes(move, links_config, _gem(move))])).strip_edges())
		all.append(_slot_slab(k, element, blocked))
	_page_title.text = "Firma nuova: %s. I posti sono pieni: quale mossa lascia il posto?" % signature.display_name
	_page_seconds = 0.0
	_keep_button.setup(str(_slot_moves.size() + 1), "Tieni queste: %s non entra" % signature.display_name)
	_keep_button.position = KEEP_AT
	_keep_button.visible = _can_refuse()
	if _keep_button.visible:
		_count += 1
	_back_button.setup("Esc", "Indietro")
	_back_button.position = Vector2(RIGHT - _back_button.size.x, KEEP_AT.y)
	if KEEP_AT.x + _keep_button.size.x > _back_button.position.x - 20.0:
		# Un nome molto lungo arriverebbe sul pulsante accanto.
		_keep_button.setup(str(_slot_moves.size() + 1), "Tieni queste: la nuova non entra")
	_back_button.visible = true
	var numbers: String = MoveChoice.numbers_line(signature).to_lower()
	var notes: Array[Array] = [["Entra %s%s · una firma resta sempre" % [signature.display_name, " · " + numbers if numbers != "" else ""], _tones().tones[4]]]
	var character: String = MoveChoice.character_line(signature, links_config)
	if character != "":
		notes.append([character, Enamel.CONFIG.paper])
	notes.append([WARNING_TEXT, Enamel.CONFIG.danger])
	_board.show_signature("Quale mossa lascia il posto a %s?" % signature.display_name, notes)
	# Con le mosse più lunghe da raccontare lo spazio e le righe si stringono, per non finire sui comandi.
	_list.gap = MoveSlab.GAP
	var from: float = _board.notes_end() + SLOTS_DOWN
	for line: int in [MoveSlab.LINE, MoveSlab.LINE - 1, Enamel.CONFIG.smallest]:
		var tall: float = 0.0
		for slab: ChoiceSlab in all:
			slab.line = line
			slab.line_step = line + 4.0
			tall = maxf(tall, slab.open_tall())
		var left: float = KEEP_AT.y - SLOTS_ABOVE_KEYS - from - tall - MoveSlab.TALL * (all.size() - 1)
		_list.gap = minf(MoveSlab.GAP, left / maxi(all.size() - 1, 1))
		if _list.gap >= SLOTS_LEAST_GAP:
			break
	_list.turns = MoveSlab.TURNS
	_list.fill(all, Vector2(SLOTS_X, from), maxi(first, 0), CARD_STAGGER)


func _slot_slab(k: int, element: TypeData, blocked: String) -> ChoiceSlab:
	var move: TechniqueData = _slot_moves[k]
	var facts: ChoiceFacts = MoveChoice.slot_facts(move, element, blocked, _taken(move), _upgrades(), links_config, _gem(move))
	if blocked == "" and _data.is_signature(move):
		facts.tag = MoveChoice.LEAVING_SIGNATURE
	return MoveSlab.make(str(k + 1), facts, Enamel.element(element) if element != null else Enamel.CONFIG.iron, _data.is_signature(move), MoveChoice.card_count(_taken(move)), blocked)


func _build() -> void:
	_screen = Control.new()
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_screen)
	var veil: ChoiceVeil = ChoiceVeil.new()
	veil.whole = true
	_board = EvolutionBoard.new()
	_list = ChoiceList.new()
	_list.picked.connect(_pick)
	_back_button = ChoiceKey.new()
	_back_button.pressed.connect(_go_back)
	_keep_button = ChoiceKey.new()
	_keep_button.pressed.connect(func() -> void: _pick(_slot_moves.size()))
	for part: Control in [veil, _board, _list, _back_button, _keep_button]:
		_screen.add_child(part)
	# Le scritte di prima, per le prove: non si vedono.
	_old_name = _hidden_label()
	_new_name = _hidden_label()
	_lines = _hidden_label()
	_page_title = _hidden_label()


func _hidden_label() -> Label:
	var label: Label = Label.new()
	label.visible = false
	_screen.add_child(label)
	return label
