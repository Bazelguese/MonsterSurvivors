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
## Domatore avvolto dalla medusa (Abbraccio, passo M18: nessuno può colpirlo):
## verso che colore va, e quanto (l'alfa: 0.5 = a metà strada).
@export var tamer_embrace_color: Color = Color(1.0, 1.0, 1.0, 0.0)
## Colpo subito (nemici e domatore): quanto dura il lampo.
@export_range(0.0, 2.0, 0.01) var hit_flash_seconds: float = 0.0
## Colpo subito (nemici con sprite): di quanto si schiaccia (quota dell'altezza).
@export_range(0.0, 0.8, 0.01) var hit_squash: float = 0.0

@export_group("Slancio, rinculo, caduta")
## Attacco dei mostri: di quanto scattano verso il bersaglio (unità) e, per i
## colpi senza direzione, di quanto saltano sul posto.
@export_range(0.0, 3.0, 0.01) var lunge_distance: float = 0.0
@export_range(0.0, 3.0, 0.01) var attack_jump_height: float = 0.0
## Attacco dei nemici: di quanto scattano verso il domatore (quota del lato dello sprite).
@export_range(0.0, 1.0, 0.01) var enemy_lunge_distance: float = 0.0
## Attacco: quanto si piegano in avanti (0,2 = la testa avanza di un quinto dell'altezza).
@export_range(0.0, 1.0, 0.01) var attack_lean: float = 0.0
## Colpo subito dai nemici: di quanto rinculano (quota del lato) e quanto si piegano all'indietro.
@export_range(0.0, 1.0, 0.01) var recoil_distance: float = 0.0
@export_range(0.0, 1.0, 0.01) var hit_lean: float = 0.0
## In corsa: quanto si piegano nella direzione in cui vanno.
@export_range(0.0, 1.0, 0.01) var run_lean: float = 0.0
## In corsa: quanto si schiacciano quando toccano terra a ogni saltello (quota dell'altezza).
@export_range(0.0, 0.5, 0.01) var landing_squash: float = 0.0
## Da fermi: quanto dondolano di lato.
@export_range(0.0, 0.3, 0.005) var idle_sway: float = 0.0
## Mostro fermo in attesa di lanciare una tecnica: quanto si accuccia e quanto trema.
@export_range(0.0, 0.5, 0.01) var charge_squash: float = 0.0
@export_range(0.0, 0.2, 0.005) var charge_shake: float = 0.0
## Colpo subito dai nemici: quanto tremano di lato mentre rinculano (quota del lato).
@export_range(0.0, 0.3, 0.005) var hit_shake: float = 0.0
## Chi fluttua o vola (campo "floats" nei dati): a che altezza sta sospeso e
## di quanto sale e scende ondeggiando (quote del lato dello sprite), e quanto
## dura un'ondeggiata.
@export_range(0.0, 1.0, 0.01) var float_height: float = 0.0
@export_range(0.0, 0.5, 0.01) var float_bob: float = 0.0
@export_range(0.1, 10.0, 0.05) var float_bob_seconds: float = 1.0
## Nemico che va a terra: quanto ci mette a cadere, quanto a rialzarsi e
## quanto salta mentre cade (quota dell'altezza).
@export_range(0.01, 2.0, 0.01) var fall_seconds: float = 0.2
@export_range(0.01, 2.0, 0.01) var rise_seconds: float = 0.2
@export_range(0.0, 1.0, 0.01) var fall_hop: float = 0.0
