class_name SpriteAnimConfig
extends Resource
## Come si muovono gli sprite: il disegno è uno solo, lo anima il codice.
## I valori veri sono in data/config/sprite_anim.tres.
## Tutti i tempi sono secondi di gioco: in Focus rallentano con il resto.

## Respiro da fermo: di quanto si allunga e si accorcia (quota dell'altezza).
@export_range(0.0, 0.3, 0.005) var breath_amount: float = 0.0
## Respiro da fermo: quanto dura un respiro intero.
@export_range(0.1, 10.0, 0.05) var breath_seconds: float = 1.0
## Sopra questa velocità (unità al secondo) lo sprite conta come "in cammino".
@export_range(0.0, 10.0, 0.05) var move_min_speed: float = 0.0
## Quanto ci mette a passare dal respiro al molleggio e viceversa.
@export_range(0.01, 2.0, 0.01) var move_blend_seconds: float = 0.1
## Molleggio in cammino: quanta strada fa in un saltello (unità).
@export_range(0.1, 10.0, 0.05) var hop_length: float = 1.0
## Molleggio in cammino: quanto si alza (quota del lato dello sprite).
@export_range(0.0, 1.0, 0.01) var hop_height: float = 0.0
## Molleggio in cammino: di quanto si allunga in aria (quota dell'altezza).
@export_range(0.0, 0.5, 0.01) var hop_stretch: float = 0.0
## Attacco: di quanto si gonfia (quota della grandezza).
@export_range(0.0, 1.0, 0.01) var attack_pop_amount: float = 0.0
## Attacco: quanto dura il gonfiarsi.
@export_range(0.01, 2.0, 0.01) var attack_pop_seconds: float = 0.1
## Colpo subito dal domatore: di che colore lampeggia (lui è già bianco).
@export var tamer_hit_color: Color = Color.WHITE
## Colpo subito (nemici e domatore): quanto dura il lampo.
@export_range(0.0, 2.0, 0.01) var hit_flash_seconds: float = 0.0
## Colpo subito (nemici con sprite): di quanto si schiaccia (quota dell'altezza).
@export_range(0.0, 0.8, 0.01) var hit_squash: float = 0.0
