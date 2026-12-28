class_name EndPage
extends MenuPage
## La colonna della fine della partita: com'è finita, tre numeri, la squadra com'era e cosa fare adesso.
## I mostri respirano con le loro ossa (BonesView); se ha vinto esultano.

const TAMED_GAP: float = 0.55

var config: EndScreenConfig
## Dove si può cliccare: una voce per posto.
var _spots: Array[Rect2] = []
var _story: RunStory
var _options: Array[MenuRow] = []
var _looked: int = 0
var _views: Array[BonesView] = []
var _time: float = 0.0
var _cheered: bool = false
## Tutto quello che c'è scritto, coi posti: lo leggono le prove.
var _written: Array[Array] = []


## options: id, testo e tasto (value).
func tell(story: RunStory, options: Array[MenuRow]) -> void:
	_story = story
	_options = options
	_looked = 0
	_time = 0.0
	_cheered = false
	for view: BonesView in _views:
		if view != null:
			view.queue_free()
	_views.clear()
	_views.resize(story.squad.size())
	for member: RunStory.Member in story.squad:
		member.monster.prepare_rig(member.stage)
	queue_redraw()


func look(which: int) -> void:
	_looked = which
	queue_redraw()


## La voce in questo punto (-1 = nessuna).
func option_at(point: Vector2) -> int:
	for k: int in _spots.size():
		if _spots[k].has_point(point):
			return k
	return -1


func spots() -> Array[Rect2]:
	return _spots


func written() -> Array[Array]:
	return _written


func views() -> Array[BonesView]:
	return _views


## Dove sta il mostro k sullo schermo.
func member_box(k: int) -> Rect2:
	var wide: float = _cell()
	var size: float = minf(wide * 0.96, config.squad_most)
	return Rect2(config.column.position.x + wide * (k + 0.5) - size * 0.5, config.squad_y - size, size, size)


func move_on(delta: float) -> void:
	_time += delta
	_give_bones()
	for k: int in _views.size():
		if _views[k] == null:
			continue
		if _story.won and _time >= TAMED_GAP * (k + 2) and not _cheered:
			_views[k].gesture("joy")
			_cheered = k == _views.size() - 1
		_views[k].advance(delta)
	queue_redraw()


# Uno per volta, appena il suo scheletro è stato letto: finché non c'è si vede il disegno intero.
func _give_bones() -> void:
	for k: int in _views.size():
		var member: RunStory.Member = _story.squad[k]
		if _views[k] == null and member.monster.is_rig_ready(member.stage):
			var view: BonesView = BonesView.new()
			add_child(view)
			view.setup(member.monster.rig_at(member.stage), k * 0.77)
			view.fit(member_box(k).size.x)
			view.hold(true)
			_views[k] = view
			return


func _cell() -> float:
	return minf(config.column.size.x / maxi(_story.squad.size(), 1), config.squad_most)


# --- Il disegno -----------------------------------------------------------------------------

func _draw() -> void:
	if _story == null:
		return
	_written.clear()
	_spots.clear()
	var from: Vector2 = config.column.position
	var room: float = config.column.size.x
	_fit_title(_story.title(), config.title_size, room)
	_draw_title(from, room)
	_note(NAME_FONT, from + Vector2(0.0, _title_size * 0.74), _story.title(), _title_size)
	_draw_kept(from.x, room, _draw_sentence(from.x, room))
	_draw_numbers(from.x, room)
	for k: int in _story.squad.size():
		_draw_member(k)
	_draw_options(from.x, room)


# Torna dov'è l'ultima riga. Su due righe al massimo; se ne avanza un pezzetto si stringe un po', finché sta su una.
func _draw_sentence(x: float, room: float) -> float:
	var size_now: int = config.sentence_size
	var lines: Array[Array] = _wrap([[_story.sentence(), BONE]], size_now, room)
	while lines.size() > 2 or size_now > config.sentence_least and lines.size() == 2 and _line_width(lines[1], size_now) < room * 0.25:
		size_now -= 1
		lines = _wrap([[_story.sentence(), BONE]], size_now, room)
	var y: float = config.sentence_y
	for line: Array in lines:
		_draw_words(Vector2(x, y), line, size_now)
		_note(ElectricUi.small_font(), Vector2(x, y), " ".join(line.map(func(word: Array) -> String: return word[0])), size_now)
		y += size_now * 1.26
	return y - size_now * 1.26


func _draw_kept(x: float, room: float, y: float) -> void:
	var words: String = _story.kept_line()
	if words.is_empty():
		return
	var size_now: int = config.kept_size
	while _wide(ElectricUi.small_font(), words, size_now) > room:
		size_now -= 1
	_say(ElectricUi.small_font(), Vector2(x, y + config.kept_line), words, size_now, OCHRE)


func _line_width(words: Array, size_now: int) -> float:
	return _wide(ElectricUi.small_font(), " ".join(words.map(func(word: Array) -> String: return word[0])), size_now)


func _draw_numbers(x: float, room: float) -> void:
	var rows: Array[PackedStringArray] = _story.numbers()
	var wide: float = 0.0
	for row: PackedStringArray in rows:
		wide = maxf(wide, _wide(NAME_FONT, row[0], config.number_size))
	var y: float = config.numbers_y
	for row: PackedStringArray in rows:
		_say(NAME_FONT, Vector2(x, y), row[0], config.number_size, BONE)
		var size_now: int = config.number_note
		while _wide(ElectricUi.small_font(), row[1], size_now) > room - wide - config.number_gap:
			size_now -= 1
		_say(ElectricUi.small_font(), Vector2(x + wide + config.number_gap, y - 2.0), row[1], size_now, BONE)
		y += config.number_line


func _draw_member(k: int) -> void:
	var member: RunStory.Member = _story.squad[k]
	var box: Rect2 = member_box(k)
	var tone: Color = Color.WHITE if _story.won else Color(0.86, 0.9, 0.95)
	if _views[k] != null:
		var size_now: Vector2 = box.size * BonesView.ROOM
		var foot: Vector2 = Vector2(box.get_center().x, box.end.y)
		draw_texture_rect(_views[k].get_texture(), Rect2(foot - Vector2(size_now.x * 0.5, size_now.y * (1.0 - BonesView.UNDER / BonesView.ROOM)), size_now), false, tone)
	else:
		draw_texture_rect(member.monster.sprite_at(member.stage), box, false, tone)
	var name_text: String = member.monster.name_at(member.stage)
	var size_name: int = _name_size()
	_say(NAME_FONT, Vector2(box.get_center().x - _wide(NAME_FONT, name_text, size_name) * 0.5, box.end.y + 30.0), name_text, size_name, BONE)
	var level: String = "liv. %d" % member.level
	_say(ElectricUi.small_font(), Vector2(box.get_center().x - _wide(ElectricUi.small_font(), level, config.squad_level) * 0.5, box.end.y + 54.0), level, config.squad_level, FAINT)


# I nomi sono tutti grandi uguali: quanto ci sta il più lungo.
func _name_size() -> int:
	var size_name: int = config.squad_name
	for member: RunStory.Member in _story.squad:
		while _wide(NAME_FONT, member.monster.name_at(member.stage), size_name) > _cell() - 8.0:
			size_name -= 1
	return size_name


func _draw_options(x: float, room: float) -> void:
	var y: float = config.options_y
	for k: int in _options.size():
		var row: MenuRow = _options[k]
		var is_looked: bool = k == _looked
		var key_wide: float = _wide(ElectricUi.small_font(), row.value, config.key_size) + 18.0
		var size_now: int = config.option_size
		while _wide(NAME_FONT, row.text, size_now) > room - key_wide:
			size_now -= 1
		var wide: float = _wide(NAME_FONT, row.text, size_now)
		_say(NAME_FONT, Vector2(x, y), row.text, size_now, BONE if is_looked else OFF.lightened(0.1))
		_say(ElectricUi.small_font(), Vector2(x + wide + 18.0, y - 2.0), row.value, config.key_size, OCHRE if is_looked else Color(OCHRE, 0.65))
		if is_looked:
			_cloth(Vector2(x - 6.0, y + 15.0), wide + 6.0)
		_spots.append(Rect2(x - 12.0, y - config.option_line * 0.68, wide + key_wide + 24.0, config.option_line * 0.98))
		y += config.option_line


func _say(font: Font, at: Vector2, text: String, size_now: int, color: Color) -> void:
	_text(font, at, text, size_now, color)
	_note(font, at, text, size_now)


func _note(font: Font, at: Vector2, text: String, size_now: int) -> void:
	_written.append([text, Rect2(at - Vector2(0.0, size_now * 0.74), Vector2(_wide(font, text, size_now), size_now * 0.92)), size_now])
