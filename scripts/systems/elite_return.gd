class_name EliteReturn
extends Node3D
## L'élite battuto torna piccolo (docs/superpowers/specs/2026-12-28-elite-torna-piccolo-design.md). Tempi e
## regole li tiene l'orda; qui si disegna: una ReturnFigure per élite, dal primo battito fino a quando entra
## in squadra o scappa. Nessuno gli fa domande: parla a segnali.

## Un mostro preso col patto non è ancora al suo posto: chi evolve aspetta.
signal traveling_changed(active: bool)
signal sound_wanted(sound: SoundData)

@export var config: EliteReturnConfig
@export var shade_config: SpriteShadeConfig
## La stessa dell'orda: finché non c'è il patto resta corrotto.
@export var corruption: CorruptionConfig
@export var terrain: TerrainData
@export var map_shape: MapShape

var _figures: Dictionary[int, ReturnFigure] = {}
# Per ogni linea e ogni stadio: il disegno intero con le mipmap e la maschera degli occhi.
var _looks: Dictionary[MonsterData, Array] = {}
# Quali mancano ancora: se ne fa uno per fotogramma, da quando l'élite compare.
var _to_look: Array[MonsterData] = []
# Chi se ne sta andando: non ha più un numero nell'orda.
var _leaving: Array[ReturnFigure] = []
# Gli élite presi col patto che non sono ancora arrivati.
var _traveling: Dictionary[int, bool] = {}
# In che fotogramma è comparso l'ultimo mostro in campo.
var _arrived_at: int = -1
var _tamer: Vector2 = Vector2.ZERO
var _sim_speed: float = 1.0
var _tilt: float = 45.0
var _turn: float = 0.0


func _process(delta: float) -> void:
	if not _to_look.is_empty():
		_look_once(_to_look[0])
		if _looks[_to_look[0]].size() == _to_look[0].stages.size():
			_to_look.pop_front()
	var step: float = delta * _sim_speed
	for figure: ReturnFigure in _figures.values():
		figure.step(step, _tamer)
	for k: int in range(_leaving.size() - 1, -1, -1):
		_leaving[k].step(step, _tamer)
		if _leaving[k].is_gone():
			_leaving[k].queue_free()
			_leaving.remove_at(k)


# --- Dall'orda ---

## Gli scheletri si leggono in sottofondo, molto prima che servano.
func on_elite_spawned(_id: int, kind: EnemyData, _position: Vector2) -> void:
	if kind.monster != null:
		for stage: int in kind.stage:
			kind.monster.prepare_rig(stage)
		if not _looks.has(kind.monster):
			_looks[kind.monster] = []
			_to_look.append(kind.monster)


## È a terra. feet = dove poggia, center = dov'è il corpo steso.
func on_elite_returning(id: int, kind: EnemyData, to_stage: int, feet: Vector2, center: Vector2, side: float, looks_right: bool) -> void:
	var figure: ReturnFigure = ReturnFigure.new()
	figure.config = config
	figure.shade_config = shade_config
	figure.terrain = terrain
	figure.map_shape = map_shape
	figure.corruption = corruption
	while _looks.get_or_add(kind.monster, []).size() < kind.monster.stages.size():
		_look_once(kind.monster)
	figure.looks.assign(_looks[kind.monster])
	add_child(figure)
	figure.face(_tilt, _turn)
	figure.begin(kind, to_stage, feet, center, side, looks_right)
	figure.sound_wanted.connect(sound_wanted.emit)
	_figures[id] = figure


func on_elite_body_left(id: int) -> void:
	if _figures.has(id):
		_figures[id].change()


## Da EliteBones: l'élite aveva un corpo con le ossa, ed è in at. Si riprende da quello.
func on_body_passed(id: int, body: RigBody, at: Vector2) -> void:
	if _figures.has(id):
		_figures[id].lie(body, at)


func on_elite_returned(id: int, _position: Vector2, _height: float) -> void:
	if _figures.has(id):
		_figures[id].wake()


## Il mostro vero compare lì in questo stesso momento, se va in campo; se no corre dal domatore.
func on_elite_purified(id: int, _position: Vector2, _height: float) -> void:
	if _figures.has(id):
		_settle.call_deferred(_figures[id], id, Engine.get_process_frames())
		_figures.erase(id)


func on_elite_removed(id: int, _position: Vector2) -> void:
	if _figures.has(id):
		_figures[id].flee()
		_leaving.append(_figures[id])
		_figures.erase(id)


# --- Dagli altri ---

func on_pact_accepted(id: int, _kind: EnemyData, _offer: PactOfferData, _slot: int) -> void:
	if not _figures.has(id):
		return
	_figures[id].greet()
	# Chi arriva già cresciuto sceglie subito la sua strada: non deve vedersi piccolo.
	if not _figures[id].stays_grown():
		_traveling[id] = true
		traveling_changed.emit(true)


func on_monster_arrived(_monster: int, _position: Vector2) -> void:
	_arrived_at = Engine.get_process_frames()


func on_tamer_position_changed(new_position: Vector3) -> void:
	_tamer = Vector2(new_position.x, new_position.z)


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


func on_tilt_changed(tilt: float) -> void:
	_tilt = tilt
	_face_all()


func on_turn_changed(turn: float) -> void:
	_turn = turn
	_face_all()


## Durante una scena il gioco è fermo e chi è nel mondo si nasconde.
func on_staged_changed(active: bool) -> void:
	visible = not active


# --- Per le prove ---

func figure_of(id: int) -> ReturnFigure:
	return _figures.get(id)


func leaving() -> Array[ReturnFigure]:
	return _leaving


# --- Interno ---

# Il disegno di uno stadio come lo vuole la corruzione: con le mipmap, che gli sprite nel file non hanno.
func _look_once(monster: MonsterData) -> void:
	var done: Array = _looks[monster]
	if done.size() >= monster.stages.size():
		return
	done.append(corruption.look_of(monster.stages[done.size()].sprite))


func _face_all() -> void:
	for figure: ReturnFigure in _figures.values():
		figure.face(_tilt, _turn)
	for figure: ReturnFigure in _leaving:
		figure.face(_tilt, _turn)


func _settle(figure: ReturnFigure, id: int, frame: int) -> void:
	if _arrived_at == frame:
		figure.queue_free()
	else:
		figure.join()
		_leaving.append(figure)
	if _traveling.erase(id) and _traveling.is_empty():
		traveling_changed.emit(false)
