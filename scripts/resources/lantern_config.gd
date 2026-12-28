class_name LanternConfig
extends Resource
## La lanterna del domatore (TamerLantern): il ferro della Bardatura quando lei non c'è.

@export_group("Come pende")
## Quanto è alta (il modello è alto circa 1,2).
@export var size: float = 0.42
## Quanto pesa e quanto si smorza mentre dondola.
@export var gravity: float = 15.0
@export var damping: float = 2.6
## Di quanti gradi si può inclinare al massimo.
@export var swing_most: float = 62.0
## Resta fuori dal cappotto: quanto lontana dall'asse del domatore.
@export var keep_out: float = 0.44
## Oltre questo salto in un colpo solo è stato spostato: niente dondolio.
@export var jump: float = 1.5

@export_group("Si chiude e si apre")
## Le piastre che diventano lanterna: dopo quanto lasciano il mucchio, quanto ci mette ognuna, quanto dopo la prima.
@export var fold_after: float = 0.24
@export var fold_seconds: float = 0.34
@export var fold_step: float = 0.022
## Quanto è grande una piastra quando arriva (1 = come sulla bestia).
@export_range(0.0, 1.0) var fold_size: float = 0.24
## Una piastra appena chiusa scatta al suo posto in tanti secondi.
@export var lock_seconds: float = 0.10
## La fiamma si accende in tanti secondi, con un lampo che cala.
@export var kindle_seconds: float = 0.22
@export_range(0.0, 1.0) var flash: float = 0.6
@export var flash_seconds: float = 0.5

@export_group("La luce")
@export var light_lift: float = 0.10
## Appena sceso la luce ai piedi prende il colore della fiamma: quanto, per quanti secondi, e in quanti torna com'era.
@export_range(0.0, 1.0) var tint: float = 0.75
@export var tint_seconds: float = 5.0
@export var tint_fade: float = 2.0
