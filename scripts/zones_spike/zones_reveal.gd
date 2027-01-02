class_name ZonesReveal
extends Node
## Quello che si sa del boss (docs/PIANO_BOSS_SORTEGGIO.md, sezione 4): ogni roccaforte
## liberata lo svela un po', e le ultime lo indeboliscono. Quello che si è scoperto non si
## dimentica, nemmeno se una roccaforte ricade. Lo mostrano la mappa grande e la conferma
## della tana.

signal sight_changed(sight: Sight)
## Una roccaforte ha svelato qualcosa: la frase da leggere.
signal revealed(line: String)
## Quanti colpi di Squilibrio avrà già preso quando si rialza nel duello.
signal notches_changed(count: int)

@export var config: ZonesConfig
@export var chart: TypeChart

## Finché non si sa chi c'è si vede una macchia, la stessa per ogni boss: una sagoma lo direbbe subito.
const UNKNOWN: Texture2D = preload("res://art/boss/unknown.png")
## Quante roccaforti ci vogliono per sapere queste cose.
const FOR_ELEMENT: int = 1
const FOR_NAME: int = 2
const FOR_ATTACKS: int = 3
## Cosa svela la prossima.
const NEXT: PackedStringArray = ["il suo primo elemento", "chi è e a cosa è debole", "la sua regola e i suoi attacchi"]


## Quello che se ne sa adesso: vuoto dove non si sa.
class Sight:
	var display_name: String = "???"
	## Il suo nome in mezzo a una frase.
	var name_inside: String = ""
	## Il suo ritratto, o la macchia nera finché non si sa chi è (Davide, 2026-12-26: "Lui resta un mistero").
	var portrait: Texture2D
	var is_shadow: bool = false
	var elements: Array[TypeData] = []
	var weak_to: Array[TypeData] = []
	var attacks: PackedStringArray = PackedStringArray()
	var special: String = ""
	## Il nome e la frase della sua regola nel duello ("" = non si sa, o non ne ha).
	var rule: String = ""
	var rule_text: String = ""
	var notches: int = 0
	## Cosa svela la prossima roccaforte ("" = niente più).
	var next: String = ""

	func element_names() -> String:
		return ZonesReveal.listed(elements.map(func(one: TypeData) -> String: return one.display_name))

	func weak_names() -> String:
		return ZonesReveal.listed(weak_to.map(func(one: TypeData) -> String: return one.display_name))


var _portrait: Texture2D
var _freed: int = 0
# Il massimo di roccaforti libere insieme, e se la tana è già aperta (F7).
var _most: int = 0
# Quanto se ne sa (0-3): una cosa per roccaforte, o per segreto detto dal viandante.
var _known: int = 0
var _open: bool = false
# I colpi di Squilibrio guadagnati quando si è fatto vivo.
var _seen_notches: int = 0


func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn
	_portrait = config.boss.body.portrait
	sight_changed.emit(sight())


func on_stronghold_freed(_index: int) -> void:
	_freed += 1
	if _freed <= _most:
		return
	_most = _freed
	var learns: bool = _known < FOR_ATTACKS
	_known = mini(_known + 1, FOR_ATTACKS)
	var now: Sight = sight()
	sight_changed.emit(now)
	notches_changed.emit(now.notches)
	if learns:
		revealed.emit(_line(now))
	elif notches_for(_most) > notches_for(_most - 1):
		revealed.emit("%s avrà %s" % [now.display_name, _shaken_text(now.notches)])


func on_stronghold_retaken(_index: int, _size: int) -> void:
	_freed -= 1


## Il viandante dice un segreto: chi è e a cosa è debole; se lo si sa già, la sua regola e i suoi attacchi.
func on_secret_wanted() -> void:
	if _known >= FOR_ATTACKS:
		return
	_known = FOR_NAME if _known < FOR_NAME else FOR_ATTACKS
	sight_changed.emit(sight())
	revealed.emit(_line(sight()))


## Si è fatto vivo nella brughiera e si è riusciti a guardarlo: si sa chi è, e il duello comincia già scosso.
## Se lo si sapeva già, di più.
func on_visit_won() -> void:
	var known: bool = _known >= FOR_NAME
	_seen_notches = config.visit_notches.y if known else config.visit_notches.x
	_known = maxi(_known, FOR_NAME)
	var now: Sight = sight()
	sight_changed.emit(now)
	notches_changed.emit(now.notches)
	revealed.emit("%s avrà %s" % [now.display_name, _shaken_text(now.notches)] if known else _line(now))


## Davanti alla tana aperta si vede chi è, anche se ci si è arrivati per provare.
func on_lair_opened() -> void:
	_open = true
	sight_changed.emit(sight())


func sight() -> Sight:
	var known: int = maxi(_known, FOR_NAME if _open else 0)
	var boss: BossData = config.boss
	var found: Sight = Sight.new()
	found.portrait = UNKNOWN
	found.is_shadow = true
	if known >= FOR_ELEMENT:
		found.elements.append(boss.types[0])
	if known >= FOR_NAME:
		found.display_name = boss.title()
		found.name_inside = boss.title_inside()
		found.portrait = _portrait
		found.is_shadow = false
		found.elements = boss.types
		found.weak_to = chart.elements().filter(func(one: TypeData) -> bool: return chart.hits_weakness(one, boss.types))
	if known >= FOR_ATTACKS:
		for attack: BossAttackData in boss.attack_list():
			var hits: int = attack.hit_delays.size()
			found.attacks.append(attack.display_name if hits <= 1 else "%s (%d colpi)" % [attack.display_name, hits])
		found.special = boss.special.display_name if boss.special != null else ""
		if boss.rule != null:
			found.rule = boss.rule.display_name
			found.rule_text = boss.rule.text
	found.notches = notches_for(_most) + _seen_notches
	if _most < config.strongholds.size():
		if known < NEXT.size():
			found.next = NEXT[known]
		elif notches_for(_most + 1) > notches_for(_most):
			found.next = _shaken_text(notches_for(_most + 1) + _seen_notches)
	return found


## I colpi di Squilibrio già presi con tante roccaforti libere.
func notches_for(freed: int) -> int:
	return maxi(freed - config.boss_shaken_after, 0)


static func listed(names: Array) -> String:
	if names.is_empty():
		return ""
	return str(names[0]) if names.size() == 1 else "%s e %s" % [", ".join(names.slice(0, -1)), names[-1]]


func _line(now: Sight) -> String:
	match _known:
		FOR_ELEMENT:
			return "Chi c'è nella tana? Un suo elemento è %s" % now.elements[0].display_name
		FOR_NAME:
			return "Nella tana c'è %s: %s, debole %s" % [now.name_inside, now.element_names(), listed(now.weak_to.map(func(one: TypeData) -> String: return one.to_name()))]
		FOR_ATTACKS:
			if now.rule.is_empty():
				return "Non ha regole speciali. Ora conosci i suoi attacchi (M per la mappa)"
			return "La sua regola: \"%s\". Ora conosci anche i suoi attacchi (M per la mappa)" % now.rule
	return ""


static func _shaken_text(count: int) -> String:
	return "già preso un colpo di Squilibrio" if count == 1 else "già preso %d colpi di Squilibrio" % count
