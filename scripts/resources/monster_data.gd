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
enum Behavior { GUARD, ZIGZAG, PATROL_EDGE, ORBIT, PLANT, LUNGE }
## Com'è fatto l'attacco base automatico.
## PROJECTILE: un colpo dritto verso il nemico più vicino.
## GROUND_SLAM: colpo a terra che prende tutti quelli attorno al mostro (Golem).
## CONE: cono corto verso il nemico più vicino (Salamandra).
## HOMING: un colpo che insegue il nemico con più HP a schermo (Kitsune).
## BOUNCING: un colpo verso il nemico più vicino che poi rimbalza su altri (Ondina).
## ROOT: una radice sotto il nemico più vicino, che ferisce e rallenta (Driade).
## JET: un getto in linea retta verso il nemico più vicino, che colpisce
## tutti quelli sulla linea (Kappa).
enum BaseAttack { PROJECTILE, GROUND_SLAM, CONE, HOMING, BOUNCING, ROOT, JET }

@export var display_name: String = ""
## Il ruolo in squadra, in parole: si legge nella schermata di scelta.
@export var role: String = ""
## Il primo tipo è quello dell'attacco base e dà il colore del corpo.
@export var primary_type: TypeData
## Il secondo tipo dà il colore dell'anello.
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
## Sta sospeso da terra: fluttua, vola o galleggia. Invece di saltellare
## ondeggia a mezz'aria, e non alza polvere quando si muove.
@export var floats: bool = false

## Le due tecniche manuali del mostro, una per tipo.
@export var techniques: Array[TechniqueData] = []

@export_group("Attacco base")
@export var base_attack_kind: BaseAttack = BaseAttack.PROJECTILE
## Come si vede l'attacco base quando colpisce un'area: AUTO sceglie dalla
## forma, oppure una variante (vedi AttackInfo.Vfx). Non cambia il gioco.
@export var base_attack_vfx: AttackInfo.Vfx = AttackInfo.Vfx.AUTO
## Un effetto preciso (un file di data/vfx/) per l'attacco base ad area, al
## posto di quello scelto dalla forma. Vuoto = decide base_attack_vfx.
@export var base_attack_vfx_sheet: VfxSheet
@export var base_damage: float = 0.0
## Secondi tra un attacco base e il successivo.
@export var base_attack_interval: float = 0.0
## Portata in unità. GROUND_SLAM: raggio del colpo. CONE: lunghezza del cono.
## HOMING: strada massima del colpo. BOUNCING: quanto lontano cerca il nemico
## successivo a ogni rimbalzo. ROOT: fin dove cerca il nemico più vicino.
## JET: lunghezza del getto. PROJECTILE non la usa.
@export var base_attack_range: float = 0.0
## JET: larghezza del getto, in unità.
@export var base_attack_width: float = 0.0
## ROOT: raggio della radice, in unità.
@export var base_attack_radius: float = 0.0
## ROOT: quanta velocità toglie ai nemici colpiti (0.3 = il 30%) e per quanti
## secondi di gioco.
@export var base_slow_fraction: float = 0.0
@export var base_slow_seconds: float = 0.0
## BOUNCING: quante volte rimbalza dopo il primo nemico colpito.
@export var base_attack_bounces: int = 0
## CONE: apertura del cono, in gradi.
@export var base_attack_angle_degrees: float = 0.0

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
## GUARD: distanza dal domatore a cui si piazza.
@export var guard_distance: float = 0.0
## PATROL_EDGE: ogni quanti secondi ricontrolla qual è il lato con più nemici.
@export var side_check_interval: float = 0.0
## ORBIT: distanza dal domatore a cui gira.
@export var orbit_radius: float = 0.0
## PLANT: ogni quanti secondi di gioco si ripianta.
@export var replant_interval: float = 0.0
## LUNGE: secondi di gioco di pausa tra uno scatto e il successivo.
@export var lunge_pause: float = 0.0
