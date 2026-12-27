class_name LaunchForecast
extends RefCounted
## Colpi legati: quello che serve a prevedere il lancio di una mossa in coda.
## La Squadra lo mette sulla copia che dà all'anteprima (TechniqueData.forecast);
## lo usano l'orda, per contare chi si prende, e la mira, per la misura vera.
## Le funzioni static sono regole che usano anche i lanci veri.

## Il centro di linee e coni: a metà, come quello che usa l'orda per chi colpisce.
const AIMED_SHARE: float = 0.5

## Il posto della mossa nell'elenco della Squadra.
var slot: int = -1
## Chi la lancia, e da dove (se intanto le sue mosse in coda non lo spostano).
var monster: int = -1
var from: Vector2 = Vector2.ZERO
## Occhi sulle strisce: Third Eye si apre tutto attorno.
var opens_eyes: bool = false
## Se chi la lancia fluttua (passa sopra l'acqua): lo chiede kept.
var floats: bool = false
## I numeri di fuori dalla raffica cambiati dalle alterazioni di Raffica.
var outside: Dictionary = {}
## Quanto allargano l'area batteria, Ardore e Momento eroico, dopo i caratteri.
var area: float = 1.0
## Secondi di gioco fra un lancio della coda e il successivo.
var interval: float = 0.0


## La mossa coi numeri del suo lancio, cresciuta di scale: una copia, o lei
## stessa se non cambia niente (copiare costa).
func grown(move: TechniqueData, scale: float, config: LinksConfig) -> TechniqueData:
	if scale <= 1.0 and not opens_eyes and area == 1.0:
		return move
	var copy: TechniqueData = move.duplicate()
	copy.origin = move.origin
	copy.launch_growth = scale
	if scale > 1.0:
		LinkRules.grow(copy, outside, scale, config)
	if opens_eyes:
		copy.radius = copy.attack_range
		copy.shape = TechniqueData.Shape.NO_AIM
	match copy.shape:
		TechniqueData.Shape.LINE:
			copy.width *= area
		TechniqueData.Shape.CONE:
			copy.angle_degrees = minf(copy.angle_degrees * area, 360.0) if area != 1.0 else copy.angle_degrees
		_:
			copy.radius *= area
	return copy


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
static func launch_points(move: TechniqueData, at: Vector2, tamer: Vector2, all_around: bool, a: Vector2, b: Vector2, horde: Horde) -> PackedVector2Array:
	if move.helps_ally():
		# Chi è stato scelto: il punto lo dà già chi chiama.
		return PackedVector2Array([a, a])
	if move.shape == TechniqueData.Shape.NO_AIM or all_around:
		# Passi M21 e M22: l'onda con la Forma "parte dal domatore" (Ripple, Tremor).
		a = tamer if move.from_tamer else at
		b = a
	match move.effect:
		TechniqueData.Effect.DASH_TO_TAMER:
			# Atterra vicino al domatore, dalla parte in cui è il mostro.
			var side: Vector2 = at - tamer
			side = side.normalized() if side.length_squared() > 0.0001 else Vector2.UP
			a = tamer + side * move.dash_land_distance
			b = a
		TechniqueData.Effect.CHAIN:
			if horde != null:
				var first: Vector2 = horde.nearest_enemy_position(at, move.attack_range)
				if first.is_finite():
					a = first
					b = first
	return PackedVector2Array([a, b])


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
		TechniqueData.Effect.DASH, TechniqueData.Effect.DASH_AND_BURN:
			return PackedVector2Array([a, shape.nearest_free(b, floats) if move.passes_walls else shape.reached(at, b, floats)])
		TechniqueData.Effect.LEAP_AND_BURN, TechniqueData.Effect.BURROW, TechniqueData.Effect.DASH_TO_TAMER:
			landing = shape.nearest_free(a, floats)
		_:
			# Un filo teso (Tripwire) è una linea: non si posa nel punto mirato.
			if long_shape:
				return PackedVector2Array([a, shape.clipped(a, b)])
			if move.effect == TechniqueData.Effect.TRAP or move.effect == TechniqueData.Effect.DECOY or move.summons_at_point():
				landing = shape.nearest_free(a, false)
	return PackedVector2Array([landing, landing if b == a else b])


## Il punto mirato di un lancio (points = i suoi due punti veri): il centro delle
## mosse che non colpiscono (Perno).
static func aimed_point(points: PackedVector2Array) -> Vector2:
	return points[0].lerp(points[1], AIMED_SHARE)


## Dove arriva il mostro che ha lanciato la mossa da a a b (at se non lo sposta).
static func home_after(move: TechniqueData, at: Vector2, a: Vector2, b: Vector2) -> Vector2:
	match move.effect:
		TechniqueData.Effect.DASH, TechniqueData.Effect.DASH_AND_BURN:
			return b
		TechniqueData.Effect.DASH_TO_TAMER, TechniqueData.Effect.LEAP_AND_BURN, TechniqueData.Effect.BURROW:
			return a
	if move.step_forward > 0.0:
		return a + (b - a).normalized() * move.step_forward
	return at
