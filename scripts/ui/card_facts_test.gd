extends Node
## Prova delle carte del level-up nuove (schermate di scelta, passo P1 del
## piano in docs/DIARIO.md), col gioco vero: squadra Scintillo, Gocciolo,
## Ciottolo, progressione, schermata delle carte. Controlla:
## 1. i fatti di ogni carta di data/cards (genere, titolo, righe coi numeri);
## 2. che il numero "dopo" scritto sulla carta sia quello che il gioco applica
##    davvero (potenziamenti delle mosse, domatore, reazioni, statistica,
##    livello, esperienza), e che la carta dopo riparta dal valore nuovo;
## 3. la schermata: fascia, tre schede, scritte che stanno nel bordo anche con
##    testi lunghissimi, scelta coi tasti e col clic, uscita delle schede,
##    rimescolata, striscia dei mostri non coperta dal velo.
## Scena: scenes/tests/test_card_facts.tscn. Opzioni dopo "--":
## --quit-at-end (si chiude da sola, esce con 1 se qualcosa non torna);
## --pose=1 (tre carte di generi diversi, ferme), --pose=2 (testi lunghissimi)
## --pose=3 (come la 1, col mouse sulla seconda) --pose=4 (tre mosse nuove) e --pose=5 (la carta del domatore);
## con lo schermo, --shot=<file> salva la foto e chiude.

const SCINTILLO: int = 0
const CIOTTOLO: int = 2
## Secondi (veri) di attesa massima per un evento.
const WAIT_LIMIT: float = 5.0

@onready var _progression: ProgressionSystem = $"../ProgressionSystem"
@onready var _squad: Squad = $"../Squad"
@onready var _tamer: Node = $"../Tamer"
@onready var _time: TimeSystem = $"../TimeSystem"
@onready var _horde: Horde = $"../Horde"
@onready var _levels: MonsterLevels = $"../MonsterLevels"
@onready var _screen: LevelUpScreen = $"../LevelUpScreen"
@onready var _hud: Hud = $"../Hud"
@onready var _learn: LearnMoveScreen = $"../LearnMoveScreen"

var _techniques: Array[TechniqueData] = []
var _owner_slots: PackedInt32Array = PackedInt32Array()
var _monster_level: Dictionary = {}  # slot -> [livello, esperienza, quanta ne serve]
var _offered: Array[CardData] = []
var _picked: Array[int] = []
var _rerolls: int = 0
var _checks: int = 0
var _failed: int = 0


func _ready() -> void:
	var pose: int = 0
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pose="):
			pose = int(arg.trim_prefix("--pose="))
	_squad.techniques_ready.connect(_on_techniques)
	_squad.techniques_changed.connect(_on_techniques)
	_levels.level_changed.connect(func(monster: int, level: int, xp: float, needed: float) -> void: _monster_level[monster] = [level, xp, needed])
	_progression.cards_offered.connect(func(_level: int, cards: Array[CardData], _targets: PackedStringArray, _rerolls_left: int) -> void: _offered = cards.duplicate())
	_screen.card_picked.connect(func(index: int) -> void: _picked.append(index))
	_screen.reroll_requested.connect(func() -> void: _rerolls += 1)
	# Niente nemici e niente level-up che arrivano da soli: li decide la prova.
	# (I nemici di partenza li mette l'orda, non la Run: sconfitti dai mostri
	# darebbero loro esperienza in mezzo ai controlli.)
	($"../RunSystem" as Node).process_mode = Node.PROCESS_MODE_DISABLED
	_horde.spawn_initial = false
	_progression.config = _progression.config.duplicate() as ProgressionConfig
	_progression.config.xp_per_enemy = 0.0
	await _frames(6)
	print("Prova delle carte nuove")
	if pose > 0:
		await _pose(pose)
		return
	_check_all_files()
	await _check_upgrades()
	await _check_tamer_and_reactions()
	await _check_monster_cards()
	await _check_screen()
	print("Carte nuove: %s (%d controlli%s)." % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON TORNA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


func _on_techniques(techniques: Array[TechniqueData], _owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_techniques = techniques
	_owner_slots = owner_slots


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failed += 1
	print("  %s %s" % ["ok" if ok else "NO", what])


func _frames(count: int) -> void:
	for n: int in count:
		await get_tree().process_frame


func _card(file: String) -> CardData:
	return load("res://data/cards/%s.tres" % file) as CardData


# Una carta come la proporrebbe la progressione a quel mostro (-1: a nessuno).
func _offer(card: CardData, slot: int) -> CardData:
	var offer: CardData = _progression._make_offer({card = card, monster = slot, weight = 1.0})
	offer.facts = _progression.facts_of(offer)
	return offer


# Sceglie la carta come fa la progressione quando il giocatore la prende.
func _apply(card: CardData) -> void:
	_progression._remember_card(card)
	_progression.card_applied.emit(card)
	await _frames(2)


# La mossa viva (in campo) di quel mostro che viene da quel file.
func _live_move(slot: int, file: TechniqueData) -> TechniqueData:
	var live: Array[TechniqueData] = _squad._techniques
	for k: int in live.size():
		if _squad._technique_owner[k] == slot and live[k] != null and live[k].source_file() == file:
			return live[k]
	return null


func _check_all_files() -> void:
	var files: PackedStringArray = PackedStringArray()
	for name: String in DirAccess.get_files_at("res://data/cards"):
		if name.ends_with(".tres"):
			files.append(name.trim_suffix(".tres"))
	var complete: int = 0
	var with_numbers: int = 0
	var value_cards: int = 0
	var value_ok: int = 0
	for file: String in files:
		var card: CardData = _card(file)
		var offer: CardData = _offer(card, SCINTILLO if card.is_monster_card() else -1)
		var facts: ChoiceFacts = offer.facts
		print("    %s: %s" % [file, facts.summary()])
		if facts.tag != "" and facts.title != "" and facts.who != "" and (not facts.rows.is_empty() or facts.sentence != ""):
			complete += 1
		if not facts.rows.is_empty():
			with_numbers += 1
		if card.kind == CardData.Kind.REACTION or card.kind == CardData.Kind.TAMER:
			value_cards += 1
			if facts.rows.size() == 1 and facts.rows[0][1] != "" and facts.rows[0][1] != facts.rows[0][2] and facts.rows[0][0] != "VALORE":
				value_ok += 1
			else:
				print("      NO: %s non ha un numero prima e dopo col suo nome" % file)
	_check(files.size() >= 37 and complete == files.size(), "le %d carte di data/cards hanno genere, titolo, a chi vanno e qualcosa da dire (%d)" % [files.size(), complete])
	_check(value_ok == value_cards and value_cards >= 32, "le %d carte di reazioni e domatore dicono il numero prima e dopo, col suo nome (%d)" % [value_cards, value_ok])
	_check(with_numbers >= files.size() - 2, "quasi tutte hanno almeno una riga di numeri (%d di %d)" % [with_numbers, files.size()])


func _check_upgrades() -> void:
	var rules: MoveUpgradesConfig = _progression.squad_config.move_upgrades
	var tried: int = 0
	var right: int = 0
	var pips_right: int = 0
	var done: PackedStringArray = PackedStringArray()
	for slot: int in 3:
		# Le possibilità si richiedono ogni volta: dopo tre tipi una mossa non ne prende altri.
		for round_number: int in 4:
			var option: Array = []
			for candidate: Array in _progression.upgrade_options_of(slot):
				var name: String = "%d/%s/%s" % [slot, (candidate[0] as TechniqueData).display_name, candidate[1].id]
				if candidate[1] is MoveUpgradeData and not done.has(name):
					option = candidate
					done.append(name)
					break
			if option.is_empty():
				break
			var move: TechniqueData = option[0]
			var kind: MoveUpgradeData = option[1]
			var offer: CardData = CardData.upgrade_card(move, kind.id, slot)
			offer.upgrade_times = int(option[2]) + 1
			offer.monster_name = "prova"
			var facts: ChoiceFacts = _progression.facts_of(offer)
			var live: TechniqueData = _live_move(slot, move)
			# I numeri che la carta dice, e quelli che la mossa ha dopo averla presa.
			var shown: PackedStringArray = PackedStringArray()
			for row: PackedStringArray in facts.rows:
				shown.append(row[2])
			var properties: PackedStringArray = PackedStringArray()
			for property: String in kind.properties:
				if properties.size() < ProgressionSystem.MAX_FACT_ROWS and property in live and absf(float(live.get(property))) > 0.0:
					properties.append(property)
			await _apply(offer)
			live = _live_move(slot, move)
			var real: PackedStringArray = PackedStringArray()
			for property: String in properties:
				real.append(_progression._move_number(property, float(live.get(property))))
			tried += 1
			if shown == real and not shown.is_empty():
				right += 1
			else:
				print("      NO: %s %s: la carta dice %s, in campo %s" % [move.display_name, kind.id, shown, real])
			if facts.pips_have == int(option[2]) and facts.pips_gain == 1 and facts.pips_max == kind.max_times and facts.tag == "POTENZIAMENTO" and facts.title == move.display_name:
				pips_right += 1
	_check(tried >= 8 and right == tried, "potenziamenti: il numero \"dopo\" della carta è quello che la mossa ha in campo dopo averla presa (%d di %d)" % [right, tried])
	_check(pips_right == tried, "e titolo, genere e tacche tornano (%d di %d)" % [pips_right, tried])
	# La seconda volta parte dal valore nuovo.
	var again: Array = _progression.upgrade_options_of(SCINTILLO).filter(func(option: Array) -> bool: return option[1] is MoveUpgradeData and int(option[2]) == 1)
	if not again.is_empty():
		var offer: CardData = CardData.upgrade_card(again[0][0], (again[0][1] as MoveUpgradeData).id, SCINTILLO)
		offer.upgrade_times = 2
		var facts: ChoiceFacts = _progression.facts_of(offer)
		var live: TechniqueData = _live_move(SCINTILLO, again[0][0])
		var property: String = ""
		for candidate: String in (again[0][1] as MoveUpgradeData).properties:
			if candidate in live and absf(float(live.get(candidate))) > 0.0:
				property = candidate
				break
		_check(facts.rows[0][1] == _progression._move_number(property, float(live.get(property))) and facts.pips_have == 1, "la seconda carta dello stesso tipo parte dal valore di adesso (%s → %s) e ha già una tacca" % [facts.rows[0][1], facts.rows[0][2]])
	# Un'alterazione: la frase, la famiglia e i tipi della mossa.
	for option: Array in _progression.upgrade_options_of(SCINTILLO):
		if option[1] is MoveAlterationData:
			var alteration: MoveAlterationData = option[1]
			var offer: CardData = CardData.upgrade_card(option[0], alteration.id, SCINTILLO)
			offer.alteration = alteration
			offer.description = "una frase"
			offer.upgrade_times = 1
			var facts: ChoiceFacts = _progression.facts_of(offer)
			_check(facts.tag.begins_with("ALTERAZIONE · ") and facts.rows.is_empty() and facts.sentence == "una frase" and facts.pips_max == rules.max_kinds_per_move and facts.pips_gain == 1,
					"alterazione: genere con la famiglia (\"%s\"), la frase nel foglietto, i tipi della mossa a tacche (%d+1 di %d)" % [facts.tag, facts.pips_have, facts.pips_max])
			break


func _check_tamer_and_reactions() -> void:
	# Domatore: vita massima, Focus massimo, ricarica del Focus, velocità.
	var tempra: CardData = _offer(_card("tempra"), -1)
	var before_hp: int = _tamer.data.max_hp
	_check(tempra.facts.rows[0][1] == str(before_hp) and tempra.facts.rows[0][0] == "VITA MASSIMA", "Tempra: parte dalla vita massima vera (%s → %s)" % [tempra.facts.rows[0][1], tempra.facts.rows[0][2]])
	await _apply(tempra)
	_check(str(_tamer.data.max_hp) == tempra.facts.rows[0][2], "presa, il domatore ha %d di vita massima, come diceva" % _tamer.data.max_hp)
	var tempra_again: CardData = _offer(_card("tempra"), -1)
	_check(tempra_again.facts.rows[0][1] == str(_tamer.data.max_hp), "la Tempra dopo riparte da lì (%s → %s)" % [tempra_again.facts.rows[0][1], tempra_again.facts.rows[0][2]])
	var wide: CardData = _offer(_card("focus_ampio"), -1)
	await _apply(wide)
	_check(ChoiceFacts.number(_time.config.focus_max) == wide.facts.rows[0][2], "Focus ampio: %s → %s, e il Focus massimo ora è %s" % [wide.facts.rows[0][1], wide.facts.rows[0][2], ChoiceFacts.number(_time.config.focus_max)])
	var breath: CardData = _offer(_card("respiro"), -1)
	await _apply(breath)
	_check(ChoiceFacts.number(_time.config.focus_regen_per_second) == breath.facts.rows[0][2] and breath.facts.rows[0][3] == "+50%" and breath.facts.rows[0][0] == "FOCUS AL SECONDO", "Respiro: %s → %s (%s), come il Focus al secondo vero" % [breath.facts.rows[0][1], breath.facts.rows[0][2], breath.facts.rows[0][3]])
	# (Le carte del domatore restano il file: i fatti di prima vanno letti prima di riproporla.)
	var breath_said: String = breath.facts.rows[0][2]
	var breath_again: CardData = _offer(_card("respiro"), -1)
	_check(breath_again.facts.rows[0][1] == breath_said, "il Respiro dopo riparte dal valore nuovo (%s → %s)" % [breath_again.facts.rows[0][1], breath_again.facts.rows[0][2]])
	var step: CardData = _offer(_card("passo_svelto"), -1)
	await _apply(step)
	_check(ChoiceFacts.number(_tamer.data.move_speed) == step.facts.rows[0][2], "Passo svelto: %s → %s, come la velocità vera" % [step.facts.rows[0][1], step.facts.rows[0][2]])
	_check(tempra.facts.who == "Domatore" and tempra.facts.emblem.size() == 1 and tempra.facts.tag == "DOMATORE", "le carte del domatore dicono a chi vanno e hanno il loro emblema")
	# Reazioni: il numero vero è nella copia dell'orda.
	var right: int = 0
	var tried: int = 0
	for file: String in ["vapore_denso", "sabbie_larghe", "incendio_vasto", "ruggine_profonda", "oblio_profondo"]:
		var card: CardData = _offer(_card(file), -1)
		var index: int = _horde.type_chart.reactions.find(card.reaction)
		var before: float = _horde._reactions[index].get(card.property)
		var said_before: bool = card.facts.rows[0][1] == card.value_text(before)
		await _apply(card)
		var after: float = _horde._reactions[index].get(card.property)
		tried += 1
		if said_before and card.facts.rows[0][2] == card.value_text(after) and not is_equal_approx(before, after):
			right += 1
		else:
			print("      NO: %s dice %s → %s, l'orda ha %s → %s" % [file, card.facts.rows[0][1], card.facts.rows[0][2], card.value_text(before), card.value_text(after)])
	_check(right == tried, "reazioni: prima e dopo sono quelli della reazione vera nell'orda (%d di %d)" % [right, tried])
	var fog: CardData = _offer(_card("vapore_denso"), -1)
	_check(fog.facts.who.begins_with("Vapore · ") and fog.facts.emblem.size() == 2 and fog.facts.rows[0][0] == "DURATA" and fog.facts.rows[0][1].ends_with(" s"),
			"Vapore denso: a chi va (\"%s\"), due colori nell'emblema, \"%s %s → %s\"" % [fog.facts.who, fog.facts.rows[0][0], fog.facts.rows[0][1], fog.facts.rows[0][2]])


func _check_monster_cards() -> void:
	# Statistica: quanto hanno dato finora le carte.
	var stat: CardData = _offer(_card("esercizio"), CIOTTOLO)
	_check(stat.facts.rows[0][1] == "+0%" and stat.facts.rows[0][2] == "+%d%%" % roundi(stat.stat_bonus * 100.0) and stat.facts.tag == "STATISTICA", "statistica: \"%s %s → %s\"" % [stat.facts.rows[0][0], stat.facts.rows[0][1], stat.facts.rows[0][2]])
	await _apply(stat)
	var stat_again: CardData = _offer(_card("esercizio"), CIOTTOLO)
	stat_again.stat = stat.stat
	stat_again.facts = _progression.facts_of(stat_again)
	_check(stat_again.facts.rows[0][1] == stat.facts.rows[0][2], "la stessa statistica dopo riparte da %s" % stat_again.facts.rows[0][1])
	# Esperienza: quella vera del mostro, e il livello se lo fa salire.
	var info: Array = [_progression._monster_levels[CIOTTOLO], _progression._monster_xp[CIOTTOLO], _progression._monster_needed[CIOTTOLO]]
	var lesson: CardData = _offer(_card("lezione"), CIOTTOLO)
	_check(lesson.facts.rows[0][1] == "%d / %d" % [roundi(info[1]), roundi(info[2])], "esperienza: parte da quella vera di Ciottolo (%s → %s)" % [lesson.facts.rows[0][1], lesson.facts.rows[0][2]])
	await _apply(lesson)
	var after: Array = _monster_level[CIOTTOLO]
	var said: String = lesson.facts.rows[0][2]
	_check((said.begins_with("Liv. ") and int(after[0]) == int(info[0]) + 1) or said == "%d / %d" % [roundi(after[1]), roundi(after[2])], "presa, Ciottolo è dove diceva la carta (livello %d, %d / %d)" % [after[0], roundi(after[1]), roundi(after[2])])
	# Livello.
	var level_before: int = _progression._monster_levels[SCINTILLO]
	var training: CardData = _offer(_card("allenamento"), SCINTILLO)
	_check(training.facts.rows[0] == PackedStringArray(["LIVELLO", str(level_before), str(level_before + 1), ""]), "+1 livello: \"LIVELLO %s → %s\"" % [training.facts.rows[0][1], training.facts.rows[0][2]])
	await _apply(training)
	_check(int(_monster_level[SCINTILLO][0]) == level_before + 1, "preso, Scintillo è al livello %d" % _monster_level[SCINTILLO][0])
	# Mossa nuova: numeri della mossa e posti.
	var move: CardData = _offer(_card("mossa_nuova"), SCINTILLO)
	var slots: int = _progression.squad_config.move_slots
	_check(move.facts.tag == "MOSSA NUOVA" and move.facts.title == move.technique.display_name and move.facts.pips_label == "POSTI" and move.facts.pips_max == slots and not move.facts.rows.is_empty(),
			"mossa nuova: %s" % move.facts.summary())
	_check(move.facts.duel == TechniqueInfo.duel_line(move.technique) and not move.facts.sentence.contains("Nel duello") and move.description.contains(move.facts.duel), "mossa nuova: la frase del duello sta a parte, in fondo (\"%s\")" % move.facts.duel)
	# Coi colpi legati c'è anche il carattere, con la frase del duello.
	_progression.links_config = load("res://data/config/links.tres") as LinksConfig
	var linked: CardData = _offer(_card("mossa_nuova"), SCINTILLO)
	_progression.links_config = null
	var notes: String = TechniqueInfo.notes(linked.technique)
	_check(linked.facts.duel == notes and notes.begins_with("%s · %s · " % [TechniqueInfo.trains_line(linked.technique), linked.technique.character.display_name]) and linked.description.ends_with(notes) and not linked.facts.sentence.contains(linked.technique.character.text), "mossa nuova coi colpi legati: il carattere sopra la frase del duello (\"%s\")" % linked.facts.duel)


# Apre il level-up col tasto di debug e aspetta le carte.
func _open_level_up() -> bool:
	_offered.clear()
	var press: InputEventAction = InputEventAction.new()
	press.action = &"debug_level_up"
	press.pressed = true
	Input.parse_input_event(press)
	var waited: float = 0.0
	while _offered.is_empty() and waited < WAIT_LIMIT:
		await get_tree().process_frame
		waited += get_process_delta_time()
	var release: InputEventAction = InputEventAction.new()
	release.action = &"debug_level_up"
	Input.parse_input_event(release)
	await _frames(2)
	return not _offered.is_empty()


func _press_key(key: Key) -> void:
	for pressed: bool in [true, false]:
		_send_key(key, pressed)
		await _frames(2)


# Il tasto arriva al gioco subito, non al fotogramma dopo: chi chiama può
# guardare che cosa è successo in quello stesso istante.
func _send_key(key: Key, pressed: bool) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


# Le carte sono a caso: se quella scelta era una "mossa nuova" coi posti pieni
# si apre la proposta della mossa, che ferma tasti e clic. La prova la rifiuta
# (Esc se è sulla pagina Sostituisci, poi il tasto 3).
func _refuse_learning() -> void:
	await _frames(4)
	var tries: int = 0
	while _learn.shown_page() != "" and tries < 4:
		tries += 1
		await get_tree().create_timer(LearnMoveScreen.ACCEPT_DELAY + 0.1).timeout
		if _learn.shown_page() == "sostituisci":
			await _press_key(KEY_ESCAPE)
			await get_tree().create_timer(LearnMoveScreen.ACCEPT_DELAY + 0.1).timeout
		await _press_key(KEY_3)
		await _frames(4)


# Le scritte della carta com'è adesso, e da aperta.
func _all_fit(card: ChoiceSlab) -> bool:
	var bad: PackedStringArray = SlabChecks.wrong(card)
	for one: String in bad:
		print("      NO: ", one)
	return bad.is_empty()


# Ogni carta guardata a turno: tutte le scritte al loro posto, niente si tocca, niente sotto la squadra.
func _all_open(name_text: String) -> void:
	var fine: bool = true
	var strip: HudStrip = _hud.get("_strip")
	for k: int in _screen.shown_cards().size():
		_screen.list().point(k)
		var cards: Array[ChoiceSlab] = _screen.shown_cards()
		for n: int in cards.size():
			fine = _all_fit(cards[n]) and cards[n].lit == (n == k) and fine
			if n > 0:
				fine = fine and cards[n].get_rect().position.y >= cards[n - 1].get_rect().end.y + 20.0
		if _screen.list().bottom() > LevelUpScreen.CARDS_END:
			print("      NO: la fila arriva a %.0f" % _screen.list().bottom())
			fine = false
		var said: Rect2 = _screen.hero().words_rect()
		if said.end.x + 52.0 > LevelUpScreen.CARDS_AT.x - ChoiceSlab.RIM_OUT.x or said.intersects(strip.frame()):
			print("      NO: il nome a sinistra tocca qualcosa: %s, squadra %s" % [said, strip.frame()])
			fine = false
	_check(fine, "%s: guardate una per una, ognuna dice tutto e niente si copre (la fila arriva a %.0f)" % [name_text, _screen.list().bottom()])
	_screen.list().point(0)


func _check_screen() -> void:
	var opened: bool = await _open_level_up()
	var cards: Array[ChoiceSlab] = _screen.shown_cards()
	var with_facts: int = 0
	for card: CardData in _offered:
		if card.facts != null and card.facts.title != "":
			with_facts += 1
	_check(opened and cards.size() == 3 and with_facts == 3, "level-up vero: tre schede, ogni carta coi suoi fatti (%d)" % with_facts)
	_check(_screen.band_text().begins_with("LIVELLO ") and _screen._screen.visible, "la fascia dice \"%s\"" % _screen.band_text())
	# A sinistra si vede chi riceve la carta guardata: all'apertura la prima.
	var hero: ChoiceHero = _screen.hero()
	_check(_screen.highlighted() == 0 and cards[0].lit and not cards[1].lit and hero.shown_name() == _poster_name(cards[0]) and _is_pictured(cards[0]), "all'apertura si guarda la prima carta: a sinistra \"%s\"" % hero.shown_name())
	await _all_open("level-up vero")
	await get_tree().create_timer(ChoiceSlab.ENTER_SECONDS + LevelUpScreen.CARD_STAGGER * 3.0 + 0.1).timeout
	_check(cards[0].is_settled() and cards[2].is_settled() and is_equal_approx(cards[2].modulate.a, 1.0), "entrate una dopo l'altra, dopo un attimo sono tutte al loro posto")
	_check(cards[2].get_rect().end.x + ChoiceSlab.RIM_OUT.x <= get_viewport().get_visible_rect().size.x + 1.0, "le lastre stanno dentro lo schermo")
	# La squadra in basso resta fuori dal velo.
	var strip: HudStrip = _hud.get("_strip")
	var view: float = get_viewport().get_visible_rect().size.y
	_check(strip.frame().position.y >= view - LevelUpScreen.VEIL_ENDS_ABOVE and _screen.list().bottom() + ChoiceSlab.RIM_OUT.y < strip.frame().position.y, "il velo e le lastre finiscono sopra la squadra (comincia a %.0f)" % strip.frame().position.y)
	# Il mouse sulla terza: si apre lei, resta sotto il mouse, e a sinistra cambia chi la riceve.
	var third: Vector2 = cards[2].get_global_rect().get_center()
	await _hover(third)
	_check(_screen.highlighted() == 2 and cards[2].lit and not cards[0].lit and hero.shown_name() == _poster_name(cards[2]) and _is_pictured(cards[2]) and _screen.list().slab_at(third) == 2, "mouse sulla terza: si apre lei, a sinistra \"%s\"" % hero.shown_name())
	# W, S e le frecce guardano le altre; il giro ricomincia.
	await _press_key(KEY_S)
	var round_trip: bool = _screen.highlighted() == 0
	await _press_key(KEY_DOWN)
	round_trip = round_trip and _screen.highlighted() == 1
	await _press_key(KEY_W)
	_check(round_trip and _screen.highlighted() == 0, "W, S e frecce: si guarda un'altra carta, e dopo l'ultima si ricomincia")
	# Scelta col tasto 2: lo dice una volta, le schede escono su un piano a parte e poi spariscono.
	_picked.clear()
	var ghosts: Control = _screen.get_node("%Ghosts")
	_send_key(KEY_2, true)
	# Si guarda subito, senza aspettare fotogrammi: le schede uscite durano meno
	# di mezzo secondo, e su un computer lento pochi fotogrammi durano di più.
	var closed_at_once: bool = not _screen._open and ghosts.get_child_count() == 3 and _screen.shown_cards().is_empty()
	await _frames(2)
	_send_key(KEY_2, false)
	await _frames(2)
	_check(_picked == [1], "tasto 2: scelta la seconda carta (una volta sola)")
	_check(closed_at_once, "la schermata si chiude subito, le tre schede escono di scena")
	await get_tree().create_timer(ChoiceSlab.PICKED_SECONDS + 0.2).timeout
	_check(ghosts.get_child_count() == 0, "finita l'uscita non resta niente")
	await _refuse_learning()
	# Scelta col clic.
	await _open_level_up()
	await get_tree().create_timer(0.5).timeout
	_picked.clear()
	var at: Vector2 = _screen.shown_cards()[2].get_global_rect().get_center()
	await _hover(at)
	for pressed: bool in [true, false]:
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = at
		click.global_position = at
		get_viewport().push_input(click, true)
		await _frames(2)
	_check(_picked == [2], "clic sulla terza scheda: scelta la terza carta (aperta %s, schede %d, clic in %s)" % [_screen._open, _screen.shown_cards().size(), at])
	await get_tree().create_timer(0.6).timeout
	await _refuse_learning()
	# Rimescolata col tasto 4: le carte di prima cadono, ne arrivano altre.
	await _open_level_up()
	# Le schede di prima si riconoscono dal numero: dopo l'uscita non esistono più.
	var old_ids: Array[int] = []
	for card: ChoiceSlab in _screen.shown_cards():
		old_ids.append(card.get_instance_id())
	_rerolls = 0
	await _press_key(KEY_4)
	var fresh: Array[ChoiceSlab] = _screen.shown_cards()
	var all_new: bool = old_ids.size() == 3
	for card: ChoiceSlab in fresh:
		all_new = all_new and not old_ids.has(card.get_instance_id())
	_check(_rerolls == 1 and fresh.size() == 3 and all_new and _screen._open, "tasto 4: rimescolata, tre schede nuove (rimescolate %d, schede %d, aperta %s, mossa da imparare \"%s\")" % [_rerolls, fresh.size(), _screen._open, _learn.shown_page()])
	await _press_key(KEY_1)
	await get_tree().create_timer(0.6).timeout
	await _refuse_learning()
	# Tre carte "mossa nuova" insieme: tre descrizioni lunghe, e la rimescolata resta dov'è.
	var three: Array[CardData] = []
	for slot: int in [SCINTILLO, CIOTTOLO, SCINTILLO]:
		three.append(_offer(_card("mossa_nuova"), slot))
	_screen.on_cards_offered(9, three, PackedStringArray(["", "", ""]), 2)
	# Aperte dalla prova, non dalla progressione: che si sta scegliendo lo dice lei all'HUD.
	_hud.on_choosing_changed(true)
	await get_tree().create_timer(HudCurtain.FADE_SECONDS + 0.1).timeout
	await _all_open("tre mosse nuove")
	var reroll: ChoiceKey = _screen.reroll_key()
	_check(reroll.shown() == "4 Rimescola, ne restano 2" and reroll.enabled and reroll.get_global_rect().end.x <= get_viewport().get_visible_rect().size.x and reroll.get_global_rect().position.y > _screen.list().bottom() + ChoiceSlab.RIM_OUT.y, "in basso a destra \"%s\"" % reroll.shown())
	# Ogni file di carta del gioco, tre alla volta.
	var files: Array[CardData] = []
	for name_text: String in DirAccess.get_files_at("res://data/cards"):
		var card: CardData = _card(name_text.trim_suffix(".tres"))
		files.append(_offer(card, CIOTTOLO if card.kind in [CardData.Kind.LEVEL, CardData.Kind.EXPERIENCE, CardData.Kind.STAT, CardData.Kind.NEW_MOVE] else -1))
	var bad: PackedStringArray = PackedStringArray()
	for k: int in range(0, files.size(), 3):
		_screen.on_cards_offered(12, files.slice(k, k + 3), PackedStringArray(["", "", ""]), 1)
		for n: int in _screen.shown_cards().size():
			_screen.list().point(n)
			for slab: ChoiceSlab in _screen.shown_cards():
				for one: String in SlabChecks.wrong(slab):
					bad.append("%s: %s" % [slab.facts.title, one])
		if _screen.list().bottom() > LevelUpScreen.CARDS_END:
			bad.append("%s: la fila arriva a %.0f" % [files[k].display_name, _screen.list().bottom()])
	_check(bad.is_empty(), "le %d carte del gioco sulle lastre%s" % [files.size(), "" if bad.is_empty() else ": " + " / ".join(bad.slice(0, 6))])
	# Una carta arrivata senza fatti (dalle altre prove) si legge lo stesso.
	var bare: CardData = CardData.new()
	bare.display_name = "Carta di prova"
	bare.description = "Una frase."
	var bare_cards: Array[CardData] = [bare]
	_screen.on_cards_offered(9, bare_cards, PackedStringArray(["Qualcuno"]), 0)
	await _frames(2)
	var shown: ChoiceFacts = _screen.shown_cards()[0].facts
	_check(shown.title == "Carta di prova" and shown.who == "Qualcuno" and shown.sentence == "Una frase.", "una carta senza fatti mostra titolo, a chi va e frase")
	_screen.on_level_up_changed(false)


# Il mouse in un punto dello schermo.
func _hover(at: Vector2) -> void:
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	get_viewport().push_input(motion, true)
	await _frames(2)


# Il nome che il poster deve dire per una carta: il primo pezzo di "a chi va".
func _poster_name(card: ChoiceSlab) -> String:
	var pieces: PackedStringArray = card.facts.who.split(" · ", false)
	return pieces[0] if not pieces.is_empty() else card.facts.title


# Se a sinistra c'è chi riceve la carta: il mostro, il domatore, o i due elementi.
func _is_pictured(card: ChoiceSlab) -> bool:
	var picture: Texture2D = _screen.hero().shown_picture()
	return picture == card.sprite if card.sprite != null or card.facts.emblem.size() != 1 else true


func _long_facts() -> ChoiceFacts:
	var facts: ChoiceFacts = ChoiceFacts.new()
	facts.tag = "ALTERAZIONE · UN GENERE DAL NOME LUNGO"
	facts.who = "Un mostro dal nome lunghissimo davvero · Liv. 99"
	facts.title = "Una mossa dal nome lungo quanto una frase intera"
	facts.subtitle = "Una riga sotto il titolo che non finisce più e continua ancora"
	facts.sentence = "Una frase molto lunga che spiega per filo e per segno che cosa cambia nella mossa, con tutti i casi particolari, le eccezioni e anche qualche numero: 12, 34 e 56."
	facts.set_pips("TIPI DELLA MOSSA", 1, 1, 3)
	return facts


# Per le fotografie: 1 = tre carte di generi diversi; 2 = testi lunghissimi.
func _pose(pose: int) -> void:
	var cards: Array[CardData] = []
	if pose == 1 or pose == 3:
		cards.append(_offer(_card("vapore_denso"), -1))
		for option: Array in _progression.upgrade_options_of(CIOTTOLO):
			if option[1] is MoveUpgradeData and (option[1] as MoveUpgradeData).id == &"cooldown":
				var upgrade: CardData = _card("potenziamento").make_offer(CIOTTOLO, "Ciottolo", (load("res://data/monsters/talpa_geode.tres") as MonsterData).sprite_at(0), 1)
				upgrade.technique = option[0]
				upgrade.upgrade = &"cooldown"
				upgrade.upgrade_times = 1
				upgrade.facts = _progression.facts_of(upgrade)
				cards.append(upgrade)
				break
		cards.append(_offer(_card("lezione"), SCINTILLO))
	elif pose == 4:
		for slot: int in [SCINTILLO, CIOTTOLO, SCINTILLO]:
			cards.append(_offer(_card("mossa_nuova"), slot))
	else:
		var bare: CardData = CardData.new()
		bare.kind = CardData.Kind.UPGRADE
		bare.facts = _long_facts()
		cards.append(bare)
		cards.append(_offer(_card("mossa_nuova"), SCINTILLO))
		cards.append(_offer(_card("tempra"), -1))
	var targets: PackedStringArray = PackedStringArray()
	targets.resize(cards.size())
	_hud.on_choosing_changed(true)
	_screen.on_cards_offered(3, cards, targets, 2)
	if pose == 5:
		_screen.list().point(2)
	if pose == 3:
		await get_tree().create_timer(0.6).timeout
		await _hover(_screen.shown_cards()[1].get_global_rect().get_center())
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			await get_tree().create_timer(0.8).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(arg.trim_prefix("--shot="))
			get_tree().quit(0)
