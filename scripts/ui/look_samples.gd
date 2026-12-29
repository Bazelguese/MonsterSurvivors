class_name LookSamples
extends RefCounted
## Solo per le prove: cosa far indossare al domatore. "1", "2", "3" sono i set interi del guardaroba (Corvo,
## Palombaro, Cervo), "mix" un pezzo di ognuno, "0" gli abiti della classe.

const MIXED: Array[StringName] = [&"raven", &"diver", &"stag", &"raven", &"diver"]


static func named(what: String, wardrobe: GearWardrobeData) -> TamerLook:
	var out: TamerLook = TamerLook.new()
	if what == "mix":
		out.families = MIXED.duplicate()
	elif int(what) > 0:
		out.put_all(wardrobe.own_sets()[int(what) - 1])
	return out


## Il modello ha addosso proprio questo.
static func is_worn(model: TamerModel, look: TamerLook, tamer_class: ClassData) -> bool:
	var layers: Array[GearPieceData] = GearOutfit.layers(model.wardrobe, look.pieces(tamer_class, model.wardrobe))
	return model.body().mesh == GearOutfit.figure(layers) and model.cloth == GearOutfit.sheet(layers, look.scarf(tamer_class, model.wardrobe))
