class_name TypeData
extends Resource
## Un elemento: nome e colore. Chi è debole a chi sta nella tabella degli
## elementi (data/types/chart.tres), non qui.

@export var display_name: String = ""
@export var color: Color = Color.WHITE
## I gesti che hanno le mosse del catalogo di questo elemento (MOSSE.md,
## sezione 4, "I gesti di ogni elemento"): da 6 a 8 dei 17.
@export var gestures: Array[TechniqueData.Gesture] = []
## Lo stato di questo elemento (DESIGN.md, Elementi, "Stati"): quello che
## lasciano le sue mosse (TechniqueData.fill_states) e che Chomp guarda per il
## danno in più.
@export var element_state: ElementState = ElementState.NONE
## I numeri dello stato che lascia una mossa normale di questo elemento, quando
## la mossa non ne ha di suoi (una mossa "forte di effetto" li scrive nel suo
## file). state_seconds: quanti secondi di gioco dura. state_amount: quanto è
## forte, e cosa vuol dire dipende dallo stato: bruciatura = danno al secondo
## (segue la Potenza), rallentato = quota di velocità tolta (0.35 = il 35%),
## indebolito = quota di danno in meno al domatore (0.3 = -30%), armatura
## rotta = danno in più preso da tutti (0.2 = +20%); sbilanciato, confuso,
## carico e corrotto non lo usano (i loro numeri fissi sono in
## data/config/enemy_states.tres).
@export var state_seconds: float = 0.0
@export var state_amount: float = 0.0

## Gli stati degli elementi. BURN: bruciatura che cresce (Fuoco). SLOW:
## rallentato (Acqua). UNBALANCED: sbilanciato (Terra). WEAKENED: indebolito
## (Natura). CONFUSED: confuso (Aria). CHARGED: carico (Fulmine).
## ARMOR_BROKEN: armatura rotta (Metallo). CORRUPTED: corrotto (Corruzione).
enum ElementState { NONE, BURN, SLOW, UNBALANCED, WEAKENED, CONFUSED, CHARGED, ARMOR_BROKEN, CORRUPTED }


## Il nome con la preposizione davanti: "a Metallo", "ad Aria".
func to_name() -> String:
	return ("ad %s" if display_name.begins_with("A") else "a %s") % display_name
