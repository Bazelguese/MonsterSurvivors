class_name FruitNumbers
extends Resource
## I numeri di un frutto: ogni FruitData ne ha due, da normale e da maturo. Quelli che un
## frutto non usa restano al valore di partenza, che non cambia niente. Li scrive tools/fruits.py.

@export_group("Nell'orda")
## Quanti colpi al posto di uno.
@export var copies: int = 1
## Quando è a caso, fino a quanti (0 = sempre copies).
@export var copies_most: int = 0
## Ventaglio: quanto è aperto, in gradi. Picciolo: quanto fa a chi ci passa in mezzo, in parti del colpo.
@export var fan: float = 0.0
@export var tie_share: float = 0.0
## Quante volte un fantasma lo ripete, e quanti compagni attaccano con lui.
@export var ghosts: int = 0
@export var mates: int = 0
## Larghezza, velocità, danno del colpo, e tempo fra un attacco e l'altro (1 = come sempre).
@export var size: float = 1.0
@export var pace: float = 1.0
@export var damage: float = 1.0
@export var interval: float = 1.0
## Quanto cresce, al massimo, aspettando fra un colpo e l'altro (1.5 = +150%).
@export var wait_growth: float = 0.0
## Di quanto si accorcia l'attesa a ogni attacco di fila, e fin dove (0 = no).
@export var rush_step: float = 0.0
@export var rush_least: float = 1.0
## Quanto cresce a ogni nemico toccato, e fino a quante volte.
@export var touch_growth: float = 0.0
@export var touch_most: float = 1.0
## Quanti nemici in più attraversa chi si ferma sul primo.
@export var pierces: int = 0
## Giri dell'orbita o della spirale, andate e ritorni, rimbalzi, sparizioni, volte che si rimette in guardia.
@export var rounds: int = 0
## Insegue: gradi al secondo. Quanto va più lontano. In guardia: quanti insieme.
@export var turn_speed: float = 0.0
@export var reach: float = 1.0
@export var guards: int = 0
## In quanti acini si divide.
@export var pips: int = 0
## Trapassa tutto, rocce comprese (chi salta di nemico in nemico fa pierces salti in più).
@export var drills: bool = false
## Scoppio attorno a chi tocca: quanto è largo e quanto fa, in parti del colpo.
@export var blast_radius: float = 0.0
@export var blast_share: float = 0.0
## Fulmini: su quanti vicini, e quanto fanno.
@export var bolts: int = 0
@export var bolt_share: float = 0.0
## Il seme: in quanti colpi piccoli sboccia.
@export var seeds: int = 0
## La bocca che resta attaccata: quanto fa un morso, in parti del colpo; quanta vita ne torna, e al più
## quanta al secondo, in parti di quella massima.
@export var bite_share: float = 0.0
## A quanti nemici si attacca ogni colpo.
@export var mouths: int = 0
@export var leech_share: float = 0.0
@export var leech_most: float = 0.0
## Il danno che avanza passa al vicino: per quante volte, e moltiplicato per quanto la prima.
@export var spills: int = 0
@export var spill_share: float = 1.0
## Ogni nemico toccato toglie tanti secondi alle ricariche di quel mostro, al più tanti ad attacco.
@export var recharge: float = 0.0
@export var recharge_most: float = 0.0
## Quanto è forte lo stato che lascia (1 = quello del suo elemento).
@export var state_power: float = 0.0
## Per quanti secondi ferma chi tocca (FruitData.hold).
@export var hold_seconds: float = 0.0
## Quanta strada fa fare a chi tocca.
@export var shove: float = 0.0
## Chi vola via ferisce chi urta, in parti del colpo.
@export var shove_share: float = 0.0
## Il muretto dove finisce: quanto è largo e quanto dura.
@export var wall_width: float = 0.0
@export var wall_seconds: float = 0.0
## Danno di una puntura del chiodo, in parti del danno del colpo.
@export var nail_share: float = 0.0
## Raggio: danno nello stesso tempo, in parti dell'attacco di sempre, e quanto è più lungo.
@export var beam_share: float = 0.0
@export var beam_reach: float = 1.0
## Nella forma di un compagno, ma anche il suo colpo di sempre.
@export var own_too: bool = false
## Quanti frutti a caso a ogni attacco.
@export var draws: int = 0
@export_group("Nel duello")
@export var duel_amount: float = 0.0
## FRIGHTEN: di quanto indebolisce (duel_amount dice ogni quanto capita).
@export var duel_depth: float = 0.0
@export var duel_turns: int = 0
@export var duel_count: int = 0
## Quante volte si tirano le percentuali degli altri suoi frutti.
## Vale solo ogni tanti attacchi (0 = sempre).
@export var duel_every: int = 0
@export var duel_rolls: int = 1
