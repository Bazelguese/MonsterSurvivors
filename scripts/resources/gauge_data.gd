class_name GaugeData
extends Resource
## La riserva di un mostro delle linee entrate dopo le prime otto: il calore dello scarabeo,
## gli anelli del barracuda, i sigilli della sfinge, la pressione dello squalo, gli anelli
## di vetro del lombrico, il sorriso del coniglio, i semi del leone. Come si riempie lo dice fill; la
## spendono le mosse (TechniqueData, gruppo "Riserva del mostro"). La tiene SquadGauges.
## Sta nel campo gauge di MonsterData; vuoto = non ne ha una.

## NEAR_BURNING: sale vicino ai nemici che bruciano, chiunque li abbia accesi; lontano scende.
## STANDING: ne arriva uno ogni tanto, finché il mostro sta fermo.
## RIDDLES: la riempie solo chi risponde agli enigmi.
## CLOCK: ne arriva uno ogni tanto, sempre (squalo, leone).
## NEAR_TAMER: come CLOCK, ma ogni seconds_pressed se c'è un nemico entro radius dal domatore (coniglio).
## STEPS: ne arriva uno ogni tanta strada che fa il domatore (steps_each; in sella il doppio): da
## fermi niente (lombrico).
## BUTTS: una ogni hits_each zuccate a segno, e una ogni bumps_each nemici che sbattono contro di
## lui mentre fa da muro (montone).
## SCRAPS: un pezzo ogni falls_each nemici che cadono entro radius da lui, chiunque li batta, ed
## elite_falls per un élite (scorpione).
## PREY: i nemici che tiene negli artigli. Ogni seconds_each ne prende un altro, il più vicino al
## domatore entro radius, e lo tiene hold_seconds (pipistrello).
## BRUSH: una per ogni nemico sfiorato entro radius da lui; lo stesso conta di nuovo dopo
## seconds_each (scoiattolo).
## FRILL: è un collare, aperto (1) o chiuso (0). Si apre da solo con crowd nemici entro radius, per
## hold_seconds, poi per seconds_each non si riapre; le mosse lo aprono con opens_seconds (clamidosauro).
## PRINTS: una impronta per ogni mossa di un compagno, che dopo hold_seconds si secca (elefante).
## FEAR: gradi di paura. Uno se colpiscono il domatore, al più ogni scare_each secondi; elite_scare se
## un élite entro radius sta per attaccare. Dopo hold_seconds tranquilli ne perde uno ogni seconds_each
## (pesce palla).
## ASH: un mucchietto dove cade chi stava bruciando; dopo hold_seconds il vento lo porta via (upupa).
## SCENT: un punto per ogni colpo di un compagno sulla preda, che è un élite entro radius da lui o chi
## ha più vita entro reach. Se la preda resta lontana per hold_seconds ne sceglie un'altra (formica).
## NEST: quanti nemici sta ingannando. Chi gli passa entro radius si ferma a imboccarlo per hold_seconds,
## poi per seconds_each non ci ricasca; più di così solo con una mossa (cuculo).
## SHOAL: il banco, cioè quanti nemici ci sono nel cerchio più fitto attorno al domatore, largo radii
## (stadio per stadio) e lontano al più reach; ne servono crowd. I suoi colpi lì dentro fanno crowd_damage
## in più a nemico, fino a crowd_damage_most (martin pescatore).
## QUILLS: gli aculei piantati in tutto il campo: uno a chi lo tocca (entro radius), al più ogni
## seconds_each per nemico; un colpo base su un élite ne lascia uno ogni hold_seconds. Uno ne tiene
## al più per_enemy, un élite per_elite, e ognuno punge i vicini di weight_damage dell'attacco base (istrice).
## BLINK: la luce, accesa (1) o spenta (0). Cambia da sola ogni seconds_each (lucciola).
## BREATH: i secondi di fiato. Ne spende uno al secondo mentre corre dietro ai nemici; finito, sta fermo
## ad ansimare per hold_seconds e poi l'ha di nuovo tutto. Senza nemici torna rest_speed volte più in
## fretta (ghepardo).
## CALM: un punto ogni seconds_each senza che il domatore venga ferito; ferito, si dimezza (rana).
## TROPHIES: un osso per ogni élite che cade mentre è in campo, marked_worth se era corrotto da Bone to
## Pick; ognuno toglie guard_each ai colpi degli élite su di lui. Non calano mai (gipeto).
## COCOONS: quanti nemici ha chiusi nei bozzoli. Servono threads fili dell'attacco base, e se per
## thread_seconds non ne arrivano altri si staccano; un bozzolo dura hold_seconds, e un élite non si chiude,
## rallenta per elite_seconds. Spinto, va roll volte più lontano (bruco).
## STREAK: incontri vinti di fila. Sceglie per rivale il più grosso entro reach (per un élite il doppio); uno
## vinto ogni volta che cade, elite_worth se era un élite, poi per seconds_each non ne cerca altri. Dopo
## hold_seconds (elite_seconds) ancora in piedi ne perde lost_each; a terra lui, tutti. Ognuno lo fa attaccare
## haste_each più in fretta (grillo).
## BUBBLES: quante bolle ci sono sui nemici. Il suo attacco base ne lascia una, al più per_enemy a testa e
## per_elite su un élite; scoppia dopo hold_seconds, e fa weight_damage dell'attacco base entro radius (canocchia).
## STONES: i sassi sul campo. Ne scava uno ogni seconds_each, e sparisce il più vecchio; calciato va lontano
## reach, e prende chi è entro radius dalla sua strada (casuario).
## DECOY: i morsi che la testa finta può ancora prendere al posto del domatore e di chi gli sta entro radius.
## Uno ricresce ogni seconds_each; un élite ne vale elite_worth; chi morde si fa weight_damage dell'attacco base e
## resta indebolito (diavolo spinoso).
## CHILDREN: i figli ancora sulla coda. L'attacco base ne lancia uno: resta hold_seconds addosso al nemico, lo
## rallenta di weight_slow e punge chi gli sta entro radius (weight_damage dell'attacco base), poi torna rotolando
## (cactus).
## WAKES: le scie di vento in campo, larghe radius; durano hold_seconds e chi c'è dentro è spinto a roll unità al
## secondo; i mostri della squadra lì attaccano haste_each più in fretta. Dove due si incrociano nasce un vortice di
## raggio reach, per seconds_each secondi (calamaro volante).
## WIRES: i fili fra lui e i mostri che hanno usato una mossa, larghi radius; oltre reach si spezzano (rana
## pescatrice).
## FILINGS: la limatura sulle piastre, una per nemico messo a nudo (elite_worth se è un élite): ognuna gli toglie
## guard_each del danno, a terra la perde tutta. Nudo: dopo radii[stadio] leccate, per_elite per un élite; perde le
## resistenze e prende crowd_damage in più (chitone).
## HOLES: i nemici forati adesso. Servono threads punture (elite_worth volte tante per un élite); la mossa di un
## compagno che prende un forato ne esce dietro, lunga reach e larga radius per parte, con weight_damage del suo
## danno. Il foro regge per_enemy mosse, quello di un élite per_elite (vespa).
## PIECES: i pezzi staccati in giro. Uno quando un élite la ferisce o quando paga vita, al più ogni seconds_each;
## stanno a radius dal domatore, attaccano con weight_damage del suo attacco base e dopo hold_seconds rientrano. La
## vita è una sola, divisa in parti uguali (planaria).
## POUCH: quanti stati diversi ha in gola, presi a chi cade entro radius da lei (fregata).
## BELL: i nemici nella campana, larga radii da piena. Si strappa hold_seconds dopo il primo che entra, e chi esce è
## rallentato di weight_slow per slow_seconds, come un élite che la tocca. Se il domatore è oltre reach la rifà.
## Piena, il filo ferisce crowd_damage in più (ragno palombaro).
## TIDE: la marea, che sale (1) o scende (0) e cambia da sola ogni seconds_each. Attorno a lei, larga radii, salendo
## allontana i nemici dal domatore a push_speed e li bagna; scendendo li tira verso di lei a pull_speed. Chi alla fine
## della discesa le sta entro reach è ammucchiato (megattera).
## CASTLE: i piani del castello di sabbia. Ne viene su uno ogni seconds_each finché il domatore resta entro reach; è
## un muro largo radius. Ogni bumps_each nemici che ci sbattono, o il colpo di un élite, ne crolla uno; da ogni
## piano parte una pallina ogni shot_seconds, con weight_damage dell'attacco base (granchio).
## HOPS: i rimbalzi della fila di adesso. Salta su un'altra testa finché ne trova una entro reach, e ognuno fa
## weight_damage in più del primo; quando atterra la sabbia prende chi gli sta entro radius, più radius_each a
## rimbalzo, e riprende fiato per hold_seconds (ratto canguro).
## PEARL: la carica della perla. Uno ogni volta che passa a un mostro diverso; la mossa di chi ce l'ha solleva
## lift_each nemici per carica, per hold_seconds. Il domatore la raccoglie entro radius (serpente delle correnti).
## POLES: i nemici col segno più o meno (geco). Ne tiene al più maximums, per hold_seconds; due opposti entro reach si
## tirano a pull_speed e si scontrano: weight_damage dell'attacco base a tutti e due e a chi è entro radius; due uguali
## entro radius si respingono a push_speed. big_crowd coppie entro together secondi contano come uno scontro grosso.
## MOUTHS: chi è nella presa delle bocche, una per maximums (stella canestro). Chi è preso sta fermo per hold_seconds;
## dopo seconds_each senza mangiare una bocca morde il mostro più vicino; un élite si morde e basta, e ogni bumps_each
## morsi dà il regalo.
enum Fill { NEAR_BURNING, STANDING, RIDDLES, CLOCK, NEAR_TAMER, STEPS, BUTTS, SCRAPS, PREY, BRUSH, FRILL, PRINTS, FEAR, ASH, SCENT, NEST, SHOAL, QUILLS, BLINK, BREATH, CALM, TROPHIES, COCOONS, STREAK, BUBBLES, STONES, DECOY, CHILDREN, WAKES, WIRES, FILINGS, HOLES, PIECES, POUCH, BELL, TIDE, CASTLE, HOPS, PEARL, POLES, MOUTHS }

## Come si chiama ("Calore"), e di che cosa si parla quando ne manca ("anello").
@export var display_name: String = ""
@export var unit: String = ""
## Come si vede sul mostro mentre si gioca (SignView): una luce per punta sopra la testa, o le
## scosse che gli corrono addosso, tante quanto è pieno. PRINTS: un pallino del suo colore per ogni impronta.
enum Shown { NONE, TIPS, SPARKS, PRINTS }
@export var shown_as: Shown = Shown.NONE
@export var fill: Fill = Fill.NEAR_BURNING
## I semi: le mosse di un elemento ne lasciano sui nemici (leone).
@export var seeds: SeedData
## RIDDLES: cosa può chiedere, e ogni quanto.
@export var riddles: RiddleConfig
## Quanta ne sta, stadio per stadio.
@export var maximums: PackedInt32Array = PackedInt32Array([10])
## Secondi di gioco per salire di uno.
@export var seconds_each: float = 1.0
@export var seconds_pressed: float = 0.0
@export var steps_each: float = 0.0
@export var hold_seconds: float = 0.0
## Si comincia col massimo, non da zero (axolotl).
@export var starts_full: bool = false
@export var hits_each: float = 0.0
@export var bumps_each: float = 0.0
@export var falls_each: float = 0.0
@export var elite_falls: float = 0.0
## Quanto danno in più fanno i suoi attacchi, e quanto va più piano, per ognuna che porta. Le
## mosse che la spendono hanno il loro premio al posto di questo.
@export var weight_damage: float = 0.0
@export var weight_slow: float = 0.0
## NEAR_BURNING: quanto vicino deve bruciare qualcuno. NEAR_TAMER: quanto vicino al domatore.
@export var radius: float = 0.0
## Quanto scende al secondo quando non sale (0 = non scende mai).
@export var fade_per_second: float = 0.0
## Quanto è più larga l'area dell'attacco base a riserva piena (1 = il doppio), in proporzione.
@export var base_area_bonus: float = 0.0

## FEAR: quanto cresce il corpo a riserva piena (0.6 = +60%), e i numeri degli spaventi.
@export var swells: float = 0.0
@export var scare_each: float = 1.0
@export var elite_scare: float = 0.0
## SCENT: fin dove può essere la preda, se non è un élite.
@export var reach: float = 0.0

## Come si legge una riserva che c'è o non c'è ("accesa", "spenta"; vuoto = "aperto", "chiuso").
@export var on_text: String = ""
@export var off_text: String = ""
## Si legge solo quanti sono, senza il massimo ("34").
@export var counts_only: bool = false
## NEST: quanto dura l'inganno di un élite, che ci casca solo con Big Mouth.
@export var elite_seconds: float = 0.0
## SHOAL: quanto è largo il banco a ogni stadio, quanto vale un élite, e il danno in più.
@export var radii: PackedFloat32Array = PackedFloat32Array()
@export var elite_worth: int = 1
@export var crowd_damage: float = 0.0
@export var crowd_damage_most: float = 0.0
## QUILLS: quanti aculei tiene un nemico, e quanti un élite.
@export var per_enemy: int = 0
@export var per_elite: int = 0
## Quanta ce n'è all'inizio, se non è né vuota né piena (gipeto).
@export var starts_with: int = 0
## BREATH: quante volte più in fretta torna quando non c'è nessuno.
@export var rest_speed: float = 1.0
## TROPHIES: quanto tolgono l'uno ai colpi degli élite su di lui, e quanti ne vale uno corrotto da lui.
@export var guard_each: float = 0.0
@export var marked_worth: int = 1
## COCOONS: quanti fili servono a ogni stadio, dopo quanto si staccano, e quante volte va lontano chi rotola.
@export var threads: PackedInt32Array = PackedInt32Array()
@export var thread_seconds: float = 0.0
@export var roll: float = 1.0
## STREAK: quante vittorie perde un incontro finito male, e quanto più in fretta attacca per ognuna.
@export var lost_each: int = 0
@export var haste_each: float = 0.0
## BELL: per quanto resta rallentato chi ne esce.
@export var slow_seconds: float = 0.0

## TIDE: quanto spinge salendo, in unità al secondo, e quanti nemici dentro servono perché il giro conti; con
## tanti dentro Turn the Tide conta per l'obiettivo.
@export var push_speed: float = 0.0
@export var pull_speed: float = 0.0
@export var turn_crowd: int = 0
@export var big_crowd: int = 0
## CASTLE: ogni quanto parte la pallina di un piano, e per quanto un castello tirato lontano aspetta il domatore.
@export var shot_seconds: float = 0.0
@export var wait_seconds: float = 0.0
## HOPS: quanto si allarga la sventagliata per ogni rimbalzo, e quanto è lunga una fila che conta per l'obiettivo.
@export var radius_each: float = 0.0
@export var long_row: int = 0
## HOPS: più lontano di così dal domatore non sceglie teste, se non per tornare verso di lui (0 = dovunque).
@export var strays_most: float = 0.0
## PEARL: quanti nemici solleva per ogni carica.
@export var lift_each: int = 0
## POLES: entro quanti secondi le coppie valgono come insieme (big_crowd).
@export var together: float = 0.0
## MOUTHS: i regali delle tre bocche (parte della vita massima, Focus, secondi di ricarica), quanta vita costa un
## morso a un compagno, e quanto corre il corpo del compagno morso.
@export var gift_heal: float = 0.0
@export var gift_focus: float = 0.0
@export var gift_ready: float = 0.0
@export var hunger_bite: float = 0.0

@export_group("Il collare")
@export var crowd: int = 0
## Aperto, il cono dell'attacco base è tante volte più largo, e spinge di tanto.
@export var open_wider: float = 1.0
@export var open_push: float = 0.0
## Quanti nemici davanti servono perché il tempo aperto conti per l'impresa.
@export var facing_count: int = 0

@export_group("Quando è piena parte da solo")
## A riserva piena il mostro avvisa per outburst_wait secondi di gioco, poi carica il nemico più
## grosso con la mossa outburst, che vale outburst_share, e resta lì outburst_stay secondi
## (montone). Vuota = non parte mai da solo.
@export var outburst: TechniqueData
@export var outburst_share: float = 0.5
@export var outburst_wait: float = 3.0
@export var outburst_stay: float = 5.0
## Come si dice, sopra il suo muso: "sbuffa!".
@export var outburst_text: String = ""

@export_group("Con le mosse di un elemento")
## Ogni mossa del mostro di questo elemento la riempie di tanto (squalo: l'Acqua).
@export var feeding_element: TypeData
@export var feeding_gain: float = 0.0
## Ogni sua mossa di questo elemento che ferisce ne spende questa parte, e fa tanto danno in
## più per ognuna che spende (squalo: il Metallo). Le firme hanno il loro prezzo.
@export var spending_element: TypeData
@export var spending_share: float = 0.0
@export var spending_damage: float = 0.0
## Le sue mosse del primo elemento fanno tanto danno in più per ognuna che ha, quelle del
## secondo tanto in meno (coniglio: Corruzione e Natura).
@export var rising_element: TypeData
@export var rising_damage: float = 0.0
@export var falling_element: TypeData
@export var falling_damage: float = 0.0
## Da quante in su la riserva è "alta": conta per l'impresa e per la passiva del coniglio.
@export var high_from: int = 0


func maximum_at(stage: int) -> int:
	return maximums[clampi(stage, 0, maximums.size() - 1)] if not maximums.is_empty() else 0


func radius_at(stage: int) -> float:
	return radii[clampi(stage, 0, radii.size() - 1)] if not radii.is_empty() else radius


## Come si legge questa riserva: "7/10", "34", "accesa".
func told(value: float, maximum: float) -> String:
	if on_text != "":
		return on_text if value > 0.5 else off_text
	if counts_only:
		return "%d" % floori(value + 0.001)
	return text(value, maximum)


## Quanto ce n'è, da leggere: "7/10".
static func text(value: float, maximum: float) -> String:
	if maximum <= 1.0:  # una cosa che c'è o non c'è: il collare
		return "aperto" if value > 0.5 else "chiuso"
	return "%d/%d" % [floori(value + 0.001), roundi(maximum)]
