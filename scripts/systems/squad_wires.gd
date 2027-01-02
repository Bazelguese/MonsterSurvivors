class_name SquadWires
extends RefCounted
## La rana pescatrice (GaugeData.Fill.WIRES): a chi dà l'altro capo di ogni filo, quando si spezza, e la
## corrente che ci passa a ogni suo attacco. Con lei Presa di corrente, Corto circuito e Messa a terra. Chi
## prende la scossa lo sa l'orda (HordeWires). È un pezzo della Squadra: i segnali sono i suoi.

const Effect := PassiveData.Effect
const TAMER: int = -1
## Da che parte della lunghezza massima il filo si vede teso.
const TENSE_FROM: float = 0.8

var _squad: Squad
## I compagni al filo di ognuna, l'ultimo che ha usato una mossa in fondo. Vuoto = il domatore.
var _mates: Dictionary[int, PackedInt32Array] = {}
## Da quanti secondi ogni compagno è collegato: [rana, compagno] -> secondi.
var _since: Dictionary[Array, float] = {}
## Chi ha abboccato: rana -> dove.
var _hooked: Dictionary[int, Vector2] = {}
var _grounded: Array[PackedInt32Array] = []
## I fili da disegnare: [di chi, da, a, quanto è teso, verso chi (0 un compagno, 1 il domatore, 2 un nemico), quale compagno].
var shown: Array[Array] = []


func _init(squad: Squad) -> void:
	_squad = squad


func gauge_of(m: int) -> GaugeData:
	var gauge: GaugeData = _squad._gauges.of(m)
	return gauge if gauge != null and gauge.fill == GaugeData.Fill.WIRES else null


func reset(m: int = -1) -> void:
	for k: int in _mates.keys():
		if m == -1 or k == m:
			_mates.erase(k)
			_squad.wires_cut.emit(k)
	_drop_mate(m)
	for k: int in _hooked.keys():
		if m == -1 or k == m:
			_hooked.erase(k)


func _drop_mate(m: int) -> void:
	for k: int in _mates:
		var kept: PackedInt32Array = PackedInt32Array()
		for mate: int in _mates[k]:
			if m != -1 and mate != m:
				kept.append(mate)
		_mates[k] = kept
	for pair: Array in _since.keys():
		if m == -1 or pair[0] == m or pair[1] == m:
			_since.erase(pair)


## Il mostro m ha usato una mossa: prende un capo del filo di ogni rana pescatrice.
func used(m: int) -> void:
	for k: int in _squad.monsters.size():
		if k == m or gauge_of(k) == null:
			continue
		var mates: PackedInt32Array = _mates.get(k, PackedInt32Array())
		var at: int = mates.find(m)
		if at >= 0:
			mates.remove_at(at)
		mates.append(m)
		while mates.size() > roundi(_squad._gauges.usual(k)):
			_since.erase([k, mates[0]])
			mates.remove_at(0)
		_mates[k] = mates


# --- I fili -------------------------------------------------------------------

func _reach(m: int) -> float:
	return gauge_of(m).reach * _squad._stat_multiplier(m, MonsterData.Stat.REACH)


## I compagni che adesso sono davvero collegati a m: in piedi, e non troppo lontani.
func linked(m: int) -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	if gauge_of(m) == null or not _squad._stands(m):
		return out
	for mate: int in _mates.get(m, PackedInt32Array()):
		if _squad._stands(mate) and _squad._world_positions[mate].distance_to(_squad._world_positions[m]) <= _reach(m):
			out.append(mate)
	return out


# I pezzi di filo di m: [da lei, a lui, quanto è teso 0-1, 1 = al domatore, 2 = a chi ha abboccato].
func _pieces(m: int) -> Array[Array]:
	var out: Array[Array] = []
	var from: Vector2 = _squad._world_positions[m]
	var reach: float = _reach(m)
	for mate: int in linked(m):
		out.append([from, _squad._world_positions[mate], from.distance_to(_squad._world_positions[mate]) / reach, 0, mate])
	if out.is_empty() and m != _squad._ridden and from.distance_to(_squad._tamer_pos) <= reach:
		out.append([from, _squad._tamer_pos, from.distance_to(_squad._tamer_pos) / reach, 1])
	if _hooked.has(m):
		out.append([from, _hooked[m], from.distance_to(_hooked[m]) / reach, 2])
	return out


func hooked_told(spots: Dictionary[int, Vector2]) -> void:
	_hooked = spots.duplicate()


func advance(sim_delta: float) -> void:
	var marks: Array[Array] = []
	var grounded: Array[PackedInt32Array] = []
	for m: int in _squad.monsters.size():
		if gauge_of(m) == null:
			continue
		var mates: PackedInt32Array = linked(m)
		for pair: Array in _since.keys():
			if pair[0] == m and not mates.has(pair[1]):
				_since.erase(pair)
		for mate: int in mates:
			_since[[m, mate]] = _since.get([m, mate], 0.0) + sim_delta
		if _squad._stands(m):
			var pieces: Array[Array] = _pieces(m)
			_squad._gauges._put(m, mates.size())
			for piece: Array in pieces:
				marks.append([m] + piece)
			if _squad._inborn.with(m, Effect.EARTHED) != null and not mates.is_empty():
				var all: PackedInt32Array = mates.duplicate()
				all.append(m)
				grounded.append(all)
	if grounded != _grounded:
		_grounded = grounded
		_squad.grounded_changed.emit(grounded)
	shown = marks


## Scossa: la corrente corre in tutti i fili, e prende anche il più vicino a lei. Verso chi (INF = nessuno).
func shock(m: int, data: MonsterData, origin: Vector2, reach: float) -> Vector2:
	var near: Vector2 = _squad._fruits.aim(m, data, origin, reach)
	var pieces: Array[PackedVector2Array] = []
	for piece: Array in _pieces(m):
		pieces.append(PackedVector2Array([piece[0], piece[1]]))
		if not near.is_finite():
			var middle: Vector2 = ((piece[0] as Vector2) + piece[1]) * 0.5
			near = _squad.horde.nearest_enemy_position(middle, (piece[0] as Vector2).distance_to(piece[1]) * 0.5 + gauge_of(m).radius)
	if not near.is_finite():
		return near
	if _squad._fruits.fire_area(m, TechniqueData.Shape.CIRCLE, origin, near, data.base_attack_radius):
		# I frutti cambiano la scossa che parte da lei: i fili danno la loro.
		if not pieces.is_empty():
			_squad.wires_zapped.emit(m, pieces, _width(m), origin, 0.0, _squad._base_attack(m, data))
		return near
	var blow: AttackInfo = _squad._base_attack(m, data)
	_squad.wires_zapped.emit(m, pieces, _width(m), origin, reach, blow)
	return near


func _width(m: int) -> float:
	return gauge_of(m).radius * _squad._stat_multiplier(m, MonsterData.Stat.AREA)


# --- Le mosse -----------------------------------------------------------------

## La mossa move del mostro owner parte, mirata in at: Bigger Fish to Fry stacca i fili e li fa frustare.
func launched(owner: int, move: TechniqueData, at: Vector2) -> void:
	if move.wire_bonus > 0.0 and gauge_of(owner) != null:
		var ends: PackedVector2Array = PackedVector2Array()
		for piece: Array in _pieces(owner):
			if piece[3] == 0:
				ends.append(piece[1])
		if not ends.is_empty():
			_squad.wires_whipped.emit(owner, ends, at, _width(owner), _squad._base_attack(owner, _squad.monsters[owner]))
		_mates[owner] = PackedInt32Array()
		_squad._gauges._put(owner, 0.0)
	used(owner)


## Presa di corrente: la mossa di chi è al filo da abbastanza porta la scossa.
func rides(m: int, rider: HordeRiders.Rider) -> void:
	for k: int in _squad.monsters.size():
		var passive: PassiveData = _squad._inborn.with(k, Effect.POWER_SOCKET) if gauge_of(k) != null else null
		if passive != null and _since.get([k, m], 0.0) >= passive.seconds:
			_since[[k, m]] = 0.0
			rider.charger = k
			rider.affinity = _squad._stat_multiplier(k, MonsterData.Stat.AFFINITY)
			rider.charge_seconds = _squad.monsters[k].primary_type.state_seconds


## L'élite che sta in from ha preso il mostro m: con Corto circuito gli torna indietro da tutti i capi.
func struck(m: int, from: Vector2) -> void:
	for k: int in _squad.monsters.size():
		var passive: PassiveData = _squad._inborn.with(k, Effect.SHORT_CIRCUIT) if gauge_of(k) != null else null
		var mates: PackedInt32Array = linked(k)
		if passive == null or m != k and not mates.has(m):
			continue
		var blow: AttackInfo = _squad._base_attack(k, _squad.monsters[k])
		blow.damage *= passive.bonus
		if from.is_finite():
			_squad.base_area_attack_fired.emit(TechniqueData.Shape.LINE, _squad._world_positions[m], from + _squad._direction_to(_squad._world_positions[m], from) * 0.1, _width(k) * 2.0, blow)
		mates.append(k)
		for mate: int in mates:
			var at: Vector2 = _squad._world_positions[mate]
			_squad.base_area_attack_fired.emit(TechniqueData.Shape.CIRCLE, at, at, passive.radius, blow.with_damage(blow.damage))


func note_for(m: int, move: TechniqueData, held: float) -> String:
	if move.wire_bonus > 0.0 and gauge_of(m) != null:
		var many: int = floori(held + 0.001)
		return "nessun compagno al filo" if many == 0 else "%d fil%s: morso +%d%%" % [many, "o" if many == 1 else "i", roundi(move.wire_bonus * many * 100.0)]
	for k: int in _squad.monsters.size():
		var passive: PassiveData = _squad._inborn.with(k, Effect.POWER_SOCKET) if k != m and gauge_of(k) != null else null
		if passive != null and _since.get([k, m], 0.0) >= passive.seconds and move.hurts():
			return "ha la scossa: chi la prende resta carico"
	return ""
