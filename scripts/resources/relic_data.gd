class_name RelicData
extends Resource
## Un cimelio (mappa delle zone, docs/PIANO_ZONE.md, sezione 3): si prende dopo ogni
## guardiano e cambia una regola, nella partita (la applica chi riceve i segnali di
## ZonesRelics) e nel duello (DuelRelics). I file sono in data/zones_spike/relic_*.tres.

enum Kind { HOURGLASS, COMET, STRINGS, MORTAR, GLASS, SEED, WHISTLE, CHAIR, BELL, SADDLE, STAFF, BOOTS, BANNER, HORN, ROD }
enum Family { FOCUS, REACTIONS, SQUAD, TAMER, ARMIES }

const FAMILY_NAMES: PackedStringArray = ["Focus", "Reazioni", "Squadra", "Domatore", "Eserciti"]

@export var kind: Kind = Kind.HOURGLASS
@export var family: Family = Family.FOCUS
@export var display_name: String = ""
@export var color: Color = Color.WHITE
@export var picture: Texture2D
## Il cimelio in 3D e il suo tessuto (tools/relic_model.py). Senza, si vede la foto.
@export var model: PackedScene
@export var cloth: Texture2D
## Cosa fa nella partita, e cosa nel duello col boss.
@export_multiline var sentence: String = ""
@export_multiline var duel_sentence: String = ""
## La misura dell'effetto nella partita e nel duello; cosa vuol dire dipende dal cimelio.
@export var amount: float = 0.0
@export var duel_amount: float = 0.0
## Quanti (elementi, mosse, nemici, battuti), fin dove, dopo quanto.
@export var count: int = 0
@export var radius: float = 0.0
@export var seconds: float = 0.0
## Parafulmine: l'elemento del segno che lascia sul boss.
@export var element: TypeData


## Il cimelio di questo tipo in un elenco, o null.
static func find(list: Array[RelicData], wanted: Kind) -> RelicData:
	for relic: RelicData in list:
		if relic.kind == wanted:
			return relic
	return null
