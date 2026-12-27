class_name CampMenu
extends MenuPlace
## La pagina Squadra della pausa (passo I4 dell'interfaccia): il bivacco (CampStage), e di fianco
## tutto quello che si sa di chi si guarda (CampPage). Il gioco intanto è fermo. Qui sta la squadra,
## che arriva dai segnali.

@export var config: CampConfig
@export var chart: TypeChart

@onready var _stage: CampStage = $Root/Stage
@onready var _page: CampPage = $Root/Page

# La squadra, per numero di mostro, e chi sta dove.
var _known: Dictionary[int, CampMonster] = {}
var _present: PackedInt32Array = PackedInt32Array()
var _field: PackedInt32Array = PackedInt32Array()
var _reserve: PackedInt32Array = PackedInt32Array()
var _field_places: int = 0
var _reserve_places: int = 0
# Le mosse in campo, nell'ordine in cui le dice la squadra, e di chi sono.
var _moves: Array[CampMonster.Move] = []
var _owners: PackedInt32Array = PackedInt32Array()
## Quelli che si vedono, nell'ordine di A e D, e quale si guarda.
var _shown: Array[CampMonster] = []
var _at: int = 0
var _look_worn: TamerLook


func _ready() -> void:
	super()
	_page.tint(chart.elements())


func _lay_out() -> void:
	_shown = _gathered()
	_at = 0
	_stage.open(_shown, _at)
	_page.show_monster(_shown[_at])


func _put_away() -> void:
	_stage.stop()


func _count() -> int:
	return _shown.size()


func _looked_at() -> int:
	return _at


func _look(which: int) -> void:
	_at = which
	_stage.look(_at)
	_page.show_monster(_shown[_at])


func _step_text() -> String:
	return "chi guardi"


# Chi è in campo, poi chi è in riserva, poi chi è via.
func _gathered() -> Array[CampMonster]:
	var all: Array[CampMonster] = []
	var away: PackedInt32Array = PackedInt32Array()
	for index: int in _present:
		if not _field.has(index) and not _reserve.has(index):
			away.append(index)
	for group: Array in [[_field, CampMonster.Where.FIELD], [_reserve, CampMonster.Where.RESERVE], [away, CampMonster.Where.AWAY]]:
		for index: int in group[0]:
			if _present.has(index):
				var monster: CampMonster = _of(index)
				monster.where = group[1]
				monster.moves.assign(range(_moves.size()).filter(func(k: int) -> bool: return _owners[k] == index).map(func(k: int) -> CampMonster.Move: return _moves[k]))
				all.append(monster)
	return all


func _of(index: int) -> CampMonster:
	if not _known.has(index):
		_known[index] = CampMonster.new()
		_known[index].index = index
	return _known[index]


# Chi c'è sotto un punto: lui, o il suo nome.
func _under(at: Vector2) -> int:
	var tags: Array[Rect2] = tag_rects()
	for k: int in tags.size():
		if tags[k].has_point(at):
			return k
	return _stage.monster_at(at) if at.x < config.page_left else -1


# --- Per le prove --------------------------------------------------------------------------

func shown() -> Array[CampMonster]:
	return _shown


func looked() -> CampMonster:
	return _shown[_at] if _at < _shown.size() else null


func page() -> CampPage:
	return _page


func stage() -> CampStage:
	return _stage


# --- Collegamenti ---------------------------------------------------------------------------

## Da collegare al segnale look_chosen della schermata della squadra, che arriva prima della classe.
func on_look_chosen(look: TamerLook) -> void:
	_look_worn = look


## Dal tasto di debug (BonesKey): coi mostri a ossa o coi disegni interi.
func on_bones_toggled() -> void:
	_stage.on_bones_toggled()


func on_class_chosen(tamer_class: ClassData) -> void:
	_stage.wear(_look_worn, tamer_class)


## Da techniques_ready e techniques_changed della squadra: chi c'è e con che mosse. Le mosse sono
## quelle in campo, quindi i loro numeri restano sempre quelli di adesso.
func on_techniques_changed(techniques: Array[TechniqueData], owners: Array[MonsterData], slots: PackedInt32Array) -> void:
	_moves.clear()
	_owners = slots.duplicate()
	_present.clear()
	for k: int in techniques.size():
		var move: CampMonster.Move = CampMonster.Move.new()
		move.data = techniques[k]
		_moves.append(move)
		_of(slots[k]).data = owners[k]
		if not _present.has(slots[k]):
			_present.append(slots[k])
	_present.sort()


func on_technique_upgrades_changed(upgrades: Array) -> void:
	for k: int in mini(upgrades.size(), _moves.size()):
		_moves[k].cards = upgrades[k]


func on_technique_gems_changed(gems: Array[MoveGemData]) -> void:
	for k: int in mini(gems.size(), _moves.size()):
		_moves[k].gem = gems[k]


func on_monster_names_changed(names: PackedStringArray) -> void:
	for index: int in names.size():
		_of(index).display_name = names[index]


func on_monster_sprites_changed(sprites: Array[Texture2D]) -> void:
	for index: int in sprites.size():
		_of(index).picture = sprites[index]


func on_monster_stages_changed(stages: PackedInt32Array) -> void:
	for index: int in stages.size():
		_of(index).stage = stages[index]


func on_passives_changed(passives: Array[PassiveData]) -> void:
	for index: int in passives.size():
		_of(index).passive = passives[index]


func on_monster_level_changed(monster: int, level: int, _xp: float, _needed: float) -> void:
	_of(monster).level = level


func on_monster_life_changed(monster: int, life: float, max_life: float) -> void:
	_of(monster).life = life
	_of(monster).max_life = max_life


func on_monster_knocked_out(monster: int) -> void:
	_of(monster).is_down = true


func on_monster_revived(monster: int, _by_tamer: bool) -> void:
	_of(monster).is_down = false


func on_goal_progress_changed(monster: int, text: String) -> void:
	_of(monster).goal = text


func on_evolution_progress_changed(monster: int, text: String) -> void:
	_of(monster).growth = text


func on_field_changed(field: PackedInt32Array, reserve: PackedInt32Array) -> void:
	_field = field
	_reserve = reserve


func on_places_changed(field_places: int, reserve_places: int, _more_field: bool, _more_reserve: bool) -> void:
	_field_places = field_places
	_reserve_places = reserve_places


# --- Le scritte sopra la scena ----------------------------------------------------------------

## Dove stanno i nomi adesso: sopra la testa, più su se ne coprirebbero un altro (vuoto = chi si
## guarda, che il nome ce l'ha di fianco, e chi sta ancora balzando al suo posto).
func tag_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for k: int in _shown.size():
		var rect: Rect2 = Rect2()
		if k != _at and _stage.is_settled(k):
			rect.size = Vector2(maxf(_wide(MenuPage.NAME_FONT, _shown[k].display_name, config.name_size), _wide(ElectricUi.small_font(), _shown[k].tag(), config.tag_size)), config.name_size + config.tag_size * 1.1)
			var body: Rect2 = _stage.body_of(k)
			rect.position = Vector2(clampf(body.get_center().x - rect.size.x * 0.5, 8.0, config.page_left - 30.0 - rect.size.x), maxf(body.position.y - config.name_gap - rect.size.y, 8.0))
			for other: Rect2 in rects:
				if other.size != Vector2.ZERO and rect.grow(4.0).intersects(other):
					rect.position.y = other.position.y - rect.size.y - 4.0
		rects.append(rect)
	return rects


func _paint() -> void:
	var font: Font = ElectricUi.small_font()
	var tags: Array[Rect2] = tag_rects()
	var under: int = _pointed()
	for k: int in tags.size():
		if tags[k].size == Vector2.ZERO:
			continue
		var lit: bool = _shown[k].where == CampMonster.Where.FIELD and not _shown[k].is_down
		var middle: float = tags[k].get_center().x
		var said: String = _shown[k].tag()
		_write(MenuPage.NAME_FONT, Vector2(middle - _wide(MenuPage.NAME_FONT, _shown[k].display_name, config.name_size) * 0.5, tags[k].position.y + config.name_size * 0.82), _shown[k].display_name, config.name_size, KEY_OCHRE if k == under else MenuPage.BONE if lit else MenuPage.FAINT)
		_write(font, Vector2(middle - _wide(font, said, config.tag_size) * 0.5, tags[k].end.y - config.tag_size * 0.15), said, config.tag_size, MenuPage.BONE if lit else MenuPage.FAINT)
	_write(font, Vector2(EDGE, 62.0), _places_line(), KEY_SIZE, MenuPage.FAINT)


# Quanti sono e quanti posti restano.
func _places_line() -> String:
	var said: String = "In campo %d su %d" % [_field.size(), _field_places]
	return said if _reserve_places <= 0 else "%s, in riserva %d su %d" % [said, _reserve.size(), _reserve_places]
