class_name MapChecksSilhouette
extends RefCounted
## I controlli delle sagome per la vetrina della mappa (map_view_test.gd, che li conta e
## li stampa): chi è coperto da terreno, rocce o oggetti della mappa si vede lì come
## sagoma, e solo lì (MapViewFigures, shaders/map_silhouette.gdshader). Guardano
## l'immagine: vogliono uno schermo. Usano l'esito di MapChecksRocks.

## Il domatore dietro la parete bassa: di quanto sta oltre il suo spessore quando è
## coperto, e quando lo è a metà (unità). "A metà": se ne vede almeno questa quota, e
## almeno altrettanta è coperta.
const COVERED_BEHIND: float = 0.0
const HALF_BEHIND: float = 0.4
const HALF_SHARE: float = 0.25
## Quanti pixel deve avere una sagoma per contare, e quanti due figure una sull'altra.
const SILHOUETTE_LEAST: int = 200
## Di quanto può scostarsi un pixel di sagoma dal suo colore (su 255: l'arrotondamento).
const SILHOUETTE_TOLERANCE: int = 2
## Fra la figura che si vede e la sua sagoma, quanti pixel di roccia in colonna al massimo.
const MAX_SILHOUETTE_GAP: int = 1
## Dove la figura è coperta, quanti pixel possono restare senza sagoma, in quota di tutta
## la figura: un filo d'erba più vicino del margine (silhouette_margin), non una riga.
const MAX_BARE_SHARE: float = 0.01
## Uno dell'orda dietro la stessa parete, accanto al domatore e un poco più in là: dove
## sta rispetto a lui, come si vede sullo schermo (x = a destra, y = verso la camera).
const HORDE_BESIDE: Vector2 = Vector2(0.5, -0.4)
## Due mostri uno davanti all'altro: dove sta quello dietro rispetto a quello davanti,
## come si vede sullo schermo (x = a destra, y = verso la camera), in unità.
const BEHIND_OTHER: Vector2 = Vector2(0.4, -1.5)
## Un posto in pendenza senza rocce attorno (x, z, girata), guardato dalla rincorsa: lì il
## piede del domatore affonda un poco nel terreno, e non deve uscirne una riga di sagoma.
const OPEN_SLOPE: Vector3 = Vector3(-36.0, -36.0, 135.0)


## I quattro controlli, coi loro nomi.
const CHECKS: Array[String] = ["sagoma coperta", "sagoma scoperta", "sagoma a metà", "sagoma fra figure"]


## Le sagome di chi è coperto da terreno, rocce o oggetti della mappa: quattro controlli.
## Si guarda senza filtro: il colore di un pixel di sagoma è quello che c'era, coperto
## dal colore della sagoma per silhouette_alpha. `grab` dà l'immagine di adesso. Vuole
## uno schermo.
static func run(view: MapViewTest, grab: Callable) -> Array[MapChecksRocks.Result]:
	var figures: MapViewFigures = view.figures()
	var look: MapLook = view.map.look
	var tamer: Array[Node3D] = figures.tamers()
	# Dietro la parete bassa, guardando di traverso alla parete dall'inclinazione più bassa.
	var wall: MapObstacle = view.rock_obstacle(true)
	if wall == null or figures.horde().is_empty():
		var missing: Array[MapChecksRocks.Result] = []
		for what: String in CHECKS:
			missing.append(MapChecksRocks.Result.new(what, false,
					"la mappa non ha una parete bassa (un ostacolo di roccia lungo almeno %.0f), o mancano le figure dell'orda: non c'è dove coprire qualcuno" % MapViewTest.WALL_MIN_LENGTH))
		return missing
	view.filter().visible = false
	figures.visible = true
	figures.show_silhouettes(true)
	var last: int = wall.points.size() - 1
	var middle: int = wall.points.size() / 2
	var across: Vector2 = (wall.points[mini(middle + 1, last)]
			- wall.points[maxi(middle - 1, 0)]).orthogonal().normalized()
	var beyond: Vector2 = across if across.y < 0.0 else -across  # la parte a nord
	var low: Dictionary = {"turn": rad_to_deg(atan2(-beyond.x, -beyond.y)), "tilt": view.free_camera.tilt_min}
	var shots: Dictionary[String, Covered] = {}
	# Accanto al domatore coperto, uno dell'orda: la sua sagoma è viola, e dove le due
	# sagome cadono sugli stessi pixel resta quella del domatore.
	var enemy: Array[Node3D] = figures.horde().slice(0, 1)
	var shared: Vector2i = Vector2i.ZERO
	for case: Array in [["coperta", COVERED_BEHIND], ["a metà", HALF_BEHIND]]:
		low["at"] = wall.points[middle] + beyond * (wall.radius + (case[1] as float))
		view.look_orbit(low)
		figures.stand_at(tamer[0], low["at"])
		shots[case[0]] = await _covered(view, tamer, look.silhouette_ally, grab)
		if case[0] == "coperta":
			figures.stand_at(enemy[0], low["at"] + CameraConfig.turn_ground(HORDE_BESIDE, low["turn"]))
			shots["orda"] = await _covered(view, enemy, look.silhouette_enemy, grab)
			shared = await _shared(view, tamer[0], enemy[0], grab)
	# In campo aperto: lo stesso domatore, e due mostri uno davanti all'altro.
	low["at"] = view.map.shape.start
	view.look_orbit(low)
	shots["scoperta"] = await _covered(view, tamer, look.silhouette_ally, grab)
	view.look(Vector2(OPEN_SLOPE.x, OPEN_SLOPE.y), MapViewTest.View.WINDUP, OPEN_SLOPE.z)
	shots["in pendenza"] = await _covered(view, figures.monsters() + figures.tamers() + figures.horde(),
			look.silhouette_ally, grab)
	view.look_orbit(low)
	var pair: Array[Node3D] = figures.monsters().slice(1)
	var behind: Vector2 = view.map.shape.start + CameraConfig.turn_ground(BEHIND_OTHER, low["turn"])
	figures.stand_at(pair[0], view.map.shape.start)
	figures.stand_at(pair[1], behind)
	var overlap: int = 0
	var alone: Array[PackedByteArray] = []
	for monster: Node3D in pair:
		alone.append(await _mask_of(view, [monster], false, grab))
	for at: int in alone[0].size():
		overlap += alone[0][at] & alone[1][at]
	shots["fra figure"] = await _covered(view, pair, look.silhouette_ally, grab)
	figures.show_all()
	view.filter().visible = true
	view.look_orbit({"at": view.map.shape.start, "turn": 0.0, "tilt": view.camera_config.tilt_degrees})
	var hidden: Covered = shots["coperta"]
	var purple: Covered = shots["orda"]
	var half: Covered = shots["a metà"]
	var open: Covered = shots["scoperta"]
	var slope: Covered = shots["in pendenza"]
	var between: Covered = shots["fra figure"]
	# Senza una sagoma dietro la parete, "nessuna sagoma" altrove non direbbe niente.
	var works: bool = hidden.right >= SILHOUETTE_LEAST
	var proof: String = "" if works else "; la prova non vale: dietro la parete non compare nessuna sagoma"
	return [
		MapChecksRocks.Result.new("sagoma coperta", works and hidden.is_clean()
				and purple.right >= SILHOUETTE_LEAST and purple.is_clean()
				and shared.x >= SILHOUETTE_LEAST and shared.y == shared.x,
				"il domatore contro la parete bassa, dietro, visto da %.0f°: %s (servono almeno %d pixel di sagoma, al massimo %d di roccia in colonna fra lui e la sagoma, e senza sagoma al massimo il %.0f%% della figura); uno dell'orda accanto a lui, sagoma viola: %s; dove sono coperti tutti e due, %d pixel (almeno %d), la sagoma è quella del domatore in %d" % [
				low["tilt"], hidden.told(), SILHOUETTE_LEAST, MAX_SILHOUETTE_GAP, MAX_BARE_SHARE * 100.0,
				purple.told(), shared.x, SILHOUETTE_LEAST, shared.y]),
		MapChecksRocks.Result.new("sagoma scoperta", works and open.whole >= SILHOUETTE_LEAST
				and open.changed == 0 and slope.whole > slope.seen and slope.changed == 0,
				"lo stesso domatore alla partenza: %s; tutte le figure in pendenza, in (%.0f, %.0f) dalla rincorsa: %s%s" % [
				open.told(), OPEN_SLOPE.x, OPEN_SLOPE.y, slope.told(), proof]),
		MapChecksRocks.Result.new("sagoma a metà", half.seen >= half.whole * HALF_SHARE
				and half.right >= half.whole * HALF_SHARE and half.is_clean(),
				"il domatore a %.1f dalla parete: %s (al massimo %d di roccia in colonna, e senza sagoma al massimo il %.0f%% della figura; deve vedersi e restare coperto per almeno il %.0f%%)" % [
				HALF_BEHIND, half.told(), MAX_SILHOUETTE_GAP, MAX_BARE_SHARE * 100.0, HALF_SHARE * 100.0]),
		MapChecksRocks.Result.new("sagoma fra figure", works and overlap >= SILHOUETTE_LEAST
				and between.changed == 0,
				"due mostri alla partenza, uno copre l'altro per %d pixel (almeno %d): %s%s" % [
				overlap, SILHOUETTE_LEAST, between.told(), proof]),
	]


## Cosa si vede di una o più figure guardate da sole: quanti pixel avrebbero senza
## niente davanti (whole) e quanti se ne vedono (seen); quanti pixel cambiano accendendo
## le sagome (changed), quanti di questi stanno dove la figura è coperta e hanno il
## colore giusto (right), quanti stanno altrove (astray) e quanti hanno un altro colore
## (off); quanti pixel coperti restano senza sagoma (bare), e la fila più alta di questi
## che in colonna sta fra la figura che si vede e la sua sagoma (gap).
class Covered extends RefCounted:
	var whole: int = 0
	var seen: int = 0
	var changed: int = 0
	var right: int = 0
	var astray: int = 0
	## Di quelli fuori posto, quanti non toccano nemmeno un pixel coperto (li conta la partita).
	var loose: int = 0
	var off: int = 0
	var bare: int = 0
	var gap: int = 0

	## Le sagome stanno solo dove la figura è coperta, sono del loro colore, coprono tutta
	## la parte coperta (o quasi: MAX_BARE_SHARE), e fra la figura che si vede e la sua
	## sagoma non resta una riga di ciò che la copre.
	func is_clean() -> bool:
		return astray == 0 and off == 0 and gap <= MAX_SILHOUETTE_GAP and bare <= whole * MAX_BARE_SHARE

	func told() -> String:
		return "%d pixel di figura, %d si vedono; con le sagome ne cambiano %d: %d di sagoma dove era coperta, %d altrove, %d di un altro colore; %d coperti restano senza sagoma, fra figura e sagoma al massimo %d in colonna" % [
				whole, seen, changed, right, astray, off, bare, gap]


## Guarda le figure `shown` da sole, da dove sta la camera adesso: vedi Covered.
static func _covered(view: MapViewTest, shown: Array[Node3D], color: Color, grab: Callable) -> Covered:
	var figures: MapViewFigures = view.figures()
	var whole: PackedByteArray = await _mask_of(view, shown, false, grab)
	var seen: PackedByteArray = await _mask_of(view, shown, true, grab)
	figures.show_silhouettes(false)
	var plain_image: Image = await grab.call()
	figures.show_silhouettes(true)
	var with_image: Image = await grab.call()
	var plain: PackedByteArray = plain_image.get_data()
	var with: PackedByteArray = with_image.get_data()
	var alpha: float = view.map.look.silhouette_alpha
	var tint: Vector3 = Vector3(color.r8, color.g8, color.b8)
	var width: int = plain_image.get_width()
	# Per ogni pixel: 0 niente, 1 la figura si vede, 2 sagoma, 3 coperto e senza sagoma.
	var kinds := PackedByteArray()
	kinds.resize(whole.size())
	var result := Covered.new()
	for pixel: int in whole.size():
		var at: int = pixel * 3
		var differs: bool = (plain[at] != with[at] or plain[at + 1] != with[at + 1]
				or plain[at + 2] != with[at + 2])
		if whole[pixel] == 0 and not differs:
			continue
		result.whole += whole[pixel]
		result.seen += seen[pixel]
		var is_covered: bool = whole[pixel] == 1 and seen[pixel] == 0
		kinds[pixel] = 1 if seen[pixel] == 1 else (3 if is_covered else 0)
		if not differs:
			continue
		result.changed += 1
		if not is_covered:
			result.astray += 1
			continue
		kinds[pixel] = 2
		if _is_tinted(plain, with, at, tint, alpha):
			result.right += 1
		else:
			result.off += 1
	result.bare = kinds.count(3)
	result.gap = _tallest_gap(kinds, width)
	return result


## Vero se il pixel che comincia al byte `at` è, con le sagome, quello di prima coperto
## dal colore `tint` (su 255) per `alpha`.
static func _is_tinted(plain: PackedByteArray, with: PackedByteArray, at: int, tint: Vector3,
		alpha: float) -> bool:
	var wanted: Vector3 = Vector3(plain[at], plain[at + 1], plain[at + 2]).lerp(tint, alpha)
	return (absf(with[at] - wanted.x) <= SILHOUETTE_TOLERANCE and absf(with[at + 1] - wanted.y) <= SILHOUETTE_TOLERANCE
			and absf(with[at + 2] - wanted.z) <= SILHOUETTE_TOLERANCE)


## Un alleato e uno dell'orda coperti dalla stessa roccia, guardati insieme: quanti pixel
## stanno dove sono coperti tutti e due (x), e in quanti di questi la sagoma è quella
## dell'alleato (y).
static func _shared(view: MapViewTest, ally: Node3D, enemy: Node3D, grab: Callable) -> Vector2i:
	var figures: MapViewFigures = view.figures()
	var hidden: Array[PackedByteArray] = []  # per ognuno dei due: 1 dove è coperto
	for figure: Node3D in [ally, enemy]:
		var whole: PackedByteArray = await _mask_of(view, [figure], false, grab)
		var seen: PackedByteArray = await _mask_of(view, [figure], true, grab)
		for pixel: int in whole.size():
			whole[pixel] = whole[pixel] & (1 - seen[pixel])
		hidden.append(whole)
	figures.show_only([ally, enemy])
	figures.show_silhouettes(false)
	var plain: PackedByteArray = (await grab.call() as Image).get_data()
	figures.show_silhouettes(true)
	var with: PackedByteArray = (await grab.call() as Image).get_data()
	var color: Color = view.map.look.silhouette_ally
	var tint := Vector3(color.r8, color.g8, color.b8)
	var counts := Vector2i.ZERO
	for pixel: int in hidden[0].size():
		if hidden[0][pixel] == 1 and hidden[1][pixel] == 1:
			counts.x += 1
			counts.y += 1 if _is_tinted(plain, with, pixel * 3, tint, view.map.look.silhouette_alpha) else 0
	return counts


## La fila più alta di pixel "coperto e senza sagoma" (3) che in colonna sta fra un
## pixel di figura (1) e uno di sagoma (2).
static func _tallest_gap(kinds: PackedByteArray, width: int) -> int:
	var tallest: int = 0
	for column: int in width:
		var before: int = 0  # l'ultimo pixel di figura o di sagoma incontrato scendendo
		var run: int = 0
		for at: int in range(column, kinds.size(), width):
			var kind: int = kinds[at]
			if kind == 3:
				run += 1
			else:
				if (kind == 1 or kind == 2) and before != 0 and before != kind:
					tallest = maxi(tallest, run)
				before = kind
				run = 0
	return tallest


## Dove stanno le figure `shown`, di un colore solo: 1 per pixel. Con `covered` falso si
## toglie la mappa: è tutta la figura, anche la parte che terreno e rocce coprirebbero.
static func _mask_of(view: MapViewTest, shown: Array[Node3D], covered: bool, grab: Callable) -> PackedByteArray:
	var figures: MapViewFigures = view.figures()
	figures.show_only(shown)
	figures.show_as_mask(true)
	figures.show_silhouettes(false)
	view.terrain().visible = covered
	var image: Image = await grab.call()
	view.terrain().visible = true
	figures.show_as_mask(false)
	figures.show_silhouettes(true)
	var mask := PackedByteArray()
	mask.resize(image.get_width() * image.get_height())
	# Il colore della maschera è quello del vuoto: il magenta pieno.
	for pixel: int in MapViewMeasure.void_pixels(image):
		mask[pixel] = 1
	return mask
