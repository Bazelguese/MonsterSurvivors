class_name FocusCutIn
extends CanvasLayer
## La presentazione alla chiusura del Focus (ritmo alla Persona, chiesta da
## Davide il 2026-12-03): a gioco fermo, prima della raffica, si vedono le
## tecniche in coda. Dal 2026-12-19 in veste Elettrico (passo E6): la scena si
## scurisce, entra il titolo COSTELLAZIONE e una scheda inclinata del colore
## dell'elemento per tecnica, che entrano di lato una dopo l'altra, unite da
## linee che brillano. Il sistema Tempo dice quando comincia e quando finisce.
## Gira a tempo reale. Solo disegno. Tempi e misure in
## data/config/focus_cut_in.tres. (Gli stili di prima, uno alla volta, a fasce
## oblique e coi ritratti a lato, sono stati tolti con la veste Elettrico.)
## Dal 2026-12-22 (schermate di scelta, passo P3, deciso da Davide): schede
## più piccole, in salita lungo la linea che le unisce; sotto ogni scheda un
## foglietto coi numeri (costo in Focus, danno, nemici presi e quanti deboli,
## come si leggevano mirando); in alto a destra il totale della raffica.

## Ritardo fra una scheda e la successiva, entrata e uscita (secondi), da
## quanto lontano entrano (pixel), misure delle schede.
const ELECTRIC_STAGGER: float = 0.12
const ELECTRIC_SLIDE: float = 0.22
const ELECTRIC_LEAVE: float = 0.18
const ELECTRIC_FROM: float = 900.0
const ELECTRIC_CARD: Vector2 = Vector2(380.0, 370.0)
## Di quanto sale ogni scheda rispetto a quella prima (pixel), e dov'è il
## centro della fila (parte dell'altezza dello schermo).
const ELECTRIC_RISE: float = 90.0
const ELECTRIC_MIDDLE: float = 0.54
## Quanta parte dello schermo occupa la fila (da bordo a bordo); con quattro
## mosse di più, così le schede stanno staccate senza stringersi.
const ELECTRIC_SPREAD: float = 0.76
const ELECTRIC_SPREAD_FOUR: float = 0.9
## Spazio fra una scheda e l'altra, oltre alla loro inclinazione.
const ELECTRIC_GAP: float = 120.0
const ELECTRIC_GAP_FOUR: float = 100.0
## Il foglietto dei numeri in fondo alla scheda: altezza, e dopo quanti
## secondi dall'entrata della scheda compare.
const NOTE_HEIGHT: float = 62.0
const NOTE_DELAY: float = 0.1
const NOTE_WEAK: Color = Color(0.75, 0.48, 0.0)
const NOTE_GREY: Color = Color(0.32, 0.32, 0.37)
## Colpi legati: il foglietto dei caratteri, sopra la scheda a destra (quota
## della sua larghezza, altezza, distanza dalla scheda).
const LINK_NOTE_WIDTH: float = 0.62
const LINK_NOTE_HEIGHT: float = 50.0
const LINK_NOTE_GAP: float = 10.0
const BREAKS: Color = Color(0.82, 0.05, 0.1)
## Quanto schiarisce il lampo d'entrata del mostro (modulazione sopra 1 = verso il bianco).
const FLASH_GAIN: float = 6.0

## L'annuncio della raffica è comparso (per il suono): il titolo.
signal announce_shown
## È comparsa la scheda numero index (per il suono).
signal cut_in_shown(index: int)

@export var config: FocusCutInConfig
## I numeri del costo in Focus di una tecnica (di base e in più per ogni
## tecnica dello stesso mostro già in coda). Vuoto: il costo non si scrive.
@export var time_config: TimeConfig
## Colpi legati: il costo scritto è quello pagato davvero. Vuoto: si rifà il conto.
@export var links_config: LinksConfig

@onready var _canvas: Control = %Canvas

var _techniques: Array[TechniqueData] = []
var _owners: Array[MonsterData] = []
var _owner_slots: PackedInt32Array = PackedInt32Array()
# Lo stadio di ogni mostro (uno per slot della squadra): sprite e nome sono i suoi.
var _stages: PackedInt32Array = PackedInt32Array()
var _queue: PackedInt32Array = PackedInt32Array()
# La coda fotografata alla chiusura del Focus: è quella che viene presentata.
var _shown: PackedInt32Array = PackedInt32Array()
var _time: float = 0.0
var _active: bool = false
var _last_shown: int = -2  # l'ultimo pezzo annunciato col segnale (-1 = titolo)
# Nemici presi e deboli di ogni tecnica confermata (slot -> Vector2i), come
# si leggevano mirando; e il costo di base di una tecnica adesso (-1 = quello dei dati).
var _counts: Dictionary = {}
var _focus_cost: float = -1.0
# Quanto si è pagata ogni tecnica in coda, e la stessa cosa fotografata per la
# presentazione.
var _paid: PackedFloat32Array = PackedFloat32Array()
var _shown_paid: PackedFloat32Array = PackedFloat32Array()
# Colpi legati: la gemma di ogni tecnica, e l'ultima anteprima (alla chiusura
# del Focus: la coda che parte).
var _gems: Array[MoveGemData] = []
var _link_moves: Array[TechniqueData] = []
var _link_gems: Array[MoveGemData] = []
var _reach: PackedInt32Array = PackedInt32Array()
var _broken: PackedByteArray = PackedByteArray()


func _ready() -> void:
	_canvas.draw.connect(_draw_cut_ins)
	_canvas.visible = false


func _process(delta: float) -> void:
	if _active:
		_time += delta
		var piece: int = _current_piece()
		# Un segnale per ogni pezzo nuovo, anche se ne sono entrati più insieme.
		while _last_shown < piece:
			_last_shown += 1
			if _last_shown == -1:
				announce_shown.emit()
			elif _last_shown >= 0:
				cut_in_shown.emit(_last_shown)
	_canvas.visible = _active
	if _canvas.visible:
		_canvas.queue_redraw()


# Quale pezzo si vede adesso: -1 il titolo, poi le schede (l'ultima entrata).
func _current_piece() -> int:
	if _time < ELECTRIC_STAGGER * 0.5:
		return -1
	return mini(int(_time / ELECTRIC_STAGGER), _shown.size() - 1)


## Da collegare ai segnali techniques_ready e techniques_changed della squadra.
func on_techniques_ready(techniques: Array[TechniqueData], owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_techniques = techniques
	_owners = owners
	_owner_slots = owner_slots


## Da collegare al segnale monster_stages_changed della squadra.
func on_monster_stages_changed(stages: PackedInt32Array) -> void:
	_stages = stages


## Da collegare al segnale technique_queue_changed della squadra.
func on_technique_queue_changed(slots: PackedInt32Array) -> void:
	_queue = slots
	# I conteggi di una tecnica tolta dalla coda non servono più.
	for slot: int in _counts.keys():
		if not slots.has(slot) and not (_active and _shown.has(slot)):
			_counts.erase(slot)


## Da collegare al segnale aim_counted della mira: quanti nemici prende la
## tecnica appena confermata e quanti sono deboli.
func on_aim_counted(slot: int, count: int, weak_count: int) -> void:
	_counts[slot] = Vector2i(count, weak_count)


## Da collegare al segnale focus_cost_changed del sistema Tempo: quanto costa
## adesso una tecnica (cambia con l'Affilatura).
func on_focus_cost_changed(cost: float) -> void:
	_focus_cost = cost


## Da collegare al segnale queue_paid_changed del sistema Tempo: quanto si è
## pagata davvero ogni tecnica in coda (con sconti e gemme).
func on_queue_paid_changed(paid: PackedFloat32Array) -> void:
	_paid = paid


# Classe: per quanto si moltiplica ogni mossa in coda, e in quella che si vede.
var _class_factors: PackedFloat32Array = PackedFloat32Array()
var _shown_factors: PackedFloat32Array = PackedFloat32Array()


## Da collegare al segnale class_forecast_changed del combattimento: il danno
## scritto è quello che parte davvero.
func on_class_forecast_changed(factors: PackedFloat32Array) -> void:
	_class_factors = factors


## Da collegare al segnale technique_gems_changed della squadra: il danno scritto
## tiene conto del prezzo della gemma.
func on_technique_gems_changed(gems: Array[MoveGemData]) -> void:
	_gems = gems


## Da collegare al segnale link_forecast_changed della squadra.
func on_link_forecast_changed(moves: Array[TechniqueData], gems: Array[MoveGemData], _aims: PackedVector2Array) -> void:
	_link_moves = moves
	_link_gems = gems


## Da collegare al segnale link_preview_changed dell'orda.
func on_link_preview_changed(reach: PackedInt32Array, broken: PackedByteArray, _scales: PackedFloat32Array, _linked: PackedVector2Array) -> void:
	_reach = reach
	_broken = broken


## Cosa si scrive dei colpi legati sulla scheda numero index (vedi
## LinkView.marks); vuoto se sono spenti o non si sa.
func shown_marks(index: int) -> Dictionary:
	var list: PackedInt32Array = _shown if _active else _queue
	if links_config == null or index >= list.size() or index >= _link_moves.size() or _link_moves[index].forecast.slot != list[index]:
		return {}
	return LinkView.marks(_link_moves, _link_gems, index, _reach, _broken)


# Quanto danno resta col prezzo della gemma (Testarda, Staffetta).
func _gem_damage(slot: int) -> float:
	return LinkRules.gem_factor(_gems[slot], "damage") if links_config != null and slot < _gems.size() else 1.0


## I numeri della scheda numero index della presentazione: "focus" (-1 = non
## si sa), "damage" (0 = non fa danno), "per_second" (vero: il danno è al
## secondo), "hits" e "weak" (-1 = non si sa). Per le prove.
func shown_numbers(index: int) -> Dictionary:
	var list: PackedInt32Array = _shown if _active else _queue
	if index < 0 or index >= list.size() or list[index] >= _techniques.size():
		return {}
	var slot: int = list[index]
	var technique: TechniqueData = _techniques[slot]
	var counted: Vector2i = _counts.get(slot, Vector2i(-1, -1))
	var factors: PackedFloat32Array = _shown_factors if _active else _class_factors
	var class_factor: float = factors[index] if index < factors.size() else 1.0
	return {"focus": _cost_of(list, index), "damage": (technique.damage if technique.damage > 0.0 else technique.damage_per_second) * _gem_damage(slot) * class_factor,
			"per_second": technique.damage <= 0.0 and technique.damage_per_second > 0.0, "hits": _hits_of(index), "weak": counted.y}


# Quanti nemici prende la mossa numero index, dappertutto lo stesso numero: coi
# colpi legati anche quelli lungo i fili, se no (o se al lancio non colpisce)
# quelli contati mirando. -1 = non si sa.
func _hits_of(index: int) -> int:
	if not shown_marks(index).is_empty() and index < _reach.size() and _link_moves[index].strikes_at_launch():
		return _reach[index]
	return (_counts.get((_shown if _active else _queue)[index], Vector2i(-1, -1)) as Vector2i).x


## Il totale della raffica com'è scritto in alto a destra. Per le prove.
func shown_total() -> String:
	var list: PackedInt32Array = _shown if _active else _queue
	var parts: PackedStringArray = PackedStringArray(["%d %s" % [list.size(), "TECNICA" if list.size() == 1 else "TECNICHE"]])
	var focus: float = 0.0
	var hits: int = 0
	var counted: bool = false
	for k: int in list.size():
		focus += maxf(_cost_of(list, k), 0.0)
		if _hits_of(k) >= 0:
			hits += _hits_of(k)
			counted = true
	if time_config != null:
		parts.append("%d FOCUS" % roundi(focus))
	if counted:
		parts.append("%d %s" % [hits, "COLPITO" if hits == 1 else "COLPITI"])
	return "  ·  ".join(parts)


# Quanto è costata la tecnica al posto index della coda: coi colpi legati
# quello pagato davvero; se no il costo di base
# (con lo sconto dell'Affilatura) più il supplemento per ogni tecnica dello
# stesso mostro che viene prima (stesso conto della lista del Focus).
func _cost_of(list: PackedInt32Array, index: int) -> float:
	if time_config == null:
		return -1.0
	var paid: PackedFloat32Array = _shown_paid if _active else _paid
	if links_config != null and index < paid.size():
		return paid[index]
	var base: float = time_config.focus_cost_per_technique
	var share: float = (_focus_cost if _focus_cost >= 0.0 else base) / base if base > 0.0 else 1.0
	var monster: int = _owner_slots[list[index]] if list[index] < _owner_slots.size() else -1
	var repeat: int = 0
	for k: int in index:
		if list[k] < _owner_slots.size() and _owner_slots[list[k]] == monster:
			repeat += 1
	return (base + time_config.focus_cost_repeat * repeat) * share


## Da collegare al segnale cut_in_changed del sistema Tempo.
func on_cut_in_changed(active: bool) -> void:
	_active = active
	_time = 0.0
	_last_shown = -2
	if active:
		_shown = _queue.duplicate()
		_shown_paid = _paid
		_shown_factors = _class_factors
	_canvas.visible = active
	_canvas.queue_redraw()


## Da collegare al segnale technique_launched della squadra. Con gli stili di
## prima entravano i ritratti a lato; oggi non serve (resta per i collegamenti).
func on_technique_launched(_slot: int, _technique: TechniqueData, _origin: Vector2, _a: Vector2, _b: Vector2) -> void:
	pass


func _stage_of(slot: int) -> int:
	if slot < _owner_slots.size() and _owner_slots[slot] < _stages.size():
		return _stages[_owner_slots[slot]]
	return 0


func _draw_cut_ins() -> void:
	if _active and not _shown.is_empty():
		_draw_electric(_canvas.size, _time)


# Veste Elettrico (2026-12-19; rifatta il 2026-12-22): la scena si scurisce,
# in alto a sinistra entra il titolo COSTELLAZIONE e a destra il totale della
# raffica; poi una scheda inclinata per tecnica, del colore del suo elemento,
# che entra da destra con le righe veloci, ognuna più in alto di quella prima;
# dentro il mostro (con il lampo d'entrata), il nome della tecnica, chi la
# lancia, in alto il numero e in fondo il foglietto coi numeri. Le schede sono
# unite da linee che brillano. Alla fine tutto esce a sinistra.
func _draw_electric(view: Vector2, t: float) -> void:
	var total: float = config.pause_seconds(_shown.size())
	var leave: float = _ease_in(clampf((t - (total - ELECTRIC_LEAVE)) / ELECTRIC_LEAVE, 0.0, 1.0))
	var dim: float = clampf(t / 0.1, 0.0, 1.0) * (1.0 - leave)
	_canvas.draw_rect(Rect2(Vector2.ZERO, view), Color(0.02, 0.02, 0.04, config.dim_alpha * dim))
	if t < 0.08:
		_canvas.draw_rect(Rect2(Vector2.ZERO, view), Color(1.0, 1.0, 1.0, 0.35 * (1.0 - t / 0.08)))
	var n: int = _shown.size()
	var white: Color = ElectricUi.style().white
	var cards: Array[Rect2] = card_rects()
	var centers: Array[Vector2] = []
	var enters: Array[float] = []
	for k: int in n:
		var enter: float = _ease_out(clampf((t - 0.08 - k * ELECTRIC_STAGGER) / ELECTRIC_SLIDE, 0.0, 1.0))
		centers.append(cards[k].get_center() + Vector2((1.0 - enter) * ELECTRIC_FROM - leave * view.x * 0.6, 0.0))
		enters.append(enter)
	# Il titolo in alto a sinistra, che entra ingrandito.
	var word: float = _ease_out(clampf(t / 0.2, 0.0, 1.0))
	var accent: Color = ElectricUi.vivid(_techniques[_shown[0]].type.color) if _shown[0] < _techniques.size() else white
	var bump: float = 1.0 + 0.3 * (1.0 - word)
	_canvas.draw_set_transform(Vector2(view.x * 0.08, view.y * 0.165 - leave * 120.0), 0.0, Vector2(bump, bump))
	ElectricUi.say(_canvas, Vector2.ZERO, "COSTELLAZIONE", 104, white, accent, 0.0, 6.0, word * (1.0 - leave))
	_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Il totale della raffica, su un foglietto in alto a destra, che entra da destra.
	var sum: float = _ease_out(clampf((t - 0.12) / 0.22, 0.0, 1.0))
	var sum_text: String = shown_total()
	var sum_width: float = ElectricUi.text_width(ElectricUi.small_font(), sum_text, 28, 2.0) + 64.0
	var sum_rect: Rect2 = Rect2(view.x * 0.92 - sum_width + (1.0 - sum) * 260.0, view.y * 0.165 - 52.0 - leave * 120.0, sum_width, 58.0)
	ElectricUi.note(_canvas, sum_rect, accent, sum * (1.0 - leave))
	ElectricUi.write(_canvas, Vector2(sum_rect.get_center().x, sum_rect.position.y + 39.0), sum_text, 28, Color(ElectricUi.style().black, sum * (1.0 - leave)), 0.5, 2.0)
	# Le linee fra una scheda e l'altra, quando sono entrate tutte e due.
	for k: int in range(1, n):
		if _shown[k] >= _techniques.size():
			continue
		var share: float = minf(enters[k - 1], enters[k])
		ElectricUi.link(_canvas, centers[k - 1], centers[k - 1].lerp(centers[k], share), ElectricUi.vivid(_techniques[_shown[k]].type.color), 5.0, 1.0 - leave)
	for k: int in n:
		var slot: int = _shown[k]
		if slot >= _techniques.size() or enters[k] <= 0.0:
			continue
		var technique: TechniqueData = _techniques[slot]
		var owner: MonsterData = _owners[slot]
		var tint: Color = ElectricUi.vivid(technique.type.color)
		var rect: Rect2 = Rect2(centers[k] - cards[k].size * 0.5, cards[k].size)
		var alpha: float = 1.0 - leave
		ElectricUi.panel(_canvas, rect, tint, true, alpha)
		# Righe veloci dietro la scheda mentre entra.
		var speed: float = 1.0 - enters[k]
		for r: int in 6:
			var y: float = rect.position.y + 40.0 + fposmod(sin(k * 7.0 + r) * 43758.5, 1.0) * (rect.size.y - 80.0)
			var x: float = rect.end.x + 30.0 + fposmod(sin(r * 3.3 + k) * 43758.5, 1.0) * 80.0
			_canvas.draw_line(Vector2(x, y), Vector2(x + 140.0 + speed * 500.0, y), Color(tint.lightened(0.5), 0.6 * alpha), 2.0)
		var local: float = t - 0.08 - k * ELECTRIC_STAGGER
		var flash: float = clampf(1.0 - local / maxf(config.flash_seconds, 0.001), 0.0, 1.0)
		var tall: float = rect.size.y * 0.5
		var side: float = -1.0 if k % 2 == 0 else 1.0
		_draw_portrait(owner, _stage_of(slot), rect.position + Vector2(rect.size.x * 0.52, rect.size.y * 0.56), side, tint, alpha, tall / config.portrait_height, flash)
		var label: String = technique.display_name.to_upper()
		var label_size: int = ElectricUi.fit(ElectricUi.title_font(), label, 58, rect.size.x - 30.0, 1.0, 24)
		ElectricUi.say(_canvas, Vector2(rect.position.x + rect.size.x * 0.5 - 14.0, rect.position.y + rect.size.y * 0.68), label, label_size, white, tint, 0.5, 1.0, alpha)
		var who: String = "%s  ·  %s" % [owner.name_at(_stage_of(slot)).to_upper(), technique.type.display_name.to_upper()]
		ElectricUi.write(_canvas, Vector2(rect.position.x + rect.size.x * 0.5 - 20.0, rect.position.y + rect.size.y * 0.755), who, 17, Color(ElectricUi.ink_on(tint), alpha), 0.5, 3.0)
		ElectricUi.say(_canvas, rect.position + Vector2(38.0, 70.0), "%02d" % (k + 1), 66, ElectricUi.ink_on(tint), tint, 0.0, 1.0, alpha)
		_draw_marks(k, rect, tint, alpha * clampf((local - ELECTRIC_SLIDE - NOTE_DELAY) / 0.12, 0.0, 1.0))
		_draw_numbers(k, rect, tint, alpha * clampf((local - ELECTRIC_SLIDE - NOTE_DELAY) / 0.12, 0.0, 1.0))


## Le schede ferme al loro posto (senza l'inclinazione).
func card_rects() -> Array[Rect2]:
	var view: Vector2 = _canvas.size
	var n: int = _shown.size()
	var four: bool = n > 3
	var spread: float = ELECTRIC_SPREAD_FOUR if four else ELECTRIC_SPREAD
	var room: float = view.x * spread / n if four else view.x / n
	var card_size: Vector2 = Vector2(minf(ELECTRIC_CARD.x, room - (ELECTRIC_GAP_FOUR if four else ELECTRIC_GAP)), ELECTRIC_CARD.y)
	var rects: Array[Rect2] = []
	for k: int in n:
		var center: Vector2 = Vector2(view.x * (0.5 + spread * ((k + 0.5) / n - 0.5)), view.y * ELECTRIC_MIDDLE - (k - (n - 1) * 0.5) * ELECTRIC_RISE)
		rects.append(Rect2(center - card_size * 0.5, card_size))
	return rects


## Di quanto il lato alto di una scheda sporge a destra rispetto al basso.
func card_lean() -> float:
	var style: ElectricUiStyle = ElectricUi.style()
	return minf(ELECTRIC_CARD.y * style.skew_share, style.skew_max)


## Dove sta il foglietto dei caratteri di una scheda: sopra di lei, allineato a
## destra col suo bordo alto (che l'inclinazione porta più a destra).
func marks_rect(card: Rect2, lines: int = 2) -> Rect2:
	var width: float = card.size.x * LINK_NOTE_WIDTH
	var height: float = LINK_NOTE_HEIGHT * lines * 0.5
	return Rect2(card.end.x + card_lean() * 0.5 - width, card.position.y - LINK_NOTE_GAP - height, width, height)


# Colpi legati, sopra la scheda: un foglietto coi caratteri (pieno
# = vale, vuoto = no) e sotto a quanti nemici arriva, in rosso se la catena si
# spezza.
func _draw_marks(index: int, card: Rect2, tint: Color, alpha: float) -> void:
	var marks: Dictionary = shown_marks(index)
	if alpha <= 0.01 or marks.is_empty() or (marks.characters.is_empty() and marks.text == ""):
		return
	var small: Font = ElectricUi.small_font()
	var note: Rect2 = marks_rect(card, 2 if marks.text != "" else 1)
	var width: float = note.size.x
	ElectricUi.note(_canvas, note, tint.darkened(0.3), alpha)
	var names: String = "".join(marks.characters.map(func(mark: Array) -> String: return (mark[0] as String).to_upper()))
	var gaps: float = 24.0 * marks.characters.size()
	var size: int = ElectricUi.fit(small, names, 16, width - 24.0 - gaps, 1.0, 9)
	var x: float = note.get_center().x - (ElectricUi.text_width(small, names, size, 1.0) + gaps - 10.0) * 0.5
	for mark: Array in marks.characters:
		var ink: Color = Color(ElectricUi.style().black if mark[1] else NOTE_GREY, alpha * (1.0 if mark[1] else 0.7))
		var dot: Vector2 = Vector2(x + 5.0, note.position.y + 21.0 - size * 0.34)
		if mark[1]:
			_canvas.draw_circle(dot, 4.5, ink)
		else:
			_canvas.draw_arc(dot, 4.0, 0.0, TAU, 16, ink, 1.5, true)
		x += 14.0 + ElectricUi.write(_canvas, Vector2(x + 14.0, note.position.y + 21.0), (mark[0] as String).to_upper(), size, ink, 0.0, 1.0) + 10.0
	if marks.text != "":
		var color: Color = BREAKS if marks.broken else tint.darkened(0.5)
		ElectricUi.write(_canvas, Vector2(note.get_center().x, note.end.y - 8.0), (marks.text as String).to_upper(), 19, Color(color, alpha), 0.5, 1.0)


# Il foglietto in fondo alla scheda: una casella per numero (valore grande,
# etichetta piccola sotto): costo in Focus, danno, nemici presi, deboli.
func _draw_numbers(index: int, card: Rect2, tint: Color, alpha: float) -> void:
	if alpha <= 0.01:
		return
	var numbers: Dictionary = shown_numbers(index)
	var cells: Array[Array] = []
	var deep: Color = tint.darkened(0.5)
	if float(numbers["focus"]) >= 0.0:
		cells.append([str(roundi(numbers["focus"])), "FOCUS", deep])
	if float(numbers["damage"]) > 0.0:
		cells.append([ChoiceFacts.number(numbers["damage"]), "AL SECONDO" if numbers["per_second"] else "DANNO", deep])
	if int(numbers["hits"]) >= 0:
		cells.append([str(numbers["hits"]), "COLPITO" if int(numbers["hits"]) == 1 else "COLPITI", deep])
	if int(numbers["weak"]) >= 0:
		cells.append([str(numbers["weak"]), "DEBOLE" if int(numbers["weak"]) == 1 else "DEBOLI", NOTE_WEAK if int(numbers["weak"]) > 0 else NOTE_GREY])
	if cells.is_empty():
		return
	# La scheda è inclinata: in basso il suo bordo sta più a sinistra, e il
	# foglietto lo segue per restarle dentro.
	var style: ElectricUiStyle = ElectricUi.style()
	var lean: float = minf(card.size.y * style.skew_share, style.skew_max)
	var middle: float = (card.size.y - 18.0 - NOTE_HEIGHT * 0.5) / card.size.y
	var note: Rect2 = Rect2(card.position.x + 18.0 - lean * (2.0 * middle - 1.0), card.end.y - NOTE_HEIGHT - 18.0, card.size.x - 36.0, NOTE_HEIGHT)
	ElectricUi.note(_canvas, note, tint.darkened(0.3), alpha)
	var step: float = (note.size.x - 24.0) / cells.size()
	for c: int in cells.size():
		var x: float = note.position.x + 12.0 + step * (c + 0.5)
		ElectricUi.write(_canvas, Vector2(x, note.position.y + 32.0), cells[c][0], 30, Color(cells[c][2] as Color, alpha), 0.5, 0.5)
		ElectricUi.write(_canvas, Vector2(x, note.position.y + 52.0), cells[c][1], ElectricUi.fit(ElectricUi.small_font(), cells[c][1], 13, step - 4.0, 2.0, 9), Color(NOTE_GREY, alpha), 0.5, 2.0)


# Lo sprite del mostro, alto quanto il ritratto, con i piedi in "feet",
# girato verso il centro dello schermo, con un alone del colore
# dell'elemento. Senza sprite: un cerchio del suo colore.
func _draw_portrait(owner: MonsterData, stage: int, feet: Vector2, side: float, color: Color, alpha: float, zoom: float = 1.0, flash: float = 0.0) -> void:
	var tall: float = config.portrait_height * zoom
	var texture: Texture2D = owner.sprite_at(stage)
	if texture == null:
		_canvas.draw_circle(feet - Vector2(0.0, tall * 0.4), tall * 0.35, Color(owner.primary_type.color, alpha))
		return
	var faces_right: bool = owner.sprite_faces_right
	if not owner.stages.is_empty():
		faces_right = owner.stages[clampi(stage, 0, owner.stages.size() - 1)].sprite_faces_right
	var wide: float = tall * texture.get_width() / texture.get_height()
	# Guarda verso il centro: chi sta a sinistra guarda a destra.
	var look_right: bool = side < 0.0
	var flip: float = 1.0 if look_right == faces_right else -1.0
	_canvas.draw_set_transform(feet, 0.0, Vector2(flip, 1.0))
	var rect: Rect2 = Rect2(-wide * 0.5, -tall, wide, tall)
	# Alone: la sagoma più grande, del colore dell'elemento, trasparente.
	for k: int in 3:
		var grow: float = 1.0 + 0.025 * (k + 1)
		var halo_rect: Rect2 = Rect2(-wide * 0.5 * grow, -tall * grow, wide * grow, tall * grow)
		_canvas.draw_texture_rect(texture, halo_rect, false, Color(color.lerp(Color.WHITE, 0.5), 0.22 * alpha))
	_canvas.draw_texture_rect(texture, rect, false, Color(1.0, 1.0, 1.0, alpha))
	# Il lampo d'entrata: la sagoma bianca sopra lo sprite, che svanisce.
	if flash > 0.0:
		_canvas.draw_texture_rect(texture, rect, false, Color(FLASH_GAIN, FLASH_GAIN, FLASH_GAIN, alpha * flash))
	_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _ease_out(x: float) -> float:
	return 1.0 - pow(1.0 - x, 3.0)


func _ease_in(x: float) -> float:
	return x * x * x
