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

@export_group("Effetti che restano")
## Le cose che volano ripartono ogni tanti secondi finché l'effetto dura
## (0 = partono una volta sola, all'inizio).
@export var repeat_seconds: float = 0.0
## La parte in piedi può essere più di una: per ogni copia dove sta rispetto
## al centro (x e y = X e Z in unità) e quanto è grande (z, 1 = normale).
## Vuoto = una sola, al centro.
@export var body_spots: PackedVector3Array = PackedVector3Array()
## Quanto può ingrandirsi al massimo la parte in piedi quando ha più posti: un'area
## che cresce tanto li allontana, non li ingigantisce (0 = nessun limite suo).
@export var body_most: float = 0.0
## La parte in piedi sta dietro la figura che ha nel suo stesso posto (le ali di Harbinger).
@export var body_behind: bool = false
## Per ogni copia: dopo quanti secondi spunta, e di quanto è sfasata la sua
## animazione che si ripete (secondi), per non andare tutte all'unisono.
@export var body_delays: PackedFloat32Array = PackedFloat32Array()
@export var body_phases: PackedFloat32Array = PackedFloat32Array()

@export_group("Pezzi che volano")
## Un foglio piccolo (una foglia, una piuma) disegnato rivolto a destra: ogni
## copia vola per conto suo a mezz'aria, in piedi davanti alla camera e girata
## nel verso in cui va, con la sua ombra a terra. Vuoto = nessun pezzo.
@export var flier: VfxSheet
## Una riga per pezzo, come per le cose che volano: da dove parte e con che
## spinta (unità e unità al secondo; x in lungo, y altezza, z di traverso).
@export var flier_starts: PackedVector3Array = PackedVector3Array()
@export var flier_velocities: PackedVector3Array = PackedVector3Array()
## Quanto dura, dopo quanto parte (secondi di gioco), quanto è grande
## (1 = normale) e di quanto è sfasata la sua animazione (secondi).
@export var flier_lives: PackedFloat32Array = PackedFloat32Array()
@export var flier_delays: PackedFloat32Array = PackedFloat32Array()
@export var flier_sizes: PackedFloat32Array = PackedFloat32Array()
@export var flier_phases: PackedFloat32Array = PackedFloat32Array()
## Il pezzo è lungo quanto il colpo (una lama, un getto, un arco elettrico):
## parte dal punto d'inizio, si allunga e si allarga come la parte a terra dei
## coni e delle linee, e la sua animazione si vede una volta sola (o resta, se
## l'effetto resta). Senza, è un pezzo piccolo che vola e la ripete di continuo.
@export var flier_spans: bool = false
## Quanto frena nell'aria (quota di velocità persa al secondo).
@export var flier_drag: float = 0.0
## Quanto è larga la sua ombra a terra, in pixel dell'effetto (0 = niente ombra).
@export var flier_shadow: float = 0.0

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
