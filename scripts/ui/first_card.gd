class_name FirstCard
extends FirstPart
## A destra nella prima schermata: il nome sulla sua lama e, sotto, chi è quel mostro; mentre si legge una mossa,
## tutto quello che si sa di lei. Nel passo della classe resta solo chi parte. In fondo il comando di Invio.

const NAME_AT: Vector2 = Vector2(1516.0, 112.0)
const NAME_ROOM: float = 380.0
const LEFT: float = 1516.0
const ROOM: float = 388.0
const TOP: float = 150.0
const FIRST_LINE: float = 188.0
## Fin dove può arrivare il testo: sotto c'è il comando.
const LAST_LINE: float = 634.0
const SIZES: PackedInt32Array = [27, 26, 25, 24]
const GEM_ROW: float = 36.0
const GEMS_AT: float = 92.0
const GO_AT: Vector2 = Vector2(1452.0, 652.0)
const CLASS_GO_AT: Vector2 = Vector2(1400.0, 962.0)
const GO_TALL: float = 62.0
const ZONE_WORDS: PackedStringArray = ["attorno a te", "in mezzo ai nemici", "sul perimetro"]
const MATE_RADIUS: float = 52.0


func _init() -> void:
	super()
	enters_from = Vector2(620.0, 0.0)


func _carve() -> void:
	if state.step == FirstState.Step.CLASS:
		_who_goes()
		_go(CLASS_GO_AT)
		return
	var is_missing: bool = state.is_missing(state.looked)
	var tones: EnamelTones = tones_of(state.monster())
	_low.plate(Enamel.blade(Vector2(1478.0, 44.0), Vector2(600.0, 92.0), -0.02, 0.0, 26.0), Enamel.dimmed(tones) if is_missing else tones, 8.0, Vector2(1478.0, 90.0), Vector2(1960.0, 90.0), 92.0)
	var title: String = page.name_of(state.looked)
	_put(NAME_AT, title, Enamel.fit(title, 70, NAME_ROOM), BONE)
	# Il fondo nero è alto quanto quello che c'è scritto: prima si prova, poi si scrive.
	var end: float = 0.0
	var size_px: int = SIZES[-1]
	for tried: int in SIZES:
		size_px = tried
		end = _measured(size_px)
		if end <= LAST_LINE:
			break
	_low.flat(PackedVector2Array([Vector2(1500.0, TOP), Vector2(1960.0, TOP), Vector2(1960.0, end + 8.0), Vector2(1466.0, end + 8.0)]), Enamel.CONFIG.ink)
	_tell(size_px)
	_go(GO_AT)


## Fin dove arriva il testo a questa grandezza.
func _measured(size_px: int) -> float:
	var before: Vector3i = Vector3i(items.size(), _ink_calls.size(), spots.size())
	var sheet: EnamelSheet = _low
	_low = EnamelSheet.new()
	_low.begin()
	var end: float = _tell(size_px)
	_low.free()
	_low = sheet
	items.resize(before.x)
	_ink_calls.resize(before.y)
	spots.resize(before.z)
	return end


func _tell(size_px: int) -> float:
	var at: Vector2 = Vector2(LEFT, FIRST_LINE)
	if state.is_missing(state.looked):
		at.y = _say(at, [[state.monster().element_words(0) + ".", tones_of(state.monster()).tones[3]]] as Array[Array], size_px, ROOM)
		return _say(at, [["Non è ancora con te.", BONE]] as Array[Array], size_px, ROOM) - size_px
	if state.told >= 0:
		return _tell_move(state.reads()[state.told], size_px) - size_px
	return _tell_monster(size_px) - size_px


func _tell_monster(size_px: int) -> float:
	var data: MonsterData = state.monster()
	var at: Vector2 = Vector2(LEFT, FIRST_LINE)
	at.y = _say(at, [[data.element_words() + ".", tones_of(data).tones[3]], [FirstPage.capital(data.role) + ".", BONE]] as Array[Array], size_px, ROOM) + 6.0
	at.y = _say(at, [[FirstPage.capital(data.pitch), BONE]] as Array[Array], size_px, ROOM) + 10.0
	at.y = _gems(at, "Batte", true, size_px)
	at.y = _gems(at, "Teme", false, size_px) + 6.0
	if data.values != null:
		at.y = _say(at, [["Indole", DIM], [MonsterData.STAT_NAMES[data.values.nature] + ".", BONE]] as Array[Array], size_px, ROOM)
	at.y = _say(at, [["Sta", DIM], [ZONE_WORDS[data.zone] + ".", BONE]] as Array[Array], size_px, ROOM)
	if state.note != "":
		at.y = _say(at, [[state.note.trim_suffix(".") + ".", GOLD]] as Array[Array], size_px, ROOM)
	at.y = _keys(at, [["Spazio", "leggi le mosse", &"read", 0]] as Array[Array], size_px) * 0.0 + at.y + size_px * 1.18
	return at.y


## Gli elementi che batte, o che lo battono, con la loro gemma.
func _gems(at: Vector2, label: String, beats: bool, size_px: int) -> float:
	_put(at, label, size_px, DIM)
	var own: Array[TypeData] = state.monster().elements(0)
	var x: float = at.x + GEMS_AT
	var found: bool = false
	for other: TypeData in FirstPage.CHART.elements():
		if not (FirstPage.CHART.beats(own, other) if beats else FirstPage.CHART.hits_weakness(other, own)):
			continue
		var wide: float = Enamel.wide(other.display_name, size_px)
		if found and x + 20.0 + wide > LEFT + ROOM:
			x = at.x + GEMS_AT
			at.y += GEM_ROW - 2.0
		found = true
		_low.gem(Vector2(x, at.y - 9.0), 10.0, Enamel.element(other), 1.0, 4.0)
		_put(Vector2(x + 20.0, at.y), other.display_name, size_px, BONE)
		x += 20.0 + wide + 32.0
	if not found:
		_put(Vector2(x - 8.0, at.y), "nessuno", size_px, BONE)
	return at.y + GEM_ROW


## Di una mossa: cosa fa, il carattere, come va nel duello e come aiuta. I numeri sono nella tabella.
func _tell_move(move: TechniqueData, size_px: int) -> float:
	var at: Vector2 = Vector2(LEFT, FIRST_LINE + 6.0)
	_put(at, move.display_name, Enamel.fit(move.display_name, 38, ROOM), GOLD)
	at.y += size_px + 14.0
	var data: MonsterData = state.monster()
	var element: TypeData = move.element_in(data, 0)
	if page.is_common(move):
		at.y = _say(at, [["La imparano tutti.", DIM]] as Array[Array], size_px, ROOM)
	if element != null and element != data.primary_type:
		at.y = _say(at, [[element.display_name + ".", Enamel.element(element).tones[3]]] as Array[Array], size_px, ROOM)
	at.y = _say(at, [[FirstPage.capital(FirstPage.does(move, element)) + ".", BONE]] as Array[Array], size_px, ROOM) + 6.0
	if page.is_common(move) and move.owner_element and data.has_two_elements(0):
		at.y = _say(at, [["J", GOLD], ["un altro elemento.", DIM]] as Array[Array], size_px, ROOM) + 6.0
	if state.has_characters and move.character != null:
		at.y = _say(at, [[move.character.display_name + ".", GOLD], ["%s, %s." % [FirstPage.capital(move.character.when_text), move.character.text], BONE]] as Array[Array], size_px, ROOM) + 6.0
	# Come aiuta lo dice per intero la seconda frase: nella prima sarebbe scritto due volte.
	for line: String in [TechniqueInfo.duel_line(move).get_slice(" · se attacca il boss", 0), TechniqueInfo.help_line(move)]:
		if line != "":
			at.y = _say(at, FirstPage.split(line), size_px, ROOM) + 6.0
	return at.y


# Nel passo della classe: chi parte, uno col nome, in tanti coi musi.
func _who_goes() -> void:
	if state.team.size() == 1:
		var tones: EnamelTones = tones_of(state.monsters[state.team[0]])
		_low.plate(Enamel.blade(Vector2(1440.0, 44.0), Vector2(600.0, 84.0), -0.02, 0.0, 26.0), tones, 8.0, Vector2(1440.0, 86.0), Vector2(1960.0, 86.0), 84.0)
		var words: String = "Con %s" % state.monsters[state.team[0]].name_at(0)
		_put(Vector2(1480.0, 106.0), words, Enamel.fit(words, 58, 410.0), BONE)
		return
	for k: int in state.team.size():
		_rhomb(_low, _mid, _mid_calls, state.monsters[state.team[k]], Vector2(1850.0 - (state.team.size() - 1 - k) * (MATE_RADIUS * 2.0 + 12.0), 78.0), MATE_RADIUS, true, false)


func _go(at: Vector2) -> void:
	var can: bool = state.can_go
	var tones: EnamelTones = tones_of(state.monster()) if state.step == FirstState.Step.WHO else Enamel.cloth_of(state.tamer_class().tamer_scarf)
	var room: float = 1920.0 - at.x
	_low.plate(Enamel.blade(at, Vector2(room + 60.0, GO_TALL), -0.014, 0.0, 22.0), tones if can else Enamel.dimmed(tones), 6.0, at + Vector2(0.0, 30.0), at + Vector2(room, 30.0), GO_TALL)
	var key: float = _put(at + Vector2(42.0, 43.0), "Invio", 30, BONE if can else DIM)
	var words: String = state.go
	_put(at + Vector2(56.0 + key, 43.0), words, Enamel.fit(words, 36, room - key - 76.0), _lit(BONE if can else DIM, &"go", 0))
	_spot(Rect2(at.x, at.y - 8.0, room, GO_TALL + 8.0), &"go", 0)
