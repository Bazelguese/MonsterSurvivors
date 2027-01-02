class_name StageData
extends Resource
## Uno dei 3 stadi di un mostro (vedi DESIGN.md, "I mostri", e una scheda per
## linea in MOSTRI.md). Il mostro ne ha tre in MonsterData.stages.

## Come si passa a questo stadio dal precedente. Lo stadio 1 usa NONE.
## LEVEL: al livello evolution_level del mostro.
## FEAT: un'impresa (evolution_feat, evolution_count volte); se il mostro arriva
## a fallback_level senza averla compiuta, evolve lo stesso (0 = nessuna riserva).
## ITEMS: raccogliere evolution_count oggetti; con riserva come FEAT.
## ALL_OUT_AFTER_LEVEL: al primo All-Out lanciato dopo il livello evolution_level.
enum Evolution { NONE, LEVEL, FEAT, ITEMS, ALL_OUT_AFTER_LEVEL }
## Le imprese possibili.
## ELITE_FINAL_BLOW: dare il colpo finale a un élite.
## TECHNIQUE_KILLS: sconfiggere nemici con feat_technique.
## TECHNIQUE_PULLS: risucchiare nemici con feat_technique.
## BATTERY_FULL: riempire la batteria (lemure).
## ENEMIES_TERRIFIED: terrorizzare nemici.
## CORRUPTED_KILLS: sconfiggere nemici corrotti.
## OMENS_PLACED: mettere presagi (falena).
## ELITE_APPEARS: compare un élite, dal livello evolution_level in su (falena).
## GAUGE_FILLED: riempire la riserva (calore, anelli).
## BURNED_NEARBY: nemici caduti mentre bruciano vicino a lui (scarabeo).
## TECHNIQUE_STRIKES: nemici presi da feat_technique (barracuda).
## RIDDLES_SOLVED: enigmi risolti (sfinge).
## Da qui in poi le conta un segnale solo, deed_done, che porta il nome dell'impresa:
## GAUGE_GAINED: unità di riserva guadagnate (lombrico). GAUGE_SPENT_FULL: volte che la firma
## l'ha spesa tutta da piena (squalo). ARMOR_BROKEN: armature rotte (squalo). CORRUPTED_HIGH:
## corrotti con la riserva alta (coniglio). SEEDS_SOWN, FLOWERS_GROWN: semi e fiori (leone).
## TWIN_HITS: volte che Due schizzi prende due nemici diversi, GARDEN_WEAKENED: indeboliti dai due
## ciuffi di Drifting Garden (cavalluccio). FRILL_SECONDS: secondi a collare aperto davanti a un
## gruppo (clamidosauro).
## BREATHLESS: volte che ha finito il fiato (ghepardo). CHASE_KILLS: prede cadute con Hot Pursuit.
## GAUGE_FULL_SECONDS: secondi in tutto a riserva piena (rana). TROPHIES_HELD: quanti trofei ha adesso, non
## quanti ne ha presi (gipeto). COCOONS_SPUN: bozzoli chiusi coi fili dell'attacco base; WRAPPED: nemici
## chiusi con All Wrapped Up (bruco).
## RIVALS_BEATEN: incontri vinti (grillo). BUBBLES_POPPED: bolle scoppiate. BUBBLES_COLORED: bolle scoppiate col
## colore di un compagno (canocchia). STONES_KICKED: sassi calciati. LONG_KICK: calci che ne prendono almeno sei
## (casuario). HEAD_BITES: morsi presi dalla testa finta. HEAD_ELITE_BITES: colpi di élite presi lì (diavolo).
## CHILDREN_STUCK: figli attaccati. DRAGGED_HOME: nemici trascinati a casa (cactus). CROSSINGS: traversate.
## WHIRLS_BORN: vortici nati da un incrocio (calamaro). WIRE_HITS: nemici presi dal filo. ELITES_HOOKED: élite
## agganciati (rana pescatrice). STRIPPED: nemici messi a nudo (chitone).
## HOLED: nemici forati. THROUGH_HOLES: nemici presi da una mossa uscita da un foro (vespa). PIECES_SPLIT: pezzi
## staccati. TIED_FALLEN: nemici caduti da legati (planaria). STATES_STOLEN: stati rubati. RICH_BREATHS: soffi che
## lasciano almeno tre stati a cinque nemici (fregata). BELLED: nemici messi nella campana. BELL_FILLED: campane
## riempite (ragno palombaro).
## TIDES_TURNED: volte che la marea gira con abbastanza nemici dentro. HEAPED: nemici ammucchiati dalla marea che
## scende (megattera). FLOORS_BUILT: piani costruiti. CASTLES_DONE: castelli finiti (granchio). HEADS_HOPPED: teste
## su cui rimbalza. FULL_ROWS: file lunghe quanto si può (ratto canguro). PEARL_PASSED: passaggi della perla.
## PEARL_FILLED: volte che arriva a carica piena (serpente delle correnti).
## PAIRS_CLASHED: coppie di opposti scontrate. BIG_CLASHES: volte che se ne scontrano tante insieme (geco). EATEN:
## nemici caduti nella presa. GIFTS_LEFT: regali lasciati (stella canestro).
enum Feat { NONE, ELITE_FINAL_BLOW, TECHNIQUE_KILLS, TECHNIQUE_PULLS, BATTERY_FULL, ENEMIES_TERRIFIED, CORRUPTED_KILLS, OMENS_PLACED, ELITE_APPEARS, GAUGE_FILLED, BURNED_NEARBY, TECHNIQUE_STRIKES, RIDDLES_SOLVED, GAUGE_GAINED, GAUGE_SPENT_FULL, ARMOR_BROKEN, CORRUPTED_HIGH, SEEDS_SOWN, FLOWERS_GROWN, GAUGE_SPENT, TAMER_HEALED, TWIN_HITS, GARDEN_WEAKENED, FRILL_SECONDS, PRINTS_TAKEN, ASH_LEFT, PREY_FELLED, FOOLED, FOOLED_LOUD, SHOALS_HIT, QUILLS_PLANTED, PINCUSHIONS, DAZZLED_LIT, DAZZLED, BREATHLESS, CHASE_KILLS, GAUGE_FULL_SECONDS, TROPHIES_HELD, COCOONS_SPUN, WRAPPED, RIVALS_BEATEN, BUBBLES_POPPED, BUBBLES_COLORED, STONES_KICKED, LONG_KICK, HEAD_BITES, HEAD_ELITE_BITES, CHILDREN_STUCK, DRAGGED_HOME, CROSSINGS, WHIRLS_BORN, WIRE_HITS, ELITES_HOOKED, STRIPPED, HOLED, THROUGH_HOLES, PIECES_SPLIT, TIED_FALLEN, STATES_STOLEN, RICH_BREATHS, BELLED, BELL_FILLED, TIDES_TURNED, HEAPED, FLOORS_BUILT, CASTLES_DONE, HEADS_HOPPED, FULL_ROWS, PEARL_PASSED, PEARL_FILLED, PAIRS_CLASHED, BIG_CLASHES, EATEN, GIFTS_LEFT }

## Il nome del mostro a questo stadio.
@export var display_name: String = ""
@export var sprite: Texture2D
## Lato del riquadro dello sprite, in unità (gli stadi crescono: 70%, 100%, 140%).
@export var sprite_size: float = 0.0
## Da che parte guarda il disegno. Spento = guarda a sinistra (la regola dei prompt).
@export var sprite_faces_right: bool = false
## Lo scheletro (data/rig/): nel duello questo stadio si muove con le ossa. Vuoto = il disegno intero.
## È il nome del file, non il file: occupa 2-8 MB sulla scheda video, e lo carica solo chi lo usa.
@export_file("*.tres") var rig: String = ""
## Sta sospeso da terra a questo stadio (vola o fluttua): niente saltelli né
## polvere dei passi, sale e scende piano (vedi sprite_anim.tres).
@export var floats: bool = false
## Come si muove nella sua zona a questo stadio.
@export var behavior: MonsterData.Behavior = MonsterData.Behavior.GUARD
## Le firme che si sbloccano a questo stadio (0, 1 o 2; MOSTRI.md): arrivano
## nei posti del mostro (sistema Squadra) a inizio run (stadio 1) o quando
## evolve, e non si tolgono più. Una riga senza file è una firma che manca:
## il gioco la salta.
@export var signatures: Array[MoveEntry] = []
## Le parti del corpo che il mostro ha a questo stadio, col loro elemento.
@export var body_parts: Array[BodyPartData] = []
## Ardore (furetto): dove sta la maschera nel disegno di questo stadio, come
## quota della larghezza (da sinistra) e dell'altezza (dall'alto), col disegno
## che guarda dalla sua parte. Lì si accende il bagliore dell'ardore.
## (0, 0) = nessun bagliore.
@export var ardor_glow_point: Vector2 = Vector2.ZERO
## Fame (tasso, passo M17): dove stanno gli occhi nel disegno di questo
## stadio, come ardor_glow_point. Lì si accende il bagliore della fame.
## (0, 0) = nessun bagliore.
@export var hunger_glow_point: Vector2 = Vector2.ZERO

## In sella (brughiera): dove si siede il domatore nel disegno di questo stadio, come
## ardor_glow_point: il punto della schiena su cui poggia. (0, 0) = a metà del riquadro.
@export var saddle_point: Vector2 = Vector2.ZERO
## Se a questo stadio può portare il domatore: un bozzolo no.
@export var can_carry: bool = true
## Il muso, per l'interfaccia di gioco: il pezzo del disegno che si vede, in pixel. Uno stadio nuovo deve
## averlo (zero = tutto il disegno).
@export var face_rect: Rect2 = Rect2()

@export_group("Evoluzione")
@export var evolution: Evolution = Evolution.NONE
## LEVEL e ALL_OUT_AFTER_LEVEL: il livello del mostro. FEAT con ELITE_APPEARS: da che livello conta.
@export var evolution_level: int = 0
## FEAT: quale impresa.
@export var evolution_feat: Feat = Feat.NONE
## FEAT: la tecnica che conta (TECHNIQUE_KILLS, TECHNIQUE_PULLS, TECHNIQUE_STRIKES).
@export var feat_technique: TechniqueData
## FEAT e ITEMS: quante volte.
@export var evolution_count: int = 0
## FEAT e ITEMS: il livello di riserva (0 = nessuno).
@export var fallback_level: int = 0
## ITEMS: che cosa si raccoglie, in parole (per esempio "frammenti di cristallo").
@export var item_name: String = ""
## ITEMS: il nome corto per l'HUD (per esempio "frammenti": "Frammenti 3/10").
@export var item_short_name: String = ""
## ITEMS: il tipo dei nemici che li lasciano cadere.
@export var item_dropped_by: TypeData
## ITEMS: la probabilità che un nemico di quel tipo, sconfitto, ne lasci uno a
## terra (0.1 = uno su dieci). Cadono solo finché servono al mostro.
@export_range(0.0, 1.0) var item_drop_chance: float = 0.0
## ITEMS: il colore dell'oggetto a terra.
@export var item_color: Color = Color.WHITE
