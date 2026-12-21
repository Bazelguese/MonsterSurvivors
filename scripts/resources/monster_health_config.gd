class_name MonsterHealthConfig
extends Resource
## Numeri della vita dei mostri che non dipendono dal mostro (DESIGN.md, I
## mostri, "Vita dei mostri"). I valori veri sono in
## data/config/monster_health.tres. Tutti segnaposto. Vita e difese di ogni
## mostro le fa la Squadra con MonsterStatsConfig.

## Secondi di gioco a terra prima di rialzarsi da solo.
@export var knockout_seconds: float = 0.0
## Con che parte della vita massima si rialza (0.5 = metà), da solo o col domatore.
@export_range(0.0, 1.0) var revive_life_share: float = 0.0
## Il domatore rialza un mostro a terra se gli sta entro questa distanza
## (unità) per tamer_revive_seconds secondi di gioco di fila.
@export var tamer_revive_radius: float = 0.0
@export var tamer_revive_seconds: float = 0.0
## Dopo quanti secondi di gioco senza colpi la vita comincia a tornare, e
## quanta ne torna ogni secondo (parte della vita massima: 0.01 = 1%).
@export var regen_delay_seconds: float = 0.0
@export var regen_share_per_second: float = 0.0
## Se la vita torna anche mentre c'è un élite in campo (vivo, non sconfitto).
## Spento (deciso da Davide il 2026-12-21): durante lo scontro non torna.
@export var regen_during_elite: bool = false
## Per debolezze e resistenze dei mostri (le stesse dei nemici).
@export var type_chart: TypeChart
