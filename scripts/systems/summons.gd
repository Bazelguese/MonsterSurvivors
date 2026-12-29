class_name SummonSystem
extends Node3D
## Sistema Evocazioni (passo M25 del piano delle mosse: Sproutlings della
## lumaca, Shadow Brood del tasso; MOSSE.md, gesto 16). Tiene le creature
## evocate: piccole alleate che per qualche secondo danno la caccia da sole ai
## nemici dentro il cerchio mirato e li mordono. Non sono nemici (nessuno le
## colpisce) e non sono nodi: sono array di dati aggiornati in un ciclo solo e
## disegnati con un MultiMesh per sprite (con le loro ombre), creati all'avvio
## e riusati, come l'orda e i proiettili. Gli sprite stanno in piedi girati
## verso la camera e seguono la sua inclinazione e la sua rotazione
## (CameraConfig.sprite_basis); le ombre restano fisse nel mondo.
##
## L'evocazione arriva dal combattimento (summon_requested), col colpo già
## pronto (bonus di raffica, classe, passive). I morsi colpiscono con la
## funzione di domanda dell'orda hit_first_enemy (il nemico più vicino che il
## morso tocca); la creatura grande della Forma e gli scoppi del Finale con un
## colpo ad area (area_damage_requested). Le prede si cercano con
## nearest_enemy_position. Con una mappa le creature girano attorno agli ostacoli
## (ShortPath) e lasciano la preda che a piedi non raggiungono. Le morti
## arrivano col segnale enemies_defeated_by dell'orda: per Sproutlings ogni
## nemico ucciso da un morso fa nascere una creatura nuova. Il prezzo in vita di Shadow Brood va al domatore col
## segnale tamer_life_cost_requested. Tempi in secondi di gioco (sim_speed).

## Un colpo ad area (lo scoppio del Finale, il morso della creatura grande).
signal area_damage_requested(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo)
## Da far vedere ad AttackEffects: lo scoppio quando una creatura sparisce
## (Finale) e il morso della creatura grande.
signal hit_area_shown(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, color: Color, vfx: TechniqueData.Vfx, sheet: VfxSheet)
## Il prezzo in vita di un'evocazione (Shadow Brood): la quota della vita
## massima che il domatore paga (Tamer.on_life_cost_requested).
signal tamer_life_cost_requested(fraction: float)
## Una creatura è nata in at (al lancio o uccidendo): la nuvoletta di polvere
## di raggio radius (AttackEffects.on_summon_born).
signal summon_born(at: Vector2, radius: float, color: Color)
## Quante creature ci sono in campo (per l'overlay e le prove).
signal summons_changed(count: int)
## Dove sono adesso, e di che evocazione è ognuna (Strofina tutto).
signal summons_moved(positions: PackedVector2Array, groups: PackedInt64Array)

## Numeri per istanza nel buffer del corpo: 12 di posizione/forma, 4 di
## colore (la tinta), 4 di dato extra (colore del contorno, quanto si accende).
const BODY_STRIDE: int = 20
## Numeri per istanza nel buffer delle ombre (solo posizione/forma).
const SHADOW_STRIDE: int = 12
const NO_ENEMY: Vector2 = Vector2(INF, INF)
## Un passo minimo di corsa sotto il quale la creatura non si gira.
const TURN_MIN_STEP: float = 0.0005
## Contro un ostacolo: se di un passo ne resta meno di questa parte, è ferma.
const STOPPED_SHARE: float = 0.05
## Quanto oltre l'ultima preda guardata si chiede la prossima.
const NEXT_PREY: float = 0.001

@export var config: SummonsConfig
## Per l'inclinazione di partenza della camera (poi arriva da tilt_changed).
@export var camera_config: CameraConfig
## Le ombre a terra (come quelle di mostri e domatore).
@export var shade_config: SpriteShadeConfig
## Le colline (vuoto = tutto piatto).
@export var terrain: TerrainData
## La mappa: le creature nascono su un punto libero e camminano fermandosi contro gli
## ostacoli e scivolandoci lungo (vuoto = dove capita, come sempre).
@export var map_shape: MapShape
## Per le funzioni di domanda (nearest_enemy_position, hit_first_enemy).
@export var horde: Horde

## Un'evocazione: le creature di un lancio.
class SummonGroup:
	var id: int = 0
	var technique: TechniqueData
	## Il colpo di lancio (fa reagire: il primo morso) e quello dei morsi dopo.
	var launch: AttackInfo
	var bite: AttackInfo
	var first_bite_done: bool = false
	var monster: int = AttackInfo.SOURCE_NONE
	## Il centro della caccia (il punto mirato, o il domatore con follows_tamer).
	var home: Vector2 = Vector2.ZERO
	var radius: float = 0.0
	var follows_tamer: bool = false
	var seconds_left: float = 0.0
	## Quanto si è già allungata mangiando (Shadow Brood).
	var fed: float = 0.0
	var max_alive: int = 0
	var multiplies: bool = false
	var big: bool = false
	## Quanto è alta una creatura e quanto arriva il morso.
	var size: float = 0.0
	var reach: float = 0.0
	var speed: float = 0.0
	var bite_seconds: float = 0.0
	var burst: AttackInfo
	var burst_radius: float = 0.0
	var color: Color = Color.WHITE
	var tint: Color = Color.WHITE
	var faces_right: bool = false
	var sprite: Texture2D
	## Larghezza / altezza dello sprite.
	var aspect: float = 1.0
	## Come si vede un morso (la variante e il foglio della mossa: il morso).
	var vfx: TechniqueData.Vfx = TechniqueData.Vfx.AUTO
	var sheet: VfxSheet
	## Quante creature sono nate uccidendo (per le prove).
	var born: int = 0
	var ended: bool = false

## La strada di una creatura attorno agli ostacoli della mappa.
class Walk:
	## I punti da toccare prima di andare dritta dove deve; vuoto = ci va già dritta.
	var corners: PackedVector2Array = PackedVector2Array()
	## I posti che non raggiunge, e fino a quando se lo ricorda.
	var lost: PackedVector2Array = PackedVector2Array()
	var lost_until: PackedFloat64Array = PackedFloat64Array()
	## Lo stesso per il suo posto di riposo, che non c'entra con le prede.
	var rest_lost: Vector2 = NO_ENEMY
	var rest_lost_until: float = 0.0
	## Quante prede può ancora cercare per questa scelta, e se aspetta il suo turno per farne una.
	var tries: int = 0
	var waits: bool = false

var _sim_speed: float = 1.0
var _tamer_pos: Vector2 = Vector2.ZERO
var _view_tilt: float = 45.0
var _view_turn: float = 0.0
var _right: Vector3 = Vector3.RIGHT
var _up: Vector3 = Vector3.UP
var _groups: Array[SummonGroup] = []
var _next_group: int = 0
# Le creature, una per indice (array di dati, come l'orda).
var _group: Array[SummonGroup] = []
var _was_told: bool = false
var _pos: PackedVector2Array = PackedVector2Array()
## Dove sta quando non ha prede, rispetto al centro della caccia.
var _spot: PackedVector2Array = PackedVector2Array()
var _target: PackedVector2Array = PackedVector2Array()
var _retarget: PackedFloat32Array = PackedFloat32Array()
var _bite_left: PackedFloat32Array = PackedFloat32Array()
var _age: PackedFloat32Array = PackedFloat32Array()
## -1 = in campo; altrimenti da quanti secondi sta sparendo.
var _gone: PackedFloat32Array = PackedFloat32Array()
var _flip: PackedFloat32Array = PackedFloat32Array()
var _flash: PackedFloat32Array = PackedFloat32Array()
var _hop: PackedFloat32Array = PackedFloat32Array()
## La strada di ognuna: vuoto (null) finché non serve, e senza mappa sempre.
var _walks: Array[Walk] = []
# Con una mappa: i secondi di gioco, per dimenticare i posti che non si raggiungevano; quante
# strade si possono ancora cercare in questo passo, fra tutte; e quante se ne sono cercate (per le
# prove).
var _clock: float = 0.0
var _searches_left: int = 0
var _searches: int = 0
# Sprite -> la sua voce (vedi _look): i MultiMesh di corpo e ombra, il
# materiale dell'ombra, gli ultimi buffer scritti e quante creature.
var _looks: Dictionary = {}
var _last_count: int = -1


func _ready() -> void:
	if camera_config != null:
		_view_tilt = camera_config.tilt_degrees
	_set_view()
	for sprite: Texture2D in config.sprites:
		_look(sprite)


func _process(delta: float) -> void:
	step(delta * _sim_speed)
	_draw()


## Un passo del ciclo delle creature, di sim_delta secondi di gioco (lo usa
## _process; le prove lo chiamano per misurare il tempo a frame).
func step(sim_delta: float) -> void:
	for group: SummonGroup in _groups:
		group.seconds_left -= sim_delta
		if group.seconds_left <= 0.0:
			group.ended = true
		if group.follows_tamer:
			group.home = _tamer_pos
	_update_creatures(sim_delta)
	_separate()
	var k: int = 0
	while k < _groups.size():
		if _groups[k].ended and not _has_creatures(_groups[k]):
			_groups.remove_at(k)
		else:
			k += 1
	if _pos.size() != _last_count:
		_last_count = _pos.size()
		summons_changed.emit(_last_count)
	if not _pos.is_empty() or _was_told:
		_was_told = not _pos.is_empty()
		var owners: PackedInt64Array = PackedInt64Array()
		for creature: SummonGroup in _group:
			owners.append(creature.get_instance_id())
		summons_moved.emit(_pos, owners)


## Da collegare al segnale summon_requested del combattimento: un'evocazione
## lanciata da monster (slot del mostro), mirata in center con raggio radius
## (già cresciuto con l'Area e i bonus del lancio). attack: il colpo di lancio.
func on_summon_requested(technique: TechniqueData, attack: AttackInfo, monster: int, _origin: Vector2, center: Vector2, radius: float) -> void:
	var group: SummonGroup = SummonGroup.new()
	group.id = _next_group
	_next_group += 1
	group.technique = technique
	group.monster = monster
	group.follows_tamer = technique.follows_tamer
	group.home = _tamer_pos if group.follows_tamer else center
	group.radius = radius
	group.seconds_left = technique.duration
	group.big = technique.summon_big > 0.0
	var count: int = maxi(technique.summon_count, 1)
	group.max_alive = 1 if group.big else maxi(technique.summon_max, count)
	group.multiplies = technique.summon_multiply and not group.big
	group.size = technique.summon_size * (technique.summon_big if group.big else 1.0)
	group.reach = technique.hit_radius * (technique.summon_big if group.big else 1.0)
	group.speed = technique.summon_speed
	group.bite_seconds = technique.summon_bite_seconds
	# La creatura grande morde come tutte le piccole insieme.
	var bite_damage: float = attack.damage * (count if group.big else 1)
	group.launch = attack
	if group.big:
		group.launch = _copy(attack, bite_damage, attack.can_react)
	group.bite = _copy(attack, bite_damage, false)
	if technique.summon_burst > 0.0 and technique.summon_burst_size > 0.0:
		group.burst = _copy(attack, bite_damage * technique.summon_burst, false)
		group.burst.knockback = 0.0
		group.burst_radius = group.reach * technique.summon_burst_size
	group.color = technique.type.color if technique.type != null else Color.WHITE
	group.tint = technique.summon_tint
	group.faces_right = technique.summon_faces_right
	group.sprite = technique.summon_sprite
	if group.sprite != null and group.sprite.get_height() > 0:
		group.aspect = float(group.sprite.get_width()) / group.sprite.get_height()
	group.vfx = technique.vfx
	group.sheet = technique.vfx_sheet
	_groups.append(group)
	# Il prezzo in vita (Shadow Brood), pagato al lancio.
	if technique.tamer_life_cost > 0.0:
		tamer_life_cost_requested.emit(technique.tamer_life_cost)
	var born: int = 1 if group.big else count
	for k: int in born:
		var spot: Vector2 = Vector2.ZERO
		if born > 1:
			spot = Vector2.from_angle(TAU * k / born) * group.radius * config.spawn_spread
		_spawn(group, group.home + spot, spot)


## Da collegare al segnale enemies_defeated_by dell'orda: per Sproutlings ogni
## nemico ucciso da un morso fa nascere una creatura nuova dov'è morto, finché
## l'evocazione è in campo e non ha già il massimo di creature; per Shadow Brood
## ogni nemico finito le fa restare un po' di più.
func on_enemies_defeated_by(_sources: PackedInt32Array, techniques: Array[TechniqueData], _kinds: Array[EnemyData], _corrupted: PackedByteArray, _causes: PackedByteArray, positions: PackedVector2Array) -> void:
	for k: int in techniques.size():
		var technique: TechniqueData = techniques[k]
		if technique == null:
			continue
		for g: int in range(_groups.size() - 1, -1, -1):
			var group: SummonGroup = _groups[g]
			if group.technique != technique or group.ended:
				continue
			# Shadow Brood: chi finiscono le fa restare di più.
			if technique.feed_seconds > 0.0:
				var more: float = minf(technique.feed_seconds, technique.feed_max - group.fed)
				group.fed += more
				group.seconds_left += more
			if not group.multiplies:
				break
			if _alive_in(group) < group.max_alive:
				group.born += 1
				_spawn(group, positions[k], _spot_for(group, positions[k]))
			break


## Da collegare al segnale sim_speed_changed del sistema Tempo.
func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## Da collegare al segnale position_changed del domatore.
func on_tamer_position_changed(tamer_position: Vector3) -> void:
	_tamer_pos = Vector2(tamer_position.x, tamer_position.z)


## Da collegare al segnale tilt_changed della camera.
func on_camera_tilt_changed(tilt_degrees: float) -> void:
	_view_tilt = tilt_degrees
	_set_view()


## Da collegare al segnale turn_changed della camera: nel Focus e nella
## raffica la camera gira, e le creature con lei (le ombre restano ferme).
func on_camera_turn_changed(turn_degrees: float) -> void:
	_view_turn = turn_degrees
	_set_view()


## Quante creature in campo (anche quelle che stanno sparendo).
func creature_count() -> int:
	return _pos.size()


## Quante creature in campo ha l'evocazione più recente lanciata con technique
## (-1 = nessuna in campo). Per le prove.
func alive_of(technique: TechniqueData) -> int:
	for g: int in range(_groups.size() - 1, -1, -1):
		if _groups[g].technique == technique:
			return _alive_in(_groups[g])
	return -1


## Toglie tutto subito, senza scoppi (le prove, fra un controllo e l'altro).
func clear() -> void:
	_groups.clear()
	_group.clear()
	_pos.clear()
	_spot.clear()
	_target.clear()
	_retarget.clear()
	_bite_left.clear()
	_age.clear()
	_gone.clear()
	_flip.clear()
	_flash.clear()
	_hop.clear()
	_walks.clear()
	_draw()


# --- Il ciclo ------------------------------------------------------------------------

func _update_creatures(sim_delta: float) -> void:
	_clock += sim_delta
	_searches_left = config.path_searches_per_step
	var i: int = 0
	while i < _pos.size():
		var group: SummonGroup = _group[i]
		_age[i] += sim_delta
		_flash[i] = maxf(_flash[i] - sim_delta, 0.0)
		if _gone[i] >= 0.0:
			_gone[i] += sim_delta
			if _gone[i] >= config.pop_seconds:
				_remove(i)
				continue
			i += 1
			continue
		if group.ended:
			_vanish(i)
			i += 1
			continue
		# La preda: la più vicina dentro il cerchio della caccia. Chi aspetta di cercare una strada
		# sceglie di nuovo anche appena è il suo turno.
		_retarget[i] -= sim_delta
		if _retarget[i] <= 0.0 or (map_shape != null and _is_its_turn(i)):
			_retarget[i] = config.retarget_seconds
			_target[i] = _find_prey(group, _pos[i])
			if map_shape != null and map_shape.has_routes():
				_plan(i, group)
		var hunting: bool = _target[i] != NO_ENEMY
		var goal: Vector2 = _target[i] if hunting else _rest_of(i, group)
		var stop: float = group.reach * config.contact if hunting else 0.0
		if map_shape != null and _is_going_round(i, goal):
			goal = _walks[i].corners[0]
			stop = 0.0
		var to_goal: Vector2 = goal - _pos[i]
		var distance: float = to_goal.length()
		var moved: Vector2 = Vector2.ZERO
		if distance > stop:
			moved = to_goal / distance * minf(group.speed * sim_delta, distance - stop)
			var stopped: bool = false
			if map_shape == null:
				_pos[i] += moved
			else:
				# Cammina: acqua e rocce la fermano, e ci scivola lungo.
				var wanted: float = moved.length()
				var at: Vector2 = map_shape.stepped(_pos[i], _pos[i] + moved, false)
				moved = at - _pos[i]
				_pos[i] = at
				stopped = moved.length() < wanted * STOPPED_SHARE
				if stopped and _walks[i] != null:
					_walks[i].corners.clear()
			_hop[i] = 0.0 if stopped else fposmod(_hop[i] + sim_delta * config.hop_hz, 1.0)
		else:
			_hop[i] = 0.0
		# Si gira verso dove corre (o verso la preda, da ferma).
		var facing: Vector2 = moved if moved.length() > TURN_MIN_STEP else (to_goal if hunting else Vector2.ZERO)
		var side: float = facing.x * _right.x + facing.y * _right.z
		if absf(side) > TURN_MIN_STEP:
			_flip[i] = signf(side) * (1.0 if group.faces_right else -1.0)
		# Il morso, quando tocca la preda.
		_bite_left[i] -= sim_delta
		if hunting and _bite_left[i] <= 0.0 and _pos[i].distance_to(_target[i]) <= group.reach:
			if _bite(i, group):
				_bite_left[i] = group.bite_seconds
				_flash[i] = config.bite_flash_seconds
			else:
				_retarget[i] = 0.0
		i += 1


# La preda della creatura in at: il nemico più vicino a lei, se sta dentro il
# cerchio della caccia; se no il più vicino al centro, dentro il cerchio.
func _find_prey(group: SummonGroup, at: Vector2) -> Vector2:
	if horde == null:
		return NO_ENEMY
	var limit: float = group.radius + config.home_slack
	var near: Vector2 = horde.nearest_enemy_position(at, limit * 2.0)
	if near != NO_ENEMY and near.distance_to(group.home) <= limit:
		return near
	near = horde.nearest_enemy_position(group.home, limit)
	return near


# --- La strada attorno agli ostacoli (solo con una mappa) ------------------------------

# Dove sta a riposo la creatura i; con una mappa, sul punto libero più vicino.
func _rest_of(i: int, group: SummonGroup) -> Vector2:
	var rest: Vector2 = group.home + _spot[i]
	return rest if map_shape == null else map_shape.nearest_free(rest, false)


# La preda che la creatura i ha appena scelto, se a piedi ci arriva; se no la prossima, e dopo
# path_tries che non vanno torna al suo posto. Quelle che si sa già di non raggiungere non
# contano fra le provate, e il posto ha la sua ricerca a parte. Se in questo passo non si può più
# cercare, continua quando è il suo turno.
func _plan(i: int, group: SummonGroup) -> void:
	if _walks[i] == null:
		_walks[i] = Walk.new()
	var walk: Walk = _walks[i]
	if not walk.waits:
		walk.tries = config.path_tries
	walk.waits = false
	for k: int in range(walk.lost.size() - 1, -1, -1):
		if walk.lost_until[k] <= _clock:
			walk.lost.remove_at(k)
			walk.lost_until.remove_at(k)
	var limit: float = group.radius + config.home_slack
	# Prima le più vicine a lei, poi, come _find_prey, le più vicine al centro della caccia.
	var from: Vector2 = _pos[i]
	var prey: Vector2 = _target[i]
	_target[i] = NO_ENEMY
	for _k: int in config.path_tries + walk.lost.size():
		if prey == NO_ENEMY:
			break
		if _finds_way(i, prey):
			_target[i] = prey
			walk.waits = false
			return
		var beyond: float = from.distance_to(prey) + NEXT_PREY
		if from != group.home:
			prey = horde.nearest_enemy_position(from, limit * 2.0, beyond)
			if prey != NO_ENEMY and prey.distance_to(group.home) <= limit:
				continue
			from = group.home
			beyond = 0.0
		prey = horde.nearest_enemy_position(from, limit, beyond)
	var goes_back: bool = _finds_way(i, _rest_of(i, group), true)
	if not goes_back and not walk.waits:
		walk.corners.clear()


# Vero se la creatura i aspettava di cercare una strada, e adesso si può.
func _is_its_turn(i: int) -> bool:
	return _searches_left > 0 and _walks[i] != null and _walks[i].waits


# Vero se la creatura i arriva a piedi in goal: dritta, per la strada che ha già, o per una nuova,
# se vive abbastanza per farla. Se no se lo ricorda. is_rest: è il suo posto, non una preda.
func _finds_way(i: int, goal: Vector2, is_rest: bool = false) -> bool:
	var walk: Walk = _walks[i]
	var is_open: bool = map_shape.is_free(goal, false)
	if is_open:
		if map_shape.reached(_pos[i], goal, false) == goal:
			walk.corners.clear()
			return true
		# La strada di prima va ancora bene se dal suo ultimo punto la meta si vede.
		if not walk.corners.is_empty() and map_shape.reached(walk.corners[-1], goal, false) == goal \
				and _has_time(i, walk.corners, goal):
			return true
	if is_rest:
		if _clock < walk.rest_lost_until and walk.rest_lost.distance_to(goal) <= map_shape.route_cell():
			walk.rest_lost = goal
			return false
	else:
		for k: int in walk.lost.size():
			if walk.lost[k].distance_to(goal) <= map_shape.route_cell():
				walk.lost[k] = goal  # si è mossa: la si segue
				return false
	if is_open:
		if not is_rest and walk.tries <= 0:
			return false
		if _searches_left <= 0:
			walk.waits = true
			return false
		if not is_rest:
			walk.tries -= 1
		_searches_left -= 1
		_searches += 1
		var line: PackedVector2Array = ShortPath.find(map_shape, _pos[i], goal, config.path_window, config.path_cells_most)
		if not line.is_empty() and _has_time(i, line, goal):
			walk.corners = line.slice(0, -1)
			return true
	if is_rest:
		walk.rest_lost = goal
		walk.rest_lost_until = _clock + config.path_keep_seconds
	else:
		walk.lost.append(goal)
		walk.lost_until.append(_clock + config.path_keep_seconds)
	return false


# Vero se la creatura i, nei secondi che le restano, fa in tempo a passare da quei punti fino a goal.
func _has_time(i: int, points: PackedVector2Array, goal: Vector2) -> bool:
	var long: float = points[-1].distance_to(goal)
	var at: Vector2 = _pos[i]
	for point: Vector2 in points:
		long += at.distance_to(point)
		at = point
	return long <= _group[i].speed * _group[i].seconds_left


# Vero se la creatura i ha ancora un punto da toccare prima della sua meta. Quello a cui è
# arrivata (o quasi, se da lì vede il prossimo) lo toglie.
func _is_going_round(i: int, goal: Vector2) -> bool:
	var walk: Walk = _walks[i]
	if walk == null or walk.corners.is_empty():
		return false
	var away: float = _pos[i].distance_to(walk.corners[0])
	if away <= _group[i].size * config.separation:
		var next: Vector2 = walk.corners[1] if walk.corners.size() > 1 else goal
		if away <= MapShape.ON_LINE or map_shape.reached(_pos[i], next, false) == next:
			walk.corners.remove_at(0)
	return not walk.corners.is_empty()


# Il morso della creatura i: il nemico più vicino che tocca (le piccole) o
# tutti quelli nel cerchio del morso (la grande). Il primo morso
# dell'evocazione è il colpo di lancio (fa reagire). Risponde se ha morso.
func _bite(i: int, group: SummonGroup) -> bool:
	var attack: AttackInfo = group.bite
	if not group.first_bite_done:
		attack = group.launch
	var shown: Vector2 = _target[i]
	if group.big:
		shown = _pos[i]
		area_damage_requested.emit(TechniqueData.Shape.CIRCLE, shown, shown, group.reach, attack)
	elif horde == null or not horde.hit_first_enemy(_pos[i], group.reach, attack):
		return false
	group.first_bite_done = true
	hit_area_shown.emit(TechniqueData.Shape.CIRCLE, shown, shown, group.reach, group.color, group.vfx, group.sheet)
	return true


# Le creature non si ammucchiano: due troppo vicine della stessa evocazione
# si scostano a metà per una (quelle di evocazioni diverse possono passarsi
# sopra: costa meno, e non si vede quasi mai). Con una mappa la spinta è un
# passo come gli altri: finisce su un punto libero, mai oltre l'acqua.
func _separate() -> void:
	var before: PackedVector2Array = _pos.duplicate() if map_shape != null else PackedVector2Array()
	var members: Dictionary = {}
	for i: int in _pos.size():
		if _gone[i] >= 0.0:
			continue
		var list: PackedInt32Array = members.get(_group[i], PackedInt32Array())
		list.append(i)
		members[_group[i]] = list
	for group: SummonGroup in members:
		var list: PackedInt32Array = members[group]
		var apart: float = group.size * config.separation
		var apart_sq: float = apart * apart
		for m: int in list.size():
			var i: int = list[m]
			for n: int in range(m + 1, list.size()):
				var j: int = list[n]
				var d: Vector2 = _pos[j] - _pos[i]
				var dist_sq: float = d.length_squared()
				if dist_sq >= apart_sq:
					continue
				var dist: float = sqrt(dist_sq)
				var push: Vector2 = (d / dist if dist > 0.0001 else Vector2.from_angle(float(i * 7 + j))) * (apart - dist) * 0.5
				_pos[i] -= push
				_pos[j] += push
	for i: int in before.size():
		if _pos[i] != before[i]:
			_pos[i] = map_shape.stepped(before[i], _pos[i], false)


# Una creatura nuova dell'evocazione group in at (o nel punto libero più
# vicino); a riposo sta in spot (rispetto al centro della caccia).
func _spawn(group: SummonGroup, at: Vector2, spot: Vector2) -> void:
	if _count_of(group.sprite) >= config.capacity:
		return
	if map_shape != null:
		at = map_shape.nearest_free(at, false)
	var i: int = _pos.size()
	_group.append(group)
	_pos.append(at)
	_spot.append(spot)
	_target.append(NO_ENEMY)
	# Sfasate: non cercano tutte la preda nello stesso frame.
	_retarget.append(config.retarget_seconds * float(i % 4) / 4.0)
	_bite_left.append(0.0)
	_age.append(0.0)
	_gone.append(-1.0)
	_flip.append(1.0)
	_flash.append(0.0)
	_hop.append(0.0)
	_walks.append(null)
	summon_born.emit(at, group.size * config.puff_size, group.color)


# Dove sta a riposo una creatura nata in at: lì, ma dentro il cerchio vicino
# al centro dove stanno le altre.
func _spot_for(group: SummonGroup, at: Vector2) -> Vector2:
	var spot: Vector2 = at - group.home
	var most: float = group.radius * config.spawn_spread
	return spot.limit_length(most)


# La creatura i comincia a sparire: col Finale scoppia.
func _vanish(i: int) -> void:
	_gone[i] = 0.0
	var group: SummonGroup = _group[i]
	if group.burst != null:
		area_damage_requested.emit(TechniqueData.Shape.CIRCLE, _pos[i], _pos[i], group.burst_radius, group.burst)
		hit_area_shown.emit(TechniqueData.Shape.CIRCLE, _pos[i], _pos[i], group.burst_radius, group.color, TechniqueData.Vfx.BURST, null)


func _remove(i: int) -> void:
	_group.remove_at(i)
	_pos.remove_at(i)
	_spot.remove_at(i)
	_target.remove_at(i)
	_retarget.remove_at(i)
	_bite_left.remove_at(i)
	_age.remove_at(i)
	_gone.remove_at(i)
	_flip.remove_at(i)
	_flash.remove_at(i)
	_hop.remove_at(i)
	_walks.remove_at(i)


func _alive_in(group: SummonGroup) -> int:
	var count: int = 0
	for i: int in _pos.size():
		if _group[i] == group and _gone[i] < 0.0:
			count += 1
	return count


func _has_creatures(group: SummonGroup) -> bool:
	return _group.has(group)


func _count_of(sprite: Texture2D) -> int:
	var count: int = 0
	for group: SummonGroup in _group:
		if group.sprite == sprite:
			count += 1
	return count


# Una copia del colpo attack con quel danno (i morsi dopo il primo, lo scoppio).
static func _copy(attack: AttackInfo, damage: float, can_react: bool) -> AttackInfo:
	var copy: AttackInfo = attack.with_damage(damage)
	copy.can_react = can_react
	return copy


# --- Il disegno ----------------------------------------------------------------------

func _set_view() -> void:
	var view: Basis = CameraConfig.sprite_basis(_view_tilt, _view_turn)
	_right = view.x
	_up = view.y
	for look: Array in _looks.values():
		var material: ShaderMaterial = look[2]
		SpriteShadeConfig.set_tilt(material, _view_tilt)
		SpriteShadeConfig.set_turn(material, _view_turn)


# Il MultiMesh di uno sprite (corpo e ombra), fatto la prima volta e poi riusato.
func _look(sprite: Texture2D) -> Array:
	var key: Texture2D = sprite
	if _looks.has(key):
		return _looks[key]
	var body: QuadMesh = QuadMesh.new()
	body.size = Vector2.ONE * (1.0 + 2.0 * config.margin)
	body.center_offset = Vector3(0.0, 0.5, 0.0)
	var look: ShaderMaterial = ShaderMaterial.new()
	look.shader = load("res://shaders/summon_sprite.gdshader") as Shader
	look.set_shader_parameter(&"sprite", sprite)
	look.set_shader_parameter(&"margin", config.margin / (1.0 + 2.0 * config.margin))
	look.set_shader_parameter(&"width", config.outline_width)
	body.material = look
	var body_mesh: MultiMesh = _multimesh(body, true)
	var shadow: QuadMesh = QuadMesh.new()
	shadow.size = Vector2.ONE
	shadow.center_offset = Vector3(0.0, 0.5, 0.0)
	var shade: ShaderMaterial = ShaderMaterial.new()
	shade.shader = load("res://shaders/sprite_shadow.gdshader") as Shader
	shade.render_priority = -1
	shade.set_shader_parameter(&"use_sprite", sprite != null)
	shade.set_shader_parameter(&"sprite", sprite)
	if shade_config != null:
		shade_config.apply_shadow(shade, _view_tilt)
		shade_config.bend_shadow(shadow, shade, terrain)
	SpriteShadeConfig.set_turn(shade, _view_turn)
	TerrainData.teach(terrain, shade)
	shade.set_shader_parameter(&"feet_on_ground", true)
	shadow.material = shade
	var shadow_mesh: MultiMesh = _multimesh(shadow, false)
	var body_buffer: PackedFloat32Array = PackedFloat32Array()
	body_buffer.resize(config.capacity * BODY_STRIDE)
	var shadow_buffer: PackedFloat32Array = PackedFloat32Array()
	shadow_buffer.resize(config.capacity * SHADOW_STRIDE)
	# [corpo, ombra, materiale dell'ombra, buffer del corpo, buffer
	# dell'ombra, quante creature scritte].
	var entry: Array = [body_mesh, shadow_mesh, shade, body_buffer, shadow_buffer, 0]
	_looks[key] = entry
	return entry


func _multimesh(mesh: QuadMesh, body: bool) -> MultiMesh:
	var multimesh: MultiMesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = body
	multimesh.use_custom_data = body
	multimesh.mesh = mesh
	multimesh.instance_count = config.capacity
	multimesh.visible_instance_count = 0
	multimesh.custom_aabb = AABB(Vector3(-1000.0, -10.0, -1000.0), Vector3(2000.0, 20.0, 2000.0))
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = multimesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return multimesh


# Scrive le creature nei MultiMesh: in piedi verso la camera, girate dalla
# parte dove corrono, che saltellano; spuntano e spariscono crescendo. Il
# buffer di ogni sprite resta nella sua voce di _looks (per le prove).
func _draw() -> void:
	# Le creature di ogni sprite.
	var by_look: Dictionary = {}
	for look_key: Variant in _looks.keys():
		by_look[look_key] = PackedInt32Array()
	for i: int in _pos.size():
		var sprite: Texture2D = _group[i].sprite
		_look(sprite)
		var list: PackedInt32Array = by_look.get(sprite, PackedInt32Array())
		list.append(i)
		by_look[sprite] = list
	var z_axis: Vector3 = _right.cross(_up)
	var pop_seconds: float = maxf(config.pop_seconds, 0.001)
	for look_key: Variant in _looks.keys():
		var look: Array = _looks[look_key]
		var list: PackedInt32Array = by_look[look_key]
		var count: int = mini(list.size(), config.capacity)
		var body: PackedFloat32Array = look[3]
		var shade: PackedFloat32Array = look[4]
		for n: int in count:
			var i: int = list[n]
			var group: SummonGroup = _group[i]
			var pop: float = 1.0
			if _gone[i] >= 0.0:
				pop = 1.0 - _gone[i] / pop_seconds
			elif _age[i] < pop_seconds:
				pop = _age[i] / pop_seconds
			var tall: float = group.size * clampf(pop, 0.0, 1.0)
			var wide: float = tall * group.aspect * _flip[i]
			var lift: float = absf(sin(PI * _hop[i])) * config.hop_height * group.size
			lift += TerrainData.height(terrain, _pos[i])
			var b: int = n * BODY_STRIDE
			var s: int = n * SHADOW_STRIDE
			var row: Array = [
				_right.x * wide, _up.x * tall, z_axis.x, _pos[i].x,
				_right.y * wide, _up.y * tall, z_axis.y, lift,
				_right.z * wide, _up.z * tall, z_axis.z, _pos[i].y,
			]
			for k: int in SHADOW_STRIDE:
				body[b + k] = row[k]
				shade[s + k] = row[k]
			body[b + 12] = group.tint.r
			body[b + 13] = group.tint.g
			body[b + 14] = group.tint.b
			body[b + 15] = 1.0
			body[b + 16] = group.color.r
			body[b + 17] = group.color.g
			body[b + 18] = group.color.b
			body[b + 19] = config.bite_glow if _flash[i] > 0.0 else 1.0
		look[3] = body
		look[4] = shade
		var body_mesh: MultiMesh = look[0]
		var shadow_mesh: MultiMesh = look[1]
		if count > 0 or body_mesh.visible_instance_count > 0:
			body_mesh.visible_instance_count = count
			shadow_mesh.visible_instance_count = count
			if count > 0:
				body_mesh.buffer = body
				shadow_mesh.buffer = shade
		look[5] = count


# --- Passo M33b: Rigoglio ---------------------------------------------------------

## Da collegare al segnale reactions_triggered dell'orda: col Rigoglio (Natura
## + Fulmine) le evocazioni ancora in campo il cui cerchio di caccia tocca il
## cerchio di raggio renew_radius attorno a chi ha reagito ricominciano con la
## durata piena della loro mossa (le aree e le trappole le rinnova il
## combattimento).
func on_reactions_triggered(reaction: ReactionData, positions: PackedVector2Array, _links: PackedVector2Array, _source: int) -> void:
	if reaction.renew_radius <= 0.0:
		return
	for group: SummonGroup in _groups:
		if group.ended:
			continue
		for point: Vector2 in positions:
			if point.distance_to(group.home) - group.radius <= reaction.renew_radius:
				group.seconds_left = group.technique.duration
				break


## Da collegare al segnale staged_changed di ZonesEntrance: nelle scene del boss il gioco è fermo e quello che
## era in aria resterebbe appeso davanti alla telecamera.
func on_staged_changed(active: bool) -> void:
	visible = not active
