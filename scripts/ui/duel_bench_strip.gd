class_name DuelBenchStrip
extends DuelHudPart
## La riserva nel duello, sotto le caselle della squadra: muso, nome e vita di chi può
## entrare con l'ordine "Cambia" (docs/PIANO_CAMBIO_DUELLO.md). Senza riserva non c'è.

const TITLE_SIZE: int = 21


func wanted() -> bool:
	return not state.bench.is_empty()


## Dove sta il riquadro k.
func chip_rect(k: int) -> Rect2:
	return Rect2(config.bench_corner + Vector2(config.bench_title + (config.bench_chip.x + config.bench_gap) * k, 0.0), config.bench_chip)


func area() -> Rect2:
	if state.bench.is_empty() or _open <= 0.5:
		return Rect2()
	return Rect2(config.bench_corner, Vector2.ZERO).expand(chip_rect(state.bench.size() - 1).end)


func _paint() -> void:
	var box: Vector2 = config.bench_chip
	_title(config.bench_corner + Vector2(0.0, box.y * 0.5 + 8.0), "Riserva", TITLE_SIZE, GOLD, 0.0, INK)
	for k: int in state.bench.size():
		_paint_chip(state.bench[k], chip_rect(k), k == state.entering_seat())


func _paint_chip(seat: DuelBench.Seat, rect: Rect2, lit: bool) -> void:
	var monster: MonsterData = seat.fighter.monster
	var color: Color = GREY if seat.down else ElectricUi.vivid(monster.primary_type.color)
	_slab(rect.grow(3.0), color if lit else INK, 9.0)
	_slab(rect, ElectricUi.dim(color).darkened(0.25) if lit else Color(0.09, 0.08, 0.17, 0.94), 9.0)
	_slab(Rect2(rect.position + Vector2(-2.0, rect.size.y - 4.0), Vector2(rect.size.x, 4.0)), color.darkened(0.4) if seat.down else color, 2.0)
	var face: Texture2D = monster.sprite_at(seat.stage - 1)
	var left: float = rect.size.y + 8.0
	if face != null:
		var facing: bool = monster.stages[seat.stage - 1].sprite_faces_right if monster.stages.size() >= seat.stage else monster.sprite_faces_right
		var side: float = rect.size.y + 8.0
		var place: Rect2 = Rect2(rect.position + Vector2(3.0, -7.0), Vector2(side if facing else -side, side))
		draw_texture_rect_region(face, place, Rect2(Vector2.ZERO, face.get_size()), Color(0.4, 0.4, 0.5) if seat.down else Color.WHITE)
	var room: float = rect.size.x - left - 10.0
	var title: String = seat.title()
	_title(rect.position + Vector2(left, 16.0), title, ElectricUi.fit(ElectricUi.title_font(), title, 18, room, 0.5, 15), GREY if seat.down else CREAM)
	var bar: Rect2 = Rect2(rect.position + Vector2(left + 1.0, 20.0), Vector2(room, 11.0))
	_bar(bar, 0.0 if seat.down else seat.life / maxf(seat.max_life, 1.0), LIFE)
	_small(Vector2(bar.get_center().x, bar.end.y), "a terra" if seat.down else "%d / %d" % [roundi(seat.life), roundi(seat.max_life)], 15, CREAM, 0.5, INK)
