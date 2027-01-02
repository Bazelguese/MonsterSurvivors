extends Node
## Prova della Bardatura nella brughiera (scenes/tests/test_bard_ride.tscn): si sale davvero, coi tasti, e si guarda
## ogni caso in cui la bestia deve comparire, sparire, svuotarsi o cambiare segno. Alla fine di ogni caso il mostro
## dev'essere al suo posto, visibile, uno solo.
## Dopo --: --half=0|1 la squadra (otto linee in due metà, da lanciare insieme), --only=sale,verso,cambia,fretta,focus,
## tuttinsieme,ferita,preso,evolve,terra,carica,riserva,tasto,ferro solo quei casi (a parte vestiti, col guardaroba: --sets=0-3, e vista), --quit-at-end. Si lancia con --fixed-fps 60, anche --headless.
## Con lo schermo finto: --shots=<cartella> le foto (--view=20|45|70 l'inclinazione, --hour=0|1|2 l'ora), --tour il giro da filmare,
## e --tour --change la trasformazione da vicino.

const CASES: PackedStringArray = ["sale", "verso", "cambia", "fretta", "focus", "tuttinsieme", "ferita", "preso", "evolve", "carica", "riserva", "tasto", "ferro", "lanterna", "terra"]
## I vestiti (il caso "vestiti", a parte: --sets=da-a, da lanciare a pezzi insieme).
const WARDROBE: GearWardrobeData = preload("res://data/tamer/gear_wardrobe.tres")
## Le tre classi coi loro abiti, i set interi e uno mescolato (LookSamples): [come, classe].
const WORN: Array[Array] = [["0", "stratega"], ["0", "cacciatore"], ["0", "specialista"], ["1", "stratega"], ["2", "stratega"], ["3", "stratega"], ["mix", "cacciatore"]]
## Come nella prova del camerino: quale stoffa, cosa la può bucare, quanto peso conta. E la piega dell'anca da seduti.
const CLOTHS: Array[Array] = [[null, TamerCloth.LEGS, 0.9], [TamerCloth.SCARF, TamerCloth.ARMS, 0.4],
		[["tail1", "tail2", "tail3", "short1"], ["chest", "spine", "hips"], 0.4]]
const SEAT_FOLD: float = 0.21
## Oltre questa distanza davanti a sé un nemico basso si deve vedere (al galoppo sono 0,25 secondi).
const SEEN_AHEAD: float = 3.0
const WAYS: Array[Vector2] = [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN, Vector2(1, -1), Vector2(-1, 1)]
const WHERE: Vector2 = Vector2(60.0, 60.0)

@onready var _tamer: Tamer = $Main/Tamer
@onready var _squad: Squad = $Main/Squad
@onready var _ride: ZonesRide = $Main/ZonesRide
@onready var _draw: ZonesDraw = $Main/ZonesDraw
@onready var _place: ZonesBard = $Main/ZonesBard
@onready var _health: MonsterHealth = $Main/MonsterHealth
@onready var _rig: CameraRig = $Main/CameraRig

var _half: int = 0
var _only: PackedStringArray = CASES
var _shots: String = ""
var _view: float = 0.0
var _hour: int = 0
var _checks: int = 0
var _wrong: int = 0
var _errors: ScriptErrors = ScriptErrors.new()


func _enter_tree() -> void:
	OS.add_logger(_errors)
	($Main/SquadSelect as ZonesSquadSelect).offers = false


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--half="):
			_half = int(arg.trim_prefix("--half="))
		elif arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=").split(",")
		elif arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
		elif arg.begins_with("--hour="):
			_hour = int(arg.trim_prefix("--hour="))
		elif arg.begins_with("--view="):
			_view = float(arg.trim_prefix("--view="))
	_run.call_deferred()


func _run() -> void:
	_draw.code = "PROVA2"
	_draw.with_events = false
	_draw.with_storm = false
	_draw.with_quarter = false
	_draw.with_errands = false
	var tours: bool = "--tour" in OS.get_cmdline_user_args()
	RenderingServer.render_loop_enabled = tours
	await _frames(5)
	var first: int = KEY_1 + _half * 4
	await SquadKeys.play(self, [KEY_X, first, first + 1, first + 2, first + 3, KEY_ENTER, KEY_ENTER, KEY_ENTER])
	await _frames(20)
	# Un livello aprirebbe la scelta delle carte, che ferma il gioco: nelle prove nessuno combatte, nel giro
	# filmato non arriva l'esperienza.
	if tours:
		var horde: ZonesHorde = $Main/Horde
		horde.enemies_defeated.disconnect(($Main/ProgressionSystem as ProgressionSystem).on_enemies_defeated)
		horde.enemies_defeated_by.disconnect(($Main/MonsterLevels as MonsterLevels).on_enemies_defeated_by)
	for fired: Signal in [_squad.base_attack_fired, _squad.base_area_attack_fired] as Array[Signal]:
		for link: Dictionary in fired.get_connections():
			fired.disconnect(link["callable"])
	if tours:
		if "--change" in OS.get_cmdline_user_args():
			await _tour_change()
		else:
			await _tour()
		get_tree().quit()
		return
	if _view > 0.0:
		_rig._look_tilt = _view
		await _frames(40)
	if _hour > 0:
		var day: ZonesDay = $Main/ZonesDay
		day._ahead = day.config.hours[_hour].from + day.config.hour_seconds
		await _frames(10)
	for case: String in _only:
		_go(Vector2.ZERO)
		_ride.dismount()
		await _put(WHERE)
		await call("_case_" + case)
	_go(Vector2.ZERO)
	OS.remove_logger(_errors)
	_check("nessun errore in tutta la prova, di script o del motore", _errors.count == 0 and _errors.engine == 0, _errors.told_all())
	print("IN SELLA ALLA BARDATURA: %d controlli, %d sbagliati" % [_checks, _wrong])
	if "--quit-at-end" in OS.get_cmdline_user_args():
		get_tree().quit(1 if _wrong > 0 else 0)


# --- I casi -----------------------------------------------------------------------------------

func _case_sale() -> void:
	_check("a piedi la bestia non c'è", not _place.is_here() and not _place.bard().visible and _hidden() == [])
	for k: int in 4:
		await _climb(k)
		var data: MonsterData = _squad.monsters[k]
		var bard: BardModel = _place.bard()
		_check("%s: sale, c'è la bestia col suo segno e lui non si vede" % data.display_name, _place.is_here() and bard.visible and _hidden() == [k] and bard.sign.element == data.primary_type and bard.signs_worn() == 1 and bard.has_spirit and bard.has_armor, "%s %s" % [_hidden(), bard.sign.title])
		_check("%s: ci sta seduto sopra, intero" % data.display_name, _off_saddle() < 0.12 and _tamer._model.scale.x == 1.0 and _tamer._model.is_seated(), "a %.2f" % _off_saddle())
		await _photo("sale_%d" % k)
		await _key((KEY_1 + k) as Key)
		await _frames(28)
		_check("%s: sceso, è lì accanto e la bestia non c'è più" % data.display_name, _on_foot(k), _state())
		await _frames(90)
		_check("%s: e non sta addosso al domatore" % data.display_name, _squad._world_positions[k].distance_to(_at()) > 0.5, "a %.1f" % _squad._world_positions[k].distance_to(_at()))


func _case_verso() -> void:
	await _climb(0)
	for way: Vector2 in WAYS:
		_go(way)
		await _frames(45)
		var ahead: Vector3 = _place.bard().global_basis.z
		var real: Vector2 = CameraConfig.turn_ground(way.normalized(), _tamer._view_turn)
		var off: float = rad_to_deg(absf(Vector2(ahead.x, ahead.z).angle_to(real)))
		var his: float = rad_to_deg(absf(Vector2(sin(_tamer._model.rotation.y), cos(_tamer._model.rotation.y)).angle_to(real)))
		_check("verso %s: bestia e domatore guardano dove vanno" % way, off < 14.0 and his < 25.0, "%.0f e %.0f gradi" % [off, his])
		_check("verso %s: sta sotto di lui e lui poggia sulla sella" % way, Vector2(_place.bard().global_position.x, _place.bard().global_position.z).distance_to(_at()) < 0.02 and _off_saddle() < 0.2, "a %.2f" % _off_saddle())
		_check("verso %s: corre" % way, _place.bard().motion().state() == BardMotion.RUN and _tamer._model.current_movement() == TamerModel.RIDE)
		await _photo("verso_%d" % WAYS.find(way))
	_go(Vector2.ZERO)
	await _frames(70)
	_check("fermandosi si ferma anche lei", _place.bard().motion().state() != BardMotion.RUN and _tamer._model.current_movement() == TamerModel.SADDLED, str(_place.bard().motion().state()))


func _case_cambia() -> void:
	await _climb(0)
	_go(Vector2.RIGHT)
	await _frames(40)
	var beat: float = _place.bard().motion().beat()
	await _key(KEY_2)
	await _frames(75)
	_check("cambiando in corsa non si scende: cambia il segno", _ride.mounted() == 1 and _place.is_here() and _place.bard().sign.element == _squad.monsters[1].primary_type and beat >= 0.0 and _place.bard().motion().state() == BardMotion.RUN, _state())
	_check("dentro c'è solo quello nuovo, l'altro si vede", _hidden() == [1], str(_hidden()))
	_go(Vector2.ZERO)


func _case_fretta() -> void:
	# Ripremere a metà della salita la annulla.
	await _key(KEY_1)
	await _frames(6)
	await _key(KEY_1)
	await _frames(60)
	_check("ripremuto a metà della salita, si resta a piedi", _ride.mounted() == -1 and _on_foot(0), _state())
	# Cambia idea su chi, mentre sale: l'armatura si monta una volta sola. E se poi ci ripensa del tutto, se ne va.
	for gives_up: bool in [false, true]:
		await _key(KEY_1)
		await _frames(20)
		await _key(KEY_2)
		await _frames(24)
		var stands: bool = _place._iron == null and _place._up and _ride.mounted() == -1
		if gives_up:
			await _key(KEY_2)
			await _frames(60)
			_check("cambiato chi e poi annullato, si resta a piedi e lei non c'è più", stands and _ride.mounted() == -1 and _on_foot(0), _state())
		else:
			await _frames(6)
			var again: int = _place.piles_in(BardPieces.State.BUILD)
			await _frames(40)
			_check("cambiato chi mentre sale, non si rimonta da capo e dentro c'è il secondo", stands and again == 0 and _ride.mounted() == 1 and _hidden() == [1] and _place.is_here(), "%d %s" % [again, _state()])
			await _key(KEY_2)
			await _frames(60)
	for code: Key in [KEY_1, KEY_2, KEY_1, KEY_1, KEY_3, KEY_3, KEY_2, KEY_4, KEY_4, KEY_1] as Array[Key]:
		await _key(code)
		await _frames(7)
	await _frames(60)
	_check("premendo tutto in fretta resta una bestia, con dentro uno solo", _ride.mounted() == 0 and _hidden() == [0] and _bards() == 1, _state())
	for n: int in 6:
		await _key(KEY_1)
		await _frames(33 if n % 2 == 0 else 2)
	await _frames(60)
	var mounted: int = _ride.mounted()
	_check("e scendendo e risalendo di continuo pure", _bards() == 1 and (_hidden() == [mounted] if mounted >= 0 else _hidden() == []) and _place.is_here() == (mounted >= 0), _state())


func _case_focus() -> void:
	await _climb(0)
	_go(Vector2.RIGHT)
	await _frames(40)
	_go(Vector2.ZERO)
	await _key(KEY_SPACE)
	await _frames(20)
	_squad.on_spotlight_changed(1, 1.0)
	await _frames(20)
	_check("nel Focus, su un altro, resta la bestia intera", _hidden() == [0] and _place.bard()._faded == 0.0, _state())
	_squad.on_spotlight_changed(0, 1.0)
	await _frames(25)
	_check("su chi ti porta si vede lui, lei si dissolve e il domatore gli sta accanto, in piedi", _hidden() == [] and _place.bard()._faded == 1.0 and not _tamer._model.is_seated() and _tamer._model.position.length() > 0.8 and _squad._world_positions[0].distance_to(_at()) < 0.05, "%s %.2f" % [_state(), _place.bard()._faded])
	await _photo("focus")
	var slot: int = Array(_squad._technique_owner).find(0)
	var to: Vector2 = _at() + Vector2(4.0, 0.0)
	_squad.on_technique_confirmed(slot, to, to + Vector2(2.0, 0.0))
	_check("la mossa entra in coda", _squad._queue_slots.size() == 1)
	await _key(KEY_SPACE)
	var twice: bool = false
	for n: int in 300:
		await _frames(1)
		twice = twice or (_place.bard().has_spirit and not _place.bard().is_draining() and _hidden() == [] and not _squad._in_the_way)
		if n > 30 and _hidden() == [0]:
			break
	_check("lui e la bestia piena non si vedono mai insieme", not twice, _state())
	_check("poi rientra, e lei torna intera", _hidden() == [0] and _place.bard().has_spirit and _ride.mounted() == 0 and _tamer._model.is_seated(), _state())
	await _frames(40)
	_check("e non si vede più attraverso", _place.bard()._faded == 0.0 and _place.bard()._kindled == 1.0)


func _case_tuttinsieme() -> void:
	await _climb(0)
	_go(Vector2.RIGHT)
	_squad.on_gather_requested(1.2)
	await _frames(30)
	_check("con l'All-Out esce anche lui, lei resta sotto il domatore", _hidden() == [] and _place.is_here() and not _place.bard().has_spirit and _off_saddle() < 0.2, _state())
	await _photo("tuttinsieme")
	await _frames(90)
	_check("finito, rientra", _hidden() == [0] and _place.bard().has_spirit, _state())
	_go(Vector2.ZERO)


func _case_ferita() -> void:
	await _climb(0)
	await _frames(20)
	_health.on_monster_struck(0, 5.0, null, true)
	await _frames(3)
	_check("colpito lui, lei trasale", _place.bard().motion().state() == BardMotion.SHY, str(_place.bard().motion().state()))
	_go(Vector2.RIGHT)
	await _frames(60)
	_health.on_monster_struck(0, 5.0, null, true)
	await _frames(3)
	_check("in corsa trema e continua", _place.bard().motion()._shiver > 0.5 and _place.bard().motion().state() == BardMotion.RUN)
	_go(Vector2.ZERO)


# Il boss si fa vivo e lo prende mentre è in sella: esce dalla bestia, e quel balzo non resta a metà finché lo tiene.
func _case_preso() -> void:
	for late: bool in [false, true]:
		await _climb(0)
		await _frames(20)
		if late:
			# Preso mentre sta già balzando giù.
			_ride.dismount()
			await _frames(4)
		var held: Vector2 = _at() + Vector2(4.0, 0.0)
		# Con lo stesso segnale di ZonesVisit, così valgono ordine e collegamenti della partita.
		($Main/ZonesVisit as ZonesVisit).monster_seized.emit(0, held, 1.5)
		await _frames(50)
		var when: String = "mentre balza giù" if late else "mentre è in sella"
		_check("preso %s: il domatore è a piedi, lui si vede ed è intero, nella mano" % when, _ride.mounted() == -1 and not _place.is_here() and _hidden() == [] and _squad._springing.is_empty() and not _squad._melt.has(0) and _squad._world_positions[0].distance_to(held) < 0.3, "%s, balzi %s, luce %s" % [_state(), _squad._springing, _squad._melt])
		($Main/ZonesVisit as ZonesVisit).monster_seized.emit(0, Vector2.INF, 0.0)
		await _frames(90)
		_check("lasciato, torna con gli altri", _squad._world_positions[0].distance_to(_at()) < 9.0 and _squad._leap_lift[0] < 0.01, "a %.1f" % _squad._world_positions[0].distance_to(_at()))


func _case_evolve() -> void:
	await _climb(0)
	var small: float = _place.bard().tail_length()
	_squad.set_stage(0, 1)
	await _frames(5)
	_check("quando cresce, cresce il segno", _place.bard().stage == 1 and _place.bard().tail_length() > small * 1.1 and _hidden() == [0], "%.2f e %.2f" % [small, _place.bard().tail_length()])
	_squad.set_stage(0, 2)
	await _frames(5)
	_check("e all'ultimo stadio è il più grande", _place.bard().stage == 2 and _place.bard().signs_worn() == 1)
	await _photo("evolve")


func _case_carica() -> void:
	_ride.on_charge_changed(true)
	await _frames(3)
	_check("la grande carica fa salire subito, e intanto l'armatura si monta", _place.is_here() and _ride.mounted() == 0 and _tamer._model.is_seated(), _state())
	await _frames(55)
	_check("poi il mostro è dentro", _place.is_here() and _ride.mounted() == 0 and _hidden() == [0] and _off_saddle() < 0.3, _state())
	_ride.on_charge_changed(false)
	# Entrando in terra nemica.
	_ride.on_stronghold_entered(0)
	await _frames(28)
	_check("in terra nemica si combatte a piedi", _on_foot(0), _state())
	await _climb(0)
	_ride.on_run_ended(false, 1.0)
	await _frames(3)
	await _frames(26)
	_check("a partita finita non c'è più", _on_foot(0), _state())
	_ride._playing = true


func _case_riserva() -> void:
	await _climb(0)
	var field: PackedInt32Array = PackedInt32Array([1, 2, 3])
	_squad.on_field_changed(field, PackedInt32Array([0]))
	_ride.on_field_changed(field, PackedInt32Array([0]))
	await _frames(28)
	_check("se va in riserva la bestia se ne va, e lui non si vede", not _place.is_here() and not _squad._views[0].visible and _tamer.seat_height() == 0.0, _state())
	field = PackedInt32Array([0, 1, 2, 3])
	_squad.on_field_changed(field, PackedInt32Array())
	_ride.on_field_changed(field, PackedInt32Array())
	await _frames(28)
	_check("tornato in campo si vede", _on_foot(0), _state())
	# Il cambio arriva mentre sta balzando fuori dalla sella: non deve restare a mezz'aria.
	_squad._spring_age[0] = 0.0
	_squad._springing[0] = Vector2(2.0, 0.0)
	await _frames(2)
	var flying: bool = _squad._springing.has(0)
	_squad.on_field_changed(PackedInt32Array([1, 2, 3]), PackedInt32Array([0]))
	_check("cambiato mentre balza fuori: il balzo finisce lì", flying and _squad._springing.is_empty(), str(_squad._springing))
	_squad.on_field_changed(field, PackedInt32Array())
	await _frames(28)


func _case_tasto() -> void:
	await _climb(0)
	await _hold_f5()
	await _frames(4)
	_check("F12: si cavalca il disegno, come prima", not _place.is_here() and _hidden() == [] and _tamer.seat_height() > 0.1 and _tamer._model.scale.x < 1.0 and _ride.mounted() == 0, _state())
	await _photo("prima")
	await _hold_f5()
	await _frames(60)
	_check("F12 di nuovo: la bestia", _place.is_here() and _hidden() == [0] and _tamer._model.scale.x == 1.0, _state())
	await _photo("adesso")


# La trasformazione: prima l'armatura si monta, vuota; poi il mostro ci si tuffa dentro. Scendendo è il contrario.
func _case_ferro() -> void:
	var bard: BardModel = _place.bard()
	var near: Callable = _near() if "--near" in OS.get_cmdline_user_args() else Callable()
	if near.is_valid():
		get_tree().process_frame.connect(near)
		($Main/CameraHint as CanvasLayer).visible = false
		($Main/Hud as CanvasLayer).visible = false
	_check("i finimenti si smontano in pezzi", _place._piles[0].count() > 40, "%d pezzi" % _place._piles[0].count())
	_go(Vector2.RIGHT)
	await _frames(20)
	_go(Vector2.ZERO)
	_squad._offsets[0] = Vector2(-4.0, 2.0)
	_squad._world_positions[0] = _at() + Vector2(-4.0, 2.0)
	await _key(KEY_1)
	var steps: PackedStringArray = []
	var hollow_first: bool = true
	var together: bool = false
	var lowest: float = 0.0
	var slowest: float = 0.0
	var before: float = _tamer._model.position.y
	for n: int in 90:
		await _frames(1)
		var state: String = "si monta" if _place.piles_in(BardPieces.State.BUILD) == 1 else "si tuffa" if _squad._diving == 0 else "dentro" if _hidden() == [0] else "vuota"
		if steps.is_empty() or steps[-1] != state:
			steps.append(state)
		hollow_first = hollow_first and not (bard.has_spirit and state != "dentro")
		together = together or (bard.has_spirit and _hidden() == [])
		lowest = minf(lowest, _tamer._model.position.y)
		slowest = maxf(slowest, absf(_tamer._model.position.y - before))
		before = _tamer._model.position.y
		if n % 4 == 0 and n < 64:
			await _photo("ferro_a_%02d" % (n / 4))
	_check("prima si monta, poi il mostro si tuffa, poi è dentro", " ".join(steps) in ["si monta si tuffa dentro", "si monta vuota si tuffa dentro"], " > ".join(steps))
	_check("finché lui non è dentro l'armatura è vuota", hollow_first and not together)
	_check("il domatore non affonda e non fa scatti", lowest > -0.03 and slowest < 0.12, "%.2f, al più %.2f a fotogramma" % [lowest, slowest])
	_check("montata: un ferro solo, quello vero, dritta sulle zampe e piena di luce", _place.piles_in(BardPieces.State.IDLE) == 3 and bard.armor_mesh().visible and absf(bard.depth()) < 0.01 and _off_saddle() < 0.12 and bard._reach == BardModel.FULL and bard._kindled == 1.0, "a %.2f" % _off_saddle())
	_go(Vector2.RIGHT)
	await _frames(50)
	if near.is_valid():
		_go(Vector2.ZERO)
		await _frames(30)
	await _key(KEY_1)
	var deepest: float = 0.0
	var down_at: int = -1
	var highest: float = 0.0
	slowest = 0.0
	before = _tamer._model.position.y
	for n: int in 60:
		await _frames(1)
		for pile: BardPieces in _place._piles:
			if pile.state == BardPieces.State.FALL:
				for k: int in pile.count():
					if pile._grown[k] > 0.01:
						deepest = minf(deepest, pile._at[k].y - pile._ground(pile._at[k]))
		if down_at < 0 and _tamer._model.position == Vector3.ZERO:
			down_at = n
		highest = maxf(highest, _tamer._model.position.y - before)
		slowest = maxf(slowest, absf(_tamer._model.position.y - before))
		before = _tamer._model.position.y
		if n % 4 == 0 and n < 64:
			await _photo("ferro_b_%02d" % (n / 4))
	_check("scendendo si ripiega e lo posa, senza scatti", down_at > 8 and down_at < 30 and highest < 0.06 and slowest < 0.12, "a terra dopo %d fotogrammi, al più %.2f" % [down_at, slowest])
	_check("nessun pezzo finisce sotto terra", deepest > -0.001, "%.3f" % deepest)
	_check("il mostro è balzato fuori, intero, di fianco", _hidden() == [] and _squad._world_positions[0].distance_to(_at()) > 0.6 and _squad._springing.is_empty() and _squad._leap_lift[0] == 0.0, "a %.1f" % _squad._world_positions[0].distance_to(_at()))
	_go(Vector2.ZERO)
	await _frames(60)
	_check("dopo un po' non resta niente", _place.piles_in(BardPieces.State.IDLE) == 3 and _place.sparks().alive() == 0 and _squad._melt.is_empty() and _squad._view_sprites[0].modulate == Color.WHITE)
	# Annullata a metà.
	await _key(KEY_1)
	await _frames(18)
	await _key(KEY_1)
	await _frames(3)
	_check("annullata, il ferro ricade", _place.piles_in(BardPieces.State.FALL) == 1 and _place.piles_in(BardPieces.State.BUILD) == 0 and not _place.is_here())
	await _frames(90)
	_check("e resta a terra, col mostro intero", _on_foot(0) and _tamer._model.position == Vector3.ZERO, _state())
	# La carica d'ingresso lancia i pezzi avanti.
	await _climb(0)
	_go(Vector2.RIGHT)
	await _frames(200)
	_check("a slancio pieno", _ride.momentum() >= 1.0)
	_ride.on_stronghold_entered(0)
	_go(Vector2.ZERO)
	await _frames(12)
	var flung: BardPieces = _place._piles.filter(func(one: BardPieces) -> bool: return one.state == BardPieces.State.FALL)[0]
	var middle: Vector3 = Vector3.ZERO
	var many: int = 0
	for k: int in flung.count():
		if flung._grown[k] > 0.9:
			middle += flung._at[k]
			many += 1
	_check("con la carica d'ingresso il ferro vola avanti", middle.x / many > 1.2, "%.1f" % (middle.x / many))
	await _photo("ferro_c_carica")
	await _frames(90)
	# Le scene e la fine della partita: niente che cade.
	await _climb(0)
	_ride.dismount()
	_place.on_staged_changed(true)
	_check("quando comincia una scena non c'è niente in giro", _place.piles_in(BardPieces.State.IDLE) == 3 and _place.sparks().alive() == 0 and not _place.is_here() and not bard.visible and not _tamer._model.is_seated())
	_place.on_staged_changed(false)
	await _frames(40)
	# Tutto in fretta: mai più di tre mucchi, mai uno che resta.
	for n: int in 8:
		_ride._mount(n % 2)
		await _frames([5, 24, 30, 34, 12, 40, 2, 50][n])
		_ride.dismount()
		await _frames([3, 6, 12, 20, 1, 9, 4, 3][n])
	await _frames(100)
	_check("salendo e scendendo di continuo non resta niente", _place.piles_in(BardPieces.State.IDLE) == 3 and _on_foot(0) and _squad._diving == -1 and _squad._springing.is_empty(), _state())
	if near.is_valid():
		get_tree().process_frame.disconnect(near)
		_rig.make_current()


# La lanterna: c'è sempre quando lei non c'è, e mai insieme a lei.
func _case_lanterna() -> void:
	var lantern: TamerLantern = _place.lantern()
	var near: Callable = _near() if "--near" in OS.get_cmdline_user_args() else Callable()
	if near.is_valid():
		get_tree().process_frame.connect(near)
		($Main/CameraHint as CanvasLayer).visible = false
		($Main/Hud as CanvasLayer).visible = false
	await _frames(20)
	_check("a piedi ha la lanterna in mano, chiusa e accesa", lantern.is_lit() and lantern.global_position.distance_to(_tamer._model.hand()) < 0.05, "a %.2f" % lantern.global_position.distance_to(_tamer._model.hand()))
	await _photo("lanterna_0_ferma")
	_go(Vector2.RIGHT)
	await _frames(40)
	_check("correndo pende dalla mano e dondola indietro", lantern.is_lit() and lantern.heart().y < lantern.global_position.y - 0.1)
	await _photo("lanterna_1_corre")
	var most: float = 0.0
	var inside: float = INF
	for n: int in 60:
		_go(Vector2.RIGHT if n < 30 else Vector2.LEFT)
		await _frames(1)
		most = maxf(most, rad_to_deg(Vector3.UP.angle_to(lantern.global_basis.y)))
		inside = minf(inside, Vector2(lantern.heart().x - _tamer.global_position.x, lantern.heart().z - _tamer.global_position.z).length())
	_check("girando di colpo non si ribalta e non entra nel cappotto", most <= lantern.config.swing_most + 1.0 and inside > 0.24, "al più %.0f gradi, a %.2f da lui" % [most, inside])
	_go(Vector2.RIGHT)
	await _frames(25)
	_go(Vector2.ZERO)
	await _frames(30)
	for k: int in 2:
		await _key((KEY_1 + k) as Key)
		await _frames(4)
		_check("salendo la lanterna si apre: non è più in mano (%d)" % (k + 1), not lantern.visible)
		if k == 0:
			await _photo("lanterna_2_si_apre")
		await _frames(60)
		_check("in sella non c'è (%d)" % (k + 1), _place.is_here() and not lantern.visible)
		_go(Vector2.RIGHT)
		await _frames(12)
		_go(Vector2.ZERO)
		await _frames(12)
		await _key((KEY_1 + k) as Key)
		await _frames(18)
		_check("appena sceso si sta chiudendo (%d)" % (k + 1), lantern.visible and not lantern.is_shut())
		await _frames(6)
		await _photo("lanterna_3_si_chiude_%d" % k)
		await _frames(8)
		await _photo("lanterna_4_si_chiude_%d" % k)
		await _frames(40)
		var told: PackedColorArray = lantern._paint.get_shader_parameter(&"glow_scale")
		_check("poi è chiusa, accesa e del colore di chi l'ha portato (%d)" % (k + 1), lantern.is_lit() and told == _place.bard().config.sign_of(_squad.monsters[k].primary_type).light)
		_check("e la luce ai piedi ha quel colore (%d)" % (k + 1), _place._tinted > 0.5)
		await _photo("lanterna_5_accesa_%d" % k)
	await _frames(60 * 8)
	_check("dopo un po' la luce ai piedi torna la sua, la fiamma no", _place._tinted == 0.0 and lantern.is_lit())
	# In fretta: mai senza lanterna a piedi, mai con la lanterna in sella.
	for n: int in 6:
		_ride._mount(n % 2)
		await _frames(4)
		_check("in fretta, in sella (%d)" % n, not lantern.visible)
		_ride.dismount()
		await _frames([3, 14, 20, 26, 5, 40][n])
	await _frames(70)
	_check("salendo e scendendo di continuo resta intera", lantern.is_lit())
	await _key(KEY_1)
	await _frames(12)
	await _key(KEY_1)
	await _frames(70)
	_check("annullata la salita, torna in mano", lantern.is_lit())
	await _climb(0)
	_place.on_staged_changed(true)
	_ride.dismount()
	await _frames(2)
	_check("se comincia una scena è subito intera", lantern.is_lit())
	_place.on_staged_changed(false)
	await _frames(20)
	if near.is_valid():
		get_tree().process_frame.disconnect(near)
		_rig.make_current()


# In fondo: lo lascia a terra.
func _case_terra() -> void:
	await _climb(0)
	_go(Vector2.RIGHT)
	await _frames(30)
	_health.on_monster_struck(0, 1000000.0, null, true)
	await _frames(5)
	_check("chi va a terra resta lì, e la bestia non c'è più", not _place.is_here() and _squad._views[0].visible and _squad._is_down(0) and _tamer.seat_height() == 0.0, _state())
	_go(Vector2.ZERO)
	await _key(KEY_1)
	await _frames(50)
	_check("a terra non può portarti", _ride.mounted() == -1 and not _place.is_here(), _state())


# Quanto terreno copre davanti a sé, correndo in ogni verso, con la telecamera bassa, normale e alta: chi sta per essere
# travolto si deve vedere arrivare. Conta un nemico basso (0,8): coperto = tutto dentro la sagoma di bestia e domatore.
func _case_vista() -> void:
	var camera: Camera3D = _rig.get_viewport().get_camera_3d()
	for view: int in 3:
		var tilt: float = [20.0, 45.0, 70.0][view]
		# Un mostro diverso per ogni inclinazione: così le foto (--hour, --half) li fanno vedere tutti.
		await _climb((view + _hour) % 4)
		_rig._look_tilt = tilt
		var worst: float = 0.0
		var worst_way: int = 0
		var off: float = 1.0
		for k: int in 8:
			var way: Vector2 = Vector2.UP.rotated(TAU * k / 8.0)
			_go(way.snapped(Vector2.ONE * 0.7))
			await _frames(50)
			if k in [1, 5]:
				await _photo("ora%d_meta%d_%.0f_%d" % [_hour, _half, tilt, k])
			var bard: BardModel = _place.bard()
			var front: Vector2 = Vector2(bard.global_basis.z.x, bard.global_basis.z.z).normalized()
			off = minf(off, front.dot(way))
			var shape: PackedVector2Array = PackedVector2Array()
			for bones: Skeleton3D in [bard.skeleton(), _tamer._model.skeleton()] as Array[Skeleton3D]:
				for b: int in bones.get_bone_count():
					shape.append(camera.unproject_position(bones.global_transform * bones.get_bone_global_pose(b).origin))
			shape = Geometry2D.convex_hull(shape)
			var clear: float = 0.0
			for n: int in range(2, 40):
				var at: Vector2 = _at() + way * n * 0.25
				var feet: Vector3 = TerrainData.ground(_tamer.terrain, at)
				if [0.05, 0.4, 0.8].all(func(h: float) -> bool: return Geometry2D.is_point_in_polygon(camera.unproject_position(feet + Vector3.UP * h), shape)):
					clear = n * 0.25
			if clear > worst:
				worst = clear
				worst_way = k
		print("     telecamera a %.0f (davvero %.0f): copre fino a %.2f davanti a sé (verso %d), guarda dove va %.3f" % [tilt, -rad_to_deg(camera.global_rotation.x), worst, worst_way, off])
		_check("a %.0f gradi la bestia guarda dove va" % tilt, off > 0.98, "%.3f" % off)
		if tilt >= 45.0:
			_check("a %.0f gradi chi sta per essere travolto si vede" % tilt, worst < SEEN_AHEAD, "coperto fino a %.2f" % worst)
	_go(Vector2.ZERO)


# Ogni vestito del guardaroba in sella alla bestia: ci sta seduto, e le gambe non bucano il cappotto né le braccia la
# sciarpa, da fermo, al trotto, al galoppo, girando e mentre ordina. Con --shots le foto da davanti, di fianco e da dietro.
func _case_vestiti() -> void:
	var sets: PackedStringArray = ("0-%d" % (WORN.size() - 1)).split("-")
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--sets="):
			sets = arg.trim_prefix("--sets=").split("-")
	for n: int in range(int(sets[0]), int(sets[-1]) + 1):
		var look: TamerLook = LookSamples.named(WORN[n][0], WARDROBE)
		var title: String = "%s, vestito %s" % [WORN[n][1], WORN[n][0]]
		_tamer.on_look_chosen(look)
		_tamer.on_class_chosen(load("res://data/classes/%s.tres" % WORN[n][1]))
		await _climb(0)
		var model: TamerModel = _tamer._model
		var clips: Array[ClothClip] = []
		for pair: Array in CLOTHS:
			var cloth: Array[String] = TamerCloth.coat()
			if pair[0] != null:
				cloth.assign(pair[0])
			var body: Array[String] = []
			body.assign(pair[1])
			clips.append(ClothClip.new())
			clips[-1].setup(model.skeleton(), model.body(), cloth, body, pair[2])
		clips[0].fold = SEAT_FOLD
		var holes := PackedInt32Array([0, 0, 0])
		var where: String = ""
		var furthest: float = 0.0
		var gaps: Array[Vector2] = [Vector2.ZERO, Vector2.RIGHT, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP, Vector2.ZERO]
		for k: int in gaps.size():
			_go(gaps[k])
			if k == 2 or k == 4:
				model.give_order(gaps[k].orthogonal())
			for step: int in 45:
				await _frames(1)
				if step % 3 == 0:
					furthest = maxf(furthest, _off_saddle())
					for c: int in clips.size():
						if clips[c].count() > 0:
							holes[c] += 1
							where = "tratto %d, passo %d: %s" % [k, step, clips[c].spots[0]]
			if k in [0, 1, 4]:
				await _dressed_photo("%02d_%s_%d" % [n, title.replace(", vestito ", "_"), k], k)
		_check("%s: sta seduto sulla bestia" % title, furthest < 0.2 and model.is_seated(), "a %.2f" % furthest)
		_check("%s: niente buca cappotto e sciarpa" % title, holes[0] + holes[1] + holes[2] == 0, "momenti %s su 105; %s" % [holes, where])
		_go(Vector2.ZERO)
		_ride.dismount()
		await _frames(50)


func _dressed_photo(title: String, moment: int) -> void:
	if _shots.is_empty():
		return
	var near: Camera3D = Camera3D.new()
	near.fov = 30.0
	add_child(near)
	near.make_current()
	# Da ferma guarda in giù (sud), al trotto a destra, al galoppo a sinistra: di tre quarti davanti, di fianco, da dietro.
	var front: Vector3 = _place.bard().global_basis.z.normalized()
	var side: Vector3 = _place.bard().global_basis.x.normalized()
	var from: Vector3 = [front * 4.0 + side * 3.2, side * 5.4, side * 3.6 - front * 4.2][[0, 1, 4].find(moment)]
	near.global_position = _tamer.global_position + from + Vector3.UP * 2.6
	near.look_at(_tamer.global_position + Vector3.UP * 1.05)
	await _photo(title)
	near.queue_free()
	_rig.make_current()


# --- Il giro da filmare ---------------------------------------------------------------------------

# La squadra attacca come sempre. Ogni pezzo scrive il fotogramma in cui comincia: "TAGLIO".
func _tour() -> void:
	var horde: ZonesHorde = $Main/Horde
	await _put(WHERE)
	_say("inizio")
	await _frames(30)
	for k: int in 4:
		await _climb(k)
		for way: Vector2 in ([Vector2.UP, Vector2(1, -1), Vector2.RIGHT] if k % 2 == 0 else [Vector2(1, 1), Vector2.DOWN, Vector2.LEFT]) as Array[Vector2]:
			_go(way)
			await _frames(34)
	_say("orda")
	# A slancio pieno contro l'orda.
	await _climb(0)
	_go(Vector2.RIGHT)
	for n: int in 3:
		await _frames(70)
		var ring: PackedVector2Array = PackedVector2Array()
		for i: int in 24:
			ring.append(Vector2.from_angle(i * 2.4) * sqrt(i) * 0.62)
		horde.on_band_wanted(60 + n, _at() + Vector2(15.0, 0.0), ring, null, 0.0, 0.0)
	await _frames(120)
	_go(Vector2.ZERO)
	_say("mossa")
	await _frames(50)
	await _key(KEY_SPACE)
	await _frames(50)
	_squad.on_spotlight_changed(0, 1.0)
	await _frames(60)
	var slot: int = Array(_squad._technique_owner).find(0)
	_squad.on_technique_confirmed(slot, _at() + Vector2(5.0, 0.0), _at() + Vector2(7.0, 0.0))
	await _key(KEY_SPACE)
	_go(Vector2.UP)
	await _frames(170)
	_say("prima")
	_go(Vector2.RIGHT)
	await _frames(30)
	await _hold_f5()
	await _frames(110)
	_say("adesso")
	await _hold_f5()
	await _frames(120)
	_go(Vector2.ZERO)
	await _frames(50)
	await _key(KEY_1)
	await _frames(70)
	_say("fine")


# Quello che le foto e i filmati da vicino usano al posto della camera del gioco (--near).
func _near() -> Callable:
	var near: Camera3D = Camera3D.new()
	near.fov = 34.0
	add_child(near)
	near.make_current()
	return func() -> void:
		near.global_position = _tamer.global_position + Vector3(2.6, 2.6, 6.2)
		near.look_at(_tamer.global_position + Vector3(0.0, 0.8, 0.0))


# La trasformazione, da vicino: una camera sua che gli sta di fianco. I tempi sono per --fixed-fps 30.
func _tour_change() -> void:
	var near: Camera3D = Camera3D.new()
	near.fov = 34.0
	add_child(near)
	near.make_current()
	var follow: Callable = func() -> void:
		near.global_position = _tamer.global_position + Vector3(3.6, 3.5, 8.4)
		near.look_at(_tamer.global_position + Vector3(0.0, 0.85, 0.0))
	get_tree().process_frame.connect(follow)
	await _put(WHERE)
	# In tre pezzi, da filmare insieme: --part=0|1 i quattro mostri, --part=2 i casi, --part=3|4 da più vicino.
	var part: int = 2
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--part="):
			part = int(arg.trim_prefix("--part="))
	($Main/CameraHint as CanvasLayer).visible = false
	if part < 2:
		($Main/Hud as CanvasLayer).visible = false
	if part >= 3:
		# Montaggio e smontaggio, da vicino: due mostri per pezzo (--part=3|4).
		get_tree().process_frame.disconnect(follow)
		var close: Callable = _near()
		get_tree().process_frame.connect(close)
		for k: int in ([[0, 1], [2, 3]] as Array[Array])[part - 3]:
			_go(Vector2.RIGHT)
			await _frames(16)
			_go(Vector2.ZERO)
			await _frames(14)
			_squad._offsets[k] = Vector2(-3.4, 1.6)
			_squad._world_positions[k] = _at() + Vector2(-3.4, 1.6)
			_say("sale %d" % k)
			await _key((KEY_1 + k) as Key)
			await _frames(52)
			_say("scende %d" % k)
			await _key((KEY_1 + k) as Key)
			await _frames(56)
		_say("fine")
		return
	for k: int in ([[0, 1], [2, 3], []] as Array[Array])[part]:
		_say("sale %d" % k)
		await _climb(k)
		await _frames(22)
		_go([Vector2.RIGHT, Vector2.LEFT, Vector2.RIGHT, Vector2.LEFT][k])
		await _frames(18)
		_say("scende %d" % k)
		await _key((KEY_1 + k) as Key)
		await _frames(9)
		_go(Vector2.ZERO)
		await _frames(35)
	if part < 2:
		_say("fine")
		return
	# In corsa: la salita non ferma, e poi cambia chi c'è dentro.
	_say("cambia")
	_go(Vector2.RIGHT)
	for k: int in [0, 1, 3]:
		await _key((KEY_1 + k) as Key)
		await _frames(38)
	_go(Vector2.ZERO)
	await _frames(10)
	_say("terra")
	await _put(WHERE + Vector2(0.0, 20.0))
	await _key(KEY_1)
	_go(Vector2.LEFT)
	await _frames(35)
	_health.on_monster_struck(0, 1000000.0, null, true)
	await _frames(6)
	_go(Vector2.ZERO)
	await _frames(40)
	get_tree().process_frame.disconnect(follow)
	_rig.make_current()
	# Dalla camera del gioco: si entra in una roccaforte a slancio pieno.
	_say("carica")
	var place: StrongholdData = ($Main/ZonesWar as ZonesWar).config.strongholds[0]
	await _put(place.center + Vector2(place.radius + 34.0, 0.0))
	_ride._mount(1)
	_go(Vector2.LEFT)
	await _frames(30)
	for n: int in 260:
		if _ride.mounted() < 0:
			break
		await _frames(1)
	await _frames(10)
	_go(Vector2.ZERO)
	await _frames(50)
	_say("fine")


func _say(what: String) -> void:
	print("TAGLIO %s %d" % [what, Engine.get_process_frames()])


# --- Attrezzi --------------------------------------------------------------------------------------

func _climb(k: int) -> void:
	await _key((KEY_1 + k) as Key)
	await _frames(int(_ride.config.mount_seconds * 60.0) + 40)


# Chi della squadra non si vede, e dovrebbe essere dentro la bestia.
func _hidden() -> Array:
	return range(4).filter(func(i: int) -> bool: return not _squad._views[i].visible and _squad._underground[i] == 0)


func _bards() -> int:
	return _place.get_children().filter(func(node: Node) -> bool: return node is BardModel).size()


func _on_foot(k: int) -> bool:
	return not _place.is_here() and not _place.bard().visible and (_squad._views[k].visible or _squad._underground[k] == 1) and _hidden() == [] and _tamer.seat_height() == 0.0 and _tamer._model.scale.x == 1.0 and not _tamer._model.is_seated()


func _state() -> String:
	return "porta %d, bestia %s, spirito %s, nascosti %s, dorso %.2f" % [_ride.mounted(), _place.is_here(), _place.bard().has_spirit, _hidden(), _tamer.seat_height()]


# Quanto è lontano dal cuoio il punto con cui poggia (quel poco che il dorso lo sbalza è voluto).
func _off_saddle() -> float:
	var model: TamerModel = _tamer._model
	var bottom: Vector3 = model.position + model._model.global_basis.y.normalized() * (model.config.seated_hips * model.seated_size())
	return bottom.distance_to(_place.bard().seat().origin)


func _at() -> Vector2:
	return Vector2(_tamer.global_position.x, _tamer.global_position.z)


func _put(at: Vector2) -> void:
	_tamer.global_position = Vector3(at.x, 0.0, at.y)
	_tamer._stand_on_ground()
	_tamer.position_changed.emit(_tamer.global_position)
	await _frames(20)


func _go(way: Vector2) -> void:
	for pair: Array in [[&"move_right", way.x > 0.0], [&"move_left", way.x < 0.0], [&"move_down", way.y > 0.0], [&"move_up", way.y < 0.0]]:
		if pair[1]:
			Input.action_press(pair[0])
		else:
			Input.action_release(pair[0])


func _hold_f5() -> void:
	# Il tasto si vede solo nel fotogramma in cui è premuto: si parte dall'inizio di uno.
	await _frames(1)
	Input.action_press(&"debug_saddle")
	await _frames(1)
	Input.action_release(&"debug_saddle")
	await _frames(1)


func _photo(title: String) -> void:
	if _shots.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(_shots)
	RenderingServer.render_loop_enabled = true
	for n: int in 2:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_shots, title])
	RenderingServer.render_loop_enabled = false


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)


func _frames(count: int) -> void:
	for n: int in count:
		await get_tree().process_frame


func _check(what: String, good: bool, detail: String = "") -> void:
	_checks += 1
	if not good:
		_wrong += 1
	print("%s %s%s" % ["ok  " if good else "[NO]", what, "" if detail.is_empty() else " (%s)" % detail])
