class_name LinksConfig
extends Resource
## I colpi legati: elenchi e numeri (data/config/links.tres, tutti segnaposto).
## Vuoto dove lo si chiede = colpi legati spenti. I prezzi delle gemme stanno
## nelle gemme.

@export var characters: Array[MoveCharacterData] = []
@export var gems: Array[MoveGemData] = []

@export_group("Fili")
## Quanti nemici possono stare legati insieme.
@export var max_links: int = 0
## Dopo la raffica i fili restano questi secondi di gioco, oppure close_seconds
## con Chiusura.
@export var grace_seconds: float = 0.0
@export var close_seconds: float = 0.0
## Il filo di chi muore passa al più vicino entro questa distanza.
@export var heir_radius: float = 0.0
## Filo lungo: quanto vicino a chi è colpito si viene legati.
@export var wide_radius: float = 0.0

@export_group("Misura")
## Quanto si allarga una mossa con Apripista e quella dopo una Spalla.
@export var opener_scale: float = 1.0
@export var helper_scale: float = 1.0
## Valanga: quanto cresce per ogni legato, e fin dove.
@export var snowball_per_link: float = 0.0
@export var snowball_max: float = 1.0
## Mai più di tante volte la misura fuori dalla raffica.
@export var growth_cap: float = 1.0
## Linee e coni si allungano di questa quota di quanto si allargano.
@export var length_share: float = 0.0

@export_group("Caratteri")
## Perno: quanta strada fanno i legati verso il centro (quota, e massimo).
@export var pull_share: float = 0.0
@export var pull_max: float = 0.0
## Ancora: secondi di gioco.
@export var anchor_seconds: float = 0.0
## Linfa: vita del domatore per ogni nemico preso, e massimo per mossa.
@export var sap_per_enemy: float = 0.0
@export var sap_max: float = 0.0
## Raccolto: Focus per ogni nemico che muore, e massimo per mossa.
@export var harvest_focus: float = 0.0
@export var harvest_max: float = 0.0
## Detonatore: raggio e danno (quota del colpo) di ogni scoppio.
@export var burst_radius: float = 0.0
@export var burst_damage: float = 0.0

@export_group("Raffica")
## Attesa massima (secondi di gioco) della mossa dopo un colpo in ritardo o Perno.
@export var landing_wait_max: float = 0.0
## Dopo quanti secondi di gioco dal suo primo colpo una mossa si chiude.
@export var settle_seconds: float = 0.0
## Quanto dura al massimo una tirata di Perno: la mossa dopo la aspetta. Deve
## bastare a fare pull_max alla velocità delle spinte (KNOCKBACK_SPEED dell'orda).
@export var pull_seconds: float = 0.0
## Cadute lungo i fili: Focus e carica dell'All-Out al massimo per raffica.
@export var linked_focus_max: int = 0
@export var linked_charge_max: int = 0

@export_group("Cosa si vede")
## Ogni quanti secondi veri, al massimo, si rifà l'anteprima nel Focus.
@export var preview_seconds: float = 0.1
## I fili: altezza dal terreno (unità), colore, spessore e stelle (pixel).
@export var thread_height: float = 0.0
@export var thread_color: Color = Color.WHITE
@export var thread_width: float = 1.0
@export var thread_star: float = 1.0
## Il colpo che corre lungo i fili: velocità (unità al secondo) e durata.
@export var flash_speed: float = 1.0
@export var flash_seconds: float = 0.0
## Scritte "N LEGATI" e "CATENA SPEZZATA" e scoppi di Detonatore (secondi veri).
@export var pop_seconds: float = 0.0
@export var broken_color: Color = Color.RED
@export var blast_seconds: float = 0.0
