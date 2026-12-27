class_name QuestionsView
extends Control
## Il disegno delle domande dell'inizio: buio, la frase una parola alla volta, le risposte, le sciarpe
## appese, il domatore con la sua, i tre mostri che escono dal buio. Va da sé verso quello che dice
## QuestionsState. Gira a tempo reale; misure e tempi in QuestionsConfig.

const NAME_FONT: Font = preload("res://art/fonts/grenze_gotisch/GrenzeGotisch-Bold.woff2")
const DARK: Shader = preload("res://shaders/questions_dark.gdshader")
const CLOTH: Shader = preload("res://shaders/questions_cloth.gdshader")
const SCARF: Shader = preload("res://shaders/scarf.gdshader")
const FIGURE: Shader = preload("res://shaders/dusk_figure.gdshader")
const FRAME: Vector2 = Vector2(1920.0, 1080.0)
const BONE: Color = Color(0.93, 0.88, 0.79)
const QUIET: float = 0.36
## Il mondo delle sciarpe è alto 10 unità.
const PIXELS: float = 108.0
## I mostri in ombra: quasi neri, con un filo di luce fredda.
const RIM: Vector2 = Vector2(-0.006, -0.01)
const PITCH_SIZE: int = 27
const PITCH_WIDTH: float = 440.0
const HINT: String = "W e S per scegliere, Invio per rispondere"
const HINT_AFTER: float = 3.5

var config: QuestionsConfig

var _state: QuestionsState = QuestionsState.new()
var _clock: float = 0.0
var _dark: ShaderMaterial = ShaderMaterial.new()
var _halo: Vector2 = Vector2(0.5, 0.42)
var _glow: float = 1.0
# La frase già a capo: ogni parola col suo posto.
var _words: Array[Dictionary] = []
var _text_bottom: float = 0.0
# Quanto è accesa ogni voce.
var _light: PackedFloat32Array = PackedFloat32Array()
var _world: SubViewport
var _cloths: TextureRect
var _strips: Array[ScarfStrip] = []
var _tamer_view: TamerView
var _tamer: TextureRect
var _tamer_light: float = 0.0
var _figures: Array[TextureRect] = []
# Come combatte ognuno, già a capo.
var _pitches: Array[PackedStringArray] = []
var _bones: Array[BonesView] = []
var _ink: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	var back: ColorRect = ColorRect.new()
	back.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	back.mouse_filter = MOUSE_FILTER_IGNORE
	_dark.shader = DARK
	back.material = _dark
	add_child(back)
	# Le scritte stanno sopra a tutto.
	_ink = Control.new()
	_ink.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_ink.mouse_filter = MOUSE_FILTER_IGNORE
	_ink.draw.connect(_draw_ink)
	add_child(_ink)


## Una pagina nuova (o l'inizio).
func show_state(state: QuestionsState) -> void:
	_state = state
	_light.resize(state.count())
	_light.fill(0.0)
	_lay_text()
	if state.kind == QuestionsState.Kind.SCARVES and state.count() > 0:
		_hang()
	elif state.kind == QuestionsState.Kind.TAMER:
		_dress()
	elif state.kind == QuestionsState.Kind.MONSTERS:
		_call_monsters()
	_ink.move_to_front()


func advance(delta: float) -> void:
	_clock += delta
	var pull: float = 1.0 - exp(-9.0 * delta)
	for k: int in _light.size():
		var wanted: float = 1.0 if k == _state.looked and _state.beat >= QuestionsState.Beat.ASKING else 0.0
		_light[k] = lerpf(_light[k], wanted, pull)
	_halo = _halo.lerp(Vector2(_middle() / FRAME.x, 0.42), 1.0 - exp(-1.8 * delta))
	_dark.set_shader_parameter(&"at", _halo)
	_dark.set_shader_parameter(&"clock", _clock)
	# Dietro la sciarpa nera c'è un po' più di luce, se no non si vede.
	_glow = lerpf(_glow, 2.6 if _state.kind == QuestionsState.Kind.SCARVES and _state.count() == 1 else 1.0, 1.0 - exp(-1.8 * delta))
	_dark.set_shader_parameter(&"strength", _glow * (0.85 + 0.15 * sin(_clock * 0.7)))
	_swing(delta)
	_stand(delta)
	_live(delta)
	_ink.queue_redraw()


func close() -> void:
	if _world != null:
		_world.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if _tamer_view != null:
		_tamer_view.stop()
	for one: BonesView in _bones:
		one.queue_free()
	_bones.clear()
	for one: TextureRect in _figures:
		one.queue_free()
	_figures.clear()


## Il mostro scelto è contento.
func greet(which: int) -> void:
	if which < _bones.size():
		_bones[which].gesture("joy")


## Quale voce c'è in questo punto (-1 = nessuna).
func under(point: Vector2) -> int:
	for k: int in _state.count():
		if spot(k).has_point(point):
			return k
	return -1


## Il posto della voce k sullo schermo, per il mouse e per le prove.
func spot(k: int) -> Rect2:
	match _state.kind:
		QuestionsState.Kind.ANSWERS:
			var wide: float = _wide(_state.answers[k], config.answer_size) + 80.0
			return Rect2(_middle() - wide * 0.5, _answer_y(k) - config.answer_step * 0.68, wide, config.answer_step)
		QuestionsState.Kind.SCARVES:
			return Rect2(FRAME.x * 0.5 + _hook(k) * PIXELS - config.scarf_gap * PIXELS * 0.5, 300.0, config.scarf_gap * PIXELS, 640.0)
		QuestionsState.Kind.MONSTERS:
			return Rect2(config.monsters_x[k] - 240.0, config.monsters_y - config.monster_near_size, 480.0, config.monster_near_size + 270.0)
	return Rect2()


## Dove finisce la frase: per le prove.
func text_box() -> Rect2:
	var box: Rect2 = Rect2()
	for word: Dictionary in _words:
		var own: Rect2 = Rect2(word.at.x, word.at.y - config.text_size * 0.8, _wide(word.text, config.text_size), config.text_size)
		box = own if box.size == Vector2.ZERO else box.merge(own)
	return box


## Quanto ci mettono tutte le parole ad arrivare.
func words_seconds() -> float:
	return maxf(_words.size() - 1.0, 0.0) * config.word_gap + (config.word_seconds if not _words.is_empty() else 0.0)


# --- Le scritte ------------------------------------------------------------------------------

func _middle() -> float:
	return config.text_x_beside if _state.has_tamer else config.text_x


func _top() -> float:
	match _state.kind:
		QuestionsState.Kind.SCARVES:
			return 210.0
		QuestionsState.Kind.MONSTERS:
			return 150.0
	return config.text_y


func _wide(text: String, letters: int) -> float:
	return ElectricUi.text_width(NAME_FONT, text, letters)


# La frase va a capo in righe lunghe più o meno uguali.
func _lay_text() -> void:
	_words.clear()
	var step: float = config.text_size * 1.12
	var y: float = _top()
	if not _state.text.is_empty():
		var most: float = config.text_width_scarves if _state.kind == QuestionsState.Kind.SCARVES else config.text_width
		var lines: PackedStringArray = _even_rows(_state.text, NAME_FONT, config.text_size, most)
		for line: String in lines:
			var x: float = _middle() - _wide(line, config.text_size) * 0.5
			for word: String in line.split(" "):
				_words.append({"text": word, "at": Vector2(x, y)})
				x += _wide(word + " ", config.text_size)
			y += step
	_text_bottom = y


# Le righe che servono, poi la larghezza più stretta che le tiene: così sono lunghe uguali e nessuna
# parola resta da sola in fondo.
static func _even_rows(text: String, font: Font, letters: int, most: float) -> PackedStringArray:
	var lines: PackedStringArray = _rows(text, font, letters, most)
	var room: float = most
	while room > 100.0 and _rows(text, font, letters, room - 10.0).size() == lines.size():
		room -= 10.0
	return _rows(text, font, letters, room)


static func _rows(text: String, font: Font, letters: int, room: float) -> PackedStringArray:
	var lines: PackedStringArray = [""]
	for word: String in text.split(" "):
		var longer: String = (lines[-1] + " " + word).strip_edges()
		if ElectricUi.text_width(font, longer, letters) > room and not lines[-1].is_empty():
			lines.append(word)
		else:
			lines[-1] = longer
	return lines


func _answer_y(k: int) -> float:
	return _text_bottom + 62.0 + config.answer_step * k


# Il colore che accende le risposte: osso, e poi quello della sua sciarpa.
func _warm() -> Color:
	if _state.scarf == null:
		return BONE
	return _state.scarf.shades[3].lerp(BONE, 0.35 if _state.scarf != config.alone_scarf else 0.8)


# Quanto è arrivata la voce k (0-1).
func _arrived(k: int, gap: float, seconds: float) -> float:
	if _state.beat != QuestionsState.Beat.SAYING and _state.beat != QuestionsState.Beat.ASKING:
		return 1.0
	if _state.beat == QuestionsState.Beat.SAYING:
		return 0.0
	return smoothstep(0.0, seconds, _state.time - k * gap)


# Data la risposta, le altre si spengono.
func _left(k: int) -> float:
	if _state.beat < QuestionsState.Beat.ANSWERED or k == _state.looked:
		return 1.0
	return 0.0 if _state.beat != QuestionsState.Beat.ANSWERED else 1.0 - smoothstep(0.0, 0.35, _state.time)


func _draw_ink() -> void:
	var all: float = _state.shown(config.fade_seconds)
	if all <= 0.0:
		return
	for k: int in _words.size():
		var out: float = 1.0 if _state.beat != QuestionsState.Beat.SAYING else smoothstep(0.0, config.word_seconds, _state.time - k * config.word_gap)
		var at: Vector2 = _words[k].at + Vector2(0.0, 9.0 * (1.0 - out))
		_ink.draw_string(NAME_FONT, at, _words[k].text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, config.text_size, Color(BONE, out * all))
	match _state.kind:
		QuestionsState.Kind.ANSWERS:
			for k: int in _state.count():
				var tone: Color = BONE.lerp(_warm(), _light[k])
				tone.a = lerpf(QUIET, 1.0, _light[k]) * _arrived(k, config.answer_gap, 0.4) * _left(k) * all
				_centered(_state.answers[k], Vector2(_middle(), _answer_y(k)), config.answer_size, tone)
			if _state.has_hint and _state.beat == QuestionsState.Beat.ASKING:
				_small(HINT, Vector2(_middle(), 1000.0), 27, Color(BONE, 0.42 * smoothstep(HINT_AFTER, HINT_AFTER + 1.0, _state.time)))
		QuestionsState.Kind.SCARVES:
			for k: int in _state.count():
				var tone: Color = _state.scarves[k].shades[3].lerp(BONE, 0.25)
				tone.a = _light[k] * _arrived(k, 0.0, 0.8) * all
				_centered(_state.scarves[k].title, Vector2(FRAME.x * 0.5 + _hook(k) * PIXELS, 935.0), 46, tone)
		QuestionsState.Kind.MONSTERS:
			for k: int in _state.count():
				_tell(k, _arrived(k, config.monster_gap, 0.7) * _left(k) * all)


# Chi è: nome, elemento, ruolo e come combatte.
func _tell(k: int, shown: float) -> void:
	var data: MonsterData = _state.monsters[k]
	var x: float = config.monsters_x[k]
	var lit: float = lerpf(0.42, 1.0, _light[k])
	_centered(data.name_at(0), Vector2(x, config.monsters_y + 88.0), 66, Color(BONE, shown * lit))
	_small("%s, %s" % [data.primary_type.display_name, data.role.to_lower()], Vector2(x, config.monsters_y + 130.0), 28, Color(ElectricUi.vivid(data.primary_type.color), shown * lit))
	for row: int in _pitches[k].size():
		_small(_pitches[k][row], Vector2(x, config.monsters_y + 172.0 + 33.0 * row), PITCH_SIZE, Color(BONE, 0.85 * shown * lit))


func _centered(text: String, at: Vector2, letters: int, color: Color) -> void:
	_ink.draw_string(NAME_FONT, at - Vector2(_wide(text, letters) * 0.5, 0.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, letters, color)


func _small(text: String, at: Vector2, letters: int, color: Color) -> void:
	var font: Font = ElectricUi.small_font()
	_ink.draw_string(font, at - Vector2(ElectricUi.text_width(font, text, letters) * 0.5, 0.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, letters, color)


# --- Le sciarpe ------------------------------------------------------------------------------

func _hook(k: int) -> float:
	return (k - (_state.scarves.size() - 1) * 0.5) * config.scarf_gap


func _hang() -> void:
	if _world == null:
		_world = SubViewport.new()
		_world.own_world_3d = true
		_world.transparent_bg = true
		_world.msaa_3d = Viewport.MSAA_4X
		_world.size = Vector2i(FRAME)
		add_child(_world)
		var camera: Camera3D = Camera3D.new()
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = FRAME.y / PIXELS
		camera.position = Vector3(0.0, 0.0, 5.0)
		_world.add_child(camera)
		_cloths = TextureRect.new()
		_cloths.texture = _world.get_texture()
		_cloths.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		_cloths.mouse_filter = MOUSE_FILTER_IGNORE
		_cloths.material = ShaderMaterial.new()
		(_cloths.material as ShaderMaterial).shader = CLOTH
		add_child(_cloths)
	for k: int in _state.scarves.size():
		var strip: ScarfStrip = ScarfStrip.new()
		_world.add_child(strip)
		strip.setup(SCARF, NAME_FONT, 0.5, 0.0, k)
		strip.dye(_state.scarves[k].shades)
		strip.root = Vector3(_hook(k), 2.75, 0.0)
		strip.angle = -PI * 0.5
		strip.root_width = config.scarf_width * 0.55
		strip.width = config.scarf_width
		strip.length = config.scarf_length
		strip.lit = 0.0
		_strips.append(strip)


func _swing(delta: float) -> void:
	if _strips.is_empty():
		return
	if _state.kind != QuestionsState.Kind.SCARVES:
		for strip: ScarfStrip in _strips:
			strip.queue_free()
		_strips.clear()
		_world.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	_cloths.modulate.a = _state.shown(config.fade_seconds)
	for k: int in _strips.size():
		var lit: float = lerpf(config.scarf_dim, 1.12, _light[k]) * _arrived(k, 0.09, 0.9) * _left(k)
		_strips[k].lit = lit
		_strips[k].fold = lerpf(0.42, 0.6, _light[k])
		_strips[k].length = config.scarf_length + 0.45 * _light[k]
		_strips[k].angle = -PI * 0.5 + 0.035 * sin(_clock * 0.8 + k * 1.3)
		_strips[k].advance(delta, 0.0, _clock * 0.9)
		_strips[k].visible = lit > 0.01


# --- Il domatore -----------------------------------------------------------------------------

func _dress() -> void:
	_tamer_view = TamerView.new()
	_tamer_view.pixels = roundi(config.tamer_size * 1.3)
	add_child(_tamer_view)
	var look: TamerLook = TamerLook.new()
	look.own_scarf = _state.scarf.cloth
	_tamer_view.stand(look, null)
	_tamer_view.aim(config.tamer_turn)
	_tamer_view.hold(true)
	_tamer = TextureRect.new()
	_tamer.texture = _tamer_view.get_texture()
	_tamer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tamer.mouse_filter = MOUSE_FILTER_IGNORE
	_tamer.size = Vector2.ONE * config.tamer_size
	_tamer.position = config.tamer_at - Vector2(config.tamer_size * 0.5, config.tamer_size * 0.955)
	add_child(_tamer)


func _stand(delta: float) -> void:
	if _tamer == null:
		return
	_tamer_light = move_toward(_tamer_light, 1.0 if _state.has_tamer else 0.0, delta / (1.8 if _state.has_tamer else config.fade_seconds))
	var lit: float = smoothstep(0.0, 1.0, _tamer_light)
	# Prima la sagoma nel buio, poi i colori.
	_tamer.modulate = Color(lit, lit, lit, smoothstep(0.0, 0.4, _tamer_light))
	if _tamer_light <= 0.0 and not _state.has_tamer:
		_tamer_view.stop()
		_tamer.queue_free()
		_tamer = null


# --- I mostri --------------------------------------------------------------------------------

func _call_monsters() -> void:
	_pitches.clear()
	for k: int in _state.monsters.size():
		_state.monsters[k].prepare_rig(0)
		var pitch: String = _state.monsters[k].pitch
		_pitches.append(_even_rows(pitch.left(1).to_upper() + pitch.substr(1), ElectricUi.small_font(), PITCH_SIZE, PITCH_WIDTH))
		var figure: TextureRect = TextureRect.new()
		figure.texture = _state.monsters[k].sprite_at(0)
		figure.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		figure.mouse_filter = MOUSE_FILTER_IGNORE
		var skin: ShaderMaterial = ShaderMaterial.new()
		skin.shader = FIGURE
		skin.set_shader_parameter(&"rim", RIM)
		skin.set_shader_parameter(&"shade_dark", Color(0.02, 0.02, 0.03))
		skin.set_shader_parameter(&"shade_light", Color(0.075, 0.075, 0.1))
		skin.set_shader_parameter(&"rim_shade", Color(0.36, 0.38, 0.47))
		skin.set_shader_parameter(&"rim_lit", _warm())
		figure.material = skin
		add_child(figure)
		_figures.append(figure)


func _live(delta: float) -> void:
	for k: int in _figures.size():
		if k == _bones.size() and _state.monsters[k].is_rig_ready(0):
			var view: BonesView = BonesView.new()
			add_child(view)
			view.setup(_state.monsters[k].rig_at(0), k * 0.77)
			_bones.append(view)
			_figures[k].texture = view.get_texture()
		var tall: float = lerpf(config.monster_size, config.monster_near_size, _light[k])
		var room: float = 1.0
		var under_feet: float = 0.0
		if k < _bones.size():
			room = BonesView.ROOM
			under_feet = BonesView.UNDER / BonesView.ROOM
			_bones[k].fit(config.monster_near_size)
			_bones[k].hold(true)
			_bones[k].advance(delta)
		_figures[k].size = Vector2.ONE * tall * room
		_figures[k].position = Vector2(config.monsters_x[k] - tall * room * 0.5, config.monsters_y - tall * room * (1.0 - under_feet))
		var shown: float = _arrived(k, config.monster_gap, 1.1) * _left(k) * _state.shown(config.fade_seconds)
		(_figures[k].material as ShaderMaterial).set_shader_parameter(&"lit", _light[k])
		_figures[k].modulate.a = shown
