class_name FruitBodyTest
extends FruitAttacksTest
## I frutti del passo F3c (docs/superpowers/plans/2026-12-28-frutti-f3-*.md), quelli che cambiano
## cos'è il colpo: dal cielo (Melontano), nella forma di un compagno (Camamelonte), a caso
## (Macedonia). Scena: scenes/tests/test_fruit_body.tscn. Dopo "--": --quit-at-end,
## --only=<gruppi>. Va lanciata con --headless --fixed-fps 60.

const BODY: PackedStringArray = ["cielo", "strade", "colonna", "maschere", "caso"]
static var ALL: PackedStringArray = RosterLines.eaters()
## Il gruppo fitto, lontano e a schermo.
const GROUP: Vector2 = Vector2(7.5, -4.5)


func _all_groups() -> PackedStringArray:
	return BODY


# Il mostro con questi frutti, uno vicino e cinque insieme lontano. I numeri dei cinque.
func _set_out(monster: int, names: Array, group: Vector2 = GROUP) -> Array[int]:
	await _attacks(monster, names, 0.0, Vector2(1.5, 0.0), false)
	var far: Array[int] = []
	for k: int in 5:
		far.append(_place(group + Vector2.from_angle(k * TAU / 5.0) * 0.5))
	await _steps(2)
	return far


func _all_shots(what: Callable) -> bool:
	return _flying._shots.slice(0, _flying.active_count()).all(what)


# Finché qualcuno del gruppo non è preso; quanti secondi ci sono voluti.
func _until_hit(monster: int, far: Array[int], most: float = 1.5) -> float:
	for n: int in roundi(most * 60.0):
		if far.any(func(i: int) -> bool: return _lost(i) > 0.0):
			return n / 60.0
		await _keep(monster, 1.0 / 60.0)
	return INF


func _done() -> void:
	for monster: int in 3:
		_squad.empty_fruits(monster)
	await _clear_all()
	_squad.process_mode = Node.PROCESS_MODE_INHERIT


# --- Melontano --------------------------------------------------------------------

func _test_cielo() -> void:
	_listen()
	await _falls()
	await _everyone_falls()
	await _spread_out()
	await _mole_from_above()
	await _done()


func _test_strade() -> void:
	_listen()
	await _then_roads()
	await _done()


func _test_colonna() -> void:
	_listen()
	await _columns()
	await _steady_column()
	await _done()


func _falls() -> void:
	var far: Array[int] = await _set_out(FERRET, ["melontano"])
	await _keep(FERRET, 0.05)
	_check(_flying.active_count() == 1 and _areas.is_empty() and _first().road.now_leg == ShotRoad.Leg.FALL, "Melontano: il colpo parte dal cielo", [_flying.active_count(), _areas.size()])
	var wide: float = _flying.sky().shade_of(_first())
	var high: float = _flying.sky().height_of(_first())
	await _keep(FERRET, 0.3)
	_check(_flying.sky().shade_of(_first()) < wide * 0.75 and _flying.sky().height_of(_first()) < high and _lost(far[0]) == 0.0, "scende, e l'ombra a terra si stringe", [wide, _flying.sky().shade_of(_first())])
	var after: float = 0.35 + await _until_hit(FERRET, far)
	_check(_near(after, 0.5, 0.07), "dopo mezzo secondo è a terra", after)
	_check(far.all(func(i: int) -> bool: return _lost(i) > 0.0) and _lost(0) == 0.0, "sul gruppo più fitto: li prende tutti, e non il più vicino", [far.map(_lost), _lost(0)])
	var hurt: float = _squad._base_damage(FERRET)
	_check(_near(_volleys[0].attack.damage, hurt * 1.3, 0.01), "e fa il 30% in più", _volleys[0].attack.damage / hurt)
	await _attacks(FERRET, ["melontano"], 1.0, Vector2(60.0, 60.0), false)
	_check(_volleys.is_empty() and _flying.active_count() == 0, "senza nemici sullo schermo non parte", _volleys.size())
	# Il gruppo intanto cammina: l'ombra lo segue.
	far = await _set_out(FERRET, ["melontano"])
	for n: int in 40:
		for i: int in far:
			_horde._pos[i] += Vector2(0.0, 2.5 / 60.0)
		await _keep(FERRET, 1.0 / 60.0)
	_check(far.filter(func(i: int) -> bool: return _lost(i) > 0.0).size() >= 4, "chi cammina non fa in tempo a uscirne", far.map(_lost))


func _everyone_falls() -> void:
	for name: String in ALL:
		_squad.replace_monster(FERRET, load("res://data/monsters/%s.tres" % name), 1, null)
		_squad._arriving[FERRET] = 0
		_listen()
		for ripe: String in ["", "*"]:
			var far: Array[int] = await _set_out(FERRET, ["melontano" + ripe])
			var after: float = await _until_hit(FERRET, far)
			await _landed()
			# Il ratto canguro prima deve saltare in testa a qualcuno.
			var least: float = 1.0 if _squad.monsters[FERRET].base_attack_kind == MonsterData.BaseAttack.HOP else 0.7
			_check(after < least and far.filter(func(i: int) -> bool: return _lost(i) > 0.0).size() >= 3, "%s: cade sul gruppo%s" % [_squad.monsters[FERRET].display_name, " (maturo)" if ripe != "" else ""], [after, far.map(_lost)])
	_squad.replace_monster(FERRET, load("res://data/monsters/furetto_mascherato.tres"), 1, null)
	_listen()


func _spread_out() -> void:
	_grown(1)
	await _set_out(FERRET, ["melontano", "doppianana*"])
	await _keep(FERRET, 0.1)
	var spots: Array = _flying._shots.slice(0, _flying.active_count()).map(func(one: FruitShots.Shot) -> Vector2: return one.at)
	_check(spots.size() == 4 and range(1, 4).all(func(k: int) -> bool: return spots[k].distance_to(spots[0]) > 0.8 and spots[k].distance_to(spots[0]) < 5.0), "le copie cadono attorno", spots)
	await _clear_all()
	# Un picciolo fra due che cadono.
	await _set_out(FERRET, ["melontano", "ciliegemelle"], Vector2(5.0, 0.0))
	await _keep(FERRET, 0.45)
	var cut: bool = false
	for n: int in 20:
		cut = cut or not _flying.stems().is_empty() and _flying.stems()[0].one == null
		await _keep(FERRET, 1.0 / 60.0)
	_check(cut, "con Ciliegemelle il picciolo è teso fra i due che sono caduti")
	await _landed()
	await _set_out(FERRET, ["melontano", "uvalanga", "fichiodi"])
	await _keep(FERRET, 0.62)
	_check(_flying.active_count() == 3 and _all_shots(func(one: FruitShots.Shot) -> bool: return one.road.now_leg == ShotRoad.Leg.OUT) and _flying.nails().count() == 1, "gli acini partono da dove è caduto, e non ricadono; lì resta il chiodo", [_flying.active_count(), _flying.nails().count()])
	await _landed()


# Dopo la caduta, la strada comincia e finisce da lì.
func _then_roads() -> void:
	for road: String in ["boomerancia", "orbitangerino", "pesca_grossa", "trottoliva", "carambolata", "ananascosto", "avvocado"]:
		for monster: int in [FERRET, JELLY]:
			var far: Array[int] = await _set_out(monster, ["melontano", road])
			var after: float = await _until_hit(monster, far)
			var there: Vector2 = _volleys[0].drop_at
			var widest: float = 0.0
			var last: Vector2 = Vector2.INF
			var flew: bool = false
			for n: int in 600:
				if _flying.active_count() == 0:
					break
				if road == "avvocado" and n > 60:
					break
				flew = flew or _first().road.now_leg != ShotRoad.Leg.FALL
				last = _first().at
				widest = maxf(widest, last.distance_to(there))
				_owner_at(Vector2.ZERO)
				await get_tree().process_frame
			var ends: bool = true
			if road in ["boomerancia", "orbitangerino", "trottoliva"]:
				ends = last.distance_to(there) < (_squad.monsters[monster].base_shot.orbit_radius + 1.5 if road == "orbitangerino" else 9.0 if road == "trottoliva" else 1.2)
			_check(after < 0.7 and flew and ends, "%s con Melontano e %s: cade, poi fa la sua strada da lì" % [_squad.monsters[monster].display_name, _fruit(road).display_name], [after, flew, there, last, widest])
			await _clear_all()
	# Il lemure: cade, poi salta di nemico in nemico.
	_squad.replace_monster(FERRET, load("res://data/monsters/lemure.tres"), 1, null)
	_listen()
	await _set_out(FERRET, ["melontano"])
	var out: int = _place(GROUP + Vector2(-3.0, 0.0))
	await _keep(FERRET, 0.3)
	await _landed()
	_check(_lost(out) > 0.0, "la scintilla del lemure da lì salta sugli altri", _lost(out))
	_squad.replace_monster(FERRET, load("res://data/monsters/furetto_mascherato.tres"), 1, null)
	_listen()


# Con Susinferno: una colonna di luce.
func _columns() -> void:
	_grown(1)
	for monster: int in 3:
		var far: Array[int] = await _set_out(monster, ["susinferno", "melontano"])
		await _keep(monster, 0.7)
		var name: String = _squad.monsters[monster].display_name
		_check(_flying.beams().is_lit(monster) and _flying.beams().lines(monster)[0].size() == 1 and far.all(func(i: int) -> bool: return _lost(i) > 0.0) and _lost(0) == 0.0, "%s con Susinferno: una colonna di luce sul gruppo" % name, [far.map(_lost), _lost(0)])
		var from: Vector2 = _flying.beams().lines(monster)[0][0]
		for i: int in far:
			_horde._pos[i] = GROUP + Vector2(-6.0, 3.0) + (_horde._pos[i] - GROUP)
		await _keep(monster, 1.0)
		var moved: float = _flying.beams().lines(monster)[0][0].distance_to(from)
		_check(moved > 2.0 and moved < 3.2, "%s: il gruppo si sposta e lei lo segue, a 3 unità al secondo" % name, moved)
	await _set_out(FERRET, ["susinferno", "melontano", "orbitangerino"])
	await _keep(FERRET, 0.4)
	var line: PackedVector2Array = _flying.beams().lines(FERRET)[0]
	_check(line.size() > 6 and Array(line).all(func(at: Vector2) -> bool: return _near(at.distance_to(GROUP), 1.8, 0.9)), "con Orbitangerino un cerchio attorno alla colonna", line.slice(0, 3))
	_place(Vector2(60.0, 0.0))
	await _attacks(FERRET, ["susinferno", "melontano"], 0.5, Vector2(60.0, 60.0), false)
	_check(not _flying.beams().is_lit(FERRET), "senza nemici sullo schermo è spenta")


func _mole_from_above() -> void:
	var mole: MonsterData = load("res://data/monsters/talpa_geode.tres")
	_squad.replace_monster(FERRET, mole, 1, null)
	_listen()
	_grown(1)
	await _set_out(FERRET, ["melontano", "doppianana"])
	_squad._burrow_charge[FERRET] = _squad._burrow_max(FERRET)
	await _keep(FERRET, 0.1)
	var strong: Array = _flying._shots.slice(0, _flying.active_count()).map(func(one: FruitShots.Shot) -> float: return one.attack.damage)
	_check(_squad._burrow_max(FERRET) > 0.0 and strong.size() == 2 and _near(strong[0] / strong[1], 1.0 + mole.burrow_spike_damage_bonus, 0.02), "la carica della talpa vale solo sul primo che cade", strong)
	_squad.replace_monster(FERRET, load("res://data/monsters/furetto_mascherato.tres"), 1, null)
	_listen()


# --- Camamelonte ---------------------------------------------------------------------

func _shots_of(volleys: Array) -> Array:
	return volleys.map(func(volley: FruitShots.Volley) -> BaseShotData: return volley.shot)


func _types_of(volleys: Array) -> Array:
	return volleys.map(func(volley: FruitShots.Volley) -> TypeData: return volley.attack.attack_type)


func _test_maschere() -> void:
	_listen()
	await _faces()
	await _alone()
	await _faces_everywhere()
	await _snail_faces()
	await _face_beams()
	await _pairs()
	await _done()


func _faces() -> void:
	var team: Array[MonsterData] = _squad.monsters
	var hurt: float = _squad._base_damage(FERRET)
	_squad.eat(BIRD, _fruit("cocomerone"))
	await _attacks(FERRET, ["camamelonte"], 3.5)
	_check(_volleys.size() >= 3 and _areas.is_empty() and _shots_of(_volleys).slice(0, 3) == [JELLY_SHOT, BIRD_SHOT, JELLY_SHOT], "Camamelonte: il furetto lancia a turno l'anello della medusa e l'ago del colibrì", [_volleys.size(), _areas.size()])
	_check(_types_of(_volleys).slice(0, 2) == [team[JELLY].primary_type, team[BIRD].primary_type] and _volleys.all(func(volley: FruitShots.Volley) -> bool: return _near(volley.attack.damage, hurt, 0.01) and volley.attack.source == FERRET), "del loro elemento, col danno del furetto e senza i loro frutti", _volleys.map(func(volley: FruitShots.Volley) -> float: return volley.attack.damage))
	_check(_flying.row_of(_volleys[0], 0) == CONFIG.ramps.row_of(team[JELLY].primary_type.color), "e col loro colore")
	_squad._ardor[FERRET] = 0.0
	await _attacks(FERRET, ["camamelonte"], 0.6)
	_check(_near(_squad._ardor[FERRET], 0.5, 0.01), "è il suo attacco: l'ardore sale", _squad._ardor[FERRET])
	_check(_horde._mark[0] == _horde._type_index[team[JELLY].primary_type], "e il segno è quello del compagno", _horde._mark[0])
	await _attacks(FERRET, ["camamelonte", "pomodorosso"], 0.4, Vector2(1.8, 0.0))
	_check(_horde._status[0] & Horde.STATUS_BURN != 0, "coi suoi frutti: con Pomodorosso brucia")
	await _attacks(FERRET, ["camamelonte*"], 0.5)
	_check(_volleys.size() == 1 and _areas.size() == 1 and _areas[0].shape == TechniqueData.Shape.LINE and _areas[0].attack.elite_multiplier == 1.0 and _near(_volleys[0].attack.elite_multiplier, 0.35, 0.001), "maturo: in più anche la sua stoccata, che è quella vera", [_volleys.size(), _areas.size()])
	await _attacks(FERRET, ["camamelonte"], 0.3, Vector2(3.4, 0.0))
	_check(_volleys.size() == 1, "e arriva fin dove arriva quella forma", _volleys.size())


func _alone() -> void:
	var team: PackedInt32Array = _squad._team.duplicate()
	_squad._team = PackedInt32Array([FERRET, BIRD])
	await _attacks(FERRET, ["camamelonte"], 2.4)
	_check(_volleys.size() >= 2 and _shots_of(_volleys).all(func(shot: BaseShotData) -> bool: return shot == BIRD_SHOT), "chi va in riserva non presta più la sua forma: si passa al prossimo", _volleys.size())
	_squad._team = PackedInt32Array([FERRET])
	await _attacks(FERRET, ["camamelonte"], 1.2)
	_check(_volleys.is_empty() and not _areas.is_empty(), "da solo attacca come sempre", [_volleys.size(), _areas.size()])
	await _attacks(FERRET, ["camamelonte", "susinferno"], 0.5, Vector2(1.6, 0.0), false)
	_check(_flying.beams().is_lit(FERRET) and _flying.beams()._beams[FERRET].volley.shot == FERRET_SHOT, "anche col raggio")
	_squad._team = team


# Sono tante coppie: --part=k/n ne fa una parte.
func _faces_everywhere() -> void:
	_nothing_stops()  # una mossa da imparare fermerebbe tutto a metà
	var part: PackedStringArray = ["1", "1"]
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--part="):
			part = arg.trim_prefix("--part=").split("/")
	for n: int in range(part[0].to_int() - 1, ALL.size(), part[1].to_int()):
		var name: String = ALL[n]
		_squad.replace_monster(FERRET, load("res://data/monsters/%s.tres" % name), 1, null)
		_listen()
		for lender: String in ALL:
			if lender == name:
				continue
			_squad.replace_monster(JELLY, load("res://data/monsters/%s.tres" % lender), 1, null)
			_listen()
			var wrong: String = ""
			for ripe: String in ["", "*"]:
				await _attacks(FERRET, ["camamelonte" + ripe], 1.15, Vector2(1.6, 0.0))
				# Si guarda il disegno: chi salta solo a riserva piena (lo scoiattolo) ha due versioni della sua scheda.
				var worn: bool = _shots_of(_volleys).any(func(shot: BaseShotData) -> bool: return shot.sheet == _squad.monsters[JELLY].base_shot.sheet)
				if _lost(0) <= 0.0 or not worn:
					wrong += " %s%s: %s, %d lanci" % [lender, ripe, _lost(0), _volleys.size()]
			if wrong != "":
				_check(false, "%s nella forma di" % name, wrong)
	_check(true, "ognuno prende la forma di tutti gli altri")
	for monster: int in 2:
		_squad.replace_monster(monster, load("res://data/monsters/%s.tres" % ALL[monster]), 1, null)
	_listen()


func _snail_faces() -> void:
	_squad.replace_monster(FERRET, load("res://data/monsters/lumaca_felce.tres"), 1, null)
	_listen()
	var trails: Array[int] = [0]
	var count: Callable = func(_a: Vector2, _b: Vector2, _w: float, _attack: AttackInfo, _s: float, _l: float) -> void: trails[0] += 1
	_squad.trail_dropped.connect(count)
	await _crawl(["camamelonte"])
	_squad.trail_dropped.disconnect(count)
	_check(trails[0] > 2 and _volleys.size() >= 2 and _volleys.size() <= 4 and _volleys[0].shot == JELLY_SHOT and _volleys[1].shot == BIRD_SHOT, "la lumaca tiene la sua scia e lancia la forma degli altri", [trails[0], _volleys.size()])
	var usual: int = _volleys.size()
	await _crawl(["camamelonte*"])
	var own: Array = _volleys.filter(func(volley: FruitShots.Volley) -> bool: return volley.shot == _squad.monsters[FERRET].base_shot)
	_check(own.size() == usual and own[0].attack.elite_multiplier == 1.0 and _volleys.size() == usual * 2 and _sounded >= usual, "matura: in più il suo colpo, quello vero", [own.size(), _volleys.size(), _sounded])
	await _crawl(["camamelonte*", "concedro"])
	_check(_volleys.size() == usual * 3, "e Concedro chiama ancora", _volleys.size())
	await _crawl(["camamelonte*", "fantasmango"])
	_check(_volleys.any(func(volley: FruitShots.Volley) -> bool: return volley.recipe.spent.has(FruitRecipe.Maker.GHOST)), "e il fantasma rifà il suo colpo", _volleys.size())
	_squad.replace_monster(FERRET, load("res://data/monsters/furetto_mascherato.tres"), 1, null)
	_listen()


# Chi lascia una scia gira in tondo per due secondi e mezzo.
func _crawl(names: Array) -> void:
	await _attacks(FERRET, names, 0.0)
	for n: int in 150:
		var at: Vector2 = Vector2.from_angle(n * 0.05) * 1.3
		_squad._update_base_attack(FERRET, _squad.monsters[FERRET], at, 1.0 / 60.0)
		_squad._fruits.advance(1.0 / 60.0)
		await get_tree().process_frame


func _face_beams() -> void:
	_grown(1)
	await _attacks(FERRET, ["camamelonte", "susinferno"], 0.0, Vector2(1.6, 0.0), false)
	var seen: Array = []
	for n: int in 44:
		await _keep(FERRET, 0.1)
		var beam: FruitBeams.Beam = _flying.beams()._beams.get(FERRET)
		if beam != null and (seen.is_empty() or seen[-1] != beam.volley.shot):
			seen.append(beam.volley.shot)
	_check(seen == [JELLY_SHOT, BIRD_SHOT, JELLY_SHOT] and _lost(0) > 0.0, "con Susinferno il raggio degli altri: cambia ogni due secondi, non a ogni scatto", seen.size())
	await _attacks(FERRET, ["camamelonte*", "susinferno"], 0.5, Vector2(1.6, 0.0), false)
	_check(_flying.beams()._beams.size() == 2 and _flying.beams()._beams[FERRET].volley.shot == FERRET_SHOT, "maturo: il suo e quello di un altro", _flying.beams()._beams.size())
	_squad.empty_fruits(FERRET)
	for n: int in 60:
		_squad._fruits.advance(1.0 / 60.0)
	_check(_flying.beams()._beams.is_empty(), "e finiscono tutti e due", _flying.beams()._beams.size())


# --- Le sei coppie di trasformazioni ------------------------------------------------

func _pairs() -> void:
	_grown(1)
	var bodies: Array = ["susinferno", "melontano", "camamelonte", "macedonia"]
	for a: int in 4:
		for b: int in range(a + 1, 4):
			for ripe: String in ["", "*"]:
				var hurt: int = 0
				for monster: int in 3:
					await _set_out(monster, [bodies[a] + ripe, bodies[b] + ripe], Vector2(4.5, -2.0))
					_place(Vector2(2.0, 0.6))
					await _keep(monster, 2.2)
					hurt += 1 if range(_horde._count).any(func(i: int) -> bool: return _lost(i) > 0.0) else 0
				_check(hurt == 3 and _errors.count == 0, "%s e %s insieme%s: tutti e tre colpiscono" % [_fruit(bodies[a]).display_name, _fruit(bodies[b]).display_name, ", maturi" if ripe != "" else ""], hurt)


# --- Macedonia ------------------------------------------------------------------------

func _test_caso() -> void:
	_listen()
	_grown(1)
	await _attacks(FERRET, ["macedonia", "doppianana"], 0.0)
	var fruits: SquadFruits = _squad._fruits
	var seen: Dictionary[FruitData, int] = {}
	var ripe_ones: Array[bool] = []
	var wrong: int = 0
	for n: int in 2000:
		var drawn: Array[FruitData] = fruits.drawn(FERRET)
		wrong += 0 if drawn.size() == 1 else 1
		seen[drawn[0]] = seen.get(drawn[0], 0) + 1
		if drawn[0] == _fruit("doppianana"):
			ripe_ones.append(fruits.recipe(FERRET).copies == 4)
		fruits._attack_now(FERRET)
		fruits._paces[FERRET].since = 10.0
		fruits.advance(0.0)
	_check(wrong == 0 and seen.size() == CONFIG.fruits.size() - 1 and not seen.has(_fruit("macedonia")), "Macedonia: uno a caso a ogni attacco, e prima o poi escono tutti e 44", [wrong, seen.size()])
	_check(seen.values().max() < 100 and seen.values().min() > 15, "nessuno più degli altri", [seen.values().min(), seen.values().max()])
	_check(ripe_ones.size() > 10 and not ripe_ones.has(false), "se esce uno che ha già, per quel colpo è maturo", ripe_ones.size())
	await _attacks(FERRET, ["macedonia*"], 0.0)
	var twice: int = 0
	for n: int in 300:
		var drawn: Array[FruitData] = fruits.drawn(FERRET)
		twice += 1 if drawn.size() == 2 and drawn[0] != drawn[1] else 0
		fruits._draw(FERRET)
	_check(twice == 300, "maturo: due, sempre diversi", twice)
	var panel: FruitPanel = _game.get_node("FruitPanel")
	_same(panel.drawn_text(), " e ".join(fruits.drawn(FERRET).map(func(fruit: FruitData) -> String: return fruit.display_name)), "il pannello di prova dice cosa è uscito")
	# Vale per un attacco e basta: la raffica del colibrì è uno solo.
	# (Il caso è fissato: una volta su 44 uscirebbe di nuovo lo stesso frutto.)
	await _attacks(BIRD, ["macedonia"], 0.0)
	_squad._fruits._dice.seed = 7
	_force(BIRD, "ventananas")
	_volleys.clear()
	await _keep(BIRD, 0.35)
	_check(_volleys.size() == 3 and _volleys.all(func(volley: FruitShots.Volley) -> bool: return volley.copies.size() == 3), "la raffica del colibrì è un attacco solo: lo stesso frutto per tutti gli aghi", _volleys.map(func(volley: FruitShots.Volley) -> int: return volley.copies.size()))
	_check(fruits.recipe(BIRD).copies != 3 or fruits.drawn(BIRD) != [_fruit("ventananas")], "finita la raffica cambia", fruits.recipe(BIRD).copies)
	# La rincorsa e gli altri conti non ricominciano ogni volta.
	await _attacks(FERRET, ["macedonia", "pompelmotore"], 4.0, Vector2(1.6, 0.0))
	_check(fruits._paces[FERRET].rush > 3, "non azzera la rincorsa di Pompelmotore", fruits._paces[FERRET].rush)
	# Un raggio resta acceso. (Anche qui il caso è fissato: ogni tanto, finito, usciva di nuovo Susinferno.)
	await _attacks(FERRET, ["macedonia"], 0.0, Vector2(1.6, 0.0))
	_squad._fruits._dice.seed = 7
	_force(FERRET, "susinferno")
	var lit: int = 0
	for n: int in 60:
		await _keep(FERRET, 0.05)
		if not _flying.beams().is_lit(FERRET):
			break
		lit += 1
	_check(_near(lit * 0.05, 2.0, 0.35), "se esce Susinferno il raggio resta acceso due secondi", lit * 0.05)
	_squad.empty_fruits(FERRET)
	_check(fruits.drawn(FERRET).is_empty() and fruits.recipe(FERRET) == null, "a digiuno non esce più niente")
	await _done()


# Il prossimo che esce è questo.
func _force(monster: int, name: String) -> void:
	while _squad._fruits.drawn(monster) != ([_fruit(name)] as Array[FruitData]):
		_squad._fruits._draw(monster)


# In mezzo alla folla il gruppo più fitto cambia di continuo: la colonna non deve fare avanti e indietro.
func _steady_column() -> void:
	seed(3)
	await _attacks(FERRET, ["susinferno", "melontano"], 0.0, Vector2(1.6, 0.0), false)
	_crowd(60)
	var turns: int = 0
	var before: Vector2 = Vector2.INF
	for n: int in 60:
		_squad._densest_group = _horde._pos[(n * 7) % _horde._count]
		await _keep(FERRET, 0.1)
		var beam: FruitBeams.Beam = _flying.beams()._beams.get(FERRET)
		if beam == null:
			continue
		if before.is_finite() and before.distance_to(beam.goals[0]) > 2.0:
			turns += 1
		before = beam.goals[0]
	_check(turns >= 2 and turns <= 5, "in mezzo alla folla la colonna sceglie dove andare ogni tanto, non a ogni scatto", turns)
