class_name DuelVoice
extends Node3D
## La voce del boss quando colpisce da lontano (il latrato del Padrone, scelto da Davide il
## 2026-12-28: "la sua voce"): niente di solido, è l'urlo che arriva. Gusci d'aria escono dalla gola
## uno dietro l'altro e si allargano fino al bersaglio; dove passano saltano schegge e brace, e la
## radura si corica (called: DuelScenery.gust). È un pezzo di DuelBoss, che gli dà il tempo. Quanto ci
## mette, quanto è larga e di quanti gusci è fatta lo dice BossBodyData, gruppo "La voce".

const SHADER: Shader = preload("res://shaders/duel_voice.gdshader")
const LENS: Shader = preload("res://shaders/duel_voice_lens.gdshader")
const SIDES: int = 24
const RIBS: int = 4
## Quanto è lungo un guscio, e quanto si stringe la coda (volte il raggio davanti).
const LONG: float = 0.7
const TAIL: float = 0.66
## Quanti latrati insieme al massimo.
const MOST: int = 4
## Dopo il bersaglio sparisce in questa parte del suo viaggio.
const FADE: float = 0.45

## L'onda parte adesso dalla gola: da from a to in seconds secondi, e arriva fino a reach (parte della strada).
signal called(from: Vector3, to: Vector3, seconds: float, reach: float)

## Un latrato in viaggio.
class Wave:
	var on: bool = false
	var hit: int = 0
	var wait: float = 0.0
	var age: float = 0.0
	var seconds: float = 0.3
	var from: Vector3
	var to: Vector3
	var tint: Color
	## Da gate in poi (parte della strada) va di fianco di push e vale thin volte.
	var gate: float = 2.0
	var push: Vector3
	var thin: float = 1.0
	var kicked: float = 0.0
	var shells: Array[MeshInstance3D] = []
	var lens: MeshInstance3D

var speed: float = 1.0
## Da dove esce, chiesto quando parte (func() -> Vector3).
var throat: Callable
## Com'è girata la camera: la lente le sta rivolta.
var view: Basis = Basis.IDENTITY
## Dove saltano le schegge.
var rubble: DuelRubble

var _body: BossBodyData
var _waves: Array[Wave] = []


func setup(body: BossBodyData) -> void:
	_body = body
	name = "Voice"
	top_level = true
	global_transform = Transform3D.IDENTITY
	var shell: ArrayMesh = _shell()
	for k: int in MOST:
		var wave: Wave = Wave.new()
		wave.lens = _piece(QuadMesh.new(), LENS)
		for i: int in _body.voice_shells:
			var node: MeshInstance3D = _piece(shell, SHADER)
			(node.material_override as ShaderMaterial).set_shader_parameter(&"seed", 1.7 * k + 2.3 * i)
			# La lente ridisegna lo sfondo: il fiato le va sopra.
			(node.material_override as ShaderMaterial).render_priority = 1
			wave.shells.append(node)
		_waves.append(wave)


func _piece(mesh: Mesh, shader: Shader) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = shader
	node.mesh = mesh
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visible = false
	add_child(node)
	return node


## Il latrato numero hit parte fra wait secondi e arriva in to dopo voice_seconds.
func send(hit: int, wait: float, to: Vector3, tint: Color) -> void:
	var wave: Wave = _waves[0]
	for other: Wave in _waves:
		if not other.on:
			wave = other
			break
		if other.age > wave.age:
			wave = other
	_off(wave)
	wave.on = true
	wave.hit = hit
	wave.wait = wait
	wave.age = 0.0
	wave.seconds = _body.voice_seconds
	wave.to = to
	wave.tint = tint
	wave.gate = 2.0
	wave.push = Vector3.ZERO
	wave.thin = 1.0
	wave.kicked = 0.0
	if wait <= 0.0:
		_begin(wave)


## Il latrato numero hit trova qualcosa ad along della strada: da lì va di fianco di push, e vale thin volte.
func bend(hit: int, push: Vector3, along: float, thin: float) -> void:
	for wave: Wave in _waves:
		if wave.on and wave.hit == hit:
			wave.gate = along
			wave.push = push
			wave.thin = thin


## Dove passa ad along della strada: a mezz'aria, dalla gola al bersaglio.
func point_of(hit: int, along: float) -> Vector3:
	for wave: Wave in _waves:
		if wave.on and wave.hit == hit:
			return (wave.from if wave.wait <= 0.0 else throat.call() as Vector3).lerp(wave.to, along)
	return Vector3.INF


## Quanti latrati si vedono adesso.
func calling() -> int:
	return _waves.filter(func(wave: Wave) -> bool: return wave.on and wave.wait <= 0.0).size()


func clear() -> void:
	for wave: Wave in _waves:
		_off(wave)


func advance(delta: float) -> void:
	delta *= speed
	for wave: Wave in _waves:
		if not wave.on:
			continue
		if wave.wait > 0.0:
			wave.wait -= delta
			if wave.wait > 0.0:
				continue
			wave.age = -wave.wait
			_begin(wave)
		else:
			wave.age += delta
		_show(wave)


func _begin(wave: Wave) -> void:
	wave.wait = 0.0
	wave.from = throat.call()
	called.emit(wave.from, wave.to, wave.seconds, 1.0 + FADE if wave.gate > 1.0 or wave.thin > 0.0 else wave.gate)


func _off(wave: Wave) -> void:
	wave.on = false
	wave.lens.visible = false
	for shell: MeshInstance3D in wave.shells:
		shell.visible = false


func _show(wave: Wave) -> void:
	var front: float = wave.age / wave.seconds
	var any: bool = false
	for i: int in wave.shells.size():
		var shell: MeshInstance3D = wave.shells[i]
		var along: float = front - i * _body.voice_gap
		var force: float = _force(wave, along) * pow(0.8, i)
		shell.visible = along > 0.0 and force > 0.01
		if along < 1.0 + FADE:
			any = true
		if not shell.visible:
			continue
		var at: Vector3 = _at(wave, along)
		var way: Vector3 = (_at(wave, along + 0.02) - at).normalized()
		var wide: float = lerpf(_body.voice_size.x, _body.voice_size.y, along)
		shell.global_transform = Transform3D(Basis.looking_at(way, Vector3.UP).scaled_local(Vector3(wide, wide, wide * 0.8)), at)
		var paint: ShaderMaterial = shell.material_override as ShaderMaterial
		paint.set_shader_parameter(&"force", force)
		paint.set_shader_parameter(&"tint", wave.tint)
	var force: float = _force(wave, front)
	wave.lens.visible = force > 0.01
	if force > 0.01:
		# Sta in mezzo ai gusci, e davanti a loro.
		var middle: Vector3 = _at(wave, front - _body.voice_gap)
		var wide: float = lerpf(_body.voice_size.x, _body.voice_size.y, front) * _body.voice_lens
		wave.lens.global_transform = Transform3D(view.scaled_local(Vector3(wide, wide, 1.0)), middle)
		var glass: ShaderMaterial = wave.lens.material_override as ShaderMaterial
		glass.set_shader_parameter(&"force", force)
		glass.set_shader_parameter(&"beat", wave.age)
		var way: Vector3 = ((wave.to - wave.from) * Vector3(1.0, 0.0, 1.0)).normalized()
		# Dalla seconda metà della strada l'onda tocca terra, e la terra salta.
		while wave.kicked < minf(front, 1.0) and rubble != null:
			wave.kicked += 1.0 / maxi(_body.voice_kicks, 1)
			if wave.kicked > 0.35 and _force(wave, wave.kicked) > 0.3:
				rubble.burst(_at(wave, wave.kicked), _body.voice_chips, way * 0.8, _body.rubble_color, wave.tint)
	if not any:
		_off(wave)


# Quanto è forte in quel punto: si accende uscendo, e oltre il bersaglio si spegne.
func _force(wave: Wave, along: float) -> float:
	var out: float = smoothstep(0.0, 0.12, along) * (1.0 - smoothstep(1.0, 1.0 + FADE, along))
	return out * (wave.thin if along > wave.gate else 1.0)


func _at(wave: Wave, along: float) -> Vector3:
	return wave.from.lerp(wave.to, along) + wave.push * smoothstep(0.0, 1.0, (along - wave.gate) / 0.25)


# Un guscio aperto davanti e dietro, largo 1, che guarda verso -Z.
func _shell() -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r: int in RIBS + 1:
		var back: float = float(r) / RIBS
		var wide: float = lerpf(1.0, TAIL, back * back)
		for s: int in SIDES + 1:
			var angle: float = TAU * s / SIDES
			var out: Vector3 = Vector3(cos(angle), sin(angle), 0.0)
			tool.set_uv(Vector2(float(s) / SIDES, back))
			tool.set_normal(out)
			tool.add_vertex(out * wide + Vector3(0.0, 0.0, back * LONG))
	for r: int in RIBS:
		for s: int in SIDES:
			var a: int = r * (SIDES + 1) + s
			for k: int in [a, a + 1, a + SIDES + 1, a + 1, a + SIDES + 2, a + SIDES + 1]:
				tool.add_index(k)
	return tool.commit()
