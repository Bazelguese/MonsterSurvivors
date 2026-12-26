class_name ZonesGroundData
extends Resource
## Cosa diventa l'arena di una roccaforte quando il suo ostacolo è rotto
## (docs/PIANO_OSTACOLI.md, sezione 3): cosa fa ai corrotti e di che colore è la terra.
## I file sono in data/zones_spike/ground_*.tres. Il domatore e la squadra non ci perdono niente.

## Come è disegnata la terra (vedi moor_ground.gdshader).
enum Pattern { EMBERS, THORNS, RUBBLE, SHARDS, WATER, WIND, CHARGED, GAZE }

@export var display_name: String = ""
## Cosa fa ai nemici, da leggere.
@export var sentence: String = ""
@export var pattern: Pattern = Pattern.EMBERS

@export_group("Ai corrotti")
## Entrando: quanto brucia (danno al secondo) e per quanto; per quanto resta sbilanciato.
@export var burn_damage: float = 0.0
@export var burn_seconds: float = 0.0
@export var unbalance_seconds: float = 0.0
## Finché ci sta: di quanto rallenta (0-1), e il danno al secondo; solo a chi si muove?
@export_range(0.0, 1.0) var slow: float = 0.0
@export var sting: float = 0.0
@export var stings_runners_only: bool = false
## Finché ci sta: quanto danno in meno fa (0-1). E per quanto dura ogni rallentamento o
## debolezza, contando da quando ne esce.
@export_range(0.0, 1.0) var weaken: float = 0.0
@export var lasts: float = 0.75

@export_group("Che si muove da solo")
## La scossa: ogni quanti secondi parte dall'ostacolo (0 = mai), quanto corre, quanto fa a chi
## la incontra e per quanto lo ferma.
@export var shock_every: float = 0.0
@export var shock_speed: float = 15.0
@export var shock_damage: float = 0.0
@export var shock_stun: float = 0.0
## Lo sguardo (0 = non c'è): mezza larghezza e quanto spazia da una parte e dall'altra, in
## radianti, e in quanti secondi va e torna. Rallentare, indebolire e pungere valgono solo lì.
@export var gaze_width: float = 0.0
@export var gaze_swing: float = 1.3
@export var gaze_seconds: float = 9.0

@export_group("Al domatore")
## Quanto più da lontano guarda la telecamera finché lui è nell'arena (1 = come sempre).
@export var view: float = 1.0

@export_group("Colori")
@export var soil_dark: Color = Color.BLACK
@export var soil_light: Color = Color.GRAY
@export var glow: Color = Color.WHITE
## I tre toni delle cose sparse nell'arena, quanto brillano, e quanto sono alte rispetto a
## prima (i rovi bruciati si abbassano).
@export var part_dark: Color = Color.BLACK
@export var part_mid: Color = Color.GRAY
@export var part_light: Color = Color.WHITE
@export_range(0.0, 1.0) var part_glow: float = 0.0
@export var part_size: float = 1.0
