class_name AttackEffects
extends Node3D
## Sistema Effetti degli attacchi: fa vedere attacchi base, tecniche e
## reazioni (onda, ventata, getto, scoppio, spuntoni, fiamme a terra, gorgo,
## scudo, nebbia...). Solo disegno: il danno lo applica l'orda.
## L'animazione si sceglie per forma ed effetto; i dati di un mostro o di una
## tecnica possono chiederne una variante (AttackInfo.Vfx).
## Gli effetti stanno in un pool creato all'avvio: gli attivi occupano i primi
## posti degli array (da 0 a _active). Ognuno è un riquadro steso a terra,
## tutti disegnati da un solo MultiMesh; l'aspetto lo calcola lo shader
## (shaders/attack_effect.gdshader). Solo gli spuntoni sono triangoli veri.

## Numeri per effetto nel buffer del MultiMesh: 12 di posizione/forma, 4 di
## colore, 4 di dato extra.
const STRIDE: int = 20
## Che cosa disegna lo shader (gli stessi numeri sono nello shader).
## SPIKES è il bagliore con le crepe: gli spuntoni sopra sono triangoli veri.
enum Look { RING, BURST, BEAM, SPIKES, FLAMES, VORTEX, SHIELD, MIST, LURE, HEAL, WAVES }
## Quote del riquadro occupate dall'area vera: il resto è margine per l'alone
## (gli stessi numeri sono nello shader).
const AREA: float = 0.85
const BEAM_WIDTH: float = 0.3333
const BEAM_MARGIN: float = 0.05
const STRIP_WIDTH: float = 0.7
## Coni: per lo shader "tutto il giro" è un'apertura più grande di così.
const FULL_CIRCLE: float = 4.0
## Angolo aureo: sparge gli spuntoni nel cerchio senza allinearli.
const GOLDEN_ANGLE: float = 2.39996
## Spuntoni: il lato in ombra è più scuro di tanto.
const SPIKE_SHADE: float = 0.55

@export var config: AttackEffectsConfig

@onready var _quads: MultiMeshInstance3D = %Quads
@onready var _shapes: MeshInstance3D = %Shapes

var _look: PackedInt32Array = PackedInt32Array()
var _a: PackedVector2Array = PackedVector2Array()
var _b: PackedVector2Array = PackedVector2Array()
var _size: PackedFloat32Array = PackedFloat32Array()
var _color: PackedColorArray = PackedColorArray()
var _age: PackedFloat32Array = PackedFloat32Array()  # secondi di gioco passati
var _duration: PackedFloat32Array = PackedFloat32Array()
var _seed: PackedFloat32Array = PackedFloat32Array()  # un numero a caso per colpo
var _extra: PackedFloat32Array = PackedFloat32Array()  # il numero in più che serve allo shader
var _follow: PackedByteArray = PackedByteArray()  # 1 = resta attorno al domatore
var _active: int = 0
var _spikes_active: int = 0
var _multimesh: MultiMesh
var _buffer: PackedFloat32Array = PackedFloat32Array()
var _mesh: ImmediateMesh = ImmediateMesh.new()
var _sim_speed: float = 1.0
var _anim_time: float = 0.0
var _tamer_pos: Vector2 = Vector2.ZERO
var _material: ShaderMaterial


func _ready() -> void:
	_look.resize(config.pool_size)
	_extra.resize(config.pool_size)
	_follow.resize(config.pool_size)
	_a.resize(config.pool_size)
	_b.resize(config.pool_size)
	_size.resize(config.pool_size)
	_color.resize(config.pool_size)
	_age.resize(config.pool_size)
	_duration.resize(config.pool_size)
	_seed.resize(config.pool_size)
	_buffer.resize(config.pool_size * STRIDE)
	_multimesh = _quads.multimesh
	_multimesh.instance_count = 0
	_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_multimesh.use_colors = true
	_multimesh.use_custom_data = true
	_multimesh.instance_count = config.pool_size
	_multimesh.visible_instance_count = 0
	_multimesh.custom_aabb = AABB(Vector3(-1000.0, -10.0, -1000.0), Vector3(2000.0, 20.0, 2000.0))
	_material = (_multimesh.mesh as PrimitiveMesh).material as ShaderMaterial
	_material.set_shader_parameter(&"brightness", config.brightness)
	_shapes.mesh = _mesh


func _process(delta: float) -> void:
	var sim_delta: float = delta * _sim_speed
	_anim_time += sim_delta
	_material.set_shader_parameter(&"anim_time", _anim_time)
	var i: int = 0
	while i < _active:
		_age[i] += sim_delta
		if _follow[i] == 1:
			_a[i] = _tamer_pos
		if _age[i] >= _duration[i]:
			# Finito: l'ultimo attivo prende il suo posto.
			if _look[i] == Look.SPIKES:
				_spikes_active -= 1
			_active -= 1
			_look[i] = _look[_active]
			_extra[i] = _extra[_active]
			_follow[i] = _follow[_active]
			_a[i] = _a[_active]
			_b[i] = _b[_active]
			_size[i] = _size[_active]
			_color[i] = _color[_active]
			_age[i] = _age[_active]
			_duration[i] = _duration[_active]
			_seed[i] = _seed[_active]
		else:
			i += 1
	for k: int in _active:
		_write_quad(k)
	_multimesh.visible_instance_count = _active
	if _active > 0:
		_multimesh.buffer = _buffer
	_mesh.clear_surfaces()
	if _spikes_active > 0:
		_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		for k: int in _active:
			if _look[k] == Look.SPIKES:
				_draw_spikes(k)
		_mesh.surface_end()


## Da collegare al segnale sim_speed_changed del sistema Tempo.
func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## Da collegare al segnale position_changed del domatore.
func on_tamer_position_changed(tamer_position: Vector3) -> void:
	_tamer_pos = Vector2(tamer_position.x, tamer_position.z)


## Da collegare al segnale base_area_attack_fired della squadra.
## CIRCLE: a = centro, size = raggio. CONE: a = punta, b = centro del bordo
## lontano, size = apertura in gradi. LINE: da a a b, size = larghezza.
func on_base_area_attack_fired(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo) -> void:
	play(shape, a, b, size, attack.attack_type.color, attack.vfx)


## Da collegare al segnale technique_launched della squadra: ogni effetto di
## tecnica ha la sua animazione.
func on_technique_launched(_slot: int, technique: TechniqueData, _origin: Vector2, a: Vector2, b: Vector2, _from_queue: bool) -> void:
	var color: Color = technique.type.color
	var size: float = technique.radius
	match technique.shape:
		TechniqueData.Shape.LINE:
			size = technique.width
		TechniqueData.Shape.CONE:
			size = technique.angle_degrees
	match technique.effect:
		TechniqueData.Effect.DASH:
			# La punta della scia corre col mostro, poi la scia sfuma.
			var travel: float = a.distance_to(b) / maxf(technique.dash_speed, 0.01)
			var seconds: float = travel + config.dash_tail_seconds
			_spawn(Look.BEAM, a, b, size, color, seconds, travel / seconds)
		TechniqueData.Effect.STUN:
			play(technique.shape, a, b, size, color, technique.vfx)
			if technique.shape == TechniqueData.Shape.CONE:
				_spawn(Look.MIST, a, b, size, color, technique.stun_seconds, deg_to_rad(size) * 0.5)
		TechniqueData.Effect.HEAL_AND_SCALD:
			play(TechniqueData.Shape.CIRCLE, _tamer_pos, _tamer_pos, technique.radius, color, AttackInfo.Vfx.BURST)
			_spawn(Look.HEAL, _tamer_pos, _tamer_pos, config.tamer_ring_radius * 1.5, Color.WHITE.lerp(color, 0.3), config.heal_seconds, 0.0, true)
		TechniqueData.Effect.PULL:
			_spawn(Look.VORTEX, a, a, technique.radius, color, technique.duration)
		TechniqueData.Effect.ALLOUT_BOOST:
			_spawn(Look.HEAL, _tamer_pos, _tamer_pos, config.tamer_ring_radius * 1.5, color, config.heal_seconds, 0.0, true)
		TechniqueData.Effect.DECOY:
			_spawn(Look.LURE, a, a, technique.radius, color, technique.duration)
		TechniqueData.Effect.SHIELD:
			_spawn(Look.SHIELD, _tamer_pos, _tamer_pos, config.tamer_ring_radius, color, technique.duration, 0.0, true)
		_:
			# Danno, danno con area che resta, respinta: il colpo di lancio.
			# Per i cerchi delle tecniche, senza variante, uno scoppio.
			var vfx: AttackInfo.Vfx = technique.vfx
			if vfx == AttackInfo.Vfx.AUTO or technique.effect == TechniqueData.Effect.DAMAGE_AND_BURN:
				vfx = AttackInfo.Vfx.BURST
			play(technique.shape, a, b, size, color, vfx)


## Da collegare al segnale ground_area_started del combattimento: un'area che
## resta a terra e fa danno nel tempo. Di solito brucia; con la variante
## SPIKES tiene fuori gli spuntoni finché dura.
func on_ground_area_started(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, seconds: float, color: Color, vfx: AttackInfo.Vfx) -> void:
	if shape == TechniqueData.Shape.LINE:
		_spawn(Look.FLAMES, a, b, size, color, seconds, 1.0)
	elif vfx == AttackInfo.Vfx.SPIKES:
		_spawn(Look.SPIKES, a, a, size, color, seconds)
	else:
		_spawn(Look.FLAMES, a, a, size, color, seconds, 0.0)


## Da collegare al segnale reactions_triggered dell'orda: uno scoppio su ogni
## nemico che ha reagito e un lampo per ogni anello della scossa a catena.
func on_reactions_triggered(reaction: ReactionData, positions: PackedVector2Array, links: PackedVector2Array) -> void:
	var color: Color = reaction.element_a.color.lerp(reaction.element_b.color, 0.5)
	var radius: float = maxf(reaction.radius, config.reaction_min_radius)
	for k: int in mini(positions.size(), config.reaction_bursts_max):
		_spawn(Look.BURST, positions[k], positions[k], radius, color, config.burst_seconds, FULL_CIRCLE)
	for k: int in range(0, links.size() - 1, 2):
		_spawn(Look.BEAM, links[k], links[k + 1], config.chain_width, color, config.chain_seconds, config.beam_head_fraction)


## Fa partire l'effetto di un colpo ad area. Con vfx = AUTO, o con una variante
## che non c'entra con la forma, l'animazione dipende dalla forma.
func play(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, color: Color, vfx: AttackInfo.Vfx) -> void:
	match shape:
		TechniqueData.Shape.CONE:
			var half: float = deg_to_rad(size) * 0.5
			if vfx == AttackInfo.Vfx.WAVES:
				_spawn(Look.WAVES, a, b, size, color, config.waves_seconds, half)
			else:
				_spawn(Look.RING, a, b, size, color, config.sweep_seconds, half)
		TechniqueData.Shape.LINE:
			_spawn(Look.BEAM, a, b, size, color, config.beam_seconds, config.beam_head_fraction)
		_:
			match vfx:
				AttackInfo.Vfx.SPIKES:
					_spawn(Look.SPIKES, a, a, size, color, config.spikes_seconds)
				AttackInfo.Vfx.BURST:
					_spawn(Look.BURST, a, a, size, color, config.burst_seconds, FULL_CIRCLE)
				AttackInfo.Vfx.WAVES:
					_spawn(Look.WAVES, a, a, size, color, config.waves_seconds, FULL_CIRCLE)
				_:
					_spawn(Look.RING, a, a, size, color, config.shockwave_seconds, FULL_CIRCLE)


# Prende un posto dal pool. Per i cerchi a = b = centro e size = raggio; per i
# coni a = punta, b = centro del bordo lontano; per le linee da a a b, larghe size.
func _spawn(look: Look, a: Vector2, b: Vector2, size: float, color: Color, seconds: float, extra: float = 0.0, follow: bool = false) -> void:
	if _active >= config.pool_size or seconds <= 0.0:
		return  # pool esaurito: l'effetto si perde, non si crea niente di nuovo
	var i: int = _active
	_active += 1
	if look == Look.SPIKES:
		_spikes_active += 1
	_look[i] = look
	_a[i] = a
	_b[i] = b
	_size[i] = size
	_color[i] = color
	_age[i] = 0.0
	_duration[i] = seconds
	_seed[i] = randf()
	_extra[i] = extra
	_follow[i] = 1 if follow else 0


# Scrive nel buffer il riquadro di un effetto: dove sta, quanto è grande, come
# è girato, e i numeri che servono allo shader.
func _write_quad(k: int) -> void:
	var center: Vector2 = _a[k]
	var along: Vector2 = Vector2.RIGHT
	var length: float = _size[k] * 2.0 / AREA
	var width: float = length
	var look: int = _look[k]
	var line: bool = look == Look.BEAM or (look == Look.FLAMES and _extra[k] > 0.5)
	if line:
		var span: Vector2 = _b[k] - _a[k]
		along = span.normalized() if span.length_squared() > 0.000001 else Vector2.RIGHT
		center = (_a[k] + _b[k]) * 0.5
		length = span.length() / (1.0 - 2.0 * BEAM_MARGIN)
		width = _size[k] / (BEAM_WIDTH if look == Look.BEAM else STRIP_WIDTH)
	elif _a[k] != _b[k]:
		# Cono: il riquadro è centrato sulla punta e guarda verso il bordo lontano.
		var reach: Vector2 = _b[k] - _a[k]
		along = reach.normalized()
		length = reach.length() * 2.0 / AREA
		width = length
	# Il riquadro è steso a terra: il suo lato lungo segue "along".
	var color: Color = _color[k]
	var b: int = k * STRIDE
	_buffer[b] = along.x * length
	_buffer[b + 1] = -along.y * width
	_buffer[b + 2] = 0.0
	_buffer[b + 3] = center.x
	_buffer[b + 4] = 0.0
	_buffer[b + 5] = 0.0
	_buffer[b + 6] = 1.0
	_buffer[b + 7] = GroundShapes.HEIGHT
	_buffer[b + 8] = along.y * length
	_buffer[b + 9] = along.x * width
	_buffer[b + 10] = 0.0
	_buffer[b + 11] = center.y
	_buffer[b + 12] = color.r
	_buffer[b + 13] = color.g
	_buffer[b + 14] = color.b
	_buffer[b + 15] = 1.0
	_buffer[b + 16] = float(look)
	_buffer[b + 17] = _age[k] / _duration[k]
	_buffer[b + 18] = _extra[k]
	_buffer[b + 19] = _seed[k]


# Spuntoni: escono da terra uno dopo l'altro con un piccolo scatto oltre la
# loro altezza, restano fuori e alla fine rientrano. Ognuno ha un lato in luce
# e uno in ombra.
func _draw_spikes(k: int) -> void:
	var radius: float = _size[k]
	var twist: float = _seed[k] * TAU
	var left: float = _duration[k] - _age[k]
	var lit: Color = _color[k].lerp(Color.WHITE, 0.35)
	var dark: Color = _color[k] * SPIKE_SHADE
	dark.a = 1.0
	var tip_color: Color = _color[k].lerp(Color.WHITE, 0.8)
	for n: int in config.spike_count:
		var local: float = _age[k] - n * config.spike_stagger_seconds
		if local <= 0.0:
			continue
		var grow: float = 1.0
		if local < config.spike_rise_seconds:
			# Esce di scatto e supera un poco la sua altezza, poi si assesta.
			var up: float = local / config.spike_rise_seconds
			grow = 1.0 + 0.35 * sin(up * PI) - (1.0 - up) * (1.0 - up)
		if left < config.spike_fall_seconds:
			grow = minf(grow, left / config.spike_fall_seconds)
		grow = maxf(grow, 0.0)
		var away: float = radius * 0.8 * sqrt((n + 0.5) / config.spike_count)
		var foot: Vector2 = _a[k] + Vector2.from_angle(twist + n * GOLDEN_ANGLE) * away
		var scale: float = 0.6 + 0.4 * absf(sin(twist * 3.0 + n * 1.7))
		var half: float = config.spike_width * 0.5 * scale
		var lean: float = half * 0.6 * sin(twist + n * 2.3)
		var ground: float = GroundShapes.HEIGHT
		var tip: Vector3 = Vector3(foot.x + lean, ground + config.spike_height * scale * grow, foot.y)
		var middle: Vector3 = Vector3(foot.x, ground, foot.y)
		_mesh.surface_set_color(dark)
		_mesh.surface_add_vertex(Vector3(foot.x - half, ground, foot.y))
		_mesh.surface_add_vertex(middle)
		_mesh.surface_set_color(tip_color)
		_mesh.surface_add_vertex(tip)
		_mesh.surface_set_color(lit)
		_mesh.surface_add_vertex(middle)
		_mesh.surface_add_vertex(Vector3(foot.x + half, ground, foot.y))
		_mesh.surface_set_color(tip_color)
		_mesh.surface_add_vertex(tip)
