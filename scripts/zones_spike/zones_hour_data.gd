class_name ZonesHourData
extends Resource
## Un'ora del giorno sulla brughiera (docs/PIANO_BRUGHIERA.md): solo colori, nessuna regola.
## I file sono in data/zones_spike/hour_*.tres, scritti da tools/moor_data.py; ZonesDay li
## mescola quando un'ora passa nell'altra.

@export var display_name: String = ""
## Da che secondo della partita comincia ad arrivare.
@export var from: float = 0.0

@export_group("Colori")
## La foschia lontana (anche il fondo oltre la mappa), e quanto scuriscono le nuvole.
@export var fog: Color = Color.BLACK
@export var cloud_dark: float = 0.5
## La terra nemica: fondo, erba bassa, erba alta, sentieri, foglie (scure, chiare), bacche, muschio.
@export var soil: Color = Color.BLACK
@export var grass_low: Color = Color.BLACK
@export var grass_high: Color = Color.WHITE
@export var path_color: Color = Color.WHITE
@export var leaf_low: Color = Color.BLACK
@export var leaf_high: Color = Color.WHITE
@export var flower: Color = Color.WHITE
@export var moss: Color = Color.WHITE
## La terra liberata: verde scuro, verde chiaro, fiori.
@export var free_low: Color = Color.BLACK
@export var free_high: Color = Color.WHITE
@export var free_bloom: Color = Color.WHITE
## Per quanto si moltiplica ciò che ha un colore suo: rocce, legno, pozze, arene cambiate, quarto.
@export var tint: Color = Color.WHITE

@export_group("Il resto")
## La pioggerella (0-1): poco, il temporale deve restare un'altra cosa.
@export var rain: float = 0.0
## Quanto è più largo e più chiaro il bordo lilla dell'orda (1 e 0 = come nel gioco).
@export var rim_wide: float = 1.0
@export var rim_light: float = 0.0


## I colori fra quest'ora e la prossima (share da 0 a 1).
func toward(next: ZonesHourData, share: float) -> ZonesHourData:
	if share <= 0.0 or next == null:
		return self
	if share >= 1.0:
		return next
	var between: ZonesHourData = duplicate() as ZonesHourData
	for property: Dictionary in get_property_list():
		if property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE and property["type"] in [TYPE_COLOR, TYPE_FLOAT]:
			var name: StringName = property["name"]
			between.set(name, lerp(get(name), next.get(name), share))
	between.from = from
	return between


## tint per gli shader, che fanno i conti con la luce vera e non coi colori dello schermo.
func tint_light() -> Vector3:
	var light: Color = tint.srgb_to_linear()
	return Vector3(light.r, light.g, light.b)
