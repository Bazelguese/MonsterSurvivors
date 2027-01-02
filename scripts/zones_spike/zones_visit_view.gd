class_name ZonesVisitView
extends Node3D
## Il boss che si fa vivo prima della tana, da vedere (ZonesVisit dice chi c'è e come sta): la figura ferma sulla
## collina, le maschere che si girano, le mani che escono da terra. Prepara solo quello del boss uscito. Solo disegno.

@export var config: ZonesConfig
@export var terrain: TerrainData

const FLASH_SECONDS: float = 0.24
const FLASH: float = 0.6
## Le maschere: quanto stanno in alto (volte la loro altezza), e quanto si piegano indietro verso chi guarda.
const MASK_HEIGHT: float = 0.86
const MASK_BACK: float = 24.0
## Quanto stanno alte mentre aspettano (unità), e ogni quanti secondi.
const HOVER: Vector2 = Vector2(0.09, 2.6)
const MASK_SLABS: int = 7
const SLAB_COLOR: Color = Color(0.17, 0.155, 0.135)
## La luce degli occhi, da quando spuntano.
const GAZE: float = 0.72
const TAMER_EYES: float = 1.6
const HAND_BACK: float = 1.2
## Posando la mano: quanto sta lontano (volte la sua altezza), e quanto è alta la testa su cui la posa.
const TOUCH_FAR: float = 0.42
const TOUCH_HIGH: float = 1.25


## Una maschera: lei, e la terra da cui esce.
class Mask:
	var view: MultiMeshInstance3D
	var crater: ZonesGiantCrater


var _visit: BossVisitData
var _figure: BossModel
var _figure_moves: int = -1
var _masks: Array[Mask] = []
var _hands: Array[BossHand] = []
var _craters: Array[ZonesGiantCrater] = []
var _dress: ShaderMaterial
var _opened: Array[bool] = []
var _guests: Array[ZonesVisit.Guest] = []
var _clock: float = 0.0
var _sim_speed: float = 1.0
var _turn: float = 0.0
var _tamer: Vector2 = Vector2.ZERO


func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn
	for event: ZonesEventData in drawn.events:
		if event.visit != null:
			_prepare(event.visit, drawn.boss.body)
			return


func _prepare(visit: BossVisitData, body: BossBodyData) -> void:
	_visit = visit
	match visit.form:
		BossVisitData.Form.STALKER:
			_figure = body.duel_scene.instantiate() as BossModel
			_figure.config = _figure.config.duplicate()
			_figure.config.size *= visit.tall / body.height
			add_child(_figure)
			_figure.set_process(false)
			_figure.quiet = true
			_figure.restless = false
			_figure.teach(terrain)
			_figure.visible = false
		BossVisitData.Form.MASKS:
			_make_masks()
		BossVisitData.Form.HANDS:
			var sample: BossModel = body.duel_scene.instantiate() as BossModel
			var size: float = sample.config.size * visit.grow
			sample.free()
			for n: int in visit.hands:
				var hand: BossHand = BossHand.new()
				add_child(hand)
				hand.wear(body.duel_scene, size)
				hand.model().teach(terrain)
				_hands.append(hand)
	for n: int in maxi(_masks.size(), _hands.size()):
		var crater: ZonesGiantCrater = ZonesGiantCrater.new()
		add_child(crater)
		_craters.append(crater)
		_opened.append(false)


# Le stesse maschere del suo corpo (ChoirModel), una alla volta e più grandi.
func _make_masks() -> void:
	var choir: ChoirModel = (load("res://scenes/choir_model.tscn") as PackedScene).instantiate() as ChoirModel
	_dress = ShaderMaterial.new()
	_dress.shader = choir.mask_shader
	_dress.set_shader_parameter(&"cloth", choir.mask_cloth)
	for what: StringName in [&"light_from", &"tone_dark", &"tone_middle", &"tone_light", &"steps", &"moon_direction", &"rim_color", &"rim_strength", &"rim_from", &"eye_boost"]:
		_dress.set_shader_parameter(what, choir.config.get(what))
	var shadow: ShaderMaterial = ShaderMaterial.new()
	shadow.shader = choir.shadow_shader
	shadow.set_shader_parameter(&"shadow_reach", choir.config.shadow_reach)
	shadow.set_shader_parameter(&"shadow_color", choir.config.shadow_color)
	shadow.set_shader_parameter(&"ground_height", choir.config.shadow_lift)
	TerrainData.teach(terrain, shadow)
	_dress.next_pass = shadow
	var shapes: Node = choir.mask_scene.instantiate()
	for n: int in _visit.count:
		var mask: Mask = Mask.new()
		mask.view = MultiMeshInstance3D.new()
		var one: MultiMesh = MultiMesh.new()
		one.transform_format = MultiMesh.TRANSFORM_3D
		one.use_colors = true
		one.use_custom_data = true
		one.mesh = (shapes.find_child("near_%d" % (n % ChoirModel.KINDS), true, false) as MeshInstance3D).mesh
		one.instance_count = 1
		one.custom_aabb = AABB(Vector3.ONE * -4.0, Vector3.ONE * 8.0)
		mask.view.multimesh = one
		mask.view.material_override = _dress
		mask.view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mask.view.visible = false
		add_child(mask.view)
		_masks.append(mask)
	shapes.free()
	choir.free()


## Da collegare a staged_changed di chi gira una scena: lì starebbe davanti alla telecamera, e intanto il gioco è fermo.
## Mai a quello di ZonesEventScene: la scena corta che apre la visita è fatta per guardarlo.
func on_staged_changed(active: bool) -> void:
	visible = not active


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


func on_turn_changed(turn_degrees: float) -> void:
	_turn = turn_degrees


func on_tamer_position_changed(at: Vector3) -> void:
	_tamer = Vector2(at.x, at.z)


func on_guests_moved(guests: Array[ZonesVisit.Guest]) -> void:
	_guests = guests


## Per le prove.
func figure() -> BossModel:
	return _figure


func hands() -> Array[BossHand]:
	return _hands


func masks_shown() -> int:
	return _masks.filter(func(mask: Mask) -> bool: return mask.view.visible).size()


func _process(delta: float) -> void:
	if _visit == null:
		return
	var sim: float = delta * _sim_speed
	_clock += sim
	match _visit.form:
		BossVisitData.Form.STALKER:
			_show_figure(sim)
		BossVisitData.Form.MASKS:
			for n: int in _masks.size():
				_show_mask(n, _guests[n] if n < _guests.size() else null)
		BossVisitData.Form.HANDS:
			for n: int in _hands.size():
				_show_hand(n, _guests[n] if n < _guests.size() else null, sim)
	for crater: ZonesGiantCrater in _craters:
		crater.advance(sim)


# Non lo si vede mai muoversi: cambia posa solo quando è buio. Posata la mano, invece, respira.
func _show_figure(sim: float) -> void:
	var him: ZonesVisit.Guest = _guests[0] if not _guests.is_empty() else null
	_figure.visible = him != null and him.state != ZonesVisit.State.GONE
	if not _figure.visible:
		_figure_moves = -1
		return
	if him.moves != _figure_moves:
		_figure_moves = him.moves
		_figure.position = TerrainData.ground(terrain, him.at)
		_figure.rotation.y = atan2(him.way.x, him.way.y)
		if him.holds >= 0:
			# Gli sta sopra, curvo, con la mano sulla testa.
			_figure.position = TerrainData.ground(terrain, him.at - him.way * _visit.tall * TOUCH_FAR)
			_figure.exact = true
			_figure.cut_to(BossModel.STUCK)
			_figure.hold_down("R", TerrainData.ground(terrain, him.at, TOUCH_HIGH))
			for n: int in 30:
				_figure.advance(0.05)
		else:
			_figure.cut_to(him.pose)
			_figure.watch(TerrainData.ground(terrain, _tamer, TAMER_EYES))
			_figure.advance(0.0)
			_figure.advance(0.4)
	_figure.paint(&"flash", FLASH * maxf(1.0 - him.struck / FLASH_SECONDS, 0.0))
	_figure.paint(&"eye_glow", 1.0 + 3.0 * maxf(1.0 - him.struck, 0.0))
	if him.holds >= 0:
		_figure.advance(sim * 0.25)


func _show_mask(n: int, mask: ZonesVisit.Guest) -> void:
	var view: MultiMeshInstance3D = _masks[n].view
	view.visible = mask != null and mask.up > 0.0
	_split(n, mask)
	if not view.visible:
		return
	# Guardano chi guarda lo schermo, girate verso il domatore quanto basta: di spalle sarebbero cave.
	var seen: float = deg_to_rad(_turn)
	var wanted: float = angle_difference(seen, atan2(mask.way.x, mask.way.y))
	var most: float = deg_to_rad(_visit.look_most)
	var yaw: float = seen + (wanted if absf(wanted) <= most else most * signf(wanted) * (1.0 - 0.75 * (absf(wanted) - most) / (PI - most)))
	var hang: float = sin(_clock * TAU / HOVER.y + n * 1.7) * HOVER.x
	var high: float = (_visit.tall * MASK_HEIGHT + hang) * mask.up - _visit.tall * 0.6 * (1.0 - mask.up)
	var turn: Basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, deg_to_rad(-MASK_BACK)) * Basis(Vector3.BACK, deg_to_rad(mask.roll))
	view.position = TerrainData.ground(terrain, mask.at, high)
	view.multimesh.set_instance_transform(0, Transform3D(turn.scaled(Vector3.ONE * _visit.tall), Vector3.ZERO))
	var hurt: float = maxf(1.0 - mask.struck / FLASH_SECONDS, 0.0)
	var screams: bool = mask.state == ZonesVisit.State.SINKING and not mask.broken
	# La bocca: parte intera (0-64). Gli occhi: il resto.
	view.multimesh.set_instance_custom_data(0, Color((48.0 if screams else 0.0) + clampf(GAZE * mask.up + hurt * 0.25, 0.0, 0.98), 0.0, 0.0, 0.0))
	var light: float = 1.0 + hurt * 1.6
	view.multimesh.set_instance_color(0, Color(light, light, light, 0.0))


func _show_hand(n: int, hand: ZonesVisit.Guest, sim: float) -> void:
	_split(n, hand)
	if hand == null or hand.up <= 0.0:
		_hands[n].visible = false
		return
	# Un filo più indietro di chi tiene, così lui si vede fra le dita.
	_hands[n].position = TerrainData.ground(terrain, hand.at + CameraConfig.turn_ground(Vector2.UP, _turn) * HAND_BACK)
	# Il palmo verso chi guarda, così si vede chi tiene.
	_hands[n].rotation.y = deg_to_rad(_turn)
	_hands[n].show_at(hand.up, hand.closed, sim)
	var model: BossModel = _hands[n].model()
	model.paint(&"flash", FLASH * maxf(1.0 - hand.struck / FLASH_SECONDS, 0.0))
	var at: Vector3 = model.palm(BossHand.ARM)
	model.paint(&"menace_a", Vector4(at.x, at.y, at.z, 0.1 if hand.holds < 0 else 0.3))


# La terra si apre quando esce, e si richiude quando se ne va.
func _split(n: int, guest: ZonesVisit.Guest) -> void:
	var open: bool = guest != null and guest.state in [ZonesVisit.State.RISING, ZonesVisit.State.OUT]
	if open == _opened[n]:
		return
	_opened[n] = open
	if not open:
		_craters[n].close()
		return
	var wide: float = _visit.radius * 0.55 if _visit.form == BossVisitData.Form.HANDS else _visit.tall * 0.34
	_craters[n].open(terrain, guest.at, wide, MASK_SLABS if _visit.form == BossVisitData.Form.MASKS else 12, wide * 0.55, SLAB_COLOR)
