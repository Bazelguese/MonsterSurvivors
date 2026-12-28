class_name ZonesBard
extends Node3D
## La Bardatura nella partita (docs/superpowers/specs/2026-12-28-bardatura-design.md): la bestia che compare sotto il
## domatore quando sale in sella. Le regole restano in ZonesRide; qui c'è solo cosa si vede. Il mostro è lo spirito: chi
## porta il domatore entra nei finimenti (la Squadra non lo disegna più) e la bestia prende il segno del suo elemento;
## quando esce a fare una mossa restano i finimenti vuoti, che corrono lo stesso.
## La sella passa di qui: quella del mostro disegnato (seat_changed di ZonesRide) si ferma, e al domatore arriva quella
## della bestia. Senza model_scene, o spenta con F5 (debug), si cavalca il disegno come prima.
## La trasformazione (passo BD4): mentre il mostro corre dal domatore i pezzi di ferro si alzano da terra (BardPieces);
## saliti, la bestia esce dal terreno e lo solleva, e i pezzi le si chiudono addosso, la testiera per ultima. Scendendo il
## ferro cade e rimbalza, e la luce corre dove il mostro si ricompone (BardSparks). Durante le scene, e a partita finita,
## niente di tutto questo: non c'è più e basta.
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
## Il mostro che si scioglie, il ferro che si chiude, i pezzi che cadono, uno zoccolo di ferro.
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
## Colpita di continuo, trasale una volta ogni tanto (secondi di gioco).
const HIT_REST: float = 0.6
## Dove sta il domatore accanto al suo mostro, visto dallo schermo: a sinistra (a destra c'è la lista) e un po' dietro.
const ASIDE: Vector2 = Vector2(-1.05, -0.45)

var _bard: BardModel
var _on: bool = true
var _monster: int = -1
# Durante la scena dell'evoluzione il domatore è a piedi, anche se la sella è ancora sua.
var _seated: bool = false
var _here: bool = false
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
# I pezzi che si stanno alzando o chiudendo (null = nessuno).
var _iron: BardPieces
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
	if _here:
		_bard.global_position = TerrainData.ground(terrain, _tamer)
	if _iron != null:
		_iron.global_position = TerrainData.ground(terrain, _tamer)
	for pile: BardPieces in _piles:
		pile.lantern_at = _lantern.heart()
		pile.advance(step)
	_shine(step)
	_sparks.advance(step)
	if not _here:
		return
	_hit_rest = maxf(_hit_rest - step, 0.0)
	if _aside:
		return
	_tell_seat()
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
	if not _here:
		seat_changed.emit(seat, side)


func on_turn_changed(turn_degrees: float) -> void:
	_turn = turn_degrees


## Dalla sella: comincia a salire su un mostro (o -1: non sta più salendo). Cambiando in corsa il ferro resta addosso.
func on_climb_changed(monster: int, seconds: float) -> void:
	if _bard == null or not _on or _staged or _over:
		return
	if monster >= 0:
		sound_wanted.emit(melt_sound)
		if not _here and _iron == null:
			_iron = _free_pile()
			_iron.global_position = TerrainData.ground(terrain, _tamer)
			_iron.lantern_at = _lantern.heart()
			_iron.rise(seconds, _lantern.plates() if _lantern.is_shut() else 0)
			# La lanterna si apre, e la fiamma che c'era lo raggiunge.
			_sparks.run(_lantern.heart(), TerrainData.ground(terrain, _tamer) + Vector3.UP * 0.5, 12, _light_of_flame, seconds)
			_drop_lantern()
	elif _iron != null and not _here:
		# Ci ha ripensato: ricade.
		_let_fall()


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


## Chi è caduto non ha più luce da dare: se la fiamma era sua resta la brace.
func on_monster_knocked_out(monster: int) -> void:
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
	if _here:
		_bard.on_moved(velocity)


## Dalla Squadra: chi la riempie adesso (-1 = nessuno: finimenti vuoti). in_the_way = il mostro è fuori ma sta
## dove sta lei (il Focus su di lui, o una mossa lanciata da fermo): si vede lui, e il domatore gli sta accanto.
func on_steed_entered(monster: int, in_the_way: bool) -> void:
	if not _here:
		return
	_bard.carry(monster >= 0 or in_the_way, true)
	_bard.fade(1.0 if in_the_way else 0.0)
	_aside = in_the_way
	if _aside:
		stood_aside.emit(CameraConfig.turn_ground(ASIDE, _turn))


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
	if now:
		var was: BardSignData = _bard.sign
		_wear()
		if _here and was != _bard.sign:
			# In corsa cambia chi c'è dentro: la luce cambia colore.
			_bard.flare()
			_burst()
			sound_wanted.emit(close_sound)
	if now == _here:
		return
	_here = now
	_aside = false
	if not now:
		_let_fall()
		_put_away()
		alighted.emit()
		steed_changed.emit(false)
		if not _seated:
			seat_changed.emit(Transform3D.IDENTITY, 0.0)
		return
	_bard.global_position = TerrainData.ground(terrain, _tamer)
	_bard.face_now(_way)
	_bard.carry(true, true, true)
	_bard.fade(0.0, true)
	_bard.pose(BardMotion.STAND)
	_bard.move_again()
	_bard.visible = true
	_bard.process_mode = Node.PROCESS_MODE_INHERIT
	_beat = -1.0
	steed_changed.emit(true)
	_build()
	_tell_seat()


func _put_away() -> void:
	_bard.visible = false
	_bard.process_mode = Node.PROCESS_MODE_DISABLED


# La bestia sale da sotto terra e il ferro le si chiude addosso.
func _build() -> void:
	if _iron == null:
		# Senza la salita (la grande carica, chi subentra): i pezzi sono già lì attorno.
		_iron = _free_pile()
		_iron.global_position = _bard.global_position
		_iron.rise(0.0)
	_drop_lantern()
	_bard.dress(false)
	_bard.surge()
	_iron.close(_bard.config.close_seconds)
	_burst()
	sound_wanted.emit(close_sound)


func _on_closed() -> void:
	_iron = null
	_bard.dress(true)


func _burst() -> void:
	_sparks.burst(_bard.global_position, _bard.config.spark_count, _bard.sign.light)


# Il ferro cade da dov'è, o vola avanti con la carica.
func _let_fall() -> void:
	var push: Vector2 = _velocity * 0.75 if _throw == Vector2.ZERO else _throw.normalized() * _bard.config.throw_speed
	_throw = Vector2.ZERO
	var pile: BardPieces = _iron
	_iron = null
	_bard.dress(true)
	if pile == null or pile.state == BardPieces.State.CLOSE:
		# Se no non era ancora salito: resta la fiamma di prima.
		_carrier = _worn
		_light_flame(_bard.sign)
	if _staged or _over or not _on:
		if pile != null:
			pile.stop()
		_lantern.whole()
		return
	if pile == null:
		pile = _free_pile()
		pile.global_position = _bard.global_position
	pile.fall(Vector3(push.x, 0.0, push.y), _lantern.plates())
	_lantern.empty()
	_folding = pile
	_lit_for = 0.0
	sound_wanted.emit(fall_sound)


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
	_iron = null
	_folding = null
	_throw = Vector2.ZERO
	_bard.dress(true)
	_sparks.clear()
	if not _here:
		_lantern.whole()


func _wear() -> void:
	if _bard == null or _monster < 0 or _monster >= _squad.size() or _squad[_monster] == null:
		return
	_worn = _monster
	_bard.wear(_bard.config.sign_of(_squad[_monster].primary_type), _stages[_monster] if _monster < _stages.size() else 0)


func _tell_seat() -> void:
	var seat: Transform3D = _bard.seat()
	if _bard.is_surging():
		# Lei sale da sotto terra, lui no: aspetta la sella coi piedi dov'erano.
		seat.origin.y = maxf(seat.origin.y, _bard.config.surge_hips)
	ridden.emit(seat, _bard.rider_beat(), _bard.config.rider_size)
