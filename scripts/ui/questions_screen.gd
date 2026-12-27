class_name QuestionsScreen
extends CanvasLayer
## Le domande dell'inizio (progetto "le domande e la collezione", passo Q4, per ora nella prova "partire
## da soli"): una frase alla volta sul lago, la sciarpa, e alla fine tre mostri fra cui scegliere il primo.
## Qui stanno l'ordine, i tempi e i tasti; i testi sono in QuestionsConfig, il disegno è di QuestionsView.
## Non si saltano e non si torna indietro. Di chi è la voce non si dice da nessuna parte.

## Il primo mostro e la sciarpa: da qui si va alla prima schermata.
signal answered(first: MonsterData, scarf: Texture2D)
## Musica e suoni del lago (LakeSound), per SoundSystem.play e SoundSystem.hold.
signal sound_wanted(sound: SoundData, pitch: float, quieter: float)
signal level_wanted(sound: SoundData, level: float)
## Il buio comincia (la musica del menù tace) e finisce.
signal opened
signal closed
## V: finché è una prova si può tornare alla partita di sempre anche da qui.
signal leave_wanted

## Appena comparse le risposte un tasto premuto per sbaglio non conta, e il cursore non decide da solo.
const ACCEPT_AFTER: float = 0.25
const HOVER_FROM: float = 6.0

@export var config: QuestionsConfig
@export var roster: RosterData
@export var lake: LakeConfig
## Vuoto = senza musica e senza suoni.
@export var sounds: LakeSoundConfig

var _state: QuestionsState = QuestionsState.new()
var _view: QuestionsView
var _sound: LakeSound
var _open: bool = false
var _page: int = -1
var _given: Array[AnswerData] = []
var _mouse: Vector2 = Vector2.INF
# Gli shader della partita sono pronti: da qui il suo mondo, coperto dal buio, non serve disegnarlo.
var _is_warm: bool = false


func _ready() -> void:
	_view = QuestionsView.new()
	_view.config = config
	_view.lake = lake
	add_child(_view)
	if sounds != null:
		_sound = LakeSound.new()
		_sound.config = sounds
		_sound.lake = lake
		_sound.setup(_view.stage())
		_sound.sound_wanted.connect(sound_wanted.emit)
		_sound.level_wanted.connect(level_wanted.emit)
	visible = false


## Da ZonesSquadSelect: si comincia.
func open() -> void:
	_state = QuestionsState.new()
	_given.clear()
	_page = -1
	_open = true
	visible = true
	_view.open()
	_view.show_state(_state)
	# Il primo buio dura di più.
	_state.time = config.dark_seconds - config.first_dark
	opened.emit()
	if _sound != null:
		_sound.open(_state)


## Da ShaderWarmup.
func on_warmed(_count: int) -> void:
	_is_warm = true


func _exit_tree() -> void:
	if _open:
		get_viewport().disable_3d = false


func is_open() -> bool:
	return _open


func state() -> QuestionsState:
	return _state


func sound() -> LakeSound:
	return _sound


func view() -> QuestionsView:
	return _view


func _process(delta: float) -> void:
	if not _open:
		# Usciti dal lago, quello che si sente ancora si spegne piano.
		if _sound != null:
			_sound.advance(delta)
		return
	_state.time += delta
	get_viewport().disable_3d = _is_warm
	match _state.beat:
		QuestionsState.Beat.SAYING:
			if _state.time >= _saying_seconds():
				if _state.count() == 0:
					_turn_page()
				else:
					_enter(QuestionsState.Beat.ASKING)
		QuestionsState.Beat.ANSWERED:
			if _state.time >= _answered_seconds():
				# Finché si è sul lago è una ripresa sola: il buio viene solo quando se ne esce.
				if _state.kind == QuestionsState.Kind.MONSTERS:
					_enter(QuestionsState.Beat.FADING)
				else:
					_turn_page()
		QuestionsState.Beat.FADING:
			if _state.time >= config.fade_seconds:
				_enter(QuestionsState.Beat.DARK)
		QuestionsState.Beat.DARK:
			if _state.time >= config.dark_seconds:
				_turn_page()
	if _open:
		_view.advance(delta)
		if _sound != null:
			_sound.advance(delta)


# --- Le pagine -------------------------------------------------------------------------------

# Prima "ami qualcuno", poi la sciarpa, il domatore, le altre domande e i mostri.
func _turn_page() -> void:
	_page += 1
	if _page > config.questions.size() + 3:
		_finish()
		return
	_state.looked = 0
	_state.text = ""
	_state.has_hint = _page == 0
	var question: int = _page - 3
	_state.question = question if question >= 0 and question < config.questions.size() else -1
	if _page == 0:
		_ask(config.love)
	elif _page == 1:
		_state.kind = QuestionsState.Kind.SCARVES
		_state.text = config.alone_text if _state.is_alone else config.color_text
		_state.scarves.assign([config.alone_scarf] if _state.is_alone else config.scarves)
	elif _page == 2:
		_state.kind = QuestionsState.Kind.TAMER
	elif question < config.questions.size():
		_ask(config.questions[question])
	else:
		_state.kind = QuestionsState.Kind.MONSTERS
		_state.text = config.monster_text
		_state.monsters = config.suggest(_given, roster.monsters)
	_enter(QuestionsState.Beat.SAYING)
	_view.show_state(_state)
	if _sound != null:
		_sound.turn_page(_view.shot())


func _ask(question: QuestionData) -> void:
	_state.kind = QuestionsState.Kind.ANSWERS
	_state.text = question.asked(_state.is_alone)
	_state.answers.clear()
	for answer: AnswerData in question.answers:
		_state.answers.append(answer.text)


func _enter(beat: QuestionsState.Beat) -> void:
	_state.beat = beat
	_state.time = 0.0
	_state.lasts = 0.0


# Quanto ci mette la frase, prima che si possa rispondere.
func _saying_seconds() -> float:
	if _state.kind == QuestionsState.Kind.TAMER:
		return config.tamer_seconds
	var words: float = _view.words_seconds()
	# Si può scegliere quando sono arrivati tutti.
	if _state.kind == QuestionsState.Kind.MONSTERS:
		return _view.arrival_seconds()
	return words + (config.alone_seconds if _is_sorry() else config.answers_after)


# Data la risposta si guarda cosa succede: il vento che cade, la sciarpa che arriva da lui.
func _answered_seconds() -> float:
	if _state.kind == QuestionsState.Kind.SCARVES:
		return lake.flight_seconds
	if _state.kind == QuestionsState.Kind.MONSTERS:
		return lake.farewell_seconds
	return config.no_seconds if _page == 0 and _state.is_alone else config.answered_seconds


func _is_sorry() -> bool:
	return _state.is_alone and _state.kind == QuestionsState.Kind.SCARVES


func _choose(which: int) -> void:
	_state.looked = which
	match _state.kind:
		QuestionsState.Kind.ANSWERS:
			if _page == 0:
				_state.is_alone = which == 1
			else:
				_given.append(config.questions[_page - 3].answers[which])
		QuestionsState.Kind.SCARVES:
			_state.scarf = _state.scarves[which]
	_enter(QuestionsState.Beat.ANSWERED)
	_state.lasts = _answered_seconds()
	_view.answer()
	if _sound != null:
		_sound.answer()


func _finish() -> void:
	_open = false
	get_viewport().disable_3d = false
	visible = false
	_view.close()
	if _sound != null:
		_sound.close()
	closed.emit()
	answered.emit(_state.monsters[_state.looked], _state.scarf.cloth)


# --- Tasti e mouse ---------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if not _open:
		return
	if event is InputEventMouseMotion:
		_point((event as InputEventMouseMotion).position)
	elif event is InputEventMouseButton:
		get_viewport().set_input_as_handled()
		var click: InputEventMouseButton = event
		if click.pressed and click.button_index == MOUSE_BUTTON_LEFT and not click.double_click:
			_accept(_view.under(click.position))
	elif event is InputEventKey:
		get_viewport().set_input_as_handled()
		if event.is_action_pressed(&"open_other_game"):
			leave_wanted.emit()
		elif event.is_action_pressed(&"ui_accept"):
			_accept(_state.looked)
		elif _pressed(event, [&"wheel_previous", &"move_left", &"move_up", &"ui_left", &"ui_up"]):
			_look(posmod(_state.looked - 1, maxi(_state.count(), 1)))
		elif _pressed(event, [&"wheel_next", &"move_right", &"move_down", &"ui_right", &"ui_down"]):
			_look(posmod(_state.looked + 1, maxi(_state.count(), 1)))


static func _pressed(event: InputEvent, actions: Array[StringName]) -> bool:
	return actions.any(func(action: StringName) -> bool: return InputMap.has_action(action) and event.is_action_pressed(action, true))


# Mentre la frase arriva un tasto la fa finire subito; "Mi dispiace." no, si aspetta.
func _accept(which: int) -> void:
	if _state.beat == QuestionsState.Beat.SAYING and _state.count() > 0 and not _is_sorry():
		_state.time = maxf(_state.time, _view.words_seconds())
	elif _state.beat == QuestionsState.Beat.ASKING and _state.time >= ACCEPT_AFTER and which >= 0:
		_choose(which)


func _look(which: int) -> void:
	if _state.beat == QuestionsState.Beat.ASKING and which != _state.looked:
		_state.looked = which
		if _sound != null:
			_sound.look()


func _point(place: Vector2) -> void:
	if _mouse == Vector2.INF:
		_mouse = place
	if _mouse.distance_to(place) < HOVER_FROM:
		return
	_mouse = place
	var which: int = _view.under(place)
	if which >= 0:
		_look(which)
