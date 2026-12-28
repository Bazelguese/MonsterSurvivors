class_name MeadowGuest
extends RigFigure
## Una creatura nella conca di "Chi ti segue?" (OfferStage), con le sue ossa: arriva dal buio al passo che regge
## la strada, sta al suo posto in ombra con gli occhi accesi, fa un balzo nella luce quando la si guarda, e
## quando non serve più se ne va da dove è venuta. Dove e quando glielo dice OfferStage. Tempo reale.

const NIGHT: Shader = preload("res://shaders/lake_monster.gdshader")
const EYES: int = 6
## Come si ferma: 1 = di colpo, 2 = piano.
const SLOWING: float = 1.6

enum Going { WAITS, WALKS, STAYS, LEAVES, GONE }

var data: MonsterData
var _numbers: OfferStageConfig
var _going: Going = Going.WAITS
var _from: Vector3 = Vector3.ZERO
var _since: float = 0.0
var _seconds: float = 1.0
var _wait: float = 0.0
var _lit: float = 0.0
var _lit_wanted: float = 0.0
var _rises: float = 1.0
var _sunk: float = 0.0
var _turn_right: bool = false
var _cheers: bool = false
# Viene dal buio: si accende solo quando è arrivata, e fa il balzo che le hanno chiesto nel frattempo.
var _is_shy: bool = false
var _then: Vector3 = Vector3.INF
var _eyes: EyeMap


## Pronta, ancora nel buio, in at.
func born(monster: MonsterData, at: Vector2, numbers: OfferStageConfig, eyes: EyeMap, moves: DuelStageConfig) -> void:
	data = monster
	_numbers = numbers
	skin_shader = NIGHT
	monster.prepare_rig(0)
	var picture: Texture2D = monster.sprite_at(0)
	var image: Image = picture.get_image()
	# Sotto le zampe il disegno ha un margine vuoto.
	_sunk = (1.0 - image.get_used_rect().end.y / float(image.get_height()) + numbers.sunk) * numbers.tall
	setup(picture, numbers.tall, _ground(at), false, moves)
	_eyes = eyes
	shown = 0.0


## Già lì, senza strada.
func stand_at(at: Vector2, looks_right: bool) -> void:
	home = _ground(at)
	feet = home
	_turn_right = looks_right
	_going = Going.STAYS
	shown = 1.0


## Cammina fino a at, fra after secondi, in seconds; arrivata guarda da quella parte.
func walk_to(at: Vector2, after: float, seconds: float, looks_right: bool) -> void:
	home = _ground(at)
	_from = feet
	_turn_right = looks_right
	if _from.distance_to(home) < 0.05:
		_arrive()
		return
	_since = 0.0
	_wait = after
	_seconds = seconds
	_rises = shown
	_is_shy = shown < 0.5
	_then = Vector3.INF
	_going = Going.WALKS


## Torna nel buio.
func leave_to(at: Vector2, after: float, seconds: float) -> void:
	walk_to(at, after, seconds, false)
	_cheers = false
	_lit_wanted = 0.0
	_going = Going.LEAVES


## Un balzo fin lì: chi si guarda viene avanti, gli altri tornano in fila.
func hop_to(at: Vector2) -> void:
	if _going == Going.WALKS and _is_shy:
		_then = _ground(at)
		return
	home = _ground(at)
	if _going == Going.STAYS and feet.distance_to(home) > 0.05:
		hop_home(_numbers.hop, _numbers.hop_seconds)
	elif _going == Going.WALKS:
		# Era ancora per strada: ci arriva camminando.
		_seconds = maxf(_seconds, _since + 0.4)


## Quanto è nella luce (0 = un'ombra con gli occhi, 1 = i suoi colori).
func light_up(amount: float) -> void:
	_lit_wanted = amount


## Esulta, appena è arrivata.
func cheer() -> void:
	_cheers = true
	if _going == Going.STAYS:
		_rejoice()


func going() -> Going:
	return _going


func light() -> float:
	return _lit


func advance(delta: float) -> void:
	super(delta)
	if _numbers == null:
		return
	if body == null and data.is_rig_ready(0):
		_put_on_bones()
	_lit = lerpf(_lit, 0.0 if _is_shy else _lit_wanted, 1.0 - exp(-delta * _numbers.light_pace))
	paint(&"lit", _lit)
	if _going == Going.WALKS or _going == Going.LEAVES:
		_walk(delta)


func _walk(delta: float) -> void:
	# Senza ossa resterebbe un disegno che scivola: si aspetta.
	_wait -= delta
	if _wait > 0.0 or body == null or delta <= 0.0:
		return
	_since += delta
	var share: float = minf(_since / _seconds, 1.0)
	var is_leaving: bool = _going == Going.LEAVES
	var gone: float = share * share if is_leaving else 1.0 - pow(1.0 - share, SLOWING)
	var next: Vector3 = _from.lerp(home, gone)
	next.y = _ground(Vector2(next.x, next.z)).y
	var way: float = home.x - _from.x
	if absf(way) > 0.3 and is_mirrored() == (way < 0.0):
		turn_round(way > 0.0)
	var pace: float = feet.distance_to(next) / delta
	feet = next
	var role: String = "gallop" if body.data.roles.has("gallop") else "go"
	if pace < body.ground_speed(move_name(role), side) * 0.45:
		role = "go"
	var clip: StringName = move_name(role)
	if body.clip != clip:
		body.play(clip, 0.16)
	body.pace = clampf(pace / body.ground_speed(clip, side), 0.35, 1.5)
	shown = 1.0 - smoothstep(0.3, 1.0, share) if is_leaving else maxf(shown, lerpf(_rises, 1.0, smoothstep(0.0, 0.45, share)))
	if share >= 1.0:
		if is_leaving:
			_going = Going.GONE
		else:
			_arrive()


func _arrive() -> void:
	_going = Going.STAYS
	_is_shy = false
	if body == null:
		return
	if is_mirrored() != _turn_right:
		turn_round(_turn_right)
	body.pace = 1.0
	body.play(move_name("stand"), REST_BLEND)
	if _cheers:
		_rejoice()
	elif _then != Vector3.INF:
		home = _then
		hop_home(_numbers.hop, _numbers.hop_seconds)
	_then = Vector3.INF


func _rejoice() -> void:
	_cheers = false
	play(_numbers.joy, Vector3.ZERO)


func _put_on_bones() -> void:
	wear(data.rig_at(0), data.sprite_at(0), data.sprite_faces_right != _turn_right)
	var spots: PackedVector4Array = PackedVector4Array()
	for eye: Vector3 in _eyes.eyes_for(data.sprite_at(0)):
		spots.append(Vector4(eye.x, eye.y, eye.z, 0.0))
	spots.resize(EYES)
	paint(&"eyes", spots)
	for pair: Array in [[&"shade_dark", _numbers.shade_dark], [&"shade_light", _numbers.shade_light], [&"night", _numbers.night], [&"rim_color", _numbers.rim]]:
		paint(pair[0], pair[1])
	body.mesh_view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	lie(false, fposmod(home.x * 1.7, 3.0))


func _ground(at: Vector2) -> Vector3:
	return Vector3(at.x, HubGround.floor_at(at.x, at.y) - _sunk, at.y)
