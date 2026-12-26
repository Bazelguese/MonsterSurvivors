class_name CampConfig
extends Resource
## Le misure della pagina Squadra: il bivacco (posti, camera, luci, fuoco) e la colonna a destra.
## I valori veri sono in data/config/camp.tres.

@export_group("Scena")
## La radura è quella del duello col boss, senza corruzione: piante, cielo, ombre e domatore.
@export var clearing: DuelStageConfig
@export var shot: DuelShot
@export var fire_at: Vector3
@export var tamer_at: Vector3
@export var tamer_way: Vector2
## Dove viene chi si guarda.
@export var front: Vector3
## Il posto di ognuno, nell'ordine: attorno al fuoco e fuori dalla luce.
@export var field_seats: PackedVector3Array = PackedVector3Array()
@export var reserve_seats: PackedVector3Array = PackedVector3Array()
## Quanto è alto un mostro, per stadio.
@export var heights: PackedFloat32Array = PackedFloat32Array()
@export var hover: float = 0.0

@export_group("Chi viene davanti")
@export var hop_height: float = 0.0
@export var hop_seconds: float = 0.3

@export_group("Luci")
## Il colore del fuoco sul terreno e sulle figure, e fin dove arriva.
@export var fire_reach: float = 7.0
@export var fire_ground: Color
@export var fire_figure: Color
@export var fire_strength: float = 1.0
@export var flicker: float = 0.0
## Chi sta nel buio: la luce della notte e la tinta. Chi è a terra è spento.
@export var night: Color
@export var night_lit: Color
@export var dark_tint: Color
@export var down_tint: Color
## Quanto si vede chi è via (0-1).
@export var away_shown: float = 0.4

@export_group("Fuoco")
@export var logs: int = 7
## Le lingue: x e z dove, y quanto alta.
@export var tongues: PackedVector3Array = PackedVector3Array()
@export var flame_fps: float = 14.0
@export var embers: int = 12
@export var ember_seconds: float = 2.0
@export var ember_height: float = 2.6

@export_group("Colonna a destra")
@export var page_left: float = 1235.0
@export var page_top: float = 120.0
@export var page_width: float = 620.0
@export var page_bottom: float = 1010.0
@export var title_size: int = 128
@export var lead_size: int = 30
@export var move_size: int = 42
@export var numbers_size: int = 27
@export var line_size: int = 24
## Sotto questa grandezza niente si scrive.
@export var least_size: int = 19

@export_group("Nomi sulle teste")
@export var name_size: int = 36
@export var tag_size: int = 21
@export var name_gap: float = 6.0

@export_group("Tempi e mouse")
@export var fade_seconds: float = 0.2
@export var click_wait: float = 0.3
