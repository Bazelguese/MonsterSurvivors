class_name EvolutionShell
extends Node3D
## L'involucro di un elemento nella scena dell'evoluzione. Sta dentro il riquadro della controfigura (rivolto
## alla telecamera, i piedi all'origine, 1 = un'unità del mondo) e decide anche come si vedono i due corpi,
## coi numeri dello shader evolve_body. Ogni elemento ha il suo; make lo sceglie dal suo dato.

var cast: EvolutionCast
## I materiali dei due corpi (shader evolve_body) e dove sono i piedi sul terreno.
var old_skin: ShaderMaterial
var new_skin: ShaderMaterial
var terrain: TerrainData


static func make(kind: EvolutionShellData.Kind) -> EvolutionShell:
	match kind:
		EvolutionShellData.Kind.FIRE:
			return EvolutionFire.new()
		EvolutionShellData.Kind.EARTH:
			return EvolutionEarth.new()
		EvolutionShellData.Kind.NATURE:
			return EvolutionNature.new()
		EvolutionShellData.Kind.METAL:
			return EvolutionMetal.new()
	return null


## Prepara i pezzi.
func build() -> void:
	pass


## Un passo: at = secondi dentro il momento, share = a che punto è (0-1).
func step(_phase: EvolutionTiming.Phase, _at: float, _share: float, _delta: float) -> void:
	pass


## Quanta luce fa adesso (0 = niente).
func light() -> float:
	return 0.0


## La scena è passata alla schermata: niente deve restare a metà.
func finish() -> void:
	pass


## Un numero che vale a alla fine di quel tratto e b alla fine del prossimo...: comodo per le tabelle dei momenti.
static func eased(from: float, to: float, share: float) -> float:
	return lerpf(from, to, smoothstep(0.0, 1.0, share))
