extends Node
## Prova del basso e del domatore (smalto, passo S1). Nessun sistema del gioco: la prova dà all'HUD vero gli
## stessi messaggi che gli arrivano in partita (squadra talpa, colibrì, tasso allo stadio 2, con le loro mosse
## vere) e controlla che ogni informazione si legga: giocando il muso, la vita, le mosse pronte, la meccanica,
## la vita e il Focus del domatore, il livello e l'esperienza; con Tab, nomi, livelli, secondi, massimi.
## Scena: scenes/tests/test_hud_strip.tscn. Opzioni dopo "--": --quit-at-end (si chiude da sola, esce con 1 se
## qualcosa non torna); --shots=<cartella> (con lo schermo finto) la fotografa, scheda di Tab compresa.

const MONSTERS: Array[String] = ["talpa_geode", "colibri_vortice", "tasso_occhi"]
const STAGE: int = 1  # stadio 2
const TALPA: int = 0
const COLIBRI: int = 1
const TASSO: int = 2

@onready var _hud: Hud = $Hud

var _data: Array[MonsterData] = []
var _techniques: Array[TechniqueData] = []
var _owners: Array[MonsterData] = []
var _owner_slots: PackedInt32Array = PackedInt32Array()
var _checks: int = 0
var _failed: int = 0


func _ready() -> void:
	var folder: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			folder = arg.trim_prefix("--shots=")
	_load_squad()
	await get_tree().process_frame
	print("Prova della squadra e del domatore")
	_send_squad()
	await _check_strip()
	await _check_states()
	await _check_bars()
	await _check_focus()
	await _check_details()
	print("Squadra e domatore: %s (%d controlli%s)." % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON TORNA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
	if not folder.is_empty():
		await _photograph(folder)
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failed += 1
	print("  %s %s" % ["ok" if ok else "NO", what])


func _load_squad() -> void:
	for slot: int in MONSTERS.size():
		var data: MonsterData = load("res://data/monsters/%s.tres" % MONSTERS[slot]) as MonsterData
		_data.append(data)
		var moves: Array[TechniqueData] = data.signature_moves_at(STAGE)
		for move: TechniqueData in data.first_start_moves(2):
			if not moves.has(move):
				moves.append(move)
		for move: TechniqueData in moves.slice(0, 4):
			_techniques.append(move)
			_owners.append(data)
			_owner_slots.append(slot)


# Gli stessi messaggi che l'HUD riceve all'inizio di una partita.
func _send_squad() -> void:
	var names: PackedStringArray = PackedStringArray()
	var sprites: Array[Texture2D] = []
	for data: MonsterData in _data:
		names.append(data.name_at(STAGE))
		sprites.append(data.sprite_at(STAGE))
	_hud.on_techniques_ready(_techniques, _owners, _owner_slots)
	_hud.on_monster_names_changed(names)
	_hud.on_monster_sprites_changed(sprites)
	_hud.on_technique_cooldowns_changed(_cooldowns({}))
	_hud.on_focus_amount_changed(64.0, 100.0)
	_hud.on_xp_changed(19.0, 50.0, 3)
	for slot: int in MONSTERS.size():
		_hud.on_monster_level_changed(slot, 7, [45.0, 55.0, 30.0][slot], 100.0)
		_hud.on_evolution_progress_changed(slot, "Evolve: Liv. 12")
		_hud.on_monster_values_changed(slot, PackedFloat32Array([155.0, 170.0, 150.0, 125.0, 195.0, 170.0, 130.0, 115.0, 145.0, 145.0]))
	_hud.on_monster_life_changed(TALPA, 92.0, 92.0)
	_hud.on_monster_life_changed(COLIBRI, 41.0, 73.0)
	_hud.on_monster_life_changed(TASSO, 119.0, 119.0)
	_hud.on_burrow_charge_changed(TALPA, 7.0, 10.0)
	_hud.on_heartbeat_changed(COLIBRI, 10.0, 10.0)
	_hud.on_hunger_changed(TASSO, 3.0, 10.0)


# Le ricariche di tutte le mosse: zero, tranne quelle date (indice -> secondi).
func _cooldowns(left: Dictionary) -> PackedFloat32Array:
	var values: PackedFloat32Array = PackedFloat32Array()
	values.resize(_techniques.size())
	for k: int in left:
		values[k] = left[k]
	return values


# L'indice (nell'elenco delle tecniche) della mossa numero n del mostro.
func _slot_of(monster: int, n: int) -> int:
	var seen: int = 0
	for k: int in _owner_slots.size():
		if _owner_slots[k] == monster:
			if seen == n:
				return k
			seen += 1
	return -1


func _moves_of(monster: int) -> int:
	return _owner_slots.count(monster)


func _card(monster: int) -> Dictionary:
	return _hud.strip_card(monster)


# Le scritte della casella di Tab di un mostro, tutte insieme.
func _sheet_text(monster: int) -> String:
	var parts: PackedStringArray = PackedStringArray()
	var slots: Node = _hud.get_node("%TechniqueSlots")
	for label: Node in slots.get_child(slots.get_child_count() - MONSTERS.size() + monster).find_children("*", "Label", true, false):
		if (label as Label).visible:
			parts.append((label as Label).text)
	return " | ".join(parts)


func _check_strip() -> void:
	await get_tree().process_frame
	_check(_hud.strip_shown() and not _hud.details_shown(), "all'inizio si vedono i musi, non la scheda")
	_check(not (_hud.get_node("%TechniqueSlots") as Control).visible, "le caselle complete sono nascoste")
	for slot: int in MONSTERS.size():
		_check(_card(slot)["key"] == slot + 1 and _card(slot)["face"] == _data[slot].sprite_at(STAGE), "%d: il suo tasto e il muso dello stadio" % (slot + 1))
		_check((_card(slot)["pips"] as PackedFloat32Array).size() == _moves_of(slot), "%d: una gemma per mossa (%d)" % [slot + 1, _moves_of(slot)])
		var said: String = _sheet_text(slot)
		_check(said.contains("%d  %s" % [slot + 1, _data[slot].name_at(STAGE)]) and said.contains("Liv. 7") and said.contains("Evolve: Liv. 12"), "%d: nella scheda nome, livello ed evoluzione (%s)" % [slot + 1, said])
	_check(Array(range(MONSTERS.size())).all(func(slot: int) -> bool: return _card(slot)["cooling"] == 0 and not _card(slot)["low"]), "tutto pronto e tutti sani: niente gemme, e nessuno è cresciuto")
	_check(_card(TALPA)["life"] == "92" and _card(COLIBRI)["life"] == "41", "la vita coi numeri (%s, %s)" % [_card(TALPA)["life"], _card(COLIBRI)["life"]])
	_check(_sheet_text(COLIBRI).contains("Vita 41/73"), "e nella scheda anche il massimo")
	_check(is_equal_approx(_card(TALPA)["gauge"], 0.7) and _sheet_text(TALPA).contains("Carica 7/10"), "la carica della talpa: la gemma, e il numero nella scheda")
	_check(_card(COLIBRI)["gauge"] == 1.0 and _sheet_text(COLIBRI).contains("Battito 10/10"), "il battito del colibrì")
	_check(is_equal_approx(_card(TASSO)["gauge"], 0.3) and _sheet_text(TASSO).contains("Fame 3/10"), "la fame del tasso")
	_hud.on_burrow_charge_changed(TALPA, 9.4, 10.0)
	_check(is_equal_approx(_card(TALPA)["gauge"], 0.94) and _hud.shown_burrow_charge(TALPA) == "Carica 9/10", "la carica cresce e la gemma la segue (%.2f)" % _card(TALPA)["gauge"])
	_hud.on_burrow_charge_changed(TALPA, 7.0, 10.0)
	_check(_card(7).is_empty(), "un mostro che non c'è non ha muso")


func _check_states() -> void:
	var cooling: int = _slot_of(TALPA, 2)
	_hud.on_technique_cooldowns_changed(_cooldowns({cooling: 8.0}))
	_hud.on_technique_cooldowns_changed(_cooldowns({cooling: 3.44}))
	var pips: PackedFloat32Array = _card(TALPA)["pips"]
	_check(_card(TALPA)["cooling"] == 1 and is_equal_approx(pips[2], 1.0 - 3.44 / 8.0) and pips[0] == 1.0 and _sheet_text(TALPA).contains("3.4 s"), "mossa in ricarica: compare la sua gemma e si riempie (%.2f), i secondi nella scheda, le altre pronte" % pips[2])
	_hud.on_technique_queue_changed(PackedInt32Array([_slot_of(TASSO, 0), _slot_of(COLIBRI, 1)]))
	_check(_sheet_text(COLIBRI).contains("in coda (2)"), "mossa in coda: il suo posto")
	_hud.on_technique_queue_changed(PackedInt32Array())
	_hud.on_technique_cooldowns_changed(_cooldowns({}))
	_check(_card(TALPA)["cooling"] == 0 and (_card(TALPA)["pips"] as PackedFloat32Array)[2] == 1.0, "finita la ricarica torna pronta")
	# Vita bassa e a terra.
	_hud.on_monster_life_changed(COLIBRI, 20.0, 73.0)
	_check(_card(COLIBRI)["life"] == "20" and _card(COLIBRI)["low"] and not _card(TALPA)["low"], "la vita scende, e poca è rossa (%s)" % _card(COLIBRI)["life"])
	_hud.on_monster_life_changed(TASSO, 0.0, 119.0)
	_hud.on_monster_knocked_out(TASSO)
	_hud.on_revive_progress_changed(TASSO, 0.35, 0.0)
	_check(_card(TASSO)["life"] == "a terra" and _sheet_text(TASSO).contains("A TERRA · si rialza fra 7 s"), "a terra: si legge, e nella scheda quanto manca (%s)" % _card(TASSO)["life"])
	_check(Array(_card(TASSO)["pips"]).max() == 0.0, "a terra: tutte le sue gemme sono spente")
	_hud.on_monster_revived(TASSO, true)
	_hud.on_monster_life_changed(TASSO, 119.0, 119.0)
	_check(_card(TASSO)["life"] == "119" and (_card(TASSO)["pips"] as PackedFloat32Array)[0] == 1.0, "rialzato: vita e mosse tornano")
	# Salita di livello: un'etichetta per un attimo.
	_hud.on_monster_level_changed(TALPA, 8, 5.0, 100.0)
	_hud.on_monster_leveled_up(TALPA, 8)
	_check(_card(TALPA)["tag"] == "livello 8!", "salita di livello: \"%s\"" % _card(TALPA)["tag"])
	await get_tree().create_timer(Hud.LEVEL_UP_SECONDS + 0.2).timeout
	_check(_card(TALPA)["tag"] == "" and _sheet_text(TALPA).contains("Liv. 8"), "poi l'etichetta se ne va")
	_hud.on_returning_changed(PackedInt32Array([COLIBRI]), 0.4)
	_check(_card(COLIBRI)["tag"] == "rientra +40%", "chi rientra lo dice: \"%s\"" % _card(COLIBRI)["tag"])
	_hud.on_returning_changed(PackedInt32Array(), 0.4)
	# Evoluzione: cambia il nome e il muso.
	var names: PackedStringArray = PackedStringArray()
	var sprites: Array[Texture2D] = []
	for slot: int in MONSTERS.size():
		names.append(_data[slot].name_at(2 if slot == TALPA else STAGE))
		sprites.append(_data[slot].sprite_at(2 if slot == TALPA else STAGE))
	_hud.on_monster_names_changed(names)
	_hud.on_monster_sprites_changed(sprites)
	_check(_card(TALPA)["face"] == _data[TALPA].sprite_at(2) and _sheet_text(TALPA).contains(_data[TALPA].name_at(2)), "evoluta: muso e nome nuovi")
	# Senza meccanica (patto: al suo posto entra un altro mostro) la gemma è piena.
	_hud.on_hunger_changed(TASSO, 0.0, 0.0)
	_check(_card(TASSO)["gauge"] == 1.0 and not _sheet_text(TASSO).contains("Fame"), "senza meccanica la gemma è piena")
	_hud.on_hunger_changed(TASSO, 3.0, 10.0)


func _check_bars() -> void:
	var medal: TamerMedal = _hud.tamer_medal()
	_check(medal.shown()["focus"] == "64" and is_equal_approx(medal.shown()["focus_share"], 0.64), "il Focus sotto la vita (%s)" % medal.shown()["focus"])
	_check(medal.shown()["life"] == "" and medal.shown()["face"] != null, "senza la vita del domatore il medaglione ha solo il Focus")
	_hud.on_tamer_hp_changed(72, 100)
	_check(medal.shown()["life"] == "72" and is_equal_approx(medal.shown()["life_share"], 0.72) and not medal.shown()["low"], "la vita del domatore (%s)" % medal.shown()["life"])
	_hud.on_tamer_hp_changed(25, 100)
	_check(medal.shown()["low"], "sotto il 30% diventa tutto rosso")
	await get_tree().create_timer(0.4).timeout
	_check(medal.shown()["grown"], "e la vita cresce, col suo numero")
	_hud.on_tamer_hp_changed(72, 100)
	await get_tree().create_timer(0.4).timeout
	_check(not medal.shown()["grown"], "rialzata, torna un filo")
	_check(medal.shown()["level"] == "" and is_equal_approx(_hud.xp_share(), 0.38), "il livello della squadra si legge solo con Tab; il filo dell'esperienza pieno quanto serve (%.2f)" % _hud.xp_share())
	medal.set_details(true)
	_check(medal.shown()["life"] == "72/100" and medal.shown()["focus"] == "64/100" and medal.shown()["level"] == "livello 3\n19/50", "con Tab ogni numero ha il suo massimo (%s)" % medal.shown()["level"])
	medal.set_details(false)
	for tamer_class: String in ["cacciatore", "specialista", "stratega"]:
		var data: ClassData = load("res://data/classes/%s.tres" % tamer_class)
		_hud.on_class_chosen(data)
		_check(medal.shown()["face"] == data.tamer_face, "il volto è quello della classe (%s)" % tamer_class)
	# Niente si sovrappone, con due, tre e quattro mostri.
	var strip: HudStrip = _hud.get("_strip")
	var screen: Rect2 = get_viewport().get_visible_rect()
	_hud.on_all_out_charge_changed(45.0, 100.0, 1.0)
	await get_tree().process_frame
	var rest: float = 0.0
	for many: int in [2, 3, 4, -4]:
		# L'ultima: quattro mostri tutti feriti gravi, con l'All-Out pronto.
		var cards: Array[HudStrip.Card] = []
		for n: int in absi(many):
			cards.append(HudStrip.Card.new())
			cards[n].life = 10.0 if many < 0 else 100.0
			cards[n].max_life = 100.0
			cards[n].tag = "rientra +40%" if many < 0 else ""
		if many < 0:
			_hud.on_all_out_charge_changed(100.0, 100.0, 1.0)
			strip.set_cards([] as Array[HudStrip.Card])
		strip.set_cards(cards)
		var squad: Rect2 = strip.frame()
		rest = maxf(rest, squad.size.y) if many > 0 else rest
		_check(squad.end.x <= _hud.all_out_badge().frame().position.x and squad.end.y <= screen.end.y - Hud.XP_BACK, "%d mostri non toccano All-Out ed esperienza (%s, %s)" % [many, squad.end, _hud.all_out_badge().frame().position])
	_hud.on_all_out_charge_changed(45.0, 100.0, 1.0)
	_check(rest < 140.0, "a riposo la squadra è bassa (%d)" % roundi(rest))
	_hud.set("_strip_dirty", true)
	await get_tree().process_frame
	_check(not (medal.shown()["rect"] as Rect2).intersects(strip.frame()), "il domatore sta in alto, la squadra in basso")


func _check_focus() -> void:
	_hud.on_focus_changed(true)
	_check(not _hud.strip_shown() and not _hud.details_shown(), "in Focus né striscia né scheda")
	await get_tree().create_timer(Hud.SLOTS_SLIDE_SECONDS + 0.1).timeout
	var strip: Control = _hud.get("_strip")
	_check(is_zero_approx(strip.modulate.a), "la striscia è svanita")
	_hud.on_focus_changed(false)
	_hud.on_view_mode_changed(CameraRig.Mode.BURST)
	_check(not _hud.strip_shown(), "anche nella raffica resta via")
	_hud.on_view_mode_changed(CameraRig.Mode.CLASSIC)
	await get_tree().create_timer(Hud.SLOTS_SLIDE_SECONDS + 0.1).timeout
	_check(_hud.strip_shown() and is_equal_approx(strip.modulate.a, 1.0), "tornata la vista normale, torna la striscia")


func _check_details() -> void:
	_check(InputMap.has_action(Hud.DETAILS_ACTION), "l'azione hud_details c'è nella mappa dei tasti")
	var slots: Control = _hud.get_node("%TechniqueSlots")
	_press_tab(true)
	await get_tree().create_timer(Hud.SLOTS_SLIDE_SECONDS + 0.15).timeout
	_check(_hud.details_shown() and slots.visible and is_equal_approx(slots.modulate.a, 1.0), "tenendo premuto Tab compare la scheda completa")
	_check(not _hud.strip_shown() and is_zero_approx((_hud.get("_strip") as Control).modulate.a), "e la striscia sparisce")
	var sheet: Rect2 = slots.get_global_rect()
	_check(sheet.end.y <= get_viewport().get_visible_rect().end.y - Hud.XP_BACK, "la scheda (alta %d) non copre l'esperienza" % roundi(sheet.size.y))
	var stats: Label = _hud._values_labels[TALPA]
	_check(stats.get_line_count() == 5 and stats.text.contains("Potenza 155 · Affinità 145"), "le dieci statistiche stanno in cinque righe (%d)" % stats.get_line_count())
	_check(sheet.position.y > (_hud.tamer_medal().shown()["rect"] as Rect2).end.y and 4.0 * Hud.PANEL_WIDTH + 3.0 * 14.0 + sheet.position.x <= _hud.all_out_badge().frame().position.x, "né il domatore, né, con quattro mostri, l'All-Out")
	_check(_hud.tamer_medal().shown()["life"] == "72/100" and _hud.all_out_badge().said() == "45/100", "e intanto domatore e All-Out dicono i massimi")
	var small: PackedStringArray = PackedStringArray()
	for label: Node in slots.find_children("*", "Label", true, false):
		if (label as Label).get_theme_font_size(&"font_size") < Enamel.CONFIG.smallest:
			small.append((label as Label).text)
	_check(small.is_empty(), "nessuna scritta sotto i %d punti (%s)" % [Enamel.CONFIG.smallest, small])
	_check(_hud.shown_goal(TALPA) == "" and _hud.shown_burrow_charge(TALPA) == "Carica 7/10", "nella scheda le righe di sempre (\"%s\")" % _hud.shown_burrow_charge(TALPA))
	# In Focus Tab non mostra niente.
	_hud.on_focus_changed(true)
	_check(not _hud.details_shown(), "in Focus Tab non mostra la scheda")
	_hud.on_focus_changed(false)
	_check(_hud.details_shown(), "chiuso il Focus con Tab ancora premuto, torna la scheda")
	_press_tab(false)
	await get_tree().create_timer(Hud.SLOTS_SLIDE_SECONDS + 0.15).timeout
	_check(_hud.strip_shown() and not slots.visible, "lasciato Tab torna la striscia e la scheda si nasconde")


func _press_tab(pressed: bool) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = Hud.DETAILS_ACTION
	event.pressed = pressed
	Input.parse_input_event(event)


func _photograph(folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	_hud.on_run_clock_changed(126.0, 600.0)
	_hud.on_monster_life_changed(COLIBRI, 20.0, 73.0)
	_hud.on_monster_life_changed(TASSO, 0.0, 119.0)
	_hud.on_monster_knocked_out(TASSO)
	_hud.on_revive_progress_changed(TASSO, 0.35, 0.0)
	_hud.on_technique_cooldowns_changed(_cooldowns({_slot_of(TALPA, 2): 8.0, _slot_of(COLIBRI, 1): 6.0}))
	_hud.on_technique_cooldowns_changed(_cooldowns({_slot_of(TALPA, 2): 3.4, _slot_of(COLIBRI, 1): 1.2}))
	for held: bool in [false, true]:
		_press_tab(held)
		await get_tree().create_timer(0.6).timeout
		get_viewport().get_texture().get_image().save_png("%s/squadra_%s.png" % [folder, "tab" if held else "gioco"])
	_press_tab(false)
