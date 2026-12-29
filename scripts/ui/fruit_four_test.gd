class_name FruitFourTest
extends FruitEightTest
## I frutti sugli ultimi quattro mostri (docs/superpowers/plans/2026-12-29-frutti-gli-ultimi-quattro-*.md):
## montone, pipistrello, scorpione e axolotl, uno per gruppo. Ognuno prende il posto del furetto.
## Scena: scenes/tests/test_fruit_four.tscn. Dopo "--": --quit-at-end, --only=<gruppi>.
## Va lanciata con --headless --fixed-fps 60.

const FOUR: PackedStringArray = ["mangiano", "montone", "pipistrello", "scorpione", "axolotl", "canyon"]

## I nemici di prova si possono spostare (di norma sono inchiodati dove li si mette).
var _loose: bool = false


func _all_groups() -> PackedStringArray:
	return FOUR


func _place(at: Vector2, hp: float = LIFE, free: bool = false) -> int:
	return super(at, hp, free or _loose)


func _test_mangiano() -> void:
	_same(RosterLines.eaters().size(), RosterLines.files().size() - RosterLines.NO_FRUITS_YET.size(), "mangiano tutti i mostri del gioco, tranne chi aspetta la scheda")
	for name: String in ["agnello", "scorpione", "pipistrello", "axolotl"]:
		var data: MonsterData = load("res://data/monsters/%s.tres" % name)
		_check(data.base_shot != null and data.base_shot.reach >= data.base_attack_range, "%s: ha la scheda, e il colpo arriva dove vede oggi" % name, data.base_shot)


# --- Chi corre addosso ai nemici --------------------------------------------------

# Quello che vale per tutti e due. rest = quanto prima del nemico si ferma il corpo.
func _runner(name: String, rest: float) -> void:
	var data: MonsterData = _bring(name, 1)
	var there: Vector2 = Vector2(3.0, 0.0)
	var arrives: float = SquadCharges.OUT_SECONDS
	await _strike_at([], [there], 0.4)
	_dealt = _lost(0)
	_check(_areas.size() == 1 and _areas[0].a.is_equal_approx(there) and _areas[0].attack.trace == null and _near(_areas[0].at, arrives, 0.03) and _volleys.is_empty(), "senza frutti: arriva, colpisce e torna", _areas)
	await _strike_at(["doppianana"], [there], 0.4)
	_check(_areas.size() == 2 and _near(_areas[0].at, arrives, 0.03) and _near(_areas[0].a.distance_to(_areas[1].a), data.base_shot.copy_gap, 0.01) and _sounded == 1, "Doppianana: due, quando arriva", _areas)
	await _strike_at(["pomodorosso"], [there], 0.5)
	_check(_horde._status[0] & Horde.STATUS_BURN != 0, "Pomodorosso: chi prende brucia")
	# In volo: il corpo va dove andrebbe oggi, e il colpo parte da lì.
	await _strike_at(["boomerancia"], [there], arrives + 0.05, false)
	_check(_volleys.size() == 1 and _areas.is_empty() and _near(_volleys[0].from.x, there.x - rest, 0.05), "Boomerancia: corre, e il colpo parte da dove arriva", _volleys.map(func(one: FruitShots.Volley) -> Vector2: return one.from))
	await _keep(WHO, 1.6)
	_check(_lost(0) > _dealt * 1.8 and _flying.active_count() <= 1, "va, torna e lo prende due volte", [_lost(0), _dealt])
	var far: float = data.base_shot.reach * _stat(MonsterData.Stat.REACH) - 0.3
	await _strike_at(["boomerancia"], [Vector2(far, 0.0)], arrives + 0.05, false)
	var most: float = data.base_attack_range * _stat(MonsterData.Stat.REACH) - rest
	_check(_volleys.size() == 1 and _volleys[0].from.x <= most + 0.02, "da lontano il corpo non va più in là di oggi", [_volleys.map(func(one: FruitShots.Volley) -> Vector2: return one.from), most])
	# Chi era lì non c'è più: il colpo che vola parte lo stesso, quello sul posto no.
	for road: String in ["boomerancia", ""]:
		await _strike_at(["doppianana"] if road == "" else [road], [there], 0.05, false)
		await _clear()
		await _keep(WHO, 0.2)
		_check(_volleys.size() == (0 if road == "" else 1) and _areas.is_empty(), "il bersaglio non c'è più, %s" % ("sul posto: a vuoto" if road == "" else "in volo: parte lo stesso"), [_volleys.size(), _areas.size()])
	# Nemmeno con chi arriva lontano senza volare, o con la forma di un compagno dalla gittata lunga.
	for spot: int in [JELLY, BIRD]:
		_squad.replace_monster(spot, load("res://data/monsters/leone.tres"), 1, null)
	for meal: String in ["trapera*", "camamelonte", "camamelonte*"]:
		await _strike_at([meal], [there], 0.0, false)
		var sees: float = _squad._fruits.sight(WHO, data.base_attack_range * _stat(MonsterData.Stat.REACH)) - 0.3
		await _strike_at([meal], [Vector2(sees, 0.0)], 0.0, false)
		var body: float = 0.0
		for n: int in 24:
			await _keep(WHO, 1.0 / 60.0)
			body = maxf(body, _at(WHO).length())
		_check(sees > most + rest + 1.0 and body <= most + 0.02 and _volleys.size() + _areas.size() > 0, "%s: colpisce da lontano, il corpo no" % meal, [sees, body, most, _volleys.size(), _areas.size()])
	await _strike_at(["camamelonte"], [there], 0.05, false)
	_horde._pos[0] = Vector2(-4.5, 0.0)
	await _keep(WHO, 0.2)
	_check(_volleys.size() == 1, "Camamelonte: se la forma vola, parte anche se il bersaglio è scappato", _volleys.size())
	for spot: int in [JELLY, BIRD]:
		_squad.replace_monster(spot, load("res://data/monsters/squalo.tres"), 1, null)
	# Il fantasma sta dove ha colpito, non a casa.
	await _strike_at(["fantasmango"], [there], arrives + 0.05, false)
	var ghosts: Array = _squad._fruits._guests._echoes
	_check(ghosts.size() == 1 and _near(ghosts[0].at.x, there.x - rest, 0.05), "Fantasmango: la sagoma resta dov'era lui", ghosts.map(func(one: RefCounted) -> Vector2: return one.at))
	# A trenta fotogrammi al secondo la corsa fa passi lunghi: il colpo che torna non lo perde.
	await _strike_at(["boomerancia*", "dattilografo*"], [Vector2(4.0, 0.0)], 0.0, false)
	_squad._attack_timer[WHO] = 0.0
	var lost: int = 0
	_flying.set_process(false)
	for n: int in 120:
		var seen: Vector2 = _turn(WHO, Vector2.ZERO, 1.0 / 30.0)
		_squad._fruits.advance(1.0 / 30.0)
		_owner_at(seen)
		_flying._process(1.0 / 30.0)
		await get_tree().process_frame
		for k: int in _flying.active_count():
			lost += 1 if _flying._shots[k].owner_gone else 0
	_flying.set_process(true)
	_check(lost == 0, "a 30 fotogrammi al secondo il colpo ritrova chi l'ha lanciato", lost)
	# Chi non deve correre.
	for road: String in ["orbitangerino", "avvocado", "ananascosto", "melontano"]:
		await _strike_at([road], [there], 0.0)
		_squad._densest_group = there
		_squad._attack_timer[WHO] = 0.0
		var moved: float = 0.0
		for n: int in 10:
			await _keep(WHO, 1.0 / 60.0)
			moved = maxf(moved, _at(WHO).length())
		_check(_volleys.size() == 1 and moved == 0.0, "%s: parte subito, senza correre" % road, [_volleys.size(), moved])
	# Col raggio sta al suo posto.
	await _strike_at(["susinferno"], [Vector2(2.0, 0.0)], 0.8, false)
	_check(_flying.beams().is_lit(WHO) and not _squad._charges.is_butting(WHO) and _areas.is_empty() and _lost(0) > 0.0, "Susinferno: il raggio, e niente corse", [_flying.beams().is_lit(WHO), _lost(0)])
	# Mangiato a metà corsa.
	await _strike_at([], [there], 0.05, false)
	_squad.eat(WHO, _fruit("susinferno"))
	await _keep(WHO, 0.6)
	_check(_areas.is_empty() and _volleys.is_empty(), "Susinferno a metà corsa: niente colpo in più", [_areas.size(), _volleys.size()])
	# Attacchi svelti: la corsa si accorcia quanto basta.
	await _strike_at(["dattilografo*"], [there], 0.0)
	_squad._attack_timer[WHO] = 0.0
	await _keep(WHO, 6.0)
	var due: float = 6.0 / _squad._fruits.between(WHO)
	_check(_areas.size() >= due * 0.85, "Dattilografo maturo: non perde i colpi", [_areas.size(), due])
	# In coda, in sella: fermo, ma il colpo che vola arriva fin dove arriva.
	for road: String in ["boomerancia", "", "doppianana"]:
		_squad._held[WHO] = 1
		await _strike_at([road] if road != "" else [], [there], 0.1, false)
		_check(_at(WHO) == Vector2.ZERO and _areas.is_empty() and _volleys.size() == (1 if road == "boomerancia" else 0), "fermo in coda, %s" % ("tira da lì" if road == "boomerancia" else "solo chi ha addosso"), [_at(WHO), _volleys.size(), _areas.size()])
	_squad._held[WHO] = 0


func _test_montone() -> void:
	await _runner("agnello", SquadCharges.SHORT_OF)
	# La rabbia: una zuccata vera alla volta, quanto oggi al minuto.
	var each: float = 1.0 / _squad.monsters[WHO].gauge.hits_each
	var angry: Dictionary[String, float] = {}
	for meal: String in ["", "doppianana*", "dattilografo*", "boomerancia", "orbitangerino", "susinferno"]:
		_squad._gauges.gain(WHO, -99.0)
		await _strike_at([meal] if meal != "" else [], [Vector2(2.0, 0.0)], 0.0)
		_squad._gauges.gain(WHO, -99.0)
		_squad._attack_timer[WHO] = 0.0
		await _keep(WHO, 6.0)
		angry[meal] = _squad._gauges.value(WHO)
	_check(angry[""] >= each * 2.0, "senza frutti si arrabbia", angry)
	for meal: String in angry:
		_check(_near(angry[meal], angry[""], each * 1.3), "%s: si arrabbia come oggi" % (meal if meal != "" else "a digiuno"), [angry[meal], angry[""]])
	# Una zuccata a vuoto non lo fa arrabbiare, nemmeno se il colpo parte.
	_squad._gauges.gain(WHO, -99.0)
	await _strike_at(["boomerancia"], [Vector2(3.0, 0.0)], 0.05, false)
	await _clear()
	_squad._gauges.gain(WHO, -99.0)
	await _keep(WHO, 0.2)
	_check(_volleys.size() == 1 and _squad._gauges.value(WHO) == 0.0, "a vuoto non si arrabbia", [_volleys.size(), _squad._gauges.value(WHO)])
	# Quando è furioso parte da solo, e quella carica non la cambia nessun frutto.
	_squad._gauges.gain(WHO, -99.0)
	# La forma di un altro: corre lui, col colpo di quello; gli altri con la sua non corrono.
	_squad.replace_monster(BIRD, load("res://data/monsters/squalo.tres"), 1, null)
	_squad.replace_monster(JELLY, load("res://data/monsters/squalo.tres"), 1, null)
	await _strike_at(["camamelonte"], [Vector2(3.0, 0.0)], 0.25, false)
	_check(_volleys.size() == 1 and _volleys[0].shot == _squad.monsters[BIRD].base_shot and _volleys[0].from.x > 1.5, "Camamelonte: corre, e colpisce con la forma del compagno", _volleys.size())
	for spot: int in [JELLY, BIRD]:
		_squad.replace_monster(spot, load("res://data/monsters/agnello.tres"), 1, null)
	_bring("squalo", 1)
	await _strike_at(["camamelonte"], [Vector2(2.0, 0.0)], 0.1, false)
	_check(_volleys.size() == 1 and _volleys[0].from == Vector2.ZERO and _at(WHO) == Vector2.ZERO, "lo squalo con la forma del montone resta dov'è", _volleys.size())


func _test_pipistrello() -> void:
	await _runner("pipistrello", SquadCharges.SWOOP_SHORT)
	# Gli artigli sono già piccoli: chi li rimpicciolisce non deve lasciarne uno solo sotto.
	var pack: Array = range(6).map(func(k: int) -> Vector2: return Vector2(2.5, 0.0) + Vector2.from_angle(k * TAU / 6.0) * 0.4) + [Vector2(2.5, 0.0)]
	await _strike_at(["dattilografo"], pack, 0.25, false)
	var hurt: int = range(7).filter(func(i: int) -> bool: return _lost(i) > 0.0).size()
	_check(hurt == 7, "Dattilografo: prende ancora il mucchietto", hurt)
	# La discesa per prendere una preda non lancia il colpo.
	await _strike_at(["boomerancia"], [Vector2(3.0, 0.0)], 0.0)
	_squad._attack_timer[WHO] = 9.0
	_squad._charges.swoop(WHO, Vector2(2.0, 0.0))
	await _keep(WHO, 0.6)
	_check(_volleys.is_empty() and _areas.is_empty() and _at(WHO).length() < 0.01, "va a prendere una preda e torna: niente colpo", [_volleys.size(), _at(WHO)])
	# Rapisce quanto oggi anche con chi attacca di continuo: la preda passa davanti al prossimo attacco.
	_squad.prey_grabbed.disconnect(_horde.on_prey_grabbed)
	var grabs: Array[int] = [0]
	var count: Callable = func(_m: int, _at_: Vector2, _s: float, _b: bool) -> void: grabs[0] += 1
	_squad.prey_grabbed.connect(count)
	var taken: Dictionary[String, int] = {}
	for meal: String in ["", "dattilografo", "dattilografo*", "pompelmotore*"]:
		await _strike_at([meal] if meal != "" else [], [Vector2(2.0, 0.0)], 0.0, false)
		_squad._attack_timer[WHO] = 0.0
		_squad._hunt.reset(WHO)
		_squad._arriving[WHO] = 0
		_squad._gauges.gain(WHO, -99.0)
		grabs[0] = 0
		for n: int in 24 * 60:
			_squad._hunt.advance(1.0 / 60.0)
			await _keep(WHO, 1.0 / 60.0)
		taken[meal] = grabs[0]
	_squad.prey_grabbed.disconnect(count)
	_squad.prey_grabbed.connect(_horde.on_prey_grabbed)
	_check(taken[""] >= 4 and taken.values().min() >= taken[""] - 1, "rapisce come oggi con ogni frutto", taken)
	# Col raggio acceso ci va lo stesso, e il raggio lo segue.
	await _strike_at(["susinferno"], [Vector2(2.0, 0.0)], 0.4, false)
	_squad._charges.swoop(WHO, Vector2(0.0, 2.0))
	await _keep(WHO, 0.16)
	_check(_flying.beams().is_lit(WHO) and _flying.beams().lines(WHO)[0][0].distance_to(_at(WHO)) < 0.8 and _at(WHO).y > 0.5, "il raggio parte da dov'è lui", [_at(WHO), _flying.beams().lines(WHO)])


# --- Chi colpisce sul posto ---------------------------------------------------------

func _test_scorpione() -> void:
	var data: MonsterData = _bring("scorpione", 1)
	var there: Vector2 = Vector2(2.0, 0.0)
	_squad._gauges.gain(WHO, -99.0)
	await _strike_at([], [there])
	_check(_areas.size() == 1 and _areas[0].attack.trace == null and _near(_areas[0].size, data.base_attack_radius * _stat(MonsterData.Stat.AREA), 0.01), "senza frutti: il colpo di coda di oggi", _areas)
	var hurt: float = _areas[0].attack.damage
	_squad._gauges.gain(WHO, 99.0)
	var carried: int = _squad._scraps.carried(WHO)
	_check(carried == 8, "allo stadio 2 porta otto pezzi", carried)
	for meal: Array in [[], ["doppianana"], ["boomerancia"]]:
		await _strike_at(meal, [there], 0.1, false)
		var now: float = _first().attack.damage if meal.has("boomerancia") else _areas[0].attack.damage
		_check(_near(now, hurt * (1.0 + 0.04 * carried), 0.02), "%s: la zavorra lo fa più forte" % ("a digiuno" if meal.is_empty() else ", ".join(meal)), [now, hurt])
	_check(_squad._scraps.carried(WHO) == carried, "e coi frutti non la perde", _squad._scraps.carried(WHO))
	var foes: Array[int] = await _strike_at(["boomerancia"], [Vector2(2, 0), Vector2(3.5, 0), Vector2(5, 0)])
	_check(foes.all(func(i: int) -> bool: return _lost(i) > hurt * 1.8), "Boomerancia: il pungiglione rotola sulla fila andando e tornando", foes.map(_lost))
	await _strike_at(["susinferno"], [there], 0.8, false)
	_check(_flying.beams().is_lit(WHO) and _lost(0) > 0.0, "Susinferno: la coda di sassi spazza", _lost(0))


# Quanto si è avvicinato al mostro il nemico i, che stava in from.
func _pulled(i: int, from: Vector2) -> float:
	return from.length() - _horde._pos[i].length()


func _test_axolotl() -> void:
	var data: MonsterData = _bring("axolotl", 1)
	_loose = true
	var there: Vector2 = Vector2(3.0, 0.0)
	var every: float = data.base_attack_interval / _stat(MonsterData.Stat.ATTACK_SPEED)
	await _strike_at([], [there], 0.8)
	var usual: float = _pulled(0, there)
	_check(_areas.size() == 1 and _areas[0].attack.single_target and _areas[0].attack.trace == null and usual > 0.5 and usual <= data.base_attack_pull + 0.05, "senza frutti: un boccone solo, che tira", [_areas.size(), usual])
	var pair: Array = [Vector2(2.6, 0.55), Vector2(2.6, -0.55)]
	var foes: Array[int] = await _strike_at(["doppianana"], pair, 0.8)
	var moves: Array = [_pulled(0, pair[0]), _pulled(1, pair[1])]
	_check(_areas.size() == 2 and moves.max() > 0.5 and moves.min() < 0.1, "Doppianana: due bocconi, ne tira uno", moves)
	await _strike_at(["trapera"], [there], 0.8)
	_check(_near(_pulled(0, there), usual, 0.1), "Trapera: verso di lui", _pulled(0, there))
	foes = await _strike_at(["boomerancia"], [Vector2(3, 0), Vector2(5, 0)], 0.1)
	_check(_pulled(foes[0], Vector2(3, 0)) > 0.5 and _pulled(foes[1], Vector2(5, 0)) > 0.5, "la bocca che vola trascina verso di lui chi tocca", [_pulled(foes[0], Vector2(3, 0)), _pulled(foes[1], Vector2(5, 0))])
	await _strike_at(["kumquattro*", "cocomerone"], [there], 0.8)
	_check(_pulled(0, there) <= usual + 0.15, "tanti bocconi insieme non tirano di più", _pulled(0, there))
	await _strike_at(["fantasmango*"], [there], every - 0.05)
	var pulling: int = _areas.filter(func(one: Dictionary) -> bool: return one.attack.knockback > 0.0).size()
	_check(_areas.size() >= 2 and pulling == 1 and _near(_pulled(0, there), usual, 0.15), "i fantasmi non tirano e non spingono", [_areas.size(), pulling, _pulled(0, there)])
	# Il raggio: in un attacco, quanto un boccone.
	await _strike_at(["susinferno"], [there], every + 0.05, false)
	_check(_near(_pulled(0, there), usual, 0.35), "Susinferno: risucchia piano, in tutto quanto un boccone", [_pulled(0, there), usual])
	# Chi sta volando via per la spinta di un compagno non viene fermato dal risucchio continuo.
	await _strike_at(["susinferno"], [Vector2(1.5, 0.0)], 0.2, false)
	_horde._knock[0] = Vector2(6.0, 0.0)
	var flown: float = _horde._pos[0].x
	await _keep(WHO, 0.45)
	_check(_horde._pos[0].x - flown > 5.5, "il raggio non taglia la spinta di un compagno", _horde._pos[0].x - flown)
	# Lungo i fili della Chiusura il boccone resta quello di sempre: tira solo chi ha morso.
	await _strike_at([], [Vector2(2.0, 0.0), Vector2(4.0, 3.0)], 0.0, false)
	var bite: AttackInfo = _squad._base_attack(WHO, data)
	bite.knockback = data.base_attack_pull
	bite.tugs_to = Vector2.ZERO
	_horde._strike_now = HordeLinks.Strike.new()
	_horde._run(PackedInt32Array([1]), TechniqueData.Shape.CIRCLE, Vector2(4.0, 3.0), Vector2(4.0, 3.0), 1.0, bite)
	_horde._strike_now = null
	_check(_horde._knock[1].dot(Vector2(4.0, 3.0)) >= 0.0, "Chiusura: gli altri legati non vengono tirati", _horde._knock[1])
	for fruit: String in ["coccolpo", "scivolanana"]:
		await _strike_at([fruit], [there], 0.8)
		_check(_pulled(0, there) < -0.3, "%s: lo sputa via" % fruit, _pulled(0, there))
	# Le branchie: di più, più forte; coi frutti uguale, e non le spende.
	_squad._gauges.gain(WHO, 99.0)
	var full: float = _squad._gauges.value(WHO)
	await _strike_at([], [there])
	var strong: float = _areas[0].attack.damage
	await _strike_at(["doppianana"], [there])
	_check(_near(_areas[0].attack.damage, strong, 0.01) and _squad._gauges.value(WHO) == full, "con le branchie piene il boccone è forte uguale, e non le spende", [_areas[0].attack.damage, strong])
	# Trapianto, la passiva: la corruzione anche coi frutti.
	_squad.replace_monster(WHO, load("res://data/monsters/axolotl.tres"), 1, load("res://data/passives/trapianto.tres"))
	_squad.set_stage(WHO, 1)
	await _steps(2)
	await _strike_at([], [there])
	var lent: float = _areas[0].attack.corrupt_seconds
	await _strike_at(["doppianana"], [there])
	_check(_areas[0].attack.corrupt_seconds == lent, "Trapianto vale anche coi frutti", [_areas[0].attack.corrupt_seconds, lent])


# Nel canyon il risucchio continuo non porta nessuno dentro l'acqua o la pietra.
func _test_canyon() -> void:
	_bring("axolotl", 1)
	_loose = true
	_horde.map_shape = CANYON
	_flying.map_shape = CANYON
	var rock: Vector2 = _beside_rock()
	var wrong: int = 0
	for k: int in 8:
		await _strike_at(["susinferno"], [rock + Vector2.from_angle(k * TAU / 8.0) * 3.0], 0.0)
		_squad._attack_timer[WHO] = 0.0
		for n: int in 60:
			var hit: AttackInfo = _squad._fruits._own_attack(WHO)
			hit.tugs_to = rock
			hit.knockback = 0.3
			hit.trace = AttackInfo.Trace.new()
			_horde.on_shot_moved(_horde._pos[0], 0.5, 0.0, hit)
			await _steps(1)
			var at: Vector2 = _horde._pos[0]
			wrong += 1 if CANYON.nearest_free(at, false).distance_to(at) > 0.05 and CANYON.nearest_free(rock + Vector2.from_angle(k * TAU / 8.0) * 3.0, false).distance_to(rock + Vector2.from_angle(k * TAU / 8.0) * 3.0) < 0.01 else 0
	_same(wrong, 0, "tirati verso una roccia si fermano lì davanti")
	_horde.map_shape = null
	_flying.map_shape = null
