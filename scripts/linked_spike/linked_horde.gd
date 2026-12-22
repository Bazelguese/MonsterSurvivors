extends Horde
## PROVA DA BUTTARE: l'orda di sempre, che in più tiene i fili fra i nemici
## ("legati"). Un colpo della raffica che tocca almeno un legato arriva a
## tutti; chi tocca resta legato; se tocca solo gente slegata la catena si
## spezza e ricomincia da loro. I caratteri e le gemme li decide LinkRules.
## Il colpo ai legati passa dalla stessa funzione dei colpi veri, quindi porta
## danno, debolezze, stati, spinte, stordimenti e reazioni.

const Rules := preload("res://scripts/linked_spike/link_rules.gd")

## Un colpo è corso lungo i fili: quanti nemici ha preso in tutto, e dove.
signal links_hit(count: int, point: Vector2)
signal links_broken
signal links_burst(points: PackedVector2Array, radius: float, color: Color)
signal heal_requested(fraction: float)
signal focus_requested(amount: float)

var links: Rules

var _link: PackedByteArray = PackedByteArray()
# Il colpo che si sta contando: chi ha preso, che segno aveva, se qualcuno è caduto.
var _recording: bool = false
var _struck: PackedInt32Array = PackedInt32Array()
var _struck_marks: PackedInt32Array = PackedInt32Array()
var _fell_now: bool = false
var _in_chain: bool = false
# Non vuoto: il colpo in corso va solo a questi (i legati lontani).
var _forced: Dictionary = {}


func _ready() -> void:
	super()
	_link.resize(config.capacity)


func _m34_spawn(i: int) -> void:
	super(i)
	_link[i] = 0


func _m34_copy(i: int, from: int) -> void:
	super(i, from)
	_link[i] = _link[from]


func _update_enemies(sim_delta: float) -> void:
	if links != null and links.left > 0.0 and not links.burst_running and not links.focus_open:
		links.left -= sim_delta
		if links.left <= 0.0:
			clear_links()
	super(sim_delta)


# --- Chi è legato -------------------------------------------------------------------

func linked_count() -> int:
	return _linked().size()


func linked_positions() -> PackedVector2Array:
	return _positions_of(_linked())


func clear_links() -> void:
	_link.fill(0)
	links.forget()


func _linked() -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	for i: int in _count:
		if _link[i] == 1 and _hp[i] > 0.0:
			out.append(i)
	return out


func _positions_of(who: PackedInt32Array) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	for i: int in who:
		out.append(_pos[i])
	return out


# --- Contare chi prende il colpo ------------------------------------------------------

func _strike(i: int, attack: AttackInfo, attack_bit: int, deals_damage: bool) -> bool:
	if _recording:
		_struck.append(i)
		_struck_marks.append(_mark[i])
	var was_down: bool = _state[i] == STATE_DOWNED
	var knocked: bool = super(i, attack, attack_bit, deals_damage)
	if _recording and not was_down and _state[i] == STATE_DOWNED:
		_fell_now = true
	return knocked


func _chain(hit_list: PackedInt32Array, attack: AttackInfo, attack_bit: int, mark: int) -> int:
	_in_chain = true
	var knocked: int = super(hit_list, attack, attack_bit, mark)
	_in_chain = false
	return knocked


func _apply_damage(i: int, damage: float, attack_bit: int, can_knock_down: bool, downed_multiplier: float, staggers: bool) -> bool:
	if _in_chain and _recording:
		_struck.append(i)
		_struck_marks.append(0)
	return super(i, damage, attack_bit, can_knock_down, downed_multiplier, staggers)


func _inside_area(i: int, shape: TechniqueData.Shape, a: Vector2, direction: Vector2, length: float, size: float, half_angle: float) -> bool:
	if not _forced.is_empty():
		return _forced.has(i)
	return super(i, shape, a, direction, length, size, half_angle)


# --- I colpi ----------------------------------------------------------------------------

func on_area_damage_requested(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo) -> void:
	var shot: Rules.Shot = links.shot_of(attack) if links != null else null
	var base: bool = links != null and links.base_runs(attack)
	# Un colpo può farne partire un altro mentre è in corso: si mette da parte.
	var keep: Array = _begin_count(shot != null or base)
	super(shape, a, b, size, attack)
	var center: Vector2 = a
	if shape == TechniqueData.Shape.LINE or shape == TechniqueData.Shape.CONE:
		center = a.lerp(b, 0.6)
	_after(shot, base, attack, center)
	_end_count(keep)


func hit_first_enemy(center: Vector2, radius: float, attack: AttackInfo) -> bool:
	var base: bool = links != null and links.base_runs(attack)
	if not base:
		return super(center, radius, attack)
	var keep: Array = _begin_count(true)
	var hit: bool = super(center, radius, attack)
	_after(null, true, attack, center)
	_end_count(keep)
	return hit


func _begin_count(record: bool) -> Array:
	var keep: Array = [_recording, _struck, _struck_marks, _fell_now, _forced, _in_chain]
	_recording = record
	_struck = PackedInt32Array()
	_struck_marks = PackedInt32Array()
	_fell_now = false
	_forced = {}
	_in_chain = false
	return keep


func _end_count(keep: Array) -> void:
	_recording = keep[0]
	_struck = keep[1]
	_struck_marks = keep[2]
	_fell_now = keep[3]
	_forced = keep[4]
	_in_chain = keep[5]


func _after(shot: Rules.Shot, base: bool, attack: AttackInfo, center: Vector2) -> void:
	_recording = false
	if shot != null:
		_after_shot(shot, attack, center)
	elif base and not _struck.is_empty() and _link[_struck[0]] == 1:
		# Chiusura: l'attacco base corre lungo i fili.
		var struck: Dictionary = {}
		for i: int in _struck:
			struck[i] = true
		_spread(_others(struck), attack, center, _pos[_struck[0]])


# I legati vivi che questo colpo non ha già preso.
func _others(struck: Dictionary) -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	for i: int in _linked():
		if not struck.has(i):
			out.append(i)
	return out


func _after_shot(shot: Rules.Shot, attack: AttackInfo, center: Vector2) -> void:
	var on: Dictionary = shot.active
	# Solo il colpo di lancio corre lungo i fili: gli scatti delle aree che
	# restano a terra e i cristalli dopo il primo legano soltanto.
	var main: bool = attack.can_react or not shot.has_hit
	var struck: Dictionary = {}
	var touched: bool = false
	for i: int in _struck:
		struck[i] = true
		touched = touched or _link[i] == 1
	var before: PackedInt32Array = _linked()
	if touched:
		shot.connected = true
	elif not before.is_empty() and on.has(Rules.Trait.HOOK) and main:
		shot.connected = true
		touched = true
	elif not before.is_empty() and not shot.connected and not struck.is_empty():
		_link.fill(0)
		before.clear()
		links_broken.emit()
	if struck.is_empty() and not touched:
		return
	shot.has_hit = true
	var fell: bool = _fell_now
	var all: Dictionary = struck.duplicate()
	if touched and main:
		var others: PackedInt32Array = _others(struck)
		if on.has(Rules.Trait.FUSE):
			_light_fuse(others, attack)
		var from: Vector2 = _pos[_struck[0]] if not _struck.is_empty() else center
		fell = _spread(others, attack, center, from) or fell
		for i: int in others:
			all[i] = true
		if shot.double_hit:
			fell = _spread(before, attack, center, from) or fell
	if main:
		_apply_traits(shot, all, attack, center)
	_bind(shot, struck, center)
	if on.has(Rules.Trait.DOMINO) and fell:
		for i: int in _linked():
			_topple(i)
	if touched and main:
		links_hit.emit(all.size(), center)
	if main:
		links.last_attack = attack
	if on.has(Rules.Trait.BLASTER) and main:
		_blast(attack)
	elif shot.gem == Rules.Gem.LOAN and main:
		_link.fill(0)


# Lo stesso colpo su who, e il fulmine che ci arriva lungo i fili. Risponde
# true se qualcuno è andato a terra.
func _spread(who: PackedInt32Array, attack: AttackInfo, center: Vector2, from: Vector2) -> bool:
	if who.is_empty():
		return false
	var hit: AttackInfo = attack.with_damage(attack.damage)
	hit.can_react = attack.can_react
	hit.burn_grows = attack.burn_grows
	hit.burn_growth_steps = attack.burn_growth_steps
	hit.max_hp_share = attack.max_hp_share
	hit.elite_max_hp_share = attack.elite_max_hp_share
	hit.single_target = false
	hit.second_target = 0.0
	hit.weakest_target = false
	hit.chain_jumps = 0
	hit.seek_radius = 0.0
	hit.tip_multiplier = 1.0
	var path: PackedVector2Array = PackedVector2Array([from])
	path.append_array(_positions_of(who))
	var keep: Array = _begin_count(true)
	for i: int in who:
		_forced[i] = true
	super.on_area_damage_requested(TechniqueData.Shape.CIRCLE, center, center, 1.0, hit)
	var fell: bool = _fell_now
	_end_count(keep)
	chain_struck.emit(web(path), attack.attack_type)
	return fell


# Lega i nemici presi, i più vicini al centro per primi,
# fino al massimo.
func _bind(shot: Rules.Shot, struck: Dictionary, center: Vector2) -> void:
	var fresh: Array = []
	for i: int in _count:
		if _hp[i] <= 0.0 or _link[i] == 1:
			continue
		var takes: bool = struck.has(i)
		if not takes and shot.gem == Rules.Gem.LONG_THREAD:
			for j: int in struck:
				if _pos[i].distance_to(_pos[j]) <= links.config.wide_radius + _radius[i]:
					takes = true
					break
		if takes:
			fresh.append([_pos[i].distance_squared_to(center), i])
	fresh.sort()
	var room: int = links.config.max_links - linked_count()
	for k: int in mini(room, fresh.size()):
		_link[fresh[k][1]] = 1


# --- I caratteri sui nemici ---------------------------------------------------------------

func _apply_traits(shot: Rules.Shot, all: Dictionary, attack: AttackInfo, center: Vector2) -> void:
	var on: Dictionary = shot.active
	var rules: Rules.Config = links.config
	var dead: int = 0
	for i: int in all:
		if _hp[i] <= 0.0:
			dead += 1
			if on.has(Rules.Trait.HEIR) and _elite_id[i] < 0:
				_pass_link(i, all)
			continue
		if on.has(Rules.Trait.PASSER) and shot.previous != null:
			_apply_attack_states(i, shot.previous)
		if _elite_id[i] >= 0:
			continue
		if on.has(Rules.Trait.PIVOT):
			_knock[i] = ((center - _pos[i]) * rules.pull_share).limit_length(rules.pull_max)
		if on.has(Rules.Trait.ANCHOR):
			_pin_left[i] = maxf(_pin_left[i], rules.anchor_seconds)
		if on.has(Rules.Trait.LEASH):
			_status[i] |= STATUS_WEAKENED
			_weaken_factor[i] = 0.0
			_weaken_left[i] = maxf(_weaken_left[i], rules.leash_seconds)
			_write_look(i)
	if on.has(Rules.Trait.SAP):
		heal_requested.emit(minf(rules.sap_per_enemy * all.size(), rules.sap_max))
	if on.has(Rules.Trait.HARVEST) and dead > 0:
		focus_requested.emit(minf(rules.harvest_focus * dead, rules.harvest_max))


# Eredità: il filo di chi è morto passa al nemico slegato più vicino.
func _pass_link(dead: int, all: Dictionary) -> void:
	var best: int = -1
	var best_distance: float = links.config.heir_radius
	for i: int in _count:
		if _hp[i] <= 0.0 or _link[i] == 1 or all.has(i):
			continue
		var distance: float = _pos[i].distance_to(_pos[dead])
		if distance < best_distance:
			best = i
			best_distance = distance
	if best != -1 and linked_count() < links.config.max_links:
		_link[best] = 1


# Miccia: se il colpo ha fatto reagire un nemico, i legati lontani prendono il
# segno che aveva lui, così reagiscono anche loro.
func _light_fuse(others: PackedInt32Array, attack: AttackInfo) -> void:
	var mark: int = _type_index.get(attack.attack_type, 0)
	if not attack.can_react or mark == 0:
		return
	for old: int in _struck_marks:
		if old != 0 and _reaction_of[old * ELEMENT_SLOTS + mark] != -1:
			for i: int in others:
				_set_mark(i, old)
			return


# Domino: a terra come da un colpo sulla debolezza (gli élite no). Non ridà Focus.
func _topple(i: int) -> void:
	if _elite_id[i] >= 0 or _state[i] == STATE_DOWNED:
		return
	_state[i] = STATE_DOWNED
	_down_left[i] = _knockdown_seconds
	_down_age[i] = 0.0
	_rise_left[i] = 0.0
	_fall_right[i] = 1 if _pos[i].x >= _tamer_pos.x else 0
	_write_look(i)


# Detonatore: ogni legato scoppia; lo scoppio ferisce chi gli sta attorno e non lega.
func _blast(attack: AttackInfo) -> void:
	var points: PackedVector2Array = linked_positions()
	_link.fill(0)
	if points.is_empty():
		return
	var blast: AttackInfo = AttackInfo.new(attack.damage * links.config.burst_damage, attack.attack_type, false)
	blast.source = attack.source
	for point: Vector2 in points:
		var keep: Array = _begin_count(false)
		super.on_area_damage_requested(TechniqueData.Shape.CIRCLE, point, point, links.config.burst_radius, blast)
		_end_count(keep)
	links_burst.emit(points, links.config.burst_radius, attack.attack_type.color)


# --- L'anteprima nel Focus -------------------------------------------------------------------

## Cosa farebbe questa coda ai nemici come sono adesso. aims: [a, b] di ogni
## mossa. Risponde {rows: [...], linked: posizioni dei legati alla fine}.
func preview(moves: Array[TechniqueData], owners: PackedInt32Array, aims: Array) -> Dictionary:
	var linked: Dictionary = {}
	for i: int in _linked():
		linked[i] = true
	var rows: Array = []
	for place: int in moves.size():
		var move: TechniqueData = moves[place]
		var on: Dictionary = links.active_at(moves, owners, place)
		var row: Dictionary = {"neutral": _is_neutral(move), "scale": links.scale_at(moves, owners, place, linked.size()), "struck": 0, "reach": 0, "broken": false}
		rows.append(row)
		if row.neutral:
			continue
		var struck: Dictionary = _would_strike(move, aims[place][0], aims[place][1], row.scale)
		var touched: bool = on.has(Rules.Trait.HOOK) and not linked.is_empty()
		for i: int in struck:
			touched = touched or linked.has(i)
		if not touched and not linked.is_empty() and not struck.is_empty():
			row.broken = true
			linked.clear()
		row.struck = struck.size()
		var all: Dictionary = struck.duplicate()
		if touched:
			all.merge(linked)
		row.reach = all.size()
		var gem: int = links.gem_of(move)
		for i: int in struck:
			if linked.size() < links.config.max_links:
				linked[i] = true
		if gem == Rules.Gem.LONG_THREAD:
			for i: int in _count:
				if linked.size() >= links.config.max_links:
					break
				if _hp[i] > 0.0 and not linked.has(i):
					for j: int in struck:
						if _pos[i].distance_to(_pos[j]) <= links.config.wide_radius + _radius[i]:
							linked[i] = true
							break
		if gem == Rules.Gem.LOAN:
			linked.clear()
	return {"rows": rows, "linked": _positions_of(PackedInt32Array(linked.keys()))}


# Le mosse che al lancio non colpiscono nessuno: non legano e non spezzano.
static func _is_neutral(move: TechniqueData) -> bool:
	if move.barrier_life > 0.0 or move.summon_count > 0:
		return true
	return move.effect in [TechniqueData.Effect.STAT_BOOST, TechniqueData.Effect.NEEDLE_STORM, TechniqueData.Effect.SQUAD_BOOST, TechniqueData.Effect.HEARTBEAT_RUSH, TechniqueData.Effect.DECOY, TechniqueData.Effect.SHIELD, TechniqueData.Effect.REWIND, TechniqueData.Effect.TRAP]


func _would_strike(move: TechniqueData, a: Vector2, b: Vector2, scale: float) -> Dictionary:
	var out: Dictionary = {}
	var shape: TechniqueData.Shape = move.shape
	var size: float = move.radius * scale
	if shape == TechniqueData.Shape.LINE:
		size = move.width * scale
	elif shape == TechniqueData.Shape.CONE:
		size = minf(move.angle_degrees * scale, 360.0)
	else:
		shape = TechniqueData.Shape.CIRCLE
	if move.effect == TechniqueData.Effect.CHAIN:
		size = move.attack_range
	if shape != TechniqueData.Shape.CIRCLE:
		b = a + (b - a) * (1.0 + (scale - 1.0) * 0.5)
	var length: float = a.distance_to(b)
	if shape != TechniqueData.Shape.CIRCLE and length <= 0.001:
		return out
	var direction: Vector2 = (b - a) / length if length > 0.001 else Vector2.ZERO
	var single: bool = move.single_target or move.effect == TechniqueData.Effect.CHAIN or move.effect == TechniqueData.Effect.FLURRY
	var nearest: int = -1
	for i: int in _count:
		if _hp[i] <= 0.0 or not super._inside_area(i, shape, a, direction, length, size, deg_to_rad(size) * 0.5):
			continue
		if not single:
			out[i] = true
		elif nearest == -1 or _pos[i].distance_squared_to(a) < _pos[nearest].distance_squared_to(a):
			nearest = i
	if nearest != -1:
		out[nearest] = true
		for jump: int in (move.chain_jumps if move.effect == TechniqueData.Effect.CHAIN else 0):
			var next: int = -1
			for i: int in _count:
				if _hp[i] > 0.0 and not out.has(i) and _pos[i].distance_to(_pos[nearest]) <= move.chain_range and (next == -1 or _pos[i].distance_squared_to(_pos[nearest]) < _pos[next].distance_squared_to(_pos[nearest])):
					next = i
			if next == -1:
				break
			out[next] = true
			nearest = next
	return out


## I fili più corti che tengono insieme tutti i punti, a coppie (partenza, arrivo).
static func web(points: PackedVector2Array) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	var near: PackedInt32Array = PackedInt32Array()
	var done: PackedByteArray = PackedByteArray()
	near.resize(points.size())
	done.resize(points.size())
	if points.size() > 0:
		done[0] = 1
	for step: int in points.size() - 1:
		var best: int = -1
		for i: int in points.size():
			if done[i] == 0 and (best == -1 or points[i].distance_squared_to(points[near[i]]) < points[best].distance_squared_to(points[near[best]])):
				best = i
		out.append(points[near[best]])
		out.append(points[best])
		done[best] = 1
		for i: int in points.size():
			if done[i] == 0 and points[i].distance_squared_to(points[best]) < points[i].distance_squared_to(points[near[i]]):
				near[i] = best
	return out
