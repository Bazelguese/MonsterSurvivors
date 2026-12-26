# Monster Survivors e i suoi concorrenti

Dec 5, 2026 · analisi scritta da Claude per @Davide

Un confronto tra il nostro gioco e i giochi simili: cosa fanno bene gli altri, dove siamo forti noi, dove siamo deboli, e quali decisioni servono prima della pagina Steam e della demo. **Questo documento non cambia il design**: le proposte sono domande per Davide, raccolte in fondo.

**Come è stato fatto.** Il 2026-12-05 cinque ricerche in parallelo hanno coperto: i survivors-like classici, i survivors con creature (i concorrenti diretti), i monster taming, i giochi d'azione con pausa tattica e il mercato. Ogni dato ha la sua fonte, elencata in fondo. Le cose che le ricerche non hanno potuto confermare sono scritte come **non verificato**. Le pagine Steam dei concorrenti più vicini le ha riaperte un secondo controllo, e i dati tornano. Il nostro gioco l'ho valutato com'è oggi, cioè dopo la prova generale del passo M35, non solo com'è scritto in `DESIGN.md`.

**Limiti.** Reddit, SteamDB, Gamalytic e VG Insights non erano raggiungibili. Le stime di vendita vengono quindi da Raijin, Games-Stats e SteamSpy, che lavorano sul numero di recensioni: possono sbagliare di 2-3 volte e di solito sbagliano per difetto. Le pagine Steam mostrano di base le recensioni **in inglese**: dove c'è anche il totale in tutte le lingue lo dico. Le posizioni sulla "mappa" della sezione 3 sono un mio giudizio fatto sulle descrizioni dei giochi, non un dato.

---

## 1. In breve

1. **Il nostro gancio non lo ha nessun altro.** Nessuna delle ricerche ha trovato un survivors-like che metta insieme tutto questo: rallentare il tempo, mirare le tecniche di una squadra di mostri, metterle in coda, pagarle con una barra che si ricarica mandando a terra i nemici, farle partire con un cut-in alla Persona. Non ha trovato nemmeno debolezze che mandano a terra né reazioni tra elementi dentro un survivors. I due giochi più vicini sono **Hear My Cult** (rallenta il tempo e comanda servitori con 6 elementi; non è ancora uscito) ed **Engagement** (pausa tattica con navi alleate, 91% di recensioni positive).
2. **Il gancio risponde alle critiche che i giocatori fanno ai survivors con creature.** Le critiche più ripetute sono tre: le creature sono solo "slot arma" senza personalità, lo schermo è illeggibile, gli alleati non si controllano. Il concorrente più grande, **Temtem: Swarm**, viene criticato per la poca profondità e la poca sfida. Il Focus, le zone attorno al domatore e le mosse firma vanno proprio contro questi difetti.
3. **Prima di tutto c'è un problema di nome: "Monster Survivors" è già usato.** Su Steam c'è un gioco con questo nome di Hard Shark Games, in uscita il 2 marzo 2027; altri due giochi con lo stesso nome sono su Xbox e PlayStation. Va scelto un altro titolo prima della pagina Steam.
4. **La leggibilità è il rischio numero uno.** Mostri alleati e orda sono le stesse creature, ci sono gli effetti a volume, e in Focus i numeri dei colpi vicini alla camera diventano enormi (è già nel diario, passo M35). È la critica che i giocatori fanno ai seguaci di Warhammer Survivors, a Wildkeepers Rising, a Luminas e a Shard Squad.
5. **Troppi sistemi tutti insieme sono il secondo rischio.** Il nostro gioco ha 8 elementi, 28 reazioni, stati, 4 mosse per mostro, passive, carte, evoluzioni, 3 classi e il patto. Il genere si regge invece su "un solo comando, tante scelte piccole". I giocatori criticano Soulstone Survivors, Monster Sanctuary, Siralim e Aethermancer quando "serve la wiki" per capirli. Halls of Torment e Brotato dimostrano che la profondità piace se arriva un pezzo alla volta e si legge bene.
6. **Cut-in e raffica: il rischio che stanchino.** Dai numeri dei nostri file, una raffica di 3 tecniche dura **circa 4-5 secondi veri**. Nella prova generale la partita automatica A ha fatto 77 Focus. Chi ha messo sequenze cinematografiche lunghe e ripetute (la Chain Attack di Xenoblade 3, le kill cam di Fallout) ha visto i giocatori cercare modi per saltarle. Fire Emblem lascia accelerare, saltare o spegnere le animazioni.
7. **L'arte fatta con l'AI pesa più qui che in altri generi.** Nei giochi di creature il disegno dei mostri è il motivo principale per cui la gente compra e si affeziona. Steam obbliga a dichiarare gli sprite fatti con Midjourney. Su Steam i giochi con la dichiarazione AI hanno in media recensioni più basse (76,4% contro 81,5%) e circa metà delle probabilità di arrivare a 100 recensioni. Uno studio dice che lo svantaggio cala molto se la pagina Steam esce presto ed è curata.
8. **Il mercato è affollato ma premia chi emerge.** Le pagine Steam col tag Bullet Heaven sono 1.916, di cui 329 usciti nel 2026 fino a settembre. Al Next Fest di ottobre 2026 c'erano 7.319 demo. Però il 13,1% dei bullet heaven arriva a 1.000 recensioni, contro il 4,2% di tutto Steam (dato gonfiato, sezione 8). Zukowski: "si giocano, non si aspettano". Contano più demo e streamer che le wishlist raccolte prima dell'uscita.
9. **Prezzo: tra 5,99 e 9,99 $.** Sotto i 5 $ le probabilità di successo calano. La partita da 10 minuti con il boss è nella fascia di Megabonk, il successo del 2025.

---

## 2. Due avvisi da leggere subito

### Il nome è già preso

| Dove | Gioco | Chi | Stato |
| --- | --- | --- | --- |
| Steam | [Monster Survivors](https://store.steampowered.com/app/5215180/Monster_Survivors/) | Hard Shark Games | Accesso anticipato previsto per il 2 marzo 2027. Survivors in 2D senza creature da collezionare (verificato due volte il 2026-12-05) |
| Xbox | [Monster Survivors](https://www.xbox.com/games/store/Monster-Survivors/9MW3VL2QPNRW) | VOODOO / QubicGames | Uscito il 24-10-2025, 4,99 $ |
| PlayStation | [Monster Survivors](https://store.playstation.com/en-ca/concept/10014859) | Two Llamas s.r.o. secondo i risultati di ricerca (pagina non aperta) | Uscito |

Nomi vicini: [Tamer Survivors](https://store.steampowered.com/app/5237210/Tamer_Survivors/) (esce il 17-12-2026) e [Beast Survivor](https://store.steampowered.com/app/5081600/Beast_Survivor/) (in accesso anticipato). Anche "Survivors" nel titolo è ormai molto comune.

### L'arte fatta con l'AI

- **Regola di Steam** ([questionario dei contenuti](https://partner.steamgames.com/doc/gettingstarted/contentsurvey), riscritto a gennaio 2026): vanno dichiarati i contenuti fatti con l'AI che il giocatore vede o sente. Gli sprite dei mostri fatti con Midjourney rientrano, quindi vanno dichiarati (è già scritto in `DESIGN.md`). Effetti, suoni e musica fatti dal codice non rientrano, e nemmeno il codice scritto con l'aiuto dell'AI. È una lettura delle regole, non un parere legale.
- **Cosa dicono i dati:**
  - [Sulka Haro](https://fragwyz.substack.com/p/half-of-new-steam-games-now-disclose), censimento di 65.287 giochi: a ottobre 2026 circa il 51% dei giochi nuovi dichiara l'AI. Questi giochi hanno in media il 76,4% di recensioni positive (81,5% gli altri) e circa 0,55 volte le probabilità di arrivare a 100 recensioni. I giochi che hanno successo tolgono più spesso la dichiarazione.
  - [Game Oracle, Ross Burton, 18-11-2026](https://automaton-media.com/articles/newsjp/20261120-480176/): circa il 50% di recensioni in meno per il gioco tipico che dichiara l'AI. Se si tiene conto di quanto è stato preparato il lancio (pagina pubblicata 167 giorni prima dell'uscita invece di 52, più follower), lo svantaggio scende al **16%**. È una correlazione, non una causa.
  - [Sondaggio GameDiscoverCo](https://www.gamesradar.com/games/survey-finds-only-31-percent-of-steam-users-have-a-problem-with-ai-in-games-with-43-percent-totally-fine-with-it/), circa 3.800 giocatori Steam (giugno-luglio 2026): il 43% non ha problemi con l'AI, il 31% la vede male, circa l'8% non comprerebbe mai un gioco con l'AI.
- **Casi:** Jurassic World Evolution 3 ha tolto i ritratti fatti con l'AI dopo le proteste. Clair Obscur ha perso un premio degli Indie Game Awards per alcune texture fatte con l'AI. Al Next Fest di febbraio 2026 molti giocatori dicevano di saltare le demo con copertina fatta con l'AI ([Kotaku](https://kotaku.com/steam-next-fest-feb-2026-gen-ai-art-demos-2000673280)). In senso opposto: Slotbound ha incassato 1,33 milioni di dollari nella prima settimana pur dichiarando l'AI per parte della grafica ([Inven Global](https://www.invenglobal.com/articles/29038/slotbound-sold-200000-copies-made-solo-by-first-time-developer)).
- **Diritto d'autore:** negli USA un'opera fatta solo dall'AI non si può proteggere (caso Thaler, la Corte Suprema ha rifiutato di riesaminarlo il 2-3-2026, [Mayer Brown](https://www.mayerbrown.com/en/insights/publications/2026/03/supreme-court-denies-review-in-ai-authorship-case)). Se qualcuno copiasse i nostri mostri, difenderli potrebbe essere difficile; quanto conti il lavoro fatto a mano sopra le immagini resta incerto.
- **Mostri:** nessuna ricerca ha trovato un gioco di mostri con creature dichiarate fatte con l'AI e una reazione misurabile del pubblico. Aniimo ha avuto una polemica solo per alcune pubblicità e si è scusato.

---

## 3. La mappa: dove sta il nostro gioco

Due domande per ogni gioco. **Quanto si comandano le creature?** (da "combattono da sole" a "le comandi tu, con una pausa tattica".) **Quanto sono profonde le creature?** (da "sono armi" a "mostri con un'identità, che crescono ed evolvono".) Le posizioni sono un mio giudizio, fatto sulle descrizioni trovate dalle ricerche.

| Gioco | Comando delle creature (0-10) | Profondità delle creature (0-10) | Perché |
| --- | --- | --- | --- |
| **Il nostro gioco** | 8 | 8 | Focus con mira e coda; 8 linee a 3 stadi, mosse firma, passive, livello per mostro |
| Hear My Cult | 8 | 4 | Rallenta il tempo e comanda i servitori come in uno strategico; 6 elementi; non si sa se le creature evolvono |
| Engagement | 9 | 3 | Pausa tattica; le navi di scorta salgono di grado e si fondono, ma non sono creature |
| Luminas: Parasite Reign | 4 | 7 | 3 creature, se ne guida una; evolvono durante la run, 64 incantesimi di squadra |
| AutoBeast Survivors | 3 | 6 | Si usano le abilità del capo; le bestie si fondono e salgono di stella; elementi |
| Beast Survivor | 2 | 6 | Si cattura con la sfera, 5 forme evolutive durante la run |
| Temtem: Swarm | 2 | 6 | Un solo Tem che evolve; catturare gli altri sblocca tratti |
| Wildkeepers Rising | 4 | 4 | Abilità dei guardiani attivate a mano, senza rallentare |
| Shard Squad | 2 | 5 | Le creature entrano in campo, usano l'abilità ed escono; 5 elementi |
| Necromarch | 1 | 4 | Domatore che si muove e basta, ruoli ad anelli, 3 stadi |
| Boneraiser Minions | 1 | 3 | Servitori automatici e fusioni |
| Be My Horde | 1 | 2 | Centinaia di servitori che non si controllano |
| Yet Another Zombie Survivors | 5 | 2 | Squadra di 3 con abilità attive; sono personaggi, non creature |
| Vampire Survivors, Brotato | 1 | 0 | Nessuna creatura: il riferimento del genere |

L'angolo in alto a destra (molto comando, creature profonde) è vuoto, a parte noi. Il gioco che ci si avvicina di più è Hear My Cult, ma da un'altra direzione: comanda un esercito come in uno strategico, non mira le tecniche di 3 mostri.

---

## 4. I survivors-like classici

Il genere da cui partiamo. Dati di Steam e Raijin al 2026-12-05; le vendite "dichiarate" sono dello sviluppatore, le "stime" di Raijin (solo copie Steam).

| Gioco | Uscita (accesso anticipato → 1.0) | Prezzo | Recensioni Steam, tutte le lingue | Vendite |
| --- | --- | --- | --- | --- |
| Vampire Survivors (poncle, 1 persona all'inizio) | 12/2021 → 10/2022 | 4,99 $ | 266.635, 98% | Dichiarati 27 milioni di giocatori su tutte le piattaforme (apr. 2026) |
| Brotato (Blobfish, 1 persona, Godot) | 9/2022 → 6/2023 | 4,99 $ | 120.028, 96% | Dichiarate più di 2 milioni di copie su Steam alla 1.0 |
| Megabonk (vedinad, 1 persona) | 9/2025, senza accesso anticipato | 9,99 $ | 107.215, 94% | Dichiarato 1 milione di copie in 2 settimane |
| Deep Rock Galactic: Survivor | 2/2024 → 9/2025 | 12,99 $ | 48.594, 86% | Dichiarato 1 milione nel primo mese |
| HoloCure | Steam 8/2023 | gratis | 40.893, 99% | non significative (gioco gratuito) |
| Halls of Torment | 5/2023 → 9/2024 | 6,66 $ | 31.978, 95% | Dichiarate più di 1 milione di copie su Steam |
| 20 Minutes Till Dawn | 6/2022 → 6/2023 | 4,99 $ | 29.196, 90% (ultimi 30 giorni in inglese: **67%, "Mixed"**) | Stima 744.000 |
| BALL x PIT (Devolver) | 10/2025 | 14,99 $ | 27.718, 95% | Dichiarato 1 milione al 2-12-2025 |
| Soulstone Survivors | 11/2022 → 6/2025 | 14,99 $ | 26.933, 91% | Dichiarato più di 1 milione in accesso anticipato |
| Death Must Die | 11/2023 → **ancora in accesso anticipato** | 6,99 $ | 21.809, 90% (ultimi 30 giorni: 73%) | Stima 559.000 |
| The Spell Brigade (co-op) | 9/2024 → 4/2026 | 12,99 $ | 17.130, 82% | Dichiarato più di 1 milione in accesso anticipato |
| Yet Another Zombie Survivors | 7/2023 → 8/2026 | 14,99 $ | 15.915, 92% | Stima 389.000 |
| Warhammer Survivors (con poncle) | 11/2026 | 7,99 $ | in inglese 3.985, 81% | troppo presto |

### Cosa fanno bene

- **Un solo comando, tante scelte piccole.** In Vampire Survivors ci si muove e basta; tutto il resto sono scelte di potenziamento ogni pochi secondi. Anche il 3D di Megabonk è stato lodato perché non ha alzato la soglia d'ingresso.
- **Partite brevi, a durata fissa.** Megabonk 10 minuti più il boss; Yet Another Zombie Survivors 20 minuti; Vampire Survivors e Halls of Torment 30 minuti.
- **Una crescita di potenza esplosiva, ma con tensione fino alla fine.** PC Gamer scrive che la fase finale di Vampire Survivors, quando si stravince, "can get boring". Deep Rock Galactic: Survivor (90 su PC Gamer) è lodato perché non si diventa mai il dio che pulisce lo schermo da fermo, ed élite e boss chiedono un approccio diverso.
- **Pause brevi e piene di scelte.** Il negozio fra le ondate di Brotato è amato. La base di BALL x PIT divide: alcuni critici la trovano "clunky".
- **Automatico, con la mira come opzione.** Brotato, Halls of Torment e BALL x PIT lasciano mirare a mano se si vuole, ed è il compromesso più apprezzato. 20 Minutes Till Dawn ha la mira manuale sempre, e oggi le sue recensioni recenti sono "Mixed". Soulstone Survivors: "tieni la mira automatica e scavalcala quando serve" (Playday); Vice lo preferisce a Vampire Survivors proprio per le abilità attive.
- **Un gancio "X ma Y" spiegabile in una frase.** Diablo più Vampire Survivors (Halls of Torment), Breakout più Vampire Survivors (BALL x PIT), Vampire Survivors in 3D (Megabonk), scavare il terreno (Deep Rock).
- **Prezzo basso.** Galante, il creatore di Vampire Survivors, usa il paragone con il biglietto del cinema.
- **Streamer e cast con personalità.** Vampire Survivors è esploso con i video di uno YouTuber. Megabonk è stato spinto da Northerlion e Vinesauce e da un devlog tenuto con costanza su Reddit. HoloCure è cresciuto con le streamer di Hololive.

### Critiche ricorrenti

- **Grind:** ripetere partite solo per sbloccare cose (Soulstone, Spell Brigade, Deep Rock in accesso anticipato, Halls of Torment).
- **Confusione visiva:** Soulstone non ha un'opzione per ridurre gli effetti. Per Warhammer Survivors PC Gamer scrive che i seguaci "make the game visually messy", al punto che a volte "it was impossible to see what was killing me". Yet Another Zombie Survivors: nel caos non si vedono i segnali di pericolo.
- **Troppe opzioni di potenziamento** (Soulstone, PlayStation Country).
- **Accesso anticipato che non finisce:** Death Must Die doveva starci "circa un anno", ci è da 3, e le recensioni recenti sono scese.
- **Grafica "senza personalità"** (Death Must Die).
- **Cloni:** chi cambia solo la grafica viene riconosciuto e ignorato (post-mortem di Vital Shell su How To Market A Game).

### Cosa ci insegnano

- La squadra ha un precedente lodato: Yet Another Zombie Survivors, 3 personaggi con abilità attive, "more active than others in the genre". Il loro dilemma "reclutare o no un compagno per non diluire i potenziamenti" è molto vicino al nostro patto.
- Brotato e Vital Shell sono fatti con Godot: il motore regge un successo.

---

## 5. I concorrenti diretti: survivors con creature

Il 2026-12-05 su Steam l'incrocio dei tag "Bullet Heaven" e "Creature Collector" dà **44 risultati contando le demo**, **27 contando solo i giochi** (le due ricerche hanno contato in modo diverso; i due numeri tornano). Quasi tutti sono usciti o sono stati annunciati tra il 2025 e il 2026, e quasi tutti sono piccoli: sotto le 600 recensioni e sotto i 100.000 $ stimati.

| Gioco | Stato | Prezzo | Recensioni Steam in inglese | Come funzionano le creature |
| --- | --- | --- | --- | --- |
| [Temtem: Swarm](https://store.steampowered.com/app/2510960/Temtem_Swarm/) (Crema, con il marchio Temtem) | 1.0 il 2-4-2026 | 12,99 $ | 1.239, 77% | Un solo Tem, che evolve durante la run; catturare gli altri sblocca tratti e ultimate. Co-op fino a 3. Dichiarate più di 100.000 copie a marzo 2025 |
| [Shard Squad](https://store.steampowered.com/app/3363560/Shard_Squad/) | 11/2025 | 6,99 $ | 538, 83% | Si guida una creatura; gli Shard reclutati entrano in campo, usano l'abilità ed escono. 5 elementi. Stima ~14.000 copie |
| [Flock of the Seraphim](https://store.steampowered.com/app/4290680/Flock_of_the_Seraphim/) | 8/2026 | 9,99 $ | 209, 83% | Angeli che sparano da soli. Critica: "sono solo slot arma" |
| [Wildkeepers Rising](https://store.steampowered.com/app/2995560/Wildkeepers_Rising/) | 1.0 il 23-10-2025 | 9,99 $ | 116, 76% | Fino a 4 guardiani, abilità attivate a mano. Critiche: poca profondità, alleati e nemici si confondono |
| [Luminas: Parasite Reign](https://store.steampowered.com/app/3724100/Luminas_Parasite_Reign/) (3 persone) | Accesso anticipato dal 24-7-2026 | 7,99 $ | 5 | **3 creature scelte fra 8**, se ne guida una; **evolvono durante la run**; combo fra coppie. Critica: con tre personaggi lo schermo è difficile da seguire |
| [Necromarch](https://store.steampowered.com/app/5281600/Necromarch/) | 19-11-2026 | 4,99 $ | nessuna | Il negromante **si muove ed evoca e basta**; non-morti ad anelli attorno a lui; 3 ruoli fra 6 linee, 3 stadi |
| [AutoBeast Survivors](https://store.steampowered.com/app/5183810/) (1 persona) | Demo dal 4-12-2026 | non indicato | demo | Bestie comprate a ogni level-up, 3 uguali salgono di stella, due a 3 stelle si fondono; elementi |
| [Beast Survivor](https://store.steampowered.com/app/5081600/Beast_Survivor/) | Accesso anticipato dal 5-10-2026 | 4,99 $ | 1 | Si catturano bestie con una sfera durante la run; 5 forme evolutive |
| [Tamer Survivors](https://store.steampowered.com/app/5237210/Tamer_Survivors/) | **Esce il 17-12-2026** | non indicato | demo 11, 100% | "Become a Tamer": compagni animali con un'abilità ciascuno, da combinare e potenziare |
| [Hear My Cult](https://store.steampowered.com/app/2509380/Hear_My_Cult/) | "Coming soon", demo dal 29-1-2026 | non indicato | demo 13, 100% | "You can slow down the time at any moment" (pagina Steam); comanda servitori come in uno strategico; 6 elementi; carte; dark fantasy |

**Il genere "alleati", vicino ma diverso:** [Boneraiser Minions](https://store.steampowered.com/app/1944570/Boneraiser_Minions/) (4,99 $, 96% di 4.035) è il successo di riferimento. [Be My Horde](https://store.steampowered.com/app/2499520/Be_My_Horde/) (83% di 1.454, ma 67% negli ultimi 30 giorni) è criticato perché i servitori non si controllano e restano ammassati. [Engagement](https://store.steampowered.com/app/5195200/Engagement/) (8,99 $, 91% di 269) ha una pausa tattica per decidere le formazioni e i bersagli delle navi alleate.

**I due riferimenti dei nostri documenti** non sono survivors. [Legionbound](https://store.steampowered.com/app/4283360/Legionbound/) (83% di 718) è un autobattler a squadre in pixel art. [Batomon Showdown](https://store.steampowered.com/app/4557380/Batomon_Showdown/) (14,99 $, 93% di 1.620, stima ~53.000 copie) è un autobattler PvP di creature: il più redditizio fra i giochi di creature indie non su licenza trovati. Aveva una demo giocabile nel browser e un bundle con Backpack Battles.

### Le critiche che tornano in quasi tutti

1. **Le creature sono "slot arma" senza identità** (Flock; Temtem: Swarm "poco sfruttato", con solo 13 Tem giocabili; Wildkeepers: "armi personalizzate più che mostri").
2. **Lo schermo è illeggibile, alleati e nemici si confondono** (Wildkeepers, Luminas, Shard Squad).
3. **L'intelligenza degli alleati non si controlla** (Be My Horde).
4. **Ripetitività, grind, pochi contenuti.**

I punti 1-3 sono proprio quelli a cui rispondono il Focus, le zone e le mosse firma. Il punto 2 però è anche un nostro rischio.

### Cosa non è unico come pensavamo

- **Reclutare nemici durante la run:** c'è in Beast Survivor (sfera), Mythia Wild Bonds (legame con l'anima) e Be My Horde (resurrezione). Il nostro patto si distingue per il costo e perché sostituisce un membro della squadra.
- **Evoluzione durante la run:** c'è in Luminas, Beast Survivor, Temtem: Swarm, Necromarch e Shard Squad.
- **Domatore che si muove e basta:** c'è in Necromarch e AutoBeast.

---

## 6. I monster taming

Da qui vengono le nostre creature, i tipi e le evoluzioni. Recensioni Steam in inglese lette il 2026-12-05; prezzo di listino in dollari.

| Gioco | Uscita | Prezzo | Recensioni | Vendite |
| --- | --- | --- | --- | --- |
| [Aethermancer](https://store.steampowered.com/app/2288470/Aethermancer/) (moi rai games) | Accesso anticipato dal 23-9-2025 | 25,99 $ | 1.721, 93% | **Più di 275.000 wishlist** all'apertura (dichiarato). Stima ~88.000 copie |
| [Cassette Beasts](https://store.steampowered.com/app/1321440/Cassette_Beasts/) (Bytten, 2 persone, Godot) | 4/2023 | 19,99 $ | 6.366, 95% | **Dichiarate più di 1,1 milioni di copie** su tutte le piattaforme (nov. 2025) |
| [Monster Sanctuary](https://store.steampowered.com/app/814370/Monster_Sanctuary/) (moi rai games) | 12/2020 | 29,99 $ (prezzo controllato sulle API di Steam) | 5.049, 92% | Stime discordi: ~254.000 o ~425.000 |
| [Coromon](https://store.steampowered.com/app/1218210/Coromon/) (TRAGsoft) | 3/2022 | 19,99 $ | 3.255, 86% | Dichiarate più di 100.000 copie su PC a luglio 2022 |
| [Temtem](https://store.steampowered.com/app/745920/Temtem/) (Crema) | 1.0 9/2022 | 44,99 $ | 17.987, 82% (ultimi 30 giorni: 56%) | Dichiarate 500.000 copie nel 2020 |
| [Siralim Ultimate](https://store.steampowered.com/app/1289810/Siralim_Ultimate/) (Thylacine) | 12/2021 | 19,99 $ | 1.714, 93% | Stima ~62.800 copie |
| [Voidling Bound](https://store.steampowered.com/app/2004680/Voidling_Bound/) | 6/2026 | 24,99 $ | 2.370, 93% | Stima ~187.000 copie |

Coromon: Rogue Planet era annunciato per il 2025: oggi su Steam è ancora "Coming soon", senza data. Cassette Beasts 2002 è stato annunciato a giugno 2026.

### Cosa fanno bene

- **Aethermancer: la crescita si sceglie a ogni livello.** Il mostro impara una tecnica o un tratto da un insieme che dipende dalle scelte di prima e dai compagni di squadra: è la stessa idea delle nostre carte. Ogni run cambia grazie alle scelte offerte. I disegni dei mostri sono lodati. Una curiosità: in Aethermancer gli elementi **non** hanno debolezze, decidono solo quali tecniche si imparano.
- **Cassette Beasts: la "chimica dei tipi".** Un colpo con vantaggio di tipo, oltre a fare più danno, mette uno stato o **cambia il tipo** del bersaglio. È molto vicino al nostro "debolezza = a terra" più le reazioni.
- **Monster Sanctuary: squadre costruite sulle sinergie**, dove l'ordine degli attacchi conta. Come la nostra coda.
- **L'affetto nasce dal legame:** in Monster Sanctuary i giocatori restano per i "compagni preferiti"; in Aethermancer un mostro che muore rinasce tenendo la sua identità. Per noi parlano a favore l'evoluzione durante la run e gli élite che tornano carini col patto.

### Critiche ricorrenti

- **"Serve la wiki":** mancano informazioni nel gioco (Aethermancer), personalizzazione "overwhelming" per chi inizia (Monster Sanctuary), barriera d'ingresso ripida (Siralim).
- **Le fusioni di Cassette Beasts sono belle ma deludenti nell'effetto:** sommano solo statistiche e mosse (TheGamer, Nintendo Life). Le reazioni devono cambiare la scena, non solo i numeri.
- **Poche creature, o poco varie:** Coromon ("lack of diversity"), Voidling Bound (specie limitate), Temtem: Swarm (13 Tem).
- **Etichetta di "clone di Pokémon":** a Coromon è rimasta.
- **Animazioni dei colpi più povere dei disegni** (Aethermancer, Impulse Gamer).

### Pokémon, Palworld e i rischi legali

- Nintendo ha fatto causa a Palworld (19-9-2024) su 3 brevetti giapponesi: lanciare un oggetto per catturare una creatura, cattura in campo aperto, cavalcare le creature tra terra, aria e acqua. Pocketpair ha cambiato il gioco. A marzo 2026 l'ufficio brevetti USA ha respinto, in modo non definitivo, il brevetto sull'evocare creature per combattere. **L'esito della causa non è verificato.**
- Pickmos è stato tolto da Steam ad aprile 2026 per aver copiato Pokémon, Palworld e creature disegnate dai fan.
- Per noi: il patto non è una cattura col lancio di un oggetto, ed è bene che resti così. Il controllo delle somiglianze di `DESIGN.md` va tenuto stretto, perché Midjourney può avvicinarsi a creature esistenti senza volerlo (è già successo con la medusa, `AMBIENTAZIONE.md`, lezione 6).

---

## 7. I giochi con pausa tattica: cosa insegnano al Focus

Il Focus prende la mira di **Persona 5 Strikers** e il rallentamento di **The Bureau**. Ecco cosa dicono critica e sviluppatori di questi e di altri giochi simili.

| Gioco | Come funziona | Cosa piace | Cosa non va |
| --- | --- | --- | --- |
| Persona 5 Strikers | Tenendo R1 il tempo si ferma; si sposta l'area dell'abilità; la debolezza svuota una barra e manda a terra; All-Out con un solo nemico a terra | 50 nemici spazzati via "in tre secondi e tre pressioni di tasto" (Kotaku) | Combattimento ripetitivo, risorse che finiscono presto. Nessuna critica specifica alla pausa |
| The Bureau | Ruota che rallenta (non ferma), ordini in coda a 3 agenti, che possono essere colpiti mentre decidi | Le combo hanno "un effetto soddisfacente" | **Agenti che "da soli non fanno molto"**: "passerai molto più tempo a dare ordini" (Kotaku) |
| Final Fantasy VII Remake/Rebirth | Il tempo rallenta "quasi fino a fermarsi"; barra ATB; Stagger come finestra d'attacco | Al GDC 2025 Teruki Endo ha descritto tre momenti: preparazione, piano a medio termine, tempo reale | Endo: un nemico non deve potersi battere **solo con la preparazione**; a un certo punto la barra si riempiva "troppo facilmente" |
| Mass Effect | Ruota che ferma il tempo, un potere per compagno | Profondità tattica | Andromeda l'ha tolta: "rallentava il combattimento, era un'interruzione" (dalla stampa, non verificato sull'originale) |
| Fallout 4 (V.A.T.S.) | Passato dalla pausa al rallentamento, percentuali che cambiano dal vivo | "Conta il momento in cui metti in coda il colpo" (Todd Howard) | I giocatori cercano modi per saltare la kill cam (mod) |
| Transistor (Turn()) | Si ferma il mondo, si pianifica con una barra, poi si esegue tutto in un lampo; dopo, alcuni secondi vulnerabili | Danno previsto mentre si mette in coda; "quei pochi momenti vulnerabili bastano a farti pianificare con cura" | Un po' monotono verso la fine |
| Xenoblade (Break, Topple, Chain Attack) | Catena di stati con un colore ciascuno; il nemico a terra non agisce (5 s in Xenoblade 3) | La catena si legge grazie ai colori | La Chain Attack lunga e non interrompibile: "temevo di entrarci, pur sapendo quanto conveniva" (Hardcore Gamer) |
| Genshin Impact (reazioni) | Reazioni tra elementi | "Forse l'aspetto più soddisfacente" | Regole nascoste che i giocatori hanno dovuto scoprire da soli |
| Dragon Age: The Veilguard | Ruota che mette in pausa, oppure tasti rapidi | Le due strade insieme | La barra dell'Ultimate non si riempie negli scontri piccoli: l'evento grosso resta per i momenti importanti |

### Dieci principi pratici

1. **Il tempo che continua a scorrere è già un costo, e funziona** (The Bureau, Fallout 4). Il Focus al 10% è già fatto così.
2. **Il gioco senza Focus deve reggersi da solo** (The Bureau). Il Focus deve far fare ai mostri cose migliori, non rimediare a mostri inutili. Il modello è Soulstone: "automatico, e scavalca quando serve".
3. **Il Focus deve restare una scelta.** Greg Kasavin su Transistor: il gioco "non ti dice mai quando o come usarlo". Se diventa obbligatorio ogni 15 secondi nasce la "pausa sempre accesa" che Andromeda ha voluto togliere.
4. **Né l'orda né il Focus da soli devono bastare a vincere** (Endo, FF7).
5. **Pianificare con calma, eseguire in fretta.** La ricompensa è vedere il piano eseguito in pochi secondi (Persona 5 Strikers, Transistor). Una raffica lunga diventa un dovere (Xenoblade 3).
6. **Un'anteprima chiara.** Into the Breach: "sacrificheremmo idee belle per la chiarezza, ogni volta". La nostra anteprima "N colpiti · N a terra · N reazioni" va già in questa direzione.
7. **Un colore e un nome per ogni stato** (Xenoblade).
8. **"A terra" come finestra breve e chiara**, durante la quale il nemico non agisce (Xenoblade 3, FF7). Xenoblade aggiunge che mandare a terra un nemico ne ferma l'attacco caricato: potrebbe valere per gli élite (da decidere).
9. **La frequenza dell'evento grosso cresce con l'importanza del momento** (Veilguard, lo Showtime di Persona 5 Strikers "da tenere per i boss").
10. **La ricarica si tara con i dati, non a sensazione** (Endo). Il registro di playtest (`scripts/ui/playtest_log.gd`) è lo strumento giusto.

### Quanto dura la parte cinematografica del nostro Focus

Dai file di configurazione del gioco: cut-in di gruppo 1 s (`focus_cut_in.tres`, `group_seconds`); per ogni colpo una carica di 0,45 s (`time.tres`, `windup_seconds`) e un ralenti di 0,55 s (`hit_stop_seconds`); per il colpo finale 0,8 s (`finale_hit_stop_seconds`). Con 3 tecniche in coda sono **circa 4-5 secondi veri** a raffica, più il ritorno della camera. Nella partita automatica A della prova generale ci sono stati 77 Focus. Non tutti avevano 3 tecniche, quindi non si può moltiplicare con precisione: l'ordine di grandezza è di **qualche minuto di sequenze cinematografiche per partita**. Nessuna ricerca ha trovato dati su quanto i giocatori dei survivors-like tollerino interruzioni ripetute di questo tipo: **non verificato**.

---

## 8. Il mercato in numeri

### Quanto è affollato

- **Bullet Heaven** (il tag ufficiale di Steam esiste solo da maggio 2026, quindi i conteggi più vecchi sono incompleti): 17 uscite nel 2022, 37 nel 2023, 69 nel 2024, 103 nel 2025 e 329 nel 2026 fino a settembre ([Steam Page Analyzer](https://www.steampageanalyzer.com/niches/bullet-heaven), 27-9-2026). Il 5-12-2026 la ricerca di Steam dava 1.916 pagine col tag, tra uscite e in arrivo: erano 1.318 a fine settembre.
- **Creature Collector:** 552 uscite nel 2025 e 516 nel 2026 fino a settembre; 1.418 pagine in arrivo ([Steam Page Analyzer](https://www.steampageanalyzer.com/niches/creature-collector)).
- **Next Fest di ottobre 2026:** 7.319 demo (+67% rispetto a giugno). Il 10% migliore ha guadagnato circa 1.500 wishlist; la mediana su 7 giorni è stata di 60 wishlist ([GameDiscoverCo](https://gamedevreports.substack.com/p/gamediscoverco-results-of-the-october)).

### Come va chi esce

| Misura (giochi usciti da gennaio 2024 a giugno 2025) | Bullet Heaven | Creature Collector | Tutto Steam |
| --- | --- | --- | --- |
| Arrivati a 100 recensioni | 41,1% | 24,8% | 17,3% |
| Arrivati a 1.000 recensioni | 13,1% | 5,9% | 4,2% |
| Recensioni, valore mediano | 75 | 27 | 11 |

Fonte: Steam Page Analyzer. **Attenzione:** il tag Bullet Heaven l'ha messo la comunità dopo l'uscita, e lo mette più spesso sui giochi andati bene, quindi le sue percentuali sono gonfiate. Per farsi un'idea, un gioco mediano del genere (75 recensioni) a 5,99 $ incassa circa 13.500 $ lordi: è un conto grezzo, con un errore di 2-3 volte.

### Cosa funziona

- **Prezzo.** I bullet heaven tra 5 e 9,99 $ arrivano più spesso a 1.000 recensioni (14,3%) di quelli sotto i 5 $ (8,7%). Nei creature collector sotto i 5 $ ci arriva solo l'1,8%. Prezzo mediano del genere: 5,99 $. Zukowski: "Don't make your game free".
- **Il gancio e l'ancora** (Zukowski): il gancio è la cosa diversa che porta il giocatore alla pagina; l'ancora è il genere familiare che lo convince a comprare. Conviene restare vicini alle convenzioni del genere. Nel 2026, scrive Zukowski, molti survivors in 2D "sembrano Brotato o Vampire Survivors ricolorati", e i giocatori se ne accorgono.
- **La demo prima di tutto.** Brotato: 3 mesi sulla demo, 40.000 wishlist prima dell'accesso anticipato. Vital Shell (1 persona, Godot, circa 15 mesi di lavoro): 17.826 wishlist al lancio e più di 1.500 recensioni "Estremamente positive". Il riferimento di Zukowski per il tempo di gioco mediano di una demo è almeno 38 minuti.
- **Wishlist al lancio.** Da giugno 2026 per entrare in Popular Upcoming (la lista dei giochi più attesi) servono circa 100.000 wishlist, prima ne bastavano circa 7.000. Le fasce del calendario personale di Steam vanno da circa 5.000 wishlist in su.
- **Accesso anticipato:** 9-19 mesi per i successi del genere (Brotato 9, Vampire Survivors circa 10, Halls of Torment 16-17, Deep Rock 19), con aggiornamenti regolari.

### L'incrocio mostri + survivors

Lo spazio è poco affollato, ma **nessuno ha ancora dimostrato che funziona davvero**. Dei 27 giochi con i due tag, solo Temtem: Swarm supera le 1.000 recensioni, e ha alle spalle un marchio noto (circa 100.000 copie dichiarate). D'altra parte il pubblico dei mostri c'è: Aethermancer è partito con più di 275.000 wishlist, e PokeBonk (un gioco amatoriale gratuito, "Megabonk con i Pokémon") ha mandato in crash i suoi server il giorno dopo l'uscita.

---

## 9. Il nostro gioco: punti di forza e punti deboli

### Punti di forza

| Punto di forza | Perché conta | Da dove lo ricavo |
| --- | --- | --- |
| **Il Focus: pausa tattica con mira, coda e cut-in dentro un survivors** | Nessuno lo fa in questa forma. È un gancio "X ma Y" che si spiega in una frase | Ricerca sui concorrenti diretti; Zukowski sul gancio |
| **Risponde alle tre critiche più comuni ai survivors con creature** (creature-arma, alleati che non si controllano, poca profondità) | Il concorrente più grande, Temtem: Swarm, è criticato proprio per questo | Recensioni di Temtem: Swarm, Flock, Be My Horde, Wildkeepers |
| **Debolezza = a terra, che ricarica il Focus** | Lo stesso ciclo amato in Persona e Xenoblade, mai visto in un survivors | Persona 5, Xenoblade, ricerca sui concorrenti |
| **Reazioni che cambiano la scena** (Vapore, Radici, Sabbie mobili, Corrente ascensionale...) | È proprio ciò che mancava alle fusioni di Cassette Beasts | Critiche a Cassette Beasts; `DESIGN.md`, Reazioni |
| **Una squadra di 3 mostri con identità** (mosse firma, meccanica di linea, passive, evoluzione) | Contro le armate di centinaia e le creature-arma | Necromarch, Be My Horde, Flock |
| **Partita da 10 minuti con il boss** | La durata di Megabonk, il successo del 2025 | PC Gamer su Megabonk |
| **Élite che chiedono un approccio diverso** (Squilibrio, attacchi segnati a terra) | La cosa più lodata di Deep Rock Galactic: Survivor | PC Gamer su Deep Rock |
| **Il patto, una decisione pesante** | Il dilemma "reclutare o no" piace in Yet Another Zombie Survivors | TheSixthAxis |
| **Mostri carini, orda corrotta, élite che tornano buoni** | Il legame con le creature è ciò che fa restare i giocatori di monster taming | Monster Sanctuary, Aethermancer |
| **Aspetto HD-2D** | Fra le pagine guardate, i giochi di questa nicchia sono quasi tutti pixel art 2D, voxel o 3D cartoon (non controllato su tutti i 44) | Ricerca sui concorrenti diretti |
| **Godot, sviluppatore singolo** | Brotato, Cassette Beasts (2 persone) e Vital Shell dimostrano che si può | Showcase di Godot, How To Market A Game |
| **Già misurabile** | Registro di playtest e partite automatiche ci sono già: si possono tarare Focus e ricarica con i dati, come consiglia Endo | `docs/DIARIO.md`, passi M31 e M35 |

### Punti deboli e rischi

| Rischio | Chi l'ha già avuto | Quanto pesa per noi |
| --- | --- | --- |
| **Il nome è già preso** | — | Blocca la pagina Steam finché non si sceglie un altro titolo |
| **Leggibilità:** alleati e orda sono le stesse creature, effetti a volume, numeri dei colpi enormi in Focus (diario, passo M35) | Warhammer Survivors, Wildkeepers, Luminas, Shard Squad, Soulstone | Alto: è la critica più comune alla nicchia |
| **Troppi sistemi** (8 elementi, 28 reazioni, stati, 4 mosse, passive, carte, evoluzioni, classi, patto) | Soulstone, Monster Sanctuary, Siralim, Aethermancer ("serve la wiki"), Genshin (regole nascoste) | Alto: il genere si regge sull'input minimo |
| **Cut-in e raffica ripetuti** (circa 4-5 s a raffica, decine di Focus per partita) | Xenoblade 3, kill cam di Fallout, ultimate di Honkai: Star Rail | Medio-alto: dipende da quanto spesso si usa il Focus |
| **Lo strato automatico deve divertire da solo** | The Bureau ("da soli non fanno molto") | Da verificare giocando: le partite automatiche senza cure muoiono verso i 2 minuti, ma la partita automatica non schiva, quindi non dice molto |
| **Pochi mostri:** 8 linee (24 forme) | Temtem: Swarm (13 Tem), Coromon, Voidling Bound | Medio: per una demo basta, per l'uscita meno; il design prevede circa 50 linee |
| **Arte fatta con l'AI** | Dati di Sulka Haro e Game Oracle, casi Jurassic World Evolution 3 e Clair Obscur | Alto, in un genere in cui i mostri sono il prodotto |
| **Nessuna meta-progressione decisa** | Gli sblocchi a cascata sono uno dei pilastri del genere (Vampire Survivors, Megabonk) | Medio: il design la tiene fuori dal prototipo, ma per la demo e per l'uscita serve una risposta |
| **Il patto, l'evoluzione durante la run e il domatore che si muove e basta ci sono anche altrove** | Beast Survivor, Mythia, Luminas, Necromarch, AutoBeast | Basso: è la combinazione a distinguerci, non i pezzi singoli |
| **Un progetto grande per una persona sola** | Death Must Die (accesso anticipato che non finisce) | Medio: 50 linee previste |
| **Concorrenti con lo stesso tema in arrivo** | Tamer Survivors (17-12-2026), Hear My Cult, AutoBeast | Da tenere d'occhio: escono prima di noi |

---

## 10. Domande per Davide

Sono decisioni di design o di mercato: non le prendo io. Le riporto in ordine di urgenza, ognuna con l'idea che viene dalla ricerca.

1. **Il nome del gioco.** "Monster Survivors" è già usato su Steam, Xbox e PlayStation. Serve un titolo nuovo prima della pagina Steam. Meglio evitare anche "Survivors" e "Tamer", già molto usati.
2. **L'arte dei mostri.** Le strade viste nella ricerca: (a) tenere gli sprite di Midjourney, dichiararli in modo onesto e pubblicare la pagina Steam molto prima dell'uscita; (b) far rifare da un artista almeno i mostri, la copertina (capsule) e il trailer; (c) una via di mezzo, cioè usare le immagini di Midjourney solo come concept e far disegnare a mano gli sprite finali. Il gate della fase 3 ("24 disegni della stessa mano") vale per tutte e tre.
3. **Quanto deve durare la parte cinematografica del Focus.** Possibili strade: cut-in che si accorcia dopo le prime volte, cut-in saltabile con un tasto, cut-in pieno solo per i momenti grossi (élite, molti nemici a terra, All-Out), un'opzione nelle impostazioni.
4. **Si deve poter vincere usando poco il Focus?** La ricerca dice che lo strato automatico deve divertire da solo e che il Focus deve restare una scelta (The Bureau, Transistor, FF7). Il registro di playtest può misurarlo.
5. **Come insegnare i sistemi un po' alla volta.** Per esempio: le reazioni compaiono quando la squadra può farle (le carte delle reazioni lo fanno già); l'anteprima dice il risultato invece di chiedere di ricordare la tabella; i primi minuti della partita (oggi una sola ondata lenta) mostrano un sistema alla volta.
6. **Leggibilità.** Un'opzione per ridurre o rendere trasparenti gli effetti (l'assenza è criticata in Soulstone); i numeri dei colpi vicini alla camera in Focus (diario, passo M35); alleati sempre distinguibili dall'orda.
7. **Prezzo e demo.** La ricerca indica un prezzo tra 5,99 e 9,99 $ e una demo che tenga il giocatore almeno 38 minuti, portata a un Next Fest. Quando e come lo decidi tu, nella fase dopo la 3.
8. **Meta-progressione.** Serve una risposta prima della demo: gli sblocchi a cascata sono uno dei pilastri del genere.
9. **Mandare a terra un élite ferma il suo attacco caricato?** È un'idea di Xenoblade. Oggi, dopo knockdown, stordimento o terrore, l'élite aspetta un giro intero prima di riattaccare (`DESIGN.md`).
10. **Tenere d'occhio i concorrenti.** Tamer Survivors esce il 17-12-2026; Hear My Cult non ha ancora una data. Si può rifare un controllo quando escono.

---

## Fonti

Tutte consultate il 2026-12-05.

**Pagine Steam:**
- Il nome: [Monster Survivors (Hard Shark Games)](https://store.steampowered.com/app/5215180/Monster_Survivors/) · [Xbox](https://www.xbox.com/games/store/Monster-Survivors/9MW3VL2QPNRW) · [PlayStation](https://store.playstation.com/en-ca/concept/10014859).
- Survivors con creature: [Tamer Survivors](https://store.steampowered.com/app/5237210/Tamer_Survivors/) · [Hear My Cult](https://store.steampowered.com/app/2509380/Hear_My_Cult/) · [Luminas](https://store.steampowered.com/app/3724100/Luminas_Parasite_Reign/) · [Necromarch](https://store.steampowered.com/app/5281600/Necromarch/) · [AutoBeast Survivors](https://store.steampowered.com/app/5183810/) · [Wildkeepers Rising](https://store.steampowered.com/app/2995560/Wildkeepers_Rising/) · [Temtem: Swarm](https://store.steampowered.com/app/2510960/Temtem_Swarm/) · [Shard Squad](https://store.steampowered.com/app/3363560/Shard_Squad/) · [Beast Survivor](https://store.steampowered.com/app/5081600/Beast_Survivor/) · [Mythia Wild Bonds](https://store.steampowered.com/app/4862350/Mythia_Wild_Bonds/) · [Flock of the Seraphim](https://store.steampowered.com/app/4290680/Flock_of_the_Seraphim/).
- Alleati ed evocazioni: [Boneraiser Minions](https://store.steampowered.com/app/1944570/Boneraiser_Minions/) · [Be My Horde](https://store.steampowered.com/app/2499520/Be_My_Horde/) · [Engagement](https://store.steampowered.com/app/5195200/Engagement/).
- I nostri riferimenti: [Legionbound](https://store.steampowered.com/app/4283360/Legionbound/) · [Batomon Showdown](https://store.steampowered.com/app/4557380/Batomon_Showdown/).
- Monster taming: [Aethermancer](https://store.steampowered.com/app/2288470/Aethermancer/) · [Cassette Beasts](https://store.steampowered.com/app/1321440/Cassette_Beasts/) · [Monster Sanctuary](https://store.steampowered.com/app/814370/Monster_Sanctuary/) · [Coromon](https://store.steampowered.com/app/1218210/Coromon/) · [Coromon: Rogue Planet](https://store.steampowered.com/app/3195360/Coromon_Rogue_Planet/) · [Temtem](https://store.steampowered.com/app/745920/Temtem/) · [Siralim Ultimate](https://store.steampowered.com/app/1289810/Siralim_Ultimate/) · [Voidling Bound](https://store.steampowered.com/app/2004680/Voidling_Bound/).
- Survivors-like classici: [Vampire Survivors](https://store.steampowered.com/app/1794680/) · [Brotato](https://store.steampowered.com/app/1942280/) · [Halls of Torment](https://store.steampowered.com/app/2218750/) · [HoloCure](https://store.steampowered.com/app/2420510/) · [Soulstone Survivors](https://store.steampowered.com/app/2066020/) · [Deep Rock Galactic: Survivor](https://store.steampowered.com/app/2321470/) · [20 Minutes Till Dawn](https://store.steampowered.com/app/1966900/) · [Death Must Die](https://store.steampowered.com/app/2334730/) · [Megabonk](https://store.steampowered.com/app/3405340/) · [BALL x PIT](https://store.steampowered.com/app/2062430/) · [Yet Another Zombie Survivors](https://store.steampowered.com/app/2163330/) · [The Spell Brigade](https://store.steampowered.com/app/2904000/) · [Warhammer Survivors](https://store.steampowered.com/app/3669620/).
- Ricerca per tag: [Bullet Heaven + Creature Collector](https://store.steampowered.com/search/?tags=723991%2C916648).

**Stime e dati di mercato:**
- Stime: [Raijin](https://raijin.gg/app/1794680) (stesso indirizzo per gli altri giochi) · [Games-Stats](https://games-stats.com/steam/game/temtem-swarm/) · [SteamSpy](https://steamspy.com/app/2510960).
- Steam Page Analyzer: [Bullet Heaven](https://www.steampageanalyzer.com/niches/bullet-heaven) · [Creature Collector](https://www.steampageanalyzer.com/niches/creature-collector) · [Gamalytic e VG Insights a confronto](https://www.steampageanalyzer.com/blog/gamalytic-vs-vg-insights) · [Next Fest](https://www.steampageanalyzer.com/blog/steam-next-fest-results).
- How To Market A Game: [Vital Shell e i bullet heaven nel 2026](https://howtomarketagame.com/2026/05/19/2026-state-of-bullet-heavens-how-vital-shell-succeeded/) · [Il ciclo di un genere di successo](https://howtomarketagame.com/2025/11/12/the-cycle-of-a-hit-genre/) · [Calendario personale](https://howtomarketagame.com/2026/06/25/how-the-steam-personal-calendar-affects-your-launch/) · [Ancora](https://howtomarketagame.com/2019/12/23/know-your-games-anchor/) · [Don't make your game free](https://howtomarketagame.com/2025/07/29/dont-make-your-game-free/).
- Altro: [GameDiscoverCo, Next Fest di ottobre 2026](https://gamedevreports.substack.com/p/gamediscoverco-results-of-the-october).

**Dati dichiarati:**
- Vampire Survivors: [GamesRadar, 27 milioni di giocatori](https://www.gamesradar.com/games/roguelike/vampire-survivors-developer-working-on-15-projects-not-15-games-after-the-hit-roguelike-reached-27-million-players-and-spawned-a-whole-subgenre/) · [Galante: "I got lucky"](https://gamesradar.com/games/roguelike/vampire-survivors-creator-admits-his-success-was-lucky-amid-a-wave-of-cheap-mobile-knock-offs-for-everyone-else-they-have-to-stand-out-among-the-hundreds).
- [Brotato 1.0](https://www.gamespress.com/Brotato-10-Release) · [Megabonk](https://www.gamedeveloper.com/business/indie-hit-megabonk-moves-over-a-million-copies-in-two-weeks) · [Halls of Torment](https://gamespress.com/Halls-of-Torment-Releases-Today-on-Steam) · [BALL x PIT](https://www.gematsu.com/2025/12/ball-x-pit-sales-top-one-million-three-free-content-updates-set-for-2026) · [Temtem: Swarm, 100.000 copie](https://gamespress.com/Temtem-Swarm-Celebrates-100000-Copies-Sold-Drops-Massive-Update) · [Aethermancer, 275.000 wishlist](https://www.gamespress.com/Monster-taming-meets-roguelite-with-275k-wishlists-Aethermancer-out-no) · [Cassette Beasts, 1,1 milioni](https://gamingonlinux.com/2025/11/the-wonderful-open-world-monster-battler-cassette-beasts-hit-over-1-1-million-sold).

**Recensioni e articoli:**
- Survivors-like: [PC Gamer, Halls of Torment](https://www.pcgamer.com/games/action/halls-of-torment-review) · [PC Gamer, Deep Rock Galactic: Survivor](https://www.pcgamer.com/games/roguelike/deep-rock-galactic-survivor-review) · [PC Gamer, Megabonk](https://pcgamer.com/games/roguelike/megabonk-review) · [PC Gamer, Warhammer Survivors](https://pcgamer.com/games/roguelike/warhammer-survivors-review) · [PC Gamer, Vampire Survivors](https://pcgamer.com/vampire-survivors-review) · [Vice, Soulstone Survivors](https://www.vice.com/en/article/soulstone-survivors-may-be-the-first-survivors-like-that-i-enjoy-more-than-the-original-game/) · [Playday, Soulstone Survivors](https://playday.one/2025/06/25/soulstone-survivors-review) · [TheSixthAxis, Yet Another Zombie Survivors](https://www.thesixthaxis.com/2026/12/03/not-another-zombies-survivors-switch-review/) · [Game8, Death Must Die](https://game8.co/articles/reviews/death-must-die-review).
- Survivors con creature: [Rogueliker, Temtem: Swarm](https://rogueliker.com/temtem-swarm-review/) · [Game8, Temtem: Swarm](https://game8.co/articles/reviews/temtem-swarm-review-early-access) · [The Xbox Hub, Wildkeepers Rising](https://www.thexboxhub.com/wildkeepers-rising-review/) · [Rogueliker, Luminas](https://rogueliker.com/luminas-parasite-reign-early-access/) · [Yardbarker, Hear My Cult](https://www.yardbarker.com/video_games/articles/hear_my_cult_when_necromancy_meets_real_time_strategy_in_a_dark_fantasy_mashup_coming_2026/s1_17458_43390033) · [VaporLens, Be My Horde](https://vaporlens.app/app/2499520/be_my_horde.md) · [VaporLens, Flock of the Seraphim](https://vaporlens.app/app/4290680/flock_of_the_seraphim.md) · [Engadget, Batomon Showdown](https://www.engadget.com/2276267/batomon-showdown-is-the-hottest-new-auto-battler-on-the-block).
- Monster taming: [GameLuster, Aethermancer](https://gameluster.com/aethermancer-early-access-review-going-poke-rogue/) · [Impulse Gamer, Aethermancer](https://www.impulsegamer.com/aethermancer-early-access-pc-review/) · [Wiki di Cassette Beasts, tipi](https://wiki.cassettebeasts.com/wiki/Types) · [TheGamer, Cassette Beasts](https://www.thegamer.com/cassette-beasts-review-the-most-innovative-pokemon-like-in-years/) · [Nintendo Life, Cassette Beasts](https://www.nintendolife.com/reviews/switch-eshop/cassette-beasts) · [Siliconera, Coromon](https://www.siliconera.com/review-coromon-is-a-sometimes-tedious-pokemon-like/) · [PushSquare, Monster Sanctuary](https://www.pushsquare.com/reviews/ps4/monster_sanctuary) · [RPGFan, Monster Sanctuary](https://www.rpgfan.com/review/monster-sanctuary/).
- Pausa tattica: [Kotaku, Persona 5 Strikers](https://kotaku.com/persona-5-strikers-the-kotaku-review-1846260166) · [TheGamer, guida al combattimento di P5S](https://www.thegamer.com/persona-5-strikers-battle-guide/) · [Kotaku, The Bureau](https://kotaku.com/the-bureau-xcom-declassified-the-kotaku-review-1170127306) · [Game Informer, The Bureau](https://www.gameinformer.com/games/the_bureau_xcom_declassified/b/xbox360/archive/2013/05/13/the-bureau-xcom-declassified-demands-smart-play-and-agile-minds.aspx) · [PlayStation Blog, FF7 Remake](https://blog.playstation.com/2019/06/12/how-combat-in-final-fantasy-vii-remake-blends-the-best-of-both-worlds/) · [Game*Spark, GDC 2025 di Teruki Endo](https://www.gamespark.jp/article/2025/03/20/150556.html) · [Inverse, FF7 Rebirth](https://www.inverse.com/gaming/final-fantasy-7-rebirth-battle-system-interview) · [EA, combattimento di Veilguard](https://www.ea.com/en/games/dragon-age/dragon-age-the-veilguard/news/combat-in-dragon-age-the-veilguard) · [TechRadar, Veilguard](https://www.techradar.com/gaming/consoles-pc/dragon-age-the-veilguard-has-removed-the-tactical-camera-and-wont-let-you-control-your-companions) · [GameRant, Andromeda](https://gamerant.com/why-mass-effect-andromeda-removed-power-wheel/) · [PushSquare, V.A.T.S. in Fallout 4](https://www.pushsquare.com/news/2015/07/vats_doesnt_completely_pause_the_action_in_fallout_4) · [Game Informer, Transistor](https://gameinformer.com/games/transistor/b/pc/archive/2014/02/20/transistor-interview-supergiant-greg-kasavin) · [Engadget, Transistor](https://www.engadget.com/2014/05/20/transistor-review-functions-and-form/) · [Wiki di Xenoblade, Topple 3](http://www.xenoserieswiki.org/wiki/Topple_(XC3)) · [Hardcore Gamer, Xenoblade 3](https://hardcoregamer.com/reviews/review-xenoblade-chronicles-3/425989) · [KQM, ritardi nascosti di Genshin](https://library.keqingmains.com/combat-mechanics/internal-cooldown) · [Game Developer, Into the Breach](https://gamedeveloper.com/design/-i-into-the-breach-i-dev-on-ui-design-sacrifice-cool-ideas-for-the-sake-of-clarity-every-time-) · [Fire Emblem, animazioni](https://attackofthefanboy.com/guides/how-to-disable-battle-animations-in-fire-emblem-engage/).

**AI e questioni legali:**
- Regole di Steam: [questionario dei contenuti](https://partner.steamgames.com/doc/gettingstarted/contentsurvey) · [PC Gamer, modifica di gennaio 2026](https://www.pcgamer.com/software/ai/steam-updates-ai-disclosure-form-to-specify-that-its-focused-on-ai-generated-content-that-is-consumed-by-players-not-efficiency-tools-used-behind-the-scenes/).
- Dati e sondaggi: [Sulka Haro](https://fragwyz.substack.com/p/half-of-new-steam-games-now-disclose) · [AUTOMATON, Game Oracle](https://automaton-media.com/articles/newsjp/20261120-480176/) · [TechPowerUp](https://www.techpowerup.com/350230/games-made-with-gen-ai-suffer-up-to-53-worse-sales-on-steam) · [GamesRadar, sondaggio GameDiscoverCo](https://www.gamesradar.com/games/survey-finds-only-31-percent-of-steam-users-have-a-problem-with-ai-in-games-with-43-percent-totally-fine-with-it/).
- Casi: [Kotaku, Next Fest di febbraio 2026](https://kotaku.com/steam-next-fest-feb-2026-gen-ai-art-demos-2000673280) · [VGC, Clair Obscur](https://www.videogameschronicle.com/news/clair-obscur-expedition-33-game-of-the-year-award-pulled-after-admitting-to-generative-ai-use) · [PC Gamer, Jurassic World Evolution 3](https://www.pcgamer.com/games/sim/bullying-works-once-again-jurassic-world-evolution-3-is-ditching-its-ai-generated-scientist-portraits-after-receiving-backlash-for-sparing-the-wrong-expense/) · [allthings.how, Aniimo](https://allthings.how/aniimo-s-steam-rating-recovers-to-mostly-positive-amid-ai-controversy/) · [Inven Global, Slotbound](https://www.invenglobal.com/articles/29038/slotbound-sold-200000-copies-made-solo-by-first-time-developer).
- Legale: [Mayer Brown, caso Thaler](https://www.mayerbrown.com/en/insights/publications/2026/03/supreme-court-denies-review-in-ai-authorship-case) · [PocketPair, causa di Nintendo](https://pocketpair.jp/en/news/regarding-the-lawsuit-changes-to-palworld-and-the-future/) · [PC Gamer, brevetto respinto negli USA](https://www.pcgamer.com/gaming-industry/us-patent-office-revokes-nintendos-controversial-pokemon-battling-patent-in-nonfinal-decision/) · [Wikipedia, Pickmos](https://en.wikipedia.org/wiki/Pickmos).

**Nel progetto:** `docs/DESIGN.md`, `docs/AMBIENTAZIONE.md`, `docs/DIARIO.md` (passi M31 e M35), `data/config/focus_cut_in.tres`, `data/config/time.tres`, `data/config/camera.tres`.

**Non verificato:**
- L'esito della causa Nintendo-Pocketpair.
- La data della 1.0 di Aethermancer.
- Le vendite attuali ufficiali di Brotato, Megabonk e Aethermancer.
- Come funzionano davvero le creature di Tamer Survivors oltre la pagina Steam.
- Le reazioni dei giocatori di survivors-like a un rallentamento per mirare come il nostro.
- Le discussioni su Reddit, che non era raggiungibile.
