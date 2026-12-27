class_name ZonesMapConfig
extends Resource
## Le misure della mappa (docs/superpowers/specs/2026-12-26-interfaccia-brughiera-design.md): il
## plastico, la colonna a destra e i tempi. La camera del plastico la usano sia il forno che lo
## fotografa (tools/moor_map.py) sia la mappa: chi la cambia risforna.

@export_group("Camera del plastico")
@export var fov: float = 30.0
@export var tilt: float = 50.0
@export var distance: float = 950.0
## Il punto della brughiera al centro dello schermo.
@export var look_at: Vector2 = Vector2(118.0, 18.0)

@export_group("Miniature")
## Quanto è largo un luogo sullo schermo, e quanto un luogo senza esercito.
@export var place_width: float = 208.0
@export var quiet_width: float = 128.0
@export var lair_width: float = 240.0
## Guardato: di quanto cresce e di quanto si alza (pixel).
@export var looked_size: float = 1.28
@export var looked_rise: float = 22.0
@export var follow: float = 11.0
## Gli occhi: quanti nemici per ogni paio, quante paia al massimo.
@export var eyes_each: float = 60.0
@export var eyes_most: int = 14

@export_group("Colonna a destra")
@export var page_left: float = 1335.0
@export var page_top: float = 196.0
@export var page_width: float = 525.0
@export var page_bottom: float = 1010.0
@export var title_size: int = 108
@export var lead_size: int = 36
@export var line_size: int = 27
@export var small_size: int = 23
## Sotto questa grandezza niente si scrive.
@export var least_size: int = 19

@export_group("Nomi sul plastico")
@export var name_size: int = 32
@export var name_gap: float = 5.0

@export_group("Tempi e mouse")
@export var fade_seconds: float = 0.18
## Come nella pausa: appena aperta il mouse non sceglie finché non si muove di tanto.
@export var hover_from: float = 60.0
@export var mouse_reach: float = 46.0


## Dove si vede un punto della brughiera, in pixel di uno schermo grande così.
func spot_of(at: Vector2, frame: Vector2) -> Vector2:
	var seen: Vector3 = view().affine_inverse() * Vector3(at.x, 0.0, at.y)
	var zoom: float = frame.y * 0.5 / tan(deg_to_rad(fov) * 0.5)
	return frame * 0.5 + Vector2(seen.x, -seen.y) * zoom / -seen.z


func view() -> Transform3D:
	var turned: Basis = Basis(Vector3.RIGHT, -deg_to_rad(tilt))
	return Transform3D(turned, Vector3(look_at.x, 0.0, look_at.y) + turned.z * distance)
