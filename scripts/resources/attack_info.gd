class_name AttackInfo
extends RefCounted
## Tutto quello che serve a sapere di un colpo per applicarlo ai nemici.
## Lo preparano il combattimento e la squadra e lo riceve l'orda insieme
## all'area colpita (o il colpo che vola, con hit_first_enemy).

## Autore del colpo (source): lo slot del mostro (0, 1, 2) oppure uno di questi.
## Nessuno: colpi senza autore (scene di prova, effetti dei sistemi).
const SOURCE_NONE: int = -1
## Tutta la squadra: l'All-Out (l'esperienza si divide fra i mostri).
const SOURCE_SQUAD: int = -2

## Danno prima di debolezze e altri moltiplicatori.
var damage: float = 0.0
## Tipo del colpo: decide chi è debole.
var attack_type: TypeData
## Se può mandare a terra chi è debole. Vero per le tecniche, falso per gli
## attacchi base.
var can_knock_down: bool = false
## Moltiplicatore del danno sui nemici già a terra (Eruzione: 2).
var downed_multiplier: float = 1.0
## Di quante unità respinge i nemici colpiti, lontano dall'origine dell'area
## (0 = non respinge).
var knockback: float = 0.0
## Per una linea: la spinta va di lato, via dalla linea, invece che lontano
## dal suo inizio (lo scatto di Battering Ram spinge da parte chi incontra).
var knockback_sideways: bool = false
## La spinta tira verso l'inizio dell'area invece di spingere via (la punta
## di Whiplash che tira verso il mostro, passo M20).
## Chi è preso viene tirato verso questo punto, fin quasi lì (Risucchio; INF = no).
var tugs_to: Vector2 = Vector2.INF
## Swallow Whole: quanta vita ridà a domatore e mostri quando arriva (parte del massimo).
var squad_heal: float = 0.0
var knockback_inward: bool = false
## Chi prende lo stato da questo colpo, se cade mentre ce l'ha, lo passa al
## nemico più vicino entro tante unità (Stuzzica; 0 = no).
var pass_radius: float = 0.0
## Rallenta i nemici colpiti: quota di velocità tolta (0.3 = il 30%) e durata
## in secondi di gioco (0 = non rallenta).
var slow_fraction: float = 0.0
var slow_seconds: float = 0.0
## Per quanti secondi di gioco stordisce i nemici colpiti (0 = non stordisce).
var stun_seconds: float = 0.0
## Se può far scattare le reazioni sui nemici segnati da un altro elemento.
## Vero solo per il colpo di lancio di una tecnica: non per gli attacchi base
## né per il danno che una tecnica continua a fare dopo.
var can_react: bool = false
## Lo scoppio in fondo a una linea: per i colpi legati è un pezzo del lancio,
## come lo conta l'anteprima (HordeLinks).
var ends_line: bool = false
## All-Out dello Stratega: se non è vuoto, ogni nemico è colpito con
## l'elemento di questo elenco a cui è debole (se ce n'è uno).
var weakness_pool: Array[TypeData] = []
## All-Out del Cacciatore: i nemici a terra con meno di questa quota di HP
## vengono eliminati subito (0 = no).
var execute_downed_below: float = 0.0
## Stati che restano addosso al nemico colpito, anche fuori dall'area. Li
## mette TechniqueData.fill_states (lo stato dell'elemento della mossa) o una
## passiva. Bruciatura: danno al secondo e per quanti secondi di gioco
## (0 = niente; INF = per sempre, finché il nemico muore).
var burn_damage_per_second: float = 0.0
var burn_seconds: float = 0.0
## Se il colpo fa crescere la bruciatura di chi brucia già: vero solo per il
## colpo di lancio di una tecnica di Fuoco (non le copie per gli scatti delle
## aree a terra).
var burn_grows: bool = false
## Di quanti passi cresce (alterazione Stato più forte di Flare: 2).
var burn_growth_steps: int = 1
## Fan the Flames: cresce e basta, chi non brucia non prende niente.
var only_grows_burn: bool = false
## Lava Flow: a chi brucia già restano almeno tanti secondi (0 = niente).
var burn_hold_seconds: float = 0.0
## Flare: il Focus che torna se prende chi brucia (null = niente). È lo stesso
## oggetto in tutti i pezzi del lancio, così torna una volta sola.
var focus_back: FocusBack
## Ball Lightning: quante scariche tiene il carico. Forked Lightning: i salti gratis.
var charge_count: int = 1
var free_jumps: int = 0
## Bayonet Charge: si ferma sul primo élite, che prende tante volte il danno (0 = no).
var skewer: float = 0.0
## Contagion: a che forza passano ai vicini gli stati del primo nemico (0 = no).
var passes_states: float = 0.0
## Rend: riapre le ferite, o fa ripartire gli stati. Evil Eye: li allunga, fino a un massimo.
var reopens_seconds: float = 0.0
var renews_states: bool = false
var stretches_states: float = 0.0
var stretch_max: float = 0.0
## Eye Beam: chi resiste prende il danno pieno.
var ignores_resistance: bool = false
## Latch On: chi colpisce resta attaccato a chi prende.
var latches: bool = false
## Chi stordisce diventa di pietra (Gatekeeper).
var petrifies: bool = false
## Lo scatto di un'area che resta: ogni quanti secondi arriva (0 = non è un'area).
var tick_seconds: float = 0.0
## Wither: la parte di vita massima, tante volte più grande sui corrotti.
var life_share_corrupted: float = 1.0
## Flame Lance: più danno per ogni nemico già attraversato, fino a un massimo.
var pierce_growth: float = 0.0
var pierce_growth_max: float = 0.0
## Per quanti secondi di gioco il nemico colpito resta terrorizzato: scappa e
## non attacca (0 = no).
var terror_seconds: float = 0.0
## Sbilanciato: per quanti secondi di gioco il prossimo colpo di tecnica lo
## manda a terra anche senza debolezza (0 = no).
var unbalance_seconds: float = 0.0
## Indebolito: quota di danno in meno al domatore (0.3 = -30%) e per quanti
## secondi di gioco (0 = no).
var weaken_fraction: float = 0.0
var weaken_seconds: float = 0.0
## Confuso: per quanti secondi di gioco colpisce chi ha vicino (0 = no).
var confuse_seconds: float = 0.0
## Carico: per quanti secondi di gioco il prossimo colpo fa scattare la
## scarica attorno a lui (0 = no).
var charge_seconds: float = 0.0
## Corrotto: per quanti secondi di gioco prende più danno dalla squadra e ne fa
## di più al domatore (0 = no).
var corrupt_seconds: float = 0.0
## Moltiplicatore del danno sui nemici corrotti (passiva Fame del tasso).
## 1 = nessuno.
var corrupted_multiplier: float = 1.0
## Moltiplicatore del danno sui nemici che hanno già lo stato dell'elemento
## del colpo (TypeData.element_state; Chomp: 2). 1 = nessuno.
var state_multiplier: float = 1.0
## Moltiplicatore del danno sugli élite (Colpo al cuore: 2, dalla
## tecnica). 1 = come sui comuni.
var elite_multiplier: float = 1.0
## Più danno a un élite che sta caricando un attacco, e se glielo ferma, col costo per chi lo dà
## in parte della sua vita (Head-On).
var charging_multiplier: float = 1.0
var stops_attack: bool = false
var self_harm: float = 0.0
## Se lascia il segno del suo elemento. Un colpo senza danno e senza segno
## (L'occhio si apre) porta solo gli stati: niente numero del danno.
var leaves_mark: bool = true
## Armatura rotta, lo stato del Metallo: per armor_break_seconds secondi di
## gioco il nemico colpito prende +armor_break_bonus di danno da tutto (Can
## Opener, Bear Trap, reazione Ruggine). 0 = no.
var armor_break_bonus: float = 0.0
var armor_break_seconds: float = 0.0
## La punta di una linea (Whiplash): i nemici più lontani di tip_start da
## tip_origin (l'inizio della linea) prendono tip_multiplier volte il danno.
## 1 = nessuna punta.
var tip_multiplier: float = 1.0
var tip_origin: Vector2 = Vector2.ZERO
var tip_start: float = 0.0
## Colpisce un nemico solo: il più vicino al centro del cerchio (tagliola,
## primo colpo del lampo a catena); per un cono o una linea il più vicino
## all'inizio, dentro l'area (Chomp).
var single_target: bool = false
## Con single_target (passo M20, alterazioni del colpo singolo forte e di
## Chomp): second_target > 0 prende anche il secondo nemico più vicino dentro
## l'area, con second_target volte il danno; strongest_state sceglie, invece
## del più vicino, chi ha più forte lo stato dell'elemento del colpo (a
## parità il più vicino).
var second_target: float = 0.0
var strongest_state: bool = false
## Per quanti secondi di gioco il nemico colpito resta inchiodato (tagliola):
## non si muove e niente lo sposta, né la folla né le spinte. 0 = no.
var pin_seconds: float = 0.0
## All'amo (l'esca della tartaruga, passo M15): per quanti secondi di gioco il
## nemico preso resta all'amo (Bear Trap; 0 = no), e quante volte il danno su
## chi era già all'amo prima del colpo (Clamp Down, Bear Trap; 1 = nessuno).
var hook_seconds: float = 0.0
var hooked_multiplier: float = 1.0
## Il colpo è una puntura dei rovi del suo autore (la scia della lumaca, il
## Campo di rovi, i rovi del Frond Fan, i cerchi di Semi): l'orda si ricorda
## chi ha punto il nemico e quando (Radici profonde).
var thorns: bool = false
## Terra fertile: i rovi hanno preso l'elemento di chi li ha colpiti, e chi ci cammina ne
## prende il segno.
var sown: bool = false
## Lampo a catena: dopo il colpo salta chain_jumps volte sul nemico più vicino
## non ancora colpito, entro chain_range, con lo stesso colpo.
var chain_jumps: int = 0
var chain_range: float = 0.0
## Finiti i nemici la catena torna indietro: dalla seconda volta fa tanta parte del danno (0 = si ferma).
var chain_return_share: float = 0.0
## Anche chi prende la catena può reagire (Grilletto facile), e se una reazione c'è stata.
var chain_reacts: bool = false
var reacted: bool = false
## Rincaro: chi ha già uno stato prende anche questi.
var raises: AttackInfo
## Porta in giro: gli stati di chi è spinto passano a chi sta dietro, per tanta parte del tempo.
var carries_states: float = 0.0
## Anche se non fa reagire, conta fra i nemici colpiti dalla tecnica (segnale
## enemies_struck dell'orda): i fulmini di Stormcatcher dopo il primo, perché
## ognuno carica la batteria. Anche un attacco base (senza tecnica) può
## chiederlo: la stoccata del furetto, che a segno accende l'ardore. E i
## colpi che volano (hit_first_enemy): gli aghi del colibrì, per il battito.
## Le copie di with_damage non lo ereditano.
var counts_struck: bool = false
## L'Affinità di chi colpisce (1 = la media): decide quanto sono forti il carico
## e il corrotto che lascia, e le reazioni col suo segno.
var affinity: float = 1.0
## Chi ha dato il colpo: serve a dare l'esperienza al mostro che dà il colpo
## finale (vedi le costanti SOURCE_ in cima). Le aree a terra e il danno nel
## tempo lo ereditano.
var source: int = SOURCE_NONE
## Più danno (strong_bonus = +80%: 0.8) a chi è già messo male in un certo modo;
## con strong_spends quello che lo indeboliva finisce col colpo.
var strong_against: TechniqueData.Strong = TechniqueData.Strong.NONE
var strong_bonus: float = 0.0
var strong_spends: bool = false
## Chi brucia prende subito tante volte il fuoco che gli restava, e si spegne (Powder
## Keg). Solo il colpo: le aree che lascia non lo copiano.
var eats_burn: float = 0.0
## Heatseeker: chi brucia si spegne, e si conta (Horde.burns_drunk).
var drinks_burn: bool = false
## Goloso: toglie uno stato a chi prende (Horde.state_eaten).
var eats_state: bool = false
## Fire Lily: la bruciatura che mette è già cresciuta di tanti passi.
var burn_head_start: int = 0
## La vita che torna colpendo chi è già a terra (Feast; null = no).
var fallen_feed: FallenFeed
## Quello che raccoglie da chi colpisce (Stampede, Taproot, Bloodletting; null = no).
var reap: Reap
## Le regole in più della mossa (TechniqueData.twists); solo sul colpo di lancio.
var twist: Twist
## Souvenir: fra questi elementi il colpo prende quello a cui il bersaglio è più debole.
var souvenirs: Array[TypeData] = []
## La seta del bruco che porta (null = niente), e quanti fili ci vogliono per un bozzolo.
var silk: GaugeData
var silk_needs: int = 0
## Quante bolle lascia su chi prende (HordeBubbles), quanto è largo un sasso calciato (HordeStones).
var bubbles: int = 0
var stone_radius: float = 0.0
## Le scaglie che gratta via a chi prende (chitone), e quanti ne prende al più, i più vicini (0 = tutti).
var scrapes: int = 0
## Il segno che lascia la manata del geco: 1 più, -1 meno (0 = niente).
var pole: int = 0
var most_struck: int = 0
## La puntura della vespa: quante ne lascia. Quello che esce da un foro (null = non viene da un foro), e il nemico che
## non prende, perché ci è passato in mezzo (il suo numero, 0 = nessuno).
var pricks: int = 0
var through: Through
var skips: int = 0
## Il presagio (falena): quanti ne lascia, o se li fa avverare (null = niente).
var omen: Omen
## Flash Flood: la pozza da cui viene (0 = non è una pozza), e quante volte può rimettere
## il segno a testa.
var pool: int = 0
var pool_uses: int = 0
## Lascia lo stato una volta sola a testa: chi ha già preso questo numero non lo riprende
## (Live Wire; 0 = ogni volta).
var state_once: int = 0
## Quante reazioni fa scattare il segno che lascia (dalla seconda valgono metà).
var mark_uses: int = 1
## Bagna ognuno una volta sola: chi ha già preso il segno da questa pioggia
## (stesso numero) non lo riprende. 0 = ogni volta.
var mark_once: int = 0
## La spinta li porta tutti nello stesso punto, a knockback dall'inizio del cono.
var gathers: bool = false
## Più danno a chi sta entro center_reach dal centro del colpo (Boulder Toss).
var center_reach: float = 0.0
var center_bonus: float = 0.0
## Quante cadute vale lo sbilanciato che lascia.
var unbalance_falls: int = 1
## Chi è a terra ci resta almeno tanti secondi (Sinkhole; una volta per caduta).
var hold_down: float = 0.0
## Il colpo resta conficcato e scoppia quando il nemico cade (Crystal Shower).
var lodge_damage: float = 0.0
var lodge_max: int = 0
var lodge_seconds: float = 0.0
## Ferisce solo chi si è mosso: damage è il danno per ogni unità di strada (Bramble Patch).
var hurts_walkers: bool = false
## Il vento di Headwind: chi ci cammina contro rallenta di tanto, e solo lui si ferisce.
var wind_slow: float = 0.0
## +crowd_growth di danno per ogni altro nemico preso insieme (Dust Devil).
var crowd_growth: float = 0.0
var crowd_growth_max: float = 0.0
## Quanti nemici vale un élite, in quel conto (Deep Dive).
var crowd_elite: int = 1
## Colpisce due volte chi ha almeno tanti stati diversi (Wind Shear).
var twice_states: int = 0
## Che lancio è: tutti i pezzi di una mossa hanno lo stesso numero (0 = un attacco base).
var launch: int = 0
## Sull'incudine: manda a terra chi è all'amo, inchiodato o stordito.
var topples_held: bool = false
## Un colpo a testa, solo su chi dice lei (SCATTER; null = tutti quelli nell'area).
var picks: HordePicks
## La tecnica del colpo (quella in campo della squadra); vuota per gli
## attacchi base e l'All-Out. Serve alle imprese (passo 25).
var technique: TechniqueData
## Variante dell'animazione del colpo (vedi TechniqueData.Vfx): non cambia il gioco.
var vfx: TechniqueData.Vfx = TechniqueData.Vfx.AUTO
## Un effetto preciso al posto di quello scelto dalla forma (deve stare nella
## libreria di AttackEffects). Vuoto = decide vfx.
var vfx_sheet: VfxSheet
## Passo M22: un cerchio col buco (l'anello che si allarga di Ground Pound
## con la Forma del salto): i nemici già dentro il buco, cioè col bordo più
## vicino al centro di inner_radius, non sono presi (li ha presi un pezzo
## dell'anello di prima). 0 = cerchio pieno. Le copie non lo ereditano.
var inner_radius: float = 0.0
## Passo M26. Headwind con la sua Forma: chi è preso da un cono o da una
## linea è spinto di lato verso l'asse (da a verso b), fino all'asse.
var knockback_to_axis: bool = false
## Forked Lightning: la catena si divide in due al primo salto
## (chain_split), i salti vanno al più lontano entro la portata (chain_farthest).
var chain_split: bool = false
var chain_farthest: bool = false
## Thunderhead con la sua Forma: il colpo cerca un nemico carico dentro il
## cerchio (a, raggio) vicino al punto b; colpisce il cerchio di seek_radius
## attorno a lui (o, senza carichi, attorno a b) e l'orda dice dove con
## seek_landed. 0 = colpo normale.
var seek_radius: float = 0.0
## Passo M28 (Corruzione). Wither: il colpo toglie in più max_hp_share della
## vita massima del nemico (elite_max_hp_share sugli élite). Le copie non lo
## ereditano (il secondo nemico della Forma lo riceve a parte, dall'orda).
var max_hp_share: float = 0.0
var elite_max_hp_share: float = 0.0
## Il prezzo di Blight e lo Scambio di Grave Burst: chi è preso (e resta vivo)
## corre haste_fraction più in fretta (0.3 = +30%) per haste_seconds secondi
## di gioco. Le aree a terra lo ereditano (lo rinnovano a ogni scatto).
var haste_fraction: float = 0.0
var haste_seconds: float = 0.0
## Contagion col suo Finale: a ogni salto della catena il nemico da cui parte
## prende chain_source_hit volte il danno (0 = niente).
var chain_source_hit: float = 0.0
## Passo M27, Coup de Grâce: se dopo il colpo il nemico ha meno di questa
## quota della vita massima, è finito subito (0 = no); sugli élite vale
## execute_elite_below. weakest_target (la sua Forma): con single_target
## prende, dentro l'area, il nemico con meno vita invece del più vicino.
var execute_below: float = 0.0
var execute_elite_below: float = 0.0
var weakest_target: bool = false
## I modi in cui un frutto ferma chi tocca, ognuno un colpo di soli stati: ne vale uno per volta, e
## non sempre (HordeFruits). Le copie lo ereditano.
var grips: Array[AttackInfo] = []
## Il colpo di un frutto: chi ha già toccato, e se è del gruppo dei colpi che volano (null = un
## colpo di sempre). Le copie di with_damage non lo ereditano.
var trace: Trace


## Quello che un colpo dei frutti si ricorda di chi ha toccato. L'orda ci scrive i numeri dei
## nemici presi (ognuno ne ha uno suo per tutta la vita) e risponde con fruit_struck.
class Trace:
	var touched: Dictionary[int, bool] = {}
	## Prende un nemico solo per volta: il più vicino.
	var single: bool = false
	## Ha già detto che è andato a segno (ardore, battito: una volta per colpo).
	var counted: bool = false
	## Si è già diviso.
	var split: bool = false
	## Con Chiusura corre lungo i fili (un chiodo a terra no).
	var runs: bool = true
	## Verso dove va, in radianti; outward = spinge via dal punto da cui viene (un'onda, dei rovi).
	var heading: float = 0.0
	var outward: bool = false
	## Quanta strada fa fare a chi tocca, e quanto fa chi vola via a chi urta (in parti del colpo).
	var shove: float = 0.0
	var shove_share: float = 0.0
	## Il danno che avanza: quante volte passa, e per quanto si moltiplica la prima.
	var spills: int = 0
	var spill_share: float = 1.0
	## Pianta un seme in chi tocca; ci resta attaccato (danno di un morso, vita che torna e quanta al più
	## al secondo), al più su bites_left nemici.
	var seeds: bool = false
	var bite_share: float = 0.0
	var leech_share: float = 0.0
	var leech_most: float = 0.0
	var bites_left: int = 0
	## Un raggio fa tutto questo solo ogni tanto: adesso no.
	var quiet: bool = false
	## L'elemento che gli dà il colore, quando un frutto gli fa lasciare uno stato (vuoto = il suo).
	var tint: TypeData
	## Da chi viene: FruitShots.Volley e, se vola, FruitShots.Shot.
	var volley: RefCounted
	var flight: RefCounted


## Quanto Focus torna da un lancio, e quanto ne è già tornato.
class FocusBack:
	var amount: float = 0.0
	## Lo stato (bit dell'orda) che deve avere chi è colpito.
	var status: int = 0
	## Quante volte tanto se ha finito chi bruciava.
	var kill_factor: float = 1.0
	var given: float = 0.0

	## Quello che manca, segnandolo come dato.
	func take(killed: bool) -> float:
		var due: float = maxf(amount * (kill_factor if killed else 1.0) - given, 0.0)
		given += due
		return due


## La vita che torna a ogni nemico a terra colpito, con un massimo per lancio: la
## stessa copia per tutti i pezzi del lancio, fili compresi.
class FallenFeed:
	var each: float = 0.0
	var most: float = 0.0
	var both: bool = false
	var given: float = 0.0

	## Quanta ne torna per count nemici, segnandola come data.
	func take(count: int) -> float:
		var due: float = clampf(each * count, 0.0, maxf(most - given, 0.0))
		given += due
		return due


## Quello che una mossa raccoglie da chi colpisce: la stessa copia per tutti i pezzi del
## lancio, fili compresi, così il massimo vale per tutto il lancio.
class Reap:
	var technique: TechniqueData
	var kind: TechniqueData.Reap = TechniqueData.Reap.NONE
	var gift: TechniqueData.ReapGift = TechniqueData.ReapGift.HASTE_ALL
	var each: float = 0.0
	var most: float = 0.0
	var seconds: float = 0.0
	## Dove sono le cose della squadra al lancio: [forma, a, b, misura].
	var zones: Array[Array] = []
	var given: float = 0.0
	## Dov'erano quelli presi (schegge), e quanti di loro hanno già dato.
	var spots: PackedVector2Array = PackedVector2Array()
	var used: int = 0

	func hastes() -> bool:
		return gift == TechniqueData.ReapGift.HASTE_ALL or gift == TechniqueData.ReapGift.HASTE_MONSTERS

	## Quanto vale prenderne altri count, segnandolo come dato.
	func take(count: int) -> float:
		var due: float = clampf(each * count, 0.0, maxf(most - given, 0.0))
		given += due
		return due


## Il colpo che esce da un foro (HordeHoles): di chi è il foro, e quanti ne può aprire (A catena; null = nessuno).
class Through:
	var owner: int = -1
	var opens: Openings


## Quanti fori può ancora aprire quello che esce da un foro: uno solo per tutto il lancio.
class Openings:
	var left: int = 0


## Il presagio della falena (HordeOmens): quanti ne lascia su chi prende, fino a quanti (di
## più su un élite), o se fa avverare quelli che ci sono.
class Omen:
	var count: int = 0
	var most: int = 0
	var elite_most: int = 0
	var fulfils: bool = false


## Le regole in più del colpo di una mossa, e quello che è successo: la stessa copia per
## tutti i pezzi del lancio.
class Twist:
	var technique: TechniqueData
	## Da dove è partita la mossa.
	var origin: Vector2 = Vector2.ZERO
	## Chomp: lo stato che il mostro si mangia (solo stati).
	var state: AttackInfo
	## Boulder Toss: nel mezzo c'era uno sbilanciato.
	var rolls: bool = false


func _init(p_damage: float = 0.0, p_attack_type: TypeData = null, p_can_knock_down: bool = false) -> void:
	damage = p_damage
	attack_type = p_attack_type
	can_knock_down = p_can_knock_down


## Nessuno si ferma del tutto: rallentato e indebolito prestati arrivano al più fin qui.
const LENT_MOST: float = 0.8


## Il colpo lascia anche lo stato di element (Lama rovente, i frutti), forte come l'Affinità di chi
## colpisce; se lo lasciava già di suo vale il più forte, e il rallentato si somma. power: quante volte
## più forte, o più lungo se lo stato ha solo una durata; by_time: quanto la allunga l'Affinità.
func lend_state(element: TypeData, by_affinity: float, power: float = 1.0, by_time: float = 1.0) -> void:
	var longer: float = element.state_seconds * power
	match element.element_state:
		TypeData.ElementState.BURN:
			burn_damage_per_second = maxf(burn_damage_per_second, element.state_amount * by_affinity * power)
			burn_seconds = maxf(burn_seconds, element.state_seconds)
		TypeData.ElementState.SLOW:
			slow_fraction = minf(slow_fraction + MonsterStatsConfig.stronger_share(element.state_amount * power, by_affinity), LENT_MOST)
			slow_seconds = maxf(slow_seconds, element.state_seconds)
		TypeData.ElementState.UNBALANCED:
			unbalance_seconds = maxf(unbalance_seconds, longer * by_time)
		TypeData.ElementState.WEAKENED:
			weaken_fraction = minf(maxf(weaken_fraction, MonsterStatsConfig.stronger_share(element.state_amount * power, by_affinity)), LENT_MOST)
			weaken_seconds = maxf(weaken_seconds, element.state_seconds)
		TypeData.ElementState.CONFUSED:
			_new_grip().confuse_seconds = longer * by_time
		TypeData.ElementState.CHARGED:
			charge_seconds = maxf(charge_seconds, longer)
		TypeData.ElementState.ARMOR_BROKEN:
			armor_break_bonus = maxf(armor_break_bonus, element.state_amount * by_affinity * power)
			armor_break_seconds = maxf(armor_break_seconds, element.state_seconds)
		TypeData.ElementState.CORRUPTED:
			corrupt_seconds = maxf(corrupt_seconds, longer)


## Il colpo di un frutto ferma chi tocca.
func lend_hold(hold: FruitData.Hold, seconds: float) -> void:
	var grip: AttackInfo = _new_grip()
	match hold:
		FruitData.Hold.TERROR:
			grip.terror_seconds = seconds
		FruitData.Hold.STUN:
			grip.stun_seconds = seconds
		FruitData.Hold.PIN:
			grip.pin_seconds = seconds


func _new_grip() -> AttackInfo:
	var grip: AttackInfo = AttackInfo.new(0.0, attack_type, false)
	grip.leaves_mark = false
	grip.source = source
	grips = grips + ([grip] as Array[AttackInfo])  # un elenco nuovo: quello di prima può essere di altri colpi
	return grip


## Un colpo nato da questo per via di un frutto: agli élite fa meno, una volta sola (la copia di una
## copia vale come lei).
func as_copy(new_damage: float, elite_share: float) -> AttackInfo:
	var copy: AttackInfo = with_damage(new_damage)
	if elite_multiplier >= 1.0:
		copy.elite_multiplier *= elite_share
	# I presagi, e il colpire uno solo, sono dell'attacco vero.
	copy.omen = null
	copy.single_target = false
	if tugs_to.is_finite():
		# E così il risucchio.
		copy.knockback = 0.0
		copy.tugs_to = Vector2.INF
	copy.drop_own()
	return copy


## Toglie quello che un mostro mette di suo nell'attacco base: il presagio, il filo, la bolla, la
## raschiata, la puntura, il polo… Lo porta solo il colpo vero, una volta per attacco.
func drop_own() -> void:
	omen = null
	raises = null
	silk = null
	can_react = false
	chain_reacts = false
	bubbles = 0
	scrapes = 0
	pricks = 0
	pole = 0


## Riprende dal colpo waiting, che non ha ancora toccato nessuno, quello che avrebbe lasciato.
func take_own(waiting: AttackInfo) -> void:
	omen = waiting.omen if omen == null else omen
	raises = waiting.raises if raises == null else raises
	silk = waiting.silk if silk == null else silk
	can_react = can_react or waiting.can_react
	bubbles = maxi(bubbles, waiting.bubbles)
	scrapes = maxi(scrapes, waiting.scrapes)
	pricks = maxi(pricks, waiting.pricks)
	pole = waiting.pole if pole == 0 else pole


## Trapianto: il colpo lascia anche il corrotto di element.
func lend_corruption(element: TypeData) -> void:
	corrupt_seconds = maxf(corrupt_seconds, element.state_seconds)


## Il presagio che lascia chi ha questa meccanica (null se non ce l'ha).
static func omens_of(data: MonsterData, count: int) -> Omen:
	if data == null or data.omen_max <= 0:
		return null
	var omen: Omen = Omen.new()
	omen.count = count
	omen.most = data.omen_max
	omen.elite_most = data.omen_elite_max
	return omen


## Una copia con un altro danno: serve agli effetti che colpiscono a scatti.
## Se lascia lo stato del suo elemento.
func carries_state() -> bool:
	match attack_type.element_state if attack_type != null else TypeData.ElementState.NONE:
		TypeData.ElementState.BURN:
			return burn_seconds > 0.0
		TypeData.ElementState.SLOW:
			return slow_seconds > 0.0
		TypeData.ElementState.UNBALANCED:
			return unbalance_seconds > 0.0
		TypeData.ElementState.WEAKENED:
			return weaken_seconds > 0.0
		TypeData.ElementState.CONFUSED:
			return confuse_seconds > 0.0
		TypeData.ElementState.CHARGED:
			return charge_seconds > 0.0
		TypeData.ElementState.ARMOR_BROKEN:
			return armor_break_seconds > 0.0
		TypeData.ElementState.CORRUPTED:
			return corrupt_seconds > 0.0
	return false


func with_damage(new_damage: float) -> AttackInfo:
	var copy: AttackInfo = AttackInfo.new(new_damage, attack_type, can_knock_down)
	copy.downed_multiplier = downed_multiplier
	copy.knockback = knockback
	copy.knockback_sideways = knockback_sideways
	copy.knockback_inward = knockback_inward
	copy.tugs_to = tugs_to
	copy.pass_radius = pass_radius
	copy.slow_fraction = slow_fraction
	copy.slow_seconds = slow_seconds
	copy.stun_seconds = stun_seconds
	copy.burn_damage_per_second = burn_damage_per_second
	copy.burn_seconds = burn_seconds
	copy.burn_hold_seconds = burn_hold_seconds
	copy.charge_count = charge_count
	copy.only_grows_burn = only_grows_burn
	copy.terror_seconds = terror_seconds
	copy.unbalance_seconds = unbalance_seconds
	copy.weaken_fraction = weaken_fraction
	copy.weaken_seconds = weaken_seconds
	copy.confuse_seconds = confuse_seconds
	copy.charge_seconds = charge_seconds
	copy.corrupt_seconds = corrupt_seconds
	copy.corrupted_multiplier = corrupted_multiplier
	copy.state_multiplier = state_multiplier
	copy.elite_multiplier = elite_multiplier
	copy.charging_multiplier = charging_multiplier
	copy.stops_attack = stops_attack
	copy.self_harm = self_harm
	copy.armor_break_bonus = armor_break_bonus
	copy.armor_break_seconds = armor_break_seconds
	copy.tip_multiplier = tip_multiplier
	copy.tip_origin = tip_origin
	copy.tip_start = tip_start
	copy.leaves_mark = leaves_mark
	copy.single_target = single_target
	copy.scrapes = scrapes
	copy.pole = pole
	copy.most_struck = most_struck
	copy.pricks = pricks
	copy.through = through
	copy.skips = skips
	copy.second_target = second_target
	copy.strongest_state = strongest_state
	copy.chain_jumps = chain_jumps
	copy.chain_return_share = chain_return_share
	copy.chain_range = chain_range
	copy.pin_seconds = pin_seconds
	copy.hook_seconds = hook_seconds
	copy.hooked_multiplier = hooked_multiplier
	copy.thorns = thorns
	copy.grips = grips
	copy.affinity = affinity
	copy.source = source
	copy.strong_against = strong_against
	copy.strong_bonus = strong_bonus
	copy.strong_spends = strong_spends
	copy.crowd_growth = crowd_growth
	copy.crowd_growth_max = crowd_growth_max
	copy.crowd_elite = crowd_elite
	copy.twice_states = twice_states
	copy.mark_uses = mark_uses
	copy.ignores_resistance = ignores_resistance
	copy.latches = latches
	copy.petrifies = petrifies
	copy.mark_once = mark_once
	copy.state_once = state_once
	copy.pool = pool
	copy.pool_uses = pool_uses
	copy.gathers = gathers
	copy.center_reach = center_reach
	copy.center_bonus = center_bonus
	copy.unbalance_falls = unbalance_falls
	copy.lodge_damage = lodge_damage
	copy.lodge_max = lodge_max
	copy.lodge_seconds = lodge_seconds
	copy.omen = omen
	copy.launch = launch
	copy.technique = technique
	copy.vfx = vfx
	copy.vfx_sheet = vfx_sheet
	# Passo M26.
	copy.knockback_to_axis = knockback_to_axis
	copy.chain_split = chain_split
	copy.chain_farthest = chain_farthest
	copy.seek_radius = seek_radius
	# Passo M28.
	copy.haste_fraction = haste_fraction
	copy.haste_seconds = haste_seconds
	copy.chain_source_hit = chain_source_hit
	# Passo M27.
	copy.execute_below = execute_below
	copy.execute_elite_below = execute_elite_below
	copy.weakest_target = weakest_target
	return copy
