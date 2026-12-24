class_name ZonesObstacles
extends Node
## Gli ostacoli della corruzione (docs/PIANO_OSTACOLI.md): uno dentro ogni roccaforte. Lo
## rompe un mostro di uno dei suoi due elementi, con qualunque mossa che lo tocchi, o con E
## da vicino se quel mostro sta in riserva. Rotto, l'arena cambia per tutta la battaglia e i
## nemici di lì perdono una parte di vita; per qualche secondo l'altro elemento può ancora
## colpirlo, e scatta la reazione della coppia. Qui ci sono le regole, solo a segnali: la
## vita e il terreno li applica ZonesHorde, disegnano ZonesObstacleView, ZonesMoor e gli HUD.

enum State { STANDING, CALLED, BROKEN, GONE }

signal told(what: String, more: String, color: Color)
## Come sta ognuno (State), e quali elementi dei suoi due ha la squadra (bit 1 e 2).
signal states_changed(states: PackedByteArray, keys: PackedByteArray)
## L'arena di una roccaforte è cambiata, da questo punto in fuori; è di nuovo sana.
signal ground_changed(index: int, ground: ZonesGroundData, life_lost: float)
signal ground_healed(index: int)
## Il terreno che si muove da solo: la scossa in questo fotogramma va da qui a qui, contando
## dall'ostacolo (to = 0: è finita); e da che parte guarda lo sguardo, in radianti.
signal shock_moved(index: int, from: float, to: float)
signal gaze_moved(index: int, angle: float)
## Quanto più da lontano può guardare la telecamera.
signal view_opened(multiplier: float)
## Per l'orda: la reazione della coppia (come una pietra dormiente).
signal pair_struck(at: Vector2, radius: float, element: TypeData, attack: AttackInfo)
## A portata di E: dove, e cosa succede ("" = niente a portata).
signal prompt_changed(at: Vector2, text: String)
## Mentre si mira a un ostacolo: cosa farebbe la mossa ("" = niente).
signal aim_told(text: String, good: bool)
## Il mostro della riserva esce, arriva là e torna.
signal helper_called(picture: Texture2D, from: Vector2, at: Vector2, seconds: float)
## Per il patto: cosa rompe ogni elemento, e quanti ne restano.
signal keys_changed(notes: Dictionary[TypeData, String])
signal strike_shown(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, color: Color, vfx: TechniqueData.Vfx, sheet: VfxSheet)
signal sound_wanted(sound: SoundData)
signal shaken(amount: float)

@export var config: ZonesConfig
@export var chart: TypeChart
@export var break_sound: SoundData

const TELL_EVERY: float = 0.15


# Come sta l'ostacolo di una roccaforte.
class Site:
	var place: StrongholdData
	var state: State = State.STANDING
	# Con quale dei due elementi è caduto (o sta per cadere), e quanto manca.
	var by: int = -1
	var wait: float = 0.0
	# Quanto resta all'altro elemento per colpirlo ancora.
	var pair_left: float = 0.0
	# Da quanto è rotto, e fin dove è arrivata la scossa (0 = non sta correndo).
	var age: float = 0.0
	var shock: float = 0.0


var _sites: Array[Site] = []
var _techniques: Array[TechniqueData] = []
var _owners: Array[MonsterData] = []
# Per mostro: chi è, a che stadio, se è a terra; e chi è in campo e chi in riserva.
var _monsters: Dictionary[int, MonsterData] = {}
var _stages: PackedInt32Array = PackedInt32Array()
var _down: Dictionary[int, bool] = {}
var _field: PackedInt32Array = PackedInt32Array()
var _reserve: PackedInt32Array = PackedInt32Array()
var _started: bool = false
var _sim_speed: float = 1.0
var _tamer: Vector2 = Vector2.ZERO
var _choosing: bool = false
var _scene: bool = false
var _pact_near: bool = false
var _tell_left: float = 0.0
# La roccaforte a portata di E, chi si manderebbe, e l'ultima frase detta.
var _near: int = -1
var _helper: int = -1
var _prompt: String = ""
var _view: float = 1.0


func _process(delta: float) -> void:
	if not _started:
		return
	var sim_delta: float = delta * _sim_speed
	for k: int in _sites.size():
		var site: Site = _sites[k]
		site.pair_left = maxf(site.pair_left - sim_delta, 0.0)
		if site.wait > 0.0:
			site.wait -= sim_delta
			if site.wait <= 0.0:
				_strike(k, site.by)
		if site.state == State.BROKEN and sim_delta > 0.0:
			_run_ground(k, sim_delta)
	_tell_left -= delta
	if _tell_left <= 0.0:
		_tell_left = TELL_EVERY
		_look_near()
		_look_far()


func _unhandled_input(event: InputEvent) -> void:
	if _near >= 0 and event.is_action_pressed(&"pact"):
		get_viewport().set_input_as_handled()
		_send(_near, _helper)


func state_of(index: int) -> State:
	return _sites[index].state if index < _sites.size() else State.GONE


## I bit degli elementi di questo ostacolo che la squadra ha, in campo o in riserva, in piedi.
func keys_of(index: int) -> int:
	var bits: int = 0
	for monster: int in _monsters:
		if not _down.has(monster):
			var element: int = _sites[index].place.obstacle.element_of(_monsters[monster])
			if element >= 0:
				bits |= 1 << element
	return bits


## Quello che si può fare adesso con E ("" = niente).
func prompt() -> String:
	return _prompt


# --- Collegamenti -----------------------------------------------------------------------

func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn
	_sites.clear()
	for place: StrongholdData in config.strongholds:
		var site: Site = Site.new()
		site.place = place
		site.state = State.STANDING if place.obstacle != null else State.GONE
		_sites.append(site)
	_tell_states()


func on_squad_chosen(_monsters_chosen: Array[MonsterData]) -> void:
	_started = true


func on_techniques_changed(techniques: Array[TechniqueData], owners: Array[MonsterData], slots: PackedInt32Array) -> void:
	_techniques = techniques
	_owners = owners
	_monsters = {}
	for k: int in owners.size():
		_monsters[slots[k]] = owners[k]
	_tell_states()


func on_monster_stages_changed(stages: PackedInt32Array) -> void:
	_stages = stages


func on_field_changed(field: PackedInt32Array, reserve: PackedInt32Array) -> void:
	_field = field
	_reserve = reserve


func on_monster_knocked_out(monster: int) -> void:
	_down[monster] = true
	_tell_states()


func on_monster_revived(monster: int, _by_tamer: bool) -> void:
	_down.erase(monster)
	_tell_states()


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


func on_tamer_position_changed(at: Vector3) -> void:
	_tamer = Vector2(at.x, at.z)


func on_choosing_changed(active: bool) -> void:
	_choosing = active


func on_scene_changed(active: bool) -> void:
	_scene = active


func on_pact_prompt_changed(elite_id: int) -> void:
	_pact_near = elite_id >= 0


func on_stronghold_freed(index: int) -> void:
	var site: Site = _sites[index]
	if site.place.obstacle == null:
		return
	if site.state == State.BROKEN:
		ground_healed.emit(index)
	if site.shock > 0.0:
		site.shock = 0.0
		shock_moved.emit(index, 0.0, 0.0)
	site.state = State.GONE
	site.wait = 0.0
	site.pair_left = 0.0
	_tell_states()


func on_run_ended(_survived: bool, _elapsed: float) -> void:
	_stop()


func on_boss_requested(_elapsed: float) -> void:
	_stop()


func on_arena_entered(_index: int) -> void:
	_stop()


## Mentre si mira (slot sotto zero = non si mira più): di chi è la mossa, e cosa farebbe.
func on_aim_moved(slot: int, a: Vector2, b: Vector2) -> void:
	var k: int = _touched(_techniques[slot], a, a, b) if slot >= 0 and slot < _techniques.size() else -1
	if k < 0:
		aim_told.emit("", false)
		return
	var site: Site = _sites[k]
	var element: int = site.place.obstacle.element_of(_owners[slot])
	if site.state == State.BROKEN:
		if element >= 0 and element != site.by:
			aim_told.emit("%s!" % _pair_of(site.place.obstacle).display_name, true)
		else:
			aim_told.emit("", false)
	elif element >= 0:
		aim_told.emit("Rompe %s: %s" % [site.place.obstacle.named, site.place.obstacle.grounds[element].display_name.to_lower()], true)
	else:
		aim_told.emit("Per %s serve un mostro di %s" % [site.place.obstacle.named, site.place.obstacle.keys()], false)


## Da collegare al segnale shot_landed del Tempo.
func on_shot_landed(slot: int, technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2) -> void:
	if not _started or technique == null:
		return
	# Le mosse possono aver cambiato posto da quando questa è partita.
	var at: int = slot if slot >= 0 and slot < _techniques.size() and _techniques[slot] == technique else _techniques.find(technique)
	var k: int = _touched(technique, origin, a, b) if at >= 0 else -1
	if k < 0:
		return
	var element: int = _sites[k].place.obstacle.element_of(_owners[at])
	if element >= 0:
		_strike(k, element)


## Per le prove: cade adesso, con questo elemento (0 o 1).
func debug_break(index: int, element: int) -> void:
	_strike(index, element)


# --- Dentro ---------------------------------------------------------------------------------

# La scossa che riparte ogni tanto, e lo sguardo che va e viene.
func _run_ground(k: int, sim_delta: float) -> void:
	var site: Site = _sites[k]
	var ground: ZonesGroundData = site.place.obstacle.grounds[site.by]
	var before: float = site.age
	site.age += sim_delta
	if ground.shock_every > 0.0:
		var from: float = site.shock
		if from > 0.0 or floorf(site.age / ground.shock_every) > floorf(before / ground.shock_every):
			site.shock = from + ground.shock_speed * sim_delta
			if from > _far_end(site.place):
				site.shock = 0.0
			shock_moved.emit(k, from, site.shock)
	if ground.gaze_width > 0.0:
		gaze_moved.emit(k, gaze_at(site.place, ground, site.age))


## Da che parte guarda lo sguardo, dopo questi secondi: comincia dal centro dell'arena.
static func gaze_at(place: StrongholdData, ground: ZonesGroundData, age: float) -> float:
	return place.obstacle_at().angle_to_point(place.center) + sin(age * TAU / ground.gaze_seconds) * ground.gaze_swing


# Quanto è lontano dall'ostacolo l'ultimo punto dell'arena.
static func _far_end(place: StrongholdData) -> float:
	return place.obstacle_at().distance_to(place.center) + place.radius


# Nell'aria pulita la telecamera guarda da più lontano, finché il domatore è lì.
func _look_far() -> void:
	var view: float = 1.0
	for site: Site in _sites:
		if site.state == State.BROKEN and site.place.depth(_tamer) < 0.0:
			view = site.place.obstacle.grounds[site.by].view
	if view != _view:
		_view = view
		view_opened.emit(view)


# Il colpo di un mostro con uno dei due elementi: il primo lo rompe, l'altro, se fa in tempo,
# fa scattare la reazione.
func _strike(k: int, element: int) -> void:
	var site: Site = _sites[k]
	var obstacle: ZonesObstacleData = site.place.obstacle
	var at: Vector2 = site.place.obstacle_at()
	if site.state == State.BROKEN:
		if site.pair_left <= 0.0 or element == site.by:
			return
		site.pair_left = 0.0
		var reaction: ReactionData = _pair_of(obstacle)
		told.emit("%s!" % reaction.display_name, "%s e %s insieme" % [obstacle.elements[site.by].display_name, obstacle.elements[element].display_name], obstacle.elements[element].color)
		var attack: AttackInfo = AttackInfo.new(config.pair_damage, obstacle.elements[element], true)
		attack.can_react = true
		pair_struck.emit(at, config.pair_radius, obstacle.elements[site.by], attack)
		_show_fall(at, obstacle.width * 2.0, obstacle.elements[element].color)
		return
	if site.state == State.GONE:
		return
	var ground: ZonesGroundData = obstacle.grounds[element]
	site.state = State.BROKEN
	site.by = element
	site.wait = 0.0
	site.pair_left = config.pair_seconds
	told.emit(obstacle.fallen[element], "%s · vita dei nemici -%d%%" % [ground.sentence, roundi(obstacle.life_lost * 100.0)], obstacle.elements[element].color)
	ground_changed.emit(k, ground, obstacle.life_lost)
	_show_fall(at, obstacle.width * 1.6, obstacle.elements[element].color)
	_tell_states()


func _show_fall(at: Vector2, size: float, color: Color) -> void:
	strike_shown.emit(TechniqueData.Shape.CIRCLE, at, at, size, color, TechniqueData.Vfx.SHOCKWAVE, null)
	sound_wanted.emit(break_sound)
	shaken.emit(config.giant_shake.x)


# Un mostro della riserva va, colpisce e torna.
func _send(k: int, monster: int) -> void:
	var site: Site = _sites[k]
	site.by = site.by if site.state == State.BROKEN else site.place.obstacle.element_of(_monsters[monster])
	if site.state == State.STANDING:
		site.state = State.CALLED
		site.wait = config.helper_seconds
	else:
		_strike(k, site.place.obstacle.element_of(_monsters[monster]))
	var stage: int = _stages[monster] if monster < _stages.size() else 0
	helper_called.emit(_monsters[monster].sprite_at(stage), _tamer, site.place.obstacle_at(), config.helper_seconds)
	_look_near()


# L'ostacolo vicino, e chi della riserva può farci qualcosa.
func _look_near() -> void:
	var near: int = -1
	var helper: int = -1
	var text: String = ""
	if not _choosing and not _scene and not _pact_near:
		for k: int in _sites.size():
			var site: Site = _sites[k]
			if site.state == State.GONE or site.state == State.CALLED or (site.state == State.BROKEN and site.pair_left <= 0.0) \
					or _tamer.distance_to(site.place.obstacle_at()) > site.place.obstacle.width + config.obstacle_reach:
				continue
			for monster: int in _reserve:
				var element: int = site.place.obstacle.element_of(_monsters.get(monster))
				if element < 0 or _down.has(monster) or (site.state == State.BROKEN and element == site.by):
					continue
				near = k
				helper = monster
				var called: String = _monsters[monster].name_at(_stages[monster] if monster < _stages.size() else 0)
				text = "%s: %s" % [called, _pair_of(site.place.obstacle).display_name if site.state == State.BROKEN else "rompe %s" % site.place.obstacle.named]
				break
	if near == _near and helper == _helper and text == _prompt:
		return
	_near = near
	_helper = helper
	_prompt = text
	prompt_changed.emit(_sites[near].place.obstacle_at() if near >= 0 else Vector2.INF, text)


# L'ostacolo che questa mossa tocca, ancora in piedi o appena caduto (-1 = nessuno).
func _touched(technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2) -> int:
	for k: int in _sites.size():
		var site: Site = _sites[k]
		if site.state == State.GONE or (site.state == State.BROKEN and site.pair_left <= 0.0):
			continue
		if ZonesGiant.reaches(technique, origin, a, b, site.place.obstacle_at(), site.place.obstacle.width):
			return k
	return -1


# La reazione dei due elementi.
func _pair_of(obstacle: ZonesObstacleData) -> ReactionData:
	for reaction: ReactionData in chart.reactions:
		if obstacle.elements.has(reaction.element_a) and obstacle.elements.has(reaction.element_b):
			return reaction
	return null


func _tell_states() -> void:
	var states: PackedByteArray = PackedByteArray()
	var keys: PackedByteArray = PackedByteArray()
	var standing: Array[ZonesObstacleData] = []
	for k: int in _sites.size():
		states.append(_sites[k].state)
		keys.append(keys_of(k) if _sites[k].place.obstacle != null else 0)
		if _sites[k].state <= State.CALLED:
			standing.append(_sites[k].place.obstacle)
	states_changed.emit(states, keys)
	keys_changed.emit(ZonesObstacleData.notes(standing))


func _stop() -> void:
	_started = false
	if _view != 1.0:
		_view = 1.0
		view_opened.emit(1.0)
	if _near >= 0:
		_near = -1
		_prompt = ""
		prompt_changed.emit(Vector2.INF, "")
