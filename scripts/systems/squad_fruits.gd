class_name SquadFruits
extends RefCounted
## I frutti che cambiano l'attacco base, la parte che riguarda la Squadra: chi ne ha mangiati,
## quali sono svegli allo stadio di adesso, e come parte il colpo cambiato. È un pezzo della
## Squadra: i segnali sono i suoi. I conti del colpo stanno in FruitRecipe, i colpi che si
## staccano dal mostro li muove FruitShots.


## Un'onda, o un morso, in più che deve ancora partire (Doppianana).
class Late:
	var monster: int = -1
	var left: float = 0.0
	var shape: TechniqueData.Shape = TechniqueData.Shape.CIRCLE
	## Da dove parte, contato dal mostro, e fin dove arriva da lì (zero = un cerchio).
	var start: Vector2 = Vector2.ZERO
	## Di un fantasma: parte da qui (INF = da dov'è il mostro).
	var fixed_at: Vector2 = Vector2.INF
	var far: Vector2 = Vector2.ZERO
	var size: float = 0.0
	var attack: AttackInfo


## Un raggio che si tiene acceso (Susinferno).
class Held:
	## Quanto manca al prossimo scatto, e al prossimo che conta come un attacco (ardore, battito).
	var left: float = 0.0
	var count_left: float = 0.0
	## Da quanto nessuno lo tiene acceso.
	var idle: float = 0.0
	var lit: bool = false
	## Come stanno i raggi: si ritira solo quando lo scatto conta come un attacco.
	var copies: Array[FruitRecipe.Copy] = []
	var made: FruitRecipe
	## Quanto manca a cambiare forma, se prende quella dei compagni.
	var face_left: float = 0.0


## Il ritmo di un mostro: da quanto non attacca, quanti attacchi di fila, quanti ne ha toccati l'ultimo
## colpo sul posto, e com'è il colpo adesso.
class Pace:
	var waited: float = INF
	var rush: int = 0
	var eaten: float = 0.0
	var now: FruitRecipe
	## Frutti a caso: l'attacco per cui valevano è partito, e da quanto sono usciti.
	var used: bool = false
	var since: float = 0.0


## Il posto del raggio nella forma di un altro, fra quelli dei fantasmi.
const FACE_BEAM: int = FruitGuests.BEAM_KEYS - 1

var _squad: Squad
## Per mostro, i frutti nell'ordine in cui li ha mangiati, e la ricetta che ne viene (null = niente
## da cambiare).
var _eaten: Array[Array] = []
var _recipes: Array[FruitRecipe] = []
var _late: Array[Late] = []
var _held: Dictionary[int, Held] = {}
var _guests: FruitGuests
var _paces: Array[Pace] = []
## Per mostro, i frutti usciti a caso per il prossimo attacco.
var _drawn: Array[Array] = []
var _dice: RandomNumberGenerator = RandomNumberGenerator.new()
## Le schede di chi cambia colpo a riserva piena: l'altra (chi salta solo allora, chi allora prende tutti).
var _calm_shots: Dictionary[BaseShotData, BaseShotData] = {}
## Sta partendo il secondo colpo di uno stesso attacco (l'altro occhio del cavalluccio).
var _second: bool = false


func _init(squad: Squad) -> void:
	_squad = squad
	_guests = FruitGuests.new(squad)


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


func close() -> void:
	_guests.clear()


## Se ne va col patto, o si ricomincia: a digiuno.
func forget(monster: int) -> void:
	_make_room()
	_guests.forget(monster)
	_late = _late.filter(func(one: Late) -> bool: return one.monster != monster)
	_douse(monster)
	_held.erase(monster)
	_squad.fruits_left.emit(monster)
	_eaten[monster] = []
	refresh(monster)


## Ha mangiato, o è cambiato lo stadio: chi non ha più posto dorme, ma non si perde.
func refresh(monster: int) -> void:
	_make_room()
	_paces[monster] = Pace.new()
	_mix(monster, [])
	if _recipes[monster] != null and _recipes[monster].draws > 0:
		_draw(monster)
	_squad.fruits_changed.emit(_eaten)


## I frutti usciti a caso per il prossimo attacco del mostro.
func drawn(monster: int) -> Array[FruitData]:
	return _drawn[monster] if monster < _drawn.size() else ([] as Array[FruitData])


# La ricetta: quelli svegli, più quelli usciti a caso. Uno che ha già per questa volta è maturo.
func _mix(monster: int, extra: Array[FruitData]) -> void:
	var mixed: Array[FruitRecipe.Eaten] = []
	for one: FruitRecipe.Eaten in _eaten[monster].slice(0, _slots(monster)):
		mixed.append(FruitRecipe.Eaten.new(one.fruit, one.ripe or extra.has(one.fruit)))
	for fruit: FruitData in extra:
		if not mixed.any(func(one: FruitRecipe.Eaten) -> bool: return one.fruit == fruit):
			mixed.append(FruitRecipe.Eaten.new(fruit))
	var fired: int = _recipes[monster].fired if _recipes[monster] != null else 0
	_recipes[monster] = null if mixed.is_empty() else FruitRecipe.make(mixed, _squad.monsters[monster].base_shot)
	if _recipes[monster] != null:
		_recipes[monster].fired = fired
	if drawn(monster) != extra:
		_drawn[monster] = extra
		_squad.fruits_drawn.emit(monster, extra)


# Esce un altro frutto a caso (o due), per l'attacco che viene.
func _draw(monster: int) -> void:
	var bag: Array[FruitData] = _squad.fruit_config.fruits.filter(func(fruit: FruitData) -> bool: return fruit.body != FruitData.Body.SURPRISE)
	var extra: Array[FruitData] = []
	for n: int in mini(_recipes[monster].draws, bag.size()):
		extra.append(bag.pop_at(_dice.randi() % bag.size()))
	_mix(monster, extra)
	var pace: Pace = _paces[monster]
	pace.now = null
	pace.used = false
	pace.since = 0.0
	var held: Held = _held.get(monster)
	if held != null:
		held.made = null
		held.copies = []


# L'attacco per cui valevano è finito: ne escono altri. Un raggio, o una scia, prima dura un po'.
func _draw_again() -> void:
	for i: int in _recipes.size():
		var made: FruitRecipe = _recipes[i]
		if made == null or made.draws <= 0 or not _paces[i].used or _squad._hits_left[i] > 0:
			continue
		if _paces[i].since >= (_squad.fruit_config.surprise_seconds if made.beam else made.shot.every):
			_draw(i)


func _slots(monster: int) -> int:
	var slots: PackedInt32Array = _squad.monsters[monster].fruit_slots
	return slots[clampi(_squad._stage[monster], 0, slots.size() - 1)] if not slots.is_empty() else 0


func _make_room() -> void:
	while _eaten.size() < _squad.monsters.size():
		_eaten.append([])
		_recipes.append(null)
		_paces.append(Pace.new())
		_drawn.append([] as Array[FruitData])


# --- L'attacco ------------------------------------------------------------------

## Fin dove il mostro cerca chi colpire: usual senza frutti; chi vola arriva fin dove va il colpo.
func sight(i: int, usual: float) -> float:
	var made: FruitRecipe = recipe(i)
	if made == null:
		return usual
	var face: int = _guests.face_of(i) if made.mimics else -1
	if face < 0:
		return _sight(i, made, usual)
	var other: float = _sight(i, made.as_form(_squad.monsters[face].base_shot), usual)
	return maxf(other, _sight(i, made, usual)) if made.own_too else other


func _sight(i: int, made: FruitRecipe, usual: float) -> float:
	if made.beam:
		return made.shot.beam_length * made.long * made.beam_reach * (1.0 if made.shot.spreads else _squad._stat_multiplier(i, MonsterData.Stat.REACH))
	if made.in_flight() and made.shot.spreads:
		return made.shot.reach * made.long * _squad._stat_multiplier(i, MonsterData.Stat.AREA)
	if made.in_flight():
		return made.shot.reach * _squad._stat_multiplier(i, MonsterData.Stat.REACH) * made.far
	return usual * (made.far if made.shot.at_target else made.long)


## Se il colpo del mostro i si stacca da lui e vola, anche quando prende la forma di un compagno.
func flies(i: int, made: FruitRecipe) -> bool:
	return made.in_flight() or (made.mimics and _guests.face_of(i) >= 0)


## Chi colpire: il nemico più vicino, o il gruppo più fitto sullo schermo per chi colpisce dal cielo.
func aim(i: int, data: MonsterData, origin: Vector2, usual: float) -> Vector2:
	var made: FruitRecipe = recipe(i)
	if made != null:
		if made.sky:
			return _squad._densest_group
		var face: int = _guests.face_of(i) if made.mimics and not made.own_too else -1
		origin = start_of(i, made.shot if face < 0 else _squad.monsters[face].base_shot, origin)
	if data.base_attack_kind == MonsterData.BaseAttack.GLANCE:
		# Lo sguardo va su chi ha meno presagi.
		return _squad.horde.nearest_enemy_position(origin, sight(i, usual), 0.0, null, true)
	return _squad._base_target(data, origin, sight(i, usual))


## Da dove parte il colpo shot del mostro i: dal domatore per chi lo difende, se no da origin. Chi di
## suo parte dal domatore, con la forma di un altro parte da sé.
func start_of(i: int, shot: BaseShotData, origin: Vector2) -> Vector2:
	if shot.from_tamer:
		return _squad._tamer_pos
	return _squad._world_positions[i] if _squad.monsters[i].base_shot.from_tamer else origin


## Quanto è più largo il colpo per la riserva del mostro (il calore dello scarabeo), entro il massimo
## che un colpo può crescere: made è la ricetta con cui parte, carica e bocconi compresi (vuota =
## quella di chi aspetta).
func heat(i: int, made: FruitRecipe = recipe(i)) -> float:
	var hot: float = _squad._gauges.base_area(i)
	return hot if made == null else minf(hot, maxf(_squad.fruit_config.size_most / made.size, 1.0))


# Il colpo vero del mostro, coi presagi di chi ne lascia e il risucchio di chi tira a sé.
func _own_attack(i: int) -> AttackInfo:
	var data: MonsterData = _squad.monsters[i]
	var attack: AttackInfo = _squad._base_attack(i, data)
	if data.base_attack_kind == MonsterData.BaseAttack.GLANCE:
		attack.omen = AttackInfo.omens_of(data, 1)
	elif data.base_attack_kind == MonsterData.BaseAttack.GULP and recipe(i).shove <= 0.0:
		# Il risucchio. Con un frutto che spinge via li sputa invece.
		attack.knockback = data.base_attack_pull
		attack.tugs_to = _squad._world_positions[i]
	_add_own(i, data, attack)
	return attack


# Quello che ognuno mette di suo nell'attacco: lo porta solo il colpo vero (AttackInfo.drop_own).
func _add_own(i: int, data: MonsterData, attack: AttackInfo) -> void:
	match data.base_attack_kind:
		MonsterData.BaseAttack.TWIN:
			_squad._eyes.raise(i, attack)
		MonsterData.BaseAttack.SPARK:
			_squad._crowd.charge(i, attack, recipe(i).in_flight() or recipe(i).beam)
		MonsterData.BaseAttack.JAB:
			attack.bubbles = 1
		MonsterData.BaseAttack.LICK:
			attack.scrapes = 1
			attack.most_struck = data.base_attack_hits
		MonsterData.BaseAttack.STOOP:
			attack.most_struck = data.base_attack_hits
		MonsterData.BaseAttack.STAB:
			attack.pricks = 1
		MonsterData.BaseAttack.SLAP:
			attack.pole = _squad._poles.hand(i)


## Un colpo che non fa niente, per chi con l'attacco fa anche altro (il figlio che si attacca, il retino
## che pesca, le braccia che tengono): coi frutti il danno lo fa il loro colpo.
func quiet(i: int) -> AttackInfo:
	var attack: AttackInfo = AttackInfo.new(0.0, _squad.monsters[i].primary_type, false)
	attack.source = i
	attack.leaves_mark = false
	return attack


# In quante volte è diviso un attacco, una dopo l'altra: per il chitone e la fregata base_attack_hits è
# quanti ne prende, per il diavolo quante spine partono insieme (together).
func _times(data: MonsterData) -> int:
	return 1 if data.base_attack_kind in [MonsterData.BaseAttack.LICK, MonsterData.BaseAttack.STOOP, MonsterData.BaseAttack.SPINES] else maxi(data.base_attack_hits, 1)


# Quanti colpi partono insieme: le braccia libere per la stella canestro, per gli altri lo dice la scheda.
func _together(i: int) -> int:
	return _squad._mouths.arms(i) if _squad.monsters[i].base_attack_kind == MonsterData.BaseAttack.HUG else _squad.monsters[i].base_shot.together


## Quanto dura di più l'attesa fra un attacco e l'altro.
func wait(i: int) -> float:
	var made: FruitRecipe = recipe(i)
	if made == null:
		return 1.0
	return _asked_wait(i, made) * _slowed(i, made)


func _asked_wait(i: int, made: FruitRecipe) -> float:
	return made.interval * made.rushed(_paces[i].rush)


# Tanti colpi, tante volte al secondo, non si distinguono più e pesano: c'è un tetto. Quanto si
# aspetta di più per starci sotto; quel danno non si perde, va nei colpi (_attack_now).
func _slowed(i: int, made: FruitRecipe) -> float:
	if made.beam:
		return 1.0
	var data: MonsterData = _squad.monsters[i]
	var least: float = minf(made.count() * maxi(_times(data), _together(i)) / (_squad.fruit_config.strikes_most * _usual(i, data, made)), 1.0)
	return maxf(least / _asked_wait(i, made), 1.0)


# La ricetta con cui parte questo attacco: carica, fila e bocconi compresi. I colpi dopo il primo di
# una raffica sono come il primo.
func _attack_now(i: int) -> FruitRecipe:
	var made: FruitRecipe = recipe(i)
	if made == null:
		return null
	made.fired += 1
	var pace: Pace = _paces[i]
	if pace.now == null or _squad._hits_left[i] <= 0:
		if pace.waited > wait(i) * _squad.monsters[i].base_attack_interval + _squad.fruit_config.rush_rest:
			pace.rush = 0
		pace.rush += 1 if made.rush_step > 0.0 else 0
		pace.now = made.tuned(clampf(pace.waited / _squad.fruit_config.wait_seconds, 0.0, 1.0), pace.eaten, _squad.fruit_config.size_most)
		pace.eaten = 0.0
		pace.used = true
		var slowed: float = _slowed(i, made)
		if slowed > 1.0:
			pace.now = pace.now.clone()
			pace.now.damage *= slowed
	pace.waited = 0.0
	pace.now.fired = made.fired
	return pace.now


## Il colpo di un frutto ha toccato qualcuno: chi colpisce sul posto si ricorda quanti.
func touched(attack: AttackInfo, count: int) -> void:
	var i: int = attack.source
	if i < 0 or i >= _paces.size() or attack.trace.flight != null or not attack.trace.runs or _recipes[i] == null or attack.elite_multiplier < 1.0:
		return
	var steady: bool = _recipes[i].beam or _recipes[i].shot.keeps_trail
	_paces[i].eaten += count * (_squad.fruit_config.steady_touch if steady else 1.0)


## L'attacco che colpisce sul posto: falso = niente frutti, lo fa la Squadra come sempre. a = da dove
## parte, b = fin dove arriva (il nemico, per chi colpisce lì). boost e wider: quanto è più forte e
## più largo solo il colpo vero (la carica della talpa). carry: chi porta il colpo fin lì (il fango che
## vola in alto), se non si stacca già per un frutto: riceve da dove parte, dove cadono i colpi, quanto
## sono larghi e cosa fare quando arrivano. flung: si stacca comunque (il sasso calciato dal casuario).
func fire_area(i: int, shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, boost: float = 1.0, wider: float = 1.0, carry: Callable = Callable(), flung: bool = false) -> bool:
	var made: FruitRecipe = _attack_now(i)
	if made == null:
		return false
	if not _second and made.mimics and carry.is_valid() and _squad.monsters[i].base_attack_kind == MonsterData.BaseAttack.CROSSING:
		# Chi attraversa parte dal bordo: la forma di un altro la lancia passando in mezzo. Se neanche da
		# lì arriva a qualcuno, è il suo attacco.
		carry.call(a, PackedVector2Array(), 0.0, func() -> void:
			if not _wear_face(i, made, _squad._world_positions[i], boost, wider) and not made.own_too:
				fire_area(i, shape, a, b, size, boost, wider))
		if not made.own_too:
			return true
	elif not _second and _wear_face(i, made, a, boost, wider):
		return true
	# La Squadra ha contato il calore senza la carica e i bocconi di questo attacco.
	size *= heat(i, made) / heat(i)
	var attack: AttackInfo = _own_attack(i)
	var around: bool = shape == TechniqueData.Shape.CIRCLE and not made.shot.at_target
	var target: Vector2 = _squad.horde.nearest_enemy_position(a, sight(i, size)) if around else b
	var volley: FruitShots.Volley = _volley(i, made, attack, a, target)
	volley.boost = boost
	volley.wider = wider
	if made.sky and _squad.monsters[i].base_attack_kind == MonsterData.BaseAttack.TWIN:
		volley.drop_at = b  # due occhi, due posti
	if not _second:
		_squad.fruit_attack_fired.emit(attack)
		_guests.call_mates(i, made, a, _between(i, _squad.monsters[i], made) * 0.8)
	if made.in_flight() or flung:
		if made.in_flight():
			attack.damage *= made.shot.power
		_launch(i, volley)
		return true
	volley.whole = attack.damage
	attack.damage *= boost
	if made.ghosts > 0:
		var ghost: FruitShots.Volley = _guests.ghostly(volley)
		_guests.echo(i, made, func(_n: int) -> void: _deliver(i, ghost, shape, a, b, size, 1.0, true, carry))
	_deliver(i, volley, shape, a, b, size, wider, false, carry)
	return true


## Il secondo colpo dello stesso attacco: con la carica e i bocconi del primo, e non conta da solo.
func fire_second(i: int, a: Vector2, b: Vector2, size: float) -> void:
	var left: int = _squad._hits_left[i]
	_squad._hits_left[i] = maxi(left, 1)
	_second = true
	fire_area(i, TechniqueData.Shape.CIRCLE, a, b, size)
	_second = false
	_squad._hits_left[i] = left


## Il mostro i adesso colpisce con la forma dell'attacco di un compagno, e solo con quella.
func is_masked(i: int) -> bool:
	var made: FruitRecipe = recipe(i)
	return made != null and made.mimics and not made.own_too and _guests.face_of(i) >= 0


# I colpi sul posto: subito, o quando arrivano se qualcuno li porta fin lì.
func _deliver(i: int, volley: FruitShots.Volley, shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, wider: float, ghost: bool, carry: Callable) -> void:
	var land: Callable = func() -> void:
		_strike_spot(i, volley, shape, a, b, size, wider, ghost)
		if volley.attack.trace != null:
			volley.attack.trace.volley = null  # l'attacco e il suo colpo si terrebbero a vicenda, in memoria
	if not carry.is_valid():
		land.call()
		return
	var spots: PackedVector2Array = PackedVector2Array()
	for copy: FruitRecipe.Copy in volley.copies:
		spots.append(a + (b - a).rotated(copy.turn) + FruitShots.sideways(volley, copy))
	carry.call(a, spots, size * maxf(volley.recipe.size, volley.shot.least_size), land)


## Un attacco in più, che risponde a qualcosa (Braccio destro): coi frutti com'è, ma non conta per
## carica, fila e bocconi, né per i frutti a caso.
func answer(i: int, a: Vector2, b: Vector2, size: float) -> bool:
	var made: FruitRecipe = recipe(i)
	if made == null:
		return false
	var kept: Pace = _paces[i]
	var fired: int = made.fired
	_paces[i] = Pace.new()
	_paces[i].waited = 0.0
	_paces[i].rush = kept.rush - 1 if made.rush_step > 0.0 else kept.rush
	var fires: bool = _guests.unmoved(i, fire_area.bind(i, TechniqueData.Shape.CIRCLE, a, b, size))
	_paces[i] = kept
	made.fired = fired
	return fires


# Nella forma dell'attacco di un compagno, col danno e i frutti di questo mostro e il segno
# dell'altro. Vero = è questo il suo attacco; falso = è solo, o fa anche il suo.
func _wear_face(i: int, made: FruitRecipe, from: Vector2, boost: float = 1.0, wider: float = 1.0) -> bool:
	var face: int = _guests.face_of(i) if made.mimics else -1
	if face < 0:
		return false
	var form: FruitRecipe = made.as_form(_squad.monsters[face].base_shot)
	var start: Vector2 = start_of(i, form.shot, from)
	var target: Vector2 = _squad._densest_group if form.sky else _squad.horde.nearest_enemy_position(start, _sight(i, form, 0.0))
	if not target.is_finite():
		return false
	var attack: AttackInfo = _faced(i, face)
	attack.damage *= _together(i)
	var volley: FruitShots.Volley = _volley(i, form, attack, start, target)
	_guests.turn_face(i)
	if made.own_too:
		# Quello vero resta il suo.
		volley = _guests.as_copy(volley, form, FruitRecipe.Maker.MATE)
		volley.owner = i
		_squad.volley_fired.emit(volley)
		return false
	volley.boost = boost
	volley.wider = wider
	_squad.fruit_attack_fired.emit(volley.attack)
	_guests.call_mates(i, made, from, _between(i, _squad.monsters[i], made) * 0.8)
	_launch(i, volley)
	return true


# Il colpo del mostro i, dell'elemento del compagno face.
func _faced(i: int, face: int) -> AttackInfo:
	var data: MonsterData = _squad.monsters[i]
	var attack: AttackInfo = _own_attack(i)
	attack.damage *= data.base_shot.power
	attack.attack_type = _squad.monsters[face].primary_type
	return attack


# Un attacco che vola parte; il suo fantasma lo rifà dopo.
func _launch(i: int, volley: FruitShots.Volley) -> void:
	if volley.recipe.ghosts > 0:
		var ghost: FruitShots.Volley = _guests.ghostly(volley)
		_guests.echo(i, volley.recipe, func(_n: int) -> void: _squad.volley_fired.emit(ghost))
	_squad.volley_fired.emit(volley)


# Tutti i colpi sul posto di un attacco. ghost: parte da dove stava, non da dov'è adesso.
func _strike_spot(i: int, volley: FruitShots.Volley, shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, wider: float, ghost: bool) -> void:
	var made: FruitRecipe = volley.recipe
	var attack: AttackInfo = volley.attack
	var around: bool = shape == TechniqueData.Shape.CIRCLE and not made.shot.at_target
	var share: float = 1.0 if ghost else _squad.fruit_config.copy_elite_share
	# Dove colpisce ognuno: serve al picciolo.
	var ends: PackedVector2Array = PackedVector2Array()
	for k: int in volley.copies.size():
		var copy: FruitRecipe.Copy = volley.copies[k]
		var hit: AttackInfo = attack.with_damage(attack.damage) if ghost else FruitShots.nth(attack, k, share)
		if k > 0:
			hit.damage = volley.whole_damage()
		volley.mark(hit, volley.heading + copy.turn).tint = made.tint(k)
		hit.single_target = volley.shot.one_only and made.size <= 1.0 and not made.drills
		var side: Vector2 = FruitShots.sideways(volley, copy)
		var reach: Vector2 = (b - a).rotated(copy.turn)
		if shape == TechniqueData.Shape.LINE:
			_squad.base_area_attack_fired.emit(shape, a + side, a + side + reach * made.long, size * made.size, hit)
			ends.append(a + side + reach * made.long * 0.6)
		elif not around and shape == TechniqueData.Shape.CIRCLE:
			_squad.base_area_attack_fired.emit(shape, a + reach + side, a + reach + side, size * maxf(made.size, made.shot.least_size) * (wider if k == 0 else 1.0), hit)
			ends.append(a + reach + side)
		else:
			# Un'onda o un morso: gli altri partono dopo, un po' più lunghi.
			var start: Vector2 = FruitShots.wave_start(volley, copy, _squad.fruit_config) if around else Vector2.from_angle(volley.heading).orthogonal() * copy.aside * made.shot.copy_gap
			var grown: float = made.long * pow(_squad.fruit_config.wave_growth, copy.order)
			var far: Vector2 = reach * grown
			var broad: float = size * grown if around else maxf(size, minf(size * made.long, _squad.fruit_config.widest_cone))
			if copy.order == 0:
				_squad.base_area_attack_fired.emit(shape, a + start, a + start + far, broad, hit)
			else:
				_late.append(_wave(i, copy.order, shape, start, far, broad, hit))
				if ghost:
					_late[-1].fixed_at = a
			ends.append(a + start + far * 0.6)
	for k: int in volley.copies.size():
		if volley.copies[k].tied_to > k:
			_squad.stem_wanted.emit(volley.bare(), ends[k], ends[volley.copies[k].tied_to])


## L'attacco che vola già di suo (gli aghi): falso = niente frutti.
func fire_shot(i: int, from: Vector2, to: Vector2) -> bool:
	var made: FruitRecipe = _attack_now(i)
	if made == null:
		return false
	if _wear_face(i, made, from):
		return true
	var attack: AttackInfo = _squad._shot_attack(i, _squad.monsters[i], _squad._base_damage(i))
	_squad.fruit_attack_fired.emit(attack)
	_guests.call_mates(i, made, from, _between(i, _squad.monsters[i], made) * 0.8)
	_launch(i, _volley(i, made, attack, from, to))
	return true


## Un pezzo di scia (la lumaca), da from a to: falso = niente frutti. È fatta di rovi veri anche la
## seconda, che finisce nello stesso gruppo della prima.
func lay_trail(i: int, from: Vector2, to: Vector2, width: float, sting: float, seconds: float) -> bool:
	var made: FruitRecipe = _attack_now(i)
	if made == null:
		return false
	var attack: AttackInfo = _squad._base_attack(i, _squad.monsters[i])
	var volley: FruitShots.Volley = _volley(i, made, attack, from, to)
	volley.whole = attack.damage * made.shot.power
	for k: int in volley.copies.size():
		# Ogni pezzo ha il suo colpo: volley.attack resta fuori, e non si tengono a vicenda in memoria.
		var hit: AttackInfo = attack.with_damage(attack.damage) if k == 0 else FruitShots.nth(attack, k, _squad.fruit_config.copy_elite_share)
		volley.mark(hit, volley.heading).tint = made.tint(k)
		# Le scie in più stanno sempre una accanto all'altra, anche quelle a ventaglio.
		var side: Vector2 = Vector2.from_angle(volley.heading).orthogonal() * FruitRecipe.lane(k, volley.copies.size()) * made.shot.copy_gap * made.size
		_squad.trail_dropped.emit(from + side, to + side, width * made.size, hit, sting * wait(i), seconds)
		if made.ghosts > 0:
			# Il fantasma ricalca la scia.
			var again: AttackInfo = FruitShots.nth(volley.attack, 1, _squad.fruit_config.copy_elite_share)
			_guests.echo(i, made, func(_n: int) -> void: _squad.trail_dropped.emit(from + side, to + side, width * made.size, again.with_damage(again.damage), sting * wait(i), seconds))
	return true


## I pezzi che si staccano da chi lascia una scia, quando ha una strada: partono verso il nemico più
## vicino, uno ogni tanto, anche da fermo.
func throw_from_trail(i: int, data: MonsterData, origin: Vector2, sim_delta: float) -> void:
	var made: FruitRecipe = recipe(i)
	if made == null:
		return
	var masked: bool = made.mimics and _guests.face_of(i) >= 0
	if not (made.in_flight() or made.mates > 0 or masked):
		return
	_squad._attack_timer[i] -= sim_delta
	if _squad._attack_timer[i] > 0.0:
		return
	if not made.in_flight() and not masked:
		# Non lancia niente di suo, ma il compagno chiamato sì.
		_squad._attack_timer[i] += _between(i, data, made)
		_guests.call_mates(i, made, origin, 0.0)
		return
	var target: Vector2 = aim(i, data, origin, 0.0)
	if not target.is_finite():
		_squad._attack_timer[i] = Squad.RETRY_INTERVAL
		return
	made = _attack_now(i)
	_squad._attack_timer[i] += _between(i, data, made)
	if masked:
		if _wear_face(i, made, origin):
			_pose(i, data, target - origin)
			return
		if made.own_too and not made.in_flight():
			# La scia ce l'ha comunque: il colpo suo, in più, è un pezzo che se ne stacca.
			made = made.as_form(made.shot)
		if not made.in_flight():
			return
	_guests.call_mates(i, made, origin, 0.0)
	var attack: AttackInfo = _squad._base_attack(i, data)
	attack.damage *= made.shot.power
	_squad.fruit_attack_fired.emit(attack)
	_launch(i, _volley(i, made, attack, origin, target))
	_pose(i, data, target - origin)


func _pose(i: int, data: MonsterData, along: Vector2) -> void:
	if _squad.anim_config != null:
		_squad._start_attack_pose(i, data, along)


# Secondi di gioco fra un attacco e l'altro, per chi non segue l'attesa della Squadra.
func _between(i: int, data: MonsterData, made: FruitRecipe) -> float:
	return _usual(i, data, made) * wait(i)


## Secondi di gioco fra un attacco del mostro i e l'altro, coi frutti che ha.
func between(i: int) -> float:
	return _between(i, _squad.monsters[i], recipe(i)) / maxf(_squad._haste, 0.01)


# Senza frutti.
func _usual(i: int, data: MonsterData, made: FruitRecipe) -> float:
	var usual: float = made.shot.every if made.shot.every > 0.0 else data.base_attack_interval
	return usual / (_squad._stat_multiplier(i, MonsterData.Stat.ATTACK_SPEED) * _squad._heartbeat_speed(i, MonsterData.Stat.ATTACK_SPEED))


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
	# Una raffica a metà finisce qui: tolto il raggio si ricomincia da capo.
	_squad._hits_left[i] = 0
	held.left -= sim_delta
	held.count_left -= sim_delta
	if held.left > 0.0:
		return true
	held.left += _squad.fruit_config.beam_tick
	var target: Vector2 = aim(i, data, origin, 0.0)
	if not target.is_finite():
		_douse(i)
		return true
	if held.count_left <= 0.0 or held.made == null:
		held.made = _attack_now(i)
	made = held.made
	var every: float = _between(i, data, made) / _times(data)
	var attack: AttackInfo = _own_attack(i)
	attack.damage *= made.shot.power
	var face: int = _face_of_beam(i, held, made)
	if face >= 0 and not made.own_too:
		attack = _faced(i, face)
	var worn: FruitRecipe = made if face < 0 or made.own_too else made.as_form(_squad.monsters[face].base_shot)
	attack.damage *= _together(i)
	var volley: FruitShots.Volley = _volley(i, worn, attack, start_of(i, worn.shot, origin), target)
	volley.whole = attack.damage
	volley.per_second = attack.damage * made.beam_share / every * _squad._haste
	if held.copies.is_empty() or held.count_left <= 0.0:
		held.copies = volley.copies
	volley.copies = held.copies
	# Ogni tanto lo scatto vale come un attacco: carica le meccaniche, suona, e il mostro si muove.
	if held.count_left <= 0.0:
		held.count_left = maxf(held.count_left + every, 0.0)
		volley.burst = attack.damage * made.beam_share * data.burrow_spike_damage_bonus * _squad._spend_burrow(i)
		_squad.fruit_attack_fired.emit(attack)
		_guests.call_mates(i, made, origin, every * 0.8)
		if data.battery_sparks > 0:
			_squad._charge_battery(i, data)
		if _squad.anim_config != null:
			_squad._start_attack_pose(i, data, target - origin)
		_squad._charges.counted(i)
	else:
		attack.counts_struck = false
		attack.drop_own()
	# Chi risucchia lo fa piano, a ogni scatto: in tutto quanto un boccone.
	if attack.tugs_to.is_finite():
		attack.knockback *= minf(_squad.fruit_config.beam_tick / every, 1.0)
	held.lit = true
	if face >= 0 and made.own_too:
		var form: FruitRecipe = made.as_form(_squad.monsters[face].base_shot)
		var other: FruitShots.Volley = _guests.as_copy(_volley(i, form, _faced(i, face), start_of(i, form.shot, origin), target), form, FruitRecipe.Maker.MATE)
		other.owner = i
		other.per_second = volley.per_second
		_guests.hold_ghost_beam(i, other, FACE_BEAM)
	if made.ghosts > 0:
		var ghost: FruitShots.Volley = _guests.ghostly(volley)
		ghost.per_second = volley.per_second
		_guests.echo(i, made, func(n: int) -> void: _guests.hold_ghost_beam(i, ghost, n), true)
	_squad.beam_held.emit(i, volley)
	return true


# Di chi è la forma del raggio: cambia ogni tanto, non a ogni scatto. -1 = la sua.
func _face_of_beam(i: int, held: Held, made: FruitRecipe) -> int:
	if not made.mimics:
		return -1
	held.face_left -= _squad.fruit_config.beam_tick
	if held.face_left < 0.0:
		held.face_left += _squad.fruit_config.surprise_seconds
		if held.face_left > 0.0 and held.lit:
			_guests.turn_face(i)
	return _guests.face_of(i)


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
	made.dress(attack, _squad.stats_config.time_factor(attack.affinity) if _squad._is_wide() else 1.0)
	var volley: FruitShots.Volley = FruitShots.Volley.new()
	volley.recipe = made
	volley.shot = _shot_now(i, made.shot)
	volley.attack = attack
	volley.from = from
	volley.heading = (to - from).angle() if to.is_finite() else 0.0
	volley.distance = from.distance_to(to) if to.is_finite() else 0.0
	volley.owner = i
	if made.sky:
		volley.drop_at = _squad._densest_group if _squad._densest_group.is_finite() else to
	volley.copies = made.arrange(_squad.fruit_config.stem_lane, _squad.fruit_config.wave_most)
	# Un'onda è un'area: la allarga l'Area, non la Portata.
	volley.reach = 1.0 if made.shot.spreads else _squad._stat_multiplier(i, MonsterData.Stat.REACH) * (1.0 if made.beam else made.far)
	volley.heat = heat(i, made)
	volley.area = _squad._stat_multiplier(i, MonsterData.Stat.AREA) * volley.heat
	return volley


# La scheda con cui parte adesso: a riserva piena c'è chi salta, e chi prende tutti quelli dentro.
func _shot_now(i: int, shot: BaseShotData) -> BaseShotData:
	var full: bool = shot == _squad.monsters[i].base_shot and _squad._gauges.is_full(i)
	if shot.broad_full and full:
		if not _calm_shots.has(shot):
			var broad: BaseShotData = shot.duplicate()
			broad.one_only = false
			_calm_shots[shot] = broad
		return _calm_shots[shot]
	if not shot.jumps_full or full:
		return shot
	if not _calm_shots.has(shot):
		var calm: BaseShotData = shot.duplicate()
		calm.jumps = 0
		calm.beam_chains = false
		_calm_shots[shot] = calm
	return _calm_shots[shot]


func _wave(i: int, order: float, shape: TechniqueData.Shape, start: Vector2, far: Vector2, size: float, attack: AttackInfo) -> Late:
	var late: Late = Late.new()
	late.monster = i
	late.left = _squad.fruit_config.wave_gap_seconds * order
	late.shape = shape
	late.start = start
	late.far = far
	late.size = size
	late.attack = attack
	return late


## Le onde in ritardo: partono da dove il mostro è adesso, se è ancora in piedi.
func advance(sim_delta: float) -> void:
	for pace: Pace in _paces:
		pace.waited += sim_delta
		pace.since += sim_delta
	_draw_again()
	_update_beams(sim_delta)
	_guests.advance(sim_delta)
	var k: int = 0
	while k < _late.size():
		var late: Late = _late[k]
		late.left -= sim_delta
		if late.left > 0.0:
			k += 1
			continue
		_late.remove_at(k)
		if not _squad._is_out(late.monster) and not _squad._is_down(late.monster):
			var at: Vector2 = (late.fixed_at if late.fixed_at.is_finite() else _squad._world_positions[late.monster]) + late.start
			_squad.base_area_attack_fired.emit(late.shape, at, at + late.far, late.size, late.attack)
