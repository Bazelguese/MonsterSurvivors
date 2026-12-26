extends Control
## Prova del passo V2 della vita dei mostri: il sistema MonsterHealth da solo,
## con colpi finti (non è ancora collegato al gioco).
## In alto i controlli automatici; sotto una prova a mano con tre mostri:
##   1, 2, 3        colpisci quel mostro (colpo di Fuoco fisico da 20)
##   Q, W, E        colpo enorme: lo manda a terra
##   tieni premuto Spazio   il domatore sta accanto al mostro 1 (lo rialza in 2 s)
##   L              il mostro 1 sale di livello (vita piena)
## Opzioni dopo "--":
##   --quit-at-end   si chiude dopo i controlli (codice 1 se qualcosa non va)

const STATS: MonsterStatsConfig = preload("res://data/config/monster_stats.tres")
const HEALTH: MonsterHealthConfig = preload("res://data/config/monster_health.tres")
const FURETTO: MonsterData = preload("res://data/monsters/furetto_mascherato.tres")
const MEDUSA: MonsterData = preload("res://data/monsters/medusa_ciclope.tres")
const TARTARUGA: MonsterData = preload("res://data/monsters/tartaruga_cyborg.tres")
const FIRE: TypeData = preload("res://data/types/fire.tres")
const LIGHTNING: TypeData = preload("res://data/types/lightning.tres")
const POSITIONS: PackedVector2Array = [Vector2(5, 0), Vector2(0, 2), Vector2(-5, 0)]
const STEP: float = 0.1
const TOLERANCE: float = 0.01
const MANUAL_HIT: float = 20.0
const BIG_HIT: float = 10000.0

var _checks: int = 0
var _failed: int = 0
var _lines: PackedStringArray = []
var _events: Array = []  # [nome, argomenti] dei segnali del sistema in prova

var _live: MonsterHealth
var _live_label: Label
var _live_progress: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]  # (da solo, domatore)


func _ready() -> void:
	_run_checks()
	var summary: String = "Vita dei mostri, il sistema: %s (%d controlli%s)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed]
	print(summary)
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)
		return
	_build_view(summary)


# --- Controlli automatici ---------------------------------------------------

func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failed += 1
	var line: String = ("[ok] " if ok else "[NO] ") + what
	print(line)
	_lines.append(line)


func _near(a: float, b: float) -> bool:
	return absf(a - b) <= TOLERANCE


func _new_system() -> MonsterHealth:
	var system := MonsterHealth.new()
	system.config = HEALTH
	add_child(system)
	system.set_process(false)  # nelle prove il tempo lo fa passare advance() (dopo add_child: entrando nella scena Godot lo riaccende)
	_events.clear()
	system.monster_damaged.connect(func(m: int, amount: float, matchup: int) -> void: _events.append(["damaged", m, amount, matchup]))
	system.monster_knocked_out.connect(func(m: int) -> void: _events.append(["down", m]))
	system.monster_revived.connect(func(m: int, by_tamer: bool) -> void: _events.append(["revived", m, by_tamer]))
	system.all_knocked_out.connect(func() -> void: _events.append(["all_down"]))
	var squad: Array[MonsterData] = [FURETTO, MEDUSA, TARTARUGA]
	for i: int in squad.size():
		_send_vitals(system, i, squad[i], 0.0)
	system.on_monster_positions_changed(POSITIONS)
	system.on_tamer_position_changed(Vector3.ZERO)
	return system


static func _send_vitals(system: MonsterHealth, i: int, data: MonsterData, growth: float) -> void:
	system.on_vitals_changed(i, STATS.max_life(data.life, growth), STATS.defense_share(data.defense, growth), STATS.defense_share(data.magic_defense, growth), data.elements())


func _count(name: String) -> int:
	var n: int = 0
	for e: Array in _events:
		if e[0] == name:
			n += 1
	return n


func _last(name: String) -> Array:
	for k: int in range(_events.size() - 1, -1, -1):
		if _events[k][0] == name:
			return _events[k]
	return []


func _wait(system: MonsterHealth, seconds: float) -> void:
	var steps: int = roundi(seconds / STEP)
	for k: int in steps:
		system.advance(STEP)


func _run_checks() -> void:
	_check_start_and_damage()
	_check_knockout_and_self_revive()
	_check_tamer_revive()
	_check_regen()
	_check_full_life()
	_check_all_down()
	_check_sim_speed()


func _check_start_and_damage() -> void:
	var s: MonsterHealth = _new_system()
	_check(_near(s.life_of(0), 70.0) and _near(s.life_of(1), 55.0) and _near(s.life_of(2), 110.0), "si parte con la vita piena: furetto 70, medusa 55, tartaruga 110")
	# Difesa alla League of Legends: il danno si moltiplica per 100 / (100 + punti), 20 punti per valore.
	s.on_monster_struck(0, 15.0, FIRE, true)
	var hit: Array = _last("damaged")
	_check(_near(s.life_of(0), 70.0 - 15.0 * 100.0 / 140.0) and not hit.is_empty() and _near(hit[2], 15.0 * 100.0 / 140.0) and hit[3] == 0, "colpo di Fuoco fisico da 15 sul furetto: neutro, Difesa 2 (40 punti, x100/140), toglie 10,7 (vita %.1f)" % s.life_of(0))
	s.on_monster_struck(1, 15.0, LIGHTNING, false)
	hit = _last("damaged")
	_check(_near(s.life_of(1), 55.0 - 22.5 * 100.0 / 180.0) and hit[3] > 0, "colpo di Fulmine magico da 15 sulla medusa: debole (x1,5), Difesa magica 4 (80 punti, x100/180), toglie 12,5 (vita %.1f)" % s.life_of(1))
	s.on_monster_struck(2, 15.0, FIRE, true)
	hit = _last("damaged")
	_check(_near(s.life_of(2), 110.0 - 11.25) and hit[3] > 0, "lo stesso colpo di Fuoco sulla tartaruga (Metallo, debole al Fuoco, Difesa 5 = 100 punti): x1,5 e metà, toglie 11,25 (vita %.2f)" % s.life_of(2))
	s.queue_free()


func _check_knockout_and_self_revive() -> void:
	var s: MonsterHealth = _new_system()
	s.on_monster_struck(1, BIG_HIT, FIRE, true)
	_check(s.is_down(1) and _near(s.life_of(1), 0.0) and _count("down") == 1, "un colpo enorme manda a terra la medusa, con la vita a zero")
	s.on_monster_struck(1, 15.0, FIRE, true)
	_check(_count("damaged") == 1, "un mostro a terra non si colpisce più")
	_wait(s, 9.9)
	_check(s.is_down(1), "dopo 9,9 secondi è ancora a terra")
	_wait(s, 0.2)
	var up: Array = _last("revived")
	_check(not s.is_down(1) and not up.is_empty() and up[2] == false, "dopo 10 secondi si rialza da sola")
	_check(_near(s.life_of(1), 27.5), "si rialza con metà della vita: 27,5 su 55 (vita %.1f)" % s.life_of(1))
	s.queue_free()


func _check_tamer_revive() -> void:
	var s: MonsterHealth = _new_system()
	s.on_monster_struck(0, BIG_HIT, FIRE, true)
	s.on_tamer_position_changed(Vector3(POSITIONS[0].x + 1.0, 0.0, POSITIONS[0].y))
	_wait(s, 1.9)
	_check(s.is_down(0), "col domatore accanto da 1,9 secondi il furetto è ancora a terra")
	_wait(s, 0.2)
	var up: Array = _last("revived")
	_check(not s.is_down(0) and not up.is_empty() and up[2] == true, "dopo 2 secondi col domatore accanto si rialza: l'ha rialzato il domatore")
	_check(_near(s.life_of(0), 35.0), "anche così si rialza con metà della vita, 35 su 70 (vita %.1f)" % s.life_of(0))
	# Il domatore deve restare vicino 2 secondi di fila.
	s.on_monster_struck(0, BIG_HIT, FIRE, true)
	_wait(s, 1.5)
	s.on_tamer_position_changed(Vector3(20.0, 0.0, 0.0))
	_wait(s, 0.1)
	s.on_tamer_position_changed(Vector3(POSITIONS[0].x, 0.0, POSITIONS[0].y))
	_wait(s, 1.5)
	_check(s.is_down(0), "se il domatore si allontana anche per un attimo, il conto dei 2 secondi riparte")
	s.on_tamer_position_changed(Vector3(POSITIONS[0].x + HEALTH.tamer_revive_radius + 0.3, 0.0, POSITIONS[0].y))
	_wait(s, 3.0)
	_check(s.is_down(0), "poco oltre il raggio (%.1f) il domatore non lo rialza" % HEALTH.tamer_revive_radius)
	s.queue_free()


func _check_regen() -> void:
	var s: MonsterHealth = _new_system()
	s.on_monster_struck(2, 100.0, FIRE, true)  # tartaruga: 100 x1,5 x0,5 = 75, resta 35
	var after_hit: float = s.life_of(2)
	_wait(s, 9.9)
	_check(_near(s.life_of(2), after_hit), "nei primi 10 secondi dopo il colpo la vita non torna")
	_wait(s, 1.1)
	var expected: float = after_hit + 110.0 * HEALTH.regen_share_per_second * 1.0
	_check(absf(s.life_of(2) - expected) <= 110.0 * HEALTH.regen_share_per_second * STEP + TOLERANCE, "poi torna l'1%% della vita massima al secondo (%.2f, atteso circa %.2f)" % [s.life_of(2), expected])
	s.on_monster_struck(2, 2.0, FIRE, true)
	var again: float = s.life_of(2)
	_wait(s, 3.0)
	_check(_near(s.life_of(2), again), "un colpo nuovo ferma la rigenerazione per altri 10 secondi")
	_wait(s, 300.0)
	_check(_near(s.life_of(2), 110.0), "non va mai oltre la vita massima")
	s.queue_free()
	# Con un élite vivo in campo la vita non torna (Davide, 2026-12-21).
	s = _new_system()
	s.on_monster_struck(0, 30.0, FIRE, true)
	var wounded: float = s.life_of(0)
	s.on_elite_spawned(7, null, Vector2.ZERO)
	_wait(s, 30.0)
	_check(_near(s.life_of(0), wounded) and not s.regenerating(), "con un élite in campo, anche dopo 30 secondi senza colpi, la vita non torna")
	s.on_elite_spawned(8, null, Vector2.ZERO)
	s.on_elite_defeated(7, Vector2.ZERO, null, 0, 8.0)
	_wait(s, 30.0)
	_check(_near(s.life_of(0), wounded), "sconfitto un élite ma con un altro ancora in campo, non torna")
	s.on_elite_removed(8, Vector2.ZERO)
	_check(s.regenerating(), "andati via tutti gli élite, la vita può tornare")
	_wait(s, 1.0)
	_check(s.life_of(0) > wounded, "e torna subito, perché i 10 secondi senza colpi sono già passati (%.2f)" % s.life_of(0))
	s.queue_free()
	var free_config: MonsterHealthConfig = HEALTH.duplicate() as MonsterHealthConfig
	free_config.regen_during_elite = true
	s = _new_system()
	s.config = free_config
	s.on_monster_struck(0, 30.0, FIRE, true)
	wounded = s.life_of(0)
	s.on_elite_spawned(7, null, Vector2.ZERO)
	_wait(s, 11.0)
	_check(s.life_of(0) > wounded, "con regen_during_elite acceso torna anche con l'élite in campo")
	s.queue_free()


func _check_full_life() -> void:
	var s: MonsterHealth = _new_system()
	s.on_monster_struck(0, 50.0, FIRE, true)
	s.on_leveled_up(0, 2)
	_check(_near(s.life_of(0), 70.0), "salendo di livello il furetto torna con la vita piena")
	s.on_monster_struck(1, 50.0, FIRE, true)
	s.on_evolved(1, 1, "Gocciolo", "Efirella", "")
	_check(_near(s.life_of(1), 55.0), "evolvendo la medusa torna con la vita piena")
	s.on_monster_struck(0, 28.0, FIRE, true)  # 28 x100/140 = 20: resta 50
	_send_vitals(s, 0, FURETTO, 0.2)  # vita massima 84 (anche la Difesa cresce, la ferita no)
	_check(_near(s.max_life_of(0), 84.0) and _near(s.life_of(0), 64.0), "con +20%% di Vita la vita massima passa a 84 e la ferita resta la stessa (%.1f, attesa 64)" % s.life_of(0))
	s.on_monster_healed(0, 0.1)
	_check(_near(s.life_of(0), 72.4), "una cura del 10%% ridà 8,4 (vita %.1f)" % s.life_of(0))
	s.on_monster_struck(2, BIG_HIT, FIRE, true)
	s.on_leveled_up(2, 2)
	s.on_monster_healed(2, 0.5)
	_check(s.is_down(2), "livello e cura non rialzano un mostro a terra")
	s.on_monster_replaced(2, TARTARUGA, 1, null)
	_check(not s.is_down(2) and _near(s.life_of(2), 110.0), "il mostro che arriva col patto al suo posto è in piedi, con la vita piena")
	s.queue_free()


func _check_all_down() -> void:
	var s: MonsterHealth = _new_system()
	s.on_monster_struck(0, BIG_HIT, FIRE, true)
	s.on_monster_struck(1, BIG_HIT, FIRE, true)
	_check(_count("all_down") == 0, "con due mostri a terra la partita va avanti")
	s.on_monster_struck(2, BIG_HIT, FIRE, true)
	_check(_count("all_down") == 1, "col terzo a terra arriva il segnale \"tutti a terra\" (partita persa)")
	s.advance(0.1)
	_check(_count("all_down") == 1, "il segnale arriva una volta sola")
	s.queue_free()


func _check_sim_speed() -> void:
	var s: MonsterHealth = _new_system()
	s.on_monster_struck(0, BIG_HIT, FIRE, true)
	s.on_sim_speed_changed(0.1)
	s._process(9.5)  # 0,95 secondi di gioco
	_check(s.is_down(0), "in Focus (tempo al 10%) 9,5 secondi veri sono meno di un secondo di gioco: ancora a terra")
	s.on_sim_speed_changed(1.0)
	s._process(9.2)
	_check(not s.is_down(0), "a tempo normale, finiti i 10 secondi di gioco, si rialza")
	s.queue_free()


# --- Prova a mano -----------------------------------------------------------

func _build_view(summary: String) -> void:
	var report := Label.new()
	report.text = summary + "\n" + "\n".join(_lines)
	report.position = Vector2(24, 16)
	report.add_theme_font_size_override("font_size", 12)
	add_child(report)
	_live = MonsterHealth.new()
	_live.config = HEALTH
	add_child(_live)
	_live.revive_progress_changed.connect(func(m: int, self_share: float, tamer_share: float) -> void: _live_progress[m] = Vector2(self_share, tamer_share))
	var squad: Array[MonsterData] = [FURETTO, MEDUSA, TARTARUGA]
	for i: int in squad.size():
		_send_vitals(_live, i, squad[i], 0.0)
	_live.on_monster_positions_changed(POSITIONS)
	_live.on_tamer_position_changed(Vector3(30.0, 0.0, 0.0))
	_live_label = Label.new()
	_live_label.position = Vector2(820, 16)
	_live_label.add_theme_font_size_override("font_size", 18)
	add_child(_live_label)


func _process(_delta: float) -> void:
	if _live == null:
		return
	var tamer: Vector2 = POSITIONS[0] if Input.is_key_pressed(KEY_SPACE) else Vector2(30.0, 0.0)
	_live.on_tamer_position_changed(Vector3(tamer.x, 0.0, tamer.y))
	var names: PackedStringArray = [FURETTO.display_name, MEDUSA.display_name, TARTARUGA.display_name]
	var text: String = "PROVA A MANO\n1/2/3 colpo da 20 · Q/W/E colpo enorme\nSpazio tenuto: domatore accanto a %s\nL: %s sale di livello\n\n" % [names[0], names[0]]
	for i: int in 3:
		var bar_len: int = 20
		var filled: int = roundi(bar_len * _live.life_of(i) / maxf(_live.max_life_of(i), 1.0))
		var down: String = ""
		if _live.is_down(i):
			var left: float = (1.0 - _live_progress[i].x) * HEALTH.knockout_seconds
			down = "   KO · si rialza fra %.1f s" % left
			if _live_progress[i].y > 0.0:
				down += " · domatore %d%%" % roundi(_live_progress[i].y * 100.0)
		text += "%s  [%s%s]  %d/%d%s\n" % [names[i], "#".repeat(filled), ".".repeat(bar_len - filled), roundi(_live.life_of(i)), roundi(_live.max_life_of(i)), down]
	_live_label.text = text


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if _live == null or key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_1, KEY_2, KEY_3:
			_live.on_monster_struck(key.keycode - KEY_1, MANUAL_HIT, FIRE, true)
		KEY_Q:
			_live.on_monster_struck(0, BIG_HIT, FIRE, true)
		KEY_W:
			_live.on_monster_struck(1, BIG_HIT, FIRE, true)
		KEY_E:
			_live.on_monster_struck(2, BIG_HIT, FIRE, true)
		KEY_L:
			_live.on_leveled_up(0, 2)
