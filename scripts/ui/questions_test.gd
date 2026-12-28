extends Node
## Le domande dell'inizio (docs/superpowers/specs/2026-12-27-collezione-e-domande-design.md): tutte le
## risposte possibili coi loro tre mostri, i testi che ci stanno, i due giri interi (sì e no) coi tasti e
## la sciarpa che arriva addosso al domatore della partita.
## tools/godot.sh --headless --fixed-fps 60 --path . scenes/tests/test_questions.tscn -- --quit-at-end
## Con lo schermo finto: --shots=<cartella> [--alone] fotografa ogni pagina, --tour [--alone] la gioca con
## calma, da filmare con --write-movie.

const EXPECTED: int = 58
const SCREEN: Rect2 = Rect2(40.0, 40.0, 1840.0, 1000.0)

@onready var _questions: QuestionsScreen = $Main/Questions
@onready var _select: ZonesSquadSelect = $Main/SquadSelect
@onready var _tamer: Tamer = $Main/Tamer
@onready var _sounds: SoundSystem = $Main/Sounds
var _own: LakeSoundConfig
var _beds: Array = []
# Quello che si è sentito: suono, tono, quando.
var _heard: Array[Dictionary] = []
var _heard_clock: float = 0.0

var _state: QuestionsState
var _config: QuestionsConfig
var _shots: String = ""
var _checks: int = 0
var _failures: int = 0
# La ripresa: quanto si è mossa la camera nel fotogramma peggiore, se è tornato il buio, quanto si è capovolta.
var _take: Dictionary = {}
var _errors: ScriptErrors = ScriptErrors.new()


func _enter_tree() -> void:
	OS.add_logger(_errors)
	CollectionSandbox.enter()


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_config = _questions.config
	await _frames(5)
	for arg: String in args:
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
	if not _shots.is_empty() or args.has("--tour"):
		# Si disegna solo per le foto (vuole --fixed-fps 60: il gioco va avanti lo stesso).
		RenderingServer.render_loop_enabled = _shots.is_empty()
		await _show(args.has("--alone"))
		get_tree().quit()
		return
	_point_checks()
	_check("entrando qui si apre il buio, non la schermata dei mostri", _questions.is_open() and not _select._screen.visible)
	_check("nel buio la musica del menù tace", not _sounds._music.playing)
	_check_files()
	_sounds.sound_played.connect(_on_sound_played)
	get_tree().process_frame.connect(func() -> void: _heard_clock += get_process_delta_time())
	_check_hurried()
	await _loving_round()
	await _alone_round()
	OS.remove_logger(_errors)
	CollectionSandbox.leave()
	_check("nessun errore in tutta la prova, di script o del motore", _errors.count == 0 and _errors.engine == 0, _errors.told_all())
	if _checks != EXPECTED:
		_check("i controlli sono tutti", false, "%d su %d" % [_checks, EXPECTED])
	print("LE DOMANDE: %d controlli, %d sbagliati" % [_checks, _failures])
	if args.has("--quit-at-end"):
		get_tree().quit(0 if _failures == 0 else 1)


# --- I punti ---------------------------------------------------------------------------------

func _point_checks() -> void:
	var roster: Array[MonsterData] = _questions.roster.monsters
	var scored: Array[QuestionData] = _config.questions.filter(func(one: QuestionData) -> bool: return not one.answers[0].lines.is_empty())
	var seen: Dictionary[MonsterData, int] = {}
	var right: bool = scored.size() == 3
	var recent: bool = true
	var rounds: int = 0
	for a: AnswerData in scored[0].answers:
		for b: AnswerData in scored[1].answers:
			for c: AnswerData in scored[2].answers:
				var given: Array[AnswerData] = [a, b, c]
				var three: Array[MonsterData] = _config.suggest(given, roster)
				rounds += 1
				right = right and three.size() == 3 and three[0] != three[1] and three[1] != three[2] and three[0] != three[2]
				var points: Callable = func(line: MonsterData) -> int: return given.filter(func(one: AnswerData) -> bool: return one.lines.has(line)).size()
				for line: MonsterData in three:
					seen[line] = seen.get(line, 0) + 1
					right = right and points.call(line) > 0
				right = right and points.call(three[0]) >= points.call(three[1]) and points.call(three[1]) >= points.call(three[2])
				# Senza pareggi rotti dai punti, davanti c'è chi viene dall'ultima risposta.
				if points.call(three[0]) == 1:
					recent = recent and c.lines.has(three[0]) and c.lines.has(three[1])
	_check("tutte le 64 combinazioni danno tre mostri diversi, dai punti più alti", right and rounds == 64)
	_check("a pari punti vince la risposta più recente", recent)
	# In media escono 64 x 3 / linee volte: nessuna meno della metà, nessuna più di una volta e mezza.
	_check("ogni linea può uscire, e nessuna esce sempre", seen.size() == roster.size() and seen.values().min() * roster.size() >= rounds * 1.5 and seen.values().max() * roster.size() <= rounds * 4.5, str(seen.values()))
	_check("le sciarpe sono otto, più quella nera", _config.scarves.size() == 8 and not _config.scarves.has(_config.alone_scarf))


# --- Un giro intero --------------------------------------------------------------------------

func _loving_round() -> void:
	_start_take()
	await _until_asking()
	_check("la prima domanda", _state.text == "Ami qualcuno in questo mondo?" and _state.count() == 2, _state.text)
	_check_fits("la prima domanda")
	_check("prima di scegliere il domatore non ha nessuna sciarpa", _bare() == 1.0)
	# Dove porta davvero lo guarda test_start_scene: qui la scena deve restare.
	_select.title_scene = ""
	await _key(KEY_ESCAPE)
	_check("Esc, senza un titolo, non fa niente", _questions.is_open() and _state.beat == QuestionsState.Beat.ASKING)
	await _answer(0)
	await _until_asking()
	_check("alla prima domanda c'è il vento, e le due note d'arpa salgono", _sounds.held_db(_own.wind_low) > -12.0 and _notes_heard().slice(0, 2) == [62, 69], str(_notes_heard()))
	_check("srotolandosi ogni sciarpa ha la sua nota", _notes_heard().slice(-8) == Array(_own.scarf_notes), str(_notes_heard()))
	_check("chi ama sceglie fra otto colori", _state.kind == QuestionsState.Kind.SCARVES and _state.count() == 8 and _state.text.contains("quale colore"))
	_check_fits("le sciarpe")
	_check("sono appese tutte e otto, srotolate, e lui è ancora senza", _bare() == 1.0 and _questions.view().stage().strips().all(func(one: LakeScarf) -> bool: return one.visible and one.roll > 0.95))
	_heard.clear()
	await _answer(4)
	_check("guardandole si sente la loro nota", _notes_heard() == [65, 69, 70, 74], str(_notes_heard()))
	var chosen_at: float = _heard_at(_own.violin)
	await _watch_flight("la sciarpa")
	_check("il violino parte con la scelta, e lo strattone della stoffa è quando lui la stringe", chosen_at >= 0.0 and absf(_heard_at(_own.tug) + 0.15 - chosen_at - _questions.lake.tug_seconds) < 0.1 and _count_heard(_own.swish) == 3, "%.2f" % (_heard_at(_own.tug) - chosen_at))
	_heard.clear()
	await _until_asking()
	_check("il domatore ha addosso la sua sciarpa", _wears(_questions.view().stage().tamer(), _config.scarves[4].cloth) and _bare() == 0.0)
	var fits: bool = true
	var beds: Array = []
	for k: int in _config.questions.size():
		fits = fits and _fits()
		beds.append(_beds_on())
		if k == 0:
			await _seconds(3.0)
			_check("dopo il lampo arriva il tuono", _count_heard(_own.thunder) >= 1)
		if k == 1:
			_heard.clear()
			await _seconds(14.0)
			var beats: Array = _heard.filter(func(one: Dictionary) -> bool: return one.sound == _own.heart and one.pitch < 1.05).map(func(one: Dictionary) -> float: return one.at)
			_check("con la luna rossa il cuore accelera", beats.size() > 12 and beats[-1] - beats[-2] < (beats[1] - beats[0]) * 0.75, str(beats))
		if k == 3:
			_check("l'ultima domanda parla di chi ama", _state.text.contains("chi ami"), _state.text)
			await _seconds(3.0)
			_check("accanto a lui, solo nel riflesso, c'è chi ama", _is_in_mirror(_questions.view().stage()._lost) and _questions.view().stage()._tamer.painted(&"red_eyes") == 0.0)
		# Metto in mezzo, senza nessuno, da qualcuno: Gocciolo tre volte.
		await _answer([0, 0, 1, 2][k])
		await _until_asking()
	_check("le altre domande ci stanno e niente si copre", fits)
	_check("ogni domanda ha la sua musica, una sola alla volta", beds == [1, 1, 1, 1] and _count_heard(_own.lost) == 1, str(beds))
	_check("escono tre mostri, e il primo è quello con più punti", _state.kind == QuestionsState.Kind.MONSTERS and _state.count() == 3 and _state.monsters[0].name_at(0) == "Gocciolo", str(_state.monsters.map(func(one: MonsterData) -> String: return one.name_at(0))))
	_check_fits("i mostri")
	_check_take("chi ama")
	await _check_monsters()
	var second: MonsterData = _state.monsters[1]
	await _farewell(1)
	await _until(func() -> bool: return not _questions.is_open())
	await _frames(3)
	_check("si arriva alla classe, col mostro scelto", _select._screen.visible and _select.step_now() == FirstState.Step.CLASS and _select.roster.monsters[_select.current_monster()] == second and _select.can_start(), "%d, %s" % [_select.step_now(), _select.status_text()])
	_check("la musica torna", _sounds._music.playing)
	await _seconds(2.0)
	_check("fuori dal lago non resta acceso niente", _held_now() == 0 and _count_heard(_own.ending) == 1)
	await _key(KEY_ENTER)
	await _frames(10)
	_check("si parte da soli con lui", ($Main/Squad as Squad).monsters.size() == 1 and ($Main/Squad as Squad).monsters[0] == second)
	_check("in partita il domatore ha quella sciarpa", _wears(_tamer._model, _config.scarves[4].cloth))
	var look: TamerLook = SquadSelect._look
	_check("coi set del guardaroba la sciarpa resta la sua", _with_set(look).scarf(_select.roster.classes[0], _select.wardrobe) == _config.scarves[4].cloth)


func _alone_round() -> void:
	_questions.open()
	_start_take()
	await _until_asking()
	await _answer(1)
	await _until(func() -> bool: return _state.kind == QuestionsState.Kind.SCARVES and _state.beat == QuestionsState.Beat.SAYING)
	await _seconds(2.2)
	_heard.clear()
	await _seconds(1.6)
	_check("a chi dice No il lago tace: niente vento, niente gocce, niente musica", _held_now() == 0 and _heard.is_empty(), str(_heard))
	await _key(KEY_ENTER)
	_check("\"Mi dispiace.\" non si salta", _state.text == "Mi dispiace." and _state.beat == QuestionsState.Beat.SAYING)
	await _until_asking()
	_check("mentre scende la nera, due note basse e basta", _notes_heard() == [50, 57], str(_notes_heard()))
	_check("c'è solo la sciarpa nera", _state.count() == 1 and _state.scarves[0] == _config.alone_scarf)
	_check("anche chi non ama nessuno prima è senza sciarpa", _bare() == 1.0)
	await _answer(0)
	await _watch_flight("quella nera")
	for k: int in 4:
		await _until_asking()
		if k == 3:
			_check("l'ultima domanda non parla di chi ama", _state.text.begins_with("Se qualcuno"), _state.text)
			_check_fits("l'ultima domanda di chi non ama nessuno")
			await _seconds(3.0)
			_check("nel riflesso è solo, e gli occhi rossi sono i suoi", not _questions.view().stage()._lost.visible and _questions.view().stage()._tamer.painted(&"red_eyes") == 1.0)
		await _click(k % _state.count())
	# Chi ha fretta: Invio mentre stanno ancora arrivando.
	await _until(func() -> bool: return _state.kind == QuestionsState.Kind.MONSTERS)
	await _seconds(1.0)
	await _key(KEY_ENTER)
	await _until_asking()
	_check_take("chi non ama nessuno")
	_check("anche così i mostri sono tre", _state.count() == 3 and _state.scarf == _config.alone_scarf)
	var third: MonsterData = _state.monsters[2]
	await _farewell(2)
	_check("si arriva alla classe anche scegliendo in fretta", _select.roster.monsters[_select.current_monster()] == third)


# --- Quello che si sente -------------------------------------------------------------------------

# I giri si ripetono e le frasi no; niente manca.
func _check_files() -> void:
	_own = _questions.sounds
	var empty: PackedStringArray = PackedStringArray()
	for one: Dictionary in _own.get_property_list():
		if one.type == TYPE_OBJECT and one.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			var sound: SoundData = _own.get(one.name) as SoundData
			if sound == null or sound.stream == null:
				empty.append(one.name)
	var shots: Array = [_questions.lake.scarves_shot, _questions.lake.monsters_shot] + _questions.lake.question_shots
	_beds = shots.map(func(one: LakeShot) -> SoundData: return one.bed)
	var goes_round: bool = (_beds + [_own.wind_low, _own.wind_high]).all(func(one: SoundData) -> bool: return (one.stream as AudioStreamOggVorbis).loop)
	var ends: bool = [_own.violin, _own.violin_alone, _own.ending].all(func(one: SoundData) -> bool: return not (one.stream as AudioStreamOggVorbis).loop)
	_check("i suoni ci sono tutti; le musiche di sotto e il vento si ripetono, le frasi no", empty.is_empty() and goes_round and ends, str(empty))


func _on_sound_played(sound: SoundData, pitch: float) -> void:
	_heard.append({"sound": sound, "pitch": pitch, "at": _heard_clock})


# Le note d'arpa sentite, in ordine.
func _notes_heard() -> Array:
	var notes: Array = []
	for one: Dictionary in _heard:
		if one.sound == _own.harp or one.sound == _own.harp_high:
			notes.append(roundi((_own.harp_note if one.sound == _own.harp else _own.harp_high_note) + 12.0 * log(one.pitch) / log(2.0)))
	return notes


func _count_heard(sound: SoundData) -> int:
	return _heard.filter(func(one: Dictionary) -> bool: return one.sound == sound).size()


func _heard_at(sound: SoundData) -> float:
	for one: Dictionary in _heard:
		if one.sound == sound:
			return one.at
	return -1.0


# Quante musiche di sotto, e quanti suoni tenuti in tutto, si sentono adesso.
func _beds_on() -> int:
	return _beds.filter(func(one: SoundData) -> bool: return _sounds.held_db(one) > -60.0).size()


func _held_now() -> int:
	return _beds_on() + [_own.wind_low, _own.wind_high].filter(func(one: SoundData) -> bool: return _sounds.held_db(one) > -60.0).size()


# Arrivano correndo sull'acqua, in ombra con gli occhi accesi; si accende solo quello che si guarda.
func _check_monsters() -> void:
	var three: LakeMonsters = _questions.view().stage().monsters()
	var each: Array = range(three.count())
	_check("sono arrivati tutti e tre, con le ossa, e hanno lasciato cerchi sull'acqua", three.count() == 3 and each.all(func(k: int) -> bool: return three.is_here(k) and three.figure(k).body != null and three.figure(k).shown == 1.0) and _questions.view().stage()._drops.size() >= 3)
	var blind: Array = _questions.roster.monsters.filter(func(one: MonsterData) -> bool: return _questions.lake.eye_map.eyes_for(one.sprite_at(0)).is_empty())
	_check("ogni mostro ha gli occhi da accendere nell'ombra, e mai rossi", blind.is_empty())
	await _key(KEY_D)
	await _seconds(1.2)
	_check("solo quello guardato prende i suoi colori, e viene avanti", three.light_of(1) > 0.95 and three.light_of(0) < 0.05 and three.light_of(2) < 0.05 and three.figure(1).feet.is_equal_approx(three.front(1)) and three.figure(0).feet.is_equal_approx(three.seat(0)))
	await _key(KEY_A)
	await _seconds(1.0)


# Scelto: la camera gli va addosso senza scatti, gli altri tornano nel buio, le scritte se ne vanno.
func _farewell(which: int) -> void:
	var stage: LakeStage = _questions.view().stage()
	_start_take()
	await _answer(which)
	await _until(func() -> bool: return _state.beat == QuestionsState.Beat.FADING)
	get_tree().process_frame.disconnect(_film)
	var chosen: Rect2 = stage.monster_spot(which)
	var seen: Rect2 = Rect2(0.0, _config.bars, 1920.0, 1080.0 - _config.bars * 2.0)
	var alone: bool = range(3).all(func(k: int) -> bool: return stage.monsters().figure(k).shown == (1.0 if k == which else 0.0))
	_check("alla fine si vede solo lui, intero, e la camera non ha fatto scatti", alone and seen.encloses(chosen) and _take.step < 0.15 and _take.turn < 2.5, "%s, %s" % [chosen, _take])
	await _until(func() -> bool: return not _questions.is_open())


# Una ripresa sola (Davide, 2026-12-27): da quando si esce dal buio ai tre mostri la camera non fa mai uno
# scatto, non torna mai il nero, e il mondo si capovolge due volte.
func _start_take() -> void:
	_take = {"step": 0.0, "turn": 0.0, "lens": 0.0, "low": INF, "dark": 0, "frames": 0, "rolled": 0.0, "at": 0}
	if not get_tree().process_frame.is_connected(_film):
		get_tree().process_frame.connect(_film)


# Chi preme subito, chi a metà del viaggio, chi aspetta un minuto: la camera sola, con tempi a caso.
func _check_hurried() -> void:
	var lake: LakeConfig = _questions.lake
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = 27
	var worst: Dictionary = {"step": 0.0, "turn": 0.0, "near": INF, "low": INF, "where": ""}
	for round_: int in 60:
		var camera: LakeCamera = LakeCamera.new()
		camera.cut_to(lake.open_shot)
		var road: Array[LakeShot] = [lake.love_shot, lake.alone_shot if round_ % 2 == 1 else lake.scarves_shot, lake.tamer_shot]
		road.append_array(lake.question_shots)
		road.append(lake.monsters_shot)
		for k: int in road.size():
			camera.go(road[k])
			var stay: float = [_config.answered_seconds + dice.randf_range(0.03, 0.5), dice.randf_range(0.5, road[k].wait + road[k].travel), dice.randf_range(4.0, 20.0)][dice.randi() % 3]
			# La sciarpa al collo si guarda tutta: lì non si può premere.
			stay = maxf(stay, road[k].wait + road[k].travel) if k == 2 else stay
			for frame: int in ceili(stay * 60.0):
				var eye: Vector3 = camera.eye()
				var look: Quaternion = camera.basis().get_rotation_quaternion()
				camera.advance(1.0 / 60.0)
				var step: float = camera.eye().distance_to(eye)
				var turn: float = rad_to_deg(camera.basis().get_rotation_quaternion().angle_to(look))
				if step > worst.step or turn > worst.turn:
					worst.where = "giro %d, inquadratura %d, fotogramma %d" % [round_, k, frame]
				worst.step = maxf(worst.step, step)
				worst.turn = maxf(worst.turn, turn)
				worst.low = minf(worst.low, camera.eye().y)
				if camera.eye().y < 2.0:
					worst.near = minf(worst.near, Vector2(camera.eye().x, camera.eye().z).length())
	_check("anche con tempi a caso niente scatti, e non entra né in lui né nell'acqua", worst.step < 0.25 and worst.turn < 4.0 and worst.near > 0.5 and worst.low > 0.1, str(worst))


func _film() -> void:
	var camera: Camera3D = _questions.view().stage()._camera
	var dark: float = _questions.view().veil()
	if _take.has("eye") and _questions.is_open():
		var step: float = camera.position.distance_to(_take.eye)
		_take.at = _take.frames if step > _take.step else _take.at
		_take.step = maxf(_take.step, step)
		var turn: float = rad_to_deg(camera.basis.get_rotation_quaternion().angle_to(_take.look))
		if turn > _take.turn:
			_take.turn = turn
			_take.turned = "fotogramma %d, %s" % [_take.frames, _state.text.left(20)]
		_take.lens = maxf(_take.lens, absf(camera.fov - _take.fov))
		_take.low = minf(_take.low, camera.position.y)
		_take.dark += 1 if dark > _take.veil + 0.001 else 0
		_take.rolled = maxf(_take.rolled, absf(_questions.view().stage().camera().roll()))
		_take.frames += 1
	# Il primo buio dura finché la scena non comincia a vedersi.
	if dark < 1.0 or _take.has("eye"):
		_take.eye = camera.position
		_take.look = camera.basis.get_rotation_quaternion()
		_take.fov = camera.fov
		_take.veil = dark


func _check_take(what: String) -> void:
	get_tree().process_frame.disconnect(_film)
	_check("%s: è una ripresa sola, senza scatti (al più 9 unità e 150 gradi al secondo)" % what, _take.frames > 2000 and _take.step < 0.15 and _take.turn < 2.5 and _take.lens < 0.5 and _take.low > 0.1, str(_take))
	_check("%s: il nero non torna mai, e si vede il mondo capovolto" % what, _take.dark == 0 and _take.rolled > 179.0)


# Si vede, ma solo dalla camera del riflesso.
func _is_in_mirror(model: TamerModel) -> bool:
	var stage: LakeStage = _questions.view().stage()
	return model.visible and model.painted(&"there") > 1.0 and model.body().layers & stage._camera.cull_mask == 0 and model.body().layers & stage._under.cull_mask != 0


func _with_set(look: TamerLook) -> TamerLook:
	var other: TamerLook = look.copy()
	other.put_all(_select.wardrobe.sets[5])
	return other


# Dal ramo al collo: sempre una stoffa sola, che non salta, non passa dentro il collo e finisce dove sta la
# sciarpa del suo modello.
func _watch_flight(what: String) -> void:
	var stage: LakeStage = _questions.view().stage()
	var skeleton: Skeleton3D = stage.tamer().skeleton()
	var neck: int = skeleton.find_bone("neck")
	var before: PackedVector3Array = PackedVector3Array()
	var farthest: float = 0.0
	var nearest: float = INF
	var turns: float = 0.0
	var seen: int = 0
	# In che fotogramma e in che punto si è mossa di più.
	var worst: Vector2i = Vector2i.ZERO
	while stage.flying() != null:
		var spots: PackedVector3Array = stage.flying().spots.duplicate()
		var middle: Vector3 = skeleton.global_transform * skeleton.get_bone_global_pose(neck).origin
		var turned: float = 0.0
		for k: int in spots.size():
			if not before.is_empty() and _far_from(spots[k], before) > farthest:
				farthest = _far_from(spots[k], before)
				worst = Vector2i(seen, k)
			var out_of: Vector2 = Vector2(spots[k].x - middle.x, spots[k].z - middle.z)
			if absf(spots[k].y - middle.y - 0.06) < 0.10:
				nearest = minf(nearest, out_of.length())
				if k > 0 and out_of.length() < 0.25:
					turned += absf(out_of.angle_to(Vector2(spots[k - 1].x - middle.x, spots[k - 1].z - middle.z)))
		turns = maxf(turns, turned / TAU)
		before = spots
		seen += 1
		await get_tree().process_frame
	_check("%s vola senza scatti e non gli attraversa il collo" % what, seen > 300 and farthest < 0.15 and nearest > 0.07, "%d fotogrammi, al più %.3f (%s), mai sotto %.3f" % [seen, farthest, worst, nearest])
	_check("%s gli fa due giri, e alla fine ha addosso la sua" % what, turns > 1.8 and _bare() == 0.0, "%.2f giri" % turns)


# Quanto un punto è lontano da dov'era la stoffa un attimo prima: scorrere lungo sé stessa, mentre lui la
# tira, non è uno scatto.
static func _far_from(spot: Vector3, line: PackedVector3Array) -> float:
	var near: float = INF
	for k: int in range(1, line.size()):
		near = minf(near, spot.distance_to(Geometry3D.get_closest_point_to_segment(spot, line[k - 1], line[k])))
	return near


# Se la sciarpa si vede (0) o se per ora non la porta (1).
func _bare() -> float:
	return _questions.view().stage().tamer().painted(&"bare")


# Il corpo cucito ha proprio quella sciarpa: il suo quarto del foglio è lo stesso disegno.
func _wears(model: TamerModel, scarf: Texture2D) -> bool:
	var own: Image = scarf.get_image()
	own.clear_mipmaps()
	own.convert(Image.FORMAT_RGBA8)
	var sheet: Image = model.cloth.get_image()
	sheet.clear_mipmaps()
	var side: int = own.get_width()
	return sheet.get_width() == side * 2 and sheet.get_region(Rect2i(TamerOutfit._corner(0) * side, Vector2i.ONE * side)).get_data() == own.get_data()


# --- Cosa ci sta -----------------------------------------------------------------------------

func _fits() -> bool:
	var text: Rect2 = _questions.view().text_box()
	var good: bool = SCREEN.encloses(text)
	for k: int in _state.count():
		var own: Rect2 = _questions.view().spot(k)
		good = good and SCREEN.grow(40.0).encloses(own)
		if _state.kind == QuestionsState.Kind.ANSWERS:
			good = good and not own.intersects(text)
		for other: int in k:
			good = good and not own.grow(-2.0).intersects(_questions.view().spot(other))
	return good


func _check_fits(what: String) -> void:
	_check("%s: ci sta tutto e niente si copre" % what, _fits(), str(_questions.view().text_box()))


# --- Da guardare -----------------------------------------------------------------------------

func _show(is_alone: bool) -> void:
	var picks: PackedInt32Array = [1, 0, 3, 0, 2, 2, 1] if is_alone else [0, 2, 0, 0, 1, 2, 1]
	var calm: bool = _shots.is_empty()
	for page: int in picks.size():
		if not calm and page == 2:
			await _until(func() -> bool: return _state.kind == QuestionsState.Kind.TAMER and _state.time > 1.9)
			await _shot("%d_domatore" % page)
		await _until_asking()
		await _seconds(1.1 if calm or _state.kind != QuestionsState.Kind.MONSTERS else 3.0)
		if _state.kind == QuestionsState.Kind.MONSTERS and calm:
			await _seconds(2.0)
		if not calm:
			await _shot("%d_a" % page)
		while _state.looked != picks[page]:
			await _key(KEY_D)
			await _seconds(0.55 if calm else 0.05)
		await _seconds(0.9)
		if not calm:
			await _shot("%d_b" % page)
		await _key(KEY_ENTER)
	await _until(func() -> bool: return not _questions.is_open())
	await _seconds(2.5)
	if not calm:
		await _shot("9_classe")
	await _key(KEY_ENTER)
	await _seconds(3.5)
	if not calm:
		await _shot("9_partita")


func _shot(what: String) -> void:
	RenderingServer.render_loop_enabled = true
	await _frames(5)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_shots, what])
	RenderingServer.render_loop_enabled = false


# --- Attrezzi --------------------------------------------------------------------------------

func _until_asking() -> void:
	await _until(func() -> bool: return _state.beat == QuestionsState.Beat.ASKING and _state.time > 0.4)


func _until(when: Callable) -> void:
	for k: int in 1500:
		_state = _questions.state()
		if when.call():
			return
		await get_tree().process_frame
	_check("si va avanti", false, "pagina %d, momento %d" % [_questions._page, _state.beat])


func _answer(which: int) -> void:
	while _state.looked != which:
		await _key(KEY_D)
	await _key(KEY_ENTER)


func _click(which: int) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = _questions.view().spot(which).get_center()
	_questions._input(event)
	await _frames(2)


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		await _frames(2)


func _seconds(length: float) -> void:
	await get_tree().create_timer(length).timeout


func _frames(count: int) -> void:
	for k: int in count:
		await get_tree().process_frame


func _check(what: String, right: bool, detail: String = "") -> void:
	_checks += 1
	_failures += 0 if right else 1
	print("%s %s%s" % ["[ok]" if right else "[NO]", what, "" if detail.is_empty() else " (%s)" % detail])
