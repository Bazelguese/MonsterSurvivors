class_name EliteTelegraphs
extends Node3D
## Le aree segnate a terra degli attacchi degli élite (fase 3, passo E3), nell'aspetto
## scelto da Davide il 2026-12-28: buio a puntini, una fila di brace che avanza mentre il
## colpo si carica (i cerchi dal centro in fuori, linee e coni dall'élite in avanti), e una
## luce rossa che dal limite sfuma in dentro. Quando il colpo parte o si perde l'area
## sparisce (l'effetto del colpo lo disegna AttackEffects). Tutto arriva dai segnali di
## EliteAttacks. La carica scorre in secondi di gioco: in Focus rallenta.

@export var config: EliteAttacksConfig
@export var look: MarkLook
## Le colline (vuoto = tutto piatto).
@export var terrain: TerrainData

var _sim_speed: float = 1.0
var _clock: float = 0.0
## numero dell'attacco -> {shape, a, b, size, seconds, age}
var _areas: Dictionary = {}
var _marks: Array[GroundMark] = []


func _process(delta: float) -> void:
	var sim_delta: float = delta * _sim_speed
	_clock += sim_delta
	var used: int = 0
	for area: Dictionary in _areas.values():
		area["age"] = minf(area["age"] + sim_delta, area["seconds"])
		var a: PackedVector2Array = area["a"]
		var b: PackedVector2Array = area["b"]
		for k: int in a.size():
			if used == _marks.size():
				_marks.append(GroundMark.make(look, terrain))
				add_child(_marks[used])
			_marks[used].lay(area["shape"], a[k], b[k], area["size"], area["age"] / area["seconds"], true, _clock)
			used += 1
	for k: int in range(used, _marks.size()):
		_marks[k].visible = false


## Da collegare al segnale sim_speed_changed del sistema Tempo.
func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## Da collegare al segnale attack_telegraphed di EliteAttacks.
func on_attack_telegraphed(attack: int, _elite: int, _technique: TechniqueData, shape: TechniqueData.Shape, a: PackedVector2Array, b: PackedVector2Array, size: float, seconds: float) -> void:
	_areas[attack] = {"shape": shape, "a": a, "b": b, "size": size, "seconds": maxf(seconds, 0.001), "age": 0.0}


## Da collegare al segnale attack_landed di EliteAttacks.
func on_attack_landed(attack: int, _elite: int, _technique: TechniqueData, _shape: TechniqueData.Shape, _a: PackedVector2Array, _b: PackedVector2Array, _size: float, _color: Color, _hit_tamer: bool) -> void:
	_areas.erase(attack)


## Da collegare al segnale attack_cancelled di EliteAttacks.
func on_attack_cancelled(attack: int, _elite: int) -> void:
	_areas.erase(attack)


## Da collegare al segnale attack_postponed degli attacchi degli élite: il segno torna indietro di
## quanto il colpo parte più tardi.
func on_attack_postponed(attack: int, seconds: float) -> void:
	if _areas.has(attack):
		var area: Dictionary = _areas[attack]
		area["seconds"] = (area["seconds"] as float) + seconds


## Le aree segnate adesso, per le scene di prova: numero dell'attacco, forma,
## punti, grandezza e quanto è carica (da 0 a 1).
func shown_areas() -> Array[Dictionary]:
	var shown: Array[Dictionary] = []
	for attack: int in _areas:
		var area: Dictionary = _areas[attack]
		shown.append({"attack": attack, "shape": area["shape"], "a": area["a"], "b": area["b"], "size": area["size"], "progress": area["age"] / area["seconds"]})
	return shown


## Quanti segni si vedono adesso (per le prove).
func shown() -> int:
	return _marks.filter(func(mark: GroundMark) -> bool: return mark.visible).size()


## I triangoli disegnati adesso (per le prove: devono stare tutti sul terreno).
func drawn_points() -> PackedVector3Array:
	var points: PackedVector3Array = PackedVector3Array()
	for mark: GroundMark in _marks:
		if mark.visible:
			points.append_array(mark.triangles())
	return points
