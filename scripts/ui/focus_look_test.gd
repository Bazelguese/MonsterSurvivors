extends Node
## La veste smalto del Focus (passo S3): che tutto si legga e niente si copra. Coi pezzi veri della lista, della
## mira, della presentazione, della raffica e dell'All-Out, riempiti con tutte le mosse del gioco, le gemme, e
## squadre da due a quattro mostri. Scena: scenes/tests/test_focus_look.tscn; opzioni --quit-at-end,
## --shots=<cartella> (con lo schermo finto).

const LINKS: LinksConfig = preload("res://data/config/links.tres")
static var LINES: PackedStringArray = RosterLines.files()
const SCREEN: Rect2 = Rect2(0.0, 0.0, 1920.0, 1080.0)
const EXPECTED: int = 37

@onready var _wheel: TechniqueWheel = $TechniqueWheel
@onready var _aim: AimPreview = $AimPreview
@onready var _cut_in: FocusCutIn = $FocusCutIn
@onready var _stars: FocusConstellation = $FocusConstellation
@onready var _cinema: FocusCinema = $FocusCinema
@onready var _all_out: AllOutCut = $AllOutCut

var _shots: String = ""
var _checks: int = 0
var _failed: int = 0
var _errors: ScriptErrors = ScriptErrors.new()
var _moves: Array[TechniqueData] = []
var _gems: Array[MoveGemData] = []
# Quello che c'è in campo adesso.
var _techniques: Array[TechniqueData] = []
var _owners: Array[MonsterData] = []
var _slots: PackedInt32Array = PackedInt32Array()


func _ready() -> void:
	OS.add_logger(_errors)
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
	_scan("res://data/moves")
	for file: String in DirAccess.get_files_at("res://data/gems"):
		_gems.append(load("res://data/gems/" + file.trim_suffix(".remap")) as MoveGemData)
	_check(_moves.size() > 90 and _gems.size() >= 9, "mosse e gemme trovate", [_moves.size(), _gems.size()])
	await _frames(2)
	await _check_list()
	await _check_queue()
	await _check_squads()
	await _check_aim()
	await _check_cut_in()
	await _check_burst()
	await _check_all_out()
	OS.remove_logger(_errors)
	_check(_errors.count == 0, "nessun errore di script", _errors.told())
	_check(_checks == EXPECTED - 1, "tutti i controlli fatti", _checks + 1)
	print("Il Focus in smalto: %s (%d controlli, %d sbagliati)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, _failed])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


func _scan(folder: String) -> void:
	for under: String in DirAccess.get_directories_at(folder):
		if under != "test":
			_scan(folder + "/" + under)
	for file: String in DirAccess.get_files_at(folder):
		var move: TechniqueData = load(folder + "/" + file.trim_suffix(".remap")) as TechniqueData
		if move != null:
			_moves.append(move)


func _check(ok: bool, what: String, detail: Variant = "") -> void:
	_checks += 1
	if not ok:
		_failed += 1
	print("[%s] %s%s" % ["ok" if ok else "NO", what, "" if ok else "  (%s)" % str(detail).left(600)])


func _frames(count: int) -> void:
	for n: int in count:
		await get_tree().process_frame


func _photo(called: String) -> void:
	if _shots == "":
		return
	await _frames(2)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_shots, called])


# Una squadra di count mostri, ognuno con quelle mosse (a giro).
func _field(count: int, moves: Array[TechniqueData], each: int, stage: int = 0) -> void:
	_wheel.on_focus_changed(false)
	_techniques.clear()
	_owners.clear()
	_slots.clear()
	var names: PackedStringArray = PackedStringArray()
	var stages: PackedInt32Array = PackedInt32Array()
	for monster: int in count:
		var data: MonsterData = load("res://data/monsters/%s.tres" % LINES[monster % LINES.size()]) as MonsterData
		names.append(data.name_at(stage))
		stages.append(stage)
		for k: int in each:
			_techniques.append(moves[(monster * each + k) % moves.size()])
			_owners.append(data)
			_slots.append(monster)
	var team: PackedInt32Array = PackedInt32Array(range(mini(count, 4)))
	var reserve: PackedInt32Array = PackedInt32Array(range(4, count)) if count > 4 else PackedInt32Array()
	for node: Node in [_wheel, _aim, _cut_in, _stars, _all_out]:
		node.call(&"on_techniques_ready", _techniques, _owners, _slots)
	for node: Node in [_wheel, _cut_in, _stars, _all_out]:
		node.call(&"on_monster_stages_changed", stages)
	for node: Node in [_wheel, _aim, _stars]:
		node.call(&"on_monster_names_changed", names)
	_wheel.on_technique_queue_changed(PackedInt32Array())
	_wheel.on_technique_cooldowns_changed(PackedFloat32Array())
	_wheel.on_technique_gems_changed([] as Array[MoveGemData])
	_wheel.on_field_changed(team, reserve)
	_all_out.on_field_changed(team, reserve)
	_wheel.on_focus_amount_changed(100.0, 100.0)


func _open() -> void:
	_wheel.on_focus_changed(true)
	_wheel._process(1.0)
	await _frames(1)


# Le scritte [testo, grandezza, sinistra, base] fuori da un riquadro, troppo piccole, o una sull'altra.
func _bad(rect: Rect2, texts: Array[Array]) -> PackedStringArray:
	var wrong: PackedStringArray = PackedStringArray()
	var boxes: Array[Rect2] = []
	for text: Array in texts:
		var box: Rect2 = Rect2(text[2], text[3] - text[1] * 0.62, Enamel.wide(text[0], text[1]), text[1] * 0.66)
		if text[1] < Enamel.CONFIG.smallest:
			wrong.append("\"%s\" piccola (%d)" % [text[0], text[1]])
		if not rect.grow(1.0).encloses(box):
			wrong.append("\"%s\" esce" % text[0])
		for other: Rect2 in boxes:
			if other.intersects(box):
				wrong.append("\"%s\" ne tocca un'altra" % text[0])
		boxes.append(box)
	return wrong


# --- La lista ----------------------------------------------------------------------------------

func _check_list() -> void:
	var list: FocusMoves = _wheel.moves_piece()
	var queue: FocusQueue = _wheel.queue_piece()
	var squad: FocusSquad = _wheel.squad_piece()
	var wrong: PackedStringArray = PackedStringArray()
	var low: PackedStringArray = PackedStringArray()
	var lost: PackedStringArray = PackedStringArray()
	# Ogni mossa del gioco, scelta e no, con ogni gemma, in una lista di sei righe (quattro mosse, Cambia, Protegge).
	for from: int in range(0, _moves.size(), 4):
		var four: Array[TechniqueData] = []
		for k: int in 4:
			four.append(_moves[(from + k) % _moves.size()])
		_field(6, four, 4)
		var gems: Array[MoveGemData] = []
		for slot: int in _techniques.size():
			gems.append(_gems[(slot + from) % _gems.size()])
		_wheel.on_technique_gems_changed(gems)
		_wheel.on_guard_changed(0, -1, 0.5)
		_wheel.on_technique_cooldowns_changed(PackedFloat32Array([12.4, 0.0, 0.0, 0.0]))
		await _open()
		for cursor: int in 6:
			_wheel._cursor = cursor
			_wheel._tell()
			for k: int in 6:
				for what: String in _bad(list.row_rect(k), list.texts(k)):
					wrong.append(what)
			var foot: Rect2 = list.foot_rect()
			if foot.end.y > SCREEN.end.y - FocusMoves.BOTTOM + 1.0 or list.row_rect(0).position.y < 150.0:
				low.append("%s: %s" % [list._rows[cursor].name, foot])
			if cursor < 4:
				var said: String = " ".join(list.foot_rows().map(func(row: Array) -> String: return row[0]))
				var move: TechniqueData = four[cursor]
				if not said.contains(TechniqueInfo.describe(move, null, _wheel._gem_of(cursor))) or not said.contains(MoveChoice.character_line(move, LINKS, _wheel._gem_of(cursor))):
					lost.append(move.display_name)
			for row: Array in list.foot_rows():
				if Enamel.wide(row[0], FocusMoves.FOOT_SIZE) > FocusMoves.FOOT_ROOM + 16.0:
					wrong.append("sotto: \"%s\" esce" % row[0])
	_check(wrong.is_empty(), "lista: ogni nome e ogni nota sta nella sua lama, sopra i %d punti" % Enamel.CONFIG.smallest, wrong)
	_check(low.is_empty(), "lista: sei righe e la descrizione più lunga stanno nello schermo", low)
	_check(lost.is_empty(), "lista: descrizione, carattere e gemma si leggono interi", lost)
	_check(list.row_rect(list._cursor).end.x + 34.0 <= queue.rect(0).position.x - FocusQueue.FACE and list.foot_rect().position.y > queue.rect(3).end.y, "lista e coda non si toccano", [list.row_rect(list._cursor), list.foot_rect(), queue.rect(3)])
	_check(list.foot_rect().position.x > squad.face_rect(3).end.x - 20.0, "la descrizione non copre la squadra di quattro", [list.foot_rect(), squad.face_rect(3)])
	await _photo("1_lista_sei")
	# Chi non può: il perché, anche sulla lama grande.
	# Senza gemme: una di quelle del giro di prima può rendere la mossa gratis.
	_wheel.on_technique_gems_changed([] as Array[MoveGemData])
	_wheel._cursor = 0
	_wheel._tell()
	_check(list.texts(0).size() == 2 and list.texts(0)[1][0] == "12.4 s", "la mossa in ricarica lo dice anche da scelta", list.texts(0))
	_wheel._cursor = 1
	_wheel._tell()
	_check(list.texts(0)[1][0] == "12.4 s" and list.texts(1).size() == 1 and list._rows[1].cost > 0, "quella pronta ha solo nome e costo", [list.texts(0), list.texts(1), list._rows[1].cost])
	# Cliccando in mezzo a una riga si sceglie quella, anche se scegliendola le altre si spostano.
	var missed: PackedInt32Array = PackedInt32Array()
	for start: int in 6:
		for k: int in 6:
			_wheel._cursor = start
			_wheel._tell()
			var at: Vector2 = list.row_rect(k).get_center()
			_wheel._cursor = list.row_at(at)
			_wheel._tell()
			if _wheel._cursor != k or list.row_at(at) != k:
				missed.append(start * 10 + k)
	_check(missed.is_empty(), "il mouse prende la riga giusta e non salta", missed)
	# La riserva.
	_wheel._open_swap()
	_wheel.on_monster_life_changed(4, 60.0, 100.0)
	_wheel.on_monster_life_changed(5, 100.0, 100.0)
	_wheel._tell()
	wrong.clear()
	for k: int in 2:
		wrong.append_array(_bad(list.row_rect(k), list.texts(k)))
	_check(wrong.is_empty() and list.texts(1).size() == 2 and "Vita 60/100" in list.texts(0)[1][0], "chi entra dalla riserva: nome, livello e vita", [wrong, list.texts(0)])
	await _photo("2_cambia")
	_wheel._close_swap()


# --- La coda -----------------------------------------------------------------------------------

func _check_queue() -> void:
	var queue: FocusQueue = _wheel.queue_piece()
	var wrong: PackedStringArray = PackedStringArray()
	var names: Array[TechniqueData] = _moves.duplicate()
	names.sort_custom(func(a: TechniqueData, b: TechniqueData) -> bool: return Enamel.wide(a.display_name, 40) > Enamel.wide(b.display_name, 40))
	var cut: PackedStringArray = PackedStringArray()
	for from: int in range(0, names.size(), 4):
		var places: Array[FocusQueue.Place] = []
		for k: int in 4:
			var place: FocusQueue.Place = FocusQueue.Place.new()
			place.name = names[(from + k) % names.size()].display_name
			place.tones = Enamel.element(names[(from + k) % names.size()].type)
			place.reach = "arriva a 24" if k < 3 else "si spezza"
			place.is_broken = k == 3
			place.cost = 105
			place.boost = "+45%"
			place.is_aimed = k == 3
			place.characters = [["Detonatore", true], ["Apripista", false]] if k % 2 == 0 else [["Spalla", true], ["Chiusura", false]]
			places.append(place)
		queue.show_places(places)
		for k: int in 4:
			for what: String in _bad(queue.rect(k), queue.texts(k)):
				wrong.append(what)
			if queue.texts(k).size() != 3 + places[k].characters.size():
				cut.append(places[k].name)
	_check(wrong.is_empty(), "coda: quattro posti coi nomi più lunghi, tutto dentro", wrong)
	_check(cut.is_empty(), "coda: nessuna scritta resta fuori", cut)
	_check(queue.rect(3).end.y <= AimCard.TOP - 22.0, "la quarta riga sta sopra il riquadro della mira", queue.rect(3))
	# Dalla lista vera: chi, cosa, quanto, il posto di chi si mira.
	_field(3, _moves.slice(0, 6), 2)
	await _open()
	_wheel.on_technique_queue_changed(PackedInt32Array([0, 1]))
	_wheel._current = 1
	_wheel._choose_row(0)
	_wheel._tell()
	_check(queue.place_count() == 3 and queue._places[2].is_aimed and not queue._places[1].is_aimed and queue._places[0].picture != null and queue._places[1].cost > queue._places[0].cost, "la coda vera: due mosse, quella che si mira, chi le lancia e quanto costano")
	_wheel._cancel_choice()


# --- La squadra --------------------------------------------------------------------------------

func _check_squads() -> void:
	var squad: FocusSquad = _wheel.squad_piece()
	var wrong: PackedStringArray = PackedStringArray()
	for count: int in [2, 3, 4]:
		_field(count, _moves.slice(0, count * 3), 3, 2)
		_wheel.on_returning_changed(PackedInt32Array([count - 1]), 0.4)
		_wheel.on_ardor_changed(0, 3.0, 5.0)
		await _open()
		_wheel.on_technique_queue_changed(PackedInt32Array([0]))
		_wheel._tell()
		if squad.face_count() != count:
			wrong.append("%d musi" % squad.face_count())
		for k: int in count:
			if not SCREEN.encloses(squad.face_rect(k)) or squad.face_at(squad.face_rect(k).get_center()) != k:
				wrong.append("muso %d fuori posto" % k)
			if k > 0 and squad._middle(k).x - squad._middle(k - 1).x < FocusSquad.REACH + FocusSquad.REACH_OPEN + 16.0:
				wrong.append("musi che si toccano")
			for line: String in Enamel.wrapped(squad._faces[k].tag, FocusSquad.LINE_SIZE, FocusSquad.LINE_ROOM - 12.0):
				if Enamel.wide(line, FocusSquad.LINE_SIZE) > FocusSquad.LINE_ROOM:
					wrong.append("etichetta larga: " + line)
		await _photo("3_squadra_%d" % count)
	_check(wrong.is_empty(), "squadra di 2, 3 e 4: ogni muso al suo posto, si clicca, niente si tocca", wrong)
	_check(squad._faces[0].line == "ardore 3/5" and squad._faces[0].place == 1 and squad._faces[3].tag != "", "ognuno dice a che punto è, il posto in coda e se rientra", [squad._faces[0].line, squad._faces[0].place, squad._faces[3].tag])
	_wheel.on_monster_knocked_out(1)
	_wheel._tell()
	_check(squad._faces[1].is_down and not squad._faces[1].is_ready, "chi è a terra resta spento")
	_wheel.on_monster_revived(1, false)
	# I comandi non finiscono addosso alla squadra.
	var keys: Array[Array] = squad._keys
	var wide: float = 0.0
	for k: int in keys.size():
		var tall: int = FocusSquad.LAST_SIZE if k == keys.size() - 1 else FocusSquad.KEYS_SIZE
		wide += Enamel.wide(keys[k][0], tall) + Enamel.wide(keys[k][1], tall) + tall * 0.28 + 44.0
	_check(FocusSquad.KEYS_RIGHT - wide > squad.face_rect(3).end.x, "i comandi in basso a destra non toccano la squadra", wide)
	_check(squad.keys_text().contains("Spazio lancia") and squad.keys_text().contains("Clic destro"), "con una mossa in coda: lancia, e togli l'ultima", squad.keys_text())


# --- La mira -----------------------------------------------------------------------------------

func _check_aim() -> void:
	var card: AimCard = _aim.card()
	var wrong: PackedStringArray = PackedStringArray()
	_field(4, _moves, 1)
	var heavy: Array = [["124 colpiti", AimCard.HEAD, Color.WHITE], ["118 nell'area", 26, Color.WHITE], ["31 a terra (deboli)", 30, Color.WHITE], ["Squilibrio 1/3 → a terra!", 28, Color.WHITE],
			["Squilibrio 0/3: non debole", 28, Color.WHITE], ["12 reazioni", 28, Color.WHITE], ["9 resistono", 26, Color.WHITE], ["Adesso: 124 danni (x2.5)", 28, Color.WHITE], ["Clamidosauro  ·  Corruzione", 26, Color.WHITE]]
	for move: TechniqueData in _moves:
		card.show_aim(move.display_name, Enamel.element(move.type), heavy + [[TechniqueInfo.describe(move, null, null), 26, Color.WHITE]])
		if card.frame().position.y < 150.0 or card.frame().end.y > SCREEN.end.y - 60.0:
			wrong.append("%s: %s" % [move.display_name, card.frame()])
		for row: Array in card.rows():
			if row[1] < AimCard.HEAD and Enamel.wide(row[0], row[1]) > AimCard.RIGHT - AimCard.LEFT - AimCard.PAD.x + 16.0:
				wrong.append("esce: %s" % row[0])
			if row[1] < Enamel.CONFIG.smallest:
				wrong.append("piccola: %s" % row[0])
	_check(wrong.is_empty(), "mira: con tutto quello che può dire, per ogni mossa, sta nello schermo", wrong)
	card.show_aim("", Enamel.CONFIG.off, [])
	_check(not card.visible and not card.frame().has_area(), "senza mira il riquadro non c'è")
	await _frames(1)


# --- La presentazione --------------------------------------------------------------------------

func _check_cut_in() -> void:
	var longest: Array[TechniqueData] = _moves.duplicate()
	longest.sort_custom(func(a: TechniqueData, b: TechniqueData) -> bool: return Enamel.wide(a.display_name, 74) > Enamel.wide(b.display_name, 74))
	for count: int in [1, 2, 3, 4]:
		_field(count, longest.slice(0, count), 1, count % 3)
		for slot: int in count:
			_cut_in.on_aim_counted(slot, 14 - slot, slot)
		_cut_in.on_technique_queue_changed(PackedInt32Array(range(count)))
		_cut_in.on_cut_in_changed(true)
		_cut_in._time = 1.0
		_cut_in._place()
		var rects: Array[Rect2] = _cut_in.card_rects()
		var apart: bool = rects.size() == count
		for k: int in count:
			apart = apart and SCREEN.encloses(rects[k]) and rects[k].position.y >= FocusCutIn.HEAD_END
			if k > 0:
				apart = apart and not rects[k].intersects(rects[k - 1]) and rects[k].position.y < rects[k - 1].position.y
		_check(apart, "presentazione con %d: schede staccate, in salita, sotto al titolo e nello schermo" % count, rects)
		await _photo("4_presentazione_%d" % count)
		_cut_in.on_cut_in_changed(false)
	_check(_cut_in._cards[1].hit_lines().size() == 2 and _cut_in._cards[0].hit_lines() == [["14 presi", Enamel.CONFIG.paper]], "sulla scheda quanti ne prende, e i deboli solo se ce ne sono", _cut_in._cards[0].hit_lines())
	_check(LINE_SMALLEST * FocusCutIn.SCALE[3] >= Enamel.CONFIG.smallest, "con quattro schede le scritte restano leggibili")


const LINE_SMALLEST: float = CutInCard.LINE_SIZE


# --- La raffica --------------------------------------------------------------------------------

func _check_burst() -> void:
	_field(3, _moves.slice(0, 3), 1)
	_stars._burst = true
	_stars._shot = 2
	_stars._total = 3
	_stars._windup_age = 1.0
	_stars._strike_age = -1.0
	_stars._target = {"technique": _techniques[1], "slot": 1, "at": Vector2.ZERO, "tones": Enamel.element(_techniques[1].type), "age": 1.0}
	await _frames(2)
	var said: Dictionary = _stars.name_piece().shown()
	_check(said.name == _techniques[1].display_name and said.who == _owners[1].name_at(0) and said.shot == 2 and said.total == 3 and said.visible, "raffica: chi, con cosa, e a che colpo siamo", said)
	var small: PackedStringArray = PackedStringArray()
	for move: TechniqueData in _moves:
		if Enamel.fit(move.display_name, BurstName.NAME_SIZE, BurstName.room_of(move.display_name)) < 60:
			small.append(move.display_name)
	_check(small.is_empty(), "raffica: i nomi delle mosse restano grandi", small)
	var board: BurstBoard = _cinema.board()
	board.show_shot(6, 6, 4, PackedStringArray(["Vampata"]), PackedStringArray(["caduta a catena"]), 1.2)
	_check(board.shown() == "6 colpiti | tutti deboli | 4 a terra | Vampata | incastro: caduta a catena", "raffica: quanti colpiti e cosa gli è successo", board.shown())
	await _photo("5_raffica")
	# Il nome più lungo del gioco allunga la sua lama.
	var longest: TechniqueData = _moves[0]
	for move: TechniqueData in _moves:
		if move.display_name.length() > longest.display_name.length():
			longest = move
	_stars._target = {"technique": longest, "slot": 1, "at": Vector2.ZERO, "tones": Enamel.element(longest.type), "age": 1.0}
	await _photo("5_raffica_lunga")
	board.show_shot(0, 0, 0, PackedStringArray(), PackedStringArray(), 1.2)
	_check(board.shown() == "", "un colpo che non prende nessuno non scrive niente")
	_stars._strike_age = 5.0
	await _frames(2)
	_check(not _stars.name_piece().visible, "dopo il colpo il nome se ne va")
	_stars._burst = false
	_stars._target = {}


# --- L'All-Out ---------------------------------------------------------------------------------

func _check_all_out() -> void:
	_wheel.on_focus_changed(false)
	for count: int in [2, 3, 4]:
		_field(count, _moves.slice(0, count), 1, 2)
		_all_out.on_gather_requested(0.4)
		_all_out._age = 0.35
		_all_out._process(0.0)
		if count == 3:
			_check(_all_out.is_shown() and _all_out.shown_team() == 3, "All-Out: i musi di chi è in campo", _all_out.shown_team())
			_check(_all_out._word.rooms().all(func(slice: Rect2) -> bool: return SCREEN.grow(-10.0).encloses(slice)), "All-Out: la scritta sta nello schermo", _all_out._word.rooms())
		await _photo("6_all_out_%d" % count)
		_all_out.on_all_out_hit()
		_all_out._process(1.0)
	_check(not _all_out.is_shown(), "All-Out: dopo il colpo la striscia se ne va")
