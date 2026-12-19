class_name FocusCutIn
extends CanvasLayer
## I cut-in alla chiusura del Focus: ritmo alla Persona, veste alla Octopath.
## Per ogni tecnica in coda, una dopo l'altra, si apre una fascia scura con
## fili dorati, il mostro in grande tra raggi di luce e il nome della tecnica.
## Il gioco intanto è fermo (lo decide il sistema Tempo, che dice quando
## cominciano e quando finiscono). Gira a tempo reale. Solo disegno.
## Tempi e misure in data/config/focus_cut_in.tres.
## Gli stili (2026-12-04, Davide li vuole vedere prima di scegliere): uno alla
## volta (SEQUENCE), tutti insieme in fasce oblique (GROUP), ritratti a lato
## durante la raffica senza fermare il gioco (SIDE), o gruppo corto + ritratti
## a lato (BOTH). Si sceglie col campo style della configurazione.
## Dal 2026-12-19 lo stile scelto è ELECTRIC (veste Elettrico, passo E6): il
## titolo COSTELLAZIONE e una scheda inclinata del colore dell'elemento per
## tecnica, che entrano di lato una dopo l'altra, unite da linee che brillano.

## Quanti raggi di luce dietro il mostro e quante scintille sulla fascia.
const RAYS: int = 14
const SPARKS: int = 26
## Quanti raggi ha la raggiera dietro il cut-in, e quanto schiarisce il lampo
## d'entrata del mostro (modulazione sopra 1 = verso il bianco).
const BURST_RAYS: int = 28
const FLASH_GAIN: float = 6.0
## Quanto sfuma la fascia sopra e sotto, in pixel.
const FADE_HEIGHT: float = 40.0
## Il colore della fascia.
const BAND_COLOR: Color = Color(0.06, 0.08, 0.15)
## Il gruppo: ritardo tra l'entrata di una fascia e la successiva, durata
## dell'entrata e dell'uscita (secondi), quanto pendono le fasce (pixel di
## spostamento tra cima e fondo dello schermo).
const GROUP_STAGGER: float = 0.07
const GROUP_SLIDE: float = 0.15
const GROUP_LEAVE: float = 0.15
const GROUP_SLANT: float = 260.0
## Il ritratto a lato: entrata e uscita (secondi), quante righe al massimo.
const SIDE_SLIDE: float = 0.12
const SIDE_ROWS: int = 3
## Veste Elettrico: ritardo fra una scheda e la successiva, entrata e uscita
## (secondi), da quanto lontano entrano (pixel), misure delle schede.
const ELECTRIC_STAGGER: float = 0.12
const ELECTRIC_SLIDE: float = 0.22
const ELECTRIC_LEAVE: float = 0.18
const ELECTRIC_FROM: float = 900.0
const ELECTRIC_CARD: Vector2 = Vector2(400.0, 460.0)

## L'annuncio della raffica è comparso (per il suono).
signal announce_shown
## È comparso il cut-in numero index (per il suono).
signal cut_in_shown(index: int)

@export var config: FocusCutInConfig

@onready var _canvas: Control = %Canvas

var _techniques: Array[TechniqueData] = []
var _owners: Array[MonsterData] = []
var _owner_slots: PackedInt32Array = PackedInt32Array()
# Lo stadio di ogni mostro (uno per slot della squadra): sprite e nome sono i suoi.
var _stages: PackedInt32Array = PackedInt32Array()
var _queue: PackedInt32Array = PackedInt32Array()
# La coda fotografata alla chiusura del Focus: è quella che viene annunciata.
var _shown: PackedInt32Array = PackedInt32Array()
var _time: float = 0.0
var _active: bool = false
var _last_shown: int = -2  # l'ultimo pezzo annunciato col segnale (-1 = annuncio)
# I ritratti a lato in corso: tecnica, mostro, stadio, riga, età (secondi).
var _cards: Array[Dictionary] = []


func _ready() -> void:
	_canvas.draw.connect(_draw_cut_ins)
	_canvas.visible = false


func _process(delta: float) -> void:
	var k: int = 0
	while k < _cards.size():
		_cards[k].age += delta
		if _cards[k].age >= config.side_seconds:
			_cards.remove_at(k)
		else:
			k += 1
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
	_canvas.visible = _active or not _cards.is_empty()
	if _canvas.visible:
		_canvas.queue_redraw()


# Quale pezzo si vede adesso: -1 l'annuncio, poi i cut-in (nel gruppo: l'ultima
# fascia entrata).
func _current_piece() -> int:
	if _is_group():
		if _time < GROUP_STAGGER * 0.5:
			return -1
		return mini(int(_time / GROUP_STAGGER), _shown.size() - 1)
	if _time < config.announce_seconds and config.announce_seconds > 0.0:
		return -1
	return mini(int((_time - config.announce_seconds) / config.seconds_each), _shown.size() - 1)


func _is_group() -> bool:
	return config.style == FocusCutInConfig.Style.GROUP or config.style == FocusCutInConfig.Style.BOTH \
			or config.style == FocusCutInConfig.Style.ELECTRIC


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


## Da collegare al segnale cut_in_changed del sistema Tempo.
func on_cut_in_changed(active: bool) -> void:
	_active = active
	_time = 0.0
	_last_shown = -2
	if active:
		_shown = _queue.duplicate()
	_canvas.visible = active or not _cards.is_empty()
	_canvas.queue_redraw()


## Da collegare al segnale technique_launched della squadra: negli stili con i
## ritratti a lato, a ogni colpo entra il ritratto di chi lancia, nella prima
## riga libera, mentre la scena continua.
func on_technique_launched(slot: int, technique: TechniqueData, _origin: Vector2, _a: Vector2, _b: Vector2) -> void:
	if not config.shows_side() or slot >= _owners.size():
		return
	var used: Array[int] = []
	for card: Dictionary in _cards:
		used.append(card.row)
	var row: int = 0
	while row < SIDE_ROWS - 1 and used.has(row):
		row += 1
	# Se le righe sono tutte prese, il ritratto più vecchio lascia il posto.
	if used.has(row):
		for k: int in _cards.size():
			if _cards[k].row == row:
				_cards.remove_at(k)
				break
	_cards.append({"technique": technique, "owner": _owners[slot], "stage": _stage_of(slot), "row": row, "age": 0.0})
	cut_in_shown.emit(row)
	_canvas.visible = true


func _stage_of(slot: int) -> int:
	if slot < _owner_slots.size() and _owner_slots[slot] < _stages.size():
		return _stages[_owner_slots[slot]]
	return 0


func _draw_cut_ins() -> void:
	var view: Vector2 = _canvas.size
	if _active and not _shown.is_empty():
		if config.style == FocusCutInConfig.Style.ELECTRIC:
			_draw_electric(view, _time)
		elif _is_group():
			_draw_group(view, _time)
		else:
			_draw_sequence(view)
	for card: Dictionary in _cards:
		_draw_side(view, card)


func _draw_sequence(view: Vector2) -> void:
	_canvas.draw_rect(Rect2(Vector2.ZERO, view), Color(0.0, 0.0, 0.0, config.dim_alpha))
	# Prima l'annuncio della raffica, poi un cut-in per tecnica.
	if _time < config.announce_seconds:
		_draw_announce(view, _time)
		return
	var after: float = _time - config.announce_seconds
	var index: int = mini(int(after / config.seconds_each), _shown.size() - 1)
	var local: float = after - index * config.seconds_each
	var slot: int = _shown[index]
	if slot >= _techniques.size():
		return
	_draw_one(view, _techniques[slot], _owners[slot], _stage_of(slot), local, index)


# Tutti i mostri insieme (2026-12-04): una fascia obliqua per tecnica in coda,
# che entrano una dopo l'altra in un lampo, alternando dall'alto e dal basso;
# in ognuna il mostro tra raggi del suo elemento e il nome della tecnica.
# Sopra, la scritta dell'assalto. Alla fine tutto scivola via in fretta.
func _draw_group(view: Vector2, t: float) -> void:
	var total: float = config.pause_seconds(_shown.size())
	var leave: float = _ease_in(clampf((t - (total - GROUP_LEAVE)) / GROUP_LEAVE, 0.0, 1.0))
	var dim: float = clampf(t / 0.08, 0.0, 1.0) * (1.0 - leave)
	_canvas.draw_rect(Rect2(Vector2.ZERO, view), Color(0.0, 0.0, 0.0, config.dim_alpha * dim))
	# Lampo all'inizio.
	if t < 0.08:
		_canvas.draw_rect(Rect2(Vector2.ZERO, view), Color(1.0, 1.0, 1.0, 0.45 * (1.0 - t / 0.08)))
	var n: int = _shown.size()
	# Le fasce si dividono lo schermo in parti uguali (misurate a metà altezza);
	# la prima e l'ultima si allungano oltre il bordo per coprire la pendenza.
	var width: float = view.x / n
	var font: Font = ThemeDB.fallback_font
	for k: int in n:
		var slot: int = _shown[k]
		if slot >= _techniques.size():
			continue
		var technique: TechniqueData = _techniques[slot]
		var owner: MonsterData = _owners[slot]
		var color: Color = technique.type.color
		var light: Color = color.lerp(Color.WHITE, 0.55)
		var enter: float = _ease_out(clampf((t - k * GROUP_STAGGER) / GROUP_SLIDE, 0.0, 1.0))
		if enter <= 0.0:
			continue
		# Dall'alto le pari, dal basso le dispari; all'uscita proseguono.
		var from_top: float = -1.0 if k % 2 == 0 else 1.0
		var shift: float = (1.0 - enter) * from_top * view.y - leave * from_top * view.y
		var x0: float = width * k - (GROUP_SLANT if k == 0 else 0.0)
		var x1: float = width * (k + 1) + (GROUP_SLANT if k == n - 1 else 0.0)
		var top: float = shift
		var bottom: float = view.y + shift
		# La fascia: parallelogramma che pende, col bordo in cima spostato a destra.
		var quad: PackedVector2Array = PackedVector2Array([Vector2(x0 + GROUP_SLANT * 0.5, top), Vector2(x1 + GROUP_SLANT * 0.5, top),
				Vector2(x1 - GROUP_SLANT * 0.5, bottom), Vector2(x0 - GROUP_SLANT * 0.5, bottom)])
		var deep: Color = Color(BAND_COLOR.lerp(color, 0.25), 0.96)
		var bright: Color = Color(color.darkened(0.15), 0.96)
		_canvas.draw_polygon(quad, PackedColorArray([deep, deep, bright, bright]))
		var middle: Vector2 = Vector2(width * (k + 0.5), view.y * 0.5 + shift)
		# Raggi dell'elemento che girano dietro il mostro.
		var heart: Vector2 = middle + Vector2(0.0, -view.y * 0.06)
		var reach: float = minf(width, view.y) * 0.7
		for r: int in RAYS:
			var angle: float = TAU * r / RAYS + _time * 0.5 * from_top
			var spread: float = 0.07 if r % 2 == 0 else 0.04
			_canvas.draw_polygon(PackedVector2Array([heart, heart + Vector2.from_angle(angle - spread) * reach, heart + Vector2.from_angle(angle + spread) * reach]),
					PackedColorArray([Color(light, 0.35 * enter), Color(light, 0.0), Color(light, 0.0)]))
		OrnateUi.halo(_canvas, heart, reach * 0.4, Color(light, 0.8 * enter))
		# Fili dorati sui bordi della fascia.
		_canvas.draw_line(quad[0], quad[3], Color(OrnateUi.GOLD, 0.9), 3.0, true)
		_canvas.draw_line(quad[1], quad[2], Color(OrnateUi.GOLD, 0.9), 3.0, true)
		# Il mostro, guardando verso il centro dello schermo, entra con un lampo.
		var side: float = -1.0 if middle.x < view.x * 0.5 else 1.0
		var tall: float = minf(config.portrait_height, width * 0.95)
		var local: float = t - k * GROUP_STAGGER
		var flash: float = clampf(1.0 - local / maxf(config.flash_seconds, 0.001), 0.0, 1.0)
		var zoom: float = tall / config.portrait_height * (1.0 + config.portrait_zoom * clampf(local / total, 0.0, 1.0))
		_draw_portrait(owner, _stage_of(slot), middle + Vector2(0.0, tall * 0.55), side, color, enter, zoom, flash)
		# Il nome della tecnica sotto, e chi la lancia.
		var box: float = width * 0.82
		var name_y: float = middle.y + tall * 0.55 + 56.0
		var size: int = OrnateUi.fit_size(font, technique.display_name, int(config.title_size * 0.8), box)
		OrnateUi.text(_canvas, font, Vector2(middle.x - box * 0.5, name_y), technique.display_name, HORIZONTAL_ALIGNMENT_CENTER, box, size, Color(OrnateUi.TEXT, enter))
		OrnateUi.rule(_canvas, Vector2(middle.x, name_y + 16.0), box * 0.3, Color(OrnateUi.GOLD, enter))
		var subtitle: String = "%s  ·  %s" % [owner.name_at(_stage_of(slot)), technique.type.display_name]
		OrnateUi.text(_canvas, font, Vector2(middle.x - box * 0.5, name_y + 50.0), subtitle, HORIZONTAL_ALIGNMENT_CENTER, box, int(config.title_size * 0.32), Color(OrnateUi.GOLD, enter))
	# La scritta dell'assalto, in alto, entra ingrandita.
	var word_enter: float = _ease_out(clampf(t / 0.18, 0.0, 1.0))
	var word_alpha: float = word_enter * (1.0 - leave)
	var text: String = "%s ×%d" % [config.announce_text, n]
	var word_size: int = int(config.announce_size * 0.7)
	var grow: float = 1.0 + 0.6 * (1.0 - word_enter)
	var word_width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, word_size).x
	var at: Vector2 = Vector2(view.x * 0.5, view.y * 0.12 - leave * 120.0)
	_canvas.draw_set_transform_matrix(Transform2D(Vector2(grow, 0.0), Vector2(-0.18 * grow, grow), at))
	_canvas.draw_string_outline(font, Vector2(-word_width * 0.5, word_size * 0.3), text, HORIZONTAL_ALIGNMENT_LEFT, -1, word_size, 12, Color(0.0, 0.0, 0.0, word_alpha))
	_canvas.draw_string(font, Vector2(-word_width * 0.5, word_size * 0.3), text, HORIZONTAL_ALIGNMENT_LEFT, -1, word_size, Color(OrnateUi.GOLD.lerp(Color.WHITE, 0.3), word_alpha))
	_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# Veste Elettrico (2026-12-19): la scena si scurisce, in alto entra il titolo
# COSTELLAZIONE, poi una scheda inclinata per tecnica, del colore del suo
# elemento, che entra da destra con le righe veloci; dentro il mostro (con il
# lampo d'entrata), il nome della tecnica e chi la lancia, in alto il numero.
# Le schede sono unite da linee che brillano. Alla fine tutto esce a sinistra.
func _draw_electric(view: Vector2, t: float) -> void:
	var total: float = config.pause_seconds(_shown.size())
	var leave: float = _ease_in(clampf((t - (total - ELECTRIC_LEAVE)) / ELECTRIC_LEAVE, 0.0, 1.0))
	var dim: float = clampf(t / 0.1, 0.0, 1.0) * (1.0 - leave)
	_canvas.draw_rect(Rect2(Vector2.ZERO, view), Color(0.02, 0.02, 0.04, config.dim_alpha * dim))
	if t < 0.08:
		_canvas.draw_rect(Rect2(Vector2.ZERO, view), Color(1.0, 1.0, 1.0, 0.35 * (1.0 - t / 0.08)))
	var n: int = _shown.size()
	var white: Color = ElectricUi.style().white
	var room: float = view.x / n
	var card_size: Vector2 = Vector2(minf(ELECTRIC_CARD.x, room - 120.0), ELECTRIC_CARD.y)
	var centers: Array[Vector2] = []
	var enters: Array[float] = []
	for k: int in n:
		var u: float = (k + 0.5) / n
		var enter: float = _ease_out(clampf((t - 0.08 - k * ELECTRIC_STAGGER) / ELECTRIC_SLIDE, 0.0, 1.0))
		var spot: Vector2 = Vector2(view.x * (0.12 + 0.76 * u), view.y * (0.55 - 0.04 * sin(u * PI * 1.3 + 0.3)))
		centers.append(spot + Vector2((1.0 - enter) * ELECTRIC_FROM - leave * view.x * 0.6, 0.0))
		enters.append(enter)
	# Il titolo in alto, che entra ingrandito.
	var word: float = _ease_out(clampf(t / 0.2, 0.0, 1.0))
	var accent: Color = ElectricUi.vivid(_techniques[_shown[0]].type.color) if _shown[0] < _techniques.size() else white
	var bump: float = 1.0 + 0.3 * (1.0 - word)
	_canvas.draw_set_transform(Vector2(view.x * 0.5, view.y * 0.17 - leave * 120.0), 0.0, Vector2(bump, bump))
	ElectricUi.say(_canvas, Vector2.ZERO, "COSTELLAZIONE", 104, white, accent, 0.5, 6.0, word * (1.0 - leave))
	_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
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
		var rect: Rect2 = Rect2(centers[k] - card_size * Vector2(0.5, 0.55), card_size)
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
		var tall: float = rect.size.y * 0.58
		var side: float = -1.0 if k % 2 == 0 else 1.0
		_draw_portrait(owner, _stage_of(slot), rect.position + Vector2(rect.size.x * 0.5, rect.size.y * 0.68), side, tint, alpha, tall / config.portrait_height, flash)
		var label: String = technique.display_name.to_upper()
		var size: int = ElectricUi.fit(ElectricUi.title_font(), label, 62, rect.size.x + 10.0, 1.0, 24)
		ElectricUi.say(_canvas, Vector2(rect.position.x + rect.size.x * 0.5 - 30.0, rect.end.y - 46.0), label, size, white, tint, 0.5, 1.0, alpha)
		var who: String = "%s  ·  %s" % [owner.name_at(_stage_of(slot)).to_upper(), technique.type.display_name.to_upper()]
		ElectricUi.write(_canvas, Vector2(rect.position.x + rect.size.x * 0.5 - 40.0, rect.end.y - 14.0), who, 19, Color(ElectricUi.ink_on(tint), alpha), 0.5, 3.0)
		ElectricUi.say(_canvas, rect.position + Vector2(44.0, 78.0), "%02d" % (k + 1), 72, ElectricUi.ink_on(tint), tint, 0.0, 1.0, alpha)


# Un ritratto a lato (2026-12-04): durante la raffica, a sinistra, una fascia
# obliqua del colore dell'elemento con il mostro che ne esce e il nome della
# tecnica. Entra da sinistra, resta, esce. La scena intanto si vede.
func _draw_side(view: Vector2, card: Dictionary) -> void:
	var t: float = card.age
	var enter: float = _ease_out(clampf(t / SIDE_SLIDE, 0.0, 1.0))
	var leave: float = _ease_in(clampf((t - (config.side_seconds - SIDE_SLIDE)) / SIDE_SLIDE, 0.0, 1.0))
	var shown: float = enter * (1.0 - leave)
	var technique: TechniqueData = card.technique
	var owner: MonsterData = card.owner
	var color: Color = technique.type.color
	# Le righe stanno tra le bande del cinema (circa 120 sopra e 100 sotto).
	var top: float = 130.0
	var row_height: float = (view.y - 240.0) / SIDE_ROWS
	var feet_y: float = top + row_height * (card.row + 1) - 14.0
	var band_height: float = row_height * 0.5
	var width: float = view.x * 0.3
	var slide: float = -(1.0 - enter) * width - leave * width
	# La fascia obliqua, piena a sinistra, che sfuma verso destra.
	var y0: float = feet_y - band_height
	var slant: float = band_height * 0.4
	var strip: PackedVector2Array = PackedVector2Array([Vector2(slide, y0), Vector2(slide + width + slant, y0), Vector2(slide + width, feet_y), Vector2(slide, feet_y)])
	var strong: Color = Color(BAND_COLOR.lerp(color, 0.45), 0.92 * shown)
	var faint: Color = Color(BAND_COLOR.lerp(color, 0.45), 0.0)
	_canvas.draw_polygon(strip, PackedColorArray([strong, faint, faint, strong]))
	_canvas.draw_line(strip[0], strip[1], Color(OrnateUi.GOLD, 0.8 * shown), 2.0, true)
	_canvas.draw_line(strip[3], strip[2], Color(OrnateUi.GOLD, 0.8 * shown), 2.0, true)
	# Il mostro esce dalla fascia, guardando verso destra (il centro).
	var tall: float = minf(config.side_portrait_height, row_height * 1.25)
	var flash: float = clampf(1.0 - t / maxf(config.flash_seconds, 0.001), 0.0, 1.0)
	var feet: Vector2 = Vector2(slide + tall * 0.45, feet_y)
	_draw_portrait(owner, card.stage, feet, -1.0, color, shown, tall / config.portrait_height, flash)
	# Il nome della tecnica e chi la lancia, a destra del mostro.
	var font: Font = ThemeDB.fallback_font
	var box: float = width - tall * 0.85
	var x: float = slide + tall * 0.85
	var size: int = OrnateUi.fit_size(font, technique.display_name, int(config.title_size * 0.6), box)
	OrnateUi.text(_canvas, font, Vector2(x, feet_y - band_height * 0.45), technique.display_name, HORIZONTAL_ALIGNMENT_LEFT, box, size, Color(OrnateUi.TEXT, shown))
	OrnateUi.text(_canvas, font, Vector2(x, feet_y - band_height * 0.12), owner.name_at(card.stage), HORIZONTAL_ALIGNMENT_LEFT, box, int(config.title_size * 0.3), Color(OrnateUi.GOLD, shown))


# Un cut-in, a "t" secondi dal suo inizio. Ritmo alla Persona, veste alla
# Octopath (chiesto da Davide il 2026-12-03): la fascia scura si apre come un
# sipario, dietro il mostro si accendono raggi di luce, scintille passano sulla
# fascia, il nome compare tra due fili dorati.
func _draw_one(view: Vector2, technique: TechniqueData, owner: MonsterData, stage: int, t: float, index: int) -> void:
	var slide: float = config.slide_seconds
	var enter: float = _ease_out(clampf(t / slide, 0.0, 1.0))
	var leave: float = clampf((t - (config.seconds_each - slide)) / slide, 0.0, 1.0)
	var shown: float = enter * (1.0 - leave)
	# A cut-in pari il mostro sta a sinistra, a cut-in dispari a destra.
	var side: float = -1.0 if index % 2 == 0 else 1.0
	var color: Color = technique.type.color
	var light: Color = color.lerp(Color.WHITE, 0.55)
	var middle: float = view.y * 0.5
	var half: float = config.band_height * 0.5 * enter
	# Dietro tutto, una raggiera del colore dell'elemento che parte dal mostro e
	# copre lo schermo (cut-in teatrale, 2026-12-04).
	var burst_center: Vector2 = Vector2(view.x * (0.5 + 0.26 * side), middle)
	for k: int in BURST_RAYS:
		var turn: float = TAU * k / BURST_RAYS + _time * 0.15 * side
		var reach: float = view.length()
		var spread: float = 0.06 if k % 2 == 0 else 0.035
		_canvas.draw_polygon(PackedVector2Array([burst_center, burst_center + Vector2.from_angle(turn - spread) * reach, burst_center + Vector2.from_angle(turn + spread) * reach]),
				PackedColorArray([Color(color, config.burst_alpha * shown), Color(color, 0.0), Color(color, 0.0)]))
	_canvas.draw_set_transform(view * 0.5, deg_to_rad(config.band_angle_degrees), Vector2.ONE)
	var left: float = -view.x
	var right: float = view.x
	# La fascia: blu notte, un po' più chiara al centro, sfuma sopra e sotto.
	var edge: Color = Color(BAND_COLOR, 0.95 * (1.0 - leave))
	var core: Color = Color(BAND_COLOR.lightened(0.12), 0.95 * (1.0 - leave))
	_band(left, right, -half, 0.0, edge, core)
	_band(left, right, 0.0, half, core, edge)
	_band(left, right, -half - FADE_HEIGHT, -half, Color(BAND_COLOR, 0.0), edge)
	_band(left, right, half, half + FADE_HEIGHT, edge, Color(BAND_COLOR, 0.0))
	# Un velo del colore dell'elemento dal lato del mostro verso il centro.
	var veil: PackedVector2Array = PackedVector2Array([Vector2(side * view.x, -half), Vector2(0.0, -half), Vector2(0.0, half), Vector2(side * view.x, half)])
	_canvas.draw_polygon(veil, PackedColorArray([Color(color, 0.6 * shown), Color(color, 0.0), Color(color, 0.0), Color(color, 0.6 * shown)]))
	# Fili dorati sopra e sotto.
	OrnateUi.rule(_canvas, Vector2(0.0, -half), view.x * 0.48, Color(OrnateUi.GOLD, shown))
	OrnateUi.rule(_canvas, Vector2(0.0, half), view.x * 0.48, Color(OrnateUi.GOLD, shown))
	_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Raggi di luce che girano piano dietro il mostro.
	var portrait_enter: float = _ease_out(clampf((t - slide * 0.3) / slide, 0.0, 1.0))
	var portrait_x: float = view.x * (0.5 + 0.26 * side) + (1.0 - portrait_enter) * side * 140.0
	var heart: Vector2 = Vector2(portrait_x, middle - config.portrait_height * 0.1)
	for k: int in RAYS:
		var angle: float = TAU * k / RAYS + _time * 0.35 * -side
		var long: float = config.portrait_height * (0.9 if k % 2 == 0 else 0.6)
		var spread: float = 0.05 if k % 2 == 0 else 0.03
		var tip_a: Vector2 = heart + Vector2.from_angle(angle - spread) * long
		var tip_b: Vector2 = heart + Vector2.from_angle(angle + spread) * long
		_canvas.draw_polygon(PackedVector2Array([heart, tip_a, tip_b]), PackedColorArray([Color(light, 0.32 * shown), Color(light, 0.0), Color(light, 0.0)]))
	OrnateUi.halo(_canvas, heart, config.portrait_height * 0.45, Color(light, 0.9 * shown))
	# Il mostro entra con un lampo e poi si avvicina piano.
	var zoom: float = 1.0 + config.portrait_zoom * clampf(t / config.seconds_each, 0.0, 1.0)
	var flash: float = clampf(1.0 - t / maxf(config.flash_seconds, 0.001), 0.0, 1.0)
	_draw_portrait(owner, stage, Vector2(portrait_x, middle + config.band_height * 0.42), side, color, portrait_enter * (1.0 - leave), zoom, flash)
	# Scintille che passano sulla fascia.
	for k: int in SPARKS:
		var phase: float = float(k) * 12.9898
		var run: float = fposmod(_time * (90.0 + fmod(phase, 70.0)) + fmod(phase * 37.0, view.x), view.x)
		var x: float = run if side > 0.0 else view.x - run
		var y: float = middle + (fmod(phase * 7.3, 2.0) - 1.0) * half * 0.9
		var twinkle: float = 0.5 + 0.5 * sin(_time * 8.0 + phase)
		var spark: Color = Color(OrnateUi.GOLD.lerp(Color.WHITE, 0.4), twinkle * shown)
		_canvas.draw_circle(Vector2(x, y), 6.0, Color(spark, spark.a * 0.2))
		_canvas.draw_circle(Vector2(x, y), 1.8, spark)
	# Le scritte, dal lato opposto: compaiono salendo un poco.
	var font: Font = ThemeDB.fallback_font
	var text_alpha: float = clampf((t - slide * 0.5) / slide, 0.0, 1.0) * (1.0 - leave)
	var rise: float = (1.0 - text_alpha) * 14.0
	var box: float = view.x * 0.5
	var text_center: float = view.x * (0.5 - 0.2 * side)
	var x_left: float = text_center - box * 0.5
	var title_size: int = OrnateUi.fit_size(font, technique.display_name, config.title_size, box)
	# Il nome si scrive lettera per lettera.
	var typed: float = clampf((t - slide * 0.5) / maxf(config.type_seconds, 0.001), 0.0, 1.0)
	var shown_name: String = technique.display_name.substr(0, ceili(technique.display_name.length() * typed))
	var full_width: float = font.get_string_size(technique.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x
	var name_left: float = text_center - full_width * 0.5
	OrnateUi.text(_canvas, font, Vector2(name_left, middle - 8.0 + rise), shown_name, HORIZONTAL_ALIGNMENT_LEFT, full_width + 10.0, title_size, Color(OrnateUi.TEXT, text_alpha))
	OrnateUi.rule(_canvas, Vector2(text_center, middle + 18.0 + rise), box * 0.36, Color(OrnateUi.GOLD, text_alpha))
	var subtitle: String = "%s  ·  %s" % [owner.name_at(stage), technique.type.display_name]
	OrnateUi.text(_canvas, font, Vector2(x_left, middle + 58.0 + rise), subtitle, HORIZONTAL_ALIGNMENT_CENTER, box, int(config.title_size * 0.36), Color(OrnateUi.GOLD, text_alpha))


# Un rettangolo da left a right e da top a bottom (coordinate della fascia),
# con un colore in alto e uno in basso.
func _band(left: float, right: float, top: float, bottom: float, top_color: Color, bottom_color: Color = Color(0, 0, 0, -1)) -> void:
	var low: Color = top_color if bottom_color.a < 0.0 else bottom_color
	_canvas.draw_polygon(PackedVector2Array([Vector2(left, top), Vector2(right, top), Vector2(right, bottom), Vector2(left, bottom)]),
			PackedColorArray([top_color, top_color, low, low]))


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


# L'annuncio della raffica (2026-12-04), prima dei cut-in: una scritta grande
# al centro che entra ingrandita, con il numero di tecniche, tra fili dorati.
func _draw_announce(view: Vector2, t: float) -> void:
	var share: float = clampf(t / config.announce_seconds, 0.0, 1.0)
	var enter: float = _ease_out(clampf(t / 0.15, 0.0, 1.0))
	var fade: float = 1.0 if share < 0.8 else 1.0 - (share - 0.8) / 0.2
	var middle: Vector2 = view * 0.5
	# Fascia scura che si apre al centro.
	var half: float = 130.0 * enter
	_band(0.0, view.x, middle.y - half, middle.y + half, Color(BAND_COLOR, 0.92 * fade))
	OrnateUi.rule(_canvas, Vector2(middle.x, middle.y - half), view.x * 0.42, Color(OrnateUi.GOLD, fade))
	OrnateUi.rule(_canvas, Vector2(middle.x, middle.y + half), view.x * 0.42, Color(OrnateUi.GOLD, fade))
	# Lampo all'inizio.
	if t < 0.1:
		_canvas.draw_rect(Rect2(Vector2.ZERO, view), Color(1.0, 1.0, 1.0, 0.5 * (1.0 - t / 0.1)))
	var font: Font = ThemeDB.fallback_font
	var text: String = config.announce_text
	var size: int = config.announce_size
	var grow: float = 1.0 + 0.6 * (1.0 - enter) + 0.05 * share
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	_canvas.draw_set_transform_matrix(Transform2D(Vector2(grow, 0.0), Vector2(-0.18 * grow, grow), middle + Vector2(0.0, -12.0)))
	_canvas.draw_string_outline(font, Vector2(-width * 0.5, size * 0.3), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 12, Color(0.0, 0.0, 0.0, fade))
	_canvas.draw_string(font, Vector2(-width * 0.5, size * 0.3), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(OrnateUi.GOLD.lerp(Color.WHITE, 0.3), fade))
	_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var count: String = "×%d" % _shown.size()
	OrnateUi.text(_canvas, font, Vector2(middle.x - 200.0, middle.y + half - 14.0), count, HORIZONTAL_ALIGNMENT_CENTER, 400.0, int(size * 0.32), Color(OrnateUi.TEXT, fade))


func _ease_out(x: float) -> float:
	return 1.0 - pow(1.0 - x, 3.0)


func _ease_in(x: float) -> float:
	return x * x * x
