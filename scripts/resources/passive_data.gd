class_name PassiveData
extends Resource
## Una passiva di un mostro (docs/PIANO_PASSIVE.md): un effetto sempre acceso, che
## non si lancia e non è una statistica. Un mostro ne ha una sola, per tutta la
## partita: ogni linea ne ha due normali e una nascosta, che porta solo la creatura
## rara. In riserva e a terra è spenta, tranne quelle che parlano della riserva.
## La applicano i sistemi che la riguardano, che la ricevono col segnale
## passives_changed della Squadra; nel duello DuelPassives. I numeri e le frasi si
## cambiano in tools/passives.py.

## Che cosa fa (la frase intera è in tools/passives.py). Fra parentesi i numeri
## della partita e, dopo "duello", quelli del duello.
## HOT_BLADE: Lama rovente (furetto).
## FORERUNNER: Battistrada (furetto; duello: duel_opening).
## SOLO: Assolo (furetto).
## GUARDIAN_ANGEL: Angelo custode (medusa).
## NO_WASTE: Niente sprechi (medusa; seconds = quanto resta lo scudo, bonus = il più
## grande che può diventare, in parti della vita massima).
## DOUBLE_MARK: Doppia traccia (medusa).
## SHARED_BURROW: Tana comune (talpa; radius = fin dove prende il compagno).
## HEAVY_LANDING: Atterraggio pesante (talpa; radius).
## AMBUSH: Imboscata (talpa; radius = fin dove può spuntare).
## DEEP_ROOTS: Radici profonde (lumaca). Chi è sui suoi rovi (punto da loro negli
## ultimi interval secondi) e viene spinto resta inchiodato per seconds secondi.
## Duello: coi rovi ad almeno duel_count tacche, l'attacco dopo perde duel_amount.
## KEEPER: Custode (lumaca; radius).
## FERTILE_GROUND: Terra fertile (lumaca).
## FORMATION: In formazione (colibrì). Quando un altro mostro si sposta con una
## tecnica, scatta alla velocità speed sul nemico più vicino all'arrivo, entro
## radius, e lo colpisce col suo attacco base. Una volta ogni interval secondi.
## OUT_OF_SIGHT: Fuori tiro (colibrì; heal_fraction al secondo; duello: duel_amount
## a giro).
## STUBBORN: Puntiglio (colibrì; count colpi; duello: duel_count, duel_opening).
## STORM_EYE: Occhio della tempesta (lemure; bonus di Velocità d'attacco).
## PACKED_BAG: Valigia pronta (lemure; una scintilla ogni interval secondi; duello:
## duel_count tacche a giro).
## SLEEPER: Dormiglione (lemure; seconds = quanto dorme al più, bonus = quanto vale la
## seconda volta).
## TRAWL: Pesca a strascico (tartaruga; radius = fin dove cerca trappole e rovi).
## TAUNTER: Provocatore (tartaruga; seconds).
## GLUTTON: Ne vado ghiotto (tartaruga; duello: duel_amount di Focus).
## SCAVENGER: Mangia tutto (tasso).
## REBOUND: Rimbalzo (tasso).
## BLOOD_DEBT: Debito di sangue (tasso; heal_fraction = vita massima per ogni punto
## di Focus; duello: duel_amount).
## OMEN_PASSES: Presagio contagioso (falena; duello: Doomlight lascia duel_count tacche).
## QUICK: Lesto (falena). La prima mossa senza danno della raffica non occupa un posto.
## WORD_OF_MOUTH: Passaparola (falena; radius = fin dove passa il segno consumato).
## HOT_ARMOR: Corazza rovente (scarabeo; radius = fin dove scotta oltre al corpo, interval =
## ogni quanto; duello: da duel_count tacche).
## COVERS: Ci penso io (scarabeo; radius = quanto vicino dev'essere il compagno).
## DEVOURER: Goloso (scarabeo).
## LAST_RING: Ultimo colpo (barracuda; speed = quanto corre al posto nuovo).
## SAVER: Risparmiatore (barracuda).
## FIXATION: Idea fissa (barracuda).
## TWO_ANSWERS: Domanda doppia (sfinge).
## RIGHT_HAND: Braccio destro (sfinge; interval; duello: duel_amount = quanta parte
## dell'attacco base).
## CURIOUS: Curioso (sfinge).
## SAME_PIPE: Stesso tubo (squalo; count = quanta pressione dà la mossa d'Acqua di un compagno).
## HARD_HEADED: Testardo (squalo).
## ANVIL: Sull'incudine (squalo).
## FEELS_TREMORS: Sente tremare (lombrico; radius = quanto vicino cade chi conta, count = quanti
## anelli al più per raffica).
## SHARED_PAIN: Mal comune (lombrico; radius, interval; bonus = quanta parte del colpo prende).
## OVERTIME: Straordinari (lombrico).
## ONE_FACE: Una faccia sola (coniglio; count = da quanti denti è di Corruzione).
## CONTAGIOUS: Contagioso (coniglio; radius).
## ME_TOO: Anch'io (coniglio).
## ONE_BREATH: Basta un soffio (leone).
## STAGE_ENTRY: Entrata di scena (leone).
## COLLECTOR: Collezionista (leone).
## GUARD_EYE: Un occhio di guardia (cavalluccio; seconds = quanto ritarda il colpo).
## RAISE_STAKES: Rincaro (cavalluccio).
## OBEDIENT_EYES: Occhi ubbidienti (cavalluccio; duello: duel_amount = quanto toglie al prossimo
## colpo su un compagno, bonus = il danno del secondo getto sul boss).
## GIFT_ANTLERS: Corna in regalo (cervo; seconds a terra, radius, count = una punta ogni quante fa un
## fulmine; duello: bonus = il danno di ogni fulmine).
## RINGLEADER: Capobanda (cervo).
## KICKOFF: Fischio d'inizio (cervo).
## RUBS_ALL: Strofina tutto (scoiattolo; count = quanto pelo dà, seconds = per quanto quella cosa
## carica, radius = quanto vicino deve passarci).
## EASY_TRIGGER: Grilletto facile (scoiattolo; interval; duello: duel_amount di Focus).
## SECOND_HALF: Secondo tempo (scoiattolo).
## CARRIES_AROUND: Porta in giro (clamidosauro; multiplier = quanto durano gli stati passati).
## RUDE_AWAKENING: Risveglio brusco (clamidosauro; seconds = per quanto resta sbilanciato).
## CHAMELEON: Camaleonte (clamidosauro).
## REMEMBERS: Non dimentica (elefante).
## BAKED: Terracotta (elefante; multiplier = quanto passa del colpo; duello: duel_amount).
## TWO_HANDFULS: Due manate (elefante).
## TOUCHY: Permaloso (pesce palla; radius = fin dove prende chi ha colpito il domatore).
## INDIGESTIBLE: Boccone indigesto (pesce palla; count = da quanti gradi, seconds = quanto stordisce;
## duello: duel_count).
## BURSTING: Fino a scoppiare (pesce palla).
## ASH_IN_EYES: Cenere negli occhi (upupa; radius, seconds; duello: duel_count).
## WARM_BLOOD: Sangue caldo (upupa).
## ALL_ASH: Tutto fa cenere (upupa).
## BREACH: Breccia (formica).
## NO_ONE_LEFT: Nessuno resta indietro (formica; interval, speed; duello: duel_amount = la vita che ridà).
## ONE_OF_US: Uno di noi (formica; count = da quanto odore, radius, interval, bonus = il danno di un morso).
## DOTING_PARENTS: Genitori premurosi (cuculo; count = quanti ingannati servono; duello: duel_count
## tacche, duel_amount = quanto fa in meno quell'attacco, duel_opening).
## EGG_IN_NEST: L'uovo nel nido (cuculo; radius, seconds).
## FAKE_RAPTOR: Rapace per finta (cuculo; seconds di terrore; duello: duel_amount).
## REAL_WATER: Acqua vera (martin; bonus = quanta parte del banco dev'essere bagnata; duello:
## duel_amount = quante tacche tiene).
## AGAINST_BRANCH: Contro il ramo (martin; radius = quanto vicino dev'essere la cosa).
## LARK_MIRROR: Specchietto per le allodole (martin; radius, seconds; duello: duel_opening).
## COUNTERFOOT: Contropiede (istrice; seconds di sbilanciato; duello: duel_opening).
## SKEWERED: Infilzati (istrice; seconds, radius = quanto vicino si sbatte).
## LIGHTNING_ROD: Attira fulmini (istrice; multiplier = la forza della saetta; duello: duel_amount).
## SWITCH: Interruttore (lucciola).
## BITTER_LIGHT: Luce amara (lucciola; seconds, radius; duello: duel_count = per quanti turni).
## FALSE_LIGHT: Falsa luce (lucciola; radius).
## TRIP_UP: Sgambetto (ghepardo; radius; duello: costa duel_count tacche).
## HANDOVER: Testimone (ghepardo; multiplier = quanto più in fretta attacca chi entra; duello: duel_count =
## da quante tacche il cambio non costa un'azione).
## STOLEN_LUNCH: Gli rubano il pranzo (ghepardo; heal_fraction).
## LULLABY: Ninna nanna (rana; count = da quanta calma, radius, interval = dopo quanto si addormentano,
## seconds = quanto dormono; duello: duel_count tacche).
## STILL_WATER: Acqua cheta (rana). LET_IT_PASS: Lascia correre (rana; duello: duel_amount per lo speciale).
## SUBSTITUTE: Panchinaro (gipeto; interval = ogni quanto). LAST_AT_TABLE: Ultimo a tavola (gipeto; count =
## al massimo quanti). SOUVENIR: Souvenir (gipeto).
## STUMBLE: Inciampo (bruco; seconds di sbilanciato, radius; duello: duel_count fili). DOUBLE_THREAD: A doppio
## filo (bruco; radius). CAME_OUT_DIFFERENT: Esce diverso (bruco; seconds, bonus dell'armatura rotta).
## UNDER_THE_SKIN: Sottopelle (vespa; duello: duel_count = da quanta profondità). NEEDLE_LEFT: Ago lasciato (vespa).
## HOLE_LEADS_ON: A catena (vespa; count = al più quanti per mossa).
## PIECES_REMEMBER: Si ricordano tutto (planaria; duello: duel_count = da quante tacche). WHICH_ONE: Quale sono io?
## (planaria). PIECE_FOR_YOU: Innesto (planaria; interval = ogni quanto; duello: duel_amount di vita).
## SLEEPS_ON_WING: Dorme in volo (fregata). OVERFLOWS: Trabocca (fregata). PASS_ALONG: Passamano (fregata).
## GOOD_AIR: Aria buona (ragno; duello: duel_amount in meno, costa duel_count). CONDUCTOR: Buon conduttore (ragno).
## HIS_HOUSE: Casa sua (ragno).
## FLOTSAM_TIDE: Relitti (megattera; radius = quanto viaggiano le cose a ogni giro della marea). STRANDED: Spiaggiati
## (megattera). NEW_SONG: La canzone nuova (megattera).
## GOOD_STUFF: Buon materiale (granchio; radius = quanto vicino deve colpire il compagno, bonus = quanta parte
## dell'attacco base prende chi sbatte sul vetro, multiplier = quanto regge bagnata). SALVAGE: Materiale di recupero
## (granchio; count = quanti caduti per un piano, radius). PORTRAIT: Il ritratto (granchio; radius = da quanto lontano
## la vede, seconds; duello: duel_count tacche).
## DRUMMING: Tamburo (ratto canguro; interval; duello: duel_amount). ON_YOURS_TOO: Anche sulle vostre (ratto canguro;
## bonus di Velocità d'attacco, seconds; duello: duel_amount di Focus). NEVER_THERE: Mai dove pensi (ratto canguro;
## duello: costa duel_count tacche).
## KNOWS_YOU: Sa di te (serpente). ON_THE_FLY: Al volo (serpente; radius e bonus = quanto lontano spinge la folata).
## DOWNFALL: Pioggia (serpente; seconds).
## STUCK_TOGETHER: Appiccicoso (geco; seconds, bonus = quanta parte del danno passa all'altro). DROPS_TAIL: Lascia la
## coda (geco; interval, seconds = quanto dura la coda, radius = da quanto lontano la inseguono). SAME_SIGN: Stesso
## segno (geco; radius = quanto restano lontani; duello: duel_amount).
## GOURMET: Buongustaia (stella canestro; multiplier; duello: duel_amount). JUST_A_NIBBLE: Solo un morsetto (stella
## canestro; bonus, seconds; duello: duel_amount). FOURTH_MOUTH: La quarta bocca (stella canestro; interval, multiplier =
## quante volte l'attacco base vale il morso, radius = chi scappa, seconds; duello: duel_amount, bonus).
enum Effect { NONE, FORMATION, STORM_EYE, DEEP_ROOTS, HOT_BLADE, FORERUNNER, SOLO, GUARDIAN_ANGEL, NO_WASTE, DOUBLE_MARK, SHARED_BURROW, HEAVY_LANDING, AMBUSH, KEEPER, FERTILE_GROUND, OUT_OF_SIGHT, STUBBORN, PACKED_BAG, SLEEPER, TRAWL, TAUNTER, GLUTTON, SCAVENGER, REBOUND, BLOOD_DEBT, OMEN_PASSES, QUICK, WORD_OF_MOUTH, HOT_ARMOR, COVERS, DEVOURER, LAST_RING, SAVER, FIXATION, TWO_ANSWERS, RIGHT_HAND, CURIOUS, SAME_PIPE, HARD_HEADED, ANVIL, FEELS_TREMORS, SHARED_PAIN, OVERTIME, ONE_FACE, CONTAGIOUS, ME_TOO, ONE_BREATH, STAGE_ENTRY, COLLECTOR, SEES_STARS, ENOUGH, ONE_AFTER_ANOTHER, STICKY, TOUGH, ATTRACTION, SPOILED, HOP_ON, BIG_GAME, GRAFT, GOOD_MATE, LIKE_NEW, GUARD_EYE, RAISE_STAKES, OBEDIENT_EYES, GIFT_ANTLERS, RINGLEADER, KICKOFF, RUBS_ALL, EASY_TRIGGER, SECOND_HALF, CARRIES_AROUND, RUDE_AWAKENING, CHAMELEON, REMEMBERS, BAKED, TWO_HANDFULS, TOUCHY, INDIGESTIBLE, BURSTING, ASH_IN_EYES, WARM_BLOOD, ALL_ASH, BREACH, NO_ONE_LEFT, ONE_OF_US, DOTING_PARENTS, EGG_IN_NEST, FAKE_RAPTOR, REAL_WATER, AGAINST_BRANCH, LARK_MIRROR, COUNTERFOOT, SKEWERED, LIGHTNING_ROD, SWITCH, BITTER_LIGHT, FALSE_LIGHT, TRIP_UP, HANDOVER, STOLEN_LUNCH, LULLABY, STILL_WATER, LET_IT_PASS, SUBSTITUTE, LAST_AT_TABLE, SOUVENIR, STUMBLE, DOUBLE_THREAD, CAME_OUT_DIFFERENT, TAG_TEAM, BRAWL, SHAKEN_OFF, BLOW_FOR_BLOW, BLUFF, TWO_COLORS, ASSIST, BANK_SHOT, IN_THE_BONES, DRINKS_SKIN, LEFT_BEHIND, POLLEN, BABYSITTER, TAKES_ROOT, ADOPTED, TAILWIND, INTO_THE_BLACK, IN_FLOCK, POWER_SOCKET, SHORT_CIRCUIT, EARTHED, SANDPAPER, OWN_HOLLOW, FILE_HAND, UNDER_THE_SKIN, NEEDLE_LEFT, HOLE_LEADS_ON, PIECES_REMEMBER, WHICH_ONE, PIECE_FOR_YOU, SLEEPS_ON_WING, OVERFLOWS, PASS_ALONG, GOOD_AIR, CONDUCTOR, HIS_HOUSE, FLOTSAM_TIDE, STRANDED, NEW_SONG, GOOD_STUFF, SALVAGE, PORTRAIT, DRUMMING, ON_YOURS_TOO, NEVER_THERE, KNOWS_YOU, ON_THE_FLY, DOWNFALL, STUCK_TOGETHER, DROPS_TAIL, SAME_SIGN, GOURMET, JUST_A_NIBBLE, FOURTH_MOUTH }

@export var display_name: String = ""
## La frase che si legge quando si sceglie la passiva.
@export_multiline var description: String = ""
## Cosa fa nel duello, da scrivere dopo "Nel duello:".
@export_multiline var duel_text: String = ""
## Da quale stadio fa effetto (1 = subito): prima le manca la mossa o il movimento che usa.
@export_range(1, 3) var works_from_stage: int = 1

@export_group("Effetto")
@export var effect: Effect = Effect.NONE
## Quanto in più, come quota (0.3 = +30%).
@export var bonus: float = 0.0
## Per quanto si moltiplica una durata (2 = il doppio).
@export var multiplier: float = 1.0
## Quanti colpi.
@export var count: int = 0
## Secondi di gioco che dura l'effetto.
@export var seconds: float = 0.0
## Ogni quanti secondi di gioco si ripete.
@export var interval: float = 0.0
## Raggio, in unità.
@export var radius: float = 0.0
## Velocità di uno scatto, in unità al secondo.
@export var speed: float = 0.0
## Quota della vita massima (0.01 = 1%).
@export var heal_fraction: float = 0.0
## La mossa che la passiva regala (Ultimo colpo), se il mostro ce l'ha ancora.
@export var move: TechniqueData
## L'elemento dello stato che lascia (Permaloso).
@export var element: TypeData

@export_group("Nel duello")
## I numeri del duello, se sono diversi da quelli della partita: una quota o una
## quantità, e quanti (colpi, tacche).
@export var duel_amount: float = 0.0
@export var duel_count: int = 0
## Quante cose al massimo possono restare in campo (Polline).
@export var duel_most: int = 0
## Lo stato comune in cui lascia il boss (Battistrada, Puntiglio).
@export var duel_opening: DuelOpeningData


## Le due frasi insieme, per chi ha posto per tutte e due.
func full_text() -> String:
	return description if duel_text.is_empty() else "%s Nel duello: %s" % [description, duel_text]


## Da quando fa effetto, se non da subito ("" = subito).
func late_text() -> String:
	return "Fa effetto dallo stadio %d" % works_from_stage if works_from_stage > 1 else ""
