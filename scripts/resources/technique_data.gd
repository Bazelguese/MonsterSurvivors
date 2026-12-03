class_name TechniqueData
extends Resource
## Dati di una tecnica manuale. Un file .tres per tecnica in data/techniques/.

## Forma dell'area, come nella tabella del design.
## LINE: linea che parte dal mostro. CIRCLE: cerchio a distanza.
## CONE: cono che parte dal mostro. NO_AIM: senza mira.
enum Shape { LINE, CIRCLE, CONE, NO_AIM }
## Cosa fa quando viene lanciata.
## DAMAGE: danno nell'area (Frana, Eruzione).
## DAMAGE_AND_BURN: danno, poi l'area resta a terra e fa danno nel tempo
## (Colata: terreno ardente; Rovi).
## DASH: il mostro percorre la linea e colpisce chi incontra (Scatto di volpe).
## DECOY: un'illusione attira i nemici (Inganno).
## SHIELD: scudo al domatore (Corteccia).
## KNOCKBACK: danno nell'area e nemici respinti lontano dal mostro (Marea).
## HEAL_AND_SCALD: cura il domatore e fa danno ai nemici attorno a lui (Fonte termale).
## STUN: i nemici nell'area restano storditi (Nebbia).
## PULL: un gorgo trascina verso il centro i nemici nell'area (Gorgo).
## ALLOUT_BOOST: la prossima tecnica della squadra carica di più l'All-Out (Inchino).
enum Effect { DAMAGE, DAMAGE_AND_BURN, DASH, DECOY, SHIELD, KNOCKBACK, HEAL_AND_SCALD, STUN, PULL, ALLOUT_BOOST }

@export var display_name: String = ""
## Il tipo della tecnica: uno dei due tipi del mostro.
@export var type: TypeData
## Secondi di gioco tra un uso e il successivo.
@export var cooldown: float = 0.0

@export_group("Forma")
@export var shape: Shape = Shape.CIRCLE
## Gittata in unità: fin dove arriva dal mostro. Non usata da NO_AIM.
@export var attack_range: float = 0.0
## LINE: larghezza della linea, in unità.
@export var width: float = 0.0
## CIRCLE: raggio del cerchio, in unità.
@export var radius: float = 0.0
## CONE: apertura del cono, in gradi.
@export var angle_degrees: float = 0.0

@export_group("Effetto")
@export var effect: Effect = Effect.DAMAGE
## Danno inflitto al lancio.
@export var damage: float = 0.0
## Durata in secondi dell'effetto che resta (area a terra, illusione, scudo, gorgo).
@export var duration: float = 0.0
## DAMAGE_AND_BURN: danno al secondo dell'area che resta a terra.
@export var damage_per_second: float = 0.0
## Moltiplicatore del danno sui nemici già a terra (Eruzione: 2; 1 = nessuno).
@export var downed_damage_multiplier: float = 1.0
## KNOCKBACK: di quante unità vengono respinti i nemici.
@export var knockback_distance: float = 0.0
## HEAL_AND_SCALD: quota degli HP massimi restituita al domatore (0.15 = 15%).
@export var heal_fraction: float = 0.0
## STUN: per quanti secondi di gioco i nemici restano storditi.
@export var stun_seconds: float = 0.0
## PULL: velocità, in unità al secondo, con cui i nemici vengono trascinati.
@export var pull_speed: float = 0.0
## ALLOUT_BOOST: per quanto vale la tecnica successiva nella carica
## dell'All-Out (2 = il doppio).
@export var allout_charge_multiplier: float = 1.0
## DASH: velocità con cui il mostro percorre la linea, in unità al secondo.
@export var dash_speed: float = 0.0

@export_group("Stati sul nemico")
## Bruciatura (furetto) e sanguinamento (tartaruga, tasso): danno al secondo
## che resta addosso ai nemici colpiti, e per quanti secondi di gioco
## (0 = niente). Il danno al secondo segue la Potenza del mostro.
@export var burn_damage_per_second: float = 0.0
@export var burn_seconds: float = 0.0
@export var bleed_damage_per_second: float = 0.0
@export var bleed_seconds: float = 0.0
## Per quanti secondi di gioco i nemici colpiti restano terrorizzati: scappano
## dal domatore e non attaccano (0 = no).
@export var terror_seconds: float = 0.0
