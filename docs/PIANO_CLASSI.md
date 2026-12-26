# Il round del duello e le tre classi

*Progetto e piano a passi, 2026-12-24. Parte dallo scheletro nuovo del duello deciso da Davide lo stesso giorno (`DESIGN.md`, "Il boss: duello a turni") e ci costruisce sopra le classi, decise con lui una domanda alla volta. **Approvato da Davide il 2026-12-24 ("Approvo il progetto"), e la struttura intera il 2026-12-25 ("Approvo, costruisci"). S1, S2 ("Vai con S2") e S3 ("Vai con S3") sono fatti il 2026-12-25, S4 ("Vai con S4"), S5 ("Vai con S5") e S6 ("Si sente, vai con S6") il 2026-12-26: il piano è finito**. Il piano di lavoro di S1 è in `docs/superpowers/plans/2026-12-24-round-s1-tre-azioni.md`.*

Le scelte sono segnate così: **[Davide]** = decisa da lui; **[Proposta]** = di Claude, da correggere se non va. **I numeri sono tutti segnaposto**, e stanno nei file di dati.

## 1. A cosa serve

Oggi nel duello agiscono tutti, sempre, e scegliere la classe cambia poco. Vogliamo:

- un round in cui **ogni azione è una rinuncia**;
- tre classi che si giocano in tre modi diversi, **con la stessa logica nell'orda e contro il boss**.

**È riuscito se**, cambiando classe, cambia quello che pensi prima di agire, e non solo quanto danno fai.

**Non deve succedere:**

- che convenga stare fermi ("uno manco gioca e vince?" **[Davide]**);
- che una classe sia più forte perché ha più azioni;
- che ci sia un round sempre uguale che va bene ogni volta.

**Non si tocca adesso.** Mosse, ordini, effetti delle reazioni e interventi di oggi sono provvisori **[Davide]**: qui si costruiscono le regole che stanno sotto. La reazione del domatore si vede più avanti **[Davide]**: fino ad allora nel turno del boss il domatore non reagisce, e il tasto a tempo resta com'è.

## 2. Il round

**Tre azioni, per tutte le classi e con qualsiasi numero di mostri [Davide].**

| Cosa | Quanto costa | |
| --- | --- | --- |
| Far agire un mostro | 1 azione | Ogni mostro al massimo una volta a round, con tutte le classi **[Davide]** |
| Dare un ordine | 1 azione **[Davide]** | Al massimo un ordine a round **[Proposta]**, come oggi |
| All-Out | niente **[Davide]** | Non chiude più il round, e non toglie le azioni ai mostri |

- Il round si può **chiudere quando si vuole**, anche con azioni avanzate. Quelle avanzate si perdono **[Proposta]**.
- Il round passa da solo al boss quando non c'è più niente da fare: azioni finite e All-Out non pronto. Se l'All-Out è pronto il gioco aspetta **[Proposta]**.
- Chi è a terra non agisce. Le azioni restano 3 anche con un KO.

**Chi prepara non chiude [Davide].** Una mossa che chiude prende il bonus solo se in quel round ha preparato **un altro** mostro.

- **Una chiusura vuole la preparazione giusta [Davide, 2026-12-25]**, non una qualsiasi. Una preparazione lascia il boss in uno di pochi stati, circa tre, non legati a un elemento, così qualunque mostro può aiutarne un altro; ogni chiusura ne vuole uno **[Proposta]**. Quali sono, più avanti.
- Con lo Stratega la prima preparazione deve essere quella giusta; quelle in più contano qualunque sia il loro stato **[Proposta]**: se no, con quattro mostri, il suo colpo enorme non riuscirebbe quasi mai.
- Quando si costruisce S2 ogni mossa di oggi riceve uno stato provvisorio, assegnato da Claude, che si cambia nei dati. *(Le misure fatte sullo scheletro usavano "qualsiasi apre qualsiasi": vanno rifatte.)*
- La preparazione vale fino alla fine del round, e la prima chiusura non la consuma: una preparazione può aprirne due **[Proposta]**. Da un round all'altro il ponte restano le reazioni **[Davide]**.
- Finché le mosse sono quelle provvisorie, tutte le chiusure che fanno danno prendono **lo stesso bonus** (+60%), al posto delle condizioni che hanno oggi **[Proposta]**. Quello che consumavano (tacche, stati, l'amo) lo consumano **solo quando chiudono davvero**: se nessuno ha preparato i rombi restano **[Davide, 2026-12-25]** (stati e amo allo stesso modo: [Proposta]).

**La guardia [Davide].** Nel turno del boss chi è rimasto fermo interviene a forza piena, chi ha già agito a metà. Non dà altri premi: è un aiuto per chi resta fuori, non un motivo per stare fermi.

- "Metà" vuol dire metà dei numeri: danno tolto, danno fatto, cura, scudo. Gli effetti che ci sono o non ci sono (non può andare KO, un colpo perso, uno stato) restano interi **[Proposta]**.
- L'All-Out non conta come azione dei mostri: non toglie la guardia **[Proposta]**.

**Com'è costruita S3 (2026-12-25).** La metà è un numero, `acted_help_share` di `duel.tres` (1 = guardia spenta). Quando si sceglie chi interviene si legge accanto al nome ("è rimasto fermo: a forza piena", "ha già agito: a metà forza"), nelle caselle dei mostri ("forza piena") e sulla carta ("Metà forza."); i numeri di come finirà sono già quelli veri. "Passa al boss" ricorda che chi è rimasto fermo aiuta a forza piena.

**Com'è costruito S2 (2026-12-25).** I tre stati sono **spiazzato**, **distratto** e **logorato** (file in `data/duel_openings/`). Chi lascia e chi vuole cosa sta in `tools/duel_openings.py`, che scrive il campo `opening` delle mosse e misura quanto si aiutano le squadre. Con quattro mosse a caso allo stadio 3, una coppia che si apre c'è nel 94% delle squadre da 2, nel 99% da 3 e nel 100% da 4; allo stadio 1 nel 76%, 96% e 99%. Unfurl e Blow a Fuse, che vivevano solo delle loro tacche, partono da 26 di danno invece di 10 e 12 **[Proposta]**.

**Cosa dice la carta.** Chi prepara nomina le chiusure dei compagni che apre: solo quelle che si potranno pagare, o, se nessuna, quanto Focus mancherà ("apre Flèche, ma poi mancano 35 Focus"). Chi chiude dice quale stato aspetta, e quando nessuno può più prepararlo ("nessun compagno può più lasciarlo spiazzato").

**Le tacche dei mostri (Davide, 2026-12-25: "i rombi restano se nessuno ha preparato").** Una chiusura non preparata fa il danno normale e non spende niente; preparata, fa il colpo forte e spende tutto. Da guardare quando si rifanno le mosse: quanti rombi si hanno non cambia più quanto è forte la chiusura (il +60% è uguale per tutte), quindi spenderli resta solo un prezzo. E la fame del tasso, che a 5 scopre il domatore, si sazia solo con una Ravage preparata.

**Misurato a S3: la combinazione rende poco.** Chi la cerca sempre e chi quasi mai vincono uguale e negli stessi giri, con 2, 3 e 4 mostri (differenze sotto il giro): una mossa che prepara fa meno danno, e il +60% ripaga solo quello. Provato +100%: chi la cerca finisce circa mezzo giro prima. Il numero non è stato toccato: lo decide Davide, o si rivede con le mosse rifatte. Con 2 mostri si apre il 50-60% delle chiusure (80% con 3, quasi 90% con 4) e un duello su quattro finisce senza nemmeno una.

## 3. Le tre classi

La classe decide **fra quanti mostri si dividono le tre azioni**, e in cosa la squadra è più brava. Nell'orda è lo stesso conto: la raffica del Focus ha tre posti.

| Classe | Mostri in campo | È brava a | Il suo momento forte |
| --- | --- | --- | --- |
| **Cacciatore** | 2 | Mettere a terra | Quando il nemico cade |
| **Specialista** | 3 | Dare il cambio | Quando un mostro rientra |
| **Stratega** | 4 | Far lavorare i mostri insieme | L'ultimo colpo, dopo che gli altri hanno preparato |

*Tutta la tabella è **[Davide]**. Rispetto a prima di S4 Stratega e Specialista si sono scambiati il numero di mostri, e lo Specialista non premia più lo stesso elemento. Il suo nome si può cambiare: aperto.*

### Le regole

| Classe | Nell'orda | Nel duello |
| --- | --- | --- |
| **Cacciatore** | I nemici a terra subiscono molto più danno dalla squadra (+50%) | Lo stesso col boss a terra (+50%) |
| **Specialista** | Un mostro che ha saltato una raffica fa più danno con la prima mossa di quella dopo (+40%) | Un mostro che non ha agito in un round fa più danno con la mossa di quello dopo (+40%) |
| **Stratega** | L'ultima mossa della raffica fa più danno per ogni mostro **diverso** che ha lanciato prima (+15% ciascuno) | Una chiusura fa più danno per ogni compagno **in più** che ha preparato in quel round (+120%, che si somma al +60% di tutti: quasi il triplo) |

*I vantaggi sono **[Davide]**, i dettagli qui sotto **[Proposta]**.*

**Cacciatore**
- **La terza azione è del domatore.** I mostri sono due e agiscono una volta sola **[Davide]**, quindi la terza azione può essere solo un ordine. La sua scelta è *quale* ordine, e più avanti se darlo o tenersi la reazione del domatore, che c'è solo nei round senza ordini **[Davide]**. Fino a quando non ci sono reazione e ordini nuovi, il suo round è il meno vario dei tre: lo sappiamo.
- Il vantaggio a terra vale per attacchi base e mosse, non per l'All-Out, che sui nemici a terra è già più forte.
- Il boss a terra subisce già più danno da tutti: questo si aggiunge a parte, fuori dal tetto comune di +100%, altrimenti non si sentirebbe.
- Nell'orda i nemici restano a terra più a lungo, come oggi: serve tempo per approfittarne.

**Specialista**
- Il vantaggio è di **un mostro solo** per round o per raffica, anche se rientrano in due: il primo che lancia.
- Si prende solo **agendo**. Chi resta fermo ancora non accumula niente.
- Non conta chi era a terra: un KO non è una pausa.
- Nell'orda una raffica conta come "saltata" solo se aveva almeno due mosse. Altrimenti basterebbe alternare due mostri, una mossa alla volta.
- Nell'orda vale anche per chi **entra dalla riserva**. Nel duello la riserva non c'è, come oggi.

**Stratega**
- Nel duello la prima preparazione apre la chiusura come per tutti; la seconda la fa crescere. Quindi ogni round sceglie: una preparazione e due chiusure medie, o due preparazioni e una enorme. **Le due strade devono rendere più o meno uguale**: a decidere sono Focus, debolezze e chi conviene lasciare in guardia. *(Conto sulla carta con una chiusura da 40 e preparazioni da 8: 136 contro 128. Con un secondo +60% la enorme avrebbe perso sempre.)*
- **"Tutti insieme", il suo ordine di oggi, si spegne** finché non rifacciamo gli ordini: chiede che agiscano tutti, e con 4 mostri e 3 azioni è impossibile. Restano gli ordini comuni.
- Nell'orda conta quanti mostri diversi hanno lanciato, non quanti ne ha in campo. *(La regola di oggi chiede che lancino tutti: con 4 mostri e 3 posti non scatterebbe mai.)*

### Come si sente un round nel duello

- **Cacciatore.** Agiscono tutti e due e avanza un'azione per un ordine: è la classe in cui il domatore comanda ogni round. Tiene le mosse forti per quando il boss cade.
- **Specialista.** O agiscono tutti e tre, o dà un ordine e uno riposa. Chi riposa fa la guardia a forza piena e nel round dopo torna più forte.
- **Stratega.** Ne sceglie tre su quattro. Se dà un ordine restano due azioni: un ordine gli costa il colpo enorme.

### Carica e All-Out delle classi

Le regole di prima erano dell'idea vecchia. Fino a quando non le rifacciamo **[Proposta]** (nella partita da S4):

- **Cacciatore:** come oggi.
- **Stratega:** come prima, ma il premio "hanno lanciato tutti" è diventato "hanno lanciato tre mostri diversi".
- **Specialista:** la serie dello stesso elemento non c'è più. Carica con la regola base, uguale per ogni mossa, e il suo All-Out è quello normale.

Nel duello la carica è già uguale per tutti e resta così.

### La brughiera

I posti seguono la classe da soli: lo Stratega parte con 4 in campo e 1 in riserva, lo Specialista con 3 e 2 e può trovare un posto in più. Anche il Cacciatore può arrivare a 4 mostri: le azioni restano 3 e la sua regola resta la sua, quindi non diventa uno Stratega.

### Nell'orda, chi ha più mostri

Ogni mostro fa lo stesso danno con tutte le classi **[Davide]**, quindi lo Stratega attacca con il doppio dei mostri del Cacciatore (prima succedeva con lo Specialista). A S4 si misura con le partite automatiche quanti nemici batte ogni classe al minuto. Se il Cacciatore resta molto indietro si alza **la sua regola**, il danno a chi è a terra, non il danno dei mostri **[Proposta]**.

**Misurato a S4 (2026-12-26).** Partite automatiche con 250 nemici sempre in campo, quattro squadre, 5 minuti veri ognuna, una partita per caso (quindi numeri larghi). Nemici battuti per minuto di partita, in media: **Cacciatore 1490, Specialista 1650, Stratega 1850**. Il Cacciatore, con metà dei mostri, sta un quinto sotto lo Stratega: non è "molto indietro", quindi il suo +50% resta. A +100% salirebbe a circa 1650. Fra una squadra e l'altra ci sono differenze più grandi (da 1200 a 2100) che fra una classe e l'altra. Nell'arena normale non si vede differenza: tutti battono tutto quello che arriva.

**Com'è costruita S4 (2026-12-26).** I conti della raffica stanno in un pezzo solo, `ClassBurst`: quello che si legge e quello che colpisce passano dallo stesso conto. Scelte fatte da Claude, da confermare giocando:

- Se rientrano in due, appena uno è in coda "RIENTRA" sparisce dall'altro: il premio è uno per raffica. Chi resta fuori ce l'ha per la raffica dopo.
- Un mostro che torna da un passaggio "Vai tu!" vale come chi entra dalla riserva.
- Una mossa che non fa danno consuma lo stesso il premio (è "la prima mossa"), e nella coda non mostra la percentuale.
- Il +50% del Cacciatore non vale per bruciature e aree che restano a terra, come il danno in più di sempre a chi è a terra.
- La mossa gratis di un cimelio è una raffica sua: non diventa il colpo finale, ma se la fa chi rientra prende lei il +40%.
- Le frasi della classe parlavano solo dell'orda; da S5 ce n'è una anche per il duello.

**Com'è costruita S5 (2026-12-26).** Le tre regole stanno in un pezzo del duello, `DuelClass`: carta e colpo chiedono lì, quindi quello che si legge è quello che succede. I numeri del duello sono nei dati della classe, separati da quelli dell'orda. Interruttore: `class_rules` in `duel.tres`. Scelte fatte da Claude, da confermare giocando:

- Il +50% a terra vale anche per quello che le mosse lasciano in campo e per gli interventi, come il danno in più di sempre a chi è a terra; non per l'All-Out, le bruciature, le reazioni e i cimeli.
- Il +40% di chi rientra vale per tutta la sua azione, anche se la mossa colpisce due volte o lascia qualcosa in campo; si consuma anche con una mossa senza danno. Non vale per gli interventi.
- Una mossa che scoppia il giro dopo si porta dietro il rientro e le preparazioni di quando è partita.
- Il duello di prova (tasto B) porta ora 2, 3 o 4 mostri secondo la classe, con mosse che si aprono fra loro (`data/duel/prova_classi.tres`).

**Misurato a S5 (2026-12-26)**, con lo stesso finto giocatore di S3:

- Si vince l'89-100% con tutte e tre le classi, contro tutti e quattro i boss, in 8-9 giri (Cacciatore), 6-7 (Specialista), 6 (Stratega). Per arrivarci il boss colpisce i mostri un po' meno: 1,7 volte con 2 mostri (era 2) e 12 con 4 (era 14).
- **Stratega, le due strade.** Chiudere appena si può o cercare sempre la doppia preparazione rende quasi uguale: 5,9 contro 6,2 giri con squadre a caso, 7,0 contro 7,8 con la squadra di prova. La doppia costa circa 90 Focus, quindi si fa una volta ogni tre giri circa.
- **Specialista.** Far riposare uno a ogni round o farli agire tutti rende uguale: 95% e 97% di duelli vinti, 6,3 e 6,4 giri.
- **Da guardare.** Per il finto giocatore il premio della classe è una parte piccola del danno del duello: 2-4% col Cacciatore, 3-4% con lo Specialista (11% se fa riposare sempre uno), 1-2% con lo Stratega (7-9% se mette da parte il Focus). Sono stime un po' basse: non contano trappole, cose che restano e colpi che tornano. Il motivo: il boss è a terra per una mossa su dieci, e due preparazioni costano molto. I numeri dei premi non sono stati toccati: li decide Davide.

## 4. Cosa si vede

- **Tre segni per le azioni**, vicino al domatore: si spengono uno alla volta.
- **La carta di una mossa** dice già il danno giusto e perché: "apre Fioretto", "rientra: +40%", "a terra: +50%", "2 preparazioni".
- **Le caselle dei mostri** dicono chi ha preparato, chi rientra e chi è in guardia.
- **La scelta di un intervento** dice "forza piena" o "metà forza", e il conto finale è già giusto.
- **La scelta della classe** ha le frasi nuove, una per l'orda e una per il duello.

## 5. Le strade considerate

- **A. Prima le regole, coi contenuti provvisori; poi le classi (scelta).** Si gioca presto e si capisce se il round funziona. Costo: per un po' certe mosse avranno frasi e bonus un po' generici.
- **B. Prima rifare le mosse, poi le regole.** Mosse giuste da subito, ma 90 mosse disegnate su regole mai provate.
- **C. Solo le classi, sul round di oggi.** Più veloce, ma oggi agiscono tutti sempre: "chi rientra" non esisterebbe.

Per le azioni è stato scartato dare più PA a una classe: chi ha più azioni è più forte e basta, e un ordine non gli costa niente.

## 6. I passi

Un passo alla volta: dopo ognuno Davide prova e dice se andare avanti. Ogni regola ha un interruttore nei dati: spento, il duello torna quello di oggi.

| Passo | Cosa si fa | Cosa si vede |
| --- | --- | --- |
| **S1** (fatto il 2026-12-25) | Le tre azioni: ordini che costano, All-Out gratis, chiudere il round quando si vuole | I tre segni si spengono; con 4 mostri uno resta fuori |
| **S2** (fatto il 2026-12-25) | Chi prepara non chiude | Si accende "CHIUDE!" solo dopo un compagno |
| **S3** (fatto il 2026-12-25) | La guardia, poi **l'equilibrio** con 2, 3 e 4 mostri | Chi è fermo aiuta meglio. **Qui Davide giudica il round** |
| **S4** (fatto il 2026-12-26) | Le classi nella partita: numeri scambiati, le tre regole nell'orda, le frasi nuove, la misura fra classi | Tre partite diverse |
| **S5** (fatto il 2026-12-26) | Le classi nel duello | Tre duelli diversi |
| **S6** (fatto il 2026-12-26) | Prova generale, partita normale e brughiera; `DESIGN.md` aggiornato | Tutto insieme |

Dopo, ognuno col suo progetto: la reazione del domatore, gli ordini, il domatore che sale di livello, e le due cose che danno più profondità **[Proposta]**:

- **Le mosse rifatte sugli stati comuni** (per esempio sbilanciato, scoperto, marchiato). La regola è decisa (sezione 2) e si costruisce a S2 con stati provvisori; qui si rifanno i contenuti.
- **Boss che rompono l'abitudine.** Uno che punisce chi sta fermo, uno che si rialza subito, uno che cancella le preparazioni. Un boss solo si impara e poi si gioca sempre uguale.

**L'equilibrio.** Si misura con tanti duelli automatici con 2, 3 e 4 mostri. Obiettivi **[Proposta]**: scegliendo bene si vince circa 9 volte su 10 con tutte e tre le classi, in 5-9 giri. Si ritoccano vita e colpi del boss, non le regole. I 2 mostri del Cacciatore vanno guardati per primi: nelle prove dello scheletro scritte in `DESIGN.md` ci sono solo 3 e 4.

**Misurato a S3 (2026-12-25), contro i quattro boss** (tabelle in `DESIGN.md`, "Quanto dura e quanto è difficile"): scegliendo bene si vince l'86-99% con 2 mostri, il 93-98% con 3, l'83-100% con 4, in 8-9, 7 e 6 giri. Il boss colpisce i mostri meno forte di prima (2, 6 e 14 volte, erano 3, 7 e 14): con 2 mostri di solito agiscono tutti e due, quindi aiutano a metà. La vita del boss non è cambiata. Il più duro è il Lombrico.

**Quattro cose da controllare con le misure** *(1 e 3 controllate a S3: con un mostro solo in piedi il Cacciatore vince ancora 7-9 volte su 10, e tenere fermo un mostro vale quanto farlo agire con 3, meno con 2 e 4; 2 e 4 aspettano le regole di classe)*:

1. **Il Cacciatore con un mostro solo in piedi** non può chiudere, perché nessuno prepara per lui. Se da lì non si recupera mai, serve un rimedio.
2. **Lo Specialista** non deve fare sempre "un ordine e due mostri".
3. **Fermo o attivo:** tenere fermo un mostro apposta non deve rendere più che farlo agire.
4. **Lo Stratega:** due preparazioni e una chiusura non devono essere sempre meglio, né sempre peggio, di una e due.

**Prova generale, S6 (2026-12-26).** Nove partite intere giocate da un bot, dall'inizio al duello: arena e brughiera (dopo 2 e dopo 4 roccaforti), con ognuna delle tre classi. Tutte arrivano al duello e lo vincono, senza errori. Le squadre arrivate al boss nella brughiera, rigiocate contro i quattro boss (20 duelli per casella, scegliendo bene, con la vita del boss, i cimeli e le vene di quella partita; percentuale vinta e giri in media):

| Squadra | Mostri in campo | Rampasso | Lombrico | Squalo | Sfinge |
| --- | --- | --- | --- | --- | --- |
| Cacciatore, 2 roccaforti | 2 | 100%, 6,0 | 100%, 7,1 | 100%, 6,0 | **50%, 19,1** |
| Specialista, 2 roccaforti | 4 | 100%, 4,0 | 100%, 5,0 | 100%, 4,0 | 100%, 6,0 |
| Stratega, 2 roccaforti | 4 | 100%, 6,6 | 90%, 9,0 | 100%, 7,6 | 100%, 8,1 |
| Cacciatore, 4 roccaforti | 4 | 100%, 4,0 | 100%, 4,0 | 100%, 4,0 | 100%, 5,0 |
| Specialista, 4 roccaforti | 4 | 100%, 5,0 | 100%, 4,0 | 100%, 5,2 | 100%, 4,1 |
| Stratega, 4 roccaforti | 4 | 100%, 4,0 | 100%, 4,0 | 100%, 4,0 | 100%, 4,3 |

- La vita del boss non è cambiata. **L'eccezione** è un Cacciatore rimasto con due mostri che non battono nessun elemento della Sfinge, e con una sola mossa che fa molto danno: era già così a S3 con un'altra squadra. Si riguarda con le mosse rifatte.
- **Nella brughiera il quarto posto in campo pareggia le classi:** dopo il premio "Un posto in più" anche Cacciatore e Specialista arrivano al boss con 4 mostri, e con 3 azioni a giro uno resta sempre fermo. Lo Specialista prende il +40% a ogni giro senza rinunciare a niente: **resta così [Davide, 2026-12-26: "Lascialo così"]**.

**Cosa è cambiato intorno, dal ramo principale (2026-12-25):** la brughiera è la partita vera e il boss si sorteggia fra quattro, ognuno con la sua regola (`PIANO_BOSS_SORTEGGIO.md`). Il punto "boss che rompono l'abitudine" è quindi cominciato. Prima di costruire: l'enigma della Sfinge parla della "prima mossa del giro" (un ordine o l'All-Out non contano), l'attacco a tre cariche del Lombrico colpisce tutta la squadra (la reazione dello Specialista protegge solo dal colpo pieno), e i numeri di partenza dell'equilibrio nel piano di S1 vanno rimisurati contro i quattro boss. I passi S1-S3 dei boss non sono gli S1-S6 di questo progetto.

## 7. Aperto

**Prima la struttura, poi il dettaglio [Davide, 2026-12-25]:** reazioni, ordini e mosse uno per uno si decidono in un secondo momento. Adesso si chiude solo come funziona il duello nel suo insieme. **Le scelte grandi sono tutte prese (2026-12-25); struttura approvata da Davide lo stesso giorno ("Approvo, costruisci"): si comincia da S1.**

- [ ] La reazione del domatore: **una diversa per ogni classe [Davide, 2026-12-24]**, una volta per turno del boss, solo nei round senza ordini. **Ogni reazione è un'abilità col suo effetto: non c'è una regola comune su cosa succede dopo [Davide, 2026-12-25]**; una può solo difendere, un'altra può lasciare qualcosa per il round dopo. Esempi di Claude, da decidere uno per uno: Cacciatore, chi interviene contrattacca e spinge il boss verso terra; Specialista, un altro mostro prende il posto di quello puntato (anche se ha già agito); Stratega, due mostri sullo stesso attacco. Nessun tasto a tempo in più **[Proposta]**. **Ogni classe parte con la sua e il domatore ne impara altre salendo di livello [Davide, 2026-12-25]**; se ne usa una per turno del boss. **Si imparano a livelli fissi del giocatore [Davide, 2026-12-25]**: a quei livelli, al posto delle solite carte, si sceglie una reazione fra tre; per esempio 5, 10 e 15 **[Proposta]**. **Quelle da imparare sono miste: alcune comuni a tutte le classi, altre solo di una [Davide, 2026-12-25]**; fra le tre offerte almeno una è della propria classe **[Proposta]**. La struttura è chiusa; quali sono le reazioni, una per una, si decide più avanti.
- [ ] Il nome nuovo dello Specialista.
- [x] **Ogni classe ha il suo All-Out, nell'orda e anche nel duello [Davide, 2026-12-25]**, con lo stile della classe **[Proposta]**. *(Oggi nel duello è uguale per tutte.)*
- [ ] *(Dettaglio, più avanti)* Cosa fa di preciso l'All-Out di ognuna, e come si carica.
- [x] **Gli ordini crescono come le reazioni [Davide, 2026-12-25]:** ogni classe parte con un ordine suo più uno o due comuni; ai livelli fissi del giocatore si sceglie una cosa fra tre, ordini e reazioni nuove insieme **[Proposta]**.
- [ ] *(Dettaglio, più avanti)* Quali sono gli ordini e quanto vale ognuno, ora che costa un'azione.
- [x] **Una chiusura vuole la preparazione giusta [Davide, 2026-12-25]** (sezione 2).
- [ ] *(Dettaglio, più avanti)* Quali sono gli stati, e le mosse rifatte su quelli.
- [ ] **Da controllare a S2 e S3:** una squadra i cui mostri non si combinano, soprattutto i 2 del Cacciatore. Se capita spesso, le offerte della squadra e delle mosse devono tenerne conto.

## 8. Per chi lo costruisce

- **Interruttori** in `DuelConfig` (come `orders` e `interventions`): azioni a round, chiusura dei compagni, guardia. Le prove che misurano altro li spengono da sole. Le regole di classe si spengono coi loro numeri a zero in `ClassData`.
- **Azioni.** Oggi "chi ha agito" è `_acted` in `duel.gd` e l'ordine del giro è `DuelOrders.given`. Le azioni rimaste sono un conto a parte: `_can_act` e `can_order` lo guardano. Chi usa `is_last_action` ("ultima azione del turno") deve intendere "ultima azione rimasta". **All-Out, tre punti:** `on_all_out_chosen` oggi si rifiuta se un ordine è già dato e consuma l'ordine del giro; `_land_all_out` riempie `_acted`; dopo, `_next_in_action` segna come "ha agito" il mostro che era scelto. Nessuno dei tre deve succedere più. "Passa al boss" oggi c'è solo quando nessuno può agire: deve esserci sempre. Il lemure e il colibrì che danno azioni o attacchi gratis non consumano azioni.
- **Preparazioni.** `DuelMoves` tiene chi ha usato una mossa col ruolo "prepara" in questo round, e lo svuota a inizio round; vale anche se la mossa non tocca il boss. `forecast` applica il bonus comune alle mosse "chiude" che colpiscono, al posto dei `bonuses` (`consumes` vale solo quando la chiusura è aperta; toglierlo del tutto no: la fame del tasso e il battito del colibrì non scenderebbero quasi mai e falserebbero le misure). Tengono le loro condizioni di oggi Ebb Tide (nessun danno) e Wither (toglie una parte fissa di vita, che per regola non si moltiplica). Il bonus è della mossa: moltiplica a parte, fuori dal tetto. **Una mossa in ritardo** (Powder Keg) tiene i bonus di preparazione e di rientro del momento del lancio; il danno a terra si guarda quando colpisce.
- **Guardia.** Un moltiplicatore solo in `DuelInterventions.plan_of`, così previsione ed esecuzione non possono divergere. Si dimezzano solo danno tolto, danno fatto, cura e scudo (`CUT`, `TAKE`, `DAMAGE`, `BOSS_LIFE`, `HEAL`, `TURN_BACK`, `SHIELD`). Non i prezzi (`SPLIT`, `SELF_COST`, `TAMER_COST`: dimezzarli sarebbe un regalo), non `NEXT_STRONGER` (da x1,5 diventerebbe una punizione), non Focus, spine e tutto ciò che si conta.
- **Nessun `if` sul nome di una classe nel duello:** campi nuovi in `ClassData` (danno a terra, rientro, preparazione in più, danno per mostro diverso). Nell'orda `combat.gd` e `all_out.gd` usano già `Kind`.
- **Orda.** Danno a terra: `AttackInfo.downed_multiplier`, già letto da `Horde._apply_damage`. Gli attacchi base nascono in `squad.gd`, le mosse in `combat.gd`: vale per tutti e due. Raffica: `_burst_count` in `combat.gd`; serve sapere chi ha lanciato, chi ha saltato la raffica di prima e se la mossa è l'ultima della coda. Il cambio lo dice `field_changed`. Le reazioni e i danni che restano a terra ereditano il danno della mossa, come oggi.
- **Scambio dei numeri** (`field_monsters`): insieme alla regola dello Stratega nell'orda, mai prima. Da rivedere chi lega classe e numero: `test_duel_balance` (elenco `CLASSES`), `test_class_squads`, `test_zones_squad`, le tabelle di `DESIGN.md`, `PIANO_ZONE.md` e `PIANO_RISERVA.md`.
- **I due bot** (`duel_autoplay_bot.gd` e quello di `test_duel_balance`) devono imparare azioni, preparazioni e rientro, o le misure non valgono. `monster_hit_by_squad` si rimisura a S3 e a S5.
- **Schermata.** Informazioni nuove in `test_duel_hud` e `test_duel_help`; niente sugli occhi del boss, e i segni delle azioni nei pezzi che ci sono già.
- **Cimeli e vene** della brughiera che parlano di "prima" o "terza mossa del giro" e di mossa gratis: da ripassare a S1 con `test_duel_relics`.
