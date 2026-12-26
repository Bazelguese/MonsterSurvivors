class_name RelicModelConfig
extends Resource
## I cimeli in 3D: come girano e come si guardano nella schermata della scelta. La luce è quella
## del domatore. I valori veri sono in data/config/relic_model.tres; forme e tessuto nel forno
## (tools/relic_model.py).

## La luce del domatore: toni e filo sul bordo.
@export var light: TamerModelConfig
@export var body_shader: Shader
@export var shadow_shader: Shader
@export var shade: SpriteShadeConfig

@export_group("Movimento")
## Giri lenti su sé stesso (gradi al secondo) e quanto va su e giù (unità, secondi).
@export var turn_degrees_per_second: float = 0.0
@export var bob: float = 0.0
@export var bob_seconds: float = 1.0
## Da che parte si presenta (gradi), e da quanti gradi prima arriva girando, in quanti secondi.
@export var start_degrees: float = 0.0
@export var enter_degrees: float = 0.0
@export var enter_seconds: float = 0.0

@export_group("Schermata")
## Lato dell'immagine (pixel), quanto se ne vede (unità), da che altezza si guarda (gradi) e
## quanto è aperto l'occhio (gradi).
@export var view_pixels: int = 512
@export var view_size: float = 1.2
@export var view_tilt_degrees: float = 0.0
@export var view_fov_degrees: float = 30.0
