class_name HoopoeTest
extends GroupFiveLineTest
## L'upupa nella partita (docs/nuovo_sistema/gli_altri_mostri.md, il quinto gruppo, e firme.md): la
## Favilla, la cenere, Rekindle, Full Bloom coi suoi fiori, le tre passive e come evolve.
## Scena: scenes/tests/test_hoopoe.tscn. Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo dati, favilla, cenere, riaccendi, fiori, occhi, sangue, tutto, mira, cresce
##   --shots=<cartella> fotografa i momenti (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

const MY_GROUPS: PackedStringArray = ["dati", "favilla", "cenere", "riaccendi", "fiori", "occhi", "sangue", "tutto", "mira", "cresce"]
const MY_COUNT: int = 36
const LIGHT: String = "signatures/rekindle"
const BLOOM: String = "signatures/full_bloom"


func _file_name() -> String:
	return "upupa"


func _own_moves() -> PackedStringArray:
	return [LIGHT, BLOOM]


func _mate_moves() -> PackedStringArray:
	return [HIT]


func _groups() -> PackedStringArray:
	return MY_GROUPS


func _expected() -> int:
	return MY_COUNT


## Un mucchietto di cenere in at: ci cade uno che brucia.
func _ash_at(at: Vector2, burning: bool = true) -> void:
	var i: int = _place(at, 5.0)
	if burning:
		_ignite(i)
	_kill(i)
	await _frames(2)


func _test_favilla() -> void:
	await _calm()
	var i: int = _place(_at(SELF) + Vector2(3.0, 0.0))
	await _base()
	await _until(func() -> bool: return _horde._hp[i] < LIFE, 90)
	_check(_horde._hp[i] < LIFE and _marked_by(i, "fire"), "la favilla salta sul più vicino e lascia il segno di Fuoco", _horde._hp[i])
	await _photo("favilla")
	await _clear()


func _test_cenere() -> void:
	await _calm()
	var from: Vector2 = _at(SELF)
	await _ash_at(from + Vector2(3.0, 0.0))
	await _ash_at(from + Vector2(4.0, 1.0), false)
	await _frames(3)
	_check(_horde._ash.piles.size() == 1 and _held() == 1.0, "solo chi bruciava lascia la cenere", [_horde._ash.piles.size(), _held()])
	for k: int in 6:
		await _ash_at(from + Vector2(3.0, 1.0 + k))
	await _frames(3)
	_check(_horde._ash.piles.size() == 5 and _held() == 5.0, "allo stadio 1 ne restano al più cinque", _held())
	_check(_done(&"ASH_LEFT") == 7, "e tutti contano per crescere", _deeds)
	_check(_combat._count_things() >= 1, "la cenere è una cosa in campo", _combat._count_things())
	_check(_game.get_node("Hud").shown_gauge(SELF).begins_with("Cenere 5") and _wheel.tab_line(SELF).contains("cenere"), "si legge nella scheda e nella lista del Focus", [_game.get_node("Hud").shown_gauge(SELF), _wheel.tab_line(SELF)])
	_check(_squad._signs != null and _squad._signs.shown() == 5, "si vedono i mucchietti", _squad._signs.shown() if _squad._signs != null else -1)
	await _photo("cenere")
	await _frames(60 * 15 + 10)
	_check(_horde._ash.piles.is_empty() and _held() == 0.0, "dopo quindici secondi si perdono", _held())
	await _clear()


func _test_riaccendi() -> void:
	await _calm()
	await _ready_again(SELF)
	_check(_squad._gauges.refusal(SELF, _live(SELF, LIGHT), 0.0) != "", "senza cenere non parte", _squad._gauges.refusal(SELF, _live(SELF, LIGHT), 0.0))
	var from: Vector2 = _at(SELF)
	await _ash_at(from + Vector2(4.0, 0.0))
	await _ash_at(from + Vector2(-4.0, 2.0))
	await _ash_at(from + Vector2(4.8, 0.6))
	var twice: int = _place(from + Vector2(4.4, 0.3))
	var once: int = _place(from + Vector2(-4.0, 2.5))
	var away: int = _place(from + Vector2(0.0, 6.0))
	await _frames(3)
	await _launch(SELF, LIGHT, from, from)
	await _frames(3)
	await _photo("riaccendi")
	_check(_horde._hp[twice] < LIFE and _has(twice, Horde.STATUS_BURN) and _horde._hp[once] < LIFE and _horde._hp[away] == LIFE, "divampa ogni mucchietto, dovunque sia", [_horde._hp[twice], _horde._hp[once], _horde._hp[away]])
	_check(absf(_horde._hp[twice] - _horde._hp[once]) < 0.5, "chi sta su due ne prende uno solo", [LIFE - _horde._hp[twice], LIFE - _horde._hp[once]])
	_check(_horde._ash.piles.is_empty() and _held() == 0.0, "e la cenere è finita", _held())
	await _clear()


func _test_fiori() -> void:
	_squad.set_stage(SELF, 2)
	await _calm()
	await _ready_again(SELF)
	var from: Vector2 = _at(SELF)
	await _ash_at(from + Vector2(4.0, 0.0))
	await _ash_at(from + Vector2(-4.0, 4.0))
	await _ash_at(from + Vector2(-6.0, 4.0))
	var i: int = _place(from + Vector2(4.5, 0.0))
	await _frames(3)
	await _launch(SELF, BLOOM, from, from)
	await _frames(3)
	_check(_combat._blooms.blooms.size() == 3 and _held() == 0.0, "ogni mucchietto diventa un fiore", _combat._blooms.blooms.size())
	_check(_has(i, Horde.STATUS_WEAKENED) and _horde._hp[i] == LIFE, "chi ci sta vicino resta indebolito, senza danno", _horde._status[i])
	await _frames(20)
	await _photo("fiori")
	_check(_squad._scent.petals.size() == 3, "la squadra sa dove sono", _squad._scent.petals.size())
	# Il furetto è ferito: ci va da solo.
	var life: float = _health._life[FERRET_HERE]
	_health.on_monster_struck(FERRET_HERE, life * 0.4, null, true)
	var hurt: float = _health._life[FERRET_HERE]
	_stand(FERRET_HERE, from + Vector2(-2.0, 2.5))
	await _until(func() -> bool: return _combat._blooms.blooms.size() < 3, 200)
	await _frames(2)
	_check(_combat._blooms.blooms.size() == 2 and _health._life[FERRET_HERE] > hurt and _done(&"BLOOMS_PICKED") == 1, "un compagno ferito va a coglierne uno e si cura", [_combat._blooms.blooms.size(), hurt, _health._life[FERRET_HERE]])
	_health._set_life(FERRET_HERE, life)
	await _frames(60 * 10)
	_check(_combat._blooms.blooms.is_empty(), "dopo dieci secondi appassiscono", _combat._blooms.blooms.size())
	_squad.set_stage(SELF, 0)
	await _clear()


func _test_occhi() -> void:
	for on: bool in [true, false]:
		_give(SELF, "cenere_negli_occhi" if on else "")
		await _calm()
		var spot: Vector2 = _at(SELF) + Vector2(3.0, 0.0)
		await _ash_at(spot)
		await _frames(2)
		var i: int = _place(spot)
		await _frames(3)
		_check(_has(i, Horde.STATUS_CONFUSED) == on, "chi passa sulla cenere resta confuso" if on else "senza la passiva no", _horde._status[i])
		if on:
			var other: int = _place(spot)
			await _frames(3)
			_check(not _has(other, Horde.STATUS_CONFUSED), "uno solo per mucchietto", _horde._status[other])
		await _clear()
	_give(SELF, "")


func _test_sangue() -> void:
	_give(SELF, "sangue_caldo")
	await _calm()
	await _ready_again(SELF)
	await _ash_at(_at(SELF) + Vector2(3.0, 0.0))
	await _frames(2)
	_check(_squad._warm_told.is_empty(), "senza All-Out carico si paga")
	_squad.on_all_out_charge_changed(100.0, 100.0, 1.0)
	_check(_squad._warm_told == PackedInt32Array([SELF]) and _wheel._cost_of(_slot(SELF, LIGHT)) == 0.0 and _wheel._cost_of(_slot(FERRET_HERE, HIT)) > 0.0, "con l'All-Out carico la sua prima mossa è gratis", [_squad._warm_told, _wheel._cost_of(_slot(SELF, LIGHT))])
	await _open_focus()
	var before: float = _time.focus
	await _aim_at(SELF, LIGHT, _at(SELF))
	await _confirm()
	_check(_time.focus >= before - 0.5 and _squad._queue_slots.size() == 1, "e il Focus non cala", [before, _time.focus, _squad._queue_slots.size()])
	_check(_squad._warm_told.is_empty() and _wheel._cost_of(_slot(SELF, BLOOM)) > 0.0, "la seconda si paga", _wheel._cost_of(_slot(SELF, BLOOM)))
	_time._set_focus_active(false)
	await _frames(240)
	_squad.on_all_out_charge_changed(0.0, 100.0, 1.0)
	_give(SELF, "")
	await _clear()


func _test_tutto() -> void:
	_give(SELF, "tutto_fa_cenere")
	await _calm()
	await _ready_again(SELF)
	var from: Vector2 = _at(SELF)
	var wet: int = _place(from + Vector2(4.0, 0.0), 5.0)
	var water: AttackInfo = AttackInfo.new(0.0, null, false)
	water.slow_fraction = 0.3
	water.slow_seconds = 20.0
	_horde._apply_attack_states(wet, water)
	_kill(wet)
	await _frames(2)
	await _ash_at(from + Vector2(-4.0, 0.0), false)
	await _frames(3)
	_check(_horde._ash.piles.size() == 1, "lascia cenere chi aveva uno stato qualunque", _horde._ash.piles.size())
	var i: int = _place(from + Vector2(4.4, 0.0))
	await _launch(SELF, LIGHT, from, from)
	await _frames(3)
	_check(_has(i, Horde.STATUS_BURN) and _has(i, Horde.STATUS_SLOW), "e Rekindle rimette anche quello stato", _horde._status[i])
	_give(SELF, "")
	await _clear()


func _test_mira() -> void:
	await _calm()
	await _ready_again(SELF)
	var from: Vector2 = _at(SELF)
	for k: int in 3:
		await _ash_at(from + Vector2(-3.0 + 3.0 * k, 4.0))
	_place(from + Vector2(-3.0, 4.3))
	_place(from + Vector2(0.0, 4.3))
	_place(from + Vector2(0.0, -5.0))
	await _open_focus()
	await _aim_at(SELF, LIGHT, from)
	await _frames(10)
	_check(_aim._enemy_count == 2 and _aim._ash.size() == 3, "la mira segna chi sta sulla cenere", [_aim._enemy_count, _aim._ash.size()])
	await _photo("mira_riaccendi")
	await _press(&"focus")
	await _frames(240)
	await _clear()


func _test_cresce() -> void:
	var evolution: EvolutionSystem = _fresh_growth()
	await _calm()
	var before: int = evolution._progress[SELF]
	await _ash_at(_at(SELF) + Vector2(3.0, 0.0))
	await _frames(3)
	_check(evolution._progress[SELF] == before + 1, "ogni mucchietto conta per crescere", evolution._progress[SELF])
	evolution.process_mode = Node.PROCESS_MODE_DISABLED
	await _clear()
