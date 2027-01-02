class_name DuelMoveData
extends Resource
## La versione di una mossa nel duello col boss (docs/MOSSE_DUELLO.md): cosa
## fa quando la si lancia lì, fatta di pezzi comuni. Sta nel campo "duel" di
## TechniqueData; i file sono in data/duel_moves/. Una mossa senza versione usa
## la sua famiglia (DuelConfig.family_of).

## Quanto pesa: decide il costo (data/config/duel.tres). La pesante, dopo
## l'uso, riposa un giro.
enum Weight { LIGHT, MEDIUM, HEAVY }
## Cosa fa nel piano del giocatore: prepara, spinge o chiude.
enum Role { PREPARE, PUSH, CLOSE }
## Come si vede (docs/PIANO_REGIA_DUELLO.md, sezione 5): quella del suo gesto;
## corre dal boss; vola e gli cade sopra; il colpo attraversa il campo; cade dal
## cielo; mette qualcosa a terra; luce su chi la riceve.
## Assalto: come combatte chi la usa, corre dal boss o tira da lontano (BY_ZONE).
enum Act { BY_GESTURE, ASSAULT, LEAP, SHOT, SKY, PLACE, SUPPORT, BY_ZONE }
## Come il boss incassa il suo hit_sheet: spinto via; strattonato verso la
## squadra; stretto ai fianchi; girato di qua e di là; schiacciato a terra; le
## gambe gli mancano; scosso da una scarica.
enum Reaction { PUSH, PULL, SQUEEZE, TWIST, PRESS, TRIP, SHOCK }

@export var weight: Weight = Weight.LIGHT
@export var role: Role = Role.PUSH
## Lo stato comune: chi prepara lascia il boss così fino a fine round, chi chiude
## vuole che ce lo lasci un compagno. La scrive tools/duel_openings.py.
@export var opening: DuelOpeningData
## Per una mossa che chiude: con questo stato addosso il boss conta come preparato, anche
## senza un compagno.
@export var opened_by: TypeData.ElementState = TypeData.ElementState.NONE
## Dopo l'uso riposa un giro anche se non è pesante.
@export var rests: bool = false
## La coreografia, se non è quella del gesto (le firme, senza gesto, la dicono sempre).
@export var act: Act = Act.BY_GESTURE
## La frase "Nel duello: ..." che si legge in partita quando si sceglie la mossa.
@export_multiline var text: String = ""
## In più nella riga della lista, dopo le frasi dei bonus. {a} e {b}: il danno
## di adesso del primo e del secondo effetto che fa danno; {burn} e {burn2}:
## gli strati di bruciatura di adesso e dopo la mossa.
@export var note: String = ""
## Al posto di note quando il boss è in guardia: per le mosse che fanno perdere
## un attacco. Vuoto = resta note.
@export var guard_note: String = ""

## Il disegno di quando scatta da sola, in scala col boss (le trappole). Quando
## morde lo dice sheet_leads di data/config/duel_stage.tres.
@export var trigger_sheet: VfxSheet

## Il colpo disegnato per il duello, in scala col boss: al posto del disegno della
## partita, addosso a lui. Quando batte lo dice sheet_leads. Vuoto = il disegno
## della partita. Lo collega tools/link_duel_hits.py.
@export var hit_sheet: VfxSheet
## Il disegno dei turni dopo il lancio, per una mossa che resta o torna. Vuoto =
## si rivede hit_sheet.
@export var again_sheet: VfxSheet
## Il disegno del lancio di una mossa che scoppia dopo (delayed): hit_sheet parte
## solo allo scoppio.
@export var lay_sheet: VfxSheet
## Il disegno di quando risponde in mezzo all'attacco del boss (i triboli che
## pungono, la risposta a un colpo). Corto: gli anelli intanto corrono.
@export var answer_sheet: VfxSheet
@export var reaction: Reaction = Reaction.PUSH
## I colpi dopo il primo dentro il disegno: a quanti secondi dal primo.
@export var hit_beats: PackedFloat32Array = PackedFloat32Array()

@export_group("Colpo")
## Danno di partenza di ogni colpo (0 = la mossa non colpisce).
@export var damage: float = 0.0
## Per una mossa che chiude coi compagni, al posto di damage: serve a quelle
## che senza le condizioni di prima farebbero quasi niente (0 = resta damage).
@export var closing_damage: float = 0.0
@export var hits: int = 1
## I colpi dopo il primo fanno tanto in più per ogni tacca che manca a chi la usa (Heads or Tails); una mossa che
## chiude, solo se è preparata.
@export var later_missing: float = 0.0
## Il primo colpo fa tanto in più se in questo giro hanno già agito mostri di due elementi diversi (Perfect
## Storm; 1 = il doppio). Una mossa che chiude, solo se è preparata: vale anche per last_bonus.
@export var first_elements: float = 0.0
## L'ultimo colpo fa last_bonus in più se il boss aveva questo stato quando la mossa è partita (Bigger Fish).
@export var last_state: TypeData.ElementState = TypeData.ElementState.NONE
@export var last_bonus: float = 0.0
## Salta da uno stato all'altro: un colpo per ogni stato diverso del boss,
## entro i limiti di duel.tres (hits non conta).
@export var chain: bool = false
## Al posto di damage: questa parte della vita massima del boss. Non contano
## Potenza, debolezza e bonus.
@export_range(0.0, 1.0, 0.01) var boss_life_share: float = 0.0
## Trapassa: la resistenza del boss non conta.
@export var pierces: bool = false
## Spinta: colpi di Squilibrio in più, anche senza debolezza.
@export var push: int = 0
## Il colpo arriva all'inizio del turno dopo, con le condizioni di allora.
@export var delayed: bool = false

## Per una mossa che non colpisce subito: lascia lo stesso il segno del suo elemento,
## o fa scattare la reazione con quello che c'è già. Niente Squilibrio né stato.
@export var leaves_mark: bool = false

## Quante reazioni fa scattare il segno che lascia (dalla seconda valgono metà).
@export var mark_uses: int = 1

@export_group("Le tacche di chi la usa")
## Quante ne spende (-1 = tutte), e quante gliene servono per usarla. Una mossa che chiude
## le conta e le spende solo se è preparata.
@export var notch_spend: int = 0
@export var notch_needs: int = 0
## Le conta ma non le spende (Glass Quake).
@export var notch_keeps: bool = false
## Un colpo per ogni tacca che spende (Buried Bolt).
@export var notch_hits: bool = false
## Quei colpi si aggiungono a quelli della mossa (Face the Music).
@export var notch_adds: bool = false
## Un colpo ogni tante tacche, invece che uno a tacca (Straight to the Point, Take the Plunge).
@export_range(1, 5) var notch_every: int = 1
## Ogni colpo ha l'elemento della sua bolla (Burst Your Bubble).
@export var notch_elements: bool = false
## In questo giro le tacche di chi la usa non se ne vanno (leave_round della linea; Family Ties).
@export var notch_stay: bool = false
## Un colpo per ogni tacca che manca a chi la usa: non ne spende (Burnout).
@export var missing_hits: bool = false
## Danno in più per ogni tacca che spende (0.12 = +12%).
@export var notch_damage: float = 0.0
## Focus che torna per ogni tacca che spende, mai più del costo (Grim Visage).
@export var notch_focus: float = 0.0
## Dopo, le tacche di chi la usa tornano tutte (Gill Tide).
@export var refills: bool = false
## La sua azione dà una tacca per ogni stato del boss, senza il limite della linea (Daylight Robbery).
@export var robs_states: bool = false
## La sua azione dà una tacca in più per ogni altro mostro che ha già agito nel giro (Pearls Before Swine).
@export var gain_acted: bool = false

@export_group("La vita di chi la usa")
## Quanta ne paga quando parte: in parte di quella massima (Joined at the Hip), o di quella che ha adesso (Off with
## Her Head). Non può cadere per questo. life_bonus = quanto fa in più pagando tutta la vita massima.
@export var life_price: float = 0.0
@export var life_paid: float = 0.0
@export var life_bonus: float = 0.0

@export_group("Fiori e cure")
## Con tutte le tacche cura il domatore di questa parte di vita (Make a Wish). Ogni tacca che spende
## pianta un seme, se plants_seeds. flower_hits: un colpo per ogni dente di leone a terra, che poi
## spariscono (Lion's Tooth); senza fiori non si può usare.
@export var full_heal: float = 0.0
@export var plants_seeds: bool = false
@export var flower_hits: bool = false

@export_group("Stato")
## Lascia lo stato del suo elemento (solo se colpisce).
@export var leaves_state: bool = true
## Quanti strati, cariche, turni o usi ne mette.
@export var state_amount: int = 1
## Uno strato per ogni colpo che dà, non per la mossa intera (Hot Air).
@export var state_per_hit: bool = false
## Raddoppia gli strati che ci sono (almeno state_amount in più).
@export var state_doubles: bool = false
## Un giro in più (bruciatura e carico: uno strato o una carica in più).
@export var state_longer: bool = false
## Giri in più oltre alla durata normale (indebolito, armatura rotta, corrotto).
@export var state_extra_rounds: int = 0
## Più forte del normale: indebolito = la parte di danno che fa il boss;
## armatura rotta = danno in più (0.5 = +50%). 0 = i numeri di duel.tres.
@export var state_strength: float = 0.0
## Il corrotto non finisce più.
@export var state_endless: bool = false
## Riporta il corrotto alla durata normale, anche se non finiva più.
@export var state_resets: bool = false

@export_group("Condizioni ed effetti")
@export var bonuses: Array[DuelMoveBonus] = []
@export var effects: Array[DuelMoveEffect] = []

@export_group("Nel turno del boss")
## Il secondo uso della mossa: come aiuta chi il boss sta per colpire. Vuoto =
## quello di riserva (duel.tres).
@export var intervention: DuelIntervention
## Non si usa in difesa: nel turno del boss la sua voce resta spenta.
@export var attack_only: bool = false


## Vero se la mossa colpisce il boss (al lancio o, se è in ritardo, dopo).
func strikes() -> bool:
	return damage > 0.0 or boss_life_share > 0.0


## Vero se la sua chiusura può aprirla un compagno: chiude, colpisce, e non
## toglie una parte fissa della vita (che non si moltiplica). Vale anche per il fuoco
## delle tacche (Doomlight), che non colpisce.
func closes_with_companion() -> bool:
	return role == Role.CLOSE and (damage > 0.0 or effect_of(DuelMoveEffect.Kind.KINDLE) != null) and boss_life_share <= 0.0


## Vero se aiuta solo il domatore, senza chiederlo.
func is_for_tamer() -> bool:
	return not strikes() and effects.any(func(effect: DuelMoveEffect) -> bool: return effect.on_tamer)


## Vero se chiede su chi va (scudo, cura, protezione).
func needs_target() -> bool:
	for effect: DuelMoveEffect in effects:
		if effect.needs_target():
			return true
	return false


## Vero se non tocca il boss ed è tutta per la squadra.
func serves_squad() -> bool:
	return not strikes() and not effects.is_empty() and effects.all(func(effect: DuelMoveEffect) -> bool: return effect.for_squad())


## Il primo effetto di questo tipo, o null.
func effect_of(kind: DuelMoveEffect.Kind) -> DuelMoveEffect:
	for effect: DuelMoveEffect in effects:
		if effect.kind == kind:
			return effect
	return null


## La mossa si posa adesso e colpisce il giro dopo: la scena grande è di allora.
static func strikes_later(move: TechniqueData) -> bool:
	return move != null and move.duel != null and move.duel.delayed


## Vero se riguarda solo chi la lancia: riempie la sua meccanica (Wing Frenzy).
func is_own_only() -> bool:
	return effects.all(func(effect: DuelMoveEffect) -> bool: return effect.kind == DuelMoveEffect.Kind.KEEP_NOTCHES)
