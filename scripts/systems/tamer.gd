class_name Tamer
extends Node3D
## Sistema Domatore: movimento, HP, input. Non attacca.

signal position_changed(new_position: Vector3)
signal hp_changed(hp: int, max_hp: int)
## A ogni fotogramma di gioco: a che velocità va da sé (zero = fermo, o spinto).
signal walked(velocity: Vector2)
## Dov'è il palmo della sua destra, da che parte guarda e quanti secondi suoi sono passati: la lanterna.
signal hand_moved(hand: Vector3, body: Vector3, facing: float, step: float)
signal died
## Il domatore ha perso HP (non scatta se lo scudo ha fermato il colpo).
signal damaged(amount: int)
## Lascia correre: il colpo che lo avrebbe ferito gli è passato attraverso.
signal hit_passed
## Un osso di Bare Bones ha fermato il colpo.
signal bone_broken
## Un colpo l'avrebbe ucciso, ma il mostro rescuer della squadra l'ha salvato
## (la medusa immortale, passo M18): è ancora vivo. La Squadra fa tornare
## polipo quel mostro.
signal rescued(rescuer: int)
## Lo scudo che para pochi colpi (Scambio di Bubble Guard, passo M21) ha parato
## l'ultimo ed è scoppiato: il combattimento lo spegne.
signal shield_broken
## Uno scudo ha fermato un colpo: share = quanta parte della vita massima ha salvato.
signal shield_absorbed(share: float)
## Ebb Tide (passo M21): sono tornati amount HP persi negli ultimi secondi.
signal rewound(amount: int)
## Passo M25: ha pagato amount HP come prezzo di una mossa (Shadow Brood).
signal life_paid(amount: int)

## Per quanti secondi di gioco ricorda la vita persa (Ebb Tide chiede gli
## ultimi secondi: qualunque richiesta più corta di così). Solo memoria.
const LOSS_MEMORY_SECONDS: float = 60.0
## Quanto corre una spinta (unità al secondo).
const SHOVE_SPEED: float = 16.0

@export var data: TamerData
@export var arena: ArenaConfig
## Le colline (vuoto = tutto piatto).
@export var terrain: TerrainData
## La forma della mappa: dice da dove si parte e dove ci si ferma (vuoto = si parte da dove
## sta il nodo e ci si ferma al quadrato dell'arena; senza linea valgono il quadrato e gli
## ostacoli).
@export var map_shape: MapShape
## L'aspetto della mappa: come si vede la sagoma del domatore coperto da terreno e rocce
## (vuoto = nessuna sagoma).
@export var map_look: MapLook
## Come lampeggia quando viene colpito. Senza, non lampeggia.
@export var anim_config: SpriteAnimConfig
## Ombra a terra. Senza, niente ombra.
@export var shade_config: SpriteShadeConfig

## Il domatore in 3D (scenes/tamer_model.tscn). Vuoto = la capsula bianca.
@export var model_scene: PackedScene

@onready var _body: MeshInstance3D = $Body

var _model: TamerModel
var _look: TamerLook

var hp: int = 0
var _sim_speed: float = 1.0
var _focus_active: bool = false
var _shielded: bool = false
# Il danno può arrivare a frazioni: si toglie un HP ogni volta che le
# frazioni accumulate fanno un punto intero.
var _pending_damage: float = 0.0
var _body_material: StandardMaterial3D
var _body_color: Color = Color.WHITE
var _flash_left: float = 0.0  # secondi di gioco di lampo che restano
# Chi lo salva se sta per morire (la medusa immortale), come lo dice la
# Squadra (on_rescue_changed): -1 = nessuno.
var _rescuer: int = -1
var _rescue_hp_fraction: float = 0.0
var _tinted: bool = false  # il colore del corpo è cambiato (lampo)
# Passo M21. Lo scudo acceso: quanto para (1 = tutto) e quanti colpi ancora
# (0 = quanti ne arrivano finché dura), come lo dice il combattimento.
var _shield_share: float = 1.0
var _shield_hits_left: int = 0
# Quanto danno assorbe ancora lo scudo (Riparo; 0 = nessun limite).
var _shield_amount: float = 0.0
var _shield_limited: bool = false
# Slipstream lo porta via: fra quanto lo prende, quanto dura, da dove a dove.
var _carry_delay: float = 0.0
var _carry_seconds: float = 0.0
var _carry_left: float = 0.0
var _carry_from: Vector2 = Vector2.ZERO
var _carry_to: Vector2 = Vector2.ZERO
# Lecca ferite: quanto va più in fretta, e per quanti secondi di gioco ancora.
var _haste: float = 0.0
var _haste_left: float = 0.0
# Il tempo di gioco passato e la vita persa: per ogni perdita quando
# (_clock) e quanta (Ebb Tide).
var _clock: float = 0.0
var _shadow_look: ShaderMaterial
var _loss_times: PackedFloat32Array = PackedFloat32Array()
var _loss_amounts: PackedInt32Array = PackedInt32Array()
var _silhouetted: bool = true
var _view_turn: float = 0.0  # quanto è girata la camera (gradi)
# In sella (prova della brughiera): quante volte più veloce, e quanto è alzato da terra.
var _pace: float = 1.0
# Quanto manca della spinta che ha preso.
var _shove: Vector2 = Vector2.ZERO
var _seat: float = 0.0
var _body_rest: Vector3 = Vector3.ZERO
# Il cerchio da cui non può uscire (la tana del gigante, prova della brughiera).
var _fence: Vector2 = Vector2.ZERO
var _fence_radius: float = INF
# Lo porta una scena: non cammina da sé e niente lo ferisce.
var _staged: bool = false
# Il colore della luce ai piedi, e quanto, fuori dalle scene.
var _flame: Color = Color.WHITE
var _flame_share: float = 0.0
var _stage_pace: float = 1.0
# La capsula in sella è più piccola, così non copre chi la porta.
const SEATED_SIZE: float = 0.62


func _ready() -> void:
	# Una copia per questa run: le carte di level-up la cambiano senza toccare il file.
	data = data.duplicate() as TamerData
	hp = data.max_hp
	_body_rest = _body.position
	if model_scene != null:
		_body.queue_free()
		_model = model_scene.instantiate() as TamerModel
		add_child(_model)
		_model.set_terrain(terrain)
		_model.hand_moved.connect(func(hand: Vector3, step: float) -> void: hand_moved.emit(hand, _model.global_position, _model.rotation.y, step))
		_body = _model.body()
	else:
		# Un materiale tutto suo, per farlo lampeggiare quando viene colpito.
		_body_material = (_body.mesh.surface_get_material(0) as StandardMaterial3D).duplicate() as StandardMaterial3D
		_body_color = _body_material.albedo_color
		_body.material_override = _body_material
	# Coperto da terreno o rocce si vede come sagoma chiara.
	on_silhouettes_toggled(true)
	if shade_config != null and _model == null:
		_build_shadow()
	if map_shape != null:
		global_position = Vector3(map_shape.start.x, global_position.y, map_shape.start.y)
	_stand_on_ground()
	hp_changed.emit(hp, data.max_hp)
	position_changed.emit(global_position)


## Da collegare al segnale silhouettes_toggled di SilhouetteKey (partita nel canyon): toglie o
## rimette la sagoma.
func on_silhouettes_toggled(shown: bool) -> void:
	_silhouetted = shown
	FigureSilhouette.dress(_body, FigureSilhouette.make(map_shape, map_look) if shown else null, null)


## Da collegare al segnale look_chosen della schermata di scelta, che arriva prima della classe: cosa indossa.
func on_look_chosen(look: TamerLook) -> void:
	_look = look


## Da collegare al segnale class_chosen della schermata di scelta: ogni classe ha la sua testa.
func on_class_chosen(tamer_class: ClassData) -> void:
	if _model == null or tamer_class == null:
		return
	_model.wear_look(_look, tamer_class)
	_body = _model.body()
	on_silhouettes_toggled(_silhouetted)


## Da collegare al segnale technique_launched della Squadra: indica dove va il colpo.
func on_technique_launched(_slot: int, _technique: TechniqueData, _origin: Vector2, _a: Vector2, b: Vector2) -> void:
	if _model == null or hp <= 0:
		return
	var way: Vector2 = b - Vector2(global_position.x, global_position.z)
	_model.give_order(way if way.length() > 0.5 else Vector2.ZERO)


## Da collegare al segnale gather_requested dell'All-Out.
func on_all_out_gather_requested(_seconds: float) -> void:
	if _model != null and hp > 0:
		_model.give_order()


## Da collegare a chi decide da dove si comincia (il sorteggio della mappa delle zone).
func on_start_drawn(at: Vector2) -> void:
	if map_shape != null:
		at = map_shape.nearest_free(at, false)
	global_position = Vector3(at.x, global_position.y, at.y)
	_stand_on_ground()
	position_changed.emit(global_position)


# I piedi sul terreno: la quota è solo da vedere, la velocità non cambia.
func _stand_on_ground() -> void:
	if terrain == null:
		return
	global_position.y = terrain.height_at(Vector2(global_position.x, global_position.z))
	if _shadow_look != null:
		_shadow_look.set_shader_parameter(&"feet_height", global_position.y)


# L'ombra del domatore: un riquadro alto e largo come lui, dritto in piedi,
# che lo shader stende a terra come un ovale allungato.
func _build_shadow() -> void:
	var body: CapsuleMesh = _body.mesh as CapsuleMesh
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(body.radius * 2.0, body.height)
	quad.center_offset = Vector3(0.0, body.height * 0.5, 0.0)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = load("res://shaders/sprite_shadow.gdshader") as Shader
	material.render_priority = -1
	shade_config.apply_shadow(material, 0.0)
	TerrainData.teach(terrain, material)
	shade_config.bend_shadow(quad, material, terrain)
	_shadow_look = material
	var shadow: MeshInstance3D = MeshInstance3D.new()
	shadow.name = "Shadow"
	shadow.mesh = quad
	shadow.material_override = material
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.extra_cull_margin = body.height * 2.0
	add_child(shadow)


func _process(delta: float) -> void:
	# Il lampo del colpo sfuma, in secondi di gioco.
	_flash_left = maxf(_flash_left - delta * _sim_speed, 0.0)
	_haste_left = maxf(_haste_left - delta * _sim_speed, 0.0)
	_clock += delta * _sim_speed
	_wear_bones(delta * _sim_speed)
	if _flash_left > 0.0 or _tinted:
		_update_tint()
	var before: Vector3 = global_position
	var walks: bool = _move(delta) if not _ride_along(delta * _sim_speed) else false
	if _model != null and not _staged and delta * _sim_speed > 0.0:
		var moved: Vector3 = (global_position - before) / (delta * _sim_speed)
		# Spinto, non cammina: resta girato com'era.
		_model.on_moved(Vector2(moved.x, moved.z) if walks else Vector2.ZERO)
		walked.emit(Vector2(moved.x, moved.z) if walks else Vector2.ZERO)


## Da collegare al segnale tamer_carried del combattimento (Slipstream): fra delay
## secondi di gioco il mostro lo prende al volo e in seconds lo lascia in to.
## Intanto nessuno lo colpisce.
func on_carried(to: Vector2, delay: float, seconds: float) -> void:
	if hp <= 0:
		return
	var limit: float = arena.size * 0.5 - arena.edge_margin
	_carry_to = to if map_shape != null and not map_shape.stop_line().is_empty() else to.clampf(-limit, limit)
	if map_shape != null and not map_shape.obstacles.is_empty():
		_carry_to = map_shape.nearest_free(_carry_to, false)
	if _fence_radius < INF:
		_carry_to = _fence + (_carry_to - _fence).limit_length(_fence_radius)
	_carry_delay = delay
	_carry_seconds = maxf(seconds, 0.01)
	_carry_left = _carry_seconds


# In volo con Slipstream. Vero se è portato lui, falso se si muove da sé.
func _ride_along(sim_delta: float) -> bool:
	if _carry_left <= 0.0 or hp <= 0:
		return false
	if _carry_delay > 0.0:
		_carry_delay -= sim_delta
		if _carry_delay > 0.0:
			return false
		_carry_from = Vector2(global_position.x, global_position.z)
	_carry_left = maxf(_carry_left - sim_delta, 0.0)
	var at: Vector2 = _carry_from.lerp(_carry_to, 1.0 - _carry_left / _carry_seconds)
	global_position = Vector3(at.x, global_position.y, at.y)
	_stand_on_ground()
	position_changed.emit(global_position)
	return true


# Un passo. Vero se cammina da sé.
func _move(delta: float) -> bool:
	if hp <= 0:
		return false  # KO: non si muove più
	if _staged:
		return false
	if _focus_active:
		return false  # in Focus il domatore sta fermo: il rallentamento non è una schivata gratis
	var input: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	if input == Vector2.ZERO and _shove == Vector2.ZERO:
		return false
	# Sullo schermo "su" è lontano dalla camera: -Z, girato come guarda lei.
	var way: Vector2 = CameraConfig.turn_ground(input, _view_turn)
	# Passo M27: la corazza di Ironclad col suo Scambio lo fa camminare più piano.
	var next: Vector3 = global_position + Vector3(way.x, 0.0, way.y) * data.move_speed * _pace * (1.0 - _guard_slow) * (1.0 + (_haste if _haste_left > 0.0 else 0.0)) * delta * _sim_speed
	var pushed: Vector2 = _shove.limit_length(SHOVE_SPEED * delta * _sim_speed)
	_shove -= pushed
	next += Vector3(pushed.x, 0.0, pushed.y)
	var from := Vector2(global_position.x, global_position.z)
	var at: Vector2 = _walked(from, Vector2(next.x, next.z))
	if _fence_radius < INF:
		at = _fence + (at - _fence).limit_length(_fence_radius)
		if map_shape != null:
			# Il cerchio lo riporta indietro, mai dentro un ostacolo.
			at = _walked(from, at)
	global_position = Vector3(at.x, next.y, at.y)
	_stand_on_ground()
	position_changed.emit(global_position)
	return input != Vector2.ZERO and _shove == Vector2.ZERO


# Dove arriva un passo: si ferma contro bordo e ostacoli della mappa e ci scivola lungo. Senza
# la linea del bordo ci si ferma al quadrato dell'arena.
func _walked(from: Vector2, to: Vector2) -> Vector2:
	# Una mappa senza niente che fermi vale come nessuna mappa.
	var has_obstacles: bool = map_shape != null and not map_shape.obstacles.is_empty()
	if has_obstacles and not map_shape.stop_line().is_empty():
		return map_shape.stepped(from, to, false)
	var limit: float = arena.size * 0.5 - arena.edge_margin
	var inside: Vector2 = to.clampf(-limit, limit)
	if not has_obstacles:
		return inside
	# Una roccia a cavallo del quadrato può far scivolare oltre: lì si resta dove si è.
	var at: Vector2 = map_shape.stepped(from, inside, false).clampf(-limit, limit)
	return at if map_shape.is_free(at, false) else from


## Da collegare al segnale turn_changed della camera: si cammina come si guarda.
func on_camera_turn_changed(turn_degrees: float) -> void:
	_view_turn = turn_degrees


## Da collegare al segnale pace_changed della sella (prova della brughiera): quante
## volte la sua velocità va adesso (1 = a piedi).
func on_pace_changed(multiplier: float) -> void:
	_pace = multiplier


## Da collegare al segnale tamer_shoved dei luoghi (prova della brughiera): spinto di
## tanto, in un attimo.
func on_shoved(way: Vector2) -> void:
	_shove = way


## Da collegare al segnale tamer_struck della stella che cade (brughiera): perde questa parte della vita
## intera, scudi o no, ma non ne muore.
func on_life_taken(share: float) -> void:
	var whole: int = mini(roundi(data.max_hp * share), hp - 1)
	if whole <= 0 or _staged:
		return
	_remember_loss(whole)
	hp -= whole
	hp_changed.emit(hp, data.max_hp)
	damaged.emit(whole)
	_flinch()


## Da collegare al segnale fence_changed del gigante (prova della brughiera): non esce
## da questo cerchio (INF = libero).
func on_fence_changed(center: Vector2, radius: float) -> void:
	_fence = center
	_fence_radius = radius


## Da collegare al segnale staged_changed dell'ingresso nella tana.
func on_staged_changed(active: bool) -> void:
	_staged = active
	_shove = Vector2.ZERO
	if _model != null and not active:
		_model.act(&"", 0.0)
		_model.on_sim_speed_changed(_sim_speed)


# Guardato da una scena a gioco fermo: oltre questa distanza cambia posto disfacendosi, invece di scivolare.
const SLIP_FROM: float = 0.6
const SLIP_FADE: float = 14.0
const SLIP_SECONDS: float = 0.16
## Tende la mano: fin dove arriva nel movimento in cui si china, e in quanto.
const OFFERED: Vector2 = Vector2(0.4, 1.1)
var _slip: Tween
var _watching: bool = false


## Da collegare al segnale watch_wanted della scena dell'evoluzione, a gioco fermo: sta in guardia e guarda
## quel punto (Vector3.INF = la scena è finita). aside = di quanto si vede farsi da parte: è solo da vedere,
## la sua posizione resta quella.
func on_watching(look: Vector3, aside: Vector2) -> void:
	if _model == null or hp <= 0:
		return
	var watching: bool = look.is_finite()
	if _slip != null:
		_slip.kill()
		_slip = null
	var place: Vector3 = _step_aside(aside) if watching else Vector3.ZERO
	# Già di lato, e adesso serve altrove: si disfa, e ricompare là. Da fermo non può scivolare.
	if watching and _watching and _model.position.distance_to(place) > SLIP_FROM and not _model.is_seated():
		_slip = create_tween()
		_slip.tween_method(_model.fade_near, 0.0, SLIP_FADE, SLIP_SECONDS)
		_slip.tween_callback(_stand_aside.bind(place, look, aside))
		_slip.tween_method(_model.fade_near, SLIP_FADE, 0.0, SLIP_SECONDS)
		return
	_watching = watching
	_model.fade_near(0.0)
	_model.look_to(look, false)
	_model.on_sim_speed_changed(1.0 if watching else _sim_speed)
	if _model.is_seated():
		_model.position = place
		return
	_model.act(TamerModel.GUARD if watching else &"", 0.0)
	if watching:
		_stand_aside(place, look, aside)
	else:
		_model.position = place


func _stand_aside(place: Vector3, look: Vector3, aside: Vector2) -> void:
	_model.position = place
	_model.look_to(look, false)
	_model.face(Vector2(look.x, look.z) - Vector2(global_position.x, global_position.z) - aside)


## Da collegare al segnale tamer_cheered delle carte: quella presa è sua.
func on_card_taken() -> void:
	if _model != null and hp > 0 and not _model.is_seated():
		_model.act(TamerModel.ORDER, 1.0)


## Dal regista della scena: il punto che guarda (Vector3.INF = dove lo porta il movimento).
func on_looked(at: Vector3, at_once: bool) -> void:
	if _model != null:
		_model.look_to(at, at_once)


## Quanto va svelto il tempo della scena (il rallentatore).
func on_stage_pace(pace: float) -> void:
	_stage_pace = pace


## Dal regista della scena: sta lì, girato verso way, e fa quel movimento (speed = quanto va svelto, se
## cammina). at_once = è uno stacco: ci si trova già.
func on_led(at: Vector2, way: Vector2, movement: StringName, speed: float, at_once: bool) -> void:
	global_position = Vector3(at.x, global_position.y, at.y)
	_stand_on_ground()
	position_changed.emit(global_position)
	if _model == null:
		return
	_model.on_sim_speed_changed(_stage_pace)
	_model.act(movement, speed)
	if at_once:
		_model.face_now(way)
	else:
		_model.face(way)


## Da collegare al segnale seat_changed della sella: il corpo sta sul dorso del mostro (seat, contato
## da terra), girato dalla parte in cui guarda lui (side, sullo schermo; 0 = a piedi). È solo da
## vedere: la sua posizione resta quella a terra.
func on_seat_changed(seat: Transform3D, side: float) -> void:
	_seat = seat.origin.y if side != 0.0 else 0.0
	if _model != null:
		_model.on_seat_changed(seat, side)
		return
	_body.position = _body_rest + (seat.origin if side != 0.0 else Vector3.ZERO)
	_body.scale = Vector3.ONE * (SEATED_SIZE if side != 0.0 else 1.0)
	var shadow: Node3D = get_node_or_null(^"Shadow")
	if shadow != null:
		shadow.visible = side == 0.0


## Da collegare al segnale ridden della Bardatura (ZonesBard): in sella a lei. size = quanto è grande lui,
## beat = a che punto è il suo galoppo (-1 = da fermo).
func on_ridden(seat: Transform3D, beat: float, size: float) -> void:
	if _model != null:
		_model.ride_as(size)
		_model.ride_along(beat)
	on_seat_changed(seat, 1.0)


## Da collegare al segnale light_tinted della Bardatura: la luce ai piedi prende il colore della fiamma.
func on_light_tinted(color: Color, share: float) -> void:
	_flame = color
	_flame_share = share
	if _model != null:
		_model.tint_light(color, share)


## Da collegare al segnale tamer_lit di CardScene (il patto): finché share non è zero la luce è di questo colore, poi
## torna com'era.
func on_scene_lit(color: Color, share: float) -> void:
	if _model != null:
		_model.tint_light(color if share > 0.0 else _flame, share if share > 0.0 else _flame_share)


## Da collegare al segnale hand_offered di CardScene (il patto): si china e tende la mano, e resta lì.
func on_hand_offered(active: bool) -> void:
	if _model == null or hp <= 0 or _model.is_seated() or not _watching:
		return
	if active:
		_model.act_until(TamerModel.STOOP, OFFERED.x, OFFERED.y)
	else:
		_model.act(TamerModel.GUARD, 0.0)


## Da collegare al segnale alighted della Bardatura: non è più lei a portarlo.
func on_alighted() -> void:
	if _model != null:
		if _model.is_seated():
			_model.land_from(maxf(_model.position.y, 0.0))
		_model.ride_as(0.0)
		_model.ride_along(-1.0)
		if not _model.is_seated():
			_model.position = Vector3.ZERO


## Da collegare al segnale stood_aside della Bardatura: si vede in piedi accanto al mostro, di tanto più in là. La sua
## posizione resta quella; torna al suo posto quando risale (on_ridden) o scende (on_alighted).
func on_stood_aside(aside: Vector2) -> void:
	on_seat_changed(Transform3D.IDENTITY, 0.0)
	if _model != null:
		_model.position = _step_aside(aside)


# Di quanto si vede spostato, col terreno di là.
func _step_aside(aside: Vector2) -> Vector3:
	var step: Vector3 = Vector3(aside.x, 0.0, aside.y)
	if terrain != null and aside != Vector2.ZERO:
		step.y = terrain.height_at(Vector2(global_position.x, global_position.z) + aside) - global_position.y
	return step


## Quanto è alto da terra il dorso su cui sta (0 = a piedi; per le prove).
func seat_height() -> float:
	return _seat


## Da collegare al segnale sim_speed_changed del sistema Tempo.
func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed
	if _model != null and hp > 0:
		_model.on_sim_speed_changed(sim_speed)


# Il lampo del colpo sul corpo; tornato bianco, smette di cambiarlo.
func _update_tint() -> void:
	_tinted = _flash_left > 0.0
	if _model != null:
		return
	var color: Color = _body_color
	if _flash_left > 0.0 and anim_config != null and anim_config.hit_flash_seconds > 0.0:
		color = color.lerp(anim_config.tamer_hit_color, _flash_left / anim_config.hit_flash_seconds)
	_body_material.albedo_color = color


## Da collegare al segnale tamer_hit dell'orda (e a quello degli attacchi
## degli élite). Il colpo che lo ucciderebbe, se c'è chi lo salva, lo lascia
## invece con una parte degli HP (vedi on_rescue_changed).
func take_damage(amount: float) -> void:
	if hp <= 0 or _staged or (_carry_left > 0.0 and _carry_delay <= 0.0):
		return
	# Passo M28: con Bloodlust prende più danno (prima dello scudo).
	amount *= _vulnerability
	amount *= 1.0 - _shelter
	if _shielded:
		# Lo scudo para tutto o una parte (Scambio delle protezioni); quello
		# che para pochi colpi scoppia all'ultimo (passo M21).
		var kept: float = amount * _shield_share
		if _shield_amount > 0.0:
			kept = minf(kept, _shield_amount)
			_shield_amount -= kept
		amount -= kept
		if kept > 0.0:
			shield_absorbed.emit(kept / maxf(data.max_hp, 1.0))
		if _shield_amount <= 0.0 and _shield_limited:
			_shield_limited = false
			_shielded = false
			shield_broken.emit()
		if _shield_hits_left > 0:
			_shield_hits_left -= 1
			if _shield_hits_left == 0:
				_shielded = false
				shield_broken.emit()
		if amount <= 0.0:
			return
	if _bones > 0 and amount > 0.0:
		_bones -= 1
		bone_broken.emit()
		return
	if _lets_pass and amount > 0.0:
		_lets_pass = false
		hit_passed.emit()
		return
	_pending_damage += amount
	var whole: int = int(_pending_damage)
	if whole <= 0:
		return
	_pending_damage -= whole
	if hp - whole <= 0 and _rescuer >= 0:
		_rescue(whole)
		return
	_remember_loss(mini(whole, hp))
	hp = maxi(hp - whole, 0)
	hp_changed.emit(hp, data.max_hp)
	damaged.emit(whole)
	_flinch()
	if hp == 0:
		if _model != null:
			_model.fall()
			# La partita finisce e il tempo del gioco si ferma: la caduta va col tempo vero, se no non si vede.
			_model.on_sim_speed_changed(1.0)
		died.emit()


## Il suo posto: nella conca del chitone arriva solo una parte del danno.
var _shelter: float = 0.0


## Da collegare al segnale shelter_changed della squadra.
func on_shelter_changed(tamer: bool, _monsters: PackedInt32Array, share: float) -> void:
	_shelter = share if tamer else 0.0


## Le ossa di Bare Bones: ognuna ferma un colpo intero, finché dura.
var _bones: int = 0
var _bones_left: float = 0.0


## Da collegare al segnale bones_given della squadra.
func on_bones_given(count: int, seconds: float) -> void:
	_bones = count
	_bones_left = seconds


func _wear_bones(sim_delta: float) -> void:
	if _bones > 0:
		_bones_left -= sim_delta
		if _bones_left <= 0.0:
			_bones = 0


## Il prossimo colpo non gli farà niente (la passiva Lascia correre della rana).
var _lets_pass: bool = false


## Da collegare al segnale lets_pass_changed della squadra.
func on_lets_pass_changed(on: bool) -> void:
	_lets_pass = on


# Si vede che ha preso un colpo: il lampo, e il modello in 3D si piega.
func _flinch() -> void:
	if anim_config != null and anim_config.hit_flash_seconds > 0.0:
		_flash_left = anim_config.hit_flash_seconds
	if _model != null:
		_model.on_hit()


# Salvato dalla medusa: invece di morire resta con la quota di HP che lei
# dice. Il colpo lo
# sente lo stesso (damaged, il lampo). Chi l'ha salvato non può rifarlo
# finché la Squadra non lo dice di nuovo.
func _rescue(whole: int) -> void:
	var rescuer: int = _rescuer
	_rescuer = -1
	_pending_damage = 0.0
	hp = clampi(ceili(data.max_hp * _rescue_hp_fraction), 1, data.max_hp)
	hp_changed.emit(hp, data.max_hp)
	damaged.emit(whole)
	_flinch()
	_update_tint()
	rescued.emit(rescuer)


## Da collegare al segnale tamer_rescue_changed della Squadra: chi lo salva
## se sta per morire (rescuer, uno slot della squadra; -1 = nessuno), con
## quale quota degli HP massimi resta (hp_fraction).
func on_rescue_changed(rescuer: int, hp_fraction: float) -> void:
	_rescuer = rescuer
	_rescue_hp_fraction = hp_fraction


## Da collegare al segnale focus_changed del sistema Tempo.
func on_focus_changed(active: bool) -> void:
	_focus_active = active


## Da collegare al segnale shield_changed del combattimento: con lo scudo
## acceso il domatore non prende danno (o ne prende meno: on_shield_rules_changed).
func on_shield_changed(active: bool) -> void:
	_shielded = active
	if not active:
		_shield_share = 1.0
		_shield_hits_left = 0
		_shield_amount = 0.0
		_shield_limited = false


## Da collegare al segnale tamer_heal_requested del combattimento: restituisce
## una quota degli HP massimi (0.15 = 15%).
func on_heal_requested(fraction: float) -> void:
	if hp <= 0:
		return
	hp = mini(hp + ceili(data.max_hp * fraction), data.max_hp)
	hp_changed.emit(hp, data.max_hp)


## Da collegare al segnale card_applied della progressione: le carte del
## domatore che riguardano i suoi numeri (HP massimi, velocità).
## Da collegare al segnale pact_accepted del sistema Patto: il costo "cedi
## una quota degli HP massimi per il resto della run" (MAX_HP_SHARE). La vita
## attuale non supera il nuovo massimo.
func on_pact_accepted(_elite_id: int, _kind: EnemyData, offer: PactOfferData, _slot: int) -> void:
	if offer == null or offer.effect != PactOfferData.Effect.MAX_HP_SHARE:
		return
	data.max_hp = maxi(roundi(data.max_hp * (1.0 - clampf(offer.amount, 0.0, 1.0))), 1)
	hp = mini(hp, data.max_hp)
	hp_changed.emit(hp, data.max_hp)


func on_card_applied(card: CardData) -> void:
	if card.kind != CardData.Kind.TAMER or not card.property in data:
		return
	var before: Variant = data.get(card.property)
	var after: float = card.apply_to(before)
	if typeof(before) == TYPE_INT:
		data.set(card.property, roundi(after))
	else:
		data.set(card.property, after)
	if card.property == &"max_hp" and hp > 0:
		# Gli HP in più si hanno subito.
		hp = mini(hp + maxi(data.max_hp - int(before), 0), data.max_hp)
		hp_changed.emit(hp, data.max_hp)


# --- Passo M21: Acqua e occhi ---------------------------------------------------

## Da collegare al segnale shield_rules_changed del combattimento: lo scudo che
## si sta accendendo para la quota share del danno (1 = tutto; Scambio delle
## protezioni: metà) e solo hits colpi, poi scoppia (0 = quanti ne arrivano).
## absorbs: scoppia anche dopo aver assorbito danno per tanta parte della vita
## massima (0 = no; Riparo).
func on_shield_rules_changed(share: float, hits: int, absorbs: float = 0.0) -> void:
	_shield_share = clampf(share, 0.0, 1.0)
	_shield_hits_left = maxi(hits, 0)
	_shield_amount = data.max_hp * absorbs
	_shield_limited = absorbs > 0.0


## Da collegare al segnale tamer_hurried del combattimento (Lecca ferite): va più
## in fretta di share per seconds secondi di gioco.
func on_hurried(share: float, seconds: float) -> void:
	_haste = share
	_haste_left = seconds


## Da collegare al segnale tamer_rewind_requested del combattimento (Ebb
## Tide): torna la quota share della vita persa negli ultimi seconds secondi di
## gioco, e quella vita non torna una seconda volta.
func on_rewind_requested(seconds: float, share: float) -> void:
	if hp <= 0:
		return
	var lost: int = 0
	var k: int = 0
	while k < _loss_times.size():
		if _clock - _loss_times[k] <= seconds:
			lost += _loss_amounts[k]
			_loss_times.remove_at(k)
			_loss_amounts.remove_at(k)
		else:
			k += 1
	var back: int = mini(ceili(lost * clampf(share, 0.0, 1.0)), data.max_hp - hp)
	if back <= 0:
		return
	hp += back
	hp_changed.emit(hp, data.max_hp)
	rewound.emit(back)


## La vita persa negli ultimi seconds secondi di gioco (per le prove e l'HUD).
func lost_in_last(seconds: float) -> int:
	var lost: int = 0
	for k: int in _loss_times.size():
		if _clock - _loss_times[k] <= seconds:
			lost += _loss_amounts[k]
	return lost


# Si ricorda quanta vita ha perso adesso; quella più vecchia della memoria se
# ne va.
func _remember_loss(amount: int) -> void:
	if amount <= 0:
		return
	_loss_times.append(_clock)
	_loss_amounts.append(amount)
	while not _loss_times.is_empty() and _clock - _loss_times[0] > LOSS_MEMORY_SECONDS:
		_loss_times.remove_at(0)
		_loss_amounts.remove_at(0)


# --- Passo M25: il prezzo in vita delle evocazioni ---------------------------------

## Da collegare al segnale tamer_life_cost_requested del sistema Evocazioni
## e a life_owed del Tempo (Debito di sangue):
## il domatore paga la quota fraction della sua vita massima (Shadow Brood),
## arrotondata in su, ma non muore mai per questo: resta almeno 1. Non è un
## colpo: lo scudo non lo para e non conta per la
## Memoria di Ebb Tide (non è vita persa per i nemici). Si vede il lampo.
func on_life_cost_requested(fraction: float) -> void:
	if hp <= 1 or fraction <= 0.0:
		return
	var paid: int = mini(ceili(data.max_hp * fraction), hp - 1)
	if paid <= 0:
		return
	hp -= paid
	hp_changed.emit(hp, data.max_hp)
	life_paid.emit(paid)
	_flinch()
# --- Passo M27: Metallo -----------------------------------------------------------

# Quanto è rallentato dalla corazza (Ironclad col suo Scambio; 0 = niente).
var _guard_slow: float = 0.0


## Da collegare al segnale tamer_slow_changed del combattimento: finché dura la
## corazza di Ironclad col suo Scambio cammina più piano, di questa quota
## (0.3 = -30%; 0 = come sempre).
func on_guard_slow_changed(fraction: float) -> void:
	_guard_slow = clampf(fraction, 0.0, 0.95)


## Quanto è rallentato adesso (per le prove e l'HUD).
func guard_slow() -> float:
	return _guard_slow


# --- Passo M28: Bloodlust ---------------------------------------------------------

# Quante volte il danno prende adesso (1 = come sempre).
var _vulnerability: float = 1.0


## Da collegare al segnale tamer_vulnerability_changed del combattimento:
## finché dura Bloodlust prende multiplier volte il danno dei colpi (non i
## prezzi in vita delle mosse, che non passano di qui).
func on_vulnerability_changed(multiplier: float) -> void:
	_vulnerability = maxf(multiplier, 0.0)


## Quante volte il danno prende adesso (per le prove).
func vulnerability() -> float:
	return _vulnerability
