extends Node3D
## Scena di prova del sistema AttackEffects (unione con main, passo 26-ter).
## Fa partire a mano tutti gli aspetti degli effetti, poi le tecniche delle
## 8 linee una per una, e controlla che il sistema li tenga e li tolga come
## deve: quanti effetti sono attivi, che col tempo fermo (sim_speed 0) non
## finiscano, che una tagliola tolta sparisca, che il pool non si allarghi.
## Gli effetti sono i fogli in pixel art di main (tools/vfx_bake.py).
## Scrive il resoconto nel pannello Output; poi ripete la vetrina all'infinito
## per guardarla. -- --quit-at-end: esce dopo il resoconto.

## Le tecniche da far partire, una per una (quelle delle 8 linee).
@export var techniques: Array[TechniqueData] = []
## Colori di prova (elementi veri).
@export var colors: Array[TypeData] = []
## Vetrina: secondi reali fra una tecnica e la successiva.
@export var technique_every: float = 0.9

@onready var _fx: AttackEffects = %AttackEffects
## Gli effetti rifatti a volume vero li disegna un altro sistema: si contano insieme.
@onready var _vol: VolumeEffects = %VolumeEffects
@onready var _label: Label = %Report

## Gli effetti a terra che non finiscono da soli in fretta: per contarli.
const LONG_SECONDS: float = 30.0
## Quanto può durare al massimo un colpo che non resta (fumo compreso).
const SHOT_SECONDS: float = 6.0
## Vetrina: dove partono le tecniche (davanti alla camera, in basso).
const SHOWCASE_SPOT: Vector2 = Vector2(-2.5, 2.0)
## Dove sta la prima tagliola.
const TRAP_SPOT: Vector2 = Vector2(-7.0, -2.5)
## Tecniche che al lancio non si vedono: il loro effetto arriva dopo, dal
## combattimento (atterraggio, riemersione, cristalli, tagliola).
const LATE_EFFECTS: Array[TechniqueData.Effect] = [
	TechniqueData.Effect.LEAP_AND_BURN,
	TechniqueData.Effect.BURROW,
	TechniqueData.Effect.CRYSTAL_RAIN,
	TechniqueData.Effect.TRAP,
]

var _checks: int = 0
var _problems: PackedStringArray = PackedStringArray()
var _quit_at_end: bool = false


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--quit-at-end":
			_quit_at_end = true
	(%CameraRig as CameraRig).follow_target(Vector3.ZERO)
	_run.call_deferred()


func _run() -> void:
	await _frames(2)
	_say("Effetti degli attacchi: prova in corso...")
	# 1. Gli aspetti dei colpi, uno per posto.
	var start: int = _active()
	var shown: int = _play_all_looks()
	_check(_active() == start + shown, "colpi partiti: %d attivi, attesi %d" % [_active(), start + shown])
	# 2. Quelli che restano a terra.
	var lasting: int = _place_lasting()
	_check(_active() == start + shown + lasting, "effetti che restano: %d attivi, attesi %d" % [_active(), start + shown + lasting])
	# 3. Tempo fermo (Focus al massimo): non finisce niente.
	_fx.on_sim_speed_changed(0.0)
	_vol.on_sim_speed_changed(0.0)
	await _seconds(1.5)
	_check(_active() == start + shown + lasting, "col tempo fermo sono finiti degli effetti (%d attivi)" % _active())
	# 4. Tempo che riparte: i colpi finiscono, quelli a terra restano.
	_fx.on_sim_speed_changed(1.0)
	_vol.on_sim_speed_changed(1.0)
	var settle: float = 0.0
	while _active() > start + lasting and settle < SHOT_SECONDS:
		await _seconds(0.1)
		settle += 0.1
	_check(_active() == start + lasting, "dopo i colpi restano %d effetti, attesi %d" % [_active(), start + lasting])
	# 5. Una tagliola tolta (scattata o di troppo) sparisce.
	_fx.on_trap_removed(TRAP_SPOT)
	await _frames(2)
	_check(_active() == start + lasting - 1, "tagliola tolta: %d attivi, attesi %d" % [_active(), start + lasting - 1])
	# 6. Le tecniche delle linee: chi si vede al lancio aggiunge effetti,
	# chi si vede dopo no.
	for k: int in techniques.size():
		var technique: TechniqueData = techniques[k]
		var before: int = _active()
		_launch(technique, _spot(k, techniques.size()))
		var added: int = _active() - before
		# Un Campo che al lancio non colpisce, o che segue un nemico, si vede quando il
		# combattimento manda la sua area (uno scatto si vede partire lo stesso).
		if LATE_EFFECTS.has(technique.effect) or (technique.no_launch_hit and technique.effect != TechniqueData.Effect.DASH_AND_BURN) or technique.follows_enemy:
			_check(added == 0, "%s: al lancio non deve vedersi niente (%d effetti)" % [technique.display_name, added])
		else:
			_check(added > 0, "%s: al lancio non si vede niente" % technique.display_name)
	# 7. Il pool non si allarga: oltre il massimo gli effetti si perdono.
	# Con le tagliole, che restano fogli piatti, si riempie il pool di
	# AttackEffects; con il colpo a terra quello degli effetti a volume.
	for n: int in _fx.capacity() + 10:
		_fx.on_trap_placed(Vector2(n * 0.01, 3.0), 0.5, LONG_SECONDS, Color.WHITE)
	for n: int in _vol.capacity() + 10:
		_fx.play(TechniqueData.Shape.CIRCLE, Vector2(n * 0.01, 0.0), Vector2(n * 0.01, 0.0), 0.5, Color.WHITE, TechniqueData.Vfx.AUTO)
	_check(_active() == _fx.capacity() + _vol.capacity(), "pool: %d attivi, massimo %d" % [_active(), _fx.capacity() + _vol.capacity()])
	# 8. Col tempo finiscono tutti.
	var waited: float = 0.0
	while _active() > 0 and waited < LONG_SECONDS:
		await _seconds(0.25)
		waited += 0.25
	_check(_active() == 0, "dopo %.0f s restano %d effetti" % [waited, _active()])
	_report()
	if _quit_at_end:
		get_tree().quit()
		return
	# Vetrina: in alto gli aspetti dei colpi, in mezzo quelli che restano a
	# terra, in basso le tecniche delle linee una alla volta, col nome.
	while true:
		_play_all_looks()
		_place_lasting()
		for technique: TechniqueData in techniques:
			_label.text = "Vetrina: %s" % technique.display_name
			_launch(technique, SHOWCASE_SPOT)
			await _seconds(technique_every)
			if technique == techniques[techniques.size() / 2]:
				_play_all_looks()


# Quanti effetti sono in corso, piatti e a volume insieme.
func _active() -> int:
	return _fx.active_count() + _vol.active_count()


# Tutti gli aspetti di un colpo, in fila in alto. Risponde quanti effetti ha
# aggiunto.
func _play_all_looks() -> int:
	var before: int = _active()
	var row: float = -6.0
	var n: int = 0
	var vfx_list: Array[TechniqueData.Vfx] = [
		TechniqueData.Vfx.SHOCKWAVE, TechniqueData.Vfx.BURST, TechniqueData.Vfx.SPIKES,
		TechniqueData.Vfx.WAVES, TechniqueData.Vfx.CRACKS,
	]
	for vfx: TechniqueData.Vfx in vfx_list:
		var at: Vector2 = Vector2(-8.0 + n * 2.3, row)
		_fx.play(TechniqueData.Shape.CIRCLE, at, at, 1.0, _color(n), vfx)
		n += 1
	var tip: Vector2 = Vector2(-8.0 + n * 2.3, row + 0.8)
	_fx.play(TechniqueData.Shape.CONE, tip, tip + Vector2(0.0, -1.8), 90.0, _color(n), TechniqueData.Vfx.SWEEP)
	n += 1
	tip = Vector2(-8.0 + n * 2.3, row + 0.8)
	_fx.play(TechniqueData.Shape.CONE, tip, tip + Vector2(0.0, -1.8), 90.0, _color(n), TechniqueData.Vfx.WAVES)
	n += 1
	_fx.play(TechniqueData.Shape.LINE, Vector2(-8.0 + n * 2.3, row), Vector2(-6.5 + n * 2.3, row - 1.0), 0.6, _color(n), TechniqueData.Vfx.BEAM)
	n += 1
	_check(_active() - before >= n, "aspetti dei colpi: %d effetti per %d colpi" % [_active() - before, n])
	return _active() - before


# Gli effetti che restano a terra: due tagliole, una striscia di
# rovi, una di fuoco, la terra smossa. Risponde quanti effetti ha aggiunto
# (strisce e polvere sono fatte di più pezzi).
func _place_lasting() -> int:
	var before: int = _active()
	var metal: Color = _color(6)
	_fx.on_trap_placed(TRAP_SPOT, 0.8, LONG_SECONDS * 0.4, metal)
	_fx.on_trap_placed(TRAP_SPOT + Vector2(1.8, 0.0), 0.8, LONG_SECONDS * 0.4, metal)
	_fx.on_ground_area_started(TechniqueData.Shape.LINE, Vector2(1.0, -2.5), Vector2(4.0, -2.0), 0.9, LONG_SECONDS * 0.4, _color(3), TechniqueData.Vfx.SPIKES)
	_fx.on_ground_area_started(TechniqueData.Shape.LINE, Vector2(5.0, -2.0), Vector2(8.0, -2.5), 1.0, LONG_SECONDS * 0.4, _color(0), TechniqueData.Vfx.AUTO)
	_fx.on_ground_area_started(TechniqueData.Shape.CIRCLE, Vector2(5.5, 2.5), Vector2(5.5, 2.5), 1.2, LONG_SECONDS * 0.4, _color(2), TechniqueData.Vfx.CRACKS)
	_check(_active() - before >= 5, "effetti che restano: %d per 5 richieste" % (_active() - before))
	return _active() - before


# Fa partire una tecnica come la squadra, dal punto at.
func _launch(technique: TechniqueData, at: Vector2) -> void:
	var a: Vector2 = at
	var b: Vector2 = at
	match technique.shape:
		TechniqueData.Shape.LINE, TechniqueData.Shape.CONE:
			b = at + Vector2(minf(technique.attack_range, 4.0), 0.0)
		TechniqueData.Shape.CIRCLE:
			a = at + Vector2(1.5, 0.0)
			b = a
		TechniqueData.Shape.NO_AIM:
			if technique.effect == TechniqueData.Effect.CHAIN:
				a = at + Vector2(2.5, 0.0)
				b = a
	_fx.on_technique_launched(0, technique, at, a, b)


# Il posto della tecnica k su n: in una griglia al centro.
func _spot(k: int, n: int) -> Vector2:
	var columns: int = 6
	var rows: int = int(ceil(float(n) / columns))
	return Vector2(-10.0 + (k % columns) * 4.0, -2.0 + (k / columns) * 3.5 - rows * 0.5)


func _color(n: int) -> Color:
	return colors[n % colors.size()].color if not colors.is_empty() else Color.WHITE


func _check(ok: bool, problem: String) -> void:
	_checks += 1
	if not ok:
		_problems.append(problem)
		print("  PROBLEMA: %s" % problem)


func _report() -> void:
	if _problems.is_empty():
		_say("Effetti degli attacchi: tutto come previsto (%d controlli)." % _checks)
	else:
		_say("Effetti degli attacchi: ci sono problemi (%d su %d controlli)." % [_problems.size(), _checks])


func _say(text: String) -> void:
	print(text)
	_label.text = text


func _seconds(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _frames(count: int) -> void:
	for n: int in count:
		await get_tree().process_frame
