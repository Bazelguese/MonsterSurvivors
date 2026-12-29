class_name FruitTally
extends RefCounted
## I frutti dell'attacco base nelle partite automatiche (test_autoplay, test_duel_balance): legge l'opzione
## --fruits=furetto_mascherato:doppianana+uvalanga*,medusa_ciclope:fichiodi (nome del file del mostro e dei
## frutti, * = maturo; senza due punti valgono per tutti) e, nell'orda, conta quanto pesano gli attacchi base.

## Meno nemici di così in campo = campo vuoto: chi gioca non ha niente da fare.
const FEW: int = 8

var _horde: Horde
var _base_kills: int = 0
var _move_kills: int = 0
var _other_kills: int = 0
var _elite_base: float = 0.0
var _elite_moves: float = 0.0
var _locks: int = 0
var _minutes: float = 0.0
var _empty: float = 0.0
## Quanto è pieno il campo, sommato per secondi (per la media).
var _crowd: float = 0.0


## I frutti di ogni mostro: nome del file ("*" = tutti) -> elenco di FruitRecipe.Eaten. Quello che non
## torna finisce in wrong, e chi chiama si ferma.
static func parse(text: String, wrong: PackedStringArray) -> Dictionary[String, Array]:
	var out: Dictionary[String, Array] = {}
	for row: String in text.split(",", false):
		var who: String = row.get_slice(":", 0) if row.contains(":") else "*"
		if who != "*" and not ResourceLoader.exists("res://data/monsters/%s.tres" % who):
			wrong.append("il mostro '%s' non c'è (vuole il nome del file)" % who)
		var eaten: Array = []
		for one: String in row.get_slice(":", 1 if row.contains(":") else 0).split("+", false):
			var path: String = "res://data/fruits/%s.tres" % one.trim_suffix("*")
			if ResourceLoader.exists(path):
				eaten.append(FruitRecipe.Eaten.new(load(path), one.ends_with("*")))
			else:
				wrong.append("il frutto '%s' non c'è" % one)
		out[who] = eaten
	return out


## Quelli di questo mostro.
static func of(meals: Dictionary[String, Array], monster: MonsterData) -> Array:
	return meals.get(monster.resource_path.get_file().get_basename(), meals.get("*", []))


func _init(squad: Squad, horde: Horde) -> void:
	_horde = horde
	horde.enemies_defeated_by.connect(_on_enemies_defeated_by)
	horde.elite_damaged_by.connect(_on_elite_damaged_by)
	for system: Node in [horde, squad]:
		system.connect(&"interlock_worked", func(_state: int, _places: PackedVector2Array) -> void: _locks += 1)


## Da chiamare a ogni fotogramma in cui si gioca.
func watch(delta: float, enemies: int) -> void:
	_minutes += delta / 60.0
	_crowd += enemies * delta
	if enemies < FEW:
		_empty += delta


func report() -> String:
	var kills: int = maxi(_base_kills + _move_kills + _other_kills, 1)
	var elite: float = maxf(_elite_base + _elite_moves, 1.0)
	return "FRUTTI: battuti %d (attacchi base %d%%, mosse %d%%, altro %d%%); danno agli élite %d (attacchi base %d%%); incastri %.1f al minuto; campo vuoto %d%% del tempo, in media %d nemici" % [
			kills, roundi(100.0 * _base_kills / kills), roundi(100.0 * _move_kills / kills), roundi(100.0 * _other_kills / kills),
			roundi(elite), roundi(100.0 * _elite_base / elite), _locks / maxf(_minutes, 0.01),
			roundi(100.0 * _empty / maxf(_minutes * 60.0, 1.0)), roundi(_crowd / maxf(_minutes * 60.0, 1.0))]


func _on_enemies_defeated_by(sources: PackedInt32Array, techniques: Array[TechniqueData], _kinds: Array[EnemyData], _corrupted: PackedByteArray, _causes: PackedByteArray, _places: PackedVector2Array) -> void:
	for k: int in sources.size():
		if sources[k] < 0:
			_other_kills += 1
		elif techniques[k] == null:
			_base_kills += 1
		else:
			_move_kills += 1


# L'orda dice chi, non con che cosa: lo si legge mentre colpisce.
func _on_elite_damaged_by(_id: int, _source: int, amount: float) -> void:
	if _horde._hit_technique == null:
		_elite_base += amount
	else:
		_elite_moves += amount
