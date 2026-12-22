class_name MapViewReport
extends RefCounted
## Le misure della vetrina della mappa (map_view_test.gd, opzioni --orbit-report e
## --contrast-report): scrivono numeri nel pannello Output, da riportare nei documenti.
## Non sono controlli: niente passa e niente fallisce. Vogliono uno schermo.

const MEASURE_SHADER: Shader = preload("res://shaders/map_measure.gdshader")
const NEAR_COLOR: Color = Color(0.0, 1.0, 1.0)
## La fascia bassa dello schermo dove si contano a parte le pietre: da qui in giù.
const LOW_BAND_FROM: float = 0.75
## Oltre ai punti del giro: vicino a ogni bordo, dove le creature si vedono intere (x, z).
const CONTRAST_SPOTS: Dictionary[String, Vector2] = {"bordo_nord": Vector2(38.0, -62.0),
		"bordo_est": Vector2(66.0, -8.0), "bordo_ovest": Vector2(-66.0, -4.0),
		"orlo_sud": Vector2(42.0, 68.0)}


## Il giro della camera, senza figure. Per ogni vista: quanta parte dello schermo è cielo
## (il vuoto oltre la mappa); quanta è coperta da pietre che stanno fra la camera e il
## punto guardato, in tutto e nel quarto in basso; la luminosità media di tutto ciò che
## non è cielo, col filtro, nell'atmosfera con cui si parte; quanto l'occhio sta sopra il
## terreno e le rocce che ha sotto (0 o meno: ci è dentro), e di quanto si è alzato.
static func orbit(view: MapViewTest, grab: Callable) -> void:
	var map: MapData = view.map
	var mood: MapMood = map.look.moods[view.first_mood()]
	var plain: MapMood = mood.duplicate()
	plain.sky_color = MapViewTest.VOID_COLOR
	plain.fog_density = 0.0
	var paint := ShaderMaterial.new()
	paint.shader = MEASURE_SHADER
	paint.set_shader_parameter(&"near_color", NEAR_COLOR)
	var tops: Dictionary[Vector2i, float] = MapChecksView.rock_tops(map)
	view.figures().visible = false
	var most_sky: float = 0.0
	var most_rocks: float = 0.0
	var closest: float = INF
	print("Misura del giro, atmosfera %s: posto | verso | inclinazione | cielo | pietre davanti (nel quarto in basso) | luminosità del terreno | occhio sopra terra, sopra le rocce, alzato di" % mood.label)
	var shots: Array[Dictionary] = view.orbit_shots()
	for shot: Dictionary in shots:
		view.look_orbit(shot)
		var at: Vector2 = shot["at"]
		var eye: Vector3 = view.eye()
		var watched := Vector3(at.x, map.shape.height_at(at), at.y)
		paint.set_shader_parameter(&"watched_depth", (watched - eye).dot(-view.camera().global_basis.z))
		view.terrain().show_rocks_as(paint)
		view.terrain().show_mood(plain)
		view.filter().visible = false
		var parts: Image = await grab.call()
		view.terrain().show_rocks_as(null)
		view.terrain().show_mood(mood)
		view.filter().visible = true
		var shares: Vector4 = _shares(parts, await grab.call())
		var above: float = eye.y - map.shape.height_at(Vector2(eye.x, eye.z))
		var above_rock: float = eye.y - tops.get(Vector2i(floori(eye.x), floori(eye.z)), -INF)
		most_sky = maxf(most_sky, shares.x)
		most_rocks = maxf(most_rocks, shares.y)
		closest = minf(closest, minf(above, above_rock))
		print("giro | %s | %s | %.0f° | %.1f%% | %.1f%% (%.1f%%) | %.3f | %.2f, %s, %.2f" % [shot["name"],
				MapViewTest.heading(shot["turn"]), shot["tilt"], shares.x * 100.0, shares.y * 100.0,
				shares.z * 100.0, shares.w, above,
				"%.2f" % above_rock if is_finite(above_rock) else "nessuna", view.shown_lift()])
	print("Misura del giro: %d viste; cielo al massimo %.1f%%, pietre davanti al massimo %.1f%%, occhio sempre almeno a %.2f da terra e rocce." % [
			shots.size(), most_sky * 100.0, most_rocks * 100.0, closest])


## Di una vista: quota di cielo, di pietre davanti, di pietre davanti nella fascia bassa, e
## luminosità media di ciò che non è cielo. `parts` ha cielo e pietre di un colore solo.
static func _shares(parts: Image, shown: Image) -> Vector4:
	var marks: PackedByteArray = parts.get_data()
	var bytes: PackedByteArray = shown.get_data()
	var low_from: int = int(parts.get_height() * LOW_BAND_FROM) * parts.get_width() * 3
	var sky: int = 0
	var rocks: int = 0
	var low_rocks: int = 0
	var luma: float = 0.0
	for at: int in range(0, marks.size(), 3):
		if marks[at] == 255 and marks[at + 1] == 0 and marks[at + 2] == 255:
			sky += 1
			continue
		if marks[at] == 0 and marks[at + 1] == 255 and marks[at + 2] == 255:
			rocks += 1
			low_rocks += 1 if at >= low_from else 0
		luma += 0.2126 * bytes[at] + 0.7152 * bytes[at + 1] + 0.0722 * bytes[at + 2]
	var pixels: float = marks.size() / 3.0
	return Vector4(sky / pixels, rocks / pixels, low_rocks / ((marks.size() - low_from) / 3.0),
			luma / 255.0 / maxf(pixels - sky, 1.0))


## Quanto le creature sono più chiare del terreno, punto per punto, con la stessa misura
## del controllo "risalto": vista classica, verso nord, filtro acceso. Fra parentesi
## una per una, nell'ordine dei mostri delle figure; "?" = non si vede.
static func contrast(view: MapViewTest, grab: Callable) -> void:
	var map: MapData = view.map
	var today: MapChecksView.Contrast = await MapChecksView.contrast_today(view)
	print("Misura del risalto (creature meno terreno, da 0 a 1): sul pavimento di oggi %s" % _told(today))
	var points: Array[Dictionary] = view.tour_points()
	for spot_name: String in CONTRAST_SPOTS:
		points.append({"name": spot_name, "at": CONTRAST_SPOTS[spot_name]})
	for point: Dictionary in points:
		view.look(point["at"], MapViewTest.View.CLASSIC, 0.0)
		var masks: Array[Image] = await MapChecksView.creature_masks(view.figures(), view.filter(), grab)
		var moods: PackedStringArray = PackedStringArray()
		for mood: MapMood in map.look.moods:
			view.terrain().show_mood(mood)
			moods.append("%s %s" % [mood.label, _told(await MapChecksView.contrast_of(view.figures(), masks, grab))])
		var at: Vector2 = point["at"]
		print("risalto | %s (%.0f, %.0f) | %s" % [point["name"], at.x, at.y, " | ".join(moods)])
	view.figures().show_monsters_only(false)
	view.terrain().apply_mood(map.look.default_mood)


static func _told(contrast_here: MapChecksView.Contrast) -> String:
	var each: PackedStringArray = PackedStringArray()
	for i: int in contrast_here.sums.size():
		each.append("%+.3f" % contrast_here.gap_of(i) if contrast_here.sums[i].y > 0.0 else "?")
	return "%+.3f (%s)" % [contrast_here.gap(), ", ".join(each)]
