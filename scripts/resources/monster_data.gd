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
## UNDERGROUND_EDGE: come PATROL_EDGE, ma sottoterra (talpa, stadi 2 e 3):
## mentre si sposta lungo l'anello è sotto terra (si vede solo la terra
## smossa), quando si ferma spunta fuori.
## SIT_BESIDE: seduto accanto al domatore, a guard_distance dalla parte in cui
## si trova; sta fermo nel mondo e, quando il domatore lo lascia indietro di
## più di hop_slack, lo raggiunge con un balzo solo ad arco (leap_speed,
## leap_height) e si risiede; fra un balzo e l'altro almeno hop_pause
## (lemure, stadio 3).
## LURE_LIGHT: come WALK_TO_HORDE, ma ogni lure_interval secondi di cammino si
## ferma per lure_seconds e accende l'esca-luce: i nemici entro lure_radius da
## lei (non i terrorizzati, che ne scappano) vengono tirati verso di lei a
## lure_pull_speed (tartaruga, stadio 3: Luce esca).
## FOLLOW_FIRE: come WALK_TO_HORDE, ma va dove bruciano più nemici; se non brucia
## nessuno, verso il gruppo più fitto (scarabeo).
## CANNON: come PATROL_EDGE, ma finché ha qualcosa nella riserva (gauge) sta fermo nel
## mondo; finita, va sul lato dove i nemici sono di più e più in fila (barracuda).
## STALK: come WALK_TO_HORDE, ma va addosso alla sua preda (formica).
## SPRINT: non si ferma mai: passa accanto al nemico più vicino e corre già verso il prossimo, finché ha
## fiato (ghepardo).
enum Behavior { GUARD, ZIGZAG, PATROL_EDGE, ORBIT, PLANT, LUNGE, SPIRAL, WALK_TO_HORDE, HOP_BESIDE, UNDERGROUND_EDGE, SIT_BESIDE, LURE_LIGHT, FOLLOW_FIRE, CANNON, STALK, SPRINT, DUEL, KICKABOUT, CROSS_OVER }
## Le 10 statistiche (DESIGN.md, "I mostri"). Le aggiunte (vita dei mostri,
## 2026-12-19; Affinità, 2026-12-26) sono in fondo, così i numeri delle altre
## nei file non cambiano.
enum Stat { POWER, ATTACK_SPEED, COOLDOWN, AREA, REACH, MOVE_SPEED, LIFE, DEFENSE, MAGIC_DEFENSE, AFFINITY }
## L'ordine in cui si leggono sullo schermo (quello della wiki).
const STAT_ORDER: PackedInt32Array = [Stat.POWER, Stat.AFFINITY, Stat.ATTACK_SPEED, Stat.COOLDOWN, Stat.AREA, Stat.REACH, Stat.MOVE_SPEED, Stat.LIFE, Stat.DEFENSE, Stat.MAGIC_DEFENSE]
## I nomi delle statistiche e che cosa cambiano, nell'ordine di Stat (per le carte).
const STAT_NAMES: PackedStringArray = ["Potenza", "Velocità d'attacco", "Ricarica", "Area", "Portata", "Velocità di movimento", "Vita", "Difesa", "Difesa magica", "Affinità"]
## Gli stessi nomi, corti: per le caselle strette.
const STAT_SHORT: PackedStringArray = ["Potenza", "Vel. attacco", "Ricarica", "Area", "Portata", "Vel. movimento", "Vita", "Difesa", "Dif. magica", "Affinità"]
const STAT_EFFECTS: PackedStringArray = [
	"Più danno dall'attacco base e dalle tecniche",
	"L'attacco base parte più spesso",
	"Le tecniche tornano prima",
	"Zone colpite più grandi",
	"Arriva più lontano: gittata delle tecniche e dell'attacco base",
	"Si sposta più in fretta nella sua zona",
	"Regge più colpi di élite e boss",
	"Prende meno danno dai colpi fisici",
	"Prende meno danno dai colpi magici",
	"Stati, cure, scudi e potenziamenti più forti",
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
## GLANCE: guarda da lontano un nemico solo, il più vicino fra quelli che hanno meno
## presagi, e gliene lascia uno (falena, Occhiata).
## SENTRY: una scheggia sul nemico più vicino al domatore, dovunque stia il mostro (sfinge).
## BUTT: una carica corta contro il nemico più vicino al domatore, poi torna al suo posto
## (montone, Zuccata). I colpi li dà SquadCharges.
## SWOOP: una picchiata sul nemico più vicino a lui, poi risale (pipistrello, Graffio).
## GULP: colpisce il nemico più vicino a lui e lo tira a sé (axolotl, Risucchio).
## TWIN: due colpi insieme, uno sul nemico più vicino al mostro e uno su chi guarda il secondo
## occhio (cavalluccio, Due schizzi). SPARK: un nemico solo; a riserva piena salta su altri
## base_attack_bounces (scoiattolo, Scintilla).
## LOB: una palla lanciata in alto, che cade sul nemico più vicino dopo base_attack_flight secondi e
## prende chi gli sta attorno (elefante). EMBER: una favilla che vola e scoppia sul più vicino (upupa).
## FLASH: una scintilla sul nemico più vicino; a riserva piena (la luce accesa) prende anche chi gli sta
## attaccato, entro base_attack_radius (lucciola, Lampo).
## PASSING: un morso a chi ha a portata mentre gli passa accanto, uno solo (ghepardo, Falcata).
## BONE: un osso cade dall'alto dopo base_attack_flight secondi, su un élite a portata o sul nemico più
## vicino al domatore, e prende chi sta entro base_attack_radius (gipeto, Osso in testa).
## THREAD: un filo di seta sul nemico più vicino, e resta attaccato (bruco, Filo di seta).
## FIN: un cono largo e corto che spinge i nemici o li tira, secondo la marea (megattera, Pinnata).
## PELLET: una pallina di sabbia sul nemico più vicino al castello, o al domatore; prende chi sta entro
## base_attack_radius (granchio, Pallina).
## HOP: di testa in testa: il salto sul nemico più vicino, e da lì sul prossimo (ratto canguro).
## COIL: un giro stretto attorno al domatore, largo base_attack_range, che prende tutti (serpente, Spira).
## SLAP: una manata al nemico più vicino, una mano per volta: quella più e quella meno (geco, Schiaffo).
## HUG: ogni bocca libera afferra il nemico più vicino, chi è già nella presa prende un morso (stella canestro).
enum BaseAttack { PROJECTILE, GROUND_SLAM, CONE, HOMING, BOUNCING, ROOT, JET, BURST, CLAWS, TRAIL, GLANCE, SENTRY, BUTT, SWOOP, GULP, TWIN, SPARK, LOB, EMBER, FLASH, PASSING, BONE, THREAD, HEADER, JAB, KICK, SPINES, CHILD, CROSSING, WIRE, LICK, STAB, NUDGE, STOOP, NET, FIN, PELLET, HOP, COIL, SLAP, HUG }

@export var display_name: String = ""
## Il ruolo in squadra, in parole: si legge nella schermata di scelta.
@export var role: String = ""
## Come combatte, in una frase che segue il ruolo: "Duellista incendiario: scatta in mezzo ai nemici, ...".
@export var pitch: String = ""
## Il primo tipo è quello dell'attacco base e dà il colore del corpo.
@export var primary_type: TypeData
## Il secondo tipo dà il colore dell'anello. Facoltativo: le 8 linee di oggi
## hanno un elemento solo (vuoto). Per leggerli tutti e due: elements().
@export var secondary_type: TypeData
## Da che stadio ha anche il secondo (0 = dall'inizio).
@export_range(0, 2) var second_from_stage: int = 0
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
## Ha le ossa anche nella partita, non solo nel duello (docs/PIANO_SCHELETRI.md, passo SK5).
@export var bones_on_field: bool = false
## Sta sospeso da terra: fluttua, vola o galleggia. Invece di saltellare
## ondeggia a mezz'aria, e non alza polvere quando si muove.
@export var floats: bool = false

@export_group("Attacco base")
@export var base_attack_kind: BaseAttack = BaseAttack.PROJECTILE
## Come si vede l'attacco base quando colpisce un'area: AUTO sceglie dalla
## forma, oppure una variante (vedi TechniqueData.Vfx). Non cambia il gioco.
@export var base_attack_vfx: TechniqueData.Vfx = TechniqueData.Vfx.AUTO
## Un effetto preciso (un file di data/vfx/) per l'attacco base ad area, al
## posto di quello scelto dalla forma. Vuoto = decide base_attack_vfx.
@export var base_attack_vfx_sheet: VfxSheet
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
## GULP: di quanto tira a sé chi colpisce.
@export var base_attack_pull: float = 0.0
@export var base_attack_radius: float = 0.0
## LOB ed EMBER: quanti secondi di gioco vola prima di arrivare, e quanto in alto passa.
@export var base_attack_flight: float = 0.0
## GROUND_SLAM: di quanto spinge via chi prende (rana).
@export var base_attack_push: float = 0.0
@export var base_attack_height: float = 0.0
## Quanta velocità toglie ai nemici colpiti (0.3 = il 30%) e per quanti
## secondi di gioco (ROOT, GROUND_SLAM e gli altri attacchi ad area; 0 = non
## rallenta).
@export var base_slow_fraction: float = 0.0
@export var base_slow_seconds: float = 0.0
## Stati che l'attacco base lascia addosso ai nemici colpiti (solo gli
## attacchi ad area: GROUND_SLAM, CONE, ROOT, JET, CLAWS, TRAIL). Bruciatura:
## danno al secondo (segue la Potenza) e secondi di gioco; terrore: secondi di
## gioco. 0 = niente. (Gli stati li danno le tecniche, DESIGN.md: oggi nessun
## mostro li usa.)
@export var base_burn_damage_per_second: float = 0.0
@export var base_burn_seconds: float = 0.0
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
## Frutti: il suo attacco quando si stacca da lui e vola (vuoto = non può mangiarne), e quanti ne
## tiene a ogni stadio.
@export var base_shot: BaseShotData
@export var fruit_slots: PackedInt32Array = [2, 3, 3]
## CONE: apertura del cono, in gradi.
@export var base_attack_angle_degrees: float = 0.0
## Batteria (lemure): ogni attacco base lanciato la carica di 1; dopo
## battery_sparks attacchi è piena, regala battery_focus di Focus e si svuota
## (0 = nessuna batteria).
@export var battery_sparks: int = 0
@export var battery_focus: float = 0.0

@export_group("Rovi")
## I rovi che crescono (lumaca, MOSSE.md sezione 8): i suoi rovi (i pezzi
## della scia, il Campo di rovi quando lo lancia lei, i rovi che il Frond Fan
## fa nascere) sono vivi. Partono piccoli e crescono a gradini: dopo
## bramble_grow_seconds secondi di gioco a terra sono al massimo, in
## bramble_growth_steps gradini uguali (0 = i suoi rovi non crescono). Al
## massimo pungono bramble_max_damage_multiplier volte tanto e sono
## bramble_max_size_multiplier volte più larghi; a metà strada, metà del di più.
@export var bramble_grow_seconds: float = 0.0
@export var bramble_growth_steps: int = 0
@export var bramble_max_damage_multiplier: float = 1.0
@export var bramble_max_size_multiplier: float = 1.0

@export_group("Ardore")
## L'ardore (furetto, MOSSE.md sezione 8): una fiamma sulla maschera che va da
## 0 a ardor_max (0 = il mostro non ha l'ardore). Cresce di ardor_per_dash a
## ogni sua tecnica che lo sposta (scatti e balzi)
## e di ardor_per_thrust a ogni attacco base che colpisce almeno un nemico (la
## stoccata a segno). Dopo ardor_idle_seconds secondi di gioco senza crescere
## si spegne di ardor_fade_per_second al secondo. Più è accesa, più fanno
## danno le sue tecniche: fino a +ardor_damage_bonus (0.5 = +50%) a ardore
## pieno, in proporzione. Le tecniche che lo consumano (Flèche,
## TechniqueData.spends_ardor) usano i loro numeri al posto di questi.
@export var ardor_max: float = 0.0
@export var ardor_per_dash: float = 0.0
@export var ardor_per_thrust: float = 0.0
@export var ardor_idle_seconds: float = 0.0
@export var ardor_fade_per_second: float = 0.0
@export var ardor_damage_bonus: float = 0.0
## Come si vede: un bagliore del colore dell'elemento sulla maschera (il punto
## è in StageData.ardor_glow_point). Lato del bagliore a ardore pieno, come
## quota del lato dello sprite, e quanto è forte (solo da vedere).
@export var ardor_glow_size: float = 0.0
@export var ardor_glow_strength: float = 0.0

@export_group("Battito")
## Il battito (colibrì, MOSSE.md sezione 8): le ali che battono più in fretta,
## da 0 a heartbeat_max (0 = il mostro non ha il battito). Cresce di
## heartbeat_per_needle a ogni ago della sua Raffica (attacco base) che va a
## segno, e degli aghi delle mosse che lo dicono (TechniqueData.heartbeat_per_hit:
## Needlestorm). Dopo heartbeat_idle_seconds secondi di gioco senza aghi a
## segno cala di heartbeat_fade_per_second al secondo. Più battito, più
## Velocità d'attacco e di movimento: fino a +heartbeat_attack_speed_bonus e
## +heartbeat_move_speed_bonus (0.5 = +50%) a battito pieno, in proporzione.
## Wing Frenzy lo porta al massimo, Heartpiercer lo spende tutto.
@export var heartbeat_max: float = 0.0
@export var heartbeat_per_needle: float = 0.0
@export var heartbeat_idle_seconds: float = 0.0
@export var heartbeat_fade_per_second: float = 0.0
@export var heartbeat_attack_speed_bonus: float = 0.0
@export var heartbeat_move_speed_bonus: float = 0.0
## Come si vede: un alone del colore dell'elemento attorno al mostro, che
## pulsa più in fretta e si accende di più con più battito. Lato dell'alone a
## battito pieno, come quota dell'altezza dello sprite, e quanto è forte
## (solo da vedere).
@export var heartbeat_halo_size: float = 0.0
@export var heartbeat_halo_strength: float = 0.0

@export_group("Carica sotto terra")
## Sotto e sopra (talpa, MOSSE.md sezione 8): la carica sotto terra, da 0 a
## burrow_charge_max (0 = il mostro non ce l'ha). C'è dallo stadio in cui il
## mostro va sotto terra per spostarsi (movimento UNDERGROUND_EDGE: la talpa
## dallo stadio 2). Cresce di burrow_charge_per_second a ogni secondo di gioco
## passato a spostarsi sotto terra (non durante Undermine, che la spende); non
## cala da sola. La spendono tutta il colpo dell'uscita: lo Spuntone (attacco
## base ROOT: danno +burrow_spike_damage_bonus e raggio
## +burrow_spike_area_bonus a carica piena, in proporzione) e le firme che lo
## dicono (TechniqueData.spends_burrow_charge). Le mosse di catalogo la fanno
## uscire senza spenderla.
@export var burrow_charge_max: float = 0.0
@export var burrow_charge_per_second: float = 0.0
@export var burrow_spike_damage_bonus: float = 0.0
@export var burrow_spike_area_bonus: float = 0.0
## Come si vede (solo da vedere): sotto terra il mucchio di terra sopra il
## mostro cresce fino a +burrow_mound_growth (0.8 = +80%) a carica piena e
## schiarisce verso burrow_glow_color; fuori, con la carica ancora da
## spendere, un bagliore di quel colore dietro lo sprite, grande
## burrow_glow_size (quota dell'altezza dello sprite) e forte burrow_glow_strength.
@export var burrow_mound_growth: float = 0.0
@export var burrow_glow_color: Color = Color(1.0, 1.0, 1.0, 1.0)
@export var burrow_glow_size: float = 0.0
@export var burrow_glow_strength: float = 0.0

@export_group("Riserva")
## La riserva delle linee entrate dopo le prime otto (calore, anelli, sigilli). Vuoto = non
## ce l'ha.
@export var gauge: GaugeData

@export_group("Presagio")
## Il presagio (falena): i suoi sguardi lasciano un occhio rosa sopra la testa di chi
## guardano. Si somma fino a omen_max sullo stesso nemico, omen_elite_max su un élite (0 =
## il mostro non ce l'ha). Doomlight li fa avverare.
@export var omen_max: int = 0
@export var omen_elite_max: int = 0

@export_group("Medusa immortale")
## La medusa immortale (medusa, MOSSE.md sezione 8; passo M18): dallo stadio
## rescue_from_stage (1, 2 o 3; 0 = il mostro non lo fa) salva il domatore
## che sta per morire: il colpo che lo ucciderebbe lo lascia con
## rescue_hp_fraction dei suoi HP massimi (0.5 = metà), e il mostro torna
## allo stadio 1 (polipo): perde le firme degli stadi dopo il primo (il loro
## posto resta libero), tiene le mosse di catalogo. Lo dice la Squadra al
## domatore con un segnale (tamer_rescue_changed). Poi ricresce rifacendo le
## condizioni dell'evoluzione, che valgono regrowth_factor volte tanto (0.5 =
## metà dei livelli da salire e metà delle imprese; vedi EvolutionSystem). Può
## salvarlo di nuovo solo tornato allo stadio rescue_from_stage.
@export_range(0, 3) var rescue_from_stage: int = 0
@export_range(0.0, 1.0) var rescue_hp_fraction: float = 0.0
@export_range(0.05, 1.0) var regrowth_factor: float = 1.0
## Come si vede (solo da vedere): finché è pronta a salvare il domatore, un
## bagliore di rescue_glow_color dietro lo sprite, grande rescue_glow_size
## (quota dell'altezza dello sprite) e forte rescue_glow_strength, che pulsa
## piano.
@export var rescue_glow_color: Color = Color(1.0, 1.0, 1.0, 1.0)
@export var rescue_glow_size: float = 0.0
@export var rescue_glow_strength: float = 0.0
@export_group("Fame")
## La fame (tasso, MOSSE.md sezione 8; passo M17): da 0 a hunger_max (0 = il
## mostro non ce l'ha). Sale di hunger_per_second a ogni secondo di gioco
## e cala di hunger_per_kill per ogni
## nemico che sbrana (ucciso dal suo attacco base: graffi e Morso mostruoso).
## Third Eye la fa salire di colpo, Chomp la cala un po', Ravage la sazia del
## tutto (TechniqueData, gruppo "Effetti delle linee"). Più è affamato, più fa
## danno: fino a +hunger_damage_bonus (0.5 = +50%) a fame piena, in
## proporzione, coi graffi e con le tecniche (Ravage usa i suoi numeri).
## Da hunger_hunt_share del massimo in su è "molto affamato": esce dalla sua
## zona e insegue i nemici non ancora corrotti, dovunque, con la Velocità di
## movimento per (1 + hunger_hunt_speed_bonus); torna nella sua zona quando
## la fame scende sotto hunger_calm_share del massimo (o se non c'è nessun
## nemico non corrotto).
@export var hunger_max: float = 0.0
@export var hunger_per_second: float = 0.0
@export var hunger_per_kill: float = 0.0
@export var hunger_damage_bonus: float = 0.0
@export var hunger_hunt_share: float = 1.0
@export var hunger_calm_share: float = 0.0
@export var hunger_hunt_speed_bonus: float = 0.0
## Come si vede (solo da vedere): un bagliore del colore dell'elemento sugli
## occhi (il punto è in StageData.hunger_glow_point), grande hunger_glow_size
## (quota dell'altezza dello sprite) a fame piena e forte hunger_glow_strength;
## mentre insegue pulsa hunger_hunt_pulses volte al secondo reale.
@export var hunger_glow_size: float = 0.0
@export var hunger_glow_strength: float = 0.0
@export var hunger_hunt_pulses: float = 0.0

@export_group("Duello col boss")
## La meccanica della linea nel duello (docs/MOSSE_DUELLO.md, sezione 5).
## Vuoto = non ha un contatore.
@export var duel_line: DuelLineData

@export_group("Comportamento")
## GUARD, HOP_BESIDE e SIT_BESIDE: distanza dal domatore a cui si piazza.
@export var guard_distance: float = 0.0
## PATROL_EDGE e UNDERGROUND_EDGE: ogni quanti secondi ricontrolla qual è il
## lato con più nemici.
@export var side_check_interval: float = 0.0
## UNDERGROUND_EDGE: quanti secondi di gioco resta fuori, fermo, dopo essere
## riemerso con la Trivella, prima di tornare sottoterra verso il suo posto.
@export var surface_seconds: float = 0.0
## ORBIT: distanza dal domatore a cui gira.
@export var orbit_radius: float = 0.0
## PLANT: ogni quanti secondi di gioco si ripianta.
@export var replant_interval: float = 0.0
## LUNGE: secondi di gioco di pausa tra uno scatto e il successivo.
@export var lunge_pause: float = 0.0
## SPIRAL: quanti giri attorno al domatore per andare dal bordo dell'Attorno
## al bordo esterno del Campo (e altrettanti per tornare).
@export var spiral_turns: float = 0.0
## WALK_TO_HORDE e LURE_LIGHT: a che distanza dal centro del gruppo di nemici si ferma.
@export var walk_stop_distance: float = 0.0
## HOP_BESIDE: quanto dura un balzo e quanto la pausa fra un balzo e l'altro,
## in secondi di gioco. Durante il balzo va a move_speed. SIT_BESIDE usa solo
## la pausa.
@export var hop_seconds: float = 0.0
@export var hop_pause: float = 0.0
## HOP_BESIDE e SIT_BESIDE: quanto può allontanarsi dal suo posto accanto al
## domatore prima di saltare per tornarci.
@export var hop_slack: float = 0.0
## SIT_BESIDE: velocità del balzo (unità al secondo; segue la Velocità di
## movimento) e quanto in alto arriva a metà balzo (unità, solo da vedere).
@export var leap_speed: float = 0.0
@export var leap_height: float = 0.0
## LURE_LIGHT: secondi di cammino fra una Luce esca e l'altra, quanto dura
## (secondi di gioco), quanto lontano attira (unità) e a che velocità tira i
## nemici verso di sé (unità al secondo).
@export var lure_interval: float = 0.0
@export var lure_seconds: float = 0.0
@export var lure_radius: float = 0.0
@export var lure_pull_speed: float = 0.0

@export_group("Statistiche e stadi")
## Il sistema nuovo: le dieci statistiche da 10 a 100 e l'indole (data/values/).
## Contano se wide_scale è acceso in monster_stats.tres; allora i valori da 1 a
## 5 e il profilo di crescita qui sotto non si usano.
@export var values: MonsterValues
## Le statistiche di partenza, sulla scala da 1 a 5 (3 = media). Come
## diventano numeri lo dice data/config/monster_stats.tres; le applica il
## sistema Squadra ai numeri qui sopra e a quelli delle tecniche.
@export_range(1, 5) var power: int = 3
@export_range(1, 5) var attack_speed: int = 3
@export_range(1, 5) var cooldown: int = 3
@export_range(1, 5) var area: int = 3
@export_range(1, 5) var reach: int = 3
@export_range(1, 5) var movement: int = 3
## Vita dei mostri (DESIGN.md, "Vita dei mostri"): quanti colpi di élite e
## boss regge, e quanto danno toglie ai colpi fisici e a quelli magici. Come
## diventano numeri lo dice data/config/monster_stats.tres.
@export_range(1, 5) var life: int = 3
@export_range(1, 5) var defense: int = 3
@export_range(1, 5) var magic_defense: int = 3
## Il profilo di crescita: le due statistiche che crescono di più a ogni livello.
@export var growth_main_a: Stat = Stat.POWER
@export var growth_main_b: Stat = Stat.ATTACK_SPEED
## I 3 stadi (nome, sprite, movimento, tecniche, passive, evoluzione). Vuoto
## per i 6 mostri del folklore, che usano i campi qui sopra. Con gli stadi,
## sprite, grandezza, verso dello sprite e movimento li prende la Squadra dallo
## stadio in cui è il mostro; velocità e numeri del movimento restano qui.
@export var stages: Array[StageData] = []
## Le due passive normali (docs/PIANO_PASSIVE.md): il mostro ne ha una sola, per tutta la
## partita. Le scrive tools/passives.py.
@export var passives: Array[PassiveData] = []
## Quella nascosta: la porta solo la creatura rara.
@export var hidden_passive: PassiveData

@export_group("Mosse da imparare")
## La lista di apprendimento della linea (MOSTRI.md; MOSSE.md, sezione 5).
## Le righe senza file sono mosse che non ci sono ancora: il gioco le salta.
## Il gruppo d'inizio: 3-4 mosse di catalogo (più le comuni d'inizio), fra cui si scelgono le 2 d'inizio
## run nella schermata di scelta (start_move_choices; senza scelta la Squadra
## prende le prime che hanno un file: first_start_moves).
@export var start_moves: Array[MoveEntry] = []
## La lista a livello: mossa e livello (MoveEntry.level), in ordine crescente.
@export var level_moves: Array[MoveEntry] = []
## La lista a stadio: mosse che vogliono una parte del corpo che arriva
## evolvendo (MoveEntry.stage). Si propongono come quelle a livello.
@export var stage_moves: Array[MoveEntry] = []
## La lista da obiettivo: mossa e obiettivo (MoveEntry.goal e goal_count).
@export var goal_moves: Array[MoveEntry] = []
## Le mosse comuni, uguali per tutti (data/config/common_moves.tres; vuoto = nessuna).
@export var common_moves: CommonMovesData


## Gli elementi del mostro: il primo e, se c'è, il secondo. Con uno stadio (0 = il primo) quelli
## che ha allora; senza, quelli di tutta la linea.
func elements(stage: int = -1) -> Array[TypeData]:
	var list: Array[TypeData] = []
	if primary_type != null:
		list.append(primary_type)
	if secondary_type != null and secondary_type != primary_type and (stage < 0 or stage >= second_from_stage):
		list.append(secondary_type)
	return list


## Come si leggono i suoi elementi: "Corruzione e Fuoco"; di tutta la linea, se il secondo
## arriva evolvendo, "Fuoco, poi Terra".
func element_words(stage: int = -1) -> String:
	var joint: String = ", poi " if stage < 0 and second_from_stage > 0 else " e "
	return joint.join(elements(stage).map(func(element: TypeData) -> String: return element.display_name))


## Chi ha due elementi sceglie, quando entra in squadra, quale usare per Assalto e Stuzzica
## (le mosse con owner_element). È una scelta della partita, non un dato: non si salva.
var _own_element: TypeData = null


func own_element(stage: int = -1) -> TypeData:
	return _own_element if elements(stage).has(_own_element) else primary_type


func has_two_elements(stage: int = -1) -> bool:
	return elements(stage).size() > 1


## Passa all'altro elemento.
func turn_own_element(stage: int = -1) -> void:
	var all: Array[TypeData] = elements(stage)
	_own_element = all[posmod(all.find(own_element(stage)) + 1, all.size())] if not all.is_empty() else null


## Il nome del mostro allo stadio stage (0 = il primo): per i mostri con gli
## stadi, quello dello stadio; per gli altri, display_name.
func name_at(stage: int) -> String:
	if stages.is_empty():
		return display_name
	return stages[clampi(stage, 0, stages.size() - 1)].display_name


## Tutte le passive della linea: le normali e poi quella nascosta.
func all_passives() -> Array[PassiveData]:
	var list: Array[PassiveData] = passives.duplicate()
	if hidden_passive != null:
		list.append(hidden_passive)
	return list


## Lo sprite del mostro allo stadio stage (0 = il primo): per i mostri con gli
## stadi, quello dello stadio; per gli altri, sprite.
func sprite_at(stage: int) -> Texture2D:
	if stages.is_empty():
		return sprite
	return stages[clampi(stage, 0, stages.size() - 1)].sprite


## Il muso di un suo disegno (StageData.face_rect; zero = tutto il disegno).
func face_of(picture: Texture2D) -> Rect2:
	for stage: StageData in stages:
		if stage.sprite == picture:
			return stage.face_rect
	return Rect2()


## Lo scheletro a quello stadio (null = non ce l'ha).
func rig_at(stage: int) -> RigData:
	var path: String = "" if stages.is_empty() else stages[clampi(stage, 0, stages.size() - 1)].rig
	return null if path.is_empty() else load(path) as RigData


## Fa leggere in sottofondo lo scheletro di quello stadio: quando servirà sarà già pronto,
## senza fermare il gioco.
func prepare_rig(stage: int) -> void:
	if stage < 0 or stage >= stages.size() or stages[stage].rig.is_empty() or ResourceLoader.has_cached(stages[stage].rig):
		return
	ResourceLoader.load_threaded_request(stages[stage].rig)


## Se lo scheletro di quello stadio è già letto: prenderlo adesso non ferma niente.
func is_rig_ready(stage: int) -> bool:
	if stage < 0 or stage >= stages.size() or stages[stage].rig.is_empty():
		return false
	return ResourceLoader.has_cached(stages[stage].rig) or ResourceLoader.load_threaded_get_status(stages[stage].rig) == ResourceLoader.THREAD_LOAD_LOADED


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
		Stat.MOVE_SPEED:
			return movement
		Stat.LIFE:
			return life
		Stat.DEFENSE:
			return defense
		Stat.AFFINITY:
			return 3
		_:
			return magic_defense


## Le firme del mostro fino allo stadio stage compreso (0 = il primo), con le
## righe delle firme che non ci sono ancora.
func signatures_at(stage: int) -> Array[MoveEntry]:
	var list: Array[MoveEntry] = []
	for k: int in mini(stage + 1, stages.size()):
		list.append_array(stages[k].signatures)
	return list


## Le firme che si sbloccano proprio allo stadio stage (0 = il primo), solo
## quelle che hanno un file, in ordine.
func stage_signature_moves(stage: int) -> Array[TechniqueData]:
	var list: Array[TechniqueData] = []
	if stage < 0 or stage >= stages.size():
		return list
	for entry: MoveEntry in stages[stage].signatures:
		if entry != null and entry.exists():
			list.append(entry.move)
	return list


## Le firme del mostro fino allo stadio stage compreso (0 = il primo), solo
## quelle che hanno un file, in ordine.
func signature_moves_at(stage: int) -> Array[TechniqueData]:
	var list: Array[TechniqueData] = []
	for k: int in mini(stage + 1, stages.size()):
		list.append_array(stage_signature_moves(k))
	return list


## Se la mossa move può lasciare il posto a arriving (null = a niente) fra quelle che il
## mostro ha: tutte, tranne l'ultima firma, che resta sempre (DESIGN.md, "I quattro posti").
func can_leave(move: TechniqueData, owned: Array[TechniqueData], arriving: TechniqueData) -> bool:
	if not is_signature(move) or is_signature(arriving):
		return true
	return owned.any(func(other: TechniqueData) -> bool: return other != move and is_signature(other))


## Se move è una firma della linea, a qualunque stadio.
func is_signature(move: TechniqueData) -> bool:
	if move == null:
		return false
	for stage: StageData in stages:
		for entry: MoveEntry in stage.signatures:
			if entry != null and entry.move == move:
				return true
	return false


## Le righe della lista a livello che hanno un file, in ordine: le mosse che
## il mostro può imparare salendo di livello (sistema Mosse, piano M6). Una riga può
## chiedere anche uno stadio: prima di stage non c'è.
func level_move_entries(stage: int = 3) -> Array[MoveEntry]:
	var list: Array[MoveEntry] = []
	for entry: MoveEntry in level_moves:
		if entry != null and entry.exists() and entry.level > 0 and entry.stage <= stage:
			list.append(entry)
	return list


## Le righe della lista a stadio che hanno un file e valgono fino allo stadio
## stage (3 = tutte).
func stage_move_entries(stage: int) -> Array[MoveEntry]:
	var list: Array[MoveEntry] = []
	for entry: MoveEntry in stage_moves:
		if entry != null and entry.exists() and entry.stage > 0 and entry.stage <= stage:
			list.append(entry)
	return list


## Le mosse del gruppo d'inizio che hanno un file, in ordine e senza doppioni:
## quelle fra cui il giocatore sceglie le mosse d'inizio run (schermata di
## scelta della squadra, piano delle mosse M5).
func start_move_choices() -> Array[TechniqueData]:
	var list: Array[TechniqueData] = []
	for entry: MoveEntry in start_moves:
		if entry != null and entry.exists() and not list.has(entry.move):
			list.append(entry.move)
	if common_moves != null:
		list.append_array(common_moves.moves_at(0))
	return list


## Le mosse comuni che arrivano dopo, a un mostro di livello level: non si
## propongono da sole, le danno le carte "mossa nuova".
func later_common_moves(level: int) -> Array[TechniqueData]:
	return common_moves.moves_at(level, 1) if common_moves != null else [] as Array[TechniqueData]


## Quante mosse del gruppo d'inizio sceglie il giocatore per questo mostro
## allo stadio 1: count (start_move_count di squad.tres), se il gruppo ne ha
## abbastanza e se stanno nei move_slots posti lasciati liberi dalle firme.
## La stessa regola per la scelta della squadra (M5) e per il patto (M30).
func start_move_pick_count(move_slots: int, count: int) -> int:
	var room: int = move_slots - signature_moves_at(0).size()
	return clampi(mini(count, start_move_choices().size()), 0, maxi(room, 0))


## Le prime count mosse del gruppo d'inizio che hanno un file, in ordine: le
## mosse d'inizio run quando il giocatore non le sceglie (e i valori di
## partenza della scelta).
func first_start_moves(count: int) -> Array[TechniqueData]:
	var list: Array[TechniqueData] = []
	for move: TechniqueData in start_move_choices():
		if list.size() >= count:
			break
		list.append(move)
	return list


## Le parti del corpo del mostro allo stadio stage (0 = il primo).
func body_parts_at(stage: int) -> Array[BodyPartData]:
	var list: Array[BodyPartData] = []
	if not stages.is_empty():
		list.append_array(stages[clampi(stage, 0, stages.size() - 1)].body_parts)
	return list


## Se allo stadio stage ha quella parte del corpo.
func has_body_part(stage: int, part: TechniqueData.BodyPart) -> bool:
	return body_parts_at(stage).any(func(item: BodyPartData) -> bool: return item.part == part)


## L'elemento della parte del corpo part allo stadio stage (0 = il primo):
## quello scritto accanto alla parte; se la parte non c'è, o non ha un
## elemento, il primo elemento del mostro (MOSSE.md, "Catalogo del corpo").
func body_part_type(stage: int, part: TechniqueData.BodyPart) -> TypeData:
	for item: BodyPartData in body_parts_at(stage):
		if item.part == part and item.type != null:
			return item.type
	return primary_type
