class_name MonsterLevels
extends Node
## Sistema Livelli dei mostri: ogni mostro della squadra ha un livello suo,
## che sale con l'esperienza dei nemici che sconfigge (DESIGN.md, "I mostri",
## "Livello del mostro"):
## - colpo normale, tecnica, aree a terra e danno nel tempo: al mostro che ha
##   dato il colpo finale (o che ha messo il danno nel tempo);
## - reazione: al mostro della tecnica che l'ha fatta scattare;
## - All-Out: divisa in parti uguali fra i mostri della squadra.
## Un élite vale molti nemici comuni (xp_worth nei suoi dati).
## Chi dà il colpo finale lo dice l'orda (enemies_defeated_by). I colpi che
## volano (aghi, colpo che rimbalza) non hanno autore: quelle uccisioni non
## danno esperienza ai mostri.
##
## Il livello viene solo annunciato: le statistiche le fa crescere la squadra.
## Il livello del giocatore è a parte (sistema Progressione).

## Esperienza o livello di un mostro cambiati: livello, esperienza verso il
## prossimo e quanta ne serve. Parte con la squadra (tutti al livello 1).
signal level_changed(monster: int, level: int, xp: float, needed: float)
## Il mostro è salito di livello (una volta per livello, anche se ne prende due insieme).
signal leveled_up(monster: int, level: int)

@export var config: MonsterLevelsConfig

var _level: PackedInt32Array = PackedInt32Array()
var _xp: PackedFloat32Array = PackedFloat32Array()
var _run_over: bool = false
var _xp_scale: float = 1.0
## Esperienza di uccisioni senza mostro (colpi senza autore):
## non va a nessuno. Si tiene il conto per le prove.
var unassigned_xp: float = 0.0
## Vita dei mostri (V5): i mostri a terra, che non prendono esperienza.
var _knocked_out: Dictionary = {}

## La riserva (R3): chi è in campo, dal segnale field_changed della riserva
## (vuoto = tutti). Chi è fuori si salta.
var _field: PackedInt32Array = PackedInt32Array()


# Debug (Maiusc+L): un livello a tutti i mostri, riserva compresa, per provare
# in fretta come crescono. L da solo resta il livello della squadra (le carte).
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.is_action_pressed(&"debug_level_up") and (event as InputEventKey).shift_pressed and not _run_over:
		on_levels_shared(1.0)


## Da collegare al segnale field_changed della riserva.
func on_field_changed(field: PackedInt32Array, _reserve: PackedInt32Array) -> void:
	_field = field


## Da collegare ai segnali monster_knocked_out e monster_revived di MonsterHealth.
func on_monster_knocked_out(monster: int) -> void:
	_knocked_out[monster] = true


func on_monster_revived(monster: int, _by_tamer: bool) -> void:
	_knocked_out.erase(monster)


## Da collegare al segnale techniques_ready della squadra: da qui si sa quanti
## mostri ci sono (gli slot delle tecniche vanno da 0 al numero dei mostri - 1).
func on_techniques_ready(_techniques: Array[TechniqueData], _owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	var count: int = 0
	for slot: int in owner_slots:
		count = maxi(count, slot + 1)
	_level.resize(count)
	_level.fill(1)
	_xp.resize(count)
	_xp.fill(0.0)
	for monster: int in count:
		level_changed.emit(monster, 1, 0.0, needed_for(1))


## Da collegare al segnale enemies_defeated_by dell'orda.
## Un nemico vale quanti comuni dice il suo xp_worth (un élite molti).
func on_enemies_defeated_by(sources: PackedInt32Array, _techniques: Array[TechniqueData], kinds: Array[EnemyData], _corrupted: PackedByteArray, _causes: PackedByteArray, positions: PackedVector2Array) -> void:
	if _run_over or _level.is_empty():
		return
	var gained: PackedFloat32Array = PackedFloat32Array()
	gained.resize(_level.size())
	gained.fill(0.0)
	var team: PackedInt32Array = _in_field()
	var shared: float = 0.0  # la parte di tutti
	for k: int in sources.size():
		var source: int = sources[k]
		var xp: float = config.xp_per_enemy * _xp_scale
		if k < kinds.size() and kinds[k] != null:
			xp *= kinds[k].xp_worth
		# Passo M33b, Filone: ucciso in una zona che vale di più.
		if k < positions.size() and not _xp_zone_centers.is_empty():
			xp *= ReactionData.xp_multiplier_at(positions[k], _xp_zone_centers, _xp_zone_radii, _xp_zone_multipliers)
		if config.team_share > 0.0:
			xp *= float(team.size()) / config.team_size
			shared += xp * config.team_share
			xp *= 1.0 - config.team_share
		if source >= 0 and source < _level.size():
			gained[source] += xp
		elif source == AttackInfo.SOURCE_SQUAD:
			for monster: int in team:
				gained[monster] += xp / team.size()
		else:
			unassigned_xp += xp
	for monster: int in team:
		gained[monster] += shared / team.size()
	var highest: int = 0
	for level: int in _level:
		highest = maxi(highest, level)
	for monster: int in _level.size():
		# Vita dei mostri (V5): chi è a terra non prende esperienza (va persa).
		if gained[monster] > 0.0 and not _knocked_out.has(monster):
			add_xp(monster, gained[monster] * _catch_up(monster, highest))
			_share_with_reserve(monster, gained[monster], highest)


# La rincorsa: per quanto si moltiplica l'esperienza di chi è rimasto indietro.
func _catch_up(monster: int, highest: int) -> float:
	return config.catch_up_multiplier if config.catch_up_gap > 0 and highest - _level[monster] >= config.catch_up_gap else 1.0


# I mostri in campo.
func _in_field() -> PackedInt32Array:
	var team: PackedInt32Array = PackedInt32Array()
	for monster: int in _level.size():
		if not ReserveSystem.is_out(_field, monster):
			team.append(monster)
	return team


# Il mostro monster, in campo, ha preso amount di esperienza: ogni mostro in
# riserva (non a terra) prende la sua parte della quota media.
func _share_with_reserve(monster: int, amount: float, highest: int = 0) -> void:
	if ReserveSystem.is_out(_field, monster):
		return
	var team: PackedInt32Array = _in_field()
	for other: int in _level.size():
		if not team.has(other) and not _knocked_out.has(other):
			add_xp(other, amount / team.size() * config.reserve_xp_share * _catch_up(other, highest))


## Da collegare al segnale card_applied della progressione: le carte +1
## livello ed esperienza fanno crescere il mostro a cui sono rivolte.
func on_card_applied(card: CardData) -> void:
	match card.kind:
		CardData.Kind.LEVEL:
			add_levels(card.monster, card.levels)
		CardData.Kind.EXPERIENCE:
			var amount: float = needed_for(level_of(card.monster)) * card.level_fraction
			add_xp(card.monster, amount)
			_share_with_reserve(card.monster, amount)


## Da collegare al segnale monster_replaced della squadra (patto di
## reclutamento): nello slot monster c'è un mostro nuovo, al livello level,
## senza esperienza. Uno slot in più è un mostro nuovo della riserva.
func on_monster_replaced(monster: int, _data: MonsterData, level: int, _passive: PassiveData) -> void:
	if monster < 0 or monster > _level.size():
		return
	if monster == _level.size():
		_level.append(1)
		_xp.append(0.0)
	_level[monster] = maxi(level, 1)
	_xp[monster] = 0.0
	level_changed.emit(monster, _level[monster], _xp[monster], needed_for(_level[monster]))


## Da collegare al segnale pact_accepted del sistema Patto: il costo "un
## altro mostro della squadra perde N livelli" (OTHER_MONSTER_LEVELS). Li
## perde, fra gli altri due, quello col livello più alto (a parità, il primo
## della squadra): vedi other_to_pay.
func on_pact_accepted(_elite_id: int, _kind: EnemyData, offer: PactOfferData, slot: int) -> void:
	if offer == null or offer.effect != PactOfferData.Effect.OTHER_MONSTER_LEVELS:
		return
	remove_levels(other_to_pay(slot), roundi(offer.amount))


## Chi paga il costo "un altro mostro perde livelli" quando il patto prende lo
## slot recruited: il mostro in campo col livello più alto fra gli altri (a parità il
## primo); -1 se non c'è nessun altro.
func other_to_pay(recruited: int) -> int:
	var best: int = -1
	for monster: int in _level.size():
		if monster == recruited or ReserveSystem.is_out(_field, monster):
			continue
		if best == -1 or _level[monster] > _level[best]:
			best = monster
	return best


## Il mostro monster perde count livelli (non sotto il livello 1) e
## l'esperienza verso il prossimo. Lo stadio raggiunto resta (non lo tocca nessuno).
func remove_levels(monster: int, count: int) -> void:
	if monster < 0 or monster >= _level.size() or count <= 0:
		return
	_level[monster] = maxi(_level[monster] - count, 1)
	_xp[monster] = 0.0
	level_changed.emit(monster, _level[monster], _xp[monster], needed_for(_level[monster]))


## Da collegare al segnale run_ended del sistema Run: a run finita non si sale più.
func on_run_ended(_survived: bool, _elapsed: float) -> void:
	_run_over = true


## Dà esperienza al mostro monster; se basta sale di uno o più livelli.
## La usano anche le carte esperienza.
func add_xp(monster: int, amount: float) -> void:
	if monster < 0 or monster >= _level.size() or amount <= 0.0:
		return
	_xp[monster] += amount
	var before: int = _level[monster]
	while _xp[monster] >= needed_for(_level[monster]):
		_xp[monster] -= needed_for(_level[monster])
		_level[monster] += 1
	_announce(monster, before)


## Fa salire il mostro monster di count livelli interi: l'esperienza verso il
## prossimo resta quella che aveva. La usano le carte +1 livello.
func add_levels(monster: int, count: int) -> void:
	if monster < 0 or monster >= _level.size() or count <= 0:
		return
	var before: int = _level[monster]
	_level[monster] += count
	_xp[monster] = minf(_xp[monster], needed_for(_level[monster]) - 0.001)
	_announce(monster, before)


## Da collegare al segnale levels_shared degli eventi (mappa delle zone): tanti livelli a
## tutta la squadra, riserva compresa; la parte che avanza è esperienza verso il prossimo.
func on_levels_shared(levels: float) -> void:
	for monster: int in _level.size():
		add_levels(monster, floori(levels))
		add_xp(monster, needed_for(_level[monster]) * fposmod(levels, 1.0))


## Da collegare al segnale xp_scaled degli eventi: per quanto si moltiplica l'esperienza.
func on_xp_scaled(factor: float) -> void:
	_xp_scale = factor


## Il livello del mostro monster (1 se non c'è).
func level_of(monster: int) -> int:
	return _level[monster] if monster >= 0 and monster < _level.size() else 1


## Esperienza che serve per passare dal livello level al successivo.
func needed_for(level: int) -> float:
	return config.first_level_xp + config.xp_growth_per_level * (level - 1)


func _announce(monster: int, before: int) -> void:
	for level: int in range(before + 1, _level[monster] + 1):
		leveled_up.emit(monster, level)
	level_changed.emit(monster, _level[monster], _xp[monster], needed_for(_level[monster]))


# --- Passo M33b: Filone -----------------------------------------------------------

# Le zone del Filone (Terra + Metallo), come le manda il combattimento.
var _xp_zone_centers: PackedVector2Array = PackedVector2Array()
var _xp_zone_radii: PackedFloat32Array = PackedFloat32Array()
var _xp_zone_multipliers: PackedFloat32Array = PackedFloat32Array()


## Da collegare al segnale xp_zones_changed del combattimento: i nemici uccisi
## dentro una zona del Filone danno più esperienza al mostro.
func on_xp_zones_changed(centers: PackedVector2Array, radii: PackedFloat32Array, multipliers: PackedFloat32Array) -> void:
	_xp_zone_centers = centers
	_xp_zone_radii = radii
	_xp_zone_multipliers = multipliers
