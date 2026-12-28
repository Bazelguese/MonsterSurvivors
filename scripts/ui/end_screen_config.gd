class_name EndScreenConfig
extends Resource
## Misure e tempi della schermata di fine partita (EndScreen, EndRoad ed EndPage), in pixel dello
## schermo 1920x1080. I valori veri sono in data/config/end_screen.tres.

@export_group("Tempi")
## La schermata compare, il sole sale, ogni tratto di sentiero si disegna, una tappa si accende.
@export var fade_seconds: float = 0.0
@export var rise_seconds: float = 0.0
@export var step_seconds: float = 0.0
@export var pop_seconds: float = 0.0
## Appena aperta i tasti e i clic non contano: chi stava giocando li sta ancora premendo.
@export var key_wait: float = 0.0
## Nel duello: quanto si guarda la fine prima che il cielo cambi.
@export var duel_rest: float = 0.0

@export_group("Sentiero")
@export var most_steps: int = 0
@export var horizon: float = 0.0
## Le y della prima tappa e di quella più lontana, e quanto si stringono verso il fondo.
@export var near_y: float = 0.0
@export var far_y: float = 0.0
@export var depth_power: float = 0.0
## La strada va da una parte all'altra: le x delle svolte, e dove finisce (sotto il sole).
@export var left_x: float = 0.0
@export var right_x: float = 0.0
@export var end_x: float = 0.0
## Di quanto si stringono le svolte in fondo (0-1), e quanto sono grandi le cose laggiù.
@export var far_squeeze: float = 0.0
@export var far_scale: float = 0.0
## Persa: fin dove si può arrivare (0-1), e di quanto continua il sentiero prima di sparire nel buio.
@export var lost_reach: float = 0.0
@export var lost_tail: float = 0.0
## Una tappa non è mai più lontana di così da quella prima, in parti di tutta la strada (persa).
@export var longest_step: float = 0.0
@export var road_half: float = 0.0
@export var place_width: float = 0.0
@export var creature_tall: float = 0.0
@export var thing_tall: float = 0.0
@export var step_size: int = 0
@export var step_least: int = 0
@export var text_gap: float = 0.0
## Fra quali x stanno le scritte delle tappe.
@export var texts_from: float = 0.0
@export var texts_to: float = 0.0
@export var rest_at: Vector2 = Vector2.ZERO
@export var rest_size: int = 0
@export var props: Array[Texture2D] = []
@export var prop_kinds: PackedInt32Array = PackedInt32Array()
## Dove sta ognuno (il centro, i piedi) e quanto è alto.
@export var prop_places: PackedVector3Array = PackedVector3Array()
## Gli occhi nel buio: dove (x, y) e quanto grandi.
@export var eyes: PackedVector3Array = PackedVector3Array()

@export_group("Colonna")
@export var column: Rect2 = Rect2()
@export var title_size: int = 0
@export var sentence_y: float = 0.0
@export var sentence_size: int = 0
## Fin dove si stringe pur di stare su una riga (o di non lasciarne una con una parola sola).
@export var sentence_least: int = 0
## La riga dei mostri che restano nella collezione, sotto la frase: di quanto più in basso.
@export var kept_line: float = 0.0
@export var kept_size: int = 0
@export var numbers_y: float = 0.0
@export var number_line: float = 0.0
@export var number_size: int = 0
@export var number_note: int = 0
@export var number_gap: float = 0.0
@export var squad_y: float = 0.0
@export var squad_most: float = 0.0
@export var squad_name: int = 0
@export var squad_level: int = 0
@export var options_y: float = 0.0
@export var option_line: float = 0.0
@export var option_size: int = 0
@export var key_size: int = 0
