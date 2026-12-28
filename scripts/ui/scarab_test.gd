class_name ScarabTest
extends NewLineTest
## Lo scarabeo nella partita (docs/nuovo_sistema/primo-gruppo.md e firme.md): il calore, la
## Vampa, Heatseeker, Fire Lily, le tre passive e come evolve.
## Scena: scenes/tests/test_scarab.tscn. Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo dati, calore, vampa, cerca, giglio, corazza, copre, goloso, mira o cresce
##   --shots=<cartella> fotografa i momenti (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

const SCARAB_GROUPS: PackedStringArray = ["dati", "calore", "vampa", "cerca", "giglio", "corazza", "copre", "goloso", "mira", "cresce"]
const SCARAB_EXPECTED: int = 50
const SEEK: String = "signatures/heatseeker"
const LILY: String = "signatures/fire_lily"
const RAM: String = "body/battering_ram"


func _file_name() -> String:
	return "scarabeo"


func _own_moves() -> PackedStringArray:
	return [SEEK, LILY, HIT, "fire/hot_breath", "common/stuzzica"]


func _mate_moves() -> PackedStringArray:
	return [HIT, "fire/hot_breath"]


func _groups() -> PackedStringArray:
	return SCARAB_GROUPS


func _expected() -> int:
	return SCARAB_EXPECTED


# --- Il calore ---

func _test_calore() -> void:
	var from: Vector2 = _at(SELF)
	_hold(0.0)
	await _frames(60)
	_check(_held() == 0.0, "da freddo, se nessuno brucia, resta freddo", _held())
	var i: int = _place(from + Vector2(2.0, 0.0))
	_ignite(i)
	await _frames(120)
	_check(_held() > 1.5 and _held() < 2.4, "vicino a chi brucia sale di uno al secondo, anche se il fuoco è del furetto", _held())
	_check(_game.get_node("Hud").shown_gauge(SELF).begins_with("Calore ") and _wheel.tab_line(SELF).contains("calore"), "si legge nella scheda e nella lista del Focus", [_game.get_node("Hud").shown_gauge(SELF), _wheel.tab_line(SELF)])
	await _photo("calore")
	await _clear()
	_hold(5.0)
	await _frames(120)
	_check(_held() < 4.7 and _held() > 4.2, "lontano dal fuoco scende piano", _held())
	var far: int = _place(_at(SELF) + Vector2(12.0, 0.0))
	_ignite(far)
	var before: float = _held()
	await _frames(12)
	_check(_held() < before, "chi brucia lontano non lo scalda", [before, _held()])
	await _clear()
	# Dove va: verso il fuoco, non verso la folla.
	for k: int in 6:
		_place(_tamer_at() + Vector2(-8.0, 0.4 * k))
	var fire: int = _place(_tamer_at() + Vector2(8.0, 0.0))
	_ignite(fire)
	await _frames(150)
	_check(_at(SELF).x > _tamer_at().x + 3.0, "cammina verso chi brucia, anche se la folla è dall'altra parte", _at(SELF) - _tamer_at())
	await _clear()


func _tamer_at() -> Vector2:
	return _squad._tamer_pos


# --- Vampa ---

func _test_vampa() -> void:
	var from: Vector2 = _at(SELF)
	var reach: float = _line.base_attack_range
	var near: int = _place(from + Vector2(reach - 0.3, 0.0))
	var wide: int = _place(from + Vector2(reach * 1.7, 0.0))
	_hold(0.0)
	await _base()
	_check(_horde._hp[near] < LIFE and _horde._hp[wide] == LIFE and _marked_by(near, "fire"), "da freddo prende solo chi è attaccato, e lascia il segno del Fuoco", [_horde._hp[near], _horde._hp[wide]])
	_hold(10.0)
	await _base()
	await _photo("vampa_calda")
	_check(_horde._hp[wide] < LIFE, "a calore pieno è larga il doppio", _horde._hp[wide])
	_hold(0.0)
	await _clear()


# --- Heatseeker ---

func _test_cerca() -> void:
	_hold(0.0)
	var from: Vector2 = _at(SELF)
	var low: int = _place(from + Vector2(-4.0, 0.0))
	var hot: int = _place(from + Vector2(9.0, 1.0))
	var by: int = _place(from + Vector2(10.0, 1.5))
	var cold: int = _place(from + Vector2(9.0, 2.2))
	_ignite(low, 1)
	_ignite(hot, 3)
	_ignite(by)
	await _frames(12)
	var at: Vector2 = _horde._pos[hot]
	await _launch(SELF, SEEK, from, from)
	_check(not _launched.is_empty() and (_launched[-1][3] as Vector2).distance_to(at) < 1.0, "va su chi brucia di più, non sul più vicino", [_launched[-1][3], at])
	await _until(func() -> bool: return _horde._hp[hot] < LIFE)
	await _photo("cerca")
	_check(_horde._hp[hot] < LIFE and _horde._hp[by] < LIFE and _horde._hp[cold] < LIFE and _horde._hp[low] == LIFE, "ferisce lui e chi gli sta attorno", [_horde._hp[hot], _horde._hp[by], _horde._hp[cold], _horde._hp[low]])
	_check(not _burning(hot) and not _burning(by) and _burning(low), "li spegne; chi è lontano continua a bruciare", [_burning(hot), _burning(by), _burning(low)])
	_check(_held() >= 2.0 and _held() < 3.0, "e si scalda di uno per ogni fuoco spento", _held())
	_check(_horde._status[hot] & Horde.STATUS_ARMOR_BROKEN == 0, "nell'orda non rompe l'armatura")
	await _frames(90)
	_check(_at(SELF).distance_to(at) < 2.0, "e resta lì", _at(SELF).distance_to(at))
	await _frames(200)
	await _clear()
	# Se nessuno brucia, in coda non parte e non spende.
	await _ready_again(SELF)
	_launched.clear()
	await _open_focus()
	_place(_at(SELF) + Vector2(3.0, 0.0))
	await _aim_at(SELF, SEEK, _at(SELF) + Vector2(3.0, 0.0))
	await _frames(3)
	_check(_says("Nessuno brucia"), "se nessuno brucia la mira lo dice", _aim.card_lines())
	await _photo("cerca_nessuno")
	await _confirm()
	_check(_squad._queue_slots.is_empty(), "e la mossa non entra in coda", _squad._queue_slots)
	# In coda c'era qualcuno che bruciava, quando tocca a lei non più: si perde, e lo scarabeo torna libero.
	var last: int = _place(_at(SELF) + Vector2(4.0, 1.0))
	_ignite(last)
	await _aim_at(SELF, SEEK, _at(SELF) + Vector2(3.0, 0.0))
	await _confirm()
	_check(_squad._queue_slots.size() == 1, "se poi qualcuno brucia entra in coda", _squad._queue_slots)
	_horde._status[last] &= ~Horde.STATUS_BURN
	_time._set_focus_active(false)
	await _until(func() -> bool: return _squad._queue_slots.is_empty(), 300)
	_check(_launched.is_empty() and _squad._queue_slots.is_empty() and _squad._held[SELF] == 0, "spento prima che parta: non parte e lui non resta bloccato", [_launched.size(), _squad._queue_slots, _squad._held[SELF]])
	await _clear()


# --- Fire Lily ---

func _test_giglio() -> void:
	_squad.set_stage(SELF, 2)
	await _frames(20)
	var from: Vector2 = _at(SELF)
	var live: TechniqueData = _live(SELF, LILY)
	var drops: PackedFloat32Array = []
	var shown: PackedFloat32Array = []
	var note: Callable = func(_shape: TechniqueData.Shape, _a: Vector2, _b: Vector2, size: float, _color: Color, _vfx: TechniqueData.Vfx, sheet: VfxSheet) -> void:
		if sheet == live.vfx_sheet:
			shown.append(size)
	_combat.hit_area_shown.connect(note)
	for heat: float in [0.0, 10.0] as Array[float]:
		from = _at(SELF)
		var near: int = _place(from + Vector2(1.6, 0.0))
		var wide: int = _place(from + Vector2(live.radius * 1.7, 0.0))
		_hold(heat)
		await _ready_again(SELF)
		await _launch(SELF, LILY, from, from)
		await _frames(8)
		await _photo("giglio_%d" % heat)
		drops.append(LIFE - _horde._hp[near])
		_check(_burning(near) and _horde._burn_steps[near] >= 3, "chi prende brucia, e già forte" if heat == 0.0 else "anche da rovente", [_burning(near), _horde._burn_steps[near]])
		_check((_horde._hp[wide] < LIFE) == (heat > 0.0), "da fredda è piccola" if heat == 0.0 else "a calore pieno arriva molto più lontano", _horde._hp[wide])
		_check(_held() < 0.5, "e il calore è finito", _held())
		await _frames(20)
		await _clear()
	_combat.hit_area_shown.disconnect(note)
	_check(drops[1] > drops[0] * 2.2, "da rovente fa molto più danno", drops)
	_check(shown.size() == 2 and shown[1] > shown[0] * 1.8, "e il disegno è grande quanto il colpo", shown)
	_squad.set_stage(SELF, 0)
	await _frames(20)
	await _clear()


# --- Le passive ---

func _test_corazza() -> void:
	var from: Vector2 = _at(SELF)
	for on: bool in [false, true]:
		_give(SELF, "corazza_rovente" if on else "")
		_hold(8.0)
		var touching: int = _place(from + Vector2(0.7, 0.0))
		var away: int = _place(from + Vector2(4.0, 0.0))
		await _frames(50)
		_check(_burning(touching) == on and not _burning(away) and _horde._hp[away] == LIFE, "da caldo, chi lo tocca prende fuoco" if on else "senza la passiva toccarlo non fa niente", [_burning(touching), _burning(away)])
		await _clear()
	_hold(3.0)
	var cold: int = _place(_at(SELF) + Vector2(0.7, 0.0))
	await _frames(50)
	_check(not _burning(cold), "sotto la metà del calore no", _held())
	_hold(0.0)
	await _clear()


func _test_copre() -> void:
	var elites: EliteAttacks = _game.get_node("EliteAttacks")
	var nature: TechniqueData = TechniqueData.new()
	nature.type = load("res://data/types/nature.tres")
	nature.shape = TechniqueData.Shape.CIRCLE
	nature.attack_range = 30.0
	var water: TechniqueData = nature.duplicate()
	water.type = load("res://data/types/water.tres")
	var from: Vector2 = _at(JELLY_HERE) + Vector2(4.0, 0.0)
	_check(elites._cover_for(JELLY_HERE, nature, from) == -1, "senza la passiva il colpo resta sul compagno")
	_give(SELF, "ci_penso_io")
	await _frames(5)
	_check(elites._cover_for(JELLY_HERE, nature, from) == SELF, "un colpo a cui resiste va su di lui", elites._cover_for(JELLY_HERE, nature, from))
	_check(elites._cover_for(JELLY_HERE, water, from) == -1, "uno a cui è debole no", elites._cover_for(JELLY_HERE, water, from))
	_check(elites._cover_for(-1, nature, from) == -1, "e nemmeno quelli sul domatore")


func _test_goloso() -> void:
	for on: bool in [false, true]:
		_give(SELF, "goloso" if on else "")
		await _ready_again(SELF)
		var from: Vector2 = _at(SELF)
		var i: int = _place(from + Vector2(2.0, 0.0))
		_ignite(i)
		await _launch(SELF, HIT, _horde._pos[i], _horde._pos[i])
		await _until(func() -> bool: return _horde._hp[i] < LIFE)
		await _frames(3)
		var slot: int = _slot(SELF, HIT)
		_check(_burning(i) != on and (_squad._cooldown_left[slot] <= 0.0) == on, "toglie lo stato e la mossa è di nuovo pronta" if on else "senza la passiva la mossa va in ricarica", [_burning(i), _squad._cooldown_left[slot]])
		if on:
			_ignite(i)
			_launched.clear()
			_squad.on_technique_confirmed(slot, _horde._pos[i], _horde._pos[i])
			_squad.on_technique_confirmed(_slot(SELF, "common/stuzzica"), _horde._pos[i], _horde._pos[i])
			await _until(func() -> bool: return _launched.size() == 1)
			await _until(func() -> bool: return not _burning(i))
			_ignite(i)
			await _until(func() -> bool: return _launched.size() == 2)
			await _frames(40)
			_check(_burning(i) and _squad._cooldown_left[_slot(SELF, "common/stuzzica")] > 0.0, "una volta sola per raffica", [_burning(i), _squad._cooldown_left])
		await _clear()


# --- La mira ---

func _test_mira() -> void:
	_squad.set_stage(SELF, 2)
	await _frames(20)
	await _ready_again(SELF)
	await _open_focus()
	var from: Vector2 = _at(SELF)
	var i: int = _place(from + Vector2(7.0, 0.0))
	_ignite(i, 2)
	await _frames(20)
	await _aim_at(SELF, SEEK, from + Vector2(-3.0, 0.0))
	await _frames(4)
	_check(_says("1 si spegne") and _aim._aim_a.distance_to(_horde._pos[i]) < 1.0, "Heatseeker mostra dove va e chi spegne, anche se si mira altrove", [_aim.card_lines(), _aim._aim_a])
	await _photo("mira_cerca")
	await _confirm()
	_check(_squad._queue_slots.size() == 1, "e parte", _squad._queue_slots)
	_squad._queue_slots.clear()
	_squad._queue_a.clear()
	_squad._queue_b.clear()
	_squad._tell_queue()
	_hold(10.0)
	await _aim_at(SELF, LILY, from)
	await _frames(4)
	var area: float = _aim.drawn_move(_aim._chosen).radius
	_check(area > _live(SELF, LILY).radius * 1.9 and _says("Adesso"), "Fire Lily mostra quanto è grande adesso e quanto farebbe", [area, _aim.card_lines()])
	await _photo("mira_giglio")
	_time._set_focus_active(false)
	await _frames(200)
	_squad.set_stage(SELF, 0)
	_hold(0.0)
	await _clear()


# --- Come evolve ---

func _test_cresce() -> void:
	var evolution: EvolutionSystem = _game.get_node("EvolutionSystem")
	evolution.process_mode = Node.PROCESS_MODE_INHERIT
	_hold(0.0)
	var counted: Array = [0, 0]
	_squad.gauge_filled.connect(func(monster: int) -> void: counted[0] += int(monster == SELF))
	_squad.burned_nearby.connect(func(count: int, monster: int) -> void: counted[1] += count if monster == SELF else 0)
	for n: int in 2:
		_hold(10.0)
		_hold(8.0)
	_check(counted[0] == 1, "riempirlo conta una volta sola finché non si svuota", counted[0])
	_hold(0.0)
	_hold(10.0)
	_check(counted[0] == 2, "poi conta di nuovo", counted[0])
	var i: int = _place(_at(SELF) + Vector2(2.0, 0.0), 1.0)
	_ignite(i)
	_kill(i)
	await _frames(3)
	_check(counted[1] == 1, "e conta chi cade bruciando accanto a lui", counted[1])
	evolution.process_mode = Node.PROCESS_MODE_DISABLED
	for stage: int in [1, 2]:
		_squad.set_stage(SELF, stage)
		await _frames(30)
		await _photo("stadio_%d" % (stage + 1))
		_check(_squad._stage[SELF] == stage, "diventa %s" % _line.name_at(stage), _squad._stage[SELF])
	_hold(0.0)
	await _clear()
