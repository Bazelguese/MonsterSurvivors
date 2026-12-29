class_name DuelFigure
extends MeshInstance3D
## Una figura del duello col boss: un mostro o il boss (il domatore è un
## DuelTamer, col corpo in 3D). È uno
## sprite in piedi sul terreno, rivolto alla camera, con la sua ombra. Tiene la
## posa (dove ha i piedi, quanto è sollevata, piegata, schiacciata) e la
## ricompone a ogni fotogramma, così resta coi piedi a terra anche mentre la
## camera gira. Ferma, respira. Chi la usa le chiede i movimenti; un movimento
## nuovo prende il posto di quello di prima, partendo da dov'è arrivata. Misure e
## tempi stanno in data/config/duel_stage.tres, "Movimenti delle figure".

const ACTOR_SHADER: Shader = preload("res://shaders/duel_actor.gdshader")
const SHADOW_SHADER: Shader = preload("res://shaders/sprite_shadow.gdshader")
## Chi cade: quanto gira (gradi) e quanto scende, in parti della sua altezza.
const FALL_DEGREES: float = 80.0
const FALL_DROP: float = 0.3
## Chi sta sospeso: quanto va su e giù, in parti della sua altezza da terra.
const HOVER_SWAY: float = 0.3
const FALL_SECONDS: float = 0.35
const FLASH: Color = Color(2.2, 2.2, 2.2)

## Dove sta a riposo (i piedi).
var home: Vector3 = Vector3.ZERO
## Quanto è alta (il lato del suo quadrato).
var side: float = 1.0
## Quanto ci mette a toccare terra quando cade.
var fall_seconds: float = FALL_SECONDS
## Quanto corrono i suoi movimenti (1 = normale).
var speed: float = 1.0:
	set(value):
		speed = value
		for tween: Tween in _tweens:
			tween.set_speed_scale(speed)

## La posa: piedi, altezza da terra, piega in gradi (attorno ai piedi),
## schiacciamento, il gonfiarsi di una parata, spostamento di lato, quanto è caduta e quanto è sottoterra (0-1).
var feet: Vector3 = Vector3.ZERO
var lift: float = 0.0
var lean: float = 0.0
var squash: Vector2 = Vector2.ONE
var swell: Vector2 = Vector2.ONE
var jolt: float = 0.0
var fallen: float = 0.0
## Quanto sta sospesa da terra (nel bivacco, chi non poggia i piedi; nel duello nessuno).
var hover: float = 0.0
## Da steso: quanto è girato e quanto affonda (vedi FALL_DEGREES e FALL_DROP).
var fall_degrees: float = FALL_DEGREES
var fall_drop: float = FALL_DROP
var depth: float = 0.0
## Quanto l'ha spinta il colpo che ha preso.
var knock: Vector3 = Vector3.ZERO
## Dove l'ha portata lo scatto dell'allarme (DuelAlarm) e quanto è slanciata
## (0-1, piegata verso sinistra: è il boss, che guarda la squadra). Si somma al resto.
var rush: Vector3 = Vector3.ZERO
var rush_effort: float = 0.0
## Quanto corrono respiro e umori (1 = normale): nell'allarme il mondo rallenta,
## ma tinte e dissolvenze no.
var drag: float = 1.0
## Come incassa un colpo disegnato per lei: piega (gradi) e forma in più.
var bend: float = 0.0
## Quanto sta piegata finché non cambia (gradi): il boss con la testa piantata a terra.
var rest_bend: float = 0.0
var crush: Vector2 = Vector2.ONE
## La forma a riposo: il boss a terra resta schiacciato.
var rest_squash: Vector2 = Vector2.ONE

## Gli umori (DuelMoods): si sommano alla posa, senza fermare niente. Quanto è
## stanca e quanto si ritrae (0-1), adesso e dove sta andando; il gesto in corso.
var tired: float = 0.0
var wary: float = 0.0
## In mano a qualcuno (la presa del boss): quanto l'ha portata lontano dal suo posto, e quanto la stringe.
var held: Transform3D = Transform3D.IDENTITY
var held_share: float = 0.0
## Quanto salta mentre torna al suo posto, e dove la mano lo tiene (parte del lato, dal centro) e quanto
## è largo lì: vedi grip_shape.
var held_hop: float = 0.0
var _hold_at: Vector2 = Vector2.ZERO
var _hold_wide: float = 0.7
var squeezed: Vector2 = Vector2.ONE
## Quanto è tesa, pronta a scattare (DuelAlarm): va col tempo vero.
var poised: float = 0.0
var _poised_wanted: float = 0.0
var _poised_time: float = 0.0
var _tired_wanted: float = 0.0
var _wary_wanted: float = 0.0
var _gesture: DuelGesture
var _gesture_time: float = 0.0
var _gesture_strength: float = 1.0
var _gesture_way: Vector3 = Vector3.ZERO
## Quello che resta di un gesto interrotto, e quanto ne resta (da 1 a 0).
var _left_over: Vector4 = Vector4.ZERO
var _left_way: Vector3 = Vector3.ZERO
var _left: float = 0.0
var _left_seconds: float = 0.1
## Quanto si vede (0 = sparita, con la sua ombra).
var shown: float = 1.0:
	set(value):
		shown = value
		paint(&"gone", 1.0 - shown)
		(_shadow.material_override as ShaderMaterial).set_shader_parameter(&"gone", 1.0 - shown)

var _config: DuelStageConfig
var _view: Basis = Basis.IDENTITY
## A che punto è del respiro (secondi): ognuna parte da un punto suo.
var _breath: float = 0.0
var _shadow: MeshInstance3D
var _planted: bool = false
var _standing: PackedFloat32Array
var _lying: PackedFloat32Array
var _footing_fallen: float = 0.0
var _tweens: Array[Tween] = []
var _motion: Tween
## Un movimento per ogni stato che cambia (steso, sottoterra).
var _states: Dictionary = {}
var _dimming: Tween
## Sta sparendo o tornando: quanto si vedrà alla fine.
var _appearing: Tween
var _shown_wanted: float = 1.0
var _recoiling: Tween
var _tint: Color = Color.WHITE


## Costruisce la figura coi piedi in ground. mirrored = specchiata.
func setup(texture: Texture2D, height: float, ground: Vector3, mirrored: bool, config: DuelStageConfig) -> void:
	home = ground
	feet = ground
	_config = config
	_breath = fposmod(ground.x * 1.7 + ground.z, maxf(config.breath_seconds, 0.1))
	mesh = QuadMesh.new()
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = ACTOR_SHADER
	material_override = material
	var shade: ShaderMaterial = ShaderMaterial.new()
	shade.shader = SHADOW_SHADER
	shade.render_priority = -1
	shade.set_shader_parameter(&"use_sprite", true)
	shade.set_shader_parameter(&"shadow_reach", config.shadow_reach)
	shade.set_shader_parameter(&"shadow_color", config.shadow_color)
	TerrainData.teach(null, shade)
	_shadow = MeshInstance3D.new()
	_shadow.name = "Shadow"
	_shadow.mesh = mesh
	_shadow.material_override = shade
	# L'ombra finisce lontano dalla forma da cui nasce: senza margine Godot la
	# toglierebbe quando la forma esce dallo schermo.
	_shadow.extra_cull_margin = 8.0
	add_child(_shadow)
	show_sprite(texture, height, mirrored)
	set_tint(Color.WHITE)


## Cambia disegno (e altezza): anche nell'ombra, che ha la stessa forma.
func show_sprite(texture: Texture2D, height: float, mirrored: bool) -> void:
	side = height
	(mesh as QuadMesh).size = Vector2(height, height)
	for part: MeshInstance3D in [self, _shadow]:
		var material: ShaderMaterial = part.material_override as ShaderMaterial
		material.set_shader_parameter(&"sprite", texture)
		material.set_shader_parameter(&"flip", mirrored)
	_measure_grip(texture, mirrored)
	pose()


## Un numero dello shader della figura (tinta, lampo, luci...), e quanto vale adesso.
func paint(what: StringName, value: Variant) -> void:
	(material_override as ShaderMaterial).set_shader_parameter(what, value)


func painted(what: StringName) -> Variant:
	return (material_override as ShaderMaterial).get_shader_parameter(what)


## La luce degli effetti attorno a lei.
func take_lights(spots: PackedVector3Array, glows: PackedVector3Array) -> void:
	DuelScenery.pack_lights(spots, glows, _config.light_gain, paint)


## Dove tocca terra, da sinistra a destra (Footing): così l'ombra parte da ogni zampa. Vuoto = dalla riga
## più bassa del disegno, uguale per tutta la figura. lying = dove poggia quando è stesa: cadendo passa
## dall'uno all'altro.
func stand_on(footing: PackedFloat32Array, lying: PackedFloat32Array = PackedFloat32Array()) -> void:
	_standing = footing
	_lying = lying if lying.size() == footing.size() else footing
	_footing_fallen = fallen
	_give_footing(footing if fallen <= 0.0 else _between(fallen))
	_place_footing()


func _between(share: float) -> PackedFloat32Array:
	var footing: PackedFloat32Array = PackedFloat32Array()
	for k: int in _standing.size():
		footing.append(lerpf(_standing[k], _lying[k], share))
	return footing


func _give_footing(footing: PackedFloat32Array) -> void:
	_planted = not footing.is_empty()
	# Un riquadro intero non si può piegare: si taglia in tante fette quanti sono gli appoggi.
	(mesh as QuadMesh).subdivide_width = maxi(footing.size() - 2, 0)
	(mesh as QuadMesh).subdivide_depth = maxi(footing.size() - 2, 0)
	for shade: ShaderMaterial in _shades():
		shade.set_shader_parameter(&"footings", footing.size())
		if _planted:
			shade.set_shader_parameter(&"footing", footing)
			shade.set_shader_parameter(&"footing_mean", Footing.mean(footing))
			shade.set_shader_parameter(&"footing_wide", side)


func _shades() -> Array[ShaderMaterial]:
	return [_shadow.material_override as ShaderMaterial]


## Si gira verso la camera.
func face(tilt: float, turn: float) -> void:
	_view = CameraConfig.sprite_basis(tilt, turn)
	var shade: ShaderMaterial = _shadow.material_override as ShaderMaterial
	shade.set_shader_parameter(&"view_tilt", Vector2(sin(deg_to_rad(tilt)), cos(deg_to_rad(tilt))))
	shade.set_shader_parameter(&"view_turn", Vector2(sin(deg_to_rad(turn)), cos(deg_to_rad(turn))))
	pose()


func _process(delta: float) -> void:
	advance(delta)


func advance(delta: float) -> void:
	_breath += delta * speed * drag * lerpf(1.0, _config.tired_pace, tired)
	_feel(delta * speed * drag)
	poised = lerpf(poised, _poised_wanted, 1.0 - exp(-delta * speed * 3.0 / maxf(_config.ready_seconds, 0.01)))
	_poised_time += delta
	pose()


## Mette la figura nella posa di adesso.
func pose() -> void:
	# Il respiro: più alta e un filo più stretta, poi il contrario. Chi è a terra no.
	var breath: float = lerpf(_config.breath_amount, _config.tired_breath, tired) * (1.0 - fallen) * rest_squash.y * sin(_breath * TAU / maxf(_config.breath_seconds, 0.1))
	# Gli umori valgono per chi è in piedi e fuori da terra.
	var able: float = (1.0 - fallen) * (1.0 - depth)
	var mood: Vector4 = _mood() * able
	var step: Vector3 = _mood_step() * able
	var shape: Vector2 = _mood_shape(able) * Vector2.ONE.lerp(_config.alarm_shape, rush_effort)
	var size: Vector2 = squash * swell * crush * squeezed * rest_squash * shape * Vector2(1.0 - breath * 0.5, 1.0 + breath)
	var leaning: Basis = _view * Basis(Vector3.BACK, deg_to_rad(lean + bend + rest_bend * able + mood.z + _config.alarm_lean * rush_effort))
	var standing: Vector3 = leaning.y * (side * 0.5 * size.y)
	var lying: Vector3 = _view.y * (side * (0.5 - fall_drop))
	var turned: Basis = leaning * Basis(Vector3.BACK, deg_to_rad(fall_degrees * fallen))
	transform = Transform3D(turned.scaled_local(Vector3(size.x, size.y, 1.0)),
			feet + rush + knock + step + standing.lerp(lying, fallen) + Vector3.UP * (lift + _hovering() + mood.y * side) - _view.y * (side * depth) + _view.x * jolt)
	transform = in_hand(transform, transform * Vector3(_hold_at.x * side, _hold_at.y * side, 0.0))
	_place_footing()


# L'ombra segue la figura dove va, e chi cade cambia appoggi.
func _place_footing() -> void:
	if not _planted:
		return
	if fallen != _footing_fallen:
		_footing_fallen = fallen
		_give_footing(_between(fallen))
	for shade: ShaderMaterial in _shades():
		shade.set_shader_parameter(&"footing_at", feet + knock + Vector3(rush.x, 0.0, rush.z))
		shade.set_shader_parameter(&"footing_share", 1.0 - depth)


## Portata dalla mano che la tiene: una posa e il punto in cui è tenuta, tanto quanto dice held_share.
func in_hand(posed: Transform3D, point: Vector3) -> Transform3D:
	if held_share <= 0.0:
		return posed
	var turn: Basis = Basis(Quaternion.IDENTITY.slerp(held.basis.get_rotation_quaternion(), held_share))
	return Transform3D(turn, point.lerp(held.origin, held_share) + Vector3.UP * held_hop - turn * point) * posed


## Dove la si afferra, al suo posto, nel mondo.
func grip_point() -> Vector3:
	return middle() + _view.x * (_hold_at.x * side) + _view.y * (_hold_at.y * side)


## Quanto è larga dove la si afferra, in unità.
func grip_width() -> float:
	return _hold_wide * side


# Il punto in cui la si afferra: un po' sotto il mezzo del disegno, così il muso resta fuori dalla mano.
# Si guarda quanto è largo il corpo lì, senza code e ciuffi.
func _measure_grip(texture: Texture2D, mirrored: bool) -> void:
	_hold_at = Vector2.ZERO
	_hold_wide = 0.7
	var image: Image = texture.get_image() if texture != null else null
	if image == null or image.is_empty():
		return
	if image.is_compressed():
		image.decompress()
	var box: Rect2i = image.get_used_rect()
	var middle_row: float = box.position.y + box.size.y * (1.0 - _config.grab_height)
	var half: int = maxi(roundi(box.size.y * _config.grab_band), 1)
	var rows: Array = range(maxi(roundi(middle_row) - half, 0), mini(roundi(middle_row) + half, image.get_height()), 3)
	var left: float = INF
	var right: float = 0.0
	for x: int in range(box.position.x, box.end.x, 2):
		var full: int = 0
		for y: int in rows:
			full += int(image.get_pixel(x, y).a > 0.4)
		if full >= rows.size() * 0.45:
			left = minf(left, x)
			right = maxf(right, x)
	if right <= left:
		return
	_hold_wide = (right - left) / image.get_width()
	_hold_at = Vector2(((left + right) * 0.5 / image.get_width() - 0.5) * (-1.0 if mirrored else 1.0), 0.5 - middle_row / image.get_height())


## Il centro della figura quando è al suo posto: lì vanno anelli e scoppi.
func middle() -> Vector3:
	return home + rush + _view.y * (side * 0.5 * rest_squash.y)


# Sospesa, ondeggia piano: due respiri per ogni su e giù. A terra non più.
func _hovering() -> float:
	return hover * (1.0 - fallen) * (1.0 + HOVER_SWAY * sin(_breath * PI / maxf(_config.breath_seconds, 0.1)))


## In cima alla figura, al suo posto.
func top() -> Vector3:
	return home + rush + _view.y * (side * rest_squash.y)


# --- Umori ---

## Fa un gesto guardando verso way (sul terreno), con questa forza. Se ne stava
## facendo un altro, ci passa piano.
func play(gesture: DuelGesture, way: Vector3, strength: float = 1.0) -> void:
	calm(_config.gesture_blend)
	_gesture = gesture
	_gesture_time = 0.0
	_gesture_way = way
	_gesture_strength = strength


## Il gesto finisce qui: torna com'era in seconds secondi.
func calm(seconds: float) -> void:
	if _gesture != null:
		_left_over = _gesture.sample(_gesture_time) * _gesture_strength
		_left_way = _gesture_way
		_left = 1.0
		_left_seconds = maxf(seconds, 0.01)
	_gesture = null


## Per le prove: il gesto in corso (null = nessuno).
func gesture() -> DuelGesture:
	return _gesture


## Quanto è staccata da terra per un gesto.
func hop_height() -> float:
	return maxf(_mood().y, 0.0) * side


## Sta curva e respira a fatica quanto amount (0 = no).
func tire(amount: float) -> void:
	_tired_wanted = amount


func is_tired() -> bool:
	return _tired_wanted > 0.0


## Si ritrae quanto amount, e resta così finché non le si dice 0.
func cower(amount: float) -> void:
	_wary_wanted = amount


## Si tende in avanti quanto amount, e resta così finché non le si dice 0.
func brace(amount: float) -> void:
	_poised_wanted = amount


# Chi è pronto a scattare non si ritrae.
func _fear() -> float:
	return wary * (1.0 - minf(poised, 1.0))


func _feel(delta: float) -> void:
	tired = move_toward(tired, _tired_wanted, delta / maxf(_config.tired_seconds, 0.01))
	wary = lerpf(wary, _wary_wanted, 1.0 - exp(-delta * 3.0 / maxf(_config.wary_seconds, 0.01)))
	_left = maxf(_left - delta / _left_seconds, 0.0)
	if _gesture != null:
		_gesture_time += delta
		if _gesture_time >= _gesture.seconds():
			_gesture = null


# La posa in più: x non si usa, y = da terra, z = gradi sullo schermo, w = allungo.
func _mood() -> Vector4:
	var facing: float = _side_of(_config.line())
	var out: Vector4 = Vector4(0.0, 0.0, (_config.tired_bend * tired - _config.wary_bend * _fear() + _config.ready_bend * poised) * facing, 0.0)
	if _gesture != null:
		out += _turned(_gesture.sample(_gesture_time) * _gesture_strength, _gesture_way)
	if _left > 0.0:
		out += _turned(_left_over * _left, _left_way)
	return out


# Che forma le danno: curva se è stanca, bassa se ha paura o sta per scattare. able = quanto valgono.
func _mood_shape(able: float) -> Vector2:
	var tall: float = _mood().w * able
	return Vector2.ONE.lerp(_config.tired_shape, tired * able) * Vector2.ONE.lerp(_config.wary_shape, _fear() * able) \
			* Vector2.ONE.lerp(_config.ready_shape, poised * able) * Vector2(1.0 - tall * 0.5, 1.0 + tall)


# Dove la portano gli umori, sul terreno, e il tremito.
func _mood_step() -> Vector3:
	var out: Vector3 = _config.line() * (_config.ready_step * poised - _config.wary_step * _fear())
	out += _view.x * sin(_poised_time * _config.tremble_speed) * _config.ready_tremble * poised * side
	if _gesture != null:
		out += _gesture_way * _gesture.sample(_gesture_time).x * _gesture_strength * side
		var share: float = _gesture_time / maxf(_gesture.seconds(), 0.01)
		out += _view.x * sin(_gesture_time * _config.tremble_speed) * _gesture.tremble * _gesture_strength * side * sin(PI * share)
	if _left > 0.0:
		out += _left_way * _left_over.x * _left * side
	return out


func _turned(posed: Vector4, way: Vector3) -> Vector4:
	return Vector4(posed.x, posed.y, posed.z * _side_of(way), posed.w)


# Da che parte ci si piega sullo schermo per piegarsi verso way.
func _side_of(way: Vector3) -> float:
	return -1.0 if way.dot(_view.x) >= 0.0 else 1.0


# --- Movimenti ---

## Subito al suo posto, ferma e dritta.
func snap_home() -> void:
	_start().kill()
	feet = home
	lift = 0.0
	knock = Vector3.ZERO
	pose()


## Un salto fino al suo posto (home), alto height.
func hop_home(height: float, seconds: float) -> void:
	var from: Vector3 = feet
	var from_lift: float = lift
	var motion: Tween = _start()
	motion.tween_method(func(share: float) -> void:
		feet = from.lerp(home, smoothstep(0.0, 1.0, share))
		lift = from_lift * (1.0 - share) + height * 4.0 * share * (1.0 - share)
		var stretch: float = sin(PI * share)
		squash = Vector2(1.0 - 0.08 * stretch, 1.0 + 0.1 * stretch), 0.0, 1.0, seconds)
	_land(motion)


## Striscia fino al suo posto (chi è steso non salta).
func slide_home(seconds: float) -> void:
	var from: Vector3 = feet
	_start().tween_method(func(share: float) -> void: feet = from.lerp(home, share), 0.0, 1.0, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)


## Carica, scatta fino a reach, colpisce e torna al suo posto.
func strike(reach: Vector3, charge: float, dash: float, back: float) -> void:
	var from: Vector3 = feet
	var away: Vector3 = (from - reach).normalized() * _config.wind_up if charge > 0.0 else Vector3.ZERO
	var bent: float = _config.wind_up_lean if charge > 0.0 else 0.0
	var motion: Tween = _start()
	_wind_up(motion, away, charge)
	motion.tween_method(func(share: float) -> void:
		feet = (from + away).lerp(reach, share)
		lift = 0.0
		var rush: float = sin(PI * minf(share * 1.25, 1.0))
		lean = lerpf(bent, -_config.rush_lean, minf(share * 2.0, 1.0))
		squash = Vector2.ONE.lerp(_config.rush_stretch, rush), 0.0, 1.0, dash).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_go_back(motion, reach, back)


## Carica, vola fino a reach passando a height da terra, gli cade addosso e
## torna al suo posto con un balzo.
func leap(reach: Vector3, charge: float, flight: float, height: float, back: float) -> void:
	var from: Vector3 = feet
	var motion: Tween = _start()
	_wind_up(motion, Vector3.ZERO, charge)
	motion.tween_method(func(share: float) -> void:
		feet = from.lerp(reach, share)
		# Sale in fretta, resta un attimo in cima e viene giù di colpo.
		lift = height * 4.0 * pow(share, 0.8) * (1.0 - pow(share, 1.6)) / 1.7
		lean = lerpf(_config.wind_up_lean, -_config.rush_lean * 1.6, share)
		var rush: float = absf(share * 2.0 - 1.0)
		squash = Vector2.ONE.lerp(Vector2(_config.rush_stretch.y, _config.rush_stretch.x), rush), 0.0, 1.0, flight)
	_go_back(motion, reach, back)


## Si raccoglie, si slancia in avanti di toward mentre lancia il colpo, e torna.
func cast(toward: Vector3, charge: float, back: float) -> void:
	var from: Vector3 = feet
	var away: Vector3 = -toward * 0.5
	var motion: Tween = _start()
	_wind_up(motion, away, charge)
	motion.tween_method(func(share: float) -> void:
		feet = (from + away).lerp(from + toward, share)
		lean = lerpf(_config.wind_up_lean, -_config.rush_lean, share)
		squash = Vector2.ONE.lerp(_config.rush_stretch, sin(PI * share)), 0.0, 1.0, _config.cast_seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_go_back(motion, from + toward, back, 0.0)


## Posa qualcosa a terra: per un'immagine intera è lo stesso slancio di chi lancia.
func place(toward: Vector3, charge: float, back: float) -> void:
	cast(toward, charge, back)


## Alza lo sguardo e si allunga verso il cielo, resta così per hold secondi e torna.
func look_up(charge: float, hold: float) -> void:
	var motion: Tween = _start()
	motion.tween_method(func(share: float) -> void:
		lean = _config.look_up_lean * share
		squash = Vector2.ONE.lerp(Vector2(_config.rush_stretch.y, _config.rush_stretch.x), share), 0.0, 1.0, charge).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_come_back(motion, charge)
	motion.tween_interval(hold)
	motion.tween_method(func(share: float) -> void:
		lean = _config.look_up_lean * (1.0 - share)
		squash = Vector2(_config.rush_stretch.y, _config.rush_stretch.x).lerp(Vector2.ONE, share), 0.0, 1.0, _config.cast_seconds * 2.0)


## Un passo di lato e ritorno (una schivata, il boss che si fa avanti).
func lunge(offset: Vector3, out: float, back: float) -> void:
	var from: Vector3 = feet
	var motion: Tween = _start()
	motion.tween_method(func(share: float) -> void: feet = from.lerp(home + offset, share), 0.0, 1.0, out).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	motion.tween_method(func(share: float) -> void: feet = (home + offset).lerp(home, share), 0.0, 1.0, back).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)


## Si raccoglie prima di una mossa di sostegno, resta così per hold secondi e
## si distende.
func gather(seconds: float, hold: float) -> void:
	var motion: Tween = _start()
	motion.tween_method(func(share: float) -> void: squash = Vector2(1.0 + 0.12 * share, 1.0 - 0.16 * share), 0.0, 1.0, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_come_back(motion, seconds)
	motion.tween_interval(hold)
	motion.tween_method(func(share: float) -> void: squash = Vector2(1.12, 0.84).lerp(Vector2.ONE, share), 0.0, 1.0, _config.cast_seconds * 2.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Si alza in tutta la sua altezza e resta così (il boss che si prepara), poi
## lunge o hop_home lo riportano alla sua forma.
func rear_up(seconds: float) -> void:
	var motion: Tween = _start()
	motion.tween_method(func(share: float) -> void:
		squash = Vector2(1.0 - 0.07 * share, 1.0 + 0.12 * share)
		lean = -3.0 * share, 0.0, 1.0, seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_come_back(motion, seconds)


## Si gonfia per un attimo (la parata), senza fermare quello che stava facendo.
func bounce() -> void:
	var motion: Tween = _run()
	motion.tween_property(self, ^"swell", Vector2(1.25, 0.85), 0.05)
	motion.tween_property(self, ^"swell", Vector2.ONE, 0.15)


## Sobbalza sul posto: la terra ha tremato.
func jounce(height: float, seconds: float) -> void:
	var from: float = lift
	_run().tween_method(func(share: float) -> void: lift = from * (1.0 - share) + height * 4.0 * share * (1.0 - share), 0.0, 1.0, seconds)


## Cambia la forma a riposo: il boss che va a terra, si rialza o svanisce.
func settle(shape: Vector2, seconds: float) -> void:
	_run().tween_property(self, ^"rest_squash", shape, seconds).set_trans(Tween.TRANS_BACK if shape.y > 0.2 else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT if shape.y > 0.2 else Tween.EASE_IN)


## Resta piegata di tanti gradi (0 = dritta).
func stoop(degrees: float, seconds: float) -> void:
	_run().tween_property(self, ^"rest_bend", degrees, seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func fall() -> void:
	var from: Vector3 = feet
	var from_lift: float = lift
	_start().tween_method(func(share: float) -> void:
		feet = from.lerp(home, share)
		lift = from_lift * (1.0 - share), 0.0, 1.0, fall_seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_change_state(^"fallen", 1.0, fall_seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func rise() -> void:
	_come_back(_start(), 0.3)
	_change_state(^"fallen", 0.0, 0.3)


## Va sottoterra (e sparisce) o ne esce.
func dig(under: bool) -> void:
	if not under:
		visible = true
	_come_back(_start(), 0.25)
	_change_state(^"depth", 1.0 if under else 0.0, 0.25)
	if under:
		(_states[^"depth"] as Tween).tween_property(self, ^"visible", false, 0.0)


## Si dissolve in polvere di luce (il boss vinto, shader duel_boss), con l'ombra.
func dissolve(seconds: float) -> void:
	var shade: ShaderMaterial = _shadow.material_override as ShaderMaterial
	var color: Color = _config.shadow_color
	_run().tween_method(func(share: float) -> void:
		paint(&"dissolve", share)
		shade.set_shader_parameter(&"shadow_color", Color(color, color.a * (1.0 - share))), 0.0, 1.0, seconds)


## Un sobbalzo di lato (colpo preso), senza fermare quello che stava facendo.
func shake(amount: float, delay: float) -> void:
	var motion: Tween = _run()
	motion.tween_interval(delay)
	motion.tween_method(func(share: float) -> void: jolt = amount * (1.0 - share) * sin(share * _config.jolt_beats * TAU), 0.0, 1.0, _config.jolt_seconds)


## Si dibatte nella mano che la tiene.
func struggle() -> void:
	shake(side * 0.05, 0.0)


## Lasciata andare: torna al suo posto in seconds secondi, saltando alto hop volte il suo lato.
func let_down(seconds: float, hop: float) -> void:
	var from: float = held_share
	var tight: Vector2 = squeezed
	_run().tween_method(func(share: float) -> void:
		held_share = from * (1.0 - smoothstep(0.0, 1.0, share))
		held_hop = side * hop * 4.0 * share * (1.0 - share)
		squeezed = tight.lerp(Vector2.ONE, share), 0.0, 1.0, seconds)


## Il contraccolpo: la spinta del colpo preso, e ritorno. Si somma a quello che
## stava facendo.
func recoil(push: Vector3, delay: float = 0.0) -> void:
	if _recoiling != null and _recoiling.is_valid():
		_recoiling.kill()
	bend = 0.0
	crush = Vector2.ONE
	_recoiling = _run()
	_recoiling.tween_interval(delay)
	_recoiling.tween_property(self, ^"knock", push, 0.04).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_recoiling.tween_property(self, ^"knock", Vector3.ZERO, _config.recoil_seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)


## Incassa un colpo disegnato per lei: si sposta, si piega e si deforma come dice
## la reazione, poi torna com'era. Si somma a quello che stava facendo; un colpo
## nuovo riparte da dove l'aveva lasciata quello di prima.
func react(how: DuelReaction, push: Vector3, strength: float = 1.0, side_way: float = 1.0) -> void:
	if _recoiling != null and _recoiling.is_valid():
		_recoiling.kill()
	shake(how.shake * strength, 0.0)
	var from: Array = [knock, bend, crush]
	var goal: Array = [push * how.step * strength, how.bend * strength * side_way, Vector2.ONE.lerp(how.crush, strength)]
	_recoiling = _run()
	_recoiling.tween_method(func(share: float) -> void:
		knock = (from[0] as Vector3).lerp(goal[0], share)
		bend = lerpf(from[1], goal[1], share)
		crush = (from[2] as Vector2).lerp(goal[2], share), 0.0, 1.0, how.hit_seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_recoiling.tween_method(func(share: float) -> void:
		knock = (goal[0] as Vector3) * (1.0 - share)
		bend = (goal[1] as float) * (1.0 - share)
		crush = (goal[2] as Vector2).lerp(Vector2.ONE, share), 0.0, 1.0, how.back_seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)


## Un lampo di colore, poi torna com'era (hold = quanto ci resta).
func flash(delay: float, color: Color = FLASH, hold: float = 0.0) -> void:
	paint(&"flash_color", Vector3(color.r, color.g, color.b))
	var light_up: Callable = func(amount: float) -> void: paint(&"flash", amount)
	var motion: Tween = _run()
	motion.tween_interval(delay)
	motion.tween_method(light_up, 0.0, 0.85 * _config.flash_strength, 0.03)
	if hold > 0.0:
		motion.tween_interval(hold)
	motion.tween_method(light_up, 0.85 * _config.flash_strength, 0.0, 0.2)


## Sparisce o torna in seconds secondi, senza fermare quello che stava facendo.
func appear(on: bool, seconds: float) -> void:
	var goal: float = 1.0 if on else 0.0
	if goal == _shown_wanted:
		return
	_shown_wanted = goal
	if _appearing != null and _appearing.is_valid():
		_appearing.kill()
	if seconds <= 0.0 or not is_inside_tree():
		shown = goal
		return
	_appearing = _run()
	_appearing.tween_property(self, ^"shown", goal, seconds)


## Vero se si vede, o sta tornando.
func is_present() -> bool:
	return _shown_wanted > 0.5


## La tinta della figura, subito o in seconds secondi.
func set_tint(tint: Color, seconds: float = 0.0) -> void:
	if _dimming != null and _dimming.is_valid():
		_dimming.kill()
	if seconds <= 0.0 or not is_inside_tree():
		_show_tint(tint)
		return
	_dimming = _run()
	_dimming.tween_method(_show_tint, _tint, tint, seconds)


func _show_tint(tint: Color) -> void:
	_tint = tint
	paint(&"tint", tint)


# La carica: arretra di away, si piega e si schiaccia.
func _wind_up(motion: Tween, away: Vector3, seconds: float) -> void:
	if seconds <= 0.0:
		return
	var from: Vector3 = feet
	var from_lift: float = lift
	motion.tween_method(func(share: float) -> void:
		feet = from + away * share
		lift = from_lift * (1.0 - share)
		lean = _config.wind_up_lean * share
		squash = Vector2.ONE.lerp(_config.wind_up_squash, share), 0.0, 1.0, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


# Dopo il colpo: un istante fermo, poi al suo posto con un balzo.
func _go_back(motion: Tween, from: Vector3, seconds: float, height: float = -1.0) -> void:
	var top: float = _config.back_hop if height < 0.0 else height
	motion.tween_method(func(share: float) -> void:
		lift = 0.0
		lean = -_config.rush_lean * (1.0 - share)
		squash = _config.land_squash.lerp(Vector2.ONE, share), 0.0, 1.0, _contact())
	motion.tween_method(func(share: float) -> void:
		feet = from.lerp(home, smoothstep(0.0, 1.0, share))
		lift = top * 4.0 * share * (1.0 - share)
		lean = 0.0
		squash = Vector2.ONE, 0.0, 1.0, seconds)
	_land(motion)


# Quanto resta fermo sul colpo prima di tornare.
func _contact() -> float:
	return _config.contact_seconds


# Un movimento nuovo al posto di quello in corso.
func _start() -> Tween:
	if _motion != null and _motion.is_valid():
		_motion.kill()
	lean = 0.0
	squash = Vector2.ONE
	_motion = _run()
	return _motion


# In piedi o stesa, sopra o sotto terra: va fino in fondo anche se intanto
# comincia un altro movimento (la talpa esce e colpisce nello stesso istante).
func _change_state(what: NodePath, value: float, seconds: float) -> PropertyTweener:
	if _states.has(what) and (_states[what] as Tween).is_valid():
		(_states[what] as Tween).kill()
	_states[what] = _run()
	return (_states[what] as Tween).tween_property(self, what, value, seconds)


# Intanto torna al suo posto, se il movimento di prima l'aveva lasciata lontana.
func _come_back(motion: Tween, seconds: float) -> void:
	motion.parallel().tween_property(self, ^"feet", home, seconds)
	motion.parallel().tween_property(self, ^"lift", 0.0, seconds)


func _run() -> Tween:
	_tweens = _tweens.filter(func(old: Tween) -> bool: return old.is_valid())
	var tween: Tween = create_tween()
	tween.set_speed_scale(speed)
	_tweens.append(tween)
	return tween


func _land(motion: Tween) -> void:
	motion.tween_method(func(share: float) -> void: squash = _config.land_squash.lerp(Vector2.ONE, share), 0.0, 1.0, _config.land_seconds)
