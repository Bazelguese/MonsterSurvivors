class_name DuelStats
extends RefCounted
## Cosa cambiano nel duello le dieci statistiche dei mostri (docs/DESIGN.md, "Le dieci
## statistiche"): qui stanno tutti i conti e le parole; i numeri sono nel gruppo "Le dieci
## statistiche" di DuelConfig. Potenza, vita e difese arrivano già fatte (DuelFighter).
## Un mostro senza valori suoi fa quello che faceva prima: affinità 1, un colpo base, metà
## forza se ha agito, un giro di riposo, una tacca, niente di più dalle aperture.
## È un pezzo del sistema Duello, come DuelClass: carta e colpo chiedono qui.

const Stat = MonsterData.Stat

var duel: DuelSystem
## I valori di ogni mostro (vuoto = non li porta).
var _values: Array[PackedFloat32Array] = []
## È il turno del giocatore: chi apre il giro e la pesante rifatta contano solo lì.
var _player_turn: bool = false
## Mosse pesanti: Vector2i(mostro, voce) -> [giro in cui è partita, era rifatta di fila].
var _heavy: Dictionary = {}
## Chi in questo turno del boss è già stato puntato, e se l'attacco in corso lo prende di
## striscio (-1 = nessuno).
var _aimed_at: PackedInt32Array = PackedInt32Array()
var _grazed: int = -1
## Quanto vale la mossa in corso se è la seconda volta di Overclock (1 = è la prima).
var _second: float = 1.0


func _init(system: DuelSystem) -> void:
	duel = system
	for fighter: DuelFighter in duel._setup.fighters:
		_values.append(values_of(fighter))


## Le statistiche che un mostro porta nel duello (vuoto = non contano).
func values_of(fighter: DuelFighter) -> PackedFloat32Array:
	return fighter.values if duel.config.wide_stats != null else PackedFloat32Array()


## Vero se nella squadra qualcuno porta le sue statistiche.
func is_on() -> bool:
	return _values.any(func(values: PackedFloat32Array) -> bool: return not values.is_empty())


func knows(fighter: int) -> bool:
	return fighter >= 0 and fighter < _values.size() and not _values[fighter].is_empty()


# Quanti punti sopra la media ha il mostro in una statistica (mai sotto zero).
func _above(fighter: int, stat: MonsterData.Stat) -> float:
	return maxf(_values[fighter][stat] - duel.config.wide_stats.mean_value, 0.0) if knows(fighter) else 0.0


# --- Turni ---

func begin_player_turn() -> void:
	_player_turn = true


func begin_boss_turn() -> void:
	_player_turn = false
	_aimed_at.clear()
	_grazed = -1


## Comincia un attacco su target (0 = domatore, i+1 = mostro i).
func begin_attack(target: int) -> void:
	_grazed = -1
	if target > 0 and not _aimed_at.has(target):
		_aimed_at.append(target)
		_grazed = target - 1


# --- Affinità ---

## Per quanto si moltiplica quello che il mostro lascia, cura o protegge.
func affinity(fighter: int) -> float:
	if not knows(fighter):
		return 1.0
	return minf(duel.config.wide_stats.multiplier_at(_values[fighter][Stat.AFFINITY]), maxf(duel.config.affinity_max, 1.0))


## Quello che toglie una parte (di danno, di velocità): cresce senza arrivare a tutto.
static func firm(share: float, power: float) -> float:
	return share if is_equal_approx(power, 1.0) else MonsterStatsConfig.stronger_share(share, power)


## Quello che c'è o non c'è dura di più: quante volte, turni o attacchi.
static func lasting(count: int, power: float, longest: float) -> int:
	return maxi(roundi(count * minf(power, maxf(longest, 1.0))), mini(count, 1))


## Che parte della vita massima assorbe in più uno scudo che annulla un colpo.
func shield_extra(fighter: int) -> float:
	return maxf(affinity(fighter) - 1.0, 0.0) * duel.config.affinity_shield


## La via di mezzo fra chi ha lasciato il segno e chi fa scattare la reazione.
func pair(mark_power: float, fighter: int) -> float:
	return (mark_power + affinity(fighter)) * 0.5


# --- Velocità d'attacco ---

## Quanti colpi dà l'attacco base in una sola azione.
func base_hits(fighter: int) -> int:
	if duel.config.base_hit_points <= 0.0:
		return 1
	return clampi(1 + floori(_above(fighter, Stat.ATTACK_SPEED) / duel.config.base_hit_points), 1, maxi(duel.config.base_hits_max, 1))


## Il danno dell'attacco base, coi colpi in più che ne fanno solo una parte.
func base_damage(fighter: int) -> float:
	return 1.0 + duel.config.base_hit_share * (base_hits(fighter) - 1)


func base_focus(fighter: int) -> float:
	return duel.config.focus_per_base_attack + duel.config.base_hit_focus * (base_hits(fighter) - 1)


## Quanto vale l'aiuto di chi nel giro ha già agito.
func help_share(fighter: int) -> float:
	var least: float = duel.config.acted_help_share
	return maxf(minf(least + _above(fighter, Stat.ATTACK_SPEED) * duel.config.help_per_point, duel.config.help_share_max), least) if knows(fighter) else least


# --- Ricarica ---

## Per quanti giri riposa una mossa pesante.
func rest_rounds(fighter: int) -> int:
	var usual: int = duel.config.heavy_rest_rounds
	if not knows(fighter) or usual <= 0:
		return usual
	var value: float = _values[fighter][Stat.COOLDOWN]
	if value < duel.config.rest_longer_below:
		return usual + 1
	return 0 if value >= duel.config.rest_none_from else usual


## Una mossa pesante parte adesso.
func heavy_used(fighter: int, choice: int) -> void:
	_heavy[Vector2i(fighter, choice)] = [duel._round, is_repeat(fighter, choice)]


## Vero se è la seconda volta di fila di una mossa che non ha riposato.
func is_repeat(fighter: int, choice: int) -> bool:
	var used: Array = _heavy.get(Vector2i(fighter, choice), [])
	if used.is_empty() or not _player_turn or rest_rounds(fighter) > 0:
		return false
	return used[1] if used[0] == duel._round else used[0] == duel._round - 1


## Chi riposa torna subito: anche la stanchezza passa.
func clear_rest() -> void:
	_heavy.clear()


## Lo stesso, solo per un mostro.
func clear_rest_of(fighter: int) -> void:
	for key: Vector2i in _heavy.keys():
		if key.x == fighter:
			_heavy.erase(key)


# --- Area ---

## Quante tacche di Squilibrio fa una mossa sulla debolezza, o una spinta.
func notches(fighter: int) -> float:
	return minf(1.0 + _above(fighter, Stat.AREA) * duel.config.notch_per_point, maxf(duel.config.notch_max, 1.0))


## Che parte della protezione resta per l'attacco dopo.
func cover(fighter: int) -> float:
	return minf(_above(fighter, Stat.AREA) * duel.config.cover_per_point, duel.config.cover_max)


func stagger_more() -> int:
	return duel.config.stagger_more if is_on() else 0


## Quanto è più tosto il boss, perché le statistiche rendono più forte tutta la squadra:
## la sua vita, e quanto colpisce i mostri.
func boss_life() -> float:
	return _by_squad(duel.config.stats_boss_life)


func monster_hit() -> float:
	return _by_squad(duel.config.stats_monster_hit)


# Il primo numero vale per chi ha un mostro solo in tutto, riserva compresa.
func _by_squad(list: PackedFloat32Array) -> float:
	var count: int = _values.size() if duel._setup.reserve.is_empty() else maxi(_values.size(), 2)
	return list[clampi(count, 1, list.size()) - 1] if is_on() and not list.is_empty() else 1.0


# --- Portata ---

## Per quanto si moltiplica quello che si guadagna dalle aperture.
func reach(fighter: int) -> float:
	return reach_of(_values[fighter] if knows(fighter) else PackedFloat32Array())


## La stessa cosa da un elenco di statistiche (vuoto = non le porta).
func reach_of(values: PackedFloat32Array) -> float:
	var above: float = maxf(values[Stat.REACH] - duel.config.wide_stats.mean_value, 0.0) if not values.is_empty() else 0.0
	return minf(1.0 + above * duel.config.reach_per_point, maxf(duel.config.reach_max, 1.0))


## Quanto del danno che ha fatto il boss mette in conto a chi sta lontano.
func notice(fighter: int) -> float:
	return maxf(pow(reach(fighter), -2.0), duel.config.notice_min)


# --- Velocità di movimento ---

## Quanto vale di più la mossa del mostro adesso, se apre il giro (0.3 = +30%).
func opener(fighter: int) -> float:
	if not _player_turn or not duel.is_first_action():
		return 0.0
	return minf(_above(fighter, Stat.MOVE_SPEED) * duel.config.opener_per_point, duel.config.opener_max)


## Che parte dell'attacco in corso schiva il mostro puntato, se i colpi li prende lui.
func graze(target: int) -> float:
	if _grazed < 0 or target != _grazed + 1:
		return 0.0
	return minf(_above(_grazed, Stat.MOVE_SPEED) * duel.config.graze_per_point, duel.config.graze_max)


# --- La seconda volta ---

## Quanto vale la seconda volta di una mossa fatta ripartire dal mostro (DESIGN.md: parte
## da metà, e con la sua Affinità si avvicina a intera).
func second_share(by: int) -> float:
	return firm(duel.config.second_time_share, affinity(by))


## La mossa riparte per Overclock e vale share, o ricomincia normale (1).
func begin_time(share: float) -> void:
	_second = share


func is_second_time() -> bool:
	return _second < 1.0


# --- Tutto insieme ---

## Quanto vale adesso il lancio di questa voce: chi apre il giro, la pesante rifatta.
func times(fighter: int, choice: int) -> float:
	return (1.0 + opener(fighter)) * (duel.config.repeat_share if is_repeat(fighter, choice) else 1.0) * _second


## La forza di quello che la mossa lascia: chi apre il giro la alza solo se la mossa non
## ferisce (se ferisce, ha già più danno).
func effect_power(fighter: int, choice: int, strikes: bool) -> float:
	var power: float = affinity(fighter) * _second
	if is_repeat(fighter, choice):
		power *= duel.config.repeat_share
	return power if strikes else power * (1.0 + opener(fighter))


# --- Parole ---

## Perché la voce vale di più o di meno, da scrivere in fondo alla nota.
func why(fighter: int, choice: int) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	if roundi(opener(fighter) * 100.0) > 0:
		out.append("apre il giro: %s" % ClassData.percent(opener(fighter)))
	if choice > 0 and is_repeat(fighter, choice):
		out.append("di fila: −%d%%" % roundi((1.0 - duel.config.repeat_share) * 100.0))
	return out
