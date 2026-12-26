class_name ClassRulesTest
extends Node
## Prova delle regole di classe nell'orda (docs/PIANO_CLASSI.md, passo S4):
## scenes/tests/test_class_rules.tscn. Prima i conti della raffica (ClassBurst),
## da soli; poi la partita vera, una classe per volta.
##   --quit-at-end   si chiude dopo i controlli (codice 1 se qualcosa non va)
##   --only=conti    solo i conti, senza aprire la partita

const HUNTER: ClassData = preload("res://data/classes/cacciatore.tres")
const SPECIALIST: ClassData = preload("res://data/classes/specialista.tres")
const STRATEGIST: ClassData = preload("res://data/classes/stratega.tres")

var _only: String = ""
var _checks: int = 0
var _failed: int = 0
var _group: String = ""


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
	_run.call_deferred()


func _run() -> void:
	_data()
	_strategist()
	_specialist()
	_specialist_edges()
	_reserve()
	_random_bursts()
	print("Le classi nell'orda: %s (%d controlli%s)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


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
func _burst(book: ClassBurst, owners: Array) -> Array:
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
	_same(_burst(book, [0, 1, 2]), [1.0, 1.0, 1.3], "tre mostri: l'ultima +30%")
	_same(_burst(book, [3, 1]), [1.0, 1.15], "due mostri: +15%")
	_same(_burst(book, [2]), [1.0], "da sola niente")
	_same(_burst(book, [0, 0]), [1.0, 1.0], "due volte lo stesso mostro: niente")
	_same(_burst(book, [0, 1, 0]), [1.0, 1.0, 1.15], "chi lancia non conta sé stesso")
	_same(_burst(book, [0, 1, 1]), [1.0, 1.0, 1.15], "l'ultimo già nella raffica: conta solo l'altro")
	_same(_burst(book, [0, 1, 2, 3]), [1.0, 1.0, 1.0, 1.45], "quattro posti (Quarta corda): +45%")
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
	_same(_burst(book, [3]), [1.0], "dopo una mossa persa la raffica nuova non eredita i compagni")
	# La mossa gratis di un cimelio parte a coda vuota, dopo la raffica.
	_burst(book, [0, 1, 2])
	_same(snappedf(book.launch(3), 0.0001), 1.0, "la mossa gratis è una raffica sua")
	# Focus riaperto a metà: quello che era partito non conta più.
	book.open()
	book.queue(PackedInt32Array([0, 1, 2]))
	book.open()
	book.queue(PackedInt32Array([1, 2]))
	book.launch(0)
	_same(_burst(book, [1, 2]), [1.0, 1.15], "Focus riaperto: la raffica è quella che resta")


func _specialist() -> void:
	_group = "Specialista"
	var book: ClassBurst = _book(SPECIALIST, 3)
	_same(_burst(book, [0, 1, 2]), [1.0, 1.0, 1.0], "all'inizio nessuno rientra")
	_same(_burst(book, [0, 1]), [1.0, 1.0], "raffica di due")
	_same(book.returning(), PackedInt32Array([2]), "chi è rimasto fuori rientra")
	_same(_burst(book, [0, 2, 1]), [1.0, 1.4, 1.0], "e la sua mossa fa +40%")
	_same(book.returning(), PackedInt32Array(), "poi basta")
	_burst(book, [0, 1])
	_burst(book, [0, 1])
	_same(_burst(book, [2, 2]), [1.4, 1.0], "due raffiche saltate valgono come una, e solo la prima mossa")
	_same(book.returning(), PackedInt32Array([0, 1]), "adesso rientrano gli altri due")
	_same(_burst(book, [2, 1, 0]), [1.0, 1.4, 1.0], "se rientrano in due il premio è del primo che lancia")
	_same(book.returning(), PackedInt32Array(), "e l'altro ha già lanciato: non gli resta")


func _specialist_edges() -> void:
	_group = "Specialista, casi"
	var book: ClassBurst = _book(SPECIALIST, 3)
	_burst(book, [0])
	_same(book.returning(), PackedInt32Array(), "una raffica di una mossa non fa riposare nessuno")
	_burst(book, [0, 1])
	_burst(book, [0])
	_same(book.returning(), PackedInt32Array([2]), "e non toglie il rientro a chi ce l'ha già")
	# KO.
	book.knocked_out(2)
	_same(book.returning(), PackedInt32Array(), "chi va a terra non rientra")
	_burst(book, [0, 1])
	_same(book.returning(), PackedInt32Array(), "stare a terra non è una pausa")
	book.revived(2)
	_same(book.returning(), PackedInt32Array(), "rialzarsi nemmeno")
	_burst(book, [0, 1])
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
	_burst(book, [0, 1, 2])
	_same(book.returning(), PackedInt32Array(), "chi è in riserva non conta come fermo")
	book.field(PackedInt32Array([0, 3, 2]), PackedInt32Array([1, 4]))
	_same(book.returning(), PackedInt32Array([3]), "chi entra dalla riserva rientra")
	_same(_burst(book, [0, 3]), [1.0, 1.4], "e fa +40%")
	_burst(book, [0, 3])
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
	_same(_burst(calm, [0, 1]), [1.0, 1.0], "col Cacciatore la raffica non cambia")
	_same(_burst(ClassBurst.new(), [0, 1]), [1.0, 1.0], "e senza classe nemmeno")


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
			var done: Array = _burst(book, owners)
			wrong += int(said != done)
			raised += int(done.max() > 1.0)
	_same(wrong, 0, "2000 raffiche: la previsione è sempre il colpo")
	_check(raised > 800, "e spesso c'è un premio", "%d" % raised)


# --- Attrezzi ---------------------------------------------------------------------

func _same(value: Variant, expected: Variant, text: String) -> void:
	# Si confronta quello che si legge: 1,15 calcolato e 1,15 scritto non sono lo stesso numero.
	_check(str(value) == str(expected), text, "%s, atteso %s" % [value, expected])


func _check(good: bool, text: String, detail: String = "") -> void:
	_checks += 1
	if not good:
		_failed += 1
	print("%s %s: %s%s" % ["[ok]" if good else "[NO]", _group, text, "" if good or detail == "" else " (%s)" % detail])
