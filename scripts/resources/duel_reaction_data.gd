class_name DuelReactionData
extends Resource
## Cosa fa una reazione nel duello col boss, oltre allo scoppio (docs/DESIGN.md, "Le reazioni
## nel duello"). Una per coppia di elementi, ognuna diversa. Le scrive tools/duel_reactions.py
## in data/config/duel_reactions.tres.

## Nell'ordine: Incendio, Vampata, Vapore, Fusione, Vetrificato, Detonazione, Ruggine,
## Corrente, Sabbie mobili, Fioritura, Risacca, Radici, Tempesta di sabbia, Folgorite, Filone,
## Polline, Rigoglio, Innesto, Affilatura, Calamita, Corrente ascensionale, Mutazione, Oblio,
## Spolpato, Escrescenza, Ritorno, Fermo immagine, Proiettile vivo.
enum Kind {
	FIRE_UP, FLARE, HIDE_TAMER, MERGE, GLASS, BLAST, RUST, POOL, SINK, FLOWER, TIDE, ROOT, SAND, PILLAR, VEIN,
	KEEP_MARK, RENEW, GRAFT, SHARPEN, MAGNET, LIFT, MUTATE, OBLIVION, FLAY, GROWTH, REWIND, FREEZE, FLING,
}

@export var reaction: ReactionData
@export var kind: Kind = Kind.FIRE_UP
## Sulla carta, prima di confermare: cosa succederà, e il prezzo (solo la Corruzione). {n} è il
## numero di adesso, {m} quello del prezzo.
@export var text: String = ""
@export var price: String = ""
## Al posto di text quando adesso non servirebbe a niente: resta lo scoppio.
@export var idle: String = ""
## Gli stessi quando la fa un colpo dato in difesa, nel turno del boss (vuoto = come sopra).
@export var help_text: String = ""
@export var help_price: String = ""
## Appena scattata, sotto il suo nome. {n} come sopra.
@export var told: String = ""
## Finché vale, accanto al boss ("" = non resta niente). {n} il numero, {t} i giri che restano.
@export var chip: String = ""

@export_group("Numeri")
## Quanto è forte: una parte della vita massima del boss per quelle che feriscono, una parte
## del danno o del prezzo per le altre.
@export var amount: float = 0.0
## Quanti: strati, tacche, il massimo di cose contate.
@export var count: int = 0
## Per quanti giri resta.
@export var turns: int = 0
## Il prezzo: una parte della vita del domatore, o quanto è più forte il boss.
@export var price_amount: float = 0.0

@export_group("Scena")
## Il disegno quando scatta, e quello di quando colpisce ancora (vuoto = lo stesso).
@export var sheet: VfxSheet
@export var again_sheet: VfxSheet
## L'elemento che dà il colore.
@export var element: TypeData


func again() -> VfxSheet:
	return again_sheet if again_sheet != null else sheet
