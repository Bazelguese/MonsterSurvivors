class_name ZonesMark
extends CanvasLayer
## Il segno messo sulla mappa (passo L3 di docs/superpowers/specs/2026-12-27-mappa-libro-design.md): uno alla
## volta. Segue ciò che si muove, sparisce arrivando o se quella cosa non c'è più, e in partita una
## freccia a terra dice da che parte andare lungo la strada. Parla solo a segnali.

## Il segno, con dov'è adesso (null = nessuno).
signal mark_changed(mark: ZonesMapThing)
## Per il radar: dov'è (INF = nessuno).
signal mark_moved(at: Vector2)

const CONFIG: ZonesMapConfig = preload("res://data/config/zones_map.tres")
## Sotto ai cartelli dell'interfaccia.
const LAYER: int = 0
const NOWHERE: Vector2 = Vector2.INF

@export var config: ZonesConfig
@export var terrain: TerrainData

var _mark: ZonesMapThing
var _tamer: Vector2 = Vector2.ZERO
var _freed: PackedByteArray = PackedByteArray()
var _route: PackedVector2Array = PackedVector2Array()
## Dove si era quando la strada è stata cercata.
var _asked_from: Vector2 = Vector2.INF
var _asked_to: Vector2 = Vector2.INF
## Verso dove punta la freccia, che gira dolce, e quanto si vede.
var _way: Vector2 = Vector2.ZERO
var _shown: float = 0.0
# Chi marcia, per sapere quale si è segnato: i loro numeri cambiano.
var _marchers: PackedVector2Array = PackedVector2Array()
var _kinds: PackedByteArray = PackedByteArray()
var _marked_kind: int = -1
var _canvas: Control = Control.new()


func _ready() -> void:
	layer = LAYER
	add_to_group(HudCurtain.IN_FOCUS)
	add_to_group(HudCurtain.IN_BURST)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.draw.connect(_draw_arrow)
	add_child(_canvas)
	set_process(false)


func _process(delta: float) -> void:
	_shown = move_toward(_shown, 1.0 if _mark != null else 0.0, delta / CONFIG.arrow_fade)
	if _mark != null:
		_find_way()
		var goal: Vector2 = _tamer.direction_to(ZonesRoute.ahead(_route, CONFIG.arrow_ahead))
		_way = goal if _way == Vector2.ZERO else Vector2.from_angle(lerp_angle(_way.angle(), goal.angle(), 1.0 - exp(-CONFIG.arrow_turn * delta)))
	_canvas.queue_redraw()
	if _mark == null and _shown <= 0.0:
		_way = Vector2.ZERO
		set_process(false)


func mark() -> ZonesMapThing:
	return _mark


## Per le prove: verso dove punta la freccia.
func way() -> Vector2:
	return _way


# --- Collegamenti -------------------------------------------------------------------------

## Da ZonesMap: segna questa cosa, o toglie il segno (null).
func on_mark_wanted(thing: ZonesMapThing) -> void:
	if thing == null:
		_drop()
		return
	_mark = ZonesMapThing.of(thing.group, thing.look, thing.at, thing.title, "", thing.index)
	_marked_kind = _kinds[thing.index] if thing.look == ZonesMapThing.Look.MARCH and thing.index < _kinds.size() else -1
	_asked_from = NOWHERE
	set_process(true)
	_tell()


func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn
	_freed.resize(config.strongholds.size())
	_freed.fill(0)
	_drop()


## Dal Tempo: mentre si sceglie una carta la freccia non serve.
func on_choosing_changed(active: bool) -> void:
	_canvas.visible = not active


func on_tamer_position_changed(at: Vector3) -> void:
	_tamer = Vector2(at.x, at.z)
	if _mark != null and _is_there():
		_drop()


func on_stronghold_freed(index: int) -> void:
	_freed[index] = 1
	_asked_from = NOWHERE


func on_stronghold_retaken(index: int, _size: int) -> void:
	_freed[index] = 0
	_asked_from = NOWHERE


func on_errand_states_changed(done: PackedByteArray) -> void:
	if _is(ZonesMapThing.Look.ERRAND) and done[_mark.index] == 1:
		_drop()


func on_errand_spots_changed(spots: PackedVector2Array) -> void:
	if _is(ZonesMapThing.Look.ERRAND) and _mark.index < spots.size():
		_follow(spots[_mark.index])


func on_altars_changed(altars: Array[ZonesAltars.Altar]) -> void:
	if _is(ZonesMapThing.Look.ALTAR) and not altars.any(func(altar: ZonesAltars.Altar) -> bool: return ZonesAltars.is_unused(altar) and altar.at.distance_to(_mark.at) < 1.0):
		_drop()


func on_event_shown(show: ZonesEvents.Show) -> void:
	if not _is(ZonesMapThing.Look.EVENT):
		return
	if show == null or show.event.display_name != _mark.title:
		_drop()
	else:
		_follow(show.spot())


func on_marchers_changed(centers: PackedVector2Array, _sizes: PackedInt32Array, kinds: PackedByteArray) -> void:
	_marchers = centers
	_kinds = kinds
	if not _is(ZonesMapThing.Look.MARCH):
		return
	# La stessa banda è quella del suo genere rimasta lì accanto.
	var best: int = -1
	for k: int in centers.size():
		if kinds[k] == _marked_kind and centers[k].distance_to(_mark.at) < CONFIG.march_step and (best < 0 or centers[k].distance_to(_mark.at) < centers[best].distance_to(_mark.at)):
			best = k
	if best < 0:
		_drop()
	else:
		_follow(centers[best])


func on_storm_moved(center: Vector2, _radius: float, strength: float) -> void:
	if not _is(ZonesMapThing.Look.STORM):
		return
	if strength <= 0.0:
		_drop()
	else:
		_follow(center)


## La tana, o il gigante che sbuca: non c'è più dove andare.
func on_arena_entered(_index: int) -> void:
	_drop()


func on_giant_surfaced(_center: Vector2) -> void:
	_drop()


# --- Il segno -----------------------------------------------------------------------------------

func _is(look: ZonesMapThing.Look) -> bool:
	return _mark != null and _mark.look == look


func _drop() -> void:
	if _mark == null:
		return
	_mark = null
	_tell()


func _follow(at: Vector2) -> void:
	if at == _mark.at:
		return
	_mark.at = at
	if _is_there():
		_drop()
	else:
		_tell()


func _tell() -> void:
	mark_changed.emit(_mark)
	mark_moved.emit(NOWHERE if _mark == null else _mark.at)


# Arrivati: dentro al luogo, o accanto alla cosa.
func _is_there() -> bool:
	match _mark.look:
		ZonesMapThing.Look.PLACE:
			return config.strongholds[_mark.index].depth(_tamer) <= 0.0
		ZonesMapThing.Look.QUIET:
			for place: StrongholdData in config.quiet_places():
				if place.landmark == _mark.index:
					return place.depth(_tamer) <= 0.0
		ZonesMapThing.Look.QUARTER:
			return config.quarter.has(_tamer)
		ZonesMapThing.Look.STORM:
			return _tamer.distance_to(_mark.at) < config.storm_radius
	return _tamer.distance_to(_mark.at) < CONFIG.mark_near


# --- La freccia ---------------------------------------------------------------------------------

func _find_way() -> void:
	if _asked_from.distance_to(_tamer) < CONFIG.route_step and _asked_to.distance_to(_mark.at) < CONFIG.route_step:
		return
	_asked_from = _tamer
	_asked_to = _mark.at
	_route = ZonesRoute.find(config, _freed, _tamer, _mark.at)


func _draw_arrow() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null and _way != Vector2.ZERO and _shown > 0.0:
		ZonesHud.arrow(_canvas, camera, terrain, _tamer, _tamer + _way * 100.0, Color(CONFIG.mark_color, _shown), CONFIG.arrow_far)
