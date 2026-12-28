class_name CanyonChecksCrowd
extends RefCounted
## Controlli del passo K4b di docs/PIANO_CANYON.md: la folla contro i muri. Non si ammucchia col
## passare dei secondi né costa senza limite, e lasciato il muro torna quella di sempre; di due che si toccano si sposta chi
## ha più strada da fare; e la folla da sola non toglie a nessuno la spinta di un colpo.
## Li lancia scripts/ui/canyon_game_test.gd, a partita cominciata. Tutto il resto è fermo: l'orda
## va avanti a passi dati da qui, e nessuno cade.

## Quanti sono: li somma expected() di canyon_game_test.gd.
const CHECKS: int = 5
const STEP: float = 1.0 / 60.0
## Il mucchio: quanti nemici attorno al primo guado, per quanti secondi di gioco col domatore fermo
## accanto al guado, e quanti al più in un quadretto da 1 unità.
## Il limite viene da una misura: con dieci semi diversi il quadretto più pieno ne aveva da 8 a 10, e
## 12 è il peggiore più 2. Quello che si cerca è un mucchio che cresce col passare dei secondi (senza
## la regola della folla contro i muri passa i 70), non la ressa davanti al guado, che resta uguale.
const PILE_COUNT: int = 1000
const PILE_SECONDS: float = 60.0
const PILE_MOST: int = 12
## Quanto dista il domatore dal guado, e ogni quanti secondi si conta.
const PILE_TAMER: float = 12.0
const PILE_EVERY: int = 10
const SEED: int = 9
## L'ordine per strada: quanto distano i due, che così si toccano sempre; quanto devono essere
## diverse le due strade e le due linee rette per non sbagliarsi (la strada va a caselle); quanta
## strada al massimo, perché stia nella finestra; quanto attorno si cerca la coppia, e quante ne servono.
const PAIR_APART: float = 0.6
const PAIR_ROAD: float = 0.4
const PAIR_STRAIGHT: float = 0.2
const PAIR_LONGEST: float = 40.0
const PAIR_REACH: int = 5
const PAIR_LEAST: int = 20
const MOVED: float = 0.001
## La spinta di un colpo in campo aperto: quanti sono nel mucchio, quanto è lunga, quanto è scostato
## chi la prende, quanto dista il domatore, in quante direzioni si prova, quante volte più forte
## spinge la folla e quanto dev'essere sgombro.
const SHOVE_COUNT: int = 40
const SHOVE_LONG: float = 6.0
const SHOVE_APART: float = 0.1
const SHOVE_TAMER: float = 10.0
const SHOVE_WAYS: int = 8
const SHOVE_FORCE: float = 2.0
const SHOVE_ROOM: float = 20.0
## La folla che lascia il muro: quanti sono, quanto restano contro la riva, e dopo quanto, in campo
## aperto, nessuno deve più cedere al contrario (secondi).
const LEAVE_COUNT: int = 200
const LEAVE_PRESSED: float = 1.0
const LEAVE_AFTER: float = 1.0
## Il tetto alle coppie: quanti nemici in un punto solo contro la parete, per quanti secondi, e in
## quante celle ognuno cerca i vicini (la sua e quattro attorno).
const CAP_COUNT: int = 300
const CAP_SECONDS: float = 5.0
const CAP_CELLS: int = 5


static func run(test: CanyonGameTest) -> void:
	RenderingServer.render_loop_enabled = false
	await test._frames(2)
	var modes: Dictionary[Node, Node.ProcessMode] = {}
	for node: Node in test.get_node(^"Main").get_children():
		modes[node] = node.process_mode
		node.process_mode = Node.PROCESS_MODE_DISABLED
	var horde: Horde = test._horde
	var shape: MapShape = horde.map_shape
	var speed: float = horde._sim_speed
	var tamer: Vector2 = horde._tamer_pos
	horde._sim_speed = 1.0
	test._empty_horde()
	_order_check(test, shape)
	_shove_check(test, shape)
	_leave_check(test, shape)
	_cap_check(test, shape)
	await test._frames(1)
	await _pile_check(test, shape)
	horde._tamer_pos = tamer
	horde._sim_speed = speed
	test._empty_horde()
	for node: Node in modes:
		node.process_mode = modes[node]
	RenderingServer.render_loop_enabled = true
	await test._frames(2)


## Quanti nemici stanno nel quadretto da 1 unità più pieno.
static func fullest_square(test: CanyonGameTest) -> int:
	return fullest(test._horde).z


## Il quadretto da 1 unità più pieno: x e y sono il suo angolo a terra, z quanti ce ne sono.
static func fullest(horde: Horde) -> Vector3i:
	var counts: Dictionary[Vector2i, int] = {}
	var most := Vector3i.ZERO
	for i: int in horde._count:
		var square := Vector2i(horde._pos[i].floor())
		counts[square] = counts.get(square, 0) + 1
		if counts[square] > most.z:
			most = Vector3i(square.x, square.y, counts[square])
	return most


# Due nemici che si toccano, sulla riva opposta al domatore: uno più vicino in linea d'aria ma con
# più strada da fare fino al guado, l'altro il contrario. In un fotogramma la folla sposta il primo.
# La strada la misura il controllo, con la sua ricerca; quanto sposta la folla è la differenza con lo
# stesso fotogramma senza spinte. Ogni coppia si prova nei due ordini: a pari merito conterebbe quello.
static func _order_check(test: CanyonGameTest, shape: MapShape) -> void:
	var horde: Horde = test._horde
	var separation: float = horde.config.separation_strength
	var roads := CanyonChecksHorde.Roads.new(shape, false)
	var pairs: int = 0
	var right: int = 0
	var wrong := PackedStringArray()
	for push: CanyonChecksHorde.Push in CanyonChecksHorde._crossings(shape):
		var tamer: Vector2 = push.from
		roads.to(tamer)
		if roads.from(push.target) > PAIR_LONGEST:
			continue
		horde._tamer_pos = tamer
		horde._advance_field()
		CanyonChecksHorde._wait_road(horde._field, tamer)
		for pair: PackedVector2Array in _pairs_near(shape, roads, push.target, tamer):
			for first: int in 2:
				# [senza folla, con la folla]: dove finiscono i due.
				var ends: Array[PackedVector2Array] = []
				for strength: float in [0.0, separation]:
					horde.config.separation_strength = strength
					CanyonChecksHorde._send(horde, tamer, [pair[first], pair[1 - first]] as Array[Vector2], false)
					horde._process(STEP)
					ends.append(PackedVector2Array([horde._pos[first], horde._pos[1 - first]]))
				horde.config.separation_strength = separation
				pairs += 1
				var far_moved: float = ends[0][0].distance_to(ends[1][0])
				var near_moved: float = ends[0][1].distance_to(ends[1][1])
				if far_moved > MOVED and near_moved <= MOVED:
					right += 1
				else:
					wrong.append("%s %.2f e %.2f" % [pair[0].snapped(Vector2(0.1, 0.1)), far_moved, near_moved])
	test._check("fra due che si toccano si sposta chi ha più strada da fare, non chi è più lontano in linea d'aria",
			pairs >= PAIR_LEAST and right == pairs, "%d su %d; sbagliati: %s" % [right, pairs, ", ".join(wrong.slice(0, 5))])


# Le coppie attorno a un punto della riva: per prima quella con più strada, che è più vicina in linea
# d'aria. Stanno a cavallo di due caselle delle strade.
static func _pairs_near(shape: MapShape, roads: CanyonChecksHorde.Roads, bank: Vector2, tamer: Vector2) -> Array[PackedVector2Array]:
	var pairs: Array[PackedVector2Array] = []
	var cell: float = shape.route_cell()
	var corner: Vector2 = shape.route_point(shape.route_index(bank)) - Vector2.ONE * cell * 0.5
	for y: int in range(-PAIR_REACH, PAIR_REACH + 1):
		for x: int in range(-PAIR_REACH, PAIR_REACH + 1):
			for way: Vector2 in [Vector2.RIGHT, Vector2.DOWN]:
				var middle: Vector2 = corner + (Vector2(x, y) + way.orthogonal().abs() * 0.5) * cell
				var one: Vector2 = middle - way * PAIR_APART * 0.5
				var two: Vector2 = middle + way * PAIR_APART * 0.5
				if roads.from(one) < roads.from(two):
					var other: Vector2 = one
					one = two
					two = other
				if (roads.from(one) - roads.from(two) >= PAIR_ROAD and two.distance_to(tamer) - one.distance_to(tamer) >= PAIR_STRAIGHT
						and shape.is_free(one, false) and shape.is_free(two, false)
						and CanyonChecksHorde._stream_between(shape, one, tamer) % 2 == 1):
					pairs.append(PackedVector2Array([one, two]))
	return pairs


# In campo aperto, in mezzo a un mucchio che lo lancia lontano nello stesso verso, chi è respinto da
# un colpo tiene il resto della sua spinta: lì non c'è nessun ostacolo che gliela tolga. La folla
# spinge più forte del solito: col tetto alle coppie (HordeConfig.crowd_pairs_most) uno solo, fuori dal
# centro, non lo lancerebbe abbastanza lontano.
static func _shove_check(test: CanyonGameTest, shape: MapShape) -> void:
	var horde: Horde = test._horde
	var at: Vector2 = shape.start
	var separation: float = horde.config.separation_strength
	var tried: int = 0
	var kept: int = 0
	var longest: float = 0.0
	for k: int in SHOVE_WAYS:
		var way := Vector2.from_angle(TAU * k / SHOVE_WAYS)
		if shape.reached(at, at + way * SHOVE_ROOM, false) != at + way * SHOVE_ROOM:
			continue
		var pile: Array[Vector2] = []
		pile.resize(SHOVE_COUNT)
		pile.fill(at)
		pile[0] = at + way * SHOVE_APART
		CanyonChecksHorde._send(horde, at - way * SHOVE_TAMER, pile, false)
		horde._knock[0] = way * SHOVE_LONG
		horde.config.separation_strength = separation * SHOVE_FORCE
		horde._process(STEP)
		var thrown: float = horde._push[0].length() * minf(horde.config.separation_strength * STEP, 1.0)
		horde.config.separation_strength = separation
		if thrown <= shape.sure_step():
			continue
		tried += 1
		longest = maxf(longest, thrown)
		kept += int(is_equal_approx(horde._knock[0].length(), SHOVE_LONG - Horde.KNOCKBACK_SPEED * STEP))
	test._check("chi è respinto in campo aperto, in mezzo a una folla, tiene la sua spinta", tried > 0 and kept == tried,
			"%d su %d; la folla li lancia fino a %.1f" % [kept, tried, longest])


# Una folla schiacciata contro una riva, spostata tutta intera in campo aperto: la pressione del muro
# si spegne, e la folla torna quella di sempre anche se sono ancora uno addosso all'altro.
static func _leave_check(test: CanyonGameTest, shape: MapShape) -> void:
	var horde: Horde = test._horde
	var pressed: int = 0
	var after: int = 0
	var tried: int = 0
	for push: CanyonChecksHorde.Push in CanyonChecksHorde._crossings(shape).slice(0, 5):
		var pile: Array[Vector2] = []
		pile.resize(LEAVE_COUNT)
		pile.fill(shape.reached(push.target, push.from, false))
		CanyonChecksHorde._send(horde, push.from, pile, false)
		for frame: int in roundi(LEAVE_PRESSED / STEP):
			horde._process(STEP)
		pressed += horde.config.capacity - horde._cut.count(0)
		var middle := Vector2.ZERO
		for i: int in horde._count:
			middle += horde._pos[i] / horde._count
		for i: int in horde._count:
			horde._pos[i] += shape.start - middle
		horde._tamer_pos = shape.start
		for frame: int in roundi(LEAVE_AFTER / STEP):
			horde._process(STEP)
		after += horde.config.capacity - horde._cut.count(0)
		tried += 1
	test._check("una folla che lascia il muro torna quella di sempre", tried > 0 and pressed > 0 and after == 0,
			"%d folle da %d; segnati contro il muro %d, dopo %.0f secondo in campo aperto %d" % [tried, LEAVE_COUNT, pressed, LEAVE_AFTER, after])


# Trecento nemici nello stesso punto, contro la parete: la folla non guarda più coppie del suo tetto, e
# il mucchio si apre lo stesso, senza che nessuno finisca nella pietra o la passi. Un passo più corto
# di sure_step non può averla scavalcata: si guardano solo gli altri.
static func _cap_check(test: CanyonGameTest, shape: MapShape) -> void:
	var horde: Horde = test._horde
	var push: CanyonChecksHorde.Push = CanyonChecksHorde._walls(shape)[0]
	var edge: Vector2 = shape.reached(push.from, push.target, false)
	var pile: Array[Vector2] = []
	pile.resize(CAP_COUNT)
	pile.fill(edge)
	CanyonChecksHorde._send(horde, push.from + (push.from - edge), pile, false)
	var limit: int = CAP_COUNT * CAP_CELLS * horde.config.crowd_pairs_most
	var most: int = 0
	var wrong: int = 0
	var beyond: int = 0
	for frame: int in roundi(CAP_SECONDS / STEP):
		var before: PackedVector2Array = horde._pos.slice(0, horde._count)
		horde._process(STEP)
		most = maxi(most, horde._pairs_seen)
		wrong += CanyonChecksHorde._not_free(horde, shape, false)
		for i: int in horde._count:
			if before[i].distance_to(horde._pos[i]) > shape.sure_step():
				beyond += int(CanyonChecksHorde._is_beyond(shape, before[i], horde._pos[i]))
	test._check("trecento nemici in un quadretto contro la parete: le coppie guardate hanno un tetto",
			horde._count == CAP_COUNT and most > 0 and most <= limit and wrong == 0 and beyond == 0,
			"al più %d coppie in un fotogramma, il tetto è %d; %d volte nella pietra, %d oltre; dopo %.0f secondi al più %d in un quadretto" % [
			most, limit, wrong, beyond, CAP_SECONDS, fullest_square(test)])


# Mille nemici sull'altra riva del primo guado, e il domatore fermo dietro una lingua d'acqua, dove la
# strada è più difficile. Nessuno cade: la folla si stringe attorno a lui, ma non uno sull'altro.
static func _pile_check(test: CanyonGameTest, shape: MapShape) -> void:
	var horde: Horde = test._horde
	var ford: Vector2 = shape.fords[0]
	var places: Dictionary[Vector2, float] = CanyonChecksHorde.tongues(shape, ford, PILE_TAMER)
	var tamer: Vector2 = shape.nearest_free(ford + Vector2.RIGHT * PILE_TAMER, false)
	for place: Vector2 in places:
		if places[place] > places.get(tamer, 0.0):
			tamer = place
	var dice := RandomNumberGenerator.new()
	dice.seed = SEED
	# Uno per unità quadrata, nel mezzo cerchio dell'altra riva.
	var reach: float = sqrt(PILE_COUNT * 2.0 / PI)
	var starts: Array[Vector2] = []
	for k: int in CanyonChecksHorde.PLACE_TRIES:
		var p: Vector2 = ford + Vector2.from_angle(dice.randf_range(0.0, TAU)) * reach * sqrt(dice.randf())
		if shape.is_free(p, false) and CanyonChecksHorde._stream_between(shape, p, tamer) % 2 == 1:
			starts.append(p)
			if starts.size() == PILE_COUNT:
				break
	# Stesso caso, strada da cercare da capo e una mappa che non ricorda le rive già toccate
	# (MapShape.pushed_free): il numero non dipende dai gruppi fatti prima.
	seed(SEED)
	horde.map_shape = shape.duplicate()
	horde._field = null
	CanyonChecksHorde._send(horde, tamer, starts, false)
	var most := Vector3i.ZERO
	var steps := PackedStringArray()
	for second: int in roundi(PILE_SECONDS):
		for frame: int in roundi(1.0 / STEP):
			horde._process(STEP)
		if (second + 1) % PILE_EVERY == 0:
			steps.append(str(fullest_square(test)))
			if fullest(horde).z > most.z:
				most = fullest(horde)
			await test._frames(1)
	horde.map_shape = shape
	test._check("la folla ferma al guado non si ammucchia", horde._count == PILE_COUNT and most.z <= PILE_MOST,
			"al più %d in un quadretto da 1, in (%d, %d); ogni %d secondi: %s; %d nemici, domatore in %s" % [
			most.z, most.x, most.y, PILE_EVERY, " ".join(steps), horde._count, tamer.round()])
