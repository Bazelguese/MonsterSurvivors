class_name FruitPanel
extends CanvasLayer
## Pannello di prova (F5): dà ai mostri i frutti che cambiano l'attacco base, finché non ci saranno
## gli alberi. Il gioco va avanti: si guarda subito cosa succede. I frutti stanno a pagine, una per
## parte del colpo (FruitData.page). Da aperto si tiene 1-9, E, Q e X;
## da chiuso, nel Focus o davanti a una scelta, non tocca niente. Vale nella partita e nel duello di prova.

signal eat_wanted(monster: int, fruit: FruitData)
signal empty_wanted(monster: int)

## Nella partita sta in basso a destra, su due colonne, per non coprire chi attacca; nel duello in
## alto, su una (le sue frasi sono più lunghe). Dove, quanto è larga una colonna, quante righe.
const PLAY_AT: Vector2 = Vector2(536.0, 732.0)
const PLAY_COLUMN: float = 685.0
const PLAY_ROWS: int = 5
const DUEL_AT: Vector2 = Vector2(510.0, 112.0)
const DUEL_COLUMN: float = 870.0
const ROW: float = 33.0
## La riga di un frutto, alta quanto la sua foto.
const TALL: float = 42.0
const TEXT: int = 24
const NOT_YET: String = "arriva col prossimo passo"
const FULL: String = "è pieno: X lo svuota"
const RIPE: String = "maturo"
const PAGES: PackedStringArray = ["Quanti sono", "Come sono fatti", "Che strada fanno", "Cosa succede quando toccano", "Cosa lasciano addosso", "Come fermano, e cosa resta", "Cosa sono"]

@export var config: FruitConfig
## Si leggono gli effetti del duello invece di quelli dell'orda.
@export var in_duel: bool = false

var _monsters: Array[MonsterData] = []
var _stages: PackedInt32Array = PackedInt32Array()
## Per mostro, i suoi FruitRecipe.Eaten.
var _eaten: Array = []
## Per mostro, quelli usciti a caso adesso (Macedonia).
var _drawn: Dictionary[int, Array] = {}
var _who: int = 0
var _page: int = 0
var _open: bool = false
var _busy: bool = false
var _said: String = ""
## Le foto della pagina aperta (null = non ce l'ha ancora). Si leggono lì, e chiuso si lasciano andare.
var _photos: Array[Texture2D] = []
@onready var _board: Control = $Board


func _ready() -> void:
	add_to_group(HudCurtain.IN_FOCUS)
	add_to_group(HudCurtain.IN_BURST)
	_board.visible = false
	_board.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS  # foto da 256 disegnate a 42
	_board.draw.connect(_draw_board)


func is_open() -> bool:
	return _open


func _input(event: InputEvent) -> void:
	if _monsters.is_empty() or not event is InputEventKey or _busy or not visible:
		return
	if event.is_action_pressed(&"debug_fruits"):
		_open = not _open
		_said = ""
		_look_up()
		_tell()
		get_viewport().set_input_as_handled()
		return
	var code: Key = (event as InputEventKey).physical_keycode
	var digit: int = code - KEY_1
	var ours: bool = (digit >= 0 and digit < 9) or code in [KEY_E, KEY_Q, KEY_X]
	if not _open or not ours:
		return
	get_viewport().set_input_as_handled()
	if not event.is_pressed() or event.is_echo():
		return
	match code:
		KEY_E:
			_who = (_who + 1) % _monsters.size()
			_said = ""
		KEY_X:
			_said = "a digiuno"
			empty_wanted.emit(_who)
		KEY_Q:
			# E intanto non parte l'All-Out.
			_page = (_page + 1) % page_count()
			_said = ""
			_look_up()
		_:
			if digit < shown().size():
				_give(shown()[digit])
	_tell()


## Le foto dei frutti di questa pagina, nello stesso ordine.
func photos() -> Array[Texture2D]:
	return _photos


func _look_up() -> void:
	_photos.clear()
	if _open:
		for fruit: FruitData in shown():
			_photos.append(fruit.photo())


## Quante pagine ci sono, e i frutti di quella aperta.
func page_count() -> int:
	return config.fruits[-1].page + 1


func shown() -> Array[FruitData]:
	return config.fruits.filter(func(fruit: FruitData) -> bool: return fruit.page == _page)


# Lo dà, se il mostro può mangiarlo; se no dice perché.
func _give(fruit: FruitData) -> void:
	if _monsters[_who].base_shot == null:
		_said = NOT_YET
		return
	var had: FruitRecipe.Eaten = null
	for one: FruitRecipe.Eaten in _of(_who):
		had = one if one.fruit == fruit else had
	if had != null and had.ripe:
		_said = "%s è già %s" % [fruit.display_name, RIPE]
	elif had == null and _of(_who).size() >= _slots():
		_said = FULL
	else:
		_said = "%s: %s!" % [fruit.display_name, RIPE if had != null else "mangiato"]
		eat_wanted.emit(_who, fruit)


func _of(monster: int) -> Array:
	return _eaten[monster] if monster < _eaten.size() else []


func _slots() -> int:
	var slots: PackedInt32Array = _monsters[_who].fruit_slots
	return slots[clampi(_stages[_who] if _who < _stages.size() else 0, 0, slots.size() - 1)]


## L'ultima risposta (prove).
func said() -> String:
	return _said


func _tell() -> void:
	if _board == null:
		return  # la partita parla prima che il pannello sia pronto
	_board.visible = _open and not _busy
	_board.queue_redraw()


# --- Collegamenti ---

## Da collegare al segnale squad_chosen della schermata della squadra.
func on_squad_chosen(monsters: Array[MonsterData]) -> void:
	_monsters = monsters.duplicate()
	_who = 0
	_tell()


## Nel duello di prova: chi c'è adesso nei posti (un cambio, la medusa che torna polipo). Il cursore resta lì.
func show_fighters(monsters: Array[MonsterData], stages: PackedInt32Array) -> void:
	_monsters = monsters
	_stages = stages
	_tell()


## Da collegare al segnale monster_replaced della squadra (patto).
func on_monster_replaced(monster: int, data: MonsterData, _level: int, _passive: PassiveData) -> void:
	if monster >= _monsters.size():
		_monsters.resize(monster + 1)
	_monsters[monster] = data
	_tell()


## Da collegare al segnale monster_stages_changed della squadra (0 = il primo stadio).
func on_monster_stages_changed(stages: PackedInt32Array) -> void:
	_stages = stages.duplicate()
	_tell()


## Da collegare al segnale fruits_changed della squadra.
func on_fruits_changed(fruits: Array) -> void:
	_eaten = fruits.duplicate()
	_tell()


## Da collegare al segnale fruits_drawn della squadra.
func on_fruits_drawn(monster: int, fruits: Array[FruitData]) -> void:
	_drawn[monster] = fruits
	_tell()


## Che cosa è uscito a caso al mostro che si guarda ("" = niente).
func drawn_text() -> String:
	return " e ".join(_drawn.get(_who, []).map(func(fruit: FruitData) -> String: return fruit.display_name))


## Da collegare al segnale choosing_changed del sistema Tempo: nel Focus e quando c'è una scelta
## a schermo i tasti sono suoi.
func on_choosing_changed(active: bool) -> void:
	_busy = active
	_tell()


# --- Il disegno ---

func _draw_board() -> void:
	var at: Vector2 = DUEL_AT if in_duel else PLAY_AT
	var wide: float = DUEL_COLUMN if in_duel else PLAY_COLUMN
	var fruits: Array[FruitData] = shown()
	var rows: int = 9 if in_duel else PLAY_ROWS
	var data: MonsterData = _monsters[_who]
	var tint: Color = ElectricUi.vivid(data.primary_type.color).lightened(0.25)
	var yellow: Color = Color(1.0, 0.82, 0.2)
	var frame: Rect2 = Rect2(at, Vector2(wide * (1.0 if in_duel else 2.0), ROW * 3.0 + TALL * rows + 16.0))
	_board.draw_rect(frame, Color(0.05, 0.05, 0.09, 0.94))
	_board.draw_rect(frame, Color.WHITE, false, 2.0)
	at += Vector2(20.0, 32.0)
	var names: PackedStringArray = PackedStringArray()
	for one: FruitRecipe.Eaten in _of(_who):
		var awake: bool = names.size() < _slots()
		names.append("%s%s%s" % [one.fruit.display_name, " (%s)" % RIPE if one.ripe else "", "" if awake else " (dorme)"])
	_say(at.x, at.y, data.name_at(_stages[_who] if _who < _stages.size() else 0), tint)
	_say(at.x + 200.0, at.y, " · ".join(names) if not names.is_empty() else (NOT_YET if data.base_shot == null else "a digiuno"), Color.WHITE)
	at.y += ROW
	if drawn_text() != "":
		_say(at.x + 640.0, at.y, "adesso: " + drawn_text(), tint)
	_say(at.x, at.y, "%s  (pagina %d di %d, Q la volta)" % [PAGES[_page], _page + 1, page_count()], yellow)
	for k: int in fruits.size():
		var fruit: FruitData = fruits[k]
		var x: float = at.x + wide * (k / rows)
		var y: float = at.y + ROW + TALL * (k % rows)
		_say(x, y, str(k + 1), yellow)
		if _photos[k] != null:
			_board.draw_texture_rect(_photos[k], Rect2(x + 18.0, y - 8.0 - TALL * 0.5, TALL, TALL), false)
		_say(x + 66.0, y, fruit.display_name, Color.WHITE)
		_say(x + 238.0, y, fruit.duel_text if in_duel else fruit.horde_text, Color(0.78, 0.82, 0.9))
	var last: float = at.y + ROW + TALL * rows
	_say(at.x, last, "E un altro   Q volta   X svuota   F5 chiude", yellow)
	_say(at.x + 500.0, last, _said, tint)


func _say(x: float, y: float, text: String, color: Color) -> void:
	_board.draw_string(ElectricUi.body_font(), Vector2(x, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT, color)
