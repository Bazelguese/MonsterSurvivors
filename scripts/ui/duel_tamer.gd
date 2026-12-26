class_name DuelTamer
extends DuelFigure
## Il domatore nel duello: una figura come le altre (DuelFigure), ma con il corpo in 3D della
## partita (TamerModel) e la testa della classe scelta. Il riquadro della figura resta come misura
## e non si disegna. I movimenti che per uno sprite sono una piega qui sono gesti veri: ordina,
## si piega se colpito, cade. Il corpo guarda sempre il boss.
## Misure: data/config/duel_stage.tres, "Domatore"; luce: data/config/tamer_model_duel.tres.

## Dove sta il corpo: segue la posa, ma dritto nel mondo e non girato verso la camera.
var _stand: Node3D
var _model: TamerModel


## Mette il corpo in piedi al suo posto, con la testa della classe (null = quella della scena).
func dress(tamer_class: ClassData, height: float, ground: Vector3, config: DuelStageConfig) -> void:
	setup(null, height, ground, false, config)
	layers = 0
	_shadow.layers = 0
	fall_seconds = config.tamer_fall_seconds
	_stand = Node3D.new()
	_stand.name = "Stand"
	_stand.top_level = true
	add_child(_stand)
	_model = config.tamer_scene.instantiate() as TamerModel
	_stand.add_child(_model)
	if tamer_class != null and tamer_class.tamer_model != null:
		_model.wear(tamer_class.tamer_model, tamer_class.tamer_cloth)
	_model.shade(&"shadow_reach", config.shadow_reach)
	_model.shade(&"shadow_color", config.shadow_color)
	_model.paint(&"moon_direction", config.moon_direction)
	# L'ombra finisce lontano dal corpo: senza margine sparirebbe quando lui esce dallo schermo.
	_model.body().extra_cull_margin = _shadow.extra_cull_margin
	var way: Vector3 = config.line()
	_model.face_now(Vector2(way.x, way.z))
	pose()


func model() -> TamerModel:
	return _model


## Il braccio verso il boss. Se sta già ordinando continua.
func order() -> void:
	if _model.current_movement() != TamerModel.ORDER:
		_model.give_order()


## Abbassa il braccio.
func rest() -> void:
	if _model.current_movement() == TamerModel.ORDER:
		_model.stand()


## Ha vinto: si raddrizza e volta le spalle a quello che resta del boss.
func win() -> void:
	_model.win()


func paint(what: StringName, value: Variant) -> void:
	if _model != null:
		_model.paint(what, value)
		if what == &"gone":
			_model.shade(what, value)


func painted(what: StringName) -> Variant:
	return _model.painted(what)


func advance(delta: float) -> void:
	super(delta)
	_model.on_sim_speed_changed(speed * drag)


func pose() -> void:
	super()
	if _stand == null:
		return
	var able: float = 1.0 - fallen
	# Un corpo vero cede molto meno di uno sprite quando si schiaccia o si allunga.
	var shape: Vector2 = Vector2.ONE.lerp(squash * swell * squeezed, _config.tamer_give) * Vector2.ONE.lerp(crush, _config.tamer_give * 1.5)
	var mood: Vector4 = _mood() * able
	var bent: Basis = Basis(_view.z.normalized(), deg_to_rad((lean + bend) * able + mood.z))
	_stand.global_transform = Transform3D(bent.scaled_local(Vector3(shape.x, shape.y, shape.x) * _config.tamer_size),
			feet + rush + knock + _mood_step() * able + Vector3.UP * (lift + mood.y * side) + _view.x * jolt)
	_stand.global_transform = in_hand(_stand.global_transform, _stand.global_position + _stand.global_basis.y.normalized() * (side * _config.tamer_grip.y))


func grip_point() -> Vector3:
	return home + rush + Vector3.UP * (side * _config.tamer_grip.y)


func grip_width() -> float:
	return side * _config.tamer_grip.x


func recoil(push: Vector3, delay: float = 0.0) -> void:
	super(push, delay)
	_run().tween_callback(_model.on_hit).set_delay(delay)


func react(how: DuelReaction, push: Vector3, strength: float = 1.0, side_way: float = 1.0) -> void:
	super(how, push, strength, side_way)
	_model.on_hit()


func struggle() -> void:
	super()
	_model.on_hit()


func fall() -> void:
	super()
	_model.fall()


func rise() -> void:
	super()
	_model.stand()
