extends CanvasLayer
## Scena di prova degli stati dei nemici (passo M19 delle mosse; prima era
## quella del passo 18, con bruciatura, sanguinamento, terrore e Corruzione).
## Gli stati sono uno per elemento (DESIGN.md, "Stati"): bruciatura che cresce,
## rallentato, sbilanciato, indebolito, confuso, carico, armatura rotta,
## corrotto; più stordito e terrorizzato delle mosse di controllo.
## Fa da combattimento: chiede all'orda colpi che portano gli stati, su nemici
## messi a mano (fermi, o che camminano quando serve), senza niente lasciato
## al caso. Per ogni stato controlla l'effetto, la durata, la crescita (la
## bruciatura), come si vede (il codice per lo shader: tessere degli stati,
## segno, nessun colore sullo sprite) e cosa fa su un élite; poi il danno in
## più di Chomp su chi ha lo stato del suo elemento, la reazione Ruggine
## (gli stati durano il doppio) e Incendio (bruciatura che non cresce).
## Alla fine 300 nemici con tutti gli stati: quanto tempo prende l'orda a ogni
## frame, senza stati e con tutti gli stati.
## Nel pannello Output un "[ok]" o "[NO]" per controllo, poi
## "Stati dei nemici: tutto come previsto (N controlli)."
## Da riga di comando: -- --quit-at-end chiude alla fine; -- --pose=1 dieci
## nemici attorno al domatore, ognuno con uno stato (e uno con tutti), per
## guardarli; -- --pose=2 i 300 nemici con tutti gli stati.

## Le specie di prova (stesso ordine di enemy_types dell'orda nella scena).
const STATIC: int = 0
const WALKER: int = 1
const FRAGILE: int = 2
const METAL: int = 3
const SPRITE: int = 4
const ELITE: int = 5
const STRESS_KINDS: Array[int] = [WALKER, 8]
## Chi dà i colpi di prova (uno slot di mostro qualsiasi).
const SOURCE_A: int = 1
const SOURCE_B: int = 2
## Tolleranze: tempi (secondi di gioco: un frame lungo della macchina carica),
## danni.
const TIME_TOLERANCE: float = 0.25
const TOLERANCE: float = 0.001
const PROBE_DAMAGE: float = 10.0
const KILL_DAMAGE: float = 10000000.0
## Un colpo "su un nemico solo": cerchio piccolo sul suo centro.
const ONE_RADIUS: float = 0.05
## La prova di carico: quanti nemici, quanti secondi di misura.
const STRESS_COUNT: int = 300
const STRESS_GATHER: float = 3.0
const STRESS_SECONDS: float = 3.0
## Il tempo a frame (tutta la logica) misurato con la prova di prima (passo 18,
## 300 nemici con 4 stati) sulla macchina delle prove, prima di questo passo.
const BEFORE_FRAME_MS: float = 6.9

@export var horde: Horde
@export var tamer: Tamer
@export var type_chart: TypeChart
@export var states_config: EnemyStatesConfig

static var _quit_at_end: bool = false
static var _pose: int = 0

var _label: Label
var _time: float = 0.0
var _checks: int = 0
var _failures: PackedStringArray = PackedStringArray()
# Quello che l'orda annuncia.
var _tamer_hits: Array = []  # [tempo, danno]
var _kills: Array = []  # [autore, tecnica, corrotto, causa, punto]
var _burn_ends: Array = []  # [tempo, morto, autore]
var _knockdowns: int = 0
var _elite_downs: int = 0
var _chains: Array = []  # [tratti, elemento]
var _elite_held: Dictionary = {}  # numero dell'élite -> 0/1
var _elite_dealt: Dictionary = {}  # numero dell'élite -> moltiplicatore
# La prova di carico: l'orda la fa andare la prova, per misurarla da sola.
var _manual_horde: bool = false
var _horde_ms: PackedFloat32Array = PackedFloat32Array()
var _frame_ms: PackedFloat32Array = PackedFloat32Array()
var _last_ticks: int = 0


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--quit-at-end":
			_quit_at_end = true
		elif arg.begins_with("--pose="):
			_pose = clampi(arg.trim_prefix("--pose=").to_int(), 0, 2)
	_label = Label.new()
	_label.position = Vector2(16.0, 820.0)
	_label.add_theme_font_size_override(&"font_size", 22)
	_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_label.add_theme_constant_override(&"outline_size", 6)
	add_child(_label)
	horde.tamer_hit.connect(func(damage: float) -> void: _tamer_hits.append([_time, damage]))
	horde.enemies_defeated_by.connect(_on_defeated)
	horde.burns_ended.connect(func(_p: PackedVector2Array, _m: PackedFloat32Array, died: PackedByteArray, sources: PackedInt32Array, _e: PackedByteArray) -> void:
		for k: int in died.size():
			_burn_ends.append([_time, died[k], sources[k]]))
	horde.enemies_knocked_down.connect(func(count: int) -> void: _knockdowns += count)
	horde.elite_knocked_down.connect(func(_id: int, _p: Vector2) -> void: _elite_downs += 1)
	horde.chain_struck.connect(func(links: PackedVector2Array, element: TypeData) -> void: _chains.append([links, element]))
	horde.elites_changed.connect(func(ids: PackedInt32Array, _p: PackedVector2Array, _h: PackedFloat32Array, _m: PackedFloat32Array, _s: PackedInt32Array, _sm: PackedInt32Array, _d: PackedByteArray, _ht: PackedFloat32Array, held: PackedByteArray) -> void:
		for k: int in ids.size():
			_elite_held[ids[k]] = held[k])
	horde.elites_dealt_changed.connect(func(ids: PackedInt32Array, multipliers: PackedFloat32Array) -> void:
		for k: int in ids.size():
			_elite_dealt[ids[k]] = multipliers[k])
	print("Stati dei nemici: prova%s" % ("" if _pose == 0 else " (posa %d)" % _pose))
	if _pose == 1:
		_play_pose_states.call_deferred()
	elif _pose == 2:
		_play_pose_stress.call_deferred()
	else:
		_play.call_deferred()


func _process(delta: float) -> void:
	_time += delta
	if _manual_horde:
		var start: int = Time.get_ticks_usec()
		horde._process(delta)
		_horde_ms.append((Time.get_ticks_usec() - start) / 1000.0)
		var now: int = Time.get_ticks_usec()
		_frame_ms.append((now - _last_ticks) / 1000.0)
		_last_ticks = now


func _play() -> void:
	await _wait_ready()
	_label.text = "Stati dei nemici: prova in corso..."
	_test_data()
	await _test_look()
	await _test_burn()
	await _test_slow()
	await _test_unbalanced()
	await _test_weakened()
	await _test_confused()
	await _test_charged()
	await _test_armor_broken()
	await _test_corrupted()
	await _test_control()
	await _test_elites()
	await _test_chomp()
	await _test_reactions()
	await _test_stress()
	_finish()


# --- I dati -------------------------------------------------------------------

# Ogni elemento ha il suo stato (uno solo per elemento), coi numeri di una
# mossa normale; i numeri fissi degli stati ci sono.
func _test_data() -> void:
	var group: String = "Dati"
	var seen: Dictionary = {}
	for element: TypeData in type_chart.elements():
		var state: TypeData.ElementState = element.element_state
		_check(group, "%s ha uno stato, che dura (%.1f s)" % [element.display_name, element.state_seconds], state != TypeData.ElementState.NONE and element.state_seconds > 0.0 and not seen.has(state), "stato %d" % state)
		seen[state] = true
		var needs_amount: bool = state in [TypeData.ElementState.BURN, TypeData.ElementState.SLOW, TypeData.ElementState.WEAKENED, TypeData.ElementState.ARMOR_BROKEN]
		_check(group, "%s: quanto è forte lo stato (%s)" % [element.display_name, "serve" if needs_amount else "non serve"], (element.state_amount > 0.0) == needs_amount, "%.2f" % element.state_amount)
	_check(group, "8 stati diversi, uno per elemento", seen.size() == 8, "%d" % seen.size())
	_check(group, "bruciatura che cresce, confuso, carico e corrotto hanno i loro numeri", states_config.burn_growth > 0.0 and states_config.burn_growth_seconds > 0.0 and states_config.burn_max_steps > 0 and states_config.confused_search_radius > 0.0 and states_config.elite_effect_share < 1.0 and states_config.charge_damage > 0.0 and states_config.charge_radius > 0.0 and states_config.corrupted_damage_taken_bonus > 0.0 and states_config.corrupted_damage_dealt_bonus > 0.0, "")


# --- Come si vede ------------------------------------------------------------

# Un nemico con lo sprite e tutti gli stati: il codice che l'orda passa allo
# shader dice tutti gli stati e il segno; lo sprite resta del suo colore (la
# tinta grigia di partenza: nessun colore dell'elemento, occhi rossi intatti);
# lo shader sa il colore della tessera di ogni stato (quello del suo elemento).
func _test_look() -> void:
	var group: String = "Come si vede"
	await _clear()
	var i: int = _place(SPRITE, [_at(-4.0, -3.0)])[0]
	# Prima il segno (un colpo che lo lascia è un colpo: farebbe scattare il
	# carico), poi tutti gli stati.
	var fire: TypeData = _element_with(TypeData.ElementState.BURN)
	_hit_one(i, AttackInfo.new(0.0, fire, false))
	var every: AttackInfo = _all_states()
	every.stun_seconds = 5.0
	every.terror_seconds = 5.0
	# All'amo (l'esca della tartaruga, passo M15): non è lo stato di un elemento.
	every.hook_seconds = 5.0
	_hit_one(i, every)
	await _wait(0.5)
	var b: int = i * Horde.STRIDE
	var code: int = roundi(horde._buffer[b + 19] * Horde.LOOK_CODE_SCALE)
	var all_bits: int = (1 << Horde.STATUS_BITS) - 1
	_check(group, "il codice per lo shader ha tutti e %d gli stati (con all'amo)" % Horde.STATUS_BITS, code & (Horde.LOOK_MARK_STEP - 1) == all_bits and horde.status_of(i) == all_bits, "codice %d, stati %d" % [code, horde.status_of(i)])
	_check(group, "e il segno del Fuoco", code / Horde.LOOK_MARK_STEP == horde._type_index.get(fire, -1), "segno %d" % (code / Horde.LOOK_MARK_STEP))
	var tint: bool = is_equal_approx(horde._buffer[b + 12], Horde.SPRITE_TINT) and is_equal_approx(horde._buffer[b + 13], Horde.SPRITE_TINT) and is_equal_approx(horde._buffer[b + 14], Horde.SPRITE_TINT)
	_check(group, "lo sprite resta della sua tinta: nessun colore degli stati sul nemico", tint, "%.2f %.2f %.2f" % [horde._buffer[b + 12], horde._buffer[b + 13], horde._buffer[b + 14]])
	var colors: Variant = horde._material.get_shader_parameter(&"state_colors")
	var colors_ok: bool = colors is PackedColorArray and (colors as PackedColorArray).size() == Horde.STATUS_BITS
	if colors_ok:
		for element: TypeData in type_chart.elements():
			var bit: int = Horde._state_bit(element.element_state)
			colors_ok = colors_ok and (colors as PackedColorArray)[Horde._bit_index(bit)].is_equal_approx(element.color)
	_check(group, "ogni stato ha la tessera del colore del suo elemento", colors_ok, str(colors))
	var hook_color_ok: bool = colors is PackedColorArray and (colors as PackedColorArray).size() == Horde.STATUS_BITS and (colors as PackedColorArray)[Horde._bit_index(Horde.STATUS_HOOKED)].is_equal_approx(states_config.hooked_color)
	_check(group, "all'amo ha la tessera del suo colore (hooked_color)", hook_color_ok, "")
	var source: String = FileAccess.get_file_as_string("res://shaders/enemy_disc.gdshader")
	_check(group, "lo shader disegna gli stati come tessere sotto i piedi, non come velature sullo sprite", source.contains("state_tiles") and not source.contains("STATUS_VEIL"), "")


# --- Bruciatura che cresce -----------------------------------------------------

func _test_burn() -> void:
	var group: String = "Bruciatura"
	await _clear()
	var ids: PackedInt32Array = _place(STATIC, [_at(-4.0, -3.0), _at(4.0, -3.0)])
	var i: int = ids[0]
	var dps: float = 3.0
	var seconds: float = 3.0
	# Il primo colpo di una tecnica di Fuoco: la mette.
	_hit_one(i, _burn(dps, seconds, true))
	_check(group, "il primo colpo la mette (%.1f al secondo per %.1f s)" % [dps, seconds], _has(i, Horde.STATUS_BURN) and _near(horde._burn_dps[i], dps) and _near(horde._burn_left[i], seconds) and horde._burn_steps[i] == 0, _burn_text(i))
	# Una nuova tecnica di Fuoco: cresce di un passo.
	_hit_one(i, _burn(dps, seconds, true))
	var grown: float = dps + dps * states_config.burn_growth
	_check(group, "ogni nuova tecnica di Fuoco la fa crescere: %.2f al secondo, %.1f s" % [grown, seconds + states_config.burn_growth_seconds], _near(horde._burn_dps[i], grown) and _near(horde._burn_left[i], seconds + states_config.burn_growth_seconds) and horde._burn_steps[i] == 1, _burn_text(i))
	# Gli scatti delle aree a terra (non fanno crescere) la rinnovano e basta.
	_hit_one(i, _burn(dps, seconds, false))
	_check(group, "gli scatti delle aree a terra non la fanno crescere", _near(horde._burn_dps[i], grown) and horde._burn_steps[i] == 1, _burn_text(i))
	for n: int in states_config.burn_max_steps + 2:
		_hit_one(i, _burn(dps, seconds, true))
	var top: float = dps + dps * states_config.burn_growth * states_config.burn_max_steps
	_check(group, "cresce al massimo %d volte (%.2f al secondo)" % [states_config.burn_max_steps, top], horde._burn_steps[i] == states_config.burn_max_steps and _near(horde._burn_dps[i], top), _burn_text(i))
	# Danno nel tempo e durata: brucia (2 al secondo per 2 s) e poi finisce.
	var j: int = ids[1]
	var hp: float = horde._hp[j]
	_burn_ends.clear()
	_hit_one(j, _burn(2.0, 2.0, true, SOURCE_A))
	var start: float = _time
	await _wait(2.0 + TIME_TOLERANCE + 0.1)
	var lost: float = hp - horde._hp[j]
	var ended: Array = _burn_ends.filter(func(e: Array) -> bool: return e[1] == 0 and e[2] == SOURCE_A)
	_check(group, "fa danno nel tempo (circa %.1f in 2 s) e finisce dopo 2 s, col segnale" % 4.0, absf(lost - 4.0) <= 2.0 * TIME_TOLERANCE + TOLERANCE and not _has(j, Horde.STATUS_BURN) and ended.size() == 1 and absf(ended[0][0] - start - 2.0) <= TIME_TOLERANCE, "perso %.2f, finita a %.2f s" % [lost, (ended[0][0] - start) if not ended.is_empty() else -1.0])
	# Chi muore bruciando è di chi l'ha messa, ucciso dal danno nel tempo.
	await _clear()
	var f: int = _place(FRAGILE, [_at(0.0, -4.0)])[0]
	_kills.clear()
	_burn_ends.clear()
	_hit_one(f, _burn(2.0, 10.0, true, SOURCE_B))
	start = _time
	await _wait(2.0 + TIME_TOLERANCE + 0.1)
	var killed: Array = _kills.filter(func(k: Array) -> bool: return k[0] == SOURCE_B and k[3] == Horde.KILL_OVER_TIME)
	var died: Array = _burn_ends.filter(func(e: Array) -> bool: return e[1] == 1)
	_check(group, "uccide (4 di vita a 2 al secondo: 2 s) e l'uccisione è di chi l'ha messa", killed.size() == 1 and died.size() == 1 and absf(died[0][0] - start - 2.0) <= TIME_TOLERANCE, "%d uccisi, morto a %.2f s" % [killed.size(), (died[0][0] - start) if not died.is_empty() else -1.0])


# --- Rallentato --------------------------------------------------------------

# Due nemici che camminano verso il domatore, alla stessa distanza: quello
# rallentato fa la strada dell'altro per (1 - quota); poi torna normale.
func _test_slow() -> void:
	var group: String = "Rallentato"
	await _clear()
	var ids: PackedInt32Array = _place(WALKER, [_at(-12.0, 0.0), _at(12.0, 0.0)])
	var slow: AttackInfo = AttackInfo.new(0.0, null, false)
	slow.leaves_mark = false
	slow.slow_fraction = 0.5
	slow.slow_seconds = 1.5
	_hit_one(ids[0], slow)
	var from: PackedVector2Array = PackedVector2Array([horde._pos[ids[0]], horde._pos[ids[1]]])
	await _wait(1.0)
	var slowed: float = from[0].distance_to(horde._pos[ids[0]])
	var free: float = from[1].distance_to(horde._pos[ids[1]])
	_check(group, "si muove a metà velocità (%.2f contro %.2f)" % [slowed, free], free > 1.0 and absf(slowed / free - 0.5) <= 0.1, "rapporto %.2f" % (slowed / maxf(free, 0.001)))
	await _wait(0.5 + TIME_TOLERANCE)
	_check(group, "dopo 1,5 s non è più rallentato", not _has(ids[0], Horde.STATUS_SLOW), "stati %d" % horde.status_of(ids[0]))


# --- Sbilanciato -------------------------------------------------------------

func _test_unbalanced() -> void:
	var group: String = "Sbilanciato"
	await _clear()
	var ids: PackedInt32Array = _place(STATIC, [_at(-4.0, -3.0), _at(4.0, -3.0)])
	var resists: int = _place(METAL, [_at(0.0, -5.0)])[0]
	var i: int = ids[0]
	# Il colpo che lo sbilancia (un colpo di lancio, con danno) non lo manda a terra.
	var opener: AttackInfo = _launch_hit(1.0, null)
	opener.unbalance_seconds = 3.0
	_hit_one(i, opener)
	_hit_one(resists, opener)
	_hit_one(ids[1], opener)
	_check(group, "il colpo che lo sbilancia non lo manda a terra", _has(i, Horde.STATUS_UNBALANCED) and horde._state[i] != Horde.STATE_DOWNED and _near(horde._unbalance_left[i], 3.0), "stati %d" % horde.status_of(i))
	_knockdowns = 0
	# Un attacco base (non manda mai a terra) e uno scatto di un'area a terra no.
	var base: AttackInfo = AttackInfo.new(1.0, null, false)
	base.leaves_mark = false
	_hit_one(i, base)
	var tick: AttackInfo = AttackInfo.new(1.0, null, true)
	tick.leaves_mark = false
	_hit_one(i, tick)
	_check(group, "un attacco base e lo scatto di un'area a terra non lo fanno cadere", horde._state[i] != Horde.STATE_DOWNED and _has(i, Horde.STATUS_UNBALANCED) and _knockdowns == 0, "stato %d" % horde._state[i])
	# Il colpo di lancio di una tecnica, senza debolezza: a terra.
	_hit_one(i, _launch_hit(1.0, null))
	_check(group, "il prossimo colpo di tecnica lo manda a terra anche senza debolezza, e lo sbilanciato se ne va", horde._state[i] == Horde.STATE_DOWNED and not _has(i, Horde.STATUS_UNBALANCED) and _knockdowns == 1, "stato %d, stati %d, a terra %d" % [horde._state[i], horde.status_of(i), _knockdowns])
	# Chi resiste al colpo non cade (e resta sbilanciato).
	var nature: TypeData = _element_with(TypeData.ElementState.WEAKENED)
	_hit_one(resists, _launch_hit(1.0, nature))
	_check(group, "su una resistenza (Natura sul Metallo) non cade, e resta sbilanciato", horde._state[resists] != Horde.STATE_DOWNED and _has(resists, Horde.STATUS_UNBALANCED), "stato %d" % horde._state[resists])
	await _wait(3.0 + TIME_TOLERANCE)
	_check(group, "dopo 3 s non è più sbilanciato", not _has(ids[1], Horde.STATUS_UNBALANCED) and not _has(resists, Horde.STATUS_UNBALANCED), "stati %d, %d" % [horde.status_of(ids[1]), horde.status_of(resists)])
	# L'élite: lo sbilanciato vale una tacca di Squilibrio, non il knockdown.
	await _clear()
	var e: int = _place_elite(_at(0.0, -5.0))
	_elite_downs = 0
	for n: int in 3:
		var shake: AttackInfo = AttackInfo.new(0.0, null, false)
		shake.leaves_mark = false
		shake.unbalance_seconds = 3.0
		_hit_one(e, shake)
		_hit_one(e, _launch_hit(1.0, null))
		if n < 2:
			_check(group, "élite: il colpo dopo lo sbilanciato è una tacca di Squilibrio (%d di %d), non va a terra" % [n + 1, horde._kind_stagger_hits[ELITE]], horde._stagger[e] == n + 1 and horde._state[e] != Horde.STATE_DOWNED and not _has(e, Horde.STATUS_UNBALANCED), "tacche %d, stato %d" % [horde._stagger[e], horde._state[e]])
	_check(group, "élite: alla terza tacca va a terra (Squilibrio pieno)", _elite_downs == 1 and horde._state[e] == Horde.STATE_DOWNED, "a terra %d" % _elite_downs)


# --- Indebolito --------------------------------------------------------------

# Un nemico fermo che tocca il domatore: indebolito, i suoi colpi fanno meno
# male; finito l'indebolito, di nuovo il danno pieno. L'élite lo dice a chi
# tiene i suoi colpi (elites_dealt_changed).
func _test_weakened() -> void:
	var group: String = "Indebolito"
	await _clear()
	var data: EnemyData = horde.enemy_types[STATIC]
	var i: int = _place(STATIC, [_beside_tamer()])[0]
	var weak: AttackInfo = AttackInfo.new(0.0, null, false)
	weak.leaves_mark = false
	weak.weaken_fraction = 0.5
	weak.weaken_seconds = 2.6
	_hit_one(i, weak)
	_tamer_hits.clear()
	var start: float = _time
	await _wait(2.4)
	var during: Array = _tamer_hits.duplicate()
	await _wait(1.6)
	var after: Array = _tamer_hits.filter(func(h: Array) -> bool: return h[0] > start + 2.6 + TIME_TOLERANCE)
	_check(group, "i suoi colpi al domatore fanno %.1f invece di %.1f" % [data.attack_damage * 0.5, data.attack_damage], during.size() >= 2 and during.all(func(h: Array) -> bool: return _near(h[1], data.attack_damage * 0.5)), _hits_text(during))
	_check(group, "finito l'indebolito (2,6 s), di nuovo %.1f" % data.attack_damage, not after.is_empty() and after.all(func(h: Array) -> bool: return _near(h[1], data.attack_damage)) and not _has(i, Horde.STATUS_WEAKENED), _hits_text(after))
	# L'élite indebolito e corrotto: il danno dei suoi colpi.
	await _clear()
	var e: int = _place_elite(_at(0.0, -5.0))
	var id: int = horde._elite_id[e]
	var both: AttackInfo = AttackInfo.new(0.0, null, false)
	both.leaves_mark = false
	both.weaken_fraction = 0.5
	both.weaken_seconds = 5.0
	both.corrupt_seconds = 5.0
	_hit_one(e, both)
	await _frames(2)
	var expected: float = (1.0 - 0.5 * states_config.elite_effect_share) * (1.0 + states_config.corrupted_damage_dealt_bonus)
	_check(group, "élite indebolito (a metà forza) e corrotto (per intero): i suoi colpi valgono x%.3f" % expected, _elite_dealt.has(id) and _near(_elite_dealt[id], expected), "x%s" % str(_elite_dealt.get(id, "?")))


# --- Confuso -----------------------------------------------------------------

# Un nemico che cammina, confuso, vicino a un altro fermo e lontano dal
# domatore: va a colpirlo (il suo danno, a ogni giro d'attacco), non tocca il
# domatore; finito il confuso torna verso il domatore. Chi muore per i suoi
# colpi è di chi l'ha confuso. Se il domatore è più vicino, colpisce lui.
func _test_confused() -> void:
	var group: String = "Confuso"
	await _clear()
	var data: EnemyData = horde.enemy_types[WALKER]
	var victim_spot: Vector2 = _at(8.0, 0.0)
	var victim: int = _place(STATIC, [victim_spot])[0]
	# Lontano: quando il fragile muore, chi lo colpiva torna verso il domatore
	# e non deve arrivarci durante la misura.
	var fragile_spot: Vector2 = _at(-16.0, 0.0)
	var fragile: int = _place(FRAGILE, [fragile_spot])[0]
	var walkers: PackedInt32Array = _place(WALKER, [victim_spot + Vector2(0.0, 1.4), fragile_spot + Vector2(0.0, 1.4)])
	var confuse: AttackInfo = AttackInfo.new(0.0, null, false)
	confuse.leaves_mark = false
	confuse.confuse_seconds = 3.0
	confuse.source = SOURCE_B
	_hit_one(walkers[0], confuse)
	_hit_one(walkers[1], confuse)
	_check(group, "confuso per 3 s", _has(walkers[0], Horde.STATUS_CONFUSED) and _near(horde._confuse_left[walkers[0]], 3.0), "stati %d" % horde.status_of(walkers[0]))
	var hp: float = horde._hp[victim]
	_tamer_hits.clear()
	_kills.clear()
	await _wait(2.7)
	var lost: float = hp - horde._hp[victim]
	var hits: int = roundi(lost / data.attack_damage)
	_check(group, "va a colpire il nemico vicino: %d colpi da %.1f" % [hits, data.attack_damage], hits >= 2 and absf(lost - hits * data.attack_damage) <= TOLERANCE and horde._pos[walkers[0]].distance_to(victim_spot) < 1.0, "perso %.2f, a %.2f dal nemico" % [lost, horde._pos[walkers[0]].distance_to(victim_spot)])
	_check(group, "il domatore, lontano, non prende niente", _tamer_hits.is_empty(), _hits_text(_tamer_hits))
	var killed: Array = _kills.filter(func(k: Array) -> bool: return k[0] == SOURCE_B and k[3] == Horde.KILL_STATE and k[1] == null)
	_check(group, "chi muore per i suoi colpi è di chi l'ha confuso (uccisione per uno stato)", killed.size() == 1, "%d uccisioni: %s" % [_kills.size(), str(_kills)])
	await _wait(0.3 + TIME_TOLERANCE)
	hp = horde._hp[victim]
	await _wait(1.2)
	_check(group, "finito il confuso (3 s) smette di colpirlo e torna verso il domatore", not _has(walkers[0], Horde.STATUS_CONFUSED) and _near(horde._hp[victim], hp) and horde._pos[walkers[0]].distance_to(horde._tamer_pos) < victim_spot.distance_to(horde._tamer_pos) - 2.0, "perso %.2f" % (hp - horde._hp[victim]))
	# Il domatore più vicino del nemico: colpisce il domatore.
	await _clear()
	var near_tamer: int = _place(WALKER, [_beside_tamer()])[0]
	_place(STATIC, [_beside_tamer() + Vector2(2.4, 0.0)])
	_hit_one(near_tamer, confuse)
	_tamer_hits.clear()
	await _wait(1.5)
	_check(group, "se il domatore è il più vicino, colpisce il domatore", not _tamer_hits.is_empty() and horde._confuse_victim[near_tamer] == -1, _hits_text(_tamer_hits))
	# L'élite: dura meno, e intanto non lancia i suoi colpi.
	await _clear()
	var e: int = _place_elite(_at(0.0, -5.0))
	var id: int = horde._elite_id[e]
	_hit_one(e, confuse)
	await _frames(2)
	var expected: float = 3.0 * states_config.elite_effect_share
	_check(group, "élite: confuso per %.1f s invece di 3 (x%.1f), e intanto non lancia i suoi colpi" % [expected, states_config.elite_effect_share], absf(horde._confuse_left[e] - expected) <= TIME_TOLERANCE and _elite_held.get(id, 0) == 1, "restano %.2f s, fermo %s" % [horde._confuse_left[e], str(_elite_held.get(id, "?"))])


# --- Carico ------------------------------------------------------------------

# Un nemico carico con due vicini (entro il raggio della scarica) e uno più
# in là: il colpo che lo prende fa scattare la scarica, a lui e ai vicini, e il
# carico se ne va. Il colpo che carica non scarica; un colpo di Fulmine su un
# carico scarica e ricarica. Chi muore per la scarica è di chi l'ha caricato.
func _test_charged() -> void:
	var group: String = "Carico"
	await _clear()
	var c: Vector2 = _at(0.0, -5.0)
	var ids: PackedInt32Array = _place(STATIC, [c, c + Vector2(1.2, 0.0), c + Vector2(0.0, 1.2), c + Vector2(-states_config.charge_radius - 1.5, 0.0)])
	var fragile: int = _place(FRAGILE, [c + Vector2(-1.0, -1.0)])[0]
	# La scarica cerca i vicini nella griglia dell'orda, rifatta a ogni frame.
	await _frames(2)
	var charge: AttackInfo = AttackInfo.new(PROBE_DAMAGE, null, false)
	charge.leaves_mark = false
	charge.charge_seconds = 4.0
	charge.source = SOURCE_A
	var before: PackedFloat32Array = _hps(ids)
	_hit_one(ids[0], charge)
	var lost: PackedFloat32Array = _lost(ids, before)
	_check(group, "il colpo che carica non scarica (solo il suo danno)", _near(lost[0], PROBE_DAMAGE) and _near(lost[1], 0.0) and _has(ids[0], Horde.STATUS_CHARGED) and _near(horde._charge_left[ids[0]], 4.0), "persi %s" % str(lost))
	_chains.clear()
	_kills.clear()
	before = _hps(ids)
	var probe: AttackInfo = AttackInfo.new(PROBE_DAMAGE, null, false)
	probe.leaves_mark = false
	_hit_one(ids[0], probe)
	lost = _lost(ids, before)
	var boom: float = states_config.charge_damage
	_check(group, "il prossimo colpo fa scattare la scarica: lui %.1f + %.1f, i vicini %.1f, quello più in là niente" % [PROBE_DAMAGE, boom, boom], _near(lost[0], PROBE_DAMAGE + boom) and _near(lost[1], boom) and _near(lost[2], boom) and _near(lost[3], 0.0), "persi %s" % str(lost))
	_check(group, "il carico se ne va", not _has(ids[0], Horde.STATUS_CHARGED), "stati %d" % horde.status_of(ids[0]))
	var lightning: TypeData = _element_with(TypeData.ElementState.CHARGED)
	_check(group, "si vede: lampi dal carico ai nemici presi, del colore del Fulmine", _chains.size() == 1 and (_chains[0][0] as PackedVector2Array).size() == 6 and _chains[0][1] == lightning, "%d lampi" % _chains.size())
	var fragile_dead: bool = horde._hp[fragile] <= 0.0
	# Le uccisioni si annunciano al frame dopo.
	await _frames(2)
	var killed: Array = _kills.filter(func(k: Array) -> bool: return k[0] == SOURCE_A and k[3] == Horde.KILL_STATE)
	_check(group, "il fragile vicino muore per la scarica, ed è di chi l'aveva caricato", killed.size() == 1 and fragile_dead, "%d uccisioni" % killed.size())
	before = _hps(ids)
	_hit_one(ids[0], probe)
	lost = _lost(ids, before)
	_check(group, "un colpo dopo: niente più scarica", _near(lost[0], PROBE_DAMAGE) and _near(lost[1], 0.0), "persi %s" % str(lost))
	# Un colpo di Fulmine su un carico: scarica, e lo ricarica.
	_hit_one(ids[1], charge)
	before = _hps(ids)
	_hit_one(ids[1], charge)
	lost = _lost(ids, before)
	_check(group, "un colpo che carica su un carico: scarica e lo ricarica", _near(lost[1], PROBE_DAMAGE + boom) and _near(lost[0], boom) and _has(ids[1], Horde.STATUS_CHARGED), "persi %s" % str(lost))
	await _wait(4.0 + TIME_TOLERANCE)
	before = _hps(ids)
	_hit_one(ids[1], probe)
	lost = _lost(ids, before)
	_check(group, "dopo 4 s il carico se ne va da solo (niente scarica)", not _has(ids[1], Horde.STATUS_CHARGED) and _near(lost[1], PROBE_DAMAGE) and _near(lost[0], 0.0), "persi %s" % str(lost))
	# L'élite carico scarica come gli altri.
	await _clear()
	var e: int = _place_elite(c)
	var near: int = _place(STATIC, [c + Vector2(1.5, 0.0)])[0]
	await _frames(2)
	_hit_one(e, charge)
	var hp_near: float = horde._hp[near]
	_hit_one(e, probe)
	_check(group, "élite: carico, il colpo dopo fa scattare la scarica anche su di lui", _near(hp_near - horde._hp[near], boom), "il vicino ha perso %.2f" % (hp_near - horde._hp[near]))


# --- Armatura rotta ----------------------------------------------------------

func _test_armor_broken() -> void:
	var group: String = "Armatura rotta"
	await _clear()
	var i: int = _place(STATIC, [_at(0.0, -5.0)])[0]
	var broken: AttackInfo = AttackInfo.new(0.0, null, false)
	broken.leaves_mark = false
	broken.armor_break_bonus = 0.2
	broken.armor_break_seconds = 2.0
	_hit_one(i, broken)
	_check(group, "prende +20%% da tutti (%.1f invece di %.1f)" % [PROBE_DAMAGE * 1.2, PROBE_DAMAGE], _near(_probe(i), PROBE_DAMAGE * 1.2), "")
	var strong: AttackInfo = AttackInfo.new(0.0, null, false)
	strong.leaves_mark = false
	strong.armor_break_bonus = 0.5
	strong.armor_break_seconds = 1.0
	_hit_one(i, strong)
	_hit_one(i, broken)
	_check(group, "tiene la più forte (+50%%) e la più lunga (2 s)", _near(horde._armor_bonus[i], 0.5) and _near(horde._armor_left[i], 2.0) and _near(_probe(i), PROBE_DAMAGE * 1.5), "+%.2f per %.2f s" % [horde._armor_bonus[i], horde._armor_left[i]])
	await _wait(2.0 + TIME_TOLERANCE)
	_check(group, "dopo 2 s se ne va", not _has(i, Horde.STATUS_ARMOR_BROKEN) and _near(_probe(i), PROBE_DAMAGE), "stati %d" % horde.status_of(i))


# --- Corrotto ----------------------------------------------------------------

# Il doppio taglio (DESIGN.md): prende più danno dalla squadra e ne fa di più
# al domatore. Viene dallo stato, non dal segno (risposta 1 di Davide).
func _test_corrupted() -> void:
	var group: String = "Corrotto"
	await _clear()
	var corruption: TypeData = _element_with(TypeData.ElementState.CORRUPTED)
	var ids: PackedInt32Array = _place(STATIC, [_at(-3.0, -5.0), _at(3.0, -5.0)])
	var taint: AttackInfo = AttackInfo.new(0.0, null, false)
	taint.leaves_mark = false
	taint.corrupt_seconds = 2.0
	_hit_one(ids[0], taint)
	_hit_one(ids[1], AttackInfo.new(0.0, corruption, false))
	var taken: float = PROBE_DAMAGE * (1.0 + states_config.corrupted_damage_taken_bonus)
	_check(group, "prende +%d%% da tutti" % roundi(states_config.corrupted_damage_taken_bonus * 100.0), _near(_probe(ids[0]), taken), "")
	_check(group, "il solo segno della Corruzione non fa prendere più danno", horde._mark[ids[1]] == horde._type_index.get(corruption, -1) and not _has(ids[1], Horde.STATUS_CORRUPTED) and _near(_probe(ids[1]), PROBE_DAMAGE), "")
	await _wait(2.0 + TIME_TOLERANCE)
	_check(group, "dopo 2 s non è più corrotto", not _has(ids[0], Horde.STATUS_CORRUPTED) and _near(_probe(ids[0]), PROBE_DAMAGE), "stati %d" % horde.status_of(ids[0]))
	# Fa più danno al domatore.
	await _clear()
	var data: EnemyData = horde.enemy_types[STATIC]
	var i: int = _place(STATIC, [_beside_tamer()])[0]
	taint.corrupt_seconds = 2.6
	_hit_one(i, taint)
	_tamer_hits.clear()
	await _wait(2.4)
	var dealt: float = data.attack_damage * (1.0 + states_config.corrupted_damage_dealt_bonus)
	_check(group, "i suoi colpi al domatore fanno %.1f invece di %.1f" % [dealt, data.attack_damage], _tamer_hits.size() >= 2 and _tamer_hits.all(func(h: Array) -> bool: return _near(h[1], dealt)), _hits_text(_tamer_hits))
	# Chi muore corrotto lo dice l'uccisione (imprese, Divorare).
	_kills.clear()
	_hit_one(i, _kill_attack())
	await _frames(2)
	_check(group, "chi muore corrotto è contato come corrotto", _kills.size() == 1 and _kills[0][2] == 1, str(_kills))


# --- Stordito e terrorizzato ---------------------------------------------------

func _test_control() -> void:
	var group: String = "Stordito e terrorizzato"
	await _clear()
	var stunned: int = _place(STATIC, [_beside_tamer()])[0]
	var hold: AttackInfo = AttackInfo.new(0.0, null, false)
	hold.leaves_mark = false
	hold.stun_seconds = 1.5
	_hit_one(stunned, hold)
	_tamer_hits.clear()
	await _wait(1.2)
	_check(group, "lo stordito non attacca", _tamer_hits.is_empty() and _has(stunned, Horde.STATUS_STUN), _hits_text(_tamer_hits))
	await _wait(1.3)
	_check(group, "finito lo stordito torna ad attaccare", not _tamer_hits.is_empty() and not _has(stunned, Horde.STATUS_STUN), _hits_text(_tamer_hits))
	await _clear()
	var scared: int = _place(WALKER, [_beside_tamer()])[0]
	var fear: AttackInfo = AttackInfo.new(0.0, null, false)
	fear.leaves_mark = false
	fear.terror_seconds = 1.5
	_hit_one(scared, fear)
	_tamer_hits.clear()
	await _wait(1.3)
	_check(group, "il terrorizzato scappa e non attacca", _tamer_hits.is_empty() and horde._pos[scared].distance_to(horde._tamer_pos) > 3.0, "a %.2f dal domatore" % horde._pos[scared].distance_to(horde._tamer_pos))


# --- Gli élite: tutto quello che non è danno vale metà -------------------------

# Lo stesso colpo su un nemico comune e su un élite, lontani fra loro.
func _test_elites() -> void:
	var group: String = "Élite a metà"
	await _clear()
	var common: int = _place(STATIC, [_at(-6.0, -4.0)])[0]
	var elite: int = _place_elite(_at(6.0, -4.0))
	var hit: AttackInfo = AttackInfo.new(10.0, null, false)
	hit.leaves_mark = false
	hit.slow_fraction = 0.4
	hit.slow_seconds = 4.0
	hit.stun_seconds = 2.0
	hit.terror_seconds = 2.0
	hit.unbalance_seconds = 2.0
	hit.weaken_fraction = 0.4
	hit.weaken_seconds = 4.0
	hit.haste_fraction = 0.4
	hit.haste_seconds = 4.0
	hit.pin_seconds = 2.0
	hit.burn_damage_per_second = 3.0
	hit.burn_seconds = 4.0
	hit.corrupt_seconds = 4.0
	hit.armor_break_bonus = 0.3
	hit.armor_break_seconds = 4.0
	var full: PackedFloat32Array = [horde._hp[common], horde._hp[elite]]
	for i: int in [common, elite]:
		_hit_one(i, hit)
	_check(group, "il danno è intero", _near(full[1] - horde._hp[elite], full[0] - horde._hp[common]), "comune %.2f, élite %.2f" % [full[0] - horde._hp[common], full[1] - horde._hp[elite]])
	for row: Array in [["stordito", horde._stun_left], ["terrorizzato", horde._terror_left], ["sbilanciato", horde._unbalance_left], ["inchiodato", horde._pin_left]]:
		_check(group, "%s per metà del tempo" % row[0], row[1][common] > 0.5 and absf(row[1][elite] - row[1][common] * 0.5) <= 0.05, "comune %.2f s, élite %.2f s" % [row[1][common], row[1][elite]])
	_check(group, "rallentato di metà", is_equal_approx(1.0 - horde._slow_factor[elite], (1.0 - horde._slow_factor[common]) * 0.5), "comune %.2f, élite %.2f" % [horde._slow_factor[common], horde._slow_factor[elite]])
	_check(group, "bruciatura, corrotto e armatura rotta interi (fanno danno)", _near(horde._burn_dps[elite], horde._burn_dps[common]) and _near(horde._corrupt_left[elite], horde._corrupt_left[common]) and _near(horde._armor_left[elite], horde._armor_left[common]), "%.2f / %.2f" % [horde._burn_dps[elite], horde._burn_dps[common]])
	# Le spinte: metà strada, e non più zero.
	await _clear()
	common = _place(STATIC, [_at(-6.0, -4.0)])[0]
	elite = _place_elite(_at(6.0, -4.0))
	var push: AttackInfo = AttackInfo.new(1.0, null, false)
	push.leaves_mark = false
	push.knockback = 3.0
	for i: int in [common, elite]:
		var from: Vector2 = horde._pos[i] - Vector2(0.4, 0.0)
		horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, from, from, 1.0, push)
	_check(group, "spinto di metà", horde._knock[common].length() > 0.1 and is_equal_approx(horde._knock[elite].length(), horde._knock[common].length() * 0.5), "comune %.2f, élite %.2f" % [horde._knock[common].length(), horde._knock[elite].length()])


# --- Chomp: più danno su chi ha lo stato del suo elemento ---------------------

func _test_chomp() -> void:
	var group: String = "Chomp"
	await _clear()
	var spots: Array[Vector2] = []
	for k: int in 8:
		spots.append(_at(-7.0 + k * 2.0, -5.0))
	var ids: PackedInt32Array = _place(STATIC, spots)
	var elements: Array[TypeData] = type_chart.elements()
	var all_ok: bool = true
	var detail: PackedStringArray = PackedStringArray()
	for k: int in elements.size():
		var element: TypeData = elements[k]
		var i: int = ids[k]
		_hit_one(i, _state_of(element))
		var expected: float = PROBE_DAMAGE * 2.0 * horde._taken_multiplier(i)
		if element.element_state == TypeData.ElementState.CHARGED:
			expected += states_config.charge_damage
		var bite: AttackInfo = AttackInfo.new(PROBE_DAMAGE, element, false)
		bite.leaves_mark = false
		bite.state_multiplier = 2.0
		var hp: float = horde._hp[i]
		_hit_one(i, bite)
		var lost: float = hp - horde._hp[i]
		var ok: bool = horde._has_element_state(i, element.element_state) or element.element_state == TypeData.ElementState.CHARGED
		ok = ok and _near(lost, expected)
		all_ok = all_ok and ok
		detail.append("%s %.2f (atteso %.2f)" % [element.display_name, lost, expected])
	_check(group, "per ognuno degli 8 elementi, il morso fa x2 su chi ha il suo stato", all_ok, ", ".join(detail))


# --- Le reazioni che usano gli stati (le prova tutte test_reactions) -------

func _test_reactions() -> void:
	var group: String = "Reazioni"
	await _clear()
	var ids: PackedInt32Array = _place(STATIC, [_at(-3.0, -5.0), _at(3.0, -5.0)])
	# Ruggine (passo M32): gli stati che ha addosso durano il doppio.
	var rust: ReactionData = _reaction_with(&"state_time_multiplier")
	_check(group, "c'è una reazione che allunga gli stati (%s)" % (rust.display_name if rust != null else "?"), rust != null and rust.state_time_multiplier > 1.0, "")
	if rust != null:
		var broken: AttackInfo = AttackInfo.new(0.0, null, false)
		broken.leaves_mark = false
		broken.armor_break_bonus = 0.2
		broken.armor_break_seconds = 3.0
		_hit_one(ids[0], broken)
		var before: float = horde._armor_left[ids[0]]
		_react(ids[0], rust)
		_check(group, "%s: l'armatura rotta che c'era dura %s volte (%.2f s invece di %.2f), forte uguale" % [rust.display_name, str(rust.state_time_multiplier), horde._armor_left[ids[0]], before], _has(ids[0], Horde.STATUS_ARMOR_BROKEN) and _near(horde._armor_bonus[ids[0]], 0.2) and _near(horde._armor_left[ids[0]], before * rust.state_time_multiplier), "stati %d" % horde.status_of(ids[0]))
	# Incendio: la sua bruciatura non fa crescere quella che c'è.
	var hot: ReactionData = _reaction_with(&"burn_seconds")
	_check(group, "c'è una reazione che brucia (%s)" % (hot.display_name if hot != null else "?"), hot != null and hot.burn_damage_per_second > 0.0, "")
	if hot != null:
		_hit_one(ids[1], _burn(1.0, 2.0, true))
		_react(ids[1], hot)
		_check(group, "%s: brucia (%.1f al secondo) ma non fa crescere la bruciatura" % [hot.display_name, hot.burn_damage_per_second], _has(ids[1], Horde.STATUS_BURN) and horde._burn_steps[ids[1]] == 0 and _near(horde._burn_dps[ids[1]], maxf(1.0, hot.burn_damage_per_second)), _burn_text(ids[1]))


# --- 300 nemici con tutti gli stati --------------------------------------------

# Quanto tempo prende l'orda a ogni frame con 300 nemici: senza stati, poi con
# tutti gli stati (a spicchi, uno per stato; i carichi presi da un colpo
# leggero ogni mezzo secondo, così scaricano). Lo misura facendo andare lei
# stessa l'orda (solo l'orda) e il frame intero.
func _test_stress() -> void:
	var group: String = "300 nemici"
	await _clear()
	_spawn_stress()
	var spawned: int = horde._count
	await _wait(STRESS_GATHER)
	var gathered: int = horde._count
	_manual_horde = true
	horde.set_process(false)
	_horde_ms.clear()
	_frame_ms.clear()
	_last_ticks = Time.get_ticks_usec()
	await _wait(STRESS_SECONDS)
	var plain_horde: float = _mean(_horde_ms)
	var plain_frame: float = _mean(_frame_ms)
	_states_on_everyone()
	_horde_ms.clear()
	_frame_ms.clear()
	var tick_left: float = 0.0
	var end: float = _time + STRESS_SECONDS
	while _time < end:
		await get_tree().process_frame
		tick_left -= get_process_delta_time()
		if tick_left <= 0.0:
			tick_left = 0.5
			_tap_everyone()
	var states_horde: float = _mean(_horde_ms)
	var states_frame: float = _mean(_frame_ms)
	_manual_horde = false
	horde.set_process(true)
	var confused: int = 0
	for i: int in horde._count:
		confused += 1 if _has(i, Horde.STATUS_CONFUSED) else 0
	print("300 nemici: orda %.2f ms a frame senza stati, %.2f ms con tutti gli stati (al massimo %.2f); frame intero %.2f e %.2f ms (prima di questo passo, con la prova vecchia a 4 stati: %.1f ms)." % [plain_horde, states_horde, _max(_horde_ms), plain_frame, states_frame, BEFORE_FRAME_MS])
	# Le scariche, nella folla fitta, uccidono qualcuno: è giusto così.
	_check(group, "ci sono (%d nati, %d dopo il raduno, %d alla fine) e hanno gli stati (%d confusi)" % [spawned, gathered, horde._count, confused], spawned == STRESS_COUNT and gathered == STRESS_COUNT and confused >= 10, "")


func _spawn_stress() -> void:
	for n: int in STRESS_COUNT:
		horde.spawn(1, STRESS_KINDS[n % STRESS_KINDS.size()])


func _states_on_everyone() -> void:
	var states: Array[AttackInfo] = []
	for element: TypeData in type_chart.elements():
		var attack: AttackInfo = _long(_state_of(element))
		# Una bruciatura che non uccide nessuno durante la misura.
		if attack.burn_damage_per_second > 0.0:
			attack.burn_damage_per_second = 0.01
		states.append(attack)
	for k: int in states.size():
		var direction: Vector2 = Vector2.from_angle(TAU * k / states.size())
		var tamer: Vector2 = horde._tamer_pos
		horde.on_area_damage_requested(TechniqueData.Shape.CONE, tamer, tamer + direction * 100.0, 360.0 / states.size(), states[k])


# Un colpo leggero a tutti: i carichi scaricano; poi si ricaricano (il loro spicchio).
func _tap_everyone() -> void:
	var tap: AttackInfo = AttackInfo.new(0.001, null, false)
	tap.leaves_mark = false
	var tamer: Vector2 = horde._tamer_pos
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, tamer, tamer, 1000.0, tap)
	var lightning: TypeData = _element_with(TypeData.ElementState.CHARGED)
	var k: int = type_chart.elements().find(lightning)
	var count: int = type_chart.elements().size()
	var recharge: AttackInfo = AttackInfo.new(0.0, null, false)
	recharge.leaves_mark = false
	recharge.charge_seconds = 60.0
	horde.on_area_damage_requested(TechniqueData.Shape.CONE, tamer, tamer + Vector2.from_angle(TAU * k / count) * 100.0, 360.0 / count, recharge)


# --- Le pose -------------------------------------------------------------------

# Dieci nemici attorno al domatore, ognuno con uno stato (gli 8 degli elementi,
# stordito e terrorizzato), e uno in mezzo con tutti; si rinnovano.
func _play_pose_states() -> void:
	await _wait_ready()
	var kinds: PackedInt32Array = [SPRITE, 6, 7]
	var ring: Array[Vector2] = []
	for k: int in 10:
		ring.append(_at(0.0, 0.0) + Vector2.from_angle(TAU * k / 10.0 - PI * 0.5) * 3.2)
	while true:
		await _clear()
		var ids: PackedInt32Array = PackedInt32Array()
		for k: int in ring.size():
			ids.append(_place(kinds[k % kinds.size()], [ring[k]])[0])
		var all_one: int = _place(SPRITE, [_at(0.0, -1.6)])[0]
		var elements: Array[TypeData] = type_chart.elements()
		for k: int in elements.size():
			_hit_one(ids[k], _long(_state_of(elements[k])))
		var hold: AttackInfo = AttackInfo.new(0.0, null, false)
		hold.leaves_mark = false
		hold.stun_seconds = 60.0
		_hit_one(ids[8], hold)
		var fear: AttackInfo = AttackInfo.new(0.0, null, false)
		fear.leaves_mark = false
		fear.terror_seconds = 1.0
		_hit_one(ids[9], fear)
		_hit_one(all_one, _long(_all_states()))
		_label.text = "Posa 1: uno stato per nemico, in mezzo tutti (tessere sotto i piedi)"
		await _wait(6.0)


func _play_pose_stress() -> void:
	await _wait_ready()
	_spawn_stress()
	await _wait(STRESS_GATHER)
	while true:
		_states_on_everyone()
		_label.text = "Posa 2: 300 nemici con tutti gli stati"
		await _wait(0.5)
		_tap_everyone()
		await _wait(4.5)


# --- Aiuti ----------------------------------------------------------------------

# Un colpo con lo stato dell'elemento element, coi suoi numeri (come una
# mossa normale di quell'elemento), senza danno né segno.
func _state_of(element: TypeData) -> AttackInfo:
	var attack: AttackInfo = AttackInfo.new(0.0, null, false)
	attack.leaves_mark = false
	var move: TechniqueData = TechniqueData.new()
	move.type = element
	move.fill_states(attack)
	return attack


# Tutti gli 8 stati degli elementi insieme, a lungo.
func _all_states() -> AttackInfo:
	var every: AttackInfo = AttackInfo.new(0.0, null, false)
	every.leaves_mark = false
	for element: TypeData in type_chart.elements():
		var one: AttackInfo = _state_of(element)
		every.burn_damage_per_second = maxf(every.burn_damage_per_second, one.burn_damage_per_second * 0.01)
		every.burn_seconds = maxf(every.burn_seconds, one.burn_seconds)
		every.slow_fraction = maxf(every.slow_fraction, one.slow_fraction)
		every.slow_seconds = maxf(every.slow_seconds, one.slow_seconds)
		every.unbalance_seconds = maxf(every.unbalance_seconds, one.unbalance_seconds)
		every.weaken_fraction = maxf(every.weaken_fraction, one.weaken_fraction)
		every.weaken_seconds = maxf(every.weaken_seconds, one.weaken_seconds)
		every.confuse_seconds = maxf(every.confuse_seconds, one.confuse_seconds)
		every.charge_seconds = maxf(every.charge_seconds, one.charge_seconds)
		every.armor_break_bonus = maxf(every.armor_break_bonus, one.armor_break_bonus)
		every.armor_break_seconds = maxf(every.armor_break_seconds, one.armor_break_seconds)
		every.corrupt_seconds = maxf(every.corrupt_seconds, one.corrupt_seconds)
	return _long(every)


# Lo stesso colpo, con tutti gli stati lunghi un minuto.
func _long(attack: AttackInfo) -> AttackInfo:
	for field: StringName in [&"burn_seconds", &"slow_seconds", &"unbalance_seconds", &"weaken_seconds", &"confuse_seconds", &"charge_seconds", &"armor_break_seconds", &"corrupt_seconds"]:
		if attack.get(field) > 0.0:
			attack.set(field, 60.0)
	return attack


func _burn(dps: float, seconds: float, grows: bool, source: int = AttackInfo.SOURCE_NONE) -> AttackInfo:
	var attack: AttackInfo = AttackInfo.new(0.0, null, false)
	attack.leaves_mark = false
	attack.burn_damage_per_second = dps
	attack.burn_seconds = seconds
	attack.burn_grows = grows
	attack.source = source
	return attack


# Il colpo di lancio di una tecnica: può mandare a terra e far reagire.
func _launch_hit(damage: float, element: TypeData) -> AttackInfo:
	var attack: AttackInfo = AttackInfo.new(damage, element, true)
	attack.can_react = true
	attack.leaves_mark = element != null
	return attack


func _kill_attack() -> AttackInfo:
	var kill: AttackInfo = AttackInfo.new(KILL_DAMAGE, null, false)
	kill.leaves_mark = false
	return kill


# Fa scattare la reazione su un nemico: il segno di un elemento, poi il colpo
# di lancio dell'altro.
func _react(i: int, reaction: ReactionData) -> void:
	_hit_one(i, AttackInfo.new(0.0, reaction.element_a, false))
	var trigger: AttackInfo = _launch_hit(0.0, reaction.element_b)
	trigger.can_knock_down = false
	_hit_one(i, trigger)


func _reaction_with(field: StringName) -> ReactionData:
	for reaction: ReactionData in type_chart.reactions:
		if reaction.get(field) > 0.0:
			return reaction
	return null


func _element_with(state: TypeData.ElementState) -> TypeData:
	for element: TypeData in type_chart.elements():
		if element.element_state == state:
			return element
	return null


func _hit_one(i: int, attack: AttackInfo) -> void:
	attack.single_target = true
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, horde._pos[i], horde._pos[i], ONE_RADIUS, attack)


func _probe(i: int) -> float:
	var before: float = horde._hp[i]
	var probe: AttackInfo = AttackInfo.new(PROBE_DAMAGE, null, false)
	probe.leaves_mark = false
	_hit_one(i, probe)
	return before - horde._hp[i]


func _has(i: int, bit: int) -> bool:
	return horde.status_of(i) & bit != 0


# Un punto rispetto al domatore.
func _at(x: float, z: float) -> Vector2:
	return horde._tamer_pos + Vector2(x, z)


# Un posto dove un nemico tocca il domatore.
func _beside_tamer() -> Vector2:
	return horde._tamer_pos + Vector2(horde.tamer_data.radius + 0.4, 0.0)


func _place(kind: int, points: Array[Vector2]) -> PackedInt32Array:
	var first: int = horde._count
	horde.spawn(points.size(), kind)
	var ids: PackedInt32Array = PackedInt32Array()
	for k: int in points.size():
		horde._pos[first + k] = points[k]
		ids.append(first + k)
	return ids


func _place_elite(point: Vector2) -> int:
	horde.on_elite_requested(horde.enemy_types[ELITE])
	var i: int = horde._count - 1
	horde._pos[i] = point
	return i


# Toglie tutti i nemici (anche gli élite: spariscono subito).
func _clear() -> void:
	var tamer: Vector2 = horde._tamer_pos
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, tamer, tamer, 1000.0, _kill_attack())
	await _frames(3)
	_check("Pulizia", "nessun nemico rimasto", horde._count == 0, "%d" % horde._count)


func _hps(ids: PackedInt32Array) -> PackedFloat32Array:
	var hp: PackedFloat32Array = PackedFloat32Array()
	for i: int in ids:
		hp.append(horde._hp[i])
	return hp


func _lost(ids: PackedInt32Array, before: PackedFloat32Array) -> PackedFloat32Array:
	var lost: PackedFloat32Array = PackedFloat32Array()
	for k: int in ids.size():
		lost.append(snappedf(before[k] - horde._hp[ids[k]], 0.0001))
	return lost


func _burn_text(i: int) -> String:
	return "%.2f al secondo, %.2f s, %d passi" % [horde._burn_dps[i], horde._burn_left[i], horde._burn_steps[i]]


func _hits_text(hits: Array) -> String:
	return str(hits.map(func(h: Array) -> float: return snappedf(h[1], 0.01)))


func _mean(values: PackedFloat32Array) -> float:
	var total: float = 0.0
	for value: float in values:
		total += value
	return total / maxi(values.size(), 1)


func _max(values: PackedFloat32Array) -> float:
	var best: float = 0.0
	for value: float in values:
		best = maxf(best, value)
	return best


func _wait_ready() -> void:
	var waited: int = 0
	while horde._spawn_outline.is_empty() and waited < 300:
		await _frames(1)
		waited += 1


func _wait(seconds: float) -> void:
	var end: float = _time + seconds
	while _time < end:
		await get_tree().process_frame


func _frames(count: int) -> void:
	for n: int in count:
		await get_tree().process_frame


func _near(value: float, expected: float) -> bool:
	return absf(value - expected) <= TOLERANCE * maxf(absf(expected), 1.0)


func _check(group: String, what: String, ok: bool, detail: String) -> void:
	_checks += 1
	print("  [%s] %s: %s (%s)" % ["ok" if ok else "NO", group, what, detail])
	if not ok:
		_failures.append("%s: %s (%s)" % [group, what, detail])


func _finish() -> void:
	var title: String = "Stati dei nemici"
	if _failures.is_empty():
		print("%s: tutto come previsto (%d controlli)." % [title, _checks])
		_label.text = "%s: tutto come previsto (%d controlli)." % [title, _checks]
	else:
		print("%s: qualcosa non va (%d controlli su %d):" % [title, _failures.size(), _checks])
		for line: String in _failures:
			print("  - " + line)
		_label.text = "%s: %d controlli non vanno (vedi Output)" % [title, _failures.size()]
	if _quit_at_end:
		get_tree().quit()


func _on_defeated(sources: PackedInt32Array, techniques: Array[TechniqueData], _kinds: Array[EnemyData], corrupted: PackedByteArray, causes: PackedByteArray, positions: PackedVector2Array) -> void:
	for k: int in sources.size():
		_kills.append([sources[k], techniques[k], corrupted[k], causes[k], positions[k]])
