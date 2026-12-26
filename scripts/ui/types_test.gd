extends Node
## I controlli della scena di prova dei tipi (test_types): la tabella degli
## elementi (data/types/chart.tres) è quella di DESIGN.md, "Debolezze e
## resistenze" (dal passo M19: l'Acqua è debole alla Terra, non più alla
## Natura), con le resistenze a specchio; e ogni elemento ha il suo stato.
## Nel pannello Output un "[ok]" o "[NO]" per controllo, poi
## "Tabella degli elementi: tutto come previsto (N controlli)."
## Con -- --quit-at-end chiude alla fine (il resto della scena è da giocare).

## La tabella di DESIGN.md: elemento -> [deboli a, resiste a].
const TABLE: Dictionary = {
	"Fuoco": [["Acqua", "Terra"], ["Natura", "Aria", "Metallo"]],
	"Acqua": [["Fulmine", "Terra"], ["Fuoco", "Metallo"]],
	"Terra": [["Natura", "Aria"], ["Fuoco", "Fulmine", "Acqua"]],
	"Natura": [["Fuoco", "Metallo"], ["Terra", "Corruzione"]],
	"Aria": [["Fulmine", "Fuoco"], ["Terra", "Corruzione"]],
	"Fulmine": [["Terra", "Metallo"], ["Acqua", "Aria"]],
	"Metallo": [["Fuoco", "Acqua"], ["Natura", "Fulmine"]],
	"Corruzione": [["Natura", "Aria"], []],
}
## Lo stato di ogni elemento (DESIGN.md, "Stati").
const STATES: Dictionary = {
	"Fuoco": TypeData.ElementState.BURN,
	"Acqua": TypeData.ElementState.SLOW,
	"Terra": TypeData.ElementState.UNBALANCED,
	"Natura": TypeData.ElementState.WEAKENED,
	"Aria": TypeData.ElementState.CONFUSED,
	"Fulmine": TypeData.ElementState.CHARGED,
	"Metallo": TypeData.ElementState.ARMOR_BROKEN,
	"Corruzione": TypeData.ElementState.CORRUPTED,
}

@export var type_chart: TypeChart

var _checks: int = 0
var _failures: PackedStringArray = PackedStringArray()


func _ready() -> void:
	var by_name: Dictionary = {}
	for element: TypeData in type_chart.elements():
		by_name[element.display_name] = element
	_check("gli 8 elementi", by_name.size() == 8 and TABLE.keys().all(func(n: String) -> bool: return by_name.has(n)), str(by_name.keys()))
	for name: String in TABLE:
		var defender: TypeData = by_name.get(name)
		if defender == null:
			continue
		var weak: Array = []
		var resists: Array = []
		for attack: TypeData in type_chart.elements():
			var one: Array[TypeData] = [defender]
			if type_chart.hits_weakness(attack, one):
				weak.append(attack.display_name)
			elif type_chart.is_resisted(attack, one):
				resists.append(attack.display_name)
		_check("%s debole a %s" % [name, ", ".join(TABLE[name][0])], _same(weak, TABLE[name][0]), ", ".join(weak))
		_check("%s resiste a %s" % [name, "nessuno" if TABLE[name][1].is_empty() else ", ".join(TABLE[name][1])], _same(resists, TABLE[name][1]), ", ".join(resists))
		_check("%s: lo stato è quello di DESIGN.md" % name, defender.element_state == STATES[name], "stato %d" % defender.element_state)
	# Il cambio del 2026-12-03 (passo M19 nel codice), detto per esteso.
	var water: Array[TypeData] = [by_name.get("Acqua")]
	var earth: Array[TypeData] = [by_name.get("Terra")]
	var nature: Array[TypeData] = [by_name.get("Natura")]
	_check("un colpo di Terra prende la debolezza dell'Acqua (l'argine ferma il flusso)", type_chart.hits_weakness(by_name.get("Terra"), water), "")
	_check("la Terra resiste all'Acqua", type_chart.is_resisted(by_name.get("Acqua"), earth), "")
	_check("la Natura non è più forte contro l'Acqua, e non le resiste più", not type_chart.hits_weakness(by_name.get("Natura"), water) and not type_chart.is_resisted(by_name.get("Acqua"), nature), "")
	if _failures.is_empty():
		print("Tabella degli elementi: tutto come previsto (%d controlli)." % _checks)
	else:
		print("Tabella degli elementi: qualcosa non va (%d controlli su %d):" % [_failures.size(), _checks])
		for line: String in _failures:
			print("  - " + line)
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit()


func _same(got: Array, expected: Array) -> bool:
	if got.size() != expected.size():
		return false
	for name: String in expected:
		if not got.has(name):
			return false
	return true


func _check(what: String, ok: bool, detail: String) -> void:
	_checks += 1
	print("  [%s] Tabella: %s (%s)" % ["ok" if ok else "NO", what, detail])
	if not ok:
		_failures.append("%s (%s)" % [what, detail])
