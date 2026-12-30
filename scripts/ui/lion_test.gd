class_name LionTest
extends NewLineTest
## Il leone nella partita (docs/nuovo_sistema/gli_altri_mostri.md, il secondo gruppo, e
## firme.md): i semi, i denti di leone, la Folata, Make a Wish, Lion's Tooth, le tre passive e
## come evolve. Scena: scenes/tests/test_lion.tscn. Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo dati, criniera, folata, semi, prato, desiderio, denti, soffio, entrata, tre, mira o cresce
##   --shots=<cartella> fotografa i momenti (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

const LION_GROUPS: PackedStringArray = ["dati", "criniera", "folata", "semi", "prato", "desiderio", "denti", "soffio", "entrata", "tre", "mira", "cresce"]
const LION_EXPECTED: int = 59
const WISH: String = "signatures/make_a_wish"
const TOOTH: String = "signatures/lions_tooth"
const SHEAR: String = "air/wind_shear"
const VOLLEY: String = "nature/thorn_volley"
const DUST: String = "air/dust_devil"
const SPORES: String = "nature/spore_burst"

var _hurt_tamer: float = 0.0


func _file_name() -> String:
	return "leone"


func _own_moves() -> PackedStringArray:
	return [WISH, TOOTH, SHEAR, VOLLEY]


func _mate_moves() -> PackedStringArray:
	return [HIT, SHEAR, SPORES]


func _groups() -> PackedStringArray:
	return LION_GROUPS


func _expected() -> int:
	return LION_EXPECTED


func _center() -> Vector2:
	return _squad._tamer_pos


func _seeds() -> HordeSeeds:
	return _horde._sowing


func _seeded() -> int:
	return range(_horde._count).filter(func(i: int) -> bool: return _horde._hp[i] > 0.0 and _seeds().has(i)).size()


# In fila davanti al leone, a passi di step.
func _row(count: int, step: float = 1.2, from: float = 2.0) -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	for k: int in count:
		out.append(_place(_at(SELF) + Vector2(from + step * k, 0.0)))
	return out


func _blow_line() -> void:
	await _ready_again(SELF)
	await _launch(SELF, SHEAR, _at(SELF), _at(SELF) + Vector2(8.0, 0.0))
	await _frames(3)


func _tidy() -> void:
	await _clear()
	_seeds().clear()


# --- La criniera ---

func _test_criniera() -> void:
	_hold(0.0)
	await _frames(240)
	_check(absf(_held() - 2.0) < 0.1, "un seme ogni due secondi", _held())
	var most: Array = []
	for stage: int in 3:
		_squad.set_stage(SELF, stage)
		most.append(_squad._gauges.maximum(SELF))
	_check(most == [4.0, 10.0, 15.0], "4, 10 e 15 semi", most)
	_check(_game.get_node("Hud").shown_gauge(SELF).begins_with("Semi "), "si legge nella scheda", _game.get_node("Hud").shown_gauge(SELF))
	_squad.set_stage(SELF, 0)
	await _frames(20)


func _test_folata() -> void:
	_hold(3.0)
	var near: int = _place(_at(SELF) + Vector2(5.0, 0.0))
	var far: int = _place(_at(SELF) + Vector2(9.0, 0.0))
	await _base()
	await _photo("folata")
	_check(_horde._hp[near] < LIFE and _horde._hp[far] == LIFE and _marked_by(near, "air"), "un soffio sul più vicino, da lontano, col segno dell'Aria", [_horde._hp[near], _horde._hp[far]])
	_check(_seeded() == 0 and _held() >= 3.0, "non porta via semi", [_seeded(), _held()])
	await _tidy()


# --- I semi ---

func _test_semi() -> void:
	_hold(2.0)
	var row: PackedInt32Array = _row(3)
	await _blow_line()
	await _photo("semi")
	_check(_seeded() == 2 and _held() < 0.3, "una mossa d'Aria ne lascia uno a testa, finché ce n'è", [_seeded(), _held()])
	_hold(4.0)
	await _blow_line()
	_check(_seeded() == 3 and absf(_held() - 3.0) < 0.3, "chi ne ha già uno non ne prende un altro", [_seeded(), _held()])
	var before: float = _horde._hp[row[0]]
	await _frames(250)
	_check(_seeded() == 0 and _seeds().flowers.size() == 3, "dopo quattro secondi germogliano, e spunta un fiore a testa", [_seeded(), _seeds().flowers.size()])
	_check(_horde._hp[row[0]] < before and before - _horde._hp[row[0]] < 20.0, "e feriscono un po'", before - _horde._hp[row[0]])
	await _frames(30)
	await _photo("prato")
	await _tidy()
	# Una mossa di Natura no.
	_hold(4.0)
	_row(2)
	await _ready_again(SELF)
	await _launch(SELF, VOLLEY, _at(SELF), _at(SELF) + Vector2(8.0, 0.0))
	await _frames(20)
	_check(_seeded() == 0, "una mossa di Natura non semina", _seeded())
	await _tidy()
	_hold(4.0)
	row = _row(1)
	await _blow_line()
	_kill(row[0])
	await _frames(2)
	_check(_seeds().flowers.size() == 1, "se il nemico cade germoglia subito", _seeds().flowers.size())
	await _tidy()


# --- Il prato ---

func _sow(at: Vector2, blows: bool = true) -> void:
	_seeds()._grow(at, SELF, blows)
	_seeds().tell()


func _test_prato() -> void:
	_hold(0.0)
	var things: int = _combat._count_things()
	_sow(_center() + Vector2(4.0, 0.0))
	_sow(_center() + Vector2(4.0, 2.0))
	_check(_combat._count_things() == things + 1, "tutto il prato vale una cosa sola", _combat._count_things() - things)
	_place(_center() + Vector2(6.0, 0.5))
	_place(_center() + Vector2(6.0, 1.5))
	_place(_center() + Vector2(14.0, 0.0))
	await _frames(470)
	_check(_seeds().flowers.size() == 2 and _seeded() == 0, "il fiore resta otto secondi", _seeds().flowers.size())
	await _frames(14)
	await _photo("soffiano")
	_check(_seeds().flowers.is_empty() and _seeded() == 2, "poi soffia i semi sui vicini e sparisce", [_seeds().flowers.size(), _seeded()])
	await _frames(250)
	_check(_seeds().flowers.size() == 2 and not _seeds().flowers[0].blows, "i fiori nati da quei semi", _seeds().flowers.size())
	await _frames(490)
	_check(_seeds().flowers.is_empty() and _seeded() == 0, "non soffiano più", _seeded())
	for k: int in 26:
		_sow(_center() + Vector2(5.0, 0.1 * k))
	_check(_seeds().flowers.size() == 20, "al massimo venti", _seeds().flowers.size())
	await _tidy()
	_check(_combat._count_things() == things, "sparito il prato non conta più")


# --- Make a Wish ---

func _test_desiderio() -> void:
	_squad.set_stage(SELF, 1)
	await _frames(20)
	var tamer: Tamer = _game.get_node("Tamer")
	for held: float in [3.0, 10.0] as Array[float]:
		_hold(held)
		await _ready_again(SELF)
		_hold(held)
		tamer.hp = tamer.data.max_hp / 2
		var near: PackedInt32Array = PackedInt32Array()
		var far: PackedInt32Array = PackedInt32Array()
		for k: int in 4:
			near.append(_place(_center() + Vector2.from_angle(k * 1.5) * 3.0))
			far.append(_place(_center() + Vector2.from_angle(k * 1.5 + 0.4) * 9.0))
		await _launch(SELF, WISH, _center(), _center())
		await _frames(8)
		await _photo("desiderio_%d" % held)
		var taken: Array = range(_horde._count).filter(func(i: int) -> bool: return _seeds().has(i))
		# Apripista: la prima della raffica ne porta la metà in più (3 diventano 5).
		_check(taken.size() == (5 if held == 3.0 else 8) and Array(far).all(func(i: int) -> bool: return _seeds().has(i)), "%d semi, uno a testa, dai più lontani" % held, taken.size())
		_check(taken.all(func(i: int) -> bool: return _horde._status[i] & Horde.STATUS_CONFUSED != 0 and _horde._hp[i] == LIFE), "confusi, senza ferirli")
		_check(_held() < 0.3, "la criniera è vuota", _held())
		var share: float = float(tamer.hp) / tamer.data.max_hp - 0.5
		_check(absf(share - (0.1 if held == 10.0 else 0.0)) < 0.01, "a criniera piena il domatore recupera il 10%" if held == 10.0 else "a metà non cura", share)
		await _tidy()
	_hold(0.0)
	await _ready_again(SELF)
	_hold(0.0)
	_place(_center() + Vector2(4.0, 0.0))
	_squad.on_technique_confirmed(_slot(SELF, WISH), _center(), _center())
	await _frames(30)
	_check(_seeded() == 0 and _squad._queue_slots.is_empty() and _squad._cooldown_left[_slot(SELF, WISH)] <= 0.0, "senza semi non parte, e non va in ricarica")
	_squad.set_stage(SELF, 0)
	await _frames(20)
	await _tidy()


# --- Lion's Tooth ---

func _test_denti() -> void:
	_squad.set_stage(SELF, 2)
	await _frames(20)
	await _ready_again(SELF)
	_place(_center() + Vector2(4.0, 0.0))
	_squad.on_technique_confirmed(_slot(SELF, TOOTH), _center(), _center())
	await _frames(30)
	_check(_squad._cooldown_left[_slot(SELF, TOOTH)] <= 0.0 and _squad._queue_slots.is_empty(), "senza fiori non parte")
	await _tidy()
	var one: int = _place(_center() + Vector2(5.0, 0.0))
	var many: int = _place(_center() + Vector2(-5.0, 0.0))
	var none: int = _place(_center() + Vector2(0.0, 5.0))
	_sow(_horde._pos[one] + Vector2(0.7, 0.0))
	for k: int in 3:
		_sow(_horde._pos[many] + Vector2.from_angle(k * 2.0) * 0.9)
	await _frames(20)
	await _launch(SELF, TOOTH, _center(), _center())
	await _frames(6)
	# Il Detonatore scoppia un attimo dopo: i morsi si contano prima.
	var single: float = LIFE - _horde._hp[one]
	var bitten: float = LIFE - _horde._hp[many]
	await _photo("denti_1")
	await _frames(8)
	await _photo("denti_2")
	_check(single > 0.0 and absf(bitten / single - 3.0) < 0.05 and _horde._hp[none] == LIFE, "un morso per ogni fiore vicino", [single, bitten, LIFE - _horde._hp[none]])
	_check(_horde._status[one] & Horde.STATUS_WEAKENED != 0 and _horde._status[many] & Horde.STATUS_WEAKENED != 0, "e restano indeboliti")
	_check(_seeds().flowers.is_empty(), "poi i fiori non ci sono più", _seeds().flowers.size())
	await _tidy()
	await _ready_again(SELF)
	many = _place(_center() + Vector2(-5.0, 0.0))
	for k: int in 9:
		_sow(_horde._pos[many] + Vector2.from_angle(k * 0.7) * 0.9)
	await _launch(SELF, TOOTH, _center(), _center())
	await _frames(3)
	_check(absf((LIFE - _horde._hp[many]) / single - 5.0) < 0.05, "al massimo cinque morsi a testa", (LIFE - _horde._hp[many]) / single)
	_squad.set_stage(SELF, 0)
	await _frames(20)
	await _tidy()


# --- Le passive ---

func _test_soffio() -> void:
	for on: bool in [false, true]:
		for move: String in [SHEAR, SPORES] as Array[String]:
			_give(SELF, "basta_un_soffio" if on else "")
			await _ready_again(FERRET_HERE)
			var from: Vector2 = _at(FERRET_HERE)
			_sow(from + Vector2(2.0, 0.0))
			_place(from + Vector2(2.0, 2.6))
			_place(from + Vector2(2.0, -2.6))
			await _launch(FERRET_HERE, move, from, from + Vector2(4.0, 0.0))
			await _frames(4)
			var blew: bool = on and move == SHEAR
			_check((_seeded() == 2) == blew and _seeds().flowers.size() == 1, "l'Aria di un compagno fa soffiare i fiori che tocca, e restano" if blew else "senza la passiva no" if not on else "le spore no", [_seeded(), _seeds().flowers.size()])
			await _photo("soffio_%s" % on)
			await _tidy()
	_give(SELF, "")


func _test_entrata() -> void:
	_squad.set_stage(SELF, 1)
	# Il giocatore tiene Make a Wish al primo posto.
	var first: int = _squad._technique_owner.find(SELF)
	var before: TechniqueData = _squad._techniques[first].source_file()
	_squad._replace_slot(first, _file(WISH), true)
	for on: bool in [false, true]:
		_give(SELF, "entrata_di_scena" if on else "")
		_hold(1.0)
		await _ready_again(SELF)
		_hold(1.0)
		for k: int in 8:
			_place(_center() + Vector2.from_angle(k * 0.78) * 7.0)
		_squad._inborn.entered(SELF, _at(SELF))
		await _frames(50)
		await _photo("entrata_%s" % on)
		_check(_seeded() == (8 if on else 0), "entra e lancia la sua prima mossa come a criniera piena" if on else "senza la passiva no", _seeded())
		if on:
			_check(_held() >= 1.0 and _squad._cooldown_left[_slot(SELF, WISH)] <= 0.0, "gratis: né semi né ricarica", _held())
		await _tidy()
	_squad._replace_slot(first, before, false)
	_give(SELF, "")
	_squad.set_stage(SELF, 0)
	await _frames(20)


func _test_tre() -> void:
	for on: bool in [false, true]:
		_give(SELF, "collezionista" if on else "")
		var i: int = _place(_at(SELF) + Vector2(2.5, 0.0))
		await _ready_again(FERRET_HERE)
		_hold(0.0)
		# Dopo l'attesa, se no la bruciatura può finire prima del colpo.
		_ignite(i)
		_horde._status[i] |= Horde.STATUS_SLOW
		_horde._slow_left[i] = 6.0
		# Il furetto a volte gli finisce proprio sopra, e una linea lunga zero non colpisce.
		_horde._pos[i] = _at(FERRET_HERE) + Vector2(2.0, 0.0)
		_horde._write_look(i)
		await _launch(FERRET_HERE, SPORES, _at(FERRET_HERE), _horde._pos[i])
		await _frames(4)
		_check((_horde._state[i] == Horde.STATE_DOWNED) == on, "il terzo stato lo manda a terra" if on else "senza la passiva no", _horde._states_on(i))
		await _tidy()
	_give(SELF, "")


# --- La mira ---

func _test_mira() -> void:
	_squad.set_stage(SELF, 2)
	await _frames(20)
	await _ready_again(SELF)
	_hold(3.0)
	await _open_focus()
	for k: int in 5:
		_place(_center() + Vector2.from_angle(k * 1.2) * (3.0 + k))
	await _aim_at(SELF, WISH, _center())
	await _frames(6)
	_check(_says("5 colpiti"), "Make a Wish accende chi prenderà (da prima della raffica, la metà in più)", _aim.card_lines())
	await _photo("mira_desiderio")
	await _aim_at(SELF, TOOTH, _center())
	await _frames(6)
	_check(_says("Nessun dente di leone"), "Lion's Tooth dice perché non può", _aim.card_lines())
	_sow(_center() + Vector2(3.0, 0.5))
	_sow(_center() + Vector2(-12.0, 9.0))
	await _frames(6)
	_check(_says("1 colpito"), "e coi fiori accende i nemici che morderà", _aim.card_lines())
	await _photo("mira_denti")
	_time._set_focus_active(false)
	await _frames(240)
	await _tidy()
	_squad.set_stage(SELF, 0)
	_hold(0.0)
	await _frames(20)


# --- Come evolve e come impara ---

func _test_cresce() -> void:
	var evolution: EvolutionSystem = _game.get_node("EvolutionSystem")
	var moves: MovesSystem = _game.get_node("MovesSystem")
	evolution._progress[SELF] = 0
	evolution._pending.clear()
	evolution.process_mode = Node.PROCESS_MODE_INHERIT
	_hold(4.0)
	var sown: int = moves.goal_count(SELF, MoveEntry.Goal.SEEDS_SOWN)
	_row(3)
	await _blow_line()
	_check(evolution._progress[SELF] == 3, "ogni seminato conta per diventare Soffileo", evolution._progress[SELF])
	_check(moves.goal_count(SELF, MoveEntry.Goal.SEEDS_SOWN) == sown + 3, "e per Sproutlings", moves.goal_count(SELF, MoveEntry.Goal.SEEDS_SOWN) - sown)
	_squad.set_stage(SELF, 1)
	evolution._stage[SELF] = 1
	var before: int = evolution._progress[SELF]
	await _frames(250)
	_check(evolution._progress[SELF] - before == 3, "ogni fiore per Tarassaleone", evolution._progress[SELF] - before)
	evolution._stage[SELF] = 0
	evolution.process_mode = Node.PROCESS_MODE_DISABLED
	await _tidy()
	_hold(10.0)
	await _ready_again(SELF)
	_hold(10.0)
	for k: int in 9:
		_place(_center() + Vector2.from_angle(k * 0.69) * 6.0)
	await _launch(SELF, WISH, _center(), _center())
	await _frames(4)
	_check(moves.goal_count(SELF, MoveEntry.Goal.STRUCK_AT_ONCE) == 9, "presi con un Make a Wish, per Downdraft", moves.goal_count(SELF, MoveEntry.Goal.STRUCK_AT_ONCE))
	await _tidy()
	for stage: int in [0, 1, 2]:
		_squad.set_stage(SELF, stage)
		_place(_center() + Vector2(-7.0, -2.0))
		await _frames(150)
		await _photo("stadio_%d" % (stage + 1))
		_check(_squad._stage[SELF] == stage and _at(SELF).distance_to(_center()) < 16.0, "%s sta sul bordo" % _line.name_at(stage), _at(SELF).distance_to(_center()))
		await _tidy()
	_squad.set_stage(SELF, 0)
