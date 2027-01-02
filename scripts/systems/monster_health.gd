class_name MonsterHealth
extends Node
## Sistema Vita dei mostri (DESIGN.md, I mostri, "Vita dei mostri"; piano
## della vita dei mostri, passo V2). Tiene la vita di ogni mostro della
## squadra, toglie il danno dei colpi di élite e boss (prima debolezza o
## resistenza, poi Difesa o Difesa magica), manda a terra (KO) chi arriva a
## zero e lo rialza: da solo dopo knockout_seconds, o prima se il domatore gli
## sta vicino. Fa tornare la vita a chi non viene colpito da un po', e la
## riempie a chi sale di livello, evolve o arriva col patto.
## Parla solo coi segnali: vita massima e difese le dice la Squadra
## (on_vitals_changed), i colpi arrivano da élite e boss (on_monster_struck).
## Tutto scorre in secondi di gioco (sim_speed). I nemici normali non
## colpiscono mai i mostri: qui non arriva niente da loro.

## La vita di un mostro è cambiata.
signal life_changed(monster: int, life: float, max_life: float)
## Un colpo ha tolto "amount" di vita. matchup: più di zero = debolezza,
## meno di zero = resistenza, zero = neutro (per le scritte e i suoni).
signal monster_damaged(monster: int, amount: float, matchup: int)
## Il mostro è andato a terra (KO).
signal monster_knocked_out(monster: int)
## Il mostro si è rialzato: by_tamer vero se l'ha rialzato il domatore.
signal monster_revived(monster: int, by_tamer: bool)
## Quanto manca al rialzo di un mostro a terra: self_share va da 0 a 1 coi
## secondi del KO, tamer_share coi secondi del domatore vicino (0 se è lontano).
signal revive_progress_changed(monster: int, self_share: float, tamer_share: float)
## Sono a terra tutti i mostri della squadra: la partita è persa.
signal all_knocked_out
## Vita dei mostri (V6): il mostro pronto a salvare il domatore (la medusa
## allo stadio 3) è arrivato a 0 HP e invece di andare a terra ha salvato sé
## stesso: torna polipo con la vita piena (lo fa la Squadra).
## Duro a cadere: la zavorra gli ha salvato la pelle, e gli cade di dosso.
signal armor_shed(monster: int)
## Terracotta: la crosta ha preso il colpo al suo posto, e si è rotta.
signal crust_cracked(monster: int)
## Genitori premurosi: il colpo che stava per prendere il mostro lo prendono i suoi ingannati.
signal parents_took(monster: int, amount: float)
## Il colpo avrebbe buttato a terra monster: ha preso la sua coda (Lascia la coda).
signal tail_dropped(monster: int)
signal monster_saved_itself(monster: int)
## Lo scudo del mostro (Riparo) assorbe ancora amount di danno (0 = non c'è più).
signal monster_shield_changed(monster: int, amount: float)
## Lo scudo del mostro si è rotto per i colpi presi (non perché è finito).
signal monster_shield_broken(monster: int)
## Lo scudo del mostro ha fermato un colpo: share = quanta parte della sua vita massima
## ha salvato.
signal monster_shield_absorbed(monster: int, share: float)
## Un osso di Bare Bones ha fermato il colpo su monster.
signal bone_broken(monster: int)
## Angelo custode: monster stava andando a terra e guardian l'ha salvato.
signal monster_rescued(monster: int, guardian: int)
## Ne vado ghiotto: il mostro ha mangiato l'attacco di un élite, senza perdere vita.
signal attack_swallowed(monster: int)
## Si ha un mostro solo in tutto (campo, riserva e chi è via), o non più.
signal lone_changed(alone: bool)
## Un mostro a vita piena ha succhiato altra vita: va al domatore (quota della sua).
signal tamer_fed(share: float)
## Mal comune: sharer ha preso metà del colpo al posto di monster.
signal pain_shared(monster: int, sharer: int)

## La planaria: il pezzo id di monster ha adesso share della vita massima di lei; un élite l'ha ferito, o abbattuto; è
## caduta lei e il pezzo id ha preso il suo posto.
signal piece_life_changed(monster: int, id: int, share: float)
signal piece_hurt(monster: int, id: int, amount: float)
signal piece_lost(monster: int, id: int)
signal piece_took_over(monster: int, id: int)

@export var config: MonsterHealthConfig
## Chi ha un mostro solo in tutto (campo, riserva e chi è via) non perde se va a terra: si
## rialza (la prova "partire da soli"). Dal secondo in poi vale la regola di sempre.
@export var lone_gets_up: bool = false

var _sim_speed: float = 1.0
var _tamer_pos: Vector2 = Vector2.ZERO
var _positions: PackedVector2Array = PackedVector2Array()
var _life: PackedFloat32Array = PackedFloat32Array()
var _max_life: PackedFloat32Array = PackedFloat32Array()
var _defense_cut: PackedFloat32Array = PackedFloat32Array()
var _magic_cut: PackedFloat32Array = PackedFloat32Array()
var _elements: Array = []  # per mostro: Array[TypeData]
var _known: PackedByteArray = PackedByteArray()  # 1 = la Squadra ha detto le sue difese
var _down: PackedByteArray = PackedByteArray()  # 1 = a terra
var _down_left: PackedFloat32Array = PackedFloat32Array()  # secondi di KO che restano
var _tamer_near: PackedFloat32Array = PackedFloat32Array()  # secondi di domatore vicino
var _since_hit: PackedFloat32Array = PackedFloat32Array()  # secondi dall'ultimo colpo
var _shield: PackedFloat32Array = PackedFloat32Array()  # danno che lo scudo assorbe ancora
var _shield_left: PackedFloat32Array = PackedFloat32Array()  # secondi di scudo che restano
var _shield_part: PackedFloat32Array = PackedFloat32Array()  # quanta parte di un colpo ferma
var _shield_hits: PackedInt32Array = PackedInt32Array()  # colpi che regge ancora (0 = quanti ne arrivano)
## I colpi presi da poco, per Ebb Tide: per mostro [quando, quanto].
var _losses: Array[Array] = []
var _clock: float = 0.0
## Quanti secondi di gioco ci si ricorda dei colpi.
const LOSS_MEMORY: float = 12.0
var _all_down_sent: bool = false
var _pieces: LifePieces = LifePieces.new(self)
## Gli élite vivi in campo (id -> true): con loro la vita non torna.
var _elites: Dictionary = {}
## Chi può salvare il domatore adesso (-1 = nessuno): può salvare anche sé stesso.
var _rescuer: int = -1
## Angelo custode: chi protegge un compagno, chi è protetto, e con quanta vita lo lascia.
var _guardian: int = -1
var _guarded: int = -1
var _guard_share: float = 0.0
## Mal comune: secondi di gioco prima che un mostro possa farlo di nuovo.
var _share_wait: Dictionary[int, float] = {}
## Duro a cadere: chi ha abbastanza corazza da non cadere.
var _armored: PackedInt32Array = PackedInt32Array()
## Le passive accese, per mostro.
var _passives: Array[PassiveData] = []

## La riserva (R3): chi è in campo, dal segnale field_changed della riserva
## (vuoto = tutti). Chi è fuori si salta.
var _field: PackedInt32Array = PackedInt32Array()


## Da collegare al segnale field_changed della riserva: chi è fuori tiene la
## vita che ha, e se è a terra il tempo del rialzo si ferma. Se adesso in campo
## sono tutti a terra, la partita è persa.
func on_field_changed(field: PackedInt32Array, _reserve: PackedInt32Array) -> void:
	_field = field
	for monster: int in _shield.size():
		if ReserveSystem.is_out(_field, monster):
			_drop_shield(monster)
	_check_all_down()


func _process(delta: float) -> void:
	advance(delta * _sim_speed)


## Fa passare "sim_delta" secondi di gioco (lo chiama _process; le prove lo
## chiamano a mano per andare a passi esatti).
func advance(sim_delta: float) -> void:
	if sim_delta <= 0.0 or config == null:
		return
	_clock += sim_delta
	for i: int in _bones.keys():
		_bones[i] -= sim_delta
		if _bones[i] <= 0.0:
			_bones.erase(i)
	for i: int in _drained.keys():
		_drained[i] = maxf(_drained[i] - _drain_most.get(i, 0.0) * sim_delta, 0.0)
	_pieces.advance(sim_delta)
	for i: int in _share_wait:
		_share_wait[i] -= sim_delta
	for i: int in _life.size():
		if _known[i] == 0 or ReserveSystem.is_out(_field, i):
			continue
		if _down[i] == 1:
			_advance_down(i, sim_delta)
			continue
		_since_hit[i] += sim_delta
		if _shield[i] > 0.0:
			_shield_left[i] -= sim_delta
			if _shield_left[i] <= 0.0:
				_drop_shield(i)
		if not regenerating():
			continue
		if _since_hit[i] >= config.regen_delay_seconds and _life[i] < _max_life[i]:
			_set_life(i, minf(_max_life[i], _life[i] + _max_life[i] * config.regen_share_per_second * sim_delta))


## Se adesso la vita può tornare: non con un élite vivo in campo, salvo
## regen_during_elite.
func regenerating() -> bool:
	return config != null and (config.regen_during_elite or _elites.is_empty())


## Da collegare al segnale elite_spawned dell'orda: con lui in campo la vita
## non torna.
func on_elite_spawned(id: int, _kind: EnemyData, _position: Vector2) -> void:
	_elites[id] = true


## Da collegare al segnale elite_defeated dell'orda: sconfitto, lo scontro è
## finito (anche se resta a terra per il patto).
func on_elite_defeated(id: int, _position: Vector2, _kind: EnemyData, _source: int, _seconds: float) -> void:
	_elites.erase(id)


## Da collegare al segnale elite_removed dell'orda.
func on_elite_removed(id: int, _position: Vector2) -> void:
	_elites.erase(id)


## Da collegare al segnale sim_speed_changed del sistema Tempo.
func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## Da collegare al segnale position_changed del domatore.
func on_tamer_position_changed(tamer_position: Vector3) -> void:
	_tamer_pos = Vector2(tamer_position.x, tamer_position.z)


## Da collegare al segnale monster_positions_changed della Squadra.
func on_monster_positions_changed(positions: PackedVector2Array) -> void:
	_positions = positions


## La Squadra dice vita massima e difese di un mostro (all'inizio e quando
## cambiano: livelli, carte, evoluzione). defense_cut e magic_cut: che parte
## del danno tolgono Difesa e Difesa magica (MonsterStatsConfig.defense_share).
## La prima volta il mostro parte con la vita piena; dopo, se la vita massima
## cresce, cresce anche la vita (la ferita resta la stessa).
func on_vitals_changed(monster: int, max_life: float, defense_cut: float, magic_cut: float, elements: Array[TypeData]) -> void:
	if monster < 0:
		return
	_grow_to(monster + 1)
	var first: bool = _known[monster] == 0
	_known[monster] = 1
	if first and _known.count(1) <= 2:
		lone_changed.emit(_is_lone())
	_defense_cut[monster] = defense_cut
	_magic_cut[monster] = magic_cut
	_elements[monster] = elements.duplicate()
	var old_max: float = _max_life[monster]
	_max_life[monster] = max_life
	if first:
		_set_life(monster, max_life, true)
	elif _down[monster] == 0 and ReserveSystem.is_out(_field, monster):
		# In riserva la vita non torna: chi era ferito resta ferito, chi era
		# sano resta sano anche se il suo massimo cresce.
		_set_life(monster, max_life if _life[monster] >= old_max else minf(_life[monster], max_life), true)
	elif _down[monster] == 0:
		_set_life(monster, clampf(_life[monster] + maxf(0.0, max_life - old_max), 0.0, max_life), true)
	else:
		life_changed.emit(monster, _life[monster], max_life)


## Da collegare al segnale clashed dell'orda: fermare quell'attacco gli costa share della sua
## vita massima, ma non lo manda a terra.
func on_clashed(monster: int, share: float) -> void:
	if monster < 0 or monster >= _life.size() or _down[monster] == 1 or share <= 0.0:
		return
	var amount: float = minf(_max_life[monster] * share, _own(monster) - 1.0)
	if amount <= 0.0:
		return
	_set_life(monster, _life[monster] - amount)
	_remember_loss(monster, amount)
	monster_damaged.emit(monster, amount, 0)


## Un colpo di élite o boss prende il mostro: "damage" prima di debolezze e
## difese, "attack_type" l'elemento del colpo, "physical" se lo para la
## Difesa (altrimenti la Difesa magica). Un mostro a terra non si colpisce.
func on_monster_struck(monster: int, damage: float, attack_type: TypeData, physical: bool) -> void:
	if monster < 0 or monster >= _life.size() or _known[monster] == 0 or _down[monster] == 1 or damage <= 0.0 or ReserveSystem.is_out(_field, monster):
		return
	var types: Array[TypeData] = []
	types.assign(_elements[monster])
	var cut: float = _defense_cut[monster] if physical else _magic_cut[monster]
	var amount: float = MonsterStatsConfig.damage_to_monster(damage, attack_type, types, cut, config.type_chart)
	var matchup: int = config.type_chart.matchup(attack_type, types) if config.type_chart != null else 0
	if matchup < 0 and monster < _passives.size() and _passives[monster] != null and _passives[monster].effect == PassiveData.Effect.GLUTTON:
		attack_swallowed.emit(monster)
		return
	if _bones.has(monster):
		# Bare Bones: l'osso ferma il colpo intero.
		_bones.erase(monster)
		bone_broken.emit(monster)
		return
	if _sitters.has(monster):
		# Baby-sitter: il colpo lo prende il figlio che ha in spalla.
		_sitters.remove_at(_sitters.find(monster))
		sitter_took.emit(monster)
		return
	amount *= 1.0 - _guards.get(monster, 0.0)
	if _sheltered.has(monster):
		amount *= 1.0 - _shelter
	var ground: PackedInt32Array = _grounded_with(monster)
	if ground.size() > 1:
		# Messa a terra: ognuno al filo ne prende la stessa parte; chi non reggerebbe la sua resta a 1.
		amount /= ground.size()
		for mate: int in ground:
			if mate != monster:
				var part: float = minf(amount, _own(mate) - 1.0)
				if part > 0.0:
					_since_hit[mate] = 0.0
					_set_life(mate, _life[mate] - part)
					_remember_loss(mate, part)
					monster_damaged.emit(mate, part, 0)
	if _baked.has(monster) and monster < _passives.size() and _passives[monster] != null:
		# Terracotta: il colpo si ferma nella crosta.
		amount *= _passives[monster].multiplier
		_baked.remove_at(_baked.find(monster))
		crust_cracked.emit(monster)
		if amount <= 0.0:
			return
	if _parents.has(monster):
		# Genitori premurosi: si mettono in mezzo loro.
		_parents.remove_at(_parents.find(monster))
		parents_took.emit(monster, amount)
		return
	_since_hit[monster] = 0.0
	amount = _absorbed(monster, amount)
	if amount <= 0.0:
		return
	var sharer: int = _sharer_for(monster, amount)
	if sharer >= 0:
		var half: float = amount * _passives[sharer].bonus
		amount -= half
		_share_wait[sharer] = _passives[sharer].interval
		half = minf(half, _own(sharer) - 1.0)
		_since_hit[sharer] = 0.0
		_set_life(sharer, _life[sharer] - half)
		_remember_loss(sharer, half)
		pain_shared.emit(monster, sharer)
		monster_damaged.emit(sharer, half, 0)
	if amount >= _own(monster) and _tails.has(monster) and not _pieces.has(monster):
		# Lascia la coda: il colpo prende quella.
		_tails.remove_at(_tails.find(monster))
		tail_dropped.emit(monster)
		return
	amount = minf(amount, _own(monster))
	_set_life(monster, _life[monster] - amount)
	_remember_loss(monster, amount)
	monster_damaged.emit(monster, amount, matchup)
	if _own(monster) <= 0.0:
		if _pieces.has(monster):
			# La planaria: un pezzo prende il suo posto, con la vita che ha.
			var next: int = _pieces.strongest(monster)
			_pieces.take(monster, next)
			piece_took_over.emit(monster, next)
		elif monster == _guarded and _guardian >= 0 and not is_down(_guardian):
			var guardian: int = _guardian
			_guarded = -1
			_set_life(monster, maxf(_max_life[monster] * _guard_share, 1.0))
			monster_rescued.emit(monster, guardian)
		elif monster == _rescuer or monster == _guardian:
			# La medusa pronta salva sé stessa: vita piena, e la Squadra la fa
			# tornare polipo (il potere è consumato: lo dirà tamer_rescue_changed).
			_rescuer = -1
			_guardian = -1
			_set_life(monster, _max_life[monster])
			monster_saved_itself.emit(monster)
		elif _armored.has(monster):
			# Duro a cadere: si rompe la corazza, e lui resta in piedi.
			_armored.remove_at(_armored.find(monster))
			_set_life(monster, maxf(_max_life[monster] * _passives[monster].multiplier, 1.0))
			armor_shed.emit(monster)
		else:
			_knock_out(monster)


# Mal comune: chi si prende metà del colpo che manderebbe a terra il mostro (-1 = nessuno). Solo
# se così resta in piedi, e solo chi non rischia di cadere lui.
func _sharer_for(monster: int, amount: float) -> int:
	if amount < _own(monster):
		return -1
	for i: int in mini(_passives.size(), _life.size()):
		var passive: PassiveData = _passives[i]
		if i == monster or passive == null or passive.effect != PassiveData.Effect.SHARED_PAIN or _down[i] == 1 or _own(i) <= 1.0 or _share_wait.get(i, 0.0) > 0.0:
			continue
		if amount * (1.0 - passive.bonus) < _own(monster) and i < _positions.size() and monster < _positions.size() and _positions[i].distance_to(_positions[monster]) <= passive.radius:
			return i
	return -1


## Da collegare al segnale tamer_rescue_changed della Squadra: chi può salvare
## il domatore adesso, e quindi anche sé stesso (-1 = nessuno).
func on_rescue_changed(rescuer: int, _hp_fraction: float) -> void:
	_rescuer = rescuer


## Da collegare al segnale guard_changed della Squadra (Angelo custode).
func on_guard_changed(guardian: int, guarded: int, share: float) -> void:
	_guardian = guardian
	_guarded = guarded
	_guard_share = share


## Da collegare al segnale armored_changed della Squadra (Duro a cadere).
func on_armored_changed(monsters: PackedInt32Array) -> void:
	_armored = monsters.duplicate()


## Da collegare al segnale baked_changed della Squadra (Terracotta).
func on_baked_changed(monsters: PackedInt32Array) -> void:
	_baked = monsters.duplicate()


var _baked: PackedInt32Array = PackedInt32Array()


## Da collegare al segnale parents_ready_changed della Squadra (Genitori premurosi).
func on_parents_ready_changed(monsters: PackedInt32Array) -> void:
	_parents = monsters.duplicate()


var _parents: PackedInt32Array = PackedInt32Array()


## Da collegare al segnale tails_ready_changed della Squadra: chi ha una coda da perdere.
func on_tails_ready_changed(monsters: PackedInt32Array) -> void:
	_tails = monsters.duplicate()


var _tails: PackedInt32Array = PackedInt32Array()


## Da collegare al segnale active_passives_changed della Squadra.
func on_passives_changed(passives: Array[PassiveData]) -> void:
	_passives = passives


## Da collegare al segnale reserve_healed della Squadra (Fuori tiro): l'unica vita che
## torna in riserva.
func on_reserve_healed(monster: int, share: float) -> void:
	if monster >= 0 and monster < _life.size() and _known[monster] == 1 and _down[monster] == 0:
		_set_life(monster, minf(_max_life[monster], _life[monster] + _max_life[monster] * share))


## Cura un mostro in piedi di "share" della sua vita massima (Hot Spring, passo V7).
func on_monster_healed(monster: int, share: float) -> void:
	if monster < 0 or monster >= _life.size() or _known[monster] == 0 or _down[monster] == 1 or ReserveSystem.is_out(_field, monster):
		return
	_set_life(monster, minf(_max_life[monster], _life[monster] + _max_life[monster] * share))


## Per mostro: quanta vita ha succhiato da poco (quota della sua), quanta ne può succhiare al secondo, e
## quella da dare al domatore, che ne vuole almeno un centesimo per volta.
const TAMER_SIP: float = 0.01
var _drained: Dictionary[int, float] = {}
var _drain_most: Dictionary[int, float] = {}
var _tamer_sip: float = 0.0


## Da collegare al segnale fruit_drained dell'orda: a monster torna amount di vita, mai più di most (quota
## della sua) al secondo; se è già a vita piena beve il domatore.
func on_fruit_drained(monster: int, amount: float, most: float) -> void:
	if monster < 0 or monster >= _life.size() or _known[monster] == 0 or _down[monster] == 1 or ReserveSystem.is_out(_field, monster):
		return
	_drain_most[monster] = most
	var share: float = minf(amount / _max_life[monster], most - _drained.get(monster, 0.0))
	if share <= 0.0:
		return
	_drained[monster] = _drained.get(monster, 0.0) + share
	if _life[monster] < _max_life[monster]:
		on_monster_healed(monster, share)
		return
	_tamer_sip += share
	if _tamer_sip >= TAMER_SIP:
		tamer_fed.emit(TAMER_SIP * floorf(_tamer_sip / TAMER_SIP))
		_tamer_sip = fmod(_tamer_sip, TAMER_SIP)


## Cura l'alleato scelto (Lecca ferite) di share della sua vita massima; se è a
## terra si rialza con quella vita.
func on_monster_mended(monster: int, share: float) -> void:
	if is_down(monster) and not ReserveSystem.is_out(_field, monster):
		_revive(monster, false, share)
	else:
		on_monster_healed(monster, share)


## Da collegare al segnale tamer_rewind_requested del combattimento (Ebb Tide):
## ogni mostro in campo recupera la quota share della vita persa negli ultimi
## seconds secondi di gioco, una volta sola; chi è appena andato a terra si rialza.
func on_rewind_requested(seconds: float, share: float) -> void:
	for monster: int in _life.size():
		if _known[monster] == 0 or ReserveSystem.is_out(_field, monster):
			continue
		var lost: float = 0.0
		var older: Array = []
		for loss: Array in _losses[monster]:
			if _clock - float(loss[0]) <= seconds:
				lost += float(loss[1])
			else:
				older.append(loss)
		_losses[monster] = older
		if lost <= 0.0:
			continue
		var back: float = lost * clampf(share, 0.0, 1.0)
		if _down[monster] == 1:
			_revive(monster, false, back / _max_life[monster])
		else:
			_set_life(monster, minf(_life[monster] + back, _max_life[monster]))


func _remember_loss(monster: int, amount: float) -> void:
	_losses[monster] = _losses[monster].filter(func(loss: Array) -> bool: return _clock - float(loss[0]) <= LOSS_MEMORY)
	_losses[monster].append([_clock, amount])


## Uno scudo sul mostro: assorbe danno per share della sua vita massima (Riparo; 0 =
## senza limite: Bubble Guard), per seconds secondi di gioco. part: quanta parte di
## ogni colpo ferma; hits: dopo quanti colpi si rompe (0 = mai). Non si sommano:
## resta il più forte.
func on_monster_shielded(monster: int, share: float, seconds: float, part: float = 1.0, hits: int = 0) -> void:
	if monster < 0 or monster >= _life.size() or _known[monster] == 0 or _down[monster] == 1 or ReserveSystem.is_out(_field, monster):
		return
	var amount: float = _max_life[monster] * share if share > 0.0 else INF
	if _shield[monster] > amount or (_shield[monster] == amount and _shield_part[monster] > part + 0.001):
		return
	_shield_part[monster] = clampf(part, 0.0, 1.0)
	_shield_hits[monster] = hits
	_shield[monster] = amount
	_shield_left[monster] = seconds
	if monster < _passives.size() and _passives[monster] != null and _passives[monster].effect == PassiveData.Effect.PIECES_REMEMBER:
		_pieces.shielded(monster, amount, _shield_part[monster], hits, seconds)
	monster_shield_changed.emit(monster, amount)


## Quanto danno assorbe ancora lo scudo del mostro (0 = non ce l'ha).
func shield_of(monster: int) -> float:
	return _shield[monster] if monster >= 0 and monster < _shield.size() else 0.0


# Lo scudo prende il danno finché regge: risponde quello che passa.
func _absorbed(monster: int, amount: float) -> float:
	if _shield[monster] <= 0.0:
		return amount
	var kept: float = minf(_shield[monster], amount * _shield_part[monster])
	_shield[monster] -= kept
	_shield_hits[monster] -= 1
	if kept > 0.0:
		monster_shield_absorbed.emit(monster, kept / maxf(_max_life[monster], 1.0))
	var broken: bool = _shield[monster] <= 0.001 or _shield_hits[monster] == 0
	if broken:
		_shield[monster] = 0.0
	monster_shield_changed.emit(monster, _shield[monster])
	if broken:
		monster_shield_broken.emit(monster)
	return amount - kept


## Quanto tolgono ai colpi degli élite le ossa che il gipeto porta addosso, e chi ne ha una in prestito (per
## quanti secondi).
var _guards: Dictionary[int, float] = {}
var _bones: Dictionary[int, float] = {}


## Baby-sitter: chi ha un figlio del cactus in spalla.
signal sitter_took(monster: int)
var _sitters: PackedInt32Array = PackedInt32Array()
## Il suo posto: chi sta nella conca, e quanto danno in meno.
var _sheltered: PackedInt32Array = PackedInt32Array()
var _shelter: float = 0.0
## Messa a terra: chi è allo stesso filo.
var _grounds: Array[PackedInt32Array] = []


## Da collegare ai segnali sitters_changed, shelter_changed e grounded_changed della squadra.
func on_sitters_changed(monsters: PackedInt32Array) -> void:
	_sitters = monsters.duplicate()


func on_shelter_changed(_tamer: bool, monsters: PackedInt32Array, share: float) -> void:
	_sheltered = monsters.duplicate()
	_shelter = share


func on_grounded_changed(groups: Array[PackedInt32Array]) -> void:
	_grounds = groups.duplicate()


# Chi divide il colpo con quel mostro, lui compreso.
func _grounded_with(monster: int) -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	for group: PackedInt32Array in _grounds:
		if group.has(monster):
			for mate: int in group:
				if mate < _life.size() and _down[mate] == 0:
					out.append(mate)
			return out
	return out


## Da collegare ai segnali trophies_worn e bone_lent della squadra.
func on_trophies_worn(monster: int, guard: float) -> void:
	_guards[monster] = guard


func on_bone_lent(monster: int, seconds: float) -> void:
	_bones[monster] = seconds


## Lo scudo perso da chi è uscito proprio adesso: [chi, quanto, parte, colpi, secondi, quando].
var _left_behind: Array = []


## Da collegare al segnale shield_handed della squadra (Testimone): lo scudo di chi esce resta a chi entra,
## per il tempo che mancava. L'uscita può essere già arrivata qui, o arrivare dopo.
func on_shield_handed(from: int, to: int) -> void:
	if from < 0 or to < 0 or maxi(from, to) >= _shield.size():
		return
	var kept: Array = [from, _shield[from], _shield_part[from], _shield_hits[from], _shield_left[from], _clock] if _shield[from] > 0.0 else _left_behind
	if kept.is_empty() or kept[0] != from or kept[5] != _clock or _down[to] == 1 or _shield[to] >= kept[1]:
		return
	_shield[to] = kept[1]
	_shield_part[to] = kept[2]
	_shield_hits[to] = kept[3]
	_shield_left[to] = kept[4]
	_left_behind = []
	monster_shield_changed.emit(to, _shield[to])


func _drop_shield(monster: int) -> void:
	if _shield[monster] > 0.0:
		_left_behind = [monster, _shield[monster], _shield_part[monster], _shield_hits[monster], _shield_left[monster], _clock]
		_shield[monster] = 0.0
		monster_shield_changed.emit(monster, 0.0)


## Il premio "Cura" di una roccaforte: vita piena a tutti, riserva compresa, e chi è a
## terra si rialza.
func on_squad_healed() -> void:
	for monster: int in _life.size():
		if _known[monster] == 0:
			continue
		if _down[monster] == 1:
			_revive(monster, false)
		_fill(monster)


## Da collegare al segnale leveled_up dei Livelli dei mostri: vita piena (non
## in riserva).
func on_leveled_up(monster: int, _level: int) -> void:
	if not ReserveSystem.is_out(_field, monster):
		_fill(monster)


## Da collegare al segnale evolved dell'Evoluzione: vita piena.
func on_evolved(monster: int, _stage: int, _old_name: String, _new_name: String, _how: String) -> void:
	_fill(monster)


## Da collegare al segnale monster_replaced della Squadra (patto): il mostro
## nuovo arriva in piedi e con la vita piena (le difese nuove le dirà la Squadra).
func on_monster_replaced(monster: int, _data: MonsterData, _level: int, _passive: PassiveData) -> void:
	if monster < 0 or monster >= _life.size():
		return
	if _down[monster] == 1:
		_down[monster] = 0
		_all_down_sent = false
		monster_revived.emit(monster, false)
	_drop_shield(monster)
	_fill(monster)


## Domande per le prove e per chi disegna (non per gli altri sistemi, che
## usano i segnali).
func life_of(monster: int) -> float:
	return _life[monster] if monster >= 0 and monster < _life.size() else 0.0


func max_life_of(monster: int) -> float:
	return _max_life[monster] if monster >= 0 and monster < _max_life.size() else 0.0


func is_down(monster: int) -> bool:
	return monster >= 0 and monster < _down.size() and _down[monster] == 1


# A terra: il conto alla rovescia, e il domatore vicino che lo rialza prima.
func _advance_down(i: int, sim_delta: float) -> void:
	_down_left[i] -= sim_delta
	var near: bool = i < _positions.size() and _positions[i].distance_to(_tamer_pos) <= config.tamer_revive_radius
	_tamer_near[i] = _tamer_near[i] + sim_delta if near else 0.0
	if _tamer_near[i] >= config.tamer_revive_seconds:
		_revive(i, true)
	elif _down_left[i] <= 0.0:
		_revive(i, false)
	else:
		var self_share: float = 1.0 - _down_left[i] / maxf(config.knockout_seconds, 0.001)
		var tamer_share: float = _tamer_near[i] / maxf(config.tamer_revive_seconds, 0.001)
		revive_progress_changed.emit(i, self_share, tamer_share)


func _knock_out(i: int) -> void:
	_drop_shield(i)
	_pieces.forget(i)
	_down[i] = 1
	_down_left[i] = config.knockout_seconds
	_tamer_near[i] = 0.0
	monster_knocked_out.emit(i)
	revive_progress_changed.emit(i, 0.0, 0.0)
	_check_all_down()


# Tutti quelli in campo a terra: lo dice una volta.
func _check_all_down() -> void:
	if not _all_down_sent and _all_down() and not (lone_gets_up and _is_lone()):
		_all_down_sent = true
		all_knocked_out.emit()


func _revive(i: int, by_tamer: bool, share: float = 0.0) -> void:
	_down[i] = 0
	_since_hit[i] = 0.0
	_all_down_sent = false
	_set_life(i, _max_life[i] * minf(share if share > 0.0 else config.revive_life_share, 1.0))
	monster_revived.emit(i, by_tamer)


func _all_down() -> bool:
	var any: bool = false
	for i: int in _life.size():
		if _known[i] == 0 or ReserveSystem.is_out(_field, i):
			continue
		any = true
		if _down[i] == 0:
			return false
	return any


func _fill(monster: int) -> void:
	if monster < 0 or monster >= _life.size() or _known[monster] == 0 or _down[monster] == 1:
		return
	_set_life(monster, _max_life[monster])


func _set_life(i: int, value: float, always: bool = false) -> void:
	if not always and is_equal_approx(value, _life[i]):
		return
	var gained: float = value - _life[i]
	_life[i] = value
	if gained > 0.0 and _pieces.has(i):
		_pieces.healed(i, gained)
	life_changed.emit(i, value, _max_life[i])


# La vita che tiene il corpo del mostro: tutta, se non ha pezzi in giro.
func _own(i: int) -> float:
	return _life[i] - _pieces.life(i) if _pieces.has(i) else _life[i]


## Da collegare ai segnali della squadra sulla planaria: un pezzo si stacca, torna, o si attacca a mate.
func on_piece_split(monster: int, id: int) -> void:
	if monster >= 0 and monster < _life.size() and _down[monster] == 0:
		_pieces.split(monster, id)


func on_piece_joined(monster: int, id: int) -> void:
	_pieces.take(monster, id)


## Innesto: mate si rialza con la vita di quel pezzo, e lei quella vita non la riprende.
func on_piece_grafted(monster: int, id: int, mate: int) -> void:
	var given: float = _pieces.take(monster, id)
	if given <= 0.0 or not is_down(mate):
		return
	_set_life(monster, _life[monster] - given)
	_revive(mate, false, given / maxf(_max_life[mate], 1.0))


## Da collegare al segnale piece_struck degli élite.
func on_piece_struck(monster: int, id: int, damage: float, attack_type: TypeData, physical: bool) -> void:
	var piece: LifePieces.Piece = _pieces.find(monster, id)
	if piece == null or damage <= 0.0:
		return
	var types: Array[TypeData] = []
	types.assign(_elements[monster])
	var amount: float = MonsterStatsConfig.damage_to_monster(damage, attack_type, types, _defense_cut[monster] if physical else _magic_cut[monster], config.type_chart)
	amount = minf(_pieces.absorbed(piece, amount), piece.life)
	if amount <= 0.0:
		return
	_since_hit[monster] = 0.0
	piece.life -= amount
	_set_life(monster, _life[monster] - amount)
	_remember_loss(monster, amount)
	piece_hurt.emit(monster, id, amount)
	if piece.life <= 0.001:
		_pieces.take(monster, id)
		piece_lost.emit(monster, id)
	else:
		piece_life_changed.emit(monster, id, piece.life / maxf(_max_life[monster], 1.0))


## Da collegare al segnale life_paid della squadra: una mossa costa share della vita massima del mostro, o (of_now) di
## quella che ha. Non lo manda mai a terra.
func on_life_paid(monster: int, share: float, of_now: bool) -> void:
	if monster < 0 or monster >= _life.size() or _known[monster] == 0 or _down[monster] == 1:
		return
	var before: float = _life[monster]
	var after: float = maxf(before - (before if of_now else _max_life[monster]) * share, minf(before, 1.0))
	_set_life(monster, after)
	_pieces.paid(monster, before)


func _is_lone() -> bool:
	return _known.count(1) == 1


func _grow_to(count: int) -> void:
	if _life.size() >= count:
		return
	var old: int = _life.size()
	# Gli array compatti si copiano: vanno ridimensionati uno per uno.
	_life.resize(count)
	_max_life.resize(count)
	_defense_cut.resize(count)
	_magic_cut.resize(count)
	_down_left.resize(count)
	_tamer_near.resize(count)
	_since_hit.resize(count)
	_known.resize(count)
	_shield.resize(count)
	_shield_left.resize(count)
	_shield_part.resize(count)
	_shield_hits.resize(count)
	_losses.resize(count)
	_down.resize(count)
	_elements.resize(count)
	for i: int in range(old, count):
		_life[i] = 0.0
		_max_life[i] = 0.0
		_defense_cut[i] = 0.0
		_magic_cut[i] = 0.0
		_down_left[i] = 0.0
		_tamer_near[i] = 0.0
		_since_hit[i] = 0.0
		_known[i] = 0
		_down[i] = 0
		_elements[i] = []
