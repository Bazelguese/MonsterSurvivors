extends Node3D
## Prova del patto di reclutamento (fase 3, passi P1-P3): scenes/tests/test_pact.tscn.
## Sistemi veri: Orda, Tempo, Squadra (furetto, talpa, colibrì), Combattimento,
## Livelli dei mostri, Attacchi degli élite, barre degli élite, Patto e la sua
## schermata. Tasti e clic veri (Input.parse_input_event, push_input).
## Controlla:
## 1. i dati: le 6 offerte approvate, il raggio, quante se ne pescano, il
##    tasto del patto nella mappa (E, usato solo lì);
## 2. "E · Patto" compare solo vicino a un élite sconfitto a terra: non con
##    l'élite vivo, non da lontano, non in Focus né nella raffica; il tasto da lontano non apre;
## 3. il tasto apre la schermata e ferma il gioco (tempo, conto alla rovescia
##    dell'élite, domatore); la creatura che torna è lo stadio 1 della linea;
##    3 offerte diverse dall'elenco;
## 4. rifiutare (Esc, tasto 4, clic) riprende il gioco e lascia l'élite col
##    suo tempo;
## 5. le pescate: sempre 3 diverse, e tutte e 6 escono;
## 6. scelta dell'offerta (tasti e clic), pagina dei mostri con nome dello
##    stadio, livello, passiva e l'avviso; "Indietro" (Esc e clic) torna alle
##    stesse offerte;
## 7. la pagina delle mosse (piano delle mosse, M30), dopo la scelta del
##    mostro: titolo, offerta e chi si lascia, firme dello stadio 1 col rombo,
##    il gruppo d'inizio intero (tasto, nome, elemento, descrizione), già
##    scelte le prime 2; Q E R F e clic prendono e lasciano, la terza è
##    rifiutata, con una sola Invio e "Stringi il patto" non chiudono;
##    "Indietro" (Esc, tasto 4, clic) torna alla scelta del mostro con la
##    stessa offerta e la pagina riaperta riparte dalle prime 2; il sistema
##    Patto non accetta mosse sbagliate (troppe, poche, fuori dal gruppo,
##    doppie); Invio manda recruit_moves_chosen con le mosse scelte e subito
##    dopo pact_accepted, una volta sola, con i dati giusti; il gioco riparte,
##    la squadra non cambia (qui la Squadra non ascolta pact_accepted), l'élite
##    resta a terra e il patto non si rifà;
## 8. sparito l'élite (elite_removed), il patto non si apre più.
## Solo in questa prova: gli élite restano a terra più a lungo (così il conto
## alla rovescia non finisce mentre la prova guarda altro) e il secondo élite
## meno (così sparisce presto).
##
## Nel pannello Output: un "[ok]" o "[NO]" per controllo, poi la riga finale
## "Patto: tutto come previsto (N controlli)." oppure l'elenco di cosa non va.
## Opzioni (dopo "--"):
##   --quit-at-end   si chiude da sola alla fine
##   --pose=1        niente controlli: la schermata delle offerte
##   --pose=2        niente controlli: la scelta del mostro da lasciare
##   --pose=3        niente controlli: il cartellino "E · Patto" sopra l'élite
##   --pose=4        niente controlli: la pagina delle mosse (la creatura che
##                   arriva al posto della talpa, con una mossa cambiata)

const FURETTO: int = 0
const TALPA: int = 1
const COLIBRI: int = 2
## I tipi di nemico della scena (enemy_types dell'orda).
const FIRE_ELITE: int = 2
const EARTH_ELITE: int = 3
const KILL_DAMAGE: float = 10000000.0
## Secondi (veri) di attesa massima per un evento.
const WAIT_LIMIT: float = 10.0
## Solo qui: secondi a terra del primo élite e del secondo.
const LONG_LYING: float = 60.0
const SHORT_LYING: float = 1.0
## Quante pescate si guardano per vedere che escono tutte le offerte.
const DRAWS: int = 200
## Le 6 offerte approvate da Davide (nomi dei file in data/pact/).
const APPROVED: PackedStringArray = ["patto_del_sangue", "patto_della_rinuncia", "patto_puro", "patto_della_mente", "patto_del_compagno", "patto_della_furia"]
## Secondi veri per lasciar passare il ritardo della schermata (ACCEPT_DELAY).
const SETTLE: float = 0.4
## Margine sui secondi a terra (sono numeri a 32 bit).
const LEFT_TOLERANCE: float = 0.005

@export var squad_members: Array[MonsterData] = []

@onready var _horde: Horde = $Horde
@onready var _time_system: TimeSystem = $TimeSystem
@onready var _squad: Squad = $Squad
@onready var _levels: MonsterLevels = $MonsterLevels
@onready var _bars: EliteBars = $EliteBars
@onready var _tamer: Tamer = $Tamer
@onready var _pact: PactSystem = $PactSystem
@onready var _camera: CameraRig = $CameraRig
@onready var _screen: PactScreen = $PactScreen

var _quit_at_end: bool = false
var _pose: int = 0
var _checks: int = 0
var _failures: PackedStringArray = PackedStringArray()
var _config: PactConfig = load("res://data/config/pact.tres")

var _time: float = 0.0
# Tempo di gioco passato (lo somma la prova a ogni frame, prima dei sistemi):
# a gioco fermo non cresce.
var _game_time: float = 0.0
var _tamer_pos: Vector2 = Vector2.ZERO
var _names: PackedStringArray = PackedStringArray()
var _lying: Dictionary = {}  # numero -> {pos, left, total}
var _defeats: Array = []  # [numero, creatura]
var _removals: PackedInt32Array = PackedInt32Array()
# Quello che manda il Patto.
var _prompts: Array = []  # [tempo, numero]
var _pact_changes: Array = []  # [tempo, attivo, tempo di gioco]
var _shown: Array = []  # [numero, creatura, offerte]
var _asked: Array = []  # [numero, creatura, offerta]
var _accepted: Array = []  # [numero, creatura, offerta, slot]
var _moves_asked: Array = []  # [numero, creatura, offerta, slot]
var _recruit_moves: Array = []  # [numero, slot, mosse]
# L'ordine dei segnali finali del patto ("mosse", "patto").
var _final_order: PackedStringArray = PackedStringArray()
var _declined: PackedInt32Array = PackedInt32Array()


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--quit-at-end":
			_quit_at_end = true
		elif arg.begins_with("--pose="):
			_pose = arg.trim_prefix("--pose=").to_int()
	_tamer.position_changed.connect(func(p: Vector3) -> void: _tamer_pos = Vector2(p.x, p.z))
	_tamer.data.max_hp = 100000
	_tamer.on_heal_requested(1.0)
	_squad.monster_names_changed.connect(func(n: PackedStringArray) -> void: _names = n)
	_horde.defeated_elites_changed.connect(_on_defeated_elites_changed)
	_horde.elite_defeated.connect(func(id: int, _p: Vector2, kind: EnemyData, _s: int, _sec: float) -> void: _defeats.append([id, kind]))
	_horde.elite_removed.connect(func(id: int, _p: Vector2) -> void: _removals.append(id))
	_pact.prompt_changed.connect(func(id: int) -> void: _prompts.append([_time, id]))
	_pact.pact_changed.connect(func(active: bool) -> void: _pact_changes.append([_time, active, _game_time]))
	_pact.offers_shown.connect(func(id: int, kind: EnemyData, offers: Array[PactOfferData]) -> void: _shown.append([id, kind, offers.duplicate()]))
	_pact.replacement_asked.connect(func(id: int, kind: EnemyData, offer: PactOfferData) -> void: _asked.append([id, kind, offer]))
	_pact.pact_accepted.connect(func(id: int, kind: EnemyData, offer: PactOfferData, slot: int) -> void:
		_accepted.append([id, kind, offer, slot])
		_final_order.append("patto"))
	_pact.moves_asked.connect(func(id: int, kind: EnemyData, offer: PactOfferData, slot: int) -> void: _moves_asked.append([id, kind, offer, slot]))
	_pact.recruit_moves_chosen.connect(func(id: int, slot: int, moves: Array[TechniqueData]) -> void:
		_recruit_moves.append([id, slot, moves.duplicate()])
		_final_order.append("mosse"))
	_pact.pact_declined.connect(func(id: int) -> void: _declined.append(id))
	# Una passiva per mostro (la seconda del primo stadio), come dalla scelta della squadra.
	var passives: Array[PassiveData] = []
	for member: MonsterData in squad_members:
		var choices: Array[PassiveData] = member.passives_at(0)
		passives.append(choices[1] if choices.size() > 1 else null)
	_squad.on_passives_chosen(passives)
	_squad.on_squad_chosen(squad_members)
	print("Patto: prova%s" % ("" if _pose == 0 else " (posa %d)" % _pose))
	if _pose > 0:
		_play_pose.call_deferred()
	else:
		_play.call_deferred()


func _process(delta: float) -> void:
	_time += delta
	_game_time += delta * _time_system.sim_speed


func _on_defeated_elites_changed(ids: PackedInt32Array, positions: PackedVector2Array, _heights: PackedFloat32Array, left: PackedFloat32Array, total: PackedFloat32Array) -> void:
	_lying.clear()
	for n: int in ids.size():
		_lying[ids[n]] = {"pos": positions[n], "left": left[n], "total": total[n]}


# --- La prova -------------------------------------------------------------------

func _play() -> void:
	await _frames(3)
	_test_data()
	# Solo qui: quanto restano a terra (l'orda se lo segna all'avvio, per tipo).
	_horde._kind_defeated_seconds[FIRE_ELITE] = LONG_LYING
	_horde._kind_defeated_seconds[EARTH_ELITE] = SHORT_LYING
	var id: int = await _test_prompt()
	if id >= 0:
		await _test_open_and_decline(id)
		_test_draws()
		await _test_choose(id)
	await _test_removed()
	_finish()


# 1. I dati.
func _test_data() -> void:
	var group: String = "Dati"
	var files: PackedStringArray = PackedStringArray()
	for offer: PactOfferData in _config.offers:
		files.append(offer.resource_path.get_file().get_basename() if offer != null else "")
	var all_there: bool = APPROVED.size() == files.size()
	for file_name: String in APPROVED:
		all_there = all_there and files.has(file_name)
	_check(group, "l'elenco ha le 6 offerte approvate", all_there, ", ".join(files))
	var effects: Dictionary = {}
	var texts_ok: bool = true
	for offer: PactOfferData in _config.offers:
		effects[offer.effect] = true
		texts_ok = texts_ok and offer.display_name != "" and offer.cost_text != ""
	_check(group, "6 effetti diversi, uno per offerta", effects.size() == 6 and effects.size() == PactOfferData.Effect.size(), "%d" % effects.size())
	_check(group, "ognuna ha nome e costo scritti", texts_ok, "")
	var numbers: Dictionary = {}
	for offer: PactOfferData in _config.offers:
		numbers[offer.effect] = offer.amount
	_check(group, "i numeri: 20% degli HP, 1 level-up, livello 1, -20 Focus, 2 livelli", is_equal_approx(numbers.get(PactOfferData.Effect.MAX_HP_SHARE, 0.0), 0.2) and is_equal_approx(numbers.get(PactOfferData.Effect.SKIP_LEVEL_UP, 0.0), 1.0) and is_equal_approx(numbers.get(PactOfferData.Effect.RECRUIT_LEVEL, 0.0), 1.0) and is_equal_approx(numbers.get(PactOfferData.Effect.FOCUS_MAX, 0.0), 20.0) and is_equal_approx(numbers.get(PactOfferData.Effect.OTHER_MONSTER_LEVELS, 0.0), 2.0), "%s" % [numbers])
	_check(group, "se ne pescano 3, nel raggio di %.1f" % _config.radius, _config.offer_count == 3 and _config.radius > 0.0, "")
	var pact_keys: Array[int] = []
	var shared: PackedStringArray = PackedStringArray()
	var in_focus_only: PackedStringArray = PackedStringArray()
	for action: StringName in InputMap.get_actions():
		for event: InputEvent in InputMap.action_get_events(action):
			if event is InputEventKey and (event as InputEventKey).physical_keycode == KEY_E:
				if action == &"pact":
					pact_keys.append(KEY_E)
				elif action == &"focus_technique_2":
					in_focus_only.append(action)
				elif not String(action).begins_with("ui_"):
					shared.append(action)
	# E serve anche alla seconda tecnica della lista del Focus (Q E R F): lì il
	# patto non si apre mai, quindi i due usi non si incontrano.
	_check(group, "il tasto del patto è E, nella mappa dei tasti; fuori dal Focus nessun'altra azione lo usa", pact_keys.size() == 1 and shared.is_empty() and in_focus_only.size() == 1, "altre: %s; solo in Focus: %s" % [", ".join(shared), ", ".join(in_focus_only)])


# 2. "E · Patto" solo vicino e solo con l'élite a terra. Restituisce il numero
# dell'élite sconfitto (-1 se qualcosa è andato storto).
func _test_prompt() -> int:
	var group: String = "Avvicinarsi"
	var start: Vector2 = _tamer_pos
	await _spawn_elite(FIRE_ELITE, start + Vector2(4.0, 0.0))
	var id: int = _last_elite_id()
	# Vivo, anche col domatore accanto: niente patto.
	await _move_tamer(_feet(id) + Vector2(-1.0, 0.0))
	await _frames(3)
	_check(group, "con l'élite vivo, anche vicino, \"E · Patto\" non c'è", _pact.prompt_id() == -1 and _bars.shown_prompt().is_empty(), "")
	await _move_tamer(start)
	_kill_at(_feet(id), TALPA)
	await _until(func() -> bool: return _lying.has(id))
	if not _lying.has(id):
		_check(group, "l'élite è a terra", false, "")
		return -1
	var body: Vector2 = _lying[id]["pos"]
	# Appena fuori dal raggio.
	await _move_tamer(body + Vector2(_config.radius + 0.4, 0.0))
	await _frames(3)
	_check(group, "a %.1f dal corpo (fuori dal raggio) non c'è" % (_config.radius + 0.4), _pact.prompt_id() == -1 and _bars.shown_prompt().is_empty(), "")
	await _key(KEY_E)
	_check(group, "da lontano il tasto non apre niente", not _pact.is_open() and _time_system.sim_speed > 0.0, "")
	# Dentro il raggio.
	await _move_tamer(body + Vector2(_config.radius - 0.3, 0.0))
	await _frames(3)
	var prompt: Dictionary = _bars.shown_prompt()
	_check(group, "a %.1f dal corpo compare \"%s\"" % [_config.radius - 0.3, prompt.get("text", "")], _pact.prompt_id() == id and prompt.get("id", -2) == id and String(prompt.get("text", "")).replace(" ", "") == "E·Patto", "%s" % [prompt])
	var sign: Dictionary = _sign_of(id)
	var above: float = -1.0
	if not sign.is_empty() and not prompt.is_empty():
		above = ((prompt["position"] as Vector3) - (sign["position"] as Vector3)).dot(sign["up"] as Vector3)
	_check(group, "il cartellino sta sopra il segno \"SCONFITTO\"", above > 0.0 and absf((prompt["position"] as Vector3).x - (sign["position"] as Vector3).x) < 0.01, "%.2f sopra" % above)
	# In Focus il patto non si propone.
	await _key(KEY_SPACE)
	await _frames(3)
	var in_focus: bool = _time_system.focus_active
	_check(group, "in Focus \"E · Patto\" sparisce", in_focus and _pact.prompt_id() == -1 and _bars.shown_prompt().is_empty(), "Focus %s" % in_focus)
	await _key(KEY_E)
	_check(group, "in Focus il tasto non apre la schermata", not _pact.is_open(), "")
	await _key(KEY_SPACE)
	await _until(func() -> bool: return not _time_system.focus_active and _pact.prompt_id() == id)
	_check(group, "fuori dal Focus torna", _pact.prompt_id() == id and not _bars.shown_prompt().is_empty(), "")
	# Nella raffica dopo il Focus (camera in BURST, bande nere) nemmeno: la
	# camera lo dice col suo segnale, qui lo si manda a mano.
	_camera.view_mode_changed.emit(CameraRig.Mode.BURST)
	await _frames(3)
	_check(group, "nella raffica dopo il Focus \"E · Patto\" sparisce", _pact.prompt_id() == -1 and _bars.shown_prompt().is_empty(), "")
	await _key(KEY_E)
	_check(group, "nella raffica il tasto non apre la schermata", not _pact.is_open(), "")
	_camera.view_mode_changed.emit(CameraRig.Mode.CLASSIC)
	await _frames(3)
	_check(group, "tornata la camera classica torna", _pact.prompt_id() == id and not _bars.shown_prompt().is_empty(), "")
	return id


# 3-4. Il tasto apre e ferma il gioco; rifiutare riprende e lascia l'élite col suo tempo.
func _test_open_and_decline(id: int) -> void:
	var group: String = "Aprire"
	var shown_before: int = _shown.size()
	await _key(KEY_E)
	_check(group, "il tasto apre la schermata, alle offerte", _pact.is_open() and _screen.shown_page() == "offerte" and _shown.size() == shown_before + 1, "pagina \"%s\"" % _screen.shown_page())
	_check(group, "il gioco è fermo (sim_speed 0)", _time_system.sim_speed == 0.0 and _pact_changes.back()[1] == true, "%.2f" % _time_system.sim_speed)
	_check(group, "mentre è aperta il cartellino non c'è", _bars.shown_prompt().is_empty(), "")
	var line: MonsterData = squad_members[FURETTO]
	var kind: EnemyData = _horde.enemy_types[FIRE_ELITE]
	var expected: String = "%s · %s" % [line.name_at(0), line.primary_type.display_name]
	_check(group, "torna lo stadio 1 della linea: %s" % _screen.shown_creature(), _screen.shown_creature() == expected and _screen.shown_creature_sprite() == line.sprite_at(0) and _shown.back()[0] == id and _shown.back()[1] == kind, "atteso %s" % expected)
	_check_offers(group, _shown.back()[2])
	# Fermo: il conto alla rovescia, il domatore.
	var left_before: float = _lying[id]["left"]
	var tamer_before: Vector2 = _tamer_pos
	_hold(KEY_D, true)
	await _wait(0.8)
	_hold(KEY_D, false)
	await _frames(2)
	_check(group, "fermo: i secondi a terra dell'élite non scendono (%.2f)" % left_before, is_equal_approx(_lying[id]["left"], left_before), "%.3f" % _lying[id]["left"])
	_check(group, "fermo: il domatore non si muove col tasto D", _tamer_pos.distance_to(tamer_before) < 0.001, "%.3f" % _tamer_pos.distance_to(tamer_before))
	# Rifiutare con Esc.
	var group_4: String = "Rifiutare"
	await _wait(SETTLE)
	await _key(KEY_ESCAPE)
	await _frames(2)
	_check(group_4, "Esc rifiuta: la schermata si chiude e il gioco riparte", not _pact.is_open() and _screen.shown_page() == "" and _time_system.sim_speed > 0.0 and _declined == PackedInt32Array([id]), "rifiuti %s" % [_declined])
	# Dopo il rifiuto il gioco riparte, e il conto alla rovescia con lui: i
	# secondi a terra scendono solo del tempo di gioco passato da quando la
	# schermata si è chiusa (qualche frame: sul PC di Davide 1/60 s l'uno,
	# qui col disegno fatto dal processore anche 0,1 s), non di quello a
	# schermata aperta.
	var resumed: float = _game_time - (_pact_changes.back()[2] as float) if not _pact_changes.back()[1] else INF
	var dropped: float = left_before - _lying.get(id, {}).get("left", -1.0)
	_check(group_4, "l'élite resta a terra col tempo che aveva (%.0f s solo in questa prova): scende solo del tempo di gioco dopo il rifiuto" % LONG_LYING, _lying.has(id) and absf(dropped - resumed) <= LEFT_TOLERANCE, "%.2f → %.2f: sceso di %.3f s, tempo di gioco dopo il rifiuto %.3f s" % [left_before, _lying[id].get("left", -1.0), dropped, resumed])
	_check(group_4, "\"E · Patto\" torna (il domatore è ancora vicino)", _pact.prompt_id() == id and not _bars.shown_prompt().is_empty(), "")
	_check(group_4, "nessun patto fatto", _accepted.is_empty(), "")
	# Rifiutare col tasto 4.
	await _key(KEY_E)
	await _wait(SETTLE)
	await _key(KEY_4)
	await _frames(2)
	_check(group_4, "il tasto 4 rifiuta", not _pact.is_open() and _time_system.sim_speed > 0.0 and _declined.size() == 2, "")
	# Rifiutare col clic.
	await _key(KEY_E)
	await _wait(SETTLE)
	await _click(_screen.click_point(-1))
	await _frames(2)
	_check(group_4, "il clic su \"Rifiuta\" rifiuta", not _pact.is_open() and _time_system.sim_speed > 0.0 and _declined.size() == 3, "")
	# Ogni apertura pesca di nuovo 3 offerte diverse.
	var fresh: bool = true
	for k: int in range(_shown.size() - 3, _shown.size()):
		fresh = fresh and _distinct_from_list(_shown[k][2])
	_check(group_4, "ogni apertura ha 3 offerte diverse dall'elenco", fresh and _shown.size() >= 3, "")
	var alternating: bool = _pact_changes.size() == 6
	for k: int in _pact_changes.size():
		alternating = alternating and _pact_changes[k][1] == (k % 2 == 0)
	_check(group_4, "pact_changed: aperto e chiuso a turno, 3 volte", alternating, "%s" % [_pact_changes.map(func(c: Array) -> bool: return c[1])])


# 5. Le pescate.
func _test_draws() -> void:
	var group: String = "Pescate"
	var seen: Dictionary = {}
	var all_ok: bool = true
	for n: int in DRAWS:
		var offers: Array[PactOfferData] = _pact.draw_offers()
		all_ok = all_ok and _distinct_from_list(offers)
		for offer: PactOfferData in offers:
			seen[offer] = true
	_check(group, "%d pescate: sempre 3 diverse, dall'elenco" % DRAWS, all_ok, "")
	_check(group, "escono tutte e 6 le offerte", seen.size() == _config.offers.size(), "%d" % seen.size())


# 6. Offerta, mostro, Indietro, segnale finale.
func _test_choose(id: int) -> void:
	var group: String = "Scegliere"
	var kind: EnemyData = _horde.enemy_types[FIRE_ELITE]
	var names_before: PackedStringArray = _names.duplicate()
	await _key(KEY_E)
	await _wait(SETTLE)
	var offers: Array = _shown.back()[2]
	var titles: PackedStringArray = _screen.shown_offer_titles().duplicate()
	await _key(KEY_2)
	_check(group, "il tasto 2 sceglie la seconda offerta e chiede chi lasciare", _screen.shown_page() == "mostri" and _asked.size() == 1 and _asked[0][2] == offers[1] and _asked[0][0] == id, "pagina \"%s\"" % _screen.shown_page())
	_check(group, "ancora fermo, nessun patto fatto", _time_system.sim_speed == 0.0 and _accepted.is_empty(), "")
	# Le carte dei mostri.
	var cards: PackedStringArray = _screen.shown_card_texts()
	var cards_ok: bool = cards.size() == 3
	var detail: PackedStringArray = PackedStringArray()
	for slot: int in mini(cards.size(), 3):
		var member: MonsterData = squad_members[slot]
		var passive: PassiveData = _squad_passive(slot)
		var want: PackedStringArray = [names_before[slot], "Stadio 1 · Liv. %d" % _levels.level_of(slot), "Passiva: %s" % passive.display_name]
		for piece: String in want:
			if not cards[slot].contains(piece):
				cards_ok = false
				detail.append("%s: manca \"%s\"" % [member.display_name, piece])
	_check(group, "le 3 carte: nome dello stadio, stadio e livello, passiva", cards_ok, "; ".join(detail) if not detail.is_empty() else " / ".join(cards).left(220))
	_check(group, "la talpa (colpo finale all'élite) è al livello %d" % _levels.level_of(TALPA), _levels.level_of(TALPA) > 1, "")
	_check(group, "solo il furetto è \"stessa linea\" (l'élite è Fioretto)", cards.size() == 3 and cards[0].contains("Stessa linea") and not cards[1].contains("Stessa linea") and not cards[2].contains("Stessa linea"), "")
	_check(group, "l'avviso: \"%s\"" % _screen.shown_warning(), _screen.shown_warning().contains("lo perdi, con livello, passiva e carte"), "")
	# Indietro con Esc: le stesse offerte.
	await _key(KEY_ESCAPE)
	_check(group, "Esc (Indietro) torna alle stesse offerte", _screen.shown_page() == "offerte" and _screen.shown_offer_titles() == titles and _pact.is_open() and _declined.size() == 3, "%s" % [_screen.shown_offer_titles()])
	# Clic sulla prima offerta, poi Indietro col clic.
	await _click(_screen.click_point(0))
	_check(group, "il clic sulla prima offerta chiede chi lasciare", _screen.shown_page() == "mostri" and _asked.size() == 2 and _asked[1][2] == offers[0], "")
	await _click(_screen.click_point(-1))
	_check(group, "il clic su \"Indietro\" torna alle offerte", _screen.shown_page() == "offerte" and _screen.shown_offer_titles() == titles, "")
	# Il tasto 4 da qui rifiuterebbe: si sceglie invece la terza col tasto 3.
	await _key(KEY_3)
	_check(group, "il tasto 3 sceglie la terza offerta", _screen.shown_page() == "mostri" and _asked.size() == 3 and _asked[2][2] == offers[2], "")
	_check(group, "fin qui nessun pact_accepted", _accepted.is_empty(), "")
	# Il clic sul secondo mostro (la talpa): le mosse della creatura che arriva.
	var talpa_name: String = names_before[TALPA]
	await _click(_screen.click_point(TALPA))
	await _frames(2)
	var chosen: Array[TechniqueData] = await _test_moves_page(id, kind, offers[2], titles, talpa_name)
	# Invio: il patto è fatto.
	await _key(KEY_ENTER)
	await _frames(3)
	group = "Scegliere"
	var moves_ok: bool = _recruit_moves.size() == 1 and _recruit_moves[0][0] == id and _recruit_moves[0][1] == TALPA and _recruit_moves[0][2] == chosen
	_check(group, "Invio: recruit_moves_chosen una volta, con le mosse scelte (%s)" % _names_of(chosen), moves_ok, "%s" % [_recruit_moves])
	var accepted_ok: bool = _accepted.size() == 1 and _accepted[0][0] == id and _accepted[0][1] == kind and _accepted[0][2] == offers[2] and _accepted[0][3] == TALPA
	_check(group, "pact_accepted una volta: élite %d, %s, %s, slot %d" % [id, kind.display_name, (offers[2] as PactOfferData).display_name, TALPA], accepted_ok, "%s" % [_accepted])
	_check(group, "prima le mosse, poi il patto", _final_order == PackedStringArray(["mosse", "patto"]), "%s" % [_final_order])
	_check(group, "la schermata si chiude e il gioco riparte", not _pact.is_open() and _screen.shown_page() == "" and _time_system.sim_speed > 0.0 and _pact_changes.back()[1] == false, "")
	await _frames(10)
	_check(group, "dopo, nessun pact_accepted in più", _accepted.size() == 1 and _recruit_moves.size() == 1, "%d" % _accepted.size())
	_check(group, "la squadra non cambia (lo farà il passo P4)", _names == names_before, "%s" % [_names])
	_check(group, "l'élite resta a terra (non sparisce)", _lying.has(id) and not _removals.has(id), "")
	_check(group, "patto fatto: \"E · Patto\" non torna, anche vicino", _pact.prompt_id() == -1 and _bars.shown_prompt().is_empty() and _tamer_pos.distance_to(_lying[id]["pos"]) < _config.radius, "")
	var shown_count: int = _shown.size()
	await _key(KEY_E)
	_check(group, "patto fatto: il tasto non lo riapre", not _pact.is_open() and _shown.size() == shown_count, "")


# 7. La pagina delle mosse della creatura che arriva al posto della talpa. Alla
# fine la pagina è aperta con le mosse restituite già scelte (le manda l'Invio
# della prova).
func _test_moves_page(id: int, kind: EnemyData, offer: PactOfferData, titles: PackedStringArray, left_name: String) -> Array[TechniqueData]:
	var group: String = "Mosse"
	var line: MonsterData = kind.monster
	var choices: Array[TechniqueData] = line.start_move_choices()
	var count: int = _pact.squad_config.start_move_count
	_check(group, "la creatura (%s) ha %d mosse nel gruppo d'inizio, se ne scelgono %d" % [line.name_at(0), choices.size(), count], choices.size() == 6 and count == 2 and _screen.move_pick_count() == count and _pact.move_pick_count(kind) == count, "%d, %d" % [choices.size(), _screen.move_pick_count()])
	_check(group, "il clic sul mostro apre la pagina delle mosse (moves_asked: élite %d, %s, slot %d)" % [id, offer.display_name, TALPA], _screen.shown_page() == "mosse" and _moves_asked.size() == 1 and _moves_asked[0][0] == id and _moves_asked[0][1] == kind and _moves_asked[0][2] == offer and _moves_asked[0][3] == TALPA, "pagina \"%s\", %s" % [_screen.shown_page(), _moves_asked])
	_check(group, "ancora fermo, nessun patto fatto", _time_system.sim_speed == 0.0 and _pact.is_open() and _accepted.is_empty() and _recruit_moves.is_empty(), "")
	var texts: PackedStringArray = _screen.shown_moves_texts()
	_check(group, "il titolo: \"%s\"" % texts[0], texts[0] == "Le mosse di %s" % line.name_at(0), "")
	_check(group, "l'offerta e chi si lascia: \"%s\"" % texts[1], texts[1].contains(offer.display_name) and texts[1].contains("al posto di %s" % left_name), "")
	var signatures: Array[TechniqueData] = line.signature_moves_at(0)
	var signatures_ok: bool = not signatures.is_empty()
	for move: TechniqueData in signatures:
		signatures_ok = signatures_ok and texts[2].contains("◆ %s" % move.display_name)
	_check(group, "le firme dello stadio 1 col rombo: \"%s\"" % texts[2], signatures_ok, "")
	_check(group, "la richiesta: \"%s\"" % texts[3], texts[3].contains("Scegli %d" % count), "")
	# Le carte: tutto il gruppo d'inizio, coi tasti Q E R F.
	var cards: PackedStringArray = _screen.shown_card_texts()
	var cards_ok: bool = cards.size() == choices.size() and _screen.move_choices() == choices
	var keys: PackedStringArray = MoveChoice.START_KEYS
	for k: int in mini(cards.size(), choices.size()):
		var move: TechniqueData = choices[k]
		for piece: String in ["[%s]" % keys[k], move.display_name, move.element_in(line, 0).display_name, TechniqueInfo.describe(move, move.element_in(line, 0))]:
			cards_ok = cards_ok and cards[k].contains(piece)
		for signature: TechniqueData in signatures:
			cards_ok = cards_ok and not cards[k].contains("| %s |" % signature.display_name)
	_check(group, "una carta per mossa del gruppo d'inizio: tasto, nome, elemento, descrizione (le firme no)", cards_ok, " / ".join(cards).left(260))
	var first: Array[TechniqueData] = [choices[0], choices[1]]
	_check(group, "già scelte le prime 2 (%s), segnate \"✓ Scelta\"" % _names_of(first), _screen.picked_moves() == first and _marked(cards) == [true, true, false, false, false, false] and texts[4].contains(choices[0].display_name), "%s" % [_marked(cards)])
	# R: la terza è rifiutata.
	await _wait(0.05)
	await _key(KEY_R)
	_check(group, "R con 2 già prese: rifiutata, non cambia niente", _screen.picked_moves() == first and _screen.move_refusals() == 1, _names_of(_screen.picked_moves()))
	# Q: lascia la prima.
	await _key(KEY_Q)
	var one: Array[TechniqueData] = [choices[1]]
	_check(group, "Q lascia %s; la riga dice che ne manca una" % choices[0].display_name, _screen.picked_moves() == one and _marked(_screen.shown_card_texts()) == [false, true, false, false, false, false] and _screen.shown_moves_texts()[4].contains("manca"), _screen.shown_moves_texts()[4])
	await _key(KEY_ENTER)
	_check(group, "con una sola Invio non chiude", _screen.shown_page() == "mosse" and _pact.is_open() and _accepted.is_empty() and _screen.move_refusals() == 2, "")
	await _click(_screen.click_point(-2))
	_check(group, "con una sola il clic su \"Stringi il patto\" non chiude", _screen.shown_page() == "mosse" and _pact.is_open() and _accepted.is_empty() and _screen.move_refusals() == 3, "")
	# Il sistema Patto non accetta mosse sbagliate.
	var wrong: Array = [
		[choices[1]] as Array[TechniqueData],
		[choices[0], choices[1], choices[2]] as Array[TechniqueData],
		[choices[1], choices[1]] as Array[TechniqueData],
		[choices[1], signatures[0]] as Array[TechniqueData],
		[choices[1], null] as Array[TechniqueData],
	]
	for list: Array[TechniqueData] in wrong:
		_pact.on_moves_picked(list)
	_check(group, "il sistema Patto rifiuta mosse sbagliate (una, tre, doppie, una firma, vuota)", _pact.is_open() and _accepted.is_empty() and _recruit_moves.is_empty(), "")
	# F prende la quarta; poi il clic lascia la seconda e prende la terza.
	await _key(KEY_F)
	var pair: Array[TechniqueData] = [choices[1], choices[3]]
	_check(group, "F prende %s" % choices[3].display_name, _screen.picked_moves() == pair and _marked(_screen.shown_card_texts()) == [false, true, false, true, false, false], _names_of(_screen.picked_moves()))
	await _click(_screen.click_point(1))
	await _click(_screen.click_point(2))
	pair = [choices[2], choices[3]]
	_check(group, "il clic lascia %s e prende %s" % [choices[1].display_name, choices[2].display_name], _screen.picked_moves() == pair and _marked(_screen.shown_card_texts()) == [false, false, true, true, false, false], _names_of(_screen.picked_moves()))
	await _click(_screen.click_point(0))
	_check(group, "il clic su una terza: rifiutata", _screen.picked_moves() == pair and _screen.move_refusals() == 4, _names_of(_screen.picked_moves()))
	# Indietro: Esc, poi il clic, poi il tasto 4.
	var asked: int = _asked.size()
	await _key(KEY_ESCAPE)
	_check(group, "Esc (Indietro) torna alla scelta del mostro, con la stessa offerta", _screen.shown_page() == "mostri" and _asked.size() == asked + 1 and _asked.back()[2] == offer and _pact.is_open() and _accepted.is_empty() and _declined.size() == 3, "pagina \"%s\"" % _screen.shown_page())
	await _key(KEY_2)
	_check(group, "di nuovo la talpa (tasto 2): la pagina riparte dalle prime 2", _screen.shown_page() == "mosse" and _moves_asked.size() == 2 and _screen.picked_moves() == first and _screen.move_refusals() == 0, _names_of(_screen.picked_moves()))
	await _click(_screen.click_point(-1))
	_check(group, "il clic su \"Indietro\" torna alla scelta del mostro", _screen.shown_page() == "mostri" and _asked.size() == asked + 2, "")
	await _key(KEY_2)
	await _key(KEY_4)
	_check(group, "il tasto 4 torna alla scelta del mostro", _screen.shown_page() == "mostri" and _asked.size() == asked + 3 and _moves_asked.size() == 3, "")
	# Esc dalla scelta del mostro: ancora le stesse offerte.
	await _key(KEY_ESCAPE)
	_check(group, "e da lì Esc torna alle stesse offerte", _screen.shown_page() == "offerte" and _screen.shown_offer_titles() == titles, "")
	await _key(KEY_3)
	await _key(KEY_2)
	_check(group, "offerta 3, talpa: di nuovo le mosse", _screen.shown_page() == "mosse" and _moves_asked.size() == 4 and _moves_asked[3][2] == offer and _moves_asked[3][3] == TALPA, "")
	# Le mosse che si tengono: la seconda e la terza (Q lascia, R prende).
	await _key(KEY_Q)
	await _key(KEY_R)
	pair = [choices[1], choices[2]]
	_check(group, "Q e R: %s" % _names_of(pair), _screen.picked_moves() == pair and _screen.shown_moves_texts()[4] == "Scelte: %s" % _names_of(pair), _screen.shown_moves_texts()[4])
	_check(group, "fin qui nessun patto fatto", _accepted.is_empty() and _recruit_moves.is_empty(), "")
	return pair


# 8. Sparito l'élite, il patto non si apre più.
func _test_removed() -> void:
	var group: String = "Sparito"
	await _move_tamer(Vector2(-6.0, 3.0))
	await _spawn_elite(EARTH_ELITE, _tamer_pos + Vector2(3.0, 0.0))
	var id: int = _last_elite_id()
	_kill_at(_feet(id), AttackInfo.SOURCE_NONE)
	await _until(func() -> bool: return _lying.has(id))
	if not _lying.has(id):
		_check(group, "il secondo élite è a terra", false, "")
		return
	await _move_tamer(_lying[id]["pos"] + Vector2(0.0, _config.radius - 0.4))
	await _frames(3)
	_check(group, "a terra e vicino: \"E · Patto\" c'è", _pact.prompt_id() == id, "")
	await _until(func() -> bool: return _removals.has(id))
	await _frames(3)
	_check(group, "sparito l'élite (elite_removed), il cartellino se ne va", _removals.has(id) and _pact.prompt_id() == -1 and _bars.shown_prompt().is_empty(), "")
	var opened: int = _shown.size()
	await _key(KEY_E)
	_check(group, "e il tasto non apre il patto", not _pact.is_open() and _shown.size() == opened and _time_system.sim_speed > 0.0, "")


func _finish() -> void:
	if _failures.is_empty():
		print("Patto: tutto come previsto (%d controlli)." % _checks)
	else:
		print("Patto: qualcosa non va (%d controlli su %d):" % [_failures.size(), _checks])
		for line: String in _failures:
			print("  - " + line)
	if _quit_at_end:
		get_tree().quit()


# --- Posa -----------------------------------------------------------------------

func _play_pose() -> void:
	await _frames(3)
	_horde._kind_defeated_seconds[FIRE_ELITE] = LONG_LYING
	var center: Vector2 = _tamer_pos + Vector2(0.0, -2.5)
	await _spawn_elite(FIRE_ELITE, center)
	var id: int = _last_elite_id()
	_kill_at(_feet(id), TALPA)
	await _until(func() -> bool: return _lying.has(id))
	await _move_tamer(_lying[id]["pos"] + Vector2(0.0, _config.radius - 0.3))
	await _frames(10)
	if _pose == 3:
		return
	await _key(KEY_E)
	if _pose >= 2:
		await _wait(SETTLE)
		await _key(KEY_1)
	if _pose == 4:
		await _key((KEY_1 + TALPA) as Key)
		await _key(KEY_Q)
		await _key(KEY_R)
		# Il mouse sopra una carta, per vedere il bordo acceso.
		var motion: InputEventMouseMotion = InputEventMouseMotion.new()
		motion.position = _screen.click_point(3)
		motion.global_position = motion.position
		get_viewport().push_input(motion, true)


# --- Aiuti ----------------------------------------------------------------------

# Per ogni carta della pagina delle mosse: se è segnata "✓ Scelta".
func _marked(cards: PackedStringArray) -> Array[bool]:
	var marks: Array[bool] = []
	for text: String in cards:
		marks.append(text.contains("✓ Scelta"))
	return marks


func _names_of(moves: Array[TechniqueData]) -> String:
	var names: PackedStringArray = PackedStringArray()
	for move: TechniqueData in moves:
		names.append(move.display_name if move != null else "-")
	return ", ".join(names)


func _check_offers(group: String, offers: Array) -> void:
	var titles: PackedStringArray = _screen.shown_offer_titles()
	var same: bool = titles.size() == offers.size()
	for k: int in mini(titles.size(), offers.size()):
		same = same and titles[k] == (offers[k] as PactOfferData).display_name
	_check(group, "3 offerte diverse dall'elenco: %s" % ", ".join(titles), _distinct_from_list(offers) and same and _screen.shown_card_texts().size() == 3, "")


func _distinct_from_list(offers: Array) -> bool:
	if offers.size() != _config.offer_count:
		return false
	var seen: Dictionary = {}
	for offer: Variant in offers:
		if not _config.offers.has(offer) or seen.has(offer):
			return false
		seen[offer] = true
	return true


# La passiva che la squadra ha detto per lo slot (dalla prova: quella scelta).
func _squad_passive(slot: int) -> PassiveData:
	var choices: Array[PassiveData] = squad_members[slot].passives_at(0)
	return choices[1] if choices.size() > 1 else null


# Il domatore in quel punto (come se ci fosse arrivato camminando).
func _move_tamer(at: Vector2) -> void:
	_tamer.global_position = Vector3(at.x, _tamer.global_position.y, at.y)
	_tamer.position_changed.emit(_tamer.global_position)
	await _frames(2)


# Un élite di quel tipo (come lo chiederebbe la run), messo in quel punto e
# tenuto fermo.
func _spawn_elite(kind: int, at: Vector2) -> void:
	_horde.on_elite_requested(_horde.enemy_types[kind])
	var i: int = _horde._count - 1
	_horde._pos[i] = at
	_horde._knock[i] = Vector2.ZERO
	_horde._pin_left[i] = INF
	await _frames(2)


func _last_elite_id() -> int:
	return _horde._elite_serial - 1


# Dove ha i piedi l'élite con quel numero.
func _feet(id: int) -> Vector2:
	for i: int in _horde._count:
		if _horde._elite_id[i] == id:
			return _horde._pos[i]
	return Vector2.INF


# Un colpo che uccide il nemico più vicino al punto, con quell'autore.
func _kill_at(at: Vector2, source: int) -> void:
	var attack: AttackInfo = AttackInfo.new(KILL_DAMAGE, null, false)
	attack.leaves_mark = false
	attack.single_target = true
	attack.source = source
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, at, at, 0.3, attack)


# Il segno sopra l'élite sconfitto con quel numero (vuoto se non c'è).
func _sign_of(id: int) -> Dictionary:
	for bar: Dictionary in _bars.shown_bars():
		if bar["id"] == id and bar["defeated"]:
			return bar
	return {}


func _check(group: String, what: String, ok: bool, detail: String) -> void:
	_checks += 1
	print("  [%s] %s: %s (%s)" % ["ok" if ok else "NO", group, what, detail])
	if not ok:
		_failures.append("%s: %s (%s)" % [group, what, detail])


# Un tasto vero, premuto e lasciato.
func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		_hold(code, pressed)
		await _frames(2)


func _hold(code: Key, pressed: bool) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)


# Un clic vero col tasto sinistro in quel punto dello schermo.
func _click(at: Vector2) -> void:
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	get_viewport().push_input(motion, true)
	await _frames(1)
	for pressed: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = at
		event.global_position = at
		get_viewport().push_input(event, true)
		await _frames(2)


func _frames(count: int) -> void:
	for n: int in count:
		await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _until(done: Callable, limit: float = WAIT_LIMIT) -> void:
	var end: float = _time + limit
	while not done.call() and _time < end:
		await get_tree().process_frame
