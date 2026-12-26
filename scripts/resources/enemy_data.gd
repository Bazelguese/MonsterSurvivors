class_name EnemyData
extends Resource
## Dati di un tipo di nemico dell'orda. Un file .tres per tipo in data/enemies/.
## Un nemico può essere la versione corrotta di una creatura del roster
## (monster + stage): allora sprite, verso e "fluttua" si prendono dallo
## stadio di quella linea, e lo shader della corruzione lo fa viola con gli
## occhi rossi. Senza creatura resta un disco dei colori qui sotto.

@export var display_name: String = ""
## I tipi del nemico: nessuno, uno o due. Decidono a quali colpi è debole.
@export var types: Array[TypeData] = []
@export var max_hp: float = 0.0
## Velocità in unità al secondo.
@export var move_speed: float = 0.0
## Arrivato a toccare il domatore, il nemico si ferma e lo colpisce.
## Danno di ogni colpo.
@export var attack_damage: float = 0.0
## Secondi di gioco tra un colpo e il successivo.
@export var attack_interval: float = 0.0
## Secondi di gioco tra l'arrivo e il primo colpo. Se smette di toccare il
## domatore, al prossimo arrivo aspetta di nuovo.
@export var attack_windup: float = 0.0
## Raggio in unità: vale sia per il disegno sia per le collisioni.
@export var radius: float = 0.0
@export var color: Color = Color.WHITE
## Colore della fascia esterna: quello del secondo tipo. Con un tipo solo va
## messo uguale a "color".
@export var ring_color: Color = Color.WHITE
## Sprite del nemico, se non è una creatura del roster (da art/sprites/).
## Se manca anche la creatura, il nemico è disegnato come un disco dei colori sopra.
@export var sprite: Texture2D
## Lato del riquadro dello sprite, in unità: lo sprite appoggia i piedi a terra.
## Non cambia le collisioni, che usano "radius". Vale anche per le creature
## (il nemico ha la sua grandezza, non quella del mostro della squadra).
@export var sprite_size: float = 0.0
## Da che parte guarda il disegno: gli sprite si specchiano per guardare verso
## dove vanno. Spento = guarda a sinistra (la regola dei prompt). Per le
## creature si prende dallo stadio.
@export var sprite_faces_right: bool = false
## Sta sospeso da terra: fluttua, vola o galleggia. Invece di saltellare
## ondeggia a mezz'aria, e non alza polvere quando si muove. Per le creature
## si prende dallo stadio.
@export var floats: bool = false

@export_group("Creatura")
## La linea di mostri di cui il nemico è la versione corrotta (vuoto = nessuna).
@export var monster: MonsterData
## Lo stadio di quella linea (1, 2 o 3). L'orda normale usa 1 e 2; il 3 è per
## élite e boss (deciso da Davide il 2026-12-03).
@export_range(1, 3) var stage: int = 1

@export_group("Élite")
## Un élite (ai minuti 3, 5, 7 e 9): non nasce mai a caso con l'orda, arriva
## solo quando lo chiede la scaletta delle ondate (WaveData.elites). Più grande,
## con molta più vita, e non va a terra con un colpo solo: ha la barra di
## Squilibrio (deciso da Davide il 2026-12-03: stadio 3 della linea).
@export var elite: bool = false
## Colpi di tecnica sulla sua debolezza che servono per mandarlo a terra (la
## barra di Squilibrio). Dopo il knockdown la barra si riazzera.
@export var stagger_hits: int = 0
## Quanta parte delle spinte dei colpi subisce (1 = tutta, 0 = non si sposta).
@export_range(0.0, 1.0, 0.05) var knockback_taken: float = 1.0
## Sconfitto, resta a terra per tanti secondi di gioco prima di sparire (lì
## arriverà il patto di reclutamento): non attacca, non si muove, non prende
## colpi. 0 = sparisce subito, come i comuni (deciso da Davide: 8 s).
@export var defeated_seconds: float = 0.0
## Quanti nemici comuni vale in esperienza per il mostro che gli dà il colpo
## finale (1 = come un comune). Un élite ne vale molti (deciso da Davide il
## 2026-12-03: "molta esperienza al mostro che l'ha finito").
@export var xp_worth: float = 1.0

@export_group("Attacchi dell'élite")
## Le tecniche della sua linea che l'élite usa contro il domatore (deciso da
## Davide il 2026-12-03), a turno. Ogni attacco ha l'area segnata a terra un
## attimo prima, così si può schivare (sistema EliteAttacks). Forma e
## grandezza dell'area sono quelle della tecnica; NO_AIM con un raggio è un
## cerchio attorno all'élite; Thunderhead e Crystal Shower sono tanti
## cerchi piccoli sparsi (vedi data/config/elite_attacks.tres).
## Con le mosse (passo M29, risposta 4 di Davide del 2026-12-04): le 2 mosse
## di prima del metodo delle mosse, coi nomi nuovi, e coi loro numeri e aree
## di allora. Della mossa l'élite usa solo forma, gittata e area (più velocità
## e altezza di balzi e cariche): non le meccaniche delle linee (ardore,
## battito, fame...), né la barriera di Hedgehog, che per lui resta un colpo
## attorno a sé; il danno è il suo (elite_attack_damage).
@export var elite_techniques: Array[TechniqueData] = []
## Secondi di gioco fra un attacco e il successivo (anche dall'arrivo al primo).
@export var elite_attack_interval: float = 0.0
## Secondi di gioco in cui l'area resta segnata a terra prima del colpo.
@export var elite_telegraph_seconds: float = 0.0
## Danno al domatore se è ancora dentro l'area quando il colpo parte.
@export var elite_attack_damage: float = 0.0
## Mira verso dove sta andando il domatore: il punto in cui sarebbe fra
## tanti secondi di gioco, se continuasse così (0 = dov'è adesso).
@export var elite_aim_lead_seconds: float = 0.0


## Lo stadio della creatura, o null se il nemico non è una creatura.
func stage_data() -> StageData:
	if monster == null or monster.stages.is_empty():
		return null
	return monster.stages[clampi(stage - 1, 0, monster.stages.size() - 1)]


## Lo sprite da disegnare: quello dello stadio della creatura, se c'è.
func draw_sprite() -> Texture2D:
	var from_stage: StageData = stage_data()
	return from_stage.sprite if from_stage != null else sprite


## Vero se il disegno guarda a destra.
func draws_facing_right() -> bool:
	var from_stage: StageData = stage_data()
	return from_stage.sprite_faces_right if from_stage != null else sprite_faces_right


## Vero se il nemico sta sospeso da terra.
func is_floating() -> bool:
	var from_stage: StageData = stage_data()
	return from_stage.floats if from_stage != null else floats
