class_name HitEffectsConfig
extends Resource
## Effetti dei colpi: scintille colorate e numeri del danno.
## I valori veri sono in data/config/hit_effects.tres.
## Tutti i tempi sono secondi di gioco: in Focus rallentano con il resto.

@export_group("Scintille")
## Quante scintille possono esistere insieme: la memoria si prepara una volta sola.
@export var spark_pool_size: int = 0
## Scintille per ogni colpo.
@export var sparks_per_hit: int = 0
## Velocità di lato con cui schizzano via (unità al secondo).
@export var spark_speed: float = 0.0
## Spinta verso l'alto alla partenza (unità al secondo).
@export var spark_lift: float = 0.0
## Quanto in fretta ricadono (unità al secondo, ogni secondo).
@export var spark_gravity: float = 0.0
## Quanto dura una scintilla.
@export var spark_seconds: float = 1.0
## Lato di una scintilla appena nata, in unità: poi rimpicciolisce.
@export var spark_size: float = 0.0
## A che altezza da terra nascono.
@export var spark_height: float = 0.0

@export_group("Numeri del danno")
## Quanti numeri possono esistere insieme: se finiscono, si riusa il più vecchio.
@export var number_pool_size: int = 0
## Quanti numeri nuovi al massimo in un frame (un'area può colpire decine di nemici).
@export var numbers_per_frame: int = 0
## Quanto resta a schermo un numero.
@export var number_seconds: float = 1.0
## Di quanto sale mentre resta a schermo, in unità.
@export var number_rise: float = 0.0
## A che altezza da terra nasce.
@export var number_height: float = 0.0
## Di quanto può nascere spostato di lato, a caso, in unità.
@export var number_spread: float = 0.0
## Grandezza del carattere (pixel) e quanto vale un pixel nel mondo (unità).
@export var number_font_size: int = 32
@export var number_pixel_size: float = 0.01
## Spessore del contorno scuro, in pixel.
@export var number_outline: int = 0
## Appena nato è più grande di tanto (quota), poi torna normale...
@export var number_pop: float = 0.0
## ...in questa quota della sua durata.
@export_range(0.01, 1.0, 0.01) var number_pop_fraction: float = 0.2
## Sfuma nell'ultima quota della sua durata.
@export_range(0.01, 1.0, 0.01) var number_fade_fraction: float = 0.3
## Un colpo sulla debolezza ha il numero più grande di tanto (1 = uguale).
@export var weak_scale: float = 1.0
## Colore del numero quando è il domatore a prendere il colpo.
@export var tamer_color: Color = Color.WHITE
