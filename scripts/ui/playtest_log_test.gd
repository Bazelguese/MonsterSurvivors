extends Node
## Prova del registro di playtest (passo M31 del piano delle mosse): le righe
## nuove del riepilogo. Il registro riceve a mano i segnali che nel gioco gli
## mandano Squadra, Mosse, progressione e schermata dell'evoluzione (niente al
## caso, nessuna partita vera): mosse nuove da carta, potenziamenti di numeri
## e alterazioni presi, i potenziamenti persi da una mossa sostituita (anche
## da una firma, mai da un mostro uscito col patto), le mosse rifiutate, i
## salvataggi della medusa immortale, il riepilogo "fin qui" della partita
## automatica (senza il gate e senza scrivere il file) e un registro senza
## niente di tutto questo (le righe nuove non ci sono).
## "Registro di playtest: tutto come previsto (N controlli)."
## Con -- --quit-at-end chiude alla fine.

const BOULDER_TOSS: TechniqueData = preload("res://data/moves/earth/boulder_toss.tres")
const REND: TechniqueData = preload("res://data/moves/body/rend.tres")
const FLARE: TechniqueData = preload("res://data/moves/fire/flare.tres")
const CALTROPS: TechniqueData = preload("res://data/moves/metal/caltrops.tres")
const CHOMP: TechniqueData = preload("res://data/moves/body/chomp.tres")
const UNDERMINE: TechniqueData = preload("res://data/moves/signatures/undermine.tres")
const DOWNPOUR: TechniqueData = preload("res://data/moves/water/downpour.tres")
const RIPPLE: TechniqueData = preload("res://data/moves/water/ripple.tres")

@onready var _log: PlaytestLog = $PlaytestLog
@onready var _empty_log: PlaytestLog = $EmptyLog

var _checks: int = 0
var _failures: PackedStringArray = PackedStringArray()


func _ready() -> void:
	# La squadra: talpa, medusa, tartaruga (i nomi come li manda la Squadra).
	var squad: Array[MonsterData] = [
		load("res://data/monsters/talpa_geode.tres") as MonsterData,
		load("res://data/monsters/medusa_ciclope.tres") as MonsterData,
		load("res://data/monsters/tartaruga_cyborg.tres") as MonsterData,
	]
	_log.on_squad_chosen(squad)
	_log.on_monster_names_changed(PackedStringArray(["Ciottolo", "Ciclomeda", "Ferruga"]))
	_log.on_run_clock_changed(65.0, 600.0)
	# Il livello del giocatore: le righe delle carte ci sono solo da lì.
	_log.on_xp_changed(0.0, 10.0, 5)

	# Una carta "mossa nuova", poi la mossa imparata dal sistema Mosse.
	_resolve(_offer(CardData.Kind.NEW_MOVE, REND, 0, "Ciottolo", "Rend"))
	_log.on_move_learned(0, REND, null)
	# Due potenziamenti di numeri su Boulder Toss e un'alterazione su Flare.
	_resolve(_upgrade(BOULDER_TOSS, 0, "Ciottolo", "Boulder Toss: più danno", 1))
	_log.on_run_clock_changed(90.0, 600.0)
	_resolve(_upgrade(BOULDER_TOSS, 0, "Ciottolo", "Boulder Toss: più danno", 2))
	_resolve(_alteration(FLARE, 2, "Ferruga", "Flare: area doppia in raffica"))
	# Una carta rimescolata (nessuna scelta) non scrive niente di nuovo.
	var thrown: Array[CardData] = [_upgrade(CALTROPS, 2, "Ferruga", "Caltrops: più area", 1)]
	_log.on_cards_resolved(null, thrown)

	var report: String = _log.report_so_far()
	_check("mossa nuova da carta, col mostro e il minuto", report.contains("Mosse nuove da carta: Rend (Ciottolo, 1:05)"), _line(report, "Mosse nuove"))
	_check("la mossa imparata", report.contains("Mosse imparate: Rend (Ciottolo, 1:05)"), _line(report, "Mosse imparate"))
	_check("i potenziamenti di numeri, con la volta", report.contains("Potenziamenti presi: Boulder Toss: più danno, volta 1 (Ciottolo, 1:05); Boulder Toss: più danno, volta 2 (Ciottolo, 1:30)"), _line(report, "Potenziamenti"))
	_check("le alterazioni a parte", report.contains("Alterazioni prese: Flare: area doppia in raffica (Ferruga, 1:30)"), _line(report, "Alterazioni"))
	_check("la carta scartata con la rimescolata non è un potenziamento", not report.contains("Caltrops: più area,") and report.contains("Carte scartate: Caltrops: più area (Ferruga)"), _line(report, "Carte scartate"))
	_check("le carte scelte restano nella loro riga", report.contains("Carte scelte: Mossa nuova Rend (Ciottolo), Boulder Toss: più danno (Ciottolo), Boulder Toss: più danno (Ciottolo), Flare: area doppia in raffica (Ferruga)"), _line(report, "Carte scelte"))

	# Sostituzioni: Boulder Toss (2 potenziamenti) lascia il posto a Chomp;
	# una firma prende il posto di Flare (1 alterazione); Caltrops, mai
	# potenziata, lascia il posto senza perdere niente.
	_log.on_run_clock_changed(150.0, 600.0)
	_log.on_move_learned(0, CHOMP, BOULDER_TOSS)
	_log.on_signature_drop_picked(2, UNDERMINE, FLARE)
	_log.on_move_learned(2, REND, CALTROPS)
	_log.on_move_refused(1, DOWNPOUR)
	report = _log.report_so_far()
	var replaced: String = _line(report, "Mosse sostituite")
	_check("la sostituita perde i suoi potenziamenti", replaced.contains("Chomp al posto di Boulder Toss (Ciottolo, 2:30) (persi 2 potenziamenti)"), replaced)
	_check("anche la firma coi posti pieni li fa perdere", replaced.contains("Undermine (firma) al posto di Flare (Ferruga, 2:30) (perso 1 potenziamento)"), replaced)
	_check("una mossa senza potenziamenti non ne perde", replaced.contains("Rend al posto di Caltrops (Ferruga, 2:30)") and not replaced.contains("Caltrops (Ferruga, 2:30) (pers"), replaced)
	_check("la rifiutata", report.contains("Mosse rifiutate: Downpour (Ciclomeda, 2:30)"), _line(report, "Mosse rifiutate"))
	# Persi una volta: Boulder Toss che torna e se ne va di nuovo non ne perde.
	_log.on_move_learned(0, BOULDER_TOSS, CHOMP)
	_log.on_move_learned(0, CHOMP, BOULDER_TOSS)
	replaced = _line(_log.report_so_far(), "Mosse sostituite")
	_check("i potenziamenti si perdono una volta sola", replaced.contains("Chomp al posto di Boulder Toss (Ciottolo, 2:30); ") or replaced.ends_with("Chomp al posto di Boulder Toss (Ciottolo, 2:30)"), replaced)

	# Il patto: il mostro che esce si porta via i potenziamenti del suo posto.
	_resolve(_upgrade(RIPPLE, 1, "Ciclomeda", "Ripple: più area", 1))
	_log.on_monster_replaced(1, squad[1], 7, null)
	_log.on_move_learned(1, REND, RIPPLE)
	replaced = _line(_log.report_so_far(), "Mosse sostituite")
	_check("dopo il patto il nuovo non perde i potenziamenti del vecchio", replaced.contains("Rend al posto di Ripple (Ciclomeda, 2:30)") and not replaced.contains("Ripple (Ciclomeda, 2:30) (pers"), replaced)

	# La medusa immortale: la Squadra manda i nomi nuovi (Gocciolo) e poi il
	# salvataggio; il registro scrive chi era (Ciclomeda).
	_log.on_run_clock_changed(312.0, 600.0)
	_log.on_monster_names_changed(PackedStringArray(["Ciottolo", "Gocciolo", "Ferruga"]))
	_log.on_tamer_saved(1, 0, 0.5)
	report = _log.report_so_far()
	_check("il salvataggio della medusa", report.contains("Salvataggi della medusa: Ciclomeda salva il domatore a 5:12 e torna Gocciolo (stadio 1), ricresce con il 50% delle condizioni"), _line(report, "Salvataggi"))
	# Ricresce fino allo stadio 3 e salva di nuovo (con Ritorno veloce).
	_log.on_monster_names_changed(PackedStringArray(["Ciottolo", "Ciclomeda", "Ferruga"]))
	_log.on_run_clock_changed(400.0, 600.0)
	_log.on_monster_names_changed(PackedStringArray(["Ciottolo", "Gocciolo", "Ferruga"]))
	_log.on_tamer_saved(1, 0, 0.25)
	var saves: String = _line(_log.report_so_far(), "Salvataggi")
	_check("due salvataggi, uno dopo l'altro", saves.count("salva il domatore") == 2 and saves.ends_with("; Ciclomeda salva il domatore a 6:40 e torna Gocciolo (stadio 1), ricresce con il 25% delle condizioni"), saves)

	# Il riepilogo "fin qui": la run non è finita, niente gate né file.
	var before: int = _file_size()
	report = _log.report_so_far()
	_check("il riepilogo fin qui dice che la run è in corso", report.contains("Esito: run ancora in corso a 6:40 di gioco") and not report.contains("VITTORIA") and not report.contains("SCONFITTA"), _line(report, "Esito"))
	_check("il riepilogo fin qui non tocca il gate", not report.contains("Gate della fase 2"), "")
	_check("il riepilogo fin qui non scrive il file", _file_size() == before, "%d -> %d" % [before, _file_size()])
	# Il riepilogo di fine run ha ancora l'esito vero.
	report = _log._build_report(true, 600.0)
	_check("a fine run l'esito vero", report.contains("Esito: VITTORIA") and not report.contains("ancora in corso"), _line(report, "Esito"))

	# Un registro dove non è successo niente: le righe nuove non ci sono.
	_empty_log.on_squad_chosen(squad)
	var empty: String = _empty_log.report_so_far()
	_check("senza carte di mosse niente righe nuove", not empty.contains("Mosse nuove da carta") and not empty.contains("Potenziamenti presi") and not empty.contains("Alterazioni prese") and not empty.contains("Salvataggi della medusa"), empty)

	if _failures.is_empty():
		print("Registro di playtest: tutto come previsto (%d controlli)." % _checks)
	else:
		print("Registro di playtest: qualcosa non va (%d controlli su %d):" % [_failures.size(), _checks])
		for line: String in _failures:
			print("  - " + line)
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit()


# Una carta proposta al mostro slot (come la copia che fa la progressione).
func _offer(kind: CardData.Kind, move: TechniqueData, slot: int, monster_name: String, title: String) -> CardData:
	var card: CardData = CardData.new()
	card.kind = kind
	var offer: CardData = card.make_offer(slot, monster_name, null, 3)
	offer.technique = move
	offer.display_name = title
	return offer


func _upgrade(move: TechniqueData, slot: int, monster_name: String, title: String, times: int) -> CardData:
	var offer: CardData = _offer(CardData.Kind.UPGRADE, move, slot, monster_name, title)
	offer.upgrade = &"damage"
	offer.upgrade_times = times
	return offer


func _alteration(move: TechniqueData, slot: int, monster_name: String, title: String) -> CardData:
	var offer: CardData = _offer(CardData.Kind.UPGRADE, move, slot, monster_name, title)
	offer.alteration = MoveAlterationData.new()
	offer.upgrade_times = 1
	return offer


# La carta scelta, con una carta scartata qualunque.
func _resolve(chosen: CardData) -> void:
	var discarded: Array[CardData] = []
	_log.on_cards_resolved(chosen, discarded)


# La riga del riepilogo che comincia con start (vuota se non c'è).
func _line(report: String, start: String) -> String:
	for line: String in report.split("\n"):
		if line.begins_with(start):
			return line
	return ""


func _file_size() -> int:
	if not FileAccess.file_exists(PlaytestLog.LOG_FILE):
		return -1
	var file: FileAccess = FileAccess.open(PlaytestLog.LOG_FILE, FileAccess.READ)
	return file.get_length() if file != null else -1


func _check(what: String, ok: bool, detail: String) -> void:
	_checks += 1
	print("  [%s] Registro: %s (%s)" % ["ok" if ok else "NO", what, detail])
	if not ok:
		_failures.append("%s (%s)" % [what, detail])
