class_name AttackInfo
extends RefCounted
## Tutto quello che serve a sapere di un colpo per applicarlo ai nemici.
## Lo prepara il combattimento e lo riceve l'orda insieme all'area colpita.

## Autore del colpo (source): lo slot del mostro (0, 1, 2) oppure uno di questi.
## Nessuno: colpi senza autore (scene di prova, effetti dei sistemi).
const SOURCE_NONE: int = -1
## Tutta la squadra: l'All-Out (l'esperienza si divide fra i mostri).
const SOURCE_SQUAD: int = -2
## Un colpo che vola (hit_first_enemy): l'orda non sa chi l'ha sparato.
const SOURCE_SHOT: int = -3

## Danno prima di debolezze e altri moltiplicatori.
var damage: float = 0.0
## Tipo del colpo: decide chi è debole.
var attack_type: TypeData
## Se può mandare a terra chi è debole. Vero per le tecniche, falso per gli
## attacchi base.
var can_knock_down: bool = false
## Moltiplicatore del danno sui nemici già a terra (Eruzione: 2).
var downed_multiplier: float = 1.0
## Quanto Focus in più dà ogni knockdown di questo colpo (tratto della Salamandra: 2).
var knockdown_focus_multiplier: float = 1.0
## Di quante unità respinge i nemici colpiti, lontano dall'origine dell'area
## (0 = non respinge).
var knockback: float = 0.0
## Rallenta i nemici colpiti: quota di velocità tolta (0.3 = il 30%) e durata
## in secondi di gioco (0 = non rallenta).
var slow_fraction: float = 0.0
var slow_seconds: float = 0.0
## Per quanti secondi di gioco stordisce i nemici colpiti (0 = non stordisce).
var stun_seconds: float = 0.0
## Moltiplicatore del danno sui nemici rallentati (tratto della Driade: 1.15).
var slowed_multiplier: float = 1.0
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
## Moltiplicatore del danno sui nemici col segno della Corruzione (Morso sul
## corrotto: 2).
var corrupted_multiplier: float = 1.0
## Se lascia il segno del suo elemento. Un colpo senza danno e senza segno
## (L'occhio si apre) porta solo gli stati: niente numero del danno.
var leaves_mark: bool = true
## Colpisce un nemico solo: il più vicino al centro del cerchio (tagliola,
## primo colpo del lampo a catena).
var single_target: bool = false
## Lampo a catena: dopo il colpo salta chain_jumps volte sul nemico più vicino
## non ancora colpito, entro chain_range, con lo stesso colpo.
var chain_jumps: int = 0
var chain_range: float = 0.0
## Chi ha dato il colpo: serve a dare l'esperienza al mostro che dà il colpo
## finale (vedi le costanti SOURCE_ in cima). Le aree a terra e il danno nel
## tempo lo ereditano.
var source: int = SOURCE_NONE
## La tecnica del colpo (quella in campo della squadra); vuota per gli
## attacchi base e l'All-Out. Serve alle imprese (passo 25).
var technique: TechniqueData


func _init(p_damage: float = 0.0, p_attack_type: TypeData = null, p_can_knock_down: bool = false) -> void:
	damage = p_damage
	attack_type = p_attack_type
	can_knock_down = p_can_knock_down


## Una copia con un altro danno: serve agli effetti che colpiscono a scatti.
func with_damage(new_damage: float) -> AttackInfo:
	var copy: AttackInfo = AttackInfo.new(new_damage, attack_type, can_knock_down)
	copy.downed_multiplier = downed_multiplier
	copy.knockdown_focus_multiplier = knockdown_focus_multiplier
	copy.knockback = knockback
	copy.slow_fraction = slow_fraction
	copy.slow_seconds = slow_seconds
	copy.stun_seconds = stun_seconds
	copy.slowed_multiplier = slowed_multiplier
	copy.burn_damage_per_second = burn_damage_per_second
	copy.burn_seconds = burn_seconds
	copy.bleed_damage_per_second = bleed_damage_per_second
	copy.bleed_seconds = bleed_seconds
	copy.terror_seconds = terror_seconds
	copy.corrupted_multiplier = corrupted_multiplier
	copy.leaves_mark = leaves_mark
	copy.single_target = single_target
	copy.chain_jumps = chain_jumps
	copy.chain_range = chain_range
	copy.source = source
	copy.technique = technique
	return copy
