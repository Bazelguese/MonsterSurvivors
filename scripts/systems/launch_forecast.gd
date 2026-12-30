class_name LaunchForecast
extends RefCounted
## Colpi legati: quello che serve a prevedere il lancio di una mossa in coda.
## La Squadra lo mette sulla copia che dà all'anteprima (TechniqueData.forecast);
## lo usano l'orda, per contare chi si prende, e la mira, per la misura vera.
## Le funzioni static sono regole che usano anche i lanci veri.

## Il centro di linee e coni: a metà, come quello che usa l'orda per chi colpisce.
const AIMED_SHARE: float = 0.5
## Ravage: "davanti" è il cono aperto di tanto per parte (quello di Third Eye);
## atterra poco prima della preda, e sceglie quella col gruppo più fitto attorno.
const POUNCE_HALF_ANGLE: float = deg_to_rad(35.0)
const POUNCE_SHORT: float = 1.2
const POUNCE_PACK: float = 1.6
const BEHIND_NEAR: float = 0.6
## Hothead: a che distanza dalla sua strada un nemico lo ferma.
const RUN_REACH: float = 0.8
## Hardheaded: quanto davanti al domatore sta il muro, e quanto dietro al muro sta il mostro.
const WALL_FROM_TAMER: float = 1.9
const WALL_DEPTH: float = 0.55

## Il posto della mossa nell'elenco della Squadra.
var slot: int = -1
## Chi la lancia, e da dove (se intanto le sue mosse in coda non lo spostano).
var monster: int = -1
var from: Vector2 = Vector2.ZERO
## Se chi la lancia fluttua (passa sopra l'acqua): lo chiede kept.
var floats: bool = false
## I numeri di fuori dalla raffica cambiati dalle alterazioni di Raffica.
var outside: Dictionary = {}
## Quanto allargano l'area batteria e Ardore, dopo i caratteri.
var area: float = 1.0
## Quanto vale il danno per quello che il mostro ha da parte adesso (ardore,
## battito, batteria, carica, fame) e per il domatore appena colpito.
var power: float = 1.0
## Third Eye: la fame che dà farà uscire il mostro dalla sua zona.
var leaves_zone: bool = false
## Riposte: il domatore è appena stato colpito.
var avenges: bool = false
## Le resistenze non contano: per la mossa, o perché il mostro è affilato (Whetstone).
var full_damage: bool = false
## Quello che la passiva del mostro cambia a questa mossa, da leggere ("" = niente).
var note: String = ""
## Perché non può partire, da leggere ("" = può): non ha abbastanza riserva (SquadGauges).
var why_not: String = ""
## Quanta riserva avrà quando parte, e se è piena.
var held: float = 0.0
var is_full: bool = false
## Vero se la riserva cambia il danno di questa mossa, anche se la mossa di suo non la usa.
var swings: bool = false
## Focus che la mossa ridarebbe adesso (Grim Visage: le prede che divora).
var returns: float = 0.0
## Quanta vita ridà adesso (parte della massima; 0 = non lo dice).
var heals: float = 0.0
## SCATTER: quanti colpi darà (0 = quelli della mossa).
var picks: int = 0
## CHAIN: quanti salti farà (0 = quelli della mossa).
var jumps: int = 0
## BALLOON: quanti rimbalzi farà (0 = quelli della mossa).
var bounces: int = 0
## Secondi di gioco fra un lancio della coda e il successivo.
var interval: float = 0.0


## La mossa coi numeri del suo lancio, cresciuta di scale: una copia, o lei
## stessa se non cambia niente (copiare costa).
func grown(move: TechniqueData, scale: float, config: LinksConfig) -> TechniqueData:
	if scale <= 1.0 and area == 1.0 and picks == 0 and jumps == 0 and bounces == 0:
		return move
	var copy: TechniqueData = move.duplicate()
	copy.origin = move.origin
	copy.eye_at = move.eye_at
	copy.prints = move.prints
	copy.is_lit = move.is_lit
	copy.circuit = move.circuit
	copy.laps = move.laps
	copy.second_cast = move.second_cast
	copy.bounces = bounces if bounces > 0 else copy.bounces
	copy.launch_growth = scale
	copy.chain_jumps = jumps if jumps > 0 else copy.chain_jumps
	copy.pick_count = more_seeds(move, picks, scale) if picks > 0 else copy.pick_count
	if scale > 1.0:
		LinkRules.grow(copy, outside, scale, config)
	match copy.shape:
		TechniqueData.Shape.LINE:
			copy.width *= area
		TechniqueData.Shape.CONE:
			copy.angle_degrees = minf(copy.angle_degrees * area, 360.0) if area != 1.0 else copy.angle_degrees
		_:
			copy.radius *= area
	return copy


## Make a Wish cresciuta (Apripista) porta più semi di quelli che spende: il suo cerchio è già
## tutto il campo.
static func more_seeds(move: TechniqueData, count: int, scale: float) -> int:
	return roundi(count * maxf(scale, 1.0)) if move.plants_seeds else count


## Dove finisce la mossa cresciuta, mirata da a a b: linee e coni più lunghi
## arrivano più lontano nella stessa direzione.
func far_end(move: TechniqueData, big: TechniqueData, a: Vector2, b: Vector2) -> Vector2:
	var usual: float = outside.get("attack_range", move.attack_range)
	if usual <= 0.0 or (big.shape != TechniqueData.Shape.LINE and big.shape != TechniqueData.Shape.CONE):
		return b
	return a + (b - a) * (big.attack_range / usual)


## I due punti veri di un lancio mirato da a a b, col mostro in at. Le senza mira
## partono dal mostro o dal domatore, lo scatto verso il domatore vale dove
## atterra, il lampo a catena sul primo nemico.
## prey = dove sono i nemici terrorizzati (Ravage gli salta addosso).
static func launch_points(move: TechniqueData, at: Vector2, tamer: Vector2, a: Vector2, b: Vector2, horde: Horde, prey: PackedVector2Array = PackedVector2Array()) -> PackedVector2Array:
	if move.helps_ally():
		# Chi è stato scelto: il punto lo dà già chi chiama.
		return PackedVector2Array([a, a])
	if move.shape == TechniqueData.Shape.NO_AIM:
		# Passi M21 e M22: l'onda con la Forma "parte dal domatore" (Ripple, Tremor).
		a = tamer if move.from_tamer else at
		b = a
	if move.goes_to_eye():
		# Crunch Time: sulla preda, dovunque sia. Deep Dive e Hall of Mirrors: sul banco.
		a = move.eye_at if move.eye_at.is_finite() else at
		return PackedVector2Array([a, a])
	if move.pounce_range > 0.0 and move.shape == TechniqueData.Shape.LINE:
		return pounced(move, at, a, b, prey)
	if move.wall_in_person:
		# Hardheaded: davanti al domatore, dalla parte del cursore.
		var way: Vector2 = a - tamer
		a = tamer + (way.normalized() if way.length_squared() > 0.0001 else Vector2.DOWN) * WALL_FROM_TAMER
		b = a
	if move.charges and horde != null:
		a = first_on_way(horde, at, a)
		b = a
	match move.effect:
		TechniqueData.Effect.DASH_TO_TAMER:
			# Atterra vicino al domatore, dalla parte in cui è il mostro.
			var side: Vector2 = at - tamer
			side = side.normalized() if side.length_squared() > 0.0001 else Vector2.UP
			a = tamer + side * move.dash_land_distance
			b = a
		TechniqueData.Effect.CHAIN:
			if horde != null and move.shape == TechniqueData.Shape.NO_AIM:
				var first: Vector2 = horde.nearest_enemy_position(at, move.attack_range)
				if first.is_finite():
					a = first
					b = first
	return PackedVector2Array([a, b])


## Dopo quanti secondi il colpo arriva. Hot Air (BALLOON): quando prende il primo sulla sua strada; gli altri
## rimbalzi vengono dopo, e la mossa seguente non li aspetta.
static func landing(move: TechniqueData, from: Vector2, points: PackedVector2Array, horde: Horde) -> float:
	if move.effect == TechniqueData.Effect.BALLOON and horde != null and move.dash_speed > 0.0:
		return points[0].distance_to(first_on_way(horde, points[0], points[1])) / move.dash_speed
	return move.landing_seconds(from, points[0])


## Il punto in cui una corsa dritta da from a to incontra il primo nemico (to = nessuno).
static func first_on_way(horde: Horde, from: Vector2, to: Vector2) -> Vector2:
	var length: float = from.distance_to(to)
	if length < 0.01:
		return to
	var way: Vector2 = (to - from) / length
	var along: float = 0.0
	while along < length:
		var spot: Vector2 = from + way * along
		var near: Vector2 = horde.nearest_enemy_position(spot, length - along + RUN_REACH)
		if not near.is_finite():
			return to
		var gap: float = near.distance_to(spot)
		if gap <= RUN_REACH and (near - spot).dot(way) >= -RUN_REACH * 0.5:
			return from + way * clampf((near - from).dot(way), 0.0, length)
		along += maxf(gap - RUN_REACH, 0.2)
	return to


## Ravage: i due punti del colpo se davanti ci sono nemici terrorizzati: parte da
## poco prima della preda e va nella sua direzione. Senza prede, quelli mirati.
static func pounced(move: TechniqueData, at: Vector2, a: Vector2, b: Vector2, prey: PackedVector2Array) -> PackedVector2Array:
	var aim: Vector2 = b - a
	if aim.length_squared() < 0.0001:
		return PackedVector2Array([a, b])
	var near: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in prey:
		var to: Vector2 = p - at
		if to.length_squared() > 0.0001 and to.length() <= move.pounce_range and absf(aim.angle_to(to)) <= POUNCE_HALF_ANGLE:
			near.append(p)
	var best: Vector2 = Vector2.INF
	var most: int = 0
	for p: Vector2 in near:
		var pack: int = 0
		for other: Vector2 in near:
			pack += int(other.distance_squared_to(p) <= POUNCE_PACK * POUNCE_PACK)
		if pack > most or (pack == most and at.distance_squared_to(p) < at.distance_squared_to(best)):
			most = pack
			best = p
	if most == 0:
		return PackedVector2Array([a, b])
	var way: Vector2 = (best - at).normalized()
	var land: Vector2 = at + way * maxf(at.distance_to(best) - POUNCE_SHORT, 0.0)
	return PackedVector2Array([land, land + way * aim.length()])


## I due punti veri di un lancio (quelli di launch_points), tenuti nella mappa: è
## l'unico posto in cui sta scritto quali punti si tagliano. Il mostro parte da at,
## che dopo un'altra mossa in coda non è più a, e floats dice se fluttua. Con shape
## vuoto restano quelli dati.
## Uno scatto finisce dove si ferma il mostro, sulla strada che fa davvero (da at a b);
## se at non è libero si parte dal punto libero più vicino. Chi salta, scava o torna dal domatore
## atterra sul punto libero più vicino; quello che si posa sta dove si arriva a
## piedi; le altre linee e i coni li ferma solo il bordo.
static func kept(move: TechniqueData, at: Vector2, a: Vector2, b: Vector2, shape: MapShape, floats: bool) -> PackedVector2Array:
	if shape == null:
		return PackedVector2Array([a, b])
	var long_shape: bool = move.shape == TechniqueData.Shape.LINE or move.shape == TechniqueData.Shape.CONE
	var landing: Vector2 = a
	match move.effect:
		TechniqueData.Effect.DASH, TechniqueData.Effect.DASH_AND_BURN, TechniqueData.Effect.ROLL:
			return PackedVector2Array([a, shape.nearest_free(b, floats) if move.passes_walls else shape.reached(at, b, floats)])
		TechniqueData.Effect.LEAP_AND_BURN, TechniqueData.Effect.BURROW, TechniqueData.Effect.DASH_TO_TAMER:
			landing = shape.reached(at, a, floats) if move.charges else shape.nearest_free(a, floats)
		_:
			# Un filo teso (Tripwire) è una linea: non si posa nel punto mirato.
			if move.pounce_range > 0.0 and long_shape:
				var ground: Vector2 = shape.nearest_free(a, floats)
				return PackedVector2Array([ground, shape.clipped(ground, ground + b - a)])
			if long_shape:
				return PackedVector2Array([a, shape.clipped(a, b)])
			# Latch On: dove salta il mostro lo decide on_latched; il morso resta dov'è il nemico.
			if move.effect == TechniqueData.Effect.TRAP or move.effect == TechniqueData.Effect.DECOY or move.summons_at_point():
				landing = shape.nearest_free(a, false)
	if move.hurl_range > 0.0 or move.lead_range > 0.0:
		return PackedVector2Array([a, a if b == a else shape.nearest_free(b, false)])
	return PackedVector2Array([landing, landing if b == a else b])


## Il punto mirato di un lancio (points = i suoi due punti veri): il centro delle
## mosse che non colpiscono (Perno).
static func aimed_point(points: PackedVector2Array) -> Vector2:
	return points[0].lerp(points[1], AIMED_SHARE)


## Un getto che va dietro al mostro (Full Throttle): verso il domatore, che ha alle spalle. Se è
## lì sopra (in sella), dalla parte opposta al cursore.
static func behind(at: Vector2, tamer: Vector2, cursor: Vector2) -> Vector2:
	var way: Vector2 = tamer - at if tamer.distance_to(at) > BEHIND_NEAR else at - cursor
	return way.normalized() if way.length_squared() > 0.0001 else Vector2.DOWN


## Dove si pianta chi fa da muro nel punto a: subito dietro, dalla parte del domatore.
static func behind_wall(tamer: Vector2, a: Vector2) -> Vector2:
	return a + (tamer - a).normalized() * WALL_DEPTH if a.distance_squared_to(tamer) > 0.0001 else a


## Dove arriva il mostro che ha lanciato la mossa da a a b (at se non lo sposta).
static func home_after(move: TechniqueData, at: Vector2, a: Vector2, b: Vector2) -> Vector2:
	match move.effect:
		TechniqueData.Effect.DASH, TechniqueData.Effect.DASH_AND_BURN, TechniqueData.Effect.ROLL:
			return b
		TechniqueData.Effect.DASH_TO_TAMER, TechniqueData.Effect.LEAP_AND_BURN, TechniqueData.Effect.BURROW, TechniqueData.Effect.CHASE:
			return a
	if move.pounce_range > 0.0 or move.latches or move.seeks_prey:
		return a
	if move.effect == TechniqueData.Effect.BALLOON:
		# Dove finiscono i rimbalzi non si sa: la strada che si mira.
		return b
	if move.wall_in_person:
		return a
	if move.step_forward > 0.0:
		return a + (b - a).normalized() * move.step_forward
	return at
