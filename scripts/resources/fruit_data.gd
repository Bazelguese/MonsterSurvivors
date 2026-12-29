class_name FruitData
extends Resource
## Un frutto che cambia l'attacco base di chi lo mangia, con due effetti: uno nell'orda e uno nel
## duello. Progetto: docs/superpowers/specs/2026-12-28-frutti-attacco-base-design.md. Un file per
## frutto in data/fruits/, scritti da tools/fruits.py.

## Quale parte del colpo tocca, nell'ordine in cui si montano.
enum Part { COUNT, BUILD, ROAD, TOUCH, STATE, AFTER, BODY }
## Come stanno i colpi in più: di lato (SIDE), a ventaglio (FAN), uno per lato (AROUND), a coppie
## legate da un picciolo (TIED).
enum Layout { SIDE, FAN, AROUND, TIED }
## Cos'è il colpo: un raggio continuo (BEAM), una cosa che cade dal cielo (SKY), l'attacco di un
## compagno (MATE), ogni volta un frutto a caso (SURPRISE).
enum Body { NONE, BEAM, SKY, MATE, SURPRISE }
## BACK: va e torna. ORBIT: gira attorno al mostro. SEEK: insegue. SPIRAL: gira e si allarga.
## BOUNCE: rimbalza. HIDE: sparisce e riappare su un nemico. GUARD: aspetta attorno al domatore.
enum Road { NONE, BACK, ORBIT, SEEK, SPIRAL, BOUNCE, HIDE, GUARD }
## Ferma chi tocca: lo terrorizza, lo stordisce, lo inchioda. Sullo stesso nemico, confusione compresa,
## una volta ogni tanto (FruitConfig.hold_rest).
enum Hold { NONE, TERROR, STUN, PIN }
## DAMAGE: danni in più. FULL_LIFE: danni in più a vita piena. RETURN: torna il giro dopo.
## THORNS: chi lo colpisce si ferisce. PIPS: acini che scoppiano coi colpi dei compagni.
## STATE: lascia lo stato, a volte. TOLL: il primo attacco del boss gli costa vita.
## POOL: una pozza sotto il boss. HITS: tanti colpi più piccoli. NTH_ROUND: enorme ogni tanti giri.
## MATE_ADDS: un compagno ci mette del suo. GHOST: ogni due attacchi, un fantasma che colpisce a fine
## giro. MATE_BOOST: il prossimo compagno fa di più. GAMBLE: danni in più a caso. TIRED: di più, ma
## quel turno non interviene. STREAK: di più per ogni giro di fila. CHARGE: carica l'All-Out. FOCUS: ne
## torna di più. DISTRACT: apre le chiusure dei compagni. STAGGER: Squilibrio. AMBUSH: di più se nel
## giro prima non ha agito. GUARD_TAMER: il prossimo colpo sul domatore è più debole. FRIGHTEN: a volte
## il prossimo attacco del boss è più debole. FEWER: ogni due attacchi il prossimo del boss ha meno
## colpi. LURE: in quel turno il boss attacca solo lui. PIERCE: la resistenza non conta. BURST, BOLT:
## ogni due attacchi, danni in più o un fulmine. DOWNED: di più se il boss è a terra. SEED: fiorisce il
## giro dopo. LEECH: recupera una parte del danno. LENGTHEN: gli stati del boss durano di più. READY:
## interviene a forza piena anche se ha agito. SHIELD: uno scudo a chi ha meno vita. UNNOTICED: il boss lo
## punta meno. MATE_MARK: il segno del compagno che ha agito prima. SURPRISE: un frutto a caso ogni giro.
enum Duel { NONE, DAMAGE, FULL_LIFE, RETURN, THORNS, PIPS, STATE, TOLL, POOL, HITS, NTH_ROUND, MATE_ADDS, GHOST, MATE_BOOST, GAMBLE, TIRED, STREAK, CHARGE, FOCUS, DISTRACT, STAGGER, AMBUSH, GUARD_TAMER, FRIGHTEN, FEWER, LURE, PIERCE, BURST, BOLT, DOWNED, SEED, LEECH, LENGTHEN, READY, SHIELD, UNNOTICED, MATE_MARK, SURPRISE }

@export var display_name: String = ""
## "Nell'orda, i colpi ..." e "Nel duello: ...".
@export var horde_text: String = ""
@export var duel_text: String = ""
@export var part: Part = Part.COUNT
## La pagina del pannello di prova.
@export var page: int = 0
@export var normal: FruitNumbers
## Mangiato due volte.
@export var ripe: FruitNumbers
@export var layout: Layout = Layout.SIDE
@export var road: Road = Road.NONE
## L'elemento di cui lascia lo stato.
@export var state: TypeData
## Come ferma chi tocca. tint: il colore che dà al colpo, o quello dei suoi fulmini.
@export var hold: Hold = Hold.NONE
@export var tint: TypeData
@export var body: Body = Body.NONE
@export var duel: Duel = Duel.NONE
## DISTRACT: come lascia il boss.
@export var duel_opening: DuelOpeningData
## Il nome del suo modello in art/attack_fruits/ (tools/attack_fruit_model.py). Il nome e non il file:
## 45 modelli si leggono solo quando servono. Vuoto = non ce l'ha ancora.
@export var look: StringName = &""

const LOOKS: String = "res://art/attack_fruits/%s%s"


func model() -> PackedScene:
	return _look(".glb") as PackedScene


func cloth() -> Texture2D:
	return _look("_cloth.png") as Texture2D


func photo() -> Texture2D:
	return _look("_photo.png") as Texture2D


func _look(end: String) -> Resource:
	var path: String = LOOKS % [look, end]
	return load(path) if look != &"" and ResourceLoader.exists(path) else null


func numbers(is_ripe: bool) -> FruitNumbers:
	return ripe if is_ripe else normal
