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
## Ha una zampa sulla testa: non pende e non si ritrae, se no gli scapperebbe da sotto.
var under_paw: bool = false
var _bowed: bool = false
## Tirato per la sciarpa: di quanti gradi pende verso chi tira (meno di zero = si butta indietro), e quanto glielo si chiede.
var _pulled: StringName = &""
var _tug: float = 0.0
var _tug_wanted: float = 0.0
var _tug_seconds: float = 0.2


## Mette il corpo in piedi al suo posto, con gli abiti della classe (null = quelli della scena) e
## quello che ha scelto nel guardaroba.
func dress(tamer_class: ClassData, look: TamerLook, height: float, ground: Vector3, config: DuelStageConfig) -> void:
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
	_model.wear_look(look, tamer_class)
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
	if not _bowed and _model.current_movement() != TamerModel.ORDER:
		_model.give_order()


## Abbassa il braccio.
func rest() -> void:
	if _model.current_movement() == TamerModel.ORDER:
		_model.stand()


## Piegato sotto un peso, in seconds secondi: share = fin dove (parte del movimento), 0 = si rialza.
func bow(share: float, seconds: float) -> void:
	if share <= 0.0 and not _bowed:
		return
	_bowed = share > 0.0
	if _bowed:
		_model.act_until(TamerModel.STOOP, share, seconds)
	else:
		_model.act(&"", 0.0)
		_model.stand()


## Qualcuno lo tira per la sciarpa: pende verso chi tira di tanti gradi (meno di zero = si butta indietro), coi piedi puntati;
## movement e share: la posa in cui resta (vuoto = è libero).
func tugged(degrees: float, seconds: float, movement: StringName = &"", share: float = 0.0) -> void:
	_tug_wanted = degrees
	_tug_seconds = maxf(seconds, 0.05)
	if movement == _pulled:
		return
	_pulled = movement
	_bowed = movement != &""
	if _bowed:
		_model.act_until(movement, share, seconds)
	else:
		_model.act(&"", 0.0)
		if fallen <= 0.0:
			_model.stand()


## Dove ha il collo adesso, nel mondo: lì passa la sciarpa.
func neck_point() -> Vector3:
	var bones: Skeleton3D = _model.skeleton()
	return bones.global_transform * bones.get_bone_global_pose(bones.find_bone("neck")).origin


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
	_tug = lerpf(_tug, _tug_wanted, 1.0 - exp(-delta * speed * 3.0 / _tug_seconds))
	super(delta)
	_model.on_sim_speed_changed(speed * drag)


func pose() -> void:
	super()
	if _stand == null:
		return
	var able: float = 1.0 - fallen
	# Un corpo vero cede molto meno di uno sprite quando si schiaccia o si allunga.
	var shape: Vector2 = Vector2.ONE.lerp(squash * swell * squeezed, _config.tamer_give) * Vector2.ONE.lerp(crush, _config.tamer_give * 1.5)
	var mood: Vector4 = _mood() * able * (0.0 if under_paw else 1.0)
	var bent: Basis = Basis(_view.z.normalized(), deg_to_rad((lean + bend) * able + mood.z)) * Basis(Vector3.UP.cross(_config.line()).normalized(), deg_to_rad(_tug * able))
	_stand.global_transform = Transform3D(bent.scaled_local(Vector3(shape.x, shape.y, shape.x) * _config.tamer_size),
			feet + rush + knock + _mood_step() * able * (0.0 if under_paw else 1.0) + Vector3.UP * (lift + mood.y * side) + _view.x * jolt)
	_stand.global_transform = in_hand(_stand.global_transform, _stand.global_position + _stand.global_basis.y.normalized() * (side * _config.tamer_grip.y))


func grip_point() -> Vector3:
	return home + rush + Vector3.UP * (side * _config.tamer_grip.y)


func grip_width() -> float:
	return side * _config.tamer_grip.x


func recoil(push: Vector3, delay: float = 0.0) -> void:
	super(push, delay)
	if _bowed:
		return
	_run().tween_callback(_model.on_hit).set_delay(delay)


func react(how: DuelReaction, push: Vector3, strength: float = 1.0, side_way: float = 1.0) -> void:
	super(how, push, strength, side_way)
	if not _bowed:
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
