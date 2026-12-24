class_name FocusConstellation
extends CanvasLayer
## La costellazione sul campo (veste Elettrico, passo E5, 2026-12-19): ogni
## tecnica messa in coda nel Focus lascia una stella numerata nel punto mirato
## e una linea colorata la lega alla stella prima, così la sequenza si vede sul
## terreno. Una tecnica tolta dalla coda o lanciata toglie la sua stella.
## Nella raffica (passo E7): mentre il mostro carica, una cometa corre dalla
## stella del colpo prima a quella del colpo che arriva e in basso a sinistra
## entra il nome del colpo; quando il colpo si abbatte, anelli e croce di luce
## sul punto. Gira a tempo reale. Solo disegno; disegna con ElectricUi.

## Quanto in alto sopra il terreno stanno le stelle (unità del mondo).
const STAR_HEIGHT: float = 0.4
## Grandezza delle stelle, del numero e spessore delle linee (pixel).
const STAR_RADIUS: float = 6.0
const NUMBER_SIZE: int = 30
const LINE_WIDTH: float = 3.0
## Quanto ci mette una linea a tirarsi verso la stella nuova, e il lampo
## (un anello che si allarga) quando la stella arriva (secondi).
const LINE_SECONDS: float = 0.5
const FLASH_SECONDS: float = 0.4
## Raffica: quanto ci mette la cometa ad arrivare, quanto dura la luce del
## colpo, quando se ne va il nome dopo il colpo e quanto ci mette (secondi).
const COMET_SECONDS: float = 0.45
const IMPACT_SECONDS: float = 0.6
const NAME_STAYS: float = 0.35
const NAME_LEAVES: float = 0.35
## Il nome del colpo in basso a sinistra: posizione e misure (pixel).
const NAME_LEFT: float = 70.0
const NAME_FROM_BOTTOM: float = 210.0
const NAME_PLATE: Vector2 = Vector2(640.0, 92.0)

## Le colline (vuoto = tutto piatto).
@export var terrain: TerrainData

@onready var _canvas: Control = %Canvas

var _techniques: Array[TechniqueData] = []
var _owner_slots: PackedInt32Array = PackedInt32Array()
var _names: PackedStringArray = PackedStringArray()
# La raffica: se è in corso, il numero del colpo, da quanto carica e da quanto
# si è abbattuto (-1 = non ancora), da dove parte la cometa (mondo; la stella
# del colpo prima o il mostro), la stella del colpo (copiata: la coda la toglie
# appena parte).
var _burst: bool = false
var _shot: int = 0
var _windup_age: float = 0.0
var _strike_age: float = -1.0
var _comet_from: Vector2 = Vector2.ZERO
var _target: Dictionary = {}
# Le stelle, nell'ordine della coda: la tecnica e il suo slot, punto (mondo),
# colore, età. Solo quelle delle tecniche che la squadra ha davvero in coda.
# Si rifanno quando servono (_place_stars), non a ogni segnale: conferma della
# mira e coda della squadra arrivano nello stesso momento, in un ordine che
# dipende dai collegamenti, e quando la squadra rinumera le mosse la coda coi
# numeri nuovi arriva prima dell'elenco nuovo.
var _stars: Array[Dictionary] = []
var _stale: bool = false
# La coda, come l'ha detta la squadra l'ultima volta.
var _queue: PackedInt32Array = PackedInt32Array()
# Le stelle che si conoscono (tecnica -> stella): quelle a schermo e quelle delle
# conferme appena arrivate dalla mira, che si vedono solo se la squadra le mette
# in coda. La chiave è la tecnica, non il suo posto nell'elenco, che può cambiare.
# Quelle che la squadra non ha in coda si buttano a ogni fotogramma.
var _known: Dictionary = {}


func _ready() -> void:
	_canvas.draw.connect(_draw)


func _process(delta: float) -> void:
	# Qui tutti i segnali di questo fotogramma sono arrivati: una conferma che la
	# squadra non ha messo in coda è stata rifiutata, e la sua stella si butta.
	_place_stars()
	_known.clear()
	for star: Dictionary in _stars:
		_known[star.technique] = star
	for star: Dictionary in _stars:
		star.age += delta
	if _burst:
		_windup_age += delta
		if _strike_age >= 0.0:
			_strike_age += delta
	_canvas.queue_redraw()


## Da collegare ai segnali techniques_ready e techniques_changed della squadra.
func on_techniques_ready(techniques: Array[TechniqueData], _owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_techniques = techniques
	_owner_slots = owner_slots
	_stale = true


## Da collegare al segnale monster_names_changed della squadra (nome del colpo).
func on_monster_names_changed(names: PackedStringArray) -> void:
	_names = names


## Da collegare al segnale shot_framed della camera: un punto solo = il mostro
## comincia a caricare il colpo che viene (la prima stella rimasta); più punti
## = il colpo si abbatte; nessun punto = la raffica è finita.
func on_shot_framed(points: PackedVector2Array, _pad: float) -> void:
	if points.is_empty():
		_burst = false
		_shot = 0
		_target = {}
		return
	if points.size() == 1:
		_place_stars()
		if _stars.is_empty():
			return
		if not _burst:
			_burst = true
			_shot = 0
			_comet_from = points[0]
		elif _target.has("at"):
			_comet_from = _target.at
		# La camera ripete la carica mentre il mostro si muove: un colpo nuovo
		# solo quando cambia la stella da colpire.
		if _target.get("technique") == _stars[0].technique and _strike_age < 0.0:
			return
		_shot += 1
		_target = _stars[0].duplicate()
		_windup_age = 0.0
		_strike_age = -1.0
	elif _burst and _strike_age < 0.0:
		_strike_age = 0.0


## Da collegare al segnale technique_launched della squadra: se il colpo
## parte senza una carica inquadrata, la luce va lo stesso sulla sua stella.
func on_technique_launched(slot: int, _technique: TechniqueData, _origin: Vector2, _a: Vector2, _b: Vector2) -> void:
	if _burst and _target.has("technique") and _target.technique == _move_at(slot) and _strike_age < 0.0:
		_strike_age = 0.0


## Da collegare al segnale technique_confirmed della mira: una stella nuova nel
## punto mirato (per linee e coni la loro fine, per i cerchi il centro). Si vede
## solo se la squadra mette la tecnica in coda (technique_queue_changed): una
## conferma che lei rifiuta non lascia niente.
func on_technique_confirmed(slot: int, a: Vector2, b: Vector2) -> void:
	var technique: TechniqueData = _move_at(slot)
	if technique == null:
		return
	# Una mossa già in coda la squadra non la riprende: la sua stella resta dov'è.
	_place_stars()
	if not _star_of(technique).is_empty():
		return
	var at: Vector2 = b if technique.shape == TechniqueData.Shape.LINE or technique.shape == TechniqueData.Shape.CONE else a
	_known[technique] = {"technique": technique, "slot": slot, "at": at, "color": ElectricUi.vivid(technique.type.color), "age": 0.0}
	_stale = true


## Da collegare al segnale technique_queue_changed della squadra: restano solo
## le stelle delle tecniche in coda, nell'ordine della coda.
func on_technique_queue_changed(slots: PackedInt32Array) -> void:
	_queue = slots.duplicate()
	_stale = true


# Rifà le stelle, se qualcosa è cambiato: quelle conosciute delle tecniche in
# coda, nel suo ordine, ognuna col posto che la sua tecnica ha adesso.
func _place_stars() -> void:
	if not _stale:
		return
	_stale = false
	var placed: Array[Dictionary] = []
	for slot: int in _queue:
		var technique: TechniqueData = _move_at(slot)
		if _known.has(technique):
			var star: Dictionary = _known[technique]
			star.slot = slot
			placed.append(star)
	_stars = placed


# La tecnica che sta in quel posto dell'elenco (null se non c'è).
func _move_at(slot: int) -> TechniqueData:
	return _techniques[slot] if slot >= 0 and slot < _techniques.size() else null


# La stella a schermo di una tecnica (vuoto = non ce l'ha).
func _star_of(technique: TechniqueData) -> Dictionary:
	for star: Dictionary in _stars:
		if star.technique == technique:
			return star
	return {}


## Per le prove: gli slot delle stelle, nell'ordine.
func shown() -> PackedInt32Array:
	_place_stars()
	var slots: PackedInt32Array = PackedInt32Array()
	for star: Dictionary in _stars:
		slots.append(star.slot)
	return slots


func _draw() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	if _burst:
		_draw_burst(camera)
	if _stars.is_empty():
		return
	var points: Array[Vector2] = []
	for star: Dictionary in _stars:
		var world: Vector3 = TerrainData.ground(terrain, star.at, STAR_HEIGHT)
		points.append(Vector2(-10000.0, -10000.0) if camera.is_position_behind(world) else camera.unproject_position(world))
	for k: int in range(1, points.size()):
		var share: float = 1.0 - pow(1.0 - clampf(_stars[k].age / LINE_SECONDS, 0.0, 1.0), 3.0)
		ElectricUi.link(_canvas, points[k - 1], points[k - 1].lerp(points[k], share), _stars[k].color, LINE_WIDTH, 0.95)
	var white: Color = ElectricUi.style().white
	var view: Rect2 = Rect2(Vector2.ZERO, _canvas.size).grow(200.0)
	for k: int in points.size():
		if not view.has_point(points[k]):
			continue
		var star: Dictionary = _stars[k]
		var flash: float = 1.0 - clampf(star.age / FLASH_SECONDS, 0.0, 1.0)
		if flash > 0.0:
			_canvas.draw_arc(points[k], 16.0 + 80.0 * (1.0 - flash), 0.0, TAU, 32, Color(star.color, flash), 4.0, true)
		ElectricUi.star(_canvas, points[k], STAR_RADIUS + 5.0 * flash, star.color)
		ElectricUi.say(_canvas, points[k] + Vector2(18.0, -14.0), "%02d" % (k + 1), NUMBER_SIZE, white, star.color, 0.0, 1.0)


func _screen(camera: Camera3D, world: Vector2) -> Vector2:
	var at: Vector3 = TerrainData.ground(terrain, world, STAR_HEIGHT)
	return Vector2(-10000.0, -10000.0) if camera.is_position_behind(at) else camera.unproject_position(at)


# La raffica: la cometa verso la stella del colpo, la luce quando si abbatte,
# il nome in basso a sinistra.
func _draw_burst(camera: Camera3D) -> void:
	if not _target.has("at"):
		return
	var tint: Color = _target.color
	var white: Color = ElectricUi.style().white
	var target: Vector2 = _screen(camera, _target.at)
	var from: Vector2 = _screen(camera, _comet_from)
	# Un punto fuori dallo schermo (o quasi dietro la camera) si disegna male:
	# allora solo il nome.
	var view: Rect2 = Rect2(Vector2.ZERO, _canvas.size).grow(400.0)
	if not view.has_point(target) or not view.has_point(from):
		_draw_name(tint)
		return
	var run: float = clampf(_windup_age / COMET_SECONDS, 0.0, 1.0)
	run = run * run * (3.0 - 2.0 * run)
	if _strike_age < 0.0:
		var head: Vector2 = from.lerp(target, run)
		ElectricUi.link(_canvas, from.lerp(target, maxf(run - 0.35, 0.0)), head, tint, 6.0)
		ElectricUi.star(_canvas, head, 6.0, white)
		ElectricUi.star(_canvas, target, STAR_RADIUS + 6.0 * run, tint, 1.0, true)
	elif _strike_age < IMPACT_SECONDS:
		var s: float = _strike_age / IMPACT_SECONDS
		var fade: float = 1.0 - s
		var grow: float = 1.0 - pow(1.0 - s, 3.0)
		var flare: float = 300.0 * grow * fade
		ElectricUi.link(_canvas, target - Vector2(flare, 0.0), target + Vector2(flare, 0.0), tint, 3.0, fade)
		ElectricUi.link(_canvas, target - Vector2(0.0, flare * 0.6), target + Vector2(0.0, flare * 0.6), tint, 3.0, fade)
		for w: int in 3:
			_canvas.draw_arc(target, 30.0 + (160.0 + w * 80.0) * grow, 0.0, TAU, 48, Color(tint.lightened(0.3 * w), fade * 0.9), 4.0 - w, true)
	_draw_name(tint)


# Il nome del colpo: entra da sinistra mentre il mostro carica, se ne va poco
# dopo che il colpo si è abbattuto.
func _draw_name(tint: Color) -> void:
	# Il posto si cerca adesso: da quando il colpo è partito può essere cambiato.
	var technique: TechniqueData = _target.technique
	var slot: int = _techniques.find(technique)
	var view: Vector2 = _canvas.size
	var slide: float = 1.0 - pow(1.0 - clampf(_windup_age / 0.25, 0.0, 1.0), 3.0)
	var leave: float = clampf((_strike_age - NAME_STAYS) / NAME_LEAVES, 0.0, 1.0) if _strike_age >= 0.0 else 0.0
	var alpha: float = 1.0 - leave
	if alpha <= 0.01:
		return
	var x: float = lerpf(-NAME_PLATE.x - 60.0, NAME_LEFT, slide)
	var y: float = view.y - NAME_FROM_BOTTOM
	var plate: Rect2 = Rect2(Vector2(x - 30.0, y - 40.0), NAME_PLATE)
	ElectricUi.panel(_canvas, plate, tint, true, alpha)
	var label: String = technique.display_name.to_upper()
	var size: int = ElectricUi.fit(ElectricUi.title_font(), label, 72, NAME_PLATE.x - 80.0, 3.0, 24)
	ElectricUi.say(_canvas, Vector2(x, y + 6.0 + size * 0.3), label, size, ElectricUi.ink_on(tint), tint, 0.0, 3.0, alpha)
	var tag: Rect2 = Rect2(Vector2(x - 10.0, y - 82.0), Vector2(300.0, 36.0))
	ElectricUi.note(_canvas, tag, tint, alpha)
	var monster: int = _owner_slots[slot] if slot >= 0 and slot < _owner_slots.size() else -1
	var who: String = _names[monster].to_upper() if monster >= 0 and monster < _names.size() else ""
	ElectricUi.write(_canvas, tag.position + Vector2(18.0, 26.0), "%02d  ·  %s" % [_shot, who], 21, Color(ElectricUi.style().black, alpha), 0.0, 3.0)
