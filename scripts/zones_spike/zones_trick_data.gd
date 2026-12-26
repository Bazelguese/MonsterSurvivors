class_name ZonesTrickData
extends Resource
## La cosa che succede solo in un luogo della brughiera (docs/PIANO_LUOGHI.md, pezzo C2).
## I file li scrive tools/moor_data.py in data/zones_spike/trick_*.tres; a farla succedere
## è ZonesTricks. Punti rispetto al centro del luogo, secondi di gioco.

## FILE: i nemici arrivano in fila (lo fanno già i punti d'arrivo del luogo).
## ECHO: una tecnica che tocca un punto riparte da quello di fronte.
## STRIKE: un colpo a tempo sui punti, uno alla volta. SWOOP: un'ombra attraversa il luogo.
## BLADE: una lancetta che gira e spinge. BELL: una campana chiama tanti nemici insieme.
## MUD: pozze che rallentano, e si chiudono quando ci cadono attorno abbastanza nemici.
enum Kind { FILE, ECHO, STRIKE, SWOOP, BLADE, BELL, MUD }

@export var kind: Kind = Kind.FILE
## La frase che si legge entrando.
@export var hint: String = ""
@export var color: Color = Color.WHITE
@export var spots: PackedVector2Array = PackedVector2Array()
## Quanto è largo ogni punto; se sono meno dei punti vale l'ultimo. Per l'ombra mezza
## larghezza; per la lancetta mezza larghezza e lunghezza.
@export var sizes: PackedFloat32Array = PackedFloat32Array([1.0])

@export_group("Colpo")
## Ogni quanto colpisce, e quanto prima si vede a terra.
@export var every: float = 0.0
@export var warning: float = 2.0
@export var enemy_damage: float = 0.0
@export var tamer_damage: float = 0.0
## Quanto fa volare chi non muore (1 = come la carica in sella, 0 = resta dov'è), e di
## quanto sposta il domatore.
@export var lift: float = 0.0
@export var shove: float = 0.0
## L'ombra: unità al secondo. La lancetta: gradi al secondo.
@export var speed: float = 0.0
## Quanti ne perde una colonna lontana a ogni colpo, se il luogo non è nemico.
@export var toll: int = 0
## Il disegno del colpo, e quanto è largo.
@export var sheet: VfxSheet
@export var sheet_size: float = 0.0
@export var warning_sound: SoundData
@export var strike_sound: SoundData

@export_group("Pietre")
## Quanta parte del danno fa il colpo che riparte.
@export_range(0.0, 1.0) var echo_share: float = 0.5

@export_group("Campana")
## Quanti al massimo in campo finché non si suona, quanti ne chiama, e la calma dopo.
@export var crowd: int = 0
@export var call_size: int = 0
@export var calm: float = 0.0
@export var reach: float = 0.0

@export_group("Fango")
## Quanti devono cadere entro kill_reach da una pozza perché si chiuda; quanto va veloce
## chi è nel fango.
@export var kills_to_dry: int = 0
@export var kill_reach: float = 0.0
@export_range(0.0, 1.0) var mud_pace: float = 1.0


func size_of(spot: int) -> float:
	return sizes[mini(spot, sizes.size() - 1)]
