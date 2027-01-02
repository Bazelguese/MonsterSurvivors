class_name ZonesConfig
extends Resource
## I numeri della prova sulla brughiera (docs/PIANO_ZONE.md). Il file vero è
## data/config/zones_spike.tres.

## La terra, sempre uguale: gli otto luoghi, da dove si può partire, dove può stare la
## tana, e i sentieri (da x, z a x, z).
@export var places: Array[StrongholdData] = []
@export var starts: PackedVector2Array = PackedVector2Array()
@export var lairs: PackedVector2Array = PackedVector2Array()
@export var paths: Array[Vector4] = []
## Questa partita, dal sorteggio (prima sono vuoti): le roccaforti, in ordine di distanza
## dalla partenza, la partenza e la tana.
@export var strongholds: Array[StrongholdData] = []
@export var start: Vector2 = Vector2.ZERO
@export var lair: Vector2 = Vector2.ZERO
@export var errands: Array[ZonesErrandData] = []
@export var events: Array[ZonesEventData] = []
## Il quarto di mappa che è diverso (null = nessuno).
@export var quarter: ZonesQuarterData
## Solo partendo da soli: le creature che aspettano vicino alla partenza (vuoto = nessuna), e dove.
@export var first_kinds: Array[EnemyData] = []
@export var first_spots: PackedVector2Array = PackedVector2Array()
## Il libro della mappa di questa terra (tools/book_model.py).
@export var map_book: ZonesMapBookData
## Il centro della mappa: da quella parte si aprono le tane.
@export var middle: Vector2 = Vector2.ZERO
## Quanto è larga la tana.
@export var lair_radius: float = 22.0
## Il prato battuto da cui si parte.
@export var start_radius: float = 6.0

@export_group("Sorteggio e premi")
## Dalla roccaforte più vicina alla partenza alla più lontana: quanti sono in tutto, e
## quanti al massimo stanno attorno al domatore. Quanti numeri, tante roccaforti.
@export var armies: PackedInt32Array = PackedInt32Array([600, 700, 800, 900, 1000])
@export var fields: PackedInt32Array = PackedInt32Array([120, 155, 190, 225, 260])
## Almeno tante roccaforti diverse dalla partita prima.
@export var fresh_places: int = 2
## Da qui escono i guardiani (e con loro l'elemento dei luoghi) e i premi.
@export var guardians: Array[EnemyData] = []
@export var prizes: Array[ZonesPrizeData] = []
## Da quanto vicino si prende un premio, e quanti livelli dà l'Evoluzione se sono già
## tutti all'ultimo stadio.
@export var prize_reach: float = 3.0
@export var spare_levels: int = 2
## Quanto danno gli altri due premi: livelli a tutta la squadra, Focus massimo in più.
@export var squad_levels: int = 2
@export var focus_gift: float = 40.0
## Quante mosse al massimo si propongono a un mostro.
@export var prize_moves: int = 4
## Il codice della partita sorteggiata (vuoto = non ancora).
@export var code: String = ""

@export_group("Tana e boss")
## Quante roccaforti libere aprono la tana, e da quanto fuori dal bordo si può entrare.
@export var lair_opens_at: int = 2
@export var lair_reach: float = 5.0
## Chi ci può stare dentro (docs/PIANO_BOSS_SORTEGGIO.md), e chi c'è in questa partita
## (vuoto prima del sorteggio).
@export var bosses: Array[BossData] = []
@export var boss: BossData
## Oltre queste roccaforti libere, ognuna gli dà un colpo di Squilibrio già preso.
@export var boss_shaken_after: int = 3
## Il boss cresce da questo secondo a quest'altro (di gioco); quante volte la vita del duello
## di prova e che parte del danno ha all'inizio e alla fine. La vita è di più perché qui la
## squadra arriva molto cresciuta (misurato con squadre vere, --setup di test_duel_balance).
@export var boss_grows: Vector2 = Vector2(480.0, 1200.0)
@export var boss_life: Vector2 = Vector2(1.125, 1.5)
@export var boss_damage: Vector2 = Vector2(0.85, 1.0)
## Gli avvisi: quanti secondi prima che il boss arrivi da solo.
@export var boss_warnings: PackedFloat32Array = PackedFloat32Array([300.0, 60.0, 10.0])

@export_group("Il gigante")
## Le tacche di Squilibrio che lo fanno cadere, quanto è alto, e quanto cammina veloce.
@export var giant_stagger: int = 10
@export var giant_size: float = 9.0
@export var giant_walk: float = 2.4
## Si avvicina finché il domatore è più lontano di così; fin dove arriva la zampa.
@export var giant_near: float = 9.0
@export var giant_reach: float = 13.0
## I secondi di gioco: la calma fra un colpo e l'altro, l'area segnata, la
## zampa piantata, la zampa che si rialza, la caduta.
## Con la vena del sonno spezzata: quanto dorme ancora dopo che si è entrati.
@export var giant_doze: float = 5.0
@export var giant_calm: float = 1.8
@export var giant_warning: float = 1.6
@export var giant_open: float = 3.0
@export var giant_lift: float = 0.7
## Quanto resta colpito prima di cadere, finita la raffica.
@export var giant_spent: float = 0.35
## La zampata: quanto è largo il colpo, quanto fa al domatore e ai mostri, quanto ai nemici
## (e quanto li fa volare), di quanto spinge via.
@export var giant_radius: float = 6.5
@export var giant_damage: float = 26.0
## Quanto Focus dà ogni zampata schivata: senza, chi entra scarico aspetta minuti.
@export var giant_dodge_focus: float = 15.0
@export var giant_crush: float = 60.0
@export var giant_lift_height: float = 1.5
@export var giant_shove: float = 4.0
## La spazzata: da quanto a quanto lontano da lui, larga quanti gradi, quanto fa, l'area segnata.
@export var giant_sweep: Vector2 = Vector2(4.5, 14.0)
@export var giant_sweep_degrees: float = 180.0
@export var giant_sweep_damage: float = 24.0
@export var giant_sweep_warning: float = 1.9
## La mossa della sua linea (BossData.line_move): quante volte più grande, quanto fa, l'avviso.
@export var giant_line_scale: float = 3.2
@export var giant_line_damage: float = 30.0
@export var giant_line_warning: float = 1.4
## La rabbia: a che parte della barra, quanto dura il ruggito; il secondo colpo di fila: quanto
## ci mette la zampa a rialzarsi, e quanto è più corto l'avviso.
@export var giant_rage_at: float = 0.5
@export var giant_rage: float = 1.9
@export var giant_second_lift: float = 0.35
@export var giant_second_warning: float = 0.85
## Se il tempo scade sbuca lui: quanto trema la terra prima, e quanto è largo lo scoppio.
@export var giant_rise: float = 2.6
@export var giant_rise_radius: float = 7.0
## Quanto è larga la zampa piantata, per chi la colpisce.
@export var paw_radius: float = 2.6
## Alla zampa piantata i mostri le corrono addosso: a che distanza, e quanto in fretta.
@export var paw_near: float = 3.6
@export var paw_rush: float = 32.0
## La sua ultima orda: quanti in tutto, quanti al massimo in campo, quanti ne arrivano ogni
## tanti secondi, e da quanto lontano la si vede.
@export var giant_army: int = 260
@export var giant_field: int = 95
@export var giant_refill: int = 6
@export var giant_refill_every: float = 1.0
## Quanti almeno ce ne sono quando cade lui (la scena in cui volano via).
@export var giant_fall_crowd: int = 90
@export var giant_seen_from: float = 60.0
@export var giant_stage_two: float = 0.5
## La camera che lo tiene dentro insieme al domatore: distanza, inclinazione, e di quanto
## si guarda più in là, perché la testa ci stia. Più sono lontani fra loro
## (oltre giant_near) più la camera arretra.
@export var giant_camera: Vector3 = Vector3(32.0, 36.0, 3.0)
@export var giant_camera_back: float = 0.4
## Quanto trema la camera a ogni colpo e alla caduta.
@export var giant_shake: Vector2 = Vector2(0.45, 0.9)

@export_group("Attività")
## I tipi, e i posti fra cui si sorteggia.
@export var errand_kinds: Array[ZonesErrandData] = []
@export var errand_spots: PackedVector2Array = PackedVector2Array()
## Quanto lontane fra loro, se si può; quelle dello stesso tipo di più.
@export var errand_apart: Vector2 = Vector2(60.0, 110.0)
## Le chiamate, in secondi di gioco: la prima, ogni quanto, quanto dura il segno; e quanto
## lontano dev'essere un'attività perché valga la pena chiamare.
@export var call_first: float = 45.0
@export var call_every: float = 80.0
@export var call_seconds: float = 45.0
@export var call_beyond: float = 40.0
## Quante guardie arrivano al massimo ogni volta a riempire i posti vuoti.
@export var guard_refill: int = 6
## Il branco: quante creature, quanti morsi dà ognuna prima di cadere, il cerchio in cui corre
## e quanto forte; quanto dietro stanno gli inseguitori (gradi); quanta parte ne resta quando
## gli altri scappano. Il morso è una mossa come quelle che evocano.
@export var pack_size: int = 6
@export var pack_bites: int = 60
@export var pack_circle: float = 7.0
@export var pack_speed: float = 5.0
@export var pack_lag: float = 75.0
@export_range(0.0, 1.0) var pack_left: float = 0.2
@export var pack_bite: TechniqueData
## L'élite vagante: a che distanza c'è davvero, a quale sparisce; da quanto vicino due si
## cercano, e a quale si azzuffano; quanta vita al secondo perdono, fin dove, e la tregua dopo.
@export var elite_wake: float = 46.0
@export var elite_leave: float = 62.0
@export var brawl_sees: float = 45.0
@export var brawl_near: float = 5.0
@export var brawl_loss: float = 0.03
@export_range(0.0, 1.0) var brawl_floor: float = 0.4
@export var brawl_rest: float = 90.0
## La vena: quante mosse la spezzano, quanto è larga; quanta vita resta al boss col cuore
## spezzato, e con gli occhi spezzati quanto più a lungo avvisa la zampata e quanto è più debole
## l'attacco speciale del duello.
@export var vein_hits: int = 6
@export var vein_width: float = 2.0
@export var vein_life: float = 0.85
@export var vein_ease: float = 1.35
## La pietra: quanto è larga, fin dove arriva la reazione, e quanto fa il colpo che la porta.
@export var stone_width: float = 1.3
@export var stone_radius: float = 14.0
@export var stone_damage: float = 25.0

@export_group("Passaggi")
## I tipi (data/zones_spike/passage_*.tres). Da quanto vicino si manda un mostro, quanti secondi
## di gioco sta via, e quanto corre per arrivarci.
@export var passage_kinds: Array[ZonesPassageData] = []
@export var passage_reach: float = 5.0
@export var passage_seconds: float = 15.0
@export var passage_run: float = 9.0
## Il masso: dopo quanti secondi parte, quanto corre, quanto lontano arriva, quanto è largo,
## quanto fa ai nemici e quanto li alza; e a che distanza stanno quelli che ci sono sotto.
@export var boulder_wait: float = 2.5
@export var boulder_speed: float = 15.0
@export var boulder_far: float = 34.0
@export var boulder_width: float = 2.8
@export var boulder_damage: float = 14.0
@export var boulder_lift: float = 1.0
@export var boulder_guards_at: float = 17.0

@export_group("Ostacoli")
## I tipi fra cui si sorteggia (data/zones_spike/obstacle_*.tres).
@export var obstacle_kinds: Array[ZonesObstacleData] = []
## Da quanto vicino si manda chi sta in riserva, e quanto ci mette ad arrivarci.
@export var obstacle_reach: float = 5.5
@export var helper_seconds: float = 0.6
## Rotto da un elemento, per quanto l'altro può ancora colpirlo e far scattare la reazione
## della coppia; quanto è larga e quanto fa il colpo che la porta.
@export var pair_seconds: float = 8.0
@export var pair_radius: float = 14.0
@export var pair_damage: float = 25.0
## Ogni quanto il terreno nuovo tocca chi ci sta sopra.
@export var ground_every: float = 0.5

@export_group("Eserciti")
## La parte di nemici dell'elemento della roccaforte.
@export var element_share: float = 0.7
## La parte di stadio 2, e di quanto sale per ogni roccaforte libera.
@export var stage_two_start: float = 0.1
@export var stage_two_per_freed: float = 0.1
@export var stage_two_max: float = 0.8
## Mai più di tanti vivi in tutta la mappa.
@export var max_alive: int = 300
## A che distanza dal bordo di una roccaforte i suoi nemici compaiono, e a che
## distanza dal domatore un nemico sparisce e torna nel numero.
@export var wake_distance: float = 34.0
@export var forget_distance: float = 100.0
## Quanti ne arrivano al massimo ogni volta, e ogni quanti secondi di gioco.
@export var refill_seconds: float = 0.4
@export var refill_amount: int = 14
## Di quanto può nascere più in là, per non farsi vedere, chi arriva da un punto fisso.
@export var gate_back: float = 12.0
## Usciti dal bordo, l'esercito insegue ancora per tante unità; poi torna al suo posto.
@export var chase_beyond: float = 8.0
## Un nemico fermo che ha il domatore così vicino lo attacca comunque.
@export var notice_distance: float = 7.0
## La parte dell'esercito schierata davanti, dalla parte da cui si arriva, e in
## quanti gradi a destra e a sinistra.
@export var front_share: float = 0.4
@export var front_degrees: float = 24.0

@export_group("Pattuglie e colonne")
@export var patrols_per_stronghold: int = 2
@export var patrol_size: int = 24
## A quanto dal centro della sua roccaforte gira una pattuglia.
@export var patrol_orbit: float = 52.0
@export var column_every: float = 240.0
@export var column_size: int = 150
## Quanto vanno veloci in marcia, e quanto è largo il gruppo.
@export var march_speed: float = 2.0
@export var patrol_spread: float = 5.0
@export var column_spread: Vector2 = Vector2(6.0, 16.0)
## Compaiono quando il domatore è a questa distanza; attaccano e smettono a queste.
@export var band_wake: float = 62.0
@export var band_notice: float = 15.0
@export var band_give_up: float = 34.0

@export_group("Guardiano e fuggiaschi")
## Esce quando dell'esercito di partenza resta questa parte, dopo tanti secondi.
@export_range(0.0, 1.0) var guardian_share: float = 0.2
@export var guardian_seconds: float = 2.5
## Quanto si moltiplica la sua vita, secondo quante roccaforti sono già libere.
@export var guardian_life: PackedFloat32Array = PackedFloat32Array([1.0, 1.4, 1.8, 2.2, 2.6])
## Gli ultimi, tanti per ogni altra roccaforte da liberare, non scendono in campo: scapperanno.
@export var fugitive_group: int = 24
## Dove si radunano, oltre il bordo, e quanto è largo un gruppo.
@export var gather_beyond: float = 10.0
@export var fugitive_spread: float = 4.0
## Partono tanti secondi dopo il patto; quanto corrono (in sella si fa 12, a piedi 6).
@export var escape_delay: float = 3.0
@export var flee_speed: float = 9.0
## Presa questa parte del gruppo, gli altri si disperdono e l'allarme non arriva.
@export_range(0.0, 1.0) var caught_share: float = 0.5
## Quanti nemici in più ha la roccaforte in cui i fuggiaschi arrivano.
@export var alarm_size: int = 150
## Chi si disperde sparisce a questa distanza dal domatore.
@export var scatter_distance: float = 45.0

@export_group("Cimeli")
## Tutti quelli che possono uscire (data/zones_spike/relic_*.tres), e fra quanti si sceglie.
@export var relics: Array[RelicData] = []
@export var relic_choices: int = 3
## Quanti della stessa famiglia possono uscire insieme.
@export var relic_same_family: int = 2
## Dopo quanto dal patto si alza l'altare, e quanto ci mette (secondi di gioco).
@export var relic_delay: float = 0.8
@export var altar_rise_seconds: float = 1.8
## Da quanto vicino si usa, con E.
@export var altar_reach: float = 3.0
## Il posto libero che vuole attorno; quanto si può spostare per averlo dalle costruzioni; quanto
## gliene basta da loro se non ce n'è (gli altri tasti E restano sempre a distanza).
@export var altar_room: float = 7.0
@export var altar_shift: float = 12.0
@export var altar_near: float = 3.0
## Quanto trema la terra, e quanto è larga la crepa che apre.
@export var altar_shake: float = 0.22
@export var altar_dust: float = 2.4
@export_subgroup("Altare da vedere")
## Da quanto sotto terra arriva; a che altezza sta il centro del cimelio, e quanto è grande.
@export var altar_depth: float = 1.0
@export var altar_relic_height: float = 1.62
@export var altar_relic_scale: float = 1.45
## La luce sopra: colore quando aspetta, altezza e raggio, forza quando aspetta e quando porta un cimelio.
@export var altar_light: Color = Color(0.93, 0.84, 0.62)
@export var altar_light_size: Vector2 = Vector2(3.4, 0.5)
@export var altar_light_strength: Vector2 = Vector2(0.4, 0.3)
## Il chiarore a terra attorno: raggio, e forza nei due casi.
@export var altar_glow_radius: float = 2.6
@export var altar_glow_strength: Vector2 = Vector2(0.36, 0.45)
## La tinta del cimelio rubato (l'alfa dice quanta).
@export var altar_lost_tint: Color = Color(0.3, 0.32, 0.34, 0.78)

@export_group("Eventi")
## Tutti quelli che possono uscire, e quando comincia ogni atto (secondi di gioco).
@export var event_kinds: Array[ZonesEventData] = []
@export var event_times: PackedFloat32Array = PackedFloat32Array([300.0, 600.0, 900.0])
## Di quanto ogni orario cambia da una partita all'altra, prima o dopo (lo sorteggia ZonesDraw).
@export var event_sway: float = 60.0
## Il boss si fa vivo, in più rispetto ai tre: fra che secondi, e quanto deve stare lontano da un altro evento.
## La fine è larga apposta (con 780 chi passava da una roccaforte all'altra senza pause non lo vedeva mai): dell'ultimo evento
## si tiene alla larga da sé.
@export var visit_window: Vector2 = Vector2(450.0, 900.0)
@export var visit_apart: float = 60.0
## Quanti colpi di Squilibrio ha già preso nel duello se si riesce, e quanti se si sapeva già chi è.
@export var visit_notches: Vector2i = Vector2i(2, 3)
## Se si è dentro una roccaforte l'evento aspetta, ma non più di così.
@export var event_patience: float = 90.0
## Quanto lontano dal domatore è il raduno, se si può.
@export var rally_near: Vector2 = Vector2(45.0, 120.0)
## Dormono: quante volte tanto fa la prima mossa che li prende.
@export var rally_surprise: float = 2.0
## La caccia: da quanto lontano arriva, quanto corre (vicino, lontano) e fra quali distanze.
@export var hunt_from: float = 34.0
@export var hunt_speed: Vector2 = Vector2(3.2, 11.0)
@export var hunt_range: Vector2 = Vector2(9.0, 32.0)
## Battuto lui: quanta parte dell'esercito resta, e per quanto la roccaforte è senza guardiano.
@export_range(0.0, 1.0) var hunt_keeps: float = 0.5
## Quante volte tanto gli fanno, mentre insegue, i colpi dei luoghi e i fulmini.
@export var hunt_place_harm: float = 3.0
@export var empty_seconds: float = 60.0
## La grande carica: i campi aperti fra cui si sceglie, quanto sono larghi, quanto dentro
## il bordo si parte.
@export var plains: PackedVector2Array = PackedVector2Array()
@export var plain_radius: float = 40.0
@export var charge_reach: float = 5.0
## Senza branchi salvati: quanti sono, e quanti ne servono.
@export var charge_alone: Vector2i = Vector2i(300, 180)
## Quanti sono già schierati (il resto arriva a ondate, dal lato opposto al domatore): in
## quante ondate, ogni quanti secondi, e quanto larghe sul bordo (gradi).
@export_range(0.0, 1.0) var charge_first: float = 0.3
@export var charge_waves: int = 9
@export var charge_wave_seconds: float = 5.0
@export var charge_wave_wide: float = 110.0
## Quanto è largo il travolgimento del domatore e di ogni creatura del branco; quanto si
## allontana la camera; quanto fanno male i corrotti.
@export var charge_trample: float = 3.6
@export var charge_pack_trample: float = 1.8
@export var charge_camera: float = 1.75
@export_range(0.0, 1.0) var charge_hurt: float = 0.25
## Riuscita: quanta parte resta degli eserciti, o con quante tacche parte il gigante. Persa:
## di quanto cresce un esercito.
@export_range(0.0, 1.0) var charge_keeps: float = 0.5
@export var charge_notches: int = 3
@export var charge_army: int = 150
## Il viandante: da quanto vicino gli si parla.
@export var trader_reach: float = 3.5
## Scappati i ladri, fra quanti secondi si rifà vivo lui col cimelio rubato.
@export var trader_returns: float = 120.0
## Il filone: quanti livelli a tutta la squadra ci sono dentro quando si apre, e da quanto
## vicino si apre.
@export var gusher_levels: float = 3.0
@export var gusher_opens: float = 18.0
## Quanti ne devono cadere insieme (entro tanti secondi) perché risalga, di quanti livelli, e fin
## dove può arrivare.
@export var gusher_together: int = 10
@export var gusher_together_seconds: float = 1.5
@export var gusher_rise: float = 0.3
@export var gusher_most: float = 3.5
## I ladri: quanto lontano compaiono, quanto corrono (quando arrivano, quando scappano), e a
## quanto dal domatore prendono il cimelio.
@export var thief_from: float = 38.0
@export var thief_speed: Vector2 = Vector2(13.0, 7.0)
@export var thief_reach: float = 2.2
## Quante volte il cimelio deve cadere di bocca perché torni.
@export var loot_passes: int = 3
## Caduto chi ce l'ha, il cimelio vola al più vicino fra quelli lontani almeno tanto (se ce n'è).
@export var loot_throw: float = 6.0
## L'assalto: quanta parte dell'esercito esce, quanta gliene resta al massimo se si scappa,
## da quanto lontano arrivano, quanto larghi (gradi), quanti e ogni quanti secondi, e oltre
## quale distanza rinunciano.
@export_range(0.0, 1.0) var assault_share: float = 0.5
@export_range(0.0, 1.0) var assault_keeps: float = 0.75
@export var assault_from: float = 31.0
@export var assault_wide: float = 34.0
@export var assault_wave: int = 36
@export var assault_wave_seconds: float = 3.0
@export var assault_leave: float = 70.0
## Quanti dei primi hanno lo scudo, e quanto danno passa da davanti.
@export var assault_shields: int = 20
@export_range(0.0, 1.0) var shield_keeps: float = 0.25
## La creatura rara: quanto corre (il galoppo è un po' di più), quanta vita ha rispetto a un
## élite, a che distanza dal domatore passa, quanto è lunga la sua strada (da, a) e fin dove
## arriva dal centro della mappa.
@export var rare_speed: float = 10.5
@export var rare_life: float = 0.7
@export var rare_near: Vector2 = Vector2(35.0, 65.0)
@export var rare_road: Vector2 = Vector2(360.0, 460.0)
@export var rare_edge: float = 226.0
## Le sue impronte: ogni quanto, da quanto vicino la si vede (e il segno sta su di lei), da quanto
## vicino alla fila basta seguirla.
@export var rare_step: float = 2.2
@export var rare_seen: float = 34.0
@export var rare_trail: float = 9.0
## Il rettangolo in cui stanno le loro strade; vuoto = il quadrato di rare_edge attorno al centro.
@export var roam: Rect2 = Rect2()
## Il Colosso: quanto cammina, quanta vita ha rispetto a un élite, quanto è alto e quanto è largo,
## quanti colpi reggono prima che vada in Squilibrio, da quanto prima si vede dove pesta, ogni
## quanto e con che mossa; se arriva, quanti nemici rimette nella roccaforte.
@export var colossus_speed: float = 1.6
@export var colossus_life: float = 7.0
@export var colossus_size: float = 6.0
@export var colossus_radius: float = 1.4
@export var colossus_stagger: int = 4
@export var colossus_warning: float = 1.8
@export var colossus_rest: float = 6.0
@export var colossus_stomp: TechniqueData
@export var colossus_army: int = 300
## Quanto fanno i suoi pestoni ai nemici comuni che ha attorno, e quanto volano.
@export var colossus_crush: float = 40.0
@export var colossus_crush_lift: float = 1.2
## Da quanto vicino la camera si allontana per vederlo intero, e di quante volte.
@export var colossus_near: float = 24.0
@export var colossus_camera: float = 1.5
## La luna rossa: per quanto si moltiplicano esperienza e carica dell'All-Out.
@export var moon_gain: float = 2.0
## Quanti batterne per ogni premio (cura, All-Out pieno, livelli), quanti secondi si guadagnano ai
## primi due, quanti livelli dà l'ultimo; e dopo il secondo ogni quanto arriva un élite.
@export var moon_goals: PackedInt32Array = PackedInt32Array([200, 500, 900])
@export var moon_more: float = 20.0
@export var moon_levels: float = 1.0
@export var moon_elite_every: float = 10.0
## La nebbia: da quanto vicino un nemico vede il domatore, a quanto lo perde, a quanto dal
## centro esce il guardiano, e quanta parte dell'esercito non si perde se cade lui.
@export var fog_sight: float = 4.5
@export var fog_lose: float = 10.0
@export var fog_heart: float = 7.0
@export_range(0.0, 1.0) var fog_keeps: float = 0.5
## Le imboscate: quanti, ogni quanti secondi, da quanto lontano, quanto larghi (gradi).
@export var fog_ambush: int = 20
@export var fog_ambush_every: float = 13.0
@export var fog_ambush_from: float = 11.0
@export var fog_ambush_wide: float = 70.0
## L'ultimo schieramento: in quanti secondi un esercito va dalla roccaforte alla tana (e torna), a
## che passo corre chi si vede uscire, da quanto a quanto oltre il bordo della tana stanno le file,
## quanti in tutto in campo, e da quanto vicino alle file attaccano.
@export var muster_seconds: float = 15.0
@export var muster_run: float = 7.0
@export var muster_ring: Vector2 = Vector2(6.0, 15.0)
@export var muster_field: int = 240
@export var muster_notice: float = 9.0
## La guerra fra corrotti: quanta parte di un esercito esce (il resto resta a casa), quanta ne
## resta in tutto se si aspetta la fine, e quanta vita ai guardiani; da quanti in su ci va.
@export_range(0.0, 1.0) var war_out: float = 0.75
@export_range(0.0, 1.0) var war_keeps: float = 0.5
@export_range(0.0, 1.0) var war_life: float = 0.5
@export var war_least: int = 200
## Quanti secondi ci sono, dopo, per colpire chi resta; da quanto vicino, allora, vedono il
## domatore. Mentre si combattono: quanti batterne di una parte per scegliere chi perde (di tutte e
## due, e se la prendono con lui).
@export var war_after: float = 45.0
@export var war_notice: float = 17.0
@export var war_anger: int = 8
## Aiutata una parte: quanto resta dell'esercito dell'altra.
@export_range(0.0, 1.0) var war_ruin: float = 0.25
## Da quanto vicino la camera si allontana per far vedere la battaglia, e di quante volte.
@export var war_watch: float = 40.0
@export var war_camera: float = 2.0
## In campo per parte: quanti all'inizio, e che parte alla fine; in quante file, e quanto larghi
## fra loro; di quanto vanno avanti e indietro scontrandosi, quanto corrono, e ogni
## quanto si danno un colpo.
@export var war_field: int = 110
@export_range(0.0, 1.0) var war_thin: float = 0.6
@export var war_rows: int = 8
@export var war_space: float = 1.25
@export var war_sway: float = 3.0
@export var war_run: float = 5.0
@export var war_beat: float = 0.4

@export_group("Fuochi, stella e sfida")
## I fuochi fatui: a quanto dal domatore comincia la scia, quanto è lunga, ogni quanto c'è una fiammella,
## fin dove se ne vedono davanti a chi le segue, e da quanto vicino alla prima si parte.
@export var wisp_from: float = 11.0
@export var wisp_length: float = 400.0
@export var wisp_step: float = 5.0
@export var wisp_ahead: float = 42.0
@export var wisp_starts: float = 5.0
## Quanti secondi passano prima che cominci a spegnersi da dietro (il resto della durata serve a
## spegnerla tutta).
@export var wisp_head: float = 6.0
## I bivi: a che parte della scia, di quanti gradi gira la strada giusta e di quanti quella falsa, quanto
## è lunga la falsa, e da quanto vicino si vede che sono occhi (da, a).
@export var wisp_forks: PackedFloat32Array = PackedFloat32Array([0.27, 0.52, 0.77])
@export var wisp_turn: Vector2 = Vector2(20.0, 34.0)
@export var wisp_false: float = 38.0
@export var wisp_betray: Vector2 = Vector2(10.0, 20.0)
## L'imboscata in fondo alla falsa: quanti, e da quanto lontano arrivano.
@export var wisp_ambush: int = 20
@export var wisp_ambush_from: float = 9.0
## In fondo: quante creature dormono, quanto distanti fra loro, quanti secondi per scegliere, da quanto
## vicino, e quanto corre chi non si sceglie.
@export var wisp_guests: int = 3
@export var wisp_guests_apart: float = 3.6
@export var wisp_choose_seconds: float = 40.0
@export var wisp_reach: float = 2.6
@export var wisp_flee: float = 9.0
## La stella: a che distanza dal domatore cade, quanto è largo l'impatto, in quanti secondi viene giù,
## quanto restano fuori dall'ombra i corrotti che aspettano (da, a).
@export var star_near: Vector2 = Vector2(40.0, 80.0)
@export var star_radius: float = 12.0
@export var star_falls: float = 1.7
@export var star_crowd: Vector2 = Vector2(14.0, 25.0)
## E da quanto lontano arrivano quelli che prendono il posto dei caduti.
@export var star_more: Vector2 = Vector2(24.0, 31.0)
## Che parte della vita perdono un élite e il domatore (che non ne muore), e quante volte vale
## l'esperienza di chi c'è sotto.
@export_range(0.0, 1.0) var star_elite: float = 0.5
@export_range(0.0, 1.0) var star_tamer: float = 0.33
@export var star_gain: float = 2.0
## La sfida: quanto è largo il cerchio, da quanto dentro si accetta, dove stanno i compagni che guardano.
@export var dare_radius: float = 10.0
@export var dare_enter: float = 7.5
@export var dare_bench: float = 8.4
## La vita dello sfidante: tanti secondi di colpi di chi combatte. Un suo secondo vale dare_moves per le mosse
## più questa parte del suo attacco base, e dare_life_grows volte tanto per ogni livello oltre il primo.
@export var dare_life_seconds: float = 26.0
@export var dare_moves: float = 3.5
@export_range(0.0, 1.0) var dare_base: float = 0.6
@export var dare_life_grows: float = 1.06
## Quanto fanno i suoi colpi rispetto a un élite.
@export_range(0.0, 2.0) var dare_harm: float = 0.6
## Ogni quanto attacca, da quanto vicino sta allo sfidato, e quanti livelli prende chi vince.
@export var dare_every: float = 2.6
## Quanto corre.
@export var dare_speed: float = 3.4
@export var dare_close: float = 1.2
@export var dare_levels: int = 3

@export_group("La notte scorsa e la brughiera sveglia")
## Chi perse l'ultima partita: a che distanza aspetta, da quanto vicino comincia, quanto più avanti di lui stanno
## i suoi mostri, quanto di lato i primi due, e quanto più in fuori gli altri.
@export var night_near: Vector2 = Vector2(36.0, 64.0)
@export var night_enter: float = 15.0
@export var night_ahead: float = 1.2
@export var night_beside: float = 3.0
@export var night_apart: float = 3.4
## La vita di ognuno (parte di quella che avrebbe un guardiano adesso), quanto fa il suo colpo rispetto a un
## élite, ogni quanti secondi attacca secondo quanti sono (uno, due, tre, quattro), quanto è grande per stadio.
@export var night_life: float = 0.5
@export_range(0.0, 2.0) var night_harm: float = 0.7
@export var night_every: PackedFloat32Array = PackedFloat32Array([3.0, 4.0, 5.0, 6.0])
@export var night_sizes: PackedFloat32Array = PackedFloat32Array([2.2, 2.5, 2.8])
## Battuti tutti: per quanti secondi aspettano il patto, e i livelli a tutti se quelle linee si hanno già.
@export var night_waits: float = 20.0
@export var night_levels: float = 2.0
## In quanti secondi lui si forma dalla foschia, e si disfa.
@export var night_forms: Vector2 = Vector2(2.6, 3.0)
## La brughiera sveglia: quante volte più spesso colpiscono i luoghi, quanto fanno più male ai corrotti, e per
## quelli senza un colpo ogni quanto cade un fulmine, quanto è largo e quanto fa.
@export var awake_often: float = 2.0
@export var awake_harm: float = 3.0
@export var awake_bolt: Vector3 = Vector3(5.0, 5.0, 30.0)
## Vinta: quanti nemici perde ogni esercito in piedi e ogni quanti secondi, e sotto che parte non scende.
@export var awake_toll: int = 10
@export var awake_every: float = 10.0
@export_range(0.0, 1.0) var awake_keeps: float = 0.25

@export_group("Temporale")
## La strada delle nuvole, da (x, y) a (z, w): la sorteggia ZonesDraw; tutta a zero = non c'è.
@export var storm_path: Vector4 = Vector4.ZERO
## Quanto sono larghe, in quanti secondi di gioco vanno da un capo all'altro (poi tornano),
## a quanto dal centro della mappa stanno i capi, e quanto può passare di lato.
@export var storm_radius: float = 60.0
@export var storm_seconds: float = 600.0
@export var storm_ends: float = 235.0
@export var storm_aside: float = 130.0
## Ogni quanti secondi cade un fulmine (da, a); ferme su una roccaforte, in quanta parte di quel tempo.
@export var bolt_every: Vector2 = Vector2(4.0, 8.0)
@export_range(0.1, 1.0) var bolt_hurry: float = 0.6
## L'evento: da quanto fuori dal bordo una roccaforte ferma le nuvole, e in quanti secondi ci vanno.
@export var storm_grab: float = 30.0
@export var storm_settle: float = 2.0
## Quanti cadono proprio sul domatore; gli altri a questa distanza da lui (da, a).
@export_range(0.0, 1.0) var bolt_on_tamer: float = 0.33
@export var bolt_near: Vector2 = Vector2(5.0, 14.0)
## Per quanto è segnato prima, quanto è largo il cerchio e quanto il centro; quanto fa al centro e
## attorno ai nemici, e al domatore.
@export var bolt_warning: float = 2.2
@export var bolt_radius: float = 5.0
@export var bolt_core: float = 2.4
@export var bolt_damage: float = 30.0
@export var bolt_edge: float = 4.0
@export var bolt_tamer: float = 6.0
## Per quanto si moltiplica l'esperienza sotto le nuvole.
@export var storm_gain: float = 2.0
## L'evento: quanta parte dell'esercito resta; quanto corrono le nuvole per tornare sulla loro strada.
@export_range(0.0, 1.0) var storm_keeps: float = 0.7
@export var storm_back: float = 14.0
## Il Parafulmine: l'attesa a caso fra un fulmine e l'altro (secondi di gioco), per quanto è segnato, e
## da quanto lontano può trovare i nemici.
@export var rod_wait: Vector2 = Vector2(40.0, 120.0)
@export var rod_warning: float = 1.0
@export var rod_reach: float = 12.0

@export_group("Il quarto che cambia")
## Le quattro regole, e i quattro pezzi di mappa: girano attorno al centro, così ogni luogo sta
## tutto da una parte.
@export var quarter_kinds: Array[ZonesQuarterData] = []
@export var quarter_areas: Array[Rect2] = []
## Il rettangolo che li contiene tutti: fin dove arriva la mappa.
@export var quarter_edge: Rect2 = Rect2(-240.0, -240.0, 480.0, 480.0)
## Erica in fiore: ogni quanti a terra spunta un fiore, quanto Focus dà, quanto dura; quanti
## nemici in più hanno le roccaforti lì dentro.
@export var bloom_every: int = 5
@export var bloom_focus: float = 4.0
@export var bloom_seconds: float = 14.0
@export var bloom_army: int = 200
## Azzurri come il Focus, se no fra la ginestra non si vedono.
@export var bloom_petals: Color = Color(0.5, 0.86, 1.0)
## Incendio: quanto corrono le righe di fuoco e quanto sono spesse; ogni quanto scottano; quanto
## fanno ai nemici, agli élite, al domatore e ai mostri.
@export var fire_speed: float = 1.5
@export var fire_depth: float = 4.0
@export var fire_every: float = 0.5
@export var fire_enemy: float = 4.0
@export var fire_elite: float = 4.0
@export var fire_tamer: float = 5.0
@export var fire_monster: float = 6.0
## Allagato: a quanti nemici salta una mossa di Fulmine, e un attacco base; fin dove, e con quanta
## parte del danno.
@export var flood_jumps: int = 6
@export var flood_base_jumps: int = 2
@export var flood_reach: float = 5.0
@export_range(0.0, 1.0) var flood_share: float = 0.6
## Infestato: per quanto si moltiplicano pattuglie e guardie delle attività, e quante al massimo
## in campo; l'attività che vale doppio: dopo quanto scoppia ancora la pietra, i livelli con
## l'élite, quanta vita resta al boss con una vena che non è quella del cuore.
@export var infested_times: int = 2
@export var infested_field: int = 90
@export var infested_again: float = 0.7
@export var infested_levels: float = 1.0
@export var infested_vein: float = 0.92

@export_group("Il giorno che passa")
## Le ore, dalla prima, e in quanti secondi una passa nell'altra.
@export var hours: Array[ZonesHourData] = []
@export var hour_seconds: float = 30.0
## La luce della Luna rossa: ci passa sopra un velo rosso, quindi sotto serve una terra più
## chiara e meno blu. In quanti secondi veri arriva.
@export var moon_look: ZonesHourData
@export var moon_seconds: float = 1.5

@export_group("Sella")
@export var mount_seconds: float = 0.5
## Le velocità in sella (unità al secondo di gioco, col domatore a 6 a piedi).
@export var ride_speed: float = 8.0
@export var gallop_speed: float = 12.0
@export var momentum_seconds: float = 3.0
## Sotto questa velocità lo slancio si perde, dopo tanti secondi.
@export var stop_speed: float = 2.0
@export var stop_seconds: float = 0.15
## Lo slancio che conta come pieno, e quanto si allontana la camera.
@export_range(0.0, 1.0) var full_momentum: float = 0.95
@export var camera_pull: float = 0.28
## Chi si trova davanti a slancio pieno: raggio e danno.
@export var trample_radius: float = 1.4
@export var trample_damage: float = 6.0
## L'onda della carica d'ingresso: quanto davanti cade e quanto è larga.
@export var charge_ahead: float = 5.0
@export var charge_radius: float = 8.0
@export var charge_damage: float = 6.0
## Il volo di chi viene travolto: quanto lontano, altezza e secondi (minimo e massimo).
@export var fling_push: Vector2 = Vector2(2.5, 5.0)
@export var fling_height: Vector2 = Vector2(0.9, 1.9)
@export var fling_seconds: Vector2 = Vector2(0.42, 0.58)
## Come corre ogni elemento.
@export var gaits: Array[ZonesGaitData] = []

@export_group("Strada")
## Le strade libere: quanto sono larghe da ogni lato, in quanti secondi diventano verdi, e quanto
## alla larga ne stanno le pattuglie.
@export var road_half: float = 9.0
@export var road_seconds: float = 4.0
@export var road_keep: float = 28.0
## Le creature che corrono accanto: quante, per quanto, dopo quanto ne tornano altre; da quanto
## lontano arrivano, e quanto stanno larghe (la più vicina e la più lontana).
@export var runner_count: int = 6
@export var runner_seconds: float = 6.0
@export var runner_rest: float = 25.0
@export var runner_from: float = 19.0
@export var runner_wide: Vector2 = Vector2(3.6, 7.0)
## La scia di fiori: dopo quanto dall'inizio e ogni quanto, da quanto si deve galoppare; a che
## distanza sta l'attività a cui porta, e in quanti gradi davanti.
@export var trail_first: float = 20.0
@export var trail_every: float = 45.0
@export var trail_gallop: float = 0.8
@export var trail_reach: Vector2 = Vector2(36.0, 95.0)
@export var trail_degrees: float = 62.0
## Dove comincia e a quanto dall'attività finisce, ogni quanto c'è un fiore, quanti al massimo.
@export var trail_ahead: float = 13.0
@export var trail_stop: float = 12.0
@export var trail_step: float = 4.0
@export var trail_most: int = 16
@export var trail_focus: float = 2.0
@export var trail_seconds: float = 40.0
@export var trail_petals: Color = Color(1.0, 0.62, 0.86)


## I luoghi che questa volta non sono roccaforti (si riconoscono da cosa c'è in mezzo: le roccaforti sono copie).
func quiet_places() -> Array[StrongholdData]:
	return places.filter(func(place: StrongholdData) -> bool:
		return not strongholds.any(func(taken: StrongholdData) -> bool: return taken.landmark == place.landmark))


## Quanta parte della sua vita e del suo danno ha il boss a questo secondo di gioco.
func boss_life_at(elapsed: float) -> float:
	return clampf(remap(elapsed, boss_grows.x, boss_grows.y, boss_life.x, boss_life.y), boss_life.x, boss_life.y)


func boss_damage_at(elapsed: float) -> float:
	return clampf(remap(elapsed, boss_grows.x, boss_grows.y, boss_damage.x, boss_damage.y), boss_damage.x, boss_damage.y)


## Come corre un mostro di questo elemento (null = come tutti).
func gait_of(element: TypeData) -> ZonesGaitData:
	for gait: ZonesGaitData in gaits:
		if gait.element == element:
			return gait
	return null


## Quanto è largo un gruppo di fuggiaschi: la nebbia ne fa scappare molti di più.
func crowd_spread(amount: int) -> float:
	return fugitive_spread * sqrt(maxf(float(amount) / fugitive_group, 1.0))


## Dove possono passare creatura rara e Colosso.
func roam_area() -> Rect2:
	return roam if roam.has_area() else Rect2(-rare_edge, -rare_edge, rare_edge * 2.0, rare_edge * 2.0)
