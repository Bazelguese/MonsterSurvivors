class_name SummonsConfig
extends Resource
## Come si muovono e si vedono le creature evocate (sistema Evocazioni, passo
## M25: Sproutlings, Shadow Brood). I numeri del gioco (quante, danno, durata,
## raggio, morso) sono nei file delle mosse; qui quelli comuni a tutte.
## I valori veri sono in data/config/summons.tres.

## Quante creature al massimo insieme in campo, per ogni sprite (pool creato
## all'avvio: un MultiMesh per sprite, coi riquadri pronti).
@export var capacity: int = 64
## Gli sprite delle mosse che evocano: i loro MultiMesh si fanno all'avvio
## (uno sprite che non c'è si aggiunge la prima volta che serve).
@export var sprites: Array[Texture2D] = []
## Ogni quanti secondi di gioco una creatura cerca di nuovo il nemico più
## vicino (le creature sono sfasate fra loro).
@export var retarget_seconds: float = 0.25
## Un nemico è preda se sta entro il raggio della mossa dal centro (o dal
## domatore), più home_slack unità.
@export var home_slack: float = 0.5
## Dove nascono le creature al lancio: in cerchio attorno al centro, a
## spawn_spread volte il raggio della mossa (e lì tornano quando non hanno
## prede).
@export var spawn_spread: float = 0.35
## Quanto stanno lontane fra loro (volte la loro altezza): se sono più vicine
## si scostano.
@export var separation: float = 0.5
## Si fermano a contact volte il loro morso dal nemico che inseguono.
@export var contact: float = 0.8
@export_group("Ostacoli della mappa")
## Valgono solo con una mappa. Fin dove una creatura cerca la strada attorno a un ostacolo, in
## caselle della griglia delle strade; quante ne guarda al massimo in una ricerca; e quante
## ricerche fa al massimo ogni volta che sceglie la preda.
@export var path_window: int = 16
@export var path_cells_most: int = 600
@export var path_tries: int = 3
## Quante ricerche si fanno al massimo in un passo, fra tutte: una che non trova niente dura un
## paio di millisecondi. A chi resta fuori tocca al passo dopo.
@export var path_searches_per_step: int = 1
## Per quanti secondi di gioco ricorda che un posto non si raggiunge.
@export var path_keep_seconds: float = 1.0
@export_group("Aspetto")
## Saltellano correndo: alti hop_height volte la loro altezza, hop_hz salti
## al secondo di gioco.
@export var hop_height: float = 0.12
@export var hop_hz: float = 3.0
## Secondi di gioco per spuntare e per sparire (crescono o si rimpiccioliscono).
@export var pop_seconds: float = 0.2
## Quanto si accendono quando mordono (1 = niente) e per quanti secondi di gioco.
@export var bite_glow: float = 1.8
@export var bite_flash_seconds: float = 0.12
## Il contorno del colore dell'elemento (come gli alleati): spesso
## outline_width volte lo sprite; il riquadro è più grande di margin per lato.
@export var outline_width: float = 0.025
@export var margin: float = 0.04
## La nuvoletta di polvere quando nasce una creatura: raggio puff_size volte
## la sua altezza.
@export var puff_size: float = 0.6
