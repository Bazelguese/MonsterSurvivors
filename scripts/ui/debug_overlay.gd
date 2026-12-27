class_name DebugOverlay
extends CanvasLayer
## Overlay di debug. Gira a tempo reale: non rallenta mai, qualunque sia
## sim_speed. Parte nascosto (deciso da Davide il 2026-12-19: copriva un
## quarto dello schermo); F1 lo mostra e lo nasconde.

## Se il pannello si vede già all'avvio.
@export var start_visible: bool = false
## Se scrive in grande che la partita è persa (nel gioco vero lo racconta EndScreen).
@export var tells_end: bool = true

@onready var _panel: Control = $Panel
@onready var _label: Label = %Text
@onready var _ko_label: Label = %KoText

var _hp: int = 0
var _max_hp: int = 0
var _sim_speed: float = 1.0
var _focus: float = 0.0
var _focus_max: float = 0.0
var _focus_active: bool = false
var _enemy_count: int = 0
var _on_screen: int = 0
var _defeated: int = 0
var _projectiles_active: int = 0
var _projectile_pool: int = 0
var _tamer_dead: bool = false
var _all_out: float = -1.0
var _all_out_max: float = 0.0
var _real_seconds: float = 0.0
var _sim_seconds: float = 0.0
## Vita dei mostri (passo V3): vita e vita massima di ogni mostro, chi è a terra.
var _monster_life: PackedFloat32Array = PackedFloat32Array()
var _monster_max: PackedFloat32Array = PackedFloat32Array()
var _monster_down: PackedByteArray = PackedByteArray()


func _ready() -> void:
	_panel.visible = start_visible


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"debug_toggle_overlay"):
		_panel.visible = not _panel.visible


func _process(delta: float) -> void:
	_real_seconds += delta
	_sim_seconds += delta * _sim_speed
	_label.text = "\n".join(PackedStringArray([
		"FPS: %d" % Engine.get_frames_per_second(),
		"Nemici vivi: %d" % _enemy_count,
		"Nemici a schermo: %d" % _on_screen,
		"Nemici sconfitti: %d" % _defeated,
		"Proiettili in volo: %d / %d" % [_projectiles_active, _projectile_pool],
		"HP domatore: %d / %d" % [_hp, _max_hp],
		"sim_speed: %.2f" % _sim_speed,
		"Focus: %d / %d%s" % [int(_focus), int(_focus_max), "  (aperto)" if _focus_active else ""],
		"All-Out: %s" % ("%d / %d" % [int(_all_out), int(_all_out_max)] if _all_out >= 0.0 else "non in questa scena"),
		"Vita dei mostri: %s" % _monster_life_text(),
		"Tempo reale: %.1f s" % _real_seconds,
		"Tempo di gioco: %.1f s" % _sim_seconds,
		"",
		"Spazio: apre / chiude il Focus",
		"In Focus: 1-3, A / D scelgono il mostro",
		"F2: aggiunge nemici",
		"F3: mostra / nasconde le zone",
		"Q: All-Out a carica piena",
		"F4: riempie la carica dell'All-Out",
		"L: sale di livello subito",
		"F7: al boss · F8: riserva · F9: gemma · F10: evento (brughiera)",
		"R: ricomincia",
		"F1: nasconde questo pannello",
	]))
	_ko_label.visible = _tamer_dead and tells_end


## Da collegare al segnale life_changed di MonsterHealth.
func on_monster_life_changed(monster: int, life: float, max_life: float) -> void:
	_grow_monsters(monster + 1)
	_monster_life[monster] = life
	_monster_max[monster] = max_life


## Da collegare ai segnali monster_knocked_out e monster_revived di MonsterHealth.
func on_monster_knocked_out(monster: int) -> void:
	_grow_monsters(monster + 1)
	_monster_down[monster] = 1


func on_monster_revived(monster: int, _by_tamer: bool) -> void:
	_grow_monsters(monster + 1)
	_monster_down[monster] = 0


func _grow_monsters(count: int) -> void:
	if _monster_life.size() < count:
		_monster_life.resize(count)
		_monster_max.resize(count)
		_monster_down.resize(count)


func _monster_life_text() -> String:
	if _monster_life.is_empty():
		return "non in questa scena"
	var parts: PackedStringArray = PackedStringArray()
	for i: int in _monster_life.size():
		parts.append("KO" if _monster_down[i] == 1 else "%d/%d" % [roundi(_monster_life[i]), roundi(_monster_max[i])])
	return " · ".join(parts)


## Da collegare al segnale charge_changed del sistema All-Out.
func on_all_out_charge_changed(charge: float, maximum: float, _next_multiplier: float) -> void:
	_all_out = charge
	_all_out_max = maximum


## Da collegare al segnale hp_changed del domatore.
func on_hp_changed(hp: int, max_hp: int) -> void:
	_hp = hp
	_max_hp = max_hp


## Da collegare al segnale sim_speed_changed del sistema Tempo.
func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## Da collegare al segnale enemy_count_changed dell'orda.
func on_enemy_count_changed(count: int) -> void:
	_enemy_count = count


## Da collegare al segnale died del domatore.
func on_tamer_died() -> void:
	_tamer_dead = true


## Vita dei mostri (V5): tutta la squadra a terra, partita persa.
## Da collegare al segnale all_knocked_out di MonsterHealth.
func on_all_monsters_knocked_out() -> void:
	_ko_label.text = "Squadra a terra — premi R per ricominciare"
	_tamer_dead = true


## Da collegare al segnale enemies_defeated dell'orda.
func on_enemies_defeated(total: int) -> void:
	_defeated = total


## Da collegare al segnale active_count_changed dei proiettili.
func on_projectile_count_changed(active: int, pool_size: int) -> void:
	_projectiles_active = active
	_projectile_pool = pool_size


## Da collegare al segnale on_screen_count_changed dell'orda.
func on_screen_count_changed(count: int) -> void:
	_on_screen = count


## Da collegare al segnale focus_amount_changed del sistema Tempo.
func on_focus_amount_changed(amount: float, maximum: float) -> void:
	_focus = amount
	_focus_max = maximum


## Da collegare al segnale focus_changed del sistema Tempo.
func on_focus_changed(active: bool) -> void:
	_focus_active = active
