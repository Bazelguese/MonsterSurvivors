class_name SandLine
extends RefCounted
## Una riga di A Line in the Sand (TechniqueData.Effect.SAND_LINE), da a a b. La tiene il combattimento; l'orda guarda chi
## la passa.

var a: Vector2 = Vector2.ZERO
var b: Vector2 = Vector2.ZERO
var left: float = 0.0
var total: float = 1.0
## Cosa lascia a chi la passa: solo gli stati.
var blow: AttackInfo
## Da che lato sta chi le è vicino (lo tiene l'orda).
var sides: Dictionary[int, float] = {}
