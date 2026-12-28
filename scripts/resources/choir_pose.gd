class_name ChoirPose
extends Resource
## Il Coro in un istante di un movimento (ChoirMove): dove passa il collo e cosa fanno le maschere. Le scrive
## tools/choir_moves.py: si cambiano lì.

## Da dove si contano i punti del collo: dal corpo; lungo la strada fra lui e il bersaglio (z = a che parte
## della strada, 1 = dal bersaglio); dal bersaglio (z = dietro di lui).
enum Frame { BODY, WAY, TARGET }
## Come ci si arriva: piano all'inizio e alla fine, partendo piano, arrivando piano, sempre uguale.
enum Pace { SMOOTH, IN, OUT, EVEN }
## L'ordine dei numeri in numbers().
enum { INWARD, TURNED, LATE_TURNED, MOUTH_TOP, MOUTH_NECK, MOUTH_COILS, LATE_MOUTH, EYES, LIT, BULGE_AT, BULGE, ALIVE, EMPTY, PRESS, FACE_SIDE, FACE_UP, FACE_WAY, PITCH, AIMED, GAPE, RAISED, FILLED, UNREST, GRIP, COUNT }

@export var at: float = 0.0
@export var pace: Pace = Pace.SMOOTH
## Per dove passa il collo, da dove esce dalle spire alla cima, e da dove si conta ogni punto. Vuoto = a riposo.
@export var neck: PackedVector3Array = PackedVector3Array()
@export var frames: PackedInt32Array = PackedInt32Array()
## Le maschere stanno dalla parte del bersaglio (1) invece che da quella di chi guarda (0).
@export var inward: float = 0.0
## Quanto sono di schiena: tutte, e quella in ritardo.
@export var turned: float = 0.0
@export var late_turned: float = 0.0
## Quanto cantano quelle in cima, quelle sul collo, quelle sulle spire; e quella in ritardo, in più.
@export var mouths: Vector3 = Vector3.ZERO
@export var late_mouth: float = 0.0
## Quanto brillano gli occhi (1 = come sempre), e quante, una dopo l'altra, li hanno accesi del tutto (0-1).
@export var eyes: float = 1.0
@export var lit: float = 0.0
## Un gonfiore nella stoffa: a che parte della strada, e quanto.
@export var bulge: Vector2 = Vector2(0.8, 0.0)
## Quanto ondeggia e respira (0 = immobile).
@export var alive: float = 1.0
## Quanto la stoffa è vuota e per terra.
@export var empty: float = 0.0
## Quanto le maschere si stringono alla stoffa.
@export var press: float = 0.0
## Il volto grande: di lato, in alto, a che parte della strada verso il bersaglio; quanto si china (gradi);
## quanto è girato verso il bersaglio invece che verso chi guarda; quanto è caduta la mandibola; quanto è alzato
## da terra; e che volto ha (ChoirModel.Look; -1 = quello che ha a riposo): cambia appena si va verso questa posa.
@export var face: Vector3 = Vector3.ZERO
@export var pitch: float = 0.0
@export var aimed: float = 0.0
@export var gape: float = 0.0
@export var raised: float = 1.0
## Metà vita: quante facce sono già affiorate dal buio (0-1), quanto sono agitate, e quanto le mani si aggrappano
## all'orlo del cappuccio da dentro.
@export var filled: float = 1.0
@export var unrest: float = 0.0
@export var grip: float = 0.0
@export var look: int = -1


func numbers() -> PackedFloat32Array:
	return PackedFloat32Array([inward, turned, late_turned, mouths.x, mouths.y, mouths.z, late_mouth, eyes, lit, bulge.x, bulge.y, alive, empty, press, face.x, face.y, face.z, pitch, aimed, gape, raised, filled, unrest, grip])


## Quanta strada ha fatto a una parte u (0-1) del suo tempo.
func eased(u: float) -> float:
	match pace:
		Pace.IN:
			return u * u
		Pace.OUT:
			return 1.0 - (1.0 - u) * (1.0 - u)
		Pace.EVEN:
			return u
	return smoothstep(0.0, 1.0, u)
