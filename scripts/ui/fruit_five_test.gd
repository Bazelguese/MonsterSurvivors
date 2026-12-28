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
	# Nella partita vera, col raggio acceso, sotto terra si sposta ancora.
	await _attacks(WHO, ["susinferno"], 0.0, there)
	_squad.process_mode = Node.PROCESS_MODE_INHERIT
	await _clear_all()
	var least: Vector2 = _at(WHO)
	var walked: float = 0.0
	for n: int in 8:
		_place(_at(WHO) + Vector2(2.0, 0.0))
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
