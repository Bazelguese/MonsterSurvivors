class_name ZonesGiantView
extends Node3D
## Il gigante, da vedere (docs/PIANO_TANA.md): quando la partita è sorteggiata crea il corpo in 3D del
## boss che è uscito (ZonesGiantBody) e gli passa quello che dice ZonesGiant. Solo disegno.

## Nell'ingresso una mano si è piantata a terra (o cala il colpo, 1).
signal planted(strength: float)
## Dove sono i suoi occhi (per la telecamera della scena).
signal eyes_moved(at: Vector3)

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
	visible = phase >= ZonesGiant.Phase.DOZING and phase != ZonesGiant.Phase.RISING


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


func on_eyes_lit(lit: float) -> void:
	_body.light_eyes(lit)


func on_slammed(at: Vector2, seconds: float, hand: String) -> void:
	_body.slam(at, seconds, hand)


func on_tinted(tint: Color) -> void:
	_body.model().paint(&"tint", tint)


## Il suo corpo (per le prove).
func body() -> ZonesGiantBody:
	return _body


## Dov'è adesso, nel mondo, la mano che colpisce (per le prove).
func strikes_at() -> Vector3:
	return _body.strikes_at()
