class_name EvolutionTiming
extends Resource
## I tempi e le inquadrature della scena dell'evoluzione verso uno stadio (docs/superpowers/specs/
## 2026-12-28-scena-evoluzione-design.md). Tutto in secondi veri: il gioco è fermo.

## I momenti della scena, nell'ordine in cui passano.
enum Phase { DESCEND, GLOW, CHANGE, BLOOM, SHOWN, NAMED }

## La telecamera scende vicino al mostro.
@export var descend: float = 0.6
## La luce sale dal prato e lo riempie.
@export var glow: float = 0.9
## È solo luce: la sagoma di prima e quella nuova si danno il cambio, crescendo.
@export var change: float = 1.3
## La luce si apre.
@export var bloom: float = 0.5
## Il corpo nuovo esce ed esulta.
@export var shown: float = 1.0
## Il nome.
@export var named: float = 0.8
## In quali secondi del cambio la sagoma passa dall'una all'altra: sempre più fitti, e in numero dispari
## (l'ultima è quella nuova). A ognuno una nota.
@export var beats: PackedFloat32Array = PackedFloat32Array()

@export_group("Telecamera")
## Quanta parte dello schermo, in altezza, prende il mostro nuovo: alla fine della discesa, alla fine del
## cambio, quando la luce si è aperta, alla fine.
@export var shares: Vector4 = Vector4(0.6, 0.72, 0.5, 0.56)
## L'inclinazione (gradi) in quegli stessi momenti.
@export var tilts: Vector4 = Vector4(17.0, 12.0, 8.0, 9.0)
## Di quanti gradi gli gira attorno, da quando la luce si apre alla fine.
@export var drift: float = 7.0
## Quanto trema la telecamera quando la luce si apre.
@export var shake: float = 0.2


## Quanto dura ogni momento, nell'ordine di Phase.
func lengths() -> PackedFloat32Array:
	return PackedFloat32Array([descend, glow, change, bloom, shown, named])


func total() -> float:
	return descend + glow + change + bloom + shown + named


## Quando comincia un momento.
func begins(phase: Phase) -> float:
	var sum: float = 0.0
	var all: PackedFloat32Array = lengths()
	for k: int in phase:
		sum += all[k]
	return sum
