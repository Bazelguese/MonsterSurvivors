extends Node3D
## Prova delle mosse nuove dei gruppi d'inizio, parte c (piano delle mosse,
## passo M3): Can Opener e Caltrops del Metallo, Miasma della Corruzione.
## scenes/tests/test_moves_start_c.tscn.
##
## Sistemi veri: Orda, Combattimento, AttackEffects, VolumeEffects, Domatore e
## camera. La squadra non c'è: la prova fa la sua parte e lancia ogni mossa da
## sola (come farebbe il segnale technique_launched), dal file dei dati, su
## bersagli messi a mano. I bersagli non si muovono (velocità 0), non fanno
## danno e hanno 1000 HP, così nessuno muore e nessuno si sposta da solo:
## - "neutro" (Terra): né debole né resistente al Metallo e alla Corruzione,
##   per leggere il danno esatto;
## - "Natura": debole al Metallo (danno x1,5 e a terra) e resistente alla
##   Corruzione (danno x0,5), per controllare l'elemento.
## Prima di ogni mossa la prova toglie tutti i bersagli di quella prima.
## Per ogni mossa controlla misure (chi è dentro e chi no), danno, stato
## (armatura rotta: lo stato del Metallo;
## corrotto: oggi è il segno della Corruzione), elemento ed effetto a schermo.
## Legge i dati dell'orda e del combattimento (solo la prova).
##
## Nel pannello Output: un "[ok]" o "[NO]" per controllo, poi la riga finale
## "Mosse d'inizio (Metallo e Corruzione): tutto come previsto (N controlli)."
## oppure l'elenco di cosa non va.
## Opzioni (dopo "--"):
##   --quit-at-end   si chiude da sola alla fine
##   --pose=N        niente controlli: per guardarla. La mossa N (1 Can
##                   Opener, 2 Caltrops, 3 Miasma) parte ogni 3 s sui suoi
##                   bersagli

@export var can_opener: TechniqueData
@export var caltrops: TechniqueData
@export var miasma: TechniqueData
@export var metal: TypeData
@export var corruption: TypeData
@export var type_chart: TypeChart
## Il "corrotto" di oggi: quanto più danno prende chi porta il segno.
@export var states: EnemyStatesConfig
## Mosse di riferimento per il "poco danno": una per elemento.
@export var metal_reference: TechniqueData
@export var corruption_reference: TechniqueData
## Le linee che hanno queste mosse nel gruppo d'inizio (solo da leggere: le
## righe col file le mette chi unisce i lavori del passo M3).
@export var turtle: MonsterData
@export var badger: MonsterData

@onready var _horde: Horde = %Horde
@onready var _combat: CombatSystem = %CombatSystem
@onready var _fx: AttackEffects = %AttackEffects
@onready var _vol: VolumeEffects = %VolumeEffects
@onready var _label: Label = %Report

## Le specie dei bersagli (stesso ordine di enemy_types nella scena).
const NEUTRAL: int = 0
const NATURE: int = 1
## Il colpo di prova: danno senza elemento, su un bersaglio solo.
const PROBE_DAMAGE: float = 10.0
const PROBE_RADIUS: float = 0.05
const KILL_DAMAGE: float = 1.0e9
## Tolleranza dei numeri (relativa) e dei tempi (secondi di gioco).
const TOLERANCE: float = 0.001
const TIME_TOLERANCE: float = 0.15
## Quanto accelera il tempo di gioco la prova, per aspettare la fine
## dell'armatura rotta lunga di Can Opener.
const FAST_SIM: float = 5.0
## Dove partono le mosse (il mostro che le lancia) e dove si mira.
const CAN_SPOT: Vector2 = Vector2(3.5, -1.0)
const CAN_NATURE_SPOT: Vector2 = Vector2(-3.5, 1.5)
const CALTROPS_SPOT: Vector2 = Vector2(3.5, 0.0)
const MIASMA_ORIGIN: Vector2 = Vector2(1.5, 0.5)
const MONSTER_SPOT: Vector2 = Vector2(1.0, 0.0)

var _checks: int = 0
var _failures: PackedStringArray = PackedStringArray()
var _quit_at_end: bool = false
var _pose: int = 0
var _time: float = 0.0
var _speed: float = 1.0
# Danni visti dall'orda: [punto, quanto, tempo di gioco].
var _hits: Array = []
# Aree a terra avvisate dal combattimento: [forma, a, b, misura, secondi, colore, variante].
var _ground_areas: Array = []


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--quit-at-end":
			_quit_at_end = true
		elif arg.begins_with("--pose="):
			_pose = clampi(arg.trim_prefix("--pose=").to_int(), 0, 3)
	_horde.enemies_hit.connect(func(positions: PackedVector2Array, amounts: PackedFloat32Array, _c: PackedColorArray, _w: PackedByteArray) -> void:
		for k: int in positions.size():
			_hits.append([positions[k], amounts[k], _time]))
	_combat.ground_area_started.connect(func(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, seconds: float, color: Color, vfx: TechniqueData.Vfx, _sheet: VfxSheet) -> void:
		_ground_areas.append([shape, a, b, size, seconds, color, vfx]))
	print("Mosse d'inizio (Metallo e Corruzione): prova%s" % ("" if _pose == 0 else " (posa %d)" % _pose))
	if _pose > 0:
		_play_pose.call_deferred()
	else:
		_play.call_deferred()


func _process(delta: float) -> void:
	# La prova è la radice: passa prima dei sistemi, quindi questo è il tempo
	# di gioco di tutto il frame.
	_time += delta * _speed


func _play() -> void:
	await _wait_ready()
	_label.text = "Mosse d'inizio (Metallo e Corruzione): prova in corso..."
	_test_data()
	await _test_can_opener()
	await _test_caltrops()
	await _test_miasma()
	_finish()


# --- I dati -------------------------------------------------------------------

func _test_data() -> void:
	var rows: Array = [
		[can_opener, "Can Opener", "res://data/moves/metal/can_opener.tres", metal, TechniqueData.Gesture.SINGLE_STRIKE, TechniqueData.Shape.CIRCLE, TechniqueData.Effect.DAMAGE],
		[caltrops, "Caltrops", "res://data/moves/metal/caltrops.tres", metal, TechniqueData.Gesture.TRAP, TechniqueData.Shape.CIRCLE, TechniqueData.Effect.DAMAGE_AND_BURN],
		[miasma, "Miasma", "res://data/moves/corruption/miasma.tres", corruption, TechniqueData.Gesture.CONE, TechniqueData.Shape.CONE, TechniqueData.Effect.DAMAGE],
	]
	for row: Array in rows:
		var t: TechniqueData = row[0]
		var group: String = "Dati " + row[1]
		_check(group, "file e nome inglese", t.resource_path == row[2] and t.display_name == row[1], "%s, \"%s\"" % [t.resource_path, t.display_name])
		_check(group, "mossa del catalogo dell'elemento %s" % (row[3] as TypeData).display_name, t.move_kind == TechniqueData.MoveKind.ELEMENT and t.type == row[3] and t.body_part == TechniqueData.BodyPart.NONE, "genere %d, %s" % [t.move_kind, t.type.display_name if t.type != null else "nessun elemento"])
		_check(group, "gesto giusto, ed è uno dei gesti del suo elemento", t.gesture == row[4] and t.type != null and t.type.gestures.has(t.gesture), "gesto %d" % t.gesture)
		_check(group, "forma ed effetto", t.shape == row[5] and t.effect == row[6], "forma %d, effetto %d" % [t.shape, t.effect])
		_check(group, "ricarica e gittata ci sono", t.cooldown > 0.0 and t.attack_range > 0.0, "ricarica %.1f, gittata %.1f" % [t.cooldown, t.attack_range])
	# "Leggera": poco danno, rispetto alle mosse che ci sono già.
	_check("Dati Can Opener", "poco danno (meno di %s)" % metal_reference.display_name, can_opener.damage > 0.0 and can_opener.damage < metal_reference.damage, "%.1f contro %.1f" % [can_opener.damage, metal_reference.damage])
	_check("Dati Miasma", "poco danno (meno di %s)" % corruption_reference.display_name, miasma.damage > 0.0 and miasma.damage < corruption_reference.damage, "%.1f contro %.1f" % [miasma.damage, corruption_reference.damage])
	# Can Opener: armatura rotta forte e lunga.
	# Passo M32: la Ruggine non rompe più l'armatura (fa durare il doppio gli
	# stati): il confronto è con l'armatura rotta normale del Metallo.
	_check("Dati Can Opener", "armatura rotta forte e lunga: più di quella normale del Metallo e il doppio di Caltrops", can_opener.armor_break_bonus > metal.state_amount and can_opener.armor_break_seconds > metal.state_seconds and can_opener.armor_break_bonus >= 2.0 * caltrops.armor_break_bonus and can_opener.armor_break_seconds >= 2.0 * caltrops.armor_break_seconds, "+%d%% per %.0f s (Metallo +%d%% per %.0f s, Caltrops +%d%% per %.0f s)" % [roundi(can_opener.armor_break_bonus * 100.0), can_opener.armor_break_seconds, roundi(metal.state_amount * 100.0), metal.state_seconds, roundi(caltrops.armor_break_bonus * 100.0), caltrops.armor_break_seconds])
	_check("Dati Caltrops", "lascia l'armatura rotta e un'area che resta", caltrops.armor_break_bonus > 0.0 and caltrops.armor_break_seconds > 0.0 and caltrops.duration > 0.0 and caltrops.damage_per_second > 0.0, "+%d%% per %.0f s, %.1f al secondo per %.0f s" % [roundi(caltrops.armor_break_bonus * 100.0), caltrops.armor_break_seconds, caltrops.damage_per_second, caltrops.duration])
	_check("Dati Miasma", "lascia il segno e il corrotto (lo stato della Corruzione), nessun altro stato", miasma.leaves_mark and miasma.element_state() == TypeData.ElementState.CORRUPTED and miasma.armor_break_seconds == 0.0 and miasma.slow_seconds == 0.0 and miasma.burn_seconds == 0.0 and miasma.terror_seconds == 0.0, "")
	# Le righe dei gruppi d'inizio che aspettano queste mosse (MOSTRI.md):
	# stesso nome, e il file o è ancora vuoto o è proprio questo.
	for row: Array in [[turtle, caltrops], [turtle, can_opener], [badger, miasma]]:
		var line: MonsterData = row[0]
		var t: TechniqueData = row[1]
		var found: Array = line.start_moves.filter(func(e: MoveEntry) -> bool: return e != null and e.planned_name == t.display_name)
		_check("Dati " + t.display_name, "nel gruppo d'inizio di %s, col file vuoto o questo" % line.display_name, found.size() == 1 and ((found[0] as MoveEntry).move == null or (found[0] as MoveEntry).move == t), "%d righe" % found.size())
	# Gli effetti: il foglio di Can Opener è nella libreria (altrimenti
	# AttackEffects non lo farebbe vedere).
	_check("Dati Can Opener", "effetto %s nella libreria degli effetti" % (can_opener.vfx_sheet.resource_path.get_file() if can_opener.vfx_sheet != null else "?"), can_opener.vfx_sheet != null and _fx._index.has(can_opener.vfx_sheet), "")


# --- Can Opener ---------------------------------------------------------------

func _test_can_opener() -> void:
	var group: String = "Can Opener"
	await _clear()
	var t: TechniqueData = can_opener
	var c: Vector2 = CAN_SPOT
	# Tre bersagli dentro il cerchio (quello più vicino al centro è il primo),
	# uno fuori; un bersaglio di Natura da un'altra parte.
	var spots: Array[Vector2] = [c + Vector2(0.2, 0.1), c + Vector2(-0.75, 0.6), c + Vector2(1.25, 0.0), c + Vector2(0.0, -1.9)]
	var ids: PackedInt32Array = _place(NEUTRAL, spots)
	var nature: int = _place(NATURE, [CAN_NATURE_SPOT] as Array[Vector2])[0]
	await _frames(2)
	var center: int = ids[0]
	var hp: PackedFloat32Array = _hps()
	var effects: int = _active()
	_launch(t, MONSTER_SPOT, c, c)
	var lost: PackedFloat32Array = _lost(hp)
	_check(group, "colpo singolo: solo il bersaglio più vicino al centro, danno %.1f" % t.damage, _near(lost[center], t.damage) and is_zero_approx(lost[ids[1]]) and is_zero_approx(lost[ids[2]]) and is_zero_approx(lost[ids[3]]), "persi %s" % _list(lost, ids))
	_check(group, "effetto a schermo al lancio", _active() > effects, "%d effetti, prima %d" % [_active(), effects])
	_check(group, "armatura rotta +%d%% per %.0f s" % [roundi(t.armor_break_bonus * 100.0), t.armor_break_seconds], _broken(center) and _near(_horde._armor_bonus[center], t.armor_break_bonus) and absf(_horde._armor_left[center] - t.armor_break_seconds) <= TIME_TOLERANCE, "bonus %.2f, restano %.2f s" % [_horde._armor_bonus[center], _horde._armor_left[center]])
	_check(group, "gli altri senza armatura rotta", not _broken(ids[1]) and not _broken(ids[2]) and not _broken(ids[3]), "")
	_check(group, "segno del Metallo sul colpito", _horde._mark[center] == _horde._type_index.get(metal, -1) and _horde._mark[ids[1]] == 0, "segno %d" % _horde._mark[center])
	var probe: float = _probe(center)
	var plain: float = _probe(ids[1])
	_check(group, "con l'armatura rotta prende +%d%% da tutto" % roundi(t.armor_break_bonus * 100.0), _near(probe, PROBE_DAMAGE * (1.0 + t.armor_break_bonus)) and _near(plain, PROBE_DAMAGE), "colpo di prova: %.2f, senza armatura rotta %.2f" % [probe, plain])
	# Misure: il cerchio arriva fino al raggio più l'ingombro del nemico.
	var out: int = ids[3]
	var reach: float = t.radius + _horde._radius[out]
	hp = _hps()
	_launch(t, MONSTER_SPOT, spots[3] + Vector2(0.0, -(reach + 0.05)), spots[3] + Vector2(0.0, -(reach + 0.05)))
	lost = _lost(hp)
	_check(group, "misure: un bersaglio appena fuori dal cerchio (%.2f dal centro) non è preso" % (reach + 0.05), _sum(lost) == 0.0, "persi %s" % _list(lost, ids))
	hp = _hps()
	_launch(t, MONSTER_SPOT, spots[3] + Vector2(0.0, -(reach - 0.05)), spots[3] + Vector2(0.0, -(reach - 0.05)))
	lost = _lost(hp)
	_check(group, "misure: appena dentro (%.2f dal centro) è preso" % (reach - 0.05), _near(lost[out], t.damage) and _near(_sum(lost), t.damage), "persi %s" % _list(lost, ids))
	# Elemento: Metallo, quindi il bersaglio di Natura prende la debolezza e va a terra.
	hp = _hps()
	_launch(t, MONSTER_SPOT, CAN_NATURE_SPOT, CAN_NATURE_SPOT)
	lost = _lost(hp)
	_check(group, "elemento Metallo: su chi è debole x%.1f e a terra" % type_chart.weakness_multiplier, _near(lost[nature], t.damage * type_chart.weakness_multiplier) and _horde._state[nature] == Horde.STATE_DOWNED, "perso %.2f, stato %d" % [lost[nature], _horde._state[nature]])
	# Lunga: c'è ancora dopo il tempo di quella di Caltrops, se ne va dopo il suo.
	await _wait(caltrops.armor_break_seconds + 0.5)
	_check(group, "lunga: dopo %.1f s c'è ancora" % (caltrops.armor_break_seconds + 0.5), _broken(center), "restano %.2f s" % _horde._armor_left[center])
	_set_speed(FAST_SIM)
	await _wait(t.armor_break_seconds - caltrops.armor_break_seconds)
	_set_speed(1.0)
	await _frames(2)
	_check(group, "dopo %.0f s se ne va" % t.armor_break_seconds, not _broken(center) and _near(_probe(center), PROBE_DAMAGE), "stato %d" % _horde._status[center])


# --- Caltrops -----------------------------------------------------------------

func _test_caltrops() -> void:
	var group: String = "Caltrops"
	await _clear()
	var t: TechniqueData = caltrops
	var c: Vector2 = CALTROPS_SPOT
	var tick: float = CombatSystem.BURN_TICK
	# a: dentro al lancio. n: di Natura, dentro al lancio. b: fuori, poi ci
	# passa sopra. z: lontano, mai dentro.
	var inside_b: Vector2 = c + Vector2(0.4, -1.3)
	var outside_b: Vector2 = c + Vector2(t.radius + 1.2, 0.0)
	var ids: PackedInt32Array = _place(NEUTRAL, [c + Vector2(0.5, 0.3), outside_b, c + Vector2(0.0, t.radius + 1.5)] as Array[Vector2])
	var a: int = ids[0]
	var b: int = ids[1]
	var z: int = ids[2]
	var n: int = _place(NATURE, [c + Vector2(-0.8, -0.6)] as Array[Vector2])[0]
	await _frames(2)
	var hp: PackedFloat32Array = _hps()
	var effects: int = _active()
	var areas: int = _ground_areas.size()
	var start: float = _time
	_launch(t, MONSTER_SPOT, c, c)
	var lost: PackedFloat32Array = _lost(hp)
	_check(group, "al lancio: chi è già sui triboli prende %.1f, chi è fuori niente" % t.damage, _near(lost[a], t.damage) and is_zero_approx(lost[b]) and is_zero_approx(lost[z]), "persi %s" % _list(lost, ids))
	_check(group, "elemento Metallo: il bersaglio di Natura prende x%.1f e va a terra" % type_chart.weakness_multiplier, _near(lost[n], t.damage * type_chart.weakness_multiplier) and _horde._state[n] == Horde.STATE_DOWNED, "perso %.2f, stato %d" % [lost[n], _horde._state[n]])
	_check(group, "armatura rotta +%d%% per %.0f s e segno del Metallo" % [roundi(t.armor_break_bonus * 100.0), t.armor_break_seconds], _broken(a) and _near(_horde._armor_bonus[a], t.armor_break_bonus) and absf(_horde._armor_left[a] - t.armor_break_seconds) <= TIME_TOLERANCE and _horde._mark[a] == _horde._type_index.get(metal, -1), "bonus %.2f, %.2f s, segno %d" % [_horde._armor_bonus[a], _horde._armor_left[a], _horde._mark[a]])
	var new_areas: Array = _ground_areas.slice(areas)
	var area_ok: bool = new_areas.size() == 1
	if area_ok:
		var g: Array = new_areas[0]
		area_ok = g[0] == TechniqueData.Shape.CIRCLE and (g[1] as Vector2).distance_to(c) < 0.001 and _near(g[3], t.radius) and _near(g[4], t.duration) and g[6] == TechniqueData.Vfx.SPIKES and g[5] == metal.color
	_check(group, "i triboli restano a terra: cerchio di raggio %.1f per %.0f s, con gli spuntoni, color Metallo" % [t.radius, t.duration], area_ok, "%d aree: %s" % [new_areas.size(), str(new_areas)])
	_check(group, "effetto a schermo (lancio e spuntoni a terra)", _active() > effects, "%d effetti, prima %d" % [_active(), effects])
	# Chi ci passa sopra: b entra, resta un po', esce.
	await _wait(0.6)
	_horde._pos[b] = inside_b
	await _frames(1)
	var entered: float = _time
	var hp_b: float = _horde._hp[b]
	await _wait(1.5)
	var b_hits: Array = _hits.filter(func(h: Array) -> bool: return (h[0] as Vector2).distance_to(inside_b) < 0.05 and h[2] >= entered - 0.05)
	var plain_tick: float = t.damage_per_second * tick
	var amounts_ok: bool = b_hits.size() >= 3
	var broken_ticks: int = 0
	for h: Array in b_hits:
		if _near(h[1], plain_tick * (1.0 + t.armor_break_bonus)):
			broken_ticks += 1
		elif not _near(h[1], plain_tick):
			amounts_ok = false
	_check(group, "chi ci passa sopra prende %.2f ogni %.2f s (x%.1f con l'armatura rotta)" % [plain_tick, tick, 1.0 + t.armor_break_bonus], amounts_ok and broken_ticks >= b_hits.size() - 1 and broken_ticks > 0 and hp_b - _horde._hp[b] > 0.0, "%d colpi: %s" % [b_hits.size(), str(b_hits.map(func(h: Array) -> float: return snappedf(h[1], 0.001)))])
	_check(group, "chi ci passa sopra ha l'armatura rotta e il segno del Metallo", _broken(b) and _near(_horde._armor_bonus[b], t.armor_break_bonus) and _horde._mark[b] == _horde._type_index.get(metal, -1), "stato %d, segno %d" % [_horde._status[b], _horde._mark[b]])
	# Esce: niente più danno, l'armatura rotta resta il suo tempo e poi se ne va.
	_horde._pos[b] = outside_b
	await _frames(2)
	var left_at: float = _time
	var hp_out: float = _horde._hp[b]
	await _wait(1.0)
	_check(group, "fuori dai triboli non prende più danno", is_equal_approx(_horde._hp[b], hp_out), "perso %.2f" % (hp_out - _horde._hp[b]))
	_check(group, "fuori, l'armatura rotta resta ancora un po'", _broken(b), "")
	await _wait(t.armor_break_seconds - (_time - left_at) + 0.5)
	_check(group, "dopo %.0f s dall'ultimo tribolo l'armatura rotta se ne va" % t.armor_break_seconds, not _broken(b) and _near(_probe(b), PROBE_DAMAGE), "stato %d" % _horde._status[b])
	# Dopo la durata i triboli non ci sono più.
	await _wait(t.duration - (_time - start) + 0.4)
	_horde._pos[b] = inside_b
	await _frames(2)
	var hp_late: float = _horde._hp[b]
	var hp_a: float = _horde._hp[a]
	await _wait(0.8)
	_check(group, "dopo %.0f s i triboli non ci sono più" % t.duration, is_equal_approx(_horde._hp[b], hp_late) and is_equal_approx(_horde._hp[a], hp_a), "persi %.2f e %.2f" % [hp_late - _horde._hp[b], hp_a - _horde._hp[a]])
	_check(group, "il bersaglio lontano non è mai stato toccato", is_equal_approx(_horde._hp[z], _horde.enemy_types[NEUTRAL].max_hp) and not _broken(z) and _horde._mark[z] == 0, "HP %.2f" % _horde._hp[z])


# --- Miasma -------------------------------------------------------------------

func _test_miasma() -> void:
	var group: String = "Miasma"
	await _clear()
	var t: TechniqueData = miasma
	var o: Vector2 = MIASMA_ORIGIN
	var half: float = t.angle_degrees * 0.5
	# Dentro: vicino, in fondo, di lato (entro l'apertura). Fuori: troppo di
	# lato, oltre la gittata, dietro.
	var inside: Array[Vector2] = [o + Vector2(1.5, 0.0), o + Vector2(t.attack_range - 0.6, 0.0), o + Vector2.from_angle(deg_to_rad(half - 7.0)) * 3.0]
	var outside: Array[Vector2] = [o + Vector2.from_angle(deg_to_rad(half + 25.0)) * 3.0, o + Vector2(t.attack_range + 1.2, 0.0), o + Vector2(-1.2, 1.2)]
	var spots: Array[Vector2] = []
	spots.append_array(inside)
	spots.append_array(outside)
	var ids: PackedInt32Array = _place(NEUTRAL, spots)
	var nature: int = _place(NATURE, [o + Vector2.from_angle(deg_to_rad(-20.0)) * 2.5] as Array[Vector2])[0]
	await _frames(2)
	var hp: PackedFloat32Array = _hps()
	var effects: int = _active()
	_launch(t, o, o, o + Vector2(t.attack_range, 0.0))
	var lost: PackedFloat32Array = _lost(hp)
	var in_ok: bool = true
	var mark_ok: bool = true
	var corrupt: int = _horde._type_index.get(corruption, -1)
	for k: int in inside.size():
		in_ok = in_ok and _near(lost[ids[k]], t.damage)
		mark_ok = mark_ok and _horde._mark[ids[k]] == corrupt
	var out_ok: bool = true
	for k: int in outside.size():
		var i: int = ids[inside.size() + k]
		out_ok = out_ok and is_zero_approx(lost[i]) and _horde._mark[i] == 0
	_check(group, "cono (%.0f°, gittata %.1f): tutti quelli dentro prendono %.1f" % [t.angle_degrees, t.attack_range, t.damage], in_ok, "persi %s" % _list(lost, ids))
	_check(group, "misure: troppo di lato, oltre la gittata e dietro non è preso nessuno", out_ok, "persi %s" % _list(lost, ids))
	_check(group, "segna tutti quelli dentro (segno della Corruzione per %.0f s)" % type_chart.mark_seconds, mark_ok and _horde._mark[nature] == corrupt and absf(_horde._mark_left[ids[0]] - type_chart.mark_seconds) <= TIME_TOLERANCE, "segni %s" % str(Array(ids).map(func(i: int) -> int: return _horde._mark[i])))
	# Il corrotto è lo stato (passo M19, risposta 1 di Davide), coi numeri della Corruzione.
	var corrupted_ok: bool = _corrupted(nature) and absf(_horde._corrupt_left[nature] - corruption.state_seconds) <= TIME_TOLERANCE
	for k: int in inside.size():
		corrupted_ok = corrupted_ok and _corrupted(ids[k]) and absf(_horde._corrupt_left[ids[k]] - corruption.state_seconds) <= TIME_TOLERANCE
	var outside_clean: bool = true
	for k: int in outside.size():
		outside_clean = outside_clean and not _corrupted(ids[inside.size() + k])
	_check(group, "corrompe tutti quelli dentro (lo stato corrotto per %.0f s), fuori nessuno" % corruption.state_seconds, corrupted_ok and outside_clean, "restano %s s" % str(Array(ids).map(func(i: int) -> float: return snappedf(_horde._corrupt_left[i], 0.01))))
	_check(group, "elemento Corruzione: il bersaglio di Natura resiste (x%.1f) e non va a terra" % type_chart.resistance_multiplier, _near(lost[nature], t.damage * type_chart.resistance_multiplier) and _horde._state[nature] != Horde.STATE_DOWNED, "perso %.2f, stato %d" % [lost[nature], _horde._state[nature]])
	_check(group, "effetto a schermo al lancio", _active() > effects, "%d effetti, prima %d" % [_active(), effects])
	# Il doppio taglio viene dallo stato corrotto: il segno della Corruzione da
	# solo (un colpo di Corruzione senza stato, come i graffi del tasso) non fa
	# prendere più danno.
	var corrupted_probe: float = _probe(ids[0])
	var plain_probe: float = _probe(ids[inside.size()])
	var marked_only: int = ids[inside.size() + 1]
	var mark_alone: AttackInfo = AttackInfo.new(0.0, corruption, false)
	mark_alone.single_target = true
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _horde._pos[marked_only], _horde._pos[marked_only], PROBE_RADIUS, mark_alone)
	var marked_probe: float = _probe(marked_only)
	_check(group, "i corrotti prendono +%d%% da tutto" % roundi(states.corrupted_damage_taken_bonus * 100.0), _near(corrupted_probe, PROBE_DAMAGE * (1.0 + states.corrupted_damage_taken_bonus)) and _near(plain_probe, PROBE_DAMAGE), "colpo di prova: %.2f, su chi non è corrotto %.2f" % [corrupted_probe, plain_probe])
	_check(group, "col solo segno della Corruzione (senza lo stato) nessun danno in più", _horde._mark[marked_only] == corrupt and not _corrupted(marked_only) and _near(marked_probe, PROBE_DAMAGE), "segno %d, colpo di prova %.2f" % [_horde._mark[marked_only], marked_probe])
	var nobody_down: bool = true
	for i: int in ids:
		nobody_down = nobody_down and _horde._state[i] != Horde.STATE_DOWNED
	_check(group, "nessuno a terra", nobody_down, "")


# --- Pose -----------------------------------------------------------------------

func _play_pose() -> void:
	await _wait_ready()
	var t: TechniqueData = [can_opener, caltrops, miasma][_pose - 1]
	match _pose:
		1:
			_place(NEUTRAL, [CAN_SPOT + Vector2(0.2, 0.1), CAN_SPOT + Vector2(-0.75, 0.6), CAN_SPOT + Vector2(1.25, 0.0), CAN_SPOT + Vector2(0.0, -1.9)] as Array[Vector2])
		2:
			_place(NEUTRAL, [CALTROPS_SPOT + Vector2(0.5, 0.3), CALTROPS_SPOT + Vector2(0.4, -1.3), CALTROPS_SPOT + Vector2(-1.2, 0.8), CALTROPS_SPOT + Vector2(3.2, 0.0)] as Array[Vector2])
		3:
			var o: Vector2 = MIASMA_ORIGIN
			_place(NEUTRAL, [o + Vector2(1.5, 0.0), o + Vector2(4.4, 0.0), o + Vector2.from_angle(deg_to_rad(28.0)) * 3.0, o + Vector2.from_angle(deg_to_rad(-20.0)) * 2.5, o + Vector2.from_angle(deg_to_rad(60.0)) * 3.0] as Array[Vector2])
	while true:
		_label.text = "Posa %d: %s" % [_pose, t.display_name]
		match _pose:
			1:
				_launch(t, MONSTER_SPOT, CAN_SPOT, CAN_SPOT)
			2:
				_launch(t, MONSTER_SPOT, CALTROPS_SPOT, CALTROPS_SPOT)
			3:
				_launch(t, MIASMA_ORIGIN, MIASMA_ORIGIN, MIASMA_ORIGIN + Vector2(t.attack_range, 0.0))
		await _wait(3.0)


# --- Aiuti ----------------------------------------------------------------------

# Aspetta che la camera abbia detto all'orda cosa inquadra (serve per far
# nascere i nemici).
func _wait_ready() -> void:
	var waited: int = 0
	while _horde._spawn_outline.is_empty() and waited < 300:
		await _frames(1)
		waited += 1
	await _frames(2)


# Lancia la mossa come farebbe la squadra col segnale technique_launched
# (slot 0, nessuna passiva).
func _launch(technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2) -> void:
	_combat.on_technique_launched(0, technique, origin, a, b)
	_fx.on_technique_launched(0, technique, origin, a, b)


# Fa nascere un bersaglio della specie kind in ogni punto. Risponde i loro
# posti nell'orda (restano gli stessi finché nessuno muore).
func _place(kind: int, points: Array[Vector2]) -> PackedInt32Array:
	var first: int = _horde._count
	_horde.spawn(points.size(), kind)
	var ids: PackedInt32Array = PackedInt32Array()
	for k: int in points.size():
		_horde._pos[first + k] = points[k]
		ids.append(first + k)
	return ids


# Toglie tutti i bersagli della prova prima.
func _clear() -> void:
	var kill: AttackInfo = AttackInfo.new(KILL_DAMAGE, null, false)
	kill.leaves_mark = false
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, Vector2.ZERO, Vector2.ZERO, 1000.0, kill)
	await _frames(3)
	_check("Pulizia", "nessun bersaglio rimasto", _horde._count == 0, "%d" % _horde._count)


# Un colpo di prova senza elemento sul bersaglio i: risponde quanto ha perso.
func _probe(i: int) -> float:
	var before: float = _horde._hp[i]
	var probe: AttackInfo = AttackInfo.new(PROBE_DAMAGE, null, false)
	probe.leaves_mark = false
	probe.single_target = true
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _horde._pos[i], _horde._pos[i], PROBE_RADIUS, probe)
	return before - _horde._hp[i]


func _corrupted(i: int) -> bool:
	return _horde._status[i] & Horde.STATUS_CORRUPTED != 0


func _broken(i: int) -> bool:
	return _horde._status[i] & Horde.STATUS_ARMOR_BROKEN != 0


func _hps() -> PackedFloat32Array:
	var hp: PackedFloat32Array = PackedFloat32Array()
	for i: int in _horde._count:
		hp.append(_horde._hp[i])
	return hp


func _lost(before: PackedFloat32Array) -> PackedFloat32Array:
	var lost: PackedFloat32Array = PackedFloat32Array()
	for i: int in before.size():
		lost.append(before[i] - _horde._hp[i])
	return lost


func _sum(values: PackedFloat32Array) -> float:
	var total: float = 0.0
	for v: float in values:
		total += v
	return total


func _list(values: PackedFloat32Array, ids: PackedInt32Array) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for i: int in ids:
		parts.append("%.2f" % values[i])
	return "[" + ", ".join(parts) + "]"


func _active() -> int:
	return _fx.active_count() + _vol.active_count()


func _set_speed(speed: float) -> void:
	_speed = speed
	_horde.on_sim_speed_changed(speed)
	_combat.on_sim_speed_changed(speed)
	_fx.on_sim_speed_changed(speed)
	_vol.on_sim_speed_changed(speed)


func _finish() -> void:
	var title: String = "Mosse d'inizio (Metallo e Corruzione)"
	if _failures.is_empty():
		print("%s: tutto come previsto (%d controlli)." % [title, _checks])
		_label.text = "%s: tutto come previsto (%d controlli)." % [title, _checks]
	else:
		print("%s: qualcosa non va (%d controlli su %d):" % [title, _failures.size(), _checks])
		for line: String in _failures:
			print("  - " + line)
		_label.text = "%s: %d controlli non vanno (vedi Output)" % [title, _failures.size()]
	if _quit_at_end:
		get_tree().quit()


func _check(group: String, what: String, ok: bool, detail: String) -> void:
	_checks += 1
	print("  [%s] %s: %s (%s)" % ["ok" if ok else "NO", group, what, detail])
	if not ok:
		_failures.append("%s: %s (%s)" % [group, what, detail])


func _near(value: float, expected: float) -> bool:
	return absf(value - expected) <= TOLERANCE * maxf(absf(expected), 1.0)


func _wait(seconds: float) -> void:
	var end: float = _time + seconds
	while _time < end:
		await get_tree().process_frame


func _frames(count: int) -> void:
	for n: int in count:
		await get_tree().process_frame
