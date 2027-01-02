class_name TechniqueData
extends Resource
## Dati di una tecnica manuale (una mossa, nel metodo delle mosse). Un file
## .tres per mossa in data/moves/: le firme in signatures/, il catalogo di ogni
## elemento nella cartella dell'elemento (fire/, water/...), il catalogo del
## corpo in body/, le tecniche di prova in test/.

## Forma dell'area, come nella tabella del design.
## LINE: linea che parte dal mostro. CIRCLE: cerchio a distanza.
## CONE: cono che parte dal mostro. NO_AIM: senza mira.
enum Shape { LINE, CIRCLE, CONE, NO_AIM }
## Cosa fa quando viene lanciata.
## DAMAGE: danno nell'area (Frana, Eruzione).
## DAMAGE_AND_BURN: danno, poi l'area resta a terra e fa danno nel tempo
## (Colata: terreno ardente; Rovi).
## DASH: il mostro percorre la linea e colpisce chi incontra (Scatto di volpe,
## Carica d'acciaio della tartaruga).
## DECOY: un'esca attira i nemici entro radius per duration secondi (Inganno;
## dal passo M24 Honeypot, un fiore dove si mira: i nemici ci vanno sopra).
## SHIELD: scudo al domatore (Corteccia).
## KNOCKBACK: danno nell'area e nemici respinti lontano dal mostro (Marea).
## HEAL_AND_SCALD: cura il domatore e fa danno ai nemici attorno a lui (Fonte termale).
## WARD: un cerchio attorno al domatore che lo segue per duration secondi; chi ci sta dentro,
## ogni CombatSystem.WARD_TICK, prende quello che la mossa lascia: pietra (petrifies), spinta,
## stati (Gatekeeper, Khamsin).
## Con duration > 0 (Hot Spring, passo M21) è invece una pozza sotto il
## domatore, dove si trova al lancio: per duration secondi, finché lui ci sta
## dentro, lo cura di heal_fraction al secondo; i nemici dentro prendono lo
## stato della mossa (il rallentato) a ogni scatto, senza danno né segno.
## STUN: i nemici nell'area restano storditi (Nebbia).
## PULL: un gorgo trascina verso il centro i nemici nell'area (Gorgo); l'orda
## conta i nemici risucchiati (impresa della medusa). Con grab_count > 0
## (Grapple, passo M24) i tentacoli afferrano i nemici più vicini al centro
## mirato e li trascinano verso il mostro.
## REWIND (passo M21; al posto di ALLOUT_BOOST, l'Inchino, che non c'è più):
## senza mira; il domatore recupera la vita persa negli ultimi duration
## secondi di gioco, come se l'acqua tornasse indietro (Ebb Tide).
## Effetti nuovi delle 8 linee (in fondo, per non cambiare i numeri di quelli sopra):
## DASH_AND_BURN: il mostro percorre la linea come DASH, e la linea resta a terra
## in fiamme come DAMAGE_AND_BURN (Scatto fiammante).
## DASH_TO_TAMER: senza mira; il mostro scatta a dash_land_distance dal domatore
## (dalla sua parte), colpisce in un cerchio di raggio radius dove atterra e lo
## lascia a terra come DAMAGE_AND_BURN (Scatto in difesa del domatore).
## STAT_BOOST: senza mira; per duration secondi la statistica boost_stat del
## mostro vale boost_multiplier volte tanto (Slancio; Wing Frenzy fino al
## passo M13). Dal passo M13 nessuna mossa la usa più.
## CHAIN: senza mira; un lampo colpisce il nemico più vicino entro la gittata e
## salta chain_jumps volte su un altro nemico entro chain_range (Lampo a catena).
## TRAP: lascia una trappola nel cerchio mirato; il primo nemico che entra nel
## raggio la fa scattare e prende il colpo (danno, stordimento, stati). Resta
## duration secondi; al massimo max_active a terra (Tagliola). Con trap_count
## ne posa più d'una attorno al cerchio mirato; con burst_radius > 0 chi la
## calpesta la fa scoppiare: colpo a tutti quelli nel cerchio di burst_radius
## attorno a lei, senza afferrare né stordire nessuno (Puffball: tre funghi
## che scoppiano in una nube di spore).
## Passo M27, TRAP con forma LINE (Tripwire): un filo teso dal mostro per
## tutta la linea mirata, largo width; il primo nemico che lo tocca fa
## scattare le lame su tutto il filo (il colpo a tutti quelli sulla linea,
## senza afferrare nessuno). Al massimo max_active fili a terra.
## LEAP_AND_BURN: si mira un cerchio; il mostro ci salta sopra alla velocità
## dash_speed (in alto fino a leap_height) e, quando atterra, colpisce il
## cerchio e lo lascia a terra come DAMAGE_AND_BURN (Balzo fiammante).
## RAIN: si mira un cerchio; colpo al lancio, poi la pioggia resta a terra
## duration secondi come DAMAGE_AND_BURN (danno al secondo e segno del suo
## elemento a ogni scatto). Con heal_fraction > 0, finché dura, cura il
## domatore di heal_fraction al secondo solo se lui è dentro il cerchio
## (Downpour non cura più: un effetto principale per mossa, MOSSE.md).
## BURROW: si mira un cerchio; il mostro ci va sottoterra alla velocità
## dash_speed e, quando riemerge, colpisce il cerchio (danno per
## downed_damage_multiplier sui nemici già a terra); poi torna nella sua zona
## (Trivella).
## CRYSTAL_RAIN: si mira un cerchio; in duration secondi ci cadono hits
## cristalli, sparsi su tutto il cerchio; ognuno colpisce il nemico più
## vicino al punto in cui cade, se ce n'è uno entro hit_radius (Pioggia di
## cristalli). Solo danno.
## LEAF_FAN: si mira un cono; partono hits foglie, una per direzione, sparse
## su tutta l'apertura. Ogni foglia vola fino alla gittata: il primo nemico
## che incontra (centro entro hit_radius dalla sua strada) prende il danno
## pieno ed è spinto indietro di knockback_distance; poi la foglia va oltre e
## trapassa gli altri, ognuno con pierce_falloff volte il danno del
## precedente, al massimo pierce_max (Ventaglio di foglie).
## NEEDLE_STORM: si mira un cerchio (centro entro attack_range, raggio
## radius); per duration secondi il mostro spara hits aghi (colpi che volano,
## danno damage ognuno), a intervalli regolari, sempre sullo stesso nemico: il
## primo è il più vicino al centro mirato, entro radius; poi ogni ago va al
## nemico più vicino a dove era quello di prima (lo segue mentre si muove),
## entro radius, così quando muore passa al suo vicino. Senza nessuno lì
## vicino l'ago salta. Lo tiene la squadra, che sa dov'è il mostro (Needlestorm).
## SQUAD_BOOST: senza mira; per duration secondi la statistica boost_stat di
## tutti i mostri della squadra (lui compreso) vale boost_multiplier volte
## tanto (e second_boost_stat second_boost_multiplier volte tanto), e le
## ricariche delle loro tecniche scorrono recharge_speed volte più in fretta.
## Un moltiplicatore 1 non cambia niente. Lo tiene la squadra (Quick Charge:
## solo le ricariche; Second Wind: movimento e attacco).
## BOLT_RAIN: senza mira; per duration secondi cadono hits fulmini, a
## intervalli regolari (il primo subito), a caso sui nemici dentro il cerchio
## di raggio radius attorno al mostro che l'ha lanciata (che lo segue se si
## sposta); ogni fulmine colpisce un cerchio di raggio hit_radius
## (Thunderhead; nel codice BOLT_RAIN, per non confonderlo con la reazione
## Temporale, la "tempesta" delle reazioni). Con bolts_strike_caster ogni
## fulmine cade prima sul mostro, che lo attira, e da lui salta sul nemico
## (Stormcatcher).
## FLURRY: si mira un cono (come Chomp); in duration secondi partono hits
## graffi, a intervalli regolari (il primo subito), tutti dal punto e nella
## direzione del lancio: ognuno colpisce un nemico solo, il più vicino al
## mostro dentro il cono (danno damage ognuno), così quando il primo muore
## passa al suo vicino. Solo il primo fa reagire (è il colpo di lancio).
## hit_radius: quanto sono grandi i graffi disegnati sul nemico (Flurry).
## DISCHARGE: senza mira; svuota tutta la batteria del mostro (lemure) e
## colpisce un cerchio attorno a lui. Con la batteria vuota fa damage nel
## raggio radius; più è carica, più crescono tutti e due, fino a
## (1 + battery_damage_bonus) e (1 + battery_area_bonus) volte con la batteria
## piena, in proporzione alla carica (Blow a Fuse).
## HEARTBEAT_RUSH: senza mira; porta il battito del mostro (colibrì,
## MonsterData.heartbeat_max) al massimo. Niente danno (Wing Frenzy).
## MEND: cura l'alleato scelto (ally_target) di heal_fraction della sua vita
## massima; un mostro a terra si rialza con quella vita (Lecca ferite).
## SHIELD e SQUAD_BOOST con ally_target valgono per l'alleato scelto e basta
## (Riparo, Incoraggia).
## CHASE: chi la usa corre dietro al nemico mirato e lo morde, sempre più in fretta: da chase_least morsi
## a riserva vuota a chase_most a riserva piena, a chase_first secondi l'uno dall'altro all'inizio e
## chase_last alla fine. Se cade, passa al più grosso entro chase_reach e riparte piano (Hot Pursuit).
## BONES: ogni trofeo di chi la usa diventa un osso che ferma un colpo intero, per duration secondi al
## massimo: bones_tamer al domatore, poi uno a testa ai mostri più feriti (Bare Bones).
## BELL: la campana di chi la usa si sposta nel cerchio mirato con chi ha dentro, e chiude sotto di sé chi ci sta;
## il tempo ricomincia, e un élite lì sotto resta rallentato (In over Your Head).
## TIDE: gira la marea di chi la usa, larga quanto lei (Turn the Tide). SAND_LINE: una riga a terra che resta
## duration secondi (A Line in the Sand). CIRCUIT: la perla fa il giro dei mostri (Come Full Circle). PEARL_TOSS: la
## perla cade nel cerchio e tiene per aria chi c'è (Pearls Before Swine).
## HIGH_FIVE: la prossima mossa del compagno scelto segna chi colpisce, metà più e metà meno (High Five). EMBRACE: un
## cono che resta aperto e tiene chi ci entra (With Open Arms). MOUTHFUL: tutte le bocche su un nemico solo (Bite Off
## More Than You Can Chew).
enum Effect { DAMAGE, DAMAGE_AND_BURN, DASH, DECOY, SHIELD, KNOCKBACK, HEAL_AND_SCALD, STUN, PULL, REWIND, DASH_AND_BURN, DASH_TO_TAMER, STAT_BOOST, CHAIN, TRAP, LEAP_AND_BURN, RAIN, BURROW, CRYSTAL_RAIN, LEAF_FAN, NEEDLE_STORM, SQUAD_BOOST, BOLT_RAIN, FLURRY, DISCHARGE, HEARTBEAT_RUSH, MEND, WARD, SCATTER, BALLOON, RALLY, CHASE, BONES, STONES, CALL_HOME, STORM, ROLL, BELL, TIDE, SAND_LINE, CIRCUIT, PEARL_TOSS, HIGH_FIVE, EMBRACE, MOUTHFUL }

## SCATTER: su chi cade ogni colpo. NEAR_TAMER: i nemici più vicini al domatore. FAR_FROM_TAMER:
## i più lontani da lui. AROUND_FLOWERS: chi è entro hit_radius da un dente di leone, un morso per
## fiore, al più pick_count a testa; poi i fiori spariscono (Lion's Tooth).
## NEAR_CASTER: i più vicini a chi la usa (Hair Trigger).
## AROUND_ASH: chi è entro hit_radius da un mucchietto di cenere, una volta sola (Rekindle, Full Bloom).
## AROUND_PRINTS: chi sta dove hanno colpito le mosse ricordate (prints); chi sta in due punti la
## seconda volta prende metà (Memory Lane).
## QUILLED: chi ha almeno un aculeo, ovunque sia; per primo chi ne ha di più (Bolt from the Blue).
## DAZZLED: prima gli abbagliati, anche lontani, poi i più vicini a chi la usa entro radius (Lights Out).
## COCOONED: chi è chiuso in un bozzolo, ovunque sia (Cutting Edge).
## BUBBLED: chi ha addosso almeno una bolla, ovunque sia (Burst Your Bubble).
## BEARING: chi ha addosso un figlio del cactus, ovunque sia (Chip off the Old Block).
## POLED: chi ha il segno più o meno, ovunque sia; poi gli opposti si volano addosso (Opposites Attract).
enum Picks { NEAR_TAMER, FAR_FROM_TAMER, AROUND_FLOWERS, NEAR_CASTER, AROUND_ASH, AROUND_PRINTS, QUILLED, DAZZLED, COCOONED, BUBBLED, BEARING, POLED }

## Come si vede un colpo ad area, di una tecnica o di un attacco base (lo
## disegna il sistema AttackEffects; sta qui, accanto a Shape, perché la
## usano i dati delle tecniche, dei mostri e dei colpi).
## AUTO: dipende dalla forma (cerchio = onda, cono = ventata, linea = getto).
## SHOCKWAVE: onda che si allarga dal centro. SWEEP: fronte che avanza nel cono.
## BEAM: getto che corre lungo la linea. SPIKES: spuntoni che escono da terra.
## BURST: scoppio, cioè onda, lampo e raggi dal centro.
## WAVES: più fronti uno dietro l'altro.
## CRACKS: terra smossa, polvere che si alza da terra (Terreno franoso della talpa).
## Le linee hanno una sola animazione (BEAM); i coni SWEEP o WAVES; i cerchi
## SHOCKWAVE, BURST, SPIKES, WAVES o CRACKS. Una variante che non c'entra con
## la forma vale AUTO. Per le aree che restano a terra: SPIKES = spuntoni
## fuori finché durano (anche lungo una striscia), CRACKS = polvere, il
## resto brucia.
enum Vfx { AUTO, SHOCKWAVE, SWEEP, BEAM, SPIKES, BURST, WAVES, CRACKS }
## Il genere della mossa (MOSSE.md, sezione 3). NONE: tecnica fuori dal metodo
## delle mosse (le tecniche di prova). SIGNATURE: firma, di una linea sola.
## ELEMENT: del catalogo dell'elemento (`type`). BODY: del catalogo del corpo
## (l'elemento viene dalla parte del corpo del mostro che la impara: in
## campo lo mette la Squadra, vedi element_in; type nel file è solo il ripiego).
## COMMON: comune, la impara qualunque mostro (CommonMovesData): prende l'elemento di
## chi la usa (owner_element) o non ne ha (type: data/config/no_element.tres).
enum MoveKind { NONE, SIGNATURE, ELEMENT, BODY, COMMON }
## Gli scheletri: che tipo di mossa è (docs/nuovo_sistema/scheletri.md). Sono bit, perché
## una mossa mista ne ha due.
enum Skeleton { STRIKE = 1, HARM = 2, BOOST = 4, HEAL = 8, GUARD = 16, MOVE = 32, FIELD = 64 }
## I 17 gesti del vocabolario (MOSSE.md, sezione 4), nello stesso ordine
## (1-17); NONE per le firme, che non vengono da un catalogo. Quali gesti ha
## ogni elemento lo dice TypeData.gestures.
## POINT_STRIKE: colpo su un punto. LEAP: salto su un punto. DASH: scatto in
## linea. LONG_LINE: linea lunga. CONE: cono davanti. RING: onda attorno a sé.
## SINGLE_STRIKE: colpo singolo forte. LINGERING_AREA: area che resta.
## RAIN: pioggia. CHAIN: catena. PULL: risucchio. TRAP: trappola. LURE: esca.
## TAMER_GUARD: protezione del domatore. BOOST: potenziamento.
## SUMMON: evocazione. BARRIER: barriera.
enum Gesture { NONE, POINT_STRIKE, LEAP, DASH, LONG_LINE, CONE, RING, SINGLE_STRIKE, LINGERING_AREA, RAIN, CHAIN, PULL, TRAP, LURE, TAMER_GUARD, BOOST, SUMMON, BARRIER }
## Le parti del catalogo del corpo (MOSSE.md, sezione 4); NONE per le mosse
## che non sono del corpo.
## BITE: morso (fauci, becco). CLAWS: artigli e zampe. TAIL: coda. WINGS: ali.
## EYES: occhi. SHELL: corpo e guscio. TENTACLES: tentacoli e appendici. HORNS: corna e zanne.
## VOICE: becco o voce. STING: il pungiglione.
enum BodyPart { NONE, BITE, CLAWS, TAIL, WINGS, EYES, SHELL, TENTACLES, HORNS, VOICE, BEAK, STING }
## Fisico o magico, per Difesa e Difesa magica dei mostri (vita dei mostri,
## DESIGN.md). AUTO: la regola, cioè fisiche le mosse del corpo e magiche le
## altre. PHYSICAL e MAGICAL cambiano la regola per questa mossa.
enum DamageClass { AUTO, PHYSICAL, MAGICAL }
## A quale alleato si mira, invece che ai nemici: nel Focus conta il più vicino al
## cursore. MATE: un altro mostro in piedi. HURT: chiunque, domatore e sé stesso
## compresi, anche a terra. STANDING: chiunque sia in piedi, domatore compreso.
## OTHERS: come STANDING, ma non sé stesso.
enum AllyTarget { NONE, MATE, HURT, STANDING, OTHERS }
## Chi è stato scelto (ally): il domatore, o nessuno; da 0 in su è il mostro.
const ALLY_TAMER: int = -1
const ALLY_NONE: int = -2
## Quanto dura uno stato che vale solo stando dentro (state_inside_only): poco
## più di uno scatto dell'area.
const CARRY_REACH: float = 0.6  # quanto è largo il domatore per chi lo prende al volo
const INSIDE_SECONDS: float = 0.4
## Contro chi una mossa fa più male (strong_against). HELD: rallentato, stordito
## o fermo in una trappola (non chi è lento di suo).
enum Strong { NONE, HELD, CONFUSED, ARMOR_BROKEN, CORRUPTED }

@export var display_name: String = ""
## Il tipo della tecnica: uno dei due tipi del mostro. Per le mosse del
## corpo vale quello della parte del corpo del mostro che la usa (element_in):
## qui c'è solo il ripiego (per gli élite e chi non sa di che mostro è).
@export var type: TypeData
## Secondi di gioco tra un uso e il successivo.
@export var cooldown: float = 0.0

@export_group("Mossa")
## Firma, catalogo dell'elemento o catalogo del corpo. Per ora nessun sistema
## lo legge: lo useranno i quattro posti e l'apprendimento (piano delle mosse).
@export var move_kind: MoveKind = MoveKind.NONE
## Il gesto della mossa (solo per le mosse di catalogo).
@export var gesture: Gesture = Gesture.NONE
## La parte del corpo (solo per le mosse del catalogo del corpo).
@export var body_part: BodyPart = BodyPart.NONE
## Un'altra parte che basta avere al posto di quella (Hit and Run: zampe o ali).
@export var other_body_part: BodyPart = BodyPart.NONE
## Fisica o magica (vedi DamageClass): conta quando la mossa la usa un élite
## o il boss contro un mostro.
@export var damage_class: DamageClass = DamageClass.AUTO
## Gli scheletri della mossa (docs/nuovo_sistema/scheletri.md): uno, o due per una mista.
## Contano per gli incastri con gli stati (data/config/interlocks.tres). Li scrive
## tools/skeletons.py.
@export_flags("Colpo", "Disturbo", "Potenziamento", "Cura", "Difesa", "Movimento", "Campo") var skeletons: int = 0
## La statistica che la mossa allena: a ogni livello il mostro che la porta la
## fa crescere (sistema nuovo, DESIGN.md, "Come cresce un mostro"). La scrive
## tools/monster_values.py.
@export var trains: MonsterData.Stat = MonsterData.Stat.POWER

@export_group("Duello col boss")
## Cosa fa nel duello col boss (docs/MOSSE_DUELLO.md). Vuoto = la sua famiglia.
@export var duel: DuelMoveData

@export_group("Colpi legati")
## Il carattere della mossa (data/characters/): vale nel posto giusto della coda.
@export var character: MoveCharacterData

@export_group("Alterazioni")
## Le alterazioni sue (MOSSE.md, sezione 5, "Le alterazioni proprie"; passo
## M10): di solito una, due se ne sostituisce una del gesto. Le 2 del gesto
## sono in data/config/move_alterations.tres. Le firme non ne hanno.
@export var alterations: Array[MoveAlterationData] = []
## Quali alterazioni del gesto la mossa non ha (1 = la prima, 2 = la
## seconda), perché fa già quello che dicono o perché non hanno senso per
## lei: al loro posto ne ha di sue (la "sostituzione" di MOSSE.md).
@export var replaced_gesture_alterations: PackedInt32Array = PackedInt32Array()
## Quali alterazioni del gesto (1 = la prima, 2 = la seconda) sono già nel
## gioco per questa mossa, anche se per il gesto non lo sono ancora
## (MoveAlterationData.in_game spento): le Forme, i Finali e le Scie dei
## gesti si accendono un gruppo di mosse alla volta (Parte F del piano; dal
## passo M20 per le mosse di Fuoco e del morso).
@export var gesture_alterations_ready: PackedInt32Array = PackedInt32Array()

@export_group("Forma")
@export var shape: Shape = Shape.CIRCLE
## Gittata in unità: fin dove arriva dal mostro. NO_AIM la usano solo CHAIN
## (fin dove cerca il primo nemico) e NEEDLE_STORM (fin dove cerca i nemici).
@export var attack_range: float = 0.0
## LINE: larghezza della linea, in unità.
@export var width: float = 0.0
## CIRCLE: raggio del cerchio, in unità (NEEDLE_STORM: fin dove cerca il
## nemico attorno al centro mirato, e poi attorno al nemico di prima). NO_AIM con un'area (KNOCKBACK,
## DASH_TO_TAMER): raggio del cerchio attorno al mostro. TRAP: quanto vicino
## deve passare un nemico per farla scattare. CHAIN: il cerchio del primo colpo.
## BOLT_RAIN: il cerchio attorno al mostro in cui cadono i fulmini.
## DISCHARGE: il cerchio attorno al mostro con la batteria vuota.
@export var radius: float = 0.0
## CONE: apertura del cono, in gradi.
@export var angle_degrees: float = 0.0

@export_group("Aspetto")
## Variante dell'animazione (vedi Vfx qui sopra). AUTO sceglie da forma ed
## effetto. Non cambia il gioco.
@export var vfx: Vfx = Vfx.AUTO
## Un effetto preciso (un file di data/vfx/) al posto di quello scelto da
## forma ed effetto. Vuoto = decide vfx. Non cambia il gioco.
@export var vfx_sheet: VfxSheet

@export_group("Effetto")
@export var effect: Effect = Effect.DAMAGE
## Danno inflitto al lancio.
@export var damage: float = 0.0
## Durata in secondi dell'effetto che resta (area a terra, illusione, scudo,
## gorgo, potenziamento, trappola che nessuno calpesta).
@export var duration: float = 0.0
## DAMAGE_AND_BURN: danno al secondo dell'area che resta a terra.
@export var damage_per_second: float = 0.0
## Moltiplicatore del danno sui nemici già a terra (Eruzione: 2; 1 = nessuno).
@export var downed_damage_multiplier: float = 1.0
## KNOCKBACK: di quante unità vengono respinti i nemici. DASH: di quante
## unità lo scatto spinge da parte chi incontra, di lato rispetto alla linea
## (Battering Ram; 0 = non spinge).
@export var knockback_distance: float = 0.0
## HEAL_AND_SCALD: quota degli HP massimi restituita al domatore (0.15 = 15%);
## con la pozza (duration > 0, Hot Spring) per ogni secondo che lui ci sta dentro.
## RAIN: la stessa quota, ma per ogni secondo che il domatore passa sotto la pioggia.
@export var heal_fraction: float = 0.0
## STUN: per quanti secondi di gioco i nemici restano storditi.
@export var stun_seconds: float = 0.0
## PULL: velocità, in unità al secondo, con cui i nemici vengono trascinati.
@export var pull_speed: float = 0.0
## DASH: velocità con cui il mostro percorre la linea, in unità al secondo.
@export var dash_speed: float = 0.0
## Moltiplicatore del danno sui nemici che hanno già lo stato del suo
## elemento (TypeData.element_state: un morso di Fuoco su chi brucia, uno di
## Corruzione su chi è corrotto). Chomp: 2; 1 = nessuno. Si somma al danno in
## più che i corrotti prendono già.
@export var state_damage_multiplier: float = 1.0
## Se il colpo lascia il segno del suo elemento (e quindi può far scattare
## reazioni). Spento: L'occhio si apre, che non corrompe; un colpo senza danno e
## senza segno porta solo gli stati.
@export var leaves_mark: bool = true

@export_group("Effetti delle linee")
## DASH_TO_TAMER: a che distanza dal domatore atterra il mostro.
@export var dash_land_distance: float = 0.0
## LEAP_AND_BURN: quanto in alto arriva il mostro a metà del salto, in unità
## (solo da vedere).
@export var leap_height: float = 0.0
## STAT_BOOST: quale statistica del mostro cresce e di quanto (3 = il triplo),
## per duration secondi di gioco. SQUAD_BOOST: lo stesso, per tutta la squadra.
@export var boost_stat: MonsterData.Stat = MonsterData.Stat.MOVE_SPEED
@export var boost_multiplier: float = 1.0
## SQUAD_BOOST: una seconda statistica che cresce insieme alla prima (Second
## Wind: movimento e Velocità d'attacco); 1 = nessuna.
@export var second_boost_stat: MonsterData.Stat = MonsterData.Stat.ATTACK_SPEED
@export var second_boost_multiplier: float = 1.0
## SQUAD_BOOST: quante volte più in fretta scorrono le ricariche delle
## tecniche della squadra mentre dura (1.5 = +50%; 1 = come sempre).
@export var recharge_speed: float = 1.0
## CHAIN: quante volte il lampo salta dopo il primo nemico.
@export var chain_jumps: int = 0
## CHAIN: fin dove cerca il nemico successivo a ogni salto, in unità (segue
## la Portata).
@export var chain_range: float = 0.0
## TRAP: quante trappole di questa tecnica possono stare a terra insieme; con
## una in più sparisce la più vecchia (una passiva lo porterà a 5).
@export var max_active: int = 0
## TRAP: quante trappole posa a ogni lancio (Puffball: 3; 0 o 1 = una sola,
## nel centro mirato). Con più d'una stanno in cerchio attorno al centro, a
## trap_spread unità da lui, la prima dalla parte opposta al mostro.
@export var trap_count: int = 1
@export var trap_spread: float = 0.0
## TRAP: raggio dello scoppio quando un nemico la calpesta (segue l'Area come
## radius). 0 = trappola che afferra il nemico (Tagliola).
@export var burst_radius: float = 0.0
## CRYSTAL_RAIN: quanti cristalli cadono (il danno di ognuno è damage).
## LEAF_FAN: quante foglie partono. NEEDLE_STORM: quanti aghi spara in duration
## secondi (uno ogni duration / hits). BOLT_RAIN: quanti fulmini cadono in
## duration secondi (danno di ognuno: damage). FLURRY: quanti graffi in
## duration secondi (danno di ognuno: damage).
@export var hits: int = 0
## CRYSTAL_RAIN: quanto vicino al punto in cui cade un cristallo deve essere un
## nemico per essere colpito, in unità (segue l'Area). LEAF_FAN: quanto vicino
## alla strada di una foglia deve passare il centro di un nemico. BOLT_RAIN:
## il raggio del cerchio colpito da ogni fulmine (segue l'Area). FLURRY:
## quanto sono grandi i graffi disegnati sul nemico (solo da vedere).
@export var hit_radius: float = 0.0
## LEAF_FAN: ogni nemico trapassato prende pierce_falloff volte il danno del
## precedente (0.7 = il 30% in meno ogni volta); il primo, quello spinto,
## prende il danno pieno.
@export var pierce_falloff: float = 1.0
## LEAF_FAN: quanti nemici al massimo trapassa una foglia dopo il primo.
@export var pierce_max: int = 0
## Colpisce un nemico solo: per un cerchio il più vicino al centro mirato, se
## è dentro (Heartpiercer: si mira un nemico); per un cono o una linea il più
## vicino al mostro, dentro l'area (Chomp: il nemico più vicino davanti).
@export var single_target: bool = false
## Moltiplicatore del danno sugli élite (Colpo al cuore: 2). Vale per ogni
## colpo della tecnica, anche quelli delle aree che restano a terra.
@export var elite_damage_multiplier: float = 1.0
## Linea: la punta, cioè l'ultimo tratto lungo tip_fraction della linea (0.35 =
## l'ultimo 35%), fa tip_damage_multiplier volte il danno (Whiplash: la
## frustata fa più danno con la punta). 1 = nessuna punta.
@export var tip_fraction: float = 0.0
@export var tip_damage_multiplier: float = 1.0
## Colpisce solo con la punta: il resto della linea non prende nessuno
## (alterazione Scambio di Whiplash: lunga il doppio, solo la punta).
@export var tip_only: bool = false
## I rovi della lumaca (Campo di rovi): chi muore lì sopra conta per le sue
## passive Linfa vitale e Semi, come chi muore sulla sua scia.
@export var thorns: bool = false
## Dominio minerale (tartaruga): quando un nemico muore per questa tecnica
## (un suo colpo, anche dell'area che resta a terra), i nemici entro kill_terror_radius da lui (segue l'Area) restano
## terrorizzati per kill_terror_seconds secondi di gioco (0 = no).
@export var kill_terror_radius: float = 0.0
@export var kill_terror_seconds: float = 0.0
## La batteria (lemure, MonsterData.battery_sparks): ogni nemico preso da un
## colpo della mossa carica di tanto la batteria del mostro che la lancia,
## come una scintilla dell'attacco base. Contano i nemici presi dal colpo di
## lancio, quelli dei salti della catena (Forked Lightning) e quelli di ogni
## fulmine (Stormcatcher). 0 = non carica.
@export var battery_per_hit: int = 0
## DISCHARGE: quanto crescono danno e raggio con la batteria piena (0.5 =
## +50%); con la batteria a metà cresce la metà (Blow a Fuse).
@export var battery_damage_bonus: float = 0.0
@export var battery_area_bonus: float = 0.0
## L'ardore (furetto, MonsterData.ardor_max): la mossa lo consuma tutto
## (Flèche). Al posto del danno in più che l'ardore dà alle altre tecniche,
## il suo danno e la sua area crescono di ardor_damage_bonus e
## ardor_area_bonus (3 = x4) a ardore pieno, in proporzione; poi l'ardore
## torna a zero. Consumandolo non lo accende,
## anche se sposta il mostro.
@export var spends_ardor: bool = false
@export var ardor_damage_bonus: float = 0.0
@export var ardor_area_bonus: float = 0.0
## Il battito (colibrì, MonsterData.heartbeat_max): ogni ago della mossa che
## va a segno lo fa salire di tanto, come un ago della Raffica (Needlestorm,
## che spara davvero aghi). 0 = non lo fa salire.
@export var heartbeat_per_hit: float = 0.0
## La mossa spende tutto il battito (Heartpiercer): il suo danno cresce di
## heartbeat_damage_bonus (2 = x3) a battito pieno, in proporzione; poi il
## battito torna a zero.
@export var spends_heartbeat: bool = false
@export var heartbeat_damage_bonus: float = 0.0
## La carica sotto terra (talpa, MonsterData.burrow_charge_max): la mossa la
## spende tutta (le firme: Fault Line, Undermine). Il suo danno cresce di
## burrow_damage_bonus (1.5 = x2.5) a carica piena, in proporzione; poi la
## carica torna a zero. Le altre mosse non la toccano (la fanno solo uscire).
@export var spends_burrow_charge: bool = false
@export var burrow_damage_bonus: float = 0.0
## La fame (tasso, passo M17, MonsterData.hunger_max). hunger_gain: al lancio
## la fa salire di tanto (Third Eye: vede le prede). hunger_relief_per_hit:
## ogni nemico preso dal colpo di lancio la fa calare di tanto (Chomp: un
## morso). sates_hunger (Ravage): la sazia del tutto; il suo danno cresce di
## hunger_sate_damage_bonus (2 = x3) a fame piena, in proporzione, al posto
## del danno in più normale della fame.
@export var hunger_gain: float = 0.0
@export var hunger_relief_per_hit: float = 0.0
@export var sates_hunger: bool = false
@export var hunger_sate_damage_bonus: float = 0.0
## BOLT_RAIN: ogni fulmine cade prima sul mostro, che lo attira (si vede su di
## lui), e da lì salta sul nemico che colpisce (Stormcatcher). Senza nemici
## nel cerchio cade solo sul mostro e non colpisce nessuno.
@export var bolts_strike_caster: bool = false
## BOLT_RAIN con bolts_strike_caster: come si vede il lampo dal mostro al
## nemico (un foglio della libreria di AttackEffects, steso fra i due punti:
## l'arco della scintilla). Vuoto = un getto semplice.
@export var bolt_link_sheet: VfxSheet
## L'esca della tartaruga (passo M15): "all'amo" è uno stato dei nemici
## (Horde.STATUS_HOOKED). hook_seconds: per quanti secondi di gioco il nemico
## preso dal colpo resta all'amo (Bear Trap: chi la calpesta; 0 = non mette
## all'amo: le trappole di catalogo no). hooked_damage_multiplier: quante
## volte il danno su chi è già all'amo prima del colpo (Clamp Down: enorme;
## Bear Trap: scatta più forte; 1 = come sugli altri).
@export var hook_seconds: float = 0.0
@export var hooked_damage_multiplier: float = 1.0
## I rovi che crescono (lumaca, passo M16, MonsterData.bramble_grow_seconds).
## strips_brambles (Unfurl): al lancio strappa tutti i rovi del mostro attorno
## a lui (quelli che toccano il cerchio della mossa); il colpo fa
## (1 + strip_damage_bonus x g) volte il danno e spinge (1 +
## strip_knockback_bonus x g) volte tanto, dove g è quanto erano cresciuti in
## media i rovi strappati (0 = appena nati, 1 = tutti al massimo; senza rovi 0).
@export var strips_brambles: bool = false
@export var strip_damage_bonus: float = 0.0
@export var strip_knockback_bonus: float = 0.0
## grows_brambles (Frond Fan): dove passa ogni foglia i rovi del mostro che
## tocca vanno subito al massimo, e lungo la strada (da bramble_from della
## gittata in poi: 0.3 = dopo il primo 30%) nascono rovi nuovi, larghi
## bramble_width, che restano bramble_seconds secondi di gioco, pungono con
## bramble_damage_per_second al secondo (a scatti) e partono già cresciuti di
## bramble_start_growth (0.5 = a metà strada; 1 = al massimo).
@export var grows_brambles: bool = false
@export var bramble_from: float = 0.0
@export var bramble_width: float = 0.0
@export var bramble_seconds: float = 0.0
@export var bramble_damage_per_second: float = 0.0
@export var bramble_start_growth: float = 0.0

@export_group("Forma, Finale e Scia")
## Le mosse e le alterazioni di Forma, Finale e Scia del passo M20 (Fuoco e
## morso). Tutti i numeri sono "quante volte" un numero della mossa che segue
## già le statistiche (raggio, larghezza, danno), così crescono con loro.
## Powder Keg: il colpo scoppia fuse_seconds secondi di gioco dopo il lancio,
## nel punto mirato (fino ad allora si vede la miccia). 0 = subito.
@export var fuse_seconds: float = 0.0
## Colpo su un punto, Forma (tre colpi a triangolo): quanti colpi al posto di
## uno (0 o 1 = uno solo), in cerchio attorno al punto mirato, a split_spread
## volte il raggio del colpo dal punto; il primo dalla parte opposta al mostro.
@export var split_strikes: int = 0
@export var split_spread: float = 0.0
## Linea lunga, Forma (tre linee a ventaglio): quante linee (0 o 1 = una
## sola), aperte in tutto fan_degrees gradi attorno alla mira. Le linee di
## lato partono dove si staccano da quella di mezzo (larghezza compresa),
## così chi è attaccato al mostro non è preso da tutte.
@export var fan_lines: int = 0
@export var fan_degrees: float = 0.0
## Area che resta: quanto cresce mentre dura, in proporzione al tempo: alla
## fine è (1 + area_growth) volte tanto (cerchio: il raggio; linea: la
## lunghezza). Wildfire; Lava Flow con la sua Forma. 0 = non cresce.
@export var area_growth: float = 0.0
## Area che resta, Forma: segue il mostro che l'ha creata (si sposta con lui,
## alla stessa distanza e dalla stessa parte di quando è nata).
@export var follows_caster: bool = false
## Finale col fuoco a terra (Powder Keg, Flame Lance): dove finisce il colpo
## (il cerchio dello scoppio; per una linea il suo fondo) resta un cerchio che
## brucia per duration secondi con damage_per_second al secondo, di raggio
## finale_fire volte il raggio del colpo (per una linea: la sua larghezza).
## 0 = no.
@export var finale_fire: float = 0.0
## Area che resta, Finale (Wildfire): quando si spegne lascia embers braci,
## cerchi piccoli di raggio ember_size volte il suo (alla fine), sparsi
## dentro, che bruciano ancora ember_seconds secondi con damage_per_second.
@export var embers: int = 0
@export var ember_size: float = 0.0
@export var ember_seconds: float = 0.0
## Blaze Trail, Finale: quando lo scatto arriva, tutta la linea si accende e
## colpisce chi ci sta sopra con trail_flash volte il danno della mossa
## (0 = no).
@export var trail_flash: float = 0.0
## Hot Breath, Scambio: soffia breath_hits colpi in breath_seconds secondi,
## a intervalli regolari, nella stessa direzione e dal mostro dov'è adesso (il
## primo è il colpo di lancio). 0 o 1 = un colpo solo.
@export var breath_hits: int = 0
@export var breath_seconds: float = 0.0
## Colpo singolo forte, Forma: prende anche un secondo nemico (il più vicino
## dopo il primo, dentro l'area) con second_target volte il danno (0 = no).
@export var second_target: float = 0.0
## Colpo singolo forte, Finale: se il colpo uccide, la ricarica che resta
## vale kill_recharge volte tanto (0.5 = si dimezza), una volta per lancio.
## 1 = niente.
@export var kill_recharge: float = 1.0
## Chomp, Forma: invece del nemico più vicino morde quello che ha più forte
## lo stato del suo elemento, dentro l'area (a parità il più vicino).
@export var strongest_state_target: bool = false
## Whiplash, Finale: la punta tira chi prende verso il mostro di tip_pull
## unità (0 = no).
@export var tip_pull: float = 0.0
## Passo M22 (Terra e artigli).
## Salto su un punto, Forma: l'atterraggio diventa un anello che si allarga
## dal punto d'arrivo fino a landing_ring volte il raggio, in ring_seconds
## secondi di gioco; ogni nemico è preso una volta, quando l'anello lo
## raggiunge (0 = un colpo solo sul cerchio, come sempre).
@export var landing_ring: float = 0.0
@export var ring_seconds: float = 0.0
## Onda attorno a sé, Forma (Tremor, Ripple; passi M21 e M22): parte dal
## domatore invece che dal mostro (una mossa senza mira: la squadra mette il
## centro sul domatore).
@export var from_tamer: bool = false
## Segue il domatore (passi M21 e M22). Pioggia, Forma: si sposta con lui,
## restando dalla stessa parte e alla stessa distanza di quando è nata (RAIN,
## Downpour: tutta la pioggia a terra; CRYSTAL_RAIN, Crystal Shower: i
## cristalli che cadono dopo). La pozza di Hot Spring, con la sua Forma, gli
## resta sotto.
@export var follows_tamer: bool = false
## Colpo su un punto, Finale (Boulder Toss): bounce_seconds dopo il colpo il
## macigno rimbalza più avanti, nella direzione del lancio, di bounce_distance
## volte il raggio, e colpisce lì un cerchio uguale con bounce_damage volte il
## danno (0 = no). Con la Forma a triangolo rimbalza ogni colpo.
@export var bounce_damage: float = 0.0
@export var bounce_distance: float = 0.0
@export var bounce_seconds: float = 0.0
## Area che resta, Finale (Sinkhole): quando si richiude colpisce chi è
## ancora dentro con close_hit volte il danno di lancio (0 = no).
@export var close_hit: float = 0.0
## Crystal Shower, Finale: ogni cristallo resta a terra come una scheggia
## (un cerchio grande come il colpo del cristallo, hit_radius) per
## shard_seconds secondi di gioco, e ferisce chi ci passa con
## shard_damage_per_second al secondo (0 = no).
@export var shard_seconds: float = 0.0
@export var shard_damage_per_second: float = 0.0

@export_group("Acqua e occhi (passo M21)")
## Le mosse e le alterazioni del passo M21 (Acqua e occhi). "Parte dal
## domatore" e "segue il domatore" sono from_tamer e follows_tamer, sopra
## (passi M21 e M22).
## Water Jet, Forma: dopo il colpo di lancio il getto gira piano di lato
## (sempre dalla stessa parte) e copre in tutto sweep_degrees gradi in
## sweep_seconds secondi di gioco, con altri sweep_hits - 1 colpi a intervalli
## regolari, dal mostro dov'è adesso. 0 o 1 = un colpo solo.
@export var sweep_hits: int = 0
@export var sweep_degrees: float = 0.0
@export var sweep_seconds: float = 0.0
## Ripple, Finale: recoil_seconds secondi di gioco dopo il lancio l'anello si
## ritira verso il centro e tira chi è dentro verso il centro di ring_recoil
## unità (0 = no).
@export var ring_recoil: float = 0.0
@export var recoil_seconds: float = 0.0
## Protezione del domatore, Finale: quando finisce lascia lo stato della mossa
## ai nemici entro finale_state_radius dal domatore (segue l'Area; 0 = no).
## Senza danno né segno.
@export var finale_state_radius: float = 0.0
## Protezione del domatore: quanto protegge (1 = tutto; Scambio del gesto:
## 0.5). SHIELD: la quota del danno che lo scudo para. HEAL_AND_SCALD con la
## pozza: la cura vale tanto. REWIND: la quota della vita persa che torna.
@export var guard_share: float = 1.0
## SHIELD, Scambio di Bubble Guard: lo scudo para solo shield_hits colpi, poi
## scoppia (0 = quanti ne arrivano finché dura).
@export var shield_hits: int = 0
## REWIND, Finale "Memoria" (Ebb Tide): i nemici che hanno colpito il domatore
## negli ultimi duration secondi prendono lo stato della mossa (il
## rallentato), senza danno né segno.
@export var strikers_state: bool = false

@export_group("Natura e tentacoli (passo M24)")
## Le mosse e le alterazioni del passo M24 (Natura e tentacoli). "Tre
## trappole più piccole" (Forma della trappola) e "due esche più deboli"
## (Forma dell'esca) usano split_strikes e split_spread, come i tre colpi a
## triangolo: ogni trappola (ogni esca) diventa split_strikes copie attorno al
## suo punto, a split_spread volte il suo raggio. Il Finale dell'esca usa
## finale_state_radius, come quello delle protezioni (attorno all'esca invece
## che al domatore). "Segue il mostro" (Forma dell'area che resta) è
## follows_caster, anche per i rovi della lumaca.
## TRAP (Flytrap): scattata, resta chiusa reopen_seconds secondi di gioco
## (tiene chi ha preso) e poi si riapre per il prossimo, finché dura
## (duration). 0 = sparisce appena scatta (Tagliola, Puffball).
@export var reopen_seconds: float = 0.0
## TRAP, Forma di Flytrap: ogni nemico che mangia (ogni volta che scatta) la
## fa crescere, raggio e danno, di trap_growth volte quelli di quando è nata,
## fino a trap_growth_max volte (0 = non cresce).
@export var trap_growth: float = 0.0
@export var trap_growth_max: int = 0
## TRAP, Scambio della trappola: scatta su tutti quelli dentro il suo raggio,
## non solo sul primo (col danno che l'alterazione abbassa).
@export var trap_catches_all: bool = false
## TRAP che scoppia, Finale di Puffball: ogni fungo che scoppia ne fa nascere
## uno nuovo accanto (dalla parte opposta a chi l'ha calpestato, a
## burst_radius da lui), una volta sola: quello nuovo non ne fa nascere altri.
@export var trap_respawn: bool = false
## Area che resta, Finale di Fairy Ring: quando sparisce lascia finale_traps
## vesce, funghi che scoppiano (come Puffball) quando un nemico arriva entro
## hit_radius, in una nube di raggio burst_radius col colpo di lancio; restano
## duration secondi (0 = niente).
@export var finale_traps: int = 0
## Area che resta, Forma di Bramble Patch: un anello vuoto al centro; la
## parte vuota è ring_hole volte il raggio (0 = cerchio pieno). A terra
## l'anello è fatto di cerchi piccoli in fila, che si toccano.
@export var ring_hole: float = 0.0
## PULL, Grapple: invece del gorgo i tentacoli afferrano i grab_count nemici
## più vicini al centro mirato (entro radius) e li trascinano verso il mostro
## alla velocità pull_speed, per duration secondi al massimo, finché sono a
## grab_stop unità da lui (0 = il gorgo di sempre).
@export var grab_count: int = 0
@export var grab_stop: float = 0.0
## PULL, Finale del risucchio: alla fine scoppia e ferisce chi sta al centro
## (il centro del gorgo; per Grapple il mostro, dove ha trascinato i nemici),
## in un cerchio di raggio pull_burst_radius (segue l'Area) con pull_burst
## volte il danno di lancio, senza reazioni (0 = no).
@export var pull_burst: float = 0.0
@export var pull_burst_radius: float = 0.0
@export_group("Aria e Fulmine (passo M26)")
## Le mosse e le alterazioni del passo M26 (Aria, Fulmine e ali). Come al
## passo M20, le misure sono "quante volte" un numero della mossa che segue
## già le statistiche (larghezza, raggio, danno).
## Scatto in linea, Scia (Slipstream, Flash Step): lo scatto lascia lo stato
## del suo elemento lungo il percorso, per trail_seconds secondi di gioco: chi
## ci passa lo prende a ogni scatto, senza danno né segno (0 = no).
@export var trail_seconds: float = 0.0
## Il Finale "scoppio alla fine" degli scatti e delle linee: dove finisce la
## mossa (l'arrivo di uno scatto, il fondo di ogni linea) un cerchio di raggio
## end_burst volte la larghezza colpisce con end_burst_damage volte il danno
## di lancio (0 = niente danno né segno: solo lo stato) e spinge via dal
## centro di end_burst_push unità. Slipstream (la folata che spinge), Flash
## Step (l'anello di scariche), Wind Shear (la folata che confonde). 0 = no.
## Non fa reagire. (Il Finale del risucchio è pull_burst, passo M24.)
@export var end_burst: float = 0.0
@export var end_burst_damage: float = 0.0
@export var end_burst_push: float = 0.0
## Il disegno dello scoppio (vuoto = l'onda di sempre).
@export var end_burst_sheet: VfxSheet
## WARD: ogni quanti secondi un pungiglione colpisce il nemico più vicino al domatore, dentro il
## cerchio (0 = no), e il disegno di una puntura (Last Laugh).
@export var stings_every: float = 0.0
@export var sting_sheet: VfxSheet
## Headwind, Forma: chi è preso è spinto di lato verso l'asse del cono (la
## linea dal mostro alla mira) invece che lontano dal mostro, e lì si
## ammucchia (non va oltre l'asse). Senza asse (cono diventato cerchio) spinge
## lontano come sempre.
@export var push_to_axis: bool = false
## Catena, Forma (Forked Lightning): al primo salto si divide in due catene,
## che saltano ognuna chain_jumps volte su nemici diversi.
@export var chain_split: bool = false
## Forked Lightning, Forma: ogni salto va al nemico più lontano entro la
## portata del salto, invece che al più vicino.
@export var chain_farthest: bool = false
## Thunderhead, Forma: ogni fulmine cade sul nemico carico più vicino al
## punto scelto a caso, dentro il cerchio; senza carichi nel cerchio, come
## sempre.
@export var seeks_charged: bool = false
## Skybolt, Finale: se il colpo prende un nemico carico (la sua scarica
## scatta), la mossa si ricarica subito.
@export var charged_recharge: bool = false
## Risucchio (Dust Devil): finché dura, chi è dentro riprende lo stato della
## mossa a ogni scatto (senza danno né segno), così resta confuso finché non
## esce.
@export var vortex_state: bool = false
## Ball Lightning: quante scariche fa scattare il carico che lascia, una per colpo.
@export var charge_count: int = 1
## Skybolt: quanto Focus torna, una volta per lancio, se colpisce chi è carico.
@export var charged_focus: float = 0.0
## Forked Lightning: i salti su chi ha già uno stato non si contano, fino a
## tanti salti in più.
@export var free_jumps: int = 0
## Flash Step: di quanto fa più male se è la prima della raffica (0.6 = +60%), e se
## passa attraverso rocce, muri e acqua (è un lampo, non una corsa).
@export var opener_damage: float = 0.0
@export var passes_walls: bool = false
## Bayonet Charge: lo scatto si ferma sul primo élite che incontra, e lo colpisce
## tante volte più forte (0 = lo attraversa come gli altri).
@export var skewer: float = 0.0
## Contagion: i vicini prendono tutti gli stati che il primo nemico ha addosso, a
## questa parte della forza (0.5 = metà; metà durata per quelli che bloccano). 0 = no.
@export var passes_states: float = 0.0
## Il colpo torna indietro dopo tanti secondi (0 = no) e colpisce di nuovo con questa
## parte del danno: la piuma lungo la stessa strada, la coda tutto attorno (largo
## return_growth volte il primo).
@export var return_seconds: float = 0.0
@export var return_share: float = 1.0
@export var return_growth: float = 1.0
## Rend: chi brucia, o è dentro un'area che fa danno, prende subito tanti secondi
## di quel danno in più (la ferita non si accorcia). 0 = no.
@export var reopens_seconds: float = 0.0
## Rend, alterazione: gli stati che il nemico ha già ripartono da capo.
@export var renews_states: bool = false
## Latch On: il mostro va addosso al nemico preso e non lo molla: restano fermi
## tutti e due per i secondi dello stordimento, e intanto lui non attacca.
@export var latches: bool = false
## Chi stordisce diventa di pietra (Gatekeeper): si vede, e per il resto è uno stordito.
@export var petrifies: bool = false
## Mentre lo tiene, chi è preso subisce questa parte di danno in più da tutti (0.3 = +30%).
@export var latch_bonus: float = 0.0
## Evil Eye: tutti gli stati del nemico durano tante volte quello che resta, ma mai
## oltre stretch_max secondi (sugli élite metà dell'allungo). 0 = no.
@export var stretches_states: float = 0.0
@export var stretch_max: float = 0.0
## Eye Beam: la resistenza dei nemici non conta.
@export var ignores_resistance: bool = false
## Tanto danno in più a chi resisterebbe (Pinpoint alterata).
@export var resisted_bonus: float = 0.0
## Riposte: danno in più (1.5 = x2.5) se il domatore è stato colpito negli ultimi
## avenge_seconds secondi di gioco. 0 = no.
@export var avenge_bonus: float = 0.0
@export var avenge_seconds: float = 0.0
## Fault Line: la crepa resta a terra tanti secondi; se intanto lo stesso mostro
## riemerge da una mossa con reopens_cracks (Undermine), colpisce di nuovo con
## crack_share del danno. 0 = no.
@export var crack_seconds: float = 0.0
@export var crack_share: float = 0.5
@export var reopens_cracks: bool = false
## Ravage: se davanti, fin qui, ci sono nemici terrorizzati, il mostro gli salta
## addosso e colpisce lì (LaunchForecast.pounced). 0 = no.
@export var pounce_range: float = 0.0
## Shadow Brood: ogni nemico finito dalle creature le fa restare tanti secondi in
## più, fino a feed_max in tutto (0 = no).
@export var feed_seconds: float = 0.0
@export var feed_max: float = 0.0
## Tripwire: quanto passa da quando uno tocca il filo a quando escono le lame.
@export var wire_delay: float = 0.0
## Static Pulse: l'area che resta è tanta parte di quella del colpo (0 = uguale).
@export var ground_share: float = 0.0
## SQUAD_BOOST, Forma di Quick Charge: vale solo per il mostro che la lancia.
@export var boost_self_only: bool = false
## SQUAD_BOOST (Overclock): per duration secondi di gioco, le prossime
## overclock_count tecniche lanciate dalla squadra (non un altro Overclock)
## partono due volte: la seconda è gratis e vale overclock_share (cresce con
## l'Affinità di chi lo lancia). Chi non colpisce dura di più. 0 = no.
@export var overclock_count: int = 0
@export var overclock_share: float = 0.5

@export_group("Stati sul nemico")
## Ogni mossa lascia lo stato del suo elemento (TypeData.element_state, per le
## mosse del corpo quello della parte): fill_states lo mette sul colpo. I
## numeri sono quelli della mossa, se li ha (una mossa "forte di effetto"),
## altrimenti quelli dell'elemento (TypeData.state_seconds e state_amount).
## Vale solo il gruppo dello stato del suo elemento: i numeri degli altri stati
## non si usano (le mosse del corpo cambiano elemento con chi le usa, quindi
## possono averne più d'uno). Spento: la mossa non lascia lo stato del suo
## elemento (mosse di controllo, che stordiscono o terrorizzano, e tecniche di
## prova).
@export var leaves_element_state: bool = true
## Bruciatura che cresce (Fuoco): danno al secondo (segue la Potenza del
## mostro) e per quanti secondi di gioco. Ogni nuova tecnica di Fuoco sullo
## stesso nemico la fa crescere (data/config/enemy_states.tres).
@export var burn_damage_per_second: float = 0.0
@export var burn_seconds: float = 0.0
## Di quanti passi cresce la bruciatura di chi brucia già, a ogni colpo
## (alterazione Stato più forte di Flare: 2).
@export var burn_growth_steps: int = 1
## Rallentato (Acqua): quota di velocità tolta (0.4 = il 40%) e per quanti
## secondi di gioco. Anche l'area che resta a terra lo porta a ogni scatto.
@export var slow_fraction: float = 0.0
@export var slow_seconds: float = 0.0
## Sbilanciato (Terra): per quanti secondi di gioco il prossimo colpo di
## tecnica, di qualsiasi elemento, lo manda a terra anche senza debolezza.
@export var unbalance_seconds: float = 0.0
## Indebolito (Natura): quota di danno in meno che fa al domatore (0.3 = -30%)
## e per quanti secondi di gioco.
@export var weaken_fraction: float = 0.0
@export var weaken_seconds: float = 0.0
## Confuso (Aria): per quanti secondi di gioco colpisce chi ha vicino, anche
## gli altri nemici.
@export var confuse_seconds: float = 0.0
## Carico (Fulmine): per quanti secondi di gioco resta carico; il prossimo
## colpo che lo prende fa scattare la scarica attorno a lui.
@export var charge_seconds: float = 0.0
## Armatura rotta (Metallo): danno in più preso da tutti (0.5 = +50%) e per
## quanti secondi di gioco. Chi ce l'ha già tiene il più forte e il più lungo.
@export var armor_break_bonus: float = 0.0
@export var armor_break_seconds: float = 0.0
## Corrotto (Corruzione): per quanti secondi di gioco resta corrotto (prende
## più danno dalla squadra e ne fa di più al domatore).
@export var corrupt_seconds: float = 0.0
## Mosse di controllo, di qualunque elemento: per quanti secondi di gioco i
## nemici colpiti restano terrorizzati (scappano dal domatore e non
## attaccano). 0 = no. Lo stordito lo dà stun_seconds (effetto STUN e trappole).
@export var terror_seconds: float = 0.0
## Lo stato del suo elemento dura state_seconds_multiplier volte tanto e,
## dove ha una forza (rallentato, indebolito, bruciatura, armatura rotta),
## è forte state_amount_multiplier volte tanto (alterazioni Stato più forte e
## Scambio: "lo stato dura il doppio"; 1 = come sempre). Valgono anche sui
## numeri dell'elemento, quando la mossa non ha i suoi.
@export var state_seconds_multiplier: float = 1.0
@export var state_amount_multiplier: float = 1.0

@export_group("Più forte con lo stadio")
## Quanto è più forte a ogni stadio del mostro che la usa (indice 0 = stadio
## 1; x1 = come il file; vuoto = x1; oltre l'ultimo vale l'ultimo): raggio, larghezza,
## apertura e lunghezza del cono, durata, stordimento e velocità del
## risucchio crescono di tanto (MOSTRI.md, medusa: Transfix e Maelstrom più
## forti con lo stadio; tornata polipo, tornano come allo stadio 1). Lo
## applica la Squadra sulla copia in campo, insieme alle statistiche.
@export var stage_strength: PackedFloat32Array = PackedFloat32Array()

@export_group("Barriere")
## Passo M23: le barriere (MOSSE.md, sezione 4, "Le barriere": Rampart,
## Hedgehog). Una mossa con barrier_life > 0 alza una barriera che ferma solo
## i nemici (domatore, mostri e colpi la attraversano): chi la trova sulla
## sua strada si ferma e la colpisce finché si rompe, consumandone la vita
## come consumerebbe quella del domatore; élite compresi. Dura duration
## secondi di gioco, se non si rompe prima. Al lancio colpisce chi sta dove
## nasce (damage e lo stato del suo elemento), e l'orda spinge fuori chi ci
## è dentro. Un nemico spinto o trascinato contro la barriera si ferma lì.
## Muro (Rampart): si mira un cerchio; il muro sta nel punto mirato, di
## traverso alla mira (come una T), lungo 2 volte radius (segue l'Area).
## Anello (barrier_ring): di raggio radius attorno al punto mirato o, senza
## mira, attorno al mostro (Hedgehog); resta dove nasce.
@export var barrier_life: float = 0.0
## Quanto è spessa (unità): il muro, o la fascia dell'anello.
@export var barrier_thickness: float = 0.0
## Anello invece di muro (alterazione Forma del gesto Barriera: il muro
## diventa un anello).
@export var barrier_ring: bool = false
## Hedgehog: chi la colpisce prende, a ogni colpo, barrier_thorns volte il
## danno della mossa e lo stato del suo elemento (0 = non ferisce; il suo
## Scambio: 2).
@export var barrier_thorns: float = 0.0
## Finale del gesto Barriera: quando i nemici la rompono scoppia, e chi le sta
## attaccato (entro barrier_burst_reach unità dal bordo) prende barrier_burst
## volte il danno della mossa (0 = no). Se scade e basta, niente scoppio.
@export var barrier_burst: float = 0.0
@export var barrier_burst_reach: float = 0.0

@export_group("Evocazioni (passo M25)")
## Passo M25: le evocazioni (MOSSE.md, gesto 16: Sproutlings, Shadow Brood).
## Una mossa con summon_count > 0 evoca summon_count creature, che le tiene il
## sistema Evocazioni (scripts/systems/summons.gd): nessun colpo al lancio.
## Si mira un cerchio (centro a gittata attack_range, raggio radius, che segue
## l'Area): le creature nascono lì attorno e per duration secondi di gioco
## danno la caccia ai nemici dentro il cerchio, ognuna per conto suo; ogni
## summon_bite_seconds secondi mordono il nemico che toccano (hit_radius:
## quanto arriva il morso, segue l'Area) con damage e lo stato dell'elemento.
## Solo il primo morso fa reagire (è il colpo di lancio). Non sono nemici: non
## si possono colpire; finito il tempo spariscono tutte insieme. Con
## follows_tamer (la Forma di Sproutlings) il cerchio è attorno al domatore e
## lo segue.
@export var summon_count: int = 0
## Quante creature della stessa evocazione al massimo in campo insieme (quelle
## che nascono uccidendo si fermano lì). 0 = summon_count.
@export var summon_max: int = 0
## Sproutlings: ogni nemico ucciso da un morso fa nascere una creatura nuova
## dove è morto (fino a summon_max), che vive il tempo che resta agli altri.
@export var summon_multiply: bool = false
## Ogni quanti secondi di gioco morde una creatura.
@export var summon_bite_seconds: float = 0.0
## Quanto corre una creatura, in unità al secondo.
@export var summon_speed: float = 0.0
## Quanto è alta una creatura a schermo, in unità (solo da vedere).
@export var summon_size: float = 0.0
## Lo sprite delle creature (solo da vedere) e il suo colore (bianco = come lo
## sprite); il contorno ha il colore dell'elemento, come gli alleati.
@export var summon_sprite: Texture2D
@export var summon_tint: Color = Color.WHITE
## Se nello sprite la creatura guarda a destra (spento: a sinistra); a
## schermo si gira dalla parte dove corre.
@export var summon_faces_right: bool = false
## Shadow Brood: al lancio il domatore paga questa quota della sua vita
## massima (0.05 = il 5%), mai fino a morire (resta almeno 1). Non è un
## colpo: lo scudo non lo para. 0 = niente.
@export var tamer_life_cost: float = 0.0
## Evocazione, Forma: una creatura grande invece di tante piccole, alta
## summon_big volte tanto; il suo morso prende tutti i nemici nel cerchio di
## hit_radius x summon_big e fa il danno di tutte le piccole insieme
## (damage x summon_count). Non si moltiplica. 0 = no.
@export var summon_big: float = 0.0
## Evocazione, Finale: quando una creatura sparisce scoppia, e chi è entro
## summon_burst_size volte il suo morso (hit_radius; per quella grande anche
## x summon_big) prende summon_burst volte il danno di un suo morso, senza
## reazioni. 0 = no.
@export var summon_burst: float = 0.0
@export var summon_burst_size: float = 0.0
@export_group("Metallo (passo M27)")
## Le mosse e le alterazioni del passo M27 (Metallo). Come al passo M20, le
## misure sono "quante volte" un numero della mossa che segue già le
## statistiche (larghezza, danno), così crescono con Area e Potenza. La Scia
## del gesto dello scatto (Battering Ram) è trail_seconds del passo M26.
## Bayonet Charge, Scia: lo scatto lascia triboli lungo il percorso per
## caltrop_seconds secondi di gioco (0 = no); chi ci passa prende, al secondo,
## caltrop_damage volte il danno della mossa e lo stato del suo elemento (come
## Caltrops).
@export var caltrop_seconds: float = 0.0
@export var caltrop_damage: float = 0.0
## Bayonet Charge, Finale: dove lo scatto si ferma, quando il mostro ci
## arriva, lo stato del suo elemento a tutti quelli entro stop_state_radius
## volte la larghezza dello scatto, senza danno né segno (0 = no).
@export var stop_state_radius: float = 0.0
## Protezione del domatore (Ironclad, il suo Scambio): finché dura il
## domatore cammina più piano, di questa quota (0.3 = -30%; 0 = no).
@export var guard_slow: float = 0.0
## Coup de Grâce: se dopo il colpo il nemico ha meno di questa quota della sua
## vita massima, è finito subito (0 = no); sugli élite la soglia è
## execute_elite_below (più piccola: DESIGN.md, "Regole per gli effetti forti").
@export var execute_below: float = 0.0
@export var execute_elite_below: float = 0.0
## Coup de Grâce, Forma: con single_target colpisce, dentro l'area, il nemico
## con meno vita invece del più vicino al centro.
@export var weakest_target: bool = false
## Tripwire, Forma: invece di un filo solo, due fili lunghi uguali che si
## incrociano a metà strada fra il mostro e il punto mirato, aperti fra loro
## di wire_cross_degrees gradi (90 = una X; 0 = un filo solo).
@export var wire_cross_degrees: float = 0.0

@export_group("Corruzione (passo M28)")
## Passo M28: le mosse e le alterazioni della Corruzione (Contagion, Blight,
## Bloodlust, Wither). Il prezzo in vita del domatore dello Scambio di Wither
## è tamer_life_cost (gruppo "Evocazioni"): per una mossa che non evoca lo
## paga il combattimento al lancio.
## Wither: il colpo toglie in più max_hp_damage della vita massima del nemico
## (0.3 = il 30%), elite_max_hp_damage sugli élite (meno). 0 = niente.
@export var max_hp_damage: float = 0.0
@export var elite_max_hp_damage: float = 0.0
## Wither: sui corrotti quella parte di vita è tante volte più grande (1 = uguale).
@export var life_share_corrupted: float = 1.0
## Il prezzo di Blight (anche lo Scambio di Grave Burst): chi è preso e resta
## vivo corre haste_fraction più in fretta (0.3 = +30%) per haste_seconds
## secondi di gioco; un'area che resta lo rinnova a ogni scatto, così corre
## finché ci sta dentro. 0 = niente.
@export var haste_fraction: float = 0.0
@export var haste_seconds: float = 0.0
## Bloodlust: finché dura (duration) il domatore prende tamer_damage_taken di
## danno in più (0.3 = +30%). Il danno in più della squadra è il potenziamento
## (SQUAD_BOOST di Potenza). 0 = niente.
@export var tamer_damage_taken: float = 0.0
## Bloodlust, Finale: quando finisce il domatore recupera kill_heal della sua
## vita massima per ogni nemico ucciso intanto dalla squadra (0.005 = lo
## 0,5% a nemico). 0 = niente.
@export var kill_heal: float = 0.0
## Contagion, Finale: a ogni salto della catena, il nemico da cui
## parte prende chain_source_hit volte il danno della mossa (0 = niente).
@export var chain_source_hit: float = 0.0

@export_group("Le mosse riviste (passo N7)")
## Un Campo: al lancio non c'è un colpo a parte, ma solo il primo scatto
## dell'area che resta (damage_per_second). damage nel file è 0.
@export var no_launch_hit: bool = false
## Flare: se chi prende brucia già, torna tanto Focus. Una volta per lancio,
## e sempre meno di quello che è costata. Se intanto finisce uno che bruciava
## torna burning_focus_kill volte tanto.
@export var burning_focus: float = 0.0
@export var burning_focus_kill: float = 1.0
## Flame Lance: il danno cresce di pierce_growth per ogni nemico già
## attraversato, fino a pierce_growth_max in tutto (0.75 = +75%).
@export var pierce_growth: float = 0.0
@export var pierce_growth_max: float = 0.0
## Fan the Flames: fa crescere la bruciatura di chi brucia già, e su chi non
## brucia non fa niente.
@export var only_grows_burn: bool = false
## Lava Flow: a chi ci sta sopra e brucia già restano sempre almeno tanti
## secondi di bruciatura, quindi non si spegne finché non esce.
@export var burn_hold_seconds: float = 0.0
## Lava Flow: la linea scorre in avanti a tante unità al secondo di gioco
## invece di comparire tutta insieme (0 = no). Quando arriva in fondo, con
## flow_pool si raccoglie in un cerchio di raggio flow_pool volte la larghezza.
@export var flow_speed: float = 0.0
@export var flow_pool: float = 0.0
## Wildfire: il cerchio cresce di catch_growth per ogni nemico che cade lì
## dentro, fino a catch_growth_max in tutto (1 = il doppio).
@export var catch_growth: float = 0.0
@export var catch_growth_max: float = 0.0
## Powder Keg: se un'altra mossa del suo elemento tocca la carica prima del
## tempo, scoppia subito.
@export var sparks_early: bool = false
## Powder Keg: chi brucia prende in più tante volte il danno che la sua bruciatura
## doveva ancora fargli, tutto subito, e smette di bruciare (0 = no).
@export var eats_burn: float = 0.0
## Fa strong_bonus di danno in più (0.8 = +80%) a chi è già messo così; con
## strong_spends quello che lo indeboliva finisce (Water Jet, Downdraft...).
@export var strong_against: Strong = Strong.NONE
@export var strong_bonus: float = 0.0
@export var strong_spends: bool = false
## Ripple: il segno resta per tante reazioni; dalla seconda valgono metà.
@export var mark_uses: int = 1
## Rogue Wave: la spinta porta tutti nello stesso punto, a knockback_distance dal
## mostro, invece di spingere ognuno per conto suo.
@export var gathers: bool = false
## Downpour: la pioggia sta sopra un nemico e lo segue; se cade passa al più
## vicino. Bagna ognuno una volta sola. clouds: quante nuvole, su nemici diversi.
@export var follows_enemy: bool = false
@export var clouds: int = 1
## Boulder Toss: chi sta nel mezzo del cerchio (entro center_share del raggio)
## prende +center_bonus di danno (2 = +200%).
@export_range(0.0, 1.0) var center_share: float = 0.0
@export var center_bonus: float = 0.0
## Upheaval: lo sbilanciato che lascia fa cadere tante volte (gli élite la metà).
@export var unbalance_falls: int = 1
## Ground Pound: +leap_growth di danno per ogni unità di salto, fino a leap_growth_max.
@export var leap_growth: float = 0.0
@export var leap_growth_max: float = 0.0
## Sinkhole: chi è a terra dentro l'area ci resta finché l'area non finisce
## (gli élite per metà del tempo).
@export var holds_fallen: bool = false
## Crystal Shower: ogni cristallo che colpisce resta conficcato lodge_seconds
## secondi, al massimo lodge_max per nemico; quando il nemico cade scoppiano
## tutti e gli fanno lodge_damage l'uno.
@export var lodge_damage: float = 0.0
@export var lodge_max: int = 0
@export var lodge_seconds: float = 0.0
## Bramble Patch: l'area ferisce solo chi ci si muove dentro, anche spinto:
## damage_per_second è il danno per ogni unità di strada. Al lancio dà il segno e basta.
@export var hurts_walkers: bool = false
## Bramble Patch: resta tanti secondi in più per ogni altra mossa del suo
## elemento usata intanto, fino a longer_max.
@export var longer_with_element: float = 0.0
@export var longer_max: float = 0.0
## Fairy Ring: lo stato vale solo finché si sta dentro l'area.
@export var state_inside_only: bool = false
## Fairy Ring: ogni mostro ne tiene una sola; la nuova toglie la vecchia.
@export var one_per_monster: bool = false
## Flytrap: chi è preso resta chiuso finché la trappola non si riapre.
@export var holds_prey: bool = false
## Thorn Volley: colpi in più per ogni trappola, zona, muro o creatura della
## squadra, fino a extra_max.
@export var extra_per_thing: int = 0
@export var extra_max: int = 0
## Headwind: dentro l'area soffia il vento, da chi la lancia in fuori: chi ci
## cammina contro perde tanta parte della velocità (0.85 = quasi fermo) e si
## ferisce; chi sta fermo o va via no. Al lancio dà il segno e basta.
@export_range(0.0, 1.0) var wind_slow: float = 0.0
## Dust Devil: +crowd_growth di danno per ogni altro nemico preso insieme, fino
## a crowd_growth_max; damage_per_second ferisce finché il mulinello gira.
@export var crowd_growth: float = 0.0
@export var crowd_growth_max: float = 0.0
## Slipstream: se la linea dello scatto passa sul domatore, il mostro lo porta
## con sé fino in fondo; intanto nessuno lo colpisce.
@export var carries_tamer: bool = false
## Wind Shear: colpisce due volte chi ha almeno tanti stati diversi (0 = mai).
@export var twice_states: int = 0
## Backlash: finché dura si ricorda quanto danno è stato fermato a chi la porta (da
## qualunque scudo). Quando si rompe o finisce, i nemici entro payback_radius prendono
## damage: tutto se ha fermato almeno shield_share della sua vita, in proporzione se
## meno. Se non ha fermato niente, niente.
@export var pays_back: bool = false
@export var payback_radius: float = 0.0
## Come si vede lo scoppio (vuoto = l'onda di sempre).
@export var payback_sheet: VfxSheet
## Feast: ogni nemico già a terra che prende ridà tanta parte della vita massima
## (0.02 = il 2%), fino a fallen_heal_max per lancio, a chi sta peggio fra il
## mostro e il domatore. 0 = no.
@export var fallen_heal: float = 0.0
@export var fallen_heal_max: float = 0.0
## La vita va a tutti e due, invece che a chi sta peggio (la sua alterazione).
@export var fallen_heal_both: bool = false

@export_group("Mosse comuni")
## Prende l'elemento principale di chi la usa (type nel file è solo il ripiego).
@export var owner_element: bool = false
## A quale alleato si mira (NONE = ai nemici, come sempre). Arriva dovunque sia.
@export var ally_target: AllyTarget = AllyTarget.NONE
## Assalto: ognuno colpisce a modo suo. Chi combatte vicino (non dal Perimetro)
## corre addosso al nemico alla velocità dash_speed e colpisce quando arriva; gli
## altri tirano da dove sono. effect nel file è quello di chi tira.
@export var by_zone: bool = false
## Spallata: il mostro fa un passo avanti di tanto (unità, alla velocità dash_speed)
## verso dove punta; pull_in = chi prende lo tira verso di sé invece di spingerlo.
@export var step_forward: float = 0.0
@export var pull_in: bool = false
## Riparo: lo scudo assorbe danno per tanta parte della vita massima di chi lo
## porta, poi si rompe (0 = gli scudi di sempre). break_push: rompendosi spinge
## via di tanto chi è entro break_push_radius.
@export var shield_share: float = 0.0
@export var break_push: float = 0.0
@export var break_push_radius: float = 0.0
## Incoraggia: se chi è incoraggiato finisce un nemico la durata riparte.
@export var renews_on_kill: bool = false
## Lecca ferite: chi è curato si muove più in fretta di mend_haste (0.3 = +30%)
## per mend_haste_seconds secondi di gioco. Second Wind (SQUAD_BOOST): il domatore
## corre di più di mend_haste finché dura.
@export var mend_haste: float = 0.0
@export var mend_haste_seconds: float = 0.0
## Stuzzica: chi ha lo stato, cadendo, lo passa al nemico più vicino entro
## tante unità (segue l'Area; 0 = no).
@export var passes_state: float = 0.0
## TRAP che si riapre (reopen_seconds): quante volte scatta in tutto (0 = finché dura).
@export var trap_springs: int = 0

@export_group("Mosse a due scheletri")
## Pass the Torch: la fiamma che passa. La prossima mossa che ferisce di un altro mostro
## lascia anche lo stato del suo elemento (la bruciatura), forte flame_share volte;
## vale per tante mosse (0 = non passa niente).
@export var flame_uses: int = 0
@export var flame_share: float = 1.0
## Whetstone: affila i compagni in piedi più vicini (quanti: 0 = nessuno), o chi la usa
## con sharpen_self. Per duration secondi i loro colpi fanno danno pieno a chi resiste.
@export var sharpen_count: int = 0
@export var sharpen_self: bool = false
## Raccoglie qualcosa da chi colpisce: chi è già a terra (Stampede), chi sta sopra una
## cosa della squadra (Taproot), chi è corrotto, che smette di esserlo (Bloodletting).
## chi è indebolito, che lo resta (Nectar Theft), chi ha l'armatura rotta (Shrapnel).
## Ognuno vale reap_each, fino a reap_max per lancio.
enum Reap { NONE, FALLEN, OVER_THINGS, CORRUPTED, WEAKENED, ARMOR_BROKEN }
@export var reaps: Reap = Reap.NONE
@export var reap_each: float = 0.0
@export var reap_max: float = 0.0
## Cosa ne fa. HASTE: tanta corsa e velocità d'attacco in più per duration secondi, a
## tutti (domatore compreso) o ai mostri. HEAL: tanta vita massima a chi sta peggio, al
## domatore, o al mostro ferito peggio.
## NEXT_STRONGER: la prossima mossa di un altro mostro che ferisce vale tanto di più.
## FASTER_FOCUS: per duration secondi il Focus torna più in fretta di tanto. SPLINTERS: da
## ognuno cade un mucchio di schegge (shed_*); SPLINTERS_FLY: volano subito sui vicini.
enum ReapGift { HASTE_ALL, HASTE_MONSTERS, HEAL_WORST, HEAL_TAMER, HEAL_MONSTER, NEXT_STRONGER, FASTER_FOCUS, SPLINTERS, SPLINTERS_FLY }
@export var reap_gift: ReapGift = ReapGift.HASTE_ALL
## Live Wire: l'area che resta non ferisce e non segna: a chi ci passa lascia lo stato,
## una volta sola a testa.
@export var ground_state_only: bool = false
## Flotsam: le cose della squadra che tocca la seguono e si fermano in fondo; con
## carries_home tornano dal domatore.
@export var carries_things: bool = false
@export var carries_home: bool = false
## Hit and Run: dopo il colpo chi la usa va in riserva, e al suo posto entra un compagno.
## swap_boost: la prima mossa di chi entra vale tanto di più (0.4 = +40%);
## swap_recharge_times: quante volte più lunga è la ricarica del cambio.
@export var swaps_out: bool = false
@export var swap_boost: float = 0.0
@export var swap_recharge_times: float = 1.0
## Le schegge di Shrapnel: quanto restano, quanto è largo un mucchio, quanto feriscono
## per ogni unità di strada fatta lì sopra (o in un colpo solo, se volano) e come si vedono.
@export var shed_seconds: float = 0.0
@export var shed_radius: float = 0.0
@export var shed_damage: float = 0.0
@export var shed_sheet: VfxSheet
## Non manda mai a terra nessuno, nemmeno chi è debole o sbilanciato.
@export var never_fells: bool = false
## KNOCKBACK che tira (pull_in): chi arriva si ferma a tanto da chi lo tira, senza
## passargli attraverso (0 = fa tutta la strada).
@export var pull_gap: float = 0.0
## Flash Flood: l'area che resta rimette il suo segno a chi ci sta sopra, anche dopo una
## reazione: per tante reazioni a testa (0 = no). Non ferisce. pool_learns: prende
## l'elemento dell'ultima mossa che la tocca.
@export var refills_mark: int = 0
@export var pool_learns: bool = false
## Mud Pack, Crosswind (SHIELD): chi dà un colpo che lo scudo ferma resta con lo stato
## dell'elemento della mossa, e con lui chi è entro answer_radius da chi lo porta.
@export var answers_state: bool = false
@export var answer_radius: float = 0.0
## SHIELD: a tutti i mostri in campo invece che a uno.
@export var guards_squad: bool = false
## Jump Start: prende la carica dei nemici carichi entro takes_radius da chi la lancia
## (con takes_mates anche le scintille dei compagni). Ognuna dà tanta vita in più a chi si
## cura, fino a takes_max; da quickens_from in su le mosse di chi si cura sono pronte
## quickens secondi prima.
@export var takes_charge: float = 0.0
@export var takes_max: float = 0.0
@export var takes_radius: float = 0.0
@export var takes_mates: bool = false
@export var quickens: float = 0.0
@export var quickens_from: int = 3
## Scapegoat: per tanti secondi i nemici entro bait_radius attaccano lui invece del
## domatore; se cade restano fermi bait_pause secondi. bait_pair: anche il nemico più
## vicino a lui. Un élite non attira nessuno.
@export var bait_seconds: float = 0.0
@export var bait_radius: float = 0.0
@export var bait_pause: float = 0.0
@export var bait_pair: bool = false

@export_group("Il caso speciale che fa qualcosa")
## Chomp: se il nemico aveva lo stato del suo elemento glielo toglie, e per tanti secondi
## lo lasciano gli attacchi base del mostro (0 = no).
@export var chews_seconds: float = 0.0
## Boulder Toss: se proprio nel mezzo c'è uno sbilanciato il masso rotola avanti e colpisce
## anche il nemico dopo, entro tante unità.
@export var rolls_on: float = 0.0
## Coup de Grâce: le soglie se il nemico è indebolito (0 = le solite).
@export var execute_weakened: float = 0.0
@export var execute_elite_weakened: float = 0.0
## Battering Ram: chi è rallentato non si scansa, va con lui fino in fondo alla corsa.
@export var drags_slowed: bool = false
## Eye Beam: gli stati del primo nemico della fila passano anche all'ultimo.
@export var ferries_states: bool = false

@export_group("Riserva del mostro")
## La riserva di chi la usa (MonsterData.gauge: calore, anelli, sigilli). gauge_spend: quanto
## ne spende (0 = niente, -1 = tutta). gauge_needs: senza almeno tanta non si può lanciare.
## A riserva piena, in proporzione: danno, area e durata in più (1 = il doppio).
@export var gauge_spend: int = 0
@export var gauge_needs: int = 0
## Come si dice, da leggere: "spende tutto il calore".
@export var gauge_text: String = ""
@export var gauge_damage_bonus: float = 0.0
@export var gauge_area_bonus: float = 0.0
@export var gauge_seconds_bonus: float = 0.0
## I tre premi qui sopra valgono per ogni unità intera, non per la riserva piena.
@export var gauge_per_unit: bool = false
## Quanta ne dà a chi la usa; con gauge_over_seconds per quei secondi può andare oltre il
## massimo, fino a gauge_over in più, e la prossima mossa che la spende la spende tutta
## (Full Throttle). Passati i secondi quello che c'è in più si perde.
@export var gauge_gain: float = 0.0
@export var gauge_over: float = 0.0
@export var gauge_over_seconds: float = 0.0
## SCATTER (senza mira): un colpo a testa, sui nemici che dice picks entro radius dal domatore
## (Buried Bolt, Make a Wish). pick_count = quanti; 0 = uno per ogni unità della riserva che
## spende, e lo scrive la Squadra al lancio. hit_radius = quanto è grande ogni disegno.
@export var picks: Picks = Picks.NEAR_TAMER
@export var pick_count: int = 0
## Ogni nemico che prende riceve un seme di chi la usa, oltre a quelli della criniera; a riserva
## piena il domatore recupera questa parte di vita (Make a Wish).
@export var plants_seeds: bool = false
@export var full_heal: float = 0.0
## SHIELD di persona (Bodyguard): finché dura il mostro resta attaccato al domatore, fra lui e i
## nemici, e non attacca. answers_push: chi colpisce il domatore viene spinto via di tanto.
@export var guards_in_person: bool = false
@export var answers_push: float = 0.0
## Un cono senza mira: va dal mostro verso il domatore, cioè dietro di lui (Full Throttle).
@export var blows_behind: bool = false
## Va da sola su chi brucia di più, entro tante unità dal domatore (Heatseeker; 0 = si mira);
## se non brucia nessuno non parte. drinks_burn: spegne chi prende, e ogni nemico spento riempie di tanto la
## riserva. stays_seconds: quanto il mostro resta dov'è arrivato.
@export var seeks_burning: float = 0.0
@export var drinks_burn: float = 0.0
@export var stays_seconds: float = 0.0
## Un salto rasoterra: corre dritto verso il punto mirato, si ferma sul primo nemico che incontra
## e lì scoppia (Hothead). Gli ostacoli lo fermano.
@export var charges: bool = false
## Una barriera che è il mostro stesso (Hardheaded): va davanti al domatore, dalla parte mirata, e
## ci resta per tutta la durata. Non si rompe e non ferisce: chi ci sbatte contro prende gli stati
## della mossa.
@export var wall_in_person: bool = false
## Più danno a un élite che sta caricando un attacco (Head-On; 2 = il doppio), e se lo ferma.
@export var charging_multiplier: float = 1.0
@export var stops_attack: bool = false
## Quello che il colpo costa a chi lo dà, in parte della sua vita massima (Head-On alterata).
@export var self_harm: float = 0.0
## La zavorra che spende resta a terra, sparsa nell'area, per tanti secondi (Ballast Drop).
@export var scrap_seconds: float = 0.0
## Richiama i pezzi a terra di chi la usa: tornano da lui, e ognuno ferisce di tanto chi
## attraversa (Lodestone).
@export var recall_damage: float = 0.0
## PULL: tira verso chi la usa, che intanto resta dov'è, e non verso il punto mirato.
@export var pulls_to_self: bool = false
## Le prede che ha negli artigli cadono dove atterra, e prendono tante volte il danno del colpo
## (Talon Drop); oppure le divora, e ognuna ridà tanto Focus, mai più del costo (Grim Visage).
@export var prey_damage: float = 0.0
@export var prey_focus: float = 0.0
## Con Trapianto si dà anche a un compagno (il domatore = parte come sempre): per tanti secondi
## quello che colpisce resta corrotto (Spare Gill).
@export var graft_seconds: float = 0.0
## La cura vale tanto in più per ogni unità che manca alla riserva di chi la usa (0.8 = +80%, Gill Tide).
@export var heal_per_missing: float = 0.0
## La bruciatura che mette è già cresciuta di tanti passi (Fire Lily).
@export var burn_head_start: int = 0
## SCATTER: a riserva piena ne prende tanti; con meno, in proporzione fra pick_count e questi (Hair
## Trigger; 0 = sempre pick_count).
@export var pick_full: int = 0
## Shedding Bolt: un salto della catena per ogni unità di riserva che spende. chain_returns: se
## finiscono i nemici torna indietro e ripassa; dalla seconda volta fa chain_return_share del danno.
@export var gauge_jumps: bool = false
@export var chain_returns: bool = false
@export var chain_return_share: float = 0.5
## Il collare di chi la usa resta aperto tanti secondi, verso dove ha mirato (Frill Fright).
@export var opens_seconds: float = 0.0
## Mentre parte, chi la usa fa un giro di corsa attorno al domatore (Corona Dash).
@export var laps_tamer: bool = false
## Lo scatto è una planata: sopra i nemici e gli ostacoli, a questa altezza (Updraft Glide).
@export var glide_height: float = 0.0
## Il secondo occhio del cavalluccio: la mossa parte anche verso eye_at (una linea in più, o un
## cerchio in più).
@export var second_eye: bool = false
## Hoist: si mira due volte, prima il nemico e poi dove lanciarlo, al massimo a hurl_range da lui.
## Un élite vola la metà, e fa hurl_falls passi verso la caduta.
@export var hurl_range: float = 0.0
@export var hurl_falls: int = 0
## Chi sta sotto, entro hurl_radius da dove cade, resta stordito tanti secondi (alterazione).
@export var hurl_stun: float = 0.0
@export var hurl_radius: float = 0.0
## Clay Cast: lascia lo stato dell'elemento dell'ultima impronta di chi la usa, e per le reazioni è una
## mossa di quell'elemento. Senza impronte resta la sua.
@export var casts_print: bool = false
## Puff Up: la riserva di chi la usa va al massimo e per tanti secondi non cala; la spinta è piena se
## era a zero, e swell_least di quella se era già piena.
@export var swell_seconds: float = 0.0
@export var swell_least: float = 0.2
## BALLOON (Hot Air): bounces rimbalzi, più bounces_each per ogni unità di riserva, ognuno sul nemico
## più vicino che non ha ancora preso, entro bounce_reach; finiti quelli può riprenderli.
@export var bounces: int = 0
@export var bounces_each: int = 0
@export var bounce_reach: float = 0.0
## Full Bloom: i mucchietti diventano fiori per tanti secondi. Chi ci passa ne coglie uno: tanta parte
## della vita al domatore, o a un mostro.
@export var bloom_seconds: float = 0.0
@export var bloom_tamer: float = 0.0
@export var bloom_monster: float = 0.0
## RALLY (Follow the Leader): i mostri corrono sulla preda, attaccano più in fretta di tanto (0.5 = +50%) e
## ogni colpo vale rally_worth punti di odore.
@export var rally_haste: float = 0.0
@export var rally_worth: float = 1.0
## Crunch Time: va da sola sulla preda di chi la usa; se la finisce, la prossima parte con tanto odore.
@export var seeks_prey: bool = false
@export var prey_head_start: int = 0
## Big Mouth: chi è preso resta a imboccare chi la usa per tanti secondi; un élite di meno.
@export var fool_seconds: float = 0.0
@export var fool_elite_seconds: float = 0.0
## Empty Nest: gli ingannati di chi la usa volano a ventaglio per la gittata, e feriscono chi incontrano.
## Un élite non vola: prende fling_elite volte il danno.
@export var flings_fooled: bool = false
@export var fling_elite: float = 1.0
## Deep Dive, Hall of Mirrors: va da sola sul banco di chi la usa, ed è grande quanto lui.
@export var seeks_shoal: bool = false
## crowd_growth: quanti nemici vale un élite.
@export var crowd_elite: int = 1
## Hall of Mirrors: per duration secondi le mosse dei compagni che feriscono lì dentro colpiscono una
## seconda volta, con questa parte del danno; chi c'è dentro si stringe verso il centro.
@export var mirror_share: float = 0.0
## Pins and Needles: quanti aculei pianta a testa (allo stadio 1 quills_small).
@export var plants_quills: int = 0
@export var quills_small: int = 0
## Bolt from the Blue: quanto più male per ogni aculeo, e quante volte tanto su chi ne ha di più.
@export var quill_bonus: float = 0.0
@export var quill_first: float = 1.0
## Spotlight: chi è preso vaga a caso, piano, e non attacca. lit_area = quante volte è più largo il
## cerchio se la luce di chi la usa è accesa.
@export var dazzle_seconds: float = 0.0
@export var dazzle_elite_seconds: float = 0.0
@export var lit_area: float = 1.0
## Lights Out: quanti ne prende se la luce è spenta (accesa: pick_count).
@export var dark_picks: int = 0
## Hot Pursuit (CHASE).
@export var chase_least: int = 0
@export var chase_most: int = 0
@export var chase_first: float = 0.0
@export var chase_last: float = 0.0
@export var chase_reach: float = 0.0
## Burnout: quante volte vale il danno a riserva piena e a riserva vuota, quanto è più larga l'area a
## riserva vuota (0.5 = +50%), e fin dove la riempie dopo (0.8 = quasi piena).
@export var tired_least: float = 0.0
@export var tired_most: float = 0.0
@export var tired_area: float = 0.0
@export var refills_to: float = 0.0
## Deep Breath: vale per i compagni e non per le mosse di chi la usa; a riserva piena ognuno di loro ha
## subito pronta la mossa che aspetta di più.
@export var boost_others_only: bool = false
@export var full_readies: bool = false
## Eye of the Storm (un WARD con ring_hole): l'anello segue il domatore, e trascina in tondo chi c'è dentro
## a questa velocità. Un élite rallenta e basta.
@export var whirl_speed: float = 0.0
## Bone to Pick: un élite che cade ancora corrotto da questa mossa vale di più (GaugeData.marked_worth).
@export var marks_trophy: bool = false
## Bare Bones.
@export var bones_tamer: int = 0
## All Wrapped Up: chi è preso resta chiuso in un bozzolo (gli élite rallentano).
@export var wraps: bool = false
## Cutting Edge: apre i bozzoli, e da ogni nemico che cade esce una farfalla che per tanti secondi taglia
## chi ha vicino, con questa parte del danno.
@export var butterfly_seconds: float = 0.0
@export var butterfly_share: float = 0.0
## Ringside: il più grosso fra chi prende diventa il rivale di chi la usa, e brucia; gli altri, al più tanti,
## fanno il cerchio e restano a guardare per tanti secondi. Un colpo non li sveglia, gli élite non guardano.
@export var watch_seconds: float = 0.0
@export var watch_most: int = 0
## Face the Music: chi resta con meno di questa parte della vita scappa per terror_seconds.
@export var flees_below: float = 0.0
## Punch-Drunk: quante bolle lascia, e per quanti secondi chi le ha barcolla e ne passa una a chi urta (un
## élite no).
@export var plants_bubbles: int = 0
@export var reels_seconds: float = 0.0
## Break New Ground: sul solco lascia tanti sassi in fila.
@export var digs_stones: int = 0
## Il secondo sasso, o la seconda bolla, sullo stesso nemico fa questa parte (No Stone Unturned, Burst Your Bubble).
@export var again_share: float = 1.0
## Thorn in the Side: per tanti secondi, ogni volta che quel nemico attacca si fa tanto danno e resta indebolito.
## Quando cade la spina passa al più grosso entro thorn_reach.
@export var thorn_seconds: float = 0.0
@export var thorn_damage: float = 0.0
@export var thorn_reach: float = 0.0
## Heads or Tails: mentre brucia la miccia, i nemici entro tanto da chi la usa corrono da lui.
@export var lure_radius: float = 0.0
## Fly-by-Night: la scia che lascia è nera, larga tante volte e dura tanti secondi; chi c'è dentro non vede.
@export var dark_wake_seconds: float = 0.0
@export var dark_wake_width: float = 1.0
## Hook, Line and Sinker: per tanti secondi un filo va anche al nemico preso, che guarda solo l'esca; quando cade
## il filo salta al più grosso entro wire_reach.
@export var wire_seconds: float = 0.0
@export var wire_reach: float = 0.0
## Bigger Fish to Fry: i fili frustano verso il bersaglio e gli portano vicino chi trovano; per ognuno il morso fa
## tanto di più, e se il bersaglio cade ne morde uno più grosso, entro tanto, una volta sola.
@export var wire_bonus: float = 0.0
@export var next_bite_reach: float = 0.0
## Scratch the Surface: quante scaglie gratta via a chi prende.
@export var scrapes: int = 0
## Get the Ball Rolling: ogni rimbalzo va al nemico nudo più vicino, entro tanto.
@export var roll_reach: float = 0.0
## Lead by the Nose, Straight to the Point: chi è preso resta subito forato.
@export var opens_holes: bool = false
## Lead by the Nose: per tanti secondi cammina verso il secondo punto mirato, al più a tanto da lì; gli altri entro
## lead_room si scostano. Un élite non cammina: resta fermo lead_elite secondi.
@export var lead_seconds: float = 0.0
@export var lead_range: float = 0.0
@export var lead_room: float = 0.0
@export var lead_elite: float = 0.0
## Straight to the Point: tante volte il danno a chi era già forato, che va a terra; se era un élite, rifà la strada
## all'indietro, una volta.
@export var holed_damage: float = 1.0
@export var holed_returns: bool = false
## Joined at the Hip: quanti ne lega, per quanto, e che parte del danno di uno arriva agli altri.
@export var ties: int = 0
@export var tie_seconds: float = 0.0
@export var tie_share: float = 0.0
## Quanta vita costa: in parte di quella massima, o di quella che ha adesso; e quanto è più forte pagando una vita
## intera.
@export var life_price: float = 0.0
@export var life_paid: float = 0.0
@export var life_bonus: float = 0.0
## Off with Her Head: dove cade ogni colpo nasce un pezzo, anche oltre il massimo.
@export var births_pieces: bool = false
## Daylight Robbery: copia in gola gli stati di chi tocca; ruba l'attacco a un élite che carica, al più ogni tanti
## secondi; e porta al domatore gli oggetti che trova sulla strada.
@export var steals_states: bool = false
@export var robs_every: float = 0.0
@export var carries_loot: bool = false
## Cough It Up: chi è preso prende anche tutti gli stati che ha in gola.
@export var spits_states: bool = false
## Take the Plunge: va da sola sulla campana di chi la usa, che poi si rompe: chi è entro bell_wave è spinto via di
## bell_push. Senza campana vale bell_missing.
@export var seeks_bell: bool = false
@export var bell_wave: float = 0.0
@export var bell_push: float = 0.0
@export var bell_missing: float = 1.0
## Swallow Whole: quanto è più largo l'anello con la marea che scende, e quanta vita ridà a domatore e mostri con
## quella che sale. Il morso cresce con chi raccoglie (crowd_growth); l'anello ci mette swallow_seconds a chiudersi.
@export var tide_wide: float = 1.0
@export var tide_heal: float = 0.0
@export var swallow_seconds: float = 0.0
## Castles in the Air: lancia il castello: dove cade ne resta in piedi il primo piano. Senza vale sand_missing.
@export var throws_castle: bool = false
@export var sand_missing: float = 1.0
## Bite the Dust: per aria non fa atterrare chi la usa, e la fila può andare avanti di tante teste. Un élite resta
## abbagliato dazzle_elite_seconds al più ogni dazzle_elite_every.
@export var keeps_row: bool = false
@export var row_more: int = 0
@export var dazzle_elite_every: float = 0.0
## By Leaps and Bounds: da dove cade la fila riparte, coi rimbalzi che aveva.
@export var restarts_row: bool = false
## Pearls Before Swine: quanti ne tiene per aria, e ogni quanti presi la perla si carica di uno.
@export var hangs: int = 0
@export var hangs_each: int = 0
## Come Full Circle: quanto resta per aria chi è dentro la figura, e quante volte vale il suo danno la caduta.
@export var slam_seconds: float = 0.0
@export var slam_share: float = 1.0
## High Five: quante mosse del compagno portano più e meno.
@export var five_uses: int = 0
## Opposites Attract: quante volte il colpo di lancio vale lo scontro di due opposti.
@export var clash_share: float = 0.0
## With Open Arms: quanti ne tiene la rete.
@export var net_holds: int = 0
## Bite Off More Than You Can Chew: quanto cresce ogni morso dopo il primo, quante volte valgono i regali se chi è
## morso cade, e per quanto le bocche restano piene se no.
@export var bite_growth: float = 0.0
@export var gift_times: float = 1.0
@export var full_seconds: float = 0.0
## Il nome del conto (Feat o Goal) in cui finisce ogni nemico a cui lascia uno stato che non aveva.
@export var tally: StringName = &""

@export_group("Presagio")
## Il presagio della falena (HordeOmens). omens: quanti ne lascia su ognuno che prende.
## is_glance: conta come un'occhiata, cioè ne lascia uno se la usa chi ha questa meccanica
## (Evil Eye). fulfils_omens: li fa avverare; colpisce chi ne ha, dovunque sia, e ogni
## presagio è uno strato di bruciatura. Se nessuno ne ha non si può lanciare.
@export var omens: int = 0
@export var is_glance: bool = false
@export var fulfils_omens: bool = false

## L'alleato scelto per il lancio in coda (ALLY_NONE = nessuno): lo mette la
## Squadra sulla copia in campo alla conferma. Non si salva.
var ally: int = ALLY_NONE
## Dove guarda adesso il secondo occhio (INF = non c'è): lo tiene aggiornato la Squadra.
var eye_at: Vector2 = Vector2.INF
## Lead by the Nose: dove va chi è menato per il naso in questo lancio (INF = resta dov'è).
var lead_to: Vector2 = Vector2.INF
## Cough It Up: gli stati che la fregata ha in gola in questo lancio.
var spat: Array[TypeData] = []
## Se la luce di chi la usa è accesa adesso (lucciola): la mette la Squadra al lancio.
var is_lit: bool = false
## Se la marea di chi la usa sta salendo (megattera): la mette la Squadra al lancio.
var tide_rises: bool = false
## Come Full Circle: i punti del giro della perla, da chi la lancia (li tiene aggiornati la Squadra), e quanti giri fa.
var circuit: PackedVector2Array = PackedVector2Array()
var laps: int = 1
## Le impronte di chi la usa, dalla più vecchia: le tiene aggiornate la Squadra.
var prints: Array[PrintMark] = []
## Due manate: il secondo stato che lascia Clay Cast in questo lancio (null = nessuno).
var second_cast: TypeData
## Souvenir: gli elementi delle ossa di chi la usa, in questo lancio (vuoto = solo il suo).
var souvenirs: Array[TypeData] = []
## All Wrapped Up: la seta di chi la usa. Esce diverso: quanto rompe l'armatura in questo lancio, e per quanto.
var silk: GaugeData
var cracks: Vector2 = Vector2.ZERO
## I colpi in più che ha adesso (extra_per_thing); li conta il combattimento.
var extra_hits: int = 0
## Il file da cui viene questa copia per la run (lo mette la Squadra sulle sue
## copie); vuoto per il file stesso. Non si salva. Serve a riconoscere la
## tecnica di un'impresa (per esempio "uccidere N nemici col Colpo al cuore")
## quando i segnali portano la copia in campo.
var origin: TechniqueData
## L'Affinità del mostro che la porta (1 = la media) e quanto fa durare di più
## gli stati che non possono essere più forti: le mette la Squadra sulla copia
## in campo. Non si salvano.
var affinity: float = 1.0
var affinity_time: float = 1.0
## Colpi legati: di quanto è cresciuta per il lancio in corso (1 = niente; lo
## mette la Squadra e lo toglie subito dopo). Serve a chi legge le misure più
## tardi: le trappole che scoppiano e la tempesta d'aghi.
var launch_growth: float = 1.0
## Assolo: se in coda ci sono solo mosse così, il loro carattere vale in ogni posto.
var keeps_character: bool = false
## Colpi legati: solo sulle copie dell'anteprima, come sarà il suo lancio.
var forecast: LaunchForecast


## Se va da sola nel punto eye_at, che tiene aggiornato la Squadra: la preda, o il banco.
func goes_to_eye() -> bool:
	return seeks_prey or seeks_shoal or seeks_bell and eye_at.is_finite()


## Se cambia quello che fanno i nemici: li inganna o li abbaglia (HordeWiles).
func changes_minds() -> bool:
	return fool_seconds > 0.0 or dazzle_seconds > 0.0


## Vero se lo scatto da a a b passa sul domatore e se lo porta via.
func takes_tamer(tamer: Vector2, a: Vector2, b: Vector2) -> bool:
	if not carries_tamer or a.distance_squared_to(b) < 0.01:
		return false
	return Geometry2D.get_closest_point_to_segment(tamer, a, b).distance_to(tamer) <= width * 0.5 + CARRY_REACH


## La tecnica del file: questa, o quella da cui è stata copiata.
## Vero se la mossa è fisica (la para la Difesa), falso se è magica (la para
## la Difesa magica). Vedi damage_class.
func is_physical() -> bool:
	match damage_class:
		DamageClass.PHYSICAL:
			return true
		DamageClass.MAGICAL:
			return false
		_:
			return move_kind == MoveKind.BODY


func source_file() -> TechniqueData:
	return origin if origin != null else self


## Quanto è più forte allo stadio stage (0 = il primo) del suo mostro: vedi
## stage_strength (1 = come il file).
func stage_factor(stage: int) -> float:
	if stage < 0 or stage_strength.is_empty():
		return 1.0
	var factor: float = stage_strength[mini(stage, stage_strength.size() - 1)]
	return factor if factor > 0.0 else 1.0


## L'elemento della mossa in mano al mostro monster allo stadio stage (0 = il
## primo): per le mosse del corpo quello della sua parte del corpo (MOSSE.md,
## "Catalogo del corpo"), per le altre type. Senza mostro, type.
func element_in(monster: MonsterData, stage: int) -> TypeData:
	if move_kind == MoveKind.BODY and monster != null:
		var held: BodyPart = body_part
		if other_body_part != BodyPart.NONE and not monster.has_body_part(stage, body_part) and monster.has_body_part(stage, other_body_part):
			held = other_body_part
		var part_type: TypeData = monster.body_part_type(stage, held)
		if part_type != null:
			return part_type
	if owner_element and monster != null and monster.primary_type != null:
		return monster.own_element(stage)
	return type


## Come la lancia un mostro della zona zone (by_zone): di corsa addosso, o l'effetto del file.
func effect_from(zone: MonsterData.Zone) -> Effect:
	return Effect.LEAP_AND_BURN if by_zone and zone != MonsterData.Zone.PERIMETER else effect


## La mossa com'è in mano al mostro allo stadio stage (0 = il primo): col suo elemento e, se cambia
## secondo come combatte, il suo modo. Una copia, o lei stessa se non cambia niente.
func fitted_to(monster: MonsterData, stage: int) -> TechniqueData:
	var element: TypeData = element_in(monster, stage)
	var way: Effect = effect_from(monster.zone)
	if element == type and way == effect:
		return self
	var copy: TechniqueData = duplicate() as TechniqueData
	copy.origin = source_file()
	copy.type = element
	copy.effect = way
	return copy


## Se fa danno ai nemici, adesso o dopo (Pass the Torch: solo queste portano la fiamma).
func hurts() -> bool:
	return (damage > 0.0 or damage_per_second > 0.0) and effect != Effect.SHIELD


## Se affila qualcuno.
func sharpens() -> bool:
	return sharpen_self or sharpen_count > 0


## Vero se quanto è grande lo decide la riserva (Fire Lily): il disegno lo manda il
## combattimento, con la misura di quel lancio.
func grows_with_gauge() -> bool:
	return (gauge_area_bonus > 0.0 or tired_area > 0.0) and (shape == Shape.NO_AIM or shape == Shape.CIRCLE) and effect == Effect.DAMAGE


## Se il suo danno dipende da quello che il mostro ha da parte (la mira dice quanto
## farebbe adesso).
func spends_reserve() -> bool:
	return spends_ardor or spends_heartbeat or spends_burrow_charge or sates_hunger or strips_brambles or battery_damage_bonus > 0.0 or gauge_damage_bonus > 0.0


## Se quello che lascia dura di più con l'Affinità di chi la lancia.
func lasts_with_affinity() -> bool:
	return sharpens() or refills_mark > 0


## Se il suo colpo ha una regola in più da portare all'orda (AttackInfo.twist).
func twists() -> bool:
	return pull_gap > 0.0 or bait_seconds > 0.0 or chews_seconds > 0.0 or rolls_on > 0.0 or drags_slowed or ferries_states


func has_skeleton(skeleton: Skeleton) -> bool:
	return skeletons & skeleton != 0


## Due scheletri insieme.
func is_mixed() -> bool:
	return skeletons & (skeletons - 1) != 0


## Se sposta i nemici: li spinge, li tira o li trascina.
func moves_enemies() -> bool:
	return knockback_distance > 0.0 or pull_speed > 0.0 or grab_count > 0


## Se lascia a terra un'area su cui i nemici camminano.
func leaves_ground() -> bool:
	return bramble_seconds > 0.0 or duration > 0.0 and effect in [Effect.DAMAGE_AND_BURN, Effect.DASH_AND_BURN, Effect.DASH_TO_TAMER, Effect.RAIN]


## Se lascia uno stato che non sia l'armatura rotta.
func leaves_other_state() -> bool:
	var probe: AttackInfo = AttackInfo.new()
	fill_states(probe)
	return maxf(maxf(maxf(probe.burn_seconds, probe.slow_seconds), maxf(probe.unbalance_seconds, probe.weaken_seconds)), maxf(maxf(probe.confuse_seconds, probe.charge_seconds), maxf(probe.corrupt_seconds, probe.terror_seconds))) > 0.0


## Se potenzia la squadra per un po' di secondi.
func boosts_for_a_while() -> bool:
	return duration > 0.0 and (effect in [Effect.STAT_BOOST, Effect.SQUAD_BOOST] and not (is_equal_approx(boost_multiplier, 1.0) and is_equal_approx(recharge_speed, 1.0)) or sharpens())


## Se trovando il segno di un altro elemento fa scattare la reazione: colpisce, disturba,
## sposta o resta a terra, e lascia il suo segno (scudi, cure e potenziamenti no).
func can_start_reactions() -> bool:
	return type != null and leaves_mark and not helps_ally() \
			and skeletons & (Skeleton.STRIKE | Skeleton.HARM | Skeleton.MOVE | Skeleton.FIELD) != 0


## Fin dove può arrivare a prendere qualcuno, da chi la lancia.
func full_reach() -> float:
	return attack_range + (radius if shape in [Shape.CIRCLE, Shape.NO_AIM] else 0.0)


## Vero se si mira un alleato e non i nemici.
func helps_ally() -> bool:
	return ally_target != AllyTarget.NONE


## Lo stato che questa mossa lascia: quello del suo elemento (type), o NONE se
## non ne lascia (leaves_element_state spento, o elemento senza stato).
## Passo M23: la barriera alzata da un mostro in origin che mira in a, con
## raggio radius (già cresciuto con l'Area e i bonus del lancio): l'anello
## attorno ad a, o il muro centrato in a e di traverso alla mira. Lo usano il
## combattimento e AttackEffects, così ostacolo e disegno coincidono.
func barrier_at(origin: Vector2, a: Vector2, radius: float) -> BarrierInfo:
	var info: BarrierInfo = BarrierInfo.new()
	info.ring = barrier_ring
	info.center = a
	info.thickness = barrier_thickness
	if barrier_ring:
		info.radius = radius
	else:
		info.half_length = radius
		var aim: Vector2 = a - origin
		info.direction = aim.normalized().orthogonal() if aim.length_squared() > 0.0001 else Vector2.RIGHT
	return info


## I due capi della riga di A Line in the Sand, mirata in a da origin: di traverso a chi la traccia.
func line_at(origin: Vector2, a: Vector2, half: float) -> PackedVector2Array:
	var aim: Vector2 = a - origin
	var along: Vector2 = aim.normalized().orthogonal() if aim.length_squared() > 0.0001 else Vector2.RIGHT
	return PackedVector2Array([a - along * half, a + along * half])


func element_state() -> TypeData.ElementState:
	if not leaves_element_state or type == null:
		return TypeData.ElementState.NONE
	return type.element_state


## I colpi in più con tante cose della squadra sul campo.
func extra_for(things: int) -> int:
	return mini(things * extra_per_thing, extra_max)


## Mette sul colpo attack gli stati di questa mossa: quello del suo elemento
## (coi numeri della mossa o, se non li ha, con quelli dell'elemento) e il
## terrore delle mosse di controllo. damage_scale moltiplica il danno della
## bruciatura (bonus di raffica, classe, passiva). Lo usano il
## combattimento (colpo di lancio) e la squadra (aghi di Needlestorm). forced: anche
## se la mossa di suo lascia solo il segno (le alterazioni che danno lo stato).
func fill_states(attack: AttackInfo, damage_scale: float = 1.0, forced: bool = false) -> void:
	var seconds: float = type.state_seconds if type != null else 0.0
	var amount: float = type.state_amount if type != null else 0.0
	# Stato più forte e Scambio (alterazioni): più lungo o più forte.
	var longer: float = state_seconds_multiplier
	var stronger: float = state_amount_multiplier
	# L'Affinità di chi la lancia: ogni stato migliora in una cosa sola, o è più
	# forte o dura di più. Carico e corrotto li fa più forti l'orda.
	attack.affinity = affinity
	var steady: float = longer * affinity_time
	match type.element_state if forced and type != null else element_state():
		TypeData.ElementState.BURN:
			attack.burn_damage_per_second = (burn_damage_per_second if burn_damage_per_second > 0.0 else amount) * damage_scale * stronger * affinity
			attack.burn_seconds = (burn_seconds if burn_seconds > 0.0 else seconds) * longer
			# Solo il colpo di una tecnica di Fuoco fa crescere la bruciatura.
			attack.burn_grows = true
			attack.burn_growth_steps = maxi(burn_growth_steps, 1)
			attack.only_grows_burn = only_grows_burn
		TypeData.ElementState.SLOW:
			attack.slow_fraction = MonsterStatsConfig.stronger_share((slow_fraction if slow_fraction > 0.0 else amount) * stronger, affinity)
			attack.slow_seconds = (slow_seconds if slow_seconds > 0.0 else seconds) * longer
		TypeData.ElementState.UNBALANCED:
			attack.unbalance_seconds = (unbalance_seconds if unbalance_seconds > 0.0 else seconds) * steady
		TypeData.ElementState.WEAKENED:
			attack.weaken_fraction = MonsterStatsConfig.stronger_share((weaken_fraction if weaken_fraction > 0.0 else amount) * stronger, affinity)
			attack.weaken_seconds = (weaken_seconds if weaken_seconds > 0.0 else seconds) * longer
			if state_inside_only:
				attack.weaken_seconds = INSIDE_SECONDS
		TypeData.ElementState.CONFUSED:
			attack.confuse_seconds = (confuse_seconds if confuse_seconds > 0.0 else seconds) * steady
		TypeData.ElementState.CHARGED:
			attack.charge_seconds = (charge_seconds if charge_seconds > 0.0 else seconds) * longer
		TypeData.ElementState.ARMOR_BROKEN:
			if state_inside_only:
				longer = INSIDE_SECONDS / maxf(armor_break_seconds if armor_break_seconds > 0.0 else seconds, 0.01)
			attack.armor_break_bonus = (armor_break_bonus if armor_break_bonus > 0.0 else amount) * stronger * affinity
			attack.armor_break_seconds = (armor_break_seconds if armor_break_seconds > 0.0 else seconds) * longer
		TypeData.ElementState.CORRUPTED:
			attack.corrupt_seconds = (corrupt_seconds if corrupt_seconds > 0.0 else seconds) * longer
	# Face the Music: scappa solo chi resta con poca vita (HordeRivals).
	attack.terror_seconds = terror_seconds if flees_below <= 0.0 else 0.0
	attack.burn_hold_seconds = burn_hold_seconds * affinity_time


## Se non ferisce nessuno, nemmeno un po' alla volta (Lesto della falena).
func is_harmless() -> bool:
	return damage <= 0.0 and damage_per_second <= 0.0 and max_hp_damage <= 0.0 and summon_count <= 0 and not fulfils_omens \
			and element_state() != TypeData.ElementState.BURN


## Se al lancio colpisce qualcuno: scudi, potenziamenti, trappole, evocazioni,
## barriere, esche, aghi e ritorno no (nei colpi legati non legano e non
## spezzano).
func strikes_at_launch() -> bool:
	if barrier_life > 0.0 or summon_count > 0:
		return false
	# Hot Spring: se non scotta, cura e basta.
	if effect == Effect.HEAL_AND_SCALD and damage <= 0.0 and duration > 0.0:
		return false
	return not effect in [Effect.STAT_BOOST, Effect.NEEDLE_STORM, Effect.SQUAD_BOOST, Effect.HEARTBEAT_RUSH, Effect.DECOY, Effect.SHIELD, Effect.REWIND, Effect.TRAP, Effect.MEND, Effect.RALLY, Effect.BONES, Effect.SAND_LINE, Effect.HIGH_FIVE]


## Se al lancio evoca creature nel punto mirato (il combattimento manda
## summon_requested): una barriera viene prima.
func summons_at_point() -> bool:
	return summon_count > 0 and barrier_life <= 0.0


const STONES_SECONDS: float = 0.4  # quanto ci mettono i sassi di No Stone Unturned, più o meno


## Fra quanti secondi di gioco arriva il colpo di lancio, partendo da origin
## verso target: i salti e gli scavi quando il mostro arriva, gli scoppi a
## tempo quando finisce la miccia, gli altri subito (0). Sono i tempi che usa
## CombatSystem.
func landing_seconds(origin: Vector2, target: Vector2) -> float:
	match effect:
		Effect.LEAP_AND_BURN, Effect.BURROW, Effect.CHASE:
			return maxf(origin.distance_to(target) / dash_speed if dash_speed > 0.0 else 0.0, swallow_seconds)
		Effect.DAMAGE:
			if shape == Shape.CIRCLE or shape == Shape.NO_AIM:
				return maxf(fuse_seconds, 0.0)
		Effect.STONES:
			return STONES_SECONDS
	return 0.0


## Dove colpisce un colpo su un punto mirato in a, lanciato da origin, con
## raggio radius: il punto stesso o, con la Forma a triangolo
## (split_strikes), i centri dei colpi attorno a lui, a split_spread volte il
## raggio (il primo dalla parte opposta al mostro). Lo usano il combattimento
## e AttackEffects, così colpi e disegno stanno negli stessi punti.
func strike_points(origin: Vector2, a: Vector2, radius: float) -> PackedVector2Array:
	if second_eye and eye_at.is_finite():
		# Il secondo occhio: un altro colpo dove guarda lui, fin dove la mossa arriva.
		return PackedVector2Array([a, origin + (eye_at - origin).limit_length(attack_range)])
	if split_strikes < 2:
		return PackedVector2Array([a])
	var away: Vector2 = a - origin
	away = away.normalized() if away.length_squared() > 0.0001 else Vector2.RIGHT
	var points: PackedVector2Array = PackedVector2Array()
	for k: int in split_strikes:
		points.append(a + away.rotated(TAU * k / split_strikes) * radius * split_spread)
	return points


## Le linee di un colpo in linea da a a b, larga width: una sola o, con la
## Forma a ventaglio (fan_lines), tante girate attorno ad a, aperte in tutto
## fan_degrees gradi. Quelle di lato partono dove si staccano da quella di
## mezzo (width / seno dell'angolo, al massimo metà linea), così chi è
## attaccato al mostro non le prende tutte. Ogni linea è una coppia
## [inizio, fine], una dopo l'altra nell'elenco.
func line_pieces(a: Vector2, b: Vector2, width: float) -> PackedVector2Array:
	var reach: Vector2 = b - a
	var length: float = reach.length()
	if fan_lines < 2 or length <= 0.0001:
		if second_eye and eye_at.is_finite() and a.distance_squared_to(eye_at) > 0.0001:
			# Il secondo getto parte insieme, verso dove guarda l'altro occhio.
			return PackedVector2Array([a, b, a, a + (eye_at - a).normalized() * length])
		return PackedVector2Array([a, b])
	var spread: float = deg_to_rad(fan_degrees)
	var pieces: PackedVector2Array = PackedVector2Array()
	for k: int in fan_lines:
		var turn: float = -spread * 0.5 + spread * k / (fan_lines - 1)
		var direction: Vector2 = (reach / length).rotated(turn)
		var start: float = 0.0
		if absf(sin(turn)) > 0.0001:
			start = minf(width / absf(sin(turn)), length * 0.5)
		pieces.append(a + direction * start)
		pieces.append(a + direction * length)
	return pieces
