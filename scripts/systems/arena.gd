class_name Arena
extends MeshInstance3D
## Il pavimento dell'arena: un piano grande quanto dice ArenaConfig. Con un
## rilievo (terrain) diventa tante lastre alzate dallo shader: solo quelle con
## una collina sono fatte di quadretti, le altre restano lisce e costano niente.
## Dove il terreno lo disegna una mappa (scenes/map.tscn) dà solo il sole.

const TILE: float = 20.0

@export var config: ArenaConfig
## Le colline (vuoto = tutto piatto).
@export var terrain: TerrainData
## Disegna pavimento e cielo. Spento li porta la mappa; il sole resta, perché
## illumina domatore e oggetti.
@export var draws_ground: bool = true


func _ready() -> void:
	if not draws_ground:
		mesh = null
		# Subito, non a fine fotogramma: due cieli insieme si contendono lo schermo.
		$WorldEnvironment.free()
		return
	var plane: PlaneMesh = mesh as PlaneMesh
	var material: ShaderMaterial = plane.material as ShaderMaterial
	TerrainData.teach(terrain, material)
	if terrain == null:
		plane.size = Vector2(config.size, config.size)
		return
	material.set_shader_parameter(&"highest", terrain.highest())
	mesh = null
	var smooth_tile: PlaneMesh = _tile(material, 0)
	var hill_tile: PlaneMesh = _tile(material, roundi(TILE / terrain.cell) - 1)
	var count: int = ceili(config.size / TILE)
	for j: int in count:
		for i: int in count:
			var corner: Vector2 = Vector2(i, j) * TILE - Vector2.ONE * count * TILE * 0.5
			var hilly: bool = terrain.is_hilly(Rect2(corner, Vector2.ONE * TILE))
			var view: MeshInstance3D = MeshInstance3D.new()
			view.mesh = hill_tile if hilly else smooth_tile
			view.position = Vector3(corner.x + TILE * 0.5, 0.0, corner.y + TILE * 0.5)
			view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			view.extra_cull_margin = terrain.highest() if hilly else 0.0
			add_child(view)


func _tile(material: ShaderMaterial, cuts: int) -> PlaneMesh:
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2.ONE * TILE
	plane.subdivide_width = cuts
	plane.subdivide_depth = cuts
	plane.material = material
	return plane
