class_name WormTest
extends NewLineTest
## Il lombrico nella partita (docs/nuovo_sistema/gli_altri_mostri.md, il secondo gruppo, e
## firme.md): gli anelli coi passi, la Scossetta, Buried Bolt, Glass Quake, Bodyguard, le tre
## passive e come evolve. Scena: scenes/tests/test_worm.tscn. Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo dati, anelli, scossetta, fulmini, terremoto, guardia, tremare, comune, straordinari, mira o cresce
##   --shots=<cartella> fotografa i momenti (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

const WORM_GROUPS: PackedStringArray = ["dati", "anelli", "scossetta", "fulmini", "terremoto", "guardia", "tremare", "comune", "straordinari", "mira", "cresce"]
const WORM_EXPECTED: int = 58
const BOLT: String = "signatures/buried_bolt"
const QUAKE: String = "signatures/glass_quake"
const GUARDING: String = "body/bodyguard"
const JUMP: String = "fire/flare"


func _file_name() -> String:
	return "lombrico"


func _own_moves() -> PackedStringArray:
	return [BOLT, QUAKE, GUARDING, "lightning/static_pulse"]


func _mate_moves() -> PackedStringArray:
	return [HIT]


func _groups() -> PackedStringArray:
	return WORM_GROUPS


func _expected() -> int:
	return WORM_EXPECTED


func _center() -> Vector2:
	return _squad._tamer_pos


# Come _launch, ma può anche non partire.
func _try(name: String) -> void:
	_launched.clear()
	_squad.on_technique_confirmed(_slot(SELF, name), _center(), _center())
	await _until(func() -> bool: return not _launched.is_empty(), 60)


func _charged(i: int) -> bool:
	return _horde._status[i] & Horde.STATUS_CHARGED != 0


# --- Gli anelli di vetro ---

func _test_anelli() -> void:
	_hold(0.0)
	await _frames(180)
	_check(_held() == 0.0, "da fermi non se ne accende nessuno", _held())
	_walk(Vector2.RIGHT, true)
	await _frames(125)
	_walk(Vector2.RIGHT, false)
	_check(_held() >= 0.9 and _held() < 1.3, "correndo due secondi se ne accende uno", _held())
	_check(_game.get_node("Hud").shown_gauge(SELF).begins_with("Anelli "), "si legge nella scheda", _game.get_node("Hud").shown_gauge(SELF))
	_hold(0.0)
	_squad._gauges.walked(24.0, true)
	_check(absf(_held() - 1.0) < 0.01, "in sella ci vuole il doppio della strada", _held())
	_squad._gauges.walked(500.0, false)
	_check(_held() == 2.0, "allo stadio 1 sono due", _held())
	for stage: int in [1, 2]:
		_squad.set_stage(SELF, stage)
		await _frames(4)
		_check(_squad._gauges.maximum(SELF) == [2.0, 5.0, 9.0][stage], "allo stadio %d sono %d" % [stage + 1, [2, 5, 9][stage]], _squad._gauges.maximum(SELF))
	_squad.set_stage(SELF, 0)
	await _frames(10)
	_hold(0.0)


func _walk(way: Vector2, on: bool) -> void:
	for action: StringName in [&"move_right"]:
		if on:
			Input.action_press(action)
		else:
			Input.action_release(action)


# --- La scossetta ---

func _test_scossetta() -> void:
	_hold(2.0)
	var from: Vector2 = _at(SELF)
	var near: int = _place(from + Vector2(1.6, 0.0))
	var far: int = _place(from + Vector2(-2.6, 1.0))
	await _base()
	await _photo("scossetta")
	_check(_horde._hp[near] < LIFE and _horde._hp[far] == LIFE and _marked_by(near, "lightning"), "sul più vicino a lui, e lascia il segno del Fulmine", [_horde._hp[near], _horde._hp[far]])
	_check(not _charged(near) and _held() == 2.0, "non lascia carichi e non spende anelli", _held())
	await _clear()


# --- Buried Bolt ---

func _test_fulmini() -> void:
	_squad.set_stage(SELF, 2)
	await _frames(20)
	for held: float in [0.0, 3.0, 9.0] as Array[float]:
		_hold(held)
		await _ready_again(SELF)
		var prey: PackedInt32Array = []
		for k: int in 6:
			prey.append(_place(_center() + Vector2.from_angle(k * 1.05) * (2.6 + 0.7 * k)))
		await _try(BOLT)
		await _frames(3)
		await _photo("fulmini_%d" % held)
		var struck: int = 0
		var in_order: bool = true
		for k: int in 6:
			struck += int(_horde._hp[prey[k]] < LIFE and _charged(prey[k]))
			in_order = in_order and (_horde._hp[prey[k]] < LIFE) == (k < held)
		if held == 0.0:
			_check(struck == 0 and _launched.is_empty(), "senza anelli non parte", [struck, _launched.size()])
		else:
			_check(struck == mini(int(held), 6) and in_order, "con %d anelli: uno a testa, dai più vicini al domatore, e restano carichi" % held, struck)
			_check(_held() < 0.3, "e li spende tutti", _held())
			var drop: float = LIFE - _horde._hp[prey[0]]
			_check(absf(drop - (LIFE - _horde._hp[prey[mini(int(held), 6) - 1]])) < 0.05, "tutti lo stesso danno, uno solo a testa", drop)
		await _frames(30)
		await _clear()
	# Troppo lontani dal domatore: non li prende.
	_hold(9.0)
	await _ready_again(SELF)
	var away: int = _place(_center() + Vector2(14.5, 0.0))
	await _launch(SELF, BOLT, _center(), _center())
	await _frames(3)
	_check(_horde._hp[away] == LIFE, "oltre la gittata no", _horde._hp[away])
	_squad.set_stage(SELF, 0)
	await _frames(20)
	await _clear()


# --- Glass Quake ---

func _test_terremoto() -> void:
	_squad.set_stage(SELF, 2)
	await _frames(40)
	var drops: PackedFloat32Array = []
	for held: float in [0.0, 9.0] as Array[float]:
		_hold(held)
		await _ready_again(SELF)
		var from: Vector2 = _at(SELF)
		var near: int = _place(from + Vector2(1.6, 0.0))
		var wide: int = _place(from + Vector2(0.0, 3.9))
		await _launch(SELF, QUAKE, from, from)
		await _frames(8)
		await _photo("terremoto_%d" % held)
		drops.append(LIFE - _horde._hp[near])
		_check(_horde._status[near] & Horde.STATUS_UNBALANCED != 0, "chi prende resta sbilanciato")
		_check((_horde._hp[wide] < LIFE) == (held > 0.0), "con tutti gli anelli arriva più lontano" if held > 0.0 else "senza anelli è piccolo", _horde._hp[wide])
		_check(absf(_held() - held) < 0.05, "gli anelli restano accesi", _held())
		await _frames(30)
		await _clear()
	_check(drops[1] > drops[0] * 1.6 and drops[1] < drops[0] * 1.9, "e fa più danno", drops)
	_squad.set_stage(SELF, 0)
	await _frames(20)


# --- Bodyguard ---

func _test_guardia() -> void:
	await _ready_again(SELF)
	var hits: PackedFloat32Array = []
	for on: bool in [false, true]:
		if on:
			await _launch(SELF, GUARDING, _center(), _center())
			await _frames(40)
			await _photo("guardia")
		var before: float = _tamer.hp
		_tamer.take_damage(10.0)
		hits.append(before - _tamer.hp)
		await _frames(2)
	_check(hits[0] > 0.0 and absf(hits[1] / hits[0] - 0.5) < 0.06, "il domatore prende metà del danno", hits)
	_place(_center() + Vector2(5.0, 0.0))
	await _frames(30)
	var gap: Vector2 = _at(SELF) - _center()
	_check(gap.length() < 1.3 and gap.x > 0.3, "sta addosso al domatore, dalla parte dei nemici", gap)
	_lets_base = true
	_squad._attack_timer[SELF] = 0.0
	await _frames(20)
	_check(_squad._attack_timer[SELF] <= 0.0, "e intanto non attacca", _squad._attack_timer[SELF])
	_lets_base = false
	await _frames(260)
	_check(not _squad._bodyguard.has(SELF), "dopo cinque secondi torna al suo posto", _squad._bodyguard)
	await _clear()


# --- Le passive ---

func _test_tremare() -> void:
	_squad.set_stage(SELF, 2)
	await _frames(20)
	for on: bool in [false, true]:
		_give(SELF, "sente_tremare" if on else "")
		_hold(0.0)
		_squad._inborn.open_burst()
		for k: int in 5:
			var i: int = _place(_at(SELF) + Vector2(1.5 + 0.3 * k, 1.0))
			_horde._lay_down(i)
			await _frames(3)
		_check(_held() == (3.0 if on else 0.0), "ogni nemico che va a terra vicino accende un anello, al più tre per raffica" if on else "senza la passiva no", _held())
		await _clear()
	_hold(0.0)
	_squad._inborn.open_burst()
	var far: int = _place(_at(SELF) + Vector2(9.0, 0.0))
	_horde._lay_down(far)
	await _frames(3)
	_check(_held() == 0.0, "chi cade lontano non conta", _held())
	_squad._leap_height[FERRET_HERE] = 1.0
	_squad._inborn.leaps(FERRET_HERE)
	_squad._hold_position[FERRET_HERE] = _at(SELF) + Vector2(2.0, 0.0)
	_squad._inborn.landed(FERRET_HERE)
	_squad._leap_height[FERRET_HERE] = 0.0
	_check(_held() == 1.0, "e conta un compagno che atterra da un salto", _held())
	_squad.set_stage(SELF, 0)
	await _frames(10)
	await _clear()


func _test_comune() -> void:
	for on: bool in [false, true]:
		_give(SELF, "mal_comune" if on else "")
		await _frames(2)
		for monster: int in 3:
			_health._set_life(monster, _health._max_life[monster])
		_health._set_life(FERRET_HERE, 20.0)
		_health._positions[FERRET_HERE] = _health._positions[SELF] + Vector2(2.0, 0.0)
		var own: float = _health._life[SELF]
		# Un colpo da 30: a lui ne ha 20.
		var one: float = MonsterStatsConfig.damage_to_monster(1.0, null, [] as Array[TypeData], _health._defense_cut[FERRET_HERE], _health.config.type_chart)
		_health.on_monster_struck(FERRET_HERE, 30.0 / one, null, true)
		await _frames(2)
		if on:
			_check(absf(_health._life[FERRET_HERE] - 5.0) < 0.1 and absf(own - _health._life[SELF] - 15.0) < 0.1, "un colpo mortale su un compagno: metà la prende lui, e resta in piedi", [_health._life[FERRET_HERE], own - _health._life[SELF]])
			_check(_health._share_wait.get(SELF, 0.0) > 19.0, "poi aspetta 20 secondi", _health._share_wait)
		else:
			_check(own == _health._life[SELF] and _health.is_down(FERRET_HERE), "senza la passiva va a terra", _health._life[SELF])
		if _health.is_down(FERRET_HERE):
			_health._down[FERRET_HERE] = 0
			_health.monster_revived.emit(FERRET_HERE, false)
			await _frames(5)
	await _clear()


func _test_straordinari() -> void:
	_squad.set_stage(SELF, 2)
	await _frames(20)
	_give(SELF, "straordinari")
	await _ready_again(SELF)
	_hold(9.0)
	_place(_center() + Vector2(3.0, 0.0))
	await _launch(SELF, BOLT, _center(), _center())
	await _frames(10)
	var slot: int = _slot(SELF, BOLT)
	_check(_squad._cooldown_left[slot] > 0.0 and _wheel._late_workers.has(SELF) and _wheel._technique_status(slot).contains("o subito"), "in ricarica, e la lista dice che si può usare lo stesso", _wheel._technique_status(slot))
	_hold(5.0)
	await _try(BOLT)
	await _frames(10)
	_check(_launched.size() == 1 and _held() < 0.3, "la usa in ricarica", [_launched.size(), _held()])
	var all: bool = true
	for k: int in _squad._techniques.size():
		if _squad._technique_owner[k] == SELF:
			all = all and _squad._cooldown_left[k] > _squad._techniques[k].cooldown * 0.8
	_check(all, "e ricominciano tutte", _squad._cooldown_left)
	_hold(5.0)
	await _try(BOLT)
	_check(_launched.is_empty(), "una volta sola, finché non sono tornate tutte", _launched.size())
	await _ready_again(SELF)
	await _frames(3)
	_check(_wheel._late_workers.has(SELF) and _squad._inborn._spent.is_empty(), "poi può farlo di nuovo", _squad._inborn._spent)
	_give(SELF, "")
	_squad.set_stage(SELF, 0)
	await _frames(20)
	await _clear()


# --- La mira ---

func _test_mira() -> void:
	_squad.set_stage(SELF, 2)
	await _frames(20)
	await _ready_again(SELF)
	_hold(3.0)
	await _open_focus()
	var prey: PackedInt32Array = []
	for k: int in 6:
		prey.append(_place(_center() + Vector2.from_angle(k * 1.05) * (2.6 + 0.7 * k)))
	await _aim_at(SELF, BOLT, _center())
	await _frames(6)
	var lit: Array = range(6).filter(func(k: int) -> bool: return _horde.aim_covers(prey[k]))
	_check(lit == [0, 1, 2], "la mira accende i tre più vicini al domatore", lit)
	_check(_says("3 colpiti"), "e la carta ne conta tre", _aim.card_lines())
	await _photo("mira_fulmini")
	await _aim_at(SELF, QUAKE, _center())
	await _frames(6)
	_check(_aim.drawn_move(_aim._chosen).radius > _live(SELF, QUAKE).radius * 1.2, "Glass Quake mostra l'area vera, con gli anelli che ha", _aim.drawn_move(_aim._chosen).radius)
	_check(_says("Adesso"), "e quanto farebbe", _aim.card_lines())
	await _photo("mira_terremoto")
	await _aim_at(SELF, GUARDING, _center())
	await _frames(4)
	_check(_horde._aim_picks == null, "le altre mosse tornano a mirare come sempre")
	await _photo("mira_guardia")
	_time._set_focus_active(false)
	await _frames(240)
	_squad.set_stage(SELF, 0)
	_hold(0.0)
	await _clear()


# --- Come evolve e come impara ---

func _test_cresce() -> void:
	var evolution: EvolutionSystem = _game.get_node("EvolutionSystem")
	var moves: MovesSystem = _game.get_node("MovesSystem")
	_hold(0.0)
	evolution._progress[SELF] = 0
	evolution._pending.clear()
	evolution.process_mode = Node.PROCESS_MODE_INHERIT
	var before: int = 0
	_squad._gauges.walked(25.0, false)
	await _frames(2)
	_check(evolution._progress[SELF] == before + 2, "ogni anello acceso conta per diventare Vetrolombro", [before, evolution._progress[SELF]])
	_squad.set_stage(SELF, 1)
	evolution._stage[SELF] = 1
	await _frames(20)
	before = evolution._progress[SELF]
	var whole: int = moves.goal_count(SELF, MoveEntry.Goal.GAUGE_SPENT_FULL)
	await _ready_again(SELF)
	_hold(5.0)
	for k: int in 3:
		_place(_center() + Vector2(2.0 + k, 1.0))
	await _launch(SELF, BOLT, _center(), _center())
	await _frames(10)
	_check(evolution._progress[SELF] == before + 3, "poi contano i nemici presi da Buried Bolt", [before, evolution._progress[SELF]])
	_check(moves.goal_count(SELF, MoveEntry.Goal.GAUGE_SPENT_FULL) == whole + 1, "e per Overclock, i Buried Bolt con tutti gli anelli", moves.goal_count(SELF, MoveEntry.Goal.GAUGE_SPENT_FULL))
	evolution._stage[SELF] = 0
	evolution.process_mode = Node.PROCESS_MODE_DISABLED
	await _clear()
	for stage: int in [1, 2]:
		_squad.set_stage(SELF, stage)
		await _frames(120)
		await _photo("stadio_%d" % (stage + 1))
		_check(_squad._stage[SELF] == stage and _at(SELF).distance_to(_center()) < 4.5, "diventa %s, e sta attorno al domatore" % _line.name_at(stage), _at(SELF).distance_to(_center()))
	_squad.set_stage(SELF, 0)
	await _clear()
