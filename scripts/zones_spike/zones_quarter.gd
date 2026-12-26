class_name ZonesQuarter
extends Node
## Il quarto di brughiera che cambia (docs/PIANO_EVENTI.md, sezione 5): lo annuncia, dice quando
## il domatore ci entra, e fa correre il fuoco dell'incendio. Fiori, salti del Fulmine, pattuglie
## e premi doppi stanno in chi li fa già (orda, guerra, attività): leggono config.quarter.

## Il domatore è entrato nel quarto (null = ne è uscito).
signal inside_changed(quarter: ZonesQuarterData)
## Il fuoco sta per arrivargli addosso.
signal danger_changed(active: bool)
## Le lingue di fuoco: per il disegno a ogni fotogramma di gioco (null = spente), per l'orda
## quando scottano.
signal flames_moved(fire: ZonesFire)
signal flames_burnt(fire: ZonesFire)
signal tamer_struck(damage: float)
signal monster_struck(monster: int, damage: float, attack_type: TypeData, physical: bool)
signal told(what: String, more: String, color: Color)
signal sound_wanted(sound: SoundData)

@export var config: ZonesConfig
@export var element: TypeData
@export var burn_sound: SoundData
@export var near_sound: SoundData

const FIRST_NEWS: float = 1.0
## Quanto manca, in strada, perché l'avviso si accenda; ogni quanto si sente il fuoco vicino.
const DANGER: float = 7.0
const NEAR_EVERY: float = 4.5
const NEAR_FAR: float = 22.0
## Per non accendere e spegnere la scritta camminando sul bordo.
const EDGE: float = 3.0

var _started: bool = false
var _sim_speed: float = 1.0
var _tamer: Vector2 = Vector2.ZERO
var _monsters: PackedVector2Array = PackedVector2Array()
var _team: PackedInt32Array = PackedInt32Array()
var _under: Dictionary[int, bool] = {}
var _inside: bool = false
var _danger: bool = false
var _was_there: bool = false
var _news_left: float = FIRST_NEWS
var _fire: ZonesFire
var _burn_left: float = 0.0
var _near_left: float = 0.0


func _process(delta: float) -> void:
	var sim_delta: float = delta * _sim_speed
	if not _started or sim_delta <= 0.0 or config.quarter == null:
		return
	if _news_left > 0.0:
		_news_left -= sim_delta
		if _news_left <= 0.0:
			_was_there = config.quarter.has(_tamer)
			_tell("%s %s" % [config.quarter.display_name, config.quarter.side()])
	_watch()
	if _fire != null:
		_run_fire(sim_delta)


func fire() -> ZonesFire:
	return _fire


func is_inside() -> bool:
	return _inside


# --- Collegamenti -----------------------------------------------------------------------

func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn
	if config.quarter != null and config.quarter.kind == ZonesQuarterData.Kind.FIRE:
		_fire = ZonesFire.new(config.quarter, config.fire_depth)
		_burn_left = config.fire_every
		flames_moved.emit(_fire)


func on_squad_chosen(_squad: Array[MonsterData]) -> void:
	_started = true


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


func on_tamer_position_changed(at: Vector3) -> void:
	_tamer = Vector2(at.x, at.z)


func on_monster_positions_changed(positions: PackedVector2Array) -> void:
	_monsters = positions


func on_field_changed(field: PackedInt32Array, _reserve: PackedInt32Array) -> void:
	_team = field


func on_burrow_changed(monster: int, underground: bool, _position: Vector2) -> void:
	if underground:
		_under[monster] = true
	else:
		_under.erase(monster)


func on_run_ended(_survived: bool, _elapsed: float) -> void:
	_stop()


func on_boss_requested(_elapsed: float) -> void:
	_stop()


## Chiusi col gigante: niente fuoco in mezzo.
func on_arena_entered(_index: int) -> void:
	_stop()


# --- Dentro e fuori -----------------------------------------------------------------------

func _watch() -> void:
	var inside: bool = config.quarter.depth(_tamer) > (-EDGE if _inside else 0.0)
	if inside == _inside:
		return
	_inside = inside
	inside_changed.emit(config.quarter if inside else null)
	if inside and not _was_there and _news_left <= 0.0:
		_was_there = true
		_tell(config.quarter.display_name)


func _tell(what: String) -> void:
	var quarter: ZonesQuarterData = config.quarter
	told.emit(what, quarter.hint if quarter.cost.is_empty() else "%s. %s" % [quarter.hint, quarter.cost], quarter.color)


# --- Il fuoco -----------------------------------------------------------------------------

func _run_fire(sim_delta: float) -> void:
	_fire.go(config.fire_speed * sim_delta)
	flames_moved.emit(_fire)
	var far: float = _fire.distance_to(_tamer) if _inside else INF
	var danger: bool = far <= DANGER
	if danger != _danger:
		_danger = danger
		danger_changed.emit(danger)
	_near_left -= sim_delta
	if far < NEAR_FAR and _near_left <= 0.0:
		_near_left = NEAR_EVERY
		sound_wanted.emit(near_sound)
	_burn_left -= sim_delta
	if _burn_left > 0.0:
		return
	_burn_left += config.fire_every
	flames_burnt.emit(_fire)
	# Prima i mostri: se il domatore cade, la partita finisce lì.
	for m: int in _monsters.size():
		if not ReserveSystem.is_out(_team, m) and not _under.has(m) and _fire.burns(_monsters[m]):
			monster_struck.emit(m, config.fire_monster, element, false)
	if _fire.burns(_tamer):
		sound_wanted.emit(burn_sound)
		tamer_struck.emit(config.fire_tamer)


func _stop() -> void:
	_started = false
	if _fire != null:
		_fire = null
		flames_moved.emit(null)
	if _danger:
		_danger = false
		danger_changed.emit(false)
	if _inside:
		_inside = false
		inside_changed.emit(null)
