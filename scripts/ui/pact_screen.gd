class_name PactScreen
extends CanvasLayer
## La schermata del patto di reclutamento (fase 3, passi P2-P3). Il gioco è
## fermo. Tre pagine:
## 1. le offerte: la creatura che torna (lo sprite carino dello stadio 1 della
##    sua linea, nome ed elemento) e le offerte pescate, coi tasti 1-3 o col
##    clic; "Rifiuta" col tasto 4, con Esc o col clic;
## 2. chi lasciare (solo a riserva piena): i mostri in campo e in riserva
##    (nome dello stadio, livello, passiva), coi loro numeri o col clic;
##    "Indietro" col tasto 4 (se i mostri sono meno di 4), con Esc o col clic
##    torna alle offerte;
## 3. le mosse della creatura che arriva (piano delle mosse, M30): le sue firme
##    dello stadio 1 col rombo ◆ (ci sono da sole) e il suo gruppo d'inizio, da
##    cui se ne scelgono 2 come nella scelta della squadra (stessa regola:
##    MonsterData.start_move_pick_count); già scelte le prime 2; clic o tasti
##    Q, E, R, F, T, Y per prendere o lasciare una mossa (con 2 già prese la terza è
##    rifiutata), Invio o clic su "Stringi il patto" per finire; "Indietro"
##    (tasto 4, Esc o clic) torna alla scelta del mostro.
## Quello che si sceglie lo decide il sistema Patto: qui si mostra e si
## mandano i segnali. La squadra la sa dai segnali della squadra e dei
## livelli dei mostri, senza leggere i loro dati. Finché è aperta ferma tutti
## i tasti del gioco. Gira a tempo reale.
## Nella veste smalto dal passo S5 (2026-12-28). Al prezzo la creatura è strappata a metà fra corrotta e
## libera (PactBoard) e i prezzi sono tre lastre in riga (ChoiceBlock); chi lasci è una fila di riquadri
## (PactRow); passive e mosse stanno sotto la creatura ormai libera. Sulle offerte il prezzo è anche un numero
## ("vita massima 100 › 80"), contato come lo applicano i sistemi, quando la schermata ha ricevuto quel numero
## dai segnali. Si guarda col mouse, con A/D, W/S o le frecce; Invio prende (nella pagina delle mosse stringe
## il patto).

## Il giocatore ha scelto l'offerta in questa posizione.
signal offer_picked(index: int)
## Il giocatore ha scelto il mostro da lasciare (slot della squadra).
signal slot_picked(slot: int)
## Le mosse d'inizio scelte per la creatura che arriva (nell'ordine del suo
## gruppo d'inizio): il patto è fatto.
signal moves_picked(moves: Array[TechniqueData])
## La passiva scelta (posto nell'elenco), per una creatura rara.
signal passive_picked(index: int)
## Dalla scelta del mostro torna alle offerte; dalla scelta delle mosse, alla
## scelta del mostro.
signal back_requested
## Il giocatore rifiuta il patto.
signal declined

enum Page { NONE, OFFERS, REPLACEMENT, MOVES, PASSIVES }

## Per tanti secondi dopo l'apertura i tasti e i clic non scelgono (un tasto
## premuto un attimo prima non sceglie per sbaglio).
const ACCEPT_DELAY: float = 0.3
const WARNING_TEXT: String = "Chi lasci se ne va per sempre: lo perdi, con livello, passiva e carte."
## Con posto in riserva, e a riserva piena, sotto la creatura nella pagina delle offerte.
const ROOM_TEXT: String = "C'è posto in riserva: non lasci nessuno."
const FIELD_TEXT: String = "C'è posto in campo: non lasci nessuno."
const FULL_TEXT: String = "La riserva è piena: dovrai lasciare un mostro."
const KEEP_TEXT: String = "La tiene per tutta la partita."
const DECLINE_TEXT: String = "Rifiuta: l'élite resta a terra il tempo che gli resta"
const MOVES_TEXT: String = "Le altre mosse le potrà imparare salendo di livello o con le carte."
## I tre prezzi e le tre passive, in riga.
const BLOCKS_AT: Vector2 = Vector2(48.0, 690.0)
const PASSIVES_AT: Vector2 = Vector2(48.0, 500.0)
const BLOCK_WIDE: float = 584.0
const BLOCK_GAP: float = 36.0
const BLOCK_TURNS: PackedFloat32Array = [-0.012, 0.008, -0.008]
## Le mosse d'inizio, in due colonne.
const MOVES_AT: Vector2 = Vector2(58.0, 492.0)
const MOVE_WIDE: float = 884.0
const MOVE_TALL: float = 98.0
const MOVE_TURNS: PackedFloat32Array = [-0.006, 0.005]
## I comandi: a destra, in fondo; "Indietro" in alto dove in fondo c'è la creatura che entra.
const RIGHT: float = 1880.0
const KEY_LOW: float = 966.0
const CONFIRM_LOW: float = 868.0
const KEY_GAP: float = 26.0
const BACK_HIGH: float = 34.0
## Ritardo fra l'entrata di una lastra e la successiva (secondi).
const CARD_STAGGER: float = 0.06

## I posti delle mosse e quante se ne scelgono dal gruppo d'inizio (move_slots,
## start_move_count di squad.tres).
@export var squad_config: SquadConfig

## Colpi legati: sulle mosse si legge il carattere. Vuoto: i testi di sempre.
@export var links_config: LinksConfig

var _page: Page = Page.NONE
var _open_seconds: float = 0.0
var _count: int = 0
# La squadra, dai segnali (uno per slot).
var _names: PackedStringArray = PackedStringArray()
var _stages: PackedInt32Array = PackedInt32Array()
var _sprites: Array[Texture2D] = []
var _passives: Array[PassiveData] = []
var _levels: PackedInt32Array = PackedInt32Array()
var _monsters: Array[MonsterData] = []
# Le carte prese dalle mosse di ogni mostro (slot -> quante), dalla squadra.
var _owner_slots: PackedInt32Array = PackedInt32Array()
var _move_cards_taken: Dictionary = {}
# Le mosse di ogni posto dell'elenco (i file) e, coi colpi legati, le loro gemme.
var _squad_files: Array[TechniqueData] = []
var _squad_gems: Array[MoveGemData] = []
# I numeri che i prezzi cambiano, dai segnali (-1 = non lo sa: niente "prima").
var _tamer_max_hp: int = -1
var _focus_max: float = -1.0
var _all_out_charge: float = -1.0
# Quello che si mostra adesso.
var _kind: EnemyData
var _offer_titles: PackedStringArray = PackedStringArray()
var _card_texts: PackedStringArray = PackedStringArray()
# La pagina delle mosse: il gruppo d'inizio della creatura, quante se ne
# scelgono e quelle scelte (indici nel gruppo, in ordine).
var _move_choices: Array[TechniqueData] = []
var _move_count: int = 0
var _picked: PackedInt32Array = PackedInt32Array()
var _refusals: int = 0
# La riserva (R5): posti liberi, chi è in riserva, e quale mostro mostra ogni
# fascia di "chi lasci?" (prima il campo, posto per posto, poi la riserva).
var _free: int = 0
var _field_places: int = 0
var _keys: Dictionary[TypeData, String] = {}
var _field: PackedInt32Array = PackedInt32Array()
var _reserve: PackedInt32Array = PackedInt32Array()
var _card_monsters: PackedInt32Array = PackedInt32Array()
# Le passive della creatura rara, nell'ordine delle fasce.
var _passive_choices: Array[PassiveData] = []
# I testi di adesso (per le prove; a schermo stanno su poster, titolo e fasce).
var _creature_text: String = ""
var _moves_title_text: String = ""
var _moves_signatures_text: String = ""
var _moves_head_text: String = ""
var _moves_status_text: String = ""

var _screen: Control
var _veil: ChoiceVeil
var _board: PactBoard
var _row: PactRow
var _list: ChoiceList
var _leave_key: ChoiceKey
var _confirm_key: ChoiceKey
# Chi ha due elementi: quale usa per Assalto e Stuzzica (J).
var _element_key: ChoiceKey
# La riga "offerta · dove va" della pagina delle mosse: la leggono le prove.
var _moves_offer: String = ""
# Dove va la creatura che arriva ("in riserva"): lo ridice il poster.
var _moves_goes: String = ""


func _ready() -> void:
	layer = 117
	_build()
	_screen.visible = false


func _process(delta: float) -> void:
	if _page != Page.NONE:
		_open_seconds += delta


func _input(event: InputEvent) -> void:
	if _page == Page.NONE or not event is InputEventKey:
		return
	if _open_seconds >= ACCEPT_DELAY and _page == Page.MOVES:
		var key: int = MoveChoice.start_key(event, _move_choices.size())
		if key != -1:
			_toggle_move(key)
		if event.is_action_pressed(&"own_element"):
			_turn_element()
		elif event.is_action_pressed(&"ui_accept") and not event.is_action_pressed(&"focus"):
			_confirm_moves()
		elif event.is_action_pressed(&"pick_4") or event.is_action_pressed(&"pact_back"):
			_leave()
		elif key == -1 and not event.is_action_pressed(&"focus_accept"):
			_list.press(event)
	elif _open_seconds >= ACCEPT_DELAY:
		var done: bool = false
		for k: int in _count:
			if event.is_action_pressed(StringName("pick_%d" % (k + 1))):
				_pick(k)
				done = true
				break
		if not done and (event.is_action_pressed(&"pick_4") or event.is_action_pressed(&"pact_back")):
			_leave()
		elif not done and _page == Page.REPLACEMENT:
			_row.press(event)
		elif not done:
			_list.press(event)
	# Mentre si sceglie, nessun tasto arriva al gioco.
	get_viewport().set_input_as_handled()


## Da collegare al segnale trial_changed di CardScene: sopra c'è una mossa da imparare provata sul campo, e si deve
## vedere il campo.
func on_trial_changed(active: bool, _lasting: float, _pace: float) -> void:
	_screen.modulate.a = 0.0 if active else 1.0


## Da collegare al segnale pact_changed del sistema Patto.
func on_pact_changed(active: bool) -> void:
	if active:
		_open_seconds = 0.0
	else:
		_page = Page.NONE
		_screen.visible = false


## Da collegare al segnale offers_shown del sistema Patto: la prima pagina.
func on_offers_shown(_elite_id: int, kind: EnemyData, offers: Array[PactOfferData]) -> void:
	var restart: bool = _page == Page.NONE
	_kind = kind
	var line: MonsterData = kind.monster if kind != null else null
	_creature_text = "%s · %s" % [line.name_at(0) if line != null else kind.display_name, _element_text(line)]
	_card_texts = PackedStringArray()
	_offer_titles = PackedStringArray()
	var all: Array[ChoiceSlab] = []
	for k: int in offers.size():
		_offer_titles.append(offers[k].display_name)
		all.append(_block(k, _offer_facts(offers[k]), ""))
		_card_texts.append("[%d] | %s | %s" % [k + 1, offers[k].display_name, offers[k].cost_text])
	_count = offers.size()
	_show_page(Page.OFFERS)
	_fill_row(all, BLOCKS_AT)
	_leave_key.setup("4 / Esc", DECLINE_TEXT)
	_place_keys()
	_board.show_offers("Il patto", "Strappa %s alla corruzione:\nscegli il prezzo" % _creature_name(), shown_creature_sprite(), _tones(line), _creature_name(), _creature_rows(line), restart)


## Da collegare al segnale replacement_asked del sistema Patto: la seconda pagina.
func on_replacement_asked(_elite_id: int, kind: EnemyData, offer: PactOfferData) -> void:
	_kind = kind
	var line: MonsterData = kind.monster if kind != null else null
	_card_texts = PackedStringArray()
	_card_monsters = _field + _reserve
	if _card_monsters.is_empty():
		_card_monsters = PackedInt32Array(range(_names.size()))
	_count = _card_monsters.size()
	var all: Array[PactRow.Entry] = []
	for k: int in _count:
		all.append(_monster_entry(k, line))
	_show_page(Page.REPLACEMENT)
	# Con 4 mostri il tasto 4 sceglie il quarto: indietro si torna con Esc.
	_leave_key.setup(back_key(), "Indietro")
	_place_keys()
	_row.fill("Chi lasci per %s?" % _creature_name(), "%s · %s prende il suo posto e il suo livello" % [offer.display_name if offer != null else "", _creature_name()], all, shown_creature_sprite(), _tones(line), "%s entra" % _creature_name())


## Da collegare al segnale passives_asked del sistema Patto (solo per una creatura rara): tutte le
## passive della sua linea, una fascia bassa per una.
func on_passives_asked(_elite_id: int, kind: EnemyData, offer: PactOfferData, passives: Array[PassiveData]) -> void:
	_kind = kind
	_passive_choices = passives
	_card_texts = PackedStringArray()
	_show_page(Page.PASSIVES)
	_count = passives.size()
	var all: Array[ChoiceSlab] = []
	for k: int in _count:
		var facts: ChoiceFacts = ChoiceFacts.new()
		facts.tag = "Nascosta" if passives[k] == kind.monster.hidden_passive else "Passiva"
		facts.who = passives[k].late_text()
		facts.title = passives[k].display_name
		facts.sentence = "\n".join(PackedStringArray([passives[k].description, "Nel duello: %s" % passives[k].duel_text if passives[k].duel_text != "" else ""])).strip_edges()
		all.append(_block(k, facts, facts.tag if facts.who == "" else "%s · %s" % [facts.tag, facts.who.left(1).to_lower() + facts.who.substr(1)]))
		_card_texts.append(" | ".join(PackedStringArray(["[%d]" % (k + 1), facts.title, facts.tag, passives[k].description, facts.who])))
	_fill_row(all, PASSIVES_AT)
	_leave_key.setup(back_key(), "Indietro")
	_place_keys()
	var white: Color = Enamel.CONFIG.paper
	_board.show_after("Quale passiva?", "%s · è una creatura rara: una la porta solo lei" % (offer.display_name if offer != null else ""), shown_creature_sprite(), _tones(kind.monster), _creature_name(), [["%s: scegli quella che avrà." % _creature_name(), white], [KEEP_TEXT, Enamel.CONFIG.bright]])


## Da collegare al segnale room_changed della riserva.
func on_room_changed(free: int, _next_monster: int) -> void:
	_free = free


## Da collegare al segnale field_changed della riserva.
func on_field_changed(field: PackedInt32Array, reserve: PackedInt32Array) -> void:
	_field = field
	_reserve = reserve


## Dove la mappa ha cose che solo certi elementi aprono (la brughiera): una riga per elemento.
func on_keys_changed(notes: Dictionary[TypeData, String]) -> void:
	_keys = notes


## Da collegare al segnale places_changed della riserva dove i posti possono
## crescere: con uno vuoto in campo il nuovo va lì.
func on_places_changed(field_places: int, _reserve_places: int, _more_field: bool, _more_reserve: bool) -> void:
	_field_places = field_places


## Da collegare al segnale moves_asked del sistema Patto: la terza pagina, le
## mosse d'inizio della creatura che arriva al posto del mostro dello slot.
func on_moves_asked(_elite_id: int, kind: EnemyData, offer: PactOfferData, slot: int) -> void:
	_kind = kind
	var line: MonsterData = kind.monster if kind != null else null
	if line == null:
		return
	_moves_title_text = "Le mosse di %s" % line.name_at(0)
	var goes: String = ("entra in campo" if _field_has_room() else "va in riserva") if slot >= _names.size() else "al posto di %s" % (_names[slot] if slot >= 0 else "?")
	_moves_offer = "%s · %s" % [offer.display_name if offer != null else "", goes]
	var signatures: PackedStringArray = PackedStringArray()
	for move: TechniqueData in line.signature_moves_at(0):
		signatures.append("◆ %s" % move.display_name)
	_moves_signatures_text = ("Firme: %s" % "   ".join(signatures)) if not signatures.is_empty() else "Nessuna firma allo stadio 1"
	_move_choices = line.start_move_choices()
	_move_count = line.start_move_pick_count(squad_config.move_slots, squad_config.start_move_count) if squad_config != null else 0
	_moves_head_text = "Scegli %d mosse d'inizio dal suo gruppo" % _move_count
	# Già scelte le prime, come nella scelta della squadra.
	_picked = PackedInt32Array()
	for k: int in _move_count:
		_picked.append(k)
	_refusals = 0
	var all: Array[ChoiceSlab] = []
	for k: int in _move_choices.size():
		var move: TechniqueData = _move_choices[k]
		var element: TypeData = move.element_in(line, 0)
		var facts: ChoiceFacts = ChoiceFacts.new()
		facts.title = move.display_name
		for row: PackedStringArray in MoveChoice.numbers(move):
			facts.add_row(row[0], "", row[1])
		var slab: ChoiceSlab = ChoiceSlab.new()
		slab.key_text = MoveChoice.start_key_name(k)
		slab.tones = Enamel.element(element) if element != null else Enamel.CONFIG.iron
		slab.facts = facts
		slab.is_plain = true
		slab.wide = MOVE_WIDE
		slab.short_tall = MOVE_TALL
		all.append(slab)
	_count = _move_choices.size()
	_moves_goes = goes
	_show_page(Page.MOVES)
	_refresh_moves(all)
	_list.columns = 2
	_list.gap = 40.0
	_list.turns = MOVE_TURNS
	_list.fill(all, MOVES_AT, 0, CARD_STAGGER)
	_leave_key.setup("4 / Esc", "Indietro")
	_place_keys()
	_look_at_move(0)


## Da collegare ai segnali techniques_ready e techniques_changed della squadra:
## quale mostro sta in ogni slot (per il colore e la sua linea).
func on_techniques_ready(techniques: Array[TechniqueData], owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_owner_slots = owner_slots.duplicate()
	_squad_files.clear()
	for technique: TechniqueData in techniques:
		_squad_files.append(technique.source_file() if technique != null else null)
	for k: int in owner_slots.size():
		var slot: int = owner_slots[k]
		if slot >= _monsters.size():
			_monsters.resize(slot + 1)
		_monsters[slot] = owners[k]


## Da collegare al segnale monster_names_changed della squadra.
func on_monster_names_changed(names: PackedStringArray) -> void:
	_names = names


## Da collegare al segnale monster_stages_changed della squadra.
func on_monster_stages_changed(stages: PackedInt32Array) -> void:
	_stages = stages


## Da collegare al segnale monster_sprites_changed della squadra.
func on_monster_sprites_changed(sprites: Array[Texture2D]) -> void:
	_sprites = sprites


## Da collegare al segnale passives_changed della squadra.
func on_passives_changed(passives: Array[PassiveData]) -> void:
	_passives = passives.duplicate()


## Da collegare al segnale level_changed dei livelli dei mostri.
func on_monster_level_changed(monster: int, level: int, _xp: float, _needed: float) -> void:
	if monster >= _levels.size():
		var old: int = _levels.size()
		_levels.resize(monster + 1)
		for k: int in range(old, monster + 1):
			_levels[k] = 1
	_levels[monster] = level


## Da collegare al segnale technique_upgrades_changed della squadra: quante
## carte hanno preso le mosse di ogni mostro (per dire cosa si perde).
func on_technique_upgrades_changed(upgrades: Array) -> void:
	_move_cards_taken.clear()
	for k: int in upgrades.size():
		if k < _owner_slots.size():
			_move_cards_taken[_owner_slots[k]] = int(_move_cards_taken.get(_owner_slots[k], 0)) + MoveChoice.card_count(upgrades[k])


## Da collegare al segnale technique_gems_changed della squadra (solo coi colpi
## legati): la gemma di ogni mossa, nello stesso ordine.
func on_technique_gems_changed(gems: Array[MoveGemData]) -> void:
	_squad_gems = gems.duplicate()


## Da collegare al segnale hp_changed del domatore: la vita massima di adesso
## (per il prezzo che ne toglie una parte).
func on_tamer_hp_changed(_hp: int, max_hp: int) -> void:
	_tamer_max_hp = max_hp


## Da collegare al segnale focus_amount_changed del Tempo: il Focus massimo.
func on_focus_amount_changed(_amount: float, maximum: float) -> void:
	_focus_max = maximum


## Da collegare al segnale charge_changed dell'All-Out: la carica di adesso.
func on_all_out_charge_changed(charge: float, _maximum: float, _next_multiplier: float) -> void:
	_all_out_charge = charge


## Per le prove: la pagina aperta ("offerte", "passive", "mostri", "mosse" o "").
func shown_page() -> String:
	match _page:
		Page.OFFERS:
			return "offerte"
		Page.REPLACEMENT:
			return "mostri"
		Page.MOVES:
			return "mosse"
		Page.PASSIVES:
			return "passive"
	return ""


## Per le prove: i titoli delle offerte mostrate.
func shown_offer_titles() -> PackedStringArray:
	return _offer_titles


## Per le prove: il testo di ogni fascia della pagina aperta (le righe unite).
func shown_card_texts() -> PackedStringArray:
	return _card_texts


## Per le prove e la partita automatica: le lastre della pagina aperta (nella pagina "mostri" non ce ne sono: row).
func slabs() -> Array[ChoiceSlab]:
	return _list.slabs() if _page != Page.REPLACEMENT else [] as Array[ChoiceSlab]


## Per le prove: quante scelte ci sono, quale si guarda, e guardarne un'altra.
func choice_count() -> int:
	return _count


func look() -> int:
	return _row.cursor() if _page == Page.REPLACEMENT else _list.cursor()


func look_at_choice(k: int) -> void:
	if _page == Page.REPLACEMENT:
		_row.point(k)
	else:
		_list.point(k)


## Per le prove: tutte le scritte della pagina aperta, una per riga.
func shown_texts() -> String:
	if _page == Page.NONE:
		return ""
	var lines: PackedStringArray = PackedStringArray()
	if _page == Page.REPLACEMENT:
		lines.append_array(PackedStringArray([_row.shown_title(), _row.shown_hint()]))
		for row: Array in _row.entries()[_row.cursor()].details:
			lines.append(row[0])
	else:
		lines.append_array(PackedStringArray([_board.shown_title(), _board.shown_hint(), _board.shown_name(), _board.shown_info()]))
	lines.append(_leave_key.shown())
	lines.append_array(_card_texts)
	return "\n".join(lines)


## Per le prove: lo sfondo, e la fila di chi si può lasciare.
func board() -> PactBoard:
	return _board


func row() -> PactRow:
	return _row


## Per le prove: il tasto scritto su "Indietro" nella pagina dei mostri ("4 /
## Esc", o solo "Esc" quando il 4 sceglie il quarto mostro).
func back_key() -> String:
	return "4 / Esc" if _count < 4 else "Esc"


## Per le prove e la partita automatica: le mosse scelte adesso nella pagina
## delle mosse (nell'ordine del gruppo d'inizio).
func picked_moves() -> Array[TechniqueData]:
	var list: Array[TechniqueData] = []
	for k: int in _picked:
		list.append(_move_choices[k])
	return list


## Per le prove e la partita automatica: le mosse fra cui si sceglie nella
## pagina delle mosse (il gruppo d'inizio della creatura, coi tasti Q, E, R, F, T, Y).
func move_choices() -> Array[TechniqueData]:
	return _move_choices.duplicate()


## Per le prove: quante mosse si scelgono nella pagina delle mosse.
func move_pick_count() -> int:
	return _move_count


## Per le prove: quante volte una scelta di mossa è stata rifiutata (la terza
## con 2 già prese, o "Stringi il patto" con meno di 2) da quando la pagina è aperta.
func move_refusals() -> int:
	return _refusals


## Per le prove: le righe della pagina delle mosse (titolo, offerta e dove va,
## firme, richiesta) e la riga dello stato.
func shown_moves_texts() -> PackedStringArray:
	return PackedStringArray([_moves_title_text, _moves_offer, _moves_signatures_text, _moves_head_text, _moves_status_text])


## Per le prove: il testo della creatura che torna (nome · elemento).
func shown_creature() -> String:
	return _creature_text


## Per le prove: lo sprite della creatura che torna.
func shown_creature_sprite() -> Texture2D:
	var line: MonsterData = _kind.monster if _kind != null else null
	return line.sprite_at(0) if line != null else (_kind.sprite if _kind != null else null)


## Per le prove: l'avviso della pagina dei mostri ("" se non si vede).
func shown_warning() -> String:
	return WARNING_TEXT if _page == Page.REPLACEMENT and shown_texts().contains(WARNING_TEXT) else ""


## Per le prove: dove cliccare la fascia k della pagina aperta, o il comando
## per uscire (k = -1: Rifiuta o Indietro), o "Stringi il patto" (k = -2).
func click_point(k: int) -> Vector2:
	if k == -2:
		return _confirm_key.get_global_rect().get_center()
	if k < 0:
		return _leave_key.get_global_rect().get_center()
	if _page == Page.REPLACEMENT:
		return _row.rect_of(k, true).get_center()
	return _list.place_of(k) + _list.slabs()[k].size * 0.5


func _pick(index: int) -> void:
	if _open_seconds < ACCEPT_DELAY:
		return
	if _page == Page.OFFERS:
		offer_picked.emit(index)
	elif _page == Page.REPLACEMENT:
		slot_picked.emit(_card_monsters[index])
	elif _page == Page.PASSIVES:
		passive_picked.emit(index)


func _leave() -> void:
	if _open_seconds < ACCEPT_DELAY:
		return
	if _page == Page.OFFERS:
		declined.emit()
	elif _page in [Page.REPLACEMENT, Page.MOVES, Page.PASSIVES]:
		back_requested.emit()


# Clic, o Q, E, R, F, T, Y: prende o lascia la mossa choice del gruppo d'inizio. Se
# ne sono già prese tante quante se ne scelgono, prima se ne lascia una.
func _toggle_move(choice: int) -> void:
	if _open_seconds < ACCEPT_DELAY or _page != Page.MOVES or choice < 0 or choice >= _move_choices.size():
		return
	var at: int = _picked.find(choice)
	if at != -1:
		_picked.remove_at(at)
	elif _picked.size() >= _move_count:
		_refusals += 1
	else:
		_picked.append(choice)
		_picked.sort()
	_list.point(choice)
	_refresh_moves(_list.slabs())
	_look_at_move(choice)


# La mossa guardata: cosa fa, carattere e duello, sotto la domanda.
func _look_at_move(choice: int) -> void:
	if _page != Page.MOVES or choice < 0 or choice >= _move_choices.size():
		return
	var line: MonsterData = _kind.monster
	var move: TechniqueData = _move_choices[choice]
	var element: TypeData = move.element_in(line, 0)
	var tones: EnamelTones = _tones(line)
	var info: Array[Array] = MoveSlab.told(move, element, links_config, tones)
	_board.show_after(_moves_title_text, "%s · scegli %d mosse d'inizio" % [_moves_offer, _move_count], shown_creature_sprite(), tones, _creature_name(), info, PackedStringArray([_moves_signatures_text.replace("◆ ", ""), MOVES_TEXT]))


func _turn_element() -> void:
	if _page != Page.MOVES or _kind == null or not _kind.monster.has_two_elements(0):
		return
	_kind.monster.turn_own_element(0)
	_refresh_moves(_list.slabs())
	_look_at_move(_list.cursor())


# Invio, o clic su "Stringi il patto": con tutte le mosse scelte il patto è
# fatto; con meno, rifiutato (la riga dello stato dice quante mancano).
func _confirm_moves() -> void:
	if _open_seconds < ACCEPT_DELAY or _page != Page.MOVES:
		return
	if _picked.size() < _move_count:
		_refusals += 1
		_refresh_moves(_list.slabs())
		return
	moves_picked.emit(picked_moves())


# Le lastre delle mosse (accese quelle prese) e lo stato sul comando, senza rifare le lastre (una può essere
# quella appena cliccata).
func _refresh_moves(all: Array[ChoiceSlab]) -> void:
	var line: MonsterData = _kind.monster if _kind != null else null
	_card_texts = PackedStringArray()
	for k: int in all.size():
		var slab: ChoiceSlab = all[k]
		var move: TechniqueData = _move_choices[k]
		var element: TypeData = move.element_in(line, 0)
		var chosen: bool = _picked.has(k)
		slab.picked = 1 if chosen else 0
		slab.tones = Enamel.element(element) if element != null else Enamel.CONFIG.iron
		slab.brief = MoveSlab.brief_of(move, chosen, links_config)
		if slab.is_inside_tree():
			slab.settle(_list.place_of(k), slab.short_tall, slab.lit)
		_card_texts.append(" | ".join(PackedStringArray(["[%s]" % slab.key_text, move.display_name, element.display_name if element != null else "", TechniqueInfo.describe(move, element), MoveChoice.notes(move, links_config), "✓ Scelta" if chosen else " "])))
	var missing: int = _move_count - _picked.size()
	if missing > 0:
		_moves_status_text = "Ne manca 1: scegline ancora una." if missing == 1 else "Ne mancano %d: scegline ancora %d." % [missing, missing]
	else:
		var names: PackedStringArray = PackedStringArray()
		for move: TechniqueData in picked_moves():
			names.append(move.display_name)
		_moves_status_text = "Scelte: %s" % ", ".join(names)
	_element_key.visible = line != null and line.has_two_elements(0)
	if _element_key.visible:
		_element_key.setup("J", FirstPage.own_words(line))
	_confirm_key.setup("Invio", "Stringi il patto" if missing <= 0 else _moves_status_text.trim_suffix("."), missing <= 0)
	_place_keys()


func _show_page(page: Page) -> void:
	_page = page
	_board.visible = page != Page.REPLACEMENT
	_row.visible = page == Page.REPLACEMENT
	_list.visible = page != Page.REPLACEMENT
	if page == Page.REPLACEMENT:
		_list.clear()
	_confirm_key.visible = page == Page.MOVES
	_element_key.visible = page == Page.MOVES and _kind != null and _kind.monster != null and _kind.monster.has_two_elements(0)
	_screen.visible = true


func _place_keys() -> void:
	var is_high: bool = _page == Page.REPLACEMENT
	_leave_key.position = Vector2(RIGHT - _leave_key.size.x, BACK_HIGH if is_high else KEY_LOW)
	_confirm_key.position = Vector2(RIGHT - _confirm_key.size.x, CONFIRM_LOW)
	_element_key.position = Vector2(_leave_key.position.x - KEY_GAP - _element_key.size.x, KEY_LOW)


# Tre lastre in riga, alte uguale: quanto serve alla più lunga.
func _fill_row(all: Array[ChoiceSlab], from: Vector2) -> void:
	var tall: float = 0.0
	for slab: ChoiceSlab in all:
		tall = maxf(tall, (slab as ChoiceBlock).needed_tall())
	for slab: ChoiceSlab in all:
		slab.short_tall = tall
	_list.columns = 0
	_list.gap = BLOCK_GAP
	_list.turns = BLOCK_TURNS
	_list.fill(all, from, 0, CARD_STAGGER)


func _block(k: int, facts: ChoiceFacts, brief: String) -> ChoiceBlock:
	var block: ChoiceBlock = ChoiceBlock.new()
	block.key_text = str(k + 1)
	block.tones = _tones(_kind.monster if _kind != null else null)
	block.facts = facts
	block.brief = brief
	block.wide = BLOCK_WIDE
	block.line = 28 if _page != Page.PASSIVES else 30
	block.line_step = 34.0 if _page != Page.PASSIVES else 37.0
	return block


# I fatti di un'offerta: il nome, la frase del costo e, se la schermata sa il
# numero di adesso, quanto diventa (contato come lo applica il suo sistema).
func _offer_facts(offer: PactOfferData) -> ChoiceFacts:
	var facts: ChoiceFacts = ChoiceFacts.new()
	facts.title = offer.display_name
	facts.sentence = offer.cost_text
	match offer.effect:
		PactOfferData.Effect.MAX_HP_SHARE:
			var share: float = clampf(offer.amount, 0.0, 1.0)
			if _tamer_max_hp > 0:
				facts.add_row("Vita massima", str(_tamer_max_hp), str(maxi(roundi(_tamer_max_hp * (1.0 - share)), 1)), "-%d%%" % roundi(share * 100.0))
			else:
				facts.add_row("Vita massima", "", "-%d%%" % roundi(share * 100.0))
		PactOfferData.Effect.SKIP_LEVEL_UP:
			facts.add_row("Scelte di level-up saltate", "", str(roundi(offer.amount)))
		PactOfferData.Effect.RECRUIT_LEVEL:
			var enters: int = maxi(roundi(offer.amount), 1)
			var usual: int = _lowest_field_level() if _free > 0 else -1
			facts.add_row("Livello a cui entra", str(usual) if usual > 0 else "", str(enters))
		PactOfferData.Effect.FOCUS_MAX:
			if _focus_max >= 0.0:
				facts.add_row("Focus massimo", ChoiceFacts.number(_focus_max), ChoiceFacts.number(maxf(_focus_max - offer.amount, 0.0)), "-%s" % ChoiceFacts.number(offer.amount))
			else:
				facts.add_row("Focus massimo", "", "-%s" % ChoiceFacts.number(offer.amount))
		PactOfferData.Effect.OTHER_MONSTER_LEVELS:
			var count: int = roundi(offer.amount)
			var payer: int = _highest_field_monster() if _free > 0 else -1
			if payer >= 0 and payer < _names.size():
				facts.add_row("Livello di %s" % _names[payer], str(_level_of(payer)), str(maxi(_level_of(payer) - count, 1)))
			else:
				facts.add_row("Livelli tolti a un altro", "", str(count))
		PactOfferData.Effect.ALL_OUT_RESET:
			facts.add_row("Carica dell'All-Out", ChoiceFacts.number(_all_out_charge) if _all_out_charge >= 0.0 else "", "0")
	return facts


func _level_of(slot: int) -> int:
	return _levels[slot] if slot >= 0 and slot < _levels.size() else 1


# I mostri in campo (se la riserva non l'ha detto: tutti).
func _field_monsters() -> PackedInt32Array:
	return _field if not _field.is_empty() else PackedInt32Array(range(_names.size()))


# Il livello più basso di chi è in campo: a quello entra chi va in riserva
# (come lo conta la squadra); -1 se non si sa.
func _lowest_field_level() -> int:
	var lowest: int = -1
	for monster: int in _field_monsters():
		if lowest == -1 or _level_of(monster) < lowest:
			lowest = _level_of(monster)
	return lowest


# Il mostro in campo col livello più alto (a parità il primo per numero): è
# lui che paga il Patto del compagno quando nessuno viene lasciato (come lo
# sceglie il sistema dei livelli).
func _highest_field_monster() -> int:
	var field: PackedInt32Array = _field_monsters()
	var best: int = -1
	for monster: int in _names.size():
		if not field.has(monster):
			continue
		if best == -1 or _level_of(monster) > _level_of(best):
			best = monster
	return best


func _field_has_room() -> bool:
	return _field.size() < _field_places


# Dove va la creatura: in campo o in riserva (e a che livello), o al posto di chi si lascia.
func _goes_text(slot: int) -> String:
	if slot >= 0 and slot < _names.size():
		return "al posto di %s" % _names[slot]
	if _free > 0:
		var level: int = _lowest_field_level()
		var where: String = "entra in campo" if _field_has_room() else "va in riserva"
		return "%s, al livello %d" % [where, level] if level > 0 else where
	return "prende posto e livello di chi lasci"


# Le gemme sulle mosse del mostro dello slot ("Specchio su Tremor"): lasciandolo
# si perdono. Vuoto coi colpi legati spenti.
func _gems_of(slot: int) -> PackedStringArray:
	var list: PackedStringArray = PackedStringArray()
	if links_config == null:
		return list
	for k: int in _squad_gems.size():
		if _squad_gems[k] != null and k < _owner_slots.size() and _owner_slots[k] == slot and k < _squad_files.size():
			list.append("%s su %s" % [_squad_gems[k].display_name, _squad_files[k].display_name])
	return list


func _creature_name() -> String:
	var line: MonsterData = _kind.monster if _kind != null else null
	return line.name_at(0) if line != null else (_kind.display_name if _kind != null else "")


# Quello che si sa della creatura, al prezzo: cos'è e dove va, chi lasci, i segreti della mappa che apre,
# l'indole e la firma coi numeri. [testo, colore].
func _creature_rows(line: MonsterData) -> Array[Array]:
	var white: Color = Enamel.CONFIG.paper
	var out: Array[Array] = []
	var element: String = _element_text(line)
	out.append(["stadio 1" if element == "" else "%s · stadio 1" % element, _tones(line).tones[4]])
	out.append([_goes_text(-1), white])
	out.append([(FIELD_TEXT if _field_has_room() else ROOM_TEXT) if _free > 0 else FULL_TEXT, Enamel.CONFIG.bright])
	if line == null:
		return out
	for one: TypeData in line.elements():
		if _keys.has(one):
			out.append([_keys[one], white])
	if TechniqueInfo.nature_line(line) != "":
		out.append([TechniqueInfo.nature_line(line), white])
	for move: TechniqueData in line.signature_moves_at(0):
		var numbers: String = MoveChoice.numbers_line(move).to_lower()
		out.append(["Firma: %s%s" % [move.display_name, " · " + numbers if numbers != "" else ""], white])
	return out


# Un mostro nella pagina "chi lasci": dove sta, nome, livello, e tutto quello che si perde lasciandolo.
func _monster_entry(index: int, line: MonsterData) -> PactRow.Entry:
	var slot: int = _card_monsters[index]
	var monster: MonsterData = _monsters[slot] if slot < _monsters.size() else null
	var where: String = "In riserva" if _reserve.has(slot) else "In campo"
	var same: bool = monster != null and line != null and monster == line
	var stage: int = _stages[slot] + 1 if slot < _stages.size() else 1
	var passive: PassiveData = _passives[slot] if slot < _passives.size() else null
	var gems: PackedStringArray = _gems_of(slot)
	var colors: EnamelConfig = Enamel.CONFIG
	var entry: PactRow.Entry = PactRow.Entry.new()
	entry.key = str(index + 1)
	entry.name = _names[slot] if slot < _names.size() else "?"
	entry.picture = _sprites[slot] if slot < _sprites.size() else null
	entry.tones = _tones(monster)
	entry.place = "Livello %d" % _level_of(slot)
	var about: PackedStringArray = PackedStringArray()
	if _element_text(monster, stage - 1) != "":
		about.append(_element_text(monster, stage - 1))
	about.append_array(PackedStringArray([where.to_lower(), "stadio %d" % stage, "livello %d" % _level_of(slot)]))
	if _move_cards_taken.get(slot, 0) > 0:
		var cards: int = _move_cards_taken[slot]
		about.append("1 carta sulle mosse" if cards == 1 else "%d carte sulle mosse" % cards)
	if same:
		about.append("la stessa linea di chi entra")
	entry.details.append([" · ".join(about), entry.tones.tones[4]])
	entry.details.append(["%s: %s" % [passive.display_name, passive.full_text()] if passive != null else "Passiva: nessuna", colors.paper])
	if not gems.is_empty():
		entry.details.append(["Gemme che perdi: %s" % ", ".join(gems), colors.bright])
	entry.details.append([WARNING_TEXT, colors.danger])
	var pieces: PackedStringArray = PackedStringArray(["[%d]" % (index + 1), where, entry.name])
	if same:
		pieces.append("◆ Stessa linea della creatura che torna")
	pieces.append("Stadio %d · Liv. %d" % [stage, _level_of(slot)])
	pieces.append("Passiva: %s" % (passive.display_name if passive != null else "nessuna"))
	if not gems.is_empty():
		pieces.append(", ".join(gems))
	_card_texts.append(" | ".join(pieces))
	return entry


func _tones(line: MonsterData) -> EnamelTones:
	return Enamel.element(line.primary_type) if line != null and line.primary_type != null else Enamel.CONFIG.charge


func _element_text(line: MonsterData, stage: int = 0) -> String:
	if line == null:
		return ""
	var names: PackedStringArray = PackedStringArray()
	for element: TypeData in line.elements(stage):
		names.append(element.display_name)
	return " / ".join(names)


# --- Costruzione ----------------------------------------------------------------

func _build() -> void:
	_screen = Control.new()
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_screen)
	_veil = ChoiceVeil.new()
	_board = PactBoard.new()
	_row = PactRow.new()
	_row.picked.connect(_pick)
	_list = ChoiceList.new()
	_list.across = true
	_list.row_gap = 26.0
	_list.picked.connect(func(index: int) -> void: _toggle_move(index) if _page == Page.MOVES else _pick(index))
	_list.pointed.connect(_look_at_move)
	_leave_key = ChoiceKey.new()
	_leave_key.pressed.connect(_leave)
	_confirm_key = ChoiceKey.new()
	_confirm_key.pressed.connect(_confirm_moves)
	_element_key = ChoiceKey.new()
	_element_key.pressed.connect(_turn_element)
	for part: Control in [_veil, _board, _row, _list, _leave_key, _confirm_key, _element_key]:
		_screen.add_child(part)
