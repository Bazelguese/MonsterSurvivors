class_name BatTest
extends NewLineTest
## Il pipistrello nella partita (docs/nuovo_sistema/gli_altri_mostri.md, il terzo gruppo, e
## firme.md): il Graffio, le prede che afferra e lascia, Talon Drop, Grim Visage, Shriek, le tre
## passive, la mira e come evolve. Scena: scenes/tests/test_bat.tscn.
## Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo dati, graffio, preda, regole, lancio, faccia, grido, merce, salta, grossa, mira, elementi o cresce
##   --shots=<cartella> fotografa i momenti (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

const BAT_GROUPS: PackedStringArray = ["dati", "graffio", "preda", "regole", "lancio", "faccia", "grido", "merce", "salta", "grossa", "mira", "elementi", "cresce"]
const BAT_EXPECTED: int = 72
const TALON: String = "signatures/talon_drop"
const VISAGE: String = "signatures/grim_visage"
const SCREAM: String = "body/shriek"

## Vero quando va a caccia da solo.
var _hunts: bool = false


func _file_name() -> String:
	return "pipistrello"


func _own_moves() -> PackedStringArray:
	return [TALON, VISAGE, SCREAM]


func _mate_moves() -> PackedStringArray:
	return [HIT]


func _groups() -> PackedStringArray:
	return BAT_GROUPS


func _expected() -> int:
	return BAT_EXPECTED


func _center() -> Vector2:
	return _squad._tamer_pos


func _prey() -> HordePrey:
	return _horde._prey


func _quiet() -> void:
	super._quiet()
	if not _hunts and _squad._hunt._wait.has(SELF):
		_squad._hunt._wait[SELF] = 1000.0


func _calm() -> void:
	_hunts = false
	_squad.prey_let_go.emit(SELF)
	_squad._held[SELF] = 0
	_squad._surface_left[SELF] = 0.0
	await _frames(3)
	await _clear()
	await _frames(40)


## Ne afferra uno subito, e aspetta che ce l'abbia.
func _catch() -> void:
	var before: float = _held()
	_hunts = true
	_squad._hunt._wait[SELF] = 0.0
	await _until(func() -> bool: return _held() > before, 180)
	_hunts = false
	await _frames(2)


## Riempie gli artigli di tanti nemici.
func _load(count: int, states: Callable = Callable()) -> void:
	for k: int in count:
		var i: int = _place(_center() + Vector2(1.6, 0.4 * k))
		if states.is_valid():
			states.call(i)
		await _catch()


# --- Il Graffio ---

func _test_graffio() -> void:
	for stage: int in [0, 2] as Array[int]:
		_squad.set_stage(SELF, stage)
		await _calm()
		var home: Vector2 = _at(SELF)
		var side: Vector2 = (home - _center()).normalized()
		var near: int = _place(home + side * 3.0)
		var tamer: int = _place(_center() - side * 1.5)
		_lets_base = true
		_squad._attack_timer[SELF] = 0.0
		await _until(func() -> bool: return _horde._hp[near] < LIFE, 90)
		await _photo("graffio_%d" % stage)
		_check(_horde._hp[near] < LIFE and _horde._hp[tamer] == LIFE, "stadio %d: piomba sul più vicino a lui, non al domatore" % (stage + 1), [_horde._hp[near], _horde._hp[tamer]])
		_check(_at(SELF).distance_to(_horde._pos[near]) < 1.6, "ci arriva addosso", _at(SELF).distance_to(_horde._pos[near]))
		_lets_base = false
		await _frames(50)
		_check(not _squad._charges.is_butting(SELF) and _squad._dashing[SELF] == 0, "e poi risale", _squad._dashing[SELF])
		_check(_marked_by(near, "metal") and _horde._status[near] & Horde.STATUS_ARMOR_BROKEN == 0, "lascia il segno di Metallo, non lo stato", _horde._mark[near])
		await _clear()
	_squad.set_stage(SELF, 0)
	await _calm()


# --- Le prede ---

func _test_preda() -> void:
	await _calm()
	var near: int = _place(_center() + Vector2(1.6, 0.0))
	_ignite(near)
	_horde._hp[near] = LIFE * 0.5
	_place(_center() + Vector2(5.0, 0.0))
	var kind: int = _horde._type[near]
	var burned: float = _horde._burn_left[near]
	await _catch()
	_check(_horde._count == 1 and _prey()._held.size() == 1 and _held() == 1.0, "afferra il più vicino al domatore, che esce dalla folla", [_horde._count, _prey()._held.size(), _held()])
	await _frames(30)
	await _photo("preda_tenuta")
	var slot: int = _prey()._held[0].slot
	_check(_horde._type[slot] == kind and absf(_horde._hp[slot] - LIFE * 0.5) < 1.0 and absf(_horde._burn_left[slot] - burned) < 0.6, "tiene la sua vita e i suoi stati, fermi", [_horde._hp[slot], _horde._burn_left[slot], burned])
	_check(_prey().shown()[0].distance_to(_at(SELF)) < 1.0 and _horde._multimesh.visible_instance_count == 2, "resta disegnato sotto i suoi artigli", [_prey().shown()[0].distance_to(_at(SELF)), _horde._multimesh.visible_instance_count])
	var blow: AttackInfo = AttackInfo.new(50.0, null, false)
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _at(SELF), _at(SELF), 1.0, blow)
	await _frames(2)
	_check(absf(_horde._hp[slot] - LIFE * 0.5) < 1.0, "nessuno la può colpire", _horde._hp[slot])
	_hunts = true
	_squad._hunt._wait[SELF] = 0.0
	await _frames(40)
	_hunts = false
	_check(_held() == 1.0 and _horde._count == 1, "allo stadio 1 ne tiene una sola", _held())
	await _until(func() -> bool: return _prey()._held.is_empty(), 60 * 11)
	var back: int = _horde._count - 1
	_check(_horde._count == 2 and _held() == 0.0, "dopo dieci secondi se ne libera", [_horde._count, _held()])
	_check(_horde._pos[back].distance_to(_center()) > 5.0 and _horde._state[back] == Horde.STATE_DOWNED, "lontano dal domatore, e resta steso", [_horde._pos[back].distance_to(_center()), _horde._state[back]])
	await _photo("preda_lasciata")
	await _clear()
	await _calm()


func _test_regole() -> void:
	for stage: int in 3:
		_squad.set_stage(SELF, stage)
		await _calm()
		await _load(stage + 1)
		_check(_held() == stage + 1.0 and _prey()._held.size() == stage + 1, "stadio %d: ne tiene %d" % [stage + 1, stage + 1], _held())
		await _frames(20)
		await _photo("prede_%d" % (stage + 1))
		await _clear()
	_check(_game.get_node("Hud").shown_gauge(SELF).begins_with("Prede") and _wheel.tab_line(SELF).contains("prede"), "si legge nella scheda e nella lista del Focus", [_game.get_node("Hud").shown_gauge(SELF), _wheel.tab_line(SELF)])
	await _calm()
	var elite: int = _elite(_center() + Vector2(1.6, 0.0))
	_horde._state[elite] = Horde.STATE_DOWNED
	_horde._down_left[elite] = 30.0
	_hunts = true
	_squad._hunt._wait[SELF] = 0.0
	await _frames(60)
	_check(_held() == 0.0 and _horde._count == 1, "un élite non lo prende, nemmeno a terra", _held())
	await _clear()
	await _calm()
	# Va a terra con una preda: la lascia lì.
	await _load(1)
	var held: int = _horde._count
	_health.on_monster_struck(SELF, 1.0e6, load("res://data/types/earth.tres"), true)
	await _frames(4)
	_check(_horde._count == held + 1 and _prey()._held.is_empty(), "se va a terra la lascia dov'è", [held, _horde._count])
	_health._revive(SELF, false)
	_health.on_squad_healed()
	await _frames(20)
	_squad.set_stage(SELF, 0)
	await _clear()
	await _calm()


# --- Talon Drop ---

func _test_lancio() -> void:
	_squad.set_stage(SELF, 2)
	var drops: PackedFloat32Array = []
	for count: int in [0, 1, 3] as Array[int]:
		await _calm()
		await _ready_again(SELF)
		await _load(count)
		var at: Vector2 = _at(SELF) + Vector2(5.0, 0.0)
		var i: int = _place(at)
		await _launch(SELF, TALON, at, at)
		await _until(func() -> bool: return _horde._hp[i] < LIFE, 120)
		await _frames(10)
		await _photo("talon_%d" % count)
		drops.append(LIFE - _horde._hp[i])
		_check(_held() == 0.0 and _horde._count == count + 1, "con %d prede: cadono tutte lì" % count, [_held(), _horde._count])
		_check(_horde._status[i] & Horde.STATUS_ARMOR_BROKEN != 0, "rompe l'armatura a chi sta sotto")
		if count > 0:
			var hurt: PackedFloat32Array = []
			for k: int in range(1, _horde._count):
				hurt.append((LIFE - _horde._hp[k]) / drops[-1])
				_check(_horde._pos[k].distance_to(at) < 2.4 and _horde._state[k] == Horde.STATE_DOWNED, "la preda è nell'area, stesa", [_horde._pos[k].distance_to(at), _horde._state[k]])
			_check(Array(hurt).all(func(share: float) -> bool: return share > 1.35 and share < 1.75), "e prende più di chi sta sotto", hurt)
		await _clear()
	_check(absf(drops[1] / drops[0] - 1.6) < 0.05 and absf(drops[2] / drops[0] - 2.8) < 0.08, "ogni preda aggiunge il 60% di danno", drops)
	_squad.set_stage(SELF, 0)
	await _calm()


# --- Grim Visage ---

func _test_faccia() -> void:
	_squad.set_stage(SELF, 2)
	var left: PackedFloat32Array = []
	for count: int in [0, 2] as Array[int]:
		await _calm()
		await _ready_again(SELF)
		await _load(count)
		_time.focus = 60.0
		var from: Vector2 = _at(SELF)
		var i: int = _place(from + Vector2(3.0, 0.0))
		var behind: int = _place(from - Vector2(3.0, 0.0))
		var killed: int = _horde._count
		await _launch(SELF, VISAGE, from, from + Vector2(5.0, 0.0))
		await _until(func() -> bool: return _horde._terror_left[i] > 0.0, 60)
		await _frames(3)
		await _photo("faccia_%d" % count)
		_check(_horde._terror_left[i] > 0.0 and _horde._status[i] & Horde.STATUS_CORRUPTED != 0 and _horde._hp[i] == LIFE, "chi la guarda scappa e resta corrotto, senza ferirsi", [_horde._terror_left[i], _horde._hp[i]])
		_check(_horde._terror_left[behind] <= 0.0, "chi è dietro no")
		left.append(_time.focus)
		_check(_held() == 0.0 and _prey()._held.is_empty() and killed == 2, "e le prede non ci sono più", [_held(), killed])
		await _clear()
	_check(absf(left[1] - left[0] - 16.0) < 1.0, "due prede divorate: 16 Focus in più", left)
	_squad.set_stage(SELF, 0)
	await _calm()


# --- Shriek ---

func _test_grido() -> void:
	_squad.set_stage(SELF, 1)
	await _calm()
	await _ready_again(SELF)
	var from: Vector2 = _at(SELF)
	var i: int = _place(from + Vector2(3.0, 1.0))
	var far: int = _place(from + Vector2(_live(SELF, SCREAM).radius + 3.0, 0.0))
	await _launch(SELF, SCREAM, from, from)
	await _until(func() -> bool: return _horde._status[i] & Horde.STATUS_STUN != 0, 60)
	await _frames(3)
	await _photo("grido")
	_check(_horde._status[i] & Horde.STATUS_STUN != 0 and _horde._hp[i] == LIFE and _horde._status[far] & Horde.STATUS_STUN == 0, "Shriek ferma chi ha attorno, senza ferirlo", [_horde._status[i], _horde._status[far], _horde._hp[i]])
	_squad.set_stage(SELF, 0)
	await _clear()
	await _calm()


# --- Merce avariata ---

func _test_merce() -> void:
	_squad.set_stage(SELF, 1)
	for given: bool in [true, false] as Array[bool]:
		_give(SELF, "merce_avariata" if given else "")
		await _calm()
		await _ready_again(SELF)
		await _load(1, func(i: int) -> void:
			_ignite(i, 2)
			_horde._apply_statuses(i, 0.4, 20.0, 0.0)
			_horde._write_look(i))
		var at: Vector2 = _at(SELF) + Vector2(5.0, 0.0)
		var under: int = _place(at + Vector2(0.8, 0.0))
		var out: int = _place(at + Vector2(4.0, 0.0))
		await _launch(SELF, TALON, at, at)
		await _until(func() -> bool: return _horde._hp[under] < LIFE, 120)
		await _frames(10)
		await _photo("merce_%s" % given)
		_check(_burning(under) == given and (_horde._status[under] & Horde.STATUS_SLOW != 0) == given, "Merce avariata: chi sta sotto si prende gli stati della preda" if given else "senza la passiva no", _horde._status[under])
		_check(not _burning(out), "chi è fuori dall'area no")
		await _clear()
	_give(SELF, "")
	_squad.set_stage(SELF, 0)
	await _calm()


# --- Salta su! ---

func _test_salta() -> void:
	var attacks: EliteAttacks = _game.get_node("EliteAttacks")
	_squad.set_stage(SELF, 1)
	for given: bool in [true, false, true] as Array[bool]:
		_give(SELF, "salta_su" if given else "")
		await _calm()
		_health.on_squad_healed()
		var elite: int = _elite(_center() + Vector2(9.0, 0.0))
		await _frames(8)
		var id: int = _horde._elite_id[elite]
		var life: float = _health._life[JELLY_HERE]
		var from: Vector2 = _at(JELLY_HERE)
		var state: Dictionary = attacks._elites[id]
		state["attack"] = 0
		state["technique"] = _file(HIT)
		state["dealt"] = 1.0
		state["shape"] = TechniqueData.Shape.CIRCLE
		state["a"] = PackedVector2Array([from])
		state["b"] = PackedVector2Array([from])
		state["size"] = 2.0
		state["left"] = 1.0
		var second: bool = given and attacks._hops.has(SELF) and attacks._hops[SELF].y > 0.0
		await _until(func() -> bool: return state["attack"] < 0 or state["left"] < 0.12, 120)
		await _photo("salta_%s" % given)
		var away: float = _at(JELLY_HERE).distance_to(from)
		await _frames(20)
		if second:
			_check(away < 1.0, "per venti secondi non lo rifà", away)
		elif given:
			_check(away > 1.5 and absf(_health._life[JELLY_HERE] - life) < 0.5, "Salta su!: lo porta fuori appena prima, e non si fa niente", [away, life, _health._life[JELLY_HERE]])
		else:
			_check(away < 1.0, "senza la passiva resta lì", away)
		await _clear()
		await _frames(60)
	_give(SELF, "")
	_squad.set_stage(SELF, 0)
	await _calm()


# --- Preda grossa ---

func _test_grossa() -> void:
	_squad.set_stage(SELF, 0)
	_give(SELF, "preda_grossa")
	await _calm()
	var up: int = _elite(_center() + Vector2(1.6, 0.0))
	_hunts = true
	_squad._hunt._wait[SELF] = 0.0
	await _frames(40)
	_check(_held() == 0.0, "in piedi non lo prende", _held())
	_horde._state[up] = Horde.STATE_DOWNED
	_horde._down_left[up] = 30.0
	_squad._hunt._wait[SELF] = 0.0
	await _until(func() -> bool: return _held() > 0.0, 120)
	_hunts = false
	await _frames(20)
	await _photo("grossa")
	_check(_held() == 3.0 and _horde._count == 1, "Preda grossa: a terra sì, e vale tre", _held())
	var bones: EliteBones = _game.get_node(^"EliteBones")
	var body: EliteBody = bones.body_of(_horde._elite_id[up])
	_check(body != null and body.visible and body.doing() == EliteBody.Doing.LIE and body.body.clip == StringName(body.body.data.roles["fall"]) and Vector2(body.global_position.x, body.global_position.z).distance_to(_horde._pos[up]) < 0.05, "anche il suo corpo di ossa, svenuto", body)
	_check(_horde._pos[up].distance_to(_at(SELF)) < 1.0 and _horde._state[up] == Horde.STATE_DOWNED, "va via con lui, steso", _horde._pos[up].distance_to(_at(SELF)))
	await _ready_again(SELF)
	var at: Vector2 = _at(SELF) + Vector2(5.0, 0.0)
	var i: int = _place(at)
	await _launch(SELF, TALON, at, at)
	await _until(func() -> bool: return _horde._hp[i] < LIFE, 120)
	await _frames(10)
	var strong: float = LIFE - _horde._hp[i]
	_check(_horde._pos[up].distance_to(at) < 2.0 and _horde._hp[up] < LIFE and _held() == 0.0, "e cade sull'orda", [_horde._pos[up].distance_to(at), _horde._hp[up]])
	await _photo("grossa_cade")
	await _clear()
	await _calm()
	await _ready_again(SELF)
	i = _place(at)
	await _launch(SELF, TALON, at, at)
	await _until(func() -> bool: return _horde._hp[i] < LIFE, 120)
	_check(absf(strong / (LIFE - _horde._hp[i]) - 2.8) < 0.08, "col danno di tre prede, anche allo stadio 1", strong / (LIFE - _horde._hp[i]))
	_give(SELF, "")
	await _clear()
	await _calm()


# --- La mira ---

func _test_mira() -> void:
	_squad.set_stage(SELF, 2)
	await _calm()
	await _ready_again(SELF)
	await _load(2)
	await _open_focus()
	var at: Vector2 = _at(SELF) + Vector2(5.0, 0.0)
	_place(at)
	await _aim_at(SELF, TALON, at)
	await _frames(20)
	_check(_says("Adesso") and _says("x2.2"), "Talon Drop dice quanto farebbe adesso", _aim.card_lines())
	await _photo("mira_talon")
	await _aim_at(SELF, VISAGE, at)
	await _frames(20)
	_check(_says("Ridà 16 Focus"), "Grim Visage dice quanto Focus ridarebbe", _aim.card_lines())
	await _photo("mira_faccia")
	_time._set_focus_active(false)
	await _frames(240)
	_squad.set_stage(SELF, 0)
	await _clear()
	await _calm()


func _test_elementi() -> void:
	for stage: int in 3:
		_squad.set_stage(SELF, stage)
		await _frames(10)
		_check(_line.elements(stage).size() == (2 if stage == 2 else 1), "stadio %d: %s" % [stage + 1, _line.element_words(stage)], _line.elements(stage).size())
		await _photo("stadio_%d" % (stage + 1))
	_squad.set_stage(SELF, 0)
	await _frames(10)


# --- Come evolve e come impara ---

func _test_cresce() -> void:
	var evolution: EvolutionSystem = _fresh_growth()
	var moves: MovesSystem = _game.get_node("MovesSystem")
	await _calm()
	var before: int = evolution._progress[SELF]
	var taken: int = moves.goal_count(SELF, MoveEntry.Goal.GAUGE_GAINED)
	await _load(1)
	_check(evolution._progress[SELF] == before + 1 and moves.goal_count(SELF, MoveEntry.Goal.GAUGE_GAINED) == taken + 1, "ogni preda conta per Aquilaccio, e per Bayonet Charge", [evolution._progress[SELF], moves.goal_count(SELF, MoveEntry.Goal.GAUGE_GAINED)])
	_squad.set_stage(SELF, 1)
	evolution._stage[SELF] = 1
	for count: int in [2, 1] as Array[int]:
		await _clear()
		await _calm()
		await _ready_again(SELF)
		await _load(count)
		before = evolution._progress[SELF]
		var at: Vector2 = _at(SELF) + Vector2(5.0, 0.0)
		await _launch(SELF, TALON, at, at)
		await _frames(60)
		_check(evolution._progress[SELF] == before + (1 if count == 2 else 0), "poi contano i Talon Drop con tutte le prede" if count == 2 else "con una su due no", [before, evolution._progress[SELF]])
	var scared: int = moves.goal_count(SELF, MoveEntry.Goal.ENEMIES_TERRIFIED)
	_horde.enemies_terrified.emit(3, SELF)
	_check(moves.goal_count(SELF, MoveEntry.Goal.ENEMIES_TERRIFIED) == scared + 3, "i terrorizzati contano per Shadow Brood")
	evolution._stage[SELF] = 0
	evolution.process_mode = Node.PROCESS_MODE_DISABLED
	_squad.set_stage(SELF, 0)
	await _clear()
	await _calm()

