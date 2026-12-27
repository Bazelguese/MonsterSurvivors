class_name LakeConfig
extends Resource
## Il lago delle domande dell'inizio (LakeStage): inquadrature, luce, vento, albero e sciarpe
## (data/config/lake.tres). Progetto: "La regia delle domande: il lago".

## È una ripresa sola: ogni inquadratura dice anche come ci si arriva da quella prima.
@export_group("Inquadrature")
## Da dove si comincia, al buio: il riflesso che sembra il mondo vero.
@export var open_shot: LakeShot
@export var love_shot: LakeShot
@export var scarves_shot: LakeShot
## Dopo "Mi dispiace." a chi non ama nessuno.
@export var alone_shot: LakeShot
## Lui da vicino mentre se la mette: ci si arriva girandogli attorno da quando la sciarpa si stacca.
@export var tamer_shot: LakeShot
## Una per domanda, nell'ordine; se sono meno si ricomincia.
@export var question_shots: Array[LakeShot] = []
@export var monsters_shot: LakeShot
## La camera non sta mai del tutto ferma: di quanto ondeggia.
@export var sway: float = 0.012

@export_group("Luce")
@export var moon: Vector3 = Vector3(-0.09, 0.105, -1.0)
@export var moon_size: float = 0.135
## Quanta luce resta a chi non ama nessuno: subito, e dopo che ha la sua sciarpa.
@export var alone_light: float = 0.4
@export var alone_light_after: float = 0.65
@export var light_seconds: float = 2.2
@export var filter: Hd2dConfig
## Quanto è fine il riflesso rispetto alla scena (1 = uguale, meno = più leggero).
@export_range(0.2, 1.0, 0.05) var mirror_share: float = 0.6

@export_group("Domatore")
@export var tamer_scene: PackedScene
@export var tamer_model: TamerModelConfig
## La seconda sciarpa serve solo a sapere quale parte del foglio è sciarpa.
@export var other_scarf: Texture2D
@export var rim_strength: float = 1.9

@export_group("Vento")
## Quanto ce n'è lo dice ogni inquadratura; per chi non ama nessuno è questa parte.
@export var alone_wind: float = 0.35
@export var wind_seconds: float = 1.1
## Ogni quanto parte un cerchio dai suoi piedi.
@export var ring_every: float = 5.0

@export_group("Quello che succede")
## In quanto arrivano temporale, paura e luci, e in quanto torna la calma. Il primo lampo dopo quanto.
@export var storm_seconds: float = 2.0
@export var fear_seconds: float = 5.0
@export var calm_seconds: float = 2.4
@export var lights_seconds: float = 4.0
@export var flash_after: float = 1.7
## Chi si vede solo nel riflesso: com'è vestito, dove sta, dopo quanto compare e in quanto.
@export var lost_set: TamerSetData
@export var lost_at: Vector3 = Vector3(0.85, 0.0, 0.15)
## Dove sono i suoi occhi nel foglio della sua testa (x, y del primo e del secondo, 0-1).
@export var lost_eyes: Vector4 = Vector4(0.150, 0.092, 0.192, 0.092)
@export var lost_after: float = 4.6
@export var lost_seconds: float = 2.4

@export_group("I mostri")
## Dove stanno, a guardarli (x dello schermo), e quanto lontano dalla camera: in fila, e chi si guarda.
@export var monster_x: PackedFloat32Array = PackedFloat32Array([420.0, 960.0, 1500.0])
@export var monster_far: Vector2 = Vector2(5.6, 4.5)
@export var monster_tall: float = 1.4
## Da quanto lontano arrivano: di lato e in fondo.
@export var monster_from: Vector2 = Vector2(8.5, 4.5)
## Quando parte il primo (dall'inizio dell'inquadratura), quanto dopo ognuno, quanto ci mettono.
@export var monster_after: float = 1.8
@export var monster_gap: float = 0.6
@export var monster_seconds: float = 2.1
## Un cerchio sull'acqua ogni tanti secondi di corsa.
@export var monster_step: float = 0.24
@export var monster_hop: float = 0.3
@export var monster_hop_seconds: float = 0.42
## In quanto tornano nel buio gli altri due, e come esulta quello scelto.
@export var monster_leaves: float = 2.0
@export var monster_joy: DuelGesture
## Quanta luce ha il loro riflesso: da solo, e quando ci si scrive sopra.
@export var monster_mirror: Vector2 = Vector2(0.55, 0.13)
@export var eye_map: EyeMap
## L'ultima inquadratura, su quello scelto: quanto dura, da quanto vicino, quanto stringe.
@export var farewell_seconds: float = 2.8
@export var farewell_near: float = 3.5
@export var farewell_fov: float = 36.0

@export_group("Albero e sciarpe")
@export var tree_at: Vector3 = Vector3(4.9, -0.1, -3.2)
@export var tree_seed: int = 11
## Da dove a dove pendono lungo il ramo (x).
@export var hooks: Vector2 = Vector2(-1.75, 3.35)
## Dove pende quella nera, da sola.
@export var alone_hook: float = -0.3
@export var scarf_length: float = 1.75
@export var scarf_width: float = 0.3
## Quanto si apre ognuna, quanto dopo quella prima, e dopo quanto comincia la prima.
@export var unroll_seconds: float = 1.6
@export var unroll_gap: float = 0.22
@export var unroll_after: float = 1.0
## La nera aspetta che la frase sia finita.
@export var alone_unroll_after: float = 3.4
@export var alone_unroll_seconds: float = 2.4
## Quanta luce hanno: in attesa, le altre quando se ne guarda una, quella guardata.
@export var scarf_light: Vector3 = Vector3(0.95, 0.68, 1.25)
@export var alone_scarf_light: float = 0.3
## Il filo di luce sull'orlo, addosso a lui: la nera senza non si vedrebbe.
@export var scarf_rim: float = 1.6
@export var alone_scarf_rim: float = 4.0

@export_group("Il volo e il giro")
## I secondi dalla scelta: si stacca dal ramo, si passa a lui da vicino, ha finito i giri, lui tira, sotto
## c'è già la sciarpa vera, è tutta al suo posto. I primi quattro sono anche nel suo gesto
## (tools/tamer_lake.py): si cambiano insieme.
@export var leave_seconds: float = 0.35
@export var flight_seconds: float = 2.2
@export var wound_seconds: float = 5.0
@export var tug_seconds: float = 5.35
@export var seal_seconds: float = 5.75
@export var sealed_seconds: float = 6.2
## Quanto sta larga attorno al collo prima che tiri, rispetto a stretta.
@export var loose: float = 0.42
## Il giro largo attorno a lui: quanto più lontano comincia, e quanto passa più in basso.
@export var wide_radius: float = 1.25
@export var wide_drop: float = 0.22
## Il suo gesto, e in quanto ci entra.
@export var moves: PackedScene
@export var move_blend: float = 0.7
