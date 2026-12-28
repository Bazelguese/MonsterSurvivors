class_name ZonesBard
extends Node3D
## La Bardatura nella partita (docs/superpowers/specs/2026-12-28-bardatura-design.md): la bestia che compare sotto il
## domatore quando sale in sella. Le regole restano in ZonesRide; qui c'è solo cosa si vede. Il mostro è lo spirito: chi
## porta il domatore entra nei finimenti (la Squadra non lo disegna più) e la bestia prende il segno del suo elemento;
## quando esce a fare una mossa restano i finimenti vuoti, che corrono lo stesso.
## La sella passa di qui: quella del mostro disegnato (seat_changed di ZonesRide) si ferma, e al domatore arriva quella
## della bestia. Senza model_scene, o spenta con F5 (debug), si cavalca il disegno come prima.
## Compare e scompare di colpo: la trasformazione è il passo BD4.

## Il dorso del mostro disegnato, quando si cavalca quello; side = 0: a piedi.
signal seat_changed(seat: Transform3D, side: float)
## Il dorso della bestia, a che punto è il galoppo di chi la cavalca (-1 = ferma), e quanto è grande lui.
signal ridden(seat: Transform3D, beat: float, size: float)
## Non è più lei a portarlo.
signal alighted
## Il mostro che lo porta è uscito e sta ancora lì: la bestia si dissolve, e il domatore si vede in piedi di fianco (di
## quanto si sposta: è solo da vedere).
signal stood_aside(aside: Vector2)
## Lei c'è, o non c'è più: chi la porta ci entra, o ne esce.
signal steed_changed(here: bool)
## Uno zoccolo batte lì: la polvere.
signal hoof_fell(at: Vector2)

@export var model_scene: PackedScene
@export var terrain: TerrainData

## Quante volte per giro di passo gli zoccoli alzano polvere.
const FALLS: float = 2.0
## Colpita di continuo, trasale una volta ogni tanto (secondi di gioco).
const HIT_REST: float = 0.6
## Dove sta il domatore accanto al suo mostro, visto dallo schermo: a sinistra (a destra c'è la lista) e un po' dietro.
const ASIDE: Vector2 = Vector2(-1.05, -0.45)

var _bard: BardModel
var _on: bool = true
var _monster: int = -1
# Durante la scena dell'evoluzione il domatore è a piedi, anche se la sella è ancora sua.
var _seated: bool = false
var _here: bool = false
var _aside: bool = false
var _turn: float = 0.0
var _tamer: Vector2 = Vector2.ZERO
var _way: Vector2 = Vector2.UP
var _squad: Array[MonsterData] = []
var _stages: PackedInt32Array = PackedInt32Array()
var _sim_speed: float = 1.0
var _hit_rest: float = 0.0
var _falls: int = 0


func _ready() -> void:
	# Dopo la bestia, che è figlia sua: così la sella è quella della posa di questo fotogramma.
	process_priority = 1
	if model_scene == null:
		return
	_bard = model_scene.instantiate() as BardModel
	add_child(_bard)
	_bard.set_terrain(terrain)
	_bard.wear(_bard.config.neutral, 0)
	_put_away()


func _process(delta: float) -> void:
	if _bard != null and Input.is_action_just_pressed(&"debug_saddle"):
		_on = not _on
		_settle()
	if not _here:
		return
	_hit_rest = maxf(_hit_rest - delta * _sim_speed, 0.0)
	_bard.global_position = TerrainData.ground(terrain, _tamer)
	if _aside:
		return
	_tell_seat()
	var beat: float = _bard.motion().beat()
	var falls: int = floori(beat * FALLS)
	if beat >= 0.0 and falls != _falls and _sim_speed > 0.0:
		hoof_fell.emit(_tamer)
	_falls = falls


# --- Collegamenti ---

func on_mounted_changed(monster: int) -> void:
	_monster = monster
	_seated = monster >= 0
	_settle()


## Dalla sella: dove sta il dorso del mostro disegnato. Con la bestia conta solo se ci si sta sopra o no.
func on_seat_changed(seat: Transform3D, side: float) -> void:
	_seated = side != 0.0 and _monster >= 0
	_settle()
	if not _here:
		seat_changed.emit(seat, side)


func on_turn_changed(turn_degrees: float) -> void:
	_turn = turn_degrees


func on_momentum_changed(share: float) -> void:
	if _bard != null:
		_bard.on_momentum_changed(share)


func on_tamer_position_changed(at: Vector3) -> void:
	_tamer = Vector2(at.x, at.z)


func on_tamer_walked(velocity: Vector2) -> void:
	if velocity.length() > 0.1:
		_way = velocity
	if _here:
		_bard.on_moved(velocity)


## Dalla Squadra: chi la riempie adesso (-1 = nessuno: finimenti vuoti). in_the_way = il mostro è fuori ma sta
## dove sta lei (il Focus su di lui, o una mossa lanciata da fermo): si vede lui, e il domatore gli sta accanto.
func on_steed_entered(monster: int, in_the_way: bool) -> void:
	if not _here:
		return
	_bard.carry(monster >= 0 or in_the_way, true)
	_bard.fade(1.0 if in_the_way else 0.0)
	_aside = in_the_way
	if _aside:
		stood_aside.emit(CameraConfig.turn_ground(ASIDE, _turn))


func on_monster_damaged(monster: int, _amount: float, _matchup: int) -> void:
	if _here and monster == _monster and _hit_rest <= 0.0:
		_hit_rest = HIT_REST
		_bard.on_hit()


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed
	if _bard != null:
		_bard.on_sim_speed_changed(sim_speed)


func on_techniques_ready(_techniques: Array[TechniqueData], owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	for k: int in owner_slots.size():
		if _squad.size() <= owner_slots[k]:
			_squad.resize(owner_slots[k] + 1)
		_squad[owner_slots[k]] = owners[k]


func on_monster_stages_changed(stages: PackedInt32Array) -> void:
	_stages = stages
	_wear()


# --- Per le prove ---

func bard() -> BardModel:
	return _bard


func is_here() -> bool:
	return _here


# --- Compare e scompare ---

func _settle() -> void:
	var now: bool = _bard != null and _on and _seated and _monster >= 0
	if now:
		_wear()
	if now == _here:
		return
	_here = now
	_aside = false
	if not now:
		_put_away()
		alighted.emit()
		steed_changed.emit(false)
		if not _seated:
			seat_changed.emit(Transform3D.IDENTITY, 0.0)
		return
	_bard.global_position = TerrainData.ground(terrain, _tamer)
	_bard.face_now(_way)
	_bard.carry(true, true, true)
	_bard.fade(0.0, true)
	_bard.pose(BardMotion.STAND)
	_bard.move_again()
	_bard.visible = true
	_bard.process_mode = Node.PROCESS_MODE_INHERIT
	_falls = 0
	steed_changed.emit(true)
	_tell_seat()


func _put_away() -> void:
	_bard.visible = false
	_bard.process_mode = Node.PROCESS_MODE_DISABLED


func _wear() -> void:
	if _bard == null or _monster < 0 or _monster >= _squad.size() or _squad[_monster] == null:
		return
	_bard.wear(_bard.config.sign_of(_squad[_monster].primary_type), _stages[_monster] if _monster < _stages.size() else 0)


func _tell_seat() -> void:
	ridden.emit(_bard.seat(), _bard.rider_beat(), _bard.config.rider_size)
