class_name ZonesEventScenesConfig
extends Resource
## Le scene corte degli eventi (ZonesEventScene): un'inquadratura a testa. I punti di ognuna si contano da
## chi si guarda, verso dove va.

@export var colossus: ZonesShot
@export var war: ZonesShot
## Lo schieramento: chi esce di casa, se si è lì; se no le file davanti alla tana, quando ci si arriva.
@export var leavers: ZonesShot
@export var ranks: ZonesShot
@export var charge: ZonesShot
@export var moon: ZonesShot
@export var night: ZonesShot
## In quanto lo schermo si fa nero, e si riapre.
@export var cut_seconds: float = 0.14
## Quanto va svelto, intanto, chi si guarda.
@export var pace: float = 0.7
## Da quanto vicino si guarda ognuno, e da quanti secondi dev'essere lì.
@export var colossus_near: float = 44.0
@export var war_near: float = 42.0
@export var leavers_near: float = 34.0
@export var ranks_near: float = 30.0
## Guerra e schieramento: quanti devono essercene davvero in campo, e quanto vicini a dove si guarda.
@export var crowd: int = 14
@export var crowd_radius: float = 16.0
@export var settle_seconds: float = 0.5
## Luna e carica: per quanti secondi si aspetta che ci si possa fermare, poi niente scena.
@export var patience: float = 4.0
## Quanto si apre l'erba davanti alla telecamera.
@export var grass: float = 5.0
