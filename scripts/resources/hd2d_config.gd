class_name Hd2dConfig
extends Resource
## Il filtro sullo schermo in stile HD-2D (Octopath Traveler), chiesto da
## Davide il 2026-12-03: sfocatura "a modellino" in alto e in basso, bagliore
## sulle cose luminose, angoli scuri, colori caldi. In Focus diventa più forte
## e la scena si scurisce attorno al mostro scelto, che resta in una pozza di luce.
## I valori veri sono in data/config/hd2d.tres.

## Spento: il gioco si vede come prima.
@export var enabled: bool = true

@export_group("Sfocatura a modellino")
## Metà altezza della fascia nitida, in quota dello schermo (0,5 = tutto nitido).
@export_range(0.0, 0.5, 0.01) var sharp_half_height: float = 0.2
## In quanto spazio (quota dello schermo) la sfocatura arriva al massimo.
@export_range(0.01, 1.0, 0.01) var blur_ramp: float = 0.3
## Sfocatura massima, in pixel: in gioco e in Focus.
@export_range(0.0, 20.0, 0.1) var blur_pixels: float = 0.0
@export_range(0.0, 20.0, 0.1) var focus_blur_pixels: float = 0.0

@export_group("Bagliore")
## Da che luminosità (0-1) un pixel comincia a brillare.
@export_range(0.0, 1.0, 0.01) var bloom_threshold: float = 0.7
## Quanto brilla, in gioco e in Focus.
@export_range(0.0, 3.0, 0.01) var bloom_strength: float = 0.0
@export_range(0.0, 3.0, 0.01) var focus_bloom_strength: float = 0.0
## Quanto si allarga il bagliore, in pixel.
@export_range(1.0, 60.0, 0.5) var bloom_pixels: float = 10.0

@export_group("Colore")
## Moltiplica i colori: sopra 1 il rosso e sotto 1 il blu scaldano la scena.
@export var tint: Color = Color.WHITE
@export_range(0.0, 2.0, 0.01) var saturation: float = 1.0
@export_range(0.5, 2.0, 0.01) var contrast: float = 1.0
## Angoli scuri: quanto, in gioco e in Focus.
@export_range(0.0, 1.0, 0.01) var vignette: float = 0.0
@export_range(0.0, 1.0, 0.01) var focus_vignette: float = 0.0

@export_group("Pozza di luce in Focus")
## Raggio della luce attorno al mostro, in quota dell'altezza dello schermo.
@export_range(0.05, 1.0, 0.01) var spot_radius: float = 0.2
## Mentre si mira, la luce copre la gittata: tanto in più del suo bordo.
@export_range(1.0, 2.0, 0.01) var aim_spot_margin: float = 1.1
## Fuori dalla luce: quanto si scurisce e quanto perde colore (0-1).
@export_range(0.0, 1.0, 0.01) var spot_dim: float = 0.0
@export_range(0.0, 1.0, 0.01) var spot_desaturate: float = 0.0
## Il colore della luce dentro la pozza, e quanto si sente.
@export var spot_color: Color = Color.WHITE
@export_range(0.0, 1.0, 0.01) var spot_warmth: float = 0.0
## Sopra i piedi del mostro, di quanto (quota dello schermo) sta il centro della luce.
@export_range(0.0, 0.3, 0.005) var spot_lift: float = 0.0

@export_group("Focus freddo e impatti")
## In Focus i colori virano verso questo (al posto di tint): il tempo fermo è freddo.
@export var focus_tint: Color = Color.WHITE
## Per quanto si moltiplicano i colori quando un mostro è appena evoluto (EvolutionScene).
@export var dawn_tint: Color = Color(1.28, 1.22, 1.12)
## Fotogramma d'impatto a ogni colpo della raffica: quanto dura (secondi veri)
## e da che luminosità un pixel diventa del colore dell'elemento.
@export_range(0.0, 0.5, 0.005) var impact_seconds: float = 0.0
@export_range(0.0, 1.0, 0.01) var impact_threshold: float = 0.4

@export_group("Passaggi")
## Quanto in fretta il filtro passa da gioco a Focus e viceversa (più alto = più svelto).
@export_range(0.5, 50.0, 0.1) var transition_speed: float = 6.0

@export_group("Raffica")
## Nella raffica il resto della scena si scurisce attorno al colpo inquadrato
## (deciso da Davide il 2026-12-04): la luce copre il mostro che lancia e
## l'area, con questo spazio in più (unità), e si accende in tanti secondi.
@export_range(0.0, 10.0, 0.1) var burst_spot_margin: float = 1.0
@export_range(0.01, 2.0, 0.01) var burst_spot_seconds: float = 0.15
