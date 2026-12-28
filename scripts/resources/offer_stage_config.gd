class_name OfferStageConfig
extends Resource
## La conca di notte di "Chi ti segue?" (OfferStage): dove sta il domatore, dove stanno le creature e chi è già
## con lui, le inquadrature, la luce. I posti sono sul terreno della conca (x, z); le inquadrature si contano
## dai piedi del domatore.

@export_group("Il domatore")
@export var place: Vector2 = Vector2(-1.2, 15.6)
## Verso dove è voltato mentre aspetta e mentre parla con chi ha scelto (gradi, 0 = verso chi guarda da sud).
@export var turn: float = 160.0
@export var taken_turn: float = 120.0
@export_group("Le creature")
@export var tall: float = 1.45
## Di quanto affondano nell'erba, in parti della figura.
@export var sunk: float = 0.02
## Quanto si inclinano con la telecamera, che guarda in giù (0 = dritte).
@export_range(0.0, 1.0, 0.01) var lean_back: float = 0.3
## I tre posti in fila, dove vengono quando le si guarda, e da dove arrivano.
@export var spots: PackedVector2Array = PackedVector2Array()
@export var fronts: PackedVector2Array = PackedVector2Array()
@export var doors: PackedVector2Array = PackedVector2Array()
## Dove sta quella scelta mentre si decidono le sue mosse, e dove chi è già in squadra.
@export var taken: Vector2 = Vector2.ZERO
@export var team: PackedVector2Array = PackedVector2Array()
## Quanto aspetta la prima, quanto ognuna dopo quella prima, quanto ci mettono; e a raggiungere la squadra.
@export var come_after: float = 1.2
@export var come_gap: float = 0.35
@export var come_seconds: float = 2.0
@export var next_after: float = 0.1
@export var join_seconds: float = 0.9
@export var leave_seconds: float = 1.5
@export var hop: float = 0.28
@export var hop_seconds: float = 0.4
@export var joy: DuelGesture
@export_group("La ripresa")
@export var arrival: LakeShot
@export var arrival_seconds: float = 4.0
## Una per creatura guardata, e quella delle mosse.
@export var shots: Array[LakeShot] = []
@export var taken_shot: LakeShot
## Quanto si aspetta prima che entrino le scritte: la prima volta, quando ne arrivano altre tre, e quando si
## torna alle stesse.
@export var words_after: Vector3 = Vector3(2.6, 0.9, 0.3)
@export var fade_seconds: float = 0.7
@export_group("La luce")
@export var mood: HubMood
## La lanterna del domatore: il posto si conta dai suoi piedi.
@export var lantern: HubLight
## Quante volte di più mentre si china su quella che ha scelto.
@export var taken_glow: float = 1.7
@export var light_from: Vector3 = Vector3(0.5, 0.4, -0.6)
@export var light_pace: float = 5.0
## Quanto sono in luce chi è già in squadra e chi non si guarda.
@export_range(0.0, 1.0, 0.01) var team_light: float = 0.45
@export var shade_dark: Color = Color(0.03, 0.06, 0.07)
@export var shade_light: Color = Color(0.13, 0.2, 0.21)
@export var night: Color = Color(0.95, 0.93, 0.85)
@export var rim: Color = Color(0.5, 0.68, 0.62)
## Quanto è scuro il lato delle mosse.
@export_range(0.0, 1.0, 0.01) var shade: float = 0.7
@export_group("Il suono")
@export var wind: SoundData
@export var wind_level: float = 0.3
@export var fall: SoundData
@export var fall_level: float = 0.16
