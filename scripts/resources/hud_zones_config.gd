class_name HudZonesConfig
extends Resource
## I tempi delle zone dello schermo di gioco (docs/superpowers/specs/
## 2026-12-26-interfaccia-brughiera-design.md, "In partita"). I valori veri sono in
## data/config/hud_zones.tres. Secondi veri; non passano mentre le zone sono nascoste.

## Quanto resta un avviso, e quanto se ce ne sono altri in fila.
@export var notice_seconds: float = 1.0
@export var busy_seconds: float = 1.0
## Con almeno long_queue avvisi in fila si va più in fretta, se no le notizie arrivano vecchie.
@export var long_queue: int = 3
@export var rush_seconds: float = 1.0
## La creatura vicina alla partenza: per quanto si dice dov'è anche quando si è lontani.
@export var event_open_seconds: float = 0.0
## Il suggerimento di un luogo: quante volte per partita, e per quanto.
@export var hint_times: int = 0
@export var hint_seconds: float = 0.0
## All'inizio: per quanto si leggono i tasti (metà per la sella, metà per la mappa).
@export var start_seconds: float = 0.0
## Entro quante unità un élite, o il posto di un evento, prende il centro.
@export var foe_near: float = 0.0
@export var event_near: float = 0.0
## Lo schermo che respira: una frase nuova si legge per open_seconds (e open_more_seconds per ogni riga
## oltre la prima), poi si ritira; se cambiano solo i suoi numeri resta aperta ancora live_seconds.
@export var open_seconds: float = 1.0
@export var open_more_seconds: float = 0.0
@export var live_seconds: float = 1.0
## Le notifiche: quante linguette al massimo, quanti annunci già passati si rileggono nel cassetto, e per
## quanto si tiene premuto N per togliere quella in cima.
@export var tabs_most: int = 5
@export var drawer_past: int = 4
@export var remove_seconds: float = 0.6
## Quanto ci mette un pezzo a crescere e a ritirarsi.
@export var swell_seconds: float = 0.2
