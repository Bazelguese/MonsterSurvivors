extends CanvasLayer
## Scena di prova del passo 18: gli stati dei nemici (bruciatura,
## sanguinamento, terrore, Corruzione).
## Fa da combattimento: chiede all'orda colpi ad area che portano gli stati,
## come farebbero le tecniche. Prima fa da sola una serie di prove, una alla
## volta, ognuna con un gruppo di nemici nuovo; alla fine scrive
## "Stati dei nemici: tutto come previsto" oppure cosa no. Poi i nemici
## continuano ad arrivare e gli stati si danno coi tasti, attorno al cursore:
## 1 bruciatura, 2 sanguinamento, 3 terrore, 4 segno della Corruzione,
## 5 altri nemici, F tempo rallentato come in Focus.
## Misura tutto con i segnali dell'orda (colpi, nemici sconfitti, danno al
## domatore, bruciature finite) e con la sua funzione di domanda
## nearest_enemy_position: non legge i dati dell'orda.

## I colpi di prova, come li chiederebbe il combattimento.
signal area_damage_requested(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo)

## Tolleranza sui tempi (secondi di gioco) e sui danni.
const TIME_TOLERANCE: float = 0.15
const DAMAGE_TOLERANCE: float = 0.01

@export var horde: Horde
@export var tamer: Tamer
## La tabella degli elementi: serve a controllare che la Corruzione non faccia knockdown.
@export var type_chart: TypeChart
## Gli stessi numeri che usa l'orda.
@export var states_config: EnemyStatesConfig
## Quanti nemici per ogni prova, e quanti secondi aspettare che arrivino dal domatore.
@export var group_size: int = 10
@export var arrive_seconds: float = 7.0
## Raggio dei colpi di prova attorno al domatore (prende tutto il gruppo arrivato).
@export var hit_radius: float = 4.0
## Vita e colpo dei nemici di prova (devono essere quelli dei loro dati).
@export var enemy_hp: float = 30.0
@export var enemy_attack: float = 4.0
## I numeri delle prove: bruciatura e sanguinamento che uccidono (danno al
## secondo per secondi), bruciatura breve che finisce, bruciatura per sempre,
## terrore, danno del colpo per misurare la Corruzione.
@export var lethal_dps: float = 10.0
@export var lethal_seconds: float = 5.0
@export var short_dps: float = 2.0
@export var short_seconds: float = 2.0
@export var endless_dps: float = 5.0
@export var terror_seconds: float = 4.0
@export var probe_damage: float = 10.0
## Il rallentamento usato nella prova del sanguinamento (come in Focus).
@export var slow_sim_speed: float = 0.5
## Raggio dei colpi dati coi tasti.
@export var key_radius: float = 3.0

enum Phase { BURN_KILL, BURN_SHORT, BLEED, TERROR, FLEE_POINT, CORRUPT_TAKEN, CORRUPT_DEALT, SHOW, STRESS, FREE }
const PHASE_NAMES: PackedStringArray = ["bruciatura che uccide", "bruciatura che finisce, poi per sempre", "sanguinamento (tempo a metà)", "terrore", "terrore con un punto da cui fuggire", "Corruzione: prende più danno", "Corruzione: fa più danno al domatore", "tutti gli stati insieme", "300 nemici con tutti gli stati", "prova libera"]

var _label: Label
var _phase: Phase = Phase.BURN_KILL
var _phase_time: float = 0.0  # secondi di gioco dall'inizio della prova
var _real_time: float = 0.0  # secondi veri dall'inizio della prova
var _step: int = 0  # a che punto della prova siamo
var _step_time: float = 0.0  # secondi di gioco dall'ultimo colpo dato
var _sim_speed: float = 1.0
var _failures: PackedStringArray = PackedStringArray()
var _reported: bool = false
var _free_spawn_left: float = 0.0

# Misure, azzerate a ogni prova.
var _enemy_count: int = 0
var _defeated: int = 0
var _defeated_at_start: int = -1
var _death_times: PackedFloat32Array = PackedFloat32Array()  # secondi dall'ultimo colpo
var _hit_count: int = 0  # nemici toccati dall'ultimo colpo
var _hit_amounts: PackedFloat32Array = PackedFloat32Array()
var _hit_amounts_before: PackedFloat32Array = PackedFloat32Array()  # le misure di prima del segno
var _burn_ends: int = 0
var _burn_deaths: int = 0
var _burn_end_times: PackedFloat32Array = PackedFloat32Array()
var _burn_max_hp_ok: bool = true
var _knockdowns: int = 0
var _tamer_damage: float = 0.0
var _tamer_hits: PackedFloat32Array = PackedFloat32Array()
var _nearest_to_tamer: float = 0.0
var _tamer_pos: Vector2 = Vector2.ZERO
var _flee_point: Vector2 = Vector2.ZERO
var _process_ms: PackedFloat32Array = PackedFloat32Array()
var _last_ticks: int = 0


func _ready() -> void:
	_label = Label.new()
	_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_label.position.x = 16.0
	_label.offset_bottom = -16.0
	_label.add_theme_font_size_override(&"font_size", 22)
	_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_label.add_theme_constant_override(&"outline_size", 6)
	add_child(_label)
	horde.enemy_count_changed.connect(func(count: int) -> void: _enemy_count = count)
	horde.enemies_defeated.connect(_on_enemies_defeated)
	horde.enemies_hit.connect(_on_enemies_hit)
	horde.burns_ended.connect(_on_burns_ended)
	horde.enemies_knocked_down.connect(func(count: int) -> void: _knockdowns += count)
	horde.tamer_hit.connect(_on_tamer_hit)
	horde.threat_updated.connect(_on_threat_updated)
	tamer.position_changed.connect(func(p: Vector3) -> void: _tamer_pos = Vector2(p.x, p.z))
	_check_chart()
	# Da riga di comando si può partire da un'altra prova: -- --phase=8 (la prima è la 1).
	var first: Phase = Phase.BURN_KILL
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--phase="):
			first = clampi(arg.trim_prefix("--phase=").to_int() - 1, 0, Phase.FREE) as Phase
	_start_phase(first)


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	var center: Vector2 = _cursor_on_ground()
	match key.physical_keycode:
		KEY_1:
			_hit_states(center, key_radius, 0.0, null, lethal_dps * 0.3, lethal_seconds, 0.0, 0.0, 0.0)
		KEY_2:
			_hit_states(center, key_radius, 0.0, null, 0.0, 0.0, lethal_dps * 0.3, lethal_seconds, 0.0)
		KEY_3:
			_hit_states(center, key_radius, 0.0, null, 0.0, 0.0, 0.0, 0.0, terror_seconds)
		KEY_4:
			_hit_states(center, key_radius, 0.0, states_config.corruption_element, 0.0, 0.0, 0.0, 0.0, 0.0)
		KEY_5:
			horde.spawn(group_size * 2, randi() % 2)
		KEY_F:
			_set_sim_speed(1.0 if _sim_speed < 1.0 else 0.15)


func _process(delta: float) -> void:
	var sim_delta: float = delta * _sim_speed
	_phase_time += sim_delta
	_step_time += sim_delta
	_real_time += delta
	match _phase:
		Phase.BURN_KILL:
			_run_burn_kill()
		Phase.BURN_SHORT:
			_run_burn_short()
		Phase.BLEED:
			_run_bleed()
		Phase.TERROR:
			_run_terror()
		Phase.FLEE_POINT:
			_run_flee_point()
		Phase.CORRUPT_TAKEN:
			_run_corrupt_taken()
		Phase.CORRUPT_DEALT:
			_run_corrupt_dealt()
		Phase.SHOW:
			_run_show()
		Phase.STRESS:
			_run_stress()
		Phase.FREE:
			_free_spawn_left -= sim_delta
			if _free_spawn_left <= 0.0:
				_free_spawn_left = 5.0
				if _enemy_count < 120:
					horde.spawn(group_size * 2, randi() % 2)
	_update_label()


# --- Le prove ---------------------------------------------------------------

# Bruciatura che uccide: un colpo solo, poi i nemici restano fuori da ogni
# area e muoiono dopo vita / danno al secondo.
func _run_burn_kill() -> void:
	if _step == 0 and _phase_time >= arrive_seconds:
		_hit_states(_tamer_pos, hit_radius, 0.0, null, lethal_dps, lethal_seconds, 0.0, 0.0, 0.0)
		_step = 1
	elif _step == 1 and _step_time >= enemy_hp / lethal_dps + 1.0:
		var expected: float = enemy_hp / lethal_dps
		print("Bruciatura: colpiti %d di %d; morti %d, tra %.2f e %.2f s dal colpo (attesi %.2f s); bruciature finite con la morte: %d, scadute: %d." % [_hit_count, group_size, _death_times.size(), _min(_death_times), _max(_death_times), expected, _burn_deaths, _burn_ends - _burn_deaths])
		_expect(_hit_count == group_size, "bruciatura: il colpo non ha preso tutto il gruppo (%d di %d)" % [_hit_count, group_size])
		_expect(_death_times.size() == group_size, "bruciatura: morti %d invece di %d" % [_death_times.size(), group_size])
		_expect(_all_near(_death_times, expected), "bruciatura: i nemici non sono morti dopo %.2f s" % expected)
		_expect(_burn_deaths == group_size and _burn_ends == group_size, "bruciatura: il segnale di fine bruciatura (morte) è arrivato %d volte invece di %d" % [_burn_deaths, group_size])
		_expect(_burn_max_hp_ok, "bruciatura: la vita massima nel segnale non è %.0f" % enemy_hp)
		_next_phase()


# Bruciatura breve: finisce senza uccidere e lo segnala. Poi una bruciatura
# per sempre, che non scade mai e uccide.
func _run_burn_short() -> void:
	if _step == 0 and _phase_time >= arrive_seconds:
		_hit_states(_tamer_pos, hit_radius, 0.0, null, short_dps, short_seconds, 0.0, 0.0, 0.0)
		_step = 1
	elif _step == 1 and _step_time >= short_seconds + 1.0:
		print("Bruciatura breve: colpiti %d; finite %d (con la morte %d), tra %.2f e %.2f s dal colpo (attese %.2f s); morti %d." % [_hit_count, _burn_ends, _burn_deaths, _min(_burn_end_times), _max(_burn_end_times), short_seconds, _death_times.size()])
		_expect(_burn_ends == group_size and _burn_deaths == 0, "bruciatura breve: il segnale di fine è arrivato %d volte (%d con la morte) invece di %d" % [_burn_ends, _burn_deaths, group_size])
		_expect(_all_near(_burn_end_times, short_seconds), "bruciatura breve: non è finita dopo %.2f s" % short_seconds)
		_expect(_death_times.is_empty(), "bruciatura breve: sono morti %d nemici" % _death_times.size())
		_reset_measures()
		_hit_states(_tamer_pos, hit_radius, 0.0, null, endless_dps, INF, 0.0, 0.0, 0.0)
		_step = 2
	elif _step == 2 and _step_time >= (enemy_hp - short_dps * short_seconds) / endless_dps + 1.0:
		var expected: float = (enemy_hp - short_dps * short_seconds) / endless_dps
		print("Bruciatura per sempre: morti %d, tra %.2f e %.2f s (attesi %.2f s); finite prima della morte: %d." % [_death_times.size(), _min(_death_times), _max(_death_times), expected, _burn_ends - _burn_deaths])
		_expect(_burn_ends == _burn_deaths, "bruciatura per sempre: è scaduta %d volte" % (_burn_ends - _burn_deaths))
		_expect(_death_times.size() == group_size and _all_near(_death_times, expected), "bruciatura per sempre: i nemici non sono morti dopo %.2f s" % expected)
		_expect(_burn_deaths == group_size, "bruciatura per sempre: il segnale di morte bruciando è arrivato %d volte" % _burn_deaths)
		_next_phase()


# Sanguinamento, col tempo di gioco a metà: muoiono dopo vita / danno al
# secondo in secondi di gioco (il doppio in secondi veri), e niente segnale
# di fine bruciatura.
func _run_bleed() -> void:
	if _step == 0 and _phase_time >= arrive_seconds:
		_set_sim_speed(slow_sim_speed)
		_hit_states(_tamer_pos, hit_radius, 0.0, null, 0.0, 0.0, lethal_dps, lethal_seconds, 0.0)
		_real_time = 0.0
		_step = 1
	elif _step == 1 and _step_time >= enemy_hp / lethal_dps + 1.0:
		var expected: float = enemy_hp / lethal_dps
		print("Sanguinamento: colpiti %d; morti %d, tra %.2f e %.2f s di gioco dal colpo (attesi %.2f; secondi veri %.2f); segnali di fine bruciatura: %d." % [_hit_count, _death_times.size(), _min(_death_times), _max(_death_times), expected, _real_time, _burn_ends])
		_expect(_death_times.size() == group_size and _all_near(_death_times, expected), "sanguinamento: i nemici non sono morti dopo %.2f s di gioco" % expected)
		_expect(_burn_ends == 0, "sanguinamento: è arrivato il segnale della bruciatura")
		_set_sim_speed(1.0)
		_next_phase()


# Terrore: chi colpiva il domatore smette, scappa, e dopo torna a colpire.
func _run_terror() -> void:
	if _step == 0 and _phase_time >= arrive_seconds:
		_tamer_damage = 0.0
		_step_time = 0.0
		_step = 1
	elif _step == 1 and _step_time >= 2.0:
		print("Terrore: prima del colpo i nemici hanno fatto %.0f di danno al domatore in 2 s." % _tamer_damage)
		_expect(_tamer_damage > 0.0, "terrore: i nemici non colpivano il domatore neanche prima")
		_hit_states(_tamer_pos, hit_radius, 0.0, null, 0.0, 0.0, 0.0, 0.0, terror_seconds)
		_tamer_damage = 0.0
		_step = 2
	elif _step == 2 and _step_time >= terror_seconds - 0.2:
		print("Terrore: colpiti %d; in %.1f s di terrore danno al domatore %.0f; il più vicino ora è a %.1f unità." % [_hit_count, terror_seconds, _tamer_damage, _nearest_to_tamer])
		_expect(_tamer_damage == 0.0, "terrore: i terrorizzati hanno colpito il domatore (%.0f)" % _tamer_damage)
		_expect(_nearest_to_tamer > hit_radius * 2.0, "terrore: i terrorizzati non si sono allontanati (il più vicino è a %.1f)" % _nearest_to_tamer)
		_tamer_damage = 0.0
		_step = 3
	elif _step == 3 and _step_time >= terror_seconds + 7.0:
		print("Terrore finito: i nemici sono tornati e hanno fatto %.0f di danno al domatore." % _tamer_damage)
		_expect(_tamer_damage > 0.0, "terrore: finito il terrore i nemici non sono tornati a colpire")
		_next_phase()


# Terrore con un punto da cui fuggire (l'esca-luce della tartaruga, più avanti):
# i terrorizzati si allontanano dal domatore e da quel punto.
func _run_flee_point() -> void:
	if _step == 0 and _phase_time >= arrive_seconds:
		_flee_point = _tamer_pos + Vector2(hit_radius, 0.0)
		horde.on_flee_point_changed(true, _flee_point)
		_hit_states(_tamer_pos, hit_radius, 0.0, null, 0.0, 0.0, 0.0, 0.0, terror_seconds)
		_step = 1
	elif _step == 1 and _step_time >= terror_seconds - 0.5:
		var near_point: Vector2 = horde.nearest_enemy_position(_flee_point, 1000.0)
		var distance: float = near_point.distance_to(_flee_point) if near_point.is_finite() else INF
		print("Punto da cui fuggire: il nemico più vicino al punto è a %.1f unità, il più vicino al domatore a %.1f." % [distance, _nearest_to_tamer])
		_expect(distance > hit_radius * 2.0 and _nearest_to_tamer > hit_radius * 2.0, "terrore: i nemici non scappano anche dal punto (%.1f) e dal domatore (%.1f)" % [distance, _nearest_to_tamer])
		horde.on_flee_point_changed(false, Vector2.ZERO)
		_next_phase()


# Corruzione, danno preso: lo stesso colpo senza elemento prima e dopo il segno.
func _run_corrupt_taken() -> void:
	if _step == 0 and _phase_time >= arrive_seconds:
		_hit_states(_tamer_pos, hit_radius, probe_damage, null, 0.0, 0.0, 0.0, 0.0, 0.0)
		_step = 1
	elif _step == 1 and _step_time >= 0.2:
		var before: PackedFloat32Array = _hit_amounts.duplicate()
		_hit_amounts.clear()
		# Il segno: un colpo di Corruzione che può mandare a terra, come una tecnica.
		var mark: AttackInfo = AttackInfo.new(0.0, states_config.corruption_element, true)
		area_damage_requested.emit(TechniqueData.Shape.CIRCLE, _tamer_pos, _tamer_pos, hit_radius, mark)
		_hit_states(_tamer_pos, hit_radius, probe_damage, null, 0.0, 0.0, 0.0, 0.0, 0.0)
		_step_time = 0.0
		_step = 2
		_hit_amounts_before = before
		_knockdowns = 0
	elif _step == 2 and _step_time >= 0.2:
		var corrupted: float = probe_damage * (1.0 + states_config.corrupted_damage_taken_bonus)
		var after: PackedFloat32Array = PackedFloat32Array()
		for amount: float in _hit_amounts:
			if amount > 0.0:
				after.append(amount)
		print("Corruzione: colpo da %.1f, prima del segno %.2f-%.2f (%d nemici), col segno %.2f-%.2f (%d nemici, attesi %.2f); knockdown dal colpo di Corruzione: %d." % [probe_damage, _min(_hit_amounts_before), _max(_hit_amounts_before), _hit_amounts_before.size(), _min(after), _max(after), after.size(), corrupted, _knockdowns])
		_expect(_hit_amounts_before.size() == group_size and _all_near(_hit_amounts_before, probe_damage, DAMAGE_TOLERANCE), "Corruzione: senza segno il colpo non fa %.1f" % probe_damage)
		_expect(after.size() == group_size and _all_near(after, corrupted, DAMAGE_TOLERANCE), "Corruzione: col segno il colpo non fa %.2f" % corrupted)
		_expect(_knockdowns == 0, "Corruzione: il suo colpo ha mandato a terra %d nemici" % _knockdowns)
		_next_phase()


# Corruzione, danno fatto: un nemico solo, così ogni colpo al domatore si
# legge da solo. Il segno si rinnova ogni 2 secondi.
func _run_corrupt_dealt() -> void:
	if _step == 0 and _phase_time >= arrive_seconds:
		_tamer_hits.clear()
		_step_time = 0.0
		_step = 1
	elif _step == 1 and _step_time >= 3.5:
		_hit_amounts_before = _tamer_hits.duplicate()
		_tamer_hits.clear()
		_corrupt_around_tamer()
		_step = 2
	elif _step == 2:
		if _step_time >= 2.0:
			_corrupt_around_tamer()
			_step = 3
	elif _step == 3 and _step_time >= 2.0:
		var corrupted: float = enemy_attack * (1.0 + states_config.corrupted_damage_dealt_bonus)
		var after: PackedFloat32Array = _tamer_hits
		print("Corruzione: colpi al domatore senza segno %s, col segno %s (attesi %.1f e %.1f)." % [_amounts_text(_hit_amounts_before), _amounts_text(_tamer_hits), enemy_attack, corrupted])
		_expect(not _hit_amounts_before.is_empty() and _all_near(_hit_amounts_before, enemy_attack, DAMAGE_TOLERANCE), "Corruzione: senza segno il colpo al domatore non fa %.1f" % enemy_attack)
		_expect(not after.is_empty() and _all_near(after, corrupted, DAMAGE_TOLERANCE), "Corruzione: col segno il colpo al domatore non fa %.1f" % corrupted)
		_next_phase()


# Tutti gli stati insieme, per guardarli: quattro spicchi attorno al domatore.
func _run_show() -> void:
	if _step == 0 and _phase_time >= arrive_seconds:
		_show_cones()
		_step = 1
	elif _step == 1 and _step_time >= 3.0:
		_show_cones()
		_step = 2
	elif _step == 2 and _step_time >= 3.0:
		_next_phase()


func _show_cones() -> void:
	var length: float = hit_radius + 1.0
	for k: int in 4:
		var direction: Vector2 = Vector2.from_angle(k * PI * 0.5 + PI * 0.25)
		var attack: AttackInfo = AttackInfo.new(0.0, null, false)
		match k:
			0:
				attack.burn_damage_per_second = 0.5
				attack.burn_seconds = INF
			1:
				attack.bleed_damage_per_second = 0.5
				attack.bleed_seconds = 10.0
			2:
				attack.terror_seconds = 1.5
			3:
				attack.attack_type = states_config.corruption_element
		area_damage_requested.emit(TechniqueData.Shape.CONE, _tamer_pos, _tamer_pos + direction * length, 90.0, attack)
	_step_time = 0.0


# 300 nemici con tutti gli stati (a turno): quanto tempo prende un frame.
func _run_stress() -> void:
	if _step == 0:
		horde.spawn(300 - _enemy_count, -1)
		_step = 1
	elif _step == 1 and _phase_time >= 2.0:
		for k: int in 4:
			var attack: AttackInfo = AttackInfo.new(0.0, states_config.corruption_element if k == 3 else null, false)
			attack.burn_damage_per_second = 0.1 if k == 0 else 0.0
			attack.burn_seconds = 30.0 if k == 0 else 0.0
			attack.bleed_damage_per_second = 0.1 if k == 1 else 0.0
			attack.bleed_seconds = 30.0 if k == 1 else 0.0
			attack.terror_seconds = 2.0 if k == 2 else 0.0
			var direction: Vector2 = Vector2.from_angle(k * PI * 0.5)
			area_damage_requested.emit(TechniqueData.Shape.CONE, _tamer_pos, _tamer_pos + direction * 100.0, 90.0, attack)
		_process_ms.clear()
		_last_ticks = Time.get_ticks_usec()
		_step = 2
	elif _step == 2:
		# Tempo vero fra un frame e l'altro: tutto il gioco, non solo l'orda.
		var now: int = Time.get_ticks_usec()
		_process_ms.append((now - _last_ticks) / 1000.0)
		_last_ticks = now
		if _step_time >= 3.0:
			var total: float = 0.0
			for ms: float in _process_ms:
				total += ms
			print("300 nemici con tutti gli stati: %d nemici, frame (tutta la logica) in media %.2f ms, al massimo %.2f ms." % [_enemy_count, total / maxi(_process_ms.size(), 1), _max(_process_ms)])
			_next_phase()


# --- Pezzi comuni -----------------------------------------------------------


func _start_phase(phase: Phase) -> void:
	_phase = phase
	_phase_time = 0.0
	_step = 0
	_step_time = 0.0
	_reset_measures()
	if phase == Phase.FREE:
		_report()
		return
	if phase == Phase.STRESS:
		return
	var amount: int = 1 if phase == Phase.CORRUPT_DEALT else group_size
	if phase == Phase.SHOW:
		amount = group_size * 4
	# Metà dischi e metà sprite, per vedere tutti e due i disegni.
	horde.spawn(int(amount / 2.0), 0)
	horde.spawn(amount - int(amount / 2.0), 1)
	print("Prova: %s (%d nemici)." % [PHASE_NAMES[phase], amount])


# Toglie i nemici della prova e passa alla successiva (poco dopo, così i
# segnali di questi nemici non finiscono nelle misure di quella dopo).
func _next_phase() -> void:
	area_damage_requested.emit(TechniqueData.Shape.CIRCLE, _tamer_pos, _tamer_pos, 1000.0, AttackInfo.new(100000.0, null, false))
	var next: Phase = (_phase + 1) as Phase
	_step = -1  # la prova finita non fa più niente
	get_tree().create_timer(0.5, true, false, true).timeout.connect(_start_phase.bind(next))


func _reset_measures() -> void:
	_defeated_at_start = _defeated
	_death_times.clear()
	_hit_count = 0
	_hit_amounts.clear()
	_burn_ends = 0
	_burn_deaths = 0
	_burn_end_times.clear()
	_burn_max_hp_ok = true
	_knockdowns = 0
	_tamer_damage = 0.0
	_tamer_hits.clear()


# Un colpo ad area con gli stati dati. Il tempo delle misure riparte da qui.
func _hit_states(center: Vector2, radius: float, damage: float, element: TypeData, burn_dps: float, burn_seconds: float, bleed_dps: float, bleed_seconds: float, terror: float) -> void:
	var attack: AttackInfo = AttackInfo.new(damage, element, false)
	attack.burn_damage_per_second = burn_dps
	attack.burn_seconds = burn_seconds
	attack.bleed_damage_per_second = bleed_dps
	attack.bleed_seconds = bleed_seconds
	attack.terror_seconds = terror
	_hit_count = 0
	_hit_amounts.clear()
	_step_time = 0.0
	area_damage_requested.emit(TechniqueData.Shape.CIRCLE, center, center, radius, attack)


func _corrupt_around_tamer() -> void:
	area_damage_requested.emit(TechniqueData.Shape.CIRCLE, _tamer_pos, _tamer_pos, hit_radius, AttackInfo.new(0.0, states_config.corruption_element, false))
	_step_time = 0.0


func _set_sim_speed(speed: float) -> void:
	_sim_speed = speed
	horde.on_sim_speed_changed(speed)


# La Corruzione non fa mai knockdown: nessun elemento le è debole.
func _check_chart() -> void:
	var corruption: TypeData = states_config.corruption_element
	var weak: PackedStringArray = PackedStringArray()
	for element: TypeData in type_chart.elements():
		var defender: Array[TypeData] = [element]
		if type_chart.hits_weakness(corruption, defender):
			weak.append(element.display_name)
	print("Tabella: elementi deboli alla Corruzione: %s." % ("nessuno" if weak.is_empty() else ", ".join(weak)))
	_expect(weak.is_empty(), "la Corruzione prende la debolezza di: %s" % ", ".join(weak))


func _expect(ok: bool, failure: String) -> void:
	if not ok:
		_failures.append(failure)
		print("  NO: " + failure)


func _report() -> void:
	if _reported:
		return
	_reported = true
	if _failures.is_empty():
		print("Stati dei nemici: tutto come previsto.")
	else:
		print("Stati dei nemici: %d controlli non tornano:" % _failures.size())
		for failure: String in _failures:
			print("  - " + failure)


func _all_near(values: PackedFloat32Array, expected: float, tolerance: float = TIME_TOLERANCE) -> bool:
	if values.is_empty():
		return false
	for value: float in values:
		if absf(value - expected) > tolerance:
			return false
	return true


func _min(values: PackedFloat32Array) -> float:
	var best: float = INF
	for value: float in values:
		best = minf(best, value)
	return best if not values.is_empty() else 0.0


func _max(values: PackedFloat32Array) -> float:
	var best: float = -INF
	for value: float in values:
		best = maxf(best, value)
	return best if not values.is_empty() else 0.0


func _amounts_text(values: PackedFloat32Array) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for value: float in values:
		parts.append("%.1f" % value)
	return "[" + ", ".join(parts) + "]"


func _cursor_on_ground() -> Vector2:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return _tamer_pos
	var mouse: Vector2 = get_viewport().get_mouse_position()
	var from: Vector3 = camera.project_ray_origin(mouse)
	var direction: Vector3 = camera.project_ray_normal(mouse)
	if absf(direction.y) < 0.0001:
		return _tamer_pos
	var hit: Vector3 = from - direction * (from.y / direction.y)
	return Vector2(hit.x, hit.z)


func _update_label() -> void:
	var lines: PackedStringArray = PackedStringArray()
	lines.append("Prova: %s" % PHASE_NAMES[_phase])
	lines.append("Nemici: %d   Sconfitti: %d" % [_enemy_count, _defeated])
	lines.append("Bruciature finite: %d (con la morte %d)" % [_burn_ends, _burn_deaths])
	if _reported:
		lines.append("Controlli: " + ("tutto come previsto" if _failures.is_empty() else "%d non tornano (vedi Output)" % _failures.size()))
	lines.append("Attorno al cursore: 1 bruciatura, 2 sanguinamento, 3 terrore, 4 Corruzione")
	lines.append("5 altri nemici   F tempo rallentato" + (" (acceso)" if _sim_speed < 1.0 else ""))
	_label.text = "\n".join(lines)


# --- Segnali dell'orda ------------------------------------------------------

func _on_enemies_defeated(total: int) -> void:
	var newly: int = total - _defeated
	_defeated = total
	for k: int in newly:
		_death_times.append(_step_time)


func _on_enemies_hit(positions: PackedVector2Array, amounts: PackedFloat32Array, _colors: PackedColorArray, _weak: PackedByteArray) -> void:
	_hit_count += positions.size()
	_hit_amounts.append_array(amounts)


func _on_burns_ended(positions: PackedVector2Array, max_hps: PackedFloat32Array, died: PackedByteArray, _sources: PackedInt32Array, _elites: PackedByteArray) -> void:
	for k: int in positions.size():
		_burn_ends += 1
		_burn_end_times.append(_step_time)
		if died[k] == 1:
			_burn_deaths += 1
		if absf(max_hps[k] - enemy_hp) > DAMAGE_TOLERANCE:
			_burn_max_hp_ok = false


func _on_tamer_hit(damage: float) -> void:
	_tamer_damage += damage
	_tamer_hits.append(damage)


func _on_threat_updated(has_enemies: bool, nearest_to_tamer: Vector2, _side_counts: PackedInt32Array, _strongest: Vector2, _densest: Vector2) -> void:
	_nearest_to_tamer = nearest_to_tamer.distance_to(_tamer_pos) if has_enemies else INF
