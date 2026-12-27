class_name DuelGesture
extends Resource
## Un gesto di una figura del duello: il boss che minaccia, un mostro che salta di
## gioia o si ritrae (docs/PIANO_INTERVENTI.md, passo N5). È una fila di pose nel
## tempo; fra una e l'altra la figura ci arriva piano. Si somma a quello che sta
## facendo e finisce sempre com'era: nessuno cambia posto. I gesti stanno in
## data/config/duel_stage.tres, gruppo "Umori".

enum Voice { NONE, GROWL, STOMP }

## I secondi di ogni posa; la prima è a 0, l'ultima è la fine del gesto.
@export var times: PackedFloat32Array = PackedFloat32Array()
## A ogni posa, in parti dell'altezza della figura: quanto si sporge verso chi
## guarda (meno = si tira indietro) e quanto si stacca da terra.
@export var forward: PackedFloat32Array = PackedFloat32Array()
@export var lift: PackedFloat32Array = PackedFloat32Array()
## Gradi: più = si piega verso chi guarda.
@export var bend: PackedFloat32Array = PackedFloat32Array()
## Quanto si allunga (0,1 = un decimo più alta, e un po' più stretta).
@export var stretch: PackedFloat32Array = PackedFloat32Array()
## Quale movimento fa chi ha lo scheletro (RigData.roles): piega e allungo qui sopra li fanno
## le sue ossa. Vuoto = chi ha le ossa si sposta e basta.
@export var role: String = ""
## Quanto trema, in parti dell'altezza.
@export var tremble: float = 0.0

@export_group("Il momento forte")
## Il secondo in cui la minaccia arriva: chi è nel mirino si ritrae.
@export var beat: float = 0.0
## La scossa della camera e la polvere in quel momento.
@export var quake: float = 0.0
@export var dust: bool = false
## Quanto brillano gli occhi del boss, in volte la luce di sempre.
@export var eyes: float = 1.0
@export var voice: Voice = Voice.NONE


func seconds() -> float:
	return times[times.size() - 1] if not times.is_empty() else 0.0


## La posa al secondo at: x = avanti, y = da terra, z = piega, w = allungo.
func sample(at: float) -> Vector4:
	if times.is_empty() or at >= seconds():
		return Vector4.ZERO
	for k: int in range(1, times.size()):
		if at < times[k]:
			return _pose(k - 1).lerp(_pose(k), smoothstep(times[k - 1], times[k], at))
	return Vector4.ZERO


func _pose(k: int) -> Vector4:
	return Vector4(_at(forward, k), _at(lift, k), _at(bend, k), _at(stretch, k))


func _at(list: PackedFloat32Array, k: int) -> float:
	return list[k] if k < list.size() else 0.0
