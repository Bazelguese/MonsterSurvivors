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
@export var corruption: CorruptionConfig

## Quante roccaforti ci vogliono per sapere queste cose.
const FOR_ELEMENT: int = 1
const FOR_NAME: int = 2
const FOR_ATTACKS: int = 3
## Cosa svela la prossima.
const NEXT: PackedStringArray = ["il suo primo elemento", "chi è e a cosa è debole", "la sua regola e i suoi attacchi"]
const PORTRAIT_SIDE: int = 256


## Quello che se ne sa adesso: vuoto dove non si sa.
class Sight:
	var display_name: String = "???"
	## Il suo nome in mezzo a una frase.
	var name_inside: String = ""
	## Finché non si sa chi è, chi ha un corpo in 3D si vede come sagoma nera (Davide, 2026-12-26:
	## "Lui resta un mistero"); gli altri non si vedono.
	var portrait: Texture2D
	var is_shadow: bool = false
	## Il ritratto è di un corpo in 3D, scuro.
	var has_body: bool = false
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
var _shadow: Texture2D
var _freed: int = 0
# Il massimo di roccaforti libere insieme, e se la tana è già aperta (F7).
var _most: int = 0
var _open: bool = false


func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn
	var body: BossBodyData = config.boss.shown_body()
	_portrait = body.portrait if body != null else corruption.picture(config.boss.monster.sprite_at(config.boss.stage - 1), PORTRAIT_SIDE)
	_shadow = body.silhouette() if body != null else null
	sight_changed.emit(sight())


func on_stronghold_freed(_index: int) -> void:
	_freed += 1
	if _freed <= _most:
		return
	_most = _freed
	var now: Sight = sight()
	sight_changed.emit(now)
	notches_changed.emit(now.notches)
	revealed.emit(_line(now))


func on_stronghold_retaken(_index: int, _size: int) -> void:
	_freed -= 1


## Davanti alla tana aperta si vede chi è, anche se ci si è arrivati per provare.
func on_lair_opened() -> void:
	_open = true
	sight_changed.emit(sight())


func sight() -> Sight:
	var known: int = maxi(_most, FOR_NAME if _open else 0)
	var boss: BossData = config.boss
	var found: Sight = Sight.new()
	found.portrait = _shadow
	found.is_shadow = _shadow != null
	found.has_body = _shadow != null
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
	found.notches = notches_for(_most)
	if known < config.strongholds.size():
		found.next = NEXT[known] if known < NEXT.size() else _shaken_text(notches_for(known + 1))
	return found


## I colpi di Squilibrio già presi con tante roccaforti libere.
func notches_for(freed: int) -> int:
	return maxi(freed - config.boss_shaken_after, 0)


static func listed(names: Array) -> String:
	if names.is_empty():
		return ""
	return str(names[0]) if names.size() == 1 else "%s e %s" % [", ".join(names.slice(0, -1)), names[-1]]


func _line(now: Sight) -> String:
	match _most:
		FOR_ELEMENT:
			return "Chi c'è nella tana? Un suo elemento è %s" % now.elements[0].display_name
		FOR_NAME:
			return "Nella tana c'è %s: %s, debole %s" % [now.name_inside, now.element_names(), listed(now.weak_to.map(func(one: TypeData) -> String: return one.to_name()))]
		FOR_ATTACKS:
			if now.rule.is_empty():
				return "Non ha regole speciali. Ora conosci i suoi attacchi (M per la mappa)"
			return "La sua regola: \"%s\". Ora conosci anche i suoi attacchi (M per la mappa)" % now.rule
	return "%s avrà %s" % [now.display_name, _shaken_text(now.notches)]


static func _shaken_text(count: int) -> String:
	return "già preso un colpo di Squilibrio" if count == 1 else "già preso %d colpi di Squilibrio" % count
