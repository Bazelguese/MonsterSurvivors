class_name DuelSparks
extends Node3D
## I bagliori del duello col boss: stelle d'impatto, onde, fendenti, colonne di
## luce, e i colpi in volo (la testa luminosa con la scia). Sono quadrati
## rivolti alla camera, creati all'avvio e riusati (spark_pool in
## data/config/duel_stage.tres); il disegno lo fa lo shader duel_spark. Si
## accendono sopra a tutto, così il boss non li copre.

## Alone; stella d'impatto; onda; fendente; colonna di luce (dai piedi in su);
## colpo in volo; mirino che si chiude; luce che si raccoglie verso il centro.
enum Kind { HALO, STAR, RING, SLASH, BEAM, COMET, TARGET, DRAW }

const SHADER: Shader = preload("res://shaders/duel_spark.gdshader")
## Un colpo in volo: quante volte è più lungo che largo, e dove sta la testa
## nel suo disegno (0 = la coda, 1 = in punta).
const COMET_LENGTH: float = 3.6
const COMET_HEAD: float = 0.86
## Davanti ai segni a terra e alle figure.
const PRIORITY: int = 9


class Spark:
	var id: int = 0
	var kind: Kind = Kind.HALO
	var node: MeshInstance3D
	var on: bool = false
	var delay: float = 0.0
	var age: float = 0.0
	var seconds: float = 0.1
	var size: float = 1.0
	var from: Vector3 = Vector3.ZERO
	var to: Vector3 = Vector3.ZERO
	var arc: float = 0.0
	var eager: bool = false
	var holds: bool = false
	var roll: float = 0.0
	## Un colpo spostato o indebolito per strada (bend): da che punto, di quanto
	## si sposta, quanto si assottiglia.
	var gate: float = 1.0
	var push: Vector3 = Vector3.ZERO
	var thin: float = 1.0
	## Quanto è lontano dall'inizio della sua strada chi lo sta tirando (pull).
	var pulled: Vector3 = Vector3.ZERO
	var unseen: bool = false


## Quanto corrono (1 = normale).
var speed: float = 1.0

var _sparks: Array[Spark] = []
var _view: Basis = Basis.IDENTITY
var _strength: float = 1.0
var _last_id: int = 0


func setup(config: DuelStageConfig) -> void:
	_strength = config.flash_strength
	for k: int in config.spark_pool:
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = SHADER
		material.render_priority = PRIORITY
		var spark: Spark = Spark.new()
		spark.node = MeshInstance3D.new()
		spark.node.mesh = QuadMesh.new()
		spark.node.material_override = material
		spark.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		spark.node.visible = false
		add_child(spark.node)
		_sparks.append(spark)


func _process(delta: float) -> void:
	advance(delta)


func advance(delta: float) -> void:
	delta *= speed
	for spark: Spark in _sparks:
		if not spark.on:
			continue
		if spark.delay > 0.0:
			spark.delay -= delta
			if spark.delay > 0.0:
				continue
			spark.age = -spark.delay
		else:
			spark.age += delta
		if spark.age >= spark.seconds and not spark.holds:
			_off(spark)
		else:
			_show(spark)


## Si girano verso la camera.
func face(view: Basis) -> void:
	_view = view
	for spark: Spark in _sparks:
		if spark.on and spark.delay <= 0.0:
			_show(spark)


## Un bagliore in at (la colonna: i suoi piedi), grande size, per seconds secondi.
func flash(kind: Kind, at: Vector3, color: Color, size: float, seconds: float, delay: float = 0.0, roll: float = 0.0) -> void:
	var spark: Spark = _take(kind, color, size, seconds, delay)
	spark.from = at
	spark.to = at
	spark.roll = roll
	if delay <= 0.0:
		_show(spark)


## Un colpo che vola da from a to, largo width. arc = quanto si alza a metà
## strada; eager falso = va dritto, vero = aspetta e poi scatta; holds vero =
## arrivato resta lì finché non lo si ferma. Dà il suo numero, per stop e where.
func fly(from: Vector3, to: Vector3, color: Color, width: float, seconds: float, arc: float = 0.0, eager: bool = false, holds: bool = false) -> int:
	var spark: Spark = _take(Kind.COMET, color, width, seconds, 0.0)
	spark.from = from
	spark.to = to
	spark.arc = arc
	spark.eager = eager
	spark.holds = holds
	_show(spark)
	return spark.id


## Il colpo id, da along in poi (parte della strada, da 0 a 1), si sposta di push
## e si assottiglia fino a thin volte.
func bend(id: int, push: Vector3, along: float, thin: float) -> void:
	var spark: Spark = _find(id)
	if spark != null:
		spark.gate = along
		spark.push = push
		spark.thin = thin


## Il colpo id esce da at (la mano che cala), anche se si muove: poi, strada facendo, va sulla sua.
func pull(id: int, at: Vector3) -> void:
	var spark: Spark = _find(id)
	if spark != null:
		spark.pulled = at - spark.from


## A che parte del suo tempo un colpo che aspetta e poi scatta (eager) è arrivato
## ad along della strada.
static func time_at(along: float) -> float:
	return pow(along, 1.0 / 3.0)


## Dove passa il colpo id ad along della strada (INF = non c'è più).
func point_of(id: int, along: float) -> Vector3:
	var spark: Spark = _find(id)
	return _along(spark, along) if spark != null else Vector3.INF


## Toglie subito un colpo in volo.
func stop(id: int) -> void:
	var spark: Spark = _find(id)
	if spark != null:
		_off(spark)


## A che parte del suo tempo è il colpo id, da 0 a 1 (meno di zero = non c'è più).
func progress(id: int) -> float:
	var spark: Spark = _find(id)
	return minf(spark.age / spark.seconds, 1.0) if spark != null else -1.0


## Dov'è la testa di un colpo in volo (INF = non c'è più).
func where(id: int) -> Vector3:
	var spark: Spark = _find(id)
	return _point(spark, minf(spark.age / spark.seconds, 1.0)) if spark != null else Vector3.INF


func clear() -> void:
	for spark: Spark in _sparks:
		_off(spark)


## Il colpo id fa la sua strada senza farsi vedere: si vede la mano di chi lo dà.
func hide_bolt(id: int) -> void:
	var spark: Spark = _find(id)
	if spark != null:
		spark.unseen = true
		spark.node.visible = false


## Quanti sono in uso, anche quelli rimandati.
func alive() -> int:
	return _sparks.filter(func(spark: Spark) -> bool: return spark.on).size()


## Vero se c'è almeno un colpo in volo.
func flying() -> bool:
	return _sparks.any(func(spark: Spark) -> bool: return spark.on and spark.kind == Kind.COMET)


## Quanti si vedono adesso.
func lit() -> int:
	return _sparks.filter(func(spark: Spark) -> bool: return spark.node.visible).size()


# Un posto libero, o quello del più vecchio.
func _take(kind: Kind, color: Color, size: float, seconds: float, delay: float) -> Spark:
	var spark: Spark = null
	for other: Spark in _sparks:
		if not other.on:
			spark = other
			break
		if spark == null or other.id < spark.id:
			spark = other
	_last_id += 1
	spark.id = _last_id
	spark.kind = kind
	spark.on = true
	spark.delay = delay
	spark.age = 0.0
	spark.seconds = maxf(seconds, 0.01)
	spark.size = size
	spark.arc = 0.0
	spark.eager = false
	spark.holds = false
	spark.roll = 0.0
	spark.gate = 1.0
	spark.push = Vector3.ZERO
	spark.pulled = Vector3.ZERO
	spark.unseen = false
	spark.thin = 1.0
	spark.node.visible = false
	var material: ShaderMaterial = spark.node.material_override as ShaderMaterial
	material.set_shader_parameter(&"kind", kind)
	material.set_shader_parameter(&"color", ElectricUi.vivid(color))
	# I colpi in volo si vedono sempre: dicono quando parare.
	material.set_shader_parameter(&"amount", 1.0 if kind == Kind.COMET else _strength)
	return spark


func _find(id: int) -> Spark:
	for spark: Spark in _sparks:
		if spark.on and spark.id == id:
			return spark
	return null


func _off(spark: Spark) -> void:
	spark.on = false
	spark.node.visible = false


# Dov'è un colpo a questa parte del viaggio (da 0 a 1).
func _point(spark: Spark, share: float) -> Vector3:
	return _along(spark, share * share * share if spark.eager else share)


func _along(spark: Spark, along: float) -> Vector3:
	return spark.push * _bent(spark, along) + spark.pulled * (1.0 - along) * (1.0 - along) + spark.from.lerp(spark.to, along) + Vector3.UP * (spark.arc * 4.0 * along * (1.0 - along))


# Quanto è già stato spostato ad along della strada.
func _bent(spark: Spark, along: float) -> float:
	return smoothstep(spark.gate, 1.0, along) if along > spark.gate else 0.0


func _show(spark: Spark) -> void:
	if spark.unseen:
		return
	var share: float = clampf(spark.age / spark.seconds, 0.0, 1.0)
	var node: MeshInstance3D = spark.node
	if spark.kind == Kind.COMET:
		var head: Vector3 = _point(spark, share)
		# Sempre di piatto verso la camera, girato nel verso in cui va (anche
		# quando è ancora quasi fermo).
		var z: Vector3 = _view.z
		var along: float = share * share * share if spark.eager else share
		var x: Vector3 = _along(spark, along + 0.01) - _along(spark, along - 0.01)
		x -= z * x.dot(z)
		x = x.normalized() if x.length_squared() > 0.000001 else _view.x
		var size: float = spark.size * (lerpf(1.0, spark.thin, minf(_bent(spark, along) * 4.0, 1.0)))
		var length: float = size * COMET_LENGTH
		# Appena partito la scia è ancora corta.
		(node.material_override as ShaderMaterial).set_shader_parameter(&"trail", clampf(head.distance_to(spark.from + spark.pulled) / length + 0.12, 0.12, 1.0))
		node.transform = Transform3D(Basis(x * length, z.cross(x) * size, z), head - x * (length * (COMET_HEAD - 0.5)))
	elif spark.kind == Kind.BEAM:
		node.transform = Transform3D(_view.scaled_local(Vector3(spark.size * 0.5, spark.size, 1.0)), spark.from + _view.y * spark.size * 0.5)
	else:
		node.transform = Transform3D((_view * Basis(Vector3.BACK, spark.roll)).scaled_local(Vector3(spark.size, spark.size, 1.0)), spark.from)
	(node.material_override as ShaderMaterial).set_shader_parameter(&"share", share)
	node.visible = true
