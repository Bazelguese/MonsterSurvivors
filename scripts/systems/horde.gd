class_name Horde
extends Node3D
## Sistema Orda: i nemici sono righe di dati in array, non nodi.
## Un solo ciclo li muove tutti e un solo MultiMesh li disegna tutti.
##
## Gli altri sistemi non leggono mai questi array. Per chiedere qualcosa
## all'orda usano le sue funzioni di domanda: nearest_enemy_position() e
## hit_first_enemy().

## Quanti nemici vivi ci sono (gli élite sconfitti a terra non contano).
signal enemy_count_changed(count: int)
## Quanti nemici sono dentro il terreno inquadrato dalla camera.
signal on_screen_count_changed(count: int)
## Dei nemici sono stati mandati a terra da una tecnica.
signal enemies_knocked_down(count: int)
## Quanti nemici sono dentro l'area che il giocatore sta mirando; quanti di
## loro andrebbero a terra (deboli all'elemento della tecnica e ancora in
## piedi), quanti le resistono e quanti farebbero una reazione (portano il
## segno di un elemento che reagisce con quello della tecnica).
signal aim_preview_count_changed(count: int, weak_count: int, resist_count: int, reaction_count: int)
## Durante la mira, a ogni frame: dove sono (x = X, y = Z) i nemici mirati che
## andrebbero a terra e quelli che resistono. Finita la mira, due elenchi vuoti.
## Gli élite non ci sono: vanno a terra solo con lo Squilibrio pieno (vedi
## aim_elites_changed).
signal aim_marks_changed(weak: PackedVector2Array, resist: PackedVector2Array)
## Durante la mira, a ogni frame: gli élite dentro l'area mirata, con dove sono,
## quanto è alto il loro disegno, i colpi di Squilibrio già presi e quanti ne
## servono, e se questa tecnica prende la loro debolezza ed è in piedi (1:
## il colpo aggiungerebbe una tacca). Finita la mira, elenchi vuoti.
signal aim_elites_changed(positions: PackedVector2Array, heights: PackedFloat32Array, staggers: PackedInt32Array, stagger_maxes: PackedInt32Array, weak: PackedByteArray)
## Quanti nemici sono stati sconfitti dall'inizio.
signal enemies_defeated(total: int)
## Un mostro (source) ha dato un colpo più grosso di tutti quelli di prima.
signal best_hit_changed(amount: float, source: int)
## I nemici sconfitti dall'ultimo avviso (al massimo uno a frame), uno per
## posto in tutti gli elenchi: chi ha dato il colpo finale (lo slot del mostro,
## o AttackInfo.SOURCE_SQUAD per l'All-Out, SOURCE_NONE se nessuno), con quale tecnica (vuota = attacco base o All-Out),
## che nemico era (la sua specie: da lì elemento, e più avanti se è un élite),
## se era corrotto (lo stato della Corruzione, 1) e come è morto (KILL_HIT,
## KILL_REACTION, KILL_OVER_TIME, KILL_STATE) e dov'era (x = X, y = Z). Serve all'esperienza
## dei mostri, alle imprese e agli oggetti che cadono (evoluzione).
signal enemies_defeated_by(sources: PackedInt32Array, techniques: Array[TechniqueData], kinds: Array[EnemyData], corrupted: PackedByteArray, causes: PackedByteArray, positions: PackedVector2Array)
## Danno che i nemici a contatto hanno fatto al domatore in questo frame.
signal tamer_hit(damage: float)
## Dove sono i nemici terrorizzati (Ravage gli salta addosso): a ogni fotogramma
## finché ce n'è uno, e una volta quando finiscono.
signal terrified_changed(positions: PackedVector2Array)
## I nemici mirati che sono all'amo (Clamp Down), quando ce n'è o finiscono.
signal aim_hooked_changed(positions: PackedVector2Array)
## Dei nemici hanno preso un colpo in questo frame (al massimo
## hit_reports_per_frame): dove sono (x = X, y = Z), quanto danno, il colore
## dell'elemento del colpo (bianco se non ne ha) e se era la loro debolezza (1).
signal enemies_hit(positions: PackedVector2Array, amounts: PackedFloat32Array, colors: PackedColorArray, weak: PackedByteArray)
## Dove sono i nemici rispetto al domatore, a ogni frame: il più vicino a lui
## quanti ce ne sono verso ogni lato dello schermo
## (0 = alto, 1 = destra, 2 = basso, 3 = sinistra), dov'è quello con più HP
## tra quelli a schermo e dov'è il centro del gruppo più fitto a schermo
## (NO_ENEMY tutti e due se a schermo non c'è nessuno).
## Dei nemici hanno reagito: quale reazione (la copia di questa run, con le
## carte), dov'erano, dei tratti da disegnare (a coppie di punti: inizio e
## fine; nessuna reazione di oggi li usa, restano vuoti) e chi ha lanciato la
## tecnica che l'ha fatta scattare (lo slot del mostro, o una delle costanti
## SOURCE_ di AttackInfo).
signal reactions_triggered(reaction: ReactionData, positions: PackedVector2Array, links: PackedVector2Array, source: int)
## Delle bruciature sono finite in questo frame: dove (x = X, y = Z), la vita
## massima di quei nemici, e se la bruciatura è finita perché il nemico è
## morto mentre bruciava (1) o perché il tempo è scaduto (0), e chi l'aveva
## messa (lo slot del mostro, o una delle costanti SOURCE_ di AttackInfo), e
## se quel nemico era un élite (1).
signal burns_ended(positions: PackedVector2Array, max_hps: PackedFloat32Array, died: PackedByteArray, sources: PackedInt32Array, elites: PackedByteArray)
## Un lampo a catena è saltato da un nemico all'altro: i tratti a coppie di
## punti (inizio e fine di ogni salto) e l'elemento del colpo. Lo manda anche
## la scarica del carico (dal nemico carico a ognuno di quelli che prende,
## con l'elemento che ha il carico come stato).
signal chain_struck(links: PackedVector2Array, attack_type: TypeData)
## Dei nemici sono stati terrorizzati da un colpo: quanti, e chi ha dato il
## colpo (lo slot del mostro, o una delle costanti SOURCE_ di AttackInfo).
## Serve all'impresa del tasso.
signal enemies_terrified(count: int, source: int)
## Dei nemici sono stati storditi (paralizzati) da un colpo: quanti, e chi ha
## dato il colpo (lo slot del mostro, o una delle costanti SOURCE_ di
## AttackInfo). Serve alla passiva Acqua viva della medusa.
signal enemies_stunned(count: int, source: int)
## Dei nemici sono stati risucchiati dal gorgo per la prima volta (ognuno
## conta una volta sola per gorgo): quanti, chi ha lanciato la tecnica e quale
## (quella in campo della squadra). Serve all'impresa della medusa.
signal enemies_pulled(count: int, source: int, technique: TechniqueData)
## Obiettivi delle mosse (sistema Mosse, passo M7): dopo ogni colpo, quanti
## nemici ha rallentato, reso corrotti, confusi o carichi (gli stati; prima
## non li avevano), mandato a terra e preso in una tagliola, e su quanti ha
## fatto crescere la bruciatura; e chi ha dato il colpo (lo slot del mostro,
## o una delle costanti SOURCE_ di AttackInfo).
signal enemies_slowed(count: int, source: int)
signal enemies_knocked_down_by(count: int, source: int)
signal enemies_corrupted(count: int, source: int)
signal enemies_confused(count: int, source: int)
signal enemies_charged(count: int, source: int)
signal enemies_trapped(count: int, source: int)
signal burns_grown(count: int, source: int)
## Flare ha preso qualcuno che bruciava: torna tanto Focus (il Tempo lo tiene
## sotto a quello che è costata).
signal focus_returned(amount: float)
## Il pipistrello: quante prede ha adesso il mostro, e il nemico che potrebbe afferrare (INF =
## nessuno), in risposta a prey_sought della squadra.
signal prey_changed(monster: int, count: int)
signal prey_seen(monster: int, at: Vector2)
## Quanti nemici il mostro sfiora adesso per la prima volta, quanti ne ha attorno e quanti davanti
## (risposta a crowd_sensed della squadra: il pelo dello scoiattolo, il collare del clamidosauro).
signal crowd_felt(monster: int, brushed: int, around: int, ahead: int)
## Hoist ha lanciato un nemico: da dove, dove cade, in quanti secondi di gioco.
signal enemy_hurled(from: Vector2, to: Vector2, seconds: float)
## Il mostro source, che ha Fischio d'inizio, ha fatto cadere qualcuno in at.
signal felled_by(source: int, at: Vector2)
## Dove sono i mucchietti di cenere e per quanto restano, quando cambia (HordeAsh); e quelli che una
## mossa ha fatto fiorire.
signal ash_told(positions: PackedVector2Array, lasting: PackedFloat32Array)
signal ash_bloomed(positions: PackedVector2Array, technique: TechniqueData, source: int)
## La preda del mostro (INF = non ne ha), quanto è alta, e se è un'altra da prima (HordeScent).
signal scent_told(monster: int, at: Vector2, height: float, fresh: bool)
## Il mostro source ha colpito la preda di monster; e la preda è caduta (source e technique di chi).
signal prey_struck(monster: int, source: int)
signal prey_fell(monster: int, source: int, technique: TechniqueData)
## Uno di noi: chi sta attorno alla preda l'ha morsa.
signal pack_bit(at: Vector2, radius: float)
## Hot Air: dov'è adesso chi rimbalza e quanto è sollevato, ogni rimbalzo, e dove si ferma.
signal balloon_moved(source: int, at: Vector2, lift: float)
signal balloon_bounced(at: Vector2, attack: AttackInfo)
signal balloon_ended(source: int, at: Vector2)
## I bozzoli del bruco di ferro e le farfalle (HordeCocoons), e quanti ne ha chiusi monster.
## Chi dorme per la Ninna nanna della rana: [dove, quanto è alto].
signal sleepers_told(marks: Array[Array])
signal cocoons_told(marks: Array[Array], wings: Array[HordeCocoons.Wing])
signal cocoons_counted(monster: int, count: int)
## Un élite corrotto da Bone to Pick sta cadendo; e dove cadono le ossa di Ultimo a tavola (HordeTrophies).
signal trophy_marked(id: int, source: int)
signal table_bones_fell(spots: PackedVector2Array, attack: AttackInfo)
## Hot Pursuit: dov'è adesso chi insegue, ogni morso, dove è caduta una preda, e dove si ferma (HordeChase).
signal chase_moved(source: int, at: Vector2)
signal chase_bitten(at: Vector2, attack: AttackInfo)
signal chase_felled(source: int, at: Vector2)
signal chase_ended(source: int, at: Vector2)
## Il grillo (HordeRivals): dov'è il rivale di monster (INF = nessuno), quanto è alto e il suo numero; l'incontro è
## finito male; è vinto, contro un élite o no. E chi sta a guardare: [dove, quanto è alto].
signal rival_told(monster: int, at: Vector2, tall: float, uid: int)
signal rival_lost(monster: int)
signal rival_fell(monster: int, elite: bool)
signal watchers_told(marks: Array[Array])
## Le bolle della canocchia (HordeBubbles): quante ne ha in campo monster; dove sono ([dove, quanto è alto, colori,
## numero del nemico]) e quali sono appena scoppiate ([dove, colore]).
signal bubbles_counted(monster: int, count: int)
signal bubbles_told(marks: Array[Array], burst: Array[Array])
## I sassi del casuario (HordeStones): quanti ne ha monster, e quanti fermi; dove sono ([dove, quanto è in alto,
## quanto è girato, colore, se rotola, di chi è]); uno ha appena rimbalzato.
signal stones_counted(monster: int, count: int, resting: int)
signal stones_told(marks: Array[Array])
signal stone_bounced(at: Vector2)
## Il cactus monster: quanti figli ha fuori, dove ne ha appena lanciato uno, dove sono tutti, e chi spara spine da terra.
signal kids_counted(monster: int, out: int)
signal kid_thrown(monster: int, at: Vector2)
signal kids_told(kids: Array[HordeKids.Kid])
signal kid_spiked(at: Vector2)
## Le scie, i vortici e le nuvole nere del calamaro volante; quante scie ha monster; Perfect Storm le alza tutte.
signal wakes_told(wakes: Array[HordeWakes.Wake], whirls: Array[HordeWakes.Whirl], clouds: Array[HordeWakes.Cloud])
signal wakes_counted(monster: int, count: int)
signal storm_shown(pieces: Array[PackedVector2Array], attack: AttackInfo)
## La rana pescatrice monster: chi ha preso la scossa, chi ha abboccato (rana -> dove), un altro morso di Bigger Fish.
signal wire_struck(monster: int, spots: PackedVector2Array)
signal hooked_told(spots: Dictionary[int, Vector2])
signal wire_bit_again(at: Vector2, attack: AttackInfo)
## Il chitone source: dove rotola e dove si ferma; quanta limatura prende; chi ha perso scaglie ([dove, quanto è alto,
## che parte ne ha persa]).
signal roll_moved(source: int, at: Vector2)
signal roll_bounced(at: Vector2)
signal roll_ended(source: int, at: Vector2)
signal filings_gained(monster: int, count: int)
signal scrapes_told(marks: Array[Array])
## La vespa monster: dove punge adesso, quanti nemici ha forati; un colpo è uscito da un foro; la mossa di source ha
## preso un élite già forato, e torna indietro. I fori: [dove, quanto è alto, quanto manca (1 = forato), di chi, quante
## mosse regge, è menato per il naso, è nella mira].
signal stab_aimed(monster: int, at: Vector2)
signal holes_counted(monster: int, count: int)
signal holes_told(marks: Array[Array])
signal hole_crossed(from: Vector2, to: Vector2, width: float, attack: AttackInfo)
signal hole_retraced(source: int)
## Joined at the Hip: i nemici legati insieme: [dove sono, quanto manca (1 = appena fatto), di chi].
signal ties_told(ropes: Array[Array])
## La fregata monster: cosa ha in gola, dal più vecchio; dove si butta; un élite a cui ha rubato il colpo; Trabocca: la
## brace di quell'elemento è caduta in at.
signal pouch_told(monster: int, types: Array[TypeData])
signal stoop_aimed(monster: int, at: Vector2)
signal blow_robbed(monster: int, at: Vector2)
signal ember_fell(monster: int, at: Vector2, element: TypeData)
## Il ragno palombaro monster: chi ha preso il retino; la campana si è rotta, e fin dove arriva l'onda; le campane: [di
## chi, dove, quanto è larga, quanti dentro, quanti ne tiene, quanto manca (1 = appena chiusa)].
signal net_thrown(monster: int, at: Vector2)
signal bell_burst(monster: int, at: Vector2, radius: float)
signal bells_told(marks: Array[Array])
## Il castello del granchio scultore monster: tanti nemici ci hanno sbattuto, tanti sono caduti lì vicino, un élite si è
## fermato a guardare la statua; qualcuno ha passato una riga nella sabbia (pushed = ce l'hanno spinto).
signal castle_worn(monster: int)
signal castle_fed(monster: int)
signal statue_seen(monster: int, at: Vector2)
signal line_crossed(at: Vector2, pushed: bool)
## La fila di rimbalzi del ratto canguro monster: comincia, dov'è, un'altra testa (mate = quella di un compagno, -1 no),
## finisce con la sabbia larga radius. E l'élite con la sabbia negli occhi, che sbaglia il prossimo attacco.
signal row_started(monster: int, toward: Vector2)
signal row_moved(monster: int, at: Vector2, lift: float)
signal row_hopped(monster: int, hops: int, at: Vector2, lift: float, mate: int)
signal row_ended(monster: int, at: Vector2, radius: float)
signal elite_blinded(elite: int)
## La perla del serpente monster: ne ha presi count in mezzo ai nemici, dove, quanto largo e per quanto; dov'è mentre fa
## il giro (INF = ha finito); la figura che si chiude, e chi c'è dentro resta su per seconds.
signal pearl_caught(monster: int, count: int, at: Vector2, radius: float, seconds: float)
signal pearl_moved(monster: int, at: Vector2)
signal pearl_closed(monster: int, ring: PackedVector2Array, seconds: float)
## I più e i meno del geco (HordePoles): la manata di monster che arriva su chi sta in at; High Five è finito, e missing è
## il segno che manca (0 = nessuno); due che si scontrano in at. E quello che si vede, a ogni fotogramma: i segnati [dove,
## quanto è alto, segno, quanto gli resta (0-1), di chi è, dove va (INF = da nessuna parte), se ci vola, è un élite], chi è
## attaccato [dove, dove, quanto resta], le code a terra [dove, quanto resta, di chi].
signal slap_landed(monster: int, at: Vector2, attack: AttackInfo)
signal five_ended(monster: int, missing: int)
signal poles_clashed(monster: int, at: Vector2, radius: float, strong: bool)
signal poles_told(rows: Array[Array], pairs: Array[Array], tails: Array[Array])
## Le bocche della stella canestro (HordeMouths): un morso della bocca mouth in at, a un élite; chi teneva è caduto in at (con
## uno stato addosso o no, e quante volte vale il regalo); il boccone troppo grosso è finito, e se è caduto; la quarta bocca.
## E a ogni fotogramma chi è nella presa [di chi, quale bocca, dove, quanto è alto, quanto manca, se è nella rete] e le reti
## aperte [di chi, dove, verso dove, metà dell'angolo, quanto è lunga, quanto manca, quanti ne tiene, quanti al massimo].
signal mouth_bit(monster: int, mouth: int, at: Vector2, big: bool)
signal mouth_bit_elite(monster: int, mouth: int, at: Vector2)
signal mouth_fed(monster: int, mouth: int, at: Vector2, spiced: bool, times: float)
signal mouthful_over(monster: int, fell: bool)
signal fourth_mouth_bit(monster: int, at: Vector2, radius: float)
signal mouths_told(rows: Array[Array], nets: Array[Array])
## La testa finta del diavolo spinoso (HordeHeads): quanti morsi ha appena preso, quanti ne riprende bevendo; chi ha
## una spina nel fianco e cosa è piantato a terra; dove qualcuno si è appena punto.
signal head_bitten(monster: int, count: int)
signal head_watered(monster: int, count: int)
signal heads_told(stuck: Array[Array], standing: Array[Array])
signal pricked(at: Vector2, radius: float)
## Quanti ne sta ingannando il cuculo monster (HordeWiles).
signal nest_told(monster: int, fooled: int)
## Chi non fa quello che farebbe ([dove, quanto è alto, HordeWiles.Way]), i richiami e gli specchi in campo.
signal wiles_told(marks: Array[Array], lures: Array[HordeWiles.Lure], mirrors: Array[HordeWiles.Mirrors])
## Un colpo è rimbalzato negli specchi: su chi, da dove, e di che elemento.
signal mirror_flashed(at: Vector2, from: Vector2, element: TypeData)
## Il banco del martin monster: dov'è (INF = non ce n'è), quanti nemici, e quanti di loro sono bagnati (HordeShoal).
signal shoal_told(monster: int, at: Vector2, count: int, wet: float)
## Contro il ramo: qualcuno è stato sbattuto lì.
signal branch_struck(at: Vector2)
## Gli aculei dell'istrice monster in tutto il campo; chi ne ha addosso ([dove, quanto è alto, quanti,
## è un élite, è a terra]); chi è stato punto adesso (HordeQuills).
signal quills_told(monster: int, count: int)
signal quills_shown(marks: Array[Array])
signal quills_stung(spots: PackedVector2Array)
## Infilzati: questi due sono attaccati. Attira fulmini: la saetta in più è caduta in at.
signal skewered(a: Vector2, b: Vector2)
signal rod_struck(at: Vector2, attack: AttackInfo)
## Feast ha preso nemici già a terra: torna share della vita massima al mostro
## source o al domatore, a chi sta peggio, o a tutti e due (CombatSystem.on_fallen_fed).
signal fallen_fed(source: int, share: float, both: bool)
## Un colpo ha raccolto qualcosa da chi ha preso (Stampede, Taproot, Bloodletting): gain è
## quanto vale adesso, reap.given quanto in tutto il lancio.
signal reaped(source: int, reap: AttackInfo.Reap, gain: float)
## Dei nemici all'amo (l'esca della tartaruga, passo M15; lo erano già prima
## del colpo) hanno preso il danno di una tecnica: quanti, chi l'ha lanciata e
## quale (quella in campo della squadra). Serve all'obiettivo "all'amo morsi
## da Clamp Down" (il sistema Mosse guarda quale tecnica).
signal hooked_struck(count: int, source: int, technique: TechniqueData)
## Una tecnica di source ha colpito un nemico che era già a terra (solo per chi ha Rimbalzo).
signal downed_struck(source: int, technique: TechniqueData)
## Dei nemici hanno preso il colpo di lancio di una tecnica (quello che può
## far reagire, non il danno che l'area continua a fare dopo): quanti, chi
## l'ha lanciata e quale (quella in campo della squadra). Contano anche i
## nemici presi dai salti della catena (Forked Lightning) e i colpi che non
## fanno reagire ma lo chiedono (AttackInfo.counts_struck: i fulmini di
## Stormcatcher). Serve alla passiva Scavo rapido della talpa (Trivella) e
## alla batteria del lemure. Con technique vuota: un attacco base che lo
## chiede (counts_struck: la stoccata del furetto, che accende l'ardore).
## Anche i colpi che volano, se lo chiedono (hit_first_enemy, un nemico per
## colpo): gli aghi della Raffica e di Needlestorm, per il battito del colibrì.
signal enemies_struck(count: int, source: int, technique: TechniqueData)
## Un colpo dei frutti (attack.trace) ha toccato qualcuno: dove stavano.
signal fruit_struck(attack: AttackInfo, places: PackedVector2Array)
## Il danno che avanzava è passato da un nemico caduto al vicino.
signal damage_spilled(from: Vector2, to: Vector2, attack: AttackInfo)
## Quello che i frutti tengono attaccato ai nemici: cosa (0 un seme, 1 una bocca), dove, da quanto, di
## quale attacco (FruitShots.Volley).
signal clinging_changed(kinds: PackedByteArray, places: PackedVector2Array, ages: PackedFloat32Array, volleys: Array[RefCounted])
## Un seme si apre in place, addosso al nemico bearer (il suo _uid), che i suoi colpi non riprendono.
signal seed_bloomed(volley: RefCounted, place: Vector2, bearer: int)
## Un morso ha succhiato damage di vita: al mostro ne torna amount, al più most della sua vita al secondo.
signal fruit_drained(monster: int, amount: float, most: float)
## Dove sono caduti i colpi di una mossa che ne dà uno a testa (HordePicks).
signal picks_struck(points: PackedVector2Array, attack: AttackInfo)
## Passo M26. Il colpo di lancio di una tecnica ha preso dei nemici carichi
## (la loro scarica è scattata): quanti, chi l'ha lanciata e quale (quella in
## campo della squadra). Serve al Finale di Skybolt (si ricarica subito).
## Bayonet Charge: lo scatto del mostro source si è fermato addosso a un élite, in at.
signal charge_stopped(source: int, at: Vector2)
## Un incastro è scattato (di che stato, e su chi).
signal interlock_worked(state: TypeData.ElementState, positions: PackedVector2Array)
## Le reazioni che farebbe la mossa guardata nel Focus (vuoto = nessuna).
signal reaction_hints_told(hints: Array[HordeHints.Hint])
## La mira ha chiesto quanti nemici hanno ogni stato (per TypeData.ElementState).
signal aim_states_told(counts: PackedInt32Array)
## Vicino a chi si sta curando ci sono tanti indeboliti: source cura who (-1 = il domatore).
signal weak_found(source: int, who: int, count: float, power: float)
## Boulder Toss: nel mezzo c'era uno sbilanciato, e il masso di quel colpo rotola avanti da at.
signal boulder_rolled(attack: AttackInfo, at: Vector2)
## Jump Start: dove erano i carichi a cui è stata presa la carica.
signal charges_taken(spots: PackedVector2Array)
## Chomp: il mostro source lascia questo stato coi suoi attacchi base (null = ha finito).
signal chewing_changed(source: int, element: TypeData)
## Scapegoat: dove sono adesso i capri espiatori.
signal baits_changed(spots: PackedVector2Array)
## Il presagio della falena: quanti ne ha messi un colpo, quanti si sono avverati e dove, e
## quanti nemici ne hanno uno adesso.
signal omens_placed(count: int, source: int)
signal omens_fulfilled(count: int, spots: PackedVector2Array, source: int)
signal omens_changed(enemies: int)
## Chi brucia adesso, e quanto è cresciuto il suo fuoco (in passi). Solo se qualcuno lo ha
## chiesto (on_burning_wanted).
signal burning_told(positions: PackedVector2Array, heats: PackedFloat32Array)
## Heatseeker: la mossa technique del mostro source ha spento count nemici.
signal burns_drunk(count: int, source: int, technique: TechniqueData)
## Goloso: la mossa technique del mostro source ha tolto uno stato a qualcuno.
signal state_eaten(source: int, technique: TechniqueData)
## Il mostro source ha fatto count volte deed: il nome è quello di un'impresa (StageData.Feat)
## o di un obiettivo (MoveEntry.Goal).
signal deed_done(deed: StringName, count: int, source: int)
## Una mossa di source ha lasciato un seme della criniera su un nemico (HordeSeeds).
signal seed_sown(source: int)
## Dove sono i denti di leone, e per quanti secondi ancora: ogni volta che cambia qualcosa.
signal flowers_told(points: PackedVector2Array, lasting: PackedFloat32Array, seeds: SeedData)
## Un dente di leone ha soffiato i suoi semi.
signal flower_blew(at: Vector2, seeds: SeedData)
## Latch On: il mostro source ha preso un nemico (dov'è e quanto è grosso) e lo tiene
## per tanti secondi (la metà se è un élite). Arriva mentre il colpo parte.
signal latched(source: int, at: Vector2, radius: float, seconds: float)
signal charged_struck(count: int, source: int, technique: TechniqueData)
## Passo M26. Un colpo che cerca da sé un nemico carico (Thunderhead con la sua
## Forma, AttackInfo.seek_radius) è caduto in point: sul carico scelto
## (on_charged) o, senza carichi, dove l'aveva mandato chi l'ha chiesto. Serve
## a chi lo disegna (il combattimento).
## I cristalli conficcati in un nemico che cade (Crystal Shower) sono scoppiati.
signal lodged_burst(point: Vector2, attack: AttackInfo)
signal seek_landed(point: Vector2, on_charged: bool, attack: AttackInfo)
## I nemici appena mandati a terra, per chi ne disegna l'effetto: dove sono,
## quanto sono alti (unità) e per quanti secondi di gioco restano giù.
signal enemies_fell(positions: PackedVector2Array, heights: PackedFloat32Array, seconds: float)
## I nemici appena eliminati: dove erano, quanto erano alti e il colore del
## loro primo elemento.
signal enemies_died(positions: PackedVector2Array, heights: PackedFloat32Array, colors: PackedColorArray)
## Élite (fase 3). Un élite vive negli array come gli altri nemici; gli altri
## sistemi lo sanno da questi segnali, senza funzioni di domanda.
## È arrivato un élite: il suo numero (resta lo stesso finché vive), che
## creatura è e dove è nato (x = X, y = Z).
signal elite_spawned(id: int, kind: EnemyData, position: Vector2)
## A ogni frame, finché c'è almeno un élite vivo (e una volta con elenchi
## vuoti quando non ce n'è più): per ognuno il numero, dove sta, vita e vita
## massima, colpi di Squilibrio presi e quanti ne servono, se è a terra (1),
## quanto è alto il suo disegno (unità, per la barra sopra di lui) e se è
## stordito, terrorizzato o confuso (1: come a terra, non lancia i suoi colpi).
signal elites_changed(ids: PackedInt32Array, positions: PackedVector2Array, hps: PackedFloat32Array, max_hps: PackedFloat32Array, staggers: PackedInt32Array, stagger_maxes: PackedInt32Array, downed: PackedByteArray, heights: PackedFloat32Array, held: PackedByteArray)
## Insieme a elites_changed: per ogni élite vivo quanto vale il danno che fa
## al domatore coi suoi colpi, per i suoi stati (corrotto: di più; indebolito:
## di meno; 1 = come sempre).
signal elites_dealt_changed(ids: PackedInt32Array, multipliers: PackedFloat32Array)
## Un élite è andato a terra (lo Squilibrio era pieno): ricarica il Focus e,
## al Cacciatore, l'All-Out. Non conta in enemies_knocked_down.
signal elite_knocked_down(id: int, position: Vector2)
## Vita dei mostri (passo V4): il mostro "source" ha tolto "amount" di vita
## all'élite "id" (colpi, aree, danno nel tempo: tutto ciò che ha un autore).
## Lo ascolta EliteAttacks, per mirare il mostro che gli ha fatto più danno.
signal elite_damaged_by(id: int, source: int, amount: float)
## Un élite è stato sconfitto (vita a 0): il suo numero, dov'è (x = X, y = Z),
## che creatura è, chi gli ha dato il colpo finale (lo slot del mostro, o una
## delle costanti SOURCE_ di AttackInfo) e per quanti secondi di gioco resta a
## terra prima di sparire. Una volta sola per élite. Lì arriverà il patto.
## Ricarica il Focus; l'esperienza invece arriva con enemies_defeated_by, come
## per tutti i nemici (una volta sola anche lì).
signal elite_defeated(id: int, position: Vector2, kind: EnemyData, source: int, seconds: float)
## L'élite sconfitto è sparito (con lo sbuffo, come i comuni). Una volta sola.
signal elite_removed(id: int, position: Vector2)
## Patto fatto: l'élite sconfitto id ha finito di purificarsi (la corruzione è
## svanita, è tornato carino) ed è sparito in una luce, in position (il centro
## del corpo sdraiato, alto height). Arriva subito prima del suo elite_removed.
signal elite_purified(id: int, position: Vector2, height: float)
## L'élite battuto torna piccolo (return_config; li ascolta EliteReturn). È caduto:
## to_stage = lo stadio a cui scende (da 0), feet = dove poggia, center = dov'è il corpo steso,
## side = il lato del suo disegno.
signal elite_returning(id: int, kind: EnemyData, to_stage: int, feet: Vector2, center: Vector2, side: float, looks_right: bool)
## Da qui l'orda non lo disegna più.
signal elite_body_left(id: int)
## È piccolo, in piedi in position, e il tempo del patto comincia.
signal elite_returned(id: int, position: Vector2, height: float)
## Come sta in questo fotogramma ogni élite che ha un corpo con le ossa (li ascolta EliteBones), e quanti
## secondi di gioco sono passati. Chi riceve legge subito: le pose si riusano.
signal elite_poses_told(poses: Dictionary[int, ElitePose], seconds: float)
## È cambiato un numero dell'aspetto di tutti i nemici (luci vicine, raffica, bordo): vale anche per quei corpi.
signal look_changed(named: StringName, value: Variant)
## A ogni frame, finché c'è almeno un élite sconfitto a terra (e una volta con
## elenchi vuoti quando non ce n'è più): numero, dove sta il suo corpo
## sdraiato, quanto è alto e quanti secondi di gioco gli restano (su quanti).
signal defeated_elites_changed(ids: PackedInt32Array, positions: PackedVector2Array, heights: PackedFloat32Array, seconds_left: PackedFloat32Array, seconds_total: PackedFloat32Array)
signal threat_updated(has_enemies: bool, nearest_to_tamer: Vector2, side_counts: PackedInt32Array, strongest_on_screen: Vector2, densest_on_screen: Vector2)
## Minimappa a radar (2026-12-21): dove sono i nemici comuni (non gli élite)
## entro radar.radius dal domatore, che sta in center. Parte ogni
## radar.interval secondi veri, e solo se all'orda è dato il campo radar.
signal radar_changed(center: Vector2, positions: PackedVector2Array)
## La risposta a hunters_changed della squadra (la fame del tasso, passo
## M17): per ogni mostro che insegue (hunters, come li ha mandati la squadra)
## dov'è il nemico vivo non corrotto (lo stato) più vicino a lui, dovunque
## (NO_ENEMY = nessuno). Parte a ogni frame finché qualcuno insegue.
signal hunt_targets_changed(hunters: PackedInt32Array, targets: PackedVector2Array)

## Chi manca dai rovi da più di tanto ci rientra da capo.
const WALK_GAP_SECONDS: float = 0.25
## Chi non prende lo scatto di un'area da più di così non ci è più dentro.
const WOUND_FRESH_SECONDS: float = 0.7
## Numeri per nemico nel buffer del MultiMesh: 12 di posizione/forma, 4 di
## colore (primo tipo) e 4 di dato extra (colore della fascia, secondo tipo).
const STRIDE: int = 20
## A che altezza sta il protagonista della raffica (il corpo del mostro), per
## decidere chi gli sta davanti.
const FOCUS_HEIGHT: float = 0.5
## Un nemico "tocca" il domatore se è entro questa distanza dal suo bordo.
const CONTACT_TOLERANCE: float = 0.05
## Risposta di nearest_enemy_position() quando non c'è nessun nemico a tiro.
const NO_ENEMY: Vector2 = Vector2(INF, INF)
## Quanto schiarisce un nemico dentro l'area mirata (0 = niente, 1 = bianco):
## poco se il colpo è normale, molto se prende la sua debolezza.
const AIM_HIGHLIGHT: float = 0.35
const AIM_HIGHLIGHT_WEAK: float = 0.9
const AIM_HIGHLIGHT_RESIST: float = 0.12
## I nemici mirati lampeggiano: la schiaritura scende fino a questa quota e
## risale, tante volte al secondo (tempo reale, come tutta l'anteprima).
const AIM_PULSE_LOW: float = 0.35
const AIM_PULSE_HZ: float = 2.5
## Stati di un nemico.
const STATE_NORMAL: int = 0
## Quanto lontano da chi lo tira si ferma il nemico (Risucchio).
const TUG_ROOM: float = 0.9
const STATE_DOWNED: int = 1
## Come è morto un nemico (enemies_defeated_by): un colpo (anche le aree a
## terra, la catena e l'All-Out), una reazione, il danno nel tempo.
const KILL_HIT: int = 0
const KILL_REACTION: int = 1
const KILL_OVER_TIME: int = 2
## Uno stato: la scarica del carico, o il colpo di un nemico confuso.
const KILL_STATE: int = 3
## Un nemico a terra è disegnato schiacciato e più scuro.
const DOWNED_SQUASH: float = 0.45
const DOWNED_DIM: float = 0.55
## Uno sprite a terra è sdraiato sul fianco: di quanto va alzato, in quota
## della sua altezza, perché non affondi nel terreno.
const LYING_LIFT: float = 0.5
## Quanto è alto, in quota del suo riquadro, il corpo di uno sprite sdraiato
## (serve al segno sopra l'élite sconfitto).
const LYING_HEIGHT: float = 0.6
## Quante volte al massimo si aggiusta il posto di chi si stende accanto a un ostacolo.
const LYING_TRIES: int = 4
## Stati a tempo, che si sommano tra loro e a quello sopra: un bit ciascuno.
## Uno per elemento (DESIGN.md, "Stati"), più stordito e terrorizzato delle
## mosse di controllo.
## Rallentato (Acqua): si muove più piano.
const STATUS_SLOW: int = 1
## Stordito: fermo, non attacca.
const STATUS_STUN: int = 2
## Armatura rotta (Metallo): prende più danno da tutti (Can Opener, reazione Ruggine).
const STATUS_ARMOR_BROKEN: int = 4
## Bruciatura che cresce (Fuoco): danno nel tempo (anche reazione Arroventato).
const STATUS_BURN: int = 8
## Sbilanciato (Terra): il prossimo colpo di tecnica lo manda a terra.
const STATUS_UNBALANCED: int = 16
## Terrorizzato: scappa dal domatore (e dal punto da cui fuggire) e non attacca.
const STATUS_TERROR: int = 32
## Indebolito (Natura): fa meno danno al domatore.
const STATUS_WEAKENED: int = 64
## Confuso (Aria): colpisce chi ha vicino, anche gli altri nemici.
const STATUS_CONFUSED: int = 128
## Carico (Fulmine): il prossimo colpo che lo prende fa scattare la scarica.
const STATUS_CHARGED: int = 256
## Corrotto (Corruzione): prende più danno dalla squadra, ne fa di più al domatore.
const STATUS_CORRUPTED: int = 512
## All'amo (l'esca della tartaruga, passo M15; non è lo stato di un
## elemento): lo mettono Bear Trap e la Luce esca; Clamp Down e Bear Trap fanno
## più danno su chi lo è (AttackInfo.hooked_multiplier).
const STATUS_HOOKED: int = 1024
## Quanti bit di stato ci sono (lo shader li legge tutti).
const STATUS_BITS: int = 11
## Gli otto stati degli elementi (Wind Shear li conta).
const ELEMENT_BITS: PackedInt32Array = [STATUS_SLOW, STATUS_ARMOR_BROKEN, STATUS_BURN, STATUS_UNBALANCED, STATUS_WEAKENED, STATUS_CONFUSED, STATUS_CHARGED, STATUS_CORRUPTED]
## Gli stati che durano a tempo (Evil Eye li allunga).
const TIMED_BITS: PackedInt32Array = [STATUS_SLOW, STATUS_STUN, STATUS_ARMOR_BROKEN, STATUS_BURN, STATUS_UNBALANCED, STATUS_TERROR, STATUS_WEAKENED, STATUS_CONFUSED, STATUS_CHARGED, STATUS_CORRUPTED]
## Bayonet Charge: quanto spazio lascia fra sé e l'élite su cui si ferma.
const SKEWER_GAP: float = 0.3
## Per quanto si sente ancora il vento di Headwind dopo l'ultima folata (ne arriva una ogni BURN_TICK).
const WIND_HOLD_SECONDS: float = 0.4
## Il dato che dice allo shader stati e segno: stati nei primi undici bit,
## segno (0 = nessuno, poi il numero dell'elemento) nei successivi, il tutto
## diviso per questo numero.
const LOOK_CODE_SCALE: float = 32768.0
const LOOK_MARK_STEP: int = 2048
## Chi è diventato di pietra: si aggiunge al numero degli elementi, sopra i presagi (fino a 63).
const STONE_LOOK: float = 64.0
## Lo stesso per chi ha un seme del leone.
const SEED_LOOK: float = 128.0
## Posti nella tabella delle reazioni: "nessun elemento" più gli 8 elementi.
const ELEMENT_SLOTS: int = 9
## Quando reagiscono in tanti insieme, gli effetti ad area (i vicini, gli
## scoppi della Detonazione) partono al massimo da questo numero di nemici.
const MAX_REACTION_SOURCES: int = 12
## Velocità, in unità al secondo, con cui un nemico respinto percorre la spinta.
const KNOCKBACK_SPEED: float = 18.0
## Nemici con uno sprite: il colore d'istanza non è un colore ma una tinta di
## partenza grigia (SPRITE_TINT). Scurirla vuol dire "a terra", schiarirla verso
## il bianco vuol dire "evidenziato in mira": lo shader legge di quanto è
## cambiata. L'alfa dice quale sprite della pila usare (1 = nessuno, disco).
const SPRITE_TINT: float = 0.5
const SPRITE_LAYER_STEP: float = 1.0 / 256.0
const MAX_SPRITE_LAYERS: int = 255
## Gli sprite guardano verso dove va il nemico: la direzione cambia solo se si
## muove in orizzontale più veloce di così (unità al secondo).
const FACING_MIN_SPEED: float = 0.1
## Animazione: lo shader riceve lampo e cammino in un numero solo. La parte
## intera contiene il lampo e il gonfiarsi di chi colpisce (ognuno in
## FLASH_STEPS gradini, il secondo moltiplicato per POP_SHIFT), i decimali
## sono il cammino.
const FLASH_STEPS: float = 15.0
const POP_SHIFT: float = 16.0
const MOVE_BLEND_MAX: float = 0.99
## I numeri dell'animazione che gli shader di ombre e sagome devono avere uguali a
## quello degli sprite (shaders/enemy_anim.gdshaderinc), più la pila degli sprite.
const POSE_PARAMETERS: Array[StringName] = [
	&"attack_pop_amount", &"breath_amount", &"breath_seconds", &"hop_length", &"hop_height", &"hop_stretch",
	&"hit_squash", &"lunge_distance", &"attack_lean", &"recoil_distance", &"hit_lean", &"run_lean",
	&"landing_squash", &"hit_shake", &"float_height", &"float_bob", &"float_bob_seconds", &"layer_floats",
	&"sprites",
]
## Attacco: lo scatto arriva in fondo dopo questa quota del tempo, poi torna piano.
const STRIKE_PEAK: float = 0.25

@export var config: HordeConfig
@export var enemy_types: Array[EnemyData] = []
@export var tamer_data: TamerData
@export var arena: ArenaConfig
## Le colline (vuoto = tutto piatto): i nemici li alza lo shader, i conti restano in piano.
@export var terrain: TerrainData
## La forma della mappa: l'orda resta dentro la linea su cui ci si ferma e fuori dagli
## ostacoli (vuoto = il quadrato dell'arena; senza linea il quadrato, e gli ostacoli valgono).
@export var map_shape: MapShape
## L'aspetto della mappa: i nemici che lei copre si vedono come sagoma viola con gli occhi rossi
## (vuoto = niente sagome). Vuole anche map_shape.
@export var map_look: MapLook
## I proiettili dei mostri: quanto sono grossi, per sapere se un colpo fermato da una roccia tocca
## lo stesso il nemico (serve solo con map_shape).
@export var projectile_config: ProjectileConfig
@export var camera_config: CameraConfig
## Numeri della minimappa: se c'è, l'orda manda radar_changed. Vuoto: niente.
@export var radar: MinimapConfig
## La regola dei tipi: chi batte chi e quanto vale un colpo sulla debolezza.
@export var type_chart: TypeChart
## Le regole del knockdown.
@export var combat_config: CombatConfig
## Come si muovono gli sprite (respiro, molleggio, lampo). Senza, restano fermi.
@export var anim_config: SpriteAnimConfig
## I numeri fissi degli stati (bruciatura che cresce, confuso, carico,
## corrotto, terrore). Senza, gli stati restano senza i loro effetti in più.
@export var states_config: EnemyStatesConfig
## Gli incastri fra stati e tipi di mossa (data/config/interlocks.tres). Vuoto = spenti.
@export var interlocks_config: InterlockConfig
## Se far nascere subito i nemici iniziali di HordeConfig. Nella scena di gioco
## è spento, perché ci pensano le ondate della run.
@export var spawn_initial: bool = true

## Ombre a terra e luce degli effetti sugli sprite. Senza, niente ombre.
@export var shade_config: SpriteShadeConfig
## La corruzione: i nemici con uno sprite diventano sagome viola con gli occhi
## rossi (shaders/corruption.gdshaderinc). Senza, gli sprite restano come sono.
@export var corruption: CorruptionConfig
## L'élite battuto torna piccolo e aspetta (vuoto = resta steso com'è, e cambia solo col patto).
@export var return_config: EliteReturnConfig

@onready var _sprites: MultiMeshInstance3D = %Sprites

# Dati dei nemici: l'indice i è lo stesso nemico in tutti gli array.
var _pos: PackedVector2Array = PackedVector2Array()  # x = X del mondo, y = Z del mondo
var _vel: PackedVector2Array = PackedVector2Array()
var _hp: PackedFloat32Array = PackedFloat32Array()
var _type: PackedInt32Array = PackedInt32Array()
var _state: PackedByteArray = PackedByteArray()
var _speed: PackedFloat32Array = PackedFloat32Array()
var _radius: PackedFloat32Array = PackedFloat32Array()
# Colpi al domatore: danno, secondi tra due colpi, attesa prima del primo,
# secondi che mancano al prossimo, e quanto resta del gonfiarsi di chi ha colpito.
var _attack_damage: PackedFloat32Array = PackedFloat32Array()
var _attack_interval: PackedFloat32Array = PackedFloat32Array()
var _attack_windup: PackedFloat32Array = PackedFloat32Array()
var _attack_timer: PackedFloat32Array = PackedFloat32Array()
var _pop_left: PackedFloat32Array = PackedFloat32Array()
var _down_left: PackedFloat32Array = PackedFloat32Array()  # secondi di gioco ancora a terra
var _knock: PackedVector2Array = PackedVector2Array()  # strada che resta da fare a chi è stato respinto
var _status: PackedInt32Array = PackedInt32Array()  # somma dei bit STATUS_ attivi
var _facing_right: PackedByteArray = PackedByteArray()  # 1 se il nemico guarda a destra
var _flash_left: PackedFloat32Array = PackedFloat32Array()  # secondi di gioco di lampo bianco che restano
var _move_blend: PackedFloat32Array = PackedFloat32Array()  # 0 = fermo, 1 = in cammino (per l'animazione)
var _down_age: PackedFloat32Array = PackedFloat32Array()  # secondi di gioco da quando è caduto
var _rise_left: PackedFloat32Array = PackedFloat32Array()  # secondi di gioco che restano per rialzarsi
var _fall_right: PackedByteArray = PackedByteArray()  # 1 se è caduto verso destra
var _slow_left: PackedFloat32Array = PackedFloat32Array()  # secondi di gioco ancora rallentato
var _slow_factor: PackedFloat32Array = PackedFloat32Array()  # quota di velocità che gli resta
var _slow_source: PackedInt32Array = PackedInt32Array()  # chi l'ha rallentato per ultimo (Radici profonde)
var _stun_left: PackedFloat32Array = PackedFloat32Array()  # secondi di gioco ancora stordito
var _stone: PackedByteArray = PackedByteArray()  # 1 = lo stordito è diventato di pietra (Gatekeeper)
# Il segno: l'elemento dell'ultimo colpo preso (0 = nessuno, poi il numero
# dell'elemento nella tabella, da 1), e per quanti secondi di gioco resta.
var _mark: PackedByteArray = PackedByteArray()
var _mark_left: PackedFloat32Array = PackedFloat32Array()
var _armor_left: PackedFloat32Array = PackedFloat32Array()  # secondi di gioco con l'armatura rotta
var _armor_bonus: PackedFloat32Array = PackedFloat32Array()  # quanto danno in più prende (0.25 = +25%)
var _burn_left: PackedFloat32Array = PackedFloat32Array()  # secondi di gioco di danno nel tempo
var _burn_dps: PackedFloat32Array = PackedFloat32Array()
var _burn_steps: PackedByteArray = PackedByteArray()  # quante volte è cresciuta la bruciatura
var _terror_left: PackedFloat32Array = PackedFloat32Array()  # secondi di gioco ancora terrorizzato
# Chi ha messo la bruciatura (l'ultimo che l'ha messa o rinnovata): il colpo
# finale del danno nel tempo è suo.
var _burn_source: PackedInt32Array = PackedInt32Array()
var _burn_technique: Array[TechniqueData] = []
var _unbalance_left: PackedFloat32Array = PackedFloat32Array()  # secondi di gioco ancora sbilanciato
var _unbalance_falls: PackedByteArray = PackedByteArray()  # quante volte ancora lo fa cadere (Upheaval: 3)
var _fall_held: PackedByteArray = PackedByteArray()  # 1 se questa caduta è già stata allungata (Sinkhole)
# I cristalli conficcati (Crystal Shower): quanti, per quanto, e di che colpo.
var _lodged: PackedByteArray = PackedByteArray()
var _lodge_left: PackedFloat32Array = PackedFloat32Array()
var _lodge_hit: Array[AttackInfo] = []
var _weaken_left: PackedFloat32Array = PackedFloat32Array()  # secondi di gioco ancora indebolito
var _weaken_factor: PackedFloat32Array = PackedFloat32Array()  # quota del danno al domatore che gli resta
var _thorn_source: PackedInt32Array = PackedInt32Array()  # chi l'ha punto coi suoi rovi per ultimo (Radici profonde)
var _thorn_time: PackedFloat32Array = PackedFloat32Array()  # quando (secondi di gioco, come _anim_time)
var _struck_tamer_at: PackedFloat32Array = PackedFloat32Array()  # Passo M21: quando ha colpito il domatore l'ultima volta (come _anim_time)
# Confuso: secondi che restano, chi l'ha confuso (suo il colpo finale di chi
# muore per i suoi colpi), chi sta colpendo (il nemico, -1 = il domatore) e
# dov'era quel nemico al frame prima (NO_ENEMY = va verso il domatore).
var _confuse_left: PackedFloat32Array = PackedFloat32Array()
var _confuse_source: PackedInt32Array = PackedInt32Array()
var _confuse_victim: PackedInt32Array = PackedInt32Array()
var _confuse_target: PackedVector2Array = PackedVector2Array()
# Carico: secondi che restano, e chi l'ha caricato (sua la scarica).
var _charge_power: PackedFloat32Array = PackedFloat32Array()  # Affinità di chi l'ha caricato (1 = media)
var _corrupt_power: PackedFloat32Array = PackedFloat32Array()  # e di chi l'ha corrotto
var _mark_power: PackedFloat32Array = PackedFloat32Array()  # e di chi ha lasciato il segno, per le reazioni
var _react_power: PackedFloat32Array = PackedFloat32Array()  # la forza della Mutazione o del Proiettile vivo
# Quante reazioni fa ancora il segno, quanto vale la prossima (la prima 1, poi
# metà), quanto valeva quella appena scattata, e l'ultima pioggia che l'ha bagnato.
var _mark_uses: PackedByteArray = PackedByteArray()
var _mark_worth: PackedFloat32Array = PackedFloat32Array()
var _spent_worth: PackedFloat32Array = PackedFloat32Array()
var _mark_once: PackedInt32Array = PackedInt32Array()
var _state_once: PackedInt32Array = PackedInt32Array()
var _locks: HordeInterlocks  # gli incastri (null = spenti)
var _mixed: HordeMixed  # le mosse a due scheletri
var _fruits: HordeFruits  # quello che i frutti lasciano addosso
var _omens: HordeOmens  # il presagio della falena
var _boned: HordeBones  # gli élite con le ossa
var _heat: HordeHeat  # il fuoco che cerca e beve lo scarabeo
var _sowing: HordeSeeds  # i semi e i fiori del leone
var _notes: HordeNotes  # le passive e le imprese del secondo gruppo di mostri nuovi
var _crowd: HordeCrowd  # il quarto gruppo: sfiorati, stati portati dal vento, Hoist
var _ash: HordeAsh  # la cenere dell'upupa
var _scent: HordeScent  # la preda della formica
var _cocoons: HordeCocoons  # la seta del bruco di ferro
var _trophies: HordeTrophies  # gli élite marcati e le ossa del gipeto
var _frogs: HordeCalm  # il ciclone, il sonno e l'acqua cheta della rana
var _chase: HordeChase  # l'inseguimento e lo sgambetto del ghepardo
var _rivals: HordeRivals  # gli incontri del grillo
var _bubbles: HordeBubbles  # le bolle della canocchia
var _stones: HordeStones  # i sassi del casuario
var _heads: HordeHeads  # la testa finta del diavolo spinoso
var _kids: HordeKids  # i figli del cactus
var _wakes: HordeWakes  # le scie del calamaro volante
var _wires: HordeWires  # i fili della rana pescatrice
var _scrapes: HordeScrapes  # le scaglie grattate dal chitone
var _holes: HordeHoles  # i fori della vespa
var _ties: HordeTies  # i nemici legati dalla planaria
var _pouch: HordePouch  # gli stati in gola alla fregata
var _bell: HordeBell  # la campana del ragno palombaro
var _tides: HordeTide  # la marea della megattera
var _pearls: HordePearl  # la perla del serpente delle correnti
var _hopper: HordeHopper  # i rimbalzi del ratto canguro
var _mouths: HordeMouths  # le bocche della stella canestro
var _poles: HordePoles  # i più e i meno del geco
var _castles: HordeCastle  # il castello del granchio, e le righe nella sabbia
var _riders: HordeRiders  # quello che le mosse portano per le passive dei compagni
var _balloon: HordeBalloon  # i rimbalzi del pesce palla
var _wiles: HordeWiles  # il sesto gruppo: ingannati, abbagliati, richiami e specchi
var _flings: HordeFlings  # gli ingannati che Empty Nest butta fuori
var _shoal: HordeShoal  # il banco del martin pescatore
var _quills: HordeQuills  # gli aculei dell'istrice
# Breccia: il colpo che si sta dando vale come su una debolezza; e se l'ultimo l'ha trovata.
var _breached: bool = false
var _at_weak: bool = false
var _hints: HordeHints  # le reazioni della mossa guardata (null finché non se ne guarda una)
# L'ultimo nemico colpito e gli stati che aveva prima del colpo.
var _struck_last: int = -1
var _struck_before: int = 0
# Il vento di Headwind: secondi che restano, da che parte soffia, quanto rallenta.
var _wind_left: PackedFloat32Array = PackedFloat32Array()
var _wind_way: PackedVector2Array = PackedVector2Array()
var _wind_slow: PackedFloat32Array = PackedFloat32Array()
# Quanto fa in più il colpo per quanti ne prende insieme (Dust Devil).
var _crowd_now: float = 1.0
# I rovi (Bramble Patch): dov'era e quando all'ultimo sguardo, e la strada che
# deve ancora pagare.
var _walk_from: PackedVector2Array = PackedVector2Array()
var _walk_time: PackedFloat32Array = PackedFloat32Array()
# La ferita aperta di chi è dentro un'area che fa danno: quanto al secondo, di che
# elemento, quando l'ultima volta (Rend la riapre).
var _wound_dps: PackedFloat32Array = PackedFloat32Array()
var _wound_bit: PackedInt32Array = PackedInt32Array()
var _wound_time: PackedFloat32Array = PackedFloat32Array()
# Il colpo in corso non sente la resistenza (Eye Beam).
var _full_damage: bool = false
var _walked: PackedFloat32Array = PackedFloat32Array()
var _charge_left: PackedFloat32Array = PackedFloat32Array()
var _charge_count: PackedInt32Array = PackedInt32Array()  # quante scariche ha ancora
var _charge_source: PackedInt32Array = PackedInt32Array()
var _charge_technique: Array[TechniqueData] = []
# Stuzzica: il colpo che gli ha messo lo stato che passerà cadendo (null = nessuno).
var _pass_attack: Array[AttackInfo] = []
# Chi è appena caduto passandolo: [punto, colpo].
var _passes: Array = []
var _corrupt_left: PackedFloat32Array = PackedFloat32Array()  # secondi di gioco ancora corrotto
var _pin_left: PackedFloat32Array = PackedFloat32Array()  # secondi di gioco ancora inchiodato (tagliola)
var _hook_left: PackedFloat32Array = PackedFloat32Array()  # secondi di gioco ancora all'amo (esca della tartaruga)
var _prey_hits: PackedByteArray = PackedByteArray()  # colpi presi da chi ha Preda (fino al suo limite)
var _stagger: PackedByteArray = PackedByteArray()  # colpi di Squilibrio presi (élite)
var _elite_id: PackedInt32Array = PackedInt32Array()  # numero dell'élite, -1 per i nemici comuni
# Un élite sconfitto resta negli array con vita 0, sdraiato, per questi secondi
# di gioco (vedi _begin_defeat): nessuno lo colpisce, lo mira o lo urta.
var _defeat_left: PackedFloat32Array = PackedFloat32Array()
# 1 = élite sconfitto col patto fatto: si sta purificando (_defeat_left conta
# i secondi che restano della purificazione) e poi sparisce in una luce.
var _purifying: PackedByteArray = PackedByteArray()
# L'élite battuto che torna piccolo: a che punto è, e quanto manca al prossimo.
enum Return { NONE, FALLING, HOLDING, CHANGING, DONE }
var _return: PackedByteArray = PackedByteArray()
var _return_left: PackedFloat32Array = PackedFloat32Array()
# A che stadio si ferma chi col patto arriva già cresciuto (da 0).
var _return_stage: Dictionary[int, int] = {}
# Dove si rimette in piedi: il centro del corpo steso, a caduta finita.
var _return_spots: Dictionary[int, Vector2] = {}
# Da annunciare alla fine del fotogramma, in ordine: [segnale, argomenti...].
var _return_news: Array[Array] = []
# Chi è caduto dove non può stare è già nel posto giusto, ma il disegno ci scivola (_bring_down):
# da dove (x e z dai piedi, y quanto è alto), e i secondi di gioco che mancano.
var _slide_from: PackedVector3Array = PackedVector3Array()
var _slide_left: PackedFloat32Array = PackedFloat32Array()
# Quanti nemici ha terrorizzato il colpo che si sta applicando (vedi _strike).
var _terrified_now: int = 0
# Quanti nemici ha stordito il colpo in corso (Acqua viva).
var _stunned_now: int = 0
# Quanti nemici hanno preso i salti della catena del colpo in corso (vedi _chain).
var _chained_now: int = 0
# Quanti nemici il colpo in corso ha rallentato, corrotto, confuso, caricato
# e preso in una tagliola, e su quanti ha fatto crescere la bruciatura
# (obiettivi delle mosse, vedi _report_goal_counts).
var _slowed_now: int = 0
var _corrupted_now: int = 0
var _confused_now: int = 0
var _charged_now: int = 0
var _trapped_now: int = 0
var _burns_grown_now: int = 0
# Il colpo in corso (Flare): ha preso chi bruciava, e l'ha finito.
var _burning_struck: bool = false
var _burning_killed: bool = false
# Quanti nemici già a terra ha preso il colpo in corso (Feast).
var _fallen_struck: int = 0
# Quanti ne ha raccolti il colpo in corso (AttackInfo.reap).
var _reaped_now: int = 0
# Il colpo in corso (Flame Lance): quanti ne ha già attraversati prima di ognuno.
var _pierced_before: Dictionary[int, int] = {}
# Quanti nemici all'amo ha preso il colpo in corso, e con quale tecnica
# (obiettivo "all'amo morsi da Clamp Down", vedi _report_goal_counts).
var _hooked_struck_now: int = 0
var _hooked_struck_technique: TechniqueData
# L'area che tirava ogni nemico per ultimo (il suo numero, vedi _pulls):
# ognuno conta una volta sola per gorgo.
var _pulled_serial: PackedInt32Array = PackedInt32Array()
var _cell: PackedInt32Array = PackedInt32Array()
var _push: PackedVector2Array = PackedVector2Array()
# La mappa gli ha tagliato la spinta della folla, o ha ceduto a uno così: nel fotogramma dopo cede
# chi gli sta addosso (vedi HordeConfig.crowd_cut_below). Il numero è per quante file la pressione
# può ancora tornare indietro, 0 = non è segnato; e se ce n'è almeno uno.
var _cut: PackedByteArray = PackedByteArray()
var _any_cut: bool = false
# Accanto a un ostacolo: dov'era ognuno l'ultima volta che si è chiesto alla mappa, e per quale
# genere (0 = mai chiesto). Chi è ancora fermo lì non lo richiede.
var _judged_at: PackedVector2Array = PackedVector2Array()
var _judged_as: PackedByteArray = PackedByteArray()
const JUDGED_WALKS: int = 1
const JUDGED_FLOATS: int = 2
var _step_from: PackedVector2Array = PackedVector2Array()  # dov'era a inizio fotogramma (solo con una mappa che ferma)
var _dist_sq: PackedFloat32Array = PackedFloat32Array()
var _count: int = 0
# I nemici a 0 HP restano al loro posto fino al prossimo giro del ciclo,
# dove vengono tolti tutti insieme: così la griglia resta valida nel frattempo.
var _dead_pending: int = 0
var _defeated_total: int = 0
var _defeated_announced: int = 0  # l'ultimo totale annunciato con enemies_defeated
# Chi sta colpendo adesso: lo mette ogni colpo che arriva (aree, colpi che
# volano, All-Out) e lo leggono uccisioni, reazioni e danno nel tempo messo.
var _hit_source: int = AttackInfo.SOURCE_NONE
var _hit_technique: TechniqueData
var _hit_cause: int = KILL_HIT
# Le uccisioni da annunciare con enemies_defeated_by (stesso ordine).
var _kill_sources: PackedInt32Array = PackedInt32Array()
var _kill_techniques: Array[TechniqueData] = []
var _kill_kinds: Array[EnemyData] = []
var _kill_corrupted: PackedByteArray = PackedByteArray()
var _kill_causes: PackedByteArray = PackedByteArray()
var _kill_positions: PackedVector2Array = PackedVector2Array()

var _grid: SpatialGrid
var _multimesh: MultiMesh
var _buffer: PackedFloat32Array = PackedFloat32Array()
var _quad_basis: Basis = Basis.IDENTITY
# Inclinazione e rotazione della camera: i quad le seguono (la rotazione solo
# nel Focus e nella raffica).
var _view_tilt: float = 0.0
var _view_turn: float = 0.0
# La raffica: quanto sono accesi trasparenza e segni ridotti (0-1) e dove si va.
## Da quanto più avanti del protagonista un nemico lo copre (unità): nella raffica, e nella scena
## dell'evoluzione, dove vale anche per chi gli sta proprio addosso.
const FRONT_GAP: float = 0.3
const STAGE_FRONT_GAP: float = -0.7
const TRIAL_FRONT_GAP: float = 0.25
const TRIAL_CLEAR: float = 0.75
var _burst_amount: float = 0.0
var _burst_target: float = 0.0
var _sim_speed: float = 1.0
var _tamer_pos: Vector2 = Vector2.ZERO
var _field: HordeField = null  # la strada verso il domatore (solo con una mappa che ha ostacoli)
# Per ognuno, da che parte girare (zero = dritto) e quanta strada ha davanti: li riscrive da capo
# il campo a ogni fotogramma, quindi non passano da nascite e morti.
var _arounds: PackedVector2Array = PackedVector2Array()
var _ways: PackedFloat32Array = PackedFloat32Array()
var _radar_left: float = 0.0  # secondi veri al prossimo radar_changed
var _spawn_outline: PackedVector2Array = PackedVector2Array()
var _spawn_center: Vector2 = Vector2.ZERO
# La destra e il basso dello schermo sul terreno: la vista è misurata lungo loro.
var _view_right: Vector2 = Vector2.RIGHT
var _view_down: Vector2 = Vector2.DOWN
# La destra dello schermo in questo momento (anche nel Focus): per specchiarsi.
var _facing_side: Vector2 = Vector2.RIGHT
# Metà larghezza e metà profondità delle zone dei mostri (0 = come lo schermo).
var _zone_half: Vector2 = Vector2.ZERO
var _view_half_width: float = 1.0
var _view_half_depth: float = 1.0
var _side_counts: PackedInt32Array = PackedInt32Array([0, 0, 0, 0])
# Il terreno inquadrato, rispetto al domatore: un trapezio simmetrico.
var _view_top_z: float = 0.0
var _view_bottom_z: float = 0.0
var _view_top_half: float = 0.0
var _view_widening: float = 0.0  # quanto si allarga la metà larghezza per unità di Z
var _on_screen: int = -1

# L'area mirata dal giocatore: i nemici dentro vengono schiariti e contati.
var _aim_active: bool = false
## Un colpo a testa: chi prenderebbe la mossa che si mira (null = tutti quelli nell'area).
var _aim_picks: HordePicks
var _aim_picked: Dictionary[int, bool] = {}
var _aim_needs_repaint: bool = false  # un ultimo giro per rimettere i colori a posto
var _aim_shape: TechniqueData.Shape = TechniqueData.Shape.CIRCLE
var _aim_half_angle: float = 0.0
var _aim_a: Vector2 = Vector2.ZERO
var _aim_direction: Vector2 = Vector2.ZERO
var _aim_length: float = 0.0
var _aim_size: float = 0.0
var _aim_count: int = -1
var _type_colors: PackedColorArray = PackedColorArray()
var _ring_colors: PackedColorArray = PackedColorArray()
# Metà del lato del quad di ogni specie: il raggio per i dischi, metà dello
# sprite per chi ce l'ha.
var _kind_draw_half: PackedFloat32Array = PackedFloat32Array()
var _kind_is_sprite: PackedByteArray = PackedByteArray()  # 1 se la specie ha uno sprite
var _kind_faces_right: PackedByteArray = PackedByteArray()  # 1 se il disegno guarda a destra
var _aim_weak_bit: int = 0
var _aim_weak_count: int = -1
var _aim_resist_count: int = -1
# La mossa mirata non sente la resistenza (Eye Beam).
var _aim_full_damage: bool = false
var _aim_hooked: PackedVector2Array = PackedVector2Array()
var _terrified: PackedVector2Array = PackedVector2Array()
var _aim_mark: int = 0  # il numero dell'elemento della tecnica mirata
var _aim_reaction_count: int = -1

# Debolezze: a ogni tipo del ciclo corrisponde un bit, e per ogni specie di
# nemico c'è la somma dei bit dei tipi a cui è debole. Così, colpo per colpo,
# basta un confronto tra numeri.
var _type_bit: Dictionary = {}
var _bit_color: Dictionary = {}  # dal bit di un elemento al suo colore
# I colpi di questo frame, da comunicare tutti insieme.
var _hit_positions: PackedVector2Array = PackedVector2Array()
# Il colpo più grosso di un mostro fin qui, di chi, e se c'è da dirlo.
var _best_hit: float = 0.0
var _best_source: int = -1
var _best_is_new: bool = false
var _hit_amounts: PackedFloat32Array = PackedFloat32Array()
var _hit_colors: PackedColorArray = PackedColorArray()
var _hit_weak: PackedByteArray = PackedByteArray()
# I caduti e gli eliminati di questo frame, da annunciare alla fine.
var _fell_positions: PackedVector2Array = PackedVector2Array()
var _fell_heights: PackedFloat32Array = PackedFloat32Array()
var _died_positions: PackedVector2Array = PackedVector2Array()
var _died_heights: PackedFloat32Array = PackedFloat32Array()
var _died_colors: PackedColorArray = PackedColorArray()
var _kind_color: PackedColorArray = PackedColorArray()  # colore del primo elemento di ogni specie
var _fall_seconds: float = 0.0
var _rise_seconds: float = 0.0
var _fall_hop: float = 0.0
var _recoil_distance: float = 0.0
var _lunge_distance: float = 0.0
var _kind_weak_bits: PackedInt32Array = PackedInt32Array()
var _kind_resist_bits: PackedInt32Array = PackedInt32Array()
var _kind_max_hp: PackedFloat32Array = PackedFloat32Array()
# Élite: colpi di Squilibrio che servono (0 = va a terra al primo colpo),
# quanta spinta subisce, se è un élite e se fluttua.
var _kind_stagger_hits: PackedInt32Array = PackedInt32Array()
var _kind_knockback: PackedFloat32Array = PackedFloat32Array()
var _kind_is_elite: PackedByteArray = PackedByteArray()
var _kind_floats: PackedByteArray = PackedByteArray()
var _elite_serial: int = 0
var _elites_alive: int = 0
var _lying_elites: int = 0  # élite sconfitti ancora a terra (non contano fra i vivi)
var _elites_shown: bool = false  # se l'ultimo elites_changed aveva qualcuno
var _defeated_shown: bool = false  # se l'ultimo defeated_elites_changed aveva qualcuno
var _kind_defeated_seconds: PackedFloat32Array = PackedFloat32Array()
# Élite sconfitti e spariti in questo frame, da annunciare alla fine.
var _defeat_ids: PackedInt32Array = PackedInt32Array()
var _defeat_positions: PackedVector2Array = PackedVector2Array()
var _defeat_kinds: Array[EnemyData] = []
var _defeat_sources: PackedInt32Array = PackedInt32Array()
var _defeat_seconds: PackedFloat32Array = PackedFloat32Array()
var _removed_ids: PackedInt32Array = PackedInt32Array()
var _removed_positions: PackedVector2Array = PackedVector2Array()
# Élite purificati e spariti in questo frame, da annunciare alla fine.
var _purified_ids: PackedInt32Array = PackedInt32Array()
var _purified_positions: PackedVector2Array = PackedVector2Array()
var _purified_heights: PackedFloat32Array = PackedFloat32Array()
var _float_height: float = 0.0
# Balzi e cariche degli élite (Balzo fiammante, Carica d'acciaio): numero
# dell'élite -> [da, a, secondi di attesa, secondi di viaggio, secondi fatti,
# altezza dell'arco, cosa ha da scavalcare (LeapArc.plan)]. L'élite aspetta fermo la prima
# parte dell'area segnata, poi va fino al punto del colpo e ci arriva quando il colpo parte.
var _elite_moves: Dictionary = {}
## Élite appena arrivati con un balzo o una carica: numero dell'élite ->
## secondi di gioco in cui la folla non li sposta (elite_landing_hold).
var _elite_holds: Dictionary = {}
# Per ogni elemento, le specie che lo hanno come primo elemento: serve alle
# ondate con un elemento dominante. Quelle di stadio 2 o più a parte, perché
# le ondate dicono quanta parte dei nemici deve essere di stadio 2.
var _kinds_by_element: Dictionary = {}
var _stage_two_by_element: Dictionary = {}
# Mentre nasce un gruppo tutto di una linea (il Raduno): la linea. Più linee hanno lo stesso elemento.
var _line_wanted: MonsterData = null
var _base_kinds: PackedInt32Array = PackedInt32Array()
var _stage_two_kinds: PackedInt32Array = PackedInt32Array()
# Per quanto restano a terra i nemici: la regola normale, o quella della classe.
var _knockdown_seconds: float = 0.0
# Il numero di ogni elemento nella tabella, da 1 (0 = nessuno): serve ai segni.
var _type_index: Dictionary = {}
# Le reazioni: per ogni coppia di elementi (numero dell'uno per ELEMENT_SLOTS
# più numero dell'altro) il posto della reazione nell'elenco, o -1.
var _reaction_of: PackedInt32Array = PackedInt32Array()
var _reactions: Array[ReactionData] = []
# Per le specie con uno sprite: i loro elementi, in un numero che lo shader
# sa leggere per disegnare i tondini dell'elemento.
var _kind_element_code: PackedFloat32Array = PackedFloat32Array()

# Illusione che attira i nemici: chi è dentro il raggio va verso di lei.
var _decoy_active: bool = false
var _decoy_center: Vector2 = Vector2.ZERO
var _decoy_radius: float = 0.0
# Aree che tirano i nemici verso il centro: il gorgo (Gorgo della medusa, dal
# combattimento) e la Luce esca (tartaruga, dalla squadra). Chi è dentro il
# raggio viene tirato al centro. Ogni voce: [centro, raggio, velocità, chi
# l'ha fatta, con quale tecnica (vuota per la Luce esca), il suo numero
# (cresce a ogni area nuova), 1 se i terrorizzati non ne sono tirati]. Ce ne
# può essere una per autore e tecnica.
var _pulls: Array = []
var _pull_serial: int = 0
# I tiri che nell'ultimo giro avevano qualcuno fermo contro un ostacolo (solo sulla mappa): le aree
# col loro numero, le tempeste di sabbia nell'ordine di _storm_centers (1 = sì).
var _blocked_pulls: PackedInt32Array = PackedInt32Array()
var _blocked_storms: PackedByteArray = PackedByteArray()
# Esca nelle tagliole (passiva della tartaruga): le tagliole a terra che
# attirano i nemici vicini (centro e raggio, dal combattimento). Chi è dentro
# il raggio cammina verso la tagliola invece che verso il domatore.
var _trap_lure_centers: PackedVector2Array = PackedVector2Array()
var _trap_lure_radii: PackedFloat32Array = PackedFloat32Array()
# La fame del tasso: chi insegue e dov'era (dalla squadra, hunters_changed).
var _hunters: PackedInt32Array = PackedInt32Array()
var _hunter_positions: PackedVector2Array = PackedVector2Array()
# All'amo: quanto resta all'amo chi è tirato dalla Luce esca, dopo la luce.
var _lure_hook_seconds: float = 0.0
# Punto da cui scappano i terrorizzati, oltre al domatore (esca-luce della
# tartaruga allo stadio 3).
var _flee_active: bool = false
var _flee_center: Vector2 = Vector2.ZERO
# Corrotto: i due moltiplicatori (preso dalla squadra, fatto al domatore).
var _corrupted_bonus: float = 0.0
var _corrupted_dealt: float = 1.0
var _reaction_time_max: float = 1.0
var _terror_speed: float = 1.0
# Bruciatura che cresce, confuso e carico (EnemyStatesConfig).
var _burn_growth: float = 0.0
var _burn_growth_seconds: float = 0.0
var _burn_max_steps: int = 0
var _confuse_radius: float = 0.0
var _confuse_reach: float = 0.0
## Quanto vale su un élite quello che non è danno (_effect_share).
var _elite_share: float = 1.0
var _charge_damage: float = 0.0
var _charge_radius: float = 0.0
# L'elemento che ha il carico come stato (per il lampo della scarica).
var _charge_type: TypeData
# Le scariche da far scattare appena finito il colpo in corso: per ognuna
# dov'è il nemico carico, il suo posto, chi l'aveva caricato e con cosa.
var _discharges: Array = []
# Le bruciature finite in questo frame, da comunicare tutte insieme.
var _burn_end_positions: PackedVector2Array = PackedVector2Array()
var _burn_end_max_hp: PackedFloat32Array = PackedFloat32Array()
var _burn_end_died: PackedByteArray = PackedByteArray()
var _burn_end_sources: PackedInt32Array = PackedInt32Array()
var _burn_end_elites: PackedByteArray = PackedByteArray()
# Per trovare il gruppo più fitto: lo schermo è diviso in riquadri, e per
# ognuno si contano i nemici e si sommano le loro posizioni.
var _density_cols: int = 0
var _density_rows: int = 0
var _density_left: float = 0.0
var _density_count: PackedInt32Array = PackedInt32Array()
var _density_sum: PackedVector2Array = PackedVector2Array()
var _initial_spawn_done: bool = false
var _material: ShaderMaterial
var _shadow_material: ShaderMaterial  # le ombre: stesso MultiMesh, altro shader
var _silhouette_material: ShaderMaterial  # le sagome di chi è coperto dalla mappa; null = niente
var _silhouettes: MultiMeshInstance3D
var _anim_time: float = 0.0  # secondi di gioco passati, per il respiro
var _flash_seconds: float = 0.0
var _pop_seconds: float = 0.0


func _ready() -> void:
	# In fondo, qualche posto in più per chi è negli artigli del pipistrello (HordePrey).
	var slots: int = config.capacity + HordePrey.MOST
	_pos.resize(slots)
	_vel.resize(slots)
	_hp.resize(slots)
	_type.resize(slots)
	_state.resize(slots)
	_speed.resize(slots)
	_radius.resize(slots)
	_attack_damage.resize(slots)
	_attack_interval.resize(slots)
	_attack_windup.resize(slots)
	_attack_timer.resize(slots)
	_pop_left.resize(slots)
	_struck_tamer_at.resize(slots)
	_down_left.resize(slots)
	_knock.resize(slots)
	_status.resize(slots)
	_facing_right.resize(slots)
	_flash_left.resize(slots)
	_move_blend.resize(slots)
	_down_age.resize(slots)
	_rise_left.resize(slots)
	_fall_right.resize(slots)
	_slow_left.resize(slots)
	_slow_factor.resize(slots)
	_slow_source.resize(slots)
	_resize_haste(slots)  # Passo M28
	_m33a_resize(slots)  # Passo M33a
	_m34_ready(slots)  # Passo M34
	_resize_m33b(slots)  # Passo M33b
	_stun_left.resize(slots)
	_stone.resize(slots)
	_mark.resize(slots)
	_mark_left.resize(slots)
	_mark_twin.resize(slots)
	_uid.resize(slots)
	_second_mark.resize(slots)
	_second_left.resize(slots)
	_second_shown.resize(slots)
	_pecks.resize(slots)
	_peck_time.resize(slots)
	_trawled.resize(slots)
	_armor_left.resize(slots)
	_armor_bonus.resize(slots)
	_burn_left.resize(slots)
	_burn_dps.resize(slots)
	_burn_steps.resize(slots)
	_terror_left.resize(slots)
	_burn_source.resize(slots)
	_burn_technique.resize(slots)
	_unbalance_left.resize(slots)
	_unbalance_falls.resize(slots)
	_fall_held.resize(slots)
	_lodged.resize(slots)
	_lodge_left.resize(slots)
	_lodge_hit.resize(slots)
	_weaken_left.resize(slots)
	_weaken_factor.resize(slots)
	_thorn_source.resize(slots)
	_thorn_time.resize(slots)
	_confuse_left.resize(slots)
	_confuse_source.resize(slots)
	_confuse_victim.resize(slots)
	_confuse_target.resize(slots)
	_charge_left.resize(slots)
	_charge_count.resize(slots)
	for power: PackedFloat32Array in [_charge_power, _corrupt_power, _mark_power, _react_power, _mark_worth, _spent_worth]:
		power.resize(slots)
		power.fill(1.0)
	_charge_source.resize(slots)
	_charge_technique.resize(slots)
	_pass_attack.resize(slots)
	_mark_uses.resize(slots)
	_mark_once.resize(slots)
	_state_once.resize(slots)
	_wind_left.resize(slots)
	_wind_way.resize(slots)
	_wind_slow.resize(slots)
	_walk_from.resize(slots)
	_walk_time.resize(slots)
	_wound_dps.resize(slots)
	_wound_bit.resize(slots)
	_wound_time.resize(slots)
	_walked.resize(slots)
	_corrupt_left.resize(slots)
	_pin_left.resize(slots)
	_hook_left.resize(slots)
	_prey_hits.resize(slots)
	_stagger.resize(slots)
	_elite_id.resize(slots)
	_slide_from.resize(slots)
	_slide_left.resize(slots)
	_defeat_left.resize(slots)
	_purifying.resize(slots)
	_return.resize(slots)
	_return_left.resize(slots)
	_pulled_serial.resize(slots)
	_cell.resize(slots)
	_push.resize(slots)
	_cut.resize(slots)
	_step_from.resize(slots)
	_judged_at.resize(slots)
	_judged_as.resize(slots)
	_arounds.resize(slots)
	_ways.resize(slots)
	_dist_sq.resize(slots)
	_grid = _new_grid()
	_mixed = HordeMixed.new(self, slots)
	_fruits = HordeFruits.new(self, slots)
	_omens = HordeOmens.new(self, slots)
	_heat = HordeHeat.new(self)
	_boned = HordeBones.new(self)
	_notes = HordeNotes.new(self, slots)
	_crowd = HordeCrowd.new(self)
	_ash = HordeAsh.new(self)
	_scent = HordeScent.new(self, slots)
	_balloon = HordeBalloon.new(self)
	_chase = HordeChase.new(self, slots)
	_frogs = HordeCalm.new(self, slots)
	_trophies = HordeTrophies.new(self)
	_cocoons = HordeCocoons.new(self, slots)
	_rivals = HordeRivals.new(self)
	_bubbles = HordeBubbles.new(self, slots)
	_stones = HordeStones.new(self)
	_heads = HordeHeads.new(self)
	_kids = HordeKids.new(self)
	_wakes = HordeWakes.new(self)
	_wires = HordeWires.new(self)
	_scrapes = HordeScrapes.new(self, slots)
	_holes = HordeHoles.new(self, slots)
	_ties = HordeTies.new(self, slots)
	_pouch = HordePouch.new(self)
	_bell = HordeBell.new(self, slots)
	_tides = HordeTide.new(self)
	_castles = HordeCastle.new(self)
	_hopper = HordeHopper.new(self)
	_pearls = HordePearl.new(self)
	_poles = HordePoles.new(self)
	_mouths = HordeMouths.new(self)
	_riders = HordeRiders.new(self)
	_wiles = HordeWiles.new(self, slots)
	_flings = HordeFlings.new(self)
	_shoal = HordeShoal.new(self)
	_quills = HordeQuills.new(self, slots)
	_sowing = HordeSeeds.new(self, slots)
	_prey = HordePrey.new(self)
	if interlocks_config != null:
		_locks = HordeInterlocks.new(self, interlocks_config, slots)
	var elements: Array[TypeData] = type_chart.elements()
	var element_colors: PackedColorArray = PackedColorArray([Color.BLACK])
	for k: int in elements.size():
		_type_bit[elements[k]] = 1 << k
		_bit_color[1 << k] = elements[k].color
		_type_index[elements[k]] = k + 1
		element_colors.append(elements[k].color)
	_knockdown_seconds = combat_config.knockdown_seconds
	if states_config != null:
		_corrupted_bonus = states_config.corrupted_damage_taken_bonus
		_reaction_time_max = maxf(states_config.reaction_time_max, 1.0)
		_corrupted_dealt = 1.0 + states_config.corrupted_damage_dealt_bonus
		_terror_speed = states_config.terror_speed_multiplier
		_burn_growth = states_config.burn_growth
		_burn_growth_seconds = states_config.burn_growth_seconds
		_burn_max_steps = states_config.burn_max_steps
		_confuse_radius = states_config.confused_search_radius
		_confuse_reach = states_config.confused_reach
		_elite_share = states_config.elite_effect_share
		_charge_damage = states_config.charge_damage
		_charge_radius = states_config.charge_radius
		_lure_hook_seconds = states_config.lure_hook_seconds
	# Il colore di ogni stato, per le sue tessere sotto i nemici (lo shader):
	# quello dell'elemento che ce l'ha come stato; lo stordito ha il suo.
	var state_colors: PackedColorArray = PackedColorArray()
	state_colors.resize(STATUS_BITS)
	state_colors.fill(Color.WHITE)
	for element: TypeData in elements:
		var bit: int = _state_bit(element.element_state)
		if bit != 0:
			state_colors[_bit_index(bit)] = element.color
		if element.element_state == TypeData.ElementState.CHARGED:
			_charge_type = element
	# All'amo non è lo stato di un elemento: il suo colore dai numeri degli stati.
	if states_config != null:
		state_colors[_bit_index(STATUS_HOOKED)] = states_config.hooked_color
	_reaction_of.resize(ELEMENT_SLOTS * ELEMENT_SLOTS)
	_reaction_of.fill(-1)
	for k: int in type_chart.reactions.size():
		# Una copia per questa run: le carte di level-up la cambiano senza
		# toccare il file della reazione.
		var reaction: ReactionData = type_chart.reactions[k].duplicate() as ReactionData
		_reactions.append(reaction)
		var one: int = _type_index.get(reaction.element_a, 0)
		var other: int = _type_index.get(reaction.element_b, 0)
		if one != 0 and other != 0:
			_reaction_of[one * ELEMENT_SLOTS + other] = k
			_reaction_of[other * ELEMENT_SLOTS + one] = k
	var sprite_images: Array[Image] = []
	var sprite_textures: Array[Texture2D] = []
	# Per ogni sprite della pila: 1 se quella specie fluttua (lo legge lo shader).
	var layer_floats: PackedFloat32Array = PackedFloat32Array()
	layer_floats.resize(MAX_SPRITE_LAYERS + 1)
	for data: EnemyData in enemy_types:
		var texture: Texture2D = data.draw_sprite()
		# Due specie con lo stesso disegno se lo dividono: i posti nella pila sono pochi.
		var floats: float = 1.0 if data.is_floating() else 0.0
		var layer: int = sprite_textures.find(texture)
		if layer >= 0 and layer_floats[layer] != floats:
			layer = -1
		if layer < 0 and texture != null and sprite_images.size() < MAX_SPRITE_LAYERS:
			layer = sprite_images.size()
			layer_floats[layer] = floats
			sprite_images.append(sprite_image(texture))
			sprite_textures.append(texture)
		if layer >= 0:
			var code: float = (layer + 1) * SPRITE_LAYER_STEP
			var tint: Color = Color(SPRITE_TINT, SPRITE_TINT, SPRITE_TINT, code)
			_type_colors.append(tint)
			_ring_colors.append(tint)
			_kind_draw_half.append(data.sprite_size * 0.5)
			_kind_is_sprite.append(1)
			_kind_faces_right.append(1 if data.draws_facing_right() else 0)
		else:
			_type_colors.append(data.color)
			_ring_colors.append(data.ring_color)
			_kind_draw_half.append(data.radius)
			_kind_is_sprite.append(0)
			_kind_faces_right.append(0)
		var weak_bits: int = 0
		var resist_bits: int = 0
		for attack: TypeData in elements:
			var matchup: int = type_chart.matchup(attack, data.types)
			if matchup < 0:
				resist_bits |= _type_bit[attack]
			if matchup > 0:
				weak_bits |= _type_bit[attack]
		_kind_weak_bits.append(weak_bits)
		_kind_resist_bits.append(resist_bits)
		_kind_max_hp.append(data.max_hp)
		_kind_stagger_hits.append(data.stagger_hits)
		_kind_knockback.append(data.knockback_taken)
		_kind_is_elite.append(1 if data.elite else 0)
		_kind_defeated_seconds.append(data.defeated_seconds if data.elite else 0.0)
		_kind_floats.append(1 if data.is_floating() else 0)
		var kind_index: int = _kind_weak_bits.size() - 1
		var by_element: Dictionary = _stage_two_by_element if data.stage >= 2 else _kinds_by_element
		# Gli élite non nascono mai a caso: solo quando li chiede la scaletta.
		if data.elite:
			pass
		elif data.stage >= 2:
			_stage_two_kinds.append(kind_index)
		else:
			_base_kinds.append(kind_index)
		if data.types.size() > 0 and not data.elite:
			var same: PackedInt32Array = by_element.get(data.types[0], PackedInt32Array())
			same.append(kind_index)
			by_element[data.types[0]] = same
		var first: int = _type_index.get(data.types[0], 0) if data.types.size() > 0 else 0
		var second: int = _type_index.get(data.types[1], 0) if data.types.size() > 1 else 0
		_kind_element_code.append((first + second * 16) / 256.0)
		_kind_color.append(data.types[0].color if not data.types.is_empty() else Color.WHITE)
	_buffer.resize(slots * STRIDE)
	# I quad guardano la camera fissa: stessa inclinazione, nessun billboard.
	_view_tilt = camera_config.tilt_degrees
	_quad_basis = CameraConfig.sprite_basis(_view_tilt, _view_turn)
	_multimesh = _sprites.multimesh
	_multimesh.instance_count = 0
	_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_multimesh.use_colors = true
	_multimesh.use_custom_data = true
	_multimesh.instance_count = slots
	_multimesh.visible_instance_count = 0
	# Riquadro fisso grande quanto l'arena, o quanto il rilievo: Godot non deve
	# ricalcolarlo a ogni frame.
	if terrain != null:
		var area: Rect2 = terrain.rect()
		var bottom: float = terrain.lowest() - 1.0
		_multimesh.custom_aabb = AABB(Vector3(area.position.x, bottom, area.position.y),
				Vector3(area.size.x, terrain.highest() + 6.0 - bottom, area.size.y))
	else:
		var half: float = arena.size * 0.5
		_multimesh.custom_aabb = AABB(Vector3(-half, -1.0, -half), Vector3(arena.size, 6.0, arena.size))
	var material: ShaderMaterial = (_multimesh.mesh as PrimitiveMesh).material as ShaderMaterial
	# I colori degli elementi, per i segni e i tondini (il primo, nero, è "nessuno").
	material.set_shader_parameter(&"element_colors", element_colors)
	material.set_shader_parameter(&"state_colors", state_colors)
	# Le icone sopra gli élite restano grandi quasi come quelle dei comuni.
	material.set_shader_parameter(&"icon_size_cap", config.icon_sprite_size_cap)
	_material = material
	TerrainData.teach(terrain, material)
	if anim_config != null:
		_flash_seconds = anim_config.hit_flash_seconds
		_pop_seconds = anim_config.attack_pop_seconds
		material.set_shader_parameter(&"attack_pop_amount", anim_config.attack_pop_amount)
		material.set_shader_parameter(&"breath_amount", anim_config.breath_amount)
		material.set_shader_parameter(&"breath_seconds", anim_config.breath_seconds)
		material.set_shader_parameter(&"hop_length", anim_config.hop_length)
		material.set_shader_parameter(&"hop_height", anim_config.hop_height)
		material.set_shader_parameter(&"hop_stretch", anim_config.hop_stretch)
		material.set_shader_parameter(&"hit_squash", anim_config.hit_squash)
		material.set_shader_parameter(&"lunge_distance", anim_config.enemy_lunge_distance)
		material.set_shader_parameter(&"attack_lean", anim_config.attack_lean)
		material.set_shader_parameter(&"recoil_distance", anim_config.recoil_distance)
		material.set_shader_parameter(&"hit_lean", anim_config.hit_lean)
		material.set_shader_parameter(&"run_lean", anim_config.run_lean)
		material.set_shader_parameter(&"landing_squash", anim_config.landing_squash)
		material.set_shader_parameter(&"hit_shake", anim_config.hit_shake)
		material.set_shader_parameter(&"float_height", anim_config.float_height)
		material.set_shader_parameter(&"float_bob", anim_config.float_bob)
		material.set_shader_parameter(&"float_bob_seconds", anim_config.float_bob_seconds)
		material.set_shader_parameter(&"layer_floats", layer_floats)
		_recoil_distance = anim_config.recoil_distance
		_lunge_distance = anim_config.enemy_lunge_distance
		_fall_seconds = anim_config.fall_seconds
		_float_height = anim_config.float_height
		_rise_seconds = anim_config.rise_seconds
		_fall_hop = anim_config.fall_hop
	# Gli sprite dei nemici vanno allo shader tutti insieme, in una pila di immagini.
	if not sprite_images.is_empty():
		var stack: Texture2DArray = Texture2DArray.new()
		stack.create_from_images(sprite_images)
		material.set_shader_parameter(&"sprites", stack)
		# La corruzione, con gli occhi rossi: una maschera degli occhi per sprite,
		# nello stesso ordine della pila.
		if corruption != null:
			var eye_masks: Array[Image] = []
			for texture: Texture2D in sprite_textures:
				eye_masks.append(corruption.eye_mask(texture))
			var eye_stack: Texture2DArray = Texture2DArray.new()
			eye_stack.create_from_images(eye_masks)
			material.set_shader_parameter(&"eye_masks", eye_stack)
			corruption.apply(material)
	if shade_config != null:
		_build_shadows(material)
	_build_silhouettes(material)


# Le immagini della pila devono essere tutte nello stesso formato, con le mipmap
# (gli sprite sono più grandi di quanto appaiono a schermo).
static func sprite_image(texture: Texture2D) -> Image:
	var image: Image = texture.get_image()
	if image.is_compressed():
		image.decompress()
	image.clear_mipmaps()
	image.convert(Image.FORMAT_RGBA8)
	image.generate_mipmaps()
	return image


func _unhandled_input(event: InputEvent) -> void:
	# Tasto di debug per lo stress test; con Maiusc, tutti gli stati a chi è vicino al domatore.
	if event is InputEventKey and event.is_action_pressed(&"debug_spawn_enemies") and (event as InputEventKey).shift_pressed:
		if _locks != null:
			_locks.give_all_states()
	elif event.is_action_pressed(&"debug_spawn_enemies"):
		spawn(config.debug_spawn_count)


# La mappa che ferma l'orda; null se non c'è, o se non ha una linea su cui fermarsi.
func _border() -> MapShape:
	return map_shape if map_shape != null and not map_shape.stop_line().is_empty() else null


# La mappa i cui ostacoli fermano l'orda; null se non ne ha, o se è di prima dei segni di
# rocce e acqua (allora ferma solo il bordo). Senza una linea su cui fermarsi i segni non ci
# sono, e MapShape.blocks manda tutti al passo esatto: giusto, ma caro.
func _obstacles() -> MapShape:
	if map_shape == null or map_shape.has_marks():
		return map_shape
	return map_shape if map_shape.stop_line().is_empty() and not map_shape.obstacles.is_empty() else null


# Vero se il nemico i passa sopra l'acqua. Si legge ogni volta: la specie può cambiare da vivi.
func _floats(i: int) -> bool:
	return _kind_floats[_type[i]] == 1


# Vero se il nemico i è per aria, sollevato o in viaggio con un balzo o una carica: finché
# dura gli ostacoli non lo fermano.
func _is_airborne(i: int) -> bool:
	if _lift_left[i] > 0.0:
		return true
	return _elite_id[i] >= 0 and _elite_moves.has(_elite_id[i]) and _elite_moves[_elite_id[i]][2] <= 0.0


# La griglia copre dove l'orda può stare: il campo della mappa, o il quadrato dell'arena.
func _new_grid() -> SpatialGrid:
	var border: MapShape = _border()
	var area := Rect2(Vector2.ONE * (arena.size * -0.5), Vector2.ONE * arena.size)
	if border != null:
		area = border.bounds().grow(config.grid_cell_size)
	return SpatialGrid.new(area, config.grid_cell_size, config.capacity)


# Il posto più vicino a p in cui può stare un nemico largo radius. Sulla mappa è la
# ricerca esatta: per chi nasce o torna indietro, non per tutti a ogni fotogramma.
func _kept_inside(p: Vector2, radius: float) -> Vector2:
	var border: MapShape = _border()
	if border != null:
		return border.nearest_inside(p)
	var limit: float = arena.size * 0.5 - radius
	return Vector2(clampf(p.x, -limit, limit), clampf(p.y, -limit, limit))


# Come _kept_inside, ma anche fuori dagli ostacoli, per chi fluttua o no.
func _kept_free(p: Vector2, radius: float, floats: bool) -> Vector2:
	var shape: MapShape = _obstacles()
	if shape == null:
		return _kept_inside(p, radius)
	return shape.nearest_free(p if _border() != null else _kept_inside(p, radius), floats)


# Un pezzetto della strada verso il domatore, a ogni fotogramma vero (anche nel Focus). Solo su
# una mappa con gli ostacoli e la griglia delle strade; se no non c'è, e si va dritti.
func _advance_field() -> void:
	if map_shape == null:
		_field = null
		return
	if _field == null or _field.shape() != map_shape:
		_field = null
		if _obstacles() == null or not map_shape.has_routes():
			return
		_field = HordeField.new()
		_field.setup(map_shape, config.field_reach, config.field_cells_per_frame)
	_field.advance(_tamer_pos)


func _process(delta: float) -> void:
	if not _initial_spawn_done:
		_initial_spawn_done = true
		if spawn_initial:
			spawn(config.initial_count)
	_advance_field()
	_update_enemies(delta * _sim_speed)
	_update_magnets(delta * _sim_speed)  # Passo M33b
	_update_burst_view(delta)
	_crowd.advance(delta * _sim_speed)
	_balloon.advance(delta * _sim_speed)
	_chase.advance(delta * _sim_speed)
	_frogs.advance(delta * _sim_speed)
	_cocoons.advance(delta * _sim_speed)
	_heads.settle()
	_heads.advance(delta * _sim_speed)
	_rivals.advance()
	_bubbles.advance(delta * _sim_speed)
	_stones.advance(delta * _sim_speed)
	_kids.advance(delta * _sim_speed)
	_wakes.advance(delta * _sim_speed)
	_wires.advance(delta * _sim_speed)
	_scrapes.advance(delta * _sim_speed)
	_holes.advance(delta * _sim_speed)
	_ties.advance(delta * _sim_speed)
	_pouch.advance(delta * _sim_speed)
	_bell.advance(delta * _sim_speed)
	_tides.advance(delta * _sim_speed)
	_castles.advance(delta * _sim_speed)
	_hopper.advance(delta * _sim_speed)
	_pearls.advance(delta * _sim_speed)
	_poles.advance(delta * _sim_speed)
	_mouths.advance(delta * _sim_speed)
	_tell_watchers()
	_ash.advance(delta * _sim_speed)
	_flings.advance(delta * _sim_speed)
	_shoal.advance(delta * _sim_speed)
	_quills.advance(delta * _sim_speed)
	_heat.tell(delta)
	_sowing.advance(delta * _sim_speed)
	_notes.tell()
	if _hints != null:
		_hints.tick(delta)
	if radar != null:
		_update_radar(delta)


# Minimappa: ogni radar.interval secondi veri, le posizioni dei nemici comuni
# vivi entro il raggio dal domatore. Se sono più di radar.max_points se ne
# manda uno ogni tanti, presi a passo fisso (restano sparsi come l'orda).
func _update_radar(delta: float) -> void:
	_radar_left -= delta
	if _radar_left > 0.0:
		return
	_radar_left = radar.interval
	var reach: float = radar.radius * radar.radius
	var near: PackedVector2Array = PackedVector2Array()
	for i: int in _count:
		if _elite_id[i] < 0 and _hp[i] > 0.0 and _pos[i].distance_squared_to(_tamer_pos) <= reach:
			near.append(_pos[i])
	if radar.max_points > 0 and near.size() > radar.max_points:
		var step: int = ceili(float(near.size()) / radar.max_points)
		var thinned: PackedVector2Array = PackedVector2Array()
		for k: int in range(0, near.size(), step):
			thinned.append(near[k])
		near = thinned
	radar_changed.emit(_tamer_pos, near)


## Fa nascere dei nemici appena fuori dallo schermo. Con type_index = -1 ogni
## nemico è di una specie a caso tra quelle di enemy_types.
func spawn(amount: int, type_index: int = -1) -> void:
	# Senza specie data, una qualsiasi fra tutte (stadio 2 compreso, nella sua proporzione).
	var stage_two_share: float = float(_stage_two_kinds.size()) / maxi(_stage_two_kinds.size() + _base_kinds.size(), 1)
	_spawn_many(amount, type_index, null, 0.0, 1.0, stage_two_share)


# Fra queste specie, solo quelle della linea chiesta.
func _of_line(kinds: PackedInt32Array) -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	for kind: int in kinds:
		if enemy_types[kind].monster == _line_wanted:
			out.append(kind)
	return out


# Fa nascere dei nemici. La specie è type_index se è dato; altrimenti, con la
# probabilità "share", una specie dell'elemento dato (se ce n'è una), e per il
# resto una qualsiasi. Con la probabilità "stage_two_share" si sceglie fra le
# specie di stadio 2 (se ci sono), altrimenti fra le altre.
func _spawn_many(amount: int, type_index: int, element: TypeData, share: float, speed_multiplier: float, stage_two_share: float) -> void:
	if _spawn_outline.is_empty():
		push_warning("Orda: non so ancora cosa inquadra la camera, non posso far nascere nemici.")
		return
	var of_element: PackedInt32Array = _kinds_by_element.get(element, PackedInt32Array())
	var two_of_element: PackedInt32Array = _stage_two_by_element.get(element, PackedInt32Array())
	if _line_wanted != null:
		of_element = _of_line(of_element)
		two_of_element = _of_line(two_of_element)
	var free_slots: int = config.capacity - _count
	for n: int in mini(amount, free_slots):
		var kind: int = type_index
		# I numeri a caso si chiedono solo quando servono: senza stadio 2 la
		# sequenza resta quella di sempre (le prove ripetibili non cambiano).
		var stage_two: bool = stage_two_share > 0.0 and randf() < stage_two_share
		if kind < 0 and (not of_element.is_empty() or not two_of_element.is_empty()) and randf() < share:
			var pool: PackedInt32Array = two_of_element if stage_two and not two_of_element.is_empty() else of_element
			if pool.is_empty():
				pool = two_of_element
			if not pool.is_empty():
				kind = pool[randi() % pool.size()]
		if kind < 0:
			var pool: PackedInt32Array = _stage_two_kinds if stage_two and not _stage_two_kinds.is_empty() else _base_kinds
			if pool.is_empty():
				pool = _stage_two_kinds
			if pool.is_empty():
				break  # solo élite fra le specie: a caso non nasce nessuno
			kind = pool[randi() % pool.size()]
		var data: EnemyData = enemy_types[kind]
		var i: int = _count
		var p: Vector2 = _birth_point(data.radius, _kind_floats[kind] == 1)
		_pos[i] = p
		_vel[i] = Vector2.ZERO
		_hp[i] = data.max_hp
		_type[i] = kind
		_state[i] = STATE_NORMAL
		_down_left[i] = 0.0
		_knock[i] = Vector2.ZERO
		_cut[i] = 0
		_judged_as[i] = 0
		_status[i] = 0
		# Nasce guardando verso il domatore.
		_facing_right[i] = 1 if (_tamer_pos - p).dot(_facing_side) > 0.0 else 0
		_flash_left[i] = 0.0
		_move_blend[i] = 0.0
		_down_age[i] = 0.0
		_rise_left[i] = 0.0
		_slow_left[i] = 0.0
		_slow_source[i] = AttackInfo.SOURCE_NONE
		_haste_left[i] = 0.0  # Passo M28
		_m33a_reset(i)  # Passo M33a
		_m34_spawn(i)  # Passo M34
		_magnet_left[i] = 0.0  # Passo M33b
		_stun_left[i] = 0.0
		_burn_left[i] = 0.0
		_burn_steps[i] = 0
		_terror_left[i] = 0.0
		_burn_source[i] = AttackInfo.SOURCE_NONE
		_burn_technique[i] = null
		_thorn_source[i] = AttackInfo.SOURCE_NONE
		_confuse_victim[i] = -1
		_confuse_target[i] = NO_ENEMY
		_charge_technique[i] = null
		_pass_attack[i] = null
		_pin_left[i] = 0.0
		_hook_left[i] = 0.0
		_prey_hits[i] = 0
		_stagger[i] = 0
		_elite_id[i] = -1
		_defeat_left[i] = 0.0
		_purifying[i] = 0
		_return[i] = Return.NONE
		_return_left[i] = 0.0
		_pulled_serial[i] = 0
		_mark_once[i] = 0
		_state_once[i] = 0
		if _locks != null:
			_locks.born(i)
		_mixed.born(i)
		_fruits.born(i)
		_omens.born(i)
		_notes.born(i)
		_scent.born(i)
		_wiles.born(i)
		_quills.born(i)
		_chase.born(i)
		_frogs.born(i)
		_cocoons.born(i)
		_bubbles.born(i)
		_scrapes.born(i)
		_holes.born(i)
		_ties.born(i)
		_bell.born(i)
		_sowing.born(i)
		_wind_left[i] = 0.0
		_walk_time[i] = -1.0
		_wound_time[i] = -INF
		_walked[i] = 0.0
		_fall_held[i] = 0
		_lodged[i] = 0
		_lodge_left[i] = 0.0
		_lodge_hit[i] = null
		_mark[i] = 0
		_mark_left[i] = 0.0
		_mark_twin[i] = 0
		_births += 1
		_uid[i] = _births
		_second_mark[i] = 0
		_second_shown[i] = 0
		_pecks[i] = 0
		_trawled[i] = 0
		_speed[i] = data.move_speed * speed_multiplier
		_radius[i] = data.radius
		_largest_radius = maxf(_largest_radius, data.radius)
		_attack_damage[i] = data.attack_damage
		_attack_interval[i] = data.attack_interval
		_attack_windup[i] = data.attack_windup
		_attack_timer[i] = data.attack_windup
		_pop_left[i] = 0.0
		_struck_tamer_at[i] = -INF
		_write_look(i)
		_count += 1
	enemy_count_changed.emit(_count - _lying_elites)


# Scrive nel buffer forma, colore e stati di un nemico: si fa alla nascita e
# ogni volta che cambia stato. La posizione invece si aggiorna a ogni frame.
func _write_look(i: int) -> void:
	var kind: int = _type[i]
	var r: float = _kind_draw_half[kind] * _grown(i)  # Passo M34: Mutazione
	var downed: bool = _state[i] == STATE_DOWNED
	# Solo i dischi si schiacciano: gli sprite a terra si sdraiano (_write_lying).
	var squash: float = DOWNED_SQUASH if downed and _kind_is_sprite[kind] == 0 else 1.0
	var dim: float = DOWNED_DIM if downed else 1.0
	var x_axis: Vector3 = _quad_basis.x * r * 2.0
	var y_axis: Vector3 = _quad_basis.y * r * 2.0 * squash
	var z_axis: Vector3 = _quad_basis.z * r * 2.0
	var b: int = i * STRIDE
	# Uno sprite che cade, è a terra o si rialza ha già la sua posa (_write_lying):
	# qui gli si cambiano solo colore e stati.
	if _kind_is_sprite[kind] == 0 or not (downed or _rise_left[i] > 0.0):
		_buffer[b] = x_axis.x
		_buffer[b + 1] = y_axis.x
		_buffer[b + 4] = x_axis.y
		_buffer[b + 5] = y_axis.y
		_buffer[b + 7] = _quad_basis.y.y * r * squash  # il bordo basso tocca terra
		_buffer[b + 8] = x_axis.z
		_buffer[b + 9] = y_axis.z
	_buffer[b + 2] = z_axis.x
	_buffer[b + 6] = z_axis.y
	_buffer[b + 10] = z_axis.z
	var color: Color = _type_colors[kind]
	var ring: Color = _ring_colors[kind]
	_buffer[b + 12] = color.r * dim
	_buffer[b + 13] = color.g * dim
	_buffer[b + 14] = color.b * dim
	_buffer[b + 15] = color.a
	_buffer[b + 16] = ring.r * dim
	_buffer[b + 17] = ring.g * dim
	_buffer[b + 18] = ring.b * dim
	# Il quarto numero del dato extra dice allo shader stati e segno.
	_buffer[b + 19] = (_status[i] + (_second_mark[i] if _second_shown[i] == 1 else _mark[i]) * LOOK_MARK_STEP) / LOOK_CODE_SCALE
	if _kind_is_sprite[kind] == 1:
		_buffer[b + 17] = _kind_element_code[kind] + _omens.look(i) + (SEED_LOOK if _sowing.has(i) else 0.0) + (STONE_LOOK if _stone[i] == 1 and _status[i] & STATUS_STUN != 0 else 0.0)


## Funzione di domanda: la posizione del nemico vivo più vicino a un punto,
## entro max_distance. Se non ce n'è nessuno risponde NO_ENEMY
## (si riconosce con is_finite(), che dà false).
## Con min_distance si saltano i nemici più vicini di così: serve ai colpi che
## rimbalzano, per non ritrovare quello appena colpito.
## Passo M34, la regola dei bersagli della Corruzione (DESIGN.md): con avoid
## (un elemento) si preferisce il più vicino che non ha né il segno né lo
## stato di quell'elemento; se ce l'hanno tutti, il più vicino comunque.
## Con least_omens (l'Occhiata della falena) vince chi ha meno presagi, e fra quelli il più
## vicino.
## Passo K4b: shot_from è il punto da cui parte un colpo che le rocce fermano. Con una mappa, fra
## i nemici a tiro risponde il più vicino che quel colpo raggiunge (fra loro, prima chi non è da
## evitare); se nessuno, la risposta di sempre. Vector2.INF = la risposta di sempre. L'Occhiata non
## è un proiettile: con least_omens non conta.
func nearest_enemy_position(point: Vector2, max_distance: float, min_distance: float = 0.0, avoid: TypeData = null, least_omens: bool = false,
		shot_from: Vector2 = Vector2.INF) -> Vector2:
	if least_omens:
		return _omens.least_seen(point, max_distance)
	var best: Vector2 = NO_ENEMY
	var best_sq: float = max_distance * max_distance
	var min_sq: float = min_distance * min_distance
	var avoid_mark: int = _type_index.get(avoid, 0) if avoid != null else 0
	var avoid_bit: int = _state_bit(avoid.element_state) if avoid != null else 0
	var clean: Vector2 = NO_ENEMY
	var clean_sq: float = best_sq
	var spares: bool = not _spared.is_empty()
	for i: int in _count:
		if _hp[i] <= 0.0:
			continue
		# Passo M33a: chi è innestato combatte per la squadra, i mostri non lo mirano.
		if _m33a_on and _graft_left[i] > 0.0:
			continue
		if spares and _spared[i] == 1:
			continue
		var dist_sq: float = _pos[i].distance_squared_to(point)
		if dist_sq < min_sq:
			continue
		if dist_sq < best_sq:
			best_sq = dist_sq
			best = _pos[i]
		if avoid_mark != 0 and dist_sq < clean_sq and _mark[i] != avoid_mark and _status[i] & avoid_bit == 0:
			clean_sq = dist_sq
			clean = _pos[i]
	var answer: Vector2 = clean if avoid_mark != 0 and clean.is_finite() else best
	if map_shape != null and shot_from.is_finite() and answer.is_finite():
		return _nearest_reached(answer, point, max_distance * max_distance, min_sq, avoid_mark, avoid_bit, shot_from)
	return answer


# Il più vicino a point che un colpo da shot_from raggiunge. Quasi sempre è answer, la risposta di
# sempre: allora costa un conto esatto. Se no si chiede agli altri a tiro, dal più vicino, fino a
# config.shot_tests_most conti in tutto; se non ne raggiunge nessuno resta answer.
func _nearest_reached(answer: Vector2, point: Vector2, max_sq: float, min_sq: float, avoid_mark: int, avoid_bit: int, shot_from: Vector2) -> Vector2:
	if config.shot_tests_most <= 0 or _is_shot_reaching(shot_from, _pos.find(answer)):
		return answer
	# (distanza al quadrato, numero del nemico): in ordine, sono dal più vicino.
	var clean := PackedVector2Array()
	var others := PackedVector2Array()
	for i: int in _count:
		if _hp[i] <= 0.0 or (_m33a_on and _graft_left[i] > 0.0) or (not _spared.is_empty() and _spared[i] == 1) or _pos[i] == answer:
			continue
		var dist_sq: float = _pos[i].distance_squared_to(point)
		if dist_sq < min_sq or dist_sq >= max_sq:
			continue
		if avoid_mark != 0 and (_mark[i] == avoid_mark or _status[i] & avoid_bit != 0):
			others.append(Vector2(dist_sq, i))
		else:
			clean.append(Vector2(dist_sq, i))
	clean.sort()
	others.sort()
	clean.append_array(others)
	for k: int in mini(clean.size(), config.shot_tests_most - 1):
		var i: int = int(clean[k].y)
		if _is_shot_reaching(shot_from, i):
			return _pos[i]
	return answer


# Vero se un proiettile tirato da from al nemico i lo tocca prima che una roccia o il bordo lo fermi.
func _is_shot_reaching(from: Vector2, i: int) -> bool:
	var contact: float = _radius[i] + (projectile_config.radius if projectile_config != null else 0.0)
	return map_shape.shot_end(from, _pos[i]).distance_to(_pos[i]) < contact


## Funzione di domanda: la posizione del nemico più forte (quello con più
## vita) entro radius dal punto center, per chi deve colpire il più forte
## (autorizzata da Davide il 2026-12-04). Se non ce n'è nessuno risponde
## NO_ENEMY. A parità di vita vince il più vicino al centro. Salta i morti e
## gli élite sconfitti (vita 0, fuori dalla griglia). Guarda solo le celle
## della griglia che toccano il cerchio, non tutta l'orda.
func strongest_enemy_position(center: Vector2, radius: float) -> Vector2:
	var head: PackedInt32Array = _grid.head
	var next: PackedInt32Array = _grid.next
	var cols: int = _grid.cols
	var radius_sq: float = radius * radius
	# Una cella in più per lato: la griglia è fatta a inizio frame e da lì un
	# nemico può essersi spostato un poco (spinte).
	var span: int = ceili(radius / config.grid_cell_size) + 1
	var middle: int = _grid.cell_of(center)
	var middle_col: int = middle % cols
	var middle_row: int = middle / cols
	var best: int = -1
	var best_hp: float = 0.0
	var best_sq: float = INF
	for row: int in range(maxi(middle_row - span, 0), mini(middle_row + span, _grid.rows - 1) + 1):
		for col: int in range(maxi(middle_col - span, 0), mini(middle_col + span, cols - 1) + 1):
			var j: int = head[row * cols + col]
			while j != -1:
				if j < _count and _hp[j] > 0.0:
					var dist_sq: float = _pos[j].distance_squared_to(center)
					if dist_sq <= radius_sq and (_hp[j] > best_hp or (_hp[j] == best_hp and dist_sq < best_sq)):
						best = j
						best_hp = _hp[j]
						best_sq = dist_sq
				j = next[j]
	return _pos[best] if best != -1 else NO_ENEMY


## Funzione di domanda: un cerchio (per esempio un proiettile) tocca un nemico?
## Se sì, il più vicino al centro prende il colpo attack e la risposta è true.
## Il colpo sa chi l'ha sparato (attack.source, attack.technique): l'uccisione
## è sua (esperienza, imprese), e porta i suoi stati e le sue passive come i
## colpi ad area (deciso da Davide il 2026-12-03).
## Guarda solo le celle della griglia attorno al punto, non tutta l'orda.
func hit_first_enemy(center: Vector2, radius: float, attack: AttackInfo) -> bool:
	_m34_origin = center  # Passo M34
	var head: PackedInt32Array = _grid.head
	var next: PackedInt32Array = _grid.next
	var cols: int = _grid.cols
	var cell: int = _grid.cell_of(center)
	var best: int = -1
	var best_sq: float = INF
	for row: int in range(-1, 2):
		for col: int in range(-1, 2):
			var j: int = head[cell + row * cols + col]
			while j != -1:
				if j < _count and _hp[j] > 0.0:
					var reach: float = radius + _radius[j]
					var dist_sq: float = _pos[j].distance_squared_to(center)
					if dist_sq <= reach * reach and dist_sq < best_sq:
						best_sq = dist_sq
						best = j
				j = next[j]
	if best == -1:
		return false
	_land_shot(best, center, attack)
	# Un colpo che vola e lo chiede (gli aghi del colibrì, per il battito).
	if attack.counts_struck:
		enemies_struck.emit(1, attack.source, attack.technique)
	return true


## Da collegare al segnale shot_moved dei colpi dei frutti: il colpo è in at. Prende chi tocca,
## saltando chi ha già preso e chi sta tutto dentro hollow (il buco di un'onda).
func on_shot_moved(at: Vector2, radius: float, hollow: float, attack: AttackInfo) -> void:
	var trace: AttackInfo.Trace = attack.trace
	var head: PackedInt32Array = _grid.head
	var next: PackedInt32Array = _grid.next
	var cols: int = _grid.cols
	var span: int = ceili((radius + _largest_radius) / config.grid_cell_size)
	var middle: int = _grid.cell_of(at)
	var middle_col: int = middle % cols
	var middle_row: int = middle / cols
	var found: PackedInt32Array = PackedInt32Array()
	var nearest_sq: float = INF
	# Le caselle tutte dentro il buco di un'onda larga non si guardano.
	var empty: int = floori((hollow - _largest_radius) / (config.grid_cell_size * sqrt(2.0))) - 1
	for row: int in range(maxi(middle_row - span, 0), mini(middle_row + span, _grid.rows - 1) + 1):
		for col: int in range(maxi(middle_col - span, 0), mini(middle_col + span, cols - 1) + 1):
			if absi(row - middle_row) <= empty and absi(col - middle_col) <= empty:
				continue
			var j: int = head[row * cols + col]
			while j != -1:
				if j < _count and _hp[j] > 0.0:
					var dist_sq: float = _pos[j].distance_squared_to(at)
					var reach: float = radius + _radius[j]
					var inner: float = hollow - _radius[j]
					if dist_sq <= reach * reach and (inner <= 0.0 or dist_sq > inner * inner) and not trace.touched.has(_uid[j]):
						if not trace.single:
							found.append(j)
						elif dist_sq < nearest_sq:
							nearest_sq = dist_sq
							found = [j]
				j = next[j]
	if found.is_empty():
		return
	var places: PackedVector2Array = PackedVector2Array()
	for j: int in found:
		if _hp[j] <= 0.0:
			continue  # caduto per una scarica dei primi
		trace.touched[_uid[j]] = true
		places.append(_pos[j])
		_land_shot(j, at, attack)
	if attack.counts_struck and not trace.counted:
		trace.counted = true
		enemies_struck.emit(1, attack.source, attack.technique)
	fruit_struck.emit(attack, places)


## Da collegare al segnale bolts_wanted dei colpi dei frutti.
func on_bolts_wanted(from: PackedVector2Array, count: int, attack: AttackInfo) -> void:
	_fruits.bolt(from, count, attack)


## Da collegare al segnale fruits_left della Squadra: chi non è più in campo non tiene niente addosso
## ai nemici.
func on_fruits_left(monster: int) -> void:
	_fruits.drop(monster)


# Il colpo che vola attack, arrivato in center, si abbatte sul nemico best.
func _land_shot(best: int, center: Vector2, attack: AttackInfo) -> void:
	_m34_origin = center  # Passo M34
	_set_hitter(attack.source, attack.technique)
	_terrified_now = 0
	_stunned_now = 0
	var attack_bit: int = _type_bit.get(attack.attack_type, 0)
	var mark: int = _type_index.get(attack.attack_type, 0) if attack.leaves_mark else 0
	var deals_damage: bool = attack.damage > 0.0 or attack.leaves_mark
	var rooted: bool = _rooted_before(best, attack)
	_full_damage = attack.ignores_resistance
	var knocked: bool = _strike(best, attack, attack_bit, deals_damage)
	_full_damage = false
	if knocked:
		_report_knockdowns(1)
	# Reazione (solo se il colpo può farla: oggi nessun colpo che vola).
	var reaction: int = _reaction_of[_mark[best] * ELEMENT_SLOTS + mark] if attack.can_react and mark != 0 and _mark[best] != 0 else -1
	if reaction != -1:
		attack.reacted = true
		attack.can_react = attack.trace == null and attack.can_react  # coi frutti una volta sola per attacco
		_spend_mark(best)
		if _hp[best] > 0.0:
			_write_look(best)
		_hit_cause = KILL_REACTION
		_resolve_reaction(_paired(_reactions[reaction], [best], attack), [best])
		_hit_cause = KILL_HIT
	elif _hp[best] > 0.0:
		_mark_from(best, mark, attack)
	if attack.knockback > 0.0 and _hp[best] > 0.0 and _pin_left[best] <= 0.0:
		var away: Vector2 = _pos[best] - center
		away = away.normalized() if away.length_squared() > 0.0001 else Vector2.UP
		_push_away(best, away if not attack.tugs_to.is_finite() else _tugged(best, attack), attack, rooted)
	if _terrified_now > 0:
		enemies_terrified.emit(_terrified_now, attack.source)
	if _stunned_now > 0:
		enemies_stunned.emit(_stunned_now, attack.source)
	_flush_discharges()
	_report_goal_counts(attack.source, 1 if knocked else 0)


# Il colpo attack sul nemico i (vivo, dentro l'area): il danno coi suoi
# moltiplicatori (terrore, distanza, corrotti, Preda), la scarica se era
# carico, poi gli stati e la tagliola. Segno, reazioni e spinte li fa chi
# chiama. Conta i terrorizzati in _terrified_now e gli storditi in
# _stunned_now. Risponde true se il colpo conta come knockdown.
func _strike(i: int, attack: AttackInfo, attack_bit: int, deals_damage: bool) -> bool:
	var damage: float = attack.damage
	_struck_last = i
	_struck_before = _status[i]
	if _frogs.asleep[i] == 1 and deals_damage:
		_frogs.struck(i, attack)
	if attack.can_react and not _riders.is_empty():
		_riders.before(i, attack)
	if attack.twist != null:
		_mixed.before(i, attack)
	if attack.topples_held or not _notes.stubborn.is_empty():
		_notes.before(i, attack, attack_bit)
	# Passo M28: Wither toglie una parte della vita massima (meno sugli élite).
	damage += _max_hp_damage(i, attack)
	# Passo M34: Spolpato, ogni colpo toglie in più una parte della vita massima.
	damage += _flay_damage(i)
	# Boulder Toss: il macigno pesa di più dove cade.
	if attack.center_bonus > 0.0 and _pos[i].distance_to(_m34_origin) <= attack.center_reach + _radius[i]:
		damage *= 1.0 + attack.center_bonus
	# Flame Lance: si scalda a ogni nemico che attraversa.
	if attack.pierce_growth > 0.0:
		damage *= 1.0 + minf(attack.pierce_growth * float(_pierced_before.get(i, 0)), attack.pierce_growth_max)
	# Dust Devil: più sono, più si scontrano fra loro.
	if attack.crowd_growth > 0.0:
		damage *= _crowd_now
	# Wind Shear: due tagli a chi ha due stati.
	if attack.twice_states > 0 and _states_on(i) >= attack.twice_states:
		damage *= 2.0
	var burning: bool = attack.focus_back != null and _status[i] & attack.focus_back.status != 0
	# Le mosse che fanno più male a chi è già messo male (Water Jet...).
	if _is_strong(i, attack):
		damage *= 1.0 + attack.strong_bonus
	# Whiplash: la punta della frustata fa più danno.
	if attack.tip_multiplier != 1.0 and _pos[i].distance_to(attack.tip_origin) >= attack.tip_start:
		damage *= attack.tip_multiplier
	# Più danno ai corrotti (prima che il colpo corrompa): era di Fame, che dal passo M17 non c'è più.
	if attack.corrupted_multiplier != 1.0 and _status[i] & STATUS_CORRUPTED != 0:
		damage *= attack.corrupted_multiplier
	# Chomp: più danno su chi ha già lo stato del suo elemento (prima che il
	# colpo lo metta).
	if attack.state_multiplier != 1.0 and attack.attack_type != null and _has_element_state(i, attack.attack_type.element_state):
		damage *= attack.state_multiplier
	# Colpo al cuore: più danno sugli élite.
	if attack.elite_multiplier != 1.0 and _elite_id[i] >= 0:
		damage *= attack.elite_multiplier
	if attack.charging_multiplier > 1.0 and _elite_id[i] >= 0 and _in_charge.has(_elite_id[i]):
		damage *= attack.charging_multiplier
		if attack.stops_attack:
			_apply_statuses(i, 0.0, 0.0, CLASH_SECONDS, true)
			clashed.emit(attack.source, attack.self_harm)
	# All'amo (prima del colpo): Clamp Down lo morde con danno enorme, Bear
	# Trap scatta più forte. Conta per l'obiettivo dei morsi all'amo.
	if _status[i] & STATUS_HOOKED != 0:
		damage *= attack.hooked_multiplier
		if deals_damage and attack.technique != null:
			_hooked_struck_now += 1
			_hooked_struck_technique = attack.technique
	# Carico: un colpo vero (danno o segno) fa scattare la scarica, anche se
	# lo uccide; il carico nuovo di questo colpo arriva dopo.
	var discharge: bool = deals_damage and _status[i] & STATUS_CHARGED != 0
	if attack.fallen_feed != null and deals_damage and _state[i] == STATE_DOWNED:
		_fallen_struck += 1
	var reaped_here: bool = attack.reap != null and deals_damage and _is_reaped(i, attack.reap)
	if reaped_here:
		_reaped_now += 1
		attack.reap.spots.append(_pos[i])
	if not _rebounders.is_empty() and deals_damage and attack.technique != null and _state[i] == STATE_DOWNED and _rebounders.has(attack.source):
		downed_struck.emit(attack.source, attack.technique)
	# Pinpoint alterata: più forte su chi resisterebbe.
	if attack.technique != null and attack.technique.resisted_bonus > 0.0 and _kind_resist_bits[_type[i]] & attack_bit & ~_notes.stripped[i] != 0:
		damage *= 1.0 + attack.technique.resisted_bonus
	if _scent.breach[i] != 0 and _scent.opens(i, attack):
		_breached = true
		_scent.breach[i] = 0
	if not _rivals.openers.is_empty() and _rivals.opens(i, attack):
		_breached = true
		_rivals.opened(attack)
	if not _shoal.banks.is_empty() and attack.source >= 0 and deals_damage:
		damage *= _shoal.worth(i, attack)
	var holed: bool = not _holes.needles.is_empty() and _holes.is_open(i)
	if holed:
		damage *= _holes.worth(i, attack)
	var plunders: bool = attack.technique != null and attack.can_react and _pouch.pouches.has(attack.source)
	if plunders:
		_pouch.before(i, attack)
	_at_weak = false
	var knocked: bool = deals_damage and _apply_damage(i, damage, attack_bit, attack.can_knock_down, attack.downed_multiplier, attack.can_react)
	_breached = false
	if not _holes.needles.is_empty() and deals_damage:
		_holes.pierced(i, attack)
	if not _scent.hunts.is_empty():
		_scent.struck(i, attack, deals_damage, _at_weak)
	if not _wiles.mirrors.is_empty() and deals_damage and _hp[i] > 0.0:
		_wiles.mirrored(i, attack, damage, attack_bit)
	if discharge:
		_queue_discharge(i)
	if attack.eats_burn > 0.0 and deals_damage and _hp[i] > 0.0 and _status[i] & STATUS_BURN != 0:
		_eat_burn(i, attack.eats_burn)
	if (attack.drinks_burn or attack.eats_state) and deals_damage:
		_heat.struck(i, attack, _struck_before)
	if reaped_here and attack.reap.kind == TechniqueData.Reap.CORRUPTED:
		_spend_weakness(i, TechniqueData.Strong.CORRUPTED)
	if attack.strong_spends and _is_strong(i, attack):
		_spend_weakness(i, attack.strong_against)
	# Passo M27: Coup de Grâce finisce chi resta sotto la soglia.
	if deals_damage and attack.execute_below > 0.0 and _hp[i] > 0.0 and _freeze_left[i] <= 0.0:
		_try_execute(i, attack)
	if burning:
		_burning_struck = true
		_burning_killed = _burning_killed or _hp[i] <= 0.0
	if _hp[i] <= 0.0:
		if attack.trace != null:
			_fruits.felled(i, attack)
		if attack.technique != null and attack.technique.next_bite_reach > 0.0:
			_wires.fell(_pos[i], attack)
		return knocked
	if attack.reopens_seconds > 0.0:
		_reopen(i, attack.reopens_seconds)
		if _hp[i] <= 0.0:
			return knocked
	var deep: bool = _locks != null and _locks.is_deep(i, attack)
	if attack.raises != null and _states_on(i) > 0:
		_apply_attack_states(i, attack.raises)
	_apply_attack_states(i, attack)
	if attack.trace != null or not attack.grips.is_empty():
		_fruits.touched(i, attack)
	if attack.burn_head_start > 0:
		_heat.head_start(i, attack)
	if deep:
		_locks.deepen(i, attack)
	if not _stubborn.is_empty() and deals_damage and _stubborn.has(attack.source):
		_peck(i, _stubborn[attack.source])
	if not _leftovers.is_empty() and attack.technique == null and _leftovers.has(attack.source):
		var eaten: AttackInfo = _leftovers[attack.source]
		_leftovers.erase(attack.source)
		_apply_attack_states(i, eaten)
	if attack.omen != null:
		_omens.struck(i, attack)
	if attack.technique != null:
		if attack.technique.marks_trophy:
			_trophies.struck(i, attack)
		_sowing.struck(i, attack)
		if attack.technique.changes_minds():
			_wiles.struck(i, attack)
		if attack.technique.thorn_seconds > 0.0:
			_heads.struck(i, attack)
		if attack.technique.flees_below > 0.0:
			_rivals.struck(i, attack)
		if attack.technique.wire_seconds > 0.0:
			_wires.struck(i, attack)
		if not _riders.is_empty():
			_riders.struck(i, attack)
	if attack.pole != 0:
		_poles.mark(i, attack.source, attack.pole)
	if attack.scrapes > 0 or attack.technique != null and attack.technique.scrapes > 0:
		_scrapes.struck(i, attack)
	if not _holes.needles.is_empty():
		_holes.struck(i, attack, holed)
	if plunders:
		_pouch.struck(i, attack)
	if attack.bubbles > 0 or _bubbles.total > 0:
		_bubbles.struck(i, attack)
	if attack.silk != null:
		_cocoons.silked(i, attack)
	else:
		_cocoons.struck(i, attack)
	if not _quills.holders.is_empty():
		_quills.struck(i, attack)
	if not _shoal.branchers.is_empty() and deals_damage and attack.damage > 0.0 and _shoal.branchers.has(attack.source):
		_shoal.smashed(i, attack.source)
	if attack.topples_held or not _notes.collectors.is_empty():
		_notes.after(i, attack)
	if attack.twist != null:
		_mixed.after(i, attack)
	elif _mixed.chews():
		_mixed.leave_chewed(i, attack)
	if attack.stretches_states > 0.0:
		_lengthen_states(i, attack.stretches_states, attack.stretch_max)
	if attack.renews_states:
		_renew_states(i)
	# Sinkhole: chi è a terra lì dentro ci resta finché non si richiude.
	if attack.hold_down > 0.0 and _state[i] == STATE_DOWNED and _fall_held[i] == 0:
		_fall_held[i] = 1
		_down_left[i] = maxf(_down_left[i], attack.hold_down * _effect_share(i))
	# Crystal Shower: il cristallo resta conficcato.
	if attack.lodge_max > 0 and deals_damage:
		_lodged[i] = mini(_lodged[i] + 1, attack.lodge_max)
		_lodge_left[i] = attack.lodge_seconds
		_lodge_hit[i] = attack
	# Tagliola: inchiodato, e la spinta che stava facendo si ferma.
	if attack.pin_seconds > 0.0:
		_trapped_now += 1
		_pin_left[i] = maxf(_pin_left[i], attack.pin_seconds * _effect_share(i))
		_knock[i] = Vector2.ZERO
	# Bear Trap: resta all'amo.
	if attack.hook_seconds > 0.0:
		_apply_hook(i, attack.hook_seconds)
	return knocked


# Powder Keg: il nemico i prende subito share volte il fuoco che gli restava, e se vive
# si spegne. Una bruciatura che non scade vale come una cresciuta fino in fondo.
func _eat_burn(i: int, share: float) -> void:
	var left: float = maxf(_burn_left[i], 0.0) if is_finite(_burn_left[i]) else _burn_growth_seconds * _burn_max_steps
	_apply_damage(i, _burn_dps[i] * left * share, 0, false, 1.0, false)
	if _hp[i] > 0.0:
		_burn_left[i] = 0.0
		_status[i] &= ~STATUS_BURN
		_write_look(i)


# Se il nemico i ha quello che la mossa raccoglie, prima del colpo.
func _is_reaped(i: int, reap: AttackInfo.Reap) -> bool:
	match reap.kind:
		TechniqueData.Reap.FALLEN:
			return _state[i] == STATE_DOWNED
		TechniqueData.Reap.CORRUPTED:
			return _status[i] & STATUS_CORRUPTED != 0
		TechniqueData.Reap.WEAKENED:
			return _status[i] & STATUS_WEAKENED != 0
		TechniqueData.Reap.ARMOR_BROKEN:
			return _status[i] & STATUS_ARMOR_BROKEN != 0
		TechniqueData.Reap.OVER_THINGS:
			for zone: Array in reap.zones:
				var length: float = (zone[1] as Vector2).distance_to(zone[2])
				var direction: Vector2 = ((zone[2] as Vector2) - (zone[1] as Vector2)) / length if length > 0.0001 else Vector2.ZERO
				if _inside_area(i, zone[0], zone[1], direction, length, zone[3], deg_to_rad(zone[3]) * 0.5):
					return true
	return false


# Quanti stati degli elementi ha addosso il nemico i.
func _states_on(i: int) -> int:
	var found: int = 0
	for bit: int in ELEMENT_BITS:
		if _status[i] & bit != 0:
			found += 1
	return found


# Il nemico i è nel vento di Headwind, che soffia verso way.
func _blow_on(i: int, way: Vector2, attack: AttackInfo) -> void:
	_wind_left[i] = WIND_HOLD_SECONDS
	_wind_way[i] = way.normalized()
	_wind_slow[i] = attack.wind_slow * _effect_share(i)


# Vero se il nemico i sta camminando contro il vento (chi è fermo o scappa no).
func _walks_upwind(i: int) -> bool:
	if _state[i] == STATE_DOWNED or _pin_left[i] > 0.0 or _status[i] & (STATUS_STUN | STATUS_TERROR) != 0 or _knock[i] != Vector2.ZERO:
		return false
	return (_tamer_pos - _pos[i]).dot(_wind_way[i]) < 0.0


# Vero se il colpo fa più male al nemico i per com'è messo adesso.
func _is_strong(i: int, attack: AttackInfo) -> bool:
	match attack.strong_against:
		TechniqueData.Strong.HELD:
			return _status[i] & (STATUS_SLOW | STATUS_STUN) != 0 or _pin_left[i] > 0.0
		TechniqueData.Strong.CONFUSED:
			return _status[i] & STATUS_CONFUSED != 0
		TechniqueData.Strong.ARMOR_BROKEN:
			return _status[i] & STATUS_ARMOR_BROKEN != 0
		TechniqueData.Strong.CORRUPTED:
			return _status[i] & STATUS_CORRUPTED != 0
	return false


# Il colpo ha usato quello che indeboliva il nemico i: finisce.
func _spend_weakness(i: int, against: TechniqueData.Strong) -> void:
	match against:
		TechniqueData.Strong.CONFUSED:
			_status[i] &= ~STATUS_CONFUSED
			_confuse_left[i] = 0.0
		TechniqueData.Strong.CORRUPTED:
			_status[i] &= ~STATUS_CORRUPTED
			_corrupt_left[i] = 0.0
	if _hp[i] > 0.0:
		_write_look(i)


# All'amo per seconds secondi di gioco (chi lo è già tiene la durata più lunga).
func _apply_hook(i: int, seconds: float) -> void:
	seconds *= _effect_share(i)
	var status: int = _status[i]
	if status & STATUS_HOOKED != 0:
		_hook_left[i] = maxf(_hook_left[i], seconds)
		return
	_hook_left[i] = seconds
	_status[i] = status | STATUS_HOOKED
	_write_look(i)


# Se il nemico i ha adesso lo stato di un elemento (Chomp).
func _has_element_state(i: int, state: TypeData.ElementState) -> bool:
	var bit: int = _state_bit(state)
	return bit != 0 and _status[i] & bit != 0


# Il bit di STATUS_ dello stato di un elemento (0 = nessuno).
static func _state_bit(state: TypeData.ElementState) -> int:
	match state:
		TypeData.ElementState.BURN:
			return STATUS_BURN
		TypeData.ElementState.SLOW:
			return STATUS_SLOW
		TypeData.ElementState.UNBALANCED:
			return STATUS_UNBALANCED
		TypeData.ElementState.WEAKENED:
			return STATUS_WEAKENED
		TypeData.ElementState.CONFUSED:
			return STATUS_CONFUSED
		TypeData.ElementState.CHARGED:
			return STATUS_CHARGED
		TypeData.ElementState.ARMOR_BROKEN:
			return STATUS_ARMOR_BROKEN
		TypeData.ElementState.CORRUPTED:
			return STATUS_CORRUPTED
	return 0


# Il posto di un bit (1 -> 0, 2 -> 1, 4 -> 2...).
static func _bit_index(bit: int) -> int:
	var k: int = 0
	while bit > 1:
		bit >>= 1
		k += 1
	return k


## Gli stati che il nemico i ha adesso (somma dei bit STATUS_), per le scene
## di prova: lettura sola, nessun sistema la usa.
func status_of(i: int) -> int:
	return _status[i] if i >= 0 and i < _count else 0


# Verso dove, e quanto (da 0 a 1 della spinta), il nemico i va da chi se lo tira addosso.
func _tugged(i: int, attack: AttackInfo) -> Vector2:
	var way: Vector2 = attack.tugs_to - _pos[i]
	return (way.limit_length(maxf(way.length() - TUG_ROOM, 0.0)) / attack.knockback).limit_length(1.0)


# Spinge il nemico i (vivo, non inchiodato) verso away di attack.knockback.
# Radici profonde: se il colpo ce l'ha e il nemico era sui rovi dello stesso
# autore (punto dai rovi della lumaca da poco) già prima di questo colpo
# (rooted, vedi _rooted_before), resta invece inchiodato sul posto.
func _push_away(i: int, away: Vector2, attack: AttackInfo, rooted: bool) -> void:
	if rooted:
		_pin_left[i] = maxf(_pin_left[i], _deep_roots[_thorn_source[i]].seconds * _effect_share(i))
		_knock[i] = Vector2.ZERO
		return
	if not _attractors.is_empty() and attack.technique != null and attack.source >= 0:
		away = _drawn_away(i, away, attack.knockback * _knock_taken(i))
	var push: Vector2 = away * attack.knockback * _knock_taken(i) * _cocoons.rolls(i)
	if attack.trace != null and attack.tugs_to.is_finite() and _knock[i].length_squared() > push.length_squared():
		return  # il risucchio continuo non taglia la spinta di un compagno
	_knock[i] = push
	if not _quills.skewerers.is_empty():
		_quills.pushed(i)
	if _locks != null:
		_locks.moved(i, attack.technique, _struck_before if _struck_last == i else _status[i])


## Le prede del pipistrello (HordePrey).
var _prey: HordePrey


## Da collegare ai segnali della squadra (SquadHunt).
func on_prey_sought(monster: int, near: Vector2, reach: float, big: bool) -> void:
	prey_seen.emit(monster, _prey.seen(near, reach, big))


func on_prey_grabbed(monster: int, at: Vector2, seconds: float, big: bool) -> void:
	_prey.grab(monster, at, seconds, big)


func on_prey_dropped(monster: int, at: Vector2, reach: float, blow: AttackInfo, spoiled: bool) -> void:
	_prey.drop(monster, at, reach, blow, spoiled)


func on_prey_let_go(monster: int) -> void:
	_prey.let_go(monster)


func on_prey_devoured(monster: int, technique: TechniqueData) -> void:
	_prey.devour(monster, technique)


func on_claws_moved(positions: PackedVector2Array, sizes: PackedFloat32Array) -> void:
	_prey.carried(positions, sizes)


## Da collegare al segnale crowd_sensed della squadra (HordeCrowd).
func on_crowd_sensed(monster: int, at: Vector2, brush: float, again: float, wide: float, way: Vector2) -> void:
	_crowd.feel(monster, at, brush, again, wide, way)


## Da collegare al segnale hurl_wanted del combattimento: Hoist prende il più grosso in a e lo lancia in to.
func on_hurl_wanted(technique: TechniqueData, source: int, a: Vector2, to: Vector2) -> void:
	_crowd.hurl(technique, source, a, to)


## Da collegare al segnale ash_kept della squadra: quanta cenere tiene il mostro (0 = niente).
func on_ash_kept(monster: int, most: int, seconds: float) -> void:
	_ash.kept(monster, most, seconds)


## Da collegare al segnale scent_followed della squadra (HordeScent). Risponde scent_told.
func on_scent_followed(monster: int, at: Vector2, elite_reach: float, reach: float, far_seconds: float, smell: float, strength: float, sim_delta: float) -> void:
	_scent.follow(monster, at, elite_reach, reach, far_seconds, smell, strength, sim_delta)


func on_scent_lost(monster: int) -> void:
	_scent.forget(monster)


## Da collegare al segnale prey_pointed della squadra (Follow the Leader).
func on_prey_pointed(monster: int, at: Vector2, radius: float, seconds: float) -> void:
	_scent.point_at(monster, at, radius, seconds)


## Da collegare al segnale balloon_wanted del combattimento (Hot Air).
func on_balloon_wanted(technique: TechniqueData, attack: AttackInfo, source: int, from: Vector2, to: Vector2) -> void:
	_balloon.start(technique, attack, source, from, to)


func on_balloon_stopped(source: int) -> void:
	_balloon.stop(source)


## Da collegare ai segnali della squadra sul grillo: cerca un rivale, non c'è più, lo lascia a chi entra.
func on_rival_sought(monster: int, at: Vector2, gauge: GaugeData, sim_delta: float) -> void:
	_rivals.seek(monster, at, gauge, sim_delta)


func on_rival_left(monster: int) -> void:
	_rivals.forget(monster)


func on_rival_tagged(leaving: int, entering: int) -> void:
	_rivals.tag(leaving, entering)


var _watchers_seen: bool = false


func _tell_watchers() -> void:
	var marks: Array[Array] = _rivals.watchers()
	if _watchers_seen or not marks.is_empty():
		watchers_told.emit(marks)
	_watchers_seen = not marks.is_empty()


## Da collegare ai segnali della squadra sulla canocchia: quanto fa una sua bolla, e quando non c'è più.
func on_bubbles_held(monster: int, gauge: GaugeData, damage: float, affinity: float, own: TypeData) -> void:
	_bubbles.hold(monster, gauge, damage, affinity, own)


func on_bubbles_left(monster: int) -> void:
	_bubbles.forget(monster)


## Da collegare ai segnali della squadra sul casuario: un sasso nuovo, un calcio al sasso più vicino a from, com'è
## il suo calcio, e quando non c'è più.
func on_stone_dug(monster: int, at: Vector2, most: int) -> void:
	_stones.dig(monster, at, most)


func on_stone_kicked(monster: int, from: Vector2, reach: float, toward: Vector2, road: float, attack: AttackInfo) -> void:
	var stone: HordeStones.Stone = _stones.nearest(monster, from, reach)
	if stone != null:
		_stones.kick(stone, toward, road, attack)


func on_kick_taught(monster: int, attack: AttackInfo, road: float) -> void:
	_stones.taught(monster, attack, road)


func on_stones_left(monster: int) -> void:
	_stones.forget(monster)


## Da collegare al segnale stones_wanted del combattimento (No Stone Unturned).
func on_stones_wanted(monster: int, at: Vector2, attack: AttackInfo) -> void:
	_stones.converge(monster, at, attack)


## Da collegare ai segnali della squadra sul cactus: dov'è e quanti figli ha sulla coda, quando non c'è più, e il figlio
## che vuole lanciare.
func on_kids_placed(monster: int, home: HordeKids.Home) -> void:
	_kids.placed(monster, home)


func on_kids_left(monster: int) -> void:
	_kids.forget(monster)


func on_kid_wanted(monster: int, from: Vector2, reach: float, blow: AttackInfo) -> void:
	_kids.throw(monster, from, reach, blow)


## Da collegare al segnale home_called del combattimento (Family Ties).
func on_home_called(monster: int, attack: AttackInfo, aimed: Vector2, size: float) -> void:
	_kids.call_home(monster, attack, aimed, size)


## Da collegare ai segnali della squadra sul calamaro volante: il pezzo di traversata, la scia nuova, la nuvola nera, e
## quando non c'è più.
func on_crossing_moved(monster: int, a: Vector2, b: Vector2, width: float, blow: AttackInfo, first: bool) -> void:
	_wakes.crossed(monster, a, b, width, blow, first)


func on_wake_dropped(wake: HordeWakes.Wake, most: int, gauge: GaugeData, blow: AttackInfo) -> void:
	_wakes.drop(wake, most, gauge, blow)


func on_ink_left(monster: int, at: Vector2, radius: float, seconds: float) -> void:
	_wakes.darken(monster, at, radius, seconds)


func on_wakes_left(monster: int) -> void:
	_wakes.forget(monster)


## Da collegare al segnale storm_wanted del combattimento (Perfect Storm).
func on_storm_wanted(monster: int, technique: TechniqueData, attack: AttackInfo) -> void:
	_wakes.storm(monster, technique, attack)


## Da collegare ai segnali della squadra sulla rana pescatrice: la corrente, le frustate, e quando non c'è più.
func on_wires_zapped(monster: int, pieces: Array[PackedVector2Array], radius: float, home: Vector2, reach: float, blow: AttackInfo) -> void:
	_wires.zap(monster, pieces, radius, home, reach, blow)


func on_wires_whipped(monster: int, ends: PackedVector2Array, prey: Vector2, radius: float, blow: AttackInfo) -> void:
	_wires.whip(monster, ends, prey, radius, blow)


func on_wires_cut(monster: int) -> void:
	_wires.forget(monster)


## Da collegare ai segnali della squadra sul chitone: quante scaglie bastano, dove sta, quando non c'è più, la rotolata
## che finisce prima, e quella con cui torna nella sua conca.
func on_scrape_taught(monster: int, needs: int, elite_needs: int, elite_worth: int, bonus: float) -> void:
	_scrapes.taught(monster, needs, elite_needs, elite_worth, bonus)


func on_plates_placed(monster: int, at: Vector2, by_tamer: bool) -> void:
	_scrapes.placed(monster, at, by_tamer)


func on_scrapes_left(monster: int) -> void:
	_scrapes.forget(monster)


func on_roll_stopped(monster: int) -> void:
	_scrapes.stop(monster)


func on_roll_home(monster: int, blow: AttackInfo, from: Vector2, to: Vector2, width: float, speed: float) -> void:
	_scrapes.start(monster, blow, from, to, width, speed, 0, 0.0, 1.0)


## Da collegare al segnale roll_wanted del combattimento (Get the Ball Rolling).
func on_roll_wanted(monster: int, technique: TechniqueData, attack: AttackInfo, from: Vector2, to: Vector2, width: float) -> void:
	_scrapes.start(monster, attack, from, to, width, technique.dash_speed, technique.bounces, technique.roll_reach, technique.again_share)


## Da collegare ai segnali della squadra sulla vespa: come punge, quando non c'è più, quando esce e rientra, e chi
## vuole pungere.
func on_needle_taught(monster: int, needle: HordeHoles.Needle) -> void:
	_holes.taught(monster, needle)


func on_needle_gone(monster: int) -> void:
	_holes.forget(monster)


func on_needle_out(monster: int, stays: bool) -> void:
	_holes.went_out(monster, stays)


func on_needle_back(monster: int) -> void:
	_holes.came_back(monster)


func on_stab_wanted(monster: int, from: Vector2, reach: float) -> void:
	_holes.aim(monster, from, reach)


## Da collegare ai segnali della squadra sulla fregata: dov'è la sua gola, quando non c'è più o la svuota, uno stato che
## ci mette lei, e chi cerca per la picchiata.
func on_pouch_placed(monster: int, pouch: HordePouch.Pouch) -> void:
	_pouch.placed(monster, pouch)


func on_pouch_gone(monster: int) -> void:
	_pouch.forget(monster)


func on_pouch_emptied(monster: int) -> void:
	_pouch.emptied(monster)


func on_state_gulped(monster: int, element: TypeData) -> void:
	_pouch.gulp(monster, element)


func on_stoop_wanted(monster: int, from: Vector2, reach: float) -> void:
	_pouch.stoop(monster, from, reach)


## Da collegare ai segnali della squadra, del combattimento e degli élite sul ragno palombaro: come tiene la campana,
## quando la lascia, il retino, dove la posa In over Your Head, e quando un élite la rompe.
func on_bell_tended(monster: int, tender: HordeBell.Tender) -> void:
	_bell.tended(monster, tender)


func on_bell_dropped(monster: int) -> void:
	_bell.dropped(monster)


func on_net_wanted(monster: int, from: Vector2, reach: float, blow: AttackInfo, crowd: float) -> void:
	_bell.net(monster, from, reach, blow, crowd)


func on_bell_wanted(monster: int, at: Vector2, radius: float) -> void:
	_bell.moved(monster, at, radius)


func on_bell_struck(monster: int) -> void:
	_bell.tear(monster)


## Da collegare ai segnali della squadra e del combattimento sulla megattera: com'è la sua marea, quando non c'è più,
## l'onda di Turn the Tide, l'anello di Swallow Whole.
func on_tide_tended(monster: int, tide: HordeTide.Tide) -> void:
	_tides.tended(monster, tide)


func on_tide_dropped(monster: int) -> void:
	_tides.dropped(monster)


func on_tide_wanted(monster: int, at: Vector2, radius: float, attack: AttackInfo) -> void:
	_tides.wave(monster, at, radius, attack)


func on_bubbles_blown(monster: int, at: Vector2, radius: float, seconds: float, technique: TechniqueData) -> void:
	_tides.bubbles(monster, at, radius, seconds, technique)


## Da collegare ai segnali della squadra e del combattimento sul granchio scultore: com'è il suo castello, quando non c'è
## più, le righe nella sabbia.
func on_works_tended(monster: int, works: HordeCastle.Works) -> void:
	_castles.tended(monster, works)


func on_works_dropped(monster: int) -> void:
	_castles.dropped(monster)


func on_sand_lines_changed(lines: Array[SandLine]) -> void:
	_castles.laid(lines)


## Da collegare ai segnali della squadra e degli élite sul ratto canguro.
func on_jumper_tended(monster: int, jumper: HordeHopper.Jumper) -> void:
	_hopper.tended(monster, jumper)


func on_jumper_dropped(monster: int) -> void:
	_hopper.dropped(monster)


func on_row_wanted(monster: int, from: Vector2, reach: float, kept: int) -> void:
	_hopper.start(monster, from, reach, kept)


func on_row_stretched(monster: int, more: int) -> void:
	_hopper.stretched(monster, more)


func on_row_cut(monster: int, at: Vector2) -> void:
	_hopper.cut(monster, at)


func on_row_lifted(monster: int) -> void:
	_hopper.lifted(monster)


func on_blow_dodged(monster: int, elite: int) -> void:
	_hopper.dodged(monster, elite)


## Da collegare ai segnali del combattimento e della squadra sulla perla del serpente.
func on_pearl_tossed(monster: int, at: Vector2, radius: float, attack: AttackInfo) -> void:
	_pearls.toss(monster, at, radius, attack)


func on_circuit_wanted(monster: int, technique: TechniqueData, attack: AttackInfo) -> void:
	_pearls.circuit(monster, technique, attack)


func on_gust_wanted(monster: int, at: Vector2, radius: float, push: float) -> void:
	_pearls.gust(monster, at, radius, push)


func on_rain_wanted(monster: int, element: TypeData, seconds: float) -> void:
	_pearls.rain(monster, element, seconds)


## Da collegare ai segnali della squadra e del combattimento sulla stella canestro: com'è adesso, quando lascia tutti, le
## bocche che si muovono, la rete di With Open Arms e i morsi di Bite Off More Than You Can Chew.
func on_eater_tended(monster: int, eater: HordeMouths.Eater) -> void:
	_mouths.tended(monster, eater)


func on_eater_dropped(monster: int) -> void:
	_mouths.dropped(monster)


func on_hug_wanted(monster: int, from: Vector2, attack: AttackInfo, open: PackedByteArray) -> void:
	_mouths.hug(monster, from, attack, open)


func on_embrace_wanted(monster: int, technique: TechniqueData, attack: AttackInfo, at: Vector2, way: Vector2) -> void:
	_mouths.open_net(monster, technique, attack, at, way)


func on_mouthful_wanted(monster: int, technique: TechniqueData, attack: AttackInfo, at: Vector2, radius: float) -> void:
	_mouths.mouthful(monster, technique, attack, at, radius)


## Da collegare ai segnali della squadra sul geco: com'è adesso, quando non c'è più, la sua manata da from, la coda che
## lascia in at.
func on_gecko_tended(monster: int, gecko: HordePoles.Gecko) -> void:
	_poles.tended(monster, gecko)


func on_gecko_dropped(monster: int) -> void:
	_poles.dropped(monster)


func on_slap_wanted(monster: int, from: Vector2, reach: float, attack: AttackInfo) -> void:
	var i: int = _poles.slap_target(from, reach)
	if i >= 0:
		slap_landed.emit(monster, _pos[i], attack)


func on_tail_left(monster: int, at: Vector2, radius: float, seconds: float) -> void:
	_poles.drop_tail(monster, at, radius, seconds)


## Da collegare al segnale rider_lent della squadra: quello che la mossa che sta per partire porta con sé.
func on_rider_lent(technique: TechniqueData, rider: HordeRiders.Rider) -> void:
	_riders.lent(technique, rider)


## Da collegare ai segnali della squadra sul diavolo spinoso: quanti morsi può prendere la testa finta, quando non
## c'è più, quando resta a terra, e il fiore di Heads or Tails.
func on_head_offered(monster: int, at: Vector2, radius: float, bites: int, sting: float, affinity: float) -> void:
	_heads.offer(monster, at, radius, bites, sting, affinity)


## Da collegare al segnale head_struck degli attacchi degli élite: ci ha picchiato contro lui.
func on_head_struck(monster: int, elite: int) -> void:
	var i: int = _elite_index(elite)
	if i != -1:
		_heads.stung(i, monster)


func on_head_gone(monster: int) -> void:
	_heads.forget(monster)


func on_head_left(monster: int, at: Vector2, bites: int, passive: PassiveData) -> void:
	_heads.leave(monster, at, bites, passive)


func on_flower_opened(monster: int, at: Vector2, radius: float, seconds: float) -> void:
	_heads.open_flower(monster, at, radius, seconds)


## Da collegare al segnale chase_wanted del combattimento (Hot Pursuit).
func on_chase_wanted(technique: TechniqueData, attack: AttackInfo, source: int, from: Vector2, aimed: Vector2) -> void:
	_chase.start(technique, attack, source, from, aimed)


## Da collegare ai segnali della squadra sul ghepardo.
func on_chase_stopped(source: int) -> void:
	_chase.stop(source)


func on_sprint_told(monster: int, at: Vector2, ready: bool) -> void:
	_chase.told(monster, at, ready)


func on_sprint_lost(monster: int) -> void:
	_chase.forget(monster)


## Da collegare al segnale table_cleared della squadra (Ultimo a tavola).
func on_table_cleared(_source: int, attack: AttackInfo, most: int) -> void:
	_trophies.clear_table(attack, most)


## Da collegare ai segnali della squadra sulla rana, e a cyclone_turned del combattimento.
func on_calm_told(monster: int, at: Vector2, points: int, full: bool, burst: int) -> void:
	_frogs.told(monster, at, points, full, burst)


func on_calm_lost(monster: int) -> void:
	_frogs.forget(monster)


func on_cyclone_turned(technique: TechniqueData, center: Vector2, inner: float, outer: float, sim_delta: float) -> void:
	_frogs.whirl(technique, center, inner, outer, sim_delta)


## Da collegare ai segnali della squadra sul nido del cuculo (HordeWiles). Risponde nest_told.
func on_nest_told(monster: int, at: Vector2, radius: float, most: int, seconds: float, rest: float) -> void:
	_wiles.nest(monster, at, radius, most, seconds, rest)


func on_nest_gone(monster: int) -> void:
	_wiles.nest_gone(monster)


func on_nest_sacrificed(monster: int, damage: float) -> void:
	_wiles.sacrifice(monster, damage)


func on_egg_hatched(monster: int, at: Vector2, seconds: float) -> void:
	_wiles.hatched(monster, at, seconds)


## Da collegare ai segnali della squadra sui richiami: l'uovo, la falsa luce, la piuma.
func on_bait_left(kind: HordeWiles.Bait, owner: int, at: Vector2, radius: float, seconds: float) -> void:
	_wiles.bait(kind, owner, at, radius, seconds)


func on_bait_gone(kind: HordeWiles.Bait, owner: int) -> void:
	_wiles.bait_gone(kind, owner)


## Da collegare al segnale fling_wanted del combattimento (Empty Nest).
func on_fling_wanted(technique: TechniqueData, attack: AttackInfo, source: int, a: Vector2, b: Vector2, angle: float) -> void:
	_flings.start(technique, attack, source, a, b, angle)


## Da collegare al segnale mirrors_wanted del combattimento (Hall of Mirrors).
func on_mirrors_wanted(at: Vector2, radius: float, seconds: float, share: float, source: int) -> void:
	_wiles.raise_mirrors(at, radius, seconds, share, source)


## Da collegare ai segnali della squadra sul banco del martin (HordeShoal). Risponde shoal_told.
func on_shoal_sought(monster: int, near: Vector2, reach: float, radius: float, gauge: GaugeData) -> void:
	_shoal.seek(monster, near, reach, radius, gauge)


func on_shoal_lost(monster: int) -> void:
	_shoal.forget(monster)


## Da collegare al segnale branches_told del combattimento: le cose della squadra (Contro il ramo).
func on_branches_told(spots: PackedVector2Array) -> void:
	_shoal.things = spots


## Da collegare ai segnali della squadra sugli aculei dell'istrice (HordeQuills). Risponde quills_told.
func on_quills_held(monster: int, at: Vector2, gauge: GaugeData, sting: float) -> void:
	_quills.hold(monster, at, gauge, sting)


func on_quills_lost(monster: int) -> void:
	_quills.forget(monster)


## Da collegare al segnale elite_dazed della squadra (Boccone indigesto): quell'élite resta stordito.
func on_elite_dazed(elite: int, seconds: float) -> void:
	var i: int = _elite_id.find(elite)
	if i >= 0 and i < _count and _hp[i] > 0.0:
		_apply_statuses(i, 0.0, 0.0, seconds)
		_write_look(i)


## Attrazione (scorpione): chi attira a sé i nemici che la squadra spinge, e da quanto lontano.
var _attractors: PackedVector2Array = PackedVector2Array()
var _attract_reach: float = 0.0


## Da collegare al segnale attractors_changed della squadra.
func on_attractors_changed(positions: PackedVector2Array, reach: float) -> void:
	_attractors = positions
	_attract_reach = reach


# Verso dove va davvero chi è spinto verso away di distance: se vicino c'è chi attira, verso di lui,
# senza superarlo.
func _drawn_away(i: int, away: Vector2, distance: float) -> Vector2:
	for at: Vector2 in _attractors:
		var gap: Vector2 = at - _pos[i]
		if gap.length() <= _attract_reach:
			return gap.normalized() * minf(maxf(gap.length() - 1.0, 0.0) / maxf(distance, 0.001), 1.0)
	return away


# Quanta strada fa il nemico i quando è spinto (1 = tutta).
func _knock_taken(i: int) -> float:
	return _kind_knockback[_type[i]] * _effect_share(i)


# Quanto vale sul nemico i quello che non è danno: sugli élite una parte sola.
func _effect_share(i: int) -> float:
	return _elite_share if _elite_id[i] >= 0 else 1.0


# Toglie HP a un nemico e, se serve, lo manda a terra. Risponde true se il
# colpo conta come knockdown.
# attack_bit è il bit del tipo del colpo: se il nemico è debole, il danno vale
# di più e, se il colpo può farlo (tecniche), il nemico va a terra.
# Chi è già a terra prende più danno ma non può essere rimandato a terra.
# Sbilanciato: il prossimo colpo di lancio di una tecnica (staggers: non gli
# scatti delle aree a terra, i graffi o i cristalli dopo il primo, i salti
# della catena) lo manda a terra anche senza debolezza (non se gli resiste), e
# lo sbilanciato si consuma.
# Un élite invece ha la barra di Squilibrio: va a terra al colpo numero
# stagger_hits sulla sua debolezza (o sbilanciato), e contano solo i colpi di
# lancio delle tecniche (staggers: quelli che possono fare reazione), non gli
# scatti delle aree che restano a terra né i salti della catena. Il suo
# knockdown non conta nella risposta: lo annuncia elite_knocked_down.
func _apply_damage(i: int, damage: float, attack_bit: int, can_knock_down: bool, downed_multiplier: float, staggers: bool) -> bool:
	# Passo M34: Fermo immagine, chi è fermo non prende danno.
	if _freeze_left[i] > 0.0:
		return false
	var weak: bool = _kind_weak_bits[_type[i]] & attack_bit != 0
	_at_weak = weak
	weak = weak or _breached
	var already_down: bool = _state[i] == STATE_DOWNED
	var resisted: bool = false
	if weak:
		damage *= type_chart.weakness_multiplier
	elif _kind_resist_bits[_type[i]] & attack_bit & ~_notes.stripped[i] != 0 and not _full_damage:
		# Resistenza: metà danno, e mai a terra (weak è falso).
		damage *= type_chart.resistance_multiplier
		resisted = true
	if already_down:
		damage *= combat_config.downed_damage_taken * downed_multiplier
		# Classe (Cacciatore): i colpi dei mostri valgono di più, l'All-Out no.
		if _hit_source >= 0:
			damage *= 1.0 + _downed_bonus
	damage *= _taken_multiplier(i)
	_hp[i] -= damage
	if not _ties.knots.is_empty():
		_ties.hurt(i, damage)
	if not _poles.stuck.is_empty():
		_poles.hurt(i, damage)
	if _elite_id[i] >= 0 and _hit_source >= 0:
		elite_damaged_by.emit(_elite_id[i], _hit_source, damage)
	if damage > _best_hit and _hit_source >= 0:
		_best_hit = damage
		_best_source = _hit_source
		_best_is_new = true
	# Passo M33a: di vetro, un colpo che lo lascia sotto la soglia lo manda in frantumi.
	if _m33a_on and _glass_left[i] > 0.0 and _hp[i] > 0.0 and _hp[i] < _kind_max_hp[_type[i]] * _glass_threshold[i]:
		_hp[i] = 0.0
	# Un colpo che lascia solo il segno non scrive numeri.
	if damage > 0.0:
		_flash_left[i] = _flash_seconds
	if damage > 0.0 and _hit_positions.size() < config.hit_reports_per_frame:
		_hit_positions.append(_pos[i])
		_hit_amounts.append(damage)
		_hit_colors.append(_bit_color.get(attack_bit, Color.WHITE))
		_hit_weak.append(1 if weak else 0)
	var unbalanced: bool = _status[i] & STATUS_UNBALANCED != 0 and can_knock_down and staggers and not resisted and not already_down
	var knocked: bool = (weak or unbalanced) and can_knock_down and not already_down
	var elite_knocked: bool = false
	var stagger_max: int = _kind_stagger_hits[_type[i]]
	# Lo sbilanciato se ne va col colpo che lo manda a terra (sull'élite, con
	# quello che aggiunge una tacca di Squilibrio).
	if unbalanced and _unbalance_falls[i] > 1:
		_unbalance_falls[i] -= 1
	elif unbalanced:
		_status[i] &= ~STATUS_UNBALANCED
		_unbalance_left[i] = 0.0
		if _hp[i] > 0.0:
			_write_look(i)
	if knocked and unbalanced and stagger_max <= 0 and _locks != null:
		_locks.fell(i, _hit_technique)
	if knocked and stagger_max > 0:
		knocked = false
		if staggers:
			_stagger[i] += 1
			if _stagger[i] >= stagger_max:
				# Squilibrio pieno: a terra, e la barra si riazzera.
				_stagger[i] = 0
				elite_knocked = true
				if unbalanced and _locks != null:
					_locks.fell(i, _hit_technique)
	if _hp[i] <= 0.0:
		_count_kill(i)
		if elite_knocked and combat_config.knockdown_counts_on_kill:
			elite_knocked_down.emit(_elite_id[i], _pos[i])
		return knocked and combat_config.knockdown_counts_on_kill
	if elite_knocked:
		elite_knocked_down.emit(_elite_id[i], _pos[i])
	if knocked or elite_knocked:
		_lay_down(i)
	return knocked


# Il nemico i va a terra senza che il colpo lo chieda da sé: un élite fa un passo verso la
# caduta. Il merito è di chi sta colpendo adesso.
func _topple(i: int) -> void:
	if _hp[i] <= 0.0 or _state[i] == STATE_DOWNED or _is_airborne(i):
		return
	var stagger_max: int = _kind_stagger_hits[_type[i]]
	if stagger_max <= 0:
		_lay_down(i)
		_report_knockdowns(1)
		return
	_stagger[i] += 1
	if _stagger[i] >= stagger_max:
		_stagger[i] = 0
		elite_knocked_down.emit(_elite_id[i], _pos[i])
		_lay_down(i)


# Il nemico i va a terra.
func _lay_down(i: int) -> void:
	_state[i] = STATE_DOWNED
	_down_left[i] = _knockdown_seconds
	_down_age[i] = 0.0
	_rise_left[i] = 0.0
	# Cade all'indietro, dalla parte opposta al domatore.
	_fall_right[i] = 1 if _pos[i].x >= _tamer_pos.x else 0
	_write_look(i)
	if _fell_positions.size() < config.hit_reports_per_frame:
		_fell_positions.append(_pos[i])
		_fell_heights.append(_kind_draw_half[_type[i]] * 2.0)
	if _notes.kickers.has(_hit_source):
		_notes.kicked_off(i)
	_burst_lodged(i)


# Il nemico i è caduto coi cristalli addosso: scoppiano tutti, solo su di lui.
func _burst_lodged(i: int) -> void:
	var crystals: AttackInfo = _lodge_hit[i]
	if crystals == null or _hp[i] <= 0.0:
		return
	var total: float = crystals.lodge_damage * _lodged[i]
	_drop_lodged(i)
	var source: int = _hit_source
	var by: TechniqueData = _hit_technique
	_set_hitter(crystals.source, crystals.technique)
	_apply_damage(i, total, _type_bit.get(crystals.attack_type, 0), false, 1.0, false)
	_set_hitter(source, by)
	lodged_burst.emit(_pos[i], crystals)


# Il nemico i è sui rovi: paga la strada fatta dall'ultimo sguardo, un'unità
# alla volta. Chi sta fermo non si fa niente. Su due rovi insieme paga una volta.
func _walk_on_thorns(i: int, attack: AttackInfo, attack_bit: int) -> void:
	if attack.thorns and _hit_source >= 0:
		_thorn_source[i] = _hit_source
		_thorn_time[i] = _anim_time
	if _anim_time - _walk_time[i] < WALK_GAP_SECONDS and _walk_time[i] >= 0.0:
		_walked[i] += _pos[i].distance_to(_walk_from[i])
	_walk_from[i] = _pos[i]
	_walk_time[i] = _anim_time
	if _walked[i] < 1.0:
		return
	var road: float = _walked[i]
	_walked[i] = 0.0
	_apply_damage(i, attack.damage * road, attack_bit, false, 1.0, false)


# Il nemico i è dentro un'area che gli fa dps danni al secondo (vale la più forte).
func _note_wound(i: int, dps: float, bit: int) -> void:
	if dps >= _wound_dps[i] or _anim_time - _wound_time[i] > WOUND_FRESH_SECONDS:
		_wound_dps[i] = dps
		_wound_bit[i] = bit
		_wound_time[i] = _anim_time


# Rend: tanti secondi di bruciatura, e dell'area in cui sta, tutti subito.
func _reopen(i: int, seconds: float) -> void:
	if _status[i] & STATUS_BURN != 0:
		_apply_damage(i, _burn_dps[i] * seconds, 0, false, 1.0, false)
	if _hp[i] > 0.0 and _anim_time - _wound_time[i] <= WOUND_FRESH_SECONDS:
		_apply_damage(i, _wound_dps[i] * seconds, _wound_bit[i], false, 1.0, false)


# Evil Eye: quello che resta di ogni stato vale tante volte tanto (sugli élite metà
# dell'allungo), mai oltre most secondi; chi dura già di più non cambia.
func _lengthen_states(i: int, times: float, most: float) -> void:
	var by: float = 1.0 + (times - 1.0) * _effect_share(i)
	for bit: int in TIMED_BITS:
		if _status[i] & bit != 0:
			var left: float = _state_left(i, bit)
			_set_state_left(i, bit, maxf(left, minf(left * by, most)))


# Rend con la sua alterazione: gli stati degli elementi che ha ripartono da capo.
func _renew_states(i: int) -> void:
	for element: TypeData in _type_bit:
		var bit: int = _state_bit(element.element_state)
		if bit != 0 and _status[i] & bit != 0:
			_set_state_left(i, bit, maxf(_state_left(i, bit), element.state_seconds))


func _state_left(i: int, bit: int) -> float:
	match bit:
		STATUS_SLOW:
			return _slow_left[i]
		STATUS_BURN:
			return _burn_left[i]
		STATUS_UNBALANCED:
			return _unbalance_left[i]
		STATUS_WEAKENED:
			return _weaken_left[i]
		STATUS_CONFUSED:
			return _confuse_left[i]
		STATUS_CHARGED:
			return _charge_left[i]
		STATUS_ARMOR_BROKEN:
			return _armor_left[i]
		STATUS_CORRUPTED:
			return _corrupt_left[i]
		STATUS_STUN:
			return _stun_left[i]
		STATUS_TERROR:
			return _terror_left[i]
	return 0.0


func _set_state_left(i: int, bit: int, seconds: float) -> void:
	match bit:
		STATUS_SLOW:
			_slow_left[i] = seconds
		STATUS_BURN:
			_burn_left[i] = seconds
		STATUS_UNBALANCED:
			_unbalance_left[i] = seconds
		STATUS_WEAKENED:
			_weaken_left[i] = seconds
		STATUS_CONFUSED:
			_confuse_left[i] = seconds
		STATUS_CHARGED:
			_charge_left[i] = seconds
		STATUS_ARMOR_BROKEN:
			_armor_left[i] = seconds
		STATUS_CORRUPTED:
			_corrupt_left[i] = seconds
		STATUS_STUN:
			_stun_left[i] = seconds
		STATUS_TERROR:
			_terror_left[i] = seconds


func _drop_lodged(i: int) -> void:
	_lodged[i] = 0
	_lodge_left[i] = 0.0
	_lodge_hit[i] = null


# Annuncia i nemici mandati a terra da un colpo (coi colpi legati HordeLinks
# distingue chi cade lungo i fili).
func _report_knockdowns(count: int) -> void:
	enemies_knocked_down.emit(count)


# Quanto più danno prende il nemico i per i suoi stati: armatura rotta,
# corrotto. Vale per i colpi e per il danno nel tempo.
func _taken_multiplier(i: int) -> float:
	var multiplier: float = 1.0
	if _scrapes.on:
		multiplier *= _scrapes.taken(i)
	if _status[i] & STATUS_ARMOR_BROKEN != 0:
		multiplier *= 1.0 + _armor_bonus[i]
	if _status[i] & STATUS_CORRUPTED != 0:
		multiplier *= 1.0 + _corrupted_bonus * _corrupt_power[i]
	return multiplier


# Un nemico è appena arrivato a 0 HP: si conta, e se stava bruciando la sua
# bruciatura finisce qui.
func _count_kill(i: int) -> void:
	_dead_pending += 1
	_defeated_total += 1
	if not _mouths.grips.is_empty() or not _mouths.chews.is_empty():
		_mouths.fell(i)
	_kill_sources.append(_hit_source)
	_kill_techniques.append(_hit_technique)
	_kill_kinds.append(enemy_types[_type[i]])
	_kill_corrupted.append(1 if _status[i] & STATUS_CORRUPTED != 0 else 0)
	_kill_causes.append(_hit_cause)
	_kill_positions.append(_pos[i])
	_m34_on_kill(i)  # Passo M34: Mutazione, esplode
	_omens.died(i)
	_notes.died(i)
	_sowing.died(i)
	_ash.died(i)
	_scent.died(i)
	_trophies.died(i)
	_cocoons.died(i)
	_rivals.died(i)
	_bubbles.died(i)
	_heads.died(i)
	_castles.died(i)
	if not _holes.needles.is_empty():
		_holes.died(i)
	if not _ties.knots.is_empty():
		_ties.died(i)
	if not _pouch.pouches.is_empty() and _status[i] != 0:
		_pouch.died(i)
	if not _scavengers.is_empty() and _scavengers.has(_hit_source) and _states_on(i) > 0:
		_leftovers[_hit_source] = _eaten_states(i)
	var passed: AttackInfo = _pass_attack[i]
	if passed != null:
		_pass_attack[i] = null
		if _has_element_state(i, passed.attack_type.element_state):
			_passes.append([_pos[i], passed])
	if _status[i] & STATUS_BURN != 0:
		_report_burn_end(i, true)
	if _elite_id[i] >= 0:
		_begin_defeat(i)
	else:
		_report_death(i)


# Un élite è appena arrivato a 0 HP: invece di sparire resta a terra,
# sdraiato, per i secondi dei suoi dati (lì arriverà il patto). Perde stati,
# segno e Squilibrio; con la vita a 0 nessun colpo, mira o domanda lo trova più,
# e il ciclo non lo muove, non lo fa attaccare e non lo fa urtare (vedi
# _is_defeated_elite). Il conto dell'uccisione l'ha già fatto _count_kill, una
# volta sola; alla fine del tempo sparisce senza contare di nuovo (_end_defeat).
func _begin_defeat(i: int) -> void:
	var seconds: float = _kind_defeated_seconds[_type[i]]
	_defeat_ids.append(_elite_id[i])
	_defeat_positions.append(_pos[i])
	_defeat_kinds.append(enemy_types[_type[i]])
	_defeat_sources.append(_hit_source)
	_defeat_seconds.append(seconds)
	if seconds <= 0.0:
		_report_death(i)
		_removed_ids.append(_elite_id[i])
		_removed_positions.append(_pos[i])
		return
	_defeat_left[i] = seconds
	_lying_elites += 1
	var was_lying: bool = _state[i] == STATE_DOWNED
	_state[i] = STATE_DOWNED
	_down_left[i] = INF
	_rise_left[i] = 0.0
	_status[i] = 0
	_mark[i] = 0
	_mark_left[i] = 0.0
	_second_mark[i] = 0
	_second_shown[i] = 0
	_stagger[i] = 0
	_knock[i] = Vector2.ZERO
	_pin_left[i] = 0.0
	_vel[i] = Vector2.ZERO
	_pop_left[i] = 0.0
	if not was_lying:
		# Cade come per un knockdown, dalla parte opposta al domatore.
		_down_age[i] = 0.0
		var side: Vector2 = _screen_side() if _can_return(i) else Vector2.RIGHT
		_fall_right[i] = 1 if (_pos[i] - _tamer_pos).dot(side) >= 0.0 else 0
		if _fell_positions.size() < config.hit_reports_per_frame:
			_fell_positions.append(_pos[i])
			_fell_heights.append(_kind_draw_half[_type[i]] * 2.0)
	if _can_return(i):
		_return[i] = Return.FALLING
		_return_left[i] = maxf(_fall_seconds - _down_age[i], 0.001)
	# Sulla mappa il corpo finisce dove il domatore arriva a piedi: il patto si può fare sempre.
	_bring_down(i, _elite_lift(i))
	_defeat_positions[-1] = _pos[i]
	_write_look(i)


# Il tempo a terra dell'élite sconfitto i è finito: sparisce con lo sbuffo e
# al prossimo giro esce dagli array (senza contare di nuovo l'uccisione).
func _end_defeat(i: int) -> void:
	_defeat_left[i] = 0.0
	_dead_pending += 1
	_lying_elites -= 1
	var body: Vector2 = _lying_center(i)
	if _purifying[i] == 1:
		# Patto fatto: è tornato carino e se ne va in una luce, non con lo sbuffo.
		_purified_ids.append(_elite_id[i])
		_purified_positions.append(body)
		_purified_heights.append(_fallen_height(i))
	elif _return[i] != Return.DONE and _died_positions.size() < config.hit_reports_per_frame:
		# (Chi è tornato piccolo scappa: niente sbuffo.)
		_died_positions.append(body)
		_died_heights.append(_kind_draw_half[_type[i]] * 2.0)
		_died_colors.append(_kind_color[_type[i]])
	_removed_ids.append(_elite_id[i])
	_removed_positions.append(_pos[i])
	_return_stage.erase(_elite_id[i])


# Vero per un élite sconfitto: a terra in attesa di sparire, o appena sparito
# (vita 0). Il ciclo non lo muove, non lo mette nella griglia, non lo fa
# attaccare né urtare, e non lo conta fra i nemici a tiro. La stessa regola è scritta per esteso
# in altri tre posti, tutti in _update_enemies, dove una chiamata a testa pesa: in cima al primo
# giro, in cima a quello della folla, e nel terzo (al contrario) prima del contatto col domatore.
# Chi la cambia qui la cambia anche lì.
func _is_defeated_elite(i: int) -> bool:
	return _hp[i] <= 0.0 and _elite_id[i] >= 0


# Dove sta il corpo di un nemico sdraiato sul fianco (x = X, y = Z): spostato
# di mezza altezza dalla parte in cui è caduto.
func _lying_center(i: int) -> Vector2:
	if _return[i] == Return.DONE:
		return _pos[i]
	var half: float = _kind_draw_half[_type[i]]
	var side: Vector2 = Vector2.RIGHT if _return[i] == Return.NONE else _screen_side()
	return _pos[i] + side * (half if _fall_right[i] == 1 else -half)


# La destra dello schermo, sul terreno.
func _screen_side() -> Vector2:
	return Vector2(_quad_basis.x.x, _quad_basis.x.z)


# --- L'élite battuto torna piccolo ---

func _can_return(i: int) -> bool:
	if return_config == null:
		return false
	var kind: EnemyData = enemy_types[_type[i]]
	var line: MonsterData = kind.monster
	return line != null and kind.stage_data() != null and not kind.stage_data().rig.is_empty() and not line.stages[0].rig.is_empty()


# Il suo tempo a terra comincia quando ha finito.
func _step_return(i: int, sim_delta: float) -> void:
	_return_left[i] -= sim_delta
	while _return_left[i] <= 0.0 and _return[i] < Return.DONE:
		_return[i] += 1
		var kind: EnemyData = enemy_types[_type[i]]
		var to_stage: int = mini(_return_stage.get(_elite_id[i], 0), kind.stage - 1)
		match _return[i]:
			Return.HOLDING:
				_return_left[i] += return_config.hold_seconds
				_return_spots[_elite_id[i]] = _lying_center(i)
				_return_news.append([elite_returning, _elite_id[i], kind, to_stage, _pos[i], _lying_center(i), _kind_draw_half[_type[i]] * _grown(i) * 2.0, _facing_right[i] == 1])
			Return.CHANGING:
				_return_left[i] += return_config.change_seconds
				_return_news.append([elite_body_left, _elite_id[i]])
			Return.DONE:
				_pos[i] = _return_spots[_elite_id[i]]
				_return_spots.erase(_elite_id[i])
				_return_news.append([elite_returned, _elite_id[i], _pos[i], _returned_height(i)])


# Sta ancora tornando piccolo: il patto non si può fare e il suo tempo non passa.
func _is_returning(i: int) -> bool:
	return _return[i] > Return.NONE and _return[i] < Return.DONE


# Steso così com'è finché non lo si lascia andare: né tempo né ritorno (la brughiera lo ridefinisce).
func _stays_down(_i: int) -> bool:
	return false


# Quanto è alto adesso chi è tornato piccolo.
func _returned_height(i: int) -> float:
	var kind: EnemyData = enemy_types[_type[i]]
	return kind.monster.stages[mini(_return_stage.get(_elite_id[i], 0), kind.stage - 1)].sprite_size


# Quanto è alto il corpo di un élite battuto: steso, più o meno quanto è largo il disegno.
func _fallen_height(i: int) -> float:
	return _returned_height(i) if _return[i] == Return.DONE else _kind_draw_half[_type[i]] * 2.0 * LYING_HEIGHT


# Al suo posto c'è la controfigura: qui non si disegna, né lui né l'ombra.
func _hide_drawing(i: int) -> void:
	var b: int = i * STRIDE
	for k: int in 3:
		_buffer[b + k] = 0.0
		_buffer[b + 4 + k] = 0.0
		_buffer[b + 8 + k] = 0.0


# L'élite i non è più in volo, o il nemico i è steso, dove magari non può stare (sopra una roccia,
# o sull'acqua): da adesso sta nel punto giusto più vicino, e il disegno ci scivola dalla quota lift
# nel tempo della caduta. Senza una mappa con gli ostacoli resta dov'è.
func _bring_down(i: int, lift: float) -> void:
	var shape: MapShape = _obstacles()
	if shape == null:
		return
	var from: Vector2 = _pos[i]
	var to: Vector2 = _lying_place(i, shape) if _state[i] == STATE_DOWNED else shape.nearest_free(from, _floats(i))
	_pos[i] = to
	# Se scivolava già, riparte da dove si vede.
	var shown: Vector3 = _slide(i) + Vector3(from.x - to.x, lift, from.y - to.y)
	if shown != Vector3.ZERO:
		_slide_from[i] = shown
		_slide_left[i] = _fall_seconds


# Dove si stende il nemico i. Di uno comune contano i piedi, che devono stare dove si cammina (da lì
# si rialza): basta una domanda, e ne possono cadere cento nello stesso fotogramma. Di un élite conta
# anche il corpo, spostato di mezzo disegno: si aggiustano prima il corpo e poi i piedi, qualche
# volta, e se in due non ci stanno vince il corpo se è battuto (è lì che si fa il patto), se no i piedi.
func _lying_place(i: int, shape: MapShape) -> Vector2:
	if _elite_id[i] < 0:
		return shape.nearest_free(_pos[i], false)
	var side: Vector2 = _lying_center(i) - _pos[i]
	var body: Vector2 = _pos[i] + side
	for k: int in LYING_TRIES:
		body = shape.nearest_free(body, false)
		if shape.is_free(body - side, false):
			return body - side
		body = shape.nearest_free(body - side, false) + side
	return shape.nearest_free(body, false) - side if _is_defeated_elite(i) else body - side


# Di quanto il disegno del nemico i è ancora lontano da dove sta (x, quota, z): di lato a passo
# uguale, e giù sempre più svelto.
func _slide(i: int) -> Vector3:
	if _slide_left[i] <= 0.0 or _fall_seconds <= 0.0:
		return Vector3.ZERO
	var left: float = _slide_left[i] / _fall_seconds
	return Vector3(_slide_from[i].x * left, _slide_from[i].y * left * (2.0 - left), _slide_from[i].z * left)


# Sposta il disegno già scritto del nemico i di quanto gli manca, un fotogramma dopo: di lato sul
# terreno, e in alto lungo il cartoncino.
func _draw_slide(i: int, sim_delta: float) -> void:
	_slide_left[i] = maxf(_slide_left[i] - sim_delta, 0.0)
	var away: Vector3 = _slide(i)
	var offset: Vector3 = Vector3(away.x, 0.0, away.z) + _quad_basis.y * away.y
	var b: int = i * STRIDE
	_buffer[b + 3] += offset.x
	_buffer[b + 7] += offset.y
	_buffer[b + 11] += offset.z


# Chi sta colpendo adesso (vedi _hit_source): un colpo normale.
func _set_hitter(source: int, technique: TechniqueData) -> void:
	_hit_source = source
	_hit_technique = technique
	_hit_cause = KILL_HIT


func _report_burn_end(i: int, died: bool) -> void:
	_burn_end_positions.append(_pos[i])
	_burn_end_max_hp.append(_kind_max_hp[_type[i]])
	_burn_end_died.append(1 if died else 0)
	_burn_end_sources.append(_burn_source[i])
	_burn_end_elites.append(1 if _elite_id[i] >= 0 else 0)
# Avvisa gli obiettivi delle mosse di quello che ha fatto il colpo di source
# appena applicato (reazioni comprese), e riazzera i conti.
func _report_goal_counts(source: int, knocked_down: int) -> void:
	_omens.report(source)
	_heat.report(source)
	if knocked_down > 0:
		enemies_knocked_down_by.emit(knocked_down, source)
	if _slowed_now > 0:
		enemies_slowed.emit(_slowed_now, source)
	if _corrupted_now > 0:
		enemies_corrupted.emit(_corrupted_now, source)
	if _confused_now > 0:
		enemies_confused.emit(_confused_now, source)
	if _charged_now > 0:
		enemies_charged.emit(_charged_now, source)
	if _trapped_now > 0:
		enemies_trapped.emit(_trapped_now, source)
	if _burns_grown_now > 0:
		burns_grown.emit(_burns_grown_now, source)
	if _hooked_struck_now > 0:
		hooked_struck.emit(_hooked_struck_now, source, _hooked_struck_technique)
	_hooked_struck_now = 0
	_hooked_struck_technique = null
	_slowed_now = 0
	_corrupted_now = 0
	_confused_now = 0
	_charged_now = 0
	_trapped_now = 0
	_burns_grown_now = 0


# Segna un nemico appena eliminato, per l'effetto di chi lo disegna.
func _report_death(i: int) -> void:
	if _died_positions.size() < config.hit_reports_per_frame:
		_died_positions.append(_pos[i])
		_died_heights.append(_kind_draw_half[_type[i]] * 2.0)
		_died_colors.append(_kind_color[_type[i]])


# Uno sprite che cade, sta a terra o si rialza: il riquadro ruota attorno ai
# piedi, sul piano che guarda la camera. lying va da 0 (in piedi) a 1 (sdraiato
# sul fianco), lift è quanto è sollevato da terra (in quota dell'altezza).
func _write_lying(i: int, p: Vector2, lying: float, lift: float) -> void:
	var r: float = _kind_draw_half[_type[i]] * _grown(i)  # Passo M34
	var angle: float = lying * PI * 0.5 * (1.0 if _fall_right[i] == 1 else -1.0)
	var right: Vector3 = _quad_basis.x
	var up: Vector3 = _quad_basis.y
	var x_axis: Vector3 = (right * cos(angle) - up * sin(angle)) * r * 2.0
	var y_axis: Vector3 = (right * sin(angle) + up * cos(angle)) * r * 2.0
	# I piedi restano dove sono; sdraiato, si alza quel tanto che basta a non affondare.
	var center: Vector3 = Vector3(p.x, 0.0, p.y) + y_axis * 0.5 + up * r * 2.0 * (lift + LYING_LIFT * absf(sin(angle)))
	var b: int = i * STRIDE
	_buffer[b] = x_axis.x
	_buffer[b + 1] = y_axis.x
	_buffer[b + 3] = center.x
	_buffer[b + 4] = x_axis.y
	_buffer[b + 5] = y_axis.y
	_buffer[b + 7] = center.y
	_buffer[b + 8] = x_axis.z
	_buffer[b + 9] = y_axis.z
	_buffer[b + 11] = center.z


# Lascia su un nemico il segno di un elemento (il suo numero nella tabella):
# sostituisce quello che c'era e fa ripartire il tempo, che dura
# seconds_multiplier volte il solito (Padrona dell'acqua: 2). Con 0 non fa niente.
func _set_mark(i: int, mark: int, seconds_multiplier: float = 1.0, affinity: float = 1.0, uses: int = 1, of_move: bool = false) -> void:
	if mark == 0:
		return
	if _mark[i] != mark or uses >= _mark_uses[i]:
		_mark_uses[i] = uses
		_mark_worth[i] = 1.0
	# Rinnovato con lo stesso elemento, resta il più forte dei due.
	_mark_power[i] = maxf(_mark_power[i], affinity) if _mark[i] == mark else affinity
	# Un attacco base non accorcia il segno della mossa del suo stesso elemento.
	var lasts: float = _mark_time(of_move) * seconds_multiplier
	_mark_left[i] = maxf(_mark_left[i], lasts) if _mark[i] == mark else lasts
	if _mark[i] != mark:
		_mark[i] = mark
		_write_look(i)


# Quanto resta un segno: quello di una mossa più di quello di un attacco base.
func _mark_time(of_move: bool) -> float:
	return type_chart.move_mark_seconds if of_move and type_chart.move_mark_seconds > 0.0 else type_chart.mark_seconds


# Il segno che lascia il colpo attack.
func _mark_from(i: int, mark: int, attack: AttackInfo) -> void:
	if attack.mark_once != 0:
		if _mark_once[i] == attack.mark_once:
			return
		_mark_once[i] = attack.mark_once
	if not _twin_markers.is_empty() and _keep_twin(i, mark, attack):
		return
	_set_mark(i, mark, 1.0, attack.affinity, attack.mark_uses, attack.technique != null)


# Doppia traccia: il segno di chi ha la passiva e quello di un altro stanno insieme sul
# nemico i. Vero se il segno nuovo era già il secondo: si rinnova e basta.
func _keep_twin(i: int, mark: int, attack: AttackInfo) -> bool:
	var mine: int = 1 if _twin_markers.has(attack.source) else 0
	if mark != 0 and mark == _second_mark[i]:
		_second_left[i] = maxf(_second_left[i], _mark_time(attack.technique != null))
		return true
	if mark != 0 and _mark[i] != 0 and _mark[i] != mark and (mine == 1 or _mark_twin[i] == 1):
		_second_mark[i] = _mark[i]
		_second_left[i] = _mark_left[i]
		_any_second = true
	_mark_twin[i] = mine
	return false


# La reazione del secondo segno col colpo di elemento mark (-1 = niente): lo consuma.
func _second_reaction(i: int, mark: int, first: int) -> int:
	if _second_mark[i] == 0 or mark == 0:
		return -1
	var reaction: int = _reaction_of[_second_mark[i] * ELEMENT_SLOTS + mark]
	if reaction == -1 or reaction == first:
		return -1
	_second_mark[i] = 0
	_second_shown[i] = 0
	if _hp[i] > 0.0:
		_write_look(i)
	return reaction


# Puntiglio: un altro colpo di fila sul nemico i; ogni tanti gli rompe l'armatura.
func _peck(i: int, passive: PassiveData) -> void:
	_pecks[i] = _pecks[i] + 1 if _anim_time - _peck_time[i] <= PECK_GAP_SECONDS else 1
	_peck_time[i] = _anim_time
	if _pecks[i] < passive.count:
		return
	_pecks[i] = 0
	for element: TypeData in _type_bit:
		if element.element_state == TypeData.ElementState.ARMOR_BROKEN:
			_apply_armor_break(i, element.state_amount, element.state_seconds)


# Mangia tutto: gli stati che il nemico i aveva quando è stato sbranato.
func _eaten_states(i: int) -> AttackInfo:
	var bite: AttackInfo = AttackInfo.new()
	bite.passes_states = 1.0
	bite.source = _hit_source
	return _copied_states(i, bite)


# Il segno del nemico i ha fatto scattare una reazione: se ne va, o (Ripple)
# resta per la prossima, che vale metà.
func _spend_mark(i: int) -> void:
	_spent_worth[i] = _mark_worth[i]
	if not _frogs.stills.is_empty() and _frogs.keeps_mark(i):
		return
	_mark_uses[i] = maxi(_mark_uses[i], 1) - 1
	if _mark_uses[i] <= 0:
		_mark[i] = 0
	_mark_worth[i] *= states_config.second_time_share if states_config != null else 1.0


# Mette o rinnova gli stati a tempo di un nemico. Una durata a 0 lascia lo
# stato com'è. Chi è già rallentato tiene il rallentamento più forte. Sugli
# élite il rallentamento è meno forte e lo stordimento più corto, se il colpo
# non ha già un numero suo per loro (own_numbers).
func _apply_statuses(i: int, slow_fraction: float, slow_seconds: float, stun_seconds: float, own_numbers: bool = false) -> void:
	if not own_numbers:
		slow_fraction *= _effect_share(i)
		stun_seconds *= _effect_share(i)
	var status: int = _status[i]
	var updated: int = status
	if slow_seconds > 0.0:
		var factor: float = 1.0 - slow_fraction
		if status & STATUS_SLOW != 0:
			_slow_factor[i] = minf(_slow_factor[i], factor)
			_slow_left[i] = maxf(_slow_left[i], slow_seconds)
		else:
			_slowed_now += 1
			if _locks != null:
				_locks.slowed(i, _hit_technique)
			_slow_factor[i] = factor
			_slow_left[i] = slow_seconds
		_slow_source[i] = _hit_source
		updated |= STATUS_SLOW
	if stun_seconds > 0.0:
		if status & STATUS_STUN == 0:
			_stun_left[i] = 0.0
			_stone[i] = 0
		_stun_left[i] = maxf(_stun_left[i], stun_seconds)
		updated |= STATUS_STUN
	if updated != status:
		_status[i] = updated
		_write_look(i)


# Mette sul nemico i (vivo) tutti gli stati che porta il colpo attack.
# Se il nemico i ha già avuto questo colpo, che vale una volta sola a testa; se no se lo segna.
func _had_once(i: int, attack: AttackInfo) -> bool:
	if attack.state_once == 0:
		return false
	if _state_once[i] == attack.state_once:
		return true
	_state_once[i] = attack.state_once
	return false


func _apply_attack_states(i: int, attack: AttackInfo) -> void:
	if not _notes.contagious.is_empty():
		_notes.infects(attack, _hit_source)
	if attack.pass_radius > 0.0 and attack.attack_type != null:
		_pass_attack[i] = attack
	# I rovi di un mostro: chi l'ha punto e quando (Radici profonde).
	if attack.thorns and _hit_source >= 0:
		_thorn_source[i] = _hit_source
		_thorn_time[i] = _anim_time
	if attack.slow_seconds > 0.0 or attack.stun_seconds > 0.0:
		_apply_statuses(i, attack.slow_fraction, attack.slow_seconds, attack.stun_seconds)
		if attack.stun_seconds > 0.0:
			_stunned_now += 1
			if attack.petrifies and _stone[i] == 0:
				_stone[i] = 1
				_write_look(i)
			if attack.latches:
				latched.emit(attack.source, _pos[i], _radius[i], _stun_left[i])
	if attack.armor_break_seconds > 0.0 and attack.armor_break_bonus > 0.0:
		_apply_armor_break(i, attack.armor_break_bonus, attack.armor_break_seconds)
	var burns_already: bool = _status[i] & STATUS_BURN != 0
	if attack.burn_hold_seconds > 0.0 and burns_already:
		_burn_left[i] = maxf(_burn_left[i], attack.burn_hold_seconds)
	if attack.burn_seconds > 0.0 and attack.burn_damage_per_second > 0.0 and (burns_already or not attack.only_grows_burn):
		if not burns_already and attack.technique != null and attack.technique.tally != &"":
			_notes.count(attack.technique.tally, _hit_source)
		_apply_burn(i, attack.burn_damage_per_second, attack.burn_seconds, attack.burn_grows, attack.burn_growth_steps)
	var status: int = _status[i]
	var updated: int = status
	var share: float = _effect_share(i)
	if attack.terror_seconds > 0.0:
		var scared_for: float = attack.terror_seconds * share
		_terror_left[i] = maxf(_terror_left[i], scared_for) if status & STATUS_TERROR != 0 else scared_for
		updated |= STATUS_TERROR
		_terrified_now += 1
	if attack.unbalance_seconds > 0.0:
		var unbalanced_for: float = attack.unbalance_seconds * share
		_unbalance_left[i] = maxf(_unbalance_left[i], unbalanced_for) if status & STATUS_UNBALANCED != 0 else unbalanced_for
		var falls: int = ceili(attack.unbalance_falls * share)
		_unbalance_falls[i] = maxi(_unbalance_falls[i], falls) if status & STATUS_UNBALANCED != 0 else falls
		updated |= STATUS_UNBALANCED
	if attack.weaken_seconds > 0.0 and attack.weaken_fraction > 0.0:
		var factor: float = clampf(1.0 - attack.weaken_fraction * share, 0.0, 1.0)
		var weakened: bool = status & STATUS_WEAKENED != 0
		if not weakened:
			_notes.count(&"ENEMIES_WEAKENED", _hit_source)
			if attack.technique != null and attack.technique.tally != &"":
				_notes.count(attack.technique.tally, _hit_source)
		_weaken_factor[i] = minf(_weaken_factor[i], factor) if weakened else factor
		_weaken_left[i] = maxf(_weaken_left[i], attack.weaken_seconds) if weakened else attack.weaken_seconds
		updated |= STATUS_WEAKENED
	if attack.confuse_seconds > 0.0:
		var confused_for: float = attack.confuse_seconds * share
		if status & STATUS_CONFUSED == 0:
			_confused_now += 1
			_confuse_left[i] = confused_for
			_confuse_victim[i] = -1
			_confuse_target[i] = NO_ENEMY
		else:
			_confuse_left[i] = maxf(_confuse_left[i], confused_for)
		_confuse_source[i] = _hit_source
		updated |= STATUS_CONFUSED
	if attack.charge_seconds > 0.0:
		if status & STATUS_CHARGED == 0:
			_charged_now += 1
		_charge_left[i] = maxf(_charge_left[i], attack.charge_seconds) if status & STATUS_CHARGED != 0 else attack.charge_seconds
		_charge_power[i] = maxf(_charge_power[i], attack.affinity) if status & STATUS_CHARGED != 0 else attack.affinity
		_charge_count[i] = maxi(_charge_count[i], attack.charge_count) if status & STATUS_CHARGED != 0 else attack.charge_count
		_charge_source[i] = _hit_source
		_charge_technique[i] = _hit_technique
		updated |= STATUS_CHARGED
	# Passo M28: il prezzo di Blight e di Grave Burst (nemici più veloci).
	if attack.haste_seconds > 0.0 and attack.haste_fraction > 0.0:
		_apply_haste(i, attack.haste_fraction * share, attack.haste_seconds)
	if attack.corrupt_seconds > 0.0:
		_corrupt_power[i] = maxf(_corrupt_power[i], attack.affinity) if status & STATUS_CORRUPTED != 0 else attack.affinity
		if status & STATUS_CORRUPTED == 0:
			_corrupted_now += 1
		_corrupt_left[i] = maxf(_corrupt_left[i], attack.corrupt_seconds) if status & STATUS_CORRUPTED != 0 else attack.corrupt_seconds
		updated |= STATUS_CORRUPTED
	if updated != status:
		_status[i] = updated
		_write_look(i)


# Mette o rinnova la bruciatura (danno al secondo e secondi; INF = per sempre).
# Chi brucia già tiene il danno più forte e la durata più lunga; se il colpo
# la fa crescere (una tecnica di Fuoco), cresce di un passo (steps passi con
# l'alterazione Stato più forte di Flare): più danno e più tempo, fino a
# burn_max_steps passi. Per gli obiettivi conta una crescita per nemico.
func _apply_burn(i: int, burn_dps: float, burn_seconds: float, grows: bool, steps: int = 1) -> void:
	var status: int = _status[i]
	if status & STATUS_BURN == 0:
		_burn_dps[i] = burn_dps
		_burn_left[i] = burn_seconds
		_burn_steps[i] = 0
	elif grows and _burn_steps[i] < _burn_max_steps:
		var grown: int = mini(maxi(steps, 1), _burn_max_steps - _burn_steps[i])
		_burns_grown_now += 1
		_burn_steps[i] += grown
		_burn_dps[i] = maxf(_burn_dps[i], burn_dps) + burn_dps * _burn_growth * grown
		_burn_left[i] = maxf(_burn_left[i], burn_seconds) + _burn_growth_seconds * grown
	else:
		_burn_dps[i] = maxf(_burn_dps[i], burn_dps)
		_burn_left[i] = maxf(_burn_left[i], burn_seconds)
	_burn_source[i] = _hit_source
	_burn_technique[i] = _hit_technique
	if status & STATUS_BURN == 0:
		_status[i] = status | STATUS_BURN
		_write_look(i)


# Armatura rotta: per seconds secondi di gioco prende +bonus di danno da
# tutto. Chi ce l'ha già tiene il bonus più forte e la durata più lunga.
func _apply_armor_break(i: int, bonus: float, seconds: float) -> void:
	var status: int = _status[i]
	var already: bool = status & STATUS_ARMOR_BROKEN != 0
	_armor_bonus[i] = maxf(_armor_bonus[i], bonus) if already else bonus
	_armor_left[i] = maxf(_armor_left[i], seconds) if already else seconds
	if not already:
		_notes.count(&"ARMOR_BROKEN", _hit_source)
		_status[i] = status | STATUS_ARMOR_BROKEN
		_write_look(i)


# Il nemico i era carico ed è stato colpito: il carico se ne va e la scarica
# parte appena finito il colpo in corso (_flush_discharges).
func _queue_discharge(i: int) -> void:
	# Ball Lightning: ne tiene due, e se ne va con l'ultima.
	_charge_count[i] -= 1
	if _charge_count[i] <= 0:
		_status[i] &= ~STATUS_CHARGED
		_charge_left[i] = 0.0
	_discharges.append([_pos[i], i, _charge_source[i], _charge_technique[i], _charge_power[i], _locks != null and _locks.runs(_hit_technique)])
	if _hp[i] > 0.0:
		_write_look(i)


# Le scariche dei carichi colpiti: danno senza elemento a chi era carico (se
# è ancora vivo) e a chi gli sta attorno, entro charge_radius. Non fanno
# scattare altri carichi (con gli incastri sì, se le ha fatte partire un Colpo),
# non lasciano segni e non mandano a terra. Chi muore per la scarica è di chi
# l'aveva caricato (KILL_STATE).
func _flush_discharges() -> void:
	if _locks != null:
		_locks.settle()
	if _discharges.is_empty():
		return
	var pending: Array = _discharges
	_discharges = []
	var keep_source: int = _hit_source
	var keep_technique: TechniqueData = _hit_technique
	var keep_cause: int = _hit_cause
	var head: PackedInt32Array = _grid.head
	var next: PackedInt32Array = _grid.next
	var cols: int = _grid.cols
	var span: int = ceili(_charge_radius / config.grid_cell_size) + 1
	var runs_left: int = _locks.chain_max() if _locks != null else 0
	for item: Array in pending:
		var center: Vector2 = item[0]
		var charged: int = item[1]
		_hit_source = item[2]
		_hit_technique = item[3]
		_hit_cause = KILL_STATE
		var charge: float = _charge_damage * float(item[4])
		var links: PackedVector2Array = PackedVector2Array()
		if charged < _count and _hp[charged] > 0.0:
			_apply_damage(charged, charge, 0, false, 1.0, false)
		var middle: int = _grid.cell_of(center)
		var middle_col: int = middle % cols
		var middle_row: int = middle / cols
		for row: int in range(maxi(middle_row - span, 0), mini(middle_row + span, _grid.rows - 1) + 1):
			for col: int in range(maxi(middle_col - span, 0), mini(middle_col + span, cols - 1) + 1):
				var j: int = head[row * cols + col]
				while j != -1:
					if j < _count and j != charged and _hp[j] > 0.0:
						var reach: float = _charge_radius + _radius[j]
						if _pos[j].distance_squared_to(center) <= reach * reach:
							if runs_left > 0 and item[5] and _status[j] & STATUS_CHARGED != 0:
								# La scarica corre: anche il suo carico scatta, dopo questa.
								runs_left -= 1
								_queue_discharge(j)
								var next_one: Array = _discharges.pop_back()
								next_one[4] = (next_one[4] as float) * _effect_share(j)
								next_one[5] = true
								pending.append(next_one)
								_locks.ran(j)
							_apply_damage(j, charge, 0, false, 1.0, false)
							links.append(center)
							links.append(_pos[j])
					j = next[j]
		if not links.is_empty():
			chain_struck.emit(links, _charge_type)
	_hit_source = keep_source
	_hit_technique = keep_technique
	_hit_cause = keep_cause


## Da collegare al segnale active_passives_changed della squadra: le passive accese che
## cambiano qualcosa nell'orda, per mostro.
func on_passives_changed(passives: Array[PassiveData]) -> void:
	_deep_roots = _with(passives, PassiveData.Effect.DEEP_ROOTS)
	_twin_markers = _with(passives, PassiveData.Effect.DOUBLE_MARK)
	_stubborn = _with(passives, PassiveData.Effect.STUBBORN)
	_scavengers = _with(passives, PassiveData.Effect.SCAVENGER)
	_rebounders = _with(passives, PassiveData.Effect.REBOUND)
	_trawlers = _with(passives, PassiveData.Effect.TRAWL)
	_omens.contagious = _with(passives, PassiveData.Effect.OMEN_PASSES)
	_omens.spreaders = _with(passives, PassiveData.Effect.WORD_OF_MOUTH)
	_notes.stubborn = _with(passives, PassiveData.Effect.HARD_HEADED)
	_notes.collectors = _with(passives, PassiveData.Effect.COLLECTOR)
	_notes.contagious = _with(passives, PassiveData.Effect.CONTAGIOUS)
	_notes.kickers = _with(passives, PassiveData.Effect.KICKOFF)
	_ash.all_ash = _with(passives, PassiveData.Effect.ALL_ASH)
	_ash.blinders = _with(passives, PassiveData.Effect.ASH_IN_EYES)
	_scent.breachers = _with(passives, PassiveData.Effect.BREACH)
	_scent.turncoats = _with(passives, PassiveData.Effect.ONE_OF_US)
	_wiles.raptors = _with(passives, PassiveData.Effect.FAKE_RAPTOR)
	_shoal.branchers = _with(passives, PassiveData.Effect.AGAINST_BRANCH)
	_quills.skewerers = _with(passives, PassiveData.Effect.SKEWERED)
	_quills.rods = _with(passives, PassiveData.Effect.LIGHTNING_ROD)
	_chase.trippers = _with(passives, PassiveData.Effect.TRIP_UP)
	_frogs.lullers = _with(passives, PassiveData.Effect.LULLABY)
	_frogs.stills = _with(passives, PassiveData.Effect.STILL_WATER)
	_cocoons.stumblers = _with(passives, PassiveData.Effect.STUMBLE)
	_cocoons.doublers = _with(passives, PassiveData.Effect.DOUBLE_THREAD)
	_rivals.brawlers = _with(passives, PassiveData.Effect.BRAWL)
	_bubbles.painters = _with(passives, PassiveData.Effect.TWO_COLORS)
	_stones.bankers = _with(passives, PassiveData.Effect.BANK_SHOT)
	_stones.feelers = _with(passives, PassiveData.Effect.IN_THE_BONES)
	_heads.drinkers = _with(passives, PassiveData.Effect.DRINKS_SKIN)
	_heads.pollen = _with(passives, PassiveData.Effect.POLLEN)
	_kids.rooters = _with(passives, PassiveData.Effect.TAKES_ROOT)
	_holes.sealers = _with(passives, PassiveData.Effect.UNDER_THE_SKIN)
	_holes.chainers = _with(passives, PassiveData.Effect.HOLE_LEADS_ON)
	_scrapes.sanders = _with(passives, PassiveData.Effect.SANDPAPER)
	var rude: Dictionary[int, PassiveData] = _with(passives, PassiveData.Effect.RUDE_AWAKENING)
	_crowd.rude = rude.values()[0].seconds if not rude.is_empty() else 0.0
	_sowing.breathers = _with(passives, PassiveData.Effect.ONE_BREATH)
	for source: int in _leftovers.keys():
		if not _scavengers.has(source):
			_leftovers.erase(source)


static func _with(passives: Array[PassiveData], effect: PassiveData.Effect) -> Dictionary[int, PassiveData]:
	var found: Dictionary[int, PassiveData] = {}
	for i: int in passives.size():
		if passives[i] != null and passives[i].effect == effect:
			found[i] = passives[i]
	return found


# I primi most nemici nell'area, dal più vicino ad a (la leccata del chitone).
func _nearest_few(shape: TechniqueData.Shape, a: Vector2, direction: Vector2, length: float, size: float, half_angle: float, most: int) -> Dictionary[int, bool]:
	var found: Array[Vector2] = []
	for i: int in _count:
		if _hp[i] > 0.0 and _inside_area(i, shape, a, direction, length, size, half_angle):
			found.append(Vector2(_pos[i].distance_squared_to(a), i))
	found.sort()
	var out: Dictionary[int, bool] = {}
	for k: int in mini(found.size(), most):
		out[int(found[k].y)] = true
	return out


## Da collegare al segnale seeds_told della squadra: quanti semi ha il mostro source.
func on_seeds_told(source: int, held: int, seeds: SeedData, strength: float, affinity: float) -> void:
	_sowing.told(source, held, seeds, strength, affinity)


## Da collegare al segnale burning_wanted della squadra: qualcuno vuole sapere chi brucia.
func on_burning_wanted(wanted: bool) -> void:
	_heat.watched = wanted


## Da collegare al segnale snags_changed del combattimento: dove sono trappole e rovi della
## squadra (Pesca a strascico).
func on_snags_changed(spots: PackedVector2Array) -> void:
	_trawl_spots = spots


# Pesca a strascico: chi è all'amo passa prima sulla trappola o sui rovi più vicini a lui.
func _trawled_to(i: int, pull: Array) -> Vector2:
	if _trawled[i] == pull[5] or not _trawlers.has(pull[3]):
		return pull[0]
	var best: Vector2 = Vector2.INF
	var nearest: float = _trawlers[pull[3]].radius
	for spot: Vector2 in _trawl_spots:
		var away: float = _pos[i].distance_to(spot)
		if away <= nearest:
			nearest = away
			best = spot
	if not best.is_finite():
		return pull[0]
	if nearest <= SNAG_REACH + _radius[i]:
		_trawled[i] = pull[5]
		return pull[0]
	return best


# Il secondo segno svanisce come il primo, e i due si danno il cambio sopra il nemico.
func _fade_second(i: int, sim_delta: float) -> void:
	_second_left[i] -= sim_delta
	if _second_left[i] <= 0.0:
		_second_mark[i] = 0
	var shown: int = 1 if _second_mark[i] != 0 and (_mark[i] == 0 or fmod(_anim_time, TWIN_BLINK_SECONDS * 2.0) >= TWIN_BLINK_SECONDS) else 0
	if shown != _second_shown[i] or _second_mark[i] == 0:
		_second_shown[i] = shown
		_write_look(i)


# Le passive accese che riguardano i nemici: mostro -> passiva.
var _deep_roots: Dictionary[int, PassiveData] = {}
var _twin_markers: Dictionary[int, PassiveData] = {}
var _stubborn: Dictionary[int, PassiveData] = {}
var _scavengers: Dictionary[int, PassiveData] = {}
var _rebounders: Dictionary[int, PassiveData] = {}
var _trawlers: Dictionary[int, PassiveData] = {}
## Il numero di ogni nemico, suo per tutta la vita: i colpi dei frutti ci ricordano chi hanno
## preso, perché i posti nell'elenco cambiano. E quanti ne sono nati.
var _uid: PackedInt32Array = PackedInt32Array()
var _births: int = 0
## Il raggio del nemico più grosso nato finora.
var _largest_radius: float = 0.0
## Mangia tutto: gli stati che ogni mostro ha mangiato e deve ancora passare.
var _leftovers: Dictionary[int, AttackInfo] = {}
var _trawl_spots: PackedVector2Array = PackedVector2Array()
## Doppia traccia, per nemico: se il segno è di chi ha la passiva, e il secondo segno
## (elemento, secondi che restano, 1 = si vede lui).
var _mark_twin: PackedByteArray = PackedByteArray()
var _second_mark: PackedInt32Array = PackedInt32Array()
var _second_left: PackedFloat32Array = PackedFloat32Array()
var _second_shown: PackedByteArray = PackedByteArray()
var _any_second: bool = false
## Puntiglio, per nemico: colpi di fila, e quando l'ultimo.
var _pecks: PackedInt32Array = PackedInt32Array()
var _peck_time: PackedFloat32Array = PackedFloat32Array()
## Pesca a strascico, per nemico: il tiro in cui è già passato sulla trappola.
var _trawled: PackedInt32Array = PackedInt32Array()
## Puntiglio: oltre tanti secondi di gioco fra due colpi si ricomincia da uno.
const PECK_GAP_SECONDS: float = 3.0
## Pesca a strascico: a questa distanza dal centro ci è passato sopra.
const SNAG_REACH: float = 0.3
## Ogni quanto si danno il cambio i due segni sopra un nemico.
const TWIN_BLINK_SECONDS: float = 0.5


## Da collegare al segnale tilt_changed della camera: i quad restano rivolti
## alla camera anche quando in Focus si abbassa.
func on_camera_tilt_changed(tilt_degrees: float) -> void:
	_view_tilt = tilt_degrees
	_refresh_view()
	if _shadow_material != null:
		SpriteShadeConfig.set_tilt(_shadow_material, tilt_degrees)


## Da collegare al segnale turn_changed della camera: nel Focus e nella raffica
## la camera gira a destra o sinistra, e i quad e le ombre con lei.
func on_camera_turn_changed(turn_degrees: float) -> void:
	_view_turn = turn_degrees
	_facing_side = CameraConfig.turn_ground(Vector2.RIGHT, turn_degrees)
	if _material != null:
		_material.set_shader_parameter(&"view_right", _facing_side)
	_refresh_view()
	if _shadow_material != null:
		SpriteShadeConfig.set_turn(_shadow_material, turn_degrees)
		_shadow_material.set_shader_parameter(&"view_right", _facing_side)
	if _silhouette_material != null:
		_silhouette_material.set_shader_parameter(&"view_right", _facing_side)


## Da collegare al segnale shot_framed della camera: nella raffica il
## protagonista è il mostro che lancia e la sua area. I nemici davanti a lui
## diventano trasparenti, e i segni restano solo su quelli vicini al colpo
## (deciso da Davide il 2026-12-04). Vuoto = raffica finita.
func on_shot_framed(points: PackedVector2Array, pad: float) -> void:
	if points.is_empty() or _material == null:
		_burst_target = 0.0
		return
	_burst_target = 1.0
	# Il tratto tra i due punti più lontani (di solito il mostro e la fine dell'area).
	var from: Vector2 = points[0]
	var to: Vector2 = points[0]
	var longest: float = -1.0
	for p: Vector2 in points:
		for q: Vector2 in points:
			if p.distance_to(q) > longest:
				longest = p.distance_to(q)
				from = p
				to = q
	_dye(&"focus_a", TerrainData.ground(terrain, from, FOCUS_HEIGHT))
	_dye(&"focus_b", TerrainData.ground(terrain, to, FOCUS_HEIGHT))
	_dye(&"area_radius", pad)
	_dye(&"clear_radius", pad + config.burst_clear_margin)
	_dye(&"icon_radius", pad + config.burst_icon_margin)
	_dye(&"see_through_share", config.burst_see_through)


## Da collegare al segnale shot_framed della scena dell'evoluzione: come nella raffica, ma chi copre il
## mostro sparisce del tutto e sopra i nemici non resta nessun segno. Vuoto = finita.
func on_stage_framed(points: PackedVector2Array, pad: float) -> void:
	on_shot_framed(points, pad)
	if _material == null:
		return
	var plays: bool = not points.is_empty()
	_dye(&"icons_off", 1.0 if plays else 0.0)
	_dye(&"front_gap", STAGE_FRONT_GAP if plays else FRONT_GAP)
	if plays:
		_dye(&"area_radius", 0.0)
		_dye(&"see_through_share", 1.0)
		_dye(&"icon_radius", -1.0)
		# A gioco fermo il lampo bianco di chi è stato appena colpito resterebbe acceso.
		for i: int in _count:
			if _flash_left[i] > 0.0:
				_flash_left[i] = 0.0
				_write_look(i)


## Da collegare al segnale bodies_changed di EliteBones: di questi élite qui si disegnano solo i segni.
func on_bodies_changed(ids: PackedInt32Array) -> void:
	_boned.wear(ids)


# Un numero dell'aspetto di tutti i nemici: all'orda, e a chi ne disegna qualcuno per conto suo.
func _dye(named: StringName, value: Variant) -> void:
	_material.set_shader_parameter(named, value)
	look_changed.emit(named, value)


## Chi c'è adesso: dov'è, e che numero ha. Parte subito, dentro on_crowd_wanted.
signal crowd_told(places: PackedVector2Array, numbers: PackedInt32Array)


## Da collegare al segnale crowd_wanted di CardScene (la mossa da imparare, a gioco fermo).
func on_crowd_wanted() -> void:
	var places: PackedVector2Array = PackedVector2Array()
	var numbers: PackedInt32Array = PackedInt32Array()
	for i: int in _count:
		if _hp[i] > 0.0:
			places.append(_pos[i])
			numbers.append(i)
	crowd_told.emit(places, numbers)


## Da collegare al segnale crowd_flashed di CardScene: questi lampeggiano, gli altri no. Solo da vedere.
func on_crowd_flashed(numbers: PackedInt32Array) -> void:
	for i: int in _count:
		var lit: bool = numbers.has(i)
		if lit != (_flash_left[i] > 0.0):
			_flash_left[i] = maxf(_flash_seconds, 0.01) if lit else 0.0
			_write_look(i)


## Da collegare al segnale trial_framed di CardScene: come nella scena dell'evoluzione, ma chi sta dietro o attorno
## al bersaglio resta intero, perché il colpo si deve vedere su di loro.
func on_trial_framed(points: PackedVector2Array, pad: float) -> void:
	# Il primo punto è dove sta il mostro, l'ultimo dove lo porta la mossa: anche lì deve vedersi.
	on_stage_framed(PackedVector2Array([points[0], points[-1]]) if not points.is_empty() else points, pad * 0.3)
	if _material != null:
		_dye(&"front_gap", TRIAL_FRONT_GAP)
		_dye(&"clear_radius", TRIAL_CLEAR)


## Da collegare al segnale front_cleared di CardScene (il patto), subito dopo trial_framed: quanto sta largo chi è
## davanti a chi si guarda, e da quanto dietro conta come davanti.
func on_front_cleared(clear: float, front_gap: float) -> void:
	if _material != null:
		_dye(&"clear_radius", clear)
		_dye(&"front_gap", front_gap)


## Da collegare al segnale torn di CardScene: oltre lo strappo la folla non si vede.
func on_torn(points: PackedVector2Array, tip: float, _force: float, _tones: EnamelTones, _clock_now: float) -> void:
	if _material == null:
		return
	if not points.is_empty():
		_dye(&"torn", points)
	_dye(&"torn_tip", tip)


# Trasparenza e segni della raffica si accendono e si spengono piano (tempo vero).
func _update_burst_view(delta: float) -> void:
	if _burst_amount == _burst_target or _material == null:
		return
	_burst_amount = move_toward(_burst_amount, _burst_target, delta / config.burst_fade_seconds)
	_dye(&"burst_amount", _burst_amount)


# I quad di tutti i nemici vivi si girano come la camera (chi è a terra prende
# la sua posa al prossimo fotogramma).
func _refresh_view() -> void:
	_quad_basis = CameraConfig.sprite_basis(_view_tilt, _view_turn)
	for i: int in _count:
		_write_look(i)


## Da collegare al segnale lights_changed degli effetti a volume: la luce di
## scoppi e fulmini accende per un attimo i nemici vicini. spots = per ogni
## luce dove sta (x, z del mondo) e fin dove arriva; glows = il suo colore già
## moltiplicato per la forza del momento.
func on_effect_lights_changed(spots: PackedVector3Array, glows: PackedVector3Array) -> void:
	_dye(&"light_spots", spots)
	_dye(&"light_glows", glows)


# Le ombre dei nemici: un secondo disegno dello stesso MultiMesh, con uno
# shader che stende ogni riquadro a terra. Riceve gli stessi numeri
# dell'animazione, così l'ombra si muove come lo sprite.
func _build_shadows(material: ShaderMaterial) -> void:
	_shadow_material = ShaderMaterial.new()
	_shadow_material.shader = load("res://shaders/enemy_shadow.gdshader") as Shader
	_shadow_material.render_priority = -1
	for parameter: StringName in POSE_PARAMETERS:
		_shadow_material.set_shader_parameter(parameter, material.get_shader_parameter(parameter))
	shade_config.apply_shadow(_shadow_material, camera_config.tilt_degrees)
	TerrainData.teach(terrain, _shadow_material)
	shade_config.bend_shadow(_multimesh.mesh as QuadMesh, _shadow_material, terrain)
	_dye(&"light_gain", shade_config.light_gain)
	var shadows: MultiMeshInstance3D = MultiMeshInstance3D.new()
	shadows.name = "Shadows"
	shadows.multimesh = _multimesh
	shadows.material_override = _shadow_material
	shadows.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shadows)


# Le sagome viola di chi è coperto dalla mappa: un terzo disegno dello stesso MultiMesh, con la
# stessa posa. Senza l'aspetto della mappa o le sue tabelle non nasce niente.
func _build_silhouettes(material: ShaderMaterial) -> void:
	_silhouette_material = FigureSilhouette.make_horde(map_shape, map_look)
	if _silhouette_material == null:
		return
	for parameter: StringName in POSE_PARAMETERS + [&"eye_masks", &"eye_color"]:
		_silhouette_material.set_shader_parameter(parameter, material.get_shader_parameter(parameter))
	TerrainData.teach(terrain, _silhouette_material)
	_silhouettes = MultiMeshInstance3D.new()
	_silhouettes.name = "Silhouettes"
	_silhouettes.multimesh = _multimesh
	_silhouettes.material_override = _silhouette_material
	_silhouettes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_silhouettes)


## Da collegare al segnale silhouettes_toggled di SilhouetteKey (partita nel canyon): spegne o
## riaccende le sagome dei nemici coperti dalla mappa.
func on_silhouettes_toggled(shown: bool) -> void:
	if _silhouettes != null:
		_silhouettes.visible = shown


## Da collegare al segnale aim_area_changed della mira.
## CIRCLE: a = centro, size = raggio. LINE: a = inizio, b = fine, size = larghezza.
## attack_type è il tipo della tecnica mirata: serve a segnare chi è debole.
func on_aim_area_changed(active: bool, shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack_type: TypeData) -> void:
	if _aim_active and not active:
		_aim_needs_repaint = true
	_aim_active = active
	_aim_weak_bit = _type_bit.get(attack_type, 0)
	_aim_mark = _type_index.get(attack_type, 0)
	_aim_shape = shape
	_aim_half_angle = deg_to_rad(size) * 0.5
	_aim_a = a
	_aim_size = size
	_aim_length = a.distance_to(b)
	_aim_direction = (b - a) / _aim_length if _aim_length > 0.0001 else Vector2.ZERO


## Da collegare al segnale aim_picks_changed della mira: la mossa che dà un colpo a testa
## (null = una mossa di sempre).
func on_aim_picks_changed(technique: TechniqueData) -> void:
	_aim_picks = HordePicks.of(technique)


# Il secondo colpo della mossa mirata (il cavalluccio): vuoto = non c'è.
var _aim_eye: PackedVector2Array = PackedVector2Array()


## Da collegare al segnale aim_eye_changed della mira.
func on_aim_eye_changed(active: bool, a: Vector2, b: Vector2) -> void:
	_aim_eye = PackedVector2Array([a, b]) if active else PackedVector2Array()


func _in_aimed_eye(i: int) -> bool:
	var length: float = _aim_eye[0].distance_to(_aim_eye[1])
	return _inside_area(i, _aim_shape, _aim_eye[0], (_aim_eye[1] - _aim_eye[0]) / length if length > 0.0001 else Vector2.ZERO, length, _aim_size, _aim_half_angle)


## Se la mira di adesso prende il nemico i.
func aim_covers(i: int) -> bool:
	return _aim_picked.has(i) if _aim_picks != null else _inside_area(i, _aim_shape, _aim_a, _aim_direction, _aim_length, _aim_size, _aim_half_angle) or not _aim_eye.is_empty() and _in_aimed_eye(i)


## Da collegare al segnale technique_watched della lista del Focus: la mossa che si sta
## guardando (null = nessuna) e dov'è chi la lancia. Risponde reaction_hints_told.
func on_technique_watched(technique: TechniqueData, at: Vector2) -> void:
	if _hints == null:
		if technique == null:
			return
		_hints = HordeHints.new(self)
	_hints.watch(technique, at)


## Da collegare al segnale interlocks_asked della mira: quanti nemici hanno ogni stato
## (risponde aim_states_told, quando cambia). at = attorno a chi si cura.
func on_interlocks_asked(active: bool, at: Vector2) -> void:
	if _locks != null:
		_locks.ask(active, at)


## Da collegare al segnale shield_changed del combattimento.
func on_tamer_shield_changed(active: bool) -> void:
	if _locks != null:
		_locks.tamer_guarded = active


## Da collegare al segnale shield_answered del combattimento: lo scudo di chi sta in at ha
## fermato un colpo, e chi l'ha dato (con chi è entro radius) prende gli stati di attack.
func on_shield_answered(at: Vector2, radius: float, attack: AttackInfo, of_tamer: bool) -> void:
	_mixed.answer(at, radius, attack, of_tamer)


## Da collegare al segnale charges_wanted del combattimento (Jump Start). Risponde
## charges_taken.
func on_charges_wanted(at: Vector2, radius: float, most: int) -> void:
	charges_taken.emit(_mixed.take_charges(at, radius, most))


## Da collegare al segnale weak_asked del combattimento: source sta per curare who, che è in
## at, con una mossa di Cura. Se vicino ci sono indeboliti risponde weak_found.
func on_weak_asked(source: int, who: int, at: Vector2, power: float) -> void:
	if _locks == null:
		return
	var count: float = _locks.weak_near(at)
	if count > 0.0:
		weak_found.emit(source, who, count, power)


## Da collegare al segnale aim_full_damage_changed della mira: chi resiste non si segna.
## Da collegare al segnale aim_owner_changed della mira.
func on_aim_owner_changed(monster: int) -> void:
	_aim_owner = monster


var _aim_owner: int = -1


func on_aim_full_damage_changed(full: bool) -> void:
	_aim_full_damage = full


## Da collegare al segnale area_damage_requested del combattimento: toglie HP
## a tutti i nemici che toccano l'area (stessa regola della mira), di più a
## quelli deboli al tipo del colpo, e manda a terra chi deve.
## CIRCLE: a = centro, size = raggio. LINE: a = inizio, b = fine, size = larghezza.
## CONE: a = punta, b = centro del bordo lontano, size = apertura in gradi.
func on_area_damage_requested(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo) -> void:
	_m34_origin = a  # Passo M34: da dove viene il colpo (Proiettile vivo)
	if not attack.souvenirs.is_empty():
		_trophies.choose(attack, a, size)
	var attack_bit: int = _type_bit.get(attack.attack_type, 0)
	var knocked_down: int = 0
	var length: float = a.distance_to(b)
	var direction: Vector2 = (b - a) / length if length > 0.0001 else Vector2.ZERO
	var half_angle: float = deg_to_rad(size) * 0.5
	# Una linea o un cono senza lunghezza non colpisce nessuno (senza questa
	# guardia, non avendo direzione, prenderebbe tutti).
	if shape != TechniqueData.Shape.CIRCLE and length <= 0.0001:
		return
	# Passo M26: il fulmine che cerca un carico (Thunderhead con la sua Forma).
	if attack.seek_radius > 0.0:
		_seek_charged(a, b, size, attack)
		return
	if attack.picks != null and attack.picks.kind == TechniqueData.Picks.BUBBLED:
		# Burst Your Bubble: ogni bolla è un colpo suo, col suo elemento.
		picks_struck.emit(attack.picks.spots(self, attack.picks.chosen(self, a)), attack)
		attack.picks = null
		_bubbles.burst(attack)
		return
	if attack.picks != null and attack.picks.kind == TechniqueData.Picks.BEARING:
		# Chip off the Old Block: scoppia ogni figlio, dov'è, e il cactus.
		var bearing: HordePicks = attack.picks
		attack.picks = null
		var burst: PackedVector2Array = _kids.burst(attack, a)
		attack.picks = bearing
		picks_struck.emit(burst, attack)
		attack.picks = null
		return
	_set_hitter(attack.source, attack.technique)
	var discharges_before: int = _discharges.size()
	# Un colpo che non lascia il segno (L'occhio si apre) non fa neanche reagire.
	var mark: int = _type_index.get(attack.attack_type, 0) if attack.leaves_mark else 0
	var can_react: bool = attack.can_react and mark != 0
	# Senza danno e senza segno porta solo gli stati: nessun numero, nessun knockdown.
	var deals_damage: bool = attack.damage > 0.0 or attack.leaves_mark
	# Un nemico solo: il più vicino al centro, dentro il cerchio; per un cono o
	# una linea il più vicino alla punta, dentro l'area (-1 = nessuno).
	var only: int = -1
	# Passo M20: anche un secondo nemico, con meno danno (colpo singolo forte,
	# Forma); e Chomp con la sua Forma sceglie chi ha lo stato più forte.
	var second: int = -1
	var second_hit: AttackInfo = null
	if attack.single_target:
		var state: TypeData.ElementState = attack.attack_type.element_state if attack.strongest_state and attack.attack_type != null else TypeData.ElementState.NONE
		if shape == TechniqueData.Shape.CIRCLE:
			only = _single_target(a, size)
		else:
			only = _single_in_shape(shape, a, direction, length, size, half_angle, -1, state)
		# Passo M27: Coup de Grâce con la sua Forma prende chi ha meno vita.
		if attack.weakest_target:
			only = _weakest_in_area(shape, a, direction, length, size, half_angle)
		if only == -1:
			return
		if attack.second_target > 0.0:
			second = _single_target(a, size, only) if shape == TechniqueData.Shape.CIRCLE else _single_in_shape(shape, a, direction, length, size, half_angle, only)
			second_hit = attack.with_damage(attack.damage * attack.second_target)
			second_hit.max_hp_share = attack.max_hp_share * attack.second_target  # Passo M28
			second_hit.elite_max_hp_share = attack.elite_max_hp_share * attack.second_target
			second_hit.life_share_corrupted = attack.life_share_corrupted
			second_hit.stretches_states = attack.stretches_states
			second_hit.stretch_max = attack.stretch_max
			second_hit.burn_grows = attack.burn_grows
			second_hit.burn_growth_steps = attack.burn_growth_steps
	var hit_list: PackedInt32Array = PackedInt32Array()
	var struck: int = 0
	_terrified_now = 0
	_stunned_now = 0
	_burning_struck = false
	_burning_killed = false
	_fallen_struck = 0
	_reaped_now = 0
	# Bayonet Charge: oltre il primo élite non arriva.
	var skewered: int = _first_elite(shape, a, direction, length, size) if attack.skewer > 0.0 else -1
	if skewered != -1:
		length = clampf((_pos[skewered] - a).dot(direction), 0.1, length)
		b = a + direction * length
		attack.elite_multiplier *= attack.skewer
		charge_stopped.emit(attack.source, a + direction * maxf(length - _radius[skewered] - SKEWER_GAP, 0.0))
	if attack.pierce_growth > 0.0:
		_count_pierced(shape, a, direction, length, size, half_angle)
	_crowd_now = 1.0
	if attack.crowd_growth > 0.0:
		var inside: int = 0
		for i: int in _count:
			if _hp[i] > 0.0 and _inside_area(i, shape, a, direction, length, size, half_angle):
				inside += attack.crowd_elite if _elite_id[i] >= 0 else 1
		if attack.technique != null and attack.technique.seeks_shoal:
			_shoal.dived(attack, inside)
		_crowd_now = 1.0 + minf(attack.crowd_growth * maxi(inside - 1, 0), attack.crowd_growth_max)
	# Contagion: gli stati del primo com'erano prima del colpo.
	var passed: AttackInfo = _copied_states(only, attack) if attack.passes_states > 0.0 and only != -1 else null
	# Eye Beam: gli stati del primo passeranno all'ultimo della fila.
	var ferried: Array = _mixed.ferry(shape, a, direction, length, size, half_angle) if attack.twist != null and attack.twist.technique.ferries_states and only == -1 else []
	# Chi ha reagito, reazione per reazione: si risolve tutto alla fine.
	var reacting: Dictionary = {}
	var touched: PackedVector2Array = PackedVector2Array()
	var blown: PackedInt32Array = PackedInt32Array()
	# Passaparola: i segni che consuma.
	var spreads: bool = can_react and _omens.spreaders.has(attack.source)
	var spent: Dictionary[int, int] = {}
	_full_damage = attack.ignores_resistance
	_cocoons.cutting(attack)
	var picked: Dictionary[int, bool] = {}
	if attack.picks != null:
		picked = attack.picks.chosen(self, a)
		if attack.picks.kind == TechniqueData.Picks.AROUND_PRINTS:
			_notes.count(&"MEMORIES", attack.source, picked.size())
		if attack.picks.ties > 0:
			_ties.bind(PackedInt32Array(picked.keys()), attack.technique, attack.source)
	if attack.picks != null and attack.picks.ties == 0 and (not picked.is_empty() or attack.picks.from_things()):
		picks_struck.emit(attack.picks.spots(self, picked), attack)
	var few: Dictionary[int, bool] = {}
	if attack.most_struck > 0 and only == -1:
		few = _nearest_few(shape, a, direction, length, size, half_angle, attack.most_struck)
	# Doomlight: chi ha il presagio, dovunque sia.
	var fulfils: bool = attack.omen != null and attack.omen.fulfils
	for i: int in _count:
		if _hp[i] <= 0.0:
			continue
		if only != -1 and i != only and i != second or attack.most_struck > 0 and only == -1 and not few.has(i):
			continue
		var rel: Vector2 = _pos[i] - a
		if fulfils and not _omens.has(i) or attack.picks != null and not picked.has(i):
			continue
		if attack.skips != 0 and _uid[i] == attack.skips:
			continue
		if only == -1 and not fulfils and attack.picks == null and not _inside_area(i, shape, a, direction, length, size, half_angle):
			continue
		# Passo M22: l'anello che si allarga non riprende chi è nel buco.
		if attack.inner_radius > 0.0 and shape == TechniqueData.Shape.CIRCLE and rel.length() - _radius[i] <= attack.inner_radius:
			continue
		if _locks != null and attack.tick_seconds > 0.0:
			_locks.grounded(i, attack.technique, shape, a, a + direction * length, size)
		if attack.hurts_walkers:
			_note_wound(i, attack.damage, attack_bit)
			_walk_on_thorns(i, attack, attack_bit)
			if attack.sown and mark != 0 and _hp[i] > 0.0:
				_mark_from(i, mark, attack)
			continue
		if attack.pool != 0:
			_mixed.flood(i, attack, mark)
			continue
		if attack.state_once != 0:
			# Live Wire: carica ognuno una volta sola.
			if _state_once[i] == attack.state_once:
				continue
			_state_once[i] = attack.state_once
		if attack.tick_seconds > 0.0 and attack.damage > 0.0:
			_note_wound(i, attack.damage / attack.tick_seconds, attack_bit)
		if attack.wind_slow > 0.0:
			_blow_on(i, rel, attack)
			if not attack.can_react and not _walks_upwind(i):
				continue
		struck += 1
		if attack.trace != null:
			attack.trace.touched[_uid[i]] = true
			touched.append(_pos[i])
		var rooted: bool = _rooted_before(i, attack)
		if _strike(i, second_hit if i == second else attack if attack.picks == null else attack.picks.blow_on(i, attack), attack_bit, deals_damage):
			knocked_down += 1
		if attack.chain_jumps > 0:
			hit_list.append(i)
		# Reazione: la tecnica trova il segno di un altro elemento che reagisce
		# col suo. Il segno si consuma, e vale anche se il colpo ha ucciso.
		var reaction: int = _reaction_of[_mark[i] * ELEMENT_SLOTS + mark] if can_react and _mark[i] != 0 else -1
		var twin: int = _second_reaction(i, mark, reaction) if _any_second and can_react else -1
		if twin != -1:
			if not reacting.has(twin):
				reacting[twin] = []
			(reacting[twin] as Array).append(i)
		if reaction != -1:
			_mixed.reacts(i)
			if spreads:
				spent[i] = _mark[i]
			_spend_mark(i)
			if _hp[i] > 0.0:
				_write_look(i)
			# Lista normale e non compatta: quelle compatte, lette da un
			# dizionario, sono copie, e l'aggiunta andrebbe persa.
			if not reacting.has(reaction):
				reacting[reaction] = []
			(reacting[reaction] as Array).append(i)
		elif mark != 0 and _hp[i] > 0.0 and twin == -1:
			_mark_from(i, mark, attack)
		if attack.knockback > 0.0 and _hp[i] > 0.0 and _pin_left[i] <= 0.0:
			# Respinto lontano dall'origine dell'area (chi è nella tagliola no);
			# una linea che spinge di lato lo manda via dalla linea, dalla sua parte.
			var away: Vector2 = rel.normalized() if rel.length_squared() > 0.0001 else direction
			if attack.knockback_sideways and shape == TechniqueData.Shape.LINE and direction != Vector2.ZERO:
				var side: Vector2 = direction.orthogonal()
				away = side if rel.dot(side) >= 0.0 else -side
			# La punta di Whiplash tira verso il mostro (passo M20).
			if attack.knockback_inward:
				away = -away
			# Passo M26: Headwind con la sua Forma spinge di lato verso l'asse,
			# fin sopra l'asse (lì si ammucchiano).
			if attack.knockback_to_axis and shape != TechniqueData.Shape.CIRCLE and direction != Vector2.ZERO:
				var side: Vector2 = direction.orthogonal()
				var off: float = rel.dot(side)
				away = -side * signf(off) * minf(absf(off) / maxf(attack.knockback * _knock_taken(i), 0.0001), 1.0)
			if attack.gathers and direction != Vector2.ZERO:
				# Rogue Wave: tutti nello stesso punto davanti al mostro.
				away = (a + direction * attack.knockback - _pos[i]) / attack.knockback
			if attack.tugs_to.is_finite():
				away = _tugged(i, attack)
			if attack.twist != null:
				away = _mixed.steer(i, away, attack, a, b, direction)
			_push_away(i, away, attack, rooted)
			if attack.carries_states > 0.0:
				blown.append(i)
	if not blown.is_empty():
		_crowd.carry_states(blown, attack)
	_chained_now = 0
	if attack.chain_jumps > 0 and not hit_list.is_empty():
		knocked_down += _chain(hit_list, attack, attack_bit, mark, passed, reacting if attack.chain_reacts and can_react else {})
		struck += _chained_now
	_full_damage = false
	if not ferried.is_empty() and _hp[ferried[0]] > 0.0:
		_apply_attack_states(ferried[0], ferried[1])
	if knocked_down > 0:
		_report_knockdowns(knocked_down)
	if _terrified_now > 0:
		enemies_terrified.emit(_terrified_now, attack.source)
	if _stunned_now > 0:
		enemies_stunned.emit(_stunned_now, attack.source)
	if struck > 0 and (attack.counts_struck or (attack.technique != null and attack.can_react)):
		enemies_struck.emit(struck, attack.source, attack.technique)
		if attack.technique != null and attack.technique.tired_most > 0.0:
			_notes.count(&"BURNED_OUT", attack.source, struck)
	# Passo M26: il colpo di lancio ha fatto scattare dei carichi (Skybolt).
	if attack.technique != null and attack.can_react and _discharges.size() > discharges_before:
		charged_struck.emit(_discharges.size() - discharges_before, attack.source, attack.technique)
	# Chi muore per la reazione è del mostro della tecnica che l'ha fatta scattare.
	_hit_cause = KILL_REACTION
	attack.reacted = attack.reacted or not reacting.is_empty()
	for key: int in reacting:
		_resolve_reaction(_paired(_reactions[key], reacting[key], attack), reacting[key])
	_hit_cause = KILL_HIT
	if not spent.is_empty():
		_omens.spread(attack.source, spent)
	_flush_discharges()
	_report_goal_counts(attack.source, knocked_down)
	if attack.technique != null and attack.technique.seeks_bell and attack.can_react:
		_bell.plunged(attack, a)
	if _burning_struck and attack.focus_back != null:
		var back: float = attack.focus_back.take(_burning_killed)
		if back > 0.0:
			focus_returned.emit(back)
	if _fallen_struck > 0 and attack.fallen_feed != null:
		var fed: float = attack.fallen_feed.take(_fallen_struck)
		if fed > 0.0:
			fallen_fed.emit(attack.source, fed, attack.fallen_feed.both)
	if _reaped_now > 0 and attack.reap != null:
		var gain: float = attack.reap.take(_reaped_now)
		if gain > 0.0:
			reaped.emit(attack.source, attack.reap, gain)
	if attack.picks != null and attack.picks.kind == TechniqueData.Picks.AROUND_ASH and not attack.picks.bites():
		_ash.harvested(attack.picks.piles, attack.picks.burned, attack)
	if attack.picks != null and attack.picks.kind == TechniqueData.Picks.QUILLED:
		_quills.harvested(picked)
	if attack.picks != null and attack.picks.kind == TechniqueData.Picks.POLED:
		_poles.attract(attack)
	if not _quills.rods.is_empty():
		_quills.attract(attack)
	if attack.technique != null and attack.technique.watch_seconds > 0.0:
		_rivals.ringside(attack, a, size)
	if not _stones.stones.is_empty() and attack.knockback > 0.0 and attack.technique != null and attack.can_react:
		_stones.pushed(shape, a, direction, length, size, half_angle, attack)
	if attack.picks != null and attack.picks.bites():
		_sowing.harvested()
	elif not _sowing.breathers.is_empty():
		_sowing.fanned(shape, a, direction, length, size, half_angle, attack)
	if attack.twist != null and attack.twist.rolls:
		attack.twist.rolls = false
		boulder_rolled.emit(attack, a)
	# Passo M33b: Vampata e Risacca rifanno l'area di questo colpo.
	_echo_reactions(reacting, shape, a, b, size, attack)
	if not touched.is_empty():
		fruit_struck.emit(attack, touched)


# Il primo élite sulla linea (-1 = nessuno).
func _first_elite(shape: TechniqueData.Shape, a: Vector2, direction: Vector2, length: float, size: float) -> int:
	var best: int = -1
	var nearest: float = INF
	for i: int in _count:
		if _elite_id[i] < 0 or _hp[i] <= 0.0 or not _inside_area(i, shape, a, direction, length, size, 0.0):
			continue
		var along: float = (_pos[i] - a).dot(direction)
		if along < nearest:
			nearest = along
			best = i
	return best


# Flame Lance: per ogni nemico dentro la linea, quanti ne incontra prima.
func _count_pierced(shape: TechniqueData.Shape, a: Vector2, direction: Vector2, length: float, size: float, half_angle: float) -> void:
	_pierced_before.clear()
	var met: Array[Vector2] = []
	for i: int in _count:
		if _hp[i] > 0.0 and _inside_area(i, shape, a, direction, length, size, half_angle):
			met.append(Vector2((_pos[i] - a).dot(direction), i))
	met.sort()
	for k: int in met.size():
		_pierced_before[int(met[k].y)] = k


# Se il nemico i tocca l'area (stessa regola della mira).
# CIRCLE: a = centro, size = raggio. LINE: a = inizio, direction e length,
# size = larghezza. CONE: a = punta, direction e length, half_angle.
func _inside_area(i: int, shape: TechniqueData.Shape, a: Vector2, direction: Vector2, length: float, size: float, half_angle: float) -> bool:
	var r: float = _radius[i]
	var rel: Vector2 = _pos[i] - a
	match shape:
		TechniqueData.Shape.LINE:
			var along: float = rel.dot(direction)
			return along >= -r and along <= length + r and absf(rel.cross(direction)) <= size * 0.5 + r
		TechniqueData.Shape.CONE:
			# Dentro la lunghezza del cono, e dentro la sua apertura (con un
			# margine pari a quanto è largo il nemico visto dalla punta).
			var distance: float = rel.length()
			if distance > length + r:
				return false
			return distance <= r or absf(direction.angle_to(rel)) <= half_angle + atan2(r, distance)
	var reach: float = size + r
	return rel.length_squared() <= reach * reach


# Radici profonde: vero se il colpo, di chiunque sia, spinge il nemico i mentre è sui rovi
# di chi ha la passiva: punto da loro da poco (il colpo stesso non conta).
func _rooted_before(i: int, attack: AttackInfo) -> bool:
	if _deep_roots.is_empty() or attack.knockback <= 0.0 or not _deep_roots.has(_thorn_source[i]):
		return false
	return _anim_time - _thorn_time[i] <= _deep_roots[_thorn_source[i]].interval


# Il nemico vivo più vicino ad a fra quelli che toccano il cono o la linea
# (Chomp: il nemico più vicino davanti); -1 se non ce n'è. skip: un nemico da
# saltare (il primo, quando si cerca il secondo). Con state (Chomp con la sua
# Forma, passo M20) vince chi ha più forte quello stato; a parità il più vicino.
func _single_in_shape(shape: TechniqueData.Shape, a: Vector2, direction: Vector2, length: float, size: float, half_angle: float, skip: int = -1, state: TypeData.ElementState = TypeData.ElementState.NONE) -> int:
	var best: int = -1
	var best_sq: float = INF
	var best_strength: float = 0.0
	for i: int in _count:
		if i == skip or _hp[i] <= 0.0 or not _inside_area(i, shape, a, direction, length, size, half_angle):
			continue
		var dist_sq: float = _pos[i].distance_squared_to(a)
		var strength: float = _state_strength(i, state)
		if strength > best_strength or (strength == best_strength and dist_sq < best_sq):
			best_sq = dist_sq
			best_strength = strength
			best = i
	return best


# Quanto è forte adesso lo stato state sul nemico i (0 = non ce l'ha): la
# forza per gli stati che ne hanno una (bruciatura: danno al secondo;
# rallentato e indebolito: quanto toglie; armatura rotta: danno in più), i
# secondi che restano per gli altri.
func _state_strength(i: int, state: TypeData.ElementState) -> float:
	if state == TypeData.ElementState.NONE or not _has_element_state(i, state):
		return 0.0
	match state:
		TypeData.ElementState.BURN:
			return _burn_dps[i]
		TypeData.ElementState.SLOW:
			return 1.0 - _slow_factor[i]
		TypeData.ElementState.WEAKENED:
			return 1.0 - _weaken_factor[i]
		TypeData.ElementState.ARMOR_BROKEN:
			return _armor_bonus[i]
		TypeData.ElementState.UNBALANCED:
			return _unbalance_left[i]
		TypeData.ElementState.CONFUSED:
			return _confuse_left[i]
		TypeData.ElementState.CHARGED:
			return _charge_left[i]
		TypeData.ElementState.CORRUPTED:
			return _corrupt_left[i]
	return 0.0


# Il nemico vivo più vicino al punto, dentro il cerchio di raggio radius (col
# suo ingombro); -1 se non ce n'è. skip: un nemico da saltare.
func _single_target(point: Vector2, radius: float, skip: int = -1) -> int:
	var best: int = -1
	var best_sq: float = INF
	for i: int in _count:
		if _hp[i] <= 0.0 or i == skip:
			continue
		var reach: float = radius + _radius[i]
		var dist_sq: float = _pos[i].distance_squared_to(point)
		if dist_sq <= reach * reach and dist_sq < best_sq:
			best_sq = dist_sq
			best = i
	return best


# Lampo a catena: dall'ultimo nemico colpito salta sul più vicino non ancora
# colpito, entro chain_range, chain_jumps volte. Ogni salto è lo stesso colpo
# (danno, debolezza, knockdown, stati, segno) ma non fa reagire. Risponde
# quanti nemici ha mandato a terra; quanti ne ha presi li scrive in _chained_now.
func _chain(hit_list: PackedInt32Array, attack: AttackInfo, attack_bit: int, mark: int, passed: AttackInfo = null, reacting: Dictionary = {}) -> int:
	var touched: Dictionary = {}
	var fresh: float = 1.0  # quanto vale adesso: chi viene ripreso prende meno
	for i: int in hit_list:
		touched[i] = true
	var links: PackedVector2Array = PackedVector2Array()
	var knocked_down: int = 0
	var start: Vector2 = _pos[hit_list[hit_list.size() - 1]]
	var range_sq: float = attack.chain_range * attack.chain_range
	# Passo M26: con la Forma della catena si divide in due al primo salto
	# (due catene dallo stesso nemico, su nemici diversi); con quella di
	# Forked Lightning ogni salto va al più lontano entro la portata.
	var branches: int = 2 if attack.chain_split else 1
	for _branch: int in branches:
		var current: Vector2 = start
		# Passo M28: il nemico da cui parte il salto (Contagion col suo Finale).
		var from: int = hit_list[hit_list.size() - 1]
		var jumps: int = attack.chain_jumps
		var free: int = attack.free_jumps
		while jumps > 0:
			var best: int = _next_in_chain(current, touched, range_sq, attack.chain_farthest)
			if best == -1 and attack.chain_return_share > 0.0:
				# Finiti i nemici torna indietro, anche solo sull'ultimo.
				fresh = attack.chain_return_share
				touched.clear()
				touched[from] = true
				best = _next_in_chain(current, touched, range_sq, attack.chain_farthest)
				if best == -1 and _hp[from] > 0.0:
					best = from
			if best == -1:
				break
			# Forked Lightning: chi ha già uno stato non consuma un salto.
			if free > 0 and _states_on(best) > 0:
				free -= 1
			else:
				jumps -= 1
			touched[best] = true
			_chained_now += 1
			links.append(current)
			links.append(_pos[best])
			current = _pos[best]
			# Passo M28: chi il contagio lascia prende un colpo.
			if attack.chain_source_hit > 0.0 and _hp[from] > 0.0:
				_chain_source_strike(from, attack, attack_bit)
			from = best
			var damage: float = attack.damage * fresh
			if attack.corrupted_multiplier != 1.0 and _status[best] & STATUS_CORRUPTED != 0:
				damage *= attack.corrupted_multiplier
			if attack.state_multiplier != 1.0 and attack.attack_type != null and _has_element_state(best, attack.attack_type.element_state):
				damage *= attack.state_multiplier
			if attack.elite_multiplier != 1.0 and _elite_id[best] >= 0:
				damage *= attack.elite_multiplier
			if _is_strong(best, attack):
				damage *= 1.0 + attack.strong_bonus
			var discharge: bool = _status[best] & STATUS_CHARGED != 0
			if _apply_damage(best, damage, attack_bit, attack.can_knock_down, attack.downed_multiplier, false):
				knocked_down += 1
			if discharge and fresh >= 1.0:  # tornando indietro non fa scattare la carica che ha messo lei
				_queue_discharge(best)
			if _hp[best] > 0.0:
				_apply_attack_states(best, attack)
				if passed != null:
					_apply_attack_states(best, passed)
			var reaction: int = _reaction_of[_mark[best] * ELEMENT_SLOTS + mark] if attack.chain_reacts and mark != 0 and _mark[best] != 0 else -1
			if reaction != -1:
				_mixed.reacts(best)
				_spend_mark(best)
				if not reacting.has(reaction):
					reacting[reaction] = []
				(reacting[reaction] as Array).append(best)
			elif _hp[best] > 0.0:
				_mark_from(best, mark, attack)
	if not links.is_empty():
		chain_struck.emit(links, attack.attack_type)
	return knocked_down


# Contagion: tutti gli stati che il nemico i ha addosso, messi in un colpo che non
# ferisce. Valgono meno (passes_states, con l'Affinità di chi li passa, mai più
# dell'originale): meno forza, o meno tempo per quelli che bloccano.
func _copied_states(i: int, attack: AttackInfo) -> AttackInfo:
	var share: float = minf(attack.passes_states * attack.affinity, 1.0)
	var status: int = _status[i]
	var copy: AttackInfo = AttackInfo.new(0.0, attack.attack_type, false)
	copy.source = attack.source
	copy.technique = attack.technique
	copy.leaves_mark = false
	copy.can_react = false
	if status & STATUS_SLOW != 0:
		copy.slow_fraction = (1.0 - _slow_factor[i]) * share
		copy.slow_seconds = _slow_left[i]
	if status & STATUS_ARMOR_BROKEN != 0:
		copy.armor_break_bonus = _armor_bonus[i] * share
		copy.armor_break_seconds = _armor_left[i]
	if status & STATUS_BURN != 0:
		copy.burn_damage_per_second = _burn_dps[i] * share
		copy.burn_seconds = _burn_left[i]
	if status & STATUS_WEAKENED != 0:
		copy.weaken_fraction = (1.0 - _weaken_factor[i]) * share
		copy.weaken_seconds = _weaken_left[i]
	if status & STATUS_STUN != 0:
		copy.stun_seconds = _stun_left[i] * share
	if status & STATUS_TERROR != 0:
		copy.terror_seconds = _terror_left[i] * share
	if status & STATUS_UNBALANCED != 0:
		copy.unbalance_seconds = _unbalance_left[i] * share
		copy.unbalance_falls = _unbalance_falls[i]
	if status & STATUS_CONFUSED != 0:
		copy.confuse_seconds = _confuse_left[i] * share
	# Il carico e il corrotto misurano la loro forza con l'Affinità di chi li mette.
	if status & STATUS_CHARGED != 0:
		copy.charge_seconds = _charge_left[i]
		copy.affinity = _charge_power[i] * share
	if status & STATUS_CORRUPTED != 0:
		copy.corrupt_seconds = _corrupt_left[i]
		copy.affinity = maxf(copy.affinity, _corrupt_power[i] * share) if status & STATUS_CHARGED != 0 else _corrupt_power[i] * share
	return copy


# Il nemico su cui salta la catena da from: il più vicino non ancora toccato
# entro la portata (al quadrato), o il più lontano; -1 se non ce n'è.
func _next_in_chain(from: Vector2, touched: Dictionary, range_sq: float, farthest: bool) -> int:
	var best: int = -1
	var best_sq: float = -1.0 if farthest else range_sq
	for j: int in _count:
		if _hp[j] <= 0.0 or touched.has(j):
			continue
		var dist_sq: float = _pos[j].distance_squared_to(from)
		if (dist_sq > best_sq and dist_sq <= range_sq) if farthest else dist_sq < best_sq:
			best_sq = dist_sq
			best = j
	return best


# La reazione con la forza della coppia: la via di mezzo fra l'Affinità di chi
# ha lasciato il segno (in media sui nemici who che reagiscono) e di chi
# colpisce adesso (DESIGN.md, "Affinità"). Con Affinità medie resta com'è.
func _paired(reaction: ReactionData, who: Array, attack: AttackInfo) -> ReactionData:
	if who.is_empty():
		return reaction
	var marks: float = 0.0
	var worth: float = 0.0
	for i: int in who:
		marks += _mark_power[i]
		worth += _spent_worth[i]
	var pair: float = (marks / who.size() + attack.affinity) * 0.5
	worth /= who.size()
	return reaction.scaled(pair * worth, minf(pair, _reaction_time_max) * worth)


# Applica una reazione ai nemici che l'hanno fatta scattare (who: i loro posti
# negli array) e avvisa gli altri sistemi. Il danno delle reazioni non ha
# elemento: niente debolezze, niente segni, niente altre reazioni. Il segno di
# chi ha reagito è già stato consumato.
func _resolve_reaction(reaction: ReactionData, who: Array) -> void:
	_m33a_reaction_started()  # Passo M33a
	var positions: PackedVector2Array = PackedVector2Array()
	for i: int in who:
		positions.append(_pos[i])
	# Detonazione: prima che gli altri effetti tocchino la bruciatura.
	if reaction.detonation_burn_share > 0.0 or reaction.detonation_damage > 0.0:
		_detonate(reaction, who)
	# Chi ha reagito prende l'effetto una volta sola.
	var touched: Dictionary = {}
	for i: int in who:
		touched[i] = true
		if _hp[i] > 0.0:
			_apply_reaction_to(i, reaction)
	if reaction.radius > 0.0:
		# E lo prendono i nemici attorno, una volta sola anche se hanno vicini
		# più nemici che hanno reagito.
		for s: int in mini(who.size(), MAX_REACTION_SOURCES):
			var center: Vector2 = positions[s]
			for j: int in _count:
				if _hp[j] <= 0.0 or touched.has(j):
					continue
				var reach: float = reaction.radius + _radius[j]
				if _pos[j].distance_squared_to(center) <= reach * reach:
					touched[j] = true
					_apply_reaction_to(j, reaction)
	_magnetize(reaction, who)  # Passo M33b: Calamita
	reactions_triggered.emit(reaction, positions, PackedVector2Array(), _hit_source)


# Gli effetti di una reazione su un nemico vivo.
func _apply_reaction_to(i: int, reaction: ReactionData) -> void:
	if reaction.damage > 0.0:
		_apply_damage(i, reaction.damage, 0, false, 1.0, false)
		if _hp[i] <= 0.0:
			return
	# Ruggine: gli stati che ha addosso durano di più (prima di quelli nuovi
	# della reazione stessa).
	if reaction.state_time_multiplier > 1.0:
		_stretch_states(i, reaction.state_time_multiplier)
	if reaction.stun_seconds > 0.0 or reaction.slow_seconds > 0.0:
		_apply_statuses(i, reaction.slow_fraction, reaction.slow_seconds, reaction.stun_seconds)
	if reaction.armor_break_seconds > 0.0:
		_apply_armor_break(i, reaction.armor_break_bonus, reaction.armor_break_seconds)
	# Incendio: una bruciatura che non fa crescere quella che c'è.
	if reaction.burn_seconds > 0.0 and reaction.burn_damage_per_second > 0.0:
		_apply_burn(i, reaction.burn_damage_per_second, reaction.burn_seconds, false)
	# Polline: il segno di un elemento, per le reazioni dopo.
	if reaction.spread_mark != null:
		_set_mark(i, _type_index.get(reaction.spread_mark, 0), 1.0, 1.0, 1, true)
	_m33a_apply_to(i, reaction)  # Passo M33a
	_apply_m34_to(i, reaction)  # Passo M34: le reazioni della Corruzione


# Ruggine: i secondi che restano a ogni stato a tempo del nemico i (gli 8
# degli elementi, stordito e terrorizzato) diventano multiplier volte tanti.
# All'amo e la tagliola non sono stati: restano come sono.
func _stretch_states(i: int, multiplier: float) -> void:
	var status: int = _status[i]
	if status & STATUS_SLOW != 0:
		_slow_left[i] *= multiplier
	if status & STATUS_STUN != 0:
		_stun_left[i] *= multiplier
	if status & STATUS_ARMOR_BROKEN != 0:
		_armor_left[i] *= multiplier
	if status & STATUS_BURN != 0:
		_burn_left[i] *= multiplier
	if status & STATUS_TERROR != 0:
		_terror_left[i] *= multiplier
	if status & STATUS_UNBALANCED != 0:
		_unbalance_left[i] *= multiplier
	if status & STATUS_WEAKENED != 0:
		_weaken_left[i] *= multiplier
	if status & STATUS_CONFUSED != 0:
		_confuse_left[i] *= multiplier
	if status & STATUS_CHARGED != 0:
		_charge_left[i] *= multiplier
	if status & STATUS_CORRUPTED != 0:
		_corrupt_left[i] *= multiplier


# Detonazione: la bruciatura di chi ha reagito esplode tutta insieme. Lo
# scoppio vale detonation_damage più detonation_burn_share del danno che la
# bruciatura avrebbe fatto nei secondi che le restavano (una bruciatura per
# sempre vale come detonation_damage e basta); lo prende lui e chi gli sta
# entro detonation_radius (uno scoppio per ogni nemico che esplode, al massimo
# MAX_REACTION_SOURCES). La bruciatura se ne va (se lo scoppio lo uccide, è
# morto mentre bruciava).
func _detonate(reaction: ReactionData, who: Array) -> void:
	var blasts: Array = []  # [centro, danno]
	for s: int in mini(who.size(), MAX_REACTION_SOURCES):
		var i: int = who[s]
		var blast: float = reaction.detonation_damage
		if _status[i] & STATUS_BURN != 0 and is_finite(_burn_left[i]):
			blast += _burn_dps[i] * maxf(_burn_left[i], 0.0) * reaction.detonation_burn_share
		if blast > 0.0:
			blasts.append([_pos[i], blast, i])
	for item: Array in blasts:
		var center: Vector2 = item[0]
		var blast: float = item[1]
		var exploding: int = item[2]
		if _hp[exploding] > 0.0:
			_apply_damage(exploding, blast, 0, false, 1.0, false)
			if _hp[exploding] > 0.0 and _status[exploding] & STATUS_BURN != 0:
				_burn_left[exploding] = 0.0
				_status[exploding] &= ~STATUS_BURN
				_write_look(exploding)
		if reaction.detonation_radius <= 0.0:
			continue
		for j: int in _count:
			if j == exploding or _hp[j] <= 0.0:
				continue
			var reach: float = reaction.detonation_radius + _radius[j]
			if _pos[j].distance_squared_to(center) <= reach * reach:
				_apply_damage(j, blast, 0, false, 1.0, false)


## Da collegare al segnale card_applied della progressione: una carta che
## riguarda una reazione ne cambia un numero.
func on_card_applied(card: CardData) -> void:
	if card.kind != CardData.Kind.REACTION:
		return
	var index: int = type_chart.reactions.find(card.reaction)
	if index == -1:
		return
	var reaction: ReactionData = _reactions[index]
	if not card.property in reaction:
		push_warning("Carta %s: la reazione non ha un numero che si chiama %s." % [card.display_name, card.property])
		return
	reaction.set(card.property, card.apply_to(reaction.get(card.property)))


# Danno in più dei mostri su chi è a terra, secondo la classe.
var _downed_bonus: float = 0.0


## Da collegare al segnale class_chosen della schermata di scelta: quanto si
## resta a terra, e quanto si prende in più dai mostri.
func on_class_chosen(tamer_class: ClassData) -> void:
	_downed_bonus = tamer_class.downed_damage_bonus
	_knockdown_seconds = tamer_class.knockdown_seconds if tamer_class.knockdown_seconds > 0.0 else combat_config.knockdown_seconds


## Da collegare al segnale screen_damage_requested del sistema All-Out: toglie
## HP a ogni nemico dentro il terreno inquadrato.
func on_screen_damage_requested(attack: AttackInfo) -> void:
	_set_hitter(attack.source, attack.technique)
	var attack_bit: int = _type_bit.get(attack.attack_type, 0)
	var knocked_down: int = 0
	# Stratega: tra gli elementi della squadra, per ogni nemico si usa quello a cui è debole.
	var pool_bits: int = 0
	for element: TypeData in attack.weakness_pool:
		pool_bits |= _type_bit.get(element, 0)
	for i: int in _count:
		if _hp[i] <= 0.0:
			continue
		if not _is_in_view(_pos[i], 0.0):
			continue
		# Cacciatore: chi è a terra con pochi HP viene eliminato subito.
		if attack.execute_downed_below > 0.0 and _state[i] == STATE_DOWNED \
				and _hp[i] < _kind_max_hp[_type[i]] * attack.execute_downed_below:
			_hp[i] = 0.0
			_count_kill(i)
			continue
		var bit: int = attack_bit
		if pool_bits != 0:
			var matching: int = _kind_weak_bits[_type[i]] & pool_bits
			if matching & attack_bit == 0:
				bit = matching & -matching if matching != 0 else attack_bit  # uno solo degli elementi a cui è debole, o quello del colpo
		if _apply_damage(i, attack.damage, bit, attack.can_knock_down and bit == attack_bit, attack.downed_multiplier, attack.can_react):
			knocked_down += 1
		if attack.attack_type != null and _hp[i] > 0.0:
			_apply_attack_states(i, attack)
			_write_look(i)
	if knocked_down > 0:
		_report_knockdowns(knocked_down)


## Da collegare al segnale spawn_requested del sistema Run.
## stage_two_share: la parte dei nemici di stadio 2 (0 se il segnale non lo dice).
func on_spawn_requested(amount: int, element: TypeData, share: float, speed_multiplier: float, stage_two_share: float = 0.0) -> void:
	_spawn_many(amount, -1, element, share, speed_multiplier, stage_two_share)


## Da collegare al segnale elite_requested del sistema Run: arriva un élite,
## appena fuori dallo schermo come gli altri nemici. La creatura deve essere
## fra enemy_types (lì si prepara il suo sprite).
func on_elite_requested(kind: EnemyData) -> void:
	var index: int = enemy_types.find(kind)
	if index == -1:
		push_warning("Orda: l'élite '%s' non è fra le specie dell'orda (enemy_types)." % kind.display_name)
		return
	var before: int = _count
	_spawn_many(1, index, null, 0.0, 1.0, 0.0)
	if _count == before:
		return
	var i: int = _count - 1
	_elite_id[i] = _elite_serial
	_elite_serial += 1
	_elites_alive += 1
	elite_spawned.emit(_elite_id[i], kind, _pos[i])


# Quanto vale il danno che il nemico i fa al domatore, per i suoi stati:
# corrotto (di più) e indebolito (di meno).
func _dealt_multiplier(i: int) -> float:
	var multiplier: float = 1.0
	if _status[i] & STATUS_CORRUPTED != 0:
		multiplier *= _corrupted_dealt
	if _status[i] & STATUS_WEAKENED != 0:
		multiplier *= _weaken_factor[i]
	multiplier *= _mutation_dealt(i)  # Passo M34: Mutazione
	return multiplier


# Gli élite vivi, per chi disegna la barra sopra di loro e per chi li aspetta.
func _report_elites() -> void:
	var ids: PackedInt32Array = PackedInt32Array()
	var positions: PackedVector2Array = PackedVector2Array()
	var hps: PackedFloat32Array = PackedFloat32Array()
	var max_hps: PackedFloat32Array = PackedFloat32Array()
	var staggers: PackedInt32Array = PackedInt32Array()
	var stagger_maxes: PackedInt32Array = PackedInt32Array()
	var downed: PackedByteArray = PackedByteArray()
	var heights: PackedFloat32Array = PackedFloat32Array()
	var held: PackedByteArray = PackedByteArray()
	var dealt: PackedFloat32Array = PackedFloat32Array()
	if _elites_alive > 0:
		for i: int in _count:
			if _elite_id[i] < 0 or _hp[i] <= 0.0:
				continue
			var kind: int = _type[i]
			ids.append(_elite_id[i])
			positions.append(_pos[i])
			hps.append(_hp[i])
			max_hps.append(_kind_max_hp[kind])
			staggers.append(_stagger[i])
			stagger_maxes.append(_kind_stagger_hits[kind])
			downed.append(1 if _state[i] == STATE_DOWNED else 0)
			heights.append(_kind_draw_half[kind] * 2.0 + (_float_height if _kind_floats[kind] == 1 else 0.0) + _elite_lift(i))
			held.append(1 if _status[i] & (STATUS_STUN | STATUS_TERROR | STATUS_CONFUSED) != 0 or _m33a_holds(i) or _wiles.stops(i) else 0)
			dealt.append(_dealt_multiplier(i))
	_elites_shown = not ids.is_empty()
	elites_changed.emit(ids, positions, hps, max_hps, staggers, stagger_maxes, downed, heights, held)
	elites_dealt_changed.emit(ids, dealt)
	# Gli élite sconfitti, sdraiati in attesa di sparire (per il segno sopra di loro).
	var lying_ids: PackedInt32Array = PackedInt32Array()
	var lying_positions: PackedVector2Array = PackedVector2Array()
	var lying_heights: PackedFloat32Array = PackedFloat32Array()
	var lying_left: PackedFloat32Array = PackedFloat32Array()
	var lying_total: PackedFloat32Array = PackedFloat32Array()
	if _elites_alive > 0:
		for i: int in _count:
			if _elite_id[i] < 0 or _defeat_left[i] <= 0.0 or _purifying[i] == 1 or _is_returning(i):
				continue
			var kind: int = _type[i]
			lying_ids.append(_elite_id[i])
			lying_positions.append(_lying_center(i))
			lying_heights.append(_fallen_height(i))
			lying_left.append(_defeat_left[i])
			lying_total.append(_kind_defeated_seconds[kind])
	if not lying_ids.is_empty() or _defeated_shown:
		_defeated_shown = not lying_ids.is_empty()
		defeated_elites_changed.emit(lying_ids, lying_positions, lying_heights, lying_left, lying_total)


## Da collegare al segnale pact_accepted del sistema Patto: l'élite elite_id
## torna carino. Invece di restare a terra il tempo che gli resta si purifica
## in purify_seconds di gioco (CorruptionConfig): la corruzione (velo viola,
## occhi rossi) svanisce, si vede lo sprite vero che si schiarisce, e sparisce
## in una luce (elite_purified, poi elite_removed come sempre). Il segno
## "SCONFITTO" se ne va subito.
func on_pact_accepted(elite_id: int, _kind: EnemyData, _offer: PactOfferData, _slot: int) -> void:
	for i: int in _count:
		if _elite_id[i] != elite_id or _defeat_left[i] <= 0.0 or _purifying[i] == 1:
			continue
		_purifying[i] = 1
		var seconds: float = corruption.purify_seconds if corruption != null else 0.0
		if seconds > 0.0:
			_defeat_left[i] = seconds
		else:
			_end_defeat(i)
		return


# Il colore dell'élite i che si purifica: il quarto numero del dato extra,
# negativo, dice allo shader quanto è svanita la corruzione (nella prima parte
# del tempo, purify_fade_share); poi la tinta sale oltre il normale e lo
# sprite si schiarisce fino quasi al bianco (purify_glow).
func _write_purify(i: int, b: int) -> void:
	var total: float = corruption.purify_seconds if corruption != null else 0.0
	var done: float = clampf(1.0 - _defeat_left[i] / total, 0.0, 1.0) if total > 0.0 else 1.0
	var share: float = clampf(corruption.purify_fade_share, 0.01, 1.0) if corruption != null else 1.0
	var fade: float = smoothstep(0.0, 1.0, clampf(done / share, 0.0, 1.0))
	var glow: float = clampf((done - share) / maxf(1.0 - share, 0.001), 0.0, 1.0)
	if corruption != null:
		glow *= corruption.purify_glow
	var tint: float = _type_colors[_type[i]].r * (1.0 + glow)
	_buffer[b + 12] = tint
	_buffer[b + 13] = tint
	_buffer[b + 14] = tint
	_buffer[b + 19] = -fade


## Da collegare al segnale attack_telegraphed di EliteAttacks (insieme ad
## attack_landed e attack_cancelled): mentre carica il colpo l'élite sta fermo
## (come nella tagliola, finché il colpo parte o si perde) e guarda verso l'area.
func on_elite_attack_telegraphed(_attack: int, elite: int, technique: TechniqueData, _shape: TechniqueData.Shape, a: PackedVector2Array, b: PackedVector2Array, _size: float, seconds: float) -> void:
	var i: int = _elite_index(elite)
	if i == -1:
		return
	_pin_left[i] = INF
	_in_charge[elite] = true
	if not _stones.feelers.is_empty():
		_stones.tremble()
	_knock[i] = Vector2.ZERO
	if not b.is_empty():
		var toward: Vector2 = b[0] if b[0].distance_squared_to(_pos[i]) > 0.0001 else a[0]
		var side: float = (toward - _pos[i]).dot(_facing_side)
		if absf(side) > FACING_MIN_SPEED:
			_facing_right[i] = 1 if side > 0.0 else 0
	# Balzo e carica: l'élite va fino al punto del colpo (il centro del
	# cerchio del balzo, la fine della linea della carica), alla velocità
	# della tecnica, e ci arriva quando il colpo parte; dopo resta lì.
	if technique != null and not a.is_empty() and EliteAttacks.moves_elite(technique):
		var leap: bool = technique.effect == TechniqueData.Effect.LEAP_AND_BURN
		var to: Vector2 = a[0] if leap else b[0]
		var travel: float = minf(_pos[i].distance_to(to) / technique.dash_speed, seconds)
		if travel > 0.0:
			var arc := PackedFloat32Array()
			if leap:
				arc = LeapArc.plan(map_shape, _pos[i], to, config.obstacle_leap_clearance, config.obstacle_leap_rise)
			_elite_moves[elite] = [_pos[i], to, seconds - travel, travel, 0.0, technique.leap_height if leap else 0.0, arc]


## Da collegare al segnale attack_landed di EliteAttacks: lo scatto del colpo.
func on_elite_attack_landed(_attack: int, elite: int, _technique: TechniqueData, _shape: TechniqueData.Shape, _a: PackedVector2Array, _b: PackedVector2Array, _size: float, _color: Color, hit_tamer: bool) -> void:
	_mixed.elite_landed(elite)
	_in_charge.erase(elite)
	var i: int = _elite_index(elite)
	if i != -1:
		_heads.attacked(i)
		# Passo M21: anche il colpo dell'élite conta per la Memoria di Ebb Tide.
		if hit_tamer:
			_struck_tamer_at[i] = _anim_time
		if _elite_moves.has(elite):
			# Il colpo parte: l'élite è arrivato (anche se il frame è stato lungo).
			_pos[i] = _elite_moves[elite][1]
			_knock[i] = Vector2.ZERO
			if config.elite_landing_hold > 0.0:
				_elite_holds[elite] = config.elite_landing_hold
		_pin_left[i] = 0.0
		_pop_left[i] = _pop_seconds
	_elite_moves.erase(elite)


## Da collegare al segnale attack_cancelled di EliteAttacks: l'élite torna
## libero; se stava saltando o caricando si ferma dov'è (e torna a terra, dove può stare).
func on_elite_attack_cancelled(_attack: int, elite: int) -> void:
	_in_charge.erase(elite)
	var i: int = _elite_index(elite)
	if i != -1:
		_pin_left[i] = 0.0
		_break_off(i)
	_elite_moves.erase(elite)


# Il balzo o la carica dell'élite i si interrompe: se era già partito torna a terra da lì.
func _break_off(i: int) -> void:
	if _elite_moves.has(_elite_id[i]) and _elite_moves[_elite_id[i]][2] <= 0.0:
		_bring_down(i, _elite_lift(i))


# Balzi e cariche degli élite (vedi _elite_moves): passata l'attesa, l'élite
# va in linea retta verso il punto del colpo; nel balzo sale e scende ad arco
# (come il Balzo fiammante del furetto della squadra). Chi non c'è più, o è
# sconfitto, smette.
func _move_elites(sim_delta: float) -> void:
	for elite: int in _elite_moves.keys():
		var i: int = _elite_index(elite)
		if i == -1 or _state[i] == STATE_DOWNED:
			if i != -1:
				_break_off(i)
			_elite_moves.erase(elite)
			continue
		var move: Array = _elite_moves[elite]
		move[2] -= sim_delta
		if move[2] > 0.0:
			continue
		move[4] = minf(move[4] - minf(move[2], 0.0), move[3])
		move[2] = 0.0
		_pos[i] = (move[0] as Vector2).lerp(move[1], move[4] / move[3])
		if map_shape != null:
			_pos[i] = map_shape.nearest_inside(_pos[i])  # il bordo può rientrare fra i due punti
		_knock[i] = Vector2.ZERO


# Gli élite appena arrivati (vedi _elite_holds), come posti nell'orda: nella
# spinta tra nemici si spostano gli altri. Quasi sempre è un elenco vuoto.
func _landed_elites(sim_delta: float) -> PackedInt32Array:
	var landed: PackedInt32Array = PackedInt32Array()
	for elite: int in _elite_holds.keys():
		var i: int = _elite_index(elite)
		if i == -1 or _elite_holds[elite] <= 0.0:
			_elite_holds.erase(elite)
			continue
		_elite_holds[elite] -= sim_delta
		landed.append(i)
	return landed


# Quanto è alto da terra l'élite i in questo momento (arco del balzo).
func _elite_lift(i: int) -> float:
	if _elite_moves.is_empty() or _elite_id[i] < 0 or not _elite_moves.has(_elite_id[i]):
		return 0.0
	var move: Array = _elite_moves[_elite_id[i]]
	if move[5] <= 0.0 or move[2] > 0.0:
		return 0.0
	return LeapArc.lift(move[6], clampf(move[4] / move[3], 0.0, 1.0), 1.0, move[5])


# Dove sta nell'orda l'élite con questo numero (-1 se non c'è più).
func _elite_index(elite: int) -> int:
	if _elites_alive <= 0:
		return -1
	for i: int in _count:
		if _elite_id[i] == elite and _hp[i] > 0.0:
			return i
	return -1


## Da collegare al segnale decoy_changed del combattimento.
func on_decoy_changed(active: bool, center: Vector2, radius: float) -> void:
	_decoy_active = active
	_decoy_center = center
	_decoy_radius = radius


## Da collegare al segnale vortex_changed del combattimento. source e
## technique: chi l'ha lanciato e con quale tecnica (per enemies_pulled).
func on_vortex_changed(active: bool, center: Vector2, radius: float, pull_speed: float, source: int, technique: TechniqueData) -> void:
	_set_pull(active, center, radius, pull_speed, source, technique, false)


## Da collegare al segnale lure_changed della squadra: la Luce esca del mostro
## monster (tartaruga allo stadio 3). Finché è accesa tira verso di lei i
## nemici entro radius, come il gorgo (con enemies_pulled, senza tecnica);
## i terrorizzati invece ne scappano, oltre che dal domatore. Chi è tirato è
## all'amo, finché la luce lo tira e per lure_hook_seconds dopo (passo M15).
func on_lure_changed(monster: int, active: bool, center: Vector2, radius: float, pull_speed: float, _seconds: float, _color: Color) -> void:
	_set_pull(active, center, radius, pull_speed, monster, null, true, _lure_hook_seconds)
	on_flee_point_changed(active, center)


## Da collegare al segnale hunters_changed della squadra (la fame del tasso,
## passo M17): i mostri che inseguono i nemici non corrotti e dove sono.
## L'orda risponde a ogni frame con hunt_targets_changed.
func on_hunters_changed(hunters: PackedInt32Array, positions: PackedVector2Array) -> void:
	_hunters = hunters
	_hunter_positions = positions


# Per ogni mostro che insegue, il nemico vivo non corrotto più vicino a lui
# (dovunque; non i morti, gli élite sconfitti né chi si sta purificando).
func _report_hunt_targets() -> void:
	var targets: PackedVector2Array = PackedVector2Array()
	for k: int in mini(_hunters.size(), _hunter_positions.size()):
		var from: Vector2 = _hunter_positions[k]
		var best: Vector2 = NO_ENEMY
		var best_sq: float = INF
		for i: int in _count:
			if _hp[i] <= 0.0 or _status[i] & STATUS_CORRUPTED != 0 or _purifying[i] == 1:
				continue
			var dist_sq: float = _pos[i].distance_squared_to(from)
			if dist_sq < best_sq:
				best_sq = dist_sq
				best = _pos[i]
		targets.append(best)
	hunt_targets_changed.emit(_hunters, targets)


## Da collegare al segnale trap_lures_changed del combattimento: le tagliole
## a terra che attirano i nemici vicini (Esca nelle tagliole), centro e
## raggio di ognuna (elenchi vuoti = nessuna). Chi è dentro il raggio cammina
## verso la tagliola (alla sua velocità) invece che verso il domatore; il
## gorgo e la Luce esca vincono su di lei. Non mette all'amo.
func on_trap_lures_changed(centers: PackedVector2Array, radii: PackedFloat32Array) -> void:
	_trap_lure_centers = centers
	_trap_lure_radii = radii


# Accende (o cambia) o spegne l'area che tira di source con technique.
# hook_seconds > 0: chi è tirato resta all'amo (la Luce esca).
func _set_pull(active: bool, center: Vector2, radius: float, pull_speed: float, source: int, technique: TechniqueData, spares_terrified: bool, hook_seconds: float = 0.0) -> void:
	for k: int in _pulls.size():
		if _pulls[k][3] == source and _pulls[k][4] == technique:
			_pulls.remove_at(k)
			break
	if active:
		# Un'area nuova: ogni nemico può essere contato di nuovo.
		_pull_serial += 1
		_pulls.append([center, radius, pull_speed, source, technique, _pull_serial, 1 if spares_terrified else 0, hook_seconds])


## Punto da cui i terrorizzati scappano, oltre che dal domatore: l'esca-luce
## della tartaruga allo stadio 3 (lo accende on_lure_changed) e la scena di
## prova degli stati.
func on_flee_point_changed(active: bool, center: Vector2) -> void:
	_flee_active = active
	_flee_center = center


## Da collegare al segnale sim_speed_changed del sistema Tempo.
func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## Da collegare al segnale position_changed del domatore.
func on_tamer_position_changed(tamer_position: Vector3) -> void:
	_tamer_pos = Vector2(tamer_position.x, tamer_position.z)


## Da collegare al segnale ground_view_changed della camera. La camera può
## essere girata: si tengono la destra e il basso dello schermo, e lungo quelli
## si misura se un nemico è inquadrato.
func on_ground_view_changed(corners: PackedVector2Array) -> void:
	# Allarga il contorno dello schermo: i nemici nascono su questa linea.
	var center: Vector2 = Vector2.ZERO
	for c: Vector2 in corners:
		center += c
	center /= corners.size()
	_spawn_center = center
	_view_right = (corners[1] - corners[0]).normalized()
	_view_down = Vector2(-_view_right.y, _view_right.x)
	var world_corners: PackedVector2Array = corners
	corners = PackedVector2Array()
	for c: Vector2 in world_corners:
		corners.append(Vector2(c.dot(_view_right), c.dot(_view_down)))
	_view_half_width = (corners[1].x - corners[0].x + corners[2].x - corners[3].x) * 0.25
	_view_half_depth = (corners[3].y - corners[0].y) * 0.5
	_view_top_z = corners[0].y
	_view_bottom_z = corners[3].y
	_view_top_half = corners[1].x
	_view_widening = (corners[2].x - corners[1].x) / (corners[3].y - corners[0].y)
	_spawn_outline.clear()
	for c: Vector2 in world_corners:
		_spawn_outline.append(c + (c - center).normalized() * config.spawn_margin * 2.0)
	# Riquadri per cercare il gruppo più fitto: coprono tutto lo schermo.
	if config.density_cell_size > 0.0:
		var widest: float = maxf(absf(corners[1].x), absf(corners[2].x))
		_density_left = -widest
		_density_cols = ceili(widest * 2.0 / config.density_cell_size)
		_density_rows = ceili((_view_bottom_z - _view_top_z) / config.density_cell_size)
		_density_count.resize(_density_cols * _density_rows)
		_density_sum.resize(_density_cols * _density_rows)


## Da collegare al segnale layout_changed delle zone: i lati su cui si contano i
## nemici per i mostri di Perimetro sono quelli delle zone, non dello schermo.
func on_zones_changed(_around_radius: float, _field: PackedVector2Array, outer: PackedVector2Array) -> void:
	_zone_half = Vector2.ZERO
	for p: Vector2 in outer:
		_zone_half = _zone_half.max(p.abs())


# Chi ha un posto suo dove andare invece che dal domatore (1), e quale. Vuoti in
# partita: li riempie solo l'orda della prova della brughiera (ZonesHorde).
var _guided: PackedByteArray = PackedByteArray()
# Chi i mostri non mirano da soli (1): vuoto nel gioco, lo riempie ZonesHorde (la guerra fra corrotti).
var _spared: PackedByteArray = PackedByteArray()
var _guides: PackedVector2Array = PackedVector2Array()


# Il ciclo dell'orda, in tre passate su tutti i nemici:
# 1) ognuno avanza verso il domatore e viene messo nella griglia;
# 2) i nemici che si sovrappongono si spingono a vicenda (solo tra celle vicine);
# 3) si applica la spinta, si controlla il contatto col domatore e si disegna.
func _update_enemies(sim_delta: float) -> void:
	_prey.advance(sim_delta)
	_update_m34(sim_delta)  # Passo M34: le reazioni della Corruzione
	if not _passes.is_empty():
		_pass_states()
	var luring: bool = _mixed.baits_on
	if luring:
		_mixed.age_baits(sim_delta)
	_mixed.advance(sim_delta)
	_wiles.advance(sim_delta)
	_fruits.advance(sim_delta)
	if _dead_pending > 0:
		_remove_dead()
	if luring:
		_mixed.list_baits()
		luring = _mixed.baits_on
	if not _elite_moves.is_empty():
		_move_elites(sim_delta)
	# Passo M33a: i blocchi della Fusione, e se servono i conti del passo.
	var m33a: bool = _m33a_frame_start(sim_delta)
	var storm_count: int = _storm_centers.size()
	var fog_count: int = _fog_centers.size()
	var target: Vector2 = _tamer_pos
	var tamer_radius: float = tamer_data.radius
	var head: PackedInt32Array = _grid.head
	var next: PackedInt32Array = _grid.next
	var cols: int = _grid.cols

	# 1) Avanzata e griglia. Chi è dentro il raggio di un'illusione va verso
	# di lei invece che verso il domatore.
	_grid.clear()
	var decoy_active: bool = _decoy_active
	var decoy: Vector2 = _decoy_center
	var decoy_reach_sq: float = _decoy_radius * _decoy_radius
	var pulls: Array = _pulls
	var pull_count: int = pulls.size()
	var pulled_now: PackedInt32Array = PackedInt32Array()
	pulled_now.resize(pull_count)
	var vortex_step: float = 0.0
	var pulled_by: int = 0  # quale tiro: prima le aree, poi le tempeste
	var trap_lures: PackedVector2Array = _trap_lure_centers
	var trap_lure_radii: PackedFloat32Array = _trap_lure_radii
	var trap_lure_count: int = mini(trap_lures.size(), trap_lure_radii.size())
	var guided: bool = not _guided.is_empty()
	var wily: bool = _wiles.on
	var heeds: bool = _heads.on
	var drags: bool = not _quills.skewerers.is_empty()
	# La mappa: chi ferma al bordo, chi agli ostacoli; e se serve sapere da dove si parte.
	var border: MapShape = _border()
	var obstacles: MapShape = _obstacles()
	var keeps_start: bool = border != null or obstacles != null
	# Chi è fermo contro un ostacolo, tirato o in fuga: non lo sposta nemmeno la folla, se no
	# tremerebbero tutti. Vuoto finché non ce n'è uno.
	var held: PackedByteArray = PackedByteArray()
	var any_held: bool = false
	# Se un tiro ha qualcuno fermo contro un ostacolo (il fotogramma prima, e questo) gli altri
	# presi da quel tiro fanno la fila; e di quanto al massimo la folla sposta chi è in fila (0 =
	# non lo è).
	var blocked: PackedByteArray = PackedByteArray()
	var blocks_now: PackedByteArray = PackedByteArray()
	var queues: bool = not _blocked_pulls.is_empty() or _blocked_storms.has(1)
	var queued: PackedFloat32Array = PackedFloat32Array()
	if queues:
		for pull: Array in pulls:
			blocked.append(int(_blocked_pulls.has(pull[5])))
		blocked.append_array(_blocked_storms)
		blocked.resize(pull_count + storm_count)
		queued.resize(_count)
	# Chi deve girare attorno a un ostacolo, e da che parte.
	var field: HordeField = _field if _field != null and _field.is_ready() else null
	if field != null:
		field.look(_pos, _type, _kind_floats, _count, _arounds, _ways)
	# Il quadrato del passo oltre il quale guardare solo dove finisce non basta, e di quello
	# che, finito dentro un ostacolo, ha di sicuro più vicina la riva da cui è partito.
	var sure_step_sq: float = obstacles.sure_step() ** 2 if obstacles != null else INF
	var short_step: float = sqrt(sure_step_sq) * 0.5
	var thrown_step: float = minf(short_step, config.grid_cell_size)
	# I segni della mappa, letti qui: per chi sta in una cella vuota (quasi tutti) chiamare
	# MapShape.blocks costerebbe più di tutto il resto.
	var marks: PackedByteArray = obstacles.marks() if obstacles != null else PackedByteArray()
	var marks_area: Rect2 = obstacles.rect if not marks.is_empty() else Rect2()
	var marks_left: float = marks_area.position.x
	var marks_top: float = marks_area.position.y
	var marks_right: float = marks_area.end.x if not marks.is_empty() else -INF
	var marks_bottom: float = marks_area.end.y
	var marks_cell: float = obstacles.cell if obstacles != null else 1.0
	var marks_cols: int = obstacles.grid_size().x if not marks.is_empty() else 0
	var flee_active: bool = _flee_active
	var flee: Vector2 = _flee_center
	var terror_speed: float = _terror_speed
	# Passo M23: le barriere (chi ferma ognuno, chi ci è vicino, i colpi presi).
	var bar_count: int = _bar_count
	var holds: bool = _locks != null and _locks.holding
	if holds:
		_locks.hold_on(sim_delta)
	if bar_count > 0:
		_bar_blocked.resize(_count)
		_bar_blocked.fill(-1)
		_bar_near.resize(_count)
		_bar_near.fill(0)
		_bar_hits.fill(0.0)
	var terrified_now: PackedVector2Array = PackedVector2Array()
	# Da qui in giù ciò che si guarda per ogni nemico (_is_defeated_elite, _haste_speed, _grown) è
	# scritto per esteso, o chiamato solo se serve: una chiamata a testa pesa più del conto.
	for i: int in _count:
		if _hp[i] <= 0.0 and _elite_id[i] >= 0:
			# Élite sconfitto: resta sdraiato dov'è finché il suo tempo finisce.
			# Fuori dalla griglia: nessuno lo urta e nessun colpo lo trova.
			_vel[i] = Vector2.ZERO
			if _defeat_left[i] > 0.0:
				_down_age[i] += sim_delta
				if _stays_down(i):
					continue
				if _is_returning(i):
					_step_return(i, sim_delta)
					continue
				_defeat_left[i] -= sim_delta
				if _defeat_left[i] <= 0.0:
					_end_defeat(i)
			continue
		var p: Vector2 = _pos[i]
		var p_start: Vector2 = p
		if keeps_start:
			_step_from[i] = p
		var walked: bool = false
		# Inchiodato dalla tagliola: non si muove e niente lo sposta.
		var pinned: bool = false
		if _pin_left[i] > 0.0:
			_pin_left[i] -= sim_delta
			pinned = _pin_left[i] > 0.0
			if not pinned:
				_pin_left[i] = 0.0
		# Passo M33a: albero, sospeso o saldato in un blocco: niente lo sposta
		# (il blocco lo muove dopo); innestato: va verso il nemico da colpire.
		var m33a_move: int = M33A_FREE
		if m33a:
			_m33a_flags[i] = 0
			if _m33a_on:
				m33a_move = _m33a_tick(i, sim_delta)
				if m33a_move == M33A_STAY or m33a_move == M33A_FUSED:
					pinned = true
		# Chi è stato respinto percorre prima la sua spinta, senza avanzare.
		# Chi è inchiodato dall'Ancora mentre la mossa lo spingeva finisce prima la spinta: è
		# l'unico chiodo che arriva insieme a una spinta (gli altri la tolgono subito).
		var knock: Vector2 = _knock[i]
		if pinned and (_pin_left[i] <= 0.0 or m33a_move != M33A_FREE):
			knock = Vector2.ZERO
			_knock[i] = knock
		var being_pushed: bool = knock != Vector2.ZERO
		if being_pushed:
			var pushed: Vector2 = knock.limit_length(KNOCKBACK_SPEED * sim_delta)
			p += pushed
			_pos[i] = p
			knock -= pushed
			_knock[i] = knock if knock.length_squared() > 0.0001 else Vector2.ZERO
		var goal: Vector2 = target
		if guided and _guided[i] == 1:
			goal = _guides[i]
		if wily and _wiles.ways[i] != HordeWiles.Way.NONE:
			goal = _wiles.goals[i]
		if decoy_active and p.distance_squared_to(decoy) <= decoy_reach_sq:
			goal = decoy
		# Esca nelle tagliole: va verso la tagliola (fin sopra, per calpestarla).
		var to_trap: bool = false
		if trap_lure_count > 0 and not pinned:
			for k: int in trap_lure_count:
				var lure_reach: float = trap_lure_radii[k]
				if p.distance_squared_to(trap_lures[k]) <= lure_reach * lure_reach:
					goal = trap_lures[k]
					to_trap = true
					break
		# Il gorgo vince su tutto: trascina anche chi è a terra o stordito
		# (la Luce esca non i terrorizzati). Se ce n'è più d'uno, il primo.
		var pulled: bool = false
		var snagged: bool = false
		if pull_count > 0 and not pinned:
			for k: int in pull_count:
				var pull: Array = pulls[k]
				var reach: float = pull[1]
				if p.distance_squared_to(pull[0]) > reach * reach:
					continue
				if pull[6] == 1 and _status[i] & STATUS_TERROR != 0:
					continue
				pulled = true
				pulled_by = k
				goal = pull[0]
				if not _trawl_spots.is_empty() and (pull[7] as float) > 0.0:
					goal = _trawled_to(i, pull)
					snagged = goal != pull[0]
				vortex_step = (pull[2] as float) * sim_delta * _effect_share(i)
				# La Luce esca: chi è tirato è all'amo.
				if (pull[7] as float) > 0.0 and _hp[i] > 0.0:
					_apply_hook(i, pull[7])
				if _locks != null:
					_locks.moved(i, pull[4], _status[i])
				# Tirato da quest'area per la prima volta: si conta.
				if _pulled_serial[i] != pull[5] and _hp[i] > 0.0:
					_pulled_serial[i] = pull[5]
					pulled_now[k] += 1
				break
		# Passo M33a: la Tempesta di sabbia trascina come un gorgo (il gorgo vince).
		if storm_count > 0 and not pulled and not pinned:
			for k: int in storm_count:
				var storm_reach: float = _storm_radii[k]
				if p.distance_squared_to(_storm_centers[k]) <= storm_reach * storm_reach:
					pulled = true
					pulled_by = pull_count + k
					goal = _storm_centers[k]
					vortex_step = _storm_pulls[k] * sim_delta * _effect_share(i)
					break
		# Passo M33a: dentro la nube di Vapore non vede il domatore e vaga.
		var in_fog: bool = false
		if fog_count > 0:
			for k: int in fog_count:
				var fog_reach: float = _fog_radii[k]
				if p.distance_squared_to(_fog_centers[k]) <= fog_reach * fog_reach:
					in_fog = true
					_m33a_flags[i] |= M33A_NO_ATTACK
					break
		var to_target: Vector2 = goal - p
		var dist: float = to_target.length()
		var gap: float = dist if (to_trap and not pulled) or snagged else dist - (_radius[i] + tamer_radius)
		var v: Vector2 = Vector2.ZERO
		# Il segno dell'ultimo colpo svanisce da solo.
		if _mark[i] != 0:
			_mark_left[i] -= sim_delta
			if _mark_left[i] <= 0.0:
				_mark[i] = 0
				_write_look(i)
		if _any_second and _second_mark[i] != 0:
			_fade_second(i, sim_delta)
		# Stati a tempo: scorrono, e quando uno finisce il nemico torna com'era.
		var speed: float = _speed[i]
		if wily:
			speed *= _wiles.paces[i]
		if drags and pulled:
			_quills.dragged[_uid[i]] = true
		# Passo M28: chi è stato spinto a correre (Blight, Grave Burst) va più in fretta.
		if _haste_left[i] > 0.0:
			speed *= _haste_speed(i, sim_delta)
		if _wind_left[i] > 0.0:
			_wind_left[i] -= sim_delta
			if to_target.dot(_wind_way[i]) < 0.0 and _status[i] & STATUS_TERROR == 0:
				speed *= 1.0 - _wind_slow[i]
		var status: int = _status[i]
		if status != 0:
			var kept: int = status
			if status & STATUS_SLOW != 0:
				_slow_left[i] -= sim_delta
				if _slow_left[i] <= 0.0:
					kept &= ~STATUS_SLOW
				else:
					speed *= _slow_factor[i]
			if status & STATUS_STUN != 0:
				_stun_left[i] -= sim_delta
				if _stun_left[i] <= 0.0:
					kept &= ~STATUS_STUN
			if status & STATUS_ARMOR_BROKEN != 0:
				_armor_left[i] -= sim_delta
				if _armor_left[i] <= 0.0:
					kept &= ~STATUS_ARMOR_BROKEN
			if status & STATUS_BURN != 0:
				# Danno nel tempo: continua ovunque sia il nemico.
				_burn_left[i] -= sim_delta
				if _hp[i] > 0.0 and _freeze_left[i] <= 0.0:  # Passo M34: Fermo immagine
					_hp[i] -= _burn_dps[i] * _taken_multiplier(i) * sim_delta
					if _hp[i] <= 0.0:
						# Il colpo finale è di chi ha messo la bruciatura.
						_hit_source = _burn_source[i]
						_hit_technique = _burn_technique[i]
						_hit_cause = KILL_OVER_TIME
						_count_kill(i)
						_hit_cause = KILL_HIT
						# Un élite battuto qui è già dove si stende: da adesso niente lo sposta.
						if obstacles != null and _is_defeated_elite(i):
							continue
				if _burn_left[i] <= 0.0:
					kept &= ~STATUS_BURN
					if _hp[i] > 0.0:
						_report_burn_end(i, false)
			if status & (STATUS_UNBALANCED | STATUS_WEAKENED | STATUS_CONFUSED | STATUS_CHARGED | STATUS_CORRUPTED) != 0:
				if status & STATUS_UNBALANCED != 0:
					_unbalance_left[i] -= sim_delta
					if _unbalance_left[i] <= 0.0:
						kept &= ~STATUS_UNBALANCED
				if status & STATUS_WEAKENED != 0:
					_weaken_left[i] -= sim_delta
					if _weaken_left[i] <= 0.0:
						kept &= ~STATUS_WEAKENED
				if status & STATUS_CONFUSED != 0:
					_confuse_left[i] -= sim_delta
					if _confuse_left[i] <= 0.0:
						kept &= ~STATUS_CONFUSED
				if status & STATUS_CHARGED != 0:
					_charge_left[i] -= sim_delta
					if _charge_left[i] <= 0.0:
						kept &= ~STATUS_CHARGED
				if status & STATUS_CORRUPTED != 0:
					_corrupt_left[i] -= sim_delta
					if _corrupt_left[i] <= 0.0:
						kept &= ~STATUS_CORRUPTED
			if status & STATUS_TERROR != 0:
				_terror_left[i] -= sim_delta
				if _terror_left[i] <= 0.0:
					kept &= ~STATUS_TERROR
				else:
					terrified_now.append(_pos[i])
			if status & STATUS_HOOKED != 0:
				_hook_left[i] -= sim_delta
				if _hook_left[i] <= 0.0:
					kept &= ~STATUS_HOOKED
			if kept != status:
				if _crowd.rude > 0.0 and status & ~kept & (STATUS_STUN | STATUS_TERROR) != 0 and _hp[i] > 0.0:
					# Risveglio brusco: chi si riprende barcolla.
					kept |= STATUS_UNBALANCED
					_unbalance_left[i] = maxf(_unbalance_left[i], _crowd.rude * _effect_share(i))
					_unbalance_falls[i] = maxi(_unbalance_falls[i], 1)
				status = kept
				_status[i] = kept
				_write_look(i)
		if _lodge_left[i] > 0.0:
			_lodge_left[i] -= sim_delta
			if _lodge_left[i] <= 0.0:
				_drop_lodged(i)
		var downed: bool = _state[i] == STATE_DOWNED
		if downed:
			# A terra: non avanza, e quando il tempo finisce si rialza.
			_down_left[i] -= sim_delta
			_down_age[i] += sim_delta
			if _down_left[i] <= 0.0:
				_state[i] = STATE_NORMAL
				_fall_held[i] = 0
				_rise_left[i] = _rise_seconds
				_write_look(i)
				if not _chase.trippers.is_empty():
					_chase.rose(i)
		# Se fra lui e il domatore c'è un ostacolo: da che parte girarci attorno. Solo chi va
		# dal domatore: chi ha un'altra meta ci va dritto.
		var around: Vector2 = _arounds[i] if field != null and goal == target else Vector2.ZERO
		if pulled:
			# Trascinato verso il centro del gorgo, alla velocità del gorgo. In fila, chi il
			# fotogramma prima la folla spingeva indietro aspetta: se il gorgo tirasse ancora, si
			# ammucchierebbero contro la roccia uno dentro l'altro. E ci si muove piano, se no trema.
			var in_queue: bool = queues and blocked[pulled_by] == 1
			if in_queue:
				vortex_step *= config.pull_queue_speed
				queued[i] = vortex_step
			if gap > 0.0 and not being_pushed and not (in_queue and _push[i].dot(to_target) < 0.0):
				p += to_target * (minf(vortex_step, gap) / dist)
				if obstacles != null and obstacles.blocks(p, _floats(i) and not downed) and not _is_airborne(i):
					# Contro un ostacolo ci scivola lungo finché serve ad avvicinarsi; poi è fermo.
					var from: Vector2 = _pos[i]
					var slid: Vector2 = obstacles.pushed_free(from, from + (p - from).limit_length(thrown_step), _floats(i) and not downed)
					if slid != p and dist - goal.distance_to(slid) < minf(vortex_step, gap) * config.pull_held_below:
						if not any_held:
							any_held = true
							held.resize(_count)
						held[i] = 1
						if blocks_now.is_empty():
							blocks_now.resize(pull_count + storm_count)
						blocks_now[pulled_by] = 1
						slid = from
					p = slid
				_pos[i] = p
		elif downed or pinned:
			pass
		elif being_pushed or status & STATUS_STUN != 0:
			pass  # chi è respinto o stordito non si muove da solo
		elif (status & STATUS_CONFUSED != 0 or m33a_move == M33A_GRAFTED or (luring and _mixed.lured[i] == 1)) and _confuse_victim[i] != -1:
			# Confuso (o innestato, passo M33a): va verso il nemico che ha
			# scelto di colpire (dove era al frame prima), fino a toccarlo.
			var to_victim: Vector2 = _confuse_target[i] - p
			var victim_dist: float = to_victim.length()
			var victim_gap: float = victim_dist - _radius[i] * 2.0
			if victim_gap > 0.0 and victim_dist > 0.0001:
				v = to_victim * (speed / victim_dist)
				p += v * minf(sim_delta, victim_gap / speed)
				_pos[i] = p
		elif m33a_move == M33A_GRAFTED:
			pass  # Passo M33a: innestato senza nemici vicini, aspetta
		elif status & STATUS_TERROR != 0:
			# Terrorizzato: scappa dal domatore e, se c'è, dal punto da cui fuggire.
			var away: Vector2 = p - target
			away = away / away.length() if away.length_squared() > 0.000001 else Vector2.from_angle(float(i))
			if flee_active:
				var from_flee: Vector2 = p - flee
				if from_flee.length_squared() > 0.000001:
					var both: Vector2 = away + from_flee.normalized()
					# Proprio in mezzo ai due: scappa di lato.
					away = both.normalized() if both.length_squared() > 0.0001 else away.orthogonal()
			v = away * (speed * terror_speed)
			p += v * sim_delta
			if obstacles != null and obstacles.blocks(p, _floats(i)) and not _is_airborne(i) and not obstacles.is_free(p, _floats(i)):
				# Contro un ostacolo si ferma: non ci scivola lungo.
				if not any_held:
					any_held = true
					held.resize(_count)
				held[i] = 1
				v = Vector2.ZERO
				p = _pos[i]
			_pos[i] = p
		elif in_fog:
			# Passo M33a: vaga senza meta dentro la nube.
			v = _fog_wander(i, p, speed)
			p += v * sim_delta
			_pos[i] = p
		elif gap > 0.0:
			# Chi è rallentato avanza più piano.
			v = to_target * (speed / dist) if around == Vector2.ZERO else around * speed
			p += v * minf(sim_delta, gap / speed)
			_pos[i] = p
			walked = true
		# Passo M33a: saldato, sta al suo posto nel blocco.
		if m33a_move == M33A_FUSED:
			v = _fused_place(i, sim_delta, obstacles, field)
			p = _pos[i]
		if holds and not being_pushed and not pulled:
			p = _locks.kept(i, p_start, p)
			_pos[i] = p
		# Passo M23: le barriere fermano chi ci va contro (vedi _barrier_resolve).
		var free_step: Vector2 = p
		var going: bool = v != Vector2.ZERO
		if bar_count > 0:
			for k: int in bar_count:
				var rel: Vector2 = p - _bar_center[k]
				if _bar_ring[k] == 1:
					if rel.length_squared() > _bar_bound_sq[k]:
						continue
				elif absf(rel.dot(_bar_normal[k])) > _bar_reach_across[k] or absf(rel.dot(_bar_dir[k])) > _bar_reach_along[k]:
					continue
				if _bar_near[i] == 0:
					_bar_near[i] = 1
				p = _barrier_resolve(i, k, p_start, p, walked, pinned)
			if _bar_near[i] != 0:
				_pos[i] = p
				if _bar_blocked[i] != -1:
					v = Vector2.ZERO
				if _locks != null and p != free_step and _status[i] & STATUS_CONFUSED != 0 and going and not being_pushed and not pulled:
					_locks.bumped(i)
		_vel[i] = v
		_push[i] = Vector2.ZERO
		# Chi deve fare il giro è indietro di tutta la strada che gli manca.
		_dist_sq[i] = p.distance_squared_to(goal) if around == Vector2.ZERO else _ways[i] * _ways[i]
		var cell: int = _grid.cell_of(p)
		_cell[i] = cell
		next[i] = head[cell]
		head[cell] = i
	if queues or not blocks_now.is_empty():
		_blocked_pulls = PackedInt32Array()
		_blocked_storms = PackedByteArray()
		if not blocks_now.is_empty():
			for k: int in pull_count:
				if blocks_now[k] == 1:
					_blocked_pulls.append(pulls[k][5])
			_blocked_storms = blocks_now.slice(pull_count)
	for k: int in pull_count:
		if pulled_now[k] > 0:
			enemies_pulled.emit(pulled_now[k], pulls[k][3], pulls[k][4])
	if m33a:
		_m33a_frame_end()
	if _locks != null:
		_locks.spread(sim_delta)

	# 2) Spinta tra nemici. Ogni coppia si guarda una volta sola: i compagni di
	# cella che vengono dopo nella lista, più quattro delle otto celle attorno.
	if not terrified_now.is_empty() or not _terrified.is_empty():
		_terrified = terrified_now
		terrified_changed.emit(terrified_now)
	# Dei due, si sposta quello più lontano dal domatore (sulla strada da fare, se
	# c'è un ostacolo in mezzo): chi sta dietro fa la fila, e la folla non schiaccia
	# chi sta davanti. Un élite appena piombato nella folla resta dov'è: si spostano
	# i nemici che ha addosso.
	var landed: PackedInt32Array = PackedInt32Array() if _elite_holds.is_empty() else _landed_elites(sim_delta)
	var any_landed: bool = not landed.is_empty()
	var besides: PackedInt32Array = PackedInt32Array([0, 1, cols - 1, cols, cols + 1])
	# Contro un muro la pressione torna indietro: chi non può arretrare fa cedere l'altro, e chi
	# cede a lui conta così nel fotogramma dopo. Una fila per fotogramma, e una in meno ogni volta:
	# lontano dai muri la folla resta quella di sempre.
	var any_cut: bool = obstacles != null and _any_cut
	_any_cut = false
	var cut: PackedByteArray = _cut
	var cut_now: PackedByteArray = PackedByteArray()
	if obstacles != null:
		cut_now.resize(_cut.size())  # anche i posti messi da parte in fondo (HordePrey)
	for i: int in _count:
		if _hp[i] <= 0.0 and _elite_id[i] >= 0:
			continue  # non è nella griglia
		var p: Vector2 = _pos[i]
		var r: float = _radius[i]
		var cell: int = _cell[i]
		var my_dist_sq: float = _dist_sq[i]
		var i_pinned: bool = _pin_left[i] > 0.0 or (m33a and _m33a_flags[i] & M33A_FIXED != 0) or (any_landed and landed.has(i)) or (any_held and held[i] == 1)
		var i_cut: int = cut[i]
		for beside: int in besides:
			var j: int = next[i] if beside == 0 else head[cell + beside]
			while j != -1:
				var d: Vector2 = p - _pos[j]
				var min_dist: float = r + _radius[j]
				var dist_sq: float = d.length_squared()
				if dist_sq < min_dist * min_dist:
					var shove: Vector2
					if dist_sq > 0.000001:
						var dist: float = sqrt(dist_sq)
						shove = d * ((min_dist - dist) / dist)
					else:
						# Esattamente sovrapposti: una direzione qualsiasi, ma stabile.
						shove = Vector2.from_angle(float(i)) * min_dist
					var i_moves: bool = my_dist_sq >= _dist_sq[j]
					# Se uno dei due è nella tagliola (o è un élite appena
					# arrivato), si sposta l'altro.
					if i_pinned != (_pin_left[j] > 0.0 or (m33a and _m33a_flags[j] & M33A_FIXED != 0) or (any_landed and landed.has(j)) or (any_held and held[j] == 1)):
						i_moves = not i_pinned
					elif any_cut and (i_cut == 0) != (cut[j] == 0):
						i_moves = i_cut == 0
						var yielding: int = i if i_moves else j
						var rows_left: int = maxi(i_cut, cut[j]) - 1
						if rows_left > cut_now[yielding]:
							cut_now[yielding] = rows_left
							_any_cut = true
					if i_moves:
						_push[i] += shove
					else:
						_push[j] -= shove
				j = next[j]

	# 3) Spinta applicata, contatto col domatore, disegno.
	var push_share: float = minf(config.separation_strength * sim_delta, 1.0)
	var limit: float = arena.size * 0.5
	var up_z: float = _quad_basis.y.z
	var up_x: float = _quad_basis.y.x  # diverso da 0 solo a camera girata
	var damage: float = 0.0
	var nearest_sq: float = INF
	var nearest: Vector2 = target
	var side_x: float = 1.0 / (_zone_half.x if _zone_half.x > 0.0 else _view_half_width)
	var side_z: float = 1.0 / (_zone_half.y if _zone_half.y > 0.0 else _view_half_depth)
	var top: int = 0
	var right: int = 0
	var bottom: int = 0
	var left: int = 0
	var on_screen: int = 0
	var view_right: Vector2 = _view_right
	var view_down: Vector2 = _view_down
	var facing_side: Vector2 = _facing_side
	var view_top: float = _view_top_z
	var view_bottom: float = _view_bottom_z
	var view_top_half: float = _view_top_half
	var view_widening: float = _view_widening
	var strongest: Vector2 = NO_ENEMY
	var strongest_hp: float = 0.0
	var density_cols: int = _density_cols
	var density_scale: float = 1.0 / config.density_cell_size if density_cols > 0 else 0.0
	var density_left: float = _density_left
	var density_last: int = _density_count.size() - 1
	if density_cols > 0:
		_density_count.fill(0)
		_density_sum.fill(Vector2.ZERO)
	var paint: bool = _aim_active or _aim_needs_repaint
	if _aim_active and _aim_picks != null:
		_aim_picks.toward = _aim_a + _aim_direction * _aim_length
		_aim_picked = _aim_picks.chosen(self, _aim_a)
	var defeated_lying: int = 0
	var aimed: int = 0
	var aimed_weak: int = 0
	var aimed_resist: int = 0
	var aimed_react: int = 0
	var aim_row: int = _aim_mark
	var aim_pulse: float = lerpf(AIM_PULSE_LOW, 1.0, 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.001 * TAU * AIM_PULSE_HZ))
	var weak_marks: PackedVector2Array = PackedVector2Array()
	var aim_hooked: PackedVector2Array = PackedVector2Array()
	var resist_marks: PackedVector2Array = PackedVector2Array()
	var aim_elites: PackedVector2Array = PackedVector2Array()
	var aim_elite_heights: PackedFloat32Array = PackedFloat32Array()
	var aim_elite_staggers: PackedInt32Array = PackedInt32Array()
	var aim_elite_maxes: PackedInt32Array = PackedInt32Array()
	var aim_elite_weak: PackedByteArray = PackedByteArray()
	_anim_time += sim_delta
	_material.set_shader_parameter(&"anim_time", _anim_time)
	_material.set_shader_parameter(&"tamer_position", target)
	if _shadow_material != null:
		_shadow_material.set_shader_parameter(&"anim_time", _anim_time)
		_shadow_material.set_shader_parameter(&"tamer_position", target)
	if _silhouette_material != null:
		_silhouette_material.set_shader_parameter(&"anim_time", _anim_time)
		_silhouette_material.set_shader_parameter(&"tamer_position", target)
	var flash_scale: float = 1.0 / _flash_seconds if _flash_seconds > 0.0 else 0.0
	var pop_scale: float = 1.0 / _pop_seconds if _pop_seconds > 0.0 else 0.0
	var blend_step: float = sim_delta / anim_config.move_blend_seconds if anim_config != null else 0.0
	for i: int in _count:
		var r: float = _radius[i]
		var downed: bool = _state[i] == STATE_DOWNED
		var p: Vector2 = _pos[i]
		var shoved := Vector2.ZERO  # quanto lo sposta la folla
		if not downed and _pin_left[i] <= 0.0 and not (any_held and held[i] == 1) and not (m33a and _m33a_flags[i] & M33A_FIXED != 0):
			shoved = _push[i] * push_share if not queues or queued[i] == 0.0 else (_push[i] * push_share).limit_length(queued[i])
			p += shoved
			# Passo M23: la folla non spinge nessuno dentro una barriera.
			if bar_count > 0 and _bar_near[i] == 1 and _push[i] != Vector2.ZERO:
				p = _barrier_after_push(i, p)
			if holds:
				p = _locks.kept(i, _pos[i], p)
		var from_tamer: Vector2 = p - target
		var dist_sq: float = from_tamer.length_squared()
		# Un élite sconfitto non è più un nemico: non blocca il domatore, non lo
		# colpisce e non conta fra quelli vicini, a schermo o il più forte.
		if _hp[i] > 0.0 or _elite_id[i] < 0:
			# Il domatore è un ostacolo: nessuno gli entra dentro.
			var contact: float = r + tamer_radius
			if dist_sq < contact * contact:
				if dist_sq > 0.000001:
					p = target + from_tamer * (contact / sqrt(dist_sq))
				else:
					p = target + Vector2.from_angle(float(i)) * contact
				dist_sq = contact * contact
			var reach: float = contact + CONTACT_TOLERANCE
			var confused: bool = _status[i] & STATUS_CONFUSED != 0
			# Passo M33a: innestato, cerca solo nemici (mai il domatore); albero,
			# sospeso, innestato o nella nube di Vapore non colpisce il domatore.
			var grafted: bool = m33a and _graft_left[i] > 0.0
			var holds_fire: bool = m33a and _m33a_flags[i] & M33A_NO_ATTACK != 0 or wily and _wiles.ways[i] != HordeWiles.Way.NONE
			if confused or grafted:
				_pick_confused_victim(i, p, INF if grafted else dist_sq)
			if grafted and _confuse_victim[i] != -1:
				_grafted_strike(i, p, downed, sim_delta)
			elif confused and _confuse_victim[i] != -1 and not grafted:
				# Confuso: colpisce il nemico che ha vicino invece del domatore.
				_confused_strike(i, p, downed, sim_delta)
			elif luring and not confused and not grafted and not holds_fire and _mixed.pick_bait(i, p):
				# Scapegoat: lo prende per il domatore.
				_confused_strike(i, p, downed, sim_delta)
			elif holds_fire:
				_attack_timer[i] = _attack_windup[i]
			elif dist_sq <= reach * reach and not downed and _status[i] & (STATUS_STUN | STATUS_TERROR) == 0:
				# Arrivato: aspetta un attimo, poi dà un colpo ogni tot secondi.
				# Chi è terrorizzato non attacca; chi è corrotto colpisce più
				# forte, chi è indebolito più piano.
				var wait: float = _attack_timer[i] - sim_delta
				if wait <= 0.0:
					if not heeds or not _heads.takes(i):
						damage += _attack_damage[i] * _dealt_multiplier(i)
						_struck_tamer_at[i] = _anim_time
					if heeds:
						_heads.attacked(i)
					wait = _attack_interval[i]
					_pop_left[i] = _pop_seconds
					if confused and _locks != null and _locks.tamer_guarded:
						_locks.bumped(i)
				_attack_timer[i] = wait
			elif bar_count > 0 and _bar_blocked[i] != -1 and not downed and _status[i] & (STATUS_STUN | STATUS_TERROR) == 0:
				# Passo M23: fermo davanti a una barriera, la colpisce come
				# colpirebbe il domatore (Hedgehog lo ferisce a ogni colpo).
				var hit_wait: float = _attack_timer[i] - sim_delta
				if hit_wait <= 0.0:
					var struck_barrier: int = _bar_blocked[i]
					_bar_hits[struck_barrier] += _attack_damage[i] * _dealt_multiplier(i)
					if heeds:
						_heads.attacked(i)
					hit_wait = _attack_interval[i]
					_pop_left[i] = _pop_seconds
					if _bar_thorns[struck_barrier] != null:
						_bar_thorn_queue.append(i)
						_bar_thorn_queue.append(struck_barrier)
				_attack_timer[i] = hit_wait
			else:
				_attack_timer[i] = _attack_windup[i]
			if border == null:
				p.x = clampf(p.x, r - limit, limit - r)
				p.y = clampf(p.y, r - limit, limit - r)
			if obstacles != null:
				# Chi finirebbe in una cella segnata rifà il passo con la domanda esatta, che
				# è cara: si ferma contro bordo e ostacoli e ci scivola lungo. Lo rifà anche chi
				# la folla ha lanciato così lontano che può averne scavalcato uno.
				var step_sq: float = _step_from[i].distance_squared_to(p)
				var clear: bool = p.x >= marks_left and p.x <= marks_right and p.y >= marks_top and p.y <= marks_bottom \
						and marks[int((p.y - marks_top) / marks_cell + 0.5) * marks_cols + int((p.x - marks_left) / marks_cell + 0.5)] == 0
				# Chi è a terra non fluttua: sta dove si cammina. Chi non si è mosso da dove la mappa
				# l'ha già messo, per lo stesso genere, è ancora a posto.
				if (not clear or step_sq > sure_step_sq) \
						and not (step_sq == 0.0 and _judged_at[i] == p and _judged_as[i] == (JUDGED_FLOATS if _floats(i) and not downed else JUDGED_WALKS)) \
						and (step_sq > sure_step_sq or obstacles.blocks(p, _floats(i) and not downed)) \
						and not _is_airborne(i):
					var floats: bool = _floats(i) and not downed
					# Un passo corto è un pezzo solo: basta il punto libero più vicino, quello esatto
					# per chi è respinto (si guarda quanta strada ha perso), quello svelto per gli altri.
					# Chi è respinto più in là si ferma prima, alla lunghezza che si giudica con una
					# domanda sola. Chi è lanciato dalla folla fin qui (accanto a un ostacolo, o così
					# lontano che può averne scavalcato uno) si sposta al più di un nemico intero per
					# volta: un mucchio in un angolo si lancerebbe da solo sempre più lontano, e ognuno
					# costa. In campo aperto un lancio più corto di sure_step passa intero.
					var from: Vector2 = _step_from[i]
					var kept: Vector2
					# Dove andrebbe, dopo il tetto: il solo tetto non è un ostacolo.
					var landing: Vector2 = from + (p - from).limit_length(short_step if _knock[i] != Vector2.ZERO else thrown_step)
					if downed and _floats(i) and not obstacles.is_free(from, false):
						# Appena caduto sull'acqua: va a riva, e il contraccolpo finisce lì.
						_knock[i] = Vector2.ZERO
						_pos[i] = from
						_bring_down(i, 0.0)
						kept = _pos[i]
					elif _knock[i] != Vector2.ZERO:
						kept = obstacles.nearest_free(landing, floats)
					else:
						kept = obstacles.pushed_free(from, landing, floats)
						if kept != landing and shoved != Vector2.ZERO and _is_push_cut(shoved, p - from, landing - from, landing - kept):
							cut_now[i] = config.crowd_cut_rows
							_any_cut = true
					# Un contraccolpo accorciato finisce lì: non resta a spingere.
					if _knock[i] != Vector2.ZERO and (landing - kept).dot(_knock[i].normalized()) > MapShape.ON_LINE:
						_knock[i] = Vector2.ZERO
					p = kept
					_judged_at[i] = kept
					_judged_as[i] = JUDGED_FLOATS if floats else JUDGED_WALKS
			elif border != null and border.is_outside(p):
				# Oltre la linea: il passo si rifà scivolandoci lungo, con la domanda esatta.
				# È cara, quindi solo per chi finirebbe in una cella segnata; sulla griglia
				# (slid) chi è solo si pianta nei suoi angoli.
				p = border.walked(_step_from[i], p)
			_pos[i] = p
			if dist_sq < nearest_sq:
				nearest_sq = dist_sq
				nearest = p
			# È dentro il terreno inquadrato?
			var seen_x: float = from_tamer.dot(view_right)
			var seen_y: float = from_tamer.dot(view_down)
			if seen_y >= view_top and seen_y <= view_bottom \
					and absf(seen_x) <= view_top_half + (seen_y - view_top) * view_widening:
				on_screen += 1
				if _hp[i] > strongest_hp:
					strongest_hp = _hp[i]
					strongest = p
				if density_cols > 0:
					var box: int = clampi(int((seen_y - view_top) * density_scale) * density_cols \
							+ clampi(int((seen_x - density_left) * density_scale), 0, density_cols - 1), 0, density_last)
					_density_count[box] += 1
					_density_sum[box] += p
			# Verso quale lato delle zone dei mostri sta, visto dal domatore (le
			# zone non girano con la camera).
			if absf(from_tamer.x) * side_x > absf(from_tamer.y) * side_z:
				if from_tamer.x > 0.0:
					right += 1
				else:
					left += 1
			elif from_tamer.y > 0.0:
				bottom += 1
			else:
				top += 1
		else:
			defeated_lying += 1
		var b: int = i * STRIDE
		var grown: float = _grown(i) if _mutated[i] > 0 else 1.0  # Passo M34
		_buffer[b + 3] = p.x + up_x * _kind_draw_half[_type[i]] * grown
		if _kind_is_sprite[_type[i]] == 0:
			# I dischi non hanno le pose degli sprite: rinculano quando sono
			# colpiti e scattano quando colpiscono, spostando tutto il disco.
			var drawn: Vector2 = p
			var pop_left: float = maxf(_pop_left[i] - sim_delta, 0.0)
			_pop_left[i] = pop_left
			if (_flash_left[i] > 0.0 or pop_left > 0.0) and dist_sq > 0.000001:
				var done: float = 1.0 - pop_left * pop_scale
				var strike: float = 0.0
				if pop_left > 0.0:
					strike = sin(done / STRIKE_PEAK * PI * 0.5) if done < STRIKE_PEAK else cos((done - STRIKE_PEAK) / (1.0 - STRIKE_PEAK) * PI * 0.5)
				var away: float = _flash_left[i] * flash_scale * _recoil_distance - strike * _lunge_distance
				drawn = p + from_tamer * (away * _kind_draw_half[_type[i]] * 2.0 / sqrt(dist_sq))
			var squashed: float = _kind_draw_half[_type[i]] * (DOWNED_SQUASH if downed else 1.0)
			_buffer[b + 3] = drawn.x + up_x * squashed
			_buffer[b + 11] = drawn.y + up_z * squashed
		elif downed and _return[i] >= Return.CHANGING:
			_hide_drawing(i)
		elif downed:
			# Cade ruotando con un saltello, rimbalza appena e resta sul fianco.
			var fall: float = _down_age[i] / _fall_seconds if _fall_seconds > 0.0 else 2.0
			if fall < 1.0:
				_write_lying(i, p, fall * fall, sin(PI * fall) * _fall_hop)
			elif fall < 1.5:
				_write_lying(i, p, 1.0, sin(PI * (fall - 1.0) * 2.0) * _fall_hop * 0.3)
			else:
				_write_lying(i, p, 1.0, 0.0)
			if _slide_left[i] > 0.0:
				_draw_slide(i, sim_delta)
		elif _rise_left[i] > 0.0:
			# Si rialza di scatto, con un saltello.
			var rise: float = maxf(_rise_left[i] - sim_delta, 0.0)
			_rise_left[i] = rise
			if rise > 0.0:
				var left_share: float = rise / _rise_seconds
				_write_lying(i, p, left_share * left_share, sin(PI * left_share) * _fall_hop * 0.6)
			else:
				_write_look(i)
				_buffer[b + 11] = p.y + up_z * _kind_draw_half[_type[i]] * grown
		elif _elite_id[i] >= 0:
			# Un élite in volo (balzo) sale lungo il cartoncino, come i mostri.
			var high: float = _kind_draw_half[_type[i]] * grown + _elite_lift(i)
			_buffer[b + 7] = _quad_basis.y.y * high
			_buffer[b + 11] = p.y + up_z * high
			if _slide_left[i] > 0.0:
				_draw_slide(i, sim_delta)
		else:
			_buffer[b + 11] = p.y + up_z * _kind_draw_half[_type[i]] * grown
		# Passo M33a: sollevato dalla Corrente ascensionale (l'ombra lo segue).
		if m33a and not downed and _lift_left[i] > 0.0:
			_draw_lift(i, b, p)
		if paint:
			# Dentro l'area mirata? Conta chi la tocca, non solo chi ha il centro dentro.
			var inside: bool = false
			if _aim_active and _hp[i] > 0.0:
				var rel: Vector2 = p - _aim_a
				match _aim_shape if _aim_picks == null else TechniqueData.Shape.NO_AIM:
					TechniqueData.Shape.NO_AIM:
						inside = _aim_picked.has(i)
					TechniqueData.Shape.LINE:
						var along: float = rel.dot(_aim_direction)
						inside = along >= -r and along <= _aim_length + r \
								and absf(rel.cross(_aim_direction)) <= _aim_size * 0.5 + r
					TechniqueData.Shape.CONE:
						var distance: float = rel.length()
						if distance <= _aim_length + r:
							inside = distance <= r or absf(_aim_direction.angle_to(rel)) <= _aim_half_angle + atan2(r, distance)
					_:
						var reach_aim: float = _aim_size + r
						inside = rel.length_squared() <= reach_aim * reach_aim
				if not inside and not _aim_eye.is_empty():
					inside = _in_aimed_eye(i)
			var kind: int = _type[i]
			var color: Color = _type_colors[kind]
			var ring: Color = _ring_colors[kind]
			if downed:
				color = color * DOWNED_DIM
				ring = ring * DOWNED_DIM
			if inside:
				aimed += 1
				if _status[i] & STATUS_HOOKED != 0:
					aim_hooked.append(p)
				# Porta un segno che reagisce con questa tecnica?
				if aim_row != 0 and (_mark[i] != 0 and _reaction_of[_mark[i] * ELEMENT_SLOTS + aim_row] != -1 or _any_second and _second_mark[i] != 0 and _reaction_of[_second_mark[i] * ELEMENT_SLOTS + aim_row] != -1):
					aimed_react += 1
				var highlight: float = AIM_HIGHLIGHT
				var weak_up: bool = (_kind_weak_bits[kind] & _aim_weak_bit != 0 or _scent.breach[i] != 0 and _aim_weak_bit != 0 and _aim_owner != _scent.breach[i] - 1) and not downed
				if _elite_id[i] >= 0:
					# Un élite non va a terra con un colpo: si mostra lo Squilibrio.
					aim_elites.append(p)
					aim_elite_heights.append(_kind_draw_half[kind] * 2.0)
					aim_elite_staggers.append(_stagger[i])
					aim_elite_maxes.append(_kind_stagger_hits[kind])
					aim_elite_weak.append(1 if weak_up else 0)
				if weak_up:
					highlight = AIM_HIGHLIGHT_WEAK
					# Debole e ancora in piedi: questa tecnica lo manderebbe a terra
					# (l'élite no: per lui conta la barra dello Squilibrio).
					if _elite_id[i] < 0:
						aimed_weak += 1
						weak_marks.append(p)
				elif _kind_resist_bits[kind] & _aim_weak_bit & ~_notes.stripped[i] != 0 and not _aim_full_damage:
					# Resiste a questa tecnica: quasi non si accende.
					aimed_resist += 1
					highlight = AIM_HIGHLIGHT_RESIST
					resist_marks.append(p)
				highlight *= aim_pulse
				color = color.lerp(Color.WHITE, highlight)
				ring = ring.lerp(Color.WHITE, highlight)
			_buffer[b + 12] = color.r
			_buffer[b + 13] = color.g
			_buffer[b + 14] = color.b
			_buffer[b + 16] = ring.r
			_buffer[b + 17] = ring.g
			_buffer[b + 18] = ring.b
		var sprite_kind: int = _type[i]
		# Lampo bianco di chi è appena stato colpito: sfuma, poi torna il suo colore.
		var flash: float = _flash_left[i]
		if flash > 0.0:
			flash -= sim_delta
			if flash <= 0.0:
				flash = 0.0
				if not paint:
					_write_look(i)
			else:
				var white: float = flash * flash_scale
				var flash_color: Color = _type_colors[sprite_kind].lerp(Color.WHITE, white)
				var flash_ring: Color = _ring_colors[sprite_kind].lerp(Color.WHITE, white)
				_buffer[b + 12] = flash_color.r
				_buffer[b + 13] = flash_color.g
				_buffer[b + 14] = flash_color.b
				_buffer[b + 16] = flash_ring.r
				_buffer[b + 17] = flash_ring.g
				_buffer[b + 18] = flash_ring.b
			_flash_left[i] = flash
		# Chi ha uno sprite non usa la fascia: al suo posto lo shader legge se specchiarlo.
		if _kind_is_sprite[sprite_kind] == 1:
			var vx: float = _vel[i].dot(facing_side)
			if absf(vx) > FACING_MIN_SPEED:
				_facing_right[i] = 1 if vx > 0.0 else 0
			# Si specchia quando la direzione è diversa da quella del disegno.
			_buffer[b + 16] = float(_facing_right[i] != _kind_faces_right[sprite_kind])
			# La mira ha appena riscritto questo numero: ci tornano gli elementi.
			_buffer[b + 17] = _kind_element_code[sprite_kind] + _omens.look(i) + (SEED_LOOK if _sowing.has(i) else 0.0) + (STONE_LOOK if _stone[i] == 1 and _status[i] & STATUS_STUN != 0 else 0.0)
			# Lampo e cammino, per l'animazione fatta dallo shader.
			var blend: float = move_toward(_move_blend[i], 1.0 if _vel[i] != Vector2.ZERO else 0.0, blend_step)
			_move_blend[i] = blend
			var pop: float = maxf(_pop_left[i] - sim_delta, 0.0)
			_pop_left[i] = pop
			_buffer[b + 18] = floorf(flash * flash_scale * FLASH_STEPS) \
					+ floorf(pop * pop_scale * FLASH_STEPS) * POP_SHIFT + blend * MOVE_BLEND_MAX
		if _purifying[i] == 1 and _return[i] == Return.NONE:
			_write_purify(i, b)
	if obstacles != null:
		_cut = cut_now
	# Passo M23: le spine di Hedgehog e i colpi presi dalle barriere.
	if bar_count > 0:
		_flush_barrier_hits()
	if _locks != null:
		_locks.tell()
	_omens.tell()
	if paint:
		aim_marks_changed.emit(weak_marks, resist_marks)
		if not aim_hooked.is_empty() or not _aim_hooked.is_empty():
			_aim_hooked = aim_hooked
			aim_hooked_changed.emit(aim_hooked)
		aim_elites_changed.emit(aim_elites, aim_elite_heights, aim_elite_staggers, aim_elite_maxes, aim_elite_weak)
	_aim_needs_repaint = false
	if aimed != _aim_count or aimed_weak != _aim_weak_count or aimed_resist != _aim_resist_count or aimed_react != _aim_reaction_count:
		_aim_count = aimed
		_aim_weak_count = aimed_weak
		_aim_resist_count = aimed_resist
		_aim_reaction_count = aimed_react
		aim_preview_count_changed.emit(aimed, aimed_weak, aimed_resist, aimed_react)
	var carried: int = 0 if _prey.is_empty() else _prey.draw()
	_boned.tell(sim_delta)
	_multimesh.visible_instance_count = _count + carried
	if _count + carried > 0:
		_multimesh.buffer = _buffer
	if damage > 0.0:
		tamer_hit.emit(damage)
	# Le scariche dei carichi colpiti dai nemici confusi.
	_flush_discharges()
	if not _burn_end_positions.is_empty():
		# Si svuotano prima di mandarle: chi ascolta può colpire subito altri
		# nemici che bruciano, e quelle bruciature finite vanno
		# nel frame dopo invece di perdersi.
		var positions: PackedVector2Array = _burn_end_positions
		var max_hps: PackedFloat32Array = _burn_end_max_hp
		var died: PackedByteArray = _burn_end_died
		var sources: PackedInt32Array = _burn_end_sources
		var elites: PackedByteArray = _burn_end_elites
		_burn_end_positions = PackedVector2Array()
		_burn_end_max_hp = PackedFloat32Array()
		_burn_end_died = PackedByteArray()
		_burn_end_sources = PackedInt32Array()
		_burn_end_elites = PackedByteArray()
		burns_ended.emit(positions, max_hps, died, sources, elites)
	if not _fell_positions.is_empty():
		enemies_fell.emit(_fell_positions, _fell_heights, _knockdown_seconds)
		_fell_positions.clear()
		_fell_heights.clear()
	if not _died_positions.is_empty():
		enemies_died.emit(_died_positions, _died_heights, _died_colors)
		_died_positions.clear()
		_died_heights.clear()
		_died_colors.clear()
	if _best_is_new:
		_best_is_new = false
		best_hit_changed.emit(_best_hit, _best_source)
	if not _hit_positions.is_empty():
		enemies_hit.emit(_hit_positions, _hit_amounts, _hit_colors, _hit_weak)
		_hit_positions.clear()
		_hit_amounts.clear()
		_hit_colors.clear()
		_hit_weak.clear()
	_side_counts[0] = top
	_side_counts[1] = right
	_side_counts[2] = bottom
	_side_counts[3] = left
	# Il gruppo più fitto: il riquadro con più nemici, e il loro punto medio.
	var densest: Vector2 = NO_ENEMY
	var densest_count: int = 0
	for box: int in _density_count.size():
		if _density_count[box] > densest_count:
			densest_count = _density_count[box]
			densest = _density_sum[box] / densest_count
	threat_updated.emit(_count - defeated_lying > 0, nearest, _side_counts, strongest, densest)
	if not _hunters.is_empty():
		_report_hunt_targets()
	if _elites_alive > 0 or _elites_shown or _defeated_shown:
		_report_elites()
	if not _defeat_ids.is_empty():
		# Si svuotano prima di mandarli: chi ascolta può già colpire altri nemici.
		var ids: PackedInt32Array = _defeat_ids
		var positions: PackedVector2Array = _defeat_positions
		var kinds: Array[EnemyData] = _defeat_kinds
		var sources: PackedInt32Array = _defeat_sources
		var seconds: PackedFloat32Array = _defeat_seconds
		_defeat_ids = PackedInt32Array()
		_defeat_positions = PackedVector2Array()
		_defeat_kinds = []
		_defeat_sources = PackedInt32Array()
		_defeat_seconds = PackedFloat32Array()
		for k: int in ids.size():
			elite_defeated.emit(ids[k], positions[k], kinds[k], sources[k], seconds[k])
	if not _return_news.is_empty():
		var news: Array[Array] = _return_news
		_return_news = []
		for told: Array in news:
			(told[0] as Signal).emit.callv(told.slice(1))
	if not _purified_ids.is_empty():
		var clean_ids: PackedInt32Array = _purified_ids
		var clean_positions: PackedVector2Array = _purified_positions
		var clean_heights: PackedFloat32Array = _purified_heights
		_purified_ids = PackedInt32Array()
		_purified_positions = PackedVector2Array()
		_purified_heights = PackedFloat32Array()
		for k: int in clean_ids.size():
			elite_purified.emit(clean_ids[k], clean_positions[k], clean_heights[k])
	if not _removed_ids.is_empty():
		var gone_ids: PackedInt32Array = _removed_ids
		var gone_positions: PackedVector2Array = _removed_positions
		_removed_ids = PackedInt32Array()
		_removed_positions = PackedVector2Array()
		for k: int in gone_ids.size():
			elite_removed.emit(gone_ids[k], gone_positions[k])
	if on_screen != _on_screen:
		_on_screen = on_screen
		on_screen_count_changed.emit(on_screen)


# Confuso: sceglie chi colpire fra il domatore (a distanza tamer_dist_sq) e
# il nemico vivo più vicino entro confused_search_radius, guardando la
# griglia un anello di celle alla volta (si ferma al primo anello dove trova
# qualcuno). Lo scrive in _confuse_victim (-1 = il domatore) e _confuse_target.
func _pick_confused_victim(i: int, p: Vector2, tamer_dist_sq: float) -> void:
	var head: PackedInt32Array = _grid.head
	var next: PackedInt32Array = _grid.next
	var cols: int = _grid.cols
	var middle: int = _cell[i]
	var middle_col: int = middle % cols
	var middle_row: int = middle / cols
	var span: int = ceili(_confuse_radius / config.grid_cell_size)
	var best: int = -1
	var best_sq: float = minf(_confuse_radius * _confuse_radius, tamer_dist_sq)
	for ring: int in range(0, span + 1):
		for row: int in range(maxi(middle_row - ring, 0), mini(middle_row + ring, _grid.rows - 1) + 1):
			var edge_row: bool = row == middle_row - ring or row == middle_row + ring
			var step: int = 1 if edge_row or ring == 0 else ring * 2
			var col: int = maxi(middle_col - ring, 0)
			while col <= mini(middle_col + ring, cols - 1):
				var j: int = head[row * cols + col]
				while j != -1:
					if j != i and j < _count and _hp[j] > 0.0:
						var dist_sq: float = _pos[j].distance_squared_to(p)
						if dist_sq < best_sq:
							best_sq = dist_sq
							best = j
					j = next[j]
				col += step
		if best != -1:
			break
	_confuse_victim[i] = best
	_confuse_target[i] = _pos[best] if best != -1 else NO_ENEMY


# Il nemico confuso i colpisce il nemico che ha scelto, se lo tocca: come col
# domatore, aspetta un attimo, poi un colpo ogni tot secondi, del suo danno.
# Senza elemento: niente debolezze, segni, reazioni o knockdown. Chi muore è
# di chi l'ha confuso (KILL_STATE).
func _confused_strike(i: int, p: Vector2, downed: bool, sim_delta: float) -> void:
	var j: int = _confuse_victim[i]
	var reach: float = _radius[i] + _radius[j] + _confuse_reach
	if downed or _status[i] & (STATUS_STUN | STATUS_TERROR) != 0 or p.distance_squared_to(_pos[j]) > reach * reach:
		_attack_timer[i] = _attack_windup[i]
		return
	var wait: float = _attack_timer[i] - sim_delta
	if wait <= 0.0:
		wait = _attack_interval[i]
		if _heads.on:
			_heads.attacked(i)
		_pop_left[i] = _pop_seconds
		var keep_source: int = _hit_source
		var keep_technique: TechniqueData = _hit_technique
		_hit_source = _confuse_source[i]
		_hit_technique = null
		_hit_cause = KILL_STATE
		_apply_damage(j, _attack_damage[i], 0, false, 1.0, false)
		_hit_source = keep_source
		_hit_technique = keep_technique
		_hit_cause = KILL_HIT
	_attack_timer[i] = wait


# Stuzzica: lo stato di chi è caduto va al nemico più vicino a lui, che cadendo
# lo passerà a sua volta.
func _pass_states() -> void:
	var passes: Array = _passes
	_passes = []
	for passed: Array in passes:
		var attack: AttackInfo = passed[1]
		var best: int = -1
		var best_distance: float = attack.pass_radius
		for i: int in _count:
			if _hp[i] <= 0.0 or _is_defeated_elite(i):
				continue
			var distance: float = _pos[i].distance_to(passed[0])
			if distance <= best_distance:
				best_distance = distance
				best = i
		if best >= 0:
			_set_hitter(attack.source, attack.technique)
			_apply_attack_states(best, attack)
			state_passed.emit(passed[0], _pos[best], attack.attack_type.color)


# Vero se di una spinta della folla la mappa ha lasciato passare meno di crowd_cut_below. `step` è
# tutto il passo (con la strada fatta da solo), `landing` lo stesso dopo il tetto, `lost` quello che
# la mappa ne ha tolto: alla spinta si conta solo la sua parte verso il muro, il resto è del passo.
func _is_push_cut(push: Vector2, step: Vector2, landing: Vector2, lost: Vector2) -> bool:
	var given: Vector2 = push * (landing.length() / step.length())
	var depth: float = lost.length()
	var into: float = given.dot(lost) / depth
	return into > 0.0 and minf(depth, into) * into > (1.0 - config.crowd_cut_below) * given.length_squared()


# Toglie i nemici a 0 HP: l'ultimo della lista prende il posto di chi esce,
# così i vivi restano tutti in fila all'inizio degli array.
func _remove_dead() -> void:
	var i: int = 0
	while i < _count:
		if _hp[i] > 0.0 or _defeat_left[i] > 0.0:
			i += 1
			continue
		if _elite_id[i] >= 0:
			_elites_alive -= 1
		_fruits.gone(i)
		_count -= 1
		if i == _count:
			break
		_copy_enemy(i, _count)
	_dead_pending = 0
	enemy_count_changed.emit(_count - _lying_elites)
	# Un élite sconfitto che sparisce esce dagli array, ma il conto è già fatto.
	if _defeated_total != _defeated_announced:
		_defeated_announced = _defeated_total
		enemies_defeated.emit(_defeated_total)
	if not _kill_sources.is_empty():
		var sources: PackedInt32Array = _kill_sources
		var techniques: Array[TechniqueData] = _kill_techniques
		var kinds: Array[EnemyData] = _kill_kinds
		var corrupted: PackedByteArray = _kill_corrupted
		var causes: PackedByteArray = _kill_causes
		var positions: PackedVector2Array = _kill_positions
		# Elenchi nuovi: chi riceve il segnale può tenersi quelli vecchi.
		_kill_sources = PackedInt32Array()
		_kill_techniques = []
		_kill_kinds = []
		_kill_corrupted = PackedByteArray()
		_kill_causes = PackedByteArray()
		_kill_positions = PackedVector2Array()
		enemies_defeated_by.emit(sources, techniques, kinds, corrupted, causes, positions)


# Il nemico nel posto last passa nel posto i, con tutto quello che lo riguarda. Una cosa nuova che
# l'orda ricorda per nemico va aggiunta qui.
func _copy_enemy(i: int, last: int) -> void:
	_pos[i] = _pos[last]
	_vel[i] = _vel[last]
	_hp[i] = _hp[last]
	_type[i] = _type[last]
	_state[i] = _state[last]
	_down_left[i] = _down_left[last]
	_knock[i] = _knock[last]
	_status[i] = _status[last]
	_facing_right[i] = _facing_right[last]
	_flash_left[i] = _flash_left[last]
	_move_blend[i] = _move_blend[last]
	_down_age[i] = _down_age[last]
	_rise_left[i] = _rise_left[last]
	_fall_right[i] = _fall_right[last]
	_slow_left[i] = _slow_left[last]
	_slow_factor[i] = _slow_factor[last]
	_slow_source[i] = _slow_source[last]
	_copy_haste(i, last)  # Passo M28
	_m33a_copy(i, last)  # Passo M33a
	_m34_copy(i, last)  # Passo M34
	_copy_m33b(i, last)  # Passo M33b
	_stun_left[i] = _stun_left[last]
	_stone[i] = _stone[last]
	_mark[i] = _mark[last]
	_mark_left[i] = _mark_left[last]
	_mark_twin[i] = _mark_twin[last]
	_uid[i] = _uid[last]
	_second_mark[i] = _second_mark[last]
	_second_left[i] = _second_left[last]
	_second_shown[i] = _second_shown[last]
	_pecks[i] = _pecks[last]
	_peck_time[i] = _peck_time[last]
	_trawled[i] = _trawled[last]
	_armor_left[i] = _armor_left[last]
	_armor_bonus[i] = _armor_bonus[last]
	_burn_left[i] = _burn_left[last]
	_burn_dps[i] = _burn_dps[last]
	_burn_steps[i] = _burn_steps[last]
	_terror_left[i] = _terror_left[last]
	_burn_source[i] = _burn_source[last]
	_burn_technique[i] = _burn_technique[last]
	_unbalance_left[i] = _unbalance_left[last]
	_weaken_left[i] = _weaken_left[last]
	_weaken_factor[i] = _weaken_factor[last]
	_thorn_source[i] = _thorn_source[last]
	_thorn_time[i] = _thorn_time[last]
	_confuse_left[i] = _confuse_left[last]
	_confuse_source[i] = _confuse_source[last]
	_confuse_victim[i] = _confuse_victim[last]
	_confuse_target[i] = _confuse_target[last]
	_charge_left[i] = _charge_left[last]
	_charge_power[i] = _charge_power[last]
	_charge_count[i] = _charge_count[last]
	_corrupt_power[i] = _corrupt_power[last]
	_mark_power[i] = _mark_power[last]
	_react_power[i] = _react_power[last]
	_mark_uses[i] = _mark_uses[last]
	_mark_worth[i] = _mark_worth[last]
	_spent_worth[i] = _spent_worth[last]
	_mark_once[i] = _mark_once[last]
	_state_once[i] = _state_once[last]
	if _locks != null:
		_locks.copied(i, last)
	_mixed.copied(i, last)
	_fruits.copied(i, last)
	_omens.copied(i, last)
	_notes.copied(i, last)
	_scent.copied(i, last)
	_wiles.copied(i, last)
	_quills.copied(i, last)
	_chase.copied(i, last)
	_frogs.copied(i, last)
	_cocoons.copied(i, last)
	_bubbles.copied(i, last)
	_scrapes.copied(i, last)
	_holes.copied(i, last)
	_ties.copied(i, last)
	_bell.copied(i, last)
	_sowing.copied(i, last)
	_wind_left[i] = _wind_left[last]
	_wind_way[i] = _wind_way[last]
	_wind_slow[i] = _wind_slow[last]
	_walk_from[i] = _walk_from[last]
	_walk_time[i] = _walk_time[last]
	_wound_dps[i] = _wound_dps[last]
	_wound_bit[i] = _wound_bit[last]
	_wound_time[i] = _wound_time[last]
	_walked[i] = _walked[last]
	_unbalance_falls[i] = _unbalance_falls[last]
	_fall_held[i] = _fall_held[last]
	_lodged[i] = _lodged[last]
	_lodge_left[i] = _lodge_left[last]
	_lodge_hit[i] = _lodge_hit[last]
	_lodge_hit[last] = null
	_charge_source[i] = _charge_source[last]
	_charge_technique[i] = _charge_technique[last]
	_pass_attack[i] = _pass_attack[last]
	_corrupt_left[i] = _corrupt_left[last]
	_pin_left[i] = _pin_left[last]
	_hook_left[i] = _hook_left[last]
	_prey_hits[i] = _prey_hits[last]
	_stagger[i] = _stagger[last]
	_elite_id[i] = _elite_id[last]
	_defeat_left[i] = _defeat_left[last]
	_purifying[i] = _purifying[last]
	_return[i] = _return[last]
	_return_left[i] = _return_left[last]
	_pulled_serial[i] = _pulled_serial[last]
	_speed[i] = _speed[last]
	_radius[i] = _radius[last]
	_attack_damage[i] = _attack_damage[last]
	_attack_interval[i] = _attack_interval[last]
	_attack_windup[i] = _attack_windup[last]
	_attack_timer[i] = _attack_timer[last]
	_pop_left[i] = _pop_left[last]
	_struck_tamer_at[i] = _struck_tamer_at[last]
	# K4b: la spinta tagliata da un muro e il giudizio ricordato seguono il nemico.
	_push[i] = _push[last]
	_cut[i] = _cut[last]
	_judged_at[i] = _judged_at[last]
	_judged_as[i] = _judged_as[last]
	var from: int = last * STRIDE
	var to: int = i * STRIDE
	for k: int in STRIDE:
		_buffer[to + k] = _buffer[from + k]


# Dove nasce un nemico largo radius: appena fuori dallo schermo. Su una mappa che dice dove sono
# rocce e acqua un punto non va bene se lì non si può stare, se si vede, o se il giro per arrivare
# dal domatore (dov'era quando si è cominciato a cercare la strada, non dov'è adesso) è troppo
# lungo: allora se ne tira un altro, e se non ne esce uno buono si tiene il migliore visto. Senza
# una mappa così il punto è uno, e i numeri a caso sono quelli di sempre.
func _birth_point(radius: float, floats: bool) -> Vector2:
	if map_shape == null or not map_shape.has_marks():
		return _kept_free(_tamer_pos + _random_spawn_offset(), radius, floats)
	var best := Vector2.ZERO
	var best_hidden: bool = false
	var best_detour: float = INF
	# Ogni tiro ripete anche gli effetti di chi ridefinisce _random_spawn_offset (ZonesHorde toglie un posto).
	for k: int in maxi(config.birth_tries, 1):
		var drawn: Vector2 = _tamer_pos + _random_spawn_offset()
		var p: Vector2 = map_shape.nearest_free(drawn, floats)
		var hidden: bool = not _is_in_view(p, radius)
		var detour: float = _birth_detour(p, floats) if hidden else INF
		if p == drawn and detour <= config.birth_detour:
			return p
		if k == 0 or (hidden and not best_hidden) or (hidden == best_hidden and detour < best_detour):
			best = p
			best_hidden = hidden
			best_detour = detour
	return best


# Quante volte la linea retta è lunga la strada da p. Tutte e due arrivano a dov'era il domatore
# quando la ricerca è cominciata, non a dov'è adesso (HordeField.detour). Dove la strada non si sa
# (la ricerca non è pronta, o p è fuori dalla sua finestra) basta che sia libera la linea retta fino
# a dov'è adesso; se no non si sa, e vale come troppo lunga.
func _birth_detour(p: Vector2, floats: bool) -> float:
	var detour: float = _field.detour(p, floats) if _field != null else INF
	if detour == INF:
		return 1.0 if map_shape.reached(p, _tamer_pos, floats) == _tamer_pos else INF
	return detour


# Vero se un punto a terra è nel terreno inquadrato nella vista classica, allargato di margin.
func _is_in_view(p: Vector2, margin: float) -> bool:
	var offset: Vector2 = p - _tamer_pos
	var from_tamer: Vector2 = Vector2(offset.dot(_view_right), offset.dot(_view_down))
	return not (from_tamer.y < _view_top_z - margin or from_tamer.y > _view_bottom_z + margin \
			or absf(from_tamer.x) > _view_top_half + (from_tamer.y - _view_top_z) * _view_widening + margin)


# Un punto a caso sul contorno allargato dello schermo, relativo al domatore.
func _random_spawn_offset() -> Vector2:
	var n: int = _spawn_outline.size()
	var perimeter: float = 0.0
	for k: int in n:
		perimeter += _spawn_outline[k].distance_to(_spawn_outline[(k + 1) % n])
	var pick: float = randf() * perimeter
	for k: int in n:
		var a: Vector2 = _spawn_outline[k]
		var b: Vector2 = _spawn_outline[(k + 1) % n]
		var length: float = a.distance_to(b)
		if pick <= length:
			var point: Vector2 = a.lerp(b, pick / length)
			# Un po' più in là, a caso, dentro la fascia di nascita.
			return point + (point - _spawn_center).normalized() * randf() * config.spawn_depth
		pick -= length
	return _spawn_outline[0]


# --- Passo M21: Acqua e occhi ---------------------------------------------------

## Da collegare al segnale tamer_strikers_struck del combattimento (Ebb Tide
## col Finale "Memoria"): i nemici vivi che hanno colpito il domatore negli
## ultimi seconds secondi di gioco (anche gli élite col loro attacco) prendono
## gli stati di attack. Solo stati: niente danno, segno o reazioni.
func on_tamer_strikers_struck(seconds: float, attack: AttackInfo) -> void:
	_set_hitter(attack.source, attack.technique)
	for i: int in _count:
		if _hp[i] <= 0.0 or _is_defeated_elite(i) or _anim_time - _struck_tamer_at[i] > seconds:
			continue
		_apply_attack_states(i, attack)
	_report_goal_counts(attack.source, 0)


# --- Passo M23: le barriere ----------------------------------------------------

## I nemici fermi davanti alle barriere le hanno colpite in questo frame: per
## ogni barriera colpita (ids) il danno preso (damages), come quello che
## avrebbero fatto al domatore. La vita la tiene il combattimento.
signal barriers_struck(ids: PackedInt32Array, damages: PackedFloat32Array)

## Di quanto un nemico può stare dentro una barriera senza contare come
## "dentro" (arrotondamenti del contatto); oltre, ne esce spinto.
const BARRIER_SLACK: float = 0.02
## Il margine con cui chi è dentro ne esce (oltre il contatto).
const BARRIER_EXIT: float = 0.05
## Il margine del controllo veloce "è vicino alla barriera?": il raggio del
## nemico più grosso (gli élite) più quanto si sposta in un frame.
const BARRIER_NEAR: float = 1.5

var _bar_count: int = 0
var _bar_ids: PackedInt32Array = PackedInt32Array()
var _bar_center: PackedVector2Array = PackedVector2Array()
var _bar_dir: PackedVector2Array = PackedVector2Array()  # lungo il muro
var _bar_normal: PackedVector2Array = PackedVector2Array()  # di traverso al muro
var _bar_half: PackedFloat32Array = PackedFloat32Array()  # muro: metà lunghezza; anello: raggio
var _bar_thick: PackedFloat32Array = PackedFloat32Array()  # metà dello spessore
var _bar_ring: PackedByteArray = PackedByteArray()
# Il controllo veloce: anello, quadrato della distanza dal centro; muro, il
# rettangolo attorno (di traverso e lungo il muro).
var _bar_bound_sq: PackedFloat32Array = PackedFloat32Array()
var _bar_reach_across: PackedFloat32Array = PackedFloat32Array()
var _bar_reach_along: PackedFloat32Array = PackedFloat32Array()
var _bar_thorns: Array[AttackInfo] = []
var _bar_bumps: Array[AttackInfo] = []  # quello che prende chi ci sbatte contro
var _bar_hits: PackedFloat32Array = PackedFloat32Array()  # danno preso in questo frame
var _bar_blocked: PackedInt32Array = PackedInt32Array()  # per nemico: la barriera che lo ferma (-1)
# Per nemico: 0 lontano dalle barriere, 1 vicino, 2 dentro una (ne esce spinto).
var _bar_near: PackedByteArray = PackedByteArray()
var _bar_thorn_queue: PackedInt32Array = PackedInt32Array()  # coppie nemico, barriera


## Da collegare al segnale barriers_changed del combattimento: le barriere in
## campo adesso. Chi è già dentro una barriera ne esce spinto, dalla sua parte
## (da un anello sempre verso fuori).
func on_barriers_changed(barriers: Array[BarrierInfo]) -> void:
	_bar_count = barriers.size()
	_bar_ids.resize(_bar_count)
	_bar_center.resize(_bar_count)
	_bar_dir.resize(_bar_count)
	_bar_normal.resize(_bar_count)
	_bar_half.resize(_bar_count)
	_bar_thick.resize(_bar_count)
	_bar_ring.resize(_bar_count)
	_bar_bound_sq.resize(_bar_count)
	_bar_reach_across.resize(_bar_count)
	_bar_reach_along.resize(_bar_count)
	_bar_hits.resize(_bar_count)
	_bar_hits.fill(0.0)
	_bar_thorns.clear()
	_bar_bumps.clear()
	for k: int in _bar_count:
		var info: BarrierInfo = barriers[k]
		_bar_ids[k] = info.id
		_bar_center[k] = info.center
		_bar_dir[k] = info.direction
		_bar_normal[k] = info.direction.orthogonal()
		_bar_half[k] = info.radius if info.ring else info.half_length
		_bar_thick[k] = info.thickness * 0.5
		_bar_ring[k] = 1 if info.ring else 0
		var bound: float = _bar_half[k] + _bar_thick[k] + BARRIER_NEAR
		_bar_bound_sq[k] = bound * bound
		_bar_reach_across[k] = _bar_thick[k] + BARRIER_NEAR
		_bar_reach_along[k] = bound
		_bar_thorns.append(info.thorns)
		_bar_bumps.append(info.bumps)


## Il mostro source ha fermato di testa l'attacco di un élite: gli costa share della sua vita.
signal clashed(source: int, share: float)
const CLASH_SECONDS: float = 0.4
# Gli élite che stanno caricando un attacco, per numero.
var _in_charge: Dictionary[int, bool] = {}
## Tanti nemici hanno sbattuto, per la prima volta, contro il mostro source che fa da muro.
signal barrier_bumped(source: int, count: int)
var _bumped: Dictionary[int, int] = {}


## Gli id delle barriere che l'orda conosce adesso (per le prove).
func barrier_ids() -> PackedInt32Array:
	return _bar_ids.duplicate()


# Di quanto va spostato un nemico di raggio r in p per toccare appena la
# barriera k senza esserci dentro (ZERO se non la tocca). Muro: dalla parte
# side (+1 o -1, vedi _bar_normal); il muro ha i capi tondi. Un anello è
# pieno per i nemici: chi è dentro va spinto fuori. spin: per un nemico
# proprio nel centro, una direzione qualsiasi ma stabile.
func _barrier_out(k: int, p: Vector2, r: float, side: float, spin: int) -> Vector2:
	var rel: Vector2 = p - _bar_center[k]
	var contact: float = _bar_thick[k] + r
	if _bar_ring[k] == 1:
		var reach: float = _bar_half[k] + contact
		var dist_sq: float = rel.length_squared()
		if dist_sq >= reach * reach:
			return Vector2.ZERO
		var dist: float = sqrt(dist_sq)
		var away: Vector2 = rel / dist if dist > 0.0001 else Vector2.from_angle(float(spin))
		return away * (reach - dist)
	var along_dir: Vector2 = _bar_dir[k]
	var normal: Vector2 = _bar_normal[k]
	var half: float = _bar_half[k]
	var along: float = rel.dot(along_dir)
	if absf(along) <= half:
		# Lungo il muro: fuori dalla sua parte, a contatto.
		var across: float = rel.dot(normal) * side
		if across >= contact or across < -contact * 2.0:
			return Vector2.ZERO
		return normal * (side * (contact - across))
	# Oltre un capo del muro: il capo è tondo.
	var edge: Vector2 = rel - along_dir * clampf(along, -half, half)
	var edge_sq: float = edge.length_squared()
	if edge_sq >= contact * contact:
		return Vector2.ZERO
	var edge_dist: float = sqrt(edge_sq)
	var out: Vector2 = edge / edge_dist if edge_dist > 0.0001 else normal * side
	return out * (contact - edge_dist)


# Il nemico i, partito da p_start in questo frame, è arrivato in p vicino
# alla barriera k: dove deve stare davvero. Se era già dentro (la barriera è
# appena nata, o un salto ce l'ha portato) ne esce spinto (salvo nella
# tagliola). Se ci va contro camminando (walked) si ferma a contatto, senza
# scivolare di lato, e la colpisce (_bar_blocked); spinto, trascinato o in
# fuga si ferma lì e non la attraversa. La parte di un muro è quella in cui
# stava a inizio frame.
func _barrier_resolve(i: int, k: int, p_start: Vector2, p: Vector2, walked: bool, pinned: bool) -> Vector2:
	var r: float = _radius[i]
	var side: float = 1.0
	if _bar_ring[k] == 0 and (p_start - _bar_center[k]).dot(_bar_normal[k]) < 0.0:
		side = -1.0
	var out: Vector2 = _barrier_out(k, p, r, side, i)
	if out == Vector2.ZERO:
		return p
	var inside: Vector2 = _barrier_out(k, p_start, r, side, i)
	if inside.length_squared() > BARRIER_SLACK * BARRIER_SLACK:
		_bar_near[i] = 2
		if not pinned:
			_knock[i] = inside + inside.normalized() * BARRIER_EXIT
		return p
	if not walked:
		_knock[i] = Vector2.ZERO
		return p + out
	# Solo verso la barriera, non di lato (sui capi tondi e sull'anello resta
	# dentro di un niente, meno di BARRIER_SLACK: il frame dopo si corregge).
	if _bar_blocked[i] == -1:
		_bar_blocked[i] = k
		if _bar_bumps[k] != null and _notes.bumps(i, _bar_ids[k]) and not _had_once(i, _bar_bumps[k]):
			_set_hitter(_bar_bumps[k].source, _bar_bumps[k].technique)
			_apply_attack_states(i, _bar_bumps[k])
			_bumped[_bar_bumps[k].source] = _bumped.get(_bar_bumps[k].source, 0) + 1
	var normal: Vector2 = out.normalized()
	return p_start + normal * maxf((p + out - p_start).dot(normal), 0.0)


# Dopo la spinta della folla: il nemico i (in p) non entra in nessuna
# barriera dalla parte in cui stava.
func _barrier_after_push(i: int, p: Vector2) -> Vector2:
	var r: float = _radius[i]
	var before: Vector2 = _pos[i]
	for k: int in _bar_count:
		var rel: Vector2 = before - _bar_center[k]
		var side: float = 1.0
		if _bar_ring[k] == 1:
			if rel.length_squared() > _bar_bound_sq[k]:
				continue
		else:
			var across: float = rel.dot(_bar_normal[k])
			if absf(across) > _bar_reach_across[k] or absf(rel.dot(_bar_dir[k])) > _bar_reach_along[k]:
				continue
			if across < 0.0:
				side = -1.0
		p += _barrier_out(k, p, r, side, i)
	return p


# Alla fine del frame: le spine di Hedgehog su chi l'ha colpita, poi il danno
# preso da ogni barriera (barriers_struck: il combattimento può romperla e
# cambiare l'elenco, quindi va mandato per ultimo).
func _flush_barrier_hits() -> void:
	for source: int in _bumped.keys():
		barrier_bumped.emit(source, _bumped[source])
	_bumped.clear()
	if not _bar_thorn_queue.is_empty():
		var queue: PackedInt32Array = _bar_thorn_queue
		_bar_thorn_queue = PackedInt32Array()
		for q: int in range(0, queue.size(), 2):
			var i: int = queue[q]
			var thorns: AttackInfo = _bar_thorns[queue[q + 1]]
			if i < _count and _hp[i] > 0.0 and thorns != null:
				_thorn_strike(i, thorns)
	var ids: PackedInt32Array = PackedInt32Array()
	var damages: PackedFloat32Array = PackedFloat32Array()
	for k: int in _bar_count:
		if _bar_hits[k] > 0.0:
			ids.append(_bar_ids[k])
			damages.append(_bar_hits[k])
	if not ids.is_empty():
		barriers_struck.emit(ids, damages)


# Le spine (attack) sul nemico i che ha colpito Hedgehog: danno e stato, come
# uno scatto di un'area a terra (niente reazioni).
func _thorn_strike(i: int, attack: AttackInfo) -> void:
	_set_hitter(attack.source, attack.technique)
	_terrified_now = 0
	_stunned_now = 0
	var attack_bit: int = _type_bit.get(attack.attack_type, 0)
	var mark: int = _type_index.get(attack.attack_type, 0) if attack.leaves_mark else 0
	var knocked: bool = _strike(i, attack, attack_bit, true)
	if knocked:
		_report_knockdowns(1)
	if mark != 0 and _hp[i] > 0.0:
		_set_mark(i, mark, 1.0, attack.affinity, 1, attack.technique != null)
	if _terrified_now > 0:
		enemies_terrified.emit(_terrified_now, attack.source)
	if _stunned_now > 0:
		enemies_stunned.emit(_stunned_now, attack.source)
	_flush_discharges()
	_report_goal_counts(attack.source, 1 if knocked else 0)


# --- Passo M26: Aria e Fulmine ------------------------------------------------

# Thunderhead con la sua Forma: il fulmine cade sul nemico carico più vicino a
# point dentro il cerchio (center, radius); senza carichi, in point. Colpisce
# il cerchio di attack.seek_radius attorno a lì (lo stesso colpo, coi suoi
# stati e le sue reazioni) e dice dove con seek_landed. Non è una domanda:
# chi manda il colpo non usa la risposta per decidere niente, solo per
# disegnarlo (regola 6).
func _seek_charged(center: Vector2, point: Vector2, radius: float, attack: AttackInfo) -> void:
	var best: int = -1
	var best_sq: float = INF
	for i: int in _count:
		if _hp[i] <= 0.0 or _status[i] & STATUS_CHARGED == 0 or _is_defeated_elite(i):
			continue
		var reach: float = radius + _radius[i]
		if _pos[i].distance_squared_to(center) > reach * reach:
			continue
		var dist_sq: float = _pos[i].distance_squared_to(point)
		if dist_sq < best_sq:
			best_sq = dist_sq
			best = i
	var landing: Vector2 = _pos[best] if best != -1 else point
	var strike: float = attack.seek_radius
	attack.seek_radius = 0.0
	on_area_damage_requested(TechniqueData.Shape.CIRCLE, landing, landing, strike, attack)
	attack.seek_radius = strike
	seek_landed.emit(landing, best != -1, attack)
# --- Passo M27: Metallo -----------------------------------------------------------

# Coup de Grâce: il nemico i, ancora vivo dopo il colpo, è finito subito se ha
# meno della soglia della sua vita massima (sugli élite la soglia più piccola:
# DESIGN.md, "Regole per gli effetti forti"). Conta come ucciso dal colpo.
func _try_execute(i: int, attack: AttackInfo) -> void:
	var threshold: float = attack.execute_elite_below if _elite_id[i] >= 0 else attack.execute_below
	# Un indebolito lo finisce prima.
	if attack.technique != null and _struck_last == i and _struck_before & STATUS_WEAKENED != 0:
		threshold = maxf(threshold, attack.technique.execute_elite_weakened if _elite_id[i] >= 0 else attack.technique.execute_weakened)
	if threshold <= 0.0 or _hp[i] >= _kind_max_hp[_type[i]] * threshold:
		return
	_hp[i] = 0.0
	_count_kill(i)


# Coup de Grâce con la sua Forma: dentro l'area (cerchio, cono o linea), il
# nemico vivo con meno vita; a parità il più vicino ad a (-1 = nessuno).
func _weakest_in_area(shape: TechniqueData.Shape, a: Vector2, direction: Vector2, length: float, size: float, half_angle: float) -> int:
	var best: int = -1
	var best_hp: float = INF
	var best_sq: float = INF
	for i: int in _count:
		if _hp[i] <= 0.0 or not _inside_area(i, shape, a, direction, length, size, half_angle):
			continue
		var dist_sq: float = _pos[i].distance_squared_to(a)
		if _hp[i] < best_hp or (_hp[i] == best_hp and dist_sq < best_sq):
			best_hp = _hp[i]
			best_sq = dist_sq
			best = i
	return best


# --- Passo M28: Corruzione ----------------------------------------------------

# Nemici spinti a correre (il prezzo di Blight e lo Scambio di Grave Burst):
# per quanti secondi di gioco ancora e quanto più in fretta (0.3 = +30%). Non
# è uno stato degli elementi: non ha bit né icona, cambia solo la velocità.
var _haste_left: PackedFloat32Array = PackedFloat32Array()
var _haste_factor: PackedFloat32Array = PackedFloat32Array()


func _resize_haste(capacity: int) -> void:
	_haste_left.resize(capacity)
	_haste_factor.resize(capacity)


func _copy_haste(i: int, from: int) -> void:
	_haste_left[i] = _haste_left[from]
	_haste_factor[i] = _haste_factor[from]


# Spinto a correre: chi corre già tiene il più forte e il più lungo.
func _apply_haste(i: int, fraction: float, seconds: float) -> void:
	if _haste_left[i] > 0.0:
		_haste_factor[i] = maxf(_haste_factor[i], fraction)
		_haste_left[i] = maxf(_haste_left[i], seconds)
	else:
		_haste_factor[i] = fraction
		_haste_left[i] = seconds


# Quante volte più in fretta corre adesso il nemico i (1 = come sempre); il
# tempo scorre col tempo di gioco.
func _haste_speed(i: int, sim_delta: float) -> float:
	if _haste_left[i] <= 0.0:
		return 1.0
	_haste_left[i] -= sim_delta
	return 1.0 + _haste_factor[i]


## Quanto più in fretta corre adesso il nemico i (0 = come sempre), per le
## scene di prova: lettura sola, nessun sistema la usa.
func haste_of(i: int) -> float:
	return _haste_factor[i] if i >= 0 and i < _count and _haste_left[i] > 0.0 else 0.0


# Wither: la parte della vita massima del nemico i che il colpo gli toglie in
# più (quella degli élite, più piccola, sugli élite). 0 = niente.
func _max_hp_damage(i: int, attack: AttackInfo) -> float:
	var share: float = attack.elite_max_hp_share if _elite_id[i] >= 0 else attack.max_hp_share
	if share <= 0.0:
		return 0.0
	# Wither: la fetta è più grande su chi è corrotto.
	if _status[i] & STATUS_CORRUPTED != 0:
		share *= attack.life_share_corrupted
	return _kind_max_hp[_type[i]] * share


# Contagion col suo Finale: il nemico i, da cui salta, prende un
# colpo (chain_source_hit volte il danno), senza stati, segno né reazioni.
func _chain_source_strike(i: int, attack: AttackInfo, attack_bit: int) -> void:
	var damage: float = attack.damage * attack.chain_source_hit
	if damage <= 0.0:
		return
	_apply_damage(i, damage, attack_bit, false, attack.downed_multiplier, false)


# --- Passo M33a: reazioni che cambiano come i nemici si muovono o agiscono ----
# Vapore (nube in cui si vaga), Fusione (blocchi saldati), Vetrificato (vetro
# che va in frantumi), Radici (albero fermo), Tempesta di sabbia (vortice che
# si sposta), Innesto (combatte per la squadra), Corrente ascensionale
# (sollevati, poi a terra). Le nubi e le tempeste le tiene il combattimento e
# arrivano coi segnali; il resto sono stati per nemico, senza bit (le tessere
# sotto i piedi restano quelle degli elementi).

## Come si muove un nemico, per i conti del passo M33a.
const M33A_FREE: int = 0
## Albero o sospeso: non si muove e niente lo sposta.
const M33A_STAY: int = 1
## Saldato in un blocco: lo muove il blocco.
const M33A_FUSED: int = 2
## Innestato: va verso un nemico da colpire.
const M33A_GRAFTED: int = 3
## Bit di _m33a_flags, rifatti a ogni frame: fermo per la folla (gli altri gli
## girano attorno, la folla non lo sposta) e non colpisce il domatore.
const M33A_FIXED: int = 1
const M33A_NO_ATTACK: int = 2

# Se qualche nemico ha uno stato del passo (o c'è un blocco saldato): senza,
# il ciclo dell'orda non fa nessun conto in più.
var _m33a_on: bool = false
var _m33a_live: int = 0
var _m33a_flags: PackedByteArray = PackedByteArray()
var _glass_left: PackedFloat32Array = PackedFloat32Array()  # secondi di gioco ancora di vetro
var _glass_threshold: PackedFloat32Array = PackedFloat32Array()  # sotto questa quota della vita va in frantumi
var _tree_left: PackedFloat32Array = PackedFloat32Array()  # secondi di gioco ancora albero
var _tree_share: PackedFloat32Array = PackedFloat32Array()  # quota della vita massima persa alla fine
var _tree_source: PackedInt32Array = PackedInt32Array()
var _lift_left: PackedFloat32Array = PackedFloat32Array()  # secondi di gioco ancora sospeso
var _lift_total: PackedFloat32Array = PackedFloat32Array()
var _lift_height: PackedFloat32Array = PackedFloat32Array()
var _lift_rise: PackedFloat32Array = PackedFloat32Array()  # secondi per salire in cima
var _lift_source: PackedInt32Array = PackedInt32Array()
var _graft_left: PackedFloat32Array = PackedFloat32Array()  # secondi di gioco ancora innestato
var _graft_power: PackedFloat32Array = PackedFloat32Array()  # quante volte il suo danno
var _graft_source: PackedInt32Array = PackedInt32Array()
var _fuse_group: PackedInt32Array = PackedInt32Array()  # il blocco saldato (-1 = nessuno)
var _fuse_offset: PackedVector2Array = PackedVector2Array()  # dove sta nel blocco, dal centro
# Se dal suo posto il centro si vede (vedi _sees_center): la casella delle strade in cui stava il
# centro e il genere, col segno meno se non si vede; 0 = non si sa. E i giri fatti dai blocchi.
var _fuse_seen: PackedInt32Array = PackedInt32Array()
var _fuse_looks: int = 0
# I blocchi della Fusione: numero -> [centro, secondi che restano, velocità,
# distanza dal domatore del più vicino (frame prima), fermo (frame prima),
# pronto, distanza (questo frame), fermo (questo frame), velocità di questo frame,
# fluttua tutto (frame prima), fluttua tutto (questo frame)].
var _fuse_groups: Dictionary = {}
var _fuse_serial: int = 0
var _fuse_current: int = -1  # il blocco della reazione che si sta risolvendo
var _fuse_speed: float = 1.0
# Atterraggi della Corrente ascensionale di questo frame, per chi li conta.
var _landed: int = 0
var _landed_by: Dictionary = {}  # autore -> quanti
# Le nubi di Vapore e le tempeste di sabbia (dal combattimento).
var _fog_centers: PackedVector2Array = PackedVector2Array()
var _fog_radii: PackedFloat32Array = PackedFloat32Array()
var _fog_speeds: PackedFloat32Array = PackedFloat32Array()
var _fog_turns: PackedFloat32Array = PackedFloat32Array()
var _storm_centers: PackedVector2Array = PackedVector2Array()
var _storm_radii: PackedFloat32Array = PackedFloat32Array()
var _storm_pulls: PackedFloat32Array = PackedFloat32Array()


## Da collegare al segnale vapor_clouds_changed del combattimento (Vapore):
## le nubi a terra, centro e raggio, quanto veloci ci si vaga dentro (quota
## della velocità) e quanto si gira (radianti al secondo di gioco).
func on_vapor_clouds_changed(centers: PackedVector2Array, radii: PackedFloat32Array, wander_speeds: PackedFloat32Array, wander_turns: PackedFloat32Array) -> void:
	var count: int = mini(mini(centers.size(), radii.size()), mini(wander_speeds.size(), wander_turns.size()))
	_fog_centers = centers.slice(0, count)
	_fog_radii = radii.slice(0, count)
	_fog_speeds = wander_speeds.slice(0, count)
	_fog_turns = wander_turns.slice(0, count)


## Da collegare al segnale sandstorms_changed del combattimento (Tempesta di
## sabbia): dove sono adesso i vortici, raggio e velocità con cui tirano.
## Chi è dentro è trascinato verso il centro come dal gorgo (il gorgo vince).
func on_sandstorms_changed(centers: PackedVector2Array, radii: PackedFloat32Array, pull_speeds: PackedFloat32Array) -> void:
	var count: int = mini(centers.size(), mini(radii.size(), pull_speeds.size()))
	# Chi era ferma contro un ostacolo lo resta se è ancora la stessa: una finita sposta le altre.
	var blocked: PackedByteArray = PackedByteArray()
	if _blocked_storms.has(1):
		blocked.resize(count)
		for k: int in mini(count, _blocked_storms.size()):
			blocked[k] = int(_blocked_storms[k] == 1 and centers[k].distance_to(_storm_centers[k]) < radii[k])
	_blocked_storms = blocked
	_storm_centers = centers.slice(0, count)
	_storm_radii = radii.slice(0, count)
	_storm_pulls = pull_speeds.slice(0, count)


func _m33a_resize(capacity: int) -> void:
	_m33a_flags.resize(capacity)
	_glass_left.resize(capacity)
	_glass_threshold.resize(capacity)
	_tree_left.resize(capacity)
	_tree_share.resize(capacity)
	_tree_source.resize(capacity)
	_lift_left.resize(capacity)
	_lift_total.resize(capacity)
	_lift_height.resize(capacity)
	_lift_rise.resize(capacity)
	_lift_source.resize(capacity)
	_graft_left.resize(capacity)
	_graft_power.resize(capacity)
	_graft_source.resize(capacity)
	_fuse_group.resize(capacity)
	_fuse_offset.resize(capacity)
	_fuse_seen.resize(capacity)
	_fuse_group.fill(-1)


func _m33a_reset(i: int) -> void:
	_m33a_flags[i] = 0
	_glass_left[i] = 0.0
	_tree_left[i] = 0.0
	_lift_left[i] = 0.0
	_graft_left[i] = 0.0
	_fuse_group[i] = -1
	_fuse_seen[i] = 0


func _m33a_copy(i: int, from: int) -> void:
	_m33a_flags[i] = _m33a_flags[from]
	_glass_left[i] = _glass_left[from]
	_glass_threshold[i] = _glass_threshold[from]
	_tree_left[i] = _tree_left[from]
	_tree_share[i] = _tree_share[from]
	_tree_source[i] = _tree_source[from]
	_lift_left[i] = _lift_left[from]
	_lift_total[i] = _lift_total[from]
	_lift_height[i] = _lift_height[from]
	_lift_rise[i] = _lift_rise[from]
	_lift_source[i] = _lift_source[from]
	_graft_left[i] = _graft_left[from]
	_graft_power[i] = _graft_power[from]
	_graft_source[i] = _graft_source[from]
	_fuse_group[i] = _fuse_group[from]
	_fuse_offset[i] = _fuse_offset[from]
	_fuse_seen[i] = _fuse_seen[from]


# Una reazione comincia a risolversi: la Fusione farà un blocco nuovo.
func _m33a_reaction_started() -> void:
	_fuse_current = -1


# Gli effetti del passo M33a di una reazione sul nemico vivo i (chi ha reagito
# e chi gli sta entro radius).
func _m33a_apply_to(i: int, reaction: ReactionData) -> void:
	var elite: bool = _elite_id[i] >= 0
	# Fusione: saldato nel blocco di questa reazione (gli élite no).
	if reaction.fuse_seconds > 0.0 and not elite:
		if _fuse_current == -1:
			_fuse_serial += 1
			_fuse_current = _fuse_serial
			_fuse_groups[_fuse_current] = [Vector2.ZERO, reaction.fuse_seconds, 0.0, INF, false, false, INF, false, Vector2.ZERO, true, true]
			_fuse_speed = reaction.fuse_speed_multiplier
		_fuse_group[i] = _fuse_current
		_knock[i] = Vector2.ZERO
		_m33a_on = true
	# Vetrificato: di vetro (chi lo è già tiene il tempo più lungo).
	if reaction.glass_seconds > 0.0:
		_glass_left[i] = maxf(_glass_left[i], reaction.glass_seconds)
		_glass_threshold[i] = reaction.glass_elite_threshold if elite else reaction.glass_threshold
		_m33a_on = true
	# Radici: un albero (sugli élite più corto).
	if reaction.tree_seconds > 0.0:
		var seconds: float = reaction.tree_seconds * (reaction.tree_elite_multiplier if elite else 1.0)
		if _tree_left[i] <= 0.0:
			_tree_share[i] = reaction.tree_elite_max_hp_share if elite else reaction.tree_max_hp_share
		_tree_left[i] = maxf(_tree_left[i], seconds)
		_tree_source[i] = _hit_source
		_knock[i] = Vector2.ZERO
		_m33a_on = true
	# Innesto: combatte per la squadra (sugli élite più corto).
	if reaction.graft_seconds > 0.0:
		_graft_left[i] = maxf(_graft_left[i], reaction.graft_seconds * (reaction.graft_elite_multiplier if elite else 1.0))
		_graft_power[i] = reaction.graft_damage_multiplier
		_graft_source[i] = _hit_source
		_confuse_victim[i] = -1
		_m33a_on = true
	# Corrente ascensionale: sollevato (chi è a terra resta a terra).
	if reaction.lift_seconds > 0.0 and _state[i] != STATE_DOWNED and _lift_left[i] <= 0.0:
		var lift: float = reaction.lift_seconds * (reaction.lift_elite_multiplier if elite else 1.0)
		_lift_left[i] = lift
		_lift_total[i] = lift
		_lift_height[i] = reaction.lift_height
		_lift_rise[i] = minf(reaction.lift_rise_seconds, lift * 0.5)
		_lift_source[i] = _hit_source
		_knock[i] = Vector2.ZERO
		_m33a_on = true


# Se l'élite i è tenuto fermo da uno stato del passo (albero, sospeso,
# innestato): come a terra, non lancia i suoi colpi.
func _m33a_holds(i: int) -> bool:
	return _m33a_on and (_tree_left[i] > 0.0 or _lift_left[i] > 0.0 or _graft_left[i] > 0.0)


# Albero, sospeso o saldato in un blocco: lo tiene fermo il passo M33a, e
# niente lo sposta (né il Ritorno né il Proiettile vivo del passo M34: la
# regola è che lo stato che tiene fermo vince sui movimenti).
func _m33a_held_in_place(i: int) -> bool:
	return _m33a_on and (_tree_left[i] > 0.0 or _lift_left[i] > 0.0 or _fuse_group[i] != -1)


# Inizio del ciclo: i blocchi della Fusione si muovono (coi conti del frame
# prima). Risponde se servono i conti del passo in questo frame.
func _m33a_frame_start(sim_delta: float) -> bool:
	_m33a_live = 0
	if not _fuse_groups.is_empty():
		_move_fuse_groups(sim_delta)
	return _m33a_on or not _fog_centers.is_empty()


# Fine della prima passata: chi è atterrato va contato come knockdown, e se
# non resta nessuno stato del passo il ciclo torna leggero.
func _m33a_frame_end() -> void:
	if _landed > 0:
		_report_knockdowns(_landed)
		for source: int in _landed_by:
			enemies_knocked_down_by.emit(_landed_by[source], source)
		_landed = 0
		_landed_by.clear()
	_m33a_on = _m33a_live > 0 or not _fuse_groups.is_empty()


# I timer del passo per il nemico i (prima passata). Risponde come si muove.
func _m33a_tick(i: int, sim_delta: float) -> int:
	var move: int = M33A_FREE
	var live: bool = false
	if _glass_left[i] > 0.0:
		_glass_left[i] -= sim_delta
		live = true
	if _graft_left[i] > 0.0:
		_graft_left[i] -= sim_delta
		if _graft_left[i] > 0.0:
			move = M33A_GRAFTED
			_m33a_flags[i] |= M33A_NO_ATTACK
			live = true
	if _fuse_group[i] != -1:
		var group: Array = _fuse_groups.get(_fuse_group[i], [])
		if group.is_empty():
			_fuse_group[i] = -1
		elif group[5]:
			move = M33A_FUSED
			_m33a_flags[i] |= M33A_FIXED
			# Il blocco si ferma se uno dei suoi è a terra, stordito o inchiodato,
			# e quando il più vicino arriva al domatore.
			if _state[i] == STATE_DOWNED or _status[i] & STATUS_STUN != 0 or _pin_left[i] > 0.0:
				group[7] = true
			# E passa sull'acqua solo se ci passano tutti.
			if not _floats(i):
				group[10] = false
			var reach: float = _pos[i].distance_to(_tamer_pos) - _radius[i] - tamer_data.radius
			if reach < group[6]:
				group[6] = reach
	if _tree_left[i] > 0.0:
		_tree_left[i] -= sim_delta
		if _tree_left[i] > 0.0:
			move = M33A_STAY
			_m33a_flags[i] |= M33A_FIXED | M33A_NO_ATTACK
			live = true
		else:
			_tree_left[i] = 0.0
			_free_tree(i)
	if _lift_left[i] > 0.0:
		if _state[i] == STATE_DOWNED:
			# Mandato a terra da un colpo mentre era sospeso: è già giù.
			_lift_left[i] = 0.0
		else:
			_lift_left[i] -= sim_delta
			if _lift_left[i] > 0.0:
				move = M33A_STAY
				_m33a_flags[i] |= M33A_FIXED | M33A_NO_ATTACK
				live = true
			else:
				_lift_left[i] = 0.0
				if not _crowd.is_flying(i):
					_land(i)
	if live:
		_m33a_live += 1
	return move


# Radici: torna libero e perde la sua parte della vita massima (del mostro
# che ha fatto scattare la reazione, se lo uccide).
func _free_tree(i: int) -> void:
	if _hp[i] <= 0.0 or _tree_share[i] <= 0.0:
		return
	var keep_source: int = _hit_source
	var keep_technique: TechniqueData = _hit_technique
	var keep_cause: int = _hit_cause
	_hit_source = _tree_source[i]
	_hit_technique = null
	_hit_cause = KILL_REACTION
	_apply_damage(i, _kind_max_hp[_type[i]] * _tree_share[i], 0, false, 1.0, false)
	_hit_source = keep_source
	_hit_technique = keep_technique
	_hit_cause = keep_cause


# Corrente ascensionale: ricade a terra. Il comune va in knockdown; l'élite
# prende una tacca di Squilibrio (a terra se la barra è piena).
func _land(i: int) -> void:
	_write_look(i)
	if _hp[i] <= 0.0:
		return
	var stagger_max: int = _kind_stagger_hits[_type[i]]
	if stagger_max > 0:
		_stagger[i] += 1
		if _stagger[i] < stagger_max:
			return
		_stagger[i] = 0
		elite_knocked_down.emit(_elite_id[i], _pos[i])
	else:
		_landed += 1
		_landed_by[_lift_source[i]] = int(_landed_by.get(_lift_source[i], 0)) + 1
	_state[i] = STATE_DOWNED
	_down_left[i] = _knockdown_seconds
	_down_age[i] = 0.0
	_rise_left[i] = 0.0
	_fall_right[i] = 1 if _pos[i].x >= _tamer_pos.x else 0
	_write_look(i)
	if _fell_positions.size() < config.hit_reports_per_frame:
		_fell_positions.append(_pos[i])
		_fell_heights.append(_kind_draw_half[_type[i]] * 2.0)
	_burst_lodged(i)


# I blocchi della Fusione: quelli nuovi trovano centro, velocità (il più lento
# dei loro) e il posto di ognuno; poi ognuno avanza verso il domatore coi conti
# del frame prima (fermo se uno dei suoi è tenuto, finché il più vicino non lo
# tocca). Quelli finiti si sciolgono. Sulla mappa il centro è come un nemico solo: segue la
# strada, e si ferma contro gli ostacoli; finché la strada non è pronta va dritto e scivola.
func _move_fuse_groups(sim_delta: float) -> void:
	var fresh: Dictionary = {}
	var obstacles: MapShape = _obstacles()
	_fuse_looks += 1
	for g: int in _fuse_groups.keys():
		var group: Array = _fuse_groups[g]
		group[1] -= sim_delta
		if group[1] <= 0.0:
			_fuse_groups.erase(g)
			continue
		if not group[5]:
			fresh[g] = [Vector2.ZERO, 0, INF]  # somma, quanti, il più lento
	if not fresh.is_empty():
		for i: int in _count:
			if _hp[i] <= 0.0 or not fresh.has(_fuse_group[i]):
				continue
			var sums: Array = fresh[_fuse_group[i]]
			sums[0] += _pos[i]
			sums[1] += 1
			sums[2] = minf(sums[2], _speed[i])
			if not _floats(i):
				_fuse_groups[_fuse_group[i]][9] = false
				_fuse_groups[_fuse_group[i]][10] = false
		for g: int in fresh:
			var sums: Array = fresh[g]
			var group: Array = _fuse_groups[g]
			if sums[1] == 0:
				_fuse_groups.erase(g)
				continue
			group[0] = sums[0] / float(sums[1])
			if obstacles != null:
				group[0] = obstacles.nearest_free(group[0], group[9])
			group[2] = sums[2] * _fuse_speed
			group[5] = true
		for i: int in _count:
			if fresh.has(_fuse_group[i]) and _fuse_groups.has(_fuse_group[i]):
				_fuse_offset[i] = _pos[i] - (_fuse_groups[_fuse_group[i]][0] as Vector2)
	for g: int in _fuse_groups:
		var group: Array = _fuse_groups[g]
		if not group[5]:
			continue
		var gap: float = group[6]
		var held: bool = group[7]
		group[3] = gap
		group[4] = held
		group[6] = INF
		group[7] = false
		group[8] = Vector2.ZERO
		group[9] = group[10]
		group[10] = true
		if held or gap <= 0.0 or not is_finite(gap) or sim_delta <= 0.0:
			continue
		var to_tamer: Vector2 = _tamer_pos - (group[0] as Vector2)
		var dist: float = to_tamer.length()
		if dist <= 0.0001:
			continue
		var step: Vector2 = to_tamer * (minf(group[2] * sim_delta, gap) / dist)
		if obstacles != null:
			step = _block_step(group[0], step, group[9], obstacles)
		group[0] += step
		group[8] = step / sim_delta


# Il passo del centro di un blocco, che andando dritto sarebbe `step`: lungo la strada, e fermo dove
# il blocco non può stare. È corto: il punto libero più vicino basta.
func _block_step(from: Vector2, step: Vector2, floats: bool, obstacles: MapShape) -> Vector2:
	var around: Vector2 = _field.heading(from, floats) if _field != null else Vector2.ZERO
	if around != Vector2.ZERO:
		step = around * step.length()
	var to: Vector2 = from + step.limit_length(obstacles.sure_step() * 0.5)
	return (obstacles.nearest_free(to, floats) if obstacles.blocks(to, floats) else to) - from


# Il nemico saldato i va al suo posto nel blocco; risponde la velocità del
# blocco (per l'animazione e per dove guarda). Sulla mappa ci va col suo passo, e se il posto è in
# un ostacolo gli resta appoggiato: lo ferma l'uscita del giro, come tutti.
func _fused_place(i: int, sim_delta: float, obstacles: MapShape, field: HordeField) -> Vector2:
	var group: Array = _fuse_groups.get(_fuse_group[i], [])
	if group.is_empty():
		return Vector2.ZERO
	var place: Vector2 = (group[0] as Vector2) + _fuse_offset[i]
	if obstacles == null:
		_pos[i] = place
		return group[8]
	if _state[i] == STATE_DOWNED or _status[i] & STATUS_STUN != 0 or _pin_left[i] > 0.0:
		return Vector2.ZERO  # il blocco lo aspetta
	var p: Vector2 = _pos[i]
	var pace: float = _speed[i] * sim_delta
	if p.distance_squared_to(place) > pace * pace and field != null \
			and not _sees_center(i, p, group[0], obstacles):
		# Fra lui e il centro c'è un ostacolo: chi è avanti aspetta il blocco, chi è indietro fa la
		# stessa strada, finché non si rivedono.
		var way: float = field.way(p, group[9])
		if is_finite(way):
			if way <= field.way(group[0], group[9]):
				return Vector2.ZERO
			var around: Vector2 = field.heading(p, group[9])
			if around != Vector2.ZERO:
				_pos[i] = p + around * pace
				return group[8]
	_pos[i] = p.move_toward(place, pace)
	return group[8]


# Vero se dal nemico saldato i si arriva dritti al centro del suo blocco. La domanda alla mappa è
# cara, e il blocco va piano: la risposta vale per HordeField.REMEMBERED giri al più, non tutti
# nello stesso, e finché il centro non cambia casella.
func _sees_center(i: int, p: Vector2, center: Vector2, obstacles: MapShape) -> bool:
	var floats: bool = _floats(i)
	var key: int = (obstacles.route_index(center) + 1) * 2 + int(floats) + 1
	if (_fuse_looks + i) % HordeField.REMEMBERED == 0 or absi(_fuse_seen[i]) != key:
		_fuse_seen[i] = key if obstacles.reached(p, center, floats) == center else -key
	return _fuse_seen[i] > 0


# Dentro la nube di Vapore: una direzione che gira piano, diversa per ognuno.
func _fog_wander(i: int, p: Vector2, speed: float) -> Vector2:
	var wander: float = 0.0
	var turn: float = 0.0
	for k: int in _fog_centers.size():
		if p.distance_squared_to(_fog_centers[k]) <= _fog_radii[k] * _fog_radii[k]:
			wander = _fog_speeds[k]
			turn = _fog_turns[k]
			break
	return Vector2.from_angle(float(i) * 2.39996323 + _anim_time * turn) * (speed * wander)


# Innestato: colpisce il nemico che ha scelto, come un confuso ma col suo
# danno per graft_power e mai il domatore. Chi muore è di chi l'ha innestato
# (KILL_STATE).
func _grafted_strike(i: int, p: Vector2, downed: bool, sim_delta: float) -> void:
	var j: int = _confuse_victim[i]
	var reach: float = _radius[i] + _radius[j] + _confuse_reach
	if downed or _status[i] & (STATUS_STUN | STATUS_TERROR) != 0 or p.distance_squared_to(_pos[j]) > reach * reach:
		_attack_timer[i] = _attack_windup[i]
		return
	var wait: float = _attack_timer[i] - sim_delta
	if wait <= 0.0:
		wait = _attack_interval[i]
		if _heads.on:
			_heads.attacked(i)
		_pop_left[i] = _pop_seconds
		var keep_source: int = _hit_source
		var keep_technique: TechniqueData = _hit_technique
		_hit_source = _graft_source[i]
		_hit_technique = null
		_hit_cause = KILL_STATE
		_apply_damage(j, _attack_damage[i] * _graft_power[i], 0, false, 1.0, false)
		_hit_source = keep_source
		_hit_technique = keep_technique
		_hit_cause = KILL_HIT
	_attack_timer[i] = wait


# Quanto è alto da terra adesso il nemico sollevato i: sale in fretta, resta
# su, poi ricade nell'ultimo pezzo (lungo quanto la salita).
func _lift_now(i: int) -> float:
	var total: float = maxf(_lift_total[i], 0.0001)
	var done: float = total - _lift_left[i]
	var rise: float = _lift_rise[i]
	var up: float = 1.0
	if rise > 0.0 and done < rise:
		up = sin(done / rise * PI * 0.5)
	elif rise > 0.0 and _lift_left[i] < rise:
		up = _lift_left[i] / rise
		up *= up
	return _lift_height[i] * up


# Lo sprite (o il disco) del nemico sollevato i sale lungo il cartoncino, come
# un élite in volo: anche la sua ombra a terra si sposta (lo shader delle
# ombre la fa dalla posa del riquadro).
func _draw_lift(i: int, b: int, p: Vector2) -> void:
	var high: float = _kind_draw_half[_type[i]] * _grown(i) + _elite_lift(i) + _lift_now(i)
	_buffer[b + 3] = p.x + _quad_basis.y.x * high
	_buffer[b + 7] = _quad_basis.y.y * high
	_buffer[b + 11] = p.y + _quad_basis.y.z * high


## Quanto è alto adesso il nemico i sollevato dalla Corrente ascensionale (0 =
## a terra), per le scene di prova: lettura sola, nessun sistema la usa.
func lift_of(i: int) -> float:
	return _lift_now(i) if i >= 0 and i < _count and _lift_left[i] > 0.0 else 0.0
# --- Passo M34: le reazioni della Corruzione ------------------------------------
# Le sette reazioni della Corruzione (DESIGN.md, "Le reazioni della
# Corruzione"), tutte a doppio taglio. I numeri sono nel file della reazione
# (ReactionData, gruppi del passo M34); qui i pezzi sui nemici. L'area di
# Escrescenza la tiene il combattimento, il prezzo di Ritorno la squadra.

## Come si vede un pezzo delle reazioni della Corruzione (per AttackEffects):
## kind SHOW_BURSTS = scoppi in a (Mutazione, alla morte; size = raggio);
## SHOW_FLINGS = scie da a a b (Proiettile vivo; size = larghezza);
## SHOW_REWINDS = da dove (a) a dove (b) sono tornati (Ritorno; size = raggio).
signal reaction_shown(kind: int, a: PackedVector2Array, b: PackedVector2Array, size: float, color: Color)

const SHOW_BURSTS: int = 0
const SHOW_FLINGS: int = 1
const SHOW_REWINDS: int = 2
## Ritorno: ogni quanti secondi di gioco si ricorda dove sta ogni nemico.
const HISTORY_STEP: float = 0.25
## Tutti gli stati a tempo (gli 8 degli elementi, stordito e terrorizzato):
## quelli che conta e toglie Oblio. All'amo non è uno stato.
const TIMED_STATES: int = STATUS_SLOW | STATUS_STUN | STATUS_ARMOR_BROKEN | STATUS_BURN | STATUS_UNBALANCED | STATUS_TERROR | STATUS_WEAKENED | STATUS_CONFUSED | STATUS_CHARGED | STATUS_CORRUPTED

# Da dove viene l'ultimo colpo chiesto all'orda (il punto a dell'area).
var _m34_origin: Vector2 = Vector2.ZERO
# Fermo immagine: secondi di gioco ancora fermo (e senza danno).
var _freeze_left: PackedFloat32Array = PackedFloat32Array()
# Spolpato: secondi di gioco ancora fragile, e quanta vita massima per colpo.
var _flay_left: PackedFloat32Array = PackedFloat32Array()
var _flay_share: PackedFloat32Array = PackedFloat32Array()
# Mutazione: la reazione (posto in _reactions più 1; 0 = non mutato) e chi
# l'ha fatta scattare (sua l'esplosione).
var _mutated: PackedInt32Array = PackedInt32Array()
var _mutate_source: PackedInt32Array = PackedInt32Array()
# Proiettile vivo: la reazione (posto più 1; 0 = non vola), chi l'ha
# scagliato, il numero del lancio, l'ultimo lancio che ha travolto questo
# nemico, se ha già colpito il domatore.
var _fling_reaction: PackedInt32Array = PackedInt32Array()
var _fling_source: PackedInt32Array = PackedInt32Array()
var _fling_serial: PackedInt32Array = PackedInt32Array()
var _fling_hit: PackedInt32Array = PackedInt32Array()
var _fling_tamer: PackedByteArray = PackedByteArray()
var _fling_next: int = 0
# Se qualcuno è fermo, fragile o in volo (per saltare i giri quando no).
var _m34_busy: bool = false
# Mutazione: chi è morto mutato e deve esplodere [punto, reazione, autore].
var _bursts: Array = []
# Ritorno: dove stava ogni nemico negli ultimi secondi (un giro di posti:
# _history_slots istantanee, una ogni HISTORY_STEP, ognuna grande capacity).
var _history: PackedVector2Array = PackedVector2Array()
var _history_slots: int = 0
var _history_head: int = 0
var _history_clock: float = 0.0
var _history_capacity: int = 0
# Quello da mostrare al frame dopo: [kind, a, b, misura, colore].
var _m34_shows: Array = []


func _m34_ready(capacity: int) -> void:
	_freeze_left.resize(capacity)
	_flay_left.resize(capacity)
	_flay_share.resize(capacity)
	_mutated.resize(capacity)
	_mutate_source.resize(capacity)
	_fling_reaction.resize(capacity)
	_fling_source.resize(capacity)
	_fling_serial.resize(capacity)
	_fling_hit.resize(capacity)
	_fling_tamer.resize(capacity)
	# Quanto indietro serve ricordare: il Ritorno più lungo fra le reazioni
	# (le carte non lo allungano), più un posto di margine.
	var longest: float = 0.0
	if type_chart != null:
		for reaction: ReactionData in type_chart.reactions:
			longest = maxf(longest, maxf(reaction.rewind_seconds, reaction.rewind_elite_seconds))
	_history_capacity = capacity
	_history_slots = ceili(longest / HISTORY_STEP) + 2 if longest > 0.0 else 0
	_history.resize(_history_slots * capacity)


func _m34_spawn(i: int) -> void:
	_slide_left[i] = 0.0
	_freeze_left[i] = 0.0
	_flay_left[i] = 0.0
	_flay_share[i] = 0.0
	_mutated[i] = 0
	_mutate_source[i] = AttackInfo.SOURCE_NONE
	_fling_reaction[i] = 0
	_fling_hit[i] = 0
	_fling_tamer[i] = 0
	for slot: int in _history_slots:
		_history[slot * _history_capacity + i] = _pos[i]


func _m34_copy(i: int, from: int) -> void:
	_slide_from[i] = _slide_from[from]
	_slide_left[i] = _slide_left[from]
	_freeze_left[i] = _freeze_left[from]
	_flay_left[i] = _flay_left[from]
	_flay_share[i] = _flay_share[from]
	_mutated[i] = _mutated[from]
	_mutate_source[i] = _mutate_source[from]
	_fling_reaction[i] = _fling_reaction[from]
	_fling_source[i] = _fling_source[from]
	_fling_serial[i] = _fling_serial[from]
	_fling_hit[i] = _fling_hit[from]
	_fling_tamer[i] = _fling_tamer[from]
	for slot: int in _history_slots:
		_history[slot * _history_capacity + i] = _history[slot * _history_capacity + from]


# Mutazione: quanto è più grande il nemico i (1 = come sempre).
func _grown(i: int) -> float:
	return 1.0 + _reactions[_mutated[i] - 1].mutation_growth if _mutated[i] > 0 else 1.0


# Mutazione: quanto più forte colpisce il domatore (1 = come sempre).
func _mutation_dealt(i: int) -> float:
	return 1.0 + _reactions[_mutated[i] - 1].mutation_dealt_bonus if _mutated[i] > 0 else 1.0


# Spolpato: il danno in più di ogni colpo (una parte della vita massima).
func _flay_damage(i: int) -> float:
	return _kind_max_hp[_type[i]] * _flay_share[i] if _flay_left[i] > 0.0 else 0.0


# Il nemico i è appena morto: se era mutato, esploderà (al prossimo giro).
func _m34_on_kill(i: int) -> void:
	if _mutated[i] > 0:
		_bursts.append([_pos[i], _mutated[i] - 1, _mutate_source[i], _react_power[i]])
		_m34_busy = true


# I pezzi della Corruzione sul nemico i (vivo), dopo gli altri della reazione.
func _apply_m34_to(i: int, reaction: ReactionData) -> void:
	var index: int = _reactions.find(reaction.original if reaction.original != null else reaction)
	var elite: bool = _elite_id[i] >= 0
	# Mutazione: più grande e più forte finché non muore, poi esplode.
	if reaction.mutation_burst_radius > 0.0 and _mutated[i] == 0 and index != -1:
		_mutated[i] = index + 1
		_react_power[i] = reaction.strength
		_mutate_source[i] = _hit_source
		_radius[i] *= 1.0 + reaction.mutation_growth
		_write_look(i)
	# Oblio: una parte della vita massima per ogni stato e il segno; gli stati
	# se ne vanno tutti.
	if reaction.oblivion_max_hp_share > 0.0:
		_oblivion(i, reaction.oblivion_elite_max_hp_share if elite else reaction.oblivion_max_hp_share)
		if _hp[i] <= 0.0:
			return
	# Spolpato: fragile, e corre.
	if reaction.flay_seconds > 0.0:
		_flay_left[i] = maxf(_flay_left[i], reaction.flay_seconds)
		_flay_share[i] = reaction.flay_elite_max_hp_share_per_hit if elite else reaction.flay_max_hp_share_per_hit
		if reaction.flay_haste > 0.0:
			_apply_haste(i, reaction.flay_haste, reaction.flay_seconds)
		_m34_busy = true
	# Ritorno: torna dov'era qualche secondo fa.
	if reaction.rewind_seconds > 0.0:
		_rewind(i, reaction.rewind_elite_seconds if elite else reaction.rewind_seconds, reaction.element_a.color)
	# Fermo immagine: fermo del tutto, senza danno.
	if reaction.freeze_seconds > 0.0:
		var seconds: float = reaction.freeze_elite_seconds if elite else reaction.freeze_seconds
		if seconds > 0.0:
			_freeze_left[i] = maxf(_freeze_left[i], seconds)
			_pin_left[i] = maxf(_pin_left[i], seconds)
			_knock[i] = Vector2.ZERO
			# Non attacca: lo stordito (si vede la sua tessera).
			_apply_statuses(i, 0.0, 0.0, seconds, true)
			_m34_busy = true
	# Proiettile vivo: scagliato via dal punto da cui veniva il colpo.
	if reaction.fling_distance > 0.0 and index != -1 and _freeze_left[i] <= 0.0:
		_fling(i, index, reaction)


# Oblio sul nemico i: conta stati e segno, li toglie, poi la vita massima.
func _oblivion(i: int, share: float) -> void:
	var count: int = 1  # il segno che l'ha fatto reagire (già consumato)
	var bits: int = _status[i] & TIMED_STATES
	while bits != 0:
		count += bits & 1
		bits >>= 1
	_status[i] &= ~TIMED_STATES
	_slow_left[i] = 0.0
	_stun_left[i] = 0.0
	_armor_left[i] = 0.0
	_burn_left[i] = 0.0
	_burn_steps[i] = 0
	_terror_left[i] = 0.0
	_unbalance_left[i] = 0.0
	_weaken_left[i] = 0.0
	_confuse_left[i] = 0.0
	_confuse_victim[i] = -1
	_charge_left[i] = 0.0
	_corrupt_left[i] = 0.0
	_mark[i] = 0
	_second_mark[i] = 0
	_second_shown[i] = 0
	_write_look(i)
	if share > 0.0:
		_apply_damage(i, _kind_max_hp[_type[i]] * share * count, 0, false, 1.0, false)


# Ritorno: il nemico i torna dove stava seconds secondi di gioco fa.
func _rewind(i: int, seconds: float, color: Color) -> void:
	# Chi è inchiodato (tagliola, Fermo immagine) resta dov'è: niente lo sposta.
	# Passo M33a: anche chi è albero, sospeso o saldato in un blocco.
	if _history_slots < 2 or seconds <= 0.0 or _is_defeated_elite(i) or _pin_left[i] > 0.0 or _m33a_held_in_place(i):
		return
	var steps: int = clampi(roundi(seconds / HISTORY_STEP), 1, _history_slots - 1)
	var slot: int = posmod(_history_head - steps, _history_slots)
	var back: Vector2 = _history[slot * _history_capacity + i]
	back = _kept_free(back, _radius[i], _floats(i) and _state[i] != STATE_DOWNED)
	_m34_shows.append([SHOW_REWINDS, _pos[i], back, _radius[i], color])
	_pos[i] = back
	_vel[i] = Vector2.ZERO
	_knock[i] = Vector2.ZERO


# Proiettile vivo: il nemico i parte in volo (la spinta che c'è già per chi
# viene respinto, lunga quanto il lancio).
func _fling(i: int, index: int, reaction: ReactionData) -> void:
	var distance: float = reaction.fling_elite_distance if _elite_id[i] >= 0 else reaction.fling_distance
	if distance <= 0.0 or _pin_left[i] > 0.0 or _m33a_held_in_place(i):
		return
	var away: Vector2 = _pos[i] - _m34_origin
	if away.length_squared() < 0.0001:
		away = _pos[i] - _tamer_pos
	var direction: Vector2 = away.normalized() if away.length_squared() > 0.0001 else Vector2.UP
	_knock[i] = direction * distance
	_fling_next += 1
	_fling_reaction[i] = index + 1
	_react_power[i] = reaction.strength
	_fling_source[i] = _hit_source
	_fling_serial[i] = _fling_next
	_fling_hit[i] = _fling_next  # non travolge sé stesso
	_fling_tamer[i] = 0
	_m34_busy = true
	_m34_shows.append([SHOW_FLINGS, _pos[i], _pos[i] + direction * distance, _radius[i] * 2.0, reaction.element_a.color])


# A ogni frame, prima del resto: le istantanee per Ritorno, i tempi di Fermo
# immagine e Spolpato, i voli di Proiettile vivo, le esplosioni di Mutazione,
# e quello da mostrare.
func _update_m34(sim_delta: float) -> void:
	if _history_slots > 0:
		_history_clock += sim_delta
		while _history_clock >= HISTORY_STEP:
			_history_clock -= HISTORY_STEP
			_history_head = (_history_head + 1) % _history_slots
			var base: int = _history_head * _history_capacity
			for i: int in _count:
				_history[base + i] = _pos[i]
	if _m34_busy:
		_m34_busy = false
		for i: int in _count:
			if _freeze_left[i] > 0.0:
				_freeze_left[i] = maxf(_freeze_left[i] - sim_delta, 0.0)
				_m34_busy = true
			if _flay_left[i] > 0.0:
				_flay_left[i] = maxf(_flay_left[i] - sim_delta, 0.0)
				_m34_busy = true
			if _fling_reaction[i] > 0:
				if _hp[i] <= 0.0 or _knock[i] == Vector2.ZERO:
					_fling_reaction[i] = 0
				else:
					_fling_step(i)
					_m34_busy = true
		if not _bursts.is_empty():
			_flush_bursts()
	if _m34_shows.is_empty():
		return
	# Un segnale per tipo, con tutti i punti insieme.
	for kind: int in [SHOW_FLINGS, SHOW_REWINDS]:
		var from: PackedVector2Array = PackedVector2Array()
		var to: PackedVector2Array = PackedVector2Array()
		var size: float = 0.0
		var color: Color = Color.WHITE
		for show: Array in _m34_shows:
			if show[0] == kind:
				from.append(show[1])
				to.append(show[2])
				size = maxf(size, show[3])
				color = show[4]
		if not from.is_empty():
			reaction_shown.emit(kind, from, to, size, color)
	_m34_shows.clear()


# Proiettile vivo in volo: travolge chi tocca (una volta per lancio; non chi
# vola anche lui) e, se passa sul domatore, colpisce anche lui.
func _fling_step(i: int) -> void:
	var reaction: ReactionData = _reactions[_fling_reaction[i] - 1]
	var p: Vector2 = _pos[i]
	var r: float = _radius[i]
	var serial: int = _fling_serial[i]
	var direction: Vector2 = _knock[i].normalized()
	var head: PackedInt32Array = _grid.head
	var next: PackedInt32Array = _grid.next
	var cols: int = _grid.cols
	var cell: int = _grid.cell_of(p)
	_set_hitter(_fling_source[i], null)
	_hit_cause = KILL_REACTION
	for row: int in range(-1, 2):
		for col: int in range(-1, 2):
			var j: int = head[cell + row * cols + col]
			while j != -1:
				# Chi vola a sua volta è un proiettile, non uno da travolgere.
				if j < _count and j != i and _hp[j] > 0.0 and _fling_hit[j] != serial and _fling_reaction[j] == 0 and not _is_defeated_elite(j):
					var reach: float = r + _radius[j]
					var rel: Vector2 = _pos[j] - p
					if rel.length_squared() <= reach * reach:
						_fling_hit[j] = serial
						if reaction.fling_damage > 0.0:
							_apply_damage(j, reaction.fling_damage * _react_power[i], 0, false, 1.0, false)
						if _hp[j] > 0.0 and reaction.fling_push > 0.0 and _pin_left[j] <= 0.0:
							var side: Vector2 = direction.orthogonal()
							if rel.dot(side) < 0.0:
								side = -side
							_knock[j] = side * reaction.fling_push * _knock_taken(j)
				j = next[j]
	_hit_cause = KILL_HIT
	if _fling_tamer[i] == 0 and reaction.fling_tamer_damage > 0.0:
		var touch: float = r + tamer_data.radius + CONTACT_TOLERANCE
		if p.distance_squared_to(_tamer_pos) <= touch * touch:
			_fling_tamer[i] = 1
			tamer_hit.emit(reaction.fling_tamer_damage)


# Mutazione: chi è morto mutato esplode; i nemici attorno perdono una parte
# della loro vita massima. Chi muore mutato per lo scoppio esplode a sua volta.
func _flush_bursts() -> void:
	var points: PackedVector2Array = PackedVector2Array()
	var shown_radius: float = 0.0
	var color: Color = Color.WHITE
	var done: int = 0
	while done < _bursts.size():
		var burst: Array = _bursts[done]
		done += 1
		var center: Vector2 = burst[0]
		var reaction: ReactionData = _reactions[burst[1]]
		var radius: float = reaction.mutation_burst_radius
		points.append(center)
		shown_radius = maxf(shown_radius, radius)
		color = reaction.element_a.color
		_set_hitter(burst[2], null)
		_hit_cause = KILL_REACTION
		for j: int in _count:
			if _hp[j] <= 0.0:
				continue
			var reach: float = radius + _radius[j]
			if _pos[j].distance_squared_to(center) > reach * reach:
				continue
			var share: float = (reaction.mutation_burst_elite_max_hp_share if _elite_id[j] >= 0 else reaction.mutation_burst_max_hp_share) * float(burst[3])
			if share > 0.0:
				_apply_damage(j, _kind_max_hp[_type[j]] * share, 0, false, 1.0, false)
		_hit_cause = KILL_HIT
	_bursts.clear()
	_flush_discharges()
	reaction_shown.emit(SHOW_BURSTS, points, PackedVector2Array(), shown_radius, color)


## Fermo immagine, Spolpato, Mutazione e Proiettile vivo sul nemico i, per le
## scene di prova (lettura sola, nessun sistema la usa).
func corruption_state_of(i: int) -> Dictionary:
	if i < 0 or i >= _count:
		return {}
	return {"frozen": _freeze_left[i], "flayed": _flay_left[i], "mutated": _mutated[i] > 0, "flying": _fling_reaction[i] > 0, "grown": _grown(i)}


# --- Passo M33b: le reazioni che passano da altri sistemi ---------------------

## Vampata e Risacca: la reazione ha bisogno dell'area del colpo di lancio che
## l'ha fatta scattare (forma, misure come area_damage_requested, e il colpo,
## col suo danno, autore e tecnica). Lo riceve il combattimento, che la rifà
## più grande subito (Vampata) o uguale un attimo dopo (Risacca). Arriva alla
## fine del colpo, una volta per reazione e per colpo.
signal reaction_area_echoed(reaction: ReactionData, shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo)
## Calamita: a ogni frame, finché c'è almeno un nemico-magnete (e una volta
## con elenchi vuoti quando non ce n'è più): dove sono (x = X, y = Z), entro
## che raggio attirano i proiettili e di quanti gradi al secondo di gioco li
## fanno girare al massimo. Lo riceve il sistema Proiettili.
signal magnets_changed(positions: PackedVector2Array, radii: PackedFloat32Array, turn_degrees: PackedFloat32Array)
## Uno stato è passato da un nemico caduto a uno vicino (Stuzzica): da dove a dove.
signal state_passed(from: Vector2, to: Vector2, color: Color)

# Calamita: per quanti secondi di gioco ancora il nemico è un magnete, e con
# quali numeri (raggio e quanto fa girare, dalla reazione che l'ha fatto).
var _magnet_left: PackedFloat32Array = PackedFloat32Array()
var _magnet_radius: PackedFloat32Array = PackedFloat32Array()
var _magnet_turn: PackedFloat32Array = PackedFloat32Array()
# Se nell'ultimo frame c'era almeno un magnete (per mandare una volta gli
# elenchi vuoti quando finiscono).
var _magnets_on: bool = false


func _resize_m33b(capacity: int) -> void:
	_magnet_left.resize(capacity)
	_magnet_radius.resize(capacity)
	_magnet_turn.resize(capacity)


func _copy_m33b(i: int, from: int) -> void:
	_magnet_left[i] = _magnet_left[from]
	_magnet_radius[i] = _magnet_radius[from]
	_magnet_turn[i] = _magnet_turn[from]


# Vampata e Risacca: avvisa il combattimento con l'area di questo colpo, per
# ogni reazione che ne ha bisogno (reacting: indice della reazione -> chi ha
# reagito, come in on_area_damage_requested).
func _echo_reactions(reacting: Dictionary, shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo) -> void:
	for key: int in reacting:
		var reaction: ReactionData = _reactions[key]
		if reaction.blaze_area_bonus > 0.0 or reaction.echo_delay_seconds > 0.0:
			reaction_area_echoed.emit(reaction, shape, a, b, size, attack)


# Calamita: chi ha reagito (ancora vivo) diventa un magnete.
func _magnetize(reaction: ReactionData, who: Array) -> void:
	if reaction.magnet_seconds <= 0.0 or reaction.magnet_radius <= 0.0:
		return
	for i: int in who:
		if _hp[i] > 0.0:
			_magnet_left[i] = maxf(_magnet_left[i], reaction.magnet_seconds)
			_magnet_radius[i] = reaction.magnet_radius
			_magnet_turn[i] = reaction.magnet_turn_degrees
			_magnets_on = true


# Calamita: il tempo dei magneti scorre col tempo di gioco; a ogni frame i
# proiettili sanno dove sono (un magnete morto smette subito).
func _update_magnets(sim_delta: float) -> void:
	if not _magnets_on:
		return
	var positions: PackedVector2Array = PackedVector2Array()
	var radii: PackedFloat32Array = PackedFloat32Array()
	var turns: PackedFloat32Array = PackedFloat32Array()
	for i: int in _count:
		if _magnet_left[i] <= 0.0:
			continue
		_magnet_left[i] -= sim_delta
		if _hp[i] <= 0.0 or _magnet_left[i] <= 0.0:
			_magnet_left[i] = 0.0
			continue
		positions.append(_pos[i])
		radii.append(_magnet_radius[i])
		turns.append(_magnet_turn[i])
	_magnets_on = not positions.is_empty()
	magnets_changed.emit(positions, radii, turns)


## Quanti secondi di gioco resta magnete il nemico i (0 = non lo è), per le
## scene di prova: lettura sola, nessun sistema la usa.
func magnet_left_of(i: int) -> float:
	return _magnet_left[i] if i >= 0 and i < _count else 0.0
