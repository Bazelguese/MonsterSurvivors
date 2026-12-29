extends LinksTest
## Prova delle regole di classe nell'orda (docs/PIANO_CLASSI.md, passo S4):
## scenes/tests/test_class_rules.tscn. Prima i conti della raffica (ClassBurst),
## da soli; poi la partita vera, una classe per volta.
##   --quit-at-end   si chiude dopo i controlli (codice 1 se qualcosa non va)
##   --only=conti    solo i conti, senza aprire la partita
##   --shots=<cartella>   salva cosa si legge (serve uno schermo, anche finto)

## Ground Pound no: fa più male quanto più lungo è il salto.
const BOULDER: TechniqueData = preload("res://data/moves/earth/boulder_toss.tres")
const QUICK_CHARGE: TechniqueData = preload("res://data/moves/lightning/quick_charge.tres")
const SPECIALIST: ClassData = preload("res://data/classes/specialista.tres")
const STRATEGIST: ClassData = preload("res://data/classes/stratega.tres")

## Quanti controlli deve fare: se uno script si rompe a metà gruppo, ne mancano.
const TOTAL: int = 85

## Una partita per classe: i tasti della scelta.
const KEYS: Array[Array] = [
	[KEY_C, KEY_1, KEY_2, KEY_ENTER, KEY_ENTER, KEY_ENTER],
	[KEY_Z, KEY_1, KEY_2, KEY_3, KEY_ENTER, KEY_ENTER, KEY_ENTER],
	[KEY_X, KEY_1, KEY_2, KEY_3, KEY_4, KEY_ENTER, KEY_ENTER, KEY_ENTER]]

var _only: String = ""
var _group: String = ""
var _factors: Array = []  # quanto vale ogni posto della coda, dall'ultimo segnale
var _returning: PackedInt32Array = PackedInt32Array()
var _dealt: Array = []  # il danno di ogni mossa partita, diviso per quello scritto
var _struck: Array[TechniqueData] = []


func _ready() -> void:
	process_priority = 200
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
		elif arg.begins_with("--shots="):
			RenderingServer.render_loop_enabled = false
	_run.call_deferred()


func _run() -> void:
	_data()
	_strategist()
	_specialist()
	_specialist_edges()
	_reserve()
	_random_bursts()
	if _only != "conti":
		await _hunter_game()
		await _specialist_game()
		await _strategist_game()
	_finish("Le classi nell'orda", TOTAL if _only == "" else _checks)


# --- I conti della raffica --------------------------------------------------------

func _data() -> void:
	_group = "Dati"
	_same(HUNTER.downed_damage_bonus, 0.5, "Cacciatore: +50% a chi è a terra")
	_same([SPECIALIST.return_damage_bonus, SPECIALIST.return_min_moves], [0.4, 2], "Specialista: +40% a chi rientra, dopo una raffica di almeno 2 mosse")
	_same(STRATEGIST.burst_partner_bonus, 0.15, "Stratega: +15% per ogni altro mostro che ha lanciato")
	for data: ClassData in [HUNTER, SPECIALIST, STRATEGIST]:
		var used: int = int(data.downed_damage_bonus > 0.0) + int(data.return_damage_bonus > 0.0) + int(data.burst_partner_bonus > 0.0)
		_same(used, 1, "%s: una regola sola" % data.display_name)


# Una raffica intera: la coda con questi mostri, poi parte una mossa alla volta.
func _volley(book: ClassBurst, owners: Array) -> Array:
	book.open()
	book.queue(PackedInt32Array(owners))
	book.open()
	return _fire(book, owners)


func _fire(book: ClassBurst, owners: Array) -> Array:
	var left: Array = owners.duplicate()
	var out: Array = []
	while not left.is_empty():
		var who: int = left.pop_front()
		book.queue(PackedInt32Array(left))
		out.append(snappedf(book.launch(who), 0.0001))
	return out


func _book(data: ClassData, count: int) -> ClassBurst:
	var book: ClassBurst = ClassBurst.new()
	book.choose(data)
	book.crew(PackedInt32Array(range(count)))
	return book


func _strategist() -> void:
	_group = "Stratega"
	var book: ClassBurst = _book(STRATEGIST, 4)
	_same(_volley(book, [0, 1, 2]), [1.0, 1.0, 1.3], "tre mostri: l'ultima +30%")
	_same(_volley(book, [3, 1]), [1.0, 1.15], "due mostri: +15%")
	_same(_volley(book, [2]), [1.0], "da sola niente")
	_same(_volley(book, [0, 0]), [1.0, 1.0], "due volte lo stesso mostro: niente")
	_same(_volley(book, [0, 1, 0]), [1.0, 1.0, 1.15], "chi lancia non conta sé stesso")
	_same(_volley(book, [0, 1, 1]), [1.0, 1.0, 1.15], "l'ultimo già nella raffica: conta solo l'altro")
	_same(_volley(book, [0, 1, 2, 3]), [1.0, 1.0, 1.0, 1.45], "quattro posti (Quarta corda): +45%")
	_same(book.returning(), PackedInt32Array(), "nessuno \"rientra\" con lo Stratega")
	# L'ultima della coda si perde: nessun colpo finale, e la raffica dopo riparte da zero.
	book.open()
	book.queue(PackedInt32Array([0, 1, 2]))
	book.open()
	book.queue(PackedInt32Array([1, 2]))
	book.launch(0)
	book.queue(PackedInt32Array([2]))
	book.launch(1)
	book.queue(PackedInt32Array())
	_same(_volley(book, [3]), [1.0], "dopo una mossa persa la raffica nuova non eredita i compagni")
	# Se l'ultima mossa cade col suo mostro, la raffica è finita lì.
	book = _book(STRATEGIST, 4)
	book.queue(PackedInt32Array([1, 2]))
	book.launch(0)
	book.queue(PackedInt32Array([2]))
	book.launch(1)
	book.queue(PackedInt32Array())
	book.knocked_out(2)
	_same(snappedf(book.launch(3), 0.0001), 1.0, "persa l'ultima, la mossa gratis non diventa il colpo finale")
	# La mossa gratis di un cimelio parte a coda vuota, dopo la raffica.
	_volley(book, [0, 1, 2])
	_same(snappedf(book.launch(3), 0.0001), 1.0, "la mossa gratis è una raffica sua")
	# Focus riaperto a metà: quello che era partito non conta più.
	book.open()
	book.queue(PackedInt32Array([0, 1, 2]))
	book.open()
	book.queue(PackedInt32Array([1, 2]))
	book.launch(0)
	_same(_volley(book, [1, 2]), [1.0, 1.15], "Focus riaperto: la raffica è quella che resta")


func _specialist() -> void:
	_group = "Specialista"
	var book: ClassBurst = _book(SPECIALIST, 3)
	_same(_volley(book, [0, 1, 2]), [1.0, 1.0, 1.0], "all'inizio nessuno rientra")
	_same(_volley(book, [0, 1]), [1.0, 1.0], "raffica di due")
	_same(book.returning(), PackedInt32Array([2]), "chi è rimasto fuori rientra")
	_same(_volley(book, [0, 2, 1]), [1.0, 1.4, 1.0], "e la sua mossa fa +40%")
	_same(book.returning(), PackedInt32Array(), "poi basta")
	_volley(book, [0, 1])
	_volley(book, [0, 1])
	_same(_volley(book, [2, 2]), [1.4, 1.0], "due raffiche saltate valgono come una, e solo la prima mossa")
	_same(book.returning(), PackedInt32Array([0, 1]), "adesso rientrano gli altri due")
	# Il premio è uno: con uno dei due già in coda, all'altro non si promette niente.
	book.queue(PackedInt32Array([2, 1]))
	_same(book.returning(), PackedInt32Array([1]), "uno è già in coda: l'altro non rientra in questa raffica")
	book.queue(PackedInt32Array([1, 0]))
	_same(book.returning(), PackedInt32Array([1]), "in coda tutti e due: è del primo")
	book.queue(PackedInt32Array())
	_same(book.returning(), PackedInt32Array([0, 1]), "tolti dalla coda: di nuovo tutti e due")
	book.queue(PackedInt32Array([2]))
	book.launch(1)
	_same(book.returning(), PackedInt32Array([0]), "preso il premio, chi è rimasto fuori ce l'ha per la raffica dopo")
	book.queue(PackedInt32Array())
	book.launch(2)
	_volley(book, [2, 0])
	_volley(book, [2, 2])
	_same(_volley(book, [2, 1, 0]), [1.0, 1.4, 1.0], "se rientrano in due il premio è del primo che lancia")
	_same(book.returning(), PackedInt32Array(), "e l'altro ha già lanciato: non gli resta")


func _specialist_edges() -> void:
	_group = "Specialista, casi"
	var book: ClassBurst = _book(SPECIALIST, 3)
	_volley(book, [0])
	_same(book.returning(), PackedInt32Array(), "una raffica di una mossa non fa riposare nessuno")
	_volley(book, [0, 1])
	_volley(book, [0])
	_same(book.returning(), PackedInt32Array([2]), "e non toglie il rientro a chi ce l'ha già")
	# KO.
	book.knocked_out(2)
	_same(book.returning(), PackedInt32Array(), "chi va a terra non rientra")
	_volley(book, [0, 1])
	_same(book.returning(), PackedInt32Array(), "stare a terra non è una pausa")
	book.revived(2)
	_same(book.returning(), PackedInt32Array(), "rialzarsi nemmeno")
	_volley(book, [0, 1])
	_same(book.returning(), PackedInt32Array([2]), "la pausa dopo sì")
	# Un mostro nuovo al posto suo.
	book.replaced(2)
	_same(book.returning(), PackedInt32Array(), "chi arriva col patto non eredita il rientro")
	# Focus riaperto a raffica in corso: chi è ancora in coda non ha saltato niente.
	book = _book(SPECIALIST, 4)
	book.open()
	book.queue(PackedInt32Array([0, 1, 2]))
	book.open()
	book.queue(PackedInt32Array([1, 2]))
	book.launch(0)
	book.queue(PackedInt32Array([2]))
	book.launch(1)
	book.open()
	_same(book.returning(), PackedInt32Array([3]), "Focus riaperto: chi è in coda non ha saltato la raffica")
	# Una mossa persa: la raffica finisce quando si riapre il Focus.
	book = _book(SPECIALIST, 4)
	book.open()
	book.queue(PackedInt32Array([0, 1, 2]))
	book.open()
	book.queue(PackedInt32Array([1, 2]))
	book.launch(0)
	book.queue(PackedInt32Array([2]))
	book.launch(1)
	book.queue(PackedInt32Array())
	book.knocked_out(2)
	book.open()
	_same(book.returning(), PackedInt32Array([3]), "mossa persa: rientra solo chi era in piedi e fermo")


func _reserve() -> void:
	_group = "Riserva"
	var book: ClassBurst = _book(SPECIALIST, 5)
	book.field(PackedInt32Array([0, 1, 2]), PackedInt32Array([3, 4]))
	_same(book.returning(), PackedInt32Array(), "all'inizio nessuno")
	_volley(book, [0, 1, 2])
	_same(book.returning(), PackedInt32Array(), "chi è in riserva non conta come fermo")
	book.field(PackedInt32Array([0, 3, 2]), PackedInt32Array([1, 4]))
	_same(book.returning(), PackedInt32Array([3]), "chi entra dalla riserva rientra")
	_same(_volley(book, [0, 3]), [1.0, 1.4], "e fa +40%")
	_volley(book, [0, 3])
	_same(book.returning(), PackedInt32Array([2]), "chi è in campo e fermo rientra")
	book.field(PackedInt32Array([0, 3, 1]), PackedInt32Array([2, 4]))
	_same(book.returning(), PackedInt32Array([1]), "uscendo lo perde, chi entra ce l'ha")
	book.knocked_out(4)
	book.field(PackedInt32Array([0, 3, 4]), PackedInt32Array([2, 1]))
	_same(book.returning(), PackedInt32Array(), "chi entra a terra no")
	# Un mostro del patto che entra subito in campo: è nuovo, non rientra.
	book.crew(PackedInt32Array(range(6)))
	book.field(PackedInt32Array([0, 3, 4, 5]), PackedInt32Array([2, 1]))
	_same(book.returning(), PackedInt32Array(), "un mostro nuovo non rientra da nessuna parte")
	var calm: ClassBurst = _book(HUNTER, 2)
	_same(_volley(calm, [0, 1]), [1.0, 1.0], "col Cacciatore la raffica non cambia")
	_same(_volley(ClassBurst.new(), [0, 1]), [1.0, 1.0], "e senza classe nemmeno")


# La previsione (quello che si legge) e il colpo devono dire lo stesso numero.
func _random_bursts() -> void:
	_group = "A caso"
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 4
	var wrong: int = 0
	var raised: int = 0
	for data: ClassData in [SPECIALIST, STRATEGIST]:
		var book: ClassBurst = _book(data, 4)
		for turn: int in 1000:
			var owners: Array = []
			for k: int in rng.randi_range(1, 4):
				owners.append(rng.randi_range(0, 3))
			book.open()
			book.queue(PackedInt32Array(owners))
			var said: Array = Array(book.forecast(PackedInt32Array(owners))).map(func(value: float) -> float: return snappedf(value, 0.0001))
			var done: Array = _volley(book, owners)
			wrong += int(said != done)
			raised += int(done.max() > 1.0)
	_same(wrong, 0, "2000 raffiche: la previsione è sempre il colpo")
	_check(raised > 800, "A caso: e spesso c'è un premio", "%d" % raised)


# --- La partita vera ----------------------------------------------------------------

# Una partita nuova con questa classe, senza colpi legati e senza orda.
func _open(which: int) -> void:
	if _game != null:
		_game.queue_free()
		await _frames(3)
	_time = null
	# La schermata ricorda la scelta di prima: si riparte da zero.
	SquadSelect._remembered.clear()
	SquadSelect._remembered_class = -1
	SquadSelect._ask_again = true
	_game = GAME.instantiate()
	turn_off(_game)
	add_child(_game)
	var keys: Array[Key] = []
	keys.assign(KEYS[which])
	await _prepare(keys)
	_hurry()
	_combat.connect(&"class_forecast_changed", func(factors: PackedFloat32Array) -> void: _factors = Array(factors).map(func(value: float) -> float: return snappedf(value, 0.0001)))
	_combat.connect(&"returning_changed", func(monsters: PackedInt32Array, _bonus: float) -> void: _returning = monsters)
	_factors = []
	_returning = PackedInt32Array()
	# Senza passive: qui si misura solo la classe.
	_combat.on_passives_changed([])
	var flat: Array[TechniqueData] = []
	for monster: int in _squad.monsters.size():
		flat = [[FLARE, SKYBOLT, BOULDER, DOWNPOUR][monster]]
		_give(monster, flat)
	_combat.area_damage_requested.connect(func(_s: TechniqueData.Shape, _a: Vector2, _b: Vector2, _z: float, attack: AttackInfo) -> void:
		# Solo il colpo del lancio, non quello che la mossa lascia a terra.
		if attack.technique != null and attack.source >= 0 and not _struck.has(attack.technique):
			_struck.append(attack.technique)
			_dealt.append(snappedf(attack.damage / attack.technique.damage, 0.0001)))
	_enemies(PackedVector2Array())
	await _frames(3)


# Una raffica vera di questi mostri: [previsione, danno partito, carica].
func _play(monsters: Array) -> Array:
	var moves: Array = []
	for monster: int in monsters:
		moves.append([[FLARE, SKYBOLT, BOULDER, DOWNPOUR][monster], _at(4.0)])
	_dealt.clear()
	_struck.clear()
	_all_out.charge = 0.0
	await _queue(moves)
	var said: Array = _factors.duplicate()
	await _until(func() -> bool: return _dealt.size() >= monsters.size())
	await _game_seconds(0.1)
	return [said, _dealt.duplicate(), snappedf(_all_out.charge, 0.01)]


func _hit(i: int, source: int, down: bool) -> float:
	_horde._state[i] = Horde.STATE_DOWNED if down else 0
	_horde._down_left[i] = 5.0
	_horde._hp[i] = HP
	_horde._set_hitter(source, null)
	_horde._apply_damage(i, 100.0, 0, false, 1.0, false)
	return snappedf(HP - _horde._hp[i], 0.1)


func _hunter_game() -> void:
	_group = "Partita, Cacciatore"
	await _open(0)
	_same(_squad.monsters.size(), 2, "due mostri")
	_enemies(PackedVector2Array([_at(4.0)]))
	var plain: float = _hit(0, 0, false)
	var usual: float = 100.0 * _horde.combat_config.downed_damage_taken
	_same(plain, 100.0, "in piedi il colpo è quello di sempre")
	_same(_hit(0, 0, true), usual * 1.5, "a terra +50% dal mostro")
	_same(_hit(0, 1, true), usual * 1.5, "da tutti e due")
	_same(_hit(0, AttackInfo.SOURCE_SQUAD, true), usual, "ma non dall'All-Out")
	_same(_hit(0, AttackInfo.SOURCE_NONE, true), usual, "né da un colpo senza autore")
	_same(_horde._knockdown_seconds, 3.5, "a terra 3,5 secondi")
	_same((await _play([0, 1])).slice(0, 2), [[1.0, 1.0], [1.0, 1.0]], "la raffica non cambia")


func _specialist_game() -> void:
	_group = "Partita, Specialista"
	await _open(1)
	_same(_squad.monsters.size(), 3, "tre mostri")
	_enemies(PackedVector2Array([_at(4.0)]))
	_same(_hit(0, 0, true), 100.0 * _horde.combat_config.downed_damage_taken, "a terra come sempre")
	_enemies(PackedVector2Array())
	_same(await _play([0, 1]), [[1.0, 1.0], [1.0, 1.0], 20.0], "due mosse, 10 di carica l'una")
	_same(_returning, PackedInt32Array([2]), "chi è rimasto fermo rientra")
	await _screen_returning()
	_same(await _play([2, 0]), [[1.4, 1.0], [1.4, 1.0], 20.0], "rientra: +40%, scritto e fatto")
	_same(_returning, PackedInt32Array([1]), "adesso tocca all'altro")
	_all_out.charge = _all_out.config.charge_max
	var blows: Array[AttackInfo] = []
	_all_out.screen_damage_requested.connect(func(attack: AttackInfo) -> void: blows.append(attack))
	_all_out._hit()
	_check(blows.size() == 1 and blows[0].attack_type == null and not blows[0].can_knock_down, "Partita, Specialista: l'All-Out è quello normale")
	# A terra: il segnale della vita dei mostri arriva fin qui.
	(_game.get_node("MonsterHealth") as MonsterHealth).monster_knocked_out.emit(1)
	_same(_returning, PackedInt32Array(), "chi va a terra perde il rientro")
	await _frames(3)
	_same(_tags(), ["", "", ""], "e la scritta se ne va")


# Le scritte "rientra" della striscia in basso, casella per casella.
func _tags() -> Array:
	var strip: HudStrip = (_game.get_node("Hud") as Hud)._strip
	return range(strip.card_count()).map(func(k: int) -> String: return strip.shown(k).get("tag", "?"))


# La percentuale scritta accanto a ogni posto della coda.
func _boosts(wheel: TechniqueWheel, count: int) -> Array:
	return range(count).map(func(place: int) -> String: return wheel.boost_text(place))


# Mette in coda senza chiudere il Focus.
func _fill(monsters: Array) -> void:
	_squad._cooldown_left.fill(0.0)
	_time.focus = _time.config.focus_max
	_time._set_focus_active(true)
	await _frames(3)
	for monster: int in monsters:
		_squad.on_technique_confirmed(_slot([FLARE, SKYBOLT, BOULDER, DOWNPOUR][monster]), _at(4.0), _at(4.0))
	await _frames(3)


# Toglie tutto dalla coda e chiude il Focus: come se non fosse mai stato aperto.
func _forget_queue() -> void:
	while not _squad._queue_slots.is_empty():
		_squad.on_unqueue_requested()
	_time._set_focus_active(false)
	await _frames(3)


func _screen_returning() -> void:
	var wheel: TechniqueWheel = _game.get_node("TechniqueWheel")
	_same(_tags(), ["", "", "rientra +40%"], "si legge sulla sua casella")
	await _pose("striscia")
	await _fill([2, 0])
	_same(range(3).map(func(k: int) -> String: return wheel.tab_note(k)), ["", "", "RIENTRA +40%"], "e sulla sua scheda nel Focus")
	_same(_boosts(wheel, 2), ["+40%", ""], "nella coda, accanto alla sua mossa")
	_same(_shown_damages(2), [1.4, 1.0], "e la presentazione scrive il danno vero")
	await _pose("rientra")
	await _forget_queue()
	# Rientrano in due: messo in coda uno, la scheda dell'altro non promette più.
	_combat._class_burst._volley.rested[1] = true
	await _fill([2])
	_same(range(3).map(func(k: int) -> String: return wheel.tab_note(k)), ["", "", "RIENTRA +40%"], "uno in coda: la scheda dell'altro non promette niente")
	await _forget_queue()
	_same(_tags(), ["", "rientra +40%", "rientra +40%"], "tolto dalla coda: rientrano tutti e due")
	_combat._class_burst._volley.rested.erase(1)
	_combat._emit_returning()
	# Le mosse cambiano numero con la coda piena: arriva prima la coda, poi l'elenco.
	await _fill([2, 0])
	var owners: PackedInt32Array = _combat._owner_slots.duplicate()
	var slots: PackedInt32Array = PackedInt32Array(_squad._queue_slots)
	var before: PackedInt32Array = PackedInt32Array([0])
	before.append_array(owners)
	_combat._owner_slots = before
	_combat.on_technique_queue_changed(slots)
	_combat.on_techniques_ready(_squad._techniques, [], owners)
	_same(_factors, [1.4, 1.0], "mosse rinumerate: la previsione resta di chi è in coda")
	await _forget_queue()


func _screen_last_blow() -> void:
	var wheel: TechniqueWheel = _game.get_node("TechniqueWheel")
	await _fill([0, 1])
	_same(_boosts(wheel, 2), ["", "+15%"], "con due in coda il secondo è l'ultimo")
	_squad.on_technique_confirmed(_slot(BOULDER), _at(4.0), _at(4.0))
	await _frames(3)
	_same(_boosts(wheel, 3), ["", "", "+30%"], "col terzo la percentuale passa a lui")
	_same(_shown_damages(3), [1.0, 1.0, 1.3], "e la presentazione scrive il danno vero")
	await _pose("ultimo")
	await _forget_queue()


# Il danno scritto nella presentazione, diviso per quello della mossa.
func _shown_damages(count: int) -> Array:
	var cut_in: FocusCutIn = _game.get_node("FocusCutIn")
	return range(count).map(func(k: int) -> float: return snappedf(float(cut_in.shown_numbers(k)["damage"]) / _squad._techniques[_squad._queue_slots[k]].damage, 0.0001))


# Con --shots=<cartella> (e uno schermo) salva la schermata di adesso.
func _pose(called: String) -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			# Si disegna solo quello che si salva: senza scheda video ci si mette minuti.
			await _frames(40)
			RenderingServer.render_loop_enabled = true
			await _frames(5)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s.png" % [arg.trim_prefix("--shots="), called])
			RenderingServer.render_loop_enabled = false


func _strategist_game() -> void:
	_group = "Partita, Stratega"
	await _open(2)
	_same(_squad.monsters.size(), 4, "quattro mostri")
	await _screen_last_blow()
	_same(await _play([0, 1, 2]), [[1.0, 1.0, 1.3], [1.0, 1.0, 1.3], 45.0], "tre mostri: l'ultima +30%, carica 30 + 15")
	_same((await _play([3, 0])).slice(0, 2), [[1.0, 1.15], [1.0, 1.15]], "due: +15%")
	# Gli aghi li tira la squadra, uno alla volta: devono sapere anche loro.
	var needles: Array[TechniqueData] = [NEEDLESTORM]
	var calm: Array[TechniqueData] = [QUICK_CHARGE]
	_give(3, needles)
	await _burst([[FLARE, _at(4.0)], [NEEDLESTORM, _at(4.0)]])
	_same(_squad._storms.map(func(storm: Array) -> float: return snappedf(storm[10], 0.0001)), [1.15], "Needlestorm per ultima: +15% a ogni ago")
	_give(3, calm)
	await _fill([0])
	_squad.on_technique_confirmed(_slot(QUICK_CHARGE), _at(0.0), _at(0.0))
	await _frames(3)
	_same([_squad._queue_slots.size(), _boosts(_game.get_node("TechniqueWheel"), 2)], [2, ["", ""]], "una mossa che non fa danno non promette niente")
	await _forget_queue()
	_same(_returning, PackedInt32Array(), "nessuno rientra")


# --- Attrezzi ---------------------------------------------------------------------

func _same(value: Variant, expected: Variant, text: String) -> void:
	# Si confronta quello che si legge: 1,15 calcolato e 1,15 scritto non sono lo stesso numero.
	_check(str(value) == str(expected), "%s: %s" % [_group, text], "%s, atteso %s" % [value, expected])
