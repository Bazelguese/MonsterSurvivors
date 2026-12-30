class_name NewLineTest
extends MixedMovesTest
## Quello che hanno in comune le prove delle linee nuove nella partita (scarabeo, barracuda,
## sfinge): la linea in prova è la prima della squadra vera, nell'arena, con furetto e medusa.
## Ogni prova dà la linea, i gruppi e quanti controlli si aspetta.

const HIT: String = "common/assalto"
const SELF: int = 0
const FERRET_HERE: int = 1
const JELLY_HERE: int = 2

var _lets_base: bool = false
var _line: MonsterData


## Il file della linea in prova, le mosse che le servono, i gruppi e i controlli attesi.
func _file_name() -> String:
	return ""


func _own_moves() -> PackedStringArray:
	return []


## Le mosse in più dei due compagni (furetto, medusa).
func _mate_moves() -> PackedStringArray:
	return []


func _enter_tree() -> void:
	_line = load("res://data/monsters/%s.tres" % _file_name())
	_game = GAME.instantiate()
	var roster: RosterData = ROSTER.duplicate()
	var monsters: Array[MonsterData] = [_line, ROSTER.monsters[0], ROSTER.monsters[1]]
	roster.monsters = monsters
	(_game.get_node("SquadSelect") as SquadSelect).roster = roster
	add_child(_game)


func _run() -> void:
	OS.add_logger(_errors)
	_squad = _game.get_node("Squad")
	_horde = _game.get_node("Horde")
	_combat = _game.get_node("CombatSystem")
	_tamer = _game.get_node("Tamer")
	_health = _game.get_node("MonsterHealth")
	_aim = _game.get_node("AimPreview")
	_wheel = _game.get_node("TechniqueWheel")
	_time = _game.get_node("TimeSystem")
	_squad.technique_launched.connect(func(slot: int, technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2) -> void: _launched.append([slot, technique, origin, a, b]))
	await _frames(5)
	for code: Key in [KEY_Z, KEY_1, KEY_2, KEY_3, KEY_ENTER, KEY_ENTER, KEY_ENTER] as Array[Key]:
		await _key(code)
	await _frames(10)
	_check(_squad.monsters.size() == 3 and _squad.monsters[SELF] == _line, "%s è in squadra" % _line.display_name, _squad.monsters.map(func(data: MonsterData) -> String: return data.display_name))
	_game.get_node("RunSystem").process_mode = Node.PROCESS_MODE_DISABLED
	for name: String in ["MonsterLevels", "MovesSystem", "ProgressionSystem"]:
		_horde.enemies_defeated_by.disconnect(_game.get_node(name).on_enemies_defeated_by)
	_horde.enemies_defeated.disconnect(_game.get_node("ProgressionSystem").on_enemies_defeated)
	for name: String in ["EvolutionSystem", "MovesSystem"]:
		_game.get_node(name).process_mode = Node.PROCESS_MODE_DISABLED
	_health.set_process(false)
	for monster: int in 3:
		for name: String in _own_moves() if monster == SELF else _mate_moves():
			if not _squad._has_move(monster, _file(name)):
				_squad._add_technique(monster, _file(name))
	_squad.techniques_changed.emit(_squad._techniques, _squad._technique_owners(), _squad._technique_owner)
	for monster: int in 3:
		_give(monster, "")
	await _clear()
	for group: String in _groups():
		if _only.is_empty() or _only.split(",").has(group):
			print("— %s" % group)
			await call("_test_%s" % group)
			for monster: int in 3:
				_give(monster, "")
	OS.remove_logger(_errors)
	_check(_errors.count == 0, "nessun errore di script", _errors.told())
	if _only.is_empty() and _checks != _expected():
		_failed += 1
		print("[NO] controlli fatti: %d, attesi: %d" % [_checks, _expected()])
	print("%s: %s (%d controlli, %d sbagliati)" % [_line.display_name, "tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


# --- I dati ---

func _test_dati() -> void:
	_check(ROSTER.monsters.has(_line) and _line.elements().size() == _element_count(), "è nel roster, con %d element%s" % [_element_count(), "o" if _element_count() == 1 else "i"], _line.elements().size())
	var kinds: Array = _horde.enemy_types.filter(func(kind: EnemyData) -> bool: return kind.monster == _line)
	_check(kinds.size() == 3 and kinds.filter(func(kind: EnemyData) -> bool: return kind.elite).size() == 1, "sta nella folla nei primi due stadi, e il terzo è un élite", kinds.size())
	for stage: StageData in _line.stages:
		for entry: MoveEntry in stage.signatures:
			var move: TechniqueData = entry.move
			_check(move.duel != null and move.character != null and move.trains >= 0 and move.skeletons != 0 and move.vfx_sheet != null and move.duel.hit_sheet != null or move.duel != null and not move.duel.strikes() and move.vfx_sheet != null, "%s: duello, carattere, statistica e disegni" % move.display_name, [move.duel, move.character, move.trains, move.skeletons, move.vfx_sheet, move.duel.hit_sheet])
			print("      %s" % TechniqueInfo.describe(move))
	_check((_line.base_attack_vfx_sheet != null or _line.base_attack_kind == MonsterData.BaseAttack.PROJECTILE) and _line.stages.all(func(stage: StageData) -> bool: return stage.rig != ""), "l'attacco base ha il suo disegno e i tre corpi hanno le ossa")
	_check(_line.passives.size() == 2 and _line.hidden_passive != null and (_line.gauge != null or not _has_gauge()), "due passive, quella nascosta, e la sua riserva")


# --- Aiuti ---

## Quasi tutte le linee nuove hanno una riserva; chi non ce l'ha lo dice qui.
func _has_gauge() -> bool:
	return true


## Quanti elementi ha: quasi tutte le linee nuove ne hanno due.
func _element_count() -> int:
	return 2


## Un attacco base della linea in prova, da sé.
func _base() -> void:
	_lets_base = true
	_squad._attack_timer[SELF] = 0.0
	await _until(func() -> bool: return _squad._attack_timer[SELF] > 0.2, 60)
	_lets_base = false
	await _frames(6)


func _quiet() -> void:
	for monster: int in _squad._attack_timer.size():
		if not (_lets_base and monster == SELF):
			_squad._attack_timer[monster] = 1000.0


func _hold(amount: float) -> void:
	_squad._gauges._put(SELF, amount)


func _held() -> float:
	return _squad._gauges.value(SELF)


func _burning(i: int) -> bool:
	return _horde._status[i] & Horde.STATUS_BURN != 0


# steps = quanto è già cresciuto il fuoco (0 = appena acceso).
func _ignite(i: int, steps: int = 0, source: int = FERRET_HERE) -> void:
	_horde._apply_burn(i, 0.01, 30.0, false)
	if steps > 0:
		_horde._apply_burn(i, 0.01, 30.0, true, steps)
	_horde._burn_source[i] = source
	_horde._write_look(i)


func _marked_by(i: int, element: String) -> bool:
	return _horde._mark[i] > 0 and 1 << (_horde._mark[i] - 1) == _horde._type_bit[load("res://data/types/%s.tres" % element)]


func _kill(i: int) -> void:
	var blow: AttackInfo = AttackInfo.new(1.0e6, null, false)
	blow.leaves_mark = false
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _horde._pos[i], _horde._pos[i], 0.1, blow)


func _elite(at: Vector2) -> int:
	_horde.on_elite_requested(_horde.enemy_types.filter(func(data: EnemyData) -> bool: return data.elite)[0])
	var i: int = _horde._count - 1
	_horde._pos[i] = at
	_horde._speed[i] = 0.0
	_horde._hp[i] = LIFE
	_horde._pin_left[i] = INF
	return i


func _give(monster: int, name: String) -> void:
	_squad._passives[monster] = load("res://data/passives/%s.tres" % name) if name != "" else null
	_squad._inborn.refresh()


func _says(words: String) -> bool:
	return _aim.card_lines().any(func(line: Array) -> bool: return str(line[0]).contains(words))


# L'evoluzione riaccesa e coi conti a zero: le altre parti della prova l'hanno già fatta avanzare, e se un
# mostro è già pronto a evolvere si aprirebbe la sua schermata nel mezzo.
func _fresh_growth() -> EvolutionSystem:
	var evolution: EvolutionSystem = _game.get_node("EvolutionSystem")
	evolution._pending.clear()
	evolution._progress.fill(0)
	evolution.process_mode = Node.PROCESS_MODE_INHERIT
	return evolution


# Lascia sul nemico i il segno di un elemento, come farebbe un compagno.
func _leave_mark(i: int, element: String) -> void:
	_horde._mark_from(i, _horde._type_index[load("res://data/types/%s.tres" % element)], AttackInfo.new())


# La riserva piena o vuota non cambia l'attacco base: per questa linea weight_damage dice quanto fa altro.
func _weightless() -> void:
	var before: float = _squad._gauges.value(SELF)
	_squad._gauges._values[SELF] = 0.0
	var empty: float = _squad._base_damage(SELF)
	_squad._gauges._values[SELF] = _squad._gauges.usual(SELF)
	_check(is_equal_approx(empty, _squad._base_damage(SELF)), "con la riserva piena l'attacco base resta quello", [empty, _squad._base_damage(SELF)])
	_squad._gauges._values[SELF] = before
