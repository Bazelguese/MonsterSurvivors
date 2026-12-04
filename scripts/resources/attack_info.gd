class_name AttackInfo
extends RefCounted
## Tutto quello che serve a sapere di un colpo per applicarlo ai nemici.
## Lo preparano il combattimento e la squadra e lo riceve l'orda insieme
## all'area colpita (o il colpo che vola, con hit_first_enemy).

## Autore del colpo (source): lo slot del mostro (0, 1, 2) oppure uno di questi.
## Nessuno: colpi senza autore (scene di prova, effetti dei sistemi).
const SOURCE_NONE: int = -1
## Tutta la squadra: l'All-Out (l'esperienza si divide fra i mostri).
const SOURCE_SQUAD: int = -2

## Danno prima di debolezze e altri moltiplicatori.
var damage: float = 0.0
## Tipo del colpo: decide chi è debole.
var attack_type: TypeData
## Se può mandare a terra chi è debole. Vero per le tecniche, falso per gli
## attacchi base.
var can_knock_down: bool = false
## Moltiplicatore del danno sui nemici già a terra (Eruzione: 2).
var downed_multiplier: float = 1.0
## Di quante unità respinge i nemici colpiti, lontano dall'origine dell'area
## (0 = non respinge).
var knockback: float = 0.0
## Per una linea: la spinta va di lato, via dalla linea, invece che lontano
## dal suo inizio (lo scatto di Battering Ram spinge da parte chi incontra).
var knockback_sideways: bool = false
## Rallenta i nemici colpiti: quota di velocità tolta (0.3 = il 30%) e durata
## in secondi di gioco (0 = non rallenta).
var slow_fraction: float = 0.0
var slow_seconds: float = 0.0
## Per quanti secondi di gioco stordisce i nemici colpiti (0 = non stordisce).
var stun_seconds: float = 0.0
## Se può far scattare le reazioni sui nemici segnati da un altro elemento.
## Vero solo per il colpo di lancio di una tecnica: non per gli attacchi base
## né per il danno che una tecnica continua a fare dopo.
var can_react: bool = false
## All-Out dello Stratega: se non è vuoto, ogni nemico è colpito con
## l'elemento di questo elenco a cui è debole (se ce n'è uno).
var weakness_pool: Array[TypeData] = []
## All-Out del Cacciatore: i nemici a terra con meno di questa quota di HP
## vengono eliminati subito (0 = no).
var execute_downed_below: float = 0.0
## Stati che restano addosso al nemico colpito, anche fuori dall'area.
## Bruciatura e sanguinamento: danno al secondo e per quanti secondi di gioco
## (0 = niente; INF = per sempre, finché il nemico muore).
var burn_damage_per_second: float = 0.0
var burn_seconds: float = 0.0
var bleed_damage_per_second: float = 0.0
var bleed_seconds: float = 0.0
## Per quanti secondi di gioco il nemico colpito resta terrorizzato: scappa e
## non attacca (0 = no).
var terror_seconds: float = 0.0
## Moltiplicatore del danno sui nemici col segno della Corruzione (passiva
## Fame del tasso). 1 = nessuno.
var corrupted_multiplier: float = 1.0
## Moltiplicatore del danno sui nemici che hanno già lo stato dell'elemento
## del colpo (TypeData.element_state; Chomp: 2). 1 = nessuno.
var state_multiplier: float = 1.0
## Moltiplicatore del danno sugli élite (Colpo al cuore: 2, dalla tecnica;
## Spuntone con Occhi aperti: 1 + il bonus della passiva). 1 = come sui comuni.
var elite_multiplier: float = 1.0
## Se lascia il segno del suo elemento. Un colpo senza danno e senza segno
## (L'occhio si apre) porta solo gli stati: niente numero del danno.
var leaves_mark: bool = true
## Moltiplicatore del danno sui nemici terrorizzati (passiva Brivido del tasso).
var terrified_multiplier: float = 1.0
## Indebolisce i nemici colpiti: per vulnerable_seconds secondi di gioco
## prendono +vulnerable_bonus di danno da tutto (passiva Spine velenose della
## lumaca; lo stesso stato della reazione Ruggine). 0 = no.
var vulnerable_bonus: float = 0.0
var vulnerable_seconds: float = 0.0
## Più danno quanto più il nemico è lontano da distance_origin: fino a
## +distance_bonus alla distanza distance_full (passiva Mira lontana del
## colibrì). 0 = no.
var distance_bonus: float = 0.0
var distance_origin: Vector2 = Vector2.ZERO
var distance_full: float = 0.0
## La punta di una linea (Whiplash): i nemici più lontani di tip_start da
## tip_origin (l'inizio della linea) prendono tip_multiplier volte il danno.
## 1 = nessuna punta.
var tip_multiplier: float = 1.0
var tip_origin: Vector2 = Vector2.ZERO
var tip_start: float = 0.0
## Colpisce un nemico solo: il più vicino al centro del cerchio (tagliola,
## primo colpo del lampo a catena); per un cono o una linea il più vicino
## all'inizio, dentro l'area (Chomp).
var single_target: bool = false
## Preda (passiva del colibrì): ogni colpo sullo stesso nemico fa +prey_bonus
## in più del precedente, fino a prey_count volte. 0 = no.
var prey_bonus: float = 0.0
var prey_count: int = 0
## Per quanti secondi di gioco il nemico colpito resta inchiodato (tagliola):
## non si muove e niente lo sposta, né la folla né le spinte. 0 = no.
var pin_seconds: float = 0.0
## Radici profonde (passiva della lumaca): un nemico che il colpo dovrebbe
## spingere via, se è rallentato da un colpo dello stesso autore (i suoi
## rovi), resta invece inchiodato sul posto per tanti secondi di gioco. 0 = no.
var root_slowed_seconds: float = 0.0
## Lampo a catena: dopo il colpo salta chain_jumps volte sul nemico più vicino
## non ancora colpito, entro chain_range, con lo stesso colpo.
var chain_jumps: int = 0
var chain_range: float = 0.0
## Quante volte più a lungo del solito dura il segno che lascia (passiva
## Padrona dell'acqua della medusa: 2). 1 = come sempre.
var mark_seconds_multiplier: float = 1.0
## Chi ha dato il colpo: serve a dare l'esperienza al mostro che dà il colpo
## finale (vedi le costanti SOURCE_ in cima). Le aree a terra e il danno nel
## tempo lo ereditano.
var source: int = SOURCE_NONE
## La tecnica del colpo (quella in campo della squadra); vuota per gli
## attacchi base e l'All-Out. Serve alle imprese (passo 25).
var technique: TechniqueData
## Variante dell'animazione del colpo (vedi TechniqueData.Vfx): non cambia il gioco.
var vfx: TechniqueData.Vfx = TechniqueData.Vfx.AUTO
## Un effetto preciso al posto di quello scelto dalla forma (deve stare nella
## libreria di AttackEffects). Vuoto = decide vfx.
var vfx_sheet: VfxSheet


func _init(p_damage: float = 0.0, p_attack_type: TypeData = null, p_can_knock_down: bool = false) -> void:
	damage = p_damage
	attack_type = p_attack_type
	can_knock_down = p_can_knock_down


## Una copia con un altro danno: serve agli effetti che colpiscono a scatti.
func with_damage(new_damage: float) -> AttackInfo:
	var copy: AttackInfo = AttackInfo.new(new_damage, attack_type, can_knock_down)
	copy.downed_multiplier = downed_multiplier
	copy.knockback = knockback
	copy.knockback_sideways = knockback_sideways
	copy.slow_fraction = slow_fraction
	copy.slow_seconds = slow_seconds
	copy.stun_seconds = stun_seconds
	copy.burn_damage_per_second = burn_damage_per_second
	copy.burn_seconds = burn_seconds
	copy.bleed_damage_per_second = bleed_damage_per_second
	copy.bleed_seconds = bleed_seconds
	copy.terror_seconds = terror_seconds
	copy.corrupted_multiplier = corrupted_multiplier
	copy.state_multiplier = state_multiplier
	copy.elite_multiplier = elite_multiplier
	copy.terrified_multiplier = terrified_multiplier
	copy.vulnerable_bonus = vulnerable_bonus
	copy.vulnerable_seconds = vulnerable_seconds
	copy.distance_bonus = distance_bonus
	copy.distance_origin = distance_origin
	copy.distance_full = distance_full
	copy.tip_multiplier = tip_multiplier
	copy.tip_origin = tip_origin
	copy.tip_start = tip_start
	copy.leaves_mark = leaves_mark
	copy.single_target = single_target
	copy.chain_jumps = chain_jumps
	copy.chain_range = chain_range
	copy.prey_bonus = prey_bonus
	copy.prey_count = prey_count
	copy.pin_seconds = pin_seconds
	copy.root_slowed_seconds = root_slowed_seconds
	copy.mark_seconds_multiplier = mark_seconds_multiplier
	copy.source = source
	copy.technique = technique
	copy.vfx = vfx
	copy.vfx_sheet = vfx_sheet
	return copy
