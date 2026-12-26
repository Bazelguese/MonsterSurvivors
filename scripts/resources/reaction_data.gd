class_name ReactionData
extends Resource
## Una reazione fra due elementi (DESIGN.md, "Reazioni": 28 coppie). Scatta
## quando il colpo di lancio di una tecnica prende un nemico che porta il
## segno dell'altro elemento: l'ordine non conta, il segno si consuma.
## Un file .tres per reazione in data/reactions/, elencato in
## data/types/chart.tres. Ogni effetto è un numero (o un elemento): a 0 (o
## vuoto) non c'è, così una reazione è la somma dei pezzi che le servono.
## Passo M32 delle mosse: i pezzi che si fanno con gli stati e le aree che ci
## sono già (Incendio, Detonazione, Ruggine, Corrente, Folgorite, Polline,
## Sabbie mobili). Le altre coppie aggiungono i loro pezzi nei passi M33-M34.

@export var display_name: String = ""
## Cosa fa, in poche parole (prove, wiki).
@export_multiline var description: String = ""
@export var element_a: TypeData
@export var element_b: TypeData

@export_group("Sul nemico che reagisce")
## Se è più di 0, gli effetti di questo gruppo prendono anche i nemici entro
## questo raggio da lui (una volta sola, anche se ne ha vicini più d'uno).
@export var radius: float = 0.0
## Danno, senza elemento.
@export var damage: float = 0.0
## Secondi di gioco in cui resta fermo.
@export var stun_seconds: float = 0.0
## Quanta velocità perde (0.4 = il 40%) e per quanti secondi di gioco.
@export var slow_fraction: float = 0.0
@export var slow_seconds: float = 0.0
## Armatura rotta: quanto danno in più prende (0.25 = +25%) e per quanti
## secondi di gioco.
@export var armor_break_bonus: float = 0.0
@export var armor_break_seconds: float = 0.0
## Bruciatura (danno al secondo e secondi di gioco): Incendio, le fiamme che
## saltano. Non fa crescere quella che c'è già (la fa crescere solo una
## tecnica di Fuoco).
@export var burn_damage_per_second: float = 0.0
@export var burn_seconds: float = 0.0
## Ruggine: gli stati che ha addosso (gli 8 degli elementi, stordito e
## terrorizzato) durano questo numero di volte quello che restava (2 = il
## doppio). 0 o 1 = niente.
@export var state_time_multiplier: float = 0.0
## Polline: il segno di questo elemento su di lui e su chi è entro radius
## (prepara altre reazioni). Vuoto = nessuno.
@export var spread_mark: TypeData

@export_group("Detonazione")
## Tutta la bruciatura che ha addosso (danno al secondo per i secondi che
## restano) esplode in un colpo solo, subito: questa quota (1 = tutta), più
## detonation_damage, la prende lui e chi gli sta entro detonation_radius.
## La bruciatura se ne va. 0 = niente scoppio.
@export var detonation_burn_share: float = 0.0
@export var detonation_damage: float = 0.0
@export var detonation_radius: float = 0.0

@export_group("Area che resta")
## Un'area a terra, una per colpo, al centro dei nemici che hanno reagito: la
## pozza di Corrente, il pilastro di Folgorite, le Sabbie mobili. La tiene il
## combattimento (come il terreno ardente) e colpisce chi c'è dentro a ogni
## scatto. Durata e raggio (0 = nessuna area), ogni quanto colpisce.
@export var area_seconds: float = 0.0
@export var area_radius: float = 0.0
@export var area_tick_seconds: float = 0.0
## Danno al secondo, senza elemento (diviso negli scatti).
@export var area_damage_per_second: float = 0.0
## Quota della vita massima tolta al secondo a chi resta dentro (diviso negli
## scatti), e la quota sugli élite (la regola degli effetti forti: più bassa).
@export var area_max_hp_share_per_second: float = 0.0
@export var area_elite_max_hp_share_per_second: float = 0.0
## Lo stato che lascia a ogni scatto: quello di questo elemento, coi numeri
## del suo file (state_seconds, state_amount). Vuoto = nessuno.
@export var area_state_element: TypeData
## Di che colore si vede (il colore di questo elemento; vuoto = element_a) e
## come (SPIKES = spuntoni, CRACKS = polvere, il resto = fiamme).
@export var area_color_element: TypeData
@export var area_vfx: TechniqueData.Vfx = TechniqueData.Vfx.AUTO


## Il colpo di uno scatto dell'area che resta, che colpisce ogni tick secondi
## (senza autore: lo mette chi la tiene). Senza danno né vita massima porta
## solo lo stato: non è un colpo vero, quindi non fa scattare i carichi.
func area_attack(tick: float) -> AttackInfo:
	var attack: AttackInfo = AttackInfo.new(area_damage_per_second * tick, null, false)
	attack.max_hp_share = area_max_hp_share_per_second * tick
	attack.elite_max_hp_share = area_elite_max_hp_share_per_second * tick
	attack.leaves_mark = attack.damage > 0.0 or attack.max_hp_share > 0.0 or attack.elite_max_hp_share > 0.0
	if area_state_element != null:
		_fill_element_state(attack, area_state_element)
	return attack


## Quanto è grande lo scoppio che si vede su chi ha reagito.
func burst_radius() -> float:
	return maxf(radius, detonation_radius)


# Lo stato di un elemento coi numeri del suo file, come lo lascia una mossa
# normale di quell'elemento (TechniqueData.fill_states), senza crescita.
static func _fill_element_state(attack: AttackInfo, element: TypeData) -> void:
	var seconds: float = element.state_seconds
	var amount: float = element.state_amount
	match element.element_state:
		TypeData.ElementState.BURN:
			attack.burn_damage_per_second = amount
			attack.burn_seconds = seconds
		TypeData.ElementState.SLOW:
			attack.slow_fraction = minf(amount, 1.0)
			attack.slow_seconds = seconds
		TypeData.ElementState.UNBALANCED:
			attack.unbalance_seconds = seconds
		TypeData.ElementState.WEAKENED:
			attack.weaken_fraction = minf(amount, 1.0)
			attack.weaken_seconds = seconds
		TypeData.ElementState.CONFUSED:
			attack.confuse_seconds = seconds
		TypeData.ElementState.CHARGED:
			attack.charge_seconds = seconds
		TypeData.ElementState.ARMOR_BROKEN:
			attack.armor_break_bonus = amount
			attack.armor_break_seconds = seconds
		TypeData.ElementState.CORRUPTED:
			attack.corrupt_seconds = seconds


# --- Passo M33a: le reazioni che cambiano come i nemici si muovono o agiscono ---

@export_group("Passo M33a: nube di Vapore")
## Vapore: una nube che resta a terra al centro di chi ha reagito (la tiene il
## combattimento). Dentro, i nemici perdono di vista il domatore: non lo
## inseguono e non lo colpiscono, vagano senza meta. Secondi e raggio (0 =
## nessuna nube).
@export var fog_seconds: float = 0.0
@export var fog_radius: float = 0.0
## Quanto vanno veloci vagando (quota della loro velocità) e quanto in fretta
## cambiano direzione (gradi al secondo di gioco).
@export var fog_wander_speed: float = 0.0
@export var fog_wander_turn_degrees: float = 0.0

@export_group("Passo M33a: Fusione")
## Fusione: lui e chi è entro radius restano saldati in un blocco unico per
## questi secondi di gioco (0 = niente): il blocco si muove tutto insieme
## verso il domatore, alla velocità del più lento per fuse_speed_multiplier.
## Gli élite non si saldano.
@export var fuse_seconds: float = 0.0
@export var fuse_speed_multiplier: float = 1.0

@export_group("Passo M33a: Vetrificato")
## Vetrificato: per questi secondi di gioco è di vetro (0 = niente); un colpo
## che lo lascia sotto questa quota della vita massima lo manda in frantumi
## (sugli élite la soglia più bassa, glass_elite_threshold).
@export var glass_seconds: float = 0.0
@export var glass_threshold: float = 0.0
@export var glass_elite_threshold: float = 0.0

@export_group("Passo M33a: Radici")
## Radici: diventa un albero per questi secondi di gioco (0 = niente; sugli
## élite per tree_elite_multiplier di questi): fermo, non attacca, niente lo
## sposta e gli altri gli girano attorno. Quando torna libero perde questa
## quota della vita massima (sugli élite tree_elite_max_hp_share).
@export var tree_seconds: float = 0.0
@export var tree_elite_multiplier: float = 1.0
@export var tree_max_hp_share: float = 0.0
@export var tree_elite_max_hp_share: float = 0.0
## Quanto è grande l'albero che si vede a terra (raggio).
@export var tree_view_radius: float = 0.0

@export_group("Passo M33a: Tempesta di sabbia")
## Tempesta di sabbia: un vortice (lo tiene il combattimento) che parte al
## centro di chi ha reagito e si sposta da solo, lontano dal domatore,
## curvando piano; trascina verso il suo centro i nemici che incontra.
## Secondi e raggio (0 = nessuna), velocità con cui tira, velocità con cui si
## sposta, quanto curva (gradi al secondo di gioco), ogni quanto si vede uno
## sbuffo di sabbia.
@export var storm_seconds: float = 0.0
@export var storm_radius: float = 0.0
@export var storm_pull_speed: float = 0.0
@export var storm_move_speed: float = 0.0
@export var storm_turn_degrees: float = 0.0
@export var storm_puff_seconds: float = 0.0

@export_group("Passo M33a: Innesto")
## Innesto: per questi secondi di gioco combatte per la squadra (0 = niente;
## sugli élite per graft_elite_multiplier di questi). Colpisce solo i nemici
## vicini, mai il domatore, col suo danno per graft_damage_multiplier; i
## mostri non lo prendono di mira coi loro attacchi automatici.
@export var graft_seconds: float = 0.0
@export var graft_elite_multiplier: float = 1.0
@export var graft_damage_multiplier: float = 1.0

@export_group("Passo M33a: Corrente ascensionale")
## Corrente ascensionale: lui e chi è entro radius vengono sollevati per
## questi secondi di gioco (0 = niente; sugli élite per lift_elite_multiplier
## di questi), fino a lift_height unità: sospesi non si muovono e non
## attaccano; poi ricadono a terra (i comuni in knockdown, l'élite con una
## tacca di Squilibrio).
@export var lift_seconds: float = 0.0
@export var lift_elite_multiplier: float = 1.0
@export var lift_height: float = 0.0
## In quanti secondi di gioco salgono fino in cima.
@export var lift_rise_seconds: float = 0.0
# --- Passo M34: le reazioni della Corruzione --------------------------------
# Tutte a doppio taglio (DESIGN.md, "Le reazioni della Corruzione"): ogni
# pezzo ha il suo prezzo accanto. Sugli élite gli effetti forti sono più
# deboli (campi elite_*). A 0 un pezzo non c'è.

@export_group("Mutazione (Corruzione + Fuoco)")
## Chi reagisce muta finché non muore: quando muore esplode e i nemici entro
## questo raggio perdono una parte della LORO vita massima (gli élite meno).
## 0 = nessuna mutazione.
@export var mutation_burst_radius: float = 0.0
@export var mutation_burst_max_hp_share: float = 0.0
@export var mutation_burst_elite_max_hp_share: float = 0.0
## Il prezzo: intanto è più grande (0.3 = +30%, anche l'ingombro) e colpisce
## il domatore più forte (0.5 = +50%).
@export var mutation_growth: float = 0.0
@export var mutation_dealt_bonus: float = 0.0

@export_group("Oblio (Corruzione + Acqua)")
## Perde questa parte della vita massima per ogni stato che ha addosso, più il
## segno che l'ha fatto reagire (gli élite la parte più piccola). Il prezzo:
## gli stati se ne vanno tutti. 0 = niente.
@export var oblivion_max_hp_share: float = 0.0
@export var oblivion_elite_max_hp_share: float = 0.0

@export_group("Spolpato (Corruzione + Terra)")
## Per questi secondi di gioco ogni colpo gli toglie in più questa parte della
## vita massima (gli élite meno). Il prezzo: intanto corre più in fretta
## (1 = il doppio della sua velocità). 0 secondi = niente.
@export var flay_seconds: float = 0.0
@export var flay_max_hp_share_per_hit: float = 0.0
@export var flay_elite_max_hp_share_per_hit: float = 0.0
@export var flay_haste: float = 0.0

@export_group("Escrescenza (Corruzione + Natura)")
## L'area che resta (gruppo "Area che resta") cresce: alla fine il suo danno
## vale (1 + questo) volte quello dell'inizio, a poco a poco. 0 = non cresce.
@export var area_damage_growth: float = 0.0
## Il prezzo: ferisce anche il domatore che ci passa (danno al secondo, a
## scatti come l'area, cresce come l'area). 0 = niente.
@export var area_tamer_damage_per_second: float = 0.0

@export_group("Ritorno (Corruzione + Aria)")
## Lui e chi è entro radius tornano dov'erano tanti secondi di gioco fa (gli
## élite meno indietro). 0 = niente.
@export var rewind_seconds: float = 0.0
@export var rewind_elite_seconds: float = 0.0
## Il prezzo: le tecniche della squadra usate in quei secondi tornano in
## ricarica dall'inizio (lo fa la squadra).
@export var rewind_recharges: bool = false

@export_group("Fermo immagine (Corruzione + Fulmine)")
## Lui e chi è entro radius si fermano del tutto per tanti secondi di gioco
## (gli élite meno): non si muovono, niente li sposta, non attaccano. Il
## prezzo: intanto non prendono danno. 0 = niente.
@export var freeze_seconds: float = 0.0
@export var freeze_elite_seconds: float = 0.0

@export_group("Proiettile vivo (Corruzione + Metallo)")
## Chi reagisce viene scagliato in linea per questa distanza (gli élite meno),
## lontano dal punto da cui veniva il colpo; ogni nemico che incontra prende
## fling_damage (senza elemento) e viene spinto di lato di fling_push.
## 0 = niente.
@export var fling_distance: float = 0.0
@export var fling_elite_distance: float = 0.0
@export var fling_damage: float = 0.0
@export var fling_push: float = 0.0
## Il prezzo: se passa sul domatore, colpisce anche lui (una volta).
@export var fling_tamer_damage: float = 0.0


# --- Passo M33b: le reazioni che passano da altri sistemi ---------------------
# (combattimento, Focus, oggetti a terra, livelli, evocazioni, proiettili).
# Come sopra: ogni pezzo è un numero che a 0 non c'è.

@export_group("Passo M33b: la tecnica che si ripete")
## Vampata: l'area del colpo di lancio della tecnica si allarga di questa quota
## (0.5 = il 50% più grande) e colpisce di nuovo, subito, col danno della
## tecnica per blaze_damage_share (1 = lo stesso). Nel cerchio prende solo
## l'anello nuovo; linee e coni colpiscono di nuovo tutta l'area più grande.
## La lancia il combattimento (Horde.reaction_area_echoed).
@export var blaze_area_bonus: float = 0.0
@export var blaze_damage_share: float = 0.0
## Risacca: la tecnica si ripete gratis nello stesso punto dopo tanti secondi
## di gioco, col suo danno per echo_damage_share (1 = lo stesso).
@export var echo_delay_seconds: float = 0.0
@export var echo_damage_share: float = 0.0

@export_group("Passo M33b: fiori, zone e rinnovo")
## Fioritura: quanti fiori spuntano attorno a chi ha reagito (entro
## flower_spread), quanto Focus dà ognuno al domatore che ci passa sopra e
## per quanti secondi di gioco restano a terra. Li tengono gli Oggetti a terra.
@export var flower_count: int = 0
@export var flower_spread: float = 0.0
@export var flower_focus: float = 0.0
@export var flower_seconds: float = 0.0
## Filone: una zona di raggio xp_zone_radius per xp_zone_seconds secondi di
## gioco, al centro di chi ha reagito: i nemici uccisi dentro danno
## xp_zone_multiplier volte l'esperienza (2 = il doppio), al giocatore e ai
## mostri. La tiene il combattimento.
@export var xp_zone_seconds: float = 0.0
@export var xp_zone_radius: float = 0.0
@export var xp_zone_multiplier: float = 0.0
## Rigoglio: le aree a terra, le trappole e le evocazioni della squadra entro
## questo raggio da chi ha reagito ricominciano con la durata piena.
@export var renew_radius: float = 0.0

@export_group("Passo M33b: Focus e proiettili")
## Affilatura: per tanti secondi di gioco le tecniche costano questa quota di
## Focus in meno (0.5 = la metà). La tiene il sistema Tempo.
@export var focus_discount_share: float = 0.0
@export var focus_discount_seconds: float = 0.0
## Calamita: per tanti secondi di gioco il nemico è un magnete; i proiettili
## dei mostri che gli passano entro magnet_radius curvano su di lui, girando
## al massimo di magnet_turn_degrees gradi al secondo di gioco.
@export var magnet_seconds: float = 0.0
@export var magnet_radius: float = 0.0
@export var magnet_turn_degrees: float = 0.0


## Filone: quante volte l'esperienza vale un nemico ucciso in point, con le
## zone che arrivano da xp_zones_changed (1 = come sempre; più zone: la più
## forte). La stessa regola per chi le riceve (Progressione, Livelli dei
## mostri); le zone le tiene il combattimento.
static func xp_multiplier_at(point: Vector2, centers: PackedVector2Array, radii: PackedFloat32Array, multipliers: PackedFloat32Array) -> float:
	var best: float = 1.0
	for k: int in centers.size():
		if point.distance_squared_to(centers[k]) <= radii[k] * radii[k]:
			best = maxf(best, multipliers[k])
	return best


## Quello che cresce con l'Affinità dei due mostri che fanno la reazione: il
## danno (STRONGER) e i secondi in cui blocca, brucia o confonde (LONGER).
const STRONGER: PackedStringArray = ["damage", "burn_damage_per_second", "armor_break_bonus", "detonation_damage",
		"detonation_burn_share", "area_damage_per_second", "area_max_hp_share_per_second", "area_elite_max_hp_share_per_second",
		"tree_max_hp_share", "tree_elite_max_hp_share", "oblivion_max_hp_share", "oblivion_elite_max_hp_share",
		"flay_max_hp_share_per_hit", "flay_elite_max_hp_share_per_hit"]
const LONGER: PackedStringArray = ["stun_seconds", "slow_seconds", "armor_break_seconds", "fog_seconds", "fuse_seconds",
		"glass_seconds", "tree_seconds", "storm_seconds", "graft_seconds", "lift_seconds", "freeze_seconds", "freeze_elite_seconds"]

## Per una copia più forte, la reazione da cui viene (vedi scaled). Non si salva.
var original: ReactionData
## Quanto è più forte questa copia (1 = la reazione com'è): Mutazione e
## Proiettile vivo, che colpiscono più tardi, lo tengono sul nemico.
var strength: float = 1.0


## La reazione fatta con questa Affinità (1 = la media: resta lei): stronger
## moltiplica il danno, longer i secondi.
func scaled(stronger: float, longer: float) -> ReactionData:
	if is_equal_approx(stronger, 1.0) and is_equal_approx(longer, 1.0):
		return self
	var copy: ReactionData = duplicate() as ReactionData
	copy.original = self
	copy.strength = stronger
	for property: String in STRONGER:
		copy.set(property, float(get(property)) * stronger)
	for property: String in LONGER:
		copy.set(property, float(get(property)) * longer)
	return copy
