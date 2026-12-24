class_name FigureSilhouette
extends RefCounted
## La sagoma di chi è coperto dalla mappa (docs/PIANO_CANYON.md, passo K3b): una seconda
## passata della stessa figura (material_overlay, shaders/figure_silhouette.gdshader), solo
## nei pixel dove si vede il terreno o una roccia che le sta davanti; non sopra un'altra
## figura davanti alla roccia (le eccezioni sono scritte nello shader). Colore, copertura e margine sono quelli della
## mappa (MapLook), il tetto è quello di MapShape. Un materiale per figura: porta il suo
## disegno.

const SHADER: Shader = preload("res://shaders/figure_silhouette.gdshader")
## Prima di tutte le altre cose trasparenti: acqua e ombre (-1), effetti e aloni (da 0 in su),
## se stanno davanti alla pietra, si disegnano dopo e le restano sopra. Le cose opache davanti
## le esclude lo shader.
const ALLY_PRIORITY: int = -3
## Quanti punti si guardano al massimo fra la figura e l'occhio (uno ogni mezza cella della
## tabella; più radi se non bastano).
const COVER_SAMPLES: int = 96
## Di quanto ciò che si vede può stare sopra il tetto della tabella ed essere ancora la mappa
## (unità): lo scarto fra la tabella, letta a tratti, e i triangoli disegnati.
const MAP_SLACK: float = 0.06
## Quanto può pendere rispetto allo schermo ciò che si vede per contare come uno sprite
## rivolto alla camera (tangente: poco più di mezzo grado), oltre
## all'arrotondamento della profondità. Più largo, e più facce di pietra perdono la sagoma.
const FACING_SLACK: float = 0.01


## La sagoma di un alleato, da dare a dress. Null, cioè niente sagoma, se manca l'aspetto o
## se la mappa non ha le due tabelle di quote, tetto e terreno.
static func make(shape: MapShape, look: MapLook) -> ShaderMaterial:
	if shape == null or look == null or shape.roof_image == null or shape.height_image == null \
			or shape.cell <= 0.0:
		return null
	if Vector2i(shape.roof_image.get_size()) != shape.grid_size() or Vector2i(shape.height_image.get_size()) != shape.grid_size():
		push_error("FigureSilhouette: il tetto o il terreno di '%s' è di misura sbagliata." % shape.resource_path)
		return null
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.render_priority = ALLY_PRIORITY
	material.set_shader_parameter(&"flat_color", Color(look.silhouette_ally, look.silhouette_alpha))
	material.set_shader_parameter(&"margin", look.silhouette_margin)
	material.set_shader_parameter(&"roof_map", shape.roof_image)
	material.set_shader_parameter(&"roof_range", Vector2(shape.roof_min, shape.roof_max))
	material.set_shader_parameter(&"ground_map", shape.height_image)
	material.set_shader_parameter(&"ground_range", Vector2(shape.height_min, shape.height_max))
	material.set_shader_parameter(&"roof_origin", shape.rect.position)
	material.set_shader_parameter(&"roof_cell", shape.cell)
	material.set_shader_parameter(&"cover_samples", COVER_SAMPLES)
	material.set_shader_parameter(&"map_slack", MAP_SLACK)
	material.set_shader_parameter(&"facing_slack", FACING_SLACK)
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
