class_name AttackInfo
extends RefCounted
## Tutto quello che serve a sapere di un colpo per applicarlo ai nemici.
## Lo prepara il combattimento e lo riceve l'orda insieme all'area colpita.

## Danno prima di debolezze e altri moltiplicatori.
var damage: float = 0.0
## Tipo del colpo: decide chi è debole.
var attack_type: TypeData
## Se può mandare a terra chi è debole. Vero per le tecniche, falso per gli
## attacchi base.
var can_knock_down: bool = false
## Moltiplicatore del danno sui nemici già a terra (Eruzione: 2).
var downed_multiplier: float = 1.0
## Quanto Focus in più dà ogni knockdown di questo colpo (tratto della Salamandra: 2).
var knockdown_focus_multiplier: float = 1.0
## Di quante unità respinge i nemici colpiti, lontano dall'origine dell'area
## (0 = non respinge).
var knockback: float = 0.0


func _init(p_damage: float = 0.0, p_attack_type: TypeData = null, p_can_knock_down: bool = false) -> void:
	damage = p_damage
	attack_type = p_attack_type
	can_knock_down = p_can_knock_down


## Una copia con un altro danno: serve agli effetti che colpiscono a scatti.
func with_damage(new_damage: float) -> AttackInfo:
	var copy: AttackInfo = AttackInfo.new(new_damage, attack_type, can_knock_down)
	copy.downed_multiplier = downed_multiplier
	copy.knockdown_focus_multiplier = knockdown_focus_multiplier
	copy.knockback = knockback
	return copy
