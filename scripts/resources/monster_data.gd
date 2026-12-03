class_name MonsterData
extends Resource
## Dati di un mostro della squadra. Un file .tres per mostro in data/monsters/.

enum Zone { AROUND, FIELD, PERIMETER }
## Come si muove nella sua zona.
## GUARD: resta vicino al domatore, verso il nemico più vicino (Golem).
## ZIGZAG: attraversa il Campo da un lato all'altro (Salamandra).
## PATROL_EDGE: corre lungo il Perimetro verso il lato con più nemici (Kitsune).
## ORBIT: gira in tondo attorno al domatore (Ondina).
## PLANT: si pianta in un punto del Perimetro, sul lato con più nemici, e ogni
## tanto si ripianta (Driade).
## LUNGE: scatta dentro il Campo verso il gruppo di nemici più fitto, si
## ferma un momento e riparte (Kappa).
## Movimenti nuovi delle 8 linee:
## SPIRAL: gira attorno al domatore a spirale dentro il Campo, allargandosi
## fino al bordo esterno del Campo e stringendosi fino al bordo dell'Attorno
## (lumaca).
## WALK_TO_HORDE: cammina senza fermarsi verso il gruppo di nemici più fitto,
## restando nel Campo (tartaruga).
## HOP_BESIDE: resta accanto al domatore e lo segue a balzi (medusa, stadio 1).
## Non ancora programmati (passo 26; finché non ci sono, il mostro resta fermo):
## UNDERGROUND_EDGE: come PATROL_EDGE, ma sottoterra (talpa, stadi 2 e 3).
## SIT_BESIDE: seduto accanto al domatore, lo raggiunge a balzi (lemure, stadio 3).
enum Behavior { GUARD, ZIGZAG, PATROL_EDGE, ORBIT, PLANT, LUNGE, SPIRAL, WALK_TO_HORDE, HOP_BESIDE, UNDERGROUND_EDGE, SIT_BESIDE }
## Le 6 statistiche (DESIGN.md, "I mostri").
enum Stat { POWER, ATTACK_SPEED, COOLDOWN, AREA, REACH, MOVE_SPEED }
## I nomi delle statistiche e che cosa cambiano, nell'ordine di Stat (per le carte).
const STAT_NAMES: PackedStringArray = ["Potenza", "Velocità d'attacco", "Ricarica", "Area", "Portata", "Velocità di movimento"]
const STAT_EFFECTS: PackedStringArray = [
	"Più danno dall'attacco base e dalle tecniche",
	"L'attacco base parte più spesso",
	"Le tecniche tornano prima",
	"Zone colpite più grandi",
	"Arriva più lontano: gittata delle tecniche e dell'attacco base",
	"Si sposta più in fretta nella sua zona",
]
## Com'è fatto l'attacco base automatico.
## PROJECTILE: un colpo dritto verso il nemico più vicino.
## GROUND_SLAM: colpo a terra che prende tutti quelli attorno al mostro (Golem).
## CONE: cono corto verso il nemico più vicino (Salamandra).
## HOMING: un colpo che insegue il nemico con più HP a schermo (Kitsune).
## BOUNCING: un colpo verso il nemico più vicino che poi rimbalza su altri (Ondina).
## ROOT: una radice sotto il nemico più vicino, che ferisce e rallenta (Driade).
## JET: un getto in linea retta verso il nemico più vicino, che colpisce
## tutti quelli sulla linea (Kappa).
## Attacchi nuovi delle 8 linee (in fondo, per non cambiare i numeri di quelli sopra):
## BURST: base_attack_hits colpi dritti, uno dopo l'altro, verso il nemico più
## vicino (colibrì, Raffica).
## CLAWS: base_attack_hits colpi ravvicinati, uno dopo l'altro, sul nemico più
## vicino: ognuno è un piccolo cerchio attorno a lui (tasso, graffi rapidi).
## TRAIL: nessun colpo; mentre si muove lascia a terra una scia che resta
## base_trail_seconds e punge chi ci passa sopra (lumaca, scia di rovi).
enum BaseAttack { PROJECTILE, GROUND_SLAM, CONE, HOMING, BOUNCING, ROOT, JET, BURST, CLAWS, TRAIL }

@export var display_name: String = ""
## Il ruolo in squadra, in parole: si legge nella schermata di scelta.
@export var role: String = ""
## Il primo tipo è quello dell'attacco base e dà il colore del corpo.
@export var primary_type: TypeData
## Il secondo tipo dà il colore dell'anello. Facoltativo: le 8 linee di oggi
## hanno un elemento solo (vuoto). Per leggerli tutti e due: elements().
@export var secondary_type: TypeData
@export var zone: Zone = Zone.AROUND
@export var behavior: Behavior = Behavior.GUARD
## Velocità in unità al secondo, rispetto al domatore (le zone lo seguono).
@export var move_speed: float = 0.0
## Raggio della sfera, in unità.
@export var radius: float = 0.0
## Sprite del mostro (64x64, da art/sprites/). Se manca, il mostro è una sfera
## del colore del primo tipo.
@export var sprite: Texture2D
## Lato del riquadro dello sprite, in unità: lo sprite appoggia i piedi a terra.
@export var sprite_size: float = 0.0
## Da che parte guarda il disegno: gli sprite si specchiano per guardare verso
## dove vanno. Spento = guarda a sinistra (la regola dei prompt).
@export var sprite_faces_right: bool = false

## Le due tecniche manuali del mostro, una per tipo (i 6 del folklore). Per i
## mostri con gli stadi le tecniche stanno negli stadi: vedi techniques_at().
@export var techniques: Array[TechniqueData] = []

@export_group("Attacco base")
@export var base_attack_kind: BaseAttack = BaseAttack.PROJECTILE
## Danno di un colpo. BURST e CLAWS: di ognuno dei colpi. TRAIL: di ogni
## puntura della scia. È anche il danno base che conta per l'All-Out.
@export var base_damage: float = 0.0
## Secondi tra un attacco base e il successivo. TRAIL: ogni quanto pungono i
## pezzi di scia.
@export var base_attack_interval: float = 0.0
## Portata in unità. GROUND_SLAM: raggio del colpo. CONE: lunghezza del cono.
## HOMING: strada massima del colpo. BOUNCING: quanto lontano cerca il nemico
## successivo a ogni rimbalzo. ROOT e CLAWS: fin dove cerca il nemico più
## vicino. JET: lunghezza del getto. PROJECTILE, BURST e TRAIL non la usano.
@export var base_attack_range: float = 0.0
## JET: larghezza del getto. TRAIL: larghezza della scia. In unità.
@export var base_attack_width: float = 0.0
## ROOT: raggio della radice. CLAWS: raggio di ogni graffio. In unità.
@export var base_attack_radius: float = 0.0
## Quanta velocità toglie ai nemici colpiti (0.3 = il 30%) e per quanti
## secondi di gioco (ROOT, GROUND_SLAM e gli altri attacchi ad area; 0 = non
## rallenta).
@export var base_slow_fraction: float = 0.0
@export var base_slow_seconds: float = 0.0
## Stati che l'attacco base lascia addosso ai nemici colpiti (solo gli
## attacchi ad area: GROUND_SLAM, CONE, ROOT, JET, CLAWS, TRAIL). Bruciatura e
## sanguinamento: danno al secondo (segue la Potenza) e secondi di gioco;
## terrore: secondi di gioco. 0 = niente.
@export var base_burn_damage_per_second: float = 0.0
@export var base_burn_seconds: float = 0.0
@export var base_bleed_damage_per_second: float = 0.0
@export var base_bleed_seconds: float = 0.0
@export var base_terror_seconds: float = 0.0
## BURST e CLAWS: quanti colpi fa ogni attacco, e quanti secondi di gioco
## passano fra un colpo e il successivo (la Velocità d'attacco li accorcia).
@export var base_attack_hits: int = 1
@export var base_hit_gap: float = 0.0
## TRAIL: quanti secondi di gioco resta a terra ogni pezzo di scia, e ogni
## quanta strada (unità) il mostro ne posa uno nuovo.
@export var base_trail_seconds: float = 0.0
@export var base_trail_step: float = 0.0
## BOUNCING: quante volte rimbalza dopo il primo nemico colpito.
@export var base_attack_bounces: int = 0
## CONE: apertura del cono, in gradi.
@export var base_attack_angle_degrees: float = 0.0
## Batteria (lemure): ogni attacco base lanciato la carica di 1; dopo
## battery_sparks attacchi è piena, regala battery_focus di Focus e si svuota
## (0 = nessuna batteria).
@export var battery_sparks: int = 0
@export var battery_focus: float = 0.0

@export_group("Tratto firma")
## Salamandra: quanto Focus in più danno i knockdown delle sue tecniche
## (2 = il doppio; 1 = nessun tratto).
@export var knockdown_focus_multiplier: float = 1.0
## Ondina: Focus ricaricato da ogni tecnica messa in coda dopo una delle sue
## (0 = nessun tratto).
@export var focus_per_later_technique: float = 0.0
## Driade: danno in più che le tecniche di tutta la squadra fanno ai nemici
## rallentati (0.15 = +15%; 0 = nessun tratto).
@export var slowed_technique_damage_bonus: float = 0.0
## Kitsune: danno in più della prima tecnica di ogni raffica lanciata dalla
## coda del Focus, di qualunque mostro sia (0.3 = +30%; 0 = nessun tratto).
@export var first_in_burst_damage_bonus: float = 0.0
## Golem: quando il domatore prende danno risponde con un'onda d'urto attorno
## a sé, al massimo una volta ogni counter_cooldown secondi di gioco
## (0 = nessun tratto). Danno e raggio dell'onda.
@export var counter_cooldown: float = 0.0
@export var counter_damage: float = 0.0
@export var counter_radius: float = 0.0
## Kappa: quanto più in fretta si carica l'All-Out (0.2 = +20%; 0 = nessun
## tratto).
@export var allout_charge_bonus: float = 0.0

@export_group("Comportamento")
## GUARD e HOP_BESIDE: distanza dal domatore a cui si piazza.
@export var guard_distance: float = 0.0
## PATROL_EDGE: ogni quanti secondi ricontrolla qual è il lato con più nemici.
@export var side_check_interval: float = 0.0
## ORBIT: distanza dal domatore a cui gira.
@export var orbit_radius: float = 0.0
## PLANT: ogni quanti secondi di gioco si ripianta.
@export var replant_interval: float = 0.0
## LUNGE: secondi di gioco di pausa tra uno scatto e il successivo.
@export var lunge_pause: float = 0.0
## SPIRAL: quanti giri attorno al domatore per andare dal bordo dell'Attorno
## al bordo esterno del Campo (e altrettanti per tornare).
@export var spiral_turns: float = 0.0
## WALK_TO_HORDE: a che distanza dal centro del gruppo di nemici si ferma.
@export var walk_stop_distance: float = 0.0
## HOP_BESIDE: quanto dura un balzo e quanto la pausa fra un balzo e l'altro,
## in secondi di gioco. Durante il balzo va a move_speed.
@export var hop_seconds: float = 0.0
@export var hop_pause: float = 0.0
## HOP_BESIDE: quanto può allontanarsi dal suo posto accanto al domatore
## prima di saltare per tornarci.
@export var hop_slack: float = 0.0

@export_group("Statistiche e stadi")
## Le 6 statistiche di partenza, sulla scala da 1 a 5 (3 = media). Come
## diventano numeri lo dice data/config/monster_stats.tres; le applica il
## sistema Squadra ai numeri qui sopra e a quelli delle tecniche.
@export_range(1, 5) var power: int = 3
@export_range(1, 5) var attack_speed: int = 3
@export_range(1, 5) var cooldown: int = 3
@export_range(1, 5) var area: int = 3
@export_range(1, 5) var reach: int = 3
@export_range(1, 5) var movement: int = 3
## Il profilo di crescita: le due statistiche che crescono di più a ogni livello.
@export var growth_main_a: Stat = Stat.POWER
@export var growth_main_b: Stat = Stat.ATTACK_SPEED
## I 3 stadi (nome, sprite, movimento, tecniche, passive, evoluzione). Vuoto
## per i 6 mostri del folklore, che usano i campi qui sopra. Con gli stadi,
## sprite, grandezza, verso dello sprite e movimento li prende la Squadra dallo
## stadio in cui è il mostro; velocità e numeri del movimento restano qui.
@export var stages: Array[StageData] = []


## Le tecniche che il mostro ha allo stadio stage (0 = il primo): per i mostri
## con gli stadi, quelle di tutti gli stadi raggiunti, in ordine; per gli
## altri, quelle di techniques.
func techniques_at(stage: int) -> Array[TechniqueData]:
	if stages.is_empty():
		return techniques
	var list: Array[TechniqueData] = []
	for k: int in mini(stage + 1, stages.size()):
		list.append_array(stages[k].techniques)
	return list


## Gli elementi del mostro: il primo e, se c'è, il secondo.
func elements() -> Array[TypeData]:
	var list: Array[TypeData] = []
	if primary_type != null:
		list.append(primary_type)
	if secondary_type != null and secondary_type != primary_type:
		list.append(secondary_type)
	return list


## Il nome del mostro allo stadio stage (0 = il primo): per i mostri con gli
## stadi, quello dello stadio; per gli altri, display_name.
func name_at(stage: int) -> String:
	if stages.is_empty():
		return display_name
	return stages[clampi(stage, 0, stages.size() - 1)].display_name


## Lo sprite del mostro allo stadio stage (0 = il primo): per i mostri con gli
## stadi, quello dello stadio; per gli altri, sprite.
func sprite_at(stage: int) -> Texture2D:
	if stages.is_empty():
		return sprite
	return stages[clampi(stage, 0, stages.size() - 1)].sprite


## La statistica stat sulla scala da 1 a 5.
func stat_value(stat: Stat) -> int:
	match stat:
		Stat.POWER:
			return power
		Stat.ATTACK_SPEED:
			return attack_speed
		Stat.COOLDOWN:
			return cooldown
		Stat.AREA:
			return area
		Stat.REACH:
			return reach
		_:
			return movement

