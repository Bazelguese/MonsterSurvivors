class_name CombatSystem
extends Node3D
## Sistema Combattimento. Nella fase 1 applica gli effetti delle tecniche
## quando la squadra le lancia, e disegna a terra quelli che durano nel tempo.
## Tipi, debolezze, knockdown, classi e All-Out arriveranno nella fase 2.
##
## Non tocca mai direttamente orda o domatore: chiede con dei segnali.

## Danno a tutti i nemici che toccano un'area.
## CIRCLE: a = centro, size = raggio. LINE: a = inizio, b = fine, size = larghezza.
signal area_damage_requested(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo)
## Un'illusione attira i nemici dentro il raggio (active = false: è finita).
signal decoy_changed(active: bool, center: Vector2, radius: float)
## Lo scudo del domatore si è acceso o spento.
signal shield_changed(active: bool)
## Un gorgo trascina verso il centro i nemici dentro il raggio (active = false: è finito).
signal vortex_changed(active: bool, center: Vector2, radius: float, pull_speed: float)
## Il domatore recupera una quota dei suoi HP massimi (0.15 = 15%).
signal tamer_heal_requested(fraction: float)

## Il terreno ardente fa danno a scatti, ogni tanti secondi di gioco.
const BURN_TICK: float = 0.25
## Raggio dell'anello disegnato attorno al domatore mentre ha lo scudo.
const SHIELD_RING_RADIUS: float = 1.1
## Secondi reali per cui si vede a terra l'area di un attacco base.
const FLASH_SECONDS: float = 0.2
## Reazioni: per quanto si vede il lampo, quanti lampi al massimo per volta,
## quanto è grande quello delle reazioni senza area e quanto è larga la
## scossa a catena.
const REACTION_FLASH_SECONDS: float = 0.45
const MAX_REACTION_FLASHES: int = 12
const REACTION_MARK_RADIUS: float = 0.7
const CHAIN_WIDTH: float = 0.18

@onready var _shapes: MeshInstance3D = %Shapes

var _sim_speed: float = 1.0
var _tamer_pos: Vector2 = Vector2.ZERO
var _mesh: ImmediateMesh = ImmediateMesh.new()
var _pulse: float = 0.0

# A chi appartiene ogni tecnica (stesso ordine dell'elenco della squadra):
# serve per i tratti firma che cambiano il colpo.
var _owners: Array[MonsterData] = []

# Il tratto della Driade: quanto danno in più fanno le tecniche ai rallentati.
var _slowed_multiplier: float = 1.0
# Il tratto della Kitsune: quanto vale in più la prima tecnica di una raffica.
var _first_in_burst_multiplier: float = 1.0
# Vero da quando il Focus si chiude a quando parte la prima tecnica della coda.
var _burst_first_pending: bool = false
# La classe del domatore (vuota = nessun bonus di classe).
var _class: ClassData
# Specialista: elemento e lunghezza della serie in corso. Il sistema All-Out
# tiene lo stesso conto per la carica; qui serve per il danno.
var _series_type: TypeData
var _series_step: int = 0
# Stratega: quante tecniche sono già partite in questa raffica, e quanti
# mostri ha la squadra.
var _burst_count: int = 0
var _monster_count: int = 0

# Aree che restano a terra e fanno danno nel tempo (terreno ardente, rovi,
# scia della lumaca). Ogni voce: [a, b, misura, colpo di uno scatto, secondi
# rimasti, secondi dall'ultimo scatto, tipo, forma, secondi fra due scatti].
var _burns: Array = []
# Lampi degli attacchi base ad area. Ogni voce: [forma, a, b, misura, colore,
# secondi reali rimasti].
var _flashes: Array = []
var _decoy_left: float = 0.0
var _decoy_center: Vector2 = Vector2.ZERO
var _decoy_radius: float = 0.0
var _decoy_color: Color = Color.WHITE
var _shield_left: float = 0.0
var _shield_color: Color = Color.WHITE
var _vortex_left: float = 0.0
var _vortex_center: Vector2 = Vector2.ZERO
var _vortex_radius: float = 0.0
var _vortex_color: Color = Color.WHITE


func _ready() -> void:
	_shapes.mesh = _mesh


func _process(delta: float) -> void:
	var sim_delta: float = delta * _sim_speed
	_pulse += delta
	_update_burns(sim_delta)
	var k: int = 0
	while k < _flashes.size():
		_flashes[k][5] -= delta
		if _flashes[k][5] <= 0.0:
			_flashes.remove_at(k)
		else:
			k += 1
	if _decoy_left > 0.0:
		_decoy_left -= sim_delta
		if _decoy_left <= 0.0:
			decoy_changed.emit(false, _decoy_center, _decoy_radius)
	if _shield_left > 0.0:
		_shield_left -= sim_delta
		if _shield_left <= 0.0:
			shield_changed.emit(false)
	if _vortex_left > 0.0:
		_vortex_left -= sim_delta
		if _vortex_left <= 0.0:
			vortex_changed.emit(false, _vortex_center, _vortex_radius, 0.0)
	_draw()


## Da collegare al segnale technique_launched della squadra.
func on_technique_launched(slot: int, technique: TechniqueData, _origin: Vector2, a: Vector2, b: Vector2, from_queue: bool) -> void:
	var size: float = technique.radius
	match technique.shape:
		TechniqueData.Shape.LINE:
			size = technique.width
		TechniqueData.Shape.CONE:
			size = technique.angle_degrees
	# La prima tecnica della raffica uscita dalla coda vale di più (Kitsune).
	var damage_scale: float = 1.0
	if from_queue and _burst_first_pending:
		_burst_first_pending = false
		damage_scale = _first_in_burst_multiplier
	if from_queue:
		_burst_count += 1
	if _class != null:
		match _class.kind:
			ClassData.Kind.SPECIALIST:
				# Ogni passo della serie dello stesso elemento vale danno in più.
				if technique.type == _series_type:
					_series_step = mini(_series_step + 1, _class.series_charge.size())
				else:
					_series_type = technique.type
					_series_step = 1
				damage_scale *= 1.0 + _class.series_damage_bonus_per_step * _series_step
			ClassData.Kind.STRATEGIST:
				# L'ultima tecnica di una raffica in cui lanciano tutti i mostri.
				if from_queue and _monster_count > 1 and _burst_count == _monster_count:
					damage_scale *= 1.0 + _class.burst_last_damage_bonus
	# Le tecniche possono mandare a terra chi è debole; gli attacchi base no.
	var attack: AttackInfo = AttackInfo.new(technique.damage * damage_scale, technique.type, true)
	# Solo il colpo di lancio fa scattare le reazioni (le copie usate per il
	# danno nel tempo non lo ereditano).
	attack.can_react = true
	attack.downed_multiplier = technique.downed_damage_multiplier
	attack.slowed_multiplier = _slowed_multiplier
	if slot < _owners.size():
		attack.knockdown_focus_multiplier = _owners[slot].knockdown_focus_multiplier
	# Stati che restano addosso ai nemici colpiti (anche le aree a terra li
	# portano a ogni scatto, perché le loro copie li ereditano).
	attack.burn_damage_per_second = technique.burn_damage_per_second * damage_scale
	attack.burn_seconds = technique.burn_seconds
	attack.bleed_damage_per_second = technique.bleed_damage_per_second * damage_scale
	attack.bleed_seconds = technique.bleed_seconds
	attack.terror_seconds = technique.terror_seconds
	match technique.effect:
		TechniqueData.Effect.DAMAGE, TechniqueData.Effect.DASH:
			area_damage_requested.emit(technique.shape, a, b, size, attack)
		TechniqueData.Effect.DAMAGE_AND_BURN:
			area_damage_requested.emit(technique.shape, a, b, size, attack)
			_burns.append([a, b, size, attack.with_damage(technique.damage_per_second * BURN_TICK * damage_scale), technique.duration, 0.0, technique.type, technique.shape, BURN_TICK])
		TechniqueData.Effect.STUN:
			attack.stun_seconds = technique.stun_seconds
			area_damage_requested.emit(technique.shape, a, b, size, attack)
		TechniqueData.Effect.KNOCKBACK:
			attack.knockback = technique.knockback_distance
			area_damage_requested.emit(technique.shape, a, b, size, attack)
		TechniqueData.Effect.HEAL_AND_SCALD:
			# Senza mira: cura il domatore e scotta chi gli sta attorno.
			tamer_heal_requested.emit(technique.heal_fraction)
			area_damage_requested.emit(TechniqueData.Shape.CIRCLE, _tamer_pos, _tamer_pos, technique.radius, attack)
			_flashes.append([TechniqueData.Shape.CIRCLE, _tamer_pos, _tamer_pos, technique.radius, technique.type.color, FLASH_SECONDS * 2.0])
		TechniqueData.Effect.PULL:
			# Il colpo iniziale non fa danno ma bagna e manda a terra chi è debole.
			area_damage_requested.emit(technique.shape, a, b, size, attack)
			_vortex_left = technique.duration
			_vortex_center = a
			_vortex_radius = technique.radius
			_vortex_color = technique.type.color
			vortex_changed.emit(true, a, technique.radius, technique.pull_speed)
		TechniqueData.Effect.ALLOUT_BOOST:
			# Inchino: riguarda solo la carica dell'All-Out, che ha il suo sistema.
			_flashes.append([TechniqueData.Shape.CIRCLE, _tamer_pos, _tamer_pos, SHIELD_RING_RADIUS, technique.type.color, FLASH_SECONDS * 2.0])
		TechniqueData.Effect.DECOY:
			_decoy_left = technique.duration
			_decoy_center = a
			_decoy_radius = technique.radius
			_decoy_color = technique.type.color
			decoy_changed.emit(true, a, technique.radius)
		TechniqueData.Effect.SHIELD:
			_shield_left = technique.duration
			_shield_color = technique.type.color
			shield_changed.emit(true)


## Da collegare al segnale base_area_attack_fired della squadra: un attacco
## base che colpisce subito un'area. Il colpo lo prepara la squadra.
func on_base_area_attack_fired(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo) -> void:
	area_damage_requested.emit(shape, a, b, size, attack)
	_flashes.append([shape, a, b, size, attack.attack_type.color, FLASH_SECONDS])


## Da collegare al segnale trail_dropped della squadra: un pezzo di scia
## (rovi della lumaca) resta a terra per seconds secondi di gioco e punge chi
## ci sta sopra ogni sting_seconds, con lo stesso meccanismo del terreno ardente.
func on_trail_dropped(a: Vector2, b: Vector2, width: float, attack: AttackInfo, sting_seconds: float, seconds: float) -> void:
	if sting_seconds <= 0.0:
		push_warning("Scia senza intervallo fra le punture: uso quello del terreno ardente.")
		sting_seconds = BURN_TICK
	_burns.append([a, b, width, attack, seconds, 0.0, attack.attack_type, TechniqueData.Shape.LINE, sting_seconds])


## Da collegare al segnale reactions_triggered dell'orda: mostra dove i nemici
## hanno reagito e fa la parte delle reazioni che non riguarda i nemici.
func on_reactions_triggered(reaction: ReactionData, positions: PackedVector2Array, links: PackedVector2Array) -> void:
	var color: Color = reaction.element_a.color.lerp(reaction.element_b.color, 0.5)
	var shown_radius: float = maxf(reaction.radius, REACTION_MARK_RADIUS)
	for k: int in mini(positions.size(), MAX_REACTION_FLASHES):
		_flashes.append([TechniqueData.Shape.CIRCLE, positions[k], positions[k], shown_radius, color, REACTION_FLASH_SECONDS])
	for k: int in range(0, links.size() - 1, 2):
		_flashes.append([TechniqueData.Shape.LINE, links[k], links[k + 1], CHAIN_WIDTH, color, REACTION_FLASH_SECONDS])
	if reaction.heal_fraction > 0.0:
		tamer_heal_requested.emit(reaction.heal_fraction * positions.size())
	if reaction.storm_seconds > 0.0 and not positions.is_empty():
		# Un'area sola, al centro dei nemici che hanno reagito.
		var center: Vector2 = Vector2.ZERO
		for point: Vector2 in positions:
			center += point
		center /= positions.size()
		_burns.append([center, center, reaction.storm_radius, AttackInfo.new(reaction.storm_damage_per_second * BURN_TICK, null, false), reaction.storm_seconds, 0.0, reaction.element_a, TechniqueData.Shape.CIRCLE, BURN_TICK])


## Da collegare al segnale techniques_ready della squadra.
func on_techniques_ready(_techniques: Array[TechniqueData], owners: Array[MonsterData], _owner_slots: PackedInt32Array) -> void:
	_owners = owners
	_slowed_multiplier = 1.0
	_first_in_burst_multiplier = 1.0
	var seen: Array[MonsterData] = []
	for owner_data: MonsterData in owners:
		if not seen.has(owner_data):
			seen.append(owner_data)
	_monster_count = seen.size()
	for owner_data: MonsterData in owners:
		_slowed_multiplier = maxf(_slowed_multiplier, 1.0 + owner_data.slowed_technique_damage_bonus)
		_first_in_burst_multiplier = maxf(_first_in_burst_multiplier, 1.0 + owner_data.first_in_burst_damage_bonus)


## Da collegare al segnale focus_changed del sistema Tempo: quando il Focus si
## chiude parte la raffica, e la sua prima tecnica è speciale.
func on_focus_changed(active: bool) -> void:
	_burst_first_pending = not active
	_burst_count = 0


## Da collegare al segnale class_chosen della schermata di scelta.
func on_class_chosen(tamer_class: ClassData) -> void:
	_class = tamer_class


## Da collegare al segnale sim_speed_changed del sistema Tempo.
func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## Da collegare al segnale position_changed del domatore.
func on_tamer_position_changed(tamer_position: Vector3) -> void:
	_tamer_pos = Vector2(tamer_position.x, tamer_position.z)


# Un'area a terra dura un certo tempo di gioco e colpisce a scatti regolari.
func _update_burns(sim_delta: float) -> void:
	var k: int = 0
	while k < _burns.size():
		var burn: Array = _burns[k]
		burn[4] -= sim_delta
		burn[5] += sim_delta
		while burn[5] >= burn[8]:
			burn[5] -= burn[8]
			area_damage_requested.emit(burn[7], burn[0], burn[1], burn[2], burn[3])
		if burn[4] <= 0.0:
			_burns.remove_at(k)
		else:
			k += 1


func _draw() -> void:
	_mesh.clear_surfaces()
	var wave: float = 0.5 + 0.5 * sin(_pulse * 8.0)
	for flash: Array in _flashes:
		var strength: float = flash[5] / FLASH_SECONDS
		var a: Vector2 = flash[1]
		var b: Vector2 = flash[2]
		if flash[0] == TechniqueData.Shape.CONE:
			GroundShapes.sector(_mesh, a, (b - a).normalized(), a.distance_to(b), flash[3], flash[4], 0.5 * strength, strength)
		elif flash[0] == TechniqueData.Shape.LINE:
			GroundShapes.strip(_mesh, a, b, flash[3], flash[4], 0.5 * strength, strength)
		else:
			GroundShapes.circle(_mesh, a, flash[3], flash[4], 0.45 * strength, strength)
	for burn: Array in _burns:
		if burn[7] == TechniqueData.Shape.LINE:
			GroundShapes.strip(_mesh, burn[0], burn[1], burn[2], (burn[6] as TypeData).color, 0.35 + 0.25 * wave, 1.0)
		else:
			GroundShapes.circle(_mesh, burn[0], burn[2], (burn[6] as TypeData).color, 0.3 + 0.2 * wave, 1.0)
	if _decoy_left > 0.0:
		GroundShapes.circle(_mesh, _decoy_center, _decoy_radius, _decoy_color, 0.12 + 0.1 * wave, 0.9)
		GroundShapes.circle(_mesh, _decoy_center, 0.5, _decoy_color, 0.8, 1.0)
	if _shield_left > 0.0:
		GroundShapes.circle(_mesh, _tamer_pos, SHIELD_RING_RADIUS, _shield_color, 0.25 + 0.2 * wave, 1.0)
	if _vortex_left > 0.0:
		# Cerchi che si stringono verso il centro.
		var shrink: float = 1.0 - fposmod(_pulse * 1.5, 1.0)
		GroundShapes.circle(_mesh, _vortex_center, _vortex_radius, _vortex_color, 0.15, 0.9)
		GroundShapes.ring(_mesh, _vortex_center, _vortex_radius * shrink, _vortex_color)
		GroundShapes.ring(_mesh, _vortex_center, _vortex_radius * fposmod(shrink + 0.5, 1.0), _vortex_color)
