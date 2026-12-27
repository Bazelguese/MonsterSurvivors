extends CanvasLayer
## Scena di prova del passo M24 delle mosse: Natura e tentacoli
## (scenes/tests/test_moves_nature_tentacles.tscn). Le 5 mosse nuove (Thorn
## Volley, Fairy Ring, Honeypot coi dati; Grapple e Flytrap con un po' di
## codice; sono nella lista della lumaca) e le alterazioni di Forma, Finale e
## Scia accese in questo passo per le mosse di Natura e dei tentacoli (Spore
## Burst, Thorn Volley, Bramble Patch, Fairy Ring, Puffball, Flytrap,
## Honeypot, Tangle, Grapple). Niente squadra: la prova fa da squadra (il
## mostro che lancia è la lumaca, al posto 0, fermo accanto al domatore o
## spostato a mano). Niente al caso: nemici messi a mano, fermi (o liberi
## dove si prova che camminano o sono trascinati), gli altri tolti.
##
## 1. I dati: genere, gesto, stato, la riga della lista della lumaca
##    collegata al file, la descrizione; le alterazioni nel gioco di ognuna
##    delle 9 mosse di Natura e dei tentacoli.
## 2. Le mosse nuove fanno quello che dicono, con gli effetti a schermo della
##    libreria.
## 3. Ogni alterazione di Forma e Finale (e le proprie), presa sulla copia
##    della mossa come fa la squadra (MoveAlterationData.apply_to): cambia
##    quello che dice e niente altro.
## Le alterazioni di Scambio e Raffica (numeri) le prova test_alterations.
## Alla fine: "Natura e tentacoli: tutto come previsto (N controlli)." Con
## -- --quit-at-end si chiude da sola; -- --pose=N (1-14) lancia di continuo
## una mossa (vedi POSES) per guardarla.

const THORN_VOLLEY: TechniqueData = preload("res://data/moves/nature/thorn_volley.tres")
const FAIRY_RING: TechniqueData = preload("res://data/moves/nature/fairy_ring.tres")
const HONEYPOT: TechniqueData = preload("res://data/moves/nature/honeypot.tres")
const FLYTRAP: TechniqueData = preload("res://data/moves/nature/flytrap.tres")
const GRAPPLE: TechniqueData = preload("res://data/moves/body/grapple.tres")
const SPORE_BURST: TechniqueData = preload("res://data/moves/nature/spore_burst.tres")
const BRAMBLE_PATCH: TechniqueData = preload("res://data/moves/nature/bramble_patch.tres")
const PUFFBALL: TechniqueData = preload("res://data/moves/nature/puffball.tres")
const TANGLE: TechniqueData = preload("res://data/moves/body/tangle.tres")
const LUMACA: MonsterData = preload("res://data/monsters/lumaca_felce.tres")
## Il muro del passo M23: la barriera ferma i corpi dei nemici, anche quelli
## trascinati da Grapple o attirati da un'esca.
const RAMPART: TechniqueData = preload("res://data/moves/earth/rampart.tres")
const ALTERATIONS: MoveAlterationsConfig = preload("res://data/config/move_alterations.tres")
## Le mosse nuove: [mossa, gesto, genere, riga della lumaca (livello, o 0 =
## da obiettivo), stato che lascia in mano alla lumaca].
const NEW_MOVES: Array = [
	[THORN_VOLLEY, TechniqueData.Gesture.CONE, TechniqueData.MoveKind.ELEMENT, 6, TypeData.ElementState.NONE],
	[FAIRY_RING, TechniqueData.Gesture.LINGERING_AREA, TechniqueData.MoveKind.ELEMENT, 3, TypeData.ElementState.WEAKENED],
	[HONEYPOT, TechniqueData.Gesture.LURE, TechniqueData.MoveKind.ELEMENT, 9, TypeData.ElementState.WEAKENED],
	[GRAPPLE, TechniqueData.Gesture.PULL, TechniqueData.MoveKind.BODY, 12, TypeData.ElementState.WEAKENED],
	[FLYTRAP, TechniqueData.Gesture.TRAP, TechniqueData.MoveKind.ELEMENT, 0, TypeData.ElementState.NONE],
]
## Le mosse di Natura e dei tentacoli con le alterazioni accese in questo
## passo, e quali sono (quelle nel gioco di ognuna, scritte a mano da MOSSE.md).
const MOVES_IN_STEP: Array = [
	[SPORE_BURST, ["cone_shape", "cone_burst", "spore_burst_stronger"]],
	[THORN_VOLLEY, ["cone_shape", "cone_burst", "thorn_volley_burst"]],
	[BRAMBLE_PATCH, ["lingering_shape", "lingering_trade", "bramble_patch_shape"]],
	[FAIRY_RING, ["lingering_shape", "lingering_trade", "fairy_ring_finale"]],
	[PUFFBALL, ["trap_shape", "puffball_finale"]],
	[FLYTRAP, ["trap_shape", "trap_trade", "flytrap_shape"]],
	[HONEYPOT, ["lure_shape", "lure_finale", "honeypot_trade"]],
	[TANGLE, ["cone_shape", "cone_burst", "tangle_trade"]],
	[GRAPPLE, ["pull_finale", "pull_trade", "grapple_trade"]],
]
## Le pose: [mossa, alterazioni prese].
const POSES: Array = [
	[THORN_VOLLEY, []],
	[FAIRY_RING, []],
	[HONEYPOT, []],
	[GRAPPLE, []],
	[FLYTRAP, []],
	[THORN_VOLLEY, [&"cone_shape"]],
	[BRAMBLE_PATCH, [&"bramble_patch_shape"]],
	[BRAMBLE_PATCH, [&"lingering_shape"]],
	[FAIRY_RING, [&"fairy_ring_finale"]],
	[PUFFBALL, [&"trap_shape", &"puffball_finale"]],
	[FLYTRAP, [&"trap_shape", &"flytrap_shape"]],
	[HONEYPOT, [&"lure_shape", &"lure_finale"]],
	[GRAPPLE, [&"grapple_trade", &"pull_finale"]],
	[TANGLE, [&"cone_shape"]],
]
## Il mostro che lancia sta qui rispetto al domatore e mira verso destra.
const CASTER_OFFSET: Vector2 = Vector2(-3.0, 3.0)
const AIM: Vector2 = Vector2.RIGHT
## Il centro mirato dei colpi su un cerchio, rispetto al mostro.
const CIRCLE_AT: Vector2 = Vector2(7.0, 0.0)
const ENEMY_HP: float = 1000.0
const DAMAGE_TOLERANCE: float = 0.001
const SIZE_TOLERANCE: float = 0.001
const FIND_TOLERANCE: float = 0.05
const SECONDS_TOLERANCE: float = 0.05
## Quanto vicino deve arrivare chi è trascinato (oltre la distanza a cui si ferma).
const DRAG_TOLERANCE: float = 0.35
## Secondi di gioco da aspettare.
const WAIT_SHORT: float = 0.15
const WAIT_TICKS: float = 1.0
## Le aree e le trappole che durano tanto, nelle prove del loro Finale, durano
## invece questo (si accorcia la copia della mossa: il Finale è lo stesso).
const SHORT_DURATION: float = 1.5
const POSE_EVERY: float = 3.5
const CLEAR_RADIUS: float = 200.0
const KILL_DAMAGE: float = 1.0e9

@export var horde: Horde
@export var combat: CombatSystem
@export var attack_effects: AttackEffects
@export var volume_effects: VolumeEffects
@export var tamer: Tamer

var _checks: int = 0
var _failures: PackedStringArray = PackedStringArray()
var _quit_at_end: bool = false
var _pose: int = 0
var _label: Label
var _marker: MeshInstance3D
var _game_time: float = 0.0
## Dov'è il mostro che lancia, rispetto al posto solito (le prove che lo spostano).
var _caster_shift: Vector2 = Vector2.ZERO

var _capturing: bool = false
var _areas: Array = []  # [forma, a, b, misura, colpo, secondi di gioco]
var _grounds: Array = []  # [forma, a, b, misura, secondi, variante]
var _shown: Array = []  # [forma, a, b, misura, variante]
var _volumes: Array[VfxVolume] = []
var _placed: Array = []  # [centro, raggio, secondi]
var _grown: Array = []  # [id, a, livello]


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--quit-at-end":
			_quit_at_end = true
		elif arg.begins_with("--pose="):
			_pose = clampi(arg.trim_prefix("--pose=").to_int(), 0, POSES.size())
	combat.area_damage_requested.connect(_on_area)
	combat.ground_area_started.connect(_on_ground)
	combat.hit_area_shown.connect(_on_shown)
	combat.trap_placed.connect(_on_trap_placed)
	combat.bramble_grown.connect(_on_bramble_grown)
	attack_effects.volume_requested.connect(_on_volume)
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
	_make_marker()
	if _pose > 0:
		_run_pose(_pose - 1)
	else:
		_run()


func _process(delta: float) -> void:
	_game_time += delta
	var at: Vector2 = _caster()
	if _marker != null:
		_marker.global_position = Vector3(at.x, 0.3, at.y)
	# Il combattimento sa dov'è il mostro (le aree e i rovi che lo seguono,
	# Grapple che trascina verso di lui).
	combat.on_monster_positions_changed(PackedVector2Array([at]))


# --- Le prove -------------------------------------------------------------------

func _run() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	# Il mostro al posto 0 è la lumaca (i rovi che crescono, i tentacoli di Natura).
	var live: TechniqueData = _live(THORN_VOLLEY)
	combat.on_techniques_ready([live] as Array[TechniqueData], [LUMACA] as Array[MonsterData], PackedInt32Array([0]))
	_check_data()
	_label.text = "Mosse nuove"
	await _test_thorn_volley()
	await _test_fairy_ring()
	await _test_honeypot()
	await _test_grapple()
	await _test_flytrap()
	_label.text = "Alterazioni"
	await _test_cone_ring(SPORE_BURST)
	await _test_cone_ring(TANGLE)
	await _test_thorn_ring()
	await _test_thorn_burst()
	await _test_bramble_walk()
	await _test_bramble_longer()
	await _test_bramble_ring()
	await _test_brambles_follow()
	await _test_fairy_follows()
	await _test_fairy_finale()
	await _test_trap_triangles(PUFFBALL)
	await _test_trap_triangles(FLYTRAP)
	await _test_puffball_respawn()
	await _test_flytrap_all()
	await _test_flytrap_grows()
	await _test_two_lures()
	await _test_lure_finale()
	await _test_honeypot_trade()
	await _test_grapple_finale()
	await _test_grapple_trade()
	await _test_barrier_stops()
	_finish()


# 1. I dati delle mosse nuove e le alterazioni del passo.
func _check_data() -> void:
	for row: Array in NEW_MOVES:
		var move: TechniqueData = row[0]
		var tag: String = move.display_name
		var element: TypeData = move.element_in(LUMACA, 0)
		var folder_ok: bool = move.resource_path.get_base_dir().ends_with("/body" if row[2] == TechniqueData.MoveKind.BODY else "/nature")
		var gesture_ok: bool = move.gesture == row[1] and (row[2] == TechniqueData.MoveKind.BODY or move.type.gestures.has(move.gesture))
		_check(tag, "genere e gesto giusti (%s), nella cartella giusta; in mano alla lumaca è di Natura" % TechniqueData.Gesture.keys()[row[1]], move.move_kind == row[2] and gesture_ok and folder_ok and element != null and element.display_name == "Natura", "genere %d, gesto %d" % [move.move_kind, move.gesture])
		var state: TypeData.ElementState = element.element_state if move.leaves_element_state else TypeData.ElementState.NONE
		var said: String = "lascia l'indebolito (lo stato della Natura)" if row[4] != TypeData.ElementState.NONE else "non indebolisce: lascia il segno e basta"
		_check(tag, said, state == row[4] and move.leaves_mark, "")
		var entry: MoveEntry = _lumaca_row(move.display_name)
		var where: String = ("livello %d" % row[3]) if row[3] > 0 else "obiettivo \"rovi al massimo\""
		var row_ok: bool = entry != null and entry.move == move
		if row[3] > 0:
			row_ok = row_ok and entry.level == row[3]
		else:
			row_ok = row_ok and entry.goal == MoveEntry.Goal.BRAMBLES_MAXED and MovesSystem.COUNTED_GOALS.has(entry.goal)
		_check(tag, "la riga della lumaca (%s) è collegata al file" % where, row_ok, "")
		_check(tag, "la descrizione si scrive: \"%s\"" % TechniqueInfo.describe(move), TechniqueInfo.describe(move) != "", "")
	for row: Array in MOVES_IN_STEP:
		var move: TechniqueData = row[0]
		var names: PackedStringArray = PackedStringArray()
		for alteration: MoveAlterationData in _rules().alteration_options_for(move, {}):
			names.append(String(alteration.id))
		_check(move.display_name, "le sue alterazioni nel gioco (%s)" % ", ".join(names), names == PackedStringArray(row[1]), "attese %s" % ", ".join(PackedStringArray(row[1])))
	# Le Forme dei gesti accese qui restano spente per le mosse degli altri gruppi.
	var others: PackedStringArray = PackedStringArray()
	# (Dal passo M28 Miasma ha la Forma del cono, e Caltrops quella della
	# trappola dal passo M27: le provano copie delle mosse di questo passo che non
	# le accendono per sé, cioè senza gesture_alterations_ready.)
	for row: Array in MOVES_IN_STEP:
		var move: TechniqueData = (row[0] as TechniqueData).duplicate() as TechniqueData
		move.gesture_alterations_ready = PackedInt32Array()
		for alteration: MoveAlterationData in ALTERATIONS.of_gesture(move.gesture):
			if alteration.family != MoveAlterationData.Family.TRADE and alteration.family != MoveAlterationData.Family.BURST and ALTERATIONS.is_in_game(alteration, move):
				others.append("%s: %s" % [move.display_name, alteration.id])
	_check("dati", "la Forma della trappola, del cono e delle altre non si accendono da sole (le %d mosse del passo, copiate senza gesture_alterations_ready, non ne hanno)" % MOVES_IN_STEP.size(), others.is_empty(), ", ".join(others))


# Le regole dei potenziamenti, come le legge la squadra.
func _rules() -> MoveUpgradesConfig:
	return load("res://data/config/move_upgrades.tres") as MoveUpgradesConfig


# Thorn Volley: una raffica di spine nel cono; ogni spina prende il primo
# nemico che incontra (non trapassa, non spinge).
func _test_thorn_volley() -> void:
	var tag: String = "Thorn Volley"
	var live: TechniqueData = _live(THORN_VOLLEY)
	await _clear_field()
	var origin: Vector2 = _caster()
	var front: Vector2 = origin + AIM * live.attack_range * 0.65
	var behind: Vector2 = origin + AIM * live.attack_range * 0.9
	var aside: Vector2 = origin + AIM.rotated(deg_to_rad(live.angle_degrees)) * live.attack_range * 0.6
	_place(front, ENEMY_HP)
	_place(behind, ENEMY_HP)
	_place(aside, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(live, origin)
	_capturing = false
	var spines: Array = _spines(live)
	var spread_ok: bool = spines.size() == live.hits
	for k: int in spines.size():
		var turn: float = lerpf(-live.angle_degrees * 0.5, live.angle_degrees * 0.5, float(k) / (live.hits - 1))
		var end: Vector2 = origin + AIM.rotated(deg_to_rad(turn)) * live.attack_range
		spread_ok = spread_ok and (spines[k][1] as Vector2).distance_to(origin) <= SIZE_TOLERANCE and (spines[k][2] as Vector2).distance_to(end) <= SIZE_TOLERANCE
	_check(tag, "%d spine sparse su tutto il cono (%s°), lunghe %s" % [live.hits, _num(live.angle_degrees), _num(live.attack_range)], spread_ok, str(spines.size()))
	var i: int = _find(front)
	_check(tag, "chi è davanti prende una spina (%s di danno), non indebolito, e non è spinto" % _num(live.damage), i != -1 and absf(ENEMY_HP - horde._hp[i] - live.damage) <= DAMAGE_TOLERANCE and horde._status[i] & Horde.STATUS_WEAKENED == 0 and horde._knock[i] == Vector2.ZERO, "vita persa %s" % (_num(ENEMY_HP - horde._hp[i]) if i != -1 else "?"))
	_check(tag, "chi è dietro di lui non è preso (la spina non trapassa); chi è fuori dal cono neanche", is_equal_approx(_hp_at(behind), ENEMY_HP) and is_equal_approx(_hp_at(aside), ENEMY_HP), "")
	var hits: Array = _technique_areas(live)
	_check(tag, "solo la prima spina fa reagire", hits.filter(func(h: Array) -> bool: return (h[4] as AttackInfo).can_react).size() <= 1, "")
	_check_volumes(tag, [attack_effects.config.beam_volume])


# Fairy Ring: un cerchio di funghi che dura a lungo, poco danno, indebolisce
# chi ci entra (più a lungo dello stato normale della Natura).
func _test_fairy_ring() -> void:
	var tag: String = "Fairy Ring"
	var live: TechniqueData = _live(FAIRY_RING)
	await _clear_field()
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	var inside: Vector2 = center + Vector2(0.0, live.radius * 0.6)
	var outside: Vector2 = center + Vector2(live.radius + 1.0, 0.0)
	_place(inside, ENEMY_HP)
	_place(outside, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(live, origin)
	var hits: Array = _technique_areas(live)
	_check(tag, "al lancio un cerchio di raggio %s nel punto mirato, %s di danno, fa reagire" % [_num(live.radius), _num(live.damage)], hits.size() == 1 and (hits[0][1] as Vector2).distance_to(center) <= SIZE_TOLERANCE and absf(hits[0][3] - live.radius) <= SIZE_TOLERANCE and is_equal_approx((hits[0][4] as AttackInfo).damage, live.damage) and (hits[0][4] as AttackInfo).can_react, str(hits.size()))
	_check(tag, "resta a terra %s s (la nebbia delle spore)" % _num(live.duration), _grounds.size() == 1 and is_equal_approx(_grounds[0][4], live.duration) and _grounds[0][5] == TechniqueData.Vfx.CRACKS, str(_grounds))
	await _wait(WAIT_TICKS)
	_capturing = false
	var i: int = _find(inside)
	var lost: float = ENEMY_HP - horde._hp[i] if i != -1 else 0.0
	var expected: float = live.damage + live.damage_per_second * WAIT_TICKS
	_check(tag, "chi è dentro: il lancio e poi %s al secondo (%s in %s s)" % [_num(live.damage_per_second), _num(lost), _num(WAIT_TICKS)], lost >= expected - live.damage_per_second * 0.5 and lost <= expected + live.damage_per_second * 0.5, "atteso circa %s" % _num(expected))
	_check(tag, "ed è indebolito del %d%% finché ci sta" % roundi(live.weaken_fraction * 100.0), i != -1 and is_equal_approx(horde._weaken_factor[i], 1.0 - live.weaken_fraction) and horde._status[i] & Horde.STATUS_WEAKENED != 0, "")
	_check(tag, "chi è fuori: niente", is_equal_approx(_hp_at(outside), ENEMY_HP), "")
	horde._pos[i] = outside + Vector2(3.0, 0.0)
	await _wait(TechniqueData.INSIDE_SECONDS + WAIT_SHORT)
	_check(tag, "appena esce torna forte", horde._status[i] & Horde.STATUS_WEAKENED == 0, "")
	_check(tag, "un altro cerchio dello stesso mostro toglie il primo", combat._burns.size() == 1, "")
	var ended: Array = []
	var note: Callable = func(at: Vector2) -> void: ended.append(at)
	combat.ground_area_ended.connect(note)
	combat.on_technique_launched(0, live, origin, center + Vector2(4.0, 0.0), center + Vector2(4.0, 0.0))
	combat.ground_area_ended.disconnect(note)
	_check(tag, "ne resta uno, dove l'ha messo adesso (e chi lo disegna lo sa)", combat._burns.size() == 1 and (combat._burns[0][0] as Vector2).x > center.x + 3.0 and ended == [center], str(combat._burns.size()))
	_check_volumes(tag, [_library_volume(FAIRY_RING.vfx_sheet)])


# Honeypot: un fiore dove si mira che per qualche secondo attira i nemici
# entro il suo raggio (ci camminano sopra); quelli fuori vanno dal domatore.
func _test_honeypot() -> void:
	var tag: String = "Honeypot"
	var live: TechniqueData = _live(HONEYPOT)
	live.duration = SHORT_DURATION
	await _clear_field()
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	var inside: Vector2 = center + Vector2(0.0, live.radius * 0.7)
	var outside: Vector2 = center + Vector2(live.radius + 1.5, 0.0)
	var a: int = _place(inside, ENEMY_HP)
	var b: int = _place(outside, ENEMY_HP)
	horde._pin_left[a] = 0.0
	horde._pin_left[b] = 0.0
	_begin_capture()
	_launch(live, origin)
	_check(tag, "un'esca nel punto mirato, che attira entro %s (anche l'orda lo sa)" % _num(live.radius), combat._trap_lure_centers.size() == 1 and combat._trap_lure_centers[0].distance_to(center) <= SIZE_TOLERANCE and is_equal_approx(combat._trap_lure_radii[0], live.radius) and horde._trap_lure_centers == combat._trap_lure_centers, str(combat._trap_lure_centers))
	var tamer_at: Vector2 = _tamer()
	var before_in: float = inside.distance_to(center)
	var before_out: float = outside.distance_to(tamer_at)
	await _wait(WAIT_TICKS)
	var now_in: Vector2 = horde._pos[a]
	var now_out: Vector2 = horde._pos[b]
	_check(tag, "chi è dentro va verso il fiore (da %s a %s), non verso il domatore" % [_num(before_in), _num(now_in.distance_to(center))], now_in.distance_to(center) < before_in - 0.5 and absf(now_in.x - center.x) <= 0.1, "")
	_check(tag, "chi è fuori va verso il domatore (da %s a %s)" % [_num(before_out), _num(now_out.distance_to(tamer_at))], now_out.distance_to(tamer_at) < before_out - 0.5, "")
	_check(tag, "nessun danno", is_equal_approx(horde._hp[a], ENEMY_HP) and is_equal_approx(horde._hp[b], ENEMY_HP), "%s, %s" % [_num(horde._hp[a]), _num(horde._hp[b])])
	await _wait(live.duration - WAIT_TICKS + WAIT_SHORT)
	_capturing = false
	_check(tag, "finiti i %s s l'esca sparisce (anche per l'orda); senza il Finale niente altro" % _num(live.duration), combat._lures.is_empty() and combat._trap_lure_centers.is_empty() and horde._trap_lure_centers.is_empty() and _technique_areas(live).is_empty(), "")
	_check_volumes(tag, [attack_effects.config.lure_volume])


# Grapple: i tentacoli afferrano il nemico più vicino al centro mirato e lo
# trascinano verso il mostro, fino a poco da lui.
func _test_grapple() -> void:
	var tag: String = "Grapple"
	var live: TechniqueData = _live(GRAPPLE)
	await _clear_field()
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	var near: Vector2 = center + Vector2(0.5, 0.0)
	var other: Vector2 = center + Vector2(0.0, 1.2)
	var a: int = _place(near, ENEMY_HP)
	var b: int = _place(other, ENEMY_HP)
	_free_still(a)
	_free_still(b)
	await get_tree().process_frame
	_begin_capture()
	_launch(live, origin)
	var hits: Array = _technique_areas(live)
	_check(tag, "afferra il più vicino al centro mirato: %s di danno, indebolito; l'altro no" % _num(live.damage), hits.size() == 1 and (hits[0][1] as Vector2).distance_to(near) <= SIZE_TOLERANCE and (hits[0][4] as AttackInfo).can_react and absf(ENEMY_HP - horde._hp[a] - live.damage) <= DAMAGE_TOLERANCE and horde._status[a] & Horde.STATUS_WEAKENED != 0 and is_equal_approx(horde._hp[b], ENEMY_HP), str(hits.size()))
	_check(tag, "si vede il tentacolo dal mostro a lui", _shown.size() == 1 and _shown[0][0] == TechniqueData.Shape.LINE and (_shown[0][1] as Vector2).distance_to(origin) <= SIZE_TOLERANCE and (_shown[0][2] as Vector2).distance_to(near) <= SIZE_TOLERANCE, str(_shown))
	await _wait(live.duration * 0.25)
	var halfway: float = horde._pos[a].distance_to(origin)
	_check(tag, "lo trascina verso il mostro (a %s s è a %s, era a %s)" % [_num(live.duration * 0.25), _num(halfway), _num(near.distance_to(origin))], halfway < near.distance_to(origin) - 1.0, "")
	await _wait(live.duration * 0.75 + WAIT_SHORT)
	_capturing = false
	var final: float = horde._pos[a].distance_to(origin)
	_check(tag, "alla fine è a %s dal mostro (si ferma a %s)" % [_num(final), _num(live.grab_stop)], final <= live.grab_stop + DRAG_TOLERANCE and final >= live.grab_stop - DRAG_TOLERANCE, "")
	_check(tag, "l'altro resta dov'era; nessun altro colpo dopo l'afferrata (il trascinamento non fa danno)", horde._pos[b].distance_to(other) <= SIZE_TOLERANCE and absf(ENEMY_HP - horde._hp[a] - live.damage) <= DAMAGE_TOLERANCE and combat._grabs.is_empty(), "")
	_check_volumes(tag, [_library_volume(GRAPPLE.vfx_sheet)])


# Flytrap: si chiude sul primo nemico che la tocca (tanto danno, stordito),
# resta chiusa un po' e poi si riapre per il prossimo.
func _test_flytrap() -> void:
	var tag: String = "Flytrap"
	var live: TechniqueData = _live(FLYTRAP)
	await _clear_field()
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	_begin_capture()
	_launch(live, origin)
	await _wait(WAIT_SHORT)
	_check(tag, "resta a terra nel punto mirato (raggio %s) finché nessuno la tocca" % _num(live.radius), combat._traps.size() == 1 and (combat._traps[0][0] as Vector2).distance_to(center) <= SIZE_TOLERANCE and _placed.size() == 1 and is_equal_approx(_placed[0][1], live.radius), str(combat._traps.size()))
	# Il primo nemico che la tocca ha poca vita: lo mangia.
	var first: Vector2 = center + Vector2(0.2, 0.0)
	_place(first, live.damage * 0.5)
	var b_at: Vector2 = center + Vector2(-0.3, 0.2)
	await _wait(WAIT_SHORT)
	_check(tag, "il primo che la tocca prende %s di danno (qui lo mangia); la pianta resta, chiusa" % _num(live.damage), _find(first) == -1 and combat._traps.size() == 1 and (combat._traps[0][6] as float) > 0.0, "")
	var big: int = _place(b_at, ENEMY_HP)
	await _wait(live.reopen_seconds * 0.5)
	_check(tag, "chiusa, non prende il prossimo (%s s dopo)" % _num(live.reopen_seconds * 0.5), is_equal_approx(horde._hp[big], ENEMY_HP), "")
	await _wait(live.reopen_seconds * 0.5 + WAIT_SHORT)
	_capturing = false
	_check(tag, "dopo %s s si riapre e prende il prossimo: %s di danno, chiuso lì %s s, finché si riapre" % [_num(live.reopen_seconds), _num(live.damage), _num(live.reopen_seconds)], absf(ENEMY_HP - horde._hp[big] - live.damage) <= DAMAGE_TOLERANCE and horde._status[big] & Horde.STATUS_STUN != 0 and horde._stun_left[big] <= live.reopen_seconds and horde._stun_left[big] > live.reopen_seconds - WAIT_SHORT * 3.0, "stordito %s" % _num(horde._stun_left[big]))
	_check(tag, "non lascia lo stato della Natura (è una mossa di controllo)", horde._status[big] & Horde.STATUS_WEAKENED == 0, "")
	_check_volumes(tag, [_library_volume(FLYTRAP.vfx_sheet)])


# --- 3. Le alterazioni ------------------------------------------------------

# La Forma del cono (Spore Burst, Tangle): diventa un cerchio attorno al
# mostro, più corto. Prende chi è dietro, non più chi era in fondo al cono.
func _test_cone_ring(move: TechniqueData) -> void:
	var tag: String = "%s, cerchio attorno a sé" % move.display_name
	var ring: TechniqueData = _live(move, [&"cone_shape"])
	var origin: Vector2 = _caster()
	var behind: Vector2 = origin - AIM * move.attack_range * 0.4
	var front: Vector2 = origin + AIM * move.attack_range * 0.9
	await _clear_field()
	_place(behind, ENEMY_HP)
	_place(front, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(ring, origin)
	_capturing = false
	var hits: Array = _technique_areas(ring)
	_check(tag, "un cerchio attorno al mostro di raggio %s (0,6 volte la gittata), stesso danno" % _num(move.attack_range * 0.6), hits.size() == 1 and hits[0][0] == TechniqueData.Shape.CIRCLE and (hits[0][1] as Vector2).distance_to(origin) <= SIZE_TOLERANCE and absf(hits[0][3] - move.attack_range * 0.6) <= SIZE_TOLERANCE and is_equal_approx((hits[0][4] as AttackInfo).damage, move.damage), str(hits.size()))
	var i: int = _find(behind)
	var effect_ok: bool = i != -1 and absf(ENEMY_HP - horde._hp[i] - move.damage) <= DAMAGE_TOLERANCE
	if move.stun_seconds > 0.0:
		effect_ok = effect_ok and horde._status[i] & Horde.STATUS_STUN != 0
	else:
		effect_ok = effect_ok and horde._status[i] & Horde.STATUS_WEAKENED != 0
	_check(tag, "prende chi è dietro (%s), non più chi era in fondo al cono" % ("stordito" if move.stun_seconds > 0.0 else "indebolito"), effect_ok and is_equal_approx(_hp_at(front), ENEMY_HP), "")


# Thorn Volley con la Forma del cono: le spine partono tutto attorno al
# mostro, lunghe 0,6 volte la gittata, a distanze uguali.
func _test_thorn_ring() -> void:
	var tag: String = "Thorn Volley, spine attorno a sé"
	var ring: TechniqueData = _live(THORN_VOLLEY, [&"cone_shape"])
	var origin: Vector2 = _caster()
	var length: float = THORN_VOLLEY.attack_range * 0.6
	var step: float = TAU / THORN_VOLLEY.hits
	var right: Vector2 = origin + AIM * length * 0.7
	var back: Vector2 = origin + AIM.rotated(step * 3.0) * length * 0.7
	var far: Vector2 = origin + AIM * THORN_VOLLEY.attack_range * 0.9
	await _clear_field()
	_place(right, ENEMY_HP)
	_place(back, ENEMY_HP)
	_place(far, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(ring, origin)
	_capturing = false
	var spines: Array = _spines(ring)
	var around: bool = spines.size() == THORN_VOLLEY.hits
	var angles: Array = []
	for spine: Array in spines:
		var reach: Vector2 = (spine[2] as Vector2) - origin
		around = around and (spine[1] as Vector2).distance_to(origin) <= SIZE_TOLERANCE and absf(reach.length() - length) <= SIZE_TOLERANCE
		angles.append(fposmod(reach.angle(), TAU))
	angles.sort()
	for k: int in angles.size():
		var next: float = angles[(k + 1) % angles.size()] + (TAU if k == angles.size() - 1 else 0.0)
		around = around and absf(next - angles[k] - step) <= 0.01
	_check(tag, "%d spine tutto attorno, a %s° l'una dall'altra, lunghe %s" % [THORN_VOLLEY.hits, _num(rad_to_deg(step)), _num(length)], around, str(spines.size()))
	_check(tag, "prende chi è davanti e chi è dietro (una spina ciascuno, %s); non più chi era in fondo al cono" % _num(THORN_VOLLEY.damage), absf(ENEMY_HP - _hp_at(right) - THORN_VOLLEY.damage) <= DAMAGE_TOLERANCE and absf(ENEMY_HP - _hp_at(back) - THORN_VOLLEY.damage) <= DAMAGE_TOLERANCE and is_equal_approx(_hp_at(far), ENEMY_HP), "%s, %s" % [_num(ENEMY_HP - _hp_at(right)), _num(ENEMY_HP - _hp_at(back))])


# Thorn Volley con la sua Raffica: più spine per ogni altra tecnica della
# raffica. Qui come la squadra la lancia con altre due nella raffica.
func _test_thorn_burst() -> void:
	var tag: String = "Thorn Volley, più spine in raffica"
	var burst: MoveAlterationData = _rules().alteration_of(THORN_VOLLEY, &"thorn_volley_burst")
	var live: TechniqueData = _live(THORN_VOLLEY)
	burst.apply_to(live, 2)
	await _clear_field()
	_begin_capture()
	_launch(live, _caster())
	_capturing = false
	_check(tag, "con altre due nella raffica: %d spine (2 in più per ognuna), stesso danno ognuna" % (THORN_VOLLEY.hits + 4), _spines(live).size() == THORN_VOLLEY.hits + 4 and is_equal_approx(live.damage, THORN_VOLLEY.damage) and burst.burst == MoveAlterationData.Burst.PER_OTHER, str(_spines(live).size()))


# Fa andare il nemico i a velocity unità al secondo per tanti secondi di gioco.
func _walk(i: int, velocity: Vector2, seconds: float) -> void:
	_free_still(i)
	var until: float = _game_time + seconds
	var last: float = _game_time
	while _game_time < until:
		await get_tree().process_frame
		horde._pos[i] += velocity * (_game_time - last)
		last = _game_time


# Bramble Patch: chi ci sta fermo non si fa niente, chi cammina paga la strada.
func _test_bramble_walk() -> void:
	var tag: String = "Bramble Patch"
	var live: TechniqueData = _live(BRAMBLE_PATCH)
	var origin: Vector2 = _caster()
	await _clear_field()
	var still: Vector2 = origin + Vector2(0.0, 1.0)
	var start: Vector2 = origin + Vector2(-2.0, -1.0)
	_place(still, ENEMY_HP)
	var walker: int = _place(start, ENEMY_HP)
	_launch(live, origin)
	_check(tag, "al lancio nessun danno, solo il segno", is_equal_approx(_hp_at(still), ENEMY_HP) and horde._mark[_find(still)] != 0 and horde._status[_find(still)] == 0, "")
	await _walk(walker, Vector2(2.0, 0.0), 2.0)
	var road: float = horde._pos[walker].distance_to(start)
	var lost: float = ENEMY_HP - horde._hp[walker]
	var each: float = lost / maxf(road, 0.01)
	_check(tag, "chi fa %s unità di strada perde %s (%s per unità; ne scrive una alla volta)" % [_num(road), _num(lost), _num(each)], each > live.damage_per_second * 0.6 and each < live.damage_per_second * 1.6, "")
	_check(tag, "chi sta fermo non si fa niente", is_equal_approx(_hp_at(still), ENEMY_HP), "")
	horde._pin_left[walker] = INF


# Bramble Patch: ogni altra mossa di Natura li fa durare di più, fino a un massimo.
func _test_bramble_longer() -> void:
	var tag: String = "Bramble Patch"
	var live: TechniqueData = _live(BRAMBLE_PATCH)
	var spores: TechniqueData = _live(SPORE_BURST)
	var origin: Vector2 = _caster()
	await _clear_field()
	_launch(live, origin)
	var before: float = combat._brambles[0].burn[4]
	_launch(spores, origin)
	_check(tag, "una mossa di Natura li fa durare %s s in più" % _num(live.longer_with_element), is_equal_approx(combat._brambles[0].burn[4] as float, before + live.longer_with_element), "")
	for k: int in 6:
		_launch(spores, origin)
	_check(tag, "al massimo %s s in più" % _num(live.longer_max), is_equal_approx(combat._brambles[0].burn[4] as float, before + live.longer_max), "")
	_launch(live, origin)
	_check(tag, "un'altra Bramble Patch no", is_equal_approx(combat._brambles[0].burn[4] as float, before + live.longer_max), "")
	# Thorn Volley conta le cose sul campo.
	await _clear_field()
	var volley: TechniqueData = _live(THORN_VOLLEY)
	_launch(live, origin)
	_launch(_live(PUFFBALL), origin)
	_begin_capture()
	_launch(volley, origin)
	_capturing = false
	_check("Thorn Volley", "coi rovi e tre funghi sul campo parte con 4 spine in più (%d)" % _spines(volley).size(), _spines(volley).size() == volley.hits + 4, "")
	combat.on_summons_changed(20)
	_begin_capture()
	_launch(volley, origin)
	_capturing = false
	combat.on_summons_changed(0)
	_check("Thorn Volley", "con tantissime cose al massimo %d in più" % volley.extra_max, _spines(volley).size() == volley.hits + volley.extra_max, str(_spines(volley).size()))


# Bramble Patch con la sua Forma: un anello vuoto al centro, largo il doppio.
# Chi è nel buco non è preso né punto; a terra i rovi stanno in fila
# sull'anello (crescono come gli altri della lumaca).
func _test_bramble_ring() -> void:
	var tag: String = "Bramble Patch, anello"
	var ring: TechniqueData = _live(BRAMBLE_PATCH, [&"bramble_patch_shape"])
	var origin: Vector2 = _caster()
	var outer: float = BRAMBLE_PATCH.radius * 2.0
	var hole: float = outer * ring.ring_hole
	var in_hole: Vector2 = origin + Vector2(0.0, hole * 0.4)
	var on_ring: Vector2 = origin + Vector2((outer + hole) * 0.5, 0.0)
	var outside: Vector2 = origin + Vector2(0.0, -(outer + 1.0))
	await _clear_field()
	_place(in_hole, ENEMY_HP)
	_place(on_ring, ENEMY_HP)
	_place(outside, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(ring, origin)
	var hits: Array = _technique_areas(ring)
	_check(tag, "al lancio un cerchio di raggio %s (il doppio) col buco di %s, niente danno: solo il segno" % [_num(outer), _num(hole)], hits.size() == 1 and absf(hits[0][3] - outer) <= SIZE_TOLERANCE and is_equal_approx((hits[0][4] as AttackInfo).inner_radius, hole) and is_equal_approx((hits[0][4] as AttackInfo).damage, BRAMBLE_PATCH.damage), str(hits.size()))
	var pieces: int = combat._brambles.size()
	var ok: bool = pieces >= 3
	var group: int = combat._brambles[0].group if pieces > 0 else -1
	for bramble: CombatSystem.Bramble in combat._brambles:
		var at: Vector2 = bramble.burn[0]
		ok = ok and bramble.group == group and absf(at.distance_to(origin) - (outer + hole) * 0.5) <= SIZE_TOLERANCE and absf(bramble.base_size - (outer - hole) * 0.5) <= SIZE_TOLERANCE
	for k: int in pieces:
		var p: Vector2 = combat._brambles[k].burn[0]
		var q: Vector2 = combat._brambles[(k + 1) % pieces].burn[0]
		ok = ok and p.distance_to(q) >= (outer - hole) - SIZE_TOLERANCE
	_check(tag, "a terra %d rovi in fila sull'anello (larghi %s), che si toccano senza sovrapporsi, un gruppo solo" % [pieces, _num(outer - hole)], ok, "")
	await _wait(WAIT_TICKS)
	_capturing = false
	_check(tag, "chi è sull'anello fermo non si fa niente, ed è segnato; chi è nel buco e chi è fuori mai", is_equal_approx(_hp_at(on_ring), ENEMY_HP) and horde._mark[_find(on_ring)] != 0 and horde._mark[_find(in_hole)] == 0 and is_equal_approx(_hp_at(in_hole), ENEMY_HP) and is_equal_approx(_hp_at(outside), ENEMY_HP), "%s, %s" % [_num(ENEMY_HP - _hp_at(on_ring)), _num(ENEMY_HP - _hp_at(in_hole))])


# Bramble Patch con la Forma dell'area che resta: i rovi della lumaca la
# seguono (e si rifanno vedere dove sono).
func _test_brambles_follow() -> void:
	var tag: String = "Bramble Patch, segue la lumaca"
	var plain: TechniqueData = _live(BRAMBLE_PATCH)
	var follow: TechniqueData = _live(BRAMBLE_PATCH, [&"lingering_shape"])
	var origin: Vector2 = _caster()
	var shift: Vector2 = Vector2(0.0, BRAMBLE_PATCH.radius * 3.0)
	await _clear_field()
	_launch(plain, origin)
	await _wait(WAIT_SHORT)
	_caster_shift = shift
	await _wait(WAIT_SHORT)
	_check(tag, "senza: il rovo resta dov'è nato", combat._brambles.size() == 1 and (combat._brambles[0].burn[0] as Vector2).distance_to(origin) <= SIZE_TOLERANCE, "")
	_caster_shift = Vector2.ZERO
	await _clear_field()
	_place(origin + shift, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(follow, origin)
	await _wait(WAIT_SHORT)
	_caster_shift = shift
	await _wait(WAIT_SHORT)
	var walker: int = _find(origin + shift)
	await _walk(walker, Vector2(2.0, 0.0), 1.0)
	_capturing = false
	_check(tag, "con: spostata la lumaca, il rovo va con lei", combat._brambles.size() == 1 and (combat._brambles[0].burn[0] as Vector2).distance_to(origin + shift) <= SIZE_TOLERANCE, "")
	_check(tag, "chi cammina dove è arrivato è punto", horde._hp[walker] < ENEMY_HP, "")
	_check(tag, "chi lo disegna lo sa (il rovo si rifà vedere nel posto nuovo, allo stesso gradino o più su)", not _grown.is_empty() and (_grown[_grown.size() - 1][1] as Vector2).distance_to(origin + shift) <= SIZE_TOLERANCE, str(_grown.size()))
	_caster_shift = Vector2.ZERO


# Fairy Ring con la Forma dell'area che resta: segue il mostro.
func _test_fairy_follows() -> void:
	var tag: String = "Fairy Ring, segue il mostro"
	var follow: TechniqueData = _live(FAIRY_RING, [&"lingering_shape"])
	follow.duration = SHORT_DURATION
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	var shift: Vector2 = Vector2(0.0, FAIRY_RING.radius * 3.0)
	await _clear_field()
	_place(center + shift, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(follow, origin)
	await _wait(WAIT_SHORT)
	_caster_shift = shift
	await _wait(WAIT_SHORT)
	var mark: int = _areas.size()
	await _wait(WAIT_TICKS * 0.5)
	_capturing = false
	var late: Array = _areas.slice(mark).filter(func(h: Array) -> bool: return (h[4] as AttackInfo).technique == follow)
	_check(tag, "spostato il mostro, il cerchio va con lui: gli scatti dopo (%d) sono tutti nel posto nuovo" % late.size(), late.size() >= 1 and late.all(func(h: Array) -> bool: return (h[1] as Vector2).distance_to(center + shift) <= SIZE_TOLERANCE), "")
	_check(tag, "chi è dove è arrivato è indebolito", horde._status[_find(center + shift)] & Horde.STATUS_WEAKENED != 0, "")
	_caster_shift = Vector2.ZERO


# Fairy Ring col suo Finale: quando sparisce lascia tre vesce, che scoppiano
# in spore (il colpo di lancio, indebolisce) quando un nemico le calpesta.
func _test_fairy_finale() -> void:
	var tag: String = "Fairy Ring, lascia tre vesce"
	var plain: TechniqueData = _live(FAIRY_RING)
	plain.duration = SHORT_DURATION
	var finale: TechniqueData = _live(FAIRY_RING, [&"fairy_ring_finale"])
	finale.duration = SHORT_DURATION
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	await _clear_field()
	_launch(plain, origin)
	await _wait(plain.duration + WAIT_SHORT)
	_check(tag, "senza: quando sparisce niente", combat._traps.is_empty(), str(combat._traps.size()))
	await _clear_field()
	_begin_capture()
	_launch(finale, origin)
	await _wait(finale.duration + WAIT_SHORT)
	var spots: PackedVector2Array = PackedVector2Array()
	for k: int in finale.finale_traps:
		spots.append(center + Vector2.from_angle(CombatSystem.GOLDEN_ANGLE * k) * finale.radius * CombatSystem.EMBER_SPREAD * sqrt((k + 0.5) / finale.finale_traps))
	var ok: bool = combat._traps.size() == finale.finale_traps
	for k: int in mini(combat._traps.size(), spots.size()):
		var trap: Array = combat._traps[k]
		ok = ok and (trap[0] as Vector2).distance_to(spots[k]) <= SIZE_TOLERANCE and is_equal_approx(trap[1], finale.hit_radius)
	_check(tag, "con: quando sparisce, %d vesce dentro il cerchio (scattano entro %s)" % [finale.finale_traps, _num(finale.hit_radius)], ok, str(combat._traps.size()))
	var victim: Vector2 = spots[0] + Vector2(0.2, 0.0)
	var by: Vector2 = spots[0] + Vector2(0.0, finale.burst_radius * 0.8)
	var mark: int = _areas.size()
	_place(victim, ENEMY_HP)
	_place(by, ENEMY_HP)
	await _wait(WAIT_SHORT)
	_capturing = false
	var puffs: Array = _areas.slice(mark).filter(func(h: Array) -> bool: return (h[4] as AttackInfo).technique == finale)
	_check(tag, "una calpestata scoppia in una nube di raggio %s: %s di danno (il lancio) a chi è attorno, indebolito; le altre restano" % [_num(finale.burst_radius), _num(finale.damage)], puffs.size() == 1 and absf(puffs[0][3] - finale.burst_radius) <= SIZE_TOLERANCE and absf(ENEMY_HP - _hp_at(by) - finale.damage) <= DAMAGE_TOLERANCE and horde._status[_find(by)] & Horde.STATUS_WEAKENED != 0 and combat._traps.size() == finale.finale_traps - 1, str(puffs.size()))


# La Forma della trappola: ognuna diventa tre più piccole, a triangolo attorno
# al suo punto (Puffball: tre funghi diventano nove).
func _test_trap_triangles(move: TechniqueData) -> void:
	var tag: String = "%s, tre trappole più piccole" % move.display_name
	var plain: TechniqueData = _live(move)
	var split: TechniqueData = _live(move, [&"trap_shape"])
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	await _clear_field()
	_launch(plain, origin)
	var before: int = combat._traps.size()
	await _clear_field()
	_begin_capture()
	_launch(split, origin)
	_capturing = false
	var plain_spots: PackedVector2Array = CombatSystem.trap_spots(plain, origin, center)
	var ok: bool = combat._traps.size() == before * 3 and before == plain_spots.size()
	for k: int in mini(combat._traps.size(), before * 3):
		var around: Vector2 = plain_spots[k / 3]
		var trap: Array = combat._traps[k]
		ok = ok and absf((trap[0] as Vector2).distance_to(around) - split.radius * split.split_spread) <= SIZE_TOLERANCE and absf(trap[1] - move.radius * 0.6) <= SIZE_TOLERANCE
	_check(tag, "%d trappole invece di %d, a triangolo attorno a ognuna, raggio %s (0,6 volte)" % [combat._traps.size(), before, _num(move.radius * 0.6)], ok, "")
	_check(tag, "stesso danno; ne possono stare il triplo a terra (%d)" % split.max_active, is_equal_approx(split.damage, move.damage) and split.max_active == move.max_active * 3 and (move.burst_radius <= 0.0 or is_equal_approx(split.burst_radius, move.burst_radius * 0.6)), "")


# Puffball col suo Finale: ogni fungo che scoppia ne fa nascere uno nuovo
# accanto, una volta sola.
func _test_puffball_respawn() -> void:
	var tag: String = "Puffball, ne nasce uno"
	var plain: TechniqueData = _live(PUFFBALL)
	var again: TechniqueData = _live(PUFFBALL, [&"puffball_finale"])
	var origin: Vector2 = _caster()
	var spots: PackedVector2Array = CombatSystem.trap_spots(plain, origin, origin + CIRCLE_AT)
	var victim: Vector2 = spots[0] + Vector2(-0.3, 0.0)
	await _clear_field()
	_launch(plain, origin)
	_place(victim, ENEMY_HP)
	await _wait(WAIT_SHORT)
	_check(tag, "senza: il fungo scoppia e basta (ne restano %d)" % (spots.size() - 1), combat._traps.size() == spots.size() - 1, str(combat._traps.size()))
	await _clear_field()
	_begin_capture()
	_launch(again, origin)
	_place(victim, ENEMY_HP)
	await _wait(WAIT_SHORT)
	var born: Vector2 = spots[0] + Vector2(again.burst_radius, 0.0)
	var found: Array = combat._traps.filter(func(t: Array) -> bool: return (t[0] as Vector2).distance_to(born) <= SIZE_TOLERANCE)
	_check(tag, "con: scoppiato, ne nasce uno a %s da lui, dalla parte opposta a chi l'ha calpestato (ora %d a terra)" % [_num(again.burst_radius), combat._traps.size()], combat._traps.size() == spots.size() and found.size() == 1 and found[0][8] == true, "")
	var second: Vector2 = born + Vector2(0.2, 0.0)
	_place(second, ENEMY_HP)
	await _wait(WAIT_SHORT)
	_capturing = false
	_check(tag, "quello nato scoppia come gli altri, ma non ne fa nascere un altro", combat._traps.size() == spots.size() - 1 and _hp_at(second) < ENEMY_HP, str(combat._traps.size()))


# Flytrap con lo Scambio della trappola: scatta su tutti quelli dentro, con
# metà danno.
func _test_flytrap_all() -> void:
	var tag: String = "Flytrap, scatta su tutti"
	var all: TechniqueData = _live(FLYTRAP, [&"trap_trade"])
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	var a: Vector2 = center + Vector2(0.3, 0.0)
	var b: Vector2 = center + Vector2(-0.3, 0.3)
	await _clear_field()
	_launch(all, origin)
	_place(a, ENEMY_HP)
	_place(b, ENEMY_HP)
	await _wait(WAIT_SHORT)
	var each: bool = true
	for at: Vector2 in [a, b]:
		var i: int = _find(at)
		each = each and i != -1 and absf(ENEMY_HP - horde._hp[i] - FLYTRAP.damage * 0.5) <= DAMAGE_TOLERANCE and horde._status[i] & Horde.STATUS_STUN != 0
	_check(tag, "prende tutti e due quelli dentro, metà danno ognuno (%s), storditi" % _num(FLYTRAP.damage * 0.5), each, "%s, %s" % [_num(ENEMY_HP - _hp_at(a)), _num(ENEMY_HP - _hp_at(b))])


# Flytrap con la sua Forma: ogni nemico che mangia la fa crescere (raggio e
# danno), fino al massimo.
func _test_flytrap_grows() -> void:
	var tag: String = "Flytrap, cresce mangiando"
	var grows: TechniqueData = _live(FLYTRAP, [&"flytrap_shape"])
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	await _clear_field()
	_begin_capture()
	_launch(grows, origin)
	_place(center + Vector2(0.2, 0.0), FLYTRAP.damage * 0.5)
	await _wait(WAIT_SHORT)
	var factor: float = 1.0 + grows.trap_growth
	var trap: Array = combat._traps[0] if not combat._traps.is_empty() else []
	_check(tag, "dopo il primo pasto è più grande (raggio %s) e più forte (%s di danno)" % [_num(FLYTRAP.radius * factor), _num(FLYTRAP.damage * factor)], not trap.is_empty() and is_equal_approx(trap[1], FLYTRAP.radius * factor) and is_equal_approx((trap[2] as AttackInfo).damage, FLYTRAP.damage * factor) and _placed.size() == 2 and is_equal_approx(_placed[1][1], FLYTRAP.radius * factor), "")
	# Chi è fuori dal raggio di prima ma dentro quello nuovo, dopo che si è riaperta.
	await _wait(grows.reopen_seconds)
	var reach: Vector2 = center + Vector2(0.0, FLYTRAP.radius * (1.0 + factor) * 0.5 + 0.05)
	var i: int = _place(reach, ENEMY_HP)
	await _wait(WAIT_SHORT)
	_check(tag, "riaperta prende anche chi prima era fuori, col danno nuovo (%s)" % _num(FLYTRAP.damage * factor), absf(ENEMY_HP - horde._hp[i] - FLYTRAP.damage * factor) <= DAMAGE_TOLERANCE, _num(ENEMY_HP - horde._hp[i]))
	# Fino al massimo: altri pasti non la fanno crescere oltre.
	for k: int in grows.trap_growth_max + 1:
		combat._grow_trap(combat._traps[0])
	_capturing = false
	_check(tag, "non cresce oltre %s volte (%d pasti)" % [_num(1.0 + grows.trap_growth * grows.trap_growth_max), grows.trap_growth_max], is_equal_approx(combat._traps[0][1], FLYTRAP.radius * (1.0 + grows.trap_growth * grows.trap_growth_max)), _num(combat._traps[0][1]))


# Honeypot con la Forma dell'esca: due esche più deboli, ai lati del punto.
func _test_two_lures() -> void:
	var tag: String = "Honeypot, due esche"
	var two: TechniqueData = _live(HONEYPOT, [&"lure_shape"])
	two.duration = SHORT_DURATION
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	await _clear_field()
	_begin_capture()
	_launch(two, origin)
	_capturing = false
	var points: PackedVector2Array = two.strike_points(origin, center, two.radius)
	var ok: bool = combat._trap_lure_centers.size() == 2 and points.size() == 2
	for k: int in mini(points.size(), combat._trap_lure_centers.size()):
		ok = ok and combat._trap_lure_centers[k].distance_to(points[k]) <= SIZE_TOLERANCE and is_equal_approx(combat._trap_lure_radii[k], HONEYPOT.radius * 0.6) and absf(points[k].distance_to(center) - two.radius * two.split_spread) <= SIZE_TOLERANCE
	_check(tag, "due esche a %s dal punto mirato, una più in là e una più in qua, che attirano entro %s (0,6 volte)" % [_num(two.radius * two.split_spread), _num(HONEYPOT.radius * 0.6)], ok, str(combat._trap_lure_centers))
	_check(tag, "si vedono tutte e due", _volumes.filter(func(v: VfxVolume) -> bool: return v == attack_effects.config.lure_volume).size() == 2, _volume_names())


# Honeypot col Finale dell'esca: quando sparisce lascia lo stato (indebolito)
# a chi è attorno, senza danno né segno.
func _test_lure_finale() -> void:
	var tag: String = "Honeypot, scoppia sparendo"
	var finale: TechniqueData = _live(HONEYPOT, [&"lure_finale"])
	finale.duration = SHORT_DURATION
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	var close: Vector2 = center + Vector2(finale.finale_state_radius * 0.6, 0.0)
	var away: Vector2 = center + Vector2(0.0, finale.finale_state_radius + 1.0)
	await _clear_field()
	_place(close, ENEMY_HP)
	_place(away, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(finale, origin)
	await _wait(finale.duration * 0.5)
	_check(tag, "finché c'è non fa niente", _technique_areas(finale).is_empty(), "")
	await _wait(finale.duration * 0.5 + WAIT_SHORT)
	_capturing = false
	var hits: Array = _technique_areas(finale)
	_check(tag, "quando sparisce: un cerchio di raggio %s attorno all'esca, senza danno né segno" % _num(finale.finale_state_radius), hits.size() == 1 and (hits[0][1] as Vector2).distance_to(center) <= SIZE_TOLERANCE and absf(hits[0][3] - finale.finale_state_radius) <= SIZE_TOLERANCE and is_zero_approx((hits[0][4] as AttackInfo).damage) and not (hits[0][4] as AttackInfo).leaves_mark, str(hits.size()))
	var i: int = _find(close)
	_check(tag, "chi è vicino resta indebolito, senza danno; chi è lontano no", i != -1 and horde._status[i] & Horde.STATUS_WEAKENED != 0 and is_equal_approx(horde._hp[i], ENEMY_HP) and horde._status[_find(away)] & Horde.STATUS_WEAKENED == 0, "")
	_check(tag, "si vede lo scoppio", _shown.size() == 1 and _shown[0][4] == TechniqueData.Vfx.BURST, str(_shown))


# Honeypot col suo Scambio: attira da lontano il doppio, ma dura metà.
func _test_honeypot_trade() -> void:
	var tag: String = "Honeypot, attira dal doppio"
	var trade: TechniqueData = _live(HONEYPOT, [&"honeypot_trade"])
	await _clear_field()
	_launch(trade, _caster())
	_check(tag, "attira entro %s (il doppio) per %s s (metà)" % [_num(HONEYPOT.radius * 2.0), _num(HONEYPOT.duration * 0.5)], combat._trap_lure_radii.size() == 1 and is_equal_approx(combat._trap_lure_radii[0], HONEYPOT.radius * 2.0) and combat._lures.size() == 1 and is_equal_approx(combat._lures[0][2], HONEYPOT.duration * 0.5), "")


# Grapple col Finale del risucchio: alla fine scoppia attorno al mostro, dove
# ha trascinato il nemico.
func _test_grapple_finale() -> void:
	var tag: String = "Grapple, scoppio al centro"
	var finale: TechniqueData = _live(GRAPPLE, [&"pull_finale"])
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	var near: Vector2 = center + Vector2(0.5, 0.0)
	var by_caster: Vector2 = origin + Vector2(0.0, -finale.pull_burst_radius * 0.5)
	await _clear_field()
	var a: int = _place(near, ENEMY_HP)
	_free_still(a)
	_place(by_caster, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(finale, origin)
	await _wait(finale.duration * 0.5)
	_check(tag, "a metà niente scoppio", is_equal_approx(_hp_at(by_caster), ENEMY_HP), "")
	await _wait(finale.duration * 0.5 + WAIT_SHORT)
	_capturing = false
	var burst: float = GRAPPLE.damage * finale.pull_burst
	var bursts: Array = _technique_areas(finale).filter(func(h: Array) -> bool: return is_equal_approx((h[4] as AttackInfo).damage, burst))
	_check(tag, "dopo %s s uno scoppio di raggio %s attorno al mostro, %s di danno, senza reazioni" % [_num(finale.duration), _num(finale.pull_burst_radius), _num(burst)], bursts.size() == 1 and (bursts[0][1] as Vector2).distance_to(origin) <= SIZE_TOLERANCE and absf(bursts[0][3] - finale.pull_burst_radius) <= SIZE_TOLERANCE and not (bursts[0][4] as AttackInfo).can_react, str(bursts.size()))
	_check(tag, "lo prende chi è stato trascinato lì (%s in tutto) e chi era già vicino al mostro (%s)" % [_num(ENEMY_HP - horde._hp[a]), _num(ENEMY_HP - _hp_at(by_caster))], absf(ENEMY_HP - horde._hp[a] - GRAPPLE.damage - burst) <= DAMAGE_TOLERANCE and absf(ENEMY_HP - _hp_at(by_caster) - burst) <= DAMAGE_TOLERANCE, "")
	_check(tag, "si vede lo scoppio", _shown.any(func(s: Array) -> bool: return s[4] == TechniqueData.Vfx.BURST and (s[1] as Vector2).distance_to(origin) <= SIZE_TOLERANCE), "")


# Grapple col suo Scambio: afferra i due nemici più vicini al centro, ma li
# trascina a metà velocità (meno lontano nello stesso tempo).
func _test_grapple_trade() -> void:
	var tag: String = "Grapple, afferra due"
	var two: TechniqueData = _live(GRAPPLE, [&"grapple_trade"])
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	var first: Vector2 = center + Vector2(0.4, 0.0)
	# Il secondo sulla stessa strada verso il mostro, così trascinati non si urtano.
	var second: Vector2 = center + Vector2(-0.9, 0.0)
	var third: Vector2 = center + Vector2(0.0, 1.3)
	await _clear_field()
	var a: int = _place(first, ENEMY_HP)
	var b: int = _place(second, ENEMY_HP)
	var c: int = _place(third, ENEMY_HP)
	for i: int in [a, b, c]:
		_free_still(i)
	await get_tree().process_frame
	_launch(two, origin)
	_check(tag, "prende i due più vicini al centro mirato (%s di danno ognuno), non il terzo" % _num(GRAPPLE.damage), absf(ENEMY_HP - horde._hp[a] - GRAPPLE.damage) <= DAMAGE_TOLERANCE and absf(ENEMY_HP - horde._hp[b] - GRAPPLE.damage) <= DAMAGE_TOLERANCE and is_equal_approx(horde._hp[c], ENEMY_HP), "")
	await _wait(two.duration + WAIT_SHORT)
	var pulled: float = two.pull_speed * two.duration
	var moved_a: float = first.distance_to(origin) - horde._pos[a].distance_to(origin)
	var moved_b: float = second.distance_to(origin) - horde._pos[b].distance_to(origin)
	_check(tag, "li trascina tutti e due a metà velocità: circa %s in %s s (%s e %s)" % [_num(pulled), _num(two.duration), _num(moved_a), _num(moved_b)], absf(moved_a - pulled) <= DRAG_TOLERANCE and absf(moved_b - pulled) <= DRAG_TOLERANCE and pulled < GRAPPLE.pull_speed * GRAPPLE.duration, "")
	_check(tag, "il terzo resta dov'era", horde._pos[c].distance_to(third) <= SIZE_TOLERANCE, "")


# Le barriere (passo M23) fermano i corpi dei nemici: anche chi Grapple
# trascina e chi va verso il fiore di Honeypot si ferma contro il muro.
func _test_barrier_stops() -> void:
	var tag: String = "Barriera"
	var wall: TechniqueData = RAMPART.duplicate() as TechniqueData
	wall.barrier_life = 1.0e9
	wall.duration = 100.0
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	await _clear_field()
	# Grapple: un muro di traverso fra il mostro e il nemico afferrato.
	var wall_at: Vector2 = origin + Vector2(4.0, 0.0)
	combat.on_technique_launched(0, wall, origin, wall_at, wall_at)
	var target: Vector2 = center + Vector2(0.5, 0.0)
	var a: int = _place(target, ENEMY_HP)
	_free_still(a)
	await get_tree().process_frame
	_launch(_live(GRAPPLE), origin)
	await _wait(GRAPPLE.duration + WAIT_SHORT)
	var stop_x: float = wall_at.x + wall.barrier_thickness * 0.5
	_check(tag, "Grapple: il nemico trascinato si ferma contro il muro (x %s, il muro finisce a %s)" % [_num(horde._pos[a].x - origin.x), _num(stop_x - origin.x)], horde._pos[a].x >= stop_x and horde._pos[a].x < target.x - 1.0, "")
	combat._barriers.clear()
	combat._emit_barriers()
	await _clear_field()
	# Honeypot: un muro disteso fra il nemico e il fiore.
	var lure: TechniqueData = _live(HONEYPOT)
	lure.duration = SHORT_DURATION
	var start: Vector2 = center + Vector2(0.0, HONEYPOT.radius * 0.8)
	var between: Vector2 = center + Vector2(0.0, HONEYPOT.radius * 0.4)
	combat.on_technique_launched(0, wall, between + Vector2(0.0, 3.0), between, between)
	var b: int = _place(start, ENEMY_HP)
	horde._pin_left[b] = 0.0
	await get_tree().process_frame
	_launch(lure, origin)
	await _wait(WAIT_TICKS)
	var edge: float = between.y + wall.barrier_thickness * 0.5
	_check(tag, "Honeypot: chi va verso il fiore si ferma contro il muro (y %s, il muro finisce a %s)" % [_num(horde._pos[b].y - center.y), _num(edge - center.y)], horde._pos[b].y >= edge and horde._pos[b].y < start.y - 0.3, "")
	combat._barriers.clear()
	combat._emit_barriers()


# --- Le pose --------------------------------------------------------------------

func _run_pose(k: int) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var pose: Array = POSES[k]
	var ids: Array[StringName] = []
	for id: StringName in pose[1]:
		ids.append(id)
	var live: TechniqueData = _live(pose[0], ids)
	combat.on_techniques_ready([live] as Array[TechniqueData], [LUMACA] as Array[MonsterData], PackedInt32Array([0]))
	_label.text = "%d. %s %s\n%s" % [k + 1, live.display_name, str(pose[1]), TechniqueInfo.describe(live)]
	var origin: Vector2 = _caster()
	for p: Vector2 in [CIRCLE_AT, CIRCLE_AT + Vector2(1.5, 1.0), CIRCLE_AT + Vector2(0.5, -0.8), Vector2(2.5, 0.0), Vector2(3.5, 1.0), Vector2(-1.5, 2.0), Vector2(0.0, -4.5)]:
		var i: int = _place(origin + p, ENEMY_HP)
		if live.effect == TechniqueData.Effect.PULL or live.effect == TechniqueData.Effect.DECOY:
			_free_still(i)
			if live.effect == TechniqueData.Effect.DECOY:
				horde._speed[i] = horde.enemy_types[0].move_speed
	await _wait(0.5)
	var turn: float = 0.0
	while true:
		_launch(live, _caster())
		var end: float = _game_time + POSE_EVERY
		while _game_time < end:
			if live.follows_caster:
				turn += get_process_delta_time()
				_caster_shift = Vector2(sin(turn) * 3.0, 0.0)
			await get_tree().process_frame


# --- Aiuti ----------------------------------------------------------------------

func _caster() -> Vector2:
	return _tamer() + CASTER_OFFSET + _caster_shift


func _tamer() -> Vector2:
	var p: Vector3 = tamer.global_position
	return Vector2(p.x, p.z)


# La copia della mossa come quella in campo della squadra (in mano alla
# lumaca), con le alterazioni ids prese come le prende la squadra.
func _live(move: TechniqueData, ids: Array[StringName] = []) -> TechniqueData:
	var copy: TechniqueData = move.duplicate() as TechniqueData
	copy.type = move.element_in(LUMACA, 0)
	copy.origin = move
	for id: StringName in ids:
		var found: MoveAlterationData = null
		for alteration: MoveAlterationData in ALTERATIONS.alterations_for(move):
			if alteration.id == id:
				found = alteration
		if found == null or not ALTERATIONS.is_in_game(found, move):
			push_error("%s non ha l'alterazione %s nel gioco" % [move.display_name, id])
			continue
		found.apply_to(copy)
	return copy


# Lancia la copia live dal punto origin verso destra, come la squadra: prima
# l'effetto a schermo, poi il combattimento (slot 0 = la lumaca). Le senza
# mira partono dal mostro.
func _launch(live: TechniqueData, origin: Vector2) -> void:
	var a: Vector2 = origin
	var b: Vector2 = origin
	match live.shape:
		TechniqueData.Shape.CIRCLE:
			a = origin + CIRCLE_AT
			b = a
		TechniqueData.Shape.LINE, TechniqueData.Shape.CONE:
			b = origin + AIM * live.attack_range
	attack_effects.on_technique_launched(0, live, origin, a, b)
	combat.on_technique_launched(0, live, origin, a, b)


# La riga della lumaca (a livello o da obiettivo) col nome dato.
func _lumaca_row(name: String) -> MoveEntry:
	for entry: MoveEntry in LUMACA.level_moves + LUMACA.goal_moves:
		if entry.planned_name == name:
			return entry
	return null


# I colpi chiesti all'orda dalla copia live.
func _technique_areas(live: TechniqueData) -> Array:
	return _areas.filter(func(area: Array) -> bool: return (area[4] as AttackInfo).technique == live)


# Le spine (o foglie) volate, registrate: le linee mostrate grandi quanto il
# loro colpo.
func _spines(live: TechniqueData) -> Array:
	return _shown.filter(func(s: Array) -> bool: return s[0] == TechniqueData.Shape.LINE and is_equal_approx(s[3], live.hit_radius))


# L'effetto a volume di un foglio della libreria (lo stesso posto in
# library e library_volumes di attack_effects.tres).
func _library_volume(sheet: VfxSheet) -> VfxVolume:
	var index: int = attack_effects.config.library.find(sheet)
	return attack_effects.config.library_volumes[index] if index >= 0 and index < attack_effects.config.library_volumes.size() else null


# Gli effetti a volume che il lancio deve aver chiesto, e che siano
# nell'elenco di data/config/volume_effects.tres.
func _check_volumes(tag: String, expected: Array) -> void:
	for volume: VfxVolume in expected:
		_check(tag, "effetto a schermo: %s, nell'elenco di volume_effects.tres" % (volume.resource_path.get_file() if volume != null else "-"), volume != null and _volumes.has(volume) and volume_effects.config.volumes.has(volume), _volume_names())


func _clear_field() -> void:
	# Prima finiscono le aree e i colpi lasciati dalle prove di prima (i
	# rovi e le aree a terra scadono, il resto si toglie a mano: Fairy Ring,
	# le trappole e le esche durano tanto).
	for burn: Array in combat._burns:
		burn[4] = 0.0
	combat._living.clear()
	combat._leaps.clear()
	combat._grabs.clear()
	combat._pull_bursts.clear()
	combat._lures.clear()
	for trap: Array in combat._traps:
		combat.trap_removed.emit(trap[0])
	combat._traps.clear()
	combat._update_trap_lures()
	combat._barriers.clear()
	combat._emit_barriers()
	await get_tree().process_frame
	await get_tree().process_frame
	_caster_shift = Vector2.ZERO
	var kill: AttackInfo = AttackInfo.new(KILL_DAMAGE, null, false)
	kill.leaves_mark = false
	kill.can_react = false
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _caster(), _caster(), CLEAR_RADIUS, kill)
	await get_tree().process_frame
	await get_tree().process_frame


# Un nemico di prova fermo in at, con quella vita; risponde il suo indice.
func _place(at: Vector2, hp: float) -> int:
	horde.spawn(1, 0)
	var i: int = horde._count - 1
	horde._pos[i] = at
	horde._knock[i] = Vector2.ZERO
	horde._pin_left[i] = INF
	horde._hp[i] = hp
	return i


# Il nemico i non è inchiodato (si può trascinare o camminare) ma non cammina.
func _free_still(i: int) -> void:
	horde._pin_left[i] = 0.0
	horde._speed[i] = 0.0


func _find(at: Vector2) -> int:
	for i: int in horde._count:
		if horde._hp[i] > 0.0 and horde._pos[i].distance_to(at) <= FIND_TOLERANCE:
			return i
	return -1


func _hp_at(at: Vector2) -> float:
	var i: int = _find(at)
	return horde._hp[i] if i != -1 else 0.0


func _begin_capture() -> void:
	_areas.clear()
	_grounds.clear()
	_shown.clear()
	_volumes.clear()
	_placed.clear()
	_grown.clear()
	_capturing = true


func _wait(seconds: float) -> void:
	var until: float = _game_time + seconds
	while _game_time < until:
		await get_tree().process_frame


func _make_marker() -> void:
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = 0.35
	mesh.bottom_radius = 0.35
	mesh.height = 0.6
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = Color(0.3, 0.75, 0.35)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = material
	_marker = MeshInstance3D.new()
	_marker.mesh = mesh
	add_child(_marker)


func _finish() -> void:
	if _failures.is_empty():
		print("Natura e tentacoli: tutto come previsto (%d controlli)." % _checks)
		_label.text = "Natura e tentacoli: tutto come previsto (%d controlli)" % _checks
	else:
		print("Natura e tentacoli: %d controlli su %d non vanno:" % [_failures.size(), _checks])
		for failure: String in _failures:
			print("  - " + failure)
		_label.text = "Natura e tentacoli: %d controlli non vanno" % _failures.size()
	if _quit_at_end:
		get_tree().quit()


func _check(tag: String, text: String, ok: bool, detail: String) -> void:
	_checks += 1
	var line: String = "%s: %s" % [tag, text]
	if detail != "":
		line += " (%s)" % detail
	print("[%s] %s" % ["ok" if ok else "NO", line])
	if not ok:
		_failures.append(line)


func _num(value: float) -> String:
	return str(int(value)) if is_equal_approx(value, roundf(value)) else "%.2f" % value


func _volume_names() -> String:
	var names: PackedStringArray = PackedStringArray()
	for volume: VfxVolume in _volumes:
		var name: String = volume.resource_path.get_file()
		if not names.has(name):
			names.append(name)
	return ", ".join(names)


# --- Segnali registrati --------------------------------------------------------

func _on_area(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo) -> void:
	if _capturing:
		_areas.append([shape, a, b, size, attack, _game_time])


func _on_ground(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, seconds: float, _color: Color, vfx: TechniqueData.Vfx, _sheet: VfxSheet) -> void:
	if _capturing:
		_grounds.append([shape, a, b, size, seconds, vfx])


func _on_shown(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, _color: Color, vfx: TechniqueData.Vfx, _sheet: VfxSheet) -> void:
	if _capturing:
		_shown.append([shape, a, b, size, vfx])


func _on_trap_placed(center: Vector2, radius: float, seconds: float, _color: Color) -> void:
	if _capturing:
		_placed.append([center, radius, seconds])


func _on_bramble_grown(id: int, _shape: TechniqueData.Shape, a: Vector2, _b: Vector2, _size: float, level: int, _steps: int, _seconds_left: float, _color: Color) -> void:
	if _capturing:
		_grown.append([id, a, level])


func _on_volume(volume: VfxVolume, _at: Vector2, _size: float, _color: Color, _seconds: float, _follow: bool, _delay: float, _direction: Vector2, _across: float) -> void:
	if _capturing:
		_volumes.append(volume)
