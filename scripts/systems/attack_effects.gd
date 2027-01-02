class_name AttackEffects
extends Node3D
## Sistema Effetti degli attacchi: fa vedere attacchi base, tecniche,
## passive e reazioni. Solo disegno: il danno lo applica l'orda, i tempi e le
## aree li decidono squadra e combattimento (che avvisano con dei segnali).
## Gli effetti sono pixel art già disegnata dal forno (tools/vfx_bake.py) e
## salvata come fogli di fotogrammi: qui si sceglie quale foglio usare per ogni
## colpo, dove metterlo, quanto grande e a che fotogramma è. Il colore lo dà
## la scala dell'elemento del colpo.
## L'effetto si sceglie da forma ed effetto del colpo; i dati di un mostro o di
## una tecnica possono chiederne una variante (TechniqueData.Vfx).
## Le tecniche, gli attacchi e le passive delle 8 linee usano gli stessi fogli:
## tagliola = scudo piccolo, sfera della Gemmazione = esca, pioggia del
## Diluvio = nebbia d'acqua nel cerchio, terra smossa = nebbia di polvere,
## scia di rovi = fila di spuntoni, Campo di rovi = spuntoni sparsi nel cerchio,
## foglie del Ventaglio = getti.
## In più c'è una libreria di effetti fatti per una mossa precisa: i dati di
## un mostro o di una tecnica ne indicano uno (vfx_sheet) e si usa quello.
## Gli effetti stanno in un pool creato all'avvio: gli attivi occupano i primi
## posti degli array (da 0 a _active). Ogni foglio ha il suo MultiMesh.

## I fogli, nell'ordine in cui vengono preparati.
## Un effetto rifatto a volume vero va disegnato dal sistema VolumeEffects:
## da collegare al suo play.
signal volume_requested(volume: VfxVolume, at: Vector2, size: float, color: Color, seconds: float, follow: bool, delay: float, direction: Vector2, across: float)
## Quanta forza hanno gli effetti a volume chiesti da qui in poi (1 = piena):
## cambia attorno agli attacchi base, che sono più sobri (vedi
## base_attack_strength). Da collegare a on_strength_changed di VolumeEffects.
## È un segnale a parte per non cambiare volume_requested, che altri ascoltano.
signal volume_strength_changed(strength: float)
## Solo per l'anteprima della mira (ghost), che ha un suo sistema di effetti a
## volume: toglili tutti (da collegare a clear) e mandali avanti di tanti
## secondi (da collegare a advance).
signal volumes_cleared
## Da collegare a on_volume_ended di VolumeEffects: un effetto che resta finisce adesso.
signal volume_ended(at: Vector2)
signal volumes_advanced(seconds: float)

enum Sheet { SLAM, BLAST, SPIKES, FLAMES, VORTEX, SHIELD, HEAL, LURE, MIST, SWEEP, WAVES, BEAM, HIT, DUST, THUD, POOF }

## Numeri per effetto nel buffer del MultiMesh: 12 di posizione/forma, 4 di dato extra.
const STRIDE: int = 16
## Quanto si allarga in più un ventaglio di 180 gradi rispetto a uno di 90 (_spread).
const WIDEST_SPREAD: float = 0.6
## La punta di luce che esce da un foro della vespa.
const HOLE_EXIT: VfxSheet = preload("res://data/vfx/through_and_out.tres")

## Ogni quanto parte una folata di un cono che resta a terra.
const GUST_SECONDS: float = 0.45

@export var config: AttackEffectsConfig
## Gli incastri: da qui i colori (vuoto = non si vedono).
@export var interlocks_config: InterlockConfig
## Per mettere gli effetti in piedi con la stessa inclinazione della camera.
@export var camera_config: CameraConfig
## Le colline (vuoto = tutto piatto).
@export var terrain: TerrainData
## Di quanto si alzano verso chi guarda i fogli stesi a terra, in gradi (0 =
## stesi del tutto). Serve al duello, dove la camera è quasi raso terra.
@export_range(0.0, 45.0, 1.0, "degrees") var flat_rise: float = 0.0
## Acceso: questo nodo disegna solo il fantasma della mira (l'effetto della
## tecnica che si sta mirando, ripetuto e mezzo trasparente, a tempo reale).
@export var ghost: bool = false

# I prossimi effetti restano della misura chiesta, anche piccola (i colpi del boss del duello).
var _exact: bool = false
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
var _right: Vector3 = Vector3.RIGHT
# Inclinazione e rotazione della camera (la rotazione solo nel Focus e nella
# raffica): gli sprite le seguono.
# Carica della raffica: se è in corso e dov'è il mostro che sta per lanciare.
var _windup: bool = false
var _windup_subject: Vector2 = Vector2.ZERO
var _view_tilt: float = 0.0
var _view_turn: float = 0.0

# Un punto del terreno più in basso sullo schermo di un'unità è più vicino
# alla camera di tanto: serve per decidere chi copre chi.
var _nearer_per_unit: float = 0.0
var _sim_speed: float = 1.0
var _tamer_pos: Vector2 = Vector2.ZERO
# Fantasma: la tecnica mirata e dove, e da quanto gira la ripetizione.
var _volumes: Array[VfxVolume] = []
var _ghost_technique: TechniqueData = null
var _ghost_a: Vector2 = Vector2.ZERO
var _ghost_b: Vector2 = Vector2.ZERO
var _ghost_age: float = 0.0
var _ghost_wait: float = 0.0
# L'anteprima della mira ha un sistema di effetti a volume collegato: allora
# mostra gli stessi disegni della partita, non i fogli piatti di una volta.
var _ghost_volumes: bool = false
# La mossa da imparare (CardScene): i numeri di sempre, da rimettere, e quanto va piano.
var _usual: AttackEffectsConfig
var _trial_pace: float = 1.0
# Ha chiesto effetti a volume che non sono ancora finiti.
var _ghost_running: bool = false


func _ready() -> void:
	if ghost and volume_requested.has_connections():
		_ghost_volumes = true
		volume_strength_changed.emit(config.ghost_visibility)
	_sheets = [config.slam, config.blast, config.spikes, config.flames, config.vortex, config.shield,
			config.heal, config.lure, config.mist, config.sweep, config.waves, config.beam, config.hit,
			config.dust, config.thud, config.poof]
	# Gli effetti che hanno una versione a volume, al posto del loro foglio.
	_volumes.resize(_sheets.size())
	_volumes[Sheet.SLAM] = config.slam_volume
	_volumes[Sheet.BLAST] = config.blast_volume
	_volumes[Sheet.HIT] = config.hit_volume
	_volumes[Sheet.DUST] = config.dust_volume
	_volumes[Sheet.THUD] = config.thud_volume
	_volumes[Sheet.POOF] = config.poof_volume
	_volumes[Sheet.FLAMES] = config.flames_volume
	_volumes[Sheet.SPIKES] = config.spikes_volume
	_volumes[Sheet.MIST] = config.mist_volume
	_volumes[Sheet.VORTEX] = config.vortex_volume
	_volumes[Sheet.SHIELD] = config.shield_volume
	_volumes[Sheet.HEAL] = config.heal_volume
	_volumes[Sheet.LURE] = config.lure_volume
	_volumes[Sheet.SWEEP] = config.sweep_volume
	_volumes[Sheet.WAVES] = config.waves_volume
	_volumes[Sheet.BEAM] = config.beam_volume
	_sheets.append_array(config.library)
	# Anche gli effetti della libreria possono avere la versione a volume.
	for k: int in config.library.size():
		_volumes.append(config.library_volumes[k] if k < config.library_volumes.size() else null)
	for k: int in _sheets.size():
		_index[_sheets[k]] = k
	# Gli effetti in piedi guardano la camera: stessa inclinazione e rotazione, nessun billboard.
	_view_tilt = camera_config.tilt_degrees
	_set_view()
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
		if sheet.flat:
			TerrainData.bend_sheet(terrain, quad, material)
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
	var sim_delta: float = delta * (_trial_pace if ghost else _sim_speed)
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
		if _age[k] >= 0.0 and not (not ghost and _hidden_at(_pos[k])):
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
	# Gli attacchi base partono di continuo: il loro effetto è più sobrio di
	# quello di una tecnica (vedi base_attack_strength).
	var sober: bool = config.base_attack_strength < 1.0 and not ghost
	if sober:
		volume_strength_changed.emit(config.base_attack_strength)
	var color: Color = color_of(attack)
	if attack.vfx_sheet == null or not play_sheet(attack.vfx_sheet, shape, a, b, size, color):
		play(shape, a, b, size, color, attack.vfx)
	if sober:
		volume_strength_changed.emit(1.0)


## Il colore di un attacco base: il suo elemento, o quello dello stato che gli ha dato un frutto.
func color_of(attack: AttackInfo) -> Color:
	return attack.trace.tint.color if attack.trace != null and attack.trace.tint != null else attack.attack_type.color


## Da collegare al segnale technique_launched della squadra: ogni effetto di
## tecnica ha la sua animazione.
## Quello che arriva dopo il lancio (atterraggio del balzo, Trivella che
## riemerge, cristalli, tagliole, aree a terra) lo manda il combattimento.
func on_technique_launched(slot: int, technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2) -> void:
	# Bayonet Charge: la scia arriva fin dove si è fermato (lo dice l'orda, prima di qui).
	if _charge_stop.is_finite() and technique.skewer > 0.0:
		b = _charge_stop
	_charge_stop = Vector2.INF
	# Latch On: i denti sono addosso a chi ha preso.
	if _latch_at.is_finite() and technique.latches:
		a = _latch_at
		b = _latch_at
	_latch_at = Vector2.INF
	var color: Color = technique.type.color
	var size: float = technique.radius
	match technique.shape:
		TechniqueData.Shape.LINE:
			size = technique.width
		TechniqueData.Shape.CONE:
			size = technique.angle_degrees
	# Le mosse che aiutano un alleato (Incoraggia, Lecca ferite, Riparo): il
	# disegno è su di lui (a = dov'è), e se è il domatore lo segue.
	if technique.helps_ally():
		var on_tamer: bool = technique.ally == TechniqueData.ALLY_TAMER and not ghost
		if technique.vfx_sheet == null or not play_sheet(technique.vfx_sheet, TechniqueData.Shape.CIRCLE, a, a, config.tamer_ring_radius, color, 0.0, on_tamer):
			_circle(Sheet.HEAL, a, config.tamer_ring_radius, color, 0.0, on_tamer)
		if technique.effect == TechniqueData.Effect.SHIELD and on_tamer:
			# Finché regge, lo scudo attorno al domatore (sui mostri lo dice la barretta).
			# Arriva quando gli scudetti del suo disegno stanno per sparire.
			_circle(Sheet.SHIELD, _tamer_pos, config.tamer_ring_radius, color, technique.duration, true, -config.shield_after_seconds)
		return
	if technique.grows_with_gauge() and not ghost:
		return
	# Hot Pursuit si vede a ogni morso, Bare Bones su chi riceve l'osso: li mostra il combattimento (slot -1 =
	# la prova sul campo, che un combattimento non ce l'ha).
	if technique.effect in [TechniqueData.Effect.CHASE, TechniqueData.Effect.BONES, TechniqueData.Effect.CALL_HOME, TechniqueData.Effect.STORM, TechniqueData.Effect.CIRCUIT] and not ghost and slot >= 0:
		return
	# Un colpo a testa: li mostra il combattimento, sotto chi li prende. Nella mira si
	# accendono i nemici scelti.
	# Hot Air si vede a ogni rimbalzo, Follow the Leader sulla preda.
	if technique.effect in [TechniqueData.Effect.SCATTER, TechniqueData.Effect.BALLOON, TechniqueData.Effect.RALLY]:
		return
	match technique.effect:
		TechniqueData.Effect.SQUAD_BOOST:
			# Scintilla a tutti: la carica sul mostro (il suo foglio, o la
			# cura) e un anello attorno al domatore, perché vale per tutti.
			if technique.vfx_sheet == null or not play_sheet(technique.vfx_sheet, TechniqueData.Shape.CIRCLE, origin, origin, config.tamer_ring_radius, color):
				_circle(Sheet.HEAL, origin, config.tamer_ring_radius, color)
			_circle(Sheet.HEAL, _tamer_pos, config.tamer_ring_radius * 1.5, color, 0.0, true)
			return
		TechniqueData.Effect.BOLT_RAIN:
			# Thunderhead: un lampo dal mostro che chiama il fulmine; i fulmini
			# arrivano dal combattimento. Il fantasma della mira non ha il
			# combattimento: fa cadere qualche fulmine nel cerchio attorno al
			# mostro.
			_circle(Sheet.BLAST, origin, config.tamer_ring_radius, color)
			if ghost:
				_ghost_bolts(technique, color, origin)
			return
		TechniqueData.Effect.DISCHARGE:
			# Blow a Fuse: lo scoppio arriva dal combattimento, grande quanto
			# era carica la batteria. Il fantasma della mira non ha il
			# combattimento: mostra lo scoppio con la batteria vuota.
			if ghost:
				play(TechniqueData.Shape.CIRCLE, origin, origin, technique.radius, color, _launch_vfx(technique))
			return
		TechniqueData.Effect.FLURRY:
			# Flurry: i graffi arrivano dal combattimento, uno per volta, sul
			# nemico che prendono. Il fantasma della mira non ha il
			# combattimento: mostra i graffi in fondo al cono.
			if ghost:
				var scratches: float = maxf(technique.hit_radius, config.reaction_min_radius)
				if technique.vfx_sheet == null or not play_sheet(technique.vfx_sheet, TechniqueData.Shape.CIRCLE, b, b, scratches, color):
					_circle(Sheet.HIT, b, scratches, color)
			return
	# Passo M23: le barriere spuntano da terra (finché durano le disegna
	# BarrierView): qui il colpo di lancio, nell'anello o in fila lungo il
	# muro. Il fantasma della mira mostra il muro come una striscia.
	if technique.barrier_life > 0.0:
		# Chi fa da muro in persona ha il suo segno attorno, che arriva dal combattimento.
		if technique.wall_in_person and not ghost:
			return
		var barrier: BarrierInfo = technique.barrier_at(origin, a, size)
		var vfx: TechniqueData.Vfx = _launch_vfx(technique)
		if barrier.ring:
			play(TechniqueData.Shape.CIRCLE, barrier.center, barrier.center, barrier.radius + barrier.thickness * 0.5, color, vfx)
			return
		var ends: PackedVector2Array = barrier.ends()
		if ghost:
			_line(Sheet.BEAM, ends[0], ends[1], barrier.thickness, color)
			return
		var puffs: int = maxi(ceili(ends[0].distance_to(ends[1])), 1)
		for k: int in puffs:
			var point: Vector2 = ends[0].lerp(ends[1], (k + 0.5) / puffs)
			play(TechniqueData.Shape.CIRCLE, point, point, maxf(barrier.thickness, 0.5), color, vfx)
		return
	# Passo M25: le evocazioni. Le creature e la polvere quando nascono le
	# disegna il sistema Evocazioni; il fantasma della mira mostra il cerchio
	# della caccia (attorno al domatore, se lo seguono).
	if technique.summon_count > 0:
		if ghost:
			var hunt: Vector2 = _tamer_pos if technique.follows_tamer else a
			play(TechniqueData.Shape.CIRCLE, hunt, hunt, size, color, TechniqueData.Vfx.CRACKS)
		return
	# Powder Keg (passo M20): la miccia accesa dove scoppierà; lo scoppio
	# arriva dal combattimento. Il fantasma della mira mostra lo scoppio.
	if technique.throws_castle and not ghost:
		return  # in volo c'è il castello; dove cade lo mostra il combattimento
	if technique.fuse_seconds > 0.0 and technique.shape == TechniqueData.Shape.CIRCLE:
		for point: Vector2 in technique.strike_points(origin, a, size):
			if ghost:
				play(TechniqueData.Shape.CIRCLE, point, point, size, color, _launch_vfx(technique))
			else:
				# Passo M26: un colpo che arriva dopo ma non brucia (Downdraft
				# col suo Scambio) mostra un piccolo vortice al posto della miccia.
				var fuse: Sheet = Sheet.FLAMES if technique.type.element_state == TypeData.ElementState.BURN else Sheet.VORTEX
				_circle(fuse, point, size * config.fuse_flame_scale, color, technique.fuse_seconds)
		return
	# Heads or Tails: prima il richiamo del fiore; la coda la mostra il combattimento quando cala.
	if technique.lure_radius > 0.0 and not ghost and slot >= 0:
		_circle(Sheet.LURE, a, technique.radius, color, technique.fuse_seconds)
		return
	# Le Forme del passo M20: tre colpi a triangolo, tre linee a ventaglio
	# (gli stessi punti del combattimento).
	if technique.effect == TechniqueData.Effect.DAMAGE or technique.effect == TechniqueData.Effect.DAMAGE_AND_BURN:
		var pieces: PackedVector2Array = PackedVector2Array([a, b])
		if technique.shape == TechniqueData.Shape.LINE:
			pieces = technique.line_pieces(a, b, size)
		elif technique.shape == TechniqueData.Shape.CIRCLE and (technique.split_strikes > 1 or technique.second_eye):
			pieces = PackedVector2Array()
			for point: Vector2 in technique.strike_points(origin, a, size):
				pieces.append(point)
				pieces.append(point)
		if pieces.size() > 2:
			for k: int in range(0, pieces.size(), 2):
				_launch_piece(technique, origin, pieces[k], pieces[k + 1], size, color)
			return
	# Passo M24: le due esche più deboli (Forma dell'esca), negli stessi punti
	# del combattimento.
	if technique.effect == TechniqueData.Effect.DECOY and technique.split_strikes > 1:
		for point: Vector2 in technique.strike_points(origin, a, size):
			_launch_piece(technique, origin, point, point, size, color)
		return
	_launch_piece(technique, origin, a, b, size, color)


# Il colpo di lancio di una tecnica (o di uno dei pezzi della sua Forma).
func _launch_piece(technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2, size: float, color: Color) -> void:
	if technique.vfx_sheet != null and _own_sheet(technique, a, b, size, color):
		return
	match technique.effect:
		TechniqueData.Effect.DASH, TechniqueData.Effect.DASH_AND_BURN:
			# La scia corre col mostro, poi resta un attimo (le fiamme che
			# restano arrivano dal combattimento).
			var travel: float = a.distance_to(b) / maxf(technique.dash_speed, 0.01)
			_line(Sheet.BEAM, a, b, size, color, travel + config.dash_tail_seconds)
		TechniqueData.Effect.DASH_TO_TAMER:
			# Scatto verso il domatore, poi lo scoppio dove atterra.
			var run: float = origin.distance_to(a) / maxf(technique.dash_speed, 0.01)
			_line(Sheet.BEAM, origin, a, config.dash_width, color, run + config.dash_tail_seconds)
			play(TechniqueData.Shape.CIRCLE, a, a, technique.radius, color, _launch_vfx(technique))
		TechniqueData.Effect.LEAP_AND_BURN, TechniqueData.Effect.BURROW, TechniqueData.Effect.CRYSTAL_RAIN, TechniqueData.Effect.TRAP:
			# Si vede all'arrivo: lo dice il combattimento. Il fantasma della
			# mira non ha il combattimento: mostra il colpo nell'area mirata.
			if ghost:
				play(technique.shape, a, b, size, color, _launch_vfx(technique))
		TechniqueData.Effect.STAT_BOOST, TechniqueData.Effect.HEARTBEAT_RUSH:
			# Potenziamento (e Wing Frenzy, il battito al massimo): la cura
			# attorno al mostro.
			_circle(Sheet.HEAL, origin, config.tamer_ring_radius, color)
		TechniqueData.Effect.NEEDLE_STORM:
			# Needlestorm: un piccolo vortice attorno al mostro finché dura
			# (gli aghi sono proiettili: li disegna il loro sistema). Il
			# fantasma della mira mostra dove li manda.
			_circle(Sheet.VORTEX, origin, config.tamer_ring_radius, color, technique.duration)
			if ghost:
				play(TechniqueData.Shape.CIRCLE, a, a, technique.radius, color, TechniqueData.Vfx.AUTO)
		TechniqueData.Effect.CHAIN:
			# Il lampo dal mostro al primo nemico; i salti arrivano dall'orda.
			# Il fantasma della mira non ha l'orda: li mostra attorno al mostro.
			if ghost:
				_ghost_chain(technique, origin, color)
				return
			_chain_link(origin, a, technique.type, color, maxf(technique.radius, config.reaction_min_radius))
		TechniqueData.Effect.RAIN:
			# Il colpo di lancio, poi la pioggia che resta nel cerchio (o lungo
			# la striscia: Forma di Downpour). Quella che segue il domatore la
			# fa rivedere il combattimento dov'è (passo M21); il fantasma la mostra.
			play(technique.shape, a, b, size, color, _launch_vfx(technique))
			if (not technique.follows_tamer and not technique.follows_enemy) or ghost:
				if technique.shape == TechniqueData.Shape.LINE:
					on_ground_area_started(TechniqueData.Shape.LINE, a, b, size, technique.duration, color, TechniqueData.Vfx.CRACKS)
				else:
					_puffs(a, technique.radius, color, technique.duration)
		TechniqueData.Effect.STUN:
			play(technique.shape, a, b, size, color, technique.vfx)
			if technique.shape == TechniqueData.Shape.CONE:
				_mist(a, b, size, color, technique.stun_seconds)
		TechniqueData.Effect.HEAL_AND_SCALD:
			if technique.duration > 0.0:
				# Hot Spring (passo M21): la pozza d'acqua sotto il domatore, che
				# resta dov'è o (con la sua Forma) gli resta sotto.
				if technique.follows_tamer:
					_circle(Sheet.MIST, _tamer_pos, technique.radius, color, technique.duration, true)
				else:
					_puffs(_tamer_pos, technique.radius, color, technique.duration)
			else:
				_circle(Sheet.BLAST, _tamer_pos, technique.radius, color)
			_circle(Sheet.HEAL, _tamer_pos, config.tamer_ring_radius * 1.5, color, 0.0, true)
		TechniqueData.Effect.REWIND:
			# Ebb Tide (passo M21): l'acqua che torna indietro sul domatore.
			_circle(Sheet.WAVES, _tamer_pos, config.tamer_ring_radius * 1.5, color, 0.0, true)
			_circle(Sheet.HEAL, _tamer_pos, config.tamer_ring_radius * 1.5, color, 0.0, true)
		TechniqueData.Effect.PULL:
			# Passo M24: Grapple, il tentacolo verso chi afferra lo manda il
			# combattimento; il fantasma della mira mostra dove cerca.
			if technique.grab_count > 0:
				if ghost:
					play(TechniqueData.Shape.CIRCLE, a, a, technique.radius, color, TechniqueData.Vfx.AUTO)
			else:
				_circle(Sheet.VORTEX, a, technique.radius, color, technique.duration)
		TechniqueData.Effect.DECOY:
			_circle(Sheet.LURE, a, technique.radius, color, technique.duration)
		TechniqueData.Effect.SHIELD:
			_circle(Sheet.SHIELD, _tamer_pos, config.tamer_ring_radius, color, technique.duration, true)
		TechniqueData.Effect.WARD:
			_circle(Sheet.WAVES, _tamer_pos, technique.radius, color, technique.duration, true)
		_:
			# Danno, danno con area che resta, respinta: il colpo di lancio.
			# Per i cerchi delle tecniche, senza variante, uno scoppio.
			# Un Campo (passo N7) al lancio non colpisce: si vede solo l'area che
			# resta, che manda il combattimento. Il fantasma della mira non ha il
			# combattimento: l'area la mostra lui.
			if ghost and technique.effect == TechniqueData.Effect.DAMAGE_AND_BURN:
				_ghost_area(technique, a, b, size, color)
			if technique.no_launch_hit:
				return
			var vfx: TechniqueData.Vfx = _launch_vfx(technique)
			if technique.effect == TechniqueData.Effect.DAMAGE_AND_BURN:
				vfx = TechniqueData.Vfx.BURST
			play(technique.shape, a, b, size, color, vfx)


## Da collegare al segnale ground_area_started del combattimento: un'area che
## resta a terra e fa danno nel tempo. Di solito brucia; con la variante
## SPIKES tiene fuori gli spuntoni finché dura (anche lungo una striscia: la
## scia di rovi della lumaca); con CRACKS si alza la polvere (terra smossa).
func on_ground_area_started(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, seconds: float, color: Color, vfx: TechniqueData.Vfx, effect_sheet: VfxSheet = null) -> void:
	if effect_sheet != null and effect_sheet.loop_frames > 0 and play_sheet(effect_sheet, shape, a, b, size, color, seconds):
		return
	# Il campo elettrico di Static Pulse: la sua onda, piccola, a ogni giro; niente fiamme.
	if effect_sheet != null and vfx == TechniqueData.Vfx.BURST and play_sheet(effect_sheet, shape, a, b, size, color):
		return
	# Un cono che resta (Headwind): una folata dopo l'altra, finché dura.
	if shape == TechniqueData.Shape.CONE:
		for k: int in range(1, floori(seconds / GUST_SECONDS)):
			_cone(Sheet.SWEEP, a, b, size, color, k * GUST_SECONDS)
		return
	var sheet: Sheet = Sheet.FLAMES
	if vfx == TechniqueData.Vfx.SPIKES:
		sheet = Sheet.SPIKES
	elif vfx == TechniqueData.Vfx.CRACKS:
		sheet = Sheet.MIST
	if shape == TechniqueData.Shape.LINE:
		# Una fila di fuochi (o di spuntoni, più radi e più bassi) lungo la linea.
		var radius: float = size * config.strip_flame_scale
		var spacing: float = radius * 1.5
		if sheet == Sheet.SPIKES:
			radius = size * config.strip_spike_scale
			spacing = config.strip_spike_spacing
		var count: int = maxi(ceili(a.distance_to(b) / maxf(spacing, 0.1)), 1)
		# In fila gli spuntoni sono tanti e piccoli: a volume bastano tre per posto.
		var strip: VfxVolume = config.spike_trio_volume if sheet == Sheet.SPIKES else null
		for k: int in count:
			_circle(sheet, a.lerp(b, (k + 0.5) / count), radius, color, seconds, false, -0.04 * k, strip)
	elif sheet == Sheet.MIST:
		_puffs(a, size, color, seconds)
	elif sheet == Sheet.SPIKES and size > config.field_spike_radius * 1.5:
		_spike_field(a, size, color, seconds)
	else:
		_circle(sheet, a, size, color, seconds)


## Da collegare al segnale hole_crossed dell'orda: il colpo di un compagno esce dal foro, dalla parte opposta.
func on_hole_crossed(from: Vector2, to: Vector2, width: float, attack: AttackInfo) -> void:
	play_sheet(HOLE_EXIT, TechniqueData.Shape.LINE, from, to, width, attack.attack_type.color if attack.attack_type != null else Color.WHITE)


## Da collegare al segnale latched dell'orda.
func on_latched(_source: int, at: Vector2, _radius: float, _seconds: float) -> void:
	_latch_at = at


## Da collegare al segnale charge_stopped dell'orda.
func on_charge_stopped(_source: int, at: Vector2) -> void:
	_charge_stop = at


var _charge_stop: Vector2 = Vector2.INF
var _latch_at: Vector2 = Vector2.INF


## Da collegare al segnale hit_area_shown del combattimento: un colpo che
## arriva dopo il lancio (atterraggio, riemersione, cristallo, scheggia,
## pulsazione o scoppio di una sfera, tagliola che scatta, fulmine
## del Temporale). sheet: un effetto preciso della libreria, se c'è.
func on_hit_area_shown(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, color: Color, vfx: TechniqueData.Vfx, sheet: VfxSheet = null) -> void:
	if sheet != null and play_sheet(sheet, shape, a, b, size, color):
		return
	play(shape, a, b, size, color, vfx)


## Da collegare al segnale attack_landed di EliteAttacks: il colpo di un élite
## con l'effetto della sua tecnica (il foglio della libreria, o quello scelto
## da forma e variante), colorato con la scala dei nemici (color). Il colpo
## arriva tutto insieme: niente che resta a terra, perché non fa più danno.
func on_elite_attack_landed(_attack: int, _elite: int, technique: TechniqueData, shape: TechniqueData.Shape, a: PackedVector2Array, b: PackedVector2Array, size: float, color: Color, _hit_tamer: bool) -> void:
	for k: int in a.size():
		if technique.vfx_sheet != null and play_sheet(technique.vfx_sheet, shape, a[k], b[k], size, color):
			continue
		if technique.effect == TechniqueData.Effect.PULL:
			_circle(Sheet.VORTEX, a[k], size, color)
		else:
			play(shape, a[k], b[k], size, color, _launch_vfx(technique))


## Da collegare al segnale trap_placed del combattimento: la tagliola resta a
## terra (uno scudo piccolo) finché scatta o scade.
func on_trap_placed(center: Vector2, radius: float, seconds: float, color: Color) -> void:
	_flat_circle(Sheet.SHIELD, center, radius, color, seconds)


## Da collegare al segnale trap_removed del combattimento.
func on_trap_removed(center: Vector2) -> void:
	for i: int in _active:
		if _sheet[i] == Sheet.SHIELD and _follow[i] == 0 and _pos[i] == center:
			_duration[i] = _age[i]  # sparisce al prossimo frame
			return


## Da collegare al segnale ground_area_ended del combattimento.
func on_ground_area_ended(center: Vector2) -> void:
	for i: int in _active:
		if _follow[i] == 0 and _pos[i] == center:
			_duration[i] = minf(_duration[i], _age[i])
	volume_ended.emit(center)


## Da collegare al segnale lure_changed della squadra (Luce esca della
## tartaruga): l'esca (anelli che vanno verso il centro) finché è accesa; si
## spegne quando lei la spegne.
func on_lure_changed(_monster: int, active: bool, center: Vector2, radius: float, _pull_speed: float, seconds: float, color: Color) -> void:
	if active:
		_circle(Sheet.LURE, center, radius, color, seconds)
		return
	for i: int in _active:
		if _sheet[i] == Sheet.LURE and _follow[i] == 0 and _pos[i] == center:
			_duration[i] = minf(_duration[i], _age[i])  # sparisce al prossimo frame
			return


## Da collegare al segnale chain_struck dell'orda: un lampo per ogni salto
## del Lampo a catena.
func on_chain_struck(links: PackedVector2Array, attack_type: TypeData) -> void:
	var color: Color = attack_type.color if attack_type != null else Color.WHITE
	for k: int in range(0, links.size() - 1, 2):
		_chain_link(links[k], links[k + 1], attack_type, color, config.reaction_min_radius)


## Da collegare al segnale reactions_triggered dell'orda: uno scoppio su ogni
## nemico che ha reagito e un lampo per ogni anello della scossa a catena.
func on_reactions_triggered(reaction: ReactionData, positions: PackedVector2Array, links: PackedVector2Array, _source: int) -> void:
	var color: Color = reaction.element_a.color
	var radius: float = maxf(reaction.burst_radius(), config.reaction_min_radius)
	for k: int in mini(positions.size(), config.reaction_bursts_max):
		_circle(Sheet.BLAST, positions[k], radius, color)
	for k: int in range(0, links.size() - 1, 2):
		_line(Sheet.BEAM, links[k], links[k + 1], config.chain_width, color)


## Da collegare al segnale interlock_worked di orda e squadra: una stella su chi l'ha fatto
## scattare, del colore dello stato (i corrotti battuti hanno già il loro sbuffo).
func on_interlock_worked(state: TypeData.ElementState, positions: PackedVector2Array) -> void:
	var lock: InterlockData = interlocks_config.of(state) if interlocks_config != null else null
	if lock == null or state == TypeData.ElementState.CORRUPTED:
		return
	for k: int in mini(positions.size(), config.reaction_bursts_max):
		_circle(Sheet.HIT, positions[k], config.hit_weak_radius, lock.element.color)


## Da collegare al segnale omens_fulfilled dell'orda: dove il presagio si avvera si accende
## una fiamma.
func on_omens_fulfilled(_count: int, spots: PackedVector2Array, _source: int) -> void:
	if config.omen_sheet == null:
		return
	for k: int in mini(spots.size(), config.omen_flames_max):
		play_sheet(config.omen_sheet, TechniqueData.Shape.CIRCLE, spots[k], spots[k], config.omen_sheet.radius, config.omen_type.color)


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


## Da collegare al segnale elite_purified dell'orda: l'élite del patto,
## tornato carino, sparisce in una luce con le scintille (non con lo sbuffo).
func on_elite_purified(_id: int, position: Vector2, _height: float) -> void:
	_circle(Sheet.HEAL, position, config.purify_radius, config.purify_color, 0.0, false, 0.0, config.purify_volume)


## Fa partire l'effetto di un colpo ad area. Con vfx = AUTO, o con una variante
## che non c'entra con la forma, l'animazione dipende dalla forma.
func play(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, color: Color, vfx: TechniqueData.Vfx) -> void:
	match shape:
		TechniqueData.Shape.CONE:
			_cone(Sheet.WAVES if vfx == TechniqueData.Vfx.WAVES else Sheet.SWEEP, a, b, size, color)
		TechniqueData.Shape.LINE:
			_line(Sheet.BEAM, a, b, size, color)
		_:
			match vfx:
				TechniqueData.Vfx.SPIKES:
					_circle(Sheet.SPIKES, a, size, color)
				TechniqueData.Vfx.BURST:
					_circle(Sheet.BLAST, a, size, color)
				TechniqueData.Vfx.CRACKS:
					_circle(Sheet.MIST, a, size, color)
				_:
					_circle(Sheet.SLAM, a, size, color)


## Quanti effetti sono attivi adesso, e quanti ce ne stanno al massimo (per
## le scene di prova).
func active_count() -> int:
	return _active


func capacity() -> int:
	return _capacity


# La variante del colpo di lancio di una tecnica: quella dei dati o, se è
# AUTO, uno scoppio (per i cerchi; coni e linee hanno le loro).
static func _launch_vfx(technique: TechniqueData) -> TechniqueData.Vfx:
	return technique.vfx if technique.vfx != TechniqueData.Vfx.AUTO else TechniqueData.Vfx.BURST


# Sbuffi sparsi dentro un cerchio che restano seconds secondi (pioggia del
# Diluvio, polvere della terra smossa).
func _puffs(center: Vector2, radius: float, color: Color, seconds: float) -> void:
	_circle(Sheet.MIST, center, radius * 0.45, color, seconds)
	for k: int in config.mist_puffs - 1:
		var point: Vector2 = center + Vector2.from_angle(k * 2.39996) * radius * 0.6 * sqrt((k + 0.7) / config.mist_puffs)
		_circle(Sheet.MIST, point, radius * 0.4, color, seconds, false, -0.05 * k)


# Un cerchio grande pieno di rovi (Campo di rovi): spuntoni piccoli sparsi su
# una spirale che copre tutto il cerchio, che spuntano un po' sfasati.
func _spike_field(center: Vector2, radius: float, color: Color, seconds: float) -> void:
	var small: float = config.field_spike_radius
	var count: int = clampi(ceili(pow(radius / small, 2.0) * 0.5), 1, maxi(config.field_spike_max, 1))
	for k: int in count:
		var point: Vector2 = center + Vector2.from_angle(k * 2.39996) * (radius - small * 0.5) * sqrt((k + 0.5) / count)
		_circle(Sheet.SPIKES, point, small, color, seconds, false, -0.03 * k, config.spike_trio_volume)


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
			_cone(s, a, b, size if shape == TechniqueData.Shape.CONE else sheet.angle_degrees, color, 0.0, lasting)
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
	# La stessa mossa? Coi colpi legati la mira ne manda ogni volta una copia cresciuta.
	var restart: bool = technique == null or _ghost_technique == null or technique.source_file() != _ghost_technique.source_file()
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
	on_technique_launched(-1, technique, a, a, b)
	for k: int in _active:
		_age[k] += _ghost_age
	if _ghost_volumes and _ghost_age > 0.0:
		volumes_advanced.emit(_ghost_age)


## Da collegare al segnale trial_changed di CardScene: qui si guarda una mossa provata sul campo, quindi si disegna
## intera e non a mezza forza. lasting = quanto resta al più un disegno; pace = quanto va piano.
func on_trial_changed(active: bool, lasting: float, pace: float) -> void:
	if not ghost or active == (_usual != null):
		return
	clear()
	_trial_pace = pace
	if active:
		_usual = config
		config = config.duplicate() as AttackEffectsConfig
		config.ghost_visibility = 1.0
		config.ghost_max_seconds = lasting
	else:
		config = _usual
		_usual = null
	volume_strength_changed.emit(config.ghost_visibility)


## Da collegare al segnale trial_drawn di CardScene: la mossa parte da origin, coi suoi due punti veri (null = via
## tutto). picks = chi prende un colpo a testa (SCATTER).
func on_trial_drawn(technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2, picks: PackedVector2Array) -> void:
	clear()
	if technique == null:
		return
	var size: float = technique.hit_radius
	if technique.effect == TechniqueData.Effect.RALLY:
		size = technique.radius
	elif technique.effect == TechniqueData.Effect.BALLOON:
		size = technique.width
	for at: Vector2 in picks:
		if technique.vfx_sheet == null or not play_sheet(technique.vfx_sheet, TechniqueData.Shape.CIRCLE, at, at, size, technique.type.color):
			_circle(Sheet.HIT, at, size, technique.type.color)
	if technique.effect == TechniqueData.Effect.BONES and technique.vfx_sheet != null:
		# Le prime ossa di Bare Bones vanno al domatore.
		play_sheet(technique.vfx_sheet, TechniqueData.Shape.CIRCLE, _tamer_pos, _tamer_pos, CombatSystem.BONE_SIZE * 0.6, technique.type.color)  # la telecamera è vicina
		return
	on_technique_launched(-1, technique, origin, a, b)


## Da collegare al segnale mirror_changed di DuelStage: i colpi del boss del duello vanno su un
## mostro, e restano della misura chiesta anche sotto quella minima.
func on_exact_changed(exact: bool) -> void:
	_exact = exact


## Toglie subito tutti gli effetti in corso (serve alla galleria di prova).
func clear() -> void:
	_active = 0
	if _ghost_volumes:
		_ghost_running = false
		volumes_cleared.emit()


## Da collegare al segnale finished del sistema di effetti a volume
## dell'anteprima della mira: può ripartire.
func on_volumes_finished() -> void:
	_ghost_running = false


# Il fantasma si ripete: finita l'animazione, una pausa e si ricomincia.
func _update_ghost(delta: float) -> void:
	if _ghost_technique == null:
		return
	if _ghost_wait > 0.0:
		_ghost_wait -= delta
		if _ghost_wait <= 0.0:
			_ghost_wait = 0.0
			_ghost_age = 0.0
			on_technique_launched(-1, _ghost_technique, _ghost_a, _ghost_a, _ghost_b)
		return
	_ghost_age += delta
	if _ghost_age >= config.ghost_max_seconds:
		clear()
	if _active == 0 and not _ghost_running:
		_ghost_wait = maxf(config.ghost_pause_seconds, 0.001)


# Il fantasma di Thunderhead: qualche fulmine (il foglio della tecnica, o uno
# scoppio) sparso nel cerchio attorno al mostro (center), uno dopo l'altro.
# size: quanto è grande ognuno (0 = il raggio del colpo della tecnica).
func _ghost_bolts(technique: TechniqueData, color: Color, center: Vector2, size: float = 0.0) -> void:
	var sheet: int = _index[technique.vfx_sheet] if technique.vfx_sheet != null and _index.has(technique.vfx_sheet) else Sheet.BLAST
	var count: int = clampi(technique.hits, 1, config.ghost_bolts)
	for k: int in count:
		var point: Vector2 = center + Vector2.from_angle(k * 2.39996) * technique.radius * sqrt((k + 0.5) / count)
		_circle(sheet, point, size if size > 0.0 else technique.hit_radius, color, 0.0, false, -config.ghost_bolt_gap * k)


# Il fantasma di un'area che resta senza un disegno suo (rovi, triboli, fuochi):
# la stessa che manda il combattimento, per il tempo dell'anteprima.
func _ghost_area(technique: TechniqueData, a: Vector2, b: Vector2, size: float, color: Color) -> void:
	var shape: TechniqueData.Shape = technique.shape if technique.shape != TechniqueData.Shape.NO_AIM else TechniqueData.Shape.CIRCLE
	var ground: float = size * (technique.ground_share if technique.ground_share > 0.0 else 1.0)
	for spot: Array in CombatSystem.ground_spots(technique, shape, a, b, ground):
		on_ground_area_started(shape, spot[0], spot[1], spot[2], minf(technique.duration, config.ghost_max_seconds), color, technique.vfx)


# Il fantasma di una catena: dal mostro a un punto lì vicino, poi i salti in giro
# attorno a lui (due catene, una per parte, con la Forma che la divide). È un
# esempio: chi colpirà davvero lo sa solo l'orda.
func _ghost_chain(technique: TechniqueData, origin: Vector2, color: Color) -> void:
	var out: Vector2 = origin - _tamer_pos  # dalla parte opposta al domatore: è da lì che arrivano
	out = out.normalized() if out.length_squared() > 0.0001 else Vector2.RIGHT
	var reach: float = minf(technique.chain_range, technique.attack_range) * config.ghost_chain_reach
	var first: Vector2 = origin + out * reach
	_chain_link(origin, first, technique.type, color, config.reaction_min_radius)
	for way: float in ([1.0, -1.0] if technique.chain_split else [1.0]):
		var from: Vector2 = first
		for k: int in mini(technique.chain_jumps, config.ghost_chain_jumps):
			# Un po' più vicino e un po' più lontano, a turno: una saetta, non un cerchio.
			var far: float = reach * (1.0 if k % 2 == 1 else config.ghost_chain_zigzag)
			var to: Vector2 = origin + out.rotated(way * deg_to_rad(config.ghost_chain_turn) * (k + 1)) * far
			_chain_link(from, to, technique.type, color, config.reaction_min_radius)
			from = to


# L'anello di una catena, da a a b: col disegno del suo elemento se ce n'è
# uno (chain_types e chain_sheets), alla misura per cui è disegnato;
# altrimenti il getto.
# Dove arriva: un colpo a segno piccolo se l'anello ha il suo disegno, lo
# scoppio di sempre (grande almeno "burst") col getto.
func _chain_link(a: Vector2, b: Vector2, type: TypeData, color: Color, burst: float) -> void:
	var k: int = config.chain_types.find(type)
	if k >= 0 and k < config.chain_sheets.size() and a.distance_squared_to(b) > 0.0001:
		var sheet: VfxSheet = config.chain_sheets[k]
		if play_sheet(sheet, TechniqueData.Shape.LINE, a, b, sheet.width, color):
			_circle(Sheet.HIT, b, config.hit_radius, color)
			return
	_line(Sheet.BEAM, a, b, config.chain_width, color)
	_circle(Sheet.BLAST, b, burst, color)


# Una tecnica con un effetto tutto suo. Risponde false se va disegnata nel
# modo solito.
func _own_sheet(technique: TechniqueData, a: Vector2, b: Vector2, size: float, color: Color) -> bool:
	var sheet: VfxSheet = technique.vfx_sheet
	match technique.effect:
		TechniqueData.Effect.HEAL_AND_SCALD when technique.duration <= 0.0:
			# Gill Tide: l'onda è larga quanto l'area.
			return play_sheet(sheet, TechniqueData.Shape.CIRCLE, _tamer_pos, _tamer_pos, technique.radius, color, 0.0, true)
		TechniqueData.Effect.WARD when technique.helps_ally() and technique.ally >= 0:
			# Trapianto: il ciuffo è su un compagno, e lo dice la sua barretta.
			return true
		TechniqueData.Effect.SHIELD, TechniqueData.Effect.HEAL_AND_SCALD, TechniqueData.Effect.REWIND:
			# Sul domatore, e lo segue.
			return play_sheet(sheet, TechniqueData.Shape.CIRCLE, _tamer_pos, _tamer_pos, config.tamer_ring_radius, color, technique.duration, true)
		TechniqueData.Effect.WARD:
			return play_sheet(sheet, TechniqueData.Shape.CIRCLE, _tamer_pos, _tamer_pos, technique.radius, color, config.ghost_max_seconds if ghost else technique.duration, true)
		TechniqueData.Effect.DAMAGE_AND_BURN:
			if sheet.loop_frames > 0:
				# Lo fa partire l'area che resta a terra. L'anteprima della mira
				# non ha il combattimento: la mostra lei, per il tempo dell'anteprima.
				if ghost:
					return play_sheet(sheet, technique.shape, a, b, size, color, config.ghost_max_seconds)
				return _index.has(sheet)
		TechniqueData.Effect.LEAP_AND_BURN, TechniqueData.Effect.BURROW, TechniqueData.Effect.CRYSTAL_RAIN, TechniqueData.Effect.TRAP:
			# Il colpo arriva dopo il lancio, dal combattimento: al lancio non
			# si vede niente. L'anteprima della mira lo mostra dove si mira
			# (lo scoppio di una trappola, grande quanto scoppierà).
			if not ghost:
				return _index.has(sheet)
			if technique.effect == TechniqueData.Effect.CRYSTAL_RAIN:
				# Qualche cristallo sparso nel cerchio, uno dopo l'altro, alla
				# misura per cui è disegnato (quella con cui cade in partita).
				_ghost_bolts(technique, color, a, sheet.radius)
				return true
			if technique.shape == TechniqueData.Shape.LINE:
				# Un filo: le lame lungo tutta la linea.
				return play_sheet(sheet, TechniqueData.Shape.LINE, a, b, size, color, config.ghost_max_seconds)
			return play_sheet(sheet, TechniqueData.Shape.CIRCLE, a, a, maxf(size, technique.burst_radius), color)
		TechniqueData.Effect.RAIN:
			# La pioggia che segue il domatore o che cade lungo una striscia (le
			# Forme di Downpour) non sta nel suo disegno: vale il modo solito.
			if technique.follows_tamer or technique.shape == TechniqueData.Shape.LINE:
				return false
			# La nuvola sopra un nemico la fa rivedere il combattimento, dov'è.
			if technique.follows_enemy and not ghost:
				return _index.has(sheet)
	# Una Forma può aver cambiato la mira della mossa: un disegno fatto per un
	# cono o una linea non sa stare attorno al mostro. Vale il modo solito.
	if sheet.flat and (sheet.angle_degrees > 0.0 or sheet.width > 0.0) and a.distance_squared_to(b) < 0.0001:
		return false
	# Attorno al mostro (senza mira) un disegno in piedi prende la misura della
	# mossa, come su un cerchio mirato, non quella per cui è disegnato.
	var shape: TechniqueData.Shape = technique.shape
	if shape == TechniqueData.Shape.NO_AIM and not sheet.flat:
		shape = TechniqueData.Shape.CIRCLE
	# Uno stordimento col suo disegno non aggiunge la nebbia in tutto il cono:
	# una zona grande non va riempita (Davide, 2026-12-05).
	return play_sheet(sheet, shape, a, b, size, color, technique.duration)


# Un effetto in piedi su un cerchio di raggio "radius". seconds = 0: dura
# quanto è disegnato. delay: parte dopo tanti secondi.
func _circle(sheet: int, center: Vector2, radius: float, color: Color, seconds: float = 0.0, follow: bool = false, delay: float = 0.0, instead: VfxVolume = null) -> void:
	# Gli effetti rifatti a volume vero li disegna il sistema VolumeEffects
	# ("instead" = un effetto a volume diverso da quello solito del foglio).
	# L'anteprima della mira li chiede al suo sistema a volume, se ne ha uno
	# collegato; altrimenti resta coi fogli piatti.
	var volume: VfxVolume = instead
	if volume == null and sheet < _volumes.size():
		volume = _volumes[sheet]
	if volume != null and (not ghost or _ghost_volumes):
		_ghost_running = ghost
		# Qui "delay" è negativo (l'effetto parte più tardi): al sistema a volume va in positivo.
		volume_requested.emit(volume, center, radius if _exact else maxf(radius, volume.radius * config.min_scale), color, seconds, follow, -delay, Vector2.RIGHT, 0.0)
		return
	_flat_circle(sheet, center, radius, color, seconds, follow, delay)


# Un effetto in piedi disegnato col suo foglio piatto, anche se ne esiste la
# versione a volume (la tagliola: va potuta togliere prima del tempo).
func _flat_circle(sheet: int, center: Vector2, radius: float, color: Color, seconds: float = 0.0, follow: bool = false, delay: float = 0.0) -> void:
	var scale: float = maxf(radius / _sheets[sheet].radius, config.min_scale)
	_spawn(sheet, center, Vector2.RIGHT, Vector2(scale, scale), color, seconds, follow, delay)


# Un effetto steso a terra dentro un cono: a = punta, b = centro del bordo lontano. seconds:
# per quanto resta (0 = una volta sola).
func _cone(sheet: int, a: Vector2, b: Vector2, angle_degrees: float, color: Color, delay: float = 0.0, seconds: float = 0.0) -> void:
	var reach: Vector2 = b - a
	var data: VfxSheet = _sheets[sheet]
	var long: float = reach.length() / data.radius
	# Più largo o più stretto a seconda dell'apertura chiesta.
	var wide: float = long * _spread(angle_degrees) / _spread(data.angle_degrees)
	var volume: VfxVolume = _volumes[sheet] if sheet < _volumes.size() else null
	if volume != null and (not ghost or _ghost_volumes) and reach.length_squared() > 0.0001:
		_ghost_running = ghost
		# Rifatto a volume vero: il sistema VolumeEffects lo gira e lo allarga.
		volume_requested.emit(volume, a, reach.length(), color, seconds, false, delay, reach.normalized(), wide)
		return
	_spawn(sheet, a, reach.normalized(), Vector2(long, wide), color, seconds, false, -delay)


# Quanto è largo un ventaglio lungo 1: fino a un angolo retto la sua corda, oltre cresce piano (la
# tangente andrebbe all'infinito, e una pinnata larga diventava un muro d'acqua).
static func _spread(angle_degrees: float) -> float:
	return tan(deg_to_rad(angle_degrees) * 0.5) if angle_degrees <= 90.0 else 1.0 + WIDEST_SPREAD * (minf(angle_degrees, 180.0) - 90.0) / 90.0


# Un effetto steso a terra lungo una linea larga "width".
func _line(sheet: int, a: Vector2, b: Vector2, width: float, color: Color, seconds: float = 0.0) -> void:
	var span: Vector2 = b - a
	if span.length_squared() < 0.0001:
		return
	var data: VfxSheet = _sheets[sheet]
	var volume: VfxVolume = _volumes[sheet] if sheet < _volumes.size() else null
	if volume != null and (not ghost or _ghost_volumes):
		_ghost_running = ghost
		volume_requested.emit(volume, a, span.length(), color, seconds, false, 0.0, span.normalized(), width / data.width)
		return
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
		if flat_rise > 0.0:
			var axes: Array[Vector3] = GroundShapes.raised([x_axis, y_axis, z_axis], Basis(_right, _up, _right.cross(_up)), flat_rise, Vector3.ZERO if sheet.is_centered() else x_axis, (maxf(wide, tall) if sheet.is_centered() else tall) * 0.5)
			x_axis = axes[0]
			y_axis = axes[1]
			z_axis = axes[2]
	else:
		x_axis = _right
		y_axis = _up
		z_axis = x_axis.cross(y_axis)
		# Quanto scende sotto il punto d'appoggio: fin lì arriva verso la camera.
		nearer = maxf(sheet.frame_size.y - sheet.origin.y, 0.0) * unit * _scale[k].y * _nearer_per_unit
		if terrain != null:
			nearer = TerrainData.nearer(terrain, _pos[k], (sheet.frame_size.y - sheet.origin.y) * unit * _scale[k].y, Basis(_right, _up, z_axis))
	var center: Vector3 = Vector3(_pos[k].x, GroundShapes.HEIGHT, _pos[k].y) + x_axis * right + y_axis * above
	if sheet.flat:
		center.y += GroundShapes.raised_center([x_axis, y_axis, z_axis], Vector2(wide, tall))
	if terrain != null:
		# I fogli stesi li alza lo shader, punto per punto.
		center.y += GroundShapes.HILL_LIFT if sheet.flat else terrain.height_at(_pos[k])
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
	_view_tilt = tilt_degrees
	_set_view()
	_nearer_per_unit = 1.0 / tan(deg_to_rad(tilt_degrees))


## Da collegare al segnale turn_changed della camera: nel Focus e nella raffica
## la camera gira a destra o sinistra, e gli effetti in piedi con lei.
func on_camera_turn_changed(turn_degrees: float) -> void:
	_view_turn = turn_degrees
	_set_view()


func _set_view() -> void:
	var view: Basis = CameraConfig.sprite_basis(_view_tilt, _view_turn)
	_right = view.x
	_up = view.y

## Da collegare al segnale windup_changed del sistema Tempo: durante la carica
## di un colpo della raffica gli effetti vicini a chi sta per lanciare si
## nascondono (sono congelati a metà e lo coprirebbero).
func on_windup_changed(active: bool) -> void:
	_windup = active


## Da collegare al segnale shot_framed della camera: durante la carica dice
## dov'è il mostro che sta per lanciare (un punto solo).
func on_shot_framed(points: PackedVector2Array, _pad: float) -> void:
	if points.size() == 1:
		_windup_subject = points[0]


# Se un effetto in quel punto va nascosto adesso (carica della raffica).
func _hidden_at(at: Vector2) -> bool:
	return _windup and config.windup_clear_radius > 0.0 and at.distance_squared_to(_windup_subject) < config.windup_clear_radius * config.windup_clear_radius


# --- Passo M25: le evocazioni ----------------------------------------------------------

## Da collegare al segnale summon_born del sistema Evocazioni: una creatura
## spunta in at da una nuvoletta di polvere.
func on_summon_born(at: Vector2, radius: float, color: Color) -> void:
	_circle(Sheet.POOF, at, radius, color)


# --- Passo M34: le reazioni della Corruzione ------------------------------------

## Da collegare al segnale reaction_shown dell'orda: gli scoppi di chi muore
## mutato (Mutazione), la scia di chi è scagliato (Proiettile vivo), da dove e
## dove torna chi va indietro nel tempo (Ritorno). Con gli effetti che ci sono.
func on_reaction_shown(kind: int, a: PackedVector2Array, b: PackedVector2Array, size: float, color: Color) -> void:
	match kind:
		Horde.SHOW_BURSTS:
			for k: int in mini(a.size(), config.reaction_bursts_max):
				_circle(Sheet.BLAST, a[k], maxf(size, config.reaction_min_radius), color)
		Horde.SHOW_FLINGS:
			for k: int in mini(mini(a.size(), b.size()), config.reaction_bursts_max):
				_line(Sheet.BEAM, a[k], b[k], maxf(size, config.chain_width), color)
		Horde.SHOW_REWINDS:
			for k: int in mini(mini(a.size(), b.size()), config.reaction_bursts_max):
				_circle(Sheet.MIST, a[k], maxf(size, config.reaction_min_radius), color)
				_circle(Sheet.MIST, b[k], maxf(size, config.reaction_min_radius), color)


## Da collegare al segnale staged_changed di ZonesEntrance: nelle scene del boss il gioco è fermo e quello che
## era in aria resterebbe appeso davanti alla telecamera.
func on_staged_changed(active: bool) -> void:
	visible = not active
