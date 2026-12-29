class_name ScrapView
extends MultiMeshInstance3D
## I pezzi della zavorra dello scorpione: quelli a terra dopo Ballast Drop, quelli che Lodestone
## richiama, e quelli che gli girano attorno finché li porta (sassi al primo stadio, poi cubi di
## metallo). Un solo disegno per tutti, col tempo del gioco. Disegni: tools/scrap_sprites.py.

const SHEET: Texture2D = preload("res://art/rig/scraps.png")
const SHADER: Shader = preload("res://shaders/dig_clod.gdshader")
const KINDS: int = 6
## Le prime tre figure sono sassi, le altre cubi.
const STONES: int = 3
const MOST: int = 72
const SIZE: float = 0.42
## Gli ultimi secondi a terra un pezzo lampeggia: sta per perdersi.
const LAST_SECONDS: float = 2.0
const ORBIT_SPEED: float = 0.9

var terrain: TerrainData
var _time: float = 0.0
var _count: int = 0


func _init() -> void:
	name = "ScrapView"
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE
	var look: ShaderMaterial = ShaderMaterial.new()
	look.shader = SHADER
	look.set_shader_parameter(&"sheet", SHEET)
	look.set_shader_parameter(&"kinds", float(KINDS))
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = MOST
	multimesh.visible_instance_count = 0
	material_override = look
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 1000.0


## Quanti se ne vedono adesso (per le prove).
func shown() -> int:
	return multimesh.visible_instance_count


## carriers: per ognuno [dove sta, quanti pezzi, quanto è grande il suo disegno, stadio].
func advance(sim_delta: float, scraps: Array[SquadScraps.Scrap], carriers: Array, tilt: float, turn: float) -> void:
	_time += sim_delta
	_count = 0
	var facing: Basis = CameraConfig.sprite_basis(tilt, turn)
	for k: int in scraps.size():
		var scrap: SquadScraps.Scrap = scraps[k]
		var flying: bool = scrap.blow != null
		if not flying and scrap.left < LAST_SECONDS and fmod(scrap.left, 0.3) < 0.1:
			continue
		var up: float = 0.32 if flying else 0.02 + 0.5 * maxf(1.0 - (scrap.life - scrap.left) * 5.0, 0.0)
		_put(facing, scrap.at, SIZE * (0.5 + up), SIZE, _time * 14.0 + k if flying else sin(k * 7.3) * 0.5, STONES + k % STONES, 1.0)
	for carrier: Array in carriers:
		var many: int = carrier[1]
		var wide: float = carrier[2]
		for k: int in many:
			# Due giri che si incrociano, a mezza altezza: quelli dietro finiscono dietro al corpo.
			var ring: int = k % 2
			var around: float = _time * ORBIT_SPEED * (1.0 if ring == 0 else -0.75) + TAU * k / many
			var at: Vector2 = (carrier[0] as Vector2) + Vector2(cos(around), sin(around)) * wide * (0.42 + 0.07 * ring)
			var size: float = SIZE * (0.62 if carrier[3] == 0 else 0.72)
			_put(facing, at, wide * (0.2 + 0.17 * ring) + 0.05 * sin(_time * 2.1 + k * 1.7), size, sin(_time * 0.7 + k) * 0.35, k % STONES + (0 if carrier[3] == 0 else STONES), 1.0)
	multimesh.visible_instance_count = _count


func _put(facing: Basis, at: Vector2, up: float, size: float, roll: float, kind: int, light: float) -> void:
	if _count >= MOST:
		return
	multimesh.set_instance_transform(_count, Transform3D(facing * Basis(Vector3.BACK, roll) * Basis.from_scale(Vector3(size, size, size)), TerrainData.ground(terrain, at, up)))
	multimesh.set_instance_color(_count, Color(light, light, light))
	multimesh.set_instance_custom_data(_count, Color(kind, 0.0, 0.0, 0.0))
	_count += 1
