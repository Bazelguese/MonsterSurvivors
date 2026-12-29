class_name FrillTest
extends NewLineTest
## Il clamidosauro nella partita (docs/nuovo_sistema/gli_altri_mostri.md, il quarto gruppo, e
## firme.md): il Soffio, il collare, Frill Fright, Corona Dash, le tre passive e come evolve.
## Scena: scenes/tests/test_frill.tscn. Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo dati, soffio, collare, spavento, corona, porta, risveglio, camaleonte, mira, cresce
##   --shots=<cartella> fotografa i momenti (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

const MY_GROUPS: PackedStringArray = ["dati", "soffio", "collare", "spavento", "corona", "porta", "risveglio", "camaleonte", "mira", "cresce"]
const MY_COUNT: int = 53
const FRIGHT: String = "signatures/frill_fright"
const CORONA: String = "signatures/corona_dash"

var _deeds: Dictionary[StringName, int] = {}


func _file_name() -> String:
	return "clamidosauro"


func _own_moves() -> PackedStringArray:
	return [FRIGHT, CORONA, HIT]


func _mate_moves() -> PackedStringArray:
	return [HIT]


func _groups() -> PackedStringArray:
	return MY_GROUPS


func _expected() -> int:
	return MY_COUNT


func _calm() -> void:
	if not _squad.deed_done.is_connected(_note):
		_squad.deed_done.connect(_note)
		_horde.deed_done.connect(_note)
	_hold(0.0)
	_squad._held[SELF] = 0
	_squad._surface_left[SELF] = 0.0
	_squad._crowd.reset(SELF)
	await _frames(30)
	_deeds.clear()


func _note(deed: StringName, count: int, _monster: int) -> void:
	_deeds[deed] = _deeds.get(deed, 0) + count


func _done(deed: StringName) -> int:
	return _deeds.get(deed, 0)


func _power() -> float:
	return _squad._stat_multiplier(SELF, MonsterData.Stat.POWER)


func _crowd() -> SquadCrowd:
	return _squad._crowd


# --- Il Soffio e il collare ---

func _test_soffio() -> void:
	for open: bool in [false, true]:
		await _calm()
		var at: Vector2 = _at(SELF)
		if open:
			_crowd().open(SELF, 5.0)
		var front: int = _place(at + Vector2(2.0, 0.0), LIFE, true)
		var side: int = _place(at + Vector2.from_angle(deg_to_rad(42.0)) * 3.0)
		var start: Vector2 = _horde._pos[front]
		await _base()
		await _frames(25)
		await _photo("soffio_%s" % open)
		_check(_horde._hp[front] < LIFE and _marked_by(front, "air"), "il Soffio prende il più vicino e lascia il segno di Aria", _horde._hp[front])
		_check((_horde._hp[side] < LIFE) == open, "col collare aperto il cono è largo" if open else "col collare chiuso è stretto", _horde._hp[side])
		_check((_horde._pos[front].distance_to(start) > 0.8) == open, "e spinge" if open else "e non spinge", _horde._pos[front].distance_to(start))
		await _clear()
	await _calm()


func _test_collare() -> void:
	await _calm()
	var many: Array[int] = []
	for k: int in 7:
		many.append(_place(_at(SELF) + Vector2.from_angle(TAU * k / 9.0) * 2.0))
	_squad._held[SELF] = 1
	_squad._hold_position[SELF] = _at(SELF)
	await _frames(5)
	_squad._held[SELF] = 0
	await _frames(2)
	_check(not _crowd().is_open(SELF), "con sette nemici attorno resta chiuso", _held())
	many.append(_place(_at(SELF) + Vector2(1.6, 0.6)))
	many.append(_place(_at(SELF) + Vector2(1.6, -0.6)))
	await _frames(3)
	_check(_crowd().is_open(SELF) and _held() > 0.9, "con otto si apre da solo", _held())
	var planted: Vector2 = _at(SELF)
	await _photo("collare_aperto")
	await _frames(120)
	_check(_at(SELF).distance_to(planted) < 0.05, "e finché è aperto sta fermo", _at(SELF).distance_to(planted))
	_check(_game.get_node("Hud").shown_gauge(SELF).to_lower().contains("aperto"), "si legge nella scheda", _game.get_node("Hud").shown_gauge(SELF))
	await _frames(190)
	_check(not _crowd().is_open(SELF) and _held() < 0.1, "dopo cinque secondi si chiude", _held())
	for i: int in many:
		_horde._pos[i] = _at(SELF) + Vector2.from_angle(i) * 1.5
	await _frames(60)
	_check(not _crowd().is_open(SELF), "e per altri sei non si riapre")
	await _frames(60 * 5 + 20)
	for i: int in many:
		_horde._pos[i] = _at(SELF) + Vector2.from_angle(i) * 1.5
	await _frames(4)
	_check(_crowd().is_open(SELF), "poi sì")
	await _clear()
	await _calm()


# --- Frill Fright ---

func _test_spavento() -> void:
	await _calm()
	await _ready_again(SELF)
	var from: Vector2 = _at(SELF)
	var way: Vector2 = Vector2(0.0, -1.0)
	var ahead: int = _place(from + way * 2.5, LIFE, true)
	var behind: int = _place(from - way * 2.5)
	await _launch(SELF, FRIGHT, from, from + way * _live(SELF, FRIGHT).attack_range)
	await _frames(4)
	await _photo("spavento")
	_check(_horde._status[ahead] & Horde.STATUS_TERROR != 0 and _horde._hp[ahead] == LIFE and _horde._status[behind] & Horde.STATUS_TERROR == 0, "chi ha davanti scappa, senza danno", [_horde._status[ahead], _horde._status[behind]])
	_check(_horde._status[ahead] & Horde.STATUS_CONFUSED == 0, "lascia il segno di Aria, non il confuso", _horde._status[ahead])
	_check(_crowd().is_open(SELF) and _crowd().way_of(SELF).dot(way) > 0.99, "apre il collare da quella parte", _crowd().way_of(SELF))
	await _clear()
	var near_back: int = _place(from - way * 1.5)
	var front: int = _place(from + way * 3.0)
	await _base()
	_check(_horde._hp[near_back] == LIFE and _horde._hp[front] < LIFE, "e soffia lì, anche se il più vicino è dietro", [_horde._hp[near_back], _horde._hp[front]])
	await _frames(60 * 6)
	_check(_crowd().is_open(SELF), "resta aperto otto secondi", _crowd()._frills[SELF].open_left)
	await _frames(120)
	_check(not _crowd().is_open(SELF), "poi si chiude")
	await _clear()
	await _calm()


# --- Corona Dash ---

func _test_corona() -> void:
	_squad.set_stage(SELF, 2)
	for open: bool in [false, true]:
		await _calm()
		await _ready_again(SELF)
		if open:
			_crowd().open(SELF, 8.0)
		var reach: float = _live(SELF, CORONA).radius
		var inside: int = _place(_center() + Vector2(reach * 0.35, 0.0))
		var ring: int = _place(_center() + Vector2(0.0, reach * 0.92))
		var wide: int = _place(_center() - Vector2(0.0, reach * 1.4))
		await _launch(SELF, CORONA, _center(), _center())
		await _frames(30)
		await _photo("corona_%s" % open)
		_check(_horde._hp[inside] == LIFE and _horde._status[inside] & Horde.STATUS_BURN == 0, "dentro l'anello niente", _horde._status[inside])
		_check((_burning(ring) or open) and _burning(wide) == open, "col collare aperto è una volta e mezza più largo" if open else "sull'anello si accende", [_burning(ring), _burning(wide)])
		_check(not _crowd().is_open(SELF) and _held() < 0.1, "e il collare è chiuso", _held())
		var spots: PackedVector2Array = PackedVector2Array()
		for k: int in 6:
			spots.append(_at(SELF) - _center())
			await _frames(12)
		_check(spots[0].distance_to(spots[3]) > 1.0, "corre in cerchio attorno al domatore", spots)
		await _frames(60 * 5)
		_check(_combat._wards.is_empty(), "l'anello dura sei secondi", _combat._wards.size())
		await _clear()
	_squad.set_stage(SELF, 0)
	await _calm()


func _center() -> Vector2:
	return _squad._tamer_pos


# --- Le passive ---

func _test_porta() -> void:
	for on: bool in [true, false]:
		_give(SELF, "porta_in_giro" if on else "")
		await _calm()
		_crowd().open(SELF, 8.0)
		var at: Vector2 = _at(SELF)
		var front: int = _place(at + Vector2(2.0, 0.0), LIFE, true)
		var back: int = _place(at + Vector2(3.2, 0.1), LIFE, true)
		_ignite(front)
		await _base()
		_check(_burning(back) == on, "chi è spinto passa il fuoco a chi ha dietro" if on else "senza la passiva no", _horde._status[back])
		if on:
			_check(_horde._burn_left[back] < _horde._burn_left[front] * 0.6, "che lo tiene per metà del tempo", [_horde._burn_left[back], _horde._burn_left[front]])
			await _photo("porta")
		await _clear()
	_give(SELF, "")
	await _calm()


func _test_risveglio() -> void:
	for on: bool in [true, false]:
		_give(SELF, "risveglio_brusco" if on else "")
		await _calm()
		var scared: int = _place(_at(SELF) + Vector2(12.0, 0.0))
		var dazed: int = _place(_at(SELF) + Vector2(12.0, 2.0))
		var fright: AttackInfo = AttackInfo.new()
		fright.terror_seconds = 0.4
		_horde._apply_attack_states(scared, fright)
		_horde._apply_statuses(dazed, 0.0, 0.0, 0.4)
		await _frames(10)
		_check(_horde._status[scared] & Horde.STATUS_UNBALANCED == 0, "finché ha paura no")
		await _frames(25)
		var both: bool = _horde._status[scared] & Horde.STATUS_UNBALANCED != 0 and _horde._status[dazed] & Horde.STATUS_UNBALANCED != 0
		_check(both == on, "chi si riprende da paura e stordimento barcolla" if on else "senza la passiva no", [_horde._status[scared], _horde._status[dazed]])
		await _clear()
	_give(SELF, "")
	await _calm()


func _test_camaleonte() -> void:
	for on: bool in [true, false]:
		_give(SELF, "camaleonte" if on else "")
		await _calm()
		await _ready_again(SELF)
		await _ready_again(FERRET_HERE)
		var move: TechniqueData = _live(SELF, HIT)
		var own: TypeData = move.type
		var fire: TypeData = _live(FERRET_HERE, HIT).type
		_launched.clear()
		var types: Array[TypeData] = []
		var hear: Callable = func(slot: int, technique: TechniqueData, _o: Vector2, _a: Vector2, _b: Vector2) -> void:
			if _squad._technique_owner[slot] == SELF:
				types.append(technique.type)
		_squad.technique_launched.connect(hear)
		_squad._inborn.open_burst()
		_squad._burst_slots = PackedInt32Array([_slot(FERRET_HERE, HIT), _slot(SELF, HIT)])
		_squad._launch(_slot(FERRET_HERE, HIT), _at(FERRET_HERE), _at(FERRET_HERE) + Vector2(2.0, 0.0))
		_squad._hold_position[SELF] = _at(SELF)
		_squad._launch(_slot(SELF, HIT), _at(SELF), _at(SELF) + Vector2(2.0, 0.0))
		_squad.technique_launched.disconnect(hear)
		_check(types.size() == 1 and types[0] == (fire if on else own), "la sua mossa prende il Fuoco del furetto" if on else "senza la passiva resta la sua", types.map(func(type: TypeData) -> String: return type.display_name))
		_check(move.type == own, "poi torna del suo elemento", move.type.display_name)
		await _frames(60)
	_give(SELF, "")
	await _calm()


# --- La mira ---

func _test_mira() -> void:
	_squad.set_stage(SELF, 2)
	await _calm()
	await _ready_again(SELF)
	await _open_focus()
	await _aim_at(SELF, FRIGHT, _at(SELF) + Vector2(4.0, 0.0))
	await _frames(20)
	await _photo("mira_fright")
	await _aim_at(SELF, CORONA, _at(SELF))
	await _frames(20)
	_check(_aim._chosen == _slot(SELF, CORONA), "Corona Dash si mira attorno al domatore")
	await _photo("mira_corona")
	_time._set_focus_active(false)
	await _frames(240)
	_squad.set_stage(SELF, 0)
	await _calm()


func _test_cresce() -> void:
	await _calm()
	var at: Vector2 = _at(SELF)
	_crowd().open(SELF, 8.0, Vector2.RIGHT)
	for k: int in 5:
		_place(at + Vector2(2.0, -1.0 + 0.5 * k))
	await _frames(60 * 3 + 10)
	_check(_done(&"FRILL_SECONDS") == 3, "conta i secondi a collare aperto con cinque nemici davanti", _done(&"FRILL_SECONDS"))
	await _clear()
	await _frames(70)
	_check(_done(&"FRILL_SECONDS") == 3, "e senza nessuno davanti no", _done(&"FRILL_SECONDS"))
	_squad.set_stage(SELF, 2)
	await _calm()
	await _ready_again(SELF)
	for k: int in 4:
		_place(_center() + Vector2.from_angle(k) * _live(SELF, CORONA).radius * 0.9)
	await _launch(SELF, CORONA, _center(), _center())
	await _frames(30)
	_check(_done(&"RING_BURNED") == 4, "e i nemici accesi dall'anello, una volta l'uno", _done(&"RING_BURNED"))
	await _frames(60 * 6)
	await _clear()
	_squad.set_stage(SELF, 0)
	await _calm()
	# Chi prende il suo posto col patto non eredita il collare aperto né le corna a terra.
	_crowd().open(SELF, 8.0, Vector2.RIGHT)
	var left: SquadAntlers.Fallen = SquadAntlers.Fallen.new()
	left.owner = SELF
	_squad._antlers.fallen.append(left)
	_squad.replace_monster(SELF, _squad.monsters[SELF], 1, null)
	_check(not _crowd().is_open(SELF) and _squad._antlers.fallen.is_empty(), "chi prende il suo posto comincia a collare chiuso, senza corna a terra")
