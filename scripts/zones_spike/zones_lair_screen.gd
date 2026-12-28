class_name ZonesLairScreen
extends CanvasLayer
## La conferma prima di entrare nella tana (prova sulla brughiera), nello stile delle
## altre schermate: a sinistra il poster del boss, a destra "Entra adesso" e "Non
## ancora", coi numeri del boss di adesso e di quando arriva da solo. Gira a tempo
## reale; chi fa scendere dal gigante è ZonesLair.

signal entered
signal left
signal choice_changed(added: bool)
## Seme testardo: il segno con cui il boss comincia il duello.
signal mark_chosen(element: TypeData)

@export var config: ZonesConfig
@export var chart: TypeChart

const CARDS_AT: Vector2 = Vector2(-230.0, 250.0)
const CARD_WIDTH: float = 1040.0
const CARD_STEP: float = 40.0
const CARD_GAP: float = 18.0
const STAGGER: float = 0.06
const ACCEPT_DELAY: float = 0.3
const VEIL: Color = Color(0.03, 0.04, 0.08, 0.9)
const VEIL_FULL_ABOVE: float = 330.0
const VEIL_ENDS_ABOVE: float = 190.0
## Partendo da soli: quello che nella partita non succede, e nel duello sì.
const ALONE_TEXT: String = "Hai un mostro solo: nel duello, se va a terra è finita."
const CALM: Color = Color(0.5, 0.62, 0.78)

var _screen: Control
var _veil: Control
var _poster: ChoicePoster
var _header: ChoiceHeader
var _cards: Control
var _back: ChoiceMini
var _ribbons: Array[ChoiceRibbon] = []
# Quello che si sa del boss.
var _sight: ZonesReveal.Sight = ZonesReveal.Sight.new()
var _open_seconds: float = -1.0
# Quanta vita gli resta con la vena del cuore spezzata, e i nomi di quelle spezzate.
var _heart: float = 1.0
var _veins: PackedStringArray = PackedStringArray()
var _sentences: PackedStringArray = PackedStringArray()
# Seme testardo: gli elementi fra cui scegliere, e se la pagina aperta è quella.
var _seeds: Array[TypeData] = []
var _marking: bool = false
# I numeri dell'ultima conferma, per tornarci.
var _asked: Array = []
var _alone: bool = false


func _ready() -> void:
	layer = 116
	_screen = _layer_of(Control.new(), self)
	_screen.theme = ElectricUi.theme()
	_veil = _layer_of(Control.new(), _screen)
	_veil.mouse_filter = Control.MOUSE_FILTER_STOP
	_veil.draw.connect(_draw_veil)
	_poster = _layer_of(ChoicePoster.new(), _screen)
	_header = _layer_of(ChoiceHeader.new(), _screen)
	_cards = _layer_of(Control.new(), _screen)
	_cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cards.resized.connect(_place)
	_back = ChoiceMini.new()
	_back.pressed.connect(_go_back)
	_screen.add_child(_back)
	_screen.visible = false


func _layer_of(sheet: Control, parent: Node) -> Control:
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(sheet)
	return sheet


func _process(delta: float) -> void:
	if is_open():
		_open_seconds += delta


func _input(event: InputEvent) -> void:
	if not is_open() or not event is InputEventKey:
		return
	# Mentre si sceglie, nessun tasto arriva al gioco.
	get_viewport().set_input_as_handled()
	for k: int in _ribbons.size():
		if event.is_action_pressed(StringName("pick_%d" % (k + 1))):
			_pick(k)
			return
	if event.is_action_pressed(&"pact_back"):
		_go_back()


# Dal segno si torna alla conferma, dalla conferma alla mappa.
func _go_back() -> void:
	if _marking:
		on_confirm_offered.callv(_asked)
	else:
		_pick(1)


func is_open() -> bool:
	return _open_seconds >= 0.0


## Per le prove: quello che dicono le due fasce.
func facts() -> Array:
	return _ribbons.map(func(ribbon: ChoiceRibbon) -> ChoiceFacts: return ribbon.facts)


## Per le prove: la frase del poster con questa fascia accesa.
func sentence(index: int) -> String:
	return _sentences[index]


func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn


## Da ZonesReveal.
func on_sight_changed(sight: ZonesReveal.Sight) -> void:
	_sight = sight


## Da ZonesErrands.
func on_heart_broken(life: float) -> void:
	_heart *= life


func on_vein_broken(called: String) -> void:
	_veins.append(called)


## Da ZonesRelics: col Seme testardo, gli elementi della squadra in campo.
func on_seed_elements_changed(elements: Array[TypeData]) -> void:
	_seeds = elements


## Da MonsterHealth, nella prova "partire da soli".
func on_alone_changed(alone: bool) -> void:
	_alone = alone


## Vero se si sta scegliendo il segno (per le prove).
func is_marking() -> bool:
	return is_open() and _marking


func _clear() -> void:
	for ribbon: ChoiceRibbon in _ribbons:
		_cards.remove_child(ribbon)
		ribbon.queue_free()
	_ribbons.clear()


# Seme testardo: prima di scendere, il segno che il boss avrà addosso.
func _offer_marks() -> void:
	_marking = true
	_clear()
	_sentences = PackedStringArray()
	for k: int in _seeds.size():
		var what: ChoiceFacts = ChoiceFacts.new()
		what.tag = "Seme testardo"
		what.who = "Segno sul boss"
		what.title = _seeds[k].display_name
		var found: PackedStringArray = PackedStringArray()
		for reaction: ReactionData in chart.reactions:
			var other: TypeData = reaction.element_b if reaction.element_a == _seeds[k] else (reaction.element_a if reaction.element_b == _seeds[k] else null)
			if other != null and _seeds.has(other):
				found.append("%s con %s" % [reaction.display_name, other.display_name])
		what.sentence = "In squadra: %s." % ", ".join(found) if not found.is_empty() else "Nessun altro in campo reagisce con questo segno."
		_sentences.append("Il boss comincia il duello col segno %s." % _seeds[k].display_name)
		_add(k, _seeds[k].color, what, true)
	_header.announce("Che segno gli lasci?", "Clic o tasti 1-%d" % _seeds.size(), true, ChoiceHeader.NORMAL_SIZE, 190.0)
	_back.setup("Esc", "Indietro")
	_open_seconds = 0.0
	_place()
	_light(0)


## Da ZonesLair.
func on_confirm_offered(life: float, damage: float, standing: int, prizes_left: int, altars_left: int) -> void:
	_asked = [life, damage, standing, prizes_left, altars_left]
	_marking = false
	_clear()
	var enter: ChoiceFacts = ChoiceFacts.new()
	enter.tag = "Non si torna indietro"
	enter.who = "Boss adesso"
	enter.title = "Entra adesso"
	enter.add_row("Vita", "", str(roundi(config.boss.max_hp * life)))
	enter.add_row("Forza dei colpi", "", "%d%%" % roundi(damage * 100.0))
	if not _veins.is_empty():
		enter.add_row("Vene", "", ZonesReveal.listed(Array(_veins)))
	enter.add_row("Debole a", "", _sight.weak_names())
	if _sight.notches > 0:
		enter.add_row("Squilibrio", "", "già preso %d" % _sight.notches)
	enter.sentence = _left_behind(standing, prizes_left, altars_left)
	var wait: ChoiceFacts = ChoiceFacts.new()
	wait.tag = "Arriva da solo"
	wait.who = "Boss alle %d:%02d" % [int(config.boss_grows.y) / 60, int(config.boss_grows.y) % 60]
	wait.title = "Non ancora"
	wait.add_row("Vita", "", str(roundi(config.boss.max_hp * config.boss_life.y * _heart)))
	wait.add_row("Forza dei colpi", "", "%d%%" % roundi(config.boss_damage.y * 100.0))
	if not _sight.rule.is_empty():
		enter.add_row("Regola", "", _sight.rule)
	wait.sentence = "La squadra può ancora crescere, ma dalle %d:%02d cresce anche lui." % [int(config.boss_grows.x) / 60, int(config.boss_grows.x) % 60]
	_sentences = PackedStringArray(["Prima fallo cadere nella tana, poi comincia il duello, con lui a terra.%s" % (" " + ALONE_TEXT if _alone else ""), "La tana resta aperta: torna quando vuoi."])
	_add(0, ZonesLair.COLOR, enter)
	_add(1, CALM, wait)
	_header.announce("La tana del boss", "Entri? · clic o tasti 1-2", true, ChoiceHeader.NORMAL_SIZE, 190.0)
	_back.setup("Esc", "Non ancora")
	_open_seconds = 0.0
	_screen.visible = true
	_place()
	_light(0, true)


static func _left_behind(standing: int, prizes_left: int, altars_left: int) -> String:
	var parts: PackedStringArray = PackedStringArray()
	if standing > 0:
		parts.append("una roccaforte da liberare" if standing == 1 else "%d roccaforti da liberare" % standing)
	if prizes_left > 0:
		parts.append("un premio acceso" if prizes_left == 1 else "%d premi accesi" % prizes_left)
	if altars_left > 0:
		parts.append("un altare col suo cimelio" if altars_left == 1 else "%d altari coi loro cimeli" % altars_left)
	return "Niente da prendere là fuori: è il momento." if parts.is_empty() else "Lasci indietro %s." % ZonesReveal.listed(Array(parts))


func _add(index: int, color: Color, what: ChoiceFacts, low: bool = false) -> void:
	var ribbon: ChoiceRibbon = ChoiceRibbon.new()
	ribbon.compact = low
	ribbon.ribbon_width = CARD_WIDTH
	ribbon.setup(str(index + 1), color, null, what, index * STAGGER)
	ribbon.pressed.connect(func() -> void: _pick(index))
	ribbon.mouse_entered.connect(func() -> void: _light(index))
	_cards.add_child(ribbon)
	_ribbons.append(ribbon)


func _place() -> void:
	var y: float = CARDS_AT.y
	for k: int in _ribbons.size():
		_ribbons[k].position = Vector2(_cards.size.x * 0.5 + CARDS_AT.x + CARD_STEP * k, y)
		y += _ribbons[k].size.y + CARD_GAP
	if _back != null:
		_back.position = _header.mini_position(_back.size)


func _light(index: int, restart: bool = false) -> void:
	for k: int in _ribbons.size():
		_ribbons[k].lit = k == index
	_poster.show_choice(ZonesLair.COLOR.darkened(0.25), _sight.portrait, PackedColorArray(), _sight.display_name, _sight.element_names(), _sentences[index], restart)


func _pick(index: int) -> void:
	if not is_open() or _open_seconds < ACCEPT_DELAY:
		return
	if _marking:
		mark_chosen.emit(_seeds[index])
		index = 0
	elif index == 0 and _seeds.size() > 1:
		choice_changed.emit(true)
		_offer_marks()
		return
	_open_seconds = -1.0
	_screen.visible = false
	choice_changed.emit(index == 0)
	if index == 0:
		entered.emit()
	else:
		left.emit()


# Pieno fin sopra la striscia dei mostri, che resta accesa: dice come sta la squadra.
func _draw_veil() -> void:
	var view: Vector2 = _veil.size
	var full: float = maxf(view.y - VEIL_FULL_ABOVE, 0.0)
	var ends: float = maxf(view.y - VEIL_ENDS_ABOVE, full)
	_veil.draw_rect(Rect2(0.0, 0.0, view.x, full), VEIL)
	_veil.draw_polygon(PackedVector2Array([Vector2(0.0, full), Vector2(view.x, full), Vector2(view.x, ends), Vector2(0.0, ends)]),
			PackedColorArray([VEIL, VEIL, Color(VEIL, 0.0), Color(VEIL, 0.0)]))
