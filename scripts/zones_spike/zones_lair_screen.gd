class_name ZonesLairScreen
extends CanvasLayer
## La conferma prima di entrare nella tana (prova sulla brughiera), nella veste smalto dal passo S6: il boss in
## mezzo a una bocca coi denti, ai lati "Entra adesso" e "Non ancora" coi numeri del boss di adesso e di quando
## arriva da solo (ZonesLairBoard). Si guarda col mouse, A/D o le frecce; clic, 1-2 o Invio sceglie; Esc = non
## ancora. Gira a tempo reale; chi fa scendere dal gigante è ZonesLair.

signal entered
signal left
signal choice_changed(added: bool)
## Seme testardo: il segno con cui il boss comincia il duello.
signal mark_chosen(element: TypeData)

@export var config: ZonesConfig
@export var chart: TypeChart

const ACCEPT_DELAY: float = 0.3
const BACK_AT: Vector2 = Vector2(1866.0, 978.0)
## I numeri che stanno in grande, uno di fronte all'altro; gli altri fatti stanno sotto il boss.
const BIG_ROWS: PackedStringArray = ["Vita", "Forza dei colpi"]
## Partendo da soli: quello che nella partita non succede, e nel duello sì.
const ALONE_TEXT: String = "Hai un mostro solo: nel duello, se va a terra è finita."

var _screen: Control
var _board: ZonesLairBoard
var _back: ChoiceKey
var _facts: Array[ChoiceFacts] = []
# Quello che si sa del boss.
var _sight: ZonesReveal.Sight = ZonesReveal.Sight.new()
var _open_seconds: float = -1.0
# Quanta vita gli resta con la vena del cuore spezzata, e i nomi di quelle spezzate.
var _heart: float = 1.0
var _veins: PackedStringArray = PackedStringArray()
# Seme testardo: gli elementi fra cui scegliere, e se la pagina aperta è quella.
var _seeds: Array[TypeData] = []
var _marking: bool = false
# I numeri dell'ultima conferma, per tornarci.
var _asked: Array = []
var _alone: bool = false


func _ready() -> void:
	layer = 116
	_screen = Control.new()
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_screen)
	_screen.add_child(ChoiceVeil.new())
	_board = ZonesLairBoard.new()
	_board.picked.connect(_pick)
	_screen.add_child(_board)
	_back = ChoiceKey.new()
	_back.pressed.connect(_go_back)
	_screen.add_child(_back)
	_screen.visible = false


func _process(delta: float) -> void:
	if is_open():
		_open_seconds += delta


func _input(event: InputEvent) -> void:
	if not is_open() or not event is InputEventKey:
		return
	# Mentre si sceglie, nessun tasto arriva al gioco.
	get_viewport().set_input_as_handled()
	if _board.press(event):
		return
	for k: int in _facts.size():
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


## Per le prove: quello che dicono le due strade (o i segni), e lo sfondo.
func facts() -> Array:
	return _facts


func board() -> ZonesLairBoard:
	return _board


func choice_count() -> int:
	return _facts.size() if is_open() else 0


func look_at_choice(k: int) -> void:
	_board.point(k)


func shown_keys() -> Array[ChoiceKey]:
	return [_back]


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


# Seme testardo: prima di scendere, il segno che il boss avrà addosso.
func _offer_marks() -> void:
	_marking = true
	_facts = []
	var marks: Array[ZonesLairBoard.Mark] = []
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
		_facts.append(what)
		var mark: ZonesLairBoard.Mark = ZonesLairBoard.Mark.new()
		mark.name = _seeds[k].display_name
		mark.tones = Enamel.element(_seeds[k])
		mark.lines = [["Il boss comincia il duello col segno %s." % _seeds[k].display_name, Enamel.CONFIG.paper], [what.sentence, Enamel.CONFIG.bright]]
		marks.append(mark)
	_board.show_marks(marks, "Che segno gli lasci?", "Seme testardo")
	_back.setup("Esc", "Indietro")
	_place_back()
	_open_seconds = 0.0


## Da ZonesLair.
func on_confirm_offered(life: float, damage: float, standing: int, prizes_left: int, altars_left: int) -> void:
	_asked = [life, damage, standing, prizes_left, altars_left]
	_marking = false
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
	_facts = [enter, wait]
	var colors: EnamelConfig = Enamel.CONFIG
	var ways: Array[ZonesLairBoard.Way] = []
	for k: int in 2:
		var way: ZonesLairBoard.Way = ZonesLairBoard.Way.new()
		way.title = _facts[k].title
		way.when = ["Il boss adesso", "Il boss alle %d:%02d, da solo" % [int(config.boss_grows.y) / 60, int(config.boss_grows.y) % 60]][k]
		for row: PackedStringArray in _facts[k].rows:
			if row[0] in BIG_ROWS:
				way.numbers.append(PackedStringArray([row[0], row[2]]))
		way.lines.append([_facts[k].sentence, colors.paper])
		way.lines.append([["Prima fallo cadere nella tana, poi comincia il duello, con lui a terra.", "La tana resta aperta: torna quando vuoi."][k], colors.paper])
		if k == 0 and _alone:
			way.lines.append([ALONE_TEXT, colors.bright])
		if k == 0:
			way.lines.append(["Non si torna indietro.", colors.danger])
		ways.append(way)
	_board.show_ways(ways, "La tana del boss", "Entri?", _sight.display_name, _known(enter), _sight.portrait)
	_back.setup("Esc", "Non ancora")
	_place_back()
	_open_seconds = 0.0
	_screen.visible = true


# Quello che si sa del boss, sotto di lui: elementi, debolezze, vene, regola.
func _known(enter: ChoiceFacts) -> Array[Array]:
	var colors: EnamelConfig = Enamel.CONFIG
	var out: Array[Array] = [[_sight.element_names(), Enamel.tinted(ZonesLair.COLOR).tones[4]]]
	for row: PackedStringArray in enter.rows:
		if not row[0] in BIG_ROWS and row[2] != "":
			out.append(["%s: %s" % [row[0], row[2]], colors.bright if row[0] == "Debole a" else colors.paper])
	return out


func _place_back() -> void:
	_back.position = BACK_AT - Vector2(_back.size.x, 0.0)


static func _left_behind(standing: int, prizes_left: int, altars_left: int) -> String:
	var parts: PackedStringArray = PackedStringArray()
	if standing > 0:
		parts.append("una roccaforte da liberare" if standing == 1 else "%d roccaforti da liberare" % standing)
	if prizes_left > 0:
		parts.append("un premio acceso" if prizes_left == 1 else "%d premi accesi" % prizes_left)
	if altars_left > 0:
		parts.append("un altare col suo cimelio" if altars_left == 1 else "%d altari coi loro cimeli" % altars_left)
	return "Niente da prendere là fuori: è il momento." if parts.is_empty() else "Lasci indietro %s." % ZonesReveal.listed(Array(parts))


func _pick(index: int) -> void:
	if not is_open() or _open_seconds < ACCEPT_DELAY or index >= _facts.size():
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
