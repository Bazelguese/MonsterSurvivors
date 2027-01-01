class_name DuelBlows
extends RefCounted
## Chi prende ogni colpo dell'attacco del boss: di solito uno solo; con una spazzata tutti, domatore e
## mostri; con i pugni a terra un bersaglio a caso per colpo, sorteggiato prima che si scelga chi
## interviene. Sono attacchi di chi ha un corpo (BossBodyData): senza, ogni attacco è su uno solo.
## È un pezzo del sistema Duello, come DuelBossRule: lo crea DuelSystem. I bersagli sono 0 = domatore,
## i+1 = mostro i. La previsione (DuelInterventions.predict) e i colpi veri chiedono tutti qui.

## HIDDEN = al buio: uno solo, ma chi interviene non sa chi. drawn dice chi, DuelInterventions.aimed chi si copre.
enum Spread { ONE, ALL, SCATTERED, HIDDEN }

var duel: DuelSystem
var spread: Spread = Spread.ONE
## Per i pugni: chi prende ogni colpo.
var drawn: PackedInt32Array = PackedInt32Array()


func _init(system: DuelSystem) -> void:
	duel = system


static func spread_of(boss: BossData, attack: BossAttackData) -> Spread:
	if attack == null or boss.body == null or attack == boss.special:
		return Spread.ONE
	if attack.scattered:
		return Spread.SCATTERED
	return Spread.ALL if attack.gesture == BossAttackData.Gesture.SWEEP and not boss.body.sweep_shares.is_empty() else Spread.ONE


## Comincia un attacco di hits colpi; chosen è il bersaglio che il boss aveva in mente (-1 = il
## domatore, i = il mostro i), lured se ce l'ha attirato un'esca o un amo. Dice il bersaglio vero: con
## una spazzata il domatore (gli altri la prendono insieme), coi pugni chi ne prende di più.
func aim(attack: BossAttackData, chosen: int, lured: bool, hits: int) -> int:
	spread = spread_of(duel.boss, attack)
	drawn.clear()
	# Radici: tutto l'attacco va su chi tiene d'occhio.
	var held: bool = chosen >= 0 and chosen == duel._reactions.rooted()
	if held and spread == Spread.ALL:
		spread = Spread.ONE
	match spread:
		Spread.ALL:
			return -1
		Spread.SCATTERED:
			held = held or (chosen >= 0 and chosen == duel._fruits.lured())
			var able: PackedInt32Array = in_sight()
			for hit: int in hits:
				# Un'esca se ne tira addosso i primi due.
				drawn.append(chosen + 1 if held or (lured and hit < 2) else able[randi_range(0, able.size() - 1)])
			return _most_hit() - 1
	return chosen


## L'attacco arriva al buio su who (0 = domatore, i+1).
func hide(who: int, hits: int) -> void:
	spread = Spread.HIDDEN
	drawn.resize(hits)
	drawn.fill(who)


## Vero se al buio si è coperto quello giusto (o se non è buio).
func is_guessed() -> bool:
	return spread != Spread.HIDDEN or drawn[0] == duel._help.aimed


# Chi prende più colpi; a pari, chi prende il primo.
func _most_hit() -> int:
	var best: int = drawn[0]
	for who: int in drawn:
		if drawn.count(who) > drawn.count(best):
			best = who
	return best


## Chi può prendere un colpo: il domatore e i mostri in piedi e sopra terra.
func standing() -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array([0])
	for i: int in duel._setup.fighters.size():
		if duel._targetable(i):
			out.append(i + 1)
	return out


## Chi il boss può puntare, al buio o coi pugni: il domatore no, se non lo vede (Vapore) e c'è qualcun
## altro. coming = prima che l'attacco cominci.
func in_sight(coming: bool = false) -> PackedInt32Array:
	var out: PackedInt32Array = standing()
	var flown: int = out.find(duel._passives.in_flight() + 1)
	if flown > 0:
		out.remove_at(flown)
	for i: int in duel._setup.fighters.size():
		if (duel._wiles.shuns(i) or duel._bouts.shuns(i)) and out.has(i + 1) and out.size() > 1:
			out.remove_at(out.find(i + 1))
	if duel._reactions.hides_tamer(coming) and out.size() > 1:
		out.remove_at(0)
	return out


## Che parte del danno fa ogni colpo a chi lo prende.
func share() -> float:
	if spread != Spread.ALL:
		return 1.0
	var out: float = duel.boss.body.sweep_share(duel._setup.fighters.size())
	# Il colpo caricato, che prenderebbe tutti comunque, qui è solo più forte.
	return out * (1.0 + duel._rule.data.amount) if duel._rule.sweeping else out


## Vero se l'intervento protegge anche chi non è il bersaglio.
func shields_all() -> bool:
	return spread == Spread.ALL


## Chi il boss ha attaccato (-1 = il domatore), che i colpi siano arrivati o no.
func attacked() -> PackedInt32Array:
	if spread in [Spread.ONE, Spread.HIDDEN]:
		return PackedInt32Array([duel._target])
	var out: PackedInt32Array = PackedInt32Array()
	for who: int in standing() if spread == Spread.ALL else drawn:
		out.append(who - 1)
	return out


## Vero se la riduzione dell'intervento vale per il colpo su who. taker = chi li prende al posto del
## bersaglio.
func covers(who: int, taker: int) -> bool:
	return is_guessed() if spread == Spread.HIDDEN else spread != Spread.SCATTERED or who == taker


## Chi prende il colpo hit, in ordine: l'ultimo è quello a cui il colpo è diretto. taker = chi prende
## quelli del bersaglio (il bersaglio stesso, o chi si è messo in mezzo).
func victims(hit: int, taker: int) -> PackedInt32Array:
	match spread:
		Spread.ALL:
			var out: PackedInt32Array = standing()
			out.remove_at(0)
			out.append(0)
			return out
		Spread.SCATTERED, Spread.HIDDEN:
			return PackedInt32Array([taker if drawn[hit] == duel._help.aimed else drawn[hit]])
	return PackedInt32Array([taker])


## I colpi che l'intervento può fermare: nei pugni solo quelli sul bersaglio, al buio solo se si è indovinato.
func is_guarded(hit: int) -> bool:
	return not spread in [Spread.SCATTERED, Spread.HIDDEN] or drawn[hit] == duel._help.aimed
