class_name InterlockConfig
extends Resource
## Gli incastri fra stati e tipi di mossa, coi loro numeri (segnaposto). Vuoto nei nodi
## dell'orda, e in duel.tres per il duello, vuol dire spento.

@export var list: Array[InterlockData] = []

@export_group("Orda")
## Bruciatura e Movimento: chi è spostato accende chi tocca per tanti secondi, anche se gli
## passa a tanta distanza.
@export var torch_seconds: float = 0.5
@export var torch_gap: float = 0.4
## Sbilanciato e Colpo: chi cade sbilancia chi gli sta entro tante unità, al più tanti a mossa.
@export var domino_radius: float = 2.5
@export var domino_max: int = 6
## Indebolito e Cura: ogni indebolito entro tante unità dà tanta vita massima in più, fino a
## tanti indeboliti.
@export var drain_radius: float = 4.0
@export var drain_share: float = 0.01
@export var drain_max: int = 6
## Confuso e Difesa: un élite non cade, prende una tacca di Squilibrio ogni tanti secondi.
@export var elite_bump_seconds: float = 2.0
## Carico e Colpo: quanti altri carichi fa scattare una scarica, al massimo.
@export var chain_max: int = 6
## Armatura rotta e Disturbo: lo stato nuovo dura tante volte tanto.
@export var deep_times: float = 2.0
## Corrotto e Potenziamento: ogni corrotto battuto allunga di tanti secondi, fino a tanti in più.
@export var harvest_seconds: float = 0.5
@export var harvest_max: float = 5.0

@export_group("Duello")
## Bruciatura e Movimento: strati in più.
@export var duel_burn: int = 1
## Indebolito e Cura: quanto vale in più la cura (0.5 = +50%).
@export var duel_heal: float = 0.5
## Rallentato e Campo: una trappola che si riapre vale tante volte tanto, e non ferma più.
@export var duel_trap_share: float = 0.5

@export_group("Prova (Maiusc+F2)")
## Tutti gli stati ai nemici entro questo raggio dal domatore, per questi secondi.
@export var debug_radius: float = 12.0
@export var debug_seconds: float = 20.0
## Quanto vanno piano: parte della loro velocità.
@export_range(0.1, 1.0) var debug_slow: float = 0.6


## L'incastro di uno stato (null = non c'è).
func of(state: TypeData.ElementState) -> InterlockData:
	for lock: InterlockData in list:
		if lock.state == state:
			return lock
	return null


## Quelli che la mossa può fare.
func of_move(technique: TechniqueData) -> Array[InterlockData]:
	var out: Array[InterlockData] = []
	for lock: InterlockData in list:
		if technique.has_skeleton(lock.skeleton):
			out.append(lock)
	return out
