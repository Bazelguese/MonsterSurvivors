class_name LevelUpScreen
extends CanvasLayer
## La scelta delle carte a ogni livello: il gioco è fermo, si sceglie una
## carta con il clic o con i tasti 1, 2, 3; il tasto 4 rimescola.
## Finché è aperta ferma tutti i tasti del gioco.
## Dal 2026-12-28 in smalto (passo S4, bozzetto G4): a sinistra, su una scheggia
## di raggi, chi riceve la carta guardata (ChoiceHero: il mostro, i due elementi
## della reazione, il domatore); a destra le carte come lastre (ChoiceSlab), e
## quella guardata si apre e dice tutto. Si guarda col mouse, con W/S o con le
## frecce; anche Invio la prende. I numeri "prima › dopo" li prepara la
## progressione (CardData.facts). La squadra in basso resta accesa.
## Dal 2026-12-29 nella partita è girata dove si gioca: se c'è il regista (CardScene) la scheggia non si vede,
## chi riceve la carta è quello vero, in mezzo all'orda, e attorno c'è la cornice (CardFrame).

## Il giocatore ha scelto la carta in questa posizione.
signal card_picked(index: int)
## Il giocatore vuole altre carte.
signal reroll_requested
## Al regista: si guarda questa carta, di questi colori.
signal card_watched(index: int, card: CardData, tones: EnamelTones)

## Ritardo fra l'entrata di una carta e la successiva (secondi).
const CARD_STAGGER: float = 0.07
## Le lastre: da dove comincia la prima, quanto sono larghe, fin dove possono arrivare.
const CARDS_AT: Vector2 = Vector2(886.0, 176.0)
const CARD_WIDE: float = 956.0
const CARDS_END: float = 950.0
const TURNS: PackedFloat32Array = [-0.008, 0.007, -0.006]
const TITLE_AT: Vector2 = Vector2(872.0, 116.0)
const TITLE_SIZE: int = 116
const HINT_TEXT: String = "clic, il numero, o W S e Invio"
const HINT_SIZE: int = 28
## Girate dove si gioca: le lastre salgono, e il tasto per rimescolare sta nella banda nera.
const FILMED_UP: float = 62.0
const FILMED_REROLL: float = 1000.0
const REROLL_TEXT: String = "Rimescola, ne restano %d"
## La scheggia dei raggi.
const SHAPE: PackedVector2Array = [Vector2(-30, 150), Vector2(330, 40), Vector2(640, 110), Vector2(806, 60), Vector2(742, 470), Vector2(800, 800), Vector2(420, 868), Vector2(60, 846), Vector2(-30, 900)]

@onready var _screen: Control = %Screen
@onready var _ghosts: Control = %Ghosts

var _veil: ChoiceVeil = ChoiceVeil.new()
var _frame: CardFrame = CardFrame.new()
var _is_filmed: bool = false
var _is_framed: bool = false
var _cards: Array[CardData] = []
var _hero: ChoiceHero = ChoiceHero.new()
var _head: Control = Control.new()
var _head_sheet: EnamelSheet = EnamelSheet.new()
var _head_ink: Control = Control.new()
var _list: ChoiceList = ChoiceList.new()
var _reroll: ChoiceKey = ChoiceKey.new()
var _open: bool = false
var _count: int = 0
var _rerolls_left: int = 0
var _level: int = 0
# La schermata si apre adesso: il mostro entra da fuori.
var _is_opening: bool = false
var _tamer_face: Texture2D
var _tamer_cloth: EnamelTones


func _ready() -> void:
	_screen.visible = false
	_hero.shape = SHAPE
	_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_head.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_head_ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_head_ink.draw.connect(_write_title)
	_head.add_child(_head_sheet)
	_head.add_child(_head_ink)
	_list.turns = TURNS
	_list.ghosts = _ghosts
	_list.picked.connect(_pick)
	_list.pointed.connect(_on_pointed)
	_reroll.pressed.connect(_ask_reroll)
	add_child(_frame)
	move_child(_frame, 0)
	for part: Control in [_veil, _hero, _head, _list, _reroll]:
		_screen.add_child(part)


func _input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	if not _open:
		if _is_framed:
			# Presa la carta si guarda ancora un attimo.
			get_viewport().set_input_as_handled()
		return
	for k: int in _count:
		if event.is_action_pressed(StringName("pick_%d" % (k + 1))):
			_pick(k)
	if event.is_action_pressed(&"pick_4"):
		_ask_reroll()
	else:
		_list.press(event)
	# Mentre si sceglie, nessun tasto arriva al gioco.
	get_viewport().set_input_as_handled()


## Da collegare al segnale trial_changed di CardScene: sopra c'è una mossa da imparare provata sul campo, e si deve
## vedere il campo.
func on_trial_changed(active: bool, _lasting: float, _pace: float) -> void:
	_screen.modulate.a = 0.0 if active else 1.0


## Da collegare al segnale tamer_pictured dell'HUD: il volto del domatore com'è vestito, e la sua sciarpa.
func on_tamer_pictured(face: Texture2D, cloth: EnamelTones) -> void:
	_tamer_face = face
	_tamer_cloth = cloth


## Da collegare al segnale filming_changed del regista (CardScene), che arriva prima delle carte.
func on_filming_changed(active: bool) -> void:
	_is_filmed = active
	_veil.visible = not active
	if active:
		_hero.visible = false
		_head.visible = false


## Da collegare al segnale framing_changed del regista.
func on_framing_changed(active: bool) -> void:
	_is_framed = active
	_frame.show_frame(active)


## Da collegare al segnale flashed del regista.
func on_flashed(amount: float) -> void:
	_frame.on_flashed(amount)


## Da collegare al segnale cards_offered della progressione.
func on_cards_offered(level: int, cards: Array[CardData], targets: PackedStringArray, rerolls_left: int) -> void:
	# Carte rimaste da una proposta di prima (rimescolata fatta da fuori): cadono.
	_list.dismiss(-1)
	_count = cards.size()
	_cards = cards.duplicate()
	_rerolls_left = rerolls_left
	_is_opening = level != _level or not _open or not _hero.visible
	_level = level
	_open = true
	_screen.visible = true
	_show_all(true)
	_frame.set_level(_title())
	var slabs: Array[ChoiceSlab] = []
	for k: int in cards.size():
		slabs.append(_slab(k, cards[k], targets[k] if k < targets.size() else ""))
	_list.fill(slabs, CARDS_AT - Vector2(0.0, FILMED_UP if _is_filmed else 0.0), 0, CARD_STAGGER)
	_is_opening = false
	_reroll.setup("4", REROLL_TEXT % rerolls_left, rerolls_left > 0)
	_reroll.position = Vector2(1884.0 - _reroll.size.x, FILMED_REROLL if _is_filmed else 982.0)
	_head_sheet.begin()
	_head_sheet.commit()
	_head_ink.queue_redraw()


## Da collegare al segnale level_up_changed della progressione.
func on_level_up_changed(active: bool) -> void:
	if not active:
		_open = false
		_screen.visible = false
		_list.dismiss(-1)


## Le lastre delle carte proposte adesso, nell'ordine. Per le prove.
func shown_cards() -> Array[ChoiceSlab]:
	return _list.slabs()


## Il titolo, tutto maiuscolo. Per le prove.
func band_text() -> String:
	return _title().to_upper()


## La carta guardata. Per le prove.
func highlighted() -> int:
	return _list.cursor()


## Per le prove: chi riceve la carta, e la fila.
func hero() -> ChoiceHero:
	return _hero


func list() -> ChoiceList:
	return _list


func reroll_key() -> ChoiceKey:
	return _reroll


func frame() -> CardFrame:
	return _frame


func is_filmed() -> bool:
	return _is_filmed


func _title() -> String:
	return "Livello %d" % _level


# Presa una carta resta solo il velo: può aprirsi la mossa da imparare.
func _show_all(on: bool) -> void:
	_reroll.visible = on
	for part: Control in [_hero, _head]:
		part.visible = on and not _is_filmed


func _pick(index: int) -> void:
	if not _open or index < 0 or index >= _count:
		return
	# Niente si prende più finché non arrivano altre carte.
	_count = 0
	_rerolls_left = 0
	_list.dismiss(index)
	_show_all(false)
	card_picked.emit(index)


func _ask_reroll() -> void:
	if _open and _rerolls_left > 0:
		_list.dismiss(-1)
		reroll_requested.emit()


func _slab(index: int, data: CardData, target: String) -> ChoiceSlab:
	var facts: ChoiceFacts = data.facts
	if facts == null:
		# Una carta arrivata senza i suoi fatti (dalle prove): titolo, a chi va e frase.
		facts = ChoiceFacts.new()
		facts.title = data.display_name
		facts.who = target
		facts.sentence = data.description
	var slab: ChoiceSlab = ChoiceSlab.new()
	slab.key_text = str(index + 1)
	slab.facts = facts
	slab.sprite = data.monster_sprite
	slab.tones = _tones_of(facts)[0]
	slab.wide = CARD_WIDE
	# Chiusa: a chi va e che cos'è.
	var what: String = facts.subtitle if facts.subtitle != "" else ChoiceRibbon.sentence_case(facts.tag)
	var who: String = _who_of(facts)[0]
	slab.brief = who if what == "" or what == who else what if who == "" or who == facts.title else "%s  ·  %s" % [who, what]
	return slab


# I colori di una carta: l'elemento di chi la riceve, i due di una reazione, la sciarpa del domatore.
func _tones_of(facts: ChoiceFacts) -> Array[EnamelTones]:
	var out: Array[EnamelTones] = []
	if facts.element != null:
		out.append(Enamel.element(facts.element))
	elif facts.emblem.size() > 1:
		for color: Color in facts.emblem:
			out.append(Enamel.tinted(color))
	else:
		out.append(_tamer_cloth if _tamer_cloth != null and not facts.emblem.is_empty() else Enamel.CONFIG.charge)
	return out


# A chi va: il nome, e il resto ("Liv. 3").
static func _who_of(facts: ChoiceFacts) -> PackedStringArray:
	var pieces: PackedStringArray = facts.who.split(" · ", false)
	return PackedStringArray([pieces[0] if not pieces.is_empty() else facts.title, "  ·  ".join(pieces.slice(1))])


# Si guarda un'altra carta: accanto si vede chi la riceve.
func _on_pointed(index: int) -> void:
	var slab: ChoiceSlab = _list.slabs()[index]
	var facts: ChoiceFacts = slab.facts
	var who: PackedStringArray = _who_of(facts)
	if _is_filmed:
		var tones: EnamelTones = _tones_of(facts)[0]
		_frame.show_who(who[0], who[1], tones)
		card_watched.emit(index, _cards[index], tones)
		return
	var is_tamer: bool = slab.sprite == null and facts.emblem.size() == 1
	_hero.show_one(_tones_of(facts), _tamer_face if is_tamer else slab.sprite, who[0], who[1], _is_opening, false, is_tamer)


func _write_title() -> void:
	Enamel.write(_head_ink, TITLE_AT, _title(), TITLE_SIZE, Enamel.CONFIG.paper)
	# Accanto al titolo: a destra c'è il radar.
	Enamel.write(_head_ink, TITLE_AT + Vector2(Enamel.wide(_title(), TITLE_SIZE) + 56.0, 0.0), HINT_TEXT, HINT_SIZE, ChoiceSlab.DIM)
