class_name DuelConfig
extends Resource
## I numeri del duello col boss (docs/PIANO_BOSS.md). I valori veri sono in
## data/config/duel.tres. Sono tutti segnaposto.

## Le famiglie delle mosse nel duello: da qui vengono comportamento e danno.
## STRIKE (Colpo): un colpo forte. FLURRY (Raffica): lo stesso danno in più
## colpi piccoli. LINGER (Resta): colpo al lancio, poi danno all'inizio dei
## turni del boss. CONTROL (Controllo): poco danno e boss frastornato.
## DEFENSE (Difesa): scudo o cura al domatore, nessun colpo. BOOST
## (Potenziamento): la squadra fa più danno, nessun colpo.
enum Family { STRIKE, FLURRY, LINGER, CONTROL, DEFENSE, BOOST }

@export_group("Focus")
## Quanto Focus sta nella barra piena.
@export var focus_max: float = 0.0
## Focus speso per una mossa (l'attacco base è gratis).
@export var move_focus_cost: float = 0.0
## Focus ricaricato all'inizio di ogni turno del giocatore, dal secondo.
@export var focus_per_turn: float = 0.0
## Focus ricaricato da ogni parata riuscita.
@export var focus_per_parry: float = 0.0

## Costo delle mosse con la loro versione da duello, per peso: leggera, media,
## pesante (DuelMoveData.Weight).
@export var weight_costs: PackedFloat32Array = PackedFloat32Array()
## Focus ridato da ogni attacco base.
@export var focus_per_base_attack: float = 0.0
## Giri di riposo di una mossa pesante dopo l'uso.
@export var heavy_rest_rounds: int = 0

@export_group("Danno della squadra")
## Danno di partenza dell'attacco base.
@export var base_attack_damage: float = 0.0
## Danno di partenza di una mossa (famiglia Colpo; nel passo D1 lo sono tutte).
@export var strike_damage: float = 0.0
## Secondi (veri) che dura un'azione della squadra prima che tocchi al prossimo.
@export var action_seconds: float = 0.0

## Moltiplicatore del danno sul boss a terra (l'All-Out usa il suo).
@export var downed_damage_multiplier: float = 1.0
## Il contrattacco (parati tutti i colpi di un attacco): l'attacco base per
## questo numero.
@export var counter_damage_multiplier: float = 1.0
## Focus ricaricato quando il boss va a terra.
@export var focus_per_knockdown: float = 0.0

@export_group("Reazioni")
## Danno dello scoppio di ogni reazione.
@export var reaction_damage: float = 0.0
## Vulnerabile: moltiplicatore del danno che prende il boss.
@export var vulnerable_multiplier: float = 1.0
## Bruciatura: danno all'inizio di ogni turno del boss, e per quanti turni.
@export var burn_damage: float = 0.0
@export var burn_turns: int = 0
## Frastornato: di quante volte crescono il tempo dell'anello e le finestre
## di parata e schivata nel suo prossimo turno.
@export var dazed_multiplier: float = 1.0
## Che effetto lascia ogni reazione (quelle che non ci sono: solo il danno).
@export var reaction_rules: Array[DuelReactionRule] = []
## Le 28 reazioni, ognuna col suo effetto (DuelReactions). Vuoto = i tre effetti qui sopra.
@export var reactions: DuelReactionSet

@export_group("Famiglie delle mosse")
## La famiglia di ogni gesto, nell'ordine di TechniqueData.Gesture (il primo,
## NONE, non conta: per le firme decide l'effetto).
@export var gesture_families: Array[Family] = []
## Per le mosse senza gesto (le firme): la famiglia di ogni effetto,
## nell'ordine di TechniqueData.Effect.
@export var effect_families: Array[Family] = []
## Correzioni a mano per singola mossa.
@export var move_overrides: Array[DuelMoveOverride] = []
## Raffica: quanti colpi se la mossa non lo dice, e il massimo.
@export var flurry_default_hits: int = 1
@export var flurry_max_hits: int = 1
## Resta: danno al lancio, danno all'inizio di ogni turno del boss, per quanti turni.
@export var linger_damage: float = 0.0
@export var linger_tick_damage: float = 0.0
@export var linger_turns: int = 0
## Controllo: danno del colpo (in più il boss resta frastornato).
@export var control_damage: float = 0.0
## Difesa che cura: quota della vita massima del domatore (0.2 = 20%).
@export_range(0.0, 1.0, 0.05) var defense_heal_fraction: float = 0.0
## Potenziamento: moltiplicatore dei colpi della squadra, e per quanti giri
## (quello in corso compreso).
@export var boost_multiplier: float = 1.0
@export var boost_rounds: int = 0

@export_group("Versioni delle mosse")
## Acceso nel gioco (docs/MOSSE_DUELLO.md). Spento = le regole dei passi D2 e
## D3: solo le famiglie, niente contatori delle linee, niente Focus
## dell'attacco base. Lo spengono le prove che misurano quei numeri.
@export var move_versions: bool = true
## Le condizioni aperte a tutti (armatura rotta, corrotto, vulnerabile,
## scoperto, squadra potenziata, boss a terra) si sommano fino a questo bonus
## (1.0 = +100%).
@export var open_bonus_cap: float = 0.0
## Scoperto: danno in più della prossima mossa di un altro mostro.
@export var exposed_bonus: float = 0.0
## Le mosse che saltano da uno stato all'altro: colpi al minimo e al massimo.
@export var chain_min_hits: int = 1
@export var chain_max_hits: int = 1
## Quante cariche può avere il boss.
@export var charged_max: int = 1
## Secondi (veri) fra una cosa e l'altra all'inizio del turno del giocatore
## (scoppi in attesa, colpi che tornano).
@export var event_seconds: float = 0.0
## Quanti colpi al massimo può avere una mossa che ne aggiunge.
@export var hits_max: int = 1
## Quante trappole armate ci possono stare insieme in campo (0 = senza tetto).
@export var traps_max: int = 0

@export_group("Tempi della scena")
## Invio tenuto: quante volte più veloce vanno le scene, e dopo quanti secondi
## che è premuto (così il tocco con cui si sceglie non accelera niente).
@export var hurry_speed: float = 1.0
@export var hurry_hold_seconds: float = 0.0
## Una scena che non finisce: quanto si aspetta oltre la sua durata massima.
@export var scene_grace_seconds: float = 1.0

@export_group("Dalla partita al duello")
## Secondi (veri) dell'annuncio del boss, prima che si apra il duello.
@export var entry_announce_seconds: float = 0.0

@export_group("Domatore")
## Si entra nel duello con almeno questa parte della vita massima (0.5 = metà).
@export_range(0.0, 1.0, 0.05) var entry_min_hp_fraction: float = 0.0

@export_group("Tasto a tempo")
## Parata: riesce se si preme quando al colpo mancano al massimo questi secondi.
@export var parry_window_seconds: float = 0.0
## Schivata: come sopra, ma più larga.
@export var dodge_window_seconds: float = 0.0
## Una pressione in ritardo di così poco vale ancora.
@export var late_grace_seconds: float = 0.0
## Dopo l'esito di un colpo (parato, schivato o preso) le pressioni non
## contano per così tanti secondi: una doppia pressione o una pressione appena
## in ritardo non rovina il colpo dopo.
@export var press_lockout_seconds: float = 0.0
## Un fotogramma non fa mai avanzare l'orologio del duello più di così: se il
## gioco si blocca un attimo, un colpo non arriva senza che lo si sia visto.
@export var max_frame_seconds: float = 0.0

@export_group("Turno del boss")
## Quanti attacchi fa il boss in un turno.
@export var attacks_per_turn: int = 0
## Quanti ne fa quando ha poca vita.
@export var attacks_low_hp: int = 0
## "Poca vita": questa parte della vita massima, o meno.
@export_range(0.0, 1.0, 0.05) var low_hp_fraction: float = 0.0
## Pausa fra un attacco e l'altro, e prima che torni il giocatore (secondi veri).
@export var attack_gap_seconds: float = 0.0

@export_group("Vita dei mostri")
## Vita dei mostri nel duello (passo V9): un attacco del boss su tanti (3 = il
## terzo, il sesto...) va sul mostro che gli ha fatto più danno. 0 = mai.
@export var monster_target_every: int = 0
## Un mostro che a 10:00 era a terra entra nel duello con questa parte della
## sua vita massima.
@export_range(0.0, 1.0, 0.05) var knocked_out_entry_share: float = 0.0
## Per le squadre scritte a mano (prove) che non dicono la vita: la si ricava
## dalle statistiche del mostro e dal suo stadio.
@export var monster_stats: MonsterStatsConfig
## Chi viene rialzato (da una cura che lo può fare, da Ebb Tide o da Soccorri) torna
## con questa parte della sua vita massima.
@export_range(0.0, 1.0, 0.05) var revive_life_share: float = 0.0

@export_group("Interventi")
## La regola propria di ogni boss (BossRuleData). Spento = tutti come Rampasso, senza.
@export var boss_rules: bool = true
## Acceso nel gioco (docs/PIANO_INTERVENTI.md): nel turno del boss un mostro
## interviene con una sua mossa, senza tasti a tempo. Spento = la difesa di
## prima (parate, schivate, contrattacco), che usano solo le prove di allora.
@export var interventions: bool = true
## L'intervento di una mossa che non ne ha uno suo.
@export var default_intervention: DuelIntervention
## Focus ridato da ogni intervento.
@export var focus_per_intervention: float = 0.0
## Fin dove arrivano le riduzioni sommate di un attacco, e dell'attacco speciale.
@export_range(0.0, 1.0, 0.05) var cut_max: float = 0.0
@export_range(0.0, 1.0, 0.05) var special_cut_max: float = 0.0
## "Tiene in piedi" sul domatore: vale questa riduzione.
@export_range(0.0, 1.0, 0.05) var hold_on_tamer_cut: float = 0.0
## Quando un attacco prende tutti, scudi e cure di un intervento vanno a tutti: ognuno ne ha questa parte.
@export_range(0.0, 1.0, 0.05) var spread_help: float = 0.5
## Gli scudi che assorbono si sommano fino a questa parte della vita massima.
@export_range(0.0, 1.0, 0.05) var soak_max_share: float = 0.0
## Rallentato o frastornato: riduzione del primo attacco del turno.
@export_range(0.0, 1.0, 0.05) var slowed_cut: float = 0.0
## Il boss che incalza (Blight): danno in più dei suoi colpi.
@export var rushed_damage_bonus: float = 0.0
## Quanto più forte colpisce i mostri, secondo quanti ne sono entrati nel
## duello: il primo numero con uno, il secondo con due, e così via (oltre
## l'ultimo resta l'ultimo). Tanti mostri si dividono i colpi e hanno più
## interventi, quindi il boss picchia di più (passo N6).
@export var monster_hit_by_squad: PackedFloat32Array = PackedFloat32Array()
## Quanto più forte li colpisce per ogni mostro in piedi che la riserva aveva all'inizio (0.1 =
## un decimo), con 1, 2, 3... in campo: col cambio la squadra ha più vita da spendere, e chi ne
## porta pochi ci guadagna di più (docs/PIANO_CAMBIO_DUELLO.md, C3). Vuoto = non conta.
@export var reserve_hit_by_squad: PackedFloat32Array = PackedFloat32Array()
## Un attacco ogni tanti va sul domatore, gli altri sui mostri (0 = mai).
@export var tamer_target_every: int = 0
## Quanti attacchi in meno fa il boss finché un mostro è a terra (ne resta uno).
@export var attacks_lost_with_ko: int = 0

@export_group("Ordini del domatore")
## Acceso nel gioco (docs/PIANO_ORDINI_DOMATORE.md): nel turno del giocatore il
## domatore dà un ordine per giro.
## Spento = il domatore non agisce e l'All-Out non usa l'ordine, come prima: lo
## spengono le prove di allora.
@export var orders: bool = true
## Quante azioni ha il domatore a round (docs/PIANO_CLASSI.md, sezione 2): far
## agire un mostro o dare un ordine ne costa una, l'All-Out niente. 0 = non si
## contano: agiscono tutti, l'ordine è in più e l'All-Out chiude il turno.
@export var actions_per_round: int = 0
## Quanto si aspetta dopo un ordine prima di tornare a scegliere.
@export var order_pause: float = 0.15
## Gli ordini di tutti, in fila; quello della classe va al secondo posto.
@export var tamer_orders: Array[DuelOrderData] = []
## La classe di una squadra che non la dice.
@export var default_class: ClassData
## Il cambio con la riserva (docs/PIANO_CAMBIO_DUELLO.md). Spento = la riserva resta fuori.
@export var swaps: bool = true
## Le passive dei mostri (docs/PIANO_PASSIVE.md). Spento = nessuna fa effetto.
@export var passives: bool = true
## I frutti dell'attacco base. Spento = chi ne ha mangiati attacca come gli altri.
@export var fruits: bool = true
## Gli incastri fra stati e tipi di mossa (vuoto = spenti).
@export var interlocks: InterlockConfig
## L'ordine gratis di chi ha Angelo custode: scegliere chi protegge.
@export var protect_order: DuelOrderData

@export_group("Guardia")
## Quanto vale l'intervento di chi in questo round ha già agito (docs/PIANO_CLASSI.md,
## sezione 2): danno tolto, danno fatto, cure e scudi. Chi è rimasto fermo aiuta
## a forza piena. 1 = la guardia è spenta.
@export var acted_help_share: float = 1.0

@export_group("Difese che preparano")
## Un colpo dato in difesa fa reazione, come una mossa del turno del giocatore.
@export var help_reacts: bool = false
## Come lascia il boss, per il turno dopo, chi difende essendo rimasto fermo: uno per etichetta
## (Difende, Assiste, Devia, Soccorre; vuoto = niente). Elenco vuoto = spento. Vuole guardia e
## preparazioni accese.
@export var help_openings: Array[DuelOpeningData] = []

@export_group("Preparazioni")
## Chi prepara non chiude (docs/PIANO_CLASSI.md, sezione 2): una mossa che
## chiude prende closing_bonus solo se nel round un altro mostro ha lasciato il
## boss nello stato che vuole. Spento = ogni chiusura guarda le sue condizioni.
@export var preparations: bool = true
## Danno in più di una chiusura aperta da un compagno (0.6 = +60%), a parte dal
## tetto dei bonus aperti.
@export var closing_bonus: float = 0.0

@export_group("Classi")
## Valgono le regole della classe del domatore (docs/PIANO_CLASSI.md, sezione 3;
## i numeri stanno in ClassData). Spento = ogni classe ha solo il suo ordine.
@export var class_rules: bool = true

@export_group("Le dieci statistiche")
## Come nel duello conta ogni statistica (docs/DESIGN.md, "Le dieci statistiche"; i conti
## stanno in DuelStats). Vale solo per i mostri che portano i loro valori: vuoto = duello
## di prima, e contano solo Potenza, vita e difese. "Un punto" è un punto sopra la media.
@export var wide_stats: MonsterStatsConfig
## Affinità: fino a quante volte cresce quello che si lascia, si cura, si protegge.
@export var affinity_max: float = 1.0
## Scudo che annulla un colpo: per ogni +100% di Affinità assorbe anche questa parte
## della vita massima di chi lo riceve.
@export var affinity_shield: float = 0.0
## Velocità d'attacco: ogni quanti punti l'attacco base dà un colpo in più, e quanti
## al massimo; quanto fa e quanto Focus ridà ognuno di quelli in più.
@export var base_hit_points: float = 0.0
@export var base_hits_max: int = 1
@export_range(0.0, 1.0, 0.05) var base_hit_share: float = 0.0
@export var base_hit_focus: float = 0.0
## Quanto recupera per punto la forza dell'aiuto di chi ha già agito, e dove si ferma:
## un po' la perde sempre.
@export var help_per_point: float = 0.0
@export_range(0.0, 1.0, 0.05) var help_share_max: float = 1.0
## Ricarica: sotto il primo valore una mossa pesante riposa un giro in più; dal secondo
## non riposa, ma rifatta il giro dopo vale solo repeat_share.
@export var rest_longer_below: float = 0.0
@export var rest_none_from: float = 0.0
@export_range(0.0, 1.0, 0.05) var repeat_share: float = 1.0
## La seconda volta di una mossa che riparte da sola (Overclock): quanto vale con
## un'Affinità normale. Con tanta Affinità di chi la fa ripartire si avvicina a intera.
@export_range(0.0, 1.0, 0.05) var second_time_share: float = 1.0
## Area: quante tacche in più per punto fa una mossa sulla debolezza o che spinge, e
## quante al massimo in tutto. Poi, che parte della protezione resta per l'attacco dopo.
@export var notch_per_point: float = 0.0
@export var notch_max: float = 1.0
@export var cover_per_point: float = 0.0
@export_range(0.0, 1.0, 0.05) var cover_max: float = 0.0
## Il boss ha tante tacche di Squilibrio in più, perché con l'Area si riempiono prima.
@export var stagger_more: int = 0
## E contro una squadra con le sue statistiche ha tante volte la sua vita, e colpisce i
## mostri tante volte più forte (il primo numero con 1 mostro, poi 2, 3, 4).
@export var stats_boss_life: PackedFloat32Array = PackedFloat32Array()
@export var stats_monster_hit: PackedFloat32Array = PackedFloat32Array()
## Portata: quanto cresce per punto quello che si guadagna dalle aperture (a terra,
## armatura rotta, corrotto, preparato da un compagno), e fino a quante volte. Poi, fino a
## quanto può scendere il danno fatto che il boss gli mette in conto.
@export var reach_per_point: float = 0.0
@export var reach_max: float = 1.0
@export_range(0.0, 1.0, 0.05) var notice_min: float = 1.0
## Velocità di movimento: quanto vale di più per punto la mossa di chi apre il giro, e al
## massimo; che parte toglie il primo attacco del turno contro di lui, e al massimo.
@export var opener_per_point: float = 0.0
@export var opener_max: float = 0.0
@export var graze_per_point: float = 0.0
@export_range(0.0, 1.0, 0.05) var graze_max: float = 0.0

@export_group("Tasto a tempo sul domatore")
## Riesce se si preme quando al colpo mancano al massimo questi secondi.
@export var tamer_window_seconds: float = 0.0
## Ultima salvezza: secondi dell'anello, che si apre quando arriva il colpo mortale.
@export var last_stand_seconds: float = 0.0
## Attacco speciale: ogni quanti turni del boss torna, e quanta parte del
## danno passa se si preme a tempo.
@export var special_every: int = 0
@export_range(0.0, 1.0, 0.05) var special_timed_share: float = 0.0

@export_group("Stati degli elementi a turni")
## Acceso nel gioco. Le prove dei passi D2 e D3 lo spengono per misurare i
## loro numeri senza gli stati (V10): niente stati degli elementi, stordito,
## terrore e provocazione.
@export var element_states: bool = true
## Vita dei mostri (passo V10, tabella di PIANO_BOSS.md, sezione 6): le mosse
## di Colpo, Raffica e Resta lasciano lo stato del loro elemento, che dura fino
## alla fine del giro dopo. Bruciatura: danno all'inizio di ogni turno del boss
## per burn_state_turns turni, per ogni strato (ogni mossa di Fuoco ne aggiunge
## uno e la fa ricominciare).
@export var burn_state_damage: float = 0.0
@export var burn_state_turns: int = 0
@export var burn_state_max_stacks: int = 1
## Indebolito: i colpi del boss fanno questa parte del danno.
@export var weakened_multiplier: float = 1.0
## Confuso: metà dei colpi del suo prossimo attacco (arrotondata per eccesso:
## il primo, il terzo...) colpisce lui, con questo multiplo del danno del colpo.
@export var confused_self_multiplier: float = 1.0
## Carico: il prossimo colpo della squadra fa questa scarica in più.
@export var charged_discharge_damage: float = 0.0
## Ogni scarica dello stesso giro fa tanto in più di quella prima (1 = la seconda il doppio,
## la terza il triplo), fino a discharge_most volte. 0 = tutte uguali.
@export var discharge_growth: float = 0.0
@export var discharge_most: float = 1.0
## Armatura rotta: la squadra gli fa questo multiplo del danno.
@export var armor_broken_multiplier: float = 1.0
## Corrotto: la squadra gli fa questo multiplo del danno, e lui ne fa
## questo multiplo a domatore e mostri.
@export var corrupted_taken_multiplier: float = 1.0
@export var corrupted_dealt_multiplier: float = 1.0


## Quanto più forte colpisce i mostri di una squadra di tanti. Il numero di chi è solo vale se
## è solo in tutto: con qualcuno in riserva è quello di due.
func monster_hit(squad: int, reserve: int = 0) -> float:
	if monster_hit_by_squad.is_empty():
		return 1.0
	if reserve > 0:
		squad = maxi(squad, 2)
	var more: float = 0.0 if reserve_hit_by_squad.is_empty() else reserve_hit_by_squad[clampi(squad, 1, reserve_hit_by_squad.size()) - 1]
	return (1.0 + more * reserve) * monster_hit_by_squad[clampi(squad, 1, monster_hit_by_squad.size()) - 1]


## La famiglia della mossa nel duello: la correzione a mano se c'è, altrimenti
## quella del suo gesto, o del suo effetto per le firme. Fuori tabella: Colpo.
func family_of(move: TechniqueData) -> Family:
	# In partita le mosse sono copie del file: si guarda anche da quale file vengono.
	var file_move: TechniqueData = move.source_file()
	for rule: DuelMoveOverride in move_overrides:
		if rule.move == move or rule.move == file_move:
			return rule.family
	if move.gesture != TechniqueData.Gesture.NONE:
		return gesture_families[move.gesture] if move.gesture >= 0 and move.gesture < gesture_families.size() else Family.STRIKE
	return effect_families[move.effect] if move.effect >= 0 and move.effect < effect_families.size() else Family.STRIKE


## Vero se chi ha già agito aiuta di meno.
func guard_on() -> bool:
	return counts_actions() and acted_help_share < 1.0


## Vero se nel turno del giocatore si contano le azioni.
func counts_actions() -> bool:
	return orders and actions_per_round > 0
