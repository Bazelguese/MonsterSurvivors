class_name FruitData
extends Resource
## Un frutto che cambia l'attacco base di chi lo mangia, con due effetti: uno nell'orda e uno nel
## duello. Progetto: docs/superpowers/specs/2026-12-28-frutti-attacco-base-design.md. Un file per
## frutto in data/fruits/, scritti da tools/fruits.py.

## Quale parte del colpo tocca, nell'ordine in cui si montano.
enum Part { COUNT, BUILD, ROAD, TOUCH, STATE, AFTER, BODY }
## BACK: va e torna. ORBIT: gira attorno al mostro.
enum Road { NONE, BACK, ORBIT }
## DAMAGE: danni in più. FULL_LIFE: danni in più a vita piena. RETURN: torna il giro dopo.
## THORNS: chi lo colpisce si ferisce. PIPS: acini che scoppiano coi colpi dei compagni.
## STATE: lascia lo stato, a volte. TOLL: il primo attacco del boss gli costa vita.
## POOL: una pozza sotto il boss.
enum Duel { NONE, DAMAGE, FULL_LIFE, RETURN, THORNS, PIPS, STATE, TOLL, POOL }

@export var display_name: String = ""
## "Nell'orda, i colpi ..." e "Nel duello: ...".
@export var horde_text: String = ""
@export var duel_text: String = ""
@export var part: Part = Part.COUNT
@export var normal: FruitNumbers
## Mangiato due volte.
@export var ripe: FruitNumbers
@export var road: Road = Road.NONE
## L'elemento di cui lascia lo stato.
@export var state: TypeData
## Il colpo diventa un raggio continuo.
@export var beam: bool = false
@export var duel: Duel = Duel.NONE


func numbers(is_ripe: bool) -> FruitNumbers:
	return ripe if is_ripe else normal
