extends CanvasLayer
## Scena di prova del passo M11 del piano delle mosse: il lemure, la batteria e
## le sue firme. Squadra: il lemure, il furetto e la talpa (servono "gli altri
## mostri" di Occhio della tempesta). Il lemure parte con Forked Lightning e
## Quick Charge (set_start_moves) più la sua firma dello stadio 1.
## Controlla:
## 1. le firme agli stadi giusti (Blow a Fuse dallo stadio 1, niente allo
##    stadio 2, Stormcatcher allo stadio 3, nel quarto posto), con
##    l'evoluzione vera;
## 2. Blow a Fuse con la batteria vuota, a metà e piena: svuota la batteria,
##    danno e raggio crescono con la carica (chi è lontano lo prende solo a
##    batteria piena), i suoi colpi non la ricaricano;
## 3. Forked Lightning: ogni nemico della catena carica la batteria di 1; piena
##    dà il Focus e le scintille che avanzano la ricaricano; Quick Charge no;
## 4. Stormcatcher: i fulmini cadono sul lemure e da lì sui nemici attorno a
##    lui (mai su chi è fuori dal cerchio), ogni colpo ricarica la batteria;
##    senza nemici restano sul lemure;
## 5. Occhio della tempesta: la batteria piena resta piena e furetto e talpa
##    attaccano più in fretta finché Blow a Fuse non la svuota (o la passiva
##    cambia); senza la passiva niente;
## 6. l'HUD mostra la batteria.
## Ogni controllo nel pannello Output: "[ok]" oppure "[NO]". Alla fine:
## "Batteria del lemure: tutto come previsto (N controlli)." oppure cosa non va.
## Con -- --quit-at-end si chiude da sola.
##
## Niente al caso: nessun nemico arriva da solo; la prova li mette lei dove
## servono, inchiodati (non si muovono), e toglie gli altri; gli attacchi base
## dei tre mostri sono fermi (la prova tiene lontana la loro prossima
## scintilla), così la batteria cambia solo per quello che si prova.
##
## -- --pose=1 (Blow a Fuse a batteria piena, ripetuto) o --pose=2
## (Stormcatcher, ripetuto): niente prove, solo quella cosa, per guardarla.

const LEMURE: int = 0
const FURETTO: int = 1
const TALPA: int = 2
const BLOW_A_FUSE: TechniqueData = preload("res://data/moves/signatures/blow_a_fuse.tres")
const STORMCATCHER: TechniqueData = preload("res://data/moves/signatures/stormcatcher.tres")
const FORKED_LIGHTNING: TechniqueData = preload("res://data/moves/lightning/forked_lightning.tres")
const QUICK_CHARGE: TechniqueData = preload("res://data/moves/lightning/quick_charge.tres")
## Blow a Fuse si prova con la batteria a queste cariche (quota della capienza).
const FUSE_CHARGES: Array[float] = [0.0, 0.5, 1.0]
## Il raggio dei nemici di prova (nei dati della scena).
const ENEMY_RADIUS: float = 0.4
## Tolleranza relativa sui numeri.
const NUMBER_TOLERANCE: float = 0.01
## Un punto "è lì" se dista meno di tanto (unità).
const SAME_POINT: float = 0.05
## Per quanti secondi di gioco aspettare al massimo un evento.
const WAIT_LIMIT: float = 10.0
## Gli HP del domatore durante le prove.
const TAMER_HP: int = 100000
## Un colpo che uccide di sicuro (nessun autore).
const KILL_DAMAGE: float = 10000000.0
## Forked Lightning: il primo nemico a tanto dal lemure, gli altri in fila a
## tanto l'uno dall'altro (dentro il salto della catena).
const CHAIN_FIRST: float = 2.0
const CHAIN_STEP: float = 2.5
## Stormcatcher: quanti nemici attorno al lemure (in cerchio, a metà del
## raggio) e quanti fuori dal cerchio (a tanto oltre il bordo).
const STORM_INSIDE: int = 6
const STORM_OUTSIDE: int = 3
const STORM_OUTSIDE_GAP: float = 2.0

static var _quit_at_end: bool = false
static var _pose: int = 0

## Lemure, furetto, talpa.
@export var squad_members: Array[MonsterData] = []
@export var squad: Squad
@export var horde: Horde
@export var combat: CombatSystem
@export var tamer: Tamer
@export var evolution: EvolutionSystem
@export var hud: Hud
@export var effects: AttackEffects

var _failures: PackedStringArray = PackedStringArray()
var _checks: int = 0
var _data: MonsterData
var _techniques: Array[TechniqueData] = []
var _owner_slots: PackedInt32Array = PackedInt32Array()
var _time: float = 0.0
var _label: Label
var _current: String = ""
var _offered: bool = false
# Attacchi base fermi (la prova sposta in avanti la loro prossima scintilla).
var _sparks_frozen: bool = true

# Quello che si registra mentre si prova (frame = Engine.get_process_frames()).
var _launches: Dictionary = {}  # slot -> [tempo, origine, frame]
var _areas: Array = []  # dal combattimento: [frame, forma, a, misura, colpo]
var _shown: Array = []  # dal combattimento: [frame, forma, a, b, misura, variante, foglio]
var _bolts: Array = []  # [frame, punto, su un nemico, centro]
var _struck: Array = []  # [frame, quanti, autore, tecnica]
var _drained: Array = []  # [frame, slot, carica]
var _battery_events: Array = []  # [frame, carica, capienza]
var _fills: Array = []  # frame
var _gifts: Array = []  # [frame, Focus]
var _boost_events: Array = []  # [frame, mostro, statistica, moltiplicatore]
var _reported: Array = []  # [frame, punto, danno]


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--quit-at-end":
			_quit_at_end = true
		elif arg.begins_with("--pose="):
			_pose = arg.trim_prefix("--pose=").to_int()
	_data = squad_members[LEMURE]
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
	squad.technique_launched.connect(func(slot: int, _technique: TechniqueData, origin: Vector2, _a: Vector2, _b: Vector2) -> void:
		_launches[slot] = [_time, origin, Engine.get_process_frames()])
	squad.technique_battery_drained.connect(func(slot: int, charge: float) -> void: _drained.append([Engine.get_process_frames(), slot, charge]))
	squad.battery_changed.connect(func(monster: int, charge: int, capacity: int) -> void:
		if monster == LEMURE:
			_battery_events.append([Engine.get_process_frames(), charge, capacity]))
	squad.battery_filled.connect(func(monster: int) -> void:
		if monster == LEMURE:
			_fills.append(Engine.get_process_frames()))
	squad.focus_granted.connect(func(amount: float) -> void: _gifts.append([Engine.get_process_frames(), amount]))
	squad.boost_changed.connect(func(monster: int, stat: MonsterData.Stat, multiplier: float) -> void:
		_boost_events.append([Engine.get_process_frames(), monster, stat, multiplier]))
	combat.area_damage_requested.connect(func(shape: TechniqueData.Shape, a: Vector2, _b: Vector2, size: float, attack: AttackInfo) -> void:
		_areas.append([Engine.get_process_frames(), shape, a, size, attack]))
	combat.hit_area_shown.connect(func(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, _color: Color, vfx: TechniqueData.Vfx, sheet: VfxSheet) -> void:
		_shown.append([Engine.get_process_frames(), shape, a, b, size, vfx, sheet]))
	combat.bolt_fell.connect(func(point: Vector2, on_enemy: bool, center: Vector2, _radius: float) -> void:
		_bolts.append([Engine.get_process_frames(), point, on_enemy, center]))
	horde.enemies_struck.connect(func(count: int, source: int, technique: TechniqueData) -> void:
		_struck.append([Engine.get_process_frames(), count, source, technique]))
	horde.enemies_hit.connect(_on_enemies_hit)
	evolution.evolution_offered.connect(func(_monster: int, _monster_data: MonsterData, _from: int, _to: int, _how: String) -> void: _offered = true)
	tamer.data.max_hp = TAMER_HP
	tamer.on_heal_requested(1.0)
	squad.set_start_moves(LEMURE, [FORKED_LIGHTNING, QUICK_CHARGE] as Array[TechniqueData])
	squad.on_squad_chosen(squad_members)
	if _pose > 0:
		_show_pose.call_deferred()
	else:
		_run.call_deferred()


func _process(delta: float) -> void:
	_time += delta
	if _sparks_frozen and squad._attack_timer.size() == squad_members.size():
		for m: int in squad_members.size():
			squad._attack_timer[m] = INF
	if tamer.hp > 0 and tamer.hp * 2 < tamer.data.max_hp:
		tamer.on_heal_requested(1.0)
	_label.text = "Batteria del lemure\n%s\nBatteria %d/%d" % [_current, squad._battery[LEMURE] if squad._battery.size() > LEMURE else 0, _data.battery_sparks]


# --- Il giro delle prove ------------------------------------------------------

func _run() -> void:
	print("Batteria del lemure: squadra %s, %s, %s." % [_data.name_at(0), squad_members[FURETTO].name_at(0), squad_members[TALPA].name_at(0)])
	await _wait(1.0)
	_test_stage_one()
	await _test_blow_a_fuse()
	await _test_forked_lightning()
	await _evolve_to(1)
	var start: Array[TechniqueData] = [BLOW_A_FUSE, FORKED_LIGHTNING, QUICK_CHARGE]
	_check("firme", "stadio 2: nessuna mossa nuova (%s)" % _names_of(start), _has_moves(LEMURE, start) and _data.stage_signature_moves(1).is_empty(), _moves_text(LEMURE))
	await _evolve_to(2)
	var full: Array[TechniqueData] = start.duplicate()
	full.append(STORMCATCHER)
	_check("firme", "stadio 3: arriva Stormcatcher nel quarto posto (%s)" % _names_of(full), _has_moves(LEMURE, full) and _data.stage_signature_moves(2) == ([STORMCATCHER] as Array[TechniqueData]), _moves_text(LEMURE))
	await _test_stormcatcher()
	await _test_stormcatcher_empty()
	var eye: PassiveData = _data.passives[0]
	_check("dati", "la prima passiva è Occhio della tempesta (gli altri +%.0f%%)" % (eye.bonus * 100.0), eye.effect == PassiveData.Effect.STORM_EYE and eye.bonus > 0.0, eye.display_name)
	await _test_storm_eye(eye, false)
	await _test_storm_eye(eye, true)
	_report()


func _report() -> void:
	print("")
	if _failures.is_empty():
		print("Batteria del lemure: tutto come previsto (%d controlli)." % _checks)
	else:
		print("Batteria del lemure: qualcosa non va (%d controlli su %d):" % [_failures.size(), _checks])
		for line: String in _failures:
			print("  - " + line)
	_current = "finito: %s" % ("tutto come previsto" if _failures.is_empty() else "%d problemi" % _failures.size())
	if _quit_at_end:
		get_tree().quit()


# --- 1. Le firme dello stadio 1 ------------------------------------------------

func _test_stage_one() -> void:
	var group: String = "firme"
	_current = group
	var start: Array[TechniqueData] = [BLOW_A_FUSE, FORKED_LIGHTNING, QUICK_CHARGE]
	_check(group, "stadio 1: parte con %s (la firma, poi le 2 mosse d'inizio)" % _names_of(start), _has_moves(LEMURE, start) and _data.signature_moves_at(0) == ([BLOW_A_FUSE] as Array[TechniqueData]), _moves_text(LEMURE))
	_check(group, "Blow a Fuse e Stormcatcher sono firme di Fulmine, senza mira", BLOW_A_FUSE.move_kind == TechniqueData.MoveKind.SIGNATURE and STORMCATCHER.move_kind == TechniqueData.MoveKind.SIGNATURE and BLOW_A_FUSE.type == _data.primary_type and STORMCATCHER.type == _data.primary_type and BLOW_A_FUSE.shape == TechniqueData.Shape.NO_AIM and STORMCATCHER.shape == TechniqueData.Shape.NO_AIM, "")
	_check(group, "le righe delle firme nella lista del lemure hanno i file", _data.is_signature(BLOW_A_FUSE) and _data.is_signature(STORMCATCHER), "")
	var fuse_text: String = TechniqueInfo.describe(BLOW_A_FUSE)
	var storm_text: String = TechniqueInfo.describe(STORMCATCHER)
	var forked_text: String = TechniqueInfo.describe(FORKED_LIGHTNING)
	_check(group, "la lista del Focus le descrive: \"%s\" / \"%s\" / \"%s\"" % [fuse_text, storm_text, forked_text], fuse_text.contains("svuota la batteria") and storm_text.contains("attira") and storm_text.contains("carica la batteria") and forked_text.contains("carica la batteria"), "")


# --- 2. Blow a Fuse ------------------------------------------------------------

# Per ogni carica: nemici messi a mano attorno al lemure, uno vicino (dentro
# anche a batteria vuota), uno lontano (dentro solo a batteria piena), uno
# lontanissimo (mai). La batteria si svuota; danno e raggio crescono con la
# carica; i suoi colpi non la ricaricano.
func _test_blow_a_fuse() -> void:
	var group: String = "Blow a Fuse"
	_current = group
	_sparks_frozen = true
	var slot: int = _slot_of_move(LEMURE, BLOW_A_FUSE)
	if slot == -1:
		_check(group, "il lemure ce l'ha", false, _moves_text(LEMURE))
		return
	var technique: TechniqueData = _techniques[slot]
	var capacity: int = _data.battery_sparks
	var damages: Array = []
	var radii: Array = []
	for charge: float in FUSE_CHARGES:
		var tag: String = "batteria %d/%d" % [roundi(charge * capacity), capacity]
		_kill_all()
		await _wait(0.3)
		await _wait_free([LEMURE])
		squad._battery[LEMURE] = roundi(charge * capacity)
		_cast(slot)
		var center: Vector2 = squad._hold_position[LEMURE]
		var r0: float = technique.radius
		var near: Vector2 = center + Vector2(r0 * 0.5, 0.0)
		var far: Vector2 = center + Vector2(-(r0 * 1.5 + ENEMY_RADIUS + 0.3), 0.0)
		var farthest: Vector2 = center + Vector2(0.0, r0 * 2.0 + ENEMY_RADIUS + 1.0)
		_place([near, far, farthest])
		var launch: Array = await _wait_launch(slot)
		if launch.is_empty():
			_check(group, "%s: parte" % tag, false, "")
			continue
		await _wait(0.3)
		var frame: int = launch[2]
		var drained: Array = _drained.filter(func(d: Array) -> bool: return d[0] == frame and d[1] == slot)
		_check(group, "%s: dice al combattimento quanto era carica (%.1f)" % [tag, charge], drained.size() == 1 and _near(drained[0][2], charge), str(drained))
		var expected_damage: float = technique.damage * (1.0 + technique.battery_damage_bonus * charge)
		var expected_radius: float = r0 * (1.0 + technique.battery_area_bonus * charge)
		var hits: Array = _areas.filter(func(h: Array) -> bool: return h[0] == frame and (h[4] as AttackInfo).technique == technique)
		var hit_ok: bool = hits.size() == 1
		if hit_ok:
			var attack: AttackInfo = hits[0][4]
			hit_ok = hits[0][1] == TechniqueData.Shape.CIRCLE and (hits[0][2] as Vector2).distance_to(center) < SAME_POINT and _near(hits[0][3], expected_radius) and _near(attack.damage, expected_damage) and attack.source == LEMURE and attack.attack_type == _data.primary_type
			damages.append(attack.damage)
			radii.append(hits[0][3])
		_check(group, "%s: un cerchio attorno al lemure di raggio %.2f (base %.2f), danno %.2f (base %.2f)" % [tag, expected_radius, r0, expected_damage, technique.damage], hit_ok, "%s" % [hits.map(func(h: Array) -> String: return "raggio %.2f, danno %.2f" % [h[3], (h[4] as AttackInfo).damage])])
		var shown: Array = _shown.filter(func(h: Array) -> bool: return h[0] == frame and h[1] == TechniqueData.Shape.CIRCLE and (h[2] as Vector2).distance_to(center) < SAME_POINT)
		_check(group, "%s: lo scoppio si vede grande quanto il colpo (variante %d)" % [tag, technique.vfx], shown.size() == 1 and _near(shown[0][4], expected_radius) and shown[0][5] == technique.vfx and technique.vfx == TechniqueData.Vfx.BURST, "%d scoppi" % shown.size())
		var near_hit: bool = _was_hit(near, frame, expected_damage)
		var far_hit: bool = _was_hit(far, frame, expected_damage)
		var farthest_hit: bool = _was_hit(farthest, frame, -1.0)
		_check(group, "%s: l'orda toglie %.2f a chi è vicino; chi è lontano lo prende %s; chi è lontanissimo mai" % [tag, expected_damage, "anche lui (batteria piena)" if charge >= 1.0 else "no"], near_hit and far_hit == (charge >= 1.0) and not farthest_hit, "vicino %s, lontano %s, lontanissimo %s" % [near_hit, far_hit, farthest_hit])
		var emptied: Array = _battery_events.filter(func(e: Array) -> bool: return e[0] == frame and e[1] == 0)
		_check(group, "%s: la batteria si svuota (e i suoi colpi non la ricaricano)" % tag, squad._battery[LEMURE] == 0 and (charge == 0.0 or emptied.size() == 1) and hud._battery.get(LEMURE, Vector2i(-1, -1)) == Vector2i(0, capacity), "batteria %d/%d, HUD %s" % [squad._battery[LEMURE], capacity, hud._battery.get(LEMURE)])
	_check(group, "danno e raggio crescono con la carica", damages.size() == 3 and damages[0] < damages[1] and damages[1] < damages[2] and radii[0] < radii[1] and radii[1] < radii[2], "danni %s, raggi %s" % [damages, radii])


# --- 3. Forked Lightning -----------------------------------------------------------

# Sei nemici in fila: il lampo li prende tutti (il primo e cinque salti) e
# ognuno carica la batteria di 1. Poi a due scintille dal pieno: si riempie
# (Focus), si svuota, e le scintille che avanzano la ricaricano. Quick Charge
# non la carica.
func _test_forked_lightning() -> void:
	var group: String = "Forked Lightning"
	_current = group
	_sparks_frozen = true
	var slot: int = _slot_of_move(LEMURE, FORKED_LIGHTNING)
	if slot == -1:
		_check(group, "il lemure ce l'ha", false, _moves_text(LEMURE))
		return
	var technique: TechniqueData = _techniques[slot]
	var capacity: int = _data.battery_sparks
	var chain: int = technique.chain_jumps + 1
	for before: int in [0, capacity - 2]:
		var tag: String = "da %d/%d" % [before, capacity]
		_kill_all()
		await _wait(0.3)
		await _wait_free([LEMURE])
		squad._battery[LEMURE] = before
		var fills: int = _fills.size()
		var gifts: int = _gifts.size()
		_cast(slot)
		_place_chain(squad._hold_position[LEMURE], chain)
		var launch: Array = await _wait_launch(slot)
		await _wait(0.3)
		if launch.is_empty():
			_check(group, "%s: parte" % tag, false, "")
			continue
		var struck: Array = _struck.filter(func(s: Array) -> bool: return s[0] == launch[2] and s[3] == technique)
		_check(group, "%s: l'orda conta %d nemici presi (il primo e %d salti), del lemure" % [tag, chain, technique.chain_jumps], struck.size() == 1 and struck[0][1] == chain and struck[0][2] == LEMURE, str(struck.map(func(s: Array) -> int: return s[1])))
		var total: int = before + chain * technique.battery_per_hit
		var expected_fills: int = total / capacity
		var expected: int = total % capacity
		_check(group, "%s: ogni nemico carica 1: batteria %d/%d, piena %d volte (Focus %d volte)" % [tag, expected, capacity, expected_fills, expected_fills], squad._battery[LEMURE] == expected and _fills.size() - fills == expected_fills and _gifts.size() - gifts == expected_fills and (expected_fills == 0 or _near(_gifts[_gifts.size() - 1][1], _data.battery_focus)), "batteria %d, piena %d volte, Focus %d volte" % [squad._battery[LEMURE], _fills.size() - fills, _gifts.size() - gifts])
		_check(group, "%s: l'HUD mostra la batteria %d/%d" % [tag, expected, capacity], hud._battery.get(LEMURE, Vector2i(-1, -1)) == Vector2i(expected, capacity), str(hud._battery.get(LEMURE)))
	# Quick Charge non carica la batteria (le altre mosse di catalogo no).
	var quick: int = _slot_of_move(LEMURE, QUICK_CHARGE)
	await _wait_free([LEMURE])
	var level: int = squad._battery[LEMURE]
	squad._cooldown_left[quick] = 0.0
	_cast(quick)
	var quick_launch: Array = await _wait_launch(quick)
	await _wait(0.3)
	_check(group, "Quick Charge non carica la batteria", not quick_launch.is_empty() and squad._battery[LEMURE] == level and QUICK_CHARGE.battery_per_hit == 0, "batteria %d → %d" % [level, squad._battery[LEMURE]])


# --- 4. Stormcatcher -------------------------------------------------------------

# Lampuro seduto accanto al domatore fermo. Nemici attorno a lui (dentro il
# cerchio) e fuori. I fulmini cadono sul lemure e saltano su un nemico dentro
# il cerchio; ognuno colpisce un nemico solo e carica la batteria di 1.
func _test_stormcatcher() -> void:
	var group: String = "Stormcatcher"
	_current = group
	_sparks_frozen = true
	var slot: int = _slot_of_move(LEMURE, STORMCATCHER)
	if slot == -1:
		_check(group, "il lemure ce l'ha", false, _moves_text(LEMURE))
		return
	var technique: TechniqueData = _techniques[slot]
	var source: TechniqueData = technique.source_file()
	var capacity: int = _data.battery_sparks
	_kill_all()
	await _wait(0.3)
	await _wait_free([LEMURE])
	squad._battery[LEMURE] = 0
	var fills: int = _fills.size()
	var from_events: int = _battery_events.size()
	_cast(slot)
	var center: Vector2 = squad._hold_position[LEMURE]
	var inside: PackedVector2Array = PackedVector2Array()
	for k: int in STORM_INSIDE:
		inside.append(center + Vector2.from_angle(TAU * k / STORM_INSIDE) * technique.radius * 0.5)
	var outside: PackedVector2Array = PackedVector2Array()
	for k: int in STORM_OUTSIDE:
		outside.append(center + Vector2.from_angle(TAU * (k + 0.5) / STORM_OUTSIDE) * (technique.radius + STORM_OUTSIDE_GAP))
	var all: PackedVector2Array = inside.duplicate()
	all.append_array(outside)
	_place(all)
	var launch: Array = await _wait_launch(slot)
	if launch.is_empty():
		_check(group, "parte", false, "")
		return
	await _wait(technique.duration + 0.5)
	var bolts: Array = _bolts.filter(func(b: Array) -> bool: return b[0] >= launch[2])
	_check(group, "cadono %d fulmini in %.1f s, il primo subito" % [technique.hits, technique.duration], bolts.size() == technique.hits and bolts[0][0] == launch[2], "%d fulmini" % bolts.size())
	var on_ok: bool = not bolts.is_empty()
	var caught_ok: bool = not bolts.is_empty()
	var strike_ok: bool = not bolts.is_empty()
	var count_ok: bool = not bolts.is_empty()
	var battery_ok: bool = not bolts.is_empty()
	var running: int = 0
	for k: int in bolts.size():
		var b: Array = bolts[k]
		var point: Vector2 = b[1]
		on_ok = on_ok and b[2] and (b[3] as Vector2).distance_to(center) < SAME_POINT and _index_of(inside, point) != -1
		# Sul lemure: il fulmine (il foglio della libreria), poi il lampo fino al nemico.
		var on_lemure: Array = _shown.filter(func(h: Array) -> bool: return h[0] == b[0] and h[1] == TechniqueData.Shape.CIRCLE and (h[2] as Vector2).distance_to(center) < SAME_POINT and h[6] == source.vfx_sheet)
		var beam: Array = _shown.filter(func(h: Array) -> bool: return h[0] == b[0] and h[1] == TechniqueData.Shape.LINE and (h[2] as Vector2).distance_to(center) < SAME_POINT and (h[3] as Vector2).distance_to(point) < SAME_POINT and h[6] == source.bolt_link_sheet)
		caught_ok = caught_ok and on_lemure.size() == 1 and beam.size() == 1
		var hits: Array = _areas.filter(func(h: Array) -> bool: return h[0] == b[0] and (h[4] as AttackInfo).technique == technique)
		strike_ok = strike_ok and hits.size() == 1 and (hits[0][2] as Vector2).distance_to(point) < SAME_POINT and _near(hits[0][3], technique.hit_radius) and _near((hits[0][4] as AttackInfo).damage, technique.damage) and (hits[0][4] as AttackInfo).source == LEMURE
		var struck: Array = _struck.filter(func(s: Array) -> bool: return s[0] == b[0] and s[3] == technique)
		count_ok = count_ok and struck.size() == 1 and struck[0][1] == 1 and struck[0][2] == LEMURE
		# Dopo questo fulmine la batteria è salita di 1 (piena: Focus e si svuota).
		running = (running + 1) % capacity
		var events: Array = _battery_events.slice(from_events).filter(func(e: Array) -> bool: return e[0] == b[0])
		battery_ok = battery_ok and not events.is_empty() and events[events.size() - 1][1] == running
	_check(group, "ognuno cade attorno al lemure, su un nemico dentro il cerchio di raggio %.2f" % technique.radius, on_ok, "")
	_check(group, "ognuno si vede cadere sul lemure (il fulmine) e saltare sul nemico (l'arco della scintilla), fogli che AttackEffects ha nella libreria", caught_ok and source.vfx_sheet != null and effects.config.library.has(source.vfx_sheet) and source.bolt_link_sheet != null and effects.config.library.has(source.bolt_link_sheet), "")
	_check(group, "ognuno colpisce il nemico: cerchio di %.2f, danno %.2f, del lemure" % [technique.hit_radius, technique.damage], strike_ok, "")
	_check(group, "l'orda conta un nemico preso per fulmine, del lemure (anche i fulmini che non fanno reagire)", count_ok, "")
	_check(group, "ogni colpo ricarica la batteria di 1 (piena: Focus e riparte)", battery_ok and _fills.size() - fills == technique.hits / capacity and squad._battery[LEMURE] == technique.hits % capacity, "batteria %d/%d, piena %d volte" % [squad._battery[LEMURE], capacity, _fills.size() - fills])
	var outside_hit: bool = false
	for point: Vector2 in outside:
		outside_hit = outside_hit or _was_hit(point, -1, -1.0, launch[2])
	_check(group, "chi è fuori dal cerchio non è mai colpito", not outside_hit, "")


# Senza nemici: i fulmini cadono solo sul lemure, non colpiscono nessuno e la
# batteria non si carica.
func _test_stormcatcher_empty() -> void:
	var group: String = "Stormcatcher senza nemici"
	_current = group
	var slot: int = _slot_of_move(LEMURE, STORMCATCHER)
	if slot == -1:
		return
	var technique: TechniqueData = _techniques[slot]
	_kill_all()
	await _wait(0.3)
	await _wait_free([LEMURE])
	squad._battery[LEMURE] = 0
	squad._cooldown_left[slot] = 0.0
	_cast(slot)
	var center: Vector2 = squad._hold_position[LEMURE]
	var launch: Array = await _wait_launch(slot)
	if launch.is_empty():
		_check(group, "parte", false, "")
		return
	await _wait(technique.duration + 0.5)
	var bolts: Array = _bolts.filter(func(b: Array) -> bool: return b[0] >= launch[2])
	var ok: bool = bolts.size() == technique.hits
	for b: Array in bolts:
		ok = ok and not b[2] and (b[1] as Vector2).distance_to(center) < SAME_POINT
	var hits: Array = _areas.filter(func(h: Array) -> bool: return h[0] >= launch[2] and (h[4] as AttackInfo).technique == technique)
	_check(group, "cadono tutti e %d sul lemure, nessun colpo, la batteria resta vuota" % technique.hits, ok and hits.is_empty() and squad._battery[LEMURE] == 0, "%d fulmini, %d colpi, batteria %d" % [bolts.size(), hits.size(), squad._battery[LEMURE]])


# --- 5. Occhio della tempesta -------------------------------------------------------

# Forked Lightning porta la batteria al pieno. Con la passiva resta piena (un
# Focus solo) e furetto e talpa attaccano più in fretta, anche con le
# scintille vere, finché Blow a Fuse non la svuota (a carica piena); poi
# tornano come prima. Cambiare passiva con la batteria piena la svuota e
# toglie il potenziamento. Senza la passiva la batteria si svuota e nessuno
# va più in fretta.
func _test_storm_eye(p: PassiveData, with: bool) -> void:
	var group: String = p.display_name + (" (con la passiva)" if with else " (senza)")
	_current = group
	_sparks_frozen = true
	squad.set_passive(LEMURE, p if with else null)
	var stat: MonsterData.Stat = MonsterData.Stat.ATTACK_SPEED
	var capacity: int = _data.battery_sparks
	var forked: int = _slot_of_move(LEMURE, FORKED_LIGHTNING)
	var fuse: int = _slot_of_move(LEMURE, BLOW_A_FUSE)
	var chain: int = _techniques[forked].chain_jumps + 1
	_kill_all()
	await _wait(0.3)
	await _wait_free([LEMURE])
	var before: Array = _stats(stat)
	squad._battery[LEMURE] = capacity - 2
	var fills: int = _fills.size()
	var gifts: int = _gifts.size()
	squad._cooldown_left[forked] = 0.0
	_cast(forked)
	_place_chain(squad._hold_position[LEMURE], chain)
	var launch: Array = await _wait_launch(forked)
	await _wait(0.2)
	if launch.is_empty():
		_check(group, "Forked Lightning parte", false, "")
		return
	var during: Array = _stats(stat)
	var detail: String = "lemure x%.3f, furetto x%.3f, talpa x%.3f" % [during[0] / before[0], during[1] / before[1], during[2] / before[2]]
	var started: Array = _boost_events.filter(func(e: Array) -> bool: return e[0] == launch[2] and e[2] == stat)
	if not with:
		_check(group, "la batteria si riempie, dà il Focus e riparte; nessuno attacca più in fretta", _fills.size() == fills + 1 and _gifts.size() == gifts + 1 and squad._battery[LEMURE] == chain - 2 and _same_stats(during, before) and started.is_empty(), detail + ", batteria %d/%d" % [squad._battery[LEMURE], capacity])
		return
	_check(group, "la batteria si riempie e resta piena (un Focus solo, le scintille in più non contano)", _fills.size() == fills + 1 and _gifts.size() == gifts + 1 and squad._battery[LEMURE] == capacity and hud._battery.get(LEMURE) == Vector2i(capacity, capacity), "batteria %d/%d, piena %d volte, Focus %d volte" % [squad._battery[LEMURE], capacity, _fills.size() - fills, _gifts.size() - gifts])
	_check(group, "furetto e talpa attaccano +%.0f%% più in fretta, il lemure no" % (p.bonus * 100.0), _near(during[0], before[0]) and _near(during[1], before[1] * (1.0 + p.bonus)) and _near(during[2], before[2] * (1.0 + p.bonus)) and started.size() == 2, detail + ", %d avvisi" % started.size())
	# Le scintille vere ripartono: la batteria resta piena, il potenziamento non scade.
	_sparks_frozen = false
	for m: int in squad_members.size():
		squad._attack_timer[m] = 0.0
	var shots_from: int = _battery_events.size()
	await _wait(3.0)
	_sparks_frozen = true
	_check(group, "3 s dopo, con le scintille vere: ancora piena, nessun altro Focus, furetto e talpa ancora veloci", squad._battery[LEMURE] == capacity and _fills.size() == fills + 1 and _gifts.size() == gifts + 1 and _same_stats(_stats(stat), during) and _battery_events.size() == shots_from, "batteria %d/%d" % [squad._battery[LEMURE], capacity])
	# Blow a Fuse la svuota: a carica piena, e il potenziamento finisce.
	_kill_all()
	await _wait(0.3)
	await _wait_free([LEMURE])
	squad._cooldown_left[fuse] = 0.0
	_cast(fuse)
	var fuse_launch: Array = await _wait_launch(fuse)
	await _wait(0.2)
	var drained: Array = _drained.filter(func(d: Array) -> bool: return not fuse_launch.is_empty() and d[0] == fuse_launch[2])
	var ended: Array = _boost_events.filter(func(e: Array) -> bool: return not fuse_launch.is_empty() and e[0] == fuse_launch[2] and e[2] == stat and _near(e[3], 1.0))
	_check(group, "Blow a Fuse la svuota a carica piena; nello stesso frame furetto e talpa tornano come prima", drained.size() == 1 and _near(drained[0][2], 1.0) and squad._battery[LEMURE] == 0 and ended.size() == 2 and _same_stats(_stats(stat), before), "carica %s, batteria %d, %d fine" % [str(drained.map(func(d: Array) -> float: return d[2])), squad._battery[LEMURE], ended.size()])
	# Di nuovo piena, poi la passiva cambia: si svuota e il potenziamento finisce.
	squad._battery[LEMURE] = capacity - 2
	squad._cooldown_left[forked] = 0.0
	await _wait_free([LEMURE])
	_cast(forked)
	_place_chain(squad._hold_position[LEMURE], chain)
	await _wait_launch(forked)
	await _wait(0.2)
	var full_again: bool = squad._battery[LEMURE] == capacity and not _same_stats(_stats(stat), before)
	squad.set_passive(LEMURE, null)
	await _wait(0.1)
	_check(group, "di nuovo piena; tolta la passiva si svuota e furetto e talpa tornano come prima", full_again and squad._battery[LEMURE] == 0 and _same_stats(_stats(stat), before), "batteria %d" % squad._battery[LEMURE])


# --- L'evoluzione ------------------------------------------------------------------

# Come nel gioco: il sistema Evoluzione offre lo stadio (allo stadio 2 con la
# riserva del livello, allo stadio 3 col primo All-Out dopo il livello) e la
# si conferma. Il lemure qui entra senza passiva: la mette la prova.
func _evolve_to(stage: int) -> void:
	_offered = false
	if stage == 1:
		evolution.on_monster_level_changed(LEMURE, _data.stages[1].fallback_level, 0.0, 1.0)
	else:
		evolution.on_monster_level_changed(LEMURE, _data.stages[2].evolution_level, 0.0, 1.0)
		evolution.on_all_out_hit()
	var waited: float = 0.0
	while not _offered and waited < 3.0:
		await _wait(0.05)
		waited += 0.05
	_check("firme", "l'evoluzione allo stadio %d parte" % (stage + 1), _offered, "")
	evolution.on_confirmed()
	await _wait(0.3)


# --- Per guardare ------------------------------------------------------------------

func _show_pose() -> void:
	if _pose == 2:
		await _wait(0.5)
		await _evolve_to(1)
		await _evolve_to(2)
	var move: TechniqueData = BLOW_A_FUSE if _pose == 1 else STORMCATCHER
	_current = "posa: %s" % move.display_name
	while true:
		var slot: int = _slot_of_move(LEMURE, move)
		_kill_all()
		await _wait(0.3)
		await _wait_free([LEMURE])
		if _pose == 1:
			squad._battery[LEMURE] = _data.battery_sparks - 1
		squad._cooldown_left[slot] = 0.0
		_cast(slot)
		var center: Vector2 = squad._hold_position[LEMURE]
		var points: PackedVector2Array = PackedVector2Array()
		for k: int in 16:
			points.append(center + Vector2.from_angle(TAU * k / 16.0) * (1.5 + 3.0 * float(k % 3) / 2.0))
		_place(points)
		print("posa: lancio al frame %d" % Engine.get_process_frames())
		await _wait(5.0 if _pose == 2 else 3.0)


# --- Segnali registrati --------------------------------------------------------

func _on_techniques(techniques: Array[TechniqueData], _owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_techniques = techniques
	_owner_slots = owner_slots


func _on_enemies_hit(positions: PackedVector2Array, amounts: PackedFloat32Array, _colors: PackedColorArray, _weak: PackedByteArray) -> void:
	var frame: int = Engine.get_process_frames()
	for k: int in positions.size():
		_reported.append([frame, positions[k], amounts[k]])
	if _reported.size() > 20000:
		_reported = _reported.slice(10000)


# --- Aiuti -----------------------------------------------------------------------

func _check(group: String, what: String, ok: bool, detail: String) -> void:
	_checks += 1
	print("  [%s] %s: %s (%s)" % ["ok" if ok else "NO", group, what, detail])
	if not ok:
		_failures.append("%s: %s (%s)" % [group, what, detail])


# Se il nemico in point ha preso un colpo: nel frame frame (o in quello dopo)
# con quel danno (damage < 0: un danno qualsiasi); con frame < 0, da from_frame in poi.
func _was_hit(point: Vector2, frame: int, damage: float, from_frame: int = 0) -> bool:
	for r: Array in _reported:
		var when: int = r[0]
		var in_time: bool = (when == frame or when == frame + 1) if frame >= 0 else when >= from_frame
		if in_time and (r[1] as Vector2).distance_to(point) < SAME_POINT and (damage < 0.0 or _near(r[2], damage)):
			return true
	return false


# Mette nemici di prova nei punti dati, inchiodati (non si muovono).
func _place(points: PackedVector2Array) -> void:
	var first: int = horde._count
	horde.spawn(points.size(), 0)
	for k: int in points.size():
		var i: int = first + k
		horde._pos[i] = points[k]
		horde._knock[i] = Vector2.ZERO
		horde._pin_left[i] = INF


# count nemici in fila dal lemure (center) verso destra: il primo a
# CHAIN_FIRST, gli altri a CHAIN_STEP l'uno dall'altro.
func _place_chain(center: Vector2, count: int) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	for k: int in count:
		points.append(center + Vector2(CHAIN_FIRST + CHAIN_STEP * k, 0.0))
	_place(points)


func _index_of(points: PackedVector2Array, point: Vector2) -> int:
	for k: int in points.size():
		if points[k].distance_to(point) < SAME_POINT:
			return k
	return -1


# Toglie tutti i nemici (un colpo enorme senza autore attorno al domatore).
func _kill_all() -> void:
	var at: Vector2 = Vector2(tamer.global_position.x, tamer.global_position.z)
	var kill: AttackInfo = AttackInfo.new(KILL_DAMAGE, null, false)
	kill.leaves_mark = false
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, at, at, 1000.0, kill)


# Il moltiplicatore della statistica stat dei tre mostri, adesso.
func _stats(stat: MonsterData.Stat) -> Array:
	return [squad._stat_multiplier(LEMURE, stat), squad._stat_multiplier(FURETTO, stat), squad._stat_multiplier(TALPA, stat)]


func _same_stats(a: Array, b: Array) -> bool:
	for k: int in a.size():
		if not _near(a[k], b[k]):
			return false
	return true


func _near(value: float, expected: float) -> bool:
	return absf(value - expected) <= NUMBER_TOLERANCE * maxf(absf(expected), 0.0001)


func _wait(seconds: float) -> void:
	var end: float = _time + seconds
	while _time < end:
		await get_tree().process_frame


# Aspetta che la tecnica slot parta: risponde [tempo, origine, frame] (vuoto
# se non parte).
func _wait_launch(slot: int) -> Array:
	var waited: float = 0.0
	while not _launches.has(slot) and waited < WAIT_LIMIT:
		await get_tree().process_frame
		waited += get_process_delta_time()
	return _launches.get(slot, [])


# Aspetta che i mostri dati non abbiano tecniche in coda e non stiano scattando.
func _wait_free(members: Array) -> void:
	var waited: float = 0.0
	while waited < WAIT_LIMIT:
		var free: bool = true
		for m: int in members:
			if squad._held[m] == 1:
				free = false
		if free:
			return
		await get_tree().process_frame
		waited += get_process_delta_time()


# Lancio senza mira, pronta subito: in coda a Focus chiuso, così parte al
# prossimo giro della squadra (dal punto in cui il mostro si ferma adesso).
func _cast(slot: int) -> void:
	squad._cooldown_left[slot] = 0.0
	var origin: Vector2 = squad._world_positions[_owner_slots[slot]]
	_launches.erase(slot)
	squad.on_technique_confirmed(slot, origin, origin)


func _slot_of_move(m: int, move: TechniqueData) -> int:
	for slot: int in mini(_owner_slots.size(), _techniques.size()):
		if _owner_slots[slot] == m and _techniques[slot].source_file() == move:
			return slot
	return -1


func _has_moves(m: int, expected: Array[TechniqueData]) -> bool:
	var moves: Array[TechniqueData] = []
	for slot: int in mini(_owner_slots.size(), _techniques.size()):
		if _owner_slots[slot] == m:
			moves.append(_techniques[slot].source_file())
	return moves == expected


func _moves_text(m: int) -> String:
	var names: PackedStringArray = PackedStringArray()
	for slot: int in mini(_owner_slots.size(), _techniques.size()):
		if _owner_slots[slot] == m:
			names.append(_techniques[slot].display_name)
	return ", ".join(names) if not names.is_empty() else "nessuna"


func _names_of(expected: Array[TechniqueData]) -> String:
	var names: PackedStringArray = PackedStringArray()
	for move: TechniqueData in expected:
		names.append(move.display_name)
	return ", ".join(names)
