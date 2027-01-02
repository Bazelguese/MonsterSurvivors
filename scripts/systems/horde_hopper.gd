class_name HordeHopper
extends RefCounted
## I rimbalzi del ratto canguro (GaugeData.Fill.HOPS): di testa in testa finché ne trova una abbastanza vicina, poi atterra
## con una sventagliata di sabbia. Il volo lo muove l'orda, che sa dove sono le teste; la Squadra dice com'è il ratto. Tiene
## anche chi Bite the Dust può accecare di nuovo. È un pezzo dell'orda: i segnali sono i suoi.

## Quanto è alto un salto sopra le due teste, e in quanto si tocca terra alla fine.
const HOP_HEIGHT: float = 1.1
const DROP_SECONDS: float = 0.18
## Un salto corto dura comunque questa parte del suo tempo.
const SHORT_HOP: float = 0.6
## Un compagno è una testa come le altre: il suo numero, per non confonderlo con quello di un nemico.
const MATE_KEY: int = -10

## Com'è adesso un ratto: lo dice la Squadra.
class Jumper:
	var most: int = 1
	var reach: float = 4.0
	var hop_seconds: float = 0.4
	var growth: float = 0.0
	## Il colpo del primo rimbalzo.
	var blow: AttackInfo
	var spray: float = 0.0
	var spray_each: float = 0.0
	var long_row: int = 0
	## Più lontano di così dal domatore non va, se non per tornare verso di lui.
	var strays: float = INF
	## Ha una mossa in coda: resta sospeso dov'è.
	var paused: bool = false
	## È in sella, o non si sposta: rimbalza il colpo e basta.
	var seated: bool = false
	## Ha mangiato dei frutti: sulla testa il colpo lo dà la Squadra (row_hopped), qui solo la sabbia alla fine.
	var fruity: bool = false
	## Anche sulle vostre: le teste dei compagni: chi → [dove, quanto è alta].
	var mates: Dictionary[int, Array] = {}

class Row:
	var at: Vector2 = Vector2.ZERO
	var lift: float = 0.0
	var from: Vector2 = Vector2.ZERO
	var from_lift: float = 0.0
	## Dove va: il numero di un nemico, o di un compagno (sotto MATE_KEY).
	var prey: int = 0
	var share: float = 0.0
	## Se c'è una roccia fra le due teste (LeapArc.plan).
	var arc: PackedFloat32Array = PackedFloat32Array()
	var hops: int = 0
	var limit: int = 0
	var last: int = 0
	var touched: Dictionary[int, bool] = {}
	var falling: bool = false
	var told_full: bool = false

var _horde: Horde
var jumpers: Dictionary[int, Jumper] = {}
var rows: Dictionary[int, Row] = {}
var _blind_until: Dictionary[int, float] = {}
var _now: float = 0.0


func _init(horde: Horde) -> void:
	_horde = horde


func tended(m: int, jumper: Jumper) -> void:
	jumpers[m] = jumper


## Il ratto m non c'è più, o non può saltare: la fila finisce senza sventagliata.
func dropped(m: int) -> void:
	jumpers.erase(m)
	rows.erase(m)


## Il ratto m parte da from verso la testa più vicina entro reach; kept sono i rimbalzi che aveva già.
func start(m: int, from: Vector2, reach: float, kept: int = 0) -> void:
	if not jumpers.has(m):
		return
	var row: Row = Row.new()
	row.at = from
	row.from = from
	row.hops = kept
	row.limit = kept + jumpers[m].most
	row.prey = _next(m, row, reach)
	if row.prey == 0:
		if kept > 0:
			# Non c'è nessuno: finisce lì, coi rimbalzi che aveva.
			rows[m] = row
			_end(m, row)
		return
	rows[m] = row
	_plan(m, row)
	_horde.row_started.emit(m, _place_of(m, row.prey)[0])


## Il ratto m lancia una mossa da at: atterra adesso.
func cut(m: int, at: Vector2) -> void:
	if rows.has(m):
		rows[m].at = at
		_end(m, rows[m])


## La fila di m aspetta che lui ricada (By Leaps and Bounds): intanto non c'è.
func lifted(m: int) -> void:
	rows.erase(m)


## Bite the Dust per aria: la fila di m può andare avanti di altre more teste.
func stretched(m: int, more: int) -> void:
	if rows.has(m):
		rows[m].limit += more


## Mai dove pensi: l'attacco dell'élite id è andato a vuoto, e m gli va in testa.
func dodged(m: int, id: int) -> void:
	var i: int = _horde._elite_index(id)
	if i < 0 or not rows.has(m) or rows[m].falling:
		return
	var row: Row = rows[m]
	row.from = row.at
	row.from_lift = row.lift
	row.share = 0.0
	row.prey = _horde._uid[i]
	row.limit = maxi(row.limit, row.hops + 1)
	_plan(m, row)


## Se la sabbia di move acceca l'élite i: al più ogni tanto. Sbaglia il prossimo attacco.
func blinds(i: int, move: TechniqueData) -> bool:
	var id: int = _horde._elite_id[i]
	if _blind_until.get(id, 0.0) > _now:
		return false
	_blind_until[id] = _now + move.dazzle_elite_every
	_horde.elite_blinded.emit(id)
	return true


# --- Le teste -----------------------------------------------------------------

func _index_of(uid: int) -> int:
	var i: int = _horde._uid.find(uid)
	return i if i >= 0 and i < _horde._count and _horde._hp[i] > 0.0 else -1


# Dov'è una testa, e quanto è alta (vuoto = non c'è più).
func _place_of(m: int, key: int) -> Array:
	if key <= MATE_KEY:
		return jumpers[m].mates.get(MATE_KEY - key, [])
	var i: int = _index_of(key)
	return [_horde._pos[i], _horde._kind_draw_half[_horde._type[i]] * 1.7] if i >= 0 else []


# La prossima testa entro reach (0 = nessuna): il nemico più vicino non ancora preso; un élite anche di nuovo, ma mai due
# volte di seguito, e così un compagno, se di nemici non ce n'è.
func _next(m: int, row: Row, reach: float) -> int:
	var best: int = 0
	var nearest: float = INF
	for i: int in _horde._mixed.around(row.at, reach):
		var uid: int = _horde._uid[i]
		if uid == row.last or row.touched.has(uid) and _horde._elite_id[i] < 0 or _horde._is_airborne(i):
			continue
		var gap: float = _horde._pos[i].distance_to(row.at)
		if gap < nearest and _horde._pos[i].distance_to(_horde._tamer_pos) <= maxf(jumpers[m].strays, row.at.distance_to(_horde._tamer_pos)):
			nearest = gap
			best = uid
	if best != 0:
		return best
	for mate: int in jumpers[m].mates:
		var gap: float = (jumpers[m].mates[mate][0] as Vector2).distance_to(row.at)
		if MATE_KEY - mate != row.last and gap <= reach and gap < nearest:
			nearest = gap
			best = MATE_KEY - mate
	return best


# --- Il tempo -----------------------------------------------------------------

func advance(sim_delta: float) -> void:
	_now += sim_delta
	if rows.is_empty():
		return
	for m: int in rows.keys():
		if not jumpers.has(m):
			rows.erase(m)
			continue
		var row: Row = rows[m]
		if not jumpers[m].paused and sim_delta > 0.0:
			_hop(m, row, jumpers[m], sim_delta)
		if rows.has(m):
			_horde.row_moved.emit(m, row.at, row.lift)


func _hop(m: int, row: Row, jumper: Jumper, sim_delta: float) -> void:
	if row.falling:
		row.share += sim_delta / DROP_SECONDS
		row.lift = row.from_lift * maxf(1.0 - row.share * row.share, 0.0)
		if row.share >= 1.0:
			_end(m, row)
		return
	var place: Array = _place_of(m, row.prey)
	if place.is_empty():
		# È caduto prima: ne cerca un altro da dov'è.
		_turn(m, row, jumper)
		return
	var goal: Vector2 = place[0]
	var whole: float = maxf(row.from.distance_to(goal), 0.01)
	row.share += sim_delta / (jumper.hop_seconds * clampf(whole / jumper.reach, SHORT_HOP, 2.0))
	var share: float = minf(row.share, 1.0)
	row.at = row.from.lerp(goal, share)
	row.lift = lerpf(row.from_lift, place[1], share) + sin(share * PI) * HOP_HEIGHT
	if not row.arc.is_empty():
		row.lift = maxf(row.lift, LeapArc.lift(row.arc, share, 1.0, HOP_HEIGHT))
	if share >= 1.0:
		_land_on(m, row, jumper)
		_turn(m, row, jumper)


# Verso la prossima testa, o giù.
func _turn(m: int, row: Row, jumper: Jumper) -> void:
	row.from = row.at
	row.from_lift = row.lift
	row.share = 0.0
	row.prey = _next(m, row, jumper.reach) if row.hops < row.limit else 0
	row.falling = row.prey == 0
	_plan(m, row)


# La strada fino alla prossima testa: sopra le rocce, se ce ne sono.
func _plan(m: int, row: Row) -> void:
	row.arc = PackedFloat32Array()
	if row.prey != 0 and _horde._obstacles() != null:
		row.arc = LeapArc.plan(_horde.map_shape, row.from, _place_of(m, row.prey)[0], _horde.config.obstacle_leap_clearance, _horde.config.obstacle_leap_rise)


func _land_on(m: int, row: Row, jumper: Jumper) -> void:
	var key: int = row.prey
	row.last = key
	row.touched[key] = true
	row.hops += 1
	var mate: int = -1
	if key <= MATE_KEY:
		mate = MATE_KEY - key
	elif jumper.fruity:
		_horde._notes.count(&"HEADS_HOPPED", m)
	else:
		_horde._notes.count(&"HEADS_HOPPED", m)
		var at: Vector2 = _place_of(m, key)[0]
		var blow: AttackInfo = _blow(jumper, mini(row.hops - 1, jumper.most))
		blow.single_target = true
		_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, at, at, 0.05, blow)
	if row.hops >= jumper.most and not row.told_full:
		row.told_full = true
		_horde._notes.count(&"FULL_ROWS", m)
		if jumper.most >= jumper.long_row:
			_horde._notes.count(&"LONG_ROWS", m)
	_horde.row_hopped.emit(m, row.hops, row.at, row.lift, mate)


static func _blow(jumper: Jumper, before: int) -> AttackInfo:
	var blow: AttackInfo = jumper.blow.with_damage(jumper.blow.damage * (1.0 + jumper.growth * before))
	blow.leaves_mark = true
	return blow


# Atterra: la sabbia ferisce chi ha attorno, più largo a ogni rimbalzo.
func _end(m: int, row: Row) -> void:
	rows.erase(m)
	var jumper: Jumper = jumpers[m]
	var hops: int = mini(row.hops, jumper.most)
	var radius: float = jumper.spray + jumper.spray_each * hops
	if hops > 0:
		_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, row.at, row.at, radius, _blow(jumper, hops))
	_horde.row_ended.emit(m, row.at, radius if hops > 0 else 0.0)


func clear() -> void:
	rows.clear()
	_blind_until.clear()
