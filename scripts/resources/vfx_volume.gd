class_name VfxVolume
extends Resource
## Un effetto a volume vero: non un filmato solo, ma tre parti che il gioco
## rimette insieme nello spazio (sistema VolumeEffects).
## Questi file li scrive il forno (tools/vfx_volume.py) in data/vfx/volumes/:
## non vanno ritoccati a mano, si rinforna.

## La parte a terra: un foglio visto dall'alto, steso sul terreno.
@export var ground: VfxSheet
## La parte in piedi: un foglio tenuto sempre girato verso la camera.
@export var body: VfxSheet
## La misura per cui è disegnato, in unità (di solito il raggio dell'area).
@export var radius: float = 1.0

@export_group("Luce")
## La luce che l'effetto getta sulle figure vicine (mostri e nemici): quanto è
## forte al massimo (0 = non fa luce), fin dove arriva in unità, dopo quanti
## secondi di gioco si accende e in quanti si spegne.
@export var light_strength: float = 0.0
@export var light_reach: float = 0.0
@export var light_delay: float = 0.0
@export var light_seconds: float = 0.0

@export_group("Cose che volano")
## Una riga per ogni scintilla, sasso, palla di fuoco o sbuffo: l'indice è lo
## stesso in tutti gli elenchi. Posizioni e spinte in unità (y = altezza).
## Che cosa è (vedi VolumeEffects.Kind).
@export var kinds: PackedInt32Array = PackedInt32Array()
## Da dove parte, rispetto al punto colpito.
@export var starts: PackedVector3Array = PackedVector3Array()
## Con che spinta parte, in unità al secondo.
@export var velocities: PackedVector3Array = PackedVector3Array()
## Quanto dura, in secondi di gioco.
@export var lives: PackedFloat32Array = PackedFloat32Array()
## Quanto è grande, in pixel dell'effetto (16 = un'unità).
@export var sizes: PackedFloat32Array = PackedFloat32Array()
## Quale scala di colori usa: 0 dell'elemento, 1 neutra, 2 del fuoco vero.
@export var ramps: PackedInt32Array = PackedInt32Array()
## Il gradino della scala (0 scuro, 7 chiaro).
@export var steps: PackedInt32Array = PackedInt32Array()
## Dopo quanti secondi dall'inizio dell'effetto parte.
@export var delays: PackedFloat32Array = PackedFloat32Array()
## Somma di: 1 finendo diventa fumo, 2 fa ombra a terra, 4 non rimbalza.
@export var flags: PackedInt32Array = PackedInt32Array()
