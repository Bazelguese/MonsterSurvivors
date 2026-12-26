extends Control
## Prova degli strumenti della veste Elettrico (passo E1 del piano in
## docs/DIARIO.md): una vetrina con tutti i pezzi di ElectricUi negli 8 colori
## degli elementi (riquadri, scelti e non, foglietti, tasti, stelle, linee,
## scritte, cerchio a terra) e qualche controllo sui colori e sulle scritte.
## Scena: scenes/tests/test_electric_ui.tscn. Con -- --quit alla fine si chiude.

const TYPES: Array[String] = ["fire", "water", "earth", "nature", "air", "lightning", "metal", "corruption"]

@export var camera: Camera3D

var _types: Array[TypeData] = []
var _clock: float = 0.0
var _checks: int = 0
var _failures: PackedStringArray = PackedStringArray()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	for name: String in TYPES:
		_types.append(load("res://data/types/%s.tres" % name) as TypeData)
	_run_checks()
	if OS.get_cmdline_user_args().has("--quit"):
		await get_tree().process_frame
		await get_tree().process_frame
		get_tree().quit(0 if _failures.is_empty() else 1)


func _process(delta: float) -> void:
	_clock += delta
	queue_redraw()


func _run_checks() -> void:
	print("Prova della veste Elettrico")
	var style: ElectricUiStyle = ElectricUi.style()
	_check("lo stile si carica", style != null, "data/config/electric_ui.tres")
	_check("i caratteri si caricano", ElectricUi.title_font() != null and ElectricUi.small_font() != null, "")
	for t: TypeData in _types:
		var v: Color = ElectricUi.vivid(t.color)
		_check("%s: colore acceso" % t.display_name, t.color.s < 0.2 or (v.v > 0.99 and v.s >= style.min_saturation - 0.01), str(v))
		var ink: Color = ElectricUi.ink_on(v)
		var contrast: float = absf(ink.get_luminance() - v.get_luminance())
		_check("%s: scritta leggibile sopra" % t.display_name, contrast > 0.3, "contrasto %.2f" % contrast)
		_check("%s: riquadro non scelto ancora colorato" % t.display_name, ElectricUi.dim(v).v > 0.5, str(ElectricUi.dim(v)))
	var f: Font = ElectricUi.body_font()
	var size: int = ElectricUi.fit(f, "UN NOME MOLTO LUNGO DAVVERO", 40, 200.0)
	_check("un nome lungo rimpicciolisce per starci", ElectricUi.text_width(f, "UN NOME MOLTO LUNGO DAVVERO", size) <= 200.0 or size == 12, "grandezza %d" % size)
	var half: PackedVector2Array = ElectricUi.partial(PackedVector2Array([Vector2.ZERO, Vector2(100, 0), Vector2(100, 100)]), 0.25)
	_check("metà di una spezzata si ferma al punto giusto", half.size() == 2 and half[1].distance_to(Vector2(50, 0)) < 0.01, str(half))
	print("Controlli: %d, sbagliati: %d" % [_checks, _failures.size()])
	for line: String in _failures:
		print("  NO " + line)
	print("ELECTRIC_UI_TEST OK" if _failures.is_empty() else "ELECTRIC_UI_TEST FALLITO")


func _check(what: String, ok: bool, detail: String) -> void:
	_checks += 1
	if not ok:
		_failures.append("%s (%s)" % [what, detail])


func _draw() -> void:
	var view: Vector2 = size
	draw_rect(Rect2(Vector2.ZERO, view), Color(0.03, 0.03, 0.05, 0.55))
	var white: Color = ElectricUi.style().white
	ElectricUi.say(self, Vector2(60.0, 90.0), "VESTE ELETTRICO", 64, white, ElectricUi.vivid(_types[0].color))
	ElectricUi.write(self, Vector2(64.0, 124.0), "Riquadri, foglietti, tasti, stelle, linee e scritte nei colori degli 8 elementi", 20, Color(white, 0.8), 0.0, 1.0)
	for k: int in _types.size():
		var t: TypeData = _types[k]
		var tint: Color = ElectricUi.vivid(t.color)
		var col: int = k % 4
		var row: int = k / 4
		var origin: Vector2 = Vector2(80.0 + col * 450.0, 190.0 + row * 330.0)
		# Il nome dell'elemento in grande e la sua etichetta.
		ElectricUi.say(self, origin + Vector2(0.0, 30.0), t.display_name.to_upper(), 40, white, tint)
		var bar: Rect2 = Rect2(origin + Vector2(10.0, 52.0), Vector2(360.0, 50.0))
		ElectricUi.panel(self, bar, tint, true)
		ElectricUi.key(self, bar.position + Vector2(30.0, 25.0), "E", tint)
		ElectricUi.letters(self, ElectricUi.body_font(), bar.position + Vector2(62.0, 39.0), "SCELTA", 36, ElectricUi.ink_on(tint), 2.0)
		ElectricUi.write(self, Vector2(bar.end.x - 20.0, bar.position.y + 32.0), "PRONTA", 18, ElectricUi.ink_on(tint), 1.0, 2.0)
		var other: Rect2 = Rect2(origin + Vector2(0.0, 112.0), Vector2(340.0, 44.0))
		var dim: Color = ElectricUi.dim(tint)
		ElectricUi.panel(self, other, dim)
		ElectricUi.key(self, other.position + Vector2(28.0, 22.0), "Q", dim, 28.0)
		ElectricUi.letters(self, ElectricUi.body_font(), other.position + Vector2(56.0, 33.0), "NON SCELTA", 30, ElectricUi.ink_on(dim), 2.0)
		var paper: Rect2 = Rect2(origin + Vector2(0.0, 168.0), Vector2(370.0, 64.0))
		ElectricUi.note(self, paper, tint)
		ElectricUi.write(self, paper.position + Vector2(20.0, 26.0), "%s  ·  COSTO 25" % t.display_name.to_upper(), 18, tint.darkened(0.35), 0.0, 3.0)
		ElectricUi.write(self, paper.position + Vector2(20.0, 50.0), "Danno 12 · 4 al secondo · ricarica 7 s", 18, ElectricUi.style().black, 0.0, 0.0)
		var a: Vector2 = origin + Vector2(30.0, 270.0)
		var b: Vector2 = origin + Vector2(300.0, 250.0)
		ElectricUi.link(self, a, b, tint, 3.0)
		ElectricUi.star(self, a, 5.0, tint)
		ElectricUi.star(self, b, 5.0 + sin(_clock * 3.0 + k), tint, 1.0, true)
	if camera != null:
		var spin: float = _clock * 0.4
		ElectricUi.ground_rings(self, camera, Vector2(-2.6, 0.4), 0.55, ElectricUi.vivid(_types[0].color), 1.0, spin)
		ElectricUi.ground_rings(self, camera, Vector2(2.6, 0.4), 0.55, ElectricUi.vivid(_types[1].color), fposmod(_clock * 0.5, 1.0), -spin)
