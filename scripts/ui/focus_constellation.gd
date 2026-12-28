class_name FocusConstellation
extends CanvasLayer
## La costellazione sul campo: ogni tecnica messa in coda nel Focus lascia una
## gemma numerata nel punto mirato e un nastro del suo colore la lega a quella
## prima, così la sequenza si vede sul terreno. Una tecnica tolta dalla coda o
## lanciata toglie la sua gemma. Nella raffica: mentre il mostro carica, una
## gemma corre dal colpo prima a quello che arriva e in basso a sinistra entra
## il nome del colpo (BurstName); quando si abbatte, uno strappo di luce netto
## sul punto. Veste smalto (passo S3, 2026-12-28). Gira a tempo reale. Solo disegno.

## Quanto in alto sopra il terreno stanno le gemme (unità del mondo).
const STAR_HEIGHT: float = 0.4
## Grandezza delle gemme e del numero, spessore dei nastri (pixel).
const STAR_RADIUS: float = 24.0
const NUMBER_SIZE: int = 36
const LINE_WIDTH: float = 8.0
## Quanto ci mette un nastro a tirarsi verso la gemma nuova, e il salto che fa
## la gemma quando arriva (secondi).
const LINE_SECONDS: float = 0.5
const FLASH_SECONDS: float = 0.25
## Raffica: quanto ci mette la gemma ad arrivare, quanto dura lo strappo del
## colpo, quando se ne va il nome dopo il colpo e quanto ci mette (secondi).
const COMET_SECONDS: float = 0.45
const IMPACT_SECONDS: float = 0.32
const NAME_STAYS: float = 0.35
const NAME_LEAVES: float = 0.35
## Lo strappo: quante punte, quanto sono lunghe (pixel).
const SPIKES: int = 9
const SPIKE_LENGTH: float = 260.0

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
# tavolozza, età. Solo quelle delle tecniche che la squadra ha davvero in coda.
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


var _name: BurstName = BurstName.new()
var _owners: Array[MonsterData] = []
var _stages: PackedInt32Array = PackedInt32Array()
var _cut_in: bool = false
# Quanti colpi ha la raffica di adesso.
var _total: int = 0


func _ready() -> void:
	_canvas.draw.connect(_draw)
	_name.visible = false
	_canvas.add_child(_name)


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
	_tell_name()
	_canvas.queue_redraw()


## Da collegare ai segnali techniques_ready e techniques_changed della squadra.
func on_techniques_ready(techniques: Array[TechniqueData], owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_techniques = techniques
	_owners = owners
	_owner_slots = owner_slots
	_stale = true


## Da collegare al segnale monster_names_changed della squadra (nome del colpo).
func on_monster_names_changed(names: PackedStringArray) -> void:
	_names = names


## Da collegare al segnale cut_in_changed del Tempo: sotto la presentazione il nome non si deve intravedere.
func on_cut_in_changed(active: bool) -> void:
	_cut_in = active


## Da collegare al segnale monster_stages_changed della squadra (il muso accanto al nome).
func on_monster_stages_changed(stages: PackedInt32Array) -> void:
	_stages = stages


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
			_total = _stars.size()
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
	_known[technique] = {"technique": technique, "slot": slot, "at": at, "tones": Enamel.element(technique.type), "age": 0.0}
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
	var view: Rect2 = Rect2(Vector2.ZERO, _canvas.size).grow(400.0)
	for star: Dictionary in _stars:
		var world: Vector3 = TerrainData.ground(terrain, star.at, STAR_HEIGHT)
		points.append(Vector2(-10000.0, -10000.0) if camera.is_position_behind(world) else camera.unproject_position(world))
	for k: int in range(1, points.size()):
		var share: float = 1.0 - pow(1.0 - clampf(_stars[k].age / LINE_SECONDS, 0.0, 1.0), 3.0)
		if view.has_point(points[k - 1]) and view.has_point(points[k]):
			Enamel.trail(_canvas, PackedVector2Array([points[k - 1], points[k - 1].lerp(points[k], share)]), _stars[k].tones, LINE_WIDTH)
	for k: int in points.size():
		if not view.has_point(points[k]):
			continue
		var pop: float = 1.0 - clampf(_stars[k].age / FLASH_SECONDS, 0.0, 1.0)
		Enamel.pip(_canvas, points[k], STAR_RADIUS * (1.0 + pop), Enamel.CONFIG.charge)
		Enamel.write(_canvas, points[k] + Vector2(-1.0, NUMBER_SIZE * 0.32), str(k + 1), NUMBER_SIZE, Enamel.CONFIG.dark_ink, 0.5, 0.0, false)


func _screen(camera: Camera3D, world: Vector2) -> Vector2:
	var at: Vector3 = TerrainData.ground(terrain, world, STAR_HEIGHT)
	return Vector2(-10000.0, -10000.0) if camera.is_position_behind(at) else camera.unproject_position(at)


# La raffica: la gemma che corre verso il punto del colpo, e lo strappo quando si abbatte.
func _draw_burst(camera: Camera3D) -> void:
	if not _target.has("at"):
		return
	var tones: EnamelTones = _target.tones
	var target: Vector2 = _screen(camera, _target.at)
	var from: Vector2 = _screen(camera, _comet_from)
	# Un punto fuori dallo schermo (o quasi dietro la camera) si disegna male.
	var view: Rect2 = Rect2(Vector2.ZERO, _canvas.size).grow(400.0)
	if not view.has_point(target) or not view.has_point(from):
		return
	if _strike_age < 0.0:
		var run: float = clampf(_windup_age / COMET_SECONDS, 0.0, 1.0)
		run = run * run * (3.0 - 2.0 * run)
		var head: Vector2 = from.lerp(target, run)
		if run < 1.0:
			Enamel.trail(_canvas, PackedVector2Array([from.lerp(target, maxf(run - 0.35, 0.0)), head]), tones, LINE_WIDTH + 2.0)
		Enamel.pip(_canvas, head, STAR_RADIUS, Enamel.CONFIG.charge)
	elif _strike_age < IMPACT_SECONDS:
		var s: float = _strike_age / IMPACT_SECONDS
		var grow: float = sin(minf(s * 1.6 + 0.25, 1.0) * PI * 0.5) * (1.0 - smoothstep(0.45, 1.0, s))
		_draw_tear(target, grow * 1.12, Enamel.CONFIG.ink)
		_draw_tear(target, grow, tones.tones[2])
		_draw_tear(target, grow * 0.62, Enamel.CONFIG.paper)


# Una stella di punte lunghe e corte, sempre le stesse.
func _draw_tear(at: Vector2, grow: float, color: Color) -> void:
	if grow <= 0.05:
		return
	var points: PackedVector2Array = PackedVector2Array()
	for k: int in SPIKES * 2:
		var angle: float = TAU * k / (SPIKES * 2) + _shot * 0.7
		var length: float = SPIKE_LENGTH * (0.24 if k % 2 == 1 else 0.62 + 0.38 * absf(sin(k * 2.7 + _shot)))
		points.append(at + Vector2(cos(angle), sin(angle) * 0.72) * length * grow)
	_canvas.draw_colored_polygon(points, color)


# Il nome del colpo: entra da sinistra mentre il mostro carica, se ne va poco
# dopo che il colpo si è abbattuto.
func _tell_name() -> void:
	if not _burst or _cut_in or not _target.has("at"):
		_name.visible = false
		return
	# Il posto si cerca adesso: da quando il colpo è partito può essere cambiato.
	var technique: TechniqueData = _target.technique
	var slot: int = _techniques.find(technique)
	var monster: int = _owner_slots[slot] if slot >= 0 and slot < _owner_slots.size() else -1
	var who: String = _names[monster] if monster >= 0 and monster < _names.size() else ""
	var picture: Texture2D = _owners[slot].sprite_at(_stages[monster] if monster < _stages.size() else 0) if monster >= 0 else null
	_name.show_shot(technique.display_name, who, _target.tones, picture, _shot, _total)
	_name.set_slide(1.0 - pow(1.0 - clampf(_windup_age / 0.25, 0.0, 1.0), 3.0), clampf((_strike_age - NAME_STAYS) / NAME_LEAVES, 0.0, 1.0) if _strike_age >= 0.0 else 0.0)


## Il nome del colpo in basso a sinistra. Per le prove.
func name_piece() -> BurstName:
	return _name
