class_name BodyPartData
extends Resource
## Una parte del corpo di un mostro a uno stadio (MOSTRI.md, "Parti del
## corpo"): decide quali mosse del catalogo del corpo può imparare, e di che
## elemento sono (quello della parte nel disegno; se non ne ha uno chiaro, il
## primo del mostro). Sottorisorsa dei file di data/monsters/: la stessa parte
## si ripete negli stadi in cui c'è.

@export var part: TechniqueData.BodyPart = TechniqueData.BodyPart.NONE
@export var type: TypeData
