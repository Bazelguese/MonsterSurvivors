class_name SquadLight
extends RefCounted
## La lucciola (GaugeData.Fill.BLINK): la luce che si accende e si spegne da sola, e quanto manca. Con lei
## le passive Interruttore, Luce amara e Falsa luce. È un pezzo della Squadra: i segnali sono i suoi.

const Effect := PassiveData.Effect
## In quanto si accende o si spegne la lanterna.
const FADE: float = 0.3

var _squad: Squad
var _left: Dictionary[int, float] = {}
var _told: Dictionary[int, String] = {}
## Chi ha lasciato la luce finta.
var _fake: Dictionary[int, bool] = {}


func _init(squad: Squad) -> void:
	_squad = squad


func gauge_of(m: int) -> GaugeData:
	var gauge: GaugeData = _squad._gauges.of(m)
	return gauge if gauge != null and gauge.fill == GaugeData.Fill.BLINK else null


func reset(m: int = -1) -> void:
	for k: int in _told.keys():
		if m == -1 or k == m:
			_squad.gauge_note_changed.emit(k, "")
			_told.erase(k)
	for k: int in _left.keys():
		if m == -1 or k == m:
			_left.erase(k)
			_put_out_fake(k)


func is_lit(m: int) -> bool:
	return gauge_of(m) != null and _squad._gauges.value(m) > 0.5


## Quanto è accesa la lanterna da vedere: sale e scende in fretta, non di colpo.
func glow_of(m: int) -> float:
	var gauge: GaugeData = gauge_of(m)
	if gauge == null:
		return 0.0
	var since: float = clampf((gauge.seconds_each - left_of(m)) / FADE, 0.0, 1.0)
	return since if is_lit(m) else 1.0 - since


## Quanti secondi di gioco mancano al prossimo cambio.
func left_of(m: int) -> float:
	return _left.get(m, 0.0)


func advance(sim_delta: float) -> void:
	for m: int in _squad.monsters.size():
		var gauge: GaugeData = gauge_of(m)
		if gauge == null:
			continue
		if not _left.has(m):
			_left[m] = gauge.seconds_each
		if not _squad._stands(m):
			_put_out_fake(m)
			continue
		_left[m] -= sim_delta
		if _left[m] <= 0.0:
			turn(m)
		var note: String = "ancora %d s" % ceili(_left[m])
		if _told.get(m, "") != note:
			_told[m] = note
			_squad.gauge_note_changed.emit(m, note)


## La luce del mostro m si rovescia, e il ritmo riparte.
func turn(m: int) -> void:
	var lit: bool = is_lit(m)
	_left[m] = gauge_of(m).seconds_each
	_squad._gauges._put(m, 0.0 if lit else 1.0)
	_put_out_fake(m)
	var passive: PassiveData = _squad._inborn.with(m, Effect.FALSE_LIGHT)
	if lit and passive != null and _squad._stands(m):
		_fake[m] = true
		_squad.bait_left.emit(HordeWiles.Bait.LIGHT, m, _squad._world_positions[m], passive.radius, INF)


func _put_out_fake(m: int) -> void:
	if _fake.erase(m):
		_squad.bait_gone.emit(HordeWiles.Bait.LIGHT, m)


# --- Le mosse -----------------------------------------------------------------

## Il cerchio e i colpi della mossa con quella luce: [quanto è più largo, quanti ne prende (0 = i suoi)].
static func worth(move: TechniqueData, lit: bool) -> Vector2:
	return Vector2(move.lit_area if lit and move.lit_area > 0.0 else 1.0, move.dark_picks if not lit and move.dark_picks > 0 else 0)


## Come sarà la luce del mostro m quando tocca a questa mossa: lights ricorda quelle prima.
func foreseen(m: int, lights: Dictionary) -> bool:
	return lights.get(m, is_lit(m))


## La mossa del mostro m è passata: con Interruttore la prossima trova la luce rovesciata.
func foresee(m: int, lights: Dictionary) -> void:
	if gauge_of(m) != null and _squad._inborn.with(m, Effect.SWITCH) != null:
		lights[m] = not foreseen(m, lights)


## Cosa promette la mossa con quella luce ("" = niente).
static func note_for(move: TechniqueData, lit: bool) -> String:
	if move.lit_area > 1.0:
		return "a luce accesa: più largo" if lit else "a luce spenta"
	if move.dark_picks > 0:
		return "a luce spenta: %d colpi" % move.dark_picks if not lit else "a luce accesa: %d colpi" % move.pick_count
	return ""


## La mossa del mostro m è partita: Interruttore.
func launched(m: int) -> void:
	if gauge_of(m) != null and _squad._inborn.with(m, Effect.SWITCH) != null:
		turn(m)


## Un élite ha colpito il mostro m: Luce amara.
func struck(m: int, elite: int) -> void:
	var passive: PassiveData = _squad._inborn.with(m, Effect.BITTER_LIGHT)
	if passive != null and elite >= 0 and is_lit(m):
		_squad.elite_embittered.emit(elite, m, passive.seconds, passive.radius)
