class_name DuelBoss
extends DuelFigure
## Il boss nel duello: una figura come le altre, che in più sa dove ha gli occhi e fa le cose che fa
## solo lui (va a terra, ruggisce, si infuria, finisce). Questa è la creatura corrotta, uno sprite
## passato nello shader dei nemici; chi ha un corpo in 3D è un DuelBossBody. Il regista (DuelStage)
## gli chiede le cose così, senza sapere di quale dei due si tratta.

## Senza lo shader della corruzione resta tinto di viola.
const PLAIN_TINT: Color = Color(0.62, 0.42, 0.9)
## A terra: più largo e schiacciato.
const DOWNED_SHAPE: Vector2 = Vector2(1.15, 0.45)
## Quanto resta libero attorno a ogni occhio di chi non li ha in alto.
const EYES_ROOM: float = 0.04

var _data: BossData
var _corruption: CorruptionConfig
## A metà fra i suoi occhi, e ognuno (z = quanto è grande), da 0 a 1 nel suo riquadro.
var _eyes_at: Vector2 = Vector2(0.5, 0.25)
var _eye_spots: PackedVector3Array = PackedVector3Array()
var _eyes: Tween


## Il boss giusto per questi dati, da aggiungere alla scena e poi vestire con dress.
static func of(boss: BossData) -> DuelBoss:
	return DuelBossBody.new() if boss.shown_body() != null else DuelBoss.new()


## Lo mette al suo posto. shader vuoto = senza corruzione.
func dress(boss: BossData, corruption: CorruptionConfig, shader: Shader, config: DuelStageConfig) -> void:
	_data = boss
	_corruption = corruption
	var texture: Texture2D = boss.monster.sprite_at(boss.stage - 1)
	var right: bool = _drawn_right(boss.monster, boss.stage - 1)
	setup(texture, boss.sprite_size, config.boss_at, right, config)
	fly_to(boss.hover, 0.0)
	set_tint(PLAIN_TINT)
	if corruption != null and shader != null and texture != null:
		_corrupt(texture, right, shader)


# Passa nello shader della corruzione dei nemici, con la maschera dei suoi occhi (sempre rossi).
func _corrupt(texture: Texture2D, faces_right: bool, shader: Shader) -> void:
	var image: Image = texture.get_image()
	image.generate_mipmaps()
	var stack: Texture2DArray = Texture2DArray.new()
	stack.create_from_images([image])
	var eyes: Texture2DArray = Texture2DArray.new()
	eyes.create_from_images([_corruption.eye_mask(texture)])
	_eyes_at = _corruption.eyes_middle(texture, faces_right)
	_eye_spots = _corruption.eyes.eyes_for(texture).duplicate() if _corruption.eyes != null else PackedVector3Array()
	for i: int in _eye_spots.size():
		if faces_right:
			_eye_spots[i].x = 1.0 - _eye_spots[i].x
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter(&"sprites", stack)
	material.set_shader_parameter(&"eye_masks", eyes)
	# Il boss guarda a sinistra, verso la squadra: specchiato se il disegno guarda a destra.
	material.set_shader_parameter(&"mirrored", -1.0 if faces_right else 1.0)
	material.set_shader_parameter(&"flash", 0.0)
	material.set_shader_parameter(&"dissolve", 0.0)
	material.set_shader_parameter(&"anim_time", 0.0)
	material.set_shader_parameter(&"front_shape", _data.front_shape)
	_corruption.apply(material)
	material_override = material


func _drawn_right(monster: MonsterData, stage: int) -> bool:
	if monster.stages.is_empty():
		return monster.sprite_faces_right
	return monster.stages[clampi(stage, 0, monster.stages.size() - 1)].sprite_faces_right


# --- Gli occhi ---

## Quanto brillano, in volte la loro luce di sempre.
func light_eyes(times: float, seconds: float) -> void:
	if _corruption == null:
		return
	if _eyes != null and _eyes.is_valid():
		_eyes.kill()
	var now: float = painted(&"eye_glow")
	_eyes = create_tween()
	_eyes.tween_method(func(glow: float) -> void: paint(&"eye_glow", glow), now, _corruption.eye_glow * times, seconds)


## Dove sono adesso nella scena.
func eyes_point() -> Vector3:
	return position + _view.x * ((_eyes_at.x - 0.5) * side) + _view.y * ((0.5 - _eyes_at.y) * side)


## I pezzi del suo riquadro da non coprire, da 0 a 1. Con gli occhi in alto è la fascia di sopra
## (band); se stanno più in basso (lo Squalo) è un riquadro attorno a ogni occhio, perché la fascia
## prenderebbe mezzo corpo.
func eyes_boxes(band: Rect2) -> Array[Rect2]:
	if _eyes_at.y < 0.35:
		return [band]
	var out: Array[Rect2] = []
	for eye: Vector3 in _corruption.eyes.eyes_for(_data.monster.sprite_at(_data.stage)):
		out.append(Rect2(eye.x, eye.y, 0.0, 0.0).grow(eye.z + EYES_ROOM))
	return out


## Il pezzo di body (il suo corpo in un'inquadratura, con lo zero in basso) dove stanno gli occhi.
func eyes_zone(body: Rect2) -> Rect2:
	# Stanno dalla parte della squadra, in alto o in basso secondo la creatura (il corpo è 0,84 del
	# disegno).
	var low: float = clampf((0.92 - _eyes_at.y) / 0.84 - 0.2, 0.0, 0.6)
	return Rect2(body.position + body.size * Vector2(0.0, low), body.size * Vector2(0.65, 0.4))


## Dove si vedrebbero gli occhi in quest'inquadratura (parti dello schermo: 0, 0 = in alto a
## sinistra), coi piedi in at, staccato da terra di raised e piegato di degrees gradi verso la
## squadra (in più di com'è già). Di position contano lo spigolo più a sinistra e il più alto. Vuoto
## se sono dietro la camera. screen = quanto è grande lo schermo.
func eyes_seen(shot: DuelShot, at: Vector3, raised: float, degrees: float, screen: Vector2) -> Rect2:
	var view: Basis = shot.view()
	# Con la camera che guarda in su gli sprite restano dritti in piedi.
	var standing: Basis = CameraConfig.sprite_basis(maxf(shot.tilt, 0.0), shot.turn)
	# Sospeso, ondeggia: si conta quando è più in alto.
	var above: Vector3 = Vector3.UP * (raised + _data.hover * (1.0 + _config.hover_sway))
	var out: Rect2 = Rect2()
	var eyes: PackedVector4Array = _eye_places(standing, degrees)
	for k: int in eyes.size():
		var point: Vector3 = at + Vector3(eyes[k].x, eyes[k].y, eyes[k].z) + above
		var depth: float = shot.depth_of(point)
		if depth <= 0.5:
			return Rect2()
		var seen: Vector2 = Vector2((point - shot.eye()).dot(view.x), (point - shot.eye()).dot(view.y)).rotated(-deg_to_rad(shot.roll))
		var half: float = depth * tan(deg_to_rad(shot.fov) * 0.5)
		var on: Vector2 = Vector2(0.5 + 0.5 * seen.x / half * screen.y / screen.x, 0.5 - 0.5 * seen.y / half)
		var wide: float = 0.5 * eyes[k].w / half
		var box: Rect2 = Rect2(on, Vector2.ZERO).grow_individual(wide * screen.y / screen.x, wide, wide * screen.y / screen.x, wide)
		out = box if k == 0 else out.merge(box)
	return out


# Ogni occhio rispetto ai piedi (w = quanto è grande), girato come standing.
func _eye_places(standing: Basis, degrees: float) -> PackedVector4Array:
	var out: PackedVector4Array = PackedVector4Array()
	for eye: Vector3 in _eye_spots:
		var up: Vector2 = (Vector2(eye.x - 0.5, 1.0 - eye.y) * squash * side).rotated(deg_to_rad(degrees + lean))
		var place: Vector3 = standing.x * up.x + standing.y * up.y
		out.append(Vector4(place.x, place.y, place.z, eye.z * side))
	return out


## Quanto del suo riquadro è disegnato davvero, da 0 a 1.
func body_box() -> Rect2:
	var image: Image = _data.monster.sprite_at(_data.stage).get_image()
	return Rect2(Vector2(image.get_used_rect().position) / Vector2(image.get_size()), Vector2(image.get_used_rect().size) / Vector2(image.get_size()))


# --- Quello che fa solo lui ---

## Va a terra o si rialza. at_once = c'era già. Dice per quanti secondi la scena lo deve aspettare,
## oltre al solito.
func go_down(down: bool, at_once: bool) -> float:
	settle(DOWNED_SHAPE if down else Vector2.ONE, 0.01 if at_once else _config.dim_seconds)
	return 0.0


## Dopo quanti secondi tocca terra quando ci va (al rallentatore: slow), e se la scena rallenta.
func touch_down_seconds() -> float:
	return _config.down_fall


func falls_slowly() -> bool:
	return true


## Quanto gli manca per finire di rialzarsi.
func rising_seconds() -> float:
	return 0.0


## Sa già che attacco farà e su chi (at), prima ancora di scattare: quello che fa da qui in poi lo
## annuncia. all = il colpo prende tutti.
func choose(_attack: BossAttackData, _at: Vector3, _all: bool) -> void:
	pass


## Prende la mira su chi sta in at, prima di un attacco.
func prepare(_at: Vector3, seconds: float) -> void:
	rear_up(seconds)


## Attacca chi sta in at: ogni colpo arriva dopo tanti secondi da adesso (impacts), e la sua luce
## parte ahead secondi prima. way = verso chi si butta; all = il colpo prende tutti.
func attack(_attack: BossAttackData, _at: Vector3, way: Vector3, _impacts: PackedFloat32Array, _ahead: float, _all: bool) -> void:
	lunge(way * _config.boss_lunge, _config.lunge_seconds.x, _config.lunge_seconds.y)


## Il colpo in arrivo va a finire in at: qualcuno si è messo in mezzo, o lo devia.
func blow_moves(_at: Vector3) -> void:
	pass


## Vero se l'attacco in corso lo fa col suo corpo: allora niente luce in volo né disegno del colpo,
## si vede la mano che arriva.
func hits_by_hand() -> bool:
	return false


## Prima di attack, se ogni colpo va su un bersaglio diverso: dove cade ognuno. Vuoto = tutti nello
## stesso punto.
func scatter(_spots: PackedVector3Array) -> void:
	pass


## Prima di attack, se il colpo prende tutti: da dove a dove passa la mano. Vuoto = va su uno solo.
func pass_over(_path: PackedVector3Array) -> void:
	pass


## La sua mano è arrivata addosso a figure (alive falso = è appena caduta: non reagisce più).
func hand_lands(_figure: DuelFigure, _alive: bool) -> void:
	pass


## Si muove prima di tutti gli altri: chi ha in mano la segue senza restare indietro.
func moves_first(_on: bool) -> void:
	pass


## Vero se in questo attacco deve ancora colpire.
func strikes_again() -> bool:
	return false


## Vero se l'attacco in corso è la presa.
func seizes() -> bool:
	return false


## Chi afferrerà la presa: si dice prima di attack.
func set_prey(_figure: DuelFigure) -> void:
	pass


## Vero mentre tiene qualcuno in mano; dove lo tiene e quanto lo ha girato (nel mondo), e quanto lo stringe.
func is_holding() -> bool:
	return false


func holding() -> Transform3D:
	return Transform3D.IDENTITY


func grip_shape() -> Vector2:
	return Vector2.ONE


## Dove guarda, in piano.
func face_way() -> Vector3:
	return -_config.line()


## Un colpo è stato fermato prima di arrivare.
func blow_stopped() -> void:
	pass


## Da dove esce la luce del colpo numero hit adesso (INF = dal corpo, come sempre).
func throws_from(_hit: int) -> Vector3:
	return Vector3.INF


## Per quanti secondi, finito l'attacco, resta ancora dov'è.
func recover_seconds() -> float:
	return 0.0


## L'allarme (DuelAlarm) è in questa fase, e lui si sta spostando di speed al secondo.
func alarm_moves(_phase: DuelAlarm.Phase, _speed: float) -> void:
	pass


## Resta piantato a terra dopo l'attacco speciale, o si libera.
func plant(on: bool) -> void:
	settle(_config.planted_shape if on else Vector2.ONE, _config.dim_seconds)
	stoop(_config.planted_bend if on else 0.0, _config.dim_seconds)


## Si sta caricando (attacco speciale in arrivo, "Si carica" piena), o non più.
func charge(_on: bool) -> void:
	pass


## Chiede il suo enigma.
func ask() -> void:
	pass


## Si infuria: dopo quanti secondi arriva il momento forte (0 = subito).
func enrage() -> float:
	return 0.0


## Quanto dura la sua fine; seconds = quanto durerebbe quella di uno sprite.
func ending_seconds(seconds: float) -> float:
	return seconds


## Quando, nella sua fine, qualcosa batte a terra (l'ultimo è il crollo). Vuoto = svanisce e basta.
func ending_beats() -> PackedFloat32Array:
	return PackedFloat32Array()


## È vinto: finisce, in seconds secondi.
func perish(seconds: float) -> void:
	dissolve(seconds)
