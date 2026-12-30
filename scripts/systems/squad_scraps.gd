class_name SquadScraps
extends RefCounted
## La zavorra dello scorpione (GaugeData.Fill.SCRAPS): i pezzi che i nemici caduti vicino gli
## lasciano addosso, quanto lo fanno più forte e più lento, quelli che Ballast Drop lascia a terra
## e quelli che Lodestone richiama. È un pezzo della Squadra: i segnali sono i suoi.

## Quanto corre un pezzo richiamato, e quanto è largo il suo colpo.
const RECALL_SPEED: float = 15.0
const RECALL_WIDTH: float = 0.7
## Al massimo tanti pezzi a terra insieme.
const MOST: int = 40

# Un pezzo a terra: dove, per quanto ancora, e chi l'ha buttato. blow = torna indietro, con quel colpo.
class Scrap:
	var at: Vector2
	var left: float = 0.0
	var life: float = 0.0
	var owner: int = -1
	var blow: AttackInfo
	var from: Vector2
	var struck: bool = false

var _squad: Squad
var _view: ScrapView
var _scraps: Array[Scrap] = []
## I nemici caduti vicino che non hanno ancora fatto un pezzo.
var _told: int = 0
var _carriers: Array = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(squad: Squad) -> void:
	_squad = squad
	_rng.seed = 29


func _gauge(m: int) -> GaugeData:
	var gauge: GaugeData = _squad._gauges.of(m)
	return gauge if gauge != null and gauge.fill == GaugeData.Fill.SCRAPS else null


## Quanti pezzi interi porta il mostro m.
func carried(m: int) -> int:
	return floori(_squad._gauges.value(m) + 0.001) if _gauge(m) != null else 0


## Quanto va più piano il mostro m per il peso.
func pace(m: int) -> float:
	return maxf(1.0 - _squad._gauges.of(m).weight_slow * carried(m), 0.2) if _gauge(m) != null else 1.0


## Le riserve che rendono più forte l'attacco base (i pezzi dello scorpione, le branchie dell'axolotl). Per le altre
## weight_damage è un'altra cosa: quanto fa una bolla, un aculeo, un morso alla testa finta.
const WEIGHING: Array[GaugeData.Fill] = [GaugeData.Fill.SCRAPS, GaugeData.Fill.CLOCK]


## Quanto fanno più male i suoi attacchi per il peso.
func weight(m: int) -> float:
	var gauge: GaugeData = _squad._gauges.of(m)
	return 1.0 + gauge.weight_damage * floorf(_squad._gauges.value(m) + 0.001) if gauge != null and WEIGHING.has(gauge.fill) else 1.0


## Sono caduti dei nemici, chiunque li abbia battuti: chi raccoglie, lì vicino, prende i pezzi.
func fell(kinds: Array[EnemyData], positions: PackedVector2Array) -> void:
	for m: int in _squad.monsters.size():
		var gauge: GaugeData = _gauge(m)
		if gauge == null or _squad._is_out(m) or _squad._is_down(m):
			continue
		var gained: float = 0.0
		for k: int in positions.size():
			if positions[k].distance_to(_squad._world_positions[m]) <= gauge.radius:
				gained += gauge.elite_falls if kinds[k] != null and kinds[k].elite else 1.0 / gauge.falls_each
		if gained > 0.0:
			_squad._gauges.rise(m, gained)


## La mossa move del mostro m, che aveva held pezzi, è partita verso at.
func launched(m: int, move: TechniqueData, held: float, at: Vector2) -> void:
	if move.scrap_seconds > 0.0 and move.gauge_spend != 0:
		drop(m, floori(held + 0.001), at, move.radius, move.scrap_seconds)
	if move.recall_damage > 0.0:
		_recall(m, move)


## Lascia a terra count pezzi del mostro m, sparsi attorno ad at.
func drop(m: int, count: int, at: Vector2, radius: float, seconds: float) -> void:
	for k: int in count:
		while _scraps.size() >= MOST:
			_scraps.remove_at(0)
		var scrap: Scrap = Scrap.new()
		# A spirale, così non cadono uno sull'altro.
		scrap.at = _squad._free_place(at + Vector2.from_angle(k * 2.39996 + _rng.randf_range(-0.3, 0.3)) * radius * 0.9 * sqrt((k + 0.5) / count), true)
		scrap.life = seconds
		scrap.left = seconds
		scrap.owner = m
		_scraps.append(scrap)


## Il mostro m perde la corazza: quello che aveva addosso gli cade attorno.
func shed(m: int, seconds: float) -> void:
	drop(m, carried(m), _squad._world_positions[m], 1.4, seconds)
	_squad._gauges.gain(m, -_squad._gauges.value(m))


func _recall(m: int, move: TechniqueData) -> void:
	for scrap: Scrap in _scraps:
		if scrap.owner != m or scrap.blow != null:
			continue
		var blow: AttackInfo = AttackInfo.new(move.recall_damage * _squad._stat_multiplier(m, MonsterData.Stat.POWER), move.type, false)
		blow.source = m
		blow.can_react = false
		scrap.blow = blow
		scrap.from = scrap.at
		scrap.struck = false


## I pezzi a terra passano; quelli richiamati corrono da chi li ha buttati e feriscono chi trovano.
func advance(sim_delta: float) -> void:
	var k: int = 0
	while k < _scraps.size():
		var scrap: Scrap = _scraps[k]
		if scrap.blow == null:
			scrap.left -= sim_delta
			if scrap.left <= 0.0 or scrap.owner >= _squad.monsters.size():
				_scraps.remove_at(k)
			else:
				k += 1
			continue
		if _squad._is_out(scrap.owner) or _squad._is_down(scrap.owner):
			# Non c'è più chi lo chiama: resta dov'è.
			scrap.blow = null
			continue
		var before: Vector2 = scrap.at
		var home: Vector2 = _squad._world_positions[scrap.owner]
		scrap.at = before.move_toward(home, RECALL_SPEED * sim_delta)
		if not scrap.struck and scrap.at.distance_to(home) <= scrap.from.distance_to(home) * 0.5:
			# A metà strada ferisce chi c'è lungo tutta la sua linea, una volta sola.
			scrap.struck = true
			_squad.touch_fired.emit(TechniqueData.Shape.LINE, scrap.from, home, RECALL_WIDTH, scrap.blow)
		if scrap.at.distance_to(home) < 0.3:
			_squad._gauges.rise(scrap.owner, 1.0)
			_scraps.remove_at(k)
		else:
			k += 1
	if _scraps.size() != _told:
		_told = _scraps.size()
		_squad.scraps_told.emit(_told)


## Quanti pezzi ci sono a terra, e dove.
func spots() -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	for scrap: Scrap in _scraps:
		out.append(scrap.at)
	return out


## Tutto da capo.
func clear() -> void:
	_scraps.clear()


## Disegna i pezzi: a terra, in volo, e addosso a chi li porta.
func draw(sim_delta: float) -> void:
	_carriers.clear()
	for m: int in _squad.monsters.size():
		var count: int = carried(m)
		if count > 0 and not _squad._is_out(m) and not _squad._is_down(m) and _squad._scene_spots.is_empty() and _squad._views[m].visible:
			_carriers.append([_squad._world_positions[m], count, _squad.monsters[m].stages[_squad._stage[m]].sprite_size, _squad._stage[m]])
	if _view == null:
		if _carriers.is_empty() and _scraps.is_empty():
			return
		_view = ScrapView.new()
		_view.terrain = _squad.terrain
		_squad.add_child(_view)
	_view.advance(sim_delta, _scraps, _carriers, _squad._current_tilt(), _squad._camera_turn)
