class_name CampMenu
extends CanvasLayer
## La pagina Squadra della pausa (passo I4 dell'interfaccia): il bivacco (CampStage), e di fianco
## tutto quello che si sa di chi si guarda (CampPage). Il gioco intanto è fermo. Quando aprirla e
## chiuderla lo decide PauseMenu; qui stanno la squadra, che arriva dai segnali, i tasti e il mouse.

## Si vuole tornare indietro. Da collegare a PauseMenu.
signal back_wanted
## Per i suoni.
signal moved

## Sotto alla pausa (105), sopra a tutto il resto della partita.
const LAYER: int = 104
const EDGE: float = 64.0
const BOTTOM: float = 1046.0
const KEY_SIZE: int = 24
const KEY_OCHRE: Color = Color(0.941, 0.596, 0.173)

@export var config: CampConfig
@export var chart: TypeChart

@onready var _root: Control = $Root
@onready var _stage: CampStage = $Root/Stage
@onready var _page: CampPage = $Root/Page
@onready var _sheet: Control = $Root/Sheet

# La squadra, per numero di mostro, e chi sta dove.
var _known: Dictionary[int, CampMonster] = {}
var _present: PackedInt32Array = PackedInt32Array()
var _field: PackedInt32Array = PackedInt32Array()
var _reserve: PackedInt32Array = PackedInt32Array()
var _field_places: int = 0
var _reserve_places: int = 0
# Le mosse in campo, nell'ordine in cui le dice la squadra, e di chi sono.
var _moves: Array[CampMonster.Move] = []
var _owners: PackedInt32Array = PackedInt32Array()
## Quelli che si vedono, nell'ordine di A e D, e quale si guarda.
var _shown: Array[CampMonster] = []
var _at: int = 0
var _is_open: bool = false
var _look: TamerLook
var _age: float = 0.0
var _mouse: Vector2 = Vector2.INF
# I comandi in fondo che si possono premere col mouse: dove, e cosa fanno.
var _buttons: Array[Array] = []


func _ready() -> void:
	layer = LAYER
	visible = false
	_root.modulate.a = 0.0
	_page.tint(chart.elements())
	_sheet.draw.connect(_draw_sheet)
	set_process(false)


func _exit_tree() -> void:
	get_viewport().disable_3d = false


func _process(delta: float) -> void:
	_age += delta
	_root.modulate.a = move_toward(_root.modulate.a, 1.0 if _is_open else 0.0, delta / config.fade_seconds)
	# Coperto del tutto, il mondo della partita non serve disegnarlo.
	get_viewport().disable_3d = _is_open and _root.modulate.a >= 1.0
	_sheet.queue_redraw()
	if not _is_open and _root.modulate.a <= 0.0:
		visible = false
		_stage.stop()
		set_process(false)


# Mentre è aperta nessun tasto e nessun clic arriva al gioco o alla pausa.
func _input(event: InputEvent) -> void:
	if not _is_open:
		return
	if event is InputEventMouseMotion:
		_mouse = (event as InputEventMouseMotion).position
		return
	get_viewport().set_input_as_handled()
	if event is InputEventMouseButton:
		_on_click(event as InputEventMouseButton)
	elif event.is_action_pressed(&"pause_menu"):
		back_wanted.emit()
	else:
		for way: Array in [[&"move_left", &"ui_left", -1], [&"move_up", &"ui_up", -1], [&"move_right", &"ui_right", 1], [&"move_down", &"ui_down", 1]]:
			if event.is_action_pressed(way[0], true) or event.is_action_pressed(way[1], true):
				step(way[2])
				return


# --- Aprire e guardare --------------------------------------------------------------------

## Da collegare al segnale squad_wanted della pausa.
func on_squad_wanted(active: bool) -> void:
	_is_open = active
	if not active:
		return
	_shown = _gathered()
	_at = 0
	_age = 0.0
	_mouse = Vector2.INF
	_stage.open(_shown, _at)
	_page.show_monster(_shown[_at])
	visible = true
	set_process(true)


func step(way: int) -> void:
	look_at_monster(posmod(_at + way, _shown.size()))


func look_at_monster(which: int) -> void:
	if which == _at:
		return
	_at = which
	_stage.look(_at)
	_page.show_monster(_shown[_at])
	moved.emit()


# Chi è in campo, poi chi è in riserva, poi chi è via.
func _gathered() -> Array[CampMonster]:
	var all: Array[CampMonster] = []
	var away: PackedInt32Array = PackedInt32Array()
	for index: int in _present:
		if not _field.has(index) and not _reserve.has(index):
			away.append(index)
	for group: Array in [[_field, CampMonster.Where.FIELD], [_reserve, CampMonster.Where.RESERVE], [away, CampMonster.Where.AWAY]]:
		for index: int in group[0]:
			if _present.has(index):
				var monster: CampMonster = _of(index)
				monster.where = group[1]
				monster.moves.assign(range(_moves.size()).filter(func(k: int) -> bool: return _owners[k] == index).map(func(k: int) -> CampMonster.Move: return _moves[k]))
				all.append(monster)
	return all


func _of(index: int) -> CampMonster:
	if not _known.has(index):
		_known[index] = CampMonster.new()
		_known[index].index = index
	return _known[index]


# Il mouse non sceglie passando, perché chi si guarda si sposta davvero: ci vuole un clic.
func _on_click(click: InputEventMouseButton) -> void:
	if not click.pressed:
		return
	if click.button_index == MOUSE_BUTTON_RIGHT:
		back_wanted.emit()
	elif click.button_index == MOUSE_BUTTON_LEFT and _age >= config.click_wait:
		for button: Array in _buttons:
			if (button[0] as Rect2).has_point(click.position):
				(button[1] as Callable).call()
				return
		var under: int = _under(click.position)
		if under >= 0:
			look_at_monster(under)


# Chi c'è sotto un punto: lui, o il suo nome.
func _under(at: Vector2) -> int:
	var tags: Array[Rect2] = tag_rects()
	for k: int in tags.size():
		if tags[k].has_point(at):
			return k
	return _stage.monster_at(at) if at.x < config.page_left else -1


# --- Per le prove --------------------------------------------------------------------------

func is_open() -> bool:
	return _is_open


func shown() -> Array[CampMonster]:
	return _shown


func looked() -> CampMonster:
	return _shown[_at] if _at < _shown.size() else null


func page() -> CampPage:
	return _page


func stage() -> CampStage:
	return _stage


func buttons() -> Array[Array]:
	return _buttons


# --- Collegamenti ---------------------------------------------------------------------------

## Da collegare al segnale look_chosen della schermata della squadra, che arriva prima della classe.
func on_look_chosen(look: TamerLook) -> void:
	_look = look


func on_class_chosen(tamer_class: ClassData) -> void:
	_stage.wear(_look, tamer_class)


## Da techniques_ready e techniques_changed della squadra: chi c'è e con che mosse. Le mosse sono
## quelle in campo, quindi i loro numeri restano sempre quelli di adesso.
func on_techniques_changed(techniques: Array[TechniqueData], owners: Array[MonsterData], slots: PackedInt32Array) -> void:
	_moves.clear()
	_owners = slots.duplicate()
	_present.clear()
	for k: int in techniques.size():
		var move: CampMonster.Move = CampMonster.Move.new()
		move.data = techniques[k]
		_moves.append(move)
		_of(slots[k]).data = owners[k]
		if not _present.has(slots[k]):
			_present.append(slots[k])
	_present.sort()


func on_technique_upgrades_changed(upgrades: Array) -> void:
	for k: int in mini(upgrades.size(), _moves.size()):
		_moves[k].cards = upgrades[k]


func on_technique_gems_changed(gems: Array[MoveGemData]) -> void:
	for k: int in mini(gems.size(), _moves.size()):
		_moves[k].gem = gems[k]


func on_monster_names_changed(names: PackedStringArray) -> void:
	for index: int in names.size():
		_of(index).display_name = names[index]


func on_monster_sprites_changed(sprites: Array[Texture2D]) -> void:
	for index: int in sprites.size():
		_of(index).picture = sprites[index]


func on_monster_stages_changed(stages: PackedInt32Array) -> void:
	for index: int in stages.size():
		_of(index).stage = stages[index]


func on_passives_changed(passives: Array[PassiveData]) -> void:
	for index: int in passives.size():
		_of(index).passive = passives[index]


func on_monster_level_changed(monster: int, level: int, _xp: float, _needed: float) -> void:
	_of(monster).level = level


func on_monster_life_changed(monster: int, life: float, max_life: float) -> void:
	_of(monster).life = life
	_of(monster).max_life = max_life


func on_monster_knocked_out(monster: int) -> void:
	_of(monster).is_down = true


func on_monster_revived(monster: int, _by_tamer: bool) -> void:
	_of(monster).is_down = false


func on_goal_progress_changed(monster: int, text: String) -> void:
	_of(monster).goal = text


func on_evolution_progress_changed(monster: int, text: String) -> void:
	_of(monster).growth = text


func on_field_changed(field: PackedInt32Array, reserve: PackedInt32Array) -> void:
	_field = field
	_reserve = reserve


func on_places_changed(field_places: int, reserve_places: int, _more_field: bool, _more_reserve: bool) -> void:
	_field_places = field_places
	_reserve_places = reserve_places


# --- Le scritte sopra la scena ----------------------------------------------------------------

## Dove stanno i nomi adesso: sopra la testa, più su se ne coprirebbero un altro (vuoto = chi si
## guarda, che il nome ce l'ha di fianco, e chi sta ancora balzando al suo posto).
func tag_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for k: int in _shown.size():
		var rect: Rect2 = Rect2()
		if k != _at and _stage.is_settled(k):
			rect.size = Vector2(maxf(_wide(MenuPage.NAME_FONT, _shown[k].display_name, config.name_size), _wide(ElectricUi.small_font(), _shown[k].tag(), config.tag_size)), config.name_size + config.tag_size * 1.1)
			var body: Rect2 = _stage.body_of(k)
			rect.position = Vector2(clampf(body.get_center().x - rect.size.x * 0.5, 8.0, config.page_left - 30.0 - rect.size.x), maxf(body.position.y - config.name_gap - rect.size.y, 8.0))
			for other: Rect2 in rects:
				if other.size != Vector2.ZERO and rect.grow(4.0).intersects(other):
					rect.position.y = other.position.y - rect.size.y - 4.0
		rects.append(rect)
	return rects


func _draw_sheet() -> void:
	var font: Font = ElectricUi.small_font()
	var tags: Array[Rect2] = tag_rects()
	var under: int = _under(_mouse) if _is_open and _mouse != Vector2.INF else -1
	for k: int in tags.size():
		if tags[k].size == Vector2.ZERO:
			continue
		var lit: bool = _shown[k].where == CampMonster.Where.FIELD and not _shown[k].is_down
		var middle: float = tags[k].get_center().x
		var said: String = _shown[k].tag()
		_write(MenuPage.NAME_FONT, Vector2(middle - _wide(MenuPage.NAME_FONT, _shown[k].display_name, config.name_size) * 0.5, tags[k].position.y + config.name_size * 0.82), _shown[k].display_name, config.name_size, KEY_OCHRE if k == under else MenuPage.BONE if lit else MenuPage.FAINT)
		_write(font, Vector2(middle - _wide(font, said, config.tag_size) * 0.5, tags[k].end.y - config.tag_size * 0.15), said, config.tag_size, MenuPage.BONE if lit else MenuPage.FAINT)
	_write(font, Vector2(EDGE, 62.0), _count(), KEY_SIZE, MenuPage.FAINT)
	_buttons.clear()
	var at: Vector2 = Vector2(EDGE, BOTTOM)
	for word: Array in [["A D", "chi guardi", step.bind(1)], ["ESC", "indietro", back_wanted.emit]]:
		if word[0] == "A D" and _shown.size() < 2:
			continue
		var from: float = at.x
		_write(font, at, word[0], KEY_SIZE, KEY_OCHRE)
		at.x += _wide(font, word[0], KEY_SIZE) + 8.0
		_write(font, at, word[1], KEY_SIZE, MenuPage.FAINT)
		at.x += _wide(font, word[1], KEY_SIZE)
		_buttons.append([Rect2(from - 10.0, BOTTOM - 28.0, at.x - from + 20.0, 40.0), word[2]])
		at.x += 34.0


# Quanti sono e quanti posti restano.
func _count() -> String:
	var said: String = "In campo %d su %d" % [_field.size(), _field_places]
	return said if _reserve_places <= 0 else "%s, in riserva %d su %d" % [said, _reserve.size(), _reserve_places]


func _wide(font: Font, text: String, size: int) -> float:
	return ElectricUi.text_width(font, text, size)


func _write(font: Font, at: Vector2, text: String, size: int, color: Color) -> void:
	_sheet.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, 8, Color(0.0, 0.0, 0.0, 0.75))
	_sheet.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, color)
