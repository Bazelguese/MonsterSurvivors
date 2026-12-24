class_name FigureSilhouette
extends RefCounted
## La sagoma di chi è coperto dalla mappa (docs/PIANO_CANYON.md, passo K3b): una seconda
## passata della stessa figura (material_overlay, shaders/figure_silhouette.gdshader), solo
## dove le stanno davanti terreno o rocce. Colore, copertura e margine sono quelli della
## mappa (MapLook), il tetto è quello di MapShape. Un materiale per figura: porta il suo
## disegno.

const SHADER: Shader = preload("res://shaders/figure_silhouette.gdshader")
## La sagoma è dipinta sulla pietra che copre: viene prima di acqua e ombre (-1), effetti e
## aloni (da 0 in su), che se stanno davanti alla pietra le restano sopra.
const ALLY_PRIORITY: int = -3
## Quanti punti si guardano al massimo fra la figura e l'occhio (uno ogni mezza cella della
## tabella; più radi se non bastano).
const COVER_SAMPLES: int = 96


## La sagoma di un alleato, da dare a dress. Null, cioè niente sagoma, se manca l'aspetto o
## se la mappa non ha il tetto.
static func make(shape: MapShape, look: MapLook) -> ShaderMaterial:
	if shape == null or look == null or shape.roof_image == null or shape.cell <= 0.0:
		return null
	if Vector2i(shape.roof_image.get_size()) != shape.grid_size():
		push_error("FigureSilhouette: il tetto di '%s' è di misura sbagliata." % shape.resource_path)
		return null
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.render_priority = ALLY_PRIORITY
	material.set_shader_parameter(&"flat_color", Color(look.silhouette_ally, look.silhouette_alpha))
	material.set_shader_parameter(&"margin", look.silhouette_margin)
	material.set_shader_parameter(&"roof_map", shape.roof_image)
	material.set_shader_parameter(&"roof_range", Vector2(shape.roof_min, shape.roof_max))
	material.set_shader_parameter(&"roof_origin", shape.rect.position)
	material.set_shader_parameter(&"roof_cell", shape.cell)
	material.set_shader_parameter(&"cover_samples", COVER_SAMPLES)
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
