extends Node3D
## La camera del duello sempre in movimento (docs/superpowers/specs/2026-12-28-camera-duello-design.md,
## passo K1): lo stesso giro, giocato da solo coi tasti, con la camera nuova o con quella di prima.
## Misura quanto corre la camera a ogni fotogramma. Si guarda, o si registra:
##   xvfb-run -a -s "-screen 0 1280x720x24" tools/godot.sh --path . --write-movie giro.avi \
##     --fixed-fps 30 res://scenes/tests/test_duel_flow.tscn -- --quit-at-end
## Opzioni (dopo "--"):
##   --old           la camera di prima
##   --turns=N       si ferma dopo N attacchi del boss (2)
##   --plan=3:4,2:4  mostro:tasto di ogni azione (contano da 1; vuoto = sceglie il bot)
##   --seed=N        un altro caso (i colpi del boss)
##   --class=X       cacciatore, specialista o stratega
##   --hud-stays     la schermata non se ne va durante gli attacchi
##   --tell          scrive i momenti in cui corre oltre i limiti
##   --quit-at-end   si chiude alla fine

## Una camera più svelta di così è uno stacco, non un viaggio.
const CUT_SPEED: float = 200.0

var _bot: Player = Player.new()
var _camera: DuelCamera
var _attacks: int = 0
var _turns: int = 2
var _quits: bool = false
var _ends_in: float = -1.0
var _last: Transform3D
var _drawn: Transform3D
var _stills: int = 0
var _seen: bool = false
var _speeds: PackedFloat32Array = PackedFloat32Array()
var _spins: PackedFloat32Array = PackedFloat32Array()
var _worst: Dictionary = {}
var _clock: float = 0.0
var _cuts: int = 0
var _away: bool = false
## Le inquadrature chieste: quante, quante durano meno di mezzo secondo, dov'era l'ultima.
var _aims: int = 0
var _short: int = 0
var _aim_at: float = 0.0
var _aim: Vector3 = Vector3.INF
@onready var _duel: DuelSystem = $BossDuel/DuelSystem
@onready var _stage: DuelStage = $BossDuel/DuelStage


# Il giocatore: come il bot della partita automatica, ma sceglie sempre le stesse mosse.
class Player:
	extends DuelAutoplayBot

	var plan: Array[Vector2i] = [Vector2i(3, 4), Vector2i(2, 4), Vector2i(1, 4)]
	var _on: int = 0
	var _step: int = 0

	func _on_choices_offered(fighter: int, names: PackedStringArray, el: Array[TypeData], costs: PackedFloat32Array, dmg: PackedInt32Array, matchups: PackedInt32Array, affordable: PackedByteArray, r: PackedStringArray, notes: PackedStringArray) -> void:
		_on = fighter
		super(fighter, names, el, costs, dmg, matchups, affordable, r, notes)

	func _choose() -> void:
		var state: DuelHudState = (get_tree().root.find_children("*", "DuelHud", true, false)[0] as DuelHud).state
		if plan.is_empty() or not _order_rows.is_empty():
			super()
			return
		if state.picks_who():
			if _on != plan[0].x - 1:
				_tap(KEY_D)
			else:
				_tap(KEY_ENTER)
				_step = 0
				_choose_at = _elapsed + THINK_SECONDS
			return
		# Da vicino scorre un paio di mosse, poi sceglie.
		_step += 1
		if _step < 3:
			_tap(KEY_S)
			_choose_at = _elapsed + 0.45
			return
		_tap(PICK_KEYS[plan.pop_front().y - 1])


func _ready() -> void:
	seed(7)
	var tamer: String = "specialista"
	var old: bool = false
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--old":
			old = true
		elif arg == "--quit-at-end":
			_quits = true
		elif arg.begins_with("--turns="):
			_turns = int(arg.trim_prefix("--turns="))
		elif arg == "--hud-stays":
			(load("res://data/config/duel_hud.tres") as DuelHudConfig).goes_away = false
		elif arg.begins_with("--seed="):
			seed(int(arg.trim_prefix("--seed=")))
		elif arg.begins_with("--class="):
			tamer = arg.trim_prefix("--class=")
		elif arg.begins_with("--plan="):
			_bot.plan.clear()
			for one: String in arg.trim_prefix("--plan=").split(",", false):
				_bot.plan.append(Vector2i(int(one.get_slice(":", 0)), int(one.get_slice(":", 1))))
	_stage.config = _stage.config.duplicate() as DuelStageConfig
	_stage.config.flow = null if old else load("res://data/config/duel_flow.tres") as DuelFlow
	add_child(_bot)
	_bot._hook(_duel)
	_duel.boss_attack_finished.connect(func() -> void:
		_attacks += 1
		if _attacks >= _turns:
			_ends_in = 4.0)
	_duel.duel_ended.connect(func(_won: bool) -> void: _ends_in = 1.0)
	for info: Dictionary in _duel.get_script().get_script_signal_list():
		_duel.connect(info["name"], func(..._args: Array) -> void: _last_said = info["name"])
	_stage.camera_cut.connect(func() -> void:
		_cuts += 1
		_seen = false)
	var setup: DuelSetup = (load("res://data/duel/prova_classi.tres") as DuelSetup).for_class(load("res://data/classes/%s.tres" % tamer) as ClassData)
	setup.boss = DuelGate.practice_boss if DuelGate.practice_boss != null else load("res://data/bosses/rampasso.tres") as BossData
	_duel.start(setup)


## L'ultima cosa successa nel duello (con --tell).
var _last_said: String = ""


func _process(delta: float) -> void:
	_clock += delta
	# Quando la schermata se ne va e torna: per tagliare i filmati.
	var hud: DuelHud = $BossDuel/Ui/DuelHud
	if hud.state != null and hud.state.away != _away:
		_away = hud.state.away
		print("%s %d" % ["VIA" if _away else "TORNA", Engine.get_process_frames()])
	if _ends_in >= 0.0:
		_ends_in -= delta
		if _ends_in < 0.0:
			_tell()
			if _quits:
				get_tree().quit()
	_camera = _stage.camera()
	if _camera == null:
		return
	if _camera.aim().eye().distance_to(_aim) > 0.5:
		_short += int(_aims > 0 and _clock - _aim_at < 0.5)
		_aims += 1
		_aim_at = _clock
		_aim = _camera.aim().eye()
		if OS.get_cmdline_user_args().has("--tell"):
			print("%.2f s: va a %s in %.2f, %s" % [_clock, _aim, _camera.get("_seconds"), _last_said])
	if _seen:
		var speed: float = _eye().origin.distance_to(_last.origin) / delta
		var spin: float = rad_to_deg(_eye().basis.z.angle_to(_last.basis.z)) / delta
		if speed < CUT_SPEED:
			_speeds.append(speed)
			_stills += int(_camera.transform.is_equal_approx(_drawn))
			_spins.append(spin)
			if speed > (_worst.get("speed", 0.0) as float):
				_worst = {"speed": speed, "at": _clock}
			if OS.get_cmdline_user_args().has("--tell") and (speed > 30.0 or spin > 150.0):
				print("%.2f s: %.0f unità, %.0f gradi, verso %s da %s; parla %d, aiuta %s" % [_clock, speed, spin, _camera.aim().eye(), _eye().origin, _stage.speaker(), _stage.get("_helping")])
	_last = _eye()
	_drawn = _camera.transform
	_seen = true


# Dov'è la camera: quella sempre in movimento senza contare le scosse dei colpi.
func _eye() -> Transform3D:
	if _stage.numbers().flow == null:
		return _camera.transform
	return Transform3D(_camera.place().view(), _camera.place().eye())


# Quanto ha corso: il massimo, e quanta parte del tempo è stata ferma o troppo svelta.
func _tell() -> void:
	var fast: int = 0
	for speed: float in _speeds:
		fast += 1 if speed > 30.0 else 0
	var spun: float = 0.0
	for spin: float in _spins:
		spun = maxf(spun, spin)
	print("INQUADRATURE: %d in %.0f secondi, il %.0f%% dura meno di mezzo secondo" % [_aims, _clock, 100.0 * _short / maxi(_aims, 1)])
	print("CAMERA: %.1f secondi, %d stacchi; massimo %.0f unità al secondo (a %.1f s) e %.0f gradi; ferma il %.0f%% del tempo, oltre 30 unità il %.1f%%" % [
			_clock, _cuts, _worst.get("speed", 0.0), _worst.get("at", 0.0), spun, 100.0 * _stills / _speeds.size(), 100.0 * fast / _speeds.size()])
