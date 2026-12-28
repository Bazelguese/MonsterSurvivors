class_name HubGround
extends RefCounted
## La forma della conca attorno alla cabina: quanto è alto il terreno, dove comincia l'acqua, dove
## comincia la roccia. La usano sia il forno (tools/hub_basin.gd) sia chi ci cammina (HubVisit), così
## i piedi stanno sempre dove il terreno è disegnato.

## Dalla riva alla cabina: metà larghezza della passerella, da dove a dove va (z) e quanto è alta.
const BRIDGE_HALF: float = 0.62
const BRIDGE_FROM: float = 1.6
const BRIDGE_TO: float = 8.4
const BRIDGE_HIGH: float = 0.33
## Dove cominciano le colline che chiudono la conca verso sud, dove finiscono e quanto salgono.
const HILLS_FROM: float = 19.5
const HILLS_TO: float = 44.0
const HILLS_HIGH: float = 15.0

static var _noise: FastNoiseLite


static func noise() -> FastNoiseLite:
	if _noise == null:
		_noise = FastNoiseLite.new()
		_noise.seed = 4
		_noise.frequency = 0.04
	return _noise


## Quanto è lontana la riva dal centro, da quella parte.
static func shore(a: float) -> float:
	return 7.4 + sin(a * 2.0 + 0.6) * 0.7 + sin(a * 5.0) * 0.35 + 2.2 * exp(-pow(wrapf(a + PI / 2.0, -PI, PI) / 0.35, 2.0)) * 1.4


## E la roccia.
static func wall(a: float) -> float:
	return 14.6 + sin(a * 3.0 + 1.0) * 1.3 + sin(a * 7.0) * 0.6


static func height(x: float, z: float) -> float:
	var r: float = Vector2(x, z).length()
	var out: float = r - shore(atan2(z, x))
	var bumps: float = noise().get_noise_2d(x * 9.0, z * 9.0) * 0.28
	var y: float = clampf(out * 0.30, -1.4, 0.35) + bumps * clampf(out * 0.4, 0.0, 1.0)
	y += maxf(out - 3.0, 0.0) * 0.11
	y += smoothstep(HILLS_FROM, HILLS_TO, r) * HILLS_HIGH * (1.0 + noise().get_noise_2d(x * 2.0, z * 2.0) * 0.8)
	var isle: float = 2.35 + sin(atan2(z, x) * 3.0) * 0.16 - r
	return maxf(y, clampf(isle * 0.6, -1.4, 0.22))


## Dove poggia i piedi chi cammina: il terreno, o le assi della passerella.
static func floor_at(x: float, z: float) -> float:
	var ground: float = height(x, z)
	if absf(x) < BRIDGE_HALF and z > BRIDGE_FROM and z < BRIDGE_TO:
		return maxf(ground, BRIDGE_HIGH)
	return maxf(ground, 0.0)
