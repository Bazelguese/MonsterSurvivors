extends "res://scripts/zones_spike/moor_choices_test.gd"
## Gli habitat per il trailer: --tour=1|2|3, --clean = senza scritte. Tempi stretti.
var _clean: bool = false

func _process(_delta: float) -> void:
	if _clean and _offers.board() != null:
		(_offers.board() as CanvasItem).modulate.a = 0.0

func _tour(part: int) -> void:
	_clean = OS.get_cmdline_user_args().has("--clean")
	var team: Array[MonsterData] = _squad(0, 1)
	var three: Array[MonsterData] = []
	for line: int in [[1, 7, 5], [4, 6, 0], [2, 3, 5]][part - 1]:
		three.append_array(_squad(line, 1))
	_offer(three, team)
	await _seconds(3.2 if _clean else 6.0)
	print("GIRA ", Engine.get_process_frames())
	for k: int in 2:
		_offers.look_at_choice(k + 1)
		await _seconds(2.6)
		print("GIRA ", Engine.get_process_frames())
