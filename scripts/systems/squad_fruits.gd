class_name SquadFruits
extends RefCounted
## I frutti che cambiano l'attacco base, la parte che riguarda la Squadra: chi ne ha mangiati,
## quali sono svegli allo stadio di adesso, e come parte il colpo cambiato. È un pezzo della
## Squadra: i segnali sono i suoi. I conti del colpo stanno in FruitRecipe, i colpi che si
## staccano dal mostro li muove FruitShots.


## Un'onda in più che deve ancora partire (la medusa con Doppianana).
class Late:
	var monster: int = -1
	var left: float = 0.0
	var radius: float = 0.0
	var attack: AttackInfo


## Un raggio che si tiene acceso (Susinferno).
class Held:
	## Quanto manca al prossimo scatto, e al prossimo che conta come un attacco (ardore, battito).
	var left: float = 0.0
	var count_left: float = 0.0
	## Da quanto nessuno lo tiene acceso.
	var idle: float = 0.0
	var lit: bool = false


var _squad: Squad
## Per mostro, i frutti nell'ordine in cui li ha mangiati, e la ricetta che ne viene (null = niente
## da cambiare).
var _eaten: Array[Array] = []
var _recipes: Array[FruitRecipe] = []
var _late: Array[Late] = []
var _held: Dictionary[int, Held] = {}


func _init(squad: Squad) -> void:
	_squad = squad


## La ricetta del mostro i; null = nessun frutto sveglio.
func recipe(i: int) -> FruitRecipe:
	return _recipes[i] if i < _recipes.size() else null


## Il mostro mangia: falso se non ha la scheda del colpo, se non c'è posto, o se il frutto è già
## maturo.
func eat(monster: int, fruit: FruitData) -> bool:
	if fruit == null or monster < 0 or monster >= _squad.monsters.size() or _squad.monsters[monster].base_shot == null or _squad.fruit_config == null:
		return false
	_make_room()
	for one: FruitRecipe.Eaten in _eaten[monster]:
		if one.fruit == fruit:
			if one.ripe:
				return false
			one.ripe = true
			refresh(monster)
			return true
	if _eaten[monster].size() >= _slots(monster):
		return false
	_eaten[monster].append(FruitRecipe.Eaten.new(fruit))
	refresh(monster)
	return true


## Se ne va col patto, o si ricomincia: a digiuno.
func forget(monster: int) -> void:
	_make_room()
	_eaten[monster] = []
	refresh(monster)


## Ha mangiato, o è cambiato lo stadio: chi non ha più posto dorme, ma non si perde.
func refresh(monster: int) -> void:
	_make_room()
	var awake: Array[FruitRecipe.Eaten] = []
	awake.assign(_eaten[monster].slice(0, _slots(monster)))
	_recipes[monster] = null if awake.is_empty() else FruitRecipe.make(awake, _squad.monsters[monster].base_shot)
	_squad.fruits_changed.emit(_eaten)


func _slots(monster: int) -> int:
	var slots: PackedInt32Array = _squad.monsters[monster].fruit_slots
	return slots[clampi(_squad._stage[monster], 0, slots.size() - 1)] if not slots.is_empty() else 0


func _make_room() -> void:
	while _eaten.size() < _squad.monsters.size():
		_eaten.append([])
		_recipes.append(null)


# --- L'attacco ------------------------------------------------------------------

## Fin dove il mostro cerca chi colpire: usual senza frutti; chi vola arriva fin dove va il colpo.
func sight(i: int, usual: float) -> float:
	var made: FruitRecipe = recipe(i)
	if made == null:
		return usual
	if made.beam:
		return made.shot.beam_length * made.long * made.beam_reach * (1.0 if made.shot.spreads else _squad._stat_multiplier(i, MonsterData.Stat.REACH))
	if made.in_flight() and made.shot.spreads:
		return made.shot.reach * made.long * _squad._stat_multiplier(i, MonsterData.Stat.AREA)
	if made.in_flight():
		return made.shot.reach * _squad._stat_multiplier(i, MonsterData.Stat.REACH)
	return usual * made.long


## Quanto dura di più l'attesa fra un attacco e l'altro.
func wait(i: int) -> float:
	var made: FruitRecipe = recipe(i)
	return made.interval if made != null else 1.0


## L'attacco che colpisce sul posto: falso = niente frutti, lo fa la Squadra come sempre.
func fire_area(i: int, shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float) -> bool:
	var made: FruitRecipe = recipe(i)
	if made == null:
		return false
	var attack: AttackInfo = _squad._base_attack(i, _squad.monsters[i])
	var target: Vector2 = b if shape == TechniqueData.Shape.LINE else _squad.horde.nearest_enemy_position(a, sight(i, size))
	var volley: FruitShots.Volley = _volley(i, made, attack, a, target)
	_squad.fruit_attack_fired.emit(attack)
	if made.in_flight():
		_squad.volley_fired.emit(volley)
		return true
	for k: int in made.copies:
		var hit: AttackInfo = FruitShots.nth(attack, k, _squad.fruit_config.copy_elite_share)
		hit.trace = AttackInfo.Trace.new()
		hit.trace.volley = volley
		hit.trace.heading = volley.heading
		hit.trace.tint = made.tint(k)
		if shape == TechniqueData.Shape.LINE:
			var side: Vector2 = Vector2.from_angle(volley.heading).orthogonal() * FruitRecipe.lane(k, made.copies) * made.shot.copy_gap * made.size
			_squad.base_area_attack_fired.emit(shape, a + side, a + side + (b - a) * made.long, size * made.size, hit)
		elif k == 0:
			_squad.base_area_attack_fired.emit(shape, a, b, size * made.long, hit)
		else:
			_late.append(_wave(i, k, size * made.long * pow(_squad.fruit_config.wave_growth, k), hit))
	attack.trace.volley = null  # l'attacco e il suo colpo si terrebbero a vicenda, in memoria
	return true


## L'attacco che vola già di suo (gli aghi): falso = niente frutti.
func fire_shot(i: int, from: Vector2, to: Vector2) -> bool:
	var made: FruitRecipe = recipe(i)
	if made == null:
		return false
	var attack: AttackInfo = _squad._shot_attack(i, _squad.monsters[i], _squad._base_damage(i))
	_squad.fruit_attack_fired.emit(attack)
	_squad.volley_fired.emit(_volley(i, made, attack, from, to))
	return true


## Il raggio, al posto degli attacchi: falso = non ce l'ha. Resta acceso finché c'è qualcuno a tiro.
func hold_beam(i: int, data: MonsterData, origin: Vector2, sim_delta: float) -> bool:
	var made: FruitRecipe = recipe(i)
	if made == null or not made.beam:
		return false
	var held: Held = _held.get(i)
	if held == null:
		held = Held.new()
		_held[i] = held
	held.idle = 0.0
	held.left -= sim_delta
	held.count_left -= sim_delta
	if held.left > 0.0:
		return true
	held.left += _squad.fruit_config.beam_tick
	var target: Vector2 = _squad._base_target(data, origin, sight(i, 0.0))
	if not target.is_finite():
		_douse(i)
		return true
	var hits: int = maxi(data.base_attack_hits, 1)
	var every: float = data.base_attack_interval * made.interval / (_squad._stat_multiplier(i, MonsterData.Stat.ATTACK_SPEED) * _squad._heartbeat_speed(i, MonsterData.Stat.ATTACK_SPEED) * hits)
	var attack: AttackInfo = _squad._base_attack(i, data)
	var volley: FruitShots.Volley = _volley(i, made, attack, origin, target)
	volley.whole = attack.damage
	volley.per_second = attack.damage * made.beam_share / every
	# Ogni tanto lo scatto vale come un attacco: carica le meccaniche, suona, e il mostro si muove.
	if held.count_left <= 0.0:
		held.count_left = maxf(held.count_left + every, 0.0)
		_squad.fruit_attack_fired.emit(attack)
		if _squad.anim_config != null:
			_squad._start_attack_pose(i, data, target - origin)
	else:
		attack.counts_struck = false
	held.lit = true
	_squad.beam_held.emit(i, volley)
	return true


func _douse(i: int) -> void:
	var held: Held = _held.get(i)
	if held != null and held.lit:
		held.lit = false
		_squad.beam_ended.emit(i)


# Chi non attacca più (a terra, in riserva, in uno scatto) o non ha più il raggio lo spegne.
func _update_beams(sim_delta: float) -> void:
	for i: int in _held.keys():
		var made: FruitRecipe = recipe(i)
		_held[i].idle += sim_delta
		if made == null or not made.beam or _squad._is_out(i) or _squad._is_down(i):
			_douse(i)
			_held.erase(i)
		elif _held[i].idle > _squad.fruit_config.beam_tick:
			_douse(i)


# L'attacco pronto: il danno e gli stati della ricetta sul colpo vero, da dove e verso dove.
func _volley(i: int, made: FruitRecipe, attack: AttackInfo, from: Vector2, to: Vector2) -> FruitShots.Volley:
	attack.damage *= made.damage
	made.fired += 1
	# Per ora c'è solo il frutto del Fuoco: ogni altro stato vuole il suo modo di stare sul colpo.
	for state: Array in made.states:
		attack.lend_burn(state[0], attack.affinity * float(state[1]))
	var volley: FruitShots.Volley = FruitShots.Volley.new()
	volley.recipe = made
	volley.shot = made.shot
	volley.attack = attack
	volley.from = from
	volley.heading = (to - from).angle() if to.is_finite() else 0.0
	volley.owner = i
	# Un'onda è un'area: la allarga l'Area, non la Portata.
	volley.reach = 1.0 if made.shot.spreads else _squad._stat_multiplier(i, MonsterData.Stat.REACH)
	volley.area = _squad._stat_multiplier(i, MonsterData.Stat.AREA)
	return volley


func _wave(i: int, k: int, radius: float, attack: AttackInfo) -> Late:
	var late: Late = Late.new()
	late.monster = i
	late.left = _squad.fruit_config.wave_gap_seconds * k
	late.radius = radius
	late.attack = attack
	return late


## Le onde in ritardo: partono da dove il mostro è adesso, se è ancora in piedi.
func advance(sim_delta: float) -> void:
	_update_beams(sim_delta)
	var k: int = 0
	while k < _late.size():
		var late: Late = _late[k]
		late.left -= sim_delta
		if late.left > 0.0:
			k += 1
			continue
		_late.remove_at(k)
		if not _squad._is_out(late.monster) and not _squad._is_down(late.monster):
			var at: Vector2 = _squad._world_positions[late.monster]
			_squad.base_area_attack_fired.emit(TechniqueData.Shape.CIRCLE, at, at, late.radius, late.attack)
