class_name FirstScreenConfig
extends Resource
## Misure e tempi della prima schermata (SunsetStage e FirstPage), in pixel dello schermo
## 1920x1080. I valori veri sono in data/config/first_screen.tres.

@export_group("Fila")
## Dove stanno i piedi, e chi è in luce: centro e grandezza dello sprite.
@export var ground: float = 0.0
@export var front_x: float = 0.0
@export var front_drop: float = 0.0
@export var front_size: float = 0.0
## I posti in ombra a sinistra (dal più vicino a chi è in luce) e a destra.
@export var left_places: PackedFloat32Array = PackedFloat32Array()
@export var right_places: PackedFloat32Array = PackedFloat32Array()
@export var row_size: float = 0.0
## Quanta luce prende chi è già in squadra ma non è quello guardato (0-1), e chi è sotto il mouse.
@export var chosen_light: float = 0.0
@export var pointed_light: float = 0.0
## Di quanto respira, in parti della sua altezza, e ogni quanti secondi.
@export var breath: float = 0.0
@export var breath_seconds: float = 0.0
## Coi mostri a ossa: di quanto ognuno comincia a respirare dopo quello prima, e dopo quanti secondi in
## luce esulta (chi scorre in fretta non fa esultare tutti).
@export var breath_apart: float = 0.0
@export var greet_after: float = 0.0
## Gli scheletri si leggono pochi alla volta (bones_reading): prima chi si vede, poi bones_ahead per parte fuori dalla fila.
@export var bones_reading: int = 2
@export var bones_ahead: int = 2

## Chi non si ha ancora: il nero e il filo di luce attorno.
@export var hidden_color: Color = Color.BLACK
@export var hidden_rim: Color = Color.BLACK

@export_group("Passiva e mosse")
@export var alone_x: float = 0.0
@export var alone_size: float = 0.0

@export_group("Classi")
@export var tamer_places: PackedFloat32Array = PackedFloat32Array()
@export var tamer_size: float = 0.0
@export var tamer_row_size: float = 0.0
## Da che parte si volta, in gradi: chi è in luce e quelli ai lati (verso di lui).
@export var tamer_turn: float = 0.0
@export var tamer_side_turn: float = 0.0
@export var tamer_pixels: int = 0

@export_group("Movimento")
## Quanto in fretta ognuno va al suo posto e il sole al suo.
@export var follow: float = 0.0
@export var sky_follow: float = 0.0
@export var light_follow: float = 0.0
## Dove sta il sole nei tre passi (x, y), e quanto si fa buia la destra.
@export var suns: PackedVector2Array = PackedVector2Array()
@export var side_dark: PackedFloat32Array = PackedFloat32Array()
@export var dark_from: PackedVector2Array = PackedVector2Array()

@export_group("Sagome")
@export var props: Array[Texture2D] = []
## Quale disegno, dove (centro e piedi) e quanto è alto.
@export var prop_kinds: PackedInt32Array = PackedInt32Array()
@export var prop_places: PackedVector3Array = PackedVector3Array()

@export_group("Scritte")
@export var left: float = 0.0
@export var right: float = 0.0
@export var title_y: float = 0.0
@export var title_size: int = 0
@export var row_name_size: int = 0
@export var row_name_y: float = 0.0
## Il nome grande di chi è in luce, sotto di lui: da dove comincia e la riga su cui poggia.
@export var name_x: float = 0.0
@export var name_y: float = 0.0
@export var name_size: int = 0
@export var steps_y: float = 0.0
@export var steps_line: float = 0.0
@export var steps_size: int = 0
@export var steps_width: float = 0.0
## La colonna di ogni passo: da dove, fin dove e quanto è larga.
@export var columns: Array[Rect2] = []
@export var line_size: int = 0
@export var least_size: int = 0
@export var head_size: int = 0
@export var option_size: int = 0
@export var note_size: int = 0


## Se chi viene away posti dopo quello in luce, su count in giro, ha un posto nella fila: se
## ne vedono otto alla volta, gli altri arrivano scorrendo.
func has_room(away: int, count: int) -> bool:
	return away <= right_places.size() or count - away <= left_places.size()
