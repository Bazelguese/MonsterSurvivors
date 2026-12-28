# Revisione visiva · Monster Survivors

28 dicembre 2026 · [Versione esaminata](https://github.com/Bazelguese/MonsterSurvivors/tree/a5e768aa3b9c64b5d443f1ba31269351574cedb1) · [Metodo di progettazione](MONSTER_DESIGN_METHOD.md)

**Conserverei il cast iniziale.** La medusa racconta meglio di tutte la metamorfosi, il furetto comunica bene il carattere, il lemure rende visibile una risorsa. Investirei i primi ritocchi sulla talpa e sulla tartaruga. Fra le linee successive vorrei vedere in movimento la falena.

## Come leggere la tavola

Ho confrontato i 120 PNG di art/sprites delle linee 01–40 in celle uguali da 64 px, prima a colori e poi in nero. Ogni terna va da sinistra a destra. Per il 26 ho esaminato il pesce palla 26b. Ho usato gli sprite elaborati, senza riapplicare le correzioni dei concept. Le indicazioni riguardano il disegno statico. Dimensioni relative, animazioni, luci e sovrapposizioni durante una partita richiedono una verifica in Godot.

[Apri la tavola a dimensione intera](BESTIARIO_01-40_64px.png)

![Quaranta linee, ogni trio a colori e in silhouette](BESTIARIO_01-40_64px.png)

## Le otto linee del roster di base

Il perimetro del roster segue [DESIGN](DESIGN.md#il-roster) e [MOSTRI](MOSTRI.md#le-linee). I suggerimenti sono proposte artistiche. Nessun cambiamento a sprite, mosse o bilanciamento.

| Linea | Cosa terrei | Verifica o intervento |
|---|---|---|
| 01 · Furetto | Maschera e ciuffo riportano subito al volto. Il passaggio da cucciolo eretto a corridore basso è riuscito. | Mascardo è molto sottile. Proverei a separare il mento dal petto nel profilo e distinguerei la fiamma variabile dell'ardore da quella permanente sulla schiena. |
| 02 · Medusa | L'occhio resta leggibile nel polipo, nella stella e nella cupola. Anche il ritorno al primo stadio per salvare il domatore si capirebbe bene. | Conserverei le tre forme. Nel ritorno a polipo farei restare l'occhio nello stesso punto mentre si richiudono i tentacoli. |
| 03 · Talpa | Mani rosa, passaggio alla trivella e cristalli dorsali sono idee forti. | **Prima priorità.** Scavino e Drusore condividono arco dorsale, appoggio e punta del muso. Proverei solo sul terzo un avantreno ribassato con una trivella più sporgente e una geode posteriore alta. Conservare i cristalli multicolori. |
| 04 · Lumaca | Il ricciolo del guscio si srotola in una felce. È una delle transizioni più limpide del gruppo. | Sul verde le fronde centrali si fondono. Aprire due vuoti tra le foglie esterne di Selvalla e tenere libera la zona intorno agli occhi. |
| 05 · Colibrì | Ago e vortice comunicano punta e velocità. Tifoclo è immediatamente riconoscibile. | In Spillino la lunga coda fa sembrare piccolo il volto. Prima di toccare il disegno proverei un lieve aumento della scala del secondo e controllerei la punta su fondo chiaro. |
| 06 · Lemure | Gli anelli sono già un ottimo indicatore della batteria. La coda passa da cuscino a segnale verticale. | A carica piena le scintille del finale attirano più del volto. Verificare che gli anelli si possano contare fra due lampi. |
| 07 · Tartaruga | Il morso spalancato di Fortezzuga spiega subito la minaccia. | **Seconda priorità.** Elmuga espone gli spuntoni e il metallo, il finale torna più liscio. Riprendere due piastre laterali rialzate e lasciare libera la bocca. Provare se l'esca rimane visibile a bocca chiusa. |
| 08 · Tasso | La crescita fino alla postura eretta vende bene la perdita di controllo. | La maschera rosa domina nel primo e si assottiglia nell'ultimo. Conservare un occhio laterale grande sopra la mascella, utile anche per comunicare la fame. |

## Gli altri 32 trii illustrati

La presenza degli sprite non implica che la linea sia già selezionabile. Il giudizio riguarda la sequenza visibile, indipendentemente dallo stato delle schede.

| Linea | Punto di forza e prossima prova |
|---|---|
| 09 · Falena | Bruco, stoppino e ali spalancate si leggono anche in nero. È la mia prima scelta per una prova in movimento. Conservare la fiamma come punto fisso durante la schiusa. |
| 10 · Scarabeo | Le ali incandescenti chiudono bene il percorso. Nello stadio 2 terrei più visibile la macchia arancio sul fianco. |
| 11 · Barracuda | Nel secondo si leggono le bobine. Nel terzo diventano segni minuti. Terrei un anello che sporge vicino alla mandibola. |
| 12 · Sfinge | L'uscita dal blocco funziona. Aprirei un varco fra ala e nuca del finale per separare i due volumi. |
| 13 · Coniglio | Maschera e arti danno inquietudine. Tra 2 e 3 la differenza maggiore è la coda. Proverei il terzo più proteso sulle braccia. |
| 14 · Leone | Ottimo il soffione che si disperde. Un piccolo ciuffo ancora ancorato aiuterebbe a legare il muso finale al secondo. |
| 15 · Lombrico | La postura cambia, la folgorite si perde. Fare emergere una sola ramificazione irregolare sul bordo del terzo. |
| 16 · Squalo | Le pinne curve del finale sono leggibili. Liberare un po' di spazio davanti al martello per far leggere meglio la testa. |
| 17 · Montone | La massa si trasferisce dalla lana alle corna. Il disegno racconta già la carica. Allineare la scheda che cita ancora il vello prima di svilupparlo. |
| 18 · Scorpione | La punta della coda passa da massa a stella. Spostarla più lontana dal dorso se si sovrappone durante il movimento. |
| 19 · Pipistrello | Il rosa trasforma l'ala. In nero 2 e 3 condividono l'apertura. Allungherei un dito esterno per lato nel finale. |
| 20 · Axolotl | Coda e branchie diventano correnti vive. Verificare che le branchie restino separate dalla coda nel profilo. |
| 21 · Cavalluccio | La vegetazione invade bene la sagoma. Il terzo perde muso e ricciolo. Toglierei densità solo davanti al muso e nel foro della coda. |
| 22 · Cervo | La corona si espande bene. Accorcerei alcuni filamenti per tenere due punte dominanti in alto. |
| 23 · Scoiattolo | La coda compressa prepara l'apertura in planata. Conserverei la distanza fra corpo e margine chiaro delle membrane. |
| 24 · Clamidosauro | Il collare è un ottimo gesto. Verificare che il centro del volto si legga anche in piena fiammata. |
| 25 · Elefante | Il passaggio dalla massa eretta alla figura seduta è netto. Tenere il ricciolo della proboscide distinto dai flussi d'acqua. |
| 26b · Pesce palla | Gonfio e affusolato suggeriscono due velocità. Rendere evidente il passaggio con le spine che si piegano all'indietro. |
| 27 · Upupa | Finale frontale sorprendente. Provare il becco leggermente di lato per recuperare la curva iconica dei primi due. |
| 28 · Formica | Le mandibole diventano il profilo dominante. Ottima progressione. Controllare soltanto la lettura delle zampe su terreno scuro. |
| 29 · Cuculo | Il richiamo a becco spalancato del piccolo è memorabile. Riprenderei una curva rosa della gola nel finale. |
| 30 · Martin pescatore | Becco immediato. Il finale corazzato torna vicino alla posa del primo. Proverei un'inclinazione da tuffo. |
| 31 · Istrice | Il passaggio da aculei metallici a fulmini è chiaro. Tenere distinte le punte anche durante il lampo. |
| 32 · Lucciola | La sfera sotto l'addome cambia il baricentro. Verificare se il rosa della sfera è sufficiente a rendere chiara la Corruzione a riposo. |
| 33 · Ghepardo | Corsa orizzontale e denti a sciabola distinguono bene gli stadi. In corsa controllare la somiglianza con Mascardo senza colore. |
| 34 · Rana | Dal girino alla meditazione si legge tutto. Tenere separati piedi e arco d'aria del finale. |
| 35 · Gipeto | Il finale ha presenza. Un tratto della pelle rosa sul collo aiuterebbe la continuità con i primi due. |
| 36 · Bruco | La crisalide è eccellente. L'adulto con lame ha un'identità diversa dalla falena. Preservare il verde dei giunti. |
| 37 · Grillo | Il ventaglio completa il salto. In piccolo si sovrappone al ginocchio. Lasciare un varco quando apre le ali. |
| 38 · Canocchia | Cambio d'asse, clave e ventaglio funzionano insieme. Fra i migliori esempi di crescita leggibile. |
| 39 · Casuario | Il corpo si dispone dietro al cuneo. Conservare la linea di carica quando si anima la testa. |
| 40 · Diavolo spinoso | Il fiore apre la sagoma. Sul finale alleggerirei le spine interne, mantenendo il bordo e la coda incurvata. |

## Ordine di lavoro consigliato

1. Disegnare una sola alternativa di Drusore e una di Fortezzuga. Mescolarle alle sagome dei rispettivi secondi stadi. Se l'ordine è chiaro in nero, confrontare a colori.
2. Verificare prima la scala di Spillino, poi il contrasto di Selvalla e degli anelli di Lampuro con una scena affollata. Mantenere i disegni di partenza se il problema sparisce in movimento.
3. Per la prossima prova di animazione scegliere la falena. La schiusa è leggibile già nei fotogrammi fermi e permette di verificare se il giocatore segue lo stesso individuo durante un cambiamento drastico.

Le [alternative in galleria](../art/concept/bozze/README.md) restano proposte. La planaria è un buon confronto per la medusa perché usa lo stesso segno visivo, l'occhio, per raccontare una trasformazione diversa. Il criterio per distinguerle resta la sagoma.
