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
## Risposta all'anteprima del Focus (on_link_preview_requested), una voce per
## mossa: quanti nemici prenderà in tutto (0 se non colpisce), cosa fa alla
## catena (LinkRules.Chain; BREAKS = la spezza), di quanto cresce. linked: dove
## sono i nemici che resteranno legati alla fine.
signal link_preview_changed(reach: PackedInt32Array, broken: PackedByteArray, scales: PackedFloat32Array, linked: PackedVector2Array)

## Nell'anteprima, il passo di una spinta contro un ostacolo: quello di un fotogramma.
const SHOVE_PIECE: float = KNOCKBACK_SPEED / 60.0

## I numeri dei colpi legati (vuoto = spenti).
@export var links_config: LinksConfig

# Il filo di ogni nemico: 0 = slegato, altrimenti il numero del giro in cui è
# stato legato. Un numero negativo aspetta un posto: preso da una mossa che
# forse spezza la catena, quando i legati sono già il massimo.
## Nella previsione: chi avrà già uno stato addosso per le mosse prima della coda
## (Forked Lightning ci salta gratis).
var _will_have_state: Dictionary[int, bool] = {}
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
	## Un legato è morto: i legati vanno ricontati.
	var unlinked: bool = false
	## Le reazioni che rifanno l'area del colpo, una volta sola a fine colpo.
	var echoes: Dictionary = {}


func _ready() -> void:
	super()
	_link.resize(config.capacity + HordePrey.MOST)
	_lifted_along.resize(config.capacity + HordePrey.MOST)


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
	var linked: PackedInt32Array = _report_count()
	if _told_count > 0 or _told_positions:
		_told_positions = _told_count > 0
		link_positions_changed.emit(_positions_of(linked))


# I fili finiscono; delle mosse chiuse non si aspetta più niente.
func _end_threads() -> void:
	_links_left = 0.0
	_closer_on = false
	_link.fill(0)
	_lost_threads.clear()
	for technique: TechniqueData in _shots.keys():
		if _shots[technique].closed:
			_shots.erase(technique)


# Dice quanti sono i legati, se è cambiato. Risponde chi sono.
func _report_count() -> PackedInt32Array:
	var linked: PackedInt32Array = _linked() if _links_left > 0.0 else PackedInt32Array()
	if linked.size() != _told_count:
		_told_count = linked.size()
		links_changed.emit(_told_count)
	return linked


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
	var center: Vector2 = a if shape == TechniqueData.Shape.CIRCLE else a.lerp(b, LaunchForecast.AIMED_SHARE)
	_after_strike(shape, a, b, size, attack, center)
	var echoes: Dictionary = _strike_now.echoes
	_end(outer)
	# Vampata e Risacca partono a fili già corsi.
	if not echoes.is_empty():
		super._echo_reactions(echoes, shape, a, b, size, attack)


# Hoist: lega solo chi viene lanciato, un attimo prima che voli.
func on_hurl_wanted(technique: TechniqueData, source: int, a: Vector2, to: Vector2) -> void:
	var grip: AttackInfo = AttackInfo.new(0.0, technique.type, false)
	grip.technique = technique
	grip.source = source
	grip.leaves_mark = false
	var i: int = _crowd.biggest(a, technique.radius)
	if i >= 0 and _counts(grip):
		var outer: Strike = _begin(grip)
		_strike_now.struck[i] = Vector2i(_mark[i], _link[i])
		_after_strike(TechniqueData.Shape.CIRCLE, _pos[i], _pos[i], technique.radius, grip, _pos[i])
		_end(outer)
	super(technique, source, a, to)


func hit_first_enemy(center: Vector2, radius: float, attack: AttackInfo) -> bool:
	if not _counts(attack):
		return super(center, radius, attack)
	var outer: Strike = _begin(attack)
	var hit: bool = super(center, radius, attack)
	if hit:
		_after_strike(TechniqueData.Shape.CIRCLE, center, center, radius, attack, center)
	_end(outer)
	return hit


# I colpi cambiati dai frutti passano sopra a tanti nemici: quando toccano un legato arrivano a
# tutti una volta sola, e chi l'ha preso lungo i fili non lo riprende dal colpo stesso.
func on_shot_moved(at: Vector2, radius: float, hollow: float, attack: AttackInfo) -> void:
	if not _counts(attack):
		super(at, radius, hollow, attack)
		return
	var outer: Strike = _begin(attack)
	super(at, radius, hollow, attack)
	if attack.trace.runs and _closer_on and not _strike_now.struck.is_empty():
		_after_strike(TechniqueData.Shape.CIRCLE, at, at, radius, attack, at)
		for i: int in _strike_now.struck:
			attack.trace.touched[_uid[i]] = true
	_end(outer)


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
# reagisce solo il primo nemico della prima foglia (Thorn Volley, Frond Fan; le
# foglie prendono un nemico alla volta, i rovi che lasciano no).
func _launches(shot: LinkShot, attack: AttackInfo) -> bool:
	return attack.can_react or attack.ends_line or (shot.landed and not shot.hit) or (not shot.technique.leaves_mark and shot.technique.strikes_at_launch()) or (shot.technique.effect == TechniqueData.Effect.LEAF_FAN and attack.single_target)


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
	# Riguardare tutta l'orda costa: solo se i legati possono essere cambiati.
	var changed: bool = _strike_now.shot != null or _strike_now.unlinked
	_strike_now = outer
	if changed:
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
		if _strike_now != null:
			_strike_now.unlinked = true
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
	_pin_struck(shot, strike)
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
	along.focus_back = attack.focus_back
	along.fallen_feed = attack.fallen_feed
	along.reap = attack.reap
	along.twist = attack.twist
	along.tugs_to = Vector2.INF  # tira solo chi ha morso
	# Doomlight lungo i fili accende e basta: il presagio qui non serve.
	along.omen = attack.omen if attack.omen != null and not attack.omen.fulfils else null
	along.eats_burn = attack.eats_burn
	along.drinks_burn = attack.drinks_burn
	along.eats_state = attack.eats_state
	along.burn_head_start = attack.burn_head_start
	# Un attacco base resta un colpo solo per chi li conta (Ardore, Battito).
	along.counts_struck = attack.counts_struck and attack.technique != null
	along.max_hp_share = attack.max_hp_share
	along.elite_max_hp_share = attack.elite_max_hp_share
	along.life_share_corrupted = attack.life_share_corrupted
	# Prende proprio loro: niente scelta del bersaglio, salti o punta.
	along.single_target = false
	along.second_target = 0.0
	along.weakest_target = false
	along.chain_jumps = 0
	along.center_bonus = 0.0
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

# Ancora: inchioda chi ha preso (gli élite no).
func _pin_struck(shot: LinkShot, strike: Strike) -> void:
	if shot.has(MoveCharacterData.Id.ANCHOR):
		for i: int in strike.struck:
			if _hp[i] > 0.0 and _elite_id[i] < 0:
				_pin_left[i] = maxf(_pin_left[i], links_config.anchor_seconds)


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
	if _went_wide(shot):
		return
	if _settle_chain(shot):
		links_broken.emit()
	var linked: PackedInt32Array = _linked()
	_pull_linked(shot, linked)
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


# La mossa colpisce ma non ha preso nessuno: non fa niente.
func _went_wide(shot: LinkShot) -> bool:
	return shot.strikes and not shot.hit


# Perno: dà ai legati la spinta verso il centro (gli élite e chi è inchiodato no).
func _pull_linked(shot: LinkShot, linked: PackedInt32Array) -> void:
	if shot.has(MoveCharacterData.Id.PIVOT):
		for i: int in linked:
			if _elite_id[i] < 0 and _pin_left[i] <= 0.0:
				_knock[i] = _pull_to(shot.center, i)


# Perno: la strada che il legato i fa verso il centro.
func _pull_to(center: Vector2, i: int) -> Vector2:
	return ((center - _pos[i]) * links_config.pull_share).limit_length(links_config.pull_max)


# Se ha preso solo slegati i fili di prima cadono e restano i suoi (risponde
# true: catena spezzata). Poi i posti liberi vanno a chi aspettava, i più vicini
# per primi. Chi non colpisce non tocca la catena: il suo centro è il punto mirato.
func _settle_chain(shot: LinkShot) -> bool:
	if not shot.strikes:
		shot.center = shot.point
		return false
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
	return broken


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


# --- L'anteprima nel Focus --------------------------------------------------------------

## Da collegare al segnale link_preview_requested dei fili (LinkView): cosa
## farebbero queste mosse, una dopo l'altra, sui nemici come sono adesso. aims: due
## punti per mossa, quelli mirati (la misura la fa crescere qui LinkRules). È una
## stima: non prevede chi muore, chi si sposta (salvo Perno) e i colpi a caso.
## Gira con le regole vere (_bind, _settle_chain, _pull_linked) su una copia dei fili.
func on_link_preview_requested(moves: Array[TechniqueData], gems: Array[MoveGemData], aims: PackedVector2Array) -> void:
	if links_config == null:
		return
	var real_link: PackedInt32Array = _link
	var real_pos: PackedVector2Array = _pos
	var real_pins: PackedFloat32Array = _pin_left
	var real_knock: PackedVector2Array = _knock
	var real_order: int = _link_order
	var real_strike: Strike = _strike_now
	_link = real_link.duplicate()
	_pos = real_pos.duplicate()
	_pin_left = real_pins.duplicate()
	_knock = PackedVector2Array()
	_knock.resize(real_knock.size())
	var reach: PackedInt32Array = PackedInt32Array()
	var chain: PackedByteArray = PackedByteArray()
	var scales: PackedFloat32Array = PackedFloat32Array()
	var homes: Dictionary = {}  # dove sono arrivati i mostri che si spostano
	_will_have_state.clear()
	# Hot Air: i rimbalzi che arrivano quando la mossa dopo è già partita, e di chi sono.
	var later: Array[Array] = []
	var late_from: LinkShot = null
	# Slipstream porta via il domatore: le mosse dopo lo trovano dov'è arrivato.
	var real_tamer: Vector2 = _tamer_pos
	var carry: Array = []
	var carry_from: Vector2 = _tamer_pos
	var carry_age: float = 0.0
	for place: int in moves.size():
		var move: TechniqueData = moves[place]
		var forecast: LaunchForecast = move.forecast if move.forecast != null else LaunchForecast.new()
		var scale: float = LinkRules.scale_at(moves, gems, place, _linked().size(), links_config)
		var big: TechniqueData = forecast.grown(move, scale, links_config)
		var from: Vector2 = homes.get(forecast.monster, forecast.from)
		var a: Vector2 = aims[place * 2]
		var points: PackedVector2Array = LaunchForecast.launch_points(big, from, _tamer_pos, a, forecast.far_end(move, big, a, aims[place * 2 + 1]), self, _terrified)
		points = LaunchForecast.kept(big, from, points[0], points[1], map_shape, forecast.floats)
		homes[forecast.monster] = LaunchForecast.home_after(big, from, points[0], points[1])
		var shot: LinkShot = LinkShot.new()
		shot.active = LinkRules.active_at(moves, gems, place)
		shot.gem = gems[place]
		shot.strikes = move.strikes_at_launch()
		shot.last = place == moves.size() - 1
		# Come fa la Squadra al lancio vero: il punto mirato non è allargato.
		var aimed: PackedVector2Array = LaunchForecast.launch_points(move, from, _tamer_pos, a, aims[place * 2 + 1], self, _terrified)
		aimed = LaunchForecast.kept(move, from, aimed[0], aimed[1], map_shape, forecast.floats)
		shot.point = LaunchForecast.aimed_point(aimed)
		shot.landing = LaunchForecast.landing(move, from, aimed, self)
		_strike_now = Strike.new()
		_strike_now.shot = shot
		if shot.strikes:
			var room: float = links_config.grace_seconds if shot.last else maxf(forecast.interval, shot.wait_seconds(links_config))
			var rolls: Array[Array] = _rolls_of(big, forecast.monster, points[0], points[1])
			var strikes: Array[Array] = _would_flow(big, points[0], points[1], room) if big.flow_speed > 0.0 else _would_bounce(big, points[0], points[1], room) if big.effect == TechniqueData.Effect.BALLOON else _would_roll(rolls, room) if _travels(big) else _would_circle(big, room) if big.effect == TechniqueData.Effect.CIRCUIT else _would_strike(big, from, points[0], points[1], forecast.monster)
			for strike: Array in strikes:
				_rehearse(shot, strike[0], strike[1])
			_rehearse_late(later, late_from)
			later = []
			if big.effect == TechniqueData.Effect.BALLOON:
				# I rimbalzi dopo che la mossa si è chiusa: li prende lo stesso, ma legano soltanto.
				var hops: Array[Array] = _balloon.path(big, points[0], points[1])
				later = hops.slice(strikes.size())
				if not hops.is_empty():
					# Il mostro si ferma dove finiscono i rimbalzi: da lì parte la sua prossima mossa.
					homes[forecast.monster] = hops[-1][2]
				late_from = shot
			elif _travels(big):
				later = rolls.slice(strikes.size())
				late_from = shot
				if big.effect == TechniqueData.Effect.ROLL:
					homes[forecast.monster] = _scrapes.path_end
			elif big.effect == TechniqueData.Effect.CIRCUIT:
				# Il resto del giro, e chi sta dentro la figura: presi lo stesso, ma a fili già spenti.
				for i: int in _pearls.caught(big.circuit, big.width):
					later.append([i, 0.0, _pos[i]])
				late_from = shot
		if move.leaves_element_state and move.type != null and move.type.element_state != TypeData.ElementState.NONE:
			for i: int in _strike_now.struck:
				_will_have_state[i] = true
		var broken: bool = not _went_wide(shot) and _settle_chain(shot)
		var many: Dictionary = _strike_now.struck.duplicate()
		for hop: Array in later:
			many[hop[0]] = Vector2i.ZERO
		reach.append(many.size())
		chain.append(LinkRules.Chain.BREAKS if broken else (LinkRules.Chain.RUNS if shot.ran else LinkRules.Chain.STARTS))
		scales.append(scale)
		# Perno tira da quando la mossa si chiude: chi non colpisce subito, le altre
		# dopo un attimo. La prossima lo aspetta, al massimo landing_wait_max: con
		# un colpo lento può trovare i legati ancora in viaggio. Linfa e Chiusura non cambiano né i fili né i posti.
		var wait: float = maxf(forecast.interval, shot.wait_seconds(links_config))
		var left: float = maxf(wait - shot.landing - links_config.settle_seconds, 0.0) if shot.strikes else wait
		if big.takes_tamer(_tamer_pos, points[0], points[1]):
			carry = CombatSystem.carry_of(big, points[0], points[1], _tamer_pos)
			carry_from = _tamer_pos
			carry_age = 0.0
		if not carry.is_empty():
			carry_age += wait
			_tamer_pos = carry_from.lerp(carry[0], clampf((carry_age - carry[1]) / maxf(carry[2], 0.01), 0.0, 1.0))
		_rehearse_travel(wait - left)
		if _went_wide(shot):
			_rehearse_travel(left)
			continue
		_pull_linked(shot, _linked())
		_rehearse_travel(left)
		if (shot.strikes and shot.has(MoveCharacterData.Id.BLASTER)) or shot.has_gem(MoveGemData.Id.LOAN):
			_link.fill(0)
	_pos = real_pos
	_pin_left = real_pins
	_knock = real_knock
	var linked: PackedVector2Array = _positions_of(_linked())
	_link = real_link
	_link_order = real_order
	_strike_now = real_strike
	_tamer_pos = real_tamer
	link_preview_changed.emit(reach, chain, scales, linked)


# La strada che i tirati da Perno fanno in seconds secondi di gioco, come in
# _update_enemies: chi è inchiodato perde la spinta, e chi finisce contro un ostacolo si ferma lì.
func _rehearse_travel(seconds: float) -> void:
	if seconds <= 0.0:
		return
	var obstacles: MapShape = _obstacles()
	for i: int in _count:
		if _knock[i] == Vector2.ZERO:
			continue
		if _pin_left[i] > 0.0:
			_knock[i] = Vector2.ZERO
			continue
		var step: Vector2 = _knock[i].limit_length(KNOCKBACK_SPEED * seconds)
		if obstacles == null or _is_airborne(i):
			_pos[i] += step
			_knock[i] -= step
		else:
			_knock[i] = _knock[i] - step if _rehearse_shove(i, step, obstacles) else Vector2.ZERO


# La spinta `step` del nemico i su una mappa con gli ostacoli: falso se ne trova uno e finisce lì.
# Come in _update_enemies, il passo che lo tocca può scivolare, e chi lo sfiora appena va avanti.
func _rehearse_shove(i: int, step: Vector2, obstacles: MapShape) -> bool:
	var floats: bool = _floats(i) and _state[i] != STATE_DOWNED
	var direction: Vector2 = step.normalized()
	var left: float = step.length()
	while left > 0.0:
		var from: Vector2 = _pos[i]
		var to: Vector2 = from + direction * left
		_pos[i] = obstacles.reached(from, to, floats)
		if _pos[i] == to:
			return true
		left -= from.distance_to(_pos[i])
		var piece: float = minf(left, SHOVE_PIECE)
		left -= piece
		to = _pos[i] + direction * piece
		_pos[i] = obstacles.nearest_free(to, floats)
		if (to - _pos[i]).dot(direction) > MapShape.ON_LINE:
			return false
	return true


# I rimbalzi in ritardo di una mossa già chiusa: legano soltanto, come in _after_strike.
func _rehearse_late(hops: Array[Array], shot: LinkShot) -> void:
	if hops.is_empty():
		return
	var now: LinkShot = _strike_now.shot
	_strike_now.shot = shot
	for hop: Array in hops:
		var i: int = hop[0]
		_bind({i: Vector2i(_mark[i], _link[i])} as Dictionary[int, Vector2i], hop[2], false)
	_strike_now.shot = now


# Un colpo dell'anteprima: i conti di _after_strike, senza toccare i nemici.
func _rehearse(shot: LinkShot, who: PackedInt32Array, center: Vector2) -> void:
	if not shot.hit:
		shot.mark = _link_order
	var direct: Dictionary[int, Vector2i] = {}
	var touched: bool = shot.has(MoveCharacterData.Id.HOOK) and not shot.ran and not _linked(shot.mark).is_empty()
	for i: int in who:
		direct[i] = Vector2i(_mark[i], _link[i])
		_strike_now.struck[i] = direct[i]
		touched = touched or (_link[i] > 0 and _link[i] <= shot.mark)
	if direct.is_empty() and not touched:
		return
	shot.hit = true
	shot.add_piece(center)
	if touched and not shot.ran:
		shot.ran = true
		for i: int in _linked(shot.mark):
			if not _strike_now.struck.has(i):
				_strike_now.struck[i] = Vector2i(_mark[i], _link[i])
	_pin_struck(shot, _strike_now)
	_bind(direct, center, not shot.ran)


# Una colata (Lava Flow) scorre: la mossa si chiude settle_seconds dopo aver
# preso il primo, o quando parte la prossima. Risponde fin dove arriva per allora.
# Con la forma a ventaglio sono tre, ognuna dal suo punto: basta che una prenda qualcuno.
func _would_flow(move: TechniqueData, a: Vector2, b: Vector2, seconds: float) -> Array[Array]:
	var tick: float = CombatSystem.BURN_TICK
	var time: float = tick
	var lines: PackedVector2Array = move.line_pieces(a, b, move.width)
	while time < seconds and lines[0].distance_to(lines[1]) > move.flow_speed * time:
		var found: bool = false
		for strike: Array in _flowed(move, lines, time):
			found = found or not (strike[0] as PackedInt32Array).is_empty()
		if found:
			break
		time += tick
	return _flowed(move, lines, maxf(minf(time + links_config.settle_seconds, seconds), tick))


# Hot Air rimbalza: la mossa si chiude settle_seconds dopo aver preso il primo, o quando parte la
# prossima. Contano quelli presi per allora.
func _would_bounce(move: TechniqueData, a: Vector2, b: Vector2, seconds: float) -> Array[Array]:
	var strikes: Array[Array] = []
	var end: float = seconds
	for hop: Array in _balloon.path(move, a, b):
		if strikes.is_empty():
			# Finché non arriva addosso a qualcuno la mossa resta aperta, anche se la prossima è partita.
			end = maxf(minf((hop[1] as float) + links_config.settle_seconds, seconds), hop[1])
		if hop[1] > end:
			break
		strikes.append([_one(hop[0]), hop[2]])
	return strikes


# Come Full Circle: i tratti che la perla ha fatto quando la mossa si chiude, come sopra.
func _would_circle(move: TechniqueData, seconds: float) -> Array[Array]:
	var strikes: Array[Array] = []
	var end: float = seconds
	var found: bool = false
	for stretch: Array in HordePearl.legs(move.circuit, move.dash_speed):
		if stretch[0] > end:
			break
		var who: PackedInt32Array = _in_area(TechniqueData.Shape.LINE, stretch[1], stretch[2], move.width)
		if not who.is_empty() and not found:
			found = true
			end = maxf(minf(float(stretch[0]) + links_config.settle_seconds, seconds), stretch[0])
		strikes.append([who, (stretch[1] as Vector2).lerp(stretch[2], LaunchForecast.AIMED_SHARE)])
	return strikes


# Le mosse che prendono uno dopo l'altro chi trovano per strada: sassi, figli che tornano, la rotolata del chitone.
static func _travels(move: TechniqueData) -> bool:
	return move.effect in [TechniqueData.Effect.STONES, TechniqueData.Effect.CALL_HOME, TechniqueData.Effect.ROLL]


func _rolls_of(move: TechniqueData, monster: int, a: Vector2, b: Vector2) -> Array[Array]:
	match move.effect:
		TechniqueData.Effect.STONES:
			return _stones.path(monster, a)
		TechniqueData.Effect.CALL_HOME:
			return _kids.path(monster, a, move.radius)
		TechniqueData.Effect.ROLL:
			return _scrapes.path(a, b, move.width, move.dash_speed, move.bounces, move.roll_reach)
	return []


# Chi prendono quelle mosse prima di chiudersi (rolls = quello che dice _rolls_of).
func _would_roll(rolls: Array[Array], seconds: float) -> Array[Array]:
	var strikes: Array[Array] = []
	for hit: Array in rolls:
		if hit[1] > maxf(seconds, rolls[0][1]):
			break
		strikes.append([_one(hit[0]), hit[2]])
	return strikes


# Chi hanno sotto le colate dopo seconds secondi.
func _flowed(move: TechniqueData, lines: PackedVector2Array, seconds: float) -> Array[Array]:
	var strikes: Array[Array] = []
	for k: int in range(0, lines.size(), 2):
		var end: Vector2 = lines[k].move_toward(lines[k + 1], move.flow_speed * seconds)
		strikes.append([_in_area(TechniqueData.Shape.LINE, lines[k], end, move.width), lines[k].lerp(end, LaunchForecast.AIMED_SHARE)])
	return strikes


# I colpi di lancio della mossa (già cresciuta) da a a b, col mostro in from:
# [chi prende, centro] per ognuno, con le scelte di CombatSystem.
func _would_strike(move: TechniqueData, from: Vector2, a: Vector2, b: Vector2, monster: int = -1) -> Array[Array]:
	var strikes: Array[Array] = []
	var shape: TechniqueData.Shape = move.shape
	var size: float = move.radius
	match shape:
		TechniqueData.Shape.LINE:
			size = move.width
		TechniqueData.Shape.CONE:
			size = move.angle_degrees
		TechniqueData.Shape.NO_AIM:
			shape = TechniqueData.Shape.CIRCLE
	if move.fulfils_omens:
		# Doomlight: chi ha il presagio, dovunque sia.
		var seen: PackedInt32Array = PackedInt32Array()
		for i: int in _count:
			if _hp[i] > 0.0 and _omens.has(i):
				seen.append(i)
		return [[seen, a]]
	var circle: TechniqueData.Shape = TechniqueData.Shape.CIRCLE
	match move.effect:
		TechniqueData.Effect.LEAF_FAN:
			for end: Vector2 in CombatSystem.leaf_ends(move, a, b, size):
				var direction: Vector2 = (end - a).normalized()
				# Solo chi sta lungo la foglia: la strada si guarda a passi fitti, e
				# chiedere ogni volta a tutta l'orda costa.
				var near: PackedInt32Array = _along(a, end, move.hit_radius)
				CombatSystem.leaf_path(_nearest_among.bind(near), a, direction, a.distance_to(end), move, func(enemy: Vector2, _place: int) -> void:
					for i: int in near:
						if _pos[i] == enemy:
							strikes.append([_one(i), enemy])
							break)
			return strikes
		TechniqueData.Effect.STORM:
			return [[_wakes.reached(monster), from]]
		TechniqueData.Effect.CHAIN:
			return [[_chain_from(_single_target(a, size), move), a]]
		TechniqueData.Effect.PULL when move.grab_count > 0:
			var skip: float = 0.0
			for n: int in move.grab_count:
				var target: Vector2 = nearest_enemy_position(a, move.radius, skip)
				if not target.is_finite():
					break
				skip = a.distance_to(target) + CombatSystem.NEAREST_STEP
				strikes.append([_one(_single_target(target, CombatSystem.TRAP_GRAB_RADIUS)), target])
			return strikes
		TechniqueData.Effect.HEAL_AND_SCALD, TechniqueData.Effect.WARD:
			if move.stings_every > 0.0 and move.whirl_speed <= 0.0:
				# Last Laugh: al lancio punge solo il più vicino.
				var near: Vector2 = nearest_enemy_position(_tamer_pos, size)
				if not near.is_finite():
					return []
				return [[_one(_single_target(near, move.hit_radius)), near]]
			return [[_in_area(circle, _tamer_pos, _tamer_pos, size, size * move.ring_hole * (CombatSystem.BIG_IN_RING if move.whirl_speed > 0.0 else 1.0) if move.effect == TechniqueData.Effect.WARD else 0.0), _tamer_pos]]
		TechniqueData.Effect.KNOCKBACK when move.hurl_range > 0.0:
			# Hoist: solo chi viene lanciato.
			return [[_one(_crowd.biggest(a, move.radius)), a]]
		TechniqueData.Effect.SCATTER:
			var middle: Vector2 = from if move.picks in [TechniqueData.Picks.NEAR_CASTER, TechniqueData.Picks.DAZZLED, TechniqueData.Picks.BEARING] else _tamer_pos
			return [[PackedInt32Array(HordePicks.of(move).chosen(self, middle).keys()), middle]]
		TechniqueData.Effect.CRYSTAL_RAIN, TechniqueData.Effect.BOLT_RAIN:
			# Colpi a caso nel cerchio: si contano tutti quelli che ci sono dentro.
			var center: Vector2 = _tamer_pos if move.follows_tamer and move.effect == TechniqueData.Effect.BOLT_RAIN else a
			return [[_in_area(circle, center, center, size), center]]
	if move.ties > 0:
		return [[_ties.chosen(a, size, move.ties), a]]
	var pieces: PackedVector2Array = PackedVector2Array([a, b])
	if move.effect == TechniqueData.Effect.DAMAGE and shape == TechniqueData.Shape.LINE and move.tip_only:
		pieces[0] = a.lerp(b, 1.0 - clampf(move.tip_fraction, 0.0, 1.0))
	if move.effect == TechniqueData.Effect.DAMAGE or move.effect == TechniqueData.Effect.DAMAGE_AND_BURN:
		if shape == TechniqueData.Shape.LINE:
			pieces = move.line_pieces(pieces[0], b, size)
		elif move.shape == circle or (shape == circle and move.effect == TechniqueData.Effect.DAMAGE_AND_BURN):
			pieces.clear()
			for point: Vector2 in move.strike_points(from, a, size):
				pieces.append_array([point, point])
	if move.effect == TechniqueData.Effect.LEAP_AND_BURN and move.landing_ring > 0.0:
		size *= move.landing_ring
	var hole: float = 0.0
	if move.effect in [TechniqueData.Effect.DAMAGE_AND_BURN, TechniqueData.Effect.DASH_AND_BURN, TechniqueData.Effect.DASH_TO_TAMER]:
		hole = size * move.ring_hole
	if move.skewer > 0.0 and shape == TechniqueData.Shape.LINE:
		var way: Vector2 = (b - a).normalized()
		var stop: int = _first_elite(shape, a, way, a.distance_to(b), size)
		if stop != -1:
			pieces[1] = a + way * maxf((_pos[stop] - a).dot(way), 0.1)
	for k: int in range(0, pieces.size(), 2):
		var center: Vector2 = pieces[k] if shape == circle else pieces[k].lerp(pieces[k + 1], LaunchForecast.AIMED_SHARE)
		var single: bool = move.single_target or move.effect == TechniqueData.Effect.FLURRY
		strikes.append([_chosen_in(move, shape, pieces[k], pieces[k + 1], size) if single else _in_area(shape, pieces[k], pieces[k + 1], size, hole), center])
		if shape == TechniqueData.Shape.LINE and move.end_burst_damage > 0.0 and move.effect == TechniqueData.Effect.DAMAGE:
			# Lo scoppio in fondo alla linea.
			strikes.append([_in_area(circle, pieces[k + 1], pieces[k + 1], size * move.end_burst), pieces[k + 1]])
	return strikes


# Chi un mostro può mirare a meno di reach (e un filo) dalla strada da a a b.
func _along(a: Vector2, b: Vector2, reach: float) -> PackedInt32Array:
	var who: PackedInt32Array = PackedInt32Array()
	for i: int in _count:
		if _hp[i] <= 0.0 or (_m33a_on and _graft_left[i] > 0.0):
			continue
		if Geometry2D.get_closest_point_to_segment(_pos[i], a, b).distance_to(_pos[i]) <= reach + 0.01:
			who.append(i)
	return who


# Come nearest_enemy_position, ma guarda solo who.
func _nearest_among(point: Vector2, max_distance: float, min_distance: float, who: PackedInt32Array) -> Vector2:
	var best: Vector2 = NO_ENEMY
	var best_sq: float = max_distance * max_distance
	for i: int in who:
		var dist_sq: float = _pos[i].distance_squared_to(point)
		if dist_sq >= min_distance * min_distance and dist_sq < best_sq:
			best_sq = dist_sq
			best = _pos[i]
	return best


func _one(i: int) -> PackedInt32Array:
	return PackedInt32Array([i]) if i != -1 else PackedInt32Array()


# Tutti i vivi che toccano l'area; con hole il cerchio ha un buco di quel raggio.
func _in_area(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, hole: float = 0.0) -> PackedInt32Array:
	var who: PackedInt32Array = PackedInt32Array()
	var length: float = a.distance_to(b)
	if shape != TechniqueData.Shape.CIRCLE and length <= 0.0001:
		return who
	var direction: Vector2 = (b - a) / length if length > 0.0001 else Vector2.ZERO
	for i: int in _count:
		if _hp[i] > 0.0 and _inside_area(i, shape, a, direction, length, size, deg_to_rad(size) * 0.5):
			if hole <= 0.0 or shape != TechniqueData.Shape.CIRCLE or _pos[i].distance_to(a) - _radius[i] > hole:
				who.append(i)
	return who


# Il bersaglio di una mossa a un nemico solo, e il secondo se ce l'ha: le stesse
# scelte di on_area_damage_requested.
func _chosen_in(move: TechniqueData, shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float) -> PackedInt32Array:
	var length: float = a.distance_to(b)
	var circle: bool = shape == TechniqueData.Shape.CIRCLE
	if not circle and length <= 0.0001:
		return PackedInt32Array()
	var direction: Vector2 = (b - a) / length if length > 0.0001 else Vector2.ZERO
	var half_angle: float = deg_to_rad(size) * 0.5
	var state: TypeData.ElementState = move.type.element_state if move.strongest_state_target and move.type != null else TypeData.ElementState.NONE
	var first: int = _single_target(a, size) if circle else _single_in_shape(shape, a, direction, length, size, half_angle, -1, state)
	if move.weakest_target:
		first = _weakest_in_area(shape, a, direction, length, size, half_angle)
	var who: PackedInt32Array = _one(first)
	if first != -1 and move.second_target > 0.0:
		who.append_array(_one(_single_target(a, size, first) if circle else _single_in_shape(shape, a, direction, length, size, half_angle, first)))
	return who


# Il primo nemico e quelli su cui salta la catena.
func _chain_from(first: int, move: TechniqueData) -> PackedInt32Array:
	if first == -1:
		return PackedInt32Array()
	var touched: Dictionary = {first: true}
	for branch: int in (2 if move.chain_split else 1):
		var current: Vector2 = _pos[first]
		var jumps: int = move.chain_jumps
		var free: int = move.free_jumps
		while jumps > 0:
			var next: int = _next_in_chain(current, touched, move.chain_range * move.chain_range, move.chain_farthest)
			if next == -1:
				break
			if free > 0 and (_states_on(next) > 0 or _will_have_state.has(next)):
				free -= 1
			else:
				jumps -= 1
			touched[next] = true
			current = _pos[next]
	return PackedInt32Array(touched.keys())
