class_name ChoirMove
extends Resource
## Un movimento del Coro: le pose nel tempo e quello che succede in mezzo. Li scrive tools/choir_moves.py.

## Le mani mollano e le maschere cadono; tornano ai loro posti, di schiena; in cima al collo si apre il cappuccio del
## volto grande; le braccia cadono come quelle di un burattino; le braccia si tirano la maschera dentro la stoffa.
enum Event { DROP, GATHER, ASSEMBLE, LIMP, SLIDE }

@export var id: StringName
@export var seconds: float = 1.0
## Finito, resta com'è (gli agguati, a terra) o passa a quest'altro (vuoto = a riposo).
@export var holds: bool = false
@export var next: StringName
## Quando arrivano i colpi.
@export var hits: PackedFloat32Array = PackedFloat32Array()
@export var event_at: PackedFloat32Array = PackedFloat32Array()
@export var events: PackedInt32Array = PackedInt32Array()
## Di quanti secondi la cima arriva dopo la base.
@export var lag: float = 0.0
@export var keys: Array[ChoirPose] = []
