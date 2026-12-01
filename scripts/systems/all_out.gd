class_name AllOutSystem
extends Node
## Sistema All-Out: la carica da 0 a 100 e il colpo di tutta la squadra.
## A carica piena compare l'invito a lanciarlo, e non scade. Al lancio la
## squadra si raccoglie al centro, poi ogni nemico a schermo viene colpito e
## la carica torna a zero.
##
## Per ora ogni tecnica lanciata dà la stessa carica: le classi del domatore,
## che la cambieranno, arrivano al passo 10 della fase 2.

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

@export var config: AllOutConfig

var charge: float = 0.0
var _sim_speed: float = 1.0
var _focus_active: bool = false
var _run_over: bool = false
# Quanto vale la prossima tecnica (Inchino del Kappa: 2).
var _next_multiplier: float = 1.0
# Tratto del Kappa: tutta la carica vale di più.
var _charge_bonus: float = 0.0
# Somma degli attacchi base dei mostri della squadra.
var _squad_base_damage: float = 0.0
# Secondi di gioco che mancano al colpo (0 = nessun All-Out in corso).
var _gather_left: float = 0.0


func _ready() -> void:
	charge_changed.emit(charge, config.charge_max, _next_multiplier)


func _process(delta: float) -> void:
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
## c'è in squadra, per il danno e per il tratto del Kappa.
func on_techniques_ready(_techniques: Array[TechniqueData], owners: Array[MonsterData], _owner_slots: PackedInt32Array) -> void:
	var seen: Array[MonsterData] = []
	_squad_base_damage = 0.0
	_charge_bonus = 0.0
	for data: MonsterData in owners:
		if seen.has(data):
			continue
		seen.append(data)
		_squad_base_damage += data.base_damage
		_charge_bonus = maxf(_charge_bonus, data.allout_charge_bonus)


## Da collegare al segnale technique_launched della squadra: ogni tecnica carica.
func on_technique_launched(_slot: int, technique: TechniqueData, _origin: Vector2, _a: Vector2, _b: Vector2, _from_queue: bool) -> void:
	var gain: float = config.charge_per_technique * _next_multiplier
	# L'Inchino prepara il raddoppio per la tecnica dopo; ogni altra lo consuma.
	_next_multiplier = technique.allout_charge_multiplier if technique.effect == TechniqueData.Effect.ALLOUT_BOOST else 1.0
	_add_charge(gain)


## Da collegare al segnale sim_speed_changed del sistema Tempo.
func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## Da collegare al segnale focus_changed del sistema Tempo: a Focus aperto
## l'All-Out non si lancia.
func on_focus_changed(active: bool) -> void:
	_focus_active = active


## Da collegare al segnale run_ended del sistema Run.
func on_run_ended(_survived: bool, _elapsed: float) -> void:
	_run_over = true


func _add_charge(amount: float) -> void:
	if _gather_left > 0.0:
		return  # durante l'All-Out la carica non sale
	var was_full: bool = charge >= config.charge_max
	charge = minf(charge + amount * (1.0 + _charge_bonus), config.charge_max)
	charge_changed.emit(charge, config.charge_max, _next_multiplier)
	if not was_full and charge >= config.charge_max:
		focus_granted.emit(config.focus_on_ready)


func _launch() -> void:
	if charge < config.charge_max or _gather_left > 0.0 or _focus_active or _run_over or _sim_speed <= 0.0:
		return
	_gather_left = config.gather_seconds
	gather_requested.emit(config.gather_seconds)


func _hit() -> void:
	_gather_left = 0.0
	# Senza tipo: non prende debolezze e non manda a terra, ma vale di più su chi è già a terra.
	var attack: AttackInfo = AttackInfo.new(_squad_base_damage * config.damage_multiplier, null, false)
	attack.downed_multiplier = config.downed_multiplier
	screen_damage_requested.emit(attack)
	charge = 0.0
	charge_changed.emit(charge, config.charge_max, _next_multiplier)
	focus_granted.emit(config.focus_on_launch)
	all_out_hit.emit()
