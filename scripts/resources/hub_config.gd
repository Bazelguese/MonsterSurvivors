class_name HubConfig
extends Resource
## I numeri dell'hub, la prova da visitare (HubVisit): come si cammina, dove non si passa, come guarda la
## telecamera, le luci. I valori sono in data/config/hub.tres. Le forme stanno nei forni
## (tools/hub_basin.gd, docs/bozze/hub/sorgenti).

@export_group("Camminare")
@export var speed: float = 3.6
## In fretta si parte e ci si ferma così (unità al secondo, al secondo).
@export var push: float = 22.0
@export var body_radius: float = 0.3
## Quanto vicino a una porta compare il tasto.
@export var door_reach: float = 1.15
@export var fade_seconds: float = 0.45
@export var hint_seconds: float = 9.0

@export_group("La conca")
## Da dove si arriva; la porta della cabina e dove si riesce uscendo (x, z).
@export var basin_start: Vector2 = Vector2.ZERO
@export var cabin_door: Vector2 = Vector2.ZERO
@export var cabin_exit: Vector2 = Vector2.ZERO
@export var cabin_block: Rect2 = Rect2()
@export var shore_room: float = 0.35
@export var wall_room: float = 1.3
## A sud la roccia è aperta: di quanti radianti attorno al sud, e fin dove si va.
@export var gap_half: float = 0.5
@export var gap_reach: float = 18.0
## L'isola della cabina.
@export var isle_radius: float = 2.05
@export var trees: Array[HubTree] = []
@export var creatures: Array[HubCreature] = []
@export var day: HubMood
@export var night: HubMood
@export var starts_at_night: bool = false

@export_group("Dentro")
@export var yard_start: Vector2 = Vector2.ZERO
@export var yard_door: Vector2 = Vector2.ZERO
## Dove si può stare (x, z), già lontano dai muri quanto serve.
@export var rooms: Array[Rect2] = []
## Le cose per terra: rettangoli e tondi (x, z, raggio).
@export var blocks: Array[Rect2] = []
@export var rounds: Array[Vector3] = []
@export var yard_tones: HubTones
@export var yard_lights: Array[HubLight] = []
## Quella che il domatore si porta addosso: il posto si conta da lui.
@export var lantern: HubLight
@export var yard_sky: HubMood

@export_group("Telecamera")
@export var turn_per_pixel: float = 0.16
@export var turn_follow: float = 14.0
@export var walk_follow: float = 7.0
## Vicina, alle spalle: distanza (minima, di partenza, massima), quanto in su, quanto di lato, lente,
## quanto si guarda dal basso e dall'alto.
@export var near_far: Vector3 = Vector3(2.0, 3.2, 5.0)
@export var basin_far: Vector3 = Vector3(3.0, 6.0, 11.0)
@export var pivot_high: float = 1.35
@export var shoulder: float = 0.4
@export var near_lens: float = 66.0
@export var basin_lens: float = 52.0
@export var near_tilt: Vector2 = Vector2(-52.0, 55.0)
@export var basin_tilt: Vector2 = Vector2(-28.0, 55.0)
@export var near_start: float = 6.0
@export var basin_start_tilt: float = 12.0
@export var zoom_step: float = 0.5
## Dalla parte del muro tolto, come una casa di bambole.
@export var doll_far: Vector3 = Vector3(8.0, 12.4, 16.0)
@export var doll_lens: float = 45.0
@export var doll_turn: float = 30.0
@export var doll_tilt: Vector2 = Vector2(12.0, 58.0)
@export var doll_start: float = 23.0
@export var doll_high: float = 1.7
## Quanto segue verso il fondo della stanza chi cammina.
@export_range(0.0, 1.0, 0.01) var doll_depth: float = 0.45
## Dove può stare la telecamera vicina: le stanze e quello che ci sporge dentro.
@export var camera_rooms: Array[AABB] = []
@export var camera_solids: Array[AABB] = []
## Quanto sono alte, per lei, le cose per terra.
@export var block_high: float = 0.95
@export var camera_out: float = 5.0
@export var tamer_fades: float = 0.9
## Il riflesso: quanta parte dei pixel dello schermo.
@export_range(0.1, 1.0, 0.05) var mirror_share: float = 0.5

@export_group("Suono")
@export var wind: SoundData
@export var water: SoundData
@export var drop: SoundData
@export var step_in: SoundData
@export var basin_wind: float = 0.35
@export var yard_wind: float = 0.16
## La cascata: dove, quanto è forte vicino, fin dove si sente; e quanta se ne sente da dentro.
@export var fall_at: Vector2 = Vector2.ZERO
@export var fall_reach: float = 24.0
@export var fall_loud: float = 1.4
@export var drop_every: Vector2 = Vector2(2.5, 7.0)
