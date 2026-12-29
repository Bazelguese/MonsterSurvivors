class_name ChoirModel
extends Node3D
## Il Coro, il boss fatto di maschere (tools/choir_model.py sforna stoffa e maschere in art/choir/). La
## stoffa ha le ossa in fila lungo una strada; le maschere sono sei calchi dello stesso volto, ripetuti,
## ognuna col suo posto, la sua bocca, il suo colore e, sul corpo, una mano che la regge da dietro: il
## braccio esce da uno strappo della stoffa, e di chi sia non si vede mai. Le facce scivolano sulla stoffa per restare dalla parte di chi
## guarda (see_from) e guardano dove si dice (watch): una sola arriva sempre in ritardo.
## Il volto grande è la loro stessa faccia, enorme (data/config/choir_face.tres): stanno sul suo rilievo, in
## luce o in ombra, davanti a un cappuccio solo; chi si volta lascia il buio, e così cambia espressione.
## Si muove coi movimenti di data/config/choir_moves.tres (tools/choir_moves.py), che suona ChoirMover; la strada
## del corpo la fa ChoirPath, le maschere che cadono e tornano ChoirShed.
## Va col tempo di chi lo usa (on_sim_speed_changed). Numeri: data/config/choir_model.tres.

## Un colpo arriva (il suo numero: 0 il primo) contro questo punto del mondo.
signal landed(id: StringName, beat: int, at: Vector3)
## Le maschere sono cadute tutte insieme.
signal dropped()
## Metà vita: da qui è il volto grande.
signal changed_body()

enum Form { BODY, FACE }
## I volti grandi, nell'ordine di tools/choir_looks.py: fisso, aperto, con la mascella sganciata, senza occhi;
## OWN = quello che dice il movimento, o a riposo.
enum Look { OWN = -1, STARE, OPEN, LOOSE, BLIND }

@export var config: ChoirModelConfig
@export var moves: ChoirMovesData
@export var sheath_scene: PackedScene
@export var sheath_cloth: Texture2D
## Le sei maschere: near_0..5 per il corpo, far_0..5 (più povere) per il volto grande.
@export var mask_scene: PackedScene
@export var mask_cloth: Texture2D
## Le sei braccia che le reggono: hand_0..5.
@export var limb_scene: PackedScene
@export var limb_cloth: Texture2D
@export var face: ChoirFaceData
@export var shroud_scene: PackedScene
@export var shroud_cloth: Texture2D
@export var body_shader: Shader
@export var mask_shader: Shader
@export var shadow_shader: Shader

const DYED: int = 3
## Dove si cerca, su uno zigomo del volto grande, quella che prende colore: in luce, e che si mostra in ogni volto.
const DYED_SPOT: Vector2 = Vector2(-0.13, 0.0)
## I nomi dei movimenti: quelli del volto grande finiscono così, e gli agguati cominciano così.
const OF_FACE: String = "_face"
const READY: String = "ready_"
const DOWN: Array[StringName] = [&"fall", &"down", &"fall_face", &"down_face", LIES]
## A terra, con le facce di nuovo su; e come si tira su da lì.
const LIES: StringName = &"lies"
const GETS_UP: StringName = &"gets_up"
const DYING: Array[StringName] = [&"die", &"die_face"]
## Ogni quanti secondi si ricorda dove guardavano: serve a quella in ritardo.
const MEMORY_STEP: float = 0.05
## Mezza larghezza e mezza altezza di una maschera a grandezza 1 (tools/choir_model.py), e in quanti punti
## si guarda la stoffa per starne fuori.
const HALF: Vector2 = Vector2(0.39, 0.5)
## Quante espressioni ci sono, e in che ordine si danno (mai due uguali vicine).
const KINDS: int = 6
## L'espressione delle due pupille.
const PUPIL: int = 0
## Da qui in su la trasparenza del colore dice che la maschera è tinta (il resto è il gomito).
const TINTED: float = 2.0
## I versi del gomito fra cui sceglie un braccio (radianti da come cadrebbe).
const SWINGS: Array[float] = [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.2, -2.2, 3.0]
## Come prende la maschera la mano di ogni espressione (GRIPS in tools/choir_limbs.py): 1 e -1 di lato, 2 da sopra.
const GRIPS: Array[float] = [1.0, -1.0, 1.0, -1.0, 2.0, -1.0]
## Un braccio staccato: si aggiunge alla torsione del polso (choir_arm.gdshaderinc). E oltre quanto si riavvolge.
const TORN_AWAY: float = 32.0
## Un braccio che viene dal buio del cappuccio: anche questo si aggiunge lì.
const FROM_DARK: float = 64.0
const TWIST_MOST: float = PI * 1.4
const ORDER: Array[int] = [0, 1, 4, 2, 5, 0, 3, 4, 1, 0, 2, 5]
## Da questo numero in su, nel secondo tessuto, un punto è della mano o del braccio (tools/choir_faces.py).
const LIMB_FROM: float = 50.0
## Quanto sotto il centro tocca terra il volto grande (parte della sua altezza): il cappuccio finisce lì.
const FOOT: float = 0.58
const SQUARE: float = 3.0
const STUFF: int = 46
## In quanti tratti si dice che posto occupa la stoffa.
const SOLID_PARTS: int = 14
const PUSHES: int = 10
const STEADY: float = 0.02
## Per metterlo a terra di colpo: a passi di quanto cade, e quanto ancora dopo per stare fermo.
const LYING_STEP: float = 0.05
const LYING_SETTLE: float = 0.5
## Quante volte si riprova a mettere una maschera fuori dalla stoffa e davanti alle altre.
const ROUNDS: int = 6
## Da dove può uscire un braccio dalla stoffa (volte arm_back più giù della sua maschera): il primo è il solito.
const BACKS: Array[float] = [1.0, -1.5, 3.5, -3.0]
const RIM: Array[Vector3] = [Vector3(0.36, 0.1, 0.0), Vector3(-0.36, 0.1, 0.0), Vector3(0.33, 0.31, 0.0), Vector3(-0.33, 0.31, 0.0), Vector3(0.25, -0.29, 0.0), Vector3(-0.25, -0.29, 0.0), Vector3(0.0, 0.5, 0.0), Vector3(0.0, -0.5, 0.0)]

var form: Form = Form.BODY
var expression: Look = Look.OWN

var _sheath: MeshInstance3D
## Dove sta ogni maschera adesso, nel suo spazio (il MultiMesh, senza schermo, non lo ricorda).
var _places: Array[Transform3D] = []
## La stoffa dietro il volto grande.
var _shroud: MeshInstance3D
var _bones: Skeleton3D
## Un disegno solo per ogni espressione, e le sue due forme: da vicino e nel volto grande.
var _crowds: Array[MultiMesh] = []
var _near: Array[Mesh] = []
## Per ogni maschera: che espressione ha e quale è fra le sue; e quante se ne vedono adesso.
var _kinds: PackedInt32Array = PackedInt32Array()
var _ranks: PackedInt32Array = PackedInt32Array()
var _visible: int = 0
var _materials: Array[ShaderMaterial] = []
var _shadows: Array[ShaderMaterial] = []
## Per ogni maschera sul corpo: parte della strada, gradi dal davanti.
var _seats: PackedVector2Array = PackedVector2Array()
## Per ogni maschera del volto quale posto ha (le prime sono quelle del corpo; le ultime due sono le
## pupille, che non hanno un posto fisso).
var _cells: PackedInt32Array = PackedInt32Array()
## Dove sta (di lato, in alto), quanto è avanti, quanto è in luce e verso dove è voltata la pelle sotto ognuna, adesso.
var _spots: PackedVector2Array = PackedVector2Array()
var _deep: PackedFloat32Array = PackedFloat32Array()
var _big: PackedFloat32Array = PackedFloat32Array()
# Da dove si guarda il volto grande: di lato e in alto, e quanto davanti al piano del disegno.
var _clear_from: Vector2 = Vector2.ZERO
var _clear_far: float = 2.0
var _lit: PackedFloat32Array = PackedFloat32Array()
var _skin: PackedVector3Array = PackedVector3Array()
var _crooked: PackedFloat32Array = PackedFloat32Array()
## Verso dove sta girata sulla stoffa ognuna (radianti), e il volto.
var _yaws: PackedFloat32Array = PackedFloat32Array()
var _face_yaw: float = 0.0
## Quanto in alto sta chi guarda (l'altezza su uno).
var _rise: float = 0.0
## Di quanto ognuna si scosta in avanti per non bucare la vicina o la stoffa.
var _offs: PackedVector3Array = PackedVector3Array()
## Da che parte della stoffa sta ognuna.
var _outs: PackedVector3Array = PackedVector3Array()
## Da che parte della stoffa sta ogni maschera, prima dei suoi gradi: ci gira attorno, non ci salta. E dov'era
## rispetto alla stoffa.
var _sides: PackedVector3Array = PackedVector3Array()
## Dove guarda ognuna (se è di schiena, dove guarderebbe).
var _looks: PackedVector3Array = PackedVector3Array()
var _kept: PackedVector3Array = PackedVector3Array()
## Il volto grande di adesso, quello che ha ognuna (cambiano a onda), da quanto è cominciata l'onda e
## da che parte arriva.
var _look: int = 0
var _worn: PackedInt32Array = PackedInt32Array()
var _changing: float = INF
## Per quanti secondi ancora ognuna sta scivolando al posto nuovo.
var _glides: PackedFloat32Array = PackedFloat32Array()
var _from_left: bool = true
var _rested: float = 0.0
## Dove sta il gomito di ognuna adesso e dove sta andando (radianti), e a chi tocca ripensarci.
var _swings: PackedFloat32Array = PackedFloat32Array()
var _swing_goals: PackedFloat32Array = PackedFloat32Array()
## E da che punto della stoffa esce, in volte arm_back.
var _backs: PackedFloat32Array = PackedFloat32Array()
## Di quanto è torto il polso di ognuna rispetto al gomito (radianti; di seguito, senza salti).
var _twists: PackedFloat32Array = PackedFloat32Array()
var _back_goals: PackedFloat32Array = PackedFloat32Array()
var _thinking: int = 0
## Quanto mostra la faccia ognuna nel volto grande (0 = schiena, 1 = faccia).
var _shown: PackedFloat32Array = PackedFloat32Array()
var _eye: Vector3 = Vector3(0.0, 3.0, 10.0)
var _watched: Vector3 = Vector3.ZERO
var _watches_viewer: bool = true
## Dove guardano adesso, e dove guardavano prima (dal più recente).
var _aim: Vector3 = Vector3(0.0, 3.0, 10.0)
var _past: PackedVector3Array = PackedVector3Array()
var _memory: float = 0.0
var _open: float = 0.0
var _mark: Color = Color.WHITE
var _marked: bool = false
## Quella che ha colore nel volto grande, e quanto muove le labbra.
var _dyed_face: int = DYED
var whisper: float = 0.0
var _seconds: float = 0.0
## Quanta strada ha strisciato, da che parte sta andando, e quanto sta strisciando adesso (0-1).
var _crept: float = 0.0
var _creep_way: Vector3 = Vector3.BACK
var _creeping: float = 0.0
var _creeps: bool = false
## La testa è piantata a terra: il collo si dimena, la testa no. Quanto lo è adesso (0-1).
var head_planted: bool = false
var _still: float = 0.0
var _sim_speed: float = 1.0
var _way: PackedVector3Array = PackedVector3Array()
var _mover: ChoirMover
var _path: ChoirPath
var _shed: ChoirShed
## Dove starebbe ogni maschera se la reggesse la sua mano; le braccia che non reggono più niente, e fra quanto
## cade ognuna di quelle a cui tocca (INF = resta su).
var _held: Array[Transform3D] = []
var _limbs: ChoirLimbs
var _limp_in: PackedFloat32Array = PackedFloat32Array()
var _hands: Array[MultiMesh] = []
## Quanto ogni mano sta cercando la sua maschera, che è caduta (0-1).
var _groping: PackedFloat32Array = PackedFloat32Array()
## In che turno si volta o si accende ognuna (0-1), a caso ma sempre uguale.
var _turns: PackedFloat32Array = PackedFloat32Array()
## Quanto erano voltate prima: serve a quella in ritardo.
var _past_turned: PackedFloat32Array = PackedFloat32Array()
## Il colpo che ha preso: quanto sbatte ognuna, e da quanto.
var _knocks: PackedFloat32Array = PackedFloat32Array()
var _knocked: float = INF
## Mentre si trasforma la stoffa cade dove starà sotto il volto. E dov'è la cima del collo, da cui nasce il cappuccio.
var _splitting: bool = false
## Il primo cambio di volto parte dagli occhi.
var _ripples: bool = false
var _beat: int = 0


func _ready() -> void:
	_lay_out()
	_mover = ChoirMover.new(config, moves)
	_path = ChoirPath.new(config)
	_shed = ChoirShed.new(config, _cells.size())
	var body: Node3D = sheath_scene.instantiate() as Node3D
	add_child(body)
	_bones = body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	_sheath = body.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	_sheath.material_override = _dress(body_shader, sheath_cloth)
	(_sheath.material_override as ShaderMaterial).set_shader_parameter(&"inside", config.inside)
	_sheath.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Le ossa la portano lontano da dov'è nata: senza margine sparirebbe ai bordi dello schermo.
	_sheath.extra_cull_margin = 20.0
	var one: Node = mask_scene.instantiate()
	var dress: ShaderMaterial = _dress(mask_shader, mask_cloth)
	dress.set_shader_parameter(&"dyed", config.tint)
	var arms: Node = limb_scene.instantiate()
	var flesh: ShaderMaterial = _dress(mask_shader, limb_cloth)
	for what: StringName in [&"arm_wrist", &"arm_wrist_top", &"arm_length", &"arm_bend", &"arm_low"]:
		flesh.set_shader_parameter(what, config.get(what))
		(flesh.next_pass as ShaderMaterial).set_shader_parameter(what, config.get(what))
	for kind: int in KINDS:
		_near.append((one.find_child("near_%d" % kind, true, false) as MeshInstance3D).mesh)
		_crowds.append(_crowd(_near[kind], kind, dress))
		_hands.append(_crowd((arms.find_child("hand_%d" % kind, true, false) as MeshInstance3D).mesh, kind, flesh))
	one.free()
	arms.free()
	var hands: Array[Mesh] = []
	var sides: PackedFloat32Array = PackedFloat32Array()
	for i: int in _seats.size():
		hands.append(hand_mesh(i))
		sides.append(GRIPS[_kinds[i]])
	_limbs = ChoirLimbs.new(config, hands, sides, elbow_of)
	var back: Node = shroud_scene.instantiate()
	add_child(back)
	_shroud = back.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	_shroud.material_override = _dress(body_shader, shroud_cloth)
	for layer: ShaderMaterial in [_shroud.material_override, _shroud.material_override.next_pass]:
		layer.set_shader_parameter(&"is_rooted", true)
	_shroud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scale = Vector3.ONE * config.size
	set_form(form)


# Tante copie di una forma, una per ogni maschera di questa espressione.
func _crowd(mesh: Mesh, kind: int, dress: ShaderMaterial) -> MultiMesh:
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = mesh
	many.instance_count = _kinds.count(kind)
	many.custom_aabb = AABB(Vector3(-7.0, -1.0, -7.0), Vector3(14.0, 7.0, 14.0))
	var crowd: MultiMeshInstance3D = MultiMeshInstance3D.new()
	crowd.multimesh = many
	crowd.material_override = dress
	crowd.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(crowd)
	return many


func _process(delta: float) -> void:
	advance(delta * _sim_speed)


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## Da dove lo si guarda, nel mondo: le maschere restano da quella parte.
func see_from(eye: Vector3) -> void:
	_eye = to_local(eye)


## Chi guarda si è spostato di colpo (uno stacco): sono già voltate da quella parte.
func face_viewer() -> void:
	var side: float = atan2(_eye.x, _eye.z)
	_yaws.fill(side)
	_face_yaw = side
	_rise = _eye_rise()
	if _watches_viewer:
		_aim = _eye
		_past.fill(_eye)
	_pose(INF)


## Guardano questo punto del mondo, tutte insieme tranne una.
func watch(point: Vector3) -> void:
	_watched = to_local(point)
	_watches_viewer = false


## Guardano chi lo guarda.
func watch_viewer() -> void:
	_watches_viewer = true


## Quanto cantano, da 0 (zitte) a 1 (spalancate).
func open_mouths(amount: float) -> void:
	_open = clampf(amount, 0.0, 1.0)


## Una maschera sola prende questo colore (l'enigma); unmark la fa tornare come le altre.
func mark(color: Color) -> void:
	_mark = color
	_marked = true


func unmark() -> void:
	_marked = false
	whisper = 0.0


## Quale maschera prende colore adesso, e se ce l'ha.
func marked_one() -> int:
	return _dyed_face if form == Form.FACE else DYED


func is_marked() -> bool:
	return _marked


## Si è spostato di tanto (nel mondo, o girandosi): le spire vanno a onde. Zero = è fermo.
func creep(moved: Vector3, far: float) -> void:
	_creeps = far > 0.0001
	if not _creeps:
		return
	_crept += far / global_basis.x.length()
	var way: Vector3 = global_basis.inverse() * moved
	if way.length() > 0.0001:
		_creep_way = (_creep_way + way.normalized() * 0.2).normalized()


## Fa un movimento (nel volto grande, la sua versione), senza un bersaglio nuovo.
func play(id: StringName) -> void:
	_begin(id, config.blend_seconds)


## Il punto del mondo contro cui si tende il collo da adesso.
func reach_for(target: Vector3) -> void:
	_mover.aim_at(_flat(target))


## In agguato per il colpo id contro target (nel mondo): ci resta finché non colpisce o non si calma.
func poise(id: StringName, target: Vector3) -> void:
	_mover.aim_at(_flat(target))
	_begin(StringName(READY + id), config.poise_seconds)


func is_poised() -> bool:
	return String(current_movement()).begins_with(READY)


func calm() -> void:
	if is_poised():
		_begin(&"", config.poise_seconds)


## Colpisce target (nel mondo): il primo colpo arriva fra seconds secondi (0 = quando gli viene). Dice tra quanti.
func strike(id: StringName, target: Vector3, seconds: float = 0.0) -> float:
	_mover.aim_at(_flat(target))
	var name_of: StringName = _named(id)
	var move: ChoirMove = _mover.find(name_of)
	var hit: float = move.hits[0]
	# Se era già in agguato è carico: parte da lì, non torna prima a riposo.
	var loaded: float = move.keys[1].at if current_movement() == StringName(READY + name_of) else 0.0
	if seconds <= 0.0:
		_begin(id, config.blend_seconds, loaded)
		return hit - loaded
	# L'ultimo tratto va sempre alla sua velocità; il resto si stringe o si allunga.
	var tail: float = minf(minf(config.strike_tail, seconds * 0.6), (hit - loaded) * 0.6)
	var rate: float = minf((hit - tail - loaded) / (seconds - tail), config.load_rate_most)
	_begin(id, minf(config.blend_seconds, seconds * 0.45), maxf(hit - tail - rate * (seconds - tail), loaded), rate, hit - tail)
	return seconds


## Colpito da qualcosa che viene da un punto del mondo: le maschere da quella parte sbattono, e il collo va indietro.
func hit(from: Vector3) -> void:
	knock(from)
	if not is_down() and not is_dying():
		_begin(&"hit", 0.05)


## Sbattono soltanto, da quella parte: continua a fare quello che faceva.
func knock(from: Vector3) -> void:
	var way: Vector3 = to_local(from) - _along(_way, 0.75)
	way.y *= 0.3
	way = way.normalized()
	for i: int in _visible:
		var out: Vector3 = _places[i].origin - (config.face_center if form == Form.FACE else _along(_way, 0.75))
		var near: float = clampf(1.0 - (out - way * 0.6).length() / (config.knock_reach * (1.6 if form == Form.FACE else 1.0)), 0.0, 1.0)
		_knocks[i] = near * (1.0 if _turns[i] > 0.5 else -1.0) * lerpf(0.6, 1.0, _turns[i])
	_knocked = 0.0


## Cadono tutte; poi la stoffa, vuota. Resta a terra finché non si rialza.
func fall() -> void:
	_begin(&"fall", config.blend_seconds)


func rise() -> void:
	_begin(GETS_UP if current_movement() == LIES else &"rise", 0.0)


## È a terra, ma le facce sono già tornate su: nessuno le ha viste farlo.
func lie_awake() -> void:
	_shed.reset()
	_limbs.reset()
	_limp_in.fill(INF)
	_begin(LIES, 0.0)
	advance(0.0)
	_pose(INF)
	var left: float = LYING_SETTLE
	while left > 0.0:
		advance(LYING_STEP)
		left -= LYING_STEP


func is_down() -> bool:
	return current_movement() in DOWN


## È già a terra, senza la caduta: le facce sono dove sarebbero finite.
func lie() -> void:
	_begin(&"fall", 0.0)
	var left: float = _mover.move.seconds + _mover.move.lag + LYING_SETTLE
	while left > 0.0:
		advance(LYING_STEP)
		left -= LYING_STEP


## Fra quanti secondi arriva il prossimo colpo del movimento di adesso (INF = non ne ha più).
func next_hit_in() -> float:
	return _mover.next_hit_in()


## Metà vita: la stoffa cade, e le maschere fanno il volto.
func split() -> void:
	_splitting = true
	_begin(&"split", config.blend_seconds)


func die() -> void:
	_begin(&"die", config.blend_seconds)


func is_dying() -> bool:
	return current_movement() in DYING


## Il movimento di adesso (vuoto = a riposo), e a che punto è.
func current_movement() -> StringName:
	return _mover.move.id if _mover.move != null else &""


## Resta in questo movimento finché non gliene si chiede un altro.
func is_holding() -> bool:
	return _mover.move != null and _mover.move.holds


func position_in_movement() -> float:
	return _mover.at


func length_of(id: StringName) -> float:
	return _mover.find(_named(id)).seconds


func _named(id: StringName) -> StringName:
	var own: StringName = StringName(id + OF_FACE)
	return own if form == Form.FACE and _mover.has(own) else id


func _begin(id: StringName, blend: float, from: float = 0.0, rate: float = 1.0, loaded: float = 0.0) -> void:
	_beat = 0
	_mover.start(_named(id), blend, from, rate, loaded)


func _flat(target: Vector3) -> Vector3:
	var here: Vector3 = to_local(target)
	return Vector3(here.x, 0.0, here.z)


## Si rimette fermo, già voltato verso chi guarda.
func reset() -> void:
	_splitting = false
	_ripples = false
	_mover.settle()
	_shed.reset()
	_limbs.reset()
	_limp_in.fill(INF)
	_past_turned.fill(0.0)
	_knocked = INF
	_rested = 0.0
	_aim = _eye if _watches_viewer else _watched
	_past.fill(_aim)
	_yaws.fill(atan2(_eye.x, _eye.z))
	_face_yaw = atan2(_eye.x, _eye.z)
	_rise = _eye_rise()
	_ease_face(INF)
	_pose(INF)


## Cambia forma di colpo: il corpo col collo, o il volto grande con la stoffa vuota sotto.
func set_form(which: Form) -> void:
	_wear(which)
	reset()


func _wear(which: Form) -> void:
	form = which
	_visible = _cells.size() if form == Form.FACE else _seats.size()
	for kind: int in KINDS:
		_crowds[kind].visible_instance_count = _kinds.slice(0, _visible).count(kind)
		_hands[kind].visible_instance_count = _kinds.slice(0, _seats.size()).count(kind) if form == Form.BODY or _splitting else 0


## Tiene questo volto, qualunque cosa faccia (OWN = torna a decidere da sé).
func set_expression(which: Look) -> void:
	expression = which


## Avanti di tanti secondi: lo chiama lui a ogni fotogramma, o una prova che lo muove a passi.
func advance(seconds: float) -> void:
	if seconds <= 0.0:
		return
	_seconds += seconds
	_creeping = move_toward(_creeping, float(_creeps), seconds / config.creep_ease)
	_still = move_toward(_still, float(head_planted), seconds / config.creep_ease)
	_mover.advance(seconds)
	_shed.advance(seconds)
	_limbs.advance(seconds)
	_knocked += seconds
	for what: ChoirMove.Event in _mover.events:
		_happen(what)
	for k: int in _mover.hits:
		landed.emit(StringName(String(current_movement()).trim_suffix(OF_FACE)), _beat, to_global(_mover.target()))
		_beat += 1
	var goal: Vector3 = _eye if _watches_viewer else _watched
	_aim = goal + (_aim - goal) * exp(-3.0 * seconds / config.turn_seconds)
	_memory += seconds
	while _memory >= MEMORY_STEP:
		_memory -= MEMORY_STEP
		for i: int in range(_past.size() - 1, 0, -1):
			_past[i] = _past[i - 1]
			_past_turned[i] = _past_turned[i - 1]
		_past[0] = _aim
		_past_turned[0] = _mover.now[ChoirPose.TURNED]
	var side: float = atan2(_eye.x, _eye.z)
	for i: int in _seats.size():
		_yaws[i] = lerp_angle(_yaws[i], side, 1.0 - exp(-seconds * lerpf(config.slide_tail, config.slide_top, _seats[i].x)))
	_rise = lerpf(_rise, _eye_rise(), 1.0 - exp(-seconds * config.slide_top))
	_face_yaw = lerp_angle(_face_yaw, side, 1.0 - exp(-seconds * config.face_turn))
	if form == Form.FACE:
		_ease_face(seconds)
	_pose(seconds)


## Gli occhi del boss, nel mondo: quelli della maschera in cima, o i due grandi del volto (dove li avrebbe, se
## adesso è il volto senza occhi).
func eyes() -> PackedVector3Array:
	var out: PackedVector3Array = PackedVector3Array()
	for side: float in [-1.0, 1.0]:
		if form == Form.FACE:
			var i: int = _places.size() - (2 if side < 0.0 else 1)
			var seen: Vector3 = face.eyes[Look.STARE * 2 + int(side > 0.0)] * config.face_height
			out.append(to_global(_places[i].origin if _has_eyes(_worn[i]) else _face_frame() * seen))
		else:
			out.append(_eye_in(config.smiler if current_movement() == LIES else 0, side))
	return out


## Gli occhi di quella che arriva sempre dopo.
func late_eyes() -> PackedVector3Array:
	return PackedVector3Array([_eye_in(config.late, -1.0), _eye_in(config.late, 1.0)])


func _eye_in(i: int, side: float) -> Vector3:
	return to_global(_places[i] * Vector3(side * 0.152, 0.085, 0.1))


## La stoffa del corpo.
func cloth_view() -> MeshInstance3D:
	return _sheath


## Quante maschere si vedono adesso.
func masks_shown() -> int:
	return _visible


## Dove sta una maschera, nel suo spazio.
func mask_place(i: int) -> Transform3D:
	return _places[i]


## Per chi manda in giro le loro facce (ChoirVoices). Dove sta nel mondo; che espressione ha, e la sua forma;
## quanto è alta una maschera del corpo.
func mask_in_world(i: int) -> Transform3D:
	return global_transform * _places[i]


## Che posto occupa adesso, nel mondo: la stoffa a tratti, e una per una le maschere del corpo.
func solids() -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var big: float = global_basis.get_scale().x
	for k: int in SOLID_PARTS:
		var part: float = (k + 0.5) / SOLID_PARTS
		out.append(SightLine.limb(to_global(_along(_way, float(k) / SOLID_PARTS)), to_global(_along(_way, float(k + 1) / SOLID_PARTS)), girth_at(part) * _swell_at(part) * 1.7 * big))
	if form == Form.BODY:
		for i: int in _places.size():
			var place: Transform3D = mask_in_world(i)
			out.append(Transform3D(place.basis.orthonormalized().scaled_local(Vector3(HALF.x, HALF.y, HALF.x) * 2.0 * config.mask_size * big), place.origin))
	return out


func kind_of(i: int) -> int:
	return _kinds[i]


func kind_mesh(kind: int) -> Mesh:
	return _near[kind]


func mask_tall() -> float:
	return global_basis.y.length() * config.mask_size


## In mezzo alla bocca del volto grande, nel mondo.
func mouth_of_face() -> Vector3:
	return to_global(_face_frame() * (config.face_mouth * config.face_height))


## Un occhio di questa maschera, nel mondo; e se è una pupilla del volto grande.
func eye_of(i: int) -> Vector3:
	return mask_in_world(i) * (Vector3(0.0, 0.0, 0.2) if is_pupil(i) else Vector3(0.152 * (1.0 if i % 2 == 0 else -1.0), 0.085, 0.1))


func is_pupil(i: int) -> bool:
	return form == Form.FACE and _cells[i] < 0


## Le facce che cantano al colpo beat di una fila (le alte, il collo, le basse), al più many: prima chi guarda chi guarda.
func singers(beat: int, many: int) -> PackedInt32Array:
	return _nearest(range(_seats.size()).filter(func(i: int) -> bool: return _group_of(i) == beat % 3), many)


## Chi guarda davvero, nell'ordine in cui gli si accendono gli occhi: tutte, o nel volto grande many e i due occhi.
func gazers(many: int) -> PackedInt32Array:
	var all: Array = range(_seats.size())
	if form == Form.FACE:
		all = range(_cells.size() - 2).filter(func(i: int) -> bool: return _shown[i] > 0.9 and _cells[i] >= 0)
		var step: float = maxf(float(all.size()) / many, 1.0)
		all = range(mini(many, all.size())).map(func(k: int) -> int: return all[int(k * step)])
	all.sort_custom(func(a: int, b: int) -> bool: return _turns[a] < _turns[b])
	if form == Form.FACE:
		all.append_array([_cells.size() - 2, _cells.size() - 1])
	return PackedInt32Array(all)


func _nearest(all: Array, many: int) -> PackedInt32Array:
	all = all.filter(func(i: int) -> bool: return not _shed.is_loose(i))
	all.sort_custom(func(a: int, b: int) -> bool: return _places[a].origin.distance_squared_to(_eye) < _places[b].origin.distance_squared_to(_eye))
	return PackedInt32Array(all.slice(0, many))


## La forma di una maschera adesso; quella della sua mano, dove sta (sul corpo) e quanto c'è.
func mask_mesh(i: int) -> Mesh:
	return _crowds[_kinds[i]].mesh


func hand_mesh(i: int) -> Mesh:
	return _hands[_kinds[i]].mesh


func hand_place(i: int) -> Transform3D:
	return _limbs.place(i) if _limbs.is_free(i) else _hand_held(i)


## Un braccio che non sta reggendo la sua maschera: a terra, in volo o dentro la stoffa (allora non si vede).
func is_limp(i: int) -> bool:
	return _limbs.is_free(i)


func is_arm_gone(i: int) -> bool:
	return _limbs.is_gone(i)


# La mano al suo posto sulla stoffa, anche se la maschera è caduta e la sta cercando.
func _hand_held(i: int) -> Transform3D:
	var held: Transform3D = _held[i]
	if _groping[i] > 0.0:
		var clock: float = _seconds * config.grope_speed + i * 1.9
		var wild: float = deg_to_rad(config.grope) * _groping[i]
		held.basis *= Basis.from_euler(Vector3(sin(clock), 0.8 * cos(clock * 0.73), 0.6 * sin(clock * 1.31)) * wild)
		held.origin += Vector3(cos(clock * 0.9), sin(clock * 1.2), sin(clock * 0.7)) * config.grope_reach * _groping[i]
	return held


func is_loose(i: int) -> bool:
	return _shed.is_loose(i)


func faces_shown(i: int) -> float:
	return _shown[i]


## Un punto della strada del corpo adesso (0 = coda, 1 = cima), nel suo spazio, e quanto è grosso lì.
func spine_at(part: float) -> Vector3:
	return _along(_way, part)


func girth_at(part: float) -> float:
	var out: float = config.girth[0].y
	for i: int in range(1, config.girth.size()):
		if part >= config.girth[i - 1].x:
			out = remap(minf(part, config.girth[i].x), config.girth[i - 1].x, config.girth[i].x, config.girth[i - 1].y, config.girth[i].y)
	return out


## Quanti triangoli si disegnano, ombra esclusa.
func triangles() -> int:
	var out: int = _count(_sheath.mesh) + (_count(_shroud.mesh) if form == Form.FACE else 0)
	for many: MultiMesh in _crowds + _hands:
		out += _count(many.mesh) * many.visible_instance_count
	return out


## Il rilievo su cui sta: l'ombra ci si posa sopra.
func teach(terrain: TerrainData) -> void:
	for shadow: ShaderMaterial in _shadows:
		TerrainData.teach(terrain, shadow)


## Un numero degli shader del corpo (paint) o dell'ombra (shade).
func paint(what: StringName, value: Variant) -> void:
	for material: ShaderMaterial in _materials:
		material.set_shader_parameter(what, value)


func shade(what: StringName, value: Variant) -> void:
	for shadow: ShaderMaterial in _shadows:
		shadow.set_shader_parameter(what, value)


func _count(mesh: Mesh) -> int:
	var out: int = 0
	for surface: int in mesh.get_surface_count():
		out += (mesh.surface_get_arrays(surface)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	return out


func _dress(shader: Shader, cloth: Texture2D) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter(&"cloth", cloth)
	for what: StringName in [&"light_from", &"tone_dark", &"tone_middle", &"tone_light", &"steps", &"moon_direction", &"rim_color", &"rim_strength", &"rim_from", &"eye_boost"]:
		material.set_shader_parameter(what, config.get(what))
	var shadow: ShaderMaterial = ShaderMaterial.new()
	shadow.shader = shadow_shader
	shadow.set_shader_parameter(&"shadow_reach", config.shadow_reach)
	shadow.set_shader_parameter(&"shadow_color", config.shadow_color)
	shadow.set_shader_parameter(&"ground_height", config.shadow_lift)
	TerrainData.teach(null, shadow)
	material.next_pass = shadow
	_materials.append(material)
	_shadows.append(shadow)
	return material


# Chi sta dove, sempre uguale: i posti sul corpo e quelli nel volto grande.
func _lay_out() -> void:
	for i: int in config.neck_count:
		_seats.append(Vector2(config.neck_from - config.neck_step * i, config.neck_degrees[i % config.neck_degrees.size()]))
	for i: int in config.coil_count:
		_seats.append(Vector2(config.coil_from - config.coil_step * i, config.coil_degrees[i % config.coil_degrees.size()]))
	for i: int in face.count:
		_cells.append(i)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 4
	for i: int in range(_cells.size() - 1, 0, -1):
		_swap_cells(i, rng.randi_range(0, i))
	# Quella in ritardo finisce in mezzo al volto: è l'ultima a voltarsi.
	var middle: int = 0
	for i: int in _cells.size():
		if face.shown[_cells[i]] > 0.5 and face.cells[_cells[i]].length() < face.cells[_cells[middle]].length():
			middle = i
	_swap_cells(config.late, middle)
	var best: float = INF
	for i: int in _cells.size():
		var cell: int = _cells[i]
		var always: bool = i != config.late
		for look: int in Look.BLIND + 1:
			always = always and face.shown[look * face.count + cell] > 0.5 and face.lights[look * face.count + cell] <= 1.0
		if always and face.cells[cell].distance_to(DYED_SPOT) < best:
			best = face.cells[cell].distance_to(DYED_SPOT)
			_dyed_face = i
	_cells.append_array(PackedInt32Array([-1, -1]))
	for i: int in _cells.size():
		_crooked.append(deg_to_rad(clampf(rng.randfn(0.0, config.crooked), -2.0 * config.crooked, 2.0 * config.crooked)))
	var seen: PackedInt32Array = PackedInt32Array()
	seen.resize(KINDS)
	for i: int in _cells.size():
		var kind: int = ORDER[i % ORDER.size()] if i < _seats.size() else rng.randi_range(0, KINDS - 1)
		if _cells[i] < 0:
			kind = PUPIL
		_kinds.append(kind)
		_ranks.append(seen[kind])
		seen[kind] += 1
	_yaws.resize(_seats.size())
	_offs.resize(_seats.size())
	_outs.resize(_seats.size())
	_sides.resize(_seats.size())
	_looks.resize(_seats.size())
	_kept.resize(_seats.size())
	_swings.resize(_seats.size())
	_swing_goals.resize(_seats.size())
	_backs.resize(_seats.size())
	_twists.resize(_seats.size())
	_back_goals.resize(_seats.size())
	_backs.fill(BACKS[0])
	_back_goals.fill(BACKS[0])
	_shown.resize(_cells.size())
	_spots.resize(_cells.size())
	_deep.resize(_cells.size())
	_big.resize(_cells.size())
	_worn.resize(_cells.size())
	_glides.resize(_cells.size())
	_lit.resize(_cells.size())
	_skin.resize(_cells.size())
	_places.resize(_cells.size())
	_held.resize(_seats.size())
	_limp_in.resize(_seats.size())
	_groping.resize(_seats.size())
	_knocks.resize(_cells.size())
	var order: Array[int] = []
	for i: int in _cells.size():
		order.append(i)
		_turns.append(0.0)
	for i: int in range(order.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var kept: int = order[i]
		order[i] = order[j]
		order[j] = kept
	# Quelle del corpo si dividono fra loro i turni: se no col corpo verrebbero a scossoni.
	var body: int = 0
	for i: int in order:
		if i < _seats.size():
			_turns[i] = float(body) / (_seats.size() - 1)
			body += 1
	for k: int in order.size():
		if order[k] >= _seats.size():
			_turns[order[k]] = float(k) / (order.size() - 1)
	_past.resize(ceili(config.late_seconds / MEMORY_STEP))
	_past_turned.resize(_past.size())


func _swap_cells(a: int, b: int) -> void:
	var kept: int = _cells[a]
	_cells[a] = _cells[b]
	_cells[b] = kept


# Quello che succede in mezzo a un movimento.
func _happen(what: ChoirMove.Event) -> void:
	match what:
		ChoirMove.Event.DROP:
			_shed.drop(_places, _visible, _cloth_down(), is_dying())
			dropped.emit()
		ChoirMove.Event.GATHER:
			for i: int in _visible:
				_shed.recall(i, _places[i], _turns[i] * config.gather_wave, config.gather_seconds)
			# Le braccia le ha solo il corpo: il volto ha molte più facce.
			for i: int in _seats.size():
				_limbs.recall(i, _turns[i] * config.gather_wave * 0.6, config.limb_back_seconds)
				_limp_in[i] = INF
		ChoirMove.Event.LIMP:
			for i: int in _seats.size():
				_limp_in[i] = _turns[i] * config.limp_wave
		ChoirMove.Event.SLIDE:
			# Dalla coda in su: è da lì che risale quello che ingoia.
			for i: int in _seats.size():
				_limbs.slide(i, clampf(_seats[i].x + 0.12 * (_turns[i] - 0.5), 0.0, 1.0) * config.slide_wave, config.slide_seconds)
		ChoirMove.Event.ASSEMBLE:
			# Dentro la stoffa non ne è rimasta fuori nessuna: da qui sono quelle del volto, ancora nel buio.
			_wear(Form.FACE)
			_ease_face(INF)
			_ripples = true
			_ease_face(INF)
			changed_body.emit()


# La stoffa per terra, a palle: lì sopra non cade nessuna.
func _cloth_down() -> PackedVector4Array:
	var out: PackedVector4Array = PackedVector4Array()
	var road: PackedVector3Array = _ground()
	for k: int in STUFF:
		var part: float = float(k) / (STUFF - 1)
		var point: Vector3 = _along(road, part)
		out.append(Vector4(point.x, point.y, point.z, girth_at(part)))
	return out


func _ground() -> PackedVector3Array:
	return config.fallen if form == Form.FACE or _splitting else config.slump


# seconds = quanto è passato: le maschere si scostano piano (INF = subito al loro posto).
func _pose(seconds: float) -> void:
	if _splitting and form == Form.FACE and _mover.move == null:
		_splitting = false
		_wear(Form.FACE)
	_find_way()
	_pose_sheath()
	var now: PackedFloat32Array = _mover.now
	if form == Form.BODY:
		# Tutte a terra e la stoffa vuota: nessuna ha bisogno di un posto.
		var gone: bool = now[ChoirPose.EMPTY] > 0.7
		if not (gone and _shed.all_fallen(_visible)):
			for i: int in _seats.size():
				_places[i] = _on_body(i, _goal_of(i), seconds)
			_stack(seconds)
			for i: int in _seats.size():
				_held[i] = _places[i]
			_swing_arms(seconds)
		for i: int in _seats.size():
			_groping[i] = 0.0 if seconds == INF else move_toward(_groping[i], float(_shed.is_loose(i)), config.hand_speed * seconds)
		_move_limbs(seconds)
	if form == Form.FACE:
		_find_clear()
	for i: int in _visible:
		if form == Form.FACE:
			_places[i] = _on_face(i, _goal_of(i))
			if _shed.is_loose(i):
				_places[i] = _shed.place(i, _places[i])
		elif _shed.is_loose(i):
			_places[i] = _shed.place(i, _held[i])
		elif _splitting and _limbs.is_free(i):
			# La mano non la lascia: se la tira dietro dentro la stoffa.
			_places[i] = _limbs.place(i)
			_places[i].basis = _places[i].basis.scaled_local(Vector3.ONE * (0.001 if _limbs.is_gone(i) else 1.0))
		# Trasparenza a zero: il colore è solo quanta luce prende.
		var light: float = lerpf(config.coil_light, 1.0, _seats[i].x) if form == Form.BODY else 1.0
		var dye: Color = Color(light, light, light, 0.0)
		var gaze: float = lerpf(now[ChoirPose.EYES], 1.95, _wave(now[ChoirPose.LIT], _turns[i], config.lit_wave))
		if form == Form.FACE and _cells[i] < 0:
			dye = Color(config.pupil_color, TINTED)
		elif form == Form.FACE:
			var out: float = _surfaced(i)
			dye = Color(config.face_shadow.lerp(config.face_light, _lit[i]) * out * out, 0.0)
			gaze *= config.face_eyes
			# Più di uno: è un dente, e il resto è quanto è chiaro.
			if _lit[i] > 1.0:
				dye = Color(config.tooth_color * (_lit[i] - 1.0) * out * out, TINTED)
		if _marked and i == marked_one():
			dye = Color(_mark * (config.mark_light if form == Form.FACE else 1.0), TINTED)
		# Bocca e occhi stanno in un numero solo: la parte intera è la bocca in 64 passi, il resto gli occhi.
		var told: float = roundf(_mouth_of(i) * 64.0) + 0.5 * gaze
		_crowds[_kinds[i]].set_instance_transform(_ranks[i], _places[i])
		_crowds[_kinds[i]].set_instance_color(_ranks[i], dye)
		_crowds[_kinds[i]].set_instance_custom_data(_ranks[i], Color(told, 0.0, 0.0, 0.0))
		if form == Form.BODY:
			var hand: Transform3D = hand_place(i)
			var root: Vector3 = _limbs.root(i) if _limbs.is_free(i) else _root_of(i, hand, _backs[i])
			var swing: float = _limbs.swing(i) if _limbs.is_free(i) else _swings[i]
			if _limbs.is_free(i) and _limbs.is_gone(i):
				hand = Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), hand.origin)
			_hands[_kinds[i]].set_instance_transform(_ranks[i], hand)
			_hands[_kinds[i]].set_instance_color(_ranks[i], Color(light, light, light, fposmod(swing / TAU + 0.5, 1.0)))
			var twist: float = _twist(i, hand, root, swing, seconds == INF)
			_hands[_kinds[i]].set_instance_custom_data(_ranks[i], Color(twist + (TORN_AWAY if _limbs.is_free(i) else 0.0), root.x, root.y, root.z))
	_shroud.visible = form == Form.FACE and now[ChoirPose.RAISED] > 0.01
	_shroud.transform = _shroud_place(now[ChoirPose.RAISED])
	if form == Form.FACE and _splitting:
		_pose_holds(seconds == INF)
	if form == Form.FACE:
		# Il suo orlo resta dov'è quando il volto sta fermo, girato com'è adesso.
		var still: Transform3D = Transform3D(Basis(Vector3.UP, _face_turn()).scaled(Vector3.ONE * config.face_height), config.face_center)
		var root: Transform3D = _shroud.transform.affine_inverse() * still if now[ChoirPose.RAISED] > 0.99 else Transform3D.IDENTITY
		for layer: ShaderMaterial in [_shroud.material_override, _shroud.material_override.next_pass]:
			layer.set_shader_parameter(&"rooted", Projection(root))
	for material: ShaderMaterial in _materials + _shadows:
		material.set_shader_parameter(&"ground", global_position.y)


# Quanto è avanti in un'onda (0-1) chi ha questo turno: wide = quanto è sparpagliata.
func _wave(amount: float, turn: float, wide: float) -> float:
	return smoothstep(0.0, 1.0, clampf(amount * (1.0 + wide) - turn * wide, 0.0, 1.0))


# Quanto è di schiena una maschera (0-1): quella in ritardo si volta dopo, o quando glielo dice la posa.
func turned_of(i: int) -> float:
	var now: PackedFloat32Array = _mover.now
	if i == config.late:
		return smoothstep(0.0, 1.0, clampf(_past_turned[_past_turned.size() - 1] + now[ChoirPose.LATE_TURNED], 0.0, 1.0))
	var last: bool = now[ChoirPose.LATE_TURNED] < 0.0
	# Chi smette di guardarti lo fa uno alla volta, e solo lei resta.
	return _wave(now[ChoirPose.TURNED], _turns[i], config.lit_wave if last or is_dying() else config.turn_wave)


# Con chi canta.
func _group_of(i: int) -> int:
	return i % 3 if form == Form.FACE else (0 if _seats[i].x > 0.8 else (1 if i < config.neck_count else 2))


func _mouth_of(i: int) -> float:
	var now: PackedFloat32Array = _mover.now
	var group: int = _group_of(i)
	var murmur: float = now[ChoirPose.UNREST] * config.unrest_mouth * maxf(sin(_seconds * config.unrest_speed * (1.0 + 0.6 * _turns[i]) + i * 2.1), 0.0) if form == Form.FACE else 0.0
	return clampf(maxf(maxf(_open, murmur), now[ChoirPose.MOUTH_TOP + group]) + (now[ChoirPose.LATE_MOUTH] if i == config.late else 0.0) + (whisper if _marked and i == marked_one() else 0.0), 0.0, 1.0)


# La strada del corpo adesso: il collo va dove dice il movimento, il resto gli va dietro; vuoto, sta a terra.
func _find_way() -> void:
	var empty: float = _emptied(1.0)
	if empty >= 1.0:
		_way = ChoirPath.spread(_ground())
		return
	var alive: float = _mover.now[ChoirPose.ALIVE]
	var last: int = config.spine.size() - 1
	var coils: PackedVector3Array = config.spine.slice(0, config.neck_root + 1)
	for i: int in coils.size():
		coils[i] += _sway(i, last) * alive + _creep_wave(i)
	var neck: PackedVector3Array = _mover.neck.duplicate()
	for q: int in neck.size():
		var up: float = float(q) / (neck.size() - 1)
		neck[q] += _sway(lerpf(config.neck_root, last, up), last) * alive * (1.0 - _still * smoothstep(0.45, 1.0, up))
	_way = _path.laid(coils, neck)
	if empty > 0.0:
		var ground: PackedVector3Array = ChoirPath.spread(_ground())
		for i: int in _way.size():
			_way[i] = _way[i].lerp(ground[i], _emptied(float(i) / (_way.size() - 1)))


# Striscia sul posto e la cima ondeggia.
func _sway(i: float, last: int) -> Vector3:
	var high: float = pow(maxf(i / last - 0.6, 0.0) / 0.4, 2.0)
	return Vector3(sin(_seconds * 1.3 - i * 0.9), 0.0, 0.7 * cos(_seconds * 1.1 - i * 0.8)) * config.crawl + Vector3(sin(_seconds * 0.9), 0.16 * cos(_seconds * 0.63), 0.33 * cos(_seconds * 0.63)) * config.sway * high


# Le spire mentre striscia: un'onda che le percorre dalla cima alla coda, di lato e un po' in su.
func _creep_wave(i: float) -> Vector3:
	if _creeping <= 0.0:
		return Vector3.ZERO
	var turn: float = _crept * config.creep_wave * TAU / 4.0 + i * config.creep_turns
	var side: Vector3 = Vector3.UP.cross(_creep_way)
	return (side * sin(turn) * config.creep_side + Vector3.UP * maxf(cos(turn), 0.0) * config.creep_lift) * _creeping


func _pose_sheath() -> void:
	var count: int = _bones.get_bone_count()
	var across: Vector3 = Vector3.RIGHT
	for i: int in count:
		var part: float = float(i) / (count - 1)
		var empty: float = _emptied(part)
		var flat: float = lerpf(1.0, config.fallen_flat, empty)
		var way: Vector3 = _heading(part)
		across = (across - way * across.dot(way)).normalized()
		var turned: Vector3 = across
		if empty > 0.0:
			# Vuota si stende: il piatto sta sotto. Dalla parte più vicina a com'era, se no si avvita.
			var lying: Vector3 = Vector3.UP.cross(way).normalized()
			turned = across.slerp(lying if lying.dot(across) >= 0.0 else -lying, empty).normalized()
		var swell: float = _swell_at(part) + config.breath * sin(_seconds * config.breath_speed - part * 14.0) * (1.0 - empty) * _mover.now[ChoirPose.ALIVE]
		_bones.set_bone_pose(i, Transform3D(Basis(turned * swell, way.cross(turned) * swell * flat, way), _along(_way, part)))


# Quanto è vuota la stoffa a questa parte della strada: quando si trasforma si svuota dalla coda.
func _emptied(part: float) -> float:
	var empty: float = _mover.now[ChoirPose.EMPTY]
	if _splitting:
		return smoothstep(0.0, 1.0, clampf(empty * (1.0 + config.drain_wave) - part * config.drain_wave, 0.0, 1.0))
	return 1.0 if form == Form.FACE else empty


# Quanto è più grossa del solito la stoffa a una parte della strada: il gonfiore.
func _swell_at(part: float) -> float:
	var off: float = (part - _mover.now[ChoirPose.BULGE_AT]) / config.bulge_long
	return 1.0 + _mover.now[ChoirPose.BULGE] * exp(-off * off)


func _along(keys: PackedVector3Array, part: float) -> Vector3:
	return ChoirPath.along(keys, part)


func _heading(part: float) -> Vector3:
	return (_along(_way, minf(part + 0.02, 1.0)) - _along(_way, maxf(part - 0.02, 0.0))).normalized()


func _goal_of(i: int) -> Vector3:
	return _past[_past.size() - 1] if i == config.late else _aim


func _eye_rise() -> float:
	return (_eye - _along(config.spine, 0.7)).normalized().y


# Sulla stoffa, dalla parte di chi guarda, e voltata verso goal.
func _on_body(i: int, goal: Vector3, seconds: float) -> Transform3D:
	var seat: Vector2 = _seats[i]
	var spot: Vector3 = _along(_way, seat.x)
	var way: Vector3 = _heading(seat.x)
	var flat: float = sqrt(maxf(1.0 - _rise * _rise, 0.01))
	var out: Vector3 = Vector3(sin(_yaws[i]) * flat, _rise + 0.12, cos(_yaws[i]) * flat)
	var now: PackedFloat32Array = _mover.now
	# Attorno al bersaglio stanno dalla sua parte.
	var close: float = now[ChoirPose.INWARD] * smoothstep(0.62, 0.8, seat.x)
	# In fila lì in mezzo non ci stanno tutte: una sì e una no resta di fuori, dal lato opposto.
	var outer: bool = i % (config.neck_degrees.size() * 2) == config.neck_degrees.size()
	if close > 0.0:
		out = out.slerp((_mover.target() + Vector3.UP * 0.5 - spot).normalized(), close)
	out -= way * out.dot(way)
	var clear: float = out.length()
	out = out.normalized()
	if seconds != INF:
		# Dove la stoffa punta verso chi guarda non c'è un lato giusto: lì resta dal suo.
		var side: Vector3 = (_sides[i] - way * _sides[i].dot(way)).normalized()
		var most: float = config.side_most * seconds
		out = side.rotated(way, clampf(side.signed_angle_to(out, way) * (1.0 - exp(-config.side_speed * clear * seconds)), -most, most))
	_sides[i] = out
	# Strette attorno a qualcuno stanno più larghe, se no lì in mezzo non ci starebbero.
	if outer:
		out = out.rotated(way, PI * close)
	out = out.rotated(way, deg_to_rad(seat.y) * lerpf(1.0, config.inward_wide, close))
	_outs[i] = out
	var away: float = config.gap * (1.0 + config.gap_wild * sin(i * 2.4)) * (1.0 - 0.5 * now[ChoirPose.PRESS])
	var at: Vector3 = spot + out * (girth_at(seat.x) * _swell_at(seat.x) + away)
	at.y = maxf(at.y, config.lowest)
	if close > 0.0:
		# Il bersaglio è a un passo: se lo guardassero dritto si inclinerebbero una dentro l'altra.
		var together: Vector3 = (goal - _along(_way, 0.86)).normalized()
		# Chi è rimasta di fuori guarda gli altri.
		goal = at + (goal - at).normalized().lerp(out, close) if outer else at + (goal - at).normalized().lerp(together, config.together * close)
	_looks[i] = (goal - at).normalized()
	return Transform3D((_facing(at, goal, _crooked[i] + 0.03 * sin(_seconds * 1.1 + i * 2.0)) * _spun(i)).scaled_local(Vector3.ONE * config.mask_size), at)


# Di quanto una maschera è girata su sé stessa: di schiena, o perché ha preso un colpo.
func _spun(i: int, shown: float = 1.0) -> Basis:
	var side: float = 1.0 if _turns[i] > 0.5 else -1.0
	var yaw: float = PI * (1.0 - shown * (1.0 - turned_of(i))) * side
	var knock: float = 0.0
	if _knocked < config.knock_seconds:
		var u: float = _knocked / config.knock_seconds
		knock = deg_to_rad(config.knock) * _knocks[i] * (1.0 - u) * (0.6 + 0.4 * cos(u * 22.0)) * minf(u * 12.0, 1.0)
	return Basis(Vector3.UP, yaw + knock) * Basis(Vector3.BACK, knock * 0.5)


# Da dove esce il braccio che regge una maschera, nello spazio della sua mano: appena dentro la stoffa, un po'
# più giù.
func _root_of(i: int, hand: Transform3D, back: float) -> Vector3:
	var part: float = clampf(_seats[i].x - config.arm_back * back, 0.0, 1.0)
	return hand.affine_inverse() * (_along(_way, part) + _outs[i] * girth_at(part) * config.arm_root)


## Il braccio che regge una maschera sul corpo, nello spazio del modello: polso, gomito, spalla. Gli stessi
## conti di shaders/choir_arm.gdshaderinc.
func arm_of(i: int) -> PackedVector3Array:
	if not _limbs.is_free(i):
		return _arm(i, _swings[i], _backs[i])
	var place: Transform3D = _limbs.place(i)
	var side: float = GRIPS[_kinds[i]]
	return PackedVector3Array([place * config.wrist_of(side), elbow_of(place, _limbs.root(i), side, _limbs.swing(i)), place * _limbs.root(i)])


func _arm(i: int, swing: float, back: float) -> PackedVector3Array:
	var place: Transform3D = _hand_held(i)
	var side: float = GRIPS[_kinds[i]]
	var root: Vector3 = _root_of(i, place, back)
	return PackedVector3Array([place * config.wrist_of(side), elbow_of(place, root, side, swing), place * root])


## Il gomito di un braccio: place = la mano, root = la spalla nel suo spazio, side = da che parte sta la mano.
func elbow_of(place: Transform3D, root: Vector3, side: float, swing: float) -> Vector3:
	var wrist: Vector3 = config.wrist_of(side)
	var whole: Vector3 = root - wrist
	var reach: float = maxf(whole.length(), 0.01)
	var axis: Vector3 = whole / reach
	var down: Vector3 = (place.basis.transposed() * Vector3.DOWN).normalized()
	var high: float = place.origin.y * config.size
	var bend: Vector3 = (-down).lerp(down, smoothstep(config.arm_low.x, config.arm_low.y, high)) + Vector3(config.arm_bend.x * minf(side, 1.0), 0.0, config.arm_bend.y)
	bend = (bend - axis * bend.dot(axis)).normalized().rotated(axis, swing)
	var longer: float = maxf(config.arm_length, reach * 1.02)
	return place * (wrist + whole * 0.5 + bend * 0.5 * sqrt(longer * longer - reach * reach))


# Quanto si torce l'avambraccio: dal lato largo del polso (portato lungo il braccio) al cardine del gomito.
func _twist(i: int, place: Transform3D, root: Vector3, swing: float, afresh: bool) -> float:
	var grip: float = GRIPS[_kinds[i]]
	var wrist: Vector3 = config.wrist_of(grip)
	var elbow: Vector3 = place.affine_inverse() * elbow_of(place, root, grip, swing)
	var along: Vector3 = (elbow - wrist).normalized()
	var side: Vector3 = along.cross((elbow - (wrist + root) * 0.5).normalized()).normalized()
	var way: Vector3 = config.way_of(grip)
	var wide: Vector3 = config.wide_of(grip)
	wide -= (way + along) * wide.dot(along) / maxf(1.0 + way.dot(along), 0.15)
	var turn: float = atan2(wide.dot(along.cross(side)), wide.dot(side))
	if not afresh:
		turn = _twists[i] + angle_difference(_twists[i], turn)
		if absf(turn) > TWIST_MOST:
			turn -= TAU * signf(turn)
	_twists[i] = turn
	return turn


# Le braccia che non reggono: quelle a cui tocca cadono, e le altre vanno dove devono.
func _move_limbs(seconds: float) -> void:
	var cloth: PackedVector4Array = PackedVector4Array()
	for i: int in _seats.size():
		if _limp_in[i] != INF:
			_limp_in[i] -= seconds
			if _limp_in[i] <= 0.0:
				_limp_in[i] = INF
				if cloth.is_empty():
					cloth = _cloth_down()
				var hand: Transform3D = _hand_held(i)
				_limbs.drop(i, hand, hand * _root_of(i, hand, _backs[i]), _swings[i], _shed_spots(), cloth)
		if not _limbs.is_free(i):
			continue
		var held: Transform3D = _hand_held(i)
		var inside: PackedVector3Array = PackedVector3Array()
		for k: int in 5:
			inside.append(_along(_way, clampf(_seats[i].x - config.arm_back * _backs[i] - 0.035 * k, 0.0, 1.0)))
		_limbs.follow(i, held, held * _root_of(i, held, _backs[i]), _swings[i], inside)


func _shed_spots() -> PackedVector3Array:
	var out: PackedVector3Array = PackedVector3Array()
	for i: int in _visible:
		if _shed.is_loose(i):
			out.append(_shed.spot(i))
	return out


# Ogni braccio cerca dove mettere il gomito per girare attorno alle altre facce: pochi per volta, e piano.
func _swing_arms(seconds: float) -> void:
	var all: bool = seconds == INF
	# Mentre si muove cambia tutto più in fretta: ci pensano in di più, e si spostano prima.
	var hurry: bool = _mover.move != null
	for k: int in (_seats.size() if all else config.arm_thinks * (3 if hurry else 1)):
		var i: int = _thinking
		_thinking = (_thinking + 1) % _seats.size()
		var best: float = INF
		var was: Vector2 = Vector2(_swing_goals[i], _back_goals[i])
		for back: float in BACKS:
			# Se spostare il gomito non basta, esce dalla stoffa un po' più su o più giù.
			if back != BACKS[0] and best < 0.35:
				break
			for swing: float in SWINGS:
				# A parità resta dov'è, o dove cadrebbe da solo.
				var stays: bool = absf(angle_difference(swing, was.x)) < 0.1 and back == was.y
				var cost: float = _arm_cost(i, swing, back) + 0.04 * absf(swing) + (0.12 if not stays and not all else 0.0) + (0.0 if back == BACKS[0] else 0.1)
				if cost < best:
					best = cost
					_swing_goals[i] = swing
					_back_goals[i] = back
	for i: int in _seats.size():
		_backs[i] = _back_goals[i] if all else lerpf(_backs[i], _back_goals[i], 1.0 - exp(-config.arm_speed * 2.0 * seconds))
		_swings[i] = _swing_goals[i] if all else lerp_angle(_swings[i], _swing_goals[i], 1.0 - exp(-config.arm_speed * (3.0 if turned_of(i) > 0.05 or hurry else 1.0) * seconds))


# Quanto questo braccio, col gomito lì, passa vicino alle facce delle altre o finisce sotto terra.
func _arm_cost(i: int, swing: float, back: float) -> float:
	var arm: PackedVector3Array = _arm(i, swing, back)
	var clear: float = config.arm_clear * config.mask_size
	var cost: float = maxf(0.12 - arm[1].y, 0.0) * 20.0
	for j: int in _seats.size():
		# La sua no, se non è di schiena: allora il braccio ci deve girare attorno.
		if j == i and turned_of(i) < 0.2:
			continue
		if _places[j].origin.distance_squared_to(arm[1]) > 2.2:
			continue
		# Una faccia è alta: due palle, una sulla fronte e una sul mento.
		for high: float in [0.2, -0.22]:
			var face: Vector3 = _places[j] * Vector3(0.0, high, 0.1)
			for bone: int in 2:
				var away: float = Geometry3D.get_closest_point_to_segment(face, arm[bone], arm[bone + 1]).distance_to(face)
				cost += maxf(1.0 - away / clear, 0.0) * 3.0
	return cost


# Dalla più lontana alla più vicina a chi guardano: ognuna si scosta in avanti finché non tocca né la
# stoffa né quelle che copre.
func _stack(seconds: float) -> void:
	var way: Vector3 = (_aim - _along(_way, 0.6)).normalized()
	var order: Array[int] = []
	for i: int in _seats.size():
		order.append(i)
	# A parità sta davanti chi è più in alto sul corpo: così due vicine non si scambiano di continuo.
	# Chi stringe il bersaglio conta nel verso di lui, che può essere tutt'altro.
	var tip: Vector3 = _along(_way, 0.86)
	var inward: Vector3 = (_mover.target() + Vector3.UP * 0.5 - tip).normalized().lerp(way, 1.0 - _mover.now[ChoirPose.INWARD]).normalized()
	var ranks: PackedFloat32Array = PackedFloat32Array()
	for i: int in _seats.size():
		var out: Vector3 = _places[i].origin - tip
		ranks.append(lerpf(out.dot(way), out.dot(inward), smoothstep(0.62, 0.8, _seats[i].x)) - i * STEADY)
	order.sort_custom(func(a: int, b: int) -> bool: return ranks[a] < ranks[b])
	var cloth: PackedVector4Array = PackedVector4Array()
	for k: int in STUFF:
		var point: Vector3 = _along(_way, float(k) / (STUFF - 1))
		cloth.append(Vector4(point.x, point.y, point.z, girth_at(float(k) / (STUFF - 1)) * _swell_at(float(k) / (STUFF - 1)) + config.gap * 0.2))
	var wide: float = config.mask_size * HALF.x * 2.0
	var tall: float = config.mask_size * HALF.y * 2.0 * 1.06
	var blend: float = 1.0 - exp(-config.lift_speed * seconds)
	var settled: PackedInt32Array = PackedInt32Array()
	for i: int in order:
		# Dove andrebbe: fuori dalla stoffa, poi davanti a chi c'è già, e da capo finché vanno bene tutte e due.
		var place: Transform3D = _places[i]
		# Di schiena la mano è dall'altra parte, e sporge.
		var room: float = wide * (1.0 + 0.3 * turned_of(i))
		for again: int in ROUNDS:
			place.origin += _off_cloth(place, cloth)
			# Nel verso in cui guarderebbe: chi è di schiena si scosta anche lei in fuori, non nella stoffa.
			var facing: Vector3 = _looks[i]
			var lift: float = _over_others(place, facing, settled, room, tall)
			if lift == 0.0:
				break
			place.origin += facing * lift
		_offs[i] = _offs[i].lerp((place.origin - _places[i].origin).limit_length(config.most_lift), blend)
		_places[i].origin += _offs[i]
		# Mentre si sposta può ancora sfiorare la stoffa: quella non la tocca mai.
		_places[i].origin += _off_cloth(_places[i], cloth)
		_places[i].origin.y = maxf(_places[i].origin.y, config.lowest)
		# Comunque vada, sulla stoffa si scivola: mai un salto.
		var spot: Vector3 = _along(_way, _seats[i].x)
		var to: Vector3 = _places[i].origin - spot
		if seconds != INF:
			to = _kept[i] + (to - _kept[i]).limit_length(config.shift_most * seconds)
			_places[i].origin = spot + to
			_places[i].origin.y = maxf(_places[i].origin.y, config.lowest)
		_kept[i] = to
		settled.append(i)


# Di quanto si alza, nel verso facing, per stare davanti a quelle già a posto che le stanno sotto.
func _over_others(place: Transform3D, facing: Vector3, settled: PackedInt32Array, wide: float, tall: float) -> float:
	var lift: float = 0.0
	for j: int in settled:
		var apart: Vector3 = _places[j].origin - place.origin
		if apart.length_squared() > 1.2 * tall * tall:
			continue
		var deep: float = apart.dot(facing)
		var aside: Vector3 = apart - facing * deep
		var up: float = aside.y / maxf(sqrt(1.0 - facing.y * facing.y), 0.3)
		# Un ovale squadrato: la fronte è larga, e gli angoli di due vicine si toccano prima di un'ellisse.
		var over: float = 1.0 - pow(pow(sqrt(maxf(aside.length_squared() - up * up, 0.0)) / wide, SQUARE) + pow(absf(up) / tall, SQUARE), 1.0 / SQUARE)
		if over > 0.0:
			lift = maxf(lift, deep + config.tile * config.mask_size * sqrt(minf(over * 6.0, 1.0)))
	return lift


# Di quanto va spostata perché il suo contorno esca dalla stoffa, anche da quella di un'altra spira: via
# dal punto in cui è più dentro, qualche volta di seguito.
func _off_cloth(place: Transform3D, cloth: PackedVector4Array) -> Vector3:
	var moved: Vector3 = Vector3.ZERO
	var near: Array[Vector4] = []
	for ball: Vector4 in cloth:
		if place.origin.distance_squared_to(Vector3(ball.x, ball.y, ball.z)) < pow(ball.w + config.mask_size * 0.5 + 0.3, 2.0):
			near.append(ball)
	for again: int in PUSHES:
		var deepest: float = 0.0
		var push: Vector3 = Vector3.ZERO
		for point: Vector3 in RIM:
			var at: Vector3 = place * point + moved
			for ball: Vector4 in near:
				var from: Vector3 = at - Vector3(ball.x, ball.y, ball.z)
				var deep: float = ball.w - from.length()
				if deep > deepest:
					deepest = deep
					push = from.normalized() * deep
		if deepest == 0.0:
			break
		moved += push
		moved.y = maxf(moved.y, config.lowest - place.origin.y)
	return moved


# Verso dove è girato il volto: chi guarda, o il bersaglio.
func _face_turn() -> float:
	var to: Vector3 = _mover.target()
	return lerp_angle(_face_yaw, atan2(to.x, to.z), _mover.now[ChoirPose.AIMED])


# Dove sta il volto adesso: gira e si china attorno a dove tocca terra.
func _face_frame() -> Transform3D:
	var now: PackedFloat32Array = _mover.now
	var to: Vector3 = _mover.target()
	var turn: Basis = Basis(Vector3.UP, _face_turn())
	var side: Vector3 = Vector3.UP.cross(to.normalized())
	var foot: Vector3 = config.face_center + Vector3.DOWN * FOOT * config.face_height + side * now[ChoirPose.FACE_SIDE] + Vector3.UP * now[ChoirPose.FACE_UP] + to * now[ChoirPose.FACE_WAY]
	var lean: Basis = turn * Basis(Vector3.RIGHT, deg_to_rad(now[ChoirPose.PITCH]))
	return Transform3D(lean, foot + lean * (Vector3.UP * FOOT * config.face_height))


# Il cappuccio: col volto, o ancora steso per terra dietro di lui (raised da 0 a 1).
func _shroud_place(raised: float) -> Transform3D:
	var frame: Transform3D = _face_frame()
	if _splitting:
		# Si apre in cima al collo, una fessura, e da lì cresce fino a terra.
		var wide: float = clampf((raised - config.hood_slit * raised * (1.0 - raised)) , 0.0, 1.2)
		var open: Vector3 = Vector3(lerpf(config.hood_from.y, 1.0, wide), lerpf(config.hood_from.x, 1.0, raised), lerpf(config.hood_from.z, 1.0, raised)) * config.face_height
		var tip: Vector3 = _along(_way, 0.97) + frame.basis.z * girth_at(0.97) * 0.5
		return Transform3D(frame.basis * Basis.from_scale(open), tip.lerp(frame.origin, smoothstep(0.0, 1.0, raised)))
	var up: Vector3 = Vector3.UP * FOOT * config.face_height
	var lain: Basis = frame.basis * Basis(Vector3.RIGHT, -deg_to_rad(84.0) * (1.0 - raised))
	var big: float = config.face_height * lerpf(0.55, 1.0, raised)
	return Transform3D(lain * Basis.from_scale(Vector3(big, big, big * lerpf(0.16, 1.0, raised))), frame * -up + lain * (Vector3.UP * FOOT * big))


# Al suo posto nel volto grande: la faccia verso goal (e un po' come la pelle lì sotto), o voltata.
func _on_face(i: int, goal: Vector3) -> Transform3D:
	var frame: Transform3D = _face_frame()
	var eye: int = _worn[i] * 2 + (1 if i == _cells.size() - 1 else 0)
	var spot: Vector2 = _spots[i] + (_pupil_shift(eye, frame) if _cells[i] < 0 else Vector2.ZERO)
	var near: float = _nearness(_deep[i])
	spot = spot.lerp(_clear_from.lerp(spot, near), config.face_clear)
	var at: Vector3 = frame * (Vector3(spot.x, spot.y, _deep[i]) * config.face_height)
	var way: Vector3 = (goal - at).normalized().lerp(frame.basis * _skin[i], 0.0 if _cells[i] < 0 else config.face_follow)
	var out: float = _surfaced(i)
	if out < 1.0:
		at -= frame.basis.z * config.surface_deep * config.face_height * (1.0 - out)
	var unrest: float = _mover.now[ChoirPose.UNREST] * config.unrest_look
	if unrest > 0.0:
		var clock: float = _seconds * config.unrest_speed * (0.6 + 0.7 * _turns[i]) + i * 1.7
		way += frame.basis * Vector3(sin(clock), 0.7 * sin(clock * 0.77 + 2.0), 0.0) * unrest
	# Di lato più di tanto no: entrerebbe nelle vicine.
	var ahead: Vector3 = frame.basis.z
	var off: float = way.angle_to(ahead)
	if off > deg_to_rad(config.face_aside):
		way = ahead.slerp(way.normalized(), deg_to_rad(config.face_aside) / off)
	# Di schiena il naso va all'indietro: un filo più piccola, se no tocca chi ha dietro.
	var size: float = face.size * config.face_height * (config.pupil_scale * face.pupils[eye] if _cells[i] < 0 else config.face_scale * _big[i]) * lerpf(1.0, near, config.face_clear) * (1.0 - config.face_back * turned_of(i)) * (lerpf(config.surface_small, 1.0, out) if out > 0.0 else 0.0001)
	return Transform3D((_facing(at, at + way, _crooked[i] * 0.6) * _spun(i, smoothstep(0.0, 1.0, _shown[i]))).scaled_local(Vector3.ONE * size), at)


# Da dove si guarda il volto, nelle sue misure: di lato e da vicino non più di tanto.
func _find_clear() -> void:
	var eye: Vector3 = _face_frame().affine_inverse() * _eye / config.face_height - Vector3.BACK * face.middle
	var far: float = maxf(eye.length(), config.face_clear_near)
	var way: Vector3 = eye.normalized()
	var off: float = way.angle_to(Vector3.BACK)
	var most: float = deg_to_rad(config.face_clear_side)
	if off > most:
		# Oltre il limite tornano piano al loro posto: di fianco e da dietro il volto è fermo.
		var turn: float = most * (1.0 - smoothstep(most, PI * 0.6, off))
		way = Vector3.BACK.slerp(Vector3(way.x, way.y, maxf(way.z, 0.01)).normalized(), turn / maxf(Vector3.BACK.angle_to(Vector3(way.x, way.y, maxf(way.z, 0.01)).normalized()), 0.01))
	_clear_from = Vector2(way.x, way.y) * far
	_clear_far = way.z * far


# Quanto si allontana dal punto da cui la si guarda chi sta a questa profondità (1 = è sul piano del disegno).
func _nearness(deep: float) -> float:
	return (_clear_far - (deep - face.middle)) / _clear_far


# Quanto è affiorata dal buio (0-1): dal centro all'orlo, ma non in fila.
func _surfaced(i: int) -> float:
	var filled: float = _mover.now[ChoirPose.FILLED]
	if filled >= 1.0 or not _splitting:
		return 1.0
	var turn: float = lerpf(clampf(_spots[i].length() / 0.5, 0.0, 1.0), _turns[i], config.surface_wild)
	return _wave(filled, turn, config.surface_wave)


# Le mani che aprono il cappuccio da dentro: vengono dal buio, si aggrappano all'orlo e tirano.
func _pose_holds(afresh: bool) -> void:
	var grip: float = _mover.now[ChoirPose.GRIP]
	var hood: Transform3D = _shroud.transform
	var middle: Vector3 = hood.origin
	for i: int in _seats.size():
		var many: MultiMesh = _hands[_kinds[i]]
		var u: float = _wave(grip, _turns[i], config.hold_wave) if i * 2 < face.holds.size() else 0.0
		if u <= 0.0:
			many.set_instance_transform(_ranks[i], Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), middle))
			continue
		var crest: Vector3 = hood * face.holds[i * 2]
		var inner: Vector3 = hood * face.holds[i * 2 + 1]
		var ahead: Vector3 = (crest - inner).normalized()
		var away: Vector3 = crest - middle
		away = (away - ahead * away.dot(ahead)).normalized()
		# La stoffa sta dove di solito sta la maschera: l'orlo è il suo bordo, fuori è la faccia.
		var side: float = GRIPS[_kinds[i]]
		var turn: Basis = Basis(ahead.cross(away), ahead, away) if side > 1.5 else Basis(ahead * side, away.cross(ahead * side), away)
		var size: float = config.mask_size * config.hold_size * lerpf(0.6, 1.0, u)
		var clock: float = _seconds * 23.0 + i * 2.3
		turn = turn * Basis(Vector3.UP, deg_to_rad(config.hold_tremble) * sin(clock) * u) * Basis.from_scale(Vector3.ONE * size)
		var at: Vector3 = crest - ahead * size * (HALF.y if side > 1.5 else HALF.x * 0.94)
		var dark: Vector3 = hood * (face.holds[i * 2 + 1] * Vector3(config.hold_in, config.hold_in, 0.0) + Vector3.FORWARD * config.hold_deep)
		var place: Transform3D = Transform3D(turn, dark.lerp(at, smoothstep(0.0, 1.0, u)))
		var root: Vector3 = place.affine_inverse() * dark
		many.set_instance_transform(_ranks[i], place)
		var light: float = lerpf(0.25, 1.0, u)
		many.set_instance_color(_ranks[i], Color(light, light, light, 0.5))
		many.set_instance_custom_data(_ranks[i], Color(_twist(i, place, root, 0.0, afresh) + FROM_DARK, root.x, root.y, root.z))


# Le pupille vanno, dentro gli occhi, dalla parte di chi guardano.
func _pupil_shift(eye: int, frame: Transform3D) -> Vector2:
	var to: Vector3 = frame.basis.inverse() * (_aim - frame.origin)
	return (Vector2(to.x, to.y) * 1.6 / maxf(to.length(), 0.01)).limit_length(1.0) * config.pupil_reach * face.eye_halves[eye]


func _facing(from: Vector3, to: Vector3, roll: float) -> Basis:
	var way: Vector3 = (to - from).normalized()
	return Basis(Vector3.UP, atan2(way.x, way.z)) * Basis(Vector3.RIGHT, -asin(clampf(way.y, -0.999, 0.999))) * Basis(Vector3.BACK, roll)


# Ogni maschera va verso l'espressione di adesso: chi si deve voltare si volta, e la pelle si muove.
# Che volto deve avere: quello chiesto, quello del movimento, o a riposo uno dopo l'altro.
func _wanted_look(seconds: float) -> int:
	if expression != Look.OWN:
		return expression
	if _mover.look >= 0:
		return _mover.look
	if _mover.move == null and seconds != INF:
		_rested += seconds
	return config.rest_looks[int(_rested / config.rest_look_seconds) % config.rest_looks.size()]


# Il volto cambia a onda: dove passa, chi deve spostarsi di poco ci scivola, e così il volto si muove come una
# pelle; chi va lontano, o non serve più, si volta e si rigira dove serve in quello nuovo, così non si attraversano.
func _ease_face(seconds: float) -> void:
	var wants: int = _wanted_look(seconds)
	if wants != _look:
		if _look == Look.STARE:
			_ripples = false
		_look = wants
		_changing = 0.0
		_from_left = not _from_left
	_changing += seconds
	var turn: float = seconds / config.face_flip
	for i: int in _cells.size():
		if _worn[i] != _look or seconds == INF:
			# Già di schiena, o appena finito di voltarsi: è al posto nuovo.
			if seconds == INF or _shown[i] <= 0.0 or turned_of(i) > 0.9:
				_worn[i] = _look
				_glides[i] = 0.0
			elif _changing > _front(_spots[i]) and _glides_to(i, _look):
				_worn[i] = _look
				_glides[i] = config.face_glide * 4.0
			elif _changing > _front(_spots[i]):
				_shown[i] = move_toward(_shown[i], 0.0, turn)
		var worn: int = _worn[i]
		# Chi scivola ci arriva piano; tutti gli altri sono al loro posto.
		var near: float = 1.0
		if _glides[i] > 0.0:
			_glides[i] -= seconds
			near = 1.0 - exp(-seconds / config.face_glide)
		if _cells[i] < 0:
			var eye: int = worn * 2 + (1 if i == _cells.size() - 1 else 0)
			_spots[i] = _spots[i].lerp(Vector2(face.eyes[eye].x, face.eyes[eye].y), near)
			_deep[i] = lerpf(_deep[i], face.eyes[eye].z + config.pupil_ahead, near)
			_skin[i] = Vector3.BACK
		else:
			var c: int = worn * face.count + _cells[i]
			_spots[i] = _spots[i].lerp(face.cells[c] + Vector2(0.0, -config.face_jaw * face.jaws[c] * _mover.now[ChoirPose.GAPE]), near)
			_deep[i] = lerpf(_deep[i], face.depths[c], near)
			_big[i] = lerpf(_big[i], face.sizes[c], near)
			_lit[i] = lerpf(_lit[i], face.lights[c], near)
			_skin[i] = _skin[i].lerp(face.normals[c], near)
		if worn == _look:
			var full: float = float(_has_eyes(worn)) if _cells[i] < 0 else face.shown[worn * face.count + _cells[i]]
			if seconds == INF:
				_shown[i] = full
			elif full < 1.0 or _changing > _front(_spots[i]) + config.face_flip:
				_shown[i] = move_toward(_shown[i], full, turn)


# Vero se il suo posto in quel volto è a un passo da dov'è, e lì si vede.
func _glides_to(i: int, look: int) -> bool:
	if _cells[i] < 0:
		return _has_eyes(look) and _shown[i] > 0.9
	var c: int = look * face.count + _cells[i]
	return face.shown[c] > 0.5 and _shown[i] > 0.9 and _spots[i].distance_to(face.cells[c]) < config.face_glide_most * face.size * face.sizes[c]


# Un volto senza occhi ha le orbite larghe zero.
func _has_eyes(look: int) -> bool:
	return face.eye_halves[look * 2].x > 0.0


# Quando l'onda passa di qui (secondi).
func _front(spot: Vector2) -> float:
	if _ripples:
		# La prima volta parte dagli occhi, che si aprono.
		var near: float = INF
		for side: int in 2:
			var eye: Vector3 = face.eyes[Look.STARE * 2 + side]
			near = minf(near, spot.distance_to(Vector2(eye.x, eye.y)))
		return config.ripple_seconds * clampf(near / 0.6, 0.0, 1.0)
	var part: float = clampf(spot.x / 0.84 + 0.5, 0.0, 1.0)
	return config.face_wave * (part if _from_left else 1.0 - part)
