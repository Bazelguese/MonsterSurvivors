class_name BonesShelf
extends Node
## I mostri con le ossa da mostrare uno alla volta fra tanti (la prima schermata ne ha una cinquantina): gli scheletri si
## leggono in sottofondo solo per chi si guarda, e si tengono gli ultimi. Finché uno non è pronto si vede il suo
## disegno intero, che è uguale.

const KEPT: int = 8

## Spente dal tasto di debug, o con --no-bones: tutti col disegno intero.
var has_bones: bool = not OS.get_cmdline_user_args().has("--no-bones")
var _views: Dictionary[MonsterData, BonesView] = {}


## Mette in picture il mostro, alto tall coi piedi in feet, e lo fa respirare. Torna le sue ossa (null = disegno).
func show(picture: TextureRect, data: MonsterData, feet: Vector2, tall: float, delta: float) -> BonesView:
	var view: BonesView = _view_of(data)
	if view == null:
		var drawn: Texture2D = data.sprite_at(0)
		picture.texture = drawn
		picture.size = drawn.get_size() * tall / drawn.get_height()
		picture.position = feet - Vector2(picture.size.x * 0.5, tall)
		return null
	view.fit(tall)
	view.hold(delta > 0.0)
	if delta > 0.0:
		view.advance(delta)
	var side: float = tall * BonesView.ROOM
	picture.texture = view.get_texture()
	picture.size = Vector2(side, side)
	picture.position = feet - Vector2(side * 0.5, side - BonesView.UNDER * tall)
	return view


## Nessuno si disegna più finché non lo si mostra di nuovo.
func rest() -> void:
	for view: BonesView in _views.values():
		view.hold(false)


## Si comincia a giocare: la memoria torna libera.
func clear() -> void:
	for view: BonesView in _views.values():
		view.queue_free()
	_views.clear()


func toggle() -> void:
	has_bones = not has_bones
	if not has_bones:
		clear()


## Per le prove: le ossa di un mostro, se ci sono.
func bones_of(data: MonsterData) -> BonesView:
	return _views.get(data)


func _view_of(data: MonsterData) -> BonesView:
	if not has_bones:
		return null
	if _views.has(data):
		# L'ultimo mostrato va in fondo: si buttano quelli che non si guardano da più tempo.
		var known: BonesView = _views[data]
		_views.erase(data)
		_views[data] = known
		return known
	data.prepare_rig(0)
	if not data.is_rig_ready(0):
		return null
	var view: BonesView = BonesView.new()
	add_child(view)
	view.setup(data.rig_at(0), 0.0)
	_views[data] = view
	if _views.size() > KEPT:
		var oldest: MonsterData = _views.keys()[0]
		_views[oldest].queue_free()
		_views.erase(oldest)
	return view
