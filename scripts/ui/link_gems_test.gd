class_name LinkGemsTest
extends LinksTest
## Prova del passo L5 dei colpi legati: le gemme e i prezzi, nella partita vera
## (scenes/tests/test_link_gems.tscn) con lo Stratega, quattro mostri in
## campo e due in riserva. Con -- --quit-at-end fa i controlli e si chiude; senza, si
## gioca come sempre coi colpi legati accesi.

const WILDFIRE: TechniqueData = preload("res://data/moves/fire/wildfire.tres")
const LAVA_FLOW: TechniqueData = preload("res://data/moves/fire/lava_flow.tres")
const WHIPLASH: TechniqueData = preload("res://data/moves/body/whiplash.tres")
const OVERCLOCK: TechniqueData = preload("res://data/moves/lightning/overclock.tres")
const RITORNO: ReactionData = preload("res://data/reactions/ritorno.tres")
## Stratega (X) con furetto, medusa, talpa e LEMURe (che ha la batteria).
const FOUR_KEYS: Array[Key] = [KEY_X, KEY_1, KEY_2, KEY_3, KEY_6, KEY_ENTER, KEY_ENTER, KEY_ENTER]
const LEMUR: int = 3
const GEM: Dictionary = MoveGemData.Id
## Quanti controlli deve fare: se uno script si rompe a metà gruppo, ne mancano.
const EXPECTED: int = 141

var _wheel: TechniqueWheel
var _cut_in: FocusCutIn
var _aim_card: AimPreview
var _reserve: ReserveSystem

## Segnali della Squadra e del Tempo, nell'ordine in cui sono arrivati.
var _heard: Array[Array] = []
## Per ogni lancio: mossa, ricarica appena partita, danno, danno al secondo.
var _numbers: Array[Dictionary] = []
var _damages: Array[Dictionary] = []
var _gems_seen: Array[MoveGemData] = []
## Quante volte la lista ha tolto la mira, e quante si è sentito il suono del rifiuto.
var _refused: int = 0


func _run() -> void:
	await _prepare(FOUR_KEYS)
	_wheel = _game.get_node("TechniqueWheel")
	_cut_in = _game.get_node("FocusCutIn")
	_aim_card = _game.get_node("AimPreview")
	_reserve = _game.get_node("Reserve")
	for k: int in 2:
		await _key(KEY_F8)
	_hurry()
	_time.config.focus_regen_per_second = 0.0
	# Quattro mosse possono costare più di 100: qui la barra ne tiene di più.
	_time.config.focus_max = 200.0
	_squad.technique_priced.connect(func(cost: float, free: bool, gifted: bool, no_repeat: bool) -> void: _heard.append(["priced", cost, free, gifted, no_repeat]))
	_squad.technique_queued.connect(func(repeat: int) -> void: _heard.append(["queued", repeat]))
	_squad.technique_queue_changed.connect(func(slots: PackedInt32Array) -> void: _heard.append(["queue", slots.size()]))
	_squad.technique_lost.connect(func(place: int) -> void: _heard.append(["lost", place]))
	_squad.technique_withdrawn.connect(func(place: int) -> void: _heard.append(["withdrawn", place]))
	_squad.technique_unqueued.connect(func() -> void: _heard.append(["unqueued"]))
	_time.queue_paid_changed.connect(func(paid: PackedFloat32Array) -> void: _heard.append(["paid", Array(paid)]))
	_squad.technique_gems_changed.connect(func(gems: Array[MoveGemData]) -> void: _gems_seen = gems)
	_squad.technique_launched.connect(_on_numbers)
	_wheel.aim_refused.connect(func() -> void: _refused += 1)
	_combat.area_damage_requested.connect(func(_s: TechniqueData.Shape, _a: Vector2, _b: Vector2, _z: float, attack: AttackInfo) -> void:
		if attack.technique != null:
			_damages.append({live = attack.technique, damage = attack.damage}))
	print("Colpi legati, le gemme e i prezzi")
	_check(_reserve.field().size() == 4 and _reserve.reserve().size() == 2, "quattro mostri in campo e due in riserva", [_reserve.field(), _reserve.reserve()])
	await _check_prices()
	await _check_repeats()
	await _check_relay()
	await _check_same_as_rules()
	await _check_signals()
	await _check_empty_bar()
	await _check_capacity()
	await _check_aiming()
	await _check_knocked_out()
	await _check_swaps()
	await _check_swap_preview()
	await _check_replaced_in_queue()
	await _check_presentation()
	await _check_recharge()
	await _check_recall()
	await _check_damage()
	await _check_shown_numbers()
	await _check_burst_gems()
	await _check_follow()
	await _check_footer()
	await _check_without_links()
	_finish("Colpi legati, le gemme", EXPECTED)


func _on_numbers(slot: int, live: TechniqueData, _origin: Vector2, _a: Vector2, _b: Vector2) -> void:
	_numbers.append({move = _squad._technique_sources[slot], left = _squad._cooldown_left[slot], damage = live.damage, dps = live.damage_per_second})


# --- Preparare --------------------------------------------------------------------

# Le mosse di partenza, senza gemme: tre al primo mostro, una agli altri.
func _team() -> void:
	_give(0, [FLARE, DOWNPOUR, POWDER_KEG])
	_give(1, [SKYBOLT])
	_give(2, [BALL])
	_give(3, [SIROCCO])


# Il posto della mossa fra quelle dei mostri in campo: chi è in riserva può
# avere la stessa.
func _slot(move: TechniqueData) -> int:
	for slot: int in _squad._technique_sources.size():
		if _squad._technique_sources[slot] == move and _squad._technique_owner[slot] < 4:
			return slot
	return -1


func _gem(move: TechniqueData, id: MoveGemData.Id) -> void:
	_squad.set_gem(_slot(move), _gem_file(id))


func _gem_file(id: MoveGemData.Id) -> MoveGemData:
	for gem: MoveGemData in CONFIG.gems:
		if gem.id == id:
			return gem
	return null


func _gem_on(move: TechniqueData) -> MoveGemData.Id:
	var gem: MoveGemData = _squad._technique_gems[_slot(move)] if _slot(move) < _squad._technique_gems.size() else null
	return gem.id if gem != null else GEM.NONE


# Il Focus aperto a coda vuota, tutto pronto, con tanto Focus.
func _open(focus: float = 100.0) -> void:
	await _until(func() -> bool: return not _time._burst_lock and _squad._queue_slots.is_empty())
	_squad._cooldown_left.fill(0.0)
	_squad.technique_cooldowns_changed.emit(_squad._cooldown_left)
	_squad._held.fill(0)
	_squad._dashing.fill(0)
	if not _time.focus_active:
		_time._set_focus_active(true)
	_focus(focus)
	_heard.clear()


func _focus(amount: float) -> void:
	_time.on_focus_granted(amount - _time.focus)


# Mette in coda queste mosse senza passare dalla lista (che guarda se il Focus
# basta: qui ce ne deve essere abbastanza). Risponde quanto si è pagata ognuna.
func _confirm(moves: Array) -> Array:
	for move: TechniqueData in moves:
		_squad.on_technique_confirmed(_slot(move), _at(6.0), _at(6.0))
	return _paid()


func _paid() -> Array:
	return Array(_time._paid)


func _queued() -> Array:
	return Array(_squad._queue_slots).map(func(slot: int) -> TechniqueData: return _squad._technique_sources[slot])


# Toglie tutto dalla coda (col clic destro) e chiude.
func _empty() -> void:
	while not _squad._queue_slots.is_empty():
		_squad.on_unqueue_requested()
	_time._set_focus_active(false)


# Quanto torna togliendo l'ultima.
func _undo() -> float:
	_focus(0.0)
	_squad.on_unqueue_requested()
	return _time.focus


# Chiude il Focus e lascia partire la raffica intera.
func _fire(after: float = 0.1) -> void:
	_forget()
	_numbers.clear()
	_damages.clear()
	var count: int = _squad._queue_slots.size()
	_time._set_focus_active(false)
	if _time._cut_in_left > 0.0:
		_time._end_cut_in()
	await _until(func() -> bool: return _launches.size() >= count)
	await _game_seconds(after)


func _names(kind: String) -> Array:
	return _heard.filter(func(line: Array) -> bool: return line[0] == kind)


# --- I controlli --------------------------------------------------------------------

# Il prezzo di ogni gemma, scritto nella lista prima e dopo, e il rimborso.
func _check_prices() -> void:
	_team()
	var expected: Dictionary = {
		GEM.NONE: 25.0, GEM.DOUBLE: 35.0, GEM.MIRROR: 35.0, GEM.FOURTH: 25.0, GEM.RECALL: 35.0, GEM.STUBBORN: 25.0,
		GEM.RELAY: 25.0, GEM.LONG_THREAD: 25.0, GEM.DOUBLE_KNOT: 25.0, GEM.LOAN: 0.0,
	}
	var wrong: Array = []
	for id: MoveGemData.Id in expected:
		_gem(FLARE, id)
		await _open()
		var before: float = _wheel._cost_of(_slot(FLARE))
		var paid: Array = _confirm([FLARE])
		var left: float = _time.focus
		var after: float = _wheel._cost_of(_slot(FLARE))
		_squad.on_unqueue_requested()
		if [before, paid, left, after, _time.focus] != [expected[id], [expected[id]], 100.0 - expected[id], expected[id], 100.0]:
			wrong.append([MoveGemData.Id.find_key(id), before, paid, left, after, _time.focus])
		_empty()
	_check(wrong.is_empty(), "ogni gemma: costo nella lista, Focus pagato e Focus che torna", wrong)
	# Affilatura: metà del costo, ma non della gemma; torna quello pagato anche se poi finisce.
	_gem(FLARE, GEM.MIRROR)
	await _open()
	_time._discount_share = 0.5
	_time._discount_left = 1000.0
	_time.focus_cost_changed.emit(_time.focus_cost())
	var cheap: float = _wheel._cost_of(_slot(FLARE))
	_confirm([FLARE])
	_time._update_discount(1000.0)
	_check(cheap == 22.5 and _paid() == [22.5] and _wheel._cost_of(_slot(FLARE)) == 22.5 and _undo() == 22.5, "con l'Affilatura: metà del costo, la gemma intera", cheap)
	_empty()


# Più mosse dello stesso mostro, e Quarta corda.
func _check_repeats() -> void:
	_team()
	await _open(200.0)
	_check(_confirm([FLARE, DOWNPOUR, POWDER_KEG]) == [25.0, 35.0, 45.0], "senza gemme: 25, 35, 45", _paid())
	_empty()
	_gem(DOWNPOUR, GEM.FOURTH)
	await _open()
	_check(_confirm([FLARE, DOWNPOUR, POWDER_KEG]) == [25.0, 35.0, 25.0], "Quarta corda toglie il costo in più solo a chi viene dopo", _paid())
	_empty()
	# Uscita lei, i prezzi pagati restano; le mosse dopo pagano di nuovo tutto.
	_gem(DOWNPOUR, GEM.NONE)
	_gem(SKYBOLT, GEM.FOURTH)
	await _open()
	_check(_confirm([SKYBOLT, FLARE, DOWNPOUR]) == [25.0, 25.0, 25.0], "con lei per prima: 25, 25, 25", _paid())
	_focus(0.0)
	_reserve.swap(1, 4)
	_check(_time.focus == 25.0 and _paid() == [25.0, 25.0], "esce lei col cambio: torna il suo, gli altri prezzi restano", [_time.focus, _paid()])
	_focus(100.0)
	_check(_wheel._cost_of(_slot(POWDER_KEG)) == 45.0 and _confirm([POWDER_KEG]) == [25.0, 25.0, 45.0], "la terza del mostro adesso costa 45", _paid())
	_empty()
	_reserve.swap(4, 1)


# Staffetta: la mossa dopo è gratis, e cosa torna togliendole.
func _check_relay() -> void:
	_team()
	_gem(FLARE, GEM.RELAY)
	await _open()
	_check(_confirm([FLARE, SKYBOLT, BALL]) == [25.0, 0.0, 25.0], "Staffetta: la seconda gratis, la terza no", _paid())
	_check(_undo() == 25.0 and _undo() == 0.0 and _undo() == 25.0, "togliendole dall'ultima tornano 25, 0 e 25")
	_confirm([FLARE, SKYBOLT])
	_undo()
	_check(_confirm([BALL]) == [25.0, 0.0], "tolta la regalata, è gratis quella messa al suo posto", _paid())
	# Il cambio porta via Staffetta: aveva regalato 25.
	_focus(0.0)
	_reserve.swap(0, 4)
	_check(_time.focus == 0.0 and _paid() == [0.0], "Staffetta tolta dal cambio dopo aver regalato 25: tornano 0", [_time.focus, _paid()])
	_check(_undo() == 0.0, "e la regalata resta gratis")
	_empty()
	_reserve.swap(4, 0)
	# Aveva regalato più di quanto era costata: mai sotto zero.
	_gem(SKYBOLT, GEM.MIRROR)
	await _open()
	_confirm([FLARE, SKYBOLT])
	_focus(50.0)
	_reserve.swap(0, 4)
	_check(_time.focus == 50.0, "regalati 35: non si toglie Focus", _time.focus)
	_empty()
	_reserve.swap(4, 0)
	# Il cambio porta via prima la regalata, poi lei (stesso mostro).
	_gem(DOWNPOUR, GEM.MIRROR)
	await _open()
	_check(_confirm([FLARE, DOWNPOUR]) == [25.0, 0.0], "gratis vuol dire zero: anche ripetizione e gemma", _paid())
	_focus(0.0)
	_reserve.swap(0, 4)
	_check(_time.focus == 25.0, "escono tutte e due: tornano i 25 pagati", _time.focus)
	_empty()
	_reserve.swap(4, 0)
	# La regalata era già gratis per conto suo.
	_gem(SKYBOLT, GEM.LOAN)
	await _open()
	_confirm([FLARE, SKYBOLT])
	_focus(0.0)
	_reserve.swap(0, 4)
	_check(_time.focus == 25.0, "Prestito dopo Staffetta: non le ha fatto risparmiare niente", _time.focus)
	_empty()
	_reserve.swap(4, 0)
	# La regalata va a terra: Staffetta torna intera.
	_gem(SKYBOLT, GEM.NONE)
	await _open()
	_confirm([FLARE, SKYBOLT])
	_squad.on_monster_knocked_out(1)
	_check(_paid() == [25.0] and _undo() == 25.0, "persa la regalata, Staffetta vale di nuovo 25")
	_squad.on_monster_revived(1, true)
	# Due in fila: ognuna regala la prossima.
	_gem(SKYBOLT, GEM.RELAY)
	_check(_confirm([FLARE, SKYBOLT, BALL]) == [25.0, 0.0, 0.0], "due Staffette in fila", _paid())
	_empty()


# Tutte le code di tre mosse con ogni gemma: quello che si paga e quello che la
# lista scrive prima è sempre LinkRules.cost.
func _check_same_as_rules() -> void:
	_team()
	var moves: Array[TechniqueData] = [FLARE, DOWNPOUR, SKYBOLT]
	var repeats: Array[int] = [0, 1, 0]
	var wrong: int = 0
	var first: Array = []
	for share: float in [1.0, 0.5]:
		await _open()
		_time._discount_share = 1.0 - share
		_time._discount_left = 0.0 if share == 1.0 else 1000.0
		_time.focus_cost_changed.emit(_time.focus_cost())
		for n: int in 1000:
			var gems: Array[MoveGemData] = [_gem_file(n % 10), _gem_file((n / 10) % 10), _gem_file(n / 100)]
			for place: int in 3:
				_squad.set_gem(_slot(moves[place]), gems[place])
			for place: int in 3:
				_focus(100.0)
				var cost: float = LinkRules.cost(25.0, 10.0, share, repeats[place], gems, place)
				var shown: float = _wheel._cost_of(_slot(moves[place]))
				_confirm([moves[place]])
				if _time._paid.size() != place + 1 or _time._paid[place] != cost or shown != cost or 100.0 - _time.focus != cost:
					wrong += 1
					if first.is_empty():
						first = [n, place, cost, shown, _paid()]
			while not _squad._queue_slots.is_empty():
				_squad.on_unqueue_requested()
	_time._update_discount(1000.0)
	_check(wrong == 0, "2000 code a confronto con le regole: stesso prezzo pagato e scritto", [wrong, first])
	_empty()


# L'ordine dei segnali e cosa portano.
func _check_signals() -> void:
	_team()
	_gem(FLARE, GEM.RELAY)
	_gem(DOWNPOUR, GEM.FOURTH)
	_gem(SKYBOLT, GEM.LOAN)
	_gem(BALL, GEM.RECALL)
	await _open()
	_confirm([FLARE])
	var kinds: Array = _heard.map(func(line: Array) -> String: return line[0])
	_check(kinds == ["priced", "paid", "queued", "queue"], "alla conferma: prezzo, in coda (e il Tempo fa pagare), coda cambiata", kinds)
	_confirm([DOWNPOUR, SKYBOLT, BALL])
	_check(_names("priced") == [["priced", 0.0, false, false, false], ["priced", 0.0, false, true, false], ["priced", 0.0, true, false, true], ["priced", 10.0, false, false, true]], "il prezzo dice gemma, gratis, regalata e ripetizioni", _names("priced"))
	_check(_names("paid").back() == ["paid", [25.0, 0.0, 0.0, 35.0]], "e il Tempo dice quanto si è pagata ognuna", _names("paid"))
	_heard.clear()
	await _fire()
	_check(_names("paid").map(func(line: Array) -> int: return (line[1] as Array).size()) == [3, 2, 1, 0], "durante la raffica i pagati escono uno alla volta", _names("paid"))


# A barra vuota, coi tasti e col clic: solo le mosse gratis entrano.
func _check_empty_bar() -> void:
	_team()
	_gem(FLARE, GEM.LOAN)
	_gem(SKYBOLT, GEM.RELAY)
	await _open(0.0)
	await _pick(0, DOWNPOUR)
	_check(_queued().is_empty() and _status(DOWNPOUR) == "serve 25 Focus", "a zero Focus una mossa normale non entra", _status(DOWNPOUR))
	await _pick(1, SKYBOLT)
	_check(_queued().is_empty(), "e neanche Staffetta")
	await _pick(0, FLARE)
	_check(_queued() == [FLARE] and _time.focus == 0.0, "Prestito sì")
	await _pick(2, BALL)
	_check(_queued() == [FLARE], "dopo Prestito si paga ancora")
	_focus(25.0)
	await _pick(1, SKYBOLT)
	_check(_queued() == [FLARE, SKYBOLT] and _time.focus == 0.0, "con 25 Focus entra Staffetta")
	_check(_status(DOWNPOUR) == "pronta · 0", "e la lista dice che la prossima costa zero", _status(DOWNPOUR))
	await _pick(2, BALL)
	_check(_queued() == [FLARE, SKYBOLT, BALL] and _time.focus == 0.0, "la mossa dopo Staffetta entra a zero Focus")
	_empty()


# Apre il mostro, sceglie la mossa e conferma col clic, come Davide.
func _pick(monster: int, move: TechniqueData) -> void:
	await _aim(monster, move)
	if _aiming():
		await _click()


# Apre il mostro e sceglie la mossa: si mira, se si può.
func _aim(monster: int, move: TechniqueData) -> void:
	await _key([KEY_1, KEY_2, KEY_3, KEY_4][monster])
	var row: int = Array(_wheel._monster_techniques[monster]).find(_slot(move))
	await _key([KEY_Q, KEY_E, KEY_R, KEY_F][row])
	await _frames(3)


func _aiming() -> bool:
	return _wheel.shown()["level"] == "aiming"


# Il clic sinistro (conferma) o destro (annulla), in mezzo allo schermo.
func _click(button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	var at: Vector2 = get_viewport().get_visible_rect().size * 0.5
	for pressed: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = button
		event.position = at
		event.global_position = at
		event.pressed = pressed
		get_viewport().push_input(event, true)
		await _frames(3)


# Il mostro va a terra (o si rialza) per tutta la partita, come lo dice MonsterHealth.
func _fall(monster: int) -> void:
	_game.get_node("MonsterHealth").monster_knocked_out.emit(monster)
	await _frames(3)


func _rise(monster: int) -> void:
	_game.get_node("MonsterHealth").monster_revived.emit(monster, true)
	await _frames(3)


func _status(move: TechniqueData) -> String:
	return _wheel._technique_status(_slot(move))


# Quante mosse ci stanno, per la Squadra e per la lista.
func _check_capacity() -> void:
	_team()
	await _open()
	_confirm([FLARE, SKYBOLT, BALL])
	_focus(100.0)
	_check(_status(SIROCCO) == "coda piena" and _confirm([SIROCCO]).size() == 3, "senza Quarta corda ce ne stanno tre", _status(SIROCCO))
	# Può essere proprio lei la quarta.
	_gem(SIROCCO, GEM.FOURTH)
	_check(_status(SIROCCO) == "pronta" and _status(DOWNPOUR) == "coda piena" and _wheel._monster_status(3)[1] and not _wheel._monster_status(0)[1], "Quarta corda entra per quarta, le altre no", [_status(SIROCCO), _status(DOWNPOUR)])
	_check(_confirm([DOWNPOUR]).size() == 3 and _confirm([SIROCCO]) == [25.0, 25.0, 25.0, 25.0], "e la Squadra è d'accordo", _paid())
	_check(_status(DOWNPOUR) == "coda piena" and _confirm([DOWNPOUR]).size() == 4, "una quinta è rifiutata")
	_gem(DOWNPOUR, GEM.FOURTH)
	_focus(100.0)
	_check(_status(DOWNPOUR) == "coda piena" and _confirm([DOWNPOUR]).size() == 4, "due Quarte corde non fanno cinque")
	_gem(DOWNPOUR, GEM.NONE)
	_check(_undo() == 25.0 and _status(DOWNPOUR) == "coda piena" and _confirm([DOWNPOUR]).size() == 3, "tolta lei, di nuovo tre")
	_empty()
	# Quattro mosse partono tutte.
	_gem(FLARE, GEM.FOURTH)
	await _open()
	_confirm([FLARE, SKYBOLT, BALL, SIROCCO])
	await _fire()
	_check(_launches.map(func(launch: Dictionary) -> TechniqueData: return launch.move) == [FLARE, SKYBOLT, BALL, SIROCCO], "con lei la raffica è di quattro", _launches.size())


# Mentre si mira cambiano il prezzo o i posti: se la mossa non si può più mettere
# in coda la mira si chiude, e non esce mai Focus dal niente.
func _check_aiming() -> void:
	# Staffetta a terra: la mossa regalata adesso costa 25, e ci sono 0 Focus.
	_team()
	_gem(SKYBOLT, GEM.RELAY)
	await _open(25.0)
	await _pick(1, SKYBOLT)
	await _aim(2, BALL)
	_check(_aiming() and _time.focus == 0.0, "si mira la mossa regalata a zero Focus")
	_refused = 0
	await _fall(1)
	_check(not _aiming() and _wheel.shown()["level"] == "techniques" and _refused == 1, "Staffetta a terra: la mira si chiude, torna la lista e si sente il rifiuto", [_wheel.shown()["level"], _refused])
	await _click()
	_check(_queued().is_empty() and _paid() == [], "e il clic non la mette in coda", _paid())
	await _click(MOUSE_BUTTON_RIGHT)
	_check(_time.focus == 0.0, "col clic destro non esce Focus dal niente", _time.focus)
	await _rise(1)
	_empty()
	# Con 25 Focus la mira resta, e si paga.
	await _open(50.0)
	await _pick(1, SKYBOLT)
	await _aim(2, BALL)
	_refused = 0
	await _fall(1)
	_check(_aiming() and _refused == 0, "se il Focus basta la mira resta")
	await _click()
	_check(_queued() == [BALL] and _paid() == [25.0] and _time.focus == 0.0, "e la mossa si paga 25", [_paid(), _time.focus])
	await _rise(1)
	_empty()
	# Quarta corda a terra mentre si mira la seconda mossa di un mostro: da 25 a 35.
	_gem(SKYBOLT, GEM.FOURTH)
	await _open(75.0)
	await _pick(1, SKYBOLT)
	await _pick(0, FLARE)
	await _aim(0, DOWNPOUR)
	_check(_aiming() and _time.focus == 25.0, "con Quarta corda la ripetizione si mira con 25 Focus")
	await _fall(1)
	await _click()
	_check(_queued() == [FLARE] and _paid() == [25.0] and _time.focus == 25.0, "a terra Quarta corda, la ripetizione da 35 non entra", [_paid(), _time.focus])
	await _rise(1)
	_empty()
	# La quarta mossa, e Quarta corda va a terra: adesso è la terza, e ci sta.
	await _open()
	_confirm([SKYBOLT, FLARE, BALL])
	await _frames(2)
	await _aim(3, SIROCCO)
	await _fall(1)
	_check(_aiming(), "persa Quarta corda con altre due in coda la mira resta: c'è posto")
	await _click()
	_check(_queued() == [FLARE, BALL, SIROCCO] and _paid() == [25.0, 25.0, 25.0], "ed entra per terza", _paid())
	await _rise(1)
	_empty()
	# Perde la gemma ma resta in coda: per la quarta non c'è più posto.
	await _open()
	_confirm([SKYBOLT, FLARE, BALL])
	await _frames(2)
	await _aim(3, SIROCCO)
	_check(_aiming(), "la quarta si mira")
	_refused = 0
	_gem(SKYBOLT, GEM.NONE)
	await _frames(3)
	_check(not _aiming() and _refused == 1 and _queued() == [SKYBOLT, FLARE, BALL], "senza più il quarto posto la mira si chiude", _refused)
	_empty()
	# Va a terra il mostro che mira: come sempre, resta la mira e il clic non fa niente.
	_gem(FLARE, GEM.RELAY)
	await _open(25.0)
	await _pick(0, FLARE)
	await _aim(0, DOWNPOUR)
	_refused = 0
	await _fall(0)
	_check(_aiming() and _refused == 0, "a terra il mostro che mira: la mira resta, come sempre")
	await _click()
	_check(not _aiming() and _queued().is_empty() and _paid() == [] and _time.focus == 0.0, "e il clic non mette niente in coda", [_paid(), _time.focus])
	await _rise(0)
	_empty()
	# L'Affilatura finisce mentre si mira: da 12,5 a 25.
	_gem(FLARE, GEM.NONE)
	await _open(20.0)
	await _aim_with_discount(FLARE)
	_check(not _aiming() and _queued().is_empty(), "finita l'Affilatura la mossa costa troppo: la mira si chiude")
	_empty()
	# Comunque vada, il Tempo segna solo quello che ha preso davvero.
	await _open(10.0)
	_check(_confirm([FLARE]) == [10.0] and _time.focus == 0.0, "con 10 Focus se ne segnano 10", _paid())
	_squad.on_unqueue_requested()
	_check(_time.focus == 10.0, "e ne tornano 10", _time.focus)
	_empty()


# Mira la mossa del primo mostro a metà prezzo, poi lo sconto finisce.
func _aim_with_discount(move: TechniqueData) -> void:
	_time._discount_share = 0.5
	_time._discount_left = 1000.0
	_time.focus_cost_changed.emit(_time.focus_cost())
	await _aim(0, move)
	_check(_aiming(), "a metà prezzo si mira con 20 Focus")
	_time._update_discount(1000.0)
	await _frames(3)


# Il mostro va a terra con la coda piena.
func _check_knocked_out() -> void:
	_team()
	_gem(SKYBOLT, GEM.FOURTH)
	_gem(BALL, GEM.RECALL)
	await _open(200.0)
	_confirm([FLARE, SKYBOLT, BALL, SIROCCO])
	_focus(0.0)
	_heard.clear()
	_squad.on_monster_knocked_out(1)
	_check(_time.focus == 0.0 and _paid() == [25.0, 35.0, 25.0], "KO di Quarta corda: il suo Focus è perso, gli altri conti restano", [_time.focus, _paid()])
	_check(_heard == [["paid", [25.0, 35.0, 25.0]], ["lost", 1], ["queue", 3]], "il posto perso si dice prima della coda, e il conto cambia una volta sola", _heard)
	_focus(100.0)
	_check(_status(DOWNPOUR) == "coda piena" and _confirm([DOWNPOUR]).size() == 3, "una quarta non entra più", _status(DOWNPOUR))
	await _fire()
	_check(_launches.map(func(launch: Dictionary) -> TechniqueData: return launch.move) == [FLARE, BALL, SIROCCO] and _shots[2].last, "le altre tre partono", _launches.size())
	_squad.on_monster_revived(1, true)
	# Due mosse sue in coda: ogni posto è giusto quando arriva.
	await _open()
	_confirm([FLARE, BALL, DOWNPOUR])
	_heard.clear()
	_squad.on_monster_knocked_out(0)
	_check(_names("lost") == [["lost", 0], ["lost", 1]] and _paid() == [35.0] and _undo() == 35.0, "due mosse perse, resta il conto dell'altra", _names("lost"))
	_squad.on_monster_revived(0, true)
	# KO in mezzo, poi un cambio: torna il costo giusto.
	_gem(FLARE, GEM.LOAN)
	_focus(100.0)
	_confirm([FLARE, SKYBOLT, BALL])
	_squad.on_monster_knocked_out(1)
	_focus(0.0)
	_reserve.swap(2, 5)
	_check(_time.focus == 35.0 and _paid() == [0.0], "KO in mezzo, poi il cambio dell'ultima: torna il suo costo", [_time.focus, _paid()])
	_reserve.swap(5, 2)
	_squad.on_monster_revived(1, true)
	_empty()


# Il cambio toglie la prima.
func _check_swaps() -> void:
	_team()
	_gem(BALL, GEM.RECALL)
	await _open()
	_confirm([BALL, SKYBOLT, SIROCCO])
	_focus(0.0)
	_heard.clear()
	_reserve.swap(2, 4)
	_check(_time.focus == 35.0 and _paid() == [25.0, 25.0] and _names("withdrawn") == [["withdrawn", 0]], "il cambio toglie la prima: torna solo il suo", [_time.focus, _paid()])
	_check(_gem_on(BALL) == GEM.RECALL, "in riserva la gemma resta")
	await _fire()
	_check(_launches.size() == 2 and _shots[1].last, "le altre due partono", _launches.size())
	_reserve.swap(4, 2)
	_check(_gem_on(BALL) == GEM.RECALL, "e quando torna ce l'ha ancora")


# Il cambio col Focus aperto toglie la prima: nella lista caratteri, posti e
# conti delle altre si rifanno, e sono quelli che poi succedono.
func _check_swap_preview() -> void:
	_team()
	_gem(SKYBOLT, GEM.RECALL)
	# Sei nemici li prende solo Downpour cresciuta (Apripista, se è la prima).
	_enemies(_ring(_at(6.0), 4) + _ring(_at(6.0), 6, _live(DOWNPOUR).radius * 1.35))
	_horde._pin_left.fill(INF)
	await _open()
	_confirm([SKYBOLT, DOWNPOUR, BALL])
	_focus(0.0)
	await _preview()
	var before: Array = range(4).map(func(place: int) -> Dictionary: return _wheel.queue_marks(place))
	_reserve.swap(1, 4)
	# Letto subito: durante l'anteprima i mostri combattono e ne ridanno altro.
	var left: float = _time.focus
	await _preview()
	var after: Array = range(4).map(func(place: int) -> Dictionary: return _wheel.queue_marks(place))
	_check(_time.focus_active and left == 35.0 and _paid() == [25.0, 25.0] and _queued() == [DOWNPOUR, BALL], "cambio col Focus aperto: esce solo la prima e torna solo il suo Focus", [left, _paid()])
	_check(before[1].get("characters") == [["Apripista", false]] and after[0].get("characters") == [["Apripista", true]] and before[2].get("characters") == [["Valanga", true]] and after[1].get("characters") == [["Valanga", true]] and after[2].is_empty(), "nella lista le altre salgono di un posto e Apripista si accende", [before, after])
	_check(before[1].get("text") == "arriva a 4" and after[0].get("text") == "prende 10" and after[1].get("text") == "arriva a 10", "e i conti si rifanno", [before[1].get("text"), after[0].get("text"), after[1].get("text")])
	await _fire()
	_check(_horde._linked().size() == 10 and _shots[0].active == [MoveCharacterData.Id.OPENER], "la raffica fa quello che la lista diceva", _horde._linked().size())
	_reserve.swap(4, 1)


# Aspetta che l'anteprima si rifaccia (tempo vero).
func _preview() -> void:
	await get_tree().create_timer(CONFIG.preview_seconds * 3.0).timeout
	await _frames(2)


# Una mossa in coda sostituita o tolta dall'elenco: torna il suo costo.
func _check_replaced_in_queue() -> void:
	_team()
	_gem(DOWNPOUR, GEM.RELAY)
	await _open()
	_check(_confirm([FLARE, DOWNPOUR, SKYBOLT]) == [25.0, 35.0, 0.0], "Staffetta come seconda del mostro", _paid())
	_focus(0.0)
	_squad.on_move_learned(0, LAVA_FLOW, DOWNPOUR)
	_check(_time.focus == 10.0 and _paid() == [25.0, 0.0], "sostituita dopo aver regalato 25: tornano 10", [_time.focus, _paid()])
	_empty()
	_team()
	_gem(FLARE, GEM.MIRROR)
	_gem(BALL, GEM.LOAN)
	await _open()
	_confirm([FLARE, SKYBOLT, BALL])
	_focus(0.0)
	_give(0, [POWDER_KEG])
	_check(_time.focus == 35.0 and _paid() == [25.0, 0.0] and _queued() == [SKYBOLT, BALL], "tolta dall'elenco: torna il suo, non quello dell'ultima", [_time.focus, _paid()])
	_empty()
	# Staffetta e la mossa che ha regalato se ne vanno insieme: tornano i 25 pagati.
	_team()
	_gem(FLARE, GEM.RELAY)
	await _open()
	_check(_confirm([SKYBOLT, FLARE, DOWNPOUR]) == [25.0, 25.0, 0.0], "Staffetta regala una mossa dello stesso mostro", _paid())
	_focus(0.0)
	_heard.clear()
	_give(0, [POWDER_KEG])
	_check(_time.focus == 25.0 and _paid() == [25.0] and _queued() == [SKYBOLT], "tolte insieme: tornano 25", [_time.focus, _paid()])
	_check(_names("withdrawn") == [["withdrawn", 2], ["withdrawn", 1]], "e si dicono dall'ultima", _names("withdrawn"))
	_check(_squad._held[0] == 0 and _squad._held[1] == 1, "il mostro senza più mosse in coda è libero, l'altro no", [_squad._held[0], _squad._held[1]])
	_empty()


# La presentazione scrive quello che si è pagato davvero.
func _check_presentation() -> void:
	_team()
	_gem(FLARE, GEM.RELAY)
	_gem(BALL, GEM.RECALL)
	await _open()
	_confirm([FLARE, SKYBOLT, BALL])
	_time._set_focus_active(false)
	_check(range(3).map(func(k: int) -> float: return _cut_in.shown_numbers(k)["focus"]) == [25.0, 0.0, 35.0], "la presentazione scrive 25, 0 e 35", _cut_in.shown_numbers(1))
	_check(_cut_in.shown_total().contains("60 FOCUS"), "e 60 in tutto", _cut_in.shown_total())
	await _fire()


# Ricarica una volta e mezza più lunga, anche con Voltaggio elevato e Ritorno.
func _check_recharge() -> void:
	_team()
	var full: float = _live(FLARE).cooldown
	var wrong: Array = []
	for id: MoveGemData.Id in [GEM.NONE, GEM.DOUBLE, GEM.MIRROR, GEM.STUBBORN, GEM.RELAY, GEM.LOAN, GEM.FOURTH, GEM.LONG_THREAD, GEM.DOUBLE_KNOT]:
		_gem(FLARE, id)
		await _open()
		_confirm([FLARE])
		await _fire()
		var times: float = 1.5 if id in [GEM.FOURTH, GEM.LONG_THREAD, GEM.DOUBLE_KNOT] else 1.0
		if not _near(_numbers[0].left, full * times):
			wrong.append([id, _numbers[0].left / full])
	_check(wrong.is_empty(), "Quarta corda, Filo lungo e Nodo doppio ricaricano in una volta e mezza, le altre come sempre", wrong)
	# L'ultima lanciata è Nodo doppio: Ritorno la rimanda all'inizio della SUA ricarica.
	_squad.on_reactions_triggered(RITORNO, PackedVector2Array(), PackedVector2Array(), 0)
	_check(_near(_squad._cooldown_left[_slot(FLARE)], full * 1.5), "Ritorno rimette la ricarica lunga dall'inizio", _squad._cooldown_left[_slot(FLARE)] / full)


# Richiamo: pronta subito solo se parte per ultima davvero.
func _check_recall() -> void:
	_team()
	_gem(FLARE, GEM.RECALL)
	var full: float = _live(FLARE).cooldown
	var last_sent: Array[float] = [-1.0]
	var listen: Callable = func(left: PackedFloat32Array) -> void: last_sent[0] = left[_slot(FLARE)]
	_squad.technique_cooldowns_changed.connect(listen)
	await _open()
	_confirm([SKYBOLT, FLARE, BALL])
	await _fire()
	_check(_near(_numbers[1].left, full), "Richiamo seconda di tre: ricarica normale", _numbers[1].left)
	await _open()
	_confirm([SKYBOLT, BALL, FLARE])
	await _fire(0.0)
	_check(_numbers[2].left == 0.0 and last_sent[0] == 0.0 and _wheel._cooldown_of(_slot(FLARE)) == 0.0, "ultima: pronta subito", _numbers[2].left)
	_squad.technique_cooldowns_changed.disconnect(listen)
	# Persa quella dopo di lei, l'ultima è lei.
	await _open()
	_confirm([SKYBOLT, FLARE, BALL])
	_forget()
	_numbers.clear()
	_time._set_focus_active(false)
	_time._end_cut_in()
	_squad.on_monster_knocked_out(2)
	await _until(func() -> bool: return _launches.size() == 2)
	_check(_numbers[1].left == 0.0, "diventata ultima per un KO: pronta subito", _numbers[1].left)
	_squad.on_monster_revived(2, true)
	# Con Overclock armato: la usa la prima mossa che parte.
	_squad._overclock_charges = 1
	_squad._overclock_left = 1000.0
	await _open()
	_confirm([FLARE])
	await _fire()
	_check(_numbers[0].left == 0.0 and _squad._overclock_charges == 0, "Overclock vale anche su una mossa richiamata: parte due volte", _squad._overclock_charges)
	await _open()
	_confirm([SKYBOLT])
	await _fire()
	_check(_squad._cooldown_left[_slot(SKYBOLT)] > 0.0, "e la mossa dopo riparte con la sua ricarica")
	_give(1, [OVERCLOCK])
	_gem(OVERCLOCK, GEM.RECALL)
	await _open()
	_confirm([OVERCLOCK])
	await _fire()
	_check(_squad._overclock_charges == 1 and _numbers[0].left == 0.0, "Overclock con Richiamo si arma lo stesso", _squad._overclock_charges)
	_squad._overclock_charges = 0
	_squad._overclock_left = 0.0
	# Voltaggio elevato: ricarica più lunga, ma Richiamo vince.
	var voltage: PassiveData = PassiveData.new()
	voltage.effect = PassiveData.Effect.HIGH_VOLTAGE
	voltage.cooldown_increase = 0.5
	_squad.set_passive(LEMUR, voltage)
	_give(LEMUR, [CAN_OPENER])
	full = _live(CAN_OPENER).cooldown
	for id: MoveGemData.Id in [GEM.LONG_THREAD, GEM.RECALL]:
		_gem(CAN_OPENER, id)
		_squad._battery[LEMUR] = _squad.monsters[LEMUR].battery_sparks
		await _open()
		_confirm([CAN_OPENER])
		await _fire()
		var times: float = 2.25 if id == GEM.LONG_THREAD else 0.0
		_check(_near(_numbers[0].left, full * times), "Voltaggio elevato con %s: ricarica per %s" % ["Filo lungo" if times > 0.0 else "Richiamo", times], _numbers[0].left / full)
	_squad.set_passive(LEMUR, null)


# Meno danno, solo per quel lancio.
func _check_damage() -> void:
	# Wildfire alla medusa: non ha un contatore che le cambi il danno. Al lancio fa
	# il primo scatto della sua area.
	_give(0, [SKYBOLT, FLARE])
	_give(1, [WILDFIRE])
	_give(2, [NEEDLESTORM])
	_give(3, [SIROCCO])
	_enemies(_ring(_at(6.0), 3))
	var hit: float = _live(WILDFIRE).damage
	var burn: float = _live(WILDFIRE).damage_per_second
	var strike: float = 0.0  # il primo colpo senza gemma, coi bonus di classe
	for id: MoveGemData.Id in [GEM.NONE, GEM.STUBBORN, GEM.RELAY]:
		var share: float = {GEM.NONE: 1.0, GEM.STUBBORN: 0.75, GEM.RELAY: 0.5}[id]
		_gem(WILDFIRE, id)
		await _open()
		_confirm([WILDFIRE, SKYBOLT])
		await _fire()
		_check(_near(_numbers[0].damage, hit * share) and _near(_numbers[0].dps, burn * share), "danno e danno al secondo per %s" % share, _numbers[0])
		var strikes: Array = _damages.filter(func(line: Dictionary) -> bool: return line.live == _live(WILDFIRE))
		var struck: float = strikes[0].damage if not strikes.is_empty() else -1.0
		if id == GEM.NONE:
			strike = struck
		_check(strike > 0.0 and _near(struck, strike * share), "il colpo che arriva per %s" % share, [struck, strike])
		_check(_near(_numbers[1].damage, _live(SKYBOLT).damage), "la mossa dopo fa il suo danno intero")
		_check(_live(WILDFIRE).damage == hit and _live(WILDFIRE).damage_per_second == burn, "finito il lancio ha il danno di prima")
	# Testarda paga anche dove il suo carattere varrebbe comunque.
	_gem(FLARE, GEM.STUBBORN)
	await _open()
	_confirm([FLARE])
	await _fire()
	_check(_near(_numbers[0].damage, _live(FLARE).damage * 0.75) and _shots[0].active == [MoveCharacterData.Id.HARVEST], "Testarda paga anche al posto giusto", _numbers[0].damage / _live(FLARE).damage)
	# Un livello salito proprio col colpo non si perde.
	var grow: Callable = func(_s: int, technique: TechniqueData, _o: Vector2, _a: Vector2, _b: Vector2) -> void:
		if technique == _live(FLARE):
			_squad._technique_bases[_slot(FLARE)].damage *= 2.0
			_squad._refresh_monster(0)
	var before: float = _live(FLARE).damage
	_squad.technique_launched.connect(grow)
	await _open()
	_confirm([FLARE])
	await _fire()
	_squad.technique_launched.disconnect(grow)
	_check(_near(_live(FLARE).damage, before * 2.0), "un danno che cresce durante il lancio resta", _live(FLARE).damage / before)
	# Needlestorm: gli aghi partono dopo, col danno del lancio.
	var needles: Array[float] = []
	var listen: Callable = func(_o: Vector2, _d: Vector2, attack: AttackInfo, _h: bool, _r: float, _n: int, _p: float) -> void:
		if attack.technique == _live(NEEDLESTORM):
			needles.append(attack.damage)
	_squad.base_attack_fired.connect(listen)
	_squad.set_passive(2, null)
	var needle: float = _live(NEEDLESTORM).damage
	_gem(NEEDLESTORM, GEM.STUBBORN)
	_enemies(_ring(_at(6.0), 3))
	await _open()
	_confirm([NEEDLESTORM])
	await _fire(1.0)
	_gem(NEEDLESTORM, GEM.NONE)
	await _game_seconds(3.5)
	_check(needles.size() >= 12 and needles.all(func(damage: float) -> bool: return _near(damage, needle * 0.75)), "tutti gli aghi di Needlestorm con Testarda per 0,75", [needles.size(), needles.min(), needles.max(), needle])
	needles.clear()
	# I nemici confusi intanto si sono spostati.
	_enemies(_ring(_at(6.0), 3))
	await _open()
	_confirm([NEEDLESTORM])
	await _fire(1.0)
	_check(needles.size() >= 3 and needles.all(func(damage: float) -> bool: return _near(damage, needle)), "tolta la gemma, danno intero", [needles.size(), needle])
	_squad.base_attack_fired.disconnect(listen)
	await _game_seconds(3.5)


# Danno e ricarica scritti nella lista, mirando e nella presentazione sono quelli
# del lancio, col prezzo della gemma.
func _check_shown_numbers() -> void:
	_team()
	_give(1, [LAVA_FLOW])
	_enemies(_ring(_at(6.0), 3))
	var cases: Array = [GEM.STUBBORN, GEM.RELAY, GEM.FOURTH, GEM.LONG_THREAD, GEM.DOUBLE_KNOT].map(func(id: MoveGemData.Id) -> Array: return [0, FLARE, id])
	cases.append([1, LAVA_FLOW, GEM.RELAY])
	for case: Array in cases:
		var move: TechniqueData = case[1]
		_gem(move, case[2])
		await _open()
		_wheel._current = case[0]
		_wheel._cursor = Array(_wheel._monster_techniques[case[0]]).find(_slot(move))
		var listed: PackedStringArray = (_wheel.footer_texts().back()[0] as String).split(" · ")
		await _aim(case[0], move)
		var aimed: PackedStringArray = " · ".join(_aim_card.card_lines().map(func(line: Array) -> String: return line[0])).split(" · ")
		_wheel._cancel_choice()
		_confirm([move])
		_time._set_focus_active(false)
		var presented: float = _cut_in.shown_numbers(0)["damage"]
		await _fire()
		var real: Dictionary = _numbers[0]
		var words: Array = ["ricarica %s s" % TechniqueInfo._number(real.left)]
		if real.damage > 0.0:
			words.append("Danno %s" % TechniqueInfo._number(real.damage))
		if real.dps > 0.0:
			words.append("%s al secondo" % TechniqueInfo._number(real.dps))
		_check(words.all(func(word: String) -> bool: return listed.has(word) and aimed.has(word)) and _near(presented, real.damage if real.damage > 0.0 else real.dps), "%s con %s: lista, mira e presentazione scrivono i numeri del lancio" % [move.display_name, _gem_file(case[2]).display_name], [words, listed, aimed, presented])


# Le gemme vere arrivano alla raffica del passo L4.
func _check_burst_gems() -> void:
	_team()
	_gem(FLARE, GEM.DOUBLE_KNOT)
	_gem(SKYBOLT, GEM.STUBBORN)
	await _open()
	_confirm([FLARE, SKYBOLT, BALL])
	await _fire()
	_check(_shots[0].gem == _gem_file(GEM.DOUBLE_KNOT) and _shots[1].gem == _gem_file(GEM.STUBBORN) and _shots[2].gem == null, "l'annuncio porta la gemma")
	_check(not _shots[0].double_hit and _shots[1].double_hit and not _shots[2].double_hit, "Nodo doppio vale per la mossa dopo")
	# Skybolt è un Detonatore: seconda di tre non varrebbe, con Testarda sì.
	_check(_shots[1].active == [MoveCharacterData.Id.BLASTER], "Testarda fa valere il carattere in mezzo", _shots[1].active)


# La gemma segue la sua mossa.
func _check_follow() -> void:
	_team()
	_gem(FLARE, GEM.LOAN)
	_gem(SKYBOLT, GEM.MIRROR)
	_gem(SIROCCO, GEM.RECALL)
	_check(_parallel() and _gems_seen[_slot(SKYBOLT)] == _gem_file(GEM.MIRROR), "il segnale dice le gemme nell'ordine delle mosse")
	_gems_seen[_slot(SKYBOLT)] = null
	_check(_gem_on(SKYBOLT) == GEM.MIRROR, "chi ascolta ha una copia sua")
	# Livello e potenziamento.
	_squad.on_monster_level_changed(1, 9, 0.0, 1.0)
	var card: CardData = CardData.new()
	card.kind = CardData.Kind.UPGRADE
	card.technique = SKYBOLT
	card.monster = 1
	card.upgrade = _squad.config.move_upgrades.kinds[0].id
	_squad.on_card_applied(card)
	_check(_gem_on(SKYBOLT) == GEM.MIRROR and not _squad._technique_upgrades[_slot(SKYBOLT)].is_empty(), "resta con livello e potenziamento", _squad._technique_upgrades[_slot(SKYBOLT)])
	# Le mosse cambiano posto nell'elenco: ognuna tiene la sua.
	_give(0, [FLARE, DOWNPOUR, POWDER_KEG])
	_check(_parallel() and _gem_on(FLARE) == GEM.NONE and _gem_on(SKYBOLT) == GEM.MIRROR and _gem_on(SIROCCO) == GEM.RECALL, "cambiate le mosse di un mostro, gli altri tengono la loro")
	# Evoluzione coi posti pieni (la talpa): la firma prende il posto scelto.
	_gem(FLARE, GEM.LOAN)
	_give(2, [BALL, CAN_OPENER, WHIPLASH])
	_gem(BALL, GEM.DOUBLE)
	_gem(CAN_OPENER, GEM.RELAY)
	_check(_squad.monsters[2].stage_signature_moves(1) == [UNDERMINE] and _squad.moves_of(2).size() == 4, "la talpa ha i posti pieni e una firma in arrivo")
	_squad.on_signature_drop_chosen(2, UNDERMINE, CAN_OPENER)
	_squad.on_stage_change_requested(2, 1, null)
	_check(_parallel() and _slot(UNDERMINE) != -1 and _slot(CAN_OPENER) == -1 and _gem_on(UNDERMINE) == GEM.NONE, "evolvendo la mossa sostituita perde la gemma", _gem_on(UNDERMINE))
	_check(_gem_on(BALL) == GEM.DOUBLE and _gem_on(FLARE) == GEM.LOAN and _gem_on(SKYBOLT) == GEM.MIRROR, "le altre la tengono")
	# Una gemma anche sulla firma; una nuova prende il posto della vecchia.
	_gem(UNDERMINE, GEM.LONG_THREAD)
	_gem(UNDERMINE, GEM.DOUBLE_KNOT)
	_check(_gem_on(UNDERMINE) == GEM.DOUBLE_KNOT, "anche sulle firme, una sola per mossa")
	# Tornare allo stadio 1 (la medusa che salva): la firma se ne va, il resto resta.
	_squad._revert_to_first_stage(2)
	_check(_parallel() and _slot(UNDERMINE) == -1 and _gem_on(BALL) == GEM.DOUBLE and _gem_on(SIROCCO) == GEM.RECALL, "tornando allo stadio 1 chi resta tiene la sua")
	# Mossa imparata: in un posto libero, poi al posto di un'altra.
	_squad.on_move_learned(1, FLASH_STEP, null)
	_check(_parallel() and _gem_on(FLASH_STEP) == GEM.NONE and _gem_on(SKYBOLT) == GEM.MIRROR, "una mossa nuova arriva senza gemma")
	_squad.on_move_learned(1, RIPOSTE, SKYBOLT)
	_check(_parallel() and _gem_on(RIPOSTE) == GEM.NONE, "sostituita la mossa, la gemma si perde")
	# Il patto: chi lascia porta via le sue.
	_gem(FLASH_STEP, GEM.STUBBORN)
	_squad.replace_monster(1, _squad.monsters[1], 1, null, [FLASH_STEP])
	_check(_parallel() and _gem_on(FLASH_STEP) == GEM.NONE and _gem_on(FLARE) == GEM.LOAN and _gem_on(SIROCCO) == GEM.RECALL, "col patto se ne vanno solo quelle di chi lascia")
	_squad._arrive(1, Vector2(INF, INF))
	# Togliere e chiedere male.
	_squad.set_gem(_slot(FLARE), null)
	_check(_gem_on(FLARE) == GEM.NONE and _gems_seen[_slot(FLARE)] == null, "set_gem con niente la toglie")
	_squad.set_gem(-1, _gem_file(GEM.LOAN))
	_squad.set_gem(999, _gem_file(GEM.LOAN))
	_check(_parallel() and _squad._technique_gems.count(_gem_file(GEM.LOAN)) == 0, "un posto che non c'è non fa niente")


func _parallel() -> bool:
	return _squad._technique_gems.size() == _squad._techniques.size() and _gems_seen.size() == _squad._techniques.size()


# Il foglietto in fondo alla lista: la frase intera del carattere e della gemma
# (col prezzo) della mossa scelta, e sotto la descrizione di sempre.
func _check_footer() -> void:
	_give(0, [FLARE])
	var gem: MoveGemData = _gem_file(MoveGemData.Id.DOUBLE).duplicate()
	gem.second = CONFIG.characters.filter(func(c: MoveCharacterData) -> bool: return c.id == MoveCharacterData.Id.CLOSER)[0]
	_squad.set_gem(_slot(FLARE), gem)
	await _open()
	_wheel._current = _squad._technique_owner[_slot(FLARE)]
	_wheel._cursor = Array(_wheel._monster_techniques[_wheel._current]).find(_slot(FLARE))
	await _frames(2)
	var texts: Array[Array] = _wheel.footer_texts()
	var rect: Rect2 = _wheel._footer_rect()
	var line: String = TechniqueInfo.character_line(_wheel._techniques[_slot(FLARE)], gem)
	_check(line.contains("Chiusura") and line.contains("costa 10 Focus") and texts.size() == 2 and texts[0][0] == line and texts[1][0] == TechniqueInfo.describe(_wheel._techniques[_slot(FLARE)]), "foglietto in fondo: carattere e gemma col prezzo, poi la descrizione", texts.map(func(text: Array) -> String: return text[0]))
	var inside: bool = true
	for text: Array in texts:
		inside = inside and rect.encloses(text[3])
	var whole: float = (texts[0][1] as Font).get_multiline_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, (texts[0][3] as Rect2).size.x, texts[0][2]).y
	_check(inside and whole <= (texts[0][3] as Rect2).size.y + 0.5 and (texts[0][3] as Rect2).end.y <= (texts[1][3] as Rect2).position.y + 0.5 and rect.end.y <= _wheel._canvas.size.y, "tutto dentro il foglietto, il carattere intero, il foglietto dentro lo schermo", [rect, texts.map(func(text: Array) -> Rect2: return text[3])])
	_wheel.links_config = null
	await _frames(2)
	var plain: Array[Array] = _wheel.footer_texts()
	_check(plain.size() == 1 and plain[0][0] == TechniqueInfo.describe(_wheel._techniques[_slot(FLARE)]) and _wheel._footer_rect().size.y == TechniqueWheel.FOOTER_HEIGHT, "senza colpi legati il foglietto di sempre")
	_wheel.links_config = CONFIG
	_squad.set_gem(_slot(FLARE), null)
	_time._set_focus_active(false)
	await _frames(2)


# Con links_config vuoto è il gioco di prima, anche se una gemma c'era.
func _check_without_links() -> void:
	_team()
	_gem(FLARE, GEM.LOAN)
	_gem(DOWNPOUR, GEM.FOURTH)
	_gem(SKYBOLT, GEM.RELAY)
	var full: float = _live(DOWNPOUR).cooldown
	turn_on(_game, null)
	_gems_seen = []
	_gem(BALL, GEM.LOAN)
	_give(3, [SIROCCO])
	_check(_gems_seen.is_empty() and _squad._technique_gems[_slot(BALL)] == null, "spenti: le gemme non arrivano e non si dicono")
	await _open()
	_check(_confirm([FLARE, DOWNPOUR, SKYBOLT]) == [25.0, 35.0, 25.0] and _names("priced").is_empty(), "spenti: i costi di sempre", _paid())
	_focus(100.0)
	_check(_confirm([BALL]).size() == 3, "spenti: tre in coda")
	_heard.clear()
	_squad.on_monster_knocked_out(0)
	_check(_names("lost").is_empty() and _queued() == [SKYBOLT], "spenti: il KO non dice i posti", _heard)
	_squad.on_monster_revived(0, true)
	_empty()
	# Cade l'ultima: la lista e la presentazione rifanno il conto, come prima.
	await _open()
	_confirm([FLARE, DOWNPOUR, SKYBOLT])
	_squad.on_monster_knocked_out(1)
	var listed: Array = [_wheel._cost_of(_slot(FLARE)), _wheel._cost_of(_slot(DOWNPOUR))]
	_check(_queued() == [FLARE, DOWNPOUR] and listed == [25.0, 35.0], "spenti: dopo un KO la lista scrive 25 e 35", listed)
	_forget()
	_time._set_focus_active(false)
	var cards: Array = [_cut_in.shown_numbers(0)["focus"], _cut_in.shown_numbers(1)["focus"]]
	_check(_time._cut_in_left > 0.0 and cards == [25.0, 35.0] and _cut_in.shown_total().contains("60 FOCUS"), "spenti: e anche la presentazione", [cards, _cut_in.shown_total()])
	_time._end_cut_in()
	await _until(func() -> bool: return _launches.size() >= 2)
	_squad.on_monster_revived(1, true)
	# Mirando non cambia niente: finito lo sconto la mira resta e si conferma.
	await _open(20.0)
	_refused = 0
	await _aim_with_discount(FLARE)
	_check(_aiming() and _refused == 0, "spenti: la mira resta anche se il prezzo sale")
	await _click()
	_check(_queued() == [FLARE] and _paid() == [25.0], "spenti: e la mossa entra, come sempre", _paid())
	_empty()
	await _open()
	_confirm([DOWNPOUR, SKYBOLT])
	await _fire()
	_check(_near(_numbers[0].left, full) and _near(_numbers[1].damage, _live(SKYBOLT).damage), "spenti: ricarica e danno di sempre", _numbers)
