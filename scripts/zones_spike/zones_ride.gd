class_name ZonesRide
extends Node
## La sella della prova sulla brughiera (docs/PIANO_STRADA.md): fuori dalle
## roccaforti nemiche i tasti 1-4 fanno salire sul mostro di quel posto in campo, lo
## stesso tasto fa scendere. Correndo dritti cresce lo slancio: a slancio pieno chi
## sta davanti viene travolto, e chi entra così in una roccaforte salta giù con
## un'onda che stende chi aspettava. Niente salti né voli.

## Il mostro che porta il domatore (il suo numero, non il posto; -1 = a piedi).
signal mounted_changed(monster: int)
## Quante volte più veloce va il domatore, quanto sta in alto, quanto si allontana la camera.
signal pace_changed(multiplier: float)
## Comincia a salire su questo mostro, e ci mette tanti secondi (-1 = non sta più salendo: è su, o ci ha ripensato).
signal climb_changed(monster: int, seconds: float)
## Entra in terra nemica a slancio pieno: scende e la carica va da quella parte. Arriva prima di mounted_changed.
signal charged(way: Vector2)
signal seat_changed(seat: Transform3D, side: float)
signal camera_pulled(multiplier: float)
## Lo slancio, da 0 a 1.
signal momentum_changed(share: float)
## Per l'orda: chi sta in questo cerchio vola via.
signal trample_requested(center: Vector2, way: Vector2, radius: float, damage: float, source: int)
## La carica d'ingresso, nella forma che AttackEffects sa disegnare: un cerchio.
signal charge_shown(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, color: Color, vfx: TechniqueData.Vfx)
## Come corre il mostro che lo porta (null = a piedi). Per l'orda e la schermata.
signal gait_changed(gait: ZonesGaitData)
## Le andature: un pezzo di scia di fiamme, una scossa ai lati, la terra che si alza, il Focus in più
## di un fiore, e se pattuglie e colonne lo prendono per uno di loro.
signal trail_dropped(a: Vector2, b: Vector2, width: float, attack: AttackInfo, sting_seconds: float, seconds: float)
signal sparks_requested(at: Vector2, way: Vector2, gait: ZonesGaitData, source: int)
signal dust_raised(at: Vector2, radius: float, color: Color)
signal focus_doubled(amount: float)
signal mask_changed(active: bool)
## Il tasto non ha funzionato, e perché.
signal refused(reason: String)
## Se qualcuno in campo può portarlo (per chi propone una corsa).
signal steeds_changed(any: bool)

@export var config: ZonesConfig
## Da qui la velocità a piedi.
@export var tamer_data: TamerData

const PLACES: int = 4
const CHARGE_COLOR: Color = Color(1.0, 0.86, 0.5)
## Oltre quale cambio di direzione (coseno) lo slancio si perde.
const TURN_BACK: float = -0.2
## La terra che si alza ai lati (PLOW): ogni quanto, quanto è larga, di che colore.
const DUST_EVERY: float = 0.16
const DUST_RADIUS: float = 0.75
const DUST_COLOR: Color = Color(0.72, 0.56, 0.38)
## Una scia si interrompe se da un pezzo all'altro c'è più di così (quante volte il passo).
const TRAIL_JUMP: float = 2.0
const TRAIL_STEP: float = 4.5
## Quanto spazio davanti al domatore si guarda per travolgere (unità).
const REACH_AHEAD: float = 0.9

var _sim_speed: float = 1.0
var _playing: bool = false
var _busy: bool = false  # Focus o una schermata di scelta
var _hostile: bool = false
var _tamer: Vector2 = Vector2.ZERO
var _last: Vector2 = Vector2.ZERO
var _walk_speed: float = 6.0
var _count: int = 0
var _team: PackedInt32Array = PackedInt32Array()
var _down: Dictionary[int, bool] = {}
var _seized: Dictionary[int, bool] = {}
var _barred: bool = false
var _mounted: int = -1
var _wanted: int = -1
var _wait: float = 0.0
var _momentum: float = 0.0
var _way: Vector2 = Vector2.ZERO
var _still: float = 0.0
# Il fango: quanto si va veloci adesso; e chi vola non lo sente.
var _drag: float = 1.0
var _squad: Array[MonsterData] = []
var _stages: PackedInt32Array = PackedInt32Array()
# La grande carica: sempre in sella e sempre a slancio pieno.
var _charging: bool = false
var _gait: ZonesGaitData
var _gait_wait: float = 0.0
var _anchor: Vector2 = Vector2.INF
# Su una strada libera; quanto manca prima che lo riprendano per uno di loro; se adesso lo è.
var _free_road: bool = false
var _known_left: float = 0.0
var _masked: bool = false


func _process(delta: float) -> void:
	var sim_delta: float = delta * _sim_speed
	var moved: Vector2 = _tamer - _last
	_last = _tamer
	if sim_delta <= 0.0:
		return
	if _wanted >= 0:
		_wait -= sim_delta
		if _wait <= 0.0:
			var monster: int = _wanted
			_wanted = -1
			if not _hostile and _can_carry(monster):
				_mount(monster)
			climb_changed.emit(-1, 0.0)
	if _charging and _mounted < 0:
		_mount_any()
	if _mounted >= 0:
		_ride(moved, sim_delta)
	_known_left = maxf(_known_left - sim_delta, 0.0)
	_tell_mask()


func _unhandled_input(event: InputEvent) -> void:
	if not _playing or _busy:
		return
	for k: int in PLACES:
		if event.is_action_pressed(StringName("pick_%d" % (k + 1))):
			get_viewport().set_input_as_handled()
			_choose(k)
			return


# --- Collegamenti -----------------------------------------------------------------------

func on_squad_chosen(monsters: Array[MonsterData]) -> void:
	_playing = true
	_count = monsters.size()
	_walk_speed = tamer_data.move_speed


func on_field_changed(field: PackedInt32Array, _reserve: PackedInt32Array) -> void:
	_team = field
	_tell_steeds()
	if _mounted >= 0 and not field.has(_mounted):
		dismount()


func on_monster_knocked_out(monster: int) -> void:
	_down[monster] = true
	if monster == _mounted:
		dismount()


func on_monster_revived(monster: int, _by_tamer: bool) -> void:
	_down.erase(monster)


## Da ZonesChallenge: dentro il cerchio della sfida si sta a piedi.
func on_barred_changed(active: bool) -> void:
	_barred = active
	if active:
		_forget_climb()
		if _mounted >= 0:
			dismount()


## Da ZonesVisit: il boss lo tiene fermo (at finito), o l'ha lasciato.
func on_monster_seized(monster: int, at: Vector2, _lift: float) -> void:
	if not at.is_finite():
		_seized.erase(monster)
		return
	_seized[monster] = true
	if monster == _mounted:
		dismount()
	elif monster == _wanted:
		_forget_climb()


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## Da collegare a choosing_changed del Tempo (Focus e schermate): lì 1-4 servono ad altro.
func on_choosing_changed(active: bool) -> void:
	_busy = active


func on_tamer_position_changed(at: Vector3) -> void:
	_tamer = Vector2(at.x, at.z)


func on_hostile_ground_changed(hostile: bool) -> void:
	_hostile = hostile


## Da collegare al segnale stronghold_entered di ZonesWar: in terra nemica si
## combatte a piedi; chi arriva a slancio pieno entra con la carica.
func on_stronghold_entered(_index: int) -> void:
	_forget_climb()
	if _mounted < 0:
		return
	var monster: int = _mounted
	var full: bool = _momentum >= config.full_momentum
	var way: Vector2 = _way
	if full:
		charged.emit(way)
	dismount()
	if full:
		var center: Vector2 = _tamer + way * config.charge_ahead
		charge_shown.emit(TechniqueData.Shape.CIRCLE, center, center, config.charge_radius, CHARGE_COLOR, TechniqueData.Vfx.SHOCKWAVE)
		trample_requested.emit(center, way, config.charge_radius, config.charge_damage, monster)


## Da collegare al segnale saddle_changed della squadra.
func on_saddle_changed(seat: Transform3D, side: float) -> void:
	if _mounted >= 0:
		seat_changed.emit(seat, side)


## Da ZonesEvents: la grande carica comincia (si sale subito in sella) o finisce.
func on_charge_changed(active: bool) -> void:
	_charging = active
	if active and _mounted < 0:
		_mount_any()
	elif not active and _mounted >= 0 and not _is_mount(_mounted):
		dismount()
	if _mounted >= 0:
		_set_momentum(_momentum)


func on_run_ended(_survived: bool, _elapsed: float) -> void:
	_playing = false
	dismount()


## Da collegare al segnale tamer_slowed di ZonesTricks.
func on_tamer_slowed(pace: float) -> void:
	_drag = pace
	_tell_pace()


func on_techniques_ready(_techniques: Array[TechniqueData], owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	for k: int in owner_slots.size():
		if _squad.size() <= owner_slots[k]:
			_squad.resize(owner_slots[k] + 1)
		_squad[owner_slots[k]] = owners[k]


func on_monster_stages_changed(stages: PackedInt32Array) -> void:
	_stages = stages
	_tell_steeds()
	# Diventato bozzolo mentre lo cavalcava.
	if _mounted >= 0 and not _charging and not _is_mount(_mounted):
		dismount()


## Da ZonesRoads: su una strada libera lo slancio è pieno da subito.
func on_free_road_changed(active: bool) -> void:
	_free_road = active


## Dall'orda: ne ha travolti tanti (chi lo prendeva per uno di loro lo riconosce).
func on_trampled(_count: int, _center: Vector2) -> void:
	if _gait != null and _gait.kind == ZonesGaitData.Kind.MASK:
		_known_left = _gait.seconds
		_tell_mask()


## Dall'orda: è andato addosso a un élite, che è caduto o no. Se resta in piedi si perde lo slancio.
func on_elite_bumped(fell: bool) -> void:
	if _mounted >= 0 and not fell and not _charging and _momentum > 0.0:
		_set_momentum(0.0)


## Un fiore raccolto al galoppo.
func on_flower_collected(amount: float) -> void:
	if _gallops_like(ZonesGaitData.Kind.BLOOM):
		focus_doubled.emit(amount * (_gait.factor - 1.0))


## Come corre chi lo porta (per le prove).
func gait() -> ZonesGaitData:
	return _gait


## Il mostro cavalcato e lo slancio di adesso (per le prove).
func mounted() -> int:
	return _mounted


func momentum() -> float:
	return _momentum


# --- Salire, correre, scendere --------------------------------------------------------------

func _choose(place: int) -> void:
	var monster: int = -1
	if _team.is_empty():
		monster = place if place < _count else -1
	elif place < _team.size():
		monster = _team[place]  # anche uno del patto, che ha un numero più alto dei primi
	if monster < 0:
		return
	if monster == _mounted:
		if not _charging:
			dismount()
	elif monster == _wanted:
		_forget_climb()  # ripremuto a metà: ci ha ripensato
	elif _barred:
		refused.emit("Nel cerchio si sta a piedi")
	elif _hostile:
		refused.emit("In terra nemica si combatte a piedi")
	elif not _is_mount(monster):
		refused.emit("È un bozzolo: non può portarti")
	elif not _can_carry(monster):
		refused.emit("È a terra: non può portarti")
	else:
		_wanted = monster
		_wait = config.mount_seconds
		climb_changed.emit(monster, _wait)


func _forget_climb() -> void:
	if _wanted >= 0:
		_wanted = -1
		climb_changed.emit(-1, 0.0)


func _can_carry(monster: int) -> bool:
	return _playing and not _barred and not _down.has(monster) and not _seized.has(monster) and (_is_mount(monster) or _charging)


func _tell_steeds() -> void:
	steeds_changed.emit(Array(_team).any(func(monster: int) -> bool: return monster >= 0 and _is_mount(monster)))


# Se a questo stadio si può cavalcare (nella grande carica, se non c'è altro, chiunque).
func _is_mount(monster: int) -> bool:
	if monster >= _squad.size() or monster >= _stages.size() or _squad[monster] == null or _squad[monster].stages.is_empty():
		return true
	return _squad[monster].stages[_stages[monster]].can_carry


# Il primo in campo che può portare il domatore; chi non è fatto per farlo, solo se è l'unico.
func _mount_any() -> void:
	for place: int in PLACES:
		var steed: int = place if _team.is_empty() and place < _count else (_team[place] if place < _team.size() else -1)
		if steed >= 0 and _is_mount(steed) and _can_carry(steed):
			_mount(steed)
			return
	for place: int in PLACES:
		var monster: int = place if _team.is_empty() and place < _count else (_team[place] if place < _team.size() else -1)
		if monster >= 0 and _can_carry(monster):
			_mount(monster)
			return


func _mount(monster: int) -> void:
	_mounted = monster
	_still = 0.0
	_gait = config.gait_of(_squad[monster].primary_type) if monster < _squad.size() and _squad[monster] != null else null
	_gait_wait = 0.0
	_anchor = Vector2.INF
	_known_left = 0.0
	mounted_changed.emit(monster)
	gait_changed.emit(_gait)
	_set_momentum(0.0)
	_tell_mask()


func dismount() -> void:
	_forget_climb()
	if _mounted < 0:
		return
	_mounted = -1
	_momentum = 0.0
	_gait = null
	mounted_changed.emit(-1)
	gait_changed.emit(null)
	_tell_mask()
	momentum_changed.emit(0.0)
	_tell_pace()
	camera_pulled.emit(1.0)
	seat_changed.emit(Transform3D.IDENTITY, 0.0)


func _ride(moved: Vector2, sim_delta: float) -> void:
	var speed: float = moved.length() / sim_delta
	if speed < config.stop_speed:
		_still += sim_delta
		if not _charging and _still >= config.stop_seconds and _momentum > 0.0:
			_set_momentum(0.0)
		return
	_still = 0.0
	var way: Vector2 = moved.normalized()
	if not _charging and _way.dot(way) < TURN_BACK:
		_set_momentum(0.0)
	_way = way
	var fill: float = _gait.seconds if _gait != null and _gait.kind == ZonesGaitData.Kind.SWIFT else config.momentum_seconds
	_set_momentum(1.0 if _free_road else minf(_momentum + sim_delta / fill, 1.0))
	if _momentum >= config.full_momentum:
		_gallop(way, sim_delta)
		# La grande carica travolge già larghissimo: lì la talpa non raddoppia.
		var wide: float = config.charge_trample if _charging else config.trample_radius * (_gait.factor if _gallops_like(ZonesGaitData.Kind.PLOW) else 1.0)
		trample_requested.emit(_tamer + way * REACH_AHEAD, way, wide, config.trample_damage, _mounted)
	else:
		_anchor = Vector2.INF


func _gallops_like(kind: ZonesGaitData.Kind) -> bool:
	return _gait != null and _gait.kind == kind and _momentum >= config.full_momentum


# Quello che si lascia dietro, o ai lati, chi corre a slancio pieno.
func _gallop(way: Vector2, sim_delta: float) -> void:
	if _gait == null:
		return
	_gait_wait -= sim_delta
	match _gait.kind:
		ZonesGaitData.Kind.FLAMES:
			var gone: float = _tamer.distance_to(_anchor) if _anchor.is_finite() else INF
			if gone > TRAIL_STEP * TRAIL_JUMP:
				_anchor = _tamer
			elif gone >= TRAIL_STEP:
				var flame: AttackInfo = AttackInfo.new(_gait.damage, _gait.element)
				flame.source = _mounted
				flame.vfx_sheet = _gait.sheet
				trail_dropped.emit(_anchor, _tamer, _gait.reach, flame, _gait.every, _gait.seconds)
				_anchor = _tamer
		ZonesGaitData.Kind.SPARKS:
			if _gait_wait <= 0.0:
				_gait_wait = _gait.every
				sparks_requested.emit(_tamer, way, _gait, _mounted)
		ZonesGaitData.Kind.PLOW:
			if _gait_wait <= 0.0:
				_gait_wait = DUST_EVERY
				for side: float in [-1.0, 1.0]:
					dust_raised.emit(_tamer + way.orthogonal() * side * config.trample_radius * _gait.factor * 0.7, DUST_RADIUS, DUST_COLOR)


func _tell_mask() -> void:
	var now: bool = _gait != null and _gait.kind == ZonesGaitData.Kind.MASK and _known_left <= 0.0
	if now != _masked:
		_masked = now
		mask_changed.emit(now)


func _set_momentum(share: float) -> void:
	_momentum = 1.0 if _charging else share
	momentum_changed.emit(_momentum)
	_tell_pace()
	camera_pulled.emit(config.charge_camera if _charging else 1.0 + config.camera_pull * _momentum)


func _tell_pace() -> void:
	if _mounted < 0:
		pace_changed.emit(_drag)
	else:
		pace_changed.emit(lerpf(config.ride_speed, config.gallop_speed, _momentum) / _walk_speed * (1.0 if _floats(_mounted) else _drag))


func _floats(monster: int) -> bool:
	if monster >= _squad.size() or monster >= _stages.size() or _squad[monster] == null:
		return false
	var data: MonsterData = _squad[monster]
	return data.floats if data.stages.is_empty() else data.stages[_stages[monster]].floats
