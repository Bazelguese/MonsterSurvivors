class_name HitEffectsConfig
extends Resource
## I numeri del danno, in pixel art. (La stella dell'impatto e le scintille
## le disegna il sistema AttackEffects.)
## I valori veri sono in data/config/hit_effects.tres.
## Tutti i tempi sono secondi di gioco: in Focus rallentano con il resto.

## Il foglio con le dieci cifre (pixel art fatta dal forno).
@export var digits: VfxSheet
## Le scale di colori degli elementi: il numero prende quella del colpo.
@export var ramps: VfxRamps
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
## Quanto è grande (1 = come sono disegnate le cifre).
@export var number_scale: float = 1.0
## Distanza tra una cifra e la successiva, in pixel del foglio.
@export var digit_advance: float = 6.0
## Appena nato è più grande di tanto (quota), poi torna normale...
@export var number_pop: float = 0.0
## ...in questa quota della sua durata.
@export_range(0.01, 1.0, 0.01) var number_pop_fraction: float = 0.2
## Nell'ultima quota della sua durata i pixel cadono via a scacchi.
@export_range(0.01, 1.0, 0.01) var number_fade_fraction: float = 0.3
## Un colpo sulla debolezza ha il numero più grande di tanto (1 = uguale).
@export var weak_scale: float = 1.0
## Colore dell'elemento più vicino a questo: quello dei numeri quando è il
## domatore a prendere il colpo.
@export var tamer_color: Color = Color.WHITE
