class_name EvolutionShellData
extends Resource
## L'involucro di un elemento nella scena dell'evoluzione: come chiude il mostro, i suoi colori, i suoi due
## suoni. È dell'elemento, non del mostro: una linea nuova ha già il suo. Un elemento senza file in
## data/config/evolution_scene.tres non ha scena: si apre solo la schermata.

## Come lo chiude. Ognuno ha il suo disegno (EvolutionShell.make).
enum Kind { FIRE, EARTH, NATURE, METAL }

@export var type: TypeData
@export var kind: Kind = Kind.FIRE
## I colori della sua materia, dal più scuro al più acceso.
@export var ramp: PackedColorArray = PackedColorArray()
## Il corpo chiuso, in ombra e in luce (per il fuoco: la cenere).
@export var husk_dark: Color = Color(0.1, 0.09, 0.1)
@export var husk_light: Color = Color(0.5, 0.47, 0.46)
## La luce che dà attorno, fin dove arriva (in altezze del mostro nuovo) e quanto è forte: mentre chiude,
## nel silenzio, quando si rompe, alla fine.
@export var light: Color = Color(1.0, 0.45, 0.15)
@export var light_reach: float = 3.5
@export var light_strengths: Vector4 = Vector4(0.8, 0.12, 1.3, 0.25)
## Si chiude, si rompe.
@export var shut_sound: SoundData
@export var break_sound: SoundData
