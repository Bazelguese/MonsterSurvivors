class_name FruitBodyTest
extends FruitAttacksTest
## I frutti del passo F3c (docs/superpowers/plans/2026-12-28-frutti-f3-*.md), quelli che cambiano
## cos'è il colpo: dal cielo (Melontano), nella forma di un compagno (Camamelonte), a caso
## (Macedonia). Scena: scenes/tests/test_fruit_body.tscn. Dopo "--": --quit-at-end,
## --only=<gruppi>. Va lanciata con --headless --fixed-fps 60.

const BODY: PackedStringArray = ["cielo", "strade", "colonna", "maschere", "caso"]
const ALL: PackedStringArray = ["furetto_mascherato", "medusa_ciclope", "colibri_vortice", "talpa_geode", "lumaca_felce", "lemure", "tartaruga_cyborg", "tasso_occhi"]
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
		_listen()
		for ripe: String in ["", "*"]:
			var far: Array[int] = await _set_out(FERRET, ["melontano" + ripe])
			var after: float = await _until_hit(FERRET, far)
			await _landed()
			_check(after < 0.7 and far.filter(func(i: int) -> bool: return _lost(i) > 0.0).size() >= 3, "%s: cade sul gruppo%s" % [_squad.monsters[FERRET].display_name, " (maturo)" if ripe != "" else ""], [after, far.map(_lost)])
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
