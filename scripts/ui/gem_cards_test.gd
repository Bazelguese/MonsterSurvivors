class_name GemCardsTest
extends LinksTest
## Prova del passo L7 dei colpi legati: le carte gemma al level-up, nella partita
## vera (scenes/tests/test_gem_cards.tscn) con lo Specialista (tre mostri) e il
## lemure in riserva. Opzioni dopo "--":
##   --quit-at-end        fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --shots=<cartella>   fa le schermate della carta gemma e si chiude (serve
##                        uno schermo, anche finto: xvfb-run)

const GEM: Dictionary = MoveGemData.Id
const GEM_CARD_PATH: String = "res://data/cards/gemma.tres"
## Quote attese nell'ordine di CardData.Kind, scritte a mano: numero preciso,
## reazione, domatore, livello, esperienza, statistica, mossa nuova,
## potenziamento, gemma. Le carte di un mostro sono il 60% del totale.
const SHARES_ON: Array[float] = [0.0, 0.25, 0.15, 0.09, 0.06, 0.09, 0.09, 0.15, 0.12]
const SHARES_OFF: Array[float] = [0.0, 0.25, 0.15, 0.09, 0.09, 0.15, 0.09, 0.18, 0.0]
const DRAWS: int = 2000
const TOLERANCE: float = 0.02
const EXPECTED: int = 54

var _progression: ProgressionSystem
var _screen: LevelUpScreen
var _log_node: PlaytestLog
var _offer: Array[CardData] = []


func _ready() -> void:
	process_priority = 200
	_game = GAME.instantiate()
	turn_on(_game, CONFIG)
	add_child(_game)
	if OS.get_cmdline_user_args().has("--quit-at-end") or _folder() != "":
		_run.call_deferred()


func _folder() -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			return arg.trim_prefix("--shots=")
	return ""


func _run() -> void:
	await _prepare(START_KEYS)
	_progression = _game.get_node("ProgressionSystem")
	_screen = _game.get_node("LevelUpScreen")
	_log_node = _game.get_node("PlaytestLog")
	_progression.cards_offered.connect(func(_l: int, cards: Array[CardData], _t: PackedStringArray, _r: int) -> void: _offer = cards.duplicate())
	await _key(KEY_F8)
	await _frames(4)
	if _folder() != "":
		await _shoot(_folder())
		return
	print("Colpi legati, le carte gemma")
	seed(20261222)
	_check_card_file()
	_check_options()
	_check_shares_and_cards()
	_check_first_choice()
	await _check_level_up()
	await _check_apply()
	_check_long_texts()
	_check_no_gem()
	_check_off_links()
	await _check_stale_after_replace()
	await _check_stale_at_first_level()
	await _check_stale_other_ways()
	await _check_signature_gem()
	await _check_debug_key()
	await _check_upgrade_numbers()
	_finish("Colpi legati, le carte gemma", EXPECTED)


# --- Attrezzi ---------------------------------------------------------------------

func _gem_card() -> CardData:
	return load(GEM_CARD_PATH) as CardData


func _gem_file(id: MoveGemData.Id) -> MoveGemData:
	for gem: MoveGemData in CONFIG.gems:
		if gem.id == id:
			return gem
	return null


# La posizione della mossa del mostro monster fra le tecniche della squadra.
func _index(monster: int, move: TechniqueData) -> int:
	for k: int in _squad._technique_sources.size():
		if _squad._technique_sources[k] == move and _squad._technique_owner[k] == monster:
			return k
	return -1


func _moves_of(monster: int) -> Array[TechniqueData]:
	var moves: Array[TechniqueData] = []
	for k: int in _squad._technique_sources.size():
		if _squad._technique_owner[k] == monster:
			moves.append(_squad._technique_sources[k])
	return moves


# Una carta gemma per quella mossa e quella gemma, come la proporrebbe la progressione.
func _card_for(monster: int, move: TechniqueData, gem: MoveGemData) -> CardData:
	var card: CardData = _progression._make_offer({card = _gem_card(), monster = monster, weight = 1.0})
	card.technique = move
	card.gem = gem
	_progression._describe_gem(card)
	card.facts = _progression.facts_of(card)
	return card


func _double(move: TechniqueData, second: MoveCharacterData = null) -> MoveGemData:
	var gem: MoveGemData = _gem_file(GEM.DOUBLE).duplicate() as MoveGemData
	gem.second = second if second != null else LinkRules.second_characters(move, CONFIG)[0]
	return gem


func _gems_of(offer: Array[CardData]) -> Array:
	return offer.filter(func(card: CardData) -> bool: return card.kind == CardData.Kind.GEM)


func _signature_of(offer: Array[CardData]) -> String:
	return str(offer.map(func(card: CardData) -> Array: return [card.source().resource_path, card.monster, card.technique, card.gem.id if card.gem != null else 0]))


# Cosa non va in una carta gemma proposta ("" = tutto bene).
func _wrong_with(card: CardData) -> String:
	if card.monster < 0 or card.monster > 2:
		return "mostro %d (in riserva o nessuno)" % card.monster
	var index: int = _index(card.monster, card.technique)
	if index < 0 or card.gem == null:
		return "mossa o gemma che non c'è"
	var useful: Array = LinkRules.useful_gems(card.technique, CONFIG).map(func(gem: MoveGemData) -> int: return gem.id)
	if not useful.has(card.gem.id):
		return "gemma inutile su %s: %s" % [card.technique.display_name, card.gem.display_name]
	var has: MoveGemData = _squad._technique_gems[index]
	if has != null and has.id == card.gem.id:
		return "la gemma che ha già"
	if card.gem.id == GEM.DOUBLE and (card.gem.second == null or not LinkRules.second_characters(card.technique, CONFIG).has(card.gem.second)):
		return "secondo carattere sbagliato"
	return ""


# --- I controlli ------------------------------------------------------------------

func _check_card_file() -> void:
	var card: CardData = _gem_card()
	_check(card != null and card.kind == CardData.Kind.GEM and card.is_monster_card() and _progression.config.cards.has(card), "data/cards/gemma.tres: una carta di un mostro, fra quelle del gioco")
	_check(CardData.Kind.GEM == CardData.Kind.size() - 1 and ProgressionSystem.KIND_COUNT == CardData.Kind.size() and ProgressionSystem.KIND_TAGS.size() == CardData.Kind.size() and LevelUpScreen.CARD_COLORS.size() == CardData.Kind.size(),
			"il genere gemma è in fondo, e ha nome e colore")


func _check_options() -> void:
	var wrong: Array = []
	var count: int = 0
	for monster: int in 3:
		var expected: Array = []
		for move: TechniqueData in _moves_of(monster):
			for gem: MoveGemData in LinkRules.useful_gems(move, CONFIG):
				if gem.id != GEM.DOUBLE or not LinkRules.second_characters(move, CONFIG).is_empty():
					expected.append([move, gem.id])
		var got: Array = _progression.gem_options_of(monster).map(func(option: Array) -> Array: return [option[0], (option[1] as MoveGemData).id])
		count += got.size()
		if got != expected:
			wrong.append([monster, got, expected])
	_check(wrong.is_empty() and count > 6, "gem_options_of: per ogni mossa le gemme che le servono (%d)" % count, wrong)
	var move: TechniqueData = _moves_of(0)[0]
	var index: int = _index(0, move)
	_squad.set_gem(index, _double(move))
	var ids: Array = _progression.gem_options_of(0).filter(func(option: Array) -> bool: return option[0] == move).map(func(option: Array) -> int: return (option[1] as MoveGemData).id)
	_check(not ids.has(GEM.DOUBLE) and not ids.is_empty(), "senza quella che la mossa ha già", ids)
	_squad.set_gem(index, null)


func _check_shares_and_cards() -> void:
	var shares: PackedFloat32Array = _progression._kind_shares()
	var right: bool = shares.size() == SHARES_ON.size()
	for kind: int in mini(shares.size(), SHARES_ON.size()):
		right = right and _near(shares[kind], SHARES_ON[kind])
	_check(right, "le quote coi colpi legati: 15, 25, 15, 15, 10 e gemma 20 (sul 60%)", shares)
	# Una mossa per mostro ha già una gemma: non va riproposta.
	for monster: int in 3:
		var move: TechniqueData = _moves_of(monster)[0]
		var useful: Array[MoveGemData] = LinkRules.useful_gems(move, CONFIG)
		_squad.set_gem(_index(monster, move), useful[useful.size() - 1])
	_progression._any_card_chosen = true
	var counts: PackedInt32Array = PackedInt32Array()
	counts.resize(CardData.Kind.size())
	var total: int = 0
	var wrong: PackedStringArray = PackedStringArray()
	var doubles: int = 0
	var seconds: Dictionary = {}
	var short: int = 0
	var repeated: int = 0
	var names: bool = true
	for n: int in DRAWS:
		var offer: Array[CardData] = _progression._draw([])
		if offer.size() != 3:
			short += 1
		for k: int in offer.size():
			var card: CardData = offer[k]
			total += 1
			counts[card.kind] += 1
			for m: int in k:
				if offer[m].source() == card.source() and offer[m].monster == card.monster:
					repeated += 1
			if card.kind != CardData.Kind.GEM:
				continue
			var what: String = _wrong_with(card)
			if what != "" and wrong.size() < 5:
				wrong.append(what)
			if card.gem != null and card.gem.id == GEM.DOUBLE:
				doubles += 1
				seconds[card.gem.second] = true
			names = names and card.gem != null and card.log_name().contains(card.gem.display_name) and card.log_name().contains(card.technique.display_name)
	var far: PackedStringArray = PackedStringArray()
	for kind: int in CardData.Kind.size():
		var measured: float = float(counts[kind]) / total
		if absf(measured - SHARES_ON[kind]) > TOLERANCE:
			far.append("%d: %.3f invece di %.3f" % [kind, measured, SHARES_ON[kind]])
	_check(far.is_empty(), "%d proposte: le quote entro 2 punti (gemma %.3f)" % [DRAWS, float(counts[CardData.Kind.GEM]) / total], far)
	_check(wrong.is_empty(), "mai una gemma inutile, mai quella che ha già, mai a chi è in riserva", wrong)
	_check(short == 0 and repeated == 0, "sempre tre carte, mai due volte la stessa allo stesso mostro", [short, repeated])
	_check(doubles > 0 and seconds.size() > 3, "Doppia natura esce con secondi caratteri diversi", [doubles, seconds.size()])
	_check(names, "il nome per il registro dice gemma e mossa")
	_check(_gem_file(GEM.DOUBLE).second == null, "il file di Doppia natura non si sporca")
	for monster: int in 3:
		_squad.set_gem(_index(monster, _moves_of(monster)[0]), null)


func _check_first_choice() -> void:
	var missing: int = 0
	var places: Dictionary = {}
	var short: int = 0
	var repeated: int = 0
	var same_when_there: int = 0
	var there: int = 0
	var changed_more: int = 0
	for n: int in 600:
		seed(5000 + n)
		_progression._any_card_chosen = true
		var natural: Array[CardData] = _progression._draw([])
		seed(5000 + n)
		_progression._any_card_chosen = false
		var forced: Array[CardData] = _progression._draw([])
		var gems: Array = _gems_of(forced)
		if gems.is_empty():
			missing += 1
		if forced.size() != 3:
			short += 1
		for k: int in forced.size():
			for m: int in k:
				if forced[m].source() == forced[k].source() and forced[m].monster == forced[k].monster:
					repeated += 1
		if not _gems_of(natural).is_empty():
			there += 1
			same_when_there += 1 if _signature_of(natural) == _signature_of(forced) else 0
		elif gems.size() == 1:
			places[forced.find(gems[0])] = int(places.get(forced.find(gems[0]), 0)) + 1
		else:
			changed_more += 1
	_check(missing == 0, "prima della prima scelta c'è sempre una gemma", missing)
	_check(short == 0 and repeated == 0, "sempre tre carte diverse", [short, repeated])
	_check(there > 50 and same_when_there == there, "se il sorteggio ne ha già una, non se ne aggiunge un'altra", [same_when_there, there])
	_check(changed_more == 0 and places.size() == 3 and places.values().all(func(times: int) -> bool: return times > 60), "quella aggiunta è una sola, in un posto a caso", places)
	_progression._any_card_chosen = false


func _check_level_up() -> void:
	seed(7)
	_progression._any_card_chosen = false
	_progression._gain(_progression._needed() - _progression.xp)
	await _frames(3)
	_check(_offer.size() == 3 and not _gems_of(_offer).is_empty(), "primo level-up: tre carte, con una gemma")
	var every: bool = true
	for n: int in 2:
		_progression.on_reroll_requested()
		await _frames(3)
		every = every and _offer.size() == 3 and not _gems_of(_offer).is_empty()
	_check(every, "anche rimescolando due volte")
	var card: CardData = _gems_of(_offer)[0]
	var index: int = _index(card.monster, card.technique)
	var shown: Array[ChoiceCard] = _screen.shown_cards()
	var place: int = _offer.find(card)
	_check(shown.size() == 3 and shown[place].facts == card.facts and _fits(shown), "la schermata la mostra, e le scritte stanno nel bordo")
	_progression.on_card_picked(place)
	await _frames(3)
	var held: MoveGemData = _squad._technique_gems[index]
	_check(held == card.gem, "presa, la Squadra mette proprio quella gemma sulla mossa", [card.gem.display_name, held])
	_check(_progression._any_card_chosen, "fatta la prima scelta, la gemma non è più obbligatoria")
	var line: String = ", ".join(_log_node._gem_cards)
	_check(line.contains(card.gem.display_name) and line.contains(card.technique.display_name), "il registro di playtest scrive la gemma presa", line)


# Se le scritte delle fasce stanno tutte nel loro posto.
func _fits(cards: Array[ChoiceCard]) -> bool:
	var fine: bool = true
	for card: ChoiceCard in cards:
		for text: Array in card.measured_texts():
			if float(text[2]) > float(text[3]) + 0.5 or String(text[0]).ends_with("…"):
				print("      \"%s\" a %d è largo %.0f, ha %.0f" % text)
				fine = false
	return fine


func _check_apply() -> void:
	# La mossa con più potenziamenti possibili del primo mostro: tre tipi.
	var move: TechniqueData = null
	var kinds: Array = []
	for candidate: TechniqueData in _moves_of(0):
		var options: Array = _progression.squad_config.move_upgrades.options_for(candidate, {})
		if options.size() > kinds.size():
			move = candidate
			kinds = options
	var index: int = _index(0, move)
	_squad.set_gem(index, null)
	var had: int = (_squad._technique_upgrades[index] as Dictionary).size()
	for kind: MoveUpgradeData in kinds.slice(0, 3 - had):
		var upgrade: CardData = CardData.upgrade_card(move, kind.id, 0)
		_progression.card_applied.emit(upgrade)
		await _frames(2)
	var upgrades: Dictionary = (_squad._technique_upgrades[index] as Dictionary).duplicate()
	_check(upgrades.size() == 3 and _progression.gem_options_of(0).any(func(option: Array) -> bool: return option[0] == move), "con 3 tipi di potenziamento la mossa può ancora prendere una gemma", upgrades)
	var double: MoveGemData = _double(move)
	var first: CardData = _card_for(0, move, double)
	var facts: ChoiceFacts = first.facts
	_check(facts.tag == "GEMMA" and facts.title == move.display_name and facts.subtitle == "Doppia natura" and facts.duel == "Nel duello non vale",
			"la carta: GEMMA, il nome della mossa, il nome della gemma, \"Nel duello non vale\"", facts.summary())
	_check(facts.rows.size() == 1 and facts.rows[0] == PackedStringArray(["GEMMA", "nessuna", "Doppia natura", "+ %s" % double.second.display_name]),
			"\"nessuna ▶ Doppia natura\", col secondo carattere", facts.rows)
	_check(facts.sentence.contains(double.price_text) and facts.sentence.contains(double.second.display_name) and facts.sentence.contains(double.second.when_text) and facts.sentence.contains(double.second.text),
			"la frase dice il prezzo e il secondo carattere con quando vale", facts.sentence)
	_progression.card_applied.emit(first)
	await _frames(2)
	var held: MoveGemData = _squad._technique_gems[index]
	_check(held != null and held.id == GEM.DOUBLE and held.second == double.second, "la Squadra applica proprio quel secondo carattere")
	_check(not _progression.gem_options_of(0).any(func(option: Array) -> bool: return option[0] == move and (option[1] as MoveGemData).id == GEM.DOUBLE), "e la progressione lo sa: niente Doppia natura due volte sulla stessa mossa")
	var loan: MoveGemData = _gem_file(GEM.LOAN)
	var second: CardData = _card_for(0, move, loan)
	_check(second.facts.rows[0] == PackedStringArray(["GEMMA", "Doppia natura", "Prestito", ""]) and second.facts.sentence.contains(loan.price_text) and second.facts.sentence.begins_with("Non costa Focus"),
			"una seconda gemma: \"Doppia natura ▶ Prestito\"", second.facts.summary())
	# Le gemme di tutta la squadra come devono restare: cambia solo questo posto.
	# Un'altra mossa può avere già un Prestito suo, preso al level-up di prima.
	var expected: Array[MoveGemData] = _squad._technique_gems.duplicate()
	expected[index] = loan
	_progression.card_applied.emit(second)
	await _frames(2)
	_check(_squad._technique_gems[index] == loan and _squad._technique_upgrades[index] == upgrades, "prende il posto della vecchia e lascia i potenziamenti", _squad._technique_upgrades[index])
	_check(_squad._technique_gems == expected, "solo su quella mossa", _squad._technique_gems.map(func(gem: MoveGemData) -> String: return gem.display_name if gem != null else "-"))


# Ogni mossa del gioco con ogni gemma (e ogni secondo carattere) sulla fascia,
# normale e bassa: niente fuori dal bordo, niente tagliato coi puntini.
func _check_long_texts() -> void:
	var moves: Array[TechniqueData] = []
	for path: String in _move_paths("res://data/moves"):
		var move: TechniqueData = load(path) as TechniqueData
		if move != null:
			moves.append(move)
	for compact: bool in [false, true]:
		var bad: PackedStringArray = PackedStringArray()
		var tried: int = 0
		for move: TechniqueData in moves:
			var gems: Array[MoveGemData] = []
			for gem: MoveGemData in LinkRules.useful_gems(move, CONFIG):
				if gem.id != GEM.DOUBLE:
					gems.append(gem)
					continue
				for second: MoveCharacterData in LinkRules.second_characters(move, CONFIG):
					gems.append(_double(move, second))
			for gem: MoveGemData in gems:
				var card: CardData = _gem_card().make_offer(0, "Scintillo", null, 30)
				card.technique = move
				card.gem = gem
				_progression._describe_gem(card)
				var facts: ChoiceFacts = _progression.facts_of(card)
				# La gemma di prima col nome lungo.
				facts.rows[0][1] = _gem_file(GEM.DOUBLE).display_name
				var ribbon: ChoiceRibbon = ChoiceRibbon.new()
				ribbon.compact = compact
				ribbon.setup("1", Color.WHITE, null, facts)
				tried += 1
				var texts: Array = ribbon.measured_texts()
				# Il prezzo si legge grande come "Nel duello non vale".
				if not texts.any(func(text: Array) -> bool: return String(text[0]).contains(gem.price_text) and int(text[1]) >= 16) and bad.size() < 6:
					bad.append("%s / %s: il prezzo è piccolo o manca" % [move.display_name, gem.display_name])
				for text: Array in texts:
					if (float(text[2]) > float(text[3]) + 0.5 or String(text[0]).ends_with("…")) and bad.size() < 6:
						bad.append("%s / %s: \"%s\" a %d, %.0f su %.0f" % [move.display_name, gem.display_name, text[0], text[1], text[2], text[3]])
				ribbon.free()
		_check(tried > 500 and bad.is_empty(), "%d carte gemma possibili, fascia %s: le scritte stanno nel bordo" % [tried, "bassa" if compact else "normale"], bad)


func _check_no_gem() -> void:
	var bare: LinksConfig = CONFIG.duplicate() as LinksConfig
	var none: Array[MoveGemData] = []
	bare.gems = none
	_progression.links_config = bare
	_progression._any_card_chosen = false
	var fine: bool = true
	for n: int in 300:
		var offer: Array[CardData] = _progression._draw([])
		fine = fine and offer.size() == 3 and _gems_of(offer).is_empty() and offer.all(func(card: CardData) -> bool: return card != null)
	_check(_progression.gem_options_of(0).is_empty() and fine, "nessuna gemma possibile: tre carte normali, anche al primo level-up")
	_progression.links_config = CONFIG


func _check_off_links() -> void:
	_progression.links_config = null
	_progression._any_card_chosen = false
	var shares: PackedFloat32Array = _progression._kind_shares()
	var right: bool = shares.size() == SHARES_OFF.size()
	for kind: int in mini(shares.size(), SHARES_OFF.size()):
		right = right and _near(shares[kind], SHARES_OFF[kind])
	_check(right, "spenti: le quote di prima", shares)
	var gems: int = 0
	for n: int in 300:
		gems += _gems_of(_progression._draw([])).size()
	_check(gems == 0 and _progression.gem_options_of(0).is_empty() and not _progression._candidates().any(func(entry: Dictionary) -> bool: return (entry.card as CardData).kind == CardData.Kind.GEM),
			"spenti: la carta gemma non è fra le candidate", gems)
	var bare: CardData = _progression._make_offer({card = _gem_card(), monster = 0, weight = 1.0})
	bare.facts = _progression.facts_of(bare)
	_check(bare.gem == null and bare.facts.tag == "GEMMA" and bare.facts.sentence != "", "spenti: il file della carta si legge lo stesso", bare.facts.summary())
	_progression.links_config = CONFIG


# Lascia finire le scelte aperte, per ripartire da zero.
func _close_offers() -> void:
	var left: int = 10
	while _progression._choosing and left > 0:
		left -= 1
		_progression.on_card_picked(_progression._offer.find_custom(func(card: CardData) -> bool: return card.kind == CardData.Kind.TAMER or card.kind == CardData.Kind.REACTION or card.kind == CardData.Kind.STAT))
		await _frames(3)


# La prima mossa di catalogo del mostro: le firme non si tolgono.
func _catalog_move(monster: int) -> TechniqueData:
	var signatures: Array[TechniqueData] = _squad.signatures_of(monster)
	return _moves_of(monster).filter(func(move: TechniqueData) -> bool: return not signatures.has(move))[0]


func _level_up_now() -> void:
	_progression._gain(_progression._needed() - _progression.xp)


func _other_card(file: String) -> CardData:
	var card: CardData = load("res://data/cards/%s.tres" % file) as CardData
	card.facts = _progression.facts_of(card)
	return card


func _points_at(card: CardData, monster: int, move: TechniqueData) -> bool:
	return card.monster == monster and card.technique == move and (card.kind == CardData.Kind.GEM or card.kind == CardData.Kind.UPGRADE)


# Due livelli in attesa: "mossa nuova" coi posti pieni, e la mossa si sostituisce
# quando la proposta dopo è già pescata.
func _check_stale_after_replace() -> void:
	var moves: MovesSystem = _game.get_node("MovesSystem")
	while _moves_of(0).size() < _progression.squad_config.move_slots:
		_squad.on_move_learned(0, _progression.new_moves_of(0)[0], null)
	await _frames(3)
	var announced: Array[int] = [0]
	var count: Callable = func(_l: int, _c: Array[CardData], _t: PackedStringArray, _r: int) -> void: announced[0] += 1
	_progression.cards_offered.connect(count)
	seed(11)
	_progression._any_card_chosen = true
	_level_up_now()
	_level_up_now()
	await _frames(3)
	var fresh: CardData = _progression._make_offer({card = load("res://data/cards/mossa_nuova.tres"), monster = 0, weight = 1.0})
	_progression._offer[0] = fresh
	_progression.on_card_picked(0)
	await _frames(3)
	var victim: TechniqueData = _catalog_move(0)
	var upgrade: CardData = CardData.upgrade_card(victim, (_progression.squad_config.move_upgrades.options_for(victim, {})[0] as MoveUpgradeData).id, 0)
	upgrade.facts = _progression.facts_of(upgrade)
	var kept: CardData = _other_card("tempra")
	_progression._offer[0] = _card_for(0, victim, _gem_file(GEM.LOAN))
	_progression._offer[1] = upgrade
	_progression._offer[2] = kept
	var rerolls: int = _progression._rerolls_left
	var before: int = announced[0]
	_check(moves.is_open() and _progression._choosing, "coi posti pieni si sceglie quale mossa lasciare, con la proposta dopo già pescata")
	moves.on_replace_chosen(victim)
	await _frames(3)
	var offer: Array[CardData] = _progression._offer
	_check(not _moves_of(0).has(victim) and offer.size() == 3 and not offer.any(func(card: CardData) -> bool: return _points_at(card, 0, victim)),
			"sostituita la mossa, nessuna carta la nomina più (gemma e potenziamento ripescati)", offer.map(func(card: CardData) -> String: return card.log_name()))
	_check(offer[2] == kept and _progression._rerolls_left == rerolls and announced[0] == before + 1 and _screen.shown_cards().size() == 3,
			"la carta buona resta al suo posto, le rimescolate non calano, la proposta è riannunciata", [announced[0] - before, rerolls, _progression._rerolls_left])
	_check(offer[0].source() != offer[1].source() or offer[0].monster != offer[1].monster, "senza doppioni")
	_progression.cards_offered.disconnect(count)
	await _close_offers()


# La proposta della mossa si apre sopra le carte (mosse a livello): prima della
# prima scelta la gemma resta assicurata.
func _check_stale_at_first_level() -> void:
	var fine: bool = true
	var detail: Array = []
	for n: int in 4:
		seed(100 + n)
		_progression._any_card_chosen = false
		_level_up_now()
		await _frames(3)
		var victim: TechniqueData = _catalog_move(0)
		var keep_a: CardData = _other_card("tempra")
		var keep_b: CardData = _other_card("respiro")
		_progression._offer[0] = _card_for(0, victim, _gem_file(GEM.LOAN))
		_progression._offer[1] = keep_a
		_progression._offer[2] = keep_b
		_squad.on_move_learned(0, _progression.new_moves_of(0)[0], victim)
		await _frames(3)
		var offer: Array[CardData] = _progression._offer
		var good: bool = offer.size() == 3 and offer[1] == keep_a and offer[2] == keep_b and offer[0].kind == CardData.Kind.GEM and not _points_at(offer[0], 0, victim)
		fine = fine and good
		if not good:
			detail = offer.map(func(card: CardData) -> String: return card.log_name())
		await _close_offers()
	_check(fine, "prima della prima scelta: la gemma ripescata è ancora una gemma, di una mossa che c'è", detail)


func _check_stale_other_ways() -> void:
	_progression._any_card_chosen = true
	_level_up_now()
	await _frames(3)
	# La mossa della carta "mossa nuova" arriva intanto per un'altra strada.
	var learned: CardData = _progression._make_offer({card = load("res://data/cards/mossa_nuova.tres"), monster = 0, weight = 1.0})
	_progression._offer[0] = learned
	_squad.on_move_learned(0, learned.technique, _catalog_move(0))
	await _frames(3)
	_check(_moves_of(0).has(learned.technique) and _progression._offer.size() == 3 and not _progression._offer.has(learned), "una \"mossa nuova\" che il mostro ha già imparato si ripesca")
	# Il mostro se ne va (patto).
	var gone: CardData = _progression._make_offer({card = load("res://data/cards/allenamento.tres"), monster = 2, weight = 1.0})
	var move: TechniqueData = _moves_of(2)[0]
	var gem: CardData = _card_for(2, move, _gem_file(GEM.LOAN))
	_progression._offer[0] = gone
	_progression._offer[1] = gem
	_squad.replace_monster(2, load("res://data/monsters/talpa_geode.tres") as MonsterData, 1, null)
	await _frames(3)
	_check(_progression._offer.size() == 3 and not _progression._offer.has(gone) and not _progression._offer.has(gem), "via il mostro, via le sue carte",
			_progression._offer.map(func(card: CardData) -> String: return card.log_name()))
	await _close_offers()


func _check_signature_gem() -> void:
	_squad.on_stage_change_requested(1, 1, null)
	await _frames(3)
	var signatures: Array[TechniqueData] = _squad.signatures_of(1)
	var move: TechniqueData = signatures[0] if not signatures.is_empty() else null
	var options: Array = _progression.gem_options_of(1).filter(func(option: Array) -> bool: return option[0] == move)
	_check(move != null and not options.is_empty(), "le carte possono dare una gemma a una firma", [move.display_name if move != null else "?", options.size()])
	if options.is_empty():
		return
	var card: CardData = _card_for(1, move, options[options.size() - 1][1])
	_progression.card_applied.emit(card)
	await _frames(3)
	_check(_squad._technique_gems[_index(1, move)] == card.gem, "e la Squadra la mette sulla firma")


# F9 (debug): una gemma a caso su una mossa di chi è in campo, come da una carta.
func _check_debug_key() -> void:
	await _close_offers()
	var wrong: Array = []
	var moves: Dictionary = {}
	var kinds: Dictionary = {}
	for n: int in 40:
		var before: Array[MoveGemData] = _squad._technique_gems.duplicate()
		await _key(KEY_F9)
		var changed: Array = range(before.size()).filter(func(k: int) -> bool: return _squad._technique_gems[k] != before[k])
		if changed.size() != 1:
			wrong.append([n, changed])
			continue
		var k: int = changed[0]
		var gem: MoveGemData = _squad._technique_gems[k]
		var useful: Array = LinkRules.useful_gems(_squad._technique_sources[k], CONFIG).map(func(one: MoveGemData) -> int: return one.id)
		if not useful.has(gem.id) or _squad._is_out(_squad._technique_owner[k]) or (before[k] != null and before[k].id == gem.id) or (gem.id == GEM.DOUBLE) != (gem.second != null):
			wrong.append([n, k, gem.display_name])
		moves[k] = true
		kinds[gem.id] = true
	_check(wrong.is_empty(), "F9: ogni volta una gemma permessa su una mossa sola di chi è in campo", wrong)
	_check(moves.size() > 3 and kinds.size() > 3, "a caso", [moves.keys(), kinds.keys()])
	var gems: Array[MoveGemData] = _squad._technique_gems.duplicate()
	_level_up_now()
	await _key(KEY_F9)
	_check(_progression._choosing and _squad._technique_gems == gems, "con le carte aperte non fa niente")
	await _close_offers()
	gems = _squad._technique_gems.duplicate()
	turn_off(_game)
	await _key(KEY_F9)
	_check(_squad._technique_gems == gems, "coi colpi legati spenti nemmeno")
	turn_on(_game, CONFIG)


# La carta di un potenziamento su una mossa con la gemma: "prima ▶ dopo" sono il
# danno e la ricarica che la mossa ha davvero quando parte.
func _check_upgrade_numbers() -> void:
	_hurry()
	_enemies(_ring(_at(6.0), 3))
	var real: Array[Dictionary] = []
	_squad.technique_launched.connect(func(slot: int, live: TechniqueData, _o: Vector2, _a: Vector2, _b: Vector2) -> void:
		real.append({damage = _progression._move_number("damage", live.damage), cooldown = _progression._move_number("cooldown", _squad._cooldown_left[slot])}))
	for id: MoveGemData.Id in [GEM.STUBBORN, GEM.RELAY, GEM.FOURTH, GEM.LONG_THREAD, GEM.DOUBLE_KNOT]:
		_give(0, [FLARE])
		_squad.set_gem(_index(0, FLARE), _gem_file(id))
		var wrong: Array = []
		var cards: int = 0
		for kind: MoveUpgradeData in _progression.squad_config.move_upgrades.kinds:
			for property: String in ["damage", "cooldown"]:
				if not kind.properties.has(property):
					continue
				cards += 1
				var card: CardData = CardData.upgrade_card(FLARE, kind.id, 0)
				card.upgrade_times = 1
				var row: PackedStringArray = _progression.facts_of(card).rows[0]
				real.clear()
				await _burst([[FLARE, _at(6.0)]])
				_progression.card_applied.emit(card)
				await _frames(2)
				await _burst([[FLARE, _at(6.0)]])
				if row[1] != real[0][property] or row[2] != real[1][property]:
					wrong.append([row, real.map(func(launch: Dictionary) -> String: return launch[property])])
		_check(wrong.is_empty() and cards == 2, "potenziamento su una mossa con %s: la carta dice il danno e la ricarica veri" % _gem_file(id).display_name, wrong)


# --- Le schermate -----------------------------------------------------------------

func _shoot(folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	# La mossa col nome più lungo e il secondo carattere con la frase più lunga.
	var longest: TechniqueData = null
	for path: String in _move_paths("res://data/moves"):
		var move: TechniqueData = load(path) as TechniqueData
		if move != null and move.character != null and move.strikes_at_launch() and (longest == null or move.display_name.length() > longest.display_name.length()):
			longest = move
	var seconds: Array[MoveCharacterData] = LinkRules.second_characters(longest, CONFIG)
	var wordiest: MoveCharacterData = seconds[0]
	for second: MoveCharacterData in seconds:
		if second.text.length() + second.when_text.length() > wordiest.text.length() + wordiest.when_text.length():
			wordiest = second
	var given: Array[TechniqueData] = [longest]
	_give(1, given)
	await _frames(4)
	_squad.set_gem(_index(1, longest), _gem_file(GEM.FOURTH))
	await _frames(2)
	_progression._gain(_progression._needed() - _progression.xp)
	await _frames(3)
	var double: CardData = _card_for(1, longest, _double(longest, wordiest))
	var move: TechniqueData = _moves_of(0)[0]
	var knot: CardData = _card_for(0, move, _gem_file(GEM.FOURTH))
	var recall: CardData = _card_for(2, _moves_of(2)[0], _gem_file(GEM.RECALL))
	await _photo(folder + "/gemma.png", [double, knot, recall] as Array[CardData], 0)
	await _photo(folder + "/gemma_semplice.png", [double, knot, recall] as Array[CardData], 2)
	# Con due carte "mossa nuova" le fasce diventano basse.
	var cards: Array[CardData] = [double]
	for slot: int in [0, 2]:
		var fresh: CardData = _progression._make_offer({card = load("res://data/cards/mossa_nuova.tres"), monster = slot, weight = 1.0})
		fresh.facts = _progression.facts_of(fresh)
		cards.append(fresh)
	await _photo(folder + "/gemma_basse.png", cards, 0)
	# Una sola gemma fra carte senza la frase del duello: le fasce alte.
	var tall: Array[CardData] = [double]
	for file: String in ["lezione", "tempra"]:
		var other: CardData = _progression._make_offer({card = load("res://data/cards/%s.tres" % file), monster = 0 if file == "lezione" else -1, weight = 1.0})
		other.facts = _progression.facts_of(other)
		tall.append(other)
	await _photo(folder + "/gemma_alta.png", tall, 0)
	get_tree().quit(0)


func _move_paths(folder: String) -> PackedStringArray:
	var paths: PackedStringArray = PackedStringArray()
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(".tres"):
			paths.append(folder + "/" + file)
	for sub: String in DirAccess.get_directories_at(folder):
		paths.append_array(_move_paths(folder + "/" + sub))
	return paths


func _photo(path: String, cards: Array[CardData], highlighted: int) -> void:
	var targets: PackedStringArray = PackedStringArray()
	targets.resize(cards.size())
	_screen.on_cards_offered(2, cards, targets, 2)
	await _frames(2)
	_screen._show_highlight(highlighted, false)
	await get_tree().create_timer(0.9).timeout
	print("%s: scritte nel bordo %s, fasce basse %s" % [path, _fits(_screen.shown_cards()), (_screen.shown_cards()[0] as ChoiceRibbon).compact])
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
