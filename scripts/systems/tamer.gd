class_name Tamer
extends Node3D
## Sistema Domatore: movimento, HP, input. Non attacca.

signal position_changed(new_position: Vector3)
signal hp_changed(hp: int, max_hp: int)
signal died
## Il domatore ha perso HP (non scatta se lo scudo ha fermato il colpo).
signal damaged(amount: int)

@export var data: TamerData
@export var arena: ArenaConfig
## Come lampeggia quando viene colpito. Senza, non lampeggia.
@export var anim_config: SpriteAnimConfig
## Ombra a terra. Senza, niente ombra.
@export var shade_config: SpriteShadeConfig

@onready var _body: MeshInstance3D = $Body

var hp: int = 0
var _sim_speed: float = 1.0
var _focus_active: bool = false
var _shielded: bool = false
# Il danno può arrivare a frazioni: si toglie un HP ogni volta che le
# frazioni accumulate fanno un punto intero.
var _pending_damage: float = 0.0
var _body_material: StandardMaterial3D
var _body_color: Color = Color.WHITE
var _flash_left: float = 0.0  # secondi di gioco di lampo che restano


func _ready() -> void:
	# Una copia per questa run: le carte di level-up la cambiano senza toccare il file.
	data = data.duplicate() as TamerData
	hp = data.max_hp
	# Un materiale tutto suo, per farlo lampeggiare quando viene colpito.
	_body_material = (_body.mesh.surface_get_material(0) as StandardMaterial3D).duplicate() as StandardMaterial3D
	_body_color = _body_material.albedo_color
	_body.material_override = _body_material
	if shade_config != null:
		_build_shadow()
	hp_changed.emit(hp, data.max_hp)
	position_changed.emit(global_position)


# L'ombra del domatore: un riquadro alto e largo come lui, dritto in piedi,
# che lo shader stende a terra come un ovale allungato.
func _build_shadow() -> void:
	var body: CapsuleMesh = _body.mesh as CapsuleMesh
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(body.radius * 2.0, body.height)
	quad.center_offset = Vector3(0.0, body.height * 0.5, 0.0)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = load("res://shaders/sprite_shadow.gdshader") as Shader
	material.render_priority = -1
	shade_config.apply_shadow(material, 0.0)
	var shadow: MeshInstance3D = MeshInstance3D.new()
	shadow.name = "Shadow"
	shadow.mesh = quad
	shadow.material_override = material
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.extra_cull_margin = body.height * 2.0
	add_child(shadow)


func _process(delta: float) -> void:
	if _flash_left > 0.0:
		# Il lampo del colpo sfuma, in secondi di gioco.
		_flash_left = maxf(_flash_left - delta * _sim_speed, 0.0)
		_body_material.albedo_color = _body_color.lerp(anim_config.tamer_hit_color, _flash_left / anim_config.hit_flash_seconds)
	if hp <= 0:
		return  # KO: non si muove più
	if _focus_active:
		return  # in Focus il domatore sta fermo: il rallentamento non è una schivata gratis
	var input: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	if input == Vector2.ZERO:
		return
	# Sullo schermo "su" è lontano dalla camera, cioè -Z.
	var next: Vector3 = global_position + Vector3(input.x, 0.0, input.y) * data.move_speed * delta * _sim_speed
	var limit: float = arena.size * 0.5 - arena.edge_margin
	next.x = clampf(next.x, -limit, limit)
	next.z = clampf(next.z, -limit, limit)
	global_position = next
	position_changed.emit(global_position)


## Da collegare al segnale sim_speed_changed del sistema Tempo.
func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## Da collegare al segnale tamer_hit dell'orda.
func take_damage(amount: float) -> void:
	if hp <= 0 or _shielded:
		return
	_pending_damage += amount
	var whole: int = int(_pending_damage)
	if whole <= 0:
		return
	_pending_damage -= whole
	hp = maxi(hp - whole, 0)
	hp_changed.emit(hp, data.max_hp)
	damaged.emit(whole)
	if anim_config != null and anim_config.hit_flash_seconds > 0.0:
		_flash_left = anim_config.hit_flash_seconds
	if hp == 0:
		died.emit()


## Da collegare al segnale focus_changed del sistema Tempo.
func on_focus_changed(active: bool) -> void:
	_focus_active = active


## Da collegare al segnale shield_changed del combattimento: con lo scudo
## acceso il domatore non prende danno.
func on_shield_changed(active: bool) -> void:
	_shielded = active


## Da collegare al segnale tamer_heal_requested del combattimento: restituisce
## una quota degli HP massimi (0.15 = 15%).
func on_heal_requested(fraction: float) -> void:
	if hp <= 0:
		return
	hp = mini(hp + ceili(data.max_hp * fraction), data.max_hp)
	hp_changed.emit(hp, data.max_hp)


## Da collegare al segnale card_applied della progressione: le carte del
## domatore che riguardano i suoi numeri (HP massimi, velocità).
## Da collegare al segnale pact_accepted del sistema Patto: il costo "cedi
## una quota degli HP massimi per il resto della run" (MAX_HP_SHARE). La vita
## attuale non supera il nuovo massimo.
func on_pact_accepted(_elite_id: int, _kind: EnemyData, offer: PactOfferData, _slot: int) -> void:
	if offer == null or offer.effect != PactOfferData.Effect.MAX_HP_SHARE:
		return
	data.max_hp = maxi(roundi(data.max_hp * (1.0 - clampf(offer.amount, 0.0, 1.0))), 1)
	hp = mini(hp, data.max_hp)
	hp_changed.emit(hp, data.max_hp)


func on_card_applied(card: CardData) -> void:
	if card.kind != CardData.Kind.TAMER or not card.property in data:
		return
	var before: Variant = data.get(card.property)
	var after: float = card.apply_to(before)
	if typeof(before) == TYPE_INT:
		data.set(card.property, roundi(after))
	else:
		data.set(card.property, after)
	if card.property == &"max_hp" and hp > 0:
		# Gli HP in più si hanno subito.
		hp = mini(hp + maxi(data.max_hp - int(before), 0), data.max_hp)
		hp_changed.emit(hp, data.max_hp)
