class_name ZonesBranchConfig
extends Resource
## Le misure della pagina Cimeli, in pixel del foglio (1920x1080): ramo, fili, cimeli, colonna.
## I valori veri sono in data/config/zones_branch.tres.

@export_group("Ramo")
## Dove passa il ramo: x, y e quanto è grosso. Lo scrive tools/relic_branch.py.
@export var spine: PackedVector3Array = PackedVector3Array()
## Fin dove si appendono i cimeli, e i fili vuoti.
@export var from_x: float = 70.0
@export var relics_to_x: float = 1300.0
@export var threads_to_x: float = 1490.0
## Fra un filo vuoto e l'altro, e fra l'ultimo cimelio e il primo filo vuoto.
@export var empty_step: float = 118.0
@export var empty_gap: float = 40.0

@export_group("Cimeli")
## Quanto è grande chi pende e chi si guarda, al massimo; e quanto posto prende chi si guarda
## rispetto a uno degli altri.
@export var size: float = 190.0
@export var size_looked: float = 500.0
@export var share_looked: float = 2.5
## Quanto spazio al massimo per ognuno, in parti della sua grandezza; e quanto ne riempie.
@export var room: float = 1.35
@export var fill: float = 0.8
## I fili, a turno: quanto sotto al ramo comincia il cimelio. Chi si guarda, e i fili vuoti.
@export var lengths: PackedFloat32Array = PackedFloat32Array()
@export var length_looked: float = 60.0
@export var empty_lengths: PackedFloat32Array = PackedFloat32Array()
## Chi è largo sta a due cordicelle: quanto più su della sua cima si annodano.
@export var tie_rise: float = 0.16
## Un filo tagliato non è mai più corto di così, se no i due capi si toccano.
@export var length_lost: float = 130.0
## Un filo tagliato: la parte che manca (0 = al ramo, 1 = al cimelio).
@export var cut: Vector2 = Vector2(0.35, 0.65)
@export var lost_tint: Color
## Come sta girato chi pende (gradi), quanto oscilla, e in quanti secondi.
@export var rest_degrees: float = 24.0
@export var rest_sway: float = 16.0
@export var rest_seconds: float = 7.0
@export var turn_degrees: float = -42.0
## Quanto si vede dall'alto.
@export var tilt_degrees: float = 9.0

@export_group("Dondolio")
## In quanto tempo ognuno arriva al suo posto (più grande = prima).
@export var follow: float = 7.5
## Quanto è rapido il pendolo, quanto si smorza, quanto lo spinge muovere il filo, fin dove arriva.
@export var swing_pull: float = 26.0
@export var swing_drag: float = 1.5
@export var swing_push: float = 0.02
@export var swing_most: float = 0.42
## Il vento: quanto, e ogni quanti secondi.
@export var wind: float = 0.35
@export var wind_seconds: float = 4.2

@export_group("Fili")
@export var thread: Color
@export var thread_looked: Color
@export var thread_empty: Color
@export var thread_edge: Color
@export var thread_wide: float = 5.0
@export var thread_wide_looked: float = 7.0

@export_group("Nomi")
@export var name_size: int = 36
## Da quanti cimeli in su i nomi si scrivono più piccoli, e quanto.
@export var crowd: int = 7
@export var name_size_crowd: int = 31
@export var name_gap: float = 6.0

@export_group("Colonna a destra")
@export var page_left: float = 1332.0
@export var page_top: float = 372.0
@export var page_width: float = 530.0
@export var page_bottom: float = 905.0
@export var title_size: int = 112
@export var line_size: int = 29
@export var least_size: int = 22
@export var note_size: int = 25
## Le note stanno in fondo: qui finisce l'ultima.
@export var notes_end: float = 1000.0
