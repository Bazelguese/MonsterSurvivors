class_name PassiveData
extends Resource
## Una passiva di un mostro: un effetto sempre acceso, che non si lancia e non è
## una statistica. Ogni stadio di un mostro ne offre 2 fra cui scegliere (vedi
## DESIGN.md, "I mostri"); il mostro ne ha una sola attiva alla volta. Prende
## il posto del vecchio tratto firma. La applicano i sistemi che la riguardano
## (Squadra, Combattimento, Orda), che la ricevono col segnale passives_changed
## della Squadra.

## Che cosa fa. Fra parentesi i numeri che usa (gli altri restano a 0).
## NONE: niente (passiva non ancora programmata).
## DUELIST: Duellista (furetto). Se la sua tecnica è la prima della raffica
## uscita dalla coda del Focus, fa +bonus di danno.
## FIRE_STEPS: Passo ardente (furetto). Ogni scatto delle sue tecniche (e il
## balzo di Flèche) lascia lungo il percorso una scia di fuoco larga width,
## col danno al secondo e la bruciatura della tecnica, che dura quanto il suo
## fuoco. Dal passo M12 non fa più durare di più il fuoco delle tecniche
## (Davide, 2026-12-04: era lo stesso schema di Fiamma purificatrice).
## STUNNED_TAKE_MORE: Veleno urticante (medusa). I nemici storditi prendono
## +bonus di danno da tutto.
## CROWD_PULSE: Occhio vigile (medusa). L'attacco base parte più spesso: +bonus
## di velocità d'attacco per ogni nemico entro radius dal domatore, contati
## fino a count.
## CLUSTER_SPIKES: Spuntoni a grappolo (talpa). Ogni every Spuntoni, l'ultimo
## spunta sotto count nemici (i più vicini a tiro) invece che sotto uno.
## LOOSE_GROUND: Terreno franoso (talpa). Dove colpisce lo Spuntone resta per
## seconds secondi terra smossa (grande come lo Spuntone) che rallenta chi ci
## sta sopra: toglie slow_fraction della velocità, rinnovata ogni interval
## secondi per slow_seconds.
## WEAKENING_THORNS: Spine velenose (lumaca). Chi è punto dai rovi della scia
## resta indebolito per seconds secondi: fa bonus di danno in meno al domatore
## (0.2 = -20%).
## LONG_TRAIL: Scia lunga (lumaca). I rovi della scia durano multiplier volte tanto.
## FAR_AIM: Mira lontana (colibrì). I colpi fanno fino a +bonus di danno in più
## quanto più il bersaglio è lontano (tutto il bonus alla gittata massima).
## PREY: Preda (colibrì). Ogni colpo sullo stesso nemico fa +bonus in più del
## precedente, fino a count volte (poi resta lì); su un nemico nuovo riparte
## da zero. Vale per aghi e tecniche; il conto lo tiene l'orda, nemico per nemico.
## EXTRA_BOUNCE: Salto in più (lemure). Il colpo che rimbalza salta count volte in più.
## HIGH_VOLTAGE: Voltaggio elevato (lemure). La batteria piena dà il Focus ma
## resta piena; la prossima tecnica del mostro la svuota, fa +bonus di danno e
## la sua ricarica dura +cooldown_increase di più.
## MORE_TRAPS: Più tagliole (tartaruga). Le sue trappole a terra possono essere
## count in più.
## SPIKED_SHELL: Guscio a punte (tartaruga) e Pelo statico (lemure). Ogni
## interval secondi i nemici entro radius da lei prendono damage di danno
## (segue la Potenza); se nessuno è vicino, riprova poco dopo.
## BOTTOMLESS_STOMACH: Stomaco senza fondo (tasso, dal passo M17 al posto di
## Fame, stesso numero). La fame (MonsterData.hunger_max) sale col tempo
## multiplier volte più in fretta (2 = il doppio): più danno, ma esce prima
## dalla sua zona.
## THRILL: Brivido (tasso). I suoi graffi (attacco base) fanno +bonus di danno
## ai nemici terrorizzati.
## Stadi 2 e 3 (in fondo, per non cambiare i numeri di quelle sopra):
## LIVE_EMBER: Brace viva (furetto, dal passo M12 al posto di Impeto
## ardente, che si sovrapponeva all'ardore). L'ardore non scende mai sotto
## floor_fraction del massimo (0.5 = metà): né spegnendosi da fermo né quando
## Flèche lo consuma; scelta la passiva, sale subito almeno lì.
## ETERNAL_BURN: Fiamma purificatrice (furetto). La bruciatura dei suoi colpi
## non scade più: i nemici bruciano fino alla morte.
## HEROIC_MOMENT: Momento eroico (furetto). Se la sua tecnica è la count-esima
## della raffica uscita dalla coda del Focus (3 = la terza), fa +bonus di danno
## e la sua area è +area_bonus più grande.
## PUNISHMENT: Punizione (furetto). Quando una sua bruciatura finisce su un
## nemico (scaduta, o il nemico muore mentre brucia), il nemico e chi gli sta
## entro radius prendono bonus della sua vita massima come danno (0.1 = 10%);
## se quel nemico è un élite, elite_bonus (0.05 = 5%).
## MATERNAL_RUSH: Fare materno (medusa). Quando il domatore perde HP, il mostro
## scatta alla velocità speed (segue la Velocità di movimento) verso il nemico
## più vicino al domatore e colpisce chi incontra lungo la strada (una linea
## larga width, che segue l'Area; danno damage, che segue la Potenza). Al
## massimo una volta ogni interval secondi di gioco.
## BUDDING: Gemmazione (medusa). Ogni interval secondi lascia dov'è una sfera
## che dura seconds secondi: ogni pulse_interval secondi pulsa e rallenta i
## nemici entro radius (toglie slow_fraction della velocità per slow_seconds);
## quando finisce scoppia e li stordisce per stun_seconds, una volta sola.
## FAST_RETURN: Ritorno veloce (medusa, dal passo M18 al posto di Acqua
## viva, che era uno schema comune). Quando torna polipo per salvare il
## domatore (la medusa immortale, MonsterData.rescue_from_stage), ricresce
## multiplier volte più in fretta (2 = rifà le condizioni dell'evoluzione in
## metà del tempo: si moltiplica con MonsterData.regrowth_factor).
## WATER_MISTRESS: Vento che resta (colibrì; era anche Padrona dell'acqua
## della medusa, tolta col passo M18). Il segno che lasciano i suoi colpi dura
## multiplier volte tanto.
## RESURFACE: Riemersione (talpa). Ogni volta che esce dal terreno (col
## movimento sottoterra, con lo Spuntone o con la Trivella) fa uno Spuntone attorno a sé: un
## cerchio di raggio radius (segue l'Area) col colpo dell'attacco base.
## QUICK_DIG: Scavo rapido (talpa). Ogni nemico colpito dalla sua Trivella
## (tecnica BURROW) toglie seconds secondi alla ricarica di tutte le sue
## tecniche; contano al massimo count nemici per colpo.
## OPEN_EYES: Occhi aperti (talpa). Lo Spuntone colpisce il nemico con più vita
## dentro il suo raggio invece del più vicino (strongest_enemy_position
## dell'orda); +bonus di danno sugli élite (0.5 = +50%).
## DEEP_TUNNELS: Gallerie profonde (talpa, dal passo M14 al posto di Schegge,
## che potenziava Crystal Shower, ora di catalogo; stesso numero). Sotto terra
## la carica (MonsterData.burrow_charge_max) cresce multiplier volte più in
## fretta (2 = il doppio).
## DEEP_ROOTS: Radici profonde (lumaca). I nemici sui suoi rovi (punti dai
## suoi rovi, scia o Campo di rovi o rovi del Frond Fan, negli ultimi interval
## secondi di gioco) che le sue tecniche spingono via restano invece inchiodati
## sul posto per seconds secondi. Dal passo M16 non basta più essere
## indeboliti da un suo colpo qualunque (il Frond Fan indebolisce ma non è un rovo).
## THORN_FLOWERS: Fiori di spine (lumaca, dal passo M16 al posto di Corsa
## verde, stesso numero). Quando i suoi rovi arrivano al massimo (una volta
## per gruppo: un lancio, o un tratto di scia, vedi CombatSystem) lì sbuccia un
## fiore, che resta seconds secondi di gioco (al massimo count fiori insieme:
## il più vecchio sparisce). Il primo nemico che arriva entro width dal fiore
## lo fa scoppiare: una pioggia di spine che colpisce i nemici entro radius
## con damage di danno (Natura, della lumaca).
## LIFE_SAP: Linfa vitale (lumaca). Per ogni nemico che muore sui suoi rovi
## (scia, Campo di rovi, cerchi di Semi) il domatore recupera heal_fraction
## dei suoi HP massimi.
## SEEDS: Semi (lumaca). Dove un nemico muore sui suoi rovi nasce un cerchio
## di rovi di raggio radius che resta seconds secondi e punge chi ci sta
## sopra ogni interval secondi con damage di danno; al massimo count cerchi
## insieme.
## TAILWIND: Vento in poppa (colibrì). Lui e gli altri mostri della squadra
## della sua stessa zona (il Perimetro) hanno +bonus di velocità di movimento
## (anche negli scatti delle tecniche).
## FORMATION: In formazione (colibrì). Quando un altro mostro della squadra fa
## uno scatto con una tecnica (scatti, balzi e Trivella: le tecniche che lo
## spostano), il mostro scatta alla velocità speed (segue la Velocità di
## movimento) sul nemico più vicino al punto d'arrivo dell'alleato, entro
## radius da lì; arrivato, lo attacca con il suo attacco base (la Raffica) e
## resta lì finché la Raffica finisce, poi torna al suo posto nella zona. Al
## massimo una volta ogni interval secondi di gioco.
## TURBINE: Turbine (colibrì, dal passo M13 al posto di Occhio del ciclone,
## che allungava la Tempesta di aghi, ora di catalogo). Con il battito al
## massimo ogni Raffica (attacco base) spara count aghi in più.
## SHARED_CHARGE: Carica condivisa (lemure). Quando la sua batteria si svuota,
## gli altri mostri della squadra hanno +bonus di Potenza (più danno da
## attacco base e tecniche) per seconds secondi di gioco.
## DISCHARGE: Scarico continuo (lemure). Ogni interval secondi di gioco
## scarica attorno a sé un cerchio di raggio radius (segue l'Area) che fa
## damage di danno (segue la Potenza), anche se non c'è nessuno vicino.
## STORM_EYE: Occhio della tempesta (lemure). La batteria piena dà il Focus e
## resta piena (come con Voltaggio elevato, ma nessuna tecnica la svuota da
## sola: solo Blow a Fuse); finché resta piena gli altri mostri della squadra
## hanno +bonus di Velocità d'attacco (dal passo M11; prima valeva durante
## Thunderhead).
## TRAP_LURE: Esca nelle tagliole (tartaruga, dal passo M15 al posto di
## Carica e tagliola, stesso numero). Ogni sua tagliola a terra (non i funghi
## che scoppiano) attira un poco i nemici entro radius: invece che verso il
## domatore camminano verso la tagliola, alla loro velocità, come verso una
## piccola esca (non li mette all'amo: lo fa la tagliola quando scatta).
## WIDE_TRAP: Tagliola ampia (tartaruga). Quando una sua tagliola scatta,
## afferra tutti i nemici entro radius dal centro della tagliola (almeno il
## raggio della tagliola), non uno solo: tutti prendono il colpo e restano
## inchiodati.
## PANIC: Panico (tartaruga). I nemici terrorizzati prendono +bonus di danno da
## tutto (da tutta la squadra), finché sono terrorizzati.
## FINAL_STOMP: Pestone finale (tartaruga). Quando la sua Luce esca (movimento
## LURE_LIGHT) si spegne, stordisce per stun_seconds i nemici entro radius da
## lei (segue l'Area). Niente danno.
## DEVOUR: Divorare (tasso). Ogni nemico corrotto ucciso da
## lui (qualunque colpo) gli dà +bonus di Velocità d'attacco (graffi più
## veloci) per seconds secondi di gioco; ogni uccisione è un potenziamento a
## sé, che si moltiplica con gli altri, al massimo count insieme (con uno in
## più si rinnova quello che finisce prima).
## CORRUPT_DROOL: Bava corrotta (tasso, dal passo M17 al posto di Sangue
## cattivo, stesso numero). Quando è molto affamato (dalla soglia della caccia,
## MonsterData.hunger_hunt_share, in su) i suoi graffi (attacco base, anche il
## Morso mostruoso) lasciano anche il corrotto, per multiplier volte i secondi
## del corrotto della Corruzione (TypeData.state_seconds).
## MONSTROUS_BITE: Morso mostruoso (tasso). Dopo every graffi del suo attacco
## base, il colpo dopo è un morso: un cono davanti a lui verso il nemico più
## vicino, lungo radius (segue l'Area) e aperto angle_degrees, con
## damage_fraction volte il danno di un graffio.
## STRIPE_EYES: Occhi sulle strisce (tasso, dal passo M17 al posto di
## Ruggito, stesso numero). Quando usa Third Eye (la mossa a cono che fa
## salire la fame, TechniqueData.hunger_gain) si aprono anche gli occhi sulle
## strisce: il cono diventa un cerchio tutto attorno a lui, grande quanto la
## gittata del cono.
## EMBRACE: Abbraccio (medusa, dal passo M18 al posto di Padrona dell'acqua).
## Quando torna polipo per salvare il domatore, per seconds secondi di gioco
## lo avvolge e nessun nemico può colpirlo.
enum Effect { NONE, DUELIST, FIRE_STEPS, STUNNED_TAKE_MORE, CROWD_PULSE, CLUSTER_SPIKES, LOOSE_GROUND, WEAKENING_THORNS, LONG_TRAIL, FAR_AIM, PREY, EXTRA_BOUNCE, HIGH_VOLTAGE, MORE_TRAPS, SPIKED_SHELL, BOTTOMLESS_STOMACH, THRILL, LIVE_EMBER, ETERNAL_BURN, HEROIC_MOMENT, PUNISHMENT, MATERNAL_RUSH, BUDDING, FAST_RETURN, WATER_MISTRESS, RESURFACE, QUICK_DIG, OPEN_EYES, DEEP_TUNNELS, DEEP_ROOTS, THORN_FLOWERS, LIFE_SAP, SEEDS, TAILWIND, FORMATION, TURBINE, SHARED_CHARGE, DISCHARGE, STORM_EYE, TRAP_LURE, WIDE_TRAP, PANIC, FINAL_STOMP, DEVOUR, CORRUPT_DROOL, MONSTROUS_BITE, STRIPE_EYES, EMBRACE }

@export var display_name: String = ""
## La frase che si legge quando si sceglie la passiva.
@export_multiline var description: String = ""
## Da quale stadio fa effetto (1 = subito): prima le manca la mossa o il movimento che usa.
## Serve solo a chi la può prendere prima del suo stadio (la creatura rara della brughiera).
@export_range(1, 3) var works_from_stage: int = 1

@export_group("Effetto")
@export var effect: Effect = Effect.NONE
## Danno in più, come quota (0.3 = +30%).
@export var bonus: float = 0.0
## Per quanto si moltiplica una durata (2 = il doppio).
@export var multiplier: float = 1.0
## Quanti (nemici, salti, trappole...).
@export var count: int = 0
## Ogni quanti (Spuntoni).
@export var every: int = 0
## Secondi di gioco che dura l'effetto.
@export var seconds: float = 0.0
## Ogni quanti secondi di gioco si ripete.
@export var interval: float = 0.0
## Raggio, in unità.
@export var radius: float = 0.0
## Larghezza, in unità.
@export var width: float = 0.0
## Apertura di un cono, in gradi (Morso mostruoso).
@export var angle_degrees: float = 0.0
## Danno di un colpo.
@export var damage: float = 0.0
## Rallentamento: quota di velocità tolta (0.4 = il 40%) e per quanti secondi.
@export var slow_fraction: float = 0.0
@export var slow_seconds: float = 0.0
## Quanto più lunga diventa una ricarica (0.5 = +50%).
@export var cooldown_increase: float = 0.0
## Portata in più, come quota (0.3 = +30%).
@export var reach_bonus: float = 0.0
## Area in più, come quota (0.3 = +30%): raggio, larghezza o apertura.
@export var area_bonus: float = 0.0
## Velocità di uno scatto, in unità al secondo.
@export var speed: float = 0.0
## Ogni quanti secondi di gioco pulsa (Gemmazione).
@export var pulse_interval: float = 0.0
## Per quanti secondi di gioco stordisce.
@export var stun_seconds: float = 0.0
## Quota degli HP massimi del domatore che recupera (0.01 = 1%).
@export var heal_fraction: float = 0.0
## Quota del danno di un colpo (0.5 = metà): quanto fanno le schegge.
@export var damage_fraction: float = 0.0
## Quota del massimo sotto cui una carica non scende (Brace viva: 0.5 = metà).
@export var floor_fraction: float = 0.0
## Quota usata al posto di bonus quando il nemico è un élite (Punizione: 0.05
## = 5% della vita massima). 0 = gli élite come gli altri.
@export var elite_bonus: float = 0.0

@export_group("Aspetto")
## Come si vedono i colpi ad area della passiva (Guscio a punte, Pelo statico,
## Scarico continuo): una variante (vedi TechniqueData.Vfx; AUTO = quella
## solita della passiva) o un effetto preciso della libreria di AttackEffects.
## Non cambia il gioco.
@export var vfx: TechniqueData.Vfx = TechniqueData.Vfx.AUTO
@export var vfx_sheet: VfxSheet
