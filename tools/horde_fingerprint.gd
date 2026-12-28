extends SceneTree
## Le impronte dell'orda senza mappa: "senza ostacoli l'orda fa gli stessi conti di prima, bit per
## bit" (passo K4a di docs/PIANO_CANYON.md). Vale per la brughiera, che è la partita vera, e per
## l'arena. Lo stesso per le creature evocate e per ciò che l'orda risponde a chi cerca un
## bersaglio. Chi tocca horde.gd, horde_links.gd, horde_field.gd, zones_horde.gd, spatial_grid.gd,
## summons.gd, zones_pack.gd o map_shape.gd lo lancia due volte, sul suo albero e su una copia del
## ramo principale (già importata):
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
## Ogni quanti fotogrammi si chiede il nemico più vicino, da dove, entro quanto e oltre quanto. Attorno
## all'ultimo punto, fuori dal campo, ci sono solo due nemici messi a TIE esatti: lì contano i pari.
const ASK_EVERY: int = 30
const ASK_FROM: Array[Vector2] = [Vector2.ZERO, Vector2(6.0, -4.0), Vector2(-12.0, 9.0), Vector2(400.0, 400.0)]
const ASK_WITHIN: Array[float] = [9.0, 14.0]
const ASK_BEYOND: Array[float] = [0.0, 2.0]
const TIE: Vector2 = Vector2(9.0, 0.0)
const AVOIDED: TypeData = preload("res://data/types/fire.tres")
## Le evocazioni: quanti fotogrammi, dove nell'orda, e fin dove le stanno attorno i nemici.
const SUMMONED: Array[TechniqueData] = [
	preload("res://data/moves/nature/sproutlings.tres"),
	preload("res://data/moves/corruption/shadow_brood.tres"),
]
const SUMMON_FRAMES: int = 600
const SUMMON_AT: Array[Vector2] = [Vector2(5.0, 0.0), Vector2(-5.0, 2.0)]
const SUMMON_CROWD: float = 14.0


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	for busy: bool in [false, true]:
		for path: String in GAMES:
			await _play(path, busy)
	for path: String in GAMES:
		await _summon(path)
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
	var asks: bool = not busy and path == GAMES[0]
	var answers := HashingContext.new()
	answers.start(HashingContext.HASH_SHA256)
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
		if asks and frame % ASK_EVERY == 0:
			_ask_nearest(horde, answers)
	# Anche i numeri a caso consumati devono essere gli stessi.
	sum.update(var_to_bytes(randi()))
	print("IMPRONTA orda %s, %s: %s" % [path.get_file().get_basename(), "con tutto addosso" if busy else "semplice",
			sum.finish().hex_encode()])
	if asks:
		print("IMPRONTA domande dell'orda: %s" % answers.finish().hex_encode())
	main.queue_free()
	await process_frame


# Chi è il nemico più vicino, con e senza un elemento da evitare. Per le domande due nemici vanno a
# pari distanza dal punto fuori dal campo e uno su tre ha già il segno di quell'elemento; poi tutto
# torna com'era, così l'impronta del giro resta la sua.
func _ask_nearest(horde: HordeLinks, sum: HashingContext) -> void:
	var places: PackedVector2Array = horde._pos.duplicate()
	var marks: PackedByteArray = PackedByteArray(horde._mark)
	horde._pos[0] = ASK_FROM[-1] + TIE
	horde._pos[1] = ASK_FROM[-1] - TIE
	for i: int in range(0, horde._count, 3):
		horde._mark[i] = horde._type_index[AVOIDED]
	for from: Vector2 in ASK_FROM:
		for within: float in ASK_WITHIN:
			for beyond: float in ASK_BEYOND:
				sum.update(var_to_bytes([horde.nearest_enemy_position(from, within, beyond),
						horde.nearest_enemy_position(from, within, beyond, AVOIDED)]))
	horde._pos = places
	horde._mark = marks


# Sproutlings e Shadow Brood in mezzo all'orda, dalla nascita a quando spariscono: dove sono le
# creature e quante, e quanta vita hanno i nemici, a ogni fotogramma; poi i numeri a caso consumati.
func _summon(path: String) -> void:
	seed(21)
	var main: Node = (load(path) as PackedScene).instantiate()
	root.add_child(main)
	for k: int in 4:
		await process_frame
	for node: Node in main.get_children():
		node.process_mode = Node.PROCESS_MODE_DISABLED
	var horde: HordeLinks = main.get_node(^"Horde")
	var summons: SummonSystem = main.get_node(^"Summons")
	horde._count = 0
	seed(22)
	var sum := HashingContext.new()
	sum.start(HashingContext.HASH_SHA256)
	var dice := RandomNumberGenerator.new()
	dice.seed = 4
	horde.spawn(ENEMIES)
	for i: int in range(0, horde._count, 3):
		horde._pos[i] = horde._tamer_pos + Vector2.from_angle(dice.randf() * TAU) * SUMMON_CROWD * sqrt(dice.randf())
	# Il domatore non cade: a partita finita si fermerebbe tutto.
	horde._attack_damage.fill(0.0)
	for k: int in SUMMONED.size():
		var move: TechniqueData = SUMMONED[k]
		var at: Vector2 = horde._tamer_pos + SUMMON_AT[k]
		summons.on_summon_requested(move, AttackInfo.new(move.damage, move.type), k, horde._tamer_pos, at, move.radius)
	var most: int = 0
	for frame: int in SUMMON_FRAMES:
		# Una schermata aperta da chi sale di livello non deve fermare il giro.
		horde._sim_speed = 1.0
		horde._process(FRAME)
		summons.step(FRAME)
		most = maxi(most, summons._pos.size())
		sum.update(var_to_bytes([summons._pos.size(), summons._pos, horde._count, horde._hp]))
	sum.update(var_to_bytes(randi()))
	print("IMPRONTA evocati senza mappa, %s: %s" % [path.get_file().get_basename(), sum.finish().hex_encode()])
	print("     al più %d creature insieme, %d alla fine; %d nemici su %d" % [most, summons._pos.size(), horde._count, ENEMIES])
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
