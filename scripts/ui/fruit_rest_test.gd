class_name FruitRestTest
extends FruitEightTest
## I frutti sugli ultimi trentaquattro mostri (docs/superpowers/plans/2027-01-02-frutti-gli-altri-*.md).
## "ognuno" prova tutti i frutti su ogni mostro, acerbi e maturi; gli altri gruppi guardano quello che
## ha di suo ognuno. Il mostro prende il posto del furetto.
## Scena: scenes/tests/test_fruit_rest.tscn. Dopo "--": --quit-at-end, --only=<gruppi>, e per "ognuno"
## --who=<mostro>,<mostro> (senza: tutti) o --part=k/n. Va lanciata con --headless --fixed-fps 60.

const REST: PackedStringArray = ["ognuno", "cavalluccio", "scoiattolo", "clamidosauro", "elefante", "upupa", "formica",
	"lucciola", "ghepardo", "gipeto", "bruco"]
const FIRST_TWENTY: PackedStringArray = ["furetto_mascherato", "medusa_ciclope", "colibri_vortice", "talpa_geode", "lumaca_felce", "lemure",
	"tartaruga_cyborg", "tasso_occhi", "falena", "scarabeo", "barracuda", "sfinge", "coniglio", "leone", "squalo", "lombrico",
	"agnello", "scorpione", "pipistrello", "axolotl"]


func _all_groups() -> PackedStringArray:
	return REST


# --- Tutti i frutti su tutti ------------------------------------------------------

func _test_ognuno() -> void:
	_nothing_stops()
	var who: Array = Array(RosterLines.eaters()).filter(func(name: String) -> bool: return not FIRST_TWENTY.has(name))
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--who="):
			who = arg.trim_prefix("--who=").split(",")
		elif arg.begins_with("--part="):
			var part: PackedStringArray = arg.trim_prefix("--part=").split("/")
			who = who.filter(func(name: String) -> bool: return who.find(name) % int(part[1]) == int(part[0]) - 1)
	for name: String in who:
		await _every_fruit(name)


# Ogni frutto, acerbo e maturo: il colpo arriva a qualcuno, e con chi ne ha di più sono davvero di più.
func _every_fruit(name: String) -> void:
	var data: MonsterData = _bring(name, 1)
	_put_tamer(Vector2(-1.0, 0.0))
	var shot: BaseShotData = data.base_shot
	var near: float = minf(maxf(data.base_attack_range, 1.5) * 0.7, 4.0)
	await _clear_all()
	var foes: Array[int] = []
	for spot: Vector2 in [Vector2(near, 0.0), Vector2(near + 0.9, 0.3), Vector2(near * 0.6, -0.4), Vector2(shot.orbit_radius, 0.0), Vector2(0.0, shot.orbit_radius), Vector2(-shot.orbit_radius, 0.6)]:
		foes.append(_place(spot))
	await _steps(2)
	var usual: float = await _round([], foes, 3.2)
	_check(usual > 0.0, "%s senza frutti colpisce" % name, usual)
	var misses: Array[String] = []
	var weak: Array[String] = []
	for fruit: FruitData in CONFIG.fruits:
		for ripe: String in ["", "*"]:
			var title: String = fruit.resource_path.get_file().get_basename() + ripe
			var hurt: float = await _round([title], foes, 3.2)
			if hurt <= 0.0:
				misses.append(title)
			elif hurt < usual * 0.2 and not fruit.resource_path.get_file() in ["avvocado.tres", "macedonia.tres"]:
				# L'Avvocado sta attorno al domatore, la Macedonia è a caso: lì non si può dire.
				weak.append("%s %.0f%%" % [title, 100.0 * hurt / usual])
	_check(misses.is_empty(), "%s: ogni frutto colpisce qualcuno" % name, misses)
	_check(weak.is_empty(), "%s: nessuno fa molto meno di prima" % name, weak)


# Tanti secondi col pasto names, sui nemici già in campo: quanto danno hanno preso in tutto.
func _round(names: Array, foes: Array[int], seconds: float) -> float:
	_flying.clear()
	_squad._lobs.clear()
	_squad.empty_fruits(WHO)
	for name: String in names:
		for n: int in 2 if name.ends_with("*") else 1:
			_squad.eat(WHO, _fruit(name.trim_suffix("*")))
	for i: int in foes:
		_horde._hp[i] = LIFE
		_horde._cocoons.left[i] = 0.0  # chi è già in un bozzolo il bruco lo lascia stare
		_horde._cocoons.threads[i] = 0
	_tamer.hp = _tamer.data.max_hp
	_squad._hits_left[WHO] = 0
	_squad._attack_timer[WHO] = 0.0
	_squad._charges.reset(WHO)
	await _keep(WHO, seconds)
	var hurt: float = 0.0
	for i: int in foes:
		hurt += LIFE - _horde._hp[i]
	return hurt / seconds


func _passive(name: String, effect: PassiveData.Effect) -> PassiveData:
	for passive: PassiveData in (load("res://data/monsters/%s.tres" % name) as MonsterData).all_passives():
		if passive.effect == effect:
			return passive
	return null


# --- Cavalluccio -------------------------------------------------------------------

func _test_cavalluccio() -> void:
	var data: MonsterData = _bring("cavalluccio", 1)
	_put_tamer(Vector2(-2.0, 0.0))
	var near: Vector2 = Vector2(3.0, 0.0)
	var other: Vector2 = Vector2(-5.0, 0.0)
	await _strike_at([], [near, other])
	_dealt = _lost(0)
	_check(_areas.size() == 2 and _areas.all(func(one: Dictionary) -> bool: return one.attack.trace == null and one.attack.single_target) and _volleys.is_empty(), "senza frutti: due schizzi", _areas)
	await _strike_at(["pomodorosso"], [near, other])
	_check(_areas.size() == 2 and _areas[0].a.is_equal_approx(near) and _areas[1].a.is_equal_approx(other) and _sounded == 1, "coi frutti: due occhi, due bersagli, un attacco solo", [_areas, _sounded])
	_check([0, 1].all(func(i: int) -> bool: return _horde._status[i] & Horde.STATUS_BURN != 0 and _near(_lost(i), _dealt, _dealt * 0.4)), "bruciano tutti e due", [_lost(0), _lost(1), _dealt])
	await _strike_at(["doppianana"], [near, other])
	_check(_areas.size() == 4, "Doppianana: quattro schizzi", _areas.size())
	await _strike_at(["boomerancia"], [near, other])
	_check(_volleys.size() == 2 and absf(angle_difference(_volleys[0].heading, _volleys[1].heading)) > 3.0 and _areas.is_empty(), "Boomerancia: uno va di qua e uno di là", _volleys.map(func(one: FruitShots.Volley) -> float: return one.heading))
	_check([0, 1].all(func(i: int) -> bool: return _lost(i) > _dealt * 1.7), "e tornano", [_lost(0), _lost(1), _dealt])
	# La fila conta gli attacchi, non gli schizzi.
	await _strike_at(["pompelmotore"], [near, other])
	_check(_squad._fruits._paces[WHO].rush == 1, "Pompelmotore: un attacco vale uno", _squad._fruits._paces[WHO].rush)
	# La carica vale per tutti e due.
	await _strike_at(["mangostanco"], [near, other], 0.0)
	_squad._fruits._paces[WHO].waited = 99.0
	_squad._attack_timer[WHO] = 0.0
	_areas.clear()
	await _keep(WHO, 0.05)
	_check(_areas.size() == 2 and _near(_areas[0].attack.damage, _areas[1].attack.damage, 0.01) and _areas[0].attack.damage > _squad._base_damage(WHO) * 2.0, "Mangostanco: la carica va a tutti e due", _hurts())
	_squad._densest_group = near
	await _strike_at(["melontano"], [near, other])
	_check(_volleys.size() == 2 and _volleys[0].drop_at.is_equal_approx(near) and _volleys[1].drop_at.is_equal_approx(other), "Melontano: uno sul gruppo, l'altro dove guarda il secondo occhio", _volleys.map(func(one: FruitShots.Volley) -> Vector2: return one.drop_at))
	await _strike_at(["susinferno"], [near, other], 1.05, false)
	_check(_flying.beams()._beams.size() == 1 and _lost(0) > _dealt * 1.2, "Susinferno: un getto solo, doppio", [_lost(0), _dealt])
	# Con la forma di un compagno è un colpo solo, del compagno.
	for spot: int in [JELLY, BIRD]:
		_squad.replace_monster(spot, load("res://data/monsters/squalo.tres"), 1, null)
	await _strike_at(["camamelonte"], [Vector2(2.0, 0.0), Vector2(-2.5, 0.0)])
	_check(_volleys.size() == 1 and _volleys[0].shot == _squad.monsters[JELLY].base_shot, "Camamelonte: una martellata, non due", _volleys.size())
	await _strike_at(["camamelonte*"], [Vector2(2.0, 0.0), Vector2(-2.5, 0.0)])
	_check(_volleys.size() == 1 and _areas.size() == 2, "maturo: i suoi due schizzi, e una del compagno", [_volleys.size(), _areas.size()])
	# Rincaro: solo lo schizzo vero alza gli stati.
	_squad.replace_monster(WHO, data, 1, _passive("cavalluccio", PassiveData.Effect.RAISE_STAKES))
	await _strike_at(["doppianana"], [near, other])
	_check(_areas.filter(func(one: Dictionary) -> bool: return one.attack.raises != null).size() == 2, "Rincaro: lo portano i due schizzi veri, non le copie", _areas.map(func(one: Dictionary) -> bool: return one.attack.raises != null))


# --- Scoiattolo ----------------------------------------------------------------------

func _test_scoiattolo() -> void:
	var data: MonsterData = _bring("scoiattolo", 1)
	# Sempre più vicini: il salto va al più vicino, e così non torna indietro.
	var row: Array = [Vector2(2.0, 0), Vector2(4.4, 0), Vector2(6.5, 0), Vector2(8.3, 0)]
	var struck: Callable = func(foes: Array[int]) -> int: return foes.filter(func(i: int) -> bool: return _lost(i) > 0.0).size()
	for fruit: String in ["pomodorosso", "boomerancia", "susinferno"]:
		for full: bool in [false, true]:
			await _strike_at([fruit], row, 0.0)
			_squad._gauges.gain(WHO, 99.0 if full else -99.0)
			_squad._attack_timer[WHO] = 0.0
			_volleys.clear()
			await _keep(WHO, 0.5 if fruit == "susinferno" else 0.1)
			await _landed()
			var foes: Array[int] = [0, 1, 2, 3]
			var what: String = "%s, pelo %s" % [fruit, "pieno" if full else "vuoto"]
			if full:
				_check(struck.call(foes) == 4, "%s: la scintilla salta su tutti" % what, foes.map(_lost))
			else:
				_check(struck.call(foes) <= (2 if fruit == "susinferno" else 1), "%s: colpisce e basta" % what, foes.map(_lost))
			if fruit == "boomerancia":
				_check(_volleys.size() >= 1 and _volleys[0].shot.jumps == (data.base_attack_bounces if full else 0), "%s: la scheda con cui parte" % what, _volleys.map(func(one: FruitShots.Volley) -> int: return one.shot.jumps))
			_flying.clear()
			_squad._fruits._held.clear()
	_squad._gauges.gain(WHO, -99.0)
	# Grilletto facile: una reazione, poi si ricarica; anche se la scintilla vola.
	_squad.replace_monster(WHO, data, 2, _passive("scoiattolo", PassiveData.Effect.EASY_TRIGGER))
	for fruit: String in ["pomodorosso", "boomerancia"]:
		_squad._crowd._trigger.clear()
		_squad._crowd._sparks.clear()
		await _strike_at([fruit], [Vector2(3.0, 0)], 0.0)
		_horde._mark[0] = _horde._type_index[FIRE]
		_horde._mark_left[0] = 5.0
		_squad._attack_timer[WHO] = 0.0
		await _keep(WHO, 0.05)
		await _landed()
		_squad._crowd.advance(1.0 / 60.0)
		_check(_squad._crowd._trigger.get(WHO, 0.0) > 0.0 and not _squad._crowd._sparks.has(WHO), "Grilletto facile, %s: ha fatto reazione, adesso si ricarica" % fruit, _squad._crowd._trigger)


# --- Clamidosauro --------------------------------------------------------------------

func _test_clamidosauro() -> void:
	_bring("clamidosauro", 1)
	await _strike_at(["doppianana"], [Vector2(2.5, 0)], 0.5)
	_check(_areas.size() == 2 and _areas[0].shape == TechniqueData.Shape.CONE and _lost(0) > 0.0, "chiuso: due soffi verso il più vicino", _areas.size())
	_squad._crowd.open(WHO, 30.0, Vector2(0, 1))
	await _strike_at(["doppianana"], [Vector2(0, 2.5), Vector2(0, -1.5)], 0.5)
	_check(_lost(0) > 0.0 and _lost(1) == 0.0, "aperto: soffia dove è rivolto il collare", [_lost(0), _lost(1)])
	await _strike_at(["boomerancia"], [Vector2(0, 2.5), Vector2(1.5, 0)], 0.1)
	_check(_volleys.size() == 1 and _near(_volleys[0].heading, PI * 0.5, 0.01) and _volleys[0].attack.knockback > 0.0, "e ci vola anche il collare di vento, spingendo", _volleys.map(func(one: FruitShots.Volley) -> float: return one.heading))


# --- Chi tira in alto ------------------------------------------------------------------

func _test_elefante() -> void:
	await _lobber("elefante", Vector2(6.0, 0.0))


func _test_upupa() -> void:
	await _lobber("upupa", Vector2(4.0, 0.0))


func _lobber(name: String, there: Vector2) -> void:
	var data: MonsterData = _bring(name, 1)
	var falls: float = data.base_attack_flight
	await _strike_at([], [there], falls + 0.1)
	_dealt = _lost(0)
	_check(_areas.size() == 1 and _areas[0].attack.trace == null and _near(_areas[0].at, falls, 0.04), "senza frutti: vola, cade e colpisce", _areas)
	await _strike_at(["doppianana", "pomodorosso"], [there], falls * 0.5, false)
	var balls: Array[SquadLobs.Ball] = _squad._lobs.balls
	_check(balls.size() == 2 and _areas.is_empty() and _lost(0) == 0.0 and _near(balls[0].to.distance_to(balls[1].to), data.base_shot.copy_gap, 0.01), "Doppianana: due in aria, e non colpisce ancora", balls.size())
	await _keep(WHO, falls * 0.5 + 0.05)
	_check(_areas.size() == 2 and _squad._lobs.balls.is_empty() and _horde._status[0] & Horde.STATUS_BURN != 0 and _sounded == 1, "cadono insieme, e brucia", [_areas.size(), _squad._lobs.balls.size(), _sounded])
	await _strike_at(["cocomerone"], [there], 0.05, false)
	_check(_squad._lobs.balls.size() == 1 and _near(_squad._lobs.balls[0].size, data.base_attack_radius * _stat(MonsterData.Stat.AREA) * 2.0, 0.01), "Cocomerone: quella in volo è già grande il doppio", _squad._lobs.balls.size())
	for road: String in ["boomerancia", "melontano", "susinferno"]:
		await _strike_at([road], [there], 0.1, false)
		_check(_squad._lobs.balls.is_empty() and (_volleys.size() == 1 or road == "susinferno"), "%s: parte subito, senza la palla di sempre" % road, [_squad._lobs.balls.size(), _volleys.size()])
	await _strike_at(["fantasmango"], [there], falls + 0.05, false)
	_squad._attack_timer[WHO] = 99.0
	var thrown: bool = false
	for n: int in 90:
		await _keep(WHO, 1.0 / 60.0)
		thrown = thrown or not _squad._lobs.balls.is_empty()
	_check(thrown and _areas.size() == 2, "Fantasmango: il fantasma ne tira un'altra", [thrown, _areas.size()])
	# Se ne va mentre è in aria: non cade niente.
	await _strike_at(["doppianana"], [there], 0.05, false)
	_squad._lobs.drop(WHO)
	await _keep(WHO, 0.0)
	_check(_squad._lobs.balls.is_empty(), "chi lascia il campo si porta via le sue")


func _test_formica() -> void:
	_bring("formica", 1)
	await _strike_at(["doppianana"], [Vector2(1.5, 0.0), Vector2(1.5, 0.4)])
	_check(_areas.size() == 2 and _areas.all(func(one: Dictionary) -> bool: return one.attack.single_target), "due morsi, uno a testa", _areas.size())
	await _strike_at(["cocomerone"], [Vector2(1.5, 0.0), Vector2(1.5, 0.4)])
	_check(_lost(0) > 0.0 and _lost(1) > 0.0, "Cocomerone: ne prende due", [_lost(0), _lost(1)])


# --- Secondo giro ------------------------------------------------------------------------

func _test_lucciola() -> void:
	_bring("lucciola", 1)
	var pair: Array = [Vector2(4.0, 0.0), Vector2(4.5, 0.0)]
	for lit: bool in [false, true]:
		for fruit: String in ["pomodorosso", "doppianana"]:
			await _strike_at([fruit], pair, 0.0)
			_squad._gauges._put(WHO, 1.0 if lit else 0.0)
			_squad._attack_timer[WHO] = 0.0
			await _keep(WHO, 0.05)
			var both: bool = _lost(0) > 0.0 and _lost(1) > 0.0
			_check(_areas.size() == (2 if fruit == "doppianana" else 1) and _areas.all(func(one: Dictionary) -> bool: return one.attack.single_target == not lit), "%s, luce %s: %s" % [fruit, "accesa" if lit else "spenta", "prende chi sta attaccato" if lit else "uno solo a testa"], [_areas.size(), _lost(0), _lost(1)])
			if fruit == "pomodorosso":
				_check(both == lit, "e si vede da chi ferisce", [_lost(0), _lost(1)])
	_squad._gauges._put(WHO, 0.0)


func _test_ghepardo() -> void:
	_bring("ghepardo", 1)
	await _strike_at(["doppianana"], [Vector2(0.7, 0.0), Vector2(0.7, 0.4)])
	_check(_areas.size() == 2 and _sounded == 1, "due morsi al volo", _areas.size())
	await _strike_at(["boomerancia"], [Vector2(2.0, 0.0), Vector2(4.5, 0.0)], 0.1)
	_check(_lost(0) > 0.0 and _lost(1) > 0.0 and _volleys.size() == 1, "l'orma corre da sola, e li passa tutti e due", [_lost(0), _lost(1)])
	_squad._sprint._pant[WHO] = 2.0
	await _strike_at(["boomerancia"], [Vector2(2.0, 0.0)], 0.1)
	_check(_volleys.is_empty(), "se ansima non morde, nemmeno coi frutti", _volleys.size())
	_squad._sprint._pant.erase(WHO)


func _test_gipeto() -> void:
	await _lobber("gipeto", Vector2(6.0, 0.0))


func _test_bruco() -> void:
	_bring("bruco", 1)
	var there: Vector2 = Vector2(4.0, 0.0)
	await _strike_at(["doppianana"], [there, there + Vector2(0.2, 0.5)])
	_check(_areas.size() == 2 and _areas.filter(func(one: Dictionary) -> bool: return one.attack.silk != null).size() == 1, "due gomitoli, ma lega solo quello vero", _areas.map(func(one: Dictionary) -> bool: return one.attack.silk != null))
	_check(_areas[0].a.distance_to(there) < 0.6 and _lost(0) > 0.0, "e arrivano dove guarda", _areas.map(func(one: Dictionary) -> Vector2: return one.a))
	await _strike_at(["boomerancia"], [Vector2(2.5, 0.0), Vector2(5.0, 0.0)])
	_check(_volleys.size() == 1 and _volleys[0].attack.silk != null and _lost(0) > 0.0 and _lost(1) > 0.0, "srotolandosi ne lega due", [_lost(0), _lost(1)])
	await _strike_at(["susinferno"], [there], 0.5, false)
	_check(_lost(0) > 0.0, "il raggio di seta ferisce", _lost(0))
