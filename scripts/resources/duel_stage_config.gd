class_name DuelStageConfig
extends Resource
## La scena del duello col boss (docs/PIANO_REGIA_DUELLO.md): dove stanno
## domatore, mostri e boss, le inquadrature, la radura e la sua luce.
## I valori veri sono in data/config/duel_stage.tres.
##
## Domatore, punta e boss stanno sulla stessa linea; la camera la guarda
## sempre dallo stesso lato (la squadra a sinistra, il boss a destra).

@export_group("Posti")
@export var boss_at: Vector3 = Vector3(6.4, 0.0, -2.6)
@export var tamer_at: Vector3 = Vector3(-5.4, 0.0, 1.4)
## I posti dei mostri, per quanti sono in campo. Il primo è la punta; gli
## altri stanno a ventaglio attorno al domatore, dove lui non li copre.
@export var places_two: PackedVector3Array = PackedVector3Array()
@export var places_three: PackedVector3Array = PackedVector3Array()
@export var places_four: PackedVector3Array = PackedVector3Array()

@export_group("Domatore")
## La sagoma provvisoria: per il disegno vero si cambiano queste due immagini.
## Le immagini devono guardare a destra, verso il boss.
@export var tamer_idle: Texture2D
@export var tamer_order: Texture2D
@export var tamer_height: float = 2.25

@export_group("Camera")
## Inclinazione verso il basso e rotazione della camera (quella di tutti gli sprite).
@export_range(0.5, 60.0, 0.1, "degrees") var tilt_degrees: float = 4.7
@export_range(-90.0, 90.0, 0.1, "degrees") var turn_degrees: float = -36.9
@export_range(10.0, 90.0, 0.5, "degrees") var fov_degrees: float = 42.0
## Le inquadrature: x, y, z = il punto guardato, w = da quanto lontano.
## Finché c'è la lista delle mosse di oggi (fino al passo G3) sono larghe e
## basse, così le figure le stanno sopra.
@export var wide_shot: Vector4 = Vector4(-0.8, 0.9, -0.8, 14.5)
@export var choice_shot: Vector4 = Vector4(-0.8, 0.9, -0.8, 14.5)
@export var strike_shot: Vector4 = Vector4(-0.8, 0.9, -0.8, 14.5)
@export var close_shot: Vector4 = Vector4(-0.8, 0.9, -0.8, 14.5)
@export var defense_shot: Vector4 = Vector4(-0.8, 0.9, -0.8, 14.5)

@export_group("Radura")
## Il seme delle posizioni: stesso seme, stessa radura.
@export var scenery_seed: int = 11
@export var trees: int = 0
@export var tufts: int = 0
@export var stones: int = 0
## Il pulviscolo che galleggia.
@export var motes: int = 0
## Dal centro del campo: fin dove non cresce niente di alto, e il cerchio delle pietre.
@export var field_radius: float = 9.0
@export var stone_circle: Vector2 = Vector2(9.6, 7.2)
@export var trees_from: float = 12.5
@export var trees_to: float = 27.0
## Fin dove arriva il terreno corrotto attorno al boss.
@export var corruption_reach: float = 3.4

@export_group("Luce")
## Da che parte sta la luna, vista dal campo.
@export var moon_direction: Vector3 = Vector3(0.745, 0.175, -0.63)
## Di quanto si allungano le ombre a terra (x, z) per ogni unità di altezza.
@export var shadow_reach: Vector2 = Vector2(-0.75, 0.5)
@export var shadow_color: Color = Color(0.01, 0.0, 0.04, 0.62)
## Quanto la luce di scoppi e fulmini accende terreno, piante e figure.
@export var light_gain: float = 0.7


## I posti a terra per una squadra di count mostri (1 usa i posti da 2).
func places(count: int) -> PackedVector3Array:
	if count <= 2:
		return places_two
	return places_three if count == 3 else places_four


## La punta: il posto davanti al domatore, sulla linea col boss.
func front() -> Vector3:
	return places_three[0] if not places_three.is_empty() else tamer_at + line() * 5.0


## La direzione dal domatore al boss, lunga 1.
func line() -> Vector3:
	return (boss_at - tamer_at).normalized()


## Il centro del campo, a metà fra domatore e boss.
func middle() -> Vector3:
	return (boss_at + tamer_at) * 0.5


## Com'è girata la camera: anche la direzione di tutti gli sprite.
func view_basis() -> Basis:
	return CameraConfig.sprite_basis(tilt_degrees, turn_degrees)


## Dove sta la camera per un'inquadratura.
func eye_for(shot: Vector4) -> Vector3:
	return Vector3(shot.x, shot.y, shot.z) + view_basis().z * shot.w
