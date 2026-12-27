extends SceneTree
## Le impronte dell'orda senza mappa: "senza ostacoli l'orda fa gli stessi conti di prima, bit per
## bit" (passo K4a di docs/PIANO_CANYON.md). Vale per la brughiera, che è la partita vera, e per
## l'arena. Chi tocca horde.gd, horde_links.gd, horde_field.gd o le domande di MapShape lo lancia
## due volte, sul suo albero e su una copia del ramo principale (già importata):
##   tools/godot.sh --headless --fixed-fps 60 --path <albero> --script <questo file, percorso intero>
## Le righe IMPRONTA devono essere uguali nei due alberi: una diversa vuol dire che è cambiata la
## partita vera. Se il cambio era voluto, le impronte nuove sono quelle. Circa un minuto.
## Lo script si può dare da un albero all'altro: usa solo ciò che il ramo principale aveva già
## prima di quel passo, e i nodi della partita sono spenti (l'orda la fa andare lui).

const GAMES: Array[String] = ["res://scenes/main.tscn", "res://scenes/moor.tscn"]
const SHAPE: String = "res://data/maps/canyon_shape.tres"
const FRAME: float = 1.0 / 60.0
const FRAMES: int = 1500
const ENEMIES: int = 300
## Fuori dal campo: ogni tanto un nemico finisce qui, e l'orda lo deve riportare dentro.
const OUTSIDE: Vector2 = Vector2(130.0, -120.0)
const QUESTIONS: int = 60000


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	for busy: bool in [false, true]:
		for path: String in GAMES:
			await _play(path, busy)
	if ResourceLoader.exists(SHAPE):
		_ask(load(SHAPE) as MapShape)
	quit()


# Una partita di soli nemici: contraccolpi, terrore, un élite che salta, chi finisce fuori dal
# campo, altre nascite. `busy`: in più Fusione, Ritorno, sospesi, gorgo, esca, barriere e la
# previsione dei colpi legati.
func _play(path: String, busy: bool) -> void:
	seed(11)
	var main: Node = (load(path) as PackedScene).instantiate()
	root.add_child(main)
	for k: int in 4:
		await process_frame
	for node: Node in main.get_children():
		node.process_mode = Node.PROCESS_MODE_DISABLED
	var horde: HordeLinks = main.get_node(^"Horde")
	horde._count = 0
	horde._sim_speed = 1.0
	seed(12)
	var sum := HashingContext.new()
	sum.start(HashingContext.HASH_SHA256)
	var dice := RandomNumberGenerator.new()
	dice.seed = 3
	horde.spawn(ENEMIES)
	horde.on_elite_requested(horde.enemy_types.filter(func(data: EnemyData) -> bool: return data.elite)[0])
	var last: int = horde._count - 1
	# Il settimo valore è l'arco del balzo sopra le rocce (qui vuoto): dove non c'è ancora non lo legge nessuno.
	horde._elite_moves[horde._elite_id[last]] = [horde._pos[last], Vector2(3.0, 3.0), 1.0, 1.0, 0.0, 2.0, PackedFloat32Array()]
	for frame: int in FRAMES:
		if frame % 20 == 0:
			var i: int = dice.randi_range(0, horde._count - 1)
			horde._knock[i] = Vector2.from_angle(dice.randf() * TAU) * 6.0
			horde._status[i] |= Horde.STATUS_TERROR
			horde._terror_left[i] = 1.0
			horde._pos[dice.randi_range(0, horde._count - 1)] = OUTSIDE
		if frame % 300 == 299:
			horde.spawn(40)
		if busy and frame % 150 == 10:
			_stir(horde, dice, frame, sum)
		if busy and frame % 150 == 110:
			horde.on_vortex_changed(false, Vector2.ZERO, 4.0, 6.0, 0, null)
			horde.on_lure_changed(1, false, Vector2.ZERO, 6.0, 3.0, 2.0, Color.WHITE)
			horde.on_barriers_changed([] as Array[BarrierInfo])
		horde._process(FRAME)
		sum.update(var_to_bytes([horde._count, horde._pos, horde._vel, horde._knock, horde._type]))
	# Anche i numeri a caso consumati devono essere gli stessi.
	sum.update(var_to_bytes(randi()))
	print("IMPRONTA orda %s, %s: %s" % [path.get_file().get_basename(), "con tutto addosso" if busy else "semplice",
			sum.finish().hex_encode()])
	main.queue_free()
	await process_frame


func _stir(horde: HordeLinks, dice: RandomNumberGenerator, frame: int, sum: HashingContext) -> void:
	for reaction: ReactionData in horde._reactions:
		if reaction.fuse_seconds <= 0.0 and reaction.rewind_seconds <= 0.0 and reaction.lift_seconds <= 0.0:
			continue
		horde._m33a_reaction_started()
		for k: int in 12:
			var i: int = dice.randi_range(0, horde._count - 1)
			if reaction.fuse_seconds > 0.0 or reaction.lift_seconds > 0.0:
				horde._m33a_apply_to(i, reaction)
			if reaction.rewind_seconds > 0.0:
				horde._apply_m34_to(i, reaction)
	var at := Vector2(dice.randf_range(-15.0, 15.0), dice.randf_range(-15.0, 15.0))
	horde.on_vortex_changed(true, at, 4.0, 6.0, 0, null)
	horde.on_lure_changed(1, true, -at, 6.0, 3.0, 2.0, Color.WHITE)
	var barrier := BarrierInfo.new()
	barrier.id = frame
	barrier.ring = frame % 300 == 10
	barrier.radius = 2.0
	barrier.half_length = 3.0
	barrier.thickness = 0.6
	barrier.center = Vector2(at.y, at.x)
	horde.on_barriers_changed([barrier] as Array[BarrierInfo])
	var places: PackedVector2Array = horde._pos.duplicate()
	var knocks: PackedVector2Array = horde._knock.duplicate()
	for i: int in horde._count:
		horde._knock[i] = ((at - places[i]) * 0.9).limit_length(6.0)
	horde._rehearse_travel(0.2)
	sum.update(var_to_bytes([horde._pos, horde._knock]))
	horde._pos = places
	horde._knock = knocks


# Le domande esatte della mappa, che usano anche domatore, squadra e colpi.
func _ask(shape: MapShape) -> void:
	var sum := HashingContext.new()
	sum.start(HashingContext.HASH_SHA256)
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	for floats: bool in [false, true]:
		for k: int in QUESTIONS:
			var p := Vector2(dice.randf_range(shape.rect.position.x, shape.rect.end.x), dice.randf_range(shape.rect.position.y, shape.rect.end.y))
			var to: Vector2 = p + Vector2.from_angle(dice.randf_range(0.0, TAU)) * dice.randf_range(0.01, 1.2)
			sum.update(var_to_bytes([shape.nearest_free(p, floats), shape.nearest_inside(p), shape.stepped(p, to, floats)]))
	print("IMPRONTA domande della mappa: %s" % sum.finish().hex_encode())
