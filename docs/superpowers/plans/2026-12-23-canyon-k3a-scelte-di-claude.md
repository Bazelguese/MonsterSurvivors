# Canyon, passo K3a — le scelte fatte da Claude durante il lavoro

*2026-12-24. Il passo K3a (torrente, parete bassa e massi che fermano tutti tranne i nemici) è stato costruito da più agenti, ognuno con il suo revisore, coordinati da Claude. Qui ci sono le decisioni prese al posto di Davide per non fermare il lavoro e i punti rimasti aperti. Per il piano vedi `docs/superpowers/plans/2026-12-23-canyon-k3a-ostacoli.md`, per il racconto il diario (`docs/DIARIO.md`, voci "Canyon, K3a"). In fondo c'è come provarla.*

```text
Per ognuna: cosa ho deciso, e cosa costa se ho sbagliato.
Quelle segnate con [TUA] toccano come si gioca o cosa si vede: le decidi tu.
Le altre sono scelte tecniche interne.

DA TE SERVONO QUESTE COSE
- Come si sente girare attorno a torrente, parete e massi.
- Se il salto dei mostri è giusto o fastidioso, e se sopra le rocce è bello da vedere (punti 2, 8 e 9).
- Se le distanze dalle rocce e dall'acqua sono giuste (punto 1).
- Gli fps con tanti nemici.
- Tre risposte: la talpa che salta un ostacolo va vista in aria, o deve passarci sotto? (punto 11)
  Le creature evocate devono imparare a girare attorno a una roccia? (punto 12)
  Il disegno della mira deve partire da dove partirà davvero la mossa? (punto 16)


A. LE SETTE PROPOSTE DEL PIANO, CHE HAI APPROVATO IL 2026-12-23
   Sono nel gioco come le avevi approvate. I numeri sono di partenza: si cambiano nei dati.

1. Quanto ci si avvicina. Chi cammina si ferma a 1,0 dalla forma di una roccia e a 0,3 da quella
   dell'acqua. I proiettili arrivano fino alla forma della roccia. Ai guadi si passa ancora: restano larghi
   circa 5,5 (il controllo ne chiede almeno 4,0).
   Nelle foto domatore e mostri stanno accanto alla pietra senza entrarci, e sul fango della riva senza
   toccare l'acqua. Quando la roccia sta fra la telecamera e il domatore gli copre le gambe: le sagome
   arrivano con K3b.
   Costo se sbagliato: due numeri nella ricetta della mappa, e si risforna.  [TUA]

2. Il salto dei mostri. Un mostro che resta a più di 3 unità dal suo posto per 2 secondi lo raggiunge
   con un salto, anche oltre il torrente.
   Costo: tre numeri in un file di dati.  [TUA]

3. Chi smette di fluttuare sopra l'acqua (la medusa che torna polipo, un mostro che cammina messo al
   posto di uno che vola, un mostro che vola messo a terra) va sulla riva più vicina.
   Costo: lo vedi spostarsi di qualche passo.

4. Linee, coni, cerchi e aree passano sopra rocce e acqua, e si fermano solo al bordo del campo.
   Si fermano contro gli ostacoli solo scatti e proiettili.
   Costo: un muro di pietra non ti ripara e non ripara i nemici da quelle mosse.

5. I mostri sparano anche a un nemico dietro una roccia, e il colpo muore sulla pietra.
   Muore in silenzio: non c'è uno sbuffo né un suono suo.
   Costo: accanto alle rocce qualche attacco base va sprecato, e può sembrare un errore.  [TUA]

6. Le creature evocate camminano: girano attorno agli ostacoli e passano il torrente solo ai guadi.
   Costo: vedi il punto 12.

7. Fino al passo K4 i nemici attraversano tutto, quindi un élite può cadere in mezzo al torrente, dove
   non arrivi per fare il patto. Costo: qualche patto perso, finché non c'è K4.


B. COSE CHE CAMBIANO QUELLO CHE VEDI GIOCANDO

8. Il salto dei mostri passa sopra le rocce. Prima ci passava dentro: saliva di 1,2, e le rocce sono alte fra
   1,7 e 2,3. Ora, se sulla strada c'è una roccia, il mostro sale mezza unità sopra la sua cima e scende di là.
   Il salto dura quanto prima, e sull'acqua è quello di prima.
   L'ho guardato in foto sulla parete e su un masso, di fronte e di lato: il mostro resta sopra la
   pietra per tutto il salto. Sale molto in fretta, in quattro o cinque fotogrammi, poi va dritto e scende
   altrettanto in fretta: più un salto teso che una curva. Deve salire così perché parte vicino alla pietra.
   Costo: può sembrare uno scatto verso l'alto. Sono due numeri nei dati: quanto passa sopra la cima (0,5)
   e in quanta strada sale (1,0).  [TUA]

9. Quanto spesso saltano. Se stai fermo accanto al torrente, un mostro che ti gira attorno ha spesso
   il posto dall'altra parte, e può saltare di qua e di là.
   Misurato col domatore fermo su tre rive diverse e tre mostri, quasi due minuti di gioco ogni volta:
   12, 8 e 12 salti. Cioè uno ogni 10-15 secondi in tutta la squadra.
   Costo: se dà fastidio si allungano i 2 secondi o le 3 unità.  [TUA]

10. Nell'All-Out un mostro che si raduna attorno a te può cambiare riva in un fotogramma, senza salto.
    Succede solo dentro la scena dell'All-Out, e la prova automatica non lo segnala.
    Costo: un mostro che "appare" di qua dal torrente.  [TUA]

11. La talpa sottoterra che salta un ostacolo si vede in aria come gli altri, e il salto non le dà niente:
    né lo Spuntone della passiva che lo fa quando riemerge, né un punto per l'obiettivo dell'evoluzione.
    Prima li dava, e bastava stare accanto al torrente. Atterrata, vale la regola di sempre.
    DOMANDA PER TE: va bene vederla saltare, o preferisci che passi sotto l'ostacolo senza uscire?
    Costo: una talpa che salta può sembrare strana.  [TUA]

12. Una creatura evocata può restare contro la pietra. Se la preda sta ferma proprio dietro il lato lungo
    di un masso, o dietro la parete curva, la creatura quasi sempre spinge e non ci arriva: nella prova, 20 casi
    su 28. Se la preda sta da un'altra parte ci arriva sempre (68 su 68).
    Sa scivolare lungo la roccia, non sa cercare una strada. Giocando i nemici si muovono, quindi credo che
    succeda meno, ma non l'ho misurato.
    DOMANDA PER TE: le insegno ad aggirare gli ostacoli? È una regola nuova. Si potrebbe fare con K4,
    quando lo impareranno i nemici.  [TUA]

13. Riposte passa rasoterra sopra l'acqua e dentro le rocce, senza salto. Se no il mostro restava
    dall'altra parte mentre il colpo arrivava accanto a te. Nelle foto, sull'acqua, la scia di fuoco copre
    quasi tutto e si vede appena.
    Costo: contro una roccia può sembrare che la attraversi.  [TUA]

14. Fare materno (la passiva della medusa) parte da sola quando ti colpiscono, verso il nemico più vicino. Se in
    mezzo c'è un ostacolo la corsa si ferma lì, e ferisce solo chi sta su quel pezzo di strada. Se la medusa è già
    contro l'ostacolo non corre e non ferisce nessuno. La ricarica si spende in ogni caso.
    Costo: una passiva sprecata ogni tanto.  [TUA]

15. Se metti in coda due scatti dello stesso mostro, la linea del danno del secondo parte da dove l'hai
    mirata, mentre il mostro corre da dove è arrivato col primo. Quindi quella linea può passare sopra un
    ostacolo che il mostro non ha attraversato.
    Costo: in casi rari un nemico colpito al di là di una roccia.  [TUA]

16. Il disegno della mira parte sempre da dove il mostro si vede, anche quando la mossa partirà da un
    altro punto: la seconda mossa in coda, o una scelta mentre il mostro sta saltando. Il punto d'arrivo
    invece è quello vero. È così anche nella partita normale, e il danno segue il disegno.
    DOMANDA PER TE: va bene così, o deve partire da dove partirà il mostro? Cambiarlo cambia anche cosa si
    colpisce, su tutte le mappe.  [TUA]

17. Dopo Riposte, la mira della mossa seguente dello stesso mostro sa che lui si ritroverà accanto a te: il punto
    d'arrivo disegnato è quello vero (prima, vicino a un ostacolo, poteva essere sbagliato).
    Resta un limite: se durante la raffica cammini prima che Riposte parta, il mostro torna dove sei adesso, e
    il disegno era fatto per dov'eri. Il mostro si ferma comunque dove può stare.
    Costo: un disegno sbagliato in quel caso solo.

18. "Niente da colpire qui" vale solo per linee e coni lunghi proprio zero. Un mostro a due decimi dalla roccia può
    ancora confermare uno scatto di due decimi, e spendere il Focus.
    Costo: ogni tanto un colpo quasi inutile che non viene rifiutato.  [TUA]

19. Le trappole e le esche fatte di più pezzi (Puffball, la Forma di Honeypot) vicino a un ostacolo si
    disegnano spostando solo il centro. Ogni pezzo vero finisce sul suo punto libero.
    Costo: disegno e trappola vera possono stare a qualche unità l'uno dall'altra.

20. Spingendo sempre nella stessa direzione ti puoi fermare in una rientranza della riva o in fondo a un
    guado, contro l'acqua alta. Basta cambiare direzione. La partita automatica, che cammina sempre dritta, ci
    è rimasta anche 6-7 secondi di fila accanto al guado a nord-ovest.
    Costo: può sembrare di restare impigliati.  [TUA]

21. Se una mossa che sposta il mostro parte mentre lui sta saltando un ostacolo, la figura va di colpo a terra, nel
    punto in cui sarebbe atterrata. Ora che sopra le rocce salta più in alto la caduta è più grande: fino a
    circa tre unità in un fotogramma. Costo: uno scatto brusco, nel mezzo di una raffica.  [TUA]

22. Un mostro rimasto indietro torna al suo posto camminando alla sua velocità, non di colpo; mentre salta
    un ostacolo non fa partire le corse della sua passiva. Se il suo posto è oltre il bordo non salta sul
    posto. Costo: può restare qualche passo indietro.

23. Quando la mira è a vuoto, "Niente da colpire qui" prende il posto di "0 colpiti".
    Costo: nessuno, è una scritta.


C. SCELTE TECNICHE INTERNE

24. Chi è portato da una mossa in aria o sotto terra (balzi, scavi) passa sopra o sotto gli ostacoli.
    Uno scatto a terra no. Costo se sbagliato: un balzo che si trascina lungo la riva.

25. Uno scatto si taglia lungo la strada che il mostro fa davvero, non lungo quella mirata. È diverso dalla
    formula scritta nel piano: con quella, dopo un'altra mossa, il gioco annunciava un punto e il mostro si
    fermava in un altro. Costo: è la causa del punto 15.

26. Se uno scatto parte a metà di un salto oltre un ostacolo, il salto finisce lì e il mostro parte da
    dove sarebbe atterrato. Senza, poteva restare fermo sull'acqua. Costo: è la causa del punto 21.

27. Tripwire, il filo teso, segue la regola delle linee: passa sopra gli ostacoli e si ferma al bordo.
    Costo: un filo può stare sopra l'acqua.

28. Quattro compiti sono andati avanti insieme prima di aver capito perché un vecchio controllo della mira
    ogni tanto falliva. Sbagliava il controllo, non il gioco: nessun lavoro da rifare.

29. Le distanze stanno nella ricetta della mappa e chi cammina usa conti esatti, cercando solo fra i pezzi
    di ostacolo vicini. Costo: la prima domanda di una partita prende circa 6 millesimi di secondo, una volta.
    Il radar non usa ancora questa scorciatoia: va fatto prima di una mappa da 480.

30. Se il primo di due scatti è lento, il secondo può partire mentre il primo corre ancora. Allora il punto
    previsto può essere un po' diverso da quello vero. È una cosa di prima, letta nel codice e non misurata.


31. Anche il balzo del lemure adulto, che sta seduto accanto a te, e quello delle mosse (Fleche, Ground Pound)
    passano sopra le rocce con la stessa regola del punto 8. Durata e punto d'arrivo non cambiano.
    Fleche corre di più, quindi sale ancora più di colpo: è in alto in un paio di fotogrammi.
    Accanto alle pietre del bordo del campo, che sporgono un po', possono salire anche senza scavalcare niente.
    Costo se sbagliato: gli stessi due numeri del punto 8.


D. TROVATO PER STRADA, NON DEL CANYON

- La telecamera poteva restare bloccata nella vista della raffica. Succedeva confermando una mossa che la
  squadra poi rifiutava (per esempio col mostro appena andato a terra): il mouse non la girava più e le
  carte del level-up non si aprivano. Era un difetto del gioco normale, trovato cercando perché i controlli
  della mira nel canyon lasciavano la telecamera lì. È stato corretto sul ramo principale il 2026-12-24, e
  la correzione è già in questa copia. I controlli del canyon ora aspettano che la telecamera torni da sola.
- Se riapri il Focus entro circa mezzo secondo dalla fine di una raffica, la telecamera resta sull'ultimo colpo
  invece di andare sul mostro scelto. È del gioco normale, c'era già prima del canyon e non blocca niente.
  Non è corretto: è segnato fra le cose aperte nel diario.
- Tre controlli automatici fallivano a caso, e li ho corretti senza allargarli: la mira di un mostro
  proprio sulla linea del bordo, la mira dal bordo verso fuori, e "In formazione" della tartaruga. Il gioco
  in quei punti era giusto. Resta fragile, e non toccato, "Carica d'acciaio: spinge da parte chi incontra":
  fallisce circa una volta su 140, anche col codice di prima.
```

## Come provarla

1. Apri il progetto in Godot e premi **F5**.
2. Nella schermata della squadra premi **N** ("Prova la partita nel canyon"). Si riapre una schermata uguale: è quella del canyon.
3. Scegli la classe e i mostri e premi **Invio**. Per vedere tutto servono il furetto (cammina, e la sua mossa Blaze Trail è uno scatto), il colibrì (vola) e la lumaca (la sua mossa Puffball posa trappole).
4. Dove sono le cose, senza girare la telecamera: il torrente è a destra della partenza, a circa 4 secondi di cammino (tieni premuto **D**). Il guado più vicino è seguendo la riva verso il basso (**S**). Un masso è in basso, a circa 6 secondi dalla partenza (**S** e un po' di **D**). La parete bassa è oltre il torrente, in alto a destra.

| Cosa fare | Cosa dovresti vedere |
|---|---|
| Cammina dentro il torrente, lontano da un guado | Il domatore si ferma sulla riva; di sbieco ci scivola lungo |
| Cerca un guado (l'acqua è più chiara e bassa) e attraversa | Passi dall'altra parte |
| Spingi contro un masso e contro la parete bassa, dritto e di sbieco | Ti fermi accanto alla pietra, di sbieco ci giri attorno |
| Attraversa e aspetta un mostro che cammina rimasto di là | Dopo circa 2 secondi ti raggiunge con un salto |
| Lo stesso con la parete bassa o un masso in mezzo | Il mostro passa sopra la pietra, senza sparirci dentro |
| Stai fermo accanto al torrente per mezzo minuto | Guarda se i mostri saltano troppo spesso di qua e di là |
| Cammina lungo la riva col colibrì | Lui passa sopra l'acqua, ma non sopra le rocce |
| Focus (**Spazio**), la mossa di scatto (Blaze Trail del furetto), mira oltre un masso | Il disegno si ferma contro il masso, e il mostro arriva proprio lì |
| La stessa mossa col mostro appoggiato alla roccia, mirando dentro la roccia, poi clic | Suono di rifiuto, "Niente da colpire qui", il Focus non scende e puoi mirare altrove |
| Lascia sparare un mostro a un nemico dietro un masso o la parete | Il colpo si ferma sulla pietra |
| Mira una trappola (Puffball della lumaca) in mezzo all'acqua | La mira si sposta sulla riva, e la trappola finisce lì |

I nemici attraversano ancora tutto, la telecamera può entrare nelle rocce e non ci sono le sagome: arrivano coi passi K4 e K3b. **C** torna alla schermata della squadra del canyon; per tornare alle colline: C, poi M, poi Esc.

**Cosa mi serve da te:** come si sente girare attorno a torrente e massi; se il salto dei mostri è giusto o fastidioso; se le distanze dalle rocce sono giuste; gli fps con l'orda (**F1** li mostra). E le risposte ai punti 11, 12 e 16.
