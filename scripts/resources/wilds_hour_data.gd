class_name WildsHourData
extends ZonesHourData
## Un'ora sulla Terra intatta: i colori della brughiera (servono alle sue costruzioni) e in più la luce di
## WildsConfig e il cielo. I file li scrive tools/wood_data.py in data/wood/; ZonesDay li mescola.

@export_group("Terra intatta")
@export var sun_color: Color = Color.WHITE
@export var shade_color: Color = Color.WHITE
@export var haze_color: Color = Color.WHITE
@export var haze_sun: Color = Color.WHITE
@export var wood_air: Color = Color.WHITE
@export var sky_low: Color = Color.WHITE
@export var sky_mid: Color = Color.WHITE
@export var sky_high: Color = Color.WHITE
@export var sky_cloud: Color = Color.WHITE
@export var sky_stars: float = 0.0
