class_name CameraRig
extends Camera3D
## La camera. Con free_config la gira il giocatore col mouse, tutto attorno al
## domatore (deciso da Davide il 2026-12-22): Focus e raffica tengono l'angolo
## in cui si stava guardando. Senza free_config (scene di prova) nel gioco
## normale non ruota, e nel Focus e nella raffica gira da sola a destra e
## sinistra (2026-12-04). Lo dice con turn_changed. Ha tre inquadrature:
## - classica: segue il domatore dall'alto;
## - Focus: si avvicina e si abbassa sul mostro scelto nella ruota (lasciando
##   la destra alla ruota); mentre si mira si allontana quanto basta per far
##   vedere la gittata;
## - raffica: alla chiusura del Focus segue i colpi uno alla volta (deciso da
##   Davide il 2026-12-04): durante la carica di ogni colpo primo piano basso
##   sul mostro che sta per lanciare; poi corre lungo la mossa fino all'area,
##   dove arriva quando il colpo cade (FOLLOW, 2026-12-23), o stacca netto
##   sull'area al lancio (CUT); dopo l'ultimo colpo torna classica, o va sul
##   mostro scelto se intanto il Focus è stato riaperto.
## I passaggi girano a tempo reale (non rallentano col Focus). Quando
## l'inclinazione cambia lo dice a tutti quelli che disegnano sprite, perché
## li tengano rivolti alla camera.
## Su una mappa col pavimento dell'occhio (map_shape) vicino a una roccia si alza e
## si inclina di più, così guarda lo stesso punto senza entrare nella pietra (Davide,
## 2026-12-24).
## I numeri sono in data/config/camera.tres.

## Gli angoli del terreno inquadrato, relativi al punto guardato (x = X, y = Z),
## in ordine: alto-sinistra, alto-destra, basso-destra, basso-sinistra dello
## schermo. A camera girata sono girati anche loro.
## È sempre la vista classica: l'orda la usa per far nascere i nemici fuori
## dallo schermo, e non deve farli nascere vicino quando la camera si avvicina.
signal ground_view_changed(corners: PackedVector2Array)
## L'inclinazione della camera è cambiata (gradi verso il basso): quella vera, anche
## quando si è alzata sopra una roccia.
signal tilt_changed(tilt_degrees: float)
## La camera è girata a destra o sinistra (gradi; 0 = come la vista classica).
## Chi disegna sprite li gira allo stesso modo (CameraConfig.sprite_basis).
signal turn_changed(turn_degrees: float)
## L'inquadratura è cambiata (Mode: classica, Focus, raffica).
signal view_mode_changed(mode: int)
## Nella raffica, il colpo che la camera inquadra adesso: i suoi punti (dove
## colpisce e il mostro che lancia) e quanto spazio occupa l'area attorno;
## vuoto quando la raffica è finita. Per scurire il resto (2026-12-04).
signal shot_framed(points: PackedVector2Array, pad: float)
## Durante la carica di un colpo lontano: i secondi veri in più che servono alla
## camera per arrivare dove cadrà. Il gioco resta fermo fino ad allora.
signal travel_requested(seconds: float)

enum Mode { CLASSIC, FOCUS, BURST }

## Sotto queste differenze il passaggio si considera finito.
const SNAP_DISTANCE: float = 0.001
const SNAP_DEGREES: float = 0.01
## Passo con cui si cerca la distanza giusta per inquadrare un'area.
const FIT_STEP: float = 0.25
## Spazio attorno al mostro nel primo piano della carica (unità), e di quanto
## la camera guarda dietro i suoi piedi per avere il corpo al centro.
const WINDUP_PAD: float = 1.0
const WINDUP_LIFT: float = 0.6
## Accanto a una roccia, quanto dello scatto di un colpo ci sta: si prova una parte per volta
## (quota della distanza), poi si stringe a metà tante volte.
const PUNCH_STEP: float = 0.02
const PUNCH_HALVINGS: int = 6
## Nelle scene: quanto l'occhio sta sopra il terreno, quanto si sente la scossa (è più vicina), e di quanto
## sono inclinati al minimo gli sprite.
const SCENE_MARGIN: float = 0.35
const SCENE_SHAKE: float = 0.4
const SCENE_SPRITES: float = 2.0

@export var config: CameraConfig
## La telecamera girata dal giocatore; vuoto = la camera di prima, fissa a nord.
@export var free_config: FreeCameraConfig
## Le colline (vuoto = tutto piatto).
@export var terrain: TerrainData
## La mappa con le sue rocce. Vuota, o senza il pavimento dell'occhio = conta solo il terreno.
@export var map_shape: MapShape

var _mode: Mode = Mode.CLASSIC
var _tamer: Vector2 = Vector2.ZERO
# Inquadratura attuale: dove guarda rispetto al domatore, inclinazione, distanza.
var _offset: Vector2 = Vector2.ZERO
var _tilt: float = 0.0
var _distance: float = 0.0
var _sent_tilt: float = -1.0
var _turn: float = 0.0  # gradi a destra o sinistra
var _sent_turn: float = 0.0
# La vista classica scelta dal giocatore, e l'ultima detta all'orda.
var _look_turn: float = 0.0
var _look_tilt: float = 0.0
var _told_turn: float = 0.0
var _told_tilt: float = 0.0
# Dove qualcuno la sta portando (on_led): inclinazione, direzione (gradi), e com'era prima. INF = nessuno.
var _led_tilt: float = INF
var _led_turn: float = INF
var _tilt_before: float = INF
var _lift: float = 0.0  # quota del terreno guardato, seguita con dolcezza
# Di quanto si è alzata per stare sopra le rocce, e l'inclinazione con cui da lì guarda
# lo stesso punto (_tilt resta quella della vista).
var _rise: float = 0.0
var _eye_tilt: float = 0.0
var _forced_turn: float = NAN  # solo per le scene di prova (force_turn)

# Focus: il mostro in risalto e quanto terreno serve vedergli attorno.
var _spotlight: int = -1
var _reach: float = 0.0
var _monster_positions: PackedVector2Array = PackedVector2Array()
# Coda: per ogni tecnica confermata, i punti da inquadrare nella raffica. La mira
# li manda a ogni conferma, ma cosa è in coda lo dice solo la squadra
# (technique_queue_changed): i punti di una conferma che lei rifiuta si buttano.
var _techniques: Array[TechniqueData] = []
# La chiave è la tecnica, non il suo posto nell'elenco: quando la squadra toglie
# delle mosse le altre scalano di posto, e la coda arriva coi numeri nuovi.
var _queued: Dictionary = {}  # tecnica -> PackedVector2Array (a, b, mostro)
var _queue_size: int = 0
var _queue_order: PackedInt32Array = PackedInt32Array()  # la coda della squadra, in ordine
# Raffica, un colpo alla volta (Davide, 2026-12-04): i colpi fotografati alla
# chiusura del Focus, nell'ordine in cui partono, con i punti da inquadrare
# (mostro e area), il mostro che lancia, l'area da sola e lo spazio attorno;
# quello inquadrato adesso; se è in carica o già partito, e da quanto.
var _shots: Array[TechniqueData] = []
var _shot_points: Array[PackedVector2Array] = []
var _shot_monsters: PackedVector2Array = PackedVector2Array()
var _shot_areas: Array[PackedVector2Array] = []
var _shot_pads: PackedFloat32Array = PackedFloat32Array()
var _shot_index: int = 0
var _strike: bool = false  # false = carica (primo piano), true = colpo partito
var _phase_time: float = 0.0
var _lead: float = 0.0  # di quanto la camera parte prima del colpo (0 = al lancio)
var _landing: float = 0.0  # un colpo lento ancora in volo: quanto manca, circa
var _launched: int = 0  # colpi già partiti in questa raffica
var _snap: bool = false  # al prossimo fotogramma la camera salta senza passaggio
var _finale_left: float = 0.0
var _launch_from: Vector2 = Vector2.ZERO  # dov'era il mostro quando il colpo è partito
var _spot_sent: bool = false  # se c'è un colpo annunciato con shot_framed
var _owner_slots: PackedInt32Array = PackedInt32Array()  # di chi è ogni tecnica
var _hold_left: float = 0.0
# Colpi della raffica (2026-12-04): scatto in avanti (quota della distanza,
# che torna a zero da sola) e scossa (unità, per i secondi che restano).
var _punch: float = 0.0
# La parte dello scatto che si vede sopra le rocce: tutto, o quanto ce ne sta (_ease_punch); e se
# il colpo si è appena abbattuto, cioè se quella parte è ancora da decidere.
var _fitted_punch: float = 0.0
var _just_landed: bool = false
var _shake: float = 0.0
var _shake_left: float = 0.0
var _shake_share: float = 1.0  # quanta ne vuole il giocatore (Opzioni)
var _shake_time: float = 0.0
var _scene_shaken: Vector3 = Vector3.ZERO  # di quanto la scossa sposta l'occhio in una scena
var _queue_left: int = 0  # colpi ancora in coda, per riconoscere l'ultimo
# Quanto si allontana correndo in sella (solo la prova della brughiera).
var _pull: float = 1.0
var _widen: float = 1.0
var _opened: float = 1.0
# Chi si tiene dentro insieme al domatore, da quanto lontano e quanto inclinati (il
# gigante nella tana, prova della brughiera; INF = nessuno).
var _shared: Vector2 = Vector2.INF
var _shared_view: Vector3 = Vector3.ZERO
var _also: Vector2 = Vector2.INF
# Una scena la porta dove vuole (on_directed): intanto niente la muove.
var _directed: bool = false
# Dopo il colpo finale la camera torna alla vista classica con calma.
var _returning: bool = false


func _ready() -> void:
	fov = config.fov_degrees
	_look_tilt = free_config.tilt_start if free_config != null else config.tilt_degrees
	_tilt = _look_tilt
	_distance = config.distance
	get_viewport().size_changed.connect(_emit_ground_view)
	_emit_ground_view()
	_apply()


func _process(delta: float) -> void:
	if _directed:
		_shake_time += delta
		_shake_left = maxf(_shake_left - delta, 0.0)
		return
	if fov != config.fov_degrees:
		# Di ritorno da una scena.
		fov = lerpf(fov, config.fov_degrees, 1.0 - exp(-config.return_speed * delta))
		if absf(fov - config.fov_degrees) < SNAP_DEGREES:
			fov = config.fov_degrees
	if _mode == Mode.BURST:
		_phase_time += delta
		_landing = maxf(_landing - delta, 0.0)
		# Dopo l'ultimo colpo: si resta sul finale, poi si torna classica. Vale
		# anche se la coda si è svuotata senza un lancio (il mostro dell'ultima
		# mossa è andato a terra prima di lanciarla): non c'è più niente da aspettare.
		# Un mostro in risalto vuol dire che il Focus è già stato riaperto: la coda è
		# di quello nuovo, e finita la sosta si va su quel mostro (Davide, 2026-12-24).
		if (_queue_size == 0 or _spotlight != -1) and _landing <= 0.0:
			if _finale_left > 0.0:
				_finale_left -= delta
			else:
				_hold_left -= delta
				if _hold_left <= 0.0:
					_set_mode(Mode.CLASSIC if _spotlight == -1 else Mode.FOCUS)
	_follow_lead(delta)
	var target: Array = _target()
	var target_offset: Vector2 = target[0]
	var target_tilt: float = target[1]
	var target_distance: float = target[2] * (_pull * _widen * _opened if _mode == Mode.CLASSIC else 1.0)
	_punch = move_toward(_punch, 0.0, delta * config.punch_recovery)
	_shake_time += delta
	if _shake_left > 0.0:
		_shake_left = maxf(_shake_left - delta, 0.0)
	var speed: float = config.return_speed if _returning else config.transition_speed
	if _mode == Mode.BURST and _travel_share() > 0.0 and config.burst_style == CameraConfig.BurstStyle.FOLLOW:
		speed = config.follow_speed
	var share: float = 1.0 - exp(-speed * delta)
	var cut: bool = _snap
	if _snap:
		share = 1.0
		_snap = false
	_offset = _offset.lerp(target_offset, share)
	_tilt = lerpf(_tilt, target_tilt, share)
	var target_turn: float = _target_turn()
	_turn = lerpf(_turn, target_turn, share)
	if absf(_turn - target_turn) < SNAP_DEGREES:
		_turn = target_turn
	_distance = lerpf(_distance, target_distance, share)
	if _offset.distance_to(target_offset) < SNAP_DISTANCE:
		_offset = target_offset
	if absf(_tilt - target_tilt) < SNAP_DEGREES:
		_tilt = target_tilt
	if absf(_distance - target_distance) < SNAP_DISTANCE:
		_distance = target_distance
	if terrain != null and free_config != null:
		_lift = lerpf(_lift, terrain.height_at(_tamer + _offset), 1.0 if cut else 1.0 - exp(-free_config.height_follow * delta))
	if _stays_above_rocks():
		_follow_rise(_eye_at(target_offset, target_tilt, target_turn, target_distance), 1.0 if cut or free_config.roof_follow <= 0.0 else 1.0 - exp(-free_config.roof_follow * delta))
		_ease_punch(delta)
	if _returning and _offset == target_offset and _distance == target_distance and _tilt == target_tilt and _turn == target_turn:
		_returning = false
	_apply()


## Da collegare al segnale looked di CameraLook: il mouse si è mosso di tanti
## pixel. A destra si guarda a destra, in su si guarda più lontano. Vale solo
## nella vista classica.
func on_looked(pixels: Vector2) -> void:
	if _mode != Mode.CLASSIC or free_config == null:
		return
	# Chi muove il mouse la riprende.
	if pixels != Vector2.ZERO:
		_led_tilt = INF
		_led_turn = INF
		_tilt_before = INF
	var turned: float = -pixels.x * free_config.turn_per_pixel
	var before: float = _look_tilt
	_look_turn += turned
	if _shared == Vector2.INF:
		_look_tilt = clampf(_look_tilt + pixels.y * free_config.tilt_per_pixel, free_config.tilt_min, free_config.tilt_max)
	# Subito, senza la dolcezza dei passaggi: la mano non deve sentire ritardo.
	_turn += turned
	# Tornando da un'altra vista però il mouse non la porta oltre la vista a cui torna, né
	# oltre dov'era: in su non più in basso, in giù non più in alto (Davide, 2026-12-24).
	# Da ferma non cambia niente.
	_tilt = clampf(_tilt + _look_tilt - before, minf(_tilt, _look_tilt), maxf(_tilt, _look_tilt))
	_apply()
	if absf(_look_turn - _told_turn) >= free_config.view_step or absf(_look_tilt - _told_tilt) >= free_config.view_step:
		_emit_ground_view()


## Da collegare al segnale position_changed del domatore.
func follow_target(target_position: Vector3) -> void:
	_tamer = Vector2(target_position.x, target_position.z)
	_apply()


## Da collegare al segnale spotlight_changed della ruota: il mostro da
## mettere in risalto (-1 = nessuno) e quanto terreno serve vedergli attorno.
func on_spotlight_changed(monster: int, reach: float) -> void:
	_spotlight = monster
	_reach = reach
	# La raffica si guarda fino in fondo: poi è _process ad andare sul mostro scelto.
	if _mode == Mode.BURST:
		return
	_set_mode(Mode.FOCUS if monster != -1 else Mode.CLASSIC)


## Da collegare al segnale monster_positions_changed della squadra.
func on_monster_positions_changed(positions: PackedVector2Array) -> void:
	_monster_positions = positions


## Da collegare al segnale techniques_ready della squadra.
func on_techniques_ready(techniques: Array[TechniqueData], _owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_techniques = techniques
	_owner_slots = owner_slots


## Da collegare al segnale technique_confirmed della mira: si ricorda dove
## colpirà, per inquadrarlo nella raffica.
func on_technique_confirmed(slot: int, a: Vector2, b: Vector2) -> void:
	var points: PackedVector2Array = PackedVector2Array([a, b])
	# Una tecnica senza mira (scudo, cura...) non ha punti: si inquadra il
	# domatore, attorno a cui succede.
	if slot < _techniques.size() and _techniques[slot].shape == TechniqueData.Shape.NO_AIM and not _techniques[slot].helps_ally():
		points = PackedVector2Array([_tamer])
	# Il mostro che lancia è quello della tecnica (non quello in risalto: alla
	# conferma la lista è già passata al mostro dopo).
	if slot < _owner_slots.size() and _owner_slots[slot] < _monster_positions.size():
		points.append(_monster_positions[_owner_slots[slot]])
	if slot >= 0 and slot < _techniques.size():
		_queued[_techniques[slot]] = points


## Da collegare al segnale technique_queue_changed della squadra.
func on_technique_queue_changed(slots: PackedInt32Array) -> void:
	_queue_size = slots.size()
	_queue_left = slots.size()
	# Anche durante la raffica: il Focus si può riaprire prima che la camera sia
	# tornata, e la coda nuova è quella che conta.
	# I punti delle conferme rifiutate si buttano alla chiusura del Focus, non qui:
	# se la squadra ha appena rinumerato le mosse, l'elenco nuovo arriva dopo.
	_queue_order = slots.duplicate()
	if _mode == Mode.BURST and _queue_size == 0:
		_hold_left = config.burst_hold_seconds


# Dei punti ricordati alla conferma restano solo quelli delle tecniche che la
# squadra ha davvero in coda.
func _forget_unqueued() -> void:
	var kept: Dictionary = {}
	for slot: int in _queue_order:
		var move: TechniqueData = _move_at(slot)
		if _queued.has(move):
			kept[move] = _queued[move]
	_queued = kept


# La tecnica che sta in quel posto dell'elenco (null se non c'è).
func _move_at(slot: int) -> TechniqueData:
	return _techniques[slot] if slot >= 0 and slot < _techniques.size() else null


# Quale colpo della raffica è la tecnica di quel posto (-1 = nessuno).
func _shot_of(slot: int) -> int:
	var move: TechniqueData = _move_at(slot)
	return _shots.find(move) if move != null else -1


## Per le prove: i punti ricordati per le tecniche in coda (slot -> punti).
func queued_points() -> Dictionary:
	var out: Dictionary = {}
	for slot: int in _queue_order:
		if _queued.has(_move_at(slot)):
			out[slot] = _queued[_move_at(slot)]
	return out


## Da collegare al segnale focus_changed del sistema Tempo: alla chiusura,
## se c'è una coda, si passa alla raffica.
func on_focus_changed(active: bool) -> void:
	if active:
		return
	# Cosa c'è in coda lo decide la squadra: una conferma che lei ha rifiutato
	# (mostro a terra o ancora fermo per uno scatto, mossa in ricarica) ha
	# lasciato qui i suoi punti, ma non è un colpo da guardare.
	_forget_unqueued()
	if _queued.is_empty():
		_set_mode(Mode.CLASSIC)
		return
	_set_mode(Mode.BURST)
	_shots = []
	_shot_points.clear()
	_shot_monsters = PackedVector2Array()
	_shot_areas.clear()
	_shot_pads = PackedFloat32Array()
	for slot: int in _queue_order:
		var move: TechniqueData = _move_at(slot)
		if not _queued.has(move):
			continue
		# L'ultimo punto è il mostro. Quello che si inquadra si rifà coi punti
		# veri a ogni carica e a ogni lancio (_frame_shot).
		var points: PackedVector2Array = _queued[move]
		_shots.append(move)
		_shot_points.append(points)
		_shot_monsters.append(points[-1])
		_shot_areas.append(points)
		_shot_pads.append(0.0)
		_frame_shot(_shots.size() - 1, move, points[-1], points[0], points[mini(1, points.size() - 1)])
	_shot_index = 0
	_strike = false
	_phase_time = 0.0
	_lead = 0.0
	_landing = 0.0
	_launched = 0
	_finale_left = 0.0
	_hold_left = config.burst_hold_seconds
	_send_spot()


## Da collegare al segnale windup_changed del sistema Tempo: comincia la
## carica del prossimo colpo, la camera va in primo piano su chi lancerà.
func on_windup_changed(active: bool) -> void:
	if not active or _mode != Mode.BURST or _shots.is_empty():
		return
	_shot_index = mini(_launched, _shots.size() - 1)
	_strike = false
	_phase_time = 0.0
	_lead = 0.0
	_snap = config.burst_style == CameraConfig.BurstStyle.CUT
	_send_spot()


## Da collegare al segnale next_shot_aimed della squadra, che arriva subito dopo
## l'inizio della carica: i punti veri del colpo. Se cadrà lontano la camera parte
## prima, e chiede il tempo che le serve; un colpo lento quel tempo lo dà da sé.
func on_next_shot_aimed(slot: int, technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2) -> void:
	var index: int = _shot_of(slot)
	if _mode != Mode.BURST or _strike or index == -1:
		return
	_shot_index = index
	_frame_shot(index, technique, origin, a, b)
	if config.burst_style != CameraConfig.BurstStyle.FOLLOW:
		return
	var farthest: float = 0.0
	for p: Vector2 in _shot_areas[index]:
		farthest = maxf(farthest, p.distance_to(origin))
	var wanted: float = config.travel_seconds * minf(farthest / config.travel_full_distance, 1.0)
	_lead = maxf(wanted - technique.landing_seconds(origin, a), 0.0)
	if _lead > 0.0:
		travel_requested.emit(_lead)


## Da collegare al segnale technique_launched della squadra: nella raffica la
## camera resta un attimo sul colpo appena partito, poi passa al prossimo.
func on_technique_launched(slot: int, technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2) -> void:
	if _mode != Mode.BURST:
		return
	var index: int = _shot_of(slot)
	if index == -1:
		return
	_shot_index = index
	_launched += 1
	_launch_from = _shot_monster_now()
	_strike = true
	# Il viaggio cominciato durante la carica continua da dov'era.
	_phase_time = 0.0
	_landing = technique.landing_seconds(origin, a)
	# Coi numeri di questo lancio: coi colpi legati può essere cresciuta.
	_frame_shot(index, technique, origin, a, b)
	_snap = config.burst_style == CameraConfig.BurstStyle.CUT
	_send_spot()


## Da collegare al segnale shot_landed del sistema Tempo: il colpo si abbatte.
## Scatto in avanti e scossa; l'ultimo colpo (coda vuota) li ha più forti.
func on_shot_landed(_slot: int, _technique: TechniqueData, _origin: Vector2, _a: Vector2, _b: Vector2) -> void:
	if _mode != Mode.BURST:
		return
	# Un inseguimento partito da molto lontano non è ancora arrivato: l'ultimo si aspetta.
	var coming: float = _landing
	_landing = 0.0
	var finale: bool = _queue_left == 0
	_punch = config.finale_punch if finale else config.punch
	_just_landed = true
	_shake = config.finale_shake if finale else config.shake
	_shake_left = config.shake_seconds * (2.0 if finale else 1.0)
	if finale:
		_finale_left = config.finale_hold_seconds + coming


## Da collegare al segnale technique_repeated della squadra: l'ultima mossa parte una seconda volta (Overclock),
## e si resta finché non si è vista anche quella.
func on_technique_repeated(_slot: int, technique: TechniqueData, origin: Vector2, a: Vector2, _b: Vector2) -> void:
	if _mode == Mode.BURST and _queue_left == 0:
		_finale_left = maxf(_finale_left, technique.landing_seconds(origin, a))
		_hold_left = config.burst_hold_seconds


## Da collegare al segnale enemies_knocked_down dell'orda: nella raffica più
## nemici a terra, più forte la scossa.
func on_enemies_knocked_down(count: int) -> void:
	if _mode != Mode.BURST or _shake_left <= 0.0:
		return
	_shake = minf(_shake + count * config.shake_per_knockdown, config.shake_max)


## L'inquadratura in cui si trova adesso (per le scene di prova).
func mode() -> Mode:
	return _mode


## Per le prove: l'inclinazione vera, dall'occhio al punto guardato, più di quella della vista
## quando la camera si è alzata sopra una roccia. Chi disegna ascolta tilt_changed.
func eye_tilt() -> float:
	return _eye_tilt


## Da collegare al segnale camera_pulled della sella (prova della brughiera): nella
## vista classica la camera sta così tante volte più lontana (1 = come sempre).
func on_pull_changed(multiplier: float) -> void:
	_pull = multiplier


## Da collegare al segnale camera_widened dell'orda della brughiera: come sopra, e i due si
## sommano. Vicino al Colosso, per vederlo intero.
func on_widened_changed(multiplier: float) -> void:
	_widen = multiplier


## Da collegare al segnale view_opened degli ostacoli della brughiera: nell'aria pulita si
## guarda da più lontano. Si somma agli altri due.
func on_opened_changed(multiplier: float) -> void:
	_opened = multiplier


## Da collegare al segnale camera_led di ZonesVisit (prova della brughiera): c'è qualcosa da guardare più in là,
## quindi la vista classica si abbassa piano fino a tilt gradi e si gira verso way (zero = resta girata com'è).
## Tilt zero = basta, torna com'era. Il mouse la riprende subito.
func on_led(tilt: float, way: Vector2) -> void:
	if free_config == null:
		return
	if tilt <= 0.0:
		_led_tilt = _tilt_before
		_led_turn = INF
		_tilt_before = INF
		return
	if _look_tilt > tilt:
		_tilt_before = _look_tilt
		_led_tilt = tilt
	if way != Vector2.ZERO:
		_led_turn = _look_turn + rad_to_deg(angle_difference(deg_to_rad(_look_turn), -Vector2.UP.angle_to(way)))


func _follow_lead(delta: float) -> void:
	if (_led_tilt == INF and _led_turn == INF) or _mode != Mode.CLASSIC:
		return
	var share: float = 1.0 - exp(-free_config.lead_speed * delta)
	if _led_tilt != INF:
		_look_tilt = lerpf(_look_tilt, _led_tilt, share)
		if absf(_look_tilt - _led_tilt) < SNAP_DEGREES:
			_look_tilt = _led_tilt
			_led_tilt = INF
	if _led_turn != INF:
		_look_turn = lerpf(_look_turn, _led_turn, share)
		if absf(_look_turn - _led_turn) < SNAP_DEGREES:
			_look_turn = _led_turn
			_led_turn = INF
	_emit_ground_view()


## Da collegare al segnale camera_shared del gigante (prova della brughiera): nella vista
## classica la camera guarda a metà strada fra il domatore e point, da view.x di distanza
## inclinata di view.y gradi e view.z più in là verso il fondo dello schermo; il mouse la gira ancora attorno. INF = come sempre.
func on_shared_changed(point: Vector2, view: Vector3) -> void:
	_shared = point
	_shared_view = view


## Da collegare al segnale rush_called del gigante: mentre si mira nel Focus la camera tiene
## dentro anche point (la zampa piantata). INF = solo il mostro, come sempre.
func on_rush_called(point: Vector2, _near: float, _speed: float) -> void:
	_also = point


func _aimed_points(subject: Vector2) -> PackedVector2Array:
	return PackedVector2Array([subject]) if _also == Vector2.INF else PackedVector2Array([subject, _also])


## Da collegare al segnale shaken del gigante: la terra trema.
func on_shaken(amount: float) -> void:
	if amount >= _shake or _shake_left <= 0.0:
		_shake = amount
		_shake_left = config.shake_seconds * 2.0


## Da collegare al segnale framed dell'ingresso nella tana, a ogni fotogramma: guarda look (nel mondo)
## con quell'inclinazione (sotto zero = dal basso), girata, a quella distanza, con quella lente. L'occhio
## resta sopra il terreno.
func on_directed(look: Vector3, tilt: float, turn: float, distance: float, lens: float, roll: float = 0.0) -> void:
	_directed = true
	fov = lens
	_offset = Vector2(look.x, look.z) - _tamer
	_lift = look.y
	_tilt = tilt
	_turn = turn
	_distance = distance
	var eye: Vector3 = look + Basis(Vector3.UP, deg_to_rad(turn)) * CameraConfig.eye_offset_for(tilt, distance)
	eye.y = maxf(eye.y, _scene_floor(eye))
	var seen: Vector3 = look - eye
	_eye_tilt = rad_to_deg(atan2(-seen.y, Vector2(seen.x, seen.z).length()))
	_scene_shaken = Vector3.ZERO
	if _shake_left > 0.0:
		var amount: float = _shake * minf(_shake_left / maxf(config.shake_seconds, 0.001), 1.0) * _shake_share
		_scene_shaken = eye
		eye += Vector3(sin(_shake_time * 61.0), sin(_shake_time * 53.0) * 0.5, cos(_shake_time * 47.0)) * amount * SCENE_SHAKE
		eye.y = maxf(eye.y, _scene_floor(eye))
		_scene_shaken = eye - _scene_shaken
	global_position = eye
	rotation_degrees = Vector3(-_eye_tilt, turn, roll)
	# Gli sprite restano quasi dritti: visti da sotto si coricherebbero all'indietro.
	_sent_tilt = maxf(_eye_tilt, SCENE_SPRITES)
	_sent_turn = turn
	tilt_changed.emit(_sent_tilt)
	turn_changed.emit(turn)


# Sopra cosa sta l'occhio in una scena: il terreno, e nel canyon anche le rocce.
func _scene_floor(eye: Vector3) -> float:
	var at: Vector2 = Vector2(eye.x, eye.z)
	var ground: float = terrain.height_at(at) + SCENE_MARGIN if terrain != null else -INF
	return maxf(ground, map_shape.eye_floor_at(at) + free_config.ground_margin) if _stays_above_rocks() else ground


## La scena è finita: torna alla vista classica da dov'è (at_once = subito), girata come dice turn.
func on_released(turn: float, at_once: bool) -> void:
	_directed = false
	_look_turn = turn
	_turn = turn + rad_to_deg(angle_difference(deg_to_rad(turn), deg_to_rad(_turn)))
	_returning = not at_once
	_snap = at_once
	if at_once:
		fov = config.fov_degrees
	_emit_ground_view()


## Da collegare al segnale shake_share_changed delle Opzioni. Mai più di 1: accanto alle rocce
## il margine della telecamera è misurato sulla scossa intera.
func on_shake_share_changed(share: float) -> void:
	_shake_share = clampf(share, 0.0, 1.0)


# --- Inquadrature -----------------------------------------------------------

# [dove guarda rispetto al domatore, inclinazione, distanza] per il modo attuale.
func _target() -> Array:
	match _mode:
		Mode.FOCUS:
			if _spotlight >= 0 and _spotlight < _monster_positions.size():
				var subject: Vector2 = _monster_positions[_spotlight]
				if _reach > 0.0:
					var pad: float = _reach + config.aim_margin
					var framed: Array = _frame(_aimed_points(subject), pad, config.aim_tilt_degrees, config.focus_distance, config.aim_max_distance)
					return [_held(framed[0] - _tamer), config.aim_tilt_degrees, framed[1]]
				# Il mostro a sinistra, la ruota a destra: si guarda un po' più a destra.
				var width: float = 2.0 * config.focus_distance * tan(deg_to_rad(config.fov_degrees) * 0.5) * _aspect()
				var look: Vector2 = subject + CameraConfig.turn_ground(Vector2.RIGHT, _target_turn()) * width * (0.5 - config.focus_subject_screen_x)
				return [look - _tamer, config.focus_tilt_degrees, config.focus_distance]
		Mode.BURST:
			if _shot_index < _shots.size():
				return _burst_target()
	if _shared != Vector2.INF:
		return [(_shared - _tamer) * 0.5 + CameraConfig.turn_ground(Vector2.UP, _turn) * _shared_view.z, _shared_view.y, _shared_view.x]
	return [Vector2.ZERO, _look_tilt, config.distance]


# La raffica: in carica il primo piano sul mostro, che si avvicina ancora un
# poco; partito il colpo, l'area (subito con CUT, viaggiando con FOLLOW).
func _burst_target() -> Array:
	var push: float = 1.0 if _strike else smoothstep(0.0, 1.0, _phase_time / maxf(config.windup_push_seconds, 0.01))
	var close_distance: float = config.windup_distance * (1.0 - config.windup_push * push)
	# La camera guarda proprio il mostro (un po' dietro i piedi, così al centro
	# dello schermo c'è il corpo): da vicino e da basso, centrare l'area nel
	# terreno visto lo spingerebbe in cima allo schermo.
	var subject: Vector2 = _shot_monster_now() + CameraConfig.turn_ground(Vector2(0.0, -WINDUP_LIFT), _look_turn)
	var close_view: Array = [_held(subject - _tamer), config.windup_tilt_degrees, close_distance]
	var travel: float = _travel_share()
	if travel <= 0.0:
		return close_view
	var wide: Array = _frame(_shot_areas[_shot_index], _shot_pads[_shot_index] + config.burst_margin, config.burst_tilt_degrees, config.focus_distance, config.burst_max_distance)
	var wide_view: Array = [_held(wide[0] - _tamer), config.burst_tilt_degrees, wide[1]]
	if config.burst_style == CameraConfig.BurstStyle.CUT:
		return wide_view
	var share: float = smoothstep(0.0, 1.0, travel)
	return [_held((close_view[0] as Vector2).lerp(wide_view[0], share)), lerpf(close_view[1], wide_view[1], share), lerpf(close_view[2], wide_view[2], share)]


# A che punto è il viaggio dal mostro all'area (0 = primo piano, 1 = arrivata):
# comincia al lancio o, se il colpo cade lontano, _lead secondi prima.
func _travel_share() -> float:
	if _lead > 0.0:
		return 1.0 if _strike else clampf((_phase_time - config.windup_push_seconds) / _lead, 0.0, 1.0)
	return clampf(_phase_time / config.follow_seconds, 0.001, 1.0) if _strike else 0.0


# Dov'è adesso il mostro del colpo inquadrato: in carica la sua posizione di
# questo momento; partito il colpo, quella da cui è partito.
func _shot_monster_now() -> Vector2:
	if _strike:
		return _launch_from
	var slot: int = _techniques.find(_shots[_shot_index])
	if slot >= 0 and slot < _owner_slots.size() and _owner_slots[slot] < _monster_positions.size():
		return _monster_positions[_owner_slots[slot]]
	return _shot_monsters[_shot_index]


# Dice agli altri cosa inquadra adesso la raffica: in carica il mostro, poi
# tutto il colpo.
func _send_spot() -> void:
	if _shot_index >= _shots.size():
		return
	_spot_sent = true
	if _strike:
		shot_framed.emit(_shot_points[_shot_index], _shot_pads[_shot_index])
	else:
		shot_framed.emit(PackedVector2Array([_shot_monster_now()]), WINDUP_PAD)


# Di quanti gradi deve essere girata la camera adesso. Se la gira il giocatore,
# sempre dove guardava lui. Altrimenti: 0 nella vista classica;
# nel Focus verso il lato del mostro scelto; nella raffica attorno al mostro
# durante la carica (un colpo da un lato, il dopo dall'altro), e meno alla fine
# del viaggio verso l'area.
func _target_turn() -> float:
	if not is_nan(_forced_turn):
		return _forced_turn
	if free_config != null:
		return _look_turn
	match _mode:
		Mode.FOCUS:
			if _spotlight >= 0 and _spotlight < _monster_positions.size():
				var side: float = 1.0 if _monster_positions[_spotlight].x >= _tamer.x else -1.0
				return side * config.focus_turn_degrees
		Mode.BURST:
			if _shot_index < _shots.size():
				var full: float = config.burst_turn_degrees * (1.0 if _shot_index % 2 == 0 else -1.0)
				var travel: float = _travel_share()
				if travel <= 0.0:
					var push: float = smoothstep(0.0, 1.0, _phase_time / maxf(config.windup_push_seconds, 0.01))
					return full * lerpf(0.5, 1.0, push)
				var share: float = smoothstep(0.0, 1.0, travel)
				return full * lerpf(1.0, config.burst_turn_keep, share)
	return 0.0


## Solo per le scene di prova: tiene la camera girata di tanti gradi in ogni
## inquadratura (NAN = torna alla regia normale).
func force_turn(degrees: float) -> void:
	_forced_turn = degrees


# La distanza più corta (tra min e max) da cui, con quell'inclinazione, si
# vedono tutti i punti con pad unità di spazio attorno, e dove guardare
# perché stiano al centro: [punto guardato, distanza].
func _frame(points: PackedVector2Array, pad: float, tilt: float, min_distance: float, max_distance: float) -> Array:
	# Si lavora come se la camera non fosse girata: i punti si girano al
	# contrario, e alla fine si rigira il punto guardato.
	var turn: float = _target_turn()
	var turned: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in points:
		turned.append(CameraConfig.turn_ground(p, -turn))
	var low: Vector2 = turned[0]
	var high: Vector2 = turned[0]
	for p: Vector2 in turned:
		low = low.min(p)
		high = high.max(p)
	low -= Vector2.ONE * pad
	high += Vector2.ONE * pad
	var middle_x: float = (low.x + high.x) * 0.5
	var aspect: float = _aspect()
	var dist: float = min_distance
	while true:
		# Il terreno visto è un trapezio: stretto in basso (vicino), largo in alto.
		# Si conta solo lo schermo tra le bande nere.
		var far: Vector2 = config.ground_point_for(Vector2(1.0, config.band_screen_top), aspect, tilt, dist)
		var near: Vector2 = config.ground_point_for(Vector2(1.0, 1.0 - config.band_screen_bottom), aspect, tilt, dist)
		# Il riquadro sta al centro, in profondità, del terreno visto.
		var look_z: float = (low.y + high.y) * 0.5 - (far.y + near.y) * 0.5
		var depth_fits: bool = high.y - low.y <= near.y - far.y
		# Larghezza del terreno visto alla riga più vicina del riquadro.
		var row: float = clampf((high.y - look_z - far.y) / maxf(near.y - far.y, 0.001), 0.0, 1.0)
		var half_width: float = lerpf(far.x, near.x, row)
		var width_fits: bool = (high.x - low.x) * 0.5 <= half_width
		if (depth_fits and width_fits) or dist >= max_distance:
			return [CameraConfig.turn_ground(Vector2(middle_x, look_z), turn), minf(dist, max_distance)]
		dist += FIT_STEP
	return [CameraConfig.turn_ground(Vector2(middle_x, (low.y + high.y) * 0.5), turn), max_distance]


# Cosa inquadrare di un colpo: i punti dove colpisce (coi loro bordi per i coni,
# le linee del ventaglio, i colpi del triangolo) e lo spazio che occupa attorno.
func _frame_shot(index: int, technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2) -> void:
	var points: PackedVector2Array = PackedVector2Array([a])
	var pad: float = technique.radius
	match technique.shape:
		TechniqueData.Shape.CIRCLE:
			points = technique.strike_points(origin, a, technique.radius)
		TechniqueData.Shape.LINE:
			points = technique.line_pieces(a, b, technique.width)
			pad = technique.width * 0.5
		TechniqueData.Shape.CONE:
			var half: float = deg_to_rad(minf(technique.angle_degrees * 0.5, 90.0))
			points = PackedVector2Array([a, b, a + (b - a).rotated(half), a + (b - a).rotated(-half)])
			pad = 0.0
		TechniqueData.Shape.NO_AIM:
			if technique.effect == TechniqueData.Effect.CHAIN:
				# Il lampo corre dal mostro al primo nemico, e di lì salta agli altri.
				points = PackedVector2Array([origin, a])
				pad = technique.chain_range * 0.5
			elif technique.fulfils_omens:
				# Doomlight brucia dovunque: il domatore, la falena e chi hanno attorno.
				points = PackedVector2Array([_tamer, origin])
				pad = config.burst_margin * 2.0
			elif technique.helps_ally():
				points = PackedVector2Array([origin, a])
			elif technique.effect == TechniqueData.Effect.SCATTER and technique.picks in [TechniqueData.Picks.NEAR_CASTER, TechniqueData.Picks.DAZZLED]:
				points = PackedVector2Array([origin])
				pad = technique.radius * 0.6
			elif technique.goes_to_eye():
				points = PackedVector2Array([origin, a])
				pad = 1.5
			elif technique.picks == TechniqueData.Picks.AROUND_PRINTS and technique.effect == TechniqueData.Effect.SCATTER and not technique.prints.is_empty():
				points = PackedVector2Array()
				for mark: PrintMark in technique.prints:
					points.append(mark.middle())
					pad = mark.wide()
			elif technique.effect in [TechniqueData.Effect.HEAL_AND_SCALD, TechniqueData.Effect.WARD, TechniqueData.Effect.SCATTER]:
				points = PackedVector2Array([_tamer])
			elif not technique.strikes_at_launch():
				# Scudi, cure, potenziamenti: il domatore e chi li lancia.
				points = PackedVector2Array([_tamer, origin])
	_shot_areas[index] = points
	_shot_pads[index] = pad
	# Per chi scurisce il resto conta il tratto dal mostro al colpo, senza i bordi.
	_shot_points[index] = (points if technique.shape == TechniqueData.Shape.NO_AIM else PackedVector2Array([a, b])) + PackedVector2Array([origin])
	_shot_monsters[index] = origin


# Mira e raffica non guardano oltre la linea su cui ci si ferma (dove la mappa ne ha una).
# `offset` è rispetto al domatore, e se va già bene torna proprio quello. Vale solo dove la camera
# sta sopra le rocce: una mappa col bordo ma senza il pavimento dell'occhio resta com'era, apposta.
func _held(offset: Vector2) -> Vector2:
	if not _stays_above_rocks():
		return offset
	var at: Vector2 = _tamer + offset
	var inside: Vector2 = map_shape.nearest_inside(at)
	return offset if inside == at else inside - _tamer


func _aspect() -> float:
	var size: Vector2 = get_viewport().get_visible_rect().size
	return size.x / maxf(size.y, 1.0)


func _set_mode(mode: Mode) -> void:
	if mode == _mode:
		return
	if mode != Mode.BURST and _spot_sent:
		_spot_sent = false
		shot_framed.emit(PackedVector2Array(), 0.0)
	_returning = _mode == Mode.BURST and mode == Mode.CLASSIC
	_mode = mode
	view_mode_changed.emit(mode)


# --- Sopra le rocce ---------------------------------------------------------

func _stays_above_rocks() -> bool:
	return map_shape != null and free_config != null and map_shape.has_eye_floor()


# Dove starebbe l'occhio di una vista, se niente lo alzasse.
func _eye_at(offset: Vector2, tilt: float, turn: float, distance: float) -> Vector3:
	var at: Vector2 = _tamer + offset
	return Vector3(at.x, _lift, at.y) + Basis(Vector3.UP, deg_to_rad(turn)) * CameraConfig.eye_offset_for(tilt, distance)


# Di quanto va alzato almeno un occhio che sta lì (0 = va bene dov'è).
func _least_rise(eye: Vector3) -> float:
	return maxf(map_shape.eye_floor_at(Vector2(eye.x, eye.z)) + free_config.ground_margin - eye.y, 0.0)


# La salita va con dolcezza verso quella che serve dove la vista sta andando: comincia prima
# di arrivare sulla roccia e finisce dopo. Il minimo di adesso lo tiene _apply.
func _follow_rise(eye: Vector3, share: float) -> void:
	var wanted: float = _least_rise(eye)
	_rise = lerpf(_rise, wanted, share)
	if absf(_rise - wanted) < SNAP_DISTANCE:
		_rise = wanted


# Lo scatto del colpo non la fa alzare: ne passa solo la parte che non chiede più salita di
# quella che c'è già. Si parte da ferma e si va avanti fino al primo punto che non va.
func _fitting_punch() -> float:
	var fits: float = 0.0
	while fits < _punch:
		var next: float = minf(fits + PUNCH_STEP, _punch)
		if _least_rise(_eye_at(_offset, _tilt, _turn, _distance * (1.0 - next))) > _rise:
			for n: int in PUNCH_HALVINGS:
				var middle: float = (fits + next) * 0.5
				if _least_rise(_eye_at(_offset, _tilt, _turn, _distance * (1.0 - middle))) > _rise:
					next = middle
				else:
					fits = middle
			return fits
		fits = next
	return _punch


# Mentre la vista viaggia quella parte può cambiare di colpo, e lo scatto arriverebbe in ritardo o
# tornerebbe indietro: si prende intera solo quando il colpo si abbatte, poi non ricresce, e se deve
# calare lo fa alla velocità con cui lo scatto si spegne (intanto è la salita a tenere l'occhio fuori
# dalla pietra). Dove niente la limita è sempre _punch.
func _ease_punch(delta: float) -> void:
	if _punch > 0.0:
		_rise = maxf(_rise, _least_rise(_eye_at(_offset, _tilt, _turn, _distance)))
	var fits: float = _fitting_punch()
	if not _just_landed or fits < _fitted_punch:
		fits = minf(move_toward(_fitted_punch, minf(fits, _fitted_punch), delta * config.punch_recovery), _punch)
	_fitted_punch = fits
	_just_landed = false


func _apply() -> void:
	if _directed:
		return
	var look: Vector3 = Vector3(_tamer.x + _offset.x, _lift, _tamer.y + _offset.y)
	# La scossa: un tremolio che si spegne, in due direzioni a velocità diverse.
	if _shake_left > 0.0:
		var fade: float = _shake_left / maxf(config.shake_seconds, 0.001)
		var amount: float = _shake * minf(fade, 1.0) * _shake_share
		look += Vector3(sin(_shake_time * 61.0), 0.0, cos(_shake_time * 47.0)) * amount
	var punch: float = minf(_fitted_punch, _punch) if _stays_above_rocks() else _punch
	global_position = look + Basis(Vector3.UP, deg_to_rad(_turn)) * CameraConfig.eye_offset_for(_tilt, _distance * (1.0 - punch))
	# Sopra le rocce si alza e si inclina di più. L'inclinazione vera parte qui sotto, insieme
	# alla rotazione: chi disegna sprite non deve restare indietro nemmeno di un fotogramma.
	_eye_tilt = _tilt
	if _stays_above_rocks():
		# Il minimo vale per l'occhio senza la scossa: il tremolio resta di lato e usa una parte
		# del margine, mai tutto (lo controlla il forno delle mappe, check_shake).
		_rise = maxf(_rise, _least_rise(_eye_at(_offset, _tilt, _turn, _distance * (1.0 - punch))))
		if _rise > 0.0:
			global_position.y += _rise
			var above: Vector3 = global_position - look
			_eye_tilt = rad_to_deg(atan2(above.y, Vector2(above.x, above.z).length()))
	elif terrain != null and free_config != null:
		global_position.y = maxf(global_position.y, terrain.height_at(Vector2(global_position.x, global_position.z)) + free_config.ground_margin)
	rotation_degrees = Vector3(-_eye_tilt, _turn, 0.0)
	if absf(_eye_tilt - _sent_tilt) >= SNAP_DEGREES * 0.5:
		_sent_tilt = _eye_tilt
		tilt_changed.emit(_eye_tilt)
	if absf(_turn - _sent_turn) >= SNAP_DEGREES * 0.5:
		_sent_turn = _turn
		turn_changed.emit(_turn)


# Il terreno inquadrato nella vista classica, attorno al domatore, con la camera
# girata e inclinata come vuole il giocatore (ma fra i limiti che valgono per le regole:
# verso l'orizzonte si inquadrerebbe mezza mappa).
func _emit_ground_view() -> void:
	var size: Vector2 = get_viewport().get_visible_rect().size
	var aspect: float = size.x / size.y
	_told_turn = _look_turn
	_told_tilt = _look_tilt
	var tilt: float = clampf(_look_tilt, free_config.rules_tilt_min, free_config.rules_tilt_max) if free_config != null else _look_tilt
	var corners: PackedVector2Array = PackedVector2Array()
	for uv: Vector2 in [Vector2.ZERO, Vector2(1.0, 0.0), Vector2.ONE, Vector2(0.0, 1.0)]:
		corners.append(CameraConfig.turn_ground(config.ground_point_for(uv, aspect, tilt, config.distance), _look_turn))
	ground_view_changed.emit(corners)
