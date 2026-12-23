class_name MapMood
extends Resource
## Un'atmosfera della mappa: i colori di cielo, foschia, luce, ombra e acqua.
## La forma del terreno e la direzione del sole non cambiano: cambia solo come
## sono colorati. I valori veri li scrive il forno delle mappe
## (tools/map_bake.py) in data/maps/<mappa>_moods/.

@export var label: String = ""
## Il fondo, dove il terreno non arriva.
@export var sky_color: Color = Color.BLACK
## La foschia: riempie il fondo del canyon e vela le pareti lontane.
@export var fog_color: Color = Color.BLACK
## Quanta foschia (0 = niente).
@export var fog_density: float = 0.0
## I tre toni del terreno: in luce, di mezzo, in ombra.
@export var light_color: Color = Color.BLACK
@export var mid_color: Color = Color.BLACK
@export var shade_color: Color = Color.BLACK
## La riga di luce sui bordi in alto delle pareti.
@export var rim_color: Color = Color.BLACK
## L'acqua del torrente: verso le rive, nella vena profonda in mezzo, e nei segni
## chiari (riga della riva, strisce della corrente, schiuma).
@export var water_color: Color = Color.BLACK
@export var water_deep_color: Color = Color.BLACK
@export var water_foam_color: Color = Color.BLACK
