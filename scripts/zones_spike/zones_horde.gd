class_name ZonesHorde
extends HordeLinks
## L'orda della prova sulla brughiera (docs/PIANO_ZONE.md): ogni nemico può stare
## in una banda (la guarnigione di una roccaforte, una pattuglia, una colonna).
## Una banda nasce nei posti che le dice ZonesWar, sta schierata o marcia finché
## non le si ordina di attaccare, e chi resta troppo lontano dal domatore sparisce
## senza contare come battuto. Dice per ogni banda chi nasce, chi cade e chi torna.

## Sono nati amount nemici della banda.
signal band_born(band: int, amount: int)
## Ne sono caduti amount (battuti dalla squadra), e ne sono spariti amount perché
## lontani: questi non danno esperienza e tornano nel numero.
signal band_lost(band: int, amount: int)
signal band_returned(band: int, amount: int)
## Travolti dalla sella: quanti, e dove.
signal trampled(count: int, center: Vector2)
## La sella è andata addosso a un élite: è caduto, o ha tenuto. Le scosse ai lati, a coppie di punti.
signal elite_bumped(fell: bool)
signal sparked(links: PackedVector2Array, element: TypeData)
## Colpiti da un luogo (ZonesTricks): quanti.
signal place_hit(count: int)

## Il guardiano della roccaforte index è nato: è l'élite numero id.
signal guardian_born(id: int, index: int)

## L'élite vagante dell'attività errand è in campo; non c'è più (battuto, o sparito perché
## lontano con questa parte della sua vita).
signal roamer_born(id: int, errand: int)
signal roamer_left(errand: int, share: float)
signal roamer_gone(errand: int)

## Gli eventi (ZonesEvents): quanti del gruppo sono andati a terra, uno per uno; chi, col patto,
## arriva già cresciuto (raduno, Colosso; stage conta da 0); il guardiano a caccia è tornato a casa.
signal host_beaten(total: int)
## Subito prima: dove è caduto l'ultimo di loro.
signal host_felled(at: Vector2)
signal captive_born(id: int, stage: int)
## Partendo da soli, le creature vicine alla partenza (track = quale): dov'è adesso, e se ha visto il domatore; il domatore le è arrivato vicino; è lontana e sparisce, con questa parte della
## sua vita; è a terra (il suo numero, per il patto).
signal first_moved(track: int, at: Vector2, awake: bool)
signal first_reached
signal first_left(track: int, at: Vector2, share: float)
signal first_fell(track: int, elite_id: int, at: Vector2)
## Dove la brughiera è in fiore, chi cade lascia un fiore (per Pickups).
signal flower_wanted(spot: Vector2, focus: float, seconds: float, petals: Color, heart: Color)
signal hunter_left(index: int)
## Chi va per la sua strada (creatura rara, Colosso): dov'è e quanta vita gli resta; è sparito
## perché lontano; è a terra.
signal walker_moved(at: Vector2, share: float)
signal walker_left
signal walker_fell(id: int)
## Il pestone del Colosso ha preso tanti dei suoi; un luogo ha colpito il guardiano che insegue.
signal crushed(count: int)
signal hunter_struck
## Il raduno che dormiva è sveglio. I ladri: dov'è chi ha il cimelio in bocca e quanto è alto; è caduto
## per la volta numero times. L'assalto: dove sono gli scudi e verso dove guardano; uno si è rotto.
signal host_woken
signal bearer_moved(at: Vector2, tall: float)
signal loot_passed(times: int)
signal shields_told(spots: PackedVector2Array, ways: PackedVector2Array)
signal shield_broken(at: Vector2, way: Vector2)
## La stella che cade: quanti ce ne sono sotto. La sfida: dov'è lo sfidante e quanta vita gli resta; è
## sparito perché lontano; è a terra.
signal star_filled(count: int)
signal champion_moved(at: Vector2, share: float)
signal champion_left
signal champion_fell
## La notte scorsa, per numero di mostro: è in campo (il numero dell'élite); quanta vita gli resta; è sparito
## perché lontano; è a terra, e ci resta finché non ci sono tutti. La brughiera sveglia: quanti ne hanno
## battuti i luoghi.
signal ghost_born(n: int, id: int)
signal ghost_moved(n: int, at: Vector2, share: float)
signal ghost_left(n: int)
signal ghost_fell(n: int, at: Vector2)
signal moor_beaten(total: int)
## Per gli attacchi degli élite: questo adesso sta fermo a guardare (o scappa).
signal elite_quieted(id: int, active: bool)
## Per la telecamera: vicino al Colosso si allontana di tante volte.
signal camera_widened(multiplier: float)

@export var zones: ZonesConfig

## Partendo da soli, una delle creature in campo.
class FirstOne:
	extends RefCounted
	var track: int = 0
	var home: Vector2 = Vector2.ZERO
	var awake: bool = false
	var near: bool = false
	## Quanto le manca per sparire (-INF = non scappa).
	var flees: float = -INF


## Di quanto chi viene travolto vola nel verso della corsa, oltre che di lato.
const ALONG: float = 0.9
## Chi scappa corre un po' più del suo gruppo, per stargli dietro.
const CATCH_UP: float = 1.15
## Quanti segni al massimo passano in un fotogramma.
const MOST_SEEDS: int = 12
## Quanto lontano guarda chi si disperde.
const AWAY: float = 20.0
## Chi aspetta il patto del raduno resta a terra un po' più di un élite.
const CAPTIVE_SECONDS: float = 15.0
## Il Colosso in marcia non lo sposta nessuno: si rinnova a ogni fotogramma.
const HEAVY_SECONDS: float = 0.1
## La creatura rara: quanto resta a terra (chi la insegue in sella deve tornare indietro) e quanto è
## grande: è piccola, allo stadio 1.
const RARE_SECONDS: float = 20.0
const RARE_SIZE: float = 2.2
## Quanto vicino a casa sparisce il guardiano che torna.
const HOME_NEAR: float = 5.0
## Finita la sfida, per quanti secondi lo sfidante corre via prima di sparire.
const CHAMPION_LEAVES: float = 4.0
## La guerra: fino a quanto dal mezzo si è in prima fila, quanti per parte volano a ogni colpo; i due
## guardiani si vanno addosso tante volte al secondo (in radianti), da tanto lontano, a questo passo.
const CLASH_DEEP: float = 3.2
const CLASH_TOSSED: int = 2
const PANIC_SECONDS: float = 5.0
## Quanto forte li scaglia la caduta del gigante, rispetto al galoppo.
const SWEPT_LIFT: float = 5.0
const DUEL_BEAT: float = 4.0
const DUEL_REACH: float = 2.6
const DUEL_SPEED: float = 8.0
## Zitti attorno al boss che entra: quanto stanno dentro il bordo della tana, e fra una fila e l'altra.
const HUSH_WALL: float = 3.5
const HUSH_ROW: float = 2.4
## Uno scudo: quanto è largo ciò che copre (coseno), e da quanto vicino un colpo gli cade in testa.
const SHIELD_SIDE: float = 0.2
const SHIELD_OVER: float = 0.35

# Per nemico: la banda (-1 = nessuna) e il suo posto rispetto al centro della banda.
var _band: PackedInt32Array = PackedInt32Array()
var _post: PackedVector2Array = PackedVector2Array()
# La velocità di chi è in volo, travolto (chi è sospeso il ciclo dell'orda lo tiene fermo).
var _toss: PackedVector2Array = PackedVector2Array()
# Per banda: il centro, e se attacca (1) o tiene il suo posto (0).
var _centers: Dictionary[int, Vector2] = {}
var _attacking: Dictionary[int, bool] = {}
# Dove nascono i prossimi, e di che banda sono (mentre si crea un gruppo).
var _spots: PackedVector2Array = PackedVector2Array()
var _spawning: int = -1
var _lost: Dictionary[int, int] = {}
# Le bande che scappano (vero = ognuno per conto suo), e l'élite guardiano di chi è.
var _fleeing: Dictionary[int, bool] = {}
var _guardians: Dictionary[int, int] = {}
# Quanto corre chi scappa, se la sua banda ha un passo suo (i ladri).
var _paces: Dictionary[int, float] = {}
# L'élite vagante di che attività è, dove sta il suo gruppo, e se combatte.
var _roamers: Dictionary[int, int] = {}
var _roam_at: Dictionary[int, Vector2] = {}
var _roam_hunts: Dictionary[int, bool] = {}
# Il fango attorno al domatore (x, z, raggio), quanto ci si va veloci, e chi ci sta dentro.
var _mud: PackedVector3Array = PackedVector3Array()
var _mud_pace: float = 1.0
var _muddy: PackedByteArray = PackedByteArray()
# I cimeli presi (ZonesRelics); l'elemento del colpo in corso (Mortaio); la prossima
# reazione scoppia due volte, e quelle che stanno per farlo (Vetro); chi è caduto con un
# segno: dove (x, z) e quale (Seme).
var _relics: Array[RelicData] = []
var _striking: TypeData
var _double: bool = false
var _again: Array = []
var _seeds: PackedVector3Array = PackedVector3Array()
# L'ultimo colpo di un luogo che ha preso ogni élite.
var _struck: Dictionary[int, int] = {}
# Il gruppo di un evento, quanti ne sono andati a terra e chi è già contato; se è la grande
# carica cadono al primo travolgimento.
var _host: int = -1
var _host_line: MonsterData = null
var _host_count: int = 0
var _host_fell: Vector2 = Vector2.ZERO
var _host_told: int = 0
var _counted: PackedByteArray = PackedByteArray()
var _charging: bool = false
# Le creature del raduno: come i guardiani, ma allo stadio 2.
var _captives: Dictionary[EnemyData, EnemyData] = {}
# Le creature rare, una per linea, allo stadio 1 e senza attacchi; e i Colossi, enormi. Chi dei due è
# in strada (il numero, -1 = nessuno), dove va, quanto corre, e se la folla lo sposta.
var _rares: Dictionary[EnemyData, EnemyData] = {}
var _colossi: Dictionary[EnemyData, EnemyData] = {}
var _walker: int = -1
var _walker_goal: Vector2 = Vector2.ZERO
var _walker_speed: float = 0.0
var _walker_heavy: bool = false
# Partendo da soli: le creature da trovare (una per linea, allo stadio 1), quale è in campo (-1 =
# nessuna), dove sta, se ha visto il domatore e per quanto ancora scappa (-INF = non scappa).
@export var solo: ZonesSoloConfig
var _firsts: Dictionary[EnemyData, EnemyData] = {}
var _first_ones: Dictionary[int, FirstOne] = {}  # per numero di élite
# Il Colosso in campo, in marcia o padrone di una roccaforte; se la camera si è allontanata per lui.
var _colossus: int = -1
var _wide: bool = false
# I guardiani usciti a caccia (vero = torna a casa).
var _hunting: Dictionary[int, bool] = {}
# I guardiani in guerra: dove si azzuffano.
var _dueling: Dictionary[int, Vector2] = {}
var _duel_time: float = 0.0
# Sbuca il gigante: per quanto gli élite scappano ancora prima di sparire (-INF = non è successo).
var _panic_left: float = -INF
# Le bande che si fanno la guerra: i mostri della squadra non le mirano da soli.
var _at_war: Dictionary[int, bool] = {}
# La parte che il domatore aiuta nella guerra fra corrotti (-1 = nessuna).
var _helped: int = -1
# La banda che dorme (-1 = nessuna), se qualcuno l'ha appena toccata, e se si vedono ancora le zeta.
var _resting: int = -1
var _roused: bool = false
var _snoring: bool = false
# La banda che fa cerchio e guarda la sfida (-1 = nessuna); lo sfidante (il numero, -1 = nessuno), dove va,
# se combatte già, e per quanto ancora scappa (-INF = non scappa).
var _ring: int = -1
var _champion: int = -1
var _champion_goal: Vector2 = Vector2.ZERO
var _champion_fights: bool = false
var _champion_flees: float = -INF
# I mostri di chi perse l'ultima partita: le loro specie, chi è in campo (per numero di élite), i loro posti, se
# combattono, chi a terra aspetta gli altri, per quanto ancora scappano (-INF = non scappano).
var _ghost_kinds: Array[EnemyData] = []
var _ghosts: Dictionary[int, int] = {}
var _ghost_posts: PackedVector2Array = PackedVector2Array()
var _ghosts_fight: bool = false
var _ghosts_lie: Dictionary[int, bool] = {}
# Chi è tornato piccolo e aspetta il patto; chi se ne va, e per quanto corre ancora.
var _ghosts_wait: Dictionary[int, bool] = {}
var _ghosts_gone: Dictionary[int, float] = {}
# La brughiera è sveglia; sta colpendo adesso; quanti ne ha battuti.
var _awake: bool = false
var _by_moor: bool = false
var _moor_count: int = 0
# La stella che cade: dove, quanto larga (0 = non c'è), e quanti ne ha detti sotto.
var _star_at: Vector2 = Vector2.ZERO
var _star_radius: float = 0.0
var _star_count: int = 0
# Chi ha il cimelio in bocca (-1 = nessuno), dov'era, se ce n'è uno da portare e quante volte è caduto.
var _bearer: int = -1
var _bearer_at: Vector2 = Vector2.ZERO
var _has_loot: bool = false
var _loot_falls: int = 0
var _loot_times: int = 0
# Chi ha lo scudo davanti, quanti sono, e da dove arriva il colpo di adesso (INF = da nessuna parte).
var _shield: PackedByteArray = PackedByteArray()
var _shields: int = 0
var _shields_shown: bool = false
var _struck_from: Vector2 = Vector2.INF
var _squad_at: PackedVector2Array = PackedVector2Array()
# Le roccaforti con l'ostacolo rotto: il terreno nuovo, e la parte di vita che resta ai suoi.
# Chi ci è già entrato una volta; quanto manca al prossimo passo.
var _grounds: Dictionary[int, ZonesGroundData] = {}
var _gazes: Dictionary[int, float] = {}  # da che parte guarda l'occhio, per roccaforte
var _weaker: Dictionary[int, float] = {}
var _trod: PackedByteArray = PackedByteArray()
var _tread_left: float = 0.0
# La nebbia: chi ha visto il domatore (1), e chi è stato colpito e non lo perde più (2).
var _fog: bool = false
var _woken: PackedByteArray = PackedByteArray()
# Il quarto che cambia: quanti ne sono caduti dall'ultimo fiore, e chi ha appena preso un colpo di
# Fulmine coi piedi nell'acqua.
var _petals: int = 0
var _soaked: PackedInt32Array = PackedInt32Array()
# Come corre chi porta il domatore, e quando ogni élite può ricadere (secondi di gioco).
var _gait: ZonesGaitData
var _rammed: Dictionary[int, float] = {}
var _ride_time: float = 0.0
# L'ingresso del boss: la sua orda sta ferma a guardare, chiunque le passi vicino.
var _hushed: bool = false
var _stares: bool = false


func _ready() -> void:
	var kinds: Array[EnemyData] = enemy_types.duplicate()
	for kind: EnemyData in zones.guardians:
		var captive: EnemyData = kind.duplicate()
		captive.stage = 2
		captive.defeated_seconds = CAPTIVE_SECONDS
		_captives[kind] = captive
		kinds.append(captive)
		var rare: EnemyData = kind.duplicate()
		rare.display_name = "%s rara" % kind.monster.name_at(0)
		rare.stage = 1
		rare.sprite_size = RARE_SIZE
		rare.attack_damage = 0.0
		var none: Array[TechniqueData] = []
		rare.elite_techniques = none
		rare.defeated_seconds = RARE_SECONDS
		_rares[kind] = rare
		kinds.append(rare)
		_colossi[kind] = _new_colossus(kind)
		kinds.append(_colossi[kind])
		if solo != null:
			_firsts[kind] = _new_first(kind)
			kinds.append(_firsts[kind])
	_make_ghosts()
	kinds.append_array(_ghost_kinds)
	enemy_types = kinds
	super()
	_counted.resize(config.capacity + HordePrey.MOST)
	_band.resize(config.capacity + HordePrey.MOST)
	_post.resize(config.capacity + HordePrey.MOST)
	_toss.resize(config.capacity + HordePrey.MOST)
	_guided.resize(config.capacity + HordePrey.MOST)
	_spared.resize(config.capacity + HordePrey.MOST)
	_guides.resize(config.capacity + HordePrey.MOST)
	_muddy.resize(config.capacity + HordePrey.MOST)
	_trod.resize(config.capacity + HordePrey.MOST)
	_woken.resize(config.capacity + HordePrey.MOST)
	_shield.resize(config.capacity + HordePrey.MOST)


# La prima creatura di una linea: piccola, allo stadio 1, con una mossa sola.
func _new_first(kind: EnemyData) -> EnemyData:
	var one: EnemyData = kind.duplicate()
	one.display_name = kind.monster.name_at(0)
	one.stage = 1
	one.max_hp = solo.creature_life
	one.attack_damage = solo.creature_touch
	one.elite_attack_damage = solo.creature_blow
	one.elite_techniques = kind.elite_techniques.slice(0, 1)
	one.sprite_size = solo.creature_size
	one.radius = solo.creature_radius
	one.move_speed = solo.creature_speed
	one.defeated_seconds = solo.creature_waits
	return one


# Chi c'era in campo nell'ultima partita persa: la stessa linea, allo stadio a cui era arrivato. Se poi
# l'evento non esce restano specie mai usate.
func _make_ghosts() -> void:
	if not zones.event_kinds.any(func(event: ZonesEventData) -> bool: return event.kind == ZonesEventData.Kind.LAST_NIGHT):
		return
	var night: LastNight.Night = LastNight.read()
	var kinds: Array[EnemyData] = LastNight.kinds_of(night, zones.guardians)
	for n: int in kinds.size():
		var one: EnemyData = kinds[n].duplicate()
		var stage: int = night.members[n].stage
		one.display_name = one.monster.name_at(stage)
		one.stage = stage + 1
		one.sprite_size = zones.night_sizes[stage]
		one.radius = one.radius * zones.night_sizes[stage] / zones.night_sizes[-1]
		one.elite_attack_damage *= zones.night_harm
		one.elite_attack_interval = zones.night_every[mini(kinds.size(), zones.night_every.size()) - 1]
		one.defeated_seconds = zones.night_waits
		_ghost_kinds.append(one)


# Il Colosso di una linea: enorme, pesta a terra attorno a sé, e a terra resta come chi aspetta il patto.
func _new_colossus(kind: EnemyData) -> EnemyData:
	var one: EnemyData = kind.duplicate()
	one.display_name = "%s colosso" % kind.monster.name_at(2)
	one.sprite_size = zones.colossus_size
	one.radius = zones.colossus_radius
	one.stagger_hits = zones.colossus_stagger
	one.elite_telegraph_seconds = zones.colossus_warning
	one.elite_attack_interval = zones.colossus_rest
	one.defeated_seconds = CAPTIVE_SECONDS
	return one


## Da ZonesDraw. Le roccaforti ci sono da subito: una banda può arrivarci prima del domatore.
func on_run_drawn(drawn: ZonesConfig) -> void:
	zones = drawn
	for k: int in zones.strongholds.size():
		_centers[k] = zones.strongholds[k].center
		_attacking[k] = false


# --- Le bande -------------------------------------------------------------------------

## Da collegare al segnale band_wanted di ZonesWar: nascono tanti nemici quanti
## sono i posti (rispetto al centro della banda), e quello resta il posto di ognuno.
func on_band_wanted(band: int, center: Vector2, posts: PackedVector2Array, element: TypeData, share: float, stage_two_share: float) -> void:
	_centers[band] = center
	if not _attacking.has(band):
		_attacking[band] = false
	_spots = posts.duplicate()
	for k: int in _spots.size():
		_spots[k] += center
	_spawning = band
	var before: int = _count
	_line_wanted = _host_line if band == _host else null
	_spawn_many(posts.size(), -1, element, share, 1.0, stage_two_share)
	_line_wanted = null
	for i: int in range(before, _count):
		_post[i] = _pos[i] - center
		_hp[i] *= _weaker.get(band, 1.0)
		if _fleeing.has(band):
			_scare(i)
		elif _charging and band == _host:
			_attack_damage[i] *= zones.charge_hurt
		elif band == _resting or band == _ring:
			_attack_damage[i] = 0.0
	_spawning = -1
	_spots = PackedVector2Array()
	if _count > before:
		band_born.emit(band, _count - before)


## Da collegare al segnale band_ordered: attacca il domatore, o tiene il suo posto.
func on_band_ordered(band: int, attacks: bool) -> void:
	_attacking[band] = attacks


## Da collegare al segnale band_moved: il centro di una banda in marcia.
func on_band_moved(band: int, center: Vector2) -> void:
	_centers[band] = center


# I numeri di tutti: chi è in campo e chi è negli artigli del pipistrello (HordePrey), che quando
# torna giù deve ritrovare la sua banda com'è diventata.
func _everyone() -> PackedInt32Array:
	var all: PackedInt32Array = PackedInt32Array(range(_count))
	all.append_array(_prey.slots())
	return all


## Da collegare al segnale band_merged: chi è di una banda passa a un'altra. Di quella in cui
## arrivano l'orda deve già sapere centro e ordine (band_moved, band_ordered).
func on_band_merged(from: int, to: int) -> void:
	for i: int in _everyone():
		if _band[i] == from:
			_band[i] = to
			_post[i] += _centers.get(from, Vector2.ZERO) - _centers.get(to, Vector2.ZERO)
			_hp[i] *= _weaker.get(to, 1.0)
			if _fleeing.has(from):
				_calm(i)
	# Una banda in marcia finisce qui. Quella di casa di una roccaforte no: ci si nasce e ci si
	# rientra ancora, e il suo ordine deve restare.
	if from >= zones.strongholds.size():
		_attacking.erase(from)
	_fleeing.erase(from)
	_at_war.erase(from)


## Da ZonesWar: questa banda va a combatterne un'altra. Finché dura i mostri non la mirano da soli:
## farsi vedere lo decide il giocatore, avvicinandosi o con una mossa.
func on_band_warring(band: int) -> void:
	_at_war[band] = true


## Da ZonesWar: questa banda combatte col domatore, e la squadra non le fa più male (-1 = nessuna).
func on_band_helped(band: int) -> void:
	_helped = band


## Da ZonesWar: questa banda dorme. I mostri non la mirano da soli e non fa male a nessuno; la sveglia
## il primo colpo, o chi arriva in sella.
func on_band_rested(band: int) -> void:
	_resting = band


## Da ZonesWar: questa banda fa cerchio attorno al suo centro e guarda. Non fa male a nessuno, i mostri non la
## mirano e non la feriscono (-1 = il cerchio è rotto: tornano nemici come gli altri).
func on_band_ringed(band: int) -> void:
	var before: int = _ring
	_ring = band
	if band >= 0 or before < 0:
		return
	for i: int in _everyone():
		if _band[i] == before:
			_calm(i)


func on_band_roused(band: int) -> void:
	if band == _resting:
		_rouse()


func _rouse() -> void:
	var band: int = _resting
	_resting = -1
	_roused = false
	for i: int in _everyone():
		if _band[i] == band:
			_calm(i)
	host_woken.emit()


## Da ZonesWar: i più vicini al domatore di questa banda hanno lo scudo.
func on_band_shielded(band: int, many: int) -> void:
	var near: Array[Vector2] = []
	for i: int in _count:
		if _band[i] == band and _hp[i] > 0.0:
			near.append(Vector2(_pos[i].distance_squared_to(_tamer_pos), i))
	near.sort()
	for k: int in mini(many, near.size()):
		_shield[int(near[k].y)] = 1
		_shields += 1


func on_monster_positions_changed(positions: PackedVector2Array) -> void:
	_squad_at = positions


## Da ZonesEvents: uno dei ladri ha questo cimelio in bocca (null = non più).
func on_loot_carried(relic: RelicData) -> void:
	_has_loot = relic != null
	_loot_falls = 0
	_loot_times = 0
	_bearer = -1
	_bearer_at = _tamer_pos


# Chi ha il cimelio: caduto lui lo lancia a uno dei suoi, un po' più in là.
func _carry_loot() -> void:
	if not _has_loot:
		return
	var holds: bool = _bearer >= 0 and _bearer < _count and _hp[_bearer] > 0.0 and _band[_bearer] == _host
	if holds and _state[_bearer] != STATE_DOWNED:
		_bearer_at = _pos[_bearer]
		bearer_moved.emit(_bearer_at, _kind_draw_half[_type[_bearer]] * 2.0)
		return
	if holds:
		_loot_falls += 1  # è solo a terra, ma gli è caduto
	_bearer = -1
	var best_far: float = INF
	for i: int in _count:
		var far: float = _pos[i].distance_to(_bearer_at)
		# Non a chi gli sta accanto: cadrebbe con lo stesso colpo.
		if far < zones.loot_throw:
			far += 1000.0
		if _band[i] == _host and _host >= 0 and _hp[i] > 0.0 and _state[i] != STATE_DOWNED and far < best_far:
			best_far = far
			_bearer = i
	if _loot_falls > 0:
		var falls: int = _loot_falls
		_loot_falls = 0
		_loot_times += falls
		loot_passed.emit(_loot_times)


## Da ZonesWar: questa banda smette di correre e basta, e combatte di nuovo come le altre.
func on_band_settled(band: int) -> void:
	_fleeing.erase(band)
	_paces.erase(band)
	_at_war.erase(band)
	for i: int in _everyone():
		if _band[i] == band:
			_calm(i)


## Da ZonesWar: due bande si scontrano lungo la linea che passa da at (way: da una all'altra). Chi
## sta davanti vola via; ne cadono tanti per parte (falls), senza contare come battuti, e il loro
## posto lo prende uno di dietro.
func on_bands_clashed(bands: Vector2i, at: Vector2, way: Vector2, falls: Vector2i) -> void:
	for side: int in 2:
		var back: Vector2 = -way if side == 0 else way
		var front: PackedInt32Array = PackedInt32Array()
		var rear: PackedInt32Array = PackedInt32Array()
		for i: int in _count:
			if _band[i] == bands[side] and _hp[i] > 0.0 and _lift_left[i] <= 0.0:
				(front if (_pos[i] - at).dot(back) < CLASH_DEEP else rear).append(i)
		if front.is_empty():
			front = rear
		var fallen: int = 0
		for n: int in mini(falls[side], front.size()):
			var i: int = front[randi() % front.size()]
			if _hp[i] <= 0.0:
				continue
			if not rear.is_empty():
				var next: int = rear[randi() % rear.size()]
				var post: Vector2 = _post[next]
				_post[next] = _post[i]
				_post[i] = post
			_hp[i] = 0.0
			_dead_pending += 1
			_report_death(i)
			fallen += 1
		for n: int in mini(CLASH_TOSSED, front.size()):
			var i: int = front[randi() % front.size()]
			if _hp[i] > 0.0:
				_hurl(i, back + back.orthogonal() * randf_range(-0.6, 0.6), 0.7, AttackInfo.SOURCE_NONE)
		if fallen > 0:
			band_returned.emit(bands[side], fallen)


## Da collegare al segnale band_routed: i superstiti di from smettono di combattere e
## vanno al raduno più vicino che ha ancora posto; chi avanza sparisce.
func on_band_routed(from: int, bands: PackedInt32Array, gathers: PackedVector2Array, sizes: PackedInt32Array) -> void:
	var taken: PackedInt32Array = PackedInt32Array()
	taken.resize(bands.size())
	for k: int in bands.size():
		_centers[bands[k]] = gathers[k]
		_attacking[bands[k]] = false
		_fleeing[bands[k]] = false
	for i: int in _everyone():
		if _band[i] != from or _hp[i] <= 0.0:
			continue
		var best: int = -1
		for k: int in bands.size():
			if taken[k] < sizes[k] and (best < 0 or _pos[i].distance_squared_to(gathers[k]) < _pos[i].distance_squared_to(gathers[best])):
				best = k
		if best < 0:
			_band[i] = -1
			if i >= _count:
				continue  # è negli artigli del pipistrello: ci pensa lui
			_hp[i] = 0.0
			_dead_pending += 1
			continue
		_band[i] = bands[best]
		_post[i] = Vector2.from_angle(taken[best] * 2.4) * zones.crowd_spread(sizes[best]) * sqrt(float(taken[best]) / sizes[best])
		taken[best] += 1
		_scare(i)
	for k: int in bands.size():
		if taken[k] > 0:
			band_born.emit(bands[k], taken[k])


## Da collegare al segnale band_scattered: ognuno scappa lontano dal domatore.
func on_band_scattered(band: int) -> void:
	if not _fleeing.has(band):
		for i: int in _everyone():
			if _band[i] == band:
				_scare(i)
	_fleeing[band] = true


## Da ZonesWar: questa banda sta dietro al suo centro a questo passo, senza combattere (i ladri).
func on_band_hurried(band: int, speed: float) -> void:
	_paces[band] = speed
	_fleeing[band] = false
	for i: int in _everyone():
		if _band[i] == band:
			_scare(i)


## Luna rossa: chi è in piedi cresce allo stadio 2 della sua linea, con la stessa parte di vita.
## Chi arriva dopo nasce già così (ZonesWar).
func on_moon_changed(active: bool) -> void:
	if not active:
		return
	for i: int in _count:
		if _hp[i] <= 0.0 or _elite_id[i] >= 0 or _state[i] != STATE_NORMAL or _rise_left[i] > 0.0:
			continue
		var grown: int = _grown_kind(_type[i])
		if grown < 0:
			continue
		var before: EnemyData = enemy_types[_type[i]]
		var after: EnemyData = enemy_types[grown]
		_hp[i] *= after.max_hp / before.max_hp
		_radius[i] = after.radius
		_largest_radius = maxf(_largest_radius, after.radius)
		_speed[i] *= after.move_speed / before.move_speed
		_attack_damage[i] *= after.attack_damage / maxf(before.attack_damage, 0.001)
		_attack_interval[i] = after.attack_interval
		_attack_windup[i] = after.attack_windup
		_type[i] = grown
		_flash_left[i] = _flash_seconds
		_write_look(i)


# La specie di stadio 2 della stessa creatura (-1 = non c'è, o lo è già).
func _grown_kind(kind: int) -> int:
	if enemy_types[kind].stage >= 2:
		return -1
	for other: int in _stage_two_kinds:
		if enemy_types[other].monster == enemy_types[kind].monster:
			return other
	return -1


## Da collegare al segnale guardian_wanted di ZonesGuard: un élite nel mezzo della
## sua roccaforte. La vita massima è della specie: ogni guardiano ha la sua.
func on_guardian_wanted(index: int, kind: EnemyData, at: Vector2, life: float) -> void:
	var i: int = _elite_at(kind, at, life)
	if i >= 0:
		_guardians[_elite_id[i]] = index
		guardian_born.emit(_elite_id[i], index)


## Da ZonesGuard: ferito in guerra, gli resta al massimo questa parte della sua vita.
func on_guardian_worn(index: int, share: float) -> void:
	for i: int in _count:
		if _elite_id[i] >= 0 and _hp[i] > 0.0 and _guardians.get(_elite_id[i], -1) == index:
			_hp[i] = minf(_hp[i], _kind_max_hp[_type[i]] * share)
			return


# Un élite in questo punto, con la vita moltiplicata: il suo posto, o -1.
func _elite_at(kind: EnemyData, at: Vector2, life: float) -> int:
	var before: int = _count
	_spots = PackedVector2Array([at])
	on_elite_requested(kind)
	_spots = PackedVector2Array()
	if _count == before:
		return -1
	var i: int = _count - 1
	_kind_max_hp[_type[i]] = kind.max_hp * life
	_hp[i] = _kind_max_hp[_type[i]]
	return i


## Da ZonesErrands: l'élite che vaga compare con questa parte della sua vita; dove va il
## suo gruppo, e se combatte; in una zuffa la sua vita scende fin qui.
func on_roamer_wanted(errand: int, kind: EnemyData, at: Vector2, life: float, share: float) -> void:
	var i: int = _elite_at(kind, at, life)
	if i < 0:
		return
	_hp[i] *= share
	_roamers[_elite_id[i]] = errand
	_roam_at[errand] = at
	_roam_hunts[errand] = false
	roamer_born.emit(_elite_id[i], errand)


func on_roamer_moved(errand: int, center: Vector2, hunts: bool) -> void:
	_roam_at[errand] = center
	_roam_hunts[errand] = hunts


func on_roamer_worn(errand: int, share: float) -> void:
	for i: int in _count:
		if _elite_id[i] >= 0 and _roamers.get(_elite_id[i], -1) == errand and _hp[i] > 0.0:
			_hp[i] = minf(_hp[i], _kind_max_hp[_type[i]] * share)


# Tiene dietro al suo gruppo l'élite vagante i; se è lontano sparisce, senza contare come
# battuto: chi aspetta un élite (musica, vita dei mostri) sa che non c'è più.
func _guide_roamer(i: int, id: int) -> void:
	var errand: int = _roamers[id]
	_guided[i] = 0 if _roam_hunts[errand] else 1
	_guides[i] = _roam_at[errand]
	if _hp[i] <= 0.0 or _pos[i].distance_to(_tamer_pos) < zones.elite_leave:
		return
	var share: float = _hp[i] / _kind_max_hp[_type[i]]
	_hp[i] = 0.0
	_dead_pending += 1
	_roamers.erase(id)
	_removed_ids.append(id)
	_removed_positions.append(_pos[i])
	roamer_left.emit(errand, share)
	roamer_gone.emit(errand)


## Da ZonesErrands: la pietra si sveglia. Chi le sta attorno prende il suo segno, poi il
## colpo della tecnica: scatta la reazione vera dei due elementi.
func on_stone_woken(at: Vector2, radius: float, element: TypeData, attack: AttackInfo) -> void:
	var mark: int = _type_index.get(element, 0)
	for i: int in _count:
		if _hp[i] > 0.0 and _pos[i].distance_to(at) <= radius + _radius[i]:
			_set_mark(i, mark)
	on_area_damage_requested(TechniqueData.Shape.CIRCLE, at, at, radius, attack)


# Scappa: corre forte e non fa più male a nessuno.
func _scare(i: int) -> void:
	_speed[i] = _paces.get(_band[i], zones.flee_speed) * CATCH_UP
	_muddy[i] = 0
	_attack_damage[i] = 0.0


# Torna a combattere come prima.
func _calm(i: int) -> void:
	_speed[i] = enemy_types[_type[i]].move_speed
	_muddy[i] = 0
	_attack_damage[i] = enemy_types[_type[i]].attack_damage


## Quanti vivi ha una banda (per le prove).
func band_alive(band: int) -> int:
	var alive: int = 0
	for i: int in _count:
		if _band[i] == band and _hp[i] > 0.0:
			alive += 1
	return alive


func _random_spawn_offset() -> Vector2:
	if _spots.is_empty():
		return super()
	var spot: Vector2 = _spots[_spots.size() - 1]
	_spots.remove_at(_spots.size() - 1)
	return spot - _tamer_pos


# Chi arriva coi posti già scelti va lì, o nel punto libero più vicino: un tiro solo, se no se ne perderebbero.
func _birth_point(radius: float, floats: bool) -> Vector2:
	if map_shape == null or _spots.is_empty():
		return super(radius, floats)
	return map_shape.nearest_free(_tamer_pos + _random_spawn_offset(), floats)


func _m34_spawn(i: int) -> void:
	super(i)
	_band[i] = _spawning
	_toss[i] = Vector2.ZERO
	_guided[i] = 0
	_spared[i] = 0
	_muddy[i] = 0
	_counted[i] = 0
	_trod[i] = 0
	_woken[i] = 0
	_shield[i] = 0


func _m34_copy(i: int, from: int) -> void:
	super(i, from)
	_band[i] = _band[from]
	_post[i] = _post[from]
	_toss[i] = _toss[from]
	_guided[i] = _guided[from]
	_spared[i] = _spared[from]
	_guides[i] = _guides[from]
	_muddy[i] = _muddy[from]
	_counted[i] = _counted[from]
	_trod[i] = _trod[from]
	_woken[i] = _woken[from]
	_shield[i] = _shield[from]
	if from == _bearer:
		_bearer = i


func _count_kill(i: int) -> void:
	_count_host(i)
	if i == _bearer:
		_bearer_at = _pos[i]
		_loot_falls += 1
		_bearer = -1
	if _elite_id[i] >= 0 and _roamers.has(_elite_id[i]):
		var errand: int = _roamers[_elite_id[i]]
		_roamers.erase(_elite_id[i])
		roamer_gone.emit(errand)
	if _walker >= 0 and _elite_id[i] == _walker:
		_walker = -1
		walker_fell.emit(_elite_id[i])
	if _first_ones.has(_elite_id[i]):
		var track: int = _first_ones[_elite_id[i]].track
		_first_ones.erase(_elite_id[i])
		first_fell.emit(track, _elite_id[i], _pos[i])
	if _champion >= 0 and _elite_id[i] == _champion:
		_champion = -1
		champion_fell.emit()
	if _ghosts.has(_elite_id[i]):
		_ghosts_lie[_elite_id[i]] = true
		ghost_fell.emit(_ghosts[_elite_id[i]], _pos[i])
	if _by_moor and _elite_id[i] < 0:
		_moor_count += 1
	if _band[i] >= 0:
		_lost[_band[i]] = int(_lost.get(_band[i], 0)) + 1
	if _mark[i] != 0 and _has(RelicData.Kind.SEED) and _seeds.size() < MOST_SEEDS:
		_seeds.append(Vector3(_pos[i].x, _pos[i].y, _mark[i]))
	_bloom(i)
	super(i)


func _update_enemies(sim_delta: float) -> void:
	if _is_posed:
		_draw_posed()
		return
	_ride_time += sim_delta
	_guide_bands(sim_delta)
	_wade()
	_tread(sim_delta)
	super(sim_delta)
	_burst_again(sim_delta)
	_sow()
	_watch_colossus()
	if _roused and _resting >= 0:
		_rouse()
	_snore()
	_carry_loot()
	_tell_shields()
	_count_under_star()
	if not _lost.is_empty():
		var lost: Dictionary[int, int] = _lost
		_lost = {}
		for band: int in lost:
			band_lost.emit(band, lost[band])
	if _host_told != _host_count:
		_host_told = _host_count
		host_felled.emit(_host_fell)
		host_beaten.emit(_host_count)


# Le zeta di chi dorme, insieme a quelle della rana.
func _snore() -> void:
	if _resting < 0 and not _snoring:
		return
	var marks: Array[Array] = _frogs.sleepers()
	_snoring = _resting >= 0
	for i: int in _count if _snoring else 0:
		if _band[i] == _resting and _hp[i] > 0.0:
			marks.append([_pos[i], _kind_draw_half[_type[i]] * 2.0])
	sleepers_told.emit(marks)


# Spinto, per aria o a terra, lo scudo gli va in pezzi.
func _tell_shields() -> void:
	if _shields <= 0 and not _shields_shown:
		return
	var spots: PackedVector2Array = PackedVector2Array()
	var ways: PackedVector2Array = PackedVector2Array()
	for i: int in _count:
		if _shield[i] == 0:
			continue
		var way: Vector2 = _pos[i].direction_to(_tamer_pos)
		if _hp[i] <= 0.0 or _state[i] == STATE_DOWNED or _lift_left[i] > 0.0 or _knock[i] != Vector2.ZERO:
			_shield[i] = 0
			shield_broken.emit(_pos[i], way)
			continue
		spots.append(_pos[i])
		ways.append(way)
	_shields = spots.size()
	_shields_shown = _shields > 0
	shields_told.emit(spots, ways)


# Il colpo di adesso gli arriva da davanti, dove ha lo scudo. Uno che gli cade in testa no.
func _shielded(i: int) -> bool:
	if _shield[i] == 0 or not _struck_from.is_finite():
		return false
	var to: Vector2 = _struck_from - _pos[i]
	return to.length() > SHIELD_OVER and to.normalized().dot(_pos[i].direction_to(_tamer_pos)) > SHIELD_SIDE


# Da dove viene: un attacco base dal suo mostro, una mossa da dove parte la sua area.
func _comes_from(at: Vector2, attack: AttackInfo) -> Vector2:
	return _squad_at[attack.source] if attack.technique == null and attack.source >= 0 and attack.source < _squad_at.size() else at


# Chi va al suo posto e chi dal domatore; chi è rimasto troppo lontano sparisce.
func _guide_bands(sim_delta: float) -> void:
	_duel_time += sim_delta
	_panic_left -= sim_delta
	var notice: float = zones.notice_distance * zones.notice_distance
	var forget: float = zones.forget_distance * zones.forget_distance
	var scatter: float = zones.scatter_distance * zones.scatter_distance
	var returned: Dictionary[int, int] = {}
	for i: int in _count:
		if _toss[i] != Vector2.ZERO:
			if _lift_left[i] > 0.0:
				_pos[i] = _kept_inside(_pos[i] + _toss[i] * sim_delta, _radius[i])
			else:
				_toss[i] = Vector2.ZERO
		var band: int = _band[i]
		_spared[i] = 1 if _at_war.has(band) or (band >= 0 and (band == _resting or band == _ring)) or (_champion >= 0 and not _champion_fights and _elite_id[i] == _champion) or _is_quiet_ghost(_elite_id[i]) or (band < 0 and _dueling.has(_guardians.get(_elite_id[i], -1))) else 0
		if band < 0 and _panic_left > -INF:
			_flee_elite(i)
		elif band < 0 and _elite_id[i] >= 0 and _guardians.has(_elite_id[i]):
			# Il guardiano: se il domatore esce, torna in mezzo al suo luogo.
			var home: int = _guardians[_elite_id[i]]
			# Nella nebbia il suo esercito non attacca, lui sì.
			_guided[i] = 0 if _attacking.get(home, true) or (_fog and zones.strongholds[home].depth(_tamer_pos) <= zones.chase_beyond) else 1
			_guides[i] = zones.strongholds[home].center
			if _hunting.has(home):
				_guide_hunter(i, home)
			elif _dueling.has(home):
				_guide_duelist(i, home)
		elif band < 0 and _elite_id[i] >= 0 and _roamers.has(_elite_id[i]):
			_guide_roamer(i, _elite_id[i])
		elif band < 0 and _walker >= 0 and _elite_id[i] == _walker:
			_guide_walker(i)
		elif band < 0 and _champion >= 0 and _elite_id[i] == _champion:
			_guide_champion(i, sim_delta)
		elif band < 0 and _ghosts.has(_elite_id[i]):
			_guide_ghost(i)
		elif band < 0 and _ghosts_gone.has(_elite_id[i]):
			_guide_gone(i, sim_delta)
		elif band < 0 and _first_ones.has(_elite_id[i]):
			_guide_first(i, _first_ones[_elite_id[i]], sim_delta)
		if band < 0 or _hp[i] <= 0.0:
			continue
		if band == _host and _counted[i] == 0 and _state[i] == STATE_DOWNED:
			_count_host(i)
		var far: float = _pos[i].distance_squared_to(_tamer_pos)
		var scattered: bool = _fleeing.get(band, false)
		if far > (scatter if scattered else forget):
			# Vita a zero senza passare da _count_kill: esce dagli array e basta.
			_hp[i] = 0.0
			_dead_pending += 1
			returned[band] = int(returned.get(band, 0)) + 1
			continue
		if band == _ring:
			_guided[i] = 1
			_guides[i] = _centers[band] + _post[i]
			_facing_right[i] = 1 if (_centers[band] - _pos[i]).dot(_facing_side) > 0.0 else 0
			continue
		if band == _resting:
			_guided[i] = 1
			_guides[i] = _centers[band] + _post[i]
			continue
		if _fleeing.has(band):
			_guided[i] = 1
			_guides[i] = _pos[i] + (_pos[i] - _tamer_pos).normalized() * AWAY if scattered else _centers[band] + _post[i]
			continue
		if _hushed and band == ZonesGiant.BAND:
			_guided[i] = 1
			_guides[i] = _centers[band] + _post[i]
			var to_him: bool = (_tamer_pos - _pos[i]).dot(_facing_side) > 0.0
			_facing_right[i] = 1 if to_him == _stares else 0
			continue
		_guided[i] = 0 if _attacking[band] or (far < notice if not _fog else _sees(i, far)) else 1
		_guides[i] = _centers[band] + _post[i]
	for band: int in returned:
		band_returned.emit(band, returned[band])


## Da ZonesEvents: finché dura, ognuno vede il domatore solo da vicino.
func on_fog_changed(active: bool) -> void:
	_fog = active
	_woken.fill(0)


# Nella nebbia: chi l'ha visto lo insegue finché non lo perde; chi è colpito non lo perde.
func _sees(i: int, far: float) -> bool:
	if _flash_left[i] > 0.0:
		_woken[i] = 2
	elif _woken[i] == 0 and far < zones.fog_sight * zones.fog_sight:
		_woken[i] = 1
	elif _woken[i] == 1 and far > zones.fog_lose * zones.fog_lose:
		_woken[i] = 0
	return _woken[i] > 0


# --- Gli ostacoli rotti -------------------------------------------------------------------

## Da ZonesObstacles: l'arena della roccaforte index è cambiata. I suoi nemici normali perdono
## subito quella parte di vita, e chi deve ancora arrivare nasce senza.
func on_ground_changed(index: int, ground: ZonesGroundData, life_lost: float) -> void:
	_grounds[index] = ground
	_weaker[index] = 1.0 - life_lost
	_tread_left = 0.0
	for i: int in _count:
		if _band[i] == index and _hp[i] > 0.0:
			_hp[i] *= 1.0 - life_lost
			_flash_left[i] = _flash_seconds


## Da ZonesObstacles: la scossa corre sull'arena e ferma per un attimo chi la incontra.
func on_shock_moved(index: int, from: float, to: float) -> void:
	var ground: ZonesGroundData = _grounds.get(index)
	if ground == null or to <= from:
		return
	var place: StrongholdData = zones.strongholds[index]
	var at: Vector2 = place.obstacle_at()
	_set_hitter(AttackInfo.SOURCE_SQUAD, null)
	_hit_cause = KILL_OVER_TIME
	for i: int in _count:
		if _band[i] != index or _hp[i] <= 0.0 or _elite_id[i] >= 0:
			continue
		var far: float = _pos[i].distance_to(at)
		if far < from or far >= to or place.depth(_pos[i]) > 0.0:
			continue
		_apply_statuses(i, 0.0, 0.0, ground.shock_stun)
		_hp[i] -= ground.shock_damage
		_flash_left[i] = _flash_seconds
		if _hp[i] <= 0.0:
			_count_kill(i)
	_hit_cause = KILL_HIT
	_set_hitter(AttackInfo.SOURCE_NONE, null)


## Da ZonesObstacles: da che parte guarda l'occhio.
func on_gaze_moved(index: int, angle: float) -> void:
	_gazes[index] = angle


## La roccaforte è libera: la terra torna sana.
func on_ground_healed(index: int) -> void:
	_grounds.erase(index)
	_gazes.erase(index)
	_weaker.erase(index)


# Il terreno nuovo tocca solo i nemici di quella roccaforte che ci stanno sopra, mai gli
# élite. Chi cade qui conta come battuto dalla squadra. Il rallentamento non conta per gli
# obiettivi dei mostri: non è merito loro.
func _tread(sim_delta: float) -> void:
	if _grounds.is_empty():
		return
	_tread_left -= sim_delta
	if _tread_left > 0.0:
		return
	var step: float = zones.ground_every
	_tread_left += step
	var slowed: int = _slowed_now
	_set_hitter(AttackInfo.SOURCE_SQUAD, null)
	_hit_cause = KILL_OVER_TIME
	for i: int in _count:
		var ground: ZonesGroundData = _grounds.get(_band[i]) if _band[i] >= 0 else null
		if ground == null or _hp[i] <= 0.0 or _elite_id[i] >= 0 or zones.strongholds[_band[i]].depth(_pos[i]) > 0.0:
			continue
		if _trod[i] == 0:
			_trod[i] = 1
			if ground.burn_seconds > 0.0:
				_apply_burn(i, ground.burn_damage, ground.burn_seconds, false)
			if ground.unbalance_seconds > 0.0:
				_unbalance_left[i] = maxf(_unbalance_left[i], ground.unbalance_seconds) if _status[i] & STATUS_UNBALANCED != 0 else ground.unbalance_seconds
				_status[i] |= STATUS_UNBALANCED
				_write_look(i)
		if ground.gaze_width > 0.0 and (not _gazes.has(_band[i]) or absf(angle_difference(zones.strongholds[_band[i]].obstacle_at().angle_to_point(_pos[i]), _gazes[_band[i]])) > ground.gaze_width):
			continue
		if ground.slow > 0.0:
			_apply_statuses(i, ground.slow, ground.lasts, 0.0)
		if ground.weaken > 0.0:
			if _status[i] & STATUS_WEAKENED != 0:
				_weaken_factor[i] = minf(_weaken_factor[i], 1.0 - ground.weaken)
				_weaken_left[i] = maxf(_weaken_left[i], ground.lasts)
			else:
				_weaken_factor[i] = 1.0 - ground.weaken
				_weaken_left[i] = ground.lasts
				_status[i] |= STATUS_WEAKENED
				_write_look(i)
		if ground.sting > 0.0 and _freeze_left[i] <= 0.0 and (not ground.stings_runners_only or _vel[i].length_squared() > 0.25):
			_hp[i] -= ground.sting * step
			if _hp[i] <= 0.0:
				_count_kill(i)
	_hit_cause = KILL_HIT
	_set_hitter(AttackInfo.SOURCE_NONE, null)
	_slowed_now = slowed


# --- Il quarto che cambia ------------------------------------------------------------------

func _in_quarter(kind: ZonesQuarterData.Kind, at: Vector2) -> bool:
	return zones.quarter != null and zones.quarter.kind == kind and zones.quarter.has(at)


# In fiore: ogni tanti che cadono, un fiore dove è caduto l'ultimo.
func _bloom(i: int) -> void:
	if not _in_quarter(ZonesQuarterData.Kind.BLOOM, _pos[i]):
		return
	_petals += 1
	if _petals >= zones.bloom_every:
		_petals = 0
		flower_wanted.emit(_pos[i], zones.bloom_focus, zones.bloom_seconds, zones.bloom_petals, Color.WHITE)


## Da collegare al segnale flames_burnt di ZonesQuarter: chi sta fra le fiamme si scotta. Chi cade
## qui conta come battuto dalla squadra; quelli delle passive del fuoco no.
func on_flames_burnt(fire: ZonesFire) -> void:
	_set_hitter(AttackInfo.SOURCE_SQUAD, null)
	_hit_cause = KILL_OVER_TIME
	for i: int in _count:
		if _hp[i] <= 0.0 or not fire.burns(_pos[i]):
			continue
		_hp[i] -= zones.fire_elite if _elite_id[i] >= 0 else zones.fire_enemy
		if _hp[i] <= 0.0:
			_count_kill(i)
	_hit_cause = KILL_HIT
	_set_hitter(AttackInfo.SOURCE_NONE, null)


func _apply_damage(i: int, damage: float, attack_bit: int, can_knock_down: bool, downed_multiplier: float, staggers: bool) -> bool:
	if _helped >= 0 and _band[i] == _helped:
		return false
	if _ring >= 0 and _band[i] == _ring:
		return false
	if _champion >= 0 and _elite_id[i] == _champion and not _champion_fights:
		return false
	if _is_quiet_ghost(_elite_id[i]):
		return false
	if _resting >= 0 and _band[i] == _resting:
		# La prima mossa li prende nel sonno.
		_roused = true
		if _hit_technique != null:
			damage *= zones.rally_surprise
	if _shields > 0 and _shielded(i):
		damage *= zones.shield_keeps
	if _striking != null and _striking.element_state == TypeData.ElementState.CHARGED and _in_quarter(ZonesQuarterData.Kind.FLOOD, _pos[i]):
		_soaked.append(i)
	return super(i, damage, attack_bit, can_knock_down, downed_multiplier, staggers)


# Allagato: un colpo di Fulmine corre nell'acqua da chi ha preso ai vicini, più debole; non fa
# reagire e non lascia segni. Un attacco base salta meno di una mossa.
func _spread_shock(attack: AttackInfo) -> void:
	if _soaked.is_empty() or _striking != null:
		return
	var from: PackedInt32Array = _soaked
	_soaked = PackedInt32Array()
	if attack.damage <= 0.0:
		return
	var touched: Dictionary = {}
	for i: int in from:
		touched[i] = true
	var links: PackedVector2Array = PackedVector2Array()
	var downed: int = 0
	_set_hitter(attack.source, attack.technique)
	var last: int = from[from.size() - 1]
	for n: int in (zones.flood_jumps if attack.technique != null else zones.flood_base_jumps):
		var next: int = _next_in_chain(_pos[last], touched, zones.flood_reach * zones.flood_reach, false)
		if next < 0 or not zones.quarter.has(_pos[next]):
			break
		touched[next] = true
		links.append(_pos[last])
		links.append(_pos[next])
		if _apply_damage(next, attack.damage * zones.flood_share, _type_bit.get(attack.attack_type, 0), attack.can_knock_down, 1.0, false):
			downed += 1
		last = next
	if not links.is_empty():
		chain_struck.emit(links, attack.attack_type)
	if downed > 0:
		_report_knockdowns(downed)
		enemies_knocked_down_by.emit(downed, attack.source)
	_set_hitter(AttackInfo.SOURCE_NONE, null)


# --- Gli eventi ---------------------------------------------------------------------------

## Da ZonesWar: il gruppo da contare è tutto di questa linea (il Raduno); null = no.
func on_host_line_set(line: MonsterData) -> void:
	_host_line = line


## Da ZonesWar: il gruppo da contare (-1 = nessuno).
func on_host_set(band: int) -> void:
	_host = band
	_host_count = 0
	_host_told = 0


func _count_host(i: int) -> void:
	if _host >= 0 and _band[i] == _host and _counted[i] == 0:
		_counted[i] = 1
		_host_count += 1
		_host_fell = _pos[i]


## Da ZonesWar: nella grande carica restano in campo solo i suoi (e gli élite).
func on_field_cleared(but: int) -> void:
	var returned: Dictionary[int, int] = {}
	for i: int in _count:
		if _band[i] >= 0 and _band[i] != but and _hp[i] > 0.0:
			_hp[i] = 0.0
			_dead_pending += 1
			returned[_band[i]] = int(returned.get(_band[i], 0)) + 1
	for band: int in returned:
		band_returned.emit(band, returned[band])


## Dall'ingresso del boss (ZonesEntrance): la sua orda sta zitta e ferma attorno a center, a cerchi, con
## hole unità vuote in mezzo e un corridoio largo lane verso way (0 = nessuno). hole a zero = resta com'è.
## stares: guardano tutti il domatore; se no dall'altra parte.
func on_hushed(center: Vector2, hole: float, way: Vector2, lane: float, stares: bool) -> void:
	_stares = stares
	if not _hushed:
		_hushed = true
		on_field_cleared(ZonesGiant.BAND)
	_dye(&"icons_off", 1.0)
	if hole <= 0.0:
		return
	var crowd: PackedInt32Array = _lair_crowd()
	var ring: PackedVector2Array = _ringed(crowd.size(), hole, way, lane)
	for k: int in crowd.size():
		var i: int = crowd[k]
		_pos[i] = _kept_free(center + ring[k], _radius[i], _floats(i))
		_post[i] = _pos[i] - _centers[ZonesGiant.BAND]
		_lift_left[i] = 0.0


# Chi c'è nella tana.
func _lair_crowd() -> PackedInt32Array:
	var crowd: PackedInt32Array = PackedInt32Array()
	for i: int in _count:
		if _band[i] == ZonesGiant.BAND and _hp[i] > 0.0:
			crowd.append(i)
	return crowd


# I posti a cerchi per tanti nemici, contati dal centro della tana.
func _ringed(many_in_all: int, hole: float, way: Vector2, lane: float) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = 5
	var last: float = maxf(zones.lair_radius - HUSH_WALL, hole + HUSH_ROW)
	var rows: int = maxi(roundi((last - hole) / HUSH_ROW), 1) + 1
	var length: float = 0.0
	for row: int in rows:
		length += hole + (last - hole) * row / (rows - 1)
	for row: int in rows:
		var radius: float = hole + (last - hole) * row / (rows - 1)
		var many: int = many_in_all - out.size() if row == rows - 1 else roundi(many_in_all * radius / length)
		for k: int in mini(many, many_in_all - out.size()):
			var at: Vector2 = Vector2.from_angle(TAU * (k + dice.randf_range(-0.3, 0.3)) / many) * (radius + dice.randf_range(-0.7, 0.7))
			var side: float = at.dot(way.orthogonal())
			if lane > 0.0 and at.dot(way) > 0.0 and absf(side) < lane:
				at += way.orthogonal() * (signf(side) if side != 0.0 else 1.0) * lane * 1.6
			out.append(at)
	return out


# Dove si vede chi è nella tana mentre si guarda dalla soglia (vuoto = non si sta guardando).
var _shown_at: Dictionary[int, Vector2] = {}
var _is_posed: bool = false
# Da quanto, a tempo vero: respirano anche a gioco fermo.
var _posed_for: float = 0.0


## Da ZonesThreshold, a gioco fermo: chi è nella tana si vede a cerchi attorno a center, girato dall'altra
## parte; gli altri nemici non si vedono. È solo il disegno: dove sta davvero ognuno non cambia.
func on_crowd_posed(center: Vector2, hole: float, way: Vector2, lane: float) -> void:
	_is_posed = true
	_posed_for = 0.0
	_shown_at.clear()
	_dye(&"icons_off", 1.0)
	var crowd: PackedInt32Array = _lair_crowd()
	var ring: PackedVector2Array = _ringed(crowd.size(), hole, way, lane)
	for k: int in crowd.size():
		if _state[crowd[k]] != STATE_DOWNED and _rise_left[crowd[k]] <= 0.0:
			_shown_at[crowd[k]] = _kept_free(center + ring[k], _radius[crowd[k]], _floats(crowd[k]))


func on_crowd_unposed() -> void:
	_is_posed = false
	_shown_at.clear()
	_dye(&"icons_off", 0.0)
	_refresh_view()


func _draw_posed() -> void:
	_posed_for += get_process_delta_time()
	_material.set_shader_parameter(&"anim_time", _anim_time + _posed_for)
	for i: int in _count:
		if not _shown_at.has(i):
			_hide_drawing(i)
			continue
		var at: Vector2 = _shown_at[i]
		var half: float = _kind_draw_half[_type[i]] * _grown(i)
		var b: int = i * STRIDE
		_buffer[b + 3] = at.x + _quad_basis.y.x * half
		_buffer[b + 11] = at.y + _quad_basis.y.z * half
		if _kind_is_sprite[_type[i]] == 1:
			var looks_right: bool = (_tamer_pos - at).dot(_facing_side) <= 0.0
			_buffer[b + 16] = float(looks_right != (_kind_faces_right[_type[i]] == 1))
			_buffer[b + 18] = 0.0
	if _count > 0:
		_multimesh.buffer = _buffer


## Lui è caduto (ZonesEntrance): l'onda li scaglia via tutti da center, e non tornano.
func on_swept(center: Vector2) -> void:
	for i: int in _count:
		if _hp[i] > 0.0 and _elite_id[i] < 0:
			_hurl(i, _pos[i] - center, SWEPT_LIFT, AttackInfo.SOURCE_NONE)


## Non c'è più nessuno, senza che si veda sparire: la scena ha cambiato inquadratura.
func on_swept_away() -> void:
	for i: int in _count:
		if _hp[i] <= 0.0:
			continue
		_hp[i] = 0.0
		_dead_pending += 1
		if _elite_id[i] >= 0:
			_removed_ids.append(_elite_id[i])
			_removed_positions.append(_pos[i])
		elif _band[i] >= 0:
			band_returned.emit(_band[i], 1)


## La scena è finita (o l'ordine è dato): tornano nemici come gli altri.
func on_unhushed() -> void:
	_hushed = false
	_dye(&"icons_off", 0.0)


## Da ZonesGiant: il tempo è scaduto e sta per sbucare lui. Scappano tutti, anche gli élite; chi è
## già a terra resta, per il patto. L'orda del gigante arriva dopo.
func on_giant_surfaced(_center: Vector2) -> void:
	for band: int in _centers.keys():
		if band != ZonesGiant.BAND:
			on_band_scattered(band)
	_panic_left = PANIC_SECONDS
	for i: int in _count:
		if _elite_id[i] >= 0:
			_scare(i)
		elif _band[i] == ZonesGiant.BAND or _band[i] < 0:
			# La sua orda lasciata nella tana, o chi non è di nessuno.
			_hp[i] = 0.0
			_dead_pending += 1
			if _band[i] >= 0:
				band_returned.emit(_band[i], 1)


# Un élite che scappa: corre via, e quando è lontano o il tempo è passato non c'è più.
func _flee_elite(i: int) -> void:
	if _hp[i] <= 0.0 or _state[i] == STATE_DOWNED or _elite_id[i] < 0:
		return
	_guided[i] = 1
	_guides[i] = _pos[i] + (_pos[i] - _tamer_pos).normalized() * AWAY
	_elite_holds[_elite_id[i]] = HEAVY_SECONDS
	if _panic_left > 0.0 and _pos[i].distance_to(_tamer_pos) < zones.elite_leave:
		return
	_hp[i] = 0.0
	_dead_pending += 1
	_removed_ids.append(_elite_id[i])
	_removed_positions.append(_pos[i])
	_roamers.erase(_elite_id[i])
	_hunting.erase(_guardians.get(_elite_id[i], -1))
	_dueling.erase(_guardians.get(_elite_id[i], -1))
	if _walker == _elite_id[i]:
		_walker = -1
	_first_ones.erase(_elite_id[i])
	if _champion == _elite_id[i]:
		_champion = -1
	_ghosts.erase(_elite_id[i])
	_ghosts_wait.erase(_elite_id[i])
	_ghosts_gone.erase(_elite_id[i])


## La grande carica: i suoi cadono al primo travolgimento e fanno meno male.
func on_charge_changed(active: bool) -> void:
	_charging = active
	if active:
		for i: int in _count:
			if _band[i] == _host:
				_attack_damage[i] = enemy_types[_type[i]].attack_damage * zones.charge_hurt


## Il raduno è vinto: uno di quelli a terra, il più vicino, resta lì ad aspettare il patto.
func on_captive_wanted(kind: EnemyData) -> void:
	var best: int = -1
	for i: int in _count:
		if _band[i] != _host or _hp[i] <= 0.0:
			continue
		var better: bool = best < 0 or (_state[i] == STATE_DOWNED and _state[best] != STATE_DOWNED)
		if better or ((_state[i] == STATE_DOWNED) == (_state[best] == STATE_DOWNED) and _pos[i].distance_squared_to(_tamer_pos) < _pos[best].distance_squared_to(_tamer_pos)):
			best = i
	var at: Vector2 = _tamer_pos
	if best >= 0:
		at = _pos[best]
		_hp[best] = 0.0
		_dead_pending += 1
		band_returned.emit(_band[best], 1)
	var one: int = _elite_at(_captives[kind], at, 1.0)
	if one < 0:
		return
	_grown_captive(_elite_id[one], 1)
	_set_hitter(AttackInfo.SOURCE_SQUAD, null)
	_apply_damage(one, _hp[one] * 4.0, 0, false, 1.0, false)
	_set_hitter(AttackInfo.SOURCE_NONE, null)


## Da ZonesFirst: una delle creature è abbastanza vicina da vederla, con questa parte della sua vita.
func on_first_wanted(track: int, kind: EnemyData, at: Vector2, share: float) -> void:
	var i: int = _elite_at(_firsts[kind], at, 1.0)
	if i < 0:
		first_left.emit(track, at, share)  # orda piena: si riprova
		return
	_hp[i] *= share
	_kind_defeated_seconds[_type[i]] = solo.creature_waits
	var one: FirstOne = FirstOne.new()
	one.track = track
	one.home = at
	_first_ones[_elite_id[i]] = one


## Da ZonesFirst: non è la scelta, o è troppo tardi per prenderla: scappa.
func on_first_dismissed(track: int) -> void:
	for i: int in _count:
		if _first_ones.has(_elite_id[i]) and _first_ones[_elite_id[i]].track == track:
			_scare(i)
			_first_ones[_elite_id[i]].flees = solo.creature_leaves
			return


## Il patto con lei non si fa: resta a terra ancora questi secondi, poi se ne va.
func on_first_declined(elite_id: int, seconds: float) -> void:
	for i: int in _count:
		if _elite_id[i] == elite_id:
			_kind_defeated_seconds[_type[i]] = seconds
			if _defeat_left[i] > 0.0:
				_defeat_left[i] = minf(_defeat_left[i], maxf(seconds, 0.001))
				if seconds <= 0.0:
					# Subito: non sta ad aspettare di essere tornata piccola.
					_return[i] = Return.NONE
					_return_spots.erase(elite_id)
			return


# Se ne sta al suo posto finché non vede il domatore o non viene colpita; se resta lontana esce
# dagli array, e la ricorda ZonesFirst.
func _guide_first(i: int, one: FirstOne, sim_delta: float) -> void:
	if _hp[i] <= 0.0:
		return
	var far: float = _pos[i].distance_to(_tamer_pos)
	var share: float = _hp[i] / _kind_max_hp[_type[i]]
	var gone: bool = far > zones.elite_leave
	if one.flees > -INF:
		one.flees -= sim_delta
		_guided[i] = 1
		_guides[i] = _pos[i] + (_pos[i] - _tamer_pos).normalized() * AWAY
		_elite_holds[_elite_id[i]] = HEAVY_SECONDS
		gone = gone or one.flees <= 0.0
	else:
		one.awake = one.awake or far < solo.creature_near or _flash_left[i] > 0.0
		if not one.near and far < solo.creature_near:
			one.near = true
			first_reached.emit()
		_guided[i] = 0 if one.awake else 1
		_guides[i] = one.home
		first_moved.emit(one.track, _pos[i], one.awake)
	if not gone:
		return
	_hp[i] = 0.0
	_dead_pending += 1
	_removed_ids.append(_elite_id[i])
	_removed_positions.append(_pos[i])
	_first_ones.erase(_elite_id[i])
	if one.flees == -INF:
		first_left.emit(one.track, _pos[i], share)


## Da ZonesEvents: la creatura rara è abbastanza vicina da vederla, con questa parte della sua vita.
func on_rare_wanted(kind: EnemyData, at: Vector2, goal: Vector2, share: float) -> void:
	if _walker >= 0:
		return
	var i: int = _elite_at(_rares[kind], at, zones.rare_life)
	if i < 0:
		return
	_hp[i] *= share
	_send_walker(i, goal, zones.rare_speed, false)


# Chi, col patto, arriva già cresciuto: battuto, non scende sotto quello stadio (da 0).
func _grown_captive(id: int, stage: int) -> void:
	_return_stage[id] = stage
	captive_born.emit(id, stage)


## Da ZonesEvents: il Colosso è abbastanza vicino da vederlo. Finché marcia pesta e basta.
func on_colossus_wanted(kind: EnemyData, at: Vector2, goal: Vector2, share: float) -> void:
	if _walker >= 0:
		return
	var stomps: Array[TechniqueData] = [zones.colossus_stomp]
	_colossi[kind].elite_techniques = stomps
	var i: int = _elite_at(_colossi[kind], at, zones.colossus_life)
	if i < 0:
		return
	_hp[i] *= share
	_send_walker(i, goal, zones.colossus_speed, true)
	_grown_captive(_elite_id[i], 2)


## Da ZonesGuard: il Colosso chiuso nella roccaforte index esce, con la vita che gli restava. Qui
## combatte come un guardiano: oltre a pestare usa le mosse della sua linea.
func on_lord_wanted(index: int, kind: EnemyData, at: Vector2, share: float) -> void:
	var moves: Array[TechniqueData] = kind.elite_techniques.duplicate()
	moves.append(zones.colossus_stomp)
	_colossi[kind].elite_techniques = moves
	on_guardian_wanted(index, _colossi[kind], at, zones.colossus_life)
	for i: int in _count:
		if _elite_id[i] >= 0 and _hp[i] > 0.0 and _guardians.get(_elite_id[i], -1) == index:
			_hp[i] *= share
			_colossus = _elite_id[i]
			_grown_captive(_colossus, 2)


# Da vicino la camera si allontana, finché è in piedi.
func _watch_colossus() -> void:
	var i: int = _elite_index(_colossus) if _colossus >= 0 else -1
	var near: bool = i >= 0 and _hp[i] > 0.0 and _pos[i].distance_to(_tamer_pos) < zones.colossus_near
	if near != _wide:
		_wide = near
		camera_widened.emit(zones.colossus_camera if near else 1.0)


## Il pestone del Colosso non guarda chi ha sotto: schiaccia anche i nemici comuni. È l'unico élite che
## lo fa.
func on_elite_attack_landed(attack: int, elite: int, technique: TechniqueData, shape: TechniqueData.Shape, a: PackedVector2Array, b: PackedVector2Array, size: float, color: Color, hit_tamer: bool) -> void:
	super(attack, elite, technique, shape, a, b, size, color, hit_tamer)
	if elite != _colossus or technique != zones.colossus_stomp:
		return
	var count: int = 0
	_set_hitter(AttackInfo.SOURCE_SQUAD, null)
	for i: int in _count:
		if _hp[i] <= 0.0 or _elite_id[i] >= 0 or _lift_left[i] > 0.0 or not EliteAttacks.inside(shape, a, b, size, _pos[i]):
			continue
		count += 1
		_apply_damage(i, zones.colossus_crush, 0, false, 1.0, false)
		if _hp[i] > 0.0:
			_hurl(i, a[0].direction_to(_pos[i]), zones.colossus_crush_lift, AttackInfo.SOURCE_SQUAD)
	_set_hitter(AttackInfo.SOURCE_NONE, null)
	if count > 0:
		crushed.emit(count)


func _send_walker(i: int, goal: Vector2, speed: float, heavy: bool) -> void:
	_walker_heavy = heavy
	_walker = _elite_id[i]
	_walker_goal = goal
	_walker_speed = speed
	if heavy:
		_colossus = _walker


## È arrivato in fondo alla strada, o l'evento è finito.
func on_walker_dismissed() -> void:
	for i: int in _count:
		if _walker >= 0 and _elite_id[i] == _walker:
			_drop_walker(i)
			return


# Va dritto per la sua strada; se resta lontano dal domatore esce dagli array, e lo porta avanti
# ZonesEvents.
func _guide_walker(i: int) -> void:
	if _hp[i] <= 0.0:
		return
	_guided[i] = 1
	_guides[i] = _walker_goal
	_speed[i] = _walker_speed
	if _walker_heavy:
		# Si scansano gli altri (vedi _landed_elites).
		_elite_holds[_walker] = HEAVY_SECONDS
	walker_moved.emit(_pos[i], _hp[i] / _kind_max_hp[_type[i]])
	if _walker >= 0 and _pos[i].distance_to(_tamer_pos) > zones.elite_leave:
		_drop_walker(i)
		walker_left.emit()


func _drop_walker(i: int) -> void:
	_hp[i] = 0.0
	_dead_pending += 1
	_removed_ids.append(_walker)
	_removed_positions.append(_pos[i])
	_walker = -1


# --- La sfida e la stella --------------------------------------------------------------------

## Da ZonesChallenge: lo sfidante aspetta in mezzo al cerchio. Attacca più spesso di un élite e fa meno male.
func on_champion_wanted(kind: EnemyData, at: Vector2, life: float, share: float) -> void:
	if _champion >= 0:
		return
	var one: EnemyData = _captives[kind]
	one.elite_attack_interval = zones.dare_every
	one.move_speed = zones.dare_speed
	one.elite_attack_damage = kind.elite_attack_damage * zones.dare_harm
	var i: int = _elite_at(one, at, 1.0)
	if i < 0:
		champion_left.emit()  # orda piena: si riprova
		return
	_champion = _elite_id[i]
	_champion_goal = at
	_champion_fights = false
	_champion_flees = -INF
	elite_quieted.emit(_champion, true)
	on_champion_measured(life)
	_hp[i] *= share


func on_champion_measured(life: float) -> void:
	var i: int = _elite_index(_champion) if _champion >= 0 else -1
	if i >= 0:
		_kind_max_hp[_type[i]] = life
		_hp[i] = life


func on_champion_led(goal: Vector2, fights: bool) -> void:
	_champion_goal = goal
	if fights != _champion_fights and _champion >= 0:
		elite_quieted.emit(_champion, not fights)
	_champion_fights = fights


## La sfida è finita e lui è ancora in piedi: corre via.
func on_champion_dismissed() -> void:
	var i: int = _elite_index(_champion) if _champion >= 0 else -1
	if i >= 0 and _hp[i] > 0.0:
		_scare(i)
		elite_quieted.emit(_champion, true)
		_champion_fights = false
		_champion_flees = CHAMPION_LEAVES


# Sta addosso a chi ha sfidato. Lontano dal domatore, o scappato abbastanza, non c'è più.
func _guide_champion(i: int, sim_delta: float) -> void:
	if _hp[i] <= 0.0:
		return
	_guided[i] = 1
	_guides[i] = _champion_goal
	var flees: bool = _champion_flees > -INF
	if flees:
		_champion_flees -= sim_delta
		_guides[i] = _pos[i] + (_pos[i] - _tamer_pos).normalized() * AWAY
		_elite_holds[_champion] = HEAVY_SECONDS
	else:
		champion_moved.emit(_pos[i], _hp[i] / _kind_max_hp[_type[i]])
	if _pos[i].distance_to(_tamer_pos) < zones.elite_leave and not (flees and _champion_flees <= 0.0):
		return
	_hp[i] = 0.0
	_dead_pending += 1
	_removed_ids.append(_champion)
	_removed_positions.append(_pos[i])
	_champion = -1
	if not flees:
		champion_left.emit()


# --- La notte scorsa ----------------------------------------------------------------------------

## Da ZonesHaunt: il mostro numero n sta qui, con tanta vita e questa parte ancora da togliere. Finché non si
## comincia sta fermo, e non lo si può colpire.
func on_ghost_wanted(n: int, at: Vector2, life: float, share: float) -> void:
	if n >= _ghost_kinds.size():
		return
	var i: int = _elite_at(_ghost_kinds[n], at, life)
	if i < 0:
		ghost_left.emit(n)  # orda piena: si riprova
		return
	_hp[i] *= share
	_ghosts[_elite_id[i]] = n
	elite_quieted.emit(_elite_id[i], not _ghosts_fight)
	ghost_born.emit(n, _elite_id[i])


func on_ghosts_led(posts: PackedVector2Array, fights: bool) -> void:
	_ghost_posts = posts
	if fights != _ghosts_fight:
		_ghosts_fight = fights
		for id: int in _ghosts:
			elite_quieted.emit(id, not fights)


## Sono a terra tutti: questi (i numeri degli élite) tornano piccoli e aspettano il patto, gli altri spariscono.
## Vuoto = è finita: chi è in piedi corre via, chi è a terra non c'è più.
func on_ghosts_released(keep: PackedInt32Array) -> void:
	for i: int in _count:
		var id: int = _elite_id[i]
		if not (_ghosts.has(id) or _ghosts_wait.has(id)):
			continue
		_ghosts.erase(id)
		_ghosts_wait.erase(id)
		if keep.has(id):
			_ghosts_wait[id] = true
		elif _hp[i] > 0.0:
			_scare(i)
			elite_quieted.emit(id, true)
			_ghosts_gone[id] = CHAMPION_LEAVES
		elif _defeat_left[i] > 0.0 and _purifying[i] == 0:
			_defeat_left[i] = 0.001
			if _return[i] != Return.DONE:
				# Non sta ad aspettare di essere tornato piccolo.
				_return[i] = Return.NONE
				_return_spots.erase(id)
	_ghosts_lie.clear()


func _stays_down(i: int) -> bool:
	return _ghosts_lie.has(_elite_id[i])


func _end_defeat(i: int) -> void:
	super(i)
	_ghosts.erase(_elite_id[i])
	_ghosts_wait.erase(_elite_id[i])


# Aspetta che si cominci, o se ne sta andando: non si mira e non si ferisce.
func _is_quiet_ghost(id: int) -> bool:
	return (not _ghosts_fight and _ghosts.has(id)) or _ghosts_gone.has(id)


# Fermo al suo posto finché non si comincia; poi fa quello che fa ogni élite. Lontano dal domatore non c'è più.
func _guide_ghost(i: int) -> void:
	if _hp[i] <= 0.0:
		return
	var n: int = _ghosts[_elite_id[i]]
	_guided[i] = 0 if _ghosts_fight else 1
	if not _ghosts_fight and n < _ghost_posts.size():
		_guides[i] = _ghost_posts[n]
		_facing_right[i] = 1 if (_tamer_pos - _pos[i]).dot(_facing_side) > 0.0 else 0
	ghost_moved.emit(n, _pos[i], _hp[i] / _kind_max_hp[_type[i]])
	if _pos[i].distance_to(_tamer_pos) >= zones.elite_leave:
		_ghosts.erase(_elite_id[i])
		_vanish(i)
		ghost_left.emit(n)


# Corre via dal domatore, per pochi secondi.
func _guide_gone(i: int, sim_delta: float) -> void:
	if _hp[i] <= 0.0:
		return
	var id: int = _elite_id[i]
	_guided[i] = 1
	_guides[i] = _pos[i] + (_pos[i] - _tamer_pos).normalized() * AWAY
	_elite_holds[id] = HEAVY_SECONDS
	_ghosts_gone[id] -= sim_delta
	if _ghosts_gone[id] <= 0.0 or _pos[i].distance_to(_tamer_pos) >= zones.elite_leave:
		_ghosts_gone.erase(id)
		_vanish(i)


# Un élite che non c'è più, senza cadere.
func _vanish(i: int) -> void:
	_hp[i] = 0.0
	_dead_pending += 1
	_removed_ids.append(_elite_id[i])
	_removed_positions.append(_pos[i])


## Da ZonesEvents: la brughiera è sveglia: si conta chi cade per mano dei luoghi.
func on_moor_awake_changed(active: bool) -> void:
	_awake = active
	_moor_count = 0


## Da ZonesStar: conta chi sta sotto (raggio 0 = basta).
func on_star_aimed(at: Vector2, radius: float) -> void:
	_star_at = at
	_star_radius = radius
	_star_count = 0
	star_filled.emit(0)


func _count_under_star() -> void:
	if _star_radius <= 0.0:
		return
	var count: int = 0
	for i: int in _count:
		if _hp[i] > 0.0 and _pos[i].distance_squared_to(_star_at) < _star_radius * _star_radius:
			count += 1
	if count != _star_count:
		_star_count = count
		star_filled.emit(count)


## Da ZonesStar: è caduta. I nemici comuni muoiono tutti, gli élite perdono questa parte della loro vita.
func on_star_struck(at: Vector2, radius: float, elite_share: float) -> void:
	_set_hitter(AttackInfo.SOURCE_SQUAD, null)
	for i: int in _count:
		if _hp[i] <= 0.0 or _pos[i].distance_squared_to(at) >= radius * radius:
			continue
		var life: float = _kind_max_hp[_type[i]] * elite_share if _elite_id[i] >= 0 else _hp[i] * 4.0
		_apply_damage(i, life, 0, false, 1.0, false)
	_set_hitter(AttackInfo.SOURCE_NONE, null)


## Da ZonesGuard: questo guardiano nasce per dare la caccia; o torna a casa.
func on_hunter_wanted(index: int) -> void:
	_hunting[index] = false


func on_hunter_recalled(index: int) -> void:
	_hunting[index] = true
	_dueling.erase(index)


## Da ZonesGuard: questo guardiano nasce per battersi qui con un altro.
func on_duelist_wanted(index: int, spot: Vector2) -> void:
	_dueling[index] = spot


# Va addosso all'altro e torna indietro, finché non lo richiamano. Se è lontano sparisce.
func _guide_duelist(i: int, home: int) -> void:
	if _hp[i] <= 0.0:
		_dueling.erase(home)
		return
	var spot: Vector2 = _dueling[home]
	var away: Vector2 = spot.direction_to(zones.strongholds[home].center)
	_guided[i] = 1
	_guides[i] = spot + away * DUEL_REACH * absf(sin(_duel_time * DUEL_BEAT))
	_speed[i] = DUEL_SPEED
	_elite_holds[_elite_id[i]] = HEAVY_SECONDS
	if _pos[i].distance_to(_tamer_pos) < zones.elite_leave:
		return
	_dueling.erase(home)
	_hp[i] = 0.0
	_dead_pending += 1
	_removed_ids.append(_elite_id[i])
	_removed_positions.append(_pos[i])
	hunter_left.emit(home)


# Insegue dappertutto, più in fretta se è lontano; richiamato, torna a casa e sparisce.
func _guide_hunter(i: int, home: int) -> void:
	if _hp[i] <= 0.0:
		_hunting.erase(home)
		return
	var far: float = _pos[i].distance_to(_tamer_pos)
	if not _hunting[home]:
		_guided[i] = 0
		_speed[i] = remap(clampf(far, zones.hunt_range.x, zones.hunt_range.y), zones.hunt_range.x, zones.hunt_range.y, zones.hunt_speed.x, zones.hunt_speed.y)
		return
	# Come il Colosso: attraversa il suo stesso esercito, e si scansano gli altri.
	_guided[i] = 1
	_speed[i] = zones.hunt_speed.y
	_elite_holds[_elite_id[i]] = HEAVY_SECONDS
	if far < zones.elite_leave and _pos[i].distance_to(zones.strongholds[home].center) > HOME_NEAR:
		return
	_hp[i] = 0.0
	_dead_pending += 1
	_hunting.erase(home)
	_removed_ids.append(_elite_id[i])
	_removed_positions.append(_pos[i])
	hunter_left.emit(home)


# --- I cimeli -----------------------------------------------------------------------------

func on_relics_changed(owned: Array[RelicData]) -> void:
	_relics = owned
	if not _has(RelicData.Kind.GLASS):
		# Perso (dato, o rubato): niente seconda volta.
		_double = false
		_again.clear()
	if not _has(RelicData.Kind.SEED):
		_seeds.clear()


## Vetro di fulmine: la prossima reazione scoppia due volte.
func on_double_armed() -> void:
	_double = true


func _has(kind: RelicData.Kind) -> bool:
	return not _relics.is_empty() and RelicData.find(_relics, kind) != null


func on_area_damage_requested(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo) -> void:
	var before: TypeData = _striking
	_striking = attack.attack_type
	_struck_from = _comes_from(a, attack)
	super(shape, a, b, size, attack)
	_struck_from = Vector2.INF
	_striking = before
	_spread_shock(attack)


func hit_first_enemy(center: Vector2, radius: float, attack: AttackInfo) -> bool:
	var before: TypeData = _striking
	_striking = attack.attack_type
	_struck_from = _comes_from(center, attack)
	var hit: bool = super(center, radius, attack)
	_struck_from = Vector2.INF
	_striking = before
	_spread_shock(attack)
	return hit


func on_shot_moved(at: Vector2, radius: float, hollow: float, attack: AttackInfo) -> void:
	var before: TypeData = _striking
	_striking = attack.attack_type
	_struck_from = _comes_from(at, attack)
	super(at, radius, hollow, attack)
	_struck_from = Vector2.INF
	_striking = before
	_spread_shock(attack)


func _resolve_reaction(reaction: ReactionData, who: Array) -> void:
	if _double and not who.is_empty():
		_double = false
		var spots: PackedVector2Array = PackedVector2Array()
		for i: int in who:
			spots.append(_pos[i])
		_again.append([reaction, spots, RelicData.find(_relics, RelicData.Kind.GLASS).seconds, _hit_source, _striking])
	super(reaction, who)
	# Mortaio: resta il segno del secondo elemento, se la reazione non ne lascia uno suo.
	if _striking != null and _has(RelicData.Kind.MORTAR):
		for i: int in who:
			if _hp[i] > 0.0 and _mark[i] == 0:
				_set_mark(i, _type_index.get(_striking, 0))


# Vetro: la stessa reazione, un attimo dopo, su chi è ancora in piedi lì attorno.
func _burst_again(sim_delta: float) -> void:
	for k: int in range(_again.size() - 1, -1, -1):
		var item: Array = _again[k]
		item[2] -= sim_delta
		if item[2] > 0.0:
			continue
		_again.remove_at(k)
		var who: Array = []
		var reach: float = RelicData.find(_relics, RelicData.Kind.GLASS).radius
		for spot: Vector2 in (item[1] as PackedVector2Array).slice(0, MAX_REACTION_SOURCES):
			var near: int = _nearest_standing(spot, reach, who)
			if near >= 0:
				who.append(near)
		if who.is_empty():
			_double = true  # lì attorno non c'è più nessuno: vale per la prossima
			continue
		_set_hitter(item[3], null)
		_hit_cause = KILL_REACTION
		_resolve_reaction(item[0], who)
		_hit_cause = KILL_HIT
		_set_hitter(AttackInfo.SOURCE_NONE, null)


# Il vivo più vicino a un punto, fra chi non è già nell'elenco (-1 = nessuno).
func _nearest_standing(spot: Vector2, reach: float, taken: Array, unmarked: bool = false) -> int:
	var best: int = -1
	var best_far: float = reach * reach
	for i: int in _count:
		if _hp[i] <= 0.0 or (unmarked and _mark[i] != 0):
			continue
		var far: float = _pos[i].distance_squared_to(spot)
		if far < best_far and not taken.has(i):
			best_far = far
			best = i
	return best


# Seme testardo: il segno di chi è caduto passa ai più vicini che non ne hanno.
func _sow() -> void:
	if _seeds.is_empty():
		return
	var seed_data: RelicData = RelicData.find(_relics, RelicData.Kind.SEED)
	for fallen: Vector3 in _seeds:
		for n: int in seed_data.count:
			var near: int = _nearest_standing(Vector2(fallen.x, fallen.y), seed_data.radius, [], true)
			if near < 0:
				break
			_set_mark(near, int(fallen.z))
	_seeds.clear()


## Stendardo rubato: chi sta attorno al punto va a terra, élite esclusi.
func on_wave_wanted(center: Vector2, radius: float) -> void:
	var count: int = 0
	for i: int in _count:
		if _hp[i] <= 0.0 or _elite_id[i] >= 0 or _state[i] == STATE_DOWNED or _lift_left[i] > 0.0 or _pos[i].distance_to(center) > radius + _radius[i]:
			continue
		_state[i] = STATE_DOWNED
		_down_left[i] = _knockdown_seconds
		_down_age[i] = 0.0
		_rise_left[i] = 0.0
		_fall_right[i] = 1 if _pos[i].x >= _tamer_pos.x else 0
		_write_look(i)
		count += 1
	if count > 0:
		_report_knockdowns(count)


# --- Travolti dalla sella ---------------------------------------------------------------

## Da collegare al segnale trample_requested della sella: i nemici comuni in piedi
## dentro il cerchio prendono il colpo e volano via; ricadendo restano a terra.
func on_trample_requested(center: Vector2, way: Vector2, radius: float, damage: float, source: int) -> void:
	var count: int = 0
	var soak: int = _type_index.get(_gait.element, 0) if source >= 0 and _gait != null and _gait.kind == ZonesGaitData.Kind.SOAK else 0
	if source >= 0:
		_bump(center)
	_set_hitter(source, null)
	for i: int in _count:
		if _hp[i] <= 0.0 or _elite_id[i] >= 0 or _state[i] == STATE_DOWNED or _lift_left[i] > 0.0:
			continue
		var reach: float = radius + _radius[i]
		if _pos[i].distance_squared_to(center) > reach * reach:
			continue
		count += 1
		# Chi scappa cade al primo colpo.
		_apply_damage(i, _hp[i] * 4.0 if _fleeing.has(_band[i]) or (_charging and _band[i] == _host) else damage, 0, false, 1.0, false)
		if _hp[i] > 0.0:
			_set_mark(i, soak)
			_hurl(i, (_pos[i] - center).normalized() + way * ALONG, 1.0, source)
	_set_hitter(AttackInfo.SOURCE_NONE, null)
	if count > 0:
		trampled.emit(count, center)


## Da collegare al segnale gait_changed della sella.
func on_gait_changed(gait: ZonesGaitData) -> void:
	_gait = gait


# La sella contro un élite: chi corre come un ariete lo butta a terra, gli altri ci sbattono.
# Il Colosso no: è troppo grosso, e nessuno ci sbatte (gli si passa fra i piedi).
func _bump(center: Vector2) -> void:
	for i: int in _count:
		var id: int = _elite_id[i]
		if id < 0 or _hp[i] <= 0.0 or _state[i] == STATE_DOWNED or id == _colossus or (id == _walker and _walker_heavy) or _pos[i].distance_to(center) > zones.trample_radius + _radius[i]:
			continue
		var rams: bool = _gait != null and _gait.kind == ZonesGaitData.Kind.RAM
		if rams and _ride_time < _rammed.get(id, 0.0):
			continue  # l'ha appena buttato giù: gli passa accanto
		if rams:
			_rammed[id] = _ride_time + _gait.seconds
			_state[i] = STATE_DOWNED
			_down_left[i] = _knockdown_seconds
			_down_age[i] = 0.0
			_rise_left[i] = 0.0
			_fall_right[i] = 1 if _pos[i].x >= _tamer_pos.x else 0
			_write_look(i)
			elite_knocked_down.emit(id, _pos[i])
		elite_bumped.emit(rams)
		return


## Da collegare al segnale sparks_requested della sella: il più vicino da ogni lato prende la scossa.
func on_sparks_requested(at: Vector2, way: Vector2, gait: ZonesGaitData, source: int) -> void:
	var near: PackedInt32Array = PackedInt32Array([-1, -1])
	var far: PackedFloat32Array = PackedFloat32Array([gait.reach, gait.reach])
	for i: int in _count:
		if _hp[i] <= 0.0:
			continue
		var side: int = 0 if way.cross(_pos[i] - at) < 0.0 else 1
		var d: float = _pos[i].distance_to(at) - _radius[i]
		if d < far[side]:
			far[side] = d
			near[side] = i
	var links: PackedVector2Array = PackedVector2Array()
	_set_hitter(source, null)
	for i: int in near:
		if i < 0:
			continue
		links.append_array([at, _pos[i]])
		_apply_damage(i, gait.damage, 0, false, 1.0, false)
		if _hp[i] > 0.0:
			_set_mark(i, _type_index.get(gait.element, 0))
	_set_hitter(AttackInfo.SOURCE_NONE, null)
	if not links.is_empty():
		sparked.emit(links, gait.element)


# In volo verso away: più è alto lift, più va su e lontano.
func _hurl(i: int, away: Vector2, lift: float, source: int) -> void:
	_m33a_on = true
	var seconds: float = randf_range(zones.fling_seconds.x, zones.fling_seconds.y) * sqrt(lift)
	_toss[i] = away.normalized() * randf_range(zones.fling_push.x, zones.fling_push.y) * lift / seconds
	_lift_left[i] = seconds
	_lift_total[i] = seconds
	_lift_rise[i] = seconds * 0.5
	_lift_height[i] = randf_range(zones.fling_height.x, zones.fling_height.y) * lift
	_lift_source[i] = source


# --- I luoghi ---------------------------------------------------------------------------

## Da collegare al segnale area_struck di ZonesTricks e di ZonesGiant: chi sta entro radius dal segmento
## prende il colpo, come da tutta la squadra. Chi non muore vola via (lift, 0 = resta
## dov'è); chi è già in volo o a terra non lo riprende. Un élite lo prende una volta sola
## per ogni pass_id, e non vola.
func on_area_struck(from: Vector2, to: Vector2, radius: float, damage: float, way: Vector2, lift: float, pass_id: int) -> void:
	var count: int = 0
	var felled: int = _moor_count
	_by_moor = _awake
	_set_hitter(AttackInfo.SOURCE_SQUAD, null)
	for i: int in _count:
		if _hp[i] <= 0.0:
			continue
		var closest: Vector2 = Geometry2D.get_closest_point_to_segment(_pos[i], from, to)
		var reach: float = radius + _radius[i]
		if _pos[i].distance_squared_to(closest) <= reach * reach and _strike_one(i, closest, damage, way, lift, pass_id):
			count += 1
	_set_hitter(AttackInfo.SOURCE_NONE, null)
	_by_moor = false
	if _moor_count != felled:
		moor_beaten.emit(_moor_count)
	if count > 0:
		place_hit.emit(count)


## Da ZonesGiant: come sopra, ma in un ventaglio attorno ad a verso b, vuoto fin da hole da a.
func on_fan_struck(a: Vector2, b: Vector2, hole: float, degrees: float, damage: float, lift: float, pass_id: int) -> void:
	var count: int = 0
	var reach: float = a.distance_to(b)
	_set_hitter(AttackInfo.SOURCE_SQUAD, null)
	for i: int in _count:
		if _hp[i] <= 0.0:
			continue
		var from: Vector2 = _pos[i] - a
		var far: float = from.length()
		if far < hole or far > reach + _radius[i] or absf((b - a).angle_to(from)) > deg_to_rad(degrees) * 0.5:
			continue
		if _strike_one(i, a, damage, Vector2.ZERO, lift, pass_id):
			count += 1
	_set_hitter(AttackInfo.SOURCE_NONE, null)
	if count > 0:
		place_hit.emit(count)


func _strike_one(i: int, closest: Vector2, damage: float, way: Vector2, lift: float, pass_id: int) -> bool:
	var elite: int = _elite_id[i]
	if elite >= 0:
		if _struck.get(elite, -1) == pass_id:
			return false
		_struck[elite] = pass_id
	elif lift > 0.0 and (_state[i] == STATE_DOWNED or _lift_left[i] > 0.0):
		return false
	if elite >= 0 and _hunting.get(_guardians.get(elite, -1), true) == false:
		damage *= zones.hunt_place_harm
		hunter_struck.emit()
	_apply_damage(i, _hp[i] * 4.0 if _fleeing.has(_band[i]) else damage, 0, false, 1.0, false)
	if _hp[i] > 0.0 and lift > 0.0 and elite < 0:
		_hurl(i, (_pos[i] - closest).normalized() + way * ALONG, lift, AttackInfo.SOURCE_SQUAD)
	return true


## Da collegare al segnale bolt_fallen di ZonesStorm: al centro (core) un colpo forte, attorno uno
## leggero; chi resta in piedi tiene il segno dell'elemento, pronto per una reazione.
func on_bolt_fallen(at: Vector2, core: float, radius: float, damage: float, edge: float, element: TypeData, pass_id: int) -> void:
	on_area_struck(at, at, core, damage, Vector2.ZERO, 0.0, pass_id)
	on_area_struck(at, at, radius, edge, Vector2.ZERO, 0.0, pass_id)
	var mark: int = _type_index.get(element, 0)
	for i: int in _count:
		if _hp[i] > 0.0 and _pos[i].distance_to(at) <= radius + _radius[i]:
			_set_mark(i, mark)


## Da collegare al segnale mud_changed di ZonesTricks.
func on_mud_changed(pools: PackedVector3Array, pace: float) -> void:
	_mud = pools
	_mud_pace = pace


# Il fango rallenta chi ci cammina; chi vola no.
func _wade() -> void:
	if _mud.is_empty() and not _muddy.has(1):
		return
	for i: int in _count:
		var inside: bool = false
		for pool: Vector3 in _mud:
			if _pos[i].distance_squared_to(Vector2(pool.x, pool.y)) < pool.z * pool.z:
				var stage: StageData = enemy_types[_type[i]].stage_data()
				inside = stage == null or not stage.floats
				break
		if inside != (_muddy[i] == 1):
			_muddy[i] = 1 if inside else 0
			_speed[i] *= _mud_pace if inside else 1.0 / _mud_pace


## Da collegare al segnale light_changed di ZonesDay: quando il terreno somiglia ai nemici, il
## loro bordo lilla è più largo e più chiaro.
func on_light_changed(look: ZonesHourData) -> void:
	var style: CorruptionStyle = corruption.styles[corruption.chosen_style]
	_dye(&"rim_width", style.rim_width * look.rim_wide)
	_dye(&"rim_color", style.rim_color.lightened(look.rim_light))
