extends CanvasLayer
## Scena di prova del passo 26a: gli stadi 2 e 3 della linea del furetto
## (Scintillo → Mascardo → Fioretto). Squadra: furetto, medusa, talpa.
## Porta il furetto allo stadio 2 e poi al 3 come fa l'evoluzione (il suo
## segnale arriva alla Squadra: on_stage_change_requested); la passiva che ha
## resta quella.
## Dal passo M4 (quattro posti) allo stadio 2 non arriva niente e allo stadio 3
## arriva la firma Flèche; Tail Sweep il furetto la impara (lista a livello),
## quindi la prova gliela dà a inizio run (set_start_moves, con Blaze Trail).
## Lancia Tail Sweep e Flèche, guarda che la bruciatura di Hot Breath scada e
## che in una raffica le mosse facciano il loro danno in qualunque posto. Dal
## passo M12 il furetto ha l'ardore: i danni attesi delle sue tecniche tengono
## conto di quanto valeva l'ardore al lancio (technique_ardor_used della
## squadra); l'ardore lo prova da vicino test_furetto_ardore. Ogni controllo nel
## pannello Output: "[ok]" oppure "[NO]". Alla fine: "Furetto stadi 2-3: tutto come previsto"
## oppure l'elenco di cosa non va. Con -- --quit-at-end si chiude da sola.
##
## -- --pose=1 (Frustata di coda) o --pose=2 (Balzo fiammante): niente prove,
## il furetto va allo stadio 3 e lancia quella tecnica ogni 2 secondi, per
## guardarla.

## Tolleranza relativa sui danni; tolleranza sulle durate (secondi di gioco).
const DAMAGE_TOLERANCE: float = 0.01
const TIME_TOLERANCE: float = 0.3
## Tolleranza sul momento dell'atterraggio del balzo (secondi di gioco).
const LEAP_TIME_TOLERANCE: float = 0.06
## Per quanti secondi di gioco aspettare al massimo una ricarica.
const WAIT_LIMIT: float = 30.0
## Il furetto è il primo della squadra; medusa e talpa gli altri due.
const FERRET: int = 0
## Frustata di coda: per quanto e fin dove restano fermi (storditi) i nemici
## attorno al furetto mentre si conta chi resta nel cerchio.
const FREEZE_SECONDS: float = 1.0
const FREEZE_RADIUS: float = 12.0
## Le mosse che la prova usa (i file).
const RIPOSTE: TechniqueData = preload("res://data/moves/signatures/riposte.tres")
## Dal passo N7 è l'unica delle sue che mette la bruciatura.
const HOT_BREATH: TechniqueData = preload("res://data/moves/fire/hot_breath.tres")
const TAIL_SWEEP: TechniqueData = preload("res://data/moves/body/tail_sweep.tres")
const FLECHE: TechniqueData = preload("res://data/moves/signatures/fleche.tres")

static var _quit_at_end: bool = false
static var _pose: int = 0

## Furetto, medusa, talpa.
@export var squad_members: Array[MonsterData] = []
@export var squad: Squad
@export var horde: Horde
@export var combat: CombatSystem
## Ogni quanti secondi arrivano altri nemici, e quanti; solo se in tutto sono
## meno di max_enemies.
@export var spawn_every: float = 2.0
@export var spawn_amount: int = 30
@export var max_enemies: int = 150

var _failures: PackedStringArray = PackedStringArray()
var _checks: int = 0
var _data: MonsterData
var _techniques: Array[TechniqueData] = []  # quelle in campo, dalla squadra
var _owner_slots: PackedInt32Array = PackedInt32Array()
var _cooldowns: PackedFloat32Array = PackedFloat32Array()
var _positions: PackedVector2Array = PackedVector2Array()
var _names: PackedStringArray = PackedStringArray()
var _passives: Array[PassiveData] = []
var _enemy_count: int = 0
var _time: float = 0.0
var _spawn_left: float = 0.0
var _label: Label
var _current: String = ""

# Quello che si registra mentre si prova.
var _launches: Dictionary = {}  # slot -> [tempo, origine, a, b]
var _launch_hits: Dictionary = {}  # slot -> [colpo di lancio, misura, forma, a, tempo]
var _ticks: Dictionary = {}  # id del colpo -> [primo, ultimo, forma, a, b, tecnica, secondi di bruciatura]
var _burn_ends: Array = []  # [tempo, posizione, vita massima, morto, autore]
var _ardor_used: Dictionary = {}  # slot -> [danno x, area x] dell'ultimo lancio


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--quit-at-end":
			_quit_at_end = true
		elif arg.begins_with("--pose="):
			_pose = arg.trim_prefix("--pose=").to_int()
	_data = squad_members[FERRET]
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
	squad.technique_cooldowns_changed.connect(func(remaining: PackedFloat32Array) -> void: _cooldowns = remaining)
	squad.monster_positions_changed.connect(func(positions: PackedVector2Array) -> void: _positions = positions)
	squad.monster_names_changed.connect(func(names: PackedStringArray) -> void: _names = names)
	squad.passives_changed.connect(func(passives: Array[PassiveData]) -> void: _passives = passives.duplicate())
	squad.technique_launched.connect(_on_technique_launched)
	squad.technique_ardor_used.connect(func(slot: int, damage_multiplier: float, area_multiplier: float) -> void:
		_ardor_used[slot] = [damage_multiplier, area_multiplier])
	combat.area_damage_requested.connect(_on_area_damage_requested)
	horde.enemy_count_changed.connect(func(count: int) -> void: _enemy_count = count)
	horde.burns_ended.connect(_on_burns_ended)
	# Nessuna passiva scelta all'inizio: la mette la prova quando serve.
	# Le mosse d'inizio del furetto: Blaze Trail e Tail Sweep (vedi sopra).
	squad.set_start_moves(FERRET, [HOT_BREATH, TAIL_SWEEP] as Array[TechniqueData])
	squad.on_squad_chosen(squad_members)
	horde.spawn(spawn_amount * 2)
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
		if _enemy_count < max_enemies:
			horde.spawn(spawn_amount)
	var shown: String = _names[FERRET] if _names.size() > FERRET else ""
	_label.text = "Furetto, stadi 2 e 3: %s\n%s\nNemici: %d" % [shown, _current, _enemy_count]


# --- Il giro delle prove ------------------------------------------------------

func _run() -> void:
	print("Furetto stadi 2-3: squadra %s, %s, %s." % [_data.name_at(0), squad_members[1].name_at(0), squad_members[2].name_at(0)])
	await _wait(4.0)
	var stage_2: StageData = _data.stages[1]
	var stage_3: StageData = _data.stages[2]

	_current = "stadio 2"
	var start: Array[TechniqueData] = [RIPOSTE, HOT_BREATH, TAIL_SWEEP]
	_check("stadio 1", "parte con %s" % _names_of(start), _has_moves(FERRET, start), "mosse: %s" % _moves_text(FERRET))
	print("Stadio 2: %s" % stage_2.display_name)
	await _evolve(1)
	var tail: int = _slot_of_move(FERRET, TAIL_SWEEP)
	_check("stadio 2", "nessuna mossa nuova (Tail Sweep non arriva più con lo stadio): %s" % _names_of(start), _has_moves(FERRET, start), "mosse: %s" % _moves_text(FERRET))
	_check("stadio 2", "si chiama %s" % stage_2.display_name, _names.size() > FERRET and _names[FERRET] == stage_2.display_name, "nome: %s" % (_names[FERRET] if _names.size() > FERRET else "?"))
	await _test_tail_whip(tail)
	await _test_burn_ends()

	_current = "stadio 3"
	print("Stadio 3: %s" % stage_3.display_name)
	await _evolve(2)
	var leap: int = _slot_of_move(FERRET, FLECHE)
	var full: Array[TechniqueData] = [RIPOSTE, HOT_BREATH, TAIL_SWEEP, FLECHE]
	_check("stadio 3", "arriva la firma Flèche nel quarto posto: %s" % _names_of(full), _has_moves(FERRET, full) and _data.stage_signature_moves(2) == ([FLECHE] as Array[TechniqueData]), "mosse: %s" % _moves_text(FERRET))
	_check("stadio 3", "si chiama %s" % stage_3.display_name, _names.size() > FERRET and _names[FERRET] == stage_3.display_name, "nome: %s" % (_names[FERRET] if _names.size() > FERRET else "?"))
	await _test_leap(leap)
	await _test_burst()
	_report()


func _report() -> void:
	print("")
	if _failures.is_empty():
		print("Furetto stadi 2-3: tutto come previsto (%d controlli)." % _checks)
	else:
		print("Furetto stadi 2-3: qualcosa non va (%d controlli su %d):" % [_failures.size(), _checks])
		for line: String in _failures:
			print("  - " + line)
	_current = "finito: %s" % ("tutto come previsto" if _failures.is_empty() else "%d problemi" % _failures.size())
	if _quit_at_end:
		get_tree().quit()


# Come fa l'evoluzione: la Squadra riceve lo stadio nuovo. La passiva che il
# mostro aveva resta quella.
func _evolve(stage: int) -> void:
	var passive: PassiveData = _data.passives[0]
	squad.set_passive(FERRET, passive)
	squad.on_stage_change_requested(FERRET, stage)
	await _wait(0.2)
	_check("stadio %d" % (stage + 1), "la passiva resta %s" % passive.display_name, _passives.size() > FERRET and _passives[FERRET] == passive, "attiva: %s" % (_passives[FERRET].display_name if _passives.size() > FERRET and _passives[FERRET] != null else "nessuna"))


# Per guardare una tecnica: stadio 3 e la tecnica lanciata ogni 2 secondi.
func _show_pose() -> void:
	squad.on_stage_change_requested(FERRET, 1)
	squad.on_stage_change_requested(FERRET, 2)
	var slot: int = _slot_of_move(FERRET, TAIL_SWEEP if _pose == 1 else FLECHE)
	_current = "posa: %s" % _techniques[slot].display_name
	await _wait(3.0)
	while true:
		await _wait_ready([slot])
		_cast(slot)
		await _wait(2.0)


# --- Le tecniche nuove ---------------------------------------------------------

# Frustata di coda: senza mira, un cerchio attorno al furetto che ferisce,
# brucia e respinge lontano chi c'è dentro.
func _test_tail_whip(slot: int) -> void:
	_current = "Frustata di coda"
	squad.set_passive(FERRET, null)
	var technique: TechniqueData = _techniques[slot]
	var source: TechniqueData = technique.source_file()
	await _wait_ready([slot])
	# Che il furetto sia in mezzo ai nemici.
	await _wait_enemies(technique.radius)
	var start: float = _time
	# Per contare solo chi era nel cerchio: i nemici attorno restano storditi
	# (fermi) per un attimo, così nei 0,4 s dopo il colpo non ne entrano altri
	# da fuori. La spinta muove anche gli storditi. Senza, con pochi nemici nel
	# cerchio quelli che arrivano da dietro potevano far fallire la prova.
	var freeze: AttackInfo = AttackInfo.new(0.0, null, false)
	freeze.leaves_mark = false
	freeze.stun_seconds = FREEZE_SECONDS
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _positions[FERRET], _positions[FERRET], FREEZE_RADIUS, freeze)
	# L'ardore (passo M12) a zero: con l'ardore alto la Frustata e la sua
	# bruciatura uccidono i bersagli di prova (30 HP) prima che la bruciatura
	# scada, e il controllo delle bruciature finite non avrebbe niente da
	# contare. Quanto l'ardore alza il danno lo prova test_furetto_ardore.
	squad._set_ardor(FERRET, 0.0)
	_cast(slot)
	await _wait(0.05)
	var launch: Array = _launches.get(slot, [])
	var hit: Array = _launch_hits.get(slot, [])
	var origin: Vector2 = launch[1] if not launch.is_empty() else Vector2.INF
	_check("Frustata di coda", "parte e colpisce", not launch.is_empty() and not hit.is_empty(), "lancio: %s, colpo: %s" % [not launch.is_empty(), not hit.is_empty()])
	if hit.is_empty():
		return
	var attack: AttackInfo = hit[0]
	var ardor: Array = _ardor_used.get(slot, [1.0, 1.0])
	_check("Frustata di coda", "cerchio attorno al furetto, raggio %.2f (base %.2f per l'Area)" % [technique.radius, source.radius], hit[2] == TechniqueData.Shape.CIRCLE and (hit[3] as Vector2).distance_to(origin) < 0.01 and _near(hit[1], technique.radius), "forma %d, centro a %.2f, raggio %.2f" % [hit[2], (hit[3] as Vector2).distance_to(origin), hit[1]])
	_check("Frustata di coda", "l'ardore la potenzia: danno x%.2f, area uguale" % ardor[0], _ardor_used.has(slot) and ardor[0] >= 1.0 and is_equal_approx(ardor[1], 1.0), "danno x%.2f, area x%.2f" % [ardor[0], ardor[1]])
	_check("Frustata di coda", "danno %.2f (x%.2f dall'ardore), Fuoco" % [technique.damage * ardor[0], ardor[0]], _near(attack.damage, technique.damage * ardor[0]) and attack.attack_type == source.type, "danno %.2f" % attack.damage)
	# Dal passo N7: due colpi, nessuna spinta, solo il segno.
	_check("Frustata di coda", "non spinge e non brucia: lascia solo il segno", attack.knockback == 0.0 and attack.burn_seconds == 0.0 and attack.leaves_mark, "")
	await _wait(technique.return_seconds + 0.1)
	var backs: Array = _ticks.values().filter(func(t: Array) -> bool: return t[0] > start and t[5] == source)
	_check("Frustata di coda", "e la coda torna: un secondo colpo dopo %.2f s" % technique.return_seconds, backs.size() == 1 and absf((backs[0][0] as float) - (launch[0] as float) - technique.return_seconds) <= 0.1, "%d" % backs.size())


# Balzo fiammante: si mira un cerchio, il furetto ci salta sopra ad arco e,
# quando atterra, colpisce e lascia fiamme a terra.
func _test_leap(slot: int) -> void:
	_current = "Balzo fiammante"
	squad.set_passive(FERRET, null)
	var technique: TechniqueData = _techniques[slot]
	var source: TechniqueData = technique.source_file()
	await _wait_ready([slot])
	var start: float = _time
	_cast(slot, true)
	# Durante il volo: quanto in alto arriva lo sprite (lo legge dalla squadra).
	var top: float = 0.0
	var landed: bool = false
	var landed_at: Vector2 = Vector2.INF
	var flight_end: float = start + WAIT_LIMIT
	while _time < flight_end:
		await get_tree().process_frame
		top = maxf(top, squad._leap_lift[FERRET])
		if not landed and _launch_hits.has(slot):
			# Dov'è il furetto nel frame del colpo (poi riparte a muoversi).
			landed = true
			landed_at = _positions[FERRET]
			flight_end = _time + 0.1
	var launch: Array = _launches.get(slot, [])
	var hit: Array = _launch_hits.get(slot, [])
	_check("Balzo fiammante", "parte e atterra", not launch.is_empty() and not hit.is_empty(), "lancio: %s, colpo: %s" % [not launch.is_empty(), not hit.is_empty()])
	if launch.is_empty() or hit.is_empty():
		return
	var origin: Vector2 = launch[1]
	var target: Vector2 = launch[2]
	var flight: float = origin.distance_to(target) / technique.dash_speed
	var attack: AttackInfo = hit[0]
	# Flèche consuma l'ardore: danno e area crescono con quanto era acceso.
	var ardor: Array = _ardor_used.get(slot, [1.0, 1.0])
	var radius: float = technique.radius * ardor[1]
	var damage: float = technique.damage * ardor[0]
	_check("Balzo fiammante", "consuma l'ardore: danno x%.2f e area x%.2f" % [ardor[0], ardor[1]], _ardor_used.has(slot) and ardor[0] >= 1.0 and ardor[1] >= 1.0, "ardore adesso %.2f" % squad.ardor_of(FERRET))
	var took: float = hit[4] - launch[0]
	_check("Balzo fiammante", "il colpo arriva all'atterraggio, dopo %.2f s di volo (%.1f unità a %.1f al secondo)" % [flight, origin.distance_to(target), technique.dash_speed], absf(took - flight) <= LEAP_TIME_TOLERANCE, "dopo %.3f s" % took)
	_check("Balzo fiammante", "salto fino al punto mirato, entro la gittata %.2f" % technique.attack_range, origin.distance_to(target) <= technique.attack_range + 0.01 and (hit[3] as Vector2).distance_to(target) < 0.01, "gittata usata %.2f, centro del colpo a %.2f dal punto" % [origin.distance_to(target), (hit[3] as Vector2).distance_to(target)])
	_check("Balzo fiammante", "quando arriva il colpo, il furetto è sul punto", landed_at.distance_to(target) < 0.3, "a %.2f dal punto" % landed_at.distance_to(target))
	_check("Balzo fiammante", "sale ad arco fino a circa %.1f" % source.leap_height, top > source.leap_height * 0.8 and top <= source.leap_height + 0.01, "più in alto: %.2f" % top)
	_check("Balzo fiammante", "cerchio di raggio %.2f, danno %.2f (base %.2f e %.2f), Fuoco" % [radius, damage, technique.radius, technique.damage], hit[2] == TechniqueData.Shape.CIRCLE and _near(hit[1], radius) and _near(attack.damage, damage) and attack.attack_type == source.type, "raggio %.2f, danno %.2f" % [hit[1], attack.damage])
	_check("Balzo fiammante", "brucia: %.2f al secondo per %.1f s" % [technique.burn_damage_per_second * ardor[0], technique.burn_seconds], _near(attack.burn_seconds, source.burn_seconds) and _near(attack.burn_damage_per_second, technique.burn_damage_per_second * ardor[0]), "%.2f per %.2f s" % [attack.burn_damage_per_second, attack.burn_seconds])
	await _wait(technique.duration + 0.6)
	var spans: Array = _tick_spans(source, start, TechniqueData.Shape.CIRCLE)
	var ok: bool = spans.size() == 1 and absf(spans[0][0] - flight - technique.duration) <= TIME_TOLERANCE and (spans[0][1] as Vector2).distance_to(target) < 0.01
	_check("Balzo fiammante", "fiamme a terra sul punto per %.1f s dopo l'atterraggio" % technique.duration, ok, "trovate %s" % _spans_text(spans))


# La bruciatura di Hot Breath dura i suoi secondi, poi scade.
func _test_burn_ends() -> void:
	_current = "Bruciatura"
	var slot: int = _slot_of_move(FERRET, HOT_BREATH)
	var technique: TechniqueData = _techniques[slot]
	squad.set_passive(FERRET, null)
	await _wait_ready([slot])
	# Con dei nemici a tiro, se no il cono non brucia nessuno; e l'ardore a
	# zero, se no i nemici bruciati muoiono prima che la bruciatura scada.
	await _wait_enemies(technique.attack_range * 0.8)
	squad._set_ardor(FERRET, 0.0)
	var start: float = _time
	_cast(slot)
	await _wait(0.1)
	var hit: Array = _launch_hits.get(slot, [])
	var attack: AttackInfo = hit[0] if not hit.is_empty() else null
	_check("Bruciatura", "%s brucia per %.1f s" % [technique.display_name, technique.burn_seconds], attack != null and _near(attack.burn_seconds, technique.burn_seconds), "secondi: %s" % (str(attack.burn_seconds) if attack != null else "nessun colpo"))
	# Lascia passare il tempo in cui le bruciature scadono.
	await _wait(technique.burn_seconds + 3.0)
	var expired: int = _burn_ends_by(FERRET, start, false).size()
	_check("Bruciatura", "le bruciature scadono", expired >= 1, "scadute %d, morti bruciando %d" % [expired, _burn_ends_by(FERRET, start, true).size()])


# In una raffica la tecnica del furetto fa il suo danno (con l'ardore) sia per
# prima sia per terza, e quella di un altro mostro il suo.
func _test_burst() -> void:
	_current = "Raffica"
	squad.set_passive(FERRET, null)
	var own: int = _slot_of_move(FERRET, TAIL_SWEEP)  # area attorno a lui
	var medusa: int = _slot_of(1, 0)
	var mole: int = _slot_of(2, 0)
	var technique: TechniqueData = _techniques[own]
	for order: Array in [[own, medusa, mole], [medusa, mole, own]]:
		await _wait_ready(order)
		var hits: Dictionary = await _focus_round(order)
		var what: String = "%s della raffica" % ("terza" if order[2] == own else "prima")
		var ardor: Array = _ardor_used.get(own, [1.0, 1.0])
		var damage: float = technique.damage * ardor[0]
		var radius: float = technique.radius * ardor[1]
		var hit: Array = hits.get(own, [])
		var ok: bool = not hit.is_empty() and _near((hit[0] as AttackInfo).damage, damage) and _near(hit[1], radius)
		_check("Raffica", "%s: %s fa %.2f con raggio %.2f" % [what, technique.display_name, damage, radius], ok, "lanciata: %s" % ("no" if hit.is_empty() else "%.2f, raggio %.2f" % [(hit[0] as AttackInfo).damage, hit[1]]))
		var other: Array = hits.get(mole, [])
		_check("Raffica", "%s: %s di un altro mostro fa %.2f" % [what, _techniques[mole].display_name, _techniques[mole].damage], not other.is_empty() and _near((other[0] as AttackInfo).damage, _techniques[mole].damage), "lanciata: %s" % ("no" if other.is_empty() else "%.2f" % (other[0] as AttackInfo).damage))


# --- Segnali registrati --------------------------------------------------------

func _on_techniques(techniques: Array[TechniqueData], _owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_techniques = techniques
	_owner_slots = owner_slots


func _on_technique_launched(slot: int, _technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2) -> void:
	_launches[slot] = [_time, origin, a, b]


func _on_area_damage_requested(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo) -> void:
	if attack.technique == null:
		return
	if attack.can_react:
		var slot: int = _techniques.find(attack.technique)
		if slot != -1:
			_launch_hits[slot] = [attack, size, shape, a, _time]
	else:
		# Uno scatto di un'area che resta a terra (fuoco del furetto).
		var id: int = attack.get_instance_id()
		if not _ticks.has(id):
			_ticks[id] = [_time, _time, shape, a, b, attack.technique.source_file(), attack.burn_seconds]
		_ticks[id][1] = _time


func _on_burns_ended(positions: PackedVector2Array, max_hps: PackedFloat32Array, died: PackedByteArray, sources: PackedInt32Array, _elites: PackedByteArray) -> void:
	for k: int in positions.size():
		_burn_ends.append([_time, positions[k], max_hps[k], died[k] == 1, sources[k]])


# --- Aiuti -----------------------------------------------------------------------

func _check(group: String, what: String, ok: bool, detail: String) -> void:
	_checks += 1
	print("  [%s] %s: %s (%s)" % ["ok" if ok else "NO", group, what, detail])
	if not ok:
		_failures.append("%s: %s (%s)" % [group, what, detail])


# Le bruciature finite dal tempo from, messe da source, morte o scadute.
func _burn_ends_by(source: int, from: float, died: bool) -> Array:
	return _burn_ends.filter(func(end: Array) -> bool: return end[0] >= from and end[4] == source and end[3] == died)


# Le aree che restano a terra di una tecnica lanciata da start: per ognuna
# [quanto è durata dal lancio, punto].
func _tick_spans(source: TechniqueData, start: float, shape: TechniqueData.Shape) -> Array:
	var spans: Array = []
	for id: int in _ticks:
		var tick: Array = _ticks[id]
		if tick[5] == source and tick[2] == shape and tick[0] >= start:
			spans.append([tick[1] - start, tick[3]])
	return spans


func _spans_text(spans: Array) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for span: Array in spans:
		parts.append("%.2f s" % span[0])
	return "%d (%s)" % [spans.size(), ", ".join(parts)]


# Quanti nemici entro radius da point (come li conta la squadra).
func _count_near(point: Vector2, radius: float) -> int:
	var found: int = 0
	var skip: float = 0.0
	while found < 200:
		var enemy: Vector2 = horde.nearest_enemy_position(point, radius, skip)
		if not enemy.is_finite():
			break
		found += 1
		skip = point.distance_to(enemy) + 0.001
	return found


# Aspetta (al massimo WAIT_LIMIT) che attorno al furetto, entro radius, ci siano
# almeno 4 nemici.
func _wait_enemies(radius: float) -> void:
	var waited: float = 0.0
	while waited < WAIT_LIMIT and _count_near(_positions[FERRET], radius) < 4:
		await _wait(0.1)
		waited += 0.1


func _near(value: float, expected: float) -> bool:
	return absf(value - expected) <= DAMAGE_TOLERANCE * maxf(absf(expected), 0.0001)


func _wait(seconds: float) -> void:
	var end: float = _time + seconds
	while _time < end:
		await get_tree().process_frame


# Aspetta che le tecniche siano pronte e che i loro mostri siano liberi.
func _wait_ready(slots: Array) -> void:
	var waited: float = 0.0
	while waited < WAIT_LIMIT:
		var ready_now: bool = true
		for slot: int in slots:
			if slot >= 0 and slot < _cooldowns.size() and _cooldowns[slot] > 0.0:
				ready_now = false
		if ready_now:
			break
		await get_tree().process_frame
		waited += get_process_delta_time()
	await _wait(0.4)


# Apre il Focus, mette in coda le tecniche nell'ordine dato (mirando al nemico
# più vicino), lo chiude e aspetta che partano. Risponde slot -> colpo di lancio.
func _focus_round(slots: Array) -> Dictionary:
	_launch_hits.clear()
	squad.on_focus_changed(true)
	combat.on_focus_changed(true)
	for slot: int in slots:
		var aim: Array = _aim(slot, false)
		squad.on_technique_confirmed(slot, aim[0], aim[1])
	await _wait(0.1)
	squad.on_focus_changed(false)
	combat.on_focus_changed(false)
	await _wait(squad.config.launch_interval * slots.size() + 0.5)
	return _launch_hits.duplicate()


# Lancio verso il nemico più vicino: in coda a Focus chiuso, così parte subito.
# far: il cerchio alla gittata massima in quella direzione.
func _cast(slot: int, far: bool = false) -> void:
	_launch_hits.erase(slot)
	_launches.erase(slot)
	var aim: Array = _aim(slot, far)
	squad.on_technique_confirmed(slot, aim[0], aim[1])


func _aim(slot: int, far: bool) -> Array:
	var technique: TechniqueData = _techniques[slot]
	var origin: Vector2 = _positions[_owner_slots[slot]]
	var nearest: Vector2 = horde.nearest_enemy_position(origin, 1000.0)
	var toward: Vector2 = nearest if nearest.is_finite() else origin + Vector2.UP
	match technique.shape:
		TechniqueData.Shape.CIRCLE:
			var offset: Vector2 = toward - origin
			if far and offset.length_squared() > 0.0001:
				offset = offset.normalized() * technique.attack_range
			var center: Vector2 = origin + offset.limit_length(technique.attack_range)
			return [center, center]
		TechniqueData.Shape.LINE, TechniqueData.Shape.CONE:
			var direction: Vector2 = toward - origin
			direction = direction.normalized() if direction.length_squared() > 0.0001 else Vector2.UP
			return [origin, origin + direction * technique.attack_range]
	return [origin, origin]


# Lo slot della tecnica numero index (0, 1, 2, 3) del mostro m (-1 se non c'è).
func _slot_of(m: int, index: int) -> int:
	var seen: int = 0
	for slot: int in _owner_slots.size():
		if _owner_slots[slot] == m:
			if seen == index:
				return slot
			seen += 1
	return -1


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
