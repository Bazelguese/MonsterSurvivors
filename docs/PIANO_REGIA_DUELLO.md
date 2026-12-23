# La regia del duello col boss

*Progetto e piano a passi, 2026-12-22. La richiesta e le correzioni sono di Davide; la forma è la proposta di Claude, vista in tre bozze. **Approvato da Davide il 2026-12-22.** I dettagli che Davide non ha ancora visto o scelto sono segnati **(scelta mia)**. Tutti i numeri sono segnaposto. Riferimento visivo: le immagini in `docs/bozze/regia_duello/`.*

## 1. A cosa serve

Il duello è il finale della partita e oggi non lo sembra: la camera è quasi ferma, dietro non c'è niente, il domatore è una capsula e la lista delle mosse copre i mostri. Parole di Davide:

- la telecamera "mi sembra molto noiosa": cambi di inquadratura, leggeri movimenti durante la scelta, "più movimento, più pathos";
- layout "fatto molto meglio, magari un po' alla Persona 5 ma mantenendo lo stile del gioco";
- sulla prima bozza: "la distanza tra mostri tuoi e nemico non è chiara" e "vorrei che si vedesse anche il domatore";
- sulla seconda: scena "un po' slegata, come se gli elementi e le posizioni fossero a caso"; migliorare "l'effettistica, le animazioni".

**È riuscito se** guardando un fotogramma qualunque si capisce chi agisce, chi è il bersaglio e quanto è lontano il boss, e se una mossa che chiude dà soddisfazione anche alla decima volta.

**Non deve succedere** che:

- la regia renda più difficile parare o schivare;
- si perda un'informazione che oggi si legge;
- il duello diventi lento perché si aspettano le animazioni.

**Non cambia:** regole, danni, costi, tasti, finestre di parata e schivata, ritmo dei colpi dentro ogni attacco. L'unica cosa che cambia nei tempi sono le pause fra un'azione e l'altra (sezione 6).

**Fuori da questo piano:** il disegno vero del domatore e chi è (ancora aperto in `AMBIENTAZIONE.md`), il boss definitivo, luoghi diversi per boss diversi, musica nuova.

## 2. La scena: tre regole

*Cambiato il 2026-12-23, deciso da Davide: niente punta e niente scambi. **I mostri restano fermi ai loro posti**; chi ha la parola lo dicono il cerchio di luce sotto di lui, il filo che parte dal domatore e un piccolo zoom della camera. Il domatore sta in primo piano a sinistra, la squadra davanti a lui a zigzag. Dove più sotto si legge "va in punta", "si scambiano" o "una spinta verso la punta", vale questo.*

*Superato lo stesso giorno: la camera alle spalle non gli è piaciuta. Ora il gruppo sta ad arco, si parte da una vista generale e la camera va addosso a chi si sceglie: `PIANO_ORDINI_DOMATORE.md`, passo O1.*

*Cambiato ancora il 2026-12-23, deciso da Davide: domatore vicino alla squadra, squadra più indietro, e la camera **non deve tenere sempre tutti in vista**. Va alle spalle di chi agisce (o di chi il boss ha nel mirino), col boss davanti a lui, e mentre si sceglie si avvicina piano. Vale al posto delle inquadrature larghe di questa sezione.*

1. **Una linea sola.** Domatore, punta della formazione e boss stanno sulla stessa diagonale. Il boss è lontano, con terreno vuoto in mezzo. La camera sta sempre dallo stesso lato della linea: la squadra è sempre a sinistra, il boss sempre a destra.
2. **Un posto per chi ha la parola: la punta.** È un cerchio luminoso a terra davanti al domatore. Ci sta il mostro di turno. Quando si cambia mostro, i due si scambiano di posto con un salto (circa 0,4 s). Nel turno del boss ci va il bersaglio: il domatore, o il mostro preso di mira. Gli altri aspettano a ventaglio attorno al domatore, più scuri.
3. **Una luce sola.** Luna dietro al boss, luce viola della corruzione attorno a lui, ombre tutte dalla stessa parte. Quando un effetto fa luce, la prendono anche terreno, alberi e figure.

**Il luogo (scelta mia, vista nel video):** una radura di notte, con pini e alberi secchi, pietre incise in cerchio, colline, nebbia bassa e pulviscolo. Sotto il boss il terreno è corrotto, con vene viola che pulsano.

**Il domatore** è la sagoma di spalle della bozza (cappotto bianco, sciarpa gialla), al posto della capsula, finché non esiste il disegno vero. Ha due pose: ferma e "dà l'ordine" col braccio teso. Le due immagini si indicano nei dati: per cambiarle non si tocca il codice.

**Il filo di luce** a terra va dal domatore alla punta, del colore dell'elemento del mostro. È tenue mentre si sceglie e si accende quando si conferma.

**Squadre da 2, 3 e 4 mostri:** la punta è una; gli altri 1, 2 o 3 stanno nel ventaglio. Nessuno deve stare nascosto dietro il domatore. Un mostro KO resta steso al suo posto nel ventaglio e non va in punta. La talpa sottoterra lascia un mucchietto di terra **(scelta mia)**.

## 3. La camera

| Momento | Cosa fa |
| --- | --- |
| Entrata | Dagli occhi del boss, ruggito col suo nome, poi arretra fino a dietro il domatore. Circa 3 s |
| Scelta | Inquadratura larga: domatore, squadra e boss tutti dentro. Ondeggia piano, senza mai fermarsi |
| Cambio mostro | Una spinta breve verso la punta durante lo scambio |
| Conferma | Stringe sul mostro che si carica |
| Mossa | Segue il mostro o il colpo lungo la linea, fino al boss |
| Turno del boss | Più bassa, bersaglio al centro, boss che incombe |
| Mentre un anello si stringe | **Ferma.** Nessuna scossa e nessun cambio, finché ci sono altri colpi in arrivo |
| Fine | Vittoria: ultimo colpo al rallentatore, il boss si dissolve e la camera torna sulla squadra. Sconfitta: scende sul domatore a terra **(scelta mia)** |

- L'entrata si salta con Invio **(scelta mia)**. Oggi non c'è nessuna attesa prima della prima scelta: il duello deve aspettare che l'entrata finisca.
- Il cartello scuro "IL BOSS" che oggi compare per 2,2 s alla fine della partita diventa una dissolvenza breve verso il nero (circa 0,6 s): il nome lo dice l'entrata, una volta sola **(scelta mia)**.
- Sotto metà vita del boss il cielo e la luna diventano rossi e ci restano, insieme alla regola che c'è già (tre attacchi invece di due) **(scelta mia)**. Nella bozza il rosso c'è solo mentre attacca: prima di metà vita resta così.
- Scosse, lampi e rallentatore hanno ognuno la propria forza nei dati, fino a zero. Mai più di un lampo a tutto schermo ogni mezzo secondo **(scelta mia)**.

## 4. La schermata

Stile Elettrico e Manifesto che il gioco ha già: caratteri, inclinazione, colori degli elementi.

- **Ventaglio delle mosse**, accanto alla punta e sotto il boss. La voce scelta è grande e chiara: numero, nome, costo, danno, ruolo (prepara, spinge, chiude), reazione, nota della mossa. Le altre sono strisce scure: numero, nome, danno, costo e un segno solo, il più importante fra CHIUDE, reazione, debolezza, resistenza, riposo e Focus che manca, in quest'ordine **(scelta mia)**. Deve reggere 6 voci: attacco base, 4 mosse e "Scava".
- **"Su chi?"** (cure e scudi) usa lo stesso ventaglio, con i bersagli al posto delle mosse.
- **Nome del mostro** grande ai suoi piedi, col contatore della sua linea (ardore, fame...).
- **Boss** in alto a destra: nome, vita, tacche dello Squilibrio; sotto, i suoi due elementi, il segno, gli stati e ciò che aspetta (trappole, mosse che restano, creature).
- **Squadra** in basso a sinistra: una casella per mostro (faccina, vita, contatore, KO, scudo, "ha già agito") e una per il domatore (vita, scudo, barriera).
- **In basso a destra:** Focus, All-Out e una riga coi tasti che servono in quel momento.
- Mentre una mossa si gioca restano solo vita del boss e squadra; nei colpi forti due bande nere da cinema.

**Niente di quello che si legge oggi sparisce.** Danno e costo si vedono sempre per tutte le mosse; ruolo, reazione e nota intera si leggono spostando il cursore (W/S) **(scelta mia)**. I tasti 1-6 continuano a lanciare subito. Prima di costruire la schermata si fa l'elenco delle informazioni di oggi, e una prova controlla che si possano leggere tutte.

## 5. Animazioni ed effetti

**Le figure** (mostri, boss, domatore) hanno tutte le stesse mosse di base: respiro, carica prima di scattare, allungamento in corsa, schiacciamento all'atterraggio, contraccolpo quando prendono un colpo. Non servono disegni nuovi: si piega lo sprite che c'è.

**Le coreografie.** Le mosse sono 90 e non si animano una per una. Ognuna usa una di sei coreografie, scelta dal suo gesto; gli effetti sono quelli che la mossa ha già.

| Coreografia | Gesti |
| --- | --- |
| **Assalto**: corre dal boss, colpisce, torna | colpo singolo, colpo mirato, scatto, attacco base |
| **Salto**: vola e cade sul boss | salto |
| **Tiro**: resta in punta, il colpo attraversa il campo | linea lunga, cono, catena, trazione |
| **Dal cielo**: alza lo sguardo, il colpo cade sul boss | pioggia, anello, area che resta |
| **Posa**: mette qualcosa a terra davanti al boss | trappola, esca, barriera, creatura |
| **Sostegno**: luce su chi la riceve, nessuna corsa | potenziamento, protezione del domatore |

Le 16 firme senza gesto indicano la loro coreografia nei dati, una per una. Una mossa può sempre dire una coreografia diversa da quella del suo gesto. Lo stesso vale per i colpi lanciati da lontano che la tabella farebbe correre: Boulder Toss e Skybolt vanno in "Dal cielo", Needlestorm ed Evil Eye in "Tiro" **(scelta mia)**. "Sostegno" non fa danno; se la mossa ne fa, il colpo sul boss si vede comunque.

**Niente sfere in più (Davide, 2026-12-23).** Fino a quel giorno Tiro, Dal cielo e Posa mandavano anche una sfera di luce sul boss, sopra il disegno della mossa: "che serve quel proiettile se l'attacco è fisico". Tolta da tutte: colpisce il disegno della mossa, o il mostro che ci arriva di persona.

**Tre pesi:**

- **normale:** corta e asciutta;
- **buona** (debolezza o reazione): camera più vicina, fermo d'impatto, nome della reazione;
- **CHIUDE!**: la scena intera, con carica, taglio a tutto schermo col muso del mostro, corsa, colpo e rallentatore. È Flèche nel video.

**Gli effetti che partono da soli (scelta mia).** Creature, bruciatura, mosse che restano, rovi e cure in ritardo si vedono insieme, in un momento breve (0,6 s) senza corse e senza cambiare chi è in punta: ognuno col suo lampo e il suo numero. Una mossa che scoppia il giro dopo (Powder Keg) ha due tempi: al lancio "Posa"; allo scoppio il colpo cade sul boss col suo peso, anche "CHIUDE!", senza nessuno che corre e anche se chi l'ha lanciata è KO.

**Gli altri momenti forti:** All-Out (tutta la squadra insieme, col suo taglio), boss che va a terra, contrattacco, mostro KO, medusa che salva, colpo finale.

**Turno del boss.** Prima di ogni attacco il boss si alza e gli occhi si accendono. Ogni colpo manda verso il bersaglio qualcosa del suo elemento, che arriva insieme all'anello. Nel video sono le punte di roccia.

- **Colpi in mezzo a una serie:** parata e schivata danno un lampo piccolo sul bersaglio e una scritta corta, perché il colpo dopo può arrivare dopo 0,35 s.
- **KO e medusa che salva** a metà serie: il mostro cade o si trasforma subito, ma la scena grande aspetta l'ultimo colpo. Poi chi è KO torna nel ventaglio.
- **Ultimo colpo:** qui stanno rallentatore, "PARATA!" grande e onda che torna sul boss.

## 6. I tempi

Oggi dopo ogni azione il duello va avanti da solo dopo 0,8 s. Una scena come Flèche ne dura circa 4: le azioni si accavallerebbero. Quindi **il duello aspetta che la scena finisca**.

| Cosa | Durata massima |
| --- | --- |
| Attacco base | 0,9 s |
| Mossa normale | 1,3 s |
| Mossa buona | 1,8 s |
| CHIUDE!, All-Out | 4 s |
| Passaggio al turno del boss | 0,8 s |
| Preparazione prima di ogni attacco | 0,6 s |
| Effetti che partono da soli | 0,6 s, al massimo due volte a giro |
| Entrata del boss | 3 s |

- **L'ordine prima di un attacco resta quello di oggi:** scattano le trappole, che possono fermarlo o decidere chi è il bersaglio; poi si sceglie il bersaglio, che va in punta durante la preparazione; poi l'attacco parte col ritmo di oggi. La preparazione è una pausa nuova, da aggiungere fra la scelta del bersaglio e il primo colpo.
- **Per chi ha fretta:** tenendo premuto Invio la scena va tre volte più veloce **(scelta mia)**. Non vale mai mentre ci sono anelli. Invio tenuto premuto non sceglie la mossa dopo: va lasciato e ripremuto.
- **Quanto si allunga il duello (stima):** da mezzo minuto a poco più di un minuto in tutto, su 5-9 giri.
- **Numeri, barre e suoni arrivano all'impatto**, non quando si preme il tasto. Le regole si calcolano comunque subito.
- Se una scena si blocca, dopo la sua durata massima più un secondo il duello va avanti lo stesso **(scelta mia)**.

## 7. Strade considerate

**La schermata**

- **A. Mosse a ventaglio attorno al mostro (scelta).** Sta tutto dove si guarda, e la scena resta visibile. Costo: poco spazio per le voci non scelte.
- **B. Poster e fasce come il level-up.** Più leggibile e già pronto, ma copre metà campo: proprio quello che non andava. Mostrata nella prima bozza insieme alla A; le correzioni di Davide e l'ok del 2026-12-22 sono sulla A.

**I tempi**

- **Il duello aspetta la scena (proposta).** Ogni mossa ha il tempo che merita. Costo: un cambio piccolo nel sistema del duello, e un duello un po' più lungo.
- **Tutto dentro 0,8 s.** Non si tocca il sistema, ma niente carica, taglio o rallentatore. Scartata.

**La costruzione**

- **Rifare la scena a pezzi separati (proposta):** luogo, figure, camera e coreografie ognuno nel suo file, al posto dell'unico file di oggi. È la regola del progetto, "un sistema per file".
- **Aggiungere al file di oggi.** Più veloce all'inizio, ma diventerebbe enorme e difficile da correggere. Scartata.
- **Copiare la bozza.** Ha una sequenza fissa e i numeri scritti dentro. Serve solo da riferimento.

## 8. Vincoli per chi costruisce

- Le regole di `CLAUDE.md`: numeri nei `.tres`, mai `Engine.time_scale` (il rallentatore è della scena e degli effetti, tramite la loro velocità), segnali fra i sistemi, GDScript tipizzato, nessun billboard. La camera ora gira: `tilt_changed` e `turn_changed` vanno emessi a ogni cambio.
- **Il duello deve funzionare anche senza scena.** Le prove senza schermo (`test_duel_balance`, i controlli di `test_boss_duel`) non aspettano nessuno. L'attesa vale solo se la scena si è dichiarata occupata.
- Lo stesso ritardo all'impatto vale per interfaccia e suoni, che oggi ascoltano direttamente `DuelSystem`. Anche `duel_ended` aspetta la fine della scena prima di mostrare il risultato.
- Le mosse che oggi mandano il disegno ad `AttackEffects` e `VolumeEffects` continuano a farlo, al momento dell'impatto e nei punti veri della scena.
- Gli occhi del boss sono sempre rossi, e mai coperti dall'interfaccia nella scelta.
- **Fluidità:** 60 fps sul PC di Davide a 1920x1080. Si controlla al passo G1, prima di costruirci sopra.
- Le prove che leggono pezzi interni della scena e dell'interfaccia di oggi (`test_boss_duel`, `test_duel_sizes`) vanno aggiornate insieme al codice, senza togliere controlli.

**Lasciato a chi costruisce:** nomi e divisione dei file, posizioni esatte, curve dei movimenti, come si passano i segnali ritardati, quali effetti rinforzano ogni coreografia.

## 9. Il piano a passi

Dopo ogni passo Claude manda un video e dice come provarlo; si va avanti con l'ok di Davide. Il duello resta giocabile a ogni passo.

| Passo | Cosa | Come si vede che è fatto |
| --- | --- | --- |
| **G1** *(fatto il 2026-12-22)* | Il luogo, la luce, i posti (2, 3 e 4 mostri), la sagoma del domatore | Il duello si gioca come oggi, nella radura. Davide legge gli fps |
| **G2** *(fatto il 2026-12-22)* | La camera viva, la punta, gli scambi di posto, la preparazione del boss; il duello impara ad aspettare la scena | La scelta non è mai ferma; camera ferma durante gli anelli |
| **G3** *(fatto il 2026-12-22)* | La schermata nuova | Ventaglio, barre e squadra; l'elenco delle informazioni è completo |
| **G4** *(fatto il 2026-12-22)* | Le sei coreografie col peso normale e buono; gli effetti che partono da soli; numeri e suoni all'impatto | Tutte le 90 mosse girate senza errori e dentro la durata massima |
| **G5** *(fatto il 2026-12-22)* | I momenti forti: entrata, CHIUDE!, All-Out, boss a terra, contrattacco, parata, metà vita, KO, finale | Il video di un duello intero |
| **G6** *(fatto il 2026-12-22; manca il giudizio di Davide)* | Prova generale: partita vera fino al boss, bot, 2-3-4 mostri; `DESIGN.md`, `CLAUDE.md` e diario aggiornati | Tutte le prove del duello passano; Davide gioca e giudica |

## 10. Cosa resta aperto

- Chi è il domatore e il suo disegno. Non blocca niente: la sagoma si cambia nei dati.
- Il giudizio di Davide sulla durata delle scene, dopo il passo G4.
