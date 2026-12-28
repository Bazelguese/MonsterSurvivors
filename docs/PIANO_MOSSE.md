# Piano: il metodo delle mosse nel gioco (approvato da Davide il 2026-12-04)

Scritto il 2026-12-04, dopo aver letto `docs/MOSSE.md`, le 8 schede di `docs/MOSTRI.md`, `docs/DESIGN.md` (I mostri, Elementi e Stati, Reazioni, Level-up, Orda élite e patto), le voci recenti di `docs/DIARIO.md` e il codice di oggi. Nessun file del progetto è stato toccato.

**Stato (2026-12-05): tutti i passi, da M1 a M35, sono fatti.** Ogni passo ha la sua voce in `docs/DIARIO.md` ("Passo MN: ..."); alcuni sono stati fatti in parallelo in copie separate e poi uniti (M21 e M22; M23-M26; M27 e M28; M29-M31; M33a, M33b e M34). La prova generale è nel diario alla voce "Passo M35: prova generale". Le scelte fatte dai passi da sole, da confermare, sono in fondo, in **"Da decidere con Davide"**. Ora Davide gioca e decide.

---

## 1. Riassunto: cosa cambia nel gioco

Oggi ogni mostro ha **4 tecniche fisse, una per stadio** (2 allo stadio 1, poi una al 2 e una al 3), con nomi italiani. Con il metodo delle mosse:

- Ogni linea ha **2 mosse firma**, solo sue, che arrivano allo stadio scritto nella scheda e **non si tolgono più** *(dal 2026-12-26 una resta sempre, l'altra si può togliere)*. Tutte le altre mosse vengono da **cataloghi condivisi** (8 dell'elemento, 1 del corpo).
- **A inizio run**, insieme alla squadra e alle passive, si scelgono **2 mosse per mostro** dal suo **gruppo d'inizio** (4 mosse scritte nella scheda).
- Durante la run il mostro **impara mosse nuove** in tre modi: **al livello** scritto nella sua lista, completando un **obiettivo** (per esempio "rallenta 100 nemici"), o con una **carta** del level-up. La mossa imparata non ferma il gioco: si propone **alla prossima pausa**.
- **Al massimo 4 mosse**: se i posti sono pieni la nuova **sostituisce una mossa a scelta (mai una firma)**, oppure si **rifiuta**. Una mossa sostituita perde i suoi potenziamenti.
- Le carte del mostro cambiano: **mossa nuova 15%, potenziamento 30%, statistica 25%, +1 livello 15%, esperienza 15%**. I potenziamenti sono numeri (più danno, area, gittata, ricarica, durata) e **alterazioni** che cambiano la mossa (forma, stato più forte, finale, scia, scambio, raffica): al massimo 3 tipi per mossa.
- Ogni linea ha una **meccanica** sua (ardore, medusa immortale, sotto e sopra, rovi che crescono, battito, batteria, esca, fame) che le firme caricano o spendono.
- **Stati nuovi**, uno per elemento (bruciatura che cresce, rallentato, sbilanciato, indebolito, confuso, carico, armatura rotta, corrotto); via il sanguinamento.
- **Nomi in inglese** per tutte le mosse (i nomi dei mostri restano).
- Élite, patto e partita automatica si adattano: il reclutato arriva con le sue firme e sceglie le sue 2 mosse.

In numeri: per le 8 linee servono **16 firme + 74 mosse di catalogo**. Delle 32 tecniche di oggi, 16 diventano firme e 16 diventano mosse di catalogo: quindi **18 mosse di catalogo ci sono già** (16 file più 2 obiettivi già fatti), **56 sono da scrivere**, di cui circa **37 con effetti che il codice sa già fare** (bastano un file di dati e lo stato giusto) e **19 con codice nuovo**. Più 2 firme nuove (lemure), le 8 meccaniche, 10 passive nuove e 3 da cambiare, 6 stati nuovi o cambiati, e il sistema delle alterazioni.

---

## 2. Differenze da colmare: design contro codice

### 2.1 Tecniche per stadio → firme e cataloghi

| Oggi nel codice | Con le mosse |
| --- | --- |
| `StageData.techniques`: 2 tecniche allo stadio 1, 1 al 2, 1 al 3 (`scripts/resources/stage_data.gd`) | Lo stadio porta solo le **firme** che si sbloccano lì (0, 1 o 2). Il campo si può tenere con questo significato nuovo |
| `TechniqueData` non sa se è firma o catalogo, né il gesto né la parte del corpo | Servono: genere (firma, catalogo dell'elemento, catalogo del corpo), gesto (uno dei 17), parte del corpo; per le mosse del corpo l'elemento viene dalla parte del mostro |
| `MonsterData` non ha liste | Servono il **gruppo d'inizio**, la **lista a livello** (livello → mossa) e la **lista da obiettivo** (obiettivo, quante volte → mossa); e per ogni stadio le **parti del corpo** con il loro elemento |
| Nomi italiani (`Balzo fiammante`, `Gorgo`...), file in `data/techniques/` | Nomi inglesi (`Flèche`, `Maelstrom`...). Proposta tecnica: file nuovi in `data/moves/` divisi per firma, elemento e corpo |

**Le 32 tecniche di oggi, dove vanno** (tutte trovano un posto; nessuna resta orfana):

- **16 firme**, già nel codice: Riposte (`scatto_in_difesa`), Flèche (`balzo_fiammante`), Transfix (`sguardo_paralizzante`), Maelstrom (`gorgo`), Fault Line (`colpo_d_artigli`), Undermine (`trivella`), Unfurl (`srotolata`), Frond Fan (`ventaglio_di_foglie`), Wing Frenzy (`frenesia_d_ali`), Heartpiercer (`colpo_al_cuore`), Bear Trap (`tagliola`), Clamp Down (`azzannata`), Third Eye (`occhio_si_apre`), Ravage (`artigliata`). **Due firme del lemure sono da fare da zero**: Blow a Fuse e Stormcatcher. Molte firme vanno ritoccate per la meccanica (vedi 2.7).
- **16 di catalogo**: Blaze Trail (`scatto_fiammante`), Tail Sweep (`frustata_di_coda`), Bubble Guard (`bolla_sul_domatore`), Downpour (`diluvio`, **senza la cura**), Boulder Toss (`sasso_lanciato`), Crystal Shower (`pioggia_di_cristalli`), Bramble Patch (`campo_di_rovi`), Second Wind (`slancio`: diventa d'Aria e vale **per tutta la squadra**, movimento e attacco), Feather Dart (`piuma_tagliente`), Needlestorm (`tempesta_di_aghi`: ora **sul nemico più vicino al cursore**, prima a caso attorno al mostro), Skybolt (`fulmine_mirato`), Forked Lightning (`lampo_a_catena`), Quick Charge (`scintilla_a_tutti`: **solo le ricariche**), Thunderhead (`temporale`), Battering Ram (`carica_d_acciaio`), Hedgehog (`dominio_minerale`: diventa una **barriera**, senza terrore né sanguinamento), Chomp (`morso_sul_corrotto`: più danno su chi ha **lo stato della mossa**, non solo sui corrotti), Grave Burst (`raggio_dal_sottosuolo`).
- Cambia padrone solo lo **Slancio**: la lumaca lo perde (Second Wind è nella lista del colibrì).
- Nel codice restano effetti senza più tecniche: `DECOY` (Inganno), `KNOCKBACK` a cono (Marea), `HEAL_AND_SCALD` (Fonte termale), `DAMAGE_AND_BURN` su una linea (Colata). **Si riusano** per Honeypot, Rogue Wave / Headwind / Wing Buffet, Hot Spring, Lava Flow. `ALLOUT_BOOST` (Inchino) non serve più a niente: si toglie.

### 2.2 Quante mosse da scrivere (conto dei cataloghi)

I cataloghi hanno **85 mosse** (71 degli elementi, 14 del corpo). Le liste delle 8 linee ne usano **74** (11 restano per le linee future: Hot Hop, Undertow, Rolling Stone, Standing Stones, Bloom, Fleetfoot, Parry, False Idol, Borrowed Time, Snap, Bodyguard).

| | Gruppi d'inizio | A livello | Da obiettivo | Totale |
| --- | --- | --- | --- | --- |
| Mosse diverse | 32 | 25 | 17 | **74** |
| Già nel codice | 13 | 3 (Tail Sweep, Crystal Shower, Second Wind) | 2 (Downpour, Thunderhead) | **18** |
| Da scrivere | **19** | **22** | **15** | **56** |

Delle 56 da scrivere:

- **circa 37 si fanno coi dati**: hanno un effetto che esiste già (danno su cerchio, linea o cono; area che resta; respinta; risucchio; scatto; salto; esca; stordimento; colpo singolo) e cambiano solo numeri e stato. Esempi: Flare, Flame Lance, Hot Breath, Lava Flow, Water Jet, Sea Spray, Ripple, Rogue Wave, Tremor, Sinkhole, Upheaval, Ground Pound, Spore Burst, Tangle, Fairy Ring, Honeypot, Wind Shear, Slipstream, Sirocco, Headwind, Wing Buffet, Downdraft, Dust Devil, Static Pulse, Ball Lightning, Flash Step, Caltrops, Can Opener, Bayonet Charge, Railshot, Miasma, Contagion, Rend, Thorn Volley, Eye Beam, Evil Eye, Fan the Flames.
- **circa 19 chiedono codice nuovo**: piccolo per Whiplash (punta), Flurry (graffi a raffica), Puffball (tre trappole), Flytrap (si riapre), Grapple (afferra uno), Powder Keg (scoppia dopo), Wildfire (si allarga), Hot Spring (pozza che segue il domatore), Ironclad (meno danno), Coup de Grâce e Wither (soglia e vita massima), Overclock, Bloodlust, Blight; medio per Ebb Tide (il domatore deve ricordare il danno preso) e Tripwire (filo); **grande** per le **barriere** (Rampart, e Hedgehog rifatto) e le **evocazioni** (Sproutlings, Shadow Brood).
- Ogni mossa nuova ha bisogno del suo effetto a schermo: la maggior parte riusa la libreria di oggi (`data/config/attack_effects.tres` e `library_volumes`) col colore dell'elemento; servono effetti nuovi per barriere, evocazioni, pozza, filo, trappole nuove.

### 2.3 Scelta delle 2 mosse a inizio run

Oggi la schermata di scelta (`scripts/ui/squad_select.gd`) mostra le 2 tecniche dello stadio 1 e fa scegliere la passiva. Serve: per ogni mostro scelto, le firme già sbloccate (segnate come fisse) e il gruppo d'inizio da cui scegliere 2 mosse; R ricomincia con le stesse scelte. La tartaruga parte coi 4 posti pieni (2 firme + 2).

### 2.4 Apprendimento: livello, obiettivo, carta, proposta alla pausa

Non c'è niente nel codice. Serve un sistema nuovo (un file: per esempio `scripts/systems/moves.gd`) che sa le liste di ogni mostro in squadra, ascolta i livelli (`level_changed` di `monster_levels.gd`) e i conti degli obiettivi, e tiene le mosse **in attesa**; le propone alla prossima pausa (oggi le pause sono: carte del level-up, evoluzione, patto). Gli **obiettivi** sono 17, uno per mossa da obiettivo; alcuni si contano già con i segnali di oggi (nemici rallentati, a terra, morti mentre bruciano, corrotti, presi dalle tagliole, batteria piena, morti sui rovi), gli altri dipendono dalle meccaniche (ardore, battito, carica della talpa, rovi al massimo, all'amo, fame, polipo). Il modo di contare si può prendere da `evolution.gd`, che conta già le imprese.

### 2.5 Posti pieni: sostituire o rifiutare

Oggi la Squadra tiene una lista unica di tecniche con il mostro di ognuna (`_techniques`, `_technique_owner` in `scripts/systems/squad.gd`) e aggiunge in fondo la tecnica nuova all'evoluzione (`on_stage_change_requested`). Serve: 4 posti per mostro, firme bloccate, una schermata "chi lasci?" (mai una firma) o "rifiuta", anche quando arriva una firma coi posti pieni (nella schermata dell'evoluzione). Una mossa sostituita perde potenziamenti e ricarica. La lista del Focus (`technique_wheel.gd`) e l'HUD reggono già fino a 4 mosse.

### 2.6 Carte, quote e potenziamenti

| Oggi (`data/config/progression.tres`, `scripts/systems/progression.gd`, `card_data.gd`) | Con le mosse |
| --- | --- |
| Quote dentro il 60%: tecnica 40%, statistica 30%, livello 15%, esperienza 15% | Mossa nuova 15%, potenziamento 30%, statistica 25%, livello 15%, esperienza 15% |
| 32 carte di tecnica, una per tecnica, ognuna cambia un numero preciso (`ago_nel_cuore.tres`, `fiamme_lunghe.tres`...) | Carte generiche come `esercizio.tres`: "potenziamento di una mossa che ha", scelto fra i tipi che quella mossa può avere (la carta si scrive sulla copia, come oggi per le statistiche) |
| `max_cards_per_monster = 4` | Nessun limite per mostro; su ogni mossa al massimo 3 tipi, i numeri fino a 3 volte, le alterazioni una volta |
| Nessuna alterazione | Sei famiglie. Ogni mossa di catalogo ne ha 3: le 2 del suo gesto (scritte una volta, 34 in tutto) e 1 sua (circa 92 nei 9 cataloghi) |

**Le alterazioni, quanto lavoro.** Circa metà sono "di numeri" e si fanno coi dati, senza codice per ogni mossa: **Scambio** (32 proprie), **Stato più forte** (14 proprie), **Raffica** (5 proprie e 8 dei gesti: prima, ultima, per ogni altra tecnica, stesso elemento; la raffica la conosce già la passiva Duellista). L'altra metà chiede codice: **Forma** (17 proprie, circa 14 dei gesti), **Finale** (22 proprie, 6 dei gesti), **Scia** (3 proprie, 1 del gesto). Molte si ripetono (tre colpi a triangolo, tre linee a ventaglio, cono che diventa cerchio, segue il mostro o il domatore): si fanno una volta e si riusano.

### 2.7 Le 8 meccaniche

| Linea | Meccanica | Cosa c'è nel codice | Cosa manca |
| --- | --- | --- | --- |
| Lemure | Batteria | **C'è** (passo 17: si carica con l'attacco base, piena dà Focus) | Le firme nuove Blow a Fuse e Stormcatcher; Forked Lightning che la carica |
| Furetto | Ardore | No (c'è la passiva Impeto ardente, da togliere) | Tutto: si accende con scatti e stoccate, si spegne, più danno; Riposte lo accende, Flèche lo consuma |
| Colibrì | Battito | No (Frenesia d'ali è un potenziamento a tempo) | Tutto: sale con gli aghi a segno (anche Needlestorm), cala; Wing Frenzy al massimo, Heartpiercer lo spende |
| Talpa | Sotto e sopra | **In parte**: il movimento sottoterra dallo stadio 2 c'è | La carica sotto, spesa dallo Spuntone e dalle firme; le mosse di catalogo la fanno uscire senza spenderla |
| Lumaca | Rovi che crescono | **In parte**: la scia e il Campo di rovi ci sono | La crescita; Unfurl che li strappa, Frond Fan che li fa crescere |
| Tartaruga | Esca | **In parte**: la Luce esca dello stadio 3 c'è | "All'amo" (Bear Trap e Luce esca); Bear Trap con armatura rotta invece del sanguinamento; Clamp Down enorme all'amo invece del doppio a terra |
| Tasso | Fame | No (la passiva "Fame" di oggi è un'altra cosa) | Tutto, compreso il doppio taglio: affamato esce dalla zona e insegue i non corrotti |
| Medusa | Medusa immortale | No | Tutto: salvare il domatore dalla morte, tornare polipo (stadio all'indietro), ricrescere più in fretta, posto di Maelstrom vuoto da polipo; firme più forti con lo stadio |

### 2.8 Le passive

Delle 48 passive delle schede, nel codice: **35 uguali**, **3 da cambiare**, **10 nuove** (al posto di passive di oggi).

- **Da cambiare:** Passo ardente (furetto: niente più fuoco che dura il doppio), Spine velenose (lumaca: indebolito col significato nuovo, "fa meno danno al domatore"), Occhio della tempesta (lemure: legata alla batteria piena, non al Temporale).
- **Nuove:** Brace viva (al posto di Impeto ardente), Ritorno veloce e Abbraccio (al posto di Acqua viva e Padrona dell'acqua), Gallerie profonde (al posto di Schegge), Fiori di spine (al posto di Corsa verde), Turbine (al posto di Occhio del ciclone), Esca nelle tagliole (al posto di Carica e tagliola), Stomaco senza fondo, Bava corrotta e Occhi sulle strisce (al posto di Fame, Sangue cattivo e Ruggito). Quasi tutte usano la meccanica: si fanno insieme alla meccanica della loro linea.

### 2.9 Elementi, stati e reazioni

| | Codice | Design |
| --- | --- | --- |
| Debolezze | Acqua debole a Fulmine e **Natura** (`data/types/chart.tres`) | Acqua debole a Fulmine e **Terra** (quindi la Terra resiste all'Acqua) |
| Stati | rallentato, stordito, bruciatura (non cresce), sanguinamento, terrorizzato, segno della Corruzione (+25% preso e dato), "indebolito" = prende +20% (Spine velenose, Ruggine) | bruciatura **che cresce**, rallentato, **sbilanciato** (nuovo), **indebolito** (nuovo significato), **confuso** (nuovo: colpisce gli altri nemici), **carico** (nuovo: il prossimo colpo scarica ad area), **armatura rotta** (è il "+20% preso" di oggi, rinominato), corrotto, stordito, terrorizzato. Via il sanguinamento |
| Reazioni | 12 di prima (`data/reactions/`) | 28 coppie riscritte, Corruzione compresa |

Le reazioni nuove sono un lavoro grande quanto metà di questo piano (vortici che si spostano, nemici che diventano alberi, colpi che curvano, nemici che combattono per la squadra...). **Propongo di farle con un piano a parte** (domanda 7) e in questo piano solo adattare le 12 di oggi agli stati nuovi.

### 2.10 Élite, patto, partita automatica, prove

- **Élite:** usano 2 tecniche della loro linea (`elite_techniques` in `data/enemies/*_elite.tres`), oggi file con nomi italiani: 6 sono diventate firme (Flèche, Maelstrom, Undermine, Frond Fan, Heartpiercer, Ravage), 10 di catalogo. Vanno ricollegate (domanda 4).
- **Patto:** `replace_monster` in `squad.gd` dà al reclutato le tecniche dello stadio 1 (`techniques_at(0)`). Con le mosse: firme dello stadio 1 più 2 mosse del gruppo d'inizio, e le mosse a livello che il suo livello ha già superato (domanda 5).
- **Partita automatica** (`scripts/ui/autoplay_test.gd`) e **registro di playtest** (`scripts/ui/playtest_log.gd`): devono scegliere le mosse d'inizio, imparare o rifiutare, prendere potenziamenti, e scriverlo.
- **Wiki delle linee** (`tools/wiki_mostri.py`): la parte "nel gioco oggi" legge `data/monsters/`; va aggiornata.

### 2.11 Cosa si riusa

- Quasi tutti gli **effetti** delle tecniche (23 effetti in `TechniqueData.Effect`), le **forme** di mira, l'**anteprima** della mira, la **lista del Focus** e l'**HUD** fino a 4 mosse, le **copie per la run** delle tecniche (la base su cui lavorano le carte e quella "in campo" ricalcolata con le statistiche: è già il posto giusto per i potenziamenti), il **calcolo unico delle statistiche**, i **conti delle imprese** dell'evoluzione, le **carte generiche** (stesso modo di `esercizio.tres`), la **raffica** del Focus (per le alterazioni Raffica), la **batteria**, il **sottoterra**, la **scia**, la **Luce esca**, la **pausa** delle carte, dell'evoluzione e del patto, gli **effetti a schermo** della libreria.

---

## 3. Piano a passi

Principi: prima i dati con le mosse che esistono; poi scelta e apprendimento; poi carte e potenziamenti; poi le meccaniche, una linea alla volta; poi gli stati; poi le mosse nuove a gruppi; infine élite, patto, partita automatica e prova generale. Ogni passo ha la sua scena di prova e finisce con le prove di prima che passano ancora.

**Un cambio d'ordine che propongo:** il passo M3 fa subito le mosse dei **gruppi d'inizio** che mancano (19, quasi tutte coi dati), così quando arriva la scelta a inizio run (M5) ogni mostro ha davvero 4 mosse fra cui scegliere. Gli stati nuovi (M19) vengono prima delle altre mosse nuove, perché ogni mossa lascia lo stato del suo elemento; finché non ci sono, le mosse dei gruppi d'inizio lasciano lo stato più vicino che c'è già (o nessuno).

### Parte A — I dati e le mosse di partenza

**M1. La scheda della mossa e le liste nei dati** (medio)
- Campi nuovi: genere della mossa (firma, catalogo dell'elemento, catalogo del corpo), gesto, parte del corpo; nei mostri gruppo d'inizio, lista a livello e lista da obiettivo; negli stadi le firme e le parti del corpo col loro elemento. Le 8 linee scritte come in `MOSTRI.md`, per ora solo con le mosse che esistono (le altre sono nell'elenco di cosa manca).
- Nel gioco: non cambia niente.
- Prova: `test_monster_data` allargata: 2 firme per linea allo stadio giusto, ogni firma di una linea sola, gruppo d'inizio di 3-4 mosse, mosse del corpo solo di parti che il mostro ha, nessuna mossa fuori dal catalogo; stampa l'elenco delle mosse che mancano.

**M2. Le 32 tecniche di oggi diventano mosse, in inglese** (medio)
- Nomi inglesi a tutte; file spostati nella cartella nuova; le 16 di catalogo allineate alla riga del catalogo (Downpour senza cura, Quick Charge solo ricariche, Second Wind d'Aria per tutta la squadra, Needlestorm sul nemico vicino al cursore, Chomp sullo stato della mossa, Tail Sweep, Feather Dart e Battering Ram prendono l'elemento dalla parte del corpo). Hedgehog resta com'è fino alle barriere (M23). Nelle carte, negli élite e nelle prove i riferimenti vanno ai file nuovi.
- Nel gioco: le tecniche si chiamano in inglese; Downpour non cura più, Needlestorm si mira, Second Wind spinge tutta la squadra.
- Prova: `test_line_techniques` aggiornata ("Mosse di oggi: tutto come previsto"), più tutte le prove delle linee e degli élite.

**M3. I gruppi d'inizio completi: 19 mosse nuove** (grande)
- Coi dati (16): Flare, Flame Lance, Ripple, Sea Spray, Water Jet, Tremor, Sinkhole, Rend, Spore Burst, Tangle, Wind Shear, Slipstream, Static Pulse, Caltrops, Can Opener, Miasma. Con un po' di codice (3): Whiplash (più danno con la punta), Flurry (graffi a raffica su un nemico), Puffball (tre funghi che scoppiano).
- Nel gioco: ancora nessuno le usa (arrivano con M5), ma si vedono nella scena di prova.
- Prova: `test_moves_start.tscn` nuova: lancia ogni mossa da sola e controlla misure, danno, stato, effetto a schermo.

### Parte B — Quattro posti, scelta, apprendimento

**M4. Quattro posti e firme fisse** (grande)
- La Squadra tiene fino a 4 mosse per mostro; le firme hanno il loro posto e non si tolgono. A inizio run: firme dello stadio 1 più, per ora, le prime 2 del gruppo d'inizio. All'evoluzione arriva la firma dello stadio (non più la tecnica fissa di oggi); se i posti sono pieni, per ora prende l'ultimo posto di catalogo (la scelta vera arriva in M6).
- Nel gioco: il furetto parte con Riposte, Blaze Trail e Flame Lance; Tail Sweep non arriva più allo stadio 2; Flèche arriva allo stadio 3. La tartaruga parte con 4 mosse.
- Prova: `test_move_slots.tscn` nuova (posti, firme che non si tolgono, evoluzione di tutte le 8 linee); `test_evolution`, `test_wheel_two_levels` e le 8 `test_line_*` adattate.

**M5. Scelta delle 2 mosse a inizio run** (medio)
- Nella schermata di scelta, sotto ogni mostro scelto: le firme già sbloccate (col lucchetto) e il gruppo d'inizio, con clic o tasti per sceglierne 2; R ricomincia con le stesse.
- Nel gioco: si sceglie squadra, passive e mosse, e in partita si hanno quelle.
- Prova: `test_squad_select` allargata (scelte, ricomincia con R, mosse in squadra giuste); fotogrammi della schermata.

**M6. Mosse a livello: proposta alla pausa, sostituire o rifiutare** (grande)
- Sistema nuovo **Mosse** (`scripts/systems/moves.gd`): sa le liste, ascolta i livelli, tiene le mosse in attesa. Alla prossima pausa (carte del level-up, evoluzione o patto) compare "Scintillo può imparare Hot Breath": Impara (se c'è posto), Sostituisci (scegli quale: mai una firma), Rifiuta. Una firma che arriva coi posti pieni sceglie chi sostituire nella schermata dell'evoluzione. Una mossa sostituita perde ricarica e potenziamenti; se era in coda nel Focus esce dalla coda e il Focus torna.
- Nel gioco: al livello 3 del furetto, alla pausa dopo, la proposta. (Le mosse a livello non ancora scritte non si propongono finché non ci sono.)
- Prova: `test_learn_moves.tscn` nuova (proposta alla pausa giusta, impara, sostituisce, rifiuta, firma coi posti pieni, più mosse in attesa una dopo l'altra, niente doppioni).

**M7. Mosse da obiettivo** (medio)
- I conti degli obiettivi, nello stesso sistema, riusando il modo di contare delle imprese dell'evoluzione. In questo passo quelli che si contano già: rallentare 100 nemici, mandarne a terra 50, 30 morti mentre bruciano, corromperne 200, 30 presi dalle tagliole, batteria piena 20 volte, 50 morti sui rovi. Gli altri arrivano con la loro meccanica. Nell'HUD, sotto il mostro, il prossimo obiettivo ("Rallenta 37/100 → Downpour").
- Prova: `test_learn_moves` allargata con nemici messi a mano.

### Parte C — Carte e potenziamenti

**M8. Le carte nuove del mostro** (medio)
- Quote 15/30/25/15/15 in `progression.tres`; carta "mossa nuova" (una della lista che il mostro non ha, anche coi posti pieni: allora si sceglie chi sostituire); via le 32 carte di tecnica e `max_cards_per_monster`.
- Prova: `test_cards` riscritta (frequenze dei generi su migliaia di offerte, carta mossa nuova solo dalla lista, anche coi posti pieni).

**M9. Potenziamenti di numeri** (grande)
- Cinque tipi (danno, area, gittata, ricarica, durata), proposti solo se la mossa ha quel numero; al massimo 3 tipi per mossa, ognuno fino a 3 volte; numeri in un file di configurazione. Si applicano sulla copia base della mossa (come oggi le carte di tecnica), quindi non si sommano mai due volte alle statistiche. Persi se la mossa è sostituita. Nella lista del Focus e nell'HUD dei pallini per i potenziamenti presi.
- Prova: `test_upgrades.tscn` nuova; `test_stats` adattata.

**M10. Alterazioni: la struttura e quelle "di numeri"** (grande)
- Una risorsa per alterazione (famiglia, frase, cosa cambia); le 2 del gesto in un file unico per i 17 gesti, la propria nella mossa. Una volta sola, contano nei 3 tipi. In questo passo le famiglie che si fanno coi numeri: Scambio, Stato più forte (per gli stati che ci sono), Raffica (prima, ultima, per ogni altra, stesso elemento), per le mosse che esistono. Le altre (Forma, Finale, Scia) arrivano con i gruppi della Parte F.
- Nel gioco: escono carte come "Flare: se nella raffica c'è un'altra tecnica di Fuoco, area doppia".
- Prova: `test_alterations.tscn` nuova (ogni alterazione cambia quello che dice, e niente altro).

### Parte D — Le 8 meccaniche, una linea alla volta

Ogni passo: la meccanica, le firme che la usano, le passive nuove o cambiate della linea, gli obiettivi che ne dipendono, come si vede sullo sprite, la sua `test_line_*` aggiornata.

**M11. Lemure: la batteria e le firme nuove** (medio) — Blow a Fuse (svuota la batteria: più carica, più danno e area) e Stormcatcher (attira i fulmini, ogni colpo ricarica); Forked Lightning carica la batteria; Occhio della tempesta legata alla batteria piena; obiettivo "batteria piena 20 volte" → Overclock. Si parte da qui perché la batteria c'è già: è il modello per le altre.

**M12. Furetto: l'ardore** (medio) — fiamma sulla maschera che cresce con gli scatti delle tecniche e le stoccate a segno; più danno; Riposte la accende, Flèche la consuma tutta; Brace viva al posto di Impeto ardente; Passo ardente cambiata; obiettivi "ardore al massimo 5 volte" → Powder Keg e "bruciatura che cresce 5 volte" (con M19).

**M13. Colibrì: il battito** (medio) — aghi a segno (anche di Needlestorm) e calo; velocità d'attacco e di movimento; Wing Frenzy al massimo, Heartpiercer lo spende; Turbine al posto di Occhio del ciclone; obiettivo "battito al massimo per 60 s" → Downdraft.

**M14. Talpa: sotto e sopra** (medio) — la carica sotto terra (dallo stadio 2), spesa dallo Spuntone e dalle firme; le mosse di catalogo la fanno uscire senza spenderla; Fault Line più forte con la carica; Gallerie profonde al posto di Schegge; obiettivo "uscire 10 volte con la carica piena" → Ground Pound.

**M15. Tartaruga: l'esca e "all'amo"** (medio) — all'amo con Bear Trap e Luce esca; Bear Trap con armatura rotta (non più sanguinamento) e più forte su chi è all'amo; Clamp Down enorme all'amo; Esca nelle tagliole al posto di Carica e tagliola; obiettivo "50 all'amo morsi da Clamp Down" → Coup de Grâce.

**M16. Lumaca: i rovi che crescono** (grande) — scia e Bramble Patch che crescono col tempo; Unfurl li strappa (più forte coi rovi grandi), Frond Fan li fa crescere dove passa; Fiori di spine al posto di Corsa verde; obiettivo "rovi al massimo 20 volte" → Flytrap.

**M17. Tasso: la fame** (grande) — sale col tempo, cala sbranando; più danno; molto affamato esce dalla zona e insegue i non corrotti; Third Eye la fa salire, Ravage la sazia e lascia il corrotto (non più sanguinamento), Chomp la cala un po'; Stomaco senza fondo, Bava corrotta, Occhi sulle strisce al posto di Fame, Sangue cattivo, Ruggito; obiettivo "saziare 10 volte al massimo" → Wither.

**M18. Medusa: la medusa immortale** (grande) — quando il domatore sta per morire la medusa (dallo stadio 3) lo salva e torna polipo (stadio 1, posto di Maelstrom vuoto, mosse di catalogo tenute), poi ricresce rifacendo le condizioni più in fretta; Transfix e Maelstrom più forti con lo stadio; Ritorno veloce e Abbraccio; obiettivo "tornare polipo" → Ebb Tide. Serve che il domatore sappia che c'è chi lo salva (con un segnale, senza leggere le variabili della squadra).

### Parte E — Gli stati

**M19. Gli stati nuovi** (grande)
- Bruciatura che cresce, sbilanciato, indebolito (nuovo significato), confuso (il nemico colpisce chi ha vicino, anche gli altri nemici), carico, armatura rotta (dal "+danno preso" di oggi), corrotto (secondo la domanda 1); via il sanguinamento. Ogni mossa lascia lo stato del suo elemento (anche le 19 di M3 e quelle di oggi). Come si vedono sui nemici (shader dell'orda e icone). Tabella delle debolezze: Acqua debole a Terra. Le 12 reazioni di oggi adattate dove usano stati tolti (per esempio Ruggine).
- Prova: `test_enemy_states` riscritta, con 300 nemici con tutti gli stati per il tempo a frame; `test_types` per la tabella.

### Parte F — Le altre 37 mosse, a gruppi

Ogni gruppo: le mosse, le loro alterazioni di Forma, Finale e Scia (anche quelle delle mosse dello stesso elemento fatte prima), gli effetti a schermo, le righe nelle liste. Le mosse del corpo vanno col gruppo dove stanno nelle liste.

**M20. Fuoco e morso** (medio) — Hot Breath, Lava Flow, Fan the Flames (coi dati), Powder Keg, Wildfire (codice piccolo).

**M21. Acqua e occhi** (medio) — Rogue Wave, Evil Eye, Eye Beam (coi dati), Hot Spring (pozza sul domatore), Ebb Tide (il domatore ricorda il danno degli ultimi secondi).

**M22. Terra e artigli** (piccolo) — Upheaval, Ground Pound (coi dati).

**M23. Le barriere: Rampart e Hedgehog** (grande) — l'orda si ferma davanti alla barriera e la colpisce finché si rompe; vita e durata; anelli che restano dove nascono e spingono fuori chi è dentro; spinte e risucchi che si fermano contro la barriera; Hedgehog ferisce chi lo tocca. Prova con 300 nemici per il tempo a frame.

**M24. Natura e tentacoli** (medio) — Thorn Volley, Fairy Ring, Honeypot (coi dati), Grapple, Flytrap (codice piccolo).

**M25. Le evocazioni: Sproutlings e Shadow Brood** (grande) — creature che combattono da sole per qualche secondo (sistema nuovo, un file); i germogli si moltiplicano uccidendo; la covata costa vita al domatore.

**M26. Aria e Fulmine, con le ali** (medio) — Sirocco, Headwind, Wing Buffet, Downdraft, Dust Devil, Ball Lightning, Flash Step (coi dati), Overclock (codice piccolo).

**M27. Metallo** (medio) — Bayonet Charge, Railshot (coi dati), Ironclad, Coup de Grâce, Tripwire (codice).

**M28. Corruzione** (medio) — Contagion (coi dati), Blight, Bloodlust, Wither (codice piccolo).

### Parte G — Adattare il resto e provare tutto

**M29. Élite** (piccolo) — le 2 mosse di ogni élite secondo la domanda 4; numeri e aree come oggi. Prova: `test_elite_attacks`.

**M30. Patto** (medio) — il reclutato arriva con firme dello stadio 1 e le mosse decise con la domanda 5 (una pagina in più nella schermata del patto); le mosse a livello già superate in attesa per la prossima pausa. Prova: `test_pact_recruit` e `test_pact`.

**M31. Partita automatica e registro di playtest** (medio) — la partita automatica sceglie le mosse d'inizio, impara o rifiuta, prende potenziamenti; il registro scrive mosse imparate, sostituite, rifiutate e i potenziamenti. Wiki delle linee rigenerata.

### Parte H — Le 28 reazioni (deciso da Davide il 2026-12-04: dentro questo piano)

**M32. Reazioni: la struttura e le prime coppie** (grande) — le reazioni di `DESIGN.md` (28 coppie) al posto delle 12 di oggi: dati nuovi in `data/reactions/`, quelle che si fanno coi dati e gli stati di M19. Prova: `test_reactions` riscritta.

**M33. Reazioni con codice nuovo** (grande) — le coppie che hanno bisogno di un effetto nuovo, a gruppi per elemento, con gli effetti a schermo. Prova: `test_reactions`, con 300 nemici per il tempo a frame.

**M34. Reazioni della Corruzione e controllo finale** (medio) — le 7 della Corruzione (la tabella ne ha 7, alcune righe dei documenti dicono "per ora nessuna": vale la tabella), i bersagli e i segni; aggiornate le righe di `DESIGN.md` e `MOSTRI.md` che dicono "nel codice le 12 di prima".

**M35. Prova generale** (medio) — tutte le scene di prova; partite automatiche complete con tutte e 8 le linee, tutte e 3 le classi e il patto; video; aggiornati `DESIGN.md` e `MOSTRI.md` dove dicono "nel codice c'è ancora...". Poi Davide gioca e decide.

**Tappe dove Davide può già giocare:** dopo M6 (si scelgono e si imparano mosse), dopo M10 (carte e potenziamenti), dopo M18 (tutte le meccaniche), dopo M28 (tutte le mosse).

---

## Risposte di Davide (2026-12-04)

1. Il doppio taglio della Corruzione viene dallo **stato** corrotto (tecniche e passive); il segno resta un segno come gli altri.
2. La carta "mossa nuova" propone le mosse del gruppo d'inizio non scelte e quelle a livello (anche di livello più alto); non quelle da obiettivo.
3. "3 tipi per mossa" in tutto, mescolando numeri (ognuno fino a 3 volte) e alterazioni (una volta).
4. Le firme prendono solo potenziamenti di numeri; gli élite tengono le 2 mosse di oggi col nome nuovo.
5. Il reclutato arriva con le firme dello stadio 1 e 2 mosse del gruppo d'inizio scelte dal giocatore (pagina in più nel patto); le mosse a livello già superate si propongono alle pause successive, una per pausa.
6. Una mossa rifiutata non torna da sola (la carta "mossa nuova" può riproporla); gli obiettivi contano da quando il mostro è in squadra.
7. Le 28 reazioni sono **dentro questo piano** (Parte H, M32-M34).
8. Il tasso ha il morso dallo stadio 1.

Contraddizioni della sezione 5: dove due documenti dicono cose diverse vale il più recente (per esempio Thunderhead attorno al mostro, come nel catalogo; Frond Fan e Unfurl come nella scheda), e le righe vecchie si correggono nel passo che tocca quella parte.

## 4. Domande per Davide (risposte sopra)

1. **Il corrotto: è il segno o lo stato?** `DESIGN.md` dice in due posti cose diverse: "un nemico colpito dalla Corruzione, *finché porta il suo segno*, prende più danno e ne fa di più" (Elementi) e "Corrotto: lo danno solo le tecniche" (Stati). Oggi nel codice il doppio taglio viene dal **segno**, quindi lo mettono anche i graffi del tasso. *Proposta:* il doppio taglio diventa lo **stato** corrotto (tecniche e passive); il segno della Corruzione resta solo un segno, per le reazioni e per la regola dei bersagli.
2. **La carta "mossa nuova": quali mosse può proporre?** *Proposta:* quelle del gruppo d'inizio non scelte e quelle a livello (anche di livello più alto); **non** quelle da obiettivo, che restano il premio dell'obiettivo.
3. **I "3 tipi per mossa" contano insieme numeri e alterazioni?** `MOSSE.md` dice "al massimo 3 tipi" e poi "ogni mossa ha 3 alterazioni... la regola dei 3 tipi torna". *Proposta:* 3 tipi in tutto per mossa, mescolando numeri (fino a 3 volte) e alterazioni (una volta).
4. **Le firme si potenziano? E quali mosse usano gli élite?** Le firme non hanno alterazioni scritte. *Proposta:* le firme prendono solo i potenziamenti di numeri. Per gli élite: tenere le 2 di oggi, col nome nuovo (furetto Flèche e Tail Sweep, medusa Maelstrom e Downpour, talpa Undermine e Crystal Shower, lumaca Bramble Patch e Frond Fan, colibrì Feather Dart e Heartpiercer, lemure Skybolt e Thunderhead, tartaruga Battering Ram e Hedgehog come colpo attorno a sé, tasso Ravage e Grave Burst): sono già provate e tutte fanno danno; molte firme invece non fanno danno (Wing Frenzy, Third Eye, Riposte, Blow a Fuse).
5. **Il reclutato del patto con che mosse arriva?** *Proposta:* le firme dello stadio 1 e **2 mosse del gruppo d'inizio scelte dal giocatore** in una pagina in più del patto; le mosse a livello già superate (riparte al livello di chi sostituisce) gli vengono proposte alle pause successive, una per pausa.
6. **Una mossa rifiutata torna?** E gli obiettivi contano dall'inizio della run per tutti? *Proposta:* rifiutata non torna da sola, ma la carta "mossa nuova" può riproporla; gli obiettivi contano da quando il mostro è in squadra (un reclutato riparte da zero, come per le imprese dell'evoluzione).
7. **Le 28 reazioni: in questo piano o in un piano a parte?** *Proposta:* piano a parte, dopo questo (sono tanto lavoro e quasi tutte nuove); qui si adattano solo le 12 di oggi agli stati nuovi.
8. **Il tasso e il morso.** Ha Chomp (morso) nel gruppo d'inizio, ma nella scheda il morso compare allo stadio 3 ("la bocca mostruosa"), e le mosse del corpo le impara solo chi ha la parte. *Proposta:* il tasso ha il morso dallo stadio 1 (il cucciolo morde già; allo stadio 3 la bocca diventa mostruosa).

---

## 5. Contraddizioni e cose vecchie trovate nei documenti

- `MOSSE.md`, introduzione e sezione 7: "le schede vanno ancora riscritte" / "non sono ancora state riscritte"; ma le domande aperte e il diario dicono che sono riscritte (2026-12-03).
- `MOSSE.md`, sezione 2: Potenziamento "c'è solo Inchino" e mira "Bersaglio: nuova"; nel codice ci sono Slancio, Frenesia, Scintilla a tutti e il colpo singolo del Colpo al cuore, e Inchino non c'è più.
- `MOSSE.md`, sezione 5: "Lo **stato in più** e il cambio di forma si prendono una volta sola", ma la famiglia è stata rinominata **Stato più forte**; e non è scritto che anche finale, scia, scambio e raffica si prendono una volta sola (lo si capisce).
- `MOSSE.md`, sezione 5: i "3 tipi per mossa" e le "3 alterazioni per mossa" (domanda 3).
- `DESIGN.md`, I mostri: "a inizio run ne sceglie **almeno** 2"; `MOSSE.md`: "sceglie 2".
- `DESIGN.md`, Elementi e Stati: il corrotto dal segno o dallo stato (domanda 1).
- `DESIGN.md`, Architettura: `sim_speed` 0,15 in Focus; ora è 0,1.
- `DESIGN.md`, Domande aperte, e `MOSTRI.md`, "Aperto su tutte le schede": "Le reazioni della Corruzione: per ora nessuna"; la tabella delle reazioni ne ha 7.
- `DESIGN.md`, Level-up: l'esempio "Colata lascia terreno ardente per 6 s" usa una tecnica che non c'è più (sarebbe Lava Flow).
- `MOSTRI.md`, inizio: "entra nel gioco dopo il gate della fase 2, coi 6 mostri di oggi" e la regola "4 tecniche, una per stadio": vecchie. Righe 55-58: pezzo di tabella orfano dopo l'elenco "Aperto su tutte le schede".
- `MOSTRI.md`, tasso: Chomp nel gruppo d'inizio ma il morso arriva allo stadio 3 (domanda 8).
- `MOSTRI.md`, furetto: Chomp al livello **11**, tutte le altre liste usano 3, 6, 9, 12 (forse voluto).
- `MOSSE.md`, catalogo del Fulmine: Thunderhead "cadono fulmini attorno **al mostro**"; nel codice il Temporale cade attorno **al domatore**. Seguirei il catalogo (approvato dopo).
- `MOSSE.md`, sezione 8 (lumaca): "le firme fanno crescere di colpo tutti i rovi del campo, o li raccolgono"; la scheda dice Frond Fan li fa crescere **dove passa** e Unfurl strappa quelli **attorno**. Vale la scheda, più recente.
- `MOSSE.md`, Metallo: "Il Panico della tartaruga funziona con qualunque mossa di controllo", ma nella lista della tartaruga non c'è nessuna mossa che terrorizza: Panico funziona solo con un tasso (o un'altra linea che terrorizza) in squadra. Non è un errore, ma da sapere.
- `DESIGN.md`, Stati: "Nel codice ci sono ancora gli stati di prima"; Debolezze: "nel codice c'è la tabella di prima"; Reazioni: "nel codice le 12 di prima". Vero ancora oggi: vanno aggiornate quando questo piano li cambia.

---

## 6. Rischi: cosa si rompe di sicuro

- **Le prove delle linee** (`test_line_furetto` ... `test_line_tasso`, `test_line_techniques`) lanciano le tecniche di oggi per stadio e coi nomi italiani: vanno riscritte quasi tutte, passo dopo passo (M2, M4, e ogni meccanica).
- **`test_passives`** (16 passive), **`test_evolution`** (la tecnica nuova a ogni stadio), **`test_cards`** e **`test_stats`** (le 32 carte di tecnica), **`test_wheel_two_levels`** (i mostri di prova `talpa_4_tecniche`, `lemure_3_tecniche`), **`test_monster_levels`**, **`test_squad_select`**, **`test_enemy_states`** (sanguinamento), **`test_reactions`**, **`test_attack_effects`** (riferimenti ai file delle tecniche).
- **Élite**: `test_elite_attacks` (422 controlli) e `test_elite_hooks` puntano ai file delle tecniche e al "x2 del Colpo al cuore"; vanno ricollegati in M2 e rivisti in M29.
- **Patto**: `test_pact_recruit` (218 controlli) controlla le tecniche del reclutato e fa lanciare la Piuma tagliente; si rompe in M2 (nomi) e M4 (posti), e va rifatto in M30.
- **Partita automatica e registro**: `test_autoplay` e `playtest_log.gd` sceglieranno e scriveranno cose nuove; finché M31 non è fatto, la partita automatica usa le prime mosse del gruppo d'inizio.
- **Effetti a schermo**: ogni mossa nuova va nella libreria di `attack_effects.tres` e, se a volume, anche in `volume_effects.tres` (stesso ordine di `library`); le scene nuove che li usano vanno collegate con `tools/wire_volume_effects.py`.
- **Regola 6 (funzioni di domanda)**: alcune alterazioni potrebbero volerne di nuove (per esempio "il nemico con meno vita vicino al cursore" per Coup de Grâce, "quello con lo stato più forte" per Chomp). Le chiederò passo per passo, provando prima coi segnali.
- **Fps**: confuso (nemici che si colpiscono fra loro), barriere ed evocazioni toccano il ciclo dell'orda con 300 nemici; ogni passo che lo tocca misura il tempo a frame.
- **Il Focus**: con 4 mosse per mostro e 25 Focus a mossa il giocatore ne userà comunque poche per raffica (già notato al passo 24); da sentire giocando.
- **Lunghezza**: sono 32 passi, molti grandi; il boss arriva dopo. Se serve accorciare, la Parte F si può fare per prima solo per le mosse a livello (22), lasciando gli obiettivi (15) e le alterazioni di codice a dopo.

---

## Da decidere con Davide (raccolto al passo M35, 2026-12-05)

Le scelte che i passi M8-M34 hanno fatto da soli, scritte nel diario come "da confermare con Davide", qui raggruppate e senza doppioni (il dettaglio è nella voce del diario del passo). **Tutti i numeri** delle mosse, delle meccaniche, degli stati e delle reazioni sono segnaposto scelti dai passi: non sono ripetuti sotto.

**Carte, potenziamenti e alterazioni (M8-M10)**
- Carta "mossa nuova": con un posto libero si impara subito, senza schermata; coi posti pieni la schermata si apre su "chi lascia il posto?" ed Esc o Rifiuta buttano la carta; la mossa è scelta a caso fra quelle possibili; al massimo una "mossa nuova" e un potenziamento per mostro in un'offerta; una mossa presa con la carta non si ripropone col livello.
- Potenziamenti: l'area e la durata contano anche per stordimento e terrore, non per lo stato dell'elemento (quello è l'alterazione "Stato più forte"); la bruciatura non cresce col danno; la carta sceglie prima la mossa, poi il numero; i colori dei tipi (danno rosso, area verde, gittata azzurro, ricarica giallo, durata viola).
- Alterazioni: "area doppia" = raggio doppio; una pioggia che "dura il doppio" fa anche il doppio dei colpi; quando una Raffica scatta si vede solo nel colpo (nessun segno a schermo).
- Mancano nei documenti: lo Scambio "scatta su tutti quelli vicini" per Puffball, Caltrops e Tripwire (lo fanno già: oggi hanno un'alterazione in meno) e lo Scambio di Feather Dart (la piuma trapassa già senza perdere danno): servono alterazioni diverse.
- Da guardare: Puffball con la Forma della trappola arriva a 9 funghi (forse troppi); il Finale del risucchio non lo usa nessuna mossa del gioco; il cono diventato cerchio perde la Raffica "lungo il doppio" e i potenziamenti di gittata; la Forma del potenziamento per un mostro solo (o Fleetfoot) vorrà numeri suoi.

**Le meccaniche (M11-M18)**
- Lemure: Blow a Fuse è un cerchio attorno a lui, senza mira, e con la batteria vuota fa un piccolo colpo; Forked Lightning carica per ogni nemico della catena; con Occhio della tempesta la batteria piena resta piena finché Blow a Fuse non la svuota.
- Furetto: la stoccata accende l'ardore una volta anche se trapassa più nemici; "da fermo" = senza scatti né stoccate a segno; l'ardore fa crescere tutto il danno della tecnica (anche fuoco a terra e scia); con Brace viva riparte da metà anche dopo Flèche.
- Colibrì: conta ogni ago a segno; Wing Frenzy porta il battito al massimo ma non lo tiene; il battito non accelera gli scatti; Heartpiercer a battito zero fa il danno di prima.
- Tartaruga: "all'amo" vale dal colpo dopo (la tagliola che lo mette non fa già il danno forte); il moltiplicatore vale per i colpi, non per il danno nel tempo; la tessera di all'amo è tonda e arancione; con Esca nelle tagliole i nemici camminano verso la tagliola.
- Talpa: la carica non cala da sola; "uscire con la carica piena" conta una volta per carica (qualunque cosa la faccia uscire); Riemersione fa il suo colpo normale, la carica va allo Spuntone.
- Lumaca: Unfurl è più forte secondo la crescita media dei rovi strappati, non quanti; Radici profonde = punti dai suoi rovi negli ultimi 0,6 s; l'obiettivo "rovi al massimo 20 volte" si fa in meno di un minuto camminando (forse da alzare).
- Medusa: dopo il salvataggio il domatore ha metà vita anche se prima ne aveva meno; il posto di Maelstrom resta libero come gli altri e Maelstrom perde le sue carte; da polipo tiene la passiva dello stadio 3 finché ricrescendo non sceglie di nuovo; l'Abbraccio = nessun colpo tocca il domatore; "ricresce più in fretta" contato in livelli da dove è tornata.
- Tasso: "sbranare" = uccidere coi graffi; la caccia si spegne più in basso di dove si accende; Bava corrotta letta come "i graffi del tasso affamato danno lo stato corrotto, per 8 s"; il bersaglio della caccia arriva con una coppia di segnali, non con una funzione di domanda.

**Le mosse (M20-M28)**
- "Segue il mostro / il domatore" = l'area resta alla stessa distanza e dalla stessa parte; Powder Keg è un colpo che scoppia dopo, non una mina da far scoppiare; Ground Pound è il balzo di Flèche senza fiamme; il colpo quando Sinkhole si richiude vale 1,5 volte il lancio.
- Hot Spring non fa danno e la pozza resta dove era il domatore; Ebb Tide ridà la vita persa negli ultimi 4 s, una volta sola; "protegge metà" = lo scudo para metà, la pozza cura metà, Ebb Tide ridà metà.
- Barriere (Rampart, Hedgehog): fermano solo i corpi dei nemici (colpi, creature evocate, domatore e mostri passano; le spinte e i risucchi si fermano contro); l'anello è pieno; le spine feriscono chi le colpisce; il Finale scoppia solo se la barriera è rotta; la carta Durata alza anche la vita; i balzi degli élite non si fermano contro.
- Thorn Volley: una spina, un nemico; Honeypot non fa danno; Grapple trascina fino a 1,2 dal mostro; Flytrap "mangia" ogni volta che si chiude su qualcuno.
- Overclock vale per la prossima tecnica di un mostro qualunque entro 10 s; Dust Devil tiene confuso chi è dentro; Slipstream e Wind Shear coi Finali non fanno danno; due catene di Forked Lightning ripartono dal primo nemico.
- Evocazioni: cacciano solo nel cerchio mirato, non hanno vita e nessuno le colpisce; i germogli nati uccidendo spariscono con gli altri; contano solo le uccisioni dei morsi; Shadow Brood costa il 5% della vita al lancio, mai fino a morire, e lo scudo non lo para; gli sprite segnaposto sono di due linee del secondo giro.
- Metallo: Ironclad è lo scudo di Bubble Guard che para metà (uno scudo alla volta); la soglia del colpo di grazia si guarda dopo il colpo, sulla vita massima della specie; il filo di Tripwire è lungo quanto la gittata.
- Corruzione: Contagion parte dal nemico più vicino al tasso; Bloodlust = Potenza x1,5 a tutta la squadra, e il prezzo vale per i colpi dei nemici; Wither toglie anche 10 di danno fisso; chi "corre" (Blight, Grave Burst con lo Scambio) non ha un segno a schermo.

**Élite, patto e partita automatica (M29-M31)**
- Élite: con la folla attorno al domatore, Fioretto e Fortezzuga a volte usano due volte di fila la mossa lunga, perché la corta non arriva. Se l'élite deve prima avvicinarsi, è un cambio della regola di E3.
- Patto: la pagina delle mosse del reclutato viene dopo "chi lasci", con le prime 2 già scelte (Invio subito = come prima); riaprendola riparte dalle prime 2.
- Partita automatica (solo per le prove): le scelte di base e i loro pesi, il muro di Rampart a 3,5 dal domatore, le mosse col prezzo in vita rimandate sotto il 60%.

**Le reazioni (M32-M34)**
- Incendio brucia chi è entro un raggio, non a catena; Detonazione senza bruciatura scoppia lo stesso, piano; Ruggine raddoppia anche gli stati appena messi, non il carico; Corrente: la pozza dà solo il carico; Sabbie mobili tolgono la vita massima a poco a poco finché si resta dentro.
- Vampata colpisce di nuovo (con linee e coni chi era dentro prende due colpi); Risacca ripete solo il colpo di lancio; i proiettili non fanno reagire; Rigoglio rinnova aree, rovi, tagliole ed evocazioni ma non pozze, esche e sfere; Calamita attira solo i proiettili; Affilatura dimezza il prezzo per 6 s di gioco.
- Vapore fa vagare anche gli élite, Fusione non li salda; Vetrificato si rompe solo coi colpi; l'albero è un ostacolo che la folla aggira, non una barriera; la Tempesta curva sempre dalla stessa parte.
- Mutazione dura finché il nemico non muore; Oblio conta anche il segno che fa reagire; Escrescenza: il danno sale fino al triplo, la zona non si allarga; Ritorno: i nemici tornano sempre dov'erano e le tecniche della squadra lanciate in quei secondi ripartono da capo; Fermo immagine: chi è fermo non prende danno da niente.
- Regola fra stati che si sommano: lo stato che tiene fermo vince sui movimenti.
- Regola 6: per la regola dei bersagli della Corruzione `nearest_enemy_position` ha un argomento in più, invece di una funzione di domanda nuova. Va bene così?

**Cose da sapere (non sono scelte, ma restano aperte)**
- Mosse dei cataloghi che non sono in nessuna lista delle 8 linee e quindi non sono state scritte: Snap, Rolling Stone, Standing Stones, Undertow, Bloom, Fleetfoot, Parry, Bodyguard.
- Effetti a schermo e suoni propri mancano per molte cose nuove (fiamma dell'ardore, all'amo, salvataggio della medusa, uscita carica della talpa, strappo dei rovi, quasi tutte le reazioni nuove): oggi riusano la libreria.
- Nella lista del Focus le firme che dipendono dalla meccanica (Flèche, Heartpiercer, Ravage, Unfurl, Clamp Down, Blow a Fuse, Fault Line, Undermine) non dicono quanto farebbero adesso; la mira di Flèche, di Tremor dal domatore e di Thunderhead non mostra le modifiche della meccanica o delle alterazioni; il muro di Rampart non ha un'anteprima a forma di muro.
- La partita automatica non sceglie le passive d'inizio, non sa usare in modo furbo Coup de Grâce, Honeypot e Tripwire, e non sceglie apposta le coppie delle reazioni.
- La classe Specialista con gli 8 elementi (domanda aperta di `DESIGN.md`): con mostri di un elemento solo la sua serie dello stesso elemento è quasi impossibile.
- Visti nella prova generale (M35): Chomp dice "ogni morso cala la fame" anche in mano a chi non ha la fame; nel Focus, con la camera bassa, i numeri dei colpi vicini alla camera diventano enormi e coprono la scena; la partita automatica senza cure muore verso i 2 minuti (non schiva: la difficoltà va sentita giocando).
