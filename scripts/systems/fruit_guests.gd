class_name FruitGuests
extends RefCounted
## Chi attacca insieme al mostro grazie ai frutti: il fantasma che ripete il gesto da dove stava
## (Fantasmango), il compagno che ci mette il suo (Concedro) e quello di cui si prende la forma
## (Camamelonte). È un pezzo di SquadFruits: decide chi e
## quando, i colpi partono con gli stessi segnali della Squadra.

## Quanto resta la sagoma dopo aver colpito, e quanto prima si vede arrivare.
const LINGERS: float = 0.25
## Quanti gesti da ripetere si tengono da parte.
const MOST: int = 40
## I raggi dei fantasmi hanno un numero loro, sotto zero: non sono di nessun mostro.
const BEAM_KEYS: int = 10


## Un gesto che un fantasma ripeterà.
class Echo:
	var monster: int = -1
	var left: float = 0.0
	## Dov'era il mostro, che disegno aveva, da che parte guardava.
	var at: Vector2 = Vector2.ZERO
	var texture: Texture2D
	var pixel_size: float = 0.01
	var flip: bool = false
	var strike: Callable
	var is_beam: bool = false


var _squad: Squad
var _echoes: Array[Echo] = []
var _told: bool = false
## Per mostro: il compagno chiamato per ultimo, e fra quanto può chiamarne un altro.
var _last_mate: Dictionary[int, int] = {}
var _call_left: Dictionary[int, float] = {}
## Per mostro: il compagno di cui prenderà la forma, e l'ultimo di cui l'ha presa.
var _faces: Dictionary[int, int] = {}
var _last_face: Dictionary[int, int] = {}
## I raggi dei fantasmi accesi, e da quanto nessuno li rinnova.
var _beams: Dictionary[int, float] = {}


func _init(squad: Squad) -> void:
	_squad = squad


# --- Il fantasma ----------------------------------------------------------------

## Il mostro i ha appena attaccato: strike(volta) rifarà lo stesso da qui, tante volte quanti fantasmi ha.
func echo(i: int, made: FruitRecipe, strike: Callable, is_beam: bool = false) -> void:
	if made.ghosts <= 0 or made.spent.has(FruitRecipe.Maker.GHOST):
		return
	var sprite: Sprite3D = _squad._view_sprites[i]
	for n: int in made.ghosts:
		if _echoes.size() >= MOST:
			return
		var one: Echo = Echo.new()
		one.monster = i
		one.left = _squad.fruit_config.ghost_seconds * (n + 1)
		one.at = _squad._world_positions[i]
		one.texture = sprite.texture
		one.pixel_size = sprite.pixel_size * sprite.global_transform.basis.get_scale().y
		one.flip = sprite.flip_h
		one.strike = strike.bind(n)
		one.is_beam = is_beam
		_echoes.append(one)


## La ricetta e il colpo di un fantasma: tutto uguale, ma non ha a sua volta un fantasma e non carica
## le meccaniche del mostro.
func ghostly(volley: FruitShots.Volley) -> FruitShots.Volley:
	return as_copy(volley, volley.recipe, FruitRecipe.Maker.GHOST)


func as_copy(volley: FruitShots.Volley, recipe: FruitRecipe, maker: FruitRecipe.Maker) -> FruitShots.Volley:
	var made: FruitShots.Volley = volley.bare()
	made.recipe = recipe.clone()
	made.recipe.spent[maker] = true
	made.attack = FruitShots.nth(made.attack, 1, _squad.fruit_config.copy_elite_share)
	made.is_copy = true
	made.copies = volley.copies
	made.owner = -1
	return made


## Il numero del raggio del fantasma n del mostro i.
static func beam_key(i: int, n: int) -> int:
	return -(i * BEAM_KEYS + n + 1)


## Un fantasma (o la forma di un altro) tiene acceso il suo raggio.
func hold_ghost_beam(i: int, volley: FruitShots.Volley, n: int) -> void:
	_beams[beam_key(i, n)] = 0.0
	_squad.beam_held.emit(beam_key(i, n), volley)


# --- Il compagno ----------------------------------------------------------------

## Il prossimo compagno in campo e in piedi, a turno (turns: chi è stato l'ultimo); -1 = nessuno.
func mate_of(i: int, turns: Dictionary[int, int]) -> int:
	var count: int = _squad.monsters.size()
	var last: int = turns.get(i, i)
	for step: int in range(1, count + 1):
		var j: int = (last + step) % count
		if j != i and _is_here(j):
			turns[i] = j
			return j
	return -1


func _is_here(j: int) -> bool:
	return j < _squad.monsters.size() and not _squad._is_out(j) and not _squad._is_down(j) and _squad.monsters[j].base_shot != null


# --- La forma di un altro ---------------------------------------------------------

## Di chi il mostro i prenderà la forma al prossimo colpo; -1 = di nessuno, è solo.
func face_of(i: int) -> int:
	if not _faces.has(i) or not _is_here(_faces[i]):
		turn_face(i)
	return _faces.get(i, -1)


## Fatto: la prossima volta tocca a un altro.
func turn_face(i: int) -> void:
	_faces[i] = mate_of(i, _last_face)
	if _faces[i] < 0:
		_faces.erase(i)


## Fa quello che gli si chiede senza che i compagni ci mettano il loro e senza passare il turno della
## forma: è una risposta, non l'attacco di i.
func unmoved(i: int, attack: Callable) -> bool:
	var face: int = face_of(i)
	var last: int = _last_face.get(i, -1)
	var call_left: float = _call_left.get(i, 0.0)
	_call_left[i] = INF
	var fired: bool = attack.call()
	_call_left[i] = call_left
	for one: Array in [[_faces, face], [_last_face, last]]:
		var kept: Dictionary = one[0]
		if one[1] < 0:
			kept.erase(i)
		else:
			kept[i] = one[1]
	return fired


## Il mostro i attacca da from: ci mettono il loro anche i compagni, coi loro frutti e nella forma
## che vola. every: ogni quanto, al più, li chiama.
func call_mates(i: int, made: FruitRecipe, from: Vector2, every: float) -> void:
	if made.mates <= 0 or _call_left.get(i, 0.0) > 0.0:
		return
	_call_left[i] = every
	var called: PackedInt32Array = PackedInt32Array()
	for n: int in made.mates:
		var j: int = mate_of(i, _last_mate)
		# Con un compagno solo, da maturo non lo chiama due volte.
		if j < 0 or called.has(j):
			return
		called.append(j)
		var data: MonsterData = _squad.monsters[j]
		var attack: AttackInfo = _squad._base_attack(j, data)
		attack.damage *= data.base_shot.power
		var recipe: FruitRecipe = _squad._fruits.recipe(j)
		if recipe == null:
			recipe = FruitRecipe.make([], data.base_shot)
		recipe.fired += 1
		var start: Vector2 = _squad._fruits.start_of(i, data.base_shot, from)
		var target: Vector2 = _squad._densest_group if recipe.sky else _squad.horde.nearest_enemy_position(start, data.base_shot.reach * _squad._stat_multiplier(j, MonsterData.Stat.REACH))
		if not target.is_finite():
			continue
		var volley: FruitShots.Volley = as_copy(_squad._fruits._volley(j, recipe, attack, start, target), recipe, FruitRecipe.Maker.MATE)
		# Se ha una strada che torna, torna da chi l'ha chiamato.
		volley.owner = i
		_squad.volley_fired.emit(volley)


# --- Il tempo ---------------------------------------------------------------------

## Si chiude la partita: i gesti da ripetere si tengono stretti chi li ha chiesti.
func clear() -> void:
	_echoes = []


func forget(monster: int) -> void:
	_echoes = _echoes.filter(func(one: Echo) -> bool: return one.monster != monster)
	for n: int in BEAM_KEYS:
		_douse(beam_key(monster, n))
	_last_mate.erase(monster)
	_last_face.erase(monster)
	_faces.erase(monster)


func advance(sim_delta: float) -> void:
	for i: int in _call_left.keys():
		_call_left[i] -= sim_delta
	var k: int = 0
	while k < _echoes.size():
		var one: Echo = _echoes[k]
		var before: float = one.left
		one.left -= sim_delta
		if _squad._is_out(one.monster) or _squad._is_down(one.monster) or one.left <= -LINGERS:
			_echoes.remove_at(k)
			continue
		if before > 0.0 and one.left <= 0.0:
			one.strike.call()
		k += 1
	for key: int in _beams.keys():
		_beams[key] += sim_delta
		if _beams[key] > _squad.fruit_config.beam_tick * 2.0:
			_douse(key)
	if not _echoes.is_empty() or _told:
		_told = not _echoes.is_empty()
		_squad.ghosts_changed.emit(_echoes)


func _douse(key: int) -> void:
	if _beams.erase(key):
		_squad.beam_ended.emit(key)
