class_name FruitFiveTest
extends FruitAttacksTest
## Gli stessi frutti sui cinque mostri del passo F2 (docs/superpowers/plans/2026-12-28-frutti-f2-*.md):
## talpa, tartaruga, tasso, lemure e lumaca, uno per gruppo. Ognuno prende il posto del furetto.
## Scena: scenes/tests/test_fruit_five.tscn. Dopo "--": --quit-at-end, --only=<gruppi>.
## Va lanciata con --headless --fixed-fps 60.

const FIVE: PackedStringArray = ["talpa", "tartaruga", "tasso", "lemure", "lumaca"]
## Il posto in cui sta chi si prova.
const WHO: int = 0

## Quanto toglie al nemico di prova un colpo senza frutti (debolezza compresa).
var _dealt: float = 0.0
## I pezzi di scia posati (_crawl).
var _trails: Array[Dictionary] = []
## I gruppi di acini visti in volo.
var _pips_seen: Dictionary[int, bool] = {}


func _all_groups() -> PackedStringArray:
	return FIVE


# Mette al posto del furetto il mostro name, allo stadio stage, e lo tiene fermo.
func _bring(name: String, stage: int = 1) -> MonsterData:
	_squad.replace_monster(WHO, load("res://data/monsters/%s.tres" % name), 1, null)
	_squad.set_stage(WHO, stage)
	_listen()
	return _squad.monsters[WHO]


func _stat(which: MonsterData.Stat) -> float:
	return _squad._stat_multiplier(WHO, which)


# Quanti colpi sul posto, e quanto fa ognuno.
func _hurts() -> Array:
	return _areas.map(func(one: Dictionary) -> float: return one.attack.damage)


func _elites() -> Array:
	return _areas.map(func(one: Dictionary) -> float: return one.attack.elite_multiplier)


# --- Talpa ---------------------------------------------------------------------

func _test_talpa() -> void:
	var data: MonsterData = _bring("talpa_geode", 0)
	var area: float = _stat(MonsterData.Stat.AREA)
	var hurt: float = _squad._base_damage(WHO)
	var there: Vector2 = Vector2(4.0, 0.0)
	await _attacks(WHO, [], 0.5, there)
	_dealt = _lost(0)
	_check(_areas.size() == 1 and _areas[0].shape == TechniqueData.Shape.CIRCLE and _areas[0].a.is_equal_approx(there) and _near(_areas[0].size, data.base_attack_radius * area, 0.01) and _near(_areas[0].attack.damage, hurt, 0.01) and _areas[0].attack.trace == null and _volleys.is_empty() and _sounded == 0, "senza frutti: lo spuntone di oggi", _areas)
	await _attacks(WHO, ["doppianana"], 0.5, there)
	_check(_areas.size() == 2 and _near(_areas[0].a.distance_to(_areas[1].a), 1.4, 0.01) and ((_areas[0].a + _areas[1].a) * 0.5).is_equal_approx(there) and _sounded == 1, "Doppianana: due spuntoni affiancati, col nemico in mezzo, un suono solo", _areas)
	_check(_lost(0) > _dealt * 1.9, "e lo prendono tutti e due", [_lost(0), _dealt])
	_same(_elites(), [1.0, CONFIG.copy_elite_share], "quello in più agli élite fa un terzo")
	await _attacks(WHO, ["cocomerone"], 0.5, there)
	_check(_areas.size() == 1 and _near(_areas[0].size, data.base_attack_radius * area * 2.0, 0.01) and _near(_areas[0].attack.damage, hurt * 2.0, 0.01), "Cocomerone: largo il doppio, danno doppio", _areas)
	await _attacks(WHO, ["fichiodi"], 0.5, there)
	_check(_flying.nails().count() == 1 and _flying.nails().at(0).is_equal_approx(there), "Fichiodi: un chiodo nel punto colpito", _flying.nails().count())
	await _attacks(WHO, ["uvalanga"], 0.5, there, false)
	_check(_areas.size() == 1 and _flying.active_count() == 3, "Uvalanga: dallo spuntone ne escono tre piccoli", _flying.active_count())
	await _attacks(WHO, ["pomodorosso"], 0.6, there)
	_check(_horde._status[0] & Horde.STATUS_BURN != 0, "Pomodorosso: chi è colpito brucia")
	# La fila che corre: prende chi sta in mezzo, e si disegna a passi, ferma nel terreno.
	await _attacks(WHO, ["boomerancia"], 0.4, there, false)
	var row: FruitShots.Shot = _first()
	_check(_areas.is_empty() and _volleys.size() == 1 and _flying.active_count() == 1 and row.steps.size() > 2 and row.steps[0].x > 0.0 and row.steps[-1].x > row.steps[0].x, "Boomerancia: niente spuntone sul posto, una fila parte da lei verso il nemico", [_areas.size(), row.steps])
	_check(row.steps.size() <= data.base_shot.wake + 1, "e dietro ricade", row.steps.size())
	await _landed()
	_check(_lost(0) > _dealt * 1.9, "lo prende andando e tornando", [_lost(0), _dealt])
	await _attacks(WHO, ["orbitangerino"], 0.5, there)
	_check(_volleys.size() == 1 and _areas.is_empty(), "Orbitangerino: spuntoni in giro attorno a lei", _volleys.size())
	await _test_burrow(there)


# La carica della talpa sotto terra vale per lo spuntone vero, una volta.
func _test_burrow(there: Vector2) -> void:
	var data: MonsterData = _bring("talpa_geode", 1)
	var area: float = _stat(MonsterData.Stat.AREA)
	var hurt: float = _squad._base_damage(WHO)
	var full: float = _squad._burrow_max(WHO)
	_check(full > 0.0, "dallo stadio 2 si carica sotto terra", full)
	for names: Array in [[], ["doppianana"], ["boomerancia"], ["susinferno"]]:
		await _attacks(WHO, names, 0.0, there)
		_squad._burrow_charge[WHO] = full
		_squad._underground[WHO] = 1
		await _keep(WHO, 0.3)
		var told: String = "senza frutti" if names.is_empty() else ", ".join(names)
		_check(_squad._burrow_charge[WHO] == 0.0, "carica piena, %s: si spende" % told, _squad._burrow_charge[WHO])
		_check((_squad._underground[WHO] == 1) == names.has("susinferno"), "%s: %s" % [told, "resta sotto terra" if names.has("susinferno") else "esce per colpire"], _squad._underground[WHO])
		match told:
			"senza frutti":
				_check(_near(_areas[0].attack.damage, hurt * 3.0, 0.01) and _near(_areas[0].size, data.base_attack_radius * area * 1.5, 0.01), "lo spuntone carico fa il triplo ed è più largo", _areas)
			"doppianana":
				_check(_near(_hurts()[0], hurt * 3.0, 0.01) and _near(_hurts()[1], hurt, 0.01) and _near(_areas[0].size / _areas[1].size, 1.5, 0.01), "il gemello no", _hurts())
			"boomerancia":
				_check(_near(_first().attack.damage, hurt * 3.0, 0.01) and _near(_first().radius, data.base_shot.radius * area * 1.5, 0.01), "la fila porta la carica con sé", [_first().attack.damage, _first().radius])
			"susinferno":
				_check(_lost(0) > _dealt * 2.4 and _lost(0) < _dealt * 4.2, "la cresta la scarica in uno scatto", [_lost(0), _dealt])
		_squad._set_underground(WHO, false, Vector2.ZERO, true)
	# Col Bastone del pastore (attacchi più svelti) il raggio va più forte, e la carica non si perde mai.
	await _attacks(WHO, ["susinferno"], 1.6, there, false)
	var calm: float = _lost(0)
	_squad.on_haste_changed(1.4)
	await _attacks(WHO, ["susinferno"], 1.6, there, false)
	var hurried: float = _lost(0)
	_check(hurried > calm * 1.2 and hurried < calm * 1.6, "col bastone il raggio fa circa 1,4 volte il danno", [hurried, calm])
	var least_lost: float = INF
	# Raggio e colpi hanno due orologi diversi: si prova la carica in attacchi diversi.
	for phase: int in 6:
		await _attacks(WHO, ["susinferno"], 0.5 + phase * 0.8, there, false)
		var before: float = _lost(0)
		_squad._burrow_charge[WHO] = full
		_squad._underground[WHO] = 1
		await _keep(WHO, 1.6)
		least_lost = minf(least_lost, _lost(0) - before)
	_squad.on_haste_changed(1.0)
	_squad._set_underground(WHO, false, Vector2.ZERO, true)
	_check(least_lost > hurried + _dealt * 1.5, "e la carica arriva tutta, in qualunque momento", [least_lost, hurried, _dealt])
	# Nella partita vera, col raggio acceso, sotto terra si sposta ancora.
	await _attacks(WHO, ["susinferno"], 0.0, there)
	_squad.process_mode = Node.PROCESS_MODE_INHERIT
	await _clear_all()
	var least: Vector2 = _at(WHO)
	var walked: float = 0.0
	for n: int in 8:
		# I nemici stanno su un altro lato del suo giro: se no resta dov'è, com'è giusto.
		_place(_at(WHO).rotated(PI * 0.5))
		await _steps(30)
		walked += least.distance_to(_at(WHO))
		least = _at(WHO)
	_check(walked > 1.0 and _flying.beams().is_lit(WHO), "col raggio acceso cammina ancora", [walked, _flying.beams().is_lit(WHO)])
	_squad.process_mode = Node.PROCESS_MODE_DISABLED


# --- Tartaruga -----------------------------------------------------------------

func _test_tartaruga() -> void:
	var data: MonsterData = _bring("tartaruga_cyborg", 2)
	var area: float = _stat(MonsterData.Stat.AREA)
	var reach: float = _stat(MonsterData.Stat.REACH)
	var hurt: float = _squad._base_damage(WHO)
	var wide: float = _squad._scaled_angle(data.base_attack_angle_degrees, area)
	await _attacks(WHO, [], 0.5)
	_dealt = _lost(0)
	_check(_areas.size() == 1 and _areas[0].shape == TechniqueData.Shape.CONE and _near(_areas[0].b.length(), 2.5 * reach, 0.01) and _near(_areas[0].size, wide, 0.1) and _near(_areas[0].attack.damage, hurt, 0.01) and _areas[0].attack.trace == null and _volleys.is_empty(), "senza frutti: il morso di oggi", _areas)
	await _attacks(WHO, ["doppianana"], 0.6)
	_check(_areas.size() == 2 and _near(_areas[1].at - _areas[0].at, 0.18, 0.02) and _near(_areas[1].b.length() / _areas[0].b.length(), 1.35, 0.01) and _near(_areas[1].size, wide, 0.1) and _sounded == 1, "Doppianana: due morsi, il secondo dopo e più lungo", _areas)
	_same(_elites(), [1.0, CONFIG.copy_elite_share], "quello in più agli élite fa un terzo")
	await _attacks(WHO, ["cocomerone"], 0.5)
	_check(_areas.size() == 1 and _near(_areas[0].b.length(), 3.75 * reach, 0.01) and _near(_areas[0].size, minf(wide * 1.5, 300.0), 0.1) and _near(_areas[0].attack.damage, hurt * 2.0, 0.01), "Cocomerone: più lungo e più largo della metà, danno doppio", _areas)
	await _attacks(WHO, ["cocomerone*"], 0.5)
	_check(_areas[0].size <= 300.0, "maturo non fa il giro completo", _areas[0].size)
	var far: float = data.base_shot.reach * reach - 0.2
	await _attacks(WHO, ["boomerancia"], 0.5, Vector2(far, 0.0))
	_check(_volleys.size() == 1 and _areas.is_empty() and _lost(0) > _dealt * 1.9, "Boomerancia: la mascella vola fino a %.1f, morde e rientra" % far, [_volleys.size(), _lost(0), _dealt])
	await _attacks(WHO, ["orbitangerino", "doppianana"], 0.4, Vector2(1.0, 0.0), false)
	_check(_flying.active_count() == 2, "Orbitangerino e Doppianana: due mascelle in giro", _flying.active_count())
	await _attacks(WHO, ["uvalanga"], 0.4, Vector2(1.0, 0.0), false)
	_check(_areas.size() == 1 and _flying.active_count() == 3, "Uvalanga: tre mascelline", _flying.active_count())
	await _attacks(WHO, ["fichiodi"], 0.5)
	_check(_flying.nails().count() == 1, "Fichiodi: un chiodo in fondo al morso", _flying.nails().count())
	await _attacks(WHO, ["susinferno"], 0.5, Vector2(2.0, 0.0), false)
	_check(_flying.beams().is_lit(WHO) and _areas.is_empty() and _lost(0) > 0.0, "Susinferno: la mascella mastica di continuo", _lost(0))


# --- Tasso ---------------------------------------------------------------------

func _test_tasso() -> void:
	var data: MonsterData = _bring("tasso_occhi", 2)
	var area: float = _stat(MonsterData.Stat.AREA)
	var reach: float = _stat(MonsterData.Stat.REACH)
	_squad._hunger[WHO] = 0.0
	var hurt: float = _squad._base_damage(WHO)
	var there: Vector2 = Vector2(1.5, 0.0)
	await _attacks(WHO, [], 0.5, there)
	_dealt = _lost(0) / 4.0
	_check(_areas.size() == 4 and _areas.all(func(one: Dictionary) -> bool: return one.a.is_equal_approx(there) and _near(one.size, data.base_attack_radius * area, 0.01) and _near(one.attack.damage, hurt, 0.01) and one.attack.trace == null), "senza frutti: i quattro graffi di oggi", _areas)
	await _attacks(WHO, ["doppianana"], 0.5, there)
	_check(_areas.size() == 8 and _near(_areas[0].a.distance_to(_areas[1].a), 0.7, 0.01) and _sounded == 4, "Doppianana: otto graffi, a coppie", [_areas.size(), _sounded])
	await _attacks(WHO, ["cocomerone"], 0.6, there)
	_check(_near(_areas[0].size, data.base_attack_radius * area * 2.0, 0.01), "Cocomerone: larghi il doppio", _areas[0].size)
	await _attacks(WHO, ["fichiodi"], 0.5, there)
	_check(_flying.nails().count() == 4, "Fichiodi: un chiodo per graffio", _flying.nails().count())
	var far: float = data.base_shot.reach * reach - 0.2
	await _attacks(WHO, ["boomerancia"], 0.5, Vector2(far, 0.0))
	_check(_volleys.size() == 4 and _areas.is_empty() and _lost(0) > _dealt * 7.5, "Boomerancia: quattro mezzelune che tornano, da %.1f" % far, [_volleys.size(), _lost(0), _dealt])
	await _attacks(WHO, ["orbitangerino"], 0.5, there, false)
	_check(_volleys.size() == 4 and _areas.is_empty(), "Orbitangerino: quattro giri di graffi, uno per colpo", _volleys.size())
	await _attacks(WHO, ["uvalanga"], 0.08, there, false)
	_check(_flying.active_count() == _areas.size() * 3 and not _areas.is_empty(), "Uvalanga: ogni graffio ne apre tre", [_areas.size(), _flying.active_count()])
	# Il raggio mangiato a metà raffica, e poi tolto.
	await _attacks(WHO, [], 0.15, there)
	_check(_squad._hits_left[WHO] > 0, "a metà raffica")
	_squad.eat(WHO, _fruit("susinferno"))
	await _keep(WHO, 0.3)
	var before: int = _areas.size()
	_check(_flying.beams().is_lit(WHO) and _squad._hits_left[WHO] == 0, "arriva Susinferno: la raffica finisce lì, parte la lama d'ombra", _squad._hits_left[WHO])
	_squad.empty_fruits(WHO)
	await _keep(WHO, 1.5)
	_check(_areas.size() >= before + 4 and not _flying.beams().is_lit(WHO), "tolto il frutto i graffi ripartono", _areas.size() - before)


# --- Lemure --------------------------------------------------------------------

# Il lemure attacca una volta con names, e la prova mette i nemici in foes.
func _spark(names: Array, foes: Array, seconds: float = 0.1) -> void:
	await _attacks(WHO, names, 0.0, foes[0])
	for k: int in range(1, foes.size()):
		_place(foes[k])
	await _steps(2)
	_squad._battery[WHO] = 0
	_squad._attack_timer[WHO] = 0.0
	await _keep(WHO, seconds)


func _hit_ones() -> Array[int]:
	var made: Array[int] = []
	for i: int in _horde._count:
		if _lost(i) > 0.0:
			made.append(i)
	return made


func _test_lemure() -> void:
	_bring("lemure", 2)
	var row: Array = [Vector2(2.0, 0.0), Vector2(5.0, 0.0), Vector2(7.6, 0.0), Vector2(9.8, 0.0)]
	await _attacks(WHO, [], 0.1, Vector2(2.0, 0.0))
	_check(_needles.size() == 1 and _volleys.is_empty() and _sounded == 0, "senza frutti: la scintilla di oggi, da Projectiles", [_needles.size(), _volleys.size()])
	await _attacks(WHO, ["pomodorosso"], 0.1, Vector2(2.0, 0.0))
	_dealt = _lost(0)
	_check(_dealt > 0.0 and _flying.active_count() == 0, "un nemico solo: lo prende una volta e finisce lì", _dealt)
	await _spark(["pomodorosso"], row)
	await _landed()
	_same(_hit_ones(), [0, 1, 2], "Pomodorosso: ne prende tre, saltando")
	_check([0, 1, 2].all(func(i: int) -> bool: return _horde._status[i] & Horde.STATUS_BURN != 0), "e bruciano tutti e tre")
	await _spark(["pomodorosso"], [Vector2(2.0, 0.0), Vector2(4.0, 0.0)])
	await _landed()
	var both: float = _lost(0) + _lost(1)
	_check(_near(both, _dealt * 3.0, _dealt * 0.6), "due nemici soli: tre colpi in tutto, mai di più", [both, _dealt])
	await _spark(["boomerancia"], row)
	await _landed()
	_check(_lost(0) > _dealt * 1.8 and _lost(1) > _dealt * 1.8 and _near(_lost(2), _dealt, _dealt * 0.2) and _lost(3) == 0.0, "Boomerancia: finiti i salti ripassa dagli stessi al contrario", [_lost(0), _lost(1), _lost(2), _lost(3)])
	await _spark(["boomerancia*"], row)
	await _landed()
	_check(_lost(0) > _dealt * 3.6, "matura: rifà tutto da capo", [_lost(0), _dealt])
	await _spark(["boomerancia"], [Vector2(2.0, 0.0)], 0.2)
	_check(_flying.active_count() == 1 and _first().road.now_leg == ShotRoad.Leg.HOME, "con un nemico solo torna subito", _flying.active_count())
	await _landed()
	await _spark(["doppianana"], [Vector2(2.0, 0.0), Vector2(4.0, 2.4), Vector2(4.0, -2.0)])
	await _landed()
	_same(_hit_ones(), [0, 1, 2], "Doppianana: dopo il primo le due scintille vanno da due nemici diversi")
	await _spark(["uvalanga"], row, 0.0)
	_squad._fruits.fire_shot(WHO, Vector2.ZERO, row[0])
	var most: int = 0
	_pips_seen.clear()
	for n: int in 120:
		await _steps(1)
		most = maxi(most, _split_count())
	_check(most == 3, "Uvalanga: si divide a ogni nemico toccato, tre volte", most)
	await _landed()
	await _spark(["orbitangerino"], [Vector2(2.0, 0.0), Vector2(5.0, 0.0)])
	await _landed()
	_check(_lost(0) > 0.0 and _lost(1) > 0.0, "Orbitangerino: gira, e da chi tocca salta sull'altro", [_lost(0), _lost(1)])
	await _test_arc(row)
	for names: Array in [["doppianana*"], ["uvalanga"], ["boomerancia"]]:
		await _spark(names, [Vector2(2.0, 0.0)], 0.1)
		_check(_squad._battery[WHO] == 1, "la batteria sale di una sola tacca ad attacco (%s)" % ", ".join(names), _squad._battery[WHO])
		await _landed()


# Quanti nemici ha già toccato la scintilla vera dividendosi: gli acini nascono a tre per volta.
func _split_count() -> int:
	var seen: Dictionary[int, bool] = {}
	for k: int in _flying.active_count():
		var one: FruitShots.Shot = _flying._shots[k]
		if one.volley.recipe.pips == 0:
			seen[one.volley.get_instance_id()] = true
	_pips_seen.merge(seen)
	return _pips_seen.size()


func _test_arc(row: Array) -> void:
	await _spark(["susinferno"], row, 0.4)
	_check(_flying.beams().is_lit(WHO) and _lost(0) > 0.0 and _lost(1) > 0.0 and _lost(2) > 0.0 and _lost(3) == 0.0, "Susinferno: un arco da lui al più vicino, e poi agli altri due", [_lost(0), _lost(1), _lost(2), _lost(3)])
	var line: PackedVector2Array = _flying.beams().lines(WHO)[0]
	_check(line[0].length() < 0.01 and line[-1].distance_to(row[2]) < 0.6, "finisce sul terzo", [line[0], line[-1]])
	_horde._pos[2] = Vector2(5.0, 3.0)
	await _keep(WHO, 0.4)
	line = _flying.beams().lines(WHO)[0]
	_check(line[-1].distance_to(_horde._pos[2]) < 0.8, "e lo segue se si sposta", [line[-1], _horde._pos[2]])
	_check(_squad._battery[WHO] >= 1 and _squad._battery[WHO] <= 2, "col raggio la batteria sale come con gli attacchi", _squad._battery[WHO])
	await _spark(["susinferno", "boomerancia"], row, 0.3)
	line = _flying.beams().lines(WHO)[0]
	_check(line[-1].length() < 0.01, "con Boomerancia l'arco si chiude su di lui", line[-1])
	await _spark(["susinferno", "orbitangerino"], row, 0.3)
	line = _flying.beams().lines(WHO)[0]
	_check(Array(line).all(func(p: Vector2) -> bool: return _near(p.length(), 2.0, 0.6)), "con Orbitangerino è un cerchio", line.size())


# --- Lumaca --------------------------------------------------------------------

# La lumaca cammina verso est per tanti secondi, a 4 unità al secondo; from = da dove.
func _crawl(names: Array, seconds: float, foe: Vector2, from: Vector2 = Vector2.ZERO) -> void:
	await _attacks(WHO, names, 0.0, foe)
	_clear_trails()
	_trails.clear()
	_squad._trail_anchor[WHO] = from
	for n: int in roundi(seconds * 60.0):
		_clock = n / 60.0
		var at: Vector2 = from + Vector2(4.0 * n / 60.0, 0.0)
		_owner_at(at)
		_squad._update_base_attack(WHO, _squad.monsters[WHO], at, 1.0 / 60.0)
		_squad._fruits.advance(1.0 / 60.0)
		await get_tree().process_frame


func _clear_trails() -> void:
	_combat._burns.clear()
	_combat._brambles.clear()
	_combat._trail_groups.clear()


# Aspetta i colpi in volo, coi rovi che restano a terra.
func _wait(seconds: float) -> void:
	await _steps(roundi(seconds * 60.0))


func _test_lumaca() -> void:
	var data: MonsterData = _bring("lumaca_felce", 2)
	var area: float = _stat(MonsterData.Stat.AREA)
	var quick: float = _stat(MonsterData.Stat.ATTACK_SPEED)
	var hurt: float = _squad._base_damage(WHO)
	var maxed: Array[int] = [0]
	_squad.trail_dropped.connect(func(a: Vector2, b: Vector2, width: float, attack: AttackInfo, sting: float, seconds: float) -> void:
		_trails.append({"a": a, "b": b, "size": width, "attack": attack, "sting": sting, "seconds": seconds}))
	_combat.brambles_maxed.connect(func(_source: int) -> void: maxed[0] += 1)
	var away: Vector2 = Vector2(0.0, 40.0)
	await _crawl([], 1.0, away)
	var usual: int = _trails.size()
	_check(usual >= 4 and _trails.all(func(one: Dictionary) -> bool: return _near(one.size, data.base_attack_width * area, 0.01) and _near(one.attack.damage, hurt, 0.01) and _near(one.sting, data.base_attack_interval / quick, 0.01) and one.attack.trace == null) and _volleys.is_empty(), "senza frutti: la scia di oggi", _trails)
	await _wait(2.6)
	var once: int = maxed[0]
	await _crawl(["doppianana"], 1.0, away)
	_check(_trails.size() == usual * 2 and _near(_trails[0].a.distance_to(_trails[1].a), 0.9, 0.01) and _combat._brambles.size() == usual * 2, "Doppianana: due scie affiancate, di rovi veri", [_trails.size(), usual])
	_same(_trails[1].attack.elite_multiplier, CONFIG.copy_elite_share, "la seconda agli élite fa un terzo")
	maxed[0] = 0
	await _wait(2.6)
	_check(maxed[0] == once and once > 0, "crescono tutte e due, e l'obiettivo conta lo stesso", [maxed[0], once])
	var grown: float = _combat._strip_brambles(WHO, Vector2(2.0, 0.0), 10.0)
	_check(_combat._brambles.is_empty() and grown > 0.0 and grown <= 1.0, "Unfurl le strappa tutte e due, e conta quanto sono cresciute in media", grown)
	await _crawl(["cocomerone"], 0.5, away)
	_check(_near(_trails[0].size, data.base_attack_width * area * 2.0, 0.01) and _near(_trails[0].attack.damage, hurt * 2.0, 0.01) and _near(_trails[0].sting, data.base_attack_interval * 1.5 / quick, 0.01), "Cocomerone: larga il doppio, danno doppio, punge più di rado", _trails[0])
	# I pezzi che strisciano via.
	for road: String in ["boomerancia", "orbitangerino"]:
		await _crawl([road], 1.0, Vector2(4.0, 1.5))
		_check(_trails.size() == usual and _volleys.size() >= 1, "%s: la scia resta, e un pezzo di rovo parte" % road, [_trails.size(), _volleys.size()])
		await _attacks(WHO, [road], 2.0, Vector2(2.0, 0.0), false)
		_check(_volleys.size() == ceili(2.0 * quick) and _near(_volleys[0].attack.damage, hurt * 2.5, 0.01), "anche da ferma, uno al secondo, e fa due volte e mezza una puntura", [_volleys.size(), quick, _volleys[0].attack.damage, hurt])
	await _attacks(WHO, ["boomerancia"], 1.0, away, false)
	_check(_volleys.is_empty(), "senza nessuno a tiro non parte niente", _volleys.size())
	# Chi ci sta sopra.
	var there: Vector2 = Vector2(1.6, 0.0)
	await _crawl(["uvalanga"], 1.0, there)
	var born: int = 0
	_pips_seen.clear()
	for n: int in 90:
		_split_count()
		await _steps(1)
	born = _pips_seen.size()
	_check(born >= 1 and born <= usual, "Uvalanga: ogni pezzo di scia che punge germoglia una volta sola", [born, usual])
	await _crawl(["pomodorosso"], 1.0, there)
	await _wait(0.5)
	_check(_horde._status[0] & Horde.STATUS_BURN != 0, "Pomodorosso: chi è punto brucia")
	_same(_combat._color_of(_combat._burns[0]), FIRE.color, "e i rovi hanno il colore del fuoco")
	await _crawl(["fichiodi"], 0.5, away)
	_check(_flying.nails().count() == 0, "Fichiodi: finché la scia c'è niente chiodi", _flying.nails().count())
	await _wait(data.base_trail_seconds)
	_check(_flying.nails().count() == _trails.size(), "quando sparisce resta un chiodo per pezzo", [_flying.nails().count(), _trails.size()])
	await _crawl(["susinferno"], 1.0, Vector2(3.0, 1.0))
	_check(_flying.beams().is_lit(WHO) and _trails.size() == usual and _lost(0) > 0.0, "Susinferno: il tralcio frusta, e la scia continua", [_flying.beams().is_lit(WHO), _trails.size(), _lost(0)])
	# Un frutto mangiato con la scia già a terra.
	await _crawl([], 0.6, away)
	var before: int = _combat._brambles.size()
	_squad.eat(WHO, _fruit("doppianana"))
	await _steps(5)
	_check(_combat._brambles.size() == before, "mangiata dopo, la scia che c'era resta com'era", [_combat._brambles.size(), before])
	_clear_trails()
