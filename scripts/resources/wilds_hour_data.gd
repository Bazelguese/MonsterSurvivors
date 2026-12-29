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

@export_group("La notte del Bosco")
## Il Bosco di notte: terra (fondo, bassa, alta), terriccio, muschio, foglie cadute, sentiero.
@export var wood_soil: Color = Color.WHITE
@export var wood_low: Color = Color.WHITE
@export var wood_high: Color = Color.WHITE
@export var litter_low: Color = Color.WHITE
@export var litter_high: Color = Color.WHITE
@export var moss_low: Color = Color.WHITE
@export var moss_high: Color = Color.WHITE
@export var fallen_low: Color = Color.WHITE
@export var fallen_high: Color = Color.WHITE
@export var trail_low: Color = Color.WHITE
@export var trail_high: Color = Color.WHITE
## Piante, chiome, corteccia, pietra.
@export var plant_low: Color = Color.WHITE
@export var plant_high: Color = Color.WHITE
@export var wood_leaf: Color = Color.WHITE
@export var wood_leaf_high: Color = Color.WHITE
@export var bark_dark: Color = Color.WHITE
@export var bark_light: Color = Color.WHITE
@export var stone_low: Color = Color.WHITE
@export var stone_mid: Color = Color.WHITE
@export var stone_high: Color = Color.WHITE
## Fiori blu, digitale, cappelli dei funghi, la loro luce a terra.
@export var bell: Color = Color.WHITE
@export var foxglove: Color = Color.WHITE
@export var cap: Color = Color.WHITE
@export var glow_color: Color = Color.WHITE
## Foschia bassa, raggi di luna, lucciole.
@export var mist_color: Color = Color.WHITE
@export var beam_tone: Color = Color.WHITE
@export var spark_tone: Color = Color.WHITE
@export var mist_most: float = 0.0
## Quanto fanno luce funghi, fiori, lucciole e raggi (0-1).
@export var dream: float = 0.0
