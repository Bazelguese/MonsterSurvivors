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
## Dal 2026-12-22 nello stile "Manifesto" scelto da Davide: a sinistra il
## poster (ChoicePoster) della creatura, con dove va e la sua firma (nella
## pagina 2, del mostro che si lascerebbe, con la creatura piccola che entra);
## in alto a destra il titolo (ChoiceHeader); le offerte, i mostri e le mosse
## sono fasce (ChoiceRibbon). Sulle offerte il prezzo è anche un numero
## ("vita massima 100 ▶ 80"), contato come lo applicano i sistemi, quando la
## schermata ha ricevuto quel numero dai segnali.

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

## Il colore d'oro della veste: le offerte, e chi non ha un elemento.
const GOLD: Color = Color(1.0, 0.8, 0.3)
## I tasti delle mosse del gruppo d'inizio (azioni focus_technique_1-4), come
## nella scelta della squadra e nella lista del Focus.
## Le mosse non scelte, nella pagina delle mosse, sono un po' spente.
const IDLE_TINT: Color = Color(0.62, 0.62, 0.68)
## Per tanti secondi dopo l'apertura i tasti e i clic non scelgono (un tasto
## premuto un attimo prima non sceglie per sbaglio).
const ACCEPT_DELAY: float = 0.3
const WARNING_TEXT: String = "Chi lasci se ne va per sempre: lo perdi, con livello, passiva e carte."
## Con posto in riserva, e a riserva piena, sotto la creatura nella pagina delle offerte.
const ROOM_TEXT: String = "C'è posto in riserva: non lasci nessuno."
const FIELD_TEXT: String = "C'è posto in campo: non lasci nessuno."
const FULL_TEXT: String = "La riserva è piena: dovrai lasciare un mostro."
const KEEP_TEXT: String = "A ogni evoluzione potrai tenerla."
const DECLINE_TEXT: String = "Rifiuta: l'élite resta a terra il tempo che gli resta"
const MOVES_TEXT: String = "Le altre mosse le potrà imparare salendo di livello o con le carte."
## Col conto delle gemme perse la frase sul poster ha una riga in più (pixel).
const LINKS_DETAIL_HEIGHT: float = 100.0
## Le fasce delle offerte: da dove parte la prima (pixel dal centro dello
## schermo, dall'alto), di quanto ognuna sta più a destra, lo spazio fra due.
const OFFERS_AT: Vector2 = Vector2(-200.0, 290.0)
const OFFER_STEP: float = 48.0
const OFFER_GAP: float = 20.0
## Le fasce basse dei mostri e delle mosse.
const SLOTS_AT: Vector2 = Vector2(-230.0, 216.0)
const SLOT_WIDTH: float = 1040.0
const SLOT_STEP: float = 26.0
const SLOT_GAP: float = 8.0
## Da quanti mostri in su le fasce della pagina 2 sono ancora più basse.
const SLIM_FROM: int = 6
## Il velo scuro: colore, fin dove è pieno e dove finisce (pixel dal fondo
## dello schermo): sotto resta accesa la striscia dei mostri.
const VEIL_COLOR: Color = Color(0.03, 0.04, 0.08, 0.9)
const VEIL_FULL_ABOVE: float = 330.0
const VEIL_ENDS_ABOVE: float = 190.0
## Ritardo fra l'entrata di una fascia e la successiva (secondi).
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
var _card_buttons: Array[ChoiceRibbon] = []
var _card_texts: PackedStringArray = PackedStringArray()
var _highlight: int = -1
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
var _veil: Control
var _poster: ChoicePoster
var _header: ChoiceHeader
var _cards: Control
var _decline_button: ChoiceMini
var _back_button: ChoiceMini
var _moves_back_button: ChoiceMini
var _confirm_button: ChoiceButton
# La riga "offerta · dove va" della pagina delle mosse: la leggono le prove.
var _moves_offer: Label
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
		if event.is_action_pressed(&"ui_accept") and not event.is_action_pressed(&"focus"):
			_confirm_moves()
		elif event.is_action_pressed(&"pick_4") or event.is_action_pressed(&"pact_back"):
			_leave()
	elif _open_seconds >= ACCEPT_DELAY:
		var done: bool = false
		for k: int in _count:
			if event.is_action_pressed(StringName("pick_%d" % (k + 1))):
				_pick(k)
				done = true
				break
		if not done and (event.is_action_pressed(&"pick_4") or event.is_action_pressed(&"pact_back")):
			_leave()
	# Mentre si sceglie, nessun tasto arriva al gioco.
	get_viewport().set_input_as_handled()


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
	_clear_cards()
	_offer_titles = PackedStringArray()
	for k: int in offers.size():
		_offer_titles.append(offers[k].display_name)
		var card: ChoiceRibbon = ChoiceRibbon.new()
		card.setup(str(k + 1), GOLD, null, _offer_facts(offers[k]), k * CARD_STAGGER)
		card.pressed.connect(func() -> void: _pick(k))
		card.mouse_entered.connect(func() -> void: _light(k))
		_add_card(card, "[%d] | %s | %s" % [k + 1, offers[k].display_name, offers[k].cost_text])
	_count = offers.size()
	_show_page(Page.OFFERS)
	_light(0)
	var name_text: String = line.name_at(0) if line != null else kind.display_name
	_header.announce("Il patto", "Strappa %s alla corruzione: scegli il prezzo · clic o tasti 1, 2, 3" % name_text, restart, 150)
	_place_cards()
	_show_creature(_goes_text(-1), (FIELD_TEXT if _field_has_room() else ROOM_TEXT) if _free > 0 else FULL_TEXT, restart)


## Da collegare al segnale replacement_asked del sistema Patto: la seconda pagina.
func on_replacement_asked(_elite_id: int, kind: EnemyData, offer: PactOfferData) -> void:
	_kind = kind
	var line: MonsterData = kind.monster if kind != null else null
	var creature_name: String = line.name_at(0) if line != null else kind.display_name
	_clear_cards()
	_card_monsters = _field + _reserve
	if _card_monsters.is_empty():
		_card_monsters = PackedInt32Array(range(_names.size()))
	_count = _card_monsters.size()
	for k: int in _count:
		_add_monster_card(k, line)
	# Con 4 mostri il tasto 4 sceglie il quarto: indietro si torna con Esc.
	_back_button.setup(back_key(), "Indietro")
	_show_page(Page.REPLACEMENT)
	_header.announce("Chi lasci per %s?" % creature_name, "%s · %s prende il suo posto e il suo livello" % [offer.display_name if offer != null else "", creature_name], false, 110, _back_button.size.x)
	_place_cards()
	_highlight = -1
	_show_monster(0)


## Da collegare al segnale passives_asked del sistema Patto (solo per una creatura rara): tutte le
## passive della sua linea, una fascia bassa per una.
func on_passives_asked(_elite_id: int, kind: EnemyData, offer: PactOfferData, passives: Array[PassiveData]) -> void:
	_kind = kind
	_passive_choices = passives
	_clear_cards()
	_count = passives.size()
	for k: int in _count:
		var facts: ChoiceFacts = ChoiceFacts.new()
		facts.tag = "Stadio %d" % (_stage_of(passives[k]) + 1)
		facts.who = _late_text(passives[k])
		facts.title = passives[k].display_name
		facts.sentence = passives[k].description
		var card: ChoiceRibbon = ChoiceRibbon.new()
		card.ribbon_width = SLOT_WIDTH
		card.compact = true
		card.slim = true
		card.setup(str(k + 1), _element_color(kind.monster), null, facts, k * CARD_STAGGER)
		card.pressed.connect(func() -> void: _pick(k))
		card.mouse_entered.connect(func() -> void: _show_passive(k))
		_add_card(card, " | ".join(PackedStringArray(["[%d]" % (k + 1), facts.title, facts.tag, facts.sentence, facts.who])))
	_back_button.setup(back_key(), "Indietro")
	_show_page(Page.PASSIVES)
	_header.announce("Quale passiva?", "%s · è una creatura rara: scegli fra tutte quelle di %s" % [offer.display_name if offer != null else "", kind.monster.name_at(0)], false, 130, _back_button.size.x)
	_place_cards()
	_highlight = -1
	_show_passive(0)


# In evidenza una passiva: accesa la sua fascia, sul poster la frase intera.
func _show_passive(index: int) -> void:
	if _page != Page.PASSIVES or index == _highlight:
		return
	_highlight = index
	_light(index)
	var passive: PassiveData = _passive_choices[index]
	var late: String = _late_text(passive)
	_show_creature("con %s" % passive.display_name, "%s: %s\n%s" % [passive.display_name, passive.description, KEEP_TEXT if late == "" else "%s. %s" % [late, KEEP_TEXT]], false)


func _stage_of(passive: PassiveData) -> int:
	for stage: int in _kind.monster.stages.size():
		if _kind.monster.passives_at(stage).has(passive):
			return stage
	return 0


# Alcune da piccolo non fanno ancora niente: si dice da quando.
func _late_text(passive: PassiveData) -> String:
	return "Fa effetto dallo stadio %d" % passive.works_from_stage if passive.works_from_stage > 1 else ""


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
	_moves_offer.text = "%s · %s" % [offer.display_name if offer != null else "", goes]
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
	_clear_cards()
	for k: int in _move_choices.size():
		var move: TechniqueData = _move_choices[k]
		var element: TypeData = move.element_in(line, 0)
		var facts: ChoiceFacts = ChoiceFacts.new()
		facts.who = MoveChoice.who_line(move, element, links_config, _move_choices.size())
		facts.title = move.display_name
		for row: PackedStringArray in MoveChoice.numbers(move):
			facts.add_row(row[0], "", row[1])
		facts.sentence = ChoiceFacts.without_numbers(TechniqueInfo.describe(move, element))
		facts.duel = MoveChoice.notes(move, links_config) if _move_choices.size() <= MoveChoice.FULL_RIBBONS else ""
		var card: ChoiceRibbon = ChoiceRibbon.new()
		card.ribbon_width = SLOT_WIDTH
		card.compact = true
		card.slim = true
		MoveChoice.crowd(card, _move_choices.size(), SLOT_STEP)
		card.setup(MoveChoice.start_key_name(k), element.color if element != null else GOLD, null, facts, k * CARD_STAGGER)
		card.pressed.connect(func() -> void: _toggle_move(k))
		card.mouse_entered.connect(func() -> void: _look_at_move(k))
		_add_card(card, "")
	_count = _move_choices.size()
	_show_page(Page.MOVES)
	_refresh_moves()
	_header.announce(_moves_title_text, "%s · scegli %d mosse d'inizio: %s le prendono o le lasciano" % [_moves_offer.text, _move_count, MoveChoice.start_keys(_move_choices.size())], false, 110, _moves_back_button.size.x)
	_place_cards()
	_moves_goes = goes
	_show_creature(goes, "%s\n%s" % [_moves_signatures_text, MOVES_TEXT], false)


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


## Per le prove: le fasce della pagina aperta.
func shown_ribbons() -> Array[ChoiceRibbon]:
	return _card_buttons


## Per le prove: tutte le scritte della pagina aperta (titolo, riga sotto,
## poster, comandi), una per riga.
func shown_texts() -> String:
	if _page == Page.NONE:
		return ""
	var lines: PackedStringArray = PackedStringArray([_header.shown_title(), _header.shown_hint(), _poster.shown_name(), _poster.shown_info(), _poster.shown_detail()])
	if _page == Page.OFFERS:
		lines.append(DECLINE_TEXT)
	lines.append_array(_card_texts)
	return "\n".join(lines)


## Per le prove: il poster e il titolo in alto.
func poster() -> ChoicePoster:
	return _poster


func header() -> ChoiceHeader:
	return _header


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
	return PackedStringArray([_moves_title_text, _moves_offer.text, _moves_signatures_text, _moves_head_text, _moves_status_text])


## Per le prove: il testo della creatura che torna (nome · elemento).
func shown_creature() -> String:
	return _creature_text


## Per le prove: lo sprite della creatura che torna.
func shown_creature_sprite() -> Texture2D:
	var line: MonsterData = _kind.monster if _kind != null else null
	return line.sprite_at(0) if line != null else (_kind.sprite if _kind != null else null)


## Per le prove: l'avviso della pagina dei mostri ("" se non si vede).
func shown_warning() -> String:
	return WARNING_TEXT if _page == Page.REPLACEMENT and _poster.shown_detail().contains(WARNING_TEXT) else ""


## Per le prove: dove cliccare la fascia k della pagina aperta, o il comando
## per uscire (k = -1: Rifiuta o Indietro), o "Stringi il patto" (k = -2).
func click_point(k: int) -> Vector2:
	if k == -2:
		return _confirm_button.get_global_rect().get_center()
	if k < 0:
		var button: Control = _back_button
		if _page == Page.OFFERS:
			button = _decline_button
		elif _page == Page.MOVES:
			button = _moves_back_button
		return button.get_global_rect().get_center()
	return _card_buttons[k].get_global_rect().get_center()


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
	_look_at_move(choice)
	_refresh_moves()


# Con tante mosse le fasce non hanno la frase del duello: si legge sul poster, di
# quella sotto il mouse o presa coi tasti.
func _look_at_move(choice: int) -> void:
	if _page == Page.MOVES and _move_choices.size() > MoveChoice.FULL_RIBBONS and choice < _move_choices.size():
		_show_creature(_moves_goes, "%s\n%s" % [_moves_signatures_text, MoveChoice.poster_note(_move_choices[choice], links_config)], false)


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


# Le fasce delle mosse (accese quelle scelte, col segno "✓ Scelta") e lo
# stato sul pulsante, senza rifare le fasce (una può essere quella appena cliccata).
func _refresh_moves() -> void:
	var line: MonsterData = _kind.monster if _kind != null else null
	_card_texts = PackedStringArray()
	for k: int in _card_buttons.size():
		var card: ChoiceRibbon = _card_buttons[k]
		var chosen: bool = _picked.has(k)
		card.lit = chosen
		card.self_modulate = Color.WHITE if chosen else IDLE_TINT
		card.facts.tag = "✓ Scelta" if chosen else "Mossa d'inizio"
		card.queue_redraw()
		var move: TechniqueData = _move_choices[k]
		var element: TypeData = move.element_in(line, 0)
		_card_texts.append(" | ".join(PackedStringArray(["[%s]" % card.key_text, move.display_name, element.display_name if element != null else "", TechniqueInfo.describe(move, element), MoveChoice.notes(move, links_config), "✓ Scelta" if chosen else " "])))
	var missing: int = _move_count - _picked.size()
	if missing > 0:
		_moves_status_text = "Ne manca 1: scegline ancora una." if missing == 1 else "Ne mancano %d: scegline ancora %d." % [missing, missing]
	else:
		var names: PackedStringArray = PackedStringArray()
		for move: TechniqueData in picked_moves():
			names.append(move.display_name)
		_moves_status_text = "Scelte: %s" % ", ".join(names)
	_confirm_button.setup("Invio", "Stringi il patto", "Scelte %d di %d" % [_picked.size(), _move_count] if missing <= 0 else _moves_status_text, GOLD, missing <= 0)


func _show_page(page: Page) -> void:
	_page = page
	_decline_button.visible = page == Page.OFFERS
	_back_button.visible = page in [Page.REPLACEMENT, Page.PASSIVES]
	_moves_back_button.visible = page == Page.MOVES
	_confirm_button.visible = page == Page.MOVES
	_screen.visible = true
	_place_cards()


# I fatti di un'offerta: il nome, la frase del costo e, se la schermata sa il
# numero di adesso, quanto diventa (contato come lo applica il suo sistema).
func _offer_facts(offer: PactOfferData) -> ChoiceFacts:
	var facts: ChoiceFacts = ChoiceFacts.new()
	facts.tag = "PREZZO"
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


# Il poster con la creatura che torna: nome, elemento, dove va, e sotto la
# sua firma e una riga in più.
func _show_creature(goes: String, extra: String, restart: bool) -> void:
	var line: MonsterData = _kind.monster if _kind != null else null
	var news: PackedStringArray = PackedStringArray()
	if _element_text(line) != "":
		news.append(_element_text(line))
	news.append("stadio 1")
	news.append(goes)
	var details: PackedStringArray = PackedStringArray()
	for element: TypeData in (line.elements() if line != null else []):
		if _keys.has(element):
			details.append(_keys[element])
	if line != null and _page == Page.OFFERS:
		if TechniqueInfo.nature_line(line) != "":
			details.append(TechniqueInfo.nature_line(line))
		for move: TechniqueData in line.signature_moves_at(0):
			var numbers: String = MoveChoice.numbers_line(move).to_lower()
			details.append("Firma ◆ %s%s" % [move.display_name, " · " + numbers if numbers != "" else ""])
	details.append(extra)
	_poster.show_before(null, "")
	_poster.detail_height = ChoicePoster.DETAIL_ROOM.y
	_poster.show_choice(_element_color(line), shown_creature_sprite(), PackedColorArray(), line.name_at(0) if line != null else (_kind.display_name if _kind != null else ""), " · ".join(news), "\n".join(details), restart)


# La fascia di un mostro nella pagina "chi lasci": dove sta, nome, passiva,
# livello e carte delle sue mosse.
func _add_monster_card(card_index: int, line: MonsterData) -> void:
	var slot: int = _card_monsters[card_index]
	var monster: MonsterData = _monsters[slot] if slot < _monsters.size() else null
	var in_reserve: bool = _reserve.has(slot)
	var same: bool = monster != null and line != null and monster == line
	var stage: int = _stages[slot] + 1 if slot < _stages.size() else 1
	var passive: PassiveData = _passives[slot] if slot < _passives.size() else null
	var facts: ChoiceFacts = ChoiceFacts.new()
	facts.tag = ("In riserva" if in_reserve else "In campo") + (" · stessa linea" if same else "")
	facts.who = "Stadio %d" % stage
	facts.title = _names[slot] if slot < _names.size() else "?"
	facts.sentence = "Passiva: %s" % (passive.display_name if passive != null else "nessuna")
	facts.add_row("Livello", "", str(_level_of(slot)))
	if _move_cards_taken.has(slot):
		facts.add_row("Carte sulle mosse", "", str(_move_cards_taken[slot]))
	var gems: PackedStringArray = _gems_of(slot)
	if not gems.is_empty():
		facts.add_row("Gemme sulle mosse", "", str(gems.size()))
	var card: ChoiceRibbon = ChoiceRibbon.new()
	card.ribbon_width = SLOT_WIDTH
	card.compact = true
	card.slim = _count >= SLIM_FROM
	card.setup(str(card_index + 1), _element_color(monster), _sprites[slot] if slot < _sprites.size() else null, facts, card_index * CARD_STAGGER)
	card.pressed.connect(func() -> void: _pick(card_index))
	card.mouse_entered.connect(func() -> void: _show_monster(card_index))
	var pieces: PackedStringArray = PackedStringArray(["[%d]" % (card_index + 1), "In riserva" if in_reserve else "In campo", facts.title])
	if same:
		pieces.append("◆ Stessa linea della creatura che torna")
	pieces.append("Stadio %d · Liv. %d" % [stage, _level_of(slot)])
	pieces.append(facts.sentence)
	if not gems.is_empty():
		pieces.append(", ".join(gems))
	_add_card(card, " | ".join(pieces))


# Mette in evidenza un mostro della pagina "chi lasci": il poster mostra lui
# (quello che si perderebbe) e, piccola con la freccia, la creatura che entra.
func _show_monster(card_index: int) -> void:
	if _page != Page.REPLACEMENT or card_index < 0 or card_index >= _card_monsters.size() or card_index == _highlight:
		return
	_highlight = card_index
	_light(card_index)
	var slot: int = _card_monsters[card_index]
	var monster: MonsterData = _monsters[slot] if slot < _monsters.size() else null
	var line: MonsterData = _kind.monster if _kind != null else null
	var passive: PassiveData = _passives[slot] if slot < _passives.size() else null
	var news: PackedStringArray = PackedStringArray()
	if _element_text(monster) != "":
		news.append(_element_text(monster))
	news.append("in riserva" if _reserve.has(slot) else "in campo")
	news.append("stadio %d" % (_stages[slot] + 1 if slot < _stages.size() else 1))
	news.append("livello %d" % _level_of(slot))
	var details: PackedStringArray = PackedStringArray()
	if passive != null:
		details.append("%s: %s" % [passive.display_name, passive.description])
	var gems: PackedStringArray = _gems_of(slot)
	if not gems.is_empty():
		details.append("Gemme che perdi: %s" % ", ".join(gems))
	details.append(WARNING_TEXT)
	_poster.detail_height = ChoicePoster.DETAIL_ROOM.y if gems.is_empty() else LINKS_DETAIL_HEIGHT
	_poster.show_choice(_element_color(monster), _sprites[slot] if slot < _sprites.size() else null, PackedColorArray(), _names[slot] if slot < _names.size() else "?", " · ".join(news), "\n".join(details))
	_poster.show_before(shown_creature_sprite(), "%s entra" % (line.name_at(0) if line != null else ""))


# Tiene accesa la fascia sotto il mouse (offerte e mostri; nelle mosse sono
# accese quelle scelte).
func _light(index: int) -> void:
	if _page == Page.MOVES:
		return
	for k: int in _card_buttons.size():
		_card_buttons[k].lit = k == index


func _add_card(card: ChoiceRibbon, text: String) -> void:
	_cards.add_child(card)
	_card_buttons.append(card)
	_card_texts.append(text)


func _clear_cards() -> void:
	for child: Node in _cards.get_children():
		_cards.remove_child(child)
		child.queue_free()
	_card_buttons.clear()
	_card_texts = PackedStringArray()


# Mette le fasce una sotto l'altra, ognuna un po' più a destra, e i comandi.
func _place_cards() -> void:
	# Chiamata anche mentre la schermata si sta costruendo: aspetta tutti i pezzi.
	if _cards == null or _confirm_button == null:
		return
	var middle: float = _cards.size.x * 0.5
	var offers: bool = _page == Page.OFFERS
	var from: Vector2 = OFFERS_AT if offers else SLOTS_AT
	var step: float = OFFER_STEP if offers else SLOT_STEP
	var gap: float = OFFER_GAP if offers else SLOT_GAP
	var y: float = from.y
	for k: int in _card_buttons.size():
		_card_buttons[k].position = Vector2(middle + from.x + step * k, y)
		y += _card_buttons[k].size.y + gap
	var right: float = middle + ChoiceHeader.RIGHT
	_decline_button.position = Vector2(HudCorner.clear_right(_cards.size, right, y + 4.0 + _decline_button.size.y) - _decline_button.size.x, y + 4.0)
	_back_button.position = _header.mini_position(_back_button.size)
	_moves_back_button.position = _header.mini_position(_moves_back_button.size)
	_confirm_button.position = Vector2(HudCorner.clear_right(_cards.size, right, y + 2.0 + ChoiceButton.BUTTON_SIZE.y) - ChoiceButton.BUTTON_SIZE.x, y + 2.0)


func _element_color(line: MonsterData) -> Color:
	return line.primary_type.color if line != null and line.primary_type != null else GOLD


func _element_text(line: MonsterData) -> String:
	if line == null:
		return ""
	var names: PackedStringArray = PackedStringArray()
	for element: TypeData in line.elements():
		names.append(element.display_name)
	return " / ".join(names)


# --- Costruzione ----------------------------------------------------------------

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
	_decline_button = _mini("4 / Esc", DECLINE_TEXT)
	_back_button = _mini("4 / Esc", "Indietro")
	_moves_back_button = _mini("4 / Esc", "Indietro")
	_confirm_button = ChoiceButton.new()
	_confirm_button.setup("Invio", "Stringi il patto", "", GOLD)
	_confirm_button.pressed.connect(_confirm_moves)
	_confirm_button.visible = false
	_screen.add_child(_confirm_button)
	_moves_offer = Label.new()
	_moves_offer.visible = false
	_screen.add_child(_moves_offer)


# Un comando piccolo per uscire dalla pagina (Rifiuta o Indietro).
func _mini(key: String, text: String) -> ChoiceMini:
	var mini: ChoiceMini = ChoiceMini.new()
	mini.setup(key, text)
	mini.pressed.connect(_leave)
	mini.visible = false
	_screen.add_child(mini)
	return mini


# Il velo: pieno fin sopra la striscia dei mostri, poi sfuma a niente.
func _draw_veil() -> void:
	var view: Vector2 = _veil.size
	var full: float = maxf(view.y - VEIL_FULL_ABOVE, 0.0)
	var ends: float = maxf(view.y - VEIL_ENDS_ABOVE, full)
	var clear: Color = Color(VEIL_COLOR, 0.0)
	_veil.draw_rect(Rect2(0.0, 0.0, view.x, full), VEIL_COLOR)
	_veil.draw_polygon(PackedVector2Array([Vector2(0.0, full), Vector2(view.x, full), Vector2(view.x, ends), Vector2(0.0, ends)]),
			PackedColorArray([VEIL_COLOR, VEIL_COLOR, clear, clear]))
