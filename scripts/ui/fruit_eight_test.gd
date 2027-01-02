class_name FruitEightTest
extends FruitFiveTest
## I frutti sugli otto mostri dei due gruppi nuovi (docs/superpowers/plans/2026-12-29-frutti-gli-otto-*.md):
## uno per gruppo, più le schede. Ognuno prende il posto del furetto.
## Scena: scenes/tests/test_fruit_eight.tscn. Dopo "--": --quit-at-end, --only=<gruppi>.
## Va lanciata con --headless --fixed-fps 60.

const EIGHT: PackedStringArray = ["schede", "falena", "leone", "scarabeo", "barracuda", "sfinge", "coniglio", "squalo", "lombrico"]
## Quello che si vede dei presagi: quanti in tutto, dopo ogni attacco.
var _placed: int = 0
var _hearing: bool = false


func _all_groups() -> PackedStringArray:
	return EIGHT


# Il domatore sta qui, per la Squadra e per i colpi.
func _put_tamer(at: Vector2) -> void:
	_tamer.process_mode = Node.PROCESS_MODE_DISABLED
	_squad._tamer_pos = at
	_flying._steer.tamer = at


# Un attacco solo di who coi frutti names, su nemici messi in spots.
func _strike_at(names: Array, spots: Array, seconds: float = 0.1, wait: bool = true) -> Array[int]:
	await _attacks(WHO, names, 0.0, spots[0], false)
	var foes: Array[int] = [0]
	for k: int in range(1, spots.size()):
		foes.append(_place(spots[k]))
	await _steps(2)
	_squad._attack_timer[WHO] = 0.0
	_placed = 0
	await _keep(WHO, seconds)
	if wait:
		await _landed()
	return foes


func _hear_omens() -> void:
	if not _hearing:
		_hearing = true
		_horde.omens_placed.connect(func(count: int, _source: int) -> void: _placed += count)


# --- Le schede -------------------------------------------------------------------

func _test_schede() -> void:
	for name: String in RosterLines.files():
		var data: MonsterData = load("res://data/monsters/%s.tres" % name)
		var shot: BaseShotData = data.base_shot
		if RosterLines.NO_FRUITS_YET.has(name):
			_check(shot == null, "%s: è detto senza scheda, e non ce l'ha" % name)
			continue
		_check(shot != null and shot.sheet != null and shot.beam_sheet != null and shot.duel_sheet != null and shot.duel_beam != null and CONFIG.sheets.has(shot.sheet) and CONFIG.sheets.has(shot.beam_sheet), "%s: la scheda coi suoi quattro disegni" % name)
		if shot == null:
			continue
		var seen: float = 9.0 if data.base_attack_kind in [MonsterData.BaseAttack.PROJECTILE, MonsterData.BaseAttack.BURST, MonsterData.BaseAttack.BOUNCING] else data.base_attack_range
		_check(shot.reach >= seen, "%s: il colpo che vola arriva dove vede oggi (%.1f)" % [name, seen], shot.reach)
		var guards: bool = data.base_attack_kind in [MonsterData.BaseAttack.SENTRY, MonsterData.BaseAttack.SPINES]
		_check(shot.from_tamer == (guards or data.base_attack_kind == MonsterData.BaseAttack.COIL) and shot.one_only == (guards or data.base_attack_kind in [MonsterData.BaseAttack.GLANCE, MonsterData.BaseAttack.GULP, MonsterData.BaseAttack.TWIN, MonsterData.BaseAttack.SPARK, MonsterData.BaseAttack.FLASH, MonsterData.BaseAttack.PASSING, MonsterData.BaseAttack.THREAD, MonsterData.BaseAttack.JAB, MonsterData.BaseAttack.STAB, MonsterData.BaseAttack.SLAP, MonsterData.BaseAttack.HOP, MonsterData.BaseAttack.HUG, MonsterData.BaseAttack.NET]), "%s: %s" % [name, "parte dal domatore" if guards else "parte da sé"], [shot.from_tamer, shot.one_only])
	# Chiudendo subito, i disegni ancora in lettura darebbero un errore.
	await _steps(240)


# --- Falena e leone ---------------------------------------------------------------

func _test_falena() -> void:
	_hear_omens()
	var data: MonsterData = _bring("falena", 1)
	var there: Vector2 = Vector2(6.0, 0.0)
	await _strike_at([], [there])
	var hurt: float = _areas[0].attack.damage
	_check(_areas.size() == 1 and _areas[0].a.is_equal_approx(there) and _areas[0].attack.trace == null and _areas[0].attack.single_target and _areas[0].attack.omen.count == 1 and _placed == 1 and _volleys.is_empty(), "senza frutti: un'occhiata, un presagio", [_areas, _placed])
	var foes: Array[int] = await _strike_at(["doppianana"], [Vector2(6.0, 0.6), Vector2(6.0, -0.6)])
	_check(_areas.size() == 2 and _placed == 1 and _areas[0].attack.omen != null and _areas[1].attack.omen == null, "Doppianana: due occhi, un presagio solo", [_areas.size(), _placed])
	_check(_areas.all(func(one: Dictionary) -> bool: return one.attack.single_target), "ognuno ne guarda uno solo")
	await _strike_at(["cocomerone"], [there, there + Vector2(0.7, 0.0), there + Vector2(-0.7, 0.0)])
	_check([0, 1, 2].all(func(i: int) -> bool: return _lost(i) > hurt), "Cocomerone: ingrandito prende tutti quelli dentro", [_lost(0), _lost(1), _lost(2)])
	var row: Array = [Vector2(3, 0), Vector2(5, 0), Vector2(7, 0), Vector2(9, 0), Vector2(11, 0)]
	foes = await _strike_at(["boomerancia"], row)
	_check(_volleys.size() == 1 and _areas.is_empty() and foes.all(func(i: int) -> bool: return int(_horde._omens.look(i)) == 2), "Boomerancia: l'occhio passa e ripassa, e ne lascia uno a testa ogni volta", foes.map(func(i: int) -> int: return int(_horde._omens.look(i))))
	foes = await _strike_at(["orbitangerino*", "boomerancia*"], [Vector2(2.2, 0), Vector2(-2.2, 0)], 4.0, false)
	_check(foes.all(func(i: int) -> bool: return int(_horde._omens.look(i)) == data.omen_max), "girando a lungo si ferma al massimo di sempre", foes.map(func(i: int) -> int: return int(_horde._omens.look(i))))
	foes = await _strike_at(["fichiodi", "uvalanga"], [Vector2(5, 0), Vector2(6.2, 0.4)])
	await _steps(60)
	_check(_placed == 1, "chiodi e acini non ne lasciano", _placed)
	# Va da chi ne ha meno, anche se è più lontano.
	await _strike_at(["pomodorosso"], [Vector2(4, 0), Vector2(7, 3)], 0.05)
	_areas.clear()
	_squad._attack_timer[WHO] = 0.0
	await _keep(WHO, 0.05)
	_check(_areas.size() == 1 and _areas[0].a.is_equal_approx(Vector2(7, 3)), "coi frutti guarda ancora chi ne ha meno", _areas)
	# Il raggio: un presagio ogni attacco, non ogni scatto.
	await _strike_at(["susinferno"], [Vector2(4, 0)], 0.9, false)
	_check(_placed >= 1 and _placed <= 2 and _lost(0) > 0.0, "il raggio ne lascia uno per attacco", [_placed, _lost(0)])
	# Con gli attacchi più svelti si rinnova prima di aver colpito: il presagio passa avanti, una volta.
	var beams: FruitBeams = _flying.beams()
	var beam: FruitBeams.Beam = beams._beams[WHO]
	var marks: Array[bool] = []
	for omen: bool in [true, false, false]:
		if marks.size() == 2:
			beams._strike(beam)
		var volley: FruitShots.Volley = _squad._fruits._volley(WHO, _squad._fruits.recipe(WHO), _squad._fruits._own_attack(WHO), Vector2.ZERO, there)
		volley.attack.counts_struck = omen
		if not omen:
			volley.attack.omen = null
		beams.hold(WHO, volley)
		marks.append(beam.hits[0].omen != null and beam.hits[0].counts_struck)
	_check(marks == ([true, true, false] as Array[bool]), "raggio svelto: il presagio aspetta lo scatto, poi basta", marks)


func _test_leone() -> void:
	_bring("leone", 1)
	var there: Vector2 = Vector2(8.0, 0.0)
	await _strike_at([], [there])
	_check(_areas.size() == 1 and _areas[0].attack.trace == null and _areas[0].attack.single_target and _areas[0].attack.omen == null, "senza frutti: un soffio su uno solo", _areas)
	var hurt: float = _lost(0)
	await _strike_at(["doppianana"], [there, there + Vector2(0.3, 0.3)])
	_check(_near(_lost(0) + _lost(1), hurt * 2.0, 0.1), "due soffi, uno a testa", [_lost(0), _lost(1), hurt])
	var foes: Array[int] = await _strike_at(["boomerancia"], [Vector2(3, 0), Vector2(6, 0), Vector2(9, 0)])
	_check(foes.all(func(i: int) -> bool: return _near(_lost(i), hurt * 2.0, 0.1)), "Boomerancia: il ricciolo travolge la fila andando e tornando", foes.map(_lost))
	_check(_horde._sowing.flowers.is_empty() and foes.all(func(i: int) -> bool: return _horde._sowing._left[i] <= 0.0), "e non semina")


# --- Scarabeo e barracuda ----------------------------------------------------------

func _test_scarabeo() -> void:
	var data: MonsterData = _bring("scarabeo", 1)
	var area: float = _stat(MonsterData.Stat.AREA)
	_squad._gauges.gain(WHO, -99.0)
	await _strike_at([], [Vector2(1, 0)])
	_check(_areas.size() == 1 and _near(_areas[0].size, data.base_attack_range * area, 0.01) and _areas[0].attack.trace == null, "senza frutti, freddo: la vampata di oggi", _areas)
	var full: float = 1.0 + data.gauge.base_area_bonus
	for names: Array in [[], ["doppianana"], ["boomerancia"]]:
		await _strike_at(names, [Vector2(1, 0)], 0.0)
		_squad._gauges.gain(WHO, 99.0)
		_squad._attack_timer[WHO] = 0.0
		await _keep(WHO, 0.05)
		if names == ["boomerancia"]:
			var ball: FruitShots.Shot = _first()
			_check(_near(ball.radius, data.base_shot.radius * area * full, 0.01), "pieno di calore: la palla di brace è larga il doppio", [ball.radius, area])
			var before: float = ball.radius
			_squad._gauges.gain(WHO, -99.0)
			await _steps(3)
			_check(_near(ball.radius, before, 0.001), "quella già in giro resta com'è", ball.radius)
		else:
			_check(_near(_areas[0].size, data.base_attack_range * area * full, 0.01), "pieno di calore, %s: larga il doppio" % ["senza frutti" if names.is_empty() else "due vampate"], _areas[0].size)
		_squad._gauges.gain(WHO, -99.0)
	await _strike_at(["cocomerone*", "boomerancia"], [Vector2(1, 0)], 0.0)
	_squad._gauges.gain(WHO, 99.0)
	_squad._attack_timer[WHO] = 0.0
	await _keep(WHO, 0.05)
	_check(_first().radius <= data.base_shot.radius * area * maxf(CONFIG.size_most, _first().volley.recipe.size) + 0.01, "calore e Cocomerone insieme non passano il massimo", [_first().radius, area])
	# Nemmeno con la carica piena e coi bocconi, che crescono da soli: in volo, sul posto e col raggio.
	for name: String in ["mangostanco*", "fragolosa*"]:
		for road: String in ["boomerancia", "", "susinferno"]:
			await _strike_at([name] if road == "" else [name, road], [Vector2(1, 0)], 0.0)
			_squad._gauges.gain(WHO, 99.0)
			_squad._fruits._paces[WHO].waited = 99.0
			_squad._fruits._paces[WHO].eaten = 99.0
			_squad._attack_timer[WHO] = 0.0
			_areas.clear()
			await _keep(WHO, 0.05)
			var share: float = 0.0
			match road:
				"boomerancia":
					_flying._grow(_first(), 99)
					share = _first().radius / (data.base_shot.radius * area)
				"susinferno":
					share = _flying.beams()._width(_flying.beams()._beams[WHO].volley) / (data.base_shot.beam_width * area)
				_:
					share = _areas[0].size / (data.base_attack_range * area)
			_check(share > 1.9 and share <= CONFIG.size_most + 0.01, "calore pieno, %s%s: al più quattro volte" % [name, "" if road == "" else " e " + road], share)
	_squad._gauges.gain(WHO, -99.0)


func _test_barracuda() -> void:
	var data: MonsterData = _bring("barracuda", 1)
	await _strike_at([], [Vector2(5, 0)], 0.1, false)
	_check(_needles.size() == 1 and _volleys.is_empty() and _areas.is_empty(), "senza frutti: il colpo di oggi", [_needles.size(), _volleys.size()])
	await _strike_at(["doppianana"], [Vector2(5, 0)])
	_check(_needles.is_empty() and _volleys.size() == 1 and _volleys[0].recipe.copies == 2 and _lost(0) > 0.0, "Doppianana: due siluri", [_needles.size(), _volleys.size()])
	var foes: Array[int] = await _strike_at(["boomerancia"], [Vector2(3, 0), Vector2(6, 0)])
	_check(_lost(0) > 0.0 and _lost(1) == 0.0, "si ferma sul primo e torna", foes.map(_lost))
	# Otto raggi lunghi e sottili, più quelli dei fantasmi: nessuno resta senza disegno perché non c'è più posto.
	for meal: Array in [["susinferno*", "kumquattro*", "trottoliva*"], ["susinferno*", "kumquattro*", "fantasmango*"]]:
		await _strike_at(meal, [Vector2(5, 0)], 0.4, false)
		_flying._process(0.0)
		var most: int = 0
		var full: bool = false
		for view: FruitShots.View in _flying._views.values():
			most = maxi(most, view.count)
			full = full or view.count >= _flying.config.drawn_max
		_check(most > 50 and not full, "%s: tutti i raggi si disegnano" % ", ".join(meal), most)
		_flying.clear()
	# Fermo, gli anelli si accendono anche coi frutti, col raggio pure.
	for fruit: String in ["orbitangerino", "susinferno"]:
		await _strike_at([fruit], [Vector2(5, 0)], 0.0)
		_squad._gauges.gain(WHO, -99.0)
		_squad.process_mode = Node.PROCESS_MODE_INHERIT
		# Prima deve arrivare al suo posto sul bordo.
		await _until(func() -> bool: return _squad._gauges.value(WHO) >= 1.0, roundi(data.gauge.seconds_each * 60.0) + 600)
		_squad.process_mode = Node.PROCESS_MODE_DISABLED
		_check(_squad._gauges.value(WHO) >= 1.0, "%s: fermo, gli anelli si accendono lo stesso" % fruit, _squad._gauges.value(WHO))
		_listen()


# --- Sfinge e coniglio --------------------------------------------------------------

func _test_sfinge() -> void:
	await _guardian("sfinge")
	await _test_right_hand()
	await _test_faces()


func _test_coniglio() -> void:
	await _guardian("coniglio")


# Chi difende il domatore: il mostro è in (0, 0), il domatore a otto unità.
func _guardian(name: String) -> void:
	var data: MonsterData = _bring(name, 1)
	var tamer: Vector2 = Vector2(8.0, 0.0)
	_put_tamer(tamer)
	var foe: Vector2 = tamer + Vector2(3.0, 0.0)
	await _strike_at([], [foe])
	_check(_areas.size() == 1 and _areas[0].a.is_equal_approx(foe) and _areas[0].attack.trace == null and _areas[0].attack.single_target, "senza frutti: il più vicino al domatore, dovunque stia lei", _areas)
	await _strike_at(["doppianana"], [foe])
	_check(_areas.size() == 2 and _near(_areas[0].a.distance_to(_areas[1].a), data.base_shot.copy_gap, 0.01) and _areas[0].a.distance_to(foe) < data.base_shot.copy_gap, "Doppianana: due, lì", _areas)
	await _strike_at(["orbitangerino"], [tamer + Vector2(data.base_shot.orbit_radius, 0.0)], 0.4, false)
	var ring: FruitShots.Shot = _first()
	_check(_volleys.size() == 1 and _near(ring.at.distance_to(tamer), data.base_shot.orbit_radius, 0.05), "Orbitangerino: gira attorno al domatore", ring.at)
	# Il domatore cammina: l'orbita lo segue. Salta di colpo: resta dov'era, e non colpisce chi sta in mezzo.
	_put_tamer(tamer + Vector2(0.5, 0.0))
	await _steps(10)
	_check(_near(_first().at.distance_to(tamer + Vector2(0.5, 0.0)), data.base_shot.orbit_radius, 0.2), "e lo segue mentre cammina", _first().at)
	var between: int = _place(tamer + Vector2(12.0, 0.0))
	_put_tamer(tamer + Vector2(24.0, 0.0))
	await _landed()
	_check(_lost(between) == 0.0, "se lui salta lontano non colpisce chi sta in mezzo", _lost(between))
	_put_tamer(tamer)
	await _strike_at(["boomerancia"], [foe], 0.1, false)
	_check(_first().at.distance_to(tamer) < 3.0, "Boomerancia: parte dal domatore", _first().at)
	var last: Vector2 = _first().at
	while _flying.active_count() > 0:
		last = _first().at
		await _steps(1)
	_check(last.distance_to(tamer) < 1.0, "e torna da lui", last)
	await _strike_at(["susinferno"], [foe], 0.6, false)
	var beam: FruitBeams.Beam = _flying.beams()._beams[WHO]
	_check(beam.lines[0][0].distance_to(tamer) < 0.8 and _lost(0) > 0.0, "Susinferno: il raggio parte da lui", [beam.lines[0][0], _lost(0)])
	await _strike_at(["fantasmango"], [foe], 0.1)
	_check(_lost(0) > 0.0, "Fantasmango: colpisce")
	await _strike_at(["trapera"], [foe, foe + Vector2(0.3, 0.2)])
	_check(_lost(0) > 0.0 and _lost(1) > 0.0, "Trapera: trapassa anche chi gli sta addosso", [_lost(0), _lost(1)])
	_put_tamer(Vector2.ZERO)


# Braccio destro: la risposta è cambiata dai frutti, ma non conta come un attacco.
func _test_right_hand() -> void:
	_put_tamer(Vector2(8.0, 0.0))
	await _strike_at(["doppianana", "dattilografo"], [Vector2(10.0, 0.0)], 0.1)
	var before: Array = [_squad._attack_timer[WHO], _squad._fruits._paces[WHO].rush, _squad._fruits._paces[WHO].waited, _squad._fruits.recipe(WHO).fired]
	_areas.clear()
	_squad._throw_splinter(WHO, _squad.monsters[WHO], true)
	var after: Array = [_squad._attack_timer[WHO], _squad._fruits._paces[WHO].rush, _squad._fruits._paces[WHO].waited, _squad._fruits.recipe(WHO).fired]
	_check(_areas.size() == 2 and before == after, "Braccio destro: due schegge, e il ritmo dell'attacco non cambia", [_areas.size(), before, after])
	# Nemmeno di chi è il turno, coi frutti che prendono in prestito i compagni.
	await _strike_at(["concedro", "camamelonte"], [Vector2(3.0, 0.0)], 0.1)
	var guests: FruitGuests = _squad._fruits._guests
	guests._call_left.erase(WHO)
	var turn: Array = [guests.face_of(WHO), guests._last_face.get(WHO, -1), guests._call_left.get(WHO, 0.0)]
	_volleys.clear()
	_squad._throw_splinter(WHO, _squad.monsters[WHO], true)
	_check(_volleys.size() == 1 and turn == [guests.face_of(WHO), guests._last_face.get(WHO, -1), guests._call_left.get(WHO, 0.0)], "Braccio destro: non chiama compagni e non passa il turno della forma", [_volleys.size(), turn])
	_put_tamer(Vector2.ZERO)


# Camamelonte: chi prende la sua forma parte dal domatore, lei con la forma di un altro parte da sé.
func _test_faces() -> void:
	var tamer: Vector2 = Vector2(6.0, 0.0)
	_put_tamer(tamer)
	_squad.replace_monster(BIRD, load("res://data/monsters/sfinge.tres"), 1, null)
	_squad.replace_monster(JELLY, load("res://data/monsters/coniglio.tres"), 1, null)
	_bring("squalo", 1)
	await _strike_at(["camamelonte"], [tamer + Vector2(2.0, 0.0)], 0.05, false)
	_check(_volleys.size() == 1 and _volleys[0].from.is_equal_approx(tamer) and _first().home.is_equal_approx(tamer), "lo squalo con la forma di chi difende parte dal domatore", _volleys.map(func(one: FruitShots.Volley) -> Vector2: return one.from))
	# Il compagno che chiama, invece, parte da chi l'ha chiamato.
	_squad.replace_monster(JELLY, load("res://data/monsters/leone.tres"), 1, null)
	_squad._fruits._guests._faces[WHO] = BIRD
	_volleys.clear()
	_squad._fruits._wear_face(WHO, _with(["camamelonte", "concedro"]), Vector2.ZERO)
	for one: FruitShots.Volley in _volleys:
		var own: bool = one.shot.from_tamer
		_check(one.from.is_equal_approx(tamer if own else Vector2.ZERO), "forma della sfinge e Concedro: %s" % ("la sua scheggia parte dal domatore" if own else "il leone parte dallo squalo"), one.from)
	_check(_volleys.any(func(one: FruitShots.Volley) -> bool: return not one.shot.from_tamer), "e il leone è stato chiamato", _volleys.size())
	for spot: int in [JELLY, BIRD]:
		_squad.replace_monster(spot, load("res://data/monsters/squalo.tres"), 1, null)
	_bring("sfinge", 1)
	await _strike_at(["camamelonte"], [Vector2(-2.0, 0.0)], 0.05, false)
	_check(_volleys.size() == 1 and _volleys[0].from.is_zero_approx() and _first().home.is_zero_approx(), "la sfinge con la forma dello squalo parte da sé", _volleys.map(func(one: FruitShots.Volley) -> Vector2: return one.from))
	_put_tamer(Vector2.ZERO)


# La ricetta di questi frutti, mangiati adesso.
func _with(names: Array) -> FruitRecipe:
	_squad.empty_fruits(WHO)
	for name: String in names:
		_squad.eat(WHO, _fruit(name))
	_squad._fruits._guests._call_left.erase(WHO)
	return _squad._fruits.recipe(WHO)


# --- Squalo e lombrico ----------------------------------------------------------------

func _test_squalo() -> void:
	var data: MonsterData = _bring("squalo", 1)
	_squad._gauges.gain(WHO, 99.0)
	var full: float = _squad._gauges.value(WHO)
	await _strike_at([], [Vector2(2, 0)])
	_check(_areas.size() == 1 and _areas[0].attack.trace == null and _near(_areas[0].size, data.base_attack_radius * _stat(MonsterData.Stat.AREA), 0.01), "senza frutti: la testata di oggi", _areas)
	var hurt: float = _lost(0)
	var foes: Array[int] = await _strike_at(["boomerancia"], [Vector2(2, 0), Vector2(4, 0), Vector2(6, 0)])
	_check(foes.all(func(i: int) -> bool: return _lost(i) > hurt * 1.8), "Boomerancia: travolge la fila andando e tornando", foes.map(_lost))
	_check(_squad._gauges.value(WHO) == full, "e non spende pressione", [_squad._gauges.value(WHO), full])


func _test_lombrico() -> void:
	var data: MonsterData = _bring("lombrico", 1)
	await _strike_at([], [Vector2(3, 0)])
	_check(_areas.size() == 1 and _areas[0].attack.trace == null, "senza frutti: la scintilla di oggi", _areas)
	await _strike_at(["boomerancia"], [Vector2(3, 0)], 0.4, false)
	_check(_first().steps.size() > 1 and _first().steps.size() <= data.base_shot.wake + 1, "la scintilla lascia una fila di vetri", _first().steps.size())
	await _strike_at(["susinferno"], [Vector2(3, 0)], 0.4, false)
	_check(_flying.beams().is_lit(WHO), "la siepe è accesa")
	_squad._bodyguard[WHO] = 1.0
	await _keep(WHO, 0.5)
	_check(not _flying.beams().is_lit(WHO), "mentre copre il domatore si spegne")
	await _keep(WHO, 1.0)
	_check(_flying.beams().is_lit(WHO), "poi si riaccende")
	_squad._bodyguard.erase(WHO)
