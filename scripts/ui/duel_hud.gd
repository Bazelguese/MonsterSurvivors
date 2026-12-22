class_name DuelHud
extends Control
## L'interfaccia del duello col boss (docs/PIANO_BOSS.md): barre, lista delle
## voci del mostro di turno, nome dell'attacco del boss, scritte degli esiti.
## Legge i tasti e li manda al duello con i segnali; non decide niente.
## Passo D1: grafica minima, nella veste Elettrico (ElectricUi).

## La voce scelta per il mostro di turno (0 = attacco base).
signal action_chosen(choice: int)
## Vita dei mostri (V10): il bersaglio scelto per una mossa di Difesa.
signal target_chosen(target: int)
## Passa a un altro mostro fra quelli che devono ancora agire (-1 o +1).
signal fighter_selected(step: int)
## Regia (G2): Invio premuto o lasciato: tenuto, le scene vanno più in fretta.
signal hurry_changed(held: bool)
signal parry_pressed
signal dodge_pressed
## Il giocatore vuole lanciare l'All-Out (Q).
signal all_out_pressed
signal restart_requested
## Il giocatore vuole lasciare il duello (Esc).
signal exit_requested

const PICK_ACTIONS: PackedStringArray = ["pick_1", "pick_2", "pick_3", "pick_4", "pick_5", "pick_6"]
const MARGIN: float = 40.0
## A sinistra della testa del boss, che non va mai coperta (passo G1 della regia).
const BOSS_PANEL: Rect2 = Rect2(110.0, 24.0, 1000.0, 142.0)
## Dove comincia la scritta sotto il riquadro del boss.
const BANNER_LEFT: float = 64.0
const LIST_WIDTH: float = 1240.0
const SHIELD_COLOR: Color = Color(0.45, 0.75, 1.0)
## Una riga della lista: sopra nome, elemento, danno, costo e ruolo; sotto, più
## piccolo, cosa farebbe la mossa adesso.
const ROW_HEIGHT: float = 60.0
const ROW_GAP: float = 5.0
const ROW_TOP: float = 31.0
const NOTE_SIZE: int = 21
const LIST_HEADER: float = 60.0
## Le colonne di una riga della lista, dal bordo sinistro del suo contenuto:
## nome, elemento, danno, costo, ruolo.
const NAME_WIDTH: float = 226.0
const ELEMENT_COLUMN: float = 296.0
const ELEMENT_WIDTH: float = 104.0
const DAMAGE_COLUMN: float = 424.0
const COST_COLUMN: float = 548.0
const ROLE_COLUMN: float = 668.0
## I ruoli delle mosse, nell'ordine di DuelMoveData.Role.
const ROLE_NAMES: PackedStringArray = ["prepara", "spinge", "chiude"]
## Le cose in attesa, sotto il riquadro del boss.
const WAITING_SIZE: int = 22
const NOTCH_FULL: String = "◆"
const NOTCH_EMPTY: String = "◇"
const STATUS_SIZE: Vector2 = Vector2(520.0, 206.0)
const ALL_OUT_COLOR: Color = Color(1.0, 0.78, 0.25)
const BAR_HEIGHT: float = 22.0
## Dove compaiono le scritte: sul boss e sul domatore (frazioni dello schermo).
const BOSS_POPUP_START: Vector2 = Vector2(0.7, 0.27)
const TAMER_POPUP_START: Vector2 = Vector2(0.2, 0.36)
const POPUP_SECONDS: float = 1.1
const POPUP_RISE: float = 70.0
## Due scritte nate da poco così vicine (frazioni dello schermo) si coprono:
## la nuova scende di un gradino finché trova posto.
const POPUP_NEAR: Vector2 = Vector2(0.1, 0.05)
const POPUP_STEP: float = 0.055
const POPUP_CROWD_SECONDS: float = 0.6
const POPUP_MAX_STEPS: int = 5
## La terza riga del riquadro del boss: dove comincia dopo le stelle, quanto
## spazio resta libero a destra (il riquadro è inclinato) e le grandezze.
const STATE_ROW_MARGIN: float = 78.0
const STATE_SIZE: int = 22
const STATE_SMALLEST: int = 15
const STATE_GAP: float = 22.0
const HP_COLOR: Color = Color(0.85, 0.25, 0.25)
const TAMER_HP_COLOR: Color = Color(0.35, 0.8, 0.45)
const FOCUS_COLOR: Color = Color(0.4, 0.7, 1.0)
const WEAK_COLOR: Color = Color(1.0, 0.85, 0.3)
const RESIST_COLOR: Color = Color(0.6, 0.62, 0.7)
const PARRY_COLOR: Color = Color(1.0, 0.85, 0.3)
const TAKEN_COLOR: Color = Color(1.0, 0.35, 0.3)
const DISABLED: Color = Color(0.36, 0.37, 0.42)
const WHITE: Color = Color(0.99, 0.98, 0.95)
const INK: Color = Color(0.05, 0.05, 0.07)
## Vita dei mostri (V9): il riquadro con la vita dei tre mostri, sopra il
## foglietto del domatore; colori della vita, di "KO" e del segno del bersaglio.
const SQUAD_ROW: float = 40.0
const MONSTER_HP_COLOR: Color = Color(0.45, 0.95, 0.5)
const KO_COLOR: Color = Color(0.55, 0.55, 0.62)
const TARGET_COLOR: Color = Color(0.86, 0.12, 0.42)
## Le scritte degli stati (V10) nascono un po' sotto quelle dei colpi.
const STATE_POPUP_OFFSET: Vector2 = Vector2(0.0, 0.07)

var _boss: BossData
var _setup: DuelSetup
var _boss_hp: int = 0
var _boss_max_hp: int = 1
var _tamer_hp: int = 0
var _tamer_max_hp: int = 1
var _focus: float = 0.0
var _focus_max: float = 1.0
var _side: int = DuelSystem.Side.PLAYER
var _round: int = 1
## Le voci del mostro di turno (vuote mentre agisce o tocca al boss).
var _fighter: int = -1
var _names: PackedStringArray = PackedStringArray()
var _elements: Array[TypeData] = []
var _costs: PackedFloat32Array = PackedFloat32Array()
var _damages: PackedInt32Array = PackedInt32Array()
var _matchups: PackedInt32Array = PackedInt32Array()
var _affordable: PackedByteArray = PackedByteArray()
var _reactions: PackedStringArray = PackedStringArray()
var _notes: PackedStringArray = PackedStringArray()
var _roles: PackedInt32Array = PackedInt32Array()
var _closes: PackedByteArray = PackedByteArray()
## Chi può ancora agire in questo turno.
var _can_act: PackedByteArray = PackedByteArray()
## Le tacche di ogni mostro: mostro -> [nome, tacche, massimo]; chi è sottoterra.
var _line_of: Dictionary = {}
var _dug: Dictionary = {}
var _waiting: PackedStringArray = PackedStringArray()
var _barrier: int = 0
var _stagger: int = 0
var _stagger_max: int = 0
var _down: bool = false
var _mark: TypeData
var _vulnerable: bool = false
var _burn_turns: int = 0
var _dazed: bool = false
var _charge: float = 0.0
var _charge_max: float = 0.0
## Dove compaiono le scritte su boss e domatore: li aggiorna la scena, che sa
## dove sono sullo schermo con la camera che si muove.
var _boss_popup: Vector2 = BOSS_POPUP_START
var _tamer_popup: Vector2 = TAMER_POPUP_START
var _shield: bool = false
var _boost: bool = false
var _lingers: int = 0
var _cursor: int = 0
var _attack_name: String = ""
var _ended: bool = false
var _won: bool = false
## Le scritte che salgono e svaniscono: {text, color, at, age, size}.
var _popups: Array[Dictionary] = []
## Invio è premuto.
var _accept_held: bool = false


func _process(delta: float) -> void:
	_watch_hurry()
	if _popups.is_empty():
		return
	for popup: Dictionary in _popups:
		popup["age"] += delta
	_popups = _popups.filter(func(popup: Dictionary) -> bool: return popup["age"] < POPUP_SECONDS)
	queue_redraw()


func _watch_hurry() -> void:
	if Input.is_action_pressed(&"focus_accept") != _accept_held:
		_accept_held = not _accept_held
		hurry_changed.emit(_accept_held)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if event.is_action_pressed(&"restart_run"):
		restart_requested.emit()
		return
	if event.is_action_pressed(&"ui_cancel"):
		exit_requested.emit()
		return
	if _ended:
		return
	# D schiva nel turno del boss; quando si sceglie, A e D cambiano mostro.
	if not _names.is_empty() and not _targeting:
		var step: int = int(event.is_action_pressed(&"move_right")) - int(event.is_action_pressed(&"move_left"))
		if step != 0:
			fighter_selected.emit(step)
			return
	if event.is_action_pressed(&"duel_parry"):
		parry_pressed.emit()
		return
	if event.is_action_pressed(&"duel_dodge"):
		dodge_pressed.emit()
		return
	if event.is_action_pressed(&"all_out"):
		all_out_pressed.emit()
		return
	if _names.is_empty():
		return
	for pick: int in PICK_ACTIONS.size():
		if event.is_action_pressed(PICK_ACTIONS[pick]):
			if pick < _names.size():
				_cursor = pick
				_choose(pick)
			return
	if event.is_action_pressed(&"move_up"):
		_cursor = posmod(_cursor - 1, _names.size())
		queue_redraw()
	elif event.is_action_pressed(&"move_down"):
		_cursor = posmod(_cursor + 1, _names.size())
		queue_redraw()
	elif event.is_action_pressed(&"focus_accept"):
		_choose(_cursor)


# La voce scelta: una mossa, o (V10) il bersaglio di una Difesa.
func _choose(index: int) -> void:
	if _targeting:
		target_chosen.emit(index)
	else:
		action_chosen.emit(index)


func on_duel_started(setup: DuelSetup, boss: BossData) -> void:
	_setup = setup
	_monster_life.clear()
	_monster_down.clear()
	_target = -1
	_targeting = false
	_boss_states = PackedStringArray()
	_line_of.clear()
	_dug.clear()
	_waiting = PackedStringArray()
	_barrier = 0
	_monster_shield.clear()
	_stage_now.clear()
	_boss = boss
	_ended = false
	_down = false
	_fighter = -1
	_names = PackedStringArray()
	_attack_name = ""
	_popups.clear()
	queue_redraw()


func on_turn_changed(side: int, round: int) -> void:
	_side = side
	_round = round
	if side == DuelSystem.Side.PLAYER:
		_attack_name = ""
	queue_redraw()


func on_choices_offered(fighter: int, names: PackedStringArray, elements: Array[TypeData], costs: PackedFloat32Array, damages: PackedInt32Array, matchups: PackedInt32Array, affordable: PackedByteArray, reactions: PackedStringArray, notes: PackedStringArray) -> void:
	_targeting = false
	_fighter = fighter
	_names = names
	_elements = elements
	_costs = costs
	_damages = damages
	_matchups = matchups
	_affordable = affordable
	_reactions = reactions
	_notes = notes
	# Il cursore parte dalla prima mossa che ci si può permettere.
	_cursor = 1 if affordable.size() > 1 and affordable[1] == 1 else 0
	queue_redraw()


## Da collegare al segnale choice_marks_offered del duello: ruolo di ogni voce e
## quali si accendono (arriva prima di choices_offered).
func on_choice_marks_offered(roles: PackedInt32Array, closes: PackedByteArray) -> void:
	_roles = roles
	_closes = closes


## Da collegare al segnale who_can_act_changed del duello.
func on_who_can_act_changed(can_act: PackedByteArray, _current: int) -> void:
	_can_act = can_act
	queue_redraw()


## Da collegare al segnale fighter_line_changed del duello.
func on_fighter_line_changed(fighter: int, line_name: String, value: int, maximum: int) -> void:
	_line_of[fighter] = [line_name, value, maximum]
	queue_redraw()


## Da collegare al segnale waiting_changed del duello.
func on_waiting_changed(texts: PackedStringArray) -> void:
	_waiting = texts
	queue_redraw()


## Da collegare al segnale move_closed del duello: la mossa ha incassato.
func on_move_closed(_fighter_index: int, _choice: int, text: String) -> void:
	_add_popup("CHIUDE!", WEAK_COLOR, _boss_popup + Vector2(0.0, -0.1), 76)
	var what: String = text.trim_prefix("CHIUDE! ")
	if not what.is_empty() and what != "CHIUDE!":
		_add_popup(what, WHITE, _boss_popup + Vector2(0.0, 0.11), 34)


## Da collegare al segnale barrier_changed del duello.
func on_barrier_changed(amount: int) -> void:
	if amount > _barrier:
		_add_popup("BARRIERA", SHIELD_COLOR, _tamer_popup, 44)
	_barrier = amount
	queue_redraw()


## Da collegare al segnale fighter_dug del duello: la lista sparisce finché
## l'azione non è finita.
func on_fighter_dug(fighter: int, under: bool) -> void:
	_dug[fighter] = under
	if under:
		_names = PackedStringArray()
	queue_redraw()


## Da collegare al segnale action_confirmed del duello (regia, G2): scelta la
## voce, la lista lascia vedere la scena.
func on_action_confirmed(_fighter_index: int, _choice: int, _element: TypeData, _hits_boss: bool) -> void:
	_names = PackedStringArray()
	queue_redraw()


func on_action_resolved(_fighter_index: int, _choice: int, element: TypeData, damage: int, matchup: int) -> void:
	# La lista sparisce finché l'azione non è finita.
	_names = PackedStringArray()
	var color: Color = ElectricUi.vivid(element.color) if element != null else WHITE
	_add_popup(str(damage), color, _boss_popup, 64)
	if matchup > 0:
		_add_popup("DEBOLE!", WEAK_COLOR, _boss_popup + Vector2(0.0, -0.07), 40)
	elif matchup < 0:
		_add_popup("resiste", RESIST_COLOR, _boss_popup + Vector2(0.0, -0.07), 34)
	queue_redraw()


func on_boss_hp_changed(hp: int, max_hp: int) -> void:
	_boss_hp = hp
	_boss_max_hp = maxi(max_hp, 1)
	queue_redraw()


func on_tamer_hp_changed(hp: int, max_hp: int) -> void:
	_tamer_hp = hp
	_tamer_max_hp = maxi(max_hp, 1)
	queue_redraw()


func on_focus_changed(focus: float, maximum: float) -> void:
	_focus = focus
	_focus_max = maxf(maximum, 1.0)
	queue_redraw()


func on_boss_attack_started(attack: BossAttackData, _index: int) -> void:
	_attack_name = attack.display_name
	queue_redraw()


## Da collegare al segnale anchors_changed della scena: la testa del boss e
## quella del domatore sullo schermo (da 0 a 1). Le scritte nascono poco sopra.
func on_anchors_changed(boss: Vector2, tamer: Vector2) -> void:
	_boss_popup = Vector2(clampf(boss.x, 0.2, 0.85), clampf(boss.y - 0.03, 0.26, 0.6))
	_tamer_popup = Vector2(clampf(tamer.x, 0.12, 0.6), clampf(tamer.y - 0.08, 0.26, 0.6))


func on_stagger_changed(hits: int, maximum: int) -> void:
	_stagger = hits
	_stagger_max = maximum
	queue_redraw()


func on_boss_downed(down: bool) -> void:
	_down = down
	if down:
		_add_popup("A TERRA!", WEAK_COLOR, _boss_popup + Vector2(0.0, 0.1), 72)
	queue_redraw()


func on_mark_changed(element: TypeData) -> void:
	_mark = element
	queue_redraw()


func on_reaction_triggered(reaction: ReactionData, damage: int, _effect: int) -> void:
	var color: Color = ElectricUi.vivid(reaction.element_a.color) if reaction.element_a != null else WHITE
	_add_popup("REAZIONE: %s  %d" % [reaction.display_name, damage], color, _boss_popup + Vector2(0.0, 0.17), 46)


func on_boss_status_changed(vulnerable: bool, burn_turns: int, dazed: bool) -> void:
	_vulnerable = vulnerable
	_burn_turns = burn_turns
	_dazed = dazed
	queue_redraw()


func on_burn_ticked(damage: int) -> void:
	_add_popup("brucia  %d" % damage, TAKEN_COLOR, _boss_popup, 44)


func on_counter_resolved(_fighter_index: int, element: TypeData, damage: int, _matchup: int) -> void:
	var color: Color = ElectricUi.vivid(element.color) if element != null else WHITE
	_add_popup("CONTRATTACCO!  %d" % damage, color, _boss_popup, 54)


func on_all_out_changed(charge: float, maximum: float) -> void:
	_charge = charge
	_charge_max = maximum
	queue_redraw()


func on_all_out_resolved(damage: int) -> void:
	_names = PackedStringArray()
	_add_popup("ALL-OUT!  %d" % damage, ALL_OUT_COLOR, _boss_popup, 84)


func on_flurry_resolved(hits: int, _damage_each: int) -> void:
	_add_popup("x%d colpi" % hits, WHITE, _boss_popup + Vector2(0.12, 0.0), 40)


# Una mossa senza colpo: la lista sparisce finché l'azione non è finita.
func on_support_resolved(_fighter_index: int, _choice: int, _family: int) -> void:
	_names = PackedStringArray()
	_targeting = false
	queue_redraw()


# --- Vita dei mostri: bersagli della Difesa, stati, medusa (passo V10) ---

var _targeting: bool = false
var _boss_states: PackedStringArray = PackedStringArray()
var _monster_shield: Dictionary = {}
var _stage_now: Dictionary = {}


## Da collegare al segnale support_targets_offered del duello: la lista diventa
## quella dei bersagli (domatore, mostri, indietro).
func on_support_targets_offered(_fighter_index: int, _choice: int, names: PackedStringArray, usable: PackedByteArray) -> void:
	_targeting = true
	_names = names
	_affordable = usable
	var count: int = names.size()
	_elements.clear()
	_elements.resize(count)
	_costs = PackedFloat32Array()
	_costs.resize(count)
	_damages = PackedInt32Array()
	_damages.resize(count)
	_matchups = PackedInt32Array()
	_matchups.resize(count)
	_reactions = PackedStringArray()
	_reactions.resize(count)
	_notes = PackedStringArray()
	_notes.resize(count)
	_cursor = usable.find(1)
	queue_redraw()


## Da collegare al segnale boss_states_changed del duello.
func on_boss_states_changed(names: PackedStringArray) -> void:
	_boss_states = names
	queue_redraw()


## Da collegare al segnale boss_state_damage del duello.
func on_boss_state_damage(kind: String, damage: int) -> void:
	# Un po' più in basso delle altre scritte sul boss, per non sovrapporsi.
	_add_popup("%s -%d" % [kind, damage], WEAK_COLOR, _boss_popup + STATE_POPUP_OFFSET, 36)


## Da collegare al segnale boss_attack_skipped del duello.
func on_boss_attack_skipped() -> void:
	_add_popup("attacco perso!", WEAK_COLOR, _boss_popup + STATE_POPUP_OFFSET * 2.0, 32)


## Da collegare al segnale fighter_revived del duello.
func on_fighter_revived(fighter: int) -> void:
	_monster_down.erase(fighter)
	_add_popup("IN PIEDI!", MONSTER_HP_COLOR, _tamer_popup, 44)
	queue_redraw()


## Da collegare al segnale fighter_shield_changed del duello.
func on_fighter_shield_changed(fighter: int, active: bool) -> void:
	if active:
		_monster_shield[fighter] = true
	else:
		_monster_shield.erase(fighter)
	queue_redraw()


## Da collegare ai segnali fighter_saved e fighter_stage_changed del duello.
func on_fighter_saved(_fighter_index: int, saved_tamer: bool) -> void:
	_add_popup("SALVA IL DOMATORE!" if saved_tamer else "SI SALVA!", SHIELD_COLOR, _hit_popup(), 44)


func on_fighter_stage_changed(fighter: int, stage: int) -> void:
	_stage_now[fighter] = stage
	queue_redraw()


func on_tamer_healed(amount: int) -> void:
	_add_popup("CURA +%d" % amount if amount > 0 else "vita già piena", TAMER_HP_COLOR, _tamer_popup, 48)


func on_shield_changed(active: bool) -> void:
	if active and not _shield:
		_add_popup("SCUDO", SHIELD_COLOR, _tamer_popup, 44)
	_shield = active
	queue_redraw()


func on_boost_changed(active: bool) -> void:
	if active and not _boost:
		_add_popup("SQUADRA POTENZIATA", ALL_OUT_COLOR, _tamer_popup + Vector2(0.12, 0.12), 44)
	_boost = active
	queue_redraw()


func on_linger_changed(count: int) -> void:
	_lingers = count
	queue_redraw()


func on_linger_ticked(damage: int, element: TypeData) -> void:
	_add_popup("resta  %d" % damage, ElectricUi.vivid(element.color) if element != null else WHITE, _boss_popup + Vector2(-0.1, 0.06), 40)


func on_hit_wasted(_hit: int) -> void:
	_add_popup("fuori tempo", RESIST_COLOR, _hit_popup(), 32)


func on_hit_resolved(_hit: int, result: int, damage: int) -> void:
	match result:
		DuelSystem.Defense.PARRIED:
			_add_popup("PARATA!", PARRY_COLOR, _hit_popup(), 48)
		DuelSystem.Defense.DODGED:
			_add_popup("SCHIVATA", WHITE, _hit_popup(), 40)
		DuelSystem.Defense.BLOCKED:
			_add_popup("SCUDO!", SHIELD_COLOR, _hit_popup(), 48)
		DuelSystem.Defense.SELF:
			_add_popup("SI COLPISCE! -%d" % damage, WEAK_COLOR, _boss_popup, 44)
		_:
			_add_popup("-%d" % damage, TAKEN_COLOR, _hit_popup(), 56)


# --- Vita dei mostri (passo V9) ---

var _monster_life: Dictionary = {}  # mostro -> Vector2(vita, massima)
var _monster_down: Dictionary = {}
var _target: int = -1
var _target_popup: Vector2 = TAMER_POPUP_START


## Da collegare al segnale fighter_life_changed del duello.
func on_fighter_life_changed(fighter: int, life: float, max_life: float) -> void:
	_monster_life[fighter] = Vector2(life, max_life)
	queue_redraw()


## Da collegare al segnale fighter_knocked_out del duello.
func on_fighter_knocked_out(fighter: int) -> void:
	_monster_down[fighter] = true
	_add_popup("KO!", KO_COLOR, _hit_popup(), 48)
	queue_redraw()


## Da collegare al segnale boss_target_changed del duello: un mostro (o -1 =
## il domatore) è il bersaglio dell'attacco che parte.
func on_boss_target_changed(fighter: int) -> void:
	_target = fighter
	queue_redraw()


## Da collegare al segnale target_anchor_changed della scena.
func on_target_anchor_changed(at: Vector2) -> void:
	_target_popup = Vector2(clampf(at.x, 0.12, 0.6), clampf(at.y - 0.06, 0.26, 0.6))


# Dove nascono le scritte di un colpo del boss: sul domatore o sul mostro mirato.
func _hit_popup() -> Vector2:
	return _target_popup if _target >= 0 else _tamer_popup


## Dove sta il riquadro della squadra, sopra quello del domatore (anche per le prove).
func squad_rect(status: Rect2) -> Rect2:
	var rows: float = _squad_row() * _setup.fighters.size()
	return Rect2(Vector2(status.position.x, status.position.y - 52.0 - rows), Vector2(status.size.x, rows + 16.0))


# L'altezza di una riga: con 4 mostri si stringono, così il riquadro resta alto
# come con 3 e non copre il boss.
func _squad_row() -> float:
	return minf(SQUAD_ROW, SQUAD_ROW * 3.0 / maxi(_setup.fighters.size(), 1))


## Il riquadro in basso a destra: domatore, Focus, All-Out.
func status_rect() -> Rect2:
	return Rect2(size - STATUS_SIZE - Vector2(MARGIN, MARGIN + 50.0), STATUS_SIZE)


# Il riquadro della squadra: nome, vita (o KO) e, se il boss lo mira, il segno.
func _draw_squad(status: Rect2) -> void:
	if _setup == null or _monster_life.is_empty():
		return
	var count: int = _setup.fighters.size()
	var rect: Rect2 = squad_rect(status)
	var row: float = _squad_row()
	var baseline: float = row * 0.5 + 7.0
	ElectricUi.note(self, rect, MONSTER_HP_COLOR)
	for i: int in count:
		var fighter: DuelFighter = _setup.fighters[i]
		var y: float = rect.position.y + 10.0 + row * i
		var down: bool = _monster_down.has(i)
		var monster_name: String = fighter.monster.name_at((_stage_now.get(i, fighter.stage) as int) - 1)
		if _monster_shield.has(i):
			monster_name += "  +"  # lo scudo
		if _dug.get(i, false):
			monster_name += " (sotto)"
		ElectricUi.write(self, Vector2(rect.position.x + 44.0, y + baseline), monster_name, ElectricUi.fit(ElectricUi.small_font(), monster_name, 22, 140.0, 1.0), KO_COLOR if down else INK)
		var life: Vector2 = _monster_life.get(i, Vector2.ONE)
		var bar: Rect2 = Rect2(Vector2(rect.position.x + 190.0, y + (row - 26.0) * 0.5), Vector2(rect.size.x - 250.0, 24.0 if row < SQUAD_ROW else 26.0))
		_draw_bar(bar, 0.0 if down else life.x / maxf(life.y, 1.0), KO_COLOR if down else MONSTER_HP_COLOR, "KO" if down else "%d / %d" % [roundi(life.x), roundi(life.y)])
		if i == _target and _side == DuelSystem.Side.BOSS and not down:
			ElectricUi.write(self, Vector2(rect.position.x + 22.0, y + baseline + 1.0), "!", 30, TARGET_COLOR, 0.5)


func on_duel_ended(won: bool) -> void:
	_ended = true
	_won = won
	_names = PackedStringArray()
	queue_redraw()


func _add_popup(value: String, color: Color, at: Vector2, font_size: int) -> void:
	# Se lì c'è già una scritta appena nata, questa scende di un gradino.
	var free_at: Vector2 = at
	for step: int in POPUP_MAX_STEPS:
		if not _popup_crowded(free_at):
			break
		free_at.y += POPUP_STEP
	_popups.append({"text": value, "color": color, "at": free_at, "age": 0.0, "size": font_size})
	queue_redraw()


func _popup_crowded(at: Vector2) -> bool:
	for popup: Dictionary in _popups:
		if popup["age"] >= POPUP_CROWD_SECONDS:
			continue
		var gap: Vector2 = (popup["at"] as Vector2) - at
		if absf(gap.x) < POPUP_NEAR.x and absf(gap.y) < POPUP_NEAR.y:
			return true
	return false


func _draw() -> void:
	if _boss == null:
		return
	_draw_boss()
	_draw_status()
	_draw_banner()
	if not _names.is_empty():
		_draw_list()
	_draw_help()
	for popup: Dictionary in _popups:
		var share: float = popup["age"] / POPUP_SECONDS
		var at: Vector2 = (popup["at"] as Vector2) * size + Vector2(0.0, -POPUP_RISE * share)
		ElectricUi.say(self, at, popup["text"], popup["size"], WHITE, popup["color"], 0.5, 2.0, 1.0 - share * share)
	if _ended:
		_draw_end()


# Una barra dritta: fondo scuro, riempimento colorato, bordo bianco.
func _draw_bar(rect: Rect2, share: float, color: Color, label: String) -> void:
	draw_rect(rect, Color(INK, 0.85))
	draw_rect(Rect2(rect.position, Vector2(rect.size.x * clampf(share, 0.0, 1.0), rect.size.y)), color)
	draw_rect(rect, WHITE, false, 2.0)
	ElectricUi.write(self, rect.position + Vector2(rect.size.x * 0.5, rect.size.y - 4.0), label, 20, WHITE, 0.5)


func _boss_color() -> Color:
	return ElectricUi.vivid(_boss.types[0].color) if not _boss.types.is_empty() else WHITE


func _draw_boss() -> void:
	var fill: Color = ElectricUi.dim(_boss_color())
	ElectricUi.panel(self, BOSS_PANEL, fill, true)
	var ink: Color = ElectricUi.ink_on(fill)
	ElectricUi.letters(self, ElectricUi.title_font(), BOSS_PANEL.position + Vector2(48.0, 46.0), _boss.display_name, 40, ink, 2.0)
	# Gli elementi del boss, a destra del nome: una stella e il nome.
	var chip: Vector2 = BOSS_PANEL.position + Vector2(560.0, 32.0)
	for type: TypeData in _boss.types:
		ElectricUi.star(self, chip, 7.0, ElectricUi.vivid(type.color))
		ElectricUi.write(self, chip + Vector2(22.0, 9.0), type.display_name, 24, ink)
		chip.x += 200.0
	var bar: Rect2 = Rect2(BOSS_PANEL.position + Vector2(40.0, 62.0), Vector2(BOSS_PANEL.size.x - 96.0, BAR_HEIGHT))
	_draw_bar(bar, float(_boss_hp) / _boss_max_hp, HP_COLOR, "%d / %d" % [_boss_hp, _boss_max_hp])
	# Terza riga: lo Squilibrio (una stella per colpo), il segno, gli stati.
	var row: Vector2 = BOSS_PANEL.position + Vector2(28.0, 114.0)
	ElectricUi.write(self, row + Vector2(0.0, 8.0), "A TERRA" if _down else "Squilibrio", 22, ink)
	for k: int in _stagger_max:
		var at: Vector2 = row + Vector2(130.0 + 26.0 * k, 0.0)
		if k < _stagger or _down:
			ElectricUi.star(self, at, 6.0, WEAK_COLOR)
		else:
			draw_circle(at, 5.0, Color(INK, 0.45))
	var tail: Dictionary = state_row()
	var x: float = tail["start"]
	if _mark != null:
		ElectricUi.star(self, Vector2(x, row.y), 6.0, ElectricUi.vivid(_mark.color))
		x += 16.0 + ElectricUi.write(self, Vector2(x + 16.0, row.y + 8.0), tail["mark"], tail["size"], ink) + STATE_GAP
	if not (tail["states"] as String).is_empty():
		ElectricUi.write(self, Vector2(x, row.y + 8.0), tail["states"], tail["size"], ink)


## La coda della terza riga del boss: il segno e gli stati, con la grandezza
## delle lettere che li fa stare dentro il riquadro. start ed end sono in
## pixel dello schermo di progetto.
func state_row() -> Dictionary:
	var mark: String = "segno: %s" % _mark.display_name if _mark != null else ""
	var states: PackedStringArray = PackedStringArray()
	states.append_array(_boss_states)
	if _vulnerable:
		states.append("vulnerabile")
	if _burn_turns > 0:
		states.append("brucia (%d)" % _burn_turns)
	if _dazed:
		states.append("frastornato")
	if _lingers > 0:
		states.append("resta (%d)" % _lingers)
	var line: String = " · ".join(states)
	var start: float = BOSS_PANEL.position.x + 28.0 + 150.0 + 26.0 * maxi(_stagger_max, 5)
	var limit: float = BOSS_PANEL.end.x - STATE_ROW_MARGIN
	var font: Font = ElectricUi.small_font()
	var text_size: int = STATE_SIZE
	var end: float = start
	while true:
		end = start
		if not mark.is_empty():
			end += 16.0 + ElectricUi.text_width(font, mark, text_size, 1.0)
			if not line.is_empty():
				end += STATE_GAP
		if not line.is_empty():
			end += ElectricUi.text_width(font, line, text_size, 1.0)
		if end <= limit or text_size <= STATE_SMALLEST:
			break
		text_size -= 1
	return {"mark": mark, "states": line, "size": text_size, "start": start, "end": end}


func _draw_status() -> void:
	var rect: Rect2 = status_rect()
	_draw_squad(rect)
	ElectricUi.note(self, rect, FOCUS_COLOR)
	# Sopra il foglietto: scudo e potenziamento, se ci sono.
	var perks: PackedStringArray = PackedStringArray()
	if _shield:
		perks.append("scudo: annulla un colpo")
	if _barrier > 0:
		perks.append("barriera %d" % _barrier)
	if _boost:
		perks.append("squadra potenziata")
	if not perks.is_empty():
		ElectricUi.write(self, Vector2(rect.end.x - 20.0, rect.position.y - 12.0), "  ·  ".join(perks), 24, SHIELD_COLOR if _shield or _barrier > 0 else ALL_OUT_COLOR, 1.0)
	var left: float = rect.position.x + 44.0
	var bar_left: float = left + 130.0
	var bar_width: float = rect.size.x - 44.0 - 130.0 - 36.0
	ElectricUi.write(self, Vector2(left, rect.position.y + 56.0), "Domatore", 24, INK)
	_draw_bar(Rect2(Vector2(bar_left, rect.position.y + 34.0), Vector2(bar_width, BAR_HEIGHT + 4.0)), float(_tamer_hp) / _tamer_max_hp, TAMER_HP_COLOR, "%d / %d" % [_tamer_hp, _tamer_max_hp])
	ElectricUi.write(self, Vector2(left - 12.0, rect.position.y + 112.0), "Focus", 24, INK)
	_draw_bar(Rect2(Vector2(bar_left - 12.0, rect.position.y + 90.0), Vector2(bar_width, BAR_HEIGHT + 4.0)), _focus / _focus_max, FOCUS_COLOR, "%d / %d" % [roundi(_focus), roundi(_focus_max)])
	var ready: bool = _charge_max > 0.0 and _charge >= _charge_max
	ElectricUi.write(self, Vector2(left - 24.0, rect.position.y + 168.0), "All-Out", 24, INK)
	_draw_bar(Rect2(Vector2(bar_left - 24.0, rect.position.y + 146.0), Vector2(bar_width, BAR_HEIGHT + 4.0)), _charge / maxf(_charge_max, 1.0), ALL_OUT_COLOR, "Q: LANCIA L'ALL-OUT" if ready else "%d / %d" % [roundi(_charge), roundi(_charge_max)])


# Sotto la barra del boss, a sinistra: di chi è il turno, o il nome
# dell'attacco. Non al centro: lì salgono le scritte sopra il domatore.
func _draw_banner() -> void:
	if _ended:
		return
	var at: Vector2 = Vector2(BANNER_LEFT, BOSS_PANEL.end.y + 62.0)
	if not _waiting.is_empty():
		var waiting: String = "in campo: " + " · ".join(_waiting)
		ElectricUi.write(self, Vector2(BANNER_LEFT, BOSS_PANEL.end.y + 24.0), waiting, ElectricUi.fit(ElectricUi.small_font(), waiting, WAITING_SIZE, BOSS_PANEL.size.x, 1.0), WHITE)
		at.y += 22.0
	if _side == DuelSystem.Side.BOSS:
		ElectricUi.say(self, at, "Il boss è a terra: salta il turno" if _down and _attack_name.is_empty() else _attack_name, 52, WHITE, WEAK_COLOR if _down and _attack_name.is_empty() else TAKEN_COLOR)
	else:
		ElectricUi.say(self, at, "Giro %d — tocca a te" % _round, 36, WHITE, WEAK_COLOR)


func _draw_list() -> void:
	var step: float = ROW_HEIGHT + ROW_GAP
	var top: float = size.y - MARGIN - 50.0 - step * _names.size()
	_draw_who(top - 14.0)
	for row: int in _names.size():
		var usable: bool = _affordable[row] == 1
		var lit: bool = not _targeting and usable and row < _closes.size() and _closes[row] == 1
		var element: TypeData = _elements[row]
		var color: Color = ElectricUi.vivid(element.color) if element != null else WHITE
		var fill: Color = DISABLED
		if usable:
			fill = color if row == _cursor or lit else ElectricUi.dim(color)
		var rect: Rect2 = Rect2(Vector2(MARGIN + (18.0 if row == _cursor else 0.0), top + step * row), Vector2(LIST_WIDTH, ROW_HEIGHT))
		ElectricUi.panel(self, rect, fill, row == _cursor or lit)
		var ink: Color = ElectricUi.ink_on(fill)
		var note: String = _notes[row] if row < _notes.size() else ""
		# Senza la seconda riga la prima sta a metà.
		var baseline: float = rect.position.y + (ROW_TOP if not note.is_empty() else ROW_HEIGHT * 0.5 + 10.0)
		var middle: float = baseline - 10.0
		var x: float = rect.position.x + 26.0
		ElectricUi.key(self, Vector2(x + 16.0, rect.position.y + ROW_HEIGHT * 0.5), str(row + 1), fill, 34.0)
		var name_size: int = ElectricUi.fit(ElectricUi.body_font(), _names[row], 32, NAME_WIDTH)
		ElectricUi.letters(self, ElectricUi.body_font(), Vector2(x + 50.0, baseline + 1.0), _names[row], name_size, ink, 1.0)
		if not note.is_empty():
			var what: String = note.trim_prefix("CHIUDE! ") if lit else note
			ElectricUi.write(self, Vector2(x + 44.0, rect.position.y + ROW_HEIGHT - 7.0), what, ElectricUi.fit(ElectricUi.small_font(), what, NOTE_SIZE, LIST_WIDTH - 110.0, 1.0), ink)
		# L'elemento della voce: una stella del suo colore e il nome.
		var element_name: String = element_label(row)
		if not element_name.is_empty():
			ElectricUi.star(self, Vector2(x + ELEMENT_COLUMN, middle), 6.0, WHITE if usable else ink)
			ElectricUi.write(self, Vector2(x + ELEMENT_COLUMN + 16.0, baseline), element_name, ElectricUi.fit(ElectricUi.small_font(), element_name, 22, ELEMENT_WIDTH, 1.0), ink)
		if _damages[row] > 0:
			ElectricUi.write(self, Vector2(x + DAMAGE_COLUMN, baseline), "danno %d" % _damages[row], 22, ink)
		if not _targeting:
			var cost: String = "gratis" if _costs[row] <= 0.0 else "%d Focus" % roundi(_costs[row])
			ElectricUi.write(self, Vector2(x + COST_COLUMN, baseline), cost, 22, ink)
			_draw_role(row, Vector2(x + ROLE_COLUMN, rect.position.y + 6.0), lit, ink)
		if row < _reactions.size() and not _reactions[row].is_empty() and usable:
			var react: Rect2 = Rect2(Vector2(rect.end.x - 400.0, rect.position.y + 6.0), Vector2(236.0, ROW_TOP))
			ElectricUi.note(self, react, color)
			ElectricUi.write(self, react.position + Vector2(react.size.x * 0.5 + 4.0, react.size.y - 9.0), "reazione: %s" % _reactions[row], ElectricUi.fit(ElectricUi.small_font(), "reazione: %s" % _reactions[row], 22, 210.0, 1.0), INK, 0.5)
		# Il foglietto bianco a destra: debolezza o resistenza del boss.
		if _matchups[row] != 0:
			var weak: bool = _matchups[row] > 0
			var tag: Rect2 = Rect2(Vector2(rect.end.x - 150.0, rect.position.y + 6.0), Vector2(128.0, ROW_TOP))
			ElectricUi.note(self, tag, WEAK_COLOR if weak else RESIST_COLOR)
			ElectricUi.write(self, tag.position + Vector2(tag.size.x * 0.5 + 4.0, tag.size.y - 9.0), "DEBOLE!" if weak else "resiste", 22, INK, 0.5)


# Il ruolo della mossa: scritto piano, o acceso su un foglietto se adesso chiude.
func _draw_role(row: int, at: Vector2, lit: bool, ink: Color) -> void:
	if lit:
		var tag: Rect2 = Rect2(at, Vector2(140.0, ROW_TOP))
		ElectricUi.note(self, tag, WEAK_COLOR)
		ElectricUi.write(self, tag.position + Vector2(tag.size.x * 0.5 + 4.0, tag.size.y - 9.0), "CHIUDE!", 24, INK, 0.5)
	elif row < _roles.size() and _roles[row] >= 0 and _roles[row] < ROLE_NAMES.size():
		ElectricUi.write(self, at + Vector2(6.0, ROW_TOP - 6.0), ROLE_NAMES[_roles[row]], 22, ink)


# Sopra la lista: chi agisce, le sue tacche, e gli altri che devono ancora agire.
func _draw_who(baseline: float) -> void:
	var accent: Color = ElectricUi.vivid(_elements[0].color) if not _elements.is_empty() and _elements[0] != null else WHITE
	var title: String = _fighter_name(_fighter) + ("  →  su chi?" if _targeting else "")
	ElectricUi.say(self, Vector2(MARGIN + 30.0, baseline), title, 44, WHITE, accent)
	var x: float = MARGIN + 66.0 + ElectricUi.text_width(ElectricUi.title_font(), title, 44, 2.0)
	if _targeting:
		return
	var meter: String = line_text(_fighter)
	if not meter.is_empty():
		x += ElectricUi.write(self, Vector2(x, baseline), meter, 28, WEAK_COLOR) + 40.0
	var others: PackedStringArray = PackedStringArray()
	for i: int in _can_act.size():
		if i != _fighter and _can_act[i] == 1:
			others.append(_fighter_name(i))
	if not others.is_empty():
		ElectricUi.write(self, Vector2(x, baseline), "A / D: fai agire %s" % " o ".join(others), 24, WHITE)


## Le tacche del mostro in parole: "ardore ◆◆◆◇◇" ("" se non ne ha).
func line_text(fighter: int) -> String:
	if not _line_of.has(fighter):
		return ""
	var line: Array = _line_of[fighter]
	return "%s %s%s" % [line[0], NOTCH_FULL.repeat(line[1]), NOTCH_EMPTY.repeat((line[2] as int) - (line[1] as int))]


## Il nome dell'elemento della voce row della lista ("" se non ne ha).
func element_label(row: int) -> String:
	if row < 0 or row >= _elements.size() or _elements[row] == null:
		return ""
	return _elements[row].display_name


func _fighter_name(index: int) -> String:
	if _setup == null or index < 0 or index >= _setup.fighters.size():
		return ""
	var fighter: DuelFighter = _setup.fighters[index]
	return fighter.monster.name_at((_stage_now.get(index, fighter.stage) as int) - 1)


func _draw_help() -> void:
	var help: String = "R: ricomincia   ·   ESC: torna al gioco"
	if not _ended:
		if _side == DuelSystem.Side.BOSS:
			help = "SPAZIO: parata (stretta, ricarica il Focus)   ·   D o SHIFT: schivata (larga)   ·   ESC: esci"
		else:
			help = "A / D: scegli chi agisce   ·   W / S + INVIO oppure 1-6: scegli cosa fa   ·   Q: All-Out quando è carico   ·   ESC: esci"
	ElectricUi.write(self, Vector2(size.x * 0.5, size.y - 30.0), help, 26, WHITE, 0.5)


func _draw_end() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.0, 0.5))
	var title: String = "VITTORIA" if _won else "SCONFITTA"
	var color: Color = WEAK_COLOR if _won else TAKEN_COLOR
	ElectricUi.say(self, Vector2(size.x * 0.5, size.y * 0.5), title, 150, WHITE, color, 0.5, 6.0)
	ElectricUi.write(self, Vector2(size.x * 0.5, size.y * 0.58), "R per ricominciare   ·   ESC per tornare al gioco", 32, WHITE, 0.5)
