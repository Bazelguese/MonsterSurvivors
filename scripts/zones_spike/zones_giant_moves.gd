class_name ZonesGiantMoves
extends RefCounted
## Il gigante che va lui sul bersaglio (BossLairData): dove sta il corpo, che forma ha e
## quanto si china, in ogni momento del colpo. Solo conti: lo disegna ZonesGiantView.

## Le parti dell'avviso: fin qui parte, fin qui sta via, poi (DROP_FROM) cala.
const LEAVES: Dictionary[BossLairData.Way, float] = {BossLairData.Way.BURROW: 0.5, BossLairData.Way.PLUNGE: 0.5, BossLairData.Way.LEAP: 0.55}
const COMES: float = 0.64
## Quanto sale, in parti della sua altezza: chi piomba, e chi salta.
const PLUNGE_HEIGHT: float = 0.38
const LEAP_HEIGHT: float = 0.38
const CROUCH: Vector2 = Vector2(1.1, 0.8)
## Quanto affonda la parte piantata, in unità.
const BITES: float = 0.2

var form: BossLairData
var size: float = 1.0
## La posa: i piedi, la forma, di quanti gradi si china (positivo = verso destra).
var feet: Vector3 = Vector3.ZERO
var shape: Vector2 = Vector2.ONE
var lean: float = 0.0
# Da dove è partito questo pezzo del colpo.
var _from: Vector3 = Vector3.ZERO


func _init(lair: BossLairData, giant_size: float) -> void:
	form = lair
	size = giant_size


## Comincia una fase nuova: si riparte da dov'è.
func begin() -> void:
	_from = feet


## Sta fermo al suo posto (con la forma data).
func rest(home: Vector3, new_shape: Vector2, new_lean: float, lifted: float = 1.0) -> void:
	feet = home + Vector3.UP * form.hover * lifted
	shape = new_shape
	lean = new_lean


## L'avviso: share da 0 a 1. start è dove il colpo tocca terra la prima volta, now dove sta
## adesso (per un colpo sul posto sono uguali), drop da quando cala.
func warn(share: float, drop: float, start: Vector3, now: Vector3, side: float, upright: Basis) -> void:
	var leaves: float = LEAVES[form.way]
	var over: Vector3 = start - upright.x * (side * form.touch.x * size)
	if share >= drop:
		var down: float = pow((share - drop) / (1.0 - drop), 2.0)
		_plant(now, down, side, upright)
		match form.way:
			BossLairData.Way.PLUNGE:
				feet += Vector3.UP * size * PLUNGE_HEIGHT * (1.0 - down)
			BossLairData.Way.BURROW:
				feet = over.lerp(feet, down)
			BossLairData.Way.LEAP:
				feet += Vector3.UP * size * LEAP_HEIGHT * (1.0 - down)
		return
	shape = Vector2.ONE
	lean = 0.0
	var gone: float = clampf(share / leaves, 0.0, 1.0)
	var back: float = clampf((share - leaves) / (drop - leaves), 0.0, 1.0)
	match form.way:
		BossLairData.Way.BURROW:
			var up: float = clampf((share - COMES) / (drop - COMES), 0.0, 1.0)
			if share < COMES:
				feet = _from + Vector3.DOWN * size * 1.05 * gone * gone
				feet += upright.x * sin(share * 90.0) * 0.12
			else:
				feet = over + Vector3.DOWN * size * 1.05 * (1.0 - ease(up, 0.4))
		BossLairData.Way.PLUNGE:
			var top: Vector3 = over + Vector3.UP * size * PLUNGE_HEIGHT
			var above: Vector3 = _from + Vector3.UP * size * PLUNGE_HEIGHT * 0.7
			feet = _from.lerp(above, ease(gone, 0.5)).lerp(top, smoothstep(0.0, 1.0, back))
			lean = -side * 16.0 * sin(PI * (gone + back) * 0.5)
		BossLairData.Way.LEAP:
			feet = _from.lerp(over, back) + Vector3.UP * size * LEAP_HEIGHT * ease(back, 0.5)
			shape = Vector2.ONE.lerp(CROUCH, ease(gone, 0.5) * (1.0 - minf(back * 3.0, 1.0)))
			lean = -side * 8.0 * back


## Piantato: tira per liberarsi (pulls da -1 a 1).
func stuck(at: Vector3, pulls: float, side: float, upright: Basis) -> void:
	_plant(at, 1.0, side, upright)
	lean += side * 2.0 * pulls
	feet += upright.x * pulls * 0.12


## Torna al suo posto.
func back_home(share: float, home: Vector3) -> void:
	var there: Vector3 = home + Vector3.UP * form.hover
	var eased: float = smoothstep(0.0, 1.0, share)
	lean = lerpf(lean, 0.0, eased)
	shape = shape.lerp(Vector2.ONE, eased)
	if form.way == BossLairData.Way.BURROW:
		if share < 0.5:
			feet = _from.lerp(_from + Vector3.DOWN * size, ease(share * 2.0, 2.0))
		else:
			feet = there + Vector3.DOWN * size * 1.05 * (1.0 - ease(share * 2.0 - 1.0, 0.4))
			lean = 0.0
		return
	feet = _from.lerp(there, eased) + Vector3.UP * sin(PI * share) * size * 0.22


## Cade dove si trova.
func fall(ground: Vector3, fallen: float, new_shape: Vector2, new_lean: float) -> void:
	feet = _from.lerp(ground, fallen)
	shape = new_shape
	lean = new_lean


# Con la parte che colpisce proprio sul punto: how va da 0 (dritto) a 1 (chinato e piantato).
func _plant(at: Vector3, how: float, side: float, upright: Basis) -> void:
	lean = side * form.lean * how
	shape = Vector2(1.0 + 0.03 * how, 1.0 - 0.06 * how)
	var tipped: Basis = upright * Basis(Vector3.BACK, -deg_to_rad(lean))
	feet = at - tipped * Vector3(side * form.touch.x * shape.x, form.touch.y * shape.y, 0.0) * size + Vector3.DOWN * BITES * how
