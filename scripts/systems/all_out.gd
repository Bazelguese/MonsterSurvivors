class_name AllOutSystem
extends Node
## Sistema All-Out: la carica da 0 a 100 e il colpo di tutta la squadra.
## A carica piena compare l'invito a lanciarlo, e non scade. Al lancio la
## squadra si raccoglie al centro, poi ogni nemico a schermo viene colpito e
## la carica torna a zero.
##
## Come si carica dipende dalla classe del domatore (vedi ClassData). Senza
## classe, come nelle scene di prova, ogni tecnica lanciata dà la stessa carica.

## La carica è cambiata. next_multiplier dice quanto varrà la prossima
## tecnica (2 dopo un Inchino, 1 di norma).
signal charge_changed(charge: float, maximum: float, next_multiplier: float)
## La squadra deve raccogliersi al centro per tanti secondi di gioco.
signal gather_requested(seconds: float)
## Il colpo: danno a ogni nemico a schermo.
signal screen_damage_requested(attack: AttackInfo)
## L'All-Out ha colpito (per gli effetti a schermo e per il registro).
signal all_out_hit
## Focus regalato: a carica piena e al colpo.
signal focus_granted(amount: float)
## Una riga che dice a che punto è la regola della classe (per l'HUD).
signal class_status_changed(text: String)

@export var config: AllOutConfig
## Colpi legati: il tetto della carica dalle cadute lungo i fili.
@export var links_config: LinksConfig

var charge: float = 0.0
var _sim_speed: float = 1.0
var _focus_active: bool = false
var _run_over: bool = false
# Quanto vale la prossima tecnica (Inchino del Kappa: 2).
var _next_multiplier: float = 1.0
# Somma degli attacchi base dei mostri della squadra, con la loro Potenza.
var _squad_base_damage: float = 0.0
# Secondi di gioco che mancano al colpo (0 = nessun All-Out in corso).
var _gather_left: float = 0.0
# La classe del domatore (vuota = regola senza classe).
var _class: ClassData
# Di chi è ogni tecnica, e gli elementi dei mostri della squadra.
var _owner_slots: PackedInt32Array = PackedInt32Array()
var _squad_types: Array[TypeData] = []
var _owners: Array[MonsterData] = []
var _stages: PackedInt32Array = PackedInt32Array()
var _base_damages: PackedFloat32Array = PackedFloat32Array()

## La riserva (R3): chi è in campo, dal segnale field_changed della riserva
## (vuoto = tutti). Chi è fuori si salta.
var _field: PackedInt32Array = PackedInt32Array()
# Quanto vale la carica presa dopo l'ultima tecnica lanciata (Inchino: 2).
var _active_multiplier: float = 1.0
# Stratega: chi ha lanciato l'ultima tecnica, e quando ha lanciato ognuno.
var _last_owner: int = -1
var _last_launch: PackedFloat32Array = PackedFloat32Array()
var _clock: float = 0.0
# Colpi legati: quante tecniche sono in coda, e quanta carica hanno già dato in
# questa raffica le cadute lungo i fili.
var _queue_size: int = 0
var _linked_charge: float = 0.0
# Luna rossa: per quanto si moltiplica la carica.
var _gain_scale: float = 1.0
# Capobanda (cervo): l'elemento che prende l'All-Out (vuoto = nessuno).
var _leader: TypeData


func _ready() -> void:
	charge_changed.emit(charge, config.charge_max, _next_multiplier)


func _process(delta: float) -> void:
	_clock += delta * _sim_speed
	if _gather_left <= 0.0:
		return
	_gather_left -= delta * _sim_speed
	if _gather_left <= 0.0:
		_hit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"all_out"):
		_launch()
	elif event.is_action_pressed(&"debug_fill_all_out"):
		# Tasto di debug: riempie la carica.
		_add_charge(config.charge_max)


## Da collegare al segnale techniques_ready della squadra: da qui si sa chi
## c'è in squadra, per gli elementi.
func on_techniques_ready(_techniques: Array[TechniqueData], owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_owners = owners
	_owner_slots = owner_slots
	_refresh_squad()


## Da collegare al segnale field_changed della riserva: contano solo i mostri
## in campo.
func on_field_changed(field: PackedInt32Array, _reserve: PackedInt32Array) -> void:
	_field = field
	_refresh_squad()
	_sum_base_damage()


## Da collegare al segnale monster_stages_changed della squadra: il secondo elemento può
## arrivare evolvendo.
func on_monster_stages_changed(stages: PackedInt32Array) -> void:
	_stages = stages.duplicate()
	_refresh_squad()


func _refresh_squad() -> void:
	var team: PackedInt32Array = PackedInt32Array()
	var highest: int = 0
	_squad_types.clear()
	for k: int in _owners.size():
		var monster: int = _owner_slots[k]
		highest = maxi(highest, monster + 1)
		if team.has(monster) or ReserveSystem.is_out(_field, monster):
			continue
		team.append(monster)
		for element: TypeData in _owners[k].elements(_stages[monster] if monster < _stages.size() else 0):
			if not _squad_types.has(element):
				_squad_types.append(element)
	_last_launch.resize(highest)
	_last_launch.fill(-INF)


## Da collegare al segnale barred_changed della sfida (brughiera): mentre combatte uno solo non si lancia.
func on_barred_changed(active: bool) -> void:
	_barred = active


var _barred: bool = false


## Da collegare al segnale charge_granted dei cimeli (mappa delle zone).
func on_charge_granted(amount: float) -> void:
	_add_charge(amount)


## Da collegare al segnale xp_scaled degli eventi (mappa delle zone).
func on_charge_scaled(factor: float) -> void:
	_gain_scale = factor


## Da collegare al segnale base_damages_changed della squadra: il danno
## dell'attacco base di ogni mostro, già con la Potenza.
func on_base_damages_changed(damages: PackedFloat32Array) -> void:
	_base_damages = damages
	_sum_base_damage()


## Da collegare al segnale active_passives_changed della squadra.
func on_passives_changed(passives: Array[PassiveData]) -> void:
	_leader = null
	for monster: int in passives.size():
		if passives[monster] != null and passives[monster].effect == PassiveData.Effect.RINGLEADER:
			for k: int in _owner_slots.size():
				if _owner_slots[k] == monster:
					_leader = _owners[k].primary_type


func _sum_base_damage() -> void:
	_squad_base_damage = 0.0
	for monster: int in _base_damages.size():
		if not ReserveSystem.is_out(_field, monster):
			_squad_base_damage += _base_damages[monster]


## Da collegare al segnale class_chosen della schermata di scelta.
func on_class_chosen(tamer_class: ClassData) -> void:
	_class = tamer_class
	_emit_class_status()


## Da collegare al segnale enemies_knocked_down dell'orda: per il Cacciatore
## ogni nemico mandato a terra carica.
func on_enemies_knocked_down(count: int) -> void:
	if _class != null and _class.kind == ClassData.Kind.HUNTER:
		_add_charge(_class.charge_per_knockdown * count * _active_multiplier)


## Da collegare al segnale linked_knocked_down dell'orda: chi cade lungo i fili
## carica come gli altri, ma con un massimo per raffica.
func on_linked_knocked_down(count: int) -> void:
	if links_config == null or _class == null or _class.kind != ClassData.Kind.HUNTER or _gather_left > 0.0:
		return
	var gain: float = minf(_class.charge_per_knockdown * count * _active_multiplier, links_config.linked_charge_max - _linked_charge)
	_linked_charge += gain
	_add_charge(gain)


## Da collegare al segnale elite_knocked_down dell'orda: per il Cacciatore un
## élite a terra carica più di un nemico comune.
func on_elite_knocked_down(_id: int, _position: Vector2) -> void:
	if _class != null and _class.kind == ClassData.Kind.HUNTER:
		_add_charge(_class.charge_per_elite_knockdown * _active_multiplier)


## Da collegare al segnale technique_launched della squadra: una tecnica
## carica secondo la regola della classe.
func on_technique_launched(slot: int, _technique: TechniqueData, _origin: Vector2, _a: Vector2, _b: Vector2) -> void:
	var gain: float = 0.0
	if _class == null:
		gain = config.charge_per_technique
	else:
		match _class.kind:
			ClassData.Kind.SPECIALIST:
				gain = config.charge_per_technique
			ClassData.Kind.STRATEGIST:
				var who: int = _owner_slots[slot] if slot < _owner_slots.size() else -1
				if who != _last_owner:
					gain = _class.charge_per_different_monster
				_last_owner = who
				if who >= 0 and who < _last_launch.size():
					_last_launch[who] = _clock
					# Hanno lanciato abbastanza mostri diversi, e da poco? Premio, e il conto riparte.
					var recent: int = 0
					for monster: int in _last_launch.size():
						if not ReserveSystem.is_out(_field, monster) and _clock - _last_launch[monster] <= _class.different_monsters_window_seconds:
							recent += 1
					if recent >= _class.different_monsters_count:
						gain += _class.different_monsters_charge
						_last_launch.fill(-INF)
			ClassData.Kind.HUNTER:
				pass  # carica solo con i knockdown
	gain *= _next_multiplier
	_active_multiplier = _next_multiplier
	# L'Inchino (che preparava il raddoppio per la tecnica dopo) non c'è più
	# dal passo M21: ogni tecnica consuma il raddoppio, se c'era.
	_next_multiplier = 1.0
	_add_charge(gain)


## Da collegare al segnale pact_accepted del sistema Patto: il costo "la
## carica dell'All-Out torna a zero" (ALL_OUT_RESET).
func on_pact_accepted(_elite_id: int, _kind: EnemyData, offer: PactOfferData, _slot: int) -> void:
	if offer == null or offer.effect != PactOfferData.Effect.ALL_OUT_RESET:
		return
	charge = 0.0
	charge_changed.emit(charge, config.charge_max, _next_multiplier)


## Da collegare al segnale sim_speed_changed del sistema Tempo.
func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## Da collegare al segnale focus_changed del sistema Tempo: a Focus aperto
## l'All-Out non si lancia. Chiuso con una coda comincia una raffica nuova.
func on_focus_changed(active: bool) -> void:
	_focus_active = active
	if not active and _queue_size > 0:
		_linked_charge = 0.0


## Da collegare al segnale technique_queue_changed della squadra.
func on_technique_queue_changed(slots: PackedInt32Array) -> void:
	_queue_size = slots.size()


## Da collegare al segnale run_ended del sistema Run.
func on_run_ended(_survived: bool, _elapsed: float) -> void:
	_run_over = true


func _add_charge(amount: float) -> void:
	if _gather_left > 0.0:
		return  # durante l'All-Out la carica non sale
	var was_full: bool = charge >= config.charge_max
	charge = minf(charge + amount * _gain_scale, config.charge_max)
	charge_changed.emit(charge, config.charge_max, _next_multiplier)
	if not was_full and charge >= config.charge_max:
		focus_granted.emit(config.focus_on_ready)


func _launch() -> void:
	if _barred or charge < config.charge_max or _gather_left > 0.0 or _focus_active or _run_over or _sim_speed <= 0.0:
		return
	_gather_left = config.gather_seconds
	gather_requested.emit(config.gather_seconds)


func _hit() -> void:
	_gather_left = 0.0
	# Di norma senza elemento: non prende debolezze e non manda a terra, ma
	# vale di più su chi è già a terra. Ogni classe lo cambia a modo suo.
	var attack: AttackInfo = AttackInfo.new(_squad_base_damage * config.damage_multiplier, null, false)
	attack.downed_multiplier = config.downed_multiplier
	# Di tutta la squadra: l'esperienza dei nemici che uccide si divide fra i mostri.
	attack.source = AttackInfo.SOURCE_SQUAD
	if _class != null:
		match _class.kind:
			ClassData.Kind.SPECIALIST:
				pass  # quello normale
			ClassData.Kind.STRATEGIST:
				attack.weakness_pool = _squad_types
			ClassData.Kind.HUNTER:
				attack.execute_downed_below = _class.execute_hp_fraction
	if _leader != null:
		# Capobanda: diventa di Natura, butta giù chi è debole e lascia tutti indeboliti.
		attack.attack_type = _leader
		attack.can_knock_down = true
		attack.lend_state(_leader, 1.0)
	screen_damage_requested.emit(attack)
	charge = 0.0
	charge_changed.emit(charge, config.charge_max, _next_multiplier)
	focus_granted.emit(config.focus_on_launch)
	all_out_hit.emit()


# La classe, per l'HUD.
func _emit_class_status() -> void:
	class_status_changed.emit(_class.display_name if _class != null else "")
