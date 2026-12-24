class_name ZonesStormView
extends Node
## Il temporale della brughiera, da vedere (pezzo D1): il cielo non è mai nell'inquadratura,
## quindi si racconta da terra. L'ombra delle nuvole e i lampi sul terreno li disegna
## sky_light (shaders/moor.gdshaderinc); qui lo schermo si incupisce, piove e lampeggia.
## Solo disegno: cosa succede lo dice ZonesStorm.

## Quanto illumina il lampo di adesso (0-1): per il terreno.
signal flash_changed(light: float)

@export var rain_shader: Shader

## Sotto le nuvole lo schermo si moltiplica per questo colore; al lampo torna chiaro.
const GLOOM: Color = Color(0.66, 0.74, 0.9)
const LAYER: int = 2
## Da quante unità dentro il bordo delle nuvole l'effetto è pieno.
const EDGE: float = 14.0
const RAIN_STRENGTH: float = 0.75
## Quanto dura un lampo, quanto schiarisce al massimo, e mai due più vicini di così (secondi veri).
const FLASH_SECONDS: float = 0.4
const FLASH_LIGHT: float = 0.2
const FLASH_GAP: float = 0.7

var _veil: ColorRect
var _rain: ColorRect
var _light: ColorRect
var _paint: ShaderMaterial = ShaderMaterial.new()
var _tamer: Vector2 = Vector2.ZERO
var _share: float = 0.0
var _flash: float = 0.0
var _since: float = INF
var _clock: float = 0.0
var _sim_speed: float = 1.0
var _hidden: bool = false
var _drizzle: float = 0.0


func _ready() -> void:
	var sheet: CanvasLayer = CanvasLayer.new()
	sheet.layer = LAYER
	add_child(sheet)
	_veil = _cover(sheet)
	var multiply: CanvasItemMaterial = CanvasItemMaterial.new()
	multiply.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
	_veil.material = multiply
	_paint.shader = rain_shader
	_rain = _cover(sheet)
	_rain.material = _paint
	_light = _cover(sheet)


func _cover(sheet: CanvasLayer) -> ColorRect:
	var cover: ColorRect = ColorRect.new()
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.visible = false
	sheet.add_child(cover)
	return cover


func _process(delta: float) -> void:
	_clock += delta * _sim_speed
	_since += delta
	_flash = maxf(_flash - delta / FLASH_SECONDS, 0.0)
	# Un lampo batte due volte, la seconda più piano.
	var light: float = _flash * (0.6 + 0.4 * cos(_flash * 9.0))
	flash_changed.emit(light)
	var share: float = 0.0 if _hidden else _share
	_veil.visible = share > 0.0
	_veil.color = Color.WHITE.lerp(GLOOM, share * (1.0 - light))
	var rain: float = 0.0 if _hidden else maxf(_drizzle, share * RAIN_STRENGTH)
	_rain.visible = rain > 0.0
	_paint.set_shader_parameter(&"clock", _clock)
	_paint.set_shader_parameter(&"strength", rain)
	_paint.set_shader_parameter(&"screen", _rain.size)
	_light.visible = light > 0.0 and not _hidden
	_light.color = Color(0.86, 0.92, 1.0, light * FLASH_LIGHT)


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


func on_tamer_position_changed(at: Vector3) -> void:
	_tamer = Vector2(at.x, at.z)


func on_storm_moved(center: Vector2, radius: float, strength: float) -> void:
	_share = strength * smoothstep(radius + 2.0, radius - EDGE, center.distance_to(_tamer)) if strength > 0.0 else 0.0


## Da collegare al segnale light_changed di ZonesDay: la pioggerella di quest'ora.
func on_light_changed(look: ZonesHourData) -> void:
	_drizzle = look.rain


## I lampi troppo vicini si saltano: mai uno sfarfallio.
func on_flashed(strength: float) -> void:
	if _since < FLASH_GAP:
		return
	_since = 0.0
	_flash = strength


## Mentre si sceglie una carta niente pioggia né lampi dietro.
func on_choosing_changed(active: bool) -> void:
	_hidden = active


## Quanto si è dentro (0-1), per le prove.
func share() -> float:
	return _share
