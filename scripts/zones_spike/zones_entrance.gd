class_name ZonesEntrance
extends Node
## Il regista delle scene del boss nella brughiera (docs/superpowers/specs/2026-12-27-ingresso-boss-design.md):
## quando entra (E1), in versione corta quando sbuca alle 20:00 (E3), e quando cade e si passa al duello (E2).
## ZonesGiant le chiede; lui porta telecamera, domatore, mostri, orda e boss di inquadratura in inquadratura, e alla fine glielo dice. Il gioco intanto è fermo: chi si deve muovere
## riceve da qui la velocità (pace_wanted). Saltata o no, lascia tutti negli stessi posti. Parla solo a segnali;
## la luce, la sciarpa e le scritte sono di ZonesEntranceView. Finita la caduta non lascia andare niente: sullo
## schermo resta l'ultima inquadratura, e il duello riparte da lì (DuelGate).

signal staged_changed(active: bool)
## La velocità per chi si vede vivo nella scena (collegato a on_sim_speed_changed).
signal pace_wanted(speed: float)
signal framed(look: Vector3, tilt: float, turn: float, distance: float, lens: float, roll: float)
signal released(turn: float, at_once: bool)
signal tamer_led(at: Vector2, way: Vector2, movement: StringName, speed: float, at_once: bool)
## Il punto che guarda (Vector3.INF = dove lo porta il movimento); at_once = lo sta già guardando.
signal tamer_looked(at: Vector3, at_once: bool)
signal squad_placed(spots: PackedVector2Array, look: Vector2, tint: Color, at_once: bool)
signal crowd_hushed(center: Vector2, hole: float, way: Vector2, lane: float, stares: bool)
signal crowd_unhushed
## Lui è caduto qui, e l'orda vola via; e dopo non c'è più.
signal crowd_swept(center: Vector2)
signal crowd_gone
## Subito prima di boss_acted: verso dove lo farà (INF = verso nessuno), e se si guarda una faccia sola.
signal boss_led(reach: Vector2, one: bool)
signal boss_acted(movement: StringName, from: float, at: Vector2, way: Vector2)
## gone = da quanti secondi la mano sta già calando quando si comincia a guardare.
signal boss_slammed(at: Vector2, seconds: float, hand: String, gone: float)
## La telecamera sta per guardarlo negli occhi, da eye: chi si volta verso chi guarda si volta prima.
signal boss_met(eye: Vector3)
## Gli hanno preso la mano a mezz'aria: finisce qui.
signal boss_parried(at: Vector2)
## Dov'è il mostro che salta, per posto (INF = è tornato a terra).
signal monster_led(place: int, at: Vector3)
## Di quanto è scuro; alpha = quante volte più accesi sono i suoi occhi.
signal boss_tinted(tint: Color)
signal boss_seen(seen: bool)
## Quanto sono accesi i suoi occhi (0-1).
signal boss_eyes_lit(lit: float)
signal music_hushed(active: bool, seconds: float)
signal sound_wanted(sound: SoundData)
signal shaken(amount: float)
## Per ZonesEntranceView: comincia un'inquadratura (moon = verso la luna, dalla telecamera); a che secondo
## ne è; la sciarpa è sparita; il nome; la scena è finita.
signal shot_started(shot: ZonesShot, moon: Vector3, home: Vector2, way: Vector2)
signal shot_moved(seconds: float)
signal name_shown
signal closed(at_once: bool)
## Per ZonesGiant: il boss è qui, si combatte.
signal ended(at: Vector2)
## La scena della caduta è cominciata: il duello è vicino. E finita: si può aprire.
signal fall_started
signal fall_ended

@export var config: ZonesEntranceConfig
## La scena in cui cade.
@export var fall_config: ZonesEntranceConfig
## La scena in cui sbuca alle 20:00, dovunque sia.
@export var rise_config: ZonesEntranceConfig
@export var terrain: TerrainData
## La mappa coi suoi tronchi, se ne ha: chi sbuca fra gli alberi si guarda da dove non lo coprono.
@export var map_shape: MapShape
## Il centro della mappa: la tana si apre da quella parte (come in ZonesConfig).
@export var middle: Vector2 = Vector2.ZERO
## Spento, si passa subito alla fine: per le prove che parlano d'altro.
@export var plays: bool = true

## Un fotogramma lento non fa saltare un pezzo di scena.
const LONGEST_STEP: float = 0.1
## Saltando la caduta, quanto si vede della fine.
const LAST_GLANCE: float = 0.04
## Fuori dalla tana si guarda dalla parte più libera: quante se ne provano, in quanti punti si guarda la
## strada dello sguardo e quanto deve stare sopra la terra, quanto pesano una costruzione in mezzo e un giro intero.
const WAYS: int = 24
const TURN_WEIGHT: float = 0.6
## Chi salta sulla mano: quanto fa arco, e in quanto ricade.
const PARRY_ARC: float = 0.5
## Il disegno sta in piedi sul suo punto: la mano la prende con le zampe davanti, non coi piedi.
const PARRY_LOW: float = 0.9
const PARRY_FALLS: float = 0.5
const SIGHT_FAR: float = 45.0
## Chi gira una scena passa prima di chi ci recita.
const FIRST: int = -10

## La scena che si gioca, e se è la caduta.
var _now: ZonesEntranceConfig
var _falls: bool = false
var _body: BossBodyData
## La caduta è finita ma tutto è ancora fermo lì.
var _holds: bool = false
## È sbucato fuori dalla tana.
var _is_out: bool = false
var _tamer: Vector2 = Vector2.ZERO
## Le costruzioni della brughiera: dove, e quanto sono larghe.
var _solids: PackedVector3Array = PackedVector3Array()
## Quelle, e i tronchi, vicini alla scena che si sta girando.
var _between: PackedVector3Array = PackedVector3Array()
var _home: Vector2 = Vector2.ZERO
## Verso il varco, e a destra guardando di là.
var _way: Vector2 = Vector2.DOWN
var _side: Vector2 = Vector2.RIGHT
var _index: int = -1
var _at: float = 0.0
var _age: float = 0.0
var _pace: float = 1.0
var _done: Dictionary[StringName, bool] = {}
var _tamer_acts: StringName = &""
var _eyes: Vector3 = Vector3.ZERO
## La mano con cui colpisce.
var _palm: Vector3 = Vector3.ZERO
# E dov'era quando un mostro gliel'ha presa.
var _met: Vector3 = Vector3.ZERO
# Chi sta ricadendo (il suo posto, -1 = nessuno), dove arriva, e da quanto cade alla fine della sua inquadratura.
var _faller: int = -1
var _lands: Vector3 = Vector3.ZERO
var _fallen: float = 0.0
## Dov'era davvero la mano (per la prova).
var parried_hand: Vector3 = Vector3.INF


## Prima di tutti gli altri: a uno stacco orda, mostri e boss si mettono già in posa per la telecamera nuova,
## se no per un fotogramma si vedrebbero come stavano per quella di prima (visto da Davide, 2026-12-29).
func _ready() -> void:
	process_priority = FIRST


func _process(delta: float) -> void:
	if not is_playing():
		return
	var shot: ZonesShot = _now.shots[_index]
	_age += minf(delta, LONGEST_STEP)
	_run_at(shot.slow.z if shot.slow.z > 0.0 and _at >= shot.slow.x and _at < shot.slow.y else 1.0)
	_at += minf(delta, LONGEST_STEP) * _pace
	if _at < shot.seconds:
		_follow(shot, false)
		return
	_at -= shot.seconds
	if _index + 1 < _now.shots.size():
		_start_shot(_index + 1)
	else:
		_finish(false)


func _input(event: InputEvent) -> void:
	if not is_playing():
		return
	if event.is_released():
		return
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton:
		# Finché dura nessun tasto arriva al gioco; Invio la salta.
		get_viewport().set_input_as_handled()
		if event.is_action_pressed(&"ui_accept", false, true) and not event.is_action(&"focus") and _age >= _now.skip_from:
			_finish(true)


func is_playing() -> bool:
	return _index >= 0


## A che inquadratura è (per le prove; -1 = non c'è scena).
func shot_index() -> int:
	return _index


# --- Collegamenti -----------------------------------------------------------------------

## Da ZonesDraw: chi c'è nella tana può avere le sue scene.
func on_run_drawn(drawn: ZonesConfig) -> void:
	_body = drawn.boss.body


## Da ZonesGiant: si è scesi, la tana è attorno a center.
func on_entrance_wanted(center: Vector2) -> void:
	_now = entrance_of()
	_falls = false
	_face(center.direction_to(middle))
	_begin(center)


## Da ZonesGiant: il tempo è scaduto e sbuca qui. La scena è attorno al domatore, che gli sta davanti.
func on_rise_wanted(at: Vector2) -> void:
	_now = rise_of()
	_falls = false
	_is_out = true
	var ahead: float = _now.boss_ahead if _now != null else 0.0
	_face(_clearest(_tamer.direction_to(at), func(way: Vector2) -> Vector2: return at - way * ahead))
	_begin(at - _way * ahead)


## Da ZonesGiant: le tacche sono piene, adesso cade.
func on_fall_wanted(center: Vector2) -> void:
	_now = fall_of()
	_falls = true
	_face(_clearest(_way, func(_to: Vector2) -> Vector2: return center) if _is_out else center.direction_to(middle))
	_begin(center)


## Da ZonesMoor: le costruzioni dei luoghi.
func on_solids_built(solids: PackedVector3Array) -> void:
	_solids = solids


func on_tamer_position_changed(at: Vector3) -> void:
	_tamer = Vector2(at.x, at.z)


func _begin(center: Vector2) -> void:
	_home = center
	_age = 0.0
	if not plays or _now == null or _now.shots.is_empty():
		_finish(true)
		return
	if _falls:
		fall_started.emit()
	staged_changed.emit(true)
	_pace = 0.0
	_run_at(1.0)
	music_hushed.emit(true, _now.hush_seconds)
	_at = 0.0
	_start_shot(0)


## Da collegare per ultimo al segnale sim_speed_changed del Tempo: se il gioco si ferma ancora, la scena no.
func on_sim_speed_changed(_sim_speed: float) -> void:
	if is_playing():
		pace_wanted.emit(_pace)


## Dal corpo del boss: una mano ha toccato terra.
func on_planted(strength: float) -> void:
	if not is_playing():
		return
	sound_wanted.emit(_now.slam_sound if strength >= 1.0 else _now.plant_sound if strength > 0.0 else _now.hand_sound)
	if strength > 0.0:
		shaken.emit(_now.shake * strength)
	if _falls:
		if strength >= 1.0:
			crowd_swept.emit(boss_at())
	elif strength >= 1.0 and not _now.music_at_name:
		# Il colpo è il segnale: la musica torna e l'orda parte.
		music_hushed.emit(false, _now.music_back_seconds)


## Dal corpo del boss: dove sono i suoi occhi.
func on_eyes_moved(at: Vector3) -> void:
	_eyes = at


## Dal corpo del boss: dov'è la mano con cui colpisce.
func on_hand_moved(at: Vector3) -> void:
	_palm = at


## La partita è finita, o il duello è partito da solo.
func on_run_ended(_survived: bool, _elapsed: float) -> void:
	if _holds:
		# Il duello non c'era (partita automatica): si vede il riepilogo.
		_holds = false
		_let_go(true)
	_abort()


func on_boss_requested(_elapsed: float) -> void:
	_abort()


## La scena in cui entra chi c'è nella tana: la sua, se ne ha una.
func entrance_of() -> ZonesEntranceConfig:
	return _body.entrance_scene if _body != null and _body.entrance_scene != null else config


## E quella in cui arriva alle 20:00, e quella in cui cade.
func rise_of() -> ZonesEntranceConfig:
	return _body.rise_scene if _body != null and _body.rise_scene != null else rise_config


func fall_of() -> ZonesEntranceConfig:
	return _body.fall_scene if _body != null and _body.fall_scene != null else fall_config


# --- La scena ---------------------------------------------------------------------------

func _start_shot(index: int) -> void:
	_index = index
	_done.clear()
	_tamer_acts = &""
	var shot: ZonesShot = _now.shots[index]
	if shot.crowd_hole > 0.0:
		crowd_hushed.emit(_home, shot.crowd_hole, _way, shot.crowd_lane, false)
	boss_led.emit(_ground(shot.boss_reach) if shot.boss_reach != Vector2.ZERO else Vector2.INF, shot.boss_one)
	if not shot.boss_move.is_empty():
		boss_acted.emit(shot.boss_move, shot.boss_from, _ground(shot.boss_spot) if shot.boss_placed else boss_at(), _boss_way(shot))
	boss_tinted.emit(Color(shot.boss_light, shot.boss_light, shot.boss_light * 1.1, shot.boss_eyes))
	boss_seen.emit(shot.boss_seen)
	if shot.crowd_gone:
		crowd_gone.emit()
	if not shot.monsters.is_empty():
		_place_squad(shot)
	var eye: Vector3 = _first_eye(shot)
	if shot.on_eyes:
		# Voltandosi sposta gli occhi, e la telecamera con loro: in due volte si trovano.
		for n: int in 2:
			boss_met.emit(eye)
			eye = _first_eye(shot)
	shot_started.emit(shot, (_spot(shot.moon_behind) - eye).normalized(), _home, _way)
	_follow(shot, true)


# Dove comincia la telecamera di questa inquadratura.
func _first_eye(shot: ZonesShot) -> Vector3:
	var eye: Vector3 = _seen(shot, shot.look_from) + Basis(Vector3.UP, deg_to_rad(_turn_of(shot.heading.x))) * CameraConfig.eye_offset_for(shot.tilt.x, shot.distance.x)
	if terrain != null:
		eye.y = maxf(eye.y, terrain.height_at(Vector2(eye.x, eye.z)))
	return eye


func _follow(shot: ZonesShot, cut: bool) -> void:
	var share: float = clampf(_at / shot.seconds, 0.0, 1.0)
	_lead_tamer(shot, cut)
	if shot.eyes_shut != Vector2.ZERO:
		boss_eyes_lit.emit(1.0 - smoothstep(shot.eyes_shut.x, shot.eyes_shut.y, _at))
	elif shot.eyes_open != Vector2.ZERO:
		boss_eyes_lit.emit(clampf(inverse_lerp(shot.eyes_open.x, shot.eyes_open.y, _at), 0.0, 1.0))
	share = lerpf(share, smoothstep(0.0, 1.0, share), shot.eased)
	share = pow(share, shot.haste)
	# In mano: due onde lente che non tornano mai insieme.
	var sway: Vector2 = Vector2(sin(_age * 1.7) + 0.5 * sin(_age * 4.1), sin(_age * 2.3 + 1.0) + 0.5 * sin(_age * 3.7)) * shot.sway
	framed.emit(_seen(shot, shot.look_from.lerp(shot.look_to, share)), lerpf(shot.tilt.x, shot.tilt.y, share) + sway.y, _turn_of(lerpf(shot.heading.x, shot.heading.y, share)) + sway.x,
			lerpf(shot.distance.x, shot.distance.y, share), lerpf(shot.lens, shot.lens_to, share) if shot.lens_to > 0.0 else shot.lens, lerpf(shot.roll.x, shot.roll.y, share) + sway.x * 0.6)
	shot_moved.emit(_at)
	if shot.crowd_stares_at >= 0.0 and _at >= shot.crowd_stares_at and _once(&"stare"):
		crowd_hushed.emit(_home, 0.0, _way, 0.0, true)
	if shot.sound != null and _at >= shot.sound_at and _once(&"sound"):
		sound_wanted.emit(shot.sound)
	for k: int in shot.sounds.size():
		if _at >= shot.sounds_at[k] and _once(StringName("sound%d" % k)):
			sound_wanted.emit(shot.sounds[k])
	if shot.scarf_torn_at > 0.0 and _at >= shot.scarf_torn_at and _once(&"scarf"):
		sound_wanted.emit(_now.snatch_sound)
	var takes: float = shot.slam_takes if shot.slam_takes > 0.0 else _now.slam_seconds
	if shot.slam_at > 0.0 and _at >= shot.slam_at - takes and _once(&"slam"):
		boss_slammed.emit(_ground(shot.slam_spot), takes, _now.hand, maxf(takes - shot.slam_at, 0.0))
	if shot.parried_by >= 0:
		_parry(shot)
	elif _faller >= 0:
		_fall_back(_fallen + _at)
	if shot.name_at > 0.0 and _at >= shot.name_at and _once(&"name"):
		name_shown.emit()
		if _now.music_at_name:
			music_hushed.emit(false, _now.music_back_seconds)


# Il mostro stacca, arriva sulla mano dov'è davvero in quell'istante, e ricade.
func _parry(shot: ZonesShot) -> void:
	if _at < shot.parry_when.x:
		return
	var from: Vector3 = _spot(Vector3(shot.monsters[shot.parried_by].x, 0.0, shot.monsters[shot.parried_by].y))
	var lands: Vector3 = _spot(Vector3(shot.parry_lands.x, 0.0, shot.parry_lands.y))
	if _at < shot.parry_when.y:
		var share: float = inverse_lerp(shot.parry_when.x, shot.parry_when.y, _at)
		# Parte verso il punto previsto e arriva dov'è davvero: la mano è così svelta che un fotogramma in più la sposta di un'unità.
		_met = _spot(shot.parry_at).lerp(_palm, pow(share, 4.0)) + Vector3.DOWN * PARRY_LOW
		monster_led.emit(shot.parried_by, from.lerp(_met, share) + Vector3.UP * sin(PI * share) * PARRY_ARC)
		return
	if _once(&"parry"):
		parried_hand = _palm
		_met = _palm + Vector3.DOWN * PARRY_LOW
		boss_parried.emit(_ground(shot.turned_spot))
		sound_wanted.emit(_now.parry_sound)
		shaken.emit(_now.shake * 0.5)
	_faller = shot.parried_by
	_lands = lands
	_fallen = _at - shot.parry_when.y
	_fall_back(_fallen)


# Chi gli ha preso la mano ricade: lo fa anche se intanto si è staccato su un'altra inquadratura.
func _fall_back(gone: float) -> void:
	var falls: float = clampf(gone / PARRY_FALLS, 0.0, 1.0)
	var at: Vector3 = _met.lerp(_lands, falls)
	at.y = maxf(lerpf(_met.y, _lands.y, falls * falls) + sin(PI * falls) * PARRY_ARC, _lands.y)
	monster_led.emit(_faller, at if falls < 1.0 else Vector3.INF)
	if falls >= 1.0:
		_faller = -1


# Verso dove guarda il boss in un'inquadratura.
func _boss_way(shot: ZonesShot) -> Vector2:
	return _way.rotated(deg_to_rad(shot.boss_facing if shot.boss_placed else _now.boss_facing))


# Il rallentatore: vale per tutti quelli che si vedono vivi, e per i secondi dell'inquadratura.
func _run_at(pace: float) -> void:
	if pace != _pace:
		_pace = pace
		pace_wanted.emit(pace)


func _once(what: StringName) -> bool:
	if _done.has(what):
		return false
	_done[what] = true
	return true


func _lead_tamer(shot: ZonesShot, cut: bool) -> void:
	var ends: float = shot.tamer_when.y if shot.tamer_when.y > 0.0 else shot.seconds
	var share: float = clampf((_at - shot.tamer_when.x) / maxf(ends - shot.tamer_when.x, 0.01), 0.0, 1.0)
	var walks: bool = shot.tamer_from != shot.tamer_to and share > 0.0 and share < 1.0 or (cut and shot.tamer_from != shot.tamer_to and shot.tamer_when.x <= 0.0)
	if shot.tamer_darts:
		share = 1.0 - (1.0 - share) * (1.0 - share)
	if walks and not shot.tamer_darts:
		_tamer_acts = TamerModel.WALK
	elif _at >= shot.tamer_move_at or _tamer_acts.is_empty():
		_tamer_acts = shot.tamer_move
	elif _tamer_acts == TamerModel.WALK:
		_tamer_acts = TamerModel.IDLE
	var speed: float = shot.tamer_from.distance_to(shot.tamer_to) / maxf(ends - shot.tamer_when.x, 0.01)
	var turned: float = lerpf(shot.tamer_facing.x, shot.tamer_facing.y, smoothstep(0.0, 1.0, share))
	tamer_led.emit(_ground(shot.tamer_from.lerp(shot.tamer_to, share)), _way.rotated(deg_to_rad(turned)), _tamer_acts, speed, cut)
	var later: bool = shot.tamer_look_then_at > 0.0 and _at >= shot.tamer_look_then_at
	tamer_looked.emit(_watched(shot.tamer_look_then if later else shot.tamer_look, shot.tamer_look_spot), cut)


# Il punto che corrisponde a uno sguardo.
func _watched(look: ZonesShot.Look, at: Vector3) -> Vector3:
	match look:
		ZonesShot.Look.SPOT:
			return _spot(at)
		ZonesShot.Look.BOSS:
			return _eyes
		ZonesShot.Look.HAND:
			return _palm
	return Vector3.INF


func _place_squad(shot: ZonesShot) -> void:
	var spots: PackedVector2Array = PackedVector2Array()
	for spot: Vector2 in shot.monsters:
		spots.append(_ground(spot))
	var tint: Color = Color(shot.monster_light, shot.monster_light, minf(shot.monster_light * 1.13, 1.0))
	var look: Vector2 = _home + _way * shot.look_from.z
	if shot.monsters_look == ZonesShot.Look.TAMER:
		look = _ground(shot.tamer_to)
	elif shot.monsters_look == ZonesShot.Look.BOSS:
		look = boss_at()
	squad_placed.emit(spots, look, tint, shot.monsters_cut)


# La fine, uguale per chi guarda e per chi salta: tutti al posto dell'ultima inquadratura.
func _finish(at_once: bool) -> void:
	if _falls:
		_finish_fall(at_once)
		return
	_index = -1
	if _now == null or _now.shots.is_empty():
		ended.emit(boss_at())
		return
	var last: ZonesShot = _now.shots[-1]
	if at_once:
		tamer_led.emit(_ground(last.tamer_to), _way.rotated(deg_to_rad(last.tamer_facing.y)), TamerModel.IDLE, 0.0, true)
		_place_squad(last)
		var hole: float = 0.0
		for shot: ZonesShot in _now.shots:
			hole = shot.crowd_hole if shot.crowd_hole > 0.0 else hole
		crowd_hushed.emit(_home, hole, _way, 0.0, true)
		boss_acted.emit(BossModel.IDLE, 0.0, boss_at(), _way.rotated(deg_to_rad(_now.boss_facing)))
		music_hushed.emit(false, _now.music_back_seconds)
	boss_tinted.emit(Color.WHITE)
	_let_go(at_once)
	ended.emit(boss_at())


# La fine della caduta: chi salta vede per un attimo l'ultima inquadratura, che è quella da cui riparte il duello.
func _finish_fall(at_once: bool) -> void:
	if at_once and is_playing():
		var last: ZonesShot = _now.shots[-1]
		_at = maxf(_at, last.seconds - LAST_GLANCE) if _index == _now.shots.size() - 1 else last.seconds - LAST_GLANCE
		if _index < _now.shots.size() - 1:
			_start_shot(_now.shots.size() - 1)
		return
	_holds = is_playing()
	_index = -1
	fall_ended.emit()


# La partita è finita sotto la scena: si lascia tutto com'è.
func _abort() -> void:
	if not is_playing():
		return
	_index = -1
	music_hushed.emit(false, _now.music_back_seconds)
	_let_go(true)


func _let_go(at_once: bool) -> void:
	_faller = -1
	monster_led.emit(0, Vector3.INF)
	squad_placed.emit(PackedVector2Array(), Vector2.ZERO, Color.WHITE, false)
	tamer_looked.emit(Vector3.INF, at_once)
	boss_seen.emit(true)
	crowd_unhushed.emit()
	released.emit(_turn_of(_now.leaves_heading), at_once)
	closed.emit(at_once)
	staged_changed.emit(false)


# --- Conti ------------------------------------------------------------------------------

func _face(way: Vector2) -> void:
	_way = way if way != Vector2.ZERO else Vector2.DOWN
	_side = -_way.orthogonal()


# Da che parte girare la scena perché colline e costruzioni non stiano davanti alla telecamera, il più
# vicino possibile a wanted. center_of dice dov'è il centro della scena girata così.
func _clearest(wanted: Vector2, center_of: Callable) -> Vector2:
	var before: Array[Vector2] = [_home, _way]
	var best: Vector2 = wanted
	var least: float = INF
	_between = SightLine.around(center_of.call(wanted), SIGHT_FAR, _solids, terrain, map_shape)
	for n: int in WAYS if _now != null else 0:
		var turned: float = TAU * n / WAYS
		_face(wanted.rotated(turned))
		_home = center_of.call(_way)
		var hidden: float = TURN_WEIGHT * absf(angle_difference(0.0, turned)) / PI
		for shot: ZonesShot in _now.shots:
			hidden += _hidden(shot) if not shot.on_eyes else 0.0
		if hidden < least:
			least = hidden
			best = _way
	_home = before[0]
	_face(before[1])
	return best


# Quanto è coperta un'inquadratura, alla fine della spinta.
func _hidden(shot: ZonesShot) -> float:
	var look: Vector3 = _spot(shot.look_to)
	var eye: Vector3 = look + Basis(Vector3.UP, deg_to_rad(_turn_of(shot.heading.y))) * CameraConfig.eye_offset_for(shot.tilt.y, shot.distance.y)
	return SightLine.hidden(eye, look, terrain, map_shape, _between)

## Dove sta il boss alla fine della scena.
func boss_at() -> Vector2:
	return _home + _way * (_now.boss_ahead if _now != null else 0.0)


# Da "contato dal centro della tana" al mondo.
func _ground(spot: Vector2) -> Vector2:
	return _home + _side * spot.x + _way * spot.y


func _spot(at: Vector3) -> Vector3:
	return TerrainData.ground(terrain, _ground(Vector2(at.x, at.z)), at.y)


# Il punto guardato: contato dal centro della tana, o dai suoi occhi.
func _seen(shot: ZonesShot, at: Vector3) -> Vector3:
	if not shot.on_eyes and not shot.on_hand:
		return _spot(at)
	var flat: Vector2 = _side * at.x + _way * at.z
	return (_palm if shot.on_hand else _eyes) + Vector3(flat.x, at.y, flat.y)


func _turn_of(heading: float) -> float:
	return rad_to_deg(-Vector2.UP.angle_to(_way.rotated(deg_to_rad(heading))))
