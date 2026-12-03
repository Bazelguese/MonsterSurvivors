class_name AttackEffects
extends Node3D
## Sistema Effetti degli attacchi: fa vedere i colpi ad area con forme animate
## dal codice (onda che si allarga, fronte che avanza, getto, spuntoni).
## Solo disegno: il danno lo applica l'orda. L'animazione si sceglie per forma;
## i dati di un mostro o di una tecnica possono chiederne una variante.
## Gli effetti stanno in un pool creato all'avvio: gli attivi occupano i primi
## posti degli array (da 0 a _active) e sono disegnati tutti in un solo mesh.

const CIRCLE_STEPS: int = 40
## Angolo aureo: sparge gli spuntoni nel cerchio senza allinearli.
const GOLDEN_ANGLE: float = 2.39996

@export var config: AttackEffectsConfig

@onready var _shapes: MeshInstance3D = %Shapes

var _style: PackedInt32Array = PackedInt32Array()
var _a: PackedVector2Array = PackedVector2Array()
var _b: PackedVector2Array = PackedVector2Array()
var _size: PackedFloat32Array = PackedFloat32Array()
var _color: PackedColorArray = PackedColorArray()
var _age: PackedFloat32Array = PackedFloat32Array()  # secondi di gioco passati
var _duration: PackedFloat32Array = PackedFloat32Array()
var _active: int = 0
var _mesh: ImmediateMesh = ImmediateMesh.new()
var _sim_speed: float = 1.0


func _ready() -> void:
	_style.resize(config.pool_size)
	_a.resize(config.pool_size)
	_b.resize(config.pool_size)
	_size.resize(config.pool_size)
	_color.resize(config.pool_size)
	_age.resize(config.pool_size)
	_duration.resize(config.pool_size)
	_shapes.mesh = _mesh


func _process(delta: float) -> void:
	var sim_delta: float = delta * _sim_speed
	var i: int = 0
	while i < _active:
		_age[i] += sim_delta
		if _age[i] >= _duration[i]:
			# Finito: l'ultimo attivo prende il suo posto.
			_active -= 1
			_style[i] = _style[_active]
			_a[i] = _a[_active]
			_b[i] = _b[_active]
			_size[i] = _size[_active]
			_color[i] = _color[_active]
			_age[i] = _age[_active]
			_duration[i] = _duration[_active]
		else:
			i += 1
	_mesh.clear_surfaces()
	if _active == 0:
		return
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for k: int in _active:
		var t: float = _age[k] / _duration[k]
		match _style[k]:
			AttackInfo.Vfx.SWEEP:
				_draw_sweep(k, t)
			AttackInfo.Vfx.BEAM:
				_draw_beam(k, t)
			AttackInfo.Vfx.SPIKES:
				_draw_spikes(k, t)
			_:
				_draw_shockwave(k, t)
	_mesh.surface_end()


## Da collegare al segnale sim_speed_changed del sistema Tempo.
func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## Da collegare al segnale base_area_attack_fired della squadra.
## CIRCLE: a = centro, size = raggio. CONE: a = punta, b = centro del bordo
## lontano, size = apertura in gradi. LINE: da a a b, size = larghezza.
func on_base_area_attack_fired(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo) -> void:
	play(shape, a, b, size, attack.attack_type.color, attack.vfx)


## Fa partire l'effetto di un colpo. Con vfx = AUTO l'animazione dipende dalla forma.
func play(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, color: Color, vfx: AttackInfo.Vfx) -> void:
	if _active >= config.pool_size:
		return  # pool esaurito: l'effetto si perde, non si crea niente di nuovo
	var style: AttackInfo.Vfx = vfx
	if style == AttackInfo.Vfx.AUTO:
		match shape:
			TechniqueData.Shape.CONE:
				style = AttackInfo.Vfx.SWEEP
			TechniqueData.Shape.LINE:
				style = AttackInfo.Vfx.BEAM
			_:
				style = AttackInfo.Vfx.SHOCKWAVE
	var seconds: float = config.shockwave_seconds
	match style:
		AttackInfo.Vfx.SWEEP:
			seconds = config.sweep_seconds
		AttackInfo.Vfx.BEAM:
			seconds = config.beam_seconds
		AttackInfo.Vfx.SPIKES:
			seconds = config.spikes_seconds
	var i: int = _active
	_active += 1
	_style[i] = style
	_a[i] = a
	_b[i] = b
	_size[i] = size
	_color[i] = color
	_age[i] = 0.0
	_duration[i] = maxf(seconds, 0.01)


# Onda: un anello luminoso corre dal centro al bordo e si assottiglia, mentre
# il fondo dell'area sfuma.
func _draw_shockwave(k: int, t: float) -> void:
	var radius: float = _size[k]
	var fade: float = 1.0 - t
	var reach: float = radius * (1.0 - fade * fade * fade)
	var band: float = radius * config.shockwave_band * fade
	_fan(_a[k], radius, 0.0, TAU, Color(_color[k], config.fill_alpha * fade * fade))
	_band(_a[k], maxf(reach - band, 0.0), reach, 0.0, TAU, Color(_edge(k), fade))


# Ventata: come l'onda, ma dentro il cono, dalla punta al bordo lontano.
func _draw_sweep(k: int, t: float) -> void:
	var along: Vector2 = _b[k] - _a[k]
	var length: float = along.length()
	var sweep: float = deg_to_rad(_size[k])
	var start: float = along.angle() - sweep * 0.5
	var fade: float = 1.0 - t
	var reach: float = length * (1.0 - fade * fade * fade)
	var band: float = length * config.sweep_band * fade
	_fan(_a[k], length, start, sweep, Color(_color[k], config.fill_alpha * fade * fade))
	_band(_a[k], maxf(reach - band, 0.0), reach, start, sweep, Color(_edge(k), fade))


# Getto: la punta corre da a a b, poi il getto si stringe e sfuma. Al centro
# ha un'anima più chiara.
func _draw_beam(k: int, t: float) -> void:
	var head_part: float = config.beam_head_fraction
	var head: Vector2 = _a[k].lerp(_b[k], clampf(t / head_part, 0.0, 1.0))
	var fade: float = 1.0 if t < head_part else 1.0 - (t - head_part) / (1.0 - head_part)
	var width: float = _size[k] * fade
	_strip(_a[k], head, width, Color(_color[k], 0.75 * fade))
	_strip(_a[k], head, width * config.beam_core, Color(_edge(k), fade))


# Spuntoni: escono da terra sparsi nel cerchio, restano un attimo e rientrano.
func _draw_spikes(k: int, t: float) -> void:
	var radius: float = _size[k]
	var grow: float = 1.0
	if t < config.spike_rise_fraction:
		grow = t / config.spike_rise_fraction
	elif t > 1.0 - config.spike_fall_fraction:
		grow = (1.0 - t) / config.spike_fall_fraction
	_fan(_a[k], radius, 0.0, TAU, Color(_color[k], config.fill_alpha * grow))
	# Sempre negli stessi punti per lo stesso colpo: il "caso" viene dalla posizione.
	var twist: float = _a[k].x * 12.9898 + _a[k].y * 78.233
	var tip_color: Color = _edge(k)
	var half: float = config.spike_width * 0.5
	for n: int in config.spike_count:
		var away: float = radius * 0.85 * sqrt((n + 0.5) / config.spike_count)
		var foot: Vector2 = _a[k] + Vector2.from_angle(twist + n * GOLDEN_ANGLE) * away
		var height: float = config.spike_height * grow * (0.7 + 0.3 * absf(sin(twist + n * 1.7)))
		_mesh.surface_set_color(_color[k])
		_mesh.surface_add_vertex(Vector3(foot.x - half, GroundShapes.HEIGHT, foot.y))
		_mesh.surface_add_vertex(Vector3(foot.x + half, GroundShapes.HEIGHT, foot.y))
		_mesh.surface_set_color(tip_color)
		_mesh.surface_add_vertex(Vector3(foot.x, GroundShapes.HEIGHT + height, foot.y))


# Il colore del bordo luminoso: quello dell'elemento, schiarito.
func _edge(k: int) -> Color:
	return _color[k].lerp(Color.WHITE, config.edge_whiten)


# --- Pezzi di disegno: aggiungono triangoli alla superficie già aperta ------

# Spicchio pieno di cerchio, da "start" per "sweep" radianti.
func _fan(center: Vector2, radius: float, start: float, sweep: float, color: Color) -> void:
	var steps: int = maxi(ceili(CIRCLE_STEPS * sweep / TAU), 3)
	_mesh.surface_set_color(color)
	var origin: Vector3 = GroundShapes.lift(center)
	for s: int in steps:
		_mesh.surface_add_vertex(origin)
		_mesh.surface_add_vertex(GroundShapes.lift(center + Vector2.from_angle(start + sweep * s / steps) * radius))
		_mesh.surface_add_vertex(GroundShapes.lift(center + Vector2.from_angle(start + sweep * (s + 1) / steps) * radius))


# Fascia tra due raggi (un anello, o un arco se sweep è meno di un giro).
func _band(center: Vector2, inner: float, outer: float, start: float, sweep: float, color: Color) -> void:
	var steps: int = maxi(ceili(CIRCLE_STEPS * sweep / TAU), 3)
	_mesh.surface_set_color(color)
	for s: int in steps:
		var from: Vector2 = Vector2.from_angle(start + sweep * s / steps)
		var to: Vector2 = Vector2.from_angle(start + sweep * (s + 1) / steps)
		var p0: Vector3 = GroundShapes.lift(center + from * inner)
		var p1: Vector3 = GroundShapes.lift(center + from * outer)
		var p2: Vector3 = GroundShapes.lift(center + to * outer)
		var p3: Vector3 = GroundShapes.lift(center + to * inner)
		_mesh.surface_add_vertex(p0)
		_mesh.surface_add_vertex(p1)
		_mesh.surface_add_vertex(p2)
		_mesh.surface_add_vertex(p0)
		_mesh.surface_add_vertex(p2)
		_mesh.surface_add_vertex(p3)


# Striscia piena da "from" a "to", larga "width".
func _strip(from: Vector2, to: Vector2, width: float, color: Color) -> void:
	if from.is_equal_approx(to) or width <= 0.0:
		return
	var side: Vector2 = (to - from).normalized().orthogonal() * width * 0.5
	_mesh.surface_set_color(color)
	var p0: Vector3 = GroundShapes.lift(from + side)
	var p1: Vector3 = GroundShapes.lift(to + side)
	var p2: Vector3 = GroundShapes.lift(to - side)
	var p3: Vector3 = GroundShapes.lift(from - side)
	_mesh.surface_add_vertex(p0)
	_mesh.surface_add_vertex(p1)
	_mesh.surface_add_vertex(p2)
	_mesh.surface_add_vertex(p0)
	_mesh.surface_add_vertex(p2)
	_mesh.surface_add_vertex(p3)
