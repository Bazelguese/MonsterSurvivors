class_name WildsConfig
extends Resource
## I numeri della Terra intatta da attraversare (passo T1, docs/superpowers/specs/2026-12-28-terra-intatta-design.md).
## I valori veri sono in data/config/wilds.tres.

@export_group("Aria e luce")
## Da dove viene il sole (deve essere quello del forno, SUN di tools/wilds_bake.py).
@export var sun_way: Vector3 = Vector3.UP
@export var sun_color: Color = Color.WHITE
@export var shade_color: Color = Color.GRAY
@export var haze_color: Color = Color.WHITE
@export var haze_sun: Color = Color.WHITE
@export var haze_from: float = 0.0
@export var haze_span: float = 1.0
@export_range(0.0, 1.0, 0.01) var haze_most: float = 1.0
## L'aria sotto gli alberi, e in quanti secondi si passa dall'una all'altra.
@export var wood_air: Color = Color.WHITE
@export var air_seconds: float = 1.0

@export_group("Terra")
## Gli anelli del terreno: lato di un quadretto nel primo (raddoppia a ogni anello), quadretti per lato di un
## riquadro, riquadri per lato di un anello (multiplo di 4), quanti anelli.
@export var ring_step: float = 2.0
@export var ring_cells: int = 32
@export var ring_tiles: int = 8
@export var rings: int = 4
@export var sea_level: float = 0.0
## Fin dove vede la telecamera.
@export var farthest: float = 4000.0

@export_group("Piante e alberi")
## Le piante basse: lato di un riquadro, quante in ognuno, fin dove si vedono, quanto sono grandi.
@export var plant_tile: float = 40.0
@export var plants_per_tile: int = 0
@export var plant_reach: float = 0.0
@export var plant_size: Vector2 = Vector2.ONE
## Gli alberi: fin dove si vedono interi, e il lato dei riquadri in cui sono divisi.
@export var tree_swap: float = 0.0
@export var tree_tile: float = 120.0
## Raggio di un tronco grande 1, per chi cammina.
@export var trunk_radius: float = 0.0

@export_group("La notte del Bosco")
## Le piante basse in ogni riquadro, di notte.
@export var night_plants: int = 0
## Le lucciole attorno al domatore: quante, in che riquadro, quanto grandi, fra che altezze.
@export var spark_count: int = 0
@export var spark_tile: float = 90.0
@export var spark_size: float = 0.4
@export var spark_heights: Vector2 = Vector2(0.5, 3.0)
## I raggi di luna: quanti posti si provano (ne cade uno solo all'orlo delle ombre), in che riquadro, quanto lunghi e larghi.
@export var beam_count: int = 0
@export var beam_tile: float = 130.0
@export var beam_long: float = 15.0
@export var beam_widths: Vector2 = Vector2(1.6, 4.8)

@export_group("Posti")
@export var region_names: PackedStringArray = PackedStringArray()
## I falò di pietra (x, z), l'Albero padre, il Dente nero, il Grande arco (e il suo giro).
@export var fires: PackedVector2Array = PackedVector2Array()
@export var father_at: Vector2 = Vector2.ZERO
@export var tooth_at: Vector2 = Vector2.ZERO
@export var arch_at: Vector2 = Vector2.ZERO
@export var arch_turn: float = 0.0
## La cascata, due punti per salto: il bordo di sopra (x, quota, z), poi metà larghezza, quota e z del piede.
@export var falls: PackedVector3Array = PackedVector3Array()

@export_group("Affaccio")
@export var lookout_at: Vector2 = Vector2.ZERO
@export var lookout_radius: float = 0.0
## Da che parte si affaccia (gradi, per le lastre di pietra).
@export var lookout_way: float = 0.0
## Quanto si deve stare fermi lì prima che la telecamera si apra.
@export var lookout_wait: float = 0.0
## In quanto si apre, e in quanto gira dal primo sguardo all'ultimo (gradi: 0 = nord, -90 = est).
@export var lookout_open_seconds: float = 1.0
@export var lookout_pan_seconds: float = 1.0
@export var lookout_turns: Vector2 = Vector2.ZERO
@export var lookout_tilt: float = 0.0
@export var lookout_distance: float = 0.0
@export var lookout_height: float = 0.0
@export var lookout_lens: float = 40.0

@export_group("Scritte e suoni")
@export var name_seconds: float = 0.0
@export var hint_seconds: float = 0.0
@export var wind: SoundData
@export var wind_open: float = 0.0
@export var wind_woods: float = 0.0
