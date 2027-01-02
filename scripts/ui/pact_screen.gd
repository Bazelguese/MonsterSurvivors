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
## Dal 2027-01-02 sotto si vede il campo (docs/superpowers/specs/2027-01-02-patto-dove-si-gioca-design.md): la schermata
## dice al regista cosa si guarda (watched), e quando la scena è pronta mostra le scritte (PactBoard). Chi le preme
## prima le fa solo comparire. Senza la scena le scritte ci sono subito, e dietro restano i raggi.
## Sulle offerte il prezzo è anche un numero ("vita massima 100 › 80"), contato come lo applicano i sistemi, quando la
## schermata ha ricevuto quel numero dai segnali. Si guarda col mouse, con A/D, W/S o le frecce; Invio prende (nella
## pagina delle mosse stringe il patto).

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
## Al regista: cosa si guarda adesso; e non si vuole aspettare la scena.
signal watched(look: PactLook)
signal hurried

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
const DECLINE_TEXT: String = "La lasci lì, ancora corrotta"
const MOVES_TEXT: String = "Le altre mosse le potrà imparare salendo di livello o con le carte."
const COUNTED: PackedStringArray = ["nessuna", "una", "due", "tre", "quattro", "cinque", "sei"]
## I comandi: indietro nella banda in alto, "Stringi il patto" in fondo a destra.
const RIGHT: float = 1890.0
const KEY_HIGH: float = 6.0
const CONFIRM_LOW: float = 1000.0
const KEY_GAP: float = 14.0
const KEYS_SECONDS: float = 0.2

## I posti delle mosse e quante se ne scelgono dal gruppo d'inizio (move_slots,
## start_move_count di squad.tres).
@export var squad_config: SquadConfig

## Colpi legati: sulle mosse si legge il carattere. Vuoto: i testi di sempre.
@export var links_config: LinksConfig

var _page: Page = Page.NONE
var _open_seconds: float = 0.0
# La scelta guardata, e l'élite battuto.
var _looked: int = 0
var _elite: int = -1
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
var _board: PactBoard
var _leave_key: ChoiceKey
var _confirm_key: ChoiceKey
# Chi ha due elementi: quale usa per Assalto e Stuzzica (J).
var _element_key: ChoiceKey
var _items: Array[PactBoard.Item] = []
var _title: String = ""
# La scena si gira; le scritte si possono leggere; cosa aprire quando si potrà.
var _filmed: bool = false
var _ready_to_read: bool = true
var _opening: Callable = Callable()
var _declined: bool = false
# La riga "offerta · dove va" della pagina delle mosse: la leggono le prove.
var _moves_offer: String = ""


func _ready() -> void:
	layer = 117
	_build()
	_screen.visible = false


func _process(delta: float) -> void:
	if _page == Page.NONE:
		return
	_open_seconds += delta
	for key: ChoiceKey in [_leave_key, _confirm_key, _element_key]:
		key.modulate.a = move_toward(key.modulate.a, 1.0 if _ready_to_read else 0.0, delta / KEYS_SECONDS)


func _input(event: InputEvent) -> void:
	if _page == Page.NONE or not (event is InputEventKey or event is InputEventMouseButton):
		return
	if not _ready_to_read:
		# La scena non ha ancora finito: il primo tasto la fa solo finire.
		if event.is_pressed() and not event.is_echo() and _open_seconds >= ACCEPT_DELAY:
			hurried.emit()
		get_viewport().set_input_as_handled()
		return
	if not event is InputEventKey:
		return
	if _open_seconds >= ACCEPT_DELAY:
		_read_key(event)
	# Mentre si sceglie, nessun tasto arriva al gioco.
	get_viewport().set_input_as_handled()


func _read_key(event: InputEvent) -> void:
	if _page == Page.MOVES:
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
			_board.press(event)
		return
	for k: int in _items.size():
		if event.is_action_pressed(StringName("pick_%d" % (k + 1))):
			_pick(k)
			return
	if event.is_action_pressed(&"pick_4") or event.is_action_pressed(&"pact_back"):
		_leave()
	else:
		_board.press(event)


## Da collegare al segnale trial_changed di CardScene: sopra c'è una mossa da imparare provata sul campo, e si deve
## vedere il campo. Nella pagina delle mosse invece è la creatura che prova le sue.
func on_trial_changed(active: bool, _lasting: float, _pace: float) -> void:
	_screen.modulate.a = 0.0 if active and _page != Page.MOVES else 1.0


## Da collegare al segnale pact_filmed_changed di CardScene: la scena si gira, o non si gira più.
func on_filmed_changed(active: bool) -> void:
	_filmed = active
	if _page == Page.NONE:
		return  # se ne sta già andando
	_board.is_filmed = active
	if not active:
		on_ready_changed(true)


## Da collegare al segnale pact_ready_changed di CardScene: adesso si può leggere, o si sta ancora guardando.
func on_ready_changed(active: bool) -> void:
	_ready_to_read = active
	if active and _opening.is_valid():
		var opens: Callable = _opening
		_opening = Callable()
		opens.call()


## Da collegare al segnale pact_named di CardScene: il nome di chi è libera ("" = via).
func on_named(text: String, tones: EnamelTones) -> void:
	_board.say(text, tones)


## Da collegare al segnale pact_changed del sistema Patto.
func on_pact_changed(active: bool) -> void:
	if active:
		_open_seconds = 0.0
		_screen.modulate.a = 1.0
		_opening = Callable()
		_declined = false
		_ready_to_read = true
	elif _page != Page.NONE:
		_page = Page.NONE
		_opening = Callable()
		_board.say("", Enamel.CONFIG.off)
		if _filmed:
			_board.leave(_light(), not _declined)
		else:
			_screen.visible = false
		for key: ChoiceKey in [_leave_key, _confirm_key, _element_key]:
			key.visible = false


## Da collegare al segnale offers_shown del sistema Patto: la prima pagina.
func on_offers_shown(elite_id: int, kind: EnemyData, offers: Array[PactOfferData]) -> void:
	var restart: bool = _page == Page.NONE
	_kind = kind
	_elite = elite_id
	var line: MonsterData = kind.monster if kind != null else null
	_creature_text = "%s · %s" % [line.name_at(0) if line != null else kind.display_name, _element_text(line)]
	_offer_titles = PackedStringArray()
	_begin_page(Page.OFFERS, "Strappa %s alla corruzione" % _creature_name())
	for k: int in offers.size():
		_offer_titles.append(offers[k].display_name)
		var facts: ChoiceFacts = _offer_facts(offers[k])
		var item: PactBoard.Item = _item(str(k + 1), facts.title, Enamel.tinted(offers[k].light), shown_creature_sprite())
		item.lines.append([facts.sentence, Enamel.CONFIG.paper])
		item.lines.append_array(_creature_rows(line))
		item.numbers = _small_rows(facts.rows)
		_card_texts.append("[%d] | %s | %s" % [k + 1, offers[k].display_name, offers[k].cost_text])
	_leave_key.setup("4 / Esc", DECLINE_TEXT)
	_show_page(restart)


## Da collegare al segnale replacement_asked del sistema Patto: la seconda pagina.
func on_replacement_asked(_elite_id: int, kind: EnemyData, offer: PactOfferData) -> void:
	_kind = kind
	var line: MonsterData = kind.monster if kind != null else null
	_card_monsters = _field + _reserve
	if _card_monsters.is_empty():
		_card_monsters = PackedInt32Array(range(_names.size()))
	_begin_page(Page.REPLACEMENT, "Chi lasci per %s?" % _creature_name())
	for k: int in _card_monsters.size():
		_add_monster(k, line, offer)
	# Con 4 mostri il tasto 4 sceglie il quarto: indietro si torna con Esc.
	_leave_key.setup(back_key(), "Indietro")
	_show_page()


## Da collegare al segnale passives_asked del sistema Patto (solo per una creatura rara): tutte le
## passive della sua linea.
func on_passives_asked(_elite_id: int, kind: EnemyData, offer: PactOfferData, passives: Array[PassiveData]) -> void:
	_kind = kind
	_passive_choices = passives
	_begin_page(Page.PASSIVES, "Quale passiva per %s?" % _creature_name())
	for k: int in passives.size():
		var is_hidden: bool = passives[k] == kind.monster.hidden_passive
		var tag: String = "Nascosta: la porta solo una creatura rara" if is_hidden else "Passiva"
		var item: PactBoard.Item = _item(str(k + 1), passives[k].display_name, _tones(kind.monster), shown_creature_sprite())
		item.lines.append([passives[k].description, Enamel.CONFIG.paper])
		if passives[k].duel_text != "":
			item.lines.append(["Nel duello: %s" % passives[k].duel_text, Enamel.CONFIG.bright])
		item.aside.append([tag, Enamel.CONFIG.bright if is_hidden else ChoiceSlab.DIM])
		if passives[k].late_text() != "":
			item.aside.append([passives[k].late_text(), Enamel.CONFIG.paper])
		item.aside.append([KEEP_TEXT, Enamel.CONFIG.paper])
		if offer != null:
			item.aside.append([offer.display_name, ChoiceSlab.DIM])
		_card_texts.append(" | ".join(PackedStringArray(["[%d]" % (k + 1), passives[k].display_name, tag, passives[k].description, passives[k].late_text()])))
	_leave_key.setup(back_key(), "Indietro")
	_show_page()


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
	_begin_page(Page.MOVES, "%s ti segue. Con quali %s mosse?" % [_creature_name(), COUNTED[clampi(_move_count, 0, COUNTED.size() - 1)]] if _move_count > 1 else "%s ti segue. Con quale mossa?" % _creature_name())
	for k: int in _move_choices.size():
		_item(MoveChoice.start_key_name(k), _move_choices[k].display_name, Enamel.CONFIG.iron, shown_creature_sprite())
	_refresh_moves()
	_leave_key.setup("4 / Esc", "Indietro")
	_show_page()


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


## Le scritte ci sono, e un tasto sceglie.
func is_ready_to_pick() -> bool:
	return _page != Page.NONE and _ready_to_read and _open_seconds >= ACCEPT_DELAY


## Per le prove: le scelte della pagina aperta.
func items() -> Array[PactBoard.Item]:
	return _items


## Per le prove: quante scelte ci sono, quale si guarda, e guardarne un'altra.
func choice_count() -> int:
	return _items.size()


func look() -> int:
	return _looked


func look_at_choice(k: int) -> void:
	_board.point(k)


## Per le prove: tutte le scritte della pagina aperta, una per riga.
func shown_texts() -> String:
	if _page == Page.NONE:
		return ""
	var lines: PackedStringArray = PackedStringArray([_title, _creature_name()])
	for item: PactBoard.Item in _items:
		for row: Array in item.lines + item.aside:
			lines.append(row[0])
	lines.append(_leave_key.shown())
	lines.append_array(_card_texts)
	return "\n".join(lines)


## Per le prove: le scritte.
func board() -> PactBoard:
	return _board


func title() -> String:
	return _title


## Per le prove: i comandi che si vedono.
func keys() -> Array:
	return [_leave_key, _element_key, _confirm_key].filter(func(key: ChoiceKey) -> bool: return key.visible)


## Per le prove: il tasto scritto su "Indietro" nella pagina dei mostri ("4 /
## Esc", o solo "Esc" quando il 4 sceglie il quarto mostro).
func back_key() -> String:
	return "4 / Esc" if _items.size() < 4 else "Esc"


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
	return _board.rect_of(k, true).get_center()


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
		_declined = true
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
	_board.point(choice)
	_refresh_moves()


func _turn_element() -> void:
	if _page != Page.MOVES or _kind == null or not _kind.monster.has_two_elements(0):
		return
	_kind.monster.turn_own_element(0)
	_refresh_moves()


# Invio, o clic su "Stringi il patto": con tutte le mosse scelte il patto è
# fatto; con meno, rifiutato (la riga dello stato dice quante mancano).
func _confirm_moves() -> void:
	if _open_seconds < ACCEPT_DELAY or _page != Page.MOVES:
		return
	if _picked.size() < _move_count:
		_refusals += 1
		_refresh_moves()
		return
	moves_picked.emit(picked_moves())


# Le lame delle mosse (con la gemma quelle prese), cosa fanno, e lo stato sul comando.
func _refresh_moves() -> void:
	var line: MonsterData = _kind.monster if _kind != null else null
	_card_texts = PackedStringArray()
	for k: int in _items.size():
		var item: PactBoard.Item = _items[k]
		var move: TechniqueData = _move_choices[k]
		var element: TypeData = move.element_in(line, 0)
		var chosen: bool = _picked.has(k)
		var notes: PackedStringArray = ChoiceSlab.split_notes(MoveChoice.notes(move, links_config))
		item.picked = 1 if chosen else 0
		item.tones = Enamel.element(element) if element != null else Enamel.CONFIG.iron
		item.lines = [[("%s · " % element.display_name if element != null else "") + TechniqueInfo.describe(move, element), Enamel.CONFIG.paper]]
		for n: int in 2:
			if notes[n] != "":
				item.lines.append([notes[n].replace("\n", " · "), [item.tones.tones[4], Enamel.CONFIG.bright][n]])
		item.spare = MOVES_TEXT
		item.numbers.clear()
		for row: PackedStringArray in MoveChoice.numbers(move):
			item.numbers.append(PackedStringArray([row[0].to_lower(), "", row[1]]))
		item.aside = [[_moves_signatures_text.replace("◆ ", ""), Enamel.CONFIG.paper], [_moves_offer, ChoiceSlab.DIM]]
		_card_texts.append(" | ".join(PackedStringArray(["[%s]" % item.key, move.display_name, element.display_name if element != null else "", TechniqueInfo.describe(move, element), MoveChoice.notes(move, links_config), "✓ Scelta" if chosen else " "])))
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
	_board.refresh(_items)


# --- Le pagine ------------------------------------------------------------------

func _begin_page(page: Page, title_text: String) -> void:
	_page = page
	_title = title_text
	_card_texts = PackedStringArray()
	_items = []
	_looked = 0


# Una scelta in più, in fondo.
func _item(key: String, named: String, tones: EnamelTones, picture: Texture2D) -> PactBoard.Item:
	var item: PactBoard.Item = PactBoard.Item.new()
	item.key = key
	item.name = named
	item.tones = tones
	item.picture = picture
	_items.append(item)
	return item


# Chiede la scena al regista; quando si può leggere (subito, se non c'è) arrivano le scritte.
func _show_page(restart: bool = false) -> void:
	_leave_key.visible = true
	_confirm_key.visible = _page == Page.MOVES
	_element_key.visible = _page == Page.MOVES and _kind.monster.has_two_elements(0)
	_screen.visible = true
	_place_keys()
	var items_now: Array[PactBoard.Item] = _items
	var title_now: String = _title
	var is_torn: bool = _page == Page.OFFERS
	_opening = func() -> void: _board.open(title_now, items_now, 0, restart or _filmed, is_torn)
	_tell_look()
	_board.is_filmed = _filmed
	if _ready_to_read:
		on_ready_changed(true)
	else:
		_board.leave(_light(), not restart)


# Cosa si guarda: lo sente il regista.
func _tell_look() -> void:
	var look_now: PactLook = PactLook.new()
	look_now.page = {Page.OFFERS: PactLook.Page.PRICE, Page.PASSIVES: PactLook.Page.PASSIVE, Page.REPLACEMENT: PactLook.Page.LEAVE, Page.MOVES: PactLook.Page.MOVES}[_page]
	look_now.elite = _elite
	look_now.line = _kind.monster if _kind != null else null
	look_now.tones = _tones(look_now.line)
	look_now.name = _creature_name()
	look_now.index = _looked
	look_now.count = _items.size()
	look_now.light = _light()
	look_now.monsters = _card_monsters
	look_now.move = _move_choices[_looked] if _page == Page.MOVES and _looked < _move_choices.size() else null
	watched.emit(look_now)


func _light() -> Color:
	return _items[_looked].tones.tones[3] if _looked < _items.size() else Color.WHITE


func _on_pointed(k: int) -> void:
	if k == _looked or _page == Page.NONE:
		return
	_looked = k
	_tell_look()


func _place_keys() -> void:
	_leave_key.position = Vector2(RIGHT - _leave_key.size.x, KEY_HIGH)
	_element_key.position = Vector2(_leave_key.position.x - KEY_GAP - _element_key.size.x, KEY_HIGH)
	_confirm_key.position = Vector2(RIGHT - _confirm_key.size.x, CONFIRM_LOW)
	_board.title_room = (_element_key if _element_key.visible else _leave_key).position.x - FieldBoard.TITLE_AT.x - KEY_GAP * 2.0


static func _small_rows(rows: Array[PackedStringArray]) -> Array[PackedStringArray]:
	var out: Array[PackedStringArray] = []
	for row: PackedStringArray in rows:
		out.append(PackedStringArray([row[0].left(1).to_lower() + row[0].substr(1), row[1], row[2]]))
	return out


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
	out.append(["%sstadio 1 · %s" % [element + " · " if element != "" else "", _goes_text(-1)], _tones(line).tones[4]])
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
func _add_monster(index: int, line: MonsterData, offer: PactOfferData) -> void:
	var slot: int = _card_monsters[index]
	var monster: MonsterData = _monsters[slot] if slot < _monsters.size() else null
	var where: String = "In riserva" if _reserve.has(slot) else "In campo"
	var same: bool = monster != null and line != null and monster == line
	var stage: int = _stages[slot] + 1 if slot < _stages.size() else 1
	var passive: PassiveData = _passives[slot] if slot < _passives.size() else null
	var gems: PackedStringArray = _gems_of(slot)
	var colors: EnamelConfig = Enamel.CONFIG
	var item: PactBoard.Item = _item(str(index + 1), _names[slot] if slot < _names.size() else "?", _tones(monster), _sprites[slot] if slot < _sprites.size() else null)
	var about: PackedStringArray = PackedStringArray()
	if _element_text(monster, stage - 1) != "":
		about.append(_element_text(monster, stage - 1))
	about.append_array(PackedStringArray([where.to_lower(), "stadio %d" % stage, "livello %d" % _level_of(slot)]))
	if _move_cards_taken.get(slot, 0) > 0:
		var cards: int = _move_cards_taken[slot]
		about.append("1 carta sulle mosse" if cards == 1 else "%d carte sulle mosse" % cards)
	if same:
		about.append("la stessa linea di chi entra")
	item.lines.append([" · ".join(about), item.tones.tones[4]])
	item.lines.append(["%s: %s" % [passive.display_name, passive.full_text()] if passive != null else "Passiva: nessuna", colors.paper])
	if not gems.is_empty():
		item.lines.append(["Gemme che perdi: %s" % ", ".join(gems), colors.bright])
	item.lines.append([WARNING_TEXT, colors.danger])
	item.numbers = [PackedStringArray(["livello", "", str(_level_of(slot))])]
	item.aside.append(["%s prende il suo posto e il suo livello" % _creature_name(), colors.paper])
	if offer != null:
		item.aside.append([offer.display_name, ChoiceSlab.DIM])
	var pieces: PackedStringArray = PackedStringArray(["[%d]" % (index + 1), where, item.name])
	if same:
		pieces.append("◆ Stessa linea della creatura che torna")
	pieces.append("Stadio %d · Liv. %d" % [stage, _level_of(slot)])
	pieces.append("Passiva: %s" % (passive.display_name if passive != null else "nessuna"))
	if not gems.is_empty():
		pieces.append(", ".join(gems))
	_card_texts.append(" | ".join(pieces))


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
	# I clic li prende la scelta, e solo finché è aperta: girato sul campo questo foglio resta acceso anche dopo, e
	# nel Focus coprirebbe la mira (le mosse non si confermerebbero più).
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_screen)
	_board = PactBoard.new()
	_board.picked.connect(func(index: int) -> void: _toggle_move(index) if _page == Page.MOVES else _pick(index))
	_board.pointed.connect(_on_pointed)
	_leave_key = ChoiceKey.new()
	_leave_key.pressed.connect(_leave)
	_confirm_key = ChoiceKey.new()
	_confirm_key.plate = Enamel.CONFIG.charge
	_confirm_key.pressed.connect(_confirm_moves)
	_element_key = ChoiceKey.new()
	_element_key.pressed.connect(_turn_element)
	for part: Control in [_board, _leave_key, _confirm_key, _element_key]:
		_screen.add_child(part)
