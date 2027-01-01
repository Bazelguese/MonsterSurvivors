class_name DuelLines
extends RefCounted
## I contatori delle linee nel duello (docs/MOSSE_DUELLO.md, sezione 5): le
## tacche di ardore, battito, batteria, fame, rovi e carica di ogni mostro.
## Li usa DuelSystem; le regole di ogni linea sono in DuelLineData.

## Le tacche del mostro fighter sono cambiate.
signal changed(fighter: int)
## La linea si è svuotata da sola e ridà questo Focus.
signal overflowed(fighter: int, focus: float)
## Ha preso amount tacche più di quante gliene stanno.
signal spilled(fighter: int, amount: int)

var _lines: Array[DuelLineData] = []
var _values: PackedInt32Array = PackedInt32Array()
## Dice se le tacche piene di un posto restano piene (Occhio della tempesta); vuoto = no.
var stays_full: Callable = Callable()
## Dice se la calma di un posto in questo attacco non si dimezza (Eye of the Storm in difesa); vuoto = no.
var keeps_calm: Callable = Callable()
## Dice se la luce di un posto in questo giro resta com'era (Interruttore, Falsa luce); vuoto = no.
var keeps_light: Callable = Callable()
## Dice se il boss ha uno stato (chi si carica solo allora); vuoto = no.
var boss_has: Callable = Callable()
## 1 = in questo turno è stata alimentata (non cala).
var _fed: PackedByteArray = PackedByteArray()
## 1 = nel turno del giocatore di prima è rimasto fermo.
var _rested: PackedByteArray = PackedByteArray()
## Oltre il massimo (Full Throttle): quante in più ci stanno, e per quanti inizi di giro ancora.
var _over: Dictionary[int, Vector2i] = {}
## In che giro ha preso le ultime tacche (chi le perde da solo dopo un po': il collare).
var _taken: PackedInt32Array = PackedInt32Array()
## 1 = l'azione in corso le ha spese.
var _spent: PackedByteArray = PackedByteArray()
## 1 = in questo giro le sue mosse ne hanno spese (ghepardo).
var _used: PackedByteArray = PackedByteArray()
var _number: int = 1


## All'inizio del duello: chi ha la meccanica, e con quante tacche entra.
func start(fighters: Array[DuelFighter], enabled: bool) -> void:
	_lines.clear()
	_values.clear()
	_fed.clear()
	_rested.clear()
	_over.clear()
	_taken.clear()
	_spent.clear()
	_used.clear()
	_number = 1
	for fighter: DuelFighter in fighters:
		var held_line: Array = entry(fighter, enabled)
		_lines.append(held_line[0])
		_values.append(held_line[1])
		_fed.append(0)
		_rested.append(0)
		_taken.append(0)
		_spent.append(0)
		_used.append(0)


## Con che meccanica entra un mostro: [la linea o null, le tacche, alimentata, in che giro le ha prese].
static func entry(fighter: DuelFighter, enabled: bool) -> Array:
	var line: DuelLineData = fighter.monster.duel_line if enabled and fighter.monster != null else null
	if line != null and fighter.stage < line.from_stage:
		line = null
	var share: float = fighter.line_share if line == null or not line.starts_bare else 0.0
	if share < 0.0 and line != null:
		share = 1.0 if line.starts_full else 0.0
	var value: int = roundi(share * line.maximum) if line != null else 0
	if line != null and fighter.line_share < 0.0 and line.starts_with > 0:
		value = line.starts_with
	# Chi si svuota da solo a tacche piene non può entrare già pieno.
	if line != null and line.full_focus > 0.0 and not (fighter.passive != null and fighter.passive.effect == PassiveData.Effect.STORM_EYE):
		value = mini(value, line.maximum - 1)
	return [line, value, 0, 0, 0]


## La meccanica del posto fighter, da mettere da parte (il cambio con la riserva), e da
## rimettere: come entry.
func held(fighter: int) -> Array:
	end_over(fighter)
	return [_lines[fighter], _values[fighter], _fed[fighter], _taken[fighter], _used[fighter]]


func hold(fighter: int, line_held: Array) -> void:
	_lines[fighter] = line_held[0]
	_values[fighter] = line_held[1]
	_fed[fighter] = line_held[2]
	_taken[fighter] = line_held[3]
	_used[fighter] = line_held[4]
	_spent[fighter] = 0
	_rested[fighter] = 0
	_over.erase(fighter)


func line(fighter: int) -> DuelLineData:
	return _lines[fighter] if fighter >= 0 and fighter < _lines.size() else null


func value(fighter: int) -> int:
	return _values[fighter] if fighter >= 0 and fighter < _values.size() else 0


func gain(fighter: int, amount: int) -> void:
	var data: DuelLineData = line(fighter)
	if data == null or amount == 0:
		return
	if amount > 0:
		_fed[fighter] = 1
		_taken[fighter] = _number
	var before: int = _values[fighter]
	_values[fighter] = clampi(before + amount, 0, maximum(fighter))
	if data.full_focus > 0.0 and _values[fighter] >= data.maximum and not (stays_full.is_valid() and stays_full.call(fighter)):
		_values[fighter] = 0
		overflowed.emit(fighter, data.full_focus)
	if _values[fighter] != before:
		changed.emit(fighter)
	if amount > 0 and before + amount > maximum(fighter):
		spilled.emit(fighter, before + amount - maximum(fighter))


## Quante ce ne stanno adesso.
func maximum(fighter: int) -> int:
	var data: DuelLineData = line(fighter)
	return data.maximum + _over.get(fighter, Vector2i.ZERO).x if data != null else 0


## Quante ne mancano per arrivare al massimo di sempre.
func missing(fighter: int) -> int:
	return maxi(line(fighter).maximum - value(fighter), 0) if line(fighter) != null else 0


## Per rounds giri, questo compreso, ce ne stanno more in più.
func overfill(fighter: int, more: int, rounds: int) -> void:
	if line(fighter) != null:
		_over[fighter] = Vector2i(more, rounds)
		changed.emit(fighter)


func is_over(fighter: int) -> bool:
	return _over.has(fighter)


## Quelle oltre il massimo di sempre si perdono.
func end_over(fighter: int) -> void:
	if not _over.has(fighter):
		return
	_over.erase(fighter)
	_values[fighter] = mini(_values[fighter], _lines[fighter].maximum)
	changed.emit(fighter)


## Toglie tutte le tacche (o al più tante) e dice quante ne ha tolte.
func spend(fighter: int, most: int = -1) -> int:
	var before: int = value(fighter)
	var taken: int = before if most < 0 else mini(most, before)
	if taken > 0:
		_values[fighter] = before - taken
		_spent[fighter] = 1
		_used[fighter] = 1
		changed.emit(fighter)
	return taken


## Ne toglie amount senza che conti come una mossa che le ha spese (le passive).
func take(fighter: int, amount: int) -> void:
	gain(fighter, -mini(amount, value(fighter)))


## Il boss è andato a terra.
func boss_fell() -> void:
	for i: int in _lines.size():
		if _lines[i] != null and _lines[i].gain_boss_down > 0:
			gain(i, _lines[i].gain_boss_down)


func is_full(fighter: int) -> bool:
	var data: DuelLineData = line(fighter)
	return data != null and _values[fighter] >= data.maximum


## Quanto fanno di più le mosse del mostro (1 = come sempre).
func move_multiplier(fighter: int) -> float:
	var data: DuelLineData = line(fighter)
	return 1.0 + data.move_damage_per_notch * value(fighter) if data != null else 1.0


func base_multiplier(fighter: int) -> float:
	var data: DuelLineData = line(fighter)
	return 1.0 + data.base_damage_per_notch * value(fighter) if data != null else 1.0


## Un'azione del mostro comincia, o è finita: chi non ha speso tacche ne prende (scoiattolo).
func act_begins(fighter: int) -> void:
	_spent[fighter] = 0


## Vero se l'azione in corso ha speso delle tacche.
func has_spent(fighter: int) -> bool:
	return _spent[fighter] == 1


func acted(fighter: int, more: int = 0) -> void:
	if line(fighter) != null and line(fighter).gain_acting > 0 and _spent[fighter] == 0:
		gain(fighter, line(fighter).gain_acting + more)
	_spent[fighter] = 0


## Vero se finché ha le tacche non difende nessuno (il collare aperto).
func holds_help(fighter: int) -> bool:
	return line(fighter) != null and line(fighter).holds_help and value(fighter) > 0


## Inizio di un giro (dal secondo). burning = il boss brucia.
## tamer_struck = nel turno prima ha colpito il domatore. number = che giro comincia.
func begin_round(burning: bool = false, tamer_struck: bool = false, number: int = 1) -> void:
	_number = number
	for i: int in _lines.size():
		_fed[i] = 0
		if _over.has(i):
			_over[i].y -= 1
			if _over[i].y <= 0:
				end_over(i)
		if _lines[i] != null and _lines[i].flips and not (keeps_light.is_valid() and keeps_light.call(i)):
			_values[i] = _lines[i].maximum if _values[i] == 0 else 0
			changed.emit(i)
		if _lines[i] != null and (_values[i] > 0 or not _lines[i].gain_needs_one):
			gain(i, (_lines[i].gain_per_round if (number - 1) % _lines[i].gain_every == 0 else 0) + (_lines[i].gain_burning if burning else 0) + (_lines[i].gain_resting if _rested[i] == 1 else 0) + (_lines[i].gain_tamer_struck if tamer_struck else _lines[i].gain_tamer_safe) + (_lines[i].gain_unspent if _used[i] == 0 else 0))
			_fed[i] = 0
		_used[i] = 0


## Il boss ha finito un attacco. up = chi è in piedi (1 = sì), hurt = i mostri che ha ferito,
## tamer = anche il domatore.
## aimed = chi ha attaccato (-1 = il domatore), feriti o no.
func attacked(up: PackedByteArray, hurt: PackedInt32Array = PackedInt32Array(), tamer: bool = false, aimed: PackedInt32Array = PackedInt32Array()) -> void:
	for i: int in _lines.size():
		if tamer and _lines[i] != null and _lines[i].halves_tamer_struck and _values[i] > 0 and not (keeps_calm.is_valid() and keeps_calm.call(i)):
			# La calma si dimezza (5 diventa 2).
			gain(i, -ceili(_values[i] * 0.5))
		if _lines[i] != null and i < up.size() and up[i] == 1:
			var mates: bool = Array(hurt).any(func(who: int) -> bool: return who != i)
			gain(i, _lines[i].gain_per_attack + (_lines[i].gain_mate_struck if mates else 0) + (_lines[i].gain_struck if hurt.has(i) else 0) + (_lines[i].gain_anyone_struck if tamer or not hurt.is_empty() else 0) + (_lines[i].gain_monster_struck if not hurt.is_empty() else 0) \
				+ (_lines[i].gain_others_attacked if Array(aimed).any(func(who: int) -> bool: return who != i) else 0) \
				+ (_lines[i].gain_attacked if aimed.has(i) else 0))


## La mossa di who (o il suo attacco base) ha ferito il boss. up = chi è in piedi; doubled = per chi
## vale il doppio (Follow the Leader; -1 = nessuno).
func mate_hit(who: int, up: PackedByteArray, doubled: int = -1, base: bool = false) -> void:
	for i: int in _lines.size():
		if i != who and _lines[i] != null and i < up.size() and up[i] == 1 and _feels(_lines[i]):
			gain(i, (_lines[i].gain_mate_bases if base else _lines[i].gain_mate_hits) * (2 if i == doubled else 1))


# Vero se adesso i colpi dei compagni caricano la linea.
func _feels(data: DuelLineData) -> bool:
	return data.mate_hits_state == TypeData.ElementState.NONE or (boss_has.is_valid() and boss_has.call(data.mate_hits_state))


## Il mostro who ha usato una mossa di element, che colpisca o no. baked = chi non ne prende (Terracotta).
func moved(who: int, element: TypeData, up: PackedByteArray, baked: Callable) -> void:
	if element == null or element.element_state == TypeData.ElementState.NONE:
		return
	for i: int in _lines.size():
		if _lines[i] == null or i >= up.size() or up[i] == 0:
			continue
		if i != who and _lines[i].gain_mate_moves > 0 and not baked.call(i):
			gain(i, _lines[i].gain_mate_moves)
		if _lines[i].gain_element_moves > 0 and element == _lines[i].squad_element:
			gain(i, _lines[i].gain_element_moves)


## Fine del turno del giocatore: cala chi non è stato alimentato. acted = chi ha agito.
func end_player_turn(acted: PackedByteArray = PackedByteArray()) -> void:
	for i: int in _lines.size():
		_rested[i] = 1 if i < acted.size() and acted[i] == 0 else 0
		if _lines[i] != null and _lines[i].fade > 0 and _fed[i] == 0:
			gain(i, -_lines[i].fade)
		if _lines[i] != null and _lines[i].shuts_after > 0 and _values[i] > 0 and _number >= _taken[i] + _lines[i].shuts_after:
			gain(i, -_values[i])
