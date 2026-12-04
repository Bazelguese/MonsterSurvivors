class_name TypeData
extends Resource
## Un elemento: nome e colore. Chi è debole a chi sta nella tabella degli
## elementi (data/types/chart.tres), non qui.

@export var display_name: String = ""
@export var color: Color = Color.WHITE
## I gesti che hanno le mosse del catalogo di questo elemento (MOSSE.md,
## sezione 4, "I gesti di ogni elemento"): da 6 a 8 dei 17.
@export var gestures: Array[TechniqueData.Gesture] = []
## Lo stato di questo elemento (MOSSE.md, sezione 2, "Stati"): quello che le
## sue mosse lasciano e che Chomp guarda per il danno in più. Nel codice di
## oggi ci sono solo bruciatura, rallentato, armatura rotta (il "prende più
## danno" di Ruggine e Spine velenose) e corrotto (il segno della Corruzione);
## gli altri arrivano col passo M19 e intanto non si trovano su nessun nemico.
@export var element_state: ElementState = ElementState.NONE

## Gli stati degli elementi. BURN: bruciatura (Fuoco). SLOW: rallentato
## (Acqua). UNBALANCED: sbilanciato (Terra). WEAKENED: indebolito (Natura).
## CONFUSED: confuso (Aria). CHARGED: carico (Fulmine). ARMOR_BROKEN: armatura
## rotta (Metallo). CORRUPTED: corrotto (Corruzione).
enum ElementState { NONE, BURN, SLOW, UNBALANCED, WEAKENED, CONFUSED, CHARGED, ARMOR_BROKEN, CORRUPTED }
