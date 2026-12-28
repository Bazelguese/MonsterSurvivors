class_name EnamelLetters
extends RefCounted
## Le lettere ritagliate, solo per i momenti forti (All-Out, patto, evoluzione): ognuna su un pezzo di carta
## suo, di un colore suo, un po' storta. carve mette i ritagli sul foglio, write le lettere sopra.

## Quanto cambia la grandezza da una lettera all'altra, e i colori che si danno il cambio (carta, inchiostro).
const SIZES: PackedFloat32Array = [1.12, 0.86, 1.0, 0.92, 1.08, 0.88, 1.04]
const RED: Color = Color(0.94, 0.1, 0.05)
const GOLD: Color = Color(1.0, 0.82, 0.0)
const PAPERS: PackedInt32Array = [2, 0, 1, 3, 0, 1, 2]


## Dove va ogni lettera: [lettera, grandezza, centro, rotazione, quale carta, riquadro di quattro punti].
static func placed(text: String, at: Vector2, size_px: float, rise: float = 0.0) -> Array[Array]:
	var out: Array[Array] = []
	var x: float = at.x
	for k: int in text.length():
		var letter: String = text[k]
		var tall: float = size_px * SIZES[k % SIZES.size()]
		var wide: float = size_px * 0.3 if letter == " " else Enamel.wide(letter, int(tall)) + size_px * 0.2
		var chance: float = fposmod(sin(k * 12.9898 + text.length()) * 43758.5, 1.0) - 0.5
		var center: Vector2 = Vector2(x + wide * 0.5, at.y + chance * size_px * 0.14 - rise * k)
		var turn: float = (fposmod(sin(k * 78.233 + 1.7) * 43758.5, 1.0) - 0.5) * 0.16
		if letter != " ":
			var box: PackedVector2Array = Enamel.turned(PackedVector2Array([center + Vector2(-wide * 0.5 - size_px * 0.05, -tall * 0.54), center + Vector2(wide * 0.5, -tall * 0.58),
					center + Vector2(wide * 0.5 + size_px * 0.04, tall * 0.42), center + Vector2(-wide * 0.5 - size_px * 0.07, tall * 0.46)]), center, turn)
			out.append([letter, int(tall), center, turn, PAPERS[k % PAPERS.size()], box])
		x += wide + size_px * 0.02
	return out


static func width(text: String, size_px: float) -> float:
	var all: Array[Array] = placed(text, Vector2.ZERO, size_px)
	return (all[-1][5] as PackedVector2Array)[2].x if not all.is_empty() else 0.0


static func carve(sheet: EnamelSheet, letters: Array[Array]) -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	for letter: Array in letters:
		sheet.flat(Enamel.shifted(letter[5], Vector2(0.05, 0.08) * letter[1]), colors.shadow)
	for letter: Array in letters:
		var center: Vector2 = letter[2]
		var inner: PackedVector2Array = PackedVector2Array()
		for point: Vector2 in letter[5]:
			inner.append(center + (point - center) * (1.0 - 14.0 / letter[1]))
		sheet.flat(letter[5], colors.ink if letter[4] == 1 else colors.paper)
		sheet.flat(inner, [colors.ink, colors.paper, RED, GOLD][letter[4]])


static func write(canvas: CanvasItem, letters: Array[Array]) -> void:
	for letter: Array in letters:
		var tint: Color = Enamel.CONFIG.dark_ink if letter[4] == 1 or letter[4] == 3 else Enamel.CONFIG.paper
		Enamel.write(canvas, (letter[2] as Vector2) + Vector2(0.0, letter[1] * 0.3), letter[0], letter[1], tint, 0.5, letter[3], false)
