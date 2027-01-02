class_name FruitRestTest
extends FruitEightTest
## I frutti sugli ultimi trentaquattro mostri (docs/superpowers/plans/2027-01-02-frutti-gli-altri-*.md).
## "ognuno" prova tutti i frutti su ogni mostro, acerbi e maturi; gli altri gruppi guardano quello che
## ha di suo ognuno. Il mostro prende il posto del furetto.
## Scena: scenes/tests/test_fruit_rest.tscn. Dopo "--": --quit-at-end, --only=<gruppi>, e per "ognuno"
## --who=<mostro>,<mostro> (senza: tutti) o --part=k/n. Va lanciata con --headless --fixed-fps 60.

const REST: PackedStringArray = ["ognuno", "cavalluccio", "scoiattolo", "clamidosauro", "elefante", "upupa", "formica",
	"lucciola", "ghepardo", "gipeto", "bruco",
	"canocchia", "casuario", "diavolo", "cactus", "calamaro", "rana_pescatrice", "chitone", "vespa",
	"planaria", "fregata", "ragno", "granchio", "ratto_canguro", "serpente", "geco", "stella_canestro"]
const FIRST_TWENTY: PackedStringArray = ["furetto_mascherato", "medusa_ciclope", "colibri_vortice", "talpa_geode", "lumaca_felce", "lemure",
	"tartaruga_cyborg", "tasso_occhi", "falena", "scarabeo", "barracuda", "sfinge", "coniglio", "leone", "squalo", "lombrico",
	"agnello", "scorpione", "pipistrello", "axolotl"]


## Vero = i nemici messi in campo si possono spostare (il retino, le prese).
var _loose: bool = false


func _all_groups() -> PackedStringArray:
	return REST


func _place(at: Vector2, hp: float = LIFE, free: bool = false) -> int:
	return super(at, hp, free or _loose)


func _bring(name: String, stage: int = 1) -> MonsterData:
	var data: MonsterData = super(name, stage)
	_squad._arriving[WHO] = 0  # è già al suo posto
	return data


# La Squadra è ferma: qui va avanti il pezzo di ognuno (figli, scie, sassi, buchi…), e chi vola o salta
# si vede dove lo porta il suo.
func _turn(monster: int, place: Vector2, delta: float = 1.0 / 60.0) -> Vector2:
	for piece: Object in [_squad._streak, _squad._bubbles, _squad._stones, _squad._decoy, _squad._kids, _squad._wakes, _squad._wires, _squad._holes,
			_squad._pouch, _squad._bell, _squad._castle, _squad._hopper, _squad._poles, _squad._mouths]:
		piece.advance(delta)
	if _squad.monsters[monster].base_attack_kind == MonsterData.BaseAttack.CROSSING:
		place = _squad._tamer_pos + _squad._wakes.fly(monster, _squad.monsters[monster], delta)
		_squad._offsets[monster] = place - _squad._tamer_pos
	elif _squad._hopper.is_up(monster):
		place = _squad._hopper.place_of(monster)
	return super(monster, place, delta)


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
	if data.base_attack_kind == MonsterData.BaseAttack.KICK:
		near = 1.6  # senza un sasso al piede calcia solo chi gli sta addosso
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


# --- Terzo giro ----------------------------------------------------------------------------

func _test_canocchia() -> void:
	_bring("canocchia", 1)
	await _strike_at(["doppianana"], [Vector2(1.5, 0.0), Vector2(1.5, 0.4)])
	_check(_areas.size() == 2 and _areas.map(func(one: Dictionary) -> int: return one.attack.bubbles) == [1, 0], "due pugni, e la bolla la lascia solo quello vero", _areas.map(func(one: Dictionary) -> int: return one.attack.bubbles))
	_check(_horde._bubbles.total == 1, "una bolla sola in campo", _horde._bubbles.total)
	await _strike_at(["boomerancia"], [Vector2(1.5, 0.0), Vector2(3.5, 0.0)], 0.1)
	_check(_volleys.size() == 1 and _lost(0) > 0.0 and _lost(1) > 0.0, "il guantone vola e torna", [_lost(0), _lost(1)])


func _test_casuario() -> void:
	_bring("casuario", 1)
	var far: Vector2 = Vector2(6.0, 0.0)
	_squad._densest_group = Vector2.INF
	_squad.stone_kicked.connect(func(_m: int, _a: Vector2, _b: float, _c: Vector2, _d: float, _e: AttackInfo) -> void: _placed = 1)
	await _strike_at(["pomodorosso"], [far], 0.2, false)
	_check(_volleys.is_empty() and _areas.is_empty(), "senza un sasso al piede non arriva lontano", [_volleys.size(), _areas.size()])
	# Col sasso al piede: nell'orda non si tocca, è il colpo dei frutti che vola.
	for fruit: String in ["pomodorosso", "boomerancia"]:
		_squad._stones._resting[WHO] = PackedVector2Array([Vector2(0.4, 0.0)])
		await _strike_at([fruit], [far], 0.1)
		_check(_volleys.size() == 1 and _lost(0) > 0.0 and _placed == 0, "col sasso al piede, %s: vola fin là" % fruit, [_volleys.size(), _lost(0), _placed])
	_squad._stones._resting.erase(WHO)
	await _strike_at(["doppianana"], [Vector2(1.6, 0.0)])
	_check(_areas.size() == 2 and _volleys.is_empty(), "da vicino: due calci", _areas.size())


func _test_diavolo() -> void:
	_bring("diavolo", 1)
	_put_tamer(Vector2(1.0, 0.0))
	var three: Array = [Vector2(4.0, 0.0), Vector2(1.0, 4.0), Vector2(-4.0, 0.0)]
	await _strike_at([], three)
	_dealt = _lost(0)
	_check(_dealt > 0.0 and [0, 1, 2].all(func(i: int) -> bool: return _lost(i) > 0.0), "senza frutti: tre spine, tre nemici", [_lost(0), _lost(1), _lost(2)])
	for fruit: String in ["pomodorosso", "boomerancia"]:
		await _strike_at([fruit], three)
		_check([0, 1, 2].all(func(i: int) -> bool: return _lost(i) > 0.0) and _sounded == 1, "%s: tre nemici, un attacco solo" % fruit, [_lost(0), _lost(1), _lost(2), _sounded])
	_check(_volleys.size() == 3 and _volleys.all(func(one: FruitShots.Volley) -> bool: return one.from.distance_to(Vector2(1.0, 0.0)) < 0.01), "volano dalla guardia, attorno al domatore", _volleys.size())
	await _strike_at(["doppianana"], three)
	_check(_areas.size() == 6, "Doppianana: sei", _areas.size())


func _test_cactus() -> void:
	_bring("cactus", 1)
	await _keep(WHO, 0.1)
	await _strike_at(["pomodorosso"], [Vector2(3.0, 0.0)], 0.1, false)
	_check(_areas.size() >= 1 and _horde._status[0] & Horde.STATUS_BURN != 0, "il colpo è quello dei frutti", _areas.size())
	_check(_horde._kids.kids.any(func(kid: HordeKids.Kid) -> bool: return kid.owner == WHO and kid.blow.damage == 0.0), "e un figlio parte lo stesso, e si attacca senza ferire due volte", _horde._kids.kids.size())


func _test_calamaro() -> void:
	var data: MonsterData = _bring("calamaro", 1)
	_squad._wakes.reset(WHO)
	await _strike_at(["pomodorosso"], [Vector2(1.2, 0.0)], 0.02, false)
	_check(_squad._wakes._flights.has(WHO) and _areas.is_empty(), "parte, e non ha ancora tagliato", _areas.size())
	await _keep(WHO, 1.0)
	_check(_areas.size() == 1 and _areas[0].shape == TechniqueData.Shape.LINE and _lost(0) > 0.0, "a metà strada taglia, coi frutti", [_areas.size(), _lost(0)])
	await _strike_at(["boomerancia"], [Vector2(3.0, 0.0)], 0.1)
	_check(_volleys.size() == 1 and _lost(0) > 0.0, "la sua sagoma parte verso il nemico", [_volleys.size(), _lost(0)])
	_squad._wakes._perch[WHO] = Vector2(-data.base_attack_range, 0.0)
	_squad._offsets[WHO] = _squad._wakes._perch[WHO] - _squad._tamer_pos
	await _strike_at(["susinferno"], [Vector2(3.0, 0.0)], 2.5, false)
	_check((_squad._offsets[WHO] as Vector2).length() < SquadWakes.BEAM_SIDE + 0.1 and _lost(0) > 0.0, "col raggio sta accanto al domatore", [_squad._offsets[WHO], _lost(0)])


func _test_rana_pescatrice() -> void:
	_bring("rana_pescatrice", 1)
	await _strike_at(["doppianana"], [Vector2(3.0, 0.0), Vector2(3.0, 1.0)])
	_check(_areas.size() == 2 and _lost(0) > 0.0, "due scosse", _areas.size())
	await _strike_at(["susinferno"], [Vector2(3.0, 0.0), Vector2(4.5, 0.0)], 1.0, false)
	_check(_lost(0) > 0.0 and _lost(1) > 0.0, "il raggio li prende tutti e due", [_lost(0), _lost(1)])


func _test_chitone() -> void:
	var data: MonsterData = _bring("chitone", 1)
	var row: Array = [Vector2(1.0, 0.0), Vector2(1.6, 0.1), Vector2(2.2, 0.0), Vector2(2.8, 0.1), Vector2(3.4, 0.0)]
	var struck: Callable = func() -> int: return range(5).filter(func(i: int) -> bool: return _lost(i) > 0.0).size()
	await _strike_at([], row)
	_check(struck.call() == data.base_attack_hits, "senza frutti: lecca i %d più vicini" % data.base_attack_hits, struck.call())
	await _strike_at(["pomodorosso"], row)
	_check(struck.call() == data.base_attack_hits and _areas[0].attack.scrapes == 1, "coi frutti lo stesso, e raschia", struck.call())
	await _strike_at(["doppianana"], row)
	_check(_areas.map(func(one: Dictionary) -> int: return one.attack.scrapes) == [1, 0], "la copia non raschia", _areas.map(func(one: Dictionary) -> int: return one.attack.scrapes))


func _test_vespa() -> void:
	var data: MonsterData = _bring("vespa", 1)
	var out: float = SquadCharges.OUT_SECONDS
	await _keep(WHO, 0.1)
	await _strike_at(["doppianana"], [Vector2(4.0, 0.0), Vector2(4.0, 0.4)], out * 0.5, false)
	_check(_squad._charges.is_butting(WHO) and _areas.is_empty(), "si tuffa, e non ha ancora punto", _areas.size())
	await _keep(WHO, out)
	_check(_areas.size() == 2 and _areas.map(func(one: Dictionary) -> int: return one.attack.pricks) == [1, 0], "punge quando arriva: due volte, ma il foro lo apre quella vera", _areas.map(func(one: Dictionary) -> int: return one.attack.pricks))
	await _strike_at(["boomerancia"], [Vector2(6.0, 0.0)], out + 0.1)
	_check(_volleys.size() == 1 and _volleys[0].from.length() <= data.base_attack_range + 0.1 and _volleys[0].from.length() > 2.0 and _lost(0) > 0.0, "il pungiglione si stacca da dove arriva lei", _volleys.map(func(one: FruitShots.Volley) -> Vector2: return one.from))


# --- Quarto giro ----------------------------------------------------------------------------

func _test_planaria() -> void:
	_bring("planaria", 1)
	await _strike_at(["doppianana"], [Vector2(1.5, 0.0)])
	_check(_areas.size() == 2 and _sounded == 1 and _lost(0) > 0.0, "due musate, un attacco solo", [_areas.size(), _sounded])


func _test_fregata() -> void:
	var data: MonsterData = _bring("fregata", 1)
	var out: float = SquadCharges.OUT_SECONDS
	var row: Array = [Vector2(4.0, 0.0), Vector2(4.3, 0.4), Vector2(4.5, -0.3), Vector2(4.8, 0.2)]
	var struck: Callable = func() -> int: return range(4).filter(func(i: int) -> bool: return _lost(i) > 0.0).size()
	await _keep(WHO, 0.1)
	await _strike_at([], row, out + 0.05)
	_check(struck.call() == data.base_attack_hits, "senza frutti: ne becca %d" % data.base_attack_hits, struck.call())
	await _strike_at(["pomodorosso"], row, out * 0.5, false)
	_check(_areas.is_empty() and _squad._charges.is_butting(WHO), "coi frutti si tuffa lo stesso", _areas.size())
	await _keep(WHO, out)
	_check(struck.call() == data.base_attack_hits and _areas.size() == 1, "e ne becca %d quando arriva" % data.base_attack_hits, struck.call())
	await _strike_at(["boomerancia"], [Vector2(7.0, 0.0)], out + 0.1)
	_check(_volleys.size() == 1 and _lost(0) > 0.0, "l'uccellino di brace si stacca e va", [_volleys.size(), _lost(0)])


func _test_ragno() -> void:
	_bring("ragno", 1)
	await _keep(WHO, 0.1)
	_horde._bell.clear()
	_loose = true
	await _strike_at(["doppianana"], [Vector2(6.0, 0.0)])
	_loose = false
	_check(_areas.size() == 2 and _lost(0) > 0.0 and _sounded == 1, "due retini", [_areas.size(), _sounded])
	var caught: bool = _squad._bell.bells.any(func(bell: Array) -> bool: return bell[0] == WHO and bell[3] > 0)
	_check(caught, "e quello vero pesca lo stesso", _squad._bell.bells)


func _test_granchio() -> void:
	await _lobber("granchio", Vector2(5.0, 0.0))


func _test_ratto_canguro() -> void:
	_bring("ratto_canguro", 1)
	var row: Array = [Vector2(2.5, 0.0), Vector2(5.0, 0.0), Vector2(7.5, 0.0)]
	await _keep(WHO, 0.1)
	for fruit: String in ["", "doppianana", "boomerancia"]:
		_squad._hopper.reset(WHO)
		_horde._hopper.clear()
		await _keep(WHO, 0.05)
		await _strike_at([fruit] if fruit != "" else [], row, 2.5)
		var all: bool = [0, 1, 2].all(func(i: int) -> bool: return _lost(i) > 0.0)
		_check(all, "%s: di testa in testa li prende tutti" % (fruit if fruit != "" else "senza frutti"), [_lost(0), _lost(1), _lost(2)])
		if fruit == "doppianana":
			_check(_areas.size() >= 6 and _areas[-2].attack.damage > _areas[0].attack.damage, "due pedate a testa, più forti a ogni rimbalzo", _hurts())
		elif fruit == "boomerancia":
			_check(_volleys.size() >= 3 and _volleys[0].from.distance_to(row[0]) < 0.1, "il piede si stacca dalla testa su cui è atterrato", _volleys.map(func(one: FruitShots.Volley) -> Vector2: return one.from))
	_squad._hopper.reset(WHO)


func _test_serpente() -> void:
	_bring("serpente", 1)
	_put_tamer(Vector2(-2.0, 0.0))
	await _strike_at([], [Vector2(-3.2, 0.0)])
	_dealt = _lost(0)
	await _strike_at(["doppianana"], [Vector2(-3.2, 0.0)], 0.6)
	_check(_dealt > 0.0 and _lost(0) > _dealt * 1.6, "due giri attorno al domatore, uno dopo l'altro", [_lost(0), _dealt])
	await _strike_at(["boomerancia"], [Vector2(-5.0, 0.0)], 0.1)
	_check(_volleys.size() == 1 and _volleys[0].from.distance_to(Vector2(-2.0, 0.0)) < 0.01, "la perla parte da dove gira: dal domatore", _volleys.map(func(one: FruitShots.Volley) -> Vector2: return one.from))


func _test_geco() -> void:
	_bring("geco", 1)
	await _keep(WHO, 0.1)
	var hand: int = _squad._poles.hand(WHO)
	await _strike_at(["doppianana"], [Vector2(1.5, 0.0)])
	_check(_areas.size() == 2 and _areas.map(func(one: Dictionary) -> int: return one.attack.pole) == [hand, 0], "due manate, e il segno lo lascia quella vera", _areas.map(func(one: Dictionary) -> int: return one.attack.pole))
	await _strike_at(["boomerancia"], [Vector2(3.5, 0.0)], 0.1)
	_check(_volleys.size() == 1 and _lost(0) > 0.0, "la mano parte da sola, anche più lontano di oggi", [_volleys.size(), _lost(0)])


func _test_stella_canestro() -> void:
	_bring("stella_canestro", 1)
	await _keep(WHO, 0.1)
	var arms: int = _squad._mouths.arms(WHO)
	_check(arms >= 2, "ha più braccia libere", arms)
	var around: Array = [Vector2(3.0, 0.0), Vector2(0.0, 4.0), Vector2(-5.0, 0.0), Vector2(0.0, -6.0)]
	await _strike_at(["pomodorosso"], around)
	_check(_areas.size() == arms and range(mini(arms, 4)).all(func(i: int) -> bool: return _lost(i) > 0.0) and _sounded == 1, "un colpo per braccio, su nemici diversi", [_areas.size(), arms, _sounded])
	await _strike_at(["doppianana"], around)
	_check(_areas.size() == _squad._mouths.arms(WHO) * 2 or _areas.size() == arms * 2, "Doppianana: due per braccio", _areas.size())
