class_name AttackInfo
extends RefCounted
## Tutto quello che serve a sapere di un colpo per applicarlo ai nemici.
## Lo prepara il combattimento e lo riceve l'orda insieme all'area colpita.

## Come si vede un colpo ad area (lo disegna il sistema AttackEffects).
## AUTO: dipende dalla forma (cerchio = onda, cono = ventata, linea = getto).
## SHOCKWAVE: onda che si allarga dal centro. SWEEP: fronte che avanza nel cono.
## BEAM: getto che corre lungo la linea. SPIKES: spuntoni che escono da terra.
## BURST: scoppio, cioè onda, lampo e raggi dal centro.
## WAVES: più fronti uno dietro l'altro.
## Le linee hanno una sola animazione (BEAM); i coni SWEEP o WAVES; i cerchi
## SHOCKWAVE, BURST, SPIKES o WAVES. Una variante che non c'entra con la forma
## vale AUTO.
enum Vfx { AUTO, SHOCKWAVE, SWEEP, BEAM, SPIKES, BURST, WAVES }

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
## Variante dell'animazione del colpo: non cambia il gioco.
var vfx: Vfx = Vfx.AUTO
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
	copy.knockdown_focus_multiplier = knockdown_focus_multiplier
	copy.knockback = knockback
	copy.slow_fraction = slow_fraction
	copy.slow_seconds = slow_seconds
	copy.stun_seconds = stun_seconds
	copy.slowed_multiplier = slowed_multiplier
	copy.vfx = vfx
	copy.vfx_sheet = vfx_sheet
	return copy
