class_name CorruptionStyle
extends Resource
## Un modo di disegnare la corruzione sui nemici (shaders/corruption.gdshaderinc).
## Lo shader è uno solo: le varianti sono solo numeri diversi. I valori veri
## sono in data/config/corruption.tres.

## La sigla della variante (per esempio "A" o "D1"): la usa la scena di prova.
@export var key: String = ""
## Nome breve da mostrare (per esempio "A - Viola a toni").
@export var display_name: String = ""
## Una riga che dice com'è fatta, per la scena di prova.
@export var description: String = ""

@export_group("Fattezze coperte")
## Quanto si coprono faccia e dettagli: 0 = restano, 1 = resta solo la luce
## larga del corpo (lo shader guarda lo sprite sfocato).
@export_range(0.0, 1.0, 0.05) var feature_cover: float = 0.0
## Quanto è sfocato lo sprite da cui si prende la luce del corpo (livello di
## mipmap: 3 = come se fosse grande un ottavo).
@export_range(0.0, 6.0, 0.25) var feature_blur: float = 0.0
## Luce che scende dall'alto a sinistra sul corpo, per dargli volume.
@export_range(0.0, 1.0, 0.05) var light_slope: float = 0.0
## Contrasto e spinta della luce del corpo prima di diventare viola.
@export_range(0.0, 3.0, 0.05) var tone_contrast: float = 1.0
@export_range(-1.0, 1.0, 0.02) var tone_lift: float = 0.0

@export_group("Toni viola")
## Dove passa dal viola scuro al medio e dal medio al chiaro (luce da 0 a 1).
@export_range(0.0, 1.0, 0.01) var tone_low: float = 0.33
@export_range(0.0, 1.0, 0.01) var tone_high: float = 0.66
## Quanto è morbido il passaggio fra due toni (0 = netto).
@export_range(0.0, 0.3, 0.01) var tone_softness: float = 0.02
## Moltiplica il colore del corpo (meno di 1 = più scuro).
@export_range(0.0, 2.0, 0.05) var body_brightness: float = 1.0

@export_group("Macchia e vene")
## Quanto si vede la macchia di corruzione che si muove (0 = niente).
@export_range(0.0, 1.0, 0.05) var blot_amount: float = 0.0
@export var blot_color: Color = Color.BLACK
## Grandezza delle macchie (più alto = più piccole) e velocità (al secondo di gioco).
@export var blot_scale: float = 3.0
@export var blot_speed: float = 0.1
## Quanta parte del corpo è macchiata (più alto = meno macchie).
@export_range(0.0, 1.0, 0.01) var blot_threshold: float = 0.55
## Quanto è sfumato il bordo della macchia (più alto = più morbido).
@export_range(0.0, 0.5, 0.01) var blot_softness: float = 0.06
## Il bordo della macchia, più chiaro.
@export var blot_edge_color: Color = Color.WHITE
@export_range(0.0, 1.0, 0.05) var blot_edge: float = 0.0
## Vene o crepe: quanto si vedono, colore, fittezza, spessore, velocità.
@export_range(0.0, 1.0, 0.05) var vein_amount: float = 0.0
@export var vein_color: Color = Color.WHITE
@export var vein_scale: float = 6.0
@export_range(0.0, 0.5, 0.01) var vein_width: float = 0.06
@export var vein_speed: float = 0.05
## Da dove parte il disegno di macchia e vene per ogni nemico: più di 0 =
## dalla sua posizione nel mondo, moltiplicata per questo numero (stabile: il
## disegno scorre piano mentre il nemico cammina e non salta quando altri
## muoiono); 0 = dal numero del nemico nel MultiMesh (salta quando cambia).
@export var pattern_anchor_scale: float = 0.0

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

@export_group("Accento dell'elemento")
## Quale parte della maschera dell'accento resta accesa: 0.5 = tutta quella
## scelta (vedi CorruptionConfig.accent_share), più alto = solo il cuore.
@export_range(0.0, 1.0, 0.01) var accent_threshold: float = 0.5
@export_range(0.0, 0.3, 0.01) var accent_softness: float = 0.05
## Forza del colore dell'accento (più di 1 = brilla e prende il bagliore).
@export_range(0.0, 3.0, 0.05) var accent_glow: float = 1.0
## Quanto l'accento tiene il chiaroscuro dello sprite (0 = colore piatto).
@export_range(0.0, 1.0, 0.05) var accent_detail: float = 0.5
## Battito: quanto e quanto veloce (giri al secondo di gioco).
@export_range(0.0, 1.0, 0.05) var accent_pulse: float = 0.0
@export var accent_pulse_speed: float = 1.0
## L'alone attorno all'accento: forza e larghezza (livello di mipmap).
@export_range(0.0, 2.0, 0.05) var accent_halo: float = 0.0
@export_range(0.0, 4.0, 0.25) var accent_halo_blur: float = 1.5
