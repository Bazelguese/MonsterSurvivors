extends Node
## Prova del passo V5 della vita dei mostri: il KO nella partita, con la
## squadra vera (furetto, medusa, talpa), la lista del Focus, i livelli dei
## mostri, la fine della run e il resoconto. I colpi che mandano a terra li dà
## la prova a MonsterHealth (al posto degli élite); il tempo del KO lo fa
## passare la prova a mano (MonsterHealth.advance), il resto va da sé.
## Opzioni dopo "--":
##   --quit-at-end   si chiude dopo i controlli (codice 1 se qualcosa non va)

const FIRE: TypeData = preload("res://data/types/fire.tres")
const BIG_HIT: float = 100000.0
const PROGRESSION: ProgressionConfig = preload("res://data/config/progression.tres")
const SQUAD_CONFIG: SquadConfig = preload("res://data/config/squad.tres")

@export var squad: Squad
@export var health: MonsterHealth
@export var wheel: Node
@export var levels: MonsterLevels
@export var time_system: Node
@export var tamer: Node3D
@export var playtest: Node
@export var debug_overlay: Node
@export var horde: Horde
## Passo V8: la barretta e il cerchio del rialzo, l'HUD, i suoni.
@export var bars: MonsterBars
@export var hud: Node
@export var sounds: SoundSystem
const SOUNDS_CONFIG: SoundsConfig = preload("res://data/config/sounds.tres")
var _played: Array[SoundData] = []

var _checks: int = 0
var _failed: int = 0
var _lines: PackedStringArray = []
var _fired_by: Dictionary = {}  # mostro -> attacchi base partiti
var _run_ended: Array = []


func _ready() -> void:
	health.set_process(false)  # il tempo del KO lo fa passare la prova
	squad.base_attack_fired.connect(func(_o: Vector2, _d: Vector2, attack: AttackInfo, _h: bool, _r: float, _b: int, _br: float) -> void: _count_fire(attack))
	squad.base_area_attack_fired.connect(func(_s: TechniqueData.Shape, _a: Vector2, _b: Vector2, _size: float, attack: AttackInfo) -> void: _count_fire(attack))
	var run: Node = get_parent().get_node("RunSystem")
	run.run_ended.connect(func(survived: bool, _elapsed: float) -> void: _run_ended.append(survived))
	sounds.sound_played.connect(func(sound: SoundData, _pitch: float) -> void: _played.append(sound))
	horde.spawn(40)  # nemici attorno, così i mostri attaccano
	await _frames(30)
	await _run_checks()
	var summary: String = "KO dei mostri: %s (%d controlli%s)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed]
	print(summary)
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


func _count_fire(attack: AttackInfo) -> void:
	if attack != null and attack.source >= 0:
		_fired_by[attack.source] = (_fired_by.get(attack.source, 0) as int) + 1


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failed += 1
	var line: String = ("[ok] " if ok else "[NO] ") + what
	print(line)
	_lines.append(line)


func _frames(count: int) -> void:
	for k: int in count:
		await get_tree().process_frame


# Sposta il domatore e lo annuncia (il domatore lo annuncia solo camminando).
func _move_tamer(at: Vector3) -> void:
	tamer.global_position = at
	tamer.position_changed.emit(at)


# Aspetta secondi veri (senza finestra i fotogrammi sono velocissimi).
func _seconds(value: float) -> void:
	await get_tree().create_timer(value).timeout


func _slot_of(monster: int) -> int:
	for slot: int in squad._technique_owner.size():
		if squad._technique_owner[slot] == monster:
			return slot
	return -1


func _run_checks() -> void:
	_check(PROGRESSION.life_stats_in_cards, "la carta statistica ora può far crescere anche Vita e difese")
	_check(health.max_life_of(0) > 0.0 and health.max_life_of(2) > 0.0, "la squadra ha mandato vita e difese a MonsterHealth (furetto %d, talpa %d)" % [health.max_life_of(0), health.max_life_of(2)])
	await _check_looks()
	await _check_knockout()
	await _check_queue()
	_check_experience()
	await _check_revive()
	await _check_tamer_revive()
	await _check_all_down()


# Passo V8: barretta solo da feriti, vita nell'HUD, suono del colpo.
func _check_looks() -> void:
	var shown: Array[Dictionary] = bars.shown()
	_check(shown.is_empty(), "con la vita piena nessuna barretta sotto i mostri")
	_check((hud._life_labels[2] as Label).text.begins_with("Vita "), "nella casella dell'HUD c'è la vita: \"%s\"" % (hud._life_labels[2] as Label).text)
	_played.clear()
	health.on_monster_struck(2, 30.0, FIRE, true)
	await _frames(2)
	shown = bars.shown()
	_check(shown.size() == 1 and shown[0]["monster"] == 2 and shown[0]["bar"] and shown[0]["share"] < 1.0 and not shown[0]["ring"], "colpita, sotto la talpa compare la barretta (piena al %d%%), senza cerchio" % roundi((shown[0]["share"] if shown.size() > 0 else 0.0) * 100.0))
	_check(_played.has(SOUNDS_CONFIG.monster_hurt), "si sente \"mostro colpito\"")
	var want: Basis = CameraConfig.sprite_basis(30.0, 20.0)
	bars.on_camera_tilt_changed(30.0)
	bars.on_camera_turn_changed(20.0)
	shown = bars.shown()
	_check(shown.size() == 1 and (shown[0]["up"] as Vector3).is_equal_approx(want.y.normalized()), "la barretta segue la camera (inclinazione e rotazione), come gli sprite")
	bars.on_camera_turn_changed(0.0)
	bars.on_camera_tilt_changed((load("res://data/config/camera.tres") as CameraConfig).tilt_degrees)


func _check_knockout() -> void:
	health.on_monster_struck(0, BIG_HIT, FIRE, true)
	_check(squad._is_down(0), "il furetto va a terra nella squadra")
	var fallen: Vector2 = squad._world_positions[0]
	var tamer_start: Vector3 = tamer.global_position
	_move_tamer(tamer_start + Vector3(4.0, 0.0, 0.0))
	_fired_by.clear()
	await _seconds(3.0)
	_check(squad._world_positions[0].distance_to(fallen) < 0.01, "resta dove è caduto anche se il domatore si sposta")
	_check(not _fired_by.has(0), "a terra non fa attacchi base (altri mostri intanto: %s)" % str(_fired_by))
	var sprite: Sprite3D = squad._view_sprites[0]
	_check(absf(absf(rad_to_deg(sprite.rotation.z)) - SQUAD_CONFIG.knocked_out_lean_degrees) < 0.5 and sprite.modulate.is_equal_approx(SQUAD_CONFIG.knocked_out_tint), "lo sprite è steso (%.0f°) e spento" % rad_to_deg(sprite.rotation.z))
	var shown: Array[Dictionary] = bars.shown()
	var bar_zero: Dictionary = {}
	for item: Dictionary in shown:
		if item["monster"] == 0:
			bar_zero = item
	_check(not bar_zero.is_empty() and bar_zero["down"] and bar_zero["ring"] and (bar_zero["ring_up"] as Vector3).is_equal_approx(Vector3.UP), "sotto il furetto a terra la barretta dice \"A TERRA\" e per terra c'è il cerchio del rialzo")
	_check((hud._life_labels[0] as Label).text.begins_with("A TERRA"), "nell'HUD: \"%s\"" % (hud._life_labels[0] as Label).text)
	var slot_zero: int = _slot_of(0)
	_check(slot_zero >= 0 and (hud._cooldown_labels[slot_zero] as Label).text == "a terra", "e le sue tecniche nell'HUD dicono \"a terra\" invece di \"pronta\"")
	_check(_played.has(SOUNDS_CONFIG.monster_down), "si sente \"mostro a terra\"")
	var status: Array = wheel._monster_status(0)
	_check(status[0] == "a terra" and status[1] == false, "nella lista del Focus è \"a terra\" e grigio")
	var slot: int = _slot_of(0)
	_check(slot >= 0 and not wheel._is_available(slot) and wheel._technique_status(slot) == "a terra", "le sue tecniche non si possono scegliere")
	var queue_before: int = squad._queue_slots.size()
	squad.on_technique_confirmed(slot, fallen, fallen)
	_check(squad._queue_slots.size() == queue_before, "e la squadra non le mette in coda")
	_move_tamer(tamer_start)


func _check_queue() -> void:
	# Una tecnica della medusa in coda (il Focus è chiuso: si aspetta il lancio),
	# poi la medusa va a terra prima che parta.
	var slot: int = _slot_of(1)
	squad._launch_timer = 99.0  # che non parta subito
	var at: Vector2 = squad._world_positions[1]
	squad.on_technique_confirmed(slot, at, at)
	_check(squad._queue_slots.has(slot), "una tecnica della medusa è in coda")
	var focus_before: float = time_system.focus
	health.on_monster_struck(1, BIG_HIT, FIRE, true)
	_check(not squad._queue_slots.has(slot), "la medusa va a terra: la sua tecnica in coda salta")
	await _frames(2)
	_check(time_system.focus < focus_before + 5.0, "e il Focus speso non torna (%.1f prima, %.1f dopo; restituito sarebbe +25)" % [focus_before, time_system.focus])
	squad._launch_timer = 0.0


func _check_experience() -> void:
	var xp_down: float = levels._xp[1]
	var xp_up: float = levels._xp[2]
	var kinds: Array[EnemyData] = [null, null]
	levels.on_enemies_defeated_by(PackedInt32Array([1, 2]), [null, null] as Array[TechniqueData], kinds, PackedByteArray([0, 0]), PackedByteArray([0, 0]), PackedVector2Array([Vector2.ZERO, Vector2.ZERO]))
	_check(is_equal_approx(levels._xp[1], xp_down), "la medusa a terra non prende esperienza dai nemici che sconfigge")
	_check(levels._xp[2] > xp_up or levels._level[2] > 1, "la talpa in piedi sì")


func _check_revive() -> void:
	health.advance(10.1)
	await _frames(2)
	_check(not squad._is_down(0) and not squad._is_down(1), "dopo 10 secondi furetto e medusa si rialzano")
	var still_ring: bool = false
	for item: Dictionary in bars.shown():
		still_ring = still_ring or (item["monster"] <= 1 and item["ring"])
	_check(not still_ring and _played.has(SOUNDS_CONFIG.monster_revived), "il cerchio sparisce e si sente \"mostro rialzato\"")
	_check(is_zero_approx(squad._view_sprites[0].rotation.z) or absf(rad_to_deg(squad._view_sprites[0].rotation.z)) < 20.0, "lo sprite torna in piedi")
	_check(wheel._monster_status(0)[0] != "a terra", "nella lista del Focus non è più a terra")
	_fired_by.clear()
	await _seconds(4.0)
	_check(_fired_by.has(0) and _fired_by.has(1), "e tornano ad attaccare (attacchi base in 4 s: %s)" % str(_fired_by))


func _check_tamer_revive() -> void:
	health.on_monster_struck(2, BIG_HIT, FIRE, true)
	await _frames(2)
	var fallen: Vector2 = squad._world_positions[2]
	_move_tamer(Vector3(fallen.x + 0.5, 0.0, fallen.y))
	await _frames(3)
	for k: int in 10:
		health.advance(0.1)
		await get_tree().process_frame
	var ring_share: float = -1.0
	for item: Dictionary in bars.shown():
		if item["monster"] == 2:
			ring_share = item["tamer_share"]
	_check(ring_share > 0.3 and ring_share < 0.7, "col domatore accanto il filo verde del cerchio si chiude (a metà: %.2f)" % ring_share)
	for k: int in 11:
		health.advance(0.1)
		await get_tree().process_frame
	_check(not squad._is_down(2), "il domatore accanto alla talpa a terra la rialza in 2 secondi")


func _check_all_down() -> void:
	_run_ended.clear()
	health.on_monster_struck(0, BIG_HIT, FIRE, true)
	health.on_monster_struck(1, BIG_HIT, FIRE, true)
	_check(_run_ended.is_empty(), "con due mostri a terra la partita continua")
	health.on_monster_struck(2, BIG_HIT, FIRE, true)
	await _frames(2)
	_check(_run_ended.size() == 1 and _run_ended[0] == false, "col terzo a terra la partita finisce: persa")
	_check(playtest._squad_down and "squadra a terra" in (playtest._text as Label).text, "il resoconto dice \"Causa: tutta la squadra a terra\"")
	var ko_label: Label = debug_overlay._ko_label
	_check(ko_label.visible and ko_label.text.begins_with("Squadra a terra"), "a schermo: \"%s\"" % ko_label.text)
