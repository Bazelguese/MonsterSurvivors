class_name CanyonChecksElites
extends RefCounted
## Controlli del passo K4a di docs/PIANO_CANYON.md: gli élite e gli ostacoli. Chi salta (fuoco)
## passa sopra la pietra e atterra dove può stare, chi carica (metallo) si ferma contro
## l'ostacolo, e l'area segnata a terra dice già l'arrivo vero. Chi è battuto o va a terra dove
## non si cammina finisce a riva, scivolandoci mentre cade.
## Li lancia scripts/ui/canyon_game_test.gd, a partita cominciata. Tutto il resto è fermo: il
## tempo dell'orda e degli attacchi lo fa andare il controllo, nell'ordine della partita.

## Quanti sono: li somma expected() di canyon_game_test.gd.
const CHECKS: int = 17
const STEP: float = 1.0 / 60.0
## I posti con un ostacolo fra élite e domatore: quanti sul torrente e quanti sulle rocce.
const WATER_PLACES: int = 4
const ROCK_PLACES: int = 8
## Quanto l'élite parte lontano dall'ostacolo (più della strada che serve a una carica), e quanto
## ne sta lontano il domatore.
const RUN_UP: float = 1.2
const TAMER_AWAY: float = 0.6
const NEAR: float = 0.001
## Quanto si aspetta al massimo un attacco (secondi): il preavviso e un po'.
const LIMIT: float = 3.0
## A che punto del volo l'élite è battuto, mandato a terra o stordito.
const MOMENTS: Array[float] = [0.2, 0.4, 0.6, 0.8]
## La cima si cerca a un punto per cella: fra due punti la pietra può essere più alta di tanto.
const PEAK_LOOSE: float = 0.1
const TOUGH: float = 1000000.0
## Quanto può spostarsi il disegno in un fotogramma: questa parte dello scivolare (la caduta dura
## 17 fotogrammi) e un po'; e quanto può scendere. Di più è un salto di posto.
const SLIDE_PART: float = 0.12
const SLIDE_LOOSE: float = 0.05
const DROP_LOOSE: float = 0.6
## Per quanto si guarda chi è caduto (secondi): più della caduta.
## Per quanto l'orda porta l'élite contro l'ostacolo (secondi), e quanti nemici ha attorno la
## seconda volta.
const PRESS_SECONDS: float = 20.0
const CROWD: int = 25
const SEED: int = 31
const FALL_SECONDS: float = 0.6
const WALK_SPEED: float = 5.0


## Un posto: l'élite da una parte, il domatore dall'altra, l'ostacolo in mezzo.
class Place:
	var from: Vector2
	var middle: Vector2
	var beyond: Vector2
	var rock: bool

	func _init(shape: MapShape, at: Vector2, way: Vector2, on_rock: bool) -> void:
		middle = at
		from = CanyonChecksLeaps._first_free(shape, at, -way) - way * RUN_UP
		beyond = CanyonChecksLeaps._first_free(shape, at, way) + way * TAMER_AWAY
		rock = on_rock


## Quello che gli attacchi hanno annunciato.
class Heard:
	var warned: Array[PackedVector2Array] = []
	var landed: Array[PackedVector2Array] = []
	var hits: int = 0
	var charges := PackedFloat32Array()  # quanta strada fa ogni carica annunciata

	func on_telegraphed(_attack: int, _elite: int, technique: TechniqueData, _shape: TechniqueData.Shape, a: PackedVector2Array, b: PackedVector2Array, _size: float, _seconds: float) -> void:
		warned.append(_ends(technique, a, b))
		if technique.effect == TechniqueData.Effect.DASH:
			charges.append(a[0].distance_to(b[0]))

	func on_landed(_attack: int, _elite: int, technique: TechniqueData, _shape: TechniqueData.Shape, a: PackedVector2Array, b: PackedVector2Array, _size: float, _color: Color, hit_tamer: bool) -> void:
		landed.append(_ends(technique, a, b))
		hits += int(hit_tamer)

	func clear() -> void:
		warned.clear()
		landed.clear()
		charges.clear()
		hits = 0

	# Da dove, e fin dove arriva chi attacca.
	func _ends(technique: TechniqueData, a: PackedVector2Array, b: PackedVector2Array) -> PackedVector2Array:
		return PackedVector2Array([a[0], a[0] if technique.effect == TechniqueData.Effect.LEAP_AND_BURN else b[0]])


static var _heard: Heard


static func run(test: CanyonGameTest) -> void:
	RenderingServer.render_loop_enabled = false
	await test._frames(2)
	var modes: Dictionary[Node, Node.ProcessMode] = {}
	for node: Node in test.get_node(^"Main").get_children():
		modes[node] = node.process_mode
		node.process_mode = Node.PROCESS_MODE_DISABLED
	var horde: Horde = test._horde
	var attacks: EliteAttacks = test.get_node(^"Main/EliteAttacks")
	var pact: PactSystem = test.get_node(^"Main/PactSystem")
	var tamer: Vector2 = horde._tamer_pos
	# Nessuno perde vita, prende esperienza o rallenta il gioco per quello che succede qui.
	var muted: Array[Dictionary] = []
	for loud: Signal in [attacks.tamer_hit, attacks.monster_struck, horde.elite_defeated, horde.enemies_defeated, horde.enemies_defeated_by, horde.tamer_hit]:
		for link: Dictionary in loud.get_connections():
			if (link["callable"] as Callable).get_object() != pact:
				loud.disconnect(link["callable"])
				muted.append(link)
	_heard = Heard.new()
	attacks.attack_telegraphed.connect(_heard.on_telegraphed)
	attacks.attack_landed.connect(_heard.on_landed)
	horde._field = null

	var shape: MapShape = horde.map_shape
	var places: Array[Place] = _places(shape)
	_same_point_checks(test, attacks, shape, places)
	_arc_checks(test, attacks, shape, places)
	_waiting_check(test, attacks, shape, places)
	_no_room_check(test, attacks, shape, places)
	_areas_check(test, attacks, shape, places)
	_stunned_check(test, attacks, shape, places)
	_fallen_checks(test, attacks, shape, places)
	_burnt_check(test, attacks, shape, places)
	_floating_checks(test, attacks, shape, pact)
	_common_check(test, shape)
	_no_map_check(test, attacks, shape, places)

	test._empty_horde()
	attacks.on_elites_changed([], [], [], [], [], [], [], [], [])
	attacks.attack_telegraphed.disconnect(_heard.on_telegraphed)
	attacks.attack_landed.disconnect(_heard.on_landed)
	_heard = null
	for link: Dictionary in muted:
		(link["signal"] as Signal).connect(link["callable"], link["flags"])
	horde._field = null
	_tamer_at(test, attacks, tamer, Vector2.ZERO)
	pact.on_tamer_position_changed(test._tamer.global_position)
	for node: Node in modes:
		node.process_mode = modes[node]
	RenderingServer.render_loop_enabled = true
	await test._frames(2)


# --- L'arrivo -------------------------------------------------------------------------

# In ogni posto, col domatore che corre verso l'ostacolo: l'area, il viaggio e il colpo finiscono
# nello stesso punto, dove l'élite può stare. La carica non passa di là, e là non fa male.
static func _same_point_checks(test: CanyonGameTest, attacks: EliteAttacks, shape: MapShape, places: Array[Place]) -> void:
	var horde: Horde = test._horde
	test._check("i posti con un ostacolo in mezzo ci sono tutti", places.size() == WATER_PLACES + ROCK_PLACES, "%d" % places.size())
	for effect: TechniqueData.Effect in [TechniqueData.Effect.LEAP_AND_BURN, TechniqueData.Effect.DASH]:
		var leap: bool = effect == TechniqueData.Effect.LEAP_AND_BURN
		var good: int = 0
		var pulled: int = 0  # il punto mirato era dentro l'ostacolo
		var beyond_hits: int = 0
		var inside: int = 0  # fotogrammi su un punto vietato, fuori dal volo
		var wrong := PackedStringArray()
		for place: Place in places:
			_begin(test, attacks, _mover(horde, effect), place, true)
			var aimed: Vector2 = Vector2.INF
			var run: float = 0.0
			for frame: int in roundi(LIMIT / STEP):
				_step(horde, attacks)
				if aimed == Vector2.INF and not _heard.warned.is_empty():
					aimed = attacks._tamer_pos + attacks._tamer_velocity * _mover(horde, effect).elite_aim_lead_seconds
					run = horde._pos[0].distance_to(_heard.warned[0][1])
				inside += int(not shape.is_free(horde._pos[0], false) and (not leap or not horde._is_airborne(0)))
				if not _heard.landed.is_empty():
					break
			if _heard.landed.is_empty():
				wrong.append("%s: non è partito" % place.middle.round())
				continue
			pulled += int(not shape.is_free(aimed, false))
			beyond_hits += _heard.hits
			var end: Vector2 = _heard.warned[0][1]
			var off: float = maxf(end.distance_to(_heard.landed[0][1]), end.distance_to(horde._pos[0]))
			if off <= NEAR and run > NEAR and shape.is_free(end, false):
				good += 1
			else:
				wrong.append("%s: scarto %.3f, arrivo %s" % [place.middle.round(), off, "libero" if shape.is_free(end, false) else "vietato"])
		var what: String = "salta" if leap else "carica"
		test._check("l'élite che %s arriva dove dice l'area, e lì può stare" % what, not places.is_empty() and good == places.size() and pulled > 0,
				"%d su %d, %d mirati dentro l'ostacolo %s" % [good, places.size(), pulled, "; ".join(wrong)])
		if not leap:
			test._check("e la carica si ferma contro l'ostacolo", good > 0 and inside == 0 and beyond_hits == 0,
					"%d fotogrammi dentro, %d colpi al domatore dall'altra parte" % [inside, beyond_hits])


# In volo sopra la pietra i piedi stanno sopra la cima, del margine; sopra l'acqua l'arco è
# quello di sempre.
static func _arc_checks(test: CanyonGameTest, attacks: EliteAttacks, shape: MapShape, places: Array[Place]) -> void:
	var horde: Horde = test._horde
	var kind: EnemyData = _mover(horde, TechniqueData.Effect.LEAP_AND_BURN)
	# Lo stesso margine dei balzi della squadra.
	var margin: float = test._squad.config.obstacle_leap_clearance
	var crossed: int = 0
	var over: int = 0
	var low: int = 0
	var closest: float = INF
	var usual: float = 0.0
	var watched: int = 0
	for place: Place in places:
		_begin(test, attacks, kind, place, false)
		var here: int = 0
		for frame: int in roundi(LIMIT / STEP):
			_step(horde, attacks)
			if not _heard.landed.is_empty():
				break
			if not horde._is_airborne(0):
				continue
			var lift: float = horde._elite_lift(0)
			if not place.rock:
				var move: Array = horde._elite_moves[horde._elite_id[0]]
				usual = maxf(usual, absf(lift - sin(PI * move[4] / move[3]) * kind.elite_techniques[0].leap_height))
				watched += 1
			elif CanyonChecksLeaps.on_rock(shape, horde._pos[0]):
				var above: float = lift - (shape.roof_at(horde._pos[0]) - shape.height_at(horde._pos[0]))
				here += 1
				closest = minf(closest, above)
				low += int(above < margin - PEAK_LOOSE)
		over += here
		crossed += int(here > 0)
	test._check("il salto passa sopra la pietra col suo margine, a ogni fotogramma", crossed == ROCK_PLACES and low == 0,
			"%d salti sopra una roccia, %d fotogrammi, %d troppo bassi; il più vicino %.3f sopra la cima" % [crossed, over, low, closest])
	test._check("e sopra l'acqua è alto come sempre", watched > 0 and usual < NEAR, "%d fotogrammi, scarto %.4f" % [watched, usual])


# Finché aspetta di saltare vale la regola di tutti; passa sopra gli ostacoli solo quando parte.
static func _waiting_check(test: CanyonGameTest, attacks: EliteAttacks, shape: MapShape, places: Array[Place]) -> void:
	var horde: Horde = test._horde
	var kept: int = 0
	var flown: int = 0
	for place: Place in places:
		_begin(test, attacks, _mover(horde, TechniqueData.Effect.LEAP_AND_BURN), place, false)
		while _heard.warned.is_empty():
			_step(horde, attacks)
		horde._pos[0] = place.middle
		_step(horde, attacks)
		kept += int(horde._elite_moves.size() == 1 and shape.is_free(horde._pos[0], false))
		while _heard.landed.is_empty():
			_step(horde, attacks)
			if _heard.landed.is_empty() and not shape.is_free(horde._pos[0], false):
				flown += 1
				break
	test._check("l'élite passa sopra gli ostacoli solo da quando parte", kept == places.size() and flown == places.size(),
			"%d tenuti fuori mentre aspettano, %d sopra l'ostacolo in volo, su %d" % [kept, flown, places.size()])


# Il domatore sta fermo dall'altra parte e l'orda ci porta l'élite, da solo e in mezzo alla folla:
# contro l'ostacolo, dove una carica farebbe troppo poca strada, non carica.
static func _no_room_check(test: CanyonGameTest, attacks: EliteAttacks, shape: MapShape, places: Array[Place]) -> void:
	var horde: Horde = test._horde
	var least: float = attacks.config.min_charge_run
	var charges: int = 0
	var short := PackedStringArray()
	var held := PackedInt32Array()  # da solo e nella folla: in quanti posti ha aspettato
	seed(SEED)
	for crowd: int in [0, CROWD]:
		var waited: int = 0
		for place: Place in places:
			_begin(test, attacks, _mover(horde, TechniqueData.Effect.DASH), place, false)
			horde._field = null
			if crowd > 0:
				horde.spawn(crowd, CanyonChecksHorde._kind(horde, false))
			for i: int in range(1, horde._count):
				horde._pos[i] = shape.nearest_free(place.from + Vector2.from_angle(i) * 1.5, false)
				horde._hp[i] = TOUGH
				horde._attack_damage[i] = 0.0
			var waits: bool = false
			for frame: int in roundi(PRESS_SECONDS / STEP):
				_step(horde, attacks)
				var state: Dictionary = attacks._elites[horde._elite_id[0]]
				waits = waits or (state["attack"] < 0 and state["cooldown"] <= 0.0)
			waited += int(waits)
			charges += _heard.charges.size()
			for run: float in _heard.charges:
				if run < least:
					short.append("%.3f" % run)
		held.append(waited)
	horde._field = null
	test._check("chi non ha spazio per caricare non carica sul posto", least > 0.0 and charges > 0 and short.is_empty() and held[0] > 0 and held[1] > 0,
			"%d cariche annunciate, %d con meno di %.1f di strada: %s; ha aspettato in %d posti da solo e %d nella folla, su %d" % [
			charges, short.size(), least, " ".join(short), held[0], held[1], places.size()])


# Gli attacchi che non spostano l'élite: i cerchi restano dove sono mirati, linee e coni passano
# sopra rocce e acqua, e si fermano solo al bordo.
static func _areas_check(test: CanyonGameTest, attacks: EliteAttacks, shape: MapShape, places: Array[Place]) -> void:
	var circles: int = 0
	var longs: int = 0
	var wrong := PackedStringArray()
	for kind: EnemyData in test._horde.enemy_types:
		if not kind.elite:
			continue
		for technique: TechniqueData in kind.elite_techniques:
			if technique.effect in [TechniqueData.Effect.LEAP_AND_BURN, TechniqueData.Effect.DASH, TechniqueData.Effect.DASH_AND_BURN]:
				continue
			for place: Place in places:
				var state: Dictionary = {"kind": kind}
				attacks._aim(state, technique, place.from, place.middle)
				var a: PackedVector2Array = state["a"]
				var b: PackedVector2Array = state["b"]
				attacks.set(&"map_shape", null)
				attacks._aim(state, technique, place.from, place.middle)
				attacks.set(&"map_shape", shape)
				var right: bool = a == state["a"]
				if state["shape"] == TechniqueData.Shape.CIRCLE:
					circles += 1
					right = right and b == state["b"]
				else:
					longs += 1
					right = right and b[0].distance_to(shape.clipped(state["a"][0], state["b"][0])) <= NEAR
				if not right:
					wrong.append("%s in %s" % [technique.display_name, place.middle.round()])
	test._check("le aree degli altri attacchi non le tagliano né acqua né rocce", circles > 0 and longs > 0 and wrong.is_empty(),
			"%d cerchi, %d linee e coni; sbagliati %d %s" % [circles, longs, wrong.size(), ", ".join(wrong.slice(0, 4))])


# --- Chi non arriva -------------------------------------------------------------------

# Stordito a metà salto: il colpo si perde, e alla fine di ogni fotogramma o è in volo o sta dove può.
static func _stunned_check(test: CanyonGameTest, attacks: EliteAttacks, shape: MapShape, places: Array[Place]) -> void:
	var horde: Horde = test._horde
	var stopped: int = 0
	var over: int = 0
	var wrong: int = 0
	var jumps: int = 0
	for place: Place in places:
		for moment: float in MOMENTS:
			_fly_to(test, attacks, place, moment)
			horde._status[0] |= Horde.STATUS_STUN
			horde._stun_left[0] = FALL_SECONDS * 2.0
			over += int(not shape.is_free(horde._pos[0], false))
			# Il fotogramma in cui si ferma è ancora di volo.
			_step(horde, attacks)
			wrong += int(not horde._is_airborne(0) and not shape.is_free(horde._pos[0], false))
			_tamer_at(test, attacks, _far(shape, place), Vector2.ZERO)
			var last: Vector3 = _drawn(horde, 0)
			var way: float = Vector2(last.x, last.z).distance_to(horde._pos[0])
			for frame: int in roundi(FALL_SECONDS / STEP):
				_step(horde, attacks)
				wrong += int(not horde._is_airborne(0) and not shape.is_free(horde._pos[0], false))
				var now: Vector3 = _drawn(horde, 0)
				jumps += int(_too_far(last, now, way))
				last = now
			stopped += int(_heard.landed.is_empty() and horde._elite_moves.is_empty())
	var cases: int = places.size() * MOMENTS.size()
	test._check("stordito a metà salto l'élite non resta dove non può", stopped == cases and over > 0 and wrong == 0 and jumps == 0,
			"%d fermati su %d, %d sopra un ostacolo; %d fotogrammi dentro, %d salti di posto" % [stopped, cases, over, wrong, jumps])


# Battuto, o mandato a terra, a metà salto: il corpo finisce dove si cammina, e ci scivola.
static func _fallen_checks(test: CanyonGameTest, attacks: EliteAttacks, shape: MapShape, places: Array[Place]) -> void:
	var horde: Horde = test._horde
	for beaten: bool in [true, false]:
		var fallen: int = 0
		var over: int = 0
		var body_in: int = 0
		var feet_in: int = 0
		var jumps: int = 0
		var off: float = 0.0
		var farthest: float = 0.0
		for place: Place in places:
			for moment: float in MOMENTS:
				_fly_to(test, attacks, place, moment)
				var at: Vector2 = horde._pos[0]
				over += int(not shape.is_free(at, false))
				_beat(horde, 0) if beaten else _knock_down(horde, 0)
				# Il domatore si toglie: chi non è battuto non gli sta addosso, e lui lo sposterebbe.
				_tamer_at(test, attacks, _far(shape, place), Vector2.ZERO)
				var last: Vector3 = _drawn(horde, 0)
				for frame: int in roundi(FALL_SECONDS / STEP):
					_step(horde, attacks)
					feet_in += int(not shape.is_free(horde._pos[0], false))
					body_in += int(not shape.is_free(horde._lying_center(0), false))
					var now: Vector3 = _drawn(horde, 0)
					jumps += int(_too_far(last, now, at.distance_to(horde._pos[0])))
					last = now
				fallen += int(horde._state[0] == Horde.STATE_DOWNED and horde._elite_moves.is_empty() and _heard.landed.is_empty())
				off = maxf(off, Vector2(last.x, last.z).distance_to(horde._pos[0]))
				farthest = maxf(farthest, at.distance_to(horde._pos[0]))
		var cases: int = places.size() * MOMENTS.size()
		test._check("%s a metà salto l'élite finisce dove si cammina, scivolandoci" % ("battuto" if beaten else "mandato a terra"),
				fallen == cases and over > 0 and body_in == 0 and feet_in == 0 and jumps == 0 and off < NEAR * 10.0,
				"%d su %d, %d sopra un ostacolo; fotogrammi col corpo dentro %d, coi piedi %d; %d salti di posto, alla fine a %.3f; spostati al più di %.2f" % [
				fallen, cases, over, body_in, feet_in, jumps, off, farthest])


# Finito dalla bruciatura mentre un gorgo tira verso l'ostacolo: il corpo resta dove si è steso.
static func _burnt_check(test: CanyonGameTest, attacks: EliteAttacks, shape: MapShape, places: Array[Place]) -> void:
	var horde: Horde = test._horde
	var burnt: int = 0
	var inside: int = 0
	for place: Place in places:
		_begin(test, attacks, _mover(horde, TechniqueData.Effect.DASH), place, false)
		attacks._elites[horde._elite_id[0]]["cooldown"] = LIMIT * 10.0
		horde._pos[0] = shape.reached(place.from, place.middle, false)
		horde._pulls = [[place.middle, RUN_UP * 10.0, 6.0, 0, null, 1, 0, 0.0]]
		horde._hp[0] = 0.01
		horde._status[0] |= Horde.STATUS_BURN
		horde._burn_left[0] = LIMIT
		horde._burn_dps[0] = TOUGH
		for frame: int in roundi(FALL_SECONDS / STEP):
			_step(horde, attacks)
			inside += int(not shape.is_free(horde._lying_center(0), false) or not shape.is_free(horde._pos[0], false))
		burnt += int(horde._is_defeated_elite(0))
		horde._pulls = []
	test._check("e così chi finisce bruciato mentre un gorgo lo tira nell'ostacolo", burnt == places.size() and inside == 0,
			"%d bruciati su %d, %d fotogrammi dentro" % [burnt, places.size(), inside])


# Un élite che fluttua battuto sopra l'acqua: il corpo è a riva, e il domatore che ci arriva a
# piedi dalla riva più vicina può fare il patto.
static func _floating_checks(test: CanyonGameTest, attacks: EliteAttacks, shape: MapShape, pact: PactSystem) -> void:
	var horde: Horde = test._horde
	var beaten: int = 0
	var ashore: int = 0
	var jumps: int = 0
	var offered: int = 0
	var small: int = 0
	var opened: bool = false
	for kind: EnemyData in horde.enemy_types:
		if not kind.elite or not kind.is_floating():
			continue
		for spot: CanyonChecksHorde.Push in CanyonChecksHorde._afloat(shape):
			for side: float in [-1.0, 1.0]:
				_alone(test, attacks, kind, spot.from)
				# Da che parte sta il domatore decide da che parte cade.
				_tamer_at(test, attacks, spot.from + Vector2(side * 9.0, 0.0), Vector2.ZERO)
				attacks._elites[horde._elite_id[0]]["cooldown"] = LIMIT * 10.0
				_step(horde, attacks)
				beaten += int(not shape.is_free(horde._pos[0], false))
				var at: Vector2 = horde._pos[0]
				var last: Vector3 = _drawn(horde, 0)
				# Il corpo cade dalla parte opposta al domatore: la riva è quella più vicina a lui.
				var bank: Vector2 = shape.nearest_free(at - Vector2(side * horde._kind_draw_half[horde._type[0]], 0.0), false)
				_beat(horde, 0)
				for frame: int in roundi(FALL_SECONDS / STEP):
					_step(horde, attacks)
					var now: Vector3 = _drawn(horde, 0)
					jumps += int(_too_far(last, now, at.distance_to(horde._pos[0])))
					last = now
				var body: Vector2 = horde._lying_center(0)
				ashore += int(shape.is_free(body, false) and shape.is_free(horde._pos[0], false))
				# Il patto si apre quando è tornato piccolo, dove stava il corpo: anche lì è a riva.
				for frame: int in roundi(LIMIT / STEP):
					if not horde._is_returning(0):
						break
					_step(horde, attacks)
				body = horde._lying_center(0)
				small += int(shape.is_free(body, false))
				var tamer: Vector2 = bank
				for frame: int in roundi(LIMIT / STEP):
					pact.on_tamer_position_changed(Vector3(tamer.x, 0.0, tamer.y))
					pact._process(STEP)
					if pact.prompt_id() >= 0:
						break
					tamer = shape.stepped(tamer, tamer.move_toward(body, WALK_SPEED * STEP), false)
				offered += int(pact.prompt_id() == horde._elite_id[0])
				if not opened and pact.prompt_id() >= 0:
					pact._open(pact.prompt_id())
					opened = pact.is_open()
					pact.on_declined()
	test._check("un élite che fluttua, battuto sull'acqua, finisce a riva scivolandoci", beaten > 0 and ashore == beaten and jumps == 0,
			"%d a riva su %d, %d salti di posto" % [ashore, beaten, jumps])
	test._check("e il patto si fa arrivando a piedi dalla riva più vicina", beaten > 0 and offered == beaten and small == beaten and opened, "%d su %d, %d piccoli a riva" % [offered, beaten, small])


# Un nemico normale che fluttua va a terra sopra l'acqua, anche mentre lo respingono: sta a riva
# finché è steso, e da lì si rialza.
static func _common_check(test: CanyonGameTest, shape: MapShape) -> void:
	var horde: Horde = test._horde
	var spots: Array[CanyonChecksHorde.Push] = CanyonChecksHorde._afloat(shape)
	test._empty_horde()
	horde._tamer_pos = shape.start
	horde.spawn(spots.size(), CanyonChecksHorde._kind(horde, true))
	for i: int in horde._count:
		horde._pos[i] = spots[i].from
		horde._hp[i] = TOUGH
		horde._attack_damage[i] = 0.0
	horde._process(STEP)
	var over: int = 0
	var starts := PackedVector2Array()
	var last: Array[Vector3] = []
	for i: int in horde._count:
		over += int(not shape.is_free(horde._pos[i], false))
		starts.append(horde._pos[i])
		last.append(_drawn(horde, i))
		_knock_down(horde, i)
		if i % 2 == 1:
			horde._knock[i] = shape.nearest_free(spots[i].from, false).direction_to(spots[i].from) * 3.0
	var wet: int = 0
	var jumps: int = 0
	var risen: int = 0
	var up := PackedByteArray()
	up.resize(horde._count)
	for frame: int in roundi((horde._knockdown_seconds + 0.2) / STEP):
		horde._process(STEP)
		for i: int in horde._count:
			if up[i] == 1:
				continue
			wet += int(not shape.is_free(horde._pos[i], false))
			var now: Vector3 = _drawn(horde, i)
			jumps += int(_too_far(last[i], now, starts[i].distance_to(horde._pos[i])))
			last[i] = now
			if horde._state[i] != Horde.STATE_DOWNED:
				up[i] = 1
				risen += 1
	test._check("un nemico che fluttua, steso sull'acqua, sta a riva e si rialza da lì", over > 1 and over == horde._count and risen == over
			and wet == 0 and jumps == 0, "%d sull'acqua, %d rialzati; %d volte in acqua, %d salti di posto" % [over, risen, wet, jumps])


# --- Senza mappa ----------------------------------------------------------------------

# Niente mappa: si arriva dove si è mirato, con l'arco di sempre, e chi è battuto resta dov'è.
static func _no_map_check(test: CanyonGameTest, attacks: EliteAttacks, shape: MapShape, places: Array[Place]) -> void:
	var horde: Horde = test._horde
	horde.map_shape = null
	attacks.set(&"map_shape", null)
	horde._field = null
	var leap: EnemyData = _mover(horde, TechniqueData.Effect.LEAP_AND_BURN)
	var off: float = 0.0
	var arc: float = 0.0
	var moved: float = 0.0
	for place: Place in places:
		_begin(test, attacks, leap, place, false)
		while _heard.landed.is_empty():
			_step(horde, attacks)
			if horde._is_airborne(0):
				var move: Array = horde._elite_moves[horde._elite_id[0]]
				arc = maxf(arc, absf(horde._elite_lift(0) - sin(PI * clampf(move[4] / move[3], 0.0, 1.0)) * leap.elite_techniques[0].leap_height))
		off = maxf(off, horde._pos[0].distance_to(place.beyond))
		_begin(test, attacks, _mover(horde, TechniqueData.Effect.DASH), place, false)
		while _heard.landed.is_empty():
			_step(horde, attacks)
		off = maxf(off, absf(_heard.warned[0][0].distance_to(horde._pos[0]) - _mover(horde, TechniqueData.Effect.DASH).elite_techniques[0].attack_range))
		_fly_to(test, attacks, place, 0.5)
		var at: Vector2 = horde._pos[0]
		_beat(horde, 0)
		for frame: int in 10:
			_step(horde, attacks)
			moved = maxf(moved, maxf(at.distance_to(horde._pos[0]), absf(_drawn(horde, 0).x - at.x)))
	horde.map_shape = shape
	attacks.set(&"map_shape", shape)
	horde._field = null
	test._empty_horde()
	test._check("senza mappa gli élite fanno come sempre", off <= NEAR and arc == 0.0 and moved <= NEAR,
			"arrivo a %.4f, arco %.4f, battuti spostati di %.4f" % [off, arc, moved])


# --- Aiuti ----------------------------------------------------------------------------

# Dodici posti sparsi: il torrente lontano dai guadi, poi la parete e i massi, dritti e di sbieco.
static func _places(shape: MapShape) -> Array[Place]:
	var places: Array[Place] = []
	var waters: Array[CanyonChecksHorde.Push] = CanyonChecksHorde._crossings(shape)
	for k: int in WATER_PLACES if not waters.is_empty() else 0:
		var push: CanyonChecksHorde.Push = waters[k * waters.size() / WATER_PLACES]
		var way: Vector2 = push.from.direction_to(push.target)
		places.append(Place.new(shape, (push.from + push.target) * 0.5, way if k % 2 == 0 else -way, false))
	var rocks: Array[PackedVector2Array] = CanyonChecksLeaps._crossings(shape)
	for k: int in ROCK_PLACES if not rocks.is_empty() else 0:
		var ends: PackedVector2Array = rocks[k * rocks.size() / ROCK_PLACES]
		places.append(Place.new(shape, (ends[0] + ends[1]) * 0.5, ends[0].direction_to(ends[1]), true))
	return places


# La specie dell'élite la cui prima mossa lo sposta così.
static func _mover(horde: Horde, effect: TechniqueData.Effect) -> EnemyData:
	for kind: EnemyData in horde.enemy_types:
		if kind.elite and not kind.elite_techniques.is_empty() and kind.elite_techniques[0].effect == effect:
			return kind
	return null


# Un élite solo, in un punto.
static func _alone(test: CanyonGameTest, attacks: EliteAttacks, kind: EnemyData, at: Vector2) -> void:
	var horde: Horde = test._horde
	test._empty_horde()
	horde._elite_moves.clear()
	horde._elite_holds.clear()
	attacks.on_elites_changed([], [], [], [], [], [], [], [], [])
	_heard.clear()
	horde.on_elite_requested(kind)
	horde._pos[0] = at
	horde._attack_damage[0] = 0.0
	attacks._elites[horde._elite_id[0]]["pos"] = at


# L'élite pronto ad attaccare e il domatore dall'altra parte, fermo o in corsa verso l'ostacolo.
static func _begin(test: CanyonGameTest, attacks: EliteAttacks, kind: EnemyData, place: Place, running: bool) -> void:
	_alone(test, attacks, kind, place.from)
	attacks._elites[test._horde._elite_id[0]]["cooldown"] = 0.0
	var pace: Vector2 = (place.middle - place.beyond) / kind.elite_aim_lead_seconds if running else Vector2.ZERO
	_tamer_at(test, attacks, place.beyond, pace)


static func _tamer_at(test: CanyonGameTest, attacks: EliteAttacks, at: Vector2, pace: Vector2) -> void:
	test._horde._tamer_pos = at
	attacks._tamer_pos = at
	attacks._last_tamer_pos = at - pace * STEP


# Un punto lontano dall'ostacolo, dalla parte del domatore.
static func _far(shape: MapShape, place: Place) -> Vector2:
	return shape.nearest_free(place.middle + place.middle.direction_to(place.beyond) * 15.0, false)


# Un fotogramma di gioco, nell'ordine della partita.
static func _step(horde: Horde, attacks: EliteAttacks) -> void:
	horde._process(STEP)
	attacks._process(STEP)


# L'élite di fuoco in volo, a quel punto della strada.
static func _fly_to(test: CanyonGameTest, attacks: EliteAttacks, place: Place, share: float) -> void:
	var horde: Horde = test._horde
	_begin(test, attacks, _mover(horde, TechniqueData.Effect.LEAP_AND_BURN), place, false)
	for frame: int in roundi(LIMIT / STEP):
		_step(horde, attacks)
		if horde._is_airborne(0):
			var move: Array = horde._elite_moves[horde._elite_id[0]]
			if move[4] >= move[3] * share:
				return


static func _beat(horde: Horde, i: int) -> void:
	horde._apply_damage(i, TOUGH * 10.0, 0, false, 1.0, false)


# A terra col colpo che lo manda a terra davvero: la sua debolezza, e per l'élite l'ultima tacca.
static func _knock_down(horde: Horde, i: int) -> void:
	horde._stagger[i] = maxi(horde._kind_stagger_hits[horde._type[i]] - 1, 0)
	horde._apply_damage(i, 0.01, horde._kind_weak_bits[horde._type[i]], true, 1.0, true)


# Dove si vede il nemico i: x e z dei piedi, y quanto è sollevato lungo il cartoncino.
static func _drawn(horde: Horde, i: int) -> Vector3:
	var b: int = i * Horde.STRIDE
	var center := Vector3(horde._buffer[b + 3], horde._buffer[b + 7], horde._buffer[b + 11])
	var foot: Vector3 = center - Vector3(horde._buffer[b + 1], horde._buffer[b + 5], horde._buffer[b + 9]) * 0.5
	var up: Vector3 = horde._quad_basis.y
	var high: float = foot.y / up.y
	foot -= up * high
	return Vector3(foot.x, high, foot.z)


# Vero se fra due fotogrammi il disegno è saltato: di più della sua parte dello scivolare, lungo in
# tutto `way`, o giù di colpo.
static func _too_far(before: Vector3, now: Vector3, way: float) -> bool:
	return Vector2(now.x - before.x, now.z - before.z).length() > way * SLIDE_PART + SLIDE_LOOSE or absf(now.y - before.y) > DROP_LOOSE
