class_name FocusCutIn
extends CanvasLayer
## La presentazione alla chiusura del Focus (ritmo alla Persona, chiesta da
## Davide il 2026-12-03): a gioco fermo, prima della raffica, si vedono le
## tecniche in coda. Dal 2026-12-28 in veste smalto (passo S3): la scena si
## scurisce, entra il titolo e una scheda per tecnica (CutInCard), una dopo
## l'altra, ognuna più in alto di quella prima, legate da un nastro bianco; in
## alto a destra il totale della raffica: nemici presi, deboli, Focus. Il
## sistema Tempo dice quando comincia e quando finisce. Gira a tempo reale. Solo
## disegno. Durata e buio in data/config/focus_cut_in.tres.

## Ritardo fra una scheda e la successiva, entrata e uscita (secondi), da
## quanto lontano entrano (pixel).
const STAGGER: float = 0.12
const SLIDE: float = 0.22
const LEAVE: float = 0.18
const FROM: float = 900.0
## Dove sta l'origine della prima scheda, e di quanto si sposta ogni altra: con una,
## due, tre e quattro mosse; e quanto sono grandi le schede.
const FIRST: PackedVector2Array = [Vector2(700, 392), Vector2(360, 452), Vector2(66, 506), Vector2(44, 516)]
const STEP: PackedVector2Array = [Vector2(0, 0), Vector2(660, -110), Vector2(630, -118), Vector2(470, -84)]
const SCALE: PackedFloat32Array = [1.0, 1.0, 1.0, 0.8]
## Il nastro che lega le schede.
const RIBBON: float = 34.0
## Fin dove arrivano titolo e totale: sotto cominciano le schede.
const HEAD_END: float = 156.0
const TITLE: String = "Costellazione"
const TITLE_AT: Vector2 = Vector2(60.0, 116.0)
const TITLE_SIZE: int = 118
const TOTAL_AT: Vector2 = Vector2(1330.0, 116.0)
const GEM_AT: Vector2 = Vector2(1822.0, 78.0)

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


var _cards: Array[CutInCard] = []
var _head: Control = Control.new()
var _gem: EnamelSheet = EnamelSheet.new()
var _ink: Control = Control.new()


func _ready() -> void:
	_canvas.draw.connect(_draw_under)
	_canvas.visible = false
	for part: Control in [_head, _ink]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		part.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_canvas.add_child(_head)
	_head.add_child(_gem)
	_ink.draw.connect(_write_head)
	_head.add_child(_ink)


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
		_place()
		_canvas.queue_redraw()


# Quale pezzo si vede adesso: -1 il titolo, poi le schede (l'ultima entrata).
func _current_piece() -> int:
	if _time < STAGGER * 0.5:
		return -1
	return mini(int(_time / STAGGER), _shown.size() - 1)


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
## scritto conta anche la classe.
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


## Il totale della raffica, com'è scritto in alto a destra ma in una riga. Per le prove.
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
		_carve()
		_place()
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


# --- Disegno -----------------------------------------------------------------------------------

## Le schede ferme al loro posto.
func card_rects() -> Array[Rect2]:
	var n: int = clampi(_shown.size(), 1, FIRST.size())
	var rects: Array[Rect2] = []
	for k: int in _shown.size():
		rects.append(Rect2(FIRST[n - 1] + STEP[n - 1] * k - CutInCard.ORIGIN * SCALE[n - 1], CutInCard.AREA * SCALE[n - 1]))
	return rects


# Scolpisce le schede e il totale, una volta sola: poi si muovono e basta.
func _carve() -> void:
	for card: CutInCard in _cards:
		card.queue_free()
	_cards.clear()
	for k: int in _shown.size():
		if _shown[k] >= _techniques.size():
			continue
		var technique: TechniqueData = _techniques[_shown[k]]
		var owner: MonsterData = _owners[_shown[k]]
		var stage: int = _stage_of(_shown[k])
		var card: CutInCard = CutInCard.new()
		card.number = k + 1
		card.move_name = technique.display_name
		card.tones = Enamel.element(technique.type)
		card.picture = owner.sprite_at(stage)
		card.flips = not (owner.sprite_faces_right if owner.stages.is_empty() else owner.stages[clampi(stage, 0, owner.stages.size() - 1)].sprite_faces_right)
		card.numbers = shown_numbers(k)
		card.marks = shown_marks(k)
		card.set_meta(&"place", k)
		_canvas.add_child(card)
		_cards.append(card)
		card.carve()
	_gem.begin()
	if time_config != null:
		_gem.gem(GEM_AT, 58.0, Enamel.CONFIG.focus, 1.0, 9.0, true)
	_gem.commit()
	_ink.queue_redraw()


# Quanto è entrata la scheda k, e quanto se n'è andato tutto (0-1).
func _entered(k: int) -> float:
	return _ease_out(clampf((_time - 0.08 - k * STAGGER) / SLIDE, 0.0, 1.0))


func _left() -> float:
	return _ease_in(clampf((_time - (config.pause_seconds(_shown.size()) - LEAVE)) / LEAVE, 0.0, 1.0))


# Tutto entra da destra con slancio ed esce a sinistra.
func _place() -> void:
	var leave: float = _left()
	var rects: Array[Rect2] = card_rects()
	for card: CutInCard in _cards:
		var k: int = card.get_meta(&"place")
		var enter: float = _entered(k)
		card.position = rects[k].position + Vector2((1.0 - enter) * FROM - leave * _canvas.size.x * 0.6, 0.0)
		card.scale = Vector2.ONE * (rects[k].size.x / CutInCard.AREA.x)
		# Arrivando è un lampo bianco.
		var flash: float = 1.0 + 4.0 * clampf(1.0 - (_time - 0.08 - k * STAGGER - SLIDE * 0.5) / maxf(config.flash_seconds, 0.001), 0.0, 1.0)
		card.flash(flash)
		card.modulate.a = (1.0 if enter > 0.0 else 0.0) * (1.0 - leave)
	var word: float = _ease_out(clampf(_time / 0.2, 0.0, 1.0))
	_head.pivot_offset = Vector2(_canvas.size.x * 0.5, 60.0)
	_head.scale = Vector2.ONE * (1.0 + 0.2 * (1.0 - word))
	_head.position.y = -leave * 180.0
	_head.modulate.a = word


# Sotto le schede: il buio e il nastro bianco che le lega, che corre via a destra.
func _draw_under() -> void:
	if not _active or _shown.is_empty():
		return
	var view: Vector2 = _canvas.size
	var leave: float = _left()
	_canvas.draw_rect(Rect2(Vector2.ZERO, view), Color(0.02, 0.02, 0.04, config.dim_alpha * clampf(_time / 0.1, 0.0, 1.0) * (1.0 - leave)))
	if _time < 0.08:
		_canvas.draw_rect(Rect2(Vector2.ZERO, view), Color(1.0, 1.0, 1.0, 0.35 * (1.0 - _time / 0.08)))
	var rects: Array[Rect2] = card_rects()
	var share: float = _entered(_shown.size() - 1) * (1.0 - leave)
	if rects.size() < 2 or share <= 0.0:
		return
	var path: PackedVector2Array = PackedVector2Array()
	for rect: Rect2 in rects:
		path.append(rect.get_center() - Vector2(0.0, rect.size.y * 0.06))
	var step: Vector2 = path[-1] - path[-2]
	path.append(path[-1] + step * maxf((view.x + 40.0 - path[-1].x) / step.x, 0.0))
	var drawn: PackedVector2Array = ElectricUi.partial(path, share)
	if drawn.size() > 1:
		_canvas.draw_polyline(Enamel.shifted(drawn, Vector2(0.0, 12.0)), Enamel.CONFIG.shadow, RIBBON)
		_canvas.draw_polyline(drawn, Enamel.CONFIG.paper, RIBBON)


func _write_head() -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	Enamel.write(_ink, TITLE_AT, TITLE, TITLE_SIZE, colors.paper, 0.0, -0.03)
	var focus: float = 0.0
	var hits: int = 0
	var weak: int = 0
	var counted: bool = false
	for k: int in _shown.size():
		focus += maxf(_cost_of(_shown, k), 0.0)
		if _hits_of(k) >= 0:
			hits += _hits_of(k)
			counted = true
		weak += maxi(shown_numbers(k).get("weak", 0), 0)
	if time_config != null:
		Enamel.write(_ink, GEM_AT + Vector2(-2.0, 22.0), str(roundi(focus)), Enamel.fit(str(roundi(focus)), 74, 84.0), colors.dark_ink, 0.5, 0.0, false)
	var at: Vector2 = TOTAL_AT
	if counted:
		Enamel.write(_ink, at, str(hits), 120, colors.paper, 0.0, -0.02)
		at.x += Enamel.wide(str(hits), 120) + 16.0
		Enamel.write(_ink, at + Vector2(0.0, -48.0), "colpito" if hits == 1 else "colpiti", 42, colors.paper, 0.0, -0.02)
		if weak > 0:
			Enamel.write(_ink, at + Vector2(2.0, -4.0), "%d %s" % [weak, "debole" if weak == 1 else "deboli"], 42, colors.bright, 0.0, -0.02)


func _ease_out(x: float) -> float:
	return 1.0 - pow(1.0 - x, 3.0)


func _ease_in(x: float) -> float:
	return x * x * x
