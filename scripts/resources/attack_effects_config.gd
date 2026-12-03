class_name AttackEffectsConfig
extends Resource
## Come si vedono i colpi ad area: forme a terra animate dal codice.
## I valori veri sono in data/config/attack_effects.tres.
## Tutti i tempi sono secondi di gioco: in Focus rallentano con il resto.

## Quanti effetti possono esistere insieme: la memoria si prepara una volta sola.
@export var pool_size: int = 0
## Quanto si vede il fondo dell'area colpita appena parte l'effetto (0-1).
@export_range(0.0, 1.0, 0.01) var fill_alpha: float = 0.0
## Di quanto il bordo luminoso schiarisce verso il bianco (0 = colore dell'elemento).
@export_range(0.0, 1.0, 0.01) var edge_whiten: float = 0.0

@export_group("Onda (cerchi)")
## Quanto dura l'onda che si allarga dal centro al bordo.
@export var shockwave_seconds: float = 1.0
## Spessore dell'onda alla partenza, come quota del raggio: poi si assottiglia.
@export_range(0.01, 1.0, 0.01) var shockwave_band: float = 0.2

@export_group("Ventata (coni)")
## Quanto dura il fronte che avanza dalla punta al bordo lontano.
@export var sweep_seconds: float = 1.0
## Spessore del fronte alla partenza, come quota della lunghezza.
@export_range(0.01, 1.0, 0.01) var sweep_band: float = 0.2

@export_group("Getto (linee)")
## Quanto dura in tutto.
@export var beam_seconds: float = 1.0
## In che quota della durata la punta arriva in fondo: poi il getto si stringe.
@export_range(0.05, 0.95, 0.01) var beam_head_fraction: float = 0.3
## Larghezza dell'anima chiara al centro, come quota della larghezza.
@export_range(0.0, 1.0, 0.01) var beam_core: float = 0.4

@export_group("Spuntoni (cerchi)")
## Quanto restano fuori gli spuntoni, in tutto.
@export var spikes_seconds: float = 1.0
## Quanti spuntoni.
@export var spike_count: int = 0
## Altezza e larghezza alla base di uno spuntone, in unità.
@export var spike_height: float = 0.0
@export var spike_width: float = 0.0
## In che quota della durata escono, e in che quota rientrano alla fine.
@export_range(0.01, 0.5, 0.01) var spike_rise_fraction: float = 0.2
@export_range(0.01, 0.5, 0.01) var spike_fall_fraction: float = 0.3
