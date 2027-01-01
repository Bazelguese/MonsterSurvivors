class_name FigureSilhouette
extends RefCounted
## La sagoma di chi è coperto dalla mappa (docs/PIANO_CANYON.md, passo K3b): una seconda
## passata della stessa figura (material_overlay, shaders/figure_silhouette.gdshader), solo
## nei pixel dove si vede il terreno o una roccia che le sta davanti: lo dice il segno che la
## mappa lascia disegnandosi (shaders/map_terrain.gdshader), quindi mai sopra chi sta davanti
## alla roccia. Colore, copertura e margine sono quelli della mappa (MapLook), il terreno è
## quello di MapShape. Un materiale per figura: porta il suo disegno. I nemici, disegnati tutti
## insieme, ne hanno uno solo (make_horde, shaders/enemy_silhouette.gdshader): lo tiene l'orda.

const SHADER: Shader = preload("res://shaders/figure_silhouette.gdshader")
const HORDE_SHADER: String = "res://shaders/enemy_silhouette.gdshader"
const ELITE_SHADER: String = "res://shaders/elite_silhouette.gdshader"
## Prima di tutte le altre cose trasparenti: luce ai piedi del domatore (-2), acqua e ombre (-1),
## effetti e aloni (da 0 in su), se stanno davanti alla pietra, si disegnano dopo e restano sopra.
## Le cose opache davanti coprono il segno della mappa.
## Regola per chi aggiunge una sagoma: sempre sotto -2. Una sagoma passa dove il segno è più di 1,
## e certe ombre e aloni ne lasciano uno loro (3, 4, 7): disegnata dopo, ci comparirebbe sopra anche
## dove la mappa non copre niente. Fra due sagome sullo stesso pixel vince la prima: gli alleati.
const ALLY_PRIORITY: int = -4
const HORDE_PRIORITY: int = -3


## La sagoma di un alleato, da dare a dress. Null, cioè niente sagoma, se manca l'aspetto o
## se la mappa non ha la tabella delle quote del terreno.
static func make(shape: MapShape, look: MapLook) -> ShaderMaterial:
	if not _has_tables(shape, look):
		return null
	return _made(SHADER, ALLY_PRIORITY, look.silhouette_ally, shape, look)


## La sagoma di tutta l'orda, viola. Posa, disegni e occhi glieli dà l'orda. Null come make.
static func make_horde(shape: MapShape, look: MapLook) -> ShaderMaterial:
	if not _has_tables(shape, look):
		return null
	return _made(load(HORDE_SHADER) as Shader, HORDE_PRIORITY, look.silhouette_enemy, shape, look)


## La sagoma di un élite col suo corpo di ossa: viola come quella dell'orda, una per corpo. Null come make.
static func make_elite(shape: MapShape, look: MapLook) -> ShaderMaterial:
	if not _has_tables(shape, look):
		return null
	return _made(load(ELITE_SHADER) as Shader, HORDE_PRIORITY, look.silhouette_enemy, shape, look)


static func _has_tables(shape: MapShape, look: MapLook) -> bool:
	if shape == null or look == null or shape.height_image == null or shape.cell <= 0.0:
		return false
	if Vector2i(shape.height_image.get_size()) != shape.grid_size():
		push_error("FigureSilhouette: il terreno di '%s' è di misura sbagliata." % shape.resource_path)
		return false
	return true


static func _made(shader: Shader, priority: int, color: Color, shape: MapShape, look: MapLook) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	material.render_priority = priority
	material.set_shader_parameter(&"flat_color", Color(color, look.silhouette_alpha))
	material.set_shader_parameter(&"margin", look.silhouette_margin)
	material.set_shader_parameter(&"ground_map", shape.height_image)
	material.set_shader_parameter(&"ground_range", Vector2(shape.height_min, shape.height_max))
	material.set_shader_parameter(&"table_origin", shape.rect.position)
	material.set_shader_parameter(&"table_cell", shape.cell)
	return material


## Mette la sagoma a un corpo, senza toccare il materiale con cui si disegna. `texture` è il
## disegno della figura (null = tutta la sua forma, la capsula); si richiama quando cambia.
## Senza materiale la toglie.
static func dress(body: GeometryInstance3D, material: ShaderMaterial, texture: Texture2D) -> void:
	if material != null:
		material.set_shader_parameter(&"sprite", texture)
	body.material_overlay = material


## Per le prove: accende e spegne la sagoma.
static func teach_view(material: ShaderMaterial, shown: bool) -> void:
	if material != null:
		material.set_shader_parameter(&"shown", shown)
