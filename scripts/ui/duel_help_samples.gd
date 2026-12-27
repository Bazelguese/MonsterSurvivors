class_name DuelHelpSamples
extends RefCounted
## Per le prove: gli interventi che le mosse riviste (passo N7) non hanno più,
## tenuti da parte in data/duel/help_samples/. Così i pezzi degli interventi
## (taglio, stato, prezzo, attacchi dopo) si provano sempre sugli stessi casi,
## anche se in partita quelle mosse servono solo ad attaccare.

const FOLDER: String = "res://data/duel/help_samples/%s.tres"


## La mossa di data/moves/, con l'intervento di prima se ora non ne ha. Col nome che
## finisce in _before ha quello di prima anche se adesso ne ha un altro.
static func move(path: String) -> TechniqueData:
	var before: bool = path.ends_with("_before")
	var found: TechniqueData = load("res://data/moves/%s.tres" % path.trim_suffix("_before"))
	return with_help(found, before)


static func with_help(found: TechniqueData, before: bool = false) -> TechniqueData:
	var sample: String = FOLDER % found.source_file().resource_path.get_file().get_basename()
	if found.duel == null or not (found.duel.attack_only or before) or not ResourceLoader.exists(sample):
		return found
	var copy: TechniqueData = found.duplicate() as TechniqueData
	copy.origin = found.source_file()
	copy.duel = found.duel.duplicate() as DuelMoveData
	copy.duel.attack_only = false
	copy.duel.intervention = load(sample)
	return copy
