class_name EnemyData
extends Resource
## Dati di un tipo di nemico dell'orda. Un file .tres per tipo in data/enemies/.

@export var display_name: String = ""
## I tipi del nemico: nessuno, uno o due. Decidono a quali colpi è debole.
@export var types: Array[TypeData] = []
@export var max_hp: float = 0.0
## Velocità in unità al secondo.
@export var move_speed: float = 0.0
## Danno al secondo inflitto al domatore mentre lo tocca.
@export var contact_damage_per_second: float = 0.0
## Raggio in unità: vale sia per il disegno sia per le collisioni.
@export var radius: float = 0.0
@export var color: Color = Color.WHITE
## Colore della fascia esterna: quello del secondo tipo. Con un tipo solo va
## messo uguale a "color".
@export var ring_color: Color = Color.WHITE
## Sprite della versione corrotta (64x64, da art/sprites/). Se manca, il nemico
## è disegnato come un disco dei colori sopra.
@export var sprite: Texture2D
## Lato del riquadro dello sprite, in unità: lo sprite appoggia i piedi a terra.
## Non cambia le collisioni, che usano "radius".
@export var sprite_size: float = 0.0
## Da che parte guarda il disegno: gli sprite si specchiano per guardare verso
## dove vanno. Spento = guarda a sinistra (la regola dei prompt).
@export var sprite_faces_right: bool = false
