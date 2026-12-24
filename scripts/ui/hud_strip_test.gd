extends Node
## Prova della striscia dell'HUD (passi H1 e H2 del "Piano: HUD a striscia e
## radar" in docs/DIARIO.md). Nessun sistema del gioco: la prova dà all'HUD
## vero gli stessi messaggi che gli arrivano in partita (squadra talpa,
## colibrì, tasso allo stadio 2, con le loro mosse vere) e controlla quello
## che la striscia scrive: nome, livello, vita, meccanica, tasselli delle
## mosse (pronta, in ricarica, in coda, a terra), la vita del domatore, il
## Focus, l'esperienza; in Focus niente; col tasto Tab la scheda completa.
## Scena: scenes/tests/test_hud_strip.tscn.
## Opzioni dopo "--": --quit-at-end (si chiude da sola, esce con 1 se
## qualcosa non torna); --pose=1 (la striscia in tutti gli stati) e --pose=2
## (la scheda col tasto Tab) per le fotografie: resta ferma su quello stato.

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
	var pose: int = 0
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pose="):
			pose = int(arg.trim_prefix("--pose="))
	_load_squad()
	await get_tree().process_frame
	print("Prova della striscia dell'HUD")
	_send_squad()
	await _check_strip()
	await _check_states()
	await _check_bars()
	await _check_focus()
	await _check_details()
	print("Striscia dell'HUD: %s (%d controlli%s)." % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON TORNA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
	if pose > 0:
		await _pose(pose)
		return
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


func _check_strip() -> void:
	await get_tree().process_frame
	_check(_hud.strip_shown() and not _hud.details_shown(), "all'inizio si vede la striscia, non la scheda")
	_check(not (_hud.get_node("%TechniqueSlots") as Control).visible, "le caselle complete sono nascoste")
	for slot: int in MONSTERS.size():
		var card: Dictionary = _hud.strip_card(slot)
		var title: String = "%d  %s" % [slot + 1, _data[slot].name_at(STAGE).to_upper()]
		_check(card.get("title", "") == title, "casella %d: tasto e nome dello stadio (\"%s\")" % [slot + 1, card.get("title", "")])
		_check((card.get("pips", PackedStringArray()) as PackedStringArray).size() == _moves_of(slot), "casella %d: un tassello per mossa (%d)" % [slot + 1, _moves_of(slot)])
	_check(_hud.strip_card(TALPA)["level"] == "Liv. 7 · 45%", "livello con la percentuale (\"%s\")" % _hud.strip_card(TALPA)["level"])
	_check(_hud.strip_card(TALPA)["life"] == "92/92" and _hud.strip_card(COLIBRI)["life"] == "41/73", "vita coi numeri (\"%s\", \"%s\")" % [_hud.strip_card(TALPA)["life"], _hud.strip_card(COLIBRI)["life"]])
	_check(_hud.strip_card(TALPA)["gauge"] == "CARICA 7/10", "la carica della talpa (\"%s\")" % _hud.strip_card(TALPA)["gauge"])
	_check(_hud.strip_card(COLIBRI)["gauge"] == "BATTITO 10/10", "il battito del colibrì (\"%s\")" % _hud.strip_card(COLIBRI)["gauge"])
	_check(_hud.strip_card(TASSO)["gauge"] == "FAME 3/10", "la fame del tasso (\"%s\")" % _hud.strip_card(TASSO)["gauge"])
	_hud.on_burrow_charge_changed(TALPA, 9.4, 10.0)
	_check(_hud.strip_card(TALPA)["gauge"] == "CARICA 9/10", "la carica cresce e la striscia la segue (\"%s\")" % _hud.strip_card(TALPA)["gauge"])
	_hud.on_burrow_charge_changed(TALPA, 7.0, 10.0)
	_check(_hud.strip_card(7).is_empty(), "un mostro che non c'è non ha casella")
	# La scheda completa continua a ricevere tutto (la leggono le altre prove).
	_check(_hud.shown_burrow_charge(TALPA) == "Carica 7/10" and _hud.shown_hunger(TASSO) == "Fame 3/10", "la scheda nascosta resta aggiornata (\"%s\")" % _hud.shown_burrow_charge(TALPA))


func _check_states() -> void:
	var cooling: int = _slot_of(TALPA, 2)
	_hud.on_technique_cooldowns_changed(_cooldowns({cooling: 8.0}))
	_hud.on_technique_cooldowns_changed(_cooldowns({cooling: 3.44}))
	var pips: PackedStringArray = _hud.strip_card(TALPA)["pips"]
	_check(pips[2] == "3.4" and pips[0] == "pronta", "mossa in ricarica: i secondi con un decimale (\"%s\"), le altre pronte" % pips[2])
	var queued: int = _slot_of(COLIBRI, 1)
	_hud.on_technique_queue_changed(PackedInt32Array([_slot_of(TASSO, 0), queued]))
	_check((_hud.strip_card(COLIBRI)["pips"] as PackedStringArray)[1] == "coda 2", "mossa in coda: il suo posto (\"%s\")" % (_hud.strip_card(COLIBRI)["pips"] as PackedStringArray)[1])
	_hud.on_technique_queue_changed(PackedInt32Array())
	_hud.on_technique_cooldowns_changed(_cooldowns({}))
	_check((_hud.strip_card(TALPA)["pips"] as PackedStringArray)[2] == "pronta", "finita la ricarica torna pronta")
	# Vita bassa e a terra.
	_hud.on_monster_life_changed(COLIBRI, 20.0, 73.0)
	_check(_hud.strip_card(COLIBRI)["life"] == "20/73", "la vita scende (\"%s\")" % _hud.strip_card(COLIBRI)["life"])
	_hud.on_monster_life_changed(TASSO, 0.0, 119.0)
	_hud.on_monster_knocked_out(TASSO)
	_hud.on_revive_progress_changed(TASSO, 0.35, 0.0)
	var down: Dictionary = _hud.strip_card(TASSO)
	_check(down["life"] == "A TERRA · 7 s", "a terra: il conto alla rovescia (\"%s\")" % down["life"])
	var all_down: bool = true
	for pip: String in down["pips"]:
		all_down = all_down and pip == "a terra"
	_check(all_down, "a terra: tutti i suoi tasselli sono spenti")
	_hud.on_monster_revived(TASSO, true)
	_hud.on_monster_life_changed(TASSO, 119.0, 119.0)
	_check(_hud.strip_card(TASSO)["life"] == "119/119" and (_hud.strip_card(TASSO)["pips"] as PackedStringArray)[0] == "pronta", "rialzato: vita e mosse tornano")
	# Salita di livello: la scritta lampeggia per un attimo.
	_hud.on_monster_level_changed(TALPA, 8, 5.0, 100.0)
	_hud.on_monster_leveled_up(TALPA, 8)
	_check(_hud.strip_card(TALPA)["level"] == "Liv. 8!", "salita di livello: \"%s\"" % _hud.strip_card(TALPA)["level"])
	await get_tree().create_timer(Hud.LEVEL_UP_SECONDS + 0.2).timeout
	_check(_hud.strip_card(TALPA)["level"] == "Liv. 8 · 5%", "poi torna normale (\"%s\")" % _hud.strip_card(TALPA)["level"])
	# Evoluzione: cambia il nome (e la faccina).
	var names: PackedStringArray = PackedStringArray()
	for slot: int in MONSTERS.size():
		names.append(_data[slot].name_at(2 if slot == TALPA else STAGE))
	_hud.on_monster_names_changed(names)
	_check((_hud.strip_card(TALPA)["title"] as String).ends_with(_data[TALPA].name_at(2).to_upper()), "evoluta: il nome nuovo (\"%s\")" % _hud.strip_card(TALPA)["title"])
	# Senza meccanica (patto: al suo posto entra un altro mostro) la riga sparisce.
	_hud.on_hunger_changed(TASSO, 0.0, 0.0)
	_check(_hud.strip_card(TASSO)["gauge"] == "", "senza meccanica la riga è vuota")
	_hud.on_hunger_changed(TASSO, 3.0, 10.0)


func _check_bars() -> void:
	# Vita del domatore e Focus stanno nello spicchio in basso a destra.
	var dial: TamerDial = _hud.tamer_dial()
	_check(dial.shown()["focus"] == "64 / 100" and is_equal_approx(dial.shown()["focus_share"], 0.64), "Focus col massimo nello spicchio (\"%s\")" % dial.shown()["focus"])
	_check(dial.shown()["life"] == "", "senza la vita del domatore lo spicchio ha solo il Focus")
	_hud.on_tamer_hp_changed(72, 100)
	await get_tree().process_frame
	_check(dial.shown()["life"] == "72 / 100" and is_equal_approx(dial.shown()["life_share"], 0.72) and not dial.shown()["low"], "la vita del domatore (\"%s\")" % dial.shown()["life"])
	_hud.on_tamer_hp_changed(25, 100)
	await get_tree().process_frame
	_check(dial.shown()["low"], "sotto il 30% la vita diventa rossa")
	_hud.on_tamer_hp_changed(72, 100)
	var xp: Label = _hud.get("_xp_label")
	_check(xp.text == "Livello 3 · 19/50", "l'esperienza coi numeri (\"%s\")" % xp.text)
	# Niente si sovrappone: striscia sopra l'esperienza, spicchio a destra di tutte e due.
	await get_tree().process_frame
	var strip: Control = _hud.get("_strip")
	var xp_bar: ProgressBar = _hud.get("_xp_bar")
	var screen: Vector2 = get_viewport().get_visible_rect().size
	_check(strip.get_global_rect().end.y <= xp_bar.get_global_rect().position.y and xp_bar.get_global_rect().end.y <= screen.y, "la striscia non copre l'esperienza, e l'esperienza sta nello schermo")
	_check(strip.get_global_rect().position.y >= screen.y - 180.0, "la striscia sta negli ultimi 180 pixel dello schermo")
	var corner: Rect2 = dial.shown()["rect"]
	_check(is_equal_approx(corner.end.x, screen.x) and is_equal_approx(corner.end.y, screen.y), "lo spicchio sta nell'angolo in basso a destra")
	# Anche con quattro caselle (Specialista) la striscia non arriva allo
	# spicchio, che all'altezza del fondo delle caselle è largo "reach".
	var cards_right: float = screen.x * 0.5 + 2.0 * HudStrip.CARD_SIZE.x + 1.5 * HudStrip.CARD_GAP + HudStrip.CARD_SKEW
	var reach: float = HudCorner.reach(HudCorner.RADIUS, screen.y - strip.get_global_rect().end.y)
	_check(cards_right < screen.x - reach, "quattro caselle non toccano lo spicchio (%.0f < %.0f)" % [cards_right, screen.x - reach])
	_check(xp.get_global_rect().position.x + xp.get_minimum_size().x < screen.x - HudCorner.reach(HudCorner.RADIUS, screen.y - xp.get_global_rect().get_center().y - 12.0), "né il numero dell'esperienza")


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
	var xp_bar: ProgressBar = _hud.get("_xp_bar")
	_check(slots.get_global_rect().end.y <= xp_bar.get_global_rect().position.y, "la scheda (alta %d) non copre l'esperienza" % roundi(slots.get_global_rect().size.y))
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


# Per le fotografie: 1 = la striscia in tutti gli stati, 2 = la scheda (Tab).
func _pose(pose: int) -> void:
	_hud.on_tamer_hp_changed(72, 100)
	_hud.on_all_out_charge_changed(45.0, 100.0, 1.0)
	_hud.on_run_clock_changed(126.0, 600.0)
	_hud.on_monster_life_changed(COLIBRI, 20.0, 73.0)
	_hud.on_monster_life_changed(TASSO, 0.0, 119.0)
	_hud.on_monster_knocked_out(TASSO)
	_hud.on_revive_progress_changed(TASSO, 0.35, 0.0)
	_hud.on_technique_cooldowns_changed(_cooldowns({_slot_of(TALPA, 2): 8.0, _slot_of(COLIBRI, 1): 6.0}))
	_hud.on_technique_cooldowns_changed(_cooldowns({_slot_of(TALPA, 2): 3.4, _slot_of(COLIBRI, 1): 1.2}))
	_hud.on_technique_queue_changed(PackedInt32Array([_slot_of(TALPA, 0)]))
	if pose == 2:
		_press_tab(true)
