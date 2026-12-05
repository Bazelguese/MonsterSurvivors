extends CanvasLayer
## Scena di prova del passo 26c: gli stadi 2 e 3 della linea della talpa
## (Ciottolo → Scavino → Drusore). Squadra: la talpa da sola.
## La porta allo stadio 2 (livello 5) e poi al 3 (frammenti di cristallo
## lasciati dai nemici di Terra e raccolti dal domatore) con i sistemi
## Evoluzione e Oggetti a terra veri; controlla nome, tecniche e movimento
## (stadio 1 in superficie, stadi 2 e 3 sotto terra), lancia le due tecniche
## nuove (Trivella, Pioggia di cristalli) e prova le 4 passive nuove
## (Riemersione, Scavo rapido, Occhi aperti, Gallerie profonde), senza e con. Ogni
## controllo nel pannello Output: "[ok]" oppure "[NO]". Alla fine: "Talpa stadi
## 2-3: tutto come previsto" oppure l'elenco di cosa non va. Con
## -- --quit-at-end si chiude da sola.
## Dal passo M4 (quattro posti) la talpa parte con la firma Fault Line e
## Boulder Toss; allo stadio 2 arriva la firma Undermine, allo stadio 3 niente.
## Crystal Shower la impara (lista a livello): la prova gliela dà a inizio run
## (set_start_moves, con Boulder Toss).
## Dal passo M14 (sotto e sopra) la talpa si carica sotto terra, lo Spuntone
## la fa uscire e spende la carica, e Fault Line e Undermine la spendono: la
## prova tiene fermi i suoi Spuntoni (tranne in Occhi aperti, a carica zero),
## così i viaggi restano "sotto una volta, fuori una volta", e il danno atteso
## di Undermine è quello della tecnica per il moltiplicatore della carica al
## lancio (technique_empowered). Gallerie profonde ha preso il posto di
## Schegge. La carica la prova da vicino test_talpa_charge.
##
## Per avere situazioni sicure (non lasciate al caso) la prova:
## - fa arrivare all'orda il "lato con più nemici" scelto da lei (passa alla
##   Squadra quello che dice l'orda, ma coi conti dei lati suoi), così sa dove
##   deve andare la talpa;
## - usa nemici di prova robusti (300 HP) e un nemico di Terra fortissimo, che
##   muore solo quando lo decide la prova;
## - solo in questa prova, i nemici di Terra lasciano sempre un frammento.
##
## -- --pose=1 (sotto terra da un lato all'altro), --pose=2 (Trivella) o
## --pose=3 (Pioggia di cristalli, allo stadio 3): niente prove, solo quella
## cosa ripetuta, per guardarla.

## Solo in questa prova: ogni nemico di Terra sconfitto lascia un frammento.
const DROP_CHANCE_IN_TEST: float = 1.0
## Tolleranza relativa sui numeri; tolleranza sui tempi (secondi di gioco).
const NUMBER_TOLERANCE: float = 0.01
const TIME_TOLERANCE: float = 0.15
## Per quanti secondi di gioco aspettare al massimo una ricarica o un evento.
const WAIT_LIMIT: float = 30.0
## La talpa è l'unica della squadra.
const TALPA: int = 0
## Le mosse che la prova usa (i file).
const FAULT_LINE: TechniqueData = preload("res://data/moves/signatures/fault_line.tres")
const BOULDER_TOSS: TechniqueData = preload("res://data/moves/earth/boulder_toss.tres")
const CRYSTAL_SHOWER: TechniqueData = preload("res://data/moves/earth/crystal_shower.tres")
const UNDERMINE: TechniqueData = preload("res://data/moves/signatures/undermine.tres")
## I tipi di nemico della scena: quello di prova e quello di Terra.
const PLAIN_KIND: int = 0
const EARTH_KIND: int = 1
## Lati dell'anello del Perimetro: 0 = alto, 1 = destra, 2 = basso, 3 = sinistra.
const SIDE_TOP: int = 0
const SIDE_BOTTOM: int = 2
## Movimento: quanto vicino al centro del lato deve arrivare, quanto può
## scostarsi dall'anello mentre va, quanti secondi deve restare ferma per
## dire che è arrivata.
const ARRIVE_SLACK: float = 0.05
const LOOP_SLACK: float = 0.05
const SETTLE_SECONDS: float = 0.5
## Trivella: quanto torna vicino al suo posto sull'anello, e quanti nemici
## almeno attorno al punto mirato.
const BACK_HOME_SLACK: float = 0.1
const TARGET_MIN_INSIDE: int = 3
## Frammenti: un nemico "tocca" il domatore entro questa distanza (i
## frammenti cadono dove muore il nemico e il domatore li prende entro 1,2).
const TOUCH_DISTANCE: float = 1.0
## Pioggia di cristalli: quanti nemici almeno nel cerchio prima di lanciarla.
const RAIN_MIN_INSIDE: int = 15
## Occhi aperti: quanti Spuntoni almeno per controllo; dove la prova mette i
## tre nemici (distanze dalla talpa: il debole verso il domatore, il forte di
## lato, il più forte oltre il raggio dello Spuntone di tanto) e la loro vita.
const STRONG_SPIKES: int = 3
const EYES_NEAR_DISTANCE: float = 2.0
const EYES_STRONG_DISTANCE: float = 6.0
const EYES_FAR_MARGIN: float = 2.0
const EYES_WEAK_HP: float = 1000.0
const EYES_STRONG_HP: float = 1000000.0
const EYES_STRONGEST_HP: float = 10000000.0
## Raggio del colpo che toglie tutti i nemici dal campo.
const CLEAR_RADIUS: float = 1000.0
## Gli HP del domatore durante le prove.
const TAMER_HP: int = 100000
## Un colpo che uccide di sicuro (nessun autore).
const KILL_DAMAGE: float = 10000000.0

static var _quit_at_end: bool = false
static var _pose: int = 0

## La talpa.
@export var squad_members: Array[MonsterData] = []
@export var squad: Squad
@export var horde: Horde
@export var combat: CombatSystem
@export var tamer: Tamer
@export var evolution: EvolutionSystem
@export var pickups: Pickups
## Ogni quanti secondi arrivano altri nemici di prova, e quanti; solo se in
## tutto sono meno di max_enemies.
@export var spawn_every: float = 2.0
@export var spawn_amount: int = 30
@export var max_enemies: int = 150

var _failures: PackedStringArray = PackedStringArray()
var _checks: int = 0
var _data: MonsterData
var _techniques: Array[TechniqueData] = []  # quelle in campo, dalla squadra
var _owner_slots: PackedInt32Array = PackedInt32Array()
var _cooldowns: PackedFloat32Array = PackedFloat32Array()
var _cooldowns_prev: PackedFloat32Array = PackedFloat32Array()
var _cooldown_emits: int = 0  # quante volte la squadra ha mandato le ricariche in questo frame
var _positions: PackedVector2Array = PackedVector2Array()
var _names: PackedStringArray = PackedStringArray()
var _passives: Array[PassiveData] = []
var _tamer_pos: Vector2 = Vector2.ZERO
var _enemy_count: int = 0
var _time: float = 0.0
var _spawn_left: float = 0.0
var _spawning: bool = true
var _label: Label
var _current: String = ""

# Il lato con più nemici che la prova fa arrivare alla squadra (-1 = quello vero).
var _forced_side: int = -1
var _threat_strongest: Vector2 = Vector2.INF

# Quello che si registra mentre si prova.
var _launches: Dictionary = {}  # slot -> [tempo, origine, a, b]
var _area_hits: Array = []  # [tempo, forma, a, misura, colpo]
var _base_hits: Array = []  # attacchi base della talpa: [tempo, forma, a, misura, colpo, origine, il più vicino, il più forte]
var _burrows: Array = []  # [tempo, sotto terra, punto]
var _crystals: Array = []  # [tempo, punto, nemico colpito, schegge]
var _struck: Array = []  # [tempo, quanti, autore, tecnica, ricariche prima, ricariche dopo, quante volte nel frame]
var _drops: Array = []  # [tempo, punto]
var _collected: int = 0
var _log: Array = []  # [tempo, punto della talpa, sotto terra, si vede, mucchietti di terra]
var _offered: bool = false
# Spuntoni della talpa fermi (la prova sposta in avanti il suo prossimo colpo).
var _freeze_talpa: bool = true
# Moltiplicatore del danno mandato con technique_empowered, per slot (l'ultimo).
var _empowered: Dictionary = {}
var _evolved_how: String = ""


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--quit-at-end":
			_quit_at_end = true
		elif arg.begins_with("--pose="):
			_pose = arg.trim_prefix("--pose=").to_int()
	_data = squad_members[TALPA]
	_data.stages[2].item_drop_chance = DROP_CHANCE_IN_TEST
	_label = Label.new()
	_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_label.offset_right = -16.0
	_label.offset_top = 16.0
	_label.add_theme_font_size_override(&"font_size", 22)
	_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_label.add_theme_constant_override(&"outline_size", 6)
	add_child(_label)
	squad.techniques_ready.connect(_on_techniques)
	squad.techniques_changed.connect(_on_techniques)
	squad.technique_cooldowns_changed.connect(_on_cooldowns)
	squad.monster_positions_changed.connect(_on_positions)
	squad.monster_names_changed.connect(func(names: PackedStringArray) -> void: _names = names)
	squad.passives_changed.connect(func(passives: Array[PassiveData]) -> void: _passives = passives.duplicate())
	squad.technique_launched.connect(_on_technique_launched)
	squad.technique_empowered.connect(func(slot: int, multiplier: float) -> void: _empowered[slot] = multiplier)
	squad.burrow_changed.connect(func(_monster: int, under: bool, point: Vector2) -> void: _burrows.append([_time, under, point]))
	# Gli attacchi base della talpa si guardano prima del combattimento (che
	# li applica all'orda): così il nemico più vicino è quello che ha visto la
	# Squadra, prima che il colpo lo tocchi.
	squad.base_area_attack_fired.disconnect(combat.on_base_area_attack_fired)
	squad.base_area_attack_fired.connect(_on_base_area_attack_fired)
	squad.base_area_attack_fired.connect(combat.on_base_area_attack_fired)
	# Il lato con più nemici lo decide la prova (vedi _on_threat).
	horde.threat_updated.disconnect(squad.on_threat_updated)
	horde.threat_updated.connect(_on_threat)
	horde.enemies_struck.connect(_on_struck)
	horde.enemy_count_changed.connect(func(count: int) -> void: _enemy_count = count)
	combat.area_damage_requested.connect(_on_area_damage_requested)
	combat.crystal_fell.connect(func(point: Vector2, hit: Vector2, shards: PackedVector2Array) -> void: _crystals.append([_time, point, hit, shards]))
	evolution.item_drop_requested.connect(func(point: Vector2, _monster: int, _color: Color) -> void: _drops.append([_time, point]))
	evolution.evolution_offered.connect(func(_monster: int, _monster_data: MonsterData, _from: int, _to: int, _how: String) -> void: _offered = true)
	evolution.evolved.connect(func(_monster: int, _stage: int, _old: String, _new: String, how: String) -> void: _evolved_how = how)
	pickups.item_collected.connect(func(_monster: int) -> void: _collected += 1)
	tamer.position_changed.connect(func(p: Vector3) -> void: _tamer_pos = Vector2(p.x, p.z))
	# Il domatore non deve morire durante le prove.
	tamer.data.max_hp = TAMER_HP
	tamer.on_heal_requested(1.0)
	# Nessuna passiva scelta all'inizio: le mette la prova, una alla volta.
	# Le mosse d'inizio della talpa: Boulder Toss e Crystal Shower (vedi sopra).
	squad.set_start_moves(TALPA, [BOULDER_TOSS, CRYSTAL_SHOWER] as Array[TechniqueData])
	squad.on_squad_chosen(squad_members)
	horde.spawn(spawn_amount * 2, PLAIN_KIND)
	_spawn_left = spawn_every
	if _pose > 0:
		_show_pose.call_deferred()
	else:
		_run.call_deferred()


func _process(delta: float) -> void:
	_time += delta
	_spawn_left -= delta
	if _spawn_left <= 0.0:
		_spawn_left = spawn_every
		if _spawning and _enemy_count < max_enemies:
			horde.spawn(spawn_amount, PLAIN_KIND)
	if tamer.hp > 0 and tamer.hp * 2 < tamer.data.max_hp:
		tamer.on_heal_requested(1.0)
	if _freeze_talpa and squad._attack_timer.size() > TALPA:
		squad._attack_timer[TALPA] = INF
	var shown: String = _names[TALPA] if _names.size() > TALPA else ""
	_label.text = "Talpa, stadi 2 e 3: %s\n%s\n%s\nNemici: %d" % [shown, _current, evolution.progress_text(TALPA), _enemy_count]
	# Questo nodo viene dopo la squadra: da qui riparte il conto per il frame dopo.
	_cooldown_emits = 0


# --- Il giro delle prove ------------------------------------------------------

func _run() -> void:
	print("Talpa stadi 2-3: squadra %s." % _data.name_at(0))
	await _wait(3.0)
	var stage_2: StageData = _data.stages[1]
	var stage_3: StageData = _data.stages[2]
	_check("stadio 1", "cammina lungo il bordo (PATROL_EDGE)", squad._behavior(TALPA) == MonsterData.Behavior.PATROL_EDGE, "movimento %d" % squad._behavior(TALPA))
	var start: Array[TechniqueData] = [FAULT_LINE, BOULDER_TOSS, CRYSTAL_SHOWER]
	_check("stadio 1", "parte con %s" % _names_of(start), _has_moves(TALPA, start), "mosse: %s" % _moves_text(TALPA))
	_check("stadio 1", "l'HUD dice Evolve: Liv. %d" % stage_2.evolution_level, evolution.progress_text(TALPA) == "Evolve: Liv. %d" % stage_2.evolution_level, evolution.progress_text(TALPA))
	await _test_trip("stadio 1", SIDE_TOP, SIDE_BOTTOM, false, null)

	_current = "stadio 2"
	print("Stadio 2: %s" % stage_2.display_name)
	evolution.on_monster_level_changed(TALPA, stage_2.evolution_level, 0.0, 1.0)
	await _evolve(1, 0)
	var drill: int = _slot_of_move(TALPA, UNDERMINE)
	var full: Array[TechniqueData] = [FAULT_LINE, BOULDER_TOSS, CRYSTAL_SHOWER, UNDERMINE]
	_check("stadio 2", "arriva la firma Undermine nel quarto posto: %s" % _names_of(full), _has_moves(TALPA, full), "mosse: %s" % _moves_text(TALPA))
	_check("stadio 2", "si chiama %s" % stage_2.display_name, _names.size() > TALPA and _names[TALPA] == stage_2.display_name, "nome: %s" % (_names[TALPA] if _names.size() > TALPA else "?"))
	_check("stadio 2", "va sotto terra lungo il bordo (UNDERGROUND_EDGE)", squad._behavior(TALPA) == MonsterData.Behavior.UNDERGROUND_EDGE, "movimento %d" % squad._behavior(TALPA))
	_check("stadio 2", "l'HUD dice Evolve: Frammenti 0/%d · o Liv. %d" % [stage_3.evolution_count, stage_3.fallback_level], evolution.progress_text(TALPA) == "Evolve: Frammenti 0/%d  ·  o Liv. %d" % [stage_3.evolution_count, stage_3.fallback_level], evolution.progress_text(TALPA))
	squad.set_passive(TALPA, null)
	await _test_trip("stadio 2, senza Riemersione", SIDE_BOTTOM, SIDE_TOP, true, null)
	await _test_trip("stadio 2, con Riemersione", SIDE_TOP, SIDE_BOTTOM, true, stage_2.passives[0])
	await _test_drill(drill, null)
	await _test_drill(drill, stage_2.passives[0])
	await _test_quick_dig(drill, stage_2.passives[1])

	_current = "stadio 3"
	print("Stadio 3: %s" % stage_3.display_name)
	squad.set_passive(TALPA, null)
	await _test_fragments(stage_3)
	_check("stadio 3", "ci arriva coi frammenti", _evolved_how.contains(stage_3.item_name), "come: %s" % _evolved_how)
	var rain: int = _slot_of_move(TALPA, CRYSTAL_SHOWER)
	_check("stadio 3", "nessuna mossa nuova (Crystal Shower non arriva più con lo stadio): %s" % _names_of(full), _has_moves(TALPA, full) and _data.stage_signature_moves(2).is_empty(), "mosse: %s" % _moves_text(TALPA))
	_check("stadio 3", "si chiama %s" % stage_3.display_name, _names.size() > TALPA and _names[TALPA] == stage_3.display_name, "nome: %s" % (_names[TALPA] if _names.size() > TALPA else "?"))
	_check("stadio 3", "va sotto terra lungo il bordo (UNDERGROUND_EDGE)", squad._behavior(TALPA) == MonsterData.Behavior.UNDERGROUND_EDGE, "movimento %d" % squad._behavior(TALPA))
	_check("stadio 3", "l'HUD non dice più niente (stadio finale)", evolution.progress_text(TALPA) == "", evolution.progress_text(TALPA))
	squad.set_passive(TALPA, null)
	await _test_trip("stadio 3", SIDE_BOTTOM, SIDE_TOP, true, null)
	await _test_rain(rain)
	await _test_deep_tunnels(stage_3.passives[1])
	await _test_open_eyes(stage_3.passives[0])
	# Alla fine con la prima passiva dello stadio 3, per vederla nell'HUD.
	squad.set_passive(TALPA, stage_3.passives[0])
	_report()


func _report() -> void:
	print("")
	if _failures.is_empty():
		print("Talpa stadi 2-3: tutto come previsto (%d controlli)." % _checks)
	else:
		print("Talpa stadi 2-3: qualcosa non va (%d controlli su %d):" % [_failures.size(), _checks])
		for line: String in _failures:
			print("  - " + line)
	_current = "finito: %s" % ("tutto come previsto" if _failures.is_empty() else "%d problemi" % _failures.size())
	if _quit_at_end:
		get_tree().quit()


# Come nel gioco: il sistema Evoluzione apre l'evoluzione (qui si aspetta che
# la offra) e si sceglie la passiva numero pick; la Squadra cambia stadio.
func _evolve(stage: int, pick: int) -> void:
	await _wait_offered()
	_check("stadio %d" % (stage + 1), "l'evoluzione parte", _offered, "")
	_offered = false
	evolution.on_passive_picked(pick)
	await _wait(0.2)
	var passive: PassiveData = _data.stages[stage].passives[pick]
	_check("stadio %d" % (stage + 1), "passiva attiva %s" % passive.display_name, _passives.size() > TALPA and _passives[TALPA] == passive, "attiva: %s" % (_passives[TALPA].display_name if _passives.size() > TALPA and _passives[TALPA] != null else "nessuna"))


# Per guardare: il movimento sotto terra, la Trivella o la Pioggia di
# cristalli, ripetuti. Anche qui la talpa evolve col sistema Evoluzione.
func _show_pose() -> void:
	evolution.on_monster_level_changed(TALPA, _data.stages[1].evolution_level, 0.0, 1.0)
	await _wait_offered()
	_offered = false
	evolution.on_passive_picked(0)
	await _wait(0.2)
	if _pose == 3:
		for k: int in _data.stages[2].evolution_count:
			evolution.on_item_collected(TALPA)
		await _wait_offered()
		evolution.on_passive_picked(1)
		await _wait(0.2)
	else:
		squad.set_passive(TALPA, null)
	await _wait(2.0)
	if _pose == 1:
		_current = "posa: sotto terra da un lato all'altro"
		var side: int = SIDE_TOP
		while true:
			_forced_side = side
			await _wait(4.0)
			side = (side + 2) % 4
		return
	var slot: int = _slot_of_move(TALPA, UNDERMINE if _pose == 2 else CRYSTAL_SHOWER)
	_current = "posa: %s" % _techniques[slot].display_name
	while true:
		await _wait_ready([slot])
		var center: Vector2 = _tamer_pos
		if _pose == 2:
			center = await _crowd_in_range(_techniques[slot], TARGET_MIN_INSIDE)
		_cast_at(slot, _within_range(slot, center))
		await _wait(1.0)


func _wait_offered() -> void:
	var waited: float = 0.0
	while not _offered and waited < 3.0:
		await _wait(0.05)
		waited += 0.05


# --- Movimento ------------------------------------------------------------------

# Un viaggio lungo l'anello del Perimetro: prima la talpa si ferma al centro
# del lato from, poi la prova le fa credere che i nemici siano dal lato to.
# Stadio 1 (underground = false): cammina in superficie. Stadi 2 e 3: va sotto
# terra appena parte (non si vede, resta la terra smossa), segue l'anello e
# spunta fuori una volta sola al centro del lato to. Con Riemersione (passive),
# quando spunta fa uno Spuntone attorno a sé; senza, no.
func _test_trip(group: String, from: int, to: int, underground: bool, passive: PassiveData) -> void:
	_current = "%s: dal lato %d al lato %d" % [group, from, to]
	squad.set_passive(TALPA, passive)
	_forced_side = from
	var settled: bool = await _wait_settled(_side_center(from))
	_check(group, "si ferma al centro del lato %d, fuori dal terreno" % from, settled and squad._underground[TALPA] == 0 and squad._views[TALPA].visible, "a %.2f dal centro" % _talpa_world().distance_to(_tamer_pos + _side_center(from)))
	# Sotto e sopra (passo M14): si parte a carica zero.
	squad._set_burrow_charge(TALPA, 0.0)
	var start: float = _time
	var log_start: int = _log.size()
	_forced_side = to
	var arrived: bool = await _wait_settled(_side_center(to))
	var trip: Array = _log.slice(log_start)
	var burrows: Array = _burrows.filter(func(b: Array) -> bool: return b[0] >= start)
	var target: Vector2 = _tamer_pos + _side_center(to)
	_check(group, "arriva al centro del lato %d" % to, arrived, "a %.2f" % _talpa_world().distance_to(target))
	# Sull'anello per tutto il viaggio (strada relativa al domatore, che sta fermo).
	var off_loop: float = 0.0
	for entry: Array in trip:
		var offset: Vector2 = (entry[1] as Vector2) - _tamer_pos
		off_loop = maxf(off_loop, squad._point_on_loop(squad._nearest_loop_distance(offset)).distance_to(offset))
	_check(group, "per tutto il viaggio resta sull'anello del Perimetro", off_loop <= LOOP_SLACK, "al massimo a %.3f" % off_loop)
	if not underground:
		var hidden: int = trip.filter(func(e: Array) -> bool: return e[2] or not e[3]).size()
		_check(group, "cammina in superficie: mai sotto terra, sempre visibile", burrows.is_empty() and hidden == 0 and trip.size() > 0, "%d cambi, %d frame nascosta su %d" % [burrows.size(), hidden, trip.size()])
		return
	var downs: Array = burrows.filter(func(b: Array) -> bool: return b[1])
	var ups: Array = burrows.filter(func(b: Array) -> bool: return not b[1])
	_check(group, "va sotto terra una volta sola, quando parte, e riemerge una volta sola", downs.size() == 1 and ups.size() == 1 and downs[0][0] < ups[0][0] and downs[0][0] - start <= _data.side_check_interval + TIME_TOLERANCE, "%d volte sotto, %d fuori%s" % [downs.size(), ups.size(), (", partita dopo %.2f s" % (downs[0][0] - start)) if not downs.is_empty() else ""])
	if downs.size() != 1 or ups.size() != 1:
		return
	var dig_time: float = downs[0][0]
	var up_time: float = ups[0][0]
	var during: Array = trip.filter(func(e: Array) -> bool: return e[0] > dig_time and e[0] < up_time)
	var shown: int = during.filter(func(e: Array) -> bool: return not e[2] or e[3]).size()
	var dirt: int = during.filter(func(e: Array) -> bool: return e[4] > 0).size()
	_check(group, "sotto terra non si vede, e lascia la terra smossa", during.size() > 0 and shown == 0 and dirt == during.size(), "%d frame sotto terra: %d visibile, %d con la terra smossa" % [during.size(), shown, dirt])
	# Sotto e sopra (passo M14): sotto terra si carica.
	var charged: bool = during.size() > 1 and (during[during.size() - 1][5] as float) > (during[0][5] as float)
	_check(group, "sotto terra si carica (sotto e sopra)", charged and squad.burrow_charge_of(TALPA) > 0.0, "carica all'arrivo %.2f" % squad.burrow_charge_of(TALPA))
	# Fermo = fuori: nei frame prima di partire e dopo l'arrivo non si muove ed è fuori.
	var after: Array = trip.filter(func(e: Array) -> bool: return e[0] > up_time)
	var after_ok: bool = not after.is_empty()
	for entry: Array in after:
		after_ok = after_ok and not entry[2] and entry[3] and (entry[1] as Vector2).distance_to(ups[0][2]) < 0.001
	_check(group, "spunta fuori al centro del lato %d e lì resta, visibile" % to, (ups[0][2] as Vector2).distance_to(target) <= ARRIVE_SLACK and after_ok, "spunta a %.3f dal centro" % (ups[0][2] as Vector2).distance_to(target))
	var spikes: Array = _base_hits.filter(func(h: Array) -> bool: return h[0] >= start and h[1] == TechniqueData.Shape.CIRCLE and (h[2] as Vector2).distance_to(ups[0][2]) < 0.01)
	if passive == null:
		_check(group, "senza Riemersione: nessuno Spuntone dove spunta", spikes.is_empty(), "%d" % spikes.size())
		return
	var area: float = squad._stat_multiplier(TALPA, MonsterData.Stat.AREA)
	var power: float = squad._stat_multiplier(TALPA, MonsterData.Stat.POWER)
	var ok: bool = spikes.size() == 1 and is_equal_approx(spikes[0][0], up_time)
	if ok:
		var attack: AttackInfo = spikes[0][4]
		ok = _near(spikes[0][3], passive.radius * area) and _near(attack.damage, _data.base_damage * power) and attack.attack_type == _data.primary_type and attack.source == TALPA
	_check(group, "con Riemersione: quando spunta, uno Spuntone attorno a sé (raggio %.2f, danno %.2f di Terra)" % [passive.radius * area, _data.base_damage * power], ok, "%d Spuntoni lì%s" % [spikes.size(), (", raggio %.2f, danno %.2f" % [spikes[0][3], (spikes[0][4] as AttackInfo).damage]) if not spikes.is_empty() else ""])


# Aspetta che la talpa sia ferma (non si sposta da SETTLE_SECONDS) al centro
# del lato (offset dal domatore). Risponde se ci è arrivata.
func _wait_settled(spot: Vector2) -> bool:
	var waited: float = 0.0
	var still: float = 0.0
	var last: Vector2 = _talpa_world()
	while waited < WAIT_LIMIT:
		await _wait(0.05)
		waited += 0.05
		var now: Vector2 = _talpa_world()
		still = still + 0.05 if now.distance_to(last) < 0.0001 else 0.0
		last = now
		if still >= SETTLE_SECONDS and now.distance_to(_tamer_pos + spot) <= ARRIVE_SLACK:
			return true
	return false


# Porta la talpa al centro del lato side (la prova le fa credere che i nemici
# siano lì) e aspetta che sia ferma.
func _park(side: int) -> void:
	_forced_side = side
	await _wait_settled(_side_center(side))


# Il centro del lato side dell'anello del Perimetro (rispetto al domatore).
func _side_center(side: int) -> Vector2:
	var length: float = squad._loop[side].distance_to(squad._loop[(side + 1) % squad._loop.size()])
	return squad._point_on_loop(squad._loop_starts[side] + length * 0.5)


func _talpa_world() -> Vector2:
	return squad._world_positions[TALPA]


# --- Le tecniche nuove ---------------------------------------------------------

# Trivella: si mira un cerchio; la talpa ci va sotto terra e, quando riemerge,
# lo colpisce (danno doppio a chi è a terra); resta fuori un momento e torna
# al suo posto sul bordo, di nuovo sotto terra. Con Riemersione, anche lo
# Spuntone dove esce.
func _test_drill(slot: int, passive: PassiveData) -> void:
	var group: String = "Trivella" + (" con Riemersione" if passive != null else "")
	_current = group
	squad.set_passive(TALPA, passive)
	var technique: TechniqueData = _techniques[slot]
	var source: TechniqueData = technique.source_file()
	await _wait_ready([slot])
	await _park(SIDE_BOTTOM)
	var home: Vector2 = _side_center(SIDE_BOTTOM)
	var center: Vector2 = _within_range(slot, await _crowd_in_range(technique, TARGET_MIN_INSIDE))
	var start: float = _time
	_empowered.erase(slot)
	_cast_at(slot, center)
	var waited: float = 0.0
	while waited < WAIT_LIMIT and _hits_of(technique, start).is_empty():
		await _wait(0.02)
		waited += 0.02
	var launch: Array = _launches.get(slot, [])
	var hits: Array = _hits_of(technique, start)
	_check(group, "parte e riemerge", not launch.is_empty() and not hits.is_empty(), "lancio: %s, colpo: %s" % [not launch.is_empty(), not hits.is_empty()])
	if launch.is_empty() or hits.is_empty():
		return
	var origin: Vector2 = launch[1]
	var dig: float = origin.distance_to(center) / technique.dash_speed
	var took: float = hits[0][0] - launch[0]
	_check(group, "il colpo arriva quando riemerge, dopo %.2f s sotto terra (%.1f unità a %.1f al secondo)" % [dig, origin.distance_to(center), technique.dash_speed], absf(took - dig) <= TIME_TOLERANCE and hits.size() == 1, "dopo %.3f s, %d colpi" % [took, hits.size()])
	var attack: AttackInfo = hits[0][4]
	# Sotto e sopra (passo M14): Undermine spende la carica che aveva al lancio.
	var charge_x: float = _empowered.get(slot, 0.0)
	_check(group, "spende la carica: il combattimento lo sa al lancio (x%.2f)" % charge_x, charge_x >= 1.0 and is_zero_approx(squad.burrow_charge_of(TALPA)), "x%.2f, carica adesso %.2f" % [charge_x, squad.burrow_charge_of(TALPA)])
	_check(group, "cerchio di raggio %.2f sul punto mirato, danno %.2f di Terra (%.2f per x%.2f dalla carica), x%.0f a chi è già a terra, della talpa" % [technique.radius, technique.damage * charge_x, technique.damage, charge_x, source.downed_damage_multiplier], hits[0][1] == TechniqueData.Shape.CIRCLE and (hits[0][2] as Vector2).distance_to(center) < 0.01 and _near(hits[0][3], technique.radius) and _near(attack.damage, technique.damage * charge_x) and attack.attack_type == source.type and _near(attack.downed_multiplier, source.downed_damage_multiplier) and attack.source == TALPA and attack.can_knock_down and attack.can_react, "raggio %.2f, danno %.2f, a terra x%.1f" % [hits[0][3], attack.damage, attack.downed_multiplier])
	var burrows: Array = _burrows.filter(func(b: Array) -> bool: return b[0] >= launch[0] - 0.001)
	# Nel frame in cui parte ha già fatto il primo pezzo di strada.
	var down_ok: bool = burrows.size() >= 2 and burrows[0][1] and is_equal_approx(burrows[0][0], launch[0]) and (burrows[0][2] as Vector2).distance_to(origin) <= technique.dash_speed * TIME_TOLERANCE
	var up_ok: bool = burrows.size() >= 2 and not burrows[1][1] and absf(burrows[1][0] - hits[0][0]) <= TIME_TOLERANCE and (burrows[1][2] as Vector2).distance_to(center) <= 0.06
	_check(group, "va sotto terra appena parte e spunta sul punto mirato", down_ok and up_ok, "cambi: %s" % str(burrows.slice(0, 2).map(func(b: Array) -> String: return "%s a %.2f s" % ["sotto" if b[1] else "fuori", b[0] - launch[0]])))
	var during: Array = _log.filter(func(e: Array) -> bool: return e[0] > launch[0] and burrows.size() >= 2 and e[0] < burrows[1][0])
	var shown: int = during.filter(func(e: Array) -> bool: return not e[2] or e[3]).size()
	_check(group, "sotto terra non si vede e lascia la terra smossa", during.size() > 0 and shown == 0 and during.all(func(e: Array) -> bool: return e[4] > 0), "%d frame, %d visibile" % [during.size(), shown])
	# Resta fuori un momento, poi torna al suo posto sul bordo (sotto terra).
	await _wait(_data.surface_seconds + 0.1)
	var back: bool = await _wait_settled(home)
	var after: Array = _burrows.filter(func(b: Array) -> bool: return burrows.size() >= 2 and b[0] > burrows[1][0])
	var stay: float = after[0][0] - burrows[1][0] if not after.is_empty() else -1.0
	_check(group, "resta fuori %.1f s, poi torna sotto terra al suo posto sul bordo e riemerge lì" % _data.surface_seconds, back and after.size() == 2 and after[0][1] and not after[1][1] and absf(stay - _data.surface_seconds) <= TIME_TOLERANCE and (after[1][2] as Vector2).distance_to(_tamer_pos + home) <= BACK_HOME_SLACK, "fuori per %.2f s, %d cambi dopo, a %.2f dal suo posto" % [stay, after.size(), _talpa_world().distance_to(_tamer_pos + home)])
	if passive == null:
		var none: Array = _base_hits.filter(func(h: Array) -> bool: return h[0] >= start and (h[2] as Vector2).distance_to(center) < 0.06 and h[1] == TechniqueData.Shape.CIRCLE and _near(h[3], _data.stages[1].passives[0].radius * squad._stat_multiplier(TALPA, MonsterData.Stat.AREA)))
		_check(group, "senza Riemersione: nessuno Spuntone dove riemerge", none.is_empty(), "%d" % none.size())
		return
	var area: float = squad._stat_multiplier(TALPA, MonsterData.Stat.AREA)
	var spikes: Array = _base_hits.filter(func(h: Array) -> bool: return h[0] >= start and burrows.size() >= 2 and is_equal_approx(h[0], burrows[1][0]) and (h[2] as Vector2).distance_to(burrows[1][2]) < 0.01)
	var home_spikes: Array = _base_hits.filter(func(h: Array) -> bool: return after.size() == 2 and is_equal_approx(h[0], after[1][0]) and (h[2] as Vector2).distance_to(after[1][2]) < 0.01)
	_check(group, "con Riemersione: uno Spuntone (raggio %.2f) dove riemerge dalla Trivella e uno dove riemerge al suo posto" % (passive.radius * area), spikes.size() == 1 and _near(spikes[0][3], passive.radius * area) and home_spikes.size() == 1, "%d dove riemerge, %d al suo posto" % [spikes.size(), home_spikes.size()])


# Scavo rapido: ogni nemico colpito dalla Trivella toglie seconds secondi alla
# ricarica di tutte le tecniche della talpa (al massimo count nemici). Prima
# si lanciano le altre due, così sono tutte in ricarica.
func _test_quick_dig(drill: int, p: PassiveData) -> void:
	_current = p.display_name
	var claws: int = _slot_of_move(TALPA, FAULT_LINE)
	var stone: int = _slot_of_move(TALPA, BOULDER_TOSS)
	for with: bool in [true, false]:
		squad.set_passive(TALPA, p if with else null)
		var tag: String = "con la passiva" if with else "senza"
		await _wait_ready([claws, stone, drill])
		await _park(SIDE_BOTTOM)
		_cast(claws)
		await _wait(0.1)
		_cast(stone)
		var waited: float = 0.0
		while waited < WAIT_LIMIT and (squad._held[TALPA] == 1 or _cooldowns[stone] <= 0.0):
			await _wait(0.05)
			waited += 0.05
		await _wait(0.3)
		var center: Vector2 = _within_range(drill, await _crowd_in_range(_techniques[drill], TARGET_MIN_INSIDE))
		var start: float = _time
		_cast_at(drill, center)
		waited = 0.0
		var mine: Array = []
		while waited < WAIT_LIMIT and mine.is_empty():
			await _wait(0.02)
			waited += 0.02
			mine = _struck.filter(func(s: Array) -> bool: return s[0] >= start and s[2] == TALPA and (s[3] as TechniqueData).source_file() == _techniques[drill].source_file())
		if mine.is_empty():
			_check(p.display_name, "%s: la Trivella colpisce dei nemici (l'orda lo dice)" % tag, false, "nessun colpito")
			continue
		var event: Array = mine[0]
		var count: int = event[1]
		var before: PackedFloat32Array = event[4]
		var after: PackedFloat32Array = event[5]
		if with:
			var cut: float = p.seconds * mini(count, p.count)
			var right: bool = event[6] == 2
			var detail: PackedStringArray = PackedStringArray()
			for slot: int in [claws, stone, drill]:
				right = right and before[slot] > 0.0 and is_equal_approx(after[slot], maxf(before[slot] - cut, 0.0))
				detail.append("%.2f → %.2f" % [before[slot], after[slot]])
			_check(p.display_name, "%s: %d colpiti dalla Trivella, tutte le ricariche calano di %.1f s (%.1f per nemico, al massimo %d)" % [tag, count, cut, p.seconds, p.count], right, ", ".join(detail))
		else:
			_check(p.display_name, "%s: %d colpiti dalla Trivella, le ricariche non cambiano" % [tag, count], event[6] == 1, "la squadra le ha mandate %d volte nel frame" % event[6])
		await _wait(_data.surface_seconds + 0.2)
		await _park(SIDE_BOTTOM)
	# Le altre tecniche non contano: Sasso lanciato colpisce, ma non accorcia niente.
	squad.set_passive(TALPA, p)
	await _wait_ready([stone])
	var stone_start: float = _time
	_cast(stone)
	await _wait(0.5)
	# Il colpo del Sasso arriva nel frame in cui parte, subito dopo che la sua
	# ricarica è cominciata: rispetto a quell'avviso le altre ricariche non
	# devono essere cambiate.
	var stone_events: Array = _struck.filter(func(s: Array) -> bool: return s[0] >= stone_start and s[2] == TALPA)
	var untouched: bool = not stone_events.is_empty()
	for event: Array in stone_events:
		var before: PackedFloat32Array = event[4]
		var after: PackedFloat32Array = event[5]
		for slot: int in after.size():
			if slot != stone:
				untouched = untouched and is_equal_approx(before[slot], after[slot])
	_check(p.display_name, "con la passiva: le altre tecniche (Sasso lanciato) colpiscono ma non accorciano le ricariche", untouched, "%d colpi del Sasso" % stone_events.size())


# Frammenti di cristallo (con la talpa vera): i nemici di Terra sconfitti li
# lasciano cadere (qui sempre), quelli normali no; il domatore li raccoglie
# passandoci sopra; al decimo la talpa evolve. I nemici muoiono vicino al
# domatore, così i frammenti gli cadono addosso.
func _test_fragments(stage_3: StageData) -> void:
	_current = "frammenti"
	_spawning = false
	_kill_all()
	await _wait(0.2)
	# I nemici normali non lasciano niente.
	horde.spawn(4, PLAIN_KIND)
	var plain_start: float = _time
	await _kill_touching(1)
	await _wait(0.4)
	var plain_drops: int = _drops.filter(func(d: Array) -> bool: return d[0] >= plain_start).size()
	_check("frammenti", "un nemico normale sconfitto non lascia niente", plain_drops == 0 and _collected == 0 and evolution.progress_text(TALPA).begins_with("Evolve: Frammenti 0/"), "%d frammenti; HUD: %s" % [plain_drops, evolution.progress_text(TALPA)])
	_kill_all()
	await _wait(0.2)
	horde.spawn(stage_3.evolution_count + 6, EARTH_KIND)
	var start: float = _time
	_offered = false
	var steps_ok: bool = true
	for k: int in stage_3.evolution_count - 1:
		await _kill_touching(1)
		await _wait(0.2)
		steps_ok = steps_ok and _collected == k + 1 and evolution.progress_text(TALPA).begins_with("Evolve: Frammenti %d/%d" % [k + 1, stage_3.evolution_count])
	var drops: int = _drops.filter(func(d: Array) -> bool: return d[0] >= start).size()
	_check("frammenti", "ogni nemico di Terra sconfitto ne lascia uno, il domatore lo raccoglie e l'HUD conta (fino a %d/%d)" % [stage_3.evolution_count - 1, stage_3.evolution_count], steps_ok and drops == stage_3.evolution_count - 1, "%d caduti, %d raccolti; HUD: %s" % [drops, _collected, evolution.progress_text(TALPA)])
	_check("frammenti", "con %d frammenti non evolve" % (stage_3.evolution_count - 1), not _offered and _names[TALPA] == _data.stages[1].display_name, "")
	await _kill_touching(1)
	await _evolve(2, 0)
	_check("frammenti", "al frammento numero %d evolve" % stage_3.evolution_count, _collected == stage_3.evolution_count and _names[TALPA] == stage_3.display_name, "%d raccolti" % _collected)
	# Allo stadio 3 non servono più: dai nemici di Terra non cade niente.
	var late: float = _time
	await _kill_touching(1)
	await _wait(0.3)
	_check("frammenti", "dopo l'evoluzione non ne cadono più", _drops.filter(func(d: Array) -> bool: return d[0] >= late).is_empty(), "")
	_kill_all()
	_spawning = true
	horde.spawn(spawn_amount * 2, PLAIN_KIND)
	await _wait(4.0)


# Pioggia di cristalli: si mira un cerchio grande; ci cadono tanti cristalli,
# sparsi su tutto il cerchio; ognuno colpisce il nemico più vicino al punto
# in cui cade, se è abbastanza vicino. Solo danno. (Dal passo M14 la passiva
# Schegge non c'è più: nessun cristallo si spezza.)
func _test_rain(slot: int) -> void:
	var group: String = "Pioggia di cristalli"
	_current = group
	squad.set_passive(TALPA, null)
	var technique: TechniqueData = _techniques[slot]
	var source: TechniqueData = technique.source_file()
	await _wait_ready([slot])
	var center: Vector2 = await _crowd_in_range(technique, RAIN_MIN_INSIDE)
	var start: float = _time
	_cast_at(slot, center)
	await _wait(technique.duration + 0.3)
	var fell: Array = _crystals.filter(func(c: Array) -> bool: return c[0] >= start)
	var launch: Array = _launches.get(slot, [])
	if fell.is_empty() or launch.is_empty():
		_check(group, "parte e cadono i cristalli", false, "%d cristalli" % fell.size())
		return
	var span: float = fell[fell.size() - 1][0] - fell[0][0]
	var expected_span: float = technique.duration * (technique.hits - 1) / technique.hits
	_check(group, "cadono %d cristalli, il primo subito, in %.2f s" % [technique.hits, expected_span], fell.size() == technique.hits and is_equal_approx(fell[0][0], launch[0]) and absf(span - expected_span) <= TIME_TOLERANCE, "%d cristalli in %.2f s" % [fell.size(), span])
	var inside: bool = true
	var farthest: float = 0.0
	for crystal: Array in fell:
		var gap: float = (crystal[1] as Vector2).distance_to(center)
		farthest = maxf(farthest, gap)
		inside = inside and gap <= technique.radius + 0.001
	_check(group, "tutti dentro il cerchio (raggio %.2f, base %.2f per l'Area), sparsi fino al bordo" % [technique.radius, source.radius], inside and farthest >= technique.radius * 0.9, "il più lontano a %.2f" % farthest)
	# Ogni cristallo che trova un nemico abbastanza vicino lo colpisce, lui solo.
	var crystal_hits: Array = _hits_of(technique, start).filter(func(h: Array) -> bool: return _near((h[4] as AttackInfo).damage, technique.damage))
	var landed: Array = fell.filter(func(c: Array) -> bool: return (c[2] as Vector2).is_finite())
	var near_ok: bool = true
	for crystal: Array in landed:
		near_ok = near_ok and (crystal[2] as Vector2).distance_to(crystal[1]) <= technique.hit_radius + 0.001
	var states_ok: bool = not crystal_hits.is_empty()
	var react_count: int = 0
	for hit: Array in crystal_hits:
		var attack: AttackInfo = hit[4]
		states_ok = states_ok and attack.single_target and _near(hit[3], CombatSystem.TRAP_GRAB_RADIUS) and attack.attack_type == source.type and attack.source == TALPA and attack.burn_seconds == 0.0 and attack.stun_seconds == 0.0 and attack.slow_seconds == 0.0 and attack.terror_seconds == 0.0 and attack.knockback == 0.0 and _near(attack.unbalance_seconds, source.type.state_seconds) and attack.unbalance_seconds > 0.0
		if attack.can_react:
			react_count += 1
	_check(group, "%d cristalli su %d colpiscono un nemico entro %.2f dal punto in cui cadono (base %.2f per l'Area)" % [landed.size(), fell.size(), technique.hit_radius, source.hit_radius], landed.size() >= 1 and near_ok and crystal_hits.size() == landed.size(), "%d colpi da %.2f" % [crystal_hits.size(), technique.damage])
	_check(group, "ogni cristallo: %.2f di Terra a un nemico solo, della talpa, danno e sbilanciato (lo stato della Terra, %.1f s)" % [technique.damage, source.type.state_seconds], states_ok, "")
	var first_hit: bool = (fell[0][2] as Vector2).is_finite()
	_check(group, "solo il primo cristallo può far reagire", react_count == (1 if first_hit else 0), "%d colpi che fanno reagire (il primo %s)" % [react_count, "ha colpito" if first_hit else "a vuoto"])
	var shard_total: int = 0
	for crystal: Array in landed:
		shard_total += (crystal[3] as PackedVector2Array).size()
	_check(group, "nessuna scheggia (Schegge non c'è più): solo i colpi dei cristalli", shard_total == 0 and _hits_of(technique, start).size() == crystal_hits.size(), "%d schegge" % shard_total)


# Gallerie profonde (al posto di Schegge, passo M14): sotto terra la carica
# cresce multiplier volte più in fretta. Un viaggio senza e uno con, a carica
# zero alla partenza: quanto sale per secondo sotto terra, finché non è piena.
func _test_deep_tunnels(p: PassiveData) -> void:
	_current = p.display_name
	_check(p.display_name, "è la passiva dello stadio 3 al posto di Schegge", p.effect == PassiveData.Effect.DEEP_TUNNELS and p.multiplier > 1.0, "")
	var rates: Array = []
	for with: bool in [false, true]:
		squad.set_passive(TALPA, p if with else null)
		await _park(SIDE_BOTTOM if with else SIDE_TOP)
		squad._set_burrow_charge(TALPA, 0.0)
		await _wait(0.1)
		var log_start: int = _log.size()
		await _park(SIDE_TOP if with else SIDE_BOTTOM)
		var gained: float = 0.0
		var under_time: float = 0.0
		var last_time: float = _log[log_start - 1][0]
		var last_charge: float = 0.0
		for entry: Array in _log.slice(log_start):
			if entry[2] and (entry[5] as float) < _data.burrow_charge_max:
				gained += (entry[5] as float) - last_charge
				under_time += (entry[0] as float) - last_time
			last_time = entry[0]
			last_charge = entry[5]
		rates.append(gained / under_time if under_time > 0.0 else 0.0)
	var base: float = _data.burrow_charge_per_second
	_check(p.display_name, "sotto terra si carica di %.1f al secondo senza e di %.1f con la passiva" % [base, base * p.multiplier], rates.size() == 2 and absf(rates[0] - base) <= base * 0.05 and absf(rates[1] - base * p.multiplier) <= base * p.multiplier * 0.05, "%s al secondo" % str(rates))
	squad.set_passive(TALPA, null)
	squad._set_burrow_charge(TALPA, 0.0)


# --- Le passive dello stadio 3 ------------------------------------------------

# Occhi aperti: lo Spuntone va sotto il nemico con più vita DENTRO il suo
# raggio (strongest_enemy_position dell'orda) invece che sotto il più vicino.
# Per non lasciare niente al caso la prova toglie la folla e mette lei, fermi,
# tre nemici attorno alla talpa: uno debole vicino (il più vicino), uno forte
# dentro il raggio e uno ancora più forte fuori dal raggio ma a schermo (il più
# forte a schermo, quello che prendeva l'approssimazione di prima).
func _test_open_eyes(p: PassiveData) -> void:
	_current = p.display_name
	var group: String = p.display_name
	_spawning = false
	_clear_field()
	await _wait(0.3)
	await _park(SIDE_BOTTOM)
	var origin: Vector2 = _talpa_world()
	var reach: float = _spike_range()
	var toward: Vector2 = (_tamer_pos - origin).normalized()
	var side: Vector2 = toward.orthogonal()
	var weak_spot: Vector2 = origin + toward * EYES_NEAR_DISTANCE
	var strong_spot: Vector2 = origin + side * EYES_STRONG_DISTANCE
	var far_spot: Vector2 = origin + toward * (reach + EYES_FAR_MARGIN)
	_place_enemy(PLAIN_KIND, weak_spot, EYES_WEAK_HP)
	_place_enemy(EARTH_KIND, strong_spot, EYES_STRONG_HP)
	_place_enemy(EARTH_KIND, far_spot, EYES_STRONGEST_HP)
	await _wait(0.3)
	_check(group, "la prova: il più vicino è il debole, il forte è nel raggio (%.1f), il più forte no (a %.1f)" % [reach, origin.distance_to(far_spot)], horde.nearest_enemy_position(origin, reach).distance_to(weak_spot) < 0.01 and origin.distance_to(strong_spot) < reach and origin.distance_to(far_spot) > reach, "")
	_check(group, "la prova: il più forte fuori dal raggio è il più forte a schermo", _threat_strongest.is_finite() and _threat_strongest.distance_to(far_spot) < 0.01, "a schermo il più forte è a %s" % str(_threat_strongest))
	_check(group, "la domanda all'orda: il più forte nel raggio della talpa è quello forte", horde.strongest_enemy_position(origin, reach).distance_to(strong_spot) < 0.01, "risponde %s" % str(horde.strongest_enemy_position(origin, reach)))
	_check(group, "la domanda all'orda: con un raggio più grande è quello fuori, con uno piccolissimo nessuno", horde.strongest_enemy_position(origin, reach + EYES_FAR_MARGIN * 2.0).distance_to(far_spot) < 0.01 and not horde.strongest_enemy_position(origin, EYES_NEAR_DISTANCE * 0.5).is_finite(), "")
	for with: bool in [false, true]:
		squad.set_passive(TALPA, p if with else null)
		var tag: String = "con la passiva" if with else "senza"
		# Ferma al suo posto e a carica zero: Spuntoni della misura di base.
		squad._set_burrow_charge(TALPA, 0.0)
		_freeze_talpa = false
		squad._attack_timer[TALPA] = 0.0
		var start: float = _time
		var waited: float = 0.0
		while waited < WAIT_LIMIT and _spuntoni(start).size() < STRONG_SPIKES:
			await _wait(0.1)
			waited += 0.1
		_freeze_talpa = true
		var spikes: Array = _spuntoni(start)
		var on_weak: int = 0
		var on_strong: int = 0
		var on_far: int = 0
		for hit: Array in spikes:
			var point: Vector2 = hit[2]
			if point.distance_to(weak_spot) < 0.01:
				on_weak += 1
			elif point.distance_to(strong_spot) < 0.01:
				on_strong += 1
			elif point.distance_to(far_spot) < 0.01:
				on_far += 1
		var detail: String = "%d Spuntoni: %d sul debole, %d sul forte, %d sul più forte fuori dal raggio" % [spikes.size(), on_weak, on_strong, on_far]
		if with:
			_check(group, "%s: ogni Spuntone va sotto il più forte nel raggio, non sotto il più vicino" % tag, spikes.size() >= STRONG_SPIKES and on_strong == spikes.size(), detail)
			_check(group, "%s: il più forte fuori dal raggio non è mai preso" % tag, on_far == 0, detail)
		else:
			_check(group, "%s: ogni Spuntone va sotto il più vicino" % tag, spikes.size() >= STRONG_SPIKES and on_weak == spikes.size(), detail)
	squad.set_passive(TALPA, null)
	_clear_field()
	_spawning = true


# Toglie tutti i nemici dal campo (un colpo senza autore che li uccide).
func _clear_field() -> void:
	var kill: AttackInfo = AttackInfo.new(KILL_DAMAGE, null, false)
	kill.leaves_mark = false
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _tamer_pos, _tamer_pos, CLEAR_RADIUS, kill)


# Un nemico di quel tipo in quel punto, con quella vita, tenuto fermo.
func _place_enemy(kind: int, at: Vector2, hp: float) -> void:
	horde.spawn(1, kind)
	var i: int = horde._count - 1
	horde._pos[i] = at
	horde._knock[i] = Vector2.ZERO
	horde._pin_left[i] = INF
	horde._hp[i] = hp


# Gli Spuntoni (attacco base) della talpa da from: cerchi del raggio dello Spuntone.
func _spuntoni(from: float) -> Array:
	var radius: float = _data.base_attack_radius * squad._stat_multiplier(TALPA, MonsterData.Stat.AREA)
	return _base_hits.filter(func(h: Array) -> bool: return h[0] >= from and h[1] == TechniqueData.Shape.CIRCLE and _near(h[3], radius))


func _spike_range() -> float:
	return _data.base_attack_range * squad._stat_multiplier(TALPA, MonsterData.Stat.REACH)


# --- Segnali registrati --------------------------------------------------------

func _on_techniques(techniques: Array[TechniqueData], _owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_techniques = techniques
	_owner_slots = owner_slots


func _on_cooldowns(remaining: PackedFloat32Array) -> void:
	_cooldowns_prev = _cooldowns
	_cooldowns = remaining.duplicate()
	_cooldown_emits += 1


func _on_positions(positions: PackedVector2Array) -> void:
	_positions = positions
	if positions.size() > TALPA:
		_log.append([_time, positions[TALPA], squad._underground[TALPA] == 1, squad._views[TALPA].visible, squad._dirt.size(), squad.burrow_charge_of(TALPA)])


# L'orda dice alla squadra dove sono i nemici: la prova passa tutto com'è, ma
# se ha scelto un lato (_forced_side) i conti dei lati dicono che i nemici
# sono tutti lì.
func _on_threat(has_enemies: bool, nearest: Vector2, sides: PackedInt32Array, strongest: Vector2, densest: Vector2) -> void:
	_threat_strongest = strongest if has_enemies else Vector2.INF
	var counts: PackedInt32Array = sides
	if _forced_side >= 0:
		counts = PackedInt32Array([0, 0, 0, 0])
		counts[_forced_side] = 100
	squad.on_threat_updated(has_enemies, nearest, counts, strongest, densest)


func _on_struck(count: int, source: int, technique: TechniqueData) -> void:
	_struck.append([_time, count, source, technique, _cooldowns_prev.duplicate(), _cooldowns.duplicate(), _cooldown_emits])


func _on_technique_launched(slot: int, _technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2) -> void:
	_launches[slot] = [_time, origin, a, b]


func _on_area_damage_requested(shape: TechniqueData.Shape, a: Vector2, _b: Vector2, size: float, attack: AttackInfo) -> void:
	_area_hits.append([_time, shape, a, size, attack])


# Un attacco base della talpa, prima che il combattimento lo applichi: anche
# dov'era lei, il nemico più vicino a tiro in quel momento e il più forte a
# schermo (come li vede la Squadra).
func _on_base_area_attack_fired(shape: TechniqueData.Shape, a: Vector2, _b: Vector2, size: float, attack: AttackInfo) -> void:
	if attack.source != TALPA:
		return
	var origin: Vector2 = _talpa_world()
	var nearest: Vector2 = horde.nearest_enemy_position(origin, _spike_range())
	_base_hits.append([_time, shape, a, size, attack, origin, nearest, _threat_strongest])


# --- Aiuti -----------------------------------------------------------------------

func _check(group: String, what: String, ok: bool, detail: String) -> void:
	_checks += 1
	print("  [%s] %s: %s (%s)" % ["ok" if ok else "NO", group, what, detail])
	if not ok:
		_failures.append("%s: %s (%s)" % [group, what, detail])


# I colpi ad area della tecnica (quella in campo) da from.
func _hits_of(technique: TechniqueData, from: float) -> Array:
	return _area_hits.filter(func(h: Array) -> bool: return h[0] >= from and (h[4] as AttackInfo).technique == technique)


# Un punto su un nemico a tiro della tecnica che ne ha attorno almeno
# min_inside dentro il raggio (aspetta al massimo WAIT_LIMIT); se non lo trova,
# verso il domatore.
func _crowd_in_range(technique: TechniqueData, min_inside: int) -> Vector2:
	var waited: float = 0.0
	while waited < WAIT_LIMIT:
		var origin: Vector2 = _talpa_world()
		var skip: float = 0.0
		while true:
			var enemy: Vector2 = horde.nearest_enemy_position(origin, technique.attack_range, skip)
			if not enemy.is_finite():
				break
			skip = origin.distance_to(enemy) + 0.001
			if _count_near(enemy, technique.radius) >= min_inside:
				return enemy
		await _wait(0.1)
		waited += 0.1
	return _tamer_pos


# Il punto più vicino a point dentro la gittata della tecnica slot.
func _within_range(slot: int, point: Vector2) -> Vector2:
	var origin: Vector2 = _talpa_world()
	return origin + (point - origin).limit_length(_techniques[slot].attack_range * 0.999)


# Quanti nemici entro radius da point (come li conta la squadra).
func _count_near(point: Vector2, radius: float) -> int:
	var found: int = 0
	var skip: float = 0.0
	while found < 300:
		var enemy: Vector2 = horde.nearest_enemy_position(point, radius, skip)
		if not enemy.is_finite():
			break
		found += 1
		skip = point.distance_to(enemy) + 0.001
	return found


# Toglie tutti i nemici (un colpo enorme senza autore attorno al domatore).
func _kill_all() -> void:
	var kill: AttackInfo = AttackInfo.new(KILL_DAMAGE, null, false)
	kill.leaves_mark = false
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _tamer_pos, _tamer_pos, 1000.0, kill)


# Aspetta un nemico attaccato al domatore e lo sconfigge (colpo senza autore):
# muore lì, e quello che lascia cade dove il domatore lo raccoglie.
func _kill_touching(count: int) -> void:
	for k: int in count:
		var waited: float = 0.0
		var enemy: Vector2 = Vector2.INF
		while waited < WAIT_LIMIT:
			enemy = horde.nearest_enemy_position(_tamer_pos, TOUCH_DISTANCE)
			if enemy.is_finite():
				break
			await _wait(0.05)
			waited += 0.05
		if not enemy.is_finite():
			return
		var kill: AttackInfo = AttackInfo.new(KILL_DAMAGE, null, false)
		kill.leaves_mark = false
		kill.single_target = true
		horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, enemy, enemy, 0.01, kill)


func _near(value: float, expected: float) -> bool:
	return absf(value - expected) <= NUMBER_TOLERANCE * maxf(absf(expected), 0.0001)


func _wait(seconds: float) -> void:
	var end: float = _time + seconds
	while _time < end:
		await get_tree().process_frame


# Aspetta che le tecniche siano pronte e che la talpa sia libera.
func _wait_ready(slots: Array) -> void:
	var waited: float = 0.0
	while waited < WAIT_LIMIT:
		var ready_now: bool = true
		for slot: int in slots:
			if slot >= 0 and slot < _cooldowns.size() and _cooldowns[slot] > 0.0:
				ready_now = false
		if ready_now and squad._held[TALPA] == 0:
			break
		await get_tree().process_frame
		waited += get_process_delta_time()
	await _wait(0.4)


# Lancio verso il nemico più vicino: in coda a Focus chiuso, così parte subito.
func _cast(slot: int) -> void:
	var technique: TechniqueData = _techniques[slot]
	var origin: Vector2 = _talpa_world()
	var nearest: Vector2 = horde.nearest_enemy_position(origin, 1000.0)
	var toward: Vector2 = nearest if nearest.is_finite() else _tamer_pos
	var direction: Vector2 = toward - origin
	direction = direction.normalized() if direction.length_squared() > 0.0001 else Vector2.UP
	match technique.shape:
		TechniqueData.Shape.CIRCLE:
			_cast_at(slot, origin + (toward - origin).limit_length(technique.attack_range * 0.999))
		TechniqueData.Shape.LINE, TechniqueData.Shape.CONE:
			_launches.erase(slot)
			squad.on_technique_confirmed(slot, origin, origin + direction * technique.attack_range)
		_:
			_cast_at(slot, origin)


# Un cerchio mirato nel punto center.
func _cast_at(slot: int, center: Vector2) -> void:
	_launches.erase(slot)
	squad.on_technique_confirmed(slot, center, center)


# Lo slot della mossa move (il file) del mostro m (-1 se non ce l'ha).
func _slot_of_move(m: int, move: TechniqueData) -> int:
	for slot: int in mini(_owner_slots.size(), _techniques.size()):
		if _owner_slots[slot] == m and _techniques[slot].source_file() == move:
			return slot
	return -1


# Se il mostro m ha nei suoi posti proprio le mosse expected (i file), in
# quest'ordine e nessun'altra.
func _has_moves(m: int, expected: Array[TechniqueData]) -> bool:
	var moves: Array[TechniqueData] = []
	for slot: int in mini(_owner_slots.size(), _techniques.size()):
		if _owner_slots[slot] == m:
			moves.append(_techniques[slot].source_file())
	return moves == expected


# Le mosse del mostro m, in parole (per i controlli).
func _moves_text(m: int) -> String:
	var names: PackedStringArray = PackedStringArray()
	for slot: int in mini(_owner_slots.size(), _techniques.size()):
		if _owner_slots[slot] == m:
			names.append(_techniques[slot].display_name)
	return ", ".join(names) if not names.is_empty() else "nessuna"


# I nomi delle mosse expected, per la frase del controllo.
func _names_of(expected: Array[TechniqueData]) -> String:
	var names: PackedStringArray = PackedStringArray()
	for move: TechniqueData in expected:
		names.append(move.display_name)
	return ", ".join(names)
