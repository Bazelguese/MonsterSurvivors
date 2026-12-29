class_name ZonesGiantView
extends Node3D
## Il gigante, da vedere (docs/PIANO_TANA.md): quando la partita è sorteggiata crea il corpo in 3D del
## boss che è uscito (ZonesGiantBody) e gli passa quello che dice ZonesGiant. Solo disegno.

## Nell'ingresso una mano si è piantata a terra (o cala il colpo, 1).
signal planted(strength: float)
## Dove sono i suoi occhi (per la telecamera della scena).
signal eyes_moved(at: Vector3)
## E la mano con cui colpisce (per lo sguardo del domatore).
signal hand_moved(at: Vector3)
## Le sue voci (BossModel), per il sistema dei suoni.
signal voiced(sound: SoundData, pitch: float, quieter: float, from: float)
signal voice_held(sound: SoundData, level: float)

## Che posto occupa adesso (CardScene): lo dice quando si comincia a girare.
signal boxed(from: StringName, boxes: Array[Transform3D])

@export var config: ZonesConfig
@export var terrain: TerrainData

var _body: ZonesGiantBody


func _ready() -> void:
	visible = false


func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn
	_body = ZonesGiantBody.new()
	add_child(_body)
	_body.dress(config.boss.body, config, terrain)
	_body.planted.connect(planted.emit)
	_body.eyes_moved.connect(eyes_moved.emit)
	_body.hand_moved.connect(hand_moved.emit)
	_body.model().sound_wanted.connect(voiced.emit)
	_body.model().sound_held.connect(voice_held.emit)


## Da collegare al segnale held_changed di CardScene: finché dura il gioco è fermo, e lui non si sposta.
func on_scene_held(active: bool) -> void:
	if active:
		var boxes: Array[Transform3D] = []
		boxed.emit(name, _body.model().solids() if visible else boxes)


## Da collegare al segnale grass_parted di CardScene.
func on_grass_parted(at: Vector2, _way: Vector2, radius: float, amount: float) -> void:
	if _body != null:
		_body.part_for(at, radius, amount)


func on_sim_speed_changed(sim_speed: float) -> void:
	if _body != null:
		_body.on_sim_speed_changed(sim_speed)


func on_tamer_position_changed(at: Vector3) -> void:
	if _body != null:
		_body.on_tamer_position_changed(at)


## Da ZonesGiant, subito prima di on_phase_changed.
func on_phase_timed(phase: ZonesGiant.Phase, seconds: float) -> void:
	_body.on_phase_timed(phase, seconds)


func on_phase_changed(phase: ZonesGiant.Phase) -> void:
	# Nell'ingresso compare quando lo dice la scena.
	visible = phase >= ZonesGiant.Phase.DOZING


func on_blow_chosen(blow: ZonesGiant.Blow, from: Vector2, to: Vector2, _again: bool) -> void:
	_body.on_blow_chosen(blow, from, to)


func on_enraged() -> void:
	_body.on_enraged()


func on_paw_struck(_at: Vector2, _notches: int, _weak: bool) -> void:
	_body.on_paw_struck()


## Da ZonesGiant: dove sta in questo momento.
func on_posed(_phase: ZonesGiant.Phase, _share: float, at: Vector2, _paw: Vector2) -> void:
	_body.on_posed(at)


## Da ZonesEntrance: compare, sta lì girato verso way e fa quel movimento da from secondi.
func on_acted(movement: StringName, from: float, at: Vector2, way: Vector2) -> void:
	visible = true
	_body.act(movement, from, at, way)


## Verso dove farà il prossimo movimento, e se i suoi occhi sono quelli di una faccia sola.
func on_led(reach: Vector2, one: bool) -> void:
	_body.lead(reach, one)


## Fra un attimo lo si guarda negli occhi, da lì.
func on_met(eye: Vector3) -> void:
	_body.meet(eye)


## Falso = si guarda coi suoi occhi: il corpo si muove ma non si vede.
func on_boss_seen(seen: bool) -> void:
	if _body != null:
		_body.model().visible = seen


func on_eyes_lit(lit: float) -> void:
	_body.light_eyes(lit)


func on_slammed(at: Vector2, seconds: float, hand: String, gone: float) -> void:
	_body.slam(at, seconds, hand, gone)


## Un mostro gli ha preso la mano mentre calava: finisce qui.
func on_parried(at: Vector2) -> void:
	_body.turn_aside(at)


func on_tinted(tint: Color) -> void:
	_body.model().paint(&"tint", Color(tint, 1.0))
	_body.model().paint(&"eye_boost", _body.model().config.eye_boost * tint.a)


## Il suo corpo (per le prove).
func body() -> ZonesGiantBody:
	return _body


## Dov'è adesso, nel mondo, la mano che colpisce (per le prove).
func strikes_at() -> Vector3:
	return _body.strikes_at()
