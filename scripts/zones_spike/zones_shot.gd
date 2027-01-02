class_name ZonesShot
extends Resource
## Un'inquadratura della scena in cui il boss entra nella tana (ZonesEntrance). I punti sono contati dal
## centro della tana: x = a destra guardando verso il varco, y = in alto (o, nei punti a terra, verso il
## varco), z = verso il varco. I gradi: 0 = verso il varco, 90 = a destra, 180 = verso il fondo. Le coppie da-a sono la
## spinta lenta della telecamera.

enum Look { AHEAD, SPOT, BOSS, HAND, TAMER }

@export var seconds: float = 3.0
## Cosa guarda, inclinazione (sotto zero = dal basso), da che parte, da quanto lontano, con che lente.
@export var look_from: Vector3 = Vector3.ZERO
@export var look_to: Vector3 = Vector3.ZERO
@export var tilt: Vector2 = Vector2.ZERO
## look_from e look_to si contano dai suoi occhi, dovunque siano, invece che dal centro della tana.
@export var on_eyes: bool = false
@export var heading: Vector2 = Vector2.ZERO
@export var distance: Vector2 = Vector2(10.0, 10.0)
@export var lens: float = 40.0
## Alla fine la lente è questa (0 = resta com'è). Se la telecamera si allontana mentre la lente stringe, lo sfondo cresce addosso a chi si guarda.
@export var lens_to: float = 0.0
## look_from e look_to si contano dalla mano con cui colpisce.
@export var on_hand: bool = false
## Come corre la spinta: 1 = sempre uguale, di più = parte piano e finisce di slancio.
@export var haste: float = 1.0
## Quanto parte e si ferma morbida (0 = sempre uguale, 1 = del tutto).
@export_range(0.0, 1.0, 0.05) var eased: float = 0.0
## Quanto è storta (gradi), e quanto ondeggia come se la tenesse qualcuno in mano (gradi).
@export var roll: Vector2 = Vector2.ZERO
@export var sway: float = 0.0
## Fra che secondi il tempo rallenta, e a quanto (z; zero = mai).
@export var slow: Vector3 = Vector3.ZERO

@export_group("Luce")
## La luna sta dietro a questo punto, visto dalla telecamera all'inizio, ed è grande tanto (0 = solo il chiarore).
@export var moon_behind: Vector3 = Vector3(0.0, 5.0, 8.0)
@export var moon_size: float = 0.2
@export var moon_color: Color = Color(0.93, 0.89, 0.78)
## Da dove comincia la nebbia, quanto è fitta, quanta ce n'è a terra, quanto resta chiaro il resto.
@export var mist: Vector4 = Vector4(8.0, 0.05, 0.8, 0.5)
## Quanto è buio (0-1: restano i rossi e le luci qui sotto), e fra che secondi cambia (zero = subito).
@export var dark: Vector2 = Vector2.ZERO
@export var dark_when: Vector2 = Vector2.ZERO
## Il filo di luna sui bordi delle figure.
@export var rim: float = 0.0
## Una luce in più: da che parte arriva (contata come i punti), di che colore, quanto forte.
@export var key_way: Vector3 = Vector3.ZERO
@export var key_color: Color = Color(0.7, 0.8, 0.9)
@export var key_power: float = 0.0
## Quanto illuminano i suoi occhi rossi, dall'inizio alla fine, e fin dove.
@export var glow: Vector2 = Vector2.ZERO
@export var glow_reach: float = 5.0
## Fra che secondi lo schermo è nero (zero = mai).
@export var black: Vector2 = Vector2.ZERO

@export_group("Domatore")
@export var tamer_from: Vector2 = Vector2.ZERO
@export var tamer_to: Vector2 = Vector2.ZERO
@export var tamer_facing: Vector2 = Vector2(180.0, 180.0)
## Fra che secondi si sposta o si gira (y = 0: per tutta l'inquadratura).
@export var tamer_when: Vector2 = Vector2.ZERO
## Si sposta con quel movimento addosso, di slancio, invece di camminare (la schivata).
@export var tamer_darts: bool = false
## Cosa fa quando non cammina, e da che secondo.
@export var tamer_move: StringName = &"idle"
@export var tamer_move_at: float = 0.0
## Dove guarda, all'inizio e poi (gira la testa, il corpo lo segue solo se glielo si dice). Un punto è
## contato come gli altri. AHEAD = dove lo porta il movimento.
@export var tamer_look: Look = Look.AHEAD
@export var tamer_look_spot: Vector3 = Vector3.ZERO
@export var tamer_look_then: Look = Look.AHEAD
## In che secondo passa a guardare l'altra cosa (0 = mai).
@export var tamer_look_then_at: float = 0.0

@export_group("Squadra e orda")
## Dove vanno i mostri, per posto. Vuoto = restano dove sono.
@export var monsters: PackedVector2Array = PackedVector2Array()
## Vero se ci si trovano già dall'inizio.
@export var monsters_cut: bool = true
@export var monster_light: float = 0.62
## Verso dove si voltano: il domatore, o il boss (AHEAD = come hanno sempre fatto nelle altre scene).
@export var monsters_look: Look = Look.AHEAD
## L'orda si dispone a cerchi con tanto vuoto in mezzo (0 = resta com'è), e un corridoio verso il varco.
@export var crowd_hole: float = 0.0
@export var crowd_lane: float = 0.0
## In che secondo si voltano tutti verso il domatore (meno di zero = mai).
@export var crowd_stares_at: float = 0.0
## Dell'orda non resta nessuno.
@export var crowd_gone: bool = false

@export_group("Boss")
## Cosa fa da qui (vuoto = va avanti con quello di prima) e da che secondo del movimento.
@export var boss_move: StringName = &""
@export var boss_from: float = 0.0
@export var boss_light: float = 0.5
## Quante volte più accesi sono i suoi occhi: in controluce se no si perdono.
@export var boss_eyes: float = 1.0
## In questa inquadratura sta qui, girato così (gradi), invece che al suo posto: ci arriva allo stacco, mai camminando.
@export var boss_placed: bool = false
@export var boss_spot: Vector2 = Vector2.ZERO
@export var boss_facing: float = 0.0
## Verso dove fa quel movimento, se il suo collo si tende (contato come gli altri punti a terra; zero = verso nessuno).
@export var boss_reach: Vector2 = Vector2.ZERO
## Se ha più facce, i suoi occhi sono quelli di una sola: per guardarla da vicino.
@export var boss_one: bool = false
## Falso = si guarda coi suoi occhi: il corpo non si vede.
@export var boss_seen: bool = true
## Fra che secondi i suoi occhi si spengono, e si riaccendono (zero = restano come sono).
@export var eyes_shut: Vector2 = Vector2.ZERO
@export var eyes_open: Vector2 = Vector2.ZERO
## In che secondo cala la mano (0 = non colpisce), dove.
@export var slam_at: float = 0.0
@export var slam_spot: Vector2 = Vector2.ZERO
## In quanto cala (0 = quanto dice la scena).
@export var slam_takes: float = 0.0
## Un mostro della squadra gli salta sulla mano mentre cala: il posto del mostro (-1 = nessuno), quando stacca, quando la prende
## (y), dove (il punto in cui la mano è più o meno in quell'istante: lo controlla la prova) e dove ricade. Da lì la mano finisce in turned_spot invece che in slam_spot.
@export var parried_by: int = -1
@export var parry_when: Vector2 = Vector2.ZERO
@export var parry_at: Vector3 = Vector3.ZERO
@export var parry_lands: Vector2 = Vector2.ZERO
@export var turned_spot: Vector2 = Vector2.ZERO

@export_group("Il resto")
## La sciarpa nella terra: c'è, e in che secondo sparisce (0 = non sparisce).
@export var has_scarf: bool = false
@export var scarf_torn_at: float = 0.0
## In che secondo compare il nome (0 = mai).
@export var name_at: float = 0.0
## C'è scritto che Invio la salta.
@export var skip_shown: bool = true
## In quanti secondi si apre dal nero all'inizio.
@export var opens_in: float = 0.0
@export var sound: SoundData
@export var sound_at: float = 0.0
## Altri suoni, e in che secondo.
@export var sounds: Array[SoundData] = []
@export var sounds_at: PackedFloat32Array = PackedFloat32Array()
