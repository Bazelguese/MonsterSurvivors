class_name SoundsConfig
extends Resource
## Il sistema Suoni (scripts/systems/sounds.gd): volumi dei canali, effetto
## del Focus e quale suono per ogni momento. I valori veri sono in
## data/config/sounds.tres; ogni suono è un file in data/sounds/.

## Quanti suoni possono suonare insieme in tutto (i lettori creati all'avvio).
@export_range(1, 128) var voices: int = 32

@export_group("Volumi dei canali (dB)")
## Volume generale di tutto l'audio del gioco (canale Master), sopra ai tre
## canali qui sotto: 0 = com'è nei file, -6 = circa la metà, -10 = molto più
## piano. Abbassato da Davide il 2026-12-04 ("è molto forte").
@export_range(-60.0, 12.0, 0.5) var master_volume_db: float = 0.0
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
## In Focus anche la musica rallenta e si fa più grave (deciso da Davide il
## 2026-12-04: "ovattata e lenta"), con un suo valore: come focus_world_pitch,
## ma di solito meno, perché un brano rallentato troppo non si riconosce più.
@export_range(0.1, 1.0, 0.01) var focus_music_pitch: float = 1.0

@export_group("Focus")
@export var focus_open: SoundData
@export var focus_close: SoundData
## Una tecnica messa in coda. Si alza di tono a ogni tecnica già in coda.
@export var technique_queued: SoundData
## Di quanto sale il tono per ogni tecnica già in coda (0,12 = 12% in più).
@export_range(0.0, 1.0, 0.01) var queue_pitch_step: float = 0.0
@export var technique_unqueued: SoundData
## Lista del Focus: il cursore si muove su un'altra tecnica.
@export var menu_move: SoundData
## Lista del Focus: si passa a un altro mostro.
@export var menu_switch: SoundData
## Dopo l'apertura, per tanti secondi veri il cambio di mostro non suona (la
## lista sceglie da sola il primo mostro).
@export_range(0.0, 1.0, 0.01) var open_quiet_seconds: float = 0.0
## Lista del Focus: tecnica scelta, si passa a mirare.
@export var menu_select: SoundData
## Lista del Focus: scelta annullata (si torna indietro).
@export var menu_back: SoundData
## L'annuncio della raffica, alla chiusura del Focus.
@export var announce: SoundData
## Un cut-in (uno per tecnica, alla chiusura del Focus).
@export var cut_in: SoundData
## L'ultimo colpo della raffica: il boato del finale (oltre al suono della tecnica).
@export var burst_finale: SoundData
## Nemici a terra subito dopo un colpo della raffica (una volta per colpo).
@export var knockdown: SoundData
## Per quanti secondi veri dopo un colpo della raffica i nemici a terra suonano.
@export_range(0.0, 3.0, 0.01) var burst_window_seconds: float = 0.0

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

## Colpi legati: il colpo che corre lungo i fili, e la catena che si spezza.
@export var link_run: SoundData
@export var link_snap: SoundData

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

@export_group("Partita")
## Un nemico eliminato (uno per fotogramma, anche se ne cadono tanti).
@export var enemy_die: SoundData
## Il domatore colpito (min_interval del suono evita la raffica di colpi).
@export var tamer_hurt: SoundData
## Il domatore a terra: la partita è persa.
@export var tamer_down: SoundData
## Vita dei mostri (V8): un mostro colpito da un élite, a terra (KO), rialzato.
@export var monster_hurt: SoundData
@export var monster_down: SoundData
@export var monster_revived: SoundData
## La riserva (R4): un mostro esce e un altro entra al suo posto.
@export var monster_swap: SoundData
## Un élite carica un attacco (compare la zona segnata a terra).
@export var elite_warning: SoundData
## L'attacco dell'élite si abbatte.
@export var elite_impact: SoundData
## Un élite cade a terra (knockdown).
@export var elite_knockdown: SoundData

@export_group("Musica")
## Il brano che suona in giro, senza fine (lo fa tools/music_bake.py; il
## punto in cui ricomincia è scritto nel file). Canale Musica.
@export var music: SoundData
## Secondi veri per far salire la musica quando parte.
@export_range(0.0, 10.0, 0.1) var music_fade_in: float = 0.0
## Le musiche della partita: al via ne suona una a caso (deciso da Davide il
## 2026-12-04). Mentre suonano, la musica del menù tace.
@export var run_tracks: Array[MusicTrackData] = []
## Secondi della partita (orologio della partita) a cui si accende ogni
## strato: il primo valore è quello del primo strato, e così via.
@export var layer_times: PackedFloat32Array = PackedFloat32Array()
## Secondi veri per accendere o spegnere uno strato (all'inizio di una battuta).
@export_range(0.0, 5.0, 0.05) var layer_fade_seconds: float = 0.0
## Secondi veri per passare dalla musica del menù a quella della partita.
@export_range(0.0, 5.0, 0.05) var run_crossfade_seconds: float = 0.0
## Secondi veri per far tacere la musica della partita quando finisce.
@export_range(0.0, 10.0, 0.1) var run_end_fade_seconds: float = 0.0

@export_group("Duello col boss")
## L'anello di un colpo in arrivo compare.
@export var duel_ring: SoundData
## Parata riuscita.
@export var duel_parry: SoundData
## Schivata riuscita.
@export var duel_dodge: SoundData
## Il boss ruggisce: l'entrata, e quando si infuria.
@export var duel_roar: SoundData
## Il boss minaccia mentre si sceglie: ringhia piano, o sbatte la zampa.
@export var duel_growl: SoundData
@export var duel_stomp: SoundData
## L'allarme (docs/PIANO_ALLARME.md): il tempo rallenta di colpo.
@export var duel_alarm: SoundData
## Un colpo del cuore; il secondo di ogni coppia è più acuto e più piano.
@export var duel_heart: SoundData
@export_range(0.5, 2.0, 0.01) var duel_heart_second_pitch: float = 1.15
@export_range(-24.0, 0.0, 0.5) var duel_heart_second_db: float = -4.0
## Chi ci pensa a lungo: dopo tanti secondi il cuore comincia a sentirsi meno, e
## in altrettanti scende di tanti dB. Non smette mai.
@export var duel_heart_calm_after: float = 6.0
@export_range(-24.0, 0.0, 0.5) var duel_heart_calm_db: float = -9.0
