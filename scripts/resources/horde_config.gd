class_name HordeConfig
extends Resource
## Impostazioni dell'orda. I valori veri sono in data/config/horde.tres.

## Numero massimo di nemici vivi insieme: la memoria si prepara una volta sola.
@export var capacity: int = 0
## Nemici che nascono all'avvio.
@export var initial_count: int = 0
## Nemici aggiunti dal tasto di debug F2.
@export var debug_spawn_count: int = 0
## Distanza oltre il bordo dello schermo a cui nascono i nemici, in unità.
@export var spawn_margin: float = 0.0
## Profondità della fascia in cui nascono, oltre quel margine: evita che
## arrivino tutti in fila sulla stessa linea.
@export var spawn_depth: float = 0.0
## Lato delle celle della griglia spaziale, in unità. Deve essere almeno
## il diametro del nemico più grande.
@export var grid_cell_size: float = 0.0
## Forza con cui un nemico sovrapposto a un altro viene spinto via: più è
## alta, meno si ammucchiano (8 = morbidi, 20 = quasi senza sovrapporsi).
@export var separation_strength: float = 0.0
## Un élite che arriva con un balzo o una carica in mezzo alla folla: per
## quanti secondi di gioco si spostano i nemici che ha addosso, e non lui.
@export_range(0.0, 2.0, 0.05) var elite_landing_hold: float = 0.0
## Lato, in unità, dei riquadri con cui l'orda cerca il gruppo più fitto a
## schermo (0 = non lo cerca).
@export var density_cell_size: float = 0.0
## Di quanti colpi al massimo, in un frame, l'orda avvisa gli altri sistemi
## (servono a scintille e numeri del danno; un'area può colpirne centinaia).
@export var hit_reports_per_frame: int = 0
## Le icone sui nemici (tondini dell'elemento, segno dell'ultimo colpo, punto
## esclamativo del terrore) crescono con lo sprite solo fino a uno sprite
## grande così, in unità: sui più grandi (élite) restano di quella grandezza.
## 0 = crescono sempre con lo sprite.
@export var icon_sprite_size_cap: float = 0.0

@export_group("Raffica")
## Nella raffica la scena era confusa coi tanti nemici (Davide, 2026-12-04):
## i nemici tra la camera e il protagonista (il mostro che lancia e la sua
## area, fuori dall'area) diventano trasparenti a puntini; i segni sopra i
## nemici (tondini dell'elemento, rombo dell'ultimo colpo) restano solo su
## quelli vicini al colpo. Quota di puntini tolta (1 = invisibili), spazio in
## più attorno al protagonista per la trasparenza e per i segni (unità), e in
## quanti secondi veri si accende e si spegne.
@export_range(0.0, 1.0, 0.01) var burst_see_through: float = 0.0
@export_range(0.0, 10.0, 0.1) var burst_clear_margin: float = 0.0
@export_range(0.0, 10.0, 0.1) var burst_icon_margin: float = 0.0
@export_range(0.01, 2.0, 0.01) var burst_fade_seconds: float = 0.15

@export_group("Ostacoli della mappa")
## Su una mappa con torrente e rocce la strada verso il domatore si cerca un pezzetto per
## fotogramma, dentro un quadrato attorno a lui: metà del suo lato, in unità. Deve contenere
## i punti in cui si nasce, e il giro che fanno. Chi è fuori va dritto e scivola.
@export var field_reach: float = 0.0
## Quante caselle si guardano al massimo in un fotogramma: di più = la strada si aggiorna
## prima, ma ogni fotogramma costa di più.
@export var field_cells_per_frame: int = 0
## Dove nascono i nemici, sulla stessa mappa: se il punto tirato a sorte non va bene (ostacolo,
## dentro lo schermo, giro troppo lungo) se ne tira un altro, fino a tante volte; poi si tiene il
## migliore.
@export var birth_tries: int = 0
## Quanto può essere lunga al massimo la strada da lì al domatore, in volte la linea retta.
@export var birth_detour: float = 0.0
## Il balzo di un élite sopra una roccia, come quelli della squadra: di quanto passa sopra la sua
## cima, e in quanta strada sale fin lassù e ne riscende (unità).
@export var obstacle_leap_clearance: float = 0.0
@export var obstacle_leap_rise: float = 0.0
## Un gorgo, un'esca o una tempesta di sabbia che tira i nemici contro un ostacolo: con qualcuno
## fermo lì contro gli altri si mettono in fila. In fila ci si muove, tirati o spinti dalla folla,
## al massimo a questa parte della velocità del tiro (più alta = si radunano prima, ma tremano).
@export_range(0.05, 1.0, 0.05) var pull_queue_speed: float = 1.0
## E chi è tirato contro un ostacolo ci scivola lungo, ma se così si avvicina di meno di questa
## parte del suo passo sta fermo (0 = scivola sempre).
@export_range(0.0, 1.0, 0.05) var pull_held_below: float = 0.0
## La folla contro un muro: se di una spinta passa meno di questa parte, chi l'ha presa non può più
## arretrare, e nel fotogramma dopo cede chi gli sta addosso (0 = mai: cede sempre il più lontano).
@export_range(0.0, 1.0, 0.05) var crowd_cut_below: float = 0.0
## E per quante file, da un muro, la pressione torna indietro (una per fotogramma). Senza un limite
## una folla che ha toccato un muro una volta resterebbe cambiata per sempre, anche in campo aperto.
@export_range(1, 255) var crowd_cut_rows: int = 1
## Chi tira proiettili preferisce un nemico che il colpo raggiunge, cioè senza rocce in mezzo: a quanti
## nemici al massimo, dal più vicino, si chiede se ci arriva. Se non ne raggiunge nessuno tira lo
## stesso al più vicino (0 = la scelta è spenta: sempre il più vicino).
@export_range(0, 64) var shot_tests_most: int = 0
