class_name AllOutCut
extends CanvasLayer
## L'All-Out (smalto, passo S3): appena lo si lancia i musi della squadra attraversano lo schermo in una
## striscia, con la scritta a lettere ritagliate; quando il colpo arriva la striscia se ne va e si vede cosa ha
## fatto. Non allunga niente: sta nel tempo in cui la squadra si raccoglie. Solo disegno, tempo reale.

## Quanto ci mette a entrare, quanto resta dopo il colpo e quanto ci mette a uscire (secondi).
const IN: float = 0.1
const AFTER: float = 0.28
const OUT: float = 0.2
## Se il colpo non arrivasse (partita finita), quanto resta al massimo.
const LONGEST: float = 1.6
## La striscia: bordi alto e basso a sinistra, quanto sale verso destra, quanto sono storti i riquadri.
const HIGH: float = 240.0
const LOW: float = 800.0
const CLIMB: float = 0.11
const LEAN: float = 190.0
const SPREAD: float = 2040.0
const GAP: float = 28.0
const TEXT: String = "All-Out!"
const TEXT_AT: Vector2 = Vector2(300.0, 862.0)
const TEXT_SIZE: float = 250.0
const TEXT_RISE: float = 12.0

var _owners: Array[MonsterData] = []
var _owner_slots: PackedInt32Array = PackedInt32Array()
var _stages: PackedInt32Array = PackedInt32Array()
var _field: PackedInt32Array = PackedInt32Array()
var _down: Dictionary = {}
var _age: float = INF
var _hit_age: float = -1.0
var _letters: Array[Array] = []
var _team: Array[Array] = []  # [disegno, muso, tavolozza, a terra]
var _band: Control = Control.new()
var _back: EnamelSheet = EnamelSheet.new()
var _faces: Control = Control.new()
var _title: Control = Control.new()
var _cards: EnamelSheet = EnamelSheet.new()
var _ink: Control = Control.new()
var _word: EnamelWord = EnamelWord.new()


func _ready() -> void:
	add_to_group(HudCurtain.IN_MENU)
	for part: Control in [_band, _faces, _title, _ink]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		part.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_band)
	_band.add_child(_back)
	_faces.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_faces.draw.connect(_draw_faces)
	_band.add_child(_faces)
	add_child(_title)
	_title.add_child(_cards)
	_title.add_child(_ink)
	_title.add_child(_word)
	_title.pivot_offset = TEXT_AT + Vector2(620.0, -60.0)
	_letters = EnamelLetters.placed(TEXT, TEXT_AT, TEXT_SIZE, TEXT_RISE)
	_show(false)


func _process(delta: float) -> void:
	_age += delta
	if _hit_age >= 0.0:
		_hit_age += delta
	if _age > LONGEST or _hit_age > AFTER + OUT:
		_show(false)
		return
	var come: float = 1.0 - pow(1.0 - clampf(_age / IN, 0.0, 1.0), 3.0)
	var leave: float = pow(clampf((_hit_age - AFTER) / OUT, 0.0, 1.0), 2.0)
	_band.position.x = -2100.0 * (1.0 - come) + 2200.0 * leave
	_band.position.y = -2100.0 * -CLIMB * (1.0 - come) - 2200.0 * CLIMB * leave
	var pop: float = clampf((_age - IN * 0.6) / 0.1, 0.0, 1.0)
	_title.scale = Vector2.ONE * (lerpf(1.7, 1.0, pop) + 0.06 * maxf(sin(_age * 40.0), 0.0) * (1.0 - clampf(_age / 0.35, 0.0, 1.0)))
	_title.modulate.a = pop * (1.0 - leave)


func _show(on: bool) -> void:
	_band.visible = on
	_title.visible = on
	set_process(on)


func is_shown() -> bool:
	return _band.visible


func shown_team() -> int:
	return _team.size()


## Da collegare ai segnali techniques_ready e techniques_changed della squadra.
func on_techniques_ready(_techniques: Array[TechniqueData], owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_owners = owners
	_owner_slots = owner_slots


## Da collegare al segnale monster_stages_changed della squadra.
func on_monster_stages_changed(stages: PackedInt32Array) -> void:
	_stages = stages


## Da collegare al segnale field_changed della riserva: chi è in campo, in ordine di posto.
func on_field_changed(field: PackedInt32Array, _reserve: PackedInt32Array) -> void:
	_field = field


## Da collegare ai segnali monster_knocked_out e monster_revived di MonsterHealth: chi è a terra resta spento.
func on_monster_knocked_out(monster: int) -> void:
	_down[monster] = true


func on_monster_revived(monster: int, _by_tamer: bool) -> void:
	_down.erase(monster)


## Da collegare al segnale gather_requested del sistema All-Out.
func on_gather_requested(_seconds: float) -> void:
	_team.clear()
	var seen: PackedInt32Array = PackedInt32Array()
	for k: int in mini(_owners.size(), _owner_slots.size()):
		if not seen.has(_owner_slots[k]):
			seen.append(_owner_slots[k])
	for monster: int in (_field if not _field.is_empty() else seen):
		var at: int = _owner_slots.find(monster)
		if at < 0:
			continue
		var picture: Texture2D = _owners[at].sprite_at(_stages[monster] if monster < _stages.size() else 0)
		if picture != null:
			_team.append([picture, _owners[at].face_of(picture), Enamel.element(_owners[at].primary_type), _down.has(monster)])
	if _team.is_empty():
		return
	_age = 0.0
	_hit_age = -1.0
	_carve()
	_show(true)
	_process(0.0)


## Da collegare al segnale all_out_hit del sistema All-Out.
func on_all_out_hit() -> void:
	_hit_age = 0.0


static func _high(x: float) -> float:
	return HIGH - x * CLIMB


static func _low(x: float) -> float:
	return LOW - x * CLIMB


# Il riquadro storto di un muso.
func _panel(k: int) -> PackedVector2Array:
	var step: float = SPREAD / _team.size()
	var x: float = -120.0 + step * k
	var wide: float = step - GAP
	return PackedVector2Array([Vector2(x + LEAN, _high(x + LEAN)), Vector2(x + LEAN + wide, _high(x + LEAN + wide)), Vector2(x + wide, _low(x + wide)), Vector2(x, _low(x))])


func _carve() -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	_back.begin()
	for rim: Array in [[60.0, colors.shadow], [46.0, colors.paper], [26.0, colors.ink]]:
		_back.flat(PackedVector2Array([Vector2(-60.0, _high(-60.0) - rim[0]), Vector2(2000.0, _high(2000.0) - rim[0]), Vector2(2000.0, _low(2000.0) + rim[0]), Vector2(-60.0, _low(-60.0) + rim[0])]), rim[1])
	for k: int in _team.size():
		var shape: PackedVector2Array = _panel(k)
		_back.rays(shape, colors.off if _team[k][3] else _team[k][2], (shape[0] + shape[2]) * 0.5, k * 0.2, 430.0)
	_back.commit()
	_cards.begin()
	_word.say(TEXT, TEXT_AT + Vector2(60.0, 60.0), 330, Enamel.CONFIG.charge, -0.08)
	_cards.commit()
	_faces.queue_redraw()
	_ink.queue_redraw()


func _draw_faces() -> void:
	for k: int in _team.size():
		var shape: PackedVector2Array = _panel(k)
		var picture: Texture2D = _team[k][0]
		var face: Rect2 = _team[k][1] if (_team[k][1] as Rect2).has_area() else Rect2(Vector2.ZERO, picture.get_size())
		# Il muso riempie il riquadro; attorno si vede il resto del disegno.
		var wide: float = shape[2].x - shape[3].x
		var share: float = minf(wide * 1.02 / face.size.x, 560.0 / face.size.y)
		var around: Rect2 = Rect2(face.get_center() - face.size, face.size * 2.0).intersection(Rect2(Vector2.ZERO, picture.get_size()))
		var middle: Vector2 = (shape[0] + shape[2]) * 0.5
		# In alto il muso esce dal riquadro.
		var clip: PackedVector2Array = PackedVector2Array([shape[0] + Vector2(14.0, -56.0), shape[1] + Vector2(-14.0, -56.0), shape[2] + Vector2(-14.0, -12.0), shape[3] + Vector2(14.0, -12.0)])
		Enamel.face(_faces, picture, around, middle + (around.get_center() - face.get_center()) * share, around.size.x * share, clip, 0.0, HudStrip.DOWN_TINT if _team[k][3] else Color.WHITE)
