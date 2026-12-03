class_name AttackEffects
extends Node3D
## Sistema Effetti degli attacchi: fa vedere attacchi base, tecniche e reazioni.
## Solo disegno: il danno lo applica l'orda.
## Gli effetti sono pixel art già disegnata dal forno (tools/vfx_bake.py) e
## salvata come fogli di fotogrammi: qui si sceglie quale foglio usare per ogni
## colpo, dove metterlo, quanto grande e a che fotogramma è. Il colore lo dà
## la scala dell'elemento del colpo.
## L'effetto si sceglie da forma ed effetto del colpo; i dati di un mostro o di
## una tecnica possono chiederne una variante (AttackInfo.Vfx).
## In più c'è una libreria di effetti fatti per una mossa precisa: i dati di
## un mostro o di una tecnica ne indicano uno (vfx_sheet) e si usa quello.
## Gli effetti stanno in un pool creato all'avvio: gli attivi occupano i primi
## posti degli array (da 0 a _active). Ogni foglio ha il suo MultiMesh.

## I fogli, nell'ordine in cui vengono preparati.
enum Sheet { SLAM, BLAST, SPIKES, FLAMES, VORTEX, SHIELD, HEAL, LURE, MIST, SWEEP, WAVES, BEAM, HIT, DUST, THUD, POOF }

## Numeri per effetto nel buffer del MultiMesh: 12 di posizione/forma, 4 di dato extra.
const STRIDE: int = 16

@export var config: AttackEffectsConfig
## Per mettere gli effetti in piedi con la stessa inclinazione della camera.
@export var camera_config: CameraConfig
## Acceso: questo nodo disegna solo il fantasma della mira (l'effetto della
## tecnica che si sta mirando, ripetuto e mezzo trasparente, a tempo reale).
@export var ghost: bool = false

var _sheets: Array[VfxSheet] = []
# Per ogni foglio, il suo posto in _sheets.
var _index: Dictionary[VfxSheet, int] = {}
var _multimeshes: Array[MultiMesh] = []
var _buffers: Array[PackedFloat32Array] = []
var _counts: PackedInt32Array = PackedInt32Array()
var _capacity: int = 0

var _sheet: PackedInt32Array = PackedInt32Array()
var _pos: PackedVector2Array = PackedVector2Array()  # punto d'appoggio (x = X, y = Z del mondo)
var _dir: PackedVector2Array = PackedVector2Array()  # verso dove guarda (effetti stesi)
var _scale: PackedVector2Array = PackedVector2Array()  # ingrandimento in lungo e in largo
var _age: PackedFloat32Array = PackedFloat32Array()  # secondi di gioco passati (sotto 0 = non ancora partito)
var _duration: PackedFloat32Array = PackedFloat32Array()
var _row: PackedInt32Array = PackedInt32Array()  # riga della scala di colori
var _follow: PackedByteArray = PackedByteArray()  # 1 = resta attorno al domatore
var _active: int = 0

var _up: Vector3 = Vector3.UP
# Un punto del terreno più in basso sullo schermo di un'unità è più vicino
# alla camera di tanto: serve per decidere chi copre chi.
var _nearer_per_unit: float = 0.0
var _sim_speed: float = 1.0
var _tamer_pos: Vector2 = Vector2.ZERO
# Fantasma: la tecnica mirata e dove, e da quanto gira la ripetizione.
var _ghost_technique: TechniqueData = null
var _ghost_a: Vector2 = Vector2.ZERO
var _ghost_b: Vector2 = Vector2.ZERO
var _ghost_age: float = 0.0
var _ghost_wait: float = 0.0


func _ready() -> void:
	_sheets = [config.slam, config.blast, config.spikes, config.flames, config.vortex, config.shield,
			config.heal, config.lure, config.mist, config.sweep, config.waves, config.beam, config.hit,
			config.dust, config.thud, config.poof]
	_sheets.append_array(config.library)
	for k: int in _sheets.size():
		_index[_sheets[k]] = k
	# Gli effetti in piedi guardano la camera fissa: stessa inclinazione, nessun billboard.
	_up = Basis(Vector3.RIGHT, deg_to_rad(-camera_config.tilt_degrees)).y
	_nearer_per_unit = 1.0 / tan(deg_to_rad(camera_config.tilt_degrees))
	_capacity = config.pool_size * _sheets.size()
	_sheet.resize(_capacity)
	_pos.resize(_capacity)
	_dir.resize(_capacity)
	_scale.resize(_capacity)
	_age.resize(_capacity)
	_duration.resize(_capacity)
	_row.resize(_capacity)
	_follow.resize(_capacity)
	_counts.resize(_sheets.size())
	for sheet: VfxSheet in _sheets:
		var material: ShaderMaterial = sheet.material(config.ramps, config.brightness)
		var quad: QuadMesh = QuadMesh.new()
		quad.material = material
		var multimesh: MultiMesh = MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.use_custom_data = true
		multimesh.mesh = quad
		multimesh.instance_count = config.pool_size
		multimesh.visible_instance_count = 0
		multimesh.custom_aabb = AABB(Vector3(-1000.0, -10.0, -1000.0), Vector3(2000.0, 20.0, 2000.0))
		var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
		node.multimesh = multimesh
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		_multimeshes.append(multimesh)
		var buffer: PackedFloat32Array = PackedFloat32Array()
		buffer.resize(config.pool_size * STRIDE)
		_buffers.append(buffer)


func _process(delta: float) -> void:
	# Il fantasma gira a tempo reale, come tutta l'anteprima.
	var sim_delta: float = delta if ghost else delta * _sim_speed
	if ghost:
		_update_ghost(delta)
	var i: int = 0
	while i < _active:
		_age[i] += sim_delta
		if _follow[i] == 1:
			_pos[i] = _tamer_pos
		if _age[i] >= _duration[i]:
			# Finito: l'ultimo attivo prende il suo posto.
			_active -= 1
			_sheet[i] = _sheet[_active]
			_pos[i] = _pos[_active]
			_dir[i] = _dir[_active]
			_scale[i] = _scale[_active]
			_age[i] = _age[_active]
			_duration[i] = _duration[_active]
			_row[i] = _row[_active]
			_follow[i] = _follow[_active]
		else:
			i += 1
	_counts.fill(0)
	for k: int in _active:
		if _age[k] >= 0.0:
			_write(k)
	for s: int in _sheets.size():
		_multimeshes[s].visible_instance_count = _counts[s]
		if _counts[s] > 0:
			_multimeshes[s].buffer = _buffers[s]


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
	if attack.vfx_sheet != null and play_sheet(attack.vfx_sheet, shape, a, b, size, attack.attack_type.color):
		return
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
	if technique.vfx_sheet != null and _own_sheet(technique, a, b, size, color):
		return
	match technique.effect:
		TechniqueData.Effect.DASH:
			# La scia corre col mostro, poi resta un attimo.
			var travel: float = a.distance_to(b) / maxf(technique.dash_speed, 0.01)
			_line(Sheet.BEAM, a, b, size, color, travel + config.dash_tail_seconds)
		TechniqueData.Effect.STUN:
			play(technique.shape, a, b, size, color, technique.vfx)
			if technique.shape == TechniqueData.Shape.CONE:
				_mist(a, b, size, color, technique.stun_seconds)
		TechniqueData.Effect.HEAL_AND_SCALD:
			_circle(Sheet.BLAST, _tamer_pos, technique.radius, color)
			_circle(Sheet.HEAL, _tamer_pos, config.tamer_ring_radius * 1.5, color, 0.0, true)
		TechniqueData.Effect.PULL:
			_circle(Sheet.VORTEX, a, technique.radius, color, technique.duration)
		TechniqueData.Effect.ALLOUT_BOOST:
			_circle(Sheet.HEAL, _tamer_pos, config.tamer_ring_radius * 1.5, color, 0.0, true)
		TechniqueData.Effect.DECOY:
			_circle(Sheet.LURE, a, technique.radius, color, technique.duration)
		TechniqueData.Effect.SHIELD:
			_circle(Sheet.SHIELD, _tamer_pos, config.tamer_ring_radius, color, technique.duration, true)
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
func on_ground_area_started(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, seconds: float, color: Color, vfx: AttackInfo.Vfx, sheet: VfxSheet = null) -> void:
	if sheet != null and sheet.loop_frames > 0 and play_sheet(sheet, shape, a, b, size, color, seconds):
		return
	if shape == TechniqueData.Shape.LINE:
		# Una fila di fuochi lungo la linea.
		var radius: float = size * config.strip_flame_scale
		var count: int = maxi(ceili(a.distance_to(b) / maxf(radius * 1.5, 0.1)), 1)
		for k: int in count:
			_circle(Sheet.FLAMES, a.lerp(b, (k + 0.5) / count), radius, color, seconds, false, -0.04 * k)
	elif vfx == AttackInfo.Vfx.SPIKES:
		_circle(Sheet.SPIKES, a, size, color, seconds)
	else:
		_circle(Sheet.FLAMES, a, size, color, seconds)


## Da collegare al segnale reactions_triggered dell'orda: uno scoppio su ogni
## nemico che ha reagito e un lampo per ogni anello della scossa a catena.
func on_reactions_triggered(reaction: ReactionData, positions: PackedVector2Array, links: PackedVector2Array) -> void:
	var color: Color = reaction.element_a.color
	var radius: float = maxf(reaction.radius, config.reaction_min_radius)
	for k: int in mini(positions.size(), config.reaction_bursts_max):
		_circle(Sheet.BLAST, positions[k], radius, color)
	for k: int in range(0, links.size() - 1, 2):
		_line(Sheet.BEAM, links[k], links[k + 1], config.chain_width, color)


## Da collegare al segnale enemies_hit dell'orda: su ogni nemico colpito la
## stella dell'impatto con le sue scintille, più grande se era la sua debolezza.
func on_enemies_hit(positions: PackedVector2Array, _amounts: PackedFloat32Array, colors: PackedColorArray, weak: PackedByteArray) -> void:
	for k: int in positions.size():
		_circle(Sheet.HIT, positions[k], config.hit_weak_radius if weak[k] == 1 else config.hit_radius, colors[k])


## Da collegare al segnale damaged del domatore.
func on_tamer_damaged(_amount: int) -> void:
	_circle(Sheet.HIT, _tamer_pos, config.hit_radius, config.tamer_hit_color)


## Da collegare al segnale monster_stepped della squadra: la polvere dei passi.
func on_monster_stepped(at: Vector2) -> void:
	_circle(Sheet.DUST, at, config.dust_radius, Color.WHITE)


## Da collegare al segnale enemies_fell dell'orda: il tonfo e le stelline di
## chi va a terra, grandi quanto il nemico.
func on_enemies_fell(positions: PackedVector2Array, heights: PackedFloat32Array, _seconds: float) -> void:
	for k: int in positions.size():
		_circle(Sheet.THUD, positions[k], heights[k], config.dizzy_color)


## Da collegare al segnale enemies_died dell'orda: lo sbuffo di chi sparisce,
## del colore del suo elemento.
func on_enemies_died(positions: PackedVector2Array, heights: PackedFloat32Array, colors: PackedColorArray) -> void:
	for k: int in positions.size():
		_circle(Sheet.POOF, positions[k], heights[k], colors[k])


## Fa partire l'effetto di un colpo ad area. Con vfx = AUTO, o con una variante
## che non c'entra con la forma, l'animazione dipende dalla forma.
func play(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, color: Color, vfx: AttackInfo.Vfx) -> void:
	match shape:
		TechniqueData.Shape.CONE:
			_cone(Sheet.WAVES if vfx == AttackInfo.Vfx.WAVES else Sheet.SWEEP, a, b, size, color)
		TechniqueData.Shape.LINE:
			_line(Sheet.BEAM, a, b, size, color)
		_:
			match vfx:
				AttackInfo.Vfx.SPIKES:
					_circle(Sheet.SPIKES, a, size, color)
				AttackInfo.Vfx.BURST:
					_circle(Sheet.BLAST, a, size, color)
				_:
					_circle(Sheet.SLAM, a, size, color)


## Fa partire un effetto preciso della libreria. I fogli stesi a terra seguono
## cono o linea; quelli in piedi stanno sul cerchio, o in fondo al colpo se la
## forma non è un cerchio. seconds vale solo per i fogli che si ripetono.
## Risponde false se il foglio non è tra quelli preparati.
func play_sheet(sheet: VfxSheet, shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, color: Color, seconds: float = 0.0, follow: bool = false) -> bool:
	if not _index.has(sheet):
		return false
	var s: int = _index[sheet]
	var lasting: float = seconds if sheet.loop_frames > 0 else 0.0
	if sheet.flat:
		if shape == TechniqueData.Shape.CIRCLE:
			# Un foglio steso su un cerchio: parte dal centro, lungo quanto il raggio.
			_spawn(s, a, Vector2.RIGHT, Vector2.ONE * maxf(size / sheet.radius, config.min_scale), color, lasting, follow, 0.0)
		elif sheet.angle_degrees > 0.0:
			_cone(s, a, b, size if shape == TechniqueData.Shape.CONE else sheet.angle_degrees, color)
		else:
			_line(s, a, b, size if shape == TechniqueData.Shape.LINE else sheet.width, color, lasting)
	elif shape == TechniqueData.Shape.CIRCLE:
		_circle(s, a, size, color, lasting, follow)
	else:
		_circle(s, b, sheet.radius, color, lasting, follow)
	return true


## Da collegare al segnale aim_technique_changed della mira (solo sul nodo
## del fantasma): technique = null quando non si mira niente.
func on_aim_technique_changed(technique: TechniqueData, a: Vector2, b: Vector2) -> void:
	if not ghost:
		return
	var restart: bool = technique != _ghost_technique
	_ghost_technique = technique
	_ghost_a = a
	_ghost_b = b
	clear()
	if technique == null:
		return
	if restart:
		_ghost_age = 0.0
		_ghost_wait = 0.0
	if _ghost_wait > 0.0:
		return
	# Spostato il cursore: lo stesso punto dell'animazione, nel posto nuovo.
	on_technique_launched(-1, technique, a, a, b, true)
	for k: int in _active:
		_age[k] += _ghost_age


## Toglie subito tutti gli effetti in corso (serve alla galleria di prova).
func clear() -> void:
	_active = 0


# Il fantasma si ripete: finita l'animazione, una pausa e si ricomincia.
func _update_ghost(delta: float) -> void:
	if _ghost_technique == null:
		return
	if _ghost_wait > 0.0:
		_ghost_wait -= delta
		if _ghost_wait <= 0.0:
			_ghost_wait = 0.0
			_ghost_age = 0.0
			on_technique_launched(-1, _ghost_technique, _ghost_a, _ghost_a, _ghost_b, true)
		return
	_ghost_age += delta
	if _ghost_age >= config.ghost_max_seconds:
		clear()
	if _active == 0:
		_ghost_wait = maxf(config.ghost_pause_seconds, 0.001)


# Una tecnica con un effetto tutto suo. Risponde false se va disegnata nel
# modo solito.
func _own_sheet(technique: TechniqueData, a: Vector2, b: Vector2, size: float, color: Color) -> bool:
	var sheet: VfxSheet = technique.vfx_sheet
	match technique.effect:
		TechniqueData.Effect.SHIELD, TechniqueData.Effect.HEAL_AND_SCALD, TechniqueData.Effect.ALLOUT_BOOST:
			# Sul domatore, e lo segue.
			return play_sheet(sheet, TechniqueData.Shape.CIRCLE, _tamer_pos, _tamer_pos, config.tamer_ring_radius, color, technique.duration, true)
		TechniqueData.Effect.DAMAGE_AND_BURN:
			if sheet.loop_frames > 0:
				return _index.has(sheet)  # lo fa partire l'area che resta a terra
	return play_sheet(sheet, technique.shape, a, b, size, color, technique.duration)


# Un effetto in piedi su un cerchio di raggio "radius". seconds = 0: dura
# quanto è disegnato. delay: parte dopo tanti secondi.
func _circle(sheet: int, center: Vector2, radius: float, color: Color, seconds: float = 0.0, follow: bool = false, delay: float = 0.0) -> void:
	var scale: float = maxf(radius / _sheets[sheet].radius, config.min_scale)
	_spawn(sheet, center, Vector2.RIGHT, Vector2(scale, scale), color, seconds, follow, delay)


# Un effetto steso a terra dentro un cono: a = punta, b = centro del bordo lontano.
func _cone(sheet: int, a: Vector2, b: Vector2, angle_degrees: float, color: Color) -> void:
	var reach: Vector2 = b - a
	var data: VfxSheet = _sheets[sheet]
	var long: float = reach.length() / data.radius
	# Più largo o più stretto a seconda dell'apertura chiesta.
	var wide: float = long * tan(deg_to_rad(angle_degrees) * 0.5) / tan(deg_to_rad(data.angle_degrees) * 0.5)
	_spawn(sheet, a, reach.normalized(), Vector2(long, wide), color, 0.0, false, 0.0)


# Un effetto steso a terra lungo una linea larga "width".
func _line(sheet: int, a: Vector2, b: Vector2, width: float, color: Color, seconds: float = 0.0) -> void:
	var span: Vector2 = b - a
	if span.length_squared() < 0.0001:
		return
	var data: VfxSheet = _sheets[sheet]
	_spawn(sheet, a, span.normalized(), Vector2(span.length() / data.radius, width / data.width), color, seconds, false, 0.0)


# Sbuffi di nebbia sparsi dentro un cono, che partono un po' sfasati.
func _mist(a: Vector2, b: Vector2, angle_degrees: float, color: Color, seconds: float) -> void:
	var reach: Vector2 = b - a
	var half: float = deg_to_rad(angle_degrees) * 0.5
	for k: int in config.mist_puffs:
		var away: float = sqrt((k + 0.7) / config.mist_puffs) * 0.9
		var turn: float = half * 0.8 * sin(k * 2.39996)
		var point: Vector2 = a + reach.rotated(turn) * away
		_circle(Sheet.MIST, point, reach.length() * 0.3, color, seconds, false, -0.05 * k)


# Prende un posto dal pool.
func _spawn(sheet: int, at: Vector2, direction: Vector2, scale: Vector2, color: Color, seconds: float, follow: bool, delay: float) -> void:
	if _active >= _capacity:
		return  # pool esaurito: l'effetto si perde, non si crea niente di nuovo
	var i: int = _active
	_active += 1
	_sheet[i] = sheet
	_pos[i] = at
	_dir[i] = direction
	_scale[i] = scale
	_age[i] = delay
	_duration[i] = seconds if seconds > 0.0 else _sheets[sheet].seconds()
	_row[i] = config.ramps.row_of(color)
	_follow[i] = 1 if follow else 0


# Quale fotogramma mostrare. Gli effetti che restano hanno un inizio, un
# pezzo che si ripete finché dura e una chiusura.
func _frame(sheet: VfxSheet, age: float, duration: float) -> float:
	var last: int = sheet.frame_count - 1
	if sheet.loop_frames <= 0:
		# Una volta sola: tutti i fotogrammi, distesi sulla durata.
		return minf(floorf(age / duration * sheet.frame_count), last)
	var intro: float = sheet.intro_frames / sheet.fps
	var outro_frames: int = sheet.frame_count - sheet.intro_frames - sheet.loop_frames
	var outro: float = outro_frames / sheet.fps
	if duration < intro + outro:
		return minf(floorf(age / duration * sheet.frame_count), last)
	if age < intro:
		return floorf(age * sheet.fps)
	if age >= duration - outro:
		return minf(sheet.intro_frames + sheet.loop_frames + floorf((age - (duration - outro)) * sheet.fps), last)
	return sheet.intro_frames + fposmod(floorf((age - intro) * sheet.fps), sheet.loop_frames)


# Scrive nel buffer del suo foglio il riquadro di un effetto.
func _write(k: int) -> void:
	var s: int = _sheet[k]
	var slot: int = _counts[s]
	if slot >= config.pool_size:
		return
	_counts[s] = slot + 1
	var sheet: VfxSheet = _sheets[s]
	var unit: float = 1.0 / sheet.pixels_per_unit
	var wide: float = sheet.frame_size.x * unit * _scale[k].x
	var tall: float = sheet.frame_size.y * unit * _scale[k].y
	# Di quanto il centro del riquadro sta lontano dal punto d'appoggio.
	var right: float = (sheet.frame_size.x * 0.5 - sheet.origin.x) * unit * _scale[k].x
	var above: float = (sheet.origin.y - sheet.frame_size.y * 0.5) * unit * _scale[k].y
	var x_axis: Vector3
	var y_axis: Vector3
	var z_axis: Vector3
	var nearer: float = 0.0
	if sheet.flat:
		# Steso a terra: il lato lungo segue la direzione del colpo.
		x_axis = Vector3(_dir[k].x, 0.0, _dir[k].y)
		y_axis = Vector3(_dir[k].y, 0.0, -_dir[k].x)
		z_axis = Vector3.UP
	else:
		x_axis = Vector3.RIGHT
		y_axis = _up
		z_axis = x_axis.cross(y_axis)
		# Quanto scende sotto il punto d'appoggio: fin lì arriva verso la camera.
		nearer = (sheet.frame_size.y - sheet.origin.y) * unit * _scale[k].y * _nearer_per_unit
	var center: Vector3 = Vector3(_pos[k].x, GroundShapes.HEIGHT, _pos[k].y) + x_axis * right + y_axis * above
	var buffer: PackedFloat32Array = _buffers[s]
	var b: int = slot * STRIDE
	buffer[b] = x_axis.x * wide
	buffer[b + 1] = y_axis.x * tall
	buffer[b + 2] = z_axis.x
	buffer[b + 3] = center.x
	buffer[b + 4] = x_axis.y * wide
	buffer[b + 5] = y_axis.y * tall
	buffer[b + 6] = z_axis.y
	buffer[b + 7] = center.y
	buffer[b + 8] = x_axis.z * wide
	buffer[b + 9] = y_axis.z * tall
	buffer[b + 10] = z_axis.z
	buffer[b + 11] = center.z
	buffer[b + 12] = _frame(sheet, _age[k], _duration[k])
	buffer[b + 13] = float(_row[k])
	buffer[b + 14] = config.ghost_visibility if ghost else 1.0
	buffer[b + 15] = nearer
	_buffers[s] = buffer


## Da collegare al segnale tilt_changed della camera: gli effetti in piedi
## restano rivolti alla camera anche quando in Focus si abbassa.
func on_camera_tilt_changed(tilt_degrees: float) -> void:
	_up = Basis(Vector3.RIGHT, deg_to_rad(-tilt_degrees)).y
	_nearer_per_unit = 1.0 / tan(deg_to_rad(tilt_degrees))
