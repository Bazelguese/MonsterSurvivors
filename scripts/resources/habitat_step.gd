class_name HabitatStep
extends Resource
## Un pezzo della giornata di chi vive in un habitat: dove va, quanto ci mette, cosa fa. Vale per tutte le
## creature di quel tipo.

enum Does { STAY, EAT, WALK, HOP, FLY, SWIM }

@export var does: Does = Does.STAY
## Dove finisce. Con la quota a zero sta sul terreno.
@export var to: Vector3 = Vector3.ZERO
@export var seconds: float = 1.0
@export var looks_right: bool = false
## Da ferma: il movimento delle ossa (RigData.roles).
@export var role: String = "stand"
## Quanto si alza saltando o volando.
@export var height: float = 0.0
