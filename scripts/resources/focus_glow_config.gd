class_name FocusGlowConfig
extends Resource
## Il contorno luminoso del mostro scelto in Focus (chiesto da Davide il
## 2026-12-03): una sagoma un po' più grande dello sprite, del colore del suo
## elemento, dietro di lui, che pulsa piano. I valori veri sono in
## data/config/focus_glow.tres.

## Spessore del contorno, in quota dell'altezza dello sprite.
@export_range(0.0, 0.2, 0.002) var width: float = 0.03
## Quanto si vede al massimo (0-1) e quanto va verso il bianco il colore dell'elemento.
@export_range(0.0, 1.0, 0.01) var strength: float = 0.9
@export_range(0.0, 1.0, 0.01) var whiten: float = 0.3
## Il respiro: quante volte al secondo e di quanto cala (0 = fermo).
@export_range(0.0, 5.0, 0.05) var pulse_hz: float = 0.8
@export_range(0.0, 1.0, 0.01) var pulse_amount: float = 0.3
## Quanto in fretta si accende e si spegne (più alto = più svelto).
@export_range(0.5, 50.0, 0.1) var fade_speed: float = 6.0
## Nella raffica il contorno si accende anche su chi lancia, per tanti secondi veri.
@export_range(0.0, 3.0, 0.05) var launch_seconds: float = 0.0
