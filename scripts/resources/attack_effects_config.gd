class_name AttackEffectsConfig
extends Resource
## Come si vedono colpi e tecniche: effetti a terra animati dal codice.
## I valori veri sono in data/config/attack_effects.tres.
## Tutti i tempi sono secondi di gioco: in Focus rallentano con il resto.

## Quanti effetti possono esistere insieme: la memoria si prepara una volta sola.
@export var pool_size: int = 0
## Quanto sono luminosi tutti gli effetti (1 = normale).
@export_range(0.1, 3.0, 0.05) var brightness: float = 1.0

@export_group("Durate")
## Onda che si allarga dal centro al bordo (cerchi).
@export var shockwave_seconds: float = 1.0
## Fronte che avanza dalla punta al bordo lontano (coni).
@export var sweep_seconds: float = 1.0
## Più fronti in fila.
@export var waves_seconds: float = 1.0
## Getto lungo una linea, in tutto.
@export var beam_seconds: float = 1.0
## Getto: in che quota della durata la punta arriva in fondo; poi si stringe.
@export_range(0.05, 0.95, 0.01) var beam_head_fraction: float = 0.3
## Scoppio: onda, lampo e raggi.
@export var burst_seconds: float = 1.0
## Spuntoni di un colpo solo: quanto restano fuori, in tutto.
@export var spikes_seconds: float = 1.0
## Cura e potenziamento attorno al domatore.
@export var heal_seconds: float = 1.0
## Scatto: per quanto resta la scia dopo che il mostro è arrivato.
@export var dash_tail_seconds: float = 0.0
## Scatto senza una linea mirata (verso il domatore): larghezza della scia, in unità.
@export var dash_width: float = 0.0

@export_group("Spuntoni")
## Quanti spuntoni.
@export var spike_count: int = 0
## Altezza e larghezza alla base di uno spuntone, in unità.
@export var spike_height: float = 0.0
@export var spike_width: float = 0.0
## Quanto ci mette uno spuntone a uscire e a rientrare, e di quanto ognuno
## parte dopo il precedente.
@export var spike_rise_seconds: float = 0.1
@export var spike_fall_seconds: float = 0.1
@export var spike_stagger_seconds: float = 0.0
## Da che raggio dell'area gli spuntoni sono grandi del tutto: in un'area più
## piccola (cristallo, tagliola, striscia) si rimpiccioliscono, non sotto
## spike_min_scale della loro misura.
@export var spike_full_radius: float = 1.0
@export_range(0.05, 1.0, 0.05) var spike_min_scale: float = 1.0

@export_group("Sfere")
## Raggio della sfera della Gemmazione disegnata a terra, in unità.
@export var sphere_mark_radius: float = 0.0

@export_group("Attorno al domatore")
## Raggio dell'anello dello scudo e del potenziamento, in unità.
@export var tamer_ring_radius: float = 0.0

@export_group("Reazioni")
## Quanti scoppi di reazione al massimo per volta.
@export var reaction_bursts_max: int = 0
## Raggio dello scoppio delle reazioni senza area, in unità.
@export var reaction_min_radius: float = 0.0
## Scossa a catena: larghezza e durata del lampo tra due nemici.
@export var chain_width: float = 0.0
@export var chain_seconds: float = 1.0
