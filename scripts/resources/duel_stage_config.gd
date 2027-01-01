class_name DuelStageConfig
extends Resource
## La scena del duello col boss (docs/PIANO_REGIA_DUELLO.md): dove stanno
## domatore, mostri e boss, le inquadrature, la radura e la sua luce.
## I valori veri sono in data/config/duel_stage.tres.
##
## I mostri stanno ad arco davanti al domatore, rivolti al boss, che è lontano a
## destra. Quando si sceglie chi agisce si vedono tutti; poi la camera va addosso
## a lui (docs/PIANO_ORDINI_DOMATORE.md). I posti non cambiano mai durante il duello.

## Fin dove si sta di lato in un'inquadratura, in mezze altezze dello schermo (il
## bordo di uno schermo 16:9 è a 1,78).
const FRAME_SIDE: float = 1.35

@export_group("Posti")
@export var boss_at: Vector3 = Vector3(6.4, 0.0, -2.6)
@export var tamer_at: Vector3 = Vector3(-5.4, 0.0, 1.4)
## Il centro del campo: attorno crescono le piante.
@export var field_center: Vector3 = Vector3.ZERO
## I posti dei mostri, per quanti sono in campo: un arco davanti al domatore,
## circa alla stessa distanza da lui, senza che uno copra l'altro o il boss
## nella vista generale.
@export var places_two: PackedVector3Array = PackedVector3Array()
@export var places_three: PackedVector3Array = PackedVector3Array()
@export var places_four: PackedVector3Array = PackedVector3Array()

@export_group("Domatore")
## Il corpo in 3D (scenes/duel_tamer.tscn): la testa è quella della classe scelta.
@export var tamer_scene: PackedScene
## Quanto è ingrandito il modello, e il lato del riquadro che lo contiene: da lì
## vengono inquadrature, anelli e scritte.
@export var tamer_size: float = 1.0
@export var tamer_height: float = 2.25
## Quanto è largo dove la mano del boss lo stringe, e a che altezza (parti della sua altezza).
@export var tamer_grip: Vector2 = Vector2(0.4, 0.55)
## Quanto si schiaccia e si allunga nei movimenti, rispetto a uno sprite (0 = mai).
@export_range(0.0, 1.0, 0.05) var tamer_give: float = 0.0
## Quando cade, dopo quanti secondi tocca terra (dipende dal movimento del forno).
@export var tamer_fall_seconds: float = 0.35

@export_group("Inquadrature")
## La generale: si vedono tutti, un po' dall'alto. È la scelta di chi agisce, il
## passaggio al turno del boss, l'attesa.
@export var wide_shot: DuelShot
## La scelta della mossa: addosso a chi agisce, col boss in fondo (nei dati guarda
## il primo posto e un mostro allo stadio 3). Gli altri non si vedono (tranne col
## domatore: order_shot).
@export var choice_shot: DuelShot
## La conferma: stretta su chi agisce (nei dati guarda il primo posto).
@export var confirm_shot: DuelShot
## Il colpo che arriva sul boss.
@export var strike_shot: DuelShot
## Il boss a terra e l'All-Out; crowd_shot è la stessa con 4 mostri in campo.
@export var close_shot: DuelShot
@export var crowd_shot: DuelShot
## Il turno del boss: alle spalle di chi è nel mirino, bassa: il boss incombe.
@export var defense_shot: DuelShot
## Il colpo che attraversa il campo o cade dal cielo: dentro ci sono il primo posto e
## il boss.
@export var field_shot: DuelShot
## Una mossa buona, all'impatto: più vicina al boss.
@export var impact_shot: DuelShot
## Una mossa di sostegno: sulla squadra.
@export var squad_shot: DuelShot

## Sotto questa inclinazione gli effetti stesi a terra sarebbero una riga: per
## loro la camera guarda in giù almeno così.
@export_range(0.0, 60.0, 0.1, "degrees") var effects_tilt_min: float = 4.0

## L'entrata del boss: sugli occhi (look_at non conta: li trova la scena) e
## mentre ruggisce.
@export var eyes_shot: DuelShot
@export var roar_shot: DuelShot
## Un mostro va KO, o la medusa salva: stretta su di lui (nei dati guarda il primo posto).
@export var fallen_shot: DuelShot
@export_group("Scene degli ordini")
## Il domatore da vicino, mentre si sceglie l'ordine e quando chiama: lui in primo
## piano e tutti i mostri in vista attorno, con 2, 3 e 4 (scelto da Davide).
@export var order_shot: DuelShot
## Quanto ci si avvicina quando chiama (0.1 = un decimo).
@export_range(0.0, 0.5, 0.01) var order_push: float = 0.06
## Quanto ci si avvicina a chi si rialza.
@export_range(0.0, 0.5, 0.01) var rescue_push: float = 0.12
## Quanto dura la chiamata, e quanto dura in tutto la scena di ogni ordine
## (genere di DuelOrderData → secondi).
@export var order_call: float = 0.4
@export var order_times: Dictionary[int, float] = {}
## Quanto si resta su chi è stato rialzato.
@export var risen_seconds: float = 0.55
## "Tutti insieme": quanto passa fra un mostro e l'altro, quanto dura il salto.
@export var rally_gap: float = 0.13
@export var rally_hop: float = 0.3
## "Cambia": quanto vicino al domatore svanisce chi esce e nasce chi entra (0 = addosso a
## lui, 1 = al suo posto), e che parte della scena prendono l'uscita e l'entrata.
@export_range(0.0, 1.0, 0.05) var swap_beside: float = 0.3
@export_range(0.1, 0.6, 0.01) var swap_leave_share: float = 0.36
@export_range(0.1, 0.6, 0.01) var swap_enter_share: float = 0.38
@export_group("Inquadrature di fine duello")
## Il finale: sulla squadra che ha vinto, o in basso sul domatore a terra (il
## suo look_at si conta da lui).
@export var victory_shot: DuelShot
## Vinto: prima da vicino sul domatore che volta le spalle al boss, per win_seconds; poi victory_shot.
@export var win_shot: DuelShot
## Vinto contro chi ha un corpo: quello che ne resta, tanti secondi dopo il crollo.
@export var remains_shot: DuelShot
@export var remains_after: float = 0.3
@export var remains_look_seconds: float = 1.6
@export var win_seconds: float = 1.45
@export var win_look_seconds: float = 0.4
@export var defeat_shot: DuelShot

@export_group("Movimenti della camera")
## La camera sempre in movimento (data/config/duel_flow.tres). Vuoto = come prima.
@export var flow: DuelFlow
## L'ondeggiare durante la scelta: gradi di lato, in alto, di pendenza, e
## quanti secondi dura un'andata e ritorno.
@export var sway_turn: float = 0.0
@export var sway_tilt: float = 0.0
@export var sway_roll: float = 0.0
@export var sway_seconds: float = 9.0
## Mentre si sceglie la camera si avvicina piano: di quanto (0.1 = 10%) e in
## quanti secondi.
@export_range(0.0, 0.3, 0.01) var creep: float = 0.0
@export var creep_seconds: float = 8.0
## Chi è più piccolo di full_side si guarda più da vicino, al massimo tanto
## (0.8 = a otto decimi della distanza).
@export var full_side: float = 2.2
@export_range(0.3, 1.0, 0.01) var nearest: float = 1.0
## Quanto forti sono scosse e lampi (0 = spenti).
@export_range(0.0, 2.0, 0.05) var shake_strength: float = 1.0
@export_range(0.0, 1.0, 0.05) var flash_strength: float = 1.0
## Il rallentatore: quanto è forte (0 = spento), a quanto corre la scena quando
## è pieno, e quanto dura quello dei colpi forti.
@export_range(0.0, 1.0, 0.05) var slow_strength: float = 1.0
@export_range(0.05, 1.0, 0.01) var slow_pace: float = 0.2
@export var slow_seconds: float = 0.45
## Fra un lampo grande e l'altro passano almeno tanti secondi (veri).
@export var flash_gap: float = 0.5

## Le scosse: la mossa buona, un colpo preso (alla fine dell'attacco), il sobbalzo
## di chi è colpito; quanto durano quelle della camera e quante volte vanno e vengono.
@export var good_shake: float = 0.22
@export var hurt_shake: float = 0.18
@export var boss_shake: float = 0.22
@export var shake_seconds: float = 0.3
@export var shake_beats: float = 4.0
## In quanto la camera torna sulla scelta, e va sull'inquadratura finale; in quanto
## l'ondeggiare nasce o si spegne.
@export var choice_seconds: float = 0.45
## Da vicino si passa a un altro con uno stacco veloce.
@export var swap_seconds: float = 0.18
## Nella generale la camera si sporge verso chi si sta guardando: in quanto, di
## quanta parte della strada, e quanto si avvicina (0.07 = 7%).
@export var lean_seconds: float = 0.35
@export_range(0.0, 1.0, 0.01) var lean_share: float = 0.14
@export_range(0.0, 0.5, 0.01) var lean_near: float = 0.07
## In quanto spariscono gli altri quando la camera va addosso a uno, e in quanto
## tornano prima di un'azione o di un colpo.
@export var hide_seconds: float = 0.22
@export var show_seconds: float = 0.14
## Nelle inquadrature da vicino si fa da parte chi sta davanti al protagonista, o
## più vicino di così alla camera.
@export var too_near: float = 4.0
## E chi sta a meno di così dalla linea fra lui e il boss: lì passano i colpi.
@export var lane: float = 2.6
@export var sway_fade: float = 0.4

@export_group("Tempi della scena")
## Quanto resta la scena dopo il contrattacco, il colpo dell'All-Out, la talpa che scava
## (le azioni dei mostri hanno i loro tempi in "Coreografie").
@export var base_seconds: float = 0.5
@export var all_out_seconds: float = 1.2
@export var dig_seconds: float = 0.6
## Il passaggio al turno del boss, e la sua preparazione prima di ogni attacco.
@export var pass_seconds: float = 0.7
@export var prepare_seconds: float = 0.6
## Mentre si prepara gli occhi del boss brillano tante volte di più.
@export var prepare_eyes: float = 2.5

@export_group("Momenti forti")
## L'entrata del boss (spenta: si sceglie subito): secondi sugli occhi, del
## ruggito e della camera che arretra; il nero che si apre; quanto resta se il
## giocatore la salta.
@export var entrance: bool = true
@export var entrance_times: Vector3 = Vector3(1.0, 0.9, 0.9)
@export var curtain_seconds: float = 0.35
## Arrivando dalla scena in cui cade nella tana: in quanto si scioglie l'ultimo fotogramma di prima; quanto si
## resta contro i suoi occhi, col titolo mentre la camera arretra, e della camera che va alla generale; a che secondo dello
## scatto del volto (STIR) comincia; l'inquadratura, contata dagli occhi.
@export var frame_seconds: float = 0.55
@export var eyes_entrance_times: Vector3 = Vector3(0.75, 1.25, 0.9)
@export var eyes_entrance_from: float = 2.35
## Chi si dispone secondo da dove lo si guarda, all'apertura è disposto come se la camera fosse a questa distanza dagli occhi.
@export var eyes_met_from: float = 3.4
@export var downed_eyes_shot: DuelShot
@export var skip_seconds: float = 0.3
## Il ruggito: in quanto la camera ci va e il boss si alza, la scossa, e quante
## volte più della loro luce brillano gli occhi.
@export var roar_look_seconds: float = 0.2
@export var roar_shake: float = 0.3
@export var roar_eyes: float = 4.0
## Il taglio a tutto schermo (CHIUDE! e All-Out): quanto dura; poi quanto resta
## la scena di una mossa che chiude dopo il colpo.
@export var cut_seconds: float = 0.85
@export var closing_after: float = 0.95
## L'All-Out: la squadra si raccoglie, poi parte uno dopo l'altro.
@export var all_out_charge: float = 0.3
@export var all_out_stagger: float = 0.07
## Il cielo rosso: quanto lo è mentre il boss attacca prima di metà vita (dopo
## lo è del tutto, e ci resta), in quanto cambia, quanto dura il ruggito.
@export_range(0.0, 1.0, 0.05) var attack_rage: float = 0.45
@export var rage_seconds: float = 0.5
@export var enraged_seconds: float = 1.3
## Il finale (secondi): l'ultimo colpo al rallentatore; se si è vinto la camera sulla squadra, dopo la
## fine del boss; se si è perso quanto dura la scena del domatore a terra.
@export var finale_slow: float = 0.5
@export var victory_seconds: float = 1.1
@export var defeat_seconds: float = 2.2
## Il turno del boss, finiti i colpi: l'ultimo parato (quanto dura prima del
## contrattacco, di cui parte al rallentatore), un mostro KO, la medusa che salva.
@export var parry_seconds: float = 0.5
@export var parry_slow: float = 0.3
@export var counter_charge: float = 0.14
@export var fallen_seconds: float = 1.3
@export var saved_seconds: float = 1.3
## Il boss che va a terra: quanto resta la scena dopo che ha toccato.
@export var down_seconds: float = 0.7
@export var down_shake: float = 0.35
## Il boss che dorme ancora (la vena del sonno, mappa delle zone): quanto dura e quanto si affloscia.
@export var sleep_seconds: float = 1.4
@export var sleep_shape: Vector2 = Vector2(1.07, 0.86)

@export_group("Coreografie")
## La coreografia di ogni gesto, nell'ordine di TechniqueData.Gesture (il primo,
## NONE, non conta: le firme la dicono nei loro dati).
@export var gesture_acts: Array[DuelMoveData.Act] = []
## I tempi dell'attacco base e delle sei coreografie.
@export var base_act: DuelAct
@export var assault: DuelAct
@export var leap: DuelAct
@export var shot: DuelAct
@export var sky: DuelAct
@export var place: DuelAct
@export var support: DuelAct
## Una mossa buona (debolezza o reazione) resta in scena tanto di più.
@export var good_seconds: float = 0.4
## Quanti bagliori e colpi in volo ci possono stare insieme (creati all'avvio).
@export var spark_pool: int = 40

## Dopo l'impatto della mossa buona: in quanto la camera stringe, il fermo
## d'impatto (secondi, e quanto corrono ancora figure ed effetti).
@export var impact_seconds: float = 0.1
@export var hit_stop_seconds: float = 0.12
@export var hit_stop_pace: float = 0.04
## Lo slancio di chi lancia da lontano, e quanto è larga la luce che torna sul
## boss dopo la parata dell'ultimo colpo.
@export var cast_step: float = 0.7
@export var shot_width: float = 1.1
## Morsi e artigli: quanto è lungo il disegno, dal mostro davanti al boss in là.
@export var close_length: float = 4.4
## Needlestorm: quante raffiche di aghi, quanto aperte (gradi), con che disegno.
@export var volleys: int = 3
@export var volley_degrees: float = 24.0
@export var needle_sheet: VfxSheet
## I disegni con una rincorsa (il masso che cade, la colonna, l'affondo): dopo
## quanti secondi battono. Partono prima di altrettanto, così toccano il boss
## proprio all'impatto. Sono i light_delay dei loro effetti a volume.
@export var sheet_leads: Dictionary[VfxSheet, float] = {}
## L'attacco base ha il suo colpo disegnato (BaseShotData.duel_sheet), e i frutti lo cambiano.
## Spento = corsa e lampo bianco.
@export var base_hits: bool = true
## I colpi disegnati per il duello (hit_sheet delle versioni da duello): quanto
## sono grandi (raggio, parte dell'altezza del boss), quanto stanno davanti a lui
## verso la camera, quanto trema tutto, e quanto pesano sul boss una mossa buona
## e i colpi dopo il primo.
@export var hit_size_share: float = 0.333
@export var hit_ahead: float = 1.2
## Lo stesso per una trappola appena posata: poco, così chi la posa le sta davanti.
@export var laid_ahead: float = 0.3
@export var hit_quake: float = 0.14
@export var hit_good_strength: float = 1.35
@export var hit_beat_strength: float = 0.7
## Come incassa il boss, nell'ordine di DuelMoveData.Reaction.
@export var reactions: Array[DuelReaction] = []
## La trappola posata, se la mossa non ha un disegno suo.
@export var trap_sheet: VfxSheet
## Quanto davanti al boss si vedono i colpi, e quanto davanti al domatore le barriere (oltre la squadra).
@export var hit_before_boss: float = 1.5
@export var barrier_step: float = 6.7
## La stella d'impatto e la colonna di luce del sostegno.
@export var star_size: float = 3.2
@export var beam_height: float = 4.2
## Dopo la partenza del colpo la camera arriva con questo ritardo.
@export var follow_seconds: float = 0.1
## Una Raffica: secondi fra un colpo e l'altro.
@export var flurry_step: float = 0.09
## I disegni di scudo e cura su un mostro (sul domatore li mette il gioco), e
## quanto sono grandi rispetto a lui.
@export var shield_sheet: VfxSheet
@export var heal_sheet: VfxSheet
@export var worn_share: float = 0.6
## Il disegno di una zona non è mai più largo di così (raggio): nella partita
## copre un'orda, qui sta sotto un boss solo.
@export var area_radius_max: float = 2.6
## La pioggia di cristalli: quanti se ne vedono e quanto lontano dal punto.
@export var crystals: int = 5
@export var crystal_spread: float = 1.6
## Gli effetti che partono da soli: quanto dura il loro momento e quanto passa
## fra un lampo e l'altro; una mossa lanciata un giro fa: quanto si raccoglie la
## luce prima dello scoppio, e quanto è larga.
@export var lone_seconds: float = 0.6
@export var lone_step: float = 0.08
## Una mossa lanciata prima che colpisce di nuovo col suo disegno (creature,
## mosse che restano, colpi che tornano): quanto dura la scena dal colpo, quanto
## forte scuote il boss (1 = come al lancio), e quanto si allarga ogni volta il
## disegno di una mossa che cresce.
@export var again_after: float = 0.95
@export var again_strength: float = 0.7
## Una reazione: il suo disegno parte tanto dopo il colpo, e la scena lo aspetta per tanto.
@export var reaction_after: float = 0.35
@export var reaction_seconds: float = 0.75
@export var again_growth: float = 0.14
## Più aree che restano insieme: ognuna si rimpicciolisce di tanto per ogni altra
## (fino a again_smallest) e si affiancano, larghe in tutto così (parte
## dell'altezza del boss), perché si riconoscano e la testa resti fuori.
@export var again_crowd: float = 0.8
@export var again_smallest: float = 0.5
@export var again_spread: float = 0.5
@export var burst_seconds: float = 0.4
@export var burst_glow: float = 2.6
## Il boss finisce in una trappola: quanto si fa avanti, quanto davanti a lui
## sta la trappola, quanto è larga, quanto sono lontane se sono più di una, e
## quanto il morso resta sotto gli occhi.
@export var trap_step: float = 0.8
@export var trap_before_boss: float = 1.1
@export var trap_size: float = 2.0
@export var trap_spread: float = 1.7
@export var trap_after: float = 0.8
@export var trap_shot: DuelShot
## Chi colpisce con le mani arriva un po' prima del bersaglio (parte dell'altezza di chi le prende).
@export var hand_before: float = 0.4
## I colpi del boss: da dove partono (parte della sua altezza sopra il centro),
## quanto è larga la luce che vola e quanto si alza a metà strada.
@export var bolt_from: float = 0.2
@export var bolt_width: float = 1.3
@export var bolt_arc: float = 0.5
## Il balzo del boss quando attacca e il passo indietro di chi schiva: quanto,
## poi secondi per andare e per tornare.
@export var boss_lunge: float = 0.8
@export var lunge_seconds: Vector2 = Vector2(0.15, 0.3)
@export var dodge_step: float = 1.0
@export var dodge_seconds: Vector2 = Vector2(0.08, 0.22)
## In quanto cambiano luce e forma: chi aspetta si spegne, gli occhi tornano
## normali, il boss si sdraia; in quanto la camera va sul boss a terra.
@export var dim_seconds: float = 0.25
@export var close_seconds: float = 0.18
## Lo scatto senza carica (contrattacco, All-Out).
@export var quick_dash: float = 0.12

## Un colpo fatto col corpo (boss in 3D): di quanto la mano sta verso la camera rispetto a chi la prende
## (parte del suo lato: davanti, se no lo sprite la coprirebbe), quanto dura il fermo d'impatto, quanto
## trema tutto alla fine.
@export var hand_front: float = 0.22
@export var hand_freeze: float = 0.07
@export var hand_shake: float = 0.3
## I pugni a terra: quanto trema la camera a ognuno, quanto sobbalza chi non è colpito e per quanto.
@export var pound_shake: float = 0.35
@export var pound_jounce: Vector2 = Vector2(0.45, 0.24)

@export_group("Frutti")
## I colpi in più della Doppianana: quanto distano di lato e in alto (parti dell'altezza del boss), e
## dopo quanto parte ognuno. Un raggio di lato non si vedrebbe: ognuno sta sopra al vicino.
@export var fruit_copy_step: float = 0.15
@export var fruit_copy_rise: float = 0.09
@export var fruit_beam_rise: float = 0.15
@export var fruit_copy_delay: float = 0.05
## A che altezza è il petto nei disegni (parte dell'altezza del boss): un colpo più grande cresce
## attorno a lì, non dai piedi.
@export var fruit_chest: float = 0.54
## Quanto si vede della grandezza del Cocomerone, e il più che un colpo può crescere: poco dopo gli
## occhi del boss devono tornare a vedersi.
@export var fruit_size_share: float = 0.5
@export var fruit_size_max: float = 1.8
## Quello che resta sul campo (DuelFruitView): i fogli dei colpi, l'acino, lo scoppio, la pozza.
@export var fruit_config: FruitConfig
@export var fruit_pip_sheet: VfxSheet
@export var fruit_pop_sheet: VfxSheet
@export var fruit_pool_sheet: VfxSheet
## Acini: quanto distanti fra loro e da quelli di un altro mostro (parti dell'altezza del boss) e quanto
## grandi. Dove stanno lo dice il corpo del boss (pips_bone).
@export var fruit_pip_ring: float = 0.07
@export var fruit_lane: float = 0.17
@export var fruit_pip_size: float = 0.36
## Lo scoppio di un acino (raggio).
@export var fruit_pop_size: float = 0.9
## Uno scoppio grosso (Melagranata, un seme che fiorisce) e il fulmine, dal petto del boss.
@export var fruit_burst_size: float = 2.6
@export var fruit_bolt_sheet: VfxSheet
@export var fruit_bolt_size: float = 1.5
## Il seme: quanto sotto il petto (parti dell'altezza del boss), quanto è grande, in quanto si gonfia.
@export var fruit_seed_below: float = 0.12
@export var fruit_seed_size: float = 0.75
@export var fruit_swell_seconds: float = 0.5
## La vita succhiata: quante gocce.
@export var fruit_drops: int = 3
## Chiodi: quanti, quanto davanti al boss, quanto distanti, quanto grandi.
@export var fruit_nails: int = 4
@export var fruit_nail_before: float = 2.6
@export var fruit_nail_step: float = 0.95
@export var fruit_nail_size: float = 0.75
## Quanto è larga la pozza (parte dell'altezza del boss), e in quanto ribolle prima di ferirlo.
@export var fruit_pool_share: float = 0.8
@export var fruit_boil_seconds: float = 0.35
## Spine attorno al mostro: quante, quanto lontane (parte della sua altezza), quanto lunghe, quanto
## corrono (radianti al secondo), in quanto arrivano sul boss.
@export var fruit_thorns: int = 3
@export var fruit_orbit: float = 0.56
@export var fruit_thorn_size: float = 0.9
@export var fruit_spin: float = 2.6
@export var fruit_sting_seconds: float = 0.22
## Il colpo che torna: quanto è lungo, quanto lontano va dietro al boss, in quanto, e quanto si alza.
@export var fruit_return_size: float = 2.0
@export var fruit_far: float = 9.0
@export var fruit_back_seconds: float = 0.42
@export var fruit_arc: float = 1.2

## Quanti colpi si disegnano al massimo in un attacco. Un ventaglio, o uno per lato, sta attorno al
## petto a questa distanza (parte dell'altezza del boss); quelli legati da un picciolo sono più larghi.
@export var fruit_copies_most: int = 12
@export var fruit_ring: float = 0.24
@export var fruit_tied_step: float = 0.3
## I colpetti di fila: quanto si sparpagliano (parte dell'altezza del boss).
@export var fruit_flurry: float = 0.16
## Le strade: in quanto arriva il colpo, da quanto lontano, quanto è lungo.
@export var fruit_road_seconds: float = 0.36
@export var fruit_road_far: float = 5.0
## Da quanto in alto cade un colpo che viene dal cielo.
@export var fruit_drop_high: float = 7.0
@export var fruit_road_size: float = 3.4
## Il picciolo: quanto è spesso e per quanto si vede.
@export var fruit_stem_width: float = 0.35
@export var fruit_stem_seconds: float = 0.35
## Il fantasma: quanto sta di fianco e indietro rispetto al mostro (parti della sua altezza).
@export var fruit_ghost_step: Vector2 = Vector2(0.55, 0.35)
@export var fruit_ghost_tint: Color = Color(0.8, 0.93, 1.0, 0.6)
## In guardia davanti al domatore: quanto avanti (parte della sua altezza), quanto grande.
@export var fruit_guard_ahead: float = 0.6
@export var fruit_guard_size: float = 1.1

@export_group("La presa")
## La camera, in secondi dall'inizio dell'attacco: quando si avvicina e quanto ci mette, quando torna
## indietro e quanto ci mette.
@export var grab_times: Vector4 = Vector4(1.3, 0.8, 3.35, 0.35)
## Da vicino: quanto è lontana, quanto guarda in giù, quanto gira rispetto all'inquadratura dei colpi, e
## cosa guarda (unità davanti ai suoi occhi, sopra, e verso chi ha in mano).
@export var grab_distance: float = 4.3
@export var grab_tilt: float = -4.0
## Da quanti gradi di lato, al massimo, si guarda il suo volto.
@export var grab_side: float = 20.0
@export var grab_aim: Vector3 = Vector3(1.25, -0.4, 0.7)
## Dove lo stringe: a che altezza del corpo (0 = piedi, 1 = testa), e quanto è alta la fascia che tiene.
@export_range(0.0, 1.0, 0.01) var grab_height: float = 0.4
@export_range(0.0, 0.5, 0.01) var grab_band: float = 0.13
## Chi interviene si muove tanti secondi prima dello schianto.
@export var grab_help_before: float = 1.0
## Ogni quanto si dibatte chi è in mano, e quanto ci mette a tornare al suo posto se lo liberano.
@export var grab_struggle_seconds: float = 0.36
@export var grab_freed_seconds: float = 0.35

@export_group("Schermata viva")
## Il ventaglio nasce così avanti ai piedi di chi agisce (parte della sua altezza).
@export var menu_from: float = 0.42

@export_group("Umori")
## La scena viva (docs/PIANO_INTERVENTI.md, passo N5). I gesti sono DuelGesture.
## Ogni "strength" è la forza di quel movimento: 0 = non si muove.
## Il boss minaccia mentre si sceglie: i gesti fra cui pesca, dopo quanti secondi
## fa il primo, ogni quanti (da, a) gli altri, e quanto accorcia l'attesa sotto
## metà vita.
@export var threats: Array[DuelGesture] = []
@export_range(0.0, 2.0, 0.05) var threat_strength: float = 1.0
@export var threat_first: float = 2.5
@export var threat_every: Vector2 = Vector2(4.0, 7.0)
@export_range(0.1, 1.0, 0.05) var threat_rush: float = 0.7
## La gioia: dopo una debolezza, e dopo un CHIUDE! (great). Chi è stanco salta
## tired_joy volte tanto.
@export var joy: DuelGesture
@export var great_joy: DuelGesture
@export_range(0.0, 2.0, 0.05) var joy_strength: float = 1.0
@export var joy_delay: float = 0.2
@export var joy_stagger: float = 0.08
@export_range(0.0, 1.0, 0.05) var tired_joy: float = 0.5
## Chi è puntato dal boss: il sussulto, e come si ritrae finché dura.
@export var flinch: DuelGesture
@export_range(0.0, 2.0, 0.05) var wary_strength: float = 1.0
@export var wary_seconds: float = 0.2
@export var wary_step: float = 0.28
@export var wary_bend: float = 7.0
@export var wary_shape: Vector2 = Vector2(1.04, 0.95)
## Sotto questa parte di vita sta curvo col fiato corto.
@export_range(0.0, 1.0, 0.01) var tired_life: float = 0.33
@export_range(0.0, 1.0, 0.05) var tired_strength: float = 1.0
@export var tired_seconds: float = 0.6
@export var tired_bend: float = 10.0
@export var tired_shape: Vector2 = Vector2(1.07, 0.87)
@export var tired_breath: float = 0.055
@export var tired_pace: float = 2.1
## Quanto ci mette un gesto a prendere il posto di un altro, e quanto è fitto il
## tremito.
@export var gesture_blend: float = 0.1
@export var tremble_speed: float = 55.0

@export_group("Interventi")
## I colpi del boss quando qualcuno interviene: di fianco, con dentro il bersaglio,
## chi lo aiuta e il boss (nei dati guarda il primo posto).
@export var blow_shot: DuelShot
## Chi interviene si carica, poi va al suo posto (e con lui la camera); lo
## scatto finale sul boss; quanto resta la scena dopo.
@export var help_charge: float = 0.35
@export var help_move: float = 0.3
@export var help_dash: float = 0.2
@export var help_after: float = 0.5
## Chi si mette in mezzo: quanto davanti al bersaglio (lì si alza anche il muro),
## il passo avanti di chi difende sé stesso, quanto salta.
@export var guard_step: float = 1.9
@export var brace_step: float = 0.6
@export var help_hop: float = 1.3
## Il muro, e il disegno attorno al bersaglio: raggio, parte della sua altezza.
@export var guard_size: float = 0.4
@export var around_size: float = 0.3
## Chi assiste corre incontro ai colpi: a che punto della strada (0.5 = a metà),
## quanto di fianco, e il salto sul colpo (altezza, secondi).
@export_range(0.1, 0.9, 0.01) var cross_share: float = 0.5
@export var cross_aside: float = -0.71
@export var cross_hop: float = 1.2
@export var cross_hop_seconds: float = 0.34
## Il disegno del fulmine del Parafulmine (cimelio), addosso al boss.
@export var bolt_sheet: VfxSheet
## Un colpo indebolito resta grosso così (1 = come prima).
@export_range(0.1, 1.0, 0.05) var weak_bolt: float = 0.6
## Un colpo deviato: quanto prima del bersaglio l'onda lo sposta, di quanto gli
## passa accanto (parte della sua altezza), quanto si scansa il bersaglio (parte
## di quella distanza), e quanto continua oltre, in secondi.
@export var wave_step: float = 3.4
@export var miss_aside: float = 0.5
@export var dodge_share: float = 0.5
@export var miss_beyond: float = 5.0
@export var miss_seconds: float = 0.16
## L'attacco speciale: quanto dura il boss che si carica, quanto si scurisce il
## cielo, quante volte più grosso è il colpo, quanto è grande il suo disegno
## attorno al domatore (raggio, parte della sua altezza), la scossa alla fine.
@export var special_seconds: float = 1.3
@export_range(0.0, 1.0, 0.05) var special_dark: float = 0.75
@export var special_bolt: float = 2.4
@export var special_size: float = 0.75
## Il disegno di un attacco normale, in volte chi lo prende, e la misura minima di chi lo prende.
@export var blow_size: float = 0.36
@export var blow_least: float = 1.8
@export var special_shake: float = 0.4
@export var special_after: float = 0.5

@export_group("Il buio")
## Gli occhi da vicinissimo: angolo, e di quanto sta più in là dei suoi occhi il punto guardato; da che distanza
## parte e a che distanza arriva, in quanti secondi.
@export var gaze_shot: DuelShot
@export var gaze_far: float = 3.6
@export var gaze_near: float = 2.4
@export var gaze_lead: float = 0.8
## Coi suoi occhi: quanto sta davanti a loro la camera, che lente, quanto pende, e in quanto passa da uno all'altro.
@export var gaze_ahead: float = 2.6
@export var gaze_fov: float = 30.0
@export var gaze_roll: float = 4.0
@export var gaze_turn: float = 0.2
## Finché guarda qualcuno gli si avvicina, di tante unità al secondo, al massimo per tanti secondi.
@export var gaze_push: float = 2.4
@export var gaze_stare: float = 1.2
## Il battito di palpebre fra un'inquadratura e l'altra.
@export var blink_shut: float = 0.06
@export var blink_opens: float = 0.16
## Il campo largo prima che si spenga la luna, e in quanto si spegne.
@export var moon_seconds: float = 0.35
@export var lights_out_seconds: float = 0.45
## Torna la luce: quanto dura il nero, poi per quanto lui sta lì e nessuno si muove, e la scossa.
@export var dark_shut: float = 0.3
@export var dark_stare: float = 0.7
@export var dark_shake: float = 0.3
## Quanto è vicino a chi colpirà, quanto agli altri almeno, e di quanti gradi può stargli di fianco.
@export var dark_near: float = 4.8
@export var dark_room: float = 3.6
@export var dark_around: float = 40.0
## Dopo il colpo resta lì almeno tanto; poi il nero con cui se ne va.
@export var dark_linger: float = 0.55
@export var dark_leave: float = 0.22
## L'inquadratura di quando compare, contata da chi è nel mirino: dove sta la camera (di lato, in alto,
## indietro), a che punto fra i due guarda e quanto in alto.
@export var reveal_eye: Vector3 = Vector3(1.6, 0.9, 4.2)
@export_range(0.0, 1.0, 0.01) var reveal_share: float = 0.5
@export var reveal_up: float = 2.6
## Fin dove arretra, e fra che altezze dello schermo si devono vedere i piedi di uno e gli occhi dell'altro (-1 = in
## fondo, 1 = in cima).
@export var reveal_most: float = 9.0
@export var reveal_room: Vector2 = Vector2(-0.6, 0.72)
@export var reveal_fov: float = 50.0
@export var reveal_roll: float = -4.0

@export_group("Sotto la zampa")
## L'attacco speciale di chi si porta via il domatore (DuelCaptive). Dove lo tiene: a quante unità dal boss, e di quanti gradi
## fuori dalla strada della squadra (meno di zero = nella vista larga sta a sinistra del boss, lontano dal menu).
@export var captive_near: float = 4.25
@export var captive_turn: float = -48.0
## La prima volta lo si vede arrivare: per quanto, da che distanza e a che velocità; le inquadrature che spingono, di quanto.
@export var captive_come: float = 2.1
@export var captive_from: float = 10.0
@export var captive_walk: float = 2.2
@export_range(0.0, 0.5, 0.01) var captive_push: float = 0.12
## La carezza: quanto dura in scena, quando la zampa tocca la testa, quanto lui cede (unità, secondi) e quanto trema tutto.
@export var captive_caress: float = 2.7
@export var captive_touch: float = 0.95
@export var captive_nudge: Vector2 = Vector2(0.08, 0.3)
@export var captive_shake: float = 0.12
## Il nero con cui se lo porta via (quanto dura, in quanto si riapre), e per quanto poi si guarda prima di scegliere.
@export var captive_dark: Vector2 = Vector2(0.34, 0.2)
@export var captive_rest: float = 1.0
## Il suo turno: quanto dura la stretta, quando comincia a piegarlo e in quanto, fin dove (parte del movimento), e quanto ci
## mette ad aprirgli la bocca davanti.
@export var captive_squeeze: float = 1.4
@export var captive_bend: Vector2 = Vector2(0.28, 0.55)
@export_range(0.0, 1.0, 0.01) var captive_bow: float = 0.4
@export var captive_gape: float = 0.75
## Dopo il morso, prima del nero che lo riporta al suo posto.
@export var captive_linger: float = 0.6
## Da quando si è scelto al morso la camera spinge piano, per tanto.
@export var captive_strike: float = 2.4
## Quanto è buio il cielo visto dalla gola.
@export_range(0.0, 1.0, 0.05) var captive_throat_dark: float = 0.45
## Dalla gola: dove sta la camera (di lato, in alto, quanto verso la punta del muso), cosa guarda (altezza su di lui).
@export var captive_throat: Vector3 = Vector3(0.0, -0.36, 0.22)
@export var captive_throat_aim: float = 1.1
@export var captive_throat_fov: float = 78.0
@export var captive_throat_roll: float = 0.0
@export var captive_come_shot: DuelShot
@export var captive_back_shot: DuelShot
@export var captive_side_shot: DuelShot
@export var captive_order_shot: DuelShot
@export var captive_squeeze_shot: DuelShot
@export var captive_blow_shot: DuelShot

@export_group("Al guinzaglio")
## L'attacco di chi prende qualcuno per la sciarpa (DuelLeash). Dove ci sono due numeri, o due inquadrature: in piedi, a quattro
## zampe. A quante unità gli sta mentre la prende, e poi con la stoffa tesa.
@export var leash_near: Vector2 = Vector2(3.6, 4.2)
@export var leash_far: Vector2 = Vector2(6.9, 7.4)
## Mentre la prende sta di tanto a lato, perché la mano arrivi sulla sciarpa e non sulla testa.
@export var leash_beside: float = 0.3
## La stoffa deve passare a tante unità dagli altri: per riuscirci lui si mette di fianco, al massimo di tanti gradi.
@export var leash_lane: float = 1.5
@export var leash_around: float = 40.0
## La prende: quanto dura in scena, quando le dita si chiudono, quanto sobbalza chi è preso (unità, secondi), quanto spinge la
## camera. Poi, dal suo pugno, per quanto si guarda prima di scegliere.
@export var leash_take: float = 1.25
@export var leash_grab: float = 0.7
@export var leash_nudge: Vector2 = Vector2(0.06, 0.18)
@export_range(0.0, 0.5, 0.01) var leash_push: float = 0.1
## Con un mostro, che è più basso: di quanto guarda più giù, e quanto sta più indietro (volte).
@export var leash_take_down: Vector2 = Vector2(0.65, 1.12)
@export var leash_rest: float = 0.55
## Quanto è buio il cielo finché tiene qualcuno, e in quanto torna com'era.
@export_range(0.0, 1.0, 0.05) var leash_dark: float = 0.6
@export var leash_dawn: float = 0.5
## Al buio, tornata la luce: per quanto si vedono solo la stoffa e i suoi occhi.
@export var leash_unseen: float = 0.25
## Ogni strattone: di quanto lo trascina, in quanto, e di quanto torna indietro se qualcuno lo ferma. Più vicino di così non arriva.
@export var leash_drag: float = 1.0
@export var leash_drag_seconds: float = 0.38
## Quanta parte di quel tratto fa, se qualcuno indebolisce il colpo senza fermarlo.
@export_range(0.0, 1.0, 0.05) var leash_weaker: float = 0.65
@export var leash_slips: float = 0.35
@export var leash_least: float = 3.7
## Di quanti gradi il domatore si butta indietro mentre aspetta, a ogni strattone, e all'ultimo (meno di zero = è tirato avanti),
## che lo piega anche di tanto (parte del movimento).
@export var leash_lean: Vector3 = Vector3(6.0, 12.0, -6.0)
@export_range(0.0, 1.0, 0.01) var leash_bow: float = 0.3
## Prima di puntare i piedi, lo strattone lo fa scattare in avanti di tanti gradi; e quanto li punta (parte del movimento).
@export var leash_jerk: float = 16.0
@export_range(0.0, 1.0, 0.01) var leash_brace: float = 0.3
## La stoffa: di quanto pende se è molle, quanto vibra a uno strattone; finito l'attacco, dopo quanto la molla e in quanto sparisce.
@export var leash_slack: float = 0.35
@export var leash_hum: float = 0.1
@export var leash_lets_go: float = 0.2
@export var leash_fades: float = 0.35
## Dal suo pugno (o da accanto al muso, coi denti sulla stoffa): dove sta la camera rispetto a lì (di lato, in alto, verso di lui), cosa guarda (altezza su chi è
## preso, e di quanto a lato: così resta posto per il menu), con che lente.
@export var leash_fist: Vector3 = Vector3(0.42, 0.5, 1.9)
@export var leash_fist_low: Vector3 = Vector3(1.35, -0.6, 2.1)
@export var leash_fist_aim: float = 0.7
@export var leash_fist_aside: Vector2 = Vector2(-0.3, -0.6)
@export var leash_fist_fov: float = 34.0
@export var leash_fist_roll: float = -3.0
## Quanto dopo lo strattone la camera è arrivata.
@export var leash_follows: float = 0.12
@export var leash_take_shot: DuelShot
@export var leash_take_low: DuelShot
@export var leash_blow_shot: DuelShot
@export var leash_blow_low: DuelShot
@export var leash_hoist_shot: DuelShot
@export var leash_hoist_low: DuelShot
@export var leash_grab_sound: SoundData
@export var leash_yank_sound: SoundData

@export_group("Allarme")
## Il boss attacca e si sceglie chi interviene (docs/PIANO_ALLARME.md). Spento =
## come prima: il boss aspetta fermo al suo posto.
@export var alarm: bool = true
## La camera addosso a chi può intervenire: più storta e più dal basso di choice_shot
## (nei dati guarda il primo posto).
@export var alarm_shot: DuelShot
## Lo scatto: quanti secondi, e a che punto della strada che ha il tempo rallenta.
@export var alarm_seconds: float = 0.3
@export_range(0.0, 1.0, 0.05) var alarm_surge: float = 0.7
## Più vicino di così a qualcuno della squadra non arriva mai (unità).
@export var alarm_room: float = 4.2
## Gli occhi del boss non salgono mai sopra quest'altezza dello schermo (0 = in
## cima): sopra c'è la sua barra della vita. Se serve, si ferma prima.
@export_range(0.0, 0.5, 0.01) var alarm_eyes_top: float = 0.11
## Un boss molto più alto degli altri (crowns del suo corpo): in ogni inquadratura la camera guarda più in su e si
## allarga, al massimo di tanti gradi, finché la cima della testa sta sotto quest'altezza dello schermo (0 = in cima).
@export_range(0.0, 0.5, 0.01) var tall_top: float = 0.095
@export var tall_tilt_most: float = 5.0
@export var tall_lens_most: float = 18.0
## Quanto spazio resta fra gli occhi del boss e il mostro che si guarda (parti dello schermo): se no la camera
## gli gira attorno.
@export var alarm_eyes_beside: float = 0.02
## Dove cominciano "CHI LO FERMA?" e il menu (parti dello schermo): gli occhi non ci devono finire sotto.
@export var alarm_eyes_menu: Vector2 = Vector2(0.645, 0.435)
## L'angolo in alto a destra coi foglietti del boss (parti dello schermo: da dove comincia, fin dove
## scende): se gli occhi ci finiscono, la camera guarda più in su.
@export var alarm_eyes_corner: Vector2 = Vector2(0.815, 0.21)
## Per farlo venire più vicino la camera guarda ancora più in su, al massimo di
## tanti gradi.
@export var alarm_tilt_most: float = 6.0
## Al buio sta dritto: gli occhi si tengono più in basso di così (parte dello schermo), e per riuscirci
## la camera può guardare più in su di altri gradi.
@export var dark_eyes_lower: float = 0.04
@export var dark_tilt: float = 8.0
## E stanno più lontani di così dalla domanda sopra al menu.
@export var dark_eyes_room: Vector2 = Vector2(0.04, 0.07)
## Quanto può stringere la camera (gradi) perché il boss incomba di più.
@export var alarm_lens_least: float = 40.0
## Il titolo dell'allarme sta in alto a sinistra: gli occhi del boss cominciano più a
## destra di così (parte dello schermo). Per riuscirci la camera gira attorno al
## mostro, al massimo di tanti gradi.
@export_range(0.0, 0.6, 0.01) var alarm_eyes_left: float = 0.35
@export var alarm_turn_most: float = 40.0
## E di quanti dall'altra parte, se gli occhi finissero sotto al menu.
@export var alarm_turn_back: float = 16.0
## Il lampo del primo attacco del turno (trasparente = niente lampo).
@export var alarm_flash: Color = Color(1.0, 0.1, 0.16, 0.8)
## Poi si avvicina sempre più piano: in questi secondi fa due terzi di quello
## che gli resta.
@export var alarm_creep: float = 5.0
## Slanciato: quanto è staccato da terra (parte della sua altezza), quanto si
## butta avanti (gradi) e che forma ha.
@export var alarm_lift: float = 0.1
@export var alarm_lean: float = 9.0
@export var alarm_shape: Vector2 = Vector2(1.05, 0.98)
## Quanto corre il mondo mentre si sceglie (1 = normale), e la scossa quando rallenta.
@export_range(0.01, 1.0, 0.01) var alarm_pace: float = 0.1
@export var alarm_shake: float = 0.25
## Scelto l'intervento si raccoglie a questa distanza dal suo posto, e da lì
## colpisce; poi torna in questi secondi.
@export var alarm_blow: float = 3.5
@export var alarm_back: float = 0.35
## Mentre si sceglie ringhia ogni tanti secondi (fra il primo e il secondo).
@export var alarm_growl: Vector2 = Vector2(5.0, 8.0)
## Chi può intervenire si tende: quanto (0 = no), in quanti secondi, quanto si
## fa avanti (unità), si piega (gradi), si schiaccia, e trema (parte dell'altezza).
@export_range(0.0, 2.0, 0.05) var ready_strength: float = 1.0
@export var ready_seconds: float = 0.25
@export var ready_step: float = 0.25
@export var ready_bend: float = 8.0
@export var ready_shape: Vector2 = Vector2(1.07, 0.92)
@export var ready_tremble: float = 0.004

@export_group("Movimenti delle figure")
## Quanto respira (parte dell'altezza) e in quanti secondi.
## I mostri che hanno lo scheletro (StageData.rig) si muovono con le ossa; spento = tutti col disegno
## intero, per confrontare (F6 nel duello).
@export var bones: bool = true
@export var breath_amount: float = 0.02
@export var breath_seconds: float = 2.6
## La carica prima di scattare: quanto arretra, quanto si piega (gradi) e la forma.
@export var wind_up: float = 0.35
@export var wind_up_lean: float = 8.0
@export var wind_up_squash: Vector2 = Vector2(1.14, 0.8)
## In corsa: quanto si butta avanti (gradi) e quanto si allunga; quanto dura lo
## slancio di chi lancia un colpo da lontano.
@export var rush_lean: float = 11.0
@export var rush_stretch: Vector2 = Vector2(1.26, 0.86)
@export var cast_seconds: float = 0.09
## Chi chiama un colpo dal cielo guarda in su (gradi).
@export var look_up_lean: float = 12.0
## Il colpo a contatto, il balzo per tornare (secondi e altezza), l'atterraggio.
@export var contact_seconds: float = 0.09
@export var back_seconds: float = 0.3
## Quanto resta sul colpo un mostro con le ossa: chi morde non sbatte e torna.
@export var rig_contact_seconds: float = 0.18
@export var back_hop: float = 0.55
@export var land_squash: Vector2 = Vector2(1.14, 0.84)
@export var land_seconds: float = 0.14
## Quanto alto passa chi salta addosso al boss.
@export var leap_height: float = 3.4
## Il contraccolpo: spinta (il boss, che è grande, ne sente boss_recoil volte) e
## ritorno; il sobbalzo: secondi e quante volte va e viene.
@export var recoil_distance: float = 0.45
@export var boss_recoil: float = 0.8
@export var recoil_seconds: float = 0.22
@export var jolt_seconds: float = 0.2
@export var jolt_beats: float = 2.5
## Fin dove arriva chi scatta: quanto resta dal boss, e quanto restano larghi quando
## arrivano insieme.
@export var reach_before_boss: float = 3.0
@export var reach_spread: float = 0.25

@export_group("Punta")
## Quanto sono più scuri i mostri che aspettano a ventaglio.
@export var waiting_tint: Color = Color(0.62, 0.6, 0.76)
## Il cerchio a terra: raggio, e colore quando il boss prende la mira.
@export var front_radius: float = 1.15
@export var threat_color: Color = Color(1.0, 0.16, 0.3)
## Il filo di luce dal domatore a chi ha la parola: largo quanto, e quanto è acceso
## mentre si sceglie e quando si conferma.
@export var thread_width: float = 0.5
@export_range(0.0, 1.0, 0.05) var thread_dim: float = 0.3
@export_range(0.0, 1.0, 0.05) var thread_bright: float = 1.0
## Il mucchietto di terra della talpa sottoterra.
@export var mound: Texture2D
@export var mound_height: float = 0.9

@export_group("Radura")
## Il seme delle posizioni: stesso seme, stessa radura.
@export var scenery_seed: int = 11
@export var trees: int = 0
@export var tufts: int = 0
@export var stones: int = 0
## Il pulviscolo che galleggia.
@export var motes: int = 0
## Dal centro del campo: fin dove non cresce niente di alto, e il cerchio delle pietre.
@export var field_radius: float = 9.0
@export var stone_circle: Vector2 = Vector2(9.6, 7.2)
@export var trees_from: float = 12.5
@export var trees_to: float = 27.0
## Fin dove arriva il terreno corrotto attorno al boss.
@export var corruption_reach: float = 3.4

@export_group("Luce")
## Da che parte sta la luna, vista dal campo.
@export var moon_direction: Vector3 = Vector3(0.745, 0.175, -0.63)
## Di quanto si allungano le ombre a terra (x, z) per ogni unità di altezza.
@export var shadow_reach: Vector2 = Vector2(-0.75, 0.5)
@export var shadow_color: Color = Color(0.01, 0.0, 0.04, 0.62)
## Quanto la luce di scoppi e fulmini accende terreno, piante e figure.
@export var light_gain: float = 0.7


## I posti a terra per una squadra di count mostri (da solo: il primo dei posti da 2).
func places(count: int) -> PackedVector3Array:
	if count <= 1:
		return places_two.slice(0, 1)
	if count == 2:
		return places_two
	return places_three if count == 3 else places_four


## Il primo posto: quello per cui sono scritte le inquadrature da vicino (follow).
func front() -> Vector3:
	return places_three[0] if not places_three.is_empty() else tamer_at


## La direzione dalla squadra (il domatore, al centro dell'arco) al boss, lunga 1:
## avanti e indietro si va lungo questa, mai lungo la x.
func line() -> Vector3:
	return (boss_at - tamer_at).normalized()


## Le stesse misure, ma con le viste più alte e più larghe per un boss che sta su dritto (view_up, view_room del corpo).
func for_body(body: BossBodyData) -> DuelStageConfig:
	if body == null or (body.view_up == 0.0 and body.view_room == 1.0):
		return self
	var out: DuelStageConfig = duplicate() as DuelStageConfig
	out.wide_shot = _raised(wide_shot, body.view_up, body.view_room)
	out.order_shot = _raised(order_shot, body.order_up, body.order_room)
	out.impact_shot = _raised(impact_shot, body.impact_up, 1.0)
	out.alarm_tilt_most += body.alarm_tilt
	out.choice_shot = _raised(choice_shot, 0.0, 1.0)
	out.choice_shot.tilt -= body.choice_tilt
	return out


## Lo stesso, per un boss che ha cambiato corpo e adesso sta basso (choice_tilt_low).
func for_low_body(body: BossBodyData) -> DuelStageConfig:
	if body == null or body.choice_tilt_low == 0.0:
		return self
	var out: DuelStageConfig = duplicate() as DuelStageConfig
	out.choice_shot = _raised(choice_shot, 0.0, 1.0)
	out.choice_shot.tilt += body.choice_tilt_low
	return out


func _raised(shot: DuelShot, up: float, room: float) -> DuelShot:
	var out: DuelShot = shot.duplicate() as DuelShot
	out.source = shot.origin()
	out.look_at.y += up
	out.distance *= room
	return out


## La generale, sporta un po' verso chi sta in place.
func leaning(place: Vector3) -> DuelShot:
	var shot: DuelShot = wide_shot.duplicate() as DuelShot
	shot.look_at += Vector3(place.x - shot.look_at.x, 0.0, place.z - shot.look_at.z) * lean_share
	shot.distance *= 1.0 - lean_near
	shot.source = wide_shot.origin()
	return shot


## La stessa inquadratura, più vicina di push (0.1 = un decimo).
func pushed(shot: DuelShot, push: float) -> DuelShot:
	var out: DuelShot = shot.duplicate() as DuelShot
	out.distance *= 1.0 - push
	out.source = shot.origin()
	return out


## Un'inquadratura del primo posto (scelta, difesa, conferma, KO) portata su chi
## sta in place ed è alto side: il boss resta davanti a lui.
func follow(shot: DuelShot, place: Vector3, side: float) -> DuelShot:
	return shot.carried(front(), place, boss_at, clampf(side / full_side, nearest, 1.0))


## La stessa inquadratura, scorsa di lato quanto basta perché chi sta in place si
## veda (quella dei dati, se si vede già).
func holding(shot: DuelShot, place: Vector3) -> DuelShot:
	var right: Vector3 = shot.view().x
	var edge: float = shot.depth_of(place) * tan(deg_to_rad(shot.fov) * 0.5) * FRAME_SIDE
	var out: float = -(place - shot.eye()).dot(right) - edge
	if out <= 0.0:
		return shot
	var moved: DuelShot = shot.duplicate() as DuelShot
	moved.look_at -= right * out
	moved.source = shot
	return moved


## Il centro del campo.
func middle() -> Vector3:
	return field_center


## L'angolo della scelta: quello con cui si dispone la radura.
func view_basis() -> Basis:
	return choice_shot.view()


## La coreografia di una mossa (null = l'attacco base). In partita le mosse sono
## copie del file: si guarda anche da quale file vengono.
func act_of(move: TechniqueData) -> DuelMoveData.Act:
	if move == null:
		return DuelMoveData.Act.ASSAULT
	var data: DuelMoveData = move.duel if move.duel != null else move.source_file().duel
	if data != null and data.act == DuelMoveData.Act.BY_ZONE:
		# Lo dice già la sua copia (TechniqueData.fitted_to): chi sta vicino corre.
		return DuelMoveData.Act.ASSAULT if move.effect == TechniqueData.Effect.LEAP_AND_BURN else DuelMoveData.Act.SHOT
	if data != null and data.act != DuelMoveData.Act.BY_GESTURE:
		return data.act
	# Una mossa che scoppia il giro dopo, al lancio, è una cosa messa a terra.
	if data != null and data.delayed:
		return DuelMoveData.Act.PLACE
	var act: DuelMoveData.Act = gesture_acts[move.gesture] if move.gesture < gesture_acts.size() else DuelMoveData.Act.ASSAULT
	return act if act != DuelMoveData.Act.BY_GESTURE else DuelMoveData.Act.ASSAULT


## La versione da duello di una mossa, anche se è la copia che si usa in partita.
static func duel_of(move: TechniqueData) -> DuelMoveData:
	if move == null:
		return null
	return move.duel if move.duel != null else move.source_file().duel


## Il colpo disegnato per il duello, o null se la mossa usa quello della partita.
static func hit_sheet_of(move: TechniqueData) -> VfxSheet:
	var data: DuelMoveData = duel_of(move)
	return data.hit_sheet if data != null else null


## Il disegno di quando colpisce di nuovo da sola, nei turni dopo.
static func again_sheet_of(move: TechniqueData) -> VfxSheet:
	var data: DuelMoveData = duel_of(move)
	return data.again_sheet if data != null and data.again_sheet != null else hit_sheet_of(move)


## Con quanto anticipo sull'impatto parte il disegno di una mossa che ha una rincorsa.
func lead_of(move: TechniqueData) -> float:
	var sheet: VfxSheet = hit_sheet_of(move)
	if sheet == null and move != null:
		sheet = move.vfx_sheet
	return lead_of_sheet(sheet)


func lead_of_sheet(sheet: VfxSheet) -> float:
	return sheet_leads.get(sheet, 0.0) if sheet != null else 0.0


## Una carica: la scia corre insieme al mostro invece di nascere all'impatto.
static func is_dash(move: TechniqueData) -> bool:
	return move != null and (move.effect == TechniqueData.Effect.DASH or move.effect == TechniqueData.Effect.DASH_AND_BURN)


## I tempi di una coreografia (is_base = l'attacco base).
func numbers_of(act: DuelMoveData.Act, is_base: bool = false) -> DuelAct:
	var numbers: DuelAct = assault
	match act:
		DuelMoveData.Act.LEAP:
			numbers = leap
		DuelMoveData.Act.SHOT:
			numbers = shot
		DuelMoveData.Act.SKY:
			numbers = sky
		DuelMoveData.Act.PLACE:
			numbers = place
		DuelMoveData.Act.SUPPORT:
			numbers = support
	if is_base:
		numbers = base_act
	return numbers if numbers != null else DuelAct.new()


## I numeri con cui si gioca davvero: con flow la camera è sempre in movimento e i
## tempi sono i suoi. L'opzione --old-camera rimette la camera di prima, per confronto.
func played() -> DuelStageConfig:
	if flow == null:
		return self
	if not OS.get_cmdline_user_args().has("--old-camera"):
		return flow.applied(self)
	var before: DuelStageConfig = duplicate() as DuelStageConfig
	before.flow = null
	return before


## Quanto dura la scena di un ordine di questo genere.
func order_seconds_of(kind: DuelOrderData.Kind) -> float:
	return maxf(order_times.get(kind, 1.0) as float, order_call)


## Tutte le inquadrature da tenere libere dalle piante (win_shot no: è dentro il campo, e guarda solo il domatore).
func shots() -> Array[DuelShot]:
	return [wide_shot, choice_shot, alarm_shot, confirm_shot, strike_shot, close_shot, crowd_shot, defense_shot, field_shot, impact_shot, squad_shot, roar_shot, fallen_shot, order_shot, victory_shot, defeat_shot]


## Tutte le inquadrature che si vedranno davvero, anche quelle portate
## alle spalle di ognuno: la radura non ci mette piante davanti.
func views() -> Array[DuelShot]:
	var all: Array[DuelShot] = shots()
	for count: int in [2, 3, 4]:
		for place: Vector3 in places(count):
			for side: float in [full_side, full_side * nearest]:
				for shot: DuelShot in [choice_shot, alarm_shot, defense_shot, confirm_shot, fallen_shot]:
					all.append(follow(shot, place, side))
	all.append(follow(defense_shot, tamer_at, tamer_height))
	if flow != null:
		# I modi di riprendere una mossa, sul mostro e sul boss, e il giro attorno al boss.
		for way: int in flow.ways.size():
			for shot: DuelShot in [strike_shot, field_shot, squad_shot]:
				all.append(flow.bent(shot, way, true))
			for count: int in [2, 3, 4]:
				for place: Vector3 in places(count):
					all.append(flow.bent(follow(confirm_shot, place, full_side), way, false))
		all.append(flow.orbited(impact_shot))
	return all
