class_name DuelShot
extends Resource
## Un'inquadratura del duello col boss (docs/PIANO_REGIA_DUELLO.md, sezione 3):
## cosa guarda la camera, da quanto lontano e con che angolo. Stanno in
## data/config/duel_stage.tres.

@export var look_at: Vector3 = Vector3.ZERO
@export var distance: float = 13.0
## Quanto guarda in giù (meno di zero = in su) e quanto è girata.
@export_range(-20.0, 60.0, 0.1, "degrees") var tilt: float = 4.7
@export_range(-90.0, 90.0, 0.1, "degrees") var turn: float = -36.9
@export_range(10.0, 90.0, 0.5, "degrees") var fov: float = 42.0
## Quanto pende l'orizzonte.
@export_range(-20.0, 20.0, 0.1, "degrees") var roll: float = 0.0

## L'inquadratura dei dati da cui viene questa (null = è lei quella dei dati).
var source: DuelShot


## La stessa inquadratura portata da un posto a terra a un altro: gira attorno a
## chi ci sta, così lui e target restano dove si vedevano. near sotto 1: più
## vicina, per chi è piccolo.
func carried(from: Vector3, to: Vector3, target: Vector3, near: float = 1.0) -> DuelShot:
	var before: Vector3 = target - from
	var after: Vector3 = target - to
	var angle: float = wrapf(atan2(after.x, after.z) - atan2(before.x, before.z), -PI, PI)
	var shot: DuelShot = duplicate() as DuelShot
	shot.look_at = to + (look_at - from).rotated(Vector3.UP, angle) * near
	shot.turn += rad_to_deg(angle)
	shot.distance *= near
	shot.source = origin()
	return shot


## L'inquadratura dei dati, spostata o no.
func origin() -> DuelShot:
	return source if source != null else self


## Com'è girata la camera, senza la pendenza.
func view() -> Basis:
	return CameraConfig.sprite_basis(tilt, turn)


## Dove sta la camera.
func eye() -> Vector3:
	return look_at + view().z * distance


## L'inquadratura a metà strada fra from e to (share da 0 a 1).
static func between(from: DuelShot, to: DuelShot, share: float) -> DuelShot:
	var shot: DuelShot = DuelShot.new()
	shot.look_at = from.look_at.lerp(to.look_at, share)
	shot.distance = lerpf(from.distance, to.distance, share)
	shot.tilt = lerpf(from.tilt, to.tilt, share)
	shot.turn = lerpf(from.turn, to.turn, share)
	shot.fov = lerpf(from.fov, to.fov, share)
	shot.roll = lerpf(from.roll, to.roll, share)
	return shot
