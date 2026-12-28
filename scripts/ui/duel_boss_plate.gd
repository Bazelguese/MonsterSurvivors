class_name DuelBossPlate
extends DuelHudPart
## La targa del boss, in alto a destra: nome, vita, tacche dello Squilibrio,
## elementi. Si vede sempre.

const NAME_WIDTH: float = 330.0

## La vita persa da poco, che si accorcia piano.
var _trail: float = 1.0


func _live(delta: float) -> void:
	# Mentre la schermata è via la vita persa aspetta: cala quando la si rivede.
	if gone() > 0.0:
		return
	var share: float = _share()
	if _trail < share:
		_trail = share
	elif _trail > share:
		_trail = move_toward(_trail, share, delta * maxf(_trail - share, 0.02) * 3.0 / config.life_trail_seconds)
		queue_redraw()


func _share() -> float:
	return clampf(float(state.boss_hp) / state.boss_max_hp, 0.0, 1.0)


func _paint() -> void:
	var rect: Rect2 = config.boss_plate
	var tint: Color = ElectricUi.vivid(state.boss.types[0].color) if not state.boss.types.is_empty() else WARM
	_slab(rect.grow(4.0), Color(tint, 0.35), 24.0)
	_slab(rect, Color(INK, 0.92), 24.0)
	var name_size: int = ElectricUi.fit(ElectricUi.title_font(), state.boss.title(), 42, NAME_WIDTH, 0.5)
	_title(rect.position + Vector2(24.0, 39.0), state.boss.title(), name_size, CREAM)
	var bar: Rect2 = Rect2(rect.position + Vector2(NAME_WIDTH + 44.0, 12.0), Vector2(rect.size.x - NAME_WIDTH - 76.0, 26.0))
	_bar(bar, _share(), BOSS_LIFE, _trail, 10.0)
	_small(Vector2(bar.get_center().x, bar.end.y - 5.0), "%d / %d" % [state.boss_hp, state.boss_max_hp], 22, CREAM, 0.5, INK)
	# Sotto: Squilibrio (o a terra) e i due elementi.
	var low: Rect2 = Rect2(Vector2(bar.position.x - 20.0, rect.end.y + 4.0), Vector2(bar.size.x + 32.0, 34.0))
	_slab(low, Color(INK, 0.8), 14.0)
	var y: float = low.get_center().y
	var x: float = low.position.x + 18.0
	if state.stagger_max > 0:
		x += (_title(Vector2(x, y + 8.0), "A TERRA!" + (" " + ClassData.percent(state.downed_bonus) if state.downed_bonus > 0.0 else ""), 24, GOLD) if state.down else _small(Vector2(x, y + 7.0), "Squilibrio", 19, CREAM)) + 20.0
		_notches(Vector2(x, y), state.stagger_max if state.down else state.stagger, state.stagger_max, 8.0, GOLD, Color(INK, 0.85), CREAM, 0.0 if state.down else state.stagger_part)
	x = low.end.x - 16.0
	for k: int in range(state.boss.types.size() - 1, -1, -1):
		var type: TypeData = state.boss.types[k]
		x -= _small(Vector2(x, y + 7.0), type.display_name, 19, CREAM, 1.0) + 14.0
		ElectricUi.star(self, Vector2(x, y), 6.0, ElectricUi.vivid(type.color))
		x -= 24.0


func area() -> Rect2:
	return config.boss_plate.grow_individual(12.0, 4.0, 12.0, 40.0)
