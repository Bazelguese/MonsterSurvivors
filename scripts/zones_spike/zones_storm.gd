class_name ZonesStorm
extends Node
## Il temporale della brughiera (docs/PIANO_ZONE.md, prova 3, pezzo D1): le nuvole attraversano
## la mappa in dieci minuti e tornano indietro. Sotto cadono fulmini segnati a terra, e
## l'esperienza vale doppio. Qui anche il Parafulmine nella partita, che manda i suoi fulmini
## dappertutto. I numeri sono in ZonesConfig; chi disegna è ZonesStormView.

## A ogni fotogramma di gioco: dove sono le nuvole, quanto sono larghe, quanto ci sono (0-1).
signal storm_moved(center: Vector2, radius: float, strength: float)
## Il domatore è entrato sotto le nuvole, o ne è uscito.
signal under_changed(active: bool)
## I segni a terra (ZonesTricks.Mark), che ZonesTricks disegna insieme ai suoi.
signal marks_changed(marks: Array)
## Per l'orda: al centro (core) un colpo forte, attorno uno leggero e il segno dell'elemento.
signal bolt_fallen(at: Vector2, core: float, radius: float, damage: float, edge: float, element: TypeData, pass_id: int)
signal tamer_struck(damage: float)
signal strike_shown(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, color: Color, vfx: TechniqueData.Vfx, sheet: VfxSheet)
signal sound_wanted(sound: SoundData)
## Un lampo: 1 = qui, meno = lontano.
signal flashed(strength: float)
## Per quanto vale l'esperienza adesso: temporale e luna rossa non si sommano, vale il maggiore.
signal gain_scaled(factor: float)
signal told(what: String, more: String, color: Color)

@export var config: ZonesConfig
## L'elemento dei fulmini, il loro disegno e i suoni: arriva, cade, tuona lontano, piove.
@export var element: TypeData
@export var sheet: VfxSheet
@export var warning_sound: SoundData
@export var strike_sound: SoundData
@export var far_sound: SoundData
@export var rain_sound: SoundData

const COLOR: Color = Color(0.62, 0.74, 1.0)
const TAMER_RADIUS: float = 0.4
## I pass_id dei luoghi e del gigante sono positivi: qui sotto zero.
const FIRST_PASS: int = -2
## Appena sotto le nuvole il primo fulmine aspetta almeno tanto.
const FIRST_BOLT: float = 2.0
## I tuoni lontani: ogni quanti secondi (da, a), e quanto accendono.
const FAR_EVERY: Vector2 = Vector2(7.0, 14.0)
const FAR_FLASH: float = 0.45
## Il suono della pioggia dura un po' di più: le due copie si sfumano una nell'altra.
const RAIN_EVERY: float = 5.0
## Il bordo è a sbuffi: si esce solo tanto più in là, e l'avviso non torna prima di tanti secondi.
const EDGE: float = 8.0
const TOLD_EVERY: float = 60.0
## In quanti secondi le nuvole compaiono o spariscono del tutto.
const FADE_SECONDS: float = 2.0
## Quanto più grande è il disegno del fulmine del suo cerchio.
const SHEET_SHARE: float = 1.0


## Un fulmine che sta per cadere.
class Bolt:
	var at: Vector2 = Vector2.ZERO
	var left: float = 0.0
	var warning: float = 1.0
	var radius: float = 1.0
	var damage: float = 0.0
	## Colpisce anche il domatore.
	var harms: bool = true
	## È del Parafulmine: a ciel sereno.
	var lucky: bool = false


var _started: bool = false
# Il temporale c'è (chiusi col gigante, o senza strada, no).
var _blowing: bool = false
var _sim_speed: float = 1.0
var _tamer: Vector2 = Vector2.ZERO
var _center: Vector2 = Vector2.INF
var _strength: float = 0.0
var _travelled: float = 0.0
# Dove le ha chiamate l'evento (INF = la loro strada), e fra quanto ci devono essere.
var _called: Vector2 = Vector2.INF
var _arrives: float = 0.0
var _on_path: bool = true
var _under: bool = false
var _bolts: Array[Bolt] = []
var _next: float = 0.0
var _far: float = 0.0
var _rain: float = 0.0
var _drew: bool = false
var _pass: int = FIRST_PASS
var _moon: float = 1.0
var _since_told: float = INF
var _rod: RelicData
var _luck: float = 0.0
# Il gruppo di nemici più fitto attorno al domatore (INF = non ce ne sono).
var _crowd: Vector2 = Vector2.INF
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()


func _process(delta: float) -> void:
	var sim_delta: float = delta * _sim_speed
	if not _started or sim_delta <= 0.0:
		return
	_blow(sim_delta)
	_try_luck(sim_delta)
	_fall(sim_delta)


# --- Collegamenti -----------------------------------------------------------------------

func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn
	_blowing = config.storm_path != Vector4.ZERO
	_center = path_at(0.0) if _blowing else Vector2.INF
	storm_moved.emit(_center, config.storm_radius, 0.0)


func on_squad_chosen(_monsters: Array[MonsterData]) -> void:
	_started = true


func on_run_ended(_survived: bool, _elapsed: float) -> void:
	_stop()


func on_boss_requested(_elapsed: float) -> void:
	_stop()


## Chiusi col gigante: le nuvole restano fuori. Il Parafulmine no.
func on_arena_entered(_index: int) -> void:
	_blowing = false


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


func on_tamer_position_changed(at: Vector3) -> void:
	_tamer = Vector2(at.x, at.z)


## Dall'orda: il gruppo più fitto che si vede.
func on_threat_updated(has_enemies: bool, _nearest: Vector2, _sides: PackedInt32Array, _strongest: Vector2, densest: Vector2) -> void:
	_crowd = densest if has_enemies and densest.is_finite() else Vector2.INF


func on_relics_changed(owned: Array[RelicData]) -> void:
	var had: bool = _rod != null
	_rod = RelicData.find(owned, RelicData.Kind.ROD)
	if _rod != null and not had:
		_luck = _rng.randf_range(config.rod_wait.x, config.rod_wait.y)


## Da ZonesEvents: la luna rossa.
func on_gain_scaled(factor: float) -> void:
	_moon = factor
	_tell_gain()


## Da ZonesEvents: le nuvole corrono in un posto e ci restano; poi tornano sulla loro strada.
func on_storm_called(at: Vector2, seconds: float) -> void:
	_called = at
	_arrives = seconds
	_on_path = false


func on_storm_released() -> void:
	_called = Vector2.INF


# --- Per le prove -------------------------------------------------------------------------

## Dove sono le nuvole dopo tanti secondi di strada: avanti e indietro.
func path_at(travelled: float) -> Vector2:
	var share: float = pingpong(travelled / config.storm_seconds, 1.0)
	return Vector2(config.storm_path.x, config.storm_path.y).lerp(Vector2(config.storm_path.z, config.storm_path.w), share)


func center() -> Vector2:
	return _center


func is_under() -> bool:
	return _under


func bolts() -> Array[Bolt]:
	return _bolts


func debug_place(at: Vector2) -> void:
	_center = at
	_called = at
	_arrives = 0.0
	_on_path = false
	_strength = 1.0


func debug_try_luck() -> void:
	_luck = 0.0


# --- Le nuvole ----------------------------------------------------------------------------

func _blow(sim_delta: float) -> void:
	_strength = move_toward(_strength, 1.0 if _blowing else 0.0, sim_delta / FADE_SECONDS)
	if _center == Vector2.INF:
		return
	if _called != Vector2.INF:
		var step: float = _center.distance_to(_called) * minf(sim_delta / maxf(_arrives, sim_delta), 1.0)
		_center = _center.move_toward(_called, step)
		_arrives = maxf(_arrives - sim_delta, 0.0)
	else:
		_travelled += sim_delta
		var home: Vector2 = path_at(_travelled)
		_center = home if _on_path else _center.move_toward(home, config.storm_back * sim_delta)
		_on_path = _on_path or _center.distance_to(home) < 0.01
	storm_moved.emit(_center, config.storm_radius, _strength)
	_since_told += sim_delta
	var under: bool = _blowing and _center.distance_to(_tamer) < config.storm_radius + (EDGE if _under else 0.0)
	if under != _under:
		_under = under
		under_changed.emit(under)
		_tell_gain()
		if under:
			_next = FIRST_BOLT + _rng.randf_range(0.0, config.bolt_every.x)
			_far = _rng.randf_range(FAR_EVERY.x, FAR_EVERY.y)
			_rain = 0.0
			sound_wanted.emit(far_sound)
		if under and _since_told >= TOLD_EVERY:
			_since_told = 0.0
			told.emit("Sotto il temporale", "Esperienza doppia. I fulmini cercano solo loro" if _rod != null else "Esperienza doppia, ma attento ai cerchi", COLOR)
	if _under:
		_rage(sim_delta)


func _rage(sim_delta: float) -> void:
	_next -= sim_delta
	if _next <= 0.0:
		var planted: bool = _called != Vector2.INF and _arrives <= 0.0
		_next = _rng.randf_range(config.bolt_every.x, config.bolt_every.y) * (config.bolt_hurry if planted else 1.0)
		_aim(_storm_spot(), config.bolt_warning, config.bolt_radius, config.bolt_damage, _rod == null, false)
	_far -= sim_delta
	if _far <= 0.0:
		_far = _rng.randf_range(FAR_EVERY.x, FAR_EVERY.y)
		flashed.emit(FAR_FLASH)
		sound_wanted.emit(far_sound)
	_rain -= sim_delta
	if _rain <= 0.0:
		_rain = RAIN_EVERY
		sound_wanted.emit(rain_sound)


# Uno su tre sul domatore, gli altri attorno; col Parafulmine cercano i nemici.
func _storm_spot() -> Vector2:
	if _rod != null and _crowd != Vector2.INF and _crowd.distance_to(_tamer) <= config.rod_reach:
		return _crowd
	if _rng.randf() < config.bolt_on_tamer:
		return _tamer
	return _tamer + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(config.bolt_near.x, config.bolt_near.y)


# --- I fulmini ----------------------------------------------------------------------------

# Il Parafulmine: l'attesa è lunga e a caso; quando è finita, il primo gruppo vicino.
func _try_luck(sim_delta: float) -> void:
	if _rod == null:
		return
	_luck -= sim_delta
	if _luck > 0.0 or _crowd == Vector2.INF or _crowd.distance_to(_tamer) > config.rod_reach:
		return
	_luck = _rng.randf_range(config.rod_wait.x, config.rod_wait.y)
	_aim(_crowd, config.rod_warning, _rod.radius, _rod.amount, false, true)


func _aim(at: Vector2, warning: float, radius: float, damage: float, harms: bool, lucky: bool) -> void:
	var bolt: Bolt = Bolt.new()
	bolt.at = at
	bolt.left = warning
	bolt.warning = warning
	bolt.radius = radius
	bolt.damage = damage
	bolt.harms = harms
	bolt.lucky = lucky
	_bolts.append(bolt)
	sound_wanted.emit(warning_sound)


func _fall(sim_delta: float) -> void:
	var marks: Array[ZonesTricks.Mark] = []
	for k: int in range(_bolts.size() - 1, -1, -1):
		var bolt: Bolt = _bolts[k]
		bolt.left -= sim_delta
		if bolt.left <= 0.0:
			_bolts.remove_at(k)
			_strike(bolt)
			continue
		var mark: ZonesTricks.Mark = ZonesTricks.Mark.new()
		mark.a = bolt.at
		mark.b = bolt.at
		mark.size = bolt.radius
		mark.share = clampf(1.0 - bolt.left / bolt.warning, 0.0, 1.0)
		mark.harms = bolt.harms
		marks.append(mark)
	if not marks.is_empty() or _drew:
		marks_changed.emit(marks)
	_drew = not marks.is_empty()


func _strike(bolt: Bolt) -> void:
	_pass -= 1
	strike_shown.emit(TechniqueData.Shape.CIRCLE, bolt.at, bolt.at, bolt.radius * SHEET_SHARE, element.color, TechniqueData.Vfx.AUTO, sheet)
	sound_wanted.emit(strike_sound)
	flashed.emit(1.0)
	if bolt.lucky:
		told.emit("Parafulmine!", "Un fulmine a ciel sereno" if not _under else "Un fulmine in più, tutto per loro", _rod.color if _rod != null else COLOR)
	bolt_fallen.emit(bolt.at, config.bolt_core * bolt.radius / config.bolt_radius, bolt.radius, bolt.damage, config.bolt_edge, element, _pass)
	if bolt.harms and bolt.at.distance_to(_tamer) <= bolt.radius + TAMER_RADIUS:
		tamer_struck.emit(config.bolt_tamer)


func _tell_gain() -> void:
	gain_scaled.emit(maxf(_moon, config.storm_gain if _under else 1.0))


func _stop() -> void:
	_started = false
	_blowing = false
	_bolts.clear()
	marks_changed.emit([])
	if _under:
		_under = false
		under_changed.emit(false)
		_tell_gain()
	storm_moved.emit(_center, config.storm_radius, 0.0)
