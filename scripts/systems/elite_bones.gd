class_name EliteBones
extends Node3D
## Gli élite con le ossa (docs/superpowers/specs/2026-12-29-elite-con-le-ossa-design.md). L'orda tiene posti,
## tempi e regole e a ogni fotogramma dice come sta ognuno; qui c'è un corpo per élite, che ci si mette sopra.
## Finché un corpo non è pronto, con F6 o durante le scene nella tana, l'orda disegna l'élite come prima.
## Nessuno gli fa domande: parla a segnali.

## Chi ha un corpo in questo momento: di loro l'orda disegna solo i segni.
signal bodies_changed(ids: PackedInt32Array)
## Un élite battuto lascia il posto a chi lo fa tornare piccolo: il suo corpo, da cui riprendere, e dov'è.
signal body_passed(id: int, body: RigBody, at: Vector2)

@export var config: EliteBonesConfig
## Gli stessi dell'orda.
@export var corruption: CorruptionConfig
@export var shade_config: SpriteShadeConfig
@export var terrain: TerrainData
## La mappa, per la sagoma viola di chi è coperto da una roccia, come per l'orda (passo K4b). Vuoti = niente.
@export var map_shape: MapShape
@export var map_look: MapLook

var _bodies: Dictionary[int, EliteBody] = {}
# Chi non ha ancora il corpo: aspetta che il suo scheletro sia letto.
var _waiting: Dictionary[int, EnemyData] = {}
# Come si vedono i nemici adesso (luci, raffica, bordo): chi nasce dopo deve saperlo.
var _looks: Dictionary[StringName, Variant] = {}
var _shown: bool = true
var _staged: bool = false
var _outlined: bool = true
var _tilt: float = 45.0
var _turn: float = 0.0


func _process(_delta: float) -> void:
	# Un corpo per fotogramma: farli tutti insieme si sentirebbe.
	for id: int in _waiting:
		if _waiting[id].monster.is_rig_ready(_waiting[id].stage - 1):
			_build(id, _waiting[id])
			_waiting.erase(id)
			_tell()
			return


# --- Dall'orda ---

func on_elite_spawned(id: int, kind: EnemyData, _position: Vector2) -> void:
	if config == null or not config.has_body(kind.monster) or kind.stage_data() == null or kind.stage_data().rig.is_empty():
		return
	kind.monster.prepare_rig(kind.stage - 1)
	_waiting[id] = kind


func on_elite_poses_told(poses: Dictionary[int, ElitePose], seconds: float) -> void:
	for id: int in poses:
		if _bodies.has(id):
			if _bodies[id].body == null:
				_dress(_bodies[id], poses[id])
			elif not _bodies[id].visible:
				_bodies[id].appear(poses[id])
			_bodies[id].step(poses[id], seconds)
			_bodies[id].visible = true


## Da qui lo disegna EliteReturn.
func on_elite_body_left(id: int) -> void:
	if _bodies.has(id) and _bodies[id].body != null and _is_drawn():
		var at: Vector3 = _bodies[id].global_position
		body_passed.emit(id, _bodies[id].body, Vector2(at.x, at.z))
	_drop(id)


func on_elite_removed(id: int, _position: Vector2) -> void:
	_drop(id)


## Un numero dell'aspetto dei nemici, uguale per l'orda e per questi corpi.
func on_look_changed(named: StringName, value: Variant) -> void:
	_looks[named] = value
	for figure: EliteBody in _bodies.values():
		if figure.body != null:
			figure.paint(named, value)


# --- Dagli attacchi ---

func on_attack_telegraphed(_attack: int, elite: int, technique: TechniqueData, _shape: TechniqueData.Shape, _a: PackedVector2Array, _b: PackedVector2Array, _size: float, seconds: float) -> void:
	if _bodies.has(elite):
		_bodies[elite].charge(technique, seconds)


func on_attack_landed(_attack: int, elite: int, _technique: TechniqueData, _shape: TechniqueData.Shape, _a: PackedVector2Array, _b: PackedVector2Array, _size: float, _color: Color, _hit_tamer: bool) -> void:
	if _bodies.has(elite):
		_bodies[elite].strike()


func on_attack_cancelled(_attack: int, elite: int) -> void:
	if _bodies.has(elite):
		_bodies[elite].break_off()


# --- Dagli altri ---

func on_tilt_changed(tilt: float) -> void:
	_tilt = tilt
	_face_all()


func on_turn_changed(turn: float) -> void:
	_turn = turn
	_face_all()


## Da BonesKey (F6, debug).
func on_bones_toggled() -> void:
	_shown = not _shown
	_tell()


## Da SilhouetteKey (F11, partita nel canyon).
func on_silhouettes_toggled(shown: bool) -> void:
	_outlined = shown
	for figure: EliteBody in _bodies.values():
		figure.show_outline(shown)


## Nella tana l'orda si mette in posa da sé: lì torna il disegno intero.
func on_staged_changed(active: bool) -> void:
	_staged = active
	_tell()


# --- Per le prove ---

func body_of(id: int) -> EliteBody:
	return _bodies.get(id)


func count() -> int:
	return _bodies.size()


# --- Interno ---

func _is_drawn() -> bool:
	return _shown and not _staged


# Il corpo vero nasce col primo racconto dell'orda, che dice come sta.
func _build(id: int, kind: EnemyData) -> void:
	var figure: EliteBody = EliteBody.new()
	figure.config = config
	figure.terrain = terrain
	figure.set_meta(&"kind", kind)
	figure.visible = false
	add_child(figure)
	_bodies[id] = figure


func _dress(figure: EliteBody, pose: ElitePose) -> void:
	var kind: EnemyData = figure.get_meta(&"kind")
	figure.outline_with(FigureSilhouette.make_elite(map_shape, map_look))
	figure.show_outline(_outlined)
	figure.build(kind.monster.rig_at(kind.stage - 1), corruption.look_of(kind.stage_data().sprite), corruption, shade_config, pose)
	figure.face(_tilt, _turn)
	for named: StringName in _looks:
		figure.paint(named, _looks[named])


func _drop(id: int) -> void:
	_waiting.erase(id)
	if _bodies.has(id):
		_bodies[id].queue_free()
		_bodies.erase(id)
		_tell()


func _tell() -> void:
	for figure: EliteBody in _bodies.values():
		if not _is_drawn():
			figure.visible = false
	bodies_changed.emit(PackedInt32Array(_bodies.keys()) if _is_drawn() else PackedInt32Array())


func _face_all() -> void:
	for figure: EliteBody in _bodies.values():
		if figure.body != null:
			figure.face(_tilt, _turn)
