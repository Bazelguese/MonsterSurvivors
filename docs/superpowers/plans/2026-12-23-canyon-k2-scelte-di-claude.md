# Canyon, passo K2 — le scelte fatte da Claude durante il lavoro

*2026-12-23. Il passo K2 (la partita di prova sul terreno del canyon, col bordo vero) è stato costruito da più agenti, ognuno con il suo revisore, coordinati da Claude. Qui ci sono le decisioni prese al posto di Davide per non fermare il lavoro e i punti rimasti aperti. Per il piano vedi `docs/superpowers/plans/2026-12-23-canyon-k2-rilievo.md`, per il racconto il diario (`docs/DIARIO.md`, voci "Canyon, K2").*

```text
Per ognuna: cosa ho deciso, perché, e cosa costa se ho sbagliato.
Quelle segnate con [TUA] toccano come si gioca o cosa si vede: se non ti vanno, si cambiano.
Le altre sono scelte tecniche interne.

DA TE SERVONO TRE COSE
- Gli fps con tanti nemici mentre stai fermo contro il bordo (punto 4).
- Se il bordo "si sente" giusto, camminandoci contro e lungo.
- Una risposta: un colpo mirato dritto contro il bordo da un mostro che ci sta sopra va rifiutato? (punto 6)

1. In K2 la mappa risponde solo a domande sul bordo.
   Quelle su torrente, parete e massi arrivano con gli ostacoli (passo K3).
   Costo se sbagliato: qualche nome da cambiare in K3.

2. Il bordo esiste in due forme: una linea esatta e una griglia a quadretti, più svelta.
   La griglia è grossolana: chi sta proprio sulla linea può risultare "fuori" fino a 0,35 unità.
   Quando le due non sono d'accordo, per il gioco vale la linea esatta.
   Costo: chi aggiunge un sistema nuovo deve saperlo (è scritto in CLAUDE.md).

3. Il controllo "questo punto è dentro il bordo?" già pronto in Godot non l'ho usato.
   Su questo contorno sbaglia circa 1 punto su 100.000, e poteva scagliare qualcuno dal centro del
   campo fino al bordo. Ne ho scritto uno esatto. Costo: poche righe in più da tenere.

4. Un nemico solo che cammina lungo il bordo non si pianta più.
   Con pochi nemici succedeva a 6 su 420. Ora chi finirebbe oltre la linea fa un passo più preciso, che
   costa di più. Costa solo quando stai contro il bordo; misurato senza schermo sulla macchina di lavoro:
     300 nemici:  da circa 2,9 a 4,1 millesimi di secondo per fotogramma
     2000 nemici: da circa 21,6 a 26,8
   e c'è uno scatto subito dopo che ne nascono tantissimi insieme contro il bordo.
   Il rimedio (guardare solo il pezzo di bordo vicino) è previsto per K3, e serve comunque per una mappa
   da 480 unità o più. Costo se sbagliato: rallentamenti contro il bordo fino a K3.
   Da te servono gli fps con l'orda stando contro il bordo.  [TUA]

5. Un cerchio fermato dal bordo non arriva mai più lontano della portata della mossa.
   Dove il bordo rientra, il punto più vicino della linea poteva essere fino a 9,9 unità oltre la portata.
   In quel caso il cerchio si ferma sulla linea dritta fra mostro e cursore. Si ferma solo il centro,
   quindi mezzo cerchio può stare sopra le pietre. Costo: in quei punti il cerchio può fermarsi un po'
   più indietro di dove ti aspetti, e girando la mira può fare un salto: nella prova, con un mostro
   sulla linea che mira in fuori, in circa una mira su sei il cerchio cade addosso al mostro.  [TUA]

6. Un mostro proprio sul bordo che mira dritto in fuori fa una linea, o un cono, lunghi zero.
   Ora la mira dice "0 colpiti" (prima segnava tutta l'orda). Però si può ancora confermare, e il Focus
   si spende per niente.
   DOMANDA PER TE: una mira così va rifiutata?  [TUA]

7. Un mostro il cui posto cade oltre il bordo sta sulla linea.
   Così può finire quasi addosso al domatore (fra lo 0 e il 7% dei fotogrammi nella prova, coi mostri allo
   stadio 1; gli altri stadi non li ho provati). Costo: ogni tanto si sovrappongono.  [TUA]

8. Scatti, balzi e punti d'arrivo delle mosse restano com'erano fino a K3, come diceva il piano.
   Uno scatto intero può passare il bordo; il ritorno accanto a un domatore che sta contro il bordo può
   finire oltre; una linea allungata da un potenziamento durante la raffica può passare la fine già
   fermata. Il mostro però si VEDE sempre sulla linea. Costo: in casi rari un effetto sopra le pietre.
   IN PIÙ, DOPO L'UNIONE COI COLPI LEGATI: una linea o un cono che crescono perché legati si allungano
   dopo che la mira è stata fermata al bordo. Quindi non è più un caso raro: nel Focus il disegno di
   una linea cresciuta può passare le pietre (fino a 0,6 volte la sua lunghezza), e così il colpo vero.
   Di solito là fuori non c'è nessuno da colpire; dove il bordo fa una rientranza, però, la linea può
   uscire e rientrare, e prendere nemici al di là (letto nel codice, non provato). Si sistema in K3,
   insieme agli scatti.  [TUA]

9. Sul radar il bordo è la linea vera su cui ci si ferma, tratteggiata.
   I trattini stanno fermi sul terreno mentre cammini. Costo: nessuno, è solo disegno.  [TUA]

10. Trovare il punto sotto il cursore è più svelto sulle mappe disegnate.
    Costa circa un quinto di prima. Sulle colline non cambia niente. Costo: una seconda strada nel codice.

11. Due prove di prima vogliono modi opposti di essere lanciate, sulla macchina di lavoro.
    La prova dei segni a terra passa solo a passo fisso; quella del radar va lanciata a tempo vero, perché
    a passo fisso fallisce appena la macchina è carica (riprovato anche sul gioco com'era prima del
    lavoro su mira e radar: uguale). I loro script non li ho toccati. Costo: va ricordato (è scritto in CLAUDE.md).

12. Tre commit di K2 (a06bfb3, 8f4cec8, 87bea8c) hanno come coautore un nome diverso dalla sessione che li
    ha scritti. È un errore mio; erano già pubblicati e non li ho riscritti, per non cambiare la storia.
    Costo: nessuno sul gioco.

13. Cose trovate nella prova generale. Non ho corretto niente: le decidi tu, o arrivano con K3 e K4.
    a) Dopo N sembra che non sia successo quasi niente. La schermata della squadra del canyon è quella
       normale, solo senza il comando N: il canyon si vede dopo Invio. Potrebbe dire "Canyon" da
       qualche parte.  [TUA]
    b) Dal canyon non c'è un comando per tornare alle colline: C resta nel canyon. Si esce con C, poi M,
       poi Esc. Uscendo dal duello col boss invece si finisce sulle colline, con una partita già
       cominciata e la stessa squadra. Quando il canyon entra nel gioco (passo K6) non serve più.  [TUA]
    c) Contro il bordo, i nemici appoggiati alle pietre che hanno alle spalle ci entrano in parte: di
       qualcuno si vede solo un pezzo. Le sagome (K3 e K4) dovrebbero aiutare; guardalo giocando.  [TUA]
    d) Un nemico che cammina lungo il bordo ogni tanto fa uno scattino di lato: in un fotogramma si
       sposta anche di 10-26 punti dello schermo (un nemico è alto circa 100). Con 29 nemici, quasi tutti
       lungo il bordo, da 2 a 49 scattini in cinque secondi, secondo il posto. L'ho misurato, non visto muoversi: credo
       che con pochi nemici si noti e nella folla no. Dimmi se ti dà fastidio.  [TUA]
    e) Nel Focus, passando in fretta da un mostro a un altro dalla parte opposta del domatore, per un
       fotogramma il gioco prova a disegnare una stellina lontanissima e scrive un errore rosso nel
       pannello Output ("Invalid polygon data"). Non si blocca niente, e credo che non si veda (la stellina è fuori
       schermo), ma quel fotogramma non l'ho guardato. Succede anche sulle
       colline, quindi c'era già prima del canyon.

14. Alla fine ho unito a K2 il ramo principale, due volte, perché intanto era andato avanti
    (colpi legati, raffica da guardare, duello). Non te l'ho chiesto: senza, la richiesta di unione
    non si poteva unire.
    a) Unendo ho fatto un errore nella mira (due righe tornate per sbaglio): l'ha trovato la revisione
       finale e l'ho corretto prima di caricare. Lo guarda una prova dei colpi legati.
    b) Ho corretto una prova del canyon troppo severa (falliva per un decimillesimo di unità), non il
       gioco. Costo se sbagliato: per le mire che sfiorano il bordo la prova guarda meno di prima.
    c) Tre prove del ramo principale con lo schermo finto di questa macchina non arrivano in fondo, o
       falliscono, per lentezza. Due (colpi legati) senza schermo passano. La terza, la telecamera
       della raffica, senza schermo dà 9 sbagliati su 13, IDENTICI sul ramo principale da solo: non
       dipende da K2, ma qui non ho potuto vederla passare. Sul tuo PC si può lanciare.
```
