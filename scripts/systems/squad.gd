class_name Squad
extends Node3D
## Sistema Squadra: i mostri in campo (2, 3 o 4 secondo la classe), come si muovono nella loro zona, quando
## lanciano l'attacco base, e la coda delle tecniche scelte in Focus.
## Le posizioni sono relative al domatore, perché le zone lo seguono.
##
## Coda: una tecnica confermata entra in coda (una per mostro) e il suo mostro
## resta fermo dov'è. Quando il Focus si chiude le tecniche partono in ordine,
## una ogni launch_interval secondi di gioco.

## Un mostro ha lanciato un attacco base fatto di un colpo che vola (punti e
## direzioni: x = X, y = Z del mondo), o un ago della Tempesta di aghi (allora
## attack.technique è la tecnica). attack: il colpo, con il suo autore
## (lo slot del mostro), i suoi stati e le sue passive. homing = true: insegue
## il nemico con più HP a schermo. max_range: quanta strada può fare.
## bounces: quante volte rimbalza su altri nemici dopo il primo; bounce_range:
## quanto lontano cerca il successivo.
signal base_attack_fired(origin: Vector2, direction: Vector2, attack: AttackInfo, homing: bool, max_range: float, bounces: int, bounce_range: float)
## Un mostro ha lanciato un attacco base che colpisce subito un'area.
## CIRCLE: a = centro, size = raggio. CONE: a = punta, b = centro del bordo
## lontano, size = apertura in gradi.
signal base_area_attack_fired(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo)
## Frutti: un attacco base che si stacca dal mostro e vola (FruitShots).
signal volley_fired(volley: FruitShots.Volley)
## Frutti: due colpi sul posto legati da un picciolo, che taglia da a a b.
signal stem_wanted(volley: FruitShots.Volley, a: Vector2, b: Vector2)
## Frutti: i fantasmi che ripetono un attacco, per chi li disegna.
signal ghosts_changed(ghosts: Array[FruitGuests.Echo])
## Frutti: un mostro ha lasciato il campo, o la squadra: i suoi colpi in guardia finiscono.
signal fruits_left(monster: int)
## Frutti: un attacco base cambiato è partito. Una volta per attacco, non per copia: è il suo suono.
signal fruit_attack_fired(attack: AttackInfo)
## Frutti: il mostro tiene acceso il suo raggio (a ogni scatto), o l'ha spento.
signal beam_held(monster: int, volley: FruitShots.Volley)
signal beam_ended(monster: int)
## Macedonia: i frutti usciti a caso per il prossimo attacco base di monster (vuoto = nessuno).
signal fruits_drawn(monster: int, fruits: Array[FruitData])
## Frutti: chi ha mangiato cosa, un elenco di FruitRecipe.Eaten per mostro.
signal fruits_changed(fruits: Array)
## Un mostro con la scia (lumaca) ha posato un pezzo di scia a terra, da a a b,
## largo width: resta seconds secondi di gioco e punge con attack chi ci sta
## sopra, ogni sting_seconds secondi di gioco.
signal trail_dropped(a: Vector2, b: Vector2, width: float, attack: AttackInfo, sting_seconds: float, seconds: float)
## La batteria del mostro monster (lemure) è cambiata: carica attuale e
## massima. Parte con la squadra; quando si riempie arriva prima con
## charge = capacity, poi di nuovo vuota.
signal battery_changed(monster: int, charge: int, capacity: int)
## La batteria del mostro monster si è riempita (e ha regalato il suo Focus).
signal battery_filled(monster: int)
## L'ardore del mostro monster (furetto) è cambiato: quanto è acceso adesso e
## il massimo (maximum = 0: il mostro non ha l'ardore, per esempio dopo il
## patto). Parte con la squadra; mentre si spegne arriva a piccoli passi.
signal ardor_changed(monster: int, ardor: float, maximum: float)
## L'ardore del mostro monster è arrivato al massimo (ogni volta che ci arriva
## da sotto): conta per l'obiettivo di Powder Keg.
signal ardor_maxed(monster: int)
## La tecnica slot sta per partire col danno moltiplicato per
## damage_multiplier e l'area per area_multiplier dall'ardore del suo mostro
## (furetto: più è acceso, più fa danno; Flèche lo consuma per un colpo
## enorme). Arriva appena prima di technique_launched, solo per i mostri che
## hanno l'ardore.
signal technique_ardor_used(slot: int, damage_multiplier: float, area_multiplier: float)
## Il battito del mostro monster (colibrì) è cambiato: quanto batte adesso e il
## massimo (maximum = 0: il mostro non ha il battito, per esempio dopo il
## patto). Parte con la squadra; mentre cala arriva a piccoli passi.
signal heartbeat_changed(monster: int, beat: float, maximum: float)
## Il mostro monster ha passato un altro secondo di gioco col battito al
## massimo (in tutto, anche a pezzi): conta per l'obiettivo di Downdraft.
signal heartbeat_max_second(monster: int)
## La carica sotto terra del mostro monster (talpa, dallo stadio 2) è
## cambiata: quanto è carica adesso e il massimo (maximum = 0: il mostro non
## ce l'ha, o non ancora: la talpa allo stadio 1, o dopo il patto). Parte con
## la squadra e a ogni cambio di stadio; mentre cresce arriva a piccoli passi.
signal burrow_charge_changed(monster: int, charge: float, maximum: float)
## Il mostro monster è uscito da sotto terra con la carica piena (ogni carica
## piena conta una volta sola, alla prima uscita): conta per l'obiettivo di
## Ground Pound.
signal burrow_full_surfaced(monster: int)
## La fame del mostro monster (tasso, passo M17) è cambiata: quanta è adesso e
## il massimo (maximum = 0: il mostro non ce l'ha, per esempio dopo il patto).
## Parte con la squadra; mentre sale arriva a piccoli passi.
signal hunger_changed(monster: int, hunger: float, maximum: float)
## Il mostro monster ha saziato la fame (Ravage) quando era al massimo: conta
## per l'obiettivo di Wither.
signal hunger_sated_at_max(monster: int)
## I mostri molto affamati che inseguono i nemici non corrotti (tasso, passo
## M17) e dove sono adesso: parte a ogni frame finché ce n'è almeno uno, e una
## volta con gli elenchi vuoti quando smettono. L'orda risponde col segnale
## hunt_targets_changed (dove sono i loro bersagli), che si collega a
## on_hunt_targets_changed: niente funzioni di domanda nuove (regola 6).
signal hunters_changed(hunters: PackedInt32Array, positions: PackedVector2Array)
## La riserva del mostro monster (calore, anelli, sigilli: MonsterData.gauge) è cambiata:
## quanta è e il massimo (0 = non ce l'ha). Mentre sale arriva a piccoli passi.
signal gauge_changed(monster: int, value: float, maximum: float)
## La riserva si è riempita: conta per l'evoluzione.
signal gauge_filled(monster: int)
## Un mostro a riserva piena sta per partire da solo (montone): text è cosa si legge sopra il suo
## muso ("" = non più); burst_out = è partito.
signal fuming_changed(monster: int, text: String)
## Le prede del pipistrello (SquadHunt), eseguite dall'orda: chi c'è da prendere (risponde
## prey_seen), prendilo, lasciali cadere, lasciali andare, divorali; e dove sono gli artigli.
signal prey_sought(monster: int, near: Vector2, reach: float, big: bool)
signal prey_grabbed(monster: int, at: Vector2, seconds: float, big: bool)
signal prey_dropped(monster: int, at: Vector2, reach: float, blow: AttackInfo, spoiled: bool)
signal prey_let_go(monster: int)
signal prey_devoured(monster: int, technique: TechniqueData)
signal claws_moved(positions: PackedVector2Array, sizes: PackedFloat32Array)
## Quanti pezzi di zavorra ci sono a terra (scorpione): per chi conta le cose sul campo.
signal scraps_told(count: int)
## Chi perderebbe la corazza invece di cadere (Duro a cadere): ha abbastanza zavorra.
signal armored_changed(monsters: PackedInt32Array)
## Chi attira a sé i nemici spinti dalla squadra (Attrazione): dove sono, e da quanto lontano.
signal attractors_changed(positions: PackedVector2Array, reach: float)
## Chi vive in mezzo alla folla (SquadCrowd) chiede all'orda chi sfiora e quanti ne ha attorno; lei
## risponde con crowd_felt.
signal crowd_sensed(monster: int, at: Vector2, brush: float, again: float, wide: float, way: Vector2)
## Un occhio di guardia ha preso in faccia l'élite: quell'attacco parte più tardi.
signal attack_delayed(attack: int, seconds: float)
## Terracotta: chi è cotto (il prossimo colpo di un élite su di lui è a vuoto).
signal baked_changed(monsters: PackedInt32Array)
## Boccone indigesto: quell'élite resta stordito per tanti secondi.
signal elite_dazed(elite: int, seconds: float)
## Hot Air finisce prima: chi rimbalza è a terra, o uscito.
signal balloon_stopped(monster: int)
## Quanta cenere tiene il mostro al più, e per quanti secondi (0 = niente).
signal ash_kept(monster: int, most: int, seconds: float)
## La formica monster, che è in at, segue la sua preda (HordeScent); l'orda risponde con scent_told.
signal scent_followed(monster: int, at: Vector2, elite_reach: float, reach: float, far_seconds: float, smell: float, strength: float, sim_delta: float)
signal scent_lost(monster: int)
## Il nido del cuculo monster (HordeWiles risponde con nest_told), chi se ne va, e l'uovo che si schiude.
signal nest_kept(monster: int, at: Vector2, radius: float, most: int, seconds: float, rest: float)
signal nest_gone(monster: int)
signal egg_hatched(monster: int, at: Vector2, seconds: float)
signal nest_sacrificed(monster: int, damage: float)
## Un richiamo per i nemici (l'uovo, la falsa luce, la piuma): seconds INF = finché non lo si toglie.
signal bait_left(kind: HordeWiles.Bait, owner: int, at: Vector2, radius: float, seconds: float)
signal bait_gone(kind: HordeWiles.Bait, owner: int)
## Genitori premurosi: chi adesso ha abbastanza ingannati da farsi difendere.
signal parents_ready_changed(monsters: PackedInt32Array)
## Il martin monster cerca il suo banco (HordeShoal risponde con shoal_told); e dov'è, per chi lo disegna.
signal shoal_sought(monster: int, near: Vector2, reach: float, radius: float, gauge: GaugeData)
signal shoal_lost(monster: int)
signal shoal_changed(monster: int, at: Vector2, radius: float, count: int)
## L'istrice monster (at INF = non è in campo) e quanto punge ogni suo aculeo (HordeQuills).
signal quills_held(monster: int, at: Vector2, gauge: GaugeData, sting: float)
signal quills_lost(monster: int)
## Il ghepardo monster è in at; ready = ha fiato per uno sgambetto. E quando non lo può più fare (HordeChase).
signal sprint_told(monster: int, at: Vector2, ready: bool)
signal sprint_lost(monster: int)
## Hot Pursuit finisce prima: chi insegue è a terra, o uscito.
signal chase_stopped(monster: int)
## Il grillo monster, che sta in at, cerca o segue il suo rivale; non lo fa più; esce e lo lascia a chi entra (HordeRivals).
signal rival_sought(monster: int, at: Vector2, gauge: GaugeData, sim_delta: float)
signal rival_left(monster: int)
signal rival_tagged(leaving: int, entering: int)
## Quanto fa una bolla della canocchia monster; non c'è più (HordeBubbles). Bluff: per seconds gli élite non la mirano.
signal bubbles_held(monster: int, gauge: GaugeData, damage: float, affinity: float, own: TypeData)
signal bubbles_left(monster: int)
signal bluffed(monster: int, seconds: float)
## Il casuario monster tira fuori un sasso in at (al più most); calcia quello più vicino a from verso toward; com'è
## il suo calcio, per chi glieli spinge; non c'è più (HordeStones).
signal stone_dug(monster: int, at: Vector2, most: int)
signal stone_kicked(monster: int, from: Vector2, reach: float, toward: Vector2, road: float, attack: AttackInfo)
signal kick_taught(monster: int, attack: AttackInfo, road: float)
signal stones_left(monster: int)
## La testa finta del diavolo spinoso monster: dov'è, fin dove protegge, quanti morsi può prendere e quanto punge;
## non c'è più; resta a terra in at; il fiore di Heads or Tails si apre (HordeHeads, EliteAttacks).
signal head_offered(monster: int, at: Vector2, radius: float, bites: int, sting: float, affinity: float)
signal head_gone(monster: int)
signal head_left(monster: int, at: Vector2, bites: int, passive: PassiveData)
signal flower_opened(monster: int, at: Vector2, radius: float, seconds: float)
## Il cactus monster: dov'è e quanti figli ha sulla coda, il figlio che lancia, quando non c'è più (HordeKids); chi ha un
## figlio in spalla (Baby-sitter).
signal kids_placed(monster: int, home: HordeKids.Home)
signal kid_wanted(monster: int, from: Vector2, reach: float, blow: AttackInfo)
signal kids_left(monster: int)
signal sitters_changed(monsters: PackedInt32Array)
## Il calamaro monster: il pezzo di traversata, la scia che lascia, la nuvola nera, quando non c'è più (HordeWakes).
signal crossing_moved(monster: int, a: Vector2, b: Vector2, width: float, blow: AttackInfo, first: bool)
signal wake_dropped(wake: HordeWakes.Wake, most: int, gauge: GaugeData, blow: AttackInfo)
signal ink_left(monster: int, at: Vector2, radius: float, seconds: float)
signal wakes_left(monster: int)
## La rana pescatrice monster: la corrente nei fili, le frustate, quando non c'è più (HordeWires); i fili da disegnare
## ([da, a, quanto è teso, a chi]); chi divide i colpi (Messa a terra).
signal wires_zapped(monster: int, pieces: Array[PackedVector2Array], radius: float, home: Vector2, reach: float, blow: AttackInfo)
signal wires_whipped(monster: int, ends: PackedVector2Array, prey: Vector2, radius: float, blow: AttackInfo)
signal wires_cut(monster: int)
signal grounded_changed(groups: Array[PackedInt32Array])
## Il chitone monster: quante scaglie bastano, dove sta, quando non c'è più, la rotolata che finisce prima e quella verso
## la sua conca (HordeScrapes); chi è al riparo nella conca.
signal scrape_taught(monster: int, needs: int, elite_needs: int, elite_worth: int, bonus: float)
signal plates_placed(monster: int, at: Vector2, by_tamer: bool)
signal scrapes_left(monster: int)
signal roll_stopped(monster: int)
signal roll_home(monster: int, blow: AttackInfo, from: Vector2, to: Vector2, width: float, speed: float)
signal shelter_changed(tamer: bool, monsters: PackedInt32Array, share: float)
## La vespa monster: come punge, quando non c'è più, quando esce (con Ago lasciato il foro resta) e quando rientra; chi
## vuole pungere (HordeHoles).
signal needle_taught(monster: int, needle: HordeHoles.Needle)
signal needle_gone(monster: int)
signal needle_out(monster: int, stays: bool)
signal needle_back(monster: int)
signal stab_wanted(monster: int, from: Vector2, reach: float)
## La planaria monster: il pezzo id si è staccato, le è tornato addosso, o si è attaccato a mate; dove sono tutti ([di
## chi, numero, dove, se gli élite mirano prima lui]); una mossa costa share della vita (of_now: di quella che ha).
signal piece_split(monster: int, id: int)
signal piece_joined(monster: int, id: int)
signal piece_grafted(monster: int, id: int, mate: int)
signal pieces_placed(places: Array[Array])
signal life_paid(monster: int, share: float, of_now: bool)
## La fregata monster: dov'è la sua gola, quando non c'è più, quando la svuota, uno stato che ci mette lei; chi cerca per
## la picchiata; gli oggetti a terra lungo quella strada vanno dal domatore.
signal pouch_placed(monster: int, pouch: HordePouch.Pouch)
signal pouch_gone(monster: int)
signal pouch_emptied(monster: int)
signal state_gulped(monster: int, element: TypeData)
signal stoop_wanted(monster: int, from: Vector2, reach: float)
signal loot_carried(from: Vector2, to: Vector2, width: float)
## Il ragno palombaro monster: come tiene la campana, quando la lascia (si strappa), il retino che lancia (crowd = quanto
## ferisce di più a campana piena); le campane che riparano (Aria buona): [di chi, dove, quanto è larga].
signal bell_tended(monster: int, tender: HordeBell.Tender)
signal bell_dropped(monster: int)
signal net_wanted(monster: int, from: Vector2, reach: float, blow: AttackInfo, crowd: float)
signal shelters_told(shelters: Array[Array])
## La megattera monster: com'è adesso la sua marea, e quando non c'è più; l'anello di bolle di Swallow Whole che si chiude
## su at; la marea che gira porta le cose della squadra entro radius di tanto (Relitti; outward = verso fuori).
signal tide_tended(monster: int, tide: HordeTide.Tide)
signal tide_dropped(monster: int)
signal bubbles_blown(monster: int, at: Vector2, radius: float, seconds: float, technique: TechniqueData)
signal things_washed(at: Vector2, radius: float, distance: float, outward: bool)
## Il granchio scultore monster: com'è adesso il suo castello, e quando il granchio non c'è più; il muro che viene su, e
## quando crolla; dove sono i castelli ([di chi, dove, quanto larghi]), per i colpi degli élite.
signal works_tended(monster: int, works: HordeCastle.Works)
signal works_dropped(monster: int)
signal castle_raised(monster: int, at: Vector2, radius: float)
signal castle_razed(monster: int)
signal castles_told(castles: Array[Array])
## Il ratto canguro monster: com'è adesso, e quando non può più saltare; la fila che comincia da from (coi rimbalzi kept
## che aveva già), che si allunga, che finisce subito perché lancia una mossa, o che aspetta il gran salto; chi per aria fa
## andare a vuoto i colpi degli élite (Mai dove pensi).
signal jumper_tended(monster: int, jumper: HordeHopper.Jumper)
signal jumper_dropped(monster: int)
signal row_wanted(monster: int, from: Vector2, reach: float, kept: int)
signal row_stretched(monster: int, more: int)
signal row_cut(monster: int, at: Vector2)
signal row_lifted(monster: int)
signal dodgers_told(monsters: PackedInt32Array)
## La perla del serpente monster: la folata di chi la prende al volo, e la pioggia a carica piena.
signal gust_wanted(monster: int, at: Vector2, radius: float, push: float)
signal rain_wanted(monster: int, element: TypeData, seconds: float)
## Il geco monster: com'è adesso, e quando non c'è più; la manata da from su uno entro reach (risponde slap_landed
## dell'orda); la coda che lascia in at, e chi ne ha una da perdere.
signal gecko_tended(monster: int, gecko: HordePoles.Gecko)
signal gecko_dropped(monster: int)
signal slap_wanted(monster: int, from: Vector2, reach: float, attack: AttackInfo)
signal tail_left(monster: int, at: Vector2, radius: float, seconds: float)
signal tails_ready_changed(monsters: PackedInt32Array)
## La stella canestro monster: com'è adesso, e quando lascia tutti; le sue bocche si muovono (open: quali sono libere di
## mangiare); il regalo che cura chi ha meno vita, da at (gift_landed del combattimento dice chi).
signal eater_tended(monster: int, eater: HordeMouths.Eater)
signal eater_dropped(monster: int)
signal hug_wanted(monster: int, from: Vector2, attack: AttackInfo, open: PackedByteArray)
signal gift_heal_wanted(monster: int, share: float, at: Vector2, times: float)
## Quello che la mossa che sta per partire porta per le passive dei compagni (HordeRiders).
signal rider_lent(technique: TechniqueData, rider: HordeRiders.Rider)
## La rana monster è in at, con tanti punti di calma; burst = quale raffica è questa. E quando non serve più (HordeCalm).
signal calm_told(monster: int, at: Vector2, points: int, full: bool, burst: int)
signal calm_lost(monster: int)
## Lascia correre: il prossimo colpo che ferirebbe il domatore non gli fa niente.
signal lets_pass_changed(on: bool)
## Il filo del bruco parte da from e arriva in to (solo da vedere).
signal silk_spun(from: Vector2, to: Vector2)
## Quanto le ossa che il gipeto monster porta addosso tolgono ai colpi degli élite (MonsterHealth), e di che
## elementi sono (DuelGate).
signal trophies_worn(monster: int, guard: float)
signal trophies_told(monster: int, elements: Array[TypeData])
## Bare Bones: tante ossa al domatore, una al mostro monster, per seconds secondi di gioco; e dove si vedono.
signal bones_given(count: int, seconds: float)
signal bone_lent(monster: int, seconds: float)
signal bones_shown(spots: PackedVector2Array, technique: TechniqueData)
## Ultimo a tavola: un osso di source su ogni nemico a terra, al più most (HordeTrophies).
signal table_cleared(source: int, attack: AttackInfo, most: int)
## Panchinaro: entering entra dalla riserva al posto di leaving, che è a terra (ReserveSystem).
signal stand_in_wanted(leaving: int, entering: int)
## Testimone: lo scudo di chi esce passa a chi entra (MonsterHealth).
signal shield_handed(from: int, to: int)
## Luce amara: quell'élite per un po' non mira il mostro né chi gli sta entro radius.
signal elite_embittered(elite: int, monster: int, seconds: float, radius: float)
## Una frase accanto alla riserva del mostro: quanto manca a che la luce cambi.
signal gauge_note_changed(monster: int, note: String)
signal prey_pointed(monster: int, at: Vector2, radius: float, seconds: float)
## Sangue caldo: di chi la prossima mossa di questa raffica è gratis.
signal warm_changed(monsters: PackedInt32Array)
signal burst_out(monster: int)
## Chi faceva da muro in persona è altrove: il muro finisce prima del tempo.
signal wall_left(monster: int)
## Quanti semi ha nella criniera il mostro source (seeds vuoto = non ne ha), e quanto valgono il
## suo danno e la sua Affinità.
signal seeds_told(source: int, held: int, seeds: SeedData, strength: float, affinity: float)
## Lo scarabeo è in campo: l'orda deve dire chi brucia (burning_told).
signal burning_wanted(wanted: bool)
## count nemici sono caduti mentre bruciavano accanto al mostro monster, che si scalda.
signal burned_nearby(count: int, monster: int)
## Corazza rovente: chi tocca il mostro. Il combattimento lo tratta come un attacco base,
## ma non si disegna.
signal touch_fired(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo)
## Goloso: la mossa slot, che sta per partire, toglie uno stato a chi colpisce.
signal appetite_lent(slot: int)
## L'elenco delle tecniche della squadra, nell'ordine in cui compaiono a schermo:
## techniques[k] appartiene al mostro owners[k], che occupa lo slot owner_slots[k].
signal techniques_ready(techniques: Array[TechniqueData], owners: Array[MonsterData], owner_slots: PackedInt32Array)
## L'elenco delle tecniche è cambiato a run in corso (un mostro è evoluto e ha
## una tecnica nuova): stesso significato di techniques_ready. Le tecniche
## nuove vanno in fondo, così gli slot di quelle che c'erano non cambiano.
## È un segnale a parte perché techniques_ready vuol dire "squadra nuova"
## (i Livelli dei mostri, per esempio, ripartono da capo).
signal techniques_changed(techniques: Array[TechniqueData], owners: Array[MonsterData], owner_slots: PackedInt32Array)
## I potenziamenti presi da ogni tecnica (passo M9 del piano delle mosse),
## nello stesso ordine di techniques_ready e techniques_changed: un Dictionary
## per tecnica, chiave del tipo (MoveUpgradeData.id) -> quante volte, nell'ordine
## in cui sono stati presi; vuoto se nessuno. Parte subito dopo ogni
## techniques_ready e techniques_changed, e quando una carta ne aggiunge uno.
## Una mossa sostituita (o un mostro che lascia la squadra) li perde.
signal technique_upgrades_changed(upgrades: Array)
## Colpi legati: la gemma di ogni tecnica (null = nessuna), nello stesso ordine.
## Parte insieme a technique_upgrades_changed e quando una gemma cambia. Una
## mossa sostituita (o un mostro che lascia la squadra) la perde. Solo con
## links_config.
signal technique_gems_changed(gems: Array[MoveGemData])
## Lo stadio di ogni mostro (uno per slot, 0 = il primo). Parte insieme a
## monster_names_changed.
signal monster_stages_changed(stages: PackedInt32Array)
## Il nome di ogni mostro (uno per slot), quello dello stadio in cui è.
## Parte con la squadra e di nuovo a ogni cambio di stadio.
signal monster_names_changed(names: PackedStringArray)
## Lo sprite di ogni mostro (uno per slot), quello dello stadio in cui è.
## Parte insieme a monster_names_changed.
signal monster_sprites_changed(sprites: Array[Texture2D])
## Dove sono i mostri nel mondo, uno per slot (x = X, y = Z), a ogni frame.
signal monster_positions_changed(positions: PackedVector2Array)
## Chi fluttua (1) e chi cammina (0), uno per mostro dell'elenco, riserva
## compresa: chi fluttua passa sopra l'acqua. Parte con la squadra e di nuovo
## quando cambia chi è in campo o lo stadio di qualcuno.
signal monster_floats_changed(floats: PackedByteArray)
## Secondi di ricarica che mancano a ogni tecnica (0 = pronta), stesso ordine.
signal technique_cooldowns_changed(remaining: PackedFloat32Array)
## Le tecniche in coda, nell'ordine in cui partiranno (slot dell'elenco tecniche).
signal technique_queue_changed(slots: PackedInt32Array)
## Colpi legati: cosa cambia il prezzo della tecnica che sta per entrare in coda.
## Arriva subito prima di technique_queued: il Focus in più della sua gemma, se
## non costa niente per la sua (free, Prestito) o per quella della tecnica prima
## (gifted, Staffetta), e se le ripetizioni non costano di più (no_repeat,
## Quarta corda già in coda). Solo con links_config.
signal technique_priced(gem_cost: float, free: bool, gifted: bool, no_repeat: bool)
## Una tecnica è entrata in coda: il sistema Tempo ne fa pagare il costo.
## repeat = quante tecniche dello stesso mostro c'erano già in coda (dal
## 2026-12-05 un mostro può metterne più d'una, e ognuna in più costa di più).
signal technique_queued(repeat: int)
## Una tecnica è stata tolta dalla coda prima di partire: il costo torna indietro.
signal technique_unqueued
## Una tecnica è uscita dalla coda da sola, dal posto place, perché il suo
## mostro è andato in riserva: il suo Focus torna.
signal technique_withdrawn(place: int)
## Colpi legati: una tecnica è saltata dalla coda, dal posto place, perché il suo
## mostro è andato a terra: il suo Focus è perso. Solo con links_config.
signal technique_lost(place: int)
## Un mostro è entrato in campo dalla riserva, in at: la nuvoletta che lo mostra.
signal monster_entered(at: Vector2, radius: float, color: Color)
## Focus regalato dalla batteria piena (lemure).
signal focus_granted(amount: float)
## Il danno dell'attacco base di ogni mostro (uno per slot), già moltiplicato
## per la Potenza: serve all'All-Out. Parte con la squadra e di nuovo ogni volta
## che le statistiche di un mostro cambiano.
signal base_damages_changed(damages: PackedFloat32Array)
## Per il duello col boss: quanto vale la Potenza di ogni mostro (statistica,
## livello, stadio, carte), cioè il moltiplicatore del suo danno. Parte
## insieme a base_damages_changed.
signal power_multipliers_changed(multipliers: PackedFloat32Array)
## Una tecnica è partita. origin = dov'è il mostro. Per i cerchi a = b = centro;
## per le linee a = inizio, b = fine; senza mira a = b = origin.
## Le tecniche partono solo dalla coda del Focus.
signal technique_launched(slot: int, technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2)
## Colpi legati: una mossa della raffica sta per partire (anche una che non
## colpisce). Arriva prima di technique_launched. Solo con links_config.
signal link_shot_started(shot: LinkShot)
## Colpi legati: risposta a on_link_forecast_requested. Le mosse in coda, più
## quella che si mira in fondo, come partirebbero: copie coi numeri di Raffica
## del loro posto e il resto in TechniqueData.forecast; aims ha due punti per
## mossa, quelli mirati.
signal link_forecast_changed(moves: Array[TechniqueData], gems: Array[MoveGemData], aims: PackedVector2Array)
## Colpi legati: la mossa appena partita arriva dopo, o ha Perno e deve finire
## di tirare, e ce n'è un'altra in coda, che aspetta seconds secondi di gioco.
signal landing_awaited(seconds: float)
## Overclock: la mossa parte una seconda volta, che vale share della prima. Non è un
## lancio della raffica: non carica niente e non sposta la telecamera.
signal technique_repeated(slot: int, technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2, share: float)
## Comincia la carica del prossimo colpo della raffica: chi è e i suoi punti veri,
## come partirà (il gioco è fermo fino al lancio). Serve alla camera, che deve
## arrivare dove il colpo cadrà prima che cada.
signal next_shot_aimed(slot: int, technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2)
## La passiva attiva di ogni mostro (una per slot; vuota = nessuna). Parte con
## la squadra e di nuovo ogni volta che una cambia (set_passive).
signal passives_changed(passives: Array[PassiveData])
## Le passive accese adesso (null = nessuna, in riserva, a terra o stadio troppo basso): per
## chi le applica.
signal active_passives_changed(passives: Array[PassiveData])
## Da dove partirà ogni mossa (Battistrada, Imboscata; INF = da dove sta il suo mostro).
signal aim_starts_changed(starts: PackedVector2Array)
## Lama rovente: la mossa slot lascia anche lo stato di element (null = no). Arriva prima di
## technique_launched.
signal state_lent(slot: int, element: TypeData)
## Appena prima che la mossa slot parta: porta la fiamma di Pass the Torch, cioè lascia
## anche lo stato di element, forte strength volte.
signal flame_lent(slot: int, element: TypeData, strength: float)
## Chi ha passato la fiamma (-1 = non c'è più) e per quante mosse dei compagni vale.
signal flame_changed(giver: int, uses: int)
## Chi è affilato adesso (Whetstone): i suoi colpi non sentono le resistenze.
signal sharpened_changed(monsters: PackedInt32Array)
## Nectar Theft: la prossima mossa che ferisce di un mostro diverso da giver vale tanto di
## più (0 = niente).
signal nectar_changed(giver: int, bonus: float)
## Jump Start con la sua alterazione: quante scintille hanno dato le batterie.
signal sparks_given(count: int)
## Hit and Run: leaving ha colpito ed esce, entering entra dove sta lui. recharge_times:
## quante volte più lunga del solito è la ricarica del cambio.
signal slipped_out(leaving: int, entering: int, recharge_times: float)
## Debito di sangue: la mossa che sta entrando in coda può costare vita, tanta per ogni punto
## di Focus che manca (0 = no). Arriva prima di technique_queued.
signal debt_opened(life_per_focus: float)
## Provocatore: per tanti secondi di gioco élite e guardiani mirano questo mostro.
signal taunted(monster: int, seconds: float)
## Dormiglione: chi dorme adesso.
signal asleep_changed(monsters: PackedInt32Array)
## Il boss che si fa vivo nella brughiera: chi tiene fermo adesso.
signal seized_changed(monsters: PackedInt32Array)
## Fuori tiro: un mostro in riserva recupera questa quota della sua vita.
signal reserve_healed(monster: int, share: float)
## Idea fissa: il mostro monster adesso può usare solo la mossa move (il file d'origine;
## null = tutte).
signal only_move_changed(monster: int, move: TechniqueData)
## Straordinari: chi adesso può usare una mossa ancora in ricarica.
signal late_workers_changed(monsters: PackedInt32Array)
## Risparmiatore: la prossima coda ha count posti in più.
signal spare_places_changed(count: int)
## La sfinge monster chiede asks (vuoto = più niente): restano left secondi su total.
signal riddles_changed(monster: int, asks: Array[RiddleAsk], left: float, total: float)
## La squadra ha risposto all'enigma della sfinge monster: tanti sigilli.
signal riddle_solved(monster: int, seals: int)
## Il mostro monster ha fatto count volte deed: come il segnale dell'orda con lo stesso nome.
signal deed_done(deed: StringName, count: int, monster: int)
## La mossa slot sta per partire con la passiva effect (Sull'incudine): arriva appena prima.
signal knack_lent(slot: int, effect: PassiveData.Effect)
## Trapianto: chi ha addosso un ciuffo dell'axolotl, e di che elemento è.
signal grafts_changed(monsters: PackedInt32Array, element: TypeData)
## Angelo custode: chi può scegliere chi proteggere (-1 = nessuno), chi protegge (-1 = il
## domatore) e con quanta vita lo lascia.
signal guard_changed(guardian: int, guarded: int, share: float)
## La tecnica slot sta per partire potenziata: il suo danno vale
## damage_multiplier volte tanto (Riposte che vendica). Arriva appena prima di
## technique_launched.
signal technique_empowered(slot: int, damage_multiplier: float)
## La tecnica slot sta per partire svuotando tutta la batteria del suo mostro,
## che era carica per charge (0 = vuota, 1 = piena): più era carica, più è
## forte (Blow a Fuse, DISCHARGE). Arriva appena prima di technique_launched.
signal technique_battery_drained(slot: int, charge: float)
## Un incastro della Squadra è scattato: i corrotti battuti allungano i potenziamenti.
signal interlock_worked(state: TypeData.ElementState, positions: PackedVector2Array)
## Un potenziamento a tempo (Slancio, Frenesia d'ali, Scintilla a tutti,
## Carica condivisa, Occhio della tempesta) è cambiato: la statistica stat del
## mostro monster ora vale multiplier volte tanto (1 = finito).
signal boost_changed(monster: int, stat: MonsterData.Stat, multiplier: float)
## Sistema nuovo (stats_config.wide_scale): i valori di adesso delle dieci
## statistiche del mostro monster (indice = MonsterData.Stat; 50 = la media),
## con livelli, stadi e carte, senza i potenziamenti a tempo.
signal monster_values_changed(monster: int, values: PackedFloat32Array)

## Il mostro monster è andato sotto terra (underground = true) o è riemerso,
## nel punto position del mondo (talpa: movimento UNDERGROUND_EDGE e Trivella).
signal burrow_changed(monster: int, underground: bool, position: Vector2)
## La Tempesta di aghi del mostro monster è partita o si è allungata (Occhio
## del ciclone): durerà ancora seconds_left secondi di gioco. 0 = è finita.
signal needle_storm_changed(monster: int, seconds_left: float)
## Un mostro in corsa ha appena toccato terra dopo un saltello: per la polvere.
signal monster_stepped(position: Vector2)
## La Luce esca del mostro monster (movimento LURE_LIGHT, tartaruga allo
## stadio 3) si è accesa (active) o spenta, in center: per seconds secondi di
## gioco i nemici entro radius sono tirati verso di lei a pull_speed (i
## terrorizzati ne scappano). color: il colore della luce, per chi la disegna.
signal lure_changed(monster: int, active: bool, center: Vector2, radius: float, pull_speed: float, seconds: float, color: Color)
## Patto di reclutamento: il mostro dello slot monster se n'è andato e al suo
## posto c'è data, allo stadio 1, al livello level, con la passiva passive.
## Chi tiene qualcosa per slot (livelli, evoluzione, carte) riparte da zero
## per quello slot. Tecniche, nomi, sprite e passive nuove arrivano anche
## coi segnali di sempre (techniques_changed, monster_names_changed, ...),
## mandati prima di questo.
signal monster_replaced(monster: int, data: MonsterData, level: int, passive: PassiveData)
## Il mostro reclutato è comparso in campo, in position (dove stava l'élite
## purificato, o nella sua zona), e corre al suo posto.
signal monster_arrived(monster: int, position: Vector2)
## La medusa immortale (passo M18): chi salva il domatore se sta per morire,
## lo slot rescuer (-1 = nessuno), e con che quota degli HP massimi lo lascia.
## Se protegge un compagno (Angelo custode) è -1. Si manda all'inizio e quando cambia (stadio, passiva, squadra):
## così il domatore sa che c'è chi lo salva senza leggere la squadra.
signal tamer_rescue_changed(rescuer: int, hp_fraction: float)
## Il mostro monster ha salvato il domatore ed è tornato allo stadio stage
## (polipo): ricresce rifacendo le condizioni dell'evoluzione, che valgono
## regrowth volte tanto (0.5 = metà). Per l'Evoluzione e per l'obiettivo
## "tornare polipo" (Ebb Tide) del sistema Mosse.
signal tamer_saved(monster: int, stage: int, regrowth: float)
## Vita dei mostri (passo V6): la medusa pronta, arrivata a 0 HP, ha salvato
## sé stessa: è tornata polipo come quando salva il domatore, e ricresce allo
## stesso modo (lo ascolta l'Evoluzione, come tamer_saved). Non conta per
## l'obiettivo "tornare polipo per salvare il domatore".
signal self_saved(monster: int, stage: int, regrowth: float)
## Vita dei mostri (passo V3): vita massima di un mostro e che parte del danno
## tolgono la sua Difesa e la sua Difesa magica, coi suoi elementi (per
## debolezze e resistenze). Parte con la squadra e a ogni ricalcolo del
## mostro (livelli, carte, evoluzione, patto). Lo ascolta MonsterHealth.
signal monster_vitals_changed(monster: int, max_life: float, defense_cut: float, magic_cut: float, elements: Array[TypeData])

## Il contorno luminoso sta appena dietro lo sprite (unità, verso il fondo).
## Latch On: quanto spazio resta fra il mostro e chi tiene, e quanto può spostarsi il
## nemico prima che la presa si perda.
const LATCH_GAP: float = 0.35
const LATCH_REACH: float = 0.8
## Quanto è svelto chi il boss si tira in mano (unità al secondo).
const SEIZED_SPEED: float = 16.0
## Fin dove dal domatore lo scarabeo va a cercare chi brucia, camminando.
const FIRE_REACH: float = 16.0
## Bodyguard: quanto vicino al domatore sta il mostro, e quanto in fretta ci arriva.
const GUARD_GAP: float = 0.45
const GUARD_SPEED: float = 16.0
## Oltre questa distanza in un fotogramma il domatore non ha camminato: l'hanno spostato.
const STEP_JUMP: float = 2.0
const GLOW_BEHIND: float = -0.01
## Sotto questa distanza un punto di arrivo si considera raggiunto.
const ARRIVE_DISTANCE: float = 0.05
## Se non c'è nessun nemico a tiro, dopo quanti secondi riprova a cercarlo.
const RETRY_INTERVAL: float = 0.1
## Gli attacchi base che tirano proiettili: le rocce di una mappa li fermano.
const SHOT_KINDS: Array[MonsterData.BaseAttack] = [MonsterData.BaseAttack.BURST, MonsterData.BaseAttack.BOUNCING, MonsterData.BaseAttack.PROJECTILE]
## Quanto resta a terra la zavorra che si stacca da sé (Duro a cadere).
const SHED_SECONDS: float = 8.0
## PLANT: quanto resta lontano dagli angoli quando sceglie dove piantarsi
## (quota della lunghezza del lato).
const PLANT_SIDE_MARGIN: float = 0.15
# ZIGZAG nel Campo rotondo: quanto è ampio l'arco di ogni lato in cui sceglie dove andare.
const ROUND_EDGE_ANGLE: float = PI / 3.0
## All-Out: a che distanza dal domatore si raccolgono i mostri, e a che
## velocità ci corrono (unità al secondo).
const GATHER_DISTANCE: float = 1.0
const GATHER_SPEED: float = 45.0
## Quanto stanno larghi fra loro sull'arco attorno al posto dove corrono (radianti).
const RUSH_STEP: float = 0.8
## Con uno sprite, l'anello del secondo tipo sta a terra (altezza nella scala del mostro).
const RING_GROUND_HEIGHT: float = 0.1
## Gli sprite guardano verso dove va il mostro: la direzione cambia solo se in un
## frame si sposta in orizzontale di più di tanto (unità).
const FACING_MIN_STEP: float = 0.002
## Scia: se il mostro in un frame salta più lontano di tanti pezzi di scia
## (raccolta dell'All-Out, cambio di posto), la scia riparte da dove è senza
## disegnare il salto.
const TRAIL_MAX_JUMP_STEPS: float = 4.0
## Per trovare i nemici più vicini uno dopo l'altro (Spuntoni a grappolo,
## Occhio vigile) si salta chi è più vicino dell'ultimo trovato più tanto (unità).
const NEAREST_STEP: float = 0.001
## Tempesta di aghi: margine sui tempi degli aghi (secondi), perché l'ultimo
## non parta per un arrotondamento proprio quando la tempesta finisce.
const STORM_EPSILON: float = 0.0001
## Scritta "Liv. N!" quando un mostro sale di livello: quanti secondi reali
## resta, di quanto sale sopra lo sprite (unità), grandezza e colore.
const LEVEL_LABEL_SECONDS: float = 1.3
const LEVEL_LABEL_RISE: float = 1.2
const LEVEL_LABEL_FONT_SIZE: int = 56
const LEVEL_LABEL_PIXEL_SIZE: float = 0.012
const LEVEL_LABEL_OUTLINE: int = 16
## Sotto terra (UNDERGROUND_EDGE): il mostro va sotto quando in un frame si
## sposta nella sua zona di più di tanto (unità). Mentre è sotto lascia una
## striscia di terra smossa: un mucchietto ogni DIRT_STEP di strada, che
## sparisce in DIRT_SECONDS secondi di gioco; DIRT_RADIUS è il mucchietto,
## DIRT_HEAD quello sopra il mostro, DIRT_DARKEN quanto è più scura del colore
## dell'elemento. Solo da vedere.
const BURROW_MIN_STEP: float = 0.0005
const DIRT_STEP: float = 0.45
const DIRT_SECONDS: float = 0.7
const DIRT_RADIUS: float = 0.35
const DIRT_HEAD: float = 0.6
const DIRT_DARKEN: float = 0.3
const DIRT_SIDES: int = 10
## Chi ha le ossa e va a terra da sospeso scende a questa velocità (unità al secondo).
const FALL_SPEED: float = 2.5
## La bava di chi scivola: ogni quanta strada, e quanto è larga (unità).
const SLIME_STEP: float = 0.28
const SLIME_RADIUS: float = 0.24
## Attacco: lo scatto arriva in fondo dopo questa quota del tempo, poi torna piano.
## Quanto oltre il suo riquadro può arrivare l'ombra di un mostro, in unità.
const SHADOW_CULL_MARGIN: float = 6.0
const STRIKE_PEAK: float = 0.25
## In attesa di lanciare: quanti tremiti per ogni respiro.
const CHARGE_SHAKES: float = 9.0
## Ardore: mentre si spegne, ardor_changed parte ogni volta che è sceso di
## questa quota del massimo (non a ogni frame). Il bagliore sta appena davanti
## allo sprite (unità) e con poco ardore è grande così (quota del suo lato).
const ARDOR_SIGNAL_STEP: float = 0.02
const ARDOR_GLOW_FRONT: float = 0.02
const ARDOR_GLOW_MIN_SCALE: float = 0.5
## Battito: mentre cala, heartbeat_changed parte ogni volta che è sceso di
## questa quota del massimo. L'alone sta appena dietro lo sprite, con poco
## battito è grande così (quota del suo lato) e pulsa da HALO_SLOW_BEATS a
## HALO_FAST_BEATS volte al secondo reale (solo da vedere).
const HEARTBEAT_SIGNAL_STEP: float = 0.02
const HALO_BEHIND: float = -0.03
const HALO_MIN_SCALE: float = 0.6
const HALO_SLOW_BEATS: float = 1.5
const HALO_FAST_BEATS: float = 7.0
const HALO_PULSE: float = 0.12
## Carica sotto terra: mentre cresce, burrow_charge_changed parte ogni volta
## che è salita di questa quota del massimo. Il bagliore sta appena dietro lo
## sprite (unità) e con poca carica è grande così (quota del suo lato); il
## mucchio di terra schiarisce verso il colore del bagliore fino a questa
## quota (solo da vedere).
const BURROW_SIGNAL_STEP: float = 0.02
const BURROW_GLOW_BEHIND: float = -0.02
const BURROW_GLOW_MIN_SCALE: float = 0.5
const BURROW_MOUND_TINT: float = 0.6
## Medusa immortale: il bagliore di chi è pronta a salvare il domatore sta
## appena dietro lo sprite (unità), pulsa così tante volte al secondo (tempo
## reale) e di quanto cambia la sua forza pulsando (quota).
const RESCUE_GLOW_BEHIND: float = -0.025
const RESCUE_GLOW_BEATS: float = 0.6
const RESCUE_GLOW_PULSE: float = 0.35
## Fame: mentre sale, hunger_changed parte ogni volta che è salita di questa
## quota del massimo. Il bagliore sugli occhi sta appena davanti allo sprite
## (unità), con poca fame è grande così (quota del suo lato) e quando insegue
## pulsa di questa quota (solo da vedere). Mentre insegue si ferma a questa
## quota della distanza dei graffi dal bersaglio.
const HUNGER_SIGNAL_STEP: float = 0.02
const HUNGER_GLOW_FRONT: float = 0.025
const HUNGER_GLOW_MIN_SCALE: float = 0.4
const HUNGER_GLOW_PULSE: float = 0.3
## Sotto questa quota del massimo il bagliore della fame è spento.
const HUNGER_GLOW_MIN_SHARE: float = 0.05
const HUNT_STOP_SHARE: float = 0.5

## I mostri in squadra (tanti quanti ne porta la classe del domatore).
@export var monsters: Array[MonsterData] = []
## Se aspettare la schermata di scelta prima di preparare la squadra. Spento
## (scene di prova): usa subito i mostri scritti qui sopra.
@export var wait_for_choice: bool = false
## La scena segnaposto usata per disegnare ogni mostro.
@export var monster_scene: PackedScene
## Per inclinare gli sprite dei mostri come la camera (niente billboard).
@export var camera_config: CameraConfig
## Il proiettile dell'attacco base: da qui si legge la gittata.
@export var projectile_config: ProjectileConfig
## L'orda a cui chiedere qual è il nemico più vicino a un mostro.
@export var horde: Horde
## Le regole della coda delle tecniche.
@export var config: SquadConfig
## Come si muovono gli sprite (respiro, molleggio, attacco). Senza, restano fermi.
@export var anim_config: SpriteAnimConfig
## I frutti dell'attacco base. Vuoto = non se ne possono mangiare.
@export var fruit_config: FruitConfig
## Lo scheletro nella partita, per i mostri che ce l'hanno (bones_on_field). Vuoto = disegni interi.
@export var bones_config: FieldBonesConfig
## Ombre a terra e luce degli effetti sugli sprite. Senza, niente ombre.
@export var shade_config: SpriteShadeConfig
## Le colline (vuoto = tutto piatto).
@export var terrain: TerrainData
## La forma della mappa: i mostri stanno dentro la linea su cui ci si ferma e girano
## attorno agli ostacoli (vuoto = ovunque).
@export var map_shape: MapShape
## L'aspetto della mappa: come si vede la sagoma dei mostri coperti da terreno e rocce
## (vuoto = nessuna sagoma).
@export var map_look: MapLook
## Il contorno luminoso del mostro scelto in Focus. Vuoto: niente contorno.
@export var focus_glow: FocusGlowConfig
## Come le statistiche dei mostri (scala da 1 a 5) diventano moltiplicatori.
## Senza, tutte le statistiche valgono 1.
@export var stats_config: MonsterStatsConfig
## I numeri dei colpi legati (vuoto = spenti: la raffica di sempre).
@export var links_config: LinksConfig
## Gli incastri fra stati e tipi di mossa (vuoto = spenti).
@export var interlocks_config: InterlockConfig

var _silhouettes_shown: bool = true
var _views: Array[Node3D] = []
var _view_sprites: Array[Sprite3D] = []
var _offsets: PackedVector2Array = PackedVector2Array()  # posizione rispetto al domatore
var _world_positions: PackedVector2Array = PackedVector2Array()  # posizione nel mondo
var _waypoints: PackedVector2Array = PackedVector2Array()  # ZIGZAG: punto d'arrivo
var _heading_right: PackedByteArray = PackedByteArray()  # ZIGZAG: 1 = verso destra
var _loop_pos: PackedFloat32Array = PackedFloat32Array()  # PATROL_EDGE: strada fatta lungo l'anello
var _target_side: PackedInt32Array = PackedInt32Array()  # PATROL_EDGE: lato scelto
var _check_timer: PackedFloat32Array = PackedFloat32Array()  # PATROL_EDGE: secondi al prossimo controllo
var _attack_timer: PackedFloat32Array = PackedFloat32Array()  # secondi al prossimo attacco base
var _orbit_angle: PackedFloat32Array = PackedFloat32Array()  # ORBIT e SPIRAL: a che punto del giro è
var _spiral_t: PackedFloat32Array = PackedFloat32Array()  # SPIRAL: 0 = bordo dell'Attorno, 1 = bordo del Campo
var _spiral_outward: PackedByteArray = PackedByteArray()  # SPIRAL: 1 = si sta allargando
var _hop_left: PackedFloat32Array = PackedFloat32Array()  # HOP_BESIDE: secondi che restano del balzo
var _stage: PackedInt32Array = PackedInt32Array()  # stadio in cui è il mostro (0 = il primo)
# Passive: quella attiva di ogni mostro (vuota = nessuna), quelle scelte prima
# che la squadra sia pronta, e i loro contatori.
var _passives: Array[PassiveData] = []
var _chosen_passives: Array[PassiveData] = []
var _passive_timer: PackedFloat32Array = PackedFloat32Array()  # Guscio a punte: secondi al prossimo colpo
var _things: int = 0  # cose della squadra sul campo (things_counted)
var _hits_left: PackedInt32Array = PackedInt32Array()  # BURST e CLAWS: colpi che restano dell'attacco in corso
var _hit_timer: PackedFloat32Array = PackedFloat32Array()  # BURST e CLAWS: secondi al prossimo colpo
var _trail_anchor: PackedVector2Array = PackedVector2Array()  # TRAIL: dove comincia il pezzo di scia in corso
var _battery: PackedInt32Array = PackedInt32Array()  # carica della batteria (attacchi lanciati)
var _ardor: PackedFloat32Array = PackedFloat32Array()  # ardore (furetto): quanto è acceso
var _ardor_idle: PackedFloat32Array = PackedFloat32Array()  # secondi di gioco da quando è cresciuto l'ultima volta
var _ardor_shown: PackedFloat32Array = PackedFloat32Array()  # l'ultimo valore mandato con ardor_changed
var _ardor_glows: Array[MeshInstance3D] = []  # il bagliore sulla maschera (uno per mostro, vuoto se non c'è)
var _heartbeat: PackedFloat32Array = PackedFloat32Array()  # battito (colibrì): quanto batte
## Wing Frenzy: secondi di gioco in cui il battito resta al massimo.
## Latch On: secondi per cui terrà il nemico appena arrivato, e dove lo tiene.
var _latch_left: PackedFloat32Array = PackedFloat32Array()
## Quanto il mostro resterà dov'è arrivato, finito lo scatto (stays_seconds).
var _stay_left: Dictionary[int, float] = {}
## Bodyguard: secondi di gioco che ogni mostro passa ancora attaccato al domatore.
var _bodyguard: Dictionary[int, float] = {}
var _latch_at: PackedVector2Array = PackedVector2Array()
var _heartbeat_hold: PackedFloat32Array = PackedFloat32Array()
# Quanto i corrotti battuti hanno già allungato il potenziamento di ogni mossa.
var _harvested: Dictionary[TechniqueData, float] = {}
## Secondi di gioco dall'ultimo colpo preso dal domatore (Riposte).
var _since_tamer_hit: float = INF
## Dove sono i nemici terrorizzati (Ravage).
var _prey: PackedVector2Array = PackedVector2Array()
var _heartbeat_idle: PackedFloat32Array = PackedFloat32Array()  # secondi di gioco dall'ultimo ago a segno
var _heartbeat_shown: PackedFloat32Array = PackedFloat32Array()  # l'ultimo valore mandato con heartbeat_changed
var _heartbeat_at_max: PackedFloat32Array = PackedFloat32Array()  # secondi al massimo non ancora contati (sotto 1)
var _heartbeat_halos: Array[MeshInstance3D] = []  # l'alone attorno al mostro (uno per mostro, vuoto se non c'è)
var _halo_phase: PackedFloat32Array = PackedFloat32Array()  # a che punto è il battito dell'alone (giri)
var _level: PackedInt32Array = PackedInt32Array()  # livello del mostro (1 = il primo)
# Crescita data dalle carte statistica: una voce per mostro e statistica
# (indice mostro * 6 + statistica), 0.1 = +10%. Si somma alla crescita per livello.
var _card_growth: PackedFloat32Array = PackedFloat32Array()
# Sistema nuovo: i punti presi coi livelli (mostro x statistica), e le strade
# scelte alle evoluzioni ({stadio: GrowthPathData}, uno per mostro). Restano
# anche se la medusa torna polipo.
var _level_points: PackedFloat32Array = PackedFloat32Array()
var _paths: Array[Dictionary] = []
var _cards_staged: bool = false
var _level_labels: Array[Label3D] = []  # la scritta "Liv. N!" sopra ogni mostro
var _level_label_left: PackedFloat32Array = PackedFloat32Array()  # secondi reali che restano
# Animazione degli sprite, tutta in secondi di gioco.
var _breath_time: PackedFloat32Array = PackedFloat32Array()  # a che punto del respiro è
var _hop_phase: PackedFloat32Array = PackedFloat32Array()  # a che punto del saltello è (0-1)
var _move_blend: PackedFloat32Array = PackedFloat32Array()  # 0 = fermo, 1 = in cammino
var _pop_left: PackedFloat32Array = PackedFloat32Array()  # secondi che restano del gonfiarsi d'attacco
var _lunge_dir: PackedVector2Array = PackedVector2Array()  # verso dove scatta attaccando (zero = salta sul posto)
var _bob_time: PackedFloat32Array = PackedFloat32Array()  # chi fluttua: a che punto dell'ondeggiata è
var _lean: PackedFloat32Array = PackedFloat32Array()  # quanto è piegato di lato adesso (segue la corsa)

# Le tecniche di tutta la squadra, in fila: prima quelle del primo mostro, ecc.
# Sono quelle "in campo", con le statistiche del mostro già applicate: le
# ricevono mira, ruota, HUD e combattimento, così quello che si vede in Focus
# è quello che succede.
var _techniques: Array[TechniqueData] = []
# Le stesse tecniche senza statistiche: copie per questa run su cui lavorano le
# carte di level-up. Da qui si ricalcolano quelle in campo (_refresh_technique).
var _technique_bases: Array[TechniqueData] = []
var _technique_owner: PackedInt32Array = PackedInt32Array()  # indice del mostro che la possiede
var _technique_sources: Array[TechniqueData] = []  # i file da cui vengono le copie, nello stesso ordine
var _technique_signature: PackedByteArray = PackedByteArray()  # 1 = firma: l'ultima che resta non si toglie
# I potenziamenti presi da ogni tecnica (chiave del tipo -> volte), nello
# stesso ordine. Valgono sulla copia base: vedi _apply_upgrade.
var _technique_upgrades: Array[Dictionary] = []
# La gemma di ogni tecnica (null = nessuna), nello stesso ordine: segue la
# mossa come i potenziamenti, e si perde con lei.
var _technique_gems: Array[MoveGemData] = []
var _cooldown_left: PackedFloat32Array = PackedFloat32Array()  # secondi di gioco alla prossima
# Colpo singolo forte, Finale (passo M20): le copie in campo lanciate da
# poco che, se il loro colpo uccide, si ricaricano prima (una volta per lancio).
var _kill_recharge_armed: Dictionary = {}
# Passo M26, Overclock: quante delle prossime tecniche si ricaricano subito e
# per quanti secondi di gioco resta armato.
var _overclock_charges: int = 0
var _overclock_left: float = 0.0
var _overclock_share: float = 0.5
# Le seconde volte in arrivo: [secondi, tecnica, i suoi dati, a, b, quanto vale, mostro].
var _seconds_due: Array[Array] = []
const SECOND_TIME_SECONDS: float = 0.35
## E per quanto si guarda la seconda volta, da quando arriva, prima della mossa dopo.
const SECOND_SEEN_SECONDS: float = 0.45
# I posti delle mosse (MOSSE.md, sezione 5): ogni mostro tiene al massimo
# config.move_slots mosse dell'elenco qui sopra. Le firme hanno il loro posto e
# non si tolgono; le altre sono di catalogo. Le mosse d'inizio scelte prima
# dell'avvio (set_start_moves), per slot del mostro: Array[TechniqueData].
var _chosen_start_moves: Dictionary = {}
# Firma coi posti pieni: le mosse di catalogo che il giocatore ha scelto di
# togliere per le firme in arrivo (dalla schermata dell'evoluzione, M6).
# Slot -> Array di [firma, mossa da togliere].
var _signature_drops: Dictionary = {}

# La raffica in corso (per le alterazioni di Raffica): le tecniche che ne fanno
# parte, partite e in coda, e quante ne sono già partite. Si prende dalla
# coda quando il Focus si chiude; si svuota quando parte l'ultima.
var _burst_slots: PackedInt32Array = PackedInt32Array()
var _burst_launched: int = 0
var _launch_held: bool = false  # il Tempo tiene fermo il colpo dopo
# Colpi legati: le mosse della raffica già partite davvero (chi è uscito dalla
# coda non c'è) con la loro gemma, i nemici legati adesso, e i secondi di gioco
# che mancano prima che possa partire la prossima (LinkShot.wait_seconds).
var _shot_moves: Array[TechniqueData] = []
var _shot_gems: Array[MoveGemData] = []
var _linked: int = 0
var _landing_wait: float = 0.0
## Inseguimenti e rotolate colpiscono ancora dopo il primo colpo: la mossa dopo aspetta finché vanno avanti, al più
## per questi secondi di gioco dopo l'arrivo, così la telecamera li fa vedere.
const SHOW_MOST: float = 1.5
var _show_left: float = 0.0

# La coda: tre array con lo stesso ordine, dalla prima che partirà all'ultima.
var _queue_slots: PackedInt32Array = PackedInt32Array()
var _queue_a: PackedVector2Array = PackedVector2Array()
var _queue_b: PackedVector2Array = PackedVector2Array()
# Da dove era stata mirata ognuna (Battistrada, Imboscata; INF = da dove sta il mostro).
var _queue_from: PackedVector2Array = PackedVector2Array()
# Le passive nella partita, un pezzo della Squadra.
var _inborn: SquadPassives = SquadPassives.new(self)
# I frutti che cambiano l'attacco base.
var _fruits: SquadFruits = SquadFruits.new(self)
# Le mosse a due scheletri.
var _mixed: SquadMixed = SquadMixed.new(self)
var _cards: SquadCards = SquadCards.new(self)
var _gauges: SquadGauges = SquadGauges.new(self)
var _charges: SquadCharges = SquadCharges.new(self)
## Da quante branchie in meno Gill Tide conta per Ebb Tide.
const LOW_GILLS: int = 4
var _scraps: SquadScraps = SquadScraps.new(self)
var _hunt: SquadHunt = SquadHunt.new(self)
var _eyes: SquadEyes = SquadEyes.new(self)
var _antlers: SquadAntlers = SquadAntlers.new(self)
var _crowd: SquadCrowd = SquadCrowd.new(self)
var _prints: SquadPrints = SquadPrints.new(self)
var _lobs: SquadLobs = SquadLobs.new(self)
var _fear: SquadFear = SquadFear.new(self)
var _scent: SquadScent = SquadScent.new(self)
var _nest: SquadNest = SquadNest.new(self)
var _shoal: SquadShoal = SquadShoal.new(self)
var _quills: SquadQuills = SquadQuills.new(self)
var _light: SquadLight = SquadLight.new(self)
var _sprint: SquadSprint = SquadSprint.new(self)
var _calm: SquadCalm = SquadCalm.new(self)
var _trophies: SquadTrophies = SquadTrophies.new(self)
var _cocoons: SquadCocoons = SquadCocoons.new(self)
var _streak: SquadStreak = SquadStreak.new(self)
var _bubbles: SquadBubbles = SquadBubbles.new(self)
var _stones: SquadStones = SquadStones.new(self)
var _decoy: SquadDecoy = SquadDecoy.new(self)
var _kids: SquadKids = SquadKids.new(self)
var _wakes: SquadWakes = SquadWakes.new(self)
var _wires: SquadWires = SquadWires.new(self)
var _plates: SquadPlates = SquadPlates.new(self)
var _holes: SquadHoles = SquadHoles.new(self)
var _pieces: SquadPieces = SquadPieces.new(self)
var _pouch: SquadPouch = SquadPouch.new(self)
var _bell: SquadBell = SquadBell.new(self)
var _tide: SquadTide = SquadTide.new(self)
var _castle: SquadCastle = SquadCastle.new(self)
var _hopper: SquadHopper = SquadHopper.new(self)
var _pearl: SquadPearl = SquadPearl.new(self)
var _poles: SquadPoles = SquadPoles.new(self)
var _mouths: SquadMouths = SquadMouths.new(self)
## Quello che c'è da vedere dell'undicesimo gruppo.
var sights: SquadSights = SquadSights.new()
## E quello delle linee del dodicesimo gruppo.
var glimpses: SquadGlimpses = SquadGlimpses.new()
var _signs: SignView
## Compagnone sta passando un potenziamento: non si passa due volte.
var _sharing: bool = false
var _riddles: SquadRiddles = SquadRiddles.new(self)
var _focus_active: bool = false
var _run_over: bool = false
var _launch_timer: float = 0.0
# Mostri fermi perché hanno una tecnica in coda: 1 = fermo, e dove (nel mondo).
var _held: PackedByteArray = PackedByteArray()
var _hold_position: PackedVector2Array = PackedVector2Array()
# Mostri che stanno percorrendo la linea di uno scatto: fin dove e a che velocità.
var _dashing: PackedByteArray = PackedByteArray()
var _dash_target: PackedVector2Array = PackedVector2Array()
var _dash_speed: PackedFloat32Array = PackedFloat32Array()
# 1 = lo scatto passa sopra o sotto gli ostacoli della mappa (balzo, scavo, Riposte).
var _carried_dash: PackedByteArray = PackedByteArray()
# Balzi (LEAP_AND_BURN): da dove è partito e quanto in alto arriva (0 = scatto
# a terra), e di quanto è sollevato adesso lo sprite.
var _leap_from: PackedVector2Array = PackedVector2Array()
var _leap_height: PackedFloat32Array = PackedFloat32Array()
var _leap_lift: PackedFloat32Array = PackedFloat32Array()
# L'arco del balzo in corso, deciso alla partenza (_begin_arc): cosa ha da scavalcare
# (LeapArc.plan; vuoto = l'arco di sempre).
var _arcs: Array[PackedFloat32Array] = []
# Sotto terra (talpa): 1 = è sotto; 1 = lo scatto in corso è sotto terra
# (Trivella); secondi che resta ancora fuori, fermo, dopo la Trivella.
var _underground: PackedByteArray = PackedByteArray()
var _burrow_dash: PackedByteArray = PackedByteArray()
var _surface_left: PackedFloat32Array = PackedFloat32Array()
# Sotto e sopra (talpa): la carica sotto terra, l'ultimo valore mandato con
# burrow_charge_changed, 1 = questa carica piena è già uscita una volta
# (obiettivo di Ground Pound), secondi che resta ancora fuori, ferma, dopo lo
# Spuntone che l'ha fatta uscire, e il bagliore dietro lo sprite.
var _burrow_charge: PackedFloat32Array = PackedFloat32Array()
var _burrow_charge_shown: PackedFloat32Array = PackedFloat32Array()
var _burrow_full_counted: PackedByteArray = PackedByteArray()
var _emerge_left: PackedFloat32Array = PackedFloat32Array()
var _burrow_glows: Array[MeshInstance3D] = []
# Medusa immortale: il bagliore di chi può salvare il domatore (uno per
# mostro, vuoto se non c'è), a che punto è il suo pulsare (giri) e l'ultimo
# tamer_rescue_changed mandato ([soccorritore, quota di HP]).
var _rescue_glows: Array[MeshInstance3D] = []
var _rescue_glow_phase: float = 0.0
var _rescue_sent: Array = []
var _hunger: PackedFloat32Array = PackedFloat32Array()  # fame (tasso): quanta
var _hunger_shown: PackedFloat32Array = PackedFloat32Array()  # l'ultimo valore mandato con hunger_changed
var _hunting: PackedByteArray = PackedByteArray()  # 1 = molto affamato: insegue i non corrotti
var _hunt_target: PackedVector2Array = PackedVector2Array()  # dove è il suo bersaglio (dall'orda; infinito = nessuno)
var _hunters_sent: bool = false  # l'ultimo hunters_changed aveva qualcuno
var _hunger_glows: Array[MeshInstance3D] = []  # il bagliore sugli occhi (uno per mostro, vuoto se non c'è)
var _hunger_phase: float = 0.0  # a che punto è la pulsazione del bagliore (giri)
# La terra smossa: mucchietti a terra. Ogni voce: [punto, secondi rimasti, colore].
var _dirt: Array = []
var _dirt_anchor: PackedVector2Array = PackedVector2Array()  # dove è stato posato l'ultimo
var _dirt_mesh: ImmediateMesh = ImmediateMesh.new()
# Le zolle di chi va mezzo sepolto, e quante ne deve ancora sollevare ognuno.
var _clods: DigClods = DigClods.new()
var _clods_due: PackedFloat32Array = PackedFloat32Array()
var _dirt_clock: float = 0.0
var _slime_born: Dictionary[int, float] = {}
var _dug: PackedFloat32Array = PackedFloat32Array()
# In formazione (colibrì): 1 = lo scatto in corso è quello della passiva, e
# all'arrivo parte la Raffica.
var _formation: PackedByteArray = PackedByteArray()
# Needlestorm (NEEDLE_STORM) in corso. Ogni voce: [mostro, slot della
# tecnica, secondi passati, secondi che dura in tutto, secondi fra due aghi,
# aghi già fatti partire (o saltati), dove cercare il nemico del prossimo ago
# (il centro mirato, poi dov'era il nemico dell'ago prima), non più usato
# (erano le uccisioni di Occhio del ciclone, tolto col passo M13), centro mirato].
var _storms: Array = []
## Vita dei mostri (passo V5): chi è a terra (KO) e dove è caduto. A terra il
## mostro resta lì, steso e scuro, non attacca e non si muove.
var _down: PackedByteArray = PackedByteArray()
var _down_at: PackedVector2Array = PackedVector2Array()
# Potenziamenti a tempo. Ogni voce: [mostro potenziato, slot della tecnica che
# lo dà (-1 = una passiva), statistica, moltiplicatore, secondi di gioco
# rimasti, quante volte più in fretta scorrono le sue ricariche (1 = come
# sempre), mostro che lo dà]. Le tecniche STAT_BOOST (oggi nessuna)
# potenziano il loro mostro; SQUAD_BOOST (Quick Charge, Second Wind) tutta la squadra;
# Carica condivisa e Occhio della tempesta gli altri mostri (Occhio della
# tempesta senza scadenza: secondi INF, finché la batteria resta piena).
var _boosts: Array = []
# SIT_BESIDE (lemure seduto): 1 = sta facendo il balzo per raggiungere il
# domatore, da dove a dove.
var _sit_leap: PackedByteArray = PackedByteArray()
var _sit_from: PackedVector2Array = PackedVector2Array()
var _sit_to: PackedVector2Array = PackedVector2Array()
# Ostacoli della mappa: da quanti secondi di gioco il mostro è lontano dal suo
# posto; 1 = lo sta raggiungendo con un salto, da dove a dove e quanta strada ha
# già fatto. E dov'era il domatore al fotogramma prima.
var _away_seconds: PackedFloat32Array = PackedFloat32Array()
var _obstacle_leap: PackedByteArray = PackedByteArray()
var _obstacle_leap_from: PackedVector2Array = PackedVector2Array()
var _obstacle_leap_to: PackedVector2Array = PackedVector2Array()
var _obstacle_leap_done: PackedFloat32Array = PackedFloat32Array()
var _tamer_before: Vector2 = Vector2.ZERO
# LURE_LIGHT (tartaruga, Luce esca): secondi di gioco che restano alla luce
# accesa (0 = spenta) e dove si è fermata ad accenderla. Il cammino fra una
# luce e l'altra lo conta _check_timer.
var _lure_left: PackedFloat32Array = PackedFloat32Array()
var _lure_center: PackedVector2Array = PackedVector2Array()
# Patto: il mostro reclutato aspetta, invisibile e fermo, che l'élite finisca
# di purificarsi (1 = aspetta), al massimo per tanti secondi di gioco.
var _arriving: PackedByteArray = PackedByteArray()
var _arrive_left: PackedFloat32Array = PackedFloat32Array()
# numero dell'élite del patto -> slot del mostro che arriverà al suo posto.
var _arrivals: Dictionary = {}
# numero dell'élite del patto -> le mosse d'inizio scelte per il reclutato
# (Array[TechniqueData], dalla pagina delle mosse del patto: M30).
var _recruit_moves: Dictionary = {}
# Numero dell'élite -> la passiva scelta, se di lui la si sceglie (la creatura rara).
var _recruit_passives: Dictionary[int, PassiveData] = {}
# Il danno dei mostri con la classe scelta (ClassData.monster_damage_multiplier).
var _class_damage: float = 1.0
# La riserva (R3): chi è in campo, posto per posto (vuoto = tutti). Chi è fuori
# tiene tutto (livello, mosse, carte, ricariche ferme) ma non si vede, non
# combatte e la sua passiva è spenta.
var _team: PackedInt32Array = PackedInt32Array()
# Il mostro in più che sta entrando in squadra in questo momento (-1 = nessuno).
var _joining: int = -1

var _sim_speed: float = 1.0
var _tamer_pos: Vector2 = Vector2.ZERO
# Ombre a terra e luce degli effetti (shade_config).
var _shadows: Array[MeshInstance3D] = []
# Il corpo a ossa di ogni mostro (null = si muove il disegno intero), e quota di vita di ognuno.
var _bones: Array[FieldBones] = []
var _bones_shown: bool = true
var _life_shares: PackedFloat32Array = PackedFloat32Array()
# Contorno luminoso (Focus): una sagoma dietro ogni sprite, accesa solo sul
# mostro in risalto. _glow_amount va da 0 a 1 a tempo reale.
var _glows: Array[MeshInstance3D] = []
var _glow_amount: PackedFloat32Array = PackedFloat32Array()
# Secondi veri in cui resta acceso il contorno di chi ha appena lanciato (raffica).
var _shot_glow_left: PackedFloat32Array = PackedFloat32Array()
var _glow_time: float = 0.0
var _spotlight: int = -1
var _light_spots: PackedVector3Array = PackedVector3Array()
var _light_glows: PackedVector3Array = PackedVector3Array()
var _lit: bool = false  # c'è una luce accesa (o va spenta al prossimo giro)
var _camera_tilt: float = -1.0  # inclinazione della camera; -1 = quella della vista classica
var _camera_turn: float = 0.0  # gradi a destra o sinistra (Focus e raffica)
var _screen_right: Vector2 = Vector2.RIGHT  # la destra dello schermo, sul terreno

# Forme delle zone, ricevute dal sistema delle zone.
var _is_set_up: bool = false
var _gather_left: float = 0.0  # secondi di gioco in cui la squadra resta raccolta al centro
var _layout_ready: bool = false
var _needs_placement: bool = false
var _around_radius: float = 0.0
var _field: PackedVector2Array = PackedVector2Array()
var _loop: PackedVector2Array = PackedVector2Array()  # linea al centro della fascia del Perimetro
var _loop_starts: PackedFloat32Array = PackedFloat32Array()  # distanza a cui inizia ogni lato
var _loop_length: float = 0.0
var _side_steps: int = 1  # quanti pezzi dell'anello fanno un lato (1 = zone a forma di schermo)
var _round_field: float = 0.0  # raggio del Campo rotondo (0 = a forma di schermo)

# Dove sono i nemici, ricevuto dall'orda.
var _has_enemies: bool = false
var _nearest_enemy: Vector2 = Vector2.ZERO
var _side_counts: PackedInt32Array = PackedInt32Array([0, 0, 0, 0])
var _strongest_enemy: Vector2 = Vector2(INF, INF)
var _densest_group: Vector2 = Vector2(INF, INF)


func _ready() -> void:
	_clods.config = bones_config
	_clods.terrain = terrain
	add_child(_clods)
	# La terra smossa dei mostri sotto terra, disegnata a terra.
	var dirt_view: MeshInstance3D = MeshInstance3D.new()
	dirt_view.name = "Dirt"
	dirt_view.mesh = _dirt_mesh
	dirt_view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var dirt_material: StandardMaterial3D = StandardMaterial3D.new()
	dirt_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dirt_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dirt_material.vertex_color_use_as_albedo = true
	dirt_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	dirt_view.material_override = dirt_material
	add_child(dirt_view)
	if not wait_for_choice:
		_setup()


## Da collegare al segnale passives_chosen della schermata di scelta, che
## arriva prima di squad_chosen: la passiva scelta per ogni mostro, nello
## stesso ordine della squadra.
func on_passives_chosen(passives: Array[PassiveData]) -> void:
	if _is_set_up:
		return
	_chosen_passives = passives


## Da collegare al segnale start_moves_chosen della schermata di scelta, che
## arriva prima di squad_chosen: le mosse d'inizio scelte per ogni mostro
## (un Array[TechniqueData] per mostro, nello stesso ordine della squadra).
## Si usano a inizio run insieme alle firme dello stadio 1 (set_start_moves).
func on_start_moves_chosen(moves: Array) -> void:
	if _is_set_up:
		return
	for i: int in moves.size():
		var list: Array[TechniqueData] = []
		list.assign(moves[i])
		set_start_moves(i, list)


## Cambia la passiva attiva del mostro monster a run in corso (null = nessuna).
## Ne ha una sola, per tutta la partita: il gioco la dà all'inizio o col patto,
## e poi non la cambia. Qui la cambiano le prove.
func set_passive(monster: int, passive: PassiveData) -> void:
	if not _is_set_up or monster < 0 or monster >= monsters.size():
		return
	var old: PassiveData = _passives[monster]
	_passives[monster] = passive
	_passive_timer[monster] = 0.0
	# Occhio della tempesta tolto con la batteria piena: si svuota, e gli altri mostri
	# non attaccano più in fretta.
	var data: MonsterData = monsters[monster]
	if _has_effect(old, PassiveData.Effect.STORM_EYE) and not _has_effect(passive, PassiveData.Effect.STORM_EYE) and data.battery_sparks > 0 and _battery[monster] >= data.battery_sparks:
		_battery[monster] = 0
		battery_changed.emit(monster, 0, data.battery_sparks)
	if _has_effect(old, PassiveData.Effect.STORM_EYE) and not _has_effect(passive, PassiveData.Effect.STORM_EYE):
		_end_storm_eye(monster)
	passives_changed.emit(_passives)
	_inborn.refresh()


# Debug: Maiusc+P dà a ogni mostro la passiva dopo (prima, seconda, nascosta); quali, nel
# pannello Output e nella pagina Squadra della pausa.
func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.is_action_pressed(&"debug_passives") and (event as InputEventKey).shift_pressed) or not _is_set_up or _run_over:
		return
	for monster: int in monsters.size():
		var all: Array[PassiveData] = monsters[monster].all_passives()
		if all.is_empty():
			continue
		set_passive(monster, all[(all.find(_passives[monster]) + 1) % all.size()])
		print("Passiva di %s: %s" % [monsters[monster].name_at(_stage[monster]), _passives[monster].display_name])


## Da collegare al segnale class_chosen della schermata di scelta, che arriva
## prima di squad_chosen: quanto danno fa ogni mostro con questa classe
## (docs/PIANO_RISERVA.md, R1).
func on_class_chosen(tamer_class: ClassData) -> void:
	_class_damage = tamer_class.monster_damage_multiplier
	if not _is_set_up:
		return
	for i: int in monsters.size():
		_refresh_monster(i)
	_emit_base_damages()


## Da collegare al segnale squad_chosen della schermata di scelta: la squadra
## diventa quella scelta dal giocatore.
func on_squad_chosen(chosen: Array[MonsterData]) -> void:
	if _is_set_up:
		return
	monsters = chosen
	_setup()


## Le mosse d'inizio del mostro monster (lo slot): quelle scelte dal giocatore
## nel gruppo d'inizio (piano delle mosse, M5; il patto, M30). Prima che la
## squadra parta si ricordano e si usano a inizio run, insieme alle firme dello
## stadio 1; dopo, prendono il posto delle mosse di catalogo che il mostro ha
## (le firme restano). Ne entrano al massimo quante stanno nei posti lasciati
## liberi dalle firme; doppioni e mosse che il mostro ha già si saltano.
## Senza questa chiamata il mostro parte con le prime del suo gruppo d'inizio
## che hanno un file (MonsterData.first_start_moves).
func set_start_moves(monster: int, moves: Array[TechniqueData]) -> void:
	if monster < 0:
		return
	var list: Array[TechniqueData] = moves.duplicate()
	_chosen_start_moves[monster] = list
	if not _is_set_up or monster >= monsters.size():
		return
	var drop: PackedByteArray = PackedByteArray()
	drop.resize(_techniques.size())
	for slot: int in _techniques.size():
		drop[slot] = 1 if _technique_owner[slot] == monster and _technique_signature[slot] == 0 else 0
	_drop_slots(drop)
	_add_catalog_moves(monster, list)
	_refresh_monster(monster)
	techniques_changed.emit(_techniques, _technique_owners(), _technique_owner)
	_emit_upgrades()
	technique_cooldowns_changed.emit(_cooldown_left)


## Da collegare al segnale move_learned del sistema Mosse (piano delle mosse,
## M6): il mostro monster impara move. Con replaced vuoto va in un posto
## libero, in fondo all'elenco (coi posti pieni non succede niente); se no
## prende il posto della mossa replaced (mai l'ultima firma), nello stesso posto: la vecchia se ne va con carte e ricarica, e se era in coda
## esce dalla coda (il Focus torna, vedi _replace_slot). Una mossa che il
## mostro ha già non entra due volte.
func on_move_learned(monster: int, move: TechniqueData, replaced: TechniqueData) -> void:
	if not _is_set_up or monster < 0 or monster >= monsters.size() or move == null or _has_move(monster, move):
		return
	if replaced == null:
		if _move_count(monster) >= _slot_limit():
			return
		_add_technique(monster, move, monsters[monster].is_signature(move))
	else:
		var slot: int = _slot_of(monster, replaced)
		if slot == -1 or not monsters[monster].can_leave(replaced, moves_of(monster), move):
			return
		_replace_slot(slot, move, monsters[monster].is_signature(move))
	_refresh_monster(monster)
	techniques_changed.emit(_techniques, _technique_owners(), _technique_owner)
	_emit_upgrades()
	technique_cooldowns_changed.emit(_cooldown_left)


## Da collegare al segnale signature_drop_picked della schermata
## dell'evoluzione: quando la firma signature arriverà al mostro monster coi
## posti pieni, prenderà il posto della mossa dropped (scelta dal giocatore, anche la
## firma di prima) invece dell'ultima di catalogo. dropped uguale alla firma stessa = non
## entra: si tengono quelle che ci sono. Vale per la prossima evoluzione.
func on_signature_drop_chosen(monster: int, signature: TechniqueData, dropped: TechniqueData) -> void:
	if monster < 0 or signature == null or dropped == null:
		return
	if not _signature_drops.has(monster):
		_signature_drops[monster] = []
	(_signature_drops[monster] as Array).append([signature, dropped])


## Le mosse che il mostro monster ha nei suoi posti, nell'ordine dell'elenco:
## i file, non le copie (per le prove e le schermate).
func moves_of(monster: int) -> Array[TechniqueData]:
	var list: Array[TechniqueData] = []
	for slot: int in _techniques.size():
		if _technique_owner[slot] == monster:
			list.append(_technique_sources[slot])
	return list


## Le firme fra le mosse del mostro monster (i file, nell'ordine dell'elenco).
func signatures_of(monster: int) -> Array[TechniqueData]:
	var list: Array[TechniqueData] = []
	for slot: int in _techniques.size():
		if _technique_owner[slot] == monster and _technique_signature[slot] == 1:
			list.append(_technique_sources[slot])
	return list


# Un posto per mostro in tutti gli elenchi (chi c'era tiene i suoi valori).
func _resize_memory(count: int) -> void:
	_offsets.resize(count)
	_world_positions.resize(count)
	_waypoints.resize(count)
	_heading_right.resize(count)
	_loop_pos.resize(count)
	_target_side.resize(count)
	_check_timer.resize(count)
	_attack_timer.resize(count)
	_orbit_angle.resize(count)
	_spiral_t.resize(count)
	_spiral_outward.resize(count)
	_hop_left.resize(count)
	_stage.resize(count)
	_passives.resize(count)
	_passive_timer.resize(count)
	_hits_left.resize(count)
	_hit_timer.resize(count)
	_trail_anchor.resize(count)
	_battery.resize(count)
	_ardor.resize(count)
	_ardor_idle.resize(count)
	_ardor_shown.resize(count)
	_ardor_glows.resize(count)
	_heartbeat.resize(count)
	_heartbeat_idle.resize(count)
	_heartbeat_hold.resize(count)
	_latch_left.resize(count)
	_latch_at.resize(count)
	_heartbeat_shown.resize(count)
	_heartbeat_at_max.resize(count)
	_heartbeat_halos.resize(count)
	_halo_phase.resize(count)
	_level.resize(count)
	_card_growth.resize(count * MonsterData.STAT_NAMES.size())
	_level_points.resize(count * MonsterData.STAT_NAMES.size())
	_paths.resize(count)
	_level_label_left.resize(count)
	_breath_time.resize(count)
	_hop_phase.resize(count)
	_move_blend.resize(count)
	_pop_left.resize(count)
	_lunge_dir.resize(count)
	_lean.resize(count)
	_bob_time.resize(count)
	_held.resize(count)
	_hold_position.resize(count)
	_dashing.resize(count)
	_dash_target.resize(count)
	_dash_speed.resize(count)
	_carried_dash.resize(count)
	_leap_from.resize(count)
	_leap_height.resize(count)
	_leap_lift.resize(count)
	_arcs.resize(count)
	_underground.resize(count)
	_burrow_dash.resize(count)
	_surface_left.resize(count)
	_burrow_charge.resize(count)
	_burrow_charge_shown.resize(count)
	_burrow_full_counted.resize(count)
	_emerge_left.resize(count)
	_burrow_glows.resize(count)
	_rescue_glows.resize(count)
	_hunger.resize(count)
	_hunger_shown.resize(count)
	_hunting.resize(count)
	_hunt_target.resize(count)
	_hunger_glows.resize(count)
	_formation.resize(count)
	_sit_leap.resize(count)
	_sit_from.resize(count)
	_sit_to.resize(count)
	_away_seconds.resize(count)
	_obstacle_leap.resize(count)
	_obstacle_leap_from.resize(count)
	_obstacle_leap_to.resize(count)
	_obstacle_leap_done.resize(count)
	_lure_left.resize(count)
	_lure_center.resize(count)
	_dirt_anchor.resize(count)
	_clods_due.resize(count)
	_dug.resize(count)
	_arriving.resize(count)
	_arrive_left.resize(count)


# Prepara mostri, tecniche e memoria per la squadra che c'è in monsters.
func _setup() -> void:
	var count: int = monsters.size()
	_resize_memory(count)
	if _has_roof():
		map_shape.roofs()  # si leggono adesso, non al primo balzo
	# Oggi tutti partono dallo stadio 1; l'evoluzione (passo 25) userà set_stage.
	_stage.fill(0)
	for i: int in count:
		_passives[i] = _chosen_passives[i] if i < _chosen_passives.size() else null
	_passive_timer.fill(0.0)
	_hits_left.fill(0)
	_trail_anchor.fill(Vector2(INF, INF))
	_battery.fill(0)
	_ardor.fill(0.0)
	_ardor_idle.fill(0.0)
	_ardor_shown.fill(0.0)
	_heartbeat.fill(0.0)
	_heartbeat_idle.fill(0.0)
	_heartbeat_hold.fill(0.0)
	_latch_left.fill(0.0)
	_latch_at.fill(Vector2.INF)
	_since_tamer_hit = INF
	_heartbeat_shown.fill(0.0)
	_heartbeat_at_max.fill(0.0)
	_halo_phase.fill(0.0)
	_level.fill(1)
	_card_growth.fill(0.0)
	_level_points.fill(0.0)
	for i: int in count:
		_paths[i] = {}
	_level_label_left.fill(0.0)
	for i: int in count:
		# Sfasati: i mostri non respirano all'unisono.
		_breath_time[i] = float(i) / maxf(float(count), 1.0)
	_leap_height.fill(0.0)
	_leap_lift.fill(0.0)
	_underground.fill(0)
	_burrow_dash.fill(0)
	_surface_left.fill(0.0)
	_burrow_charge.fill(0.0)
	_burrow_charge_shown.fill(0.0)
	_burrow_full_counted.fill(0)
	_emerge_left.fill(0.0)
	_hunger.fill(0.0)
	_hunger_shown.fill(0.0)
	_hunting.fill(0)
	_hunt_target.fill(Vector2(INF, INF))
	_formation.fill(0)
	_sit_leap.fill(0)
	_away_seconds.fill(0.0)
	_obstacle_leap.fill(0)
	_lure_left.fill(0.0)
	_dirt_anchor.fill(Vector2(INF, INF))
	_arriving.fill(0)
	_arrive_left.fill(0.0)
	for i: int in count:
		var data: MonsterData = monsters[i]
		_views.append(_build_view(data))
		_level_labels.append(_build_level_label())
		_view_sprites.append(_views[i].get_node(^"Sprite") as Sprite3D)
		_apply_sprite(i)
		_give_start_moves(i)
	_is_set_up = true
	_needs_placement = true
	techniques_ready.emit(_techniques, _technique_owners(), _technique_owner)
	_emit_upgrades()
	passives_changed.emit(_passives)
	_inborn.refresh()
	_emit_names()
	_emit_floats()
	technique_cooldowns_changed.emit(_cooldown_left)
	_emit_base_damages()
	for m: int in monsters.size():
		_emit_vitals(m)
		_emit_values(m)
	for i: int in count:
		if monsters[i].battery_sparks > 0:
			battery_changed.emit(i, 0, monsters[i].battery_sparks)
		if monsters[i].ardor_max > 0.0:
			ardor_changed.emit(i, _ardor[i], monsters[i].ardor_max)
		if monsters[i].heartbeat_max > 0.0:
			heartbeat_changed.emit(i, _heartbeat[i], monsters[i].heartbeat_max)
		if monsters[i].burrow_charge_max > 0.0:
			burrow_charge_changed.emit(i, _burrow_charge[i], _burrow_max(i))
		if monsters[i].hunger_max > 0.0:
			hunger_changed.emit(i, _hunger[i], monsters[i].hunger_max)
	_crowd.reset()
	_antlers.clear()
	_eyes.clear()
	_prints.reset()
	_lobs.clear()
	_fear.reset()
	_scent.reset()
	_nest.reset()
	_shoal.reset()
	_quills.reset()
	_light.reset()
	_sprint.reset()
	_calm.reset()
	_trophies.reset()
	_cocoons.reset()
	_streak.reset()
	_bubbles.reset()
	_stones.reset()
	_decoy.reset()
	_kids.reset()
	_wakes.reset()
	_wires.reset()
	_plates.reset()
	_holes.reset()
	_pieces.reset()
	_pouch.reset()
	_bell.reset()
	_tide.reset()
	_castle.reset()
	_hopper.reset()
	_pearl.reset()
	_poles.reset()
	_mouths.reset()
	_gauges.reset()
	_riddles.reset()
	_inborn.refresh()
	_emit_rescue()


func _exit_tree() -> void:
	_fruits.close()


func _process(delta: float) -> void:
	if not _layout_ready or not _is_set_up:
		return
	_update_level_labels(delta)
	_update_glows(delta)
	if _needs_placement:
		_needs_placement = false
		_place_all()
	if not _scene_spots.is_empty():
		_play_stage(delta)
		return
	if _actor >= 0:
		_watch_actor(delta)
		return
	_hide_small(_cards.is_on() and (_cards.row() != null or _cards.circle() != null))
	if _cards.is_on():
		# Chi è appena uscito dalla bestia è già com'è sempre: qui lo si guarda da vicino.
		_melt.clear()
		_cards.advance(delta)
		return
	var sim_delta: float = delta * _sim_speed
	_since_tamer_hit += sim_delta
	_inborn.advance(sim_delta)
	_mixed.advance(sim_delta)
	_fruits.advance(sim_delta)
	_gauges.advance(sim_delta)
	_charges.advance(sim_delta)
	_scraps.advance(sim_delta)
	_hunt.advance(sim_delta)
	_crowd.advance(sim_delta)
	_lobs.advance(sim_delta)
	_fear.advance(sim_delta)
	_prints.advance(sim_delta)
	_scent.advance(sim_delta)
	_nest.advance(sim_delta)
	_shoal.advance()
	_quills.advance()
	_light.advance(sim_delta)
	_sprint.advance(sim_delta)
	_calm.advance(sim_delta)
	_trophies.advance(sim_delta)
	_streak.advance(sim_delta)
	_bubbles.advance(sim_delta)
	_stones.advance(sim_delta)
	_decoy.advance(sim_delta)
	_kids.advance(sim_delta)
	_wakes.advance(sim_delta)
	_wires.advance(sim_delta)
	_plates.advance(sim_delta)
	_holes.advance(sim_delta)
	_pieces.advance(sim_delta)
	_props.pieces = _pieces._pieces
	_pouch.advance(sim_delta)
	_props.pouches = _pouch._types
	_bell.advance(sim_delta)
	_tide.advance(sim_delta)
	_castle.advance(sim_delta)
	_hopper.advance(sim_delta)
	_pearl.advance(sim_delta)
	_poles.advance(sim_delta)
	_mouths.advance(sim_delta)
	_keep_ash()
	_eyes.advance()
	_antlers.advance(sim_delta)
	_inborn.tell_weights()
	_riddles.advance(sim_delta)
	_update_cooldowns(sim_delta)
	_update_boosts(sim_delta)
	_update_queue(sim_delta)
	_update_free_launch(sim_delta)
	_update_ardor(sim_delta)
	_update_ardor_glows()
	_update_heartbeat(sim_delta)
	_update_heartbeat_halos(delta)
	_update_burrow_glows()
	_update_rescue_glows(delta)
	_update_hunger(sim_delta)
	_update_hunger_glows(delta)
	if _gather_left > 0.0:
		_gather_left -= sim_delta
	for i: int in monsters.size():
		var data: MonsterData = monsters[i]
		if _is_out(i):
			# In riserva: non c'è. Per chi guarda le posizioni è col domatore.
			_world_positions[i] = _tamer_pos
			continue
		if _arriving[i] == 1:
			# Reclutato col patto: aspetta l'élite che si purifica, invisibile
			# e fermo accanto al domatore (non attacca, non si muove).
			_world_positions[i] = _tamer_pos
			_arrive_left[i] -= sim_delta
			if _arrive_left[i] > 0.0:
				continue
			_arrive(i, Vector2.INF)
		if _is_down(i):
			# A terra (KO): fermo dove è caduto, steso; non attacca né si muove.
			_world_positions[i] = _down_at[i]
			_offsets[i] = _down_at[i] - _tamer_pos
			_place_view(i, _down_at[i])
			_lay_down(i, sim_delta, delta)
			continue
		if _seized.has(i):
			_keep_seized(i, sim_delta)
			continue
		if _inborn.carry(i):
			continue
		if _held[i] == 0 and _gather_left <= 0.0:
			if i == _diving:
				_dive(i, data, sim_delta)
				continue
			if _springing.has(i):
				_spring(i, data, sim_delta)
				continue
			# Sta salendo, o è già in sella e l'armatura non è ancora finita.
			if i == _coming and i != _ridden or i == _ridden and _steed_ready and not _steed:
				_come(i, data, sim_delta)
				continue
		elif _springing.has(i):
			_end_spring(i)
		if i == _ridden and _held[i] == 0 and _gather_left <= 0.0:
			_carry(i, data, sim_delta)
			if _rider_fights:
				_update_base_attack(i, data, _world_positions[i], sim_delta)
			continue
		# La Luce esca scorre anche se il mostro aspetta di lanciare una
		# tecnica (resta fermo lì); si spegne prima se deve spostarsi (uno
		# scatto, la raccolta dell'All-Out).
		if _lure_left[i] > 0.0:
			if _dashing[i] == 1 or _gather_left > 0.0 or _behavior(i) != MonsterData.Behavior.LURE_LIGHT:
				_end_lure(i)
			else:
				_lure_left[i] -= sim_delta
				if _lure_left[i] <= 0.0:
					_end_lure(i)
		if _gather_left > 0.0 and _held[i] == 0:
			# All-Out: tutti attorno al domatore, a cerchio; niente attacchi base intanto.
			var spot: Vector2 = Vector2.from_angle(TAU * _place_of(i) / _field_size() - PI * 0.5) * GATHER_DISTANCE
			_cancel_sit_leap(i)
			_cancel_obstacle_leap(i)
			_offsets[i] = _offsets[i].move_toward(spot, GATHER_SPEED * sim_delta)
			var gathered: Vector2 = _free_place(_tamer_pos + _offsets[i], _floats(i))
			_place_view(i, gathered)
			_set_underground(i, false, gathered)
			_animate(i, data, gathered - _world_positions[i], sim_delta)
			_world_positions[i] = gathered
			continue
		var seen_at: Vector2 = _world_positions[i]
		_charges.rest(i)
		var offset_before: Vector2 = _offsets[i]
		# Anche nel fotogramma in cui atterra è ancora la mossa a portarlo.
		var carried: bool = _is_carried(i)
		if _fear.is_flying(i):
			# Hot Air: lo porta l'orda, di rimbalzo in rimbalzo.
			_hold_position[i] = _fear.place_of(i)
			_leap_lift[i] = _fear.lift_of(i)
			_offsets[i] = _hold_position[i] - _tamer_pos
		elif _hopper.is_up(i):
			# Testa per testa: lo porta l'orda. Con una mossa in coda resta sospeso lì.
			_hold_position[i] = _hopper.place_of(i)
			_leap_lift[i] = _hopper.lift_of(i)
			_offsets[i] = _hold_position[i] - _tamer_pos
		elif _sprint.is_chasing(i):
			# Hot Pursuit: lo porta l'orda, attorno alla sua preda.
			_hold_position[i] = _sprint.place_of(i)
			_offsets[i] = _hold_position[i] - _tamer_pos
		elif _plates.is_rolling(i):
			# Get the Ball Rolling, o il ritorno nella sua conca: lo porta l'orda.
			_hold_position[i] = _plates.place_of(i)
			_offsets[i] = _hold_position[i] - _tamer_pos
		elif _held[i] == 1:
			if _dashing[i] == 1:
				# Scatto: percorre la linea fino in fondo, poi torna libero.
				_hold_position[i] = _hold_position[i].move_toward(_dash_target[i], _dash_speed[i] * sim_delta)
				if _leap_height[i] > 0.0:
					# Balzo: lo sprite sale e scende ad arco lungo la strada.
					var total: float = _leap_from[i].distance_to(_dash_target[i])
					var done: float = 1.0 - _hold_position[i].distance_to(_dash_target[i]) / total if total > 0.0 else 1.0
					_leap_lift[i] = _arc_lift(i, clampf(done, 0.0, 1.0), 1.0, _leap_height[i])
				if _hold_position[i].distance_to(_dash_target[i]) <= ARRIVE_DISTANCE:
					_dashing[i] = 0
					if _has_obstacles():
						# Proprio lì: quel poco che manca può essere ancora nell'acqua.
						_hold_position[i] = _dash_target[i]
					# Con altre tecniche in coda resta fermo dov'è arrivato.
					_held[i] = 1 if _queued_count(i) > 0 else 0
					_leap_height[i] = 0.0
					_leap_lift[i] = 0.0
					if _burrow_dash[i] == 1:
						# Trivella: riemerge e resta fuori un momento, poi torna al suo posto.
						_burrow_dash[i] = 0
						_surface_left[i] = data.surface_seconds
						if _surface_left[i] > 0.0:
							_held[i] = 1
					elif _stay_left.get(i, 0.0) > 0.0:
						# Heatseeker: resta lì, in mezzo a chi bruciava.
						_surface_left[i] = _stay_left[i]
						_stay_left.erase(i)
						_held[i] = 1
					elif _latch_left[i] > 0.0:
						_surface_left[i] = _latch_left[i]
						_latch_left[i] = 0.0
						_held[i] = 1
					elif _formation[i] == 1:
						# In formazione: arrivato sul nemico, parte subito la
						# Raffica; resta lì finché finisce, poi torna al suo posto.
						_formation[i] = 0
						_attack_timer[i] = 0.0
						_surface_left[i] = data.base_attack_hits * _hit_gap(i, data)
						if _surface_left[i] > 0.0:
							_held[i] = 1
					_inborn.landed(i)
					_hopper.landed(i)
					_charges.landed(i)
			elif _surface_left[i] > 0.0:
				# Fermo ancora un momento (Trivella, In formazione).
				_surface_left[i] = 0.0 if _lost_grip(i) else _surface_left[i] - sim_delta
				if _surface_left[i] <= 0.0:
					_latch_at[i] = Vector2.INF
					_surface_left[i] = 0.0
					_held[i] = 1 if _queued_count(i) > 0 else 0
			# Fermo nel mondo finché non lancia: la gittata vista in Focus resta vera.
			_offsets[i] = _hold_position[i] - _tamer_pos
		elif _obstacle_leap[i] == 1:
			pass  # il suo posto l'aspetta finché non atterra
		elif _emerge_left[i] > 0.0:
			# Sotto e sopra: lo Spuntone l'ha fatta uscire; resta ferma fuori un
			# momento, poi torna sotto per spostarsi.
			_emerge_left[i] = maxf(_emerge_left[i] - sim_delta, 0.0)
		elif _charges.is_wall(i):
			_offsets[i] = _charges.wall_offset(i, sim_delta)
		elif _crowd.holds(i):
			_offsets[i] = _crowd.offset_of(i, sim_delta)
		elif _scent.holds(i):
			_offsets[i] = _scent.offset_of(i, data, sim_delta)
		elif _sprint.holds(i):
			_offsets[i] = _sprint.offset_of(i, sim_delta)
		elif _rush_to.is_finite():
			_update_rush(i, sim_delta)
		elif _hunting[i] == 1 and _hunt_target[i].is_finite():
			# La fame: molto affamato, esce dalla sua zona e insegue i nemici
			# non corrotti, dovunque (il bersaglio lo dice l'orda).
			_update_hunt(i, data, sim_delta)
		elif _bodyguard.has(i):
			_stand_by_tamer(i, sim_delta)
		elif _leaving.has(i):
			_step_aside(i, sim_delta)
		else:
			match _behavior(i):
				MonsterData.Behavior.GUARD:
					_update_guard(i, data, sim_delta)
				MonsterData.Behavior.ZIGZAG:
					_update_zigzag(i, data, sim_delta)
				MonsterData.Behavior.PATROL_EDGE, MonsterData.Behavior.UNDERGROUND_EDGE:
					_update_patrol(i, data, sim_delta)
				MonsterData.Behavior.ORBIT:
					_update_orbit(i, data, sim_delta)
				MonsterData.Behavior.PLANT:
					_update_plant(i, data, sim_delta)
				MonsterData.Behavior.LUNGE:
					_update_lunge(i, data, sim_delta)
				MonsterData.Behavior.SPIRAL:
					_update_spiral(i, data, sim_delta)
				MonsterData.Behavior.WALK_TO_HORDE:
					_update_walk_to_horde(i, data, sim_delta)
				MonsterData.Behavior.FOLLOW_FIRE:
					var hearth: Vector2 = HordeHeat.hearth(_gauges.fires, _tamer_pos, FIRE_REACH)
					_walk_to(i, data, hearth if hearth.is_finite() else _densest_group, sim_delta)
				MonsterData.Behavior.CANNON:
					_update_cannon(i, data, sim_delta)
				MonsterData.Behavior.STALK:
					var quarry: Vector2 = _scent.prey_of(i)
					_walk_to(i, data, quarry if quarry.is_finite() else _densest_group, sim_delta)
				MonsterData.Behavior.DUEL:
					var rival: Vector2 = _streak.rival_of(i)
					_walk_to(i, data, rival if rival.is_finite() else _densest_group, sim_delta)
				MonsterData.Behavior.KICKABOUT:
					_walk_to(i, data, _stones.goal_of(i, data), sim_delta)
				MonsterData.Behavior.LURE_LIGHT:
					_update_lure_light(i, data, sim_delta)
				MonsterData.Behavior.CROSS_OVER:
					_offsets[i] = _wakes.fly(i, data, sim_delta)
				MonsterData.Behavior.SPRINT:
					_offsets[i] = _sprint.run(i, data, sim_delta)
				MonsterData.Behavior.HOP_BESIDE:
					_update_hop_beside(i, data, sim_delta)
				MonsterData.Behavior.SIT_BESIDE:
					_update_sit_beside(i, data, sim_delta)
		# Il movimento va avanti per conto suo: solo il posto in cui sta è tenuto
		# dentro, e fuori dagli ostacoli.
		var world: Vector2 = _charges.shown(i, _shown_place(i, offset_before, carried, sim_delta), sim_delta)
		_place_view(i, world)
		_update_underground(i, offset_before, world, sim_delta)
		# Lo sprite guarda dalla parte verso cui il mostro si sta spostando.
		var step_x: float = (world - seen_at).dot(_screen_right)
		if absf(step_x) > FACING_MIN_STEP:
			_view_sprites[i].flip_h = (step_x > 0.0) != _faces_right(i)
		_animate(i, data, world - seen_at, sim_delta)
		if anim_config != null:
			_view_sprites[i].scale *= _fear.swell(i)
		_world_positions[i] = world
		_update_base_attack(i, data, world, sim_delta)
	_settle_inside()
	if sim_delta > 0.0:
		_show_melt(delta)
	_update_storms(sim_delta)
	_update_dirt(sim_delta)
	_tamer_before = _tamer_pos
	monster_positions_changed.emit(_world_positions)


## Da collegare al segnale sim_speed_changed del sistema Tempo.
func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## Da collegare al segnale tilt_changed della camera: gli sprite dei mostri
## restano rivolti alla camera anche quando in Focus si abbassa.
func on_camera_tilt_changed(tilt_degrees: float) -> void:
	_camera_tilt = tilt_degrees
	for shadow: MeshInstance3D in _shadows:
		if shadow != null:
			SpriteShadeConfig.set_tilt(shadow.material_override as ShaderMaterial, tilt_degrees)
	for sprite: Sprite3D in _view_sprites:
		sprite.rotation.x = deg_to_rad(-tilt_degrees)
	for label: Label3D in _level_labels:
		label.rotation.x = deg_to_rad(-tilt_degrees)


## Da collegare al segnale turn_changed della camera: nel Focus e nella raffica
## la camera gira a destra o sinistra, e sprite, scritte e ombre con lei.
func on_camera_turn_changed(turn_degrees: float) -> void:
	_camera_turn = turn_degrees
	_screen_right = CameraConfig.turn_ground(Vector2.RIGHT, turn_degrees)
	for shadow: MeshInstance3D in _shadows:
		if shadow != null:
			SpriteShadeConfig.set_turn(shadow.material_override as ShaderMaterial, turn_degrees)
	for sprite: Sprite3D in _view_sprites:
		sprite.rotation.y = deg_to_rad(turn_degrees)
	for label: Label3D in _level_labels:
		label.rotation.y = deg_to_rad(turn_degrees)


# L'inclinazione della camera in questo momento (prima del primo segnale, quella classica).
## Da collegare al segnale lights_changed degli effetti a volume: la luce di
## scoppi e fulmini accende per un attimo i mostri vicini. spots = per ogni
## luce dove sta (x, z del mondo) e fin dove arriva; glows = il suo colore già
## moltiplicato per la forza del momento.
func on_effect_lights_changed(spots: PackedVector3Array, glows: PackedVector3Array) -> void:
	_light_spots = spots
	_light_glows = glows
	_lit = true


# Tinge lo sprite di un mostro con la luce degli effetti vicini.
func _light_sprite(i: int) -> void:
	var glow: Vector3 = Vector3.ZERO
	var at: Vector2 = _world_positions[i]
	for k: int in _light_spots.size():
		var spot: Vector3 = _light_spots[k]
		if spot.z <= 0.0:
			continue
		var near: float = clampf(1.0 - at.distance_to(Vector2(spot.x, spot.y)) / spot.z, 0.0, 1.0)
		glow += _light_glows[k] * (near * near)
	glow *= shade_config.light_gain
	_view_sprites[i].modulate = Color(1.0 + glow.x, 1.0 + glow.y, 1.0 + glow.z)


# L'ombra a terra dello sprite del mostro i: un riquadro grande come lo sprite
# e attaccato a lui (ne segue salti, pieghe e slanci), che lo shader stende a terra.
func _apply_shadow(i: int, texture: Texture2D) -> void:
	if shade_config == null:
		return
	while _shadows.size() <= i:
		_shadows.append(null)
	var sprite: Sprite3D = _view_sprites[i]
	var shadow: MeshInstance3D = _shadows[i]
	if shadow == null:
		shadow = MeshInstance3D.new()
		shadow.name = "Shadow"
		shadow.mesh = QuadMesh.new()
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = load("res://shaders/sprite_shadow.gdshader") as Shader
		material.render_priority = -1
		material.set_shader_parameter(&"use_sprite", true)
		shadow.material_override = material
		shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# L'ombra finisce lontano dal riquadro: senza margine sparirebbe ai bordi dello schermo.
		shadow.extra_cull_margin = SHADOW_CULL_MARGIN
		sprite.add_child(shadow)
		_shadows[i] = shadow
	var side: Vector2 = Vector2(texture.get_width(), texture.get_height()) * sprite.pixel_size
	var quad: QuadMesh = shadow.mesh as QuadMesh
	quad.size = side
	quad.center_offset = Vector3(0.0, side.y * 0.5, 0.0)
	var look: ShaderMaterial = shadow.material_override as ShaderMaterial
	look.set_shader_parameter(&"sprite", texture)
	shade_config.apply_shadow(look, _current_tilt())
	SpriteShadeConfig.set_turn(look, _camera_turn)
	TerrainData.teach(terrain, look)
	shade_config.bend_shadow(quad, look, terrain)


# Il posto più vicino a p in cui può stare un mostro.
func _inside(p: Vector2) -> Vector2:
	return map_shape.nearest_inside(p) if map_shape != null else p


# --- Ostacoli della mappa --------------------------------------------------

func _has_obstacles() -> bool:
	return map_shape != null and not map_shape.obstacles.is_empty()


# Se la mappa dice quanto sono alte le rocce (una fatta a mano può non dirlo).
func _has_roof() -> bool:
	return map_shape != null and map_shape.cell > 0.0 and map_shape.height_image != null and map_shape.roof_image != null


# Il posto più vicino a p in cui può stare chi fluttua, o chi cammina.
func _free_place(p: Vector2, floats: bool) -> Vector2:
	return map_shape.nearest_free(p, floats) if _has_obstacles() else p


# Se il mostro i è in aria o sotto terra per una mossa (o torna dal domatore con
# Riposte), o nel balzo di chi sta seduto: gli ostacoli li passa.
func _is_carried(i: int) -> bool:
	return _sit_leap[i] == 1 or _hopper.is_up(i) or _fear.is_flying(i) or _sprint.is_chasing(i) or _plates.is_rolling(i) or (_dashing[i] == 1 and _carried_dash[i] == 1)


# Dove si vede il mostro i in questo fotogramma: va verso il suo posto da dov'era,
# scivolando lungo gli ostacoli. Se il posto resta lontano lo raggiunge con un salto.
func _shown_place(i: int, offset_before: Vector2, carried: bool, sim_delta: float) -> Vector2:
	var place: Vector2 = _tamer_pos + _offsets[i]
	if not _has_obstacles() or (carried and _obstacle_leap[i] == 0):
		return _inside(place)
	var at: Vector2 = _world_positions[i]
	var floats: bool = _floats(i)
	if _obstacle_leap[i] == 0:
		if map_shape.is_free(at, floats):
			# Rimasto indietro, recupera alla sua velocità e non di colpo.
			var reach: float = _tamer_before.distance_to(_tamer_pos) + maxf(offset_before.distance_to(_offsets[i]), _move_speed(i) * sim_delta)
			at = map_shape.stepped(at, at.move_toward(place, reach), floats)
			if not _waited_too_long(i, at, sim_delta):
				return at
			_start_obstacle_leap(i, at, map_shape.nearest_free(_wanted_place(i), floats))
		else:
			# Qui non può più stare: fluttuava sopra l'acqua, o un balzo si è interrotto.
			_start_obstacle_leap(i, at, map_shape.nearest_free(at, floats))
	return _advance_obstacle_leap(i, sim_delta)


# Il posto in cui il mostro i vorrebbe stare. Chi si muove nel mondo (HOP_BESIDE,
# SIT_BESIDE) nello scostamento ha solo il prossimo passo; se corre dove è stato
# chiamato (on_rush_called) il suo posto è lì, come per tutti.
func _wanted_place(i: int) -> Vector2:
	if _rush_to.is_finite():
		return _tamer_pos + _offsets[i]
	if _behavior(i) == MonsterData.Behavior.HOP_BESIDE or _behavior(i) == MonsterData.Behavior.SIT_BESIDE:
		return _beside_tamer(i)
	return _tamer_pos + _offsets[i]


# Conta da quanto il mostro i, che si vede in at, è lontano dal suo posto. Vero
# quando è ora di saltare; mai verso un punto accanto a dov'è già (il posto è
# oltre il bordo, e più vicino di così non si può stare).
func _waited_too_long(i: int, at: Vector2, sim_delta: float) -> bool:
	var place: Vector2 = _wanted_place(i)
	if _held[i] == 1 or at.distance_to(place) <= config.obstacle_leap_gap:
		_away_seconds[i] = 0.0
		return false
	_away_seconds[i] += sim_delta
	return _away_seconds[i] >= config.obstacle_leap_wait_seconds \
			and map_shape.nearest_free(place, _floats(i)).distance_to(at) > config.obstacle_leap_gap


func _start_obstacle_leap(i: int, from: Vector2, to: Vector2) -> void:
	_obstacle_leap[i] = 1
	_obstacle_leap_from[i] = from
	_obstacle_leap_to[i] = to
	_obstacle_leap_done[i] = 0.0
	_begin_arc(i, from, to)
	_jump_bones(i, from.distance_to(to) / maxf(config.obstacle_leap_speed, 0.1))
	_away_seconds[i] = 0.0
	# Con una mossa in coda la lancerà da dove atterra.
	if _held[i] == 1 and _dashing[i] == 0:
		_hold_position[i] = to


# Il salto va avanti, ad arco; restituisce dov'è adesso.
func _advance_obstacle_leap(i: int, sim_delta: float) -> Vector2:
	var from: Vector2 = _obstacle_leap_from[i]
	var to: Vector2 = _obstacle_leap_to[i]
	var total: float = from.distance_to(to)
	_obstacle_leap_done[i] += config.obstacle_leap_speed * sim_delta
	# Una velocità nulla nei dati non lo lascia per aria: atterra subito.
	if _obstacle_leap_done[i] >= total or config.obstacle_leap_speed <= 0.0:
		_cancel_obstacle_leap(i)
		if not _floats(i):
			monster_stepped.emit(to)
		return to
	_leap_lift[i] = _arc_lift(i, _obstacle_leap_done[i], total, config.obstacle_leap_height)
	return _inside(from.move_toward(to, _obstacle_leap_done[i]))


# Finisce il salto (atterrato, a terra, raccolto per l'All-Out, in riserva, parte
# con una mossa): lo sprite torna a terra. Dove sta lo decide chi chiama.
func _cancel_obstacle_leap(i: int) -> void:
	_away_seconds[i] = 0.0
	if _obstacle_leap[i] == 0:
		return
	_obstacle_leap[i] = 0
	_leap_lift[i] = 0.0
	# La scia non passa sopra quello che ha saltato.
	_trail_anchor[i] = Vector2(INF, INF)


# L'arco di un balzo del mostro i da from a to: vale per il salto oltre un ostacolo, per il
# balzo di chi sta seduto e per quello di una mossa.
func _begin_arc(i: int, from: Vector2, to: Vector2) -> void:
	_arcs[i] = LeapArc.plan(map_shape, from, to, config.obstacle_leap_clearance, config.obstacle_leap_rise)


# Quanto è alto l'arco del mostro i dopo un tratto run della strada, lunga total.
func _arc_lift(i: int, run: float, total: float, height: float) -> float:
	return LeapArc.lift(_arcs[i], run, total, height)


# Da dove il mostro i lancerebbe una mossa: dov'è, o dove sta per atterrare.
func _standing_at(i: int) -> Vector2:
	return _obstacle_leap_to[i] if _obstacle_leap[i] == 1 else _world_positions[i]


# --- In sella (prova della brughiera) -------------------------------------------

## Il dorso del mostro cavalcato: dov'è, contato da terra sotto di lui, e com'è girato il disegno
## (saltello, piega e inclinazione compresi); side = da che parte guarda sullo schermo (1 = destra).
signal saddle_changed(seat: Transform3D, side: float)

## Dove ci si siede se il disegno non lo dice (StageData.saddle_point).
const SADDLE_POINT: Vector2 = Vector2(0.5, 0.5)
# Dove corrono tutti, a che distanza si fermano e quanto in fretta (INF = nessun posto).
var _rush_to: Vector2 = Vector2.INF
var _rush_near: float = 0.0
var _rush_speed: float = 0.0


## Da collegare al segnale rush_called del gigante (prova della brughiera): i mostri
## liberi corrono attorno a point e ci restano; INF = tornano a fare come sempre.
func on_rush_called(point: Vector2, near: float, speed: float) -> void:
	_rush_to = point
	_rush_near = near
	_rush_speed = speed


# Ognuno al suo posto sull'arco dalla parte del domatore.
func _update_rush(i: int, sim_delta: float) -> void:
	_cancel_sit_leap(i)
	if _lure_left[i] > 0.0:
		_end_lure(i)
	var angle: float = (_tamer_pos - _rush_to).angle() + (_place_of(i) - (_field_size() - 1) * 0.5) * RUSH_STEP
	var spot: Vector2 = _rush_to + Vector2.from_angle(angle) * _rush_near - _tamer_pos
	_offsets[i] = _offsets[i].move_toward(spot, _rush_speed * sim_delta)


# Il mostro che porta il domatore (-1 = nessuno).
var _ridden: int = -1
# Chi ha appena smesso di portarlo e si sta spostando: verso dove (rispetto al domatore).
var _leaving: Dictionary[int, Vector2] = {}


## Il mostro cavalcato è entrato nella Bardatura, e non si vede (-1 = ne è uscito, o non c'è nessuno).
## in_the_way = è fuori, ma sta ancora nello stesso posto della bestia: è lui che si deve vedere.
signal steed_entered(monster: int, in_the_way: bool)

## Il mostro si è sciolto in luce ed è corso dentro la bestia, o ne è uscito: da dove a dove.
signal steed_lit(monster: int, from: Vector2, to: Vector2)

## Mentre l'armatura si monta chi deve entrare corre fin lì accanto (a tante unità dal domatore), al massimo così in fretta.
const COMING_SPEED: float = 24.0
const BESIDE: float = 1.9
## Poi ci si lancia dentro: quanto dura il tuffo (secondi, secondo la strada), quanto salta, a che altezza sta il petto, e
## da che punto è luce.
const DIVE_SPEED: float = 9.0
const DIVE_SECONDS: Vector2 = Vector2(0.24, 0.42)
const DIVE_HIGH: float = 1.15
const DIVE_CHEST: float = 0.85
const DIVE_MELT: float = 0.58
## A questo punto del tuffo è dentro.
const DIVE_IN: float = 0.93
## Uscendo balza fuori allo stesso modo.
const SPRING_SECONDS: float = 0.36
## In quanti secondi veri si ricompone chi esce, e quanto è acceso mentre è di luce.
const MELT_BACK: float = 0.3
const MELT_LIGHT: float = 5.0
## Se la luce ha meno strada di così non si vede correre.
const LIGHT_FROM: float = 0.6

# Chi sta correndo a farsi cavalcare (-1 = nessuno), fra quanto deve esserci, e quanto ognuno è di luce (0-1).
var _coming: int = -1
var _coming_left: float = 0.0
# Chi si sta tuffando (-1 = nessuno), da quanto, in quanto, da dove (rispetto al domatore) e da che altezza; chi c'è
# riuscito; e chi sta balzando fuori: verso dove, e da quanto.
var _diving: int = -1
var _dive_age: float = 0.0
var _dive_seconds: float = 1.0
var _dive_from: Vector2 = Vector2.ZERO
var _dive_lift: float = 0.0
var _dived: int = -1
var _springing: Dictionary[int, Vector2] = {}
var _spring_age: Dictionary[int, float] = {}
var _melt: Dictionary[int, float] = {}


## Da collegare al segnale climb_changed della sella: con la Bardatura il mostro corre dal domatore e si scioglie.
func on_climb_changed(monster: int, seconds: float) -> void:
	_coming = monster if _steed_ready else -1
	_coming_left = seconds


## Da collegare al segnale steed_ready della Bardatura: si cavalca lei, non il disegno.
func on_steed_ready(ready: bool) -> void:
	_steed_ready = ready
	if not ready:
		_coming = -1


# Corre accanto al domatore, dalla sua parte, e aspetta lì che l'armatura sia pronta.
func _come(i: int, data: MonsterData, sim_delta: float) -> void:
	_cancel_sit_leap(i)
	_cancel_obstacle_leap(i)
	if _lure_left[i] > 0.0:
		_end_lure(i)
	_coming_left = maxf(_coming_left - sim_delta, 0.0)
	var side: Vector2 = _offsets[i].normalized() if _offsets[i].length() > 0.1 else Vector2.from_angle(TAU * _place_of(i) / maxi(_field_size(), 1))
	var to: Vector2 = side * (BESIDE + data.radius * 0.5)
	var speed: float = minf(_offsets[i].distance_to(to) / maxf(_coming_left, 0.05), COMING_SPEED)
	_offsets[i] = _offsets[i].move_toward(to, speed * sim_delta)
	_fly(i, data, 0.0, sim_delta)
	if i == _ridden:
		# È già lui a portarlo: la sella lo deve sapere (dopo una scena si risale così).
		saddle_changed.emit(_saddle_of(i), 1.0 if _view_sprites[i].flip_h != _faces_right(i) else -1.0)


# Il tuffo: un arco dal suo posto al petto dell'armatura, che intanto corre; nella seconda metà è già luce.
func _dive(i: int, data: MonsterData, sim_delta: float) -> void:
	_cancel_sit_leap(i)
	_cancel_obstacle_leap(i)
	_dive_age += sim_delta
	var u: float = clampf(_dive_age / _dive_seconds, 0.0, 1.0)
	_offsets[i] = _dive_from * (1.0 - u * (0.55 + 0.45 * u))
	_melt[i] = smoothstep(DIVE_MELT, 1.1, u)
	_fly(i, data, lerpf(_dive_lift, DIVE_CHEST, u) + DIVE_HIGH * 4.0 * u * (1.0 - u) * 0.6, sim_delta)
	if u >= DIVE_IN:
		_dived = i
		_end_dive()
		_settle_inside()


func _end_dive() -> void:
	if _diving >= 0:
		_leap_lift[_diving] = 0.0
	_diving = -1


# Balza fuori dal petto e atterra di fianco, tornando intero.
func _spring(i: int, data: MonsterData, sim_delta: float) -> void:
	_spring_age[i] += sim_delta
	var u: float = clampf(_spring_age[i] / SPRING_SECONDS, 0.0, 1.0)
	_offsets[i] = _springing[i] * (1.0 - (1.0 - u) * (1.0 - u))
	_melt[i] = 1.0 - smoothstep(0.0, 0.55, u)
	_fly(i, data, DIVE_CHEST * (1.0 - u) + DIVE_HIGH * 4.0 * u * (1.0 - u) * 0.6, sim_delta)
	if u >= 1.0:
		_end_spring(i)


func _end_spring(i: int) -> void:
	if _springing.has(i):
		_springing.erase(i)
		_spring_age.erase(i)
		_leap_lift[i] = 0.0
		_waypoints[i] = _offsets[i]


# Dov'è adesso, a quell'altezza da terra.
func _fly(i: int, data: MonsterData, lift: float, sim_delta: float) -> void:
	# Per aria l'acqua non conta, ma i tronchi e le rocce sì: ci gira attorno.
	var world: Vector2 = _free_place(_tamer_pos + _offsets[i], _floats(i) or lift > 0.0)
	_place_view(i, world)
	_set_underground(i, false, world)
	_leap_lift[i] = maxf(lift, 0.0)
	var step: Vector2 = world - _world_positions[i]
	if absf(step.dot(_screen_right)) > FACING_MIN_STEP:
		_view_sprites[i].flip_h = (step.dot(_screen_right) > 0.0) != _faces_right(i)
	_animate(i, data, step, sim_delta)
	_world_positions[i] = world


# Chi è di luce: acceso del suo colore, più stretto e più alto. Chi non si sta tuffando si ricompone.
func _show_melt(delta: float) -> void:
	for i: int in _melt.keys():
		if i != _diving and not _springing.has(i):
			_melt[i] = maxf(_melt[i] - delta / MELT_BACK, 0.0)
		var share: float = _melt[i]
		if share <= 0.0 or _is_down(i) or _is_out(i):
			_melt.erase(i)
			if not _is_down(i):
				_view_sprites[i].modulate = Color.WHITE
			continue
		var tone: Color = monsters[i].primary_type.color
		_view_sprites[i].modulate = Color.WHITE.lerp(Color(1.0 + tone.r * MELT_LIGHT, 1.0 + tone.g * MELT_LIGHT, 1.0 + tone.b * MELT_LIGHT), share)
		_view_sprites[i].scale *= Vector3(1.0 - 0.8 * share * share, 1.0 + 0.35 * share, 1.0)
		if _bones_of(i) != null:
			_bones[i].follow(_shadow_look(i))


# Chi esce dalla bestia balza di fianco, dalla sua parte.
func _spring_out(i: int) -> void:
	var to: Vector2 = Vector2.from_angle(TAU * _place_of(i) / maxi(_field_size(), 1)) * (1.5 + monsters[i].radius)
	_springing[i] = _free_place(_tamer_pos + to, _floats(i)) - _tamer_pos
	_spring_age[i] = 0.0
	_offsets[i] = Vector2.ZERO
	_world_positions[i] = _tamer_pos
	_melt[i] = 1.0
	_place_view(i, _tamer_pos)


# C'è la bestia sotto il domatore, e chi c'è dentro (-1 = nessuno).
var _steed_ready: bool = false
var _steed: bool = false
var _in_steed: int = -1
var _in_the_way: bool = false
## Più vicino di così al domatore, chi è uscito dalla bestia le sta addosso.
const STEED_ROOM: float = 1.5


## Da collegare al segnale steed_changed della Bardatura (ZonesBard): lei c'è, o non c'è più.
func on_steed_changed(here: bool) -> void:
	_steed = here
	_settle_inside()


# Chi sta dentro la bestia adesso: il cavalcato, finché non deve fare qualcosa di suo e nel Focus non si sceglie lui.
func _rides_inside() -> int:
	var i: int = _ridden
	if not _steed or i < 0 or i >= monsters.size() or i == _actor or i == _cards.trier() or _is_out(i) or _is_down(i) or _arriving[i] == 1:
		return -1
	if _held[i] == 1 or _gather_left > 0.0 or (_focus_active and _spotlight == i) or not _scene_spots.is_empty():
		return -1
	return i


func _settle_inside() -> void:
	var now: int = _rides_inside()
	if now < 0 or now != _dived:
		_dived = -1
	if _diving >= 0 and _diving != now:
		_end_dive()
	if now >= 0 and _in_the_way and _world_positions[now].distance_to(_tamer_pos) < STEED_ROOM * 0.5:
		_dived = now  # nel Focus lo si era solo guardato: non è mai andato via
	# Prima di entrare ci si deve tuffare.
	var jumps: bool = now >= 0 and _dived != now
	if jumps:
		if _diving < 0:
			_end_spring(now)
			_diving = now
			_dive_age = 0.0
			_dive_from = _world_positions[now] - _tamer_pos
			_dive_lift = _leap_lift[now]
			_dive_seconds = clampf(_dive_from.length() / DIVE_SPEED, DIVE_SECONDS.x, DIVE_SECONDS.y)
		now = -1
	# Nell'All-Out no: lì sono tutti in cerchio attorno, e lei resta.
	var blocked: bool = _steed and now < 0 and not jumps and _gather_left <= 0.0 and _ridden >= 0 and _ridden < monsters.size() and _ridden != _actor and not _is_down(_ridden) \
			and _world_positions[_ridden].distance_to(_tamer_pos) < STEED_ROOM
	if now == _in_steed and blocked == _in_the_way:
		return
	_in_the_way = blocked
	var was: int = _in_steed
	_in_steed = now
	if was >= 0 and was != now and not _is_out(was) and not _is_down(was) and was != _actor:
		if _seized.has(was):
			_melt[was] = 1.0  # ce l'ha in mano il boss: niente balzo (resterebbe a metà), torna intero lì
		elif was != _ridden or not _steed:
			_spring_out(was)
		else:
			_melt[was] = 1.0
			_tell_light(was, _tamer_pos, _world_positions[was])
	if now >= 0:
		_melt.erase(now)
		_view_sprites[now].modulate = Color.WHITE
	if was >= 0 and was != now:
		_views[was].visible = not _is_out(was) and _arriving[was] == 0 and _underground[was] == 0 and was != _actor
	if now >= 0:
		_set_underground(now, false, _world_positions[now], true)
		_views[now].visible = false
	steed_entered.emit(now, blocked)


func _tell_light(i: int, from: Vector2, to: Vector2) -> void:
	if from.distance_to(to) > LIGHT_FROM:
		steed_lit.emit(i, from, to)


# Senza nemici attorno questi resterebbero dove sono, cioè dentro il domatore: si fanno da parte.
func _leave_saddle(i: int) -> void:
	if i < monsters.size() and _behavior(i) in [MonsterData.Behavior.GUARD, MonsterData.Behavior.LUNGE, MonsterData.Behavior.WALK_TO_HORDE, MonsterData.Behavior.LURE_LIGHT, MonsterData.Behavior.FOLLOW_FIRE]:
		_leaving[i] = Vector2.from_angle(TAU * _place_of(i) / maxi(_field_size(), 1)) * (_around_radius + monsters[i].radius + 1.0)


func _step_aside(i: int, sim_delta: float) -> void:
	_offsets[i] = _offsets[i].move_toward(_leaving[i], _move_speed(i) * sim_delta)
	if _offsets[i] == _leaving[i]:
		_leaving.erase(i)
		_waypoints[i] = _offsets[i]


## Da collegare al segnale mounted_changed della sella: il mostro che porta il
## domatore (-1 = nessuno) sta sotto di lui e non fa il suo attacco base.
func on_mounted_changed(monster: int) -> void:
	if _ridden >= 0 and _ridden != monster:
		_leave_saddle(_ridden)
	_ridden = monster
	if monster >= 0:
		_leaving.erase(monster)
		_cancel_sit_leap(monster)
		if _lure_left[monster] > 0.0:
			_end_lure(monster)
	_settle_inside()


# --- In scena (l'ingresso del boss nella tana, ZonesEntrance) ---

## A che passo vanno al loro posto.
const STAGE_SPEED: float = 1.6
const STAGE_LEAP_ROLE: String = "hit"

# Dove sta ognuno in campo (per posto; vuoto = si gioca), chi guardano, se ci si trovano già, e quanto
# sono scuri.
var _scene_spots: PackedVector2Array = PackedVector2Array()
var _stage_look: Vector2 = Vector2.ZERO
var _stage_cut: bool = false
# Chi in scena è a mezz'aria, per posto (-1 = nessuno), e dove.
var _stage_leaper: int = -1
var _stage_leap_at: Vector3 = Vector3.INF
var _stage_tint: Color = Color.WHITE


## Da collegare al segnale squad_placed: in scena non attaccano e non ricaricano, vanno al loro posto
## (at_once = è uno stacco) e guardano look. Vuoto = la scena è finita, e ripartono da lì.
func on_staged(spots: PackedVector2Array, look: Vector2, tint: Color, at_once: bool) -> void:
	var begins: bool = _scene_spots.is_empty() and not spots.is_empty()
	var ends: bool = spots.is_empty() and not _scene_spots.is_empty()
	_scene_spots = spots
	_stage_look = look
	_stage_cut = _stage_cut or at_once
	_stage_tint = tint
	if not begins and not ends:
		if at_once:
			_play_stage(0.0)
		return
	for i: int in monsters.size():
		(_views[i].get_node("Halo") as Node3D).visible = ends
		(_views[i].get_node("Ring") as Node3D).visible = ends and monsters[i].has_two_elements(_stage[i])
		if _is_out(i) or _is_down(i):
			continue
		if begins:
			_cancel_sit_leap(i)
			_cancel_obstacle_leap(i)
			if _lure_left[i] > 0.0:
				_end_lure(i)
			_set_underground(i, false, _world_positions[i], true)
			_held[i] = 0
			_dashing[i] = 0
			_leap_height[i] = 0.0
			_leap_lift[i] = 0.0
		else:
			_view_sprites[i].modulate = Color.WHITE
			_offsets[i] = _world_positions[i] - _tamer_pos
			_start_behavior(i, false)
	_tamer_before = _tamer_pos
	if begins and at_once:
		_play_stage(0.0)


## Dalla scena: il mostro in quel posto è a mezz'aria qui (INF = torna a terra).
func on_stage_leap(place: int, at: Vector3) -> void:
	if at.is_finite() and _stage_leaper < 0:
		for i: int in monsters.size():
			if _bones[i] != null and _place_of(i) == place and not _is_out(i):
				_bones[i].act(STAGE_LEAP_ROLE, Vector3(0.3, 0.1, 0.5))
	if not at.is_finite() and _stage_leaper >= 0:
		for i: int in monsters.size():
			if _place_of(i) == _stage_leaper:
				_leap_lift[i] = 0.0
	_stage_leaper = place if at.is_finite() else -1
	_stage_leap_at = at


func _play_stage(delta: float) -> void:
	for i: int in monsters.size():
		if _is_out(i) or _arriving[i] == 1:
			_world_positions[i] = _tamer_pos
			continue
		if _is_down(i):
			continue
		var spot: Vector2 = _free_place(_scene_spots[_place_of(i) % _scene_spots.size()], _floats(i))
		if _stage_cut:
			_world_positions[i] = spot
		var at: Vector2 = _world_positions[i].move_toward(spot, STAGE_SPEED * delta)
		if _stage_leaper >= 0 and _place_of(i) == _stage_leaper:
			at = Vector2(_stage_leap_at.x, _stage_leap_at.z)
			_leap_lift[i] = maxf(_stage_leap_at.y - TerrainData.height(terrain, at), 0.01)
		var step: Vector2 = at - _world_positions[i]
		var way: float = (step if step != Vector2.ZERO else _stage_look - at).dot(_screen_right)
		if _stage_leaper < 0 or _place_of(i) != _stage_leaper:
			_view_sprites[i].flip_h = (way > 0.0) != _faces_right(i)
		_view_sprites[i].modulate = _stage_tint
		_place_view(i, at)
		_animate(i, monsters[i], step, delta)
		_world_positions[i] = at
	_stage_cut = false
	_update_dirt(delta)
	_tamer_before = _tamer_pos
	monster_positions_changed.emit(_world_positions)


# --- La scena dell'evoluzione (EvolutionScene) ---

## Chi evolve lo recita una controfigura: dove stava, da che parte guardava sullo schermo, e se porta il
## domatore. Parte subito, dentro on_actor_wanted; se il mostro non c'è o non sta in piedi non parte.
signal actor_told(monster: int, at: Vector2, looks_right: bool, rides: bool)

# Chi sta evolvendo in scena (-1 = nessuno), e da che parte guardavano gli altri.
var _actor: int = -1
var _actor_flips: Dictionary[int, bool] = {}
var _mates_tint: Color = Color.WHITE
var _actor_room: float = 0.0
## Quanto è svelto chi gli fa posto (unità al secondo).
const ROOM_SPEED: float = 7.0
## Fin quanto dietro o davanti conta come "lì accanto", in volte lo spazio che gli serve.
const ROOM_DEEP: float = 2.5
# Da quanti secondi esultano (sotto zero = non ancora). Due saltelli, uno dopo l'altro: quanto durano e quanto
# si alzano, in altezze del disegno; e di quanto parte dopo ognuno.
var _cheering: float = -1.0
const CHEER_HOP: float = 0.38
const CHEER_LIFT: float = 0.13
const CHEER_LATER: float = 0.13


## Da collegare al segnale actor_wanted: il mostro sparisce, al suo posto c'è la controfigura; gli altri si
## fermano dove sono, si scuriscono (tint) e lo guardano. Nessuno cambia posto.
func on_actor_wanted(monster: int, tint: Color, room: float) -> void:
	if not _is_set_up or _actor >= 0 or monster < 0 or monster >= monsters.size() or not _scene_spots.is_empty():
		return
	if _is_out(monster) or _is_down(monster) or _arriving[monster] == 1 or _bones_of(monster) == null:
		return
	# La talpa di solito sta arrivando sotto terra: affiora, senza che conti.
	_set_underground(monster, false, _world_positions[monster], true)
	if not _views[monster].visible and monster != _in_steed:
		return
	_actor = monster
	_settle_inside()
	_mates_tint = tint
	_actor_room = room
	_cheering = -1.0
	_actor_flips.clear()
	for i: int in monsters.size():
		_actor_flips[i] = _view_sprites[i].flip_h
		(_views[i].get_node("Halo") as Node3D).visible = false
		(_views[i].get_node("Ring") as Node3D).visible = false
	_views[monster].visible = false
	# Il mucchio di terra da cui è affiorata starebbe acceso sotto di lei.
	(get_node(^"Dirt") as Node3D).visible = false
	_clods.visible = false
	if monster == _ridden:
		saddle_changed.emit(Transform3D.IDENTITY, 0.0)
	actor_told.emit(monster, _world_positions[monster], _view_sprites[monster].flip_h != _faces_right(monster), monster == _ridden)


## Da collegare al segnale mates_tinted: di che colore si vedono gli altri, finché la scena dura.
func on_mates_tinted(tint: Color) -> void:
	_mates_tint = tint


## Da collegare al segnale mates_cheered: è evoluto, e chi gli sta attorno esulta.
func on_mates_cheered() -> void:
	_cheering = 0.0


## Da collegare al segnale actor_released: torna il mostro vero, com'è adesso.
func on_actor_released() -> void:
	if _actor < 0:
		return
	_views[_actor].visible = true
	_actor = -1
	(get_node(^"Dirt") as Node3D).visible = true
	_clods.visible = true
	for i: int in monsters.size():
		(_views[i].get_node("Halo") as Node3D).visible = true
		(_views[i].get_node("Ring") as Node3D).visible = monsters[i].has_two_elements(_stage[i])
		_view_sprites[i].modulate = Color.WHITE
		_view_sprites[i].flip_h = _actor_flips.get(i, _view_sprites[i].flip_h)
	_settle_inside()


# Il gioco è fermo: gli altri respirano (tempo vero) e guardano chi evolve.
func _watch_actor(delta: float) -> void:
	var before: float = _cheering
	if _cheering >= 0.0:
		_cheering += delta
	for i: int in monsters.size():
		if i == _actor or _is_out(i) or _arriving[i] == 1:
			continue
		if _is_down(i):
			_lay_down(i, 0.0, delta)
			continue
		_view_sprites[i].modulate = Color.WHITE
		if i == _ridden:
			_carry(i, monsters[i], 0.0)
		else:
			var side: float = (_world_positions[_actor] - _world_positions[i]).dot(_screen_right)
			if absf(side) > FACING_MIN_STEP:
				_view_sprites[i].flip_h = (side > 0.0) != _faces_right(i)
			_animate(i, monsters[i], Vector2.ZERO, 0.0 if _underground[i] == 1 else delta)
			_make_room(i, delta)
			_cheer(i, before)
		_view_sprites[i].modulate *= _mates_tint
		if _bones_of(i) != null:
			_bones[i].follow(_shadow_look(i))


func _cheer(i: int, before: float) -> void:
	if _cheering < 0.0 or _bones_of(i) == null:
		return
	var late: float = CHEER_LATER * (i % 4)
	if before <= late and _cheering > late:
		_bones[i].cheer()
	var hops: float = (_cheering - late) / CHEER_HOP
	if hops > 0.0 and hops < 2.0:
		_view_sprites[i].position += _view_sprites[i].basis.y.normalized() * absf(sin(PI * hops)) * CHEER_LIFT * _sprite_size(i) / monsters[i].radius


# Chi gli sta addosso, o subito dietro o davanti, si vede farsi da parte di fianco: così non resta coperto. Il suo
# posto vero non cambia: finita la scena torna lì.
func _make_room(i: int, delta: float) -> void:
	var here: Vector2 = Vector2(_views[i].global_position.x, _views[i].global_position.z)
	var off: Vector2 = here - _world_positions[_actor]
	var back: Vector2 = Vector2(_screen_right.y, -_screen_right.x)
	var side: float = off.dot(_screen_right)
	var deep: float = off.dot(back)
	var room: float = _actor_room + _sprite_size(i) * 0.3
	if absf(side) >= room or absf(deep) >= _actor_room * ROOM_DEEP:
		return
	var way: float = 1.0 if side > 0.0 or (side == 0.0 and i % 2 == 0) else -1.0
	_place_view(i, here.move_toward(_world_positions[_actor] + _screen_right * way * room * 1.02 + back * maxf(deep, 0.3), delta * ROOM_SPEED))


# --- Le carte del level-up (CardScene; il resto è in SquadCards) ---

## Chi riceve la carta guardata. Parte subito, dentro on_cast_wanted.
signal cast_told(cast: CardCast)


func on_cast_wanted(card: CardData, turn: float, card_config: CardSceneConfig) -> void:
	if _is_set_up and _actor < 0 and _scene_spots.is_empty():
		cast_told.emit(_cards.start(card, turn, card_config))


func on_cast_seen(turn: float, tint: Color) -> void:
	_cards.see(turn, tint)


func on_cast_cheered() -> void:
	_cards.cheer()


func on_cast_released() -> void:
	_cards.release()


## La mossa da imparare, provata qui (MoveTrial): risponde con cast_told; il resto sono i suoi segnali.
func on_trial_wanted(monster: int, card_config: CardSceneConfig) -> void:
	if _is_set_up and _actor < 0 and _scene_spots.is_empty() and monster >= 0 and monster < monsters.size():
		cast_told.emit(_cards.start_trial(monster, card_config))


func on_trial_acted(move: TechniqueData, seconds: Vector3) -> void:
	_cards.act(move, seconds)


func on_trial_posed(at: Vector2, lift: float, looks_right: bool) -> void:
	_cards.pose(at, lift, looks_right)


func on_trial_leapt(seconds: float) -> void:
	_cards.leap(seconds)


## Il patto (PactFilm): questi mostri in fila, o nessuno (allora non si vede nessuno). Falso in row_told = non si può:
## il domatore è in sella a un mostro disegnato, e non può stare in piedi.
signal row_told(can: bool, sides: PackedFloat32Array, tallest: float)


func on_row_wanted(who: PackedInt32Array, film: PactFilmConfig) -> void:
	var can: bool = _is_set_up and _actor < 0 and _scene_spots.is_empty() and (_ridden < 0 or _steed)
	if can:
		_cards.line_up(who, film)
	var row: SquadRow = _cards.row()
	row_told.emit(can, row.sides if can else PackedFloat32Array(), row.tallest if can else 1.0)


func on_row_placed(spots: PackedVector2Array, toward: Vector2, turn: float) -> void:
	if _cards.row() != null:
		_cards.row().place(spots, toward, turn)


func on_row_lit(index: int) -> void:
	if _cards.row() != null:
		_cards.row().light(index)


func on_row_left(index: int) -> void:
	if _cards.row() != null:
		_cards.row().send_off(index)


## Un premio (PrizeFilm): tutti attorno alla sua luce. Falso in circle_told = non si può, come per la fila; poi quanto è
## grande ognuno, chi è a terra, chi passa sull'acqua, chi è in riserva, chi ha i posti delle mosse pieni; e
## se il domatore era in sella.
signal circle_told(can: bool, sizes: PackedVector2Array, down: PackedByteArray, floats: PackedByteArray, out: PackedByteArray, full: PackedByteArray, rides: bool)


func on_circle_wanted(film: PrizeFilmConfig) -> void:
	var can: bool = _is_set_up and _actor < 0 and _scene_spots.is_empty() and (_ridden < 0 or _steed)
	var sizes: PackedVector2Array = PackedVector2Array()
	var down: PackedByteArray = PackedByteArray()
	var floats: PackedByteArray = PackedByteArray()
	var out: PackedByteArray = PackedByteArray()
	var full: PackedByteArray = PackedByteArray()
	if can:
		_cards.gather(film)
		for i: int in monsters.size():
			sizes.append(_cards._size(i))
			down.append(int(_is_down(i)))
			floats.append(int(_floats(i)))
			out.append(int(_is_out(i)))
			full.append(int(config != null and config.move_slots > 0 and _technique_owner.count(i) >= config.move_slots))
	circle_told.emit(can, sizes, down, floats, out, full, _ridden >= 0)


func on_circle_placed(seats: PackedVector2Array, home: Vector2, turn: float) -> void:
	if _cards.circle() != null:
		_cards.circle().place(seats, home, turn)


func on_circle_called(monster: int, front: Vector2, can: bool) -> void:
	if _cards.circle() != null:
		_cards.circle().call_up(monster, front, can)


func on_circle_tried(monster: int) -> void:
	if _cards.circle() != null:
		_cards.try_by_light(monster)


func on_circle_veiled(active: bool) -> void:
	if _cards.circle() != null:
		_cards.circle().veil(active)


func on_circle_cheered(monster: int) -> void:
	if _cards.circle() != null:
		_cards.circle().cheer(monster)


func on_circle_settled() -> void:
	if _cards.circle() != null:
		_cards.circle().settle()


## Chi è appena entrato in campo col posto in più: lo si era visto lì.
func on_monster_put(monster: int, at: Vector2) -> void:
	if monster >= 0 and monster < monsters.size() and not _is_out(monster) and not _is_down(monster) and _arriving[monster] == 0:
		_cards.put(monster, _free_place(at, _floats(monster)))


func on_lane_told(from: Vector2, to: Vector2) -> void:
	_cards.clear_lane(from, to)


## Da collegare al segnale staged_changed di CardScene: finché dura, le scritte sopra i mostri aspettano.
func on_cards_staged(active: bool) -> void:
	_cards_staged = active


# --- Cimeli (mappa delle zone, ZonesRelics) ---

## Dopo quanto chi è appena entrato lancia la sua mossa gratis, per quanto aspetta un
## nemico, e quanto lontano lo cerca.
const FREE_LAUNCH_AFTER: float = 0.4
const FREE_LAUNCH_WAIT: float = 8.0
const FREE_LAUNCH_FAR: float = 14.0

# Il cavalcato attacca; quanto più in fretta attaccano tutti, quanto più forte colpiscono.
var _rider_fights: bool = false
var _haste: float = 1.0
var _bold: float = 1.0
# Chi deve ancora lanciare la sua mossa gratis (-1 = nessuno), e da quanto aspetta.
var _free_launcher: int = -1
var _free_age: float = 0.0


func on_rider_fights_changed(active: bool) -> void:
	_rider_fights = active


func on_haste_changed(factor: float) -> void:
	_haste = factor


func on_power_changed(factor: float) -> void:
	_bold = factor
	if not _is_set_up:
		return
	for i: int in monsters.size():
		_refresh_monster(i)
	_emit_base_damages()


## Tutte le mosse sono pronte.
func on_recharge_wanted() -> void:
	_cooldown_left.fill(0.0)
	technique_cooldowns_changed.emit(_cooldown_left)


## Da collegare al segnale recharge_wanted dei colpi dei frutti: le mosse di monster sono pronte seconds
## prima.
func on_fruit_recharge(monster: int, seconds: float) -> void:
	var changed: bool = false
	for slot: int in _cooldown_left.size():
		if _technique_owner[slot] == monster and _cooldown_left[slot] > 0.0:
			_cooldown_left[slot] = maxf(_cooldown_left[slot] - seconds, 0.0)
			changed = true
	if changed:
		technique_cooldowns_changed.emit(_cooldown_left)


## Il mostro lancia una sua mossa senza pagarla né farla ricaricare, appena il Focus è
## chiuso, la coda è vuota e c'è un nemico a tiro.
func on_free_launch_wanted(monster: int) -> void:
	_free_launcher = monster
	_free_age = 0.0


func _update_free_launch(sim_delta: float) -> void:
	if _free_launcher < 0 or _focus_active or sim_delta <= 0.0:
		return
	var m: int = _free_launcher
	_free_age += sim_delta
	if m >= monsters.size() or _is_out(m) or _is_down(m) or _run_over or _free_age > FREE_LAUNCH_WAIT:
		_free_launcher = -1
		return
	if _free_age < FREE_LAUNCH_AFTER or not _queue_slots.is_empty() or _launch_timer > 0.0 or _landing_wait > 0.0 or _launch_held \
			or _held[m] == 1 or _arriving[m] == 1 or _gather_left > 0.0 or m == _ridden or _obstacle_leap[m] == 1 or horde == null:
		return
	var from: Vector2 = _world_positions[m]
	var target: Vector2 = horde.nearest_enemy_position(from, FREE_LAUNCH_FAR)
	if not target.is_finite():
		return
	var best: int = -1
	for slot: int in _techniques.size():
		var move: TechniqueData = _techniques[slot]
		if _technique_owner[slot] != m or not move.strikes_at_launch() or move.fulfils_omens or from.distance_to(target) > _reach_of(move):
			continue
		if best < 0 or move.damage > _techniques[best].damage:
			best = slot
	if best < 0:
		return
	_free_launcher = -1
	_hold_position[m] = from
	_open_burst()
	var circle: bool = _techniques[best].shape == TechniqueData.Shape.CIRCLE
	var recharge: float = _cooldown_left[best]
	_launch(best, target if circle else from, target if circle else from + from.direction_to(target) * _techniques[best].attack_range)
	_cooldown_left[best] = recharge
	technique_cooldowns_changed.emit(_cooldown_left)


# Fin dove arriva una mossa lanciata da ferma.
func _reach_of(move: TechniqueData) -> float:
	return move.radius if move.shape == TechniqueData.Shape.NO_AIM else move.attack_range + (move.radius if move.shape == TechniqueData.Shape.CIRCLE else 0.0)


# Il mostro cavalcato: dove sta il domatore, col saltello di chi corre.
# Sugli ostacoli non può finire: cammina il domatore, che ci si ferma contro. Un salto
# che stava facendo finisce qui.
func _carry(i: int, data: MonsterData, sim_delta: float) -> void:
	_cancel_obstacle_leap(i)
	_offsets[i] = Vector2.ZERO
	var step: Vector2 = _tamer_pos - _world_positions[i]
	_place_view(i, _tamer_pos)
	_set_underground(i, false, _tamer_pos)
	if absf(step.dot(_screen_right)) > FACING_MIN_STEP:
		_view_sprites[i].flip_h = (step.dot(_screen_right) > 0.0) != _faces_right(i)
	_animate(i, data, step, sim_delta)
	_world_positions[i] = _tamer_pos
	saddle_changed.emit(_saddle_of(i), 1.0 if _view_sprites[i].flip_h != _faces_right(i) else -1.0)


# Il punto della schiena segnato nel disegno, dove sta adesso.
func _saddle_of(i: int) -> Transform3D:
	var sprite: Sprite3D = _view_sprites[i]
	var stage: StageData = _current_stage(i)
	var point: Vector2 = stage.saddle_point if stage != null and stage.saddle_point != Vector2.ZERO else SADDLE_POINT
	var tall: float = sprite.texture.get_height() * sprite.pixel_size
	var at := Vector3((point.x - 0.5) * sprite.texture.get_width() * sprite.pixel_size, (1.0 - point.y) * tall, 0.0)
	if sprite.flip_h:
		at.x = -at.x
	var drawn: Transform3D = sprite.global_transform
	var turned: Basis = drawn.basis.orthonormalized()
	if _bones_of(i) != null:
		# La schiena si muove con le ossa: il punto va dove lo porta la sua, e si piega con lei.
		# Si piega in piedi, non lungo il foglio inclinato: così resta girato dalla stessa parte.
		var back: Vector4 = _bones[i].seat_at(point)
		at = Vector3(back.x, back.y, back.z)
		turned = Basis(Vector3(turned.z.x, 0.0, turned.z.z).normalized(), back.w) * turned
	return Transform3D(turned, drawn * at - _views[i].global_position)


# Mette il mostro i in un punto della mappa, con i piedi sul terreno.
func _place_view(i: int, at: Vector2) -> void:
	var place: Vector3 = TerrainData.ground(terrain, at)
	_views[i].global_position = place
	if terrain != null and i < _shadows.size() and _shadows[i] != null:
		(_shadows[i].material_override as ShaderMaterial).set_shader_parameter(&"feet_height", place.y)


## Da collegare al segnale spotlight_changed del menu del Focus: il mostro in
## risalto (-1 = nessuno) si accende di un contorno del colore del suo elemento.
func on_spotlight_changed(monster: int, _reach: float) -> void:
	_spotlight = monster


# Il contorno luminoso dello sprite del mostro i: un riquadro un po' più
# grande dello sprite, attaccato a lui (ne segue salti e pieghe) e appena
# dietro, che lo shader riempie con la sagoma allargata.
func _apply_glow(i: int, texture: Texture2D) -> void:
	if focus_glow == null:
		return
	while _glows.size() <= i:
		_glows.append(null)
		_glow_amount.append(0.0)
		_shot_glow_left.append(0.0)
	var sprite: Sprite3D = _view_sprites[i]
	var glow: MeshInstance3D = _glows[i]
	if glow == null:
		glow = MeshInstance3D.new()
		glow.name = "FocusGlow"
		glow.mesh = QuadMesh.new()
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = load("res://shaders/sprite_glow.gdshader") as Shader
		material.render_priority = -1
		glow.material_override = material
		glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		glow.visible = false
		sprite.add_child(glow)
		_glows[i] = glow
	var side: Vector2 = Vector2(texture.get_width(), texture.get_height()) * sprite.pixel_size
	# Il margine attorno allo sprite: quanto serve al contorno, più un filo.
	var margin: float = focus_glow.width * 1.6
	var quad: QuadMesh = glow.mesh as QuadMesh
	quad.size = side * (1.0 + margin * 2.0)
	quad.center_offset = Vector3(0.0, side.y * 0.5, GLOW_BEHIND)
	var look: ShaderMaterial = glow.material_override as ShaderMaterial
	look.set_shader_parameter(&"sprite", texture)
	look.set_shader_parameter(&"margin", margin / (1.0 + margin * 2.0))
	# Lo spessore è uguale in larghezza e altezza (in unità), anche se lo sprite non è quadrato.
	look.set_shader_parameter(&"width", Vector2(focus_glow.width * side.y / side.x, focus_glow.width))
	var color: Color = monsters[i].primary_type.color if monsters[i].primary_type != null else Color.WHITE
	look.set_shader_parameter(&"glow_color", color.lerp(Color.WHITE, focus_glow.whiten))


# Il contorno si accende (a tempo reale) sul mostro in risalto e, per un
# attimo, su chi ha appena lanciato; respira piano
# e segue lo specchiarsi dello sprite.
func _update_glows(delta: float) -> void:
	if focus_glow == null:
		return
	_glow_time += delta
	var breath: float = 1.0 - focus_glow.pulse_amount * (0.5 + 0.5 * sin(_glow_time * TAU * focus_glow.pulse_hz))
	for i: int in _glows.size():
		var glow: MeshInstance3D = _glows[i]
		if glow == null:
			continue
		_shot_glow_left[i] = maxf(_shot_glow_left[i] - delta, 0.0)
		var target: float = 1.0 if i == _spotlight or i == _ridden or _shot_glow_left[i] > 0.0 else 0.0
		_glow_amount[i] = move_toward(_glow_amount[i], target, delta * focus_glow.fade_speed)
		glow.visible = _glow_amount[i] > 0.0 and _view_sprites[i].visible
		if _bones_of(i) != null:
			var tone: Color = (glow.material_override as ShaderMaterial).get_shader_parameter(&"glow_color")
			_bones[i].glow(_glow_amount[i] * breath * focus_glow.strength if glow.visible else 0.0, tone, focus_glow.width)
		if glow.visible:
			var look: ShaderMaterial = glow.material_override as ShaderMaterial
			look.set_shader_parameter(&"strength", _glow_amount[i] * breath * focus_glow.strength)
			look.set_shader_parameter(&"flip", _view_sprites[i].flip_h)


func _current_tilt() -> float:
	return _camera_tilt if _camera_tilt >= 0.0 else camera_config.tilt_degrees


## Da collegare al segnale focus_changed del sistema Tempo.
func on_focus_changed(active: bool) -> void:
	_focus_active = active
	if not active:
		_launch_timer = 0.0  # la prima della coda parte subito
		_landing_wait = 0.0
		_open_burst()


## Da collegare al segnale technique_confirmed della mira: mette in coda.
func on_technique_confirmed(slot: int, a: Vector2, b: Vector2) -> void:
	# Uno slot che non c'è (per esempio -1) non deve mettere in coda l'ultima.
	if slot < 0 or slot >= _technique_owner.size():
		return
	var monster: int = _technique_owner[slot]
	# Sequenze (Davide, 2026-12-05): lo stesso mostro può avere più tecniche
	# in coda, ma diverse; se è fermo per altro (uno scatto in corso) no.
	var repeat: int = _queued_count(monster)
	var gems: Array[MoveGemData] = _queue_gems(slot)
	if _run_over or _queue_slots.size() >= LinkRules.capacity(gems, config.queue_size) + _quick_place(slot) or _queue_slots.has(slot) or (_held[monster] == 1 and repeat == 0) or (_cooldown_left[slot] > 0.0 and not _inborn.works_late(monster)) or _arriving[monster] == 1 or _is_down(monster) or _is_out(monster) or _inborn.is_asleep(monster) or _seized.has(monster) or _inborn.shuts(monster, _techniques[slot]):
		return
	if _techniques[slot].helps_ally():
		var ally: int = _ally_near(slot, a)
		if ally == TechniqueData.ALLY_NONE:
			return
		_techniques[slot].ally = ally
	var warm: bool = _is_warm(monster)
	_queue_from.append(_inborn.start_for(slot, a, b))
	_queue_slots.append(slot)
	_queue_a.append(a)
	_queue_b.append(b)
	if repeat == 0:
		_held[monster] = 1
		_hold_position[monster] = _standing_at(monster)
		_cancel_sit_leap(monster)
	if links_config != null:
		var place: int = gems.size() - 1
		technique_priced.emit(LinkRules.gem_cost(gems, place), LinkRules.is_loan(gems, place) or warm, LinkRules.is_gifted(gems, place), LinkRules.waives_repeat(gems, place))
	elif warm:
		technique_priced.emit(0.0, true, false, false)
	var debt: PassiveData = _inborn.with(monster, PassiveData.Effect.BLOOD_DEBT)
	if debt != null:
		debt_opened.emit(debt.heal_fraction)
	technique_queued.emit(repeat)
	_tell_queue()


# Lesto: il posto in più della sua mossa senza danno, con la mossa entering in coda.
func _quick_place(entering: int) -> int:
	var moves: Array[TechniqueData] = []
	var owners: PackedInt32Array = PackedInt32Array()
	for slot: int in _queue_slots + PackedInt32Array([entering]):
		moves.append(_techniques[slot])
		owners.append(_technique_owner[slot])
	return LinkRules.quick_place(moves, owners, _inborn.shining(), _inborn.spare_places)


# La coda è cambiata: lo sanno tutti, e la mira sa da dove partono le mosse.
func _tell_queue() -> void:
	_tell_warm()
	technique_queue_changed.emit(_queue_slots)
	_inborn.tell_starts()
	_inborn.tell_only()


# Via dalla coda la mossa del posto k.
func _forget_queued(k: int) -> void:
	_queue_slots.remove_at(k)
	_queue_a.remove_at(k)
	_queue_b.remove_at(k)
	_queue_from.remove_at(k)


# L'alleato più vicino al punto at che la mossa può aiutare adesso.
func _ally_near(slot: int, at: Vector2) -> int:
	return AllyAim.nearest(_techniques[slot].ally_target, _technique_owner[slot], at, _tamer_pos, true, _world_positions, _down, _team)


# Dov'è un alleato adesso.
func _ally_place(ally: int) -> Vector2:
	return _world_positions[ally] if ally >= 0 else _tamer_pos


# La tecnica del mostro della carta (con due mostri della stessa linea, solo la
# sua copia); -1 se non c'è.
func _card_slot(card: CardData) -> int:
	for k: int in _technique_sources.size():
		if _technique_sources[k] == card.technique and (card.monster < 0 or _technique_owner[k] == card.monster):
			return k
	return -1


## Da collegare al segnale card_applied della progressione: una carta che
## riguarda una tecnica di questa squadra ne cambia un numero (un
## potenziamento, o un numero preciso nelle prove); una carta statistica fa
## crescere una statistica di un mostro (vedi _stat_multiplier).
func on_card_applied(card: CardData) -> void:
	if card.kind == CardData.Kind.STAT:
		if not _is_set_up or card.monster < 0 or card.monster >= monsters.size():
			return
		_card_growth[card.monster * MonsterData.STAT_NAMES.size() + card.stat] += card.stat_bonus
		_refresh_monster(card.monster)
		return
	if card.kind == CardData.Kind.UPGRADE:
		_apply_upgrade(card)
		return
	if card.kind == CardData.Kind.GEM:
		set_gem(_card_slot(card), card.gem)
		return
	if card.kind != CardData.Kind.TECHNIQUE:
		return
	var slot: int = _card_slot(card)
	if slot == -1:
		return
	var base: TechniqueData = _technique_bases[slot]
	if not card.property in base:
		push_warning("Carta %s: la tecnica non ha un numero che si chiama %s." % [card.display_name, card.property])
		return
	# La carta cambia la base; poi quella in campo si ricalcola, così la
	# statistica del mostro si applica una volta sola.
	base.set(card.property, card.apply_to(base.get(card.property)))
	_techniques[slot].set(card.property, base.get(card.property))
	_refresh_technique(slot)


# Una carta di potenziamento (UPGRADE): la mossa della carta, del mostro della
# carta (-1: il primo che ce l'ha), prende ancora una volta il tipo della
# carta, se le regole lo permettono (solo un numero che la mossa ha, al
# massimo 3 tipi per mossa e ogni tipo al massimo 3 volte: move_upgrades di
# config). Come le carte di prima cambia la copia base, così la statistica
# del mostro si applica una volta sola: ogni numero del tipo passa da file x
# (1 + step x volte prima) a file x (1 + step x volte dopo), cioè la crescita
# si somma (+20%, +40%, +60%) e non si moltiplica su se stessa.
func _apply_upgrade(card: CardData) -> void:
	var rules: MoveUpgradesConfig = config.move_upgrades if config != null else null
	if not _is_set_up or rules == null or card.technique == null:
		return
	var slot: int = -1
	for k: int in _technique_sources.size():
		if _technique_sources[k] == card.technique and (card.monster < 0 or _technique_owner[k] == card.monster):
			slot = k
			break
	if slot == -1:
		return
	var kind: MoveUpgradeData = rules.kind(card.upgrade)
	if kind == null:
		var alteration: MoveAlterationData = rules.alteration_of(_technique_sources[slot], card.upgrade)
		if alteration == null:
			push_warning("Carta %s: %s non ha un potenziamento che si chiama %s." % [card.display_name, _technique_sources[slot].display_name, card.upgrade])
			return
		_apply_alteration(slot, alteration)
		return
	var taken: Dictionary = _technique_upgrades[slot]
	if not kind.applies_to(_technique_sources[slot]) or not rules.can_take(taken, kind.id, kind.max_times):
		push_warning("Carta %s: %s non può prendere %s (%s)." % [card.display_name, _technique_sources[slot].display_name, kind.display_name, rules.summary(taken)])
		return
	var times: int = taken.get(kind.id, 0)
	var ratio: float = kind.factor(times + 1) / kind.factor(times)
	var base: TechniqueData = _technique_bases[slot]
	for property: String in kind.properties:
		if not property in base:
			continue
		base.set(property, float(base.get(property)) * ratio)
		_techniques[slot].set(property, base.get(property))
	taken[kind.id] = times + 1
	_refresh_technique(slot)
	_emit_upgrades()


# Un'alterazione (passo M10) sulla mossa dello slot: una volta sola e solo
# se la mossa ha ancora posto fra i suoi 3 tipi (stessa regola dei numeri),
# e solo se è già nel gioco. Scambio e Stato più forte cambiano i numeri
# della copia base adesso, come i potenziamenti di numeri (così la
# statistica del mostro si applica una volta sola); la Raffica non cambia
# niente adesso: vale al lancio, se la mossa è nella posizione giusta della
# raffica (_burst_alterations).
func _apply_alteration(slot: int, alteration: MoveAlterationData) -> void:
	var rules: MoveUpgradesConfig = config.move_upgrades
	var taken: Dictionary = _technique_upgrades[slot]
	if not rules.alterations.is_in_game(alteration, _technique_sources[slot]) or not rules.can_take(taken, alteration.id, 1):
		push_warning("%s non può prendere l'alterazione %s (%s)." % [_technique_sources[slot].display_name, alteration.id, rules.summary(taken, _technique_sources[slot])])
		return
	if alteration.is_permanent():
		var base: TechniqueData = _technique_bases[slot]
		alteration.apply_to(base)
		for property: String in alteration.properties():
			if property in base:
				_techniques[slot].set(property, base.get(property))
	taken[alteration.id] = 1
	_refresh_technique(slot)
	_emit_upgrades()


# Raffica (alterazioni, passo M10): al lancio della tecnica dello slot,
# cambia i numeri della tecnica in campo per le alterazioni di Raffica che ha
# preso, se la sua posizione nella raffica le fa valere. Restituisce i numeri
# di prima (nome -> valore), da rimettere subito dopo il lancio (vuoto se
# niente è cambiato). La raffica è _burst_slots: la prima è quella partita
# per prima dopo la chiusura del Focus, l'ultima quella che lascia la coda
# vuota.
#
# technique è la tecnica in campo, o la copia da prevedere; burst la raffica
# intera; first e last se è la prima e l'ultima.
func _burst_alterations(slot: int, technique: TechniqueData, burst: PackedInt32Array, first: bool, last: bool) -> Dictionary:
	var before: Dictionary = {}
	var rules: MoveUpgradesConfig = config.move_upgrades if config != null else null
	var taken: Dictionary = _technique_upgrades[slot] if slot < _technique_upgrades.size() else {}
	if rules == null or taken.is_empty():
		return before
	var others: int = 0
	var same_element: bool = false
	for k: int in burst:
		if k == slot or k < 0 or k >= _techniques.size():
			continue
		others += 1
		if _techniques[k].type == technique.type:
			same_element = true
	for id: StringName in taken.keys():
		var alteration: MoveAlterationData = rules.alteration_of(_technique_sources[slot], id)
		if alteration == null or alteration.is_permanent():
			continue
		var times: int = alteration.burst_times(first, last, others, same_element)
		if times <= 0:
			continue
		for property: String in alteration.properties():
			if property in technique and not before.has(property):
				before[property] = technique.get(property)
		alteration.apply_to(technique, times)
	return before


## I potenziamenti presi dalle mosse del mostro monster, nell'ordine dei suoi
## posti (come moves_of): per le prove.
func upgrades_of(monster: int) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for slot: int in _techniques.size():
		if _technique_owner[slot] == monster:
			list.append(_technique_upgrades[slot].duplicate())
	return list


func _emit_upgrades() -> void:
	var upgrades: Array = []
	for taken: Dictionary in _technique_upgrades:
		upgrades.append(taken.duplicate())
	technique_upgrades_changed.emit(upgrades)
	_emit_gems()


## Da collegare al segnale gather_requested del sistema All-Out: la squadra
## si raccoglie al centro per tanti secondi, poi ognuno torna nella sua zona.
func on_gather_requested(seconds: float) -> void:
	_gather_left = seconds
	if not _has_obstacles():
		return
	# Un ostacolo può tenere un mostro lontano dal suo posto: corre da dove si vede.
	for i: int in _offsets.size():
		_offsets[i] = _world_positions[i] - _tamer_pos


## Da collegare al segnale run_ended del sistema Run: a run finita non si lancia più.
func on_run_ended(_survived: bool, _elapsed: float) -> void:
	_run_over = true


# Quante tecniche di questo mostro sono in coda adesso.
func _queued_count(monster: int) -> int:
	var count: int = 0
	for queued: int in _queue_slots:
		if _technique_owner[queued] == monster:
			count += 1
	return count


## Da collegare al segnale monster_knocked_out di MonsterHealth (vita dei
## mostri, V5): il mostro va a terra dove si trova. Non attacca, non si
## muove; le sue tecniche in coda saltano e il Focus speso è perso (deciso
## da Davide); la tempesta d'aghi o la Luce esca in corso finiscono.
func on_monster_knocked_out(monster: int) -> void:
	if not _is_set_up or monster < 0 or monster >= monsters.size():
		return
	on_monster_seized(monster, Vector2.INF, 0.0)
	_grow_down(monster + 1)
	_fear.reset(monster)
	_sprint.reset(monster)
	_streak.knocked_out(monster)
	_wakes.reset(monster)
	_plates.knocked_out(monster)
	_prints.reset(monster)
	_down[monster] = 1
	_pieces.mate_fell(monster)
	# Chi vola cade: a terra sta dove si cammina, così il domatore ci arriva.
	_down_at[monster] = _free_place(_world_positions[monster], false)
	_dashing[monster] = 0
	_leap_height[monster] = 0.0
	_leap_lift[monster] = 0.0
	_surface_left[monster] = 0.0
	_cancel_sit_leap(monster)
	_cancel_obstacle_leap(monster)
	_set_underground(monster, false, _down_at[monster])
	if _lure_left[monster] > 0.0:
		_end_lure(monster)
	var s: int = 0
	while s < _storms.size():
		if _storms[s][0] == monster:
			_storms.remove_at(s)
		else:
			s += 1
	# Le sue tecniche in coda saltano, senza ridare il Focus.
	var k: int = 0
	var removed: bool = false
	while k < _queue_slots.size():
		if _technique_owner[_queue_slots[k]] == monster:
			_forget_queued(k)
			removed = true
			if links_config != null:
				technique_lost.emit(k)
		else:
			k += 1
	_held[monster] = 0
	_charges.reset(monster)
	_inborn.settle(monster)
	_inborn.release_mate(monster)
	_inborn.refresh()
	_inborn.mate_fell(monster)
	if removed:
		_tell_queue()
	# A terra non salva il domatore (V6): lo si dice al domatore.
	_emit_rescue()
	_trophies.mate_fell(monster)


## Da collegare al segnale monster_revived di MonsterHealth: si rialza dove
## era caduto e torna nella sua zona da solo.
func on_monster_revived(monster: int, _by_tamer: bool) -> void:
	if monster < 0 or monster >= _down.size() or _down[monster] == 0:
		return
	_down[monster] = 0
	if monster < monsters.size() and _arriving[monster] == 0:
		_offsets[monster] = _down_at[monster] - _tamer_pos
	if monster < _view_sprites.size():
		_view_sprites[monster].rotation.z = 0.0
		_view_sprites[monster].modulate = Color.WHITE
	if _bones_of(monster) != null:
		_bones[monster].rise()
	_inborn.refresh()
	_emit_rescue()


# Chi è tenuto fermo dal boss (ZonesVisit): dove, e quanto alto da terra.
var _seized: Dictionary[int, Vector3] = {}


## Da collegare al segnale monster_seized di ZonesVisit: il mostro resta qui, alto tanto da terra, e non fa
## niente (at infinito = di nuovo libero, e torna al suo posto da solo). Le sue mosse in coda tornano col loro Focus.
func on_monster_seized(monster: int, at: Vector2, lift: float) -> void:
	if not _is_set_up or monster < 0 or monster >= monsters.size():
		return
	if at.is_finite():
		if _is_out(monster) or _is_down(monster):
			return
		_withdraw_techniques(monster)
		_charges.reset(monster)
		_end_spring(monster)
		_fear.reset(monster)
		_sprint.reset(monster)
		_inborn.settle(monster)
		_dashing[monster] = 0
		_burrow_dash[monster] = 0
		_formation[monster] = 0
		_surface_left[monster] = 0.0
		_emerge_left[monster] = 0.0
		_leap_height[monster] = 0.0
		_hits_left[monster] = 0
		_held[monster] = 0
		_cancel_sit_leap(monster)
		_cancel_obstacle_leap(monster)
		_set_underground(monster, false, at)
		if _lure_left[monster] > 0.0:
			_end_lure(monster)
		_seized[monster] = Vector3(at.x, lift, at.y)
		if _bones_of(monster) != null and not _calm_seat:
			_bones[monster].hurt()
	elif _seized.has(monster):
		_seized.erase(monster)
		_leap_lift[monster] = 0.0
		_offsets[monster] = _world_positions[monster] - _tamer_pos
	else:
		return
	seized_changed.emit(PackedInt32Array(_seized.keys()))


## Da collegare al segnale monster_benched della sfida (brughiera): resta qui a guardare chi combatte, e non fa
## niente (INF = di nuovo libero).
func on_monster_benched(monster: int, at: Vector2) -> void:
	_calm_seat = true
	on_monster_seized(monster, at, 0.0)
	_calm_seat = false


var _calm_seat: bool = false


# Nella mano, o sotto: ci arriva in un attimo e lì resta.
func _keep_seized(i: int, sim_delta: float) -> void:
	var held: Vector3 = _seized[i]
	var at: Vector2 = _world_positions[i].move_toward(Vector2(held.x, held.z), SEIZED_SPEED * sim_delta)
	_leap_lift[i] = move_toward(_leap_lift[i], held.y, SEIZED_SPEED * sim_delta)
	_offsets[i] = at - _tamer_pos
	_place_view(i, at)
	_animate(i, monsters[i], Vector2.ZERO, sim_delta)
	_world_positions[i] = at


## Vero se il mostro i è a terra (KO).
func _is_down(i: int) -> bool:
	return i < _down.size() and _down[i] == 1


func _grow_down(count: int) -> void:
	if _down.size() < count:
		_down.resize(count)
		_down_at.resize(count)


# Lo sprite del mostro a terra: steso su un fianco e spento, sempre rivolto
# alla camera (inclinazione e rotazione come gli altri sprite). Chi ha le ossa cade da sé, e
# finisce di cadere anche se il gioco si è fermato perché la partita è persa.
func _lay_down(i: int, sim_delta: float, delta: float) -> void:
	var sprite: Sprite3D = _view_sprites[i]
	var bones: FieldBones = _bones_of(i)
	var high: float = sprite.position.y
	var lean: float = deg_to_rad(config.knocked_out_lean_degrees) if config != null and bones == null else 0.0
	sprite.rotation = Vector3(deg_to_rad(-_current_tilt()), deg_to_rad(_camera_turn), lean if sprite.flip_h else -lean)
	sprite.position = Vector3.ZERO
	sprite.scale = Vector3.ONE
	sprite.modulate = config.knocked_out_tint if config != null else Color.WHITE
	if bones != null:
		# Chi galleggiava scende, non sparisce dall'aria.
		sprite.position.y = move_toward(high, 0.0, delta * FALL_SPEED / monsters[i].radius)
		bones.fall()
		bones.advance(0.0, false, false, sim_delta if sim_delta > 0.0 else delta)
		bones.follow(_shadow_look(i))


## Da collegare al segnale unqueue_requested della ruota: toglie l'ultima.
func on_unqueue_requested() -> void:
	if _queue_slots.is_empty():
		return
	var last: int = _queue_slots.size() - 1
	var owner: int = _technique_owner[_queue_slots[last]]
	_forget_queued(last)
	# Resta fermo se ha ancora altre tecniche in coda.
	_held[owner] = 1 if _queued_count(owner) > 0 else 0
	technique_unqueued.emit()
	_tell_queue()


## Da collegare al segnale terrified_changed dell'orda.
func on_terrified_changed(positions: PackedVector2Array) -> void:
	_prey = positions


## Da collegare al segnale damaged del domatore (ha perso HP): Riposte lo vendica.
func on_tamer_damaged(_amount: int) -> void:
	_since_tamer_hit = 0.0
	_fear.tamer_hit(Vector2.INF)
	_calm.tamer_hurt()
	_riddles.tamer_hurt()
	_inborn.tamer_struck()


## Da collegare al segnale enemies_struck dell'orda: count nemici hanno preso
## il colpo di lancio della tecnica technique del mostro source (o un colpo
## che carica la batteria), oppure, con technique vuota, il suo attacco base
## (la stoccata del furetto, che accende l'ardore). Batteria: la caricano.
func on_enemies_struck(count: int, source: int, technique: TechniqueData) -> void:
	if not _is_set_up or source < 0 or source >= monsters.size() or count <= 0 or _is_out(source):
		return
	# Senza tecnica: un attacco base a segno (la stoccata del furetto). L'ardore
	# cresce una volta per stoccata, quanti che siano i nemici presi.
	if technique == null:
		var data: MonsterData = monsters[source]
		if data.ardor_max > 0.0 and data.ardor_per_thrust > 0.0:
			_gain_ardor(source, data.ardor_per_thrust)
		# Battito: ogni ago della Raffica a segno (uno per colpo che vola).
		if data.heartbeat_max > 0.0 and data.heartbeat_per_needle > 0.0:
			_gain_heartbeat(source, data.heartbeat_per_needle * count)
		return
	_mixed.struck(source, technique)
	_riddles.struck(count)
	if technique.glide_height > 0.0:
		_gauges.rise(source, count)
		deed_done.emit(&"GLIDED", count, source)
	# La fame: i morsi di Chomp la calano un po'.
	if technique.hunger_relief_per_hit > 0.0 and monsters[source].hunger_max > 0.0:
		_set_hunger(source, _hunger[source] - technique.hunger_relief_per_hit * count)
	# Battito: gli aghi delle mosse che lo fanno salire (Needlestorm).
	if technique.heartbeat_per_hit > 0.0 and monsters[source].heartbeat_max > 0.0:
		_gain_heartbeat(source, technique.heartbeat_per_hit * count)
	# La batteria: ogni nemico preso da una mossa che carica (Forked
	# Lightning, i fulmini di Stormcatcher) la carica di battery_per_hit.
	if technique.battery_per_hit > 0 and monsters[source].battery_sparks > 0:
		_charge_battery(source, monsters[source], count * technique.battery_per_hit)


## Da collegare al segnale enemies_defeated_by dell'orda. La fame (tasso):
## ogni nemico che sbrana col suo attacco base la fa calare.
func on_enemies_defeated_by(sources: PackedInt32Array, techniques: Array[TechniqueData], kinds: Array[EnemyData], corrupted: PackedByteArray, causes: PackedByteArray, positions: PackedVector2Array) -> void:
	if not _is_set_up:
		return
	# Colpo singolo forte, Finale (passo M20): se il colpo di una mossa lanciata
	# da poco uccide, la sua ricarica che resta si accorcia (una volta per lancio).
	for k: int in techniques.size():
		var killer: TechniqueData = techniques[k]
		if killer == null or causes[k] != Horde.KILL_HIT or not _kill_recharge_armed.has(killer):
			continue
		_kill_recharge_armed.erase(killer)
		var slot: int = _techniques.find(killer)
		if slot != -1 and _cooldown_left[slot] > 0.0:
			_cooldown_left[slot] *= killer.kill_recharge
			technique_cooldowns_changed.emit(_cooldown_left)
	_scraps.fell(kinds, positions)
	if interlocks_config != null and corrupted.has(1):
		_harvest(corrupted, kinds, positions)
	for k: int in sources.size():
		if sources[k] < 0 or sources[k] >= monsters.size():
			continue
		_renew_boosts(sources[k])
		# La fame: ogni nemico che sbrana (ucciso da un colpo del suo attacco
		# base) la fa calare.
		var data: MonsterData = monsters[sources[k]]
		if data.hunger_max > 0.0 and data.hunger_per_kill > 0.0 and techniques[k] == null and causes[k] == Horde.KILL_HIT:
			_set_hunger(sources[k], _hunger[sources[k]] - data.hunger_per_kill)


# Incastro (corrotto e Potenziamento): ogni corrotto battuto allunga i potenziamenti della
# squadra, ognuno fino a un massimo per lancio.
func _harvest(corrupted: PackedByteArray, kinds: Array[EnemyData], positions: PackedVector2Array) -> void:
	var seconds: float = 0.0
	var spots: PackedVector2Array = PackedVector2Array()
	for k: int in corrupted.size():
		if corrupted[k] == 1:
			seconds += interlocks_config.harvest_seconds * (0.5 if kinds[k] != null and kinds[k].stagger_hits > 0 else 1.0)
			spots.append(positions[k])
	var given: Dictionary[TechniqueData, float] = {}
	for boost: Array in _boosts:
		var slot: int = boost[1]
		if slot >= 0 and slot < _techniques.size() and is_finite(boost[4] as float):
			boost[4] += _harvest_for(_techniques[slot], seconds, given)
	for technique: TechniqueData in _techniques:
		if technique.effect == TechniqueData.Effect.HEARTBEAT_RUSH:
			for m: int in _heartbeat_hold.size():
				if _heartbeat_hold[m] > 0.0:
					_heartbeat_hold[m] += _harvest_for(technique, seconds, given)
		elif technique.overclock_count > 0 and _overclock_left > 0.0:
			_overclock_left += _harvest_for(technique, seconds, given)
		elif technique.sharpens():
			_mixed.lengthen(_harvest_for(technique, seconds, given))
	for technique: TechniqueData in given:
		_harvested[technique] = _harvested.get(technique, 0.0) + given[technique]
	if not given.is_empty():
		interlock_worked.emit(TypeData.ElementState.CORRUPTED, spots)
		_riddles.locked()


# Di quanto si allunga adesso quello che ha dato la mossa: lo stesso per tutti quelli che ce
# l'hanno (given lo ricorda), e mai oltre il massimo.
func _harvest_for(technique: TechniqueData, seconds: float, given: Dictionary[TechniqueData, float]) -> float:
	if not technique.has_skeleton(TechniqueData.Skeleton.BOOST):
		return 0.0
	var more: float = clampf(interlocks_config.harvest_max - _harvested.get(technique, 0.0), 0.0, seconds)
	if more > 0.0:
		given[technique] = more
	return more


# Incoraggia con la sua alterazione: chi è incoraggiato ha finito un nemico, e la
# durata riparte.
func _renew_boosts(monster: int) -> void:
	for boost: Array in _boosts:
		var slot: int = boost[1]
		if boost[0] == monster and slot >= 0 and slot < _techniques.size() and _techniques[slot].renews_on_kill:
			boost[4] = maxf(boost[4], _techniques[slot].duration)


## Da collegare al segnale position_changed del domatore.
func on_tamer_position_changed(tamer_position: Vector3) -> void:
	var before: Vector2 = _tamer_pos
	_tamer_pos = Vector2(tamer_position.x, tamer_position.z)
	if _is_set_up and _tamer_pos != before and _tamer_pos.distance_to(before) < STEP_JUMP:
		_gauges.walked(_tamer_pos.distance_to(before), _ridden >= 0)


## Da collegare al segnale layout_changed del sistema delle zone.
func on_layout_changed(around_radius: float, field: PackedVector2Array, screen: PackedVector2Array) -> void:
	_around_radius = around_radius
	_field = field
	# L'anello del Perimetro passa a metà tra il bordo del Campo e quello dello schermo.
	_loop.clear()
	for k: int in field.size():
		_loop.append((field[k] + screen[k]) * 0.5)
	_loop_starts.clear()
	_loop_length = 0.0
	for k: int in _loop.size():
		_loop_starts.append(_loop_length)
		_loop_length += _loop[k].distance_to(_loop[(k + 1) % _loop.size()])
	_side_steps = maxi(_loop.size() / 4, 1)
	# Con più di quattro punti le zone sono rotonde.
	_round_field = field[0].length() if _side_steps > 1 else 0.0
	_layout_ready = true
	_needs_placement = true


# Quanto è lungo un lato dell'anello del Perimetro (0 = alto, poi in senso orario).
func _side_length(side: int) -> float:
	return (_loop_length if side == 3 else _loop_starts[(side + 1) * _side_steps]) - _loop_starts[side * _side_steps]


func _side_start(side: int) -> float:
	return _loop_starts[side * _side_steps]


## Da collegare al segnale threat_updated dell'orda.
func on_threat_updated(has_enemies: bool, nearest_to_tamer: Vector2, side_counts: PackedInt32Array, strongest_on_screen: Vector2, densest_on_screen: Vector2) -> void:
	_has_enemies = has_enemies
	_nearest_enemy = nearest_to_tamer
	_strongest_enemy = strongest_on_screen
	_densest_group = densest_on_screen
	for k: int in 4:
		_side_counts[k] = side_counts[k]


## Da collegare al segnale level_changed dei Livelli dei mostri: il mostro
## monster è al livello level, e le sue statistiche crescono secondo il suo
## profilo (vedi _stat_multiplier).
func on_monster_level_changed(monster: int, level: int, _xp: float, _needed: float) -> void:
	if not _is_set_up or monster < 0 or monster >= monsters.size() or _level[monster] == level:
		return
	_train(monster, _level[monster], level)
	_level[monster] = level
	_refresh_monster(monster)


# Sistema nuovo: i punti dei livelli da from (escluso) a to, allenati dalle
# mosse che il mostro porta adesso. Restano anche se poi le cambia.
func _train(monster: int, from: int, to: int) -> void:
	if not _is_wide() or to <= from:
		return
	var trained: PackedInt32Array = PackedInt32Array()
	for slot: int in _technique_sources.size():
		if _technique_owner[slot] == monster:
			trained.append(_technique_sources[slot].trains)
	var points: PackedFloat32Array = stats_config.points_of_level(monsters[monster], trained, config.move_slots if config != null else 0)
	for stat: int in points.size():
		_level_points[monster * points.size() + stat] += points[stat] * (to - from)


## Da collegare al segnale path_chosen dell'evoluzione (arriva subito prima di
## stage_change_requested): la strada presa per lo stadio stage.
func on_path_chosen(monster: int, stage: int, path: GrowthPathData) -> void:
	if _is_set_up and monster >= 0 and monster < monsters.size():
		_paths[monster][stage] = path


func _is_wide() -> bool:
	return stats_config != null and stats_config.wide_scale


# Sistema nuovo: il valore di adesso di una statistica (50 = la media): quello
# di partenza, i livelli, gli stadi con le loro strade e le carte (+10% = 10
# punti). Uno stadio di cui non si è scelta la strada (chi arriva già
# cresciuto) prende quella della sua indole.
func _stat_value(monster: int, stat: MonsterData.Stat) -> float:
	var data: MonsterData = monsters[monster]
	var index: int = monster * MonsterData.STAT_NAMES.size() + stat
	var value: float = stats_config.start_value(data, stat) + _level_points[index] + _card_growth[index] / maxf(stats_config.point_share, 0.0001)
	for stage: int in range(1, _stage[monster] + 1):
		value += stats_config.stage_points
		var path: GrowthPathData = _paths[monster].get(stage, stats_config.path_of_nature(data))
		if path != null and path.has(stat):
			value += stats_config.path_points
	return value


func _emit_values(monster: int) -> void:
	if not _is_wide():
		return
	var values: PackedFloat32Array = PackedFloat32Array()
	for stat: int in MonsterData.STAT_NAMES.size():
		values.append(_stat_value(monster, stat as MonsterData.Stat))
	monster_values_changed.emit(monster, values)


## Da collegare al segnale leveled_up dei Livelli dei mostri: sopra il mostro
## sale per un attimo la scritta "Liv. N!". Il gioco non si ferma.
func on_monster_leveled_up(monster: int, level: int) -> void:
	if not _is_set_up or monster < 0 or monster >= monsters.size():
		return
	_level_labels[monster].text = "Liv. %d!" % level
	_level_label_left[monster] = LEVEL_LABEL_SECONDS


## Porta il mostro monster allo stadio stage (0 = il primo) a run in corso:
## cambiano sprite, grandezza, verso dello sprite e movimento, e le
## statistiche fanno il salto dell'evoluzione (vedi _stat_multiplier). Le
## tecniche nuove le aggiunge on_stage_change_requested. I mostri senza stadi
## restano come sono.
func set_stage(monster: int, stage: int) -> void:
	var data: MonsterData = monsters[monster]
	if data.stages.is_empty():
		return
	_stage[monster] = clampi(stage, 0, data.stages.size() - 1)
	_fruits.refresh(monster)
	_apply_sprite(monster)
	_emit_names()
	_emit_floats()
	_refresh_monster(monster)
	# Sotto e sopra: la carica c'è dallo stadio in cui va sotto terra.
	if data.burrow_charge_max > 0.0:
		_burrow_charge_shown[monster] = _burrow_charge[monster]
		burrow_charge_changed.emit(monster, _burrow_charge[monster], _burrow_max(monster))
	_gauges.grown(monster)
	_trophies.grown(monster)
	if _layout_ready:
		# Il movimento nuovo parte da dove il mostro è adesso.
		_start_behavior(monster, false)
	_inborn.refresh()
	# Medusa immortale: dallo stadio giusto può salvare il domatore.
	_emit_rescue()


## Da collegare al segnale stage_change_requested dell'evoluzione: il mostro
## monster evolve allo stadio stage. Cambiano sprite, grandezza e movimento
## (set_stage), arrivano le firme di quello stadio (con techniques_changed: in
## un posto libero, in fondo all'elenco; coi posti pieni il posto della mossa
## di catalogo scelta nella schermata dell'evoluzione, vedi _give_signature)
## e le statistiche fanno il salto. La passiva resta quella che ha. Sopra il mostro sale il suo nome nuovo.
func on_stage_change_requested(monster: int, stage: int) -> void:
	if not _is_set_up or monster < 0 or monster >= monsters.size():
		return
	var data: MonsterData = monsters[monster]
	if data.stages.is_empty() or stage <= _stage[monster] or stage >= data.stages.size():
		return
	var added: bool = false
	# Gli stadi saltati (non succede nel gioco, ma per sicurezza) danno anche le loro.
	for k: int in range(_stage[monster] + 1, stage + 1):
		for move: TechniqueData in data.stage_signature_moves(k):
			if _give_signature(monster, move):
				added = true
	set_stage(monster, stage)
	if added:
		technique_cooldowns_changed.emit(_cooldown_left)
		techniques_changed.emit(_techniques, _technique_owners(), _technique_owner)
		_emit_upgrades()
	_level_labels[monster].text = "%s!" % data.name_at(stage)
	_level_label_left[monster] = LEVEL_LABEL_SECONDS


## Da collegare al segnale recruit_moves_chosen del sistema Patto (arriva
## subito prima di pact_accepted): le mosse d'inizio scelte dal giocatore per
## la creatura dell'élite elite_id (piano delle mosse, M30).
func on_recruit_moves_chosen(elite_id: int, _slot: int, moves: Array[TechniqueData]) -> void:
	_recruit_moves[elite_id] = moves.duplicate()


## Da collegare al segnale recruit_passive_chosen del sistema Patto: la passiva non è a caso.
func on_recruit_passive_chosen(elite_id: int, _slot: int, passive: PassiveData) -> void:
	_recruit_passives[elite_id] = passive


## Da collegare al segnale pact_accepted del sistema Patto: il mostro dello
## slot se ne va con tutta la sua build e al suo posto entra la creatura della
## linea dell'élite (kind.monster), allo stadio 1, al livello del mostro che
## sostituisce (con l'offerta RECRUIT_LEVEL a quel livello), con una passiva a
## caso fra quelle del suo stadio 1, con le firme del suo stadio 1 e le mosse
## d'inizio scelte nella pagina delle mosse del patto (on_recruit_moves_chosen;
## senza scelta, le prime del gruppo d'inizio). Compare quando l'élite finisce
## di purificarsi (on_elite_purified). L'evoluzione, se il livello basta, la fa
## il sistema Evoluzione come sempre.
func on_pact_accepted(elite_id: int, kind: EnemyData, offer: PactOfferData, slot: int) -> void:
	var moves: Array[TechniqueData] = []
	moves.assign(_recruit_moves.get(elite_id, []))
	_recruit_moves.erase(elite_id)
	var chosen: PassiveData = _recruit_passives.get(elite_id)
	_recruit_passives.erase(elite_id)
	if not _is_set_up or kind == null or kind.monster == null or slot < 0 or slot > monsters.size():
		return
	# Uno slot in più: c'era posto in riserva, e nessuno se ne va. Il mostro
	# nuovo arriva al livello più basso di chi è in campo.
	var level: int = _lowest_field_level() if slot == monsters.size() else _level[slot]
	if offer != null and offer.effect == PactOfferData.Effect.RECRUIT_LEVEL:
		level = maxi(roundi(offer.amount), 1)
	var choices: Array[PassiveData] = kind.monster.passives
	var passive: PassiveData = choices.pick_random() if not choices.is_empty() else null
	if chosen != null:
		passive = chosen
	if slot == monsters.size():
		add_monster(kind.monster, level, passive, moves)
	else:
		replace_monster(slot, kind.monster, level, passive, moves)
	_arrivals[elite_id] = slot


## Da collegare al segnale elite_purified dell'orda: l'élite del patto è
## tornato carino ed è sparito; il mostro reclutato compare lì e corre al suo posto.
func on_elite_purified(id: int, position: Vector2, _height: float) -> void:
	if not _arrivals.has(id):
		return
	var slot: int = _arrivals[id]
	_arrivals.erase(id)
	if slot < _arriving.size() and _arriving[slot] == 1:
		_arrive(slot, position)


## Un mostro in più nella squadra (la riserva, R3 e R5): prende il primo numero
## libero, e il sistema Riserva lo mette fra quelli fuori. Il resto è come per
## replace_monster.
func add_monster(data: MonsterData, level: int, passive: PassiveData, start_moves: Array[TechniqueData] = []) -> void:
	if not _is_set_up or data == null:
		return
	monsters = monsters.duplicate()
	monsters.append(data)
	_resize_memory(monsters.size())
	_views.append(null)
	_view_sprites.append(null)
	_level_labels.append(_build_level_label())
	_joining = monsters.size() - 1
	replace_monster(_joining, data, level, passive, start_moves)
	_joining = -1


## Da collegare al segnale recruit_requested della riserva (tasto di debug F8):
## un mostro nuovo, come quello di un patto.
func on_recruit_requested(data: MonsterData) -> void:
	var choices: Array[PassiveData] = data.passives
	add_monster(data, _lowest_field_level(), choices.pick_random() if not choices.is_empty() else null)


# Il livello più basso fra i mostri in campo.
func _lowest_field_level() -> int:
	var lowest: int = 0
	for i: int in monsters.size():
		if not _is_out(i) and (lowest == 0 or _level[i] < lowest):
			lowest = _level[i]
	return maxi(lowest, 1)


# --- La riserva (R3) --------------------------------------------------------------

func _is_out(i: int) -> bool:
	return ReserveSystem.is_out(_team, i)


# In campo, in piedi e già arrivato.
func _stands(i: int) -> bool:
	return not _is_out(i) and not _is_down(i) and _arriving[i] == 0


# Il posto in campo del mostro i, e quanti sono in campo.
func _place_of(i: int) -> int:
	return i if _team.is_empty() else _team.find(i)


func _field_size() -> int:
	return monsters.size() if _team.is_empty() else _team.size()


## Da collegare al segnale field_changed della riserva: chi non è più in un
## posto esce, e chi c'è adesso compare nello stesso punto.
func on_field_changed(field: PackedInt32Array, reserve: PackedInt32Array) -> void:
	_mixed.reserve_changed(reserve)
	var before: PackedInt32Array = _team
	_team = field
	if not _is_set_up or before.is_empty():
		return
	var changed: bool = false
	var comes: Array = Array(field).filter(func(monster: int) -> bool: return not before.has(monster))
	for leaving: int in before:
		if not field.has(leaving):
			var at: Vector2 = _leave_field(leaving)
			if not comes.is_empty():
				_enter_field(comes.pop_front(), at)
			changed = true
	# Uno in più (un posto nuovo, o chi era andato via da solo) compare accanto al
	# domatore; un reclutato appena arrivato aspetta il suo élite, come sempre.
	for entering: int in comes:
		if entering == _joining:
			_arriving[entering] = 1
			_arrive_left[entering] = config.recruit_arrival_max_seconds if config != null else 0.0
		else:
			_enter_field(entering, _inside(_tamer_pos))
		changed = true
	_sprint.forget_baton()
	_streak.forget_tag()
	_kids.nobody_enters()
	if not changed:
		return
	# Qualcosa può dipendere anche dagli altri: si ricalcolano tutti.
	for m: int in monsters.size():
		_refresh_monster(m)
	_emit_floats()
	_inborn.refresh()
	_emit_rescue()


# Il mostro va in riserva: finisce quello che stava facendo (senza colpi
# finali), le sue tecniche in coda tornano indietro col loro Focus, i
# potenziamenti a tempo si spengono. Restituisce dov'era.
func _leave_field(monster: int) -> Vector2:
	on_monster_seized(monster, Vector2.INF, 0.0)
	var at: Vector2 = _down_at[monster] if _is_down(monster) else _world_positions[monster]
	_withdraw_techniques(monster)
	_charges.reset(monster)
	_end_spring(monster)  # chi balza fuori dalla sella proprio adesso
	fruits_left.emit(monster)
	_nest.leaves(monster, at)
	_sprint.leaves(monster)
	_streak.leaves(monster)
	_decoy.leaves(monster, at)
	_kids.leaves(monster)
	_wakes.vanishes(monster, at)
	_plates.leaves(monster, at)
	_holes.leaves(monster)
	_pieces.reset(monster)
	_sprint.reset(monster)
	_inborn.settle(monster)
	_inborn.release_mate(monster)
	_mixed.forget(monster)
	_arriving[monster] = 0
	_arrive_left[monster] = 0.0
	_held[monster] = 0
	_dashing[monster] = 0
	_burrow_dash[monster] = 0
	_formation[monster] = 0
	_surface_left[monster] = 0.0
	_emerge_left[monster] = 0.0
	_leap_height[monster] = 0.0
	_leap_lift[monster] = 0.0
	_hits_left[monster] = 0
	_cancel_sit_leap(monster)
	_cancel_obstacle_leap(monster)
	if _lure_left[monster] > 0.0:
		_lure_left[monster] = 0.0
		lure_changed.emit(monster, false, _lure_center[monster], monsters[monster].lure_radius, 0.0, 0.0, _lure_color(monster))
	if _underground[monster] == 1:
		_underground[monster] = 0
		burrow_changed.emit(monster, false, at)
	for s: int in range(_storms.size() - 1, -1, -1):
		if _storms[s][0] == monster:
			_storms.remove_at(s)
			needle_storm_changed.emit(monster, 0.0)
	_end_storm_eye(monster)
	for b: int in range(_boosts.size() - 1, -1, -1):
		var boost: Array = _boosts[b]
		if boost[0] == monster:
			_boosts.remove_at(b)
			boost_changed.emit(monster, boost[2], _boost_multiplier(monster, boost[2]))
	_views[monster].visible = false
	return at


# Il mostro entra in campo nel punto at, com'era quando ne è uscito (anche a
# terra), e di lì va al suo posto da solo.
func _enter_field(monster: int, at: Vector2) -> void:
	var egg: Vector2 = _nest.hatches(monster)
	at = egg if egg.is_finite() else at
	var beside: Vector2 = _streak.hands(monster)
	at = beside if beside.is_finite() else at
	# Chi c'era poteva stare sopra l'acqua, o in volo.
	at = _free_place(at, _floats(monster) and not _is_down(monster))
	_world_positions[monster] = at
	_offsets[monster] = at - _tamer_pos
	_trail_anchor[monster] = Vector2(INF, INF)
	_dirt_anchor[monster] = Vector2(INF, INF)
	if _is_down(monster):
		_down_at[monster] = at
	elif _layout_ready:
		_start_behavior(monster, false)
	_place_view(monster, at)
	_views[monster].visible = true
	_level_labels[monster].text = "%s!" % monsters[monster].name_at(_stage[monster])
	_level_label_left[monster] = LEVEL_LABEL_SECONDS
	# Occhio della tempesta: rientra con la batteria ancora piena.
	var sparks: int = monsters[monster].battery_sparks
	if sparks > 0 and _battery[monster] >= sparks:
		_start_storm_eye(monster)
	monster_arrived.emit(monster, at)
	var element: TypeData = monsters[monster].primary_type
	monster_entered.emit(at, _sprite_size(monster) * 0.6, element.color if element != null else Color.WHITE)
	_inborn.entered(monster, at)
	_sprint.enters(monster)
	_cocoons.entered(monster)
	_streak.entered(monster)
	_kids.entered(monster)
	_plates.entered(monster, at)
	_holes.entered(monster)


# Toglie dalla coda le tecniche del mostro, ognuna col suo Focus.
func _withdraw_techniques(monster: int) -> void:
	var removed: bool = false
	for place: int in range(_queue_slots.size() - 1, -1, -1):
		if _technique_owner[_queue_slots[place]] == monster:
			_forget_queued(place)
			technique_withdrawn.emit(place)
			removed = true
	if removed:
		_tell_queue()


## Mette data nello slot monster al posto del mostro che c'era, che se ne va
## con tecniche (e loro carte), livello, passiva, carte delle statistiche,
## potenziamenti e tecnica in coda. Il nuovo parte dallo stadio 1, al livello
## level, con la passiva passive, con le firme del suo stadio 1 e le mosse
## d'inizio start_moves (vuoto = le prime del suo gruppo d'inizio), e aspetta
## invisibile di comparire (_arrive).
func replace_monster(monster: int, data: MonsterData, level: int, passive: PassiveData, start_moves: Array[TechniqueData] = []) -> void:
	if not _is_set_up or data == null or monster < 0 or monster >= monsters.size():
		return
	on_monster_seized(monster, Vector2.INF, 0.0)
	# L'elenco è nostro: chi l'ha passato (la scelta della squadra) non cambia.
	monsters = monsters.duplicate()
	var old: MonsterData = monsters[monster]
	_drop_techniques(monster)
	# Quello che il vecchio aveva in campo si spegne, senza i suoi colpi finali.
	if _lure_left[monster] > 0.0:
		_lure_left[monster] = 0.0
		lure_changed.emit(monster, false, _lure_center[monster], old.lure_radius, 0.0, 0.0, _lure_color(monster))
	if _underground[monster] == 1:
		_underground[monster] = 0
		burrow_changed.emit(monster, false, _world_positions[monster])
	monsters[monster] = data
	_mixed.forget(monster)
	_reset_monster(monster, level, passive)
	_fruits.forget(monster)
	# Un corpo nuovo (nome, colori e sprite del nuovo), con la sua ombra.
	var old_view: Node3D = _views[monster]
	if old_view != null:
		old_view.queue_free()
	if monster < _shadows.size():
		_shadows[monster] = null
	if monster < _bones.size():
		_bones[monster] = null
	_ardor_glows[monster] = null
	_heartbeat_halos[monster] = null
	_burrow_glows[monster] = null
	_hunger_glows[monster] = null
	# Il contorno del Focus stava sullo sprite vecchio: se ne fa uno nuovo.
	if monster < _glows.size():
		_glows[monster] = null
		_glow_amount[monster] = 0.0
		_shot_glow_left[monster] = 0.0
	_views[monster] = _build_view(data)
	_view_sprites[monster] = _views[monster].get_node(^"Sprite") as Sprite3D
	_apply_sprite(monster)
	_views[monster].visible = false
	_place_view(monster, _tamer_pos)
	# Firme dello stadio 1 e mosse d'inizio: quelle scelte nella pagina delle
	# mosse del patto (piano delle mosse, M30), o le prime del gruppo d'inizio.
	_chosen_start_moves.erase(monster)
	if not start_moves.is_empty():
		_chosen_start_moves[monster] = start_moves.duplicate()
	_signature_drops.erase(monster)
	_give_start_moves(monster)
	_train(monster, 1, _level[monster])  # arriva già cresciuto
	# In riserva non compare: aspetta lì.
	_arriving[monster] = 0 if _is_out(monster) else 1
	_arrive_left[monster] = config.recruit_arrival_max_seconds if config != null and _arriving[monster] == 1 else 0.0
	# Qualcosa può dipendere anche dagli altri: si ricalcolano tutti.
	for m: int in monsters.size():
		_refresh_monster(m)
	techniques_changed.emit(_techniques, _technique_owners(), _technique_owner)
	_emit_upgrades()
	technique_cooldowns_changed.emit(_cooldown_left)
	passives_changed.emit(_passives)
	_inborn.refresh()
	_emit_names()
	_emit_floats()
	_emit_base_damages()
	if data.battery_sparks > 0 or old.battery_sparks > 0:
		battery_changed.emit(monster, 0, data.battery_sparks)
	if data.ardor_max > 0.0 or old.ardor_max > 0.0:
		_ardor_shown[monster] = _ardor[monster]
		ardor_changed.emit(monster, _ardor[monster], data.ardor_max)
	_crowd.reset(monster)
	_antlers.reset(monster)
	_prints.reset(monster)
	_lobs.drop(monster)
	_fear.reset(monster)
	_scent.reset(monster)
	_nest.reset(monster)
	_shoal.reset(monster)
	_quills.reset(monster)
	_light.reset(monster)
	_sprint.reset(monster)
	_calm.reset(monster)
	_trophies.reset(monster)
	_cocoons.reset(monster)
	_streak.reset(monster)
	_bubbles.reset(monster)
	_stones.reset(monster)
	_decoy.reset(monster)
	_kids.reset(monster)
	_wakes.reset(monster)
	_wires.reset(monster)
	_plates.reset(monster)
	_holes.reset(monster)
	_pieces.reset(monster)
	_pouch.reset(monster)
	_bell.reset(monster)
	_tide.reset(monster)
	_castle.reset(monster)
	_hopper.reset(monster)
	_pearl.reset(monster)
	_poles.reset(monster)
	_mouths.reset(monster)
	_gauges.reset(monster)
	_charges.reset(monster)
	_riddles.reset(monster)
	if data.heartbeat_max > 0.0 or old.heartbeat_max > 0.0:
		_heartbeat_shown[monster] = _heartbeat[monster]
		heartbeat_changed.emit(monster, _heartbeat[monster], data.heartbeat_max)
	if data.burrow_charge_max > 0.0 or old.burrow_charge_max > 0.0:
		_burrow_charge_shown[monster] = _burrow_charge[monster]
		burrow_charge_changed.emit(monster, _burrow_charge[monster], _burrow_max(monster))
	_rescue_glows[monster] = null
	_emit_rescue()
	if data.hunger_max > 0.0 or old.hunger_max > 0.0:
		_hunger_shown[monster] = _hunger[monster]
		hunger_changed.emit(monster, _hunger[monster], data.hunger_max)
	monster_replaced.emit(monster, data, level, passive)


# Il mostro reclutato monster compare: dove stava l'élite (where), o nella sua
# zona se where non è un punto. Da lì il suo movimento lo porta al suo posto.
func _arrive(monster: int, where: Vector2) -> void:
	_arriving[monster] = 0
	_arrive_left[monster] = 0.0
	if where.is_finite():
		where = _free_place(where, _floats(monster))
		_offsets[monster] = where - _tamer_pos
		_world_positions[monster] = where
		if _layout_ready:
			_start_behavior(monster, false)
	elif _layout_ready:
		_start_behavior(monster, true)
		if _behavior(monster) != MonsterData.Behavior.HOP_BESIDE and _behavior(monster) != MonsterData.Behavior.SIT_BESIDE:
			_world_positions[monster] = _free_place(_tamer_pos + _offsets[monster], _floats(monster))
	var world: Vector2 = _world_positions[monster]
	_place_view(monster, world)
	_views[monster].visible = true
	_level_labels[monster].text = "%s!" % monsters[monster].name_at(_stage[monster])
	_level_label_left[monster] = LEVEL_LABEL_SECONDS
	monster_arrived.emit(monster, world)
	if _is_set_up:
		_inborn.entered(monster, world)


# Toglie dall'elenco le tecniche del mostro monster (con le loro carte e
# ricariche), e i potenziamenti a tempo che ha addosso. Vedi _drop_slots.
func _drop_techniques(monster: int) -> void:
	var drop: PackedByteArray = PackedByteArray()
	drop.resize(_techniques.size())
	for slot: int in _techniques.size():
		drop[slot] = 1 if _technique_owner[slot] == monster else 0
	_drop_slots(drop)
	var b: int = 0
	while b < _boosts.size():
		if _boosts[b][0] == monster:
			_boosts.remove_at(b)
		else:
			b += 1


# Toglie dall'elenco le tecniche segnate in drop (1 = via), con le loro carte
# e ricariche. Le altre scalano di posto: coda, tempeste e potenziamenti
# seguono il nuovo posto; le tecniche tolte che erano in coda escono (il Focus
# torna, e il loro mostro è di nuovo libero), le loro tempeste finiscono.
func _drop_slots(drop: PackedByteArray) -> void:
	var remap: PackedInt32Array = PackedInt32Array()
	var techniques: Array[TechniqueData] = []
	var bases: Array[TechniqueData] = []
	var sources: Array[TechniqueData] = []
	var owners: PackedInt32Array = PackedInt32Array()
	var signatures: PackedByteArray = PackedByteArray()
	var upgrades: Array[Dictionary] = []
	var gems: Array[MoveGemData] = []
	var cooldowns: PackedFloat32Array = PackedFloat32Array()
	for slot: int in _techniques.size():
		if drop[slot] == 1:
			remap.append(-1)
			continue
		remap.append(techniques.size())
		techniques.append(_techniques[slot])
		bases.append(_technique_bases[slot])
		sources.append(_technique_sources[slot])
		owners.append(_technique_owner[slot])
		signatures.append(_technique_signature[slot])
		upgrades.append(_technique_upgrades[slot])
		gems.append(_technique_gems[slot])
		cooldowns.append(_cooldown_left[slot])
	if not _queue_slots.is_empty():
		# Dall'ultima, come il cambio con la riserva: se escono insieme Staffetta
		# e la mossa che ha regalato, torna tutto il Focus pagato.
		for k: int in range(_queue_slots.size() - 1, -1, -1):
			if remap[_queue_slots[k]] != -1:
				continue
			var gone_owner: int = _technique_owner[_queue_slots[k]]
			_forget_queued(k)
			_held[gone_owner] = 1 if _queued_count(gone_owner) > 0 else 0
			_give_back(k)
		# I posti nuovi solo adesso: finché si toglie, i proprietari sono i vecchi.
		for k: int in _queue_slots.size():
			_queue_slots[k] = remap[_queue_slots[k]]
		technique_queue_changed.emit(_queue_slots)
		_retell_starts.call_deferred()
	_techniques = techniques
	_technique_bases = bases
	_technique_sources = sources
	_technique_owner = owners
	_technique_signature = signatures
	_technique_upgrades = upgrades
	_technique_gems = gems
	_cooldown_left = cooldowns
	var burst: PackedInt32Array = PackedInt32Array()
	for k: int in _burst_slots:
		if k >= 0 and k < remap.size() and remap[k] != -1:
			burst.append(remap[k])
	_burst_slots = burst
	var s: int = 0
	while s < _storms.size():
		var storm: Array = _storms[s]
		var moved_storm: int = remap[storm[1]]
		if moved_storm == -1:
			_storms.remove_at(s)
			needle_storm_changed.emit(storm[0], 0.0)
		else:
			storm[1] = moved_storm
			s += 1
	for boost: Array in _boosts:
		var from_slot: int = boost[1]
		boost[1] = remap[from_slot] if from_slot >= 0 else -1


# I posti delle mosse sono cambiati: la mira sente di nuovo da dove partono.
func _retell_starts() -> void:
	_inborn.tell_starts()


# Le mosse di inizio run del mostro i, allo stadio in cui è (il primo): le
# firme di quello stadio, nel loro posto, poi le mosse d'inizio (quelle scelte
# con set_start_moves, o le prime del gruppo d'inizio che hanno un file)
# finché ci sono posti.
func _give_start_moves(i: int) -> void:
	var data: MonsterData = monsters[i]
	for move: TechniqueData in data.signature_moves_at(_stage[i]):
		if not _has_move(i, move) and _move_count(i) < _slot_limit():
			_add_technique(i, move, true)
	var start: Array[TechniqueData] = []
	if _chosen_start_moves.has(i):
		start = _chosen_start_moves[i]
	else:
		start = data.first_start_moves(config.start_move_count if config != null else 0)
	_add_catalog_moves(i, start)


# Aggiunge in fondo all'elenco le mosse di catalogo moves del mostro i, finché
# ci sono posti; salta quelle che ha già.
func _add_catalog_moves(i: int, moves: Array[TechniqueData]) -> void:
	for move: TechniqueData in moves:
		if move == null or _has_move(i, move):
			continue
		if _move_count(i) >= _slot_limit():
			break
		_add_technique(i, move, false)


# La firma move arriva al mostro i (evoluzione). Con un posto libero va in
# fondo all'elenco; coi posti pieni prende il posto della mossa di catalogo
# scelta dal giocatore nella schermata dell'evoluzione (on_signature_drop_chosen),
# o, se nessuno l'ha scelta, dell'ultima mossa di catalogo del mostro: quella
# se ne va con carte e ricarica. Vero se l'elenco è cambiato.
func _give_signature(i: int, move: TechniqueData) -> bool:
	if _has_move(i, move):
		return false
	if _move_count(i) < _slot_limit():
		_add_technique(i, move, true)
		return true
	var last: int = -1
	for slot: int in _techniques.size():
		if _technique_owner[slot] == i and _technique_signature[slot] == 0:
			last = slot
	# La mossa scelta dal giocatore nella schermata dell'evoluzione, se c'è.
	var drops: Array = _signature_drops.get(i, [])
	for k: int in drops.size():
		if drops[k][0] != move:
			continue
		var refused: bool = drops[k][1] == move and not signatures_of(i).is_empty()
		var chosen: int = _slot_of(i, drops[k][1])
		drops.remove_at(k)
		if refused:
			return false
		if chosen != -1:
			last = chosen
		break
	if last == -1:
		push_warning("%s: posti pieni di firme, %s non entra." % [monsters[i].display_name, move.display_name])
		return false
	_replace_slot(last, move, true)
	return true


# Al posto della tecnica dello slot entra technique, pronta (le carte e la
# ricarica della vecchia se ne vanno con lei). Se la vecchia era in coda esce
# dalla coda (il Focus torna); se aveva una tempesta in corso finisce.
func _replace_slot(slot: int, technique: TechniqueData, signature: bool) -> void:
	var monster: int = _technique_owner[slot]
	var k: int = 0
	var unqueued: bool = false
	while k < _queue_slots.size():
		if _queue_slots[k] == slot:
			_queue_slots.remove_at(k)
			_queue_a.remove_at(k)
			_queue_b.remove_at(k)
			_held[monster] = 1 if _queued_count(monster) > 0 else 0
			_give_back(k)
			unqueued = true
		else:
			k += 1
	if unqueued:
		technique_queue_changed.emit(_queue_slots)
	var s: int = 0
	while s < _storms.size():
		if _storms[s][1] == slot:
			_storms.remove_at(s)
			needle_storm_changed.emit(monster, 0.0)
		else:
			s += 1
	for boost: Array in _boosts:
		if boost[1] == slot:
			boost[1] = -1
	var copies: Array[TechniqueData] = _copies_of(technique)
	_technique_bases[slot] = copies[0]
	_techniques[slot] = copies[1]
	_technique_sources[slot] = technique
	_technique_signature[slot] = 1 if signature else 0
	# I potenziamenti della vecchia se ne vanno con lei (Davide, 2026-12-04), e
	# anche la gemma.
	_technique_upgrades[slot] = {}
	_technique_gems[slot] = null
	_cooldown_left[slot] = 0.0
	_refresh_technique(slot)


# Il posto della mossa move del mostro i (-1 se non ce l'ha).
func _slot_of(i: int, move: TechniqueData) -> int:
	for slot: int in _techniques.size():
		if _technique_owner[slot] == i and _technique_sources[slot] == move:
			return slot
	return -1


# Quante mosse ha il mostro i nei suoi posti.
func _move_count(i: int) -> int:
	return _technique_owner.count(i)


# Se il mostro i ha già la mossa move (il file).
func _has_move(i: int, move: TechniqueData) -> bool:
	for slot: int in _techniques.size():
		if _technique_owner[slot] == i and _technique_sources[slot] == move:
			return true
	return false


# Dove il mostro i tiene la mossa di questo file (-1 = non ce l'ha).
func _slot_of_file(i: int, move: TechniqueData) -> int:
	for slot: int in _techniques.size():
		if _technique_owner[slot] == i and _technique_sources[slot] == move:
			return slot
	return -1


# Quante mosse può tenere un mostro (senza configurazione: nessun limite).
func _slot_limit() -> int:
	return config.move_slots if config != null and config.move_slots > 0 else 1 << 30


# Lo slot monster riparte da capo, come a inizio run (il corpo lo fa replace_monster).
func _reset_monster(monster: int, level: int, passive: PassiveData) -> void:
	_stage[monster] = 0
	_level[monster] = maxi(level, 1)
	_passives[monster] = passive
	_passive_timer[monster] = 0.0
	_hits_left[monster] = 0
	_hit_timer[monster] = 0.0
	_trail_anchor[monster] = Vector2(INF, INF)
	_battery[monster] = 0
	_end_storm_eye(monster)
	_ardor[monster] = 0.0
	_ardor_idle[monster] = 0.0
	_heartbeat[monster] = 0.0
	_heartbeat_idle[monster] = 0.0
	_heartbeat_hold[monster] = 0.0
	_latch_left[monster] = 0.0
	_latch_at[monster] = Vector2.INF
	_heartbeat_at_max[monster] = 0.0
	_hunger[monster] = 0.0
	_hunting[monster] = 0
	_hunt_target[monster] = Vector2(INF, INF)
	for stat: int in MonsterData.STAT_NAMES.size():
		_card_growth[monster * MonsterData.STAT_NAMES.size() + stat] = 0.0
		_level_points[monster * MonsterData.STAT_NAMES.size() + stat] = 0.0
	_paths[monster] = {}
	_attack_timer[monster] = 0.0
	_check_timer[monster] = 0.0
	_hop_left[monster] = 0.0
	_hop_phase[monster] = 0.0
	_move_blend[monster] = 0.0
	_pop_left[monster] = 0.0
	_lunge_dir[monster] = Vector2.ZERO
	_lean[monster] = 0.0
	_held[monster] = 0
	_hold_position[monster] = _tamer_pos
	_dashing[monster] = 0
	_leap_height[monster] = 0.0
	_leap_lift[monster] = 0.0
	_burrow_dash[monster] = 0
	_surface_left[monster] = 0.0
	_burrow_charge[monster] = 0.0
	_burrow_full_counted[monster] = 0
	_emerge_left[monster] = 0.0
	_formation[monster] = 0
	_sit_leap[monster] = 0
	_away_seconds[monster] = 0.0
	_obstacle_leap[monster] = 0
	_lure_left[monster] = 0.0
	_dirt_anchor[monster] = Vector2(INF, INF)
	_offsets[monster] = Vector2.ZERO
	_world_positions[monster] = _tamer_pos


# --- Comportamenti ---------------------------------------------------------

# GUARD: si piazza a guard_distance dal domatore, verso il nemico più vicino.
# Senza nemici tiene la posizione che ha.
func _update_guard(i: int, data: MonsterData, sim_delta: float) -> void:
	var direction: Vector2 = _offsets[i]
	if _has_enemies:
		var to_enemy: Vector2 = _nearest_enemy - _tamer_pos
		if to_enemy.length_squared() > 0.0001:
			direction = to_enemy
	var target: Vector2 = direction.normalized() * data.guard_distance
	_offsets[i] = _offsets[i].move_toward(target, _move_speed(i) * sim_delta)


# Bodyguard: attaccato al domatore, dalla parte del nemico più vicino.
func _stand_by_tamer(i: int, sim_delta: float) -> void:
	var way: Vector2 = _nearest_enemy - _tamer_pos if _has_enemies else _offsets[i]
	var spot: Vector2 = (way.normalized() if way.length_squared() > 0.0001 else Vector2.DOWN) * (GUARD_GAP + monsters[i].radius)
	_offsets[i] = _offsets[i].move_toward(spot, maxf(GUARD_SPEED, _move_speed(i)) * sim_delta)


# ZIGZAG: va da un lato all'altro del Campo; a ogni arrivo sceglie un'altezza
# a caso sul lato opposto. Gira attorno al cerchio dell'Attorno senza entrarci.
func _update_zigzag(i: int, data: MonsterData, sim_delta: float) -> void:
	var offset: Vector2 = _offsets[i]
	var waypoint: Vector2 = _waypoints[i]
	if offset.distance_to(waypoint) <= ARRIVE_DISTANCE:
		_heading_right[i] = 1 - _heading_right[i]
		waypoint = _random_field_edge_point(_heading_right[i] == 1, data.radius)
		_waypoints[i] = waypoint
	_offsets[i] = _step_around_circle(offset, waypoint, _move_speed(i) * sim_delta, _around_radius + data.radius)


# Un passo verso la meta senza entrare nel cerchio dell'Attorno: se il cerchio
# è in mezzo ci scivola attorno.
func _step_around_circle(offset: Vector2, waypoint: Vector2, step: float, keep_out: float) -> Vector2:
	var from_center: float = offset.length()
	if from_center < keep_out - 0.01:
		# È dentro il cerchio (ci era entrato per l'All-Out): prima esce dritto.
		var outward: Vector2 = offset / from_center if from_center > 0.001 else Vector2.UP
		return offset + outward * minf(step, keep_out - from_center)
	var next: Vector2 = offset.move_toward(waypoint, step)
	if next.length_squared() < keep_out * keep_out:
		# Il cerchio è in mezzo: il passo viene riportato sul bordo, così scivola.
		next = next.normalized() * keep_out
		if next.distance_to(offset) < step * 0.5:
			# Arrivo quasi dritto contro il cerchio: gira dalla parte della meta.
			var radial: Vector2 = offset.normalized()
			var tangent: Vector2 = Vector2(-radial.y, radial.x)
			if tangent.dot(waypoint - offset) < 0.0:
				tangent = -tangent
			next = (offset + tangent * step).normalized() * keep_out
	return next


# LUNGE: scatta verso il gruppo di nemici più fitto a schermo, restando nel
# Campo; arrivato si ferma per una pausa, poi sceglie di nuovo.
func _update_lunge(i: int, data: MonsterData, sim_delta: float) -> void:
	var keep_out: float = _around_radius + data.radius
	if _offsets[i].distance_to(_waypoints[i]) > ARRIVE_DISTANCE:
		_offsets[i] = _step_around_circle(_offsets[i], _waypoints[i], _move_speed(i) * sim_delta, keep_out)
		return
	_check_timer[i] -= sim_delta
	if _check_timer[i] > 0.0 or not _densest_group.is_finite():
		return
	_check_timer[i] = data.lunge_pause
	var target: Vector2 = _clamp_to_field(_densest_group - _tamer_pos, data.radius)
	if target.length_squared() < keep_out * keep_out:
		# Il gruppo è addosso al domatore: si ferma sul bordo del cerchio, dal suo lato.
		var side: Vector2 = target if target.length_squared() > 0.0001 else _offsets[i]
		target = side.normalized() * keep_out
	_waypoints[i] = target


# Il punto del Campo più vicino a quello dato, rientrato di inset dai bordi.
func _clamp_to_field(point: Vector2, inset: float) -> Vector2:
	if _round_field > 0.0:
		return point.limit_length(_round_field - inset)
	var top: float = _field[0].y + inset
	var bottom: float = _field[3].y - inset
	var z: float = clampf(point.y, top, bottom)
	var along: float = inverse_lerp(_field[0].y, _field[3].y, z)
	var left: float = lerpf(_field[0].x, _field[3].x, along) + inset
	var right: float = lerpf(_field[1].x, _field[2].x, along) - inset
	return Vector2(clampf(point.x, left, right), z)


# PATROL_EDGE: corre lungo l'anello del Perimetro verso il centro del lato con
# più nemici, per la strada più corta. Ricontrolla i lati a intervalli.
func _update_patrol(i: int, data: MonsterData, sim_delta: float) -> void:
	_check_timer[i] -= sim_delta
	if _check_timer[i] <= 0.0:
		_check_timer[i] = data.side_check_interval
		_target_side[i] = _busiest_side(_target_side[i])
	var side: int = _target_side[i]
	var target_pos: float = _side_start(side) + _side_length(side) * 0.5
	var diff: float = fposmod(target_pos - _loop_pos[i] + _loop_length * 0.5, _loop_length) - _loop_length * 0.5
	var step: float = _move_speed(i) * sim_delta
	_loop_pos[i] = fposmod(_loop_pos[i] + clampf(diff, -step, step), _loop_length)
	# Di norma sta esattamente sull'anello. Se era rimasta ferma per una tecnica
	# e il domatore si è spostato, ci rientra correndo invece di saltarci sopra.
	_offsets[i] = _offsets[i].move_toward(_point_on_loop(_loop_pos[i]), step * 3.0 + 0.001)


# CANNON: sta fermo al suo posto sull'anello del Perimetro finché ha qualcosa nella riserva;
# quando la finisce va in mezzo al lato con più nemici, e lì ricomincia a caricarsi.
func _update_cannon(i: int, data: MonsterData, sim_delta: float) -> void:
	var step: float = _move_speed(i) * sim_delta
	if _gauges.is_moving(i):
		_check_timer[i] -= sim_delta
		if _check_timer[i] <= 0.0:
			_check_timer[i] = data.side_check_interval
			_target_side[i] = _busiest_side(_target_side[i])
		var side: int = _target_side[i]
		var diff: float = fposmod(_side_start(side) + _side_length(side) * 0.5 - _loop_pos[i] + _loop_length * 0.5, _loop_length) - _loop_length * 0.5
		_loop_pos[i] = fposmod(_loop_pos[i] + clampf(diff, -step, step), _loop_length)
		if absf(diff) <= maxf(step, ARRIVE_DISTANCE):
			_gauges.moving(i, false)
	_offsets[i] = _offsets[i].move_toward(_point_on_loop(_loop_pos[i]), step * 3.0 + 0.001)


# Il posto nuovo del barracuda: in mezzo al lato con più nemici, contato dal domatore.
func _next_post(i: int) -> Vector2:
	_target_side[i] = _busiest_side(_target_side[i])
	_loop_pos[i] = fposmod(_side_start(_target_side[i]) + _side_length(_target_side[i]) * 0.5, _loop_length)
	return _point_on_loop(_loop_pos[i])


# ORBIT: gira in tondo attorno al domatore, alla sua distanza e alla sua velocità.
func _update_orbit(i: int, data: MonsterData, sim_delta: float) -> void:
	var speed: float = _move_speed(i)
	_orbit_angle[i] = fposmod(_orbit_angle[i] + speed / data.orbit_radius * sim_delta, TAU)
	var target: Vector2 = Vector2.from_angle(_orbit_angle[i]) * data.orbit_radius
	# Di norma sta esattamente sul giro; se era ferma per una tecnica ci rientra correndo.
	_offsets[i] = _offsets[i].move_toward(target, speed * sim_delta * 3.0 + 0.001)


# SPIRAL: gira attorno al domatore e intanto si allarga fino al bordo esterno
# del Campo, poi si stringe fino al bordo dell'Attorno, e così via. Ogni
# spiral_turns giri fa tutta la strada fra i due bordi.
func _update_spiral(i: int, data: MonsterData, sim_delta: float) -> void:
	var step: float = _move_speed(i) * sim_delta
	var inner: float = _around_radius + data.radius
	var direction: Vector2 = Vector2.from_angle(_orbit_angle[i])
	var radius: float = lerpf(inner, _spiral_outer(direction, data.radius, inner), _spiral_t[i])
	var turn: float = step / maxf(radius, inner)
	_orbit_angle[i] = fposmod(_orbit_angle[i] + turn, TAU)
	var spread: float = turn / (TAU * maxf(data.spiral_turns, 0.01))
	if _spiral_outward[i] == 1:
		_spiral_t[i] = minf(_spiral_t[i] + spread, 1.0)
		if _spiral_t[i] >= 1.0:
			_spiral_outward[i] = 0
	else:
		_spiral_t[i] = maxf(_spiral_t[i] - spread, 0.0)
		if _spiral_t[i] <= 0.0:
			_spiral_outward[i] = 1
	direction = Vector2.from_angle(_orbit_angle[i])
	var target: Vector2 = direction * lerpf(inner, _spiral_outer(direction, data.radius, inner), _spiral_t[i])
	# Di norma sta esattamente sulla spirale; se era ferma per una tecnica ci rientra correndo.
	_offsets[i] = _offsets[i].move_toward(target, step * 3.0 + 0.001)


# SPIRAL: quanto lontano dal domatore può allargarsi nella direzione data,
# cioè fino al bordo del Campo, rientrata di inset (mai meno di inner).
func _spiral_outer(direction: Vector2, inset: float, inner: float) -> float:
	if _round_field > 0.0:
		return maxf(_round_field - inset, inner)
	var far: float = INF
	for k: int in _field.size():
		var hit: Variant = Geometry2D.segment_intersects_segment(Vector2.ZERO, direction * 1000.0, _field[k], _field[(k + 1) % _field.size()])
		if hit != null:
			far = minf(far, (hit as Vector2).length())
	if not is_finite(far):
		return inner
	return maxf(far - inset, inner)


# WALK_TO_HORDE: cammina senza pause verso il gruppo di nemici più fitto a
# schermo e si ferma a walk_stop_distance dal suo centro; resta nel Campo e
# non entra nell'Attorno. Senza nemici resta dov'è.
func _update_walk_to_horde(i: int, data: MonsterData, sim_delta: float) -> void:
	_walk_to(i, data, _densest_group, sim_delta)


func _walk_to(i: int, data: MonsterData, goal: Vector2, sim_delta: float) -> void:
	if not goal.is_finite():
		return
	var keep_out: float = _around_radius + data.radius
	var group: Vector2 = goal - _tamer_pos
	var to_group: Vector2 = group - _offsets[i]
	if to_group.length() <= data.walk_stop_distance:
		return
	var target: Vector2 = _clamp_to_field(group - to_group.normalized() * data.walk_stop_distance, data.radius)
	if target.length_squared() < keep_out * keep_out:
		# Il gruppo è addosso al domatore: si ferma sul bordo del cerchio, dal suo lato.
		var side: Vector2 = target if target.length_squared() > 0.0001 else _offsets[i]
		target = side.normalized() * keep_out
	_offsets[i] = _step_around_circle(_offsets[i], target, _move_speed(i) * sim_delta, keep_out)


# LURE_LIGHT (Luce esca): cammina come WALK_TO_HORDE; ogni lure_interval
# secondi di cammino si ferma (ferma nel mondo) e accende l'esca-luce per
# lure_seconds: l'orda tira verso di lei i nemici vicini. Quando la luce si
# spegne riparte (il tempo della luce scorre in _process; Pestone finale:
# vedi _end_lure).
func _update_lure_light(i: int, data: MonsterData, sim_delta: float) -> void:
	if _lure_left[i] > 0.0:
		_offsets[i] = _lure_center[i] - _tamer_pos
		return
	_update_walk_to_horde(i, data, sim_delta)
	_check_timer[i] -= sim_delta
	if _check_timer[i] <= 0.0 and data.lure_seconds > 0.0:
		_check_timer[i] = data.lure_interval
		_lure_left[i] = data.lure_seconds
		_lure_center[i] = _world_positions[i] if _has_obstacles() else _inside(_tamer_pos + _offsets[i])
		lure_changed.emit(i, true, _lure_center[i], data.lure_radius, data.lure_pull_speed, data.lure_seconds, _lure_color(i))


# Spegne la Luce esca del mostro i (finita, o interrotta).
func _end_lure(i: int) -> void:
	_lure_left[i] = 0.0
	lure_changed.emit(i, false, _lure_center[i], monsters[i].lure_radius, 0.0, 0.0, _lure_color(i))


# Il colore della Luce esca del mostro i: quello del suo elemento.
func _lure_color(i: int) -> Color:
	var element: TypeData = monsters[i].primary_type
	return element.color if element != null else Color.WHITE


# HOP_BESIDE e SIT_BESIDE: a guard_distance dal domatore, dalla parte in cui si trova.
func _beside_tamer(i: int) -> Vector2:
	var from_tamer: Vector2 = _world_positions[i] - _tamer_pos
	var side: Vector2 = from_tamer.normalized() if from_tamer.length_squared() > 0.0001 else Vector2.LEFT
	return _tamer_pos + side * monsters[i].guard_distance


# HOP_BESIDE: resta accanto al domatore, a guard_distance dalla parte in cui
# si trova. Non lo segue in modo continuo: fra un balzo e l'altro sta ferma
# nel mondo; quando il domatore la lascia indietro di più di hop_slack salta
# verso il suo posto, un balzo di hop_seconds alla volta con hop_pause di pausa.
func _update_hop_beside(i: int, data: MonsterData, sim_delta: float) -> void:
	var world: Vector2 = _world_positions[i]
	var spot: Vector2 = _free_place(_beside_tamer(i), _floats(i))
	if _hop_left[i] > 0.0:
		_hop_left[i] -= sim_delta
		world = world.move_toward(spot, _move_speed(i) * sim_delta)
		if _hop_left[i] <= 0.0 or world.distance_to(spot) <= ARRIVE_DISTANCE:
			_hop_left[i] = 0.0
			_check_timer[i] = data.hop_pause
	else:
		_check_timer[i] -= sim_delta
		if _check_timer[i] <= 0.0 and world.distance_to(spot) > data.hop_slack:
			_hop_left[i] = data.hop_seconds
			_jump_bones(i, minf(data.hop_seconds, world.distance_to(spot) / maxf(_move_speed(i), 0.1)))
	_offsets[i] = world - _tamer_pos


# SIT_BESIDE: seduto accanto al domatore, a guard_distance dalla parte in cui
# si trova; sta fermo nel mondo. Quando il domatore lo lascia indietro di più
# di hop_slack, lo raggiunge con un balzo solo, ad arco (come il Balzo del
# furetto: lo sprite sale e scende), fino al suo posto di quel momento; quando
# atterra alza la polvere e si risiede. Fra un balzo e l'altro almeno hop_pause.
func _update_sit_beside(i: int, data: MonsterData, sim_delta: float) -> void:
	var world: Vector2 = _world_positions[i]
	if _sit_leap[i] == 1:
		var speed: float = data.leap_speed * _stat_multiplier(i, MonsterData.Stat.MOVE_SPEED)
		world = world.move_toward(_sit_to[i], speed * sim_delta)
		var total: float = _sit_from[i].distance_to(_sit_to[i])
		var done: float = 1.0 - world.distance_to(_sit_to[i]) / total if total > 0.0 else 1.0
		_leap_lift[i] = _arc_lift(i, clampf(done, 0.0, 1.0), 1.0, data.leap_height)
		if world.distance_to(_sit_to[i]) <= ARRIVE_DISTANCE:
			world = _sit_to[i]
			_cancel_sit_leap(i)
			_check_timer[i] = data.hop_pause
			if not _floats(i):
				monster_stepped.emit(world)
	else:
		_check_timer[i] -= sim_delta
		var spot: Vector2 = _free_place(_beside_tamer(i), _floats(i))
		if _check_timer[i] <= 0.0 and world.distance_to(spot) > data.hop_slack:
			_sit_leap[i] = 1
			_sit_from[i] = world
			_sit_to[i] = spot
			_begin_arc(i, world, spot)
			_jump_bones(i, world.distance_to(spot) / maxf(data.leap_speed * _stat_multiplier(i, MonsterData.Stat.MOVE_SPEED), 0.1))
	_offsets[i] = world - _tamer_pos


# Interrompe il balzo del mostro seduto (tecnica in coda, raccolta
# dell'All-Out, scatto, cambio di stadio): lo sprite torna a terra.
func _cancel_sit_leap(i: int) -> void:
	if _sit_leap[i] == 0:
		return
	_sit_leap[i] = 0
	_leap_lift[i] = 0.0


# PLANT: sta ferma in un punto del Perimetro. A intervalli sceglie il lato con
# più nemici e va a piantarsi in un punto a caso di quel lato.
func _update_plant(i: int, data: MonsterData, sim_delta: float) -> void:
	_check_timer[i] -= sim_delta
	if _check_timer[i] <= 0.0:
		_check_timer[i] = data.replant_interval
		var side: int = _busiest_side(_target_side[i])
		_target_side[i] = side
		_loop_pos[i] = _side_start(side) + _side_length(side) * randf_range(PLANT_SIDE_MARGIN, 1.0 - PLANT_SIDE_MARGIN)
	_offsets[i] = _offsets[i].move_toward(_point_on_loop(_loop_pos[i]), _move_speed(i) * sim_delta)


# Attacco base automatico: quando il tempo di ricarica è finito e c'è un
# bersaglio, il mostro attacca nel modo scritto nei suoi dati. Le statistiche:
# la Portata allunga la distanza a cui cerca e raggiunge il nemico, l'Area
# allarga le zone colpite, la Velocità d'attacco accorcia l'intervallo.
func _update_base_attack(i: int, data: MonsterData, origin: Vector2, sim_delta: float) -> void:
	if _bodyguard.has(i):
		# Il corpo gli serve per coprire: finché dura non attacca.
		_bodyguard[i] -= sim_delta
		if _bodyguard[i] <= 0.0:
			_bodyguard.erase(i)
		return
	# In formazione: la passiva torna pronta col tempo di gioco.
	_passive_timer[i] = maxf(_passive_timer[i] - sim_delta, 0.0)
	if _hopper.is_busy(i):
		return
	if data.base_attack_kind == MonsterData.BaseAttack.TRAIL:
		if _obstacle_leap[i] == 0:
			_update_trail(i, data, origin)
		if horde != null and not _fruits.hold_beam(i, data, origin, sim_delta * _haste):
			_fruits.throw_from_trail(i, data, origin, sim_delta * _haste)
		return
	if horde != null and _fruits.hold_beam(i, data, origin, sim_delta * _haste):
		return
	_update_hit_series(i, data, origin, sim_delta)
	_attack_timer[i] -= sim_delta * _haste * _scent.hurry() * _streak.haste(i) * _wakes.haste(i)
	# Un attacco a più colpi finisce prima che parta il successivo.
	if _attack_timer[i] > 0.0 or horde == null or _hits_left[i] > 0:
		return
	var reach: float = _stat_multiplier(i, MonsterData.Stat.REACH)
	var area: float = _stat_multiplier(i, MonsterData.Stat.AREA)
	var attack_range: float = data.base_attack_range * reach
	var shot_range: float = projectile_config.attack_range * reach
	var fired: bool = false
	var aim: Vector2 = Vector2.ZERO  # verso dove scatta lo sprite (zero = salta sul posto)
	match data.base_attack_kind:
		MonsterData.BaseAttack.GROUND_SLAM:
			# Colpo a terra: parte se c'è almeno un nemico dentro il raggio.
			# Il raggio è un'area: lo cambia l'Area, non la Portata.
			var slam_radius: float = data.base_attack_range * area * _fruits.heat(i)
			if _fruits.aim(i, data, origin, slam_radius).is_finite():
				_fire_base_area(i, data, TechniqueData.Shape.CIRCLE, origin, origin, slam_radius)
				_calm.thumped(i)
				fired = true
		MonsterData.BaseAttack.CONE, MonsterData.BaseAttack.FIN:
			var cone_target: Vector2 = _fruits.aim(i, data, origin, attack_range)
			if cone_target.is_finite():
				var blows: Vector2 = _crowd.way_of(i)
				blows = blows if blows != Vector2.ZERO else _direction_to(origin, cone_target)
				_fire_base_area(i, data, TechniqueData.Shape.CONE, origin, origin + blows * attack_range, _scaled_angle(data.base_attack_angle_degrees * _crowd.wider(i), area))
				fired = true
				aim = blows
		MonsterData.BaseAttack.THREAD:
			# Il filo di seta: sul più vicino che non è già in un bozzolo.
			var silk_target: Vector2 = _cocoons.target(i, data, origin, attack_range)
			if silk_target.is_finite():
				if not _fruits.fire_area(i, TechniqueData.Shape.CIRCLE, origin, silk_target, data.base_attack_radius * area):
					base_area_attack_fired.emit(TechniqueData.Shape.CIRCLE, silk_target, silk_target, data.base_attack_radius * area, _base_attack(i, data))
				silk_spun.emit(origin, silk_target)
				_yarns_shown().spin(origin, silk_target, _sprite_size(i) * 0.4)
				fired = true
				aim = silk_target - origin
		MonsterData.BaseAttack.JET:
			# Getto: una linea dritta verso il nemico più vicino, colpisce tutti quelli che tocca.
			var jet_target: Vector2 = _shoal.target_for(i, origin, attack_range)
			jet_target = jet_target if jet_target.is_finite() else _fruits.aim(i, data, origin, attack_range)
			if jet_target.is_finite():
				var jet_end: Vector2 = origin + _direction_to(origin, jet_target) * attack_range
				_fire_base_area(i, data, TechniqueData.Shape.LINE, origin, jet_end, data.base_attack_width * area)
				fired = true
				aim = jet_target - origin
		MonsterData.BaseAttack.ROOT:
			# Radice: spunta sotto il nemico più vicino e rallenta chi tocca.
			var root_target: Vector2 = _fruits.aim(i, data, origin, attack_range)
			if root_target.is_finite():
				# Sotto e sopra: sotto terra, lo Spuntone la fa uscire (attacca da
				# fuori, ferma un momento, poi torna sotto per spostarsi).
				if _underground[i] == 1 and _held[i] == 0:
					_set_underground(i, false, origin)
					_emerge_left[i] = data.surface_seconds
				_fire_spike(i, data, origin, root_target, data.base_attack_radius * area)
				fired = true
				aim = root_target - origin
		MonsterData.BaseAttack.HOMING:
			if _strongest_enemy.is_finite():
				base_attack_fired.emit(origin, _direction_to(origin, _strongest_enemy), _shot_attack(i, data, _base_damage(i)), true, attack_range, 0, 0.0)
				fired = true
				aim = _strongest_enemy - origin
		MonsterData.BaseAttack.BOUNCING:
			var bounce_target: Vector2 = _fruits.aim(i, data, origin, shot_range)
			if bounce_target.is_finite():
				if not _fruits.fire_shot(i, origin, bounce_target):
					base_attack_fired.emit(origin, _direction_to(origin, bounce_target), _shot_attack(i, data, _base_damage(i)), false, shot_range, data.base_attack_bounces, attack_range)
				fired = true
				aim = bounce_target - origin
		MonsterData.BaseAttack.BURST, MonsterData.BaseAttack.CLAWS, MonsterData.BaseAttack.GULP:
			# Il primo colpo parte adesso, gli altri da _update_hit_series.
			if _repeat_hit(i, data, origin):
				fired = true
				_hits_left[i] = data.base_attack_hits - 1
				_hit_timer[i] = _hit_gap(i, data)
				var burst_target: Vector2 = _fruits.aim(i, data, origin, shot_range)
				if burst_target.is_finite():
					aim = burst_target - origin
		MonsterData.BaseAttack.GLANCE:
			var seen: Vector2 = _fruits.aim(i, data, origin, attack_range)
			if seen.is_finite():
				if not _fruits.fire_area(i, TechniqueData.Shape.CIRCLE, origin, seen, data.base_attack_radius):
					var glance: AttackInfo = _base_attack(i, data)
					glance.single_target = true
					glance.omen = AttackInfo.omens_of(data, 1)
					base_area_attack_fired.emit(TechniqueData.Shape.CIRCLE, seen, seen, data.base_attack_radius, glance)
				fired = true
				aim = seen - origin
		MonsterData.BaseAttack.FLASH:
			# La scintilla della lucciola: a luce accesa prende anche chi sta attaccato.
			var spark: Vector2 = _fruits.aim(i, data, origin, attack_range)
			if spark.is_finite():
				if not _fruits.fire_area(i, TechniqueData.Shape.CIRCLE, origin, spark, data.base_attack_radius * (area if _light.is_lit(i) else 1.0)):
					var flash: AttackInfo = _base_attack(i, data)
					flash.single_target = not _light.is_lit(i)
					base_area_attack_fired.emit(TechniqueData.Shape.CIRCLE, spark, spark, data.base_attack_radius * (area if _light.is_lit(i) else 1.0), flash)
				fired = true
				aim = spark - origin
		MonsterData.BaseAttack.PASSING:
			var bitten: Vector2 = _sprint.bite(i, data, origin, attack_range)
			if bitten.is_finite():
				fired = true
				aim = bitten - origin
		MonsterData.BaseAttack.TWIN:
			var wet: Vector2 = _eyes.squirt(i, data, origin, attack_range)
			if wet.is_finite():
				fired = true
				aim = wet - origin
		MonsterData.BaseAttack.SPARK:
			var lit: Vector2 = _crowd.spark(i, data, origin, attack_range)
			if lit.is_finite():
				fired = true
				aim = lit - origin
		MonsterData.BaseAttack.LOB, MonsterData.BaseAttack.EMBER, MonsterData.BaseAttack.BONE:
			var under: Vector2 = _lobs.throw(i, data, origin, attack_range, area)
			if under.is_finite():
				fired = true
				aim = under - origin
		MonsterData.BaseAttack.COIL:
			# Un giro stretto attorno al domatore, dovunque sia lui.
			var coil: float = data.base_attack_range * area
			if _fruits.aim(i, data, _tamer_pos, coil).is_finite():
				_fire_base_area(i, data, TechniqueData.Shape.CIRCLE, _tamer_pos, _tamer_pos, coil)
				fired = true
				aim = _tamer_pos - origin
		MonsterData.BaseAttack.HUG:
			var hugged: Vector2 = _mouths.hug(i, data, origin)
			if hugged.is_finite():
				fired = true
				aim = hugged - origin
		MonsterData.BaseAttack.SLAP:
			var slapped: Vector2 = _poles.slap(i, data, origin, attack_range)
			if slapped.is_finite():
				fired = true
				aim = slapped - origin
		MonsterData.BaseAttack.HOP:
			var head: Vector2 = _hopper.leap(i, origin, attack_range)
			if head.is_finite():
				fired = true
				aim = head - origin
		MonsterData.BaseAttack.PELLET:
			var kneaded: Vector2 = _castle.pellet(i, data, origin, attack_range, area)
			if kneaded.is_finite():
				fired = true
				aim = kneaded - origin
		MonsterData.BaseAttack.JAB:
			var jabbed: Vector2 = _bubbles.jab(i, data, origin, attack_range)
			if jabbed.is_finite():
				fired = true
				aim = jabbed - origin
		MonsterData.BaseAttack.KICK:
			var kicked: Vector2 = _stones.kick(i, data, origin, attack_range, area)
			if kicked.is_finite():
				fired = true
				aim = kicked - origin
		MonsterData.BaseAttack.SPINES:
			var stung: Vector2 = _decoy.shoot(i, data, attack_range)
			if stung.is_finite():
				fired = true
				aim = stung - origin
		MonsterData.BaseAttack.CHILD:
			var held: Vector2 = _kids.throw(i, data, origin, attack_range, area)
			if held.is_finite():
				fired = true
				aim = held - origin
		MonsterData.BaseAttack.CROSSING:
			var across: Vector2 = _wakes.cross(i, data, origin, attack_range)
			if across.is_finite():
				fired = true
				aim = across - origin
		MonsterData.BaseAttack.WIRE:
			var shocked: Vector2 = _wires.shock(i, data, origin, attack_range)
			if shocked.is_finite():
				fired = true
				aim = shocked - origin
		MonsterData.BaseAttack.NUDGE:
			var bumped: Vector2 = _fruits.aim(i, data, origin, attack_range)
			if bumped.is_finite():
				fired = true
				aim = bumped - origin
				if not _fruits.fire_area(i, TechniqueData.Shape.CIRCLE, origin, bumped, data.base_attack_radius * area):
					base_area_attack_fired.emit(TechniqueData.Shape.CIRCLE, bumped, bumped, data.base_attack_radius * area, _base_attack(i, data))
		MonsterData.BaseAttack.STOOP:
			var pecked: Vector2 = _pouch.dive(i, data, origin, attack_range)
			if pecked.is_finite():
				fired = true
				aim = pecked - origin
		MonsterData.BaseAttack.NET:
			var netted: Vector2 = _bell.throw(i, data, origin, attack_range)
			if netted.is_finite():
				fired = true
				aim = netted - origin
		MonsterData.BaseAttack.STAB:
			var pricked: Vector2 = _holes.stab(i, data, origin, attack_range)
			if pricked.is_finite():
				fired = true
				aim = pricked - origin
		MonsterData.BaseAttack.LICK:
			var licked: Vector2 = _plates.lick(i, data, origin, attack_range, area)
			if licked.is_finite():
				fired = true
				aim = licked - origin
		MonsterData.BaseAttack.BUTT, MonsterData.BaseAttack.SWOOP, MonsterData.BaseAttack.HEADER:
			var foe: Vector2 = _charges.butt(i, data, origin)
			if foe.is_finite():
				fired = true
				aim = foe - origin
		MonsterData.BaseAttack.SENTRY:
			var near: Vector2 = _throw_splinter(i, data)
			if near.is_finite():
				fired = true
				aim = near - origin
		_:
			var target: Vector2 = _fruits.aim(i, data, origin, shot_range)
			if target.is_finite():
				if not _fruits.fire_shot(i, origin, target):
					base_attack_fired.emit(origin, _direction_to(origin, target), _shot_attack(i, data, _base_damage(i)), false, shot_range, 0, 0.0)
				fired = true
				aim = target - origin
	_attack_timer[i] = data.base_attack_interval / (_stat_multiplier(i, MonsterData.Stat.ATTACK_SPEED) * _heartbeat_speed(i, MonsterData.Stat.ATTACK_SPEED)) * _fruits.wait(i) if fired else RETRY_INTERVAL
	if fired and anim_config != null:
		_start_attack_pose(i, data, aim)
	if fired:
		_kids.attacked(i, origin)
	if fired and data.battery_sparks > 0:
		_charge_battery(i, data, 1)


# Il colpo sul posto di un attacco base: coi frutti lo fa partire SquadFruits.
func _fire_base_area(i: int, data: MonsterData, shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float) -> void:
	if not _fruits.fire_area(i, shape, a, b, size):
		base_area_attack_fired.emit(shape, a, b, size, _base_attack(i, data))


## Il mostro mangia un frutto. Falso = non può: non ha il suo colpo, è pieno, o quel frutto è maturo.
func eat(monster: int, fruit: FruitData) -> bool:
	return _fruits.eat(monster, fruit)


func empty_fruits(monster: int) -> void:
	_fruits.forget(monster)


## Da collegare al segnale fruit_struck dell'orda.
func on_fruit_struck(attack: AttackInfo, places: PackedVector2Array) -> void:
	_fruits.touched(attack, places.size())


# SENTRY: una scheggia sul nemico più vicino al domatore, dovunque stia il mostro. Risponde
# dove è caduta (INF = non c'era nessuno). answers: non è il suo attacco, risponde a chi ha colpito il domatore.
func _throw_splinter(i: int, data: MonsterData, answers: bool = false) -> Vector2:
	var near: Vector2 = _fruits.aim(i, data, _tamer_pos, data.base_attack_range * _stat_multiplier(i, MonsterData.Stat.REACH))
	if not near.is_finite():
		return near
	var changed: bool = _fruits.answer(i, _tamer_pos, near, data.base_attack_radius) if answers else _fruits.fire_area(i, TechniqueData.Shape.CIRCLE, _tamer_pos, near, data.base_attack_radius)
	if not changed:
		var attack: AttackInfo = _base_attack(i, data)
		attack.single_target = true
		base_area_attack_fired.emit(TechniqueData.Shape.CIRCLE, near, near, data.base_attack_radius, attack)
	return near


# BURST e CLAWS: i colpi dopo il primo, uno ogni _hit_gap secondi di gioco.
# Ogni colpo cerca di nuovo il nemico più vicino; se non ce n'è più nessuno a
# tiro, l'attacco finisce lì.
func _update_hit_series(i: int, data: MonsterData, origin: Vector2, sim_delta: float) -> void:
	if _hits_left[i] <= 0 or horde == null:
		return
	_hit_timer[i] -= sim_delta
	if _hit_timer[i] > 0.0:
		return
	if _repeat_hit(i, data, origin):
		_hits_left[i] -= 1
		_hit_timer[i] = _hit_gap(i, data)
		if anim_config != null:
			_pop_left[i] = anim_config.attack_pop_seconds
	else:
		_hits_left[i] = 0


# Un colpo di BURST (un ago dritto verso il nemico più vicino, gittata del
# proiettile per la Portata) o di CLAWS (un graffio: un piccolo cerchio sul
# nemico più vicino entro base_attack_range per la Portata; l'Area lo allarga).
# Risponde false se non c'è nessuno a tiro.
func _repeat_hit(i: int, data: MonsterData, origin: Vector2) -> bool:
	var reach: float = _stat_multiplier(i, MonsterData.Stat.REACH)
	if data.base_attack_kind == MonsterData.BaseAttack.BURST:
		var shot_range: float = projectile_config.attack_range * reach
		var shot_target: Vector2 = _fruits.aim(i, data, origin, shot_range)
		if not shot_target.is_finite():
			return false
		if _fruits.fire_shot(i, origin, shot_target):
			return true
		base_attack_fired.emit(origin, _direction_to(origin, shot_target), _shot_attack(i, data, _base_damage(i)), false, shot_range, 0, 0.0)
		return true
	var claw_target: Vector2 = _fruits.aim(i, data, origin, data.base_attack_range * reach)
	if not claw_target.is_finite():
		return false
	var claw_radius: float = data.base_attack_radius * _stat_multiplier(i, MonsterData.Stat.AREA)
	var claw: AttackInfo = _base_attack(i, data)
	if data.base_attack_kind == MonsterData.BaseAttack.GULP:
		# Un boccone solo, tirato verso di lui.
		claw.single_target = true
		claw.knockback = data.base_attack_pull
		claw.tugs_to = origin
	if not _fruits.fire_area(i, TechniqueData.Shape.CIRCLE, origin, claw_target, claw_radius):
		base_area_attack_fired.emit(TechniqueData.Shape.CIRCLE, claw_target, claw_target, claw_radius, claw)
	return true


# Secondi di gioco fra un colpo e l'altro di BURST e CLAWS: la Velocità
# d'attacco (e il battito del colibrì) li accorcia come accorcia
# l'intervallo fra un attacco e l'altro.
func _hit_gap(i: int, data: MonsterData) -> float:
	return data.base_hit_gap / (_stat_multiplier(i, MonsterData.Stat.ATTACK_SPEED) * _heartbeat_speed(i, MonsterData.Stat.ATTACK_SPEED)) * minf(_fruits.wait(i), 1.0)


# TRAIL: ogni base_trail_step di strada fatta nel mondo posa un pezzo di scia
# fra dove era e dove è. L'Area allarga la scia, la Velocità d'attacco la fa
# pungere più spesso, la Potenza fa più danno a ogni puntura. Fermo (tecnica
# in coda) non lascia niente.
func _update_trail(i: int, data: MonsterData, origin: Vector2) -> void:
	var anchor: Vector2 = _trail_anchor[i]
	var step: float = data.base_trail_step
	if step <= 0.0:
		return
	var travelled: float = anchor.distance_to(origin) if anchor.is_finite() else INF
	if travelled > step * TRAIL_MAX_JUMP_STEPS:
		_trail_anchor[i] = origin
		return
	if travelled < step:
		return
	var width: float = data.base_attack_width * _stat_multiplier(i, MonsterData.Stat.AREA)
	var sting: float = data.base_attack_interval / _stat_multiplier(i, MonsterData.Stat.ATTACK_SPEED)
	var seconds: float = data.base_trail_seconds
	if not _fruits.lay_trail(i, anchor, origin, width, sting, seconds):
		trail_dropped.emit(anchor, origin, width, _base_attack(i, data), sting, seconds)
	_trail_anchor[i] = origin


# Batteria: ogni attacco base lanciato la carica di 1, ogni nemico preso da
# una mossa che carica (battery_per_hit: Forked Lightning, Stormcatcher) di
# tanto. sparks scintille, una alla volta: piena, regala il suo Focus e si
# svuota, e le scintille che restano ricominciano a caricarla. Con Occhio
# della tempesta resta piena (e non si carica più) finché Blow a Fuse non la
# svuota, e intanto gli altri mostri attaccano più in fretta.
func _charge_battery(i: int, data: MonsterData, sparks: int = 1) -> void:
	var holds: bool = _has_effect(_passives[i], PassiveData.Effect.STORM_EYE)
	for n: int in sparks:
		if holds and _battery[i] >= data.battery_sparks:
			return
		_battery[i] += 1
		if _battery[i] >= data.battery_sparks:
			battery_changed.emit(i, data.battery_sparks, data.battery_sparks)
			battery_filled.emit(i)
			if data.battery_focus != 0.0:
				focus_granted.emit(data.battery_focus)
			if holds:
				_start_storm_eye(i)
				return
			_battery[i] = 0
			_battery_emptied(i)
		battery_changed.emit(i, _battery[i], data.battery_sparks)


# --- Ardore (furetto) -----------------------------------------------------------

## Quanto è acceso l'ardore del mostro monster (0 se non ce l'ha). Per l'HUD
## delle prove e per chi deve saperlo senza aspettare il segnale.
func ardor_of(monster: int) -> float:
	return _ardor[monster] if monster >= 0 and monster < _ardor.size() else 0.0


# L'ardore cresce di amount (scatti delle tecniche, stoccate a segno): fino al
# massimo, e riparte l'attesa prima che si spenga.
func _gain_ardor(i: int, amount: float) -> void:
	var data: MonsterData = monsters[i]
	if data.ardor_max <= 0.0 or amount <= 0.0:
		return
	_ardor_idle[i] = 0.0
	_set_ardor(i, minf(_ardor[i] + amount, data.ardor_max))


# Mette l'ardore del mostro i a value (dentro 0 e il massimo): lo dice con ardor_changed, e con ardor_maxed se è
# appena arrivato al massimo. Mentre si spegne lo dice a piccoli passi.
func _set_ardor(i: int, value: float) -> void:
	var data: MonsterData = monsters[i]
	if data.ardor_max <= 0.0:
		return
	var before: float = _ardor[i]
	value = clampf(value, 0.0, data.ardor_max)
	_ardor[i] = value
	if value >= data.ardor_max and before < data.ardor_max:
		ardor_maxed.emit(i)
	var step: float = data.ardor_max * ARDOR_SIGNAL_STEP
	if absf(value - _ardor_shown[i]) >= step or (value != _ardor_shown[i] and (value <= 0.0 or value >= data.ardor_max)):
		_ardor_shown[i] = value
		ardor_changed.emit(i, value, data.ardor_max)


# Da fermo (nessuno scatto, nessuna stoccata a segno da ardor_idle_seconds)
# l'ardore si spegne piano, col tempo di gioco.
func _update_ardor(sim_delta: float) -> void:
	if sim_delta <= 0.0:
		return
	for i: int in monsters.size():
		var data: MonsterData = monsters[i]
		if data.ardor_max <= 0.0 or _ardor[i] <= 0.0 or _is_out(i):
			continue
		_ardor_idle[i] += sim_delta
		if _ardor_idle[i] >= data.ardor_idle_seconds and data.ardor_fade_per_second > 0.0:
			_set_ardor(i, _ardor[i] - data.ardor_fade_per_second * sim_delta)


# Una tecnica del mostro i parte (slot): dice al combattimento quanto vale
# l'ardore per lei (danno in più; Flèche: danno e area, e lo consuma tutto),
# poi gli scatti lo accendono.
func _use_ardor(i: int, slot: int, technique: TechniqueData) -> void:
	var data: MonsterData = monsters[i]
	if data.ardor_max <= 0.0:
		return
	var share: float = clampf(_ardor[i] / data.ardor_max, 0.0, 1.0)
	if technique.spends_ardor:
		technique_ardor_used.emit(slot, 1.0 + technique.ardor_damage_bonus * share, 1.0 + technique.ardor_area_bonus * share)
		_ardor_idle[i] = 0.0
		_set_ardor(i, 0.0)
		return
	technique_ardor_used.emit(slot, 1.0 + data.ardor_damage_bonus * share, 1.0)
	if _moves_monster(technique):
		_gain_ardor(i, data.ardor_per_dash)


# Il bagliore dell'ardore: un riquadro attaccato allo sprite del mostro i (ne
# segue inclinazione, giro della camera, salti e pieghe), appena davanti,
# sulla maschera, che si accende col colore dell'elemento. Solo per chi ha
# l'ardore e un punto della maschera nello stadio.
func _apply_ardor_glow(i: int, texture: Texture2D) -> void:
	if i >= _ardor_glows.size():
		return
	var data: MonsterData = monsters[i]
	var stage: StageData = _current_stage(i)
	var point: Vector2 = stage.ardor_glow_point if stage != null else Vector2.ZERO
	var glow: MeshInstance3D = _ardor_glows[i]
	if (data.ardor_max <= 0.0 and _light.gauge_of(i) == null and _sprint.gauge_of(i) == null and _streak.gauge_of(i) == null) or data.ardor_glow_size <= 0.0 or point == Vector2.ZERO:
		if glow != null:
			glow.visible = false
		return
	var sprite: Sprite3D = _view_sprites[i]
	if glow == null or not is_instance_valid(glow):
		glow = MeshInstance3D.new()
		glow.name = "ArdorGlow"
		glow.mesh = QuadMesh.new()
		var material: StandardMaterial3D = StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		material.render_priority = 1
		material.albedo_texture = _ardor_glow_texture()
		glow.material_override = material
		glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		glow.visible = false
		sprite.add_child(glow)
		_ardor_glows[i] = glow
	var side: Vector2 = Vector2(texture.get_width(), texture.get_height()) * sprite.pixel_size
	(glow.mesh as QuadMesh).size = Vector2.ONE * side.y * data.ardor_glow_size
	glow.set_meta(&"point", Vector3((point.x - 0.5) * side.x, (1.0 - point.y) * side.y, ARDOR_GLOW_FRONT))


# Il bagliore cresce e si accende con l'ardore, e segue lo specchiarsi dello sprite.
func _update_ardor_glows() -> void:
	for i: int in _ardor_glows.size():
		var glow: MeshInstance3D = _ardor_glows[i]
		if glow == null or not is_instance_valid(glow) or not glow.has_meta(&"point"):
			continue
		var data: MonsterData = monsters[i]
		var share: float = clampf(_ardor[i] / data.ardor_max, 0.0, 1.0) if data.ardor_max > 0.0 else _light.glow_of(i) if _light.gauge_of(i) != null else _streak.glow_of(i) if _streak.gauge_of(i) != null else _sprint.glow_of(i)
		glow.visible = share > 0.0 and _view_sprites[i].visible
		if not glow.visible:
			continue
		glow.position = _carried_glow(i, glow, _current_stage(i).ardor_glow_point)
		glow.scale = Vector3.ONE * lerpf(ARDOR_GLOW_MIN_SCALE, 1.0, share)
		var color: Color = data.primary_type.color if data.primary_type != null else Color.ORANGE
		(glow.material_override as StandardMaterial3D).albedo_color = Color(color.r, color.g, color.b, clampf(share * data.ardor_glow_strength, 0.0, 1.0))


# Dove sta un bagliore attaccato a un punto del disegno: specchiato con lui, o portato dall'osso
# che muove quel pezzo.
func _carried_glow(i: int, glow: MeshInstance3D, drawn_at: Vector2) -> Vector3:
	var point: Vector3 = glow.get_meta(&"point")
	if _bones_of(i) != null:
		var at: Vector3 = _bones[i].place_of(drawn_at)
		return Vector3(at.x, at.y, at.z + point.z)
	if _view_sprites[i].flip_h:
		point.x = -point.x
	return point


# Una macchia tonda che sfuma ai bordi (bianca: il colore lo dà il materiale).
static func _ardor_glow_texture() -> GradientTexture2D:
	var gradient: Gradient = Gradient.new()
	gradient.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	gradient.add_point(0.35, Color(1.0, 1.0, 1.0, 0.6))
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 64
	texture.height = 64
	return texture


# --- Battito (colibrì) -----------------------------------------------------------

## Quanto batte il battito del mostro monster (0 se non ce l'ha). Per l'HUD
## delle prove e per chi deve saperlo senza aspettare il segnale.
func heartbeat_of(monster: int) -> float:
	return _heartbeat[monster] if monster >= 0 and monster < _heartbeat.size() else 0.0


# Il battito sale di amount (aghi a segno): fino al massimo, e riparte
# l'attesa prima che cali.
func _gain_heartbeat(i: int, amount: float) -> void:
	var data: MonsterData = monsters[i]
	if data.heartbeat_max <= 0.0 or amount <= 0.0:
		return
	_heartbeat_idle[i] = 0.0
	_set_heartbeat(i, minf(_heartbeat[i] + amount, data.heartbeat_max))


# Mette il battito del mostro i a value (dentro 0 e il massimo) e lo dice con
# heartbeat_changed; mentre cala lo dice a piccoli passi.
func _set_heartbeat(i: int, value: float) -> void:
	var data: MonsterData = monsters[i]
	if data.heartbeat_max <= 0.0:
		return
	value = clampf(value, 0.0, data.heartbeat_max)
	_heartbeat[i] = value
	var step: float = data.heartbeat_max * HEARTBEAT_SIGNAL_STEP
	if absf(value - _heartbeat_shown[i]) >= step or (value != _heartbeat_shown[i] and (value <= 0.0 or value >= data.heartbeat_max)):
		_heartbeat_shown[i] = value
		heartbeat_changed.emit(i, value, data.heartbeat_max)


# Col tempo di gioco: al massimo si contano i secondi (in tutto, anche a
# pezzi: obiettivo di Downdraft); senza aghi a segno da heartbeat_idle_seconds
# il battito cala piano.
func _update_heartbeat(sim_delta: float) -> void:
	if sim_delta <= 0.0:
		return
	for i: int in mini(monsters.size(), _heartbeat.size()):
		var data: MonsterData = monsters[i]
		if data.heartbeat_max <= 0.0 or _heartbeat[i] <= 0.0 or _is_out(i):
			continue
		if _heartbeat[i] >= data.heartbeat_max and not _run_over:
			_heartbeat_at_max[i] += sim_delta
			while _heartbeat_at_max[i] >= 1.0:
				_heartbeat_at_max[i] -= 1.0
				heartbeat_max_second.emit(i)
		if _heartbeat_hold[i] > 0.0:
			_heartbeat_hold[i] -= sim_delta
			continue
		_heartbeat_idle[i] += sim_delta
		if _heartbeat_idle[i] >= data.heartbeat_idle_seconds and data.heartbeat_fade_per_second > 0.0:
			_set_heartbeat(i, _heartbeat[i] - data.heartbeat_fade_per_second * sim_delta)


# Quanto più veloce attacca (ATTACK_SPEED) o si muove (MOVE_SPEED) il mostro i
# per il suo battito: fino a +bonus a battito pieno, in proporzione (1 = niente).
func _heartbeat_speed(i: int, stat: MonsterData.Stat) -> float:
	if i < 0 or i >= _heartbeat.size():
		return 1.0
	var data: MonsterData = monsters[i]
	if data.heartbeat_max <= 0.0:
		return 1.0
	var share: float = clampf(_heartbeat[i] / data.heartbeat_max, 0.0, 1.0)
	var bonus: float = data.heartbeat_attack_speed_bonus if stat == MonsterData.Stat.ATTACK_SPEED else data.heartbeat_move_speed_bonus
	return 1.0 + bonus * share


# Una tecnica del mostro i parte (slot): Wing Frenzy porta il battito al
# massimo; Heartpiercer lo spende tutto (dice al combattimento quanto vale il
# suo danno, con technique_empowered) e lo riporta a zero.
func _use_heartbeat(i: int, slot: int, technique: TechniqueData) -> void:
	var data: MonsterData = monsters[i]
	if data.heartbeat_max <= 0.0:
		return
	if technique.effect == TechniqueData.Effect.HEARTBEAT_RUSH:
		_heartbeat_idle[i] = 0.0
		_set_heartbeat(i, data.heartbeat_max)
		# Finché resta fermo non cala e non si spende.
		_heartbeat_hold[i] = maxf(_heartbeat_hold[i], technique.duration)
	elif technique.spends_heartbeat:
		var share: float = clampf(_heartbeat[i] / data.heartbeat_max, 0.0, 1.0)
		technique_empowered.emit(slot, 1.0 + technique.heartbeat_damage_bonus * share)
		_heartbeat_idle[i] = 0.0
		if _heartbeat_hold[i] <= 0.0:
			_set_heartbeat(i, 0.0)


# L'alone del battito: un riquadro attaccato allo sprite del mostro i (ne
# segue inclinazione, giro della camera e salti), appena dietro, centrato sul
# disegno, col colore dell'elemento. Solo per chi ha il battito.
func _apply_heartbeat_halo(i: int, texture: Texture2D) -> void:
	if i >= _heartbeat_halos.size():
		return
	var data: MonsterData = monsters[i]
	var halo: MeshInstance3D = _heartbeat_halos[i]
	if data.heartbeat_max <= 0.0 or data.heartbeat_halo_size <= 0.0:
		if halo != null and is_instance_valid(halo):
			halo.visible = false
		return
	var sprite: Sprite3D = _view_sprites[i]
	if halo == null or not is_instance_valid(halo):
		halo = MeshInstance3D.new()
		halo.name = "HeartbeatHalo"
		halo.mesh = QuadMesh.new()
		var material: StandardMaterial3D = StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		material.albedo_texture = _heartbeat_halo_texture()
		halo.material_override = material
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		halo.visible = false
		sprite.add_child(halo)
		_heartbeat_halos[i] = halo
	var side: Vector2 = Vector2(texture.get_width(), texture.get_height()) * sprite.pixel_size
	(halo.mesh as QuadMesh).size = Vector2.ONE * side.y * data.heartbeat_halo_size
	halo.position = Vector3(0.0, side.y * 0.5, HALO_BEHIND)


# L'alone cresce, si accende e pulsa più in fretta con più battito (col tempo
# reale: si vede battere anche nel Focus).
func _update_heartbeat_halos(delta: float) -> void:
	for i: int in _heartbeat_halos.size():
		var halo: MeshInstance3D = _heartbeat_halos[i]
		if halo == null or not is_instance_valid(halo):
			continue
		var data: MonsterData = monsters[i]
		var share: float = clampf(_heartbeat[i] / data.heartbeat_max, 0.0, 1.0) if data.heartbeat_max > 0.0 else 0.0
		halo.visible = share > 0.0 and _view_sprites[i].visible
		if not halo.visible:
			continue
		_halo_phase[i] = fposmod(_halo_phase[i] + delta * lerpf(HALO_SLOW_BEATS, HALO_FAST_BEATS, share), 1.0)
		var pulse: float = 1.0 + sin(TAU * _halo_phase[i]) * HALO_PULSE
		halo.scale = Vector3.ONE * lerpf(HALO_MIN_SCALE, 1.0, share) * pulse
		var color: Color = data.primary_type.color if data.primary_type != null else Color.SKY_BLUE
		(halo.material_override as StandardMaterial3D).albedo_color = Color(color.r, color.g, color.b, clampf(share * data.heartbeat_halo_strength, 0.0, 1.0))


# Un anello che sfuma dentro e fuori (bianco: il colore lo dà il materiale).
static func _heartbeat_halo_texture() -> GradientTexture2D:
	var gradient: Gradient = Gradient.new()
	gradient.set_color(0, Color(1.0, 1.0, 1.0, 0.0))
	gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	gradient.add_point(0.5, Color(1.0, 1.0, 1.0, 0.15))
	gradient.add_point(0.78, Color(1.0, 1.0, 1.0, 0.9))
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 64
	texture.height = 64
	return texture


# La batteria del mostro i si è appena svuotata (piena e scaricata, o svuotata
# da Blow a Fuse). Occhio della tempesta: gli altri smettono di attaccare più
# in fretta.
func _battery_emptied(i: int) -> void:
	_end_storm_eye(i)


# Occhio della tempesta: la batteria del mostro i è piena e resta piena; gli
# altri mostri attaccano +bonus più in fretta finché non si svuota (un
# potenziamento senza scadenza, che toglie _end_storm_eye).
func _start_storm_eye(i: int) -> void:
	var eye: PassiveData = _passive_with(i, PassiveData.Effect.STORM_EYE)
	if eye == null:
		return
	for m: int in monsters.size():
		if m != i:
			_add_boost(m, -1, MonsterData.Stat.ATTACK_SPEED, 1.0 + eye.bonus, INF, 1.0, i)


# Toglie i potenziamenti di Occhio della tempesta dati dal mostro i (la
# batteria si è svuotata, la passiva è cambiata o il mostro se n'è andato).
func _end_storm_eye(i: int) -> void:
	var k: int = 0
	while k < _boosts.size():
		var boost: Array = _boosts[k]
		if boost[1] == -1 and boost[6] == i and boost[2] == MonsterData.Stat.ATTACK_SPEED and is_inf(boost[4] as float):
			_boosts.remove_at(k)
			_refresh_monster(boost[0])
			boost_changed.emit(boost[0], boost[2], _boost_multiplier(boost[0], boost[2]))
		else:
			k += 1


# Lo Spuntone (ROOT) sotto il nemico più vicino, target.
# Sotto e sopra: spende tutta la carica, per un colpo più forte e più largo.
func _fire_spike(i: int, data: MonsterData, origin: Vector2, target: Vector2, radius: float) -> void:
	var share: float = _spend_burrow(i)
	if _fruits.fire_area(i, TechniqueData.Shape.CIRCLE, origin, target, radius, 1.0 + data.burrow_spike_damage_bonus * share, 1.0 + data.burrow_spike_area_bonus * share):
		return
	var spike: AttackInfo = _base_attack(i, data)
	spike.damage *= 1.0 + data.burrow_spike_damage_bonus * share
	base_area_attack_fired.emit(TechniqueData.Shape.CIRCLE, target, target, radius * (1.0 + data.burrow_spike_area_bonus * share), spike)


# Quanto era carica la talpa (0-1): lo Spuntone se la prende tutta.
func _spend_burrow(i: int) -> float:
	var share: float = _burrow_share(i)
	if _burrow_max(i) > 0.0 and _burrow_charge[i] > 0.0:
		_set_burrow_charge(i, 0.0)
	return share


# Il colpo di un attacco base ad area: non manda mai a terra, e rallenta,
# brucia o terrorizza se i dati del mostro lo dicono.
func _base_attack(i: int, data: MonsterData) -> AttackInfo:
	var attack: AttackInfo = AttackInfo.new(_base_damage(i), data.primary_type, false)
	attack.source = i
	var affinity: float = _stat_multiplier(i, MonsterData.Stat.AFFINITY)
	attack.affinity = affinity
	attack.slow_fraction = MonsterStatsConfig.stronger_share(data.base_slow_fraction, affinity)
	attack.slow_seconds = data.base_slow_seconds
	attack.vfx = data.base_attack_vfx
	var power: float = _stat_multiplier(i, MonsterData.Stat.POWER)
	attack.burn_damage_per_second = data.base_burn_damage_per_second * (affinity if _is_wide() else power)
	attack.burn_seconds = data.base_burn_seconds
	attack.terror_seconds = data.base_terror_seconds * (stats_config.time_factor(affinity) if _is_wide() else 1.0)
	attack.vfx_sheet = data.base_attack_vfx_sheet
	attack.ignores_resistance = _mixed.is_sharp(i)
	# Ardore: l'orda dice quando la stoccata va a segno (enemies_struck senza
	# tecnica), e l'ardore cresce.
	attack.counts_struck = data.ardor_max > 0.0 and data.ardor_per_thrust > 0.0
	# Battito: anche ogni ago della Raffica a segno (enemies_struck senza
	# tecnica, dal colpo che vola).
	attack.counts_struck = attack.counts_struck or (data.heartbeat_max > 0.0 and data.heartbeat_per_needle > 0.0)
	# La fame (tasso): più è affamato, più i graffi fanno danno.
	attack.damage *= _hunger_damage_multiplier(i)
	# Lama rovente: con l'ardore pieno brucia anche la stoccata.
	var lent: TypeData = _inborn.lent_element(i, _ardor[i])
	if lent != null:
		attack.lend_state(lent, affinity)
	if _inborn.grafted(i) != null:
		attack.lend_corruption(_inborn.grafted(i))
	_crowd.blow(i, attack)
	if data.base_attack_kind == MonsterData.BaseAttack.THREAD:
		_cocoons.thread(i, attack)
	if data.base_attack_push > 0.0:
		attack.knockback = data.base_attack_push
		# La pinnata tira invece di spingere, quando la marea scende.
		attack.knockback_inward = _tide.gauge_of(i) != null and not _tide.is_rising(i)
	return attack


# Il colpo di un attacco base che vola (proiettile): come _base_attack, col
# danno già calcolato alla partenza.
func _shot_attack(i: int, data: MonsterData, damage: float) -> AttackInfo:
	var attack: AttackInfo = _base_attack(i, data)
	attack.damage = damage * _hunger_damage_multiplier(i)
	return attack


func _direction_to(from: Vector2, to: Vector2) -> Vector2:
	var direction: Vector2 = to - from
	return direction.normalized() if direction.length_squared() > 0.000001 else Vector2.UP


# Le ricariche scorrono con il tempo di gioco: in Focus rallentano anche loro.
# Scintilla a tutti le fa scorrere più in fretta.
func _update_cooldowns(sim_delta: float) -> void:
	var changed: bool = false
	for k: int in _cooldown_left.size():
		if _cooldown_left[k] > 0.0 and (not _is_out(_technique_owner[k]) or _inborn.recharges_outside(_technique_owner[k])):
			var speed: float = _recharge_speed(_technique_owner[k], k) if not _boosts.is_empty() else 1.0
			_cooldown_left[k] = maxf(_cooldown_left[k] - sim_delta * speed, 0.0)
			changed = true
	if changed:
		technique_cooldowns_changed.emit(_cooldown_left)
	# Passo M26: Overclock resta armato per un po'.
	if _overclock_left > 0.0:
		_overclock_left = maxf(_overclock_left - sim_delta, 0.0)
		if _overclock_left <= 0.0:
			_overclock_charges = 0
	_update_seconds(sim_delta)


# A Focus chiuso la coda si svuota: la prima parte subito, le altre a intervalli.
# L'attesa scorre sempre, così una tecnica che entra in coda a Focus chiuso
# (succede solo nelle scene di prova) parte subito se l'ultima è partita da più
# di launch_interval.
func _update_queue(sim_delta: float) -> void:
	_launch_timer = maxf(_launch_timer - sim_delta, 0.0)
	# Colpi legati: si riparte dal fotogramma dopo la fine dell'attesa, quando
	# anche il combattimento l'ha contata tutta e il colpo lento è arrivato.
	var landing: bool = _landing_wait > 0.0
	_landing_wait = maxf(_landing_wait - sim_delta, 0.0)
	_show_left = maxf(_show_left - sim_delta, 0.0)
	# A gioco fermo (cut-in, level-up, evoluzione) la coda aspetta.
	if _focus_active or _queue_slots.is_empty() or _launch_timer > 0.0 or landing or _launch_held or sim_delta <= 0.0:
		return
	var slot: int = _queue_slots[0]
	if _sprint.is_chasing(_technique_owner[slot]) or _plates.is_rolling(_technique_owner[slot]) or _holes.is_retracing(_technique_owner[slot]):
		return  # sta ancora inseguendo, o rotolando: la sua prossima mossa aspetta
	if _gauges.fizzles(_technique_owner[slot], _techniques[slot]):
		# Non può partire (nessuno brucia, nessun anello acceso): non spende niente, e chi la teneva è libero.
		_forget_queued(0)
		_held[_technique_owner[slot]] = 1 if _queued_count(_technique_owner[slot]) > 0 else 0
		_give_back(0)
		_tell_queue()
		return
	_launch_timer = config.launch_interval
	# Una tecnica partita senza che il Focus si sia chiuso con lei in coda
	# (succede nelle scene di prova): la raffica è lei con quelle in coda.
	if not _burst_slots.has(slot):
		_open_burst()
	var a: Vector2 = _queue_a[0]
	var b: Vector2 = _queue_b[0]
	var off: Vector2 = _inborn.arrive_for(_technique_owner[slot], _queue_from[0])
	if off != Vector2.ZERO:
		# Doveva partire da un altro punto (il furetto è caduto): la mira si sposta con lui.
		var reach: float = _techniques[slot].attack_range
		var at: Vector2 = _hold_position[_technique_owner[slot]]
		if _techniques[slot].shape == TechniqueData.Shape.CIRCLE:
			a = at + (a - at).limit_length(reach)
			b = a
		else:
			a += off
			b += off
	_forget_queued(0)
	technique_queue_changed.emit(_queue_slots)
	_launch(slot, a, b)
	_inborn.tell_starts()


# La raffica che comincia è quello che c'è in coda adesso.
func _open_burst() -> void:
	_burst_slots = _queue_slots.duplicate()
	_burst_launched = 0
	_shot_moves.clear()
	_shot_gems.clear()
	_inborn.open_burst()
	_shoal.open_burst()
	_calm.open_burst()


# --- Colpi legati (tutto spento con links_config vuoto) ---

## Da collegare al segnale links_changed dell'orda: quanti nemici sono legati.
func on_links_changed(count: int) -> void:
	_linked = count


## Mette la gemma gem sulla tecnica slot, al posto di quella che c'era (null = la
## toglie). Vale per le prossime conferme e i prossimi lanci: i prezzi già
## pagati restano.
func set_gem(slot: int, gem: MoveGemData) -> void:
	if links_config == null or slot < 0 or slot >= _technique_gems.size():
		return
	_technique_gems[slot] = gem
	_emit_gems()


func _emit_gems() -> void:
	if links_config != null:
		technique_gems_changed.emit(_technique_gems.duplicate())


# La gemma sulla mossa di questo posto (null = nessuna).
func _gem_of(slot: int) -> MoveGemData:
	return _technique_gems[slot] if links_config != null else null


# Le gemme della coda, in ordine, più quella della mossa entering in fondo.
func _queue_gems(entering: int) -> Array[MoveGemData]:
	var gems: Array[MoveGemData] = []
	for queued: int in _queue_slots:
		gems.append(_gem_of(queued))
	gems.append(_gem_of(entering))
	return gems


# La mossa appena uscita dal posto place della coda se ne va dalla squadra: il
# suo Focus torna. Coi colpi legati si dice il posto, perché i costi possono
# essere diversi; spenti, il Tempo rende quello dell'ultima, come sempre.
func _give_back(place: int) -> void:
	if links_config != null:
		technique_withdrawn.emit(place)
	else:
		technique_unqueued.emit()


# Quanto dura in più la ricarica della tecnica per la sua gemma (1 = niente).
func _gem_recharge(slot: int) -> float:
	return LinkRules.gem_factor(_gem_of(slot), "cooldown")


# Quanto danno fa la tecnica con la sua gemma (1 = tutto).
func _gem_damage(slot: int) -> float:
	return LinkRules.gem_factor(_gem_of(slot), "damage")


## Da collegare al segnale forecast_requested dei fili (LinkView): come
## partirebbero le mosse in coda, più quella che si mira (slot aimed, -1 =
## nessuna) da a a b. Risponde link_forecast_changed.
func on_link_forecast_requested(aimed: int, a: Vector2, b: Vector2) -> void:
	if links_config == null:
		return
	var slots: PackedInt32Array = _queue_slots.duplicate()
	var aims: PackedVector2Array = PackedVector2Array()
	for k: int in slots.size():
		aims.append_array([_queue_a[k], _queue_b[k]])
	if aimed >= 0 and aimed < _techniques.size() and not slots.has(aimed):
		slots.append(aimed)
		aims.append_array([a, b])
	var moves: Array[TechniqueData] = []
	var gems: Array[MoveGemData] = []
	# Batteria e Ardore di ogni mostro, come li lasciano le mosse prima.
	var charges: Dictionary = {}
	var ardors: Dictionary = {}
	# Le perle: di chi → [chi ce l'ha, quanto è carica].
	var pearls: Dictionary = {}
	# A chi sarà stato battuto il cinque.
	var clapped: Dictionary = {}
	# Carica sotto terra, battito e fame: [quanto resta, per mostro].
	var stores: Dictionary = {}
	var gauges: Dictionary = {}
	var starts: PackedVector2Array = _inborn.starts(aimed if slots.size() > _queue_slots.size() else -1, a, b)
	# La fiamma e chi è affilato, come saranno quando tocca a ogni mossa.
	var fire: SquadMixed.Flame = null
	if _mixed.flame != null:
		fire = SquadMixed.Flame.new()
		fire.giver = _mixed.flame.giver
		fire.uses = _mixed.flame.uses
	var sharp: Dictionary = _mixed.sharp_now()
	var fresh: Dictionary = {}
	var drunk: bool = false
	var last_type: TypeData = null
	# Le impronte di chi se le ricorda, come saranno quando tocca a ogni mossa.
	var prints: Dictionary = {}
	# E la luce di chi si accende e si spegne.
	var lights: Dictionary = {}
	var tides: Dictionary = {}
	# E chi ha già usato la prima mossa di Esce diverso.
	var changed: Dictionary[int, bool] = {}
	for place: int in slots.size():
		var slot: int = slots[place]
		var monster: int = _technique_owner[slot]
		var move: TechniqueData = _techniques[slot].duplicate()
		move.origin = _techniques[slot].origin
		move.eye_at = _techniques[slot].eye_at
		move.circuit = _techniques[slot].circuit
		move.laps = _techniques[slot].laps
		if move.picks == TechniqueData.Picks.AROUND_PRINTS:
			move.prints = _prints.foreseen(monster, prints)
		var forecast: LaunchForecast = LaunchForecast.new()
		forecast.outside = _burst_alterations(slot, move, slots, place == 0, place == slots.size() - 1)
		forecast.slot = slot
		forecast.monster = monster
		forecast.interval = config.launch_interval
		forecast.from = starts[place] if starts[place].is_finite() else _hold_position[monster] if _queued_count(monster) > 0 else _standing_at(monster)
		forecast.note = _inborn.note_for(monster, move, starts[place], _technique_owner[slots[place - 1]] if place > 0 else -1, ardors.get(monster, _ardor[monster]))
		var taken: TypeData = _inborn.borrowed(monster, _technique_owner[slots[place - 1]] if place > 0 else -1, last_type)
		if taken != null:
			move.type = taken
			forecast.note = _joined(forecast.note, "prende l'elemento di prima: %s" % taken.display_name)
		if move.casts_print:
			move.second_cast = _prints.cast(monster, move, _prints.foreseen(monster, prints))
			forecast.note = _joined(forecast.note, _prints.note_for(monster, move, prints))
		last_type = move.type
		var bolts: int = _antlers.gift_at(monster, forecast.from)
		if bolts > 0:
			forecast.note = _joined(forecast.note, "mangia le corna: +%d fulmin%s" % [bolts, "e" if bolts == 1 else "i"])
		var mixed: String = _mixed.note_for(monster, _techniques[slot], forecast.from, fire, sharp)
		if mixed != "":
			forecast.note = mixed if forecast.note == "" else "%s  ·  %s" % [forecast.note, mixed]
		forecast.full_damage = move.ignores_resistance or sharp.has(monster)
		if SquadMixed.takes_flame(monster, move, fire):
			fire.uses -= 1
			fire = fire if fire.uses > 0 else null
		if move.flame_uses > 0:
			fire = SquadMixed.lit_by(monster, move)
		if move.sharpens():
			for mate: int in _mixed.sharpened_by(monster, move, forecast.from):
				sharp[mate] = true
		move.keeps_character = _techniques[slot].keeps_character
		forecast.floats = _floats(monster)
		forecast.power = _forecast_power(monster, move, charges, ardors, stores) * _forecast_place(move, place)
		if not fresh.has(monster):
			fresh[monster] = true
			forecast.power *= 1.0 + _mixed.fresh_bonus(monster)
		if not drunk and _mixed.drinks(monster, move):
			drunk = true
			forecast.power *= 1.0 + _mixed.nectar
			forecast.note = SquadMixed.nectar_note(_mixed.nectar) if forecast.note == "" else "%s  ·  %s" % [forecast.note, SquadMixed.nectar_note(_mixed.nectar)]
		forecast.avenges = _avenges(move)
		forecast.leaves_zone = move.hunger_gain > 0.0 and _hunting[monster] == 0 and monsters[monster].hunger_max > 0.0 and _hunger[monster] + move.hunger_gain >= monsters[monster].hunger_max * monsters[monster].hunger_hunt_share
		forecast.area = _forecast_area(monster, move, charges, ardors)
		_pouch.foresee(monster, moves[-1] if place > 0 else null, gauges)
		var held_before: float = gauges.get(monster, _gauges.value(monster))
		var worth: Vector3 = _gauges.forecast(monster, move, gauges, forecast)
		if move.heal_per_missing > 0.0:
			forecast.heals = move.heal_fraction * (1.0 + move.heal_per_missing * _gauges.missing(monster, held_before))
		if _inborn.fires_again(monster, held_before, gauges.get(monster, held_before)):
			forecast.note = SquadPassives.AGAIN_NOTE if forecast.note == "" else "%s  ·  %s" % [forecast.note, SquadPassives.AGAIN_NOTE]
		var extra: String = _inborn.full_note(monster, move, forecast.is_full)
		if extra != "":
			forecast.note = extra if forecast.note == "" else "%s  ·  %s" % [forecast.note, extra]
		var butts: Array = _charges.forecast(monster, move, forecast.held)
		forecast.power *= butts[0]
		if butts[1] != "":
			forecast.note = butts[1] if forecast.note == "" else "%s  ·  %s" % [forecast.note, butts[1]]
		move.is_lit = _light.foreseen(monster, lights)
		var lit: Vector2 = SquadLight.worth(move, move.is_lit)
		var rising: bool = _tide.foreseen(monster, move, tides)
		forecast.area *= lit.x * _bell.wider(monster, _techniques[slot]) * _tide.wider(monster, move, rising)
		forecast.picks = int(lit.y) if lit.y > 0.0 else forecast.picks
		if _light.gauge_of(monster) != null:
			forecast.note = _joined(forecast.note, SquadLight.note_for(move, move.is_lit)) if SquadLight.note_for(move, move.is_lit) != "" else forecast.note
			_light.foresee(monster, lights)
		var shoal: String = _shoal.note_for(monster, move)
		if shoal != "":
			forecast.note = _joined(forecast.note, shoal)
		var calm: String = _calm.note_for(monster, move)
		if calm != "":
			forecast.note = _joined(forecast.note, calm)
		var bones: String = _trophies.note_for(monster, move, place == slots.size() - 1, slots.size() == 1)
		if bones != "":
			forecast.note = _joined(forecast.note, bones)
		for told: String in [_tide.note_for(monster, move, rising), _castle.note_for(monster, move, held_before), _hopper.note_for(monster, move, held_before), _pearl.foresee(monster, move, pearls), _poles.foresee(monster, slot, move, aims[place * 2], clapped), _mouths.note_for(monster, move), _streak.note_for(monster, move), _bubbles.note_for(monster, move), _stones.note_for(monster, move, forecast.from), _decoy.note_for(monster, move), _kids.note_for(monster, move), _wakes.note_for(monster, move), _wires.note_for(monster, move, held_before), _plates.note_for(monster, move, _technique_owner[slots[place - 1]] if place > 0 else -1), _holes.note_for(monster, move), _pieces.note_for(monster, move), _pouch.note_for(monster, move, moves[-1] if place > 0 else null), _bell.note_for(monster, move)]:
			if told != "":
				forecast.note = _joined(forecast.note, told)
		var out_of: String = _cocoons.foresee(monster, move, forecast, changed)
		if out_of != "":
			forecast.note = _joined(forecast.note, out_of)
		_gauges.forecast_shared(monster, move, gauges)
		_prints.foresee(monster, move, aims[place * 2], aims[place * 2 + 1], prints, gauges)
		if move.picks == TechniqueData.Picks.AROUND_PRINTS:
			prints[monster] = [] as Array[PrintMark]
		elif move.second_cast != null:
			(prints[monster] as Array[PrintMark]).resize(maxi((prints[monster] as Array[PrintMark]).size() - 2, 0))
			gauges[monster] = float((prints[monster] as Array[PrintMark]).size())
		forecast.power *= worth.x
		forecast.area *= worth.y
		move.duration *= worth.z
		move.forecast = forecast
		moves.append(move)
		gems.append(_gem_of(slot))
	link_forecast_changed.emit(moves, gems, aims)


static func _joined(note: String, more: String) -> String:
	return more if note == "" else "%s  ·  %s" % [note, more]


# Quanto varrà il danno della mossa per quello che il suo mostro ha da parte: gli
# stessi conti del lancio (_use_ardor, _use_heartbeat, _use_burrow_charge,
# _use_hunger). stores segna quello che la mossa spende; la
# batteria e l'Ardore li segna _forecast_area, subito dopo.
func _forecast_power(monster: int, move: TechniqueData, charges: Dictionary, ardors: Dictionary, stores: Dictionary) -> float:
	var data: MonsterData = monsters[monster]
	var power: float = 1.0
	var charge: float = charges.get(monster, float(_battery[monster]) / data.battery_sparks if data.battery_sparks > 0 else 0.0)
	if move.effect == TechniqueData.Effect.DISCHARGE:
		power *= 1.0 + move.battery_damage_bonus * charge
	if data.ardor_max > 0.0:
		var ardor: float = clampf(ardors.get(monster, _ardor[monster]) / data.ardor_max, 0.0, 1.0)
		power *= 1.0 + (move.ardor_damage_bonus if move.spends_ardor else data.ardor_damage_bonus) * ardor
	if move.spends_burrow_charge and _burrow_max(monster) > 0.0:
		power *= 1.0 + move.burrow_damage_bonus * (stores.get(monster, _burrow_share(monster)) as float)
		stores[monster] = 0.0
	if data.heartbeat_max > 0.0:
		var beat: float = stores.get(monster, clampf(_heartbeat[monster] / data.heartbeat_max, 0.0, 1.0))
		if move.effect == TechniqueData.Effect.HEARTBEAT_RUSH:
			stores[monster] = 1.0
			stores[[monster, "held"]] = move.duration > 0.0
		elif move.spends_heartbeat:
			power *= 1.0 + move.heartbeat_damage_bonus * beat
			if not stores.get([monster, "held"], _heartbeat_hold[monster] > 0.0):
				stores[monster] = 0.0
	if data.hunger_max > 0.0:
		var hunger: float = stores.get(monster, clampf(_hunger[monster] / data.hunger_max, 0.0, 1.0))
		power *= 1.0 + (move.hunger_sate_damage_bonus if move.sates_hunger else data.hunger_damage_bonus) * hunger
		stores[monster] = 0.0 if move.sates_hunger else minf(hunger + move.hunger_gain / data.hunger_max, 1.0)
	if _avenges(move):
		power *= 1.0 + move.avenge_bonus
	return power


# Quanto vale il posto nella raffica: chi apre (Overclock e simili). La classe la dice
# a parte il combattimento.
func _forecast_place(move: TechniqueData, place: int) -> float:
	return 1.0 + move.opener_damage if place == 0 else 1.0


# Riposte: il domatore è appena stato colpito.
func _avenges(technique: TechniqueData) -> bool:
	return technique.avenge_bonus > 0.0 and _since_tamer_hit <= technique.avenge_seconds


# Quanto batteria e Ardore allargano l'area della mossa, come fa
# il combattimento al lancio; segna quello che la mossa consuma.
func _forecast_area(monster: int, move: TechniqueData, charges: Dictionary, ardors: Dictionary) -> float:
	var data: MonsterData = monsters[monster]
	var area: float = 1.0
	var charge: float = charges.get(monster, float(_battery[monster]) / data.battery_sparks if data.battery_sparks > 0 else 0.0)
	if move.effect == TechniqueData.Effect.DISCHARGE:
		area *= 1.0 + move.battery_area_bonus * charge
		charges[monster] = 0.0
	if data.ardor_max > 0.0:
		var ardor: float = ardors.get(monster, _ardor[monster])
		if move.spends_ardor:
			area *= 1.0 + move.ardor_area_bonus * clampf(ardor / data.ardor_max, 0.0, 1.0)
			ardor = 0.0
		elif _moves_monster(move):
			ardor = minf(ardor + data.ardor_per_dash, data.ardor_max)
		ardors[monster] = ardor
	# La pozza e i tentacoli hanno la misura della mossa e basta.
	return 1.0 if move.effect == TechniqueData.Effect.HEAL_AND_SCALD or move.grab_count > 0 else area


# Annuncia la mossa che sta per partire (già tolta dalla coda) e risponde di
# quanto cresce. I posti sono quelli veri: le mosse già partite, lei, e quelle
# ancora in coda.
func _start_shot(slot: int, a: Vector2, b: Vector2) -> float:
	var technique: TechniqueData = _techniques[slot]
	var place: int = _shot_moves.size()
	_shot_moves.append(technique)
	_shot_gems.append(_gem_of(slot))
	var moves: Array[TechniqueData] = _shot_moves.duplicate()
	var gems: Array[MoveGemData] = _shot_gems.duplicate()
	for queued: int in _queue_slots:
		moves.append(_techniques[queued])
		gems.append(_gem_of(queued))
	var monster: int = _technique_owner[slot]
	var points: PackedVector2Array = _launch_points(monster, technique, a, b)
	var shot: LinkShot = LinkShot.new()
	shot.technique = technique
	shot.active = LinkRules.active_at(moves, gems, place)
	shot.gem = gems[place]
	shot.double_hit = place > 0 and gems[place - 1] != null and gems[place - 1].id == MoveGemData.Id.DOUBLE_KNOT
	shot.last = _queue_slots.is_empty()
	shot.strikes = technique.strikes_at_launch()
	shot.point = LaunchForecast.aimed_point(points)
	shot.landing = LaunchForecast.landing(technique, _hold_position[monster], points, horde)
	link_shot_started.emit(shot)
	_landing_wait = shot.wait_seconds(links_config)
	if _landing_wait > 0.0:
		landing_awaited.emit(_landing_wait)
	# L'annuncio chiude la mossa prima e può spezzare la catena: i legati si
	# contano solo adesso (Valanga).
	return LinkRules.scale_at(moves, gems, place, _linked, links_config)


## Da collegare al segnale windup_changed del sistema Tempo: durante la carica
## il mostro che sta per lanciare si accende del suo contorno.
func on_windup_changed(active: bool) -> void:
	if not active or _queue_slots.is_empty():
		return
	var slot: int = _queue_slots[0]
	var monster: int = _technique_owner[slot]
	var from: Vector2 = _inborn.place_of_next(monster, _queue_from[0])
	var points: PackedVector2Array = _points_from(monster, _techniques[slot], from, _queue_a[0], _queue_b[0])
	next_shot_aimed.emit(slot, _techniques[slot], from, points[0], points[1])
	if focus_glow == null:
		return
	if monster < _shot_glow_left.size():
		_shot_glow_left[monster] = maxf(_shot_glow_left[monster], focus_glow.launch_seconds)


## Da collegare al segnale launch_held_changed del sistema Tempo: il colpo dopo
## aspetta il ralenti di quello prima (che per un colpo lento comincia quando
## arriva) e la propria carica.
func on_launch_held_changed(held: bool) -> void:
	_launch_held = held


# Lancia una tecnica dal punto in cui il suo mostro è fermo (_hold_position):
# parte la ricarica e il combattimento ne applica l'effetto.
# Le senza mira partono dal mostro (a = b = dov'è), tranne lo scatto verso il
# domatore (a = b = dove atterra) e il lampo a catena (a = b = il primo nemico).
func _launch(slot: int, a: Vector2, b: Vector2) -> void:
	var monster: int = _technique_owner[slot]
	var technique: TechniqueData = _techniques[slot]
	var origin: Vector2 = _hold_position[monster]
	if technique.seeks_shoal:
		technique.eye_at = _shoal.at_of(monster)
	if technique.seeks_bell:
		technique.eye_at = _bell.at_of(monster)
	# Colpi legati: di quanto cresce. Prima delle alterazioni, perché l'annuncio
	# può far salire un livello, che ricalcola la tecnica.
	var growth: float = _start_shot(slot, a, b) if links_config != null else 1.0
	# Raffica: per questo lancio la tecnica in campo cambia (poi torna com'era).
	var burst_before: Dictionary = _burst_alterations(slot, technique, _burst_slots, _burst_launched == 0, _queue_slots.is_empty())
	if growth > 1.0:
		burst_before.merge(LinkRules.grow(technique, burst_before, growth, links_config))
		burst_before["launch_growth"] = technique.launch_growth
		technique.launch_growth = growth
	# Il prezzo di Testarda e Staffetta: meno danno, solo per questo lancio.
	var gem_damage: float = _gem_damage(slot)
	if gem_damage != 1.0:
		for property: String in ["damage", "damage_per_second"]:
			if not burst_before.has(property):
				burst_before[property] = technique.get(property)
			technique.set(property, technique.get(property) * gem_damage)
	if _avenges(technique):
		technique_empowered.emit(slot, 1.0 + technique.avenge_bonus)
	_burst_launched += 1
	var borrowed: TypeData = _inborn.borrows_now(monster)
	if borrowed != null:
		burst_before["type"] = technique.type
		technique.type = borrowed
	_prints.lend(monster, technique, burst_before)
	_fear.lend(monster, technique, burst_before)
	_sprint.lend(monster, technique, burst_before)
	_plates.lend(monster, technique, burst_before)
	_trophies.lend(monster, technique, burst_before)
	_cocoons.lend(monster, technique, burst_before)
	_pouch.lend(monster, technique, burst_before)
	technique.is_lit = _light.is_lit(monster)
	_inborn.colored(monster, technique.type)
	if _queue_slots.is_empty():
		_burst_slots = PackedInt32Array()
	# Una linea o un cono più lunghi arrivano più lontano nella stessa direzione.
	if burst_before.has("attack_range") and float(burst_before["attack_range"]) > 0.0 and (technique.shape == TechniqueData.Shape.LINE or technique.shape == TechniqueData.Shape.CONE):
		b = a + (b - a) * (technique.attack_range / float(burst_before["attack_range"]))
	var points: PackedVector2Array = _launch_points(monster, technique, a, b)
	a = points[0]
	b = points[1]
	if technique.lead_range > 0.0:
		technique.lead_to = b
		b = a
	# Con altre tecniche in coda resta fermo (la prossima parte da qui).
	_held[monster] = 1 if _queued_count(monster) > 0 else 0
	# Overclock: quanto vale la seconda volta di questa mossa (0 = parte una volta sola).
	var second: float = maxf(_overclock_launch(technique), _inborn.take_second(monster))
	if second > 0.0 and not _repeats(technique):
		if not burst_before.has("duration"):
			burst_before["duration"] = technique.duration
		technique.duration *= 1.0 + second
		if technique.latches:
			burst_before["stun_seconds"] = technique.stun_seconds
			technique.stun_seconds *= 1.0 + second
		if technique.effect == TechniqueData.Effect.CHASE:
			technique.hits = roundi(technique.hits * (1.0 + second))
	var longer: float = _gauges.seconds_factor(monster, technique)
	if longer != 1.0:
		if not burst_before.has("duration"):
			burst_before["duration"] = technique.duration
		technique.duration *= longer
	var lit: Vector2 = SquadLight.worth(technique, technique.is_lit)
	_tide.lend(monster, technique, origin, a)
	_hopper.lend(monster, technique, origin)
	_pearl.lend(monster, technique)
	var wider: float = _gauges.radius_factor(monster, technique) * lit.x * _bell.wider(monster, technique) * _tide.wider(monster, technique, technique.tide_rises)
	if wider != 1.0:
		if not burst_before.has("radius"):
			burst_before["radius"] = technique.radius
		technique.radius *= wider
	if technique.heal_per_missing > 0.0:
		var gone: int = _gauges.missing(monster)
		burst_before["heal_fraction"] = technique.heal_fraction
		technique.heal_fraction *= 1.0 + technique.heal_per_missing * gone
		deed_done.emit(&"TAMER_HEALED", 1, monster)
		if gone >= LOW_GILLS:
			deed_done.emit(&"HEALED_LOW", 1, monster)
		_inborn.renews(monster, technique)
	if technique.gauge_jumps:
		burst_before["chain_jumps"] = technique.chain_jumps
		technique.chain_jumps = floori(_gauges.value(monster) + 0.001)
	if technique.graft_seconds > 0.0 and technique.helps_ally() and technique.ally >= 0:
		_inborn.graft(technique.ally, technique)
	if technique.effect == TechniqueData.Effect.SCATTER:
		burst_before["pick_count"] = technique.pick_count
		technique.pick_count = LaunchForecast.more_seeds(technique, int(lit.y) if lit.y > 0.0 else _gauges.picks_of(monster, technique, _gauges.value(monster)), technique.launch_growth)
		_last_picks[slot] = technique.pick_count
		if technique.full_heal > 0.0:
			burst_before["heal_fraction"] = technique.heal_fraction
			technique.heal_fraction = technique.full_heal if _gauges.is_full(monster) else 0.0
	_start_moving(monster, technique, origin, a, b)
	_inborn.escort(monster, origin)
	match technique.effect:
		TechniqueData.Effect.STAT_BOOST:
			_start_boost(monster, slot, technique)
		TechniqueData.Effect.NEEDLE_STORM:
			_start_storm(monster, slot, technique, a)
		TechniqueData.Effect.SQUAD_BOOST:
			# Quick Charge, Second Wind: tutta la squadra, lui compreso. Passo
			# M26: Quick Charge con la sua Forma solo lui; Overclock (nessuna
			# statistica) non mette potenziamenti, ricarica le prossime tecniche.
			var seconds: float = technique.duration
			for m: int in monsters.size():
				if (technique.boost_self_only and m != monster) or (technique.boost_others_only and m == monster) or (technique.helps_ally() and m != technique.ally) or _neutral_boost(technique):
					continue
				_add_boost(m, slot, technique.boost_stat, technique.boost_multiplier, seconds, technique.recharge_speed, monster)
				if not is_equal_approx(technique.second_boost_multiplier, 1.0):
					_add_boost(m, slot, technique.second_boost_stat, technique.second_boost_multiplier, seconds, 1.0, monster)
		TechniqueData.Effect.MEND:
			if technique.mend_haste > 0.0 and technique.ally >= 0:
				_add_boost(technique.ally, slot, MonsterData.Stat.MOVE_SPEED, 1.0 + technique.mend_haste, technique.mend_haste_seconds, 1.0, monster)
	# Spallata: un passo avanti, verso dove punta.
	if technique.step_forward > 0.0 and a.distance_squared_to(b) > 0.0001:
		_start_dash(monster, a + (b - a).normalized() * technique.step_forward, technique.dash_speed)
	var sparks: int = monsters[monster].battery_sparks
	var charge: float = float(_battery[monster]) / sparks if sparks > 0 else 0.0
	# Blow a Fuse: svuota tutta la batteria (quanto era carica lo dice al
	# combattimento, che ne fa danno e area).
	if technique.effect == TechniqueData.Effect.DISCHARGE:
		technique_battery_drained.emit(slot, charge)
		if sparks > 0 and _battery[monster] > 0:
			_battery[monster] = 0
			battery_changed.emit(monster, 0, sparks)
			_battery_emptied(monster)
	# Sotto e sopra: una tecnica lanciata da sotto terra la fa uscire (di solito
	# è già fuori: in coda resta ferma, e ferma è fuori) e, se non la sposta,
	# resta fuori un momento. Le firme poi spendono la carica, le altre no.
	if _underground[monster] == 1 and _burrow_dash[monster] == 0:
		_set_underground(monster, false, origin)
		if not _moves_monster(technique):
			_emerge_left[monster] = monsters[monster].surface_seconds
	# Richiamo: partita per ultima, è subito pronta.
	var gem: MoveGemData = _gem_of(slot)
	var recalled: bool = gem != null and gem.id == MoveGemData.Id.RECALL and _queue_slots.is_empty()
	var forced: bool = _cooldown_left[slot] > 0.0
	_start_cooldown(slot, 0.0 if recalled or _inborn.keeps_ready(monster, technique) or _shoal.keeps_ready(monster, technique) else 1.0)
	if forced:
		_inborn.overworked(monster)
	if technique.kill_recharge < 1.0:
		_kill_recharge_armed[technique] = true
	state_lent.emit(slot, _inborn.lent_element(monster, _ardor[monster]))
	_use_ardor(monster, slot, technique)
	_use_heartbeat(monster, slot, technique)
	_use_burrow_charge(monster, slot, technique)
	_use_hunger(monster, slot, technique)
	_charges.launched(monster, slot, technique, _gauges.value(monster), a)
	_scraps.launched(monster, technique, _gauges.value(monster), a)
	_hunt.launched(monster, technique, _gauges.value(monster), _gauges.is_over(monster), origin, a)
	_antlers.launched(monster, technique, _gauges.value(monster), origin, a, b)
	_eyes.launched(monster, technique, origin, a)
	_castle.launched(monster, technique, a)
	_gauges.spent(monster, slot, technique)
	_crowd.launched(monster, technique, b - a)
	_fear.launched(monster, technique)
	_sprint.launched(monster, technique)
	_calm.launched(monster, technique)
	_streak.launched(monster, technique)
	_stones.launched(monster, technique, origin, a, b)
	_decoy.launched(monster, technique, a)
	_wires.launched(monster, technique, a)
	_wakes.launched(monster, technique, a, b)
	_trophies.launched(monster, technique, _queue_slots.is_empty(), _burst_launched <= 1)
	_scent.launched(monster, technique, a)
	_prints.launched(monster, technique, a, b)
	_gauges.shared(monster, technique)
	_pieces.launched(monster, technique)
	if _inborn.is_hungry(monster):
		appetite_lent.emit(slot)
	_mixed.launched(monster, slot, technique)
	if anim_config != null:
		# Scatta verso dove ha mirato; le tecniche senza mira e quelle che
		# spostano il mostro (scatti, balzo, Trivella) lo fanno saltare sul posto.
		var aimed: Vector2 = (b if technique.shape != TechniqueData.Shape.CIRCLE else a) - origin
		_start_attack_pose(monster, monsters[monster], Vector2.ZERO if _moves_monster(technique) or technique.shape == TechniqueData.Shape.NO_AIM else aimed)
		_launch_with_bones(monster, technique, aimed)
	# In formazione: uno scatto di una tecnica fa scattare chi ha la passiva,
	# sul nemico più vicino al punto d'arrivo (nessuna tecnica ha un nemico
	# preciso: scatti, balzo e Trivella vanno a un punto).
	if _moves_monster(technique):
		var arrival: Vector2 = b if technique.effect == TechniqueData.Effect.DASH or technique.effect == TechniqueData.Effect.DASH_AND_BURN else a
		_start_formation(monster, arrival)
	# Nella raffica chi lancia si accende del suo contorno per un attimo.
	if focus_glow != null and monster < _shot_glow_left.size():
		_shot_glow_left[monster] = focus_glow.launch_seconds
	_lend_rider(monster, technique, origin)
	_harvested.erase(technique)
	_show_left = technique.landing_seconds(origin, a) + SHOW_MOST
	technique_launched.emit(slot, technique, origin, a, b)
	_prints.used(monster, technique)
	_castle.used(monster, technique, origin, a, b)
	_pearl.launched(monster, technique, a)
	_poles.launched(monster, technique)
	_pouch.launched(monster, technique, a, b)
	_shoal.launched(monster, a, b)
	_light.launched(monster)
	_riddles.launched(technique)
	if second > 0.0 and _repeats(technique):
		_plan_second(slot, technique, origin, a, b, second)
	_inborn.mimic(monster, technique, a, b)
	_inborn.launched(monster, _queue_slots.is_empty())
	for property: String in burst_before.keys():
		technique.set(property, burst_before[property])
	# Un livello salito proprio col colpo ha già cambiato i numeri: si rifanno.
	var now: int = _techniques.find(technique)
	if (growth > 1.0 or gem_damage != 1.0) and now != -1:
		_refresh_technique(now)


# Quello che la mossa porta con sé per le passive dei compagni: la lima, la scossa, il vento.
func _lend_rider(monster: int, technique: TechniqueData, origin: Vector2) -> void:
	var rider: HordeRiders.Rider = HordeRiders.Rider.new()
	_plates.rides(monster, rider, _burst_launched <= 1)
	_pearl.rides(monster, rider, technique)
	if technique.hurts():
		_poles.rides(monster, rider)
		_wires.rides(monster, rider)
		_wakes.rides(monster, rider)
		_holes.rides(monster, rider, origin)
	rider_lent.emit(technique, rider)


# La mossa sposta il suo mostro (scatti, balzi, scavi): parte da origin.
func _start_moving(monster: int, technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2) -> void:
	match technique.effect:
		TechniqueData.Effect.BALLOON:
			_cancel_sit_leap(monster)
			_cancel_obstacle_leap(monster)
			_fear.take_off(monster, origin)
		TechniqueData.Effect.CHASE:
			_cancel_sit_leap(monster)
			_cancel_obstacle_leap(monster)
			_sprint.take_off(monster, origin)
		TechniqueData.Effect.ROLL:
			_cancel_sit_leap(monster)
			_cancel_obstacle_leap(monster)
			_plates.take_off(monster, origin)
		TechniqueData.Effect.DAMAGE when technique.seeks_prey:
			# Crunch Time: addosso alla preda.
			_start_dash(monster, a + (origin - a).limit_length(0.8), technique.dash_speed)
		TechniqueData.Effect.DASH, TechniqueData.Effect.DASH_AND_BURN:
			_start_dash(monster, b, technique.dash_speed, technique.passes_walls)
			if technique.glide_height > 0.0:
				# Updraft Glide: plana, sopra a tutti.
				_leap_from[monster] = origin
				_leap_height[monster] = technique.glide_height
				_begin_arc(monster, origin, _dash_target[monster])
		TechniqueData.Effect.LEAP_AND_BURN:
			if technique.charges or _charges.passing:
				# Hothead: corre a testa bassa, e gli ostacoli lo fermano.
				_start_dash(monster, a, technique.dash_speed)
				return
			# Salta sul centro del cerchio mirato, ad arco.
			_start_dash(monster, a, technique.dash_speed, true)
			_leap_from[monster] = origin
			_leap_height[monster] = technique.leap_height
			_begin_arc(monster, origin, _dash_target[monster])
		TechniqueData.Effect.BURROW:
			# Trivella: va sotto terra fino al centro del cerchio mirato.
			# Sale quando il colpo arriva: con Swallow Whole aspetta che l'anello si chiuda.
			var under: float = technique.landing_seconds(origin, a)
			_start_dash(monster, a, origin.distance_to(a) / under if technique.swallow_seconds > 0.0 and under > 0.0 else technique.dash_speed, true)
			_burrow_dash[monster] = 1
		TechniqueData.Effect.DASH_TO_TAMER:
			_start_dash(monster, a, technique.dash_speed, true)
	# Latch On: verso il nemico; dove si ferma lo dice l'orda (on_latched).
	if technique.latches:
		_start_dash(monster, a, technique.dash_speed, true)
		_leap_from[monster] = origin
		_leap_height[monster] = technique.leap_height
		_begin_arc(monster, origin, _dash_target[monster])
	if technique.stays_seconds > 0.0:
		_stay_left[monster] = technique.stays_seconds
	if technique.pulls_to_self and monster != _ridden:
		# È lui la calamita: si pianta finché tira.
		_held[monster] = 1
		_surface_left[monster] = technique.duration
	if _leap_height[monster] > 0.0:
		_inborn.leaps(monster)
	if technique.guards_in_person:
		_bodyguard[monster] = technique.duration
	if technique.wall_in_person:
		_charges.stand_wall(monster, LaunchForecast.behind_wall(_tamer_pos, a), technique.duration)
	# Ravage: addosso a chi scappa.
	if technique.pounce_range > 0.0 and origin.distance_to(a) > ARRIVE_DISTANCE:
		_start_dash(monster, a, technique.dash_speed, true)
		_leap_from[monster] = origin
		_leap_height[monster] = technique.leap_height
		_begin_arc(monster, origin, _dash_target[monster])


# I due punti veri di un lancio mirato da a a b, dal punto in cui è fermo il mostro,
# tenuti nella mappa.
func _launch_points(monster: int, technique: TechniqueData, a: Vector2, b: Vector2) -> PackedVector2Array:
	return _points_from(monster, technique, _hold_position[monster], a, b)


# Lo stesso, col mostro nel punto at.
func _points_from(monster: int, technique: TechniqueData, at: Vector2, a: Vector2, b: Vector2) -> PackedVector2Array:
	if technique.helps_ally():
		# Dov'è adesso chi si era scelto. Se intanto è andato a terra (o si è
		# rialzato chi non serve), chi gli è più vicino.
		if not AllyAim.can_help(technique.ally_target, monster, technique.ally, _down, _team):
			technique.ally = _ally_near(_techniques.find(technique), a)
		if technique.ally != TechniqueData.ALLY_NONE:
			a = _ally_place(technique.ally)
		return PackedVector2Array([a, a])
	if technique.seeks_burning > 0.0:
		# Heatseeker: va da sola su chi brucia di più adesso.
		var hot: Vector2 = _gauges.hottest(at, technique)
		a = hot if hot.is_finite() else a
		b = a
	var points: PackedVector2Array = LaunchForecast.launch_points(technique, at, _tamer_pos, a, b, horde, _prey)
	return LaunchForecast.kept(technique, at, points[0], points[1], map_shape, _floats(monster))


# Se la tecnica sposta il mostro (scatti e balzi).
static func _moves_monster(technique: TechniqueData) -> bool:
	return technique.seeks_prey or technique.effect in [TechniqueData.Effect.DASH, TechniqueData.Effect.DASH_AND_BURN, TechniqueData.Effect.DASH_TO_TAMER, TechniqueData.Effect.LEAP_AND_BURN, TechniqueData.Effect.BURROW, TechniqueData.Effect.BALLOON, TechniqueData.Effect.CHASE, TechniqueData.Effect.ROLL]


# Scatto: il mostro resta "tenuto" ancora un attimo, il tempo di arrivare a
# target (nel mondo) alla velocità data. Con carried passa sopra o sotto gli
# ostacoli e atterra dove può stare; se no va dritto, e si ferma contro il primo.
func _start_dash(monster: int, target: Vector2, speed: float, carried: bool = false) -> void:
	_cancel_sit_leap(monster)
	if _obstacle_leap[monster] == 1:
		_world_positions[monster] = _obstacle_leap_to[monster]
		_cancel_obstacle_leap(monster)
	_held[monster] = 1
	_dashing[monster] = 1
	_burrow_dash[monster] = 0
	_formation[monster] = 0
	_surface_left[monster] = 0.0
	_stay_left.erase(monster)
	_bodyguard.erase(monster)
	_latch_left[monster] = 0.0
	_latch_at[monster] = Vector2.INF
	# Un ostacolo poteva tenerlo lontano dal suo posto: corre da dove si vede, se no
	# lo sprite resta indietro per tutto lo scatto.
	_offsets[monster] = _hold_position[monster] - _tamer_pos
	_carried_dash[monster] = 1 if carried else 0
	_arcs[monster] = PackedFloat32Array()
	_dash_target[monster] = _free_place(target, _floats(monster)) if carried else _run_end(monster, _hold_position[monster], target)
	_dash_speed[monster] = speed


# Dove finisce una corsa dritta del mostro da from a to: contro il primo ostacolo.
func _run_end(monster: int, from: Vector2, to: Vector2) -> Vector2:
	return map_shape.reached(from, to, _floats(monster)) if _has_obstacles() else to


# In formazione: l'alleato ally ha fatto uno scatto che arriva in arrival. Chi
# ha la passiva (libero, non raccolto per l'All-Out, passiva pronta) scatta
# sul nemico più vicino a quel punto, se ce n'è uno entro il raggio della
# passiva; all'arrivo la Raffica (vedi _process).
func _start_formation(ally: int, arrival: Vector2) -> void:
	if horde == null or _run_over or _gather_left > 0.0:
		return
	for j: int in monsters.size():
		var formation: PassiveData = _passive_with(j, PassiveData.Effect.FORMATION)
		if j == ally or formation == null or _passive_timer[j] > 0.0 or _held[j] == 1 or _obstacle_leap[j] == 1:
			continue
		var target: Vector2 = horde.nearest_enemy_position(arrival, formation.radius)
		if not target.is_finite():
			continue
		_passive_timer[j] = formation.interval
		_hold_position[j] = _world_positions[j]
		_start_dash(j, target, formation.speed * _stat_multiplier(j, MonsterData.Stat.MOVE_SPEED))
		_formation[j] = 1


# Needlestorm: per duration secondi di gioco il mostro spara hits aghi, il
# primo subito, sul nemico più vicino a center (il punto mirato). Rilanciata
# mentre dura, riparte da capo.
func _start_storm(monster: int, slot: int, technique: TechniqueData, center: Vector2) -> void:
	for storm: Array in _storms:
		if storm[1] == slot:
			_storms.erase(storm)
			break
	var interval: float = technique.duration / maxi(technique.hits, 1)
	# In fondo, di quanto è cresciuta al lancio e il danno per la sua gemma
	# (colpi legati): gli aghi partono dopo.
	_storms.append([monster, slot, 0.0, technique.duration, interval, 0, center, 0, center, technique.launch_growth, _gem_damage(slot), null, 1.0])
	needle_storm_changed.emit(monster, technique.duration)


## Da collegare al segnale needles_strengthened del combattimento: arriva
## mentre la mossa parte, prima del primo ago.
func on_needles_strengthened(slot: int, factor: float) -> void:
	for storm: Array in _storms:
		if storm[1] == slot:
			storm[10] *= factor


## La tempesta della mossa slot porta la fiamma di Pass the Torch.
func lend_storm(slot: int, element: TypeData, strength: float) -> void:
	for storm: Array in _storms:
		if storm[1] == slot:
			storm[11] = element
			storm[12] = strength


# Le tempeste scorrono col tempo di gioco. A ogni intervallo un ago, dal punto
# in cui è il mostro adesso, al nemico più vicino a dove era quello dell'ago
# prima (il primo: al centro mirato), entro il raggio della tecnica: così gli
# aghi restano sullo stesso nemico e, quando muore, passano al suo vicino.
# Senza nessuno lì vicino vanno al più vicino al domatore. Solo il primo ago fa reagire.
func _update_storms(sim_delta: float) -> void:
	var k: int = 0
	while k < _storms.size():
		var storm: Array = _storms[k]
		var monster: int = storm[0]
		var technique: TechniqueData = _techniques[storm[1]]
		storm[2] += sim_delta
		while storm[5] * storm[4] <= storm[2] and storm[5] * storm[4] < storm[3] - STORM_EPSILON:
			_fire_needle(monster, technique, storm)
			storm[5] += 1
		if storm[2] >= storm[3]:
			_storms.remove_at(k)
			needle_storm_changed.emit(monster, 0.0)
		else:
			k += 1


# Un ago di Needlestorm: un colpo che vola, della tecnica, dal mostro i al
# nemico più vicino a dove era quello di prima (o, se lì non c'è più nessuno,
# al centro mirato), entro il raggio della tecnica. Se una roccia sta in mezzo
# si giudica da dov'è il mostro, non da dove si cerca.
func _fire_needle(i: int, technique: TechniqueData, storm: Array) -> void:
	if horde == null:
		return
	var origin: Vector2 = _world_positions[i]
	var reach: float = technique.radius * storm[9]
	var target: Vector2 = horde.nearest_enemy_position(storm[6], reach, 0.0, null, false, origin)
	if not target.is_finite():
		target = horde.nearest_enemy_position(storm[8], reach, 0.0, null, false, origin)
	# Lì attorno non c'è più nessuno: gli aghi rimasti cercano chi è più vicino al domatore.
	if not target.is_finite():
		target = horde.nearest_enemy_position(_tamer_pos, technique.attack_range, 0.0, null, false, origin)
	if not target.is_finite():
		return
	storm[6] = target
	var damage: float = technique.damage * storm[10]
	var attack: AttackInfo = AttackInfo.new(damage, technique.type, true)
	attack.source = i
	attack.technique = technique
	attack.elite_multiplier = technique.elite_damage_multiplier
	attack.leaves_mark = technique.leaves_mark
	attack.can_react = technique.leaves_mark and storm[5] == 0
	# Battito: ogni ago a segno lo fa salire (l'orda lo dice con enemies_struck).
	attack.counts_struck = technique.heartbeat_per_hit > 0.0 and monsters[i].heartbeat_max > 0.0
	# Lo stato del suo elemento (Needlestorm: il confuso).
	technique.fill_states(attack)
	attack.ignores_resistance = technique.ignores_resistance or _mixed.is_sharp(i)
	if storm[11] != null:
		attack.lend_state(storm[11], storm[12])
	# Gli aghi volano come quelli della Raffica (gittata del proiettile per la
	# Portata), almeno fino al nemico e un po' oltre.
	var shot_range: float = projectile_config.attack_range * _stat_multiplier(i, MonsterData.Stat.REACH)
	base_attack_fired.emit(origin, _direction_to(origin, target), attack, false, maxf(shot_range, origin.distance_to(target) + reach), 0, 0.0)
	# Passo M26: con la Forma del colpo singolo forte un secondo ago, con meno
	# danno, sul nemico più vicino al primo (lui escluso), entro il raggio.
	if technique.second_target > 0.0:
		var second: Vector2 = horde.nearest_enemy_position(target, reach, NEAREST_STEP, null, false, origin)
		if second.is_finite():
			var other: AttackInfo = attack.with_damage(attack.damage * technique.second_target)
			other.counts_struck = attack.counts_struck
			base_attack_fired.emit(origin, _direction_to(origin, second), other, false, maxf(shot_range, origin.distance_to(second) + reach), 0, 0.0)
	if anim_config != null:
		_pop_left[i] = anim_config.attack_pop_seconds


# Potenziamento a tempo: la statistica della tecnica vale di più per duration
# secondi di gioco. Rilanciata mentre dura, riparte da capo (non si somma a sé
# stessa). Passa da _stat_multiplier, quindi si somma a livelli ed evoluzione.
func _start_boost(monster: int, slot: int, technique: TechniqueData) -> void:
	var seconds: float = technique.duration
	_add_boost(monster, slot, technique.boost_stat, technique.boost_multiplier, seconds, 1.0, monster)


# Un potenziamento a tempo del mostro monster (vedi _boosts): la statistica
# stat vale multiplier volte tanto per seconds secondi di gioco, e le sue
# ricariche scorrono recharge volte più in fretta. Lo stesso potenziamento
# (stesso mostro, stessa tecnica o passiva, stessa statistica, stesso autore)
# dato di nuovo mentre dura riparte da capo: non si somma a sé stesso.
# Con stack_limit > 0 invece si somma (Divorare): ogni volta è un
# potenziamento in più, fino a stack_limit insieme; oltre, riparte da capo
# quello che finisce prima.
func _add_boost(monster: int, slot: int, stat: MonsterData.Stat, multiplier: float, seconds: float, recharge: float, giver: int, stack_limit: int = 0) -> void:
	if _is_out(monster):
		return
	var mate: int = _inborn.shares_with(monster, giver) if slot >= 0 and not _sharing else -1
	if mate >= 0:
		# Compagnone: lo stesso anche al mostro più vicino, una volta sola.
		_sharing = true
		_add_boost(mate, slot, stat, multiplier, seconds, recharge, giver, stack_limit)
		_sharing = false
	var renewed: bool = false
	var same: Array = _boosts.filter(func(boost: Array) -> bool: return boost[0] == monster and boost[1] == slot and boost[2] == stat and boost[6] == giver)
	if stack_limit > 0 and same.size() < stack_limit:
		same = []
	elif stack_limit > 0:
		same.sort_custom(func(x: Array, y: Array) -> bool: return x[4] < y[4])
		same = [same[0]]
	for boost: Array in same:
		boost[3] = multiplier
		boost[4] = seconds
		boost[5] = recharge
		renewed = true
	if not renewed:
		_boosts.append([monster, slot, stat, multiplier, seconds, recharge, giver])
		if stat == MonsterData.Stat.ATTACK_SPEED:
			# L'attesa per il prossimo attacco base si accorcia subito.
			_attack_timer[monster] /= maxf(multiplier, 0.01)
	_refresh_monster(monster)
	boost_changed.emit(monster, stat, _boost_multiplier(monster, stat))


# I potenziamenti scorrono col tempo di gioco; finiti, il mostro torna com'era.
func _update_boosts(sim_delta: float) -> void:
	var k: int = 0
	while k < _boosts.size():
		var boost: Array = _boosts[k]
		boost[4] -= sim_delta
		if boost[4] > 0.0:
			k += 1
			continue
		_boosts.remove_at(k)
		_refresh_monster(boost[0])
		boost_changed.emit(boost[0], boost[2], _boost_multiplier(boost[0], boost[2]))


# Quante volte più in fretta scorrono adesso le ricariche delle tecniche del
# mostro (Scintilla a tutti; 1 = come sempre). Quick Charge non accelera sé stessa,
# se no si terrebbe accesa da sola.
func _recharge_speed(monster: int, slot: int) -> float:
	var speed: float = 1.0
	for boost: Array in _boosts:
		if boost[0] == monster and boost[1] != slot:
			speed *= boost[5]
	return speed


# Quanto vale in più adesso la statistica stat del mostro per i potenziamenti
# a tempo (1 = nessuno).
func _boost_multiplier(monster: int, stat: MonsterData.Stat) -> float:
	var multiplier: float = 1.0
	for boost: Array in _boosts:
		if boost[0] == monster and boost[2] == stat:
			multiplier *= boost[3]
	return multiplier


# Fa partire la ricarica di una tecnica appena lanciata (scale: quanto più
# lunga del solito; in più conta la sua gemma).
func _start_cooldown(slot: int, scale: float = 1.0) -> void:
	_cooldown_left[slot] = _techniques[slot].cooldown * _gem_recharge(slot) * scale
	technique_cooldowns_changed.emit(_cooldown_left)


# --- Statistiche ------------------------------------------------------------

# Il moltiplicatore corrente della statistica stat del mostro monster (1 = media).
# È l'unico posto dove le statistiche diventano numeri: tutto il resto passa
# di qui. Contano:
# - il valore di partenza sulla scala da 1 a 5;
# - la crescita per livello: ogni livello oltre il primo aggiunge
#   growth_main_per_level alle due statistiche del profilo (growth_main_a/b)
#   e growth_other_per_level alle altre. Le percentuali si SOMMANO livello
#   dopo livello (al livello 11 con +6%: x1,60), non si moltiplicano;
# - le carte statistica del level-up: la loro crescita si SOMMA a quella per
#   livello (livello 5 con +6% e una carta +10%: x1,34);
# - i potenziamenti a tempo delle tecniche (Slancio, Frenesia d'ali);
# - il salto dell'evoluzione: ogni stadio oltre il primo aggiunge
#   evolution_jump, che si SOMMA alla crescita di livelli e carte (livello 5
#   con +6%, stadio 2 con +20%: x1,44).
# Nel sistema nuovo (wide_scale) valore di partenza e crescita sono punti che
# si sommano (vedi _stat_value); potenziamenti e classe restano.
# Quando livello o stadio cambiano, va chiamata _refresh_monster(monster).
func _stat_multiplier(monster: int, stat: MonsterData.Stat) -> float:
	var multiplier: float = 1.0
	if _is_wide():
		multiplier = stats_config.multiplier_at(_stat_value(monster, stat))
	elif stat == MonsterData.Stat.AFFINITY:
		return 1.0  # c'è solo nel sistema nuovo
	else:
		if stats_config != null:
			multiplier = stats_config.start_multiplier(monsters[monster], stat)
		multiplier *= 1.0 + _stat_growth(monster, stat)
	if not _boosts.is_empty():
		multiplier *= _boost_multiplier(monster, stat)
	if stat == MonsterData.Stat.POWER:
		multiplier *= _class_damage * _bold
	return multiplier


# La crescita della statistica stat del mostro monster, senza il valore di
# partenza: livelli, salto dell'evoluzione e carte, che si SOMMANO (vedi
# _stat_multiplier). La usano anche vita e difese (_emit_vitals).
func _stat_growth(monster: int, stat: MonsterData.Stat) -> float:
	var growth_sum: float = 0.0
	if stats_config != null:
		var data: MonsterData = monsters[monster]
		if _level[monster] > 1:
			var main: bool = stat == data.growth_main_a or stat == data.growth_main_b
			var growth: float = stats_config.growth_main_per_level if main else stats_config.growth_other_per_level
			growth_sum += growth * (_level[monster] - 1)
		growth_sum += stats_config.evolution_jump * _stage[monster]
	growth_sum += _card_growth[monster * MonsterData.STAT_NAMES.size() + stat]
	return growth_sum


# Vita dei mostri: vita massima e difese del mostro monster, con la sua
# crescita (passo V3). I numeri li fa MonsterStatsConfig.
func _emit_vitals(monster: int) -> void:
	if stats_config == null or monster < 0 or monster >= monsters.size():
		return
	var data: MonsterData = monsters[monster]
	var max_life: float = stats_config.max_life(data.life, _stat_growth(monster, MonsterData.Stat.LIFE))
	var defense_cut: float = stats_config.defense_share(data.defense, _stat_growth(monster, MonsterData.Stat.DEFENSE))
	var magic_cut: float = stats_config.defense_share(data.magic_defense, _stat_growth(monster, MonsterData.Stat.MAGIC_DEFENSE))
	if stats_config.wide_scale:
		max_life = stats_config.wide_life(stats_config.multiplier_at(_stat_value(monster, MonsterData.Stat.LIFE)))
		defense_cut = stats_config.wide_defense_share(stats_config.multiplier_at(_stat_value(monster, MonsterData.Stat.DEFENSE)))
		magic_cut = stats_config.wide_defense_share(stats_config.multiplier_at(_stat_value(monster, MonsterData.Stat.MAGIC_DEFENSE)))
	monster_vitals_changed.emit(monster, max_life, defense_cut, magic_cut, data.elements(_stage[monster]))


# Ricalcola tutto quello che dipende dalle statistiche di un mostro: le sue
# tecniche in campo e il danno base che riceve l'All-Out. Attacchi base e
# movimento leggono il moltiplicatore ogni volta: non serve ricalcolarli.
func _refresh_monster(monster: int) -> void:
	for slot: int in _techniques.size():
		if _technique_owner[slot] == monster:
			_refresh_technique(slot)
	_emit_base_damages()
	_emit_vitals(monster)
	_emit_values(monster)


## Da collegare al segnale things_counted del combattimento: Thorn Volley ha
## una spina in più per ogni cosa della squadra sul campo.
func on_things_counted(count: int) -> void:
	_things = count
	for live: TechniqueData in _techniques:
		if live != null:
			live.extra_hits = live.extra_for(count)


# La tecnica in campo = la base (file + carte) per le statistiche del suo
# mostro. Potenza: danno e danno nel tempo. Ricarica: la ricarica si divide
# (più alta = torna prima). Portata: gittata. Area: raggio, larghezza e
# apertura (e il raggio delle trappole). Portata: anche quanto lontano salta
# il lampo a catena. Velocità di movimento: la velocità degli scatti.
# Le altre voci (durata, spinta, cura, potenziamenti...) restano quelle della base.
func _refresh_technique(slot: int) -> void:
	var monster: int = _technique_owner[slot]
	var base: TechniqueData = _technique_bases[slot]
	var live: TechniqueData = _techniques[slot]
	# Le mosse del corpo hanno l'elemento della parte del corpo del mostro,
	# allo stadio in cui è (una parte può cambiare elemento evolvendo).
	var element: TypeData = _technique_sources[slot].element_in(monsters[monster], _stage[monster])
	base.type = element
	live.type = element
	live.effect = base.effect_from(monsters[monster].zone)
	live.ally_target = _inborn.ally_of(monster, base)
	var power: float = _stat_multiplier(monster, MonsterData.Stat.POWER)
	var area: float = _stat_multiplier(monster, MonsterData.Stat.AREA)
	live.damage = base.damage * power
	live.damage_per_second = base.damage_per_second * power
	live.lodge_damage = base.lodge_damage * power
	live.thorn_damage = base.thorn_damage * power
	live.payback_radius = base.payback_radius * area
	live.answer_radius = base.answer_radius * area
	live.takes_radius = base.takes_radius * area
	live.bait_radius = base.bait_radius * area
	live.quickens = base.quickens * _stat_multiplier(monster, MonsterData.Stat.COOLDOWN)
	live.extra_hits = live.extra_for(_things)
	# La bruciatura (lo stato del Fuoco) segue la Potenza: quella della mossa o,
	# se non ne ha, quella del suo elemento (TechniqueData.fill_states).
	var burn_dps: float = base.burn_damage_per_second
	if burn_dps <= 0.0 and element != null and element.element_state == TypeData.ElementState.BURN:
		burn_dps = element.state_amount
	# Nel sistema nuovo invece segue l'Affinità, che ce la mette fill_states.
	live.burn_damage_per_second = burn_dps if _is_wide() else burn_dps * power
	live.cooldown = base.cooldown / _stat_multiplier(monster, MonsterData.Stat.COOLDOWN)
	live.attack_range = base.attack_range * _stat_multiplier(monster, MonsterData.Stat.REACH) * _wakes.reach_of(monster)
	live.pounce_range = base.pounce_range * _stat_multiplier(monster, MonsterData.Stat.REACH)
	live.radius = base.radius * area
	live.width = base.width * area
	if base.seeks_shoal:
		live.radius *= _shoal.grown(monster)
	if base.quills_small > 0:
		# Allo stadio 1 gli aculei sono ancora morbidi.
		live.plants_quills = base.quills_small if _stage[monster] == 0 else base.plants_quills
	live.hit_radius = base.hit_radius * area
	live.angle_degrees = _scaled_angle(base.angle_degrees, area)
	live.dash_speed = base.dash_speed * _stat_multiplier(monster, MonsterData.Stat.MOVE_SPEED)
	live.chain_range = base.chain_range * _stat_multiplier(monster, MonsterData.Stat.REACH)
	live.kill_terror_radius = base.kill_terror_radius * area
	live.burst_radius = base.burst_radius * area
	# I rovi del Frond Fan: più larghi con l'Area, pungono di più con la Potenza.
	live.bramble_width = base.bramble_width * area
	live.bramble_damage_per_second = base.bramble_damage_per_second * power
	live.trap_spread = base.trap_spread * area
	# Passo M21: il Finale delle protezioni arriva più lontano con l'Area.
	live.finale_state_radius = base.finale_state_radius * area
	# Passo M24: lo scoppio del Finale del risucchio, più grande con l'Area.
	live.pull_burst_radius = base.pull_burst_radius * area
	# Più forte con lo stadio (Transfix e Maelstrom della medusa): sempre
	# dalla base, così tornando polipo tornano come allo stadio 1.
	if not base.stage_strength.is_empty():
		var strength: float = base.stage_factor(_stage[monster])
		live.radius *= strength
		live.width *= strength
		live.angle_degrees = _scaled_angle(base.angle_degrees, area * strength)
		if base.shape == TechniqueData.Shape.CONE:
			live.attack_range *= strength
		live.duration = base.duration * strength
		live.stun_seconds = base.stun_seconds * strength
		live.pull_speed = base.pull_speed * strength
	if _is_wide():
		_apply_affinity(base, live, _stat_multiplier(monster, MonsterData.Stat.AFFINITY), _stage[monster])
	live.max_active = base.max_active
	live.keeps_character = _inborn.with(monster, PassiveData.Effect.SOLO) != null


# L'Affinità sulla tecnica in campo: gli stati li fa più forti fill_states; qui
# cure, scudi, potenziamenti, blocchi e spinte. Quello che ferma o sposta, e
# quello che dura, cresce fino a un massimo (MonsterStatsConfig.time_factor).
func _apply_affinity(base: TechniqueData, live: TechniqueData, affinity: float, stage: int) -> void:
	var steady: float = stats_config.time_factor(affinity)
	live.affinity = affinity
	live.affinity_time = steady
	live.heal_fraction = base.heal_fraction * affinity
	live.shield_share = base.shield_share * affinity
	live.fallen_heal = base.fallen_heal * affinity
	live.fallen_heal_max = base.fallen_heal_max * affinity
	# Quanti mucchi di schegge cadono non cambia: cambia quanto pungono.
	var counts: bool = base.reap_gift == TechniqueData.ReapGift.SPLINTERS or base.reap_gift == TechniqueData.ReapGift.SPLINTERS_FLY
	live.reap_each = base.reap_each * (1.0 if counts else affinity)
	live.reap_max = base.reap_max * (1.0 if counts else affinity)
	live.shed_damage = base.shed_damage * affinity
	live.takes_charge = base.takes_charge * affinity
	live.takes_max = base.takes_max * affinity
	live.bait_seconds = base.bait_seconds * steady
	live.kill_heal = base.kill_heal * affinity
	live.barrier_life = base.barrier_life * affinity
	live.boost_multiplier = _stronger_boost(base.boost_multiplier, affinity)
	live.second_boost_multiplier = _stronger_boost(base.second_boost_multiplier, affinity)
	live.recharge_speed = _stronger_boost(base.recharge_speed, affinity)
	live.overclock_share = base.overclock_share if is_equal_approx(affinity, 1.0) else MonsterStatsConfig.stronger_share(base.overclock_share, affinity)
	# Una protezione che para tutto non può parare di più: dura di più.
	live.guard_share = MonsterStatsConfig.stronger_share(base.guard_share, affinity)
	if base.effect == TechniqueData.Effect.SHIELD and base.guard_share >= 1.0:
		live.duration = base.duration * steady
	if base.lasts_with_affinity():
		live.duration = base.duration * steady
	# Più forti con lo stadio, come in _refresh_technique.
	var strength: float = base.stage_factor(stage)
	live.stun_seconds = base.stun_seconds * steady * strength
	live.terror_seconds = base.terror_seconds * steady
	live.kill_terror_seconds = base.kill_terror_seconds * steady
	live.knockback_distance = base.knockback_distance * steady
	live.pull_speed = base.pull_speed * steady * strength


# Un potenziamento con l'Affinità: cresce la parte in più (o in meno).
func _stronger_boost(multiplier: float, affinity: float) -> float:
	return maxf(1.0 + (multiplier - 1.0) * affinity, 0.1)


# Aggiunge una tecnica del mostro i in fondo all'elenco, pronta (signature:
# è una firma, che non si toglie). Vedi _copies_of.
func _add_technique(i: int, technique: TechniqueData, signature: bool = false) -> void:
	var copies: Array[TechniqueData] = _copies_of(technique)
	_technique_bases.append(copies[0])
	_techniques.append(copies[1])
	_technique_sources.append(technique)
	_technique_owner.append(i)
	_technique_signature.append(1 if signature else 0)
	_technique_upgrades.append({})
	_technique_gems.append(null)
	_cooldown_left.append(0.0)
	_refresh_technique(_techniques.size() - 1)


# Due copie della tecnica per questa run, [base, in campo]: le carte di
# level-up cambiano la base senza toccare il file della tecnica; quella in
# campo ha anche le statistiche (e, per le mosse del corpo, l'elemento della
# parte del corpo del mostro). Tutte e due sanno da che file vengono (origin).
func _copies_of(technique: TechniqueData) -> Array[TechniqueData]:
	var base: TechniqueData = technique.duplicate() as TechniqueData
	base.origin = technique
	var live: TechniqueData = technique.duplicate() as TechniqueData
	live.origin = technique
	var copies: Array[TechniqueData] = [base, live]
	return copies


# Il mostro di ogni tecnica, nello stesso ordine dell'elenco.
func _technique_owners() -> Array[MonsterData]:
	var owners: Array[MonsterData] = []
	for slot: int in _techniques.size():
		owners.append(monsters[_technique_owner[slot]])
	return owners


# Il danno dell'attacco base del mostro i, con la Potenza.
func _base_damage(i: int) -> float:
	return monsters[i].base_damage * _stat_multiplier(i, MonsterData.Stat.POWER) * _scraps.weight(i)


# La velocità con cui il mostro i si sposta nella sua zona (col battito del
# colibrì, che non cambia gli scatti delle tecniche).
func _move_speed(i: int) -> float:
	return monsters[i].move_speed * _stat_multiplier(i, MonsterData.Stat.MOVE_SPEED) * _heartbeat_speed(i, MonsterData.Stat.MOVE_SPEED) * _scraps.pace(i) * _fear.pace(i)


# L'apertura di un cono allargata dall'Area: al massimo un giro intero.
func _scaled_angle(degrees: float, area: float) -> float:
	return minf(degrees * area, 360.0)


func _emit_names() -> void:
	var names: PackedStringArray = PackedStringArray()
	for i: int in monsters.size():
		names.append(monsters[i].name_at(_stage[i]))
	monster_names_changed.emit(names)
	monster_stages_changed.emit(_stage)
	var sprites: Array[Texture2D] = []
	for i: int in monsters.size():
		sprites.append(_sprite(i))
	monster_sprites_changed.emit(sprites)


func _emit_floats() -> void:
	var floats: PackedByteArray = PackedByteArray()
	for i: int in monsters.size():
		floats.append(1 if _floats(i) else 0)
	monster_floats_changed.emit(floats)


func _emit_base_damages() -> void:
	var damages: PackedFloat32Array = PackedFloat32Array()
	var powers: PackedFloat32Array = PackedFloat32Array()
	for i: int in monsters.size():
		damages.append(_base_damage(i))
		# Il duello col boss la legge da qui: _bold è della partita e basta.
		powers.append(_stat_multiplier(i, MonsterData.Stat.POWER) / _bold)
	base_damages_changed.emit(damages)
	power_multipliers_changed.emit(powers)


# --- Aiuti -----------------------------------------------------------------

# La scritta "Liv. N!" di un mostro: nascosta finché non sale di livello.
# Guarda la camera fissa con la sua inclinazione, come i numeri del danno.
func _build_level_label() -> Label3D:
	var label: Label3D = Label3D.new()
	label.font = Enamel.CONFIG.font
	label.font_size = LEVEL_LABEL_FONT_SIZE
	label.pixel_size = LEVEL_LABEL_PIXEL_SIZE
	label.outline_size = LEVEL_LABEL_OUTLINE
	label.modulate = Enamel.GOLD
	label.outline_modulate = Enamel.CONFIG.shadow
	label.shaded = false
	label.no_depth_test = true
	label.render_priority = 10
	label.outline_render_priority = 9
	label.rotation_degrees = Vector3(-_current_tilt(), _camera_turn, 0.0)
	label.visible = false
	add_child(label)
	return label


# La scritta sale sopra lo sprite, piena fin quasi alla fine, e svanisce, a tempo reale: si legge anche in Focus.
func _update_level_labels(delta: float) -> void:
	for i: int in _level_labels.size():
		var label: Label3D = _level_labels[i]
		if _is_out(i):
			_level_label_left[i] = 0.0
		# Durante la scena dell'evoluzione e quella delle carte le scritte aspettano.
		if _level_label_left[i] <= 0.0 or _actor >= 0 or _cards_staged:
			label.visible = false
			continue
		_level_label_left[i] -= delta
		var done: float = 1.0 - maxf(_level_label_left[i], 0.0) / LEVEL_LABEL_SECONDS
		var world: Vector2 = _world_positions[i]
		label.position = TerrainData.ground(terrain, world, _sprite_size(i) + LEVEL_LABEL_RISE * done)
		label.modulate.a = clampf((1.0 - done) * 9.0, 0.0, 1.0)
		label.outline_modulate.a = label.modulate.a
		label.visible = true


func _place_all() -> void:
	for i: int in monsters.size():
		_start_behavior(i, true)
		if _has_obstacles():
			_world_positions[i] = _free_place(_tamer_pos + _offsets[i], _floats(i))
	_tamer_before = _tamer_pos


# Prepara il movimento del mostro i. place = true: lo mette anche al suo posto
# di partenza (inizio run); false: parte da dove è (cambio di stadio).
func _start_behavior(i: int, place: bool) -> void:
	var data: MonsterData = monsters[i]
	match _behavior(i):
		MonsterData.Behavior.GUARD:
			if place:
				_offsets[i] = Vector2(0.0, -data.guard_distance)
		MonsterData.Behavior.ZIGZAG:
			_heading_right[i] = 1
			if place:
				_offsets[i] = _random_field_edge_point(false, data.radius)
			_waypoints[i] = _random_field_edge_point(true, data.radius)
		MonsterData.Behavior.PATROL_EDGE, MonsterData.Behavior.UNDERGROUND_EDGE, MonsterData.Behavior.PLANT, MonsterData.Behavior.CANNON:
			# PLANT: timer a zero, al primo frame sceglie subito dove piantarsi.
			_check_timer[i] = 0.0
			if place:
				_target_side[i] = 0
				_loop_pos[i] = _side_start(0) + _side_length(0) * 0.5
				_offsets[i] = _point_on_loop(_loop_pos[i])
			else:
				# Cambio di stadio: riparte dal punto dell'anello più vicino a dov'è.
				_loop_pos[i] = _nearest_loop_distance(_offsets[i])
			_gauges.moving(i, _behavior(i) == MonsterData.Behavior.CANNON and _gauges.value(i) < 1.0)
		MonsterData.Behavior.ORBIT:
			_orbit_angle[i] = 0.0 if place else _offsets[i].angle()
			if place:
				_offsets[i] = Vector2.from_angle(0.0) * data.orbit_radius
		MonsterData.Behavior.LUNGE:
			_check_timer[i] = 0.0
			if place:
				_offsets[i] = _clamp_to_field(Vector2(0.0, -(_around_radius + data.radius + 1.0)), data.radius)
			_waypoints[i] = _offsets[i]
		MonsterData.Behavior.SPIRAL:
			var inner: float = _around_radius + data.radius
			_spiral_outward[i] = 1
			if place:
				_orbit_angle[i] = -PI * 0.5
				_spiral_t[i] = 0.0
				_offsets[i] = Vector2.from_angle(_orbit_angle[i]) * inner
			else:
				_orbit_angle[i] = _offsets[i].angle()
				var outer: float = _spiral_outer(Vector2.from_angle(_orbit_angle[i]), data.radius, inner)
				_spiral_t[i] = clampf(inverse_lerp(inner, outer, _offsets[i].length()), 0.0, 1.0) if outer > inner else 0.0
		MonsterData.Behavior.WALK_TO_HORDE, MonsterData.Behavior.LURE_LIGHT, MonsterData.Behavior.FOLLOW_FIRE, MonsterData.Behavior.SPRINT:
			# LURE_LIGHT: la prima luce dopo lure_interval secondi di cammino.
			_check_timer[i] = data.lure_interval
			if place:
				_offsets[i] = _clamp_to_field(Vector2(0.0, _around_radius + data.radius + 1.0), data.radius)
		MonsterData.Behavior.HOP_BESIDE, MonsterData.Behavior.SIT_BESIDE:
			_hop_left[i] = 0.0
			_check_timer[i] = 0.0
			_cancel_sit_leap(i)
			if place:
				_offsets[i] = Vector2(-data.guard_distance, 0.0)
				# Si muove nel mondo, non insieme al domatore: parte già da qui.
				_world_positions[i] = _free_place(_tamer_pos + _offsets[i], _floats(i))


# Un punto a un'altezza a caso sul lato sinistro o destro del Campo,
# rientrato quanto basta perché il mostro resti dentro.
func _random_field_edge_point(right_side: bool, inset: float) -> Vector2:
	if _round_field > 0.0:
		var spot: Vector2 = Vector2.from_angle(randf_range(-ROUND_EDGE_ANGLE, ROUND_EDGE_ANGLE)) * (_round_field - inset)
		return spot if right_side else -spot
	var top: Vector2 = _field[1] if right_side else _field[0]
	var bottom: Vector2 = _field[2] if right_side else _field[3]
	var point: Vector2 = top.lerp(bottom, randf())
	point.x += -inset if right_side else inset
	return point


# Lati: 0 = alto, 1 = destra, 2 = basso, 3 = sinistra. A parità resta dov'è.
func _busiest_side(current: int) -> int:
	var best: int = current
	for k: int in 4:
		if _side_counts[k] > _side_counts[best]:
			best = k
	return best


# La strada lungo l'anello del Perimetro del punto dell'anello più vicino a point.
func _nearest_loop_distance(point: Vector2) -> float:
	var best: float = 0.0
	var best_sq: float = INF
	var n: int = _loop.size()
	for k: int in n:
		var a: Vector2 = _loop[k]
		var b: Vector2 = _loop[(k + 1) % n]
		var on_side: Vector2 = Geometry2D.get_closest_point_to_segment(point, a, b)
		var dist_sq: float = on_side.distance_squared_to(point)
		if dist_sq < best_sq:
			best_sq = dist_sq
			best = _loop_starts[k] + a.distance_to(on_side)
	return best


func _point_on_loop(distance: float) -> Vector2:
	var n: int = _loop.size()
	for k: int in range(n - 1, -1, -1):
		if distance >= _loop_starts[k]:
			var a: Vector2 = _loop[k]
			var b: Vector2 = _loop[(k + 1) % n]
			return a.move_toward(b, distance - _loop_starts[k])
	return _loop[0]


# Fa partire la posa d'attacco di un mostro: si gonfia e scatta verso "aim"
# (un vettore dal mostro al bersaglio); con aim nullo salta sul posto.
func _start_attack_pose(i: int, _data: MonsterData, aim: Vector2) -> void:
	_pop_left[i] = anim_config.attack_pop_seconds
	if _bones_of(i) != null:
		_bones[i].act("hit", bones_config.strike_seconds)
	if aim.length_squared() < 0.0001:
		_lunge_dir[i] = Vector2.ZERO
		return
	_lunge_dir[i] = aim.normalized()
	# Guarda il bersaglio mentre colpisce.
	var side: float = aim.dot(_screen_right)
	if _sprite(i) != null and absf(side) > FACING_MIN_STEP:
		_view_sprites[i].flip_h = (side > 0.0) != _faces_right(i)


# Muove lo sprite di un mostro. Da fermo respira e dondola; in corsa saltella
# piegato in avanti e si schiaccia quando tocca terra; quando attacca si
# gonfia e scatta verso il bersaglio (o salta sul posto); fermo in attesa di
# lanciare una tecnica si accuccia e trema; nel balzo sale ad arco. step =
# strada fatta in questo frame (unità, x = X e y = Z del mondo).
func _animate(i: int, data: MonsterData, step: Vector2, sim_delta: float) -> void:
	if anim_config == null or _sprite(i) == null or sim_delta <= 0.0:
		return
	var moved: float = step.length()
	var moving: bool = moved / sim_delta > anim_config.move_min_speed
	_move_blend[i] = move_toward(_move_blend[i], 1.0 if moving else 0.0, sim_delta / anim_config.move_blend_seconds)
	var blend: float = _move_blend[i]
	# Chi fluttua e chi è in volo nel balzo da seduto, o sopra un ostacolo, non saltella.
	if blend <= 0.0 or _floats(i) or _sit_leap[i] == 1 or _obstacle_leap[i] == 1:
		_hop_phase[i] = 0.0
	else:
		var phase: float = _hop_phase[i] + moved / anim_config.hop_length
		if phase >= 1.0 and blend > 0.5 and _underground[i] == 0 and i != _in_steed:
			monster_stepped.emit(_world_positions[i] + step)
		_hop_phase[i] = fposmod(phase, 1.0)
	_breath_time[i] = fposmod(_breath_time[i] + sim_delta / anim_config.breath_seconds, 1.0)
	_pop_left[i] = maxf(_pop_left[i] - sim_delta, 0.0)
	if _bones_of(i) != null:
		_animate_bones(i, data, step, sim_delta)
		return
	var breath: float = sin(TAU * _breath_time[i]) * anim_config.breath_amount * (1.0 - blend)
	var hop: float = sin(PI * _hop_phase[i]) * blend
	# Appena toccato terra (inizio e fine del saltello) si schiaccia un attimo.
	var landing: float = maxf(0.0, 1.0 - minf(_hop_phase[i], 1.0 - _hop_phase[i]) * 8.0) * blend * anim_config.landing_squash
	var pop: float = 0.0
	var strike: float = 0.0
	if _pop_left[i] > 0.0:
		var left_share: float = _pop_left[i] / anim_config.attack_pop_seconds
		pop = sin(PI * left_share) * anim_config.attack_pop_amount
		# Scatto veloce in avanti, ritorno lento.
		var done: float = 1.0 - left_share
		strike = sin(done / STRIKE_PEAK * PI * 0.5) if done < STRIKE_PEAK else cos((done - STRIKE_PEAK) / (1.0 - STRIKE_PEAK) * PI * 0.5)
	# In attesa di lanciare: accucciato, con un tremito.
	var charge: float = 1.0 if _held[i] == 1 and _dashing[i] == 0 else 0.0
	var shake: float = sin(TAU * _breath_time[i] * CHARGE_SHAKES) * anim_config.charge_shake * charge
	var sprite: Sprite3D = _view_sprites[i]
	# I piedi restano a terra: lo sprite si allunga e si stringe attorno ai piedi.
	var tall: float = 1.0 + breath + hop * anim_config.hop_stretch + pop - landing - anim_config.charge_squash * charge
	var wide: float = 1.0 - breath * 0.5 - hop * anim_config.hop_stretch * 0.5 + pop + landing * 0.6 + anim_config.charge_squash * 0.5 * charge
	sprite.scale = Vector3(wide, tall, 1.0)
	var lunge: Vector2 = _lunge_dir[i] * strike * anim_config.lunge_distance
	var jump: float = strike * anim_config.attack_jump_height if _lunge_dir[i] == Vector2.ZERO else 0.0
	# Le misure dello sprite sono in "raggi del mostro": la vista è già ingrandita.
	# Chi fluttua non saltella: sta sospeso e sale e scende piano, anche da fermo.
	var size: float = _sprite_size(i)
	var hover: float = 0.0
	if _floats(i):
		_bob_time[i] = fposmod(_bob_time[i] + sim_delta / anim_config.float_bob_seconds, 1.0)
		hover = (anim_config.float_height + sin(TAU * _bob_time[i]) * anim_config.float_bob) * size
	sprite.position = Vector3(lunge.x + shake * _screen_right.x, hop * anim_config.hop_height * size + jump + hover + _leap_lift[i] + _calm.lift_of(i), lunge.y + shake * _screen_right.y) / data.radius
	# Piegato verso dove corre o colpisce; da fermo dondola appena.
	var step_side: float = step.dot(_screen_right)
	var run_side: float = signf(step_side) if moving and absf(step_side) > FACING_MIN_STEP else 0.0
	var target_lean: float = run_side * anim_config.run_lean * blend
	_lean[i] = move_toward(_lean[i], target_lean, sim_delta / anim_config.move_blend_seconds * anim_config.run_lean)
	var lean: float = _lean[i] + signf(_lunge_dir[i].dot(_screen_right)) * strike * anim_config.attack_lean \
			+ cos(TAU * _breath_time[i]) * anim_config.idle_sway * (1.0 - blend) * (1.0 - charge)
	sprite.rotation = Vector3(deg_to_rad(-_current_tilt()), deg_to_rad(_camera_turn), -atan(lean))
	if shade_config != null:
		if i < _shadows.size() and _shadows[i] != null:
			(_shadows[i].material_override as ShaderMaterial).set_shader_parameter(&"flip", sprite.flip_h)
		if _lit:
			_light_sprite(i)


# Come _animate, per chi ha le ossa: il disegno intero dà solo il posto (scatto verso il
# bersaglio, balzo, sospensione), tutto il resto lo fa il corpo.
func _animate_bones(i: int, data: MonsterData, step: Vector2, sim_delta: float) -> void:
	var strike: float = 0.0
	if _pop_left[i] > 0.0:
		var done: float = 1.0 - _pop_left[i] / anim_config.attack_pop_seconds
		strike = sin(done / STRIKE_PEAK * PI * 0.5) if done < STRIKE_PEAK else cos((done - STRIKE_PEAK) / (1.0 - STRIKE_PEAK) * PI * 0.5)
	var lunge: Vector2 = _lunge_dir[i] * strike * anim_config.lunge_distance
	var hover: float = 0.0
	if _floats(i):
		_bob_time[i] = fposmod(_bob_time[i] + sim_delta / anim_config.float_bob_seconds, 1.0)
		hover = (maxf(anim_config.float_height - bones_config.float_in_clips, 0.0) + sin(TAU * _bob_time[i]) * anim_config.float_bob) * _sprite_size(i)
	# Il balzo di chi si sposta a salti (il polipo).
	var hopping: bool = _hop_left[i] > 0.0 and data.hop_seconds > 0.0 and _behavior(i) == MonsterData.Behavior.HOP_BESIDE
	if hopping:
		hover = sin(PI * clampf(1.0 - _hop_left[i] / data.hop_seconds, 0.0, 1.0)) * bones_config.hop_lift * _sprite_size(i)
	var sprite: Sprite3D = _view_sprites[i]
	sprite.scale = Vector3.ONE
	sprite.position = Vector3(lunge.x, hover + _leap_lift[i] + _calm.lift_of(i), lunge.y) / data.radius
	sprite.rotation = Vector3(deg_to_rad(-_current_tilt()), deg_to_rad(_camera_turn), 0.0)
	# Mezzo sepolto scende lungo il suo foglio: così entra nella terra proprio dove sta.
	sprite.position -= sprite.basis.y * _bones[i].buried * bones_config.dig_sink * _sprite_size(i) / data.radius
	if shade_config != null and _lit:
		_light_sprite(i)
	var lifted: bool = _leap_lift[i] > 0.0 or _sit_leap[i] == 1 or _obstacle_leap[i] == 1 or hopping
	_bones[i].ridden = i == _ridden
	var deep: float = _bones[i].buried
	var stepped: bool = _bones[i].advance(step.length(), lifted, _held[i] == 1 and _dashing[i] == 0, sim_delta)
	_bones[i].follow(_shadow_look(i))
	if i == _in_steed:
		return
	if stepped and _underground[i] == 0 and not _floats(i) and _bones[i].buried == 0.0 and not _bones[i].is_sliding():
		monster_stepped.emit(_world_positions[i] + step)
	if _underground[i] == 0:
		_leave_ground(i, step, deep)


# Quello che chi ha le ossa lascia a terra passando: le zolle di chi va mezzo sepolto (deep = quanto lo
# era un attimo fa), la bava di chi scivola.
func _leave_ground(i: int, step: Vector2, deep: float) -> void:
	var bones: FieldBones = _bones[i]
	var at: Vector2 = _world_positions[i] + step
	if bones.buried > 0.0 or deep > 0.0:
		var across: Vector2 = _screen_right * bones_config.dig_wide * _sprite_size(i)
		var front: Vector2 = _screen_right.rotated(PI * 0.5) * _sprite_size(i)
		_dug[i] += step.dot(_screen_right)
		_clods.rim(at, across, front, bones.buried, _dug[i], _dirt_color(i))
		_clods_due[i] += step.length() * bones_config.clods_per_unit
		if (deep == 0.0) != (bones.buried == 0.0):
			_clods_due[i] += bones_config.clods_burst
		var count: int = floori(_clods_due[i])
		_clods_due[i] -= count
		_clods.scatter(count, at, across, front, step.normalized() * 0.3 * _sprite_size(i), _dirt_color(i))
		if not _dirt_anchor[i].is_finite() or _dirt_anchor[i].distance_to(at) >= DIRT_STEP:
			_dirt.append([at, DIRT_SECONDS, _dirt_color(i), DIRT_RADIUS])
			_dirt_anchor[i] = at
	elif bones.is_sliding():
		if not _dirt_anchor[i].is_finite() or _dirt_anchor[i].distance_to(at) >= SLIME_STEP:
			# Una striscia dal punto di prima a questo; se si è spostato di colpo ricomincia.
			if _dirt_anchor[i].is_finite() and _dirt_anchor[i].distance_to(at) < SLIME_STEP * 3.0:
				_dirt.append([at, bones_config.slime_seconds, bones_config.slime_color, SLIME_RADIUS * _sprite_size(i), _dirt_anchor[i], _dirt_clock - float(_slime_born.get(i, _dirt_clock))])
			_slime_born[i] = _dirt_clock
			_dirt_anchor[i] = at


# Il balzo del mostro i, che atterra fra seconds.
func _jump_bones(i: int, seconds: float) -> void:
	if _bones_of(i) != null:
		_bones[i].jump(seconds)


# Il gesto con cui il mostro lancia una mossa. Gli scatti durano quanto la strada da fare.
func _launch_with_bones(i: int, technique: TechniqueData, aimed: Vector2) -> void:
	if _bones_of(i) == null:
		return
	var seconds: Vector3 = bones_config.cast_seconds
	if _dashing[i] == 1:
		seconds = bones_config.strike_seconds
		seconds.x = maxf(_hold_position[i].distance_to(_dash_target[i]) / maxf(_dash_speed[i], 0.1), seconds.x)
		aimed = _dash_target[i] - _hold_position[i]
	_bones[i].act(bones_config.role_of(technique), seconds)
	var side: float = aimed.dot(_screen_right)
	if absf(side) > FACING_MIN_STEP:
		_view_sprites[i].flip_h = (side > 0.0) != _faces_right(i)


# Il corpo a ossa del mostro i, o null se si muove il disegno intero.
func _bones_of(i: int) -> FieldBones:
	return _bones[i] if i >= 0 and i < _bones.size() else null


func _shadow_look(i: int) -> ShaderMaterial:
	return _shadows[i].material_override as ShaderMaterial if i < _shadows.size() and _shadows[i] != null else null


# Dà al mostro i il corpo a ossa del suo stadio, o glielo toglie. Il disegno intero e i suoi due
# compagni, ombra e contorno, restano dove sono ma non si disegnano.
func _apply_bones(i: int) -> void:
	while _bones.size() <= i:
		_bones.append(null)
	if _bones[i] != null:
		_bones[i].queue_free()
		_bones[i] = null
	var rig: RigData = null
	if bones_config != null and _bones_shown and monsters[i].bones_on_field and anim_config != null:
		rig = monsters[i].rig_at(_stage[i])
	var layers: int = 1 if rig == null else 0
	_view_sprites[i].layers = layers
	for drawn: Array in [_shadows, _glows]:
		if i < drawn.size() and drawn[i] != null:
			(drawn[i] as MeshInstance3D).layers = layers
	if rig == null:
		return
	var bones: FieldBones = FieldBones.new()
	bones.setup(rig, _view_sprites[i], _faces_right(i), _sprite_size(i), bones_config, _shadow_look(i), i)
	_bones[i] = bones
	if i < _life_shares.size():
		bones.set_life(_life_shares[i])
	_apply_silhouette(bones.body.mesh_view, rig.atlas)
	monsters[i].prepare_rig(_stage[i] + 1)


## Da collegare al segnale bones_toggled di BonesKey (F6, debug): ossa o disegno intero.
func on_bones_toggled() -> void:
	_bones_shown = not _bones_shown
	# Prima di scegliere la squadra non c'è ancora nessuno da cambiare.
	for i: int in mini(monsters.size(), _stage.size()):
		if _sprite(i) != null:
			_apply_bones(i)
	print("Ossa nella partita: %s" % ("accese" if _bones_shown else "spente"))


## Da collegare al segnale life_changed di MonsterHealth: sotto un terzo di vita chi ha le ossa è stanco.
func on_monster_life_changed(monster: int, life: float, max_life: float) -> void:
	if monster < 0:
		return
	while _life_shares.size() <= monster:
		_life_shares.append(1.0)
	_life_shares[monster] = life / max_life if max_life > 0.0 else 1.0
	if _is_set_up and monster < monsters.size():
		_bubbles.life_changed(monster, _life_shares[monster])
	if _bones_of(monster) != null:
		_bones[monster].set_life(_life_shares[monster])


## Da collegare al segnale monster_damaged di MonsterHealth: chi ha le ossa trasale.
func on_monster_damaged(monster: int, _amount: float, _matchup: int) -> void:
	_inborn.struck(monster)
	if _bones_of(monster) != null:
		_bones[monster].hurt()


# Sfera del colore del primo tipo (si vede solo se manca lo sprite), anello del
# secondo tipo e alone bianco a terra, che lo distingue dall'orda. Lo sprite
# lo mette _apply_sprite; chi il secondo tipo lo prende evolvendo ha l'anello da allora.
func _build_view(data: MonsterData) -> Node3D:
	var view: Node3D = monster_scene.instantiate()
	view.name = data.display_name
	view.scale = Vector3.ONE * data.radius
	var ring: MeshInstance3D = view.get_node("Ring") as MeshInstance3D
	if data.secondary_type != null:
		var ring_material: StandardMaterial3D = StandardMaterial3D.new()
		ring_material.albedo_color = data.secondary_type.color
		ring.material_override = ring_material
	else:
		ring.visible = false
	var body: MeshInstance3D = view.get_node("Body") as MeshInstance3D
	var body_material: StandardMaterial3D = StandardMaterial3D.new()
	body_material.albedo_color = data.primary_type.color
	body.material_override = body_material
	if terrain != null:
		# Il cerchio chiaro a terra si piega sul pendio.
		var halo: MeshInstance3D = view.get_node("Halo") as MeshInstance3D
		var decal: ShaderMaterial = ShaderMaterial.new()
		decal.shader = load("res://shaders/ground_decal.gdshader") as Shader
		decal.set_shader_parameter(&"color", (halo.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color)
		TerrainData.teach(terrain, decal)
		halo.material_override = decal
	add_child(view)
	return view


# Mette lo sprite del mostro i (quello del suo stadio, se ha gli stadi). Il
# riquadro guarda la camera fissa con la sua stessa inclinazione e appoggia i
# piedi a terra; l'anello scende a terra attorno ai piedi. Senza sprite resta la sfera.
func _apply_sprite(i: int) -> void:
	var texture: Texture2D = _sprite(i)
	var view: Node3D = _views[i]
	var sprite: Sprite3D = _view_sprites[i]
	var body: MeshInstance3D = view.get_node("Body") as MeshInstance3D
	if _scene_spots.is_empty():
		(view.get_node("Ring") as Node3D).visible = monsters[i].has_two_elements(_stage[i])
	if texture == null:
		sprite.visible = false
		body.visible = true
		_apply_silhouette(body, null)
		return
	sprite.texture = texture
	_apply_silhouette(sprite, texture)
	sprite.offset = Vector2(0.0, texture.get_height() * 0.5)
	sprite.pixel_size = _sprite_size(i) / texture.get_height() / monsters[i].radius
	sprite.rotation_degrees = Vector3(-_current_tilt(), _camera_turn, 0.0)
	sprite.visible = true
	body.visible = false
	_apply_shadow(i, texture)
	_apply_glow(i, texture)
	_apply_ardor_glow(i, texture)
	_apply_heartbeat_halo(i, texture)
	_apply_burrow_glow(i, texture)
	_apply_rescue_glow(i, texture)
	_apply_hunger_glow(i, texture)
	_apply_bones(i)
	(view.get_node("Ring") as MeshInstance3D).position.y = RING_GROUND_HEIGHT


# Dove terreno o rocce coprono un mostro, il suo corpo si vede come sagoma chiara: solo il
# corpo, non ciò che gli è attaccato. Si rifà a ogni disegno nuovo; lo stesso corpo tiene
# la sua sagoma. Senza map_look, su una mappa senza le quote del terreno o spente col tasto, non c'è.
func _apply_silhouette(body: GeometryInstance3D, texture: Texture2D) -> void:
	var silhouette: ShaderMaterial = body.material_overlay as ShaderMaterial
	if silhouette == null and _silhouettes_shown:
		silhouette = FigureSilhouette.make(map_shape, map_look)
	FigureSilhouette.dress(body, silhouette if _silhouettes_shown else null, texture)


## Da collegare al segnale silhouettes_toggled di SilhouetteKey (partita nel canyon): toglie o
## rimette le sagome a tutti, anche a chi è in riserva.
func on_silhouettes_toggled(shown: bool) -> void:
	_silhouettes_shown = shown
	for i: int in _views.size():
		var texture: Texture2D = _sprite(i)
		if texture != null:
			_apply_silhouette(_view_sprites[i], texture)
			if _bones_of(i) != null:
				_apply_silhouette(_bones[i].body.mesh_view, _bones[i].body.data.atlas)
		else:
			_apply_silhouette(_views[i].get_node(^"Body") as MeshInstance3D, null)


# --- Sotto terra (talpa) -------------------------------------------------------

# Decide se il mostro i è sotto terra in questo frame: durante la Trivella sì;
# col movimento UNDERGROUND_EDGE, quando si sposta nella sua zona; fermo, o
# tenuto fermo da una tecnica in coda, no; in salto oltre un ostacolo nemmeno. A gioco
# fermo resta com'è.
func _update_underground(i: int, offset_before: Vector2, world: Vector2, sim_delta: float) -> void:
	if sim_delta <= 0.0:
		return
	if _obstacle_leap[i] == 1:
		# In aria sopra un ostacolo si vede, ma non è una riemersione: non vale niente.
		_set_underground(i, false, world, true)
		return
	var under: bool = false
	if _held[i] == 1:
		under = _dashing[i] == 1 and _burrow_dash[i] == 1
	elif _behavior(i) == MonsterData.Behavior.UNDERGROUND_EDGE:
		under = offset_before.distance_to(_offsets[i]) > BURROW_MIN_STEP
	_set_underground(i, under, world)
	if under and _burrow_dash[i] == 0:
		# Sotto e sopra: spostandosi sotto terra si carica. Durante Undermine no: la spende partendo.
		var rate: float = monsters[i].burrow_charge_per_second
		if _burrow_max(i) > 0.0 and rate > 0.0:
			_set_burrow_charge(i, _burrow_charge[i] + rate * sim_delta)
	if under:
		# La terra smossa: un mucchietto ogni tanto di strada.
		var anchor: Vector2 = _dirt_anchor[i]
		if not anchor.is_finite() or anchor.distance_to(world) >= DIRT_STEP:
			_dirt.append([world, DIRT_SECONDS, _dirt_color(i), DIRT_RADIUS])
			_dirt_anchor[i] = world


# Manda il mostro i sotto terra o lo fa riemergere in world. Sotto terra non si
# vede (solo la terra smossa).
# Con quiet esce e basta: nemmeno un punto per l'obiettivo.
func _set_underground(i: int, under: bool, world: Vector2, quiet: bool = false) -> void:
	if under == (_underground[i] == 1):
		return
	_underground[i] = 1 if under else 0
	_views[i].visible = not under
	_inborn.on_burrow(i, under)
	if under and _bones_of(i) != null:
		# Quando esce sale dalla terra.
		_bones[i].buried = 1.0
	_dirt_anchor[i] = Vector2(INF, INF)
	burrow_changed.emit(i, under, world)
	if under:
		return
	# Esce: l'HUD ha la carica esatta (mentre cresceva la vedeva a passi). Con
	# la carica piena conta per l'obiettivo, una volta per ogni carica piena.
	var maximum: float = _burrow_max(i)
	if maximum > 0.0 and _burrow_charge_shown[i] != _burrow_charge[i]:
		_burrow_charge_shown[i] = _burrow_charge[i]
		burrow_charge_changed.emit(i, _burrow_charge[i], maximum)
	if quiet:
		return
	if maximum > 0.0 and _burrow_charge[i] >= maximum and _burrow_full_counted[i] == 0 and not _run_over:
		_burrow_full_counted[i] = 1
		burrow_full_surfaced.emit(i)


func _dirt_color(i: int) -> Color:
	var element: TypeData = monsters[i].primary_type
	var color: Color = element.color if element != null else Color(0.5, 0.35, 0.2)
	return color.darkened(DIRT_DARKEN)


# La terra smossa: i mucchietti svaniscono col tempo di gioco; sopra ogni
# mostro sotto terra un mucchio più grande. Tutto in una superficie sola.
func _update_dirt(sim_delta: float) -> void:
	_dirt_clock += sim_delta
	_clods.advance(sim_delta, _current_tilt(), _camera_turn)
	_scraps.draw(sim_delta)
	_draw_signs(sim_delta)
	var k: int = 0
	while k < _dirt.size():
		_dirt[k][1] -= sim_delta
		if _dirt[k][1] <= 0.0:
			_dirt.remove_at(k)
		else:
			k += 1
	_dirt_mesh.clear_surfaces()
	var any_under: bool = _underground.has(1)
	if _dirt.is_empty() and not any_under:
		return
	_dirt_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for mound: Array in _dirt:
		if mound.size() > 4:
			var ages: Vector2 = Vector2(bones_config.slime_seconds - mound[1] + mound[5], bones_config.slime_seconds - mound[1])
			_add_slime(mound[4], mound[0], mound[3], 0.0, ages, mound[2])
			_add_slime(mound[4], mound[0], mound[3] * 0.22, mound[3] * 0.3, ages, (mound[2] as Color).lightened(0.55))
			continue
		var left: float = minf(mound[1] / DIRT_SECONDS, 1.0)
		_add_mound(mound[0], mound[3] * (0.6 + 0.4 * left), Color(mound[2], 0.75 * left * (mound[2] as Color).a))
	for i: int in _underground.size():
		if _underground[i] == 1:
			_add_mound(_world_positions[i], _head_mound_radius(i), _head_mound_color(i))
	_dirt_mesh.surface_end()


# Il mucchio di terra sopra il mostro i sotto terra: con la carica (talpa)
# cresce e schiarisce verso il colore della carica.
func _head_mound_radius(i: int) -> float:
	return DIRT_HEAD * (1.0 + monsters[i].burrow_mound_growth * _burrow_share(i))


func _head_mound_color(i: int) -> Color:
	var tint: Color = _dirt_color(i).lerp(monsters[i].burrow_glow_color, _burrow_share(i) * BURROW_MOUND_TINT)
	return Color(tint, 0.95)


func _on_ground(p: Vector2) -> Vector3:
	return TerrainData.ground(terrain, p, GroundShapes.HEIGHT)


# Un pezzo della striscia di bava, larga radius per parte e spostata di aside. ages = da quanto c'è ai due
# capi: nasce a punta sotto la lumaca, si allarga, poi si asciuga.
func _add_slime(from: Vector2, to: Vector2, radius: float, aside: float, ages: Vector2, color: Color) -> void:
	var side: Vector2 = (to - from).normalized().orthogonal()
	if side == Vector2.ZERO:
		return
	if side.dot(_screen_right.orthogonal()) < 0.0:
		side = -side  # il riflesso sta sempre dalla stessa parte
	var ends: Array[Vector2] = [from + side * aside, to + side * aside]
	var wide: PackedFloat32Array = PackedFloat32Array()
	var tones: PackedColorArray = PackedColorArray()
	for age: float in [ages.x, ages.y] as Array[float]:
		var gone: float = clampf(age / bones_config.slime_seconds, 0.0, 1.0)
		wide.append(radius * smoothstep(0.0, 0.25, gone) * (1.0 - 0.6 * gone))
		tones.append(Color(color, color.a * smoothstep(0.0, 0.2, gone) * (1.0 - gone)))
	for corner: Array in [[0, -1.0], [0, 1.0], [1, 1.0], [0, -1.0], [1, 1.0], [1, -1.0]]:
		_dirt_mesh.surface_set_color(tones[corner[0]])
		_dirt_mesh.surface_add_vertex(_on_ground(ends[corner[0]] + side * wide[corner[0]] * corner[1]))


func _add_mound(center: Vector2, radius: float, color: Color) -> void:
	_dirt_mesh.surface_set_color(color)
	for k: int in DIRT_SIDES:
		_dirt_mesh.surface_add_vertex(_on_ground(center))
		_dirt_mesh.surface_add_vertex(_on_ground(center + Vector2.from_angle(TAU * k / DIRT_SIDES) * radius))
		_dirt_mesh.surface_add_vertex(_on_ground(center + Vector2.from_angle(TAU * (k + 1) / DIRT_SIDES) * radius))


# --- Sotto e sopra: la carica sotto terra (talpa) ---------------------------

## Quanto è carica la talpa monster sotto terra (0 se non ce l'ha). Per l'HUD
## delle prove e per chi deve saperlo senza aspettare il segnale.
func burrow_charge_of(monster: int) -> float:
	return _burrow_charge[monster] if monster >= 0 and monster < _burrow_charge.size() else 0.0


# Il massimo della carica del mostro i adesso: 0 se non ce l'ha o non ancora
# (prima dello stadio in cui va sotto terra per spostarsi).
func _burrow_max(i: int) -> float:
	if i < 0 or i >= monsters.size():
		return 0.0
	var data: MonsterData = monsters[i]
	if data.burrow_charge_max <= 0.0 or _behavior(i) != MonsterData.Behavior.UNDERGROUND_EDGE:
		return 0.0
	return data.burrow_charge_max


# Quanto è carica, come quota del massimo (0 se non ce l'ha).
func _burrow_share(i: int) -> float:
	var maximum: float = _burrow_max(i)
	return clampf(_burrow_charge[i] / maximum, 0.0, 1.0) if maximum > 0.0 else 0.0


# Mette la carica del mostro i a value (dentro 0 e il massimo) e lo dice con
# burrow_charge_changed; mentre cresce lo dice a piccoli passi. Sotto il
# massimo la prossima carica piena conterà di nuovo per l'obiettivo.
func _set_burrow_charge(i: int, value: float) -> void:
	var maximum: float = _burrow_max(i)
	if maximum <= 0.0:
		return
	value = clampf(value, 0.0, maximum)
	_burrow_charge[i] = value
	if value < maximum:
		_burrow_full_counted[i] = 0
	var step: float = maximum * BURROW_SIGNAL_STEP
	if absf(value - _burrow_charge_shown[i]) >= step or (value != _burrow_charge_shown[i] and (value <= 0.0 or value >= maximum)):
		_burrow_charge_shown[i] = value
		burrow_charge_changed.emit(i, value, maximum)


# Una tecnica del mostro i parte (slot): le firme che spendono la carica
# (Fault Line, Undermine) dicono al combattimento quanto vale il loro danno
# (technique_empowered) e la riportano a zero. Le altre non la toccano.
func _use_burrow_charge(i: int, slot: int, technique: TechniqueData) -> void:
	if not technique.spends_burrow_charge or _burrow_max(i) <= 0.0:
		return
	technique_empowered.emit(slot, 1.0 + technique.burrow_damage_bonus * _burrow_share(i))
	_set_burrow_charge(i, 0.0)


# Il bagliore della carica: un riquadro attaccato allo sprite del mostro i (ne
# segue inclinazione, giro della camera e salti), appena dietro, centrato sul
# disegno, del colore della carica. Solo per chi ha la carica.
func _apply_burrow_glow(i: int, texture: Texture2D) -> void:
	if i >= _burrow_glows.size():
		return
	var data: MonsterData = monsters[i]
	var glow: MeshInstance3D = _burrow_glows[i]
	if data.burrow_charge_max <= 0.0 or data.burrow_glow_size <= 0.0:
		if glow != null and is_instance_valid(glow):
			glow.visible = false
		return
	var sprite: Sprite3D = _view_sprites[i]
	if glow == null or not is_instance_valid(glow):
		glow = MeshInstance3D.new()
		glow.name = "BurrowGlow"
		glow.mesh = QuadMesh.new()
		var material: StandardMaterial3D = StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		material.albedo_texture = _ardor_glow_texture()
		glow.material_override = material
		glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		glow.visible = false
		sprite.add_child(glow)
		_burrow_glows[i] = glow
	var side: Vector2 = Vector2(texture.get_width(), texture.get_height()) * sprite.pixel_size
	(glow.mesh as QuadMesh).size = Vector2.ONE * side.y * data.burrow_glow_size
	glow.position = Vector3(0.0, side.y * 0.5, BURROW_GLOW_BEHIND)


# Fuori dal terreno, con la carica ancora da spendere, il bagliore cresce e si
# accende con la carica; spento a zero (e sotto terra, dove lo sprite non si vede).
func _update_burrow_glows() -> void:
	for i: int in _burrow_glows.size():
		var glow: MeshInstance3D = _burrow_glows[i]
		if glow == null or not is_instance_valid(glow):
			continue
		var data: MonsterData = monsters[i]
		var share: float = _burrow_share(i)
		glow.visible = share > 0.0 and _underground[i] == 0 and _view_sprites[i].visible
		if not glow.visible:
			continue
		glow.scale = Vector3.ONE * lerpf(BURROW_GLOW_MIN_SCALE, 1.0, share)
		var color: Color = data.burrow_glow_color
		(glow.material_override as StandardMaterial3D).albedo_color = Color(color.r, color.g, color.b, clampf(share * data.burrow_glow_strength, 0.0, 1.0))


# --- Passive -----------------------------------------------------------------

# La passiva del mostro i, se adesso è accesa e fa effect; altrimenti null.
func _passive_with(i: int, effect: PassiveData.Effect) -> PassiveData:
	return _inborn.with(i, effect)


## Da collegare al segnale aim_start_chosen della mira (Imboscata): da dove parte la mossa
## che si sta mirando. INF = da dove sta il mostro.
func on_aim_start_chosen(slot: int, at: Vector2) -> void:
	_inborn.aim_from(slot, at)


## Da collegare al segnale guard_requested della lista del Focus (Angelo custode).
func on_guard_requested(who: int) -> void:
	_inborn.guard(who)


## Da collegare al segnale monster_rescued di MonsterHealth: la medusa ha salvato il
## compagno che proteggeva, e torna polipo.
func on_monster_rescued(_monster: int, guardian: int) -> void:
	_inborn.rescued()
	_revert_to_first_stage(guardian, false)


## Da collegare al segnale downed_struck dell'orda: Rimbalzo.
func on_downed_struck(source: int, technique: TechniqueData) -> void:
	var slot: int = _techniques.find(technique)
	if slot != -1 and _cooldown_left[slot] > 0.0 and _inborn.rebounds(source):
		_cooldown_left[slot] = 0.0
		technique_cooldowns_changed.emit(_cooldown_left)


## Da collegare al segnale attack_swallowed di MonsterHealth (Ne vado ghiotto): la mossa
## a cui manca di più torna pronta.
func on_attack_swallowed(monster: int) -> void:
	var best: int = -1
	for slot: int in _techniques.size():
		if _technique_owner[slot] == monster and _cooldown_left[slot] > 0.0 and (best == -1 or _cooldown_left[slot] > _cooldown_left[best]):
			best = slot
	if best != -1:
		_cooldown_left[best] = 0.0
		technique_cooldowns_changed.emit(_cooldown_left)


static func _has_effect(passive: PassiveData, effect: PassiveData.Effect) -> bool:
	return passive != null and passive.effect == effect


# --- Fame (tasso) -----------------------------------------------------------------

## Quanta fame ha il mostro monster (0 se non ce l'ha). Per l'HUD delle prove
## e per chi deve saperlo senza aspettare il segnale.
func hunger_of(monster: int) -> float:
	return _hunger[monster] if monster >= 0 and monster < _hunger.size() else 0.0


## Se il mostro monster sta inseguendo i nemici non corrotti (molto affamato).
func is_hunting(monster: int) -> bool:
	return monster >= 0 and monster < _hunting.size() and _hunting[monster] == 1


## Da collegare al segnale hunt_targets_changed dell'orda: per ogni mostro
## che insegue (hunters) dove è il nemico non corrotto più vicino a lui
## (infinito = nessuno: allora resta nella sua zona).
func on_hunt_targets_changed(hunters: PackedInt32Array, targets: PackedVector2Array) -> void:
	if not _is_set_up:
		return
	for k: int in mini(hunters.size(), targets.size()):
		var m: int = hunters[k]
		if m >= 0 and m < _hunting.size() and _hunting[m] == 1:
			_hunt_target[m] = targets[k]


# Mette la fame del mostro i a value (dentro 0 e il massimo): lo dice con
# hunger_changed (mentre sale a piccoli passi) e decide se insegue: da
# hunger_hunt_share in su sì, sotto hunger_calm_share torna nella sua zona.
func _set_hunger(i: int, value: float) -> void:
	var data: MonsterData = monsters[i]
	if data.hunger_max <= 0.0:
		return
	value = clampf(value, 0.0, data.hunger_max)
	_hunger[i] = value
	var step: float = data.hunger_max * HUNGER_SIGNAL_STEP
	if absf(value - _hunger_shown[i]) >= step or (value != _hunger_shown[i] and (value <= 0.0 or value >= data.hunger_max)):
		_hunger_shown[i] = value
		hunger_changed.emit(i, value, data.hunger_max)
	var share: float = value / data.hunger_max
	if _hunting[i] == 0 and share >= data.hunger_hunt_share:
		_hunting[i] = 1
		_hunt_target[i] = Vector2(INF, INF)
	elif _hunting[i] == 1 and share < data.hunger_calm_share:
		_hunting[i] = 0
		_hunt_target[i] = Vector2(INF, INF)


# Quanto la fame fa crescere il danno del mostro i adesso (1 = niente).
func _hunger_damage_multiplier(i: int) -> float:
	if i < 0 or i >= _hunger.size():
		return 1.0
	var data: MonsterData = monsters[i]
	if data.hunger_max <= 0.0:
		return 1.0
	return 1.0 + data.hunger_damage_bonus * clampf(_hunger[i] / data.hunger_max, 0.0, 1.0)


# La fame sale col tempo di gioco ; chi
# insegue dice all'orda dove è, perché gli dica dov'è il suo bersaglio.
func _update_hunger(sim_delta: float) -> void:
	var hunters: PackedInt32Array = PackedInt32Array()
	var positions: PackedVector2Array = PackedVector2Array()
	for i: int in monsters.size():
		var data: MonsterData = monsters[i]
		if data.hunger_max <= 0.0 or _is_out(i):
			continue
		if sim_delta > 0.0 and not _run_over and _arriving[i] == 0 and data.hunger_per_second > 0.0:
			_set_hunger(i, _hunger[i] + data.hunger_per_second * sim_delta)
		if _hunting[i] == 1:
			hunters.append(i)
			positions.append(_world_positions[i])
	if not hunters.is_empty() or _hunters_sent:
		_hunters_sent = not hunters.is_empty()
		hunters_changed.emit(hunters, positions)


# Molto affamato: va verso il nemico non corrotto che gli ha indicato l'orda,
# fuori dalla sua zona, più in fretta del solito; si ferma a tiro dei graffi.
func _update_hunt(i: int, data: MonsterData, sim_delta: float) -> void:
	var target: Vector2 = _hunt_target[i] - _tamer_pos
	var away: float = _offsets[i].distance_to(target)
	var stop: float = data.base_attack_range * _stat_multiplier(i, MonsterData.Stat.REACH) * HUNT_STOP_SHARE
	if away <= stop:
		return
	var speed: float = _move_speed(i) * (1.0 + data.hunger_hunt_speed_bonus)
	_offsets[i] = _offsets[i].move_toward(target, minf(speed * sim_delta, away - stop))


# Una tecnica del mostro i parte (slot): la fame la fa più forte (Ravage:
# coi suoi numeri, e la sazia del tutto); Third Eye la fa salire di colpo.
func _use_hunger(i: int, slot: int, technique: TechniqueData) -> void:
	var data: MonsterData = monsters[i]
	if data.hunger_max <= 0.0:
		return
	var share: float = clampf(_hunger[i] / data.hunger_max, 0.0, 1.0)
	if technique.sates_hunger:
		if _hunger[i] >= data.hunger_max:
			hunger_sated_at_max.emit(i)
		technique_empowered.emit(slot, 1.0 + technique.hunger_sate_damage_bonus * share)
		_set_hunger(i, 0.0)
	elif share > 0.0 and data.hunger_damage_bonus > 0.0:
		technique_empowered.emit(slot, 1.0 + data.hunger_damage_bonus * share)
	if technique.hunger_gain > 0.0:
		_set_hunger(i, _hunger[i] + technique.hunger_gain)


# Il bagliore della fame: un riquadro attaccato allo sprite del mostro i (ne
# segue inclinazione, giro della camera, salti e pieghe), appena davanti,
# sugli occhi, del colore dell'elemento. Solo per chi ha la fame e un punto
# degli occhi nello stadio.
func _apply_hunger_glow(i: int, texture: Texture2D) -> void:
	if i >= _hunger_glows.size():
		return
	var data: MonsterData = monsters[i]
	var stage: StageData = _current_stage(i)
	var point: Vector2 = stage.hunger_glow_point if stage != null else Vector2.ZERO
	var glow: MeshInstance3D = _hunger_glows[i]
	if data.hunger_max <= 0.0 or data.hunger_glow_size <= 0.0 or point == Vector2.ZERO:
		if glow != null and is_instance_valid(glow):
			glow.visible = false
		return
	var sprite: Sprite3D = _view_sprites[i]
	if glow == null or not is_instance_valid(glow):
		glow = MeshInstance3D.new()
		glow.name = "HungerGlow"
		glow.mesh = QuadMesh.new()
		var material: StandardMaterial3D = StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		material.render_priority = 1
		material.albedo_texture = _ardor_glow_texture()
		glow.material_override = material
		glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		glow.visible = false
		sprite.add_child(glow)
		_hunger_glows[i] = glow
	var side: Vector2 = Vector2(texture.get_width(), texture.get_height()) * sprite.pixel_size
	(glow.mesh as QuadMesh).size = Vector2.ONE * side.y * data.hunger_glow_size
	glow.set_meta(&"point", Vector3((point.x - 0.5) * side.x, (1.0 - point.y) * side.y, HUNGER_GLOW_FRONT))


# Il bagliore cresce e si accende con la fame; mentre insegue pulsa (col
# tempo reale: si vede anche nel Focus). Segue lo specchiarsi dello sprite.
func _update_hunger_glows(delta: float) -> void:
	var pulses: bool = false
	for i: int in _hunger_glows.size():
		var glow: MeshInstance3D = _hunger_glows[i]
		if glow == null or not is_instance_valid(glow) or not glow.has_meta(&"point"):
			continue
		var data: MonsterData = monsters[i]
		var share: float = clampf(_hunger[i] / data.hunger_max, 0.0, 1.0) if data.hunger_max > 0.0 else 0.0
		glow.visible = share >= HUNGER_GLOW_MIN_SHARE and _view_sprites[i].visible
		if not glow.visible:
			continue
		glow.position = _carried_glow(i, glow, _current_stage(i).hunger_glow_point)
		var pulse: float = 0.0
		if _hunting[i] == 1 and data.hunger_hunt_pulses > 0.0:
			pulses = true
			pulse = HUNGER_GLOW_PULSE * (0.5 + 0.5 * sin(TAU * _hunger_phase * data.hunger_hunt_pulses))
		glow.scale = Vector3.ONE * lerpf(HUNGER_GLOW_MIN_SCALE, 1.0, share) * (1.0 + pulse)
		var color: Color = data.primary_type.color if data.primary_type != null else Color.DEEP_PINK
		(glow.material_override as StandardMaterial3D).albedo_color = Color(color.r, color.g, color.b, clampf(share * data.hunger_glow_strength * (1.0 + pulse), 0.0, 1.0))
	_hunger_phase = fmod(_hunger_phase + delta, 1000.0) if pulses else 0.0


# --- Stadio corrente ----------------------------------------------------------
# I mostri con gli stadi prendono sprite e movimento dallo stadio in cui sono;
# gli altri (i 6 del folklore) dai campi di sempre.

func _current_stage(i: int) -> StageData:
	var stages: Array[StageData] = monsters[i].stages
	return null if stages.is_empty() else stages[_stage[i]]


func _behavior(i: int) -> MonsterData.Behavior:
	var stage: StageData = _current_stage(i)
	return monsters[i].behavior if stage == null else stage.behavior


func _sprite(i: int) -> Texture2D:
	var stage: StageData = _current_stage(i)
	return monsters[i].sprite if stage == null else stage.sprite


func _sprite_size(i: int) -> float:
	var stage: StageData = _current_stage(i)
	return monsters[i].sprite_size if stage == null else stage.sprite_size


func _faces_right(i: int) -> bool:
	var stage: StageData = _current_stage(i)
	return monsters[i].sprite_faces_right if stage == null else stage.sprite_faces_right


# Se sta sospeso da terra (vola o fluttua): niente saltelli né polvere.
func _floats(i: int) -> bool:
	var stage: StageData = _current_stage(i)
	return monsters[i].floats if stage == null else stage.floats


# --- Medusa immortale (medusa) --------------------------------------------------

## Da collegare al segnale rescued del domatore: il colpo che l'avrebbe ucciso
## l'ha fermato il mostro rescuer, che torna polipo (_revert_to_first_stage).
func on_tamer_rescued(rescuer: int) -> void:
	if not _is_set_up or rescuer < 0 or rescuer >= monsters.size():
		return
	_revert_to_first_stage(rescuer)


## Da collegare al segnale monster_saved_itself di MonsterHealth (vita dei
## mostri, V6): la medusa pronta è arrivata a 0 HP e invece di andare a terra
## torna polipo, come quando salva il domatore. Il potere è consumato.
func on_monster_saved_itself(monster: int) -> void:
	if not _is_set_up or monster < 0 or monster >= monsters.size():
		return
	_revert_to_first_stage(monster, false)


## Chi salva il domatore adesso (-1 = nessuno): per le prove.
func rescuing_monster() -> int:
	return _rescuer() if _is_set_up else -1


# Il mostro i torna allo stadio 1 (MOSTRI.md, medusa: "torna polipo"): via le
# firme arrivate dopo lo stadio 1 (Maelstrom: il suo posto resta libero, e le
# carte che aveva se ne vanno con lei), restano le mosse di catalogo (con le
# loro carte) e la passiva; cambiano sprite, movimento e statistiche
# (set_stage), e le firme più forti con lo stadio tornano come allo stadio 1.
# Poi lo dice all'Evoluzione e alle Mosse (tamer_saved), con quanto in fretta
# ricresce: regrowth_factor.
func _revert_to_first_stage(i: int, for_tamer: bool = true) -> void:
	var data: MonsterData = monsters[i]
	if data.stages.is_empty():
		return
	var keep: Array[TechniqueData] = data.signature_moves_at(0)
	var drop: PackedByteArray = PackedByteArray()
	drop.resize(_techniques.size())
	var dropped: bool = false
	for slot: int in _techniques.size():
		var gone: bool = _technique_owner[slot] == i and _technique_signature[slot] == 1 and not keep.has(_technique_sources[slot])
		drop[slot] = 1 if gone else 0
		dropped = dropped or gone
	if dropped:
		_drop_slots(drop)
		# Aveva tolto la firma del primo stadio: una firma resta sempre, quindi torna.
		if signatures_of(i).is_empty() and not keep.is_empty():
			_give_signature(i, keep[0])
	# Le scelte "chi lascia il posto" della prossima firma valgono da capo.
	_signature_drops.erase(i)
	set_stage(i, 0)
	techniques_changed.emit(_techniques, _technique_owners(), _technique_owner)
	_emit_upgrades()
	technique_cooldowns_changed.emit(_cooldown_left)
	_level_labels[i].text = "%s!" % data.name_at(0)
	_level_label_left[i] = LEVEL_LABEL_SECONDS
	if for_tamer:
		tamer_saved.emit(i, 0, data.regrowth_factor)
	else:
		self_saved.emit(i, 0, data.regrowth_factor)


# Chi può salvare il domatore adesso: il primo mostro della squadra arrivato
# allo stadio da cui lo fa (MonsterData.rescue_from_stage), già in campo e in
# piedi (vita dei mostri, V6: a terra non salva nessuno); -1 se nessuno.
func _rescuer() -> int:
	for i: int in monsters.size():
		var from_stage: int = monsters[i].rescue_from_stage
		if from_stage > 0 and _stage[i] + 1 >= from_stage and _arriving[i] == 0 and not _is_down(i) and not _is_out(i):
			return i
	return -1


# Lo dice al domatore (tamer_rescue_changed), solo se è cambiato qualcosa.
func _emit_rescue() -> void:
	if not _is_set_up:
		return
	var rescuer: int = _rescuer()
	_inborn.tell_guard()
	# Angelo custode: se protegge un compagno, il domatore è scoperto.
	if _inborn.guarded_by(rescuer) >= 0:
		rescuer = -1
	var hp_fraction: float = 0.0
	if rescuer >= 0:
		hp_fraction = monsters[rescuer].rescue_hp_fraction
	var state: Array = [rescuer, hp_fraction]
	if state == _rescue_sent:
		return
	_rescue_sent = state
	tamer_rescue_changed.emit(rescuer, hp_fraction)


# Il bagliore di chi può salvare il domatore: un riquadro attaccato allo
# sprite del mostro i (ne segue inclinazione, giro della camera e salti),
# appena dietro, centrato sul disegno. Solo per chi ha la meccanica.
func _apply_rescue_glow(i: int, texture: Texture2D) -> void:
	if i >= _rescue_glows.size():
		return
	var data: MonsterData = monsters[i]
	var glow: MeshInstance3D = _rescue_glows[i]
	if data.rescue_from_stage <= 0 or data.rescue_glow_size <= 0.0:
		if glow != null and is_instance_valid(glow):
			glow.visible = false
		return
	var sprite: Sprite3D = _view_sprites[i]
	if glow == null or not is_instance_valid(glow):
		glow = MeshInstance3D.new()
		glow.name = "RescueGlow"
		glow.mesh = QuadMesh.new()
		var material: StandardMaterial3D = StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		material.albedo_texture = _ardor_glow_texture()
		glow.material_override = material
		glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		glow.visible = false
		sprite.add_child(glow)
		_rescue_glows[i] = glow
	var side: Vector2 = Vector2(texture.get_width(), texture.get_height()) * sprite.pixel_size
	(glow.mesh as QuadMesh).size = Vector2.ONE * side.y * data.rescue_glow_size
	glow.position = Vector3(0.0, side.y * 0.5, RESCUE_GLOW_BEHIND)


# Acceso solo su chi è pronto a salvare il domatore; pulsa piano (tempo reale:
# anche nel Focus).
func _update_rescue_glows(delta: float) -> void:
	_rescue_glow_phase = fmod(_rescue_glow_phase + delta * RESCUE_GLOW_BEATS, 1.0)
	var ready_slot: int = _rescuer()
	for i: int in _rescue_glows.size():
		var glow: MeshInstance3D = _rescue_glows[i]
		if glow == null or not is_instance_valid(glow):
			continue
		glow.visible = i == ready_slot and _view_sprites[i].visible
		if not glow.visible:
			continue
		var data: MonsterData = monsters[i]
		var pulse: float = 1.0 - RESCUE_GLOW_PULSE * 0.5 * (1.0 + cos(TAU * _rescue_glow_phase))
		var color: Color = data.rescue_glow_color
		(glow.material_override as StandardMaterial3D).albedo_color = Color(color.r, color.g, color.b, clampf(data.rescue_glow_strength * pulse, 0.0, 1.0))


# --- Passo M26: Aria e Fulmine -------------------------------------------------

## Da collegare al segnale charged_struck dell'orda: il colpo di lancio della
## tecnica technique del mostro source ha preso dei nemici carichi. Skybolt col
## suo Finale (charged_recharge) si ricarica subito.
func on_charged_struck(count: int, _source: int, technique: TechniqueData) -> void:
	if not _is_set_up or count <= 0 or technique == null or not technique.charged_recharge:
		return
	var slot: int = _techniques.find(technique)
	if slot != -1 and _cooldown_left[slot] > 0.0:
		_cooldown_left[slot] = 0.0
		technique_cooldowns_changed.emit(_cooldown_left)


# Un potenziamento della squadra che non cambia nessuna statistica né le
# ricariche (Overclock): niente potenziamenti a tempo.
static func _neutral_boost(technique: TechniqueData) -> bool:
	return is_equal_approx(technique.boost_multiplier, 1.0) and is_equal_approx(technique.second_boost_multiplier, 1.0) and is_equal_approx(technique.recharge_speed, 1.0)


# Overclock: lanciato, si arma per duration secondi con overclock_count
# cariche; ogni altra tecnica della squadra lanciata intanto (non un altro
# Overclock) usa una carica e parte due volte. Risponde quanto vale la seconda
# volta (0 = questa mossa parte una volta sola).
func _overclock_launch(technique: TechniqueData) -> float:
	if technique.overclock_count > 0:
		_overclock_charges = technique.overclock_count
		_overclock_left = technique.duration
		_overclock_share = technique.overclock_share
		return 0.0
	if _overclock_charges <= 0 or _overclock_left <= 0.0:
		return 0.0
	_overclock_charges -= 1
	if _overclock_charges <= 0:
		_overclock_left = 0.0
	return _overclock_share


# Se la mossa può partire davvero due volte. Quelle che proteggono, potenziano,
# attirano o tengono una cosa sola in campo durano di più, invece.
static func _repeats(technique: TechniqueData) -> bool:
	return not technique.one_per_monster and technique.mirror_share <= 0.0 and not technique.latches and technique.barrier_life <= 0.0 and not technique.effect in [TechniqueData.Effect.SHIELD, \
			TechniqueData.Effect.STAT_BOOST, TechniqueData.Effect.SQUAD_BOOST, TechniqueData.Effect.HEARTBEAT_RUSH, TechniqueData.Effect.DECOY, TechniqueData.Effect.NEEDLE_STORM, TechniqueData.Effect.WARD, TechniqueData.Effect.RALLY, TechniqueData.Effect.CHASE, TechniqueData.Effect.BONES, TechniqueData.Effect.CALL_HOME, TechniqueData.Effect.STORM, TechniqueData.Effect.ROLL, TechniqueData.Effect.SAND_LINE, TechniqueData.Effect.PEARL_TOSS, TechniqueData.Effect.HIGH_FIVE, TechniqueData.Effect.EMBRACE]


# La seconda volta arriva appena la prima è finita: dopo la corsa o il volo. Uno
# scatto torna indietro lungo la stessa linea.
func _plan_second(slot: int, technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2, share: float) -> void:
	var monster: int = _technique_owner[slot]
	var travel: float = 0.0
	if _moves_monster(technique):
		travel = origin.distance_to(_dash_target[monster]) / maxf(technique.dash_speed, 0.1)
	else:
		travel = technique.landing_seconds(origin, a)
	var dashes: bool = technique.effect == TechniqueData.Effect.DASH or technique.effect == TechniqueData.Effect.DASH_AND_BURN
	var wait: float = travel + SECOND_TIME_SECONDS
	_seconds_due.append([wait, slot, technique, b if dashes else a, a if dashes else b, share, monster])
	# La mossa dopo aspetta anche lei, e che si sia vista.
	if not _queue_slots.is_empty():
		_landing_wait = maxf(_landing_wait, wait + travel + SECOND_SEEN_SECONDS)
		landing_awaited.emit(_landing_wait)


# Anch'io: il mostro monster rifà gratis la mossa di un compagno, appena dopo di lui.
func _repeat_later(slot: int, technique: TechniqueData, monster: int, a: Vector2, b: Vector2, full: bool = false) -> void:
	_seconds_due.append([SECOND_TIME_SECONDS, slot, technique, a, b, 1.0, monster, full])
	if not _queue_slots.is_empty():
		_landing_wait = maxf(_landing_wait, SECOND_TIME_SECONDS + technique.landing_seconds(a, a) + SECOND_SEEN_SECONDS)
		landing_awaited.emit(_landing_wait)


func _update_seconds(sim_delta: float) -> void:
	for k: int in range(_seconds_due.size() - 1, -1, -1):
		var due: Array = _seconds_due[k]
		due[0] -= sim_delta
		if due[0] > 0.0:
			continue
		_seconds_due.remove_at(k)
		var slot: int = due[1]
		var monster: int = due[6]
		# Intanto la mossa può essere cambiata, o il mostro caduto o uscito.
		if slot >= _techniques.size() or _techniques[slot] != due[2] or _technique_owner[slot] != monster or _is_out(monster) or _is_down(monster):
			continue
		_launch_second(slot, monster, due[3], due[4], due[5], due.size() > 7 and due[7])


## SCATTER: quanti colpi ha dato l'ultima volta la mossa slot.
var _last_picks: Dictionary[int, int] = {}


# La seconda volta di Overclock: gratis, senza ricarica né altra carica spesa. full = come se la
# riserva fosse piena (Entrata di scena).
func _launch_second(slot: int, monster: int, a: Vector2, b: Vector2, share: float, full: bool = false) -> void:
	var technique: TechniqueData = _techniques[slot]
	if _held[monster] == 0:
		_hold_position[monster] = _world_positions[monster]
	var origin: Vector2 = _hold_position[monster]
	var points: PackedVector2Array = _launch_points(monster, technique, a, b)
	_held[monster] = 1 if _queued_count(monster) > 0 else 0
	_start_moving(monster, technique, origin, points[0], points[1])
	if anim_config != null:
		_start_attack_pose(monster, monsters[monster], Vector2.ZERO if _moves_monster(technique) or technique.shape == TechniqueData.Shape.NO_AIM else points[1] - origin)
	# Cure e scudi non passano dal danno: valgono meno anche loro.
	var heal: float = technique.heal_fraction
	var shield: float = technique.shield_share
	var picks: int = technique.pick_count
	if technique.effect == TechniqueData.Effect.SCATTER:
		technique.pick_count = _gauges.picks_of(monster, technique, _gauges.usual(monster)) if full else _last_picks.get(slot, picks)
		if full:
			technique.heal_fraction = technique.full_heal
	technique.heal_fraction *= share
	technique.shield_share *= share
	technique_repeated.emit(slot, technique, origin, points[0], points[1], share)
	technique.heal_fraction = heal
	technique.shield_share = shield
	technique.pick_count = picks


# --- Passo M34: le reazioni della Corruzione e la regola dei bersagli --------

# Il bersaglio di un attacco base: il nemico più vicino. Un mostro di
# Corruzione (il suo primo elemento ha lo stato corrotto) non torna su un
# nemico già corrotto (segno o stato della Corruzione) se ne ha altri a tiro
# (DESIGN.md, "La Corruzione", Bersagli): lo chiede alla funzione di domanda
# che c'era già, con l'elemento da evitare.
# Per gli attacchi base che tirano proiettili conta anche se una roccia sta in
# mezzo; gli altri (cono, getto, radice, artigli) le rocce non li fermano.
func _base_target(data: MonsterData, origin: Vector2, max_distance: float) -> Vector2:
	# La preda della formica viene prima di tutti, se ci arriva.
	var quarry: Vector2 = _scent.target_for(data, origin, max_distance)
	if quarry.is_finite():
		return quarry
	var element: TypeData = data.primary_type
	var shot_from: Vector2 = origin if data.base_attack_kind in SHOT_KINDS else Vector2.INF
	if element != null and element.element_state == TypeData.ElementState.CORRUPTED:
		return horde.nearest_enemy_position(origin, max_distance, 0.0, element, false, shot_from)
	return horde.nearest_enemy_position(origin, max_distance, 0.0, null, false, shot_from)


## Da collegare al segnale reactions_triggered dell'orda. Ritorno (Corruzione
## + Aria), il prezzo: le tecniche della squadra usate negli ultimi
## rewind_seconds secondi di gioco tornano in ricarica dall'inizio.
func on_reactions_triggered(reaction: ReactionData, _positions: PackedVector2Array, _links: PackedVector2Array, _source: int) -> void:
	if reaction != null:
		_riddles.reacted()
		_inborn.reacted(reaction)
	if reaction == null or not reaction.rewind_recharges or reaction.rewind_seconds <= 0.0:
		return
	var changed: bool = false
	for slot: int in mini(_cooldown_left.size(), _techniques.size()):
		var total: float = _techniques[slot].cooldown * _gem_recharge(slot)
		var left: float = _cooldown_left[slot]
		# Usata in quei secondi: la ricarica è partita da meno di tanto.
		if left > 0.0 and left < total and total - left <= reaction.rewind_seconds:
			_cooldown_left[slot] = total
			changed = true
	if changed:
		technique_cooldowns_changed.emit(_cooldown_left)


## Da collegare al segnale monster_quickened del combattimento (Jump Start): le mosse del
## mostro sono pronte seconds secondi prima.
func on_monster_quickened(monster: int, seconds: float) -> void:
	for slot: int in mini(_cooldown_left.size(), _techniques.size()):
		if _technique_owner[slot] == monster:
			_cooldown_left[slot] = maxf(_cooldown_left[slot] - seconds, 0.0)
	technique_cooldowns_changed.emit(_cooldown_left)


## Da collegare al segnale sparks_wanted del combattimento (Jump Start con la sua
## alterazione): al massimo most scintille dalle batterie dei mostri in campo.
func on_sparks_wanted(most: int) -> void:
	var given: int = 0
	for m: int in monsters.size():
		var taken: int = mini(_battery[m], most - given)
		if taken <= 0 or _is_out(m) or _is_down(m):
			continue
		_battery[m] -= taken
		given += taken
		battery_changed.emit(m, _battery[m], monsters[m].battery_sparks)
		if _battery[m] == 0:
			_battery_emptied(m)
	sparks_given.emit(given)


## Da collegare al segnale interlock_worked di orda e combattimento: un incastro è scattato.
func on_interlock_worked(_state: TypeData.ElementState, _positions: PackedVector2Array) -> void:
	_riddles.locked()


## Da collegare al segnale enemies_knocked_down dell'orda.
func on_enemies_knocked_down(count: int) -> void:
	_riddles.fell(count)


## Da collegare al segnale enemies_fell dell'orda: dove sono andati a terra.
func on_enemies_fell(positions: PackedVector2Array, _heights: PackedFloat32Array, _seconds: float) -> void:
	_inborn.trembled(positions)


## Da collegare al segnale seed_sown dell'orda: un seme della criniera è partito.
func on_seed_sown(source: int) -> void:
	_gauges.gain(source, -1.0)


## Da collegare al segnale flowers_told dell'orda.
func on_flowers_told(points: PackedVector2Array, _lasting: PackedFloat32Array, _seeds: SeedData) -> void:
	_gauges.flowers = points


## Da collegare al segnale burning_told dell'orda: chi brucia.
func on_burning_told(positions: PackedVector2Array, heats: PackedFloat32Array) -> void:
	_gauges.told_fires(positions, heats)


## Da collegare al segnale burns_drunk dell'orda (Heatseeker).
func on_burns_drunk(count: int, source: int, technique: TechniqueData) -> void:
	_gauges.drank(source, count, technique)


## Da collegare al segnale burns_ended dell'orda.
func on_burns_ended(positions: PackedVector2Array, _max_hps: PackedFloat32Array, died: PackedByteArray, _sources: PackedInt32Array, _elites: PackedByteArray) -> void:
	_gauges.burned(positions, died)


## Da collegare al segnale enemies_corrupted dell'orda: corrotti con la riserva alta (coniglio).
func on_enemies_corrupted(count: int, source: int) -> void:
	var gauge: GaugeData = _gauges.of(source)
	if gauge != null and gauge.high_from > 0 and _gauges.value(source) >= gauge.high_from:
		deed_done.emit(&"CORRUPTED_HIGH", count, source)


## Da collegare ai segnali prey_seen e prey_changed dell'orda.
func on_prey_seen(_monster: int, at: Vector2) -> void:
	_hunt.seen(at)


func on_prey_changed(monster: int, count: int) -> void:
	_gauges.carry(monster, count)


## Da collegare al segnale mate_hopped degli attacchi degli élite (Salta su!).
func on_mate_hopped(carrier: int, mate: int, to: Vector2) -> void:
	_hunt.hop(carrier, mate, to)


## Da collegare al segnale armor_shed della vita dei mostri: la zavorra gli ha salvato la pelle.
func on_armor_shed(monster: int) -> void:
	_scraps.shed(monster, SHED_SECONDS)


## Da collegare al segnale monster_struck degli attacchi degli élite: un loro colpo ha preso il mostro
## (Non dimentica, Boccone indigesto, l'obiettivo di Backlash). Chi è stato lo dice on_elite_attack_landed, subito prima.
func on_monster_struck(monster: int, damage: float, attack_type: TypeData, _physical: bool) -> void:
	if not _is_set_up or monster < 0 or monster >= monsters.size() or _is_out(monster) or _is_down(monster):
		return
	deed_done.emit(&"ELITE_HITS", 1, monster)
	_prints.struck(monster, attack_type, _world_positions[monster])
	_fear.struck(monster, _last_striker)
	_light.struck(monster, _last_striker)
	_bubbles.struck(monster, _eyes.place_of(_last_striker) if _last_striker >= 0 else Vector2.INF)
	_wires.struck(monster, _eyes.place_of(_last_striker) if _last_striker >= 0 else Vector2.INF)
	_wakes.vanishes(monster, _world_positions[monster])
	_pieces.wounded(monster)
	if damage > 0.0:
		_pearl.struck(monster)


## L'élite che ha appena colpito (-1 = nessuno).
var _last_striker: int = -1


## Da collegare al segnale crust_cracked di MonsterHealth (Terracotta).
func on_crust_cracked(monster: int) -> void:
	_prints.cracked(monster)


## Da collegare ai segnali dell'orda sui rimbalzi di Hot Air.
func on_balloon_moved(source: int, at: Vector2, lift: float) -> void:
	_fear.moved(source, at, lift)


func on_balloon_ended(source: int, at: Vector2) -> void:
	_fear.ended(source, at)


## Da collegare ai segnali dell'orda su Hot Pursuit (HordeChase).
func on_chase_moved(source: int, at: Vector2) -> void:
	_sprint.moved(source, at)
	_keep_watching()


func on_chase_ended(source: int, at: Vector2) -> void:
	_sprint.ended(source, at)


func on_chase_felled(source: int, at: Vector2) -> void:
	_sprint.felled(source, at)


## Da collegare ai segnali dell'orda sui bozzoli: chi ha addosso fili o bozzolo ([dove, quanto è alto, quanti
## fili (-1 = chiuso), quanto ha rotolato]), le farfalle, e quanti ne ha chiusi il bruco monster.
func on_cocoons_told(marks: Array[Array], wings: Array[HordeCocoons.Wing]) -> void:
	_cocoons.shown(marks)
	if _yarn_view != null or not marks.is_empty() or not wings.is_empty():
		_yarns_shown().cocoons = marks
		_yarn_view.wings = wings


func on_cocoons_counted(monster: int, count: int) -> void:
	_cocoons.told(monster, count)


## Da collegare ai segnali dell'orda sul rivale del grillo.
func on_rival_told(monster: int, at: Vector2, tall: float, uid: int) -> void:
	_streak.told(monster, at, tall, uid)


func on_rival_lost(monster: int) -> void:
	_streak.lost(monster)


func on_rival_fell(monster: int, elite: bool) -> void:
	_streak.fell(monster, elite)


func on_watchers_told(marks: Array[Array]) -> void:
	_bouts.watchers = marks


## Sulle bolle della canocchia: quante, dove, e quali scoppiano.
func on_bubbles_counted(monster: int, count: int) -> void:
	_bubbles.told(monster, count)


func on_bubbles_told(marks: Array[Array], burst: Array[Array]) -> void:
	_bouts.bubbles = marks
	_bouts.burst.append_array(burst)


## Sui sassi del casuario.
func on_stones_told(marks: Array[Array]) -> void:
	_stones.told(marks)
	_bouts.stones = marks


func on_stones_counted(monster: int, count: int, resting: int) -> void:
	_stones.counted(monster, count, resting)


## Da collegare ai segnali dell'orda sul nono gruppo: i figli del cactus, le scie del calamaro volante, chi ha abboccato alla
## rana pescatrice, la rotolata e la limatura del chitone.
func on_kids_counted(monster: int, out: int) -> void:
	_kids.counted(monster, out)


func on_kid_thrown(monster: int, at: Vector2) -> void:
	_kids.thrown(monster, at)


func on_kids_told(kids: Array[HordeKids.Kid]) -> void:
	_kin.kids = kids


func on_wakes_counted(monster: int, count: int) -> void:
	_wakes.counted(monster, count)


func on_wakes_told(wakes: Array[HordeWakes.Wake], whirls: Array[HordeWakes.Whirl], clouds: Array[HordeWakes.Cloud]) -> void:
	_wakes.told(wakes)
	_kin.wakes = wakes
	_kin.whirls = whirls
	_kin.clouds = clouds


func on_hooked_told(spots: Dictionary[int, Vector2]) -> void:
	_wires.hooked_told(spots)


func on_wire_struck(_monster: int, spots: PackedVector2Array) -> void:
	_kin.zapped.append_array(spots)


func on_roll_moved(source: int, at: Vector2) -> void:
	_plates.moved(source, at)
	_keep_watching()


# La mossa è ancora in corso: quella dopo aspetta un altro po'.
func _keep_watching() -> void:
	if _queue_slots.is_empty() or _show_left <= 0.0 or _landing_wait >= 0.1:
		return
	_landing_wait = 0.1
	landing_awaited.emit(_landing_wait)


func on_roll_ended(source: int, at: Vector2) -> void:
	_plates.ended(source, at)


func on_filings_gained(monster: int, count: int) -> void:
	_plates.gained(monster, count)


func on_scrapes_told(marks: Array[Array]) -> void:
	_kin.scraped = marks


## Da collegare ai segnali dell'orda e del combattimento sulla vespa.
func on_stab_aimed(monster: int, at: Vector2) -> void:
	_holes.aimed(monster, at)


func on_holes_counted(monster: int, count: int) -> void:
	_gauges._put(monster, count)


func on_holes_told(marks: Array[Array]) -> void:
	_holes.marks = marks
	_props.holes = marks


func on_retrace_wanted(monster: int, to: Vector2, speed: float) -> void:
	_holes.retrace(monster, to, speed)


## Da collegare ai segnali della vita dei mostri e dell'orda sulla planaria.
func on_piece_lost(monster: int, id: int) -> void:
	_pieces.lost(monster, id)


func on_piece_took_over(monster: int, id: int) -> void:
	_pieces.took_over(monster, id)


func on_piece_life_changed(monster: int, id: int, share: float) -> void:
	_pieces.living(monster, id, share)


func on_picks_struck(points: PackedVector2Array, attack: AttackInfo) -> void:
	if attack.technique != null and attack.technique.births_pieces:
		_pieces.fell(attack.source, points)


func on_ties_told(ropes: Array[Array]) -> void:
	_props.ties = ropes


## Da collegare ai segnali dell'orda sulla fregata.
func on_pouch_told(monster: int, types: Array[TypeData]) -> void:
	_pouch.told(monster, types)


func on_stoop_aimed(monster: int, at: Vector2) -> void:
	_pouch.aimed(monster, at)


func on_ember_fell(monster: int, at: Vector2, element: TypeData) -> void:
	_props.embers.append([monster, at, element])
	if _props.embers.size() > PROPS_MOST:
		_props.embers.pop_front()


func on_blow_robbed(monster: int, at: Vector2) -> void:
	_props.robbed.append([monster, at])
	if _props.robbed.size() > PROPS_MOST:
		_props.robbed.pop_front()


## Da collegare ai segnali dell'orda sul ragno palombaro.
func on_net_thrown(monster: int, at: Vector2) -> void:
	_bell.thrown(monster, at)
	_props.nets.append([monster, at])
	if _props.nets.size() > PROPS_MOST:
		_props.nets.pop_front()


func on_bells_told(marks: Array[Array]) -> void:
	_bell.told(marks)
	_props.bells = marks


func on_bell_burst(monster: int, at: Vector2, radius: float) -> void:
	_props.waves.append([monster, at, radius])
	if _props.waves.size() > PROPS_MOST:
		_props.waves.pop_front()


## Da collegare ai segnali dell'orda e degli élite sul granchio scultore: un piano crolla (per i nemici che ci sbattono, o
## per il colpo di un élite), uno viene su da chi è caduto lì vicino, un élite ha visto la statua, qualcuno passa la riga.
func on_castle_worn(monster: int) -> void:
	_castle.lose(monster)


func on_castle_struck(monster: int) -> void:
	_castle.lose(monster)


func on_castle_fed(monster: int) -> void:
	_castle.grow(monster)


func on_statue_seen(monster: int, at: Vector2) -> void:
	_castle.statue_seen(monster)
	SquadSights.note(sights.gazes, [monster, at])


func on_line_crossed(at: Vector2, pushed: bool) -> void:
	SquadSights.note(sights.trips, [at, pushed])


## Da collegare ai segnali dell'orda sul ratto canguro.
func on_row_started(monster: int, toward: Vector2) -> void:
	_hopper.started(monster, toward)


func on_row_moved(monster: int, at: Vector2, lift: float) -> void:
	_hopper.moved(monster, at, lift)


func on_row_hopped(monster: int, hops: int, at: Vector2, lift: float, mate: int) -> void:
	_hopper.hopped(monster, hops, at, lift, mate)


func on_row_ended(monster: int, at: Vector2, radius: float) -> void:
	_hopper.ended(monster, at, radius)


## Da collegare ai segnali dell'orda sulla perla del serpente.
func on_pearl_caught(monster: int, count: int, at: Vector2, radius: float, seconds: float) -> void:
	_pearl.caught(monster, count, _hangs_each(monster))
	SquadSights.note(sights.pearl_tosses, [at, radius, seconds])


func on_pearl_moved(monster: int, at: Vector2) -> void:
	if at.is_finite():
		sights.pearl_runs[monster] = at
	else:
		sights.pearl_runs.erase(monster)


func on_pearl_closed(_monster: int, ring: PackedVector2Array, seconds: float) -> void:
	SquadSights.note(sights.pearl_rings, [ring, seconds])


# Ogni quanti presi la perla del mostro si carica.
func _hangs_each(monster: int) -> int:
	for slot: int in _techniques.size():
		if _technique_owner[slot] == monster and _techniques[slot].hangs_each > 0:
			return _techniques[slot].hangs_each
	return 0


## Da collegare ai segnali dell'orda sul geco, e a tail_dropped della vita dei mostri.
func on_slap_landed(monster: int, at: Vector2, attack: AttackInfo) -> void:
	_poles.landed(monster, at, attack)


func on_five_ended(monster: int, missing: int) -> void:
	_poles.missed(monster, missing)


func on_poles_clashed(_monster: int, at: Vector2, radius: float, strong: bool) -> void:
	SquadSights.note(glimpses.clashes, [at, radius, strong])


func on_poles_told(rows: Array[Array], pairs: Array[Array], tails: Array[Array]) -> void:
	_poles.told(rows, pairs, tails)


func on_tail_dropped(monster: int) -> void:
	_poles.lost_tail(monster)


## Da collegare ai segnali dell'orda sulla stella canestro, e a gift_landed del combattimento.
func on_mouth_bit(monster: int, mouth: int, at: Vector2, big: bool) -> void:
	_mouths.bit(monster, mouth, at, big)


func on_mouth_bit_elite(monster: int, mouth: int, at: Vector2) -> void:
	_mouths.bit_elite(monster, mouth, at)


func on_mouth_fed(monster: int, mouth: int, at: Vector2, spiced: bool, times: float) -> void:
	_mouths.fed(monster, mouth, at, spiced, times)


func on_mouthful_over(monster: int, fell: bool) -> void:
	_mouths.over(monster, fell)


func on_fourth_mouth_bit(monster: int, at: Vector2, radius: float) -> void:
	_mouths.smiled(monster, at, radius)


func on_mouths_told(rows: Array[Array], nets: Array[Array]) -> void:
	_mouths.told(rows, nets)


func on_gift_landed(monster: int, at: Vector2, who: int, times: float) -> void:
	SquadSights.note(glimpses.gifts, [monster, SquadMouths.HEAL, at, who, times])


## Da collegare al segnale sand_lines_changed del combattimento.
func on_sand_lines_changed(lines: Array[SandLine]) -> void:
	sights.sand_lines = lines


## Le braci cadute e i colpi rubati che si ricordano, finché qualcuno non li disegna.
const PROPS_MOST: int = 12


## Quello che si disegna del decimo gruppo.
class Props:
	## I fori della vespa: [dove, quanto è alto, quanto manca (1 = forato), di chi, quante mosse regge, è menato per il
	## naso, è nella mira, fin dove esce il colpo].
	var holes: Array[Array] = []
	## I pezzi della planaria: per mostro, dove sono, verso dove guardano, quanta vita tengono (SquadPieces.Piece).
	var pieces: Dictionary[int, Array] = {}
	## I nemici legati da Joined at the Hip: [dove sono, quanto manca (1 = appena fatto), di chi].
	var ties: Array[Array] = []
	## La sacca della fregata: per mostro, gli elementi che ha in gola (Array[TypeData], dal più vecchio).
	var pouches: Dictionary[int, Array] = {}
	## Trabocca: le braci appena cadute: [di chi, dove, l'elemento]. Chi le disegna le toglie.
	var embers: Array[Array] = []
	## Daylight Robbery: i colpi appena rubati agli élite: [da chi, dove]. Chi li disegna li toglie.
	var robbed: Array[Array] = []
	## Le campane del ragno: [di chi, dove, quanto è larga, quanti dentro, quanti ne tiene, quanto manca].
	var bells: Array[Array] = []
	## I fili appena lanciati: [di chi, su chi]. Le onde delle campane rotte: [di chi, dove, fin dove]. Chi li disegna li
	## toglie.
	var nets: Array[Array] = []
	var waves: Array[Array] = []


var _props: Props = Props.new()


## Da collegare al segnale sitter_took della vita dei mostri (Baby-sitter).
func on_sitter_took(monster: int) -> void:
	_kids.took(monster, _eyes.place_of(_last_striker) if _last_striker >= 0 else Vector2.INF)


## A che altezza arriva il filo della rana pescatrice sul domatore e su un nemico.
const TAMER_WIRE: float = 0.9
const PREY_WIRE: float = 0.7


## Quello che si disegna del nono gruppo, come lo dice l'orda; fili, conche e figli in spalla li sa la Squadra.
class Kin:
	var kids: Array[HordeKids.Kid] = []
	var wakes: Array[HordeWakes.Wake] = []
	var whirls: Array[HordeWakes.Whirl] = []
	var clouds: Array[HordeWakes.Cloud] = []
	var zapped: PackedVector2Array = PackedVector2Array()
	var scraped: Array[Array] = []

	func is_empty() -> bool:
		return kids.is_empty() and wakes.is_empty() and whirls.is_empty() and clouds.is_empty() and zapped.is_empty() and scraped.is_empty()


var _kin: Kin = Kin.new()
var _kin_view: KinView


# Da che altezza parte un filo, o dove sta seduto un figlio: a metà del disegno di quel mostro, o in cima.
func _view_height(m: int, part: float) -> float:
	return _views[m].position.y + _sprite_size(m) * (part - 0.5)


func _draw_kin(sim_delta: float) -> void:
	var perched: Array[Array] = []
	for from: Dictionary[int, int] in [_kids.sitting, _kids.adopted] as Array[Dictionary]:
		for m: int in from:
			if _stands(m):
				perched.append([_world_positions[m], _view_height(m, 0.85), from[m]])
	var wires: Array[Array] = []
	for one: Array in _wires.shown:
		var far: float = [0.0, TAMER_WIRE, PREY_WIRE][one[4]] if one[4] > 0 else _view_height(one[5], 0.5)
		wires.append([one[1], _view_height(one[0], 0.7), one[2], far, 1.0 - 0.6 * float(one[3]), one[4]])
	if _kin_view == null:
		if perched.is_empty() and wires.is_empty() and _plates.hollows.is_empty() and _kin.is_empty():
			return
		_kin_view = KinView.new()
		_kin_view.terrain = terrain
		add_child(_kin_view)
	_kin_view.kids.assign(_kin.kids.map(func(kid: HordeKids.Kid) -> Array: return [kid.at, kid.lift, kid.turned, kid.state]))
	_kin_view.perched = perched
	_kin_view.wakes.assign(_kin.wakes.map(func(wake: HordeWakes.Wake) -> Array: return [wake.a, wake.a.move_toward(wake.b, wake.tip), wake.width, wake.left / wake.total, wake.dark]))
	_kin_view.whirls.assign(_kin.whirls.filter(func(whirl: HordeWakes.Whirl) -> bool: return whirl.wait <= 0.0).map(func(whirl: HordeWakes.Whirl) -> Array: return [whirl.at, whirl.radius, whirl.left / whirl.total, whirl.big]))
	_kin_view.clouds.assign(_kin.clouds.map(func(cloud: HordeWakes.Cloud) -> Array: return [cloud.at, cloud.radius, cloud.left / cloud.total]))
	_kin_view.wires = wires
	_kin_view.nudes.assign(_kin.scraped.map(func(mark: Array) -> Array: return mark.slice(0, 3)))
	_kin_view.hollows.assign(_plates.hollows.map(func(hollow: SquadPlates.Hollow) -> Array: return [hollow.at, 1.0, hollow.at.angle()]))
	for at: Vector2 in _kin.zapped:
		_kin_view.zap(at)
	_kin.zapped = PackedVector2Array()
	for mark: Array in _kin.scraped:
		if mark[3]:
			_kin_view.scrape(mark[0], _tamer_pos.direction_to(mark[0]))
			mark[3] = false
	_kin_view.advance(sim_delta, not _scene_spots.is_empty(), _current_tilt(), _camera_turn)


var _bell_view: BellView


# Quello che si vede di vespa, planaria, fregata e ragno palombaro; le cose di un attimo si tolgono appena date.
func _draw_bells(sim_delta: float) -> void:
	var pieces: Array[Array] = []
	for m: int in _props.pieces:
		var stage: StageData = _current_stage(m)
		var gauge: GaugeData = _gauges.of(m)
		if stage == null or gauge == null:
			continue
		var rig: RigData = monsters[m].rig_at(_stage[m]) if bones_config != null and _bones_shown and monsters[m].bones_on_field else null
		for piece: SquadPieces.Piece in _props.pieces[m]:
			pieces.append([piece.id, piece.at, piece.way, piece.life, piece.left / maxf(gauge.hold_seconds, 0.01), piece.left, piece.wait, stage.sprite, rig, _sprite_size(m), _faces_right(m)])
	var throats: Dictionary[int, Array] = {}
	for m: int in _props.pouches:
		if not _stands(m):
			continue
		var point: Vector2 = _current_stage(m).ardor_glow_point if _current_stage(m) != null else Vector2(0.5, 0.5)
		var side: float = -1.0 if _view_sprites[m].flip_h else 1.0
		var place: Vector3 = _bones[m].place_of(point) if _bones_of(m) != null else Vector3((point.x - 0.5) * side, 0.5 - point.y, 0.0) * _sprite_size(m) / monsters[m].radius
		var colors: PackedColorArray = PackedColorArray()
		for element: TypeData in _props.pouches[m]:
			colors.append(element.color)
		throats[m] = [_view_sprites[m].global_transform * place, _sprite_size(m), colors]
	if _bell_view == null:
		if pieces.is_empty() and throats.is_empty() and _props.holes.is_empty() and _props.ties.is_empty() and _props.bells.is_empty() and _props.robbed.is_empty() and _props.nets.is_empty() and _props.waves.is_empty():
			return
		_bell_view = BellView.new()
		_bell_view.terrain = terrain
		add_child(_bell_view)
	var bodies: Dictionary[int, Array] = {}
	for m: int in monsters.size():
		if _stands(m):
			bodies[m] = [_world_positions[m], _view_height(m, 0.5), _sprite_size(m)]
	_bell_view.shooter = _world_positions[_spotlight] if _spotlight >= 0 and bodies.has(_spotlight) else _tamer_pos
	_bell_view.bodies = bodies
	_bell_view.holes = _props.holes
	_bell_view.ties = _props.ties
	_bell_view.bells = _props.bells
	_bell_view.throats.assign(throats.values())
	_bell_view.set_pieces(pieces, bones_config)
	for ember: Array in _props.embers:
		if throats.has(ember[0]):
			_bell_view.drop_ember(throats[ember[0]][0], ember[1], (ember[2] as TypeData).color)
	for blow: Array in _props.robbed:
		_bell_view.fly_loot(blow[0], blow[1])
	for net: Array in _props.nets:
		_bell_view.throw_net(net[0], net[1])
	for wave: Array in _props.waves:
		_bell_view.break_wave(wave[1], wave[2])
	for list: Array[Array] in [_props.embers, _props.robbed, _props.nets, _props.waves] as Array[Array]:
		list.clear()
	_bell_view.advance(sim_delta, not _scene_spots.is_empty(), _current_tilt(), _camera_turn)


var _sight_view: SightView


# Quello che si vede di megattera, granchio, ratto canguro e serpente; le cose appena successe le prende la vista.
func _draw_sights(sim_delta: float) -> void:
	var pellets: Array[Array] = []
	for ball: SquadLobs.Ball in _lobs.balls:
		if ball.sand:
			pellets.append([SquadLobs.place_of(ball), ball.size])
	if _sight_view == null:
		if pellets.is_empty() and not SightView.is_needed(sights):
			return
		_sight_view = SightView.new()
		_sight_view.terrain = terrain
		add_child(_sight_view)
	var bodies: Dictionary[int, Array] = {}
	for m: int in monsters.size():
		if _stands(m):
			bodies[m] = [_world_positions[m], _view_height(m, 0.5) + _leap_lift[m], _sprite_size(m)]
	_sight_view.bodies = bodies
	_sight_view.tamer = _tamer_pos
	_sight_view.pellets = pellets
	_sight_view.take(sights)
	_sight_view.advance(sim_delta, not _scene_spots.is_empty(), _current_tilt(), _camera_turn)


var _glimpse_view: GlimpseView


# Quello che si vede di geco e stella canestro; le cose di un attimo le toglie chi le disegna.
func _draw_glimpses(sim_delta: float) -> void:
	if _glimpse_view == null:
		if not GlimpseView.has_any(glimpses):
			return
		_glimpse_view = GlimpseView.new()
		_glimpse_view.terrain = terrain
		_glimpse_view.sights = glimpses
		add_child(_glimpse_view)
	var bodies: Dictionary[int, Array] = {}
	for m: int in monsters.size():
		if _stands(m):
			bodies[m] = [_world_positions[m], _view_height(m, 0.5), _sprite_size(m)]
	_glimpse_view.bodies = bodies
	_glimpse_view.tamer = _tamer_pos
	_glimpse_view.advance(sim_delta, not _scene_spots.is_empty(), _current_tilt(), _camera_turn)


## Sulla testa finta del diavolo spinoso: morsa, bevuta, colpita da un élite; le spine e le cose a terra.
func on_head_bitten(monster: int, count: int) -> void:
	_decoy.bitten(monster, count)


func on_head_watered(monster: int, count: int) -> void:
	_decoy.watered(monster, count)


func on_head_struck(monster: int, _elite: int) -> void:
	_decoy.struck(monster)


func on_heads_told(stuck: Array[Array], standing: Array[Array]) -> void:
	_bouts.thorns = stuck
	_bouts.plants = standing


## Da collegare ai segnali dell'orda sugli élite caduti (i trofei del gipeto).
func on_trophy_marked(id: int, source: int) -> void:
	_trophies.marked(id, source)


func on_elite_defeated(id: int, _at: Vector2, kind: EnemyData, _source: int, _seconds: float) -> void:
	_trophies.elite_fell(id, kind)


## Da collegare al segnale hit_passed del domatore (Lascia correre).
func on_hit_passed() -> void:
	_calm.let_pass()


## Da collegare al segnale ash_told dell'orda: i mucchietti di cenere sono la riserva di chi li tiene.
func on_ash_told(positions: PackedVector2Array, lasting: PackedFloat32Array) -> void:
	_ash = positions
	_ash_left = lasting
	for m: int in monsters.size():
		if _keeps_ash(m):
			_gauges._put(m, positions.size())


var _ash: PackedVector2Array = PackedVector2Array()
var _ash_left: PackedFloat32Array = PackedFloat32Array()
## Quanto ne ha già detto all'orda, per mostro.
var _ash_said: Dictionary[int, int] = {}


func _keeps_ash(m: int) -> bool:
	return _gauges.of(m) != null and _gauges.of(m).fill == GaugeData.Fill.ASH


func _keep_ash() -> void:
	for m: int in monsters.size():
		var most: int = int(_gauges.usual(m)) if _keeps_ash(m) and not _is_out(m) and not _is_down(m) and _arriving[m] == 0 else 0
		if _ash_said.get(m, 0) != most:
			_ash_said[m] = most
			ash_kept.emit(m, most, _gauges.of(m).hold_seconds if most > 0 else 0.0)
			if most == 0 and _keeps_ash(m):
				_gauges._put(m, 0.0)


## Da collegare al segnale blooms_told del combattimento: i fiori di Full Bloom.
func on_blooms_told(positions: PackedVector2Array, lasting: PackedFloat32Array) -> void:
	_scent.petals = positions
	_petals_left = lasting


var _petals_left: PackedFloat32Array = PackedFloat32Array()


func on_bloom_picked(source: int, _at: Vector2) -> void:
	deed_done.emit(&"BLOOMS_PICKED", 1, source)


## Da collegare ai segnali dell'orda sulla preda (HordeScent).
func on_scent_told(monster: int, at: Vector2, height: float, fresh: bool) -> void:
	_scent.told(monster, at, height, fresh)


## Da collegare ai segnali dell'orda sul nido, sul banco e sugli aculei (HordeWiles, HordeShoal, HordeQuills).
func on_nest_told(monster: int, fooled: int) -> void:
	_nest.told(monster, fooled)


## Da collegare al segnale parents_took di MonsterHealth (Genitori premurosi).
func on_parents_took(monster: int, amount: float) -> void:
	nest_sacrificed.emit(monster, amount)


func on_shoal_told(monster: int, at: Vector2, count: int, wet: float) -> void:
	_shoal.told(monster, at, count, wet)


func on_quills_told(monster: int, count: int) -> void:
	_quills.told(monster, count)


func on_prey_struck(monster: int, source: int) -> void:
	_scent.struck(monster, source)


func on_prey_fell(monster: int, source: int, technique: TechniqueData) -> void:
	_scent.fell(monster, source, technique)


## Da collegare al segnale charge_changed dell'All-Out (Sangue caldo).
func on_all_out_charge_changed(charge: float, maximum: float, _next_multiplier: float) -> void:
	var full: bool = maximum > 0.0 and charge >= maximum
	if full != _all_out_full:
		_all_out_full = full
		_tell_warm()


var _all_out_full: bool = false
var _warm_told: PackedInt32Array = PackedInt32Array()


# Sangue caldo: con l'All-Out carico la sua prima mossa di ogni raffica è gratis.
func _is_warm(m: int) -> bool:
	return _all_out_full and _inborn.with(m, PassiveData.Effect.WARM_BLOOD) != null and _queued_count(m) == 0 and not _inborn.has_shot(m)


func _tell_warm() -> void:
	var warm: PackedInt32Array = PackedInt32Array()
	if _all_out_full:
		for m: int in monsters.size():
			if _is_warm(m):
				warm.append(m)
	if warm != _warm_told:
		_warm_told = warm
		warm_changed.emit(warm)


## Una passiva fa partire da sola la mossa di quel genere del mostro m, gratis, da a verso b: fuori
## dalla raffica, senza ricarica (Fino a scoppiare). Falso = non ce l'ha.
func launch_gift(m: int, effect: TechniqueData.Effect, a: Vector2, b: Vector2) -> bool:
	var slot: int = -1
	for k: int in _techniques.size():
		if _technique_owner[k] == m and _techniques[k].effect == effect:
			slot = k
	if slot < 0:
		return false
	var move: TechniqueData = _techniques[slot]
	var before: Dictionary = {}
	_fear.lend(m, move, before)
	_hold_position[m] = a
	var way: Vector2 = a.direction_to(b)
	var points: PackedVector2Array = _launch_points(m, move, a, a + way * move.attack_range)
	_start_moving(m, move, a, points[0], points[1])
	technique_repeated.emit(slot, move, a, points[0], points[1], 1.0)
	for property: String in before:
		move.set(property, before[property])
	_gauges._put(m, 0.0)
	deed_done.emit(&"GAUGE_SPENT_FULL", 1, m)
	return true


## Da collegare al segnale crowd_felt dell'orda, in risposta a crowd_sensed.
func on_crowd_felt(_monster: int, brushed: int, around: int, ahead: int) -> void:
	_crowd.felt(brushed, around, ahead)


## Da collegare al segnale felled_by dell'orda (Fischio d'inizio).
func on_felled_by(source: int, at: Vector2) -> void:
	_antlers.felled(source, at)


## Da collegare al segnale elites_changed dell'orda: dove guarda il secondo occhio del cavalluccio.
func on_elites_changed(ids: PackedInt32Array, positions: PackedVector2Array, hps: PackedFloat32Array, _max_hps: PackedFloat32Array, _staggers: PackedInt32Array, _stagger_maxes: PackedInt32Array, _downed: PackedByteArray, heights: PackedFloat32Array, _elites_held: PackedByteArray) -> void:
	_eyes.saw_elites(ids, positions, hps, heights)


## Da collegare ai segnali degli attacchi degli élite (Un occhio di guardia).
func on_elite_attack_telegraphed(attack: int, elite: int, _technique: TechniqueData, shape: TechniqueData.Shape, a: PackedVector2Array, b: PackedVector2Array, size: float, seconds: float) -> void:
	_eyes.loading(attack, elite)
	_hopper.elite_loads(shape, a, b, size, seconds)
	if _eyes.place_of(elite).is_finite():
		_fear.elite_loads(_eyes.place_of(elite))


func on_elite_attack_landed(attack: int, elite: int, _technique: TechniqueData, _shape: TechniqueData.Shape, _a: PackedVector2Array, _b: PackedVector2Array, _size: float, _color: Color, _hit_tamer: bool) -> void:
	_last_striker = elite
	_eyes.over(attack)


func on_elite_attack_cancelled(attack: int, _elite: int) -> void:
	_eyes.over(attack)


## Da collegare al segnale eye_aimed della mira (Occhi ubbidienti; INF = decide da solo).
func on_eye_aimed(slot: int, at: Vector2) -> void:
	_eyes.aimed(slot, at)


## Da collegare al segnale all_out_hit (Secondo tempo): le sue mosse tornano tutte pronte.
func on_all_out_hit() -> void:
	for slot: int in _techniques.size():
		if _cooldown_left[slot] > 0.0 and _inborn.with(_technique_owner[slot], PassiveData.Effect.SECOND_HALF) != null:
			_cooldown_left[slot] = 0.0
			technique_cooldowns_changed.emit(_cooldown_left)


## Da collegare al segnale thing_rubbed del combattimento (Strofina tutto): vale come count sfiorati.
func on_thing_rubbed(monster: int, count: int) -> void:
	_gauges.rise(monster, count)


# I segni del sesto gruppo: nascono la prima volta che servono.
var _wile_view: WileView


func _wiles_shown() -> WileView:
	if _wile_view == null:
		_wile_view = WileView.new()
		_wile_view.terrain = terrain
		add_child(_wile_view)
	return _wile_view


## Da collegare ai segnali dell'orda sugli inganni, gli aculei e gli specchi.
func on_wiles_told(marks: Array[Array], lures: Array[HordeWiles.Lure], mirrors: Array[HordeWiles.Mirrors]) -> void:
	if _wile_view == null and marks.is_empty() and lures.is_empty() and mirrors.is_empty():
		return
	_wiles_shown().marks = marks
	_wile_view.lures = lures
	_wile_view.mirrors = mirrors


func on_quills_shown(marks: Array[Array]) -> void:
	if _wile_view != null or not marks.is_empty():
		_wiles_shown().quilled = marks


func on_mirror_flashed(at: Vector2, _from: Vector2, _element: TypeData) -> void:
	_wiles_shown().flash(at)


# I segni del settimo gruppo: anche questi nascono la prima volta che servono.
var _yarn_view: YarnView


func _yarns_shown() -> YarnView:
	if _yarn_view == null:
		_yarn_view = YarnView.new()
		_yarn_view.terrain = terrain
		add_child(_yarn_view)
	return _yarn_view


## Da collegare al segnale sleepers_told dell'orda: [dove, quanto è alto] di chi dorme.
func on_sleepers_told(marks: Array[Array]) -> void:
	if _yarn_view != null or not marks.is_empty():
		_yarns_shown().sleepers = marks


## Da collegare ai segnali bone_broken del domatore e della vita dei mostri: un osso in prestito si è rotto.
func on_tamer_bone_broken() -> void:
	if _yarn_view != null:
		_yarn_view.snap(-1)


func on_bone_broken(monster: int) -> void:
	if _yarn_view != null:
		_yarn_view.snap(monster)


# Quello che c'è da disegnare per grillo, canocchia, casuario e diavolo spinoso: lo dice l'orda.
class Bouts:
	var watchers: Array[Array] = []
	var bubbles: Array[Array] = []
	var burst: Array[Array] = []
	var stones: Array[Array] = []
	var thorns: Array[Array] = []
	var plants: Array[Array] = []

	func is_empty() -> bool:
		return watchers.is_empty() and bubbles.is_empty() and burst.is_empty() and stones.is_empty() and thorns.is_empty() and plants.is_empty()


var _bouts: Bouts = Bouts.new()
var _bout_view: BoutView


func _draw_bouts(sim_delta: float) -> void:
	var rivals: Array[Array] = []
	var flowers: Array[Array] = []
	for m: int in monsters.size():
		if not _stands(m):
			continue
		var rival: Vector2 = _streak.rival_of(m)
		if rival.is_finite():
			rivals.append([rival, _streak._tall.get(m, 1.0), _gauges.share(m)])
		if _decoy.gauge_of(m) != null:
			flowers.append([_world_positions[m], _views[m].position.y + _sprite_size(m), _gauges.share(m)])
	if _bout_view == null:
		if rivals.is_empty() and flowers.is_empty() and _bouts.is_empty():
			return
		_bout_view = BoutView.new()
		_bout_view.terrain = terrain
		add_child(_bout_view)
	_bout_view.rivals = rivals
	_bout_view.flowers = flowers
	_bout_view.watchers = _bouts.watchers
	_bout_view.bubbles = _bouts.bubbles
	_bout_view.stones = _bouts.stones
	_bout_view.thorns = _bouts.thorns
	_bout_view.plants = _bouts.plants
	for one: Array in _bouts.burst:
		_bout_view.pop(one[0], one[1])
	_bouts.burst = []
	_bout_view.advance(sim_delta, not _scene_spots.is_empty(), _current_tilt(), _camera_turn)


func _draw_yarns(sim_delta: float) -> void:
	var trophies: Array[Array] = []
	var pants: Array[Array] = []
	for m: int in monsters.size():
		if not _stands(m):
			continue
		if _bones_of(m) != null:
			_bones[m].set_panting(_sprint.is_panting(m) and m != _ridden)
		if _trophies.gauge_of(m) != null:
			var colors: PackedColorArray = PackedColorArray()
			for element: TypeData in _trophies.elements_of(m):
				colors.append(element.color)
			colors.resize(mini(colors.size(), _trophies.own(m)))
			trophies.append([_world_positions[m], _views[m].position.y + _sprite_size(m), colors])
		elif _sprint.is_panting(m) and m != _ridden:
			pants.append([_world_positions[m], _sprite_size(m), 1.0 if _view_sprites[m].flip_h != _faces_right(m) else -1.0])
	if _yarn_view == null and trophies.is_empty() and pants.is_empty():
		return
	var bearers: Dictionary[int, Array] = {-1: [_tamer_pos, 1.6]}
	for m: int in monsters.size():
		if _stands(m) and m != _ridden:
			bearers[m] = [_world_positions[m], _sprite_size(m)]
	_yarns_shown().advance(sim_delta, not _scene_spots.is_empty(), trophies, pants, bearers, _lobs.balls, _current_tilt(), _camera_turn)


var _small_hidden: bool = false


# Nel patto e accanto a un premio i mostri non sono dove sono davvero: perle, fili, zampe e segni, che stanno fermi
# attorno al loro posto vero, resterebbero appesi a mezz'aria.
func _hide_small(active: bool) -> void:
	if active == _small_hidden:
		return
	_small_hidden = active
	for view: Node3D in [_signs, _wile_view, _yarn_view, _bout_view, _kin_view, _bell_view, _sight_view, _glimpse_view] as Array[Node3D]:
		if view != null:
			view.visible = not active


# Il cerchietto del secondo occhio, le corna a terra, le punte accese e le scosse sul pelo.
func _draw_signs(sim_delta: float) -> void:
	if _wile_view != null:
		_wile_view.advance(sim_delta, not _scene_spots.is_empty(), _current_tilt(), _camera_turn)
	_draw_yarns(sim_delta)
	_draw_bouts(sim_delta)
	_draw_kin(sim_delta)
	_draw_bells(sim_delta)
	_draw_sights(sim_delta)
	_draw_glimpses(sim_delta)
	if _signs == null:
		if not _gauges.wants_signs():
			return
		_signs = SignView.new()
		_signs.terrain = terrain
		add_child(_signs)
	# Dietro le carte (figure in posa) niente cerchietto: non c'è nessuno da guardare.
	var looks: Array[Array] = []
	var prey: Array[Array] = []
	if _scene_spots.is_empty():
		looks = _eyes.marks()
		prey = _scent.marks()
	_signs.advance(sim_delta, looks, _antlers.fallen, _gauges.lights(), _current_tilt(), _camera_turn)
	_signs.advance_more(prey, _ash, _ash_left, _scent.petals, _petals_left, _lobs.balls, _current_tilt(), _camera_turn)


## Da collegare al segnale barrier_bumped dell'orda: hanno sbattuto contro chi fa da muro.
func on_barrier_bumped(source: int, count: int) -> void:
	_charges.bumped(source, count)


## Da collegare al segnale state_eaten dell'orda: il Goloso ha mangiato, la mossa torna pronta.
func on_state_eaten(source: int, technique: TechniqueData) -> void:
	var slot: int = _techniques.find(technique)
	if slot != -1 and _inborn.ate(source):
		_cooldown_left[slot] = 0.0
		technique_cooldowns_changed.emit(_cooldown_left)


## Da collegare al segnale reaped dell'orda: Stampede ha calpestato chi era steso, Nectar
## Theft ha bevuto dagli indeboliti.
func on_reaped(source: int, reap: AttackInfo.Reap, _gain: float) -> void:
	_mixed.reaped(source, reap)


## Da collegare al segnale entrant_wanted della mira: con Hit and Run entra un altro.
func on_entrant_wanted(slot: int) -> void:
	if slot >= 0 and slot < _techniques.size():
		_mixed.next_entrant(_techniques[slot])


## Da collegare al segnale latched dell'orda: Latch On ha preso qualcuno. Il mostro
## gli arriva accanto e ci resta finché lo tiene.
func on_latched(monster: int, at: Vector2, radius: float, seconds: float) -> void:
	if monster < 0 or monster >= _dashing.size() or _dashing[monster] == 0:
		return
	var from: Vector2 = _hold_position[monster]
	var gap: float = radius + LATCH_GAP
	if from.distance_to(at) > gap:
		_dash_target[monster] = _free_place(at + (from - at).normalized() * gap, _floats(monster))
	_latch_left[monster] = seconds
	_latch_at[monster] = at


# Se il nemico che teneva è caduto o gli è stato strappato via, il mostro è libero.
func _lost_grip(monster: int) -> bool:
	return _latch_at[monster].is_finite() and horde != null and horde.nearest_enemy_position(_latch_at[monster], LATCH_REACH) == Horde.NO_ENEMY


## Da collegare al segnale charge_stopped dell'orda: Bayonet Charge si ferma addosso
## all'élite, invece che in fondo alla linea.
func on_charge_stopped(monster: int, at: Vector2) -> void:
	if monster >= 0 and monster < _dashing.size() and _dashing[monster] == 1:
		_dash_target[monster] = _run_end(monster, _hold_position[monster], at)
