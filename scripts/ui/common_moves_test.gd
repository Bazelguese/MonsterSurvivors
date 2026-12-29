class_name CommonMovesTest
extends Node
## Le sette mosse comuni nella partita (docs/PIANO_NUOVO_SISTEMA.md, passo N6): Assalto,
## Stuzzica, Incoraggia, Lecca ferite, Riparo, Spallata e Buca, ognuna con la sua
## alterazione, lanciate dalla squadra vera nell'arena.
## Scena: scenes/tests/test_common_moves.tscn. Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo dati, assalto, stuzzica, incoraggia, lecca, riparo, spallata, buca, mira o legati
##   --shots=<cartella> fotografa ogni mossa mentre agisce (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

const GAME: PackedScene = preload("res://scenes/main.tscn")
const COMMON: CommonMovesData = preload("res://data/config/common_moves.tres")
const ROSTER: RosterData = preload("res://data/config/roster.tres")
const UPGRADES: MoveUpgradesConfig = preload("res://data/config/move_upgrades.tres")
const STATS: MonsterStatsConfig = preload("res://data/config/monster_stats_wide.tres")
const LINKS: LinksConfig = preload("res://data/config/links.tres")
const GROUPS: PackedStringArray = ["dati", "assalto", "stuzzica", "incoraggia", "lecca", "riparo", "spallata", "buca", "mira", "legati"]
var EXPECTED: int = 65 + ROSTER.monsters.size()
## Furetto (Fuoco), medusa (Acqua) e colibrì, che combatte da lontano. Z = tre mostri.
const START_KEYS: Array[Key] = [KEY_Z, KEY_1, KEY_2, KEY_5, KEY_ENTER, KEY_ENTER, KEY_ENTER]
const FERRET: int = 0
const JELLY: int = 1
const BIRD: int = 2
const LIFE: float = 100000.0

var _game: Node
var _squad: Squad
var _horde: Horde
var _combat: CombatSystem
var _tamer: Tamer
var _health: MonsterHealth
var _aim: AimPreview
var _wheel: TechniqueWheel
var _time: TimeSystem
var _checks: int = 0
var _failed: int = 0
var _only: String = ""
var _shots: String = ""
var _errors: ScriptErrors = ScriptErrors.new()
var _launched: Array = []  # [slot, mossa, da, a, b]


func _enter_tree() -> void:
	_game = GAME.instantiate()
	LinksTest.turn_off(_game)
	add_child(_game)


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
		elif arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		if not _shots.is_empty():
			RenderingServer.render_loop_enabled = false
		_run.call_deferred()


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
	for code: Key in START_KEYS:
		await _key(code)
	await _frames(10)
	# Niente ondate e niente attacchi base: qui contano solo le mosse.
	_game.get_node("RunSystem").process_mode = Node.PROCESS_MODE_DISABLED
	for name: String in ["MonsterLevels", "MovesSystem", "ProgressionSystem"]:  # niente esperienza: aprirebbe le schermate
		_horde.enemies_defeated_by.disconnect(_game.get_node(name).on_enemies_defeated_by)
	_horde.enemies_defeated.disconnect(_game.get_node("ProgressionSystem").on_enemies_defeated)
	_health.set_process(false)
	# Maiusc+F9 (debug): una mossa comune che nessuno ha, a chi ha un posto libero.
	var before: int = _commons_known()
	var press: InputEventKey = InputEventKey.new()
	press.physical_keycode = KEY_F9
	press.shift_pressed = true
	press.pressed = true
	Input.parse_input_event(press)
	await _frames(5)
	_check(_commons_known() == before + 1, "Maiusc+F9 insegna una mossa comune", [before, _commons_known()])
	# Con anche Ctrl: una a due scheletri.
	var mixed: int = _mixed_known()
	var both: InputEventKey = press.duplicate() as InputEventKey
	both.ctrl_pressed = true
	Input.parse_input_event(both)
	await _frames(5)
	_check(_mixed_known() == mixed + 1 and _commons_known() == before + 1, "Ctrl+Maiusc+F9 insegna una mossa a due scheletri", [mixed, _mixed_known()])
	for monster: int in 3:
		for name: String in ["assalto", "stuzzica", "incoraggia", "lecca_ferite", "riparo", "spallata", "buca"]:
			if not _squad._has_move(monster, _file(name)):
				_squad._add_technique(monster, _file(name))  # oltre i quattro posti: qui servono tutte
	_squad.techniques_changed.emit(_squad._techniques, _squad._technique_owners(), _squad._technique_owner)
	await _clear()
	for group: String in GROUPS:
		if _only.is_empty() or _only.split(",").has(group):
			print("— %s" % group)
			await call("_test_%s" % group)
	OS.remove_logger(_errors)
	_check(_errors.count == 0, "nessun errore di script", _errors.told())
	if _only.is_empty() and _checks != EXPECTED:
		_failed += 1
		print("[NO] controlli fatti: %d, attesi: %d" % [_checks, EXPECTED])
	print("Mosse comuni: %s (%d controlli, %d sbagliati)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


# Quante mosse comuni ci sono in campo.
func _commons_known() -> int:
	return _squad._technique_sources.filter(func(move: TechniqueData) -> bool: return COMMON.entries.any(func(entry: MoveEntry) -> bool: return entry.move == move)).size()


func _mixed_known() -> int:
	return _squad._technique_sources.filter(func(move: TechniqueData) -> bool: return move != null and move.is_mixed()).size()


# --- I dati ---

func _test_dati() -> void:
	_check(COMMON.entries.size() == 7, "le mosse comuni sono sette", COMMON.entries.size())
	for monster: MonsterData in ROSTER.monsters:
		var starts: Array[TechniqueData] = monster.start_move_choices()
		var at_3: Array[TechniqueData] = monster.later_common_moves(3)
		var at_6: Array[TechniqueData] = monster.later_common_moves(6)
		_check(starts.has(_file("assalto")) and starts.has(_file("stuzzica")) and _names(at_3) == ["Incoraggia", "Riparo", "Spallata"] and at_6.size() == 5 and at_6.has(_file("buca")) and at_6.has(_file("lecca_ferite")), "%s: due dall'inizio, tre al livello 3, due al 6" % monster.display_name, [_names(starts), _names(at_3), _names(at_6)])
	var bad: PackedStringArray = []
	for entry: MoveEntry in COMMON.entries:
		var move: TechniqueData = entry.move
		var options: Array[MoveAlterationData] = UPGRADES.alteration_options_for(move, {})
		if move.duel == null or move.duel.intervention == null and move.display_name == "Riparo" or move.character == null or move.trains < 0 or options.size() != 1 or move.move_kind != TechniqueData.MoveKind.COMMON:
			bad.append("%s (%d alterazioni)" % [move.display_name, options.size()])
		print("      %s: %s" % [move.display_name, TechniqueInfo.describe(move)])
	_check(bad.is_empty(), "ognuna ha duello, carattere, statistica che allena e la sua alterazione", bad)
	_check(_live(FERRET, "assalto").type == ROSTER.monsters[0].primary_type and _live(JELLY, "stuzzica").type == ROSTER.monsters[1].primary_type, "Assalto e Stuzzica prendono l'elemento di chi le usa")


# --- Assalto ---

func _test_assalto() -> void:
	var live: TechniqueData = _live(FERRET, "assalto")
	var home: Vector2 = _at(FERRET)
	var near: Vector2 = home + Vector2(3.0, 0.0)
	# Senza passive: "In formazione" di un compagno a volte colpisce un attimo prima, e il suo segno farebbe reazione.
	var born: Array[PassiveData] = _squad._passives.duplicate()
	_squad._passives.fill(null)
	_squad._inborn.refresh()
	var i: int = _place(near)
	var j: int = _place(near + Vector2(0.9, 0.0))
	await _launch(FERRET, "assalto", near, near)
	await _until(func() -> bool: return _horde._hp[i] < LIFE)
	await _photo("assalto_vicino")
	_check(LIFE - _horde._hp[i] >= live.damage - 0.5 and _horde._hp[j] == LIFE, "colpisce solo il più vicino al cursore (danno %.1f)" % live.damage, [LIFE - _horde._hp[i], LIFE - _horde._hp[j]])
	_check(_horde._mark[i] != 0 and _horde._status[i] & Horde.STATUS_BURN == 0 and _horde._knock[i] == Vector2.ZERO, "lascia il segno, non lo stato, e non spinge", [_horde._mark[i], _horde._status[i]])
	_squad._passives.assign(born)
	_squad._inborn.refresh()
	_check(live.effect == TechniqueData.Effect.LEAP_AND_BURN and _at(FERRET).distance_to(near) < 1.6, "il furetto gli corre addosso", _at(FERRET).distance_to(near))
	await _clear()
	_check(_at(FERRET).distance_to(home) < 1.0, "e poi torna al suo posto", _at(FERRET).distance_to(home))
	var bird: TechniqueData = _live(BIRD, "assalto")
	var from: Vector2 = _at(BIRD)
	var far: Vector2 = from + Vector2(5.0, 0.0)
	i = _place(far)
	await _launch(BIRD, "assalto", far, far)
	await _until(func() -> bool: return _horde._hp[i] < LIFE)
	await _photo("assalto_lontano")
	_check(bird.effect == TechniqueData.Effect.DAMAGE and _at(BIRD).distance_to(from) < 0.6 and _horde._hp[i] < LIFE, "il colibrì, che sta lontano, tira da dov'è", _at(BIRD).distance_to(from))
	await _clear()
	# Sua alterazione: se finisce il nemico, la ricarica che resta si dimezza.
	_alter(FERRET, "assalto")
	near = _at(FERRET) + Vector2(3.0, 0.0)
	i = _place(near)
	await _launch(FERRET, "assalto", near, near)
	await _until(func() -> bool: return _horde._hp[i] < LIFE)
	await _frames(2)
	var slot: int = _slot(FERRET, "assalto")
	var full: float = _squad._cooldown_left[slot]
	await _clear()
	near = _at(FERRET) + Vector2(3.0, 0.0)
	i = _place(near, 1.0)
	await _launch(FERRET, "assalto", near, near)
	await _until(func() -> bool: return _horde._count == 0)
	await _frames(2)
	var half: float = _squad._cooldown_left[slot]
	_check(half < full * 0.6 and half > full * 0.35, "alterazione: se lo finisce, la ricarica si dimezza (%.1f invece di %.1f)" % [half, full], [half, full])
	await _clear()


# --- Stuzzica ---

func _test_stuzzica() -> void:
	var at: Vector2 = _at(FERRET) + Vector2(4.0, 0.0)
	var ids: PackedInt32Array = [_place(at), _place(at + Vector2(0.0, 1.8)), _place(at + Vector2(0.0, 5.0))]
	await _launch(FERRET, "stuzzica", at, at)
	await _until(func() -> bool: return _horde._status[ids[0]] != 0)
	await _photo("stuzzica")
	_check(_horde._status[ids[0]] & Horde.STATUS_BURN != 0 and _horde._status[ids[1]] & Horde.STATUS_BURN != 0 and _horde._status[ids[2]] == 0, "il furetto lascia la bruciatura a tutti quelli nel cerchio", [_horde._status[ids[0]], _horde._status[ids[1]], _horde._status[ids[2]]])
	_check(_horde._mark[ids[0]] == 0, "niente segno", _horde._mark[ids[0]])
	var long_burn: float = _horde._burn_left[ids[0]]
	var usual: float = _live(FERRET, "stuzzica").type.state_seconds
	_check(long_burn > usual * 1.5, "dura più del solito (%.1f s invece di %.1f)" % [long_burn, usual])
	await _clear()
	at = _at(JELLY) + Vector2(4.0, 0.0)
	var i: int = _place(at)
	await _launch(JELLY, "stuzzica", at, at)
	await _until(func() -> bool: return _horde._status[i] != 0)
	_check(_horde._status[i] & Horde.STATUS_SLOW != 0 and _horde._hp[i] == LIFE, "in mano alla medusa rallenta, e non toglie vita", [_horde._status[i], _horde._hp[i]])
	await _clear()
	# Sua alterazione: chi cade con lo stato lo passa a un vicino.
	at = _at(JELLY) + Vector2(4.0, 0.0)
	for altered: bool in [false, true]:
		if altered:
			_alter(JELLY, "stuzzica")
		i = _place(at)
		await _launch(JELLY, "stuzzica", at, at)
		await _until(func() -> bool: return _horde._status[i] != 0)
		var beside: int = _place(at + Vector2(3.0, 0.0))
		_horde._hp[i] = 0.5
		var hit: AttackInfo = AttackInfo.new(10.0, null, false)
		hit.leaves_mark = false
		_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, at, at, 0.6, hit)
		await _frames(3)
		beside = _horde._count - 1 if _horde._count == 1 else beside
		var got: bool = _horde._status[beside] & Horde.STATUS_SLOW != 0
		if altered:
			_check(got, "alterazione: chi cade con lo stato lo passa al vicino", _horde._status[beside])
		else:
			_check(not got, "senza alterazione lo stato non passa")
		await _clear()


# --- Incoraggia ---

func _test_incoraggia() -> void:
	var before: float = _squad._stat_multiplier(JELLY, MonsterData.Stat.POWER)
	var own: float = _squad._stat_multiplier(FERRET, MonsterData.Stat.POWER)
	var far: float = _squad._stat_multiplier(BIRD, MonsterData.Stat.POWER)
	await _launch(FERRET, "incoraggia", _at(JELLY), _at(JELLY))
	await _frames(3)
	await _photo("incoraggia")
	var live: TechniqueData = _live(FERRET, "incoraggia")
	var after: float = _squad._stat_multiplier(JELLY, MonsterData.Stat.POWER)
	_check(_near(after / before, live.boost_multiplier, 0.02), "il compagno scelto fa più danno (x%.2f)" % live.boost_multiplier, after / before)
	_check(_near(_squad._stat_multiplier(FERRET, MonsterData.Stat.POWER), own, 0.001) and _near(_squad._stat_multiplier(BIRD, MonsterData.Stat.POWER), far, 0.001), "gli altri no, e nemmeno chi incoraggia")
	await _ready_again(FERRET)
	await _launch(FERRET, "incoraggia", _at(JELLY), _at(JELLY))
	await _frames(3)
	_check(_near(_squad._stat_multiplier(JELLY, MonsterData.Stat.POWER), after, 0.02), "due volte non si somma")
	await _frames(int(live.duration * 60.0) + 20)
	_check(_near(_squad._stat_multiplier(JELLY, MonsterData.Stat.POWER), before, 0.001), "finiti i secondi torna come prima")
	await _ready_again(FERRET)
	await _launch(FERRET, "incoraggia", _at(FERRET), _at(FERRET))
	_check(_launched.size() == 1 and (_launched[0][1] as TechniqueData).ally != FERRET, "puntando sé stesso va al compagno più vicino", _launched.size())
	_alter(FERRET, "incoraggia")
	await _clear()
	await _launch(FERRET, "incoraggia", _at(JELLY), _at(JELLY))
	await _frames(120)
	var left: float = _boost_left(JELLY)
	var kinds: Array[EnemyData] = [_horde.enemy_types[0]]
	_squad.on_enemies_defeated_by(PackedInt32Array([JELLY]), [null] as Array[TechniqueData], kinds, PackedByteArray([0]), PackedByteArray([0]), PackedVector2Array([Vector2.ZERO]))
	_check(_boost_left(JELLY) > left + 1.0, "alterazione: se il compagno batte un nemico la durata riparte (%.1f → %.1f)" % [left, _boost_left(JELLY)])
	await _clear()


# --- Lecca ferite ---

func _test_lecca() -> void:
	var live: TechniqueData = _live(JELLY, "lecca_ferite")
	_health._set_life(FERRET, _health.max_life_of(FERRET) * 0.3)
	await _launch(JELLY, "lecca_ferite", _at(FERRET), _at(FERRET))
	await _frames(3)
	await _photo("lecca")
	_check(_near(_health.life_of(FERRET) / _health.max_life_of(FERRET), 0.3 + live.heal_fraction, 0.02), "cura il mostro scelto (%d%%)" % roundi(live.heal_fraction * 100.0), _health.life_of(FERRET) / _health.max_life_of(FERRET))
	await _ready_again(JELLY)
	_health._set_life(JELLY, _health.max_life_of(JELLY) * 0.5)
	await _launch(JELLY, "lecca_ferite", _at(JELLY), _at(JELLY))
	await _frames(3)
	_check(_health.life_of(JELLY) > _health.max_life_of(JELLY) * 0.55, "e anche sé stesso", _health.life_of(JELLY) / _health.max_life_of(JELLY))
	await _ready_again(JELLY)
	_tamer.take_damage(_tamer.data.max_hp * 0.6)
	var hp: int = _tamer.hp
	await _launch(JELLY, "lecca_ferite", _tamer_at(), _tamer_at())
	await _frames(3)
	_check(_tamer.hp > hp + _tamer.data.max_hp * 0.2, "e il domatore", [hp, _tamer.hp])
	await _ready_again(JELLY)
	_knock_out(FERRET)
	await _frames(3)
	await _launch(JELLY, "lecca_ferite", _at(FERRET), _at(FERRET))
	await _frames(5)
	_check(not _health.is_down(FERRET) and not _squad._is_down(FERRET), "chi è a terra si rialza")
	_check(_near(_health.life_of(FERRET) / _health.max_life_of(FERRET), live.heal_fraction, 0.02), "con la vita della cura", _health.life_of(FERRET) / _health.max_life_of(FERRET))
	_alter(JELLY, "lecca_ferite")
	await _clear()
	var speed: float = _squad._stat_multiplier(FERRET, MonsterData.Stat.MOVE_SPEED)
	await _launch(JELLY, "lecca_ferite", _at(FERRET), _at(FERRET))
	await _frames(3)
	_check(_near(_squad._stat_multiplier(FERRET, MonsterData.Stat.MOVE_SPEED) / speed, 1.4, 0.05), "alterazione: chi è curato corre", _squad._stat_multiplier(FERRET, MonsterData.Stat.MOVE_SPEED) / speed)
	await _ready_again(JELLY)
	await _launch(JELLY, "lecca_ferite", _tamer_at(), _tamer_at())
	await _frames(3)
	_check(_tamer._haste > 0.3, "anche il domatore", _tamer._haste)
	await _clear()
	_health.on_squad_healed()


# --- Riparo ---

func _test_riparo() -> void:
	var live: TechniqueData = _live(FERRET, "riparo")
	var hit: float = _health.max_life_of(JELLY) * 0.12
	await _launch(FERRET, "riparo", _at(JELLY), _at(JELLY))
	await _frames(3)
	await _photo("riparo_mostro")
	_check(_near(_health.shield_of(JELLY) / _health.max_life_of(JELLY), live.shield_share, 0.02), "lo scudo del mostro vale il %d%% della sua vita" % roundi(live.shield_share * 100.0), _health.shield_of(JELLY) / _health.max_life_of(JELLY))
	var had: float = _health.life_of(JELLY)
	_health.on_monster_struck(JELLY, hit, null, true)
	_check(_health.life_of(JELLY) == had and _health.shield_of(JELLY) > 0.0, "assorbe il colpo", [had, _health.life_of(JELLY)])
	_health.on_monster_struck(JELLY, LIFE * 0.01, null, true)
	_check(_health.shield_of(JELLY) == 0.0 and _health.life_of(JELLY) < had, "poi si rompe, e il resto passa", _health.shield_of(JELLY))
	_health.on_squad_healed()
	await _ready_again(FERRET)
	await _launch(FERRET, "riparo", _at(FERRET), _at(FERRET))
	await _frames(3)
	_check(_health.shield_of(FERRET) > 0.0, "anche su sé stesso", _health.shield_of(FERRET))
	_health.advance(live.duration + 0.1)
	_check(_health.shield_of(FERRET) == 0.0, "finito il tempo sparisce")
	await _ready_again(FERRET)
	_tamer.on_heal_requested(1.0)
	await _launch(FERRET, "riparo", _tamer_at(), _tamer_at())
	await _frames(3)
	await _photo("riparo_domatore")
	var hp: int = _tamer.hp
	_tamer.take_damage(_tamer.data.max_hp * live.shield_share * 0.5)
	_check(_tamer.hp == hp, "sul domatore para i colpi", [hp, _tamer.hp])
	_tamer.take_damage(_tamer.data.max_hp * live.shield_share)
	_check(_tamer.hp < hp and _tamer.hp > hp - _tamer.data.max_hp * live.shield_share * 0.8, "finché basta: quello in più passa", [hp, _tamer.hp])
	await _frames(3)
	_tamer.on_heal_requested(1.0)
	_alter(FERRET, "riparo")
	await _clear()
	await _launch(FERRET, "riparo", _at(JELLY), _at(JELLY))
	await _frames(3)
	var from: Vector2 = _at(JELLY) + Vector2(1.5, 0.0)
	var i: int = _place(from, LIFE, true)
	_health.on_monster_struck(JELLY, LIFE * 0.01, null, true)
	await _frames(20)
	_check(_horde._pos[i].distance_to(from) > 1.0, "alterazione: rompendosi spinge via chi è vicino al mostro", _horde._pos[i].distance_to(from))
	await _clear()
	await _launch(FERRET, "riparo", _tamer_at(), _tamer_at())
	await _frames(3)
	from = _tamer_at() + Vector2(1.5, 0.0)
	i = _place(from, LIFE, true)
	_tamer.take_damage(_tamer.data.max_hp * 0.6)
	await _frames(20)
	_check(_horde._pos[i].distance_to(from) > 1.0, "e chi è vicino al domatore", _horde._pos[i].distance_to(from))
	_tamer.on_heal_requested(1.0)
	_health.on_squad_healed()
	await _clear()


# --- Spallata ---

func _test_spallata() -> void:
	var live: TechniqueData = _live(FERRET, "spallata")
	var home: Vector2 = _at(FERRET)
	var front: Vector2 = home + Vector2(2.5, 0.0)
	var back: Vector2 = home + Vector2(-2.5, 0.0)
	var i: int = _place(front, LIFE, true)
	var j: int = _place(back, LIFE, true)
	await _launch(FERRET, "spallata", home, home + Vector2(4.0, 0.0))
	var step: float = 0.0
	for n: int in 8:
		await _frames(1)
		step = maxf(step, _at(FERRET).x - home.x)
	await _photo("spallata")
	await _frames(30)
	var moved: float = _horde._pos[i].x - front.x
	_check(_near(moved, live.knockback_distance, 0.8), "spinge via chi ha davanti (%.1f)" % live.knockback_distance, moved)
	_check(_horde._pos[j].distance_to(back) < 0.3 and _horde._hp[i] == LIFE and _horde._status[i] == 0 and _horde._mark[i] == 0, "chi è dietro no; niente danno, stato o segno", [_horde._pos[j].distance_to(back), _horde._hp[i], _horde._status[i]])
	_check(step > 0.8, "il mostro avanza", step)
	await _clear()
	_alter(FERRET, "spallata")
	home = _at(FERRET)
	front = home + Vector2(3.5, 0.0)
	i = _place(front, LIFE, true)
	await _launch(FERRET, "spallata", home, home + Vector2(4.0, 0.0))
	await _frames(40)
	_check(_horde._pos[i].x < front.x - 0.8, "alterazione: tira verso di sé", _horde._pos[i].x - front.x)
	await _clear()


# --- Buca ---

func _test_buca() -> void:
	var live: TechniqueData = _live(BIRD, "buca")
	var at: Vector2 = _at(BIRD) + Vector2(4.0, 0.0)
	await _launch(BIRD, "buca", at, at)
	await _frames(20)
	await _photo("buca")
	_check(_combat._traps.size() == 1, "la buca resta a terra", _combat._traps.size())
	var i: int = _place(at + Vector2(0.2, 0.0))
	var j: int = _place(at + Vector2(1.3, 0.0))
	var k: int = _place(at + Vector2(4.0, 0.0))
	await _until(func() -> bool: return _horde._status[i] != 0)
	await _photo("buca_scatta")
	_check(_horde._status[i] & Horde.STATUS_STUN != 0 and _horde._status[j] & Horde.STATUS_STUN != 0 and _horde._status[k] == 0, "chi ci cade e i vicini restano fermi, gli altri no", [_horde._status[i], _horde._status[j], _horde._status[k]])
	_check(_near(_horde._stun_left[i], live.stun_seconds, 0.2) and _horde._hp[i] == LIFE, "per %.1f secondi, senza danno" % live.stun_seconds, [_horde._stun_left[i], _horde._hp[i]])
	await _frames(20)
	_check(_combat._traps.is_empty(), "e la buca sparisce", _combat._traps.size())
	await _clear()
	await _launch(BIRD, "buca", at, at)
	await _frames(20)
	await _ready_again(BIRD)
	await _launch(BIRD, "buca", at + Vector2(0.0, 2.0), at + Vector2(0.0, 2.0))
	await _frames(20)
	_check(_combat._traps.size() == 1, "una sola per mostro: la nuova toglie la vecchia", _combat._traps.size())
	await _ready_again(JELLY)
	await _launch(JELLY, "buca", at, at)
	await _frames(20)
	_check(_combat._traps.size() == 2, "un altro mostro ha la sua", _combat._traps.size())
	await _clear()
	_alter(BIRD, "buca")
	at = _at(BIRD) + Vector2(4.0, 0.0)
	await _launch(BIRD, "buca", at, at)
	await _frames(20)
	var times: int = 0
	i = _place(at)
	for n: int in 600:
		if _horde._status[i] & Horde.STATUS_STUN != 0:
			times += 1
			_horde._stun_left[i] = 0.001
			await _frames(4)
		await _frames(1)
	_check(times == 2 and _combat._traps.is_empty(), "alterazione: scatta due volte, poi basta", [times, _combat._traps.size()])
	await _clear()


# --- La mira sull'alleato ---

func _test_mira() -> void:
	_health.on_squad_healed()
	await _open_focus()
	await _aim_at(FERRET, "riparo", _at(JELLY))
	_check(_aim.aimed_ally() == JELLY, "Riparo puntato sulla medusa sceglie lei", _aim.aimed_ally())
	_check(_aim.card_lines().any(func(line: Array) -> bool: return str(line[0]).begins_with("Per ")), "e lo scrive", _aim.card_lines())
	await _photo("mira_alleato")
	await _point_at(_tamer_at())
	_check(_aim.aimed_ally() == TechniqueData.ALLY_TAMER, "spostandosi sul domatore sceglie lui", _aim.aimed_ally())
	await _confirm()
	_check(_squad._queue_slots.size() == 1, "confermata, va in coda", _squad._queue_slots)
	await _aim_at(FERRET, "incoraggia", _at(FERRET))
	_check(_aim.aimed_ally() != FERRET and _aim.aimed_ally() >= 0, "Incoraggia non sceglie mai sé stesso", _aim.aimed_ally())
	await _confirm()
	_launched.clear()
	_time._set_focus_active(false)
	await _until(func() -> bool: return _launched.size() == 2, 900)
	_check(_launched.size() == 2 and (_launched[0][1] as TechniqueData).ally == TechniqueData.ALLY_TAMER, "chiuso il Focus partono tutte e due", _launched.size())
	await _frames(240)
	# Senza compagni in piedi Incoraggia si rifiuta.
	_knock_out(JELLY)
	_knock_out(BIRD)
	await _ready_again(FERRET)
	await _open_focus()
	await _aim_at(FERRET, "incoraggia", _at(JELLY))
	await _confirm()
	_check(_aim.aimed_ally() == TechniqueData.ALLY_NONE and _squad._queue_slots.is_empty(), "coi compagni a terra Incoraggia non parte", [_aim.aimed_ally(), _squad._queue_slots])
	await _press(&"focus")
	await _press(&"focus")
	_time._set_focus_active(false)
	await _frames(60)
	_health.on_squad_healed()
	for monster: int in [JELLY, BIRD]:
		if _health.is_down(monster):
			_health._revive(monster, false, 1.0)
	await _clear()


# --- I colpi legati ---

func _test_legati() -> void:
	for name: String in ["assalto", "stuzzica", "spallata"]:
		_check(_file(name).strikes_at_launch(), "%s lega chi prende, anche senza danno" % _file(name).display_name)
	for name: String in ["incoraggia", "lecca_ferite", "riparo", "buca"]:
		_check(not _file(name).strikes_at_launch(), "%s non lega nessuno" % _file(name).display_name)


# --- Aiuti ---

func _file(name: String) -> TechniqueData:
	return load("res://data/moves/common/%s.tres" % name)


func _names(moves: Array[TechniqueData]) -> Array:
	var names: Array = moves.map(func(move: TechniqueData) -> String: return move.display_name)
	names.sort()
	return names


func _slot(monster: int, name: String) -> int:
	return _squad._slot_of(monster, _file(name))


func _live(monster: int, name: String) -> TechniqueData:
	return _squad._techniques[_slot(monster, name)]


func _alter(monster: int, name: String) -> void:
	_squad._apply_alteration(_slot(monster, name), UPGRADES.alteration_options_for(_file(name), {})[0])


func _at(monster: int) -> Vector2:
	return _squad._world_positions[monster]


func _tamer_at() -> Vector2:
	return Vector2(_tamer.global_position.x, _tamer.global_position.z)


func _boost_left(monster: int) -> float:
	for boost: Array in _squad._boosts:
		if boost[0] == monster:
			return boost[4]
	return 0.0


func _knock_out(monster: int) -> void:
	_health._drop_shield(monster)
	_health.on_monster_struck(monster, 1.0e9, null, true)


# Mette in coda la mossa come fa la mira, fuori dal Focus: parte subito.
func _launch(monster: int, name: String, a: Vector2, b: Vector2) -> void:
	_launched.clear()
	_squad.on_technique_confirmed(_slot(monster, name), a, b)
	await _until(func() -> bool: return not _launched.is_empty())
	if _launched.is_empty():
		_check(false, "%s parte" % name, [_time.sim_speed, _squad._queue_slots])


func _ready_again(monster: int) -> void:
	for slot: int in _squad._techniques.size():
		if _squad._technique_owner[slot] == monster:
			_squad._cooldown_left[slot] = 0.0
	_squad.technique_cooldowns_changed.emit(_squad._cooldown_left)
	await _frames(1)


# Un nemico in at, che non cammina (free = si può spingere). Dà il suo posto.
func _place(at: Vector2, hp: float = LIFE, free: bool = false) -> int:
	_horde.spawn(1, 0)
	var i: int = _horde._count - 1
	_horde._pos[i] = at
	_horde._knock[i] = Vector2.ZERO
	_horde._speed[i] = 0.0
	_horde._pin_left[i] = 0.0 if free else INF
	_horde._hp[i] = hp
	return i


func _clear() -> void:
	for trap: Array in _combat._traps:
		_combat.trap_removed.emit(trap[0])
	_combat._traps.clear()
	_squad._boosts.clear()
	for monster: int in 3:
		_squad._refresh_monster(monster)
	for i: int in _horde._count:
		_horde._pin_left[i] = 0.0
	var kill: AttackInfo = AttackInfo.new(1.0e9, null, false)
	kill.leaves_mark = false
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, Vector2.ZERO, Vector2.ZERO, 500.0, kill)
	await _until(func() -> bool: return _horde._count == 0, 60)
	await _frames(90)
	for monster: int in 3:
		await _ready_again(monster)


func _near(a: float, b: float, room: float) -> bool:
	return absf(a - b) <= room


func _check(ok: bool, what: String, detail: Variant = "") -> void:
	_checks += 1
	if not ok:
		_failed += 1
	print("[%s] %s%s" % ["ok" if ok else "NO", what, "" if ok else "  (%s)" % str(detail)])


func _frames(count: int) -> void:
	for n: int in count:
		_quiet()
		await get_tree().process_frame


func _until(done: Callable, limit: int = 240) -> void:
	for n: int in limit:
		if done.call():
			return
		await _frames(1)


# Niente attacchi base, e le schermate che si aprono da sole restano chiuse.
func _quiet() -> void:
	for monster: int in _squad._attack_timer.size():
		_squad._attack_timer[monster] = 1000.0


func _aim_at(monster: int, name: String, at: Vector2) -> void:
	_wheel._current = monster
	_wheel._choose_row((_wheel._monster_techniques[monster] as Array).find(_slot(monster, name)))
	await _frames(3)
	await _point_at(at)


func _point_at(at: Vector2) -> void:
	_aim._mouse_position = get_viewport().get_camera_3d().unproject_position(TerrainData.ground(_aim.terrain, at))
	await _frames(4)


func _confirm() -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = &"focus_confirm"
	event.pressed = true
	_aim._unhandled_input(event)
	await _frames(6)


func _open_focus() -> void:
	_time.focus = _time.config.focus_max
	_time.focus_amount_changed.emit(_time.focus, _time.config.focus_max)
	await _press(&"focus")
	await _frames(30)


func _press(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await get_tree().process_frame
		await get_tree().process_frame


func _photo(called: String) -> void:
	if _shots.is_empty():
		return
	RenderingServer.render_loop_enabled = true
	await _frames(3)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [_shots, called], 0.88)
	RenderingServer.render_loop_enabled = false
