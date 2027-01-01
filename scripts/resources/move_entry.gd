class_name MoveEntry
extends Resource
## Una riga di una lista di mosse di un mostro (MOSTRI.md, "Mosse che può
## imparare", e le firme degli stadi): la mossa e, per la lista a livello e
## quella da obiettivo, quando si impara. Sono sottorisorse dei file di
## data/monsters/. I numeri (livelli, quante volte) sono segnaposto.

## Gli obiettivi delle mosse da obiettivo (MOSSE.md, sezione 5; uno per mossa,
## sul modello delle imprese dell'evoluzione, StageData.Feat). Li conta il
## sistema Mosse (MovesSystem) da quando il mostro è in squadra; dal passo M7
## quelli che il gioco sa già contare (MovesSystem.COUNTED_GOALS), gli altri
## arrivano con le loro meccaniche (M11-M19).
## ARDOR_MAXED: portare l'ardore al massimo (furetto).
## BURN_GROWN: far crescere la bruciatura su un nemico.
## KILLS_WHILE_BURNING: nemici morti mentre bruciano.
## ENEMIES_SLOWED: nemici rallentati.
## TAMER_SAVED: tornare polipo per salvare il domatore (medusa).
## ENEMIES_KNOCKED_DOWN: nemici mandati a terra.
## FULL_CHARGE_SURFACING: uscire da sottoterra con la carica piena (talpa;
## ogni carica piena conta una volta sola, alla prima uscita).
## BRAMBLES_MAXED: far crescere i rovi al massimo (lumaca).
## BRAMBLE_KILLS: nemici morti sui rovi del mostro.
## HEARTBEAT_MAX_SECONDS: secondi col battito al massimo (colibrì).
## ENEMIES_CONFUSED: nemici confusi.
## ENEMIES_CHARGED: nemici carichi.
## BATTERY_FULL: batteria piena (lemure).
## TRAP_CATCHES: nemici presi dalle tagliole (tartaruga).
## HOOKED_CLAMP_BITES: nemici all'amo morsi da Clamp Down (tartaruga).
## SATED_AT_MAX: saziare la fame quando è al massimo (tasso).
## ENEMIES_CORRUPTED: nemici corrotti.
## GAUGE_FILLED, BURNED_NEARBY, RIDDLES_SOLVED: come le imprese di StageData.Feat.
## Da GAUGE_FULL_SECONDS in poi le conta il segnale deed_done, che porta il nome:
## GAUGE_FULL_SECONDS: secondi a riserva piena (coniglio). GAUGE_SPENT_FULL, SEEDS_SOWN: come le
## imprese. KILLS_ARMOR_BROKEN: battuti con l'armatura rotta (squalo). STRUCK_AT_ONCE: presi con un
## lancio solo delle mosse in goal_techniques (squalo, leone). ENEMIES_WEAKENED: indeboliti e
## KILLS_NEAR_TAMER: battuti vicino al domatore (coniglio). REACTIONS_MADE: volte che ha fatto la
## reazione goal_reaction (leone, lombrico). GAUGE_GAINED: come l'impresa. ENEMIES_TERRIFIED: nemici
## terrorizzati (pipistrello). HEALED_LOW: cure al domatore con almeno LOW_GILLS in meno (axolotl).
## BOTH_TUFTS: Drifting Garden con nemici in tutti e due i ciuffi (cavalluccio). LONG_BOLT: Shedding
## Bolt con almeno SquadGauges.LONG_BOLT punte (cervo). GLIDED: nemici sorvolati (scoiattolo).
## RING_BURNED: nemici accesi da Corona Dash (clamidosauro).
## BURNED_OUT: nemici presi con Burnout. DEEP_CALM: Deep Breath con la calma al massimo. TROPHIES_HELD:
## quanti trofei ha adesso. BUTTERFLIES: farfalle uscite dai bozzoli.
## ELITE_RIVALS: élite battuti come rivali. BUBBLES_AT_ONCE: bolle scoppiate insieme, la volta migliore.
## STONES_RESTING: sassi fermi in campo, la volta migliore. HEAD_BITES: morsi presi dalla testa finta.
## BIG_HAUL: volte che ne trascina a casa almeno cinque insieme. WHIRLS_AT_ONCE: vortici insieme, la volta
## migliore. WIRE_AT_ONCE: nemici presi da una scossa sola, la volta migliore. STRIPPED: nemici messi a nudo.
## HOLED_ELITES: élite battuti da forati. PIECES_LOST: pezzi abbattuti dagli élite. FULL_POUCH: volte che ha quattro
## stati in gola. PLUNGED_AT_ONCE: nemici presi da un tuffo nella campana, la volta migliore.
## BIG_TURNS: volte che gira la marea su tanti nemici. CASTLES_THROWN: castelli tirati. LONG_ROWS: file di
## rimbalzi lunghe quanto allo stadio 3. PEARL_PASSES: passaggi della perla.
## PAIRS_AT_ONCE: coppie di opposti scontrate insieme. EATEN: nemici caduti nella presa di una bocca.
enum Goal { NONE, ARDOR_MAXED, BURN_GROWN, KILLS_WHILE_BURNING, ENEMIES_SLOWED, TAMER_SAVED, ENEMIES_KNOCKED_DOWN, FULL_CHARGE_SURFACING, BRAMBLES_MAXED, BRAMBLE_KILLS, HEARTBEAT_MAX_SECONDS, ENEMIES_CONFUSED, ENEMIES_CHARGED, BATTERY_FULL, TRAP_CATCHES, HOOKED_CLAMP_BITES, SATED_AT_MAX, ENEMIES_CORRUPTED, OMENS_FULFILLED, OMENS_AT_ONCE, GAUGE_FILLED, BURNED_NEARBY, RIDDLES_SOLVED, GAUGE_FULL_SECONDS, GAUGE_SPENT_FULL, KILLS_ARMOR_BROKEN, STRUCK_AT_ONCE, ENEMIES_WEAKENED, KILLS_NEAR_TAMER, SEEDS_SOWN, REACTIONS_MADE, GAUGE_GAINED, ENEMIES_TERRIFIED, HEALED_LOW, BOTH_TUFTS, LONG_BOLT, GLIDED, RING_BURNED, MEMORIES, LONG_MEMORY, BLOOMS_PICKED, ELITE_HITS, RALLIES, FOOLED, SHOAL_CAUGHT, QUILLS_PLANTED, DAZZLED, BURNED_OUT, DEEP_CALM, TROPHIES_HELD, BUTTERFLIES, ELITE_RIVALS, BUBBLES_AT_ONCE, STONES_RESTING, HEAD_BITES, BIG_HAUL, WHIRLS_AT_ONCE, WIRE_AT_ONCE, STRIPPED, HOLED_ELITES, PIECES_LOST, FULL_POUCH, PLUNGED_AT_ONCE, BIG_TURNS, CASTLES_THROWN, LONG_ROWS, PEARL_PASSES, PAIRS_AT_ONCE, EATEN }

## Il file della mossa. Vuoto = la mossa non c'è ancora nel gioco: la riga
## resta solo come promemoria (nome in planned_name) e il gioco la salta.
@export var move: TechniqueData
## Il nome della mossa nei documenti (inglese, MOSSE.md), anche quando il file
## c'è già e ha ancora il nome di prima: serve all'elenco di cosa manca.
@export var planned_name: String = ""
## Lista a livello: il livello del mostro a cui la può imparare (0 = no).
@export var level: int = 0
## Lista a stadio: arrivato a quale stadio la può imparare (2 o 3; 0 = no). Nelle altre liste è
## una condizione in più: prima di quello stadio la mossa aspetta.
@export var stage: int = 0
## Lista da obiettivo: quale obiettivo, quante volte, e come si dice in parole
## (per esempio "nemici rallentati").
@export var goal: Goal = Goal.NONE
@export var goal_count: int = 0
@export var goal_text: String = ""
## Lista da obiettivo: le mosse i cui colpi contano per l'obiettivo, oltre a
## quello che l'obiettivo dice da sé. BRAMBLE_KILLS: i rovi della scia (il suo
## attacco base) contano sempre, e in più quelli di queste mosse (la lumaca:
## Bramble Patch). HOOKED_CLAMP_BITES: contano solo i colpi di queste mosse
## (la tartaruga: Clamp Down).
@export var goal_techniques: Array[TechniqueData] = []
## Lista da obiettivo, REACTIONS_MADE: quale reazione.
@export var goal_reaction: ReactionData


## La mossa c'è nel gioco (il file esiste).
func exists() -> bool:
	return move != null
