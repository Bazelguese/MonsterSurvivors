class_name ZonesPrizeBoard
extends EnamelBoard
## Chi prende il premio di una roccaforte (smalto, passo S6, bozzetto H7): figurine alte coi raggi
## dell'elemento, e il nome su una lama che le attraversa. Quella guardata si alza, si allarga e dice cosa
## cambia; se il mostro evolve si vede già com'è dopo, con quello di adesso piccolo in un angolo. Chi non può
## è grigio e dice perché. Per un posto in più le figurine sono due: il campo e la riserva. Scelto il mostro,
## per le mosse scordate resta solo la sua figurina a sinistra. Solo disegno: la schermata è ZonesPrizeScreen.

const TITLE_AT: Vector2 = Vector2(64.0, 92.0)
const TITLE: int = 72
const PRIZE: int = 40
const WHOLE: float = 1810.0
const GAP: float = 36.0
const LIT_WIDE: float = 520.0
const NARROW: float = 390.0
const REST: Vector2 = Vector2(224.0, 786.0)
const LIT: Vector2 = Vector2(164.0, 846.0)
const ALONE_AT: float = 330.0
const FOOT_AT: Vector2 = Vector2(64.0, 928.0)
const FOOT: int = 30
const LINE_LIT: int = 30
const LINE: int = 26


class Entry:
	var name: String = ""
	var picture: Texture2D
	## Com'è dopo e come si chiama, quando la si guarda: allora picture sta piccola in un angolo (null = uguale).
	var after: Texture2D
	var after_name: String = ""
	var tones: EnamelTones = Enamel.CONFIG.off
	var enabled: bool = true
	## Sotto la lama, da ferma: [testo, colore]; e da guardata.
	var short: Array[Array] = []
	var full: Array[Array] = []


var _all: Array[Entry] = []
var _title: String = ""
var _prize: String = ""
var _foot: String = ""


## alone: resta una figurina sola, a sinistra, e la scelta è nella lista accanto.
func fill(all: Array[Entry], title: String, prize: String, foot: String, start: int, restart: bool, alone: bool = false) -> void:
	_all = all
	_title = title
	_prize = prize
	_foot = foot
	is_still = alone
	begin(all.size(), start, restart)


func shown_title() -> String:
	return _title


func entries() -> Array[Entry]:
	return _all


func rect_of(k: int, at_rest: bool = false) -> Rect2:
	var narrow: float = minf((WHOLE - LIT_WIDE - GAP * (_count - 1)) / maxf(_count - 1, 1.0), NARROW)
	var span: Vector2 = _span(k, at_rest, ALONE_AT if is_still else 960.0, narrow, LIT_WIDE, GAP)
	var tall: Vector2 = REST.lerp(LIT, share_of(k, at_rest))
	return Rect2(span.x, tall.x, span.y, tall.y - tall.x)


# La lama del nome.
func _blade_of(k: int, at_rest: bool = false) -> Rect2:
	var rect: Rect2 = rect_of(k, at_rest)
	var share: float = share_of(k, at_rest)
	var tall: float = lerpf(76.0, 96.0, share)
	return Rect2(rect.position.x - 14.0, rect.end.y - lerpf(166.0, 198.0, share), rect.size.x + 28.0, tall)


func _key_at(k: int, at_rest: bool = false) -> Vector2:
	var blade: Rect2 = _blade_of(k, at_rest)
	return Vector2(blade.position.x + lerpf(26.0, 40.0, share_of(k, at_rest)), blade.get_center().y)


func texts() -> Array[Array]:
	var out: Array[Array] = []
	if _cursor < 0:
		return out
	var colors: EnamelConfig = Enamel.CONFIG
	out.append([_title, _title_size(), TITLE_AT, colors.paper])
	out.append([_prize, PRIZE, Vector2(1880.0 - Enamel.wide(_prize, PRIZE), 84.0), colors.bright])
	for k: int in _count:
		var one: Entry = _all[k]
		var is_lit: bool = k == _cursor
		var blade: Rect2 = _blade_of(k, true)
		var from: float = _key_at(k, true).x + (62.0 if is_lit else 42.0)
		if is_still:
			from = blade.position.x + 34.0
		var called: String = one.after_name if is_lit and one.after != null else one.name
		var big: int = Enamel.fit(called, 66 if is_lit else 44, blade.end.x - 30.0 - from)
		out.append([called, big, Vector2(from, blade.get_center().y + big * 0.32), colors.paper if is_lit else Color(0.88, 0.86, 0.92)])
		var size_px: int = LINE_LIT if is_lit else LINE
		EnamelBoard.lines(out, one.full if is_lit else one.short, Vector2(rect_of(k, true).get_center().x, blade.end.y + (44.0 if is_lit else 38.0)), size_px, size_px * 1.14, rect_of(k, true).size.x - 40.0, true)
	out.append([_foot, Enamel.fit(_foot, FOOT, 1300.0), FOOT_AT, colors.paper])
	return out


func _title_size() -> int:
	return Enamel.fit(_title, TITLE, 1300.0)


# La sagoma della figurina, con la punta in alto e in basso.
func _shape(k: int, by: float) -> PackedVector2Array:
	var rect: Rect2 = rect_of(k).grow(by)
	var middle: float = rect.get_center().x
	return PackedVector2Array([Vector2(rect.position.x + 6.0, rect.position.y + 26.0), Vector2(middle - 10.0, rect.position.y), Vector2(rect.end.x, rect.position.y + 30.0),
			Vector2(rect.end.x - 8.0, rect.end.y - 24.0), Vector2(middle - 16.0, rect.end.y), Vector2(rect.position.x - 4.0, rect.end.y - 28.0)])


func _carve_board() -> void:
	if _cursor < 0:
		return
	var colors: EnamelConfig = Enamel.CONFIG
	for k: int in _count:
		var one: Entry = _all[k]
		var is_lit: bool = k == _cursor
		var tones: EnamelTones = one.tones if one.enabled else colors.off
		var skin: EnamelTones = tones if is_lit else Enamel.dimmed(tones)
		var middle: Vector2 = rect_of(k).get_center() - Vector2(0.0, 60.0)
		_low.flat(Enamel.shifted(_shape(k, 12.0), Vector2(10.0, 12.0)), colors.shadow)
		if is_lit:
			_low.flat(_shape(k, 22.0), colors.paper)
			_low.flat(_shape(k, 13.0), colors.ink)
		_low.rays(_shape(k, 0.0), skin, middle, 0.12, 320.0, 10.0)
		if one.picture == null:
			# Un posto vuoto: la montatura senza la gemma.
			_low.gem(middle - Vector2(0.0, 30.0), 118.0 if is_lit else 88.0, colors.charge, 0.0, 14.0, true)
		var blade: Rect2 = _blade_of(k)
		_high.plate(Enamel.blade(blade.position, blade.size, 0.0, 30.0, -8.0), skin, 11.0 if is_lit else 8.0, blade.position, blade.position + Vector2(blade.size.x, 0.0), blade.size.y - 8.0, EnamelSheet.FULL, 0.0, null, null, true)
		if is_lit and not one.full.is_empty():
			# Tutto il fondo della figurina, bordo di dentro compreso: le scritte non lo toccano.
			var edge: PackedVector2Array = _shape(k, 1.0)
			_high.flat(PackedVector2Array([Vector2(edge[5].x, blade.end.y + 4.0), Vector2(edge[3].x + 6.0, blade.end.y + 4.0), edge[3], edge[4], edge[5]]), colors.ink)
		if not is_still:
			_high.gem(_key_at(k), 50.0 if is_lit else 36.0, colors.charge if is_lit and one.enabled else skin, 1.0, 7.0, true)
	_carve_title(_title, _title_size(), TITLE_AT, Enamel.wide(_title, _title_size()) + 16.0, 134.0)
	var wide: float = Enamel.wide(_prize, PRIZE)
	_high.flat(PackedVector2Array([Vector2(1830.0 - wide, 34.0), Vector2(1960.0, 24.0), Vector2(1960.0, 106.0), Vector2(1846.0 - wide, 112.0)]), colors.ink)
	var foot: float = Enamel.wide(_foot, Enamel.fit(_foot, FOOT, 1300.0))
	_high.flat(PackedVector2Array([Vector2(-20.0, FOOT_AT.y - 38.0), Vector2(foot + 126.0, FOOT_AT.y - 46.0), Vector2(foot + 104.0, FOOT_AT.y + 20.0), Vector2(-20.0, FOOT_AT.y + 26.0)]), colors.ink)


func _draw_figures() -> void:
	for k: int in _count:
		var one: Entry = _all[k]
		var rect: Rect2 = rect_of(k)
		var is_lit: bool = k == _cursor
		var tint: Color = Color.WHITE if is_lit and one.enabled else DARK if one.enabled else Color(0.4, 0.4, 0.44)
		var up: float = 120.0 if one.after != null and is_lit else 46.0
		_stand(one.after if is_lit and one.after != null else one.picture, Rect2(rect.position.x + 14.0, rect.position.y + up, rect.size.x - 28.0, _blade_of(k).position.y + 8.0 - rect.position.y - up), _shape(k, -8.0), tint, 1.0 if is_lit else 1.15)
		if is_lit and one.after != null:
			var used: Rect2 = ChoiceHero.used_of(one.picture)
			var zoom: float = minf(150.0 / used.size.x, 140.0 / used.size.y)
			Enamel.face(_faces, one.picture, used, rect.position + Vector2(96.0, 108.0), used.size.x * zoom, PackedVector2Array(), 0.0, Color(0.8, 0.8, 0.86))


func _write() -> void:
	for text: Array in texts():
		if text[2] == TITLE_AT:
			Enamel.write(_ink, TITLE_AT, _title, text[1], Enamel.CONFIG.paper)
		else:
			Enamel.write(_ink, text[2], text[0], text[1], text[3])
	if is_still:
		return
	for k: int in _count:
		var gold: bool = k == _cursor and _all[k].enabled
		var key: int = 62 if k == _cursor else 46
		Enamel.write(_ink, _key_at(k) + Vector2(-1.0, key * 0.32), str(k + 1), key, Enamel.CONFIG.dark_ink if gold else Enamel.CONFIG.paper, 0.5, 0.0, not gold)
