class_name EvolutionLight
extends Node3D
## La luce della scena dell'evoluzione, la stessa per tutti i mostri: scintille che salgono dal prato, il corpo
## che diventa luce e cresce passando dalla sagoma di prima a quella nuova, poi tutto si apre come un'alba, con
## i fiori che sbocciano attorno. Sta nel riquadro della controfigura (rivolto alla telecamera, i piedi
## all'origine, 1 = un'unità del mondo) e muove anche i due corpi; i fiori stanno sul terreno.

const RAYS: Shader = preload("res://shaders/evolve_rays.gdshader")
const MOTE: Shader = preload("res://shaders/evolve_mote.gdshader")
const FLOWER: Shader = preload("res://shaders/evolve_flower.gdshader")
## Il foglio dei raggi, in grandezze del mostro nuovo, e dove sta: dietro, e un velo davanti (unità).
const SHEET: float = 6.0
const BEHIND: float = -0.4
const AHEAD: float = 0.35
## In quanti secondi una sagoma prende il posto dell'altra.
const SWAP: float = 0.11
## Fin dove arriva il cerchio, in grandezze del mostro, e in quanti secondi.
const RING_REACH: float = 2.6
const RING_SECONDS: float = 1.1
## Dove spuntano i fiori, fra questi due (in grandezze del mostro).
const FLOWERS_FROM: float = 0.5
const FLOWERS_TO: float = 2.3

var cast: EvolutionCast
var config: EvolutionSceneConfig
var terrain: TerrainData
## I due corpi e i loro materiali (shader evolve_body).
var old_body: RigBody
var new_body: RigBody
## Le loro ombre: un corpo di luce non ne fa.
var old_shade: ShaderMaterial
var new_shade: ShaderMaterial

var _old_skin: ShaderMaterial
var _new_skin: ShaderMaterial
var _old_scale: Vector3 = Vector3.ONE
var _new_scale: Vector3 = Vector3.ONE
var _back: ShaderMaterial
var _front: ShaderMaterial
var _sparks: ShaderMaterial
var _petals: ShaderMaterial
var _flowers: ShaderMaterial
var _clock: float = 0.0
var _light: float = 0.0
# Quanti cambi di sagoma sono passati, e da quanto l'ultimo.
var _swaps: int = 0
var _since_swap: float = 9.0
# Da quanti secondi la luce si è aperta (sotto zero = non ancora).
var _open: float = -1.0


func build() -> void:
	_old_skin = old_body.mesh_view.material_override as ShaderMaterial
	_new_skin = new_body.mesh_view.material_override as ShaderMaterial
	_old_scale = old_body.scale
	_new_scale = new_body.scale
	_back = _rays(BEHIND)
	_front = _rays(AHEAD)
	_sparks = _motes(config.spark_count, _star(0.045), config.cream, config.gold, false)
	_petals = _motes(config.petal_count, _petal(0.06), config.cream, config.warm, true)
	_plant()


## Un passo: at = secondi dentro il momento, share = a che punto è (0-1).
func step(phase: EvolutionTiming.Phase, at: float, share: float, delta: float) -> void:
	_clock += delta
	_since_swap += delta
	var strengths: Vector4 = config.light_strengths
	var halo: float = 0.0
	var wide: float = 0.3
	var rays: float = 0.0
	var reach: float = 0.5
	var veil: float = 0.0
	var sparks: float = 0.0
	var lift: float = 0.0
	match phase:
		EvolutionTiming.Phase.DESCEND:
			sparks = 0.45 * smoothstep(0.2, 1.0, share)
			_light = 0.15 * smoothstep(0.4, 1.0, share)
		EvolutionTiming.Phase.GLOW:
			var filled: float = smoothstep(0.0, 1.0, share)
			_old_skin.set_shader_parameter(&"lit", maxf(filled, 0.001))
			sparks = lerpf(0.45, 1.0, share)
			halo = 0.2 * filled
			wide = lerpf(0.12, 0.28, filled)
			rays = 0.12 * smoothstep(0.5, 1.0, share)
			_shadows(1.0 - filled)
			reach = 0.5
			lift = filled * 0.5
			_light = lerpf(0.15, strengths.x, filled)
		EvolutionTiming.Phase.CHANGE:
			_old_skin.set_shader_parameter(&"lit", 1.0)
			_new_skin.set_shader_parameter(&"lit", 1.0)
			while _swaps < cast.timing.beats.size() and at >= cast.timing.beats[_swaps]:
				_swaps += 1
				_since_swap = at - cast.timing.beats[_swaps - 1]
			sparks = 1.0
			halo = lerpf(0.2, 0.26, share) + 0.08 * exp(-_since_swap * 7.0)
			wide = lerpf(0.28, 0.34, share)
			rays = lerpf(0.12, 0.3, share)
			_shadows(0.0)
			reach = lerpf(0.5, 0.72, share)
			lift = lerpf(0.5, 1.0, smoothstep(0.0, 1.0, share))
			_light = lerpf(strengths.x, strengths.y, share)
		EvolutionTiming.Phase.BLOOM:
			_swaps = cast.timing.beats.size()
			_open = at
			var out: float = 1.0 - pow(1.0 - share, 2.0)
			_new_skin.set_shader_parameter(&"back", clampf(smoothstep(0.25, 1.0, share) * 0.6, 0.0, 1.0))
			halo = lerpf(0.26, 0.42, out)
			wide = lerpf(0.34, 0.5, out)
			veil = 0.22 * sin(PI * share)
			rays = lerpf(0.3, 0.8, out)
			_shadows(share * 0.6)
			reach = lerpf(0.72, 1.0, out)
			lift = 1.0 - smoothstep(0.3, 1.0, share)
			_light = lerpf(strengths.y, strengths.z, out)
		EvolutionTiming.Phase.SHOWN:
			_open = cast.timing.bloom + at
			_new_skin.set_shader_parameter(&"back", lerpf(0.6, 1.0, smoothstep(0.0, 0.35, share)))
			var fades: float = smoothstep(0.1, 1.0, share)
			halo = lerpf(0.42, 0.18, fades)
			wide = 0.5
			rays = lerpf(0.8, 0.4, fades)
			_shadows(lerpf(0.6, 1.0, minf(share * 3.0, 1.0)))
			reach = 1.0
			_light = lerpf(strengths.z, strengths.w, fades)
		EvolutionTiming.Phase.NAMED:
			_open = cast.timing.bloom + cast.timing.shown + at
			_new_skin.set_shader_parameter(&"lit", 0.0)
			_new_skin.set_shader_parameter(&"back", 0.0)
			halo = lerpf(0.2, 0.12, share)
			wide = 0.5
			rays = lerpf(0.4, 0.22, share)
			reach = 1.0
			_light = strengths.w
	if phase <= EvolutionTiming.Phase.BLOOM:
		_pose(phase, share, lift)
	for sheet: ShaderMaterial in [_back, _front] as Array[ShaderMaterial]:
		sheet.set_shader_parameter(&"clock", _clock)
		sheet.set_shader_parameter(&"halo", halo if sheet == _back else veil)
		sheet.set_shader_parameter(&"wide", wide if sheet == _back else wide * 0.8)
	_back.set_shader_parameter(&"rays", rays)
	_back.set_shader_parameter(&"reach", reach)
	_sparks.set_shader_parameter(&"amount", sparks)
	for many: ShaderMaterial in [_sparks, _petals] as Array[ShaderMaterial]:
		many.set_shader_parameter(&"clock", _clock)
		many.set_shader_parameter(&"burst", _open)
	_flowers.set_shader_parameter(&"clock", _clock)
	_flowers.set_shader_parameter(&"ring", ring() * RING_REACH * _tall())


## Quanta luce fa adesso (0 = niente).
func light() -> float:
	return _light


## Fin dove è arrivato il cerchio sul terreno (0-1) e quanto è acceso.
func ring() -> float:
	return 1.0 - pow(1.0 - clampf(_open / RING_SECONDS, 0.0, 1.0), 2.0) if _open >= 0.0 else 0.0


func ring_power() -> float:
	return 0.55 * (1.0 - smoothstep(0.35, 1.0, _open / RING_SECONDS)) if _open >= 0.0 else 0.0


## La scena è passata alla schermata: il corpo nuovo com'è davvero, e nient'altro.
func finish() -> void:
	visible = false
	_light = 0.0
	_open = -1.0
	old_body.visible = false
	new_body.visible = true
	new_body.scale = _new_scale
	new_body.position = Vector3.ZERO
	_shadows(1.0)
	_new_skin.set_shader_parameter(&"lit", 0.0)
	_new_skin.set_shader_parameter(&"back", 0.0)


## Quale sagoma si vede (quella che resta, se si stanno dando il cambio).
func shows_new() -> bool:
	return _swaps % 2 == 1


# --- I due corpi ---

func _shadows(strength: float) -> void:
	for shade: ShaderMaterial in [old_shade, new_shade] as Array[ShaderMaterial]:
		if shade != null:
			shade.set_shader_parameter(&"gone", 1.0 - strength)


# Crescono insieme, alti uguale: così passando dall'una all'altra è uno solo che cambia.
func _pose(phase: int, share: float, lift: float) -> void:
	var grown: float = 0.0
	if phase == EvolutionTiming.Phase.CHANGE:
		grown = smoothstep(0.0, 1.0, share)
	elif phase > EvolutionTiming.Phase.CHANGE:
		grown = 1.0
	var tall: float = lerpf(cast.old_size.y, cast.new_size.y, grown)
	var swap: float = clampf(_since_swap / SWAP, 0.0, 1.0)
	var beat: float = config.pulse * exp(-_since_swap * 9.0)
	for body: RigBody in [old_body, new_body] as Array[RigBody]:
		var stays: bool = (body == new_body) == shows_new()
		body.visible = stays or swap < 1.0
		if not body.visible:
			continue
		var own: float = cast.new_size.y if body == new_body else cast.old_size.y
		var size: float = tall / own * (lerpf(0.86, 1.0, 1.0 - pow(1.0 - swap, 2.0)) + beat if stays else lerpf(1.0, 0.7, swap))
		body.scale = (_new_scale if body == new_body else _old_scale) * size
		# Si gonfia attorno al suo centro, e intanto sta sollevato.
		body.position = Vector3(0.0, lift * config.float_height * cast.new_size.y + (tall - own * size) * 0.5, 0.0 if stays else -0.02)


# --- I pezzi ---

func _tall() -> float:
	return maxf(cast.new_size.x, cast.new_size.y)


func _rays(ahead: float) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = RAYS
	material.set_shader_parameter(&"cream", config.cream)
	material.set_shader_parameter(&"warm", config.warm)
	material.set_shader_parameter(&"feet", -cast.new_size.y * 0.55 / (SHEET * _tall() * 0.5))
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE * SHEET * _tall()
	_add(quad, material).position = Vector3(0.0, cast.new_size.y * 0.55, ahead)
	return material


func _motes(count: int, shape: ArrayMesh, hot: Color, cool: Color, petals: bool) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = MOTE
	material.set_shader_parameter(&"hot", hot)
	material.set_shader_parameter(&"cool", cool)
	material.set_shader_parameter(&"petals", petals)
	material.set_shader_parameter(&"heart", Vector3(0.0, cast.new_size.y * 0.55, 0.0))
	material.set_shader_parameter(&"tall", _tall())
	material.set_shader_parameter(&"life", 3.4 if petals else 2.6)
	var many: MultiMesh = _many(shape, count, false)
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = 11 if petals else 5
	for k: int in count:
		many.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * dice.randf_range(0.5, 1.2)), Vector3.ZERO))
		many.set_instance_custom_data(k, Color(dice.randf(), dice.randf(), dice.randf(), dice.randf()))
	_add_many(many, material, self)
	return material


# I fiori, ognuno al suo posto sul terreno, girati verso chi guarda.
func _plant() -> void:
	_flowers = ShaderMaterial.new()
	_flowers.shader = FLOWER
	var many: MultiMesh = _many(_flower(), config.flower_count, true)
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = 23
	var turn: float = global_rotation.y
	for k: int in config.flower_count:
		var far: float = lerpf(FLOWERS_FROM, FLOWERS_TO, sqrt(dice.randf())) * _tall()
		var way: float = dice.randf() * TAU
		var spot: Vector2 = cast.at + Vector2(sin(way), cos(way)) * far
		var basis: Basis = Basis(Vector3.UP, turn + dice.randf_range(-0.6, 0.6)).scaled(Vector3.ONE * dice.randf_range(0.6, 1.25) * clampf(_tall() * 0.08, 0.13, 0.28))
		many.set_instance_transform(k, Transform3D(basis, TerrainData.ground(terrain, spot)))
		many.set_instance_custom_data(k, Color(far, dice.randf(), 0.0, 0.0))
		many.set_instance_color(k, config.flowers[k % config.flowers.size()])
	var view: MultiMeshInstance3D = _add_many(many, _flowers, self)
	view.top_level = true
	view.global_transform = Transform3D.IDENTITY


func _many(shape: ArrayMesh, count: int, colored: bool) -> MultiMesh:
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.use_colors = colored
	many.mesh = shape
	many.instance_count = count
	return many


func _add_many(many: MultiMesh, material: ShaderMaterial, parent: Node3D) -> MultiMeshInstance3D:
	var view: MultiMeshInstance3D = MultiMeshInstance3D.new()
	view.multimesh = many
	view.material_override = material
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.extra_cull_margin = 12.0
	parent.add_child(view)
	return view


func _add(mesh: Mesh, material: ShaderMaterial) -> MeshInstance3D:
	var view: MeshInstance3D = MeshInstance3D.new()
	view.mesh = mesh
	view.material_override = material
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(view)
	return view


# Una stellina a quattro punte.
func _star(size: float) -> ArrayMesh:
	var ring_: PackedVector2Array = PackedVector2Array()
	for k: int in 8:
		ring_.append(Vector2.from_angle(TAU * k / 8.0) * size * (1.0 if k % 2 == 0 else 0.27))
	return _fan(ring_)


# Un petalo: una goccia appena storta.
func _petal(size: float) -> ArrayMesh:
	return _fan(PackedVector2Array([Vector2(0.0, 1.0) * size, Vector2(0.45, 0.45) * size, Vector2(0.5, -0.15) * size, Vector2(0.12, -0.9) * size, Vector2(-0.3, -0.35) * size, Vector2(-0.36, 0.35) * size]))


func _fan(border: PackedVector2Array) -> ArrayMesh:
	var points: PackedVector3Array = PackedVector3Array([Vector3.ZERO])
	var order: PackedInt32Array = PackedInt32Array()
	for k: int in border.size():
		points.append(Vector3(border[k].x, border[k].y, 0.0))
		order.append_array([0, k + 1, (k + 1) % border.size() + 1])
	return _mesh(points, PackedVector2Array(), order)


# Un fiore alto 1: il gambo, cinque petali rivolti in su e verso chi guarda, il cuore. UV: vedi lo shader.
func _flower() -> ArrayMesh:
	var points: PackedVector3Array = PackedVector3Array([Vector3(-0.035, 0.0, 0.0), Vector3(0.035, 0.0, 0.0), Vector3(0.0, 0.8, 0.0)])
	var parts: PackedVector2Array = PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
	var order: PackedInt32Array = PackedInt32Array([0, 1, 2])
	var face: Transform3D = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-38.0)), Vector3(0.0, 0.8, 0.0))
	for k: int in 5:
		var spin: Transform3D = face * Transform3D(Basis(Vector3.BACK, TAU * k / 5.0), Vector3.ZERO)
		var first: int = points.size()
		for corner: Vector2 in [Vector2(0.0, 0.06), Vector2(0.17, 0.26), Vector2(0.09, 0.46), Vector2(-0.09, 0.46), Vector2(-0.17, 0.26)] as Array[Vector2]:
			points.append(spin * Vector3(corner.x, corner.y, 0.05 * corner.y))
			parts.append(Vector2(1.0, clampf(corner.y / 0.4, 0.0, 1.0)))
		order.append_array([first, first + 1, first + 2, first, first + 2, first + 3, first, first + 3, first + 4])
	var middle: int = points.size()
	for k: int in 6:
		points.append(face * Vector3(cos(TAU * k / 6.0) * 0.1, sin(TAU * k / 6.0) * 0.1, 0.05))
		parts.append(Vector2(0.5, 0.0))
		if k >= 2:
			order.append_array([middle, middle + k - 1, middle + k])
	return _mesh(points, parts, order)


func _mesh(points: PackedVector3Array, parts: PackedVector2Array, order: PackedInt32Array) -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	if not parts.is_empty():
		arrays[Mesh.ARRAY_TEX_UV] = parts
	arrays[Mesh.ARRAY_INDEX] = order
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
