class_name SoundsConfig
extends Resource
## Il sistema Suoni (scripts/systems/sounds.gd): volumi dei canali, effetto
## del Focus e quale suono per ogni momento. I valori veri sono in
## data/config/sounds.tres; ogni suono è un file in data/sounds/.

## Quanti suoni possono suonare insieme in tutto (i lettori creati all'avvio).
@export_range(1, 128) var voices: int = 32

@export_group("Volumi dei canali (dB)")
@export_range(-60.0, 12.0, 0.5) var world_volume_db: float = 0.0
@export_range(-60.0, 12.0, 0.5) var ui_volume_db: float = 0.0
@export_range(-60.0, 12.0, 0.5) var music_volume_db: float = 0.0

@export_group("In Focus")
## In Focus i suoni del mondo (e la musica) passano da un filtro che toglie
## gli acuti: si sentono ovattati, come sott'acqua. Fin dove arriva il filtro (Hz).
@export_range(100.0, 20000.0, 10.0) var focus_cutoff_hz: float = 20000.0
## Fuori dal Focus il filtro lascia passare fin qui (Hz): 20000 = tutto.
@export_range(100.0, 20000.0, 10.0) var normal_cutoff_hz: float = 20000.0
## Di quanto si abbassano mondo e musica in Focus (dB).
@export_range(-30.0, 0.0, 0.5) var focus_volume_db: float = 0.0
## In Focus i suoni del Mondo vanno anche più lenti e più gravi, come un
## nastro rallentato (deciso da Davide il 2026-12-04): il loro tono e la loro
## velocità si moltiplicano per questo (1 = come fuori, 0,5 = un'ottava sotto
## e lunghi il doppio). L'Interfaccia non cambia.
@export_range(0.1, 1.0, 0.01) var focus_world_pitch: float = 1.0
## Secondi veri per passare da limpido a ovattato (e ritorno).
@export_range(0.0, 2.0, 0.01) var muffle_seconds: float = 0.0

@export_group("Focus")
@export var focus_open: SoundData
@export var focus_close: SoundData
## Una tecnica messa in coda. Si alza di tono a ogni tecnica già in coda.
@export var technique_queued: SoundData
## Di quanto sale il tono per ogni tecnica già in coda (0,12 = 12% in più).
@export_range(0.0, 1.0, 0.01) var queue_pitch_step: float = 0.0
@export var technique_unqueued: SoundData
## Un cut-in (uno per tecnica, alla chiusura del Focus).
@export var cut_in: SoundData

@export_group("All-Out")
## La barra dell'All-Out si è appena riempita.
@export var all_out_ready: SoundData
## La squadra si raduna per l'All-Out.
@export var all_out_gather: SoundData
## Il colpo dell'All-Out.
@export var all_out_hit: SoundData

@export_group("Colpi e tecniche")
## Attacco base e tecnica per ogni elemento.
@export var elements: Array[ElementSounds] = []
## Attacco base (o tecnica) senza elemento, o di un elemento senza suoni.
@export var neutral_attack: SoundData
## Colpi a segno sui nemici (uno per fotogramma, anche se ne colpisce tanti).
@export var hit: SoundData
## Come sopra, quando almeno un nemico colpito è debole all'elemento.
@export var hit_weak: SoundData
## Una reazione fra due elementi.
@export var reaction: SoundData

@export_group("Interfaccia")
## Schermata della squadra: un mostro, una classe o una passiva scelti.
@export var ui_select: SoundData
## Schermata della squadra: un mostro tolto.
@export var ui_deselect: SoundData
## Schermata della squadra: scelta rifiutata (squadra già piena).
@export var ui_refuse: SoundData
## La squadra è scelta: si parte.
@export var run_start: SoundData
## Level-up del domatore (si apre la scelta delle carte).
@export var level_up: SoundData
## Arrivano le carte da scegliere.
@export var cards_dealt: SoundData
## Una carta scelta.
@export var card_chosen: SoundData
## Rimescolata delle carte (arrivano le nuove senza il suono di cards_dealt).
@export var reroll: SoundData
## Si apre la scelta di un'evoluzione.
@export var evolution_start: SoundData
## Il mostro è evoluto.
@export var evolution_done: SoundData
## Un oggetto (frammento) raccolto.
@export var item_pickup: SoundData
## Un mostro sale di livello.
@export var monster_level_up: SoundData
