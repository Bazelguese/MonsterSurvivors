class_name HordeLinks
extends Horde
## L'orda coi fili dei colpi legati (progetto del 2026-12-22, parti 2, 3 e 7).
## Chi è preso da una mossa della raffica resta legato; se la mossa dopo tocca
## un legato arriva a tutti, se tocca solo slegati la catena si spezza e
## riparte da loro. Il colpo lungo i fili passa dalla stessa funzione dei colpi
## veri: porta danno, debolezze, stati, spinte e reazioni.
## Con links_config vuoto è l'orda di sempre.

## Quanti sono legati adesso, quando cambia.
signal links_changed(count: int)
## Un colpo è corso lungo i fili: quanti ne ha presi in tutto, e dove. Vale
## anche per un attacco base dopo una Chiusura.
signal links_hit(count: int, point: Vector2)
## La mossa ha preso solo slegati: la catena riparte da loro.
signal links_broken
## Detonatore: dove scoppiano i legati.
signal links_burst(points: PackedVector2Array, radius: float, color: Color)
## Dove sono i legati: a ogni frame finché ce ne sono, poi una volta vuoto.
signal link_positions_changed(positions: PackedVector2Array)
## Come enemies_knocked_down, per chi cade lungo i fili.
signal linked_knocked_down(count: int)
## Linfa (quota della vita del domatore) e Raccolto (Focus).
signal link_heal_requested(fraction: float)
signal link_focus_requested(amount: float)

## I numeri dei colpi legati (vuoto = spenti).
@export var links_config: LinksConfig

# Il filo di ogni nemico: 0 = slegato, altrimenti il numero del giro in cui è
# stato legato. Un numero negativo aspetta un posto: preso da una mossa che
# forse spezza la catena, quando i legati sono già il massimo.
var _link: PackedInt32Array = PackedInt32Array()
var _link_order: int = 0
# 1 = sollevato da una reazione arrivata lungo i fili (Corrente ascensionale):
# quando ricade conta come una caduta lungo i fili.
var _lifted_along: PackedByteArray = PackedByteArray()
var _landed_along: int = 0
# Le mosse in volo e quelle già chiuse che possono ancora colpire, per tecnica.
var _shots: Dictionary[TechniqueData, LinkShot] = {}
# Secondi di gioco che restano ai fili, e se corrono anche gli attacchi base.
var _links_left: float = 0.0
var _closer_on: bool = false
var _focus_open: bool = false
# I fili di chi è morto fuori da un colpo (bruciatura): [dove, filo].
var _lost_threads: Array = []
# Il colpo che si sta contando (null = nessuno).
var _strike_now: Strike
var _told_count: int = 0
var _told_positions: bool = false


## Un colpo mentre colpisce. Un colpo può farne partire un altro: ognuno ha il
## suo conto.
class Strike extends RefCounted:
	var shot: LinkShot
	## Vale come colpo di lancio (vedi HordeLinks._launches).
	var launch: bool = false
	## Chi ha preso -> (segno, filo) che aveva prima del colpo.
	var struck: Dictionary[int, Vector2i] = {}
	var fell: bool = false
	## Sta correndo lungo i fili, solo su questi nemici.
	var running: bool = false
	var targets: Dictionary[int, bool] = {}
	## Come HordeLinks._lost_threads.
	var lost: Array = []
	## Le reazioni che rifanno l'area del colpo, una volta sola a fine colpo.
	var echoes: Dictionary = {}


func _ready() -> void:
	super()
	_link.resize(config.capacity)
	_lifted_along.resize(config.capacity)


func _m34_spawn(i: int) -> void:
	super(i)
	_link[i] = 0
	_lifted_along[i] = 0


func _m34_copy(i: int, from: int) -> void:
	super(i, from)
	_link[i] = _link[from]
	_lifted_along[i] = _lifted_along[from]


# --- Collegamenti -----------------------------------------------------------------

## Da collegare al segnale link_shot_started della squadra: una mossa della
## raffica sta per partire.
func on_link_shot_started(shot: LinkShot) -> void:
	if links_config == null:
		return
	# Le mosse prima si chiudono; chi non è ancora arrivato resta in volo.
	for before: LinkShot in _shots.values():
		if before.landed:
			_close(before)
	_links_left = shot.landing + links_config.grace_seconds
	_closer_on = false
	if shot.strikes:
		# Se colpisce subito il lancio non si aspetta: a vuoto può anche non
		# mandare nessun colpo (Crystal Shower).
		shot.landed = shot.landing <= 0.0
		shot.clock = _links_left
		_shots[shot.technique] = shot
	else:
		_close(shot)
	_report_count()


## Da collegare al segnale focus_changed del Tempo: nel Focus i fili aspettano.
func on_focus_changed_links(active: bool) -> void:
	_focus_open = active


# --- Il tempo dei fili ------------------------------------------------------------

func _update_enemies(sim_delta: float) -> void:
	if links_config == null:
		super(sim_delta)
		return
	for shot: LinkShot in _shots.values():
		if not shot.closed:
			shot.clock -= sim_delta
			if shot.clock <= 0.0:
				_close(shot)
	if _links_left > 0.0 and not _focus_open:
		_links_left -= sim_delta
	if _links_left <= 0.0:
		_end_threads()
	super(sim_delta)
	_pass_threads(_lost_threads, {})
	_report_count()
	if _told_count > 0 or _told_positions:
		_told_positions = _told_count > 0
		link_positions_changed.emit(_positions_of(_linked()))


# I fili finiscono; delle mosse chiuse non si aspetta più niente.
func _end_threads() -> void:
	_links_left = 0.0
	_closer_on = false
	_link.fill(0)
	_lost_threads.clear()
	for technique: TechniqueData in _shots.keys():
		if _shots[technique].closed:
			_shots.erase(technique)


func _report_count() -> void:
	var count: int = _linked().size() if _links_left > 0.0 else 0
	if count != _told_count:
		_told_count = count
		links_changed.emit(count)


# I legati vivi, solo quelli di prima della mossa con before = shot.mark.
func _linked(before: int = _link_order) -> PackedInt32Array:
	var linked: PackedInt32Array = PackedInt32Array()
	for i: int in _count:
		if _link[i] > 0 and _link[i] <= before and _hp[i] > 0.0:
			linked.append(i)
	return linked


func _positions_of(who: PackedInt32Array) -> PackedVector2Array:
	var positions: PackedVector2Array = PackedVector2Array()
	for i: int in who:
		positions.append(_pos[i])
	return positions


# --- I colpi ----------------------------------------------------------------------

func on_area_damage_requested(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo) -> void:
	if not _counts(attack):
		super(shape, a, b, size, attack)
		return
	var outer: Strike = _begin(attack)
	super(shape, a, b, size, attack)
	var center: Vector2 = a if shape == TechniqueData.Shape.CIRCLE else (a + b) * 0.5
	_after_strike(shape, a, b, size, attack, center)
	var echoes: Dictionary = _strike_now.echoes
	_end(outer)
	# Vampata e Risacca partono a fili già corsi.
	if not echoes.is_empty():
		super._echo_reactions(echoes, shape, a, b, size, attack)


func hit_first_enemy(center: Vector2, radius: float, attack: AttackInfo) -> bool:
	if not _counts(attack):
		return super(center, radius, attack)
	var outer: Strike = _begin(attack)
	var hit: bool = super(center, radius, attack)
	if hit:
		_after_strike(TechniqueData.Shape.CIRCLE, center, center, radius, attack, center)
	_end(outer)
	return hit


# L'All-Out non lega e non spezza, ma i fili di chi muore passano.
func on_screen_damage_requested(attack: AttackInfo) -> void:
	if not _counts(attack):
		super(attack)
		return
	var outer: Strike = _begin(attack)
	super(attack)
	_end(outer)


# Se il colpo va contato: ci sono fili, o è di una mossa della raffica.
func _counts(attack: AttackInfo) -> bool:
	return links_config != null and (_links_left > 0.0 or _strike_now != null or _shot_of(attack) != null)


func _shot_of(attack: AttackInfo) -> LinkShot:
	return _shots.get(attack.technique) if attack.technique != null else null


# Se il colpo può aprire la mossa shot, correre o spezzare la catena: è quello
# di lancio, che fa reagire. Il fuoco a terra, magari di un lancio prima della
# stessa mossa, e i colpi dopo il primo legano soltanto; ma se il lancio è già
# arrivato a vuoto, il primo di loro che prende qualcuno vale come il lancio.
# Fanno eccezione le mosse che anche al lancio colpiscono senza far reagire:
# quelle che non lasciano il segno (Third Eye, Hot Spring) e i ventagli, dove
# reagisce solo il primo nemico della prima foglia (Thorn Volley, Frond Fan).
func _launches(shot: LinkShot, attack: AttackInfo) -> bool:
	return attack.can_react or (shot.landed and not shot.hit) or not shot.technique.leaves_mark or shot.technique.effect == TechniqueData.Effect.LEAF_FAN


# Comincia a contare un colpo. Risponde quello in corso, da ridare a _end.
func _begin(attack: AttackInfo) -> Strike:
	var outer: Strike = _strike_now
	_strike_now = Strike.new()
	_strike_now.shot = _shot_of(attack)
	var shot: LinkShot = _strike_now.shot
	_strike_now.launch = shot != null and _launches(shot, attack)
	if shot != null and not shot.hit and not shot.closed:
		shot.mark = _link_order
	return outer


func _end(outer: Strike) -> void:
	_pass_threads(_strike_now.lost, _strike_now.struck)
	_strike_now = outer
	_report_count()


func _strike(i: int, attack: AttackInfo, attack_bit: int, deals_damage: bool) -> bool:
	if _strike_now != null and not _strike_now.struck.has(i):
		_strike_now.struck[i] = Vector2i(_mark[i], _link[i])
	return super(i, attack, attack_bit, deals_damage)


func _apply_damage(i: int, damage: float, attack_bit: int, can_knock_down: bool, downed_multiplier: float, staggers: bool) -> bool:
	if _strike_now == null:
		return super(i, damage, attack_bit, can_knock_down, downed_multiplier, staggers)
	# I salti della catena e l'All-Out (le reazioni e le scariche no): non fanno
	# reagire, quindi il segno non conta.
	if _hit_cause == KILL_HIT and not _strike_now.struck.has(i):
		_strike_now.struck[i] = Vector2i(0, _link[i])
	# Lungo i fili un élite prende il danno ma non le tacche di Squilibrio.
	var counts: bool = staggers and not (_strike_now.running and _elite_id[i] >= 0)
	var standing: bool = _state[i] != STATE_DOWNED
	var knocked: bool = super(i, damage, attack_bit, can_knock_down, downed_multiplier, counts)
	if knocked or (standing and _hp[i] > 0.0 and _state[i] == STATE_DOWNED):
		_strike_now.fell = true
	return knocked


func _inside_area(i: int, shape: TechniqueData.Shape, a: Vector2, direction: Vector2, length: float, size: float, half_angle: float) -> bool:
	if _strike_now != null and _strike_now.running:
		return _strike_now.targets.has(i)
	return super(i, shape, a, direction, length, size, half_angle)


func _echo_reactions(reacting: Dictionary, shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo) -> void:
	if _strike_now == null:
		super(reacting, shape, a, b, size, attack)
	else:
		_strike_now.echoes.merge(reacting)


func _count_kill(i: int) -> void:
	if _link[i] != 0:
		# Gli élite non passano il filo.
		if _elite_id[i] < 0:
			(_lost_threads if _strike_now == null else _strike_now.lost).append([_pos[i], _link[i]])
		_link[i] = 0
	# Prima che la mossa arrivi, i morti sono di un suo lancio precedente.
	if _strike_now != null and _strike_now.shot != null and (_strike_now.launch or _strike_now.shot.hit):
		_strike_now.shot.kills += 1
	super(i)


# --- Dopo il colpo ----------------------------------------------------------------

func _after_strike(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo, center: Vector2) -> void:
	var strike: Strike = _strike_now
	var shot: LinkShot = strike.shot
	if shot == null:
		if _closer_on and attack.technique == null and attack.source >= 0:
			_run_base(shape, a, b, size, attack, center)
		return
	var direct: Dictionary[int, Vector2i] = strike.struck.duplicate()
	if shot.closed or not strike.launch:
		# In ritardo, o non è il colpo di lancio: lega soltanto, a fili accesi.
		if _links_left > 0.0:
			_pass_threads(strike.lost, strike.struck)
			_bind(direct, center, false)
		return
	shot.landed = true
	var prior: PackedInt32Array = _linked(shot.mark)
	var touched: bool = shot.has(MoveCharacterData.Id.HOOK) and not shot.ran and not prior.is_empty()
	if direct.is_empty() and not touched:
		return
	for i: int in direct:
		touched = touched or (direct[i].y > 0 and direct[i].y <= shot.mark)
	if not shot.hit:
		shot.hit = true
		shot.attack = attack
		shot.clock = links_config.settle_seconds
		_links_left = maxf(_links_left, links_config.grace_seconds)
	shot.add_piece(center)
	if touched and not shot.ran:
		shot.ran = true
		var others: PackedInt32Array = _without(prior, direct)
		if shot.has(MoveCharacterData.Id.FUSE):
			_light_fuse(direct, others, attack)
		_run(others, shape, a, b, size, attack)
		if shot.double_hit:
			_run(prior, shape, a, b, size, attack)
		links_hit.emit(strike.struck.size(), center)
	if shot.has(MoveCharacterData.Id.ANCHOR):
		for i: int in strike.struck:
			if _hp[i] > 0.0 and _elite_id[i] < 0:
				_pin_left[i] = maxf(_pin_left[i], links_config.anchor_seconds)
	_pass_threads(strike.lost, strike.struck)
	_bind(direct, center, not shot.ran)
	shot.fell = shot.fell or strike.fell
	if shot.fell and shot.has(MoveCharacterData.Id.DOMINO):
		_topple_linked(shot)


# Chiusura: un attacco base che tocca un legato arriva a tutti.
func _run_base(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo, center: Vector2) -> void:
	var struck: Dictionary[int, Vector2i] = _strike_now.struck
	if not struck.values().any(func(before: Vector2i) -> bool: return before.y > 0):
		return
	var others: PackedInt32Array = _without(_linked(), struck)
	if others.is_empty():
		return
	_run(others, shape, a, b, size, attack)
	links_hit.emit(struck.size(), center)


func _without(who: PackedInt32Array, struck: Dictionary[int, Vector2i]) -> PackedInt32Array:
	var rest: PackedInt32Array = PackedInt32Array()
	for i: int in who:
		if not struck.has(i):
			rest.append(i)
	return rest


# Lo stesso colpo lungo i fili, su who. L'area resta quella vera: la spinta va
# nel verso del colpo.
func _run(who: PackedInt32Array, shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo) -> void:
	if who.is_empty():
		return
	var along: AttackInfo = attack.with_damage(attack.damage)
	# Quello che with_damage non copia. Il buco dell'anello (inner_radius) no.
	along.can_react = attack.can_react
	along.burn_grows = attack.burn_grows
	along.burn_growth_steps = attack.burn_growth_steps
	along.counts_struck = attack.counts_struck
	along.max_hp_share = attack.max_hp_share
	along.elite_max_hp_share = attack.elite_max_hp_share
	# Prende proprio loro: niente scelta del bersaglio, salti o punta.
	along.single_target = false
	along.second_target = 0.0
	along.weakest_target = false
	along.chain_jumps = 0
	along.tip_multiplier = 1.0
	for i: int in who:
		_strike_now.targets[i] = true
	_strike_now.running = true
	super.on_area_damage_requested(shape, a, b, size, along)
	_strike_now.running = false
	_strike_now.targets.clear()


# --- Legare -----------------------------------------------------------------------

# Lega chi è stato preso (direct), i più vicini al centro per primi, fino al
# massimo; con Filo lungo anche i loro vicini. Chi è morto per il colpo che lo
# legava passa il suo filo. Con waits (la mossa può ancora spezzare la catena)
# chi non ci sta aspetta un posto.
func _bind(direct: Dictionary[int, Vector2i], center: Vector2, waits: bool) -> void:
	var shot: LinkShot = _strike_now.shot
	_link_order += 1
	var fresh: Array = []
	var dead: Array = []
	for i: int in direct:
		if _hp[i] > 0.0:
			if _link[i] == 0:
				fresh.append([_pos[i].distance_squared_to(center), i])
		elif direct[i].y == 0 and _elite_id[i] < 0:
			dead.append([_pos[i].distance_squared_to(center), i])
	if shot.has_gem(MoveGemData.Id.LONG_THREAD):
		for i: int in _free_enemies(direct):
			for j: int in direct:
				if _pos[i].distance_to(_pos[j]) <= links_config.wide_radius + _radius[i]:
					fresh.append([_pos[i].distance_squared_to(center), i])
					break
	fresh.sort()
	dead.sort()
	var room: int = links_config.max_links - _linked().size()
	for item: Array in fresh:
		if room <= 0 and not waits:
			return
		_link[item[1]] = _link_order if room > 0 else -_link_order
		room -= 1
	if dead.is_empty():
		return
	var free: PackedInt32Array = _free_enemies(_strike_now.struck)
	for item: Array in dead:
		if room <= 0 and not waits:
			return
		if _give_thread(_pos[item[1]], _link_order if room > 0 else -_link_order, free):
			room -= 1


# I nemici vivi e slegati che il colpo non ha preso.
func _free_enemies(struck: Dictionary[int, Vector2i]) -> PackedInt32Array:
	var free: PackedInt32Array = PackedInt32Array()
	for i: int in _count:
		if _hp[i] > 0.0 and _link[i] == 0 and not struck.has(i):
			free.append(i)
	return free


# I fili di chi è morto passano ai più vicini che il colpo non ha preso, se nel
# frattempo un altro colpo non ha occupato il posto.
func _pass_threads(lost: Array, struck: Dictionary[int, Vector2i]) -> void:
	if lost.is_empty():
		return
	var free: PackedInt32Array = _free_enemies(struck)
	var room: int = links_config.max_links - _linked().size()
	for item: Array in lost:
		var waiting: bool = item[1] < 0
		if (waiting or room > 0) and _give_thread(item[0], item[1], free) and not waiting:
			room -= 1
	lost.clear()


# Dà il filo link al più vicino a from fra free, entro heir_radius, e lo toglie
# da free. Risponde false se non c'è nessuno.
func _give_thread(from: Vector2, link: int, free: PackedInt32Array) -> bool:
	var best: int = -1
	var best_distance: float = links_config.heir_radius
	for k: int in free.size():
		var distance: float = _pos[free[k]].distance_to(from)
		if distance <= best_distance:
			best = k
			best_distance = distance
	if best == -1:
		return false
	_link[free[best]] = link
	free.remove_at(best)
	return true


# --- I caratteri che agiscono sul colpo ---------------------------------------------

# Miccia: se il colpo fa reagire un nemico, i legati lontani prendono il segno
# che aveva lui, così reagiscono anche loro.
func _light_fuse(direct: Dictionary[int, Vector2i], others: PackedInt32Array, attack: AttackInfo) -> void:
	var mark: int = _type_index.get(attack.attack_type, 0) if attack.leaves_mark else 0
	if not attack.can_react or mark == 0:
		return
	var marks: Array = direct.values().map(func(before: Vector2i) -> int: return before.x)
	for i: int in others:
		marks.append(_mark[i])
	for old: int in marks:
		if old != 0 and _reaction_of[old * ELEMENT_SLOTS + mark] != -1:
			for i: int in others:
				_set_mark(i, old)
			return


# Domino: a terra tutti i legati (gli élite no), senza annunciare le cadute.
# Se la mossa finora ha preso solo slegati, valgono solo quelli legati da lei.
func _topple_linked(shot: LinkShot) -> void:
	for i: int in _count:
		if _link[i] == 0 or _hp[i] <= 0.0 or _elite_id[i] >= 0 or _state[i] == STATE_DOWNED:
			continue
		if not shot.ran and absi(_link[i]) <= shot.mark:
			continue
		_state[i] = STATE_DOWNED
		_down_left[i] = _knockdown_seconds
		_down_age[i] = 0.0
		_rise_left[i] = 0.0
		_fall_right[i] = 1 if _pos[i].x >= _tamer_pos.x else 0
		_write_look(i)


# --- La mossa si chiude -------------------------------------------------------------

# Qui si decide se la catena è spezzata, e agiscono gli altri caratteri. Una
# mossa a vuoto non fa niente; chi non colpisce agisce sui legati che ci sono.
func _close(shot: LinkShot) -> void:
	if shot.closed:
		return
	shot.closed = true
	if shot.strikes and not shot.hit:
		return
	if shot.strikes:
		_settle_chain(shot)
	else:
		shot.center = shot.point
	var linked: PackedInt32Array = _linked()
	if shot.has(MoveCharacterData.Id.PIVOT):
		for i: int in linked:
			if _elite_id[i] < 0:
				_knock[i] = ((shot.center - _pos[i]) * links_config.pull_share).limit_length(links_config.pull_max)
	if shot.has(MoveCharacterData.Id.SAP) and not linked.is_empty():
		link_heal_requested.emit(minf(links_config.sap_per_enemy * linked.size(), links_config.sap_max))
	if shot.has(MoveCharacterData.Id.CLOSER):
		_links_left = links_config.close_seconds
		_closer_on = true
	if shot.strikes:
		if shot.has(MoveCharacterData.Id.BLASTER):
			_blast(shot, linked)
		if shot.has(MoveCharacterData.Id.HARVEST) and shot.kills > 0:
			link_focus_requested.emit(minf(links_config.harvest_focus * shot.kills, links_config.harvest_max))
	# Prestito: il prezzo si paga anche con una mossa che non colpisce.
	if shot.has_gem(MoveGemData.Id.LOAN):
		_end_threads()
	_report_count()


# Ha preso solo slegati: i fili di prima cadono e restano i suoi. Poi i posti
# liberi vanno a chi aspettava, i più vicini per primi.
func _settle_chain(shot: LinkShot) -> void:
	var prior: PackedInt32Array = _linked(shot.mark)
	var broken: bool = not shot.ran and not prior.is_empty()
	if broken:
		for i: int in prior:
			_link[i] = 0
	var waiting: Array = []
	for i: int in _count:
		if _link[i] < 0:
			waiting.append([_pos[i].distance_squared_to(shot.center), i])
	waiting.sort()
	var room: int = links_config.max_links - _linked().size()
	for k: int in waiting.size():
		var i: int = waiting[k][1]
		_link[i] = -_link[i] if k < room else 0
	if broken:
		links_broken.emit()


# Detonatore: i fili finiscono e ogni legato scoppia. Gli scoppi non legano.
func _blast(shot: LinkShot, linked: PackedInt32Array) -> void:
	_end_threads()
	if linked.is_empty():
		return
	var points: PackedVector2Array = _positions_of(linked)
	var blast: AttackInfo = AttackInfo.new(shot.attack.damage * links_config.burst_damage, shot.attack.attack_type, false)
	blast.source = shot.attack.source
	blast.technique = shot.technique
	var outer: Strike = _strike_now
	_strike_now = Strike.new()
	_strike_now.shot = shot  # chi muore conta per Raccolto
	for point: Vector2 in points:
		super.on_area_damage_requested(TechniqueData.Shape.CIRCLE, point, point, links_config.burst_radius, blast)
	_strike_now = outer
	links_burst.emit(points, links_config.burst_radius, blast.attack_type.color if blast.attack_type != null else Color.WHITE)


# --- Le cadute lungo i fili -----------------------------------------------------------

func _report_knockdowns(count: int) -> void:
	# _landed_along: chi ricade adesso dopo essere stato sollevato lungo i fili.
	var along: int = count if _strike_now != null and _strike_now.running else mini(_landed_along, count)
	_landed_along = 0
	if along > 0:
		linked_knocked_down.emit(along)
	if count > along:
		super(count - along)


func _m33a_apply_to(i: int, reaction: ReactionData) -> void:
	var was_lifted: bool = _lift_left[i] > 0.0
	super(i, reaction)
	if _lift_left[i] > 0.0 and not was_lifted:
		_lifted_along[i] = 1 if _strike_now != null and _strike_now.running else 0


func _land(i: int) -> void:
	if _lifted_along[i] == 1:
		_lifted_along[i] = 0
		if _elite_id[i] >= 0:
			_write_look(i)
			return  # niente tacca di Squilibrio
		if _hp[i] > 0.0:
			_landed_along += 1
	super(i)
