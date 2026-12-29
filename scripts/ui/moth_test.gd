class_name MothTest
extends MixedMovesTest
## La falena nella partita (docs/nuovo_sistema/primo-gruppo.md e firme.md): Occhiata,
## presagio, Doomlight, Harbinger, le tre passive e come evolve, con la squadra vera
## nell'arena. È la prima linea a due elementi.
## Scena: scenes/tests/test_moth.tscn. Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo dati, occhiata, malocchio, luce, araldo, contagioso, lesto, passaparola,
##                   mira, cresce o difesa
##   --shots=<cartella> fotografa i momenti (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

const MOTH_GROUPS: PackedStringArray = ["dati", "occhiata", "malocchio", "luce", "araldo", "contagioso", "lesto", "passaparola", "mira", "cresce", "difesa"]
const MOTH_EXPECTED: int = 44
const LIGHT: String = "signatures/doomlight"
const HERALD: String = "signatures/harbinger"
const EVIL: String = "body/evil_eye"
const HIT: String = "common/assalto"
const MOTH: int = 0
const FERRET_HERE: int = 1
const JELLY_HERE: int = 2

var _lets_base: bool = false
var _moth: MonsterData = load("res://data/monsters/falena.tres")


func _enter_tree() -> void:
	_game = GAME.instantiate()
	# La squadra coi tasti di sempre: falena, furetto e medusa.
	var roster: RosterData = ROSTER.duplicate()
	var monsters: Array[MonsterData] = [_moth, ROSTER.monsters[0], ROSTER.monsters[1]]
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
	_check(_squad.monsters.size() == 3 and _squad.monsters[MOTH] == _moth, "la falena è in squadra", _squad.monsters.map(func(data: MonsterData) -> String: return data.display_name))
	_game.get_node("RunSystem").process_mode = Node.PROCESS_MODE_DISABLED
	for name: String in ["MonsterLevels", "MovesSystem", "ProgressionSystem"]:
		_horde.enemies_defeated_by.disconnect(_game.get_node(name).on_enemies_defeated_by)
	_horde.enemies_defeated.disconnect(_game.get_node("ProgressionSystem").on_enemies_defeated)
	for name: String in ["EvolutionSystem", "MovesSystem"]:
		_game.get_node(name).process_mode = Node.PROCESS_MODE_DISABLED
	_health.set_process(false)
	for monster: int in 3:
		for name: String in [LIGHT, HERALD, EVIL, HIT, "common/stuzzica"] if monster == MOTH else [HIT]:
			if not _squad._has_move(monster, _file(name)):
				_squad._add_technique(monster, _file(name))
	_squad.techniques_changed.emit(_squad._techniques, _squad._technique_owners(), _squad._technique_owner)
	for monster: int in 3:
		_give(monster, "")
	await _clear()
	for group: String in MOTH_GROUPS:
		if _only.is_empty() or _only.split(",").has(group):
			print("— %s" % group)
			await call("_test_%s" % group)
			for monster: int in 3:
				_give(monster, "")
	OS.remove_logger(_errors)
	_check(_errors.count == 0, "nessun errore di script", _errors.told())
	if _only.is_empty() and _checks != MOTH_EXPECTED:
		_failed += 1
		print("[NO] controlli fatti: %d, attesi: %d" % [_checks, MOTH_EXPECTED])
	print("La falena: %s (%d controlli, %d sbagliati)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


# --- I dati ---

func _test_dati() -> void:
	_check(ROSTER.monsters.has(_moth) and _moth.elements().size() == 2, "è nel roster, con due elementi", _moth.elements().size())
	var kinds: Array = _horde.enemy_types.filter(func(kind: EnemyData) -> bool: return kind.monster == _moth)
	_check(kinds.size() == 3 and kinds.filter(func(kind: EnemyData) -> bool: return kind.elite).size() == 1, "sta nella folla nei primi due stadi, e il terzo è un élite", kinds.size())
	for name: String in [LIGHT, HERALD]:
		var move: TechniqueData = _file(name)
		_check(move.duel != null and move.character != null and move.trains >= 0 and move.vfx_sheet != null and move.duel.hit_sheet != null and not move.skeletons == 0, "%s: duello, carattere, statistica e disegni" % move.display_name, [move.duel, move.character, move.trains, move.vfx_sheet])
		print("      %s" % TechniqueInfo.describe(move))
	_check(_moth.base_attack_vfx_sheet != null and _moth.stages.all(func(stage: StageData) -> bool: return stage.rig != ""), "Occhiata ha il suo disegno e i tre corpi hanno le ossa")
	_check(_moth.passives.size() == 2 and _moth.hidden_passive != null, "due passive e quella nascosta")


# --- Occhiata ---

func _test_occhiata() -> void:
	var from: Vector2 = _at(MOTH)
	var ids: PackedInt32Array = [_place(from + Vector2(3.0, 0.0)), _place(from + Vector2(5.0, 1.0)), _place(from + Vector2(7.0, -1.0))]
	var far: int = _place(from + Vector2(40.0, 0.0))
	await _glance()
	_check(_omens(ids) == [1, 0, 0], "guarda il più vicino, e gli lascia un presagio", _omens(ids))
	_check(_horde._hp[ids[0]] < LIFE and _marked_by(ids[0], "corruption"), "lo ferisce e lascia il segno", [_horde._hp[ids[0]], _horde._mark[ids[0]]])
	await _photo("occhiata")
	await _glance()
	await _glance()
	_check(_omens(ids) == [1, 1, 1], "poi passa a chi non è stato ancora guardato", _omens(ids))
	for n: int in 9:
		await _glance()
	_check(_omens(ids) == [3, 3, 3] and _horde._omens.count[far] == 0, "al massimo tre a testa, e chi è lontano niente", [_omens(ids), _horde._omens.count[far]])
	var told: int = _aim._omened
	_check(told == 3, "la mira sa quanti ne hanno", told)
	await _frames(600)
	_check(_omens(ids) == [3, 3, 3], "non scadono", _omens(ids))
	await _photo("presagi")
	await _clear()
	var elite: int = _elite(from + Vector2(4.0, 0.0))
	for n: int in 8:
		await _glance()
	_check(_horde._omens.count[elite] == 5, "su un élite fino a cinque", _horde._omens.count[elite])
	await _clear()


# --- Evil Eye ---

func _test_malocchio() -> void:
	var from: Vector2 = _at(MOTH)
	var i: int = _place(from + Vector2(3.0, 0.0))
	await _launch(MOTH, EVIL, _horde._pos[i], _horde._pos[i])
	await _frames(20)
	_check(_horde._omens.count[i] == 1, "Evil Eye della falena lascia un presagio", _horde._omens.count[i])
	await _clear()


# --- Doomlight ---

func _test_luce() -> void:
	var from: Vector2 = _at(MOTH)
	var ids: PackedInt32Array = [_place(from + Vector2(3.0, 0.0)), _place(from + Vector2(-9.0, 14.0)), _place(from + Vector2(30.0, 4.0)), _place(from + Vector2(2.0, 1.5))]
	_omen(ids[0], 1)
	_omen(ids[1], 2)
	_omen(ids[2], 3)
	await _launch(MOTH, LIGHT, from, from)
	await _frames(4)
	await _photo("doomlight")
	await _frames(12)
	await _photo("doomlight_fuoco")
	_check(range(3).all(func(k: int) -> bool: return _burning(ids[k])), "brucia chi ha il presagio, anche fuori dallo schermo", range(4).map(func(k: int) -> bool: return _burning(ids[k])))
	_check(not _burning(ids[3]), "chi non ce l'ha no, anche se è vicino")
	var one: float = _horde._burn_dps[ids[0]]
	_check(_horde._burn_dps[ids[1]] > one * 1.3 and _horde._burn_dps[ids[2]] > _horde._burn_dps[ids[1]] * 1.1, "più presagi, più strati", range(3).map(func(k: int) -> float: return _horde._burn_dps[ids[k]]))
	_check(_omens(ids) == [0, 0, 0, 0], "i presagi si sono avverati: spesi", _omens(ids))
	_check(_marked_by(ids[0], "fire"), "e lascia il segno del Fuoco", _horde._mark[ids[0]])
	await _clear()
	# Il segno dell'Occhiata più Doomlight: Corruzione e Fuoco reagiscono.
	var i: int = _place(from + Vector2(4.0, 0.0))
	await _glance()
	var hp: float = _horde._hp[i]
	var seen: Array = []
	var note: Callable = func(reaction: ReactionData, _spots: PackedVector2Array, _links: PackedVector2Array, _source: int) -> void: seen.append(reaction.display_name)
	_horde.reactions_triggered.connect(note)
	await _launch(MOTH, LIGHT, from, from)
	await _frames(10)
	_horde.reactions_triggered.disconnect(note)
	_check(not seen.is_empty(), "sul segno dell'Occhiata fa anche la reazione", [hp, _horde._hp[i], seen.size()])
	await _clear()


# --- Harbinger ---

func _test_araldo() -> void:
	_squad.set_stage(MOTH, 2)
	await _frames(20)
	var live: TechniqueData = _live(MOTH, HERALD)
	var from: Vector2 = _at(MOTH)
	var i: int = _place(from + Vector2(5.0, 0.0))
	var behind: int = _place(from + Vector2(-4.0, 0.0))
	await _launch(MOTH, HERALD, from, from + Vector2(live.attack_range, 0.0))
	await _frames(40)
	await _photo("harbinger")
	_check(_horde._omens.count[i] == 1 and _horde._status[i] & Horde.STATUS_CORRUPTED != 0 and _horde._hp[i] == LIFE, "chi è nel cono prende un presagio ed è corrotto, senza ferirsi", [_horde._omens.count[i], _horde._status[i], _horde._hp[i]])
	_check(_horde._omens.count[behind] == 0, "chi è dietro no")
	var later: int = _place(from + Vector2(6.0, 1.0))
	await _frames(60)
	_check(_horde._omens.count[later] == 1 and _horde._omens.count[i] == 1, "anche chi ci entra dopo, e uno solo a testa", [_horde._omens.count[later], _horde._omens.count[i]])
	await _frames(int(live.duration * 60.0))
	var late: int = _place(from + Vector2(5.0, -1.0))
	await _frames(40)
	_check(_horde._omens.count[late] == 0, "dopo %.0f secondi è finito" % live.duration, _horde._omens.count[late])
	_squad.set_stage(MOTH, 0)
	await _clear()


# --- Le passive ---

func _test_contagioso() -> void:
	var from: Vector2 = _at(MOTH)
	for on: bool in [false, true]:
		_give(MOTH, "presagio_contagioso" if on else "")
		await _frames(2)
		var i: int = _place(from + Vector2(4.0, 0.0), 3.0)
		var near: int = _place(from + Vector2(6.0, 0.0))
		_omen(i, 2)
		_horde._omens._source[i] = MOTH
		_kill(i)
		await _frames(2)
		near = 0
		_check(_horde._count == 1 and _horde._omens.count[near] == (2 if on else 0), "chi cade col presagio lo passa al vicino" if on else "senza la passiva il presagio muore con lui", [_horde._count, _horde._omens.count[near]])
		await _clear()


func _test_lesto() -> void:
	var from: Vector2 = _at(MOTH)
	_place(from + Vector2(3.0, 0.0))
	_omen(_horde._count - 1, 1)
	for on: bool in [false, true]:
		_give(MOTH, "lesto" if on else "")
		await _frames(2)
		var normal: Array[TechniqueData] = [_live(FERRET_HERE, HIT), _live(JELLY_HERE, HIT)]
		var quick: int = LinkRules.quick_place(normal + ([_live(MOTH, HERALD)] as Array[TechniqueData]), PackedInt32Array([FERRET_HERE, JELLY_HERE, MOTH]), _squad._inborn.shining())
		_check(quick == (1 if on else 0), "con una sua mossa senza danno in coda c'è un posto in più" if on else "senza la passiva la coda è quella di sempre", quick)
	var hurting: int = LinkRules.quick_place([_live(MOTH, HIT)] as Array[TechniqueData], PackedInt32Array([MOTH]), _squad._inborn.shining())
	_check(hurting == 0, "una mossa che ferisce non lo dà", hurting)
	await _clear()


func _test_passaparola() -> void:
	var from: Vector2 = _at(MOTH)
	for on: bool in [false, true]:
		_give(MOTH, "passaparola" if on else "")
		await _frames(2)
		var i: int = _place(from + Vector2(4.0, 0.0))
		var near: int = _place(from + Vector2(6.0, 1.0))
		var far: int = _place(from + Vector2(16.0, 0.0))
		await _launch(JELLY_HERE, HIT, _horde._pos[i], _horde._pos[i])
		await _until(func() -> bool: return _marked_by(i, "water"))
		await _ready_again(MOTH)
		_omen(i, 1)
		await _launch(MOTH, LIGHT, from, from)
		await _frames(10)
		_check(_marked_by(near, "water") == on and _horde._mark[far] == 0, "il segno che consuma lo prendono i nemici vicini" if on else "senza la passiva il segno finisce lì", [_horde._mark[near], _horde._mark[far]])
		await _clear()


# --- La mira ---

func _test_mira() -> void:
	await _open_focus()
	var from: Vector2 = _at(MOTH)
	var i: int = _place(from + Vector2(5.0, 0.0))
	await _aim_at(MOTH, LIGHT, from + Vector2(3.0, 0.0))
	await _frames(3)
	_check(_says("Nessuno ha il presagio"), "senza presagi la mira lo dice", _aim.card_lines())
	await _photo("mira_vuota")
	await _confirm()
	_check(_squad._queue_slots.is_empty(), "e la mossa non parte, senza spendere Focus", _squad._queue_slots)
	_omen(i, 2)
	_horde._omens.tell()
	await _frames(5)
	_check(_says("1 prende fuoco"), "con un presagio dice quanti prendono fuoco", _aim.card_lines())
	await _photo("mira")
	await _confirm()
	_check(_squad._queue_slots.size() == 1, "e parte", _squad._queue_slots)
	_time._set_focus_active(false)
	await _until(func() -> bool: return _burning(i), 400)
	_check(_burning(i), "nella raffica brucia", _horde._status[i])
	await _frames(240)
	await _clear()


# --- Come evolve ---

func _test_cresce() -> void:
	var evolution: EvolutionSystem = _game.get_node("EvolutionSystem")
	evolution.process_mode = Node.PROCESS_MODE_INHERIT
	var next: StageData = _moth.stages[1]
	_check(next.evolution_feat == StageData.Feat.OMENS_PLACED and next.evolution_count == 100, "allo stadio 2 con cento presagi", [next.evolution_feat, next.evolution_count])
	var last: StageData = _moth.stages[2]
	_check(last.evolution_feat == StageData.Feat.ELITE_APPEARS and not next.can_carry and last.can_carry, "allo stadio 3 quando compare un élite; il bozzolo non porta nessuno", [last.evolution_feat, next.can_carry])
	evolution.process_mode = Node.PROCESS_MODE_DISABLED
	for stage: int in [1, 2]:
		_squad.set_stage(MOTH, stage)
		await _frames(30)
		await _photo("stadio_%d" % (stage + 1))
		_check(_squad._stage[MOTH] == stage, "diventa %s" % _moth.name_at(stage), _squad._stage[MOTH])
	var i: int = _place(_at(MOTH) + Vector2(4.0, 0.0))
	await _glance()
	_check(_horde._omens.count[i] == 1, "anche da adulta guarda", _horde._omens.count[i])
	await _clear()


# --- Due elementi in difesa ---

func _test_difesa() -> void:
	var chart: TypeChart = load("res://data/types/chart.tres")
	var bad: PackedStringArray = []
	var told: PackedStringArray = []
	var kind: int = _horde.enemy_types.find(_horde.enemy_types.filter(func(data: EnemyData) -> bool: return data.monster == _moth)[0])
	for path: String in ["fire", "water", "earth", "nature", "air", "lightning", "metal", "corruption"]:
		var type: TypeData = load("res://data/types/%s.tres" % path)
		var weak: bool = _horde._kind_weak_bits[kind] & _horde._type_bit[type] != 0
		var tough: bool = _horde._kind_resist_bits[kind] & _horde._type_bit[type] != 0
		if weak != chart.hits_weakness(type, _moth.elements()) or tough != chart.is_resisted(type, _moth.elements()) or (weak and tough):
			bad.append(path)
		told.append("%s %s" % [type.display_name, "debole" if weak else ("resiste" if tough else "normale")])
	print("      %s" % ", ".join(told))
	_check(bad.is_empty() and chart != null, "ogni elemento è una cosa sola: debole, resistente o normale", bad)
	await _clear()


# --- Aiuti ---

# Un attacco base della falena, da sé.
func _glance() -> void:
	_lets_base = true
	_squad._attack_timer[MOTH] = 0.0
	await _until(func() -> bool: return _squad._attack_timer[MOTH] > 0.2, 60)
	_lets_base = false
	await _frames(6)


func _quiet() -> void:
	for monster: int in _squad._attack_timer.size():
		if not (_lets_base and monster == MOTH):
			_squad._attack_timer[monster] = 1000.0


func _omens(ids: PackedInt32Array) -> Array:
	return Array(ids).map(func(i: int) -> int: return _horde._omens.count[i])


func _omen(i: int, count: int) -> void:
	_horde._omens._place(i, count, 5, MOTH)
	_horde._omens._placed = 0


func _burning(i: int) -> bool:
	return _horde._status[i] & Horde.STATUS_BURN != 0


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
