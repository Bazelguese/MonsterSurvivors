class_name CombatSystem
extends Node3D
## Sistema Combattimento. Applica gli effetti delle tecniche quando la
## squadra le lancia, e tiene quelli che durano nel tempo (aree a terra,
## trappole, sfere, balzi...). Come si vedono lo decide il sistema
## AttackEffects: qui non si disegna niente, si avvisa con dei segnali.
## Tipi, debolezze, knockdown, classi e All-Out arriveranno nella fase 2.
##
## Non tocca mai direttamente orda o domatore: chiede con dei segnali. Unica
## domanda all'orda: qual è il nemico più vicino a un punto
## (nearest_enemy_position), per le trappole, i cristalli della Pioggia di
## cristalli e le loro schegge, le foglie del Ventaglio di foglie, i fulmini
## del Temporale, i nemici che prendono la corruzione del Raggio dal
## sottosuolo e dove disegnare i graffi di Flurry. Le morti (Dominio
## minerale, Raggio dal sottosuolo, Linfa vitale, Semi) arrivano col segnale
## enemies_defeated_by dell'orda.

## Danno a tutti i nemici che toccano un'area.
## CIRCLE: a = centro, size = raggio. LINE: a = inizio, b = fine, size = larghezza.
signal area_damage_requested(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo)
## Un'illusione attira i nemici dentro il raggio (active = false: è finita).
## Dal passo M24 non lo manda più nessuno: le esche (DECOY, Honeypot) vanno
## all'orda con trap_lures_changed, perché possono essere più d'una.
signal decoy_changed(active: bool, center: Vector2, radius: float)
## Lo scudo del domatore si è acceso o spento.
signal shield_changed(active: bool)
## source sta per curare who (-1 = il domatore), che è in at: ci sono indeboliti lì vicino?
signal weak_asked(source: int, who: int, at: Vector2, power: float)
## Uno scudo di Mud Pack o Crosswind ha fermato un colpo: chi l'ha dato (e chi è entro
## radius da at) prende gli stati di attack. of_tamer: lo porta il domatore.
signal shield_answered(at: Vector2, radius: float, attack: AttackInfo, of_tamer: bool)
## Jump Start: servono al massimo most cariche dei nemici entro radius da at.
signal charges_wanted(at: Vector2, radius: float, most: int)
## Jump Start con la sua alterazione: servono ancora most cariche, dalle batterie dei compagni.
signal sparks_wanted(most: int)
## Le mosse del mostro sono pronte seconds secondi prima.
signal monster_quickened(monster: int, seconds: float)
## Il Focus torna più in fretta di share per seconds secondi di gioco (Nectar Theft).
signal focus_hurried(share: float, seconds: float)
## Classe: chi rientra (la sua prossima mossa fa bonus in più, 0.4 = +40%).
signal returning_changed(monsters: PackedInt32Array, bonus: float)
## Classe: per quanto si moltiplica il danno di ogni mossa in coda, nell'ordine.
signal class_forecast_changed(factors: PackedFloat32Array)
## Classe: Needlestorm è partita con questo danno in più (gli aghi li tira la squadra).
signal needles_strengthened(slot: int, factor: float)
## Un gorgo trascina verso il centro i nemici dentro il raggio (active = false:
## è finito). source e technique: chi l'ha lanciato (lo slot del mostro) e con
## quale tecnica, perché l'orda conti per lui i nemici risucchiati.
signal vortex_changed(active: bool, center: Vector2, radius: float, pull_speed: float, source: int, technique: TechniqueData)
## Il domatore recupera una quota dei suoi HP massimi (0.15 = 15%).
signal tamer_heal_requested(fraction: float)
## Vita dei mostri (passo V7): la pozza di Hot Spring cura anche il mostro
## "monster" che ci sta dentro, della stessa quota della sua vita massima che
## dà al domatore. Da collegare a on_monster_healed di MonsterHealth.
signal monster_heal_requested(monster: int, share: float)
## Lecca ferite su un mostro: lo cura di share della sua vita massima, o lo rialza.
signal monster_mend_requested(monster: int, share: float)
## La stella canestro monster apre la rete da at verso way (attack: il morso di quando si chiude), o si butta su uno in at; e
## il suo regalo che cura è andato a who (TechniqueData.ALLY_TAMER = il domatore).
signal embrace_wanted(monster: int, technique: TechniqueData, attack: AttackInfo, at: Vector2, way: Vector2)
signal mouthful_wanted(monster: int, technique: TechniqueData, attack: AttackInfo, at: Vector2, radius: float)
signal gift_landed(monster: int, at: Vector2, who: int, times: float)
## Riparo su un mostro: uno scudo che assorbe share della sua vita massima.
signal monster_shield_requested(monster: int, share: float, seconds: float, part: float, hits: int)
## Imboscata: i punti da cui può spuntare (trappole, aree, muri e pozze della squadra).
signal hideouts_changed(spots: PackedVector2Array)
## Dove sono le cose della squadra, per chi ci sbatte contro i nemici (Contro il ramo).
signal branches_told(spots: PackedVector2Array)
## Pesca a strascico: dove sono trappole e rovi della squadra.
signal snags_changed(spots: PackedVector2Array)
## Lecca ferite con la sua alterazione: il domatore va più in fretta.
signal tamer_hurried(share: float, seconds: float)
## Slipstream passa sul domatore: fra delay secondi di gioco lo prende e in seconds lo porta in to.
signal tamer_carried(to: Vector2, delay: float, seconds: float)
## Una mossa ha aiutato un alleato (ALLY_TAMER = il domatore): serve a chi la disegna.
signal ally_helped(technique: TechniqueData, ally: int)
## Quante trappole (tagliole) ci sono a terra adesso.
signal traps_changed(count: int)
## Attaccaticcio: quante trappole porta addosso il mostro.
signal carried_traps_changed(monster: int, count: int)
## Una trappola è scattata nel punto dato (dov'era il nemico che l'ha calpestata).
signal trap_sprung(point: Vector2)
## Un cristallo della Pioggia di cristalli è caduto in point; hit = il punto
## del nemico che ha colpito (NO_ENEMY dell'orda se non ha colpito nessuno).
## shards: sempre vuoto dal passo M14 (le schegge non ci sono più); resta per chi ascolta il segnale.
signal crystal_fell(point: Vector2, hit: Vector2, shards: PackedVector2Array)
## È nata un'area che resta a terra e fa danno nel tempo (terreno ardente,
## scia della lumaca, terra smossa, tempesta di una reazione): serve a chi la
## disegna. vfx è la variante d'aspetto chiesta (TechniqueData.Vfx); sheet, se
## c'è, un effetto preciso della libreria di AttackEffects.
signal ground_area_started(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, seconds: float, color: Color, vfx: TechniqueData.Vfx, sheet: VfxSheet)
## Un colpo ad area che non arriva col lancio della tecnica ma dopo
## (atterraggio del balzo, Trivella che riemerge, cristalli, trappola che
## scatta, fulmini
## del Temporale): serve a chi lo disegna. Stesse misure di
## area_damage_requested. sheet, se c'è, è un effetto preciso della libreria
## di AttackEffects (il fulmine del Temporale).
signal hit_area_shown(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, color: Color, vfx: TechniqueData.Vfx, sheet: VfxSheet)
## Una trappola è stata posata a terra (resta al massimo seconds secondi di gioco).
signal trap_placed(center: Vector2, radius: float, seconds: float, color: Color)
## La trappola posata in center non c'è più (scattata, scaduta o tolta perché
## ce n'erano troppe).
signal trap_removed(center: Vector2)
## Un'area che resta è finita prima del tempo (chi la disegna la toglie).
signal ground_area_ended(center: Vector2)
## Quante cose della squadra ci sono sul campo: trappole, zone, muri, creature.
signal things_counted(count: int)
## Una foglia del Ventaglio di foglie è volata da start a end; hits: i nemici
## che ha preso, in ordine (il primo è quello spinto, gli altri trapassati).
signal leaf_flew(start: Vector2, end: Vector2, hits: PackedVector2Array)
## Thunderhead (BOLT_RAIN): un fulmine è caduto in point, dentro il cerchio
## attorno al mostro (center, raggio radius); on_enemy = è caduto su un nemico.
signal bolt_fell(point: Vector2, on_enemy: bool, center: Vector2, radius: float)
## Dominio minerale: un nemico è morto per la tecnica in point, e i nemici
## entro radius da lì sono stati terrorizzati per seconds secondi di gioco.
signal kill_terror_spread(point: Vector2, radius: float, seconds: float, source: int)
## Le esche a terra (Honeypot) che attirano i nemici vicini, centro e raggio di
## ognuna (elenchi vuoti = nessuna). Arriva solo quando cambiano.
signal trap_lures_changed(centers: PackedVector2Array, radii: PackedFloat32Array)
## I rovi che crescono (lumaca, passo M16). Un rovo del mostro (pezzo di scia,
## Campo di rovi, rovi del Frond Fan) è nato o è cresciuto di un gradino: id
## lo distingue, forma e misure come area_damage_requested (size già
## cresciuta), level da 0 a steps (steps = al massimo), seconds_left quanto
## resta a terra. Serve a chi lo disegna (BrambleView).
signal bramble_grown(id: int, shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, level: int, steps: int, seconds_left: float, color: Color)
## Il rovo id non c'è più: scaduto, o strappato (stripped) da Unfurl.
signal bramble_removed(id: int, stripped: bool)
## Un pezzo di scia cambiato dai frutti è finito, da a a b.
signal fruit_area_ended(attack: AttackInfo, a: Vector2, b: Vector2)
## I rovi del mostro source sono arrivati al massimo: una volta per gruppo
## (un lancio del Campo di rovi o del Frond Fan; un tratto di scia: tutta
## quella posata da quando un tratto è arrivato al massimo l'ultima volta).
signal brambles_maxed(source: int)
## Unfurl ha strappato count rovi del mostro source, cresciuti in media
## growth (0 = appena nati, 1 = al massimo).
signal brambles_stripped(source: int, count: int, growth: float)
## Risposta a on_strip_asked: dove sono i rovi che la mossa slot strapperebbe
## adesso, e quanto sono cresciuti in media (0-1).
signal strip_told(slot: int, spots: PackedVector2Array, growth: float)
## Passo M21 (Acqua e occhi). Lo scudo che si sta accendendo para la quota
## share del danno (1 = tutto) e solo hits colpi, poi scoppia (0 = quanti ne
## arrivano finché dura): arriva subito prima di shield_changed(true).
signal shield_rules_changed(share: float, hits: int, absorbs: float)
## Ebb Tide: il domatore recupera la quota share della vita persa negli ultimi
## seconds secondi di gioco.
signal tamer_rewind_requested(seconds: float, share: float)
## Ebb Tide col Finale "Memoria": i nemici che hanno colpito il domatore negli
## ultimi seconds secondi di gioco prendono gli stati di attack (solo stati:
## niente danno né segno).
signal tamer_strikers_struck(seconds: float, attack: AttackInfo)
## Passo M25: un'evocazione (Sproutlings, Shadow Brood) lanciata dal mostro
## monster, mirata in center con raggio radius (già cresciuto coi bonus del
## lancio). attack: il colpo di lancio, che va al primo morso. Le creature le
## tiene il sistema Evocazioni (SummonSystem.on_summon_requested).
signal summon_requested(technique: TechniqueData, attack: AttackInfo, monster: int, origin: Vector2, center: Vector2, radius: float)
## Hoist: il nemico più grosso in a va lanciato in to (uguale ad a = lontano dal domatore).
signal hurl_wanted(technique: TechniqueData, source: int, a: Vector2, to: Vector2)
## Strofina tutto: il mostro è passato sopra una cosa della squadra, e vale come count sfiorati.
signal thing_rubbed(monster: int, count: int)
## Hot Air: il mostro source schizza via da from verso to, e rimbalza (HordeBalloon).
## Eye of the Storm: l'anello attorno al domatore è girato per sim_delta secondi (HordeCalm).
signal cyclone_turned(technique: TechniqueData, center: Vector2, inner: float, outer: float, sim_delta: float)
## Hot Pursuit: l'orda porta il mostro monster addosso a chi sta in aimed (HordeChase).
signal chase_wanted(technique: TechniqueData, attack: AttackInfo, monster: int, from: Vector2, aimed: Vector2)
## No Stone Unturned: tutti i sassi di monster corrono in at (HordeStones).
signal stones_wanted(monster: int, at: Vector2, attack: AttackInfo)
## Family Ties, Perfect Storm e Get the Ball Rolling: li fa l'orda (HordeKids, HordeWakes, HordeScrapes).
signal home_called(monster: int, attack: AttackInfo, aimed: Vector2, size: float)
signal storm_wanted(monster: int, technique: TechniqueData, attack: AttackInfo)
## Straight to the Point: il mostro rifà la strada fino a to (SquadHoles).
## In over Your Head: la campana di monster si posa in at, larga radius (HordeBell).
signal bell_wanted(monster: int, at: Vector2, radius: float)
## Turn the Tide di monster: l'onda larga radius attorno ad at (HordeTide).
## Pearls Before Swine e Come Full Circle: la perla di monster cade in at, o fa il giro.
signal pearl_tossed(monster: int, at: Vector2, radius: float, attack: AttackInfo)
signal circuit_wanted(monster: int, technique: TechniqueData, attack: AttackInfo)
signal tide_wanted(monster: int, at: Vector2, radius: float, attack: AttackInfo)
## Le righe di A Line in the Sand in campo adesso.
signal sand_lines_changed(lines: Array[SandLine])
signal retrace_wanted(monster: int, to: Vector2, speed: float)
signal roll_wanted(monster: int, technique: TechniqueData, attack: AttackInfo, from: Vector2, to: Vector2, width: float)
signal balloon_wanted(technique: TechniqueData, attack: AttackInfo, source: int, from: Vector2, to: Vector2)
## Empty Nest: gli ingannati del mostro source volano via da a verso b, larghi angle gradi (HordeFlings).
signal fling_wanted(technique: TechniqueData, attack: AttackInfo, source: int, a: Vector2, b: Vector2, angle: float)
## Hall of Mirrors: gli specchi si piantano in at (HordeWiles).
signal mirrors_wanted(at: Vector2, radius: float, seconds: float, share: float, source: int)
## I fiori di Full Bloom (CombatBlooms): dove sono e per quanto, e quando uno viene colto.
signal blooms_told(positions: PackedVector2Array, lasting: PackedFloat32Array)
signal bloom_picked(source: int, at: Vector2)
## Passo M28 (Corruzione). Il domatore paga la quota fraction della sua vita
## massima come prezzo di una mossa (Wither col suo Scambio): Tamer.on_life_cost_requested.
signal tamer_life_cost_requested(fraction: float)
## Bloodlust: da adesso il domatore prende multiplier volte il danno (1 = come
## sempre; Tamer.on_vulnerability_changed).
signal tamer_vulnerability_changed(multiplier: float)

## Quanto è grande il segno della piuma piantata.
const PLANTED_SIZE: float = 0.5
## Il terreno ardente fa danno a scatti, ogni tanti secondi di gioco.
const BURN_TICK: float = 0.25
## Ogni quanto il cerchio attorno al domatore (WARD) prende chi c'è dentro.
const WARD_TICK: float = 0.25
## Una trappola che scatta afferra il nemico più vicino entro questo raggio
## dal punto in cui è lui (un nemico solo).
const TRAP_GRAB_RADIUS: float = 0.05
## La pioggia del Diluvio cura a scatti, uno ogni tanti secondi di gioco.
const HEAL_TICK: float = 1.0
## Pioggia di cristalli: i cristalli cadono su una spirale che copre il cerchio
## in modo uniforme (angolo d'oro fra uno e il successivo). Il lampo di ogni
## cristallo (solo da vedere: lo disegna AttackEffects).
const GOLDEN_ANGLE: float = 2.39996323
const CRYSTAL_FLASH_RADIUS: float = 0.45
## Ogni quanto i rovi guardano quanta strada ha fatto chi c'è dentro.
const WALK_TICK: float = 0.1
## Quanto è largo lo scoppio dei cristalli conficcati (solo da vedere).
const LODGED_BURST_RADIUS: float = 0.9
## Per cercare i nemici vicini uno dopo l'altro si salta chi è più vicino
## dell'ultimo trovato più tanto (unità), come fa la squadra.
const NEAREST_STEP: float = 0.001
## Ventaglio di foglie: la strada di una foglia si guarda a passi lunghi
## questa quota della sua larghezza (hit_radius), così nessun nemico le
## sfugge. Il colpo che spinge il primo nemico parte da così poco dietro di
## lui, lungo la foglia, perché la spinta vada nel verso della foglia.
const LEAF_STEP_FRACTION: float = 0.75
const LEAF_PUSH_OFFSET: float = 0.02
## Temporale: quante volte un fulmine prova un punto a caso nel cerchio per
## trovarci vicino (entro BOLT_SNAP volte il raggio del fulmine) un nemico che
## sia dentro il cerchio. Se non lo trova prende il nemico più vicino all'ultimo
## punto provato, se è dentro il cerchio, poi il più vicino al domatore; se nel
## cerchio non c'è nessuno cade sul punto.
const BOLT_TRIES: int = 12
const BOLT_SNAP: float = 2.0
## Stormcatcher: quanto è largo il lampo dal mostro al nemico senza il suo
## foglio (solo da vedere).
const STORM_BEAM_WIDTH: float = 0.3
## Dominio minerale: quante ondate di terrore si fanno vedere al massimo per
## volta (le altre terrorizzano lo stesso). Lo stesso per i passaggi di
## corruzione del Raggio dal sottosuolo.
const MAX_TERROR_SHOWN: int = 12
## Raggio dal sottosuolo: la larghezza dei filamenti di corruzione da chi
## muore ai nemici che la prendono (solo da vedere).
## Flurry: i graffi si disegnano sul nemico più vicino se è dentro
## l'apertura del cono più questo margine, in radianti (il nemico ha un
## ingombro: l'orda lo prende anche se solo il bordo è dentro). Solo da vedere.
const FLURRY_ANGLE_MARGIN: float = 0.35
## Flurry: quanti nemici fuori dal cono (dietro, di lato) salta al massimo per
## trovare quello su cui disegnare i graffi.
const FLURRY_LOOKUPS: int = 8
## Le aree che crescono (passo M20: Wildfire, Lava Flow con la sua Forma) si
## fanno rivedere ogni volta che sono cresciute di questa quota della loro
## misura di partenza (solo da vedere: il danno segue la misura vera).
const GROW_SHOW_STEP: float = 0.15
## Passo N7. Quanto in fretta il cerchio di Wildfire raggiunge la misura nuova
## (parti della misura di partenza al secondo); ogni quante unità si vede
## avanzare la colata, e quanto prima della punta si ferma il suo pezzo vecchio;
## il margine di chi è toccato da un'area.
const CATCH_GROW_SPEED: float = 1.0
const FLOW_SHOW_STEP: float = 1.2
const FLOW_SEAM: float = 1.0
const COVER_MARGIN: float = 0.3
## La nuvola di Downpour: fino a quante volte il suo raggio cerca un altro nemico,
## e a che velocità ci va (unità al secondo di gioco).
const CLOUD_REACH: float = 3.0
const CLOUD_SPEED: float = 9.0
## Le aree che seguono il mostro (Forma dell'area che resta) si fanno
## rivedere dove sono ogni tanti secondi, e ogni volta restano a vista un po'
## di più, perché non ci siano buchi (solo da vedere).
const FOLLOW_SHOW_SECONDS: float = 0.4
const FOLLOW_SHOW_OVERLAP: float = 1.5
## Lo stesso per un'area ferma che si allarga coi caduti (Wildfire): di più, se no
## il terreno lampeggia fra un disegno e l'altro.
const CATCH_SHOW_OVERLAP: float = 3.0
## Le braci di Wildfire stanno su una spirale dentro questa quota del raggio
## dell'area che si spegne (come i cristalli: angolo d'oro).
const EMBER_SPREAD: float = 0.8
## Passo M24: un nemico afferrato da Grapple si ritrova, a ogni frame, entro
## questa distanza da dove era (più quanto può essersi mosso intanto).
const GRAB_TRACK_RADIUS: float = 0.5

## L'orda a cui chiedere se un nemico è sopra una trappola. Senza, le trappole
## restano a terra e non scattano.
@export var horde: Horde
## La mappa: trappole ed esche vanno su un punto libero (vuoto = dove capita, come sempre).
@export var map_shape: MapShape
## Gli incastri fra stati e tipi di mossa (vuoto = spenti).
@export var interlocks_config: InterlockConfig

var _sim_speed: float = 1.0
var _tamer_pos: Vector2 = Vector2.ZERO
# Dove sono i mostri della squadra (uno per slot): Thunderhead li segue.
var _monster_positions: PackedVector2Array = PackedVector2Array()

# Lo slot del mostro di ogni tecnica (stesso ordine dell'elenco della
# squadra): è l'autore dei suoi colpi (esperienza) e dice di chi è la passiva.
var _owner_slots: PackedInt32Array = PackedInt32Array()
# La passiva attiva di ogni mostro (uno per slot; vuota = nessuna).
# Le passive dei mostri, un pezzo del combattimento.
var _inborn: CombatPassives = CombatPassives.new(self)
# Le mosse a due scheletri.
var _mixed: CombatMixed = CombatMixed.new(self)
# La tecnica che sta per partire più forte (battito, carica, fame, Riposte;
# -1 = nessuna) e quanto vale il suo danno.
var _empowered_slot: int = -1
var _empowered_multiplier: float = 1.0
# Blow a Fuse (DISCHARGE): la tecnica che sta per partire svuotando la
# batteria (-1 = nessuna) e quanto era carica (0-1).
var _drained_slot: int = -1
var _drained_charge: float = 0.0
# Ardore (furetto): la tecnica che sta per partire e quanto valgono per lei
# danno e area (technique_ardor_used della squadra).
var _ardor_slot: int = -1
var _ardor_damage: float = 1.0
var _ardor_area: float = 1.0
# Vero da quando il Focus si chiude a quando parte la prima tecnica della coda.
var _burst_first_pending: bool = false
# Overclock: quanto vale la seconda volta (0 = è una mossa normale), e quanto valeva
# la prima, per tecnica (danno, area).
var _repeat_share: float = 0.0
var _charge_stop: Vector2 = Horde.NO_ENEMY  # dove si è fermato lo scatto di adesso
var _launch_worth: Dictionary[int, Vector2] = {}
## Quante mosse sono partite: dà il numero al lancio (AttackInfo.launch).
var _launches: int = 0
# La classe del domatore (vuota = nessun bonus di classe).
var _class: ClassData
# I conti di classe della raffica: l'ultimo colpo, chi rientra.
var _class_burst: ClassBurst = ClassBurst.new()
var _returning: PackedInt32Array = PackedInt32Array()
var _queue_owners: PackedInt32Array = PackedInt32Array()
var _queued_slots: PackedInt32Array = PackedInt32Array()

## La riserva (R3): chi è in campo, dal segnale field_changed della riserva
## (vuoto = tutti). Chi è fuori si salta.
var _field: PackedInt32Array = PackedInt32Array()

# Aree che restano a terra e fanno danno nel tempo (terreno ardente, rovi,
# scia della lumaca). Ogni voce: [a, b, misura, colpo di uno scatto, secondi
# rimasti, secondi dall'ultimo scatto, tipo, forma, secondi fra due scatti].
var _burns: Array = []
# Passo N7: le cariche che scoppiano prima se le tocca il fuoco (voci di _leaps).
var _kegs: Array = []
var _decoy_left: float = 0.0
var _decoy_center: Vector2 = Vector2.ZERO
var _decoy_radius: float = 0.0
# Gli scudi sul domatore: ognuno dura il suo tempo, ma conta solo il più forte (DESIGN.md:
# "le protezioni non si sommano"). _guard è quello che conta adesso (null = nessuno).
var _guards: Array[TamerGuard] = []
# Riparo sui mostri: mostro -> [spinta di quando si rompe (null = no), raggio].
var _ally_guards: Dictionary = {}
# Quanta vita resta al domatore e a ogni mostro, da 0 a 1 (Feast).
var _tamer_life: float = 1.0
var _life_shares: Dictionary = {}
## Il numero dell'ultima pioggia che bagna ognuno una volta sola (Downpour).
var _rain_serial: int = 0
var _guard: TamerGuard
# I gorghi (PULL) in corso, uno per mostro e tecnica (passo M26: prima uno
# solo; Maelstrom e Dust Devil possono girare insieme). Ogni voce: [secondi
# che restano, centro, raggio, autore, tecnica in campo, stato a scatti
# (AttackInfo o null), tempo dall'ultimo scatto]. Lo scoppio del Finale del
# risucchio è a parte (_pull_bursts, passo M24).
var _vortices: Array = []
# Piogge (Diluvio) che curano il domatore se è sotto. Ogni voce: [centro,
# raggio, secondi rimasti, cura a scatto, secondi dall'ultimo scatto]. Il
# danno e il segno a terra sono una voce di _burns.
var _rains: Array = []
# Trappole a terra. Ogni voce: [centro, raggio, colpo, secondi rimasti, tecnica, colore].
var _traps: Array = []
# Balzi in volo (Balzo fiammante) e scavi (Trivella): il colpo arriva quando il
# mostro atterra o riemerge. Ogni voce: [secondi di gioco all'arrivo, centro,
# raggio, colpo, area che resta a terra (come in _burns; vuota = nessuna), colore,
# variante d'aspetto del colpo all'arrivo].
var _leaps: Array = []
# Piogge di cristalli. Ogni voce: [centro, raggio, raggio di un cristallo, colpo
# di lancio, cristalli in tutto, cristalli già caduti, secondi fra due,
# secondi al prossimo, colore].
var _crystal_rains: Array = []
# L'elemento di ogni mostro (uno per slot).
var _monster_types: Array[TypeData] = []
# I dati di ogni mostro (uno per slot): per sapere se il suo attacco base è
# la scia di rovi.
var _monster_data: Array[MonsterData] = []
# Thunderhead (BOLT_RAIN) in corso. Ogni voce: [colpo di lancio, fulmini in
# tutto, fulmini già caduti, secondi fra due, secondi al prossimo, raggio del
# cerchio attorno al mostro, raggio di un fulmine, colore, variante
# d'aspetto, foglio della libreria, mostro, dov'era il mostro al lancio, se
# i fulmini cadono prima sul mostro (Stormcatcher), foglio del lampo dal
# mostro al nemico (o null)].
var _bolt_rains: Array = []
# Flurry in corso: graffi a raffica sul nemico più vicino davanti. Ogni voce:
# [colpo di lancio, graffi in tutto, graffi già fatti, secondi fra due,
# secondi al prossimo, punta del cono, centro del bordo lontano, apertura,
# grandezza dei graffi disegnati, colore, variante d'aspetto, foglio della libreria].
var _flurries: Array = []
# Hot Breath con lo Scambio (passo M20): i soffi in corso. Ognuno: [colpo,
# colpi in tutto, colpi fatti, intervallo, secondi al prossimo, forma, mostro,
# da dove è partito, direzione, lunghezza (o raggio), apertura, colore,
# variante d'aspetto, foglio della libreria].
var _breaths: Array = []
# Blaze Trail col suo Finale (passo M20): le scie che si accendono quando lo
# scatto arriva. Ognuna: [secondi all'arrivo, inizio, fine, larghezza, colpo, colore].
var _flashes: Array = []
# Le aree che restano e cambiano mentre durano (passo M20): Wildfire che si
# allarga, Lava Flow che si allunga, le aree che seguono il mostro, le braci.
var _living: Array[LivingArea] = []
# Passo M22: gli anelli che si allargano (l'atterraggio di Ground Pound con
# la Forma del salto). Ognuno: [centro, raggio raggiunto, raggio finale,
# velocità, colpo di lancio, pezzi già fatti].
var _rings: Array = []
# Le esche che attirano, come le sa l'orda adesso
# (centri e raggi mandati con trap_lures_changed).
var _trap_lure_centers: PackedVector2Array = PackedVector2Array()
var _trap_lure_radii: PackedFloat32Array = PackedFloat32Array()
# I rovi che crescono (lumaca): quelli a terra adesso, il prossimo numero da
# dare a un rovo e a un gruppo, i gruppi già arrivati al massimo e il tratto di
# scia in corso per ogni mostro (slot -> gruppo).
var _brambles: Array[Bramble] = []
var _next_bramble: int = 0
# Le creature evocate, e l'ultimo conto detto (things_counted).
var _creatures: int = 0
var _things_told: int = 0
var _next_group: int = 0
var _maxed_groups: Dictionary = {}
var _trail_groups: Dictionary = {}
# Passo M21 (Acqua e occhi): le pozze di Hot Spring; i getti che
# girano (Water Jet con la sua Forma: ognuno [colpo di lancio, colpi in tutto,
# colpi fatti, intervallo, secondi al prossimo, mostro, da dove è partito,
# direzione, quanto gira a ogni colpo, lunghezza, larghezza, mossa, colore,
# foglio della libreria]); gli anelli che si ritirano (Ripple col suo Finale:
# ognuno [secondi al ritiro, centro, raggio, colpo che tira, colore]).
var _springs: Array[Spring] = []
var _wards: Array[Ward] = []
var _sweeps: Array = []
var _recoils: Array = []
# I colpi che tornano indietro (Feather Dart, Tail Sweep). Ogni voce: [secondi che
# mancano, forma, a, b, misura, colpo, mossa, mostro da seguire (-1 = nessuno)].
var _returns: Array = []
## Le crepe ancora a terra (Fault Line): [secondi, da, a, larghezza, colpo, mossa].
var _cracks: Array = []
# Passo M26: gli scoppi del Finale che arrivano dopo (l'arrivo di uno scatto).
# Ogni voce: [secondi che mancano, centro, raggio, colpo, colore].
var _end_bursts: Array = []
# Passo M24 (Natura e tentacoli): le esche di Honeypot (ognuna [centro,
# raggio in cui attira, secondi rimasti, colpo del Finale (solo stati; null =
# niente), raggio del Finale, colore]); i nemici afferrati da Grapple (Grab);
# gli scoppi del Finale del risucchio che aspettano la fine (ognuno [secondi
# rimasti, mostro (-1 = resta nel centro), centro, colpo, raggio, colore]).
var _lures: Array = []
var _grabs: Array[Grab] = []
var _pull_bursts: Array = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	area_damage_requested.connect(_spark_kegs)


func _process(delta: float) -> void:
	var sim_delta: float = delta * _sim_speed
	_update_m34(sim_delta)  # Passo M34: prima degli scatti delle aree
	_inborn.advance(sim_delta)
	_mixed.advance(sim_delta)
	_blooms.advance(sim_delta)
	_update_burns(sim_delta)
	_update_brambles(sim_delta)
	_update_traps(sim_delta)
	_update_trap_lures()
	_update_leaps(sim_delta)
	_update_crystal_rains(sim_delta)
	_update_bolt_rains(sim_delta)
	_update_flurries(sim_delta)
	_update_breaths(sim_delta)
	_update_flashes(sim_delta)
	_update_living(sim_delta)
	_update_rings(sim_delta)
	_update_barriers(sim_delta)
	_update_sand_lines(sim_delta)
	_update_rains(sim_delta)
	_update_water(sim_delta)
	_update_nature(sim_delta)
	_update_metal(sim_delta)
	if _decoy_left > 0.0:
		_decoy_left -= sim_delta
		if _decoy_left <= 0.0:
			decoy_changed.emit(false, _decoy_center, _decoy_radius)
	_update_guards(sim_delta)
	_update_ally_guards(sim_delta)
	_update_vortices(sim_delta)
	_update_end_bursts(sim_delta)
	_update_bloodlusts(sim_delta)
	_update_m33a(sim_delta)  # Passo M33a
	_update_m33b(sim_delta)  # Passo M33b
	_tell_things()


## Da collegare al segnale technique_launched della squadra.
func on_technique_launched(slot: int, technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2) -> void:
	var size: float = technique.radius
	# Le senza mira che hanno un'area la fanno a cerchio attorno ad a (il mostro,
	# o dove atterra, o il primo nemico del lampo).
	var shape: TechniqueData.Shape = technique.shape
	match shape:
		TechniqueData.Shape.LINE:
			size = technique.width
		TechniqueData.Shape.CONE:
			size = technique.angle_degrees
		TechniqueData.Shape.NO_AIM:
			shape = TechniqueData.Shape.CIRCLE
	var monster: int = _owner_slots[slot] if slot < _owner_slots.size() else AttackInfo.SOURCE_NONE
	var damage_scale: float = 1.0
	# La prima tecnica della raffica uscita dalla coda (Overclock e simili).
	if _burst_first_pending and _repeat_share <= 0.0:
		_burst_first_pending = false
		damage_scale *= 1.0 + technique.opener_damage
	# Battito, carica, fame, Riposte.
	if slot == _empowered_slot:
		damage_scale *= _empowered_multiplier
		_empowered_slot = -1
	# Blow a Fuse: più era carica la batteria, più danno e area più grande.
	if technique.effect == TechniqueData.Effect.DISCHARGE:
		var charge: float = _drained_charge if slot == _drained_slot else 0.0
		_drained_slot = -1
		damage_scale *= 1.0 + technique.battery_damage_bonus * charge
		size *= 1.0 + technique.battery_area_bonus * charge
	# Ardore: più è acceso, più la tecnica fa danno; Flèche lo consuma per un
	# colpo enorme, anche più largo.
	if slot == _ardor_slot:
		_ardor_slot = -1
		damage_scale *= _ardor_damage
		size *= _ardor_area
		if technique.shape == TechniqueData.Shape.CONE:
			size = minf(size, 360.0)
	# Il fuoco che la tecnica lascia a terra.
	var burn_seconds: float = technique.duration
	# La classe: chi rientra (Specialista), l'ultimo colpo (Stratega).
	var class_factor: float = _class_burst.launch(monster) if _repeat_share <= 0.0 else 1.0
	damage_scale *= class_factor
	# Overclock: la seconda volta vale una parte della prima, con la stessa carica
	# (ardore, batteria, battito...) che la prima ha speso.
	if _repeat_share > 0.0:
		var first: Vector2 = _launch_worth.get(slot, Vector2.ONE)
		damage_scale = first.x * _repeat_share
		size *= first.y
	else:
		var plain: float = technique.radius if shape == TechniqueData.Shape.CIRCLE else (technique.width if shape == TechniqueData.Shape.LINE else technique.angle_degrees)
		_launch_worth[slot] = Vector2(damage_scale, size / plain if plain > 0.0 else 1.0)
	if technique.effect == TechniqueData.Effect.NEEDLE_STORM and class_factor > 1.0:
		needles_strengthened.emit(slot, class_factor)
	_emit_returning()
	_emit_class_forecast()
	# Unfurl: strappa i rovi attorno; più erano cresciuti, più forte l'onda.
	var knock_scale: float = 1.0
	if technique.strips_brambles:
		var grown: float = _strip_brambles(monster, a, size)
		damage_scale *= 1.0 + technique.strip_damage_bonus * grown
		knock_scale = 1.0 + technique.strip_knockback_bonus * grown
	technique.extra_hits = technique.extra_for(_count_things())
	_lengthen(technique)
	if technique.one_per_monster:
		_end_older(technique, monster)
	var attack: AttackInfo = _technique_attack(technique, monster, damage_scale)
	_inborn.lend(slot, attack)
	if technique.second_cast != null:
		# Due manate: anche lo stato della penultima impronta.
		attack.lend_state(technique.second_cast, technique.affinity)
	# Il castello lanciato si vede quando cade, non quando parte.
	if technique.grows_with_gauge() and not technique.throws_castle:
		hit_area_shown.emit(shape, a, b, size, technique.type.color, technique.vfx, technique.vfx_sheet)
	_mixed.prepare(slot, technique, attack, origin)
	_mixed.teach_pools(technique, shape, a, b, size)
	_inborn.feed_brambles(monster, technique, shape, a, b, size)
	if technique.hurts():
		_inborn.spring_carried(monster, shape, a, b, size)
	# Passo M23: le barriere (Rampart, Hedgehog) al posto del loro effetto.
	if technique.barrier_life > 0.0:
		_raise_barrier(technique, origin, a, size, attack, monster)
		return
	# Passo M25: le evocazioni, al posto del loro effetto (nessun colpo al lancio).
	if technique.summons_at_point():
		summon_requested.emit(technique, attack, monster, origin, a, size)
		return
	# Passo M28: il prezzo in vita di Wither (Scambio) e Bloodlust.
	_corruption_launch(technique)
	_ask_weak(technique, monster)
	match technique.effect:
		TechniqueData.Effect.DAMAGE, TechniqueData.Effect.DASH:
			# Lo scatto che spinge da parte chi incontra (Battering Ram).
			if technique.effect == TechniqueData.Effect.DASH and technique.knockback_distance > 0.0:
				attack.knockback = technique.knockback_distance
				attack.knockback_sideways = true
			# Whiplash: la punta della linea fa più danno.
			if technique.shape == TechniqueData.Shape.LINE and technique.tip_damage_multiplier != 1.0:
				attack.tip_multiplier = technique.tip_damage_multiplier
				attack.tip_origin = a
				attack.tip_start = a.distance_to(b) * (1.0 - clampf(technique.tip_fraction, 0.0, 1.0))
			# Solo la punta (alterazione Scambio di Whiplash): la linea colpita
			# comincia dove comincia la punta.
			var start: Vector2 = a
			if technique.shape == TechniqueData.Shape.LINE and technique.tip_only:
				start = a.lerp(b, 1.0 - clampf(technique.tip_fraction, 0.0, 1.0))
			if technique.effect == TechniqueData.Effect.DASH:
				_charge_stop = Horde.NO_ENEMY
				_retraced = false
				area_damage_requested.emit(shape, start, b, size, attack)
				if _charge_stop.is_finite():
					b = _charge_stop
				if _retraced:
					_retrace(technique, a, b, size, attack, monster)
				if technique.takes_tamer(_tamer_pos, a, b):
					_carry_tamer(technique, a, b)
			else:
				# Le Forme (tre colpi a triangolo, tre linee a ventaglio), la
				# miccia di Powder Keg e il fuoco a terra del Finale.
				_strike_pieces(technique, shape, origin, start, b, size, attack, damage_scale)
			# Whiplash col suo Finale: la punta tira verso il mostro chi prende.
			if technique.tip_pull > 0.0 and technique.shape == TechniqueData.Shape.LINE:
				_pull_tip(technique, a, b, size, monster)
			# Hot Breath con lo Scambio: continua a soffiare nella stessa direzione.
			if technique.breath_hits > 1 and technique.effect == TechniqueData.Effect.DAMAGE:
				var reach: float = a.distance_to(b) if shape != TechniqueData.Shape.CIRCLE else size
				var direction: Vector2 = (b - a).normalized() if a.distance_squared_to(b) > 0.0001 else Vector2.RIGHT
				var interval: float = technique.breath_seconds / technique.breath_hits
				_breaths.append([attack, technique.breath_hits, 1, interval, interval, shape, monster, a, direction, reach, size, technique.type.color, technique.vfx, technique.vfx_sheet])
			# Passo M21: il getto che gira (Water Jet) e l'anello che si ritira (Ripple).
			if technique.effect == TechniqueData.Effect.DAMAGE:
				_water_extras(technique, shape, a, b, size, attack, monster)
				_plan_return(technique, shape, a, b, size, attack, monster)
				_leave_crack(technique, a, b, size, attack)
				if technique.mirror_share > 0.0:
					mirrors_wanted.emit(a, size, technique.duration, technique.mirror_share, monster)
				if technique.carries_things:
					_mixed.carry(a, b, size, technique.carries_home)
			# Passo M26: la Scia e il Finale degli scatti e delle linee.
			_air_extras(technique, shape, start, b, size, attack)
			# Passo M27: la Scia e il Finale degli scatti del Metallo.
			if technique.effect == TechniqueData.Effect.DASH:
				_metal_dash_extras(technique, start, b, size, attack, damage_scale)
		TechniqueData.Effect.DAMAGE_AND_BURN, TechniqueData.Effect.DASH_AND_BURN, TechniqueData.Effect.DASH_TO_TAMER:
			# Il colpo, poi l'area resta a terra (il fuoco del furetto porta la
			# bruciatura a ogni scatto, perché la copia la eredita). Con la
			# Forma a ventaglio (Lava Flow) le linee sono tre, ognuna col suo fuoco.
			var pieces: PackedVector2Array = PackedVector2Array([a, b])
			if technique.effect == TechniqueData.Effect.DAMAGE_AND_BURN and shape == TechniqueData.Shape.LINE:
				pieces = technique.line_pieces(a, b, size)
			# Passo M27: Caltrops con la Forma della trappola, tre aree più
			# piccole a triangolo attorno al punto.
			elif technique.effect == TechniqueData.Effect.DAMAGE_AND_BURN and shape == TechniqueData.Shape.CIRCLE and (technique.split_strikes > 1 or technique.second_eye):
				pieces = _split_circle(technique, origin, a, size)
			for k: int in range(0, pieces.size(), 2):
				var hit: AttackInfo = attack if k == 0 else _piece(attack)
				# Passo M24: Bramble Patch con la sua Forma, un anello vuoto al centro.
				if technique.ring_hole > 0.0 and shape == TechniqueData.Shape.CIRCLE:
					hit.inner_radius = size * technique.ring_hole
				# Lava Flow: scorre, quindi colpisce man mano che avanza.
				if technique.flow_speed > 0.0 and shape == TechniqueData.Shape.LINE:
					_start_flow(technique, pieces[k], pieces[k + 1], size, hit, burn_seconds)
					continue
				# Headwind con la sua Forma: il primo soffio li butta verso l'asse.
				hit.knockback = technique.knockback_distance if technique.push_to_axis else 0.0
				hit.knockback_to_axis = technique.push_to_axis
				area_damage_requested.emit(shape, pieces[k], pieces[k + 1], size, hit)
				var group: int = _new_group()
				# L'area a terra: una, o i cerchi in fila dell'anello (passo M24).
				var ground_size: float = size * (technique.ground_share if technique.ground_share > 0.0 else 1.0)
				for spot: Array in ground_spots(technique, shape, pieces[k], pieces[k + 1], ground_size):
					var tick: float = BURN_TICK
					var ground: AttackInfo = attack.with_damage(technique.damage_per_second * BURN_TICK * damage_scale)
					if technique.hurts_walkers:
						# Guarda spesso quanta strada fa chi c'è dentro; il danno è per unità.
						tick = WALK_TICK
						ground.damage = technique.damage_per_second * damage_scale
						ground.hurts_walkers = true
					if technique.refills_mark > 0:
						tick = WALK_TICK
						_mixed.flood(ground, technique)
					if technique.ground_state_only:
						# Il filo: guarda spesso chi lo attraversa, e lascia solo lo stato.
						tick = WALK_TICK
						ground.damage = 0.0
						ground.leaves_mark = false
						ground.can_knock_down = false
					ground.wind_slow = technique.wind_slow
					ground.knockback = 0.0
					if technique.thorns and _grows(monster):
						# I rovi del Campo di rovi, quando lo lancia la lumaca, crescono come la scia.
						var bramble: Bramble = _add_bramble(shape, spot[0], spot[1], spot[2], ground, burn_seconds, tick, monster, group, 0.0, technique.vfx, technique.vfx_sheet)
						# Passo M24: con la Forma dell'area che resta seguono la lumaca.
						if technique.follows_caster:
							_follow_bramble(bramble, monster, origin)
					elif technique.area_growth > 0.0 or technique.catch_growth > 0.0 or technique.follows_caster or technique.embers > 0 or technique.close_hit > 0.0 or technique.finale_traps > 0:
						# Passo M20: l'area che si allarga o si allunga, che segue il
						# mostro, che lascia le braci. Passo M22: che si richiude
						# colpendo chi è ancora dentro (Sinkhole). Passo M24: che
						# lascia le vesce quando sparisce (Fairy Ring).
						var living: LivingArea = _add_living(technique, shape, spot[0], spot[1], spot[2], ground, burn_seconds, monster, origin)
						if living != null and technique.close_hit > 0.0:
							living.close_attack = attack.with_damage(attack.damage * technique.close_hit)
						if living != null and technique.finale_traps > 0:
							living.finale_traps = technique.finale_traps
							living.trap_technique = technique
							living.trap_attack = attack.with_damage(attack.damage)
							living.trap_scale = technique.launch_growth
					else:
						_add_burn([spot[0], spot[1], spot[2], ground, burn_seconds, 0.0, technique.type, shape, tick], technique.vfx, technique.vfx_sheet)
			# Blaze Trail col suo Finale: quando lo scatto arriva, tutta la scia
			# si accende insieme e colpisce chi ci sta sopra.
			if technique.trail_flash > 0.0 and technique.effect == TechniqueData.Effect.DASH_AND_BURN:
				var travel: float = a.distance_to(b) / technique.dash_speed if technique.dash_speed > 0.0 else 0.0
				_flashes.append([travel, a, b, size, attack.with_damage(attack.damage * technique.trail_flash), technique.type.color])
				if travel <= 0.0:
					_update_flashes(0.0)
		TechniqueData.Effect.LEAP_AND_BURN:
			# Il mostro salta sul cerchio: colpo e fiamme quando atterra, cioè
			# dopo il tempo che gli serve per arrivarci (la squadra lo muove
			# alla stessa velocità, col tempo di gioco).
			var flight: float = origin.distance_to(a) / technique.dash_speed if technique.dash_speed > 0.0 else 0.0
			var ground: Array = [a, b, size, attack.with_damage(technique.damage_per_second * BURN_TICK * damage_scale), burn_seconds, 0.0, technique.type, shape, BURN_TICK]
			attack.damage *= 1.0 + minf(origin.distance_to(a) * technique.leap_growth, technique.leap_growth_max)
			# Passo M22: un salto senza fiamme (Ground Pound) non lascia niente a
			# terra; con la Forma del salto l'atterraggio è un anello che si allarga.
			if burn_seconds <= 0.0:
				ground = []
			var leap: Array = [flight, a, size, attack, ground, technique.type.color, _landing_vfx(technique)]
			if technique.landing_ring > 0.0:
				leap.append([size * technique.landing_ring, technique.ring_seconds])
			_leaps.append(leap)
			if flight <= 0.0:
				_update_leaps(0.0)
		TechniqueData.Effect.BURROW:
			# Il mostro va sotto terra fino al cerchio: il colpo quando riemerge,
			# dopo il tempo che gli serve per arrivarci (come il balzo). Nessuna
			# area a terra.
			var dig: float = technique.landing_seconds(origin, a)
			attack.squad_heal = technique.tide_heal if technique.tide_rises else 0.0
			_leaps.append([dig, a, size, attack, [], technique.type.color, _landing_vfx(technique)])
			if dig <= 0.0:
				_update_leaps(0.0)
		TechniqueData.Effect.CRYSTAL_RAIN:
			# I cristalli cadono a intervalli regolari per duration secondi; il
			# primo subito. Solo il primo fa reagire (è il colpo di lancio).
			var count: int = maxi(technique.hits, 1)
			var rain: Array = [a, size, technique.hit_radius, attack, count, 0, technique.duration / count, 0.0, technique.type.color]
			# Passo M22: la Forma della pioggia (segue il domatore) e il Finale
			# di Crystal Shower (le schegge a terra).
			var shard: AttackInfo = null
			if technique.shard_seconds > 0.0 and technique.shard_damage_per_second > 0.0:
				shard = attack.with_damage(technique.shard_damage_per_second * BURN_TICK * damage_scale)
			rain.append_array([technique.follows_tamer, _tamer_pos, shard, technique.shard_seconds, technique.type])
			_crystal_rains.append(rain)
			_update_crystal_rains(0.0)
		TechniqueData.Effect.LEAF_FAN:
			# Le foglie: ognuna spinge il primo nemico e trapassa gli altri.
			# Frond Fan: dove passano fanno crescere i rovi (le punture dei
			# rovi nuovi sono una copia fatta prima della spinta).
			var thorns: AttackInfo = null
			if technique.grows_brambles:
				thorns = attack.with_damage(technique.bramble_damage_per_second * BURN_TICK * damage_scale)
			attack.knockback = technique.knockback_distance
			attack.single_target = true
			_throw_leaves(a, b, size, technique, attack, thorns, monster)
		TechniqueData.Effect.STUN:
			attack.stun_seconds = technique.stun_seconds
			attack.latches = technique.latches
			if technique.latch_bonus > 0.0:
				attack.armor_break_bonus = technique.latch_bonus
				attack.armor_break_seconds = technique.stun_seconds
			area_damage_requested.emit(shape, a, b, size, attack)
		TechniqueData.Effect.DISCHARGE:
			# Blow a Fuse: il cerchio attorno al mostro, grande quanto era
			# carica la batteria. Si vede da qui, perché la misura la sa solo
			# il combattimento.
			area_damage_requested.emit(TechniqueData.Shape.CIRCLE, a, a, size, attack)
			hit_area_shown.emit(TechniqueData.Shape.CIRCLE, a, a, size, technique.type.color, technique.vfx, technique.vfx_sheet)
		TechniqueData.Effect.KNOCKBACK when technique.hurl_range > 0.0:
			hurl_wanted.emit(technique, monster, a, b)
		TechniqueData.Effect.KNOCKBACK:
			if technique.flings_fooled:
				# Fanno male gli ingannati che volano: la ventata spinge e basta.
				fling_wanted.emit(technique, attack, monster, a, b, size)
				attack.damage = 0.0
			attack.knockback = technique.knockback_distance * knock_scale
			# Passo M26: Headwind con la sua Forma spinge verso l'asse del cono.
			attack.knockback_to_axis = technique.push_to_axis
			attack.knockback_inward = technique.pull_in
			attack.gathers = technique.gathers
			area_damage_requested.emit(shape, a, b, size, attack)
		TechniqueData.Effect.STAT_BOOST, TechniqueData.Effect.NEEDLE_STORM, TechniqueData.Effect.SQUAD_BOOST, TechniqueData.Effect.HEARTBEAT_RUSH:
			# I potenziamenti, la Tempesta di aghi e il battito (Wing Frenzy)
			# li tiene la squadra, che sa dov'è il mostro (come si vedono:
			# AttackEffects e i proiettili).
			_tell_ally(technique)
			# Second Wind: anche il domatore corre di più.
			if technique.effect == TechniqueData.Effect.SQUAD_BOOST and technique.mend_haste > 0.0:
				tamer_hurried.emit(technique.mend_haste, technique.duration)
		TechniqueData.Effect.BOLT_RAIN:
			# Thunderhead: i fulmini cadono a intervalli regolari per duration
			# secondi attorno al mostro che l'ha lanciata (dov'è a ogni
			# fulmine); il primo subito. Solo il primo fa reagire (è il colpo
			# di lancio).
			var bolts: int = maxi(technique.hits, 1)
			# Passo M26: in fondo, la Forma della pioggia (segue il domatore) e
			# quella di Thunderhead (cerca i carichi).
			_bolt_rains.append([attack, bolts, 0, technique.duration / bolts, 0.0, technique.radius, technique.hit_radius, technique.type.color, technique.vfx, technique.vfx_sheet, monster, origin, technique.bolts_strike_caster, technique.bolt_link_sheet, technique.follows_tamer, technique.seeks_charged])
			_update_bolt_rains(0.0)
		TechniqueData.Effect.FLURRY:
			# Flurry: i graffi partono a intervalli regolari per duration
			# secondi, tutti dal punto e nella direzione del lancio; il primo
			# subito. Ognuno prende il nemico più vicino davanti.
			var scratches: int = maxi(technique.hits, 1)
			attack.single_target = true
			_flurries.append([attack, scratches, 0, technique.duration / scratches, 0.0, a, b, size, technique.hit_radius, technique.type.color, technique.vfx, technique.vfx_sheet])
			_update_flurries(0.0)
		TechniqueData.Effect.CHAIN:
			# Il primo colpo prende un nemico solo; i salti li fa l'orda.
			attack.single_target = true
			attack.chain_jumps = technique.chain_jumps
			attack.chain_range = technique.chain_range
			attack.chain_return_share = technique.chain_return_share if technique.chain_returns else 0.0
			# Passo M26: la Forma della catena e quella di Forked Lightning.
			attack.chain_split = technique.chain_split
			attack.chain_farthest = technique.chain_farthest
			area_damage_requested.emit(shape, a, b, size, attack)
		TechniqueData.Effect.TRAP:
			# Passo M27: Tripwire, il filo teso dal mostro lungo la linea.
			if technique.shape == TechniqueData.Shape.LINE:
				_lay_wires(technique, a, b, size, attack)
				return
			# Niente colpo al lancio: scatta quando un nemico ci passa sopra.
			# Puffball ne posa più d'una, in cerchio attorno al centro mirato.
			for center: Vector2 in trap_spots(technique, origin, a):
				_place_trap(center, size, technique, attack, false, technique.launch_growth)
		TechniqueData.Effect.HEAL_AND_SCALD:
			if technique.duration > 0.0:
				# Hot Spring (passo M21): la pozza sotto il domatore.
				_start_spring(technique, attack)
			else:
				# Senza mira: cura il domatore e scotta chi gli sta attorno.
				_inborn.healed(monster, TechniqueData.ALLY_TAMER, technique.heal_fraction)
				tamer_heal_requested.emit(technique.heal_fraction)
				area_damage_requested.emit(TechniqueData.Shape.CIRCLE, _tamer_pos, _tamer_pos, technique.radius, attack)
		TechniqueData.Effect.WARD:
			if technique.helps_ally() and technique.ally >= 0:
				# Trapianto: il ciuffo va a un compagno (lo tiene la Squadra), non attorno al domatore.
				_tell_ally(technique)
				hit_area_shown.emit(TechniqueData.Shape.CIRCLE, _monster_positions[technique.ally], _monster_positions[technique.ally], technique.hit_radius, technique.type.color, technique.vfx, technique.sting_sheet)
			else:
				_raise_ward(technique, attack, size)
		TechniqueData.Effect.BALLOON:
			balloon_wanted.emit(technique, attack, monster, a, b)
		TechniqueData.Effect.CHASE:
			chase_wanted.emit(technique, attack, monster, origin, a)
		TechniqueData.Effect.STONES:
			hit_area_shown.emit(TechniqueData.Shape.CIRCLE, a, a, size, technique.type.color, technique.vfx, technique.vfx_sheet)
			stones_wanted.emit(monster, a, attack)
		TechniqueData.Effect.CALL_HOME:
			hit_area_shown.emit(TechniqueData.Shape.CIRCLE, a, a, size, technique.type.color, technique.vfx, technique.vfx_sheet)
			home_called.emit(monster, attack, a, size)
		TechniqueData.Effect.STORM:
			storm_wanted.emit(monster, technique, attack)
		TechniqueData.Effect.ROLL:
			roll_wanted.emit(monster, technique, attack, a, b, size)
		TechniqueData.Effect.BELL:
			area_damage_requested.emit(TechniqueData.Shape.CIRCLE, a, a, size, attack)
			bell_wanted.emit(monster, a, size)
		TechniqueData.Effect.TIDE:
			tide_wanted.emit(monster, a, size, attack)
		TechniqueData.Effect.PEARL_TOSS:
			pearl_tossed.emit(monster, a, size, attack)
		TechniqueData.Effect.CIRCUIT:
			circuit_wanted.emit(monster, technique, attack)
		TechniqueData.Effect.SAND_LINE:
			_draw_line(technique, origin, a, size, attack)
		TechniqueData.Effect.EMBRACE:
			# Al lancio prende chi c'è; il danno è il morso di quando si chiude.
			var bite: AttackInfo = attack.with_damage(attack.damage)
			attack.damage = 0.0
			area_damage_requested.emit(shape, a, b, size, attack)
			embrace_wanted.emit(monster, technique, bite, a, b - a)
		TechniqueData.Effect.MOUTHFUL:
			mouthful_wanted.emit(monster, technique, attack, a, size)
		TechniqueData.Effect.BONES:
			pass  # le ossa le dà la squadra, e si vedono con bones_shown
		TechniqueData.Effect.RALLY:
			hit_area_shown.emit(TechniqueData.Shape.CIRCLE, a, a, size, technique.type.color, technique.vfx, technique.vfx_sheet)
		TechniqueData.Effect.SCATTER:
			attack.picks = HordePicks.of(technique)
			if technique.heal_fraction > 0.0:
				# Make a Wish, a criniera piena.
				_inborn.healed(monster, TechniqueData.ALLY_TAMER, technique.heal_fraction)
				tamer_heal_requested.emit(technique.heal_fraction)
			var middle: Vector2 = a if technique.picks in [TechniqueData.Picks.NEAR_CASTER, TechniqueData.Picks.DAZZLED, TechniqueData.Picks.BEARING] else _tamer_pos
			area_damage_requested.emit(TechniqueData.Shape.CIRCLE, middle, middle, size, attack)
		TechniqueData.Effect.REWIND:
			# Ebb Tide (passo M21): la vita persa negli ultimi secondi torna.
			_rewind(technique, attack)
		TechniqueData.Effect.PULL:
			# Passo M24: Grapple, i tentacoli afferrano e trascinano.
			if technique.grab_count > 0:
				_start_grabs(technique, attack, monster, origin, a)
				return
			# Passo M24: il Finale del risucchio, quando il gorgo finisce.
			_add_pull_burst(technique, attack, -1, a)
			# Il colpo iniziale non fa danno ma bagna e manda a terra chi è debole.
			area_damage_requested.emit(shape, a, b, size, attack)
			# Passo M26: più gorghi insieme, con lo stato a scatti (Dust Devil).
			_start_vortex(technique, a, monster, attack)
		TechniqueData.Effect.RAIN:
			# Il colpo, poi la pioggia resta a terra: danno poco a scatti e
			# rinnova il segno; con heal_fraction cura il domatore solo se è
			# sotto (vedi _update_rains).
			# La pioggia la disegna AttackEffects dal lancio della tecnica.
			if technique.follows_enemy:
				_rain_serial += 1
				attack.mark_once = _rain_serial
			area_damage_requested.emit(shape, a, b, size, attack)
			var rain_ground: AttackInfo = attack.with_damage(technique.damage_per_second * BURN_TICK * damage_scale)
			if technique.follows_tamer:
				# Passo M21, Forma della pioggia: si sposta col domatore.
				_add_living(technique, shape, a, b, size, rain_ground, technique.duration, monster, origin)
			elif technique.follows_enemy:
				for k: int in maxi(technique.clouds, 1):
					var cloud: LivingArea = _add_living(technique, shape, a, b, size, rain_ground, technique.duration, monster, origin)
					if cloud != null:
						# La seconda nuvola va su un altro nemico.
						cloud.hunts = horde != null
						if horde != null:
							cloud.prey = horde.nearest_enemy_position(a, size * CLOUD_REACH, size * k)
			else:
				# Passo M33b: in fondo durata piena e aspetto, per il Rigoglio.
				_burns.append([a, b, size, rain_ground, technique.duration, 0.0, technique.type, shape, BURN_TICK, technique.duration, TechniqueData.Vfx.AUTO, null])
			# Il primo scatto di cura subito (solo se la pioggia cura: Downpour no).
			if technique.heal_fraction > 0.0:
				_rains.append([a, size, technique.duration, technique.heal_fraction * HEAL_TICK, HEAL_TICK])
		TechniqueData.Effect.DECOY:
			# Passo M24 (Honeypot): le esche sono una lista, mandata all'orda
			# insieme alle tagliole che attirano (una, o due con la Forma).
			_start_lures(technique, attack, origin, a)
		TechniqueData.Effect.SHIELD:
			if technique.guards_squad:
				for m: int in _monster_positions.size():
					if not ReserveSystem.is_out(_field, m) and _life_shares.get(m, 1.0) > 0.0:
						_shield_monster(technique, attack, m)
						ally_helped.emit(technique, m)
				return
			if technique.heal_fraction > 0.0:
				_mixed.mend(monster, technique.ally, technique.heal_fraction)
			if technique.ally >= 0:
				_shield_monster(technique, attack, technique.ally)
				var mate: int = _inborn.shares_with(technique.ally, monster)
				if mate >= 0:
					_shield_monster(technique, attack, mate)
			elif not technique.helps_ally() or technique.ally == TechniqueData.ALLY_TAMER:
				_raise_guard(technique, attack)
			_tell_ally(technique)
		TechniqueData.Effect.MEND:
			if technique.takes_charge > 0.0:
				_mixed.jump_start(technique, monster, origin)
			elif technique.ally >= 0:
				_inborn.healed(monster, technique.ally, technique.heal_fraction)
				monster_mend_requested.emit(technique.ally, technique.heal_fraction)
			elif technique.ally == TechniqueData.ALLY_TAMER:
				_inborn.healed(monster, TechniqueData.ALLY_TAMER, technique.heal_fraction)
				tamer_heal_requested.emit(technique.heal_fraction)
				if technique.mend_haste > 0.0:
					tamer_hurried.emit(technique.mend_haste, technique.mend_haste_seconds)
			_tell_ally(technique)


# Il colpo di lancio della tecnica technique del mostro monster (passiva
# attiva: passive, può essere vuota), con il danno per damage_scale (bonus di
# raffica, classe e di quello che il mostro ha speso).
func _technique_attack(technique: TechniqueData, monster: int, damage_scale: float) -> AttackInfo:
	# Le tecniche possono mandare a terra chi è debole; gli attacchi base no.
	var attack: AttackInfo = AttackInfo.new(technique.damage * damage_scale, technique.type, true)
	# Solo il colpo di lancio fa scattare le reazioni (le copie usate per il
	# danno nel tempo non lo ereditano).
	attack.can_react = true
	attack.downed_multiplier = technique.downed_damage_multiplier
	# Lo stato del suo elemento (e il terrore delle mosse di controllo): anche
	# le aree a terra lo portano a ogni scatto, perché le loro copie lo
	# ereditano (ma solo il colpo di lancio fa crescere la bruciatura).
	technique.fill_states(attack, damage_scale)
	for spat: TypeData in technique.spat:
		attack.lend_state(spat, technique.affinity)
	# Chomp: più danno su chi ha già lo stato del suo elemento.
	attack.state_multiplier = technique.state_damage_multiplier
	# Heartpiercer: doppio sugli élite.
	attack.elite_multiplier = technique.elite_damage_multiplier
	attack.charging_multiplier = technique.charging_multiplier
	attack.stops_attack = technique.stops_attack
	attack.self_harm = technique.self_harm
	# L'esca della tartaruga: Bear Trap mette all'amo; Clamp Down e Bear Trap
	# fanno di più su chi è all'amo.
	attack.hook_seconds = technique.hook_seconds
	attack.hooked_multiplier = technique.hooked_damage_multiplier
	attack.pass_radius = technique.passes_state
	attack.strong_against = technique.strong_against
	attack.strong_bonus = technique.strong_bonus
	attack.strong_spends = technique.strong_spends
	attack.eats_burn = technique.eats_burn
	attack.drinks_burn = technique.drinks_burn > 0.0
	attack.burn_head_start = technique.burn_head_start
	attack.crowd_growth = technique.crowd_growth
	attack.crowd_growth_max = technique.crowd_growth_max
	attack.crowd_elite = technique.crowd_elite
	attack.twice_states = technique.twice_states
	attack.wind_slow = technique.wind_slow
	attack.mark_uses = technique.mark_uses
	attack.center_bonus = technique.center_bonus
	attack.center_reach = technique.radius * technique.center_share
	attack.unbalance_falls = technique.unbalance_falls
	attack.lodge_damage = technique.lodge_damage * damage_scale
	attack.lodge_max = technique.lodge_max
	attack.lodge_seconds = technique.lodge_seconds
	attack.bubbles = technique.plants_bubbles
	# Passo N7: un Campo al lancio fa solo il primo scatto della sua area.
	if technique.no_launch_hit:
		attack.damage = 0.0 if technique.hurts_walkers or technique.wind_slow > 0.0 else technique.damage_per_second * BURN_TICK * damage_scale
	attack.pierce_growth = technique.pierce_growth
	attack.pierce_growth_max = technique.pierce_growth_max
	attack.charge_count = technique.charge_count
	attack.skewer = technique.skewer
	attack.reopens_seconds = technique.reopens_seconds
	attack.renews_states = technique.renews_states
	attack.stretches_states = technique.stretches_states
	attack.stretch_max = technique.stretch_max
	attack.ignores_resistance = technique.ignores_resistance
	attack.souvenirs = technique.souvenirs
	attack.silk = technique.silk
	if technique.cracks.y > 0.0:
		attack.armor_break_bonus = maxf(attack.armor_break_bonus, technique.cracks.x)
		attack.armor_break_seconds = maxf(attack.armor_break_seconds, technique.cracks.y)
	attack.free_jumps = technique.free_jumps
	if technique.burning_focus > 0.0 or technique.charged_focus > 0.0:
		attack.focus_back = AttackInfo.FocusBack.new()
		attack.focus_back.status = Horde.STATUS_BURN if technique.burning_focus > 0.0 else Horde.STATUS_CHARGED
		attack.focus_back.amount = maxf(technique.burning_focus, technique.charged_focus)
		attack.focus_back.kill_factor = technique.burning_focus_kill
	if technique.fallen_heal > 0.0:
		attack.fallen_feed = AttackInfo.FallenFeed.new()
		attack.fallen_feed.each = technique.fallen_heal
		attack.fallen_feed.most = technique.fallen_heal_max
		attack.fallen_feed.both = technique.fallen_heal_both
	attack.leaves_mark = technique.leaves_mark
	attack.can_react = technique.leaves_mark
	# Colpo al cuore: un nemico solo, il più vicino al centro del cerchio mirato.
	attack.single_target = technique.single_target
	if technique.ties > 0:
		attack.picks = HordePicks.of(technique)
	# Passo M20: colpo singolo forte che prende anche un secondo nemico; Chomp
	# che morde chi ha lo stato più forte.
	attack.second_target = technique.second_target
	attack.strongest_state = technique.strongest_state_target
	# Passo M27: Coup de Grâce (finisce chi resta sotto la soglia; con la
	# Forma prende chi ha meno vita).
	attack.execute_below = technique.execute_below
	attack.execute_elite_below = technique.execute_elite_below
	attack.weakest_target = technique.weakest_target
	# Chi la lancia: suoi i colpi finali, anche quelli delle aree a terra e
	# delle trappole (le copie lo ereditano).
	attack.source = monster
	attack.technique = technique
	_launches += 1
	attack.launch = _launches
	# La batteria del lemure si carica coi nemici presi: anche i colpi che non
	# fanno reagire (i fulmini di Stormcatcher dopo il primo) vanno contati.
	attack.counts_struck = technique.battery_per_hit > 0
	# Il presagio della falena: chi guarda lo lascia, Doomlight lo fa avverare.
	if technique.fulfils_omens:
		attack.omen = AttackInfo.Omen.new()
		attack.omen.fulfils = true
	elif technique.omens > 0 or technique.is_glance:
		attack.omen = AttackInfo.omens_of(_monster_data[monster] if monster >= 0 and monster < _monster_data.size() else null, maxi(technique.omens, 1))
	# Passo M28: Wither, il prezzo di Blight, il Finale di Contagion.
	_corruption_attack(attack, technique)
	return attack


## Da collegare al segnale base_area_attack_fired della squadra: un attacco
## base che colpisce subito un'area. Il colpo lo prepara la squadra (come si
## vede lo decide AttackEffects, collegato allo stesso segnale).
func on_base_area_attack_fired(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo) -> void:
	area_damage_requested.emit(shape, a, b, size, attack)
	_inborn.spring_carried(attack.source, shape, a, b, size)


## Da collegare al segnale trail_dropped della squadra: un pezzo di scia
## (rovi della lumaca) resta a terra per seconds secondi di gioco e punge chi
## ci sta sopra ogni sting_seconds, con lo stesso meccanismo del terreno ardente.
func on_trail_dropped(a: Vector2, b: Vector2, width: float, attack: AttackInfo, sting_seconds: float, seconds: float) -> void:
	if sting_seconds <= 0.0:
		push_warning("Scia senza intervallo fra le punture: uso quello del terreno ardente.")
		sting_seconds = BURN_TICK
	if _grows(attack.source):
		# I rovi che crescono: tutta la scia posata finché un suo tratto non
		# arriva al massimo è un gruppo (vedi brambles_maxed).
		if not _trail_groups.has(attack.source):
			_trail_groups[attack.source] = _new_group()
		_add_bramble(TechniqueData.Shape.LINE, a, b, width, attack, seconds, sting_seconds, attack.source, _trail_groups[attack.source], 0.0, attack.vfx, attack.vfx_sheet)
		return
	_add_burn([a, b, width, attack, seconds, 0.0, attack.attack_type, TechniqueData.Shape.LINE, sting_seconds], attack.vfx, attack.vfx_sheet)


## Da collegare al segnale reactions_triggered dell'orda: fa la parte delle
## reazioni che non riguarda subito i nemici, l'area che resta a terra
## (Corrente, Folgorite, Sabbie mobili). Come si vedono le reazioni lo decide
## AttackEffects.
func on_reactions_triggered(reaction: ReactionData, positions: PackedVector2Array, _links: PackedVector2Array, source: int) -> void:
	_m33a_on_reaction(reaction, positions)  # Passo M33a: nube, tempesta, albero
	_m33b_reaction(reaction, positions)  # Passo M33b: Filone e Rigoglio
	if reaction.area_seconds <= 0.0 or reaction.area_radius <= 0.0 or positions.is_empty():
		return
	# Un'area sola, al centro dei nemici che hanno reagito.
	var center: Vector2 = Vector2.ZERO
	for point: Vector2 in positions:
		center += point
	center /= positions.size()
	# L'area è del mostro della tecnica che ha fatto scattare la reazione.
	var tick: float = reaction.area_tick_seconds if reaction.area_tick_seconds > 0.0 else BURN_TICK
	var area: AttackInfo = reaction.area_attack(tick)
	area.source = source
	var element: TypeData = reaction.area_color_element if reaction.area_color_element != null else reaction.element_a
	_add_burn([center, center, reaction.area_radius, area, reaction.area_seconds, 0.0, element, TechniqueData.Shape.CIRCLE, tick], reaction.area_vfx)
	_m34_area(reaction, area, center, tick)  # Passo M34: Escrescenza


## Da collegare al segnale techniques_ready della squadra (e a
## techniques_changed, quando l'evoluzione aggiunge una tecnica).
func on_techniques_ready(_techniques: Array[TechniqueData], owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_owner_slots = owner_slots
	_class_burst.crew(owner_slots)
	for k: int in owners.size():
		var owner_data: MonsterData = owners[k]
		var monster: int = owner_slots[k]
		if monster >= _monster_types.size():
			_monster_types.resize(monster + 1)
			_monster_data.resize(monster + 1)
		_monster_types[monster] = owner_data.primary_type
		_monster_data[monster] = owner_data
	_read_queue()


## Da collegare al segnale field_changed della riserva: la squadra che conta è
## quella in campo.
func on_field_changed(field: PackedInt32Array, reserve: PackedInt32Array) -> void:
	_field = field
	_class_burst.field(field, reserve)
	_emit_returning()
	_emit_class_forecast()


## Da collegare al segnale enemies_defeated_by dell'orda. Dominio minerale: chi
## muore per la tecnica passa terrore ai vicini.
func on_enemies_defeated_by(sources: PackedInt32Array, techniques: Array[TechniqueData], _kinds: Array[EnemyData], corrupted: PackedByteArray, causes: PackedByteArray, positions: PackedVector2Array) -> void:
	_feed_living(positions)
	# Passo M28: i nemici uccisi dalla squadra mentre dura Bloodlust.
	_count_bloodlust_kills(sources)
	var terror_shown: int = 0
	for k: int in sources.size():
		# Dominio minerale: chi muore per le punte terrorizza chi gli sta attorno.
		var technique: TechniqueData = techniques[k]
		if technique != null and technique.kill_terror_seconds > 0.0 and causes[k] != Horde.KILL_REACTION:
			_spread_terror(positions[k], technique, sources[k], terror_shown < MAX_TERROR_SHOWN)
			terror_shown += 1


# Dominio minerale: un nemico è morto in point per la tecnica: i nemici entro
# il suo raggio restano terrorizzati (un colpo senza danno né segno, del
# mostro della tecnica). show: farlo vedere (onde dal punto).
func _spread_terror(point: Vector2, technique: TechniqueData, source: int, show: bool) -> void:
	var fear: AttackInfo = AttackInfo.new(0.0, technique.type, false)
	fear.leaves_mark = false
	fear.can_react = false
	fear.terror_seconds = technique.kill_terror_seconds
	fear.source = source
	area_damage_requested.emit(TechniqueData.Shape.CIRCLE, point, point, technique.kill_terror_radius, fear)
	if show:
		hit_area_shown.emit(TechniqueData.Shape.CIRCLE, point, point, technique.kill_terror_radius, technique.type.color, TechniqueData.Vfx.WAVES, null)
	kill_terror_spread.emit(point, technique.kill_terror_radius, technique.kill_terror_seconds, source)


## Da collegare al segnale active_passives_changed della squadra: le passive accese.
func on_passives_changed(passives: Array[PassiveData]) -> void:
	_inborn.choose(passives)


## Da collegare al segnale state_lent della squadra (Lama rovente), che arriva appena prima
## che la tecnica parta.
func on_state_lent(slot: int, element: TypeData) -> void:
	_inborn.on_state_lent(slot, element)


## Da collegare al segnale grafts_changed della squadra (Trapianto).
func on_grafts_changed(monsters: PackedInt32Array, element: TypeData) -> void:
	_inborn.grafts = monsters
	_inborn.graft_element = element


## Da collegare al segnale knack_lent della squadra: la passiva effect vale per la mossa slot, che
## parte subito dopo.
func on_knack_lent(slot: int, effect: PassiveData.Effect) -> void:
	_inborn.knacks[slot] = effect


## Da collegare al segnale picks_struck dell'orda: ogni colpo si vede sotto chi l'ha preso.
func on_picks_struck(points: PackedVector2Array, attack: AttackInfo) -> void:
	var move: TechniqueData = attack.technique
	# Un seme è grande quanto un seme, comunque cresca la mossa.
	var wide: float = move.source_file().hit_radius if move.plants_seeds else move.hit_radius
	var widths: PackedFloat32Array = attack.picks.widths()
	for k: int in points.size():
		var at: Vector2 = points[k]
		hit_area_shown.emit(TechniqueData.Shape.CIRCLE, at, at, widths[k] if k < widths.size() else wide, move.type.color, move.vfx, move.vfx_sheet)


## Da collegare al segnale balloon_bounced dell'orda: il disegno di Hot Air a ogni rimbalzo.
func on_balloon_bounced(at: Vector2, attack: AttackInfo) -> void:
	var move: TechniqueData = attack.technique
	hit_area_shown.emit(TechniqueData.Shape.CIRCLE, at, at, maxf(move.width, 0.9), move.type.color, move.vfx, move.vfx_sheet)


## Da collegare al segnale bones_shown della squadra: le ossa di Bare Bones addosso a chi le riceve.
func on_bones_shown(spots: PackedVector2Array, technique: TechniqueData) -> void:
	for at: Vector2 in spots:
		hit_area_shown.emit(TechniqueData.Shape.CIRCLE, at, at, BONE_SIZE, technique.type.color, technique.vfx, technique.vfx_sheet)


## Da collegare al segnale table_bones_fell dell'orda: le ossa di Ultimo a tavola.
func on_table_bones_fell(spots: PackedVector2Array, attack: AttackInfo) -> void:
	for at: Vector2 in spots:
		hit_area_shown.emit(TechniqueData.Shape.CIRCLE, at, at, BONE_SIZE, attack.attack_type.color, attack.vfx, attack.vfx_sheet)


const BONE_SIZE: float = 1.0


## Da collegare al segnale chase_bitten dell'orda: ogni morso di Hot Pursuit.
func on_chase_bitten(at: Vector2, attack: AttackInfo) -> void:
	var move: TechniqueData = attack.technique
	hit_area_shown.emit(TechniqueData.Shape.CIRCLE, at, at, maxf(move.radius, 0.7), move.type.color, move.vfx, move.vfx_sheet)


## Da collegare ai segnali dell'orda sul nono gruppo: le scie che si alzano, la scossa a chi sta sul filo, il secondo morso,
## i figli che hanno messo radici (sono cose sul campo) e le loro spine, i rimbalzi della rotolata.
func on_storm_shown(pieces: Array[PackedVector2Array], attack: AttackInfo) -> void:
	var move: TechniqueData = attack.technique
	for piece: PackedVector2Array in pieces:
		hit_area_shown.emit(TechniqueData.Shape.LINE, piece[0], piece[1], maxf(move.width, 1.6), move.type.color, move.vfx, move.vfx_sheet)


func on_wire_bit_again(at: Vector2, attack: AttackInfo) -> void:
	on_chase_bitten(at, attack)


func on_kids_told(kids: Array[HordeKids.Kid]) -> void:
	_rooted_kids = kids.filter(func(kid: HordeKids.Kid) -> bool: return kid.state == HordeKids.State.ROOTED).size()


var _rooted_kids: int = 0


## Da collegare al segnale ash_bloomed dell'orda (Full Bloom).
func on_ash_bloomed(points: PackedVector2Array, technique: TechniqueData, source: int) -> void:
	_blooms.grown(points, technique, source)


var _blooms: CombatBlooms = CombatBlooms.new(self)


## Da collegare al segnale ash_told dell'orda: i mucchietti di cenere, come il prato, valgono una cosa.
func on_ash_told(points: PackedVector2Array, _lasting: PackedFloat32Array) -> void:
	_ashes = points.size()


var _ashes: int = 0


## Da collegare al segnale wiles_told dell'orda: richiami e specchi sono cose che restano sul campo.
func on_wiles_told(_marks: Array[Array], lures: Array[HordeWiles.Lure], mirrors: Array[HordeWiles.Mirrors]) -> void:
	_wile_things = lures.filter(func(lure: HordeWiles.Lure) -> bool: return lure.kind != HordeWiles.Bait.PLANT).size() + mirrors.size()


var _wile_things: int = 0


## Da collegare ai segnali dell'orda sui sassi fermi del casuario, e su cactus e testa lasciata dal diavolo spinoso.
func on_stones_told(marks: Array[Array]) -> void:
	_still_stones = marks.reduce(func(sum: int, mark: Array) -> int: return sum + int(not mark[4]), 0)


func on_heads_told(_stuck: Array[Array], standing: Array[Array]) -> void:
	_planted = standing.size()


## Dove qualcuno si è appena punto.
func on_pricked(at: Vector2, radius: float) -> void:
	hit_area_shown.emit(TechniqueData.Shape.CIRCLE, at, at, maxf(radius, 0.5), Color.WHITE, TechniqueData.Vfx.AUTO, PRICK_SHEET)


var _still_stones: int = 0
var _planted: int = 0
const PRICK_SHEET: VfxSheet = preload("res://data/vfx/cactus_prick.tres")
const ROD_SHEET: VfxSheet = preload("res://data/vfx/bolt_from_the_blue.tres")
const ROD_SIZE: float = 1.1


## Da collegare al segnale rod_struck dell'orda (Attira fulmini): la saetta in più si vede cadere.
func on_rod_struck(at: Vector2, attack: AttackInfo) -> void:
	hit_area_shown.emit(TechniqueData.Shape.CIRCLE, at, at, ROD_SIZE, attack.attack_type.color, TechniqueData.Vfx.AUTO, ROD_SHEET)


## Da collegare al segnale flowers_told dell'orda: i denti di leone sono cose che restano sul
## campo. Tutto il prato conta come una cosa sola.
func on_flowers_told(points: PackedVector2Array, lasting: PackedFloat32Array, seeds: SeedData) -> void:
	for at: Vector2 in _meadow:
		if not points.has(at):
			ground_area_ended.emit(at)
	for k: int in points.size():
		if not _meadow.has(points[k]) and seeds != null:
			ground_area_started.emit(TechniqueData.Shape.CIRCLE, points[k], points[k], seeds.flower_size, lasting[k], seeds.sprout_element.color, TechniqueData.Vfx.AUTO, seeds.flower_sheet)
	_meadow = points


## Da collegare al segnale flower_blew dell'orda: il soffio.
func on_flower_blew(at: Vector2, seeds: SeedData) -> void:
	hit_area_shown.emit(TechniqueData.Shape.CIRCLE, at, at, seeds.blow_radius * 0.4, seeds.sowing_element.color, TechniqueData.Vfx.AUTO, seeds.blow_sheet)


## Da collegare al segnale appetite_lent della squadra (Goloso), che arriva appena prima che la
## mossa slot parta.
func on_appetite_lent(slot: int) -> void:
	_inborn.appetite = slot


## Da collegare al segnale flame_lent della squadra (Pass the Torch), che arriva appena
## prima che la mossa slot parta: lascerà anche lo stato di element.
func on_flame_lent(slot: int, element: TypeData, strength: float) -> void:
	_mixed.lend_flame(slot, element, strength)


## Da collegare al segnale sharpened_changed della squadra (Whetstone): i mostri le cui
## mosse adesso non sentono le resistenze.
func on_sharpened_changed(monsters: PackedInt32Array) -> void:
	_mixed.sharpen(monsters)


## Da collegare al segnale reaped dell'orda (Stampede, Taproot, Bloodletting).
func on_reaped(source: int, reap: AttackInfo.Reap, gain: float) -> void:
	_mixed.reaped(source, reap, gain)


## Da collegare al segnale boulder_rolled dell'orda: il masso va avanti.
func on_boulder_rolled(attack: AttackInfo, at: Vector2) -> void:
	_mixed.roll_on(attack, at)


## Da collegare al segnale charges_taken dell'orda (Jump Start).
func on_charges_taken(spots: PackedVector2Array) -> void:
	_mixed.charges = spots


## Da collegare al segnale sparks_given della squadra (Jump Start con la sua alterazione).
func on_sparks_given(count: int) -> void:
	_mixed.sparks = count


## Da collegare al segnale technique_empowered della squadra, che arriva
## appena prima che la tecnica parta (Riposte che vendica).
func on_technique_empowered(slot: int, damage_multiplier: float) -> void:
	_empowered_multiplier = damage_multiplier * (_empowered_multiplier if _empowered_slot == slot else 1.0)
	_empowered_slot = slot


## Da collegare al segnale charge_stopped dell'orda, che arriva mentre lo scatto
## colpisce: la corsa finisce lì.
func on_charge_stopped(_source: int, at: Vector2) -> void:
	_charge_stop = at


## Da collegare al segnale technique_repeated della squadra: Overclock fa partire la
## mossa una seconda volta, che vale share della prima.
func on_technique_repeated(slot: int, technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2, share: float) -> void:
	_repeat_share = share
	on_technique_launched(slot, technique, origin, a, b)
	_repeat_share = 0.0


## Da collegare al segnale technique_battery_drained della squadra, che arriva
## appena prima che la tecnica parta: la tecnica slot svuota la batteria del
## suo mostro, che era carica per charge (0 = vuota, 1 = piena) (Blow a Fuse).
func on_technique_battery_drained(slot: int, charge: float) -> void:
	_drained_slot = slot
	_drained_charge = clampf(charge, 0.0, 1.0)


## Da collegare al segnale technique_ardor_used della squadra, che arriva
## appena prima che la tecnica parta: l'ardore del suo mostro (furetto)
## moltiplica il suo danno per damage_multiplier e la sua area per
## area_multiplier.
func on_technique_ardor_used(slot: int, damage_multiplier: float, area_multiplier: float) -> void:
	_ardor_slot = slot
	_ardor_damage = damage_multiplier
	_ardor_area = area_multiplier


## Da collegare al segnale focus_changed del sistema Tempo: quando il Focus si
## chiude parte la raffica, e la sua prima tecnica è speciale.
func on_focus_changed(active: bool) -> void:
	_burst_first_pending = not active
	_class_burst.open()
	_emit_returning()
	_emit_class_forecast()


## Da collegare al segnale technique_queue_changed della squadra: arriva anche
## appena prima di ogni lancio, con la mossa già tolta.
func on_technique_queue_changed(slots: PackedInt32Array) -> void:
	_queued_slots = slots.duplicate()
	_read_queue()


# Di chi sono le mosse in coda. Quando le mosse cambiano numero la coda arriva
# prima dell'elenco: si rilegge anche all'arrivo di quello.
func _read_queue() -> void:
	_queue_owners = PackedInt32Array()
	for slot: int in _queued_slots:
		_queue_owners.append(_owner_slots[slot] if slot < _owner_slots.size() else AttackInfo.SOURCE_NONE)
	_class_burst.queue(_queue_owners)
	_emit_returning()
	_emit_class_forecast()


## Da collegare ai segnali monster_knocked_out e monster_revived di MonsterHealth
## e monster_replaced della squadra: chi va a terra o se ne va non rientra.
func on_monster_knocked_out(monster: int) -> void:
	# Backlash: cade chi lo portava, e quello che aveva fermato torna adesso.
	if _ally_guards.has(monster):
		_give_back(_ally_guards[monster][5], monster)
	_class_burst.knocked_out(monster)
	_emit_returning()
	_emit_class_forecast()


func on_monster_revived(monster: int, _by_tamer: bool) -> void:
	_class_burst.revived(monster)


func on_monster_replaced(monster: int, _data: MonsterData, _level: int, _passive: PassiveData) -> void:
	_class_burst.replaced(monster)
	_emit_returning()
	_emit_class_forecast()


func _emit_returning() -> void:
	var monsters: PackedInt32Array = _class_burst.returning()
	if monsters != _returning:
		_returning = monsters
		returning_changed.emit(monsters, _class.return_damage_bonus)


func _emit_class_forecast() -> void:
	if _class != null:
		class_forecast_changed.emit(_class_burst.forecast(_queue_owners))


## Da collegare al segnale class_chosen della schermata di scelta.
func on_class_chosen(tamer_class: ClassData) -> void:
	_class = tamer_class
	_class_burst.choose(tamer_class)


## Da collegare al segnale sim_speed_changed del sistema Tempo.
func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## Da collegare al segnale monster_positions_changed della squadra: dove sono
## i mostri (Thunderhead cade attorno a chi l'ha lanciato).
func on_monster_positions_changed(positions: PackedVector2Array) -> void:
	_monster_positions = positions


## Da collegare al segnale position_changed del domatore.
func on_tamer_position_changed(tamer_position: Vector3) -> void:
	_tamer_pos = Vector2(tamer_position.x, tamer_position.z)


# Ventaglio di foglie: hits foglie sparse su tutta l'apertura del cono (a =
# punta, b = centro del bordo lontano, angle = apertura in gradi). Solo la
# prima foglia porta il colpo di lancio (fa reagire); le altre una copia.
# Frond Fan (thorns = le punture dei rovi, vuoto = niente rovi): quando sono
# volate tutte, i rovi del mostro che le foglie hanno toccato vanno al
# massimo, e lungo ogni foglia nascono rovi nuovi (un gruppo per lancio).
func _throw_leaves(a: Vector2, b: Vector2, size: float, technique: TechniqueData, attack: AttackInfo, thorns: AttackInfo = null, monster: int = AttackInfo.SOURCE_NONE) -> void:
	var ends: PackedVector2Array = leaf_ends(technique, a, b, size)
	if ends.is_empty():
		return
	var length: float = a.distance_to(ends[0])
	var color: Color = technique.type.color
	var paths: Array[Vector2] = []
	for k: int in ends.size():
		var direction: Vector2 = (ends[k] - a) / length
		var leaf: AttackInfo = attack if k == 0 else attack.with_damage(attack.damage)
		var hits: PackedVector2Array = _fly_leaf(a, direction, length, technique, leaf) if horde != null else PackedVector2Array()
		hit_area_shown.emit(TechniqueData.Shape.LINE, a, a + direction * length, technique.hit_radius, color, TechniqueData.Vfx.BEAM, null)
		leaf_flew.emit(a, a + direction * length, hits)
		paths.append(direction)
	if thorns == null:
		return
	for direction: Vector2 in paths:
		_grow_brambles_on(monster, a, a + direction * length, technique.hit_radius)
	var group: int = _new_group()
	for direction: Vector2 in paths:
		var from: Vector2 = a + direction * length * clampf(technique.bramble_from, 0.0, 1.0)
		var sting: AttackInfo = thorns.with_damage(thorns.damage)
		if _grows(monster):
			_add_bramble(TechniqueData.Shape.LINE, from, a + direction * length, technique.bramble_width, sting, technique.bramble_seconds, BURN_TICK, monster, group, technique.bramble_start_growth, TechniqueData.Vfx.SPIKES)
		else:
			sting.thorns = true
			_add_burn([from, a + direction * length, technique.bramble_width, sting, technique.bramble_seconds, 0.0, technique.type, TechniqueData.Shape.LINE, BURN_TICK], TechniqueData.Vfx.SPIKES)


# Una foglia da start verso direction per length unità: si guarda la sua
# strada a passi, chiedendo all'orda i nemici vicini a ogni passo. Il primo
# che incontra prende il colpo pieno e la spinta (all'indietro, nel verso
# della foglia); i successivi, sempre meno danno e nessuna spinta. Risponde i
# punti dei nemici presi, in ordine.
func _fly_leaf(start: Vector2, direction: Vector2, length: float, technique: TechniqueData, first: AttackInfo) -> PackedVector2Array:
	var damage: Array[float] = [first.damage]
	return leaf_path(horde.nearest_enemy_position, start, direction, length, technique, func(enemy: Vector2, place: int) -> void:
		if place == 0:
			var push_from: Vector2 = enemy - direction * LEAF_PUSH_OFFSET
			area_damage_requested.emit(TechniqueData.Shape.CIRCLE, push_from, push_from, LEAF_PUSH_OFFSET + TRAP_GRAB_RADIUS, first)
			return
		damage[0] *= technique.pierce_falloff
		var piece: AttackInfo = first.with_damage(damage[0])
		piece.knockback = 0.0
		area_damage_requested.emit(TechniqueData.Shape.CIRCLE, enemy, enemy, TRAP_GRAB_RADIUS, piece))


## Dove finisce ogni foglia di un ventaglio (LEAF_FAN) lanciato da a verso b,
## aperto size gradi; senza mira (passo M24, Forma del cono di Thorn Volley)
## tutto attorno, lunghe size, a distanze uguali. Vuoto se non ha lunghezza.
static func leaf_ends(technique: TechniqueData, a: Vector2, b: Vector2, size: float) -> PackedVector2Array:
	var count: int = maxi(technique.hits + technique.extra_hits, 1)
	var degrees: float = size
	if technique.shape == TechniqueData.Shape.NO_AIM:
		b = a + Vector2.RIGHT * size
		degrees = 360.0 * (count - 1) / count
	var ends: PackedVector2Array = PackedVector2Array()
	if a.distance_to(b) <= 0.0001:
		return ends
	var half: float = deg_to_rad(degrees) * 0.5
	for k: int in count:
		ends.append(a + (b - a).rotated(0.0 if count == 1 else lerpf(-half, half, float(k) / (count - 1))))
	return ends


## La strada di una foglia: chiama on_hit(nemico, quanti ne ha già presi) per
## ognuno che trapassa, in ordine, e risponde dove sono. nearest(punto, distanza
## massima, minima) dice il nemico più vicino: per il colpo vero la domanda
## all'orda, per l'anteprima dei colpi legati una più veloce.
static func leaf_path(nearest: Callable, start: Vector2, direction: Vector2, length: float, technique: TechniqueData, on_hit: Callable) -> PackedVector2Array:
	var hits: PackedVector2Array = PackedVector2Array()
	var reach: float = technique.hit_radius
	var step: float = maxf(reach * LEAF_STEP_FRACTION, 0.05)
	var most: int = technique.pierce_max + 1
	var t: float = 0.0
	while t <= length + step and hits.size() < most:
		var point: Vector2 = start + direction * minf(t, length)
		var skip: float = 0.0
		while hits.size() < most:
			var enemy: Vector2 = nearest.call(point, reach, skip)
			if not enemy.is_finite():
				break
			skip = point.distance_to(enemy) + NEAREST_STEP
			var along: float = (enemy - start).dot(direction)
			if hits.has(enemy) or along < 0.0 or along > length:
				continue
			on_hit.call(enemy, hits.size())
			hits.append(enemy)
		t += step
	return hits


# Aggiunge un'area a terra (voce come in _burns) e avvisa chi la disegna
# (sheet: un effetto preciso della libreria, se c'è).
func _add_burn(burn: Array, vfx: TechniqueData.Vfx, sheet: VfxSheet = null) -> void:
	# Passo M33b: in fondo alla voce la durata piena e l'aspetto (Rigoglio).
	if burn.size() == 9:
		burn.append_array([burn[4], vfx, sheet])
	_burns.append(burn)
	var color: Color = _color_of(burn)
	ground_area_started.emit(burn[7], burn[0], burn[1], burn[2], burn[4], color, vfx, sheet)


# Come si vede il colpo all'arrivo di un balzo o di uno scavo: la variante
# della tecnica, oppure uno scoppio.
static func _landing_vfx(technique: TechniqueData) -> TechniqueData.Vfx:
	return technique.vfx if technique.vfx != TechniqueData.Vfx.AUTO else TechniqueData.Vfx.BURST


# Il disegno proprio della mossa che ha dato questo colpo (null = quello
# solito): per i colpi che arrivano dopo il lancio (atterraggio, riemersione,
# cristalli, fili), che altrimenti lo perderebbero.
static func _move_sheet(attack: AttackInfo) -> VfxSheet:
	return attack.technique.vfx_sheet if attack != null and attack.technique != null else null


# Un'area a terra dura un certo tempo di gioco e colpisce a scatti regolari.
func _update_burns(sim_delta: float) -> void:
	var k: int = 0
	while k < _burns.size():
		var burn: Array = _burns[k]
		burn[4] -= sim_delta
		burn[5] += sim_delta
		while burn[5] >= burn[8]:
			burn[5] -= burn[8]
			var tick: AttackInfo = burn[3]
			if tick.technique != null and tick.technique.holds_fallen:
				tick.hold_down = maxf(burn[4], 0.0)
			tick.tick_seconds = burn[8]
			area_damage_requested.emit(burn[7], burn[0], burn[1], burn[2], burn[3])
		if burn[4] <= 0.0 and _inborn.keeps(burn, (burn[0] as Vector2).lerp(burn[1], 0.5), burn[9]):
			burn[4] += burn[9]
			_show_again(burn)
		if burn[4] <= 0.0:
			_burns.remove_at(k)
			if (burn[3] as AttackInfo).trace != null:
				fruit_area_ended.emit(burn[3], burn[0], burn[1])
		else:
			k += 1


# Il colore di un'area a terra: il suo elemento, o quello dello stato che le ha dato un frutto.
static func _color_of(burn: Array) -> Color:
	var trace: AttackInfo.Trace = (burn[3] as AttackInfo).trace
	var element: TypeData = trace.tint if trace != null and trace.tint != null else burn[6]
	return element.color if element != null else Color.WHITE


# Custode: un'area che ricomincia si vede da capo.
func _show_again(burn: Array) -> void:
	var color: Color = _color_of(burn)
	for bramble: Bramble in _brambles:
		if is_same(bramble.burn, burn):
			if not bramble_grown.get_connections().is_empty():
				bramble_grown.emit(bramble.id, burn[7], burn[0], burn[1], burn[2], bramble.level, bramble.data.bramble_growth_steps, burn[4], color)
				return
			break
	ground_area_started.emit(burn[7], burn[0], burn[1], burn[2], burn[4], color, burn[10], burn[11])


# I balzi in volo: all'atterraggio il colpo sul cerchio, poi le fiamme a terra.
func _update_leaps(sim_delta: float) -> void:
	var k: int = 0
	while k < _leaps.size():
		var leap: Array = _leaps[k]
		leap[0] -= sim_delta
		if leap[0] > 0.0:
			k += 1
			continue
		_leaps.remove_at(k)
		# Passo M22: l'atterraggio che diventa un anello che si allarga.
		if leap.size() > 7:
			_start_ring(leap)
			continue
		area_damage_requested.emit(TechniqueData.Shape.CIRCLE, leap[1], leap[1], leap[2], leap[3])
		hit_area_shown.emit(TechniqueData.Shape.CIRCLE, leap[1], leap[1], leap[2], leap[5], leap[6], _move_sheet(leap[3]))
		var landed: AttackInfo = leap[3]
		if landed.squad_heal > 0.0:
			_mixed.heal_all(landed.source, landed.squad_heal)
		if landed.technique != null and landed.technique.reopens_cracks:
			_reopen_cracks(landed.source)
		if not (leap[4] as Array).is_empty():
			_add_burn(leap[4], TechniqueData.Vfx.AUTO)


# Le piogge di cristalli: a ogni intervallo cade il cristallo successivo, sul
# punto successivo della spirale. Colpisce il nemico più vicino al punto, se
# ce n'è uno entro il raggio del cristallo (un colpo solo, su di lui).
func _update_crystal_rains(sim_delta: float) -> void:
	var k: int = 0
	while k < _crystal_rains.size():
		var rain: Array = _crystal_rains[k]
		rain[7] -= sim_delta
		while rain[7] <= 0.0 and rain[5] < rain[4]:
			rain[7] += rain[6]
			_drop_crystal(rain)
			rain[5] += 1
		if rain[5] >= rain[4]:
			_crystal_rains.remove_at(k)
		else:
			k += 1


func _drop_crystal(rain: Array) -> void:
	var n: int = rain[5]
	var count: int = rain[4]
	var center: Vector2 = rain[0]
	# Passo M22: la pioggia che segue il domatore si sposta con lui.
	if rain.size() > 9 and rain[9]:
		center += _tamer_pos - (rain[10] as Vector2)
	var point: Vector2 = center + Vector2.from_angle(GOLDEN_ANGLE * n) * (rain[1] as float) * sqrt((n + 0.5) / count)
	var launch: AttackInfo = rain[3]
	# Il primo cristallo è il colpo di lancio (fa reagire); gli altri sono copie.
	var crystal: AttackInfo = launch if n == 0 else launch.with_damage(launch.damage)
	crystal.single_target = true
	var color: Color = rain[8]
	var victim: Vector2 = horde.nearest_enemy_position(point, rain[2]) if horde != null else Horde.NO_ENEMY
	hit_area_shown.emit(TechniqueData.Shape.CIRCLE, point, point, CRYSTAL_FLASH_RADIUS, color, launch.technique.vfx if launch.technique != null else TechniqueData.Vfx.AUTO, _move_sheet(launch))
	if victim.is_finite():
		area_damage_requested.emit(TechniqueData.Shape.CIRCLE, victim, victim, TRAP_GRAB_RADIUS, crystal)
	crystal_fell.emit(point, victim, PackedVector2Array())
	# Passo M22: Crystal Shower col suo Finale: il cristallo resta a terra come
	# scheggia, grande quanto il suo colpo, e ferisce chi ci passa.
	if rain.size() > 11 and rain[11] != null:
		var shard: AttackInfo = rain[11]
		_add_burn([point, point, rain[2], shard.with_damage(shard.damage), rain[12], 0.0, rain[13], TechniqueData.Shape.CIRCLE, BURN_TICK], TechniqueData.Vfx.SPIKES)


# I Thunderhead: a ogni intervallo cade il fulmine successivo, attorno al
# mostro che l'ha lanciato, dov'è adesso.
func _update_bolt_rains(sim_delta: float) -> void:
	var k: int = 0
	while k < _bolt_rains.size():
		var storm: Array = _bolt_rains[k]
		storm[4] -= sim_delta
		while storm[4] <= 0.0 and storm[2] < storm[1]:
			storm[4] += storm[3]
			_drop_bolt(storm)
			storm[2] += 1
		if storm[2] >= storm[1]:
			_bolt_rains.remove_at(k)
		else:
			k += 1


# Un fulmine di Thunderhead: un punto a caso nel cerchio attorno al mostro e
# un nemico lì vicino, dentro il cerchio (vedi BOLT_TRIES). Colpisce un
# piccolo cerchio attorno a lui; senza nemici nel cerchio cade sul punto a caso.
# Senza le posizioni dei mostri (scene di prova che non le collegano) il
# cerchio resta dove il mostro era al lancio.
func _drop_bolt(storm: Array) -> void:
	var monster: int = storm[10]
	var center: Vector2 = _monster_positions[monster] if monster >= 0 and monster < _monster_positions.size() else storm[11]
	# Passo M26: con la Forma della pioggia i fulmini cadono attorno al domatore.
	if storm.size() > 14 and storm[14]:
		center = _tamer_pos
	var radius: float = storm[5]
	var target: Vector2 = Horde.NO_ENEMY
	var point: Vector2 = center
	var snap: float = (storm[6] as float) * BOLT_SNAP
	for attempt: int in BOLT_TRIES:
		point = center + Vector2.from_angle(_rng.randf() * TAU) * radius * sqrt(_rng.randf())
		var near: Vector2 = horde.nearest_enemy_position(point, snap) if horde != null else Horde.NO_ENEMY
		if near.is_finite() and near.distance_to(center) <= radius:
			target = near
			break
	if not target.is_finite() and horde != null:
		target = horde.nearest_enemy_position(point, radius * 2.0)
		if not target.is_finite() or target.distance_to(center) > radius:
			target = horde.nearest_enemy_position(center, radius)
	var on_enemy: bool = target.is_finite()
	if on_enemy:
		point = target
	var launch: AttackInfo = storm[0]
	# Il primo fulmine è il colpo di lancio (fa reagire); gli altri sono copie.
	var bolt: AttackInfo = launch if storm[2] == 0 else launch.with_damage(launch.damage)
	bolt.counts_struck = launch.counts_struck
	# Passo M26: Thunderhead con la sua Forma: l'orda fa cadere il fulmine sul
	# carico più vicino al punto scelto (o lì, senza carichi) e lo dice con
	# seek_landed (on_seek_landed lo disegna).
	if storm.size() > 15 and storm[15] and not storm[12]:
		bolt.seek_radius = storm[6]
		area_damage_requested.emit(TechniqueData.Shape.CIRCLE, center, point, radius, bolt)
		bolt.seek_radius = 0.0
		return
	if storm[12]:
		# Stormcatcher: il fulmine cade sul mostro, che lo attira, e da lui
		# salta sul nemico. Senza nemici nel cerchio resta sul mostro.
		hit_area_shown.emit(TechniqueData.Shape.CIRCLE, center, center, storm[6], storm[7], storm[8], storm[9])
		if on_enemy:
			var link: VfxSheet = storm[13]
			hit_area_shown.emit(TechniqueData.Shape.LINE, center, point, link.width if link != null else STORM_BEAM_WIDTH, storm[7], TechniqueData.Vfx.BEAM, link)
			area_damage_requested.emit(TechniqueData.Shape.CIRCLE, point, point, storm[6], bolt)
			hit_area_shown.emit(TechniqueData.Shape.CIRCLE, point, point, storm[6], storm[7], TechniqueData.Vfx.BURST, null)
		else:
			point = center
		bolt_fell.emit(point, on_enemy, center, radius)
		return
	area_damage_requested.emit(TechniqueData.Shape.CIRCLE, point, point, storm[6], bolt)
	hit_area_shown.emit(TechniqueData.Shape.CIRCLE, point, point, storm[6], storm[7], storm[8], storm[9])
	bolt_fell.emit(point, on_enemy, center, radius)


# Flurry: i graffi di ogni raffica in corso, quando tocca a loro.
func _update_flurries(sim_delta: float) -> void:
	var k: int = 0
	while k < _flurries.size():
		var flurry: Array = _flurries[k]
		flurry[4] -= sim_delta
		while flurry[4] <= 0.0 and flurry[2] < flurry[1]:
			flurry[4] += flurry[3]
			_scratch(flurry)
			flurry[2] += 1
		if flurry[2] >= flurry[1]:
			_flurries.remove_at(k)
		else:
			k += 1


# Un graffio di Flurry: colpisce il nemico più vicino alla punta dentro il cono
# (lo sceglie l'orda). Per disegnarlo chiede all'orda, prima del colpo, i
# nemici più vicini alla punta, uno dopo l'altro saltando quelli fuori dal
# cono (dietro, di lato): il primo dentro è lo stesso, e lì si vedono i
# graffi (anche quello che lo uccide). Se non c'è nessuno il graffio va a vuoto.
func _scratch(flurry: Array) -> void:
	var tip: Vector2 = flurry[5]
	var far: Vector2 = flurry[6]
	var target: Vector2 = _scratch_target(tip, far, flurry[7], flurry[8])
	var launch: AttackInfo = flurry[0]
	# Il primo graffio è il colpo di lancio (fa reagire); gli altri sono copie.
	var scratch: AttackInfo = launch if flurry[2] == 0 else launch.with_damage(launch.damage)
	area_damage_requested.emit(TechniqueData.Shape.CONE, tip, far, flurry[7], scratch)
	if target.is_finite():
		hit_area_shown.emit(TechniqueData.Shape.CIRCLE, target, target, flurry[8], flurry[9], flurry[10], flurry[11])


# Dove disegnare un graffio di Flurry (cono da tip a far, apertura in gradi):
# il nemico più vicino a tip dentro il cono; NO_ENEMY se non ce n'è.
func _scratch_target(tip: Vector2, far: Vector2, angle_degrees: float, margin: float) -> Vector2:
	if horde == null:
		return Horde.NO_ENEMY
	var reach: float = tip.distance_to(far) + margin
	var direction: Vector2 = far - tip
	var half: float = deg_to_rad(angle_degrees) * 0.5 + FLURRY_ANGLE_MARGIN
	var skip: float = 0.0
	for attempt: int in FLURRY_LOOKUPS:
		var near: Vector2 = horde.nearest_enemy_position(tip, reach, skip)
		if not near.is_finite():
			return Horde.NO_ENEMY
		if near.distance_to(tip) <= 0.0001 or absf(direction.angle_to(near - tip)) <= half:
			return near
		skip = near.distance_to(tip) + NEAREST_STEP
	return Horde.NO_ENEMY


# La pioggia del Diluvio: finché dura, a ogni scatto cura il domatore se lui
# è dentro il cerchio.
func _update_rains(sim_delta: float) -> void:
	var k: int = 0
	while k < _rains.size():
		var rain: Array = _rains[k]
		rain[4] += sim_delta
		while rain[4] >= HEAL_TICK and rain[2] > 0.0:
			rain[4] -= HEAL_TICK
			if _tamer_pos.distance_to(rain[0]) <= rain[1] and rain[3] > 0.0:
				tamer_heal_requested.emit(rain[3])
		rain[2] -= sim_delta
		if rain[2] <= 0.0:
			_rains.remove_at(k)
		else:
			k += 1


## Dove vanno le trappole di un lancio della tecnica technique mirata sul
## cerchio di centro a, dal mostro in origin: una nel centro, oppure
## trap_count in cerchio a trap_spread dal centro, la prima dalla parte
## opposta al mostro (Puffball). Statica: la usa anche la scena di prova.
static func trap_spots(technique: TechniqueData, origin: Vector2, a: Vector2) -> PackedVector2Array:
	var spots: PackedVector2Array = PackedVector2Array()
	var count: int = maxi(technique.trap_count, 1)
	if count == 1 or technique.trap_spread <= 0.0:
		spots.append(a)
	else:
		var away: Vector2 = (a - origin).normalized() if a.distance_squared_to(origin) > 0.0001 else Vector2.RIGHT
		for k: int in count:
			spots.append(a + away.rotated(TAU * k / count) * technique.trap_spread)
	# Passo M24, Forma della trappola: ognuna diventa tre più piccole, a
	# triangolo attorno al suo punto (come i tre colpi del colpo su un punto).
	if technique.split_strikes > 1:
		var split: PackedVector2Array = PackedVector2Array()
		for spot: Vector2 in spots:
			split.append_array(technique.strike_points(origin, spot, technique.radius))
		return split
	return spots


# Dove si posa davvero una cosa che va raggiunta a piedi: il punto libero più
# vicino della mappa (senza mappa, il punto stesso).
func _free_spot(at: Vector2) -> Vector2:
	return map_shape.nearest_free(at, false) if map_shape != null else at


# Posa una trappola della tecnica technique in center (o nel punto libero più
# vicino), col colpo attack. Una tagliola: il primo nemico che ci entra resta inchiodato (fermo, e niente lo
# sposta) per il suo stordimento. Una che scoppia (burst_radius, Puffball):
# colpisce tutti quelli attorno, senza afferrare nessuno. Oltre il massimo
# della tecnica sparisce la più vecchia. scale: di quanto era cresciuta la
# mossa al lancio (colpi legati), per lo scoppio che arriva dopo.
func _place_trap(center: Vector2, radius: float, technique: TechniqueData, attack: AttackInfo, respawned: bool = false, scale: float = 1.0) -> void:
	# Prima di tutto il resto: la trappola si disegna e si toglie per il suo punto.
	center = _free_spot(center)
	if technique.burst_radius > 0.0:
		# Buca: chi casca e chi gli sta attorno restano fermi.
		attack.stun_seconds = maxf(attack.stun_seconds, technique.stun_seconds)
	else:
		attack.single_target = true
		# Flytrap: chi è preso ci resta finché la pianta non si riapre.
		attack.stun_seconds = technique.reopen_seconds if technique.holds_prey else technique.stun_seconds
		attack.pin_seconds = attack.stun_seconds
	# Passo M24, in fondo alla voce: secondi in cui resta chiusa (Flytrap),
	# quante volte ha mangiato, se è nata da un'altra (Puffball, Finale),
	# raggio e danno di quando è nata (per farla crescere), scale, e quante
	# volte è scattata.
	_traps.append([center, radius, attack, technique.duration, technique, technique.type.color, 0.0, 0, respawned, radius, attack.damage, scale, 0])
	trap_placed.emit(center, radius, technique.duration, technique.type.color)
	var mine: Array = _traps.filter(func(trap: Array) -> bool: return trap[4] == technique)
	if technique.max_active > 0 and mine.size() > technique.max_active:
		_traps.erase(mine[0])
		trap_removed.emit(mine[0][0])
	if horde == null:
		push_warning("Trappola senza orda collegata al combattimento: non scatterà.")
	traps_changed.emit(_traps.size())


# Le esche a terra attirano i nemici. Si dice all'orda solo quando cambiano.
func _update_trap_lures() -> void:
	var centers: PackedVector2Array = PackedVector2Array()
	var radii: PackedFloat32Array = PackedFloat32Array()
	# Passo M24: le esche di Honeypot attirano allo stesso modo.
	for lure: Array in _lures:
		centers.append(lure[0])
		radii.append(lure[1])
	if centers == _trap_lure_centers and radii == _trap_lure_radii:
		return
	_trap_lure_centers = centers
	_trap_lure_radii = radii
	trap_lures_changed.emit(centers, radii)


## I denti di leone sul campo.
var _meadow: PackedVector2Array = PackedVector2Array()


# Quante cose della squadra ci sono sul campo: ogni trappola, ogni zona di una
# mossa (una volta sola anche se è fatta di più pezzi; le scie degli attacchi
# base no), ogni esca, ogni muro, ogni creatura evocata.
func _count_things() -> int:
	var zones: Dictionary = {}
	for burn: Array in _burns:
		var hit: AttackInfo = burn[3]
		if hit.technique != null and hit.technique.shed_seconds > 0.0:
			# Ogni mucchio di schegge è una cosa a sé.
			zones[burn[0]] = true
		elif hit.technique != null and (hit.technique.damage_per_second > 0.0 or hit.technique.ground_state_only or hit.technique.refills_mark > 0):
			zones[[hit.source, hit.technique]] = true
	return _traps.size() + _sand_lines.size() + zones.size() + _wards.size() + _living.size() + _lures.size() + _vortices.size() + _barriers.filter(func(barrier: Barrier) -> bool: return not barrier.small).size() + _creatures + int(not _meadow.is_empty()) + int(_scraps > 0) + int(_ashes > 0) + _wile_things + _still_stones + _planted + _rooted_kids + int(not _blooms.blooms.is_empty()) + _belled + _tails + _nets + _inborn.carried_count()


## Da collegare al segnale scraps_told della squadra: i pezzi di zavorra a terra. Come il prato,
## per le mosse che contano le cose sul campo sono una cosa sola.
func on_scraps_told(count: int) -> void:
	_scraps = count


var _scraps: int = 0


## Da collegare al segnale bells_told dell'orda: una campana è una cosa sul campo se ha dentro qualcuno.
func on_bells_told(marks: Array[Array]) -> void:
	_belled = marks.filter(func(mark: Array) -> bool: return mark[3] > 0).size()


var _belled: int = 0


## Da collegare al segnale poles_told dell'orda: ogni coda a terra è una cosa sul campo. L'onda di Flotsam non la porta:
## si muove da sola, e dura poco.
func on_poles_told(_rows: Array[Array], _pairs: Array[Array], tails: Array[Array]) -> void:
	_tails = tails.size()


var _tails: int = 0


## Da collegare al segnale mouths_told dell'orda: la rete aperta della stella canestro è una cosa sul campo. L'onda di
## Flotsam non la porta: sono le sue braccia.
func on_mouths_told(_rows: Array[Array], nets: Array[Array]) -> void:
	_nets = nets.size()


var _nets: int = 0


## Da collegare al segnale gift_heal_wanted della squadra: il regalo della stella canestro cura chi ha meno vita, domatore
## compreso.
func on_gift_heal_wanted(monster: int, share: float, at: Vector2, times: float) -> void:
	var who: int = TechniqueData.ALLY_TAMER
	var lowest: float = _tamer_life
	for m: int in _monster_positions.size():
		var life: float = _life_shares.get(m, 1.0)
		if life > 0.0 and life < lowest and not ReserveSystem.is_out(_field, m):
			lowest = life
			who = m
	_inborn.healed(monster, who, share)
	if who >= 0:
		monster_mend_requested.emit(who, share)
	else:
		tamer_heal_requested.emit(share)
	gift_landed.emit(monster, at, who, times)


## Da collegare al segnale things_washed della squadra (Relitti).
func on_things_washed(at: Vector2, radius: float, distance: float, outward: bool) -> void:
	_mixed.wash(at, radius, distance, outward)


func _tell_things() -> void:
	var count: int = _count_things()
	if count != _things_told:
		_things_told = count
		things_counted.emit(count)


## Da collegare al segnale summons_changed delle creature evocate.
func on_summons_changed(count: int) -> void:
	_creatures = count


## Da collegare al segnale summons_moved delle creature evocate (Strofina tutto).
func on_summons_moved(positions: PackedVector2Array, groups: PackedInt64Array) -> void:
	_inborn.saw_creatures(positions, groups)


# Bramble Patch: una mossa dello stesso elemento fa durare di più i rovi che
# ci sono (un'altra Bramble Patch no).
func _lengthen(technique: TechniqueData) -> void:
	for burn: Array in _burns:
		var field: TechniqueData = (burn[3] as AttackInfo).technique
		if field == null or field.longer_with_element <= 0.0 or field.source_file() == technique.source_file() or field.type != technique.type:
			continue
		if burn.size() == 12:
			burn.append(0.0)
		var more: float = minf(field.longer_with_element, field.longer_max - (burn[12] as float))
		if more <= 0.0:
			continue
		burn[12] += more
		burn[4] += more
		burn[9] += more


# Fairy Ring: ogni mostro ne tiene una sola.
func _end_older(technique: TechniqueData, monster: int) -> void:
	for k: int in range(_burns.size() - 1, -1, -1):
		var hit: AttackInfo = _burns[k][3]
		if hit.source == monster and hit.technique != null and hit.technique.source_file() == technique.source_file():
			ground_area_ended.emit(_burns[k][0])
			_burns.remove_at(k)
	for k: int in range(_living.size() - 1, -1, -1):
		var hit: AttackInfo = _living[k].attack
		if hit.source == monster and hit.technique != null and hit.technique.source_file() == technique.source_file():
			ground_area_ended.emit(_living[k].a)
			_living.remove_at(k)


# La trappola trap morde victim. In respawns va quella che ne nasce.
func _fire_trap(trap: Array, victim: Vector2, respawns: Array) -> void:
	var attack: AttackInfo = trap[2]
	var technique: TechniqueData = trap[4]
	if technique.burst_radius > 0.0:
		# Puffball: il fungo scoppia in una nube attorno a sé.
		var burst: float = technique.burst_radius * trap[11]
		area_damage_requested.emit(TechniqueData.Shape.CIRCLE, trap[0], trap[0], burst, attack)
		hit_area_shown.emit(TechniqueData.Shape.CIRCLE, trap[0], trap[0], burst, trap[5], technique.vfx, technique.vfx_sheet)
		# Passo M24, Finale di Puffball: ne nasce uno accanto, una volta.
		if technique.trap_respawn and not trap[8]:
			var away: Vector2 = (trap[0] as Vector2) - victim
			away = away.normalized() if away.length_squared() > 0.0001 else Vector2.RIGHT
			respawns.append([(trap[0] as Vector2) + away * burst, trap])
	elif technique.trap_catches_all:
		# Passo M24, Scambio della trappola: prende tutti quelli dentro.
		attack.single_target = false
		area_damage_requested.emit(TechniqueData.Shape.CIRCLE, trap[0], trap[0], trap[1], attack)
		hit_area_shown.emit(TechniqueData.Shape.CIRCLE, trap[0], trap[0], trap[1], trap[5], TechniqueData.Vfx.SPIKES, technique.vfx_sheet)
	else:
		area_damage_requested.emit(TechniqueData.Shape.CIRCLE, victim, victim, TRAP_GRAB_RADIUS, attack)
		hit_area_shown.emit(TechniqueData.Shape.CIRCLE, victim, victim, trap[1], trap[5], TechniqueData.Vfx.SPIKES, technique.vfx_sheet)


# Una trappola dura un certo tempo di gioco. Se un nemico entra nel suo raggio
# scatta su di lui (un nemico solo) e sparisce. Tagliola ampia: afferra tutti
# quelli attorno.
func _update_traps(sim_delta: float) -> void:
	var before: int = _traps.size()
	# Passo M24: i funghi che nascono da quelli scoppiati (Puffball, Finale),
	# posati dopo il giro: [centro, trappola da cui nascono].
	var respawns: Array = []
	var k: int = 0
	while k < _traps.size():
		var trap: Array = _traps[k]
		trap[3] -= sim_delta
		if trap[3] <= 0.0 and _inborn.keeps(trap, trap[0], (trap[4] as TechniqueData).duration):
			trap[3] += (trap[4] as TechniqueData).duration
			trap_placed.emit(trap[0], trap[1], trap[3], trap[5])
		# Passo M24: Flytrap chiusa su chi ha preso; si riapre dopo un po'.
		if trap[6] > 0.0:
			trap[6] -= sim_delta
			if trap[3] <= 0.0:
				_traps.remove_at(k)
				trap_removed.emit(trap[0])
			else:
				k += 1
			continue
		var victim: Vector2 = horde.nearest_enemy_position(trap[0], trap[1]) if horde != null else Horde.NO_ENEMY
		if victim.is_finite():
			var technique: TechniqueData = trap[4]
			_fire_trap(trap, victim, respawns)
			# Passo M24: Flytrap non sparisce, si chiude e poi si riapre.
			trap[12] += 1
			if technique.reopen_seconds > 0.0 and trap[3] > 0.0 and (technique.trap_springs == 0 or trap[12] < technique.trap_springs):
				trap[6] = technique.reopen_seconds
				_grow_trap(trap)
				trap_sprung.emit(victim)
				k += 1
				continue
			_traps.remove_at(k)
			trap_removed.emit(trap[0])
			trap_sprung.emit(victim)
		elif trap[3] <= 0.0:
			_traps.remove_at(k)
			trap_removed.emit(trap[0])
		else:
			k += 1
	for respawn: Array in respawns:
		var from: Array = respawn[1]
		_place_trap(respawn[0], from[1], from[4], from[2], true, from[11])
	if _traps.size() != before or not respawns.is_empty():
		traps_changed.emit(_traps.size())



# --- I rovi che crescono (lumaca, passo M16) ----------------------------------

## Un rovo che cresce: un'area di _burns (che punge a scatti come le altre)
## più quello che serve per farla crescere.
class Bramble:
	var id: int = 0
	## La voce in _burns: la misura (2) e il danno del colpo di uno scatto (3,
	## sempre lo stesso colpo) cambiano col gradino.
	var burn: Array = []
	var source: int = AttackInfo.SOURCE_NONE
	var group: int = 0
	var data: MonsterData
	## Il danno di una puntura e la misura di quando è nato (gradino 0).
	var base_damage: float = 0.0
	var base_size: float = 0.0
	var level: int = -1
	## Secondi di crescita (parte da più di 0 se nasce già cresciuto).
	var age: float = 0.0
	## Passo M24: il mostro che segue (-1 = resta dov'è nato), dov'era lui
	## quando il rovo è nato, e dov'era il rovo.
	var follow: int = -1
	var anchor: Vector2 = Vector2.ZERO
	var start_a: Vector2 = Vector2.ZERO
	var start_b: Vector2 = Vector2.ZERO


# Se i rovi del mostro monster crescono (MonsterData.bramble_grow_seconds).
func _grows(monster: int) -> bool:
	var data: MonsterData = _monster_data[monster] if monster >= 0 and monster < _monster_data.size() else null
	return data != null and data.bramble_grow_seconds > 0.0 and data.bramble_growth_steps > 0


func _new_group() -> int:
	_next_group += 1
	return _next_group


# Un rovo nuovo del mostro source: un'area a terra (forma, misure, colpo di
# una puntura, secondi a terra, secondi fra due punture) che parte cresciuta
# di start_growth (0-1) e sale di gradino col tempo. vfx e sheet: come si
# vede se nessuno disegna i rovi che crescono (le scene senza BrambleView).
func _add_bramble(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo, seconds: float, tick: float, source: int, group: int, start_growth: float, vfx: TechniqueData.Vfx, sheet: VfxSheet = null) -> Bramble:
	attack.thorns = true
	var bramble: Bramble = Bramble.new()
	_next_bramble += 1
	bramble.id = _next_bramble
	bramble.source = source
	bramble.group = group
	bramble.data = _monster_data[source]
	bramble.base_damage = attack.damage
	bramble.base_size = size
	bramble.age = clampf(start_growth, 0.0, 1.0) * bramble.data.bramble_grow_seconds
	bramble.burn = [a, b, size, attack, seconds, 0.0, attack.attack_type, shape, tick, seconds, vfx, sheet]  # Passo M33b: durata piena e aspetto
	_burns.append(bramble.burn)
	_brambles.append(bramble)
	if bramble_grown.get_connections().is_empty():
		# Nessuno li disegna mentre crescono: si vedono come prima, fissi.
		ground_area_started.emit(shape, a, b, size, seconds, _color_of(bramble.burn), vfx, sheet)
	_set_bramble_level(bramble, _bramble_level(bramble))
	return bramble


# Il gradino a cui è arrivato il rovo (0 = appena nato, steps = al massimo).
func _bramble_level(bramble: Bramble) -> int:
	var steps: int = bramble.data.bramble_growth_steps
	var step_seconds: float = bramble.data.bramble_grow_seconds / steps
	return mini(floori(bramble.age / step_seconds + 0.0001), steps)


# Porta il rovo al gradino level: punture e misura crescono in proporzione.
# Al massimo conta per il suo gruppo (e fa sbocciare un fiore).
func _set_bramble_level(bramble: Bramble, level: int) -> void:
	if level == bramble.level:
		return
	bramble.level = level
	var data: MonsterData = bramble.data
	var share: float = float(level) / data.bramble_growth_steps
	var damage: float = lerpf(1.0, data.bramble_max_damage_multiplier, share)
	var burn: Array = bramble.burn
	(burn[3] as AttackInfo).damage = bramble.base_damage * damage
	burn[2] = bramble.base_size * lerpf(1.0, data.bramble_max_size_multiplier, share)
	bramble_grown.emit(bramble.id, burn[7], burn[0], burn[1], burn[2], level, data.bramble_growth_steps, burn[4], _color_of(burn))
	if level == data.bramble_growth_steps:
		_bramble_maxed(bramble)


# Un rovo è al massimo: la prima volta per il suo gruppo conta (brambles_maxed). Se era il tratto di scia in
# corso, la scia che viene dopo è un gruppo nuovo.
func _bramble_maxed(bramble: Bramble) -> void:
	if _maxed_groups.has(bramble.group):
		return
	_maxed_groups[bramble.group] = true
	if _trail_groups.get(bramble.source, -1) == bramble.group:
		_trail_groups[bramble.source] = _new_group()
	brambles_maxed.emit(bramble.source)


# I rovi crescono col tempo di gioco; quelli scaduti (già tolti da _burns) spariscono.
func _update_brambles(sim_delta: float) -> void:
	var k: int = 0
	while k < _brambles.size():
		var bramble: Bramble = _brambles[k]
		if (bramble.burn[4] as float) <= 0.0:
			_brambles.remove_at(k)
			bramble_removed.emit(bramble.id, false)
			continue
		bramble.age += sim_delta
		_set_bramble_level(bramble, _bramble_level(bramble))
		# Passo M24: il rovo che segue la lumaca (Forma dell'area che resta).
		if bramble.follow >= 0:
			_move_bramble(bramble)
		k += 1


# Unfurl: toglie tutti i rovi del mostro monster che toccano il cerchio di
# centro center e raggio reach. Risponde quanto erano cresciuti in media
# (0-1; 0 se non ce n'erano).
func _strip_brambles(monster: int, center: Vector2, reach: float) -> float:
	var count: int = 0
	var grown: float = 0.0
	var k: int = 0
	while k < _brambles.size():
		var bramble: Bramble = _brambles[k]
		if bramble.source != monster or not _bramble_touches(bramble, center, center, reach):
			k += 1
			continue
		count += 1
		grown += float(bramble.level) / bramble.data.bramble_growth_steps
		_brambles.remove_at(k)
		for j: int in _burns.size():
			if is_same(_burns[j], bramble.burn):
				_burns.remove_at(j)
				break
		bramble_removed.emit(bramble.id, true)
	var average: float = grown / count if count > 0 else 0.0
	brambles_stripped.emit(monster, count, average)
	return average


# Frond Fan: i rovi del mostro monster che toccano la strada di una foglia
# (da start a end, larga reach per parte) vanno subito al massimo.
func _grow_brambles_on(monster: int, start: Vector2, end: Vector2, reach: float) -> void:
	for bramble: Bramble in _brambles.duplicate():
		if bramble.source != monster or not _bramble_touches(bramble, start, end, reach):
			continue
		bramble.age = maxf(bramble.age, bramble.data.bramble_grow_seconds)
		_set_bramble_level(bramble, _bramble_level(bramble))


# Se il rovo tocca il tratto da p a q allargato di reach (p == q: un cerchio).
func _bramble_touches(bramble: Bramble, p: Vector2, q: Vector2, reach: float) -> bool:
	var burn: Array = bramble.burn
	var a: Vector2 = burn[0]
	var b: Vector2 = burn[1]
	var size: float = burn[2]
	if burn[7] == TechniqueData.Shape.LINE:
		var closest: PackedVector2Array = Geometry2D.get_closest_points_between_segments(a, b, p, q)
		return closest[0].distance_to(closest[1]) <= reach + size * 0.5
	return Geometry2D.get_closest_point_to_segment(a, p, q).distance_to(a) <= reach + size


## Un cerchio attorno al domatore, che lo segue (Gatekeeper, Khamsin; Last Laugh, che punge: stings).
## Eye of the Storm: fin dove il mezzo non ferisce chi ha il corpo che ci arriva.
const BIG_IN_RING: float = 0.5


class Ward:
	var stings: TechniqueData
	var attack: AttackInfo
	var radius: float = 0.0
	var left: float = 0.0
	var tick: float = 0.0
	## Eye of the Storm: la mossa che fa girare chi è nell'anello.
	var whirl: TechniqueData
	var hole: float = 0.0


# --- Passo M20: Fuoco e morso (Forma, Finale e Scia) -------------------------

# Un'area che resta e cambia mentre dura: cresce (area_growth: il raggio di
# un cerchio, la lunghezza di una linea), segue il mostro che l'ha creata
# (follows_caster), lascia le braci quando si spegne (embers).
class LivingArea:
	var shape: TechniqueData.Shape = TechniqueData.Shape.CIRCLE
	## Com'era quando è nata, e com'è adesso.
	var start_a: Vector2 = Vector2.ZERO
	var start_b: Vector2 = Vector2.ZERO
	var start_size: float = 0.0
	var a: Vector2 = Vector2.ZERO
	var b: Vector2 = Vector2.ZERO
	var size: float = 0.0
	## Il colpo di ogni scatto (sempre lo stesso).
	var attack: AttackInfo
	var total: float = 0.0
	var left: float = 0.0
	var tick: float = 0.0
	var growth: float = 0.0
	## Il mostro da seguire (-1 = resta dov'è nata) e dov'era quando è nata.
	var monster: int = -1
	## Passo M21: segue il domatore invece del mostro (anchor = dov'era lui).
	var follows_tamer: bool = false
	var anchor: Vector2 = Vector2.ZERO
	var element: TypeData
	var vfx: TechniqueData.Vfx = TechniqueData.Vfx.AUTO
	var sheet: VfxSheet
	## Fin dove si è già fatta vedere (cerchio: raggio; linea: lunghezza), e
	## fra quanto rifarla vedere (se segue il mostro).
	var shown: float = 0.0
	var show_left: float = 0.0
	var embers: int = 0
	var ember_size: float = 0.0
	var ember_seconds: float = 0.0
	## Passo M22: il colpo di quando si richiude (Sinkhole; null = niente).
	var close_attack: AttackInfo
	## Downpour: la nuvola sta sopra un nemico (dov'era all'ultimo fotogramma).
	var hunts: bool = false
	var prey: Vector2 = Horde.NO_ENEMY
	## Passo N7. Wildfire: quanti ne sono caduti dentro, quanto cresce per
	## ognuno e fino a quanto. growth_now: la crescita di adesso, che la
	## insegue piano.
	var caught: int = 0
	var catch_growth: float = 0.0
	var catch_max: float = 0.0
	var growth_now: float = 0.0
	## Lava Flow: a che velocità scorre (0 = no), fin dove è arrivata, fin dove
	## aveva colpito, il colpo di chi raggiunge adesso (che fa reagire) e
	## quanto è larga la pozza in fondo.
	var flow: float = 0.0
	var reach: float = 0.0
	var struck: float = 0.0
	var front: AttackInfo
	var pool: float = 0.0
	## Passo M24: le vesce che lascia quando sparisce (Fairy Ring): quante, la
	## mossa (raggio in cui scattano, nube, durata) e il colpo della nube.
	var finale_traps: int = 0
	var trap_technique: TechniqueData
	var trap_attack: AttackInfo
	## Di quanto era cresciuta la mossa al lancio (colpi legati).
	var trap_scale: float = 1.0
	## Custode: è ricominciata da capo, già cresciuta.
	var kept: bool = false


# Una copia del colpo di lancio per un altro pezzo dello stesso lancio (le
# Forme: tre colpi a triangolo, tre linee a ventaglio): prende nemici diversi,
# quindi fa ancora reagire e crescere la bruciatura come il primo.
static func _piece(attack: AttackInfo) -> AttackInfo:
	var copy: AttackInfo = attack.with_damage(attack.damage)
	copy.can_react = attack.can_react
	copy.burn_grows = attack.burn_grows
	copy.burn_growth_steps = attack.burn_growth_steps
	copy.focus_back = attack.focus_back
	copy.fallen_feed = attack.fallen_feed
	copy.reap = attack.reap
	copy.twist = attack.twist
	copy.eats_burn = attack.eats_burn
	copy.drinks_burn = attack.drinks_burn
	copy.eats_state = attack.eats_state
	copy.burn_head_start = attack.burn_head_start
	copy.pierce_growth = attack.pierce_growth
	copy.pierce_growth_max = attack.pierce_growth_max
	copy.counts_struck = attack.counts_struck
	return copy


# Il colpo di una mossa che colpisce le sue aree (DAMAGE): una, o quelle della
# sua Forma (tre colpi a triangolo attorno al punto mirato, tre linee a
# ventaglio). Il primo pezzo porta il colpo di lancio, gli altri una copia
# (_piece). Con la miccia (Powder Keg) ogni colpo arriva dopo fuse_seconds,
# come l'atterraggio di un balzo; col Finale del fuoco a terra (Powder Keg,
# Flame Lance) dove finisce ogni pezzo resta un cerchio che brucia.
func _strike_pieces(technique: TechniqueData, shape: TechniqueData.Shape, origin: Vector2, a: Vector2, b: Vector2, size: float, attack: AttackInfo, damage_scale: float) -> void:
	var pieces: PackedVector2Array = PackedVector2Array()
	if shape == TechniqueData.Shape.LINE:
		pieces = technique.line_pieces(a, b, size)
	elif shape == TechniqueData.Shape.CIRCLE and technique.shape == TechniqueData.Shape.CIRCLE:
		for point: Vector2 in technique.strike_points(origin, a, size):
			pieces.append(point)
			pieces.append(point)
	else:
		pieces = PackedVector2Array([a, b])
	for k: int in range(0, pieces.size(), 2):
		var hit: AttackInfo = attack if k == 0 else _piece(attack)
		var fire: Array = _finale_fire(technique, shape, pieces[k + 1], size, attack, damage_scale)
		# Passo M22: Boulder Toss col suo Finale rimbalza più avanti.
		_bounce(technique, shape, origin, a, pieces[k], size, hit)
		if technique.fuse_seconds > 0.0 and shape == TechniqueData.Shape.CIRCLE:
			var fuse: Array = [technique.fuse_seconds, pieces[k], size, hit, fire, technique.type.color, _landing_vfx(technique)]
			_leaps.append(fuse)
			if technique.sparks_early:
				_kegs.append(fuse)
			continue
		area_damage_requested.emit(shape, pieces[k], pieces[k + 1], size, hit)
		if not fire.is_empty():
			_add_burn(fire, TechniqueData.Vfx.AUTO)


# Il fuoco a terra del Finale (TechniqueData.finale_fire) dove finisce un colpo
# (end: il centro del cerchio, o il fondo della linea): la voce per _burns, o
# vuota se la mossa non ce l'ha. Il raggio è finale_fire volte quello del
# colpo (per una linea: la sua larghezza; per un cono: il raggio della mossa).
func _finale_fire(technique: TechniqueData, shape: TechniqueData.Shape, end: Vector2, size: float, attack: AttackInfo, damage_scale: float) -> Array:
	if technique.finale_fire <= 0.0 or technique.duration <= 0.0 or technique.damage_per_second <= 0.0:
		return []
	var radius: float = size * technique.finale_fire
	if shape == TechniqueData.Shape.CONE:
		radius = technique.radius * technique.finale_fire
	var ground: AttackInfo = attack.with_damage(technique.damage_per_second * BURN_TICK * damage_scale)
	return [end, end, radius, ground, technique.duration, 0.0, technique.type, TechniqueData.Shape.CIRCLE, BURN_TICK]


# Whiplash col suo Finale: chi è sulla punta (l'ultimo tratto della linea, da
# a verso b) viene tirato verso il mostro di tip_pull unità. Un colpo senza
# danno né segno che tira verso l'inizio della punta, lungo la linea.
func _pull_tip(technique: TechniqueData, a: Vector2, b: Vector2, width: float, monster: int) -> void:
	var tip: Vector2 = a.lerp(b, 1.0 - clampf(technique.tip_fraction, 0.0, 1.0))
	var pull: AttackInfo = AttackInfo.new(0.0, technique.type, false)
	pull.leaves_mark = false
	pull.can_react = false
	pull.knockback = technique.tip_pull
	pull.knockback_inward = true
	pull.source = monster
	area_damage_requested.emit(TechniqueData.Shape.LINE, tip, b, width, pull)


# I soffi di Hot Breath (Scambio): a ogni intervallo un altro colpo, dal mostro
# dov'è adesso, nella stessa direzione e con la stessa forma del lancio (un
# cono, o il cerchio attorno a lui se ha anche la Forma). Solo il primo (il
# colpo di lancio) fa reagire.
func _update_breaths(sim_delta: float) -> void:
	var k: int = 0
	while k < _breaths.size():
		var breath: Array = _breaths[k]
		breath[4] -= sim_delta
		while breath[4] <= 0.0 and breath[2] < breath[1]:
			breath[4] += breath[3]
			_blow(breath)
			breath[2] += 1
		if breath[2] >= breath[1]:
			_breaths.remove_at(k)
		else:
			k += 1


# Un soffio di Hot Breath dopo il primo.
func _blow(breath: Array) -> void:
	var monster: int = breath[6]
	var from: Vector2 = _monster_positions[monster] if monster >= 0 and monster < _monster_positions.size() else breath[7]
	var shape: TechniqueData.Shape = breath[5]
	var b: Vector2 = from
	if shape != TechniqueData.Shape.CIRCLE:
		b = from + (breath[8] as Vector2) * (breath[9] as float)
	var launch: AttackInfo = breath[0]
	area_damage_requested.emit(shape, from, b, breath[10], launch.with_damage(launch.damage))
	hit_area_shown.emit(shape, from, b, breath[10], breath[11], breath[12], breath[13])


# Blaze Trail col suo Finale: quando lo scatto arriva, la scia si accende.
func _update_flashes(sim_delta: float) -> void:
	var k: int = 0
	while k < _flashes.size():
		var flash: Array = _flashes[k]
		flash[0] -= sim_delta
		if flash[0] > 0.0:
			k += 1
			continue
		_flashes.remove_at(k)
		area_damage_requested.emit(TechniqueData.Shape.LINE, flash[1], flash[2], flash[3], flash[4])
		hit_area_shown.emit(TechniqueData.Shape.LINE, flash[1], flash[2], flash[3], flash[5], TechniqueData.Vfx.BEAM, null)


# Un'area che resta e cambia mentre dura (LivingArea), del mostro monster
# lanciata da origin. Risponde l'area (null se non dura niente).
func _add_living(technique: TechniqueData, shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, ground: AttackInfo, seconds: float, monster: int, origin: Vector2) -> LivingArea:
	if seconds <= 0.0:
		return null
	var area: LivingArea = LivingArea.new()
	area.shape = shape
	area.start_a = a
	area.start_b = b
	area.start_size = size
	area.a = a
	area.b = b
	area.size = size
	area.attack = ground
	area.total = seconds
	area.left = seconds
	area.growth = technique.area_growth
	area.catch_growth = technique.catch_growth
	area.catch_max = technique.catch_growth_max
	area.element = technique.type
	area.vfx = technique.vfx
	area.sheet = technique.vfx_sheet
	area.embers = technique.embers
	area.ember_size = technique.ember_size
	area.ember_seconds = technique.ember_seconds
	if technique.follows_caster:
		area.monster = monster
		area.anchor = _monster_positions[monster] if monster >= 0 and monster < _monster_positions.size() else origin
	# Passo M21: la pioggia che segue il domatore, disegnata come la pioggia
	# (la nebbia d'acqua), non come un fuoco.
	if technique.follows_tamer:
		area.follows_tamer = true
		area.anchor = _tamer_pos
		if technique.effect == TechniqueData.Effect.RAIN:
			area.vfx = TechniqueData.Vfx.CRACKS
			area.sheet = null
	area.shown = _living_extent(area)
	_living.append(area)
	var color: Color = area.element.color if area.element != null else Color.WHITE
	if area.monster >= 0 or area.follows_tamer or area.catch_growth > 0.0 or technique.follows_enemy:
		area.show_left = FOLLOW_SHOW_SECONDS
		ground_area_started.emit(shape, a, b, size, minf(FOLLOW_SHOW_SECONDS * (CATCH_SHOW_OVERLAP if area.catch_growth > 0.0 else FOLLOW_SHOW_OVERLAP), seconds), color, area.vfx, area.sheet)
	else:
		ground_area_started.emit(shape, a, b, size, seconds, color, area.vfx, area.sheet)
	return area


# Lava Flow: comincia una colata da a a b, larga width. hit è il colpo di chi
# raggiunge (fa reagire); chi ci resta sopra prende gli scatti normali.
func _start_flow(technique: TechniqueData, a: Vector2, b: Vector2, width: float, hit: AttackInfo, seconds: float) -> void:
	if seconds <= 0.0 or a.is_equal_approx(b):
		return
	var area: LivingArea = LivingArea.new()
	area.shape = TechniqueData.Shape.LINE
	area.start_a = a
	area.start_b = b
	area.a = a
	area.b = a
	area.start_size = width
	area.size = width
	area.attack = hit.with_damage(hit.damage)
	area.front = hit
	area.total = seconds
	area.left = seconds
	area.flow = technique.flow_speed
	area.pool = technique.flow_pool
	area.element = technique.type
	area.vfx = technique.vfx
	area.sheet = technique.vfx_sheet
	area.embers = technique.embers
	area.ember_size = technique.ember_size
	area.ember_seconds = technique.ember_seconds
	_living.append(area)
	_flow_on(area, BURN_TICK)


# La colata avanza di sim_delta secondi: scotta chi ha sotto e, davanti, chi
# raggiunge adesso. In fondo si raccoglie nella pozza, se ce l'ha.
func _flow_on(area: LivingArea, sim_delta: float) -> void:
	var full: float = area.start_a.distance_to(area.start_b)
	var direction: Vector2 = (area.start_b - area.start_a) / full
	var arrived: bool = area.reach >= full
	area.reach = minf(area.reach + area.flow * sim_delta, full)
	area.b = area.start_a + direction * area.reach
	area.tick += sim_delta
	while area.tick >= BURN_TICK:
		area.tick -= BURN_TICK
		area.attack.tick_seconds = BURN_TICK
		# Il pezzo vecchio si ferma un po' prima, se no chi sta a cavallo
		# prenderebbe due scatti insieme.
		var old: float = area.struck if area.struck >= full else area.struck - FLOW_SEAM
		if old > 0.0:
			area_damage_requested.emit(area.shape, area.a, area.a + direction * old, area.size, area.attack)
		if area.struck < full:
			# Sempre un pezzo intero, non fin dove è arrivata in questo fotogramma:
			# così prende gli stessi nemici a qualunque fps, e la mira può dirli.
			var front: float = minf(area.struck + area.flow * BURN_TICK, full)
			area_damage_requested.emit(area.shape, area.a + direction * area.struck, area.a + direction * front, area.size, _piece(area.front))
			area.struck = front
	var color: Color = area.element.color if area.element != null else Color.WHITE
	if area.reach - area.shown >= FLOW_SHOW_STEP or (area.reach >= full and area.shown < full):
		ground_area_started.emit(area.shape, area.a + direction * area.shown, area.b, area.size, maxf(area.left, 0.0), color, area.vfx, area.sheet)
		area.shown = area.reach
	if area.pool > 0.0 and not arrived and area.reach >= full and area.left > 0.0:
		_add_burn([area.b, area.b, area.size * area.pool, area.attack, area.left, 0.0, area.element, TechniqueData.Shape.CIRCLE, BURN_TICK], TechniqueData.Vfx.AUTO)


# Wildfire: chi cade dentro il cerchio lo fa crescere.
func _feed_living(positions: PackedVector2Array) -> void:
	for area: LivingArea in _living:
		if area.catch_growth <= 0.0:
			continue
		for point: Vector2 in positions:
			if _covers(area.shape, area.a, area.b, area.size, point):
				area.caught += 1


# Powder Keg con la sua alterazione: un'altra mossa del suo elemento che tocca
# la carica la fa scoppiare al prossimo fotogramma. La carica stessa no.
func _spark_kegs(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo) -> void:
	var k: int = 0
	while k < _kegs.size():
		var keg: Array = _kegs[k]
		var charge: AttackInfo = keg[3]
		if keg[0] <= 0.0:
			_kegs.remove_at(k)
			continue
		if attack.technique != null and attack.technique != charge.technique and attack.attack_type == charge.attack_type and _covers(shape, a, b, size, keg[1]):
			keg[0] = 0.0
		k += 1


# Se il punto è dentro l'area (stesse misure di area_damage_requested), con un
# margine piccolo.
static func _covers(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, point: Vector2) -> bool:
	if shape == TechniqueData.Shape.CONE:
		var way: Vector2 = point - a
		return way.length() <= a.distance_to(b) + COVER_MARGIN and (way.length() <= COVER_MARGIN or absf((b - a).angle_to(way)) <= deg_to_rad(size) * 0.5)
	return _touches(PackedVector2Array([point]), COVER_MARGIN, shape, a, b, size)


# Quanto è grande adesso un'area (cerchio: raggio; linea: lunghezza).
static func _living_extent(area: LivingArea) -> float:
	return area.a.distance_to(area.b) if area.shape == TechniqueData.Shape.LINE else area.size


# Le aree che cambiano: crescono col tempo che passa, seguono il loro mostro,
# colpiscono a scatti come le altre aree a terra; spente, lasciano le braci.
func _update_living(sim_delta: float) -> void:
	var k: int = 0
	while k < _living.size():
		var area: LivingArea = _living[k]
		area.left -= sim_delta
		if area.left <= 0.0 and area.flow <= 0.0 and _inborn.keeps(area, area.a.lerp(area.b, 0.5), area.total):
			area.left += area.total
			area.kept = true
			area.shown = 0.0
		if area.hunts:
			_hunt_with(area, sim_delta)
		if area.flow > 0.0:
			_flow_on(area, sim_delta)
			if area.left <= 0.0:
				_living.remove_at(k)
				_drop_embers(area)
			else:
				k += 1
			continue
		var grown: float = 1.0 + area.growth * (1.0 if area.kept else clampf(1.0 - area.left / area.total, 0.0, 1.0))
		if area.catch_growth > 0.0:
			area.growth_now = move_toward(area.growth_now, minf(area.caught * area.catch_growth, area.catch_max), CATCH_GROW_SPEED * sim_delta)
			grown += area.growth_now
		var shift: Vector2 = Vector2.ZERO
		if area.follows_tamer:
			shift = _tamer_pos - area.anchor
		elif area.monster >= 0 and area.monster < _monster_positions.size():
			shift = _monster_positions[area.monster] - area.anchor
		area.a = area.start_a + shift
		if area.shape == TechniqueData.Shape.LINE:
			area.b = area.a + (area.start_b - area.start_a) * grown
			area.size = area.start_size
		else:
			area.b = area.start_b + shift
			area.size = area.start_size * grown
		area.tick += sim_delta
		while area.tick >= BURN_TICK:
			area.tick -= BURN_TICK
			area.attack.tick_seconds = BURN_TICK
			area_damage_requested.emit(area.shape, area.a, area.b, area.size, area.attack)
		if area.left <= 0.0:
			_living.remove_at(k)
			_drop_embers(area)
			_close_area(area)
			_drop_finale_traps(area)
			continue
		_show_living(area, sim_delta)
		k += 1


# Downpour: la nuvola va sopra il suo nemico; se è caduto, sopra il più vicino.
# Chi è lo si ritrova da dov'era un attimo fa.
func _hunt_with(area: LivingArea, sim_delta: float) -> void:
	var last: Vector2 = area.prey if area.prey != Horde.NO_ENEMY else area.start_a
	area.prey = horde.nearest_enemy_position(last, area.start_size * CLOUD_REACH)
	if area.prey != Horde.NO_ENEMY:
		area.start_a = area.start_a.move_toward(area.prey, CLOUD_SPEED * sim_delta)
		area.start_b = area.start_a


# Come si vede un'area che cambia: se segue il mostro, rifatta vedere dov'è
# ogni FOLLOW_SHOW_SECONDS; se cresce, il pezzo nuovo (la linea dal fondo di
# prima) o il cerchio nuovo, ogni volta che è cresciuta di GROW_SHOW_STEP.
func _show_living(area: LivingArea, sim_delta: float) -> void:
	var color: Color = area.element.color if area.element != null else Color.WHITE
	# Anche Wildfire: se ogni crescita aggiungesse il suo fuoco sopra gli altri, alla
	# fine sarebbe un muro di fiamme.
	if area.monster >= 0 or area.follows_tamer or area.hunts or area.catch_growth > 0.0:
		area.show_left -= sim_delta
		if area.show_left <= 0.0:
			area.show_left += FOLLOW_SHOW_SECONDS
			area.shown = _living_extent(area)
			ground_area_started.emit(area.shape, area.a, area.b, area.size, minf(FOLLOW_SHOW_SECONDS * (CATCH_SHOW_OVERLAP if area.catch_growth > 0.0 else FOLLOW_SHOW_OVERLAP), area.left), color, area.vfx, area.sheet)
		return
	var extent: float = _living_extent(area)
	var start: float = area.start_a.distance_to(area.start_b) if area.shape == TechniqueData.Shape.LINE else area.start_size
	if extent - area.shown < start * GROW_SHOW_STEP:
		return
	if area.shape == TechniqueData.Shape.LINE:
		var direction: Vector2 = (area.b - area.a) / extent
		ground_area_started.emit(area.shape, area.a + direction * area.shown, area.b, area.size, area.left, color, area.vfx, area.sheet)
	else:
		ground_area_started.emit(area.shape, area.a, area.b, area.size, area.left, color, area.vfx, area.sheet)
	area.shown = extent


# Wildfire col suo Finale: quando l'area si spegne lascia le braci, cerchi
# piccoli (ember_size volte la sua misura) sparsi dentro, su una spirale come i
# cristalli (lungo una linea: in fila), che bruciano ancora.
func _drop_embers(area: LivingArea) -> void:
	if area.embers <= 0 or area.ember_seconds <= 0.0:
		return
	var radius: float = area.size * area.ember_size
	for k: int in area.embers:
		var point: Vector2 = area.a + Vector2.from_angle(GOLDEN_ANGLE * k) * area.size * EMBER_SPREAD * sqrt((k + 0.5) / area.embers)
		if area.shape == TechniqueData.Shape.LINE:
			point = area.a.lerp(area.b, (k + 0.5) / area.embers)
		_add_burn([point, point, radius, area.attack.with_damage(area.attack.damage), area.ember_seconds, 0.0, area.element, TechniqueData.Shape.CIRCLE, BURN_TICK], TechniqueData.Vfx.AUTO)


# --- Passo M21: Acqua e occhi ---------------------------------------------------

# La pozza di Hot Spring: sta dove era il domatore al lancio (o gli resta
# sotto, con la sua Forma); cura a scatti lui e i mostri che ci stanno dentro.
# Ai nemici non fa niente.
class Spring:
	var center: Vector2 = Vector2.ZERO
	var radius: float = 0.0
	var left: float = 0.0
	## La quota degli HP massimi restituita a ogni scatto di cura.
	var heal: float = 0.0
	var heal_tick: float = 0.0
	## Chi l'ha fatta, quanto dura intera e il suo disegno.
	var source: int = AttackInfo.SOURCE_NONE
	var seconds: float = 0.0
	var sheet: VfxSheet
	var follows_tamer: bool = false
	## Il Finale della protezione: lo stato ai vicini quando finisce (null = no).
	var finale: AttackInfo
	var finale_radius: float = 0.0
	var color: Color = Color.WHITE


## Da collegare al segnale shield_broken del domatore: lo scudo che para pochi
## colpi (Scambio di Bubble Guard) è scoppiato prima del tempo.
func on_shield_broken() -> void:
	if _guard != null:
		var broken: TamerGuard = _guard
		_guard.left = 0.0
		_end_guards()
		_push_off(broken.push, _tamer_pos, broken.push_radius)


## Per quanti secondi di gioco regge ancora lo scudo che conta (0 = nessuno), per le prove.
func guard_left() -> float:
	return _guard.left if _guard != null else 0.0


## Backlash: quello che uno scudo ha fermato, da restituire quando finisce.
class Payback:
	## Il colpo a scudo finito, e fin dove arriva da chi lo porta.
	var attack: AttackInfo
	var radius: float = 0.0
	var sheet: VfxSheet
	## Quanta vita (parte della massima) va fermata per il colpo intero, e quanta finora.
	var full: float = 1.0
	var held: float = 0.0


func _payback_of(technique: TechniqueData, attack: AttackInfo) -> Payback:
	if not technique.pays_back:
		return null
	var made: Payback = Payback.new()
	made.attack = attack
	made.radius = technique.payback_radius
	made.sheet = technique.payback_sheet
	made.full = maxf(technique.shield_share, 0.001)
	return made


# Lo scudo di Backlash è finito: chi è vicino a chi lo portava (who: il mostro, o
# ALLY_TAMER) prende quello che ha fermato, una volta sola.
func _give_back(payback: Payback, who: int) -> void:
	if payback == null or payback.held <= 0.0 or who >= _monster_positions.size():
		return
	var hit: AttackInfo = payback.attack.with_damage(payback.attack.damage * minf(payback.held / payback.full, 1.0))
	hit.can_react = payback.attack.can_react
	payback.held = 0.0
	var center: Vector2 = _tamer_pos if who < 0 else _monster_positions[who]
	area_damage_requested.emit(TechniqueData.Shape.CIRCLE, center, center, payback.radius, hit)
	hit_area_shown.emit(TechniqueData.Shape.CIRCLE, center, center, payback.radius, hit.attack_type.color, TechniqueData.Vfx.SHOCKWAVE, payback.sheet)


## Da collegare al segnale shield_absorbed del domatore.
func on_shield_absorbed(share: float) -> void:
	if _guard != null and _guard.answer != null:
		shield_answered.emit(_tamer_pos, _guard.answer_radius, _guard.answer, true)
	# Un colpo fermato torna una volta sola: se lo segna il primo che ha ancora posto.
	for guard: TamerGuard in _guards:
		if guard.payback != null and guard.payback.held < guard.payback.full:
			guard.payback.held += share
			return


## Da collegare al segnale monster_shield_absorbed di MonsterHealth.
func on_monster_shield_absorbed(monster: int, share: float) -> void:
	var guard: Array = _ally_guards.get(monster, [])
	if not guard.is_empty() and guard[5] != null:
		(guard[5] as Payback).held += share
	if not guard.is_empty() and guard[6] != null and monster < _monster_positions.size():
		shield_answered.emit(_monster_positions[monster], guard[7], guard[6], false)


## Da collegare al segnale fallen_fed dell'orda (Feast): cura chi sta peggio fra il mostro
## source e il domatore, o tutti e due se la mossa dice così.
func on_fallen_fed(source: int, share: float, both: bool) -> void:
	var own: float = _life_shares.get(source, 1.0)
	_inborn.healed(source, TechniqueData.ALLY_TAMER if both or own >= _tamer_life else source, share)
	if both or own >= _tamer_life:
		tamer_heal_requested.emit(share)
	if both or own < _tamer_life:
		monster_heal_requested.emit(source, share)
	ask_weak(source, TechniqueData.ALLY_TAMER if both or own >= _tamer_life else source, 1.0)


# Incastro (indebolito e Cura): una mossa che cura e basta chiede all'orda quanti
# indeboliti ha vicino chi riceve la cura. Le miste lo chiedono quando curano davvero.
func _ask_weak(technique: TechniqueData, monster: int) -> void:
	if not technique.has_skeleton(TechniqueData.Skeleton.HEAL) or technique.has_skeleton(TechniqueData.Skeleton.STRIKE):
		return
	var who: int = technique.ally if technique.helps_ally() else TechniqueData.ALLY_TAMER
	ask_weak(monster, who, technique.affinity * (_repeat_share if _repeat_share > 0.0 else 1.0))


func ask_weak(source: int, who: int, power: float) -> void:
	if who == TechniqueData.ALLY_NONE:
		return
	weak_asked.emit(source, who, _monster_positions[who] if who >= 0 and who < _monster_positions.size() else _tamer_pos, power)


## Da collegare al segnale weak_found dell'orda: gli indeboliti vicini danno un po' di vita.
func on_weak_found(source: int, who: int, count: float, power: float) -> void:
	if interlocks_config == null:
		return
	var share: float = interlocks_config.drain_share * count * power
	_inborn.healed(source, who, share)
	if who >= 0:
		monster_heal_requested.emit(who, share)
	else:
		tamer_heal_requested.emit(share)


## Da collegare al segnale hp_changed del domatore.
func on_tamer_hp_changed(hp: int, max_hp: int) -> void:
	_tamer_life = float(hp) / maxf(max_hp, 1.0)


## Da collegare al segnale life_changed di MonsterHealth.
func on_monster_life_changed(monster: int, life: float, max_life: float) -> void:
	_life_shares[monster] = life / maxf(max_life, 1.0)


## Uno scudo sul domatore.
class TamerGuard:
	var technique: TechniqueData
	## Secondi di gioco che restano.
	var left: float = 0.0
	## Quanta parte del danno para, e quanti colpi prima di scoppiare (0 = quanti ne arrivano).
	var share: float = 1.0
	var hits: int = 0
	## Quanto danno assorbe prima di rompersi, in parti della vita massima (0 = senza limite).
	var absorbs: float = 0.0
	## Rompendosi spinge via chi è vicino (null = no), e fino a dove.
	var push: AttackInfo
	var push_radius: float = 0.0
	## Quello che restituisce finendo (null = niente).
	var payback: Payback
	## Gli stati di chi lo colpisce (null = niente), e fin dove arrivano.
	var answer: AttackInfo
	var answer_radius: float = 0.0
	## Quanto rallenta il domatore finché dura (Ironclad col suo Scambio).
	var slow: float = 0.0
	## Il Finale: lo stato ai vicini quando finisce (null = no).
	var finale: AttackInfo
	var finale_radius: float = 0.0

	## Più forte: para di più; a pari, regge quanti colpi arrivano; a pari, dura di più.
	func beats(other: TamerGuard) -> bool:
		if not is_equal_approx(share, other.share):
			return share > other.share
		if (hits == 0) != (other.hits == 0):
			return hits == 0
		if not is_equal_approx(absorbs, other.absorbs):
			return absorbs <= 0.0 or (other.absorbs > 0.0 and absorbs > other.absorbs)
		return left > other.left


func _tell_ally(technique: TechniqueData) -> void:
	if technique.helps_ally() and technique.ally != TechniqueData.ALLY_NONE:
		ally_helped.emit(technique, technique.ally)


# Lo scudo della mossa technique sul mostro monster.
func _shield_monster(technique: TechniqueData, attack: AttackInfo, monster: int) -> void:
	var finale: AttackInfo = _state_only(attack, technique) if technique.finale_state_radius > 0.0 else null
	# Backlash: se ne porta già uno, quello di prima restituisce adesso.
	if _ally_guards.has(monster):
		_give_back(_ally_guards[monster][5], monster)
	var answer: AttackInfo = _answer_of(technique, attack)
	var answer_radius: float = technique.answer_radius
	var touchy: PassiveData = _inborn.with(attack.source, PassiveData.Effect.TOUCHY)
	if answer == null and touchy != null:
		answer = _touchy_answer(attack, touchy)
		answer_radius = touchy.radius
	var foot: PassiveData = _inborn.with(attack.source, PassiveData.Effect.COUNTERFOOT)
	if answer == null and foot != null:
		answer = _counterfoot(attack, foot)
		answer_radius = foot.radius
	_ally_guards[monster] = [_break_push(technique, attack), technique.break_push_radius, finale, technique.finale_state_radius, technique.duration, _payback_of(technique, attack), answer, answer_radius]
	monster_shield_requested.emit(monster, technique.shield_share, technique.duration, technique.guard_share, technique.shield_hits)


# Mud Pack, Crosswind: gli stati che prende chi colpisce lo scudo (null = niente).
static func _answer_of(technique: TechniqueData, attack: AttackInfo) -> AttackInfo:
	if technique.answers_push > 0.0:
		var shove: AttackInfo = _state_only(attack)
		shove.knockback = technique.answers_push
		return shove
	return _state_only(attack, technique) if technique.answers_state else null


# Permaloso: a chi colpisce una sua protezione resta lo stato della passiva, e nient'altro.
static func _touchy_answer(attack: AttackInfo, passive: PassiveData) -> AttackInfo:
	if passive.element == null:
		return null
	var sting: AttackInfo = AttackInfo.new(0.0, passive.element, false)
	sting.source = attack.source
	sting.technique = attack.technique
	sting.leaves_mark = false
	sting.can_knock_down = false
	sting.lend_state(passive.element, attack.technique.affinity if attack.technique != null else 1.0)
	return sting


## Contropiede: chi l'ha già preso una volta non lo riprende (AttackInfo.state_once).
const COUNTERFOOT_ONCE: int = -77


# Contropiede: chi sbatte contro la sua difesa perde l'equilibrio, una volta a testa.
static func _counterfoot(attack: AttackInfo, passive: PassiveData) -> AttackInfo:
	var stumble: AttackInfo = AttackInfo.new(0.0, attack.attack_type, false)
	stumble.source = attack.source
	stumble.technique = attack.technique
	stumble.leaves_mark = false
	stumble.unbalance_seconds = passive.seconds
	stumble.state_once = COUNTERFOOT_ONCE
	return stumble


# Riparo con la sua alterazione: la spinta di quando lo scudo si rompe.
static func _break_push(technique: TechniqueData, attack: AttackInfo) -> AttackInfo:
	if technique.break_push <= 0.0:
		return null
	var push: AttackInfo = _state_only(attack)
	push.knockback = technique.break_push * technique.affinity_time
	return push


func _push_off(push: AttackInfo, center: Vector2, radius: float) -> void:
	if push == null or radius <= 0.0:
		return
	area_damage_requested.emit(TechniqueData.Shape.CIRCLE, center, center, radius, push)
	hit_area_shown.emit(TechniqueData.Shape.CIRCLE, center, center, radius, push.attack_type.color, TechniqueData.Vfx.SHOCKWAVE, null)


## Da collegare al segnale monster_shield_broken di MonsterHealth.
func on_monster_shield_broken(monster: int) -> void:
	_inborn.drop_spare(monster)
	var guard: Array = _ally_guards.get(monster, [])
	_ally_guards.erase(monster)
	if not guard.is_empty() and monster < _monster_positions.size():
		_push_off(guard[0], _monster_positions[monster], guard[1])
		_guard_finale(guard[2], guard[3], _monster_positions[monster])
		_give_back(guard[5], monster)


# Gli scudi dei mostri finiti da soli: il Finale, attorno a chi lo portava.
func _update_ally_guards(sim_delta: float) -> void:
	for monster: int in _ally_guards.keys():
		var guard: Array = _ally_guards[monster]
		guard[4] -= sim_delta
		if guard[4] <= 0.0:
			_ally_guards.erase(monster)
			if monster < _monster_positions.size():
				_guard_finale(guard[2], guard[3], _monster_positions[monster])
				_give_back(guard[5], monster)


# Un altro scudo sul domatore. La stessa mossa rifatta prende il posto della prima.
func _raise_guard(technique: TechniqueData, attack: AttackInfo) -> void:
	var made: TamerGuard = TamerGuard.new()
	made.technique = technique
	made.left = technique.duration
	made.share = clampf(technique.guard_share, 0.0, 1.0)
	made.hits = technique.shield_hits
	made.absorbs = technique.shield_share
	made.push = _break_push(technique, attack)
	made.push_radius = technique.break_push_radius
	made.slow = technique.guard_slow
	if technique.finale_state_radius > 0.0:
		made.finale = _state_only(attack, technique)
		made.finale_radius = technique.finale_state_radius
	made.payback = _payback_of(technique, attack)
	made.answer = _answer_of(technique, attack)
	made.answer_radius = technique.answer_radius
	var touchy: PassiveData = _inborn.with(attack.source, PassiveData.Effect.TOUCHY)
	if made.answer == null and touchy != null:
		made.answer = _touchy_answer(attack, touchy)
		made.answer_radius = touchy.radius
	var foot: PassiveData = _inborn.with(attack.source, PassiveData.Effect.COUNTERFOOT)
	if made.answer == null and foot != null:
		made.answer = _counterfoot(attack, foot)
		made.answer_radius = foot.radius
	for guard: TamerGuard in _guards:
		if guard.technique == technique:
			_give_back(guard.payback, TechniqueData.ALLY_TAMER)
	_guards = _guards.filter(func(guard: TamerGuard) -> bool: return guard.technique != technique)
	_guards.append(made)
	_choose_guard()


# Niente sprechi: lo scudo della cura avanzata, che prende il posto di quello di prima.
func _raise_spare_guard(absorbs: float, seconds: float) -> void:
	var made: TamerGuard = TamerGuard.new()
	made.left = seconds
	made.absorbs = absorbs
	_guards = _guards.filter(func(guard: TamerGuard) -> bool: return guard.technique != null)
	_guards.append(made)
	_choose_guard()


func _update_guards(sim_delta: float) -> void:
	if _guards.is_empty():
		return
	var ended: bool = false
	for guard: TamerGuard in _guards:
		guard.left -= sim_delta
		ended = ended or guard.left <= 0.0
	if ended:
		_end_guards()


# Gli scudi finiti (tempo scaduto o scoppiati) se ne vanno: conta il più forte di quelli
# che restano; col Finale, lo stato ai nemici vicini.
func _end_guards() -> void:
	var over: Array[TamerGuard] = _guards.filter(func(guard: TamerGuard) -> bool: return guard.left <= 0.0)
	_guards = _guards.filter(func(guard: TamerGuard) -> bool: return guard.left > 0.0)
	_choose_guard()
	for guard: TamerGuard in over:
		if guard.technique == null:
			_inborn.drop_spare(TechniqueData.ALLY_TAMER)
		if guard.finale != null:
			_guard_finale(guard.finale, guard.finale_radius)
		_give_back(guard.payback, TechniqueData.ALLY_TAMER)


# Dice al domatore lo scudo che conta, se è cambiato. Il rallentamento è il prezzo della
# corazza: resta finché dura, anche se intanto conta un altro scudo.
func _choose_guard() -> void:
	var best: TamerGuard
	var slow: float = 0.0
	for guard: TamerGuard in _guards:
		slow = maxf(slow, guard.slow)
		if best == null or guard.beats(best):
			best = guard
	if best != _guard:
		_guard = best
		if best != null:
			shield_rules_changed.emit(best.share, best.hits, best.absorbs)
		shield_changed.emit(best != null)
	_set_guard_slow(slow)


# Una copia del colpo di lancio che porta solo gli stati: niente danno, niente
# segno, niente reazioni, nessuno a terra.
static func _state_only(attack: AttackInfo, technique: TechniqueData = null) -> AttackInfo:
	var copy: AttackInfo = attack.with_damage(0.0)
	if technique != null and not technique.leaves_element_state:
		technique.fill_states(copy, 1.0, true)
	copy.can_knock_down = false
	copy.leaves_mark = false
	copy.can_react = false
	copy.knockback = 0.0
	copy.single_target = false
	return copy


# Il Finale delle protezioni: lo stato della mossa (attack, solo stati; null =
# niente) a chi è entro radius da chi la portava.
func _guard_finale(attack: AttackInfo, radius: float, center: Vector2 = _tamer_pos) -> void:
	if attack == null or radius <= 0.0:
		return
	area_damage_requested.emit(TechniqueData.Shape.CIRCLE, center, center, radius, attack)
	var color: Color = attack.attack_type.color if attack.attack_type != null else Color.WHITE
	hit_area_shown.emit(TechniqueData.Shape.CIRCLE, center, center, radius, color, TechniqueData.Vfx.SHOCKWAVE, null)


# Gatekeeper e Khamsin: il cerchio attorno al domatore, che lo segue. Il primo scatto è il
# colpo di lancio (segna e fa reazione), gli altri lasciano solo quello che lasciano.
func _raise_ward(technique: TechniqueData, attack: AttackInfo, size: float) -> void:
	attack.stun_seconds = technique.stun_seconds
	attack.petrifies = technique.petrifies
	attack.knockback = technique.knockback_distance
	attack.inner_radius = size * technique.ring_hole
	var ward: Ward = Ward.new()
	ward.radius = size
	ward.left = technique.duration
	if technique.whirl_speed > 0.0:
		ward.whirl = technique.duplicate()
		ward.hole = attack.inner_radius
		# Chi è grosso sta nell'anello anche se il suo bordo arriva nel mezzo.
		attack.inner_radius *= BIG_IN_RING
		attack.slow_fraction = technique.slow_fraction
		attack.slow_seconds = technique.slow_seconds
		area_damage_requested.emit(TechniqueData.Shape.CIRCLE, _tamer_pos, _tamer_pos, size, attack)
		ward.attack = attack.with_damage(attack.damage)
		ward.attack.can_react = false
		ward.attack.inner_radius = attack.inner_radius
	elif technique.stings_every > 0.0:
		attack.single_target = true
		ward.stings = technique
		ward.attack = attack
		_sting(ward)
		ward.attack = attack.with_damage(attack.damage)
	else:
		area_damage_requested.emit(TechniqueData.Shape.CIRCLE, _tamer_pos, _tamer_pos, size, attack)
		ward.attack = attack.with_damage(0.0)
		ward.attack.inner_radius = attack.inner_radius
	if ward.left > 0.0:
		_wards.append(ward)


# Last Laugh: la coda colpisce chi è più vicino al domatore, se è nel cerchio.
func _sting(ward: Ward) -> void:
	var near: Vector2 = horde.nearest_enemy_position(_tamer_pos, ward.radius) if horde != null else Horde.NO_ENEMY
	if not near.is_finite():
		return
	area_damage_requested.emit(TechniqueData.Shape.CIRCLE, near, near, ward.stings.hit_radius, ward.attack)
	hit_area_shown.emit(TechniqueData.Shape.CIRCLE, near, near, ward.stings.hit_radius, ward.stings.type.color, ward.stings.vfx, ward.stings.sting_sheet)


func _update_wards(sim_delta: float) -> void:
	for k: int in range(_wards.size() - 1, -1, -1):
		var ward: Ward = _wards[k]
		ward.left -= sim_delta
		ward.tick += sim_delta
		var every: float = ward.stings.stings_every if ward.stings != null else ward.whirl.stings_every if ward.whirl != null else WARD_TICK
		if ward.whirl != null:
			cyclone_turned.emit(ward.whirl, _tamer_pos, ward.hole, ward.radius, sim_delta)
		while ward.tick >= every:
			ward.tick -= every
			if ward.stings != null:
				_sting(ward)
			else:
				area_damage_requested.emit(TechniqueData.Shape.CIRCLE, _tamer_pos, _tamer_pos, ward.radius, ward.attack)
		if ward.left <= 0.0:
			_wards.remove_at(k)


# Hot Spring: la pozza nasce sotto il domatore; la prima cura dopo un secondo.
func _start_spring(technique: TechniqueData, attack: AttackInfo) -> void:
	var spring: Spring = Spring.new()
	spring.center = _tamer_pos
	spring.radius = technique.radius
	spring.left = technique.duration
	spring.source = attack.source
	spring.seconds = technique.duration
	spring.sheet = technique.vfx_sheet
	spring.heal = technique.heal_fraction * HEAL_TICK * clampf(technique.guard_share, 0.0, 1.0)
	spring.follows_tamer = technique.follows_tamer
	if technique.finale_state_radius > 0.0:
		spring.finale = _state_only(attack, technique)
		spring.finale_radius = technique.finale_state_radius
	spring.color = technique.type.color
	_springs.append(spring)


# Ebb Tide: domatore e mostri (MonsterHealth, stesso segnale) recuperano la vita
# persa negli ultimi duration secondi
# (la quota guard_share); con la Memoria chi l'ha colpito resta rallentato;
# col Finale delle protezioni lo stato ai vicini (subito: non dura).
func _rewind(technique: TechniqueData, attack: AttackInfo) -> void:
	tamer_rewind_requested.emit(technique.duration, clampf(technique.guard_share, 0.0, 1.0))
	if technique.strikers_state:
		tamer_strikers_struck.emit(technique.duration, _state_only(attack, technique))
	if technique.finale_state_radius > 0.0:
		_guard_finale(_state_only(attack, technique), technique.finale_state_radius)


# Dopo il colpo di lancio di una mossa che colpisce subito: il getto che gira
# (Water Jet con la sua Forma) e l'anello che si ritira (Ripple col suo Finale).
func _water_extras(technique: TechniqueData, shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo, monster: int) -> void:
	if technique.sweep_hits > 1 and shape == TechniqueData.Shape.LINE and a.distance_squared_to(b) > 0.0001:
		var steps: int = technique.sweep_hits - 1
		var interval: float = technique.sweep_seconds / steps
		var turn: float = deg_to_rad(technique.sweep_degrees) / steps
		_sweeps.append([attack, technique.sweep_hits, 1, interval, interval, monster, a, (b - a).normalized(), turn, a.distance_to(b), size, technique, technique.type.color, technique.vfx_sheet])
		if interval <= 0.0:
			_update_sweeps(0.0)
	if technique.ring_recoil > 0.0 and shape == TechniqueData.Shape.CIRCLE:
		var pull: AttackInfo = AttackInfo.new(0.0, technique.type, false)
		pull.leaves_mark = false
		pull.can_react = false
		pull.knockback = technique.ring_recoil
		pull.knockback_inward = true
		pull.source = monster
		_recoils.append([technique.recoil_seconds, a, size, pull, technique.type.color])
		if technique.recoil_seconds <= 0.0:
			_update_recoils(0.0)


func _update_water(sim_delta: float) -> void:
	_update_springs(sim_delta)
	_update_wards(sim_delta)
	_update_sweeps(sim_delta)
	_update_recoils(sim_delta)
	_update_returns(sim_delta)
	_update_cracks(sim_delta)


# Le pozze: la cura a scatti a chi è dentro; finita la pozza, il Finale.
func _update_springs(sim_delta: float) -> void:
	var k: int = 0
	while k < _springs.size():
		var spring: Spring = _springs[k]
		if spring.follows_tamer:
			spring.center = _tamer_pos
		spring.heal_tick += sim_delta
		while spring.heal_tick >= HEAL_TICK and spring.left > 0.0:
			spring.heal_tick -= HEAL_TICK
			if _tamer_pos.distance_to(spring.center) <= spring.radius and spring.heal > 0.0:
				_inborn.healed(spring.source, TechniqueData.ALLY_TAMER, spring.heal)
				tamer_heal_requested.emit(spring.heal)
			# Vita dei mostri (V7): anche i mostri nella pozza.
			if spring.heal > 0.0:
				for m: int in _monster_positions.size():
					if _monster_positions[m].distance_to(spring.center) <= spring.radius:
						_inborn.healed(spring.source, m, spring.heal)
						monster_heal_requested.emit(m, spring.heal)
		spring.left -= sim_delta
		if spring.left <= 0.0 and _inborn.keeps(spring, spring.center, spring.seconds):
			spring.left += spring.seconds
			ground_area_started.emit(TechniqueData.Shape.CIRCLE, spring.center, spring.center, spring.radius, spring.left, spring.color, TechniqueData.Vfx.AUTO, spring.sheet)
		if spring.left <= 0.0:
			_springs.remove_at(k)
			if spring.finale != null:
				_guard_finale(spring.finale, spring.finale_radius)
		else:
			k += 1


# --- Passo M22: Terra e artigli (Forma, Finale) -----------------------------------

# Ground Pound con la Forma del salto: all'atterraggio parte un anello che si
# allarga (leap è la voce di _leaps, con in fondo [raggio finale, secondi]).
# Si vede subito l'onda grande quanto l'anello finale; il fuoco a terra, se il
# salto ne lascia, resta come sempre.
func _start_ring(leap: Array) -> void:
	var info: Array = leap[7]
	var reach: float = info[0]
	var seconds: float = info[1]
	hit_area_shown.emit(TechniqueData.Shape.CIRCLE, leap[1], leap[1], reach, leap[5], leap[6], null)
	# Velocità negativa: l'anello arriva subito in fondo (secondi a zero).
	_rings.append([leap[1], 0.0, reach, reach / seconds if seconds > 0.0 else -1.0, leap[3], 0])
	if not (leap[4] as Array).is_empty():
		_add_burn(leap[4], TechniqueData.Vfx.AUTO)
	if seconds <= 0.0:
		_update_rings(0.0)


# Gli anelli che si allargano: a ogni frame il pezzo nuovo, dal raggio di
# prima a quello di adesso (un cerchio col buco: chi era già nel buco è stato
# preso). Ogni nemico è preso una volta, e tutti i pezzi fanno reagire come
# il colpo di lancio (prendono nemici diversi).
func _update_rings(sim_delta: float) -> void:
	var k: int = 0
	while k < _rings.size():
		var ring: Array = _rings[k]
		var before: float = ring[1]
		var speed: float = ring[3]
		var now: float = ring[2] if speed < 0.0 else minf(before + speed * sim_delta, ring[2])
		if now > before:
			var launch: AttackInfo = ring[4]
			var piece: AttackInfo = launch if ring[5] == 0 else _piece(launch)
			piece.inner_radius = before
			area_damage_requested.emit(TechniqueData.Shape.CIRCLE, ring[0], ring[0], now, piece)
			ring[1] = now
			ring[5] += 1
		if ring[1] >= ring[2]:
			_rings.remove_at(k)
		else:
			k += 1


# I getti che girano: a ogni intervallo un altro colpo, dal mostro dov'è
# adesso, girato ancora un po' (sempre dalla stessa parte), con le linee della
# Forma a ventaglio se ce l'ha. Solo il primo (il colpo di lancio) fa reagire.
func _update_sweeps(sim_delta: float) -> void:
	var k: int = 0
	while k < _sweeps.size():
		var sweep: Array = _sweeps[k]
		sweep[4] -= sim_delta
		while sweep[4] <= 0.0 and sweep[2] < sweep[1]:
			sweep[4] += sweep[3]
			_sweep_step(sweep)
			sweep[2] += 1
		if sweep[2] >= sweep[1]:
			_sweeps.remove_at(k)
		else:
			k += 1


func _sweep_step(sweep: Array) -> void:
	var monster: int = sweep[5]
	var from: Vector2 = _monster_positions[monster] if monster >= 0 and monster < _monster_positions.size() else sweep[6]
	var direction: Vector2 = (sweep[7] as Vector2).rotated(float(sweep[8]) * int(sweep[2]))
	var technique: TechniqueData = sweep[11]
	var width: float = sweep[10]
	var pieces: PackedVector2Array = technique.line_pieces(from, from + direction * float(sweep[9]), width)
	var launch: AttackInfo = sweep[0]
	for p: int in range(0, pieces.size(), 2):
		area_damage_requested.emit(TechniqueData.Shape.LINE, pieces[p], pieces[p + 1], width, launch.with_damage(launch.damage))
		hit_area_shown.emit(TechniqueData.Shape.LINE, pieces[p], pieces[p + 1], width, sweep[12], TechniqueData.Vfx.BEAM, sweep[13])


# Gli anelli che si ritirano: al momento giusto tirano chi è dentro verso il
# centro.
func _update_recoils(sim_delta: float) -> void:
	var k: int = 0
	while k < _recoils.size():
		var recoil: Array = _recoils[k]
		recoil[0] -= sim_delta
		if recoil[0] > 0.0:
			k += 1
			continue
		_recoils.remove_at(k)
		area_damage_requested.emit(TechniqueData.Shape.CIRCLE, recoil[1], recoil[1], recoil[2], recoil[3])
		hit_area_shown.emit(TechniqueData.Shape.CIRCLE, recoil[1], recoil[1], recoil[2], recoil[4], TechniqueData.Vfx.WAVES, null)


# Il colpo di lancio che torna: la piuma rifà la strada al contrario, la coda rifà il
# giro attorno al mostro, dovunque sia allora.
func _plan_return(technique: TechniqueData, shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo, monster: int) -> void:
	if technique.return_seconds <= 0.0:
		return
	var pieces: PackedVector2Array = technique.line_pieces(a, b, size) if shape == TechniqueData.Shape.LINE else PackedVector2Array([a, b])
	for p: int in range(0, pieces.size(), 2):
		var back: AttackInfo = attack.with_damage(attack.damage * technique.return_share)
		_returns.append([technique.return_seconds, shape, pieces[p + 1], pieces[p], size * technique.return_growth, back, technique, monster if shape == TechniqueData.Shape.CIRCLE else -1])
		# La piuma resta piantata in fondo: si vede da dove tornerà.
		if shape == TechniqueData.Shape.LINE:
			ground_area_started.emit(TechniqueData.Shape.CIRCLE, pieces[p + 1], pieces[p + 1], PLANTED_SIZE, technique.return_seconds, technique.type.color, TechniqueData.Vfx.SPIKES, null)


## Da collegare al segnale hole_retraced dell'orda: lo scatto che sta colpendo ha preso un élite già forato.
func on_hole_retraced(_source: int) -> void:
	_retraced = true


var _retraced: bool = false


# Straight to the Point: arrivata in fondo rifà la strada, una volta sola.
func _retrace(technique: TechniqueData, a: Vector2, b: Vector2, size: float, attack: AttackInfo, monster: int) -> void:
	_retraced = false
	_returns.append([a.distance_to(b) / maxf(technique.dash_speed, 1.0), TechniqueData.Shape.LINE, b, a, size, attack.with_damage(attack.damage), technique, -1])
	retrace_wanted.emit(monster, a, technique.dash_speed)


## Da collegare al segnale hole_crossed dell'orda: il colpo che esce da un foro si vede.
func on_hole_crossed(from: Vector2, to: Vector2, width: float, attack: AttackInfo) -> void:
	hit_area_shown.emit(TechniqueData.Shape.LINE, from, to, width, attack.attack_type.color if attack.attack_type != null else Color.WHITE, TechniqueData.Vfx.BEAM, null)


# Fault Line: la crepa resta a terra; se il suo mostro riemerge si riapre.
func _leave_crack(technique: TechniqueData, a: Vector2, b: Vector2, size: float, attack: AttackInfo) -> void:
	if technique.crack_seconds <= 0.0:
		return
	_cracks.append([technique.crack_seconds, a, b, size, attack.with_damage(attack.damage * technique.crack_share), technique])
	ground_area_started.emit(TechniqueData.Shape.LINE, a, b, size, technique.crack_seconds, technique.type.color, TechniqueData.Vfx.CRACKS, null)


func _update_cracks(sim_delta: float) -> void:
	for k: int in range(_cracks.size() - 1, -1, -1):
		_cracks[k][0] -= sim_delta
		if _cracks[k][0] <= 0.0:
			_cracks.remove_at(k)


func _reopen_cracks(monster: int) -> void:
	for k: int in range(_cracks.size() - 1, -1, -1):
		var crack: Array = _cracks[k]
		var attack: AttackInfo = crack[4]
		if attack.source != monster:
			continue
		_cracks.remove_at(k)
		area_damage_requested.emit(TechniqueData.Shape.LINE, crack[1], crack[2], crack[3], attack)
		hit_area_shown.emit(TechniqueData.Shape.LINE, crack[1], crack[2], crack[3], (crack[5] as TechniqueData).type.color, TechniqueData.Vfx.CRACKS, (crack[5] as TechniqueData).vfx_sheet)


## Da collegare al segnale strip_asked della mira: quali rovi del mostro
## strapperebbe adesso una mossa come Unfurl, e quanto sono cresciuti.
func on_strip_asked(slot: int, at: Vector2, reach: float) -> void:
	var monster: int = _owner_slots[slot] if slot < _owner_slots.size() else AttackInfo.SOURCE_NONE
	var spots: PackedVector2Array = PackedVector2Array()
	var grown: float = 0.0
	for bramble: Bramble in _brambles:
		if bramble.source == monster and _bramble_touches(bramble, at, at, reach):
			spots.append((bramble.burn[0] as Vector2).lerp(bramble.burn[1], 0.5))
			grown += float(bramble.level) / bramble.data.bramble_growth_steps
	strip_told.emit(slot, spots, grown / spots.size() if not spots.is_empty() else 0.0)


func _update_returns(sim_delta: float) -> void:
	var k: int = 0
	while k < _returns.size():
		var back: Array = _returns[k]
		back[0] -= sim_delta
		if back[0] > 0.0:
			k += 1
			continue
		_returns.remove_at(k)
		var monster: int = back[7]
		if monster >= 0 and monster < _monster_positions.size():
			back[2] = _monster_positions[monster]
			back[3] = back[2]
		var technique: TechniqueData = back[6]
		area_damage_requested.emit(back[1], back[2], back[3], back[4], back[5])
		hit_area_shown.emit(back[1], back[2], back[3], back[4], technique.type.color, technique.vfx if back[1] == TechniqueData.Shape.CIRCLE else TechniqueData.Vfx.BEAM, technique.vfx_sheet)


# Boulder Toss col suo Finale: il colpo in point (mirato in aim da origin)
# rimbalza più avanti nella direzione del lancio e colpisce lì, dopo
# bounce_seconds (più la miccia, se c'è), un cerchio uguale con meno danno.
func _bounce(technique: TechniqueData, shape: TechniqueData.Shape, origin: Vector2, aim: Vector2, point: Vector2, size: float, hit: AttackInfo) -> void:
	if technique.bounce_damage <= 0.0 or shape != TechniqueData.Shape.CIRCLE or technique.shape != TechniqueData.Shape.CIRCLE:
		return
	var away: Vector2 = aim - origin
	away = away.normalized() if away.length_squared() > 0.0001 else Vector2.RIGHT
	var land: Vector2 = point + away * size * technique.bounce_distance
	var delay: float = technique.bounce_seconds + maxf(technique.fuse_seconds, 0.0)
	_leaps.append([delay, land, size, hit.with_damage(hit.damage * technique.bounce_damage), [], technique.type.color, _landing_vfx(technique)])
	if delay <= 0.0:
		_update_leaps(0.0)


# Sinkhole col suo Finale: quando l'area si richiude colpisce chi è ancora
# dentro (il colpo è una copia di quello di lancio: niente reazioni).
func _close_area(area: LivingArea) -> void:
	if area.close_attack == null:
		return
	var color: Color = area.element.color if area.element != null else Color.WHITE
	area_damage_requested.emit(area.shape, area.a, area.b, area.size, area.close_attack)
	hit_area_shown.emit(area.shape, area.a, area.b, area.size, color, TechniqueData.Vfx.SHOCKWAVE, null)


# --- Passo M24: Natura e tentacoli ----------------------------------------------

# Un nemico afferrato da Grapple: dov'era l'ultima volta che lo si è visto, il
# mostro che lo trascina (e dov'era al lancio, se la squadra non dice dov'è),
# quanto può ancora trascinarlo, a che velocità, fin dove (a che distanza dal
# mostro si ferma), di chi è e di che elemento.
class Grab:
	var technique: TechniqueData
	var target: Vector2 = Vector2.ZERO
	var monster: int = -1
	var home: Vector2 = Vector2.ZERO
	var left: float = 0.0
	var speed: float = 0.0
	var stop: float = 0.0
	var element: TypeData


## Dove resta a terra l'area di un colpo che resta (cerchio di centro a o linea
## da a a b, misura size): lei stessa, oppure, con la Forma di Bramble Patch
## (ring_hole), i cerchi in fila lungo l'anello, che si toccano senza
## sovrapporsi (così nessuno è punto due volte). Ogni voce: [a, b, misura].
## La usa anche l'anteprima della mira (AttackEffects con ghost).
static func ground_spots(technique: TechniqueData, shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float) -> Array:
	if technique.ring_hole <= 0.0 or shape != TechniqueData.Shape.CIRCLE:
		return [[a, b, size]]
	var hole: float = size * clampf(technique.ring_hole, 0.0, 0.95)
	var middle: float = (size + hole) * 0.5
	var half: float = (size - hole) * 0.5
	var count: int = maxi(floori(PI / asin(clampf(half / middle, 0.0001, 1.0))), 3)
	var spots: Array = []
	for k: int in count:
		var point: Vector2 = a + Vector2.from_angle(TAU * k / count) * middle
		spots.append([point, point, half])
	return spots


# Un rovo della lumaca che la segue (Bramble Patch con la Forma dell'area che
# resta): si sposta con lei, alla stessa distanza e dalla stessa parte di
# quando è nato.
func _follow_bramble(bramble: Bramble, monster: int, origin: Vector2) -> void:
	if bramble == null:
		return
	bramble.follow = monster
	bramble.anchor = _monster_positions[monster] if monster >= 0 and monster < _monster_positions.size() else origin
	bramble.start_a = bramble.burn[0]
	bramble.start_b = bramble.burn[1]


# Sposta il rovo che segue il suo mostro e, se si è mosso, lo dice a chi lo
# disegna (bramble_grown, allo stesso gradino).
func _move_bramble(bramble: Bramble) -> void:
	if bramble.follow >= _monster_positions.size():
		return
	var shift: Vector2 = _monster_positions[bramble.follow] - bramble.anchor
	var burn: Array = bramble.burn
	var a: Vector2 = bramble.start_a + shift
	if a.is_equal_approx(burn[0]):
		return
	burn[0] = a
	burn[1] = bramble.start_b + shift
	bramble_grown.emit(bramble.id, burn[7], burn[0], burn[1], burn[2], bramble.level, bramble.data.bramble_growth_steps, burn[4], _color_of(burn))


# Fairy Ring col suo Finale: quando sparisce lascia le vesce, sparse dentro
# su una spirale come le braci; scoppiano come i funghi di Puffball.
func _drop_finale_traps(area: LivingArea) -> void:
	if area.finale_traps <= 0 or area.trap_technique == null or area.trap_attack == null:
		return
	for k: int in area.finale_traps:
		var point: Vector2 = area.a + Vector2.from_angle(GOLDEN_ANGLE * k) * area.size * EMBER_SPREAD * sqrt((k + 0.5) / area.finale_traps)
		_place_trap(point, area.trap_technique.hit_radius * area.trap_scale, area.trap_technique, area.trap_attack.with_damage(area.trap_attack.damage), false, area.trap_scale)


# Flytrap con la sua Forma: ogni volta che mangia cresce (raggio e danno),
# fino al massimo; si rifà vedere più grande.
func _grow_trap(trap: Array) -> void:
	var technique: TechniqueData = trap[4]
	if technique.trap_growth <= 0.0 or trap[7] >= technique.trap_growth_max:
		return
	trap[7] += 1
	var factor: float = 1.0 + technique.trap_growth * (trap[7] as int)
	trap[1] = (trap[9] as float) * factor
	(trap[2] as AttackInfo).damage = (trap[10] as float) * factor
	trap_removed.emit(trap[0])
	trap_placed.emit(trap[0], trap[1], trap[3], trap[5])


# Honeypot: un fiore dove si mira (o, con la Forma, due più deboli attorno al
# punto, come i tre colpi a triangolo) che attira i nemici entro il suo
# raggio per duration secondi. Col Finale, quando sparisce, lo stato della
# mossa a chi è attorno (chi ha attirato), senza danno né segno.
func _start_lures(technique: TechniqueData, attack: AttackInfo, origin: Vector2, a: Vector2) -> void:
	var finale: AttackInfo = _state_only(attack, technique) if technique.finale_state_radius > 0.0 else null
	for point: Vector2 in technique.strike_points(origin, a, technique.radius):
		_lures.append([_free_spot(point), technique.radius, technique.duration, finale, technique.finale_state_radius, technique.type.color, technique.vfx_sheet])
	_update_trap_lures()


# Grapple: i tentacoli afferrano i nemici più vicini al centro mirato (uno, o
# due con lo Scambio) e li colpiscono; poi li trascinano verso il mostro
# (_update_grabs). Si vede il tentacolo dal mostro a chi afferra.
func _start_grabs(technique: TechniqueData, attack: AttackInfo, monster: int, origin: Vector2, a: Vector2) -> void:
	_add_pull_burst(technique, attack, monster, origin)
	var color: Color = technique.type.color
	var skip: float = 0.0
	var grabbed: int = 0
	for n: int in technique.grab_count:
		var target: Vector2 = horde.nearest_enemy_position(a, technique.radius, skip) if horde != null else Horde.NO_ENEMY
		if not target.is_finite():
			break
		skip = a.distance_to(target) + NEAREST_STEP
		var hit: AttackInfo = attack if n == 0 else _piece(attack)
		hit.single_target = true
		area_damage_requested.emit(TechniqueData.Shape.CIRCLE, target, target, TRAP_GRAB_RADIUS, hit)
		hit_area_shown.emit(TechniqueData.Shape.LINE, origin, target, technique.hit_radius, color, TechniqueData.Vfx.BEAM, technique.vfx_sheet)
		var grab: Grab = Grab.new()
		grab.target = target
		grab.monster = monster
		grab.home = origin
		grab.left = technique.duration
		grab.speed = technique.pull_speed
		grab.stop = technique.grab_stop
		grab.element = technique.type
		grab.technique = technique
		_grabs.append(grab)
		grabbed += 1
	if grabbed == 0:
		# Nessuno da afferrare: il tentacolo si allunga a vuoto.
		hit_area_shown.emit(TechniqueData.Shape.LINE, origin, a, technique.hit_radius, color, TechniqueData.Vfx.BEAM, technique.vfx_sheet)


# Il Finale del risucchio: fra duration secondi uno scoppio al centro (quello
# del gorgo; per Grapple dov'è il mostro allora). monster -1: resta in center.
func _add_pull_burst(technique: TechniqueData, attack: AttackInfo, monster: int, center: Vector2) -> void:
	if technique.pull_burst <= 0.0 or technique.pull_burst_radius <= 0.0:
		return
	_pull_bursts.append([technique.duration, monster, center, attack.with_damage(attack.damage * technique.pull_burst), technique.pull_burst_radius, technique.type.color])


# Esche, nemici afferrati e scoppi del risucchio, col tempo di gioco.
func _update_nature(sim_delta: float) -> void:
	_update_lures(sim_delta)
	_update_grabs(sim_delta)
	var k: int = 0
	while k < _pull_bursts.size():
		var burst: Array = _pull_bursts[k]
		burst[0] -= sim_delta
		if burst[0] > 0.0:
			k += 1
			continue
		_pull_bursts.remove_at(k)
		var monster: int = burst[1]
		var center: Vector2 = burst[2]
		if monster >= 0 and monster < _monster_positions.size():
			center = _monster_positions[monster]
		area_damage_requested.emit(TechniqueData.Shape.CIRCLE, center, center, burst[4], burst[3])
		hit_area_shown.emit(TechniqueData.Shape.CIRCLE, center, center, burst[4], burst[5], TechniqueData.Vfx.BURST, null)


# Le esche finiscono col tempo; col Finale lasciano lo stato a chi è attorno.
func _update_lures(sim_delta: float) -> void:
	var before: int = _lures.size()
	var k: int = 0
	while k < _lures.size():
		var lure: Array = _lures[k]
		lure[2] -= sim_delta
		if lure[2] > 0.0:
			k += 1
			continue
		_lures.remove_at(k)
		if lure[3] != null:
			var center: Vector2 = lure[0]
			area_damage_requested.emit(TechniqueData.Shape.CIRCLE, center, center, lure[4], lure[3])
			hit_area_shown.emit(TechniqueData.Shape.CIRCLE, center, center, lure[4], lure[5], TechniqueData.Vfx.BURST, null)
	if _lures.size() != before:
		_update_trap_lures()


# I nemici afferrati: a ogni frame si ritrova il nemico vicino a dove era (la
# funzione di domanda dell'orda) e lo si spinge verso il mostro di quanto
# avanza in questo frame, con una spinta che parte da dietro di lui (come le
# foglie). Finisce quando è vicino al mostro, quando il tempo è finito o se
# il nemico non c'è più.
func _update_grabs(sim_delta: float) -> void:
	var k: int = 0
	while k < _grabs.size():
		var grab: Grab = _grabs[k]
		grab.left -= sim_delta
		var track: float = GRAB_TRACK_RADIUS + grab.speed * sim_delta * 2.0
		var at: Vector2 = horde.nearest_enemy_position(grab.target, track) if horde != null else Horde.NO_ENEMY
		var home: Vector2 = _monster_positions[grab.monster] if grab.monster >= 0 and grab.monster < _monster_positions.size() else grab.home
		var to: Vector2 = home - at if at.is_finite() else Vector2.ZERO
		if grab.left <= 0.0 or not at.is_finite() or to.length() <= grab.stop:
			_grabs.remove_at(k)
			continue
		grab.target = at
		var step: float = minf(grab.speed * sim_delta, to.length() - grab.stop)
		if step > 0.0:
			var direction: Vector2 = to.normalized()
			var drag: AttackInfo = AttackInfo.new(0.0, grab.element, false)
			drag.leaves_mark = false
			drag.can_react = false
			drag.single_target = true
			drag.knockback = step
			drag.technique = grab.technique
			var push_from: Vector2 = at - direction * LEAF_PUSH_OFFSET
			area_damage_requested.emit(TechniqueData.Shape.CIRCLE, push_from, push_from, LEAF_PUSH_OFFSET + TRAP_GRAB_RADIUS, drag)
		k += 1


# --- Passo M23: le barriere ----------------------------------------------------

## Le barriere in campo sono cambiate (una è nata, si è rotta o è scaduta):
## l'elenco di quelle che ci sono adesso. L'orda le usa come ostacoli,
## BarrierView le disegna.
signal barriers_changed(barriers: Array[BarrierInfo])
## La barriera id non c'è più: broken = rotta dai nemici (false: scaduta).
signal barrier_fallen(id: int, broken: bool)

# Una barriera in campo: i suoi dati (quelli che vede l'orda), la vita e i
# secondi che restano, lo scoppio del Finale (null = niente).
class Barrier:
	var info: BarrierInfo
	var life: float = 0.0
	var seconds_left: float = 0.0
	var burst: AttackInfo
	var burst_reach: float = 0.0
	## Il muretto di un frutto: nessuno lo rompe, e non conta fra le cose in campo.
	var small: bool = false

var _barriers: Array[Barrier] = []
var _next_barrier: int = 0


# Alza la barriera della tecnica technique lanciata dal mostro monster (da
# origin, mirando in a; size = il raggio già cresciuto): colpisce chi sta
# dove nasce (il colpo di lancio, che fa reagire) e la mette in campo.
func _raise_barrier(technique: TechniqueData, origin: Vector2, a: Vector2, size: float, attack: AttackInfo, monster: int) -> void:
	# Chi fa da muro guarda fuori, dalla parte opposta al domatore.
	var info: BarrierInfo = technique.barrier_at(_tamer_pos if technique.wall_in_person else origin, a, size)
	info.id = _next_barrier
	_next_barrier += 1
	info.color = technique.type.color
	info.source = monster
	info.life = technique.barrier_life
	info.seconds = technique.duration
	if technique.wall_in_person:
		info.in_person = true
		info.bumps = attack.with_damage(0.0)
		info.bumps.leaves_mark = false
	elif _inborn.with(monster, PassiveData.Effect.COUNTERFOOT) != null:
		info.bumps = _counterfoot(attack, _inborn.with(monster, PassiveData.Effect.COUNTERFOOT))
	if technique.barrier_thorns > 0.0:
		# Hedgehog: chi la colpisce prende il colpo, con lo stato del suo
		# elemento (la copia non fa reagire: non è il colpo di lancio).
		info.thorns = attack.with_damage(attack.damage * technique.barrier_thorns)
	if info.in_person:
		# Non ferisce: chi ci va contro prende lo stato. Attorno agli zoccoli resta il suo segno.
		ground_area_started.emit(TechniqueData.Shape.CIRCLE, info.center, info.center, info.radius, info.seconds, info.color, technique.vfx, technique.vfx_sheet)
	elif info.ring:
		area_damage_requested.emit(TechniqueData.Shape.CIRCLE, info.center, info.center, info.radius + info.thickness * 0.5, attack)
	else:
		var ends: PackedVector2Array = info.ends()
		area_damage_requested.emit(TechniqueData.Shape.LINE, ends[0], ends[1], info.thickness, attack)
	var barrier: Barrier = Barrier.new()
	barrier.info = info
	barrier.life = technique.barrier_life
	barrier.seconds_left = technique.duration
	if technique.barrier_burst > 0.0:
		barrier.burst = attack.with_damage(attack.damage * technique.barrier_burst)
		barrier.burst_reach = technique.barrier_burst_reach
	_barriers.append(barrier)
	_emit_barriers()


## Da collegare al segnale wall_wanted dei colpi dei frutti: un muretto che solo il tempo toglie. Oltre
## most dello stesso mostro sparisce il più vecchio.
func on_fruit_wall(info: BarrierInfo, most: int) -> void:
	var mine: Array[Barrier] = _barriers.filter(func(barrier: Barrier) -> bool: return barrier.small and barrier.info.source == info.source)
	if mine.size() >= most:
		_barriers.erase(mine[0])
		barrier_fallen.emit(mine[0].info.id, false)
	info.id = _next_barrier
	_next_barrier += 1
	var barrier: Barrier = Barrier.new()
	barrier.info = info
	barrier.life = info.life
	barrier.seconds_left = info.seconds
	barrier.small = true
	_barriers.append(barrier)
	_emit_barriers()


# Le barriere scadono col tempo di gioco.
func _update_barriers(sim_delta: float) -> void:
	if _barriers.is_empty():
		return
	var changed: bool = false
	var k: int = 0
	while k < _barriers.size():
		var barrier: Barrier = _barriers[k]
		barrier.seconds_left -= sim_delta
		if barrier.seconds_left <= 0.0 and not barrier.small and _inborn.keeps(barrier, barrier.info.center, barrier.info.seconds):
			barrier.seconds_left += barrier.info.seconds
		if barrier.seconds_left <= 0.0:
			_barriers.remove_at(k)
			barrier_fallen.emit(barrier.info.id, false)
			changed = true
			continue
		k += 1
	if changed:
		_emit_barriers()


## Da collegare al segnale barriers_struck dell'orda: i colpi dei nemici
## sulle barriere in questo frame. Quando la vita finisce la barriera si
## rompe (e, col Finale, scoppia su chi le sta attaccato).
func on_barriers_struck(ids: PackedInt32Array, damages: PackedFloat32Array) -> void:
	var changed: bool = false
	for k: int in mini(ids.size(), damages.size()):
		for j: int in _barriers.size():
			var barrier: Barrier = _barriers[j]
			if barrier.info.id != ids[k] or barrier.info.in_person or barrier.info.castle:
				continue
			barrier.life -= damages[k]
			if barrier.life <= 0.0:
				_barriers.remove_at(j)
				_break_barrier(barrier)
				changed = true
			break
	if changed:
		_emit_barriers()


## Da collegare al segnale castle_raised della squadra: il castello del granchio monster è un muro tondo, che toglie solo
## lui (castle_razed).
func on_castle_raised(monster: int, at: Vector2, radius: float) -> void:
	var info: BarrierInfo = BarrierInfo.new()
	info.id = _next_barrier
	_next_barrier += 1
	info.ring = true
	info.castle = true
	info.center = at
	info.radius = radius * 0.5
	info.thickness = radius
	info.source = monster
	info.life = INF
	info.seconds = INF
	var barrier: Barrier = Barrier.new()
	barrier.info = info
	barrier.life = INF
	barrier.seconds_left = INF
	_barriers.append(barrier)
	_emit_barriers()


func on_castle_razed(monster: int) -> void:
	for k: int in range(_barriers.size() - 1, -1, -1):
		if _barriers[k].info.castle and _barriers[k].info.source == monster:
			var id: int = _barriers[k].info.id
			_barriers.remove_at(k)
			barrier_fallen.emit(id, false)
	_emit_barriers()


var _sand_lines: Array[SandLine] = []


# A Line in the Sand: una riga di traverso a chi la traccia, lunga due volte half, centrata in a.
func _draw_line(technique: TechniqueData, origin: Vector2, a: Vector2, half: float, attack: AttackInfo) -> void:
	var line: SandLine = SandLine.new()
	var ends: PackedVector2Array = technique.line_at(origin, a, half)
	line.a = ends[0]
	line.b = ends[1]
	line.left = technique.duration
	line.total = technique.duration
	line.blow = attack
	_sand_lines.append(line)
	sand_lines_changed.emit(_sand_lines.duplicate())


func _update_sand_lines(sim_delta: float) -> void:
	var before: int = _sand_lines.size()
	for k: int in range(before - 1, -1, -1):
		var line: SandLine = _sand_lines[k]
		line.left -= sim_delta
		if line.left <= 0.0 and _inborn.keeps(line, line.a.lerp(line.b, 0.5), line.total):
			line.left += line.total
		if line.left <= 0.0:
			_sand_lines.remove_at(k)
	if _sand_lines.size() != before:
		sand_lines_changed.emit(_sand_lines.duplicate())


## Da collegare al segnale wall_left della squadra: chi faceva da muro è altrove.
func on_wall_left(monster: int) -> void:
	for k: int in range(_barriers.size() - 1, -1, -1):
		if _barriers[k].info.in_person and _barriers[k].info.source == monster:
			var id: int = _barriers[k].info.id
			var at: Vector2 = _barriers[k].info.center
			_barriers.remove_at(k)
			barrier_fallen.emit(id, false)
			_emit_barriers()
			ground_area_ended.emit(at)


## La vita che resta alla barriera id (-1 se non c'è più): per le prove e
## per chi la disegna.
func barrier_life(id: int) -> float:
	for barrier: Barrier in _barriers:
		if barrier.info.id == id:
			return barrier.life
	return -1.0


# Una barriera rotta dai nemici: col Finale scoppia e ferisce chi le sta
# attaccato, cioè chi la colpiva (il muro allargato di burst_reach per parte,
# o il cerchio dell'anello fino a burst_reach oltre la fascia).
func _break_barrier(barrier: Barrier) -> void:
	var info: BarrierInfo = barrier.info
	barrier_fallen.emit(info.id, true)
	if barrier.burst == null:
		return
	var color: Color = info.color
	if info.ring:
		var reach: float = info.radius + info.thickness * 0.5 + barrier.burst_reach
		area_damage_requested.emit(TechniqueData.Shape.CIRCLE, info.center, info.center, reach, barrier.burst)
		hit_area_shown.emit(TechniqueData.Shape.CIRCLE, info.center, info.center, reach, color, TechniqueData.Vfx.BURST, null)
	else:
		var ends: PackedVector2Array = info.ends()
		var width: float = info.thickness + barrier.burst_reach * 2.0
		area_damage_requested.emit(TechniqueData.Shape.LINE, ends[0], ends[1], width, barrier.burst)
		hit_area_shown.emit(TechniqueData.Shape.LINE, ends[0], ends[1], width, color, TechniqueData.Vfx.BEAM, null)


func _emit_barriers() -> void:
	var list: Array[BarrierInfo] = []
	for barrier: Barrier in _barriers:
		list.append(barrier.info)
	barriers_changed.emit(list)


# --- Passo M26: Aria e Fulmine (Forma, Finale e Scia) --------------------------

# Dopo il colpo di lancio di uno scatto o di una linea (DAMAGE, DASH; start: da
# dove parte la linea colpita, b: dove finisce): la Scia dello scatto (lo
# stato lungo il percorso) e il Finale "scoppio alla fine" (all'arrivo dello
# scatto, quando il mostro ci arriva; in fondo a ogni linea, subito).
func _air_extras(technique: TechniqueData, shape: TechniqueData.Shape, start: Vector2, b: Vector2, size: float, attack: AttackInfo) -> void:
	if shape != TechniqueData.Shape.LINE:
		return
	var color: Color = technique.type.color
	if technique.effect == TechniqueData.Effect.DASH:
		if technique.trail_seconds > 0.0:
			_add_burn([start, b, size, _state_only(attack, technique), technique.trail_seconds, 0.0, technique.type, TechniqueData.Shape.LINE, BURN_TICK], TechniqueData.Vfx.CRACKS)
		if technique.end_burst > 0.0:
			var travel: float = start.distance_to(b) / technique.dash_speed if technique.dash_speed > 0.0 else 0.0
			_end_bursts.append([travel, b, size * technique.end_burst, _end_burst_attack(technique, attack), color, technique.end_burst_sheet])
			if travel <= 0.0:
				_update_end_bursts(0.0)
		return
	if technique.end_burst > 0.0:
		var pieces: PackedVector2Array = technique.line_pieces(start, b, size)
		for k: int in range(0, pieces.size(), 2):
			_end_burst(pieces[k + 1], size * technique.end_burst, _end_burst_attack(technique, attack), color, technique.end_burst_sheet)


# Il colpo dello scoppio del Finale degli scatti e delle linee: una copia del
# colpo di lancio con end_burst_damage volte il danno (0 = solo lo stato,
# senza segno) che spinge via dal centro di end_burst_push. Non fa reagire.
static func _end_burst_attack(technique: TechniqueData, attack: AttackInfo) -> AttackInfo:
	var hit: AttackInfo = attack.with_damage(attack.damage * technique.end_burst_damage) if technique.end_burst_damage > 0.0 else _state_only(attack, technique if technique.end_burst_push <= 0.0 else null)
	hit.ends_line = technique.end_burst_damage > 0.0 and technique.effect == TechniqueData.Effect.DAMAGE
	hit.knockback = technique.end_burst_push
	hit.knockback_sideways = false
	hit.knockback_inward = false
	hit.knockback_to_axis = false
	hit.single_target = false
	hit.second_target = 0.0
	hit.chain_jumps = 0
	hit.tip_multiplier = 1.0
	return hit


func _end_burst(center: Vector2, radius: float, hit: AttackInfo, color: Color, sheet: VfxSheet = null) -> void:
	area_damage_requested.emit(TechniqueData.Shape.CIRCLE, center, center, radius, hit)
	hit_area_shown.emit(TechniqueData.Shape.CIRCLE, center, center, radius, color, TechniqueData.Vfx.SHOCKWAVE, sheet)


# Gli scoppi del Finale degli scatti: quando il mostro arriva.
func _update_end_bursts(sim_delta: float) -> void:
	var k: int = 0
	while k < _end_bursts.size():
		var burst: Array = _end_bursts[k]
		burst[0] -= sim_delta
		if burst[0] > 0.0:
			k += 1
			continue
		_end_bursts.remove_at(k)
		_end_burst(burst[1], burst[2], burst[3], burst[4], burst[5])


## Quanto prima della fine dello scatto Slipstream lascia il domatore.
const CARRY_SHORT: float = 1.0


# Slipstream passa sul domatore: lo prende quando gli arriva e lo porta fino in fondo.
func _carry_tamer(technique: TechniqueData, a: Vector2, b: Vector2) -> void:
	var carry: Array = carry_of(technique, a, b, _tamer_pos)
	tamer_carried.emit(carry[0], carry[1], carry[2])


## Dove finisce il domatore che sta in tamer, fra quanti secondi parte e quanto ci mette: [dove, attesa, secondi].
## Lo chiede anche la previsione dei colpi legati, perché le mosse dopo lo trovano là.
static func carry_of(technique: TechniqueData, a: Vector2, b: Vector2, tamer: Vector2) -> Array:
	var taken: Vector2 = Geometry2D.get_closest_point_to_segment(tamer, a, b)
	var speed: float = maxf(technique.dash_speed, 1.0)
	# Lo lascia un passo prima di dove si ferma il mostro.
	var road: float = maxf(taken.distance_to(b) - CARRY_SHORT, 0.0)
	return [taken + (b - a).normalized() * road, a.distance_to(taken) / speed, road / speed]


# Un gorgo (PULL) parte: l'orda tira verso il centro finché dura. Lo stesso
# mostro con la stessa tecnica lo fa ripartire da capo. Con vortex_state chi
# è dentro riprende lo stato a ogni scatto (Dust Devil). Il Finale del
# risucchio (lo scoppio al centro quando finisce) è _add_pull_burst, del
# passo M24, uguale per il gorgo e per Grapple.
func _start_vortex(technique: TechniqueData, center: Vector2, monster: int, attack: AttackInfo) -> void:
	for k: int in _vortices.size():
		if _vortices[k][3] == monster and _vortices[k][4] == technique:
			_vortices.remove_at(k)
			break
	var ground: AttackInfo = _state_only(attack, technique) if technique.vortex_state else null
	# Dust Devil: finché gira ferisce, di più se dentro sono in tanti.
	var grind: AttackInfo = null
	if technique.damage_per_second > 0.0:
		grind = attack.with_damage(attack.damage / maxf(technique.damage, 0.01) * technique.damage_per_second * BURN_TICK)
	_vortices.append([technique.duration, center, technique.radius, monster, technique, ground, 0.0, grind])
	vortex_changed.emit(true, center, technique.radius, technique.pull_speed, monster, technique)


func _update_vortices(sim_delta: float) -> void:
	var k: int = 0
	while k < _vortices.size():
		var vortex: Array = _vortices[k]
		vortex[0] -= sim_delta
		if vortex[5] != null or vortex[7] != null:
			vortex[6] += sim_delta
			while vortex[6] >= BURN_TICK:
				vortex[6] -= BURN_TICK
				for part: AttackInfo in [vortex[7], vortex[5]]:
					if part != null:
						area_damage_requested.emit(TechniqueData.Shape.CIRCLE, vortex[1], vortex[1], vortex[2], part)
		if vortex[0] > 0.0:
			k += 1
			continue
		_vortices.remove_at(k)
		vortex_changed.emit(false, vortex[1], vortex[2], 0.0, vortex[3], vortex[4])


## Da collegare al segnale lodged_burst dell'orda: i cristalli conficcati in un
## nemico che cade sono scoppiati.
func on_lodged_burst(point: Vector2, attack: AttackInfo) -> void:
	var color: Color = attack.attack_type.color if attack.attack_type != null else Color.WHITE
	hit_area_shown.emit(TechniqueData.Shape.CIRCLE, point, point, LODGED_BURST_RADIUS, color, TechniqueData.Vfx.BURST, null)


## Da collegare al segnale seek_landed dell'orda: dove è caduto un fulmine di
## Thunderhead con la sua Forma (sul carico scelto, o dove era mandato): lì si
## vede, come gli altri fulmini.
func on_seek_landed(point: Vector2, on_charged: bool, attack: AttackInfo) -> void:
	var technique: TechniqueData = attack.technique
	if technique == null:
		return
	hit_area_shown.emit(TechniqueData.Shape.CIRCLE, point, point, attack.seek_radius, technique.type.color, technique.vfx, technique.vfx_sheet)
	bolt_fell.emit(point, on_charged, point, technique.radius)
# --- Passo M27: Metallo -----------------------------------------------------------

## Ironclad col suo Scambio: finché dura la corazza il domatore cammina più
## piano, di questa quota (0 = come sempre, quando finisce).
signal tamer_slow_changed(fraction: float)

## Tripwire: ogni quanti secondi di gioco un filo guarda se qualcuno lo tocca
## (i nemici si spostano di poco nel frattempo; così costa meno con l'orda).
const WIRE_CHECK_SECONDS: float = 0.05
## Tripwire, solo da vedere: il filo a terra è una fila di piccole tagliole a
## questa distanza (unità); le lame che scattano restano a vista tanto.
const WIRE_DOT_SPACING: float = 0.8
const WIRE_BLADE_SECONDS: float = 0.4

# I fili di Tripwire tesi a terra. Ognuno: [inizio, fine, larghezza, colpo,
# secondi rimasti, tecnica, colore, punti mostrati, secondi al prossimo controllo].
var _wires: Array = []
# Bayonet Charge col suo Finale: gli arrivi che aspettano il mostro. Ognuno:
# [secondi all'arrivo, centro, raggio, colpo (solo stati), colore].
var _stops: Array = []
# Quanto è rallentato adesso il domatore dalla corazza (Ironclad).
var _guard_slow_now: float = 0.0


func _update_metal(sim_delta: float) -> void:
	_update_wires(sim_delta)
	_update_stops(sim_delta)


# Dopo il colpo di lancio di uno scatto (DASH; start: da dove parte, b: dove
# arriva, size: larghezza): i triboli di Bayonet Charge lungo il percorso (la
# sua Scia) e lo stato a chi è attorno all'arrivo (il suo Finale, quando il
# mostro ci arriva). La Scia del gesto (trail_seconds, anche per Battering
# Ram) la posa _air_extras del passo M26.
func _metal_dash_extras(technique: TechniqueData, start: Vector2, b: Vector2, size: float, attack: AttackInfo, _damage_scale: float) -> void:
	if technique.caltrop_seconds > 0.0 and technique.caltrop_damage > 0.0:
		var ground: AttackInfo = attack.with_damage(attack.damage * technique.caltrop_damage * BURN_TICK)
		ground.knockback = 0.0
		ground.knockback_sideways = false
		if not technique.leaves_element_state:
			technique.fill_states(ground, 1.0, true)
		_add_burn([start, b, size, ground, technique.caltrop_seconds, 0.0, technique.type, TechniqueData.Shape.LINE, BURN_TICK], TechniqueData.Vfx.SPIKES)
	if technique.stop_state_radius > 0.0:
		var travel: float = start.distance_to(b) / technique.dash_speed if technique.dash_speed > 0.0 else 0.0
		_stops.append([travel, b, size * technique.stop_state_radius, _state_only(attack, technique), technique.type.color])
		if travel <= 0.0:
			_update_stops(0.0)


func _update_stops(sim_delta: float) -> void:
	var k: int = 0
	while k < _stops.size():
		var stop: Array = _stops[k]
		stop[0] -= sim_delta
		if stop[0] > 0.0:
			k += 1
			continue
		_stops.remove_at(k)
		area_damage_requested.emit(TechniqueData.Shape.CIRCLE, stop[1], stop[1], stop[2], stop[3])
		hit_area_shown.emit(TechniqueData.Shape.CIRCLE, stop[1], stop[1], stop[2], stop[4], TechniqueData.Vfx.SHOCKWAVE, null)


# Caltrops con la Forma della trappola: i centri delle aree più piccole a
# triangolo attorno al punto mirato, come coppie [centro, centro].
static func _split_circle(technique: TechniqueData, origin: Vector2, a: Vector2, size: float) -> PackedVector2Array:
	var pieces: PackedVector2Array = PackedVector2Array()
	for point: Vector2 in technique.strike_points(origin, a, size):
		pieces.append(point)
		pieces.append(point)
	return pieces


## Tripwire: i fili tesi da un lancio da a (il mostro) a b (la fine della
## linea mirata), come coppie [inizio, fine] una dopo l'altra. Un filo solo;
## con la sua Forma due fili lunghi uguali incrociati a metà strada (aperti
## fra loro di wire_cross_degrees); con la Forma della trappola ogni filo è
## diviso in split_strikes fili più corti, uno dopo l'altro, che scattano
## ognuno per conto suo. Lo usano il combattimento e le prove.
static func wire_lines(technique: TechniqueData, a: Vector2, b: Vector2) -> PackedVector2Array:
	var lines: PackedVector2Array = PackedVector2Array()
	if a.distance_squared_to(b) <= 0.0001:
		return lines
	if technique.wire_cross_degrees > 0.0:
		var middle: Vector2 = (a + b) * 0.5
		var half: Vector2 = (b - a) * 0.5
		for side: float in [-0.5, 0.5]:
			var arm: Vector2 = half.rotated(deg_to_rad(technique.wire_cross_degrees) * side)
			lines.append(middle - arm)
			lines.append(middle + arm)
	else:
		lines.append(a)
		lines.append(b)
	if technique.split_strikes < 2:
		return lines
	var split: PackedVector2Array = PackedVector2Array()
	var parts: int = technique.split_strikes
	for k: int in range(0, lines.size(), 2):
		for j: int in parts:
			split.append(lines[k].lerp(lines[k + 1], float(j) / parts))
			split.append(lines[k].lerp(lines[k + 1], float(j + 1) / parts))
	return split


# Tende i fili di un lancio di Tripwire. Oltre max_active lanci a terra
# (contando i fili di un lancio) spariscono i fili più vecchi.
func _lay_wires(technique: TechniqueData, a: Vector2, b: Vector2, width: float, attack: AttackInfo) -> void:
	var lines: PackedVector2Array = wire_lines(technique, a, b)
	if lines.is_empty():
		return
	attack.single_target = false
	var color: Color = technique.type.color
	for k: int in range(0, lines.size(), 2):
		var dots: PackedVector2Array = PackedVector2Array()
		var count: int = maxi(ceili(lines[k].distance_to(lines[k + 1]) / WIRE_DOT_SPACING), 1)
		for j: int in count:
			dots.append(lines[k].lerp(lines[k + 1], (j + 0.5) / count))
		_wires.append([lines[k], lines[k + 1], width, attack, technique.duration, technique, color, dots, 0.0, Horde.NO_ENEMY])
		for dot: Vector2 in dots:
			trap_placed.emit(dot, width * 0.5, technique.duration, color)
	if technique.max_active <= 0:
		return
	var limit: int = technique.max_active * (lines.size() / 2)
	var mine: Array = _wires.filter(func(wire: Array) -> bool: return wire[5] == technique)
	while mine.size() > limit:
		_remove_wire(mine[0])
		_wires.erase(mine[0])
		mine.remove_at(0)
	if horde == null:
		push_warning("Filo senza orda collegata al combattimento: non scatterà.")


func _update_wires(sim_delta: float) -> void:
	var k: int = 0
	while k < _wires.size():
		var wire: Array = _wires[k]
		wire[4] -= sim_delta
		wire[8] -= sim_delta
		var victim: Vector2 = Horde.NO_ENEMY
		if wire[8] <= 0.0 and horde != null:
			victim = wire[9]
			if not victim.is_finite():
				wire[8] = WIRE_CHECK_SECONDS
				victim = _wire_touched(wire[0], wire[1], wire[2])
				# Le lame aspettano un attimo, così ci finiscono sopra anche quelli dietro.
				var wait: float = (wire[5] as TechniqueData).wire_delay
				if victim.is_finite() and wait > 0.0:
					wire[9] = victim
					wire[8] = wait
					wire[4] = maxf(wire[4], wait + 0.1)
					victim = Horde.NO_ENEMY
		if victim.is_finite():
			_wires.remove_at(k)
			_spring_wire(wire, victim)
		elif wire[4] <= 0.0:
			_wires.remove_at(k)
			_remove_wire(wire)
		else:
			k += 1


# Il nemico che tocca il filo da p a q, largo width (NO_ENEMY = nessuno): si
# guarda a passi lunghi width lungo il filo, con la funzione di domanda che
# c'è (nearest_enemy_position), chi ha il centro entro width da un passo.
func _wire_touched(p: Vector2, q: Vector2, width: float) -> Vector2:
	var reach: float = maxf(width, 0.25)
	var steps: int = maxi(ceili(p.distance_to(q) / reach), 1)
	for j: int in steps + 1:
		var found: Vector2 = horde.nearest_enemy_position(p.lerp(q, float(j) / steps), reach)
		if found.is_finite():
			return found
	return Horde.NO_ENEMY


# Il filo scatta: le lame su tutto il filo (il colpo a tutti quelli sulla
# linea), poi sparisce.
func _spring_wire(wire: Array, victim: Vector2) -> void:
	_remove_wire(wire)
	area_damage_requested.emit(TechniqueData.Shape.LINE, wire[0], wire[1], wire[2], wire[3])
	ground_area_started.emit(TechniqueData.Shape.LINE, wire[0], wire[1], wire[2], WIRE_BLADE_SECONDS, wire[6], TechniqueData.Vfx.SPIKES, _move_sheet(wire[3]))
	trap_sprung.emit(victim)


func _remove_wire(wire: Array) -> void:
	for dot: Vector2 in wire[7]:
		trap_removed.emit(dot)


# Ironclad col suo Scambio: quanto è rallentato il domatore (lo si dice solo
# quando cambia).
func _set_guard_slow(fraction: float) -> void:
	fraction = clampf(fraction, 0.0, 0.95)
	if is_equal_approx(fraction, _guard_slow_now):
		return
	_guard_slow_now = fraction
	tamer_slow_changed.emit(fraction)


# --- Passo M28: Corruzione ----------------------------------------------------

# Bloodlust in corso: ogni voce [secondi che restano, danno in più preso dal
# domatore, vita per nemico ucciso alla fine (Finale), nemici uccisi intanto].
var _bloodlusts: Array = []


# I numeri della Corruzione sul colpo di lancio (le copie delle aree a terra
# ereditano il prezzo di Blight).
func _corruption_attack(attack: AttackInfo, technique: TechniqueData) -> void:
	attack.max_hp_share = technique.max_hp_damage
	attack.elite_max_hp_share = technique.elite_max_hp_damage
	attack.life_share_corrupted = technique.life_share_corrupted
	attack.passes_states = technique.passes_states
	attack.haste_fraction = technique.haste_fraction
	attack.haste_seconds = technique.haste_seconds
	attack.chain_source_hit = technique.chain_source_hit


# Al lancio: il prezzo in vita (Wither col suo Scambio; le evocazioni lo
# pagano dal loro sistema) e Bloodlust, che fa prendere più danno al domatore
# finché dura (il danno in più della squadra lo dà la squadra, SQUAD_BOOST).
func _corruption_launch(technique: TechniqueData) -> void:
	if technique.tamer_life_cost > 0.0:
		tamer_life_cost_requested.emit(technique.tamer_life_cost)
	if technique.tamer_damage_taken > 0.0 and technique.duration > 0.0:
		_bloodlusts.append([technique.duration, technique.tamer_damage_taken, technique.kill_heal, 0])
		tamer_vulnerability_changed.emit(_vulnerability())


# Quante volte il danno prende adesso il domatore (i Bloodlust in corso si
# sommano).
func _vulnerability() -> float:
	var extra: float = 0.0
	for lust: Array in _bloodlusts:
		extra += float(lust[1])
	return 1.0 + extra


# I nemici uccisi dalla squadra (un mostro qualunque) contano per ogni
# Bloodlust in corso.
func _count_bloodlust_kills(sources: PackedInt32Array) -> void:
	if _bloodlusts.is_empty():
		return
	var kills: int = 0
	for source: int in sources:
		if source >= 0:
			kills += 1
	for lust: Array in _bloodlusts:
		lust[3] = int(lust[3]) + kills


# Bloodlust scorre col tempo di gioco; quando finisce il domatore torna a
# prendere il danno di sempre e, col Finale, recupera vita per ogni nemico
# ucciso intanto.
func _update_bloodlusts(sim_delta: float) -> void:
	if _bloodlusts.is_empty():
		return
	var ended: bool = false
	var k: int = 0
	while k < _bloodlusts.size():
		var lust: Array = _bloodlusts[k]
		lust[0] = float(lust[0]) - sim_delta
		if float(lust[0]) > 0.0:
			k += 1
			continue
		_bloodlusts.remove_at(k)
		ended = true
		var heal: float = float(lust[2]) * int(lust[3])
		if heal > 0.0:
			tamer_heal_requested.emit(heal)
	if ended:
		tamer_vulnerability_changed.emit(_vulnerability())


## Per le scene di prova: quanti Bloodlust sono in corso e quanti nemici hanno
## contato (lettura sola).
func bloodlust_kills() -> PackedInt32Array:
	var kills: PackedInt32Array = PackedInt32Array()
	for lust: Array in _bloodlusts:
		kills.append(int(lust[3]))
	return kills


# --- Passo M33a: le nubi di Vapore e le tempeste di sabbia ----------------------
# Le reazioni del passo M33a che lasciano qualcosa sul campo: la nube di
# Vapore (ferma) e la Tempesta di sabbia (un vortice che si sposta da solo).
# Le tiene il combattimento e le manda all'orda coi due segnali qui sotto;
# l'albero delle Radici si vede a terra (l'albero vero è il nemico, nell'orda).

## Le nubi di Vapore a terra (elenchi vuoti = nessuna): centro, raggio, quanto
## veloci ci vagano dentro i nemici (quota della loro velocità) e quanto
## girano (radianti al secondo di gioco). Parte quando una nube nasce o finisce.
signal vapor_clouds_changed(centers: PackedVector2Array, radii: PackedFloat32Array, wander_speeds: PackedFloat32Array, wander_turns: PackedFloat32Array)
## Le tempeste di sabbia (elenchi vuoti = nessuna): dove sono adesso, raggio e
## velocità con cui tirano. Parte a ogni frame finché ce n'è una (si spostano),
## e una volta con elenchi vuoti quando finisce l'ultima.
signal sandstorms_changed(centers: PackedVector2Array, radii: PackedFloat32Array, pull_speeds: PackedFloat32Array)

var _clouds: Array = []  # [secondi, centro, raggio, velocità del vagare, giro, durata piena, colore]
var _storms: Array = []  # [secondi, centro, direzione, raggio, tira, passo, curva, sbuffo, ogni quanto, colore, durata piena]


# Una reazione del passo M33a: nasce la nube, la tempesta o l'albero (che si
# vede), al centro dei nemici che hanno reagito.
func _m33a_on_reaction(reaction: ReactionData, positions: PackedVector2Array) -> void:
	if positions.is_empty():
		return
	var center: Vector2 = Vector2.ZERO
	for point: Vector2 in positions:
		center += point
	center /= positions.size()
	var element: TypeData = reaction.area_color_element if reaction.area_color_element != null else reaction.element_a
	if reaction.fog_seconds > 0.0 and reaction.fog_radius > 0.0:
		_clouds.append([reaction.fog_seconds, center, reaction.fog_radius, reaction.fog_wander_speed, deg_to_rad(reaction.fog_wander_turn_degrees), reaction.fog_seconds, element.color])
		ground_area_started.emit(TechniqueData.Shape.CIRCLE, center, center, reaction.fog_radius, reaction.fog_seconds, element.color, TechniqueData.Vfx.CRACKS, null)
		_emit_clouds()
	if reaction.storm_seconds > 0.0 and reaction.storm_radius > 0.0:
		# Parte lontano dal domatore (verso dove sono i nemici).
		var away: Vector2 = center - _tamer_pos
		var direction: Vector2 = away.normalized() if away.length_squared() > 0.0001 else Vector2.RIGHT
		_storms.append([reaction.storm_seconds, center, direction, reaction.storm_radius, reaction.storm_pull_speed, reaction.storm_move_speed, deg_to_rad(reaction.storm_turn_degrees), 0.0, reaction.storm_puff_seconds, element.color, reaction.storm_seconds])
	if reaction.tree_seconds > 0.0 and reaction.tree_view_radius > 0.0:
		for point: Vector2 in positions:
			ground_area_started.emit(TechniqueData.Shape.CIRCLE, point, point, reaction.tree_view_radius, reaction.tree_seconds, element.color, TechniqueData.Vfx.SPIKES, null)


# Le nubi finiscono, le tempeste si spostano (curvando piano) e lasciano uno
# sbuffo di sabbia ogni tanto.
func _update_m33a(sim_delta: float) -> void:
	if not _clouds.is_empty():
		var gone: bool = false
		var k: int = 0
		while k < _clouds.size():
			_clouds[k][0] = float(_clouds[k][0]) - sim_delta
			if float(_clouds[k][0]) <= 0.0:
				_clouds.remove_at(k)
				gone = true
			else:
				k += 1
		if gone:
			_emit_clouds()
	if _storms.is_empty():
		return
	var centers: PackedVector2Array = PackedVector2Array()
	var radii: PackedFloat32Array = PackedFloat32Array()
	var pulls: PackedFloat32Array = PackedFloat32Array()
	var s: int = 0
	while s < _storms.size():
		var storm: Array = _storms[s]
		storm[0] = float(storm[0]) - sim_delta
		if float(storm[0]) <= 0.0:
			_storms.remove_at(s)
			continue
		storm[2] = (storm[2] as Vector2).rotated(float(storm[6]) * sim_delta)
		storm[1] = (storm[1] as Vector2) + (storm[2] as Vector2) * float(storm[5]) * sim_delta
		storm[7] = float(storm[7]) - sim_delta
		if float(storm[7]) <= 0.0 and float(storm[8]) > 0.0:
			storm[7] = float(storm[8])
			hit_area_shown.emit(TechniqueData.Shape.CIRCLE, storm[1], storm[1], storm[3], storm[9], TechniqueData.Vfx.CRACKS, null)
		centers.append(storm[1])
		radii.append(storm[3])
		pulls.append(storm[4])
		s += 1
	sandstorms_changed.emit(centers, radii, pulls)


# Rigoglio (passo M33b) anche sulle nubi di Vapore e sulle tempeste di sabbia
# che toccano il cerchio: ricominciano con la durata piena.
func _m33a_renew_near(points: PackedVector2Array, reach: float) -> void:
	for cloud: Array in _clouds:
		if _touches(points, reach, TechniqueData.Shape.CIRCLE, cloud[1], cloud[1], cloud[2]):
			cloud[0] = cloud[5]
			ground_area_started.emit(TechniqueData.Shape.CIRCLE, cloud[1], cloud[1], cloud[2], cloud[5], cloud[6], TechniqueData.Vfx.CRACKS, null)
	for storm: Array in _storms:
		if _touches(points, reach, TechniqueData.Shape.CIRCLE, storm[1], storm[1], storm[3]):
			storm[0] = storm[10]


func _emit_clouds() -> void:
	var centers: PackedVector2Array = PackedVector2Array()
	var radii: PackedFloat32Array = PackedFloat32Array()
	var speeds: PackedFloat32Array = PackedFloat32Array()
	var turns: PackedFloat32Array = PackedFloat32Array()
	for cloud: Array in _clouds:
		centers.append(cloud[1])
		radii.append(cloud[2])
		speeds.append(cloud[3])
		turns.append(cloud[4])
	vapor_clouds_changed.emit(centers, radii, speeds, turns)


## Per le scene di prova: quante nubi di Vapore e quante tempeste ci sono, e
## dove sono le tempeste (lettura sola).
func m33a_cloud_count() -> int:
	return _clouds.size()


func m33a_storm_centers() -> PackedVector2Array:
	var centers: PackedVector2Array = PackedVector2Array()
	for storm: Array in _storms:
		centers.append(storm[1])
	return centers
# --- Passo M34: le reazioni della Corruzione --------------------------------

## Escrescenza: l'area della reazione ferisce anche il domatore che ci passa
## (da collegare a take_damage del domatore, come tamer_hit dell'orda).
signal reaction_tamer_hit(damage: float)

# Le aree delle reazioni che crescono o feriscono il domatore:
# [voce di _burns, danno di partenza, età, crescita, danno al domatore per
#  scatto, ogni quanto, tempo allo scatto, secondi che restavano].
# Si guarda la voce del terreno stessa: se Rigoglio (passo M33b) la fa
# ricominciare con la durata piena, anche la crescita riparte da capo.
var _growing_areas: Array = []


# L'area di una reazione appena posata (Escrescenza, l'ultima voce di _burns):
# se cresce o ferisce il domatore, la si segue. Il colpo dello scatto è lo
# stesso oggetto che usa il terreno: cambiarne il danno cambia gli scatti.
func _m34_area(reaction: ReactionData, area: AttackInfo, _center: Vector2, tick: float) -> void:
	if reaction.area_damage_growth <= 0.0 and reaction.area_tamer_damage_per_second <= 0.0:
		return
	if _burns.is_empty() or not is_same(_burns[_burns.size() - 1][3], area):
		return
	var burn: Array = _burns[_burns.size() - 1]
	_growing_areas.append([burn, area.damage, 0.0, reaction.area_damage_growth, reaction.area_tamer_damage_per_second * tick, tick, tick, burn[4]])


func _update_m34(sim_delta: float) -> void:
	var k: int = 0
	while k < _growing_areas.size():
		var grow: Array = _growing_areas[k]
		var burn: Array = grow[0]
		var left: float = burn[4]
		if left <= 0.0:
			_growing_areas.remove_at(k)
			continue
		# Ricominciata con la durata piena (Rigoglio): cresce di nuovo da capo.
		if left > (grow[7] as float) + 0.0001:
			grow[2] = 0.0
			grow[6] = grow[5]
		grow[2] += sim_delta
		grow[7] = left - sim_delta  # quanto resterà dopo gli scatti di questo frame
		var full: float = burn[9] if burn.size() > 9 else burn[4]
		var share: float = clampf((grow[2] as float) / maxf(full, 0.0001), 0.0, 1.0)
		var factor: float = 1.0 + (grow[3] as float) * share
		(burn[3] as AttackInfo).damage = (grow[1] as float) * factor
		# Il domatore dentro l'area: un colpo a ogni scatto (cresce con l'area).
		grow[6] -= sim_delta
		while (grow[6] as float) <= 0.0 and (grow[2] as float) <= full:
			grow[6] += grow[5]
			var radius: float = burn[2]
			if (grow[4] as float) > 0.0 and _tamer_pos.distance_squared_to(burn[0]) <= radius * radius:
				reaction_tamer_hit.emit((grow[4] as float) * factor)
		k += 1


# --- Passo M33b: le reazioni che passano dal combattimento --------------------

## Filone: le zone dove i nemici uccisi danno più esperienza, ogni volta che
## cambiano (una nasce o finisce): centro, raggio e quante volte l'esperienza
## (elenchi vuoti = nessuna). Le ricevono Progressione e Livelli dei mostri,
## che guardano dove muore ogni nemico (enemies_defeated_by dell'orda).
signal xp_zones_changed(centers: PackedVector2Array, radii: PackedFloat32Array, multipliers: PackedFloat32Array)

# Risacca: le tecniche che tornano. Ogni voce: [secondi che mancano, forma,
# a, b, misura, colpo, colore].
var _echoes: Array = []
# Filone: le zone. Ogni voce: [centro, raggio, secondi rimasti, quante volte
# l'esperienza].
var _xp_zones: Array = []


## Da collegare al segnale reaction_area_echoed dell'orda: Vampata (l'area del
## colpo di lancio si allarga e colpisce subito) e Risacca (la stessa area
## colpisce di nuovo un attimo dopo, gratis). I colpi nuovi sono della stessa
## tecnica e dello stesso mostro, ma non fanno reagire (niente catene di
## reazioni) e non contano come colpo di lancio.
func on_reaction_area_echoed(reaction: ReactionData, shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo) -> void:
	if reaction.blaze_area_bonus > 0.0:
		_blaze(reaction, shape, a, b, size, attack)
	if reaction.echo_delay_seconds > 0.0:
		var again: AttackInfo = attack.with_damage(attack.damage * reaction.echo_damage_share)
		again.inner_radius = attack.inner_radius
		var color: Color = attack.attack_type.color if attack.attack_type != null else reaction.element_a.color
		_echoes.append([reaction.echo_delay_seconds, shape, a, b, size, again, color])


# Vampata: l'area più grande di blaze_area_bonus. Il cerchio prende solo
# l'anello nuovo (chi era già dentro ha preso il colpo); linea e cono si
# allungano (la linea anche più larga) e colpiscono di nuovo tutta l'area.
func _blaze(reaction: ReactionData, shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo) -> void:
	var grow: float = 1.0 + reaction.blaze_area_bonus
	var blaze: AttackInfo = attack.with_damage(attack.damage * reaction.blaze_damage_share)
	var far: Vector2 = a + (b - a) * grow
	var wide: float = size
	match shape:
		TechniqueData.Shape.CIRCLE:
			far = b
			wide = size * grow
			blaze.inner_radius = size
		TechniqueData.Shape.LINE:
			wide = size * grow
	area_damage_requested.emit(shape, a, far, wide, blaze)
	hit_area_shown.emit(shape, a, far, wide, reaction.element_a.color, attack.vfx if attack.vfx != TechniqueData.Vfx.AUTO else TechniqueData.Vfx.BURST, attack.vfx_sheet)


# Filone e Rigoglio, quando la reazione scatta (positions: chi ha reagito).
func _m33b_reaction(reaction: ReactionData, positions: PackedVector2Array) -> void:
	if positions.is_empty():
		return
	if reaction.xp_zone_seconds > 0.0 and reaction.xp_zone_radius > 0.0 and reaction.xp_zone_multiplier > 0.0:
		var center: Vector2 = Vector2.ZERO
		for point: Vector2 in positions:
			center += point
		center /= positions.size()
		_xp_zones.append([center, reaction.xp_zone_radius, reaction.xp_zone_seconds, reaction.xp_zone_multiplier])
		var element: TypeData = reaction.area_color_element if reaction.area_color_element != null else reaction.element_a
		ground_area_started.emit(TechniqueData.Shape.CIRCLE, center, center, reaction.xp_zone_radius, reaction.xp_zone_seconds, element.color, reaction.area_vfx, null)
		_emit_xp_zones()
	if reaction.renew_radius > 0.0:
		_renew_near(positions, reaction.renew_radius)
		for point: Vector2 in positions.slice(0, MAX_TERROR_SHOWN):
			hit_area_shown.emit(TechniqueData.Shape.CIRCLE, point, point, reaction.renew_radius, reaction.element_a.color, TechniqueData.Vfx.SHOCKWAVE, null)


# Rigoglio: le aree a terra (anche i rovi e quelle che cambiano) e le
# trappole che toccano il cerchio di raggio reach attorno a uno dei punti
# ricominciano con la durata piena (le aree che crescono ripartono piccole).
# Le evocazioni le rinnova il loro sistema (SummonSystem.on_reactions_triggered).
func _renew_near(points: PackedVector2Array, reach: float) -> void:
	var bramble_burns: Array = []
	for bramble: Bramble in _brambles:
		bramble_burns.append(bramble.burn)
		var burn: Array = bramble.burn
		if float(burn[4]) > 0.0 and _touches(points, reach, burn[7], burn[0], burn[1], burn[2]):
			burn[4] = burn[9]
			var color: Color = _color_of(burn)
			if bramble_grown.get_connections().is_empty():
				ground_area_started.emit(burn[7], burn[0], burn[1], burn[2], burn[4], color, burn[10], burn[11])
			else:
				bramble_grown.emit(bramble.id, burn[7], burn[0], burn[1], burn[2], bramble.level, bramble.data.bramble_growth_steps, burn[4], color)
	for burn: Array in _burns:
		if burn.size() < 12 or float(burn[4]) <= 0.0 or bramble_burns.any(func(other: Array) -> bool: return is_same(other, burn)):
			continue
		if _touches(points, reach, burn[7], burn[0], burn[1], burn[2]):
			burn[4] = burn[9]
			var element: TypeData = burn[6]
			ground_area_started.emit(burn[7], burn[0], burn[1], burn[2], burn[4], element.color if element != null else Color.WHITE, burn[10], burn[11])
	for area: LivingArea in _living:
		if _touches(points, reach, area.shape, area.a, area.b, area.size):
			area.left = area.total
			area.shown = area.start_a.distance_to(area.start_b) if area.shape == TechniqueData.Shape.LINE else area.start_size
			if area.monster < 0 and not area.follows_tamer and area.catch_growth <= 0.0:
				ground_area_started.emit(area.shape, area.start_a, area.start_b, area.start_size, area.total, area.element.color if area.element != null else Color.WHITE, area.vfx, area.sheet)
	for trap: Array in _traps:
		var technique: TechniqueData = trap[4]
		if _touches(points, reach, TechniqueData.Shape.CIRCLE, trap[0], trap[0], trap[1]):
			trap[3] = technique.duration
			trap_removed.emit(trap[0])
			trap_placed.emit(trap[0], trap[1], technique.duration, trap[5])
	_m33a_renew_near(points, reach)  # Passo M33a: nubi di Vapore e tempeste


# Se l'area (forma e misure come area_damage_requested) tocca il cerchio di
# raggio reach attorno a uno dei punti. Il cono si guarda come la sua linea.
static func _touches(points: PackedVector2Array, reach: float, shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float) -> bool:
	var margin: float = size if shape == TechniqueData.Shape.CIRCLE else (size * 0.5 if shape == TechniqueData.Shape.LINE else 0.0)
	for point: Vector2 in points:
		var closest: Vector2 = Geometry2D.get_closest_point_to_segment(point, a, b)
		if point.distance_to(closest) - margin <= reach:
			return true
	return false


# Risacca e Filone scorrono col tempo di gioco.
func _update_m33b(sim_delta: float) -> void:
	var k: int = 0
	while k < _echoes.size():
		var echo: Array = _echoes[k]
		echo[0] = float(echo[0]) - sim_delta
		if float(echo[0]) > 0.0:
			k += 1
			continue
		_echoes.remove_at(k)
		var attack: AttackInfo = echo[5]
		area_damage_requested.emit(echo[1], echo[2], echo[3], echo[4], attack)
		hit_area_shown.emit(echo[1], echo[2], echo[3], echo[4], echo[6], attack.vfx if attack.vfx != TechniqueData.Vfx.AUTO else TechniqueData.Vfx.WAVES, attack.vfx_sheet)
	var ended: bool = false
	k = 0
	while k < _xp_zones.size():
		var zone: Array = _xp_zones[k]
		zone[2] = float(zone[2]) - sim_delta
		if float(zone[2]) > 0.0:
			k += 1
			continue
		_xp_zones.remove_at(k)
		ended = true
	if ended:
		_emit_xp_zones()


func _emit_xp_zones() -> void:
	var centers: PackedVector2Array = PackedVector2Array()
	var radii: PackedFloat32Array = PackedFloat32Array()
	var multipliers: PackedFloat32Array = PackedFloat32Array()
	for zone: Array in _xp_zones:
		centers.append(zone[0])
		radii.append(zone[1])
		multipliers.append(zone[3])
	xp_zones_changed.emit(centers, radii, multipliers)
