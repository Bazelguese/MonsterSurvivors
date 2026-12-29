class_name TimeSystem
extends Node
## Sistema Tempo: possiede sim_speed (la velocità del tempo di gioco) e la
## barra del Focus. Gli altri sistemi ricevono sim_speed dal segnale e ci
## moltiplicano il loro delta.
## Engine.time_scale non si tocca mai: rallenterebbe anche l'interfaccia.
##
## Focus (deciso da Davide il 2026-12-01, al posto del tasto tenuto premuto):
## il tasto Focus lo apre e lo richiude. Finché è aperto il tempo rallenta.
## Aprire e chiudere è gratis: la barra si consuma solo quando si conferma
## una tecnica. La barra si ricarica da sola con il tempo di gioco.
##
## Chiusura alla Persona (chiesta da Davide il 2026-12-03): se in coda c'è
## qualcosa, il gioco resta fermo mentre scorrono i cut-in (uno per tecnica,
## si saltano con Spazio o col clic), poi riparte a velocità normale e parte
## la raffica. Finché la raffica non è finita, e la camera non è tornata, il
## Focus non si riapre.

signal sim_speed_changed(sim_speed: float)
signal focus_changed(active: bool)
## Se c'è qualcosa da scegliere (Focus o una schermata aperta) o si gioca. La
## raffica conta come gioco: lì il tempo si ferma da solo, senza scelte.
signal choosing_changed(active: bool)
signal focus_amount_changed(amount: float, maximum: float)
## I cut-in della chiusura del Focus sono partiti (true) o finiti (false).
signal cut_in_changed(active: bool)
## Nella raffica, la carica prima di un colpo è cominciata (true) o finita
## (false): il gioco è fermo e la camera è sul mostro che sta per lanciare.
signal windup_changed(active: bool)
## Un colpo della raffica si abbatte: subito, o quando arriva se è lento (salto,
## scavo, miccia). Gli stessi dati di technique_launched della squadra. Da qui
## partono ralenti, scossa, lampo e scritte.
signal shot_landed(slot: int, technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2)
## Il colpo dopo deve aspettare (true: il ralenti e la carica devono ancora
## finire) o può partire (false).
signal launch_held_changed(held: bool)
## Una scena da guardare (Focus, raffica, All-Out) è cominciata o finita, con la
## camera già tornata: le schermate che fermano il gioco aspettano che finisca.
signal scene_changed(active: bool)
## Se adesso la pausa si può aprire: mai durante Focus, raffica o All-Out, con un'altra
## schermata aperta, o nell'attimo dopo una scena, quando una schermata può aprirsi da sola.
signal menu_allowed_changed(allowed: bool)

## Quanto si è pagata ogni tecnica in coda, nell'ordine della coda. Parte ogni
## volta che cambia: chi scrive i costi legge da qui.
signal queue_paid_changed(paid: PackedFloat32Array)
## Debito di sangue: il Focus non bastava, il domatore paga questa parte della sua vita; e
## la riprende se la mossa esce dalla coda senza partire.
signal life_owed(share: float)
signal life_returned(share: float)

@export var config: TimeConfig
## Se partire fermi, in attesa della schermata di scelta della squadra.
@export var wait_for_start: bool = false
## Durata dei cut-in. Vuoto: niente cut-in, la raffica parte subito.
@export var cut_in: FocusCutInConfig
## Colpi legati: il tetto del Focus dalle cadute lungo i fili.
@export var links_config: LinksConfig

var sim_speed: float = 1.0
var focus: float = 0.0
var focus_active: bool = false
var _run_over: bool = false
var _choosing: bool = false  # l'ultimo choosing_changed mandato
var _waiting: bool = false
# Fermo per la scelta di una carta di level-up.
var _paused: bool = false
# Fermo per la scelta della passiva di un'evoluzione.
var _evolving: bool = false
# Fermo per il patto di reclutamento.
var _pact: bool = false
## Il boss è stato annunciato: il gioco resta fermo finché non si apre il duello.
var _duel: bool = false
# Fermo per la proposta di una mossa da imparare (sistema Mosse).
var _learning: bool = false
var _prize: bool = false
# Fermo mentre si guarda una scena (il boss che entra nella tana).
var _staged: bool = false
var _carded: bool = false
# Fermo per la pausa.
var _menu: bool = false
var _menu_allowed: bool = false
# Quante tecniche ci sono in coda (dalla squadra).
var _queue_size: int = 0
# Cut-in in corso: secondi veri che restano.
var _cut_in_left: float = 0.0
# Raffica in corso: il Focus non si riapre. _reopen_left conta i secondi veri
# dopo che la coda si è svuotata.
var _burst_lock: bool = false
# Colpo fermo: secondi veri in cui, nella raffica, il gioco quasi si ferma
# sul colpo appena partito.
var _hit_stop_left: float = 0.0
var _windup_left: float = 0.0  # secondi veri di carica che restano
var _reopen_left: float = 0.0
# Colpi legati: secondi di gioco prima che arrivi il colpo lento appena
# partito, se intanto è venuto il momento della prossima carica, e quanto
# Focus hanno già dato in questa raffica le cadute lungo i fili.
var _landing_left: float = 0.0
var _windup_due: bool = false
var _linked_focus: float = 0.0
# Il colpo lento partito e non ancora arrivato: i suoi dati (quelli di
# shot_landed, vuoto = nessuno) e i secondi di gioco che mancano.
var _impact: Array = []
var _impact_left: float = 0.0
var _held: bool = false  # l'ultimo launch_held_changed mandato
# La scena: la camera è fuori dalla vista classica, i secondi di gioco che restano
# all'All-Out, quelli veri di riposo, e l'ultimo scene_changed mandato.
var _camera_away: bool = false
var _show_left: float = 0.0
# Cimeli (mappa delle zone): la prima tecnica di ogni Focus è gratis; quanta parte
# della ricarica da solo resta.
var _first_free: bool = false
var _regen_share: float = 1.0
## Nectar Theft col suo Scambio: di quanto torna più in fretta, e per quanto.
var _hurry: float = 0.0
var _hurry_left: float = 0.0
var _rest_left: float = 0.0
var _scene: bool = false
var _scene_held: bool = false


func _ready() -> void:
	# Una copia per questa run: le carte di level-up la cambiano senza toccare il file.
	config = config.duplicate() as TimeConfig
	focus = config.focus_start
	# In attesa della scelta della squadra il gioco è fermo.
	_waiting = wait_for_start
	_refresh_speed()
	choosing_changed.emit(_choosing)
	focus_changed.emit(focus_active)
	focus_amount_changed.emit(focus, config.focus_max)
	focus_cost_changed.emit(focus_cost())  # Passo M33b


func _process(delta: float) -> void:
	_update_discount(delta * sim_speed)  # Passo M33b: Affilatura
	if _hit_stop_left > 0.0:
		_hit_stop_left -= delta
		if _hit_stop_left <= 0.0:
			_hit_stop_left = 0.0
			_refresh_speed()
			# Finito il ralenti, se c'è un altro colpo comincia la sua carica.
			_start_windup()
	if _windup_left > 0.0:
		_windup_left -= delta
		if _windup_left <= 0.0:
			_end_windup()
	if not _impact.is_empty():
		_impact_left -= delta * sim_speed
		if _impact_left <= 0.0:
			_land(_impact)
	if _landing_left > 0.0:
		_landing_left -= delta * sim_speed
	elif _windup_due:
		# Dal fotogramma dopo la fine dell'attesa: il colpo è arrivato anche
		# per il combattimento, che conta dopo di qui.
		_windup_due = false
		_start_windup()
	if _cut_in_left > 0.0:
		_cut_in_left -= delta
		if _cut_in_left <= 0.0:
			_end_cut_in()
	if _burst_lock and _queue_size == 0 and _cut_in_left <= 0.0 and _impact.is_empty():
		_reopen_left -= delta
		if _reopen_left <= 0.0:
			_burst_lock = false
	_update_scene(delta)
	# Ricarica in secondi di gioco: a Focus aperto sale più piano, così
	# restare al rallentatore non riempie la barra.
	_give_returned()
	var before: float = focus
	focus = minf(focus + config.focus_regen_per_second * _regen_share * (1.0 + _hurry) * delta * sim_speed, config.focus_max)
	if _hurry_left > 0.0:
		_hurry_left -= delta * sim_speed
		if _hurry_left <= 0.0:
			_hurry = 0.0
	if focus != before:
		focus_amount_changed.emit(focus, config.focus_max)


func _unhandled_input(event: InputEvent) -> void:
	if _cut_in_left > 0.0:
		# Spazio o clic saltano i cut-in.
		if event.is_action_pressed(&"focus") or event.is_action_pressed(&"focus_confirm"):
			_end_cut_in()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(&"focus") and not _duel and not _run_over and not _waiting and not _paused and not _evolving and not _pact and not _learning and not _prize and not _menu and not _staged and not _carded:
		if not focus_active and _burst_lock:
			return
		_set_focus_active(not focus_active)


## Da collegare al segnale technique_queue_changed della squadra: serve a
## sapere se alla chiusura del Focus c'è una raffica da annunciare.
func on_technique_queue_changed(slots: PackedInt32Array) -> void:
	_queue_size = slots.size()
	# Passo M33b: le tecniche partite (in testa alla coda) non tornano più.
	while _paid.size() > _queue_size:
		_last_paid = _paid[0]
		_forget_paid(0)
	if _burst_lock and _queue_size == 0:
		_reopen_left = config.focus_reopen_delay
		_set_held(false)


## Da collegare al segnale view_mode_changed della camera: finché non è tornata
## alla vista classica la scena non è finita.
func on_view_mode_changed(mode: int) -> void:
	_camera_away = mode != CameraRig.Mode.CLASSIC


## Da collegare al segnale gather_requested del sistema All-Out.
func on_all_out_gather_requested(seconds: float) -> void:
	_show_left = seconds + config.all_out_show_seconds
	_update_scene(0.0)


## Da collegare al segnale travel_requested della camera: durante la carica, i
## secondi veri in più che le servono per arrivare dove il colpo cadrà.
func on_travel_requested(seconds: float) -> void:
	if _windup_left > 0.0:
		_windup_left += seconds


## Da collegare al segnale squad_chosen della schermata di scelta: il tempo parte.
func on_squad_chosen(_monsters: Array[MonsterData]) -> void:
	if not _waiting:
		return
	_waiting = false
	_refresh_speed()


## Da collegare al segnale level_up_changed della progressione: mentre si
## sceglie una carta il gioco è fermo; poi riparte com'era (anche in Focus).
func on_level_up_changed(active: bool) -> void:
	_paused = active
	_refresh_speed()


## Da collegare al segnale evolution_changed dell'evoluzione: mentre si sceglie
## la passiva del nuovo stadio il gioco è fermo, come per le carte.
func on_evolution_changed(active: bool) -> void:
	_evolving = active
	_refresh_speed()


## Da collegare al segnale pact_changed del sistema Patto: mentre si sceglie
## il patto il gioco è fermo, come per le carte (anche il conto alla rovescia
## dell'élite a terra).
func on_pact_changed(active: bool) -> void:
	_pact = active
	_refresh_speed()


## Da collegare al segnale learning_changed del sistema Mosse: la proposta di
## una mossa da imparare si apre dentro una pausa, ma il gioco resta fermo
## finché non è finita anche se la pausa sotto si chiudesse prima.
func on_learning_changed(active: bool) -> void:
	_learning = active
	_refresh_speed()


## Da collegare al segnale choice_changed dei premi delle roccaforti e della tana
## (mappa delle zone; mai aperti insieme): mentre si sceglie il gioco è fermo.
func on_prize_changed(active: bool) -> void:
	_prize = active
	_refresh_speed()


## Da collegare al segnale staged_changed dell'ingresso nella tana: durante la scena il gioco è fermo per
## tutti; chi si deve vedere vivo la velocità la riceve dal regista.
func on_staged_changed(active: bool) -> void:
	_staged = active
	_refresh_speed()
	# Le schermate che si aprono da sole aspettano che finisca.
	_update_scene(0.0)


## Da collegare al segnale held_changed delle carte girate dove si gioca (CardScene): presa la carta il gioco
## resta fermo ancora un attimo, e le altre schermate aspettano.
func on_cards_held(active: bool) -> void:
	_carded = active
	_refresh_speed()
	_update_scene(0.0)


## Da collegare al segnale menu_changed della pausa.
func on_menu_changed(active: bool) -> void:
	_menu = active
	_refresh_speed()


## Da collegare al segnale pact_accepted del sistema Patto: il costo "il
## Focus massimo scende" (FOCUS_MAX). La barra non supera il nuovo massimo.
func on_pact_accepted(_elite_id: int, _kind: EnemyData, offer: PactOfferData, _slot: int) -> void:
	if offer == null or offer.effect != PactOfferData.Effect.FOCUS_MAX:
		return
	config.focus_max = maxf(config.focus_max - offer.amount, 0.0)
	focus = minf(focus, config.focus_max)
	focus_amount_changed.emit(focus, config.focus_max)


## Da collegare al segnale focus_gifted dei premi delle roccaforti (mappa delle zone):
## il Focus massimo sale, e la parte nuova è piena.
func on_focus_gifted(amount: float) -> void:
	config.focus_max += amount
	focus = minf(focus + amount, config.focus_max)
	focus_amount_changed.emit(focus, config.focus_max)


## Da collegare ai segnali first_free_changed e regen_changed dei cimeli (mappa delle zone).
func on_first_free_changed(active: bool) -> void:
	_first_free = active


func on_regen_changed(share: float) -> void:
	_regen_share = share


## Da collegare al segnale focus_hurried del combattimento: per seconds secondi di gioco il
## Focus torna più in fretta di share.
func on_focus_hurried(share: float, seconds: float) -> void:
	_hurry = maxf(share, _hurry)
	_hurry_left = seconds


## Da collegare al segnale card_applied della progressione: le carte del
## domatore che riguardano il Focus (massimo, ricarica).
func on_card_applied(card: CardData) -> void:
	if card.kind != CardData.Kind.TAMER or not card.property in config:
		return
	config.set(card.property, card.apply_to(config.get(card.property)))
	focus = minf(focus, config.focus_max)
	focus_amount_changed.emit(focus, config.focus_max)
	focus_cost_changed.emit(focus_cost())  # Passo M33b


## Da collegare al segnale technique_priced della squadra: cosa cambia il prezzo
## della tecnica che entra in coda subito dopo (vale solo per quella).
func on_technique_priced(gem_cost: float, free: bool, gifted: bool, no_repeat: bool) -> void:
	_next_gem_cost = gem_cost
	_next_free = free
	_next_gifted = gifted
	_next_no_repeat = no_repeat


## Da collegare al segnale technique_queued della squadra: una tecnica costa Focus.
func on_technique_queued(repeat: int = 0) -> void:
	var debt: float = _next_debt
	_next_debt = 0.0
	# Passo M33b: costa quanto costa adesso (Affilatura), e si ricorda.
	# Dal 2026-12-05 ogni tecnica in più dello stesso mostro costa di più.
	var cost: float = _price(0 if _next_no_repeat else repeat, _next_gem_cost)
	# Staffetta: quanto fa risparmiare si toglie dal suo rimborso. Se la mossa
	# era già gratis per conto suo, niente.
	if _next_gifted and not _paid.is_empty():
		_saved[_paid.size() - 1] = 0.0 if _next_free else cost
	if _next_free or _next_gifted or (_first_free and _paid.is_empty()):
		cost = 0.0
	# Non si segna mai più di quello che si prende: se no, togliendola, tornerebbe
	# Focus mai pagato.
	var owed: float = maxf(cost - focus, 0.0) * debt
	if links_config != null or owed > 0.0:
		cost = minf(cost, focus)
	on_technique_priced(0.0, false, false, false)
	if owed > 0.0:
		life_owed.emit(owed)
	_blood.append(owed)
	_paid.append(cost)
	_saved.append(0.0)
	queue_paid_changed.emit(_paid.duplicate())
	focus = maxf(focus - cost, 0.0)
	focus_amount_changed.emit(focus, config.focus_max)


## Da collegare al segnale technique_unqueued della squadra: il costo torna indietro.
func on_technique_unqueued() -> void:
	# Passo M33b: torna quello che era stato pagato (l'ultima messa in coda).
	var refund: float = config.focus_cost_per_technique
	if not _paid.is_empty():
		refund = _refund_of(_paid.size() - 1)
		_give_life_back(_paid.size() - 1)
		_forget_paid(_paid.size() - 1)
	focus = minf(focus + refund, config.focus_max)
	focus_amount_changed.emit(focus, config.focus_max)


## Da collegare al segnale swap_paid della riserva: un cambio costa Focus.
func on_swap_paid(cost: float) -> void:
	focus = maxf(focus - cost, 0.0)
	focus_amount_changed.emit(focus, config.focus_max)


## Da collegare al segnale technique_withdrawn della squadra (cambio con la
## riserva): torna quello che era stato pagato per quel posto della coda.
func on_technique_withdrawn(place: int) -> void:
	if place < 0 or place >= _paid.size():
		return
	focus = minf(focus + _refund_of(place), config.focus_max)
	_give_life_back(place)
	_forget_paid(place)
	focus_amount_changed.emit(focus, config.focus_max)


## Da collegare al segnale technique_lost della squadra (KO): il Focus di quel
## posto della coda è perso, i conti degli altri restano i loro.
func on_technique_lost(place: int) -> void:
	if place >= 0 and place < _paid.size():
		_forget_paid(place)


## Da collegare al segnale debt_opened della squadra (Debito di sangue): la mossa che
## entra in coda subito dopo può costare vita, tanta per ogni punto di Focus che manca.
func on_debt_opened(life_per_focus: float) -> void:
	_next_debt = life_per_focus


# Quanto torna togliendo la tecnica di questo posto: il pagato meno quello che
# ha fatto risparmiare (Staffetta), mai sotto zero.
func _refund_of(place: int) -> float:
	return maxf(_paid[place] - _saved[place], 0.0)


# E la vita pagata per la tecnica di questo posto.
func _give_life_back(place: int) -> void:
	if _blood[place] > 0.0:
		life_returned.emit(_blood[place])


# La tecnica di questo posto non è più in coda. Se era il regalo di Staffetta,
# quella prima non ha più fatto risparmiare niente.
func _forget_paid(place: int) -> void:
	if place > 0:
		_saved[place - 1] = 0.0
	_paid.remove_at(place)
	_saved.remove_at(place)
	_blood.remove_at(place)
	queue_paid_changed.emit(_paid.duplicate())


## Da collegare al segnale focus_granted della squadra (batteria del lemure) e
## del sistema All-Out: Focus regalato (o ripreso, se negativo).
func on_focus_granted(amount: float) -> void:
	focus = clampf(focus + amount, 0.0, config.focus_max)
	focus_amount_changed.emit(focus, config.focus_max)


## Da collegare al segnale focus_returned dell'orda (Flare): torna un po' di
## Focus, sempre meno di quanto è costata la mossa. Si aspetta il fotogramma
## dopo, quando si sa cosa era stato pagato.
func on_focus_returned(amount: float) -> void:
	_returned += amount


func _give_returned() -> void:
	if _returned <= 0.0:
		return
	var back: float = minf(_returned, _last_paid - 1.0)
	_returned = 0.0
	if back > 0.0:
		_last_paid -= back
		on_focus_granted(back)


## Da collegare al segnale enemies_knocked_down dell'orda: ogni nemico mandato a
## terra ricarica il Focus.
func on_enemies_knocked_down(count: int) -> void:
	focus = minf(focus + config.focus_per_knockdown * count, config.focus_max)
	focus_amount_changed.emit(focus, config.focus_max)


## Da collegare al segnale linked_knocked_down dell'orda: chi cade lungo i fili
## ricarica il Focus come gli altri, ma con un massimo per raffica.
func on_linked_knocked_down(count: int) -> void:
	if links_config == null:
		return
	var gain: float = minf(config.focus_per_knockdown * count, links_config.linked_focus_max - _linked_focus)
	_linked_focus += gain
	on_focus_granted(gain)


## Da collegare al segnale landing_awaited della squadra: il colpo appena
## partito arriva (o finisce di tirare, con Perno) fra seconds secondi di gioco.
## La carica del prossimo, che fermerebbe il gioco, comincia solo dopo.
func on_landing_awaited(seconds: float) -> void:
	_landing_left = seconds


## Da collegare al segnale elite_knocked_down dell'orda: un élite a terra
## ricarica il Focus più di un nemico comune.
func on_elite_knocked_down(_id: int, _position: Vector2) -> void:
	focus = minf(focus + config.focus_per_elite_knockdown, config.focus_max)
	focus_amount_changed.emit(focus, config.focus_max)


## Da collegare al segnale elite_defeated dell'orda: un élite sconfitto
## ricarica il Focus.
func on_elite_defeated(_id: int, _position: Vector2, _kind: EnemyData, _source: int, _seconds: float) -> void:
	focus = minf(focus + config.focus_per_elite_defeat, config.focus_max)
	focus_amount_changed.emit(focus, config.focus_max)


## Da collegare al segnale run_ended del sistema Run: il gioco si ferma del
## tutto e il Focus non si apre più.
## Da collegare al segnale duel_announced del passaggio al duello: il gioco si
## ferma, e come a fine partita si chiudono cut-in, carica del colpo e Focus.
func on_duel_announced(_seconds: float) -> void:
	_duel = true
	_drop_impact()
	if _cut_in_left > 0.0:
		_cut_in_left = 0.0
		cut_in_changed.emit(false)
	if _windup_left > 0.0:
		_end_windup()
	if focus_active:
		focus_active = false
		focus_changed.emit(false)
	_refresh_speed()


func on_run_ended(_survived: bool, _elapsed: float) -> void:
	_run_over = true
	_drop_impact()
	if _cut_in_left > 0.0:
		_cut_in_left = 0.0
		cut_in_changed.emit(false)
	if _windup_left > 0.0:
		_end_windup()
	if focus_active:
		focus_active = false
		focus_changed.emit(false)
	_refresh_speed()


func _set_focus_active(active: bool) -> void:
	focus_active = active
	_landing_left = 0.0
	_windup_due = false
	_drop_impact()
	var announce: bool = not active and _queue_size > 0
	if announce:
		_linked_focus = 0.0
		_burst_lock = true
		_reopen_left = config.focus_reopen_delay
		if cut_in != null:
			_cut_in_left = cut_in.pause_seconds(_queue_size)
	_refresh_speed()
	focus_changed.emit(active)
	if _cut_in_left > 0.0:
		cut_in_changed.emit(true)
	elif announce:
		_start_windup()
	_update_scene(0.0)


func _end_cut_in() -> void:
	_cut_in_left = 0.0
	_refresh_speed()
	cut_in_changed.emit(false)
	_start_windup()


# La carica del prossimo colpo della raffica, se ce n'è uno.
func _start_windup() -> void:
	if not _burst_lock or focus_active or _run_over or _queue_size == 0 or config.windup_seconds <= 0.0:
		_set_held(false)
		return
	if _windup_left > 0.0:
		return
	if _landing_left > 0.0:
		_windup_due = true
		return
	_windup_left = config.windup_seconds
	_refresh_speed()
	windup_changed.emit(true)


func _end_windup() -> void:
	_windup_left = 0.0
	_refresh_speed()
	windup_changed.emit(false)
	_set_held(false)


## Da collegare al segnale technique_launched della squadra: nella raffica,
## a ogni colpo il gioco quasi si ferma per un attimo (colpo fermo, deciso da
## Davide il 2026-12-04), così si vede bene chi colpisce. Un colpo lento lo ha
## quando arriva: fino a lì si guarda il mostro saltare o la miccia bruciare.
func on_technique_launched(slot: int, technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2) -> void:
	var shot: Array = [slot, technique, origin, a, b]
	if not _burst_lock or focus_active:
		shot_landed.emit.callv(shot)
		return
	_set_held(_queue_size > 0 and config.hit_stop_seconds > 0.0 and config.windup_seconds > 0.0)
	_impact_left = minf(technique.landing_seconds(origin, a), config.impact_wait_max)
	if _impact_left > 0.0:
		_impact = shot
	else:
		_land(shot)


# Il colpo si abbatte.
func _land(shot: Array) -> void:
	_drop_impact()
	shot_landed.emit.callv(shot)
	if config.hit_stop_seconds <= 0.0:
		return
	# L'ultimo colpo della raffica (coda già vuota) ha un colpo fermo più lungo.
	_hit_stop_left = config.finale_hit_stop_seconds if _queue_size == 0 else config.hit_stop_seconds
	_refresh_speed()


func _drop_impact() -> void:
	_impact = []
	_impact_left = 0.0


func _set_held(held: bool) -> void:
	if held != _held:
		_held = held
		launch_held_changed.emit(held)


## La grande carica (mappa delle zone): le schermate che si aprono da sole aspettano.
func on_scene_held(active: bool) -> void:
	_scene_held = active
	_update_scene(0.0)


# Se c'è una scena da guardare. Comincia subito; finisce dopo un attimo di riposo
# con la camera tornata, così le schermate non cadono addosso all'ultimo colpo.
func _update_scene(delta: float) -> void:
	_show_left = maxf(_show_left - delta * sim_speed, 0.0)
	if focus_active or _burst_lock or _camera_away or _scene_held or _staged or _carded or _show_left > 0.0:
		_rest_left = config.scene_rest_seconds
	else:
		_rest_left -= delta
	var active: bool = _rest_left > 0.0
	if active != _scene:
		_scene = active
		scene_changed.emit(active)
	_refresh_menu()


# La grande carica tiene le schermate in attesa per un minuto: la pausa no.
func _refresh_menu() -> void:
	var allowed: bool = not _choosing and not _burst_lock and not _camera_away and _show_left <= 0.0 and (_scene_held or not _scene)
	if allowed != _menu_allowed:
		_menu_allowed = allowed
		menu_allowed_changed.emit(allowed)


# La velocità del gioco in questo momento: fermo se si aspetta, se la run è
# finita o se si sta scegliendo una carta, un'evoluzione o il patto; altrimenti lento in Focus, normale fuori.
func _refresh_speed() -> void:
	var stopped: bool = _duel or _waiting or _run_over or _paused or _evolving or _pact or _learning or _prize or _menu or _staged or _carded
	if (stopped or focus_active) != _choosing:
		_choosing = not _choosing
		choosing_changed.emit(_choosing)
		_refresh_menu()
	if stopped or _cut_in_left > 0.0 or (_windup_left > 0.0 and not focus_active):
		_set_sim_speed(0.0)
	elif _hit_stop_left > 0.0 and not focus_active:
		_set_sim_speed(config.hit_stop_speed)
	else:
		_set_sim_speed(config.focus_speed if focus_active else config.normal_speed)


func _set_sim_speed(value: float) -> void:
	sim_speed = value
	sim_speed_changed.emit(sim_speed)


# --- Passo M33b: Affilatura -------------------------------------------------------

## Quanto costa adesso confermare una tecnica: parte con la run, poi ogni volta
## che cambia (Affilatura comincia o finisce, una carta del domatore). Lo
## ascolta chi controlla se il Focus basta (la ruota delle tecniche).
signal focus_cost_changed(cost: float)

# Affilatura: per quanti secondi di gioco ancora le tecniche costano meno, e
# quanto meno (0.5 = la metà).
var _discount_left: float = 0.0
var _discount_share: float = 0.0
# Quanto è costata ognuna delle tecniche in coda (in ordine): se una torna
# indietro si restituisce quello, anche se intanto lo sconto è finito.
var _paid: PackedFloat32Array = PackedFloat32Array()
# Quanto è costata l'ultima tecnica partita, e il Focus che deve ancora tornare.
var _last_paid: float = 0.0
var _returned: float = 0.0
# Colpi legati: quanto ognuna ha fatto risparmiare a quella dopo (Staffetta), e
# il prezzo annunciato per la prossima (technique_priced).
var _saved: PackedFloat32Array = PackedFloat32Array()
# Debito di sangue: la vita pagata per ognuna (parte della massima), e quanta ne costa un
# punto di Focus che manca alla prossima.
var _blood: PackedFloat32Array = PackedFloat32Array()
var _next_debt: float = 0.0
var _next_gem_cost: float = 0.0
var _next_free: bool = false
var _next_gifted: bool = false
var _next_no_repeat: bool = false


## Quanto costa adesso una tecnica (con lo sconto dell'Affilatura, se c'è).
## repeat = quante tecniche dello stesso mostro sono già in coda: ognuna
## aggiunge focus_cost_repeat (sequenze, deciso da Davide il 2026-12-05).
func focus_cost(repeat: int = 0) -> float:
	return _price(repeat, 0.0)


# Lo stesso, col Focus in più di una gemma (che non si sconta).
func _price(repeat: int, gem_cost: float) -> float:
	var share: float = clampf(_discount_share, 0.0, 1.0) if _discount_left > 0.0 else 0.0
	return LinkRules.price(config.focus_cost_per_technique, config.focus_cost_repeat, 1.0 - share, repeat, gem_cost)


## Da collegare al segnale reactions_triggered dell'orda: l'Affilatura (Aria +
## Metallo) fa costare meno le tecniche per qualche secondo di gioco. Se scatta
## di nuovo mentre dura riparte (vale lo sconto più forte).
func on_reactions_triggered(reaction: ReactionData, _positions: PackedVector2Array, _links: PackedVector2Array, _source: int) -> void:
	if reaction.focus_discount_share <= 0.0 or reaction.focus_discount_seconds <= 0.0:
		return
	_discount_share = maxf(_discount_share, reaction.focus_discount_share) if _discount_left > 0.0 else reaction.focus_discount_share
	_discount_left = maxf(_discount_left, reaction.focus_discount_seconds)
	focus_cost_changed.emit(focus_cost())


## Per quanti secondi di gioco ancora le tecniche costano meno (per le prove).
func focus_discount_left() -> float:
	return maxf(_discount_left, 0.0)


# Lo sconto scorre col tempo di gioco (in Focus, al rallentatore).
func _update_discount(sim_delta: float) -> void:
	if _discount_left <= 0.0:
		return
	_discount_left -= sim_delta
	if _discount_left <= 0.0:
		_discount_left = 0.0
		_discount_share = 0.0
		focus_cost_changed.emit(focus_cost())
