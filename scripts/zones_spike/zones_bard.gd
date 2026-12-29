class_name ZonesBard
extends Node3D
## La Bardatura nella partita (docs/superpowers/specs/2026-12-28-bardatura-design.md): la bestia che compare sotto il
## domatore quando sale in sella. Le regole restano in ZonesRide; qui c'è solo cosa si vede. Il mostro è lo spirito: chi
## porta il domatore entra nei finimenti (la Squadra non lo disegna più) e la bestia prende il segno del suo elemento;
## quando esce a fare una mossa restano i finimenti vuoti, che corrono lo stesso.
## La sella passa di qui: quella del mostro disegnato (seat_changed di ZonesRide) si ferma, e al domatore arriva quella
## della bestia. Senza model_scene, o spenta con F12 (debug), si cavalca il disegno come prima.
## La trasformazione: prima si monta l'armatura, vuota (BardPieces.build, mentre si sale): gli passa sotto, lo raccoglie e
## si alza sulle zampe. Solo quando la testiera è scattata il mostro ci si lancia dentro (steed_changed: il tuffo lo fa la
## Squadra), e la luce corre dal petto alla coda (fill). Scendendo è il contrario: la luce si ritira, il mostro balza fuori,
## l'armatura si ripiega dalla testa agli zoccoli posando il domatore, e i pezzi cadono. Se il mostro va a terra, o con la
## carica d'ingresso, si sfascia tutta insieme. Durante le scene, e a partita finita, niente di tutto questo: non c'è più.
## Quando lei non c'è il domatore ha in mano la lanterna (TamerLantern): scendendo qualche piastra gli vola in mano e si
## chiude attorno alla fiamma del mostro che lo portava; salendo si apre e quelle piastre tornano bestia.

## Il dorso del mostro disegnato, quando si cavalca quello; side = 0: a piedi.
signal seat_changed(seat: Transform3D, side: float)
## Il dorso della bestia, a che punto è il galoppo di chi la cavalca (-1 = ferma), e quanto è grande lui.
signal ridden(seat: Transform3D, beat: float, size: float)
## Non è più lei a portarlo.
signal alighted
## Il mostro che lo porta è uscito e sta ancora lì: la bestia si dissolve, e il domatore si vede in piedi di fianco (di
## quanto si sposta: è solo da vedere).
signal stood_aside(aside: Vector2)
## Lei c'è, o non c'è più: chi la porta ci entra, o ne esce.
signal steed_changed(here: bool)
## Uno zoccolo batte lì: la polvere.
signal hoof_fell(at: Vector2)
## Se si cavalca lei: allora chi porta il domatore corre a farsi cavalcare.
signal steed_ready(ready: bool)
signal sound_wanted(sound: SoundData)
## Dov'è la fiamma della lanterna (durante una scena).
signal lantern_moved(at: Vector3)
## La luce ai piedi del domatore prende questo colore, tanto così (0 = la sua).
signal light_tinted(color: Color, share: float)

@export var model_scene: PackedScene
@export var terrain: TerrainData
@export_group("Suoni")
## Il mostro che si tuffa dentro, l'armatura che si monta, i pezzi che cadono, uno zoccolo di ferro.
@export var melt_sound: SoundData
@export var close_sound: SoundData
@export var fall_sound: SoundData
@export var hoof_sound: SoundData
## La lanterna che si chiude e si accende.
@export var lantern_sound: SoundData

## A che punto del giro batte ogni zoccolo, al trotto e al galoppo (step in tools/bard_moves.py).
const TROT_FALLS: PackedFloat32Array = [0.0, 0.5]
const LOPE_FALLS: PackedFloat32Array = [0.0, 0.1, 0.37, 0.49]
## Quanti mucchi di ferro possono stare insieme a terra (chi sale e scende in fretta).
const PILES: int = 3
## Le faville del ferro che scatta.
const SNAP: PackedColorArray = [Color(1.0, 0.72, 0.34), Color(1.0, 0.88, 0.62)]
## Colpita di continuo, trasale una volta ogni tanto (secondi di gioco).
const HIT_REST: float = 0.6
## Dove sta il domatore accanto al suo mostro, visto dallo schermo: a sinistra (a destra c'è la lista) e un po' dietro.
const ASIDE: Vector2 = Vector2(-1.05, -0.45)

var _bard: BardModel
var _on: bool = true
var _monster: int = -1
# Durante la scena dell'evoluzione il domatore è a piedi, anche se la sella è ancora sua.
var _seated: bool = false
# In sella; e se la bestia si vede (anche mentre si monta salendo, e mentre si smonta scendendo).
var _here: bool = false
var _up: bool = false
var _aside: bool = false
var _turn: float = 0.0
var _tamer: Vector2 = Vector2.ZERO
var _way: Vector2 = Vector2.UP
var _squad: Array[MonsterData] = []
var _stages: PackedInt32Array = PackedInt32Array()
var _sim_speed: float = 1.0
var _hit_rest: float = 0.0
var _beat: float = -1.0
var _piles: Array[BardPieces] = []
# I pezzi che si stanno montando (null = nessuno), quelli che si stanno smontando, da quanto e da che altezza, e il
# colpetto della testiera che scatta.
var _iron: BardPieces
var _undoing: BardPieces
var _undone: float = 0.0
var _low_from: float = 0.0
var _dip: float = 0.0
# Chi portava è andato a terra: si sfascia di colpo.
var _broken: bool = false
var _sparks: BardSparks
var _lantern: TamerLantern
# Il mucchio da cui le stanno arrivando le piastre (null = nessuno), di che colore è la fiamma, chi c'era dentro, e da
# quanto è accesa.
var _folding: BardPieces
var _flame: Color = Color.WHITE
var _light_of_flame: PackedColorArray = PackedColorArray()
var _tinted: float = 0.0
var _carrier: int = -1
# Chi c'era dentro la bestia per ultimo.
var _worn: int = -1
var _lit_for: float = INF
var _velocity: Vector2 = Vector2.ZERO
# Dove li lancia la carica d'ingresso (zero = cadono).
var _throw: Vector2 = Vector2.ZERO
var _staged: bool = false
var _over: bool = false


func _ready() -> void:
	# Dopo la bestia, che è figlia sua: così la sella è quella della posa di questo fotogramma.
	process_priority = 1
	if model_scene == null:
		return
	_bard = model_scene.instantiate() as BardModel
	add_child(_bard)
	_bard.set_terrain(terrain)
	_bard.wear(_bard.config.neutral, 0)
	_lantern = TamerLantern.new()
	add_child(_lantern)
	_lantern.setup(_bard.iron(), terrain)
	_light_flame(_bard.config.neutral)
	for n: int in PILES:
		var pile: BardPieces = BardPieces.new()
		add_child(pile)
		pile.setup(_bard, _bard.iron(), terrain, _lantern.config)
		pile.closed.connect(_on_closed)
		pile.snapped.connect(_on_snapped)
		pile.plate_arrived.connect(_on_plate_arrived.bind(pile))
		_piles.append(pile)
	_sparks = BardSparks.new()
	add_child(_sparks)
	_put_away()
	steed_ready.emit.call_deferred(true)


func _process(delta: float) -> void:
	if _bard != null and Input.is_action_just_pressed(&"debug_saddle"):
		_on = not _on
		steed_ready.emit(_on)
		_settle()
	if _bard == null:
		return
	var step: float = delta * _sim_speed
	if _up:
		_bard.global_position = TerrainData.ground(terrain, _tamer)
		_raise_or_lower(step)
	for pile: BardPieces in [_iron, _undoing]:
		if pile != null:
			pile.follow(TerrainData.ground(terrain, _tamer))
	for pile: BardPieces in _piles:
		pile.lantern_at = _lantern.heart()
		pile.advance(step)
	_shine(step)
	_sparks.advance(step)
	if not _up:
		return
	_hit_rest = maxf(_hit_rest - step, 0.0)
	if _aside:
		return
	if _carries():
		_tell_seat()
	if _here:
		_hear_hooves()


# Gli zoccoli battono quando nel movimento toccano terra; la polvere una volta sì e una no.
func _hear_hooves() -> void:
	var beat: float = _bard.motion().beat()
	if beat >= 0.0 and _beat >= 0.0 and beat != _beat:
		var falls: PackedFloat32Array = LOPE_FALLS if _bard.motion().is_loping() else TROT_FALLS
		for k: int in falls.size():
			if (_beat < falls[k] and falls[k] <= beat) or (beat < _beat and (falls[k] <= beat or falls[k] > _beat)):
				sound_wanted.emit(hoof_sound)
				if k % 2 == 0:
					hoof_fell.emit(_tamer)
	_beat = beat


# --- Collegamenti ---

func on_mounted_changed(monster: int) -> void:
	_monster = monster
	_seated = monster >= 0
	_settle()


## Dalla sella: dove sta il dorso del mostro disegnato. Con la bestia conta solo se ci si sta sopra o no.
func on_seat_changed(seat: Transform3D, side: float) -> void:
	_seated = side != 0.0 and _monster >= 0
	_settle()
	if not _up:
		seat_changed.emit(seat, side)


func on_turn_changed(turn_degrees: float) -> void:
	_turn = turn_degrees


## Dalla sella: comincia a salire su un mostro (o -1: non sta più salendo). Cambiando in corsa il ferro resta addosso.
func on_climb_changed(monster: int, seconds: float) -> void:
	if _bard == null or not _on or _staged or _over:
		return
	if monster >= 0:
		# Se è già in piedi sotto di lui (ha solo cambiato idea su chi) non si rimonta.
		if not _here and not _stands():
			_raise(seconds * _bard.config.build_share)
	elif _stands() and not _here:
		# Ci ha ripensato: ricade.
		_take_down()


## Dalla sella: entra in terra nemica con la carica, e il ferro vola avanti con lei.
func on_charged(way: Vector2) -> void:
	_throw = way


## Dalla Squadra: il mostro è luce, e corre dentro la bestia o ne esce.
func on_steed_lit(monster: int, from: Vector2, to: Vector2) -> void:
	if _bard == null or _staged or _over or monster >= _squad.size() or _squad[monster] == null:
		return
	var up: Vector3 = Vector3.UP * 0.8
	_sparks.run(TerrainData.ground(terrain, from) + up, TerrainData.ground(terrain, to) + up, _bard.config.spark_count, _bard.config.sign_of(_squad[monster].primary_type).light, _bard.config.spark_seconds)


## Comincia o finisce una scena (la tana, l'evoluzione): lì non cade niente, la bestia non c'è più e basta.
func on_staged_changed(active: bool) -> void:
	_staged = active
	if active:
		_sweep()


func on_run_ended(_survived: bool, _elapsed: float) -> void:
	_over = true
	_sweep()


## Dal domatore: dov'è la mano che tiene la lanterna. Il tempo è il suo, scene comprese.
func on_hand_moved(hand: Vector3, body: Vector3, facing: float, step: float) -> void:
	if _lantern != null and _lantern.visible:
		_lantern.carry(hand, body, facing, step)
		if _staged:
			lantern_moved.emit(_lantern.heart())


## Chi è caduto non ha più luce da dare: se la fiamma era sua resta la brace. Arriva prima che la sella lo sappia.
func on_monster_knocked_out(monster: int) -> void:
	_broken = _here and monster == _monster
	if _lantern != null and monster == _carrier:
		_carrier = -1
		_light_flame(_bard.config.neutral)


func on_momentum_changed(share: float) -> void:
	if _bard != null:
		_bard.on_momentum_changed(share)


func on_tamer_position_changed(at: Vector3) -> void:
	_tamer = Vector2(at.x, at.z)


func on_tamer_walked(velocity: Vector2) -> void:
	_velocity = velocity
	if velocity.length() > 0.1:
		_way = velocity
	if _up:
		_bard.on_moved(velocity)


## Dalla Squadra: chi la riempie adesso (-1 = nessuno: finimenti vuoti). in_the_way = il mostro è fuori ma sta
## dove sta lei (il Focus su di lui, o una mossa lanciata da fermo): si vede lui, e il domatore gli sta accanto.
func on_steed_entered(monster: int, in_the_way: bool) -> void:
	if not _here:
		return
	_aside = in_the_way
	_bard.fade(1.0 if in_the_way else 0.0)
	if monster >= 0:
		_enter()
	elif _bard.has_spirit and not in_the_way:
		_bard.drain()
	if _aside:
		stood_aside.emit(CameraConfig.turn_ground(ASIDE, _turn))


# La creatura si è tuffata nel petto: prende il suo segno, e la luce corre.
func _enter() -> void:
	if _bard.has_spirit and _worn == _monster and not _bard.is_draining():
		return  # nel Focus lo si era solo guardato
	_wear()
	_bard.carry(true, true)
	_bard.fill()
	_bard.flare()
	_dip = _bard.config.settle_dip
	_sparks.burst(_bard.global_position + Vector3.UP * 0.6, _bard.config.spark_count, _bard.sign.light)
	sound_wanted.emit(melt_sound)


func on_monster_damaged(monster: int, _amount: float, _matchup: int) -> void:
	if _here and monster == _monster and _hit_rest <= 0.0:
		_hit_rest = HIT_REST
		_bard.on_hit()


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed
	if _bard != null:
		_bard.on_sim_speed_changed(sim_speed)


func on_techniques_ready(_techniques: Array[TechniqueData], owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	for k: int in owner_slots.size():
		if _squad.size() <= owner_slots[k]:
			_squad.resize(owner_slots[k] + 1)
		_squad[owner_slots[k]] = owners[k]


func on_monster_stages_changed(stages: PackedInt32Array) -> void:
	_stages = stages
	if _worn == _monster:
		_wear()


# --- Per le prove ---

func bard() -> BardModel:
	return _bard


func is_here() -> bool:
	return _here


## I mucchi di ferro in giro: quanti sono in quello stato.
func piles_in(state: BardPieces.State) -> int:
	return _piles.filter(func(pile: BardPieces) -> bool: return pile.state == state).size()


func lantern() -> TamerLantern:
	return _lantern


func sparks() -> BardSparks:
	return _sparks


# --- Compare e scompare ---

func _settle() -> void:
	var now: bool = _bard != null and _on and _seated and _monster >= 0
	if now == _here:
		return
	_here = now
	_aside = false
	if not now:
		steed_changed.emit(false)
		_take_down()
		return
	_beat = -1.0
	if not _stands():
		# Senza la salita (la grande carica, chi subentra).
		_raise(_bard.config.build_quick)
	elif _iron == null:
		# Era già tutta montata e aspettava: si entra subito.
		steed_changed.emit(true)
	_tell_seat()


# C'è, montata o quasi, e non si sta smontando.
func _stands() -> bool:
	return _up and _undoing == null


# L'armatura si monta attorno a lui, vuota.
func _raise(seconds: float) -> void:
	if _undoing != null:
		_undoing.fall(_push_of(_velocity), 0)
		_undoing = null
	_iron = _free_pile()
	_iron.global_position = TerrainData.ground(terrain, _tamer)
	_iron.lantern_at = _lantern.heart()
	_bard.global_position = _iron.global_position
	if not _up:
		_bard.face_now(_way)
	_bard.carry(false, true, true)
	_bard.fade(0.0, true)
	_bard.pose(BardMotion.HOLLOW)
	_bard.move_again()
	_bard.on_moved(_velocity)
	_bard.visible = true
	_bard.process_mode = Node.PROCESS_MODE_INHERIT
	_bard.dress(false)
	_bard.sink(_bard.config.low)
	_up = true
	_dip = 0.0
	_iron.build(seconds, _lantern.plates() if _lantern.is_shut() else 0)
	_drop_lantern()
	sound_wanted.emit(close_sound)


# Le zampe si aprono e lei si alza; o si ripiegano, e lo posa.
func _raise_or_lower(step: float) -> void:
	var how: BardModelConfig = _bard.config
	_dip = maxf(_dip - how.settle_dip * step / 0.14, 0.0)
	if _undoing != null:
		_undone += step
		var down: float = clampf(_undone / how.undo_seconds, 0.0, 1.0)
		_bard.sink(lerpf(_low_from, how.low, down * down * (3.0 - 2.0 * down)))
		if down >= 1.0:
			_put_away()
		return
	if _iron != null:
		var up: float = clampf((_iron.share() - how.pick_up) / (1.0 - how.pick_up), 0.0, 1.0)
		# Spinge, passa di poco e si assesta.
		_bard.sink(how.low * (1.0 - up * up * (3.0 - 2.0 * up)) - 0.09 * sin(PI * up) * up)
		return
	_bard.sink(sin(PI * _dip / how.settle_dip) * how.settle_dip)


# La sella è già sotto di lui.
func _carries() -> bool:
	return _here or _undoing != null or _iron != null and _iron.share() >= _bard.config.pick_up


# Non c'è più, e il domatore è a terra.
func _put_away() -> void:
	var was: bool = _up
	_up = false
	_undoing = null
	_bard.visible = false
	_bard.process_mode = Node.PROCESS_MODE_DISABLED
	if was:
		alighted.emit()
		if not _seated:
			seat_changed.emit(Transform3D.IDENTITY, 0.0)


# È tutta montata: adesso ci si può lanciare dentro.
func _on_closed() -> void:
	_iron = null
	_bard.dress(true)
	_dip = _bard.config.settle_dip
	if _here:
		steed_changed.emit(true)


# Un pezzo scatta: due faville di ferro.
func _on_snapped(at: Vector3) -> void:
	_sparks.snap(at, SNAP)


func _burst() -> void:
	_sparks.burst(_bard.global_position, _bard.config.spark_count, _bard.sign.light)


# Si smonta dalla testa agli zoccoli, posandolo; o si sfascia di colpo (il mostro a terra, la carica che la lancia avanti).
func _take_down() -> void:
	var thrown: bool = _throw != Vector2.ZERO
	var push: Vector3 = _push_of(_throw.normalized() * _bard.config.throw_speed / 0.75 if thrown else _velocity)
	var at_once: bool = thrown or _broken
	_throw = Vector2.ZERO
	_broken = false
	var pile: BardPieces = _iron
	_iron = null
	if _bard.has_spirit and _worn >= 0:
		# La fiamma è di chi c'era dentro; se non era ancora entrato nessuno resta quella di prima.
		_carrier = _worn
		_light_flame(_bard.sign)
	if _staged or _over or not _on:
		if pile != null:
			pile.stop()
		_bard.dress(true)
		_lantern.whole()
		_put_away()
		return
	if pile == null:
		pile = _free_pile()
		pile.global_position = _bard.global_position
	pile.fall(push, _lantern.plates(), 0.0 if at_once else _bard.config.undo_seconds)
	_bard.dress(false)
	_lantern.empty()
	_folding = pile
	_lit_for = 0.0
	sound_wanted.emit(fall_sound)
	if at_once:
		_put_away()
		return
	if _bard.has_spirit:
		_bard.drain()
	_undoing = pile
	_undone = 0.0
	_low_from = _bard.depth()


func _push_of(speed: Vector2) -> Vector3:
	return Vector3(speed.x, 0.0, speed.y) * 0.75


# Un mucchio fermo, o quello caduto da più tempo.
func _free_pile() -> BardPieces:
	for pile: BardPieces in _piles:
		if pile.state == BardPieces.State.IDLE:
			return pile
	var oldest: BardPieces = _piles[0]
	for pile: BardPieces in _piles:
		if pile.age() > oldest.age():
			oldest = pile
	oldest.stop()
	if oldest == _undoing:
		_put_away()
	if oldest == _folding:
		_folding = null
		_lantern.whole()
	return oldest


# Una piastra è arrivata in mano: con l'ultima la fiamma si accende.
func _on_plate_arrived(plate: int, pile: BardPieces) -> void:
	if pile != _folding:
		return
	_lantern.lock(plate)
	if _lantern.is_shut():
		_folding = null
		_sparks.burst(_lantern.heart() + Vector3.DOWN * 0.3, 10, _light_of_flame)
		sound_wanted.emit(lantern_sound)


func _drop_lantern() -> void:
	if _folding != null:
		_folding.let_go()
		_folding = null
	_lantern.put_out()
	_lit_for = INF


func _light_flame(sign: BardSignData) -> void:
	_lantern.wear(sign)
	_light_of_flame = sign.light
	_flame = sign.light[3]
	if sign == _bard.config.neutral:
		_lit_for = INF


# Appena sceso la luce ai piedi ha il colore della fiamma, poi torna la sua.
func _shine(step: float) -> void:
	_lit_for += step
	var how: LanternConfig = _lantern.config
	var share: float = how.tint * clampf(1.0 - (_lit_for - how.tint_seconds) / how.tint_fade, 0.0, 1.0) if _lantern.is_shut() else 0.0
	if share != _tinted:
		_tinted = share
		light_tinted.emit(_flame, share)


# Via tutto subito: pezzi e scintille.
func _sweep() -> void:
	if _bard == null:
		return
	for pile: BardPieces in _piles:
		pile.stop()
	var building: bool = _iron != null
	_iron = null
	_folding = null
	_throw = Vector2.ZERO
	_bard.dress(true)
	_sparks.clear()
	if not _here:
		if _up:
			_put_away()
		_lantern.whole()
	elif building:
		_bard.sink(0.0)
		steed_changed.emit(true)


func _wear() -> void:
	if _bard == null or _monster < 0 or _monster >= _squad.size() or _squad[_monster] == null:
		return
	_worn = _monster
	_bard.wear(_bard.config.sign_of(_squad[_monster].primary_type), _stages[_monster] if _monster < _stages.size() else 0)


func _tell_seat() -> void:
	var seat: Transform3D = _bard.seat()
	# Lei si alza da terra, lui no: finché la sella è bassa resta coi piedi dov'erano.
	seat.origin.y = maxf(seat.origin.y, _bard.config.surge_hips)
	ridden.emit(seat, _bard.rider_beat(), _bard.config.rider_size)
