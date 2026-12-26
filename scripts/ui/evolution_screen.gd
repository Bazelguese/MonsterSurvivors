class_name EvolutionScreen
extends CanvasLayer
## La schermata dell'evoluzione: il gioco è fermo, si vede il mostro che
## cambia (sprite e nome vecchio → nuovo, come ci è arrivato, la tecnica nuova
## e il salto delle statistiche) e si sceglie la passiva fra le 2 del nuovo
## stadio, con il clic o coi tasti 1 e 2. Se la firma del nuovo stadio
## arriva coi posti pieni (piano delle mosse, M6), dopo la passiva una seconda
## pagina chiede quale mossa di catalogo le lascia il posto (tasti 1-4 o clic;
## le firme non si scelgono; Esc torna alle passive). Finché è aperta ferma
## tutti i tasti del gioco. Gira a tempo reale.
## Dal 2026-12-22 nello stile "Manifesto" scelto da Davide: a sinistra il
## poster (ChoicePoster) col mostro nuovo grande, che compare con un lampo, e
## quello di prima piccolo con la freccia; sotto il nome, stadio e statistiche,
## la firma nuova coi suoi numeri e come ci è arrivato. A destra "Evoluzione"
## (ChoiceHeader) e le passive come fasce (ChoiceRibbon). La pagina della firma
## è come quella della mossa da imparare: una fascia bassa per posto, con le
## carte che si perdono. Il velo lascia accesa la striscia dei mostri.

## Il giocatore ha scelto la passiva in questa posizione.
signal passive_picked(index: int)
## Firma coi posti pieni (piano delle mosse, M6): la firma signature che sta
## arrivando al mostro monster prenderà il posto della mossa di catalogo
## dropped. Arriva prima di passive_picked.
signal signature_drop_picked(monster: int, signature: TechniqueData, dropped: TechniqueData)
## Sistema nuovo della crescita: la strada scelta (la sua posizione fra quelle
## offerte). Arriva prima di passive_picked.
signal path_picked(index: int)
## Una scelta che non si può fare (una firma nella pagina della firma): per il suono.
signal choice_refused

## Per tanti secondi dopo l'apertura i tasti e i clic non scelgono (un tasto
## premuto per la schermata di prima non sceglie la passiva per sbaglio).
const ACCEPT_DELAY: float = 0.35
## Le fasce delle passive: da dove parte la prima (pixel dal centro dello
## schermo, dall'alto), di quanto ognuna sta più a destra, lo spazio fra due.
const PASSIVES_AT: Vector2 = Vector2(-200.0, 300.0)
const PASSIVE_STEP: float = 48.0
const PASSIVE_GAP: float = 22.0
## Le fasce basse dei posti, nella pagina della firma.
const SLOTS_AT: Vector2 = Vector2(-230.0, 216.0)
const SLOT_WIDTH: float = 1050.0
const SLOT_STEP: float = 30.0
const SLOT_GAP: float = 10.0
## Con "Tieni queste" sotto le fasce, titolo e fasce salgono di tanto: così non finisce
## sopra la striscia dei mostri.
const KEEP_LIFT: float = 50.0
const TITLE_TEXT: String = "Evoluzione"
## Pagina della strada: cosa vuol dire, sotto il poster.
const PATH_TEXT: String = "La strada fa salire due statistiche adesso, e resta per sempre."
const WARNING_TEXT: String = "La mossa che lasci perde ricarica e potenziamenti."
## Il velo scuro: colore, fin dove è pieno e dove finisce (pixel dal fondo
## dello schermo): sotto resta accesa la striscia dei mostri.
const VEIL_COLOR: Color = Color(0.03, 0.04, 0.08, 0.9)
const VEIL_FULL_ABOVE: float = 330.0
const VEIL_ENDS_ABOVE: float = 190.0
## Coi colpi legati la frase sul poster ha una riga in più (pixel).
const LINKS_DETAIL_HEIGHT: float = 100.0
const GOLD: Color = Color(1.0, 0.8, 0.3)
## Ritardo fra l'entrata di una fascia e la successiva (secondi).
const CARD_STAGGER: float = 0.07

## Per scrivere di quanto salgono le statistiche.
@export var stats_config: MonsterStatsConfig
## I posti delle mosse (move_slots): con una firma che arriva coi posti pieni,
## dopo la passiva si sceglie quale mossa di catalogo lascia il posto. Vuoto,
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
var _veil: Control
var _poster: ChoicePoster
var _header: ChoiceHeader
var _cards: Control
var _back_button: ChoiceMini
# Pagina della firma: "Tieni queste", la firma nuova non entra.
var _keep_button: ChoiceMini
# I nomi e le righe di prima ("Come: …", "Firma nuova: …", "Statistiche
# +20%"): li leggono le prove; a schermo le stesse cose stanno sul poster.
var _old_name: Label
var _new_name: Label
var _lines: Label
var _passive_title: Label
var _color: Color = Color.WHITE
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
# La passiva che si può tenere, scelta al patto con una creatura rara (null = nessuna).
var _kept: PassiveData
# Pagina della strada (la prima, se ce ne sono): quelle offerte, quella scelta e
# i valori di adesso di ogni mostro (monster_values_changed della squadra).
var _path_page: bool = false
var _paths: Array[GrowthPathData] = []
var _path_index: int = 0
var _values: Dictionary[int, PackedFloat32Array] = {}
# Pagina della firma: la passiva scelta, le firme che non entrano (in ordine)
# e le mosse scelte per lasciare il posto.
var _signature_page: bool = false
var _passive_index: int = 0
var _waiting_signatures: Array[TechniqueData] = []
var _drops: Array[TechniqueData] = []
var _slot_moves: Array[TechniqueData] = []
# Il testo di ogni fascia a schermo, com'era sulle carte di prima (per le prove).
var _card_texts: PackedStringArray = PackedStringArray()
# Le notizie del poster (stadio, statistiche) e le righe sotto (firma nuova,
# come ci è arrivato).
var _poster_news: String = ""
var _poster_details: String = ""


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
## "passive", "firma" o "").
func shown_page() -> String:
	if not _open:
		return ""
	if _path_page:
		return "strada"
	return "firma" if _signature_page else "passive"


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
	var texts: PackedStringArray = PackedStringArray([_passive_title.text])
	texts.append_array(_card_texts)
	return texts


## Per le prove: le fasce a schermo, nell'ordine.
func shown_choice_cards() -> Array[ChoiceCard]:
	var list: Array[ChoiceCard] = []
	for child: Node in _cards.get_children():
		if child is ChoiceCard and not child.is_queued_for_deletion():
			list.append(child as ChoiceCard)
	return list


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
	if signatures.is_empty():
		rows.append(PackedStringArray(["FIRMA NUOVA", "nessuna a questo stadio"]))
	for technique: TechniqueData in signatures:
		var numbers: String = MoveChoice.numbers_line(technique).to_lower()
		rows.append(PackedStringArray(["FIRMA NUOVA", technique.display_name + (" · " + numbers if numbers != "" else "")]))
	return rows


# Di quanto salgono le statistiche con questo cambio ("" = non si sa).
func _stats_text() -> String:
	if stats_config == null:
		return ""
	return stats_config.evolution_text(_to_stage - _from_stage)


## Per le prove: il poster e il titolo in alto.
func poster() -> ChoicePoster:
	return _poster


func header() -> ChoiceHeader:
	return _header


## Per le prove: dove cliccare la carta k della pagina aperta (-1: "Esc
## Passive", nella pagina della firma).
func click_point(k: int) -> Vector2:
	if k < 0:
		return _back_button.get_global_rect().get_center()
	return shown_choice_cards()[k].get_global_rect().get_center()


## Da collegare al segnale keep_offered dell'evoluzione, che arriva prima di evolution_offered.
func on_keep_offered(passive: PassiveData) -> void:
	_kept = passive


## Da collegare al segnale evolution_offered dell'evoluzione.
func on_evolution_offered(monster: int, data: MonsterData, from_stage: int, to_stage: int, how: String) -> void:
	_monster = monster
	_data = data
	_from_stage = from_stage
	_to_stage = to_stage
	_how = how
	_color = data.primary_type.color if data.primary_type != null else Color.WHITE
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
	# Il poster: il mostro nuovo (col lampo), quello di prima, i numeri del cambio.
	var rows: Array[PackedStringArray] = info_rows()
	var news: PackedStringArray = PackedStringArray()
	if data.primary_type != null:
		news.append(data.primary_type.display_name)
	var details: PackedStringArray = PackedStringArray()
	for row: PackedStringArray in rows:
		if row[0] == "FIRMA NUOVA":
			details.append("Firma nuova: %s" % row[1])
		else:
			news.append("%s %s" % [row[0].to_lower(), row[1]])
	# Coi colpi legati, sotto le firme nuove il loro carattere.
	for technique: TechniqueData in signatures:
		var character: String = MoveChoice.character_line(technique, links_config)
		if character != "":
			details.append(character)
	details.append("Come ci è arrivato: %s" % how)
	_poster.detail_height = LINKS_DETAIL_HEIGHT if links_config != null else ChoicePoster.DETAIL_ROOM.y
	_poster_news = " · ".join(news)
	_poster_details = "\n".join(details)
	_poster.show_before(data.sprite_at(from_stage), data.name_at(from_stage), true)
	_path_index = 0
	if _paths.is_empty():
		_show_passives(restart)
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
		if index < _paths.size():
			_path_index = index
			_show_passives()
		return
	if not _signature_page:
		_passive_index = index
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


# Manda le mosse scelte per le firme (se ce ne sono) e poi la passiva.
func _finish() -> void:
	for k: int in _drops.size():
		signature_drop_picked.emit(_monster, _waiting_signatures[k], _drops[k])
	if not _paths.is_empty():
		path_picked.emit(_path_index)
	passive_picked.emit(_passive_index)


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


func _clear_cards() -> void:
	_keep_button.visible = false
	for child: Node in _cards.get_children():
		_cards.remove_child(child)
		child.queue_free()
	_card_texts.clear()


# Esc: dalla firma alle passive, dalle passive alla strada.
func _go_back() -> void:
	if _page_seconds < ACCEPT_DELAY:
		return
	if _signature_page:
		_show_passives()
	elif not _path_page and not _paths.is_empty():
		_show_paths()


# La pagina della strada: una fascia per strada, coi valori prima e dopo.
func _show_paths(restart: bool = false) -> void:
	_path_page = true
	_signature_page = false
	_clear_cards()
	_count = _paths.size()
	for k: int in _paths.size():
		_cards.add_child(_path_card(k))
		_card_texts.append("[%d] | %s | %s" % [k + 1, _paths[k].display_name, _paths[k].stats_text()])
	_passive_title.text = "Scegli la strada"
	_page_seconds = 0.0
	_back_button.visible = false
	_light(0)
	_place_cards()
	_poster.show_choice(_color, _data.sprite_at(_to_stage), PackedColorArray(), _data.name_at(_to_stage), _poster_news, PATH_TEXT, restart)
	_header.announce(TITLE_TEXT, "%s evolve in %s: scegli la strada · clic o tasti 1-%d" % [_data.name_at(_from_stage), _data.name_at(_to_stage), _count], restart)


func _path_card(k: int) -> ChoiceRibbon:
	var path: GrowthPathData = _paths[k]
	var facts: ChoiceFacts = ChoiceFacts.new()
	facts.tag = "STRADA"
	facts.who = "+%d a due statistiche" % roundi(stats_config.path_points)
	facts.title = path.display_name
	facts.sentence = path.sentence
	var values: PackedFloat32Array = _values.get(_monster, PackedFloat32Array())
	for stat: int in [path.stat_a, path.stat_b]:
		var before: float = values[stat] if stat < values.size() else stats_config.start_value(_data, stat as MonsterData.Stat)
		var after: float = before + stats_config.stage_points * (_to_stage - _from_stage) + stats_config.path_points
		facts.add_row(MonsterData.STAT_SHORT[stat].to_upper(), str(roundi(before)), str(roundi(after)))
	var card: ChoiceRibbon = ChoiceRibbon.new()
	card.setup(str(k + 1), _color, null, facts, k * CARD_STAGGER)
	card.pressed.connect(func() -> void: _pick(k))
	card.mouse_entered.connect(func() -> void: _light(k))
	return card


# La pagina delle passive (la prima, senza strade): una fascia per passiva.
func _show_passives(restart: bool = false) -> void:
	_path_page = false
	_signature_page = false
	_drops.clear()
	_clear_cards()
	var passives: Array[PassiveData] = []
	if _data != null:
		passives = _data.passives_at(_to_stage)
	_count = passives.size()
	for k: int in passives.size():
		_add_passive(k, passives[k].display_name, passives[k].description)
	if _kept != null and not passives.is_empty():
		_add_passive(_count, "Tieni %s" % _kept.display_name, _kept.description, "RESTA")
		_count += 1
	if passives.is_empty():
		_add_passive(0, "Continua", "Questo stadio non ha passive.")
	_passive_title.text = "Scegli la passiva del nuovo stadio"
	_page_seconds = 0.0
	_back_button.setup("Esc", "Strada")
	_back_button.visible = not _paths.is_empty()
	_light(0)
	_place_cards()
	if _data != null:
		_poster.show_choice(_color, _data.sprite_at(_to_stage), PackedColorArray(), _data.name_at(_to_stage), _poster_news, _poster_details, restart)
		_header.announce(TITLE_TEXT, "%s evolve in %s: scegli la passiva del nuovo stadio%s · clic o tasti 1, 2%s" % [_data.name_at(_from_stage), _data.name_at(_to_stage), ", o tieni la sua" if _kept != null else "", ", 3" if _kept != null else ""], restart, ChoiceHeader.NORMAL_SIZE, _back_button.size.x if _back_button.visible else 0.0)
		if _back_button.visible:
			_back_button.position = _header.position + _header.mini_position(_back_button.size)


# Vero se la firma nuova può restare fuori: solo se di firme gliene resta una.
func _can_refuse() -> bool:
	return _slot_moves.any(func(move: TechniqueData) -> bool: return _data.is_signature(move) and not _drops.has(move))


# La pagina della firma: i posti sono pieni, quale mossa lascia il posto alla
# firma? Una fascia bassa per posto, e sotto "Tieni queste": la firma non entra.
func _show_signature_page() -> void:
	_signature_page = true
	var signature: TechniqueData = _waiting_signatures[_drops.size()]
	_clear_cards()
	_slot_moves = _owned_moves()
	_count = _slot_moves.size()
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
			_card_texts.append("\n".join(PackedStringArray(["[%d] | %s | %s · %s · Lascia il posto" % [k + 1, shown_name, element_name, TechniqueInfo.describe(move, element, _gem(move))], MoveChoice.notes(move, links_config, _gem(move))])).strip_edges())
		_cards.add_child(_slot_card(k, element, blocked, false))
	_fit_slots()
	_keep_button.setup(str(_slot_moves.size() + 1), "Tieni queste: %s non entra" % signature.display_name)
	_keep_button.visible = _can_refuse()
	if _keep_button.visible:
		_count += 1
	_passive_title.text = "Firma nuova: %s. I posti sono pieni: quale mossa lascia il posto?" % signature.display_name
	_page_seconds = 0.0
	_back_button.setup("Esc", "Passive")
	_back_button.visible = true
	_place_cards()
	var numbers: String = MoveChoice.numbers_line(signature).to_lower()
	_header.announce("Quale mossa lascia il posto a %s?" % signature.display_name, "Entra %s%s · una firma ◆ resta sempre" % [signature.display_name, " · " + numbers if numbers != "" else ""], false, ChoiceHeader.NORMAL_SIZE, _back_button.size.x)
	_back_button.position = _header.position + _header.mini_position(_back_button.size)
	var character: String = MoveChoice.character_line(signature, links_config)
	var warning: String = WARNING_TEXT if character == "" else "%s · %s\n%s" % [signature.display_name, character, WARNING_TEXT]
	_poster.show_choice(_color, _data.sprite_at(_to_stage), PackedColorArray(), _data.name_at(_to_stage), _poster_news, warning)


# La fascia della mossa nel posto k, nella pagina della firma.
func _slot_card(k: int, element: TypeData, blocked: String, slim: bool) -> ChoiceRibbon:
	var move: TechniqueData = _slot_moves[k]
	var card: ChoiceRibbon = ChoiceRibbon.new()
	card.ribbon_width = SLOT_WIDTH
	card.compact = true
	card.slim = slim
	card.setup(str(k + 1), element.color if element != null else GOLD, null, MoveChoice.slot_facts(move, element, blocked, _taken(move), _upgrades(), links_config, _gem(move)), k * CARD_STAGGER)
	if blocked == "" and _data.is_signature(move):
		card.facts.tag = MoveChoice.LEAVING_SIGNATURE
	card.enabled = blocked == ""
	card.pressed.connect(func() -> void: _pick(k))
	return card


# Se col carattere le fasce basse non stanno sopra la striscia dei mostri, si
# rifanno ancora più basse.
func _fit_slots() -> void:
	var cards: Array[ChoiceCard] = shown_choice_cards()
	var bottom: float = SLOTS_AT.y - SLOT_GAP
	for card: ChoiceCard in cards:
		bottom += card.size.y + SLOT_GAP
	if bottom <= _cards.size.y - VEIL_ENDS_ABOVE:
		return
	for k: int in cards.size():
		var blocked: String = "" if cards[k].enabled else cards[k].facts.tag
		var element: TypeData = _slot_moves[k].element_in(_data, _to_stage)
		_cards.remove_child(cards[k])
		cards[k].queue_free()
		_cards.add_child(_slot_card(k, element, blocked, true))


# La fascia di una passiva: nome e cosa fa.
func _add_passive(index: int, title: String, description: String, tag: String = "PASSIVA") -> void:
	var facts: ChoiceFacts = ChoiceFacts.new()
	facts.tag = tag
	facts.who = _data.name_at(_to_stage) if _data != null else ""
	facts.title = title
	facts.sentence = description
	var card: ChoiceRibbon = ChoiceRibbon.new()
	card.setup(str(index + 1), _color, null, facts, index * CARD_STAGGER)
	card.pressed.connect(func() -> void: _pick(index))
	card.mouse_entered.connect(func() -> void: _light(index))
	_cards.add_child(card)
	_card_texts.append("[%d] | %s | %s" % [index + 1, title, description])


# Tiene accesa la fascia della passiva sotto il mouse (all'apertura la prima).
func _light(index: int) -> void:
	if _signature_page:
		return
	var cards: Array[ChoiceCard] = shown_choice_cards()
	for k: int in cards.size():
		cards[k].lit = k == index


# Mette le fasce una sotto l'altra, ognuna un po' più a destra.
func _place_cards() -> void:
	var middle: float = _cards.size.x * 0.5
	var from: Vector2 = SLOTS_AT if _signature_page else PASSIVES_AT
	var step: float = SLOT_STEP if _signature_page else PASSIVE_STEP
	var gap: float = SLOT_GAP if _signature_page else PASSIVE_GAP
	var lift: float = KEEP_LIFT if _signature_page and _keep_button != null and _keep_button.visible else 0.0
	if _header != null:
		_header.position.y = -lift
	var y: float = from.y - lift
	var index: int = 0
	for card: ChoiceCard in shown_choice_cards():
		card.position = Vector2(middle + from.x + step * index, y)
		y += card.size.y + gap
		index += 1
	if _keep_button != null:
		_keep_button.position = Vector2(middle + from.x + step * index, y)
	if _back_button != null and _header != null:
		_back_button.position = _header.position + _header.mini_position(_back_button.size)


func _build() -> void:
	_screen = Control.new()
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.theme = ElectricUi.theme()
	add_child(_screen)
	# Il velo prende i clic (il gioco sotto non li riceve) e lascia accesa la
	# striscia dei mostri.
	_veil = Control.new()
	_veil.mouse_filter = Control.MOUSE_FILTER_STOP
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_veil.draw.connect(_draw_veil)
	_screen.add_child(_veil)
	_poster = ChoicePoster.new()
	_poster.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.add_child(_poster)
	_header = ChoiceHeader.new()
	_header.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.add_child(_header)
	_cards = Control.new()
	_cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cards.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cards.resized.connect(_place_cards)
	_screen.add_child(_cards)
	_back_button = ChoiceMini.new()
	_back_button.setup("Esc", "Passive")
	_back_button.pressed.connect(_go_back)
	_back_button.visible = false
	_screen.add_child(_back_button)
	_keep_button = ChoiceMini.new()
	_keep_button.pressed.connect(func() -> void: _pick(_slot_moves.size()))
	_keep_button.visible = false
	_screen.add_child(_keep_button)
	# Le scritte di prima, per le prove: non si vedono.
	_old_name = _hidden_label()
	_new_name = _hidden_label()
	_lines = _hidden_label()
	_passive_title = _hidden_label()


func _hidden_label() -> Label:
	var label: Label = Label.new()
	label.visible = false
	_screen.add_child(label)
	return label


# Il velo: pieno fin sopra la striscia dei mostri, poi sfuma a niente.
func _draw_veil() -> void:
	var view: Vector2 = _veil.size
	var full: float = maxf(view.y - VEIL_FULL_ABOVE, 0.0)
	var ends: float = maxf(view.y - VEIL_ENDS_ABOVE, full)
	var clear: Color = Color(VEIL_COLOR, 0.0)
	_veil.draw_rect(Rect2(0.0, 0.0, view.x, full), VEIL_COLOR)
	_veil.draw_polygon(PackedVector2Array([Vector2(0.0, full), Vector2(view.x, full), Vector2(view.x, ends), Vector2(0.0, ends)]),
			PackedColorArray([VEIL_COLOR, VEIL_COLOR, clear, clear]))
