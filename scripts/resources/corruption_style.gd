class_name CorruptionStyle
extends Resource
## Come si disegna la corruzione sui nemici (shaders/corruption.gdshaderinc):
## una sagoma viola, coperta da un velo che si muove piano, con gli occhi
## rossi. I valori veri sono in data/config/corruption.tres.

## La sigla (per esempio "E"): la usa la scena di prova.
@export var key: String = ""
## Nome breve da mostrare.
@export var display_name: String = ""
## Una riga che dice com'è fatta, per la scena di prova.
@export var description: String = ""

@export_group("Velo viola")
## Quanto è sfocato lo sprite da cui si prende la luce del corpo (livello di
## mipmap: 4 = come se fosse grande un sedicesimo). Più alto = fattezze più coperte.
@export_range(0.0, 6.0, 0.25) var feature_blur: float = 0.0
## Luce che scende dall'alto a sinistra sul corpo, per dargli volume.
@export_range(0.0, 1.0, 0.05) var light_slope: float = 0.0
## Contrasto e spinta della luce del corpo prima di diventare viola (poco
## contrasto = velo uniforme).
@export_range(0.0, 3.0, 0.05) var tone_contrast: float = 1.0
@export_range(-1.0, 1.0, 0.02) var tone_lift: float = 0.0
## Dove passa dal viola scuro al medio e dal medio al chiaro (luce da 0 a 1).
@export_range(0.0, 1.0, 0.01) var tone_low: float = 0.33
@export_range(0.0, 1.0, 0.01) var tone_high: float = 0.66
## Quanto è morbido il passaggio fra due toni (0 = netto).
@export_range(0.0, 0.3, 0.01) var tone_softness: float = 0.02
## Moltiplica il colore del corpo (meno di 1 = più scuro).
@export_range(0.0, 2.0, 0.05) var body_brightness: float = 1.0

@export_group("Movimento nel velo")
## La macchia più scura che scivola: quanto si vede, colore, grandezza (più
## alto = più piccola), velocità (al secondo di gioco), quanta parte copre
## (più alto = meno), quanto è sfumata.
@export_range(0.0, 1.0, 0.05) var blot_amount: float = 0.0
@export var blot_color: Color = Color.BLACK
@export var blot_scale: float = 3.0
@export var blot_speed: float = 0.1
@export_range(0.0, 1.0, 0.01) var blot_threshold: float = 0.55
@export_range(0.0, 0.5, 0.01) var blot_softness: float = 0.06
## Il bordo della macchia, più chiaro.
@export var blot_edge_color: Color = Color.WHITE
@export_range(0.0, 1.0, 0.05) var blot_edge: float = 0.0
## Le vene: quanto si vedono, colore, fittezza, spessore, velocità, battito
## (giri al secondo di gioco).
@export_range(0.0, 1.0, 0.05) var vein_amount: float = 0.0
@export var vein_color: Color = Color.WHITE
@export var vein_scale: float = 6.0
@export_range(0.0, 0.5, 0.01) var vein_width: float = 0.06
@export var vein_speed: float = 0.05
@export var vein_pulse_speed: float = 0.6
## Il disegno parte dalla posizione del nemico nel mondo, per questo numero:
## stabile quando altri nemici muoiono, scorre piano mentre il nemico cammina.
@export var pattern_anchor_scale: float = 0.25

@export_group("Contorno e bordo luminoso")
## Il contorno scuro: spessore (quota del lato dello sprite) e forza.
@export var outline_width: float = 0.0
@export_range(0.0, 1.0, 0.05) var outline_strength: float = 0.0
## Il bordo che prende luce: spessore, forza e colore. Si accende di più dal
## lato della luce (in alto a sinistra), quanto dice rim_light_side.
@export var rim_width: float = 0.0
@export_range(0.0, 2.0, 0.05) var rim_strength: float = 0.0
@export var rim_color: Color = Color.WHITE
@export_range(0.0, 1.0, 0.05) var rim_light_side: float = 0.0
