class_name EvolutionTiming
extends Resource
## I tempi e le inquadrature della scena dell'evoluzione verso uno stadio (docs/superpowers/specs/
## 2026-12-28-scena-evoluzione-design.md). Tutto in secondi veri: il gioco è fermo.

## I momenti della scena, nell'ordine in cui passano.
enum Phase { DESCEND, SHUT, HUSH, BREAK, SHOWN, NAMED }

## La telecamera scende vicino al mostro.
@export var descend: float = 0.6
## L'elemento lo chiude.
@export var shut: float = 1.0
## Tutto fermo.
@export var hush: float = 0.4
## L'involucro si rompe.
@export var breaks: float = 0.4
## Il corpo nuovo esce ed esulta.
@export var shown: float = 1.0
## Il nome.
@export var named: float = 0.8
## In quali secondi del silenzio l'involucro batte (vuoto = mai).
@export var beats: PackedFloat32Array = PackedFloat32Array()

@export_group("Telecamera")
## Quanta parte dello schermo, in altezza, prende il mostro nuovo (l'involucro è grande come lui):
## alla fine della discesa, alla fine del silenzio, quando si è rotto, alla fine.
@export var shares: Vector4 = Vector4(0.6, 0.72, 0.5, 0.56)
## L'inclinazione (gradi) in quegli stessi momenti.
@export var tilts: Vector4 = Vector4(17.0, 12.0, 8.0, 9.0)
## Di quanti gradi gli gira attorno, da quando si è rotto alla fine.
@export var drift: float = 7.0
## Quanto trema la telecamera quando si rompe.
@export var shake: float = 0.2


## Quanto dura ogni momento, nell'ordine di Phase.
func lengths() -> PackedFloat32Array:
	return PackedFloat32Array([descend, shut, hush, breaks, shown, named])


func total() -> float:
	return descend + shut + hush + breaks + shown + named


## Quando comincia un momento.
func begins(phase: Phase) -> float:
	var sum: float = 0.0
	var all: PackedFloat32Array = lengths()
	for k: int in phase:
		sum += all[k]
	return sum
