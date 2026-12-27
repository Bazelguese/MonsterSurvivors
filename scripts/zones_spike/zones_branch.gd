class_name ZonesBranch
extends MenuPlace
## La pagina Cimeli della pausa (passo I5 dell'interfaccia), solo nella brughiera: un ramo davanti
## alla luna, e ogni cimelio pende da un filo (ZonesBranchView); di fianco cosa fa quello che si
## guarda (ZonesBranchPage). Un filo vuoto è un cimelio che si può ancora prendere; uno rubato è
## grigio, col filo tagliato. Qui sta quello che si sa, che arriva dai segnali.

const COUNTS: PackedStringArray = ["Nessun", "Un", "Due", "Tre", "Quattro", "Cinque", "Sei"]
const NIGHT_BLUE: Color = Color(0.663, 0.737, 0.761)
## Come comincia la provenienza di un altare lasciato da un guardiano (ZonesAltars).
const LOOT: String = "Bottino: "

@export var config: ZonesBranchConfig
@export var chart: TypeChart

@onready var _view: ZonesBranchView = $Root/View
@onready var _page: ZonesBranchPage = $Root/Page

var _owned: Array[RelicData] = []
var _lost: Array[RelicData] = []
var _altars: Array[ZonesAltars.Altar] = []
var _strongholds: int = 0
## Scesi nella tana gli altari non si usano più.
var _is_late: bool = false
## Quelli appesi, nell'ordine di A e D, e quale si guarda.
var _shown: Array[RelicData] = []
var _at: int = 0


func _ready() -> void:
	super()
	_page.tint(chart.elements())


# --- Collegamenti ---------------------------------------------------------------------------

func on_run_drawn(drawn: ZonesConfig) -> void:
	_strongholds = drawn.strongholds.size() if not drawn.relics.is_empty() else 0


func on_relics_changed(owned: Array[RelicData]) -> void:
	_owned = owned


func on_relics_dimmed(lost: Array[RelicData]) -> void:
	_lost = lost


func on_altars_changed(altars: Array[ZonesAltars.Altar]) -> void:
	_altars = altars


## Da ZonesLair (si scende) e da ZonesGiant (il gigante sbuca).
func on_descended() -> void:
	_is_late = true


func on_giant_surfaced(_center: Vector2) -> void:
	_is_late = true


# --- Cosa si sa ---------------------------------------------------------------------------------

## Quanti altari aspettano, e quante roccaforti devono ancora lasciare il loro.
func waiting() -> int:
	return 0 if _is_late else ZonesAltars.left(_altars)


func coming() -> int:
	return 0 if _is_late else maxi(_strongholds - _altars.filter(func(altar: ZonesAltars.Altar) -> bool: return altar.from.begins_with(LOOT)).size(), 0)


func shown() -> Array[RelicData]:
	return _shown


func looked() -> RelicData:
	return _shown[_at] if _at < _shown.size() else null


func view() -> ZonesBranchView:
	return _view


func page() -> ZonesBranchPage:
	return _page


# Le frasi di quello che si guarda.
func _says() -> Array[Array]:
	var relic: RelicData = looked()
	if relic == null:
		return [["Ogni guardiano battuto lascia un altare: lì ne scegli uno fra tre.", MenuPage.BONE]]
	var says: Array[Array] = []
	if _lost.has(relic):
		says.append(["Rubato: adesso non vale. Torna se batti i ladri, o alla prossima roccaforte libera.", MenuPage.OCHRE])
	says.append([relic.sentence, MenuPage.BONE if not _lost.has(relic) else MenuPage.FAINT])
	says.append(["Contro il boss: %s%s" % [relic.duel_sentence.left(1).to_lower(), relic.duel_sentence.substr(1)], NIGHT_BLUE])
	return says


func _notes() -> Array[Array]:
	var notes: Array[Array] = []
	if waiting() > 0:
		notes.append([ZonesMapFacts.altar_line(waiting()) + ": va' a scegliere.", MenuPage.OCHRE])
	if coming() == 1:
		notes.append(["Un filo aspetta: batti l'ultimo guardiano e scegli all'altare.", MenuPage.FAINT])
	elif coming() > 1:
		notes.append(["%s fili aspettano: batti un guardiano e scegli all'altare." % COUNTS[mini(coming(), COUNTS.size() - 1)], MenuPage.FAINT])
	return notes


# --- La pagina ------------------------------------------------------------------------------------

func _lay_out() -> void:
	_shown = _owned + _lost
	_at = 0
	_view.open(_shown, _lost.size(), waiting(), waiting() + coming(), _at)
	_tell()


func _put_away() -> void:
	_shown = []
	_view.stop()


func _count() -> int:
	return _shown.size()


func _looked_at() -> int:
	return _at


func _look(which: int) -> void:
	_at = which
	_view.look(_at)
	_tell()


func _tell() -> void:
	_page.show_page(looked().display_name if looked() != null else "Nessun cimelio", _says(), _notes())


func _under(at: Vector2) -> int:
	var tags: Array[Rect2] = tag_rects()
	for k: int in tags.size():
		if tags[k].has_point(at):
			return k
	return _view.relic_at(at) if not _shown.is_empty() else -1


func _step_text() -> String:
	return "guarda gli altri"


## Dove stanno i nomi: sotto ai cimeli, su due righe se sono due parole (vuoto = quello che si
## guarda, che il nome ce l'ha di fianco).
func tag_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for k: int in _shown.size():
		var rect: Rect2 = Rect2()
		if k != _at:
			var lines: PackedStringArray = name_lines(_shown[k].display_name)
			for line: String in lines:
				rect.size.x = maxf(rect.size.x, _wide(MenuPage.NAME_FONT, line, _name_size()))
			rect.size.y = _name_size() * 0.86 * lines.size()
			var body: Rect2 = _view.rect_of(k)
			rect.position = Vector2(maxf(body.get_center().x - rect.size.x * 0.5, 8.0), body.end.y + config.name_gap)
		rects.append(rect)
	return rects


# In tanti si scrive più piccolo, se no i nomi salgono sui cimeli accanto.
func _name_size() -> int:
	return config.name_size if _shown.size() < config.crowd else config.name_size_crowd


## Un nome lungo spezzato dove viene più pari.
static func name_lines(title: String) -> PackedStringArray:
	var best: PackedStringArray = PackedStringArray([title])
	for k: int in title.length():
		if title[k] == " " and maxi(k, title.length() - k - 1) < maxi(best[0].length(), best[-1].length()):
			best = PackedStringArray([title.left(k), title.substr(k + 1)])
	return best


func _paint() -> void:
	var tags: Array[Rect2] = tag_rects()
	var under: int = _pointed()
	for k: int in tags.size():
		if tags[k].size == Vector2.ZERO:
			continue
		var y: float = tags[k].position.y
		for line: String in name_lines(_shown[k].display_name):
			y += _name_size() * 0.86
			_write(MenuPage.NAME_FONT, Vector2(tags[k].get_center().x - _wide(MenuPage.NAME_FONT, line, _name_size()) * 0.5, y - _name_size() * 0.12), line, _name_size(), KEY_OCHRE if k == under else MenuPage.FAINT if _lost.has(_shown[k]) else MenuPage.BONE)
